extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


class _QBTestCanvas:
	extends Node2D
	var batcher: QuadBatcher = QuadBatcher.new(16)
	var tex: Texture2D = null
	var count_1: int = 0
	var count_2: int = 0

	func _draw() -> void:
		if tex == null:
			return
		var uv := Rect2(0.0, 0.0, 1.0, 1.0)
		var rid := tex.get_rid()
		# 1. Empty flush
		batcher.begin()
		batcher.flush(get_canvas_item(), rid)
		# 2. Degenerate line & pill + real quads
		batcher.begin()
		batcher.add_line(Vector2(10, 10), Vector2(10, 10), 4.0, Color.WHITE, uv)
		batcher.add_pill(Rect2(0, 0, 0, 10), uv, uv, uv, Color.WHITE)
		count_1 = batcher.get_quad_count()
		batcher.flush(get_canvas_item(), rid)
		# 3. Overflow past 4096 -> 8192 and clamp at 16384
		batcher.begin()
		for i in range(4100):
			batcher.add_quad(Vector2(float(i % 64), float(i / 64)), Vector2(4, 4), uv, Color.WHITE)
		batcher.flush(get_canvas_item(), rid)
		batcher.begin()
		for i in range(17000):
			batcher.add_quad(Vector2(float(i % 128), float(i / 128)), Vector2(2, 2), uv, Color.WHITE)
		count_2 = batcher.get_quad_count()
		batcher.flush(get_canvas_item(), rid)


class _RigMatrixCanvas:
	extends Node2D
	func _draw() -> void:
		var heroes := ["shiba", "cat", "hamster", "capybara"]
		var accs := ["acc_bow", "acc_crown", "acc_shades", "acc_headphones", "acc_sakura", "acc_scarf"]
		var idx := 0
		for hid in heroes:
			for acc in accs:
				SaveManager.equipped_accessory = acc
				var x := 28.0 + float(idx % 6) * 38.0
				var y := 28.0 + float(idx / 6) * 56.0
				var expr := String(["normal", "happy", "hurt", "angry"][idx % 4])
				AnimalRigRenderer.draw_articulated_animal(self, hid, {
					"origin": Vector2(x, y),
					"shadow_origin": Vector2(x, y),
					"time": float(idx) * 0.25,
					"facing": 1.0 if idx % 2 == 0 else -1.0,
					"expression": expr,
					"blink": (idx % 5 == 0),
					"anger_stacks": 3 if hid == "shiba" else 0,
					"in_box": (hid == "cat" and idx % 2 == 1),
					"cheek_puff": 1.0 if hid == "hamster" else 0.0,
					"yuzu_scale": 1.5 if hid == "capybara" else 1.0,
					"is_raging": (idx % 3 == 0),
					"flash": 0.2 if idx % 7 == 0 else 0.0,
				})
				idx += 1
		# Degenerate zero, negative, and NaN rounded rects (must emit 0 warnings)
		CartoonRenderer.draw_outlined_rounded_rect(self, Rect2(0, 0, 0, 10), Color.WHITE)
		CartoonRenderer.draw_outlined_rounded_rect(self, Rect2(0, 0, -10, 5), Color.WHITE)
		CartoonRenderer.draw_outlined_rounded_rect(self, Rect2(NAN, 0, 10, 10), Color.WHITE)


class _ABRPassCanvas:
	extends Node2D
	var arena: BattleArena = null
	var cull_rect: Rect2 = Rect2()
	var mode: String = "ground"
	var renderer: ArenaBatchRenderer = ArenaBatchRenderer.new()
	var last_ground_quads: int = -1
	var last_world_quads: int = -1
	var draw_calls: int = 0

	func _draw() -> void:
		if arena == null or not is_instance_valid(arena):
			return
		draw_calls += 1
		if mode == "ground":
			renderer.draw_ground_pass(self, arena, cull_rect)
			last_ground_quads = renderer.last_ground_quads
		else:
			renderer.draw_world_pass(self, arena, cull_rect)
			last_world_quads = renderer.last_world_quads


func get_tier() -> int:
	return 5


func get_module_name() -> String:
	return "tier5_ui_rendering_vfx"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	runner.add_test(5, "F1", "t5_ui_victory_shrine_boon_and_act3_van", _wrap("_test_ui_victory_shrine_boon_and_act3_van"))
	runner.add_test(5, "F9", "t5_settings_rebind_esc_ime_and_modal_stack", _wrap("_test_settings_rebind_esc_ime_and_modal_stack"))
	runner.add_test(5, "F9", "t5_focus_defer_free_race_and_title_tabs_boundaries", _wrap("_test_focus_defer_free_race_and_title_tabs_boundaries"))
	runner.add_test(5, "F10", "t5_quad_batcher_empty_degenerate_growth_and_hard_cap", _wrap("_test_quad_batcher_empty_degenerate_growth_and_hard_cap"))
	runner.add_test(5, "F10", "t5_arena_batch_renderer_12_proj_reticle_gating_and_shader_cache", _wrap("_test_arena_batch_renderer_12_proj_reticle_gating_and_shader_cache"))
	runner.add_test(5, "F10", "t5_animal_rig_4x6_accessories_and_cartoon_degenerate_rects", _wrap("_test_animal_rig_4x6_accessories_and_cartoon_degenerate_rects"))
	runner.add_test(5, "F10", "t5_vfx_layer_swap_pop_eviction_afterimage_and_reentrant_schedule", _wrap("_test_vfx_layer_swap_pop_eviction_afterimage_and_reentrant_schedule"))
	runner.add_test(5, "F10", "t5_harness_reset_and_runner_tier5_contract", _wrap("_test_harness_reset_and_runner_tier5_contract"))


# --- Helpers ---

func _finish_with_cleanup(h: E2EHarnessClass, base_orphans: int, label: String) -> void:
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), base_orphans, "%s must introduce 0 orphan nodes" % label)


func _collect_label_texts(node: Node, out: Array[String]) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node is Label:
		out.append((node as Label).text)
	for c in node.get_children():
		_collect_label_texts(c, out)


func _has_label_substr(root: Node, substr: String) -> bool:
	var txts: Array[String] = []
	_collect_label_texts(root, txts)
	for t in txts:
		if t.contains(substr):
			return true
	return false


func _launch_arena(h: E2EHarnessClass, hero_id: String = "shiba") -> Dictionary:
	var main := await h.boot_main()
	if not h.assert_true(is_instance_valid(main), "Main should boot"):
		return {}
	h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Click Play")
	await h.step_frames(3)
	var hero_idx := DataCatalog.ANIMAL_ORDER.find(hero_id)
	if hero_idx >= 0:
		await h.tap_key(KEY_1 + hero_idx, 1)
		await h.step_frames(1)
	h.assert_true(await h.click_button_by_text(main, "出发毛绒大暴走"), "Launch BattleArena")
	await h.step_frames(4)
	var arenas := h.find_nodes_by_class(main, "BattleArena")
	if not h.assert_eq(arenas.size(), 1, "BattleArena should mount"):
		return {}
	var arena := arenas[0] as BattleArena
	arena.player.invuln_timer = 999.0
	GameState.xp_to_next = 1e9
	return {"main": main, "arena": arena}


# --- 10. Gap 1: ResultScreen Victory Return/Shortcuts, Shrine Key1/JoyA+Guard, Boon Overclock UI, Act 3 Van ---

func _test_ui_victory_shrine_boon_and_act3_van(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()

	# 10A: Workshop individual purchase of boon_overclock (45 Sunflowers) -> launch arena -> rage == max_rage & dmg >= 1.12
	var main := await h.boot_main()
	if h.assert_true(is_instance_valid(main), "Main boots for boon_overclock"):
		SaveManager.sunflowers = 45
		h.assert_true(await h.click_button_by_text(main, "阳光工坊"), "Open Workshop")
		await h.step_frames(3)
		var ts_w := h.find_nodes_by_class(main, "TitleScreen")[0] as TitleScreen
		var boon_btn := h.find_button_by_text(ts_w._workshop_overlay, "45 备战")
		if boon_btn != null and ts_w._workshop_scroll != null:
			ts_w._workshop_scroll.ensure_control_visible(boon_btn)
			await h.step_frames(2)
		h.assert_true(await h.click_button_by_text(ts_w._workshop_overlay, "45 备战"), "Buy boon_overclock individually via Workshop UI")
		await h.step_frames(2)
		h.assert_eq(SaveManager.sunflowers, 0, "boon_overclock purchase deducts exact 45 Sunflowers")
		h.assert_eq(SaveManager.get_run_boon_count("boon_overclock"), 1, "boon_overclock reserve is 1")
		h.assert_true(await h.click_button_by_text(main, "关闭"), "Close Workshop")
		await h.step_frames(2)
		h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Open TitleSelectScreen")
		await h.step_frames(3)
		h.assert_true(await h.click_button_by_text(main, "出发毛绒大暴走"), "Launch arena with boon_overclock")
		await h.step_frames(4)
		var arenas := h.find_nodes_by_class(main, "BattleArena")
		if h.assert_eq(arenas.size(), 1, "BattleArena mounts"):
			var arena := arenas[0] as BattleArena
			arena.player.invuln_timer = 999.0
			GameState.xp_to_next = 1e9
			h.assert_near(arena.player.rage, arena.player.max_rage, 0.01, "boon_overclock fills player rage to 100%")
			h.assert_ge(float(GameState.get_stats()["damage"]), 1.12, "boon_overclock boosts damage >= 1.12")

			# 10B: StreetShrineModal JOY_BUTTON_A ignored during _open_guard, then KEY_1 & JOY_BUTTON_A post-guard
			var shrine1 := arena._spawn_prop("street_shrine", arena.player.position + Vector2(60.0, 0.0))
			arena._open_street_shrine(shrine1)
			await h.step_frames(1)
			var sm: StreetShrineModal = arena._shrine_modal
			h.assert_true(sm.visible and not sm.is_guard_ready(), "Shrine 1 opens with _open_guard active")
			h.send_joy_button(JOY_BUTTON_A, true, 0)
			await h.step_frames(1)
			h.send_joy_button(JOY_BUTTON_A, false, 0)
			await h.step_frames(1)
			h.assert_eq(shrine1.uses_left, 1, "JOY_BUTTON_A during _open_guard must not consume shrine1")
			await h.step_seconds(0.32)
			h.assert_true(sm.is_guard_ready(), "Shrine 1 guard expires")
			await h.tap_key(KEY_1, 1)
			await h.step_frames(2)
			h.assert_eq(shrine1.uses_left, 0, "KEY_1 accepts offer 0 and consumes shrine1")
			if arena._draft_open and arena._draft_modal != null:
				arena._draft_modal.close_draft()
				arena._draft_open = false
				arena._shrine_draft_active = false

			# Shrine 2: JOY_BUTTON_A triggers focused offer once
			GameState.quiet_coins = 50
			var shrine2 := arena._spawn_prop("street_shrine", arena.player.position + Vector2(80.0, 0.0))
			arena._open_street_shrine(shrine2)
			await h.step_seconds(0.32)
			h.send_joy_button(JOY_BUTTON_A, true, 0)
			await h.step_frames(1)
			h.send_joy_button(JOY_BUTTON_A, false, 0)
			await h.step_frames(2)
			h.assert_eq(shrine2.uses_left, 0, "JOY_BUTTON_A post-guard accepts focused offer once")
			if sm.visible:
				sm.close_shrine()
			if arena._draft_open and arena._draft_modal != null:
				arena._draft_modal.close_draft()
				arena._draft_open = false
				arena._shrine_draft_active = false

			# 10C: Act 3 Tower 6 -> _pre_final_boss_van interact -> shop opens -> close shop -> Final Boss deploys
			GameState.towers_smashed = 5
			var tw6 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(90.0, 0.0))
			arena._on_noise_tower_destroyed(tw6)
			h.assert_true(arena._pre_final_boss_pending and is_instance_valid(arena._pre_final_boss_van), "Tower 6 spawns Act 3 Pre-Boss Supply Van")
			arena.player.position = arena._pre_final_boss_van.position + Vector2(20.0, 0.0)
			arena._step_props(0.016)
			await h.tap_action(&"interact", 1)
			await h.step_frames(2)
			h.assert_true(arena._shop_open and arena._shop_modal.visible, "Interact opens Act 3 Pre-Boss Supply Van shop")
			for _f in range(30):
				await h.step_frames(1)
				if arena._shop_modal.is_guard_ready():
					break
			arena._shop_modal.close_shop(true)
			await h.step_frames(2)
			h.assert_false(arena._shop_open, "Pre-boss shop closes cleanly")
			arena._pre_final_boss_timer = 0.01
			await h.step_seconds(0.15)
			h.assert_true(arena._boss_spawned and is_instance_valid(arena._boss_ref), "Final Boss deploys after Pre-Boss Van timer expires")

			# 10D: Victory flow -> ResultScreen -> ESC returns to TitleScreen; and C/X returns to TitleSelectScreen
			arena._finish_run(true)
			await h.step_frames(4)
			var res_screens := h.find_nodes_by_class(main, "ResultScreen")
			h.assert_eq(res_screens.size(), 1, "ResultScreen mounts on victory")
			if res_screens.size() == 1:
				var rs := res_screens[0] as ResultScreen
				rs._open_guard = 0.0
				await h.tap_key(KEY_ESCAPE, 1)
				await h.step_frames(4)
				h.assert_eq(h.find_nodes_by_class(main, "TitleScreen").size(), 1, "ESC on victory ResultScreen returns to TitleScreen")
				h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 0, "BattleArena freed on TitleScreen return")
				h.assert_false(arena.get_tree().paused if is_instance_valid(arena) else main.get_tree().paused, "Tree unpaused on TitleScreen")

			# Verify C/X on victory ResultScreen goes to TitleSelectScreen
			h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Re-enter select")
			await h.step_frames(3)
			h.assert_true(await h.click_button_by_text(main, "出发毛绒大暴走"), "Re-launch arena")
			await h.step_frames(4)
			var arenas2 := h.find_nodes_by_class(main, "BattleArena")
			if h.assert_eq(arenas2.size(), 1, "Second arena mounts"):
				(arenas2[0] as BattleArena)._finish_run(true)
				await h.step_frames(4)
				var res2 := h.find_nodes_by_class(main, "ResultScreen")
				if h.assert_eq(res2.size(), 1, "Second ResultScreen mounts"):
					(res2[0] as ResultScreen)._open_guard = 0.0
					await h.tap_key(KEY_C, 1)
					await h.step_frames(4)
					h.assert_eq(h.find_nodes_by_class(main, "TitleSelectScreen").size(), 1, "KEY_C on ResultScreen navigates to TitleSelectScreen")

	await _finish_with_cleanup(h, base_orphans, "t5_ui_victory_shrine_boon_and_act3_van")


# --- 11. Gap 2 & Bug 12: SettingsModal Slot-1 ESC, Mouse Pass-Through, IME, Persistence & 3-Deep Modal Stack ---

func _test_settings_rebind_esc_ime_and_modal_stack(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()

	# 11A: SettingsModal slot-1 ESC cancel, mouse middle ignore + Done close, IME, persistence, reset
	var main := await h.boot_main()
	if h.assert_true(is_instance_valid(main), "Main boots"):
		h.assert_true(await h.click_button_by_text(main, "设置"), "Open SettingsModal")
		await h.step_frames(3)
		var sms := h.find_nodes_by_class(main, "SettingsModal")
		if h.assert_eq(sms.size(), 1, "SettingsModal found"):
			var sm := sms[0] as SettingsModal
			var ok_p := GameState.set_custom_keybind("pause_game", KEY_P, 0)
			h.assert_true(bool(ok_p.get("ok", false)), "Rebind pause_game primary to KEY_P")
			sm._sync_from_state()
			(sm._keybind_sec_btns["pause_game"] as Button).pressed.emit()
			await h.step_frames(1)
			h.assert_eq(sm._rebinding_action, "pause_game", "Rebinding pause_game")
			h.assert_eq(sm._rebinding_slot, 1, "Rebinding slot 1")
			await h.tap_key(KEY_ESCAPE, 1)
			await h.step_frames(1)
			h.assert_eq(sm._rebinding_action, "", "ESC must cancel pause_game slot 1 rebinding")
			h.assert_eq(GameState.get_action_keycodes("pause_game"), [KEY_P], "ESC must NOT overwrite pause_game slot 1")

			# Mouse middle ignored + clicking Done closes and clears rebind state
			(sm._keybind_btns["active_skill"] as Button).pressed.emit()
			await h.step_frames(1)
			h.send_mouse_button(MOUSE_BUTTON_MIDDLE, Vector2(640, 360), true)
			await h.step_frames(1)
			h.send_mouse_button(MOUSE_BUTTON_MIDDLE, Vector2(640, 360), false)
			await h.step_frames(1)
			h.assert_eq(sm._rebinding_action, "active_skill", "MOUSE_BUTTON_MIDDLE ignored during rebind")
			h.assert_true(await h.click_button_by_text(sm, "完成"), "Click Done while rebinding")
			await h.step_frames(2)
			h.assert_false(sm.visible, "SettingsModal closes on Done")
			h.assert_eq(sm._rebinding_action, "", "close_modal clears _rebinding_action")

			# Re-open, IME (keycode=0, phys=KEY_H), multi-key save/load persistence, restore defaults
			h.assert_true(await h.click_button_by_text(main, "设置"), "Re-open SettingsModal")
			await h.step_frames(2)
			(sm._keybind_btns["active_skill"] as Button).pressed.emit()
			await h.step_frames(1)
			await h.tap_key(0, 1, KEY_H)
			await h.step_frames(1)
			h.assert_eq(sm._rebinding_action, "", "IME physical_keycode=KEY_H completes rebind")
			h.assert_eq(GameState.get_action_keycodes("active_skill"), [KEY_H], "active_skill bound to KEY_H")
			(sm._keybind_sec_btns["active_skill"] as Button).pressed.emit()
			await h.step_frames(1)
			await h.tap_key(KEY_G, 1)
			await h.step_frames(1)
			SaveManager.save_now()
			SaveManager.load_save()
			GameState.apply_custom_keybinds()
			h.assert_eq(GameState.get_action_keycodes("active_skill"), [KEY_H, KEY_G], "Multi-key [KEY_H, KEY_G] persists across save/load")
			h.assert_true(await h.click_button_by_text(sm, "恢复默认"), "Restore default keybinds")
			await h.step_frames(1)
			h.assert_eq(GameState.get_action_keycodes("active_skill"), [KEY_SPACE], "Defaults restored for active_skill")
			h.assert_eq(GameState.get_action_keycodes("pause_game"), [KEY_ESCAPE], "Defaults restored for pause_game")
			h.assert_true(await h.click_button_by_text(sm, "完成"), "Close SettingsModal")
			await h.step_frames(2)

	# 11B: 3-deep modal stack: DraftModal -> PauseModal -> SettingsModal -> close Settings -> resume Pause -> Draft stays open & focused
	var ctx := await _launch_arena(h, "shiba")
	if not ctx.is_empty():
		var arena := ctx["arena"] as BattleArena
		arena._open_draft_overlay(false)
		await h.step_frames(2)
		h.assert_true(arena._draft_open and arena._draft_modal.visible, "DraftModal opens")
		await h.tap_key(KEY_ESCAPE, 1)
		await h.step_frames(2)
		h.assert_true(arena._paused and arena._pause_modal.visible, "PauseModal opens over DraftModal")
		h.assert_true(await h.click_button_by_text(arena._pause_modal, "设置"), "Open SettingsModal from PauseModal")
		await h.step_frames(2)
		h.assert_true(arena._settings_modal.visible, "SettingsModal opens (3-deep stack)")
		h.assert_true(await h.click_button_by_text(arena._settings_modal, "完成"), "Close SettingsModal")
		await h.step_frames(2)
		h.assert_false(arena._settings_modal.visible, "SettingsModal closed")
		var fo_p := arena.get_viewport().gui_get_focus_owner()
		h.assert_true(fo_p != null and arena._pause_modal.is_ancestor_of(fo_p), "PauseModal regains focus after SettingsModal closes")
		h.assert_true(await h.click_button_by_text(arena._pause_modal, "继续狂飙"), "Resume from PauseModal")
		await h.step_frames(2)
		h.assert_false(arena._paused or arena.get_tree().paused, "Game unpaused after resuming")
		h.assert_true(arena._draft_open and arena._draft_modal.visible, "DraftModal remains open")
		var fo_d := arena.get_viewport().gui_get_focus_owner()
		h.assert_true(fo_d != null and arena._draft_modal.is_ancestor_of(fo_d), "DraftModal regains focus")

		# DraftModal swap-picker handle_input isolation
		GameState.buddies = {"fox": 1, "frog": 1, "bunny": 1}
		arena._draft_modal.refresh_choices([{"kind": "buddy", "id": "panda", "requires_swap": true, "title": "熊猫", "badge": "换", "icon": "🐼", "stat_line": "", "desc": "", "synergy_note": "", "color": Color.WHITE}], 0.0)
		arena._draft_modal._open_guard = 0.0
		arena._draft_modal._on_pick_choice(arena._draft_modal._choices[0])
		h.assert_false(arena._draft_modal._pending_swap_choice.is_empty(), "Swap picker entered")
		arena._draft_modal._open_guard = 0.0
		await h.tap_key(KEY_ESCAPE, 1)
		await h.step_frames(1)
		h.assert_true(arena._draft_modal._pending_swap_choice.is_empty(), "Swap picker ESC cancels swap without pausing arena")
		h.assert_false(arena._paused, "Arena stays unpaused on swap cancel")

	await _finish_with_cleanup(h, base_orphans, "t5_settings_rebind_esc_ime_and_modal_stack")


# --- 12. Gap 3: UITheme.defer_grab_focus Free Race, Rapid Tab Churn & TitleScreen Boundaries ---

func _test_focus_defer_free_race_and_title_tabs_boundaries(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()

	# 12A: defer_grab_focus + immediate queue_free emits 0 errors
	var btn := Button.new()
	h._mount_root.add_child(btn)
	UITheme.defer_grab_focus(btn)
	btn.queue_free()
	await h.step_frames(3)

	# 12B: Workshop 0 Sunflowers disables all 6 upgrade buttons + rapid 10x tab switches
	var main := await h.boot_main()
	if h.assert_true(is_instance_valid(main), "Main boots"):
		SaveManager.sunflowers = 0
		h.assert_true(await h.click_button_by_text(main, "阳光工坊"), "Open Workshop")
		await h.step_frames(2)
		var titles := h.find_nodes_by_class(main, "TitleScreen")
		if h.assert_eq(titles.size(), 1, "TitleScreen found"):
			var ts := titles[0] as TitleScreen
			var disabled_cnt := 0
			for i in range(mini(6, ts._workshop_body_btns.size())):
				if ts._workshop_body_btns[i].disabled:
					disabled_cnt += 1
			h.assert_eq(disabled_cnt, 6, "All 6 upgrade buttons disabled at 0 Sunflowers")
			var tabs := ["upgrades", "wardrobe", "achievements"]
			for i in range(10):
				ts._open_workshop(tabs[i % 3])
			await h.step_frames(2)
			h.assert_true(ts._workshop_overlay.visible, "Workshop survives 10x synchronous tab switches")
			h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "关闭"), "Close Workshop")
			await h.step_frames(2)

			# 12C: Guide empty history, boss_crane ("塔吊"), and populated run_history
			ts._open_guide("enemies")
			await h.step_frames(1)
			h.assert_true(_has_label_substr(ts._guide_body, "塔吊"), "Guide enemies tab includes boss_crane ('塔吊')")
			ts._open_guide("history")
			await h.step_frames(1)
			h.assert_true(_has_label_substr(ts._guide_body, "还没有出城记录"), "Empty history displays empty-state prompt")
			SaveManager.record_run_result({"is_victory": true, "animal_id": "shiba", "kills": 42, "towers": 6})
			ts._open_guide("history")
			await h.step_frames(1)
			h.assert_true(_has_label_substr(ts._guide_body, "共记录 1 局"), "Populated history displays 1 recorded run")

	await _finish_with_cleanup(h, base_orphans, "t5_focus_defer_free_race_and_title_tabs_boundaries")


# --- 13. Gap 4: QuadBatcher Empty Flush, Degenerate Primitives, Growth & Hard Cap ---

func _test_quad_batcher_empty_degenerate_growth_and_hard_cap(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var canvas := _QBTestCanvas.new()
	canvas.tex = GameAtlas.get_main_tex()
	h._mount_root.add_child(canvas)
	h._mounted.append(canvas)
	canvas.queue_redraw()
	await h.step_frames(2)

	h.assert_eq(canvas.count_1, 2, "Degenerate zero-len add_line ignored; zero-width add_pill adds 2 endcap quads")
	h.assert_eq(canvas.batcher.get_capacity(), QuadBatcher.HARD_MAX_QUADS, "Dynamic growth reaches HARD_MAX_QUADS=16384")
	h.assert_eq(canvas.count_2, QuadBatcher.HARD_MAX_QUADS, "17000 quads clamped cleanly at HARD_MAX_QUADS=16384")

	await _finish_with_cleanup(h, base_orphans, "t5_quad_batcher_empty_degenerate_growth_and_hard_cap")


# --- 14. Gap 5: ArenaBatchRenderer 12 Proj Styles, Reticle Gating, Culling & Hit-Flash Cache ---

func _test_arena_batch_renderer_12_proj_reticle_gating_and_shader_cache(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "hamster")
	if not ctx.is_empty():
		var arena := ctx["arena"] as BattleArena
		# 14A: GameAtlas.get_hit_flash_material() singleton & clear_cache() recreation
		var m1 := GameAtlas.get_hit_flash_material()
		var m2 := GameAtlas.get_hit_flash_material()
		h.assert_true(m1 != null and m1 == m2, "get_hit_flash_material returns cached singleton")
		GameAtlas.clear_cache()
		var m3 := GameAtlas.get_hit_flash_material()
		h.assert_true(m3 != null and m3 != m1, "clear_cache recreates ShaderMaterial cleanly")

		# 14B: Render all 12 projectile styles in live arena
		var styles := ["seed", "volt_dart", "water", "golden_nut", "fish_boomerang", "yuzu_bounce", "hedgehog_ball", "frog_bubble", "duck_gust", "soundwave", "fish_meteor", "carrot_bomb"]
		for i in range(styles.size()):
			var pr := arena._acquire_projectile()
			var st := String(styles[i])
			if st in ["fish_meteor", "carrot_bomb"]:
				pr.setup_sky_drop(st, arena.player.position + Vector2(60.0, float(i) * 8.0), 10.0, 60.0)
			elif st == "soundwave":
				pr.setup_enemy_soundwave(arena.player.position + Vector2(80.0, 0.0), Vector2.LEFT, 100.0, 5.0, 12.0)
			else:
				pr.setup_player_proj(st, arena.player.position + Vector2(40.0, float(i) * 6.0), Vector2.RIGHT, 120.0, 10.0, 0.0, false, 400.0)
		await h.step_frames(2)

		# 14C: Manual reticle gating under _shrine_open & _victory_celebrate_timer + delayed bomb edge culling & draw pass
		arena.set_process(false)
		var abr_canvas := _ABRPassCanvas.new()
		abr_canvas.arena = arena
		var cr := arena._get_world_cull_rect()
		abr_canvas.cull_rect = cr
		h._mount_root.add_child(abr_canvas)
		h._mounted.append(abr_canvas)

		GameState.manual_aim = true
		arena._shrine_open = false
		arena._victory_celebrate_timer = 0.0
		abr_canvas.mode = "world"
		abr_canvas.queue_redraw()
		await h.step_frames(2)
		var world_q_reticle := abr_canvas.last_world_quads
		h.assert_gt(abr_canvas.draw_calls, 0, "ABRPassCanvas _draw executes in headless")
		h.assert_gt(world_q_reticle, 0, "Manual reticle emits world quads when active")
		arena._shrine_open = true
		abr_canvas.queue_redraw()
		await h.step_frames(2)
		var world_q_shrine := abr_canvas.last_world_quads
		h.assert_lt(world_q_shrine, world_q_reticle, "Manual reticle quads gated off while _shrine_open = true")
		arena._shrine_open = false
		arena._victory_celebrate_timer = 0.5
		abr_canvas.queue_redraw()
		await h.step_frames(2)
		var world_q_vic := abr_canvas.last_world_quads
		h.assert_lt(world_q_vic, world_q_reticle, "Manual reticle quads gated off while _victory_celebrate_timer > 0")
		arena._victory_celebrate_timer = 0.0

		var edge_pos := cr.end + Vector2(20.0, 0.0)
		var far_pos := cr.end + Vector2(300.0, 0.0)
		h.assert_true(cr.grow(120.0).has_point(edge_pos), "cull_rect.grow(120) includes edge bomb at end+(20,0)")
		h.assert_false(cr.grow(120.0).has_point(far_pos), "cull_rect.grow(120) excludes far bomb at end+(300,0)")
		abr_canvas.mode = "ground"
		arena.build_engine._delayed_bombs.clear()
		abr_canvas.queue_redraw()
		await h.step_frames(2)
		var q_empty := abr_canvas.last_ground_quads
		arena.build_engine.spawn_custom_bomb(far_pos, 2.0, 20.0, 120.0, "blast_detonate", Color("#FF7A6B"))
		abr_canvas.queue_redraw()
		await h.step_frames(2)
		var q_far := abr_canvas.last_ground_quads
		h.assert_eq(q_far, q_empty, "Far delayed bomb outside cull_rect.grow(120) emits 0 ground quads")
		arena.build_engine._delayed_bombs.clear()
		arena.build_engine.spawn_custom_bomb(edge_pos, 2.0, 20.0, 120.0, "blast_detonate", Color("#FF7A6B"))
		abr_canvas.queue_redraw()
		await h.step_frames(2)
		var q_edge := abr_canvas.last_ground_quads
		h.assert_eq(q_edge, q_empty + 3, "Edge delayed bomb inside cull_rect.grow(120) emits 3 telegraph quads in draw_ground_pass")
		abr_canvas.arena = null
		arena.set_process(true)
		GameState.manual_aim = false

	await _finish_with_cleanup(h, base_orphans, "t5_arena_batch_renderer_12_proj_reticle_gating_and_shader_cache")


# --- 15. Gap 6: AnimalRigRenderer 4x6 Accessories, CartoonRenderer Degenerate Guards & Player Redraw Wakeup ---

func _test_animal_rig_4x6_accessories_and_cartoon_degenerate_rects(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var prev_acc := SaveManager.equipped_accessory

	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	h._mount_root.add_child(vp)
	h._mounted.append(vp)
	var rig_canvas := _RigMatrixCanvas.new()
	vp.add_child(rig_canvas)
	rig_canvas.queue_redraw()
	await h.step_frames(2)

	# Also verify PlayerAnimal hit_flash & yuzu_scale wake up idle throttling
	var ctx := await _launch_arena(h, "capybara")
	if not ctx.is_empty():
		var arena := ctx["arena"] as BattleArena
		arena.player.hit_flash = 0.15
		arena.player.capy_yuzu_ult_timer = 0.25
		arena.player.queue_redraw()
		await h.step_frames(2)
		h.assert_lt(arena.player.hit_flash, 0.15, "PlayerAnimal hit_flash wakes redraw & decays cleanly")

	SaveManager.equipped_accessory = prev_acc
	await _finish_with_cleanup(h, base_orphans, "t5_animal_rig_4x6_accessories_and_cartoon_degenerate_rects")


# --- 16. Gap 7: VFXLayer Swap-Pop, Text Cache Eviction, Bubble Eviction, Unbatched Afterimage & Re-Entrant schedule_fx ---

func _test_vfx_layer_swap_pop_eviction_afterimage_and_reentrant_schedule(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var vfx := VFXLayer.new()
	h._mount_root.add_child(vfx)
	h._mounted.append(vfx)

	# 16A: 20 interleaved rings (10 @ 0.05s, 10 @ 0.50s) -> exact 10 survivors
	for i in range(20):
		vfx.spawn_ring(Vector2.ZERO, 10.0, 50.0, Color.WHITE, 4.0, 0.05 if (i % 2 == 0) else 0.50)
	vfx.step_vfx(0.08)
	h.assert_eq(vfx._rings.size(), 10, "Concurrent interleaved swap-pop leaves exact 10 long-life rings")

	# 16B: Unbatched Texture2D afterimage (atlas_key == "") + zero-duration non-NaN guard
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var custom_tex := ImageTexture.create_from_image(img)
	vfx.spawn_afterimage(custom_tex, Vector2(100, 100), 32.0, false, Color.WHITE, 0.0, "")
	vfx.spawn_ring(Vector2.ZERO, 5.0, 20.0, Color.WHITE, 2.0, 0.0)
	h.assert_ge(float(vfx._rings[vfx._rings.size() - 1]["max_life"]), 0.01, "Zero-duration ring clamps max_life >= 0.01 (no NaN)")
	await h.step_frames(1)

	# 16C: > 512 unique texts bound _text_size_cache_count <= 512
	for i in range(550):
		vfx._dmg_texts_this_frame = 0
		vfx.spawn_text(Vector2.ZERO, "t5_u_%d" % i, Color.WHITE, 14, 0.25, false)
	h.assert_le(vfx._text_size_cache_count, VFXLayer.MAX_TEXT_CACHE, "_text_size_cache_count bounded <= 512")

	# 16D: Full 18-text queue with 5 bubbles -> 6th bubble evicts oldest bubble and keeps 18 total
	vfx._texts.clear()
	for i in range(13):
		vfx._dmg_texts_this_frame = 0
		vfx.spawn_text(Vector2(float(i), 0), "dmg_%d" % i, Color.WHITE, 14, 1.0, false)
	for i in range(5):
		vfx.spawn_text(Vector2(0, float(i) * 40.0), "bubble_%d" % i, Color.WHITE, 16, 0.5 + float(i) * 0.2, true)
	h.assert_eq(vfx._texts.size(), BalanceConfig.MAX_VFX_TEXTS, "Text queue filled to 18")
	vfx.spawn_text(Vector2(0, 300), "bubble_6", Color.WHITE, 16, 2.0, true)
	h.assert_eq(vfx._texts.size(), BalanceConfig.MAX_VFX_TEXTS, "6th bubble maintains MAX_VFX_TEXTS=18")
	var has_b6 := false
	for tx in vfx._texts:
		if String(tx["text"]) == "bubble_6":
			has_b6 = true
			break
	h.assert_true(has_b6, "6th bubble is present after eviction")

	# 16D-2: Short-lived non-bubbles (0.2s) + 5 bubbles (1.0..1.8s) + 6th bubble (2.0s) -> NO double eviction (size==18, b_count==5, non-bubbles intact)
	vfx._texts.clear()
	for i in range(13):
		vfx._dmg_texts_this_frame = 0
		vfx.spawn_text(Vector2(float(i), 0), "short_dmg_%d" % i, Color.WHITE, 14, 0.2, false)
	for i in range(5):
		vfx.spawn_text(Vector2(0, float(i) * 40.0), "sbubble_%d" % i, Color.WHITE, 16, 1.0 + float(i) * 0.2, true)
	h.assert_eq(vfx._texts.size(), BalanceConfig.MAX_VFX_TEXTS, "Short-dmg queue filled to 18")
	vfx.spawn_text(Vector2(0, 320), "sbubble_6", Color.WHITE, 16, 2.0, true)
	h.assert_eq(vfx._texts.size(), BalanceConfig.MAX_VFX_TEXTS, "6th bubble with short non-bubbles must NOT double-evict (_texts.size()==18)")
	var b_cnt := 0
	var dmg_cnt := 0
	var has_sb0 := false
	var has_sb6 := false
	for tx in vfx._texts:
		if bool(tx.get("bubble", false)):
			b_cnt += 1
			if String(tx["text"]) == "sbubble_0":
				has_sb0 = true
			elif String(tx["text"]) == "sbubble_6":
				has_sb6 = true
		else:
			dmg_cnt += 1
	h.assert_eq(b_cnt, 5, "Bubble count capped at exactly 5")
	h.assert_eq(dmg_cnt, 13, "All 13 short-lived non-bubble texts stay intact")
	h.assert_false(has_sb0, "Oldest bubble (sbubble_0) evicted first")
	h.assert_true(has_sb6, "New 6th bubble (sbubble_6) inserted")

	# 16D-3: Additive VFX sprite glow pass draw check (_on_draw_glow_layer)
	vfx.spawn_vfx_sprite("hit_flash", Vector2(120.0, 120.0), 64.0, 0.0, 0.0, 0.0, Color.WHITE, 0.5, 1.0, true)
	await h.step_frames(1)

	# 16E: 30 schedule_fx calls clamp to 24 & re-entrant schedule_fx fires on next step_vfx
	vfx._scheduled.clear()
	var fired := {"count": 0, "reentrant": 0}
	for i in range(30):
		vfx.schedule_fx(0.01, func():
			fired["count"] = int(fired["count"]) + 1
			if int(fired["count"]) == 1:
				vfx.schedule_fx(0.01, func():
					fired["reentrant"] = int(fired["reentrant"]) + 1
				)
		)
	h.assert_eq(vfx._scheduled.size(), 24, "schedule_fx clamped at 24")
	vfx.step_vfx(0.02)
	h.assert_eq(int(fired["count"]), 24, "All 24 scheduled callbacks executed")
	vfx.step_vfx(0.02)
	h.assert_eq(int(fired["reentrant"]), 1, "Re-entrant scheduled callback executed on next step_vfx")

	await _finish_with_cleanup(h, base_orphans, "t5_vfx_layer_swap_pop_eviction_afterimage_and_reentrant_schedule")


# --- 17. Gap 8 & Bug 13: E2EHarness Reset Completeness & Runner Tier 5 Contract ---

func _test_harness_reset_and_runner_tier5_contract(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()

	# 17A: cleanup_mounted() resets paused & Engine.time_scale
	h._tree.paused = true
	Engine.time_scale = 0.25
	await h.cleanup_mounted()
	h.assert_false(h._tree.paused, "cleanup_mounted must reset SceneTree.paused = false")
	h.assert_near(Engine.time_scale, 1.0, 0.001, "cleanup_mounted must reset Engine.time_scale = 1.0")

	# 17B: reset_clean_save() resets paused & Engine.time_scale
	h._tree.paused = true
	Engine.time_scale = 0.35
	h.reset_clean_save()
	h.assert_false(h._tree.paused, "reset_clean_save must reset SceneTree.paused = false")
	h.assert_near(Engine.time_scale, 1.0, 0.001, "reset_clean_save must reset Engine.time_scale = 1.0")

	# 17C: Verify run_e2e.gd Tier 5 discovery regex & CLI parser contract
	var RunnerScript: GDScript = load("res://tests/e2e/run_e2e.gd")
	var runner_inst: Node = RunnerScript.new()
	runner_inst._parse_tier_tokens("5")
	h.assert_eq(runner_inst._opt_tiers, [5], "run_e2e _parse_tier_tokens('5') accepts Tier 5")
	h.assert_eq(runner_inst._discovery_errors.size(), 0, "Tier 5 produces 0 discovery errors")
	runner_inst._parse_tier_tokens("0,99,abc")
	h.assert_eq(runner_inst._discovery_errors.size(), 3, "Out-of-range/invalid tiers (0, 99, abc) remain rejected")
	var rx := RegEx.new()
	rx.compile("^tier[1-5]_.*\\.gd(\\.remap)?$")
	h.assert_true(rx.search("tier5_core_arena_state.gd") != null, "Tier 5 regex matches tier5_core_arena_state.gd")
	h.assert_true(rx.search("tier5_ui_rendering_vfx.gd") != null, "Tier 5 regex matches tier5_ui_rendering_vfx.gd")
	runner_inst.free()

	await _finish_with_cleanup(h, base_orphans, "t5_harness_reset_and_runner_tier5_contract")
