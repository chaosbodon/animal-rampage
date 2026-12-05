extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 4


func get_module_name() -> String:
	return "tier4_scenarios"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	runner.add_test(4, "F1", "scenario_1_full_normal_3act_victory", _wrap("_test_scenario_1_full_normal_3act_victory"))
	runner.add_test(4, "F8", "scenario_2_hard_endless_and_defeat_meta_loop", _wrap("_test_scenario_2_hard_endless_and_defeat_meta_loop"))
	runner.add_test(4, "F9", "scenario_3_keyboard_gamepad_ui_walkthrough", _wrap("_test_scenario_3_keyboard_gamepad_ui_walkthrough"))
	runner.add_test(4, "F5", "scenario_4_deep_build_synergy_and_leak_audit", _wrap("_test_scenario_4_deep_build_synergy_and_leak_audit"))
	runner.add_test(4, "F10", "scenario_5_high_load_combat_survivability", _wrap("_test_scenario_5_high_load_combat_survivability"))


# --- Local Helpers ---

func _finish_with_cleanup(h: E2EHarnessClass, base_orphans: int, label: String) -> void:
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), base_orphans, "%s must introduce 0 orphan nodes" % label)


func _launch_from_title(h: E2EHarnessClass, hero_id: String = "shiba", mode_id: String = "normal") -> Dictionary:
	var main := await h.boot_main()
	if not h.assert_true(is_instance_valid(main), "Main should boot cleanly"):
		return {}
	if not h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Should click Play on TitleScreen"):
		return {}
	await h.step_frames(3)
	var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
	if not h.assert_eq(selects.size(), 1, "TitleSelectScreen should mount"):
		return {}

	var hero_idx := DataCatalog.ANIMAL_ORDER.find(hero_id)
	if hero_idx >= 0:
		await h.tap_key(KEY_1 + hero_idx, 1)
		await h.step_frames(2)

	if mode_id == "hard":
		h.assert_true(await h.click_button_by_text(main, "暴走狂飙"), "Should click hard mode button")
	elif mode_id == "endless":
		h.assert_true(await h.click_button_by_text(main, "无尽大暴走"), "Should click endless mode button")
	else:
		h.assert_true(await h.click_button_by_text(main, "舒适逃离"), "Should click normal mode button")
	await h.step_frames(2)

	if not h.assert_true(await h.click_button_by_text(main, "出发毛绒大暴走"), "Should click Launch on TitleSelectScreen"):
		return {}
	await h.step_frames(4)
	var arenas := h.find_nodes_by_class(main, "BattleArena")
	if not h.assert_eq(arenas.size(), 1, "BattleArena should mount"):
		return {}
	return {"main": main, "arena": arenas[0] as BattleArena}


func _steer_toward(h: E2EHarnessClass, arena: BattleArena, target_pos: Vector2, stuck_ticks: int = 0) -> void:
	if not is_instance_valid(arena) or not is_instance_valid(arena.player):
		return
	var diff := target_pos - arena.player.position
	if stuck_ticks >= 8 and diff.length_squared() > 100.0:
		# Sidestep around street planters if blocked
		var perp := Vector2(-diff.y, diff.x).normalized() * (140.0 if (stuck_ticks / 16) % 2 == 0 else -140.0)
		diff = diff.normalized() * 80.0 + perp
	h.send_action(&"move_right", diff.x > 14.0)
	h.send_action(&"move_left", diff.x < -14.0)
	h.send_action(&"move_down", diff.y > 14.0)
	h.send_action(&"move_up", diff.y < -14.0)


func _stop_movement(h: E2EHarnessClass) -> void:
	h.send_action(&"move_right", false)
	h.send_action(&"move_left", false)
	h.send_action(&"move_down", false)
	h.send_action(&"move_up", false)


func _wait_modal_guard_ready(h: E2EHarnessClass, modal: Control, max_frames: int = 120) -> void:
	for _i in range(max_frames):
		if not is_instance_valid(modal) or not modal.visible:
			return
		if float(modal.get("_open_guard")) <= 0.0:
			return
		await h.step_frames(1)


func _handle_open_modals(h: E2EHarnessClass, arena: BattleArena, buy_shop: bool = true, leave_coins: int = 10) -> Dictionary:
	var saw := {"evo": false, "shop": false, "draft": false, "shrine": false}
	if arena._shrine_open and arena._shrine_modal != null and arena._shrine_modal.visible:
		_stop_movement(h)
		saw["shrine"] = true
		await _wait_modal_guard_ready(h, arena._shrine_modal, 90)
		await h.tap_key(KEY_ESCAPE, 1)
		await h.step_frames(2)
		if arena._shrine_open and arena._shrine_modal != null and arena._shrine_modal.visible:
			h.assert_true(await h.click_button_by_text(arena._shrine_modal, "离开神龛"), "Fallback Shrine Leave button must be clickable")
			await h.step_frames(2)
	if arena._draft_open and arena._draft_modal != null and arena._draft_modal.visible:
		_stop_movement(h)
		if arena._draft_is_evo:
			saw["evo"] = true
		else:
			saw["draft"] = true
		await _wait_modal_guard_ready(h, arena._draft_modal, 90)
		await h.tap_key(KEY_1, 1)
		await h.step_frames(2)
	if arena._shop_open and arena._shop_modal != null and arena._shop_modal.visible:
		_stop_movement(h)
		saw["shop"] = true
		await _wait_modal_guard_ready(h, arena._shop_modal, 90)
		if buy_shop and GameState.quiet_coins >= 25 + leave_coins:
			await h.tap_key(KEY_1, 1)
			await h.step_frames(2)
		await h.tap_key(KEY_ESCAPE, 1)
		await h.step_frames(2)
		if arena._shop_open and arena._shop_modal != null and arena._shop_modal.visible:
			h.assert_true(await h.click_button_by_text(arena._shop_modal, "继续出城狂飙"), "Fallback Shop Close button must be clickable")
			await h.step_frames(2)
	return saw


func _find_prop_of_type(arena: BattleArena, ptype: String) -> ArenaProp:
	var best: ArenaProp = null
	var best_d2 := INF
	var origin: Vector2 = arena.player.position if is_instance_valid(arena.player) else Vector2.ZERO
	for pr in arena._props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == ptype:
			if ptype == "supply_van" and pr.uses_left <= 0:
				continue
			var d2 := pr.position.distance_squared_to(origin)
			if d2 < best_d2:
				best_d2 = d2
				best = pr
	return best


func _has_focus_stylebox(btn: Button) -> bool:
	if not is_instance_valid(btn):
		return false
	if not btn.has_theme_stylebox_override("focus"):
		return false
	var sb := btn.get_theme_stylebox("focus")
	return sb != null and not (sb is StyleBoxEmpty)


func _assert_focus_traversal(h: E2EHarnessClass, root: Control, label: String, dpad_btn: int = JOY_BUTTON_DPAD_RIGHT) -> void:
	if not is_instance_valid(root):
		h.fail("%s root is invalid for focus traversal" % label)
		return
	var vp := root.get_viewport()
	if not h.assert_true(vp != null, "%s viewport must exist" % label):
		return
	await h.tap_key(KEY_TAB, 1)
	await h.step_frames(1)
	var f1 := vp.gui_get_focus_owner()
	await h.tap_key(KEY_TAB, 1)
	await h.step_frames(1)
	var f2 := vp.gui_get_focus_owner()
	h.assert_true(f1 != null and f2 != null and f1 != f2 and root.is_ancestor_of(f1) and root.is_ancestor_of(f2), "%s KEY_TAB must traverse focus across controls inside %s" % [label, label])
	h.send_joy_button(dpad_btn, true, 0)
	await h.step_frames(1)
	h.send_joy_button(dpad_btn, false, 0)
	await h.step_frames(2)
	var f3 := vp.gui_get_focus_owner()
	h.assert_true(f3 != null and root.is_ancestor_of(f3) and f3 != f2, "%s DPAD navigation must move focus cleanly inside %s" % [label, label])


class _SpyQuadBatcher extends QuadBatcher:
	var last_flushed_quads: int = 0

	func flush(canvas_item: RID, tex_rid: RID) -> void:
		last_flushed_quads = get_quad_count()
		super.flush(canvas_item, tex_rid)


func _measure_world_pass_quads(arena: BattleArena) -> int:
	if not is_instance_valid(arena) or arena._batch_renderer == null:
		return -1
	var orig_batcher: QuadBatcher = arena._batch_renderer._world_batcher
	var spy := _SpyQuadBatcher.new()
	arena._batch_renderer._world_batcher = spy

	var saved_props: Array[ArenaProp] = arena._props.duplicate()
	var saved_enemies: Array[NoiseEnemy] = arena._enemies.duplicate()
	var saved_afk: Array = arena._afk_hazards.duplicate()
	var saved_ehz: Array = arena._enemy_hazards.duplicate()
	arena._props.clear()
	arena._enemies.clear()
	arena._afk_hazards.clear()
	arena._enemy_hazards.clear()

	var far_cull := Rect2(Vector2(180000.0, 180000.0), Vector2(1280.0, 720.0))
	var tmp_canvas := Node2D.new()
	arena._batch_renderer.draw_world_pass(tmp_canvas, arena, far_cull)
	tmp_canvas.free()

	arena._props = saved_props
	arena._enemies = saved_enemies
	arena._afk_hazards = saved_afk
	arena._enemy_hazards = saved_ehz
	arena._batch_renderer._world_batcher = orig_batcher
	return spy.last_flushed_quads


func _measure_reticle_quad_delta(arena: BattleArena) -> int:
	if not is_instance_valid(arena) or not is_instance_valid(arena.player):
		return -1
	var saved_aim := GameState.manual_aim
	GameState.manual_aim = true
	var quads_on := _measure_world_pass_quads(arena)
	GameState.manual_aim = false
	var quads_off := _measure_world_pass_quads(arena)
	GameState.manual_aim = saved_aim
	return quads_on - quads_off


# --- Scenario 1: Full Normal 3-Act Victory ---

func _test_scenario_1_full_normal_3act_victory(h: E2EHarnessClass) -> void:
	seed(20261124)
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_from_title(h, "shiba", "normal")
	if not ctx.is_empty():
		var main: Node = ctx["main"]
		var arena: BattleArena = ctx["arena"]

		var saw_act1_van := false
		var saw_act2_van := false
		var saw_act3_van := false
		var van3_visited := false
		var saw_evo_draft := false
		var saw_mid_boss := false
		var saw_final_boss := false
		var saw_extraction_gate := false

		# Give combat power & sustain so real movement + primary/skill/ult clears all 6 towers + 2 bosses briskly
		GameState.apply_upgrade_mods({"damage": 3.5, "attack_speed": 1.8, "crit_chance": 0.60, "prop_damage": 2.2, "move_speed": 180.0}, "bd_blast_demo")
		GameState.quiet_coins = 40 # Ensure coin_sunflower_bonus > 0 even after optional shop spend
		GameState.total_coins_earned = 40

		# Drive through Acts 1 -> 2 -> 3 -> Final Boss -> Extraction Gate -> ResultScreen
		var max_steps := 7200
		var step := 0
		var prev_pos := arena.player.position
		var stuck_ticks := 0
		while step < max_steps and is_instance_valid(arena) and not arena.is_run_ended():
			step += 1
			if is_instance_valid(arena.player):
				arena.player.hp = arena.player.max_hp
				if arena.player.position.distance_squared_to(prev_pos) < 2.25:
					stuck_ticks += 1
				else:
					stuck_ticks = 0
				prev_pos = arena.player.position
				if not arena._pre_final_boss_pending and arena.player.rage >= arena.player.max_rage and arena.player.ult_hard_cooldown <= 0.0 and not arena.player.is_raging_visual():
					h.send_action(&"ultimate_skill", true)
					await h.step_frames(1)
					h.send_action(&"ultimate_skill", false)

			var modal_res := await _handle_open_modals(h, arena, true, 15)
			if bool(modal_res["evo"]):
				saw_evo_draft = true
			if bool(modal_res["shop"]):
				if GameState.towers_smashed >= 6:
					saw_act3_van = true
					van3_visited = true
				elif GameState.towers_smashed >= 4:
					saw_act2_van = true
				elif GameState.towers_smashed >= 2:
					saw_act1_van = true

			if arena._extraction_active and is_instance_valid(arena._extraction_gate_ref):
				saw_extraction_gate = true
				_steer_toward(h, arena, arena._extraction_gate_ref.position, stuck_ticks)
				await h.step_frames(1)
				continue

			if arena._victory_celebrate_timer > 0.0:
				_stop_movement(h)
				await h.step_frames(1)
				continue

			if is_instance_valid(arena._boss_ref) and not arena._boss_ref.dead:
				saw_final_boss = true
				_steer_toward(h, arena, arena._boss_ref.position + Vector2(56, 0), stuck_ticks)
				if arena.player.skill_cooldown <= 0.0 and arena.player.shiba_roll_timer <= 0.0:
					h.send_action(&"active_skill", true)
					await h.step_frames(1)
					h.send_action(&"active_skill", false)
				else:
					await h.step_frames(1)
				continue

			if arena._pre_final_boss_pending:
				var van3: ArenaProp = null
				if is_instance_valid(arena._pre_final_boss_van) and not arena._pre_final_boss_van.destroyed and arena._pre_final_boss_van.uses_left > 0:
					van3 = arena._pre_final_boss_van
				else:
					van3 = _find_prop_of_type(arena, "supply_van")
				if van3 != null:
					if not van3_visited and not arena._shop_open and van3.action_cooldown <= 0.0:
						if arena.has_method("get_nearby_interact_prop") and arena.get_nearby_interact_prop() == van3:
							_stop_movement(h)
							await h.tap_action(&"interact", 1)
							await h.step_frames(2)
							if arena._shop_open:
								van3_visited = true
						else:
							_steer_toward(h, arena, van3.position, stuck_ticks)
					else:
						_stop_movement(h)
				else:
					_stop_movement(h)
				await h.step_frames(1)
				continue

			if is_instance_valid(arena._mid_boss_ref) and not arena._mid_boss_ref.dead:
				saw_mid_boss = true
				_steer_toward(h, arena, arena._mid_boss_ref.position + Vector2(56, 0), stuck_ticks)
				if arena.player.skill_cooldown <= 0.0 and arena.player.shiba_roll_timer <= 0.0:
					h.send_action(&"active_skill", true)
					await h.step_frames(1)
					h.send_action(&"active_skill", false)
				else:
					await h.step_frames(1)
				continue

			var act_van := _find_prop_of_type(arena, "supply_van")
			if act_van != null and act_van.action_cooldown <= 0.0:
				if (GameState.towers_smashed == 2 and not saw_act1_van) or (GameState.towers_smashed >= 4 and not saw_act2_van):
					if arena.has_method("get_nearby_interact_prop") and arena.get_nearby_interact_prop() == act_van:
						_stop_movement(h)
						await h.tap_action(&"interact", 1)
						await h.step_frames(2)
					else:
						_steer_toward(h, arena, act_van.position, stuck_ticks)
					await h.step_frames(1)
					continue

			# Trigger Lv.4 Evo draft organically when reaching Tower 3-4 if not yet Lv.4
			if GameState.towers_smashed >= 3 and GameState.level < BalanceConfig.EVO_DRAFT_LEVEL and not saw_evo_draft:
				GameState.add_xp(GameState.xp_to_next)

			var tower := _find_prop_of_type(arena, "noise_tower")
			if tower != null:
				# Approach adjacent bike/taxi from behind relative to tower so kick snaps into tower!
				var steer_pos := tower.position + Vector2(46, 0)
				if tower.shield_active:
					for pr in arena._props:
						if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["bike", "taxi"] and not pr.slide_active:
							if pr.position.distance_to(tower.position) < 420.0:
								var behind_dir := (pr.position - tower.position).normalized()
								if arena.player.position.distance_to(pr.position + behind_dir * 45.0) > 55.0:
									steer_pos = pr.position + behind_dir * 40.0
								else:
									steer_pos = pr.position
								break
				_steer_toward(h, arena, steer_pos, stuck_ticks)
				if arena.player.skill_cooldown <= 0.0 and arena.player.shiba_roll_timer <= 0.0:
					h.send_action(&"active_skill", true)
					await h.step_frames(1)
					h.send_action(&"active_skill", false)
				else:
					await h.step_frames(1)
			else:
				_steer_toward(h, arena, arena.player.position + Vector2(120, 0), stuck_ticks)
				await h.step_frames(1)

		_stop_movement(h)
		# Allow ResultScreen mount
		await h.step_frames(6)

		h.assert_true(saw_act1_van, "Act 1 Supply Van must appear after Tower 2")
		h.assert_true(saw_evo_draft, "Evo Draft must trigger at Lv.4 / Tower 4")
		h.assert_true(saw_mid_boss, "Mid-Boss must spawn after Tower 4")
		h.assert_true(saw_act2_van, "Act 2 Supply Van must appear after Mid-Boss")
		h.assert_true(saw_act3_van, "Act 3 Pre-Boss Supply Van must appear after Tower 6")
		h.assert_true(saw_final_boss, "Final Boss must spawn after Act 3 Pre-Boss Supply Van")
		h.assert_true(saw_extraction_gate, "Sunny Meadow Extraction Gate must spawn after Final Boss defeat")
		h.assert_true(GameState.victory, "Run must conclude in victory after Extraction Gate celebration")

		var results := h.find_nodes_by_class(main, "ResultScreen")
		if h.assert_eq(results.size(), 1, "ResultScreen must mount on victory"):
			h.assert_gt(float(GameState.damage_stats.get("hero", 0.0)), 0.0, "Result damage_stats.hero > 0")
			h.assert_gt(float(GameState.damage_stats.get("total", 0.0)), 0.0, "Result damage_stats.total > 0")
			h.assert_gt(int(GameState.last_run_summary.get("coin_sunflower_bonus", 0)), 0, "Unspent quiet_coins must convert to coin_sunflower_bonus > 0")
			h.assert_true(bool(GameState.last_run_summary.get("ascension_unlocked", false)), "First Lv.0 win must unlock Ascension Lv.1")
			h.assert_eq(SaveManager.max_ascension_unlocked, 1, "SaveManager.max_ascension_unlocked must advance to 1")
			h.assert_true(FileAccess.file_exists(SaveManager.save_path), "JSON save file must be persisted")

			# Click Retry and verify clean fresh run start
			var retried := await h.click_button_by_text(main, "再暴走一局")
			h.assert_true(retried, "Should click Retry on ResultScreen")
			await h.step_frames(4)
			var arenas_retry := h.find_nodes_by_class(main, "BattleArena")
			h.assert_eq(arenas_retry.size(), 1, "Fresh BattleArena must mount on Retry")
			h.assert_eq(GameState.towers_smashed, 0, "Retry must reset towers_smashed to 0")
			h.assert_false(GameState.victory, "Retry must reset GameState.victory to false")

	await _finish_with_cleanup(h, base_orphans, "scenario_1_victory")


# --- Scenario 2: Hard, Endless & Defeat Meta-Loop ---

func _test_scenario_2_hard_endless_and_defeat_meta_loop(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	# Unlock Ascension 1 to test Hard + Ascension scaling
	SaveManager.max_ascension_unlocked = 1
	SaveManager.set_selected_ascension(1)

	var ctx_hard := await _launch_from_title(h, "cat", "hard")
	if not ctx_hard.is_empty():
		var arena_h: BattleArena = ctx_hard["arena"]
		var mults := GameState.get_combined_difficulty_mults()
		h.assert_gt(float(mults["enemy_hp_mult"]), 1.45, "Hard + Asc 1 must scale enemy_hp_mult > 1.45")
		h.assert_le(float(mults["enemy_hp_mult"]), 2.05, "Hard + Asc 1 enemy_hp_mult bounded <= 2.05")
		h.assert_false(arena_h.is_run_ended(), "Hard arena running cleanly")

	# Launch Endless mode and verify multi-loop boss rotation without ending, then suffer genuine defeat
	var ctx := await _launch_from_title(h, "shiba", "endless")
	if not ctx.is_empty():
		var main: Node = ctx["main"]
		var arena: BattleArena = ctx["arena"]
		GameState.xp_to_next = 1e9

		# Endless multi-loop: spawn and defeat 2 bosses (avoid chest modal interruption)
		var boss_types_seen: Array[String] = []
		for _loop_i in range(2):
			arena._spawn_final_boss()
			if h.assert_true(is_instance_valid(arena._boss_ref), "Endless boss should spawn"):
				boss_types_seen.append(arena._boss_ref.enemy_type)
				arena._damage_enemy(arena._boss_ref, 999999.0, Vector2.RIGHT, 0.0, true, 0.0, 0.0)
				await h.step_seconds(0.18, 120) # Clear 0.06s hitstop so _process advances endless_loops
				# Close chest draft if spawned chest was auto-picked up
				for pk in arena._pickups:
					if is_instance_valid(pk) and pk.kind == "chest":
						pk.magnet_locked = false
				await _handle_open_modals(h, arena, false, 0)
				GameState.pending_chest_drafts = 0
		h.assert_eq(GameState.endless_loops, 2, "Endless mode must advance endless_loops across 2 boss defeats")
		if h.assert_ge(boss_types_seen.size(), 2, "Endless mode must record at least 2 boss types"):
			h.assert_ne(boss_types_seen[0], boss_types_seen[1], "Endless mode must rotate boss types across loops")
		h.assert_false(arena.is_run_ended(), "Endless mode must NOT end on boss defeat")

		# Accumulate real kills/coins, then suffer fatal damage -> clean Defeat ResultScreen
		GameState.add_coins(25)
		arena._hitstop_timer = 0.0
		arena.player.invuln_timer = 0.0
		arena.player.shield = 0.0
		arena.player.hp = 10.0
		arena.player.primary_cd = 99.0
		var killer := arena._spawn_enemy("coffee", arena.player.position + Vector2(4, 0), 2.0)
		killer.max_hp = 9999.0
		killer.hp = 9999.0
		var defeat_frames := 0
		while defeat_frames < 180 and is_instance_valid(arena) and not arena.is_run_ended():
			defeat_frames += 1
			await _handle_open_modals(h, arena, false, 0)
			if is_instance_valid(killer) and not killer.dead and is_instance_valid(arena.player):
				killer.position = arena.player.position
			await h.step_frames(1)
		await h.step_frames(6)

		h.assert_false(GameState.victory, "Fatal damage must end run as defeat")
		var results := h.find_nodes_by_class(main, "ResultScreen")
		h.assert_eq(results.size(), 1, "Defeat must mount ResultScreen cleanly with no pause/input lock")
		h.assert_ge(int(SaveManager.records.get("runs_played", 0)), 1, "runs_played must increment on defeat")
		h.assert_gt(SaveManager.sunflowers, 0, "Sunflowers must be awarded on defeat")
		h.assert_gt(int(SaveManager.hero_bond_xp.get("shiba", 0)), 0, "Hero Bond XP must increase after run")
		h.assert_ge(SaveManager.run_history.size(), 1, "run_history must record completed run")

		# Return to TitleScreen -> open Workshop -> purchase upgrade, accessory, and RUN_BOONS sink
		SaveManager.sunflowers = maxi(SaveManager.sunflowers, 200)
		var back_ok := await h.click_button_by_text(main, "返回主菜单")
		h.assert_true(back_ok, "Should return from ResultScreen to TitleScreen")
		await h.step_frames(4)

		h.assert_true(await h.click_button_by_text(main, "阳光工坊"), "Should open Workshop modal")
		await h.step_frames(3)
		var upg_clicked := await h.click_button_by_text(main, "升级")
		h.assert_true(upg_clicked, "Should purchase a meta upgrade in Workshop")
		await h.step_frames(2)
		h.assert_ge(SaveManager.get_meta_level("meta_armor"), 1, "Last meta upgrade (meta_armor) level should increase")

		var boon_clicked := await h.click_button_by_text(main, "25 备战")
		h.assert_true(boon_clicked, "Should purchase repeatable post-cap RUN_BOONS sink (boon_starter_coin) in Workshop")
		await h.step_frames(2)
		h.assert_ge(SaveManager.get_run_boon_count("boon_starter_coin"), 1, "boon_starter_coin reserve should increment")

		h.assert_true(await h.click_button_by_text(main, "萌宠装扮屋"), "Should click Wardrobe tab in Workshop")
		await h.step_frames(2)
		var acc_clicked := await h.click_button_by_text(main, "解锁")
		if not acc_clicked:
			acc_clicked = await h.click_button_by_text(main, "立刻穿戴")
		h.assert_true(acc_clicked, "Should unlock or equip an accessory in Wardrobe tab")
		await h.step_frames(2)

		h.assert_true(await h.click_button_by_text(main, "关闭"), "Should close Workshop modal")
		await h.step_frames(2)

		# Verify save persistence reload & start next run with persisted bonuses
		SaveManager.save_now()
		SaveManager.load_save()
		h.assert_ge(SaveManager.get_meta_level("meta_armor"), 1, "Meta upgrade must persist after load_save()")
		h.assert_ge(SaveManager.get_run_boon_count("boon_starter_coin"), 1, "Run boon must persist after load_save()")

		h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Should click Play after Workshop")
		await h.step_frames(3)
		h.assert_true(await h.click_button_by_text(main, "出发毛绒大暴走"), "Should click Launch for next run")
		await h.step_frames(4)
		var next_arenas := h.find_nodes_by_class(main, "BattleArena")
		if h.assert_eq(next_arenas.size(), 1, "Next run should start cleanly"):
			h.assert_true("boon_starter_coin" in GameState.active_run_boons, "Persisted Run Boon must activate on next run")
			h.assert_ge(GameState.quiet_coins, 35, "boon_starter_coin must grant +35 starting quiet_coins")

	await _finish_with_cleanup(h, base_orphans, "scenario_2_meta_loop")


# --- Scenario 3: Keyboard, Gamepad & UI/HUD UX Walkthrough ---

func _test_scenario_3_keyboard_gamepad_ui_walkthrough(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var main := await h.boot_main()
	if is_instance_valid(main):
		var titles := h.find_nodes_by_class(main, "TitleScreen")
		if h.assert_eq(titles.size(), 1, "TitleScreen should boot"):
			var title_node: TitleScreen = titles[0] as TitleScreen

			# 1. Global Focus Contract (FOCUS_ALL + visible focus StyleBox + TitleScreen traversal + Workshop & Guide)
			var play_btn := h.find_button_by_text(main, "开始暴走")
			if h.assert_true(play_btn != null, "Title Play button should exist"):
				h.assert_eq(play_btn.focus_mode, Control.FOCUS_ALL, "UITheme.style_button must set FOCUS_ALL")
				h.assert_true(_has_focus_stylebox(play_btn), "UITheme.style_button must provide non-empty focus StyleBox")
			await _assert_focus_traversal(h, title_node, "TitleScreen", JOY_BUTTON_DPAD_DOWN)

			# Workshop modal: open, TAB containment, keyboard & gamepad tab switch, JOY_BUTTON_B close
			h.assert_true(await h.click_button_by_text(title_node, "阳光工坊"), "Should open Workshop modal")
			await h.step_frames(3)
			if h.assert_true(title_node._workshop_overlay != null and title_node._workshop_overlay.visible, "Workshop overlay should be visible"):
				h.assert_eq(title_node._workshop_tab, "upgrades", "Workshop should open on upgrades tab")
				await h.tap_key(KEY_TAB, 1)
				var fw1 := title_node.get_viewport().gui_get_focus_owner()
				await h.tap_key(KEY_TAB, 1)
				var fw2 := title_node.get_viewport().gui_get_focus_owner()
				h.assert_true(fw1 != null and fw2 != null and fw1 != fw2 and title_node._workshop_overlay.is_ancestor_of(fw1) and title_node._workshop_overlay.is_ancestor_of(fw2), "Workshop KEY_TAB traversal must stay inside Workshop overlay")
				var wardrobe_btn: Button = title_node._workshop_tab_btns.get("wardrobe") as Button
				for _wt in range(20):
					if title_node.get_viewport().gui_get_focus_owner() == wardrobe_btn:
						break
					await h.tap_key(KEY_TAB, 1)
				await h.tap_key(KEY_ENTER, 1)
				await h.step_frames(2)
				h.assert_eq(title_node._workshop_tab, "wardrobe", "Workshop keyboard TAB+ENTER must switch to wardrobe tab")
				var ach_btn: Button = title_node._workshop_tab_btns.get("achievements") as Button
				for _wa in range(8):
					if title_node.get_viewport().gui_get_focus_owner() == ach_btn:
						break
					h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, true, 0)
					await h.step_frames(1)
					h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, false, 0)
					await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_A, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_A, false, 0)
				await h.step_frames(2)
				h.assert_eq(title_node._workshop_tab, "achievements", "Workshop gamepad DPAD+A must switch to achievements tab")
				h.send_joy_button(JOY_BUTTON_B, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_B, false, 0)
				await h.step_frames(3)
				h.assert_false(title_node._workshop_overlay.visible, "JOY_BUTTON_B must close Workshop modal")
				if title_node._workshop_overlay.visible:
					h.assert_true(await h.click_button_by_text(title_node._workshop_overlay, "✖ 关闭"), "Fallback close Workshop modal")
					await h.step_frames(3)

			# Guide modal: open, TAB containment, keyboard & gamepad tab switch, IME-safe KEY_ESCAPE close
			h.assert_true(await h.click_button_by_text(title_node, "玩法"), "Should open Guide modal")
			await h.step_frames(3)
			if h.assert_true(title_node._guide_overlay != null and title_node._guide_overlay.visible, "Guide overlay should be visible"):
				h.assert_eq(title_node._guide_tab, "rules", "Guide should open on rules tab")
				await h.tap_key(KEY_TAB, 1)
				var fg1 := title_node.get_viewport().gui_get_focus_owner()
				await h.tap_key(KEY_TAB, 1)
				var fg2 := title_node.get_viewport().gui_get_focus_owner()
				h.assert_true(fg1 != null and fg2 != null and fg1 != fg2 and title_node._guide_overlay.is_ancestor_of(fg1) and title_node._guide_overlay.is_ancestor_of(fg2), "Guide KEY_TAB traversal must stay inside Guide overlay")
				var squad_btn: Button = title_node._guide_tab_btns.get("squad") as Button
				for _gt in range(20):
					if title_node.get_viewport().gui_get_focus_owner() == squad_btn:
						break
					await h.tap_key(KEY_TAB, 1)
				await h.tap_key(KEY_ENTER, 1)
				await h.step_frames(2)
				h.assert_eq(title_node._guide_tab, "squad", "Guide keyboard TAB+ENTER must switch to squad tab")
				var enemies_btn: Button = title_node._guide_tab_btns.get("enemies") as Button
				for _ge in range(8):
					if title_node.get_viewport().gui_get_focus_owner() == enemies_btn:
						break
					h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, true, 0)
					await h.step_frames(1)
					h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, false, 0)
					await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_A, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_A, false, 0)
				await h.step_frames(2)
				h.assert_eq(title_node._guide_tab, "enemies", "Guide gamepad DPAD+A must switch to enemies tab")
				await h.tap_key(0, 1, KEY_ESCAPE)
				await h.step_frames(3)
				h.assert_false(title_node._guide_overlay.visible, "IME physical_keycode KEY_ESCAPE must close Guide modal")
				if title_node._guide_overlay.visible:
					h.assert_true(await h.click_button_by_text(title_node._guide_overlay, "✖ 关闭"), "Fallback close Guide modal")
					await h.step_frames(3)

			# 2. Open SettingsModal -> test backdrop non-dismissal, IME physical_keycode rebind, duplicate rejection, multi-key preservation, focus traversal
			h.assert_true(await h.click_button_by_text(main, "设置"), "Should open SettingsModal")
			await h.step_frames(3)
			var s_modals := h.find_nodes_by_class(main, "SettingsModal")
			if h.assert_eq(s_modals.size(), 1, "SettingsModal should exist"):
				var sm: SettingsModal = s_modals[0] as SettingsModal
				h.assert_true(sm.visible, "SettingsModal should be visible")

				# Backdrop click outside card must NOT dismiss SettingsModal
				h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), true)
				await h.step_frames(1)
				h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), false)
				await h.step_frames(2)
				h.assert_true(sm.visible, "Backdrop click must NOT dismiss SettingsModal")
				if not sm.visible:
					h.assert_true(await h.click_button_by_text(main, "设置"), "Should reopen SettingsModal after failed backdrop test")
					await h.step_frames(3)

				# IME-safe rebind: keycode=0, physical_keycode=KEY_G
				h.assert_true(await h.click_button_by_text(sm, "主动技"), "Should click active_skill rebind button")
				h.assert_eq(sm._rebinding_action, "active_skill", "SettingsModal should enter rebind state for active_skill")
				await h.step_frames(1)
				await h.tap_key(0, 1, KEY_G)
				await h.step_frames(2)
				h.assert_eq(GameState.get_action_key_label("active_skill"), "G", "Rebinding active_skill via physical_keycode=KEY_G (keycode=0) must succeed")

				# Verify unmodified ultimate_skill still preserves multi-key default [KEY_E, KEY_Q]
				var ult_keys: Array[int] = []
				for ev in InputMap.action_get_events("ultimate_skill"):
					if ev is InputEventKey:
						ult_keys.append(int((ev as InputEventKey).physical_keycode))
				h.assert_true((KEY_E in ult_keys) and (KEY_Q in ult_keys), "Unmodified ultimate_skill must preserve both KEY_E and KEY_Q")

				# Duplicate keybind rejection: attempt to bind ultimate_skill to KEY_G too
				h.assert_true(await h.click_button_by_text(sm, "暴走大招"), "Should click ultimate_skill rebind button")
				h.assert_eq(sm._rebinding_action, "ultimate_skill", "SettingsModal should enter rebind state for ultimate_skill")
				await h.step_frames(1)
				await h.tap_key(0, 1, KEY_G)
				await h.step_frames(2)
				h.assert_ne(GameState.get_action_key_label("ultimate_skill"), "G", "SettingsModal must reject duplicate keybind KEY_G for ultimate_skill")
				await h.tap_key(0, 1, KEY_ESCAPE)
				await h.step_frames(1)
				h.assert_eq(sm._rebinding_action, "", "ESC must cancel pending rebind after duplicate rejection")

				# Enable default_manual_aim
				h.assert_true(await h.click_button_by_text(sm, "默认瞄准"), "Should click default_manual_aim toggle")
				await h.step_frames(1)
				h.assert_true(bool(SaveManager.get_setting("default_manual_aim", false)), "SettingsModal toggle should enable default_manual_aim")

				# Focus traversal inside SettingsModal
				await _assert_focus_traversal(h, sm, "SettingsModal", JOY_BUTTON_DPAD_DOWN)

				# Close SettingsModal explicitly
				h.assert_true(await h.click_button_by_text(sm, "完成"), "Should click SettingsModal Done button")
				await h.step_frames(2)
				h.assert_false(sm.visible, "Explicit Close button must close SettingsModal")

			# 3. Navigate to TitleSelectScreen -> verify locked alt disabled, dynamic prompt, IME keyboard + focus + gamepad nav
			h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Should click Play to open TitleSelectScreen")
			await h.step_frames(3)
			var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
			if h.assert_eq(selects.size(), 1, "TitleSelectScreen should mount"):
				var tsel: TitleSelectScreen = selects[0] as TitleSelectScreen
				var locked_alt := h.find_button_by_text(tsel, "第二流派", true)
				if h.assert_true(locked_alt != null, "Locked alt loadout button should exist"):
					h.assert_true(locked_alt.disabled, "Locked alt loadout button must have disabled == true")

				# Verify dynamic prompt reflects rebound [G] instead of stale [Space]
				h.assert_true(tsel._skill_label.text.contains("[G]"), "TitleSelectScreen skill label must dynamically display [G]")
				h.assert_false(tsel._skill_label.text.contains("[Space]"), "TitleSelectScreen skill label must not show stale [Space]")

				# IME-safe keyboard hero selection
				await h.tap_key(0, 1, KEY_RIGHT)
				await h.step_frames(2)
				h.assert_eq(tsel.selected_id, "cat", "IME physical_keycode KEY_RIGHT should move selection to cat")
				await h.tap_key(0, 1, KEY_LEFT)
				await h.step_frames(2)
				h.assert_eq(tsel.selected_id, "shiba", "IME physical_keycode KEY_LEFT should move selection back to shiba")

				# Gamepad DPAD hero switch BEFORE KEY_TAB sets GUI focus onto a button
				h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, false, 0)
				await h.step_frames(2)
				h.assert_eq(tsel.selected_id, "cat", "JOY_BUTTON_DPAD_RIGHT should move selection to cat")

				# KEY_TAB focus traversal -> reach Start Run button -> JOY_BUTTON_A launch
				await h.tap_key(KEY_TAB, 1)
				await h.step_frames(1)
				var ft1 := tsel.get_viewport().gui_get_focus_owner()
				await h.tap_key(KEY_TAB, 1)
				await h.step_frames(1)
				var ft2 := tsel.get_viewport().gui_get_focus_owner()
				h.assert_true(ft1 != null and ft2 != null and ft1 != ft2 and tsel.is_ancestor_of(ft1) and tsel.is_ancestor_of(ft2), "TitleSelectScreen KEY_TAB must traverse focus")

				var start_btn := h.find_button_by_text(tsel, "出发毛绒大暴走")
				for _st in range(28):
					if is_instance_valid(start_btn) and main.get_viewport().gui_get_focus_owner() == start_btn:
						break
					await h.tap_key(KEY_TAB, 1)
					await h.step_frames(1)
				h.assert_eq(main.get_viewport().gui_get_focus_owner(), start_btn, "KEY_TAB must reach Start Run button on TitleSelectScreen")

				# Restore selection to cat (KEY_TAB traversal through portrait cards moved selection to capybara via focus_entered)
				await h.tap_key(0, 1, KEY_2)
				await h.step_frames(2)
				h.assert_eq(tsel.selected_id, "cat", "KEY_2 must select cat while keeping Start Run focused")

				h.send_joy_button(JOY_BUTTON_A, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_A, false, 0)
				await h.step_frames(4)

			# 4. In BattleArena: BattleHUD filters, 1280x720 non-overlap, dynamic labels, Manual Aim + rebound KEY_G, Pause/Draft/Shop guards
			var arenas := h.find_nodes_by_class(main, "BattleArena")
			var arena_mounted := h.assert_eq(arenas.size(), 1, "BattleArena should mount from gamepad launch")
			if not arena_mounted and not selects.is_empty() and is_instance_valid(selects[0]):
				h.assert_true(await h.click_button_by_text(selects[0], "出发毛绒大暴走"), "Fallback click Start Run on TitleSelectScreen")
				await h.step_frames(4)
				arenas = h.find_nodes_by_class(main, "BattleArena")
				arena_mounted = arenas.size() == 1
			if arena_mounted:
				var arena: BattleArena = arenas[0] as BattleArena
				arena.player.invuln_timer = 99.0
				var hud := arena.hud
				if h.assert_true(hud != null, "BattleHUD should exist"):
					h.assert_eq(hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "BattleHUD root must be MOUSE_FILTER_IGNORE")
					h.assert_eq(hud._compass_overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "_compass_overlay must be MOUSE_FILTER_IGNORE")
					h.assert_eq(hud._toast_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "_toast_panel must be MOUSE_FILTER_IGNORE")
					if h.assert_true(hud._tutorial_panel != null, "_tutorial_panel should exist on fresh save"):
						h.assert_eq(hud._tutorial_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "_tutorial_panel must be MOUSE_FILTER_IGNORE")
						h.assert_true(hud._tutorial_label.text.contains("[A/RB]"), "BattleHUD tutorial must dynamically adapt to gamepad launch [A/RB]")
						h.assert_false(hud._tutorial_label.text.contains("[Space]"), "BattleHUD tutorial must not show stale [Space]")
					h.assert_true(hud._skill_btn.text.contains("[A/RB]"), "BattleHUD skill button must dynamically adapt to gamepad launch [A/RB]")
					h.assert_false(hud._skill_btn.text.contains("[Space]"), "BattleHUD skill button must not show stale [Space]")

					# Spawn boss + toast so _boss_panel, _toast_panel, _tutorial_panel are all visible at 1280x720
					arena._spawn_final_boss()
					hud.queue_toast({"icon": "🏆", "title": "测试成就", "reward": 25})
					await h.step_frames(4)
					var vp_rect := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
					var r_boss := hud._boss_panel.get_global_rect()
					var r_toast := hud._toast_panel.get_global_rect()
					h.assert_true(hud._boss_panel.visible and hud._toast_panel.visible, "Boss and Toast panels should both be visible")
					h.assert_true(vp_rect.encloses(r_boss), "_boss_panel must stay inside 1280x720")
					h.assert_true(vp_rect.encloses(r_toast), "_toast_panel must stay inside 1280x720")
					h.assert_false(r_boss.intersects(r_toast), "_boss_panel and _toast_panel must NOT overlap at 1280x720")
					if h.assert_true(hud._tutorial_panel != null and hud._tutorial_panel.visible, "_tutorial_panel must be visible on fresh save"):
						var r_tut := hud._tutorial_panel.get_global_rect()
						h.assert_true(vp_rect.encloses(r_tut), "_tutorial_panel must stay inside 1280x720")
						h.assert_false(r_boss.intersects(r_tut), "_boss_panel and _tutorial_panel must NOT overlap at 1280x720")
						h.assert_false(r_toast.intersects(r_tut), "_toast_panel and _tutorial_panel must NOT overlap at 1280x720")
					for btn_pair in [[hud._skill_btn, "_skill_btn"], [hud._ult_btn, "_ult_btn"], [hud._aim_btn, "_aim_btn"]]:
						var hbtn: Button = btn_pair[0] as Button
						if hbtn != null and hbtn.visible:
							h.assert_true(vp_rect.encloses(hbtn.get_global_rect()), "%s must stay inside 1280x720" % String(btn_pair[1]))

				# Verify Manual Aim propagated + reticle renders in open combat + rebound IME KEY_G aims toward left cursor while moving right
				h.assert_true(GameState.manual_aim, "SettingsModal default_manual_aim must enable manual_aim in BattleArena")
				h.send_mouse_move(Vector2(140.0, 360.0))
				await h.step_frames(2)
				if hud != null:
					h.assert_true(hud._skill_btn.text.contains("[G]"), "BattleHUD skill button must dynamically switch back to [G] on mouse/keyboard input")
				h.assert_gt(_measure_reticle_quad_delta(arena), 0, "Manual Aim reticle must emit quads when unpaused and no modal is open")

				arena.player.skill_cooldown = 0.0
				arena.player.cat_box_timer = 0.0
				arena.player.spring_air_timer = 0.0
				h.send_action(&"move_right", true)
				await h.step_frames(3)
				await h.tap_key(0, 1, KEY_G)
				h.send_action(&"move_right", false)
				await h.step_frames(1)
				h.assert_gt(arena.player.cat_box_timer, 0.0, "Rebound physical_keycode KEY_G must trigger cat active_skill")
				h.assert_gt(arena.player.skill_cooldown, 0.0, "Rebound KEY_G active_skill must start cooldown")
				h.assert_lt(arena.player.cat_box_vel.x, -50.0, "In Manual Aim, rebound KEY_G active_skill must aim toward left cursor even while moving right")
				arena.player.cat_box_timer = 0.0
				arena.player.cat_box_vel = Vector2.ZERO

				# PauseModal: no backdrop dismissal + dynamic hints + reticle hidden + focus traversal
				await h.tap_action(&"pause_game", 1)
				await h.step_frames(2)
				h.assert_true(arena._paused and arena._pause_modal.visible, "PauseModal should open")
				h.assert_true(arena._pause_modal._hint_label.text.contains("[G]"), "PauseModal hint must dynamically display [G]")
				h.assert_eq(_measure_reticle_quad_delta(arena), 0, "Manual Aim reticle must be hidden while PauseModal is open")
				h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), true)
				await h.step_frames(1)
				h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(20.0, 20.0), false)
				await h.step_frames(2)
				h.assert_true(arena._paused and arena._pause_modal.visible, "Backdrop click must NOT dismiss PauseModal")
				if not arena._paused:
					await h.tap_action(&"pause_game", 1)
					await h.step_frames(2)
				await _assert_focus_traversal(h, arena._pause_modal, "PauseModal", JOY_BUTTON_DPAD_DOWN)
				h.assert_true(await h.click_button_by_text(arena._pause_modal, "继续狂飙逃离"), "PauseModal Resume button must be clickable")
				await h.step_frames(2)

				# DraftModal: separate <0.25s opens for KEY_1 & button click; >=0.25s reticle hidden, focus traversal, Banish, pick
				arena._open_draft_overlay(false)
				await h.step_frames(2)
				h.assert_gt(float(arena._draft_modal.get("_open_guard")), 0.0, "DraftModal _open_guard must be > 0 before KEY_1 guard check")
				await h.tap_key(KEY_1, 1)
				h.assert_true(arena._draft_open, "DraftModal < 0.25s guard must block KEY_1")
				if arena._draft_open:
					arena._draft_modal.close_draft()
					arena._draft_open = false
					await h.step_frames(1)

				GameState.buddies.clear()
				arena._open_draft_overlay(false)
				await h.step_frames(2)
				h.assert_gt(float(arena._draft_modal.get("_open_guard")), 0.0, "DraftModal _open_guard must be > 0 before button guard check")
				h.assert_true(await h.click_button_by_text(arena._draft_modal, "就选这个"), "DraftModal pick button must be clickable")
				h.assert_true(arena._draft_open, "DraftModal < 0.25s guard must block button click too")
				if not arena._draft_open:
					GameState.buddies.clear()
					arena._open_draft_overlay(false)
					await h.step_frames(2)

				await _wait_modal_guard_ready(h, arena._draft_modal, 90)
				h.assert_eq(_measure_reticle_quad_delta(arena), 0, "Manual Aim reticle must be hidden while DraftModal is open")
				await _assert_focus_traversal(h, arena._draft_modal, "DraftModal", JOY_BUTTON_DPAD_RIGHT)
				# Ensure focus is on a card button (not reroll_btn) and all cards are banishable before Banish shortcut check
				var pick_probe := h.find_button_by_text(arena._draft_modal, "就选这个")
				if is_instance_valid(pick_probe) and pick_probe.focus_mode != Control.FOCUS_NONE:
					for _dt in range(10):
						var fo := arena._draft_modal.get_viewport().gui_get_focus_owner()
						if fo is Button and ((fo as Button).text.contains("就选这个") or (fo as Button).text.contains("🚫禁")):
							break
						await h.tap_key(KEY_TAB, 1)
						await h.step_frames(1)
				# Check keyboard Banish shortcut (contract: DraftModal supports keyboard/gamepad Banish shortcut)
				var ban_before := GameState.draft_banishes
				await h.tap_key(KEY_B, 1)
				await h.step_frames(2)
				if GameState.draft_banishes == ban_before:
					await h.tap_key(KEY_X, 1)
					await h.step_frames(2)
				h.assert_lt(GameState.draft_banishes, ban_before, "DraftModal must support a keyboard Banish shortcut after guard ready")
				await _wait_modal_guard_ready(h, arena._draft_modal, 90)
				await h.tap_key(KEY_1, 1)
				await h.step_frames(2)
				h.assert_false(arena._draft_open, "DraftModal should close cleanly on pick after guard ready")

				# StreetShopModal: separate fresh opens for Close / Buy / Lock / Reroll <0.25s guards
				GameState.quiet_coins = 200
				GameState.shop_locked_items.clear()

				# 1) Close button <0.25s guard FIRST (before Buy _try_buy()->_rebuild_ui() can destroy go_btn)
				arena._open_street_shop(1, false)
				await h.step_frames(2)
				h.assert_gt(float(arena._shop_modal.get("_open_guard")), 0.0, "StreetShopModal _open_guard must be > 0 before Close guard check")
				h.assert_true(await h.click_button_by_text(arena._shop_modal, "继续出城狂飙"), "StreetShopModal Close button must be clickable")
				h.assert_true(arena._shop_open, "StreetShopModal < 0.25s guard must block Close button click")
				if arena._shop_open:
					arena._shop_modal.close_shop(true)
					await h.step_frames(1)

				# 2) Buy button <0.25s guard
				arena._open_street_shop(1, false)
				await h.step_frames(2)
				h.assert_gt(float(arena._shop_modal.get("_open_guard")), 0.0, "StreetShopModal _open_guard must be > 0 before Buy guard check")
				var coins_before := GameState.quiet_coins
				h.assert_true(await h.click_button_by_text(arena._shop_modal, "购买"), "StreetShopModal Buy button must be clickable")
				h.assert_eq(GameState.quiet_coins, coins_before, "StreetShopModal < 0.25s guard must block Buy button click")
				if arena._shop_open:
					arena._shop_modal.close_shop(true)
					await h.step_frames(1)

				# 3) Lock button <0.25s guard
				arena._open_street_shop(1, false)
				await h.step_frames(2)
				h.assert_gt(float(arena._shop_modal.get("_open_guard")), 0.0, "StreetShopModal _open_guard must be > 0 before Lock guard check")
				h.assert_true(await h.click_button_by_text(arena._shop_modal, "🔓"), "StreetShopModal Lock button must be clickable")
				var any_locked_early := false
				for it in arena._shop_modal.get_inventory():
					if bool((it as Dictionary).get("locked", false)):
						any_locked_early = true
				h.assert_false(any_locked_early, "StreetShopModal < 0.25s guard must block Lock button click")
				if arena._shop_open:
					arena._shop_modal.close_shop(true)
					await h.step_frames(1)

				# 4) Reroll button <0.25s guard
				GameState.quiet_coins = 200
				GameState.shop_locked_items.clear()
				arena._open_street_shop(1, false)
				await h.step_frames(2)
				h.assert_gt(float(arena._shop_modal.get("_open_guard")), 0.0, "StreetShopModal _open_guard must be > 0 before Reroll guard check")
				var reroll_coins_early := GameState.quiet_coins
				h.assert_true(await h.click_button_by_text(arena._shop_modal, "刷新货架"), "StreetShopModal Reroll button must be clickable")
				h.assert_eq(GameState.quiet_coins, reroll_coins_early, "StreetShopModal < 0.25s guard must block Reroll button click")

				# Post-guard (>=0.25s) Shop workflow: reticle hidden, focus traversal, Lock (JOY_BUTTON_X), Reroll (KEY_R & JOY_BUTTON_Y), Buy, Close
				await _wait_modal_guard_ready(h, arena._shop_modal, 90)
				GameState.quiet_coins = 200
				h.assert_eq(_measure_reticle_quad_delta(arena), 0, "Manual Aim reticle must be hidden while StreetShopModal is open")

				await h.tap_key(KEY_TAB, 1)
				await h.step_frames(1)
				var fsh1 := arena._shop_modal.get_viewport().gui_get_focus_owner()
				await h.tap_key(KEY_TAB, 1)
				await h.step_frames(1)
				var fsh2 := arena._shop_modal.get_viewport().gui_get_focus_owner()
				h.assert_true(fsh1 != null and fsh2 != null and fsh1 != fsh2 and arena._shop_modal.is_ancestor_of(fsh1) and arena._shop_modal.is_ancestor_of(fsh2), "KEY_TAB must traverse focus inside StreetShopModal")

				var shop_idx_before := arena._shop_modal._focus_idx
				h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_DPAD_RIGHT, false, 0)
				await h.step_frames(2)
				var fsh3 := arena._shop_modal.get_viewport().gui_get_focus_owner()
				h.assert_ne(arena._shop_modal._focus_idx, shop_idx_before, "JOY_BUTTON_DPAD_RIGHT must advance StreetShopModal._focus_idx")
				h.assert_true(fsh3 != null and arena._shop_modal.is_ancestor_of(fsh3) and (not is_instance_valid(fsh2) or fsh3 != fsh2), "JOY_BUTTON_DPAD_RIGHT must keep valid GUI focus advancing inside StreetShopModal")

				var lock_slot := arena._shop_modal._focus_idx
				var lock_id := String(arena._shop_modal.get_inventory()[lock_slot]["id"])
				var lock_before := bool(arena._shop_modal.get_inventory()[lock_slot].get("locked", false))
				h.send_joy_button(JOY_BUTTON_X, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_X, false, 0)
				await h.step_frames(2)
				h.assert_ne(bool(arena._shop_modal.get_inventory()[lock_slot].get("locked", false)), lock_before, "JOY_BUTTON_X must toggle lock on focused shop item after guard ready")

				var coins_pre_r := GameState.quiet_coins
				var cost_pre_r := arena._shop_modal._reroll_cost
				await h.tap_key(0, 1, KEY_R)
				await h.step_frames(2)
				h.assert_eq(GameState.quiet_coins, coins_pre_r - cost_pre_r, "StreetShopModal physical_keycode KEY_R Reroll must spend reroll cost after guard ready")
				h.assert_gt(arena._shop_modal._reroll_cost, cost_pre_r, "Reroll cost must scale up after reroll")
				var preserved := false
				for it in arena._shop_modal.get_inventory():
					if String((it as Dictionary).get("id", "")) == lock_id:
						preserved = true
						break
				h.assert_true(preserved, "Locked shop item must be preserved across Reroll")

				var coins_pre_y := GameState.quiet_coins
				h.send_joy_button(JOY_BUTTON_Y, true, 0)
				await h.step_frames(1)
				h.send_joy_button(JOY_BUTTON_Y, false, 0)
				await h.step_frames(2)
				h.assert_lt(GameState.quiet_coins, coins_pre_y, "StreetShopModal JOY_BUTTON_Y Reroll must succeed after guard ready")

				var coins_pre_buy := GameState.quiet_coins
				h.assert_true(await h.click_button_by_text(arena._shop_modal, "购买"), "StreetShopModal Buy button must be clickable after guard ready")
				await h.step_frames(2)
				h.assert_lt(GameState.quiet_coins, coins_pre_buy, "StreetShopModal Buy button must succeed after guard ready")
				h.assert_true(await h.click_button_by_text(arena._shop_modal, "继续出城狂飙"), "StreetShopModal Close button must be clickable after guard ready")
				await h.step_frames(2)
				h.assert_false(arena._shop_open, "StreetShopModal Close button must succeed after guard ready")

				# Transition to ResultScreen & test keyboard/gamepad nav
				arena._finish_run(true)
				await h.step_frames(4)
				var res_screens := h.find_nodes_by_class(main, "ResultScreen")
				if h.assert_eq(res_screens.size(), 1, "ResultScreen should mount"):
					await _wait_modal_guard_ready(h, res_screens[0] as Control, 90)
					await h.tap_key(0, 1, KEY_ESCAPE) # IME physical_keycode ESC -> main menu
					await h.step_frames(4)
					h.assert_eq(h.find_nodes_by_class(main, "TitleScreen").size(), 1, "physical_keycode ESC on ResultScreen should return to TitleScreen")

	await _finish_with_cleanup(h, base_orphans, "scenario_3_ui_walkthrough")


# --- Scenario 4: Deep Build Synergy + Shrine/Curse + Multi-Cycle Leak Audit ---

func _test_scenario_4_deep_build_synergy_and_leak_audit(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_from_title(h, "hamster", "normal")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		GameState.xp_to_next = 1e9
		arena.player.invuln_timer = 99.0

		# Full 3-buddy squad (MAX_SQUAD_BUDDIES = 3) with bubble_zap + full_parade
		GameState.buddies.clear()
		GameState.add_buddy_level("frog")
		GameState.add_buddy_level("fox")
		GameState.add_buddy_level("bunny")
		arena._sync_buddies_from_state()
		h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Squad must have 3 buddies")
		h.assert_true(GameState.has_synergy("bubble_zap"), "bubble_zap active")
		h.assert_true(GameState.has_synergy("full_parade"), "full_parade active")

		# Acquire 4pc Volt + 2+2 Duo Fusions (volt_blast) + Hero Evolution
		GameState.apply_upgrade_mods({"attack_speed": 0.12}, "bd_volt_claw")
		GameState.apply_upgrade_mods({"area_mult": 0.12}, "bd_volt_chain")
		GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
		GameState.unlock_evolution("evo_hamster_ricochet")
		h.assert_eq(GameState.get_archetype_tier("volt"), 4, "Volt 4pc resonance active")
		h.assert_true(GameState.has_fusion("volt_blast"), "volt_blast 2+2 Duo Fusion active")

		# Risk Shrine & curse_loud_pride contract check
		h.assert_true(GameState.has_method("roll_shrine_offers"), "GameState must implement roll_shrine_offers()")
		h.assert_true(GameState.has_method("roll_curse_choices"), "GameState must implement roll_curse_choices()")
		GameState.apply_upgrade_mods({"crit_chance": 0.14, "rage_gain": 0.35, "damage": 0.16, "db_resist": -0.25}, "curse_loud_pride")
		h.assert_lt(float(GameState.get_stats()["db_resist"]), 0.0, "curse_loud_pride must yield negative db_resist")

		# Active combat generating hero + fusions + props + buddies damage attribution
		var bike := arena._spawn_prop("bike", arena.player.position + Vector2(85, 0))
		for k in range(10):
			var e := arena._spawn_enemy("coffee", arena.player.position + Vector2(140 + float(k % 4) * 35.0, float(k / 4) * 35.0 - 35.0), 1.0)
			e.apply_status("mark", 1, 6.0)
			e.apply_status("shock", 2, 6.0)
		var dummy := arena._spawn_enemy("coffee", arena.player.position + Vector2(115, 0), 1.0)
		dummy.max_hp = 5000.0
		dummy.hp = 5000.0
		arena.spatial_grid.rebuild(arena._enemies)
		arena._launch_vehicle_prop(bike, Vector2.RIGHT, 1.0)
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		arena.player.primary_cd = 0.0
		arena.execute_buddy_skill("fox", arena.player.position, dummy.position, 24.0, 2, false, GameState.get_stats())
		await h.step_seconds(0.9, 180)

		h.assert_gt(float(GameState.damage_stats.get("hero", 0.0)), 0.0, "damage_stats.hero > 0")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "damage_stats.fusions > 0")
		h.assert_gt(float(GameState.damage_stats.get("props", 0.0)), 0.0, "damage_stats.props > 0")
		var bd_stats: Dictionary = GameState.damage_stats.get("buddies", {})
		h.assert_gt(bd_stats.size(), 0, "damage_stats.buddies must record buddy damage")

	# Multi-cycle startup/run/shutdown leak audit
	for _cycle in range(2):
		var cyc_ctx := await _launch_from_title(h, "cat", "normal")
		if not cyc_ctx.is_empty():
			var cyc_arena: BattleArena = cyc_ctx["arena"]
			await h.step_frames(12)
			cyc_arena._finish_run(false)
			await h.step_frames(3)
			h.assert_true(await h.click_button_by_text(cyc_ctx["main"], "返回主菜单"), "Should click Return to Title on ResultScreen")
			await h.step_frames(3)
		var c_res := await h.cleanup_mounted()
		h.assert_le(int(c_res.get("orphan_nodes", 0)), base_orphans, "Multi-cycle teardown must introduce 0 orphan leaks")

	await _finish_with_cleanup(h, base_orphans, "scenario_4_build_and_leaks")


# --- Scenario 5: High-Load Combat Survivability ---

func _test_scenario_5_high_load_combat_survivability(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_from_title(h, "hamster", "normal")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		GameState.xp_to_next = 1e9
		arena.player.invuln_timer = 99.0
		arena.player.rage = arena.player.max_rage

		GameState.unlock_evolution("evo_hamster_ricochet")
		GameState.unlock_evolution("evo_hamster_auto_ring")
		GameState.buddies.clear()
		GameState.buddies["fox"] = 5
		GameState.buddies["frog"] = 5
		GameState.buddies["bunny"] = 5
		arena._sync_buddies_from_state()

		# Spawn ~115 mixed tactical enemies across all 11 types + Boss + 2 towers + 16 props + 65 pickups (>55 merge)
		var etypes := ["alarm", "scooter", "megaphone", "drill", "speaker", "traffic", "coffee", "barrier", "dancer_speaker", "drone", "sprinkler"]
		for i in range(115):
			var a := float(i) / 115.0 * TAU
			var dist := 180.0 + float(i % 5) * 90.0
			arena._spawn_enemy(String(etypes[i % etypes.size()]), arena.player.position + Vector2(cos(a), sin(a)) * dist, 1.35, i % 19 == 0)

		arena._spawn_final_boss()
		if is_instance_valid(arena._boss_ref):
			arena._boss_ref.hp = arena._boss_ref.max_hp * 0.45
			arena.on_boss_enter_phase2(arena._boss_ref)

		for ti in range(2):
			arena._spawn_prop("noise_tower", arena.player.position + Vector2(360.0 * (1.0 if ti == 0 else -1.0), 120.0))
		var p_pool := ["box", "hydrant", "bike", "taxi", "cherry_tree", "spring", "boba", "planter"]
		for pi in range(16):
			var pa := float(pi) / 16.0 * TAU
			arena._spawn_prop(String(p_pool[pi % p_pool.size()]), arena.player.position + Vector2(cos(pa), sin(pa)) * 280.0)

		for xi in range(65):
			var xa := float(xi) / 65.0 * TAU
			arena._spawn_pickup("bubble", arena.player.position + Vector2(cos(xa), sin(xa)) * 420.0, 0, 3.0, 0.0)

		h.assert_le(arena._pickups.size(), BalanceConfig.MAX_GROUND_PICKUPS, "MAX_GROUND_PICKUPS = 55 merge cap must bound pickups")

		# Drive continuous circular movement + primary + active skill + ult over >= 120 real process_frames
		for f in range(130):
			var seg := (f / 32) % 4
			h.send_action(&"move_right", seg == 0)
			h.send_action(&"move_down", seg == 1)
			h.send_action(&"move_left", seg == 2)
			h.send_action(&"move_up", seg == 3)
			if f == 4:
				await h.tap_action(&"ultimate_skill", 1)
			elif f % 25 == 0:
				await h.tap_action(&"active_skill", 1)
			await h.step_frames(1)

		_stop_movement(h)

		# Verify invariants: zero NaNs, bounded counts, non-zero combat activity
		h.assert_false(is_nan(arena.player.position.x) or is_nan(arena.player.position.y), "Player position must not be NaN")
		h.assert_false(is_nan(arena.player.hp) or is_nan(arena.city_db), "Player HP and city_db must not be NaN")
		for e in arena._enemies:
			if is_instance_valid(e):
				if is_nan(e.position.x) or is_nan(e.position.y) or is_nan(e.hp):
					h.fail("Enemy has NaN position or HP")
					break
		h.assert_le(arena._enemies.size(), BalanceConfig.CAP_MAX_ENEMIES + 25, "Enemy count must stay bounded")
		h.assert_le(arena._pickups.size(), BalanceConfig.MAX_GROUND_PICKUPS + 10, "Pickup count must stay bounded")
		h.assert_gt(GameState.total_kills, 0, "High-load combat must record kills")
		h.assert_gt(float(GameState.damage_stats.get("total", 0.0)), 0.0, "High-load combat must record damage")

	await _finish_with_cleanup(h, base_orphans, "scenario_5_high_load")
