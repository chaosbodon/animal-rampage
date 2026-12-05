extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 1


func get_module_name() -> String:
	return "tier1_boot_heroes_combat"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	# F1: Boot, Title, Select & Run Lifecycle (6 tests)
	runner.add_test(1, "F1", "f1_boot_title_workshop_guide_settings", _wrap("f1_boot_title_workshop_guide_settings"))
	runner.add_test(1, "F1", "f1_select_screen_hero_mode_ascension_loadout", _wrap("f1_select_screen_hero_mode_ascension_loadout"))
	runner.add_test(1, "F1", "f1_act3_pre_boss_van_and_extraction_gate_victory", _wrap("f1_act3_pre_boss_van_and_extraction_gate_victory"))
	runner.add_test(1, "F1", "f1_victory_coin_sunflower_conversion_and_retry", _wrap("f1_victory_coin_sunflower_conversion_and_retry"))
	runner.add_test(1, "F1", "f1_defeat_flow_change_hero_and_title", _wrap("f1_defeat_flow_change_hero_and_title"))
	runner.add_test(1, "F1", "f1_workshop_guide_tab_content_live_update", _wrap("f1_workshop_guide_tab_content_live_update"))

	# F2: Heroes, Loadouts & Evolutions (6 tests)
	runner.add_test(1, "F2", "f2_four_heroes_default_primary_finishers", _wrap("f2_four_heroes_default_primary_finishers"))
	runner.add_test(1, "F2", "f2_four_heroes_alt_loadouts_incl_cat_combo_step", _wrap("f2_four_heroes_alt_loadouts_incl_cat_combo_step"))
	runner.add_test(1, "F2", "f2_hero_passives_anger_box_puff_yuzu_ping", _wrap("f2_hero_passives_anger_box_puff_yuzu_ping"))
	runner.add_test(1, "F2", "f2_twelve_hero_evolutions_isolated_at_lv4_and_tower4", _wrap("f2_twelve_hero_evolutions_isolated_at_lv4_and_tower4"))
	runner.add_test(1, "F2", "f2_hero_baseline_dps_parity", _wrap("f2_hero_baseline_dps_parity"))
	runner.add_test(1, "F2", "f2_hero_ultimates_all_four_heroes", _wrap("f2_hero_ultimates_all_four_heroes"))

	# F3: Movement, Aim, Skills, Ults & Momentum (6 tests)
	runner.add_test(1, "F3", "f3_movement_four_directions_and_momentum", _wrap("f3_movement_four_directions_and_momentum"))
	runner.add_test(1, "F3", "f3_manual_aim_no_idle_autofire_and_lmb_aim", _wrap("f3_manual_aim_no_idle_autofire_and_lmb_aim"))
	runner.add_test(1, "F3", "f3_manual_aim_active_skill_while_moving_and_reticle_hidden", _wrap("f3_manual_aim_active_skill_while_moving_and_reticle_hidden"))
	runner.add_test(1, "F3", "f3_active_skills_cooldown_and_reentry_guard", _wrap("f3_active_skills_cooldown_and_reentry_guard"))
	runner.add_test(1, "F3", "f3_ult_hard_cooldown_and_rage_lockout", _wrap("f3_ult_hard_cooldown_and_rage_lockout"))
	runner.add_test(1, "F3", "f3_momentum_decay_and_afk_warning_strike", _wrap("f3_momentum_decay_and_afk_warning_strike"))


func _launch_arena(h: E2EHarnessClass, hero_id: String, mode_id: String = "normal", loadout_id: String = "default", asc: int = 0) -> Dictionary:
	var main := await h.boot_main()
	if not is_instance_valid(main):
		return {"main": null, "arena": null}
	SaveManager.set_selected_ascension(asc)
	SaveManager.set_hero_loadout(hero_id, loadout_id)
	GameState.start_new_run(hero_id, mode_id, asc, loadout_id)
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


func _clear_arena_enemies(arena: BattleArena) -> void:
	for e in arena._enemies:
		if is_instance_valid(e):
			e.dead = true


# ==============================================================================
# F1: Boot, Title, Select & Run Lifecycle
# ==============================================================================

func f1_boot_title_workshop_guide_settings(h: E2EHarnessClass) -> void:
	var main := await h.boot_main()
	var titles := h.find_nodes_by_class(main, "TitleScreen")
	if not h.assert_eq(titles.size(), 1, "Main boot should mount exactly 1 TitleScreen"):
		await h.cleanup_mounted()
		return
	var ts := titles[0]

	# Open Workshop & switch all 3 tabs
	h.assert_true(await h.click_button_by_text(ts, "阳光工坊"), "Should open Workshop modal")
	await h.step_frames(3)
	h.assert_true(ts._workshop_overlay.visible, "Workshop overlay must be visible")
	h.assert_ne(h.find_button_by_text(ts._workshop_overlay, "永久强化", true), null, "Workshop tab 1 must exist")
	h.assert_ne(h.find_button_by_text(ts._workshop_overlay, "萌宠装扮屋", true), null, "Workshop tab 2 must exist")
	h.assert_ne(h.find_button_by_text(ts._workshop_overlay, "悬赏", true), null, "Workshop tab 3 must exist")
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "萌宠装扮屋"), "Switch to wardrobe tab")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "悬赏"), "Switch to achievements/bounties tab")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._workshop_overlay, "✖ 关闭"), "Close Workshop modal")
	await h.step_frames(2)
	h.assert_false(ts._workshop_overlay.visible, "Workshop overlay must close cleanly")

	# Open Guide & switch all 5 tabs
	h.assert_true(await h.click_button_by_text(ts, "玩法 & 怪物图鉴"), "Should open Guide modal")
	await h.step_frames(3)
	h.assert_true(ts._guide_overlay.visible, "Guide overlay must be visible")
	for tab_sub in ["核心玩法", "流派/进化", "噪音图鉴", "城市机关", "历史战绩"]:
		h.assert_true(await h.click_button_by_text(ts._guide_overlay, tab_sub), "Guide tab '%s' must be clickable" % tab_sub)
		await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._guide_overlay, "✖ 关闭"), "Close Guide modal")
	await h.step_frames(2)
	h.assert_false(ts._guide_overlay.visible, "Guide overlay must close cleanly")

	# Open Settings modal & close
	h.assert_true(await h.click_button_by_text(ts, "⚙️ 设置"), "Should open Settings modal")
	await h.step_frames(3)
	h.assert_true(ts._settings_modal.visible, "Settings modal must be visible")
	h.assert_true(await h.click_button_by_text(ts._settings_modal, "✅ 完成"), "Close Settings modal")
	await h.step_frames(2)
	h.assert_false(ts._settings_modal.visible, "Settings modal must close cleanly")
	await h.cleanup_mounted()


func f1_select_screen_hero_mode_ascension_loadout(h: E2EHarnessClass) -> void:
	SaveManager.max_ascension_unlocked = 2
	SaveManager.save_now()
	var main := await h.boot_main()
	h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Click Play from TitleScreen")
	await h.step_frames(3)

	var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
	if not h.assert_eq(selects.size(), 1, "TitleSelectScreen must be mounted"):
		await h.cleanup_mounted()
		return
	var sel: TitleSelectScreen = selects[0] as TitleSelectScreen

	# Select each hero via unique role substring on portrait card
	h.assert_true(await h.click_control_by_text(sel, "✨ 霓虹爪斩"), "Click Cat portrait card")
	await h.step_frames(2)
	h.assert_eq(sel.selected_id, "cat", "Selecting Cat card updates selected_id")

	h.assert_true(await h.click_control_by_text(sel, "✨ 瓜子风暴"), "Click Hamster portrait card")
	await h.step_frames(2)
	h.assert_eq(sel.selected_id, "hamster", "Selecting Hamster card updates selected_id")

	h.assert_true(await h.click_control_by_text(sel, "✨ 弹射橘子"), "Click Capybara portrait card")
	await h.step_frames(2)
	h.assert_eq(sel.selected_id, "capybara", "Selecting Capybara card updates selected_id")

	h.assert_true(await h.click_control_by_text(sel, "✨ 重锤裂地"), "Click Shiba portrait card")
	await h.step_frames(2)
	h.assert_eq(sel.selected_id, "shiba", "Selecting Shiba card updates selected_id")

	# Unlock Cat alt loadout, select Cat + Hard + Asc 2 + Alt Loadout -> Launch
	SaveManager.add_hero_bond_xp("cat", 40)
	h.assert_true(await h.click_control_by_text(sel, "✨ 霓虹爪斩"), "Re-select Cat after unlocking alt")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(sel, "暴走狂飙"), "Select Hard mode")
	await h.step_frames(2)
	h.assert_eq(sel.selected_mode, "hard", "Mode updated to hard")

	h.assert_true(await h.click_button_by_text(sel, "▶"), "Increment Ascension 0->1")
	await h.step_frames(1)
	h.assert_true(await h.click_button_by_text(sel, "▶"), "Increment Ascension 1->2")
	await h.step_frames(1)
	h.assert_eq(sel.selected_ascension, 2, "Ascension incremented to 2")

	var alt_ld := String(DataCatalog.HERO_LOADOUTS["cat"]["alt"]["name"])
	h.assert_true(await h.click_button_by_text(sel, alt_ld), "Select unlocked Cat alt loadout")
	await h.step_frames(2)
	h.assert_eq(sel.selected_loadout, "alt", "Loadout updated to alt")

	h.assert_true(await h.click_button_by_text(sel, "出发毛绒大暴走"), "Launch BattleArena")
	await h.step_frames(3)
	var arenas := h.find_nodes_by_class(main, "BattleArena")
	h.assert_eq(arenas.size(), 1, "BattleArena must mount after launch")
	h.assert_eq(GameState.animal_id, "cat", "GameState.animal_id matches selection")
	h.assert_eq(GameState.game_mode, "hard", "GameState.game_mode matches selection")
	h.assert_eq(GameState.ascension_level, 2, "GameState.ascension_level matches selection")
	h.assert_eq(GameState.loadout_id, "alt", "GameState.loadout_id matches selection")
	await h.cleanup_mounted()


func f1_act3_pre_boss_van_and_extraction_gate_victory(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var main: Node = ctx["main"]
	var arena: BattleArena = ctx["arena"]
	if not h.assert_true(is_instance_valid(arena), "BattleArena must mount"):
		await h.cleanup_mounted()
		return

	# Smash Towers 1..6 sequentially and verify Act 1 Van, Act 2 Mid-Boss, Act 3 Pre-Boss Van
	for ti in range(1, 7):
		var t_prop: ArenaProp = arena._spawn_prop("noise_tower", arena.player.position + Vector2(360, 0), 1.0)
		t_prop.shield_active = false
		arena._on_noise_tower_destroyed(t_prop)
		t_prop.destroyed = true
		if ti == 2:
			var has_van := false
			for pr in arena._props:
				if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == "supply_van":
					has_van = true
					break
			h.assert_true(has_van, "Act 1 completion (Tower 2) must spawn a supply_van")
		elif ti == 4:
			h.assert_true(is_instance_valid(arena._mid_boss_ref) and not arena._mid_boss_ref.dead, "Act 2 (Tower 4) must spawn Mid-Boss")
			arena._damage_enemy(arena._mid_boss_ref, 999999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0, false, true)
		elif ti == 6:
			h.assert_true(arena._pre_final_boss_pending, "Tower 6 must enter _pre_final_boss_pending before Final Boss")
			h.assert_false(arena._boss_spawned, "Final Boss must NOT spawn immediately on Tower 6")
			h.assert_true(is_instance_valid(arena._pre_final_boss_van) and arena._pre_final_boss_van.prop_type == "supply_van", "Act 3 Pre-Boss Supply Van must spawn on Tower 6")

	# Clear pending drafts so simulation steps cleanly
	GameState.pending_drafts = 0
	GameState.pending_evo_drafts = 0
	GameState.pending_chest_drafts = 0

	# Expire Pre-Boss timer to deploy Final Boss
	arena._pre_final_boss_timer = 0.05
	await h.step_seconds(0.15)
	h.assert_true(arena._boss_spawned and is_instance_valid(arena._boss_ref), "Final Boss must spawn after Pre-Boss timer expires")

	# Defeat Final Boss -> Sunny Meadow Extraction Gate spawns (does NOT immediately finish run)
	arena._damage_enemy(arena._boss_ref, 999999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0, false, true)
	await h.step_seconds(0.25)
	h.assert_true(arena._extraction_active, "Defeating Final Boss must activate Extraction Gate phase")
	h.assert_false(arena._run_ended, "Run must not immediately end before player enters Extraction Gate")
	h.assert_true(is_instance_valid(arena._extraction_gate_ref) and arena._extraction_gate_ref.prop_type == "extraction_gate", "Extraction Gate prop must spawn")

	# Walk/place player onto Extraction Gate and wait celebratory timer -> ResultScreen
	if is_instance_valid(arena._extraction_gate_ref):
		arena.player.position = arena._extraction_gate_ref.position
		await h.step_seconds(1.1)
	h.assert_true(GameState.victory, "Reaching Extraction Gate must finish run with GameState.victory == true")
	var results := h.find_nodes_by_class(main, "ResultScreen")
	h.assert_eq(results.size(), 1, "ResultScreen must mount after victory celebration")
	await h.cleanup_mounted()


func f1_victory_coin_sunflower_conversion_and_retry(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "hamster", "normal")
	var main: Node = ctx["main"]
	var arena: BattleArena = ctx["arena"]
	if not h.assert_true(is_instance_valid(arena), "BattleArena must mount"):
		await h.cleanup_mounted()
		return

	var sf_before := SaveManager.sunflowers
	GameState.quiet_coins = 30
	GameState.total_coins_earned = 30
	GameState.record_damage("hero", 420.0)
	GameState.record_damage("fusions", 150.0)
	GameState.record_damage("props", 85.0)
	GameState.record_damage("buddy", 110.0, "bunny")

	arena._finish_run(true)
	await h.step_frames(3)

	var results := h.find_nodes_by_class(main, "ResultScreen")
	h.assert_eq(results.size(), 1, "ResultScreen must mount on victory")
	var summary: Dictionary = GameState.last_run_summary
	h.assert_eq(int(summary.get("coin_sunflower_bonus", -1)), 6, "30 unspent quiet_coins must convert to 6 bonus Sunflowers")
	h.assert_gt(SaveManager.sunflowers, sf_before, "SaveManager.sunflowers must increase after victory")

	var res_node := results[0]
	h.assert_ne(h.find_control_by_text(res_node, "结余 30→+6"), null, "ResultScreen must display coin-to-sunflower conversion")
	h.assert_ne(h.find_control_by_text(res_node, "联动/融合/羁绊"), null, "ResultScreen must display fusion damage bucket")
	h.assert_ne(h.find_control_by_text(res_node, "城市机关"), null, "ResultScreen must display prop damage bucket")

	# Retry from ResultScreen
	h.assert_true(await h.click_button_by_text(res_node, "再暴走一局"), "Click Retry on ResultScreen")
	await h.step_frames(3)
	var arenas := h.find_nodes_by_class(main, "BattleArena")
	h.assert_eq(arenas.size(), 1, "Retry must mount fresh BattleArena")
	h.assert_false(GameState.victory, "Retry must reset GameState.victory to false")
	h.assert_eq(GameState.quiet_coins, 0, "Retry must reset quiet_coins")
	await h.cleanup_mounted()


func f1_defeat_flow_change_hero_and_title(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "capybara", "normal")
	var main: Node = ctx["main"]
	var arena: BattleArena = ctx["arena"]
	if not h.assert_true(is_instance_valid(arena), "BattleArena must mount"):
		await h.cleanup_mounted()
		return

	arena.player.invuln_timer = 0.0
	arena.player.shield = 0.0
	var died := arena.player.take_damage(9999.0, Vector2.LEFT, arena)
	h.assert_true(died, "Fatal damage must return true")
	arena._on_player_died()
	var paused_on_defeat := arena._paused if is_instance_valid(arena) else true
	await h.step_frames(3)

	h.assert_false(GameState.victory, "Defeat must record GameState.victory == false")
	h.assert_false(paused_on_defeat, "Defeat must leave _paused == false")
	h.assert_false(main.get_tree().paused, "Defeat must leave SceneTree unpaused")
	var results := h.find_nodes_by_class(main, "ResultScreen")
	h.assert_eq(results.size(), 1, "ResultScreen must mount on defeat")

	# Change Hero button -> TitleSelectScreen
	h.assert_true(await h.click_button_by_text(results[0], "换只小动物"), "Click Change Hero on ResultScreen")
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "TitleSelectScreen").size(), 1, "Change Hero must return to TitleSelectScreen")

	# Launch again -> defeat -> Return to Title
	h.assert_true(await h.click_button_by_text(main, "出发毛绒大暴走"), "Re-launch from TitleSelectScreen")
	await h.step_frames(3)
	var arena2: BattleArena = main._current_arena
	h.assert_true(is_instance_valid(arena2), "Second BattleArena must mount")
	arena2._finish_run(false)
	await h.step_frames(3)
	var results2 := h.find_nodes_by_class(main, "ResultScreen")
	h.assert_eq(results2.size(), 1, "ResultScreen must mount on second defeat")
	h.assert_true(await h.click_button_by_text(results2[0], "返回主菜单"), "Click Return to Title on ResultScreen")
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "TitleScreen").size(), 1, "Return to Title must mount TitleScreen")
	await h.cleanup_mounted()


func f1_workshop_guide_tab_content_live_update(h: E2EHarnessClass) -> void:
	SaveManager.sunflowers += 120
	SaveManager.record_enemy_kill("alarm")
	SaveManager.record_fusion_discovered("volt_blast")
	SaveManager.record_evolution_discovered("evo_shiba_quake")

	var main := await h.boot_main()
	var ts := h.find_nodes_by_class(main, "TitleScreen")[0]
	h.assert_ne(h.find_control_by_text(ts, "120"), null, "Profile pill must reflect current Sunflowers")
	h.assert_true(await h.click_button_by_text(ts, "玩法 & 怪物图鉴"), "Open Guide")
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(ts._guide_overlay, "流派/进化"), "Open Squad/Evo tab")
	await h.step_frames(2)
	h.assert_ne(h.find_control_by_text(ts._guide_overlay, "已发现 1/6"), null, "Squad/Evo tab must reflect discovered fusion count (1/6)")
	h.assert_ne(h.find_control_by_text(ts._guide_overlay, "已发现 1/12"), null, "Squad/Evo tab must reflect discovered evolution count (1/12)")
	h.assert_true(await h.click_button_by_text(ts._guide_overlay, "噪音图鉴"), "Open Enemies tab")
	await h.step_frames(2)
	h.assert_ne(h.find_control_by_text(ts._guide_overlay, "已击破: 1"), null, "Enemies tab must reflect alarm kill count (1)")
	h.assert_true(await h.click_button_by_text(ts._guide_overlay, "✖ 关闭"), "Close Guide")
	await h.cleanup_mounted()


# ==============================================================================
# F2: Heroes, Loadouts & Evolutions
# ==============================================================================

func f2_four_heroes_default_primary_finishers(h: E2EHarnessClass) -> void:
	var expected_cycle := {"shiba": 3, "cat": 4, "hamster": 5, "capybara": 3}
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ctx := await _launch_arena(h, aid, "normal", "default")
		var arena: BattleArena = ctx["arena"]
		arena.player.invuln_timer = 20.0
		var dummy := arena._spawn_enemy("drill", arena.player.position + Vector2(130, 0), 50.0, false)
		dummy.hp = 50000.0
		dummy.max_hp = 50000.0
		dummy.move_speed = 0.0
		dummy.contact_damage = 0.0
		arena.city_db = 70.0
		var db_before := arena.city_db
		var target_steps := int(expected_cycle[aid])
		var saw_proj := false
		var elapsed := 0.0
		while arena.player.primary_combo_step < target_steps and elapsed < 4.5:
			await h.step_seconds(0.08)
			elapsed += 0.08
			for pr in arena._projectiles:
				if is_instance_valid(pr) and not pr.is_enemy:
					saw_proj = true
		h.assert_ge(arena.player.primary_combo_step, target_steps, "%s default should reach %d combo steps" % [aid, target_steps])
		h.assert_gt(float(GameState.damage_stats.get("hero", 0.0)), 0.0, "%s default should deal hero damage" % aid)
		if aid in ["cat", "hamster", "capybara"]:
			h.assert_true(saw_proj, "%s default primary/finisher should spawn player projectiles" % aid)
		if aid == "capybara":
			h.assert_lt(arena.city_db, db_before, "Capybara 3rd-hit Zen pulse must reduce city_db")
	await h.cleanup_mounted()


func f2_four_heroes_alt_loadouts_incl_cat_combo_step(h: E2EHarnessClass) -> void:
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ctx := await _launch_arena(h, aid, "normal", "alt")
		var arena: BattleArena = ctx["arena"]
		arena.player.invuln_timer = 20.0
		h.assert_true(GameState.is_alt_loadout(), "%s alt loadout must be active" % aid)
		var dummy := arena._spawn_enemy("drill", arena.player.position + Vector2(130, 0), 50.0, false)
		dummy.hp = 50000.0
		dummy.max_hp = 50000.0
		dummy.move_speed = 0.0
		dummy.contact_damage = 0.0
		if aid == "capybara":
			arena.player.hp = arena.player.max_hp - 20.0
			arena.city_db = 70.0
		var hp_before := arena.player.hp
		var saw_volt_dart := false
		var saw_three_nuts := 0
		var saw_shiba_bomb := false

		# Step through a full combo cycle (+1 step for delayed bomb)
		var cycle := 4 if aid == "cat" else (5 if aid == "hamster" else 3)
		for _s in range(18):
			await h.step_seconds(0.18)
			if aid == "shiba" and arena.build_engine._delayed_bombs.size() > 0:
				saw_shiba_bomb = true
			var nut_cnt := 0
			for pr in arena._projectiles:
				if is_instance_valid(pr) and not pr.is_enemy:
					if pr.style == "volt_dart":
						saw_volt_dart = true
					elif pr.style == "golden_nut":
						nut_cnt += 1
			saw_three_nuts = maxi(saw_three_nuts, nut_cnt)
			if arena.player.primary_combo_step >= cycle + 1:
				break
		await h.step_seconds(0.6) # allow Shiba delayed bomb to detonate
		h.assert_gt(float(GameState.damage_stats.get("hero", 0.0)), 0.0, "%s alt must deal hero damage without crash" % aid)
		if aid == "shiba":
			h.assert_true(saw_shiba_bomb, "Shiba alt 3rd-hit finisher must spawn delayed hero bomb")
		elif aid == "cat":
			h.assert_true(saw_volt_dart, "Cat alt odd primary_combo_step must fire volt_dart cleanly")
		elif aid == "hamster":
			h.assert_ge(saw_three_nuts, 3, "Hamster alt 5th-hit must fire 3-nut mortar spread")
		elif aid == "capybara":
			h.assert_gt(arena.player.hp, hp_before, "Capybara alt 3rd-hit finisher must heal hero")
	await h.cleanup_mounted()


func f2_hero_passives_anger_box_puff_yuzu_ping(h: E2EHarnessClass) -> void:
	# 1. Shiba anger stacks on box break + hurt
	var ctx_s := await _launch_arena(h, "shiba", "normal")
	var arena_s: BattleArena = ctx_s["arena"]
	var box_s := arena_s._spawn_prop("box", arena_s.player.position + Vector2(90, 0))
	arena_s._hit_prop(box_s, 9999.0, Vector2.RIGHT)
	h.assert_eq(arena_s.player.shiba_anger_stacks, 1, "Shiba breaking prop grants +1 shiba_anger_stacks")
	arena_s.player.invuln_timer = 0.0
	arena_s.player.take_damage(10.0, Vector2.LEFT, arena_s)
	h.assert_eq(arena_s.player.shiba_anger_stacks, 2, "Shiba taking damage grants +1 shiba_anger_stacks")

	# 2. Cat box drops 2 fish pickups
	var ctx_c := await _launch_arena(h, "cat", "normal")
	var arena_c: BattleArena = ctx_c["arena"]
	var box_c := arena_c._spawn_prop("box", arena_c.player.position + Vector2(90, 0))
	arena_c._hit_prop(box_c, 9999.0, Vector2.RIGHT)
	var fish_cnt := 0
	for pk in arena_c._pickups:
		if is_instance_valid(pk) and pk.kind == "fish":
			fish_cnt += 1
	h.assert_eq(fish_cnt, 2, "Cat breaking a box must drop 2 fish pickups")

	# 3. Hamster 20 XP bubbles -> cheek puff Lv.1
	var ctx_h := await _launch_arena(h, "hamster", "normal")
	var arena_h: BattleArena = ctx_h["arena"]
	for _i in range(20):
		arena_h.player.on_bubble_collected(arena_h)
	h.assert_eq(arena_h.player.hamster_cheek_puff, 1, "Hamster collecting 20 bubbles raises hamster_cheek_puff to 1")

	# 4. Capybara hurt -> capy_passive_cd + city_db drop
	var ctx_p := await _launch_arena(h, "capybara", "normal")
	var arena_p: BattleArena = ctx_p["arena"]
	arena_p.city_db = 75.0
	arena_p.player.invuln_timer = 0.0
	arena_p.player.take_damage(12.0, Vector2.LEFT, arena_p)
	h.assert_gt(arena_p.player.capy_passive_cd, 0.0, "Capybara hurt triggers yuzu ping cooldown")
	h.assert_le(arena_p.city_db, 62.0, "Capybara yuzu ping lowers city_db by 14")
	await h.cleanup_mounted()


func f2_twelve_hero_evolutions_isolated_at_lv4_and_tower4(h: E2EHarnessClass) -> void:
	var evo_count := 0
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ctx := await _launch_arena(h, aid, "normal")
		var arena: BattleArena = ctx["arena"]

		# Verify normal draft pool NEVER contains evo_*
		for _r in range(8):
			var normal_ch := GameState.roll_draft_choices(false)
			for ch in normal_ch:
				h.assert_false(String(ch.get("id", "")).begins_with("evo_"), "Normal BD draft must never contain evo_* cards")

		# Level 4 triggers pending_evo_drafts
		var total_xp_to_4 := BalanceConfig.get_xp_for_level(1) + BalanceConfig.get_xp_for_level(2) + BalanceConfig.get_xp_for_level(3)
		GameState.add_xp(total_xp_to_4 + 5.0)
		h.assert_eq(GameState.level, 4, "%s should reach Lv.4" % aid)
		h.assert_eq(GameState.pending_evo_drafts, 1, "%s reaching Lv.4 must queue 1 pending_evo_drafts" % aid)

		var evo_choices := GameState.roll_evolution_choices()
		h.assert_eq(evo_choices.size(), 3, "%s must have 3 unique Hero Evolutions" % aid)
		for ev in evo_choices:
			var eid := String(ev["id"])
			h.assert_true(eid.begins_with("evo_"), "Evolution choice ID must begin with evo_")
			h.assert_true(GameState.unlock_evolution(eid), "Unlocking %s must succeed" % eid)
			h.assert_true(GameState.has_evolution(eid), "has_evolution(%s) must be true" % eid)
			evo_count += 1

		# Tower 4 milestone also grants evolution draft when unowned evos exist
		GameState.hero_evolutions.clear()
		GameState.pending_evo_drafts = 0
		GameState.towers_smashed = 3
		var t4 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(360, 0), 1.0)
		t4.shield_active = false
		arena._on_noise_tower_destroyed(t4)
		t4.destroyed = true
		h.assert_eq(GameState.pending_evo_drafts, 1, "Smashing Tower 4 must queue pending_evo_drafts")

	h.assert_eq(evo_count, 12, "Total Hero Evolutions verified across all 4 heroes must equal 12")
	await h.cleanup_mounted()


func f2_hero_baseline_dps_parity(h: E2EHarnessClass) -> void:
	seed(20261124)
	var dps_map := {}
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ctx := await _launch_arena(h, aid, "normal", "default", 0)
		var arena: BattleArena = ctx["arena"]
		# Remove starter buddy so only pure hero primary DPS is measured under equal Lv.1 gear
		GameState.buddies.clear()
		GameState.invalidate_cache()
		arena._sync_buddies_from_state()
		arena.player.invuln_timer = 15.0

		# Spawn a tight cluster of 3 stationary unshielded drill targets so directional shield DR / knockback drift do not mask DPS parity
		var targets: Array = []
		for off in [Vector2(115, 0), Vector2(130, -28), Vector2(130, 28)]:
			var target_pos: Vector2 = arena.player.position + off
			var tgt := arena._spawn_enemy("drill", target_pos, 50.0, false)
			tgt.hp = 99999.0
			tgt.max_hp = 99999.0
			tgt.move_speed = 0.0
			tgt.contact_damage = 0.0
			targets.append({"node": tgt, "pos": target_pos})

		var elapsed := 0.0
		while elapsed < 6.0:
			await h.step_seconds(0.05)
			elapsed += 0.05
			for t in targets:
				var tn: NoiseEnemy = t["node"]
				if is_instance_valid(tn) and not tn.dead:
					tn.position = t["pos"]
					tn.knockback_vel = Vector2.ZERO
					tn._drill_state = 0
			arena.spatial_grid.rebuild(arena._enemies)
		var hero_dmg := float(GameState.damage_stats.get("hero", 0.0))
		var dps := hero_dmg / 6.0
		dps_map[aid] = dps
		h.assert_gt(dps, 10.0, "%s baseline DPS must be positive (got %.1f)" % [aid, dps])

	var min_dps := 999999.0
	var max_dps := 0.0
	for aid in dps_map.keys():
		min_dps = minf(min_dps, float(dps_map[aid]))
		max_dps = maxf(max_dps, float(dps_map[aid]))
	h.assert_gt(max_dps, 0.0, "Max hero DPS must be > 0")
	h.assert_ge(min_dps / maxf(max_dps, 0.001), 0.50, "Hero baseline DPS parity ratio min/max must be >= 0.50 on unshielded drill (got %s)" % str(dps_map))
	await h.cleanup_mounted()


func f2_hero_ultimates_all_four_heroes(h: E2EHarnessClass) -> void:
	seed(20261124)
	var ult_dmg_map := {}
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ctx := await _launch_arena(h, aid, "normal")
		var arena: BattleArena = ctx["arena"]
		# Isolate pure Ult damage without buddy or primary interference
		GameState.buddies.clear()
		GameState.invalidate_cache()
		arena._sync_buddies_from_state()
		arena.player.invuln_timer = 15.0
		arena.player.primary_cd = 20.0
		for off in [Vector2(140, 0), Vector2(-140, 0), Vector2(0, 140), Vector2(0, -140)]:
			var tgt := arena._spawn_enemy("drill", arena.player.position + off, 50.0, false)
			tgt.hp = 99999.0
			tgt.max_hp = 99999.0
			tgt.move_speed = 0.0
			tgt.contact_damage = 0.0

		arena.player.rage = arena.player.max_rage
		arena.player.ult_hard_cooldown = 0.0
		await h.tap_action(&"ultimate_skill", 1)
		await h.step_frames(2)
		h.assert_eq(GameState.ults_used, 1, "%s Ult must increment ults_used" % aid)
		match aid:
			"shiba": h.assert_gt(arena.player.shiba_tornado_timer, 0.0, "Shiba Ult activates tornado timer")
			"cat": h.assert_gt(arena.player.cat_fish_rain_left, 0, "Cat Ult activates fish rain meteors")
			"hamster": h.assert_gt(arena.player.hamster_gatling_timer, 0.0, "Hamster Ult activates gatling barrage")
			"capybara": h.assert_gt(arena.player.capy_yuzu_ult_timer, 0.0, "Capybara Ult activates Mega Yuzu slam")

		# Step full Ult duration (5.5s) while keeping primary suppressed
		await h.step_seconds(5.5)
		var ult_dmg := float(GameState.damage_stats.get("hero", 0.0))
		ult_dmg_map[aid] = ult_dmg
		h.assert_gt(ult_dmg, 50.0, "%s Ult must deal measurable damage (got %.1f)" % [aid, ult_dmg])

	var min_ult := 999999.0
	var max_ult := 0.0
	for aid in ult_dmg_map.keys():
		min_ult = minf(min_ult, float(ult_dmg_map[aid]))
		max_ult = maxf(max_ult, float(ult_dmg_map[aid]))
	h.assert_gt(max_ult, 0.0, "Max Ult damage must be > 0")
	h.assert_ge(min_ult / maxf(max_ult, 0.001), 0.50, "Hero Ultimate damage parity min/max must be >= 0.50 (got %s)" % str(ult_dmg_map))
	await h.cleanup_mounted()


# ==============================================================================
# F3: Movement, Aim, Skills, Ults & Momentum
# ==============================================================================

func f3_movement_four_directions_and_momentum(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.invuln_timer = 10.0

	var p0 := arena.player.position
	h.send_action(&"move_right", true)
	await h.step_seconds(0.25)
	h.send_action(&"move_right", false)
	h.assert_gt(arena.player.position.x, p0.x + 25.0, "move_right moves player +X")

	var p1 := arena.player.position
	h.send_action(&"move_left", true)
	await h.step_seconds(0.25)
	h.send_action(&"move_left", false)
	h.assert_lt(arena.player.position.x, p1.x - 25.0, "move_left moves player -X")

	var p2 := arena.player.position
	h.send_action(&"move_down", true)
	await h.step_seconds(0.25)
	h.send_action(&"move_down", false)
	h.assert_gt(arena.player.position.y, p2.y + 25.0, "move_down moves player +Y")

	var p3 := arena.player.position
	h.send_action(&"move_up", true)
	await h.step_seconds(0.25)
	h.send_action(&"move_up", false)
	h.assert_lt(arena.player.position.y, p3.y - 25.0, "move_up moves player -Y")
	h.assert_ge(arena.player.momentum, 0.85, "Active movement keeps momentum near 1.0")
	await h.cleanup_mounted()


func f3_manual_aim_no_idle_autofire_and_lmb_aim(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "hamster", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.invuln_timer = 10.0

	await h.tap_action(&"toggle_aim", 1)
	await h.step_frames(2)
	h.assert_true(GameState.manual_aim, "toggle_aim must enable GameState.manual_aim")

	# Place enemy inside primary range, do NOT press LMB or move R-stick -> MUST NOT auto-fire!
	var tgt := arena._spawn_enemy("drill", arena.player.position + Vector2(180, 0), 5.0, false)
	tgt.hp = 5000.0
	tgt.move_speed = 0.0
	await h.step_seconds(1.0)
	h.assert_eq(arena.player.primary_combo_step, 0, "Manual Aim must NOT auto-fire primary when neither LMB nor R-stick is active")
	h.assert_eq(float(GameState.damage_stats.get("hero", 0.0)), 0.0, "Manual Aim must deal 0 idle auto-fire damage")

	# Check public get_aim_direction() contract
	if h.assert_true(arena.player.has_method("get_aim_direction"), "PlayerAnimal must expose get_aim_direction()"):
		h.send_mouse_move(Vector2(640.0, 100.0))
		await h.step_frames(1)
		var adir: Vector2 = arena.player.call("get_aim_direction")
		h.assert_lt(adir.y, -0.5, "get_aim_direction() should point upward toward mouse cursor")

	# Hold LMB at upward cursor -> fires upward toward cursor
	var steps_before_lmb := arena.player.primary_combo_step
	var saw_upward_proj := false
	h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(640.0, 120.0), true)
	for _f in range(6):
		await h.step_seconds(0.1)
		for pr in arena._projectiles:
			if is_instance_valid(pr) and not pr.is_enemy and pr.velocity.length_squared() > 1.0:
				var vn := pr.velocity.normalized()
				if vn.y < -0.85 and absf(vn.x) < 0.40:
					saw_upward_proj = true
	h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(640.0, 120.0), false)
	h.assert_gt(arena.player.primary_combo_step, steps_before_lmb, "Holding LMB in Manual Aim must fire primary attacks")
	h.assert_true(saw_upward_proj, "Holding LMB at upward cursor must fire projectiles upward")
	await h.cleanup_mounted()


func _count_world_batch_quads(arena: BattleArena, cull: Rect2) -> int:
	var probe := ArenaBatchRenderer.new()
	var sentinel := Vector2(-999999.0, -999999.0)
	var verts: PackedVector2Array = probe._world_batcher._verts
	for i in range(verts.size()):
		verts[i] = sentinel
	probe._world_batcher._verts = verts
	probe.draw_world_pass(arena._batch_world, arena, cull)
	var post_verts: PackedVector2Array = probe._world_batcher._verts
	var quads := 0
	var max_q := post_verts.size() / 4
	for q in range(max_q):
		if post_verts[q * 4] == sentinel:
			break
		quads += 1
	return quads


func f3_manual_aim_active_skill_while_moving_and_reticle_hidden(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.manual_aim = true
	arena._sync_aim_button()

	# Move right while aiming cursor UP -> active_skill must dash UP toward cursor, not right!
	h.send_mouse_move(Vector2(640.0, 60.0))
	h.send_action(&"move_right", true)
	await h.step_frames(3)
	await h.tap_action(&"active_skill", 1)
	await h.step_frames(2)
	h.send_action(&"move_right", false)
	h.assert_gt(arena.player.shiba_roll_timer, 0.0, "Shiba active_skill should activate")
	h.assert_lt(arena.player.shiba_roll_dir.y, -0.5, "Active skill in Manual Aim must aim toward mouse cursor even while moving")

	# Verify actual ArenaBatchRenderer.draw_world_pass() reticle vertex emission vs suppression when modals open
	arena.player.shiba_roll_timer = 0.0
	_clear_arena_enemies(arena)
	for pr in arena._props:
		if is_instance_valid(pr):
			pr.destroyed = true
	await h.step_frames(1)
	h.send_mouse_move(Vector2(900.0, 120.0))
	await h.step_frames(1)
	var cull := arena._get_world_cull_rect()

	GameState.manual_aim = false
	var quads_no_reticle := _count_world_batch_quads(arena, cull)

	GameState.manual_aim = true
	var quads_with_reticle := _count_world_batch_quads(arena, cull)
	h.assert_ge(quads_with_reticle - quads_no_reticle, 8, "ArenaBatchRenderer.draw_world_pass must emit reticle + sightline quads when manual_aim=true and modals closed")

	arena._open_draft_overlay(false)
	await h.step_frames(2)
	h.assert_true(arena._draft_open, "Draft modal flag suppresses manual aim reticle")
	h.assert_eq(_count_world_batch_quads(arena, cull), quads_no_reticle, "ArenaBatchRenderer must emit 0 reticle quads while _draft_open")
	arena._draft_open = false
	arena._draft_modal.close_draft()

	arena._open_street_shop(1, false)
	await h.step_frames(2)
	h.assert_true(arena._shop_open, "Shop modal flag suppresses manual aim reticle")
	h.assert_eq(_count_world_batch_quads(arena, cull), quads_no_reticle, "ArenaBatchRenderer must emit 0 reticle quads while _shop_open")
	arena._shop_modal.close_shop()

	arena._paused = true
	h.assert_eq(_count_world_batch_quads(arena, cull), quads_no_reticle, "ArenaBatchRenderer must emit 0 reticle quads while _paused")
	arena._paused = false
	await h.cleanup_mounted()


func f3_active_skills_cooldown_and_reentry_guard(h: E2EHarnessClass) -> void:
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ctx := await _launch_arena(h, aid, "normal")
		var arena: BattleArena = ctx["arena"]
		arena.player.trigger_active_skill(arena)
		h.assert_gt(arena.player.skill_cooldown, 0.5, "%s active skill must enter cooldown" % aid)
		var cd_before := arena.player.skill_cooldown

		# Attempt immediate re-entry even if cooldown were cleared mid-stance
		arena.player.skill_cooldown = 0.0
		match aid:
			"shiba":
				var t0 := arena.player.shiba_roll_timer
				h.assert_gt(t0, 0.0, "Shiba enters roll stance")
				arena.player.trigger_active_skill(arena)
				h.assert_le(arena.player.shiba_roll_timer, t0, "Shiba roll must NOT re-enter mid-stance")
			"cat":
				var t0 := arena.player.cat_box_timer
				h.assert_gt(t0, 0.0, "Cat enters box stance")
				arena.player.trigger_active_skill(arena)
				h.assert_le(arena.player.cat_box_timer, t0, "Cat box must NOT re-enter mid-stance")
			"hamster":
				var t0 := arena.player.hamster_ball_timer
				h.assert_gt(t0, 0.0, "Hamster enters ball stance")
				arena.player.trigger_active_skill(arena)
				h.assert_le(arena.player.hamster_ball_timer, t0, "Hamster ball must NOT re-enter mid-stance")
			"capybara":
				arena.player.skill_cooldown = cd_before
				var onsen_cnt_before := 0
				for pr in arena._props:
					if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == "onsen":
						onsen_cnt_before += 1
				h.assert_eq(onsen_cnt_before, 1, "Capybara active skill spawns 1 onsen")
				arena.player.trigger_active_skill(arena)
				h.assert_eq(arena.player.skill_cooldown, cd_before, "Capybara active skill blocked while on cooldown")
	await h.cleanup_mounted()


func f3_ult_hard_cooldown_and_rage_lockout(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.rage = 100.0
	arena.player.trigger_ultimate(arena)
	h.assert_eq(arena.player.rage, 0.0, "Triggering Ult consumes all 100 rage")
	h.assert_near(arena.player.ult_hard_cooldown, BalanceConfig.ULT_HARD_COOLDOWN, 0.05, "Ult sets ULT_HARD_COOLDOWN (6.0s)")

	# Rage must remain locked out during Ult visual & ULT_HARD_COOLDOWN
	arena.player.add_rage(50.0, 1.5, "kill")
	h.assert_eq(arena.player.rage, 0.0, "Rage gain from kill must be blocked during Ult / hard CD")
	arena.player.shiba_tornado_timer = 0.0
	arena.player.add_rage(50.0, 1.5, "kill")
	h.assert_eq(arena.player.rage, 0.0, "Rage gain must remain blocked while ult_hard_cooldown > 0")
	arena.player.ult_hard_cooldown = 0.0
	arena.player.add_rage(50.0, 1.0, "ult")
	h.assert_eq(arena.player.rage, 0.0, "Rage gain tagged source='ult' must always be rejected")
	arena.player.add_rage(30.0, 1.0, "prop")
	h.assert_gt(arena.player.rage, 0.0, "Rage gain resumes once Ult and hard CD finish")
	await h.cleanup_mounted()


func f3_momentum_decay_and_afk_warning_strike(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.elapsed_time = 6.0
	arena.player.invuln_timer = 0.0
	arena.player.momentum = 1.0
	arena.player.stationary_time = 0.0
	var hp_before := arena.player.hp

	# Stand still > AFK_WARN_SECONDS (2.8s) -> momentum drops and AFK warning hazard spawns
	await h.step_seconds(3.0)
	h.assert_lt(arena.player.momentum, 0.7, "Standing idle decays momentum")
	h.assert_ge(arena._afk_hazards.size(), 1, "Standing idle >= 2.8s spawns dodgeable AFK warning strike")

	# Wait 1.2s for 1.05s hazard fuse to detonate on stationary player
	await h.step_seconds(1.2)
	h.assert_lt(arena.player.hp, hp_before, "AFK warning strike deals damage if player stays still")
	await h.cleanup_mounted()
