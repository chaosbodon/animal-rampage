extends Node

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")

var _mount_root: Node = null
var _tests: Array[Dictionary] = []
var _discovery_errors: Array[String] = []
var _current_module_name: String = "unknown"

var _opt_tiers: Array[int] = []
var _opt_tier_specified: bool = false
var _opt_all: bool = false
var _opt_filter: String = ""
var _opt_json: bool = false
var _opt_json_out: String = ""
var _opt_list: bool = false
var _opt_smoke: bool = false


func _ready() -> void:
	_parse_cli_args()
	if DisplayServer.get_name() == "headless":
		get_tree().root.size = Vector2i(1280, 720)
		await get_tree().process_frame

	_mount_root = Node.new()
	_mount_root.name = "E2EMountRoot"
	add_child(_mount_root)

	var h: E2EHarnessClass = E2EHarnessClass.new(get_tree(), _mount_root)
	h.begin_save_isolation()

	var module_count := _discover_modules()
	var include_smoke := _opt_smoke or (module_count == 0 and not _opt_tier_specified)
	if include_smoke:
		_tests.push_front({
			"tier": 0,
			"module": "harness_smoke",
			"feature_id": "F0",
			"test_name": "smoke_boot_save_isolation_input_cleanup",
			"callable": Callable(self, "_run_smoke_test"),
		})

	var selected := _filter_tests()

	if _opt_list:
		_print_list(selected)
		h.end_save_isolation()
		_clear_static_caches()
		get_tree().quit(0 if _discovery_errors.is_empty() else 1)
		return

	if not _discovery_errors.is_empty():
		selected = []

	var exit_code := await _execute_tests(h, selected)
	h.end_save_isolation()
	_clear_static_caches()
	get_tree().quit(exit_code)


func add_test(tier: int, feature_id: String, test_name: String, callable: Callable) -> void:
	_tests.append({
		"tier": tier,
		"module": _current_module_name,
		"feature_id": feature_id,
		"test_name": test_name,
		"callable": callable,
	})


func _parse_cli_args() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		var raw := OS.get_cmdline_args()
		var after_scene := false
		var extracted: Array[String] = []
		for a in raw:
			if after_scene:
				extracted.append(a)
			elif a.ends_with(".tscn"):
				after_scene = true
		args = PackedStringArray(extracted)

	var i := 0
	while i < args.size():
		var arg := String(args[i])
		if arg == "--all":
			_opt_all = true
		elif arg == "--json":
			_opt_json = true
		elif arg == "--json-out":
			if i + 1 >= args.size() or String(args[i + 1]).strip_edges() == "" or String(args[i + 1]).begins_with("-"):
				_discovery_errors.append("Missing path for --json-out")
			else:
				i += 1
				_opt_json_out = String(args[i]).strip_edges()
		elif arg.begins_with("--json-out="):
			var p := arg.substr("--json-out=".length()).strip_edges()
			if p == "":
				_discovery_errors.append("Empty path for --json-out=")
			else:
				_opt_json_out = p
		elif arg == "--list":
			_opt_list = true
		elif arg == "--smoke":
			_opt_smoke = true
		elif arg == "--tier":
			_opt_tier_specified = true
			if i + 1 < args.size():
				i += 1
				_parse_tier_tokens(String(args[i]))
			else:
				_discovery_errors.append("Missing value for --tier (expected integer in 1..5)")
		elif arg.begins_with("--tier="):
			_opt_tier_specified = true
			_parse_tier_tokens(arg.substr("--tier=".length()))
		elif arg == "--filter":
			if i + 1 >= args.size() or String(args[i + 1]).strip_edges() == "" or String(args[i + 1]).begins_with("-"):
				_discovery_errors.append("Missing value for --filter")
			else:
				i += 1
				_opt_filter = String(args[i]).strip_edges().to_lower()
		elif arg.begins_with("--filter="):
			var f := arg.substr("--filter=".length()).strip_edges()
			if f == "":
				_discovery_errors.append("Empty value for --filter=")
			else:
				_opt_filter = f.to_lower()
		elif arg.begins_with("-"):
			_discovery_errors.append("Unknown CLI option '%s'" % arg)
		else:
			_discovery_errors.append("Unknown CLI argument '%s'" % arg)
		i += 1


func _parse_tier_tokens(val: String) -> void:
	var parts := val.split(",", false)
	if parts.is_empty():
		_discovery_errors.append("Invalid --tier value '%s' (expected integer in 1..5)" % val)
		return
	for part in parts:
		var tok := part.strip_edges()
		if not tok.is_valid_int():
			_discovery_errors.append("Invalid --tier value '%s' (expected integer in 1..5)" % tok)
			continue
		var t := tok.to_int()
		if t < 1 or t > 5:
			_discovery_errors.append("Out-of-range --tier value '%s' (expected integer in 1..5)" % tok)
			continue
		if not (t in _opt_tiers):
			_opt_tiers.append(t)


func _discover_modules() -> int:
	var dir := DirAccess.open("res://tests/e2e")
	if dir == null:
		_discovery_errors.append("Failed to open res://tests/e2e")
		return 0

	var regex := RegEx.new()
	regex.compile("^tier[1-5]_.*\\.gd(\\.remap)?$")

	var filenames: Array[String] = []
	for fname in dir.get_files():
		if regex.search(fname) != null:
			var clean := fname.trim_suffix(".remap")
			if not (clean in filenames):
				filenames.append(clean)
	filenames.sort()

	var loaded_modules := 0
	for fname in filenames:
		var path := "res://tests/e2e/" + fname
		var res := load(path)
		if not (res is GDScript):
			_discovery_errors.append("Failed to load GDScript: " + path)
			continue
		var inst: Variant = (res as GDScript).new()
		if inst == null:
			_discovery_errors.append("Failed to instantiate module: " + path)
			continue
		if not inst.has_method("get_tier") or not inst.has_method("get_module_name") or not inst.has_method("register_tests"):
			_discovery_errors.append("Module missing required interface (get_tier/get_module_name/register_tests): " + path)
			continue
		_current_module_name = String(inst.get_module_name())
		var before_count := _tests.size()
		inst.register_tests(self)
		var mod_tier := int(inst.get_tier())
		for ti in range(before_count, _tests.size()):
			if int(_tests[ti]["tier"]) == 0:
				_tests[ti]["tier"] = mod_tier
		loaded_modules += 1

	_current_module_name = "unknown"
	return loaded_modules


func _filter_tests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in _tests:
		var tier := int(t["tier"])
		if tier == 0:
			if not _opt_smoke and _opt_tier_specified:
				continue
		else:
			if not _opt_all and _opt_tier_specified and not (tier in _opt_tiers):
				continue
			if _opt_smoke and not _opt_all and not _opt_tier_specified:
				continue

		if _opt_filter != "":
			var hay := ("%s %s %s" % [String(t["module"]), String(t["feature_id"]), String(t["test_name"])]).to_lower()
			if not hay.contains(_opt_filter):
				continue
		out.append(t)
	return out


func _write_json_out(path: String, payload: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_discovery_errors.append("Failed to open --json-out path for writing: " + path)
		return false
	f.store_string(JSON.stringify(payload, "  ") + "\n")
	f.flush()
	f.close()
	return true


func _print_list(selected: Array[Dictionary]) -> void:
	if _opt_json or _opt_json_out != "":
		var items: Array = []
		for t in selected:
			items.append({
				"tier": int(t["tier"]),
				"module": String(t["module"]),
				"feature_id": String(t["feature_id"]),
				"test_name": String(t["test_name"]),
			})
		var payload := {"total": items.size(), "discovery_errors": _discovery_errors, "tests": items}
		if _opt_json_out != "":
			_write_json_out(_opt_json_out, payload)
		if _opt_json:
			print(JSON.stringify(payload, "  "))
			return

	print("E2E Discovered Tests (%d):" % selected.size())
	for t in selected:
		print("  [T%d] [%s] %s :: %s" % [int(t["tier"]), String(t["feature_id"]), String(t["module"]), String(t["test_name"])])
	if not _discovery_errors.is_empty():
		print("Discovery Errors (%d):" % _discovery_errors.size())
		for e in _discovery_errors:
			print("  ERROR: " + e)


func _execute_tests(h: E2EHarnessClass, selected: Array[Dictionary]) -> int:
	var suite_start_ms := Time.get_ticks_msec()
	var suite_baseline_orphans := h.get_orphan_count()

	var passed := 0
	var failed := 0
	var results: Array = []
	var by_tier: Dictionary = {}
	var by_feature: Dictionary = {}

	if not _opt_json:
		print("=== E2E Runner Starting (%d tests) ===" % selected.size())

	for t in selected:
		h.reset_test_state()
		h.reset_clean_save()
		var t_start_ms := Time.get_ticks_msec()
		var cb: Callable = t["callable"]
		await cb.call(h)
		var cleanup_info := await h.cleanup_mounted()
		if SaveManager != null:
			SaveManager._save_pending = false
			SaveManager._save_debounce_timer = 0.0
			SaveManager._batching_save = false
		var dur_ms := Time.get_ticks_msec() - t_start_ms

		var failures := h.get_failures()
		var ok := failures.is_empty()
		if ok:
			passed += 1
		else:
			failed += 1

		var tier_key := "T%d" % int(t["tier"])
		if not by_tier.has(tier_key):
			by_tier[tier_key] = {"passed": 0, "failed": 0}
		by_tier[tier_key]["passed" if ok else "failed"] += 1

		var fid := String(t["feature_id"])
		if not by_feature.has(fid):
			by_feature[fid] = {"passed": 0, "failed": 0}
		by_feature[fid]["passed" if ok else "failed"] += 1

		var rec := {
			"tier": int(t["tier"]),
			"module": String(t["module"]),
			"feature_id": fid,
			"test_name": String(t["test_name"]),
			"passed": ok,
			"assertions": h.get_assertion_count(),
			"failures": failures,
			"duration_ms": dur_ms,
			"orphan_nodes": int(cleanup_info.get("orphan_nodes", 0)),
		}
		results.append(rec)

		if not _opt_json:
			var status := "PASS" if ok else "FAIL"
			print("  [%s] [T%d][%s] %s::%s (%d ms, %d assertions)" % [
				status,
				int(t["tier"]),
				fid,
				String(t["module"]),
				String(t["test_name"]),
				dur_ms,
				h.get_assertion_count(),
			])
			for fmsg in failures:
				print("      -> " + fmsg)

	var total_dur_ms := Time.get_ticks_msec() - suite_start_ms
	var final_orphans := h.get_orphan_count()
	var orphan_delta := final_orphans - suite_baseline_orphans

	if _opt_json or _opt_json_out != "":
		var summary := {
			"total": selected.size(),
			"passed": passed,
			"failed": failed,
			"duration_ms": total_dur_ms,
			"discovery_errors": _discovery_errors,
			"baseline_orphans": suite_baseline_orphans,
			"final_orphans": final_orphans,
			"orphan_delta": orphan_delta,
			"by_tier": by_tier,
			"by_feature": by_feature,
			"results": results,
		}
		if _opt_json_out != "":
			_write_json_out(_opt_json_out, summary)
		if _opt_json:
			print(JSON.stringify(summary, "  "))

	if not _opt_json:
		print("=== E2E Summary: %d/%d passed, %d failed, %d discovery errors, %d ms (orphan_delta=%d) ===" % [
			passed,
			selected.size(),
			failed,
			_discovery_errors.size(),
			total_dur_ms,
			orphan_delta,
		])
		for err in _discovery_errors:
			print("  DISCOVERY ERROR: " + err)

	return 0 if (failed == 0 and _discovery_errors.is_empty()) else 1


func _clear_static_caches() -> void:
	UITheme.clear_cache()
	ArtAssets.clear_cache()
	WorldGround.clear_cache()
	GameAtlas.clear_cache()


func _run_smoke_test(h: E2EHarnessClass) -> void:
	var baseline_orphans := h.get_orphan_count()
	h.reset_clean_save()

	# 0. Verify 1280x720 headless viewport & GameState reset_clean_save & assertion guards
	if DisplayServer.get_name() == "headless":
		h.assert_eq(get_viewport().get_visible_rect().size, Vector2(1280.0, 720.0), "Headless viewport should be 1280x720")

	GameState.animal_id = "capybara"
	GameState.game_mode = "endless"
	GameState.victory = true
	GameState.buddies["fox"] = 5
	h.reset_clean_save()
	h.assert_eq(GameState.animal_id, "shiba", "reset_clean_save must restore GameState.animal_id")
	h.assert_eq(GameState.game_mode, "normal", "reset_clean_save must restore GameState.game_mode")
	h.assert_false(GameState.victory, "reset_clean_save must restore GameState.victory")
	h.assert_eq(GameState.buddies.size(), 0, "reset_clean_save must clear GameState.buddies")
	h.assert_false(SaveManager._save_pending, "reset_clean_save must clear SaveManager._save_pending")

	h.assert_ne("1", 1, "assert_ne across incompatible Variant types should pass cleanly")
	var probe_h: E2EHarnessClass = E2EHarnessClass.new(get_tree(), _mount_root)
	h.assert_false(probe_h.assert_near(NAN, 1.0), "assert_near(NAN, 1.0) must fail cleanly")
	h.assert_false(probe_h.assert_eq(Vector2.ZERO, Vector2i.ZERO), "assert_eq(Vector2, Vector2i) must fail cleanly")
	h.assert_eq(probe_h.get_failure_count(), 2, "Throwaway assertion probe should record 2 failures")

	# 1. Verify dual-layer Save Isolation
	h.assert_ne(SaveManager.save_path, SaveManager.SAVE_PATH, "SaveManager.save_path must not point at real user save")
	h.assert_true(h.verify_real_save_unmodified(), "Real user save must be unmodified at test start")
	SaveManager.set_setting("tutorial_done", true)
	h.assert_true(FileAccess.file_exists(SaveManager.save_path), "Isolated save file should be written")
	h.assert_true(h.verify_real_save_unmodified(), "Real user save must remain byte-identical after SaveManager write")
	h.reset_clean_save()

	# 2. Boot Main and verify TitleScreen
	var main := await h.boot_main()
	h.assert_true(is_instance_valid(main), "Main scene should instantiate")
	var titles := h.find_nodes_by_class(main, "TitleScreen")
	h.assert_eq(titles.size(), 1, "TitleScreen should be mounted on boot")

	# 3. Click Play button -> TitleSelectScreen
	var clicked_play := await h.click_button_by_text(main, "开始暴走")
	h.assert_true(clicked_play, "Should locate and click TitleScreen play button")
	await h.step_frames(3)
	var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
	h.assert_eq(selects.size(), 1, "TitleSelectScreen should mount after clicking play")

	# 4. Exercise key, mouse, joypad button, and joypad axis drivers
	var select_node: Node = selects[0] if selects.size() > 0 else null
	var before_hero := String(select_node.get("selected_id")) if select_node != null else ""
	await h.tap_key(KEY_RIGHT, 1)
	await h.step_frames(1)
	if select_node != null:
		h.assert_ne(String(select_node.get("selected_id")), before_hero, "KEY_RIGHT should switch selected hero")

	h.send_mouse_move(Vector2(1000.0, 360.0))
	await h.step_frames(1)
	var mouse_pos := get_tree().root.get_mouse_position()
	h.assert_near(mouse_pos.x, 1000.0, 1.0, "Mouse X after send_mouse_move(1000, 360) should be near 1000")
	h.assert_near(mouse_pos.y, 360.0, 1.0, "Mouse Y after send_mouse_move(1000, 360) should be near 360")

	h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, false, 0)
	await h.step_frames(1)
	h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.5, 0)
	await h.step_frames(1)
	h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.0, 0)
	await h.step_frames(1)

	# 5. Return to TitleScreen via button or pause_game action
	var clicked_back := await h.click_button_by_text(main, "返回主菜单")
	if not clicked_back:
		await h.tap_action(&"pause_game", 1)
	await h.step_frames(3)
	var titles_back := h.find_nodes_by_class(main, "TitleScreen")
	h.assert_eq(titles_back.size(), 1, "TitleScreen should remount after returning from select screen")

	# 6. Cleanup and verify zero orphan node leaks introduced
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline_orphans, "cleanup_mounted must introduce 0 orphan nodes")
