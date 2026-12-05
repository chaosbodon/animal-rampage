extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 2


func get_module_name() -> String:
	return "tier2_boundaries"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	# F1 Boundaries (5 tests)
	runner.add_test(2, "F1", "b_f1_hp_zero_exact_lethal_damage_and_defeat_unpaused", _wrap("b_f1_hp_zero_exact_lethal_damage_and_defeat_unpaused"))
	runner.add_test(2, "F1", "b_f1_victory_celebrate_pause_lock_b08", _wrap("b_f1_victory_celebrate_pause_lock_b08"))
	runner.add_test(2, "F1", "b_f1_pre_boss_van_distance_push_and_far_clamp", _wrap("b_f1_pre_boss_van_distance_push_and_far_clamp"))
	runner.add_test(2, "F1", "b_f1_unspent_coins_boundary_conversion", _wrap("b_f1_unspent_coins_boundary_conversion"))
	runner.add_test(2, "F1", "b_f1_retry_and_exit_during_active_modals_no_leak", _wrap("b_f1_retry_and_exit_during_active_modals_no_leak"))

	# F2 Boundaries (5 tests)
	runner.add_test(2, "F2", "b_f2_shiba_3rd_hit_high_aspd_leap_cd_sync_b05", _wrap("b_f2_shiba_3rd_hit_high_aspd_leap_cd_sync_b05"))
	runner.add_test(2, "F2", "b_f2_invuln_timer_blocks_damage_and_expires", _wrap("b_f2_invuln_timer_blocks_damage_and_expires"))
	runner.add_test(2, "F2", "b_f2_evo_pool_exhaustion_and_tower4_fallback", _wrap("b_f2_evo_pool_exhaustion_and_tower4_fallback"))
	runner.add_test(2, "F2", "b_f2_hamster_cheek_puff_cap_at_4", _wrap("b_f2_hamster_cheek_puff_cap_at_4"))
	runner.add_test(2, "F2", "b_f2_shiba_anger_stacks_cap_at_5_and_decay", _wrap("b_f2_shiba_anger_stacks_cap_at_5_and_decay"))

	# F3 Boundaries (5 tests)
	runner.add_test(2, "F3", "b_f3_skill_reentry_guard_all_stances", _wrap("b_f3_skill_reentry_guard_all_stances"))
	runner.add_test(2, "F3", "b_f3_skill_and_ult_input_buffer_015s_edge", _wrap("b_f3_skill_and_ult_input_buffer_015s_edge"))
	runner.add_test(2, "F3", "b_f3_rstick_deadzone_025_and_multi_joypad_device1", _wrap("b_f3_rstick_deadzone_025_and_multi_joypad_device1"))
	runner.add_test(2, "F3", "b_f3_ult_rage_lockout_during_raging_visual", _wrap("b_f3_ult_rage_lockout_during_raging_visual"))
	runner.add_test(2, "F3", "b_f3_afk_warning_threshold_28s_edge", _wrap("b_f3_afk_warning_threshold_28s_edge"))

	# F4 Boundaries (5 tests)
	runner.add_test(2, "F4", "b_f4_buddy_level_cap_at_5_and_draft_exclusion", _wrap("b_f4_buddy_level_cap_at_5_and_draft_exclusion"))
	runner.add_test(2, "F4", "b_f4_replace_buddy_inheritance_floor_lv1_and_invalid_inputs", _wrap("b_f4_replace_buddy_inheritance_floor_lv1_and_invalid_inputs"))
	runner.add_test(2, "F4", "b_f4_banish_buddy_excludes_from_draft_until_maxed", _wrap("b_f4_banish_buddy_excludes_from_draft_until_maxed"))
	runner.add_test(2, "F4", "b_f4_full_parade_inactive_with_2_buddies", _wrap("b_f4_full_parade_inactive_with_2_buddies"))
	runner.add_test(2, "F4", "b_f4_all_buddies_maxed_and_banished_endless_supply_box_fallback", _wrap("b_f4_all_buddies_maxed_and_banished_endless_supply_box_fallback"))

	# F5 Boundaries (5 tests)
	runner.add_test(2, "F5", "b_f5_soft_caps_and_hard_caps_all_five_stats", _wrap("b_f5_soft_caps_and_hard_caps_all_five_stats"))
	runner.add_test(2, "F5", "b_f5_crit_overflow_1_to_2_conversion", _wrap("b_f5_crit_overflow_1_to_2_conversion"))
	runner.add_test(2, "F5", "b_f5_negative_db_resist_and_clamp_bounds", _wrap("b_f5_negative_db_resist_and_clamp_bounds"))
	runner.add_test(2, "F5", "b_f5_banish_exhaustion_and_invalid_banish_targets", _wrap("b_f5_banish_exhaustion_and_invalid_banish_targets"))
	runner.add_test(2, "F5", "b_f5_curse_blood_dash_non_lethal_hp_floor", _wrap("b_f5_curse_blood_dash_non_lethal_hp_floor"))

	# F6 Boundaries (5 tests)
	runner.add_test(2, "F6", "b_f6_b10_confused_stun_telegraph_reset_and_freed_guarded_tower", _wrap("b_f6_b10_confused_stun_telegraph_reset_and_freed_guarded_tower"))
	runner.add_test(2, "F6", "b_f6_b11_mid_boss_kiting_leash_1800px", _wrap("b_f6_b11_mid_boss_kiting_leash_1800px"))
	runner.add_test(2, "F6", "b_f6_b12_cull_rect_telegraph_padding", _wrap("b_f6_b12_cull_rect_telegraph_padding"))
	runner.add_test(2, "F6", "b_f6_b06_simultaneous_props_destruction_safety", _wrap("b_f6_b06_simultaneous_props_destruction_safety"))
	runner.add_test(2, "F6", "b_f6_biome_150px_hysteresis_boundaries", _wrap("b_f6_biome_150px_hysteresis_boundaries"))

	# F7 Boundaries (5 tests)
	runner.add_test(2, "F7", "b_f7_max_ground_pickups_55_bubble_merge", _wrap("b_f7_max_ground_pickups_55_bubble_merge"))
	runner.add_test(2, "F7", "b_f7_shop_lock_dedup_when_pools_maxed_b09", _wrap("b_f7_shop_lock_dedup_when_pools_maxed_b09"))
	runner.add_test(2, "F7", "b_f7_shop_zero_coins_and_reroll_cost_scaling", _wrap("b_f7_shop_zero_coins_and_reroll_cost_scaling"))
	runner.add_test(2, "F7", "b_f7_city_db_clamping_30_to_120_and_silence_14s_cooldown", _wrap("b_f7_city_db_clamping_30_to_120_and_silence_14s_cooldown"))
	runner.add_test(2, "F7", "b_f7_xp_exact_threshold_and_multi_level_overflow", _wrap("b_f7_xp_exact_threshold_and_multi_level_overflow"))

	# F8 Boundaries (5 tests)
	runner.add_test(2, "F8", "b_f8_corrupt_empty_array_save_and_missing_bak", _wrap("b_f8_corrupt_empty_array_save_and_missing_bak"))
	runner.add_test(2, "F8", "b_f8_b15_readonly_stats_and_save_debounce", _wrap("b_f8_b15_readonly_stats_and_save_debounce"))
	runner.add_test(2, "F8", "b_f8_ascension_0_to_5_cap_and_hard_asc5_bounds", _wrap("b_f8_ascension_0_to_5_cap_and_hard_asc5_bounds"))
	runner.add_test(2, "F8", "b_f8_bond_xp_reopen_petting_cap_and_run_reset", _wrap("b_f8_bond_xp_reopen_petting_cap_and_run_reset"))
	runner.add_test(2, "F8", "b_f8_run_history_cap_at_10_newest_first", _wrap("b_f8_run_history_cap_at_10_newest_first"))

	# F9 Boundaries (5 tests)
	runner.add_test(2, "F9", "b_f9_open_guard_sub250ms_vs_ready_draft_and_shop", _wrap("b_f9_open_guard_sub250ms_vs_ready_draft_and_shop"))
	runner.add_test(2, "F9", "b_f9_duplicate_keybind_and_reserved_key_rejection", _wrap("b_f9_duplicate_keybind_and_reserved_key_rejection"))
	runner.add_test(2, "F9", "b_f9_ime_keycode_zero_across_screens_and_modals", _wrap("b_f9_ime_keycode_zero_across_screens_and_modals"))
	runner.add_test(2, "F9", "b_f9_supply_van_mid_dodge_guard", _wrap("b_f9_supply_van_mid_dodge_guard"))
	runner.add_test(2, "F9", "b_f9_narrow_viewport_hud_no_clip_boundary", _wrap("b_f9_narrow_viewport_hud_no_clip_boundary"))

	# F10 Boundaries (5 tests)
	runner.add_test(2, "F10", "b_f10_zero_hp_and_simultaneous_modal_transition_safety", _wrap("b_f10_zero_hp_and_simultaneous_modal_transition_safety"))
	runner.add_test(2, "F10", "b_f10_extreme_entity_count_clamp_and_zero_nans", _wrap("b_f10_extreme_entity_count_clamp_and_zero_nans"))
	runner.add_test(2, "F10", "b_f10_headless_audio_and_missing_save_dir_resilience", _wrap("b_f10_headless_audio_and_missing_save_dir_resilience"))
	runner.add_test(2, "F10", "b_f10_queue_free_pending_entities_during_cleanup", _wrap("b_f10_queue_free_pending_entities_during_cleanup"))
	runner.add_test(2, "F10", "b_f10_double_finish_run_idempotency", _wrap("b_f10_double_finish_run_idempotency"))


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


# ==============================================================================
# F1 Boundaries
# ==============================================================================

func b_f1_hp_zero_exact_lethal_damage_and_defeat_unpaused(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var main: Node = ctx["main"]
	var arena: BattleArena = ctx["arena"]
	arena.player.invuln_timer = 0.0
	arena.player.shield = 0.0
	var armor := float(GameState.get_stats()["armor"]) * 0.75
	arena.player.hp = 10.0
	# Non-lethal 9.0 + armor -> leaves 1.0 HP
	var died_near := arena.player.take_damage(9.0 + armor, Vector2.LEFT, arena)
	h.assert_false(died_near, "9 dmg on 10 HP must not kill")
	h.assert_gt(arena.player.hp, 0.0, "HP remains > 0")
	# Exact lethal
	arena.player.invuln_timer = 0.0
	var died_exact := arena.player.take_damage(arena.player.hp + armor, Vector2.LEFT, arena)
	h.assert_true(died_exact, "Exact lethal damage returns true")
	h.assert_eq(arena.player.hp, 0.0, "HP clamps to 0.0")
	arena._on_player_died()
	var paused_after_death := arena._paused if is_instance_valid(arena) else true
	await h.step_frames(3)
	h.assert_false(paused_after_death, "Defeat leaves _paused == false")
	h.assert_false(main.get_tree().paused, "Defeat leaves SceneTree unpaused")
	h.assert_eq(h.find_nodes_by_class(main, "ResultScreen").size(), 1, "ResultScreen mounts on HP=0")
	await h.cleanup_mounted()


func b_f1_victory_celebrate_pause_lock_b08(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena._victory_celebrate_timer = 0.75
	await h.tap_action(&"pause_game", 1)
	await h.tap_key(KEY_ESCAPE, 1)
	h.send_joy_button(JOY_BUTTON_START, true, 0)
	await h.step_frames(1)
	h.send_joy_button(JOY_BUTTON_START, false, 0)
	await h.step_frames(2)
	h.assert_false(arena._paused, "B08: Pause blocked during _victory_celebrate_timer > 0")
	h.assert_false(arena._pause_modal.visible, "B08: PauseModal must stay hidden during victory celebration")
	await h.cleanup_mounted()


func b_f1_pre_boss_van_distance_push_and_far_clamp(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.towers_smashed = 5
	# Destroy Tower 6 so initial van_pos (pr.position + (120, -35)) lands < 95px from player -> pushed >= 160px!
	var t6 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(-80, 35), 1.0)
	t6.shield_active = false
	arena._on_noise_tower_destroyed(t6)
	t6.destroyed = true
	# Clear chest/magnet drops and pending drafts from t6 so DraftModal does not open and pause _process
	GameState.pending_drafts = 0
	GameState.pending_chest_drafts = 0
	GameState.pending_evo_drafts = 0
	for pk in arena._pickups:
		if is_instance_valid(pk):
			pk.queue_free()
	arena._pickups.clear()
	await h.step_seconds(0.15)
	h.assert_true(arena._pre_final_boss_pending, "Tower 6 enters pre-boss pending")
	h.assert_ge(arena._pre_final_boss_van.position.distance_to(arena.player.position), 160.0, "Pre-boss van pushed away if < 95px from player")

	# Move player > 950px away from van -> timer clamps <= 1.5s and Final Boss deploys
	arena.player.position = arena._pre_final_boss_van.position + Vector2(1100.0, 0.0)
	await h.step_seconds(0.15)
	h.assert_le(arena._pre_final_boss_timer, 1.5, "Moving > 950px from Pre-Boss Van clamps timer <= 1.5s")
	await h.step_seconds(2.1)
	h.assert_true(arena._boss_spawned, "Final Boss deploys once clamped timer expires")
	await h.cleanup_mounted()


func b_f1_unspent_coins_boundary_conversion(h: E2EHarnessClass) -> void:
	var expected := {0: 0, 4: 0, 5: 1, 25: 5}
	for coins in expected.keys():
		var res := SaveManager.record_run_result({
			"is_victory": true, "animal_id": "shiba", "game_mode": "normal", "quiet_coins": int(coins),
		})
		h.assert_eq(int(res.get("coin_sunflower_bonus", -1)), int(expected[coins]), "quiet_coins=%d -> coin_sunflower_bonus=%d" % [int(coins), int(expected[coins])])
	await h.cleanup_mounted()


func b_f1_retry_and_exit_during_active_modals_no_leak(h: E2EHarnessClass) -> void:
	var baseline := h.get_orphan_count()
	var ctx := await _launch_arena(h, "cat", "normal")
	var main: Node = ctx["main"]
	var arena: BattleArena = ctx["arena"]
	GameState.towers_smashed = 3
	GameState.level = 5
	arena._toggle_pause()
	await h.step_frames(2)
	h.assert_true(await h.click_button_by_text(arena._pause_modal, "重新开局"), "Click Retry from PauseModal")
	await h.step_frames(3)
	h.assert_eq(GameState.towers_smashed, 0, "Retry from Pause resets towers_smashed")
	h.assert_eq(GameState.level, 1, "Retry from Pause resets level")
	h.assert_false(GameState.victory, "Retry from Pause resets victory")
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline, "Retry from PauseModal leaves 0 orphan leaks")


# ==============================================================================
# F2 Boundaries
# ==============================================================================

func b_f2_shiba_3rd_hit_high_aspd_leap_cd_sync_b05(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.apply_upgrade_mods({"attack_speed": 0.6}, "bd_rush_tempo")
	arena.player.boba_buff_timer = 5.0
	var dummy := arena._spawn_enemy("drill", arena.player.position + Vector2(100, 0), 50.0, false)
	dummy.hp = 50000.0
	dummy.move_speed = 0.0

	# Advance to just before 3rd hit
	arena.player.primary_combo_step = 2
	arena.player.primary_cd = 0.01
	await h.step_frames(2)
	h.assert_eq(arena.player.primary_combo_step, 3, "Shiba reaches 3rd-hit finisher")
	h.assert_true(arena.player._pending_shiba_slam, "B05: _pending_shiba_slam set during leap")
	h.assert_gt(arena.player.primary_cd, 0.0, "B05: primary_cd stays gated while airborne")

	# Wait until landing
	await h.step_seconds(0.5)
	h.assert_false(arena.player._pending_shiba_slam, "B05: _pending_shiba_slam executes and clears upon landing")
	h.assert_eq(arena.player._action_hop_y, 0.0, "B05: Shiba returns cleanly to ground")
	await h.cleanup_mounted()


func b_f2_invuln_timer_blocks_damage_and_expires(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.invuln_timer = 0.20
	arena.player.shield = 0.0
	var hp0 := arena.player.hp
	h.assert_false(arena.player.take_damage(50.0, Vector2.LEFT, arena), "invuln_timer > 0 blocks damage")
	h.assert_eq(arena.player.hp, hp0, "HP unchanged during invuln")
	await h.step_seconds(0.25)
	h.assert_false(arena.player.is_invulnerable(), "invuln_timer expires after 0.25s")
	arena.player.take_damage(20.0, Vector2.LEFT, arena)
	h.assert_lt(arena.player.hp, hp0, "Damage applies normally after invuln expires")
	await h.cleanup_mounted()


func b_f2_evo_pool_exhaustion_and_tower4_fallback(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	for ev in DataCatalog.HERO_EVOLUTIONS["shiba"]:
		GameState.unlock_evolution(String(ev["id"]))
	h.assert_eq(GameState.get_unowned_evolutions().size(), 0, "All 3 Shiba evolutions owned")
	h.assert_eq(GameState.roll_evolution_choices().size(), 0, "roll_evolution_choices returns [] when exhausted")

	var total_xp_to_4 := BalanceConfig.get_xp_for_level(1) + BalanceConfig.get_xp_for_level(2) + BalanceConfig.get_xp_for_level(3)
	GameState.add_xp(total_xp_to_4 + 1.0)
	h.assert_eq(GameState.pending_evo_drafts, 0, "Lv.4 with 0 unowned evos does not queue empty evo draft")
	h.assert_ge(GameState.pending_drafts, 1, "Lv.4 falls back to normal pending_drafts cleanly")
	await h.cleanup_mounted()


func b_f2_hamster_cheek_puff_cap_at_4(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "hamster", "normal")
	var arena: BattleArena = ctx["arena"]
	for _i in range(105):
		arena.player.on_bubble_collected(arena)
	h.assert_eq(arena.player.hamster_cheek_puff, 4, "hamster_cheek_puff caps at 4")
	await h.cleanup_mounted()


func b_f2_shiba_anger_stacks_cap_at_5_and_decay(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	for _i in range(8):
		arena.player.on_prop_broken(arena)
	h.assert_eq(arena.player.shiba_anger_stacks, 5, "shiba_anger_stacks caps at 5")
	arena.player.shiba_anger_decay = 0.05
	await h.step_seconds(0.15)
	h.assert_eq(arena.player.shiba_anger_stacks, 4, "shiba_anger_stacks decrements on decay expiry")
	await h.cleanup_mounted()


# ==============================================================================
# F3 Boundaries
# ==============================================================================

func b_f3_skill_reentry_guard_all_stances(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.skill_cooldown = 0.0
	arena.player.shiba_roll_timer = 0.25
	arena.player.trigger_active_skill(arena)
	h.assert_eq(arena.player.skill_cooldown, 0.0, "shiba_roll_timer > 0 blocks skill re-entry")
	arena.player.shiba_roll_timer = 0.0

	arena.player.cat_box_timer = 0.50
	arena.player.trigger_active_skill(arena)
	h.assert_eq(arena.player.skill_cooldown, 0.0, "cat_box_timer > 0 blocks skill re-entry")
	arena.player.cat_box_timer = 0.0

	arena.player.hamster_ball_timer = 0.50
	arena.player.trigger_active_skill(arena)
	h.assert_eq(arena.player.skill_cooldown, 0.0, "hamster_ball_timer > 0 blocks skill re-entry")
	arena.player.hamster_ball_timer = 0.0

	arena.player.spring_air_timer = 0.30
	arena.player.trigger_active_skill(arena)
	h.assert_eq(arena.player.skill_cooldown, 0.0, "spring_air_timer > 0 blocks skill re-entry")
	await h.cleanup_mounted()


func b_f3_skill_and_ult_input_buffer_015s_edge(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# 1. Outside 0.15s buffer (0.22s remaining): tap active_skill, step 0.24s -> MUST NOT trigger
	arena.player.skill_cooldown = 0.22
	await h.tap_action(&"active_skill", 1)
	await h.step_seconds(0.24)
	h.assert_le(arena.player.shiba_roll_timer, 0.0, "Pressing active_skill at 0.22s (>0.15s) must NOT buffer-fire")

	# 2. Inside 0.15s buffer (0.08s remaining): tap active_skill, step 0.12s -> MUST auto-trigger!
	arena.player.skill_cooldown = 0.08
	await h.tap_action(&"active_skill", 1)
	await h.step_seconds(0.14)
	h.assert_gt(arena.player.shiba_roll_timer, 0.0, "Pressing active_skill at 0.08s (<=0.15s) must buffer and auto-trigger on ready frame")
	arena.player.shiba_roll_timer = 0.0

	# 3. Ultimate 0.15s buffer edge: 0.22s vs 0.08s
	arena.player.rage = 100.0
	arena.player.ult_hard_cooldown = 0.22
	await h.tap_action(&"ultimate_skill", 1)
	await h.step_seconds(0.24)
	h.assert_eq(GameState.ults_used, 0, "Pressing ultimate_skill at 0.22s (>0.15s) must NOT buffer-fire")

	arena.player.ult_hard_cooldown = 0.08
	await h.tap_action(&"ultimate_skill", 1)
	await h.step_seconds(0.14)
	h.assert_eq(GameState.ults_used, 1, "Pressing ultimate_skill at 0.08s (<=0.15s) must buffer and auto-trigger on ready frame")
	await h.cleanup_mounted()


func b_f3_rstick_deadzone_025_and_multi_joypad_device1(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "hamster", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.manual_aim = true
	arena.player.invuln_timer = 10.0
	var tgt := arena._spawn_enemy("drill", arena.player.position + Vector2(200, 0), 5.0, false)
	tgt.hp = 5000.0
	tgt.move_speed = 0.0

	# 1. R-stick below 0.25 deadzone (0.24) on device 0 -> 0 shots
	h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.24, 0)
	await h.step_seconds(0.6)
	h.assert_eq(arena.player.primary_combo_step, 0, "R-stick 0.24 (<0.25 deadzone) must NOT fire in Manual Aim")

	# 2. R-stick above 0.25 deadzone (0.26) on device 0 -> fires
	h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.26, 0)
	await h.step_seconds(0.5)
	h.assert_gt(arena.player.primary_combo_step, 0, "R-stick 0.26 (>0.25) on device 0 fires primary")
	h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.0, 0)

	# 3. Multi-joypad device 1 R-stick UP (-0.80) -> must fire dominant upward toward device 1 stick even with tgt & mouse to the right!
	for pr in arena._projectiles:
		if is_instance_valid(pr):
			pr.dead = true
	h.send_mouse_move(Vector2(900.0, 360.0))
	await h.step_frames(2)
	var steps_before := arena.player.primary_combo_step
	var saw_upward_dev1 := false
	h.send_joy_axis(JOY_AXIS_RIGHT_Y, -0.80, 1)
	for _f in range(6):
		await h.step_seconds(0.1)
		for pr in arena._projectiles:
			if is_instance_valid(pr) and not pr.is_enemy and pr.velocity.length_squared() > 1.0:
				var vn := pr.velocity.normalized()
				if vn.y < -0.85 and absf(vn.x) < 0.35:
					saw_upward_dev1 = true
	h.send_joy_axis(JOY_AXIS_RIGHT_Y, 0.0, 1)
	h.assert_gt(arena.player.primary_combo_step, steps_before, "R-stick on joypad device 1 (>0.25) must fire primary in Manual Aim")
	h.assert_true(saw_upward_dev1, "R-stick UP on joypad device 1 must aim projectiles dominantly upward (vn.y < -0.85, |vn.x| < 0.35)")
	await h.cleanup_mounted()


func b_f3_ult_rage_lockout_during_raging_visual(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "hamster", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.rage = 0.0
	arena.player.ult_hard_cooldown = 0.0
	arena.player.hamster_gatling_timer = 2.0
	h.assert_true(arena.player.is_raging_visual(), "Gatling active = is_raging_visual()")
	arena.player.add_rage(60.0, 1.0, "kill")
	h.assert_eq(arena.player.rage, 0.0, "add_rage blocked while is_raging_visual() is true")
	await h.cleanup_mounted()


func b_f3_afk_warning_threshold_28s_edge(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "capybara", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.elapsed_time = 6.0
	arena.player.stationary_time = 0.0

	# Just below 2.8s (2.5s) -> 0 hazards
	await h.step_seconds(2.5)
	h.assert_eq(arena._afk_hazards.size(), 0, "Below 2.8s idle spawns 0 AFK hazards")

	# Cross 2.8s -> hazard spawns
	await h.step_seconds(0.45)
	h.assert_ge(arena._afk_hazards.size(), 1, "Crossing 2.8s idle spawns AFK hazard")

	# Standing in onsen pauses AFK timer
	arena._afk_hazards.clear()
	arena.spawn_onsen(arena.player.position)
	await h.step_seconds(0.5)
	h.assert_eq(arena.player.stationary_time, 0.0, "Standing inside onsen resets stationary_time to 0")
	await h.cleanup_mounted()


# ==============================================================================
# F4 Boundaries
# ==============================================================================

func b_f4_buddy_level_cap_at_5_and_draft_exclusion(h: E2EHarnessClass) -> void:
	GameState.buddies = {"fox": 4}
	h.assert_eq(GameState.add_buddy_level("fox"), 5, "add_buddy_level reaches 5")
	h.assert_eq(GameState.add_buddy_level("fox"), 5, "add_buddy_level caps at MAX_BUDDY_LEVEL (5)")
	for _i in range(10):
		for ch in GameState.roll_draft_choices(true):
			if String(ch.get("kind", "")) == "buddy":
				h.assert_ne(String(ch.get("id", "")), "fox", "Max Lv.5 buddy excluded from draft upgrades")
	await h.cleanup_mounted()


func b_f4_replace_buddy_inheritance_floor_lv1_and_invalid_inputs(h: E2EHarnessClass) -> void:
	GameState.buddies = {"hedgehog": 1, "frog": 5, "bunny": 3}
	h.assert_eq(GameState.replace_buddy("hedgehog", "duck"), 1, "Replacing Lv.1 buddy inherits minimum Lv.1 (not 0)")
	h.assert_eq(GameState.replace_buddy("frog", "panda"), 4, "Replacing Lv.5 buddy inherits Lv.4")
	h.assert_eq(GameState.replace_buddy("nonexistent", "fox"), 0, "Invalid old_bid returns 0")
	h.assert_eq(GameState.replace_buddy("panda", "invalid_id"), 0, "Invalid new_bid returns 0")
	h.assert_eq(GameState.replace_buddy("panda", "bunny"), 0, "Replacing with already-owned buddy returns 0")
	await h.cleanup_mounted()


func b_f4_banish_buddy_excludes_from_draft_until_maxed(h: E2EHarnessClass) -> void:
	GameState.buddies = {"hedgehog": 1}
	h.assert_true(GameState.banish_choice("fox"), "Banishing unowned buddy succeeds")
	for _i in range(12):
		for ch in GameState.roll_draft_choices(true):
			h.assert_ne(String(ch.get("id", "")), "fox", "Banished buddy never appears in draft")
	await h.cleanup_mounted()


func b_f4_full_parade_inactive_with_2_buddies(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.buddies = {"duck": 2, "panda": 2}
	GameState.invalidate_cache()
	arena._sync_buddies_from_state()
	h.assert_false(GameState.has_synergy("full_parade"), "2 buddies must NOT activate full_parade")
	arena.city_db = 75.0
	arena.trigger_full_parade_charge(arena.player.position, Vector2.RIGHT)
	h.assert_eq(arena.city_db, 75.0, "trigger_full_parade_charge is a no-op with < 3 buddies")
	await h.cleanup_mounted()


func b_f4_all_buddies_maxed_and_banished_endless_supply_box_fallback(h: E2EHarnessClass) -> void:
	# Valid 3-buddy squad (MAX_SQUAD_BUDDIES = 3) all maxed Lv.5 + remaining 3 buddies banished via GameState.banish_choice()
	GameState.buddies = {"hedgehog": 5, "frog": 5, "bunny": 5}
	GameState.draft_banishes = 3
	for ban_bid in ["duck", "panda", "fox"]:
		h.assert_true(GameState.banish_choice(ban_bid), "Banishing %s succeeds via banish_choice()" % ban_bid)
		h.assert_true(GameState.is_banished(ban_bid), "%s recorded in banished_ids" % ban_bid)
	h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Squad obeys MAX_SQUAD_BUDDIES = 3")
	for up in DataCatalog.HERO_UPGRADES:
		if String(up.get("archetype", "")) != "curse":
			var uid := String(up["id"])
			for _r in range(BalanceConfig.MAX_UPGRADE_RANK):
				GameState.apply_upgrade_mods({}, uid)
	var chs := GameState.roll_draft_choices(false)
	h.assert_eq(chs.size(), 3, "Exhausted draft returns 3 supply_box fallback choices")
	for c in chs:
		h.assert_true(String(c.get("id", "")).begins_with("supply_box_"), "Fallback card ID starts with supply_box_")
	await h.cleanup_mounted()


# ==============================================================================
# F5 Boundaries
# ==============================================================================

func b_f5_soft_caps_and_hard_caps_all_five_stats(h: E2EHarnessClass) -> void:
	GameState.endless_loops = 0
	var st0 := GameState.get_stats()
	# 1. Exact values AT soft-cap thresholds (2.45, 2.15, 215.0, 1.75, 1.80)
	GameState.apply_upgrade_mods({
		"damage": BalanceConfig.MAX_DAMAGE_MULT - float(st0["damage"]),
		"attack_speed": BalanceConfig.MAX_ATTACK_SPEED - float(st0["attack_speed"]),
		"pickup_range": BalanceConfig.MAX_PICKUP_RANGE - float(st0["pickup_range"]),
		"area_mult": BalanceConfig.MAX_AREA_MULT - float(st0["area_mult"]),
		"buddy_haste": BalanceConfig.MAX_BUDDY_HASTE - float(st0["buddy_haste"]),
	}, "")
	var st_soft := GameState.get_stats()
	h.assert_near(float(st_soft["damage"]), 2.45, 0.001, "Damage exact at soft cap 2.45")
	h.assert_near(float(st_soft["attack_speed"]), 2.15, 0.001, "Attack speed exact at soft cap 2.15")
	h.assert_near(float(st_soft["pickup_range"]), 215.0, 0.01, "Pickup range exact at soft cap 215.0")
	h.assert_near(float(st_soft["area_mult"]), 1.75, 0.001, "Area mult exact at soft cap 1.75")
	h.assert_near(float(st_soft["buddy_haste"]), 1.80, 0.001, "Buddy haste exact at soft cap 1.80")

	# 2. Exact overflow slopes JUST ABOVE soft caps (0.40 for damage, 0.35 for others)
	GameState.apply_upgrade_mods({
		"damage": 0.50,
		"attack_speed": 0.40,
		"pickup_range": 20.0,
		"area_mult": 0.40,
		"buddy_haste": 0.40,
	}, "")
	var st_slope := GameState.get_stats()
	h.assert_near(float(st_slope["damage"]), 2.45 + 0.50 * 0.40, 0.002, "Damage overflow scales at exact 0.40 slope (2.65)")
	h.assert_near(float(st_slope["attack_speed"]), 2.15 + 0.40 * 0.35, 0.002, "Attack speed overflow scales at exact 0.35 slope (2.29)")
	h.assert_near(float(st_slope["pickup_range"]), 215.0 + 20.0 * 0.35, 0.02, "Pickup range overflow scales at exact 0.35 slope (222.0)")
	h.assert_near(float(st_slope["area_mult"]), 1.75 + 0.40 * 0.35, 0.002, "Area mult overflow scales at exact 0.35 slope (1.89)")
	h.assert_near(float(st_slope["buddy_haste"]), 1.80 + 0.40 * 0.35, 0.002, "Buddy haste overflow scales at exact 0.35 slope (1.94)")

	# 3. Hard caps when pushed far above caps
	GameState.apply_upgrade_mods({
		"damage": 10.0,
		"attack_speed": 10.0,
		"pickup_range": 1000.0,
		"area_mult": 10.0,
		"buddy_haste": 10.0,
		"skill_cd_mult": -5.0,
	}, "")
	var st := GameState.get_stats()
	h.assert_near(float(st["damage"]), BalanceConfig.HARD_MAX_DAMAGE_MULT, 0.001, "Damage hard capped at 4.50 (loops=0)")
	h.assert_near(float(st["attack_speed"]), BalanceConfig.HARD_MAX_ATTACK_SPEED, 0.001, "Attack speed hard capped at 3.10")
	h.assert_near(float(st["pickup_range"]), BalanceConfig.HARD_MAX_PICKUP_RANGE, 0.01, "Pickup range hard capped at 310")
	h.assert_near(float(st["area_mult"]), BalanceConfig.HARD_MAX_AREA_MULT, 0.001, "Area mult hard capped at 2.25")
	h.assert_near(float(st["buddy_haste"]), BalanceConfig.HARD_MAX_BUDDY_HASTE, 0.001, "Buddy haste hard capped at 2.45")
	h.assert_near(float(st["skill_cd_mult"]), 0.44, 0.001, "skill_cd_mult lower bound clamps at 0.44")

	# 4. Endless loop headroom increases damage hard cap
	GameState.endless_loops = 2
	GameState.invalidate_cache()
	var st_end := GameState.get_stats()
	h.assert_gt(float(st_end["damage"]), BalanceConfig.HARD_MAX_DAMAGE_MULT, "Endless loops raise damage hard cap headroom")

	# 5. Negative lower clamps on fresh state
	h.reset_clean_save()
	GameState.apply_upgrade_mods({
		"max_hp": -500.0,
		"move_speed": -500.0,
		"damage": -10.0,
		"attack_speed": -10.0,
		"pickup_range": -500.0,
		"area_mult": -10.0,
		"buddy_haste": -10.0,
		"armor": -50.0,
		"hp_regen": -50.0,
		"skill_cd_mult": 10.0,
		"boss_dmg_mult": -5.0,
	}, "")
	var st_low := GameState.get_stats()
	h.assert_near(float(st_low["max_hp"]), 60.0, 0.01, "max_hp lower clamp at 60.0")
	h.assert_near(float(st_low["move_speed"]), 200.0, 0.01, "move_speed lower clamp at 200.0")
	h.assert_near(float(st_low["damage"]), 0.6, 0.001, "damage lower clamp at 0.6")
	h.assert_near(float(st_low["attack_speed"]), 0.6, 0.001, "attack_speed lower clamp at 0.6")
	h.assert_near(float(st_low["pickup_range"]), 80.0, 0.01, "pickup_range lower clamp at 80.0")
	h.assert_near(float(st_low["area_mult"]), 0.85, 0.001, "area_mult lower clamp at 0.85")
	h.assert_near(float(st_low["buddy_haste"]), 0.8, 0.001, "buddy_haste lower clamp at 0.8")
	h.assert_near(float(st_low["armor"]), 0.0, 0.001, "armor lower clamp at 0.0")
	h.assert_near(float(st_low["hp_regen"]), 0.0, 0.001, "hp_regen lower clamp at 0.0")
	h.assert_near(float(st_low["skill_cd_mult"]), 1.3, 0.001, "skill_cd_mult upper clamp at 1.3")
	h.assert_near(float(st_low["boss_dmg_mult"]), 1.0, 0.001, "boss_dmg_mult lower clamp at 1.0")
	await h.cleanup_mounted()


func b_f5_crit_overflow_1_to_2_conversion(h: E2EHarnessClass) -> void:
	var cur_crit := float(GameState.get_stats()["crit_chance"])
	var add_c := 0.82 - cur_crit
	GameState.apply_upgrade_mods({"crit_chance": add_c}, "")
	var st := GameState.get_stats()
	h.assert_near(float(st["crit_chance"]), BalanceConfig.MAX_CRIT_CHANCE, 0.001, "Crit chance caps at MAX_CRIT_CHANCE (0.62)")
	h.assert_near(float(st["crit_dmg_bonus"]), (0.82 - 0.62) * 2.0, 0.002, "Excess crit converts 1:2 into crit_dmg_bonus (0.40)")
	await h.cleanup_mounted()


func b_f5_negative_db_resist_and_clamp_bounds(h: E2EHarnessClass) -> void:
	GameState.apply_upgrade_mods({"db_resist": -0.25}, "curse_loud_pride")
	h.assert_near(float(GameState.get_stats()["db_resist"]), -0.25, 0.001, "db_resist allows -0.25")
	GameState.apply_upgrade_mods({"db_resist": -1.0}, "")
	h.assert_near(float(GameState.get_stats()["db_resist"]), -0.50, 0.001, "db_resist clamps at -0.50 floor")
	GameState.apply_upgrade_mods({"db_resist": 2.5}, "")
	h.assert_near(float(GameState.get_stats()["db_resist"]), 0.50, 0.001, "db_resist clamps at +0.50 ceiling")
	await h.cleanup_mounted()


func b_f5_banish_exhaustion_and_invalid_banish_targets(h: E2EHarnessClass) -> void:
	h.assert_false(GameState.banish_choice(""), "Empty ID cannot be banished")
	h.assert_false(GameState.banish_choice("supply_box_0"), "supply_box_* cannot be banished")
	h.assert_eq(GameState.draft_banishes, BalanceConfig.BASE_DRAFT_BANISHES, "Invalid banish consumes 0 charges")

	h.assert_true(GameState.banish_choice("bd_volt_claw"), "Banish #1 succeeds")
	h.assert_false(GameState.banish_choice("bd_volt_claw"), "Duplicate banish rejected")
	h.assert_true(GameState.banish_choice("bd_volt_chain"), "Banish #2 succeeds")
	h.assert_eq(GameState.draft_banishes, 0, "draft_banishes exhausted at 0")
	h.assert_false(GameState.banish_choice("bd_zen_calm"), "Cannot banish when draft_banishes == 0")
	await h.cleanup_mounted()


func b_f5_curse_blood_dash_non_lethal_hp_floor(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.apply_upgrade_mods({"damage": 0.18, "skill_cd_mult": -0.30}, "curse_blood_dash")

	# At 7.5 HP (> 7.0) -> deducts 6.0 leaving 1.5 HP (non-lethal)
	arena.player.hp = 7.5
	arena.player.trigger_active_skill(arena)
	h.assert_near(arena.player.hp, 1.5, 0.05, "curse_blood_dash at 7.5 HP deducts 6 -> 1.5 HP")

	# At 6.5 HP (<= 7.0) -> no deduction, stays >= 1.0, never kills
	arena.player.shiba_roll_timer = 0.0
	arena.player.skill_cooldown = 0.0
	arena.player.hp = 6.5
	arena.player.trigger_active_skill(arena)
	h.assert_near(arena.player.hp, 6.5, 0.05, "curse_blood_dash at <= 7.0 HP skips HP cost cleanly")
	h.assert_false(arena._run_ended, "curse_blood_dash never kills player")
	await h.cleanup_mounted()


# ==============================================================================
# F6 Boundaries
# ==============================================================================

func b_f6_b10_confused_stun_telegraph_reset_and_freed_guarded_tower(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "cat", "normal")
	var arena: BattleArena = ctx["arena"]

	# Drill, Drone, Boss charging telegraphs must reset to 0 on stun or confused (cat box stealth)
	var dr := arena._spawn_enemy("drill", arena.player.position + Vector2(220, 0), 1.0)
	dr._drill_state = 1
	var dn := arena._spawn_enemy("drone", arena.player.position + Vector2(250, 0), 1.0)
	dn.laser_state = 1
	var bs := arena._spawn_enemy("boss_crane", arena.player.position + Vector2(300, 0), 1.0, false, "Crane")
	bs.boss_charge_state = 1
	bs.boss_charge_repeats = 2

	dr.stun_timer = 1.0
	dn.stun_timer = 1.0
	bs.stun_timer = 1.0
	await h.step_frames(2)
	h.assert_eq(dr._drill_state, 0, "B10: Stun resets drill telegraph state")
	h.assert_eq(dn.laser_state, 0, "B10: Stun resets drone laser telegraph state")
	h.assert_eq(bs.boss_charge_state, 0, "B10: Stun resets boss_charge_state")

	# Freed guarded_tower safety during tower relocation check
	var tower := arena._spawn_prop("noise_tower", arena.player.position + Vector2(3000, 0))
	var guard := arena._spawn_enemy("drill", tower.position + Vector2(80, 0), 1.0, true)
	guard.guarded_tower = tower
	tower.queue_free()
	await h.step_frames(2)
	arena._tower_check_timer = 0.0
	await h.step_frames(2)
	h.assert_true(is_instance_valid(guard), "B10: Freed guarded_tower safely ignored without crash")
	await h.cleanup_mounted()


func b_f6_b11_mid_boss_kiting_leash_1800px(h: E2EHarnessClass) -> void:
	for btype in ["boss_roller", "boss_crane"]:
		var ctx := await _launch_arena(h, "shiba", "normal")
		var arena: BattleArena = ctx["arena"]
		arena._spawn_mid_boss(arena.player.position, btype)
		var mb := arena._mid_boss_ref
		mb.position = arena.player.position + Vector2(2100.0, 0.0)
		mb.boss_charge_state = 2
		await h.step_frames(2)
		h.assert_le(mb.position.distance_to(arena.player.position), 860.0, "B11: %s beyond 1800px teleports within ~780px" % btype)
		h.assert_eq(mb.boss_charge_state, 0, "B11: Intercept resets boss_charge_state")
	await h.cleanup_mounted()


func _probe_ground_batch_quads(arena: BattleArena, cull: Rect2) -> Dictionary:
	var probe := ArenaBatchRenderer.new()
	var sentinel := Vector2(-999999.0, -999999.0)
	var verts: PackedVector2Array = probe._ground_batcher._verts
	for i in range(verts.size()):
		verts[i] = sentinel
	probe._ground_batcher._verts = verts
	probe.draw_ground_pass(arena._batch_ground, arena, cull)
	var post_verts: PackedVector2Array = probe._ground_batcher._verts
	var quads := 0
	var max_q := post_verts.size() / 4
	for q in range(max_q):
		if post_verts[q * 4] == sentinel:
			break
		quads += 1
	return {"quads": quads, "verts": post_verts}


func b_f6_b12_cull_rect_telegraph_padding(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	# Clear other entities & props so _ground_batcher vertex delta isolates the off-viewport drone telegraph
	for pr in arena._props:
		if is_instance_valid(pr):
			pr.destroyed = true
	await h.step_frames(1)

	var cull: Rect2 = arena._get_world_cull_rect()
	var dn := arena._spawn_enemy("drone", Vector2(cull.end.x + 120.0, cull.get_center().y), 1.0)
	dn.move_speed = 0.0
	dn.laser_dir = Vector2.LEFT
	dn.laser_state = 0
	h.assert_false(cull.has_point(dn.position), "Drone positioned outside tight cull_rect")
	h.assert_true(cull.grow(360.0).has_point(dn.position), "Drone positioned inside wide_cull (+360px)")

	# 1. Idle (laser_state=0) emits baseline quad count
	var idle_res := _probe_ground_batch_quads(arena, cull)
	var quads_idle: int = int(idle_res["quads"])

	# 2. Charging (laser_state=1) inside +360px wide_cull emits telegraph vertices in _ground_batcher
	dn.laser_state = 1
	dn.confused = false
	dn.stun_timer = 0.0
	var charge_res := _probe_ground_batch_quads(arena, cull)
	var quads_charging: int = int(charge_res["quads"])
	var charge_verts: PackedVector2Array = charge_res["verts"]
	h.assert_gt(quads_charging, quads_idle, "B12: ArenaBatchRenderer.draw_ground_pass() emits telegraph quads inside +360px wide_cull")
	var found_telegraph_vert := false
	for vi in range(quads_idle * 4, quads_charging * 4):
		if charge_verts[vi].x >= cull.end.x - 10.0 and charge_verts[vi].x <= dn.position.x + 10.0:
			found_telegraph_vert = true
			break
	h.assert_true(found_telegraph_vert, "B12: _ground_batcher._verts holds emitted drone telegraph vertices inside wide_cull")

	# 3. Confused drone emits 0 telegraph delta
	dn.confused = true
	var conf_res := _probe_ground_batch_quads(arena, cull)
	h.assert_eq(int(conf_res["quads"]), quads_idle, "B12/B10: Confused drone emits 0 telegraph quads")

	# 4. Beyond +360px wide_cull emits 0 telegraph delta
	dn.confused = false
	dn.position = Vector2(cull.end.x + 400.0, cull.get_center().y)
	var far_res := _probe_ground_batch_quads(arena, cull)
	h.assert_eq(int(far_res["quads"]), quads_idle, "B12: Drone beyond +360px wide_cull emits 0 telegraph quads")

	# 5. Stun resets laser_state cleanly (B10)
	dn.position = Vector2(cull.end.x + 120.0, cull.get_center().y)
	dn.stun_timer = 0.5
	await h.step_frames(2)
	h.assert_eq(dn.laser_state, 0, "B12/B10: Telegraph state resets to 0 when stunned")
	await h.cleanup_mounted()


func b_f6_b06_simultaneous_props_destruction_safety(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.towers_smashed = 1
	var t2 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(120, 0), 1.0)
	t2.shield_active = false
	t2.hp = 5.0
	var b1 := arena._spawn_prop("box", arena.player.position + Vector2(80, 30))
	var b2 := arena._spawn_prop("box", arena.player.position + Vector2(80, -30))
	var tx := arena._spawn_prop("taxi", arena.player.position + Vector2(100, 0))
	tx.taxi_exploded = true
	tx.destroyed = true

	arena.execute_shiba_primary(arena.player.position, Vector2.RIGHT, true, GameState.get_stats())
	await h.step_frames(3)
	h.assert_true(t2.destroyed and b1.destroyed and b2.destroyed, "B06: Simultaneous prop destruction resolves safely")
	await h.cleanup_mounted()


func b_f6_biome_150px_hysteresis_boundaries(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	h.assert_eq(arena._current_spatial_biome, 0, "Starts in Biome 0")

	# Enter Biome 1 at >= 1650
	arena.player.position = Vector2(1660.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 1, "Enters Biome 1 at 1660px (>= 1650)")

	# Oscillate inside 150px hysteresis band (1520..1660) -> stays Biome 1
	arena.player.position = Vector2(1520.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 1, "1520px stays Biome 1 due to 150px hysteresis")
	arena.player.position = Vector2(1490.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 0, "Dropping < 1500px returns to Biome 0")

	# Same at 3250px <-> 3110px vs < 3100px
	arena.player.position = Vector2(3260.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 2, "Enters Biome 2 at 3260px (>= 3250)")
	arena.player.position = Vector2(3110.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 2, "3110px stays Biome 2 due to 150px hysteresis")
	arena.player.position = Vector2(3090.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 1, "Dropping < 3100px returns to Biome 1")
	await h.cleanup_mounted()


# ==============================================================================
# F7 Boundaries
# ==============================================================================

func b_f7_max_ground_pickups_55_bubble_merge(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	for i in range(BalanceConfig.MAX_GROUND_PICKUPS):
		arena._spawn_pickup("bubble", Vector2(1000.0 + float(i) * 10.0, 1000.0), 0, 5.0, 0.0)
	h.assert_eq(arena._pickups.size(), 55, "55 bubbles spawned")

	# Spawning #56 merges into nearby bubble -> count stays 55, merged becomes big_bubble with summed XP
	arena._spawn_pickup("bubble", Vector2(1005.0, 1000.0), 0, 9.0, 0.0)
	h.assert_eq(arena._pickups.size(), 55, "56th bubble merges to maintain MAX_GROUND_PICKUPS = 55")
	var found_merged := false
	for pk in arena._pickups:
		if pk.kind == "big_bubble" and pk.xp_value >= 14.0:
			found_merged = true
			break
	h.assert_true(found_merged, "Merged bubble upgrades to big_bubble with combined xp_value >= 14")
	await h.cleanup_mounted()


func b_f7_shop_lock_dedup_when_pools_maxed_b09(h: E2EHarnessClass) -> void:
	for bid in DataCatalog.BUDDY_IDS:
		GameState.buddies[bid] = 5
	for up in DataCatalog.HERO_UPGRADES:
		if String(up.get("archetype", "")) != "curse":
			var uid := String(up["id"])
			for _r in range(BalanceConfig.MAX_UPGRADE_RANK):
				GameState.apply_upgrade_mods({}, uid)

	# Lock Slot C (chip_dmg) and Slot D (util_bento), roll 20 times -> always <= 4 unique IDs
	for _roll in range(20):
		GameState.shop_locked_items = [
			{"slot_type": "chip", "id": "chip_dmg", "icon": "💥", "title": "Chip", "badge": "", "stat_line": "", "desc": "", "mods": {"damage": 0.16}, "cost": 24, "color": Color.WHITE, "locked": true, "sold": false},
			{"slot_type": "utility", "id": "util_bento", "icon": "🍱", "title": "Bento", "badge": "", "stat_line": "", "desc": "", "cost": 14, "color": Color.WHITE, "locked": true, "sold": false},
		]
		var inv := GameState.roll_shop_inventory(2)
		var ids := {}
		for it in inv:
			var sid := String(it["id"])
			h.assert_false(ids.has(sid), "B09 maxed pool roll #%d has duplicate ID '%s'" % [_roll, sid])
			ids[sid] = true
	await h.cleanup_mounted()


func b_f7_shop_zero_coins_and_reroll_cost_scaling(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.quiet_coins = 0
	arena._open_street_shop(1, false)
	await h.step_seconds(0.30)

	arena._shop_modal._try_buy(0)
	h.assert_eq(GameState.quiet_coins, 0, "0 coins cannot buy shop item")
	h.assert_false(bool(arena._shop_modal.get_inventory()[0]["sold"]), "Item remains unsold at 0 coins")
	var c0 := arena._shop_modal._reroll_cost
	arena._shop_modal._on_reroll()
	h.assert_eq(arena._shop_modal._reroll_cost, c0, "0 coins cannot reroll shop")

	GameState.quiet_coins = 200
	arena._shop_modal._on_reroll()
	h.assert_eq(GameState.quiet_coins, 200 - c0, "Reroll deducts exact cost")
	h.assert_gt(arena._shop_modal._reroll_cost, c0, "Reroll cost increases after reroll")
	await h.cleanup_mounted()


func b_f7_city_db_clamping_30_to_120_and_silence_14s_cooldown(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.lower_city_db(999.0)
	h.assert_eq(arena.city_db, 30.0, "city_db lower bound clamps at 30.0")
	arena.raise_city_db(999.0)
	h.assert_eq(arena.city_db, 120.0, "city_db upper bound clamps at 120.0")

	# Silence reward cooldown (14s) prevents rapid re-trigger
	arena.city_db = 40.0
	GameState.elapsed_time = 15.0
	arena._silence_reward_cd = 0.0
	arena._db_scan_timer = 0.0
	await h.step_seconds(0.2)
	var b1 := GameState.silence_bonuses
	h.assert_eq(b1, 1, "First Quiet Breakthrough triggers")
	arena._db_scan_timer = 0.0
	await h.step_seconds(0.2)
	h.assert_eq(GameState.silence_bonuses, 1, "Silence reward blocked during 14s cooldown")
	await h.cleanup_mounted()


func b_f7_xp_exact_threshold_and_multi_level_overflow(h: E2EHarnessClass) -> void:
	var req1 := BalanceConfig.get_xp_for_level(1)
	GameState.add_xp(req1)
	h.assert_eq(GameState.level, 2, "Exact xp_to_next levels to 2")
	h.assert_near(GameState.xp, 0.0, 0.01, "Exact xp_to_next leaves 0 overflow")

	var req234 := BalanceConfig.get_xp_for_level(2) + BalanceConfig.get_xp_for_level(3) + BalanceConfig.get_xp_for_level(4)
	GameState.add_xp(req234)
	h.assert_eq(GameState.level, 5, "Multi-level XP overflow reaches Lv.5")
	h.assert_eq(GameState.pending_evo_drafts, 1, "Lv.4 crossed in multi-level jump queues 1 evo draft")
	h.assert_eq(GameState.pending_drafts, 3, "Lv.2, Lv.3, Lv.5 queue 3 normal drafts")
	await h.cleanup_mounted()


# ==============================================================================
# F8 Boundaries
# ==============================================================================

func b_f8_corrupt_empty_array_save_and_missing_bak(h: E2EHarnessClass) -> void:
	SaveManager.sunflowers = 333
	SaveManager.save_now()
	SaveManager.sunflowers = 444
	SaveManager.save_now() # .bak now holds 333

	# Empty string & JSON array [] both recover .bak (333)
	for bad_payload in ["", "[]", "{truncated"]:
		var f := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
		f.store_string(bad_payload)
		f.flush()
		f.close()
		SaveManager.sunflowers = 0
		SaveManager.load_save()
		h.assert_eq(SaveManager.sunflowers, 333, "Payload '%s' recovers 333 from .bak" % bad_payload)

	# Both primary & .bak corrupt on clean load -> safe factory defaults without crash
	SaveManager.reset_save_data()
	var fb := FileAccess.open(SaveManager.save_path + ".bak", FileAccess.WRITE)
	fb.store_string("corrupt bak")
	fb.flush()
	fb.close()
	var fp := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	fp.store_string("corrupt primary")
	fp.flush()
	fp.close()
	SaveManager.load_save()
	h.assert_eq(SaveManager.sunflowers, 0, "Corrupt primary + corrupt .bak stays safely at 0 sunflowers")
	h.assert_eq(SaveManager.max_ascension_unlocked, 0, "Corrupt fallback keeps max_ascension_unlocked == 0")

	# Corrupt primary with genuinely MISSING (deleted) .bak -> no crash, preserves in-memory fallback cleanly
	var bak_path := SaveManager.save_path + ".bak"
	if FileAccess.file_exists(bak_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(bak_path))
	h.assert_false(FileAccess.file_exists(bak_path), ".bak deleted for missing-.bak test")
	var fp2 := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	fp2.store_string("{missing_bak_corrupt")
	fp2.flush()
	fp2.close()
	SaveManager.sunflowers = 99
	SaveManager.load_save()
	h.assert_eq(SaveManager.sunflowers, 99, "Corrupt primary + missing .bak does not crash and leaves in-memory state intact")
	await h.cleanup_mounted()


func b_f8_b15_readonly_stats_and_save_debounce(h: E2EHarnessClass) -> void:
	var st := GameState.get_stats()
	h.assert_true(st.is_read_only(), "B15: GameState.get_stats() must return a read-only Dictionary")

	# Test SaveManager.request_save debounce
	SaveManager._save_pending = false
	SaveManager._save_debounce_timer = 0.0
	SaveManager.sunflowers = 777
	SaveManager.request_save(0.35)
	h.assert_true(SaveManager._save_pending, "B15: request_save sets _save_pending = true")
	await h.step_seconds(0.08)
	h.assert_true(SaveManager._save_pending, "B15: debounce still pending before 0.35s")
	await h.step_seconds(0.38)
	h.assert_false(SaveManager._save_pending, "B15: debounce flushes to disk after >= 0.35s")
	await h.cleanup_mounted()


func b_f8_ascension_0_to_5_cap_and_hard_asc5_bounds(h: E2EHarnessClass) -> void:
	for lv in range(5):
		var w := SaveManager.record_run_result({"is_victory": true, "animal_id": "shiba", "game_mode": "normal", "ascension": lv})
		h.assert_true(bool(w.get("ascension_unlocked", false)), "Winning Asc %d unlocks %d" % [lv, lv + 1])
		h.assert_eq(SaveManager.max_ascension_unlocked, lv + 1, "max_ascension_unlocked becomes %d" % (lv + 1))

	# Repeat win at 0 or win at 5 does NOT exceed 5
	var w_rep := SaveManager.record_run_result({"is_victory": true, "animal_id": "shiba", "game_mode": "normal", "ascension": 0})
	h.assert_false(bool(w_rep.get("ascension_unlocked", true)), "Re-winning Asc 0 does not unlock again")
	var w5 := SaveManager.record_run_result({"is_victory": true, "animal_id": "shiba", "game_mode": "normal", "ascension": 5})
	h.assert_false(bool(w5.get("ascension_unlocked", true)), "Winning Asc 5 does not exceed cap 5")
	h.assert_eq(SaveManager.max_ascension_unlocked, 5, "Ascension caps at 5")

	GameState.game_mode = "hard"
	GameState.ascension_level = 5
	var m := GameState.get_combined_difficulty_mults()
	h.assert_le(float(m["enemy_hp_mult"]), 2.05, "Hard+Asc5 HP mult <= 2.05")
	h.assert_le(float(m["enemy_spd_mult"]), 1.28, "Hard+Asc5 spd mult <= 1.28")
	h.assert_le(float(m["sf_mult"]), 2.80, "Hard+Asc5 sf_mult <= 2.80")
	await h.cleanup_mounted()


func b_f8_bond_xp_reopen_petting_cap_and_run_reset(h: E2EHarnessClass) -> void:
	# 1. API cap
	var r1 := SaveManager.try_add_pet_bond_xp("shiba", 6)
	var r2 := SaveManager.try_add_pet_bond_xp("shiba", 6)
	var r3 := SaveManager.try_add_pet_bond_xp("shiba", 6)
	h.assert_eq(int(r1["granted"]), 6, "Pet #1 grants 6")
	h.assert_eq(int(r2["granted"]), 6, "Pet #2 grants 6")
	h.assert_eq(int(r3["granted"]), 0, "Pet #3 granted == 0 at MAX_PET_BOND_XP_PER_RUN (12)")
	h.assert_true(bool(r3["capped"]), "Pet #3 reports capped == true")

	# 2. UI reopen petting boundary on TitleSelectScreen AnimalPreview
	SaveManager.record_run_result({"is_victory": false, "animal_id": "shiba", "game_mode": "normal"})
	var xp_start := int(SaveManager.hero_bond_xp.get("shiba", 0))
	var main := await h.boot_main()
	for _visit in range(3):
		main._show_character_select()
		await h.step_frames(2)
		var sel := h.find_nodes_by_class(main, "TitleSelectScreen")[0] as TitleSelectScreen
		for _p in range(4):
			sel._preview.trigger_pet()
		main._show_title_screen()
		await h.step_frames(2)
	var xp_gained := int(SaveManager.hero_bond_xp.get("shiba", 0)) - xp_start
	h.assert_le(xp_gained, SaveManager.MAX_PET_BOND_XP_PER_RUN, "Reopening TitleSelectScreen cannot bypass MAX_PET_BOND_XP_PER_RUN (12)")
	await h.cleanup_mounted()


func b_f8_run_history_cap_at_10_newest_first(h: E2EHarnessClass) -> void:
	for i in range(12):
		SaveManager.record_run_result({
			"is_victory": (i % 2 == 0),
			"animal_id": "shiba",
			"game_mode": "normal",
			"kills": 100 + i,
		})
	h.assert_eq(SaveManager.run_history.size(), 10, "run_history caps at 10 entries")
	h.assert_eq(int(SaveManager.run_history[0].get("kills", -1)), 111, "run_history[0] is the newest run")
	await h.cleanup_mounted()


# ==============================================================================
# F9 Boundaries
# ==============================================================================

func b_f9_open_guard_sub250ms_vs_ready_draft_and_shop(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.quiet_coins = 300

	# 1. DraftModal < 0.25s: keys AND button clicks must have 0 effect
	arena._open_draft_overlay(false)
	await h.step_seconds(0.04)
	var ranks_before := GameState.upgrade_ranks.duplicate()
	var buddies_before := GameState.buddies.duplicate()
	await h.tap_key(KEY_1, 1)
	h.assert_true(await h.click_button_by_text(arena._draft_modal, "就选这个"), "DraftModal pick button must be clickable < 0.25s")
	h.assert_true(arena._draft_open, "DraftModal click/key < 0.25s must NOT close draft")
	h.assert_eq(GameState.upgrade_ranks, ranks_before, "DraftModal < 0.25s must NOT apply upgrade")
	h.assert_eq(GameState.buddies, buddies_before, "DraftModal < 0.25s must NOT add buddy")

	await h.step_seconds(0.42)
	h.assert_true(await h.click_button_by_text(arena._draft_modal, "就选这个"), "DraftModal click after open guard (0.42s) succeeds")
	await h.step_frames(2)
	h.assert_false(arena._draft_open, "DraftModal closes after ready pick")

	# 2. StreetShopModal < 0.25s: button clicks (lock/reroll/buy/go) must have 0 effect!
	arena._open_street_shop(1, false)
	await h.step_seconds(0.02)
	var coins_before := GameState.quiet_coins
	var reroll_cost_before := arena._shop_modal._reroll_cost
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "🔓"), "StreetShopModal Lock button must be clickable < 0.25s")
	var any_locked_early := false
	for it in arena._shop_modal.get_inventory():
		if bool(it.get("locked", false)):
			any_locked_early = true
	h.assert_false(any_locked_early, "StreetShopModal Lock button click < 0.25s must NOT lock item")

	# Re-reset guard to test Reroll, Buy, and Go cleanly inside < 0.25s
	arena._shop_modal._open_guard = 0.22
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "刷新货架"), "StreetShopModal Reroll button must be clickable < 0.25s")
	h.assert_eq(arena._shop_modal._reroll_cost, reroll_cost_before, "StreetShopModal Reroll click < 0.25s must NOT reroll")
	h.assert_eq(GameState.quiet_coins, coins_before, "StreetShopModal Reroll click < 0.25s must NOT spend coins")

	arena._shop_modal._open_guard = 0.22
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "购买"), "StreetShopModal Buy button must be clickable < 0.25s")
	h.assert_eq(GameState.quiet_coins, coins_before, "StreetShopModal Buy button click < 0.25s must NOT spend coins")

	arena._shop_modal._open_guard = 0.22
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "继续出城狂飙"), "StreetShopModal Go button must be clickable < 0.25s")
	h.assert_true(arena._shop_open, "StreetShopModal Go button click < 0.25s must NOT close shop")

	await h.step_seconds(0.28)
	if not arena._shop_open:
		arena._open_street_shop(1, false)
		await h.step_seconds(0.28)
	var coins_ready := GameState.quiet_coins
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "购买"), "StreetShopModal Buy >= 0.25s succeeds")
	h.assert_lt(GameState.quiet_coins, coins_ready, "StreetShopModal Buy >= 0.25s spends coins")
	await h.cleanup_mounted()


func b_f9_duplicate_keybind_and_reserved_key_rejection(h: E2EHarnessClass) -> void:
	var main := await h.boot_main()
	var ts := h.find_nodes_by_class(main, "TitleScreen")[0]
	h.assert_true(await h.click_button_by_text(ts, "⚙️ 设置"), "Open SettingsModal")
	await h.step_frames(2)
	var sm: SettingsModal = ts._settings_modal

	# 1. Reserved key rejection (KEY_W)
	h.assert_true(await h.click_button_by_text(sm, "Space"), "Start rebinding active_skill")
	await h.step_frames(1)
	await h.tap_key(KEY_W, 1)
	await h.step_frames(1)
	var kb1: Dictionary = SaveManager.get_setting("keybinds", {})
	h.assert_false(kb1.has("active_skill"), "RESERVED_KEYS (KEY_W) rejected without mutating SaveManager")

	# 2. Duplicate key rejection (KEY_E already bound to ultimate_skill)
	await h.tap_key(KEY_E, 1)
	await h.step_frames(1)
	var kb2: Dictionary = SaveManager.get_setting("keybinds", {})
	h.assert_ne(int(kb2.get("active_skill", 0)), KEY_E, "Duplicate keybind (KEY_E used by ultimate_skill) must be rejected without overwriting SaveManager")
	await h.cleanup_mounted()


func b_f9_ime_keycode_zero_across_screens_and_modals(h: E2EHarnessClass) -> void:
	var main := await h.boot_main()
	await h.tap_key(0, 1, KEY_ENTER)
	await h.step_frames(2)
	h.assert_eq(h.find_nodes_by_class(main, "TitleSelectScreen").size(), 1, "IME keycode=0 Enter advances TitleScreen")
	if h.find_nodes_by_class(main, "TitleSelectScreen").size() != 1:
		main._show_character_select()
		await h.step_frames(2)

	await h.tap_key(0, 1, KEY_ENTER)
	await h.step_frames(3)
	h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 1, "IME keycode=0 Enter launches BattleArena from TitleSelectScreen")
	if h.find_nodes_by_class(main, "BattleArena").size() != 1:
		main._on_start_run("shiba", "normal")
		await h.step_frames(2)

	var arena: BattleArena = main._current_arena
	if is_instance_valid(arena):
		# BattleArena [M] minimap toggle with keycode=0
		var mm_before := bool(SaveManager.get_setting("show_minimap", true))
		await h.tap_key(0, 1, KEY_M)
		await h.step_frames(1)
		h.assert_ne(bool(SaveManager.get_setting("show_minimap", true)), mm_before, "BattleArena [M] must accept keycode=0 + physical_keycode=KEY_M (IME safety)")

		# DraftModal KEY_1 with keycode=0
		arena._open_draft_overlay(false)
		await h.step_seconds(0.46)
		await h.tap_key(0, 1, KEY_1)
		await h.step_frames(2)
		h.assert_false(arena._draft_open, "DraftModal must accept keycode=0 + physical_keycode=KEY_1 (IME safety)")
		if arena._draft_open:
			arena._draft_open = false
			arena._draft_modal.close_draft()

		# StreetShopModal KEY_R with keycode=0
		GameState.quiet_coins = 200
		arena._open_street_shop(1, false)
		await h.step_seconds(0.30)
		var cost_before := arena._shop_modal._reroll_cost
		await h.tap_key(0, 1, KEY_R)
		await h.step_frames(2)
		h.assert_gt(arena._shop_modal._reroll_cost, cost_before, "StreetShopModal must accept keycode=0 + physical_keycode=KEY_R (IME safety)")
		arena._shop_modal.close_shop()

		# ResultScreen KEY_ENTER with keycode=0
		arena._finish_run(false)
		await h.step_seconds(0.40)
		await h.tap_key(0, 1, KEY_ENTER)
		await h.step_frames(3)
		h.assert_eq(h.find_nodes_by_class(main, "BattleArena").size(), 1, "ResultScreen must accept keycode=0 + physical_keycode=KEY_ENTER (IME safety)")
	await h.cleanup_mounted()


func b_f9_supply_van_mid_dodge_guard(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var van := arena._spawn_prop("supply_van", arena.player.position + Vector2(8, 0))
	arena.player.shiba_roll_timer = 0.35
	await h.step_frames(2)
	h.assert_false(arena._shop_open, "Overlapping Supply Van mid-dodge (shiba_roll_timer > 0) must NOT hijack gameplay into StreetShopModal")
	await h.tap_action(&"interact", 1)
	await h.step_frames(2)
	h.assert_false(arena._shop_open, "Overlapping + interact on Supply Van mid-dodge (shiba_roll_timer > 0) must NOT open StreetShopModal")
	h.assert_gt(van.uses_left, 0, "Supply Van stays available until safe interaction")
	arena.player.shiba_roll_timer = 0.0
	await h.step_frames(2)
	await h.tap_action(&"interact", 1)
	await h.step_frames(2)
	h.assert_true(arena._shop_open, "Pressing interact near Supply Van when safe opens StreetShopModal")
	await h.cleanup_mounted()


func b_f9_narrow_viewport_hud_no_clip_boundary(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var hud: BattleHUD = arena.hud
	GameState.buddies = {"fox": 5, "frog": 5, "bunny": 5}
	GameState.unlock_evolution("evo_shiba_quake")
	hud.rebuild_squad_dock()
	arena.city_db = 120.0
	arena.combo_count = 999
	arena.player.shiba_anger_stacks = 5
	arena.player.shiba_anger_decay = 8.0
	arena.player.boba_buff_timer = 6.0
	arena.player.hydrant_buff_timer = 5.0
	arena.player.cherry_tailwind_timer = 4.0
	arena._spawn_final_boss()
	hud.queue_toast({"icon": "🏆", "title": "极限长标题成就横幅", "desc": "检查1280x720与窄屏无裁剪无重叠", "reward": 50})
	hud.tutorial_step = 0
	hud._refresh_tutorial_text()
	await h.step_frames(4)

	var dock_panel := hud._squad_dock_hbox.get_parent().get_parent() as Control
	var required_ctrls: Array = [
		["skill_btn", hud._skill_btn],
		["ult_btn", hud._ult_btn],
		["aim_btn", hud._aim_btn],
		["boss_panel", hud._boss_panel],
		["toast_panel", hud._toast_panel],
		["tutorial_panel", hud._tutorial_panel],
		["mom_panel", hud._mom_panel],
		["db_label", hud._db_label],
		["left_panel", hud._left_panel],
		["dock_panel", dock_panel],
	]
	for entry in required_ctrls:
		var cname := String(entry[0])
		var ctrl := entry[1] as Control
		h.assert_ne(ctrl, null, "HUD control '%s' must be non-null" % cname)
		if ctrl != null:
			h.assert_true(ctrl.visible, "HUD control '%s' must be visible" % cname)

	# 1. Verify bounds & non-overlap at 1280x720
	var vp_rect := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	for entry in required_ctrls:
		var cname := String(entry[0])
		var ctrl := entry[1] as Control
		if ctrl != null and ctrl.visible:
			h.assert_true(vp_rect.encloses(ctrl.get_global_rect()), "HUD '%s' stays inside 1280x720 (%s)" % [cname, str(ctrl.get_global_rect())])

	var boss_r := hud._boss_panel.get_global_rect()
	var toast_r := hud._toast_panel.get_global_rect()
	var tut_r := hud._tutorial_panel.get_global_rect()
	var dock_r := dock_panel.get_global_rect()
	var mom_r := hud._mom_panel.get_global_rect()
	var sk_r := hud._sk_panel.get_global_rect()
	h.assert_false(boss_r.intersects(toast_r), "Boss panel must not overlap Toast panel at 1280x720")
	h.assert_false(boss_r.intersects(tut_r), "Boss panel must not overlap Tutorial panel at 1280x720")
	h.assert_false(toast_r.intersects(tut_r), "Toast panel must not overlap Tutorial panel at 1280x720")
	h.assert_false(dock_r.intersects(sk_r), "Squad dock panel must not overlap Skill card at 1280x720")
	h.assert_false(mom_r.intersects(hud._ult_panel.get_global_rect()), "Momentum panel must not overlap Ult card at 1280x720")

	# 2. Verify narrow viewport (960x540) HUD non-clip & non-overlap cleanly, then restore 1280x720
	var root_win := arena.get_tree().root
	var prev_win_sz := root_win.size
	var prev_cs: Vector2i = root_win.content_scale_size
	root_win.size = Vector2i(960, 540)
	root_win.content_scale_size = Vector2i(960, 540)
	hud._toast_timer = 3.0
	await h.step_frames(3)
	var narrow_vp := hud.get_viewport_rect()
	h.assert_eq(hud._last_narrow, 1, "Narrow viewport (<1250px) must trigger BattleHUD narrow layout (_last_narrow == 1)")
	h.assert_lt(narrow_vp.size.x, 1250.0, "Narrow viewport rect width must be < 1250px")
	h.assert_eq(narrow_vp.size, Vector2(960.0, 540.0), "Narrow viewport rect size must match 960x540")
	var narrow_ctrls: Array = required_ctrls.duplicate()
	narrow_ctrls.append(["esc_panel", hud._esc_panel])
	narrow_ctrls.append(["sk_panel", hud._sk_panel])
	narrow_ctrls.append(["ult_panel", hud._ult_panel])
	for entry in narrow_ctrls:
		var cname := String(entry[0])
		var ctrl := entry[1] as Control
		h.assert_ne(ctrl, null, "Narrow HUD control '%s' must be non-null" % cname)
		if ctrl != null and ctrl.visible:
			h.assert_true(narrow_vp.encloses(ctrl.get_global_rect()), "HUD '%s' stays inside narrow 960x540 viewport (%s in %s)" % [cname, str(ctrl.get_global_rect()), str(narrow_vp)])
	h.assert_false(hud._left_panel.get_global_rect().intersects(hud._esc_panel.get_global_rect()), "Left panel & Escape panel must not overlap at 960x540")
	h.assert_false(hud._esc_panel.get_global_rect().intersects(hud._btn_row.get_global_rect()), "Escape panel & Top-right button row must not overlap at 960x540")
	h.assert_false(hud._boss_panel.get_global_rect().intersects(hud._toast_panel.get_global_rect()), "Boss & Toast must not overlap at 960x540")
	h.assert_false(hud._boss_panel.get_global_rect().intersects(hud._tutorial_panel.get_global_rect()), "Boss & Tutorial must not overlap at 960x540")
	h.assert_false(hud._toast_panel.get_global_rect().intersects(hud._tutorial_panel.get_global_rect()), "Toast & Tutorial must not overlap at 960x540")
	h.assert_false(dock_panel.get_global_rect().intersects(hud._sk_panel.get_global_rect()), "Squad dock & Skill card must not overlap at 960x540")
	h.assert_false(hud._ult_panel.get_global_rect().intersects(hud._mom_panel.get_global_rect()), "Ult card & Momentum panel must not overlap at 960x540")
	root_win.content_scale_size = prev_cs
	root_win.size = prev_win_sz
	await h.step_frames(2)
	await h.cleanup_mounted()


# ==============================================================================
# F10 Boundaries
# ==============================================================================

func b_f10_zero_hp_and_simultaneous_modal_transition_safety(h: E2EHarnessClass) -> void:
	var baseline := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena._open_draft_overlay(false)
	arena.player.invuln_timer = 0.0
	arena.player.shield = 0.0
	arena.player.take_damage(9999.0, Vector2.LEFT, arena)
	arena._on_player_died()
	await h.step_frames(3)
	h.assert_true(GameState.last_run_summary.size() > 0, "Run summary saved even when fatal damage occurs with draft open")
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline, "0 orphan leaks after fatal transition during modal")


func b_f10_extreme_entity_count_clamp_and_zero_nans(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	for i in range(BalanceConfig.CAP_MAX_ENEMIES + 20):
		arena._spawn_enemy("alarm", arena.player.position + Vector2(cos(i), sin(i)) * 400.0, 1.0)
	arena.swarm_director.spawn_timer = 0.0
	await h.step_frames(3)
	h.assert_le(arena._enemies.size(), BalanceConfig.CAP_MAX_ENEMIES + 20, "SwarmDirector stops adding regular packs above CAP_MAX_ENEMIES")
	for e in arena._enemies:
		h.assert_true(is_finite(e.position.x) and is_finite(e.position.y), "Enemy positions remain finite")
	await h.cleanup_mounted()


func b_f10_headless_audio_and_missing_save_dir_resilience(h: E2EHarnessClass) -> void:
	# 1. Rapid SFX bursts exceeding polyphony pool & BGM switching in headless mode
	for i in range(40):
		AudioSynth.play("hit" if i % 2 == 0 else "enemy_pop", -6.0, 1.0 + float(i % 5) * 0.05)
	for track in ["title", "battle", "boss", "victory", "title"]:
		AudioSynth.set_bgm_track(track, true)
	await h.step_frames(3)
	h.assert_eq(AudioSynth.current_track, "title", "AudioSynth BGM track ends on 'title' after cycling")
	h.assert_gt(AudioSynth._players.size(), 0, "AudioSynth SFX player pool is initialized")
	AudioSynth.stop_all_sfx()
	for p in AudioSynth._players:
		h.assert_false(p.playing, "All normal SFX players stopped after stop_all_sfx()")
	for p in AudioSynth._priority_players:
		h.assert_false(p.playing, "All priority SFX players stopped after stop_all_sfx()")

	# 2. Missing nested save directory resilience on load_save()
	var orig_path := SaveManager.save_path
	SaveManager.sunflowers = 42
	SaveManager.save_path = "user://e2e_missing_dir_%d/nested/nonexistent_save.json" % OS.get_process_id()
	SaveManager.load_save()
	SaveManager.save_path = orig_path
	h.assert_eq(SaveManager.sunflowers, 42, "Missing save directory on load_save() leaves in-memory state intact without crash")
	await h.cleanup_mounted()


func b_f10_queue_free_pending_entities_during_cleanup(h: E2EHarnessClass) -> void:
	var baseline := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.buddies = {"fox": 3, "bunny": 3, "panda": 3}
	arena._sync_buddies_from_state()
	for i in range(25):
		arena._spawn_enemy("drone", arena.player.position + Vector2(200, i * 10), 1.0)
	arena.build_engine.spawn_custom_bomb(arena.player.position + Vector2(90, 0), 1.0, 30.0, 100.0, "blast_detonate", Color.RED)
	await h.step_frames(2)
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), baseline, "Mid-wave cleanup with active buddies/bombs/drones introduces 0 orphan leaks")


func b_f10_double_finish_run_idempotency(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var runs_before := int(SaveManager.records.get("runs_played", 0))
	arena._finish_run(false)
	arena._finish_run(false)
	await h.step_frames(3)
	h.assert_eq(int(SaveManager.records.get("runs_played", 0)), runs_before + 1, "Double _finish_run records exactly 1 run")
	await h.cleanup_mounted()
