extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 1


func get_module_name() -> String:
	return "tier1_meta_controls_stability"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	# F8: Meta-Progression, Save, Ascension & Bounties (6 tests)
	runner.add_test(1, "F8", "f8_atomic_json_save_and_bak_recovery", _wrap("f8_atomic_json_save_and_bak_recovery"))
	runner.add_test(1, "F8", "f8_workshop_six_upgrades_and_six_accessories", _wrap("f8_workshop_six_upgrades_and_six_accessories"))
	runner.add_test(1, "F8", "f8_post_cap_run_boons_sink_ui_and_run_effect", _wrap("f8_post_cap_run_boons_sink_ui_and_run_effect"))
	runner.add_test(1, "F8", "f8_ascension_sequential_unlock_and_combined_mults", _wrap("f8_ascension_sequential_unlock_and_combined_mults"))
	runner.add_test(1, "F8", "f8_bounties_achievements_and_codex_persistence", _wrap("f8_bounties_achievements_and_codex_persistence"))
	runner.add_test(1, "F8", "f8_endless_mode_loop_escalation", _wrap("f8_endless_mode_loop_escalation"))

	# F9: Controls, Keybinds, Focus & UI/HUD UX (6 tests)
	runner.add_test(1, "F9", "f9_global_ui_focus_and_keyboard_gamepad_navigation", _wrap("f9_global_ui_focus_and_keyboard_gamepad_navigation"))
	runner.add_test(1, "F9", "f9_physical_keycode_ime_safety_and_multikey_preserve", _wrap("f9_physical_keycode_ime_safety_and_multikey_preserve"))
	runner.add_test(1, "F9", "f9_dynamic_key_prompts_after_rebind", _wrap("f9_dynamic_key_prompts_after_rebind"))
	runner.add_test(1, "F9", "f9_modal_safety_no_backdrop_close_and_disabled_locked_alt", _wrap("f9_modal_safety_no_backdrop_close_and_disabled_locked_alt"))
	runner.add_test(1, "F9", "f9_hud_mouse_filters_and_buff_indicators", _wrap("f9_hud_mouse_filters_and_buff_indicators"))
	runner.add_test(1, "F9", "f9_hud_non_overlap_and_bounds_at_1280x720", _wrap("f9_hud_non_overlap_and_bounds_at_1280x720"))

	# F10: Stability, Error/Leak-Free & High-Load (5 tests)
	runner.add_test(1, "F10", "f10_boot_to_arena_to_cleanup_zero_orphan_leaks", _wrap("f10_boot_to_arena_to_cleanup_zero_orphan_leaks"))
	runner.add_test(1, "F10", "f10_high_load_115_enemies_boss_120_frames", _wrap("f10_high_load_115_enemies_boss_120_frames"))
	runner.add_test(1, "F10", "f10_rapid_scene_transitions_stress", _wrap("f10_rapid_scene_transitions_stress"))
	runner.add_test(1, "F10", "f10_audiosynth_teardown_and_pause_sync", _wrap("f10_audiosynth_teardown_and_pause_sync"))
	runner.add_test(1, "F10", "f10_spatial_grid_and_vfx_caps_under_burst", _wrap("f10_spatial_grid_and_vfx_caps_under_burst"))


func _launch_arena(h: E2EHarnessClass, hero_id: String = "shiba", mode_id: String = "normal") -> Dictionary:
	var main := await h.boot_main()
	if not is_instance_valid(main):
		return {"main": null, "arena": null}
	GameState.start_new_run(hero_id, mode_id, 0, "default")
	main._start_open_world_run()
	await h.step_frames(2)
	var arena: BattleArena = main._current_arena
	if is_instance_valid(arena):
		arena.swarm_director.spawn_timer = 999.0
		arena.swarm_director.surge_timer = 999.0
		arena.swarm_director.street_event_timer = 999.0
		for e in arena._enemies:
			if is_instance_valid(e):
				e.dead = true
	await h.step_frames(1)
	return {"main": main, "arena": arena}


func _check_buttons_focusable(h: E2EHarnessClass, root: Node, ctx_label: String) -> void:
	var btns := h.find_nodes_by_class(root, "Button")
	var checked := 0
	for n in btns:
		var btn := n as Button
		if btn == null or not btn.is_visible_in_tree() or btn.disabled:
			continue
		checked += 1
		h.assert_eq(btn.focus_mode, Control.FOCUS_ALL, "%s button '%s' must have Control.FOCUS_ALL" % [ctx_label, btn.text])
		var sb := btn.get_theme_stylebox("focus")
		h.assert_false(sb is StyleBoxEmpty, "%s button '%s' must have visible non-empty focus StyleBox" % [ctx_label, btn.text])
	h.assert_gt(checked, 0, "%s must have >= 1 visible enabled button" % ctx_label)


# ==============================================================================
# F8: Meta-Progression, Save, Ascension & Bounties
# ==============================================================================

func f8_atomic_json_save_and_bak_recovery(h: E2EHarnessClass) -> void:
	h.assert_ne(SaveManager.save_path, SaveManager.SAVE_PATH, "Save path must be isolated")
	SaveManager.sunflowers = 150
	SaveManager.save_now()
	h.assert_true(FileAccess.file_exists(SaveManager.save_path), "Primary save file written")

	# Second save shifts 150 -> .bak and writes 220 to primary
	SaveManager.sunflowers = 220
	SaveManager.save_now()
	h.assert_true(FileAccess.file_exists(SaveManager.save_path + ".bak"), ".bak backup created on second save")

	# Corrupt primary save file, reload -> must recover 150 from .bak
	var f := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	f.store_string("{broken json!!!")
	f.flush()
	f.close()

	SaveManager.sunflowers = 0
	SaveManager.load_save()
	h.assert_eq(SaveManager.sunflowers, 150, "load_save() recovers 150 Sunflowers from .bak on corrupt primary")
	h.assert_true(GameState.get_stats().is_read_only(), "B15: GameState.get_stats() returns read-only snapshot")
	await h.cleanup_mounted()


func f8_workshop_six_upgrades_and_six_accessories(h: E2EHarnessClass) -> void:
	h.assert_eq(SaveManager.META_UPGRADES.size(), 6, "Must have 6 Workshop upgrades")
	h.assert_eq(SaveManager.ACCESSORIES.size(), 6, "Must have 6 Accessories")
	SaveManager.sunflowers += 10000

	# Buy first upgrade & first locked accessory via TitleScreen UI
	var main := await h.boot_main()
	var ts := h.find_nodes_by_class(main, "TitleScreen")[0]
	h.assert_true(await h.click_button_by_text(ts, "阳光工坊"), "Open Workshop")
	await h.step_frames(3)
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "升级"), "Click Workshop upgrade button")
	await h.step_frames(2)
	var any_lv1 := false
	for up in SaveManager.META_UPGRADES:
		if SaveManager.get_meta_level(String(up["id"])) >= 1:
			any_lv1 = true
			break
	h.assert_true(any_lv1, "UI click upgrades a Workshop meta upgrade to Lv.1")

	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "萌宠装扮屋"), "Open Wardrobe tab")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "65 解锁"), "Unlock acc_crown via UI")
	await h.step_frames(2)
	h.assert_eq(SaveManager.equipped_accessory, "acc_crown", "Unlocking accessory via UI equips it")
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "✖ 关闭"), "Close Workshop")

	# Max all 6 upgrades to Lv.5 & unlock all 6 accessories
	for up in SaveManager.META_UPGRADES:
		var uid := String(up["id"])
		while SaveManager.get_meta_level(uid) < int(up["max_lv"]):
			h.assert_true(SaveManager.buy_meta_upgrade(uid), "Upgrade %s purchases cleanly" % uid)
		h.assert_false(SaveManager.buy_meta_upgrade(uid), "Upgrade %s rejects beyond Lv.5" % uid)

	for acc in SaveManager.ACCESSORIES:
		var aid := String(acc["id"])
		h.assert_true(SaveManager.buy_or_equip_accessory(aid), "Accessory %s unlocks/equips cleanly" % aid)
		h.assert_true(SaveManager.is_accessory_unlocked(aid), "Accessory %s unlocked" % aid)

	var bonuses := SaveManager.get_meta_bonuses("shiba")
	h.assert_gt(float(bonuses.get("max_hp", 0.0)), 60.0, "Maxed meta_hp reflects in get_meta_bonuses")
	h.assert_gt(float(bonuses.get("move_speed", 0.0)), 60.0, "Maxed meta_spd + scarf reflects in get_meta_bonuses")
	await h.cleanup_mounted()


func f8_post_cap_run_boons_sink_ui_and_run_effect(h: E2EHarnessClass) -> void:
	SaveManager.sunflowers += 10000
	for up in SaveManager.META_UPGRADES:
		var uid := String(up["id"])
		while SaveManager.get_meta_level(uid) < int(up["max_lv"]):
			SaveManager.buy_meta_upgrade(uid)
	for acc in SaveManager.ACCESSORIES:
		SaveManager.buy_or_equip_accessory(String(acc["id"]))

	SaveManager.sunflowers = 100
	var main := await h.boot_main()
	var ts := h.find_nodes_by_class(main, "TitleScreen")[0]
	h.assert_true(await h.click_button_by_text(ts, "阳光工坊"), "Open Workshop")
	await h.step_frames(3)

	# Buy boon_starter_coin (25 SF) and boon_voucher (30 SF) from visible Workshop UI row
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "25 备战"), "Buy boon_starter_coin in Workshop UI")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "30 备战"), "Buy boon_voucher in Workshop UI")
	await h.step_frames(2)
	h.assert_eq(SaveManager.sunflowers, 45, "Sunflowers deducted by 25+30=55")
	h.assert_eq(SaveManager.get_run_boon_count("boon_starter_coin"), 1, "boon_starter_coin reserve is 1")
	h.assert_eq(SaveManager.get_run_boon_count("boon_voucher"), 1, "boon_voucher reserve is 1")
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "✖ 关闭"), "Close Workshop")
	await h.step_frames(2)

	# Launch run -> boons consumed and apply start_coins (35) + bonus_rerolls (2) + bonus_banishes (1)
	main._on_start_run("shiba", "normal")
	await h.step_frames(2)
	h.assert_ge(GameState.quiet_coins, 35, "boon_starter_coin grants +35 starting quiet_coins")
	h.assert_ge(GameState.draft_rerolls, BalanceConfig.BASE_DRAFT_REROLLS + 2, "boon_voucher grants +2 bonus rerolls")
	h.assert_ge(GameState.draft_banishes, BalanceConfig.BASE_DRAFT_BANISHES + 1, "boon_voucher grants +1 bonus banish")
	h.assert_eq(SaveManager.get_run_boon_count("boon_starter_coin"), 0, "1 charge consumed on run start")
	h.assert_eq(SaveManager.get_run_boon_count("boon_voucher"), 0, "1 voucher charge consumed on run start")
	await h.cleanup_mounted()


func f8_ascension_sequential_unlock_and_combined_mults(h: E2EHarnessClass) -> void:
	h.assert_eq(SaveManager.max_ascension_unlocked, 0, "Clean save starts at max_ascension_unlocked == 0")
	var loss_res := SaveManager.record_run_result({
		"is_victory": false, "animal_id": "shiba", "game_mode": "normal", "ascension": 0,
	})
	h.assert_false(bool(loss_res.get("ascension_unlocked", true)), "Defeat does not unlock Ascension")
	h.assert_eq(SaveManager.max_ascension_unlocked, 0, "Defeat keeps max_ascension_unlocked == 0")

	var win0 := SaveManager.record_run_result({
		"is_victory": true, "animal_id": "shiba", "game_mode": "normal", "ascension": 0,
	})
	h.assert_true(bool(win0.get("ascension_unlocked", false)), "Winning Lv.0 returns ascension_unlocked == true")
	h.assert_eq(SaveManager.max_ascension_unlocked, 1, "Winning Lv.0 unlocks Ascension 1")

	GameState.game_mode = "hard"
	GameState.ascension_level = 5
	var m := GameState.get_combined_difficulty_mults()
	h.assert_ge(float(m["enemy_hp_mult"]), 1.0, "Hard+Asc5 HP mult >= 1.0")
	h.assert_le(float(m["enemy_hp_mult"]), 2.05, "Hard+Asc5 HP mult bounded <= 2.05")
	h.assert_le(float(m["enemy_spd_mult"]), 1.28, "Hard+Asc5 speed mult bounded <= 1.28")
	h.assert_le(float(m["tower_hp_mult"]), 1.80, "Hard+Asc5 tower HP mult bounded <= 1.80")
	await h.cleanup_mounted()


func f8_bounties_achievements_and_codex_persistence(h: E2EHarnessClass) -> void:
	h.assert_eq(SaveManager.BOUNTY_POOL.size(), 11, "Must have 11 Bounties in pool")
	h.assert_eq(SaveManager.ACHIEVEMENTS.size(), 12, "Must have 12 Achievements")

	SaveManager.record_enemy_kill("alarm")
	SaveManager.record_enemy_kill("drone")
	SaveManager.record_fusion_discovered("volt_blast")
	SaveManager.record_evolution_discovered("evo_shiba_quake")
	SaveManager.try_unlock_achievement("first_tower")

	var active_b := SaveManager.get_active_bounty_list()
	h.assert_eq(active_b.size(), 3, "3 active bounties rolled")

	# Deterministically satisfy active bounty #0 (plus generic high run metrics)
	var b0: Dictionary = active_b[0]
	var run_hero := String(b0.get("hero", "shiba")) if String(b0.get("type", "")) == "hero" else "shiba"
	var run_mode := "endless" if String(b0.get("type", "")) == "endless_sec" else "normal"
	var res := SaveManager.record_run_result({
		"is_victory": true, "animal_id": run_hero, "game_mode": run_mode,
		"kills": 200, "elites": 4, "towers": 6, "props": 15, "silence": 3, "max_combo": 130,
		"elapsed": 200.0, "buddies": {"hedgehog": 5, "frog": 2, "bunny": 2},
		"synergies": ["demo_crew", "full_parade"], "fusions": ["volt_blast"],
		"evolutions": ["evo_shiba_quake"], "quiet_coins": 10,
	})
	h.assert_ge(Array(res.get("completed_bounties", [])).size(), 1, "At least 1 active bounty (%s) must complete deterministically" % String(b0.get("id", "")))
	h.assert_gt(int(res.get("bounty_earned", 0)), 0, "Completed bounty must award bounty_earned > 0 Sunflowers")
	h.assert_eq(SaveManager.get_active_bounty_list().size(), 3, "Completed bounty replenishes active bounties back to 3")
	h.assert_eq(int(SaveManager.enemy_kills_by_type.get("alarm", 0)), 1, "Codex tracks enemy_kills_by_type")
	h.assert_true("volt_blast" in SaveManager.discovered_fusions, "Codex tracks discovered_fusions")
	h.assert_true("evo_shiba_quake" in SaveManager.discovered_evolutions, "Codex tracks discovered_evolutions")
	h.assert_eq(SaveManager.run_history.size(), 1, "Run history records completed run")
	h.assert_true(SaveManager.is_achievement_unlocked("first_win"), "Victory unlocks first_win")
	h.assert_true(SaveManager.is_achievement_unlocked("combo_120"), "Max combo 130 unlocks combo_120")
	h.assert_gt(Array(res.get("new_achievements", [])).size(), 0, "Summary reports newly unlocked achievements")
	await h.cleanup_mounted()


func f8_endless_mode_loop_escalation(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "endless")
	var arena: BattleArena = ctx["arena"]
	h.assert_eq(GameState.game_mode, "endless", "Endless mode active")

	var diff0 := arena.swarm_director.get_difficulty()
	arena._spawn_final_boss()
	h.assert_true(arena._boss_spawned and is_instance_valid(arena._boss_ref), "Endless Final Boss spawns")
	arena._damage_enemy(arena._boss_ref, 999999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0, false, true)
	await h.step_seconds(0.25)

	h.assert_false(arena._run_ended, "Endless Boss kill continues run instead of ending")
	h.assert_false(arena._extraction_active, "Endless Boss kill loops instead of spawning Extraction Gate")
	h.assert_eq(GameState.endless_loops, 1, "Endless Boss kill increments endless_loops to 1")
	h.assert_true(SaveManager.is_achievement_unlocked("endless_loop"), "Endless loop 1 unlocks endless_loop achievement")
	h.assert_gt(arena.swarm_director.get_difficulty(), diff0, "Endless loop increases SwarmDirector difficulty")
	await h.cleanup_mounted()


# ==============================================================================
# F9: Controls, Keybinds, Focus & UI/HUD UX
# ==============================================================================

func _is_focus_contained_in(modal: Control, vp: Viewport) -> bool:
	var fo := vp.gui_get_focus_owner()
	return fo != null and (fo == modal or modal.is_ancestor_of(fo))


func f9_global_ui_focus_and_keyboard_gamepad_navigation(h: E2EHarnessClass) -> void:
	var main := await h.boot_main()
	var vp := main.get_viewport()
	var ts := h.find_nodes_by_class(main, "TitleScreen")[0]
	_check_buttons_focusable(h, ts, "TitleScreen")

	# 1. TitleScreen: Tab & Gamepad D-Pad focus traversal + Enter/A confirm
	await h.tap_key(KEY_TAB, 1)
	var f1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var f2 := vp.gui_get_focus_owner()
	h.assert_true(f1 != null and f2 != null and f1 != f2, "KEY_TAB must traverse focus across TitleScreen buttons")

	h.send_joy_button(JOY_BUTTON_DPAD_DOWN, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_DPAD_DOWN, false, 0)
	await h.step_frames(1)
	var f_dpad := vp.gui_get_focus_owner()
	h.assert_true(f_dpad != null and f_dpad != f2, "JOY_BUTTON_DPAD_DOWN must move focus on TitleScreen")

	var play_btn := h.find_button_by_text(ts, "开始暴走")
	if play_btn != null:
		play_btn.grab_focus()
		await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_A, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_A, false, 0)
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "TitleSelectScreen").size(), 1, "TitleScreen JOY_BUTTON_A must enter TitleSelectScreen")
	if h.find_nodes_by_class(main, "TitleSelectScreen").size() != 1:
		await h.click_button_by_text(ts, "开始暴走")
		await h.step_frames(3)
		if h.find_nodes_by_class(main, "TitleSelectScreen").size() != 1:
			await h.cleanup_mounted()
			return

	# 2. TitleSelectScreen: Focusable + Tab + D-Pad focus + RB hero switch + A launch
	var sel := h.find_nodes_by_class(main, "TitleSelectScreen")[0] as TitleSelectScreen
	_check_buttons_focusable(h, sel, "TitleSelectScreen")
	await h.tap_key(KEY_TAB, 1)
	var s1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var s2 := vp.gui_get_focus_owner()
	h.assert_true(s1 != null and s2 != null and s1 != s2, "KEY_TAB must traverse focus across TitleSelectScreen buttons")
	var hero_before := sel.selected_id
	h.send_joy_button(JOY_BUTTON_RIGHT_SHOULDER, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_RIGHT_SHOULDER, false, 0)
	await h.step_frames(2)
	h.assert_ne(sel.selected_id, hero_before, "TitleSelectScreen RB switches hero")

	var launch_btn := h.find_button_by_text(sel, "出发毛绒大暴走")
	if launch_btn != null:
		launch_btn.grab_focus()
		await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_A, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_A, false, 0)
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 1, "TitleSelectScreen JOY_BUTTON_A launches BattleArena")
	if h.find_nodes_by_class(main, "BattleArena").size() != 1:
		main._on_start_run("shiba", "normal")
		await h.step_frames(2)

	var arena: BattleArena = main._current_arena
	arena.swarm_director.spawn_timer = 999.0

	# 3. DraftModal: Focusable, Tab containment, Banish keyboard/gamepad shortcut, KEY_1 pick
	arena._open_draft_overlay(false)
	await h.step_seconds(0.46)
	_check_buttons_focusable(h, arena._draft_modal, "DraftModal")
	await h.tap_key(KEY_TAB, 1)
	var df1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var df2 := vp.gui_get_focus_owner()
	h.assert_true(_is_focus_contained_in(arena._draft_modal, vp) and df1 != df2, "DraftModal Tab focus must move & stay contained inside modal")

	var ban_before := GameState.draft_banishes
	for ban_k in [KEY_X, KEY_B]:
		if GameState.draft_banishes < ban_before:
			break
		await h.tap_key(ban_k, 1)
		await h.step_frames(2)
	h.assert_lt(GameState.draft_banishes, ban_before, "DraftModal must support a keyboard Banish shortcut")
	await h.step_seconds(0.18)

	var ban_gp_before := GameState.draft_banishes
	for ci in range(arena._draft_modal._choices.size()):
		if bool((arena._draft_modal._choices[ci] as Dictionary).get("can_banish", false)):
			if ci < arena._draft_modal._pick_btns.size() and is_instance_valid(arena._draft_modal._pick_btns[ci]):
				arena._draft_modal._pick_btns[ci].grab_focus()
				arena._draft_modal._focused_card_idx = ci
			break
	for ban_jb in [JOY_BUTTON_X]:
		if GameState.draft_banishes < ban_gp_before:
			break
		h.send_joy_button(ban_jb, true, 0)
		await h.step_frames(1)
		h.send_joy_button(ban_jb, false, 0)
		await h.step_frames(2)
	h.assert_lt(GameState.draft_banishes, ban_gp_before, "DraftModal must support a gamepad Banish shortcut")
	await h.step_seconds(0.18)

	await h.tap_key(KEY_1, 1)
	await h.step_frames(2)
	h.assert_false(arena._draft_open, "DraftModal KEY_1 picks card and closes modal")
	if arena._draft_open:
		arena._draft_open = false
		arena._draft_modal.close_draft()

	# 4. Shrine DraftModal: JOY_BUTTON_B MUST decline instead of picking card #3!
	var curse_choices := GameState.roll_curse_choices(3)
	arena._draft_open = true
	arena._draft_is_chest = false
	arena._draft_is_evo = false
	arena._shrine_draft_active = true
	arena._draft_modal.open_draft(false, curse_choices, false, "shrine")
	await h.step_seconds(0.46)
	var ranks_before_shrine := GameState.upgrade_ranks.duplicate()
	h.send_joy_button(JOY_BUTTON_B, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_B, false, 0)
	await h.step_frames(2)
	h.assert_false(arena._draft_open, "JOY_BUTTON_B must decline and close shrine DraftModal")
	h.assert_eq(GameState.upgrade_ranks, ranks_before_shrine, "JOY_BUTTON_B declining shrine DraftModal must NOT pick card #3")
	if arena._draft_open:
		arena._draft_open = false
		arena._shrine_draft_active = false
		arena._draft_modal.close_draft()

	# 5. StreetShrineModal: Focusable, Tab containment, JOY_BUTTON_B leave
	var shrine := arena._spawn_prop("street_shrine", arena.player.position + Vector2(360, 0))
	arena._open_street_shrine(shrine)
	await h.step_seconds(0.30)
	_check_buttons_focusable(h, arena._shrine_modal, "StreetShrineModal")
	await h.tap_key(KEY_TAB, 1)
	var sf1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var sf2 := vp.gui_get_focus_owner()
	h.assert_true(_is_focus_contained_in(arena._shrine_modal, vp) and sf1 != sf2, "StreetShrineModal Tab focus must move & stay contained inside modal")
	h.send_joy_button(JOY_BUTTON_B, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_B, false, 0)
	await h.step_frames(2)
	h.assert_false(arena._shrine_open, "StreetShrineModal JOY_BUTTON_B closes shrine cleanly")
	if arena._shrine_open:
		arena._shrine_modal.close_shrine()

	# 6. StreetShopModal: Focusable, Tab containment, D-Pad navigation, JOY_BUTTON_B close
	arena._open_street_shop(1, false)
	await h.step_seconds(0.30)
	_check_buttons_focusable(h, arena._shop_modal, "StreetShopModal")
	await h.tap_key(KEY_TAB, 1)
	var shf1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var shf2 := vp.gui_get_focus_owner()
	h.assert_true(_is_focus_contained_in(arena._shop_modal, vp) and shf1 != shf2, "StreetShopModal Tab focus must move & stay contained inside modal")
	var shop_idx0 := arena._shop_modal._focus_idx
	h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, false, 0)
	await h.step_frames(1)
	h.assert_ne(arena._shop_modal._focus_idx, shop_idx0, "StreetShopModal D-Pad Right moves focused slot")
	h.send_joy_button(JOY_BUTTON_B, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_B, false, 0)
	await h.step_frames(2)
	h.assert_false(arena._shop_open, "StreetShopModal JOY_BUTTON_B closes shop cleanly")
	if arena._shop_open:
		arena._shop_modal.close_shop()

	# 7. PauseModal & SettingsModal: Focusable, Tab/D-Pad containment, ESC/B close
	arena._toggle_pause()
	await h.step_frames(3)
	_check_buttons_focusable(h, arena._pause_modal, "PauseModal")
	await h.tap_key(KEY_TAB, 1)
	var pf1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var pf2 := vp.gui_get_focus_owner()
	h.assert_true(_is_focus_contained_in(arena._pause_modal, vp) and pf1 != pf2, "PauseModal Tab focus must move & stay contained inside modal")
	h.send_joy_button(JOY_BUTTON_DPAD_DOWN, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_DPAD_DOWN, false, 0)
	await h.step_frames(1)
	h.assert_true(_is_focus_contained_in(arena._pause_modal, vp), "PauseModal D-Pad focus stays contained inside modal")

	arena._settings_modal.open_modal()
	await h.step_frames(3)
	_check_buttons_focusable(h, arena._settings_modal, "SettingsModal")
	await h.tap_key(KEY_TAB, 1)
	var stf1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var stf2 := vp.gui_get_focus_owner()
	h.assert_true(_is_focus_contained_in(arena._settings_modal, vp) and stf1 != stf2, "SettingsModal Tab focus must move & stay contained inside modal")
	await h.tap_key(KEY_ESCAPE, 1)
	await h.step_frames(2)
	h.assert_false(arena._settings_modal.visible, "SettingsModal ESC closes modal cleanly")
	if arena._settings_modal.visible:
		arena._settings_modal.close_modal()

	h.send_joy_button(JOY_BUTTON_B, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_B, false, 0)
	await h.step_frames(2)
	h.assert_false(arena._paused, "PauseModal JOY_BUTTON_B resumes gameplay")
	if arena._paused:
		arena._toggle_pause()

	# 8. ResultScreen: Focusable, Tab/D-Pad traversal, JOY_BUTTON_A Retry
	arena._finish_run(false)
	await h.step_seconds(0.40)
	var res := h.find_nodes_by_class(main, "ResultScreen")[0]
	_check_buttons_focusable(h, res, "ResultScreen")
	await h.tap_key(KEY_TAB, 1)
	var rf1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	var rf2 := vp.gui_get_focus_owner()
	h.assert_true(rf1 != null and rf2 != null and rf1 != rf2, "ResultScreen KEY_TAB traverses focus across buttons")
	var retry_btn := h.find_button_by_text(res, "再暴走一局")
	if retry_btn != null:
		retry_btn.grab_focus()
		await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_A, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_A, false, 0)
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 1, "ResultScreen JOY_BUTTON_A triggers Retry")
	await h.cleanup_mounted()


func f9_physical_keycode_ime_safety_and_multikey_preserve(h: E2EHarnessClass) -> void:
	var main := await h.boot_main()

	# 1. IME-safe physical_keycode-only (keycode=0) Enter on TitleScreen -> TitleSelectScreen
	await h.tap_key(0, 1, KEY_ENTER)
	await h.step_frames(3)
	var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
	h.assert_eq(selects.size(), 1, "TitleScreen must respond to keycode=0 + physical_keycode=KEY_ENTER (IME safety)")
	if selects.size() == 1:
		var sel: TitleSelectScreen = selects[0] as TitleSelectScreen
		var prev_hero := sel.selected_id
		await h.tap_key(0, 1, KEY_2)
		await h.step_frames(2)
		h.assert_ne(sel.selected_id, prev_hero, "TitleSelectScreen must respond to keycode=0 + physical_keycode=KEY_2")

	# 2. Rebind active_skill -> KEY_G via SettingsModal, verify multi-key ultimate_skill [KEY_E, KEY_Q] preserved!
	main._show_title_screen()
	await h.step_frames(2)
	var ts := h.find_nodes_by_class(main, "TitleScreen")[0]
	h.assert_true(await h.click_button_by_text(ts, "⚙️ 设置"), "Open SettingsModal")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._settings_modal, "Space"), "Click active_skill rebind button")
	await h.step_frames(1)
	await h.tap_key(0, 1, KEY_G)
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._settings_modal, "✅ 完成"), "Close SettingsModal")
	await h.step_frames(2)

	var ult_keys := []
	for ev in InputMap.action_get_events("ultimate_skill"):
		if ev is InputEventKey:
			ult_keys.append(int((ev as InputEventKey).physical_keycode))
	h.assert_true((KEY_E in ult_keys) and (KEY_Q in ult_keys), "Rebinding active_skill must preserve multi-key defaults [KEY_E, KEY_Q] on ultimate_skill")

	# 3. In BattleArena: physical_keycode=KEY_M toggles minimap, physical_keycode=KEY_1 in Draft & Shop
	main._on_start_run("shiba", "normal")
	await h.step_frames(2)
	var arena: BattleArena = main._current_arena
	var mm_before := bool(SaveManager.get_setting("show_minimap", true))
	await h.tap_key(0, 1, KEY_M)
	await h.step_frames(1)
	h.assert_ne(bool(SaveManager.get_setting("show_minimap", true)), mm_before, "BattleArena [M] minimap toggle must accept physical_keycode=KEY_M with keycode=0")

	arena._open_draft_overlay(false)
	await h.step_seconds(0.46)
	await h.tap_key(0, 1, KEY_1)
	await h.step_frames(2)
	h.assert_false(arena._draft_open, "DraftModal must accept keycode=0 + physical_keycode=KEY_1")

	arena._open_street_shop(1, false)
	await h.step_seconds(0.30)
	await h.tap_key(0, 1, KEY_ESCAPE)
	await h.step_frames(2)
	h.assert_false(arena._shop_open, "StreetShopModal must accept keycode=0 + physical_keycode=KEY_ESCAPE")

	# 4. ResultScreen physical_keycode=KEY_ENTER -> Retry
	arena._finish_run(false)
	await h.step_seconds(0.40)
	await h.tap_key(0, 1, KEY_ENTER)
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 1, "ResultScreen must accept keycode=0 + physical_keycode=KEY_ENTER")
	await h.cleanup_mounted()


func f9_dynamic_key_prompts_after_rebind(h: E2EHarnessClass) -> void:
	SaveManager.set_setting("keybinds", {"active_skill": KEY_G, "ultimate_skill": KEY_C})
	GameState.apply_custom_keybinds()

	var main := await h.boot_main()
	main._show_character_select()
	await h.step_frames(3)
	var sel := h.find_nodes_by_class(main, "TitleSelectScreen")[0] as TitleSelectScreen
	h.assert_true(sel._skill_label.text.contains("[G]"), "TitleSelectScreen skill label must dynamically display [G]")
	h.assert_false(sel._skill_label.text.contains("[Space]"), "TitleSelectScreen skill label must not show stale [Space]")
	h.assert_true(sel._ult_label.text.contains("[C]"), "TitleSelectScreen ult label must dynamically display [C]")
	h.assert_false(sel._ult_label.text.contains("[E]"), "TitleSelectScreen ult label must not show stale [E]")

	main._on_start_run("shiba", "normal")
	await h.step_frames(2)
	var arena: BattleArena = main._current_arena
	h.assert_true(arena.hud._skill_btn.text.contains("[G]"), "BattleHUD skill button displays [G]")
	h.assert_true(arena.hud._ult_btn.text.contains("[C]"), "BattleHUD ult button displays [C]")
	h.assert_true(arena.hud._tutorial_label.text.contains("[G]"), "BattleHUD tutorial step 0 must dynamically display [G] instead of hardcoded [Space]")
	arena.hud.advance_tutorial(2)
	h.assert_true(arena.hud._tutorial_label.text.contains("[C]"), "BattleHUD tutorial step 2 must dynamically display [C] instead of hardcoded [E]")

	arena._toggle_pause()
	await h.step_frames(2)
	h.assert_true(arena._pause_modal._hint_label.text.contains("[G]") and arena._pause_modal._hint_label.text.contains("[C]"), "PauseModal hint label displays [G] and [C]")
	await h.cleanup_mounted()


func f9_modal_safety_no_backdrop_close_and_disabled_locked_alt(h: E2EHarnessClass) -> void:
	# 1. Locked alt loadout button in TitleSelectScreen must be disabled == true
	var main := await h.boot_main()
	main._show_character_select()
	await h.step_frames(3)
	var sel := h.find_nodes_by_class(main, "TitleSelectScreen")[0] as TitleSelectScreen
	var alt_btn: Button = sel._loadout_btns.get("alt", null)
	h.assert_ne(alt_btn, null, "Alt loadout button exists")
	if alt_btn != null:
		h.assert_true(alt_btn.disabled, "Locked alt loadout button must report disabled == true")

	# 2. Backdrop click outside _card on PauseModal and SettingsModal must NOT dismiss
	main._on_start_run("shiba", "normal")
	await h.step_frames(2)
	var arena: BattleArena = main._current_arena
	arena._toggle_pause()
	await h.step_frames(3)
	h.assert_true(arena._pause_modal.visible, "PauseModal opens")
	h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), true)
	await h.step_frames(1)
	h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), false)
	await h.step_frames(2)
	h.assert_true(arena._pause_modal.visible and arena._paused, "Clicking backdrop outside PauseModal card must NOT dismiss PauseModal")

	arena._settings_modal.open_modal()
	await h.step_frames(3)
	h.assert_true(arena._settings_modal.visible, "SettingsModal opens")
	h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), true)
	await h.step_frames(1)
	h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), false)
	await h.step_frames(2)
	h.assert_true(arena._settings_modal.visible, "Clicking backdrop outside SettingsModal card must NOT dismiss SettingsModal")
	await h.cleanup_mounted()


func f9_hud_mouse_filters_and_buff_indicators(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var hud: BattleHUD = arena.hud

	h.assert_eq(hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "BattleHUD root uses MOUSE_FILTER_IGNORE")
	h.assert_eq(hud._compass_overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Compass overlay uses MOUSE_FILTER_IGNORE")
	h.assert_eq(hud._toast_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Toast panel uses MOUSE_FILTER_IGNORE")
	h.assert_eq(hud._tutorial_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Tutorial panel uses MOUSE_FILTER_IGNORE")

	# Activate buffs and verify get_hud_buffs() & visible HUD pills
	arena.player.shiba_anger_stacks = 3
	arena.player.shiba_anger_decay = 6.0
	arena.player.boba_buff_timer = 5.0
	arena.player.hydrant_buff_timer = 4.0
	var buffs: Dictionary = arena.player.get_hud_buffs()
	var active_list: Array = buffs.get("active", [])
	h.assert_ge(active_list.size(), 3, "get_hud_buffs() reports shiba_anger, boba, hydrant")
	await h.step_frames(2)
	var visible_pills := 0
	for p in hud._buff_pills:
		var panel: PanelContainer = p["panel"]
		if is_instance_valid(panel) and panel.visible:
			visible_pills += 1
	h.assert_ge(visible_pills, 3, "BattleHUD displays visible buff pills for active buffs")
	await h.cleanup_mounted()


func f9_hud_non_overlap_and_bounds_at_1280x720(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var hud: BattleHUD = arena.hud
	var vp_rect := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))

	# Simultaneously show Boss panel, Achievement toast, and Tutorial panel at 1280x720
	arena._spawn_final_boss()
	hud.queue_toast({"icon": "🏆", "title": "测试成就横幅", "desc": "检查1280x720无重叠", "reward": 50})
	hud.tutorial_step = 0
	hud._refresh_tutorial_text()
	await h.step_frames(4)

	h.assert_true(hud._boss_panel.visible, "Boss panel is visible")
	h.assert_true(hud._toast_panel.visible, "Toast panel is visible")
	h.assert_true(hud._tutorial_panel.visible, "Tutorial panel is visible")

	var boss_r := hud._boss_panel.get_global_rect()
	var toast_r := hud._toast_panel.get_global_rect()
	var tut_r := hud._tutorial_panel.get_global_rect()
	h.assert_true(vp_rect.encloses(boss_r), "Boss panel stays within 1280x720 viewport (%s)" % str(boss_r))
	h.assert_true(vp_rect.encloses(toast_r), "Toast panel stays within 1280x720 viewport (%s)" % str(toast_r))
	h.assert_true(vp_rect.encloses(tut_r), "Tutorial panel stays within 1280x720 viewport (%s)" % str(tut_r))
	h.assert_false(boss_r.intersects(toast_r), "Boss panel (%s) must not overlap Toast panel (%s)" % [str(boss_r), str(toast_r)])
	h.assert_false(boss_r.intersects(tut_r), "Boss panel (%s) must not overlap Tutorial panel (%s)" % [str(boss_r), str(tut_r)])
	h.assert_false(toast_r.intersects(tut_r), "Toast panel (%s) must not overlap Tutorial panel (%s)" % [str(toast_r), str(tut_r)])
	await h.cleanup_mounted()


# ==============================================================================
# F10: Stability, Error/Leak-Free & High-Load
# ==============================================================================

func f10_boot_to_arena_to_cleanup_zero_orphan_leaks(h: E2EHarnessClass) -> void:
	var baseline := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	h.assert_true(is_instance_valid(arena), "BattleArena mounts cleanly")
	await h.step_frames(10)
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline, "Boot -> BattleArena -> cleanup introduces 0 orphan node leaks")
	h.assert_true(h.verify_real_save_unmodified(), "Real user save stays byte-identical")


func f10_high_load_115_enemies_boss_120_frames(h: E2EHarnessClass) -> void:
	var baseline := h.get_orphan_count()
	var ctx := await _launch_arena(h, "hamster", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.invuln_timer = 30.0
	GameState.buddies = {"fox": 5, "frog": 5, "bunny": 5}
	GameState.unlock_evolution("evo_hamster_ricochet")
	GameState.unlock_evolution("evo_hamster_auto_ring")
	arena._sync_buddies_from_state()

	# Spawn 115 mixed enemies + Boss + 2 towers + 16 props + 55 pickups
	var etypes := ["alarm", "scooter", "megaphone", "drill", "barrier", "dancer_speaker", "drone", "sprinkler"]
	for i in range(115):
		var a := float(i) / 115.0 * TAU
		var d := randf_range(160.0, 520.0)
		arena._spawn_enemy(etypes[i % etypes.size()], arena.player.position + Vector2(cos(a), sin(a)) * d, 1.5, i % 15 == 0)
	arena._spawn_final_boss()
	h.assert_true(is_instance_valid(arena._boss_ref), "Final Boss must spawn in high-load test")
	if is_instance_valid(arena._boss_ref):
		arena._boss_ref.hp = arena._boss_ref.max_hp * 0.45
		arena._boss_ref.boss_phase2 = true
		arena.on_boss_enter_phase2(arena._boss_ref)
	for ti in range(2):
		arena._spawn_prop("noise_tower", arena.player.position + Vector2(320.0 * (1 if ti == 0 else -1), 120.0))
	for pi in range(16):
		arena._spawn_prop("box" if pi % 2 == 0 else "bike", arena.player.position + Vector2(cos(pi * 0.4), sin(pi * 0.4)) * 220.0)
	for pk in range(55):
		arena._spawn_pickup("bubble", arena.player.position + Vector2(randf_range(-300, 300), randf_range(-200, 200)), 0, 5.0, 0.0)

	h.send_action(&"move_right", true)
	for f in range(120):
		if f % 30 == 0:
			arena.player.skill_cooldown = 0.0
			arena.player.trigger_active_skill(arena)
		if f == 60:
			arena.player.rage = 100.0
			arena.player.ult_hard_cooldown = 0.0
			arena.player.trigger_ultimate(arena)
		await h.step_frames(1)
	h.send_action(&"move_right", false)

	h.assert_true(is_finite(arena.player.position.x) and is_finite(arena.player.position.y), "Player position finite after 120 high-load frames")
	h.assert_le(arena._pickups.size(), BalanceConfig.MAX_GROUND_PICKUPS + 15, "Ground pickups stay bounded under high load")
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline, "High-load combat teardown introduces 0 orphan leaks")


func f10_rapid_scene_transitions_stress(h: E2EHarnessClass) -> void:
	var baseline := h.get_orphan_count()
	var main := await h.boot_main()
	for cycle in range(3):
		main._show_character_select()
		await h.step_frames(2)
		h.assert_eq(h.find_nodes_by_class(main, "TitleSelectScreen").size(), 1, "Cycle %d: TitleSelectScreen mounted" % cycle)
		main._on_start_run("cat" if cycle % 2 == 0 else "shiba", "normal")
		await h.step_frames(3)
		h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 1, "Cycle %d: BattleArena mounted" % cycle)
		var arena: BattleArena = main._current_arena
		arena._finish_run(cycle % 2 == 0)
		await h.step_frames(2)
		h.assert_eq(h.find_nodes_by_class(main, "ResultScreen").size(), 1, "Cycle %d: ResultScreen mounted" % cycle)
	main._show_title_screen()
	await h.step_frames(2)
	h.assert_eq(h.find_nodes_by_class(main, "TitleScreen").size(), 1, "Final transition back to TitleScreen")
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline, "Rapid scene transitions introduce 0 orphan leaks")


func f10_audiosynth_teardown_and_pause_sync(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	AudioSynth.play("hit", -6.0)
	AudioSynth.play("ult", -4.0)
	AudioSynth.set_bgm_track("boss")
	arena._toggle_pause()
	await h.step_frames(2)
	h.assert_true(AudioSynth.paused, "Pausing BattleArena pauses AudioSynth")
	await h.cleanup_mounted()
	h.assert_false(AudioSynth.paused, "cleanup_mounted resets AudioSynth.paused == false")
	for p in AudioSynth._players:
		h.assert_false(p.playing, "All SFX normal players stopped after cleanup")
	for p in AudioSynth._priority_players:
		h.assert_false(p.playing, "All SFX priority players stopped after cleanup")


func f10_spatial_grid_and_vfx_caps_under_burst(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	for i in range(60):
		arena._spawn_enemy("alarm", arena.player.position + Vector2(float(i % 10) * 30.0, float(i / 10) * 30.0), 1.0)
	arena.spatial_grid.rebuild(arena._enemies)
	var hits: Array[NoiseEnemy] = []
	arena.spatial_grid.query_radius(arena.player.position + Vector2(120, 90), 150.0, hits)
	h.assert_gt(hits.size(), 5, "SpatialGrid accurately retrieves clustered enemies")

	# Burst VFX above caps
	for j in range(40):
		arena.vfx.spawn_ring(arena.player.position, 10.0, 120.0, Color.WHITE, 4.0, 0.4)
		arena.vfx.spawn_starburst(arena.player.position, 40.0, Color.YELLOW, 8, 0.4)
		arena.vfx.spawn_text(arena.player.position, "BURST %d" % j, Color.WHITE, 14, 0.5)
	h.assert_le(arena.vfx._rings.size(), 18, "VFXLayer rings bounded at cap")
	h.assert_le(arena.vfx._starbursts.size(), 18, "VFXLayer starbursts bounded at cap")
	h.assert_le(arena.vfx._texts.size(), 18, "VFXLayer texts bounded at cap")
	await h.cleanup_mounted()
