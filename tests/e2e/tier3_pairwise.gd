extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 3


func get_module_name() -> String:
	return "tier3_pairwise"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	runner.add_test(3, "F2", "pair_hero_shiba_loadouts_evo_quake_and_pool_isolation", _wrap("_test_hero_shiba_loadouts_and_evo"))
	runner.add_test(3, "F2", "pair_hero_cat_default_vs_alt_evo_twin_fish_combo_step", _wrap("_test_hero_cat_loadouts_and_evo"))
	runner.add_test(3, "F2", "pair_hero_hamster_loadouts_evo_ricochet_and_cheek_puff", _wrap("_test_hero_hamster_loadouts_and_evo"))
	runner.add_test(3, "F2", "pair_hero_capybara_loadouts_evo_mobile_onsen_and_ping", _wrap("_test_hero_capybara_loadouts_and_evo"))
	runner.add_test(3, "F4", "pair_synergy_bubble_zap_x_volt_2pc_4pc_resonance", _wrap("_test_synergy_bubble_zap_and_volt_2pc_4pc"))
	runner.add_test(3, "F4", "pair_synergy_demo_crew_x_blast_2pc_4pc_and_lv1_sticker", _wrap("_test_synergy_demo_crew_and_blast_2pc_4pc"))
	runner.add_test(3, "F4", "pair_synergy_zen_spa_x_zen_2pc_4pc_and_lv1_lotus", _wrap("_test_synergy_zen_spa_and_zen_2pc_4pc"))
	runner.add_test(3, "F4", "pair_synergy_full_parade_differentiated_x_rush_2pc_4pc", _wrap("_test_synergy_full_parade_and_rush"))
	runner.add_test(3, "F5", "pair_duo_fusions_volt_blast_and_volt_zen_no_recursion", _wrap("_test_duo_fusions_vb_vz"))
	runner.add_test(3, "F5", "pair_duo_fusions_blast_rush_and_zen_rush_no_recursion", _wrap("_test_duo_fusions_br_zr"))
	runner.add_test(3, "F5", "pair_duo_fusions_volt_rush_and_blast_zen_no_recursion", _wrap("_test_duo_fusions_vr_bz"))
	runner.add_test(3, "F5", "pair_curses_loud_pride_blood_dash_x_city_db_and_shrine", _wrap("_test_curses_and_shrine_pair"))
	runner.add_test(3, "F8", "pair_modes_normal_hard_endless_x_ascensions_0_1_3_5", _wrap("_test_modes_x_ascensions"))
	runner.add_test(3, "F3", "pair_aim_auto_vs_manual_mouse_idle_and_skill_while_moving", _wrap("_test_aim_auto_vs_manual_mouse"))
	runner.add_test(3, "F3", "pair_aim_manual_multi_joypad_dev0_dev1_and_modal_reticle", _wrap("_test_aim_manual_multi_joypad_and_reticle"))
	runner.add_test(3, "F6", "pair_tower_shield_break_3_paths_x_biome_hysteresis", _wrap("_test_tower_shield_paths_x_biome"))
	runner.add_test(3, "F6", "pair_boss_swarm_suppression_x_mid_and_final_boss_variants", _wrap("_test_boss_suppression_x_variants"))
	runner.add_test(3, "F7", "pair_street_shop_slots_a_to_d_dedup_with_locked_items", _wrap("_test_shop_dedup_with_locked_items"))


# --- Local Helpers ---

func _launch_arena_from_title(h: E2EHarnessClass, hero_id: String, mode_id: String, loadout_id: String = "default", asc_lv: int = 0) -> Dictionary:
	if SaveManager != null:
		if loadout_id == "alt":
			SaveManager.hero_bond_xp[hero_id] = maxi(int(SaveManager.hero_bond_xp.get(hero_id, 0)), 40)
			SaveManager.set_hero_loadout(hero_id, "alt")
		else:
			SaveManager.set_hero_loadout(hero_id, "default")
		SaveManager.max_ascension_unlocked = maxi(SaveManager.max_ascension_unlocked, asc_lv)
		SaveManager.set_selected_ascension(asc_lv)

	var main := await h.boot_main()
	if not h.assert_true(is_instance_valid(main), "Main should boot"):
		return {}

	var clicked_play := await h.click_button_by_text(main, "开始暴走")
	if not h.assert_true(clicked_play, "Should click Play on TitleScreen"):
		return {}
	await h.step_frames(3)

	var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
	if not h.assert_eq(selects.size(), 1, "TitleSelectScreen should be mounted"):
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

	if loadout_id == "alt":
		h.assert_true(await h.click_button_by_text(main, "第二流派"), "Should click alt loadout button")
		await h.step_frames(2)

	var launched := await h.click_button_by_text(main, "出发毛绒大暴走")
	if not h.assert_true(launched, "Should click Launch button on TitleSelectScreen"):
		return {}
	await h.step_frames(4)

	var arenas := h.find_nodes_by_class(main, "BattleArena")
	if not h.assert_eq(arenas.size(), 1, "BattleArena should be mounted after launch"):
		return {}
	var arena: BattleArena = arenas[0] as BattleArena
	return {"main": main, "arena": arena}


func _finish_with_cleanup(h: E2EHarnessClass, base_orphans: int, label: String) -> void:
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), base_orphans, "%s must introduce 0 orphan nodes" % label)


func _disable_drafts_for_combat(arena: BattleArena) -> void:
	GameState.xp_to_next = 1e9
	GameState.pending_drafts = 0
	GameState.pending_chest_drafts = 0
	GameState.pending_evo_drafts = 0
	if is_instance_valid(arena.player):
		arena.player.invuln_timer = maxf(arena.player.invuln_timer, 12.0)


func _count_projs(arena: BattleArena, style: String) -> int:
	var c := 0
	for p in arena._projectiles:
		if is_instance_valid(p) and not p.dead and p.style == style:
			c += 1
	return c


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

	# Snapshot & clear world_texts-producing arrays + use far_cull so draw_string() is never called outside NOTIFICATION_DRAW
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


# --- Tier 3 Tests ---

func _test_hero_shiba_loadouts_and_evo(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	# Pair 1: Shiba default + evo_shiba_quake + evo_* pool isolation
	var ctx1 := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx1.is_empty():
		var arena1: BattleArena = ctx1["arena"]
		_disable_drafts_for_combat(arena1)
		h.assert_eq(GameState.animal_id, "shiba", "Hero should be shiba")
		h.assert_false(GameState.is_alt_loadout(), "Loadout should be default")

		# Verify evo_* never leaks into normal BD pool across multiple rolls
		for _r in range(6):
			var normal_choices := GameState.roll_draft_choices(false)
			for ch in normal_choices:
				h.assert_false(String(ch.get("id", "")).begins_with("evo_"), "Normal BD pool must exclude evo_*")

		# Verify anger stacks passive from prop break
		var box := arena1._spawn_prop("box", arena1.player.position + Vector2(60, 0))
		arena1._hit_prop(box, 999.0, Vector2.RIGHT)
		h.assert_ge(arena1.player.shiba_anger_stacks, 1, "Shiba should gain anger stack on prop break")

		# Unlock evo_shiba_quake and trigger 3rd-hit finisher
		h.assert_true(GameState.unlock_evolution("evo_shiba_quake"), "Should unlock evo_shiba_quake")
		arena1._spawn_enemy("alarm", arena1.player.position + Vector2(90, 0), 1.0)
		arena1.execute_shiba_primary(arena1.player.position, Vector2.RIGHT, true, GameState.get_stats())
		h.assert_ge(arena1.build_engine._delayed_bombs.size(), 1, "evo_shiba_quake should schedule delayed aftershock bomb")

	# Pair 2: Shiba alt loadout finisher deploys extra bomb
	var ctx2 := await _launch_arena_from_title(h, "shiba", "normal", "alt")
	if not ctx2.is_empty():
		var arena2: BattleArena = ctx2["arena"]
		_disable_drafts_for_combat(arena2)
		h.assert_true(GameState.is_alt_loadout(), "Shiba alt loadout should be active")
		var st := GameState.get_stats()
		h.assert_gt(float(st["damage"]), 1.20, "Shiba alt loadout should boost damage")
		arena2._spawn_enemy("alarm", arena2.player.position + Vector2(95, 0), 1.0)
		arena2.execute_shiba_primary(arena2.player.position, Vector2.RIGHT, true, st)
		h.assert_ge(arena2.build_engine._delayed_bombs.size(), 1, "Shiba alt finisher should deploy delayed sticker bomb")

	await _finish_with_cleanup(h, base_orphans, "shiba_loadouts_evo")


func _test_hero_cat_loadouts_and_evo(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	# Pair 1: Cat alt loadout (must use primary_combo_step cleanly with zero crash!) + volt_dart + finisher lightning
	var ctx1 := await _launch_arena_from_title(h, "cat", "normal", "alt")
	if not ctx1.is_empty():
		var arena1: BattleArena = ctx1["arena"]
		_disable_drafts_for_combat(arena1)
		h.assert_eq(GameState.animal_id, "cat", "Hero should be cat")
		h.assert_true(GameState.is_alt_loadout(), "Cat alt loadout should be active")
		var e := arena1._spawn_enemy("coffee", arena1.player.position + Vector2(120, 0), 1.0)
		arena1.spatial_grid.rebuild(arena1._enemies)
		arena1.player.primary_combo_step = 1
		arena1.execute_cat_primary(arena1.player.position, Vector2.RIGHT, false, GameState.get_stats())
		h.assert_ge(_count_projs(arena1, "volt_dart"), 1, "Cat alt odd primary_combo_step should fire volt_dart")

		# Trigger 4th-hit finisher + lightning + evo_cat_twin_fish
		h.assert_true(GameState.unlock_evolution("evo_cat_twin_fish"), "Should unlock evo_cat_twin_fish")
		arena1.execute_cat_primary(arena1.player.position, Vector2.RIGHT, true, GameState.get_stats())
		h.assert_eq(_count_projs(arena1, "fish_boomerang"), 2, "evo_cat_twin_fish should spawn 2 criss-cross fish boomerangs")
		h.assert_lt(e.hp, e.max_hp, "Cat alt finisher lightning should damage nearby enemy")

	# Pair 2: Cat default + box prop double fish drop
	var ctx2 := await _launch_arena_from_title(h, "cat", "normal", "default")
	if not ctx2.is_empty():
		var arena2: BattleArena = ctx2["arena"]
		_disable_drafts_for_combat(arena2)
		var box := arena2._spawn_prop("box", arena2.player.position + Vector2(70, 0))
		var before_fish := 0
		for pk in arena2._pickups:
			if is_instance_valid(pk) and pk.kind == "fish":
				before_fish += 1
		arena2._hit_prop(box, 999.0, Vector2.RIGHT)
		var after_fish := 0
		for pk in arena2._pickups:
			if is_instance_valid(pk) and pk.kind == "fish":
				after_fish += 1
		h.assert_eq(after_fish - before_fish, 2, "Cat passive should drop 2 fish pickups from broken box")

	await _finish_with_cleanup(h, base_orphans, "cat_loadouts_evo")


func _test_hero_hamster_loadouts_and_evo(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "hamster", "normal", "alt")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		h.assert_eq(GameState.animal_id, "hamster", "Hero should be hamster")
		h.assert_true(GameState.is_alt_loadout(), "Hamster alt loadout should be active")

		# Cheek puff passive every 20 bubbles
		for _i in range(20):
			arena.player.on_bubble_collected(arena)
		h.assert_eq(arena.player.hamster_cheek_puff, 1, "20 bubbles should raise hamster_cheek_puff to 1")

		# Alt loadout 5th burst fires 3 golden_nut shells
		arena.execute_hamster_primary(arena.player.position, Vector2.RIGHT, true, arena.player.hamster_cheek_puff, GameState.get_stats())
		h.assert_eq(_count_projs(arena, "golden_nut"), 3, "Hamster alt finisher should fire 3 golden_nut shells")

		# Evolution ricochet seeds + pool isolation
		h.assert_true(GameState.unlock_evolution("evo_hamster_ricochet"), "Should unlock evo_hamster_ricochet")
		arena.execute_hamster_primary(arena.player.position, Vector2.RIGHT, false, arena.player.hamster_cheek_puff, GameState.get_stats())
		var found_ricochet := false
		for p in arena._projectiles:
			if is_instance_valid(p) and not p.dead and p.style == "seed" and p.bounces_left >= 1:
				found_ricochet = true
				break
		h.assert_true(found_ricochet, "evo_hamster_ricochet should grant bounces_left >= 1 on seed projectiles")

		var evo_choices := GameState.roll_evolution_choices()
		h.assert_eq(evo_choices.size(), 2, "Remaining unowned hamster evolutions should be 2")
		for bd_ch in GameState.roll_draft_choices(false):
			h.assert_false(String(bd_ch.get("id", "")).begins_with("evo_"), "Normal BD pool must remain isolated from evo_*")

	await _finish_with_cleanup(h, base_orphans, "hamster_loadouts_evo")


func _test_hero_capybara_loadouts_and_evo(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "capybara", "normal", "alt")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		h.assert_eq(GameState.animal_id, "capybara", "Hero should be capybara")
		h.assert_true(GameState.is_alt_loadout(), "Capybara alt loadout should be active")

		# Finisher heals + drops dB
		arena.city_db = 80.0
		arena.player.hp = arena.player.max_hp - 20.0
		var hp_before := arena.player.hp
		arena.execute_capybara_primary(arena.player.position, Vector2.RIGHT, true, GameState.get_stats())
		h.assert_gt(arena.player.hp, hp_before, "Capybara alt finisher should heal hero")
		h.assert_lt(arena.city_db, 80.0, "Capybara finisher should lower city_db")

		# Passive Yuzu Ping on damage
		arena.player.invuln_timer = 0.0
		arena.player.capy_passive_cd = 0.0
		var near_e := arena._spawn_enemy("alarm", arena.player.position + Vector2(60, 0), 1.0)
		arena.spatial_grid.rebuild(arena._enemies)
		arena.player.take_damage(10.0, Vector2.LEFT, arena)
		h.assert_gt(arena.player.capy_passive_cd, 0.0, "Capybara passive yuzu ping should trigger on damage")
		h.assert_lt(near_e.hp, near_e.max_hp, "Capybara passive yuzu ping should damage nearby enemy")

		# Evolution mobile onsen follows moving player
		h.assert_true(GameState.unlock_evolution("evo_capy_mobile_onsen"), "Should unlock evo_capy_mobile_onsen")
		arena.player.skill_cooldown = 0.0
		arena.player.invuln_timer = 99.0
		arena.player.trigger_active_skill(arena)
		var onsen_prop: ArenaProp = null
		for pr in arena._props:
			if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == "onsen":
				onsen_prop = pr
				break
		if h.assert_true(onsen_prop != null, "Capybara active skill should spawn onsen prop"):
			h.assert_near(onsen_prop.onsen_life, 5.8, 0.05, "evo_capy_mobile_onsen should extend onsen_life to 5.8s")
			var start_onsen_pos := onsen_prop.position
			h.send_action(&"move_right", true)
			await h.step_frames(28)
			h.send_action(&"move_right", false)
			await h.step_frames(2)
			h.assert_gt(onsen_prop.position.distance_to(start_onsen_pos), 15.0, "Mobile onsen should follow moving capybara")

	await _finish_with_cleanup(h, base_orphans, "capybara_loadouts_evo")


func _test_synergy_bubble_zap_and_volt_2pc_4pc(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "hamster", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		GameState.buddies.clear()
		GameState.add_buddy_level("frog")
		GameState.add_buddy_level("fox")
		arena._sync_buddies_from_state()
		h.assert_true(GameState.has_synergy("bubble_zap"), "frog+fox should activate bubble_zap synergy")
		h.assert_ge(GameState.get_archetype_tier("volt"), 2, "hamster+frog+fox should reach volt >= 2pc")

		# Reach 4pc volt
		GameState.apply_upgrade_mods({"attack_speed": 0.12}, "bd_volt_claw")
		GameState.apply_upgrade_mods({"area_mult": 0.12}, "bd_volt_chain")
		h.assert_eq(GameState.get_archetype_tier("volt"), 4, "Should reach volt 4pc resonance")

		var targets: Array[NoiseEnemy] = []
		for k in range(5):
			targets.append(arena._spawn_enemy("coffee", arena.player.position + Vector2(130 + k * 25, 0), 1.0))
		arena.spatial_grid.rebuild(arena._enemies)

		# Trigger 3 shock detonations to fire 4pc Volt Sky Pillar + frog_bubble zap
		for d in range(3):
			arena.build_engine._icds.clear()
			targets[0].apply_status("shock", 3, 5.0)
			arena._damage_enemy(targets[0], 10.0, Vector2.RIGHT, 50.0, true, 0.0, 0.0, false, false, true, "volt")
		h.assert_ge(arena.build_engine._volt_detonations, 3, "Volt 4pc should track >= 3 shock detonations")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "Volt procs should record fusions/proc damage without recursion")

		# Trigger frog buddy skill -> bubble_zap chain lightning against a fresh tanky target
		var frog_tgt := arena._spawn_enemy("coffee", arena.player.position + Vector2(115, 0), 1.0)
		frog_tgt.max_hp = 2000.0
		frog_tgt.hp = 2000.0
		arena.spatial_grid.rebuild(arena._enemies)
		arena.execute_buddy_skill("frog", arena.player.position, frog_tgt.position, 20.0, 2, false, GameState.get_stats())
		await h.step_seconds(0.6, 120)
		h.assert_gt(float((GameState.damage_stats.get("buddies", {}) as Dictionary).get("frog", 0.0)), 0.0, "Frog buddy should deal recorded damage")

	await _finish_with_cleanup(h, base_orphans, "bubble_zap_volt")


func _test_synergy_demo_crew_and_blast_2pc_4pc(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	# Cross-hero test: Cat with Lv.1 bd_blast_sticker + demo_crew + blast 2pc/4pc
	var ctx := await _launch_arena_from_title(h, "cat", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		GameState.buddies.clear()
		GameState.add_buddy_level("hedgehog")
		GameState.add_buddy_level("bunny")
		arena._sync_buddies_from_state()
		h.assert_true(GameState.has_synergy("demo_crew"), "hedgehog+bunny should activate demo_crew synergy")

		# Verify Lv.1 bd_blast_sticker works on Cat primary finisher
		GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
		var dummy := arena._spawn_enemy("coffee", arena.player.position + Vector2(130, 0), 1.0)
		arena.spatial_grid.rebuild(arena._enemies)
		arena._damage_enemy(dummy, 10.0, Vector2.RIGHT, 40.0, false, 0.0, 0.0, false, false, true)
		h.assert_true(dummy.has_status("mark"), "Lv.1 bd_blast_sticker must apply mark on Cat finisher")

		# Advance to blast 4pc and kick a bike -> demo_crew spawns carrot_bomb + blast 4pc spawns delayed cluster bombs
		GameState.apply_upgrade_mods({"max_hp": 22.0}, "bd_blast_chain")
		GameState.apply_upgrade_mods({"area_mult": 0.14}, "bd_blast_demo")
		GameState.apply_upgrade_mods({"damage": 0.11}, "bd_blast_shrapnel")
		h.assert_eq(GameState.get_archetype_tier("blast"), 4, "Should reach blast 4pc resonance")

		var bike := arena._spawn_prop("bike", arena.player.position + Vector2(100, 0))
		arena._launch_vehicle_prop(bike, Vector2.RIGHT, 1.0)
		h.assert_ge(_count_projs(arena, "carrot_bomb"), 1, "demo_crew should call carrot_bomb when kicking bike")

		# 2 hits on marked target triggers blast 2pc/4pc early detonation
		arena.build_engine._icds.clear()
		arena._damage_enemy(dummy, 8.0, Vector2.RIGHT, 20.0, false, 0.0, 0.0, false, false, false)
		arena._damage_enemy(dummy, 8.0, Vector2.RIGHT, 20.0, false, 0.0, 0.0, false, false, false)
		h.assert_ge(arena.build_engine._delayed_bombs.size(), 2, "Blast 4pc detonation should eject 2 delayed cluster bombs")

	await _finish_with_cleanup(h, base_orphans, "demo_crew_blast")


func _test_synergy_zen_spa_and_zen_2pc_4pc(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	# Cross-hero test: Shiba with Lv.1 bd_zen_lotus + zen_spa + zen 2pc/4pc
	var ctx := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		GameState.buddies.clear()
		GameState.add_buddy_level("duck")
		GameState.add_buddy_level("panda")
		arena._sync_buddies_from_state()
		h.assert_true(GameState.has_synergy("zen_spa"), "duck+panda should activate zen_spa synergy")
		h.assert_eq(GameState.get_archetype_tier("zen"), 2, "duck+panda should grant zen 2pc")

		# Lv.1 bd_zen_lotus works on Shiba
		GameState.apply_upgrade_mods({"max_hp": 26.0}, "bd_zen_lotus")
		var e_low := arena._spawn_enemy("alarm", arena.player.position + Vector2(95, 0), 0.5)
		e_low.apply_status("soothe", 1, 5.0)
		var db_before := arena.city_db
		arena.player.hp = arena.player.max_hp - 30.0
		var hp_before := arena.player.hp
		arena._damage_enemy(e_low, 9999.0, Vector2.RIGHT, 80.0, false, 0.0, 0.0, false, false, false)
		h.assert_gt(arena.player.hp, hp_before, "Lv.1 bd_zen_lotus + zen 2pc should heal when killing soothed enemy")
		h.assert_lt(arena.city_db, db_before, "Lv.1 bd_zen_lotus + zen 2pc should lower city_db on soothe kill")

		# Reach zen 4pc and verify Absolute Silence Domain
		GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")
		h.assert_eq(GameState.get_archetype_tier("zen"), 4, "Should reach zen 4pc resonance")
		arena.spawn_enemy_soundwave(arena.player.position + Vector2(90, 0), Vector2.LEFT, 120.0, 10.0, 12.0)
		arena.build_engine._zen_4pc_timer = 0.02
		await h.step_frames(6)
		var enemy_projs_left := 0
		for p in arena._projectiles:
			if is_instance_valid(p) and not p.dead and p.is_enemy:
				enemy_projs_left += 1
		h.assert_eq(enemy_projs_left, 0, "Zen 4pc domain should clear nearby enemy soundwave projectiles")

	await _finish_with_cleanup(h, base_orphans, "zen_spa_zen")


func _test_synergy_full_parade_and_rush(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		GameState.buddies.clear()
		GameState.add_buddy_level("duck")
		GameState.add_buddy_level("bunny")
		GameState.add_buddy_level("fox")
		arena._sync_buddies_from_state()
		h.assert_true(GameState.has_synergy("full_parade"), "3 buddies must activate full_parade synergy")

		# Rush 2pc/4pc + full_parade active skill charge
		GameState.apply_upgrade_mods({"crit_chance": 0.07}, "bd_rush_blade")
		GameState.apply_upgrade_mods({"move_speed": 24.0}, "bd_rush_tempo")
		GameState.apply_upgrade_mods({"skill_cd_mult": -0.12}, "bd_rush_dash")
		GameState.apply_upgrade_mods({"attack_speed": 0.15}, "bd_rush_adrenaline")
		h.assert_eq(GameState.get_archetype_tier("rush"), 4, "Should reach rush 4pc resonance")

		arena.city_db = 75.0
		var tgt := arena._spawn_enemy("coffee", arena.player.position + Vector2(135, 0), 1.0)
		tgt.max_hp = 2000.0
		tgt.hp = 2000.0
		arena.spatial_grid.rebuild(arena._enemies)
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		# Verify differentiated full_parade mechanics: duck lowers dB, bunny spawns carrot_bomb + mark, fox applies shock
		h.assert_lt(arena.city_db, 75.0, "full_parade with duck should lower city_db")
		h.assert_ge(_count_projs(arena, "carrot_bomb"), 1, "full_parade with bunny should spawn carrot_bomb")
		h.assert_true(tgt.has_status("shock"), "full_parade with fox should apply shock")
		h.assert_true(tgt.has_status("mark"), "full_parade with bunny should apply mark")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "full_parade + rush 4pc should record proc damage")

	await _finish_with_cleanup(h, base_orphans, "full_parade_rush")


func _test_duo_fusions_vb_vz(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "hamster", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		# Volt + Blast + Zen >= 2 each -> unlocks volt_blast and volt_zen
		GameState.buddies.clear()
		GameState.buddies["frog"] = 1
		GameState.buddies["bunny"] = 1
		GameState.buddies["duck"] = 1
		arena._sync_buddies_from_state()
		GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
		GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")
		GameState.apply_upgrade_mods({"area_mult": 0.12}, "bd_volt_chain")

		h.assert_true(GameState.has_fusion("volt_blast"), "Should activate volt_blast duo fusion")
		h.assert_true(GameState.has_fusion("volt_zen"), "Should activate volt_zen duo fusion")

		var e1 := arena._spawn_enemy("coffee", arena.player.position + Vector2(120, 0), 1.0)
		var e2 := arena._spawn_enemy("coffee", arena.player.position + Vector2(160, 0), 1.0)
		arena.spatial_grid.rebuild(arena._enemies)

		# Trigger volt_blast
		e1.apply_status("mark", 1, 5.0)
		e1.apply_status("shock", 3, 5.0)
		arena.build_engine._icds.clear()
		arena._damage_enemy(e1, 10.0, Vector2.RIGHT, 30.0, true, 0.0, 0.0, false, false, true, "volt")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "volt_blast fusion must deal proc damage")

		# Trigger volt_zen
		var fus_before := float(GameState.damage_stats.get("fusions", 0.0))
		arena.city_db = 78.0
		e2.apply_status("soothe", 1, 5.0)
		e2.apply_status("shock", 3, 5.0)
		arena.build_engine._icds.clear()
		arena._damage_enemy(e2, 10.0, Vector2.RIGHT, 30.0, true, 0.0, 0.0, false, false, true, "volt")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), fus_before, "volt_zen fusion must deal additional proc damage")
		h.assert_lt(arena.city_db, 78.0, "volt_zen fusion must lower city_db")

		# Verify SaveManager records discovered_fusions
		arena._finish_run(true)
		h.assert_true("volt_blast" in SaveManager.discovered_fusions, "SaveManager should record volt_blast")
		h.assert_true("volt_zen" in SaveManager.discovered_fusions, "SaveManager should record volt_zen")

	await _finish_with_cleanup(h, base_orphans, "duo_fusions_vb_vz")


func _test_duo_fusions_br_zr(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		# Shiba (blast=1) + hedgehog (rush=1) + duck (zen=1) + 1 blast card + 1 rush card + 1 zen card -> >=2 in blast, rush, zen
		GameState.buddies.clear()
		GameState.buddies["hedgehog"] = 1
		GameState.buddies["duck"] = 1
		arena._sync_buddies_from_state()
		GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
		GameState.apply_upgrade_mods({"crit_chance": 0.07}, "bd_rush_blade")
		GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")

		h.assert_true(GameState.has_fusion("blast_rush"), "Should activate blast_rush")
		h.assert_true(GameState.has_fusion("zen_rush"), "Should activate zen_rush")

		var e := arena._spawn_enemy("coffee", arena.player.position + Vector2(95, 0), 1.0)
		arena.spatial_grid.rebuild(arena._enemies)
		arena.city_db = 82.0
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		h.assert_ge(arena.build_engine._delayed_bombs.size(), 3, "blast_rush skill must deploy 3 delayed trail bombs")
		h.assert_true(e.has_status("soothe"), "zen_rush skill must apply soothe")
		h.assert_lt(arena.city_db, 82.0, "zen_rush skill must lower city_db")

		# Detonate trail bombs cleanly over ~1s
		await h.step_seconds(1.1, 180)
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "blast_rush/zen_rush must record fusion damage")

		arena._finish_run(true)
		h.assert_true("blast_rush" in SaveManager.discovered_fusions, "SaveManager should record blast_rush")
		h.assert_true("zen_rush" in SaveManager.discovered_fusions, "SaveManager should record zen_rush")

	await _finish_with_cleanup(h, base_orphans, "duo_fusions_br_zr")


func _test_duo_fusions_vr_bz(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "cat", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		# Cat (rush=1) + fox (volt=1) + bunny (blast=1) + duck (zen=1) + 1 card each -> all 4 archetypes >= 2
		GameState.buddies.clear()
		GameState.buddies["fox"] = 1
		GameState.buddies["bunny"] = 1
		GameState.buddies["duck"] = 1
		arena._sync_buddies_from_state()
		GameState.apply_upgrade_mods({"attack_speed": 0.12}, "bd_volt_claw")
		GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
		GameState.apply_upgrade_mods({"crit_chance": 0.07}, "bd_rush_blade")
		GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")

		h.assert_true(GameState.has_fusion("volt_rush"), "Should activate volt_rush")
		h.assert_true(GameState.has_fusion("blast_zen"), "Should activate blast_zen")

		var e1 := arena._spawn_enemy("coffee", arena.player.position + Vector2(110, 0), 1.0)
		arena.spatial_grid.rebuild(arena._enemies)

		# Trigger volt_rush via active skill -> CD refund 0.65s
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		h.assert_lt(arena.player.skill_cooldown, arena.player.skill_max_cooldown - 0.5, "volt_rush must refund 0.65s active skill CD")

		# Spawn e2 after volt_rush so it survives to test blast_zen via marked + soothed enemy
		var e2 := arena._spawn_enemy("coffee", arena.player.position + Vector2(160, 0), 1.0)
		e2.max_hp = 2000.0
		e2.hp = 2000.0
		arena.spatial_grid.rebuild(arena._enemies)
		var fus_before := float(GameState.damage_stats.get("fusions", 0.0))
		arena.city_db = 82.0
		e2.apply_status("soothe", 1, 5.0)
		e2.apply_status("mark", 1, 5.0)
		arena.build_engine._icds.clear()
		arena._damage_enemy(e2, 8.0, Vector2.RIGHT, 20.0, false, 0.0, 0.0, false, false, false)
		arena._damage_enemy(e2, 8.0, Vector2.RIGHT, 20.0, false, 0.0, 0.0, false, false, false)
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), fus_before, "blast_zen must record fusion proc damage")
		h.assert_lt(arena.city_db, 82.0, "blast_zen must lower city_db")

		arena._finish_run(true)
		h.assert_true("volt_rush" in SaveManager.discovered_fusions, "SaveManager should record volt_rush")
		h.assert_true("blast_zen" in SaveManager.discovered_fusions, "SaveManager should record blast_zen")

	await _finish_with_cleanup(h, base_orphans, "duo_fusions_vr_bz")


func _test_curses_and_shrine_pair(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)

		# 1. curse_loud_pride negative db_resist must NOT clamp to >= 0
		GameState.apply_upgrade_mods({"crit_chance": 0.14, "rage_gain": 0.35, "damage": 0.16, "db_resist": -0.25}, "curse_loud_pride")
		var st := GameState.get_stats()
		h.assert_lt(float(st["db_resist"]), 0.0, "curse_loud_pride must make db_resist negative (< 0.0)")
		var db0 := arena.city_db
		arena.raise_city_db(10.0)
		h.assert_gt(arena.city_db - db0, 11.0, "Negative db_resist must amplify city_db increase (> 10.0)")

		# 2. curse_blood_dash non-lethal HP cost
		GameState.apply_upgrade_mods({"skill_cd_mult": -0.30, "damage": 0.18}, "curse_blood_dash")
		arena.player.hp = 10.0
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		h.assert_near(arena.player.hp, 4.0, 0.1, "curse_blood_dash should deduct 6 HP when HP > 7")
		arena.player.shiba_roll_timer = 0.0
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		h.assert_ge(arena.player.hp, 1.0, "curse_blood_dash must never kill player (non-lethal)")

		# 3. curse_coin_greed & curse_lone_wolf tradeoffs
		GameState.apply_upgrade_mods({"coin_mult": 0.55, "xp_mult": 0.18, "pickup_range": 36.0, "armor": -2.2}, "curse_coin_greed")
		GameState.apply_upgrade_mods({"damage": 0.28, "attack_speed": 0.16, "skill_cd_mult": -0.14, "buddy_haste": -0.32}, "curse_lone_wolf")
		var gained := GameState.add_coins(10)
		h.assert_ge(gained, 15, "curse_coin_greed should boost coin gain")
		h.assert_lt(float(GameState.get_stats()["buddy_haste"]), 1.0, "curse_lone_wolf should trade off buddy_haste < 1.0")

		# 4. Risk Shrine contract guard (honest failure if M2 roll_shrine_offers/roll_curse_choices missing)
		var has_shrine_offers := GameState.has_method("roll_shrine_offers")
		var has_curse_choices := GameState.has_method("roll_curse_choices")
		h.assert_true(has_shrine_offers, "GameState must implement roll_shrine_offers() for StreetShrine")
		h.assert_true(has_curse_choices, "GameState must implement roll_curse_choices() for StreetShrine")
		if has_shrine_offers and has_curse_choices:
			var offers: Array = GameState.call("roll_shrine_offers", arena.player.hp, arena.player.max_hp, GameState.quiet_coins)
			h.assert_ge(offers.size(), 1, "roll_shrine_offers should return offers")
			var curses: Array = GameState.call("roll_curse_choices", 3)
			h.assert_ge(curses.size(), 1, "roll_curse_choices should return curse choices")

	await _finish_with_cleanup(h, base_orphans, "curses_and_shrine")


func _test_modes_x_ascensions(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var main := await h.boot_main()
	if h.assert_true(is_instance_valid(main), "Main should boot"):
		# Check combined difficulty bounds across modes × ascensions (0, 1, 3, 5)
		var prev_hp := 0.0
		for mode_id in ["normal", "hard", "endless"]:
			prev_hp = 0.0
			for asc in [0, 1, 3, 5]:
				GameState.game_mode = mode_id
				GameState.ascension_level = asc
				var mults := GameState.get_combined_difficulty_mults()
				var hp_m := float(mults["enemy_hp_mult"])
				var spd_m := float(mults["enemy_spd_mult"])
				var twr_m := float(mults["tower_hp_mult"])
				var sf_m := float(mults["sf_mult"])
				h.assert_ge(hp_m, 1.0, "%s asc %d enemy_hp_mult >= 1.0" % [mode_id, asc])
				h.assert_le(hp_m, 2.05, "%s asc %d enemy_hp_mult <= 2.05" % [mode_id, asc])
				h.assert_ge(spd_m, 1.0, "%s asc %d enemy_spd_mult >= 1.0" % [mode_id, asc])
				h.assert_le(spd_m, 1.28, "%s asc %d enemy_spd_mult <= 1.28" % [mode_id, asc])
				h.assert_le(twr_m, 1.80, "%s asc %d tower_hp_mult <= 1.80" % [mode_id, asc])
				h.assert_le(sf_m, 2.80, "%s asc %d sf_mult <= 2.80" % [mode_id, asc])
				h.assert_ge(hp_m, prev_hp, "%s asc %d enemy_hp_mult monotonic" % [mode_id, asc])
				prev_hp = hp_m

		# Sequential Ascension 0 -> 1 unlock
		h.assert_eq(SaveManager.max_ascension_unlocked, 0, "Clean save starts at max_ascension_unlocked == 0")
		var res := SaveManager.record_run_result({"is_victory": true, "animal_id": "shiba", "game_mode": "normal", "ascension": 0, "quiet_coins": 10})
		h.assert_true(bool(res.get("ascension_unlocked", false)), "Winning Lv.0 should unlock Lv.1")
		h.assert_eq(SaveManager.max_ascension_unlocked, 1, "max_ascension_unlocked should advance 0 -> 1")

	# Launch endless mode via UI and verify loop escalation without ending
	var ctx := await _launch_arena_from_title(h, "cat", "endless", "default", 1)
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		h.assert_eq(GameState.game_mode, "endless", "Mode should be endless")
		h.assert_eq(GameState.ascension_level, 1, "Ascension should be 1")
		arena._spawn_final_boss()
		h.assert_true(is_instance_valid(arena._boss_ref), "Endless should spawn boss")
		arena._boss_ref.dead = true
		await h.step_frames(3)
		h.assert_eq(GameState.endless_loops, 1, "Killing boss in endless must increment endless_loops without ending run")
		h.assert_false(arena.is_run_ended(), "Endless run must continue after boss defeat")

	await _finish_with_cleanup(h, base_orphans, "modes_x_ascensions")


func _test_aim_auto_vs_manual_mouse(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	# Pair 1: Auto Aim fires when enemy is in range
	var ctx1 := await _launch_arena_from_title(h, "hamster", "normal", "default")
	if not ctx1.is_empty():
		var arena1: BattleArena = ctx1["arena"]
		_disable_drafts_for_combat(arena1)
		GameState.manual_aim = false
		arena1._spawn_enemy("coffee", arena1.player.position + Vector2(180, 0), 1.0)
		arena1.spatial_grid.rebuild(arena1._enemies)
		arena1.player.primary_cd = 0.02
		await h.step_frames(8)
		h.assert_gt(arena1.player.primary_combo_step, 0, "Auto aim should fire primary when enemy is in range")

	# Pair 2: Manual Aim — zero idle auto-fire, LMB fires toward mouse, skill aims toward mouse while moving
	var ctx2 := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx2.is_empty():
		var arena2: BattleArena = ctx2["arena"]
		_disable_drafts_for_combat(arena2)
		GameState.manual_aim = true
		arena2._sync_aim_button()

		# Clear opening enemies, spawn close coffee enemy in range without pressing LMB or R-stick
		for e in arena2._enemies:
			if is_instance_valid(e):
				e.dead = true
		await h.step_frames(2)
		arena2._spawn_enemy("coffee", arena2.player.position + Vector2(140, 0), 1.0)
		arena2.spatial_grid.rebuild(arena2._enemies)
		arena2.player.primary_cd = 0.0
		var step_before := arena2.player.primary_combo_step
		await h.step_frames(15)
		h.assert_eq(arena2.player.primary_combo_step, step_before, "Manual Aim must NOT auto-fire when LMB unpressed and R-stick centered")

		# Holding LMB toward mouse target must fire primary in Manual Aim
		h.send_mouse_move(Vector2(200.0, 360.0))
		await h.step_frames(1)
		arena2.player.primary_cd = 0.0
		var lmb_step_before := arena2.player.primary_combo_step
		h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(200.0, 360.0), true)
		await h.step_frames(6)
		h.send_mouse_button(MOUSE_BUTTON_LEFT, Vector2(200.0, 360.0), false)
		await h.step_frames(1)
		h.assert_gt(arena2.player.primary_combo_step, lmb_step_before, "Holding LMB in Manual Aim must fire primary toward mouse")

		# Contract: PlayerAnimal.get_aim_direction()
		if h.assert_true(arena2.player.has_method("get_aim_direction"), "PlayerAnimal must expose get_aim_direction()"):
			h.send_mouse_move(Vector2(200.0, 360.0)) # Left of center (640, 360)
			await h.step_frames(2)
			var aim_v: Vector2 = arena2.player.call("get_aim_direction")
			h.assert_lt(aim_v.x, -0.5, "get_aim_direction() should point left toward mouse cursor")

		# Active skill aims toward mouse even while moving right!
		h.send_mouse_move(Vector2(140.0, 360.0)) # Left of player
		h.send_action(&"move_right", true)
		await h.step_frames(4)
		arena2.player.skill_cooldown = 0.0
		arena2.player.trigger_active_skill(arena2)
		h.send_action(&"move_right", false)
		await h.step_frames(1)
		h.assert_lt(arena2.player.shiba_roll_dir.x, -0.3, "In Manual Aim, active skill must aim toward cursor even while moving right")

	await _finish_with_cleanup(h, base_orphans, "aim_auto_vs_manual_mouse")


func _test_aim_manual_multi_joypad_and_reticle(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "hamster", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)
		GameState.manual_aim = true
		arena._sync_aim_button()

		# Stop background spawns & clear opening enemies
		arena.swarm_director.spawn_timer = 999.0
		arena.swarm_director.surge_timer = 999.0
		arena._prop_populate_timer = 999.0
		for e in arena._enemies:
			if is_instance_valid(e):
				e.dead = true
		await h.step_frames(2)

		# Device 0 R-stick below deadzone (0.20 <= 0.25) must NOT fire even with an enemy in range
		var dz_tgt := arena._spawn_enemy("drill", arena.player.position + Vector2(200, 0), 5.0, false)
		dz_tgt.hp = 5000.0
		dz_tgt.move_speed = 0.0
		arena.spatial_grid.rebuild(arena._enemies)
		h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.20, 0)
		h.send_joy_axis(JOY_AXIS_RIGHT_Y, 0.0, 0)
		arena.player.primary_cd = 0.0
		var before_step := arena.player.primary_combo_step
		await h.step_frames(10)
		h.assert_eq(arena.player.primary_combo_step, before_step, "R-stick <= 0.25 deadzone must not fire")
		h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.0, 0)
		await h.step_frames(1)

		# Clear all enemies AND mark all breakable props within 500px destroyed so has_target == false
		for e in arena._enemies:
			if is_instance_valid(e):
				e.dead = true
		for pr in arena._props:
			if is_instance_valid(pr) and pr.prop_type in ["box", "hydrant", "noise_tower"] and pr.position.distance_to(arena.player.position) <= 500.0:
				pr.destroyed = true
		await h.step_frames(2)
		arena.spatial_grid.rebuild(arena._enemies)
		h.assert_eq(arena.find_nearest_enemy(arena.player.position, 490.0), null, "No enemy in range before Device 1 R-stick test")
		h.assert_eq(arena.find_nearest_breakable_prop(arena.player.position, 320.0), null, "No breakable prop in range before Device 1 R-stick test")

		# Device 1 R-stick (> 0.25) must work for multi-joypad / Steam Deck setups
		arena.player.primary_cd = 99.0
		h.send_joy_axis(JOY_AXIS_RIGHT_X, 0.0, 1)
		h.send_joy_axis(JOY_AXIS_RIGHT_Y, -0.95, 1)
		await h.step_frames(4)
		if h.assert_true(arena.player.has_method("get_aim_direction"), "PlayerAnimal must expose get_aim_direction() for multi-joypad R-stick"):
			var aim1: Vector2 = arena.player.call("get_aim_direction")
			h.assert_lt(aim1.y, -0.7, "Device 1 R-stick upward must orient get_aim_direction().y < -0.7")
		var step_before_dev1 := arena.player.primary_combo_step
		arena.player.primary_cd = 0.0
		await h.step_frames(6)
		h.assert_gt(arena.player.primary_combo_step, step_before_dev1, "Device 1 R-stick > 0.25 must fire primary in Manual Aim")
		h.send_joy_axis(JOY_AXIS_RIGHT_Y, 0.0, 1)
		await h.step_frames(1)

		# Verify manual reticle actually emits quads when open, and is suppressed across Shop / Draft / Pause modals
		h.send_mouse_move(Vector2(200.0, 360.0))
		await h.step_frames(1)
		var quads_open_manual := _measure_world_pass_quads(arena)
		GameState.manual_aim = false
		var quads_open_auto := _measure_world_pass_quads(arena)
		GameState.manual_aim = true
		h.assert_ge(quads_open_manual, quads_open_auto + 7, "Manual Aim must emit crosshair quads in draw_world_pass when no modal is open")

		# 1. StreetShopModal (mouse cursor + active R-stick so both paths must suppress reticle)
		arena._open_street_shop(1, false)
		h.send_joy_axis(JOY_AXIS_RIGHT_Y, -0.95, 1)
		await h.step_frames(2)
		h.assert_true(arena._shop_open, "StreetShopModal should be open")
		var quads_shop_manual := _measure_world_pass_quads(arena)
		GameState.manual_aim = false
		var quads_shop_auto := _measure_world_pass_quads(arena)
		GameState.manual_aim = true
		h.assert_eq(quads_shop_manual, quads_shop_auto, "Manual reticle must emit 0 quads while StreetShopModal is open")
		h.send_joy_axis(JOY_AXIS_RIGHT_Y, 0.0, 1)
		if arena._shop_modal != null:
			arena._shop_modal.close_shop(true)
		await h.step_frames(2)

		# 2. DraftModal
		arena._open_draft_overlay(false)
		await h.step_frames(2)
		h.assert_true(arena._draft_open, "DraftModal should be open")
		var quads_draft_manual := _measure_world_pass_quads(arena)
		GameState.manual_aim = false
		var quads_draft_auto := _measure_world_pass_quads(arena)
		GameState.manual_aim = true
		h.assert_eq(quads_draft_manual, quads_draft_auto, "Manual reticle must emit 0 quads while DraftModal is open")
		arena._draft_open = false
		if arena._draft_modal != null:
			arena._draft_modal.close_draft()
		await h.step_frames(2)

		# 3. PauseModal
		arena._toggle_pause()
		await h.step_frames(2)
		h.assert_true(arena._paused, "PauseModal should be open")
		var quads_pause_manual := _measure_world_pass_quads(arena)
		GameState.manual_aim = false
		var quads_pause_auto := _measure_world_pass_quads(arena)
		GameState.manual_aim = true
		h.assert_eq(quads_pause_manual, quads_pause_auto, "Manual reticle must emit 0 quads while PauseModal is open")
		arena._toggle_pause()
		await h.step_frames(2)

	await _finish_with_cleanup(h, base_orphans, "aim_multi_joypad_reticle")


func _test_tower_shield_paths_x_biome(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)

		# Path 1: Vehicle kick breaks shield + deals ~35% HP
		var t1 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(220, 0))
		h.assert_true(t1.shield_active, "Fresh noise_tower should have shield_active")
		var bike := arena._spawn_prop("bike", arena.player.position + Vector2(120, 0))
		arena._launch_vehicle_prop(bike, Vector2.RIGHT, 1.0)
		await h.step_seconds(0.45, 90)
		h.assert_false(t1.shield_active, "Bike kick should shatter tower shield")
		h.assert_le(t1.hp, t1.max_hp * 0.70, "Bike kick should blast >= 30% tower max HP")

		# Path 2: City dB <= 50 Silence within 540px breaks shield
		var t2 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(0, 220))
		arena.city_db = 48.0
		arena._step_city_db(0.05)
		h.assert_false(t2.shield_active, "city_db <= 50 within 540px should shatter tower shield")

		# Path 3: Guarded Elite kill breaks shield
		var t3 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(-220, 0))
		var guard := arena._spawn_enemy("alarm", t3.position + Vector2(60, 0), 1.0, true)
		guard.guarded_tower = t3
		arena._damage_enemy(guard, 99999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0)
		h.assert_false(t3.shield_active, "Killing guarded Elite must shatter linked tower shield")

		# Biome hysteresis across 1650px ± 50px
		var b := BalanceConfig.get_biome_with_hysteresis(Vector2(1660, 0), 0)
		h.assert_eq(b, 1, "Crossing 1650px outward enters biome 1")
		b = BalanceConfig.get_biome_with_hysteresis(Vector2(1610, 0), b)
		h.assert_eq(b, 1, "Retreating 40px inside 1650px must hold biome 1 via 150px hysteresis")
		b = BalanceConfig.get_biome_with_hysteresis(Vector2(1490, 0), b)
		h.assert_eq(b, 0, "Retreating past 1500px (1650-150) returns to biome 0")

	await _finish_with_cleanup(h, base_orphans, "tower_shield_x_biome")


func _test_boss_suppression_x_variants(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena_from_title(h, "cat", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_disable_drafts_for_combat(arena)

		# 1. Mid-Boss suppresses regular SwarmDirector packs/surges
		arena._spawn_mid_boss(arena.player.position, "boss_crane")
		h.assert_true(is_instance_valid(arena._mid_boss_ref), "boss_crane Mid-Boss should spawn")
		h.assert_true(arena.is_boss_encounter_active(), "Boss encounter active during Mid-Boss")
		h.assert_true(arena.is_swarm_suppressed(), "Swarm must be suppressed during Mid-Boss")
		var count_before := arena._enemies.size()
		arena.swarm_director.spawn_timer = 0.0
		arena.swarm_director.surge_timer = 0.0
		arena.swarm_director.step(0.05, arena)
		h.assert_eq(arena._enemies.size(), count_before, "SwarmDirector must spawn 0 regular packs/surges while Mid-Boss is active")

		# Clear mid-boss & verify suppression clears
		arena._mid_boss_ref.dead = true
		await h.step_frames(2)
		h.assert_false(arena.is_swarm_suppressed(), "Swarm suppression clears after Mid-Boss dies")

		# 2. Final Boss spawns cleanly (no SaveManager.total_runs crash) and suppresses swarm
		arena._spawn_final_boss()
		h.assert_true(is_instance_valid(arena._boss_ref), "Final Boss should spawn cleanly without total_runs crash")
		h.assert_true(arena.is_swarm_suppressed(), "Swarm must be suppressed during Final Boss")
		var f_count := arena._enemies.size()
		arena.swarm_director.spawn_timer = 0.0
		arena.swarm_director.surge_timer = 0.0
		arena.swarm_director.step(0.05, arena)
		h.assert_eq(arena._enemies.size(), f_count, "SwarmDirector must spawn 0 regular packs/surges during Final Boss")

	await _finish_with_cleanup(h, base_orphans, "boss_suppression_variants")


func _test_shop_dedup_with_locked_items(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var main := await h.boot_main()
	if h.assert_true(is_instance_valid(main), "Main should boot"):
		GameState.start_new_run("shiba", "normal")
		GameState.quiet_coins = 500
		for act_i in [1, 2, 3]:
			var inv := GameState.roll_shop_inventory(act_i)
			h.assert_eq(inv.size(), 4, "Act %d shop should have 4 slots" % act_i)
			var seen: Dictionary = {}
			for it in inv:
				var iid := String((it as Dictionary).get("id", ""))
				h.assert_false(seen.has(iid), "Act %d shop slot id '%s' must be unique" % [act_i, iid])
				seen[iid] = true
			# Lock slot C & D (indices 2 and 3) across Act transition
			if inv.size() >= 4:
				(inv[2] as Dictionary)["locked"] = true
				(inv[3] as Dictionary)["locked"] = true
				GameState.save_locked_shop_items(inv)
				var next_inv := GameState.roll_shop_inventory(mini(3, act_i + 1))
				h.assert_eq(next_inv.size(), 4, "Next roll with 2 locked items should still have 4 slots")
				var next_seen: Dictionary = {}
				for nit in next_inv:
					var nid := String((nit as Dictionary).get("id", ""))
					h.assert_false(next_seen.has(nid), "Locked carry-over id '%s' must never duplicate across Slots A-D" % nid)
					next_seen[nid] = true
				GameState.shop_locked_items.clear()

	await _finish_with_cleanup(h, base_orphans, "shop_dedup_locked")
