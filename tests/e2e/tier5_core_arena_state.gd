extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 5


func get_module_name() -> String:
	return "tier5_core_arena_state"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	runner.add_test(5, "F4", "t5_shop_carryover_and_caps", _wrap("_test_shop_carryover_and_caps"))
	runner.add_test(5, "F3", "t5_projectile_ricochet_and_expiry", _wrap("_test_projectile_ricochet_and_expiry"))
	runner.add_test(5, "F6", "t5_spatial_prop_edge_races", _wrap("_test_spatial_prop_edge_races"))
	runner.add_test(5, "F8", "t5_save_recovery_and_mults", _wrap("_test_save_recovery_and_mults"))
	runner.add_test(5, "F5", "t5_build_engine_and_draft_races", _wrap("_test_build_engine_and_draft_races"))
	runner.add_test(5, "F7", "t5_pickup_saturation", _wrap("_test_pickup_saturation"))
	runner.add_test(5, "F2", "t5_player_state_interrupts", _wrap("_test_player_state_interrupts"))
	runner.add_test(5, "F6", "t5_enemy_boss_endless_rotation", _wrap("_test_enemy_boss_endless_rotation"))
	runner.add_test(5, "F10", "t5_audio_state_idempotency", _wrap("_test_audio_state_idempotency"))
	runner.add_test(5, "F4", "t5_same_van_reentry_validation", _wrap("_test_same_van_reentry_validation"))
	runner.add_test(5, "F2", "t5_hero_evolutions_gameplay", _wrap("_test_hero_evolutions_gameplay"))
	runner.add_test(5, "F6", "t5_world_ground_tiles_bounds_and_draw", _wrap("_test_world_ground_tiles_bounds_and_draw"))


# --- Helpers ---

func _finish_with_cleanup(h: E2EHarnessClass, base_orphans: int, label: String) -> void:
	var cleanup := await h.cleanup_mounted()
	h.assert_le(int(cleanup.get("orphan_nodes", 0)), base_orphans, "%s must introduce 0 orphan nodes" % label)


func _launch_arena(h: E2EHarnessClass, hero_id: String = "shiba", mode_id: String = "normal", loadout_id: String = "default") -> Dictionary:
	var main := await h.boot_main()
	if not h.assert_true(is_instance_valid(main), "Main should boot"):
		return {}
	h.assert_true(await h.click_button_by_text(main, "开始暴走"), "Should click Play on TitleScreen")
	await h.step_frames(3)
	var selects := h.find_nodes_by_class(main, "TitleSelectScreen")
	if not h.assert_eq(selects.size(), 1, "TitleSelectScreen should mount"):
		return {}
	var hero_idx := DataCatalog.ANIMAL_ORDER.find(hero_id)
	if hero_idx >= 0:
		await h.tap_key(KEY_1 + hero_idx, 1)
		await h.step_frames(1)
	if loadout_id == "alt":
		SaveManager.try_unlock_achievement("first_tower")
		SaveManager.set_hero_loadout(hero_id, "alt")
		GameState.loadout_id = "alt"
	if mode_id == "hard":
		h.assert_true(await h.click_button_by_text(main, "暴走狂飙"), "Select hard mode")
	elif mode_id == "endless":
		h.assert_true(await h.click_button_by_text(main, "无尽大暴走"), "Select endless mode")
	else:
		h.assert_true(await h.click_button_by_text(main, "舒适逃离"), "Select normal mode")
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


func _clear_arena_enemies(arena: BattleArena) -> void:
	for e in arena._enemies:
		if is_instance_valid(e):
			e.dead = true
	arena._step_enemies(0.016)
	arena.spatial_grid.rebuild(arena._enemies)


func _find_upgrade(up_id: String) -> Dictionary:
	for up in DataCatalog.HERO_UPGRADES:
		if String(up["id"]) == up_id:
			return up
	return {}


# --- 1. Bug 1: Shop Carry-Over Buddy & Upgrade Rank Caps ---

func _test_shop_carryover_and_caps(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		# Setup 2/3 buddies (hedgehog + bunny), plus rank 2/3 bd_volt_claw
		GameState.buddies.clear()
		GameState.buddies["hedgehog"] = 1
		GameState.buddies["bunny"] = 1
		arena._sync_buddies_from_state()
		var base_volt_claw := _find_upgrade("bd_volt_claw")
		GameState.apply_upgrade_mods(base_volt_claw["mods"], "bd_volt_claw")
		GameState.apply_upgrade_mods(base_volt_claw["mods"], "bd_volt_claw")
		h.assert_eq(GameState.get_upgrade_rank("bd_volt_claw"), 2, "bd_volt_claw should be rank 2")

		# Carry over locked unowned buddy ("fox") AND locked rank-2 upgrade ("bd_volt_claw")
		GameState.shop_locked_items = [
			{"slot_type": "buddy", "id": "fox", "title": "狐狸", "cost": 22, "locked": true, "sold": false, "color": Color("#FFB703")},
			{"slot_type": "upgrade", "id": "bd_volt_claw", "title": "雷电爪", "mods": base_volt_claw["mods"], "cost": 24, "locked": true, "sold": false, "color": Color("#7CC6FE")},
		]
		# Now fill squad to 3/3 with "frog" and max bd_volt_claw to rank 3 BEFORE Act 2 shop rolls
		GameState.add_buddy_level("frog")
		GameState.apply_upgrade_mods(base_volt_claw["mods"], "bd_volt_claw")
		h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Squad is now at 3/3")
		h.assert_eq(GameState.get_upgrade_rank("bd_volt_claw"), 3, "bd_volt_claw is now max rank 3")

		var inv := GameState.roll_shop_inventory(2)
		var has_fox := false
		var has_claw := false
		for it in inv:
			var iid := String((it as Dictionary).get("id", ""))
			if iid == "fox":
				has_fox = true
			elif iid == "bd_volt_claw":
				has_claw = true
		h.assert_false(has_fox, "Invalidated locked unowned buddy 'fox' must be dropped when squad is 3/3")
		h.assert_false(has_claw, "Invalidated locked upgrade 'bd_volt_claw' must be dropped at max_rank")

		# Direct API cap enforcement checks
		var res_fox := GameState.add_buddy_level("fox")
		h.assert_eq(res_fox, 0, "add_buddy_level must refuse new buddy when squad >= MAX_SQUAD_BUDDIES")
		h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Squad size must stay capped at 3")

		var aspd_before := float(GameState.get_stats()["attack_speed"])
		GameState.apply_upgrade_mods(base_volt_claw["mods"], "bd_volt_claw")
		var aspd_after := float(GameState.get_stats()["attack_speed"])
		h.assert_near(aspd_after, aspd_before, 0.0001, "apply_upgrade_mods must not stack stats past max_rank")

		# Shop item purchase path must also guard against stale items
		arena._on_shop_item_purchased({"slot_type": "buddy", "id": "panda"})
		h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Shop purchase must not exceed MAX_SQUAD_BUDDIES")
		arena._on_shop_item_purchased({"slot_type": "upgrade", "id": "bd_volt_claw", "mods": base_volt_claw["mods"]})
		h.assert_near(float(GameState.get_stats()["attack_speed"]), aspd_before, 0.0001, "Shop upgrade purchase must not stack past max_rank")

	await _finish_with_cleanup(h, base_orphans, "t5_shop_carryover_and_caps")


# --- 2. Bugs 2 & 3: Projectile Ricochet Lone-Target Pierce & Expiry Collision ---

func _test_projectile_ricochet_and_expiry(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "hamster", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_clear_arena_enemies(arena)
		GameState.unlock_evolution("evo_hamster_ricochet")

		# 2A: evo_hamster_ricochet seed (pierce=2, bounces_left=1) vs lone enemy + distant aligned 2nd enemy (>340px bounce range)
		var e1 := arena._spawn_enemy("drill", Vector2(200.0, 0.0), 1.0)
		e1.hp = 5000.0
		e1.max_hp = 5000.0
		e1.move_speed = 0.0
		var e2 := arena._spawn_enemy("drill", Vector2(620.0, 0.0), 1.0)
		e2.hp = 5000.0
		e2.max_hp = 5000.0
		e2.move_speed = 0.0
		arena.spatial_grid.rebuild(arena._enemies)

		var seed_p := arena._acquire_projectile()
		seed_p.setup_player_proj("seed", Vector2(180.0, 0.0), Vector2.RIGHT, 800.0, 20.0, 0.0, false, 900.0, 2, 0.0, arena.player, 1)
		arena._step_projectiles(0.025)
		h.assert_lt(e1.hp, 5000.0, "Ricochet seed should hit e1")
		h.assert_false(seed_p.dead, "Ricochet seed with pierce=2 must survive when bounce target is null")
		h.assert_eq(seed_p.pierce, 1, "Ricochet seed pierce should decrement 2 -> 1")
		h.assert_eq(seed_p.bounces_left, 0, "Ricochet seed bounces_left should decrement 1 -> 0")

		# 2B: volt_dart (pierce=3, bounces_left=1) vs lone enemy
		var dart := arena._acquire_projectile()
		dart.setup_player_proj("volt_dart", Vector2(180.0, 0.0), Vector2.RIGHT, 800.0, 40.0, 0.0, false, 900.0, 3, 0.0, arena.player, 1)
		arena._step_projectiles(0.025)
		h.assert_false(dart.dead, "volt_dart with pierce=3 must survive when bounce target is null")
		h.assert_eq(dart.pierce, 2, "volt_dart pierce should decrement 3 -> 2")

		# 2C: Expired projectile (life <= delta) must NOT deal collision damage on expiry frame
		var hp_before_exp := e1.hp
		var exp_p := arena._acquire_projectile()
		exp_p.setup_player_proj("seed", Vector2(195.0, 0.0), Vector2.RIGHT, 200.0, 50.0, 0.0, false, 900.0, 1)
		exp_p.life = 0.01
		arena._step_projectiles(0.02)
		h.assert_true(exp_p.dead, "Expired projectile must be marked dead")
		h.assert_near(e1.hp, hp_before_exp, 0.01, "Expired projectile (life <= delta) must deal 0 damage on expiry frame")

		# 2D: fish_boomerang return phase + release_to_pool() reset of bounces_left & hit_ids
		var boom := arena._acquire_projectile()
		boom.setup_player_proj("fish_boomerang", Vector2(300.0, 0.0), Vector2.RIGHT, 500.0, 30.0, 0.0, false, 500.0, 99, 0.0, arena.player, 2)
		boom.hit_ids[e1.get_instance_id()] = true
		boom.life = boom.max_life * 0.50
		boom.step_move(0.10)
		h.assert_true(boom._returning, "fish_boomerang should enter return phase past 42% max_life")
		h.assert_eq(boom.hit_ids.size(), 0, "fish_boomerang return transition clears hit_ids for return hits")
		boom.bounces_left = 3
		boom.hit_ids[999] = true
		arena._release_projectile(boom)
		h.assert_true(boom.dead, "release_to_pool marks projectile dead")
		h.assert_eq(boom.hit_ids.size(), 0, "release_to_pool clears hit_ids")
		var recycled := arena._acquire_projectile()
		recycled.setup_player_proj("seed", Vector2.ZERO, Vector2.RIGHT, 400.0, 10.0, 0.0, false, 400.0, 1)
		h.assert_eq(recycled.bounces_left, 0, "Re-acquired projectile resets bounces_left to 0")
		h.assert_eq(recycled.hit_ids.size(), 0, "Re-acquired projectile has clean hit_ids")

	await _finish_with_cleanup(h, base_orphans, "t5_projectile_ricochet_and_expiry")


# --- 3. Bugs 4, 5, 6: SpatialGrid / Planter / Onsen Pool Edge Races ---

func _test_spatial_prop_edge_races(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "capybara", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_clear_arena_enemies(arena)
		arena.player.position = Vector2(2000.0, 0.0)
		arena.player.last_move_dir = Vector2.RIGHT

		# 3A (Bug 4): Planter at (2600, 0) + enemy placed far away (>1650px) recycled into planter OR guardian relocated OR knockback >130px
		var planter := arena._spawn_prop("planter", Vector2(2600.0, 0.0))
		var e_kb := arena._spawn_enemy("drill", Vector2(2800.0, 0.0), 1.0)
		e_kb.hp = 5000.0
		e_kb.max_hp = 5000.0
		e_kb.move_speed = 0.0
		e_kb.knockback_vel = Vector2(-10000.0, 0.0) # moves ~200px across 128px cell boundary into planter center in 1 frame
		arena.spatial_grid.rebuild(arena._enemies)
		arena._process(0.02)
		var min_sep := e_kb.radius + planter.radius - 2.0
		var dist_kb := e_kb.position.distance_to(planter.position)
		h.assert_ge(dist_kb, min_sep - 0.1, "High-knockback enemy crossing 128px cell boundary must separate from planter")

		# Guardian relocation onto planter followed by _enforce_planter_enemy_separation()
		var e_guard := arena._spawn_enemy("drill", Vector2(4000.0, 0.0), 1.0)
		e_guard.hp = 5000.0
		e_guard.max_hp = 5000.0
		e_guard.move_speed = 0.0
		arena.spatial_grid.rebuild(arena._enemies)
		e_guard.position = planter.position + Vector2(5.0, 0.0)
		arena._enforce_planter_enemy_separation()
		h.assert_ge(e_guard.position.distance_to(planter.position), e_guard.radius + planter.radius - 2.1, "Relocated enemy must separate even with stale grid before call")

		# 3B (Bug 5): Exact-center player-planter overlap (dist_p == 0.0) pushes player out cleanly
		arena.player.spring_air_timer = 0.0
		arena.player.position = planter.position
		arena.player.last_move_dir = Vector2.UP
		arena._step_props(0.016)
		var p_dist := arena.player.position.distance_to(planter.position)
		h.assert_ge(p_dist, arena.player.radius + planter.radius - 2.1, "Exact-center player-planter overlap must push player out")

		# 3C (Bug 6): Un-versioned _active_onsen_ref pool aliasing
		for pr in arena._props:
			if is_instance_valid(pr):
				pr.destroyed = true
		arena._step_props(0.016)
		arena._prop_pool.clear()
		arena.spawn_onsen(Vector2(2100.0, 0.0))
		var first_onsen := arena._active_onsen_ref
		h.assert_true(is_instance_valid(first_onsen), "First onsen spawned")
		first_onsen.destroyed = true
		# Compact & release first_onsen to _prop_pool
		arena._step_props(0.016)
		# Immediately pop reused instance from _prop_pool as a "box" BEFORE any further rebuild
		var reused_box := arena._spawn_prop("box", Vector2(2200.0, 0.0))
		# Spawn a new onsen; reused_box MUST NOT be destroyed!
		arena.spawn_onsen(Vector2(2150.0, 0.0))
		h.assert_false(reused_box.destroyed, "Reused pooled box must NOT be destroyed by stale _active_onsen_ref")

		# 3D: Large prop / boss_subway spatial check (prop_grid query_props_radius with supply_van/extraction_gate radius > MAX_PROP_RADIUS=56)
		var gate := arena._spawn_prop("extraction_gate", Vector2(3000.0, 0.0))
		var g_hits: Array[ArenaProp] = []
		arena.prop_grid.query_props_radius(Vector2(3000.0 + gate.radius + 10.0, 0.0), 15.0, g_hits, true)
		h.assert_true(gate in g_hits, "prop_grid should query large special props cleanly")

	await _finish_with_cleanup(h, base_orphans, "t5_spatial_prop_edge_races")


# --- 4. Bugs 7 & 8: SaveManager Sparse Load, Missing Dir, Endless sf_mult & History Caps ---

func _test_save_recovery_and_mults(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var orig_save_path := SaveManager.save_path

	# 4A (Bug 7): GameState.get_combined_difficulty_mults()["sf_mult"] == SaveManager.record_run_result() payout ratio across all modes × ascensions
	for mode_id in ["normal", "hard", "endless"]:
		for asc in range(6):
			h.reset_clean_save()
			GameState.game_mode = mode_id
			GameState.ascension_level = asc
			var expected_mult := float(GameState.get_combined_difficulty_mults()["sf_mult"])
			# 60 kills -> 10 base SF -> round(10 * sf_mult)
			var res := SaveManager.record_run_result({
				"is_victory": false,
				"animal_id": "shiba",
				"game_mode": mode_id,
				"ascension": asc,
				"kills": 60,
			})
			var actual_sf := int(res.get("run_earned", 0))
			var expected_sf := int(round(10.0 * expected_mult))
			h.assert_eq(actual_sf, expected_sf, "Mode=%s Asc=%d sf_mult parity (expected=%d, got=%d)" % [mode_id, asc, expected_sf, actual_sf])

	# 4B (Bug 8a): Sparse JSON load_save() resets stale in-memory fields and ensures 3 valid bounties (staged outside user://)
	var stage_root := OS.get_cache_dir().path_join("ar_t5_save_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(stage_root)
	var sparse_path := stage_root.path_join("t5_sparse_save_%d.json" % OS.get_process_id())
	var missing_dir_path := stage_root.path_join("t5_missing_dir_%d/nested/save.json" % OS.get_process_id())
	SaveManager.save_path = sparse_path
	SaveManager.sunflowers = 999
	SaveManager.meta_levels = {"paw_power": 5}
	SaveManager.achievements = {"first_win": true}
	SaveManager.active_bounties = ["stale_invalid_bounty"]
	SaveManager.records["runs_played"] = 77
	var f := FileAccess.open(sparse_path, FileAccess.WRITE)
	if h.assert_true(f != null, "Should write sparse save JSON"):
		f.store_string("{\"sunflowers\": 12}")
		f.flush()
		f.close()
	SaveManager.load_save()
	h.assert_eq(SaveManager.sunflowers, 12, "Sparse load reads present field sunflowers=12")
	h.assert_eq(SaveManager.meta_levels.size(), 0, "Sparse load resets stale meta_levels")
	h.assert_eq(SaveManager.achievements.size(), 0, "Sparse load resets stale achievements")
	h.assert_eq(int(SaveManager.records.get("runs_played", -1)), 0, "Sparse load resets stale records")
	h.assert_eq(SaveManager.active_bounties.size(), 3, "Sparse load calls _ensure_bounties() -> 3 valid bounties")
	h.assert_false("stale_invalid_bounty" in SaveManager.active_bounties, "Stale bounty ID cleared")

	# 4C (Bug 8b): save_now() with missing nested parent directory creates directory & writes valid JSON
	SaveManager.save_path = missing_dir_path
	SaveManager.sunflowers = 345
	SaveManager.save_now()
	h.assert_true(FileAccess.file_exists(missing_dir_path), "save_now() must create missing nested parent directories")
	SaveManager.sunflowers = 0
	SaveManager.load_save()
	h.assert_eq(SaveManager.sunflowers, 345, "Reload from newly created nested directory succeeds")

	# 4D: run_history 10-entry FIFO cap & pet_bond_xp_cycle 12 cap reset
	for i in range(13):
		SaveManager.record_run_result({"is_victory": false, "animal_id": "shiba", "kills": i + 1})
	h.assert_eq(SaveManager.run_history.size(), 10, "run_history capped at 10 FIFO entries")
	h.assert_eq(int(SaveManager.run_history[0]["kills"]), 13, "Most recent run at index 0")
	var gained_pet := 0
	for _p in range(6):
		var pr := SaveManager.try_add_pet_bond_xp("shiba", 4)
		gained_pet += int(pr.get("granted", 0))
	h.assert_eq(gained_pet, SaveManager.MAX_PET_BOND_XP_PER_RUN, "Meadow pet bond capped at 12 per run cycle")
	SaveManager.record_run_result({"is_victory": false, "animal_id": "shiba"})
	h.assert_eq(SaveManager.get_remaining_pet_bond_xp("shiba"), SaveManager.MAX_PET_BOND_XP_PER_RUN, "record_run_result resets pet_bond_xp_cycle")

	# Cleanup temp files & restore isolated save_path
	for tp in [sparse_path, sparse_path + ".bak", sparse_path + ".tmp", missing_dir_path, missing_dir_path + ".bak", missing_dir_path + ".tmp"]:
		if FileAccess.file_exists(tp):
			DirAccess.remove_absolute(tp)
	var nested_abs := missing_dir_path.get_base_dir()
	var parent_abs := nested_abs.get_base_dir()
	DirAccess.remove_absolute(nested_abs)
	DirAccess.remove_absolute(parent_abs)
	DirAccess.remove_absolute(stage_root)
	SaveManager.save_path = orig_save_path

	await _finish_with_cleanup(h, base_orphans, "t5_save_recovery_and_mults")


# --- 5. Bugs 9 & 10A: BuildEngine Delayed Bomb Cap, Exhausted Evo Draft, Dual-Status & Buf Stack ---

func _test_build_engine_and_draft_races(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "cat", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_clear_arena_enemies(arena)

		# 5A (Bug 9): Own all 3 hero evos, queue pending_evo_drafts=1 -> falls back to pending_drafts / normal draft
		for ev in DataCatalog.HERO_EVOLUTIONS["cat"]:
			GameState.unlock_evolution(String(ev["id"]))
		h.assert_eq(GameState.roll_evolution_choices().size(), 0, "All 3 cat evos owned -> empty evo pool")
		arena._draft_grace_timer = 0.0
		GameState.pending_drafts = 0
		GameState.pending_evo_drafts = 1
		arena._process(0.016)
		h.assert_eq(GameState.pending_evo_drafts, 0, "pending_evo_drafts consumed")
		h.assert_true(arena._draft_open or GameState.pending_drafts == 1, "Exhausted evo draft must convert to normal draft instead of disappearing")
		if arena._draft_open and arena._draft_modal != null:
			arena._draft_modal.close_draft()
			arena._draft_open = false
		GameState.pending_drafts = 0

		# 5B (Bug 10A): Fill _delayed_bombs with 14 "fusions" bombs, trigger evo_cat_box_bomb ("hero" bucket) -> evicts oldest fusion bomb
		arena.build_engine._delayed_bombs.clear()
		for i in range(14):
			arena.build_engine.spawn_custom_bomb(Vector2(float(i) * 10.0, 0.0), 5.0, 30.0, 80.0, "blast_detonate", Color("#FF8C42"), false, "", "fusions")
		h.assert_eq(arena.build_engine._delayed_bombs.size(), 14, "Queue saturated at 14 fusion bombs")
		arena.build_engine.spawn_custom_bomb(Vector2(999.0, 0.0), 1.0, 80.0, 140.0, "blast_detonate", Color("#FF8FAB"), true, "mark", "hero")
		h.assert_eq(arena.build_engine._delayed_bombs.size(), 14, "Cap 14 preserved after hero bomb eviction")
		var last_bm: Dictionary = arena.build_engine._delayed_bombs[13]
		h.assert_eq(String(last_bm.get("bucket", "")), "hero", "Hero bomb must succeed by evicting oldest fusions bomb")

		# 5C: volt_blast + mark on enemy & _enemy_buf_stack depth >= 3 cascade
		arena.build_engine._delayed_bombs.clear()
		GameState.apply_upgrade_mods(_find_upgrade("bd_volt_claw")["mods"], "bd_volt_claw")
		GameState.apply_upgrade_mods(_find_upgrade("bd_volt_chain")["mods"], "bd_volt_chain")
		GameState.apply_upgrade_mods(_find_upgrade("bd_blast_sticker")["mods"], "bd_blast_sticker")
		GameState.apply_upgrade_mods(_find_upgrade("bd_blast_chain")["mods"], "bd_blast_chain")
		GameState.apply_upgrade_mods(_find_upgrade("bd_zen_lotus")["mods"], "bd_zen_lotus")
		var target := arena._spawn_enemy("drill", arena.player.position + Vector2(140.0, 0.0), 1.0)
		target.hp = 5000.0
		target.max_hp = 5000.0
		target.apply_status("shock", 2, 5.0)
		target.apply_status("mark", 1, 5.0)
		var fodder1 := arena._spawn_enemy("alarm", target.position + Vector2(30.0, 0.0), 1.0)
		fodder1.hp = 1.0
		fodder1.apply_status("soothe", 1, 5.0)
		fodder1.apply_status("mark", 1, 5.0)
		arena.spatial_grid.rebuild(arena._enemies)
		arena.build_engine._icds.clear()
		arena._damage_enemy(target, 25.0, Vector2.RIGHT, 0.0, true, 0.0, 0.0, false, false, true, "volt")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "volt_blast fusion proc + cascade recorded fusion damage")
		h.assert_eq(arena.build_engine._enemy_buf_depth, 0, "Nested _enemy_buf_stack must unwind cleanly to depth 0")

	await _finish_with_cleanup(h, base_orphans, "t5_build_engine_and_draft_races")


# --- 6. Bug 10B: Pickup Saturation & Retention ---

func _test_pickup_saturation(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		for pk in arena._pickups:
			if is_instance_valid(pk):
				arena._release_pickup(pk)
		arena._pickups.clear()

		# Saturate with 55 non-bubble pickups (coin & snack)
		for i in range(BalanceConfig.MAX_GROUND_PICKUPS):
			var k := "coin" if (i % 2 == 0) else "snack"
			arena._spawn_pickup(k, arena.player.position + Vector2(800.0 + float(i) * 5.0, 0.0), 2, 0.0, 10.0)
		h.assert_eq(arena._pickups.size(), BalanceConfig.MAX_GROUND_PICKUPS, "Saturated at 55 non-bubble pickups")

		# Spawn "bubble" while saturated with non-bubbles -> cap must hold AND XP bubble must spawn
		arena._spawn_pickup("bubble", arena.player.position + Vector2(600.0, 0.0), 0, 17.5, 0.0)
		h.assert_le(arena._pickups.size(), BalanceConfig.MAX_GROUND_PICKUPS, "MAX_GROUND_PICKUPS=55 must hold under non-bubble saturation")
		var found_xp := false
		for pk in arena._pickups:
			if is_instance_valid(pk) and (pk.kind == "bubble" or pk.kind == "big_bubble") and pk.xp_value >= 17.0:
				found_xp = true
				break
		h.assert_true(found_xp, "XP bubble must be preserved when evicting non-bubble saturation")

		# Spawn "chest" and "magnet" far away (>1900px), plus a distant "bubble" (>1900px) -> chest & magnet survive _step_pickups cleanup, distant bubble is cleaned up
		arena._spawn_pickup("chest", arena.player.position + Vector2(2200.0, 0.0), 0, 12.0, 0.0)
		arena._spawn_pickup("magnet", arena.player.position + Vector2(2250.0, 0.0), 0, 0.0, 0.0)
		h.assert_le(arena._pickups.size(), BalanceConfig.MAX_GROUND_PICKUPS, "Chest & magnet respect MAX_GROUND_PICKUPS via low-priority eviction")
		arena._spawn_pickup("bubble", arena.player.position + Vector2(2300.0, 0.0), 0, 5.0, 0.0)
		arena._step_pickups(0.016)
		var has_chest := false
		var has_magnet := false
		for pk in arena._pickups:
			if is_instance_valid(pk):
				if pk.kind == "chest": has_chest = true
				elif pk.kind == "magnet": has_magnet = true
		h.assert_true(has_chest and has_magnet, "Important chest and magnet >1900px must be retained")

	await _finish_with_cleanup(h, base_orphans, "t5_pickup_saturation")


# --- 7. Player State Interrupts & Input Buffer Expiry ---

func _test_player_state_interrupts(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		var p := arena.player
		_clear_arena_enemies(arena)

		# 7A: Buffer _active_skill_buffer & _ult_skill_buffer, then trigger launch_spring / cat_box / shiba_roll -> buffer expires cleanly without corrupting stance
		p.skill_cooldown = 1.0
		p.trigger_active_skill(arena)
		p.ult_hard_cooldown = 1.0
		p.rage = 0.0
		p.trigger_ultimate(arena)
		h.assert_gt(p._active_skill_buffer, 0.0, "Active skill buffer armed")
		h.assert_gt(p._ult_skill_buffer, 0.0, "Ult skill buffer armed")
		p.launch_spring(Vector2.RIGHT, arena)
		h.assert_gt(p.spring_air_timer, 0.0, "Spring launched")
		for _i in range(15):
			p.step_player(0.02, 1.0, arena)
		h.assert_near(p._active_skill_buffer, 0.0, 0.001, "Active skill buffer expired cleanly during spring")
		h.assert_near(p._ult_skill_buffer, 0.0, 0.001, "Ult skill buffer expired cleanly during spring")
		h.assert_eq(p.shiba_roll_timer, 0.0, "Expired buffer must not trigger shiba roll")

		# 7B: Pending shiba slam flushed cleanly on trigger_ultimate / launch_spring / trigger_active_skill
		var target := arena._spawn_enemy("drill", p.position + Vector2(60.0, 0.0), 1.0)
		target.hp = 5000.0
		target.max_hp = 5000.0
		arena.spatial_grid.rebuild(arena._enemies)
		p.spring_air_timer = 0.0
		p.skill_cooldown = 0.0
		p.rage = p.max_rage
		p.ult_hard_cooldown = 0.0
		p._pending_shiba_slam = true
		p._pending_shiba_slam_dir = Vector2.RIGHT
		var hp0 := target.hp
		p.trigger_ultimate(arena)
		h.assert_false(p._pending_shiba_slam, "trigger_ultimate flushes _pending_shiba_slam")
		h.assert_lt(target.hp, hp0, "Flushed shiba slam deals its damage cleanly")

		# Also verify _flush_pending_shiba_slam on launch_spring and trigger_active_skill
		p.shiba_tornado_timer = 0.0
		p.ult_hard_cooldown = 0.0
		p.skill_cooldown = 0.0
		p._pending_shiba_slam = true
		p._pending_shiba_slam_dir = Vector2.RIGHT
		p.trigger_active_skill(arena)
		h.assert_false(p._pending_shiba_slam, "trigger_active_skill flushes _pending_shiba_slam")
		p.shiba_roll_timer = 0.0
		p._pending_shiba_slam = true
		p.launch_spring(Vector2.RIGHT, arena)
		h.assert_false(p._pending_shiba_slam, "launch_spring flushes _pending_shiba_slam")

	await _finish_with_cleanup(h, base_orphans, "t5_player_state_interrupts")


# --- 8. Enemy Boss Crane Phase2 Sweep, Dancer Tether Gen, SwarmDirector Bag & Suppression ---

func _test_enemy_boss_endless_rotation(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "endless", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_clear_arena_enemies(arena)

		# 8A: boss_crane crosses 50% HP into boss_phase2 DURING boss_charge_state == 2 rotating sweep
		var crane := arena._spawn_enemy("boss_crane", arena.player.position + Vector2(260.0, 0.0), 1.0, false, "Crane")
		crane.boss_charge_state = 2
		crane.boss_charge_timer = 0.50
		crane.boss_charge_dir = Vector2.RIGHT
		crane.hp = crane.max_hp * 0.45
		crane.step_enemy(0.05, arena.player.position, false, arena, 1.0)
		h.assert_true(crane.boss_phase2, "boss_crane must enter boss_phase2 even during rotating sweep")
		h.assert_eq(crane.boss_charge_state, 2, "Sweep continues smoothly after Phase 2 transition")

		# 8B: dancer_speaker tether_gens rejects killed-and-recycled NoiseEnemy slot
		var dancer := arena._spawn_enemy("dancer_speaker", arena.player.position + Vector2(180.0, 0.0), 1.0)
		var ally := arena._spawn_enemy("alarm", dancer.position + Vector2(60.0, 0.0), 1.0)
		var old_gen := ally.spawn_gen
		arena.spatial_grid.rebuild(arena._enemies)
		arena.update_dancer_tethers(dancer)
		h.assert_true(dancer.tether_targets.has(ally), "Dancer tethers nearby ally")
		h.assert_eq(dancer.tether_gens[0], old_gen, "Tether stores exact spawn_gen")
		while not arena._enemy_pool.is_empty():
			var pooled: Variant = arena._enemy_pool.pop_back()
			if is_instance_valid(pooled):
				(pooled as Node).free()
		ally.dead = true
		arena._step_enemies(0.016)
		var recycled := arena._spawn_enemy("coffee", Vector2(5000.0, 5000.0), 1.0)
		h.assert_eq(recycled, ally, "Empty pool reuses killed ally slot immediately")
		h.assert_gt(recycled.spawn_gen, old_gen, "Recycled enemy slot bumps spawn_gen")
		var idx_t := dancer.tether_targets.find(recycled)
		h.assert_ge(idx_t, 0, "Dancer tether list still holds old reference before refresh")
		if idx_t >= 0:
			h.assert_ne(recycled.spawn_gen, int(dancer.tether_gens[idx_t]), "spawn_gen mismatch identifies recycled slot")

		# 8C: SwarmDirector full 5-event bag permutation + is_swarm_suppressed()
		var sd := arena.swarm_director
		sd.reset()
		var seen: Dictionary = {}
		for _i in range(5):
			var k := sd._next_event_kind()
			seen[k] = true
		h.assert_eq(seen.size(), 5, "SwarmDirector 5-event bag emits all 5 distinct events per cycle")
		arena._boss_spawned = true
		h.assert_true(arena.is_swarm_suppressed(), "Swarm suppressed during boss_spawned")
		arena._boss_spawned = false
		arena._extraction_active = true
		h.assert_true(arena.is_swarm_suppressed(), "Swarm suppressed during extraction_gate")
		arena._extraction_active = false

		# 8D: Full Endless 4-boss BattleArena._spawn_final_boss() rotation (endless_loops = 0..3)
		var expected_bosses := ["boss_boombox", "boss_roller", "boss_subway", "boss_crane"]
		for loop_idx in range(expected_bosses.size()):
			GameState.endless_loops = loop_idx
			arena._boss_spawned = false
			arena._boss_ref = null
			arena._spawn_final_boss()
			if h.assert_true(is_instance_valid(arena._boss_ref), "Endless loop %d spawns Final Boss" % loop_idx):
				h.assert_eq(arena._boss_ref.enemy_type, expected_bosses[loop_idx], "Endless loop %d spawns %s" % [loop_idx, expected_bosses[loop_idx]])
				arena._boss_ref.dead = true
				arena._step_enemies(0.016)
			arena._boss_spawned = false
			arena._boss_ref = null

	await _finish_with_cleanup(h, base_orphans, "t5_enemy_boss_endless_rotation")


# --- 9. AudioSynth Rapid Crossfade, Pause, Toggle, Zero-Vol & Idempotent Cleanup ---

func _test_audio_state_idempotency(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	AudioSynth.set_bgm_track("title", true)
	AudioSynth.set_bgm_track("battle", false)
	AudioSynth.set_bgm_track("boss", false)
	h.assert_eq(AudioSynth.current_track, "boss", "Rapid BGM crossfade updates current_track to boss")

	AudioSynth.set_paused(true)
	h.assert_true(AudioSynth.paused, "AudioSynth paused")
	AudioSynth.toggle_bgm()
	h.assert_false(AudioSynth.bgm_enabled, "toggle_bgm disables BGM")
	AudioSynth.set_paused(false)
	h.assert_false(AudioSynth.paused, "AudioSynth unpaused")
	AudioSynth.toggle_bgm()
	h.assert_true(AudioSynth.bgm_enabled, "toggle_bgm re-enables BGM")

	AudioSynth.set_volumes(0.0, 0.0, 0.0, false)
	h.assert_near(AudioSynth._effective_sfx_db(0.0), -80.0, 0.01, "Zero volume maps SFX dB to -80.0 dB")
	if AudioSynth._bgm_player != null:
		h.assert_near(AudioSynth._bgm_player.volume_db, -80.0, 0.01, "Zero volume maps BGM dB to -80.0 dB")

	# Test idempotent _cleanup_on_exit(false) on a separate AudioSynth instance (preserving autoload banks)
	var AudioScript: GDScript = load("res://scripts/core/audio_synth.gd")
	var aux_audio: Node = AudioScript.new()
	h._mount_root.add_child(aux_audio)
	h._mounted.append(aux_audio)
	await h.step_frames(1)
	aux_audio._cleanup_on_exit(false)
	aux_audio._cleanup_on_exit(false)
	h.assert_true(aux_audio._cleaned_up, "AudioSynth._cleanup_on_exit is idempotent")

	AudioSynth.set_volumes(0.90, 0.78, 0.88, false)
	AudioSynth.set_bgm_track("title", true)
	await _finish_with_cleanup(h, base_orphans, "t5_audio_state_idempotency")


# --- 10. Gap 1 (New Bug 1): Same-Van Re-Entry (preserve_inventory = true) & Pre-Spend Guards ---

func _test_same_van_reentry_validation(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	var ctx := await _launch_arena(h, "shiba", "normal", "default")
	if not ctx.is_empty():
		var arena: BattleArena = ctx["arena"]
		_clear_arena_enemies(arena)
		GameState.buddies = {"hedgehog": 4, "bunny": 1}
		arena._sync_buddies_from_state()
		var up_claw := _find_upgrade("bd_volt_claw")
		var up_blade := _find_upgrade("bd_rush_blade")
		GameState.apply_upgrade_mods(up_claw["mods"], "bd_volt_claw")
		GameState.apply_upgrade_mods(up_claw["mods"], "bd_volt_claw")
		GameState.apply_upgrade_mods(up_blade["mods"], "bd_rush_blade")
		GameState.quiet_coins = 300

		var van := arena._spawn_prop("supply_van", arena.player.position + Vector2(28.0, 0.0))
		arena._step_props(0.016)
		h.assert_true(arena._try_interact_nearby(), "First van interact opens shop")
		await h.step_frames(1)
		h.assert_true(arena._shop_open and arena._shop_modal.visible, "Shop modal visible on first visit")
		h.assert_eq(arena._opened_shop_van_id, van.get_instance_id(), "Opened van ID recorded")

		# Stage 4 unsold items that will ALL be invalidated before same-van re-entry
		arena._shop_modal._inventory = [
			{"slot_type": "upgrade", "id": "bd_volt_claw", "icon": "⚡", "title": "雷电爪", "badge": "测试", "stat_line": "", "desc": "", "mods": up_claw["mods"], "cost": 24, "color": Color("#7CC6FE"), "locked": false, "sold": false},
			{"slot_type": "buddy", "id": "fox", "icon": "🦊", "title": "狐狸", "badge": "招募", "stat_line": "", "desc": "", "cost": 22, "color": Color("#FFB703"), "locked": false, "sold": false},
			{"slot_type": "buddy", "id": "hedgehog", "icon": "🦔", "title": "刺猬", "badge": "觉醒", "stat_line": "", "desc": "", "cost": 40, "color": Color("#FFB703"), "locked": false, "sold": false},
			{"slot_type": "upgrade", "id": "bd_rush_blade", "icon": "💨", "title": "疾风刃", "badge": "测试", "stat_line": "", "desc": "", "mods": up_blade["mods"], "cost": 24, "color": Color("#7ED9B8"), "locked": false, "sold": false},
		]
		arena._shop_modal.close_shop(true)
		await h.step_frames(1)
		h.assert_false(arena._shop_open, "Shop closed cleanly")
		h.assert_gt(van.uses_left, 0, "Unfinished van remains open for re-entry")

		# Mutate run state between visits (squad 3/3, buddy Lv.5, upgrade rank 3, banish)
		GameState.add_buddy_level("frog")
		GameState.add_buddy_level("hedgehog")
		GameState.apply_upgrade_mods(up_claw["mods"], "bd_volt_claw")
		GameState.banished_ids["bd_rush_blade"] = true
		h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Squad filled to 3/3")
		h.assert_eq(int(GameState.buddies["hedgehog"]), GameState.MAX_BUDDY_LEVEL, "Hedgehog reached Lv.5")
		h.assert_eq(GameState.get_upgrade_rank("bd_volt_claw"), 3, "bd_volt_claw reached max rank 3")

		# Re-enter the SAME van -> preserve_inventory = true must validate & replace invalidated slots
		van.action_cooldown = 0.0
		arena.player.position = van.position + Vector2(28.0, 0.0)
		arena._step_props(0.016)
		h.assert_true(arena._try_interact_nearby(), "Same-van re-entry opens shop with preserve_inventory=true")
		await h.step_frames(1)
		var inv := arena._shop_modal.get_inventory()
		h.assert_eq(inv.size(), 4, "Re-entry shop retains 4 slots")
		var seen_ids: Dictionary = {}
		for it in inv:
			var iid := String((it as Dictionary).get("id", ""))
			h.assert_false(iid in ["bd_volt_claw", "fox", "hedgehog", "bd_rush_blade"], "Invalidated item '%s' must be replaced on re-entry" % iid)
			h.assert_true(GameState.is_shop_item_valid(it), "Replacement item '%s' must be valid" % iid)
			h.assert_false(seen_ids.has(iid), "Replacement item '%s' must not duplicate another slot" % iid)
			seen_ids[iid] = true

		# Pre-spend guard in _try_buy(): even if a stale/banished item is clicked directly, 0 coins lost!
		arena._shop_modal._inventory[0] = {"slot_type": "buddy", "id": "fox", "icon": "🦊", "title": "狐狸", "badge": "过期", "stat_line": "", "desc": "", "cost": 22, "color": Color.WHITE, "locked": false, "sold": false}
		arena._shop_modal._open_guard = 0.0
		var coins_before := GameState.quiet_coins
		arena._shop_modal._try_buy(0)
		h.assert_eq(GameState.quiet_coins, coins_before, "Direct _try_buy on invalidated item must deduct 0 coins")
		h.assert_false(GameState.buddies.has("fox"), "Invalidated buddy must not be granted")
		h.assert_true(GameState.is_shop_item_valid(arena._shop_modal.get_inventory()[0]), "Failed _try_buy refreshes stale slot to valid item")

		# Valid purchase after refresh deducts coins and marks item sold
		arena._shop_modal._open_guard = 0.0
		arena._shop_modal._try_buy(0)
		h.assert_lt(GameState.quiet_coins, coins_before, "Valid replaced item purchase deducts coins")
		h.assert_true(bool(arena._shop_modal.get_inventory()[0].get("sold", false)), "Purchased valid slot marked sold")
		arena._shop_modal.close_shop(true)
		await h.step_frames(1)

	await _finish_with_cleanup(h, base_orphans, "t5_same_van_reentry_validation")


# --- 11. Gap 2: Real Gameplay Execution of All 5 Untested Hero Evolutions ---

func _test_hero_evolutions_gameplay(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()

	# 11A: evo_shiba_vortex_pull (250px pull inward + bike launch within r + 55)
	var ctx_s := await _launch_arena(h, "shiba", "normal", "default")
	if not ctx_s.is_empty():
		var arena: BattleArena = ctx_s["arena"]
		_clear_arena_enemies(arena)
		GameState.unlock_evolution("evo_shiba_vortex_pull")
		var e_vortex := arena._spawn_enemy("drill", arena.player.position + Vector2(230.0, 0.0), 1.0)
		e_vortex.hp = 5000.0
		e_vortex.max_hp = 5000.0
		e_vortex.move_speed = 0.0
		var v_bike := arena._spawn_prop("bike", arena.player.position + Vector2(270.0, 0.0))
		arena.spatial_grid.rebuild(arena._enemies)
		arena.prop_grid.rebuild_props(arena._props)
		arena.trigger_shiba_tornado_pulse(arena.player.position)
		h.assert_lt(e_vortex.hp, 5000.0, "evo_shiba_vortex_pull damages enemy at 230px (> base 210px)")
		h.assert_lt(e_vortex.knockback_vel.x, -100.0, "evo_shiba_vortex_pull pulls enemy inward toward player")
		h.assert_true(v_bike.slide_active, "evo_shiba_vortex_pull launches nearby bike within r+55px")
	await h.cleanup_mounted()
	h.reset_clean_save()

	# 11B: evo_cat_box_bomb & evo_cat_shadow_reset
	var ctx_c := await _launch_arena(h, "cat", "normal", "default")
	if not ctx_c.is_empty():
		var arena: BattleArena = ctx_c["arena"]
		_clear_arena_enemies(arena)
		GameState.unlock_evolution("evo_cat_box_bomb")
		GameState.unlock_evolution("evo_cat_shadow_reset")
		var e_bomb := arena._spawn_enemy("drill", arena.player.position + Vector2(60.0, 0.0), 1.0)
		e_bomb.hp = 5000.0
		e_bomb.max_hp = 5000.0
		e_bomb.move_speed = 0.0
		arena.spatial_grid.rebuild(arena._enemies)

		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		h.assert_ge(arena.build_engine._delayed_bombs.size(), 1, "evo_cat_box_bomb spawns delayed hero bomb on skill trigger")
		h.assert_eq(String(arena.build_engine._delayed_bombs.back().get("bucket", "")), "hero", "Cat box bomb uses hero bucket")
		arena.build_engine.step(0.60, arena)
		arena.build_engine.step(0.60, arena)
		h.assert_lt(e_bomb.hp, 5000.0, "evo_cat_box_bomb detonates and damages nearby enemy")
		h.assert_gt(e_bomb.get_status_stacks("mark"), 0, "evo_cat_box_bomb applies mark status")

		# Now place 3 enemies in front of cat and let cat_box_timer expire naturally -> evo_cat_shadow_reset
		var c1 := arena._spawn_enemy("alarm", arena.player.position + Vector2(70.0, -24.0), 1.0)
		var c2 := arena._spawn_enemy("alarm", arena.player.position + Vector2(90.0, 0.0), 1.0)
		var c3 := arena._spawn_enemy("alarm", arena.player.position + Vector2(70.0, 24.0), 1.0)
		for ce in [c1, c2, c3]:
			ce.hp = 5000.0
			ce.max_hp = 5000.0
			ce.move_speed = 0.0
		arena.spatial_grid.rebuild(arena._enemies)
		arena.player.cat_box_timer = 0.04
		arena.player.cat_box_vel = Vector2(480.0, 0.0)
		arena.player.last_move_dir = Vector2.RIGHT
		arena.player.skill_cooldown = 4.0
		arena.player.momentum = 0.0
		arena.player.step_player(0.05, 1.0, arena)
		h.assert_gt(c1.get_status_stacks("shock"), 0, "evo_cat_shadow_reset applies shock to exit-claw target 1")
		h.assert_gt(c2.get_status_stacks("shock"), 0, "evo_cat_shadow_reset applies shock to exit-claw target 2")
		h.assert_gt(c3.get_status_stacks("shock"), 0, "evo_cat_shadow_reset applies shock to exit-claw target 3")
		h.assert_le(arena.player.skill_cooldown, 2.45, "evo_cat_shadow_reset cuts skill_cooldown by 40% on >=3 hits")
		h.assert_near(arena.player.cat_shadow_buff_timer, 3.0, 0.01, "evo_cat_shadow_reset grants 3.0s shadow buff")
		h.assert_near(arena.player.momentum, 1.0, 0.01, "evo_cat_shadow_reset restores full momentum")
	await h.cleanup_mounted()
	h.reset_clean_save()

	# 11C: evo_hamster_mega_ball
	var ctx_h := await _launch_arena(h, "hamster", "normal", "default")
	if not ctx_h.is_empty():
		var arena: BattleArena = ctx_h["arena"]
		_clear_arena_enemies(arena)
		GameState.unlock_evolution("evo_hamster_mega_ball")
		var h1 := arena._spawn_enemy("drill", arena.player.position + Vector2(18.0, 0.0), 1.0)
		var h2 := arena._spawn_enemy("drill", arena.player.position + Vector2(36.0, 0.0), 1.0)
		for he in [h1, h2]:
			he.hp = 5000.0
			he.max_hp = 5000.0
			he.move_speed = 0.0
		arena.spatial_grid.rebuild(arena._enemies)
		arena.player.last_move_dir = Vector2.RIGHT
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		arena.player.step_player(0.03, 1.0, arena)
		h.assert_lt(h1.hp, 5000.0, "evo_hamster_mega_ball damages colliding enemy 1")
		h.assert_lt(h2.hp, 5000.0, "evo_hamster_mega_ball damages colliding enemy 2")
		h.assert_gt(arena.player.hamster_ball_bonus_used, 0.0, "evo_hamster_mega_ball accumulates duration bonus on collision")
		h.assert_gt(arena.player.hamster_ball_timer, 1.15, "evo_hamster_mega_ball extends hamster_ball_timer past base 1.15s")
	await h.cleanup_mounted()
	h.reset_clean_save()

	# 11D: evo_capy_zen_mirror (yuzu ping + 3rd-hit finisher clear enemy projectiles & heal)
	var ctx_cap := await _launch_arena(h, "capybara", "normal", "default")
	if not ctx_cap.is_empty():
		var arena: BattleArena = ctx_cap["arena"]
		_clear_arena_enemies(arena)
		GameState.unlock_evolution("evo_capy_zen_mirror")
		arena.player.hp = 50.0
		arena.city_db = 60.0
		var sw1 := arena._acquire_projectile()
		sw1.setup_enemy_soundwave(arena.player.position + Vector2(100.0, 0.0), Vector2.LEFT, 100.0, 10.0, 12.0)
		var sw2 := arena._acquire_projectile()
		sw2.setup_enemy_soundwave(arena.player.position + Vector2(0.0, 100.0), Vector2.UP, 100.0, 10.0, 12.0)
		arena.trigger_capybara_yuzu_ping(arena.player.position)
		h.assert_true(sw1.dead and sw2.dead, "evo_capy_zen_mirror yuzu ping clears enemy projectiles")
		h.assert_ge(arena.player.hp, 56.0, "evo_capy_zen_mirror yuzu ping heals 6 HP")
		h.assert_le(arena.city_db, 43.5, "evo_capy_zen_mirror yuzu ping lowers extra city_db per cleared projectile")

		var sw3 := arena._acquire_projectile()
		sw3.setup_enemy_soundwave(arena.player.position + Vector2(140.0, 0.0), Vector2.LEFT, 100.0, 10.0, 12.0)
		arena.execute_capybara_primary(arena.player.position, Vector2.RIGHT, true, GameState.get_stats())
		h.assert_true(sw3.dead, "evo_capy_zen_mirror 3rd-hit finisher clears enemy projectiles")
		h.assert_ge(arena.player.hp, 62.0, "evo_capy_zen_mirror 3rd-hit finisher heals 6 HP")

	await _finish_with_cleanup(h, base_orphans, "t5_hero_evolutions_gameplay")


# --- 12. Gap 3A: WorldGround Tile Baking, Negative posmod, All 15 Keys, Bounds & Draw ---

func _test_world_ground_tiles_bounds_and_draw(h: E2EHarnessClass) -> void:
	var base_orphans := h.get_orphan_count()
	WorldGround.clear_cache()

	var cam := Camera2D.new()
	cam.position = Vector2.ZERO
	h._mount_root.add_child(cam)
	h._mounted.append(cam)
	var wg := WorldGround.new()
	wg.camera_ref = cam
	h._mount_root.add_child(wg)
	h._mounted.append(wg)
	wg.queue_redraw()
	await h.step_frames(2)

	h.assert_true(WorldGround._atlas_tex != null, "WorldGround._bake_all_tiles populates _atlas_tex")
	h.assert_eq(WorldGround._tile_uvs.size(), 15, "WorldGround bakes all 15 tile UV keys")
	h.assert_gt(wg.last_tile_count, 0, "WorldGround._draw emits ground tile quads")

	# Verify negative posmod coordinates map to deterministic residential cross/roads
	h.assert_eq(wg._pick_tile_key(-4, -4), "res_cross", "Negative posmod(-4,4)==0 maps (-4,-4) to res_cross")
	h.assert_eq(wg._pick_tile_key(-4, -1), "res_road_v", "Negative posmod(-4,4)==0 maps (-4,-1) to res_road_v")
	h.assert_eq(wg._pick_tile_key(-1, -4), "res_road_h", "Negative posmod(-4,4)==0 maps (-1,-4) to res_road_h")

	# Verify all 15 tile keys across negative & positive coords spanning all 3 biomes
	var seen_keys: Dictionary = {}
	for gx in range(-20, 21):
		for gy in range(-20, 21):
			var k := wg._pick_tile_key(gx, gy)
			seen_keys[k] = true
			h.assert_true(WorldGround._tile_uvs.has(k), "Tile key '%s' exists in _tile_uvs" % k)
	var expected_keys := [
		"res_plaza", "res_garden", "res_road_h", "res_road_v", "res_cross",
		"com_plaza", "com_cafe", "com_road_h", "com_road_v", "com_cross",
		"grn_meadow", "grn_daisy", "grn_path_h", "grn_path_v", "grn_cross",
	]
	for ek in expected_keys:
		h.assert_true(seen_keys.has(ek), "WorldGround emits biome tile key '%s'" % ek)
	h.assert_eq(seen_keys.size(), 15, "All 15 WorldGround tile keys exercised")

	# Move camera across biome coordinates & verify bounds update + _draw succeeds
	cam.position = Vector2(3600.0, -2400.0)
	await h.step_frames(2)
	var b := wg._compute_bounds()
	h.assert_eq(wg._last_bounds, b, "WorldGround._process updates _last_bounds on camera move")
	h.assert_gt(b.x, 0, "Positive X camera updates min tile X > 0")
	h.assert_lt(b.y, 0, "Negative Y camera updates min tile Y < 0")

	await _finish_with_cleanup(h, base_orphans, "t5_world_ground_tiles_bounds_and_draw")
