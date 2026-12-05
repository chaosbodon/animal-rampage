class_name E2EHarness
extends RefCounted

var _tree: SceneTree = null
var _mount_root: Node = null
var _mounted: Array[Node] = []

var _isolation_active: bool = false
var _saved_save_path: String = ""
var _isolated_path: String = ""
var _backup_bytes: Dictionary = {}

var _held_keys: Dictionary = {}
var _held_actions: Dictionary = {}
var _held_mouse_buttons: Dictionary = {}
var _held_joy_buttons: Dictionary = {}
var _held_joy_axes: Dictionary = {}
var _last_mouse_pos: Vector2 = Vector2(640.0, 360.0)

var _assertions: int = 0
var _failures: Array[String] = []


func _init(tree: SceneTree, mount_root: Node) -> void:
	_tree = tree
	_mount_root = mount_root


# --- Dual-Layer Save Isolation ---

func begin_save_isolation() -> void:
	if _isolation_active:
		return
	_saved_save_path = SaveManager.save_path
	_backup_bytes.clear()
	var targets: Array[String] = [
		SaveManager.SAVE_PATH,
		SaveManager.SAVE_PATH + ".bak",
		SaveManager.SAVE_PATH + ".tmp",
	]
	if _saved_save_path != "" and not (_saved_save_path in targets):
		targets.append(_saved_save_path)
		targets.append(_saved_save_path + ".bak")
		targets.append(_saved_save_path + ".tmp")

	for p in targets:
		var existed := FileAccess.file_exists(p)
		var bytes := PackedByteArray()
		if existed:
			bytes = FileAccess.get_file_as_bytes(p)
		_backup_bytes[p] = {
			"existed": existed,
			"bytes": bytes,
		}

	_isolated_path = "user://e2e_isolated_save_%d.json" % OS.get_process_id()
	SaveManager.save_path = _isolated_path
	_isolation_active = true
	_remove_save_triplet(_isolated_path)


func end_save_isolation() -> void:
	if not _isolation_active:
		return
	if SaveManager != null:
		SaveManager._save_pending = false
		SaveManager._save_debounce_timer = 0.0
		SaveManager._batching_save = false
		var had_orig_save := false
		var check_path := _saved_save_path if _saved_save_path != "" else SaveManager.SAVE_PATH
		for p in [check_path, check_path + ".bak"]:
			if _backup_bytes.has(p) and bool((_backup_bytes[p] as Dictionary).get("existed", false)):
				had_orig_save = true
				break
		if not had_orig_save:
			_reset_save_manager_in_memory()
			SaveManager._save_pending = false
			SaveManager._save_debounce_timer = 0.0
			SaveManager._batching_save = false

	_remove_save_triplet(_isolated_path)
	SaveManager.save_path = _saved_save_path

	for p in _backup_bytes.keys():
		var path_str := String(p)
		var snap: Dictionary = _backup_bytes[p]
		if bool(snap.get("existed", false)):
			var orig_bytes: PackedByteArray = snap.get("bytes", PackedByteArray())
			if not FileAccess.file_exists(path_str) or FileAccess.get_file_as_bytes(path_str) != orig_bytes:
				_write_file_bytes(path_str, orig_bytes)
		else:
			_remove_file_if_exists(path_str)

	_backup_bytes.clear()
	_isolation_active = false
	if SaveManager != null:
		SaveManager.load_save()
		SaveManager._save_pending = false
		SaveManager._save_debounce_timer = 0.0
		SaveManager._batching_save = false


func _reset_save_manager_in_memory() -> void:
	if SaveManager == null:
		return
	SaveManager.current_run_achievements.clear()
	SaveManager.audio_prefs = {
		"bgm_enabled": true,
		"sfx_enabled": true,
		"master_volume": 0.90,
		"bgm_volume": 0.78,
		"sfx_volume": 0.88,
	}
	SaveManager.settings = {
		"fullscreen": false,
		"shake_scale": 1.0,
		"show_damage_numbers": true,
		"default_manual_aim": false,
		"show_minimap": true,
		"high_contrast_bullets": false,
		"keybinds": {},
		"tutorial_done": false,
	}
	SaveManager.reset_save_data()


func verify_real_save_unmodified() -> bool:
	if not _isolation_active:
		return false
	for p in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + ".bak", SaveManager.SAVE_PATH + ".tmp"]:
		if not _backup_bytes.has(p):
			continue
		var snap: Dictionary = _backup_bytes[p]
		var existed_now := FileAccess.file_exists(p)
		if existed_now != bool(snap.get("existed", false)):
			return false
		if existed_now:
			var now_bytes := FileAccess.get_file_as_bytes(p)
			if now_bytes != (snap.get("bytes", PackedByteArray()) as PackedByteArray):
				return false
	return true


func reset_clean_save() -> void:
	if _tree != null:
		_tree.paused = false
	Engine.time_scale = 1.0
	if _isolated_path != "":
		_remove_save_triplet(_isolated_path)

	if SaveManager != null:
		SaveManager._save_pending = false
		SaveManager._save_debounce_timer = 0.0
		SaveManager._batching_save = false
		_reset_save_manager_in_memory()
		SaveManager._save_pending = false
		SaveManager._save_debounce_timer = 0.0
		SaveManager._batching_save = false

	if AudioSynth != null:
		AudioSynth.set_paused(false)
		AudioSynth.stop_all_sfx()
		AudioSynth.bgm_enabled = true
		AudioSynth.sfx_enabled = true
		AudioSynth.set_volumes(0.90, 0.78, 0.88, false)
		AudioSynth.set_bgm_track("title", true)

	if GameState != null:
		GameState.animal_id = "shiba"
		GameState.loadout_id = "default"
		GameState.preferred_starter_buddy = ""
		GameState.game_mode = "normal"
		GameState.ascension_level = 0
		GameState.endless_loops = 0
		GameState.xp = 0.0
		GameState.level = 1
		GameState.xp_to_next = BalanceConfig.get_xp_for_level(1)
		GameState.pending_drafts = 0
		GameState.pending_chest_drafts = 0
		GameState.pending_evo_drafts = 0
		GameState.quiet_coins = 0
		GameState.total_coins_earned = 0
		GameState.buddies.clear()
		GameState.active_run_boons.clear()
		GameState.active_boon_mods.clear()
		GameState.upgrade_mods.clear()
		GameState.upgrade_ranks.clear()
		GameState.hero_evolutions.clear()
		GameState.banished_ids.clear()
		GameState.shop_locked_items.clear()
		GameState.shop_reroll_cost = 10
		GameState.draft_rerolls = BalanceConfig.BASE_DRAFT_REROLLS
		GameState.draft_banishes = BalanceConfig.BASE_DRAFT_BANISHES
		GameState.last_run_summary.clear()
		GameState.towers_smashed = 0
		GameState.escape_progress = 0.0
		GameState.total_kills = 0
		GameState.elites_killed = 0
		GameState.props_triggered = 0
		GameState.silence_bonuses = 0
		GameState.ults_used = 0
		GameState.max_combo = 0
		GameState.elapsed_time = 0.0
		GameState.victory = false
		GameState.damage_stats = {
			"hero": 0.0,
			"fusions": 0.0,
			"props": 0.0,
			"buddies": {},
			"total": 0.0,
		}
		GameState.manual_aim = false
		GameState.last_input_device = "kbm"
		GameState.ensure_input_actions()
		GameState.apply_custom_keybinds()
		GameState.invalidate_cache()


func _remove_save_triplet(base_path: String) -> void:
	if base_path == "":
		return
	_remove_file_if_exists(base_path)
	_remove_file_if_exists(base_path + ".bak")
	_remove_file_if_exists(base_path + ".tmp")


func _remove_file_if_exists(path: String) -> void:
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_file_bytes(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)
		f.flush()
		f.close()


# --- SceneTree Mounting & Simulation Stepping ---

func boot_main() -> Node:
	await cleanup_mounted()
	var main_scene := preload("res://scenes/main.tscn")
	var main_node := main_scene.instantiate()
	_mount_root.add_child(main_node)
	_mounted.append(main_node)
	await step_frames(2)
	return main_node


func cleanup_mounted() -> Dictionary:
	release_all_inputs()
	if _tree != null:
		_tree.paused = false
	Engine.time_scale = 1.0
	if AudioSynth != null:
		AudioSynth.set_paused(false)
		AudioSynth.stop_all_sfx()
	for n in _mounted:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.queue_free()
	_mounted.clear()
	await step_frames(3)
	return {"orphan_nodes": get_orphan_count()}


func step_frames(count: int = 1) -> void:
	var n := maxi(1, count)
	for _i in range(n):
		await _tree.process_frame


func step_seconds(seconds: float, max_frames: int = -1) -> void:
	if seconds <= 0.0:
		await step_frames(1)
		return
	var elapsed := 0.0
	var frames := 0
	var limit := maxi(1, max_frames) if max_frames > 0 else maxi(600, ceili(seconds * 1000.0))
	while frames < limit:
		await _tree.process_frame
		frames += 1
		var raw_dt: float = _mount_root.get_process_delta_time() if is_instance_valid(_mount_root) else (1.0 / 60.0)
		elapsed += minf(raw_dt, 0.05)
		if elapsed >= seconds:
			break


# --- Opaque-Box Input Injection ---

func send_key(keycode: int, pressed: bool = true, physical_keycode: int = -1) -> void:
	var eff_phys: int = keycode if physical_keycode < 0 else physical_keycode
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.physical_keycode = eff_phys as Key
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)

	var track_key := "%d:%d" % [keycode, eff_phys]
	if pressed:
		_held_keys[track_key] = [keycode, eff_phys]
	else:
		_held_keys.erase(track_key)


func tap_key(keycode: int, hold_frames: int = 1, physical_keycode: int = -1) -> void:
	send_key(keycode, true, physical_keycode)
	await step_frames(hold_frames)
	send_key(keycode, false, physical_keycode)
	await step_frames(1)


func send_action(action: StringName, pressed: bool = true, strength: float = 1.0) -> void:
	if pressed:
		Input.action_press(action, strength)
		_held_actions[action] = true
	else:
		Input.action_release(action)
		_held_actions.erase(action)

	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = strength if pressed else 0.0
	Input.parse_input_event(ev)


func tap_action(action: StringName, hold_frames: int = 1) -> void:
	send_action(action, true, 1.0)
	await step_frames(hold_frames)
	send_action(action, false, 0.0)
	await step_frames(1)


func _to_window_pos(viewport_pos: Vector2) -> Vector2:
	if _tree != null and _tree.root != null:
		return _tree.root.get_final_transform() * viewport_pos
	return viewport_pos


func send_mouse_move(pos: Vector2) -> void:
	var win_pos := _to_window_pos(pos)
	if _tree != null and _tree.root != null:
		_tree.root.warp_mouse(win_pos)
	var ev := InputEventMouseMotion.new()
	ev.position = win_pos
	ev.global_position = win_pos
	ev.relative = win_pos - _to_window_pos(_last_mouse_pos)
	_last_mouse_pos = pos
	Input.parse_input_event(ev)


func send_mouse_button(button: int, pos: Vector2, pressed: bool = true) -> void:
	send_mouse_move(pos)
	var win_pos := _to_window_pos(pos)
	var ev := InputEventMouseButton.new()
	ev.button_index = button as MouseButton
	ev.position = win_pos
	ev.global_position = win_pos
	ev.pressed = pressed
	var mask_val := (1 << (button - 1)) if pressed and button >= 1 else 0
	ev.button_mask = mask_val as MouseButtonMask
	Input.parse_input_event(ev)

	if pressed:
		_held_mouse_buttons[button] = pos
	else:
		_held_mouse_buttons.erase(button)


func send_joy_button(button: int, pressed: bool = true, device: int = 0) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = button as JoyButton
	ev.pressed = pressed
	Input.parse_input_event(ev)

	var track_key := "%d:%d" % [device, button]
	if pressed:
		_held_joy_buttons[track_key] = [device, button]
	else:
		_held_joy_buttons.erase(track_key)


func send_joy_axis(axis: int, value: float, device: int = 0) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis as JoyAxis
	ev.axis_value = value
	Input.parse_input_event(ev)

	var track_key := "%d:%d" % [device, axis]
	if absf(value) > 0.001:
		_held_joy_axes[track_key] = [device, axis]
	else:
		_held_joy_axes.erase(track_key)


func release_all_inputs() -> void:
	for key in _held_keys.keys().duplicate():
		var pair: Array = _held_keys[key]
		send_key(int(pair[0]), false, int(pair[1]))
	_held_keys.clear()

	for act in _held_actions.keys().duplicate():
		send_action(act as StringName, false, 0.0)
	_held_actions.clear()

	for btn in _held_mouse_buttons.keys().duplicate():
		var pos: Vector2 = _held_mouse_buttons[btn]
		send_mouse_button(int(btn), pos, false)
	_held_mouse_buttons.clear()

	for jkey in _held_joy_buttons.keys().duplicate():
		var jpair: Array = _held_joy_buttons[jkey]
		send_joy_button(int(jpair[1]), false, int(jpair[0]))
	_held_joy_buttons.clear()

	for akey in _held_joy_axes.keys().duplicate():
		var apair: Array = _held_joy_axes[akey]
		send_joy_axis(int(apair[1]), 0.0, int(apair[0]))
	_held_joy_axes.clear()


# --- UI Querying ---

func find_nodes_by_class(root: Node, cls_name: String) -> Array[Node]:
	var out: Array[Node] = []
	if not is_instance_valid(root):
		return out
	_collect_by_class(root, cls_name, out)
	return out


func _collect_by_class(node: Node, cls_name: String, out: Array[Node]) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var matched := node.is_class(cls_name) or node.get_class() == cls_name
	if not matched:
		var scr: Variant = node.get_script()
		if scr is Script and String((scr as Script).get_global_name()) == cls_name:
			matched = true
	if matched:
		out.append(node)
	for child in node.get_children():
		_collect_by_class(child, cls_name, out)


func find_button_by_text(root: Node, substr: String, include_disabled: bool = false) -> Button:
	if not is_instance_valid(root):
		return null
	var matches: Array[Button] = []
	_collect_buttons(root, substr, include_disabled, matches)
	if matches.is_empty():
		return null
	return matches[matches.size() - 1]


func _collect_buttons(node: Node, substr: String, include_disabled: bool, out: Array[Button]) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node is Button:
		var btn := node as Button
		if btn.is_visible_in_tree() and (include_disabled or not btn.disabled):
			if substr == "" or btn.text.contains(substr):
				out.append(btn)
	for child in node.get_children():
		_collect_buttons(child, substr, include_disabled, out)


func click_button_by_text(root: Node, substr: String) -> bool:
	var btn := find_button_by_text(root, substr, false)
	if btn == null:
		return false
	var rect := btn.get_global_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return false
	var pos := rect.get_center()
	send_mouse_button(MOUSE_BUTTON_LEFT, pos, true)
	await step_frames(1)
	send_mouse_button(MOUSE_BUTTON_LEFT, pos, false)
	await step_frames(1)
	return true


func find_control_by_text(root: Node, substr: String) -> Control:
	if not is_instance_valid(root):
		return null
	var matches: Array[Control] = []
	_collect_controls_by_text(root, substr, matches)
	if matches.is_empty():
		return null
	return matches[matches.size() - 1]


func _collect_controls_by_text(node: Node, substr: String, out: Array[Control]) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node is Label or node is RichTextLabel:
		var ctrl := node as Control
		if ctrl.is_visible_in_tree():
			var txt := (node as Label).text if node is Label else (node as RichTextLabel).text
			if substr == "" or txt.contains(substr):
				var target := _find_clickable_ancestor(ctrl)
				if target != null and not (target in out):
					out.append(target)
	for child in node.get_children():
		_collect_controls_by_text(child, substr, out)


func _find_clickable_ancestor(ctrl: Control) -> Control:
	var cur: Node = ctrl
	var fallback: Control = null
	while cur != null and cur is Control:
		var c := cur as Control
		if c.is_queued_for_deletion() or not c.is_visible_in_tree():
			return null
		if c is Button or c is PanelContainer:
			if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				return c
		if fallback == null and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			fallback = c
		cur = cur.get_parent()
	return fallback


func click_control_by_text(root: Node, substr: String) -> bool:
	var ctrl := find_control_by_text(root, substr)
	if ctrl == null:
		return false
	var rect := ctrl.get_global_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return false
	var pos := rect.get_center()
	send_mouse_button(MOUSE_BUTTON_LEFT, pos, true)
	await step_frames(1)
	send_mouse_button(MOUSE_BUTTON_LEFT, pos, false)
	await step_frames(1)
	return true


# --- Assertions & Leak Counters ---

func get_orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func reset_test_state() -> void:
	_assertions = 0
	_failures.clear()


func get_failure_count() -> int:
	return _failures.size()


func get_assertion_count() -> int:
	return _assertions


func get_failures() -> Array[String]:
	return _failures.duplicate()


func fail(msg: String = "Explicit failure") -> bool:
	_assertions += 1
	_failures.append(msg)
	return false


func assert_true(cond: bool, msg: String = "Expected true") -> bool:
	_assertions += 1
	if not cond:
		_failures.append(msg)
		return false
	return true


func assert_false(cond: bool, msg: String = "Expected false") -> bool:
	_assertions += 1
	if cond:
		_failures.append(msg)
		return false
	return true


func _variants_equal(a: Variant, b: Variant) -> bool:
	if typeof(a) == typeof(b):
		return a == b
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b)
	if (a is String or a is StringName) and (b is String or b is StringName):
		return String(a) == String(b)
	return false


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> bool:
	_assertions += 1
	if not _variants_equal(actual, expected):
		var detail := "Expected %s, got %s" % [str(expected), str(actual)]
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true


func assert_ne(actual: Variant, unexpected: Variant, msg: String = "") -> bool:
	_assertions += 1
	if _variants_equal(actual, unexpected):
		var detail := "Expected value != %s" % str(unexpected)
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true


func assert_gt(actual: float, threshold: float, msg: String = "") -> bool:
	_assertions += 1
	if not (actual > threshold):
		var detail := "Expected %s > %s" % [str(actual), str(threshold)]
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true


func assert_ge(actual: float, threshold: float, msg: String = "") -> bool:
	_assertions += 1
	if not (actual >= threshold):
		var detail := "Expected %s >= %s" % [str(actual), str(threshold)]
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true


func assert_lt(actual: float, threshold: float, msg: String = "") -> bool:
	_assertions += 1
	if not (actual < threshold):
		var detail := "Expected %s < %s" % [str(actual), str(threshold)]
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true


func assert_le(actual: float, threshold: float, msg: String = "") -> bool:
	_assertions += 1
	if not (actual <= threshold):
		var detail := "Expected %s <= %s" % [str(actual), str(threshold)]
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true


func assert_near(actual: float, expected: float, tol: float = 0.001, msg: String = "") -> bool:
	_assertions += 1
	var diff := absf(actual - expected)
	if is_nan(actual) or is_nan(expected) or is_nan(tol) or tol < 0.0 or is_nan(diff) or diff > tol:
		var detail := "Expected %s ~= %s (±%s)" % [str(actual), str(expected), str(tol)]
		_failures.append("%s (%s)" % [msg, detail] if msg != "" else detail)
		return false
	return true
