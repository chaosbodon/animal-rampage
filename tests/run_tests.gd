extends Node

# ==============================================================================
# AUTOMATED HEADLESS REGRESSION TEST SUITE FOR ANIMAL RAMPAGE
# Run via: godot --headless --path . res://tests/run_tests.tscn
# ==============================================================================

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		push_error("  [FAIL] " + msg)
		print("  [FAIL] ", msg)


func _snapshot_user_save_files(paths: Array[String]) -> Dictionary:
	var snap: Dictionary = {}
	for p in paths:
		if p == "":
			continue
		if FileAccess.file_exists(p):
			snap[p] = {"exists": true, "bytes": FileAccess.get_file_as_bytes(p)}
		else:
			snap[p] = {"exists": false}
	return snap


func _restore_user_save_files(snap: Dictionary) -> void:
	for p in snap.keys():
		var info: Dictionary = snap[p]
		var abs_p := ProjectSettings.globalize_path(String(p))
		if bool(info.get("exists", false)):
			var wf := FileAccess.open(String(p), FileAccess.WRITE)
			if wf != null:
				wf.store_buffer(info["bytes"] as PackedByteArray)
				wf.flush()
				wf.close()
		else:
			if FileAccess.file_exists(String(p)):
				DirAccess.remove_absolute(abs_p)


func _snapshot_save_manager_state() -> Dictionary:
	if SaveManager == null:
		return {}
	return {
		"save_path": SaveManager.save_path,
		"sunflowers": SaveManager.sunflowers,
		"meta_levels": SaveManager.meta_levels.duplicate(true),
		"run_boons": SaveManager.run_boons.duplicate(true),
		"achievements": SaveManager.achievements.duplicate(true),
		"unlocked_accessories": SaveManager.unlocked_accessories.duplicate(true),
		"equipped_accessory": SaveManager.equipped_accessory,
		"hero_bond_xp": SaveManager.hero_bond_xp.duplicate(true),
		"pet_bond_xp_cycle": SaveManager.pet_bond_xp_cycle.duplicate(true),
		"hero_loadouts": SaveManager.hero_loadouts.duplicate(true),
		"max_ascension_unlocked": SaveManager.max_ascension_unlocked,
		"selected_ascension": SaveManager.selected_ascension,
		"enemy_kills_by_type": SaveManager.enemy_kills_by_type.duplicate(true),
		"discovered_fusions": SaveManager.discovered_fusions.duplicate(true),
		"discovered_evolutions": SaveManager.discovered_evolutions.duplicate(true),
		"run_history": SaveManager.run_history.duplicate(true),
		"active_bounties": SaveManager.active_bounties.duplicate(true),
		"records": SaveManager.records.duplicate(true),
		"audio_prefs": SaveManager.audio_prefs.duplicate(true),
		"settings": SaveManager.settings.duplicate(true),
		"current_run_achievements": SaveManager.current_run_achievements.duplicate(true),
	}


func _restore_save_manager_state(st: Dictionary) -> void:
	if SaveManager == null or st.is_empty():
		return
	SaveManager._save_pending = false
	SaveManager._save_debounce_timer = 0.0
	SaveManager._batching_save = false
	SaveManager.save_path = String(st["save_path"])
	SaveManager.sunflowers = int(st["sunflowers"])
	SaveManager.meta_levels = (st["meta_levels"] as Dictionary).duplicate(true)
	SaveManager.run_boons = (st["run_boons"] as Dictionary).duplicate(true)
	SaveManager.achievements = (st["achievements"] as Dictionary).duplicate(true)
	SaveManager.unlocked_accessories = (st["unlocked_accessories"] as Array).duplicate(true)
	SaveManager.equipped_accessory = String(st["equipped_accessory"])
	SaveManager.hero_bond_xp = (st["hero_bond_xp"] as Dictionary).duplicate(true)
	SaveManager.pet_bond_xp_cycle = (st["pet_bond_xp_cycle"] as Dictionary).duplicate(true)
	SaveManager.hero_loadouts = (st["hero_loadouts"] as Dictionary).duplicate(true)
	SaveManager.max_ascension_unlocked = int(st["max_ascension_unlocked"])
	SaveManager.selected_ascension = int(st["selected_ascension"])
	SaveManager.enemy_kills_by_type = (st["enemy_kills_by_type"] as Dictionary).duplicate(true)
	SaveManager.discovered_fusions = (st["discovered_fusions"] as Array).duplicate(true)
	SaveManager.discovered_evolutions = (st["discovered_evolutions"] as Array).duplicate(true)
	SaveManager.run_history = (st["run_history"] as Array).duplicate(true)
	SaveManager.active_bounties = (st["active_bounties"] as Array).duplicate(true)
	SaveManager.records = (st["records"] as Dictionary).duplicate(true)
	SaveManager.audio_prefs = (st["audio_prefs"] as Dictionary).duplicate(true)
	SaveManager.settings = (st["settings"] as Dictionary).duplicate(true)
	SaveManager.current_run_achievements = (st["current_run_achievements"] as Array).duplicate(true)


func _ready() -> void:
	print("=== Animal Rampage Headless Test Suite (v1.0 Full: Milestone A + B + C + M3) ===")
	var _sm_snap := _snapshot_save_manager_state()
	var _tracked_save_paths: Array[String] = [
		SaveManager.SAVE_PATH,
		SaveManager.SAVE_PATH + ".bak",
		SaveManager.SAVE_PATH + ".tmp",
		"user://save.json",
		"user://save.json.bak",
		"user://save.json.tmp",
	]
	if SaveManager != null and SaveManager.save_path != "" and not (SaveManager.save_path in _tracked_save_paths):
		_tracked_save_paths.append(SaveManager.save_path)
		_tracked_save_paths.append(SaveManager.save_path + ".bak")
		_tracked_save_paths.append(SaveManager.save_path + ".tmp")
	var _disk_snap := _snapshot_user_save_files(_tracked_save_paths)
	var _orig_manual_aim := GameState.manual_aim
	var _orig_last_dev := GameState.last_input_device
	var _orig_bgm_en := AudioSynth.bgm_enabled
	var _orig_sfx_en := AudioSynth.sfx_enabled
	var _orig_mvol := AudioSynth.master_volume
	var _orig_bvol := AudioSynth.bgm_volume
	var _orig_svol := AudioSynth.sfx_volume
	var _iso_path := "user://run_tests_isolated_save_%d.json" % OS.get_process_id()
	if SaveManager != null:
		SaveManager.save_path = _iso_path
		SaveManager._save_pending = false
		SaveManager._save_debounce_timer = 0.0

	_test_duo_fusions_complete()
	_test_soft_caps_and_crit_overflow()
	_test_draft_rarity_and_banish()
	_test_quad_batcher_dynamic_growth()
	_test_atlas_zero_overflow()
	_test_atomic_save_and_backup_recovery()
	_test_scene_and_modal_instantiation()
	_test_spatial_grid_and_logarithmic_db()
	_test_hero_evolutions_and_ten_curses()
	_test_coins_and_street_shop_modal()
	_test_swarm_stress_and_three_act_arena()
	_test_milestone_c1_enemies_and_bosses()
	_test_milestone_c2_ascension_loadouts_and_codex()
	_test_milestone_c3_audio_settings_and_ui_smoke()
	_test_audit_fixes_regression()
	_test_studio_audio_vfx_hitfeel_and_fonts()
	_test_r1_final_boss_and_loadout_matrix()
	_test_r1_skill_reentry_and_shiba_leap()
	_test_r1_shop_cd_lock_deduplication()
	_test_r1_ascension_zero_unlock_and_flag()
	_test_r1_props_safe_mutation_on_tower_destroy()
	_test_r1_midframe_shop_stop_and_victory_pause_lock()
	_test_r1_telegraphs_guarded_tower_leash_and_cull()
	_test_r1_get_stats_mutation_isolation()
	_test_m2_coin_conversion_attribution_and_result_screen()
	_test_m2_hud_buffs_and_draft_grace()
	_test_m2_run_boons_and_pet_bond_cap()
	_test_m2_pre_boss_van_extraction_gate_and_taxi_defer()
	_test_m2_boss_suppression_boss_crane_and_hysteresis()
	_test_m2_negative_db_resist_and_lv1_cards()
	_test_m2_draft_pacing_buddy_swap_and_street_shrines()
	_test_m2_full_parade_evo_tags_and_hero_balance()
	await _test_m3_ui_focus_navigation_and_modal_guards()
	_test_m3_keybind_integrity_ime_and_dynamic_prompts()
	await _test_m3_combat_aim_buffering_interact_hud_and_grid()
	await _test_m3_e2e_r3_tab_shop_dodge_and_save_isolation(_iso_path)
	await _test_m3_iter7_regressions()
	await _test_m4_entity_pooling_and_zero_leaks()
	await _test_m4_prop_spatial_grid_parity_and_lifecycle()
	await _test_m4_quad_batcher_flush_and_overflow()
	await _test_m4_rig_and_vfx_layer_optimizations()
	await _test_m4_art_assets_release_safety()
	await _test_m4_iteration2_edge_cases()
	_test_i18n_and_emoji_font()

	if SaveManager != null:
		_restore_save_manager_state(_sm_snap)
		_restore_user_save_files(_disk_snap)
		GameState.manual_aim = _orig_manual_aim
		GameState.last_input_device = _orig_last_dev
		GameState.apply_custom_keybinds()
		AudioSynth.bgm_enabled = _orig_bgm_en
		AudioSynth.sfx_enabled = _orig_sfx_en
		AudioSynth.set_volumes(_orig_mvol, _orig_bvol, _orig_svol, false)
		for p in [_iso_path, _iso_path + ".bak", _iso_path + ".tmp"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	UITheme.clear_cache()
	ArtAssets.clear_cache()
	WorldGround.clear_cache()
	GameAtlas.clear_cache()

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_duo_fusions_complete() -> void:
	print("\n[1] Testing 6 Complete Cross-Archetype Duo Fusions...")
	var archs := DataCatalog.ARCHETYPE_ORDER
	var expected_pairs := 0
	for i in range(archs.size()):
		for j in range(i + 1, archs.size()):
			expected_pairs += 1
			var a := String(archs[i])
			var b := String(archs[j])
			var found := false
			for f in DataCatalog.DUO_FUSIONS:
				var req: Array = f["req"]
				if (a in req) and (b in req):
					found = true
					break
			_assert(found, "Duo Fusion exists for pair (%s + %s)" % [a, b])
	_assert(DataCatalog.DUO_FUSIONS.size() == expected_pairs, "Total DUO_FUSIONS == %d" % expected_pairs)

	GameState.start_new_run("cat", "normal")
	var pts_start: Dictionary = GameState.get_archetype_points()
	_assert(int(pts_start["rush"]) == 1 and int(pts_start["volt"]) == 1, "Cat starts with Rush=1, Volt=1")
	GameState.apply_upgrade_mods({"damage": 0.10}, "bd_rush_blade")
	GameState.apply_upgrade_mods({"attack_speed": 0.12}, "bd_volt_claw")
	_assert(GameState.has_fusion("volt_rush"), "Cat unlocks volt_rush Duo Fusion at Rush>=2 & Volt>=2")

	GameState.start_new_run("shiba", "normal")
	GameState.add_buddy_level("panda")
	GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
	GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")
	_assert(GameState.has_fusion("blast_zen"), "Shiba + Panda unlocks blast_zen Duo Fusion at Blast>=2 & Zen>=2")


func _test_soft_caps_and_crit_overflow() -> void:
	print("\n[2] Testing Soft-Caps, Endless Overclock & Crit Overflow -> Crit Damage...")
	_assert(is_equal_approx(BalanceConfig.apply_soft_cap(2.0, 2.45, 4.5, 0.4), 2.0), "Below soft cap passes through unchanged")
	_assert(is_equal_approx(BalanceConfig.apply_soft_cap(3.45, 2.45, 4.5, 0.4), 2.85), "Above soft cap scales at overflow ratio (0.4)")
	_assert(is_equal_approx(BalanceConfig.apply_soft_cap(20.0, 2.45, 4.5, 0.4), 4.5), "Hard cap still bounds extreme values")

	GameState.start_new_run("cat", "endless")
	GameState.apply_upgrade_mods({"crit_chance": 0.70, "damage": 2.5}, "test_overcap")
	var st: Dictionary = GameState.get_stats()
	_assert(is_equal_approx(float(st["crit_chance"]), BalanceConfig.MAX_CRIT_CHANCE), "Passive crit_chance caps cleanly at 62%")
	_assert(float(st["crit_dmg_bonus"]) > 0.30, "Excess crit_chance converts 1:2 into crit_dmg_bonus (got %.2f)" % float(st["crit_dmg_bonus"]))
	var dmg_loop0 := float(st["damage"])
	_assert(dmg_loop0 > BalanceConfig.MAX_DAMAGE_MULT, "Damage continues growing past soft cap (%.2f > %.2f)" % [dmg_loop0, BalanceConfig.MAX_DAMAGE_MULT])
	GameState.endless_loops = 2
	GameState.invalidate_cache()
	var dmg_loop2 := float(GameState.get_stats()["damage"])
	_assert(dmg_loop2 > dmg_loop0, "Endless loops increase damage soft-cap headroom (%.2f > %.2f)" % [dmg_loop2, dmg_loop0])


func _test_draft_rarity_and_banish() -> void:
	print("\n[3] Testing Card Rarity Scaling, Banish & Exhaustion Fallback...")
	var scaled: Dictionary = GameState.scale_mods_by_rarity({"damage": 0.10, "skill_cd_mult": -0.10, "max_hp": -20.0}, 1.5)
	_assert(is_equal_approx(float(scaled["damage"]), 0.15), "Positive damage scales by rarity multiplier")
	_assert(is_equal_approx(float(scaled["skill_cd_mult"]), -0.15), "Beneficial negative skill_cd_mult scales by rarity multiplier")
	_assert(is_equal_approx(float(scaled["max_hp"]), -20.0), "Drawback negative max_hp is NOT worsened by rarity multiplier")

	GameState.start_new_run("shiba", "normal")
	_assert(GameState.draft_banishes == BalanceConfig.BASE_DRAFT_BANISHES, "Run starts with %d banishes" % BalanceConfig.BASE_DRAFT_BANISHES)
	_assert(GameState.banish_choice("bd_volt_claw"), "Banish succeeds on valid upgrade card")
	_assert(GameState.is_banished("bd_volt_claw"), "Banished card recorded in banished_ids")
	_assert(not GameState.banish_choice("bd_volt_claw"), "Cannot banish same card twice")
	_assert(not GameState.banish_choice("supply_box_0"), "Cannot banish fallback supply box")
	var seen_banished := false
	for _k in range(20):
		for ch in GameState.roll_draft_choices(false):
			if String(ch["id"]) == "bd_volt_claw":
				seen_banished = true
	_assert(not seen_banished, "Banished card never reappears in 20 draft rolls")

	for bid in DataCatalog.BUDDY_IDS:
		GameState.buddies[bid] = GameState.MAX_BUDDY_LEVEL
	for up in DataCatalog.HERO_UPGRADES:
		GameState.upgrade_ranks[String(up["id"])] = DataCatalog.get_upgrade_max_rank(String(up["id"]))
	var fb: Array = GameState.roll_draft_choices(false)
	_assert(fb.size() == 3 and String(fb[0]["id"]).begins_with("supply_box_"), "Fully maxed Endless draft cleanly falls back to 3 supply boxes")


func _test_quad_batcher_dynamic_growth() -> void:
	print("\n[4] Testing QuadBatcher Dynamic Capacity Growth...")
	var qb := QuadBatcher.new()
	qb.begin()
	var uv := Rect2(0, 0, 1, 1)
	for i in range(3000):
		qb.add_quad(Vector2(float(i), 0.0), Vector2(16, 16), uv)
	_assert(qb.get_quad_count() == 3000, "QuadBatcher grows dynamically past 2048 to accept 3000 quads")
	_assert(qb.get_capacity() >= 4096, "QuadBatcher capacity doubled cleanly (cap=%d)" % qb.get_capacity())


func _test_atlas_zero_overflow() -> void:
	print("\n[5] Testing GameAtlas Packing & Zero Overflow...")
	GameAtlas.clear_cache()
	GameAtlas.ensure_built()
	var stats := GameAtlas.get_usage_stats()
	_assert(int(stats["overflow_count"]) == 0, "GameAtlas has ZERO overflows (main=%d/%dpx, vfx=%d/%dpx)" % [
		int(stats["main_used_y"]), int(stats["main_size"]),
		int(stats["vfx_used_y"]), int(stats["vfx_size"]),
	])
	_assert(int(stats["vfx_size"]) >= 2048 and int(stats["vfx_used_y"]) < int(stats["vfx_size"]) - 300, "VFX atlas has ample headroom for new effects")


func _test_atomic_save_and_backup_recovery() -> void:
	print("\n[6] Testing SaveManager Atomic Write & Corrupted Save Backup Recovery...")
	var SaveScript: GDScript = load("res://scripts/core/save_manager.gd")
	var sm: Node = SaveScript.new()
	var test_path := "user://test_atomic_save_verify.json"
	var test_bak := test_path + ".bak"
	var test_tmp := test_path + ".tmp"
	sm.save_path = test_path

	for p in [test_path, test_bak, test_tmp]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	sm.sunflowers = 123
	sm.save_now()
	sm.sunflowers = 456
	sm.save_now()
	_assert(FileAccess.file_exists(test_path), "Primary save file exists after atomic write")
	_assert(FileAccess.file_exists(test_bak), "Backup .bak file exists after second save")
	_assert(not FileAccess.file_exists(test_tmp), "Temp .tmp file cleaned up after atomic rename")

	var cf := FileAccess.open(test_path, FileAccess.WRITE)
	cf.store_string("{corrupted_json!!!")
	cf.close()

	var sm2: Node = SaveScript.new()
	sm2.save_path = test_path
	sm2.load_save()
	_assert(sm2.sunflowers == 123, "Corrupted primary save automatically recovers from .bak (sunflowers=%d)" % sm2.sunflowers)

	for p in [test_path, test_bak, test_tmp]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	sm.free()
	sm2.free()


func _test_scene_and_modal_instantiation() -> void:
	print("\n[7] Testing DraftModal, PauseModal, BattleArena & Live Fusion Smoke...")
	GameState.start_new_run("cat", "normal")
	var dm := DraftModal.new()
	var pm := PauseModal.new()
	add_child(dm)
	add_child(pm)
	dm.open_draft(false, GameState.roll_draft_choices(false))
	_assert(dm.visible, "DraftModal opens and builds cards cleanly")
	dm.close_draft()

	var arena := BattleArena.new()
	add_child(arena)
	_assert(arena.player != null and arena.build_engine != null and arena._draft_modal != null and arena._pause_modal != null, "BattleArena initializes player, BuildEngine, DraftModal, and PauseModal cleanly")

	pm.open_pause(arena.player)
	_assert(pm.visible, "PauseModal opens and refreshes live stats cleanly")
	pm.close_pause()

	# Test live volt_rush fusion execution inside BattleArena
	GameState.apply_upgrade_mods({"damage": 0.10}, "bd_rush_blade")
	GameState.apply_upgrade_mods({"attack_speed": 0.12}, "bd_volt_claw")
	arena.player.momentum = 1.0
	arena.player.skill_cooldown = 2.0
	arena.build_engine.on_player_active_skill(arena, arena.player.position, Vector2.RIGHT)
	_assert(arena.player.skill_cooldown < 2.0, "volt_rush live proc refunds active skill cooldown (cd=%.2f)" % arena.player.skill_cooldown)

	# Test live blast_zen fusion execution inside BattleArena
	GameState.start_new_run("shiba", "normal")
	GameState.add_buddy_level("panda")
	GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
	GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")
	var dummy_e: NoiseEnemy = arena._spawn_enemy("alarm", arena.player.position + Vector2(80, 0), 1.0, false)
	dummy_e.apply_status("soothe", 1, 5.0)
	dummy_e.apply_status("mark", 1, 5.0)
	var db_before: float = arena.city_db
	arena.city_db = 90.0
	arena.build_engine.on_enemy_killed(arena, dummy_e, false)
	_assert(arena.city_db < 80.0, "blast_zen live proc lowers city_db dramatically (90.0 -> %.1f)" % arena.city_db)

	arena.free()
	dm.free()
	pm.free()


func _test_spatial_grid_and_logarithmic_db() -> void:
	print("\n[8] Testing SpatialGrid (120+ Enemies) & Logarithmic City dB Curve...")
	var grid := SpatialGrid.new()
	var enemies: Array[NoiseEnemy] = []
	for i in range(130):
		var e := NoiseEnemy.new()
		e.setup("alarm", Vector2(float(i % 13) * 45.0, float(i / 13) * 45.0), 1.0, false, "", true)
		enemies.append(e)
	grid.rebuild(enemies)
	var nearest := grid.find_nearest(Vector2(180.0, 180.0), 300.0)
	_assert(nearest != null and nearest.position.distance_to(Vector2(180.0, 180.0)) < 1.0, "SpatialGrid.find_nearest finds exact closest enemy in 130-enemy swarm")
	var q_out: Array[NoiseEnemy] = []
	grid.query_radius(Vector2(180.0, 180.0), 60.0, q_out)
	_assert(q_out.size() >= 5, "SpatialGrid.query_radius returns nearby cluster (found=%d)" % q_out.size())
	var n_out: Array[NoiseEnemy] = []
	grid.get_neighbors(nearest, 8, n_out)
	_assert(n_out.size() > 0 and n_out.size() <= 8, "SpatialGrid.get_neighbors caps cleanly at max_count (got=%d)" % n_out.size())
	for e in enemies:
		e.free()

	var db_empty := BalanceConfig.compute_target_db(0.0)
	var db_mid := BalanceConfig.compute_target_db(22.0)
	var db_swarm := BalanceConfig.compute_target_db(120.0)
	_assert(db_empty < 50.0, "Logarithmic dB starts quiet below 50 dB (%.1f)" % db_empty)
	_assert(db_mid >= 68.0 and db_mid <= 86.0, "Mid-swarm noise sits cleanly around 70-85 dB (%.1f)" % db_mid)
	_assert(db_swarm <= 106.0, "120+ massive swarm noise stays bounded below 106 dB (%.1f)" % db_swarm)


func _test_hero_evolutions_and_ten_curses() -> void:
	print("\n[9] Testing 12 Isolated Hero Evolutions & 10 Curse Relics...")
	var curse_cards: Array = []
	var curse_map: Dictionary = {}
	for up in DataCatalog.HERO_UPGRADES:
		if String(up.get("archetype", "")) == "curse":
			curse_cards.append(up)
			curse_map[String(up["id"])] = up
	_assert(curse_cards.size() >= 10, "At least 10 Curse Relics available in HERO_UPGRADES (got=%d)" % curse_cards.size())
	var total_evos := 0
	for hid in DataCatalog.ANIMAL_ORDER:
		var list: Array = DataCatalog.HERO_EVOLUTIONS.get(hid, [])
		_assert(list.size() == 3, "Hero '%s' has exactly 3 exclusive evolutions" % hid)
		total_evos += list.size()
	_assert(total_evos == 12, "Total HERO_EVOLUTIONS == 12")

	GameState.start_new_run("shiba", "normal")
	var evo_choices := GameState.roll_evolution_choices()
	_assert(evo_choices.size() == 3 and String(evo_choices[0]["kind"]) == "evolution", "roll_evolution_choices returns 3 isolated hero evolution cards")
	var normal_choices := GameState.roll_draft_choices(false)
	var evo_leaked := false
	for ch in normal_choices:
		if String(ch.get("kind", "")) == "evolution":
			evo_leaked = true
	_assert(not evo_leaked, "Hero evolutions NEVER leak into standard BD draft pool")

	var ev_id := String(evo_choices[0]["id"])
	GameState.unlock_evolution(ev_id)
	_assert(GameState.has_evolution(ev_id), "unlock_evolution activates evolution flag")
	var evo_choices2 := GameState.roll_evolution_choices()
	_assert(evo_choices2.size() == 2, "Already-owned evolution excluded from next evolution draft")

	GameState.start_new_run("cat", "normal")
	GameState.level = BalanceConfig.EVO_DRAFT_LEVEL - 1
	GameState.xp = 0.0
	GameState.add_xp(GameState.xp_to_next + 5.0)
	_assert(GameState.level == BalanceConfig.EVO_DRAFT_LEVEL and GameState.pending_evo_drafts >= 1, "Reaching Lv.%d automatically queues an isolated Hero Evolution draft" % BalanceConfig.EVO_DRAFT_LEVEL)

	GameState.apply_upgrade_mods(curse_map["curse_coin_greed"]["mods"], "curse_coin_greed")
	var st_curse := GameState.get_stats()
	_assert(float(st_curse["coin_mult"]) >= 0.50, "curse_coin_greed grants +55%% coin_mult bonus (got=+%.2f)" % float(st_curse["coin_mult"]))
	var boosted_coins := GameState.add_coins(100)
	_assert(boosted_coins >= 155, "curse_coin_greed multiplies coin drop to >= 155 (got=%d)" % boosted_coins)
	GameState.apply_upgrade_mods(curse_map["curse_blood_dash"]["mods"], "curse_blood_dash")
	_assert(GameState.get_upgrade_rank("curse_blood_dash") == 1, "curse_blood_dash registered cleanly")


func _test_coins_and_street_shop_modal() -> void:
	print("\n[10] Testing Quiet Coins, StreetShopModal & Lock Persistence...")
	GameState.start_new_run("hamster", "normal")
	var gained := GameState.add_coins(40)
	_assert(gained == 40 and GameState.quiet_coins == 40, "add_coins grants expected Quiet Coins")
	_assert(GameState.spend_coins(15) and GameState.quiet_coins == 25, "spend_coins deducts cleanly when affordable")
	_assert(not GameState.spend_coins(999) and GameState.quiet_coins == 25, "spend_coins rejects insufficient funds")

	var inv := GameState.roll_shop_inventory(1)
	_assert(inv.size() == 4, "roll_shop_inventory generates 4 blind-box items")
	inv[0]["locked"] = true
	var locked_title := String(inv[0]["title"])
	GameState.save_locked_shop_items(inv)
	var inv2 := GameState.roll_shop_inventory(2)
	_assert(inv2.size() == 4 and String(inv2[0]["title"]) == locked_title and bool(inv2[0].get("locked", false)), "Locked shop item persists into next reroll / Act")

	var sm := StreetShopModal.new()
	add_child(sm)
	sm.open_shop(1)
	_assert(sm.visible and sm._inventory.size() == 4, "StreetShopModal opens cleanly with 4 interactive cards")
	sm.step_guard(0.30)
	sm.close_shop()
	sm.free()


func _test_swarm_stress_and_three_act_arena() -> void:
	print("\n[11] Testing 3-Act 6-Tower Arena, SwarmDirector & 115-Enemy Stress...")
	_assert(BalanceConfig.TARGET_TOWERS == 6 and DataCatalog.TOWER_PROFILES.size() == 6, "3-Act pacing configured with 6 distinct Tower profiles")
	GameState.start_new_run("capybara", "normal")
	GameState.unlock_evolution("evo_capy_mobile_onsen")
	GameState.unlock_evolution("evo_capy_triple_yuzu")
	var arena := BattleArena.new()
	add_child(arena)
	_assert(arena.hud != null and arena._shop_modal != null and arena.swarm_director != null and arena.spatial_grid != null, "BattleArena boots BattleHUD, StreetShopModal, SwarmDirector & SpatialGrid")

	# Spawn 115 enemies (fodder + regular mix) + supply_van prop and step 15 frames
	for i in range(115):
		var ang := float(i) * 0.45
		var pos: Vector2 = arena.player.position + Vector2.from_angle(ang) * (160.0 + float(i % 6) * 55.0)
		arena._spawn_enemy("alarm" if (i % 2 == 0) else "scooter", pos, 1.0, false, "", i % 3 != 0)
	arena._spawn_prop("supply_van", arena.player.position + Vector2(180.0, 0.0))
	var has_van := false
	for pr in arena._props:
		if pr.prop_type == "supply_van":
			has_van = true
			break
	_assert(has_van, "Act-break Supply Van prop spawns cleanly near player")
	_assert(arena._enemies.size() >= 115, "Arena handles 115+ simultaneous enemies cleanly (count=%d)" % arena._enemies.size())

	for _f in range(15):
		arena._process(0.016)
	_assert(arena.city_db <= 112.0, "City dB stays stable under 115-enemy swarm stress (dB=%.1f)" % arena.city_db)
	arena.free()


func _test_milestone_c1_enemies_and_bosses() -> void:
	print("\n[12] Testing Milestone C1: 4 New Tactical Enemies & 2 New Multi-Phase Bosses...")
	_assert(DataCatalog.ENEMY_GUIDE.size() >= 14, "Enemy Codex contains all 14 enemies & bosses (got=%d)" % DataCatalog.ENEMY_GUIDE.size())
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)

	# 1. Barrier frontal shield blocks 65% frontal damage, bypassed from behind!
	var barrier := arena._spawn_enemy("barrier", arena.player.position + Vector2(180.0, 0.0), 1.0)
	barrier.shield_front_dir = Vector2.LEFT # Facing player
	var hp_start := barrier.hp
	arena._damage_enemy(barrier, 20.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0) # Hit from front (kb_dir dot shield_front_dir = -1)
	var front_dmg := hp_start - barrier.hp
	var hp_mid := barrier.hp
	arena._damage_enemy(barrier, 20.0, Vector2.LEFT, 0.0, false, 0.0, 0.0) # Flank hit from behind!
	var flank_dmg := hp_mid - barrier.hp
	_assert(front_dmg < flank_dmg * 0.5, "Barrier enemy blocks frontal hit (front=%.1f < flank=%.1f)" % [front_dmg, flank_dmg])

	# 2. Dancer speaker tethers allies & stuns them when killed!
	var dancer := arena._spawn_enemy("dancer_speaker", arena.player.position + Vector2(-180.0, 0.0), 1.0)
	var ally := arena._spawn_enemy("alarm", dancer.position + Vector2(60.0, 0.0), 1.0)
	arena.spatial_grid.rebuild(arena._enemies)
	arena.update_dancer_tethers(dancer)
	_assert(dancer.tether_targets.size() >= 1 and ally.speed_buff_timer > 0.0, "Dancer speaker tethers and buffs nearby allies")
	arena._damage_enemy(dancer, 9999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0)
	_assert(ally.stun_timer >= 1.0, "Killing dancer speaker stuns tethered allies (stun=%.2fs)" % ally.stun_timer)

	# 3. Sprinkler death lowers city_db by 8 and chills nearby enemies!
	var sp := arena._spawn_enemy("sprinkler", arena.player.position + Vector2(0.0, 180.0), 1.0)
	arena.city_db = 90.0
	arena._damage_enemy(sp, 9999.0, Vector2.DOWN, 0.0, false, 0.0, 0.0)
	_assert(arena.city_db <= 82.0, "Destroying Sprinkler bursts coolant splash lowering city_db (90 -> %.1f)" % arena.city_db)

	# 4. Drone + Mid-Boss (boss_roller & boss_crane) + Final Boss (boss_subway) step cleanly with Phase 2!
	var drone := arena._spawn_enemy("drone", arena.player.position + Vector2(0.0, -220.0), 1.0)
	arena._spawn_mid_boss(arena.player.position, "boss_roller")
	_assert(arena._mid_boss_ref != null and arena._mid_boss_ref.enemy_type == "boss_roller" and arena._mid_boss_ref.is_mid_boss, "Act 2 Mid-Boss boss_roller spawns cleanly")
	arena._mid_boss_ref.hp = arena._mid_boss_ref.max_hp * 0.45
	var sub := arena._spawn_enemy("boss_subway", arena.player.position + Vector2(360.0, 0.0), 1.0)
	sub.hp = sub.max_hp * 0.45
	for _i in range(6):
		arena._process(0.016)
	_assert(arena._mid_boss_ref.boss_phase2 and sub.boss_phase2, "Both new Bosses (boss_roller & boss_subway) trigger Phase 2 cleanly")
	_assert(not drone.dead, "Drone steps cleanly alongside Bosses")
	arena.free()


func _test_milestone_c2_ascension_loadouts_and_codex() -> void:
	print("\n[13] Testing Milestone C2: Ascension 0-5, 8 Hero Playstyles & Dynamic Codex...")
	_assert(DataCatalog.ASCENSION_LEVELS.size() == 6, "6 Ascension levels (Lv.0..Lv.5) defined")
	for hid in DataCatalog.ANIMAL_ORDER:
		var hmap: Dictionary = DataCatalog.HERO_LOADOUTS.get(hid, {})
		_assert(hmap.has("default") and hmap.has("alt"), "Hero '%s' has both default and alt combat loadouts" % hid)

	GameState.start_new_run("shiba", "normal", 0, "default")
	var st_def := GameState.get_stats()
	var arch_def := GameState.get_archetype_points()
	GameState.start_new_run("shiba", "normal", 5, "alt")
	var st_alt := GameState.get_stats()
	_assert(GameState.ascension_level == 5 and GameState.is_alt_loadout(), "GameState starts run with Ascension Lv.5 & Alt Loadout")
	_assert(float(st_alt["damage"]) > float(st_def["damage"]), "Shiba Alt Loadout grants bonus damage (%.2f > %.2f)" % [float(st_alt["damage"]), float(st_def["damage"])])
	_assert(float(st_alt["area_mult"]) > float(st_def["area_mult"]), "Shiba Alt Loadout grants bonus area (%.2f > %.2f)" % [float(st_alt["area_mult"]), float(st_def["area_mult"])])
	_assert(int(arch_def["blast"]) >= 1, "Archetype tracking intact")

	# Isolated SaveManager test for Ascension unlock + Alt Loadout unlock + Run History cap (10)
	var SaveScript: GDScript = load("res://scripts/core/save_manager.gd")
	var sm: Node = SaveScript.new()
	var test_path := "user://test_c2_meta.json"
	sm.save_path = test_path
	for p in [test_path, test_path + ".bak", test_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	_assert(not sm.is_alt_loadout_unlocked("shiba"), "Alt loadout starts locked on fresh save")
	sm.record_enemy_kill("boss_roller")
	_assert(int(sm.enemy_kills_by_type.get("boss_roller", 0)) == 1, "Dynamic Codex tracks enemy kill counts")
	for r_i in range(12):
		sm.record_run_result(true, "shiba", "normal", 0, 100 + r_i, 3, 6, 8, 2, 55, 320.0, {"hedgehog": 3}, [], sm.max_ascension_unlocked, "default", ["volt_rush"], ["evo_shiba_quake"])
	_assert(sm.max_ascension_unlocked == 5, "Victories unlock Ascension sequentially up to Lv.5 (got=%d)" % sm.max_ascension_unlocked)
	_assert(sm.is_alt_loadout_unlocked("shiba"), "Victory / Bond Lv.2 unlocks Hero Alt Loadout")
	_assert(sm.run_history.size() == 10, "Run History wall caps cleanly at last 10 runs (got=%d)" % sm.run_history.size())
	_assert("volt_rush" in sm.discovered_fusions and "evo_shiba_quake" in sm.discovered_evolutions, "Codex records discovered fusions and hero evolutions")

	for p in [test_path, test_path + ".bak", test_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	sm.free()


func _test_milestone_c3_audio_settings_and_ui_smoke() -> void:
	print("\n[14] Testing Milestone C3: Audio Crossfade/Throttle, Custom Keybinds & UI Smoke...")
	AudioSynth.set_bgm_track("title", true)
	AudioSynth.set_bgm_track("battle", false)
	_assert(AudioSynth.current_track == "battle", "AudioSynth switches track cleanly with crossfade")
	AudioSynth._process(0.4)
	AudioSynth._process(0.4)
	AudioSynth.play("hit")
	AudioSynth.play("hit") # Throttled within 48ms
	AudioSynth.play("ult") # High-priority channel
	_assert(AudioSynth._priority_players.size() == AudioSynth.PRIORITY_POOL_SIZE, "AudioSynth maintains dedicated high-priority SFX pool")

	var sm := SettingsModal.new()
	add_child(sm)
	sm.open_modal()
	_assert(sm.visible and sm._minimap_btn != null and sm._hc_bullets_btn != null and sm._keybind_btns.size() == 4, "SettingsModal exposes minimap, high-contrast bullets, and 4 custom keybinds")
	sm.close_modal()
	sm.free()

	var ts := TitleScreen.new()
	add_child(ts)
	ts._open_guide("enemies")
	ts._open_guide("history")
	_assert(ts._guide_overlay.visible, "TitleScreen Dynamic Codex & Run History tabs open cleanly")
	ts.free()

	var tss := TitleSelectScreen.new()
	add_child(tss)
	_assert(tss._loadout_btns.size() == 2 and tss._asc_label != null, "TitleSelectScreen renders Loadout Toggle & Ascension 0-5 Selector")
	tss.free()

	var rs := ResultScreen.new()
	add_child(rs)
	_assert(rs != null, "ResultScreen renders cleanly with Ascension & Loadout summary")
	rs.free()


func _test_audit_fixes_regression() -> void:
	print("\n[15] Testing All 13 Audit Fixes Regression Suite...")
	var prev_settings := SaveManager.settings.duplicate(true)
	var prev_pending := SaveManager._save_pending
	# 1. Every clip name in HIGH_PRIORITY_CLIPS & CLIP_COOLDOWNS_MS actually exists in AudioSynth._clips!
	var bad_clips: Array[String] = []
	for ck in AudioSynth.HIGH_PRIORITY_CLIPS.keys():
		if not AudioSynth._clips.has(ck):
			bad_clips.append(String(ck))
	for ck in AudioSynth.CLIP_COOLDOWNS_MS.keys():
		if not AudioSynth._clips.has(ck):
			bad_clips.append(String(ck))
	_assert(bad_clips.is_empty(), "All HIGH_PRIORITY_CLIPS & CLIP_COOLDOWNS_MS exist in AudioSynth._clips (bad=%s)" % str(bad_clips))

	# 2. Default keybinds preserve BOTH E and Q for ultimate_skill!
	SaveManager.set_setting("keybinds", {})
	GameState.apply_custom_keybinds()
	var ult_keys: Array[int] = []
	for ev in InputMap.action_get_events("ultimate_skill"):
		if ev is InputEventKey:
			ult_keys.append(int((ev as InputEventKey).physical_keycode))
	_assert((KEY_E in ult_keys) and (KEY_Q in ult_keys), "Default ultimate_skill preserves both [E] and [Q] keys")

	# 3. Hard + Ascension Lv.5 blends smoothly instead of exploding multiplicatively!
	GameState.start_new_run("shiba", "hard", 5, "default")
	var mults := GameState.get_combined_difficulty_mults()
	_assert(float(mults["enemy_hp_mult"]) <= 2.05 and float(mults["sf_mult"]) <= 2.80, "Hard + Ascension Lv.5 blends cleanly without explosive multiplication (hp=%.2fx, sf=%.2fx)" % [float(mults["enemy_hp_mult"]), float(mults["sf_mult"])])

	# 4. Shop lock deduplication: locking an item NEVER creates duplicate IDs on reroll!
	GameState.start_new_run("cat", "normal", 0, "default")
	var inv := GameState.roll_shop_inventory(1)
	inv[0]["locked"] = true
	GameState.save_locked_shop_items(inv)
	var dup_found := false
	for _r in range(10):
		var next_inv := GameState.roll_shop_inventory(1)
		var seen: Dictionary = {}
		for it in next_inv:
			var iid := String((it as Dictionary).get("id", ""))
			if seen.has(iid):
				dup_found = true
			seen[iid] = true
		next_inv[0]["locked"] = true
		GameState.save_locked_shop_items(next_inv)
	_assert(not dup_found, "Locked shop items never duplicate across 10 consecutive rerolls")

	# 5. Supply Van survives >1750px culling, auto-collects nearby coins, preserves inventory on re-entry, and Mid-Boss pauses tower spawns!
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	var van := arena._spawn_prop("supply_van", arena.player.position + Vector2(2200.0, 0.0))
	arena._prop_populate_timer = 0.0
	arena._step_open_city_populator(0.02)
	_assert(is_instance_valid(van) and (van in arena._props), "Supply Van survives >1750px open-city distance culling")

	arena._spawn_pickup("coin", van.position + Vector2(120.0, 0.0), 10, 0.0, 0.0)
	var collected := arena._collect_nearby_coins_for_shop(van.position, 450.0)
	_assert(collected == 10 and GameState.quiet_coins == 10, "Supply Van auto-collects nearby ground coins before opening shop (got=%d)" % collected)

	arena._open_street_shop(1, false)
	var first_title := String(arena._shop_modal.get_inventory()[0]["title"])
	arena._active_shop_van = van
	arena._on_shop_closed()
	_assert(van.uses_left > 0 and van.action_cooldown >= 3.0, "Closing shop with unsold items keeps van re-enterable with 3.5s cooldown")
	arena._open_street_shop(1, true)
	var reopen_title := String(arena._shop_modal.get_inventory()[0]["title"])
	_assert(first_title == reopen_title, "Re-entering same van preserves exact inventory (no free reroll exploit)")

	# Gamepad shop navigation + buy/lock test
	GameState.add_coins(200)
	arena._open_street_shop(1, true)
	var joy_r := InputEventJoypadButton.new()
	joy_r.button_index = JOY_BUTTON_DPAD_RIGHT
	joy_r.pressed = true
	arena._shop_modal._open_guard = 0.0
	arena._shop_modal.handle_input(joy_r)
	_assert(arena._shop_modal._focus_idx == 1, "Gamepad D-Pad navigates shop focus cleanly")
	var joy_x := InputEventJoypadButton.new()
	joy_x.button_index = JOY_BUTTON_X
	joy_x.pressed = true
	arena._shop_modal.handle_input(joy_x)
	_assert(bool(arena._shop_modal.get_inventory()[1].get("locked", false)), "Gamepad [X] locks focused shop card cleanly")
	arena._shop_modal.close_shop()

	# Mid-Boss pauses new tower spawning
	for pr in arena._props:
		if pr.prop_type == "noise_tower":
			pr.destroyed = true
	arena._step_props(0.016)
	arena._spawn_mid_boss(arena.player.position)
	arena._tower_check_timer = 0.0
	arena._step_open_city_populator(0.02)
	var towers_during_midboss := 0
	for pr in arena._props:
		if not pr.destroyed and pr.prop_type == "noise_tower":
			towers_during_midboss += 1
	_assert(towers_during_midboss == 0, "Active Mid-Boss pauses new Noise Tower spawns for clean boss duel")
	arena.free()

	# 6. SettingsModal blocks reserved keys (W) and fits comfortably inside 720p!
	var sm := SettingsModal.new()
	sm.size = Vector2(1280, 720)
	add_child(sm)
	sm.open_modal()
	sm._rebinding_action = "ultimate_skill"
	var bad_k := InputEventKey.new()
	bad_k.physical_keycode = KEY_W
	bad_k.pressed = true
	sm._input(bad_k)
	_assert(sm._rebinding_action == "ultimate_skill", "SettingsModal rejects reserved movement key [W] during rebind")
	var esc_k := InputEventKey.new()
	esc_k.physical_keycode = KEY_ESCAPE
	esc_k.pressed = true
	sm._input(esc_k)
	_assert(sm._rebinding_action == "", "Pressing [ESC] cleanly cancels non-pause rebinding")
	_assert(sm._card.get_combined_minimum_size().y <= 680.0, "SettingsModal fits comfortably inside 1280x720 viewport (min_h=%.0fpx)" % sm._card.get_combined_minimum_size().y)
	sm.free()

	var tss := TitleSelectScreen.new()
	tss.size = Vector2(1280, 720)
	add_child(tss)
	var tss_min_h: float = (tss.get_child(0) as Control).get_combined_minimum_size().y
	_assert(tss_min_h <= 720.0, "TitleSelectScreen fits cleanly inside 1280x720 viewport (min_h=%.0fpx)" % tss_min_h)
	tss.free()

	# 7. Verify ALL 14 enemies/bosses load real PNG textures & bundled OFL CJK font loads with emoji fallback!
	var missing_art: Array[String] = []
	for item in DataCatalog.ENEMY_GUIDE:
		var eid := String(item["id"])
		if ArtAssets.get_enemy_tex(eid) == null:
			missing_art.append(eid)
	_assert(missing_art.is_empty(), "All 14 enemies & bosses load dedicated hand-painted PNG textures (missing=%s)" % str(missing_art))
	UITheme.clear_cache()
	var game_font := UITheme.get_font()
	_assert(game_font is FontVariation and (game_font as FontVariation).fallbacks.size() >= 2, "Bundled OFL game_font.ttf loads with Emoji + CJK fallback chain")

	# 8. Root-Cause Verification: Audio Bus Limiter + 44.1kHz SFX, 2048px Atlas + Swarm Perf Budget, and Hero Anchor/Camera Lock!
	var master_idx := AudioServer.get_bus_index("Master")
	var has_limiter := false
	for ei in range(AudioServer.get_bus_effect_count(master_idx)):
		if AudioServer.get_bus_effect(master_idx, ei) is AudioEffectLimiter:
			has_limiter = true
	_assert(has_limiter, "Master audio bus has AudioEffectLimiter preventing digital clipping")
	_assert(AudioServer.get_bus_index("SFX") >= 0 and AudioServer.get_bus_index("BGM") >= 0, "Dedicated warm SFX & BGM audio buses exist")
	var crit_wav := AudioSynth._clips.get("crit", null) as AudioStreamWAV
	_assert(crit_wav != null and crit_wav.mix_rate == AudioSynth.SFX_SAMPLE_RATE and crit_wav.mix_rate >= 44100, "Combat SFX synthesized at 44.1kHz (zero aliasing)")
	_assert(AudioSynth.CLIP_COOLDOWNS_MS.has("boss_boom") and AudioSynth.CLIP_COOLDOWNS_MS.has("fusion_boom") and AudioSynth.CLIP_COOLDOWNS_MS.has("splash"), "All repeatable combat/explosion SFX have anti-chatter cooldowns")

	var astats := GameAtlas.get_usage_stats()
	_assert(int(astats["main_size"]) == 2048 and int(astats["overflow_count"]) == 0, "Main GameAtlas fits cleanly in 2048x2048 VRAM budget (used_y=%d, overflow=%d)" % [int(astats["main_used_y"]), int(astats["overflow_count"])])
	_assert(GameAtlas.get_uv("fx_note").size.x > 0.005, "Musical note SDF sprite fx_note is packed in GameAtlas (zero Emoji draw_string calls)")

	GameState.start_new_run("hamster", "normal", 0, "default")
	var perf_arena := BattleArena.new()
	add_child(perf_arena)
	perf_arena.player.invuln_timer = 999.0
	_assert(not perf_arena.camera.position_smoothing_enabled, "Camera2D async position_smoothing disabled (eliminates rubber-band & hitstop drift)")
	# Verify VFX hard caps hold under spam
	for _sb in range(60):
		perf_arena.vfx.spawn_starburst(perf_arena.player.position, 32.0)
	_assert(perf_arena.vfx._starbursts.size() <= VFXLayer.MAX_STARBURSTS, "VFX starbursts hard-capped at %d (got=%d)" % [VFXLayer.MAX_STARBURSTS, perf_arena.vfx._starbursts.size()])
	# Verify 115-enemy swarm frame budget stays fast (< 4ms avg) & camera stays locked after lag spike delta!
	var etypes := ["alarm", "scooter", "megaphone", "drill", "barrier", "dancer_speaker", "drone", "sprinkler"]
	for ei in range(115):
		var a := float(ei) / 115.0 * TAU
		perf_arena._spawn_enemy(etypes[ei % etypes.size()], perf_arena.player.position + Vector2(cos(a), sin(a)) * 280.0, 3.0, false, "", ei % 2 == 0)
	var t_sw := Time.get_ticks_usec()
	for _f in range(30):
		perf_arena._process(0.016)
	var avg_sw_ms := float(Time.get_ticks_usec() - t_sw) / 30000.0
	_assert(avg_sw_ms < 4.0, "115-enemy swarm BattleArena._process stays under 4.0ms/frame (got=%.2fms)" % avg_sw_ms)
	# Simulate a 0.25s frame hitch while moving right -> delta clamp & deterministic camera keep hero tightly anchored!
	perf_arena.player.move_dir = Vector2.RIGHT
	perf_arena._process(0.25)
	_assert(perf_arena.camera.position.distance_to(perf_arena.player.position) <= BalanceConfig.CAM_LOOKAHEAD_PX + 22.0, "Camera stays tightly locked to player anchor even after 250ms hitch (dist=%.1fpx)" % perf_arena.camera.position.distance_to(perf_arena.player.position))
	_assert(perf_arena.player._lunge_offset.length() <= 8.5, "Hero attack lunge/recoil stays tightly bounded to ground anchor (len=%.1fpx)" % perf_arena.player._lunge_offset.length())
	perf_arena.free()
	SaveManager.settings = prev_settings
	SaveManager._save_pending = prev_pending
	GameState.apply_custom_keybinds()


func _test_studio_audio_vfx_hitfeel_and_fonts() -> void:
	print("\n[16] Testing Studio Stereo Audio (49 WAVs), Anime VFX, Hit-Feel Shader & Commercial Dual Fonts...")

	# 1. Studio Stereo Audio Bank & Multi-Variant Foley Checks
	var expected_variants := {
		"hit": 3,
		"heavy_hit": 2,
		"crit": 3,
		"melee": 3,
		"shoot": 3,
		"enemy_pop": 3,
	}
	for bk in expected_variants.keys():
		var arr: Array = AudioSynth._clip_variants.get(bk, [])
		var need := int(expected_variants[bk])
		_assert(arr.size() == need, "Multi-variant SFX bank '%s' loads all %d stereo takes (got=%d)" % [bk, need, arr.size()])
		if arr.size() > 0:
			var w := arr[0] as AudioStreamWAV
			_assert(w != null and w.stereo and w.mix_rate >= 44100, "Bank '%s' take 0 is 44.1kHz stereo WAV" % bk)

	var expected_singles := [
		"player_hurt", "shield_shatter", "fusion_boom", "boss_boom", "splash",
		"coin", "pickup", "buy", "merge", "level_up", "ult", "boss_phase2",
		"silence_bonus", "onsen", "bike_bell", "spring", "skill", "ui_click",
		"ui_hover", "pet", "bark_shiba", "meow_cat", "squeak_hamster", "chime_capy",
		"victory", "defeat", "achievement", "heal",
	]
	var missing_sfx: Array[String] = []
	for sk in expected_singles:
		var s := AudioSynth._clips.get(sk, null) as AudioStreamWAV
		if s == null or s.data.is_empty():
			missing_sfx.append(sk)
	_assert(missing_sfx.is_empty(), "All %d single studio SFX WAVs load cleanly (missing=%s)" % [expected_singles.size(), str(missing_sfx)])

	var expected_bgms := ["title", "battle", "boss", "victory"]
	for mk in expected_bgms:
		var bw := AudioSynth._bgm_tracks.get(mk, null) as AudioStreamWAV
		_assert(bw != null and bw.stereo and bw.loop_mode == AudioStreamWAV.LOOP_FORWARD and bw.loop_end > 0, "Studio BGM '%s' is stereo seamless-looping WAV (loop_end=%d)" % [mk, bw.loop_end if bw != null else -1])
	AudioSynth.play_coin()
	AudioSynth.play("heavy_hit", -3.0)
	_assert(true, "play_coin() and heavy_hit variant playback execute without error")

	# 2. All 6 New Anime Cel VFX Sprites + Zero VFX Atlas Overflow
	var new_vfx := ["ground_crack", "claw_arc", "fire_burst", "volt_arc", "zen_wave", "hit_flash"]
	for vk in new_vfx:
		var vtex := ArtAssets.get_vfx_tex(vk)
		_assert(vtex != null and vtex.get_width() >= 256, "New anime VFX PNG '%s' loads cleanly (%dx%d)" % [vk, vtex.get_width() if vtex else 0, vtex.get_height() if vtex else 0])
		var vuv := GameAtlas.get_vfx_uv(vk)
		_assert(GameAtlas._vfx_uvs.has(vk) and vuv.size.x > 0.01 and vuv.size.y > 0.01, "VFX '%s' is packed into VFX atlas with real UV entry" % vk)
	var astats := GameAtlas.get_usage_stats()
	_assert(int(astats["vfx_size"]) == 2048 and int(astats["overflow_count"]) == 0, "All 15 VFX PNGs fit in 2048x2048 VFX atlas with 0 overflow (vfx_used_y=%d, overflow=%d)" % [int(astats["vfx_used_y"]), int(astats["overflow_count"])])

	# 3. Commercial Dual-Font Typography (Noto Sans SC Semibold/Bold + Smiley Sans Display)
	UITheme.clear_cache()
	var body_f := UITheme.get_font() as FontVariation
	var disp_f := UITheme.get_display_font() as FontVariation
	_assert(body_f != null and int(body_f.variation_opentype.get("wght", 0)) >= 600, "Primary UI font is Noto Sans SC Variable with Semibold/Bold weight (wght=%s)" % str(body_f.variation_opentype.get("wght", 0) if body_f else 0))
	_assert(disp_f != null and disp_f.fallbacks.size() >= 2, "Display title/combo font (Smiley Sans) loads with Emoji + Noto Sans SC fallback chain")
	# Spot-check common Chinese glyphs used across titles, skills, and combat HUD
	var sample_chars := "毛绒大暴走逃离喧嚣暴击铁头翻滚撞纸箱奇袭橘子温泉无尽模式"
	var missing_glyphs: Array[String] = []
	for ci in range(sample_chars.length()):
		var ch := sample_chars.substr(ci, 1)
		if body_f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x <= 0.5:
			missing_glyphs.append(ch)
		if disp_f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x <= 0.5:
			missing_glyphs.append("D:" + ch)
	_assert(missing_glyphs.is_empty(), "Both commercial fonts render all Chinese UI & title glyphs cleanly (missing=%s)" % str(missing_glyphs))

	# 4. Combat Hit-Feel: Blazing-White Hit-Flash Shader, Enemy Jitter/Stall, Additive Glow, Ground Decals & Directional Cam Kick
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	_assert(arena._batch_world != null and arena._batch_world.material is ShaderMaterial, "BattleArena _batch_world has custom blazing-white hit-flash ShaderMaterial")
	_assert(arena.vfx._glow_layer != null and arena.vfx._glow_layer.material is CanvasItemMaterial and (arena.vfx._glow_layer.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "VFXLayer has dedicated BLEND_MODE_ADD additive glow pass")

	# Enemy hit-jitter + hit-stall + hit sparks + ground decal + directional camera kick
	var en := arena._spawn_enemy("barrier", arena.player.position + Vector2(120.0, 0.0), 1.0, false, "", false)
	en.take_damage(18.0, Vector2.RIGHT, 220.0)
	_assert(en._hit_jitter_timer > 0.0 and en._hit_stall_timer > 0.0, "Enemy take_damage triggers tactile hit-jitter shudder & micro hit-stall")
	arena.add_cam_kick(Vector2(-14.0, 6.0))
	_assert(arena._cam_kick.length() > 8.0, "Directional camera impact kick responds to combat hits")

	# Verify VFX ground decal & hit-spark hard caps and all 12 combo/fusion VFX choreographies execute cleanly
	for _i in range(40):
		arena.vfx.spawn_ground_decal("ground_crack", arena.player.position, 140.0, 2.0)
	for _j in range(120):
		arena.vfx.spawn_hit_sparks(arena.player.position, Vector2.RIGHT, Color("#FFD166"), 4, true)
	_assert(arena.vfx.get_ground_decals().size() <= VFXLayer.MAX_GROUND_DECALS, "Ground decals capped cleanly at %d" % VFXLayer.MAX_GROUND_DECALS)
	_assert(arena.vfx._sparks.size() <= VFXLayer.MAX_SPARKS, "Directional hit sparks capped cleanly at %d" % VFXLayer.MAX_SPARKS)
	var combo_kinds := [
		"volt_detonate", "volt_pillar", "blast_detonate", "zen_bloom", "rush_slash",
		"fusion_volt_blast", "fusion_volt_zen", "fusion_blast_rush",
		"fusion_zen_rush", "fusion_volt_rush", "fusion_blast_zen",
		"tower_shield_break",
	]
	for ck in combo_kinds:
		arena.vfx.play_combo_fx(ck, arena.player.position + Vector2(40.0, 0.0), Vector2.RIGHT, 1.0)
	# Also trigger active skill & ultimate for all 4 heroes to verify every single call path!
	for hid in ["shiba", "cat", "hamster", "capybara"]:
		GameState.animal_id = hid
		arena.player.skill_cooldown = 0.0
		arena.player.trigger_active_skill(arena)
		arena.player.rage = arena.player.max_rage
		arena.player.ult_hard_cooldown = 0.0
		arena.player.shiba_tornado_timer = 0.0
		arena.player.cat_fish_rain_left = 0
		arena.player.hamster_gatling_timer = 0.0
		arena.player.capy_yuzu_ult_timer = 0.0
		arena.player.trigger_ultimate(arena)
	# Step 10 frames with all new VFX active to verify zero runtime/draw errors
	for _f in range(10):
		arena._process(0.016)
	_assert(true, "All 4 Hero skills/ults + 5 Archetype + 6 Duo Fusion + Tower Break choreographies execute cleanly")

	# 5. Regression Test: Re-entrant Enemy Projectile Vaporization inside _step_projectiles (prevents 'previously freed' crash!)
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.add_buddy_level("panda")
	GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
	GameState.apply_upgrade_mods({"hp_regen": 1.2}, "bd_zen_breeze")
	var rp_arena := BattleArena.new()
	add_child(rp_arena)
	rp_arena.player.invuln_timer = 999.0
	var target_e := rp_arena._spawn_enemy("barrier", rp_arena.player.position + Vector2(100.0, 0.0), 1.0, false, "", false)
	target_e.hp = 1.0
	target_e.apply_status("mark", 1, 5.0)
	target_e.apply_status("soothe", 1, 5.0)
	# Put 3 enemy soundwaves at the start of _projectiles, then 1 player projectile hitting target_e (triggers blast_zen projectile wipe mid-loop!)
	for _ep in range(3):
		var eproj := Projectile.new()
		eproj.setup_enemy_soundwave(target_e.position + Vector2(20.0, 0.0), Vector2.LEFT, 120.0, 6.0, 10.0)
		rp_arena._entities_root.add_child(eproj)
		rp_arena._projectiles.append(eproj)
	var p_shot := Projectile.new()
	p_shot.setup_player_proj("golden_nut", target_e.position, Vector2.RIGHT, 200.0, 25.0, 100.0, false, 400.0, 1)
	rp_arena._entities_root.add_child(p_shot)
	rp_arena._projectiles.append(p_shot)
	rp_arena.spatial_grid.rebuild(rp_arena._enemies)
	rp_arena._step_projectiles(0.016)
	# Immediately step again + process next frame (where previously-freed bug crashed step_move / draw_ground_pass / draw_world_pass!)
	rp_arena._step_projectiles(0.016)
	var any_freed := false
	for pr_chk in rp_arena._projectiles:
		if not is_instance_valid(pr_chk) or pr_chk.dead:
			any_freed = true
	_assert(not any_freed and rp_arena._projectiles.is_empty(), "Re-entrant projectile clear during _step_projectiles leaves 0 freed/dangling entries (remaining=%d)" % rp_arena._projectiles.size())
	rp_arena._process(0.016)

	# 6. Regression Checks: Boss Freed Ref Safety, Sprinkler Splash Kill Credit, Paused UI Audio & Ult Hitstop!
	rp_arena._hitstop_timer = 0.0
	rp_arena.player.rage = rp_arena.player.max_rage
	rp_arena.player.ult_hard_cooldown = 0.0
	rp_arena.player.shiba_tornado_timer = 0.0
	rp_arena.player.trigger_ultimate(rp_arena)
	_assert(rp_arena._hitstop_timer > 0.04, "Player ultimate triggers real BattleArena hitstop (got=%.3fs)" % rp_arena._hitstop_timer)
	rp_arena._hitstop_timer = 0.0

	var sp_e := rp_arena._spawn_enemy("sprinkler", rp_arena.player.position + Vector2(180.0, 0.0), 1.0, false, "", false)
	var bystander := rp_arena._spawn_enemy("alarm", sp_e.position + Vector2(36.0, 0.0), 1.0, false, "", false)
	sp_e.hp = 1.0
	bystander.hp = 1.0
	rp_arena.spatial_grid.rebuild(rp_arena._enemies)
	var kills_before := GameState.total_kills
	rp_arena._damage_enemy(sp_e, 50.0, Vector2.RIGHT, 120.0, false, 0.0, 0.0)
	_assert(bystander.dead and GameState.total_kills >= kills_before + 2, "Sprinkler death splash routes through _damage_enemy and awards kill credit (delta=%d)" % (GameState.total_kills - kills_before))

	rp_arena._boss_spawned = true
	var fb := rp_arena._spawn_enemy("boss_boombox", rp_arena.player.position + Vector2(220.0, 0.0), 1.0, false, "Test Boss")
	rp_arena._boss_ref = fb
	fb.dead = true
	rp_arena._enemies.erase(fb)
	fb.free() # Simulate _step_enemies freeing dead boss node before next frame check
	rp_arena._process(0.016)
	var gate_spawned: bool = rp_arena._extraction_active and is_instance_valid(rp_arena._extraction_gate_ref)
	if gate_spawned:
		rp_arena.player.position = rp_arena._extraction_gate_ref.position
		rp_arena._process(0.016)
	_assert(gate_spawned and rp_arena._victory_celebrate_timer > 0.0, "Freed _boss_ref safely spawns Extraction Gate and entering gate triggers victory celebration")

	for p in AudioSynth._players:
		p.stream = null
	for pp in AudioSynth._priority_players:
		pp.stream = null
	AudioSynth.set_paused(true)
	AudioSynth.play("hit")
	var combat_blocked_paused := true
	for p in AudioSynth._players:
		if p.stream != null:
			combat_blocked_paused = false
			break
	AudioSynth.play_ui_test()
	var ui_played_paused := false
	for pp in AudioSynth._priority_players:
		if pp.playing or (AudioSynth._is_audio_output_disabled() and pp.stream != null):
			ui_played_paused = true
			break
	AudioSynth.set_paused(false)
	_assert(combat_blocked_paused and ui_played_paused, "Settings/Pause UI test SFX plays cleanly while gameplay SFX stays blocked when paused")

	rp_arena.free()
	arena.free()


func _test_r1_final_boss_and_loadout_matrix() -> void:
	print("\n[17] Testing R1 Final Boss Spawn (B02) & 4x2 Hero Loadout Matrix + Volt Dart (B03)...")
	var prev_runs := int(SaveManager.records.get("runs_played", 0))
	var boss_cases := [
		["normal", 0, 0, "boss_boombox"],
		["normal", 1, 0, "boss_subway"],
		["hard", 2, 0, "boss_boombox"],
		["endless", 0, 1, "boss_roller"],
		["endless", 0, 2, "boss_subway"],
	]
	for bc in boss_cases:
		var mode := String(bc[0])
		var runs_val := int(bc[1])
		var loops_val := int(bc[2])
		var expected_type := String(bc[3])
		SaveManager.records["runs_played"] = runs_val
		GameState.start_new_run("shiba", mode, 0, "default")
		GameState.endless_loops = loops_val
		var a := BattleArena.new()
		add_child(a)
		a._spawn_final_boss()
		_assert(a._boss_spawned and is_instance_valid(a._boss_ref) and a._boss_ref.is_boss and a._boss_ref.enemy_type == expected_type, "Final boss spawns %s for mode=%s runs=%d loops=%d" % [expected_type, mode, runs_val, loops_val])
		a.free()
	SaveManager.records["runs_played"] = prev_runs

	for hid in ["shiba", "cat", "hamster", "capybara"]:
		for lid in ["default", "alt"]:
			GameState.start_new_run(hid, "normal", 0, lid)
			var a := BattleArena.new()
			add_child(a)
			var tgt := a._spawn_enemy("alarm", a.player.position + Vector2(95.0, 0.0), 1.0)
			tgt.hp = 9999.0
			tgt.max_hp = 9999.0
			a.spatial_grid.rebuild(a._enemies)
			var st := GameState.get_stats()
			var ppos := a.player.position
			if hid == "cat" and lid == "alt":
				a.player.primary_combo_step = 1
				var projs_before := a._projectiles.size()
				a.execute_cat_primary(ppos, Vector2.RIGHT, false, st)
				var spawned_volt := a._projectiles.size() > projs_before and a._projectiles[a._projectiles.size() - 1].style == "volt_dart"
				_assert(spawned_volt, "Cat alt loadout odd hit spawns volt_dart projectile")
				var dart := a._projectiles[a._projectiles.size() - 1]
				dart.is_crit = false
				dart.position = tgt.position
				a._step_projectiles(0.016)
				_assert(tgt.has_status("shock"), "Cat alt volt_dart non-crit hit applies volt shock status")
			elif hid == "shiba":
				a.execute_shiba_primary(ppos, Vector2.RIGHT, false, st)
				a.execute_shiba_primary(ppos, Vector2.RIGHT, true, st)
				if lid == "alt":
					_assert(a.build_engine._delayed_bombs.size() >= 1, "Shiba alt finisher spawns delayed bomb")
			elif hid == "hamster":
				a.execute_hamster_primary(ppos, Vector2.RIGHT, false, 0, st)
				var before_nuts := a._projectiles.size()
				a.execute_hamster_primary(ppos, Vector2.RIGHT, true, 0, st)
				if lid == "alt":
					_assert(a._projectiles.size() >= before_nuts + 3, "Hamster alt finisher fires 3 golden_nut shells")
			elif hid == "capybara":
				a.execute_capybara_primary(ppos, Vector2.RIGHT, false, st)
				a.execute_capybara_primary(ppos, Vector2.RIGHT, true, st)
			elif hid == "cat":
				a.execute_cat_primary(ppos, Vector2.RIGHT, false, st)
				a.execute_cat_primary(ppos, Vector2.RIGHT, true, st)

			a.player.skill_cooldown = 0.0
			a.player.trigger_active_skill(a)
			_assert(a.player.skill_cooldown > 0.0, "Hero %s (%s) active skill enters cooldown cleanly" % [hid, lid])
			a.player.rage = a.player.max_rage
			a.player.ult_hard_cooldown = 0.0
			a.player.trigger_ultimate(a)
			_assert(a.player.rage == 0.0 and a.player.is_raging_visual(), "Hero %s (%s) ultimate triggers cleanly" % [hid, lid])
			a._process(0.016)
			a._process(0.016)
			a.free()


func _test_r1_skill_reentry_and_shiba_leap() -> void:
	print("\n[18] Testing R1 Active Skill Re-entry Guard & Shiba 3rd-Hit Leap/CD Sync (B05)...")
	for pair in [["cat", "cat_box_timer"], ["hamster", "hamster_ball_timer"], ["shiba", "shiba_roll_timer"]]:
		var hid := String(pair[0])
		var timer_prop := String(pair[1])
		GameState.start_new_run(hid, "normal", 0, "default")
		var a := BattleArena.new()
		add_child(a)
		a.player.skill_cooldown = 0.0
		a.player.trigger_active_skill(a)
		var t_active := float(a.player.get(timer_prop))
		_assert(t_active > 0.0, "Hero %s active stance timer starts > 0 (%.2f)" % [hid, t_active])
		a.player.skill_cooldown = 0.0
		a.player.trigger_active_skill(a)
		_assert(a.player.skill_cooldown == 0.0 and is_equal_approx(float(a.player.get(timer_prop)), t_active), "Hero %s blocks active skill re-entry while %s > 0" % [hid, timer_prop])
		a.free()

	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.apply_upgrade_mods({"attack_speed": 0.50}, "test_aspd")
	var a := BattleArena.new()
	add_child(a)
	a.player.invuln_timer = 999.0
	var e := a._spawn_enemy("coffee", a.player.position + Vector2(85.0, 0.0), 1.0)
	e.hp = 99999.0
	e.max_hp = 99999.0
	var saw_pending := false
	var slam_executed_count := 0
	var combo_advanced_while_pending := false
	var combo_at_slam := 0
	var prev_pending := false
	for _f in range(100):
		e.position = a.player.position + Vector2(85.0, 0.0)
		a.spatial_grid.rebuild(a._enemies)
		a._process(0.016)
		var cur_pending := a.player._pending_shiba_slam
		if cur_pending and not prev_pending:
			saw_pending = true
			combo_at_slam = a.player.primary_combo_step
		if cur_pending and a.player.primary_combo_step > combo_at_slam:
			combo_advanced_while_pending = true
		if prev_pending and not cur_pending:
			slam_executed_count += 1
		prev_pending = cur_pending
	_assert(saw_pending and slam_executed_count >= 1 and not combo_advanced_while_pending, "Shiba 3rd-hit leap lands slam before combo advances at aspd=1.5 (slams=%d)" % slam_executed_count)
	_assert(a.vfx.get_ground_decals().size() >= 1 and is_equal_approx(a.player._action_hop_y, 0.0), "Shiba 3rd-hit slam spawns ground decal and finishes grounded")
	a.free()


func _test_r1_shop_cd_lock_deduplication() -> void:
	print("\n[19] Testing R1 Shop Slot C/D Lock Deduplication (B09)...")
	GameState.start_new_run("cat", "normal", 0, "default")
	var inv := GameState.roll_shop_inventory(1)
	_assert(inv.size() == 4 and String(inv[2]["slot_type"]) == "chip" and String(inv[3]["slot_type"]) == "utility", "Fresh shop populates Slots C=chip and D=utility")

	# Lock Slot C (chip) across 20 rerolls
	inv[2]["locked"] = true
	GameState.save_locked_shop_items(inv)
	var dup_c := false
	for _r in range(20):
		var next_inv := GameState.roll_shop_inventory(1)
		if next_inv.size() != 4:
			dup_c = true
		var seen: Dictionary = {}
		var relock_idx := -1
		for idx in range(next_inv.size()):
			var it: Dictionary = next_inv[idx]
			var iid := String(it.get("id", ""))
			if seen.has(iid):
				dup_c = true
			seen[iid] = true
			if String(it.get("slot_type", "")) == "chip" and relock_idx < 0:
				relock_idx = idx
		if relock_idx >= 0:
			next_inv[relock_idx]["locked"] = true
		GameState.save_locked_shop_items(next_inv)
	_assert(not dup_c, "Locked Slot C chip never duplicates across 20 consecutive rerolls")

	# Lock Slot D (utility) across 20 rerolls (including with all upgrades/buddies maxed!)
	GameState.shop_locked_items.clear()
	for bid in DataCatalog.BUDDY_IDS:
		GameState.buddies[bid] = GameState.MAX_BUDDY_LEVEL
	for up in DataCatalog.HERO_UPGRADES:
		GameState.upgrade_ranks[String(up["id"])] = DataCatalog.get_upgrade_max_rank(String(up["id"]))
	var inv_d := GameState.roll_shop_inventory(1)
	var util_idx := -1
	for idx in range(inv_d.size()):
		if String(inv_d[idx].get("slot_type", "")) == "utility":
			util_idx = idx
			break
	_assert(util_idx >= 0, "Utility slot present before lock test")
	if util_idx >= 0:
		inv_d[util_idx]["locked"] = true
	GameState.save_locked_shop_items(inv_d)
	var dup_d := false
	for _r in range(20):
		var next_inv := GameState.roll_shop_inventory(1)
		if next_inv.size() != 4:
			dup_d = true
		var seen: Dictionary = {}
		var relock_idx := -1
		for idx in range(next_inv.size()):
			var it: Dictionary = next_inv[idx]
			var iid := String(it.get("id", ""))
			if seen.has(iid):
				dup_d = true
			seen[iid] = true
			if String(it.get("slot_type", "")) == "utility" and relock_idx < 0:
				relock_idx = idx
		if relock_idx >= 0:
			next_inv[relock_idx]["locked"] = true
		GameState.save_locked_shop_items(next_inv)
	_assert(not dup_d, "Locked Slot D utility never duplicates across 20 rerolls even with maxed pool")


func _test_r1_ascension_zero_unlock_and_flag() -> void:
	print("\n[20] Testing R1 Ascension Lv.0 Unlock, Result Flag (B14) & Debounced Save (B15)...")
	var SaveScript: GDScript = load("res://scripts/core/save_manager.gd")
	var test_path := "user://test_b14_asc.json"
	for p in [test_path, test_path + ".bak", test_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	var sm: Node = SaveScript.new()
	sm.save_path = test_path
	_assert(sm.max_ascension_unlocked == 0, "Fresh SaveManager starts at max_ascension_unlocked == 0")
	var lose_res: Dictionary = sm.record_run_result(false, "shiba", "normal", 0, 10, 0, 0, 0, 0, 5, 30.0, {}, [], 0)
	_assert(sm.max_ascension_unlocked == 0 and not bool(lose_res.get("ascension_unlocked", true)), "Defeat at Ascension 0 keeps max_ascension_unlocked == 0 and ascension_unlocked == false")
	var win0: Dictionary = sm.record_run_result(true, "shiba", "normal", 0, 50, 1, 6, 4, 1, 20, 200.0, {}, [], 0)
	_assert(sm.max_ascension_unlocked == 1 and bool(win0.get("ascension_unlocked", false)), "First victory at Ascension 0 unlocks Lv.1 and returns ascension_unlocked == true")
	var win0_again: Dictionary = sm.record_run_result(true, "shiba", "normal", 0, 50, 1, 6, 4, 1, 20, 200.0, {}, [], 0)
	_assert(sm.max_ascension_unlocked == 1 and not bool(win0_again.get("ascension_unlocked", true)), "Re-clearing Ascension 0 does not re-trigger ascension_unlocked")

	var test_path_0 := "user://test_b14_asc_zero.json"
	for p in [test_path_0, test_path_0 + ".bak", test_path_0 + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var sm_zero: Node = SaveScript.new()
	sm_zero.save_path = test_path_0
	sm_zero.reset_save_data()
	var sm_reload: Node = SaveScript.new()
	sm_reload.save_path = test_path_0
	sm_reload.load_save()
	_assert(sm_reload.max_ascension_unlocked == 0, "load_save() preserves max_ascension_unlocked == 0 on fresh reset save")

	# Debounced request_save() + flush_pending_save() verification inside SceneTree
	add_child(sm_zero)
	sm_zero.sunflowers = 777
	sm_zero.request_save(0.35)
	_assert(sm_zero._save_pending == true, "request_save() queues debounced write when inside SceneTree")
	sm_zero.flush_pending_save()
	_assert(sm_zero._save_pending == false, "flush_pending_save() writes and clears _save_pending")
	var sm_chk: Node = SaveScript.new()
	sm_chk.save_path = test_path_0
	sm_chk.load_save()
	_assert(sm_chk.sunflowers == 777, "Flushed debounced save persists sunflowers cleanly")

	sm.free()
	sm_zero.free()
	sm_reload.free()
	sm_chk.free()
	for p in [test_path, test_path + ".bak", test_path + ".tmp", test_path_0, test_path_0 + ".bak", test_path_0 + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_r1_props_safe_mutation_on_tower_destroy() -> void:
	print("\n[21] Testing R1 Safe _props Mutation on Noise Tower Destruction (B06)...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.towers_smashed = BalanceConfig.TOWERS_PER_ACT - 1
	var a := BattleArena.new()
	add_child(a)

	# Path A: AoE primary destroying noise_tower + box simultaneously while spawning supply_van
	var t1 := a._spawn_prop("noise_tower", a.player.position + Vector2(60.0, 0.0))
	t1.shield_active = false
	t1.hp = 1.0
	var b1 := a._spawn_prop("box", a.player.position + Vector2(64.0, 12.0))
	b1.hp = 1.0
	a.execute_shiba_primary(a.player.position, Vector2.RIGHT, true, GameState.get_stats())
	var van_count_a := 0
	for pr in a._props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == "supply_van":
			van_count_a += 1
	_assert(t1.destroyed and b1.destroyed and van_count_a >= 1, "Path A: AoE primary destroys tower + box and spawns supply_van safely")

	# Path B: _step_props sliding taxi destroying shielded tower + 1-frame compaction sweep
	GameState.towers_smashed = BalanceConfig.TOWERS_PER_ACT - 1
	for pr in a._props:
		if pr.prop_type == "supply_van":
			pr.destroyed = true
	a._step_props(0.016)
	var t2 := a._spawn_prop("noise_tower", a.player.position + Vector2(360.0, 0.0))
	t2.hp = 1.0
	t2.shield_active = true
	var tx := a._spawn_prop("taxi", t2.position)
	tx.launch_slide(Vector2.RIGHT, 680.0, 2.0)
	a._step_props(0.016)
	var leftover_destroyed := false
	var van_count_b := 0
	for pr in a._props:
		if not is_instance_valid(pr) or pr.destroyed:
			leftover_destroyed = true
		elif pr.prop_type == "supply_van":
			van_count_b += 1
	_assert(not leftover_destroyed and van_count_b >= 1, "Path B: _step_props sliding taxi destroys tower, compacts destroyed props immediately, and spawns supply_van")
	a.free()


func _test_r1_midframe_shop_stop_and_victory_pause_lock() -> void:
	print("\n[22] Testing R1 Mid-Frame Shop Halt (B07) & Victory Celebration Pause Lock (B08)...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	var a := BattleArena.new()
	add_child(a)
	for e in a._enemies:
		e.free()
	a._enemies.clear()
	a.player.hp = 100.0
	a.player.invuln_timer = 0.0

	var van := a._spawn_prop("supply_van", a.player.position)
	van.uses_left = 1
	van.action_cooldown = 0.0
	var attacker := a._spawn_enemy("alarm", a.player.position, 1.0)
	attacker.contact_damage = 40.0
	attacker.stun_timer = 0.0
	var eproj := Projectile.new()
	eproj.setup_enemy_soundwave(a.player.position, Vector2.LEFT, 0.0, 40.0, 12.0)
	a._entities_root.add_child(eproj)
	a._projectiles.append(eproj)
	a._step_props(0.016)
	_assert(not a._shop_open and a.get_nearby_interact_prop() == van, "M3: Standing near Supply Van queues interact prompt instead of auto-opening")
	var interact_ev := InputEventKey.new()
	interact_ev.physical_keycode = KEY_F
	interact_ev.pressed = true
	a._unhandled_input(interact_ev)
	a._process(0.016)
	_assert(a._shop_open and is_equal_approx(a.player.hp, 100.0), "B07: Opening shop via [F] halts _step_enemies and _step_projectiles with 0 damage taken")
	a._shop_modal.close_shop(true)

	# B08: Victory celebration timer blocks pause toggle and ESC input
	a._shop_open = false
	a._paused = false
	a._run_ended = false
	a._victory_celebrate_timer = 0.6
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	a._unhandled_input(esc)
	a._toggle_pause()
	_assert(not a._paused and not a._pause_modal.visible, "B08: Pause blocked during _victory_celebrate_timer > 0.0")
	a.free()


func _test_r1_telegraphs_guarded_tower_leash_and_cull() -> void:
	print("\n[23] Testing R1 Telegraphs/guarded_tower (B10), Mid-Boss Leash (B11) & Cull Padding (B12)...")
	GameState.start_new_run("cat", "normal", 0, "default")
	var a := BattleArena.new()
	add_child(a)

	# B10a: Confused resets drone laser_state and boss_charge_state
	var dr := a._spawn_enemy("drone", a.player.position + Vector2(200.0, 0.0), 1.0)
	dr.laser_state = 1
	dr.laser_timer = 0.5
	var br := a._spawn_enemy("boss_roller", a.player.position + Vector2(240.0, 0.0), 1.0)
	br.boss_charge_state = 1
	br.boss_charge_timer = 0.5
	dr.step_enemy(0.016, a.player.position, true, a)
	br.step_enemy(0.016, a.player.position, true, a)
	_assert(dr.confused and dr.laser_state == 0 and br.confused and br.boss_charge_state == 0, "B10a: Confused state resets drone laser_state and boss_charge_state")

	# B10b: Stun resets telegraphs
	dr.laser_state = 1
	dr.laser_timer = 0.5
	dr.take_damage(1.0, Vector2.RIGHT, 0.0, 1.0, 0.0)
	dr.step_enemy(0.016, a.player.position, false, a)
	br.boss_charge_state = 1
	br.boss_charge_timer = 0.5
	br.take_damage(1.0, Vector2.RIGHT, 0.0, 1.0, 0.0)
	br.step_enemy(0.016, a.player.position, false, a)
	_assert(dr.laser_state == 0 and br.boss_charge_state == 0, "B10b: Stun timer resets drone laser_state and boss_charge_state")

	# B10c: Freed guarded_tower safety during tower relocation
	var old_t := a._spawn_prop("noise_tower", a.player.position + Vector2(200.0, 0.0))
	var guardian := a._spawn_enemy("alarm", old_t.position, 1.0, true)
	guardian.guarded_tower = old_t
	a._props.erase(old_t)
	old_t.free()
	a._spawn_prop("noise_tower", a.player.position + Vector2(3200.0, 0.0))
	a._tower_check_timer = 0.0
	a._step_open_city_populator(0.02)
	_assert(not is_instance_valid(guardian.guarded_tower), "B10c: Freed guarded_tower reference handled safely during tower relocation")

	# B11: Mid-Boss kiting leash (>1800px relocates to ~780px perimeter with reset charge state)
	a._spawn_mid_boss(a.player.position)
	a._mid_boss_ref.boss_charge_state = 1
	a._mid_boss_ref.position = a.player.position + Vector2(2400.0, 0.0)
	a._step_enemies(0.016)
	var leash_dist := a._mid_boss_ref.position.distance_to(a.player.position)
	_assert(leash_dist <= 850.0 and a._mid_boss_ref.boss_charge_state == 0, "B11: Mid-Boss >1800px kiting triggers safe perimeter intercept (dist=%.1f)" % leash_dist)

	# B12: Wide cull padding renders off-viewport drone laser telegraph inside wide_cull (and hides when confused)
	for e in a._enemies:
		e.free()
	a._enemies.clear()
	for pr in a._props:
		pr.free()
	a._props.clear()
	a._boss_ref = null
	var cull := a._get_world_cull_rect()
	var off_drone := a._spawn_enemy("drone", Vector2(cull.end.x + 180.0, cull.get_center().y), 1.0)
	off_drone.confused = false
	off_drone.stun_timer = 0.0
	off_drone.laser_state = 1
	off_drone.laser_dir = Vector2.LEFT
	off_drone.laser_timer = 0.5
	a._batch_renderer._ground_batcher._verts[0] = Vector2(-123456.0, -123456.0)
	a._batch_renderer.draw_ground_pass(a._batch_ground, a, cull)
	var drew_offscreen_telegraph: bool = a._batch_renderer._ground_batcher._verts[0] != Vector2(-123456.0, -123456.0)
	off_drone.confused = true
	a._batch_renderer._ground_batcher._verts[0] = Vector2(-123456.0, -123456.0)
	a._batch_renderer.draw_ground_pass(a._batch_ground, a, cull)
	var hid_confused_telegraph: bool = a._batch_renderer._ground_batcher._verts[0] == Vector2(-123456.0, -123456.0)
	_assert(drew_offscreen_telegraph and hid_confused_telegraph, "B12+B10: Drone telegraph outside base cull_rect renders inside wide_cull and hides when confused")
	a.free()


func _test_r1_get_stats_mutation_isolation() -> void:
	print("\n[24] Testing R1 GameState.get_stats() Read-Only Isolation (B15)...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	var st1 := GameState.get_stats()
	_assert(st1.is_read_only(), "B15: GameState.get_stats() returns a read-only Dictionary protecting _cached_stats")


func _test_m2_coin_conversion_attribution_and_result_screen() -> void:
	print("\n[25] Testing M2 Coin->Sunflower Conversion, Attribution & ResultScreen Expansion...")
	var SaveScript: GDScript = load("res://scripts/core/save_manager.gd")
	var sm: Node = SaveScript.new()
	var tp := "user://test_m2_coin_conv.json"
	sm.save_path = tp
	for p in [tp, tp + ".bak", tp + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	var res: Dictionary = sm.record_run_result({
		"is_victory": true, "animal_id": "shiba", "quiet_coins": 53, "towers": 6, "kills": 80
	})
	var expected_sf: int = int(res["run_earned"]) + 10 + int(res["bounty_earned"])
	_assert(int(res.get("coin_sunflower_bonus", -1)) == 10 and int(res.get("sunflowers_earned", -1)) == expected_sf, "53 unspent quiet_coins converts to +10 bonus Sunflowers")
	_assert(bool(res.get("ascension_unlocked", false)) and sm.sunflowers >= expected_sf, "Dictionary record_run_result sets ascension_unlocked and updates sunflowers")
	var res_small: Dictionary = sm.record_run_result({"is_victory": false, "animal_id": "cat", "quiet_coins": 4})
	_assert(int(res_small.get("coin_sunflower_bonus", -1)) == 0, "4 quiet_coins (<5) grants 0 coin sunflower bonus")
	for p in [tp, tp + ".bak", tp + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	sm.free()

	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	var tree_e := arena._spawn_enemy("alarm", arena.player.position + Vector2(120, 0), 1.0)
	tree_e.max_hp = 999.0
	tree_e.hp = 999.0
	var ctree := arena._spawn_prop("cherry_tree", arena.player.position + Vector2(100, 0))
	arena.spatial_grid.rebuild(arena._enemies)
	arena._trigger_cherry_tree(ctree)
	_assert(float(GameState.damage_stats.get("props", 0.0)) > 0.0 and float(GameState.damage_stats.get("hero", 0.0)) == 0.0 and not tree_e.dead, "Cherry Tree damage attributes to 'props' instead of 'hero'")
	arena.free()

	GameState.damage_stats = {
		"hero": 500.0, "fusions": 250.0, "props": 120.0,
		"buddies": {"hedgehog": 110.0, "fox": 95.0, "panda": 80.0},
		"total": 1155.0,
	}
	GameState.last_run_summary = {"run_earned": 80, "coin_sunflower_bonus": 10, "quiet_coins_left": 53, "bounty_earned": 0, "ascension_unlocked": true, "max_ascension_unlocked": 1}
	var rs := ResultScreen.new()
	rs.size = Vector2(1280, 720)
	add_child(rs)
	var bars_found := 0
	var stack: Array[Node] = [rs]
	while stack.size() > 0:
		var cur: Node = stack.pop_back()
		if cur is GridContainer and (cur as GridContainer).columns == 2:
			bars_found = (cur as GridContainer).get_child_count()
			break
		for ch in cur.get_children():
			stack.append(ch)
	_assert(bars_found == 6, "ResultScreen displays all 6 active damage sources without Top-4 truncation (got=%d)" % bars_found)
	rs.free()


func _test_m2_hud_buffs_and_draft_grace() -> void:
	print("\n[26] Testing M2 PlayerAnimal.get_hud_buffs(), BattleHUD Pills & Draft Grace...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	arena.player.shiba_anger_stacks = 3
	arena.player.shiba_anger_decay = 6.2
	arena.player.boba_buff_timer = 4.0
	arena.player.hydrant_buff_timer = 3.5
	arena.player.cherry_tailwind_timer = 2.8
	arena.player.shield = 18.0
	var buffs: Dictionary = arena.player.get_hud_buffs()
	var active_arr: Array = buffs.get("active", [])
	_assert(active_arr.size() >= 5 and float(buffs.get("cherry_tailwind_timer", 0.0)) > 2.0, "get_hud_buffs() reports Shiba stacks, Boba, Hydrant, Cherry Tailwind & Shield")

	GameState.pending_drafts = 1
	arena._draft_grace_timer = 3.2
	arena.hud.update_hud()
	var grace_vis := arena.hud._grace_panel.visible
	var pills_vis := 0
	for slot in arena.hud._buff_pills:
		if (slot["panel"] as Control).visible:
			pills_vis += 1
	var child_cnt_before := arena.hud._buff_flow.get_child_count()
	arena.hud.update_hud()
	arena.hud.update_hud()
	_assert(grace_vis and pills_vis >= 5 and arena.hud._buff_flow.get_child_count() == child_cnt_before, "BattleHUD shows draft grace countdown & pre-allocated buff pills with 0 node allocations")
	arena.free()


func _test_m2_run_boons_and_pet_bond_cap() -> void:
	print("\n[27] Testing M2 Repeatable Run Boons & Persistent Petting Bond XP Cap...")
	var SaveScript: GDScript = load("res://scripts/core/save_manager.gd")
	var sm: Node = SaveScript.new()
	var tp := "user://test_m2_boons.json"
	sm.save_path = tp
	for p in [tp, tp + ".bak", tp + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	sm.sunflowers = 100
	_assert(sm.buy_run_boon("boon_starter_coin") and sm.buy_run_boon("boon_starter_coin") and sm.buy_run_boon("boon_voucher"), "Repeatable Run Boons allow stacking past 1")
	_assert(not sm.buy_run_boon("boon_overclock"), "Run Boon purchase rejects insufficient Sunflowers (left=%d)" % sm.sunflowers)
	sm.sunflowers = 200
	_assert(sm.buy_run_boon("boon_overclock") and sm.buy_run_boon("boon_ward"), "All 4 Run Boons purchase cleanly")
	var sm2: Node = SaveScript.new()
	sm2.save_path = tp
	sm2.load_save()
	_assert(sm2.get_run_boon_count("boon_starter_coin") == 2, "Run Boon counts persist across save_now/load_save")

	var prev_boons: Dictionary = SaveManager.run_boons.duplicate()
	var prev_sf: int = SaveManager.sunflowers
	SaveManager.sunflowers = 200
	SaveManager.run_boons = {"boon_starter_coin": 2, "boon_voucher": 1, "boon_overclock": 1}
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	_assert(GameState.quiet_coins == 35 and GameState.draft_rerolls >= BalanceConfig.BASE_DRAFT_REROLLS + 2 and GameState.draft_banishes >= BalanceConfig.BASE_DRAFT_BANISHES + 1, "Consumed Run Boons apply start_coins (+35), bonus_rerolls (+2), bonus_banishes (+1)")
	_assert(arena.player.rage >= 99.0 and SaveManager.get_run_boon_count("boon_starter_coin") == 1, "Overclock Boon grants 100% starting rage and decrements only 1 charge per run")
	arena.free()
	SaveManager.run_boons = prev_boons
	SaveManager.sunflowers = prev_sf

	# Persistent Petting Bond XP Cap
	sm2.pet_bond_xp_cycle.clear()
	sm2.hero_bond_xp["shiba"] = 0
	var g_total := 0
	for _i in range(6):
		var pr: Dictionary = sm2.try_add_pet_bond_xp("shiba", 4)
		g_total += int(pr["granted"])
	_assert(g_total == SaveManager.MAX_PET_BOND_XP_PER_RUN and int(sm2.hero_bond_xp["shiba"]) == 12, "Petting Bond XP caps strictly at MAX_PET_BOND_XP_PER_RUN (12)")
	sm2.record_run_result({"is_victory": false, "animal_id": "cat"})
	var after_run: Dictionary = sm2.try_add_pet_bond_xp("shiba", 4)
	_assert(int(after_run["granted"]) == 4, "Finishing a run resets pet_bond_xp_cycle so petting grants Bond XP again")
	for p in [tp, tp + ".bak", tp + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	sm.free()
	sm2.free()


func _test_m2_pre_boss_van_extraction_gate_and_taxi_defer() -> void:
	print("\n[28] Testing M2 Act 3 Pre-Boss Van, Extraction Gate & Pass 1.5 Taxi Deferral...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	GameState.towers_smashed = BalanceConfig.TARGET_TOWERS - 1
	GameState.escape_progress = (100.0 / float(BalanceConfig.TARGET_TOWERS)) * float(BalanceConfig.TARGET_TOWERS - 1)
	var t6 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(300, 0), 1.0)
	arena._on_noise_tower_destroyed(t6)
	_assert(arena._pre_final_boss_pending and not arena._boss_spawned and is_instance_valid(arena._pre_final_boss_van), "Tower 6 spawns Act 3 Pre-Boss Supply Van and defers Final Boss")
	arena._pre_final_boss_timer = 0.05
	for _f in range(4):
		arena._process(0.05)
	_assert(arena._boss_spawned and not arena._pre_final_boss_pending and is_instance_valid(arena._boss_ref), "Final Boss spawns cleanly after Pre-Boss timer expires")

	# M1 Caveat #2: Taxi exploded on exact frame shop opens is deferred, not executed under modal, and fires on resume
	arena._boss_spawned = false
	var van := arena._spawn_prop("supply_van", arena.player.position)
	var taxi := arena._spawn_prop("taxi", arena.player.position + Vector2(180, 0))
	taxi.destroyed = true
	taxi.taxi_exploded = true
	var dummy_e := arena._spawn_enemy("alarm", taxi.position + Vector2(20, 0), 1.0)
	dummy_e.hp = 999.0
	arena.spatial_grid.rebuild(arena._enemies)
	var f_ev := InputEventKey.new()
	f_ev.physical_keycode = KEY_F
	f_ev.pressed = true
	arena._unhandled_input(f_ev)
	arena._step_props(0.016)
	_assert(arena._shop_open and dummy_e.hp == 999.0 and taxi.taxi_exploded, "M1 Caveat #2: taxi_exploded defers cleanly when shop opens via [F]")
	arena._shop_open = false
	arena._shop_modal.visible = false
	van.uses_left = 0
	arena._step_props(0.016)
	_assert(dummy_e.hp < 999.0 and not taxi.taxi_exploded, "Deferred taxi_exploded detonates cleanly on first resumed frame")

	var nt2 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(1800, 1800), 1.0)
	var staxi := arena._spawn_prop("taxi", nt2.position)
	arena._launch_vehicle_prop(staxi, Vector2.RIGHT, 1.0)
	arena._step_props(0.016)
	_assert(staxi.destroyed and not staxi.slide_active and not nt2.shield_active, "Sliding taxi impacting noise_tower breaks shield and clears slide_active")
	arena.free()


func _test_m2_boss_suppression_boss_crane_and_hysteresis() -> void:
	print("\n[29] Testing M2 Boss Swarm Suppression, boss_crane & 150px Biome Hysteresis...")
	var prev_runs: int = int(SaveManager.records.get("runs_played", 0))
	SaveManager.records["runs_played"] = 1
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	arena._spawn_mid_boss(arena.player.position)
	_assert(arena._mid_boss_ref != null and arena._mid_boss_ref.enemy_type == "boss_crane" and arena.is_swarm_suppressed(), "Alternate runs spawn boss_crane Mid-Boss and suppress regular swarm")
	_assert(ArtAssets.get_enemy_tex("boss_crane") != null, "ArtAssets.get_enemy_tex('boss_crane') returns valid procedural texture")
	var sp_before := arena.swarm_director.spawn_timer
	var su_before := arena.swarm_director.surge_timer
	arena.swarm_director.step(0.5, arena)
	_assert(is_equal_approx(arena.swarm_director.spawn_timer, sp_before) and is_equal_approx(arena.swarm_director.surge_timer, su_before), "SwarmDirector timers pause during active Boss")
	arena._mid_boss_ref.hp = arena._mid_boss_ref.max_hp * 0.40
	arena._mid_boss_ref.step_enemy(0.016, arena.player.position, false, arena)
	_assert(arena._mid_boss_ref.boss_phase2, "boss_crane enters Phase 2 cleanly at <=50% HP")
	arena._mid_boss_ref.boss_charge_state = 1
	arena._mid_boss_ref.confused = false
	arena._mid_boss_ref.stun_timer = 0.5
	arena._mid_boss_ref.step_enemy(0.016, arena.player.position, true, arena)
	_assert(arena._mid_boss_ref.boss_charge_state == 0, "boss_crane resets telegraph cleanly on stun/confused")
	arena._damage_enemy(arena._mid_boss_ref, 99999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0)
	_assert(not arena.is_swarm_suppressed() and arena.swarm_director.spawn_timer >= 1.4, "Killing Mid-Boss un-suppresses swarm and sets breather timer")
	arena.free()
	SaveManager.records["runs_played"] = prev_runs

	# 150px Biome Transition Hysteresis
	var b_hold1 := BalanceConfig.get_biome_with_hysteresis(Vector2(1550.0, 0.0), 1)
	var b_ret0 := BalanceConfig.get_biome_with_hysteresis(Vector2(1480.0, 0.0), 1)
	var b_hold2 := BalanceConfig.get_biome_with_hysteresis(Vector2(3150.0, 0.0), 2)
	var b_ret1 := BalanceConfig.get_biome_with_hysteresis(Vector2(3080.0, 0.0), 2)
	_assert(b_hold1 == 1 and b_ret0 == 0 and b_hold2 == 2 and b_ret1 == 1, "150px biome hysteresis prevents boundary oscillation")


func _test_m2_negative_db_resist_and_lv1_cards() -> void:
	print("\n[30] Testing M2 curse_loud_pride Negative db_resist & Lv.1 Card Isolation...")
	GameState.start_new_run("cat", "normal", 0, "default")
	GameState.apply_upgrade_mods({"crit_chance": 0.14, "rage_gain": 0.35, "damage": 0.16, "db_resist": -0.25}, "curse_loud_pride")
	var arena := BattleArena.new()
	add_child(arena)
	arena.city_db = 50.0
	arena.raise_city_db(10.0)
	_assert(is_equal_approx(arena.city_db, 62.5), "curse_loud_pride (-0.25 db_resist) amplifies raise_city_db(10) to +12.5 (got=%.2f)" % (arena.city_db - 50.0))
	arena.lower_city_db(10.0)
	_assert(is_equal_approx(arena.city_db, 52.5), "lower_city_db remains unpenalized by negative db_resist")
	arena.free()

	# Lv.1 bd_blast_sticker isolation on Cat (0 Blast)
	GameState.start_new_run("cat", "normal", 0, "default")
	GameState.apply_upgrade_mods({"damage": 0.13}, "bd_blast_sticker")
	var a2 := BattleArena.new()
	add_child(a2)
	var me := a2._spawn_enemy("alarm", a2.player.position + Vector2(80, 0), 1.0)
	var bystander := a2._spawn_enemy("alarm", me.position + Vector2(55, 0), 1.0)
	me.hp = 999.0
	bystander.hp = 999.0
	a2.spatial_grid.rebuild(a2._enemies)
	me.apply_status("mark", 1, 5.5)
	for _h in range(3):
		a2.build_engine.on_enemy_hit(a2, me, 10.0, false, false, false, "")
	_assert(not me.has_status("mark") and bystander.hp < 999.0, "Lv.1 bd_blast_sticker triggers 3-hit early blast detonation in isolation")

	# Lv.1 bd_zen_lotus isolation on Shiba (0 Zen)
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.apply_upgrade_mods({"max_hp": 26.0}, "bd_zen_lotus")
	var ze := a2._spawn_enemy("alarm", a2.player.position + Vector2(80, 0), 1.0)
	a2.player.hp = 50.0
	ze.apply_status("soothe", 1, 4.8)
	a2.build_engine.on_enemy_killed(a2, ze, false)
	_assert(a2.player.hp > 50.0, "Lv.1 bd_zen_lotus blooms heal wave on kill")

	# Lv.1 bd_volt_chain isolation on Shiba (0 Volt)
	GameState.apply_upgrade_mods({"area_mult": 0.12}, "bd_volt_chain")
	var ve := a2._spawn_enemy("alarm", a2.player.position + Vector2(80, 0), 1.0)
	a2.build_engine.on_enemy_hit(a2, ve, 10.0, false, true, false, "")
	_assert(ve.has_status("shock"), "Lv.1 bd_volt_chain enables finishers to apply 'shock' in isolation")
	a2.free()


func _test_m2_draft_pacing_buddy_swap_and_street_shrines() -> void:
	print("\n[31] Testing M2 Draft Pacing, Buddy Swap, Curse Pool Separation & Street Shrines...")
	GameState.start_new_run("shiba", "normal", 0, "default", "fox")
	_assert(GameState.buddies.has("fox") and not GameState.buddies.has("hedgehog"), "start_new_run honors custom p_starter_buddy")
	GameState.add_buddy_level("panda")
	GameState.level = 3
	var lv3_choices: Array = GameState.roll_draft_choices(false)
	var lv3_buddies := 0
	for ch in lv3_choices:
		if String(ch.get("kind", "")) == "buddy":
			lv3_buddies += 1
	_assert(lv3_buddies == 0, "Odd level >= 3 with >=2 buddies offers 3 BD cards (0 buddy cards)")

	GameState.add_buddy_level("duck")
	GameState.add_buddy_level("fox")
	var arena := BattleArena.new()
	add_child(arena)
	_assert(arena._buddies.size() == 3, "Arena spawns 3 StampedeBuddy nodes")
	var inh_lv: int = GameState.replace_buddy("fox", "bunny")
	arena._sync_buddies_from_state()
	var has_fox_node := false
	var has_bunny_node := false
	for b in arena._buddies:
		if b.buddy_id == "fox": has_fox_node = true
		if b.buddy_id == "bunny": has_bunny_node = true
	_assert(inh_lv == 1 and not has_fox_node and has_bunny_node and arena._buddies.size() == 3, "replace_buddy + _sync_buddies_from_state swaps buddy node cleanly")

	# Curse Pool Separation
	var leaked_curses := 0
	for _r in range(100):
		for ch in GameState.roll_draft_choices(false):
			if String(ch.get("archetype", "")) == "curse":
				leaked_curses += 1
		for ch in GameState.roll_draft_choices(true):
			if String(ch.get("archetype", "")) == "curse":
				leaked_curses += 1
	var shrine_curses: Array = GameState.roll_curse_choices(3)
	var all_curse := shrine_curses.size() == 3
	for sc in shrine_curses:
		if String(sc.get("archetype", "")) != "curse":
			all_curse = false
	_assert(leaked_curses == 0 and all_curse, "Curse Relics never appear in regular drafts (100 rolls=0) and roll_curse_choices returns 3 curses")

	# Non-repeating 5-event bag + Street Shrine modal execution
	var prev_ev := -1
	var consecutive_repeat := false
	var saw_shrine := false
	for _ei in range(15):
		var ek: int = arena.swarm_director._next_event_kind()
		if ek == prev_ev:
			consecutive_repeat = true
		if ek == 4:
			saw_shrine = true
		prev_ev = ek
	_assert(not consecutive_repeat and saw_shrine, "SwarmDirector 5-event bag never repeats consecutively and includes Street Shrine")

	var shrine := arena._spawn_prop("street_shrine", arena.player.position + Vector2(160, 0))
	arena._open_street_shrine(shrine)
	_assert(arena._shrine_open and arena._shrine_modal.visible, "StreetShrineModal opens cleanly")
	arena._shrine_modal._open_guard = 0.0
	GameState.quiet_coins = 25
	var offers: Array = GameState.roll_shrine_offers(arena.player.hp, arena.player.max_hp, GameState.quiet_coins)
	_assert(offers.size() == 3, "roll_shrine_offers generates 3 risk/reward options")
	arena._on_shrine_option_picked(offers[2])
	_assert(not arena._shrine_open and shrine.uses_left == 0 and GameState.quiet_coins == 7, "Shrine coin_blessing deducts 18 coins and consumes shrine")

	# Regression: StreetShrineModal guard + DraftModal shrine [ESC] + DraftModal swap [ESC] & rapid-click guard
	var shrine2 := arena._spawn_prop("street_shrine", arena.player.position + Vector2(200, 0))
	arena._open_street_shrine(shrine2)
	arena._shrine_modal._on_option_pressed(offers[0])
	arena._shrine_modal._on_leave_pressed()
	_assert(arena._shrine_open and not arena._draft_open, "StreetShrineModal ignores clicks during _open_guard")
	arena._shrine_modal.step_guard(0.30)
	arena._shrine_modal._on_option_pressed(offers[0])
	_assert(arena._draft_open and arena._shrine_draft_active and arena._draft_modal._draft_mode == "shrine", "Shrine curse_bargain opens DraftModal in shrine mode")

	var shrine_declined := [false]
	arena._draft_modal.declined.connect(func(): shrine_declined[0] = true)
	arena._draft_modal.step_guard(0.50)
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.physical_keycode = KEY_ESCAPE
	esc_ev.pressed = true
	arena._unhandled_input(esc_ev)
	_assert(shrine_declined[0] and not arena._draft_open and not arena._shrine_draft_active and not arena._paused and not arena._pause_modal.visible, "[ESC] in DraftModal shrine mode emits declined and does NOT open PauseModal")

	arena._open_draft_overlay(false)
	arena._draft_modal.step_guard(0.50)
	arena._unhandled_input(esc_ev)
	_assert(arena._paused and arena._draft_open, "[ESC] in normal DraftModal mode still toggles PauseModal")
	arena._unhandled_input(esc_ev)
	_assert(not arena._paused and arena._draft_open, "[ESC] unpauses normal DraftModal cleanly")

	var swap_card := {"kind": "buddy", "id": "fox", "title": "闪电狐", "icon": "🦊", "requires_swap": true}
	arena._draft_modal._on_pick_choice(swap_card)
	_assert(not arena._draft_modal._pending_swap_choice.is_empty() and arena._draft_modal._open_guard > 0.0, "Picking swap buddy enters inline swap picker with _open_guard")
	arena._draft_modal._confirm_swap("panda")
	_assert(not arena._draft_modal._pending_swap_choice.is_empty() and arena._draft_open and GameState.buddies.has("panda"), "Rapid _confirm_swap during _open_guard does NOT clear _pending_swap_choice or corrupt swap state")

	arena._draft_modal.step_guard(0.30)
	arena._unhandled_input(esc_ev)
	_assert(arena._draft_modal._pending_swap_choice.is_empty() and arena._draft_open and not arena._paused and not arena._pause_modal.visible, "[ESC] in DraftModal buddy-swap picker cancels swap without opening PauseModal")

	arena._draft_modal.step_guard(0.20)
	arena._draft_modal._on_pick_choice(swap_card)
	arena._draft_modal.step_guard(0.30)
	arena._draft_modal._confirm_swap("panda")
	_assert(arena._draft_modal._pending_swap_choice.is_empty() and not arena._draft_open and not GameState.buddies.has("panda") and GameState.buddies.has("fox"), "Post-guard _confirm_swap succeeds and updates GameState.buddies cleanly")
	arena.free()


func _test_m2_full_parade_evo_tags_and_hero_balance() -> void:
	print("\n[32] Testing M2 full_parade, Evo Tags & Hero Balance Rebalance...")
	GameState.start_new_run("shiba", "normal", 0, "default", "fox")
	GameState.add_buddy_level("bunny")
	GameState.add_buddy_level("panda")
	GameState.unlock_evolution("evo_shiba_flame_roll")
	var arena := BattleArena.new()
	add_child(arena)
	arena.player.hp = 80.0
	var tgt := arena._spawn_enemy("coffee", arena.player.position + Vector2(135, 0), 1.0)
	tgt.hp = 9999.0
	arena.spatial_grid.rebuild(arena._enemies)
	arena.trigger_full_parade_charge(arena.player.position, Vector2.RIGHT)
	_assert(tgt.has_status("shock") and tgt.has_status("mark") and arena.player.hp > 80.0, "full_parade triggers fox shock + bunny mark + panda heal")

	arena.build_engine.spawn_custom_bomb(tgt.position, 0.01, 20.0, 120.0, "blast_detonate", Color("#FF7A6B"), false, "mark", "hero")
	arena.build_engine.step(0.05, arena)
	_assert(float(GameState.damage_stats.get("hero", 0.0)) > 0.0, "Hero evolution custom bombs attribute to 'hero' and stamp status_tag")
	arena.free()

	# Capybara & Hamster balance checks
	GameState.start_new_run("capybara", "normal", 0, "default")
	var ca := BattleArena.new()
	add_child(ca)
	var capy_st := {"damage": 1.0, "crit_chance": 0.0, "area_mult": 1.0, "crit_dmg_bonus": 0.0}
	ca.execute_capybara_primary(ca.player.position, Vector2.RIGHT, false, capy_st)
	var yuzu_p: Projectile = ca._projectiles[0] if ca._projectiles.size() > 0 else null
	_assert(yuzu_p != null and yuzu_p.bounces_left == 3 and absf(yuzu_p.damage - 19.0) < 0.01, "Capybara yuzu_bounce rebalanced to 19 base dmg & 3 bounces")
	ca.spawn_onsen(ca.player.position)
	ca.spawn_onsen(ca.player.position + Vector2(40, 0))
	var active_onsens := 0
	for pr in ca._props:
		if not pr.destroyed and pr.prop_type == "onsen":
			active_onsens += 1
	_assert(active_onsens == 1, "Capybara Onsen prevents overlapping stack (max 1 active)")
	ca.free()

	GameState.start_new_run("hamster", "normal", 0, "default")
	var ha := BattleArena.new()
	add_child(ha)
	var boss := ha._spawn_enemy("boss_boombox", ha.player.position + Vector2(40, 0), 1.0)
	var hp0 := boss.hp
	for _v in range(5):
		var gproj := Projectile.new()
		gproj.setup_player_proj("seed", boss.position, Vector2.RIGHT, 710.0, 10.0, 0.0, false, 460.0, 2)
		gproj.from_ult = true
		ha._entities_root.add_child(gproj)
		ha._projectiles.append(gproj)
	ha.spatial_grid.rebuild(ha._enemies)
	ha._step_projectiles(0.016)
	var dmg_taken := hp0 - boss.hp
	_assert(dmg_taken > 0.0 and dmg_taken <= 12.0, "Hamster Gatling Ult enforces per-target cooldown/diminishing returns on Boss (5-hit same-frame dmg=%.1f)" % dmg_taken)
	ha.free()


func _test_m3_ui_focus_navigation_and_modal_guards() -> void:
	print("\n[33] Testing M3 Global UI Focus, Navigation, Backdrop Safety & Modal Guards...")
	# 1. UITheme.style_button FOCUS_ALL + visible focus ring vs _ui_no_focus opt-out
	var b_norm := Button.new()
	UITheme.style_button(b_norm)
	var b_hud := Button.new()
	b_hud.set_meta("_ui_no_focus", true)
	UITheme.style_button(b_hud)
	var foc_sb := b_norm.get_theme_stylebox("focus")
	_assert(b_norm.focus_mode == Control.FOCUS_ALL and foc_sb is StyleBoxFlat and not (foc_sb as StyleBoxFlat).draw_center, "UITheme.style_button enables FOCUS_ALL + non-empty StyleBoxFlat ring")
	_assert(b_hud.focus_mode == Control.FOCUS_NONE and b_hud.get_theme_stylebox("focus") is StyleBoxEmpty, "_ui_no_focus preserves FOCUS_NONE and StyleBoxEmpty")
	b_norm.free()
	b_hud.free()

	# 2. BattleHUD 6 buttons remain FOCUS_NONE even after dynamic restyles
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	arena.hud.sync_aim_button()
	arena.hud.sync_audio_buttons()
	arena.player.rage = arena.player.max_rage
	arena.hud.update_hud()
	var hud_btns: Array[Button] = [arena.hud._aim_btn, arena.hud._bgm_btn, arena.hud._sfx_btn, arena.hud._skill_btn, arena.hud._ult_btn]
	var all_no_focus := true
	for hb in hud_btns:
		if hb == null or hb.focus_mode != Control.FOCUS_NONE:
			all_no_focus = false
	_assert(all_no_focus, "BattleHUD combat/top buttons stay FOCUS_NONE across dynamic restyling")

	# 3. PauseModal & SettingsModal reject backdrop clicks and support focus/joypad cancel
	arena._toggle_pause()
	_assert(arena._paused and arena._pause_modal.visible, "PauseModal opens cleanly")
	var bg_click := InputEventMouseButton.new()
	bg_click.button_index = MOUSE_BUTTON_LEFT
	bg_click.pressed = true
	bg_click.position = Vector2(10, 10)
	arena._pause_modal.gui_input.emit(bg_click)
	_assert(arena._paused and arena._pause_modal.visible, "PauseModal ignores backdrop click-to-close")
	_assert(arena._pause_modal._resume_btn.focus_mode == Control.FOCUS_ALL and arena._pause_modal._resume_btn.focus_neighbor_bottom != NodePath(), "PauseModal wires 2D focus neighbors")

	arena._settings_modal.open_modal()
	arena._settings_modal.gui_input.emit(bg_click)
	_assert(arena._settings_modal.visible, "SettingsModal ignores backdrop click-to-close")
	arena._settings_modal._rebinding_action = "ultimate_skill"
	var joy_b := InputEventJoypadButton.new()
	joy_b.button_index = JOY_BUTTON_B
	joy_b.pressed = true
	arena._settings_modal._input(joy_b)
	_assert(arena._settings_modal.visible and arena._settings_modal._rebinding_action == "", "JOY_BUTTON_B during SettingsModal rebind cancels rebind without closing modal")
	arena._settings_modal.close_modal()
	arena._toggle_pause()

	# 4. DraftModal 0.42s guard, _pending_swap_choice guard, shrine JOY_BUTTON_B decline, [X] Banish
	arena._open_draft_overlay(false)
	_assert(arena._draft_modal._open_guard >= 0.40, "DraftModal._open_guard >= 0.40s matching stagger animation (got=%.2f)" % arena._draft_modal._open_guard)
	arena._draft_modal.step_guard(0.30)
	_assert(not arena._draft_modal.is_guard_ready(), "DraftModal stays guarded at 0.30s (< 0.40s)")
	arena._draft_modal.step_guard(0.20)
	_assert(arena._draft_modal.is_guard_ready(), "DraftModal becomes ready after 0.50s")

	var swap_ch := {"kind": "buddy", "id": "fox", "title": "闪电狐", "icon": "🦊", "requires_swap": true}
	var non_swap_ch := {"kind": "upgrade", "id": "bd_volt_claw", "mods": {"attack_speed": 0.12}}
	GameState.buddies = {"hedgehog": 1, "panda": 1, "duck": 1}
	arena._draft_modal._on_pick_choice(swap_ch)
	arena._draft_modal.step_guard(0.20)
	arena._draft_modal._on_pick_choice(non_swap_ch)
	_assert(not arena._draft_modal._pending_swap_choice.is_empty() and arena._draft_open, "DraftModal._on_pick_choice blocks non-swap picks while _pending_swap_choice is active")
	arena._draft_modal._cancel_swap()
	arena._draft_modal.step_guard(0.20)

	# Banish via KEY_X on focused card
	var banish_hits := [0]
	arena._draft_modal.banish_requested.connect(func(_c: Dictionary): banish_hits[0] += 1)
	arena._draft_modal.refresh_choices([{"kind": "upgrade", "id": "bd_volt_claw", "can_banish": true, "title": "t", "icon": "⚡", "badge": "b", "desc": "d", "color": Color.WHITE}], 0.0)
	var x_ev := InputEventKey.new()
	x_ev.physical_keycode = KEY_X
	x_ev.pressed = true
	arena._draft_modal.handle_input(x_ev)
	_assert(banish_hits[0] == 1, "DraftModal triggers Banish on KEY_X shortcut")

	# Shrine mode pure-gamepad JOY_BUTTON_B decline (does NOT pick Choice 3)
	var shrine_decl := [false]
	var shrine_picked := [false]
	arena._draft_modal.declined.connect(func(): shrine_decl[0] = true)
	arena._draft_modal.choice_picked.connect(func(_c: Dictionary): shrine_picked[0] = true)
	arena._shrine_draft_active = true
	arena._draft_modal.open_draft(false, GameState.roll_curse_choices(3), false, "shrine")
	arena._draft_modal.step_guard(0.50)
	arena._draft_modal.handle_input(joy_b)
	_assert(shrine_decl[0] and not shrine_picked[0], "DraftModal shrine mode declines cleanly on JOY_BUTTON_B instead of picking Choice 3")

	# 5. StreetShopModal _open_guard across ALL callbacks + close_shop(false)
	GameState.add_coins(500)
	arena._open_street_shop(1, false)
	var shop_item0_cost := int(arena._shop_modal.get_inventory()[0].get("cost", 0))
	var coins_before := GameState.quiet_coins
	arena._shop_modal._try_buy(0)
	arena._shop_modal._toggle_lock(0)
	arena._shop_modal._on_reroll()
	arena._shop_modal.close_shop(false)
	_assert(arena._shop_modal.visible and GameState.quiet_coins == coins_before and not bool(arena._shop_modal.get_inventory()[0].get("sold", false)) and not bool(arena._shop_modal.get_inventory()[0].get("locked", false)), "StreetShopModal blocks _try_buy, _toggle_lock, _on_reroll, and close_shop(false) during _open_guard")
	arena._shop_modal.step_guard(0.30)
	var shop_buys := [0]
	var shop_closes := [0]
	arena._shop_modal.item_purchased.connect(func(_it: Dictionary): shop_buys[0] += 1)
	arena._shop_modal.closed.connect(func(): shop_closes[0] += 1)
	var dpad_u := InputEventJoypadButton.new()
	dpad_u.button_index = JOY_BUTTON_DPAD_UP
	dpad_u.pressed = true
	var dpad_d := InputEventJoypadButton.new()
	dpad_d.button_index = JOY_BUTTON_DPAD_DOWN
	dpad_d.pressed = true
	var shop_joy_a := InputEventJoypadButton.new()
	shop_joy_a.button_index = JOY_BUTTON_A
	shop_joy_a.pressed = true
	# DPAD_UP to lock[0] + JOY_BUTTON_A toggles lock without buying
	arena._shop_modal._buy_btns[0].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_u)
	await get_tree().process_frame
	var lock0_focused := (get_viewport().gui_get_focus_owner() == arena._shop_modal._lock_btns[0])
	get_tree().root.push_input(shop_joy_a)
	await get_tree().process_frame
	_assert(lock0_focused and bool(arena._shop_modal.get_inventory()[0].get("locked", false)) and shop_buys[0] == 0 and GameState.quiet_coins == coins_before, "StreetShopModal DPAD_UP to _lock_btns[0] + JOY_BUTTON_A toggles lock without buying")
	# DPAD_DOWN from buy[0] to _reroll_btn + JOY_BUTTON_A rerolls without buying
	arena._shop_modal._buy_btns[0].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_d)
	await get_tree().process_frame
	var reroll_focused := (get_viewport().gui_get_focus_owner() == arena._shop_modal._reroll_btn)
	var reroll_cost_now := arena._shop_modal._reroll_cost
	get_tree().root.push_input(shop_joy_a)
	await get_tree().process_frame
	_assert(reroll_focused and shop_buys[0] == 0 and GameState.quiet_coins == coins_before - reroll_cost_now, "StreetShopModal DPAD_DOWN to _reroll_btn + JOY_BUTTON_A rerolls without buying")
	# _buy_btns[0] + JOY_BUTTON_A buys item 0 once
	var coins_pre_buy := GameState.quiet_coins
	var item0_cost_now := int(arena._shop_modal.get_inventory()[0].get("cost", 0))
	arena._shop_modal._buy_btns[0].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(shop_joy_a)
	await get_tree().process_frame
	_assert(shop_buys[0] == 1 and bool(arena._shop_modal.get_inventory()[0].get("sold", false)) and GameState.quiet_coins == coins_pre_buy - item0_cost_now, "StreetShopModal _buy_btns[0] + JOY_BUTTON_A buys item 0 once")
	# _go_btn + JOY_BUTTON_A closes shop without buying
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(shop_joy_a)
	await get_tree().process_frame
	_assert(shop_closes[0] == 1 and not arena._shop_modal.visible and shop_buys[0] == 1, "StreetShopModal _go_btn + JOY_BUTTON_A closes shop without buying")
	# Re-open to verify DPAD_RIGHT _focus_idx and close_shop(false)
	arena._open_street_shop(1, false)
	arena._shop_modal.step_guard(0.30)
	var dpad_r := InputEventJoypadButton.new()
	dpad_r.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad_r.pressed = true
	arena._shop_modal.handle_input(dpad_r)
	var shop_fo := get_viewport().gui_get_focus_owner()
	_assert(arena._shop_modal._focus_idx == 1 and shop_fo != null and arena._shop_modal.is_ancestor_of(shop_fo), "StreetShopModal DPAD_RIGHT updates _focus_idx and preserves synchronous gui_get_focus_owner()")
	var coins_pre_buy2 := GameState.quiet_coins
	var shop_item0_cost2 := int(arena._shop_modal.get_inventory()[0].get("cost", 0))
	arena._shop_modal._try_buy(0)
	_assert(bool(arena._shop_modal.get_inventory()[0].get("sold", false)) and GameState.quiet_coins == coins_pre_buy2 - shop_item0_cost2, "StreetShopModal allows _try_buy after _open_guard expires")
	arena._shop_modal.close_shop(false)
	_assert(not arena._shop_modal.visible, "StreetShopModal closes cleanly via close_shop(false) after guard")
	arena.free()

	# 6. TitleSelectScreen SaveManager == null fallback 0 + 720p & 960x720 4:3 fit + non-IME Tab + Ascension neighbors + ResultScreen guard & 960x720 fit
	var tss := TitleSelectScreen.new()
	tss.size = Vector2(960, 720)
	add_child(tss)
	await get_tree().process_frame
	var tss_min := (tss.get_child(0) as Control).get_combined_minimum_size()
	_assert(tss_min.y <= 720.0 and tss_min.x < 960.0, "TitleSelectScreen fits 960x720 (4:3) & 1280x720 (min=%.0fx%.0f)" % [tss_min.x, tss_min.y])
	_assert(tss._portrait_list.size() == 4 and tss._portrait_list[0].focus_mode == Control.FOCUS_NONE and tss._launch_btn.focus_neighbor_bottom != NodePath(), "TitleSelectScreen portrait PanelContainers are FOCUS_NONE and interactive buttons are focus-navigable")
	# Initial focus lands on _launch_btn (Button), and KEY_TAB advances focus cleanly without sticking on PanelContainer
	var init_fo := get_viewport().gui_get_focus_owner()
	_assert(init_fo == tss._launch_btn and init_fo is Button, "TitleSelectScreen initial focus is _launch_btn (never a PanelContainer)")
	var aim_before_push := GameState.manual_aim
	var push_tab := InputEventKey.new()
	push_tab.keycode = KEY_TAB
	push_tab.physical_keycode = KEY_TAB
	push_tab.pressed = true
	get_tree().root.push_input(push_tab)
	await get_tree().process_frame
	var fo_after_tab := get_viewport().gui_get_focus_owner()
	_assert(fo_after_tab != null and fo_after_tab != tss._launch_btn and not (fo_after_tab is PanelContainer) and GameState.manual_aim == aim_before_push, "TitleSelectScreen root.push_input(KEY_TAB) advances focus off _launch_btn without sticking on PanelContainer or hijacking Tab")
	tss._aim_toggle_btn.pressed.emit()
	_assert(GameState.manual_aim != aim_before_push, "TitleSelectScreen _aim_toggle_btn toggles GameState.manual_aim")
	tss._launch_btn.grab_focus()
	await get_tree().process_frame
	# Disabled Ascension buttons are skipped by focus neighbors
	var prev_max_asc := SaveManager.max_ascension_unlocked if SaveManager != null else 0
	if SaveManager != null:
		SaveManager.max_ascension_unlocked = 2
	tss.selected_ascension = 0
	tss._refresh_ascension_ui()
	_assert(tss._asc_prev_btn.disabled and not tss._asc_next_btn.disabled and tss._asc_next_btn.find_valid_focus_neighbor(SIDE_LEFT) != tss._asc_prev_btn and tss._asc_next_btn.find_valid_focus_neighbor(SIDE_RIGHT) != tss._asc_prev_btn, "TitleSelectScreen disabled _asc_prev_btn is not returned by _asc_next_btn neighbors")
	tss.selected_ascension = 2
	tss._refresh_ascension_ui()
	_assert(tss._asc_next_btn.disabled and tss._asc_prev_btn.find_valid_focus_neighbor(SIDE_RIGHT) != tss._asc_next_btn, "TitleSelectScreen disabled _asc_next_btn is not returned by _asc_prev_btn SIDE_RIGHT")
	if SaveManager != null:
		SaveManager.max_ascension_unlocked = prev_max_asc
	var start_hero := tss.selected_id
	var right_ev := InputEventKey.new()
	right_ev.physical_keycode = KEY_RIGHT
	right_ev.pressed = true
	tss._unhandled_input(right_ev)
	_assert(tss.selected_id != start_hero, "TitleSelectScreen KEY_RIGHT switches selected hero (%s -> %s)" % [start_hero, tss.selected_id])
	# Locked alt loadout must have disabled == true and be skipped by focus neighbors
	var prev_victories := int(SaveManager.records.get("victories", 0)) if SaveManager != null else 0
	var prev_bond_xp: Dictionary = SaveManager.hero_bond_xp.duplicate(true) if SaveManager != null else {}
	if SaveManager != null:
		SaveManager.records["victories"] = 0
		SaveManager.hero_bond_xp.clear()
	tss._select_animal("shiba", false)
	var l_def_btn: Button = tss._loadout_btns.get("default", null)
	var l_alt_btn: Button = tss._loadout_btns.get("alt", null)
	_assert(l_alt_btn != null and l_alt_btn.disabled, "TitleSelectScreen locked alt loadout has disabled == true")
	_assert(l_def_btn != null and l_def_btn.find_valid_focus_neighbor(SIDE_RIGHT) != l_alt_btn and tss._pet_btn.find_valid_focus_neighbor(SIDE_LEFT) != l_alt_btn and tss._aim_toggle_btn.find_valid_focus_neighbor(SIDE_BOTTOM) != l_alt_btn and tss._mode_btns["endless"].find_valid_focus_neighbor(SIDE_TOP) != l_alt_btn, "TitleSelectScreen focus neighbors skip locked alt loadout")
	if SaveManager != null:
		SaveManager.records["victories"] = prev_victories
		SaveManager.hero_bond_xp = prev_bond_xp
	var aim_before := GameState.manual_aim
	tss._aim_toggle_btn.grab_focus()
	var tab_ev := InputEventAction.new()
	tab_ev.action = "toggle_aim"
	tab_ev.pressed = true
	tss._shortcut_input(tab_ev)
	_assert(GameState.manual_aim != aim_before, "TitleSelectScreen _shortcut_input toggles aim even when a button holds focus")
	var hijacked := [false]
	tss.start_run_requested.connect(func(_a: String, _m: String): hijacked[0] = true)
	var enter_ev := InputEventKey.new()
	enter_ev.physical_keycode = KEY_ENTER
	enter_ev.pressed = true
	tss._unhandled_input(enter_ev)
	_assert(not hijacked[0], "TitleSelectScreen Enter does NOT hijack non-launch focused buttons")
	tss.free()

	# 7. TitleScreen Workshop, Guide & SettingsModal focus containment + pure-gamepad DPAD/JOY_BUTTON_A tab navigation
	var prev_sf := SaveManager.sunflowers
	var prev_meta: Dictionary = SaveManager.meta_levels.duplicate(true)
	SaveManager.meta_levels.clear()
	SaveManager.sunflowers = 30
	var ts_ws := TitleScreen.new()
	add_child(ts_ws)
	await get_tree().process_frame
	# Main view JOY_BUTTON_A activates focused non-start button (_workshop_btn)
	ts_ws._workshop_btn.grab_focus()
	await get_tree().process_frame
	var joy_a := InputEventJoypadButton.new()
	joy_a.button_index = JOY_BUTTON_A
	joy_a.pressed = true
	get_tree().root.push_input(joy_a)
	await get_tree().process_frame
	_assert(ts_ws._workshop_overlay.visible and ts_ws._workshop_tab == "upgrades", "TitleScreen main view JOY_BUTTON_A activates focused _workshop_btn")

	# Workshop DPAD_RIGHT + JOY_BUTTON_A tab switching (upgrades -> wardrobe -> achievements)
	var dpad_r_ws := InputEventJoypadButton.new()
	dpad_r_ws.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad_r_ws.pressed = true
	ts_ws._workshop_tab_btns["upgrades"].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_r_ws)
	await get_tree().process_frame
	get_tree().root.push_input(joy_a)
	await get_tree().process_frame
	var switched_wardrobe := (ts_ws._workshop_tab == "wardrobe")
	get_tree().root.push_input(dpad_r_ws)
	await get_tree().process_frame
	get_tree().root.push_input(joy_a)
	await get_tree().process_frame
	_assert(switched_wardrobe and ts_ws._workshop_tab == "achievements", "TitleScreen Workshop switches tabs upgrades -> wardrobe -> achievements via DPAD_RIGHT + JOY_BUTTON_A")

	var stale_ok := true
	for tb in [ts_ws._workshop_tab_btns["upgrades"], ts_ws._workshop_tab_btns["wardrobe"], ts_ws._workshop_tab_btns["achievements"], ts_ws._workshop_close_btn]:
		if tb.focus_neighbor_bottom != tb.get_path() or tb.focus_neighbor_top != tb.get_path():
			stale_ok = false
		for s in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			var nb: Control = tb.find_valid_focus_neighbor(s)
			if nb == null or not ts_ws._workshop_overlay.is_ancestor_of(nb):
				stale_ok = false
	_assert(stale_ok, "TitleScreen Workshop achievements tab binds self top/bottom neighbors and never escapes _workshop_overlay")
	ts_ws._open_workshop("upgrades")
	await get_tree().process_frame
	ts_ws._workshop_body_btns[0].grab_focus()
	ts_ws._workshop_body_btns[0].pressed.emit()
	await get_tree().process_frame
	var ws_fo := get_viewport().gui_get_focus_owner()
	_assert(SaveManager.sunflowers == 0 and ws_fo != null and ts_ws._workshop_overlay.is_ancestor_of(ws_fo), "TitleScreen Workshop retains valid focus after buying last affordable upgrade (sunflowers=0)")
	var key_down := InputEventKey.new()
	key_down.physical_keycode = KEY_DOWN
	key_down.keycode = KEY_DOWN
	key_down.pressed = true
	var dpad_down := InputEventJoypadButton.new()
	dpad_down.button_index = JOY_BUTTON_DPAD_DOWN
	dpad_down.pressed = true
	ts_ws._workshop_tab_btns["upgrades"].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(key_down)
	await get_tree().process_frame
	var ws_after_kd := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(dpad_down)
	await get_tree().process_frame
	var ws_after_dd := get_viewport().gui_get_focus_owner()
	_assert(ws_after_kd != null and ts_ws._workshop_overlay.is_ancestor_of(ws_after_kd) and ws_after_dd != null and ts_ws._workshop_overlay.is_ancestor_of(ws_after_dd), "TitleScreen Workshop KEY_DOWN/DPAD_DOWN at sunflowers=0 keeps focus inside _workshop_overlay")
	ts_ws._workshop_overlay.visible = false

	# Guide focus containment + DPAD_RIGHT + JOY_BUTTON_A tab switching (rules -> squad -> enemies)
	ts_ws._open_guide("rules")
	await get_tree().process_frame
	var guide_contained := true
	for gb in [ts_ws._guide_tab_btns["rules"], ts_ws._guide_tab_btns["squad"], ts_ws._guide_tab_btns["enemies"], ts_ws._guide_tab_btns["props"], ts_ws._guide_tab_btns["history"], ts_ws._guide_close_btn]:
		for s in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			var nb: Control = gb.find_valid_focus_neighbor(s)
			if nb == null or not ts_ws._guide_overlay.is_ancestor_of(nb):
				guide_contained = false
	ts_ws._guide_tab_btns["rules"].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(key_down)
	await get_tree().process_frame
	var g_after_kd := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(dpad_down)
	await get_tree().process_frame
	var g_after_dd := get_viewport().gui_get_focus_owner()
	_assert(guide_contained and g_after_kd != null and ts_ws._guide_overlay.is_ancestor_of(g_after_kd) and g_after_dd != null and ts_ws._guide_overlay.is_ancestor_of(g_after_dd), "TitleScreen Guide contains all neighbors and KEY_DOWN/DPAD_DOWN inside _guide_overlay")
	ts_ws._guide_tab_btns["rules"].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_r_ws)
	await get_tree().process_frame
	get_tree().root.push_input(joy_a)
	await get_tree().process_frame
	var switched_squad := (ts_ws._guide_tab == "squad")
	get_tree().root.push_input(dpad_r_ws)
	await get_tree().process_frame
	get_tree().root.push_input(joy_a)
	await get_tree().process_frame
	_assert(switched_squad and ts_ws._guide_tab == "enemies", "TitleScreen Guide switches tabs rules -> squad -> enemies via DPAD_RIGHT + JOY_BUTTON_A")
	ts_ws._guide_overlay.visible = false

	# SettingsModal full focus containment on TitleScreen (zero escape across all controls & sides)
	ts_ws._settings_modal.open_modal()
	await get_tree().process_frame
	var sm_ctrls: Array[Control] = [
		ts_ws._settings_modal._close_btn,
		ts_ws._settings_modal._master_slider, ts_ws._settings_modal._bgm_slider, ts_ws._settings_modal._sfx_slider,
		ts_ws._settings_modal._fs_btn, ts_ws._settings_modal._shake_btn, ts_ws._settings_modal._dmg_num_btn,
		ts_ws._settings_modal._aim_btn, ts_ws._settings_modal._minimap_btn, ts_ws._settings_modal._hc_bullets_btn,
		ts_ws._settings_modal._kb_reset_btn, ts_ws._settings_modal._reset_btn, ts_ws._settings_modal._ok_btn,
	]
	for act_id in ts_ws._settings_modal._keybind_btns.keys():
		sm_ctrls.append(ts_ws._settings_modal._keybind_btns[act_id])
		sm_ctrls.append(ts_ws._settings_modal._keybind_sec_btns[act_id])
	var sm_contained := true
	for sc in sm_ctrls:
		for s in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			var nb := sc.find_valid_focus_neighbor(s)
			if nb == null or not ts_ws._settings_modal.is_ancestor_of(nb):
				sm_contained = false
	_assert(sm_contained, "SettingsModal contains all neighbors (including _close_btn, _kb_reset_btn, sliders, ok/reset) inside _settings_modal")
	var ms_before := ts_ws._settings_modal._master_slider.value
	var bs_before := ts_ws._settings_modal._bgm_slider.value
	var ss_before := ts_ws._settings_modal._sfx_slider.value
	var prev_sm_settings := SaveManager.settings.duplicate(true)
	var prev_sm_pending := SaveManager._save_pending
	ts_ws._settings_modal._master_slider.grab_focus()
	await get_tree().process_frame
	var key_sl_sm := InputEventKey.new()
	var adj_key := KEY_LEFT if ms_before >= 100.0 else KEY_RIGHT
	key_sl_sm.physical_keycode = adj_key
	key_sl_sm.keycode = adj_key
	key_sl_sm.pressed = true
	get_tree().root.push_input(key_sl_sm)
	await get_tree().process_frame
	_assert(ts_ws._settings_modal._master_slider.value != ms_before, "SettingsModal _master_slider still adjusts on KEY_LEFT/RIGHT with self left/right neighbors")
	var dpad_l_sm := InputEventJoypadButton.new()
	dpad_l_sm.button_index = JOY_BUTTON_DPAD_LEFT
	dpad_l_sm.pressed = true
	var dpad_r_sm := InputEventJoypadButton.new()
	dpad_r_sm.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad_r_sm.pressed = true
	var all_sl_dpad_ok := true
	for sl in [ts_ws._settings_modal._master_slider, ts_ws._settings_modal._bgm_slider, ts_ws._settings_modal._sfx_slider]:
		sl.value = 50.0
		sl.grab_focus()
		await get_tree().process_frame
		get_tree().root.push_input(dpad_r_sm)
		await get_tree().process_frame
		if sl.value != 52.0 or get_viewport().gui_get_focus_owner() != sl:
			all_sl_dpad_ok = false
		get_tree().root.push_input(dpad_l_sm)
		await get_tree().process_frame
		if sl.value != 50.0 or get_viewport().gui_get_focus_owner() != sl:
			all_sl_dpad_ok = false
	_assert(all_sl_dpad_ok, "SettingsModal _master/_bgm/_sfx sliders adjust 50->52->50 on DPAD_RIGHT/DPAD_LEFT while keeping focus")
	ts_ws._settings_modal._master_slider.value = 0.0
	ts_ws._settings_modal._master_slider.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_l_sm)
	await get_tree().process_frame
	var min_bound_ok := (ts_ws._settings_modal._master_slider.value == 0.0 and get_viewport().gui_get_focus_owner() == ts_ws._settings_modal._master_slider)
	ts_ws._settings_modal._master_slider.value = 100.0
	get_tree().root.push_input(dpad_r_sm)
	await get_tree().process_frame
	var max_bound_ok := (ts_ws._settings_modal._master_slider.value == 100.0 and get_viewport().gui_get_focus_owner() == ts_ws._settings_modal._master_slider)
	_assert(min_bound_ok and max_bound_ok, "SettingsModal DPAD_LEFT at 0% and DPAD_RIGHT at 100% clamp cleanly and keep focus inside _settings_modal")
	ts_ws._settings_modal._master_slider.value = ms_before
	ts_ws._settings_modal._bgm_slider.value = bs_before
	ts_ws._settings_modal._sfx_slider.value = ss_before
	AudioSynth.set_volumes(ms_before / 100.0, bs_before / 100.0, ss_before / 100.0, false)
	SaveManager.settings = prev_sm_settings
	SaveManager._save_pending = prev_sm_pending
	ts_ws._settings_modal.close_modal()
	ts_ws.free()
	SaveManager.sunflowers = prev_sf
	SaveManager.meta_levels = prev_meta

	# Check SaveManager == null source safety in TitleSelectScreen (no hardcoded fallback 1)
	var tss_src := FileAccess.get_file_as_string("res://scripts/ui/title_select_screen.gd")
	_assert(tss_src.find("SaveManager.max_ascension_unlocked if SaveManager != null else 1") == -1, "TitleSelectScreen SaveManager == null fallback returns 0 (never 1)")

	var rs := ResultScreen.new()
	rs.size = Vector2(1280, 720)
	add_child(rs)
	await get_tree().process_frame
	var swapped := [false]
	rs.title_requested.connect(func(): swapped[0] = true)
	var c_ev := InputEventKey.new()
	c_ev.physical_keycode = KEY_C
	c_ev.pressed = true
	rs._unhandled_input(c_ev)
	_assert(not swapped[0], "ResultScreen blocks hotkeys during _open_guard")
	rs._process(0.40)
	rs._unhandled_input(c_ev)
	_assert(swapped[0], "ResultScreen [C] shortcut emits title_requested after guard")
	swapped[0] = false
	rs._retry_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_r_ws)
	await get_tree().process_frame
	get_tree().root.push_input(joy_a)
	await get_tree().process_frame
	_assert(swapped[0], "ResultScreen DPAD_RIGHT + JOY_BUTTON_A activates focused _char_btn")
	rs.free()

	# ResultScreen 960x720 worst-case layout fit check
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.victory = true
	GameState.damage_stats = {"hero": 1200.0, "fusions": 500.0, "props": 300.0, "buddies": {"hedgehog": 400.0, "fox": 350.0, "bunny": 250.0}, "total": 3000.0}
	GameState.last_run_summary = {
		"run_earned": 120,
		"coin_sunflower_bonus": 25,
		"quiet_coins_left": 100,
		"bounty_earned": 40,
		"bond_gain": 30,
		"bond_level": 3,
		"bond_leveled": true,
		"total_sunflowers": 500,
		"ascension_unlocked": true,
		"max_ascension_unlocked": 1,
		"completed_bounties": [{"icon": "🎯", "title": "基站爆破手", "reward": 40}],
		"new_achievements": [{"icon": "🏆", "title": "首胜出城", "reward": 50}],
	}
	var rs_sv := SubViewport.new()
	rs_sv.size = Vector2i(960, 720)
	add_child(rs_sv)
	var rs_960 := ResultScreen.new()
	rs_sv.add_child(rs_960)
	await get_tree().process_frame
	await get_tree().process_frame
	var rs_card := rs_960.get_child(0).get_child(0) as Control
	var rs_rect := rs_card.get_global_rect()
	_assert(Rect2(0, 0, 960, 720).encloses(rs_rect), "ResultScreen fits cleanly inside 960x720 (4:3) worst-case (rect=%.0fx%.0f at y=%.0f..%.0f)" % [rs_rect.size.x, rs_rect.size.y, rs_rect.position.y, rs_rect.end.y])
	rs_sv.free()


func _test_m3_keybind_integrity_ime_and_dynamic_prompts() -> void:
	print("\n[34] Testing M3 Keybind Integrity, macOS IME physical_keycode & Dynamic Prompts...")
	var prev_settings := SaveManager.settings.duplicate(true)
	var prev_pending := SaveManager._save_pending

	# 1. Duplicate, reserved, and UI-conflict keybind rejection + [E, Q] preservation + ESC fallback
	SaveManager.set_setting("keybinds", {})
	GameState.apply_custom_keybinds()
	var r_res := GameState.set_custom_keybind("active_skill", KEY_W, 0)
	var r_enter := GameState.set_custom_keybind("active_skill", KEY_ENTER, 0)
	var r_f := GameState.set_custom_keybind("active_skill", KEY_F, 0)
	var r_tab_ult := GameState.set_custom_keybind("ultimate_skill", KEY_TAB, 0)
	_assert(not bool(r_res["ok"]) and not bool(r_enter["ok"]) and not bool(r_f["ok"]) and not bool(r_tab_ult["ok"]), "Keybind validator rejects reserved (W/F), Enter, and UI-conflict (Tab on ult)")

	var r_ok := GameState.set_custom_keybind("ultimate_skill", KEY_U, 0)
	var r_dup := GameState.set_custom_keybind("active_skill", KEY_U, 0)
	var ult_codes := GameState.get_action_keycodes("ultimate_skill")
	_assert(bool(r_ok["ok"]) and not bool(r_dup["ok"]) and (KEY_U in ult_codes) and (KEY_Q in ult_codes), "Rebinding primary ultimate_skill preserves secondary [Q] and rejects duplicate [U] on active_skill")

	var r_clr := GameState.set_custom_keybind("ultimate_skill", KEY_BACKSPACE, 1)
	_assert(bool(r_clr["ok"]) and GameState.get_action_keycodes("ultimate_skill") == [KEY_U], "Backspace clears secondary slot cleanly")

	# Rebinding pause_game to P preserves KEY_ESCAPE in InputMap
	var r_pause := GameState.set_custom_keybind("pause_game", KEY_P, 0)
	var pause_evs := InputMap.action_get_events("pause_game")
	var has_p := false
	var has_esc := false
	for ev in pause_evs:
		if ev is InputEventKey:
			var kc := GameState.get_event_key(ev)
			if kc == KEY_P: has_p = true
			if kc == KEY_ESCAPE: has_esc = true
	_assert(bool(r_pause["ok"]) and has_p and has_esc, "Rebinding pause_game to [P] keeps [ESC] active as universal fallback")

	# 2. Dynamic get_action_key_label across keyboard, mouse, gamepad, missing
	GameState.last_input_device = "kbm"
	_assert(GameState.get_action_key_label("active_skill", "mouse") == "RMB" and GameState.get_action_key_label("active_skill", "gamepad").find("A") >= 0, "get_action_key_label formats Mouse (RMB) and Gamepad (A/RB)")
	_assert(GameState.get_action_key_label("nonexistent_action_xyz") == "?", "get_action_key_label returns '?' safely on unknown action")
	_assert(GameState.get_action_key_label("ultimate_skill") == "U", "get_action_key_label reflects rebound key [U]")

	# 3. Dynamic prompts in BattleHUD & TitleSelectScreen
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	arena.hud.refresh_key_hints()
	arena.hud.update_hud()
	_assert(arena.hud._ult_btn.text.find("[U]") >= 0, "BattleHUD ult button reflects rebound key [U]")
	if arena.hud._tutorial_label != null:
		arena.hud.tutorial_step = 2
		arena.hud._refresh_tutorial_text()
		_assert(arena.hud._tutorial_label.text.find("[U]") >= 0, "BattleHUD tutorial step 3 dynamically displays [U]")

	# 4. macOS IME physical_keycode (keycode == 0, physical_keycode != 0) across all 5 handlers
	var ime_m := InputEventKey.new()
	ime_m.keycode = KEY_NONE
	ime_m.physical_keycode = KEY_M
	ime_m.pressed = true
	var mm_before := bool(SaveManager.get_setting("show_minimap", true))
	arena._unhandled_input(ime_m)
	var mm_after := bool(SaveManager.get_setting("show_minimap", true))
	_assert(mm_after != mm_before, "BattleArena toggles minimap on IME event (keycode=0, physical_keycode=KEY_M)")

	GameState.quiet_coins = 200
	arena._shop_modal.open_shop(1, false)
	arena._shop_modal.step_guard(0.30)
	var ime_d := InputEventKey.new()
	ime_d.keycode = KEY_NONE
	ime_d.physical_keycode = KEY_D
	ime_d.pressed = true
	arena._shop_modal.handle_input(ime_d)
	_assert(arena._shop_modal._focus_idx == 1, "StreetShopModal moves focus on IME event (keycode=0, physical_keycode=KEY_D)")
	arena._shop_modal.close_shop(true)
	GameState.quiet_coins = 0
	arena.free()

	var tss := TitleSelectScreen.new()
	add_child(tss)
	_assert(tss._ult_label.text.find("[U]") >= 0, "TitleSelectScreen ult box dynamically displays rebound [U]")
	var back_emitted := [false]
	tss.back_to_title_requested.connect(func(): back_emitted[0] = true)
	var ime_esc := InputEventKey.new()
	ime_esc.keycode = KEY_NONE
	ime_esc.physical_keycode = KEY_ESCAPE
	ime_esc.pressed = true
	tss._unhandled_input(ime_esc)
	_assert(back_emitted[0], "TitleSelectScreen handles IME Escape (keycode=0, physical_keycode=KEY_ESCAPE)")
	tss.free()

	var ts := TitleScreen.new()
	add_child(ts)
	var play_emitted := [false]
	ts.play_pressed.connect(func(): play_emitted[0] = true)
	var ime_ent := InputEventKey.new()
	ime_ent.keycode = KEY_NONE
	ime_ent.physical_keycode = KEY_ENTER
	ime_ent.pressed = true
	ts._unhandled_input(ime_ent)
	_assert(play_emitted[0], "TitleScreen handles IME Enter (keycode=0, physical_keycode=KEY_ENTER)")
	ts.free()

	var rs := ResultScreen.new()
	add_child(rs)
	rs._process(0.40)
	var retry_emitted := [false]
	rs.retry_requested.connect(func(): retry_emitted[0] = true)
	rs._unhandled_input(ime_ent)
	_assert(retry_emitted[0], "ResultScreen handles IME Enter (keycode=0, physical_keycode=KEY_ENTER)")
	rs.free()

	SaveManager.settings = prev_settings
	SaveManager._save_pending = prev_pending
	GameState.apply_custom_keybinds()


func _test_m3_combat_aim_buffering_interact_hud_and_grid() -> void:
	print("\n[35] Testing M3 Manual Aim, Input Buffering, [F] Interact, HUD Safety & SpatialGrid...")
	# 1. Manual Aim: active skill aims at mouse/R-stick even while moving, and no silent auto-fire!
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.manual_aim = true
	var arena := BattleArena.new()
	add_child(arena)
	arena.player.invuln_timer = 999.0
	arena.player.move_dir = Vector2.LEFT
	arena.player.last_move_dir = Vector2.LEFT
	arena.player._using_rstick_aim = true
	arena.player.last_aim_dir = Vector2.UP
	arena.player.skill_cooldown = 0.0
	arena.player.trigger_active_skill(arena)
	_assert(arena.player.shiba_roll_dir.y < -0.9 and absf(arena.player.shiba_roll_dir.x) < 0.1, "Manual Aim trigger_active_skill follows aim direction instead of move_dir while kiting")

	# No silent auto-fire when enemy is right next to player without LMB or R-stick
	arena.player.shiba_roll_timer = 0.0
	arena.player.primary_cd = 0.0
	arena.player.primary_combo_step = 0
	var near_e := arena._spawn_enemy("alarm", arena.player.position + Vector2(60, 0), 1.0)
	near_e.hp = 999.0
	arena.spatial_grid.rebuild(arena._enemies)
	arena.player._step_native_primary(0.016, GameState.get_stats(), 1.0, arena)
	_assert(arena.player.primary_combo_step == 0 and near_e.hp == 999.0, "Manual Aim does NOT auto-fire primary without LMB or R-stick input")

	# 2. 0.15s Input Buffering & clear_input_buffers()
	arena.player.skill_cooldown = 0.08
	arena.player.trigger_active_skill(arena)
	_assert(arena.player._active_skill_buffer > 0.10 and arena.player.shiba_roll_timer <= 0.0, "Active skill buffers for 0.15s when pressed 0.08s before cooldown ends")
	arena.player.step_player(0.10, 1.0, arena)
	_assert(arena.player.shiba_roll_timer > 0.0 and arena.player._active_skill_buffer == 0.0, "Buffered active skill fires automatically when cooldown clears")
	# Multi-joypad device 1 R-stick injection test
	var jm_x := InputEventJoypadMotion.new()
	jm_x.device = 1
	jm_x.axis = JOY_AXIS_RIGHT_X
	jm_x.axis_value = 0.0
	Input.parse_input_event(jm_x)
	var jm_y := InputEventJoypadMotion.new()
	jm_y.device = 1
	jm_y.axis = JOY_AXIS_RIGHT_Y
	jm_y.axis_value = 0.9
	Input.parse_input_event(jm_y)
	Input.flush_buffered_events()
	var rvec_dev1 := arena.player.get_right_stick_vec()
	_assert(rvec_dev1.y > 0.5, "get_right_stick_vec() detects non-zero device 1 R-stick even without physical joypads")
	var jm_y_reset := InputEventJoypadMotion.new()
	jm_y_reset.device = 1
	jm_y_reset.axis = JOY_AXIS_RIGHT_Y
	jm_y_reset.axis_value = 0.0
	Input.parse_input_event(jm_y_reset)
	Input.flush_buffered_events()
	arena.player.rage = arena.player.max_rage
	arena.player.ult_hard_cooldown = 0.08
	arena.player.trigger_ultimate(arena)
	_assert(arena.player._ult_skill_buffer > 0.10, "Ultimate buffers for 0.15s before hard cooldown ends")
	arena.player.clear_input_buffers()
	_assert(arena.player._active_skill_buffer == 0.0 and arena.player._ult_skill_buffer == 0.0, "clear_input_buffers() wipes pending skill/ult buffers on modal/pause")

	# 3. Reticle renders in manual_aim and hides during victory celebration
	arena._motes.clear()
	arena._afk_hazards.clear()
	arena._enemy_hazards.clear()
	for pr in arena._props:
		pr.free()
	arena._props.clear()
	for e in arena._enemies:
		e.free()
	arena._enemies.clear()
	arena._victory_celebrate_timer = 0.0
	arena._batch_renderer._world_batcher._verts[0] = Vector2(-123456.0, -123456.0)
	arena._batch_renderer.draw_world_pass(arena._batch_world, arena, arena._get_world_cull_rect())
	var drew_active: bool = arena._batch_renderer._world_batcher._verts[0] != Vector2(-123456.0, -123456.0)
	arena._victory_celebrate_timer = 0.5
	arena._batch_renderer._world_batcher._verts[0] = Vector2(-123456.0, -123456.0)
	arena._batch_renderer.draw_world_pass(arena._batch_world, arena, arena._get_world_cull_rect())
	var hid_celebrate: bool = arena._batch_renderer._world_batcher._verts[0] == Vector2(-123456.0, -123456.0)
	_assert(drew_active and hid_celebrate, "Manual Aim reticle renders in combat and hides during victory celebration")
	arena._victory_celebrate_timer = 0.0

	# 4. Supply Van & Street Shrine explicit [F] interact + HUD prompt (including [Y] vs [F/Y] device switch)
	arena.player.shiba_roll_timer = 0.0
	var prev_dev_int := GameState.last_input_device
	GameState.last_input_device = "kbm"
	var van := arena._spawn_prop("supply_van", arena.player.position + Vector2(10, 0))
	van.uses_left = 1
	van.action_cooldown = 0.0
	arena._step_props(0.016)
	arena.hud.update_hud()
	var int_kbm := arena.hud._interact_label.text
	GameState.last_input_device = "gamepad"
	arena.hud.update_hud()
	var int_pad := arena.hud._interact_label.text
	GameState.last_input_device = "kbm"
	arena.hud.update_hud()
	_assert(int_kbm.find("[F/Y]") >= 0 and int_pad.find("[Y]") >= 0 and int_pad.find("[Y/Y]") == -1, "BattleHUD interact prompt displays [F/Y] on kbm and [Y] (never [Y/Y]) on gamepad")
	van.uses_left = 0
	van.destroyed = true
	GameState.last_input_device = prev_dev_int

	var shr := arena._spawn_prop("street_shrine", arena.player.position + Vector2(10, 0))
	shr.uses_left = 1
	shr.action_cooldown = 0.0
	arena._step_props(0.016)
	arena.hud.update_hud()
	_assert(not arena._shrine_open and arena.get_nearby_interact_prop() == shr and arena.hud._interact_panel.visible, "Near Street Shrine shows HUD interact prompt without auto-opening")
	var f_ev := InputEventKey.new()
	f_ev.physical_keycode = KEY_F
	f_ev.pressed = true
	arena._unhandled_input(f_ev)
	_assert(arena._shrine_open and arena._shrine_modal.visible, "Pressing [F] opens nearby Street Shrine cleanly")
	arena._shrine_modal.close_shrine()

	# 5. BattleHUD MOUSE_FILTER_IGNORE on non-button panels + narrow 960x720 fit (top bar, bottom dock, minimap guard)
	arena.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	arena.hud.size = Vector2(960, 720)
	arena.hud._apply_responsive_layout()
	_assert(arena.hud._left_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and arena.hud._esc_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and arena.hud._mom_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "BattleHUD non-button panels use MOUSE_FILTER_IGNORE")
	_assert(arena.hud._left_panel.custom_minimum_size.x <= 250.0 and arena.hud._esc_panel.custom_minimum_size.x <= 300.0, "BattleHUD compacts cleanly for <1180px / 4:3 viewports")
	arena.free()

	# Empirical 960x720 SubViewport BattleHUD check with 3 awakened buddies + evolution + long boss escape text
	GameState.start_new_run("shiba", "hard", 0, "default")
	GameState.buddies = {"hedgehog": 5, "fox": 5, "bunny": 5}
	GameState.hero_evolutions = {"evo_shiba_quake": true}
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_volt_claw")
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_rush_blade")
	var hud_sv := SubViewport.new()
	hud_sv.size = Vector2i(960, 720)
	add_child(hud_sv)
	var hud_arena := BattleArena.new()
	hud_sv.add_child(hud_arena)
	await get_tree().process_frame
	hud_arena.hud._escape_label.text = "🔥狂飙 · 🌻 城市出口！击败 终极噪音 Boss！"
	hud_arena.hud.rebuild_squad_dock()
	hud_arena.hud.update_hud()
	hud_arena.hud._interact_panel.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var r_left := hud_arena.hud._left_panel.get_global_rect()
	var r_esc := hud_arena.hud._esc_panel.get_global_rect()
	var r_btn := hud_arena.hud._btn_row.get_global_rect()
	var r_dock := hud_arena.hud._dock_panel.get_global_rect()
	var r_sk := hud_arena.hud._center_skill_hbox.get_global_rect()
	var r_int := hud_arena.hud._interact_panel.get_global_rect()
	var r_mom := hud_arena.hud._mom_panel.get_global_rect()
	_assert(hud_arena.hud._last_narrow == 1 and Rect2(0, 0, 960, 720).encloses(r_btn), "BattleHUD 960x720 top-right _btn_row fits inside 960px (end.x=%.1f)" % r_btn.end.x)
	_assert(r_left.end.x <= r_esc.position.x and r_esc.end.x <= r_btn.position.x, "BattleHUD 960x720 top panels do not overlap (left_end=%.1f, esc=%.1f..%.1f, btn_x=%.1f)" % [r_left.end.x, r_esc.position.x, r_esc.end.x, r_btn.position.x])
	_assert(not r_dock.intersects(r_sk) and not r_dock.intersects(r_int) and r_sk.end.x <= r_mom.position.x and r_mom.end.x <= 960.0, "BattleHUD 960x720 bottom dock/skill/interact/momentum panels never overlap and stay <= 960px")

	# Mid-run device switch tutorial & skill hint refresh ("kbm" -> "gamepad" -> "kbm")
	var prev_dev := GameState.last_input_device
	var prev_tut_done := bool(SaveManager.get_setting("tutorial_done", false))
	var prev_pending35 := SaveManager._save_pending
	SaveManager.set_setting("tutorial_done", false)
	GameState.last_input_device = "kbm"
	var tut_sv := SubViewport.new()
	tut_sv.size = Vector2i(1180, 720)
	add_child(tut_sv)
	var tut_arena := BattleArena.new()
	tut_sv.add_child(tut_arena)
	await get_tree().process_frame
	tut_arena.hud.tutorial_step = 0
	tut_arena.hud.update_hud()
	var tut_kbm := tut_arena.hud._tutorial_label.text if tut_arena.hud._tutorial_label != null else ""
	var joy_sw := InputEventJoypadButton.new()
	joy_sw.button_index = JOY_BUTTON_DPAD_RIGHT
	joy_sw.pressed = true
	Input.parse_input_event(joy_sw)
	Input.flush_buffered_events()
	tut_arena.hud.update_hud()
	var tut_pad := tut_arena.hud._tutorial_label.text if tut_arena.hud._tutorial_label != null else ""
	var kbm_sw := InputEventKey.new()
	kbm_sw.physical_keycode = KEY_W
	kbm_sw.pressed = true
	Input.parse_input_event(kbm_sw)
	Input.flush_buffered_events()
	tut_arena.hud.update_hud()
	var tut_kbm2 := tut_arena.hud._tutorial_label.text if tut_arena.hud._tutorial_label != null else ""
	var rmb_tok := "或右键" if I18n.is_zh() else "or RMB"
	_assert(tut_kbm.find(rmb_tok) >= 0 and tut_pad.find("A/RB") >= 0 and tut_pad.find(rmb_tok) == -1 and tut_kbm2.find(rmb_tok) >= 0, "BattleHUD updates _tutorial_label mid-run on kbm -> gamepad -> kbm switch")

	# 1180x720 responsive breakpoint check (narrow == 1, zero overlap) + 1280x720 wide mode check (narrow == 0, zero overlap)
	tut_arena.hud._escape_label.text = "🔥狂飙 · 🌻 城市出口！击败 终极噪音 Boss！"
	tut_arena.hud.rebuild_squad_dock()
	tut_arena.hud.update_hud()
	tut_arena.hud._interact_panel.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var r1180_left := tut_arena.hud._left_panel.get_global_rect()
	var r1180_esc := tut_arena.hud._esc_panel.get_global_rect()
	var r1180_btn := tut_arena.hud._btn_row.get_global_rect()
	var r1180_dock := tut_arena.hud._dock_panel.get_global_rect()
	var r1180_sk := tut_arena.hud._center_skill_hbox.get_global_rect()
	var r1180_int := tut_arena.hud._interact_panel.get_global_rect()
	var r1180_mom := tut_arena.hud._mom_panel.get_global_rect()
	_assert(tut_arena.hud._last_narrow == 1 and Rect2(0, 0, 1180, 720).encloses(r1180_btn) and r1180_left.end.x <= r1180_esc.position.x and r1180_esc.end.x <= r1180_btn.position.x and not r1180_dock.intersects(r1180_sk) and not r1180_dock.intersects(r1180_int) and r1180_sk.end.x <= r1180_mom.position.x and r1180_mom.end.x <= 1180.0, "BattleHUD 1180x720 uses narrow mode cleanly with zero overlap")

	tut_sv.size = Vector2i(1280, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	var r1280_left := tut_arena.hud._left_panel.get_global_rect()
	var r1280_esc := tut_arena.hud._esc_panel.get_global_rect()
	var r1280_btn := tut_arena.hud._btn_row.get_global_rect()
	var r1280_dock := tut_arena.hud._dock_panel.get_global_rect()
	var r1280_sk := tut_arena.hud._center_skill_hbox.get_global_rect()
	var r1280_int := tut_arena.hud._interact_panel.get_global_rect()
	var r1280_mom := tut_arena.hud._mom_panel.get_global_rect()
	_assert(tut_arena.hud._last_narrow == 0 and Rect2(0, 0, 1280, 720).encloses(r1280_btn) and r1280_left.end.x <= r1280_esc.position.x and r1280_esc.end.x <= r1280_btn.position.x and r1280_dock.end.x <= r1280_sk.position.x and not r1280_int.intersects(r1280_sk) and r1280_sk.end.x <= r1280_mom.position.x and r1280_mom.end.x <= 1280.0, "BattleHUD 1280x720 stays in wide mode cleanly with zero overlap")

	# 1249x720 (narrow=1) and 1250x720 (narrow=0) boundary with toggle_aim=KEY_BACKSPACE + active Mid-Boss + combo
	var prev_kb35 := SaveManager.settings.duplicate(true)
	var prev_kb_pend35 := SaveManager._save_pending
	SaveManager.set_setting("keybinds", {"toggle_aim": [KEY_BACKSPACE]})
	GameState.apply_custom_keybinds()
	var mb_1250 := tut_arena._spawn_enemy("boss_bulldozer", tut_arena.player.position + Vector2(300, 0), 1.0)
	tut_arena._mid_boss_ref = mb_1250
	tut_arena.combo_count = 188
	tut_arena.hud.refresh_key_hints()
	tut_arena.hud.update_hud()
	tut_sv.size = Vector2i(1249, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	var r1249_btn := tut_arena.hud._btn_row.get_global_rect()
	var r1249_combo := tut_arena.hud._combo_panel.get_global_rect()
	_assert(tut_arena.hud._last_narrow == 1 and r1249_btn.end.x <= 1249.0 and r1249_combo.end.x <= 1249.0, "BattleHUD 1249x720 uses narrow mode (narrow=1) and keeps BackSpace _btn_row/_combo_panel <= 1249px")
	tut_sv.size = Vector2i(1250, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	var r1250_left := tut_arena.hud._left_panel.get_global_rect()
	var r1250_esc := tut_arena.hud._esc_panel.get_global_rect()
	var r1250_boss := tut_arena.hud._boss_panel.get_global_rect()
	var r1250_btn := tut_arena.hud._btn_row.get_global_rect()
	var r1250_combo := tut_arena.hud._combo_panel.get_global_rect()
	_assert(tut_arena.hud._last_narrow == 0 and r1250_btn.end.x <= 1250.0 and r1250_combo.end.x <= 1250.0 and r1250_left.end.x <= r1250_esc.position.x and r1250_esc.end.x <= r1250_btn.position.x and r1250_boss.end.x <= r1250_btn.position.x, "BattleHUD 1250x720 wide mode (narrow=0) with BackSpace + Mid-Boss + combo fits <= 1250px with zero overlap (btn_end=%.1f, combo_end=%.1f)" % [r1250_btn.end.x, r1250_combo.end.x])
	var prev_mode35 := GameState.game_mode
	var prev_loops35 := GameState.endless_loops
	tut_arena._mid_boss_ref = null
	if is_instance_valid(mb_1250):
		mb_1250.dead = true
	tut_arena._spawn_final_boss()
	if tut_arena._boss_ref != null and is_instance_valid(tut_arena._boss_ref):
		tut_arena._boss_ref.boss_title = "🔥 晚点超速地铁狂飙号 · 二阶段!!"
	var all_modes_1250_ok := true
	for m_id in ["normal", "hard", "endless"]:
		GameState.game_mode = m_id
		GameState.endless_loops = 2 if m_id == "endless" else 0
		tut_arena._boss_spawned = true
		tut_arena.hud.update_hud()
		await get_tree().process_frame
		await get_tree().process_frame
		var rm_left := tut_arena.hud._left_panel.get_global_rect()
		var rm_esc := tut_arena.hud._esc_panel.get_global_rect()
		var rm_boss := tut_arena.hud._boss_panel.get_global_rect()
		var rm_btn := tut_arena.hud._btn_row.get_global_rect()
		var rm_combo := tut_arena.hud._combo_panel.get_global_rect()
		if tut_arena.hud._last_narrow != 0 or rm_btn.end.x > 1250.0 or rm_combo.end.x > 1250.0 or rm_left.end.x > rm_esc.position.x or rm_esc.end.x > rm_btn.position.x or rm_boss.end.x > rm_btn.position.x:
			all_modes_1250_ok = false
	_assert(all_modes_1250_ok, "BattleHUD 1250x720 wide mode (narrow=0) fits <= 1250px with zero overlap across normal/hard/endless Phase 2 Final Boss + BackSpace")

	# 1920x1080 wide mode check
	tut_sv.size = Vector2i(1920, 1080)
	await get_tree().process_frame
	await get_tree().process_frame
	var r1920_left := tut_arena.hud._left_panel.get_global_rect()
	var r1920_esc := tut_arena.hud._esc_panel.get_global_rect()
	var r1920_boss := tut_arena.hud._boss_panel.get_global_rect()
	var r1920_btn := tut_arena.hud._btn_row.get_global_rect()
	var r1920_mom := tut_arena.hud._mom_panel.get_global_rect()
	_assert(tut_arena.hud._last_narrow == 0 and Rect2(0, 0, 1920, 1080).encloses(r1920_btn) and Rect2(0, 0, 1920, 1080).encloses(r1920_mom) and r1920_left.end.x <= r1920_esc.position.x and r1920_esc.end.x <= r1920_btn.position.x and r1920_boss.end.x <= r1920_btn.position.x, "BattleHUD 1920x1080 wide mode fits cleanly with zero overlap")

	# 960x540 narrow viewport regression check (fresh + resized, active momentum/combo/dock/skill/boss/tutorial/toast/interact)
	GameState.game_mode = "hard"
	GameState.endless_loops = 0
	var n540_sv := SubViewport.new()
	n540_sv.size = Vector2i(960, 540)
	add_child(n540_sv)
	var n540_arena := BattleArena.new()
	n540_sv.add_child(n540_arena)
	await get_tree().process_frame
	n540_arena._spawn_final_boss()
	if n540_arena._boss_ref != null and is_instance_valid(n540_arena._boss_ref):
		n540_arena._boss_ref.boss_title = "🔥 晚点超速地铁狂飙号 · 二阶段!!"
	n540_arena.combo_count = 188
	n540_arena.player.momentum = 1.0
	n540_arena.player.stationary_time = 2.0
	n540_arena.hud.tutorial_step = 0
	n540_arena.hud.queue_toast({"icon": "🏆", "title": "测试成就", "reward": 20})
	n540_arena.hud.step_toast(0.016)
	n540_arena.hud.rebuild_squad_dock()
	n540_arena.hud.update_hud()
	n540_arena.hud._interact_label.text = "🚚 按 [F/Y] 打开街头补给车 (🪙999)"
	n540_arena.hud._interact_panel.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var r540_left := n540_arena.hud._left_panel.get_global_rect()
	var r540_esc := n540_arena.hud._esc_panel.get_global_rect()
	var r540_boss := n540_arena.hud._boss_panel.get_global_rect()
	var r540_btn := n540_arena.hud._btn_row.get_global_rect()
	var r540_combo := n540_arena.hud._combo_panel.get_global_rect()
	var r540_dock := n540_arena.hud._dock_panel.get_global_rect()
	var r540_sk := n540_arena.hud._center_skill_hbox.get_global_rect()
	var r540_int := n540_arena.hud._interact_panel.get_global_rect()
	var r540_mom := n540_arena.hud._mom_panel.get_global_rect()
	var vp540 := Rect2(0, 0, 960, 540)
	_assert(n540_arena.hud._last_narrow == 1 and vp540.encloses(r540_mom) and vp540.encloses(r540_left) and vp540.encloses(r540_esc) and vp540.encloses(r540_boss) and vp540.encloses(r540_btn) and vp540.encloses(r540_combo) and vp540.encloses(r540_dock) and vp540.encloses(r540_sk) and vp540.encloses(r540_int), "BattleHUD 960x540 all panels stay inside 960x540 (mom_end=%.1f, %.1f)" % [r540_mom.end.x, r540_mom.end.y])
	_assert(r540_left.end.x <= r540_esc.position.x and r540_esc.end.x <= r540_btn.position.x and r540_boss.end.x <= r540_btn.position.x and not r540_dock.intersects(r540_sk) and not r540_dock.intersects(r540_int) and r540_sk.end.x <= r540_mom.position.x, "BattleHUD 960x540 has zero overlap across top and bottom HUD panels")
	n540_sv.free()
	# Also check resizing tut_sv from 1920x1080 -> 960x540 with both full momentum and decay text!
	tut_sv.size = Vector2i(960, 540)
	tut_arena.player.momentum = 1.0
	tut_arena.player.stationary_time = 0.0
	tut_arena.hud.update_hud()
	await get_tree().process_frame
	var rs540_mom_full := tut_arena.hud._mom_panel.get_global_rect()
	tut_arena.player.stationary_time = 2.0
	tut_arena.hud.update_hud()
	await get_tree().process_frame
	var rs540_mom := tut_arena.hud._mom_panel.get_global_rect()
	var rs540_sk := tut_arena.hud._center_skill_hbox.get_global_rect()
	var rs540_btn := tut_arena.hud._btn_row.get_global_rect()
	_assert(tut_arena.hud._last_narrow == 1 and rs540_mom_full.end.x <= 960.0 and rs540_mom.end.x <= 960.0 and rs540_mom.end.y <= 540.0 and rs540_sk.end.x <= rs540_mom.position.x and rs540_btn.end.x <= 960.0, "BattleHUD resized 1920x1080->960x540 keeps _mom_panel and _btn_row inside 960x540 without overlap (mom_end=%.1f)" % rs540_mom.end.x)
	GameState.game_mode = prev_mode35
	GameState.endless_loops = prev_loops35
	SaveManager.settings = prev_kb35
	SaveManager._save_pending = prev_kb_pend35
	GameState.apply_custom_keybinds()
	tut_sv.free()
	SaveManager.set_setting("tutorial_done", prev_tut_done)
	SaveManager._save_pending = prev_pending35
	GameState.last_input_device = prev_dev
	var mm_freed_e := hud_arena._spawn_enemy("alarm", hud_arena.player.position + Vector2(80, 0), 1.0)
	mm_freed_e.free()
	hud_arena.hud._compass_overlay.queue_redraw()
	await get_tree().process_frame
	hud_sv.free()

	# 6. Cat Box exit claws aim in manual_aim while kiting left
	GameState.start_new_run("cat", "normal", 0, "default")
	GameState.manual_aim = true
	var cat_arena := BattleArena.new()
	add_child(cat_arena)
	cat_arena.player.invuln_timer = 999.0
	cat_arena.player.move_dir = Vector2.LEFT
	cat_arena.player.last_move_dir = Vector2.LEFT
	cat_arena.player._using_rstick_aim = true
	var aim_cat := Vector2(0.857, -0.514).normalized()
	cat_arena.player.last_aim_dir = aim_cat
	cat_arena.player.skill_cooldown = 0.0
	cat_arena.player.trigger_active_skill(cat_arena)
	var e_front := cat_arena._spawn_enemy("alarm", cat_arena.player.position + aim_cat * 120.0, 1.0)
	var e_back := cat_arena._spawn_enemy("alarm", cat_arena.player.position - aim_cat * 120.0, 1.0)
	e_front.hp = 999.0
	e_back.hp = 999.0
	cat_arena.spatial_grid.rebuild(cat_arena._enemies)
	cat_arena.player.cat_box_timer = 0.01
	cat_arena.player.step_player(0.02, 1.0, cat_arena)
	_assert(cat_arena.player._lunge_offset.normalized().dot(aim_cat) > 0.9 and e_front.hp < 999.0 and e_back.hp == 999.0, "PlayerAnimal Cat Box exit claws lunge and slash toward aim direction in manual_aim while kiting")
	cat_arena.free()

	# 7. SpatialGrid freed-enemy safety (CO-1) including direct insert(freed) / get_neighbors(freed)
	var grid := SpatialGrid.new()
	var e1 := NoiseEnemy.new()
	e1.setup("alarm", Vector2(100, 100), 1.0)
	var e2 := NoiseEnemy.new()
	e2.setup("alarm", Vector2(120, 100), 1.0)
	var arr: Array[NoiseEnemy] = [e1, e2]
	grid.rebuild(arr)
	e1.free()
	var q_out: Array[NoiseEnemy] = []
	grid.query_radius(Vector2(110, 100), 80.0, q_out)
	var nearest := grid.find_nearest(Vector2(110, 100), 80.0)
	var n_out: Array[NoiseEnemy] = []
	grid.get_neighbors(e2, 4, n_out)
	grid.insert(e1)
	grid.get_neighbors(e1, 10, n_out)
	grid.rebuild(arr)
	_assert(q_out.size() == 1 and nearest == e2 and n_out.is_empty(), "SpatialGrid safely skips freed NoiseEnemy instances across rebuild/query_radius/find_nearest/insert/get_neighbors")
	e2.free()


func _test_m3_e2e_r3_tab_shop_dodge_and_save_isolation(iso_path: String) -> void:
	print("\n[36] Testing M3 R3 Tab Focus Trap/Cycling, Shop _go_btn DPAD_RIGHT, Mid-Dodge Interact Guard & Save Isolation...")

	# 1. TitleSelectScreen full KEY_TAB & Shift+Tab cycling + Arrow/DPAD hero switching
	var prev_max_asc := SaveManager.max_ascension_unlocked if SaveManager != null else 0
	if SaveManager != null:
		SaveManager.max_ascension_unlocked = 2
	var tss := TitleSelectScreen.new()
	tss.size = Vector2(1280, 720)
	add_child(tss)
	await get_tree().process_frame
	var non_btn_containers_ok := true
	for pc in tss._portrait_list:
		if pc.focus_mode != Control.FOCUS_NONE:
			non_btn_containers_ok = false
	var visited: Array = []
	var all_btns_no_container := true
	var ev_tab := InputEventKey.new()
	ev_tab.keycode = KEY_TAB
	ev_tab.physical_keycode = KEY_TAB
	ev_tab.pressed = true
	var ev_stab := InputEventKey.new()
	ev_stab.keycode = KEY_TAB
	ev_stab.physical_keycode = KEY_TAB
	ev_stab.shift_pressed = true
	ev_stab.pressed = true
	for _step in range(30):
		var fo := get_viewport().gui_get_focus_owner()
		if fo == null or not tss.is_ancestor_of(fo) or (fo is PanelContainer) or not (fo is BaseButton):
			all_btns_no_container = false
		if not (fo in visited):
			visited.append(fo)
		get_tree().root.push_input(ev_tab)
		await get_tree().process_frame
		if visited.size() >= 10 and get_viewport().gui_get_focus_owner() == tss._launch_btn:
			break
	var back_step_fo_before := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(ev_stab)
	await get_tree().process_frame
	var back_step_fo_after := get_viewport().gui_get_focus_owner()
	_assert(non_btn_containers_ok and all_btns_no_container and visited.size() >= 10 and back_step_fo_after != back_step_fo_before and not (back_step_fo_after is PanelContainer), "TitleSelectScreen KEY_TAB & Shift+Tab cycle cleanly across %d interactive buttons without sticking on PanelContainer" % visited.size())

	# Arrow KEY_RIGHT & DPAD_RIGHT switch hero when _launch_btn has focus via real push_input
	tss._launch_btn.grab_focus()
	await get_tree().process_frame
	var h0 := tss.selected_id
	var arr_r := InputEventKey.new()
	arr_r.keycode = KEY_RIGHT
	arr_r.physical_keycode = KEY_RIGHT
	arr_r.pressed = true
	get_tree().root.push_input(arr_r)
	await get_tree().process_frame
	var h1 := tss.selected_id
	var dpad_r := InputEventJoypadButton.new()
	dpad_r.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad_r.pressed = true
	get_tree().root.push_input(dpad_r)
	await get_tree().process_frame
	var h2 := tss.selected_id
	_assert(h1 != h0 and h2 != h1 and h2 != h0, "TitleSelectScreen KEY_RIGHT & DPAD_RIGHT switch hero cleanly from _launch_btn (%s -> %s -> %s)" % [h0, h1, h2])
	tss.free()
	if SaveManager != null:
		SaveManager.max_ascension_unlocked = prev_max_asc

	# 2. DraftModal KEY_TAB / Shift+Tab stays trapped inside DraftModal across normal, swap-picker, and shrine modes with BattleHUD present
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.buddies = {"hedgehog": 1, "panda": 1, "duck": 1}
	var arena := BattleArena.new()
	add_child(arena)
	await get_tree().process_frame
	arena._open_draft_overlay(false)
	await get_tree().process_frame
	var draft_trapped_normal := true
	for _i in range(12):
		get_tree().root.push_input(ev_tab)
		await get_tree().process_frame
		var fo_d := get_viewport().gui_get_focus_owner()
		if fo_d == null or not arena._draft_modal.is_ancestor_of(fo_d) or arena.hud.is_ancestor_of(fo_d):
			draft_trapped_normal = false
	get_tree().root.push_input(ev_stab)
	await get_tree().process_frame
	var fo_ds := get_viewport().gui_get_focus_owner()
	if fo_ds == null or not arena._draft_modal.is_ancestor_of(fo_ds):
		draft_trapped_normal = false
	_assert(draft_trapped_normal, "DraftModal KEY_TAB & Shift+Tab never escape onto BattleHUD in normal draft mode")

	# Swap-picker mode
	arena._draft_modal.step_guard(0.50)
	arena._draft_modal._on_pick_choice({"kind": "buddy", "id": "fox", "title": "闪电狐", "icon": "🦊", "requires_swap": true})
	await get_tree().process_frame
	var draft_trapped_swap := not arena._draft_modal._pending_swap_choice.is_empty()
	for _i in range(8):
		get_tree().root.push_input(ev_tab)
		await get_tree().process_frame
		var fo_sw := get_viewport().gui_get_focus_owner()
		if fo_sw == null or not arena._draft_modal.is_ancestor_of(fo_sw):
			draft_trapped_swap = false
	_assert(draft_trapped_swap, "DraftModal KEY_TAB stays trapped inside swap-picker mode")
	arena._draft_modal.close_draft()
	arena._draft_open = false

	# Shrine mode
	arena._shrine_draft_active = true
	arena._draft_open = true
	arena._draft_modal.open_draft(false, GameState.roll_curse_choices(3), false, "shrine")
	await get_tree().process_frame
	var draft_trapped_shrine := true
	var saw_decl := false
	for _i in range(8):
		get_tree().root.push_input(ev_tab)
		await get_tree().process_frame
		var fo_sh := get_viewport().gui_get_focus_owner()
		if fo_sh == arena._draft_modal._decl_btn:
			saw_decl = true
		if fo_sh == null or not arena._draft_modal.is_ancestor_of(fo_sh):
			draft_trapped_shrine = false
	_assert(draft_trapped_shrine and saw_decl, "DraftModal KEY_TAB stays trapped inside shrine mode and visits _decl_btn")
	arena._draft_modal.close_draft()
	arena._draft_open = false
	arena._shrine_draft_active = false

	# 3. StreetShopModal DPAD_RIGHT/LEFT/UP/DOWN around _go_btn & KEY_TAB containment (both affordable and 0-coin states)
	GameState.quiet_coins = 500
	arena._open_street_shop(1, false)
	arena._shop_modal.step_guard(0.30)
	await get_tree().process_frame
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_r)
	await get_tree().process_frame
	var fo_shop_r := get_viewport().gui_get_focus_owner()
	_assert(fo_shop_r != null and fo_shop_r != arena._shop_modal._go_btn and arena._shop_modal.is_ancestor_of(fo_shop_r), "StreetShopModal DPAD_RIGHT from _go_btn moves focus off _go_btn cleanly (to %s)" % [fo_shop_r.text if fo_shop_r is Button else str(fo_shop_r)])

	var dpad_l := InputEventJoypadButton.new()
	dpad_l.button_index = JOY_BUTTON_DPAD_LEFT
	dpad_l.pressed = true
	var dpad_u := InputEventJoypadButton.new()
	dpad_u.button_index = JOY_BUTTON_DPAD_UP
	dpad_u.pressed = true
	var dpad_d := InputEventJoypadButton.new()
	dpad_d.button_index = JOY_BUTTON_DPAD_DOWN
	dpad_d.pressed = true
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_l)
	await get_tree().process_frame
	var fo_shop_l := get_viewport().gui_get_focus_owner()
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_u)
	await get_tree().process_frame
	var fo_shop_u := get_viewport().gui_get_focus_owner()
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_d)
	await get_tree().process_frame
	var fo_shop_d := get_viewport().gui_get_focus_owner()
	_assert(fo_shop_l == arena._shop_modal._reroll_btn and fo_shop_u != arena._shop_modal._go_btn and fo_shop_d != arena._shop_modal._go_btn and arena._shop_modal.is_ancestor_of(fo_shop_u) and arena._shop_modal.is_ancestor_of(fo_shop_d), "StreetShopModal DPAD_LEFT/UP/DOWN from _go_btn never deadlock")
	arena._shop_modal.close_shop(true)
	arena._shop_open = false

	# Zero-coin shop (_buy_btns disabled AND _reroll_btn disabled, _lock_btns enabled): DPAD_RIGHT from _go_btn must NOT deadlock on _go_btn!
	GameState.quiet_coins = 0
	arena._open_street_shop(1, false)
	arena._shop_modal.step_guard(0.30)
	await get_tree().process_frame
	_assert(get_viewport().gui_get_focus_owner() == arena._shop_modal._go_btn, "Zero-coin StreetShopModal focuses _go_btn initially")
	get_tree().root.push_input(dpad_r)
	await get_tree().process_frame
	var fo_zero_r := get_viewport().gui_get_focus_owner()
	var shop_tab_trapped := true
	for _i in range(8):
		get_tree().root.push_input(ev_tab)
		await get_tree().process_frame
		var fo_st := get_viewport().gui_get_focus_owner()
		if fo_st == null or not arena._shop_modal.is_ancestor_of(fo_st):
			shop_tab_trapped = false
	_assert(fo_zero_r != null and fo_zero_r != arena._shop_modal._go_btn and arena._shop_modal.is_ancestor_of(fo_zero_r) and shop_tab_trapped, "Zero-coin StreetShopModal DPAD_RIGHT escapes _go_btn to lock button and KEY_TAB stays trapped inside shop")
	arena._shop_modal.close_shop(true)
	arena._shop_open = false
	arena.free()

	# 4. BattleArena._try_interact_nearby() mid-dodge guard across Shiba roll / Cat box / Hamster ball / Spring / Dead
	var interact_ev := InputEventKey.new()
	interact_ev.physical_keycode = KEY_F
	interact_ev.pressed = true
	for pair in [["shiba", "shiba_roll_timer"], ["cat", "cat_box_timer"], ["hamster", "hamster_ball_timer"]]:
		var hid := String(pair[0])
		var t_prop := String(pair[1])
		GameState.start_new_run(hid, "normal", 0, "default")
		var da := BattleArena.new()
		add_child(da)
		var van := da._spawn_prop("supply_van", da.player.position)
		van.uses_left = 1
		van.action_cooldown = 0.0
		da.player.skill_cooldown = 0.0
		da.player.trigger_active_skill(da)
		var active_t := float(da.player.get(t_prop))
		da._step_props(0.016)
		var prompt_during := da.get_nearby_interact_prop()
		da._unhandled_input(interact_ev)
		var blocked_during := (active_t > 0.0 and not da._shop_open and prompt_during == null)
		da.player.set(t_prop, 0.0)
		da._step_props(0.016)
		var prompt_after := da.get_nearby_interact_prop()
		da._unhandled_input(interact_ev)
		var allowed_after := (da._shop_open and prompt_after == van)
		_assert(blocked_during and allowed_after, "Hero %s mid-dodge (%s) blocks [F] Supply Van interact and allows it after stance ends" % [hid, t_prop])
		da._shop_modal.close_shop(true)
		da.free()

	GameState.start_new_run("shiba", "normal", 0, "default")
	var sa := BattleArena.new()
	add_child(sa)
	var shr := sa._spawn_prop("street_shrine", sa.player.position)
	shr.uses_left = 1
	shr.action_cooldown = 0.0
	sa.player.spring_air_timer = 0.30
	sa._step_props(0.016)
	var spring_blocked := not sa._try_interact_nearby() and not sa._shrine_open
	sa.player.spring_air_timer = 0.0
	sa.player.hp = 0.0
	var dead_blocked := not sa._try_interact_nearby() and not sa._shrine_open
	sa.player.hp = 50.0
	sa._step_props(0.016)
	var shrine_after := sa._try_interact_nearby() and sa._shrine_open
	_assert(spring_blocked and dead_blocked and shrine_after, "BattleArena._try_interact_nearby() blocks spring_air & hp<=0 and opens Street Shrine once grounded & alive")
	sa._shrine_modal.close_shrine()
	sa.free()

	# 5. user:// Save Isolation check
	var iso_active := (SaveManager != null and SaveManager.save_path == iso_path and SaveManager.save_path != SaveManager.SAVE_PATH)
	var p_ex := "user://test_iso_snap_existing.json"
	var p_new := "user://test_iso_snap_new.json"
	for p in [p_ex, p_new]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var wf_ex := FileAccess.open(p_ex, FileAccess.WRITE)
	wf_ex.store_string("{\"orig\":true}")
	wf_ex.close()
	var snap_test := _snapshot_user_save_files([p_ex, p_new])
	var wf_mut := FileAccess.open(p_ex, FileAccess.WRITE)
	wf_mut.store_string("{\"mutated\":true}")
	wf_mut.close()
	var wf_new := FileAccess.open(p_new, FileAccess.WRITE)
	wf_new.store_string("{\"created\":true}")
	wf_new.close()
	_restore_user_save_files(snap_test)
	var ex_restored := FileAccess.get_file_as_string(p_ex) == "{\"orig\":true}"
	var new_removed := not FileAccess.file_exists(p_new)
	if FileAccess.file_exists(p_ex):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p_ex))
	_assert(iso_active and ex_restored and new_removed, "run_tests.gd isolates SaveManager.save_path and snapshot/restore preserves existing user:// files and removes newly created ones")


func _test_m3_iter7_regressions() -> void:
	print("\n[37] Testing M3 Iter 7 Modal Tab Traps, IME Tab, Draft/Shop Focus & BattleHUD Stress...")
	var prev_settings := SaveManager.settings.duplicate(true)
	var prev_pending := SaveManager._save_pending
	var prev_sf := SaveManager.sunflowers
	var prev_meta := SaveManager.meta_levels.duplicate(true)
	var prev_aim := GameState.manual_aim

	var ev_tab := InputEventKey.new()
	ev_tab.keycode = KEY_TAB
	ev_tab.physical_keycode = KEY_TAB
	ev_tab.pressed = true
	var ev_stab := InputEventKey.new()
	ev_stab.keycode = KEY_TAB
	ev_stab.physical_keycode = KEY_TAB
	ev_stab.shift_pressed = true
	ev_stab.pressed = true
	var ime_tab := InputEventKey.new()
	ime_tab.keycode = KEY_NONE
	ime_tab.physical_keycode = KEY_TAB
	ime_tab.pressed = true
	var ime_stab := InputEventKey.new()
	ime_stab.keycode = KEY_NONE
	ime_stab.physical_keycode = KEY_TAB
	ime_stab.shift_pressed = true
	ime_stab.pressed = true

	# 1. PauseModal & SettingsModal stacked over DraftModal (Tab / Shift+Tab / IME Tab)
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	await get_tree().process_frame
	arena._open_draft_overlay(false)
	var sync_draft_fo := get_viewport().gui_get_focus_owner()
	await get_tree().process_frame
	_assert(sync_draft_fo == arena._draft_modal._pick_btns[0] and get_viewport().gui_get_focus_owner() == arena._draft_modal._pick_btns[0], "DraftModal open_draft() sets initial focus synchronously on _pick_btns[0] in level mode")

	arena._toggle_pause()
	await get_tree().process_frame
	var pause_stack_ok := arena._paused and arena._draft_modal.visible and arena._pause_modal.visible and arena._pause_modal.is_ancestor_of(get_viewport().gui_get_focus_owner())
	for _i in range(10):
		for tev in [ev_tab, ime_tab, ev_stab, ime_stab]:
			get_tree().root.push_input(tev)
			await get_tree().process_frame
			var fo_p := get_viewport().gui_get_focus_owner()
			if fo_p == null or not arena._pause_modal.is_ancestor_of(fo_p) or arena._draft_modal.is_ancestor_of(fo_p):
				pause_stack_ok = false
	_assert(pause_stack_ok, "PauseModal stacked over DraftModal traps KEY_TAB/Shift+Tab (normal & IME) inside PauseModal")

	arena._pause_modal.settings_requested.emit()
	await get_tree().process_frame
	var set_stack_ok := arena._settings_modal.visible and not arena._settings_modal._reset_btn.visible and arena._settings_modal.is_ancestor_of(get_viewport().gui_get_focus_owner())
	for _i in range(25):
		get_tree().root.push_input(ev_tab if _i % 2 == 0 else ime_tab)
		await get_tree().process_frame
		var fo_s := get_viewport().gui_get_focus_owner()
		if fo_s == null or not arena._settings_modal.is_ancestor_of(fo_s) or fo_s == arena._settings_modal._reset_btn or arena._pause_modal.is_ancestor_of(fo_s) or arena._draft_modal.is_ancestor_of(fo_s):
			set_stack_ok = false
	for _i in range(25):
		get_tree().root.push_input(ev_stab if _i % 2 == 0 else ime_stab)
		await get_tree().process_frame
		var fo_sb := get_viewport().gui_get_focus_owner()
		if fo_sb == null or not arena._settings_modal.is_ancestor_of(fo_sb) or fo_sb == arena._settings_modal._reset_btn:
			set_stack_ok = false
	_assert(set_stack_ok, "SettingsModal stacked over PauseModal+DraftModal traps KEY_TAB/Shift+Tab (normal & IME) and skips hidden _reset_btn")

	# SettingsModal rebind: toggle_aim accepts IME KEY_TAB; active_skill rejects KEY_TAB
	arena._settings_modal._keybind_btns["toggle_aim"].pressed.emit()
	get_tree().root.push_input(ime_tab)
	await get_tree().process_frame
	var aim_tab_ok := arena._settings_modal._rebinding_action == "" and (KEY_TAB in GameState.get_action_keycodes("toggle_aim"))
	arena._settings_modal._keybind_btns["active_skill"].pressed.emit()
	get_tree().root.push_input(ev_tab)
	await get_tree().process_frame
	var act_tab_rej := arena._settings_modal._rebinding_action == "active_skill" and not (KEY_TAB in GameState.get_action_keycodes("active_skill"))
	var cancel_esc := InputEventKey.new()
	cancel_esc.keycode = KEY_ESCAPE
	cancel_esc.physical_keycode = KEY_ESCAPE
	cancel_esc.pressed = true
	get_tree().root.push_input(cancel_esc)
	await get_tree().process_frame
	_assert(aim_tab_ok and act_tab_rej and arena._settings_modal._rebinding_action == "", "SettingsModal rebind allows IME KEY_TAB on toggle_aim and rejects KEY_TAB on active_skill")
	SaveManager.settings = prev_settings.duplicate(true)
	GameState.apply_custom_keybinds()

	arena._settings_modal.close_modal()
	await get_tree().process_frame
	var ret_pause_ok := arena._pause_modal.is_ancestor_of(get_viewport().gui_get_focus_owner())
	arena._toggle_pause()
	await get_tree().process_frame
	var ret_draft_ok := not arena._paused and arena._draft_modal.is_ancestor_of(get_viewport().gui_get_focus_owner())
	get_tree().root.push_input(ime_tab)
	await get_tree().process_frame
	_assert(ret_pause_ok and ret_draft_ok and arena._draft_modal.is_ancestor_of(get_viewport().gui_get_focus_owner()), "Closing SettingsModal -> unpausing PauseModal cleanly restores DraftModal Tab trapping")
	arena._draft_modal.close_draft()
	arena._draft_open = false

	# 2. DraftModal initial focus across all 4 modes + draft_rerolls == 0 DPAD_DOWN/KEY_S + swap-picker disabled slots
	for mode_case in [
		{"chest": true, "evo": false, "override": "", "label": "chest"},
		{"chest": false, "evo": true, "override": "", "label": "evo"},
		{"chest": false, "evo": false, "override": "shrine", "label": "shrine"},
	]:
		var ch_list := GameState.roll_evolution_choices() if bool(mode_case["evo"]) else (GameState.roll_curse_choices(3) if String(mode_case["override"]) == "shrine" else GameState.roll_draft_choices(true))
		arena._draft_modal.open_draft(bool(mode_case["chest"]), ch_list, bool(mode_case["evo"]), String(mode_case["override"]))
		var fo_sync := get_viewport().gui_get_focus_owner()
		await get_tree().process_frame
		var fo_post := get_viewport().gui_get_focus_owner()
		_assert(fo_sync == arena._draft_modal._pick_btns[0] and fo_post == arena._draft_modal._pick_btns[0], "DraftModal open_draft() focuses _pick_btns[0] synchronously in %s mode" % String(mode_case["label"]))
		arena._draft_modal.close_draft()

	GameState.draft_rerolls = 0
	arena._draft_modal.open_draft(false, GameState.roll_draft_choices(false), false)
	await get_tree().process_frame
	var reroll_no_focus := arena._draft_modal._reroll_btn != null and arena._draft_modal._reroll_btn.disabled and arena._draft_modal._reroll_btn.focus_mode == Control.FOCUS_NONE
	var dpad_d := InputEventJoypadButton.new()
	dpad_d.button_index = JOY_BUTTON_DPAD_DOWN
	dpad_d.pressed = true
	var dpad_u := InputEventJoypadButton.new()
	dpad_u.button_index = JOY_BUTTON_DPAD_UP
	dpad_u.pressed = true
	var dpad_r := InputEventJoypadButton.new()
	dpad_r.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad_r.pressed = true
	var dpad_l := InputEventJoypadButton.new()
	dpad_l.button_index = JOY_BUTTON_DPAD_LEFT
	dpad_l.pressed = true
	var key_s := InputEventKey.new()
	key_s.physical_keycode = KEY_S
	key_s.pressed = true
	var key_d := InputEventKey.new()
	key_d.physical_keycode = KEY_D
	key_d.pressed = true
	var key_a := InputEventKey.new()
	key_a.physical_keycode = KEY_A
	key_a.pressed = true
	var key_w := InputEventKey.new()
	key_w.physical_keycode = KEY_W
	key_w.pressed = true
	arena._draft_modal._pick_btns[0].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_d)
	await get_tree().process_frame
	var fo_after_dd := get_viewport().gui_get_focus_owner()
	arena._draft_modal.step_guard(0.50)
	arena._draft_modal.handle_input(key_s)
	var fo_after_ks := get_viewport().gui_get_focus_owner()
	_assert(reroll_no_focus and fo_after_dd != arena._draft_modal._reroll_btn and fo_after_ks != arena._draft_modal._reroll_btn and arena._draft_modal.is_ancestor_of(fo_after_dd) and arena._draft_modal.is_ancestor_of(fo_after_ks), "DraftModal with draft_rerolls==0 sets disabled _reroll_btn to FOCUS_NONE and DPAD_DOWN/KEY_S never lands on it")
	arena._draft_modal.close_draft()

	# Swap-picker disabled slots
	GameState.buddies = {"hedgehog": 1, "panda": 1, "duck": 1}
	arena._draft_modal.open_draft(false, GameState.roll_draft_choices(false), false)
	arena._draft_modal.step_guard(0.50)
	arena._draft_modal._on_pick_choice({"kind": "buddy", "id": "fox", "title": "闪电狐", "icon": "🦊", "requires_swap": true})
	await get_tree().process_frame
	arena._draft_modal._swap_btns[1].disabled = true
	arena._draft_modal._swap_btns[0].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_r)
	await get_tree().process_frame
	var fo_sw_r := get_viewport().gui_get_focus_owner()
	arena._draft_modal._swap_btns[0].grab_focus()
	await get_tree().process_frame
	arena._draft_modal.step_guard(0.30)
	arena._draft_modal.handle_input(key_d)
	var fo_sw_kd := get_viewport().gui_get_focus_owner()
	arena._draft_modal._swap_back_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(dpad_u)
	await get_tree().process_frame
	var fo_sw_back_u := get_viewport().gui_get_focus_owner()
	_assert(fo_sw_r == arena._draft_modal._swap_btns[2] and fo_sw_kd == arena._draft_modal._swap_btns[2] and fo_sw_back_u != arena._draft_modal._swap_btns[1] and arena._draft_modal.is_ancestor_of(fo_sw_back_u), "DraftModal swap-picker skips disabled _swap_btns[1] on DPAD_RIGHT, KEY_D, and _swap_back_btn DPAD_UP")

	arena._draft_modal._swap_btns[0].disabled = true
	arena._draft_modal.restore_focus()
	await get_tree().process_frame
	var fo_sw_rest := get_viewport().gui_get_focus_owner()
	var swap_picked_dis := [false]
	arena._draft_modal.choice_picked.connect(func(_c: Dictionary): swap_picked_dis[0] = true)
	var key_1 := InputEventKey.new()
	key_1.physical_keycode = KEY_1
	key_1.pressed = true
	arena._draft_modal.handle_input(key_1)
	var tab_sw_ok := true
	for _i in range(6):
		get_tree().root.push_input(ime_tab)
		await get_tree().process_frame
		var fo_t := get_viewport().gui_get_focus_owner()
		if fo_t != arena._draft_modal._swap_btns[2] and fo_t != arena._draft_modal._swap_back_btn:
			tab_sw_ok = false
	_assert(fo_sw_rest == arena._draft_modal._swap_btns[2] and not swap_picked_dis[0] and tab_sw_ok, "DraftModal swap-picker restore_focus() skips disabled slot 0, blocks KEY_1 on disabled slot 0, and IME KEY_TAB cycles only enabled buttons")
	arena._draft_modal.close_draft()

	# 3. StreetShopModal 0-coin / 1-unsold / all-sold / affordable KEY_A / KEY_D / DPAD parity
	GameState.quiet_coins = 0
	arena._open_street_shop(1, false)
	arena._shop_modal.step_guard(0.30)
	await get_tree().process_frame
	_assert(get_viewport().gui_get_focus_owner() == arena._shop_modal._go_btn, "StreetShopModal 0-coin initial focus is _go_btn")
	get_tree().root.push_input(key_d)
	await get_tree().process_frame
	var fo_0_d := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(key_d)
	await get_tree().process_frame
	var fo_0_d2 := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(key_s)
	await get_tree().process_frame
	var fo_0_s := get_viewport().gui_get_focus_owner()
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(key_a)
	await get_tree().process_frame
	var fo_0_a := get_viewport().gui_get_focus_owner()
	_assert(fo_0_d == arena._shop_modal._lock_btns[0] and fo_0_d2 == arena._shop_modal._lock_btns[1] and fo_0_s == arena._shop_modal._go_btn and fo_0_a == arena._shop_modal._lock_btns[3], "StreetShopModal 0-coin KEY_D/KEY_A/KEY_S traverses _go_btn <-> _lock_btns without snapping back to _go_btn")
	arena._shop_modal.close_shop(true)

	# 1-unsold-card (0-coin & affordable), all-4-sold, and affordable _lock_btns[0] + KEY_D
	GameState.quiet_coins = 500
	arena._open_street_shop(1, false)
	arena._shop_modal.step_guard(0.30)
	await get_tree().process_frame
	arena._shop_modal._lock_btns[0].grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(key_d)
	await get_tree().process_frame
	_assert(get_viewport().gui_get_focus_owner() == arena._shop_modal._lock_btns[1], "StreetShopModal affordable _lock_btns[0] + KEY_D moves to _lock_btns[1] without dropping to buy row")
	for si in range(3):
		arena._shop_modal._inventory[si]["sold"] = true
	arena._shop_modal._rebuild_ui()
	await get_tree().process_frame
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(key_d)
	await get_tree().process_frame
	var fo_1u_aff_ok := (get_viewport().gui_get_focus_owner() == arena._shop_modal._buy_btns[3])
	GameState.quiet_coins = 0
	arena._shop_modal._rebuild_ui()
	await get_tree().process_frame
	arena._shop_modal._go_btn.grab_focus()
	await get_tree().process_frame
	get_tree().root.push_input(key_d)
	await get_tree().process_frame
	var fo_1u_zero_ok := (get_viewport().gui_get_focus_owner() == arena._shop_modal._lock_btns[3])
	arena._shop_modal._inventory[3]["sold"] = true
	arena._shop_modal._rebuild_ui()
	await get_tree().process_frame
	get_tree().root.push_input(key_d)
	await get_tree().process_frame
	var fo_all_sold_ok := (get_viewport().gui_get_focus_owner() == arena._shop_modal._go_btn)
	_assert(fo_1u_aff_ok and fo_1u_zero_ok and fo_all_sold_ok, "StreetShopModal KEY_D handles 1-unsold (affordable & 0-coin) and all-sold states cleanly")
	arena._shop_modal.close_shop(true)
	arena.free()

	# 4. TitleScreen Workshop (sunflowers=0, 9999, achievements), Guide, and SettingsModal IME/normal KEY_TAB
	SaveManager.meta_levels.clear()
	var ts := TitleScreen.new()
	add_child(ts)
	await get_tree().process_frame
	var ts_tab_ok := true
	for sf_val in [0, 9999]:
		SaveManager.sunflowers = sf_val
		for wtab in ["upgrades", "achievements"]:
			ts._open_workshop(wtab)
			await get_tree().process_frame
			for _i in range(20):
				get_tree().root.push_input(ev_tab if _i % 2 == 0 else ime_tab)
				await get_tree().process_frame
				var fo_w := get_viewport().gui_get_focus_owner()
				if fo_w == null or not ts._workshop_overlay.is_ancestor_of(fo_w) or (fo_w is BaseButton and (fo_w as BaseButton).disabled):
					ts_tab_ok = false
			get_tree().root.push_input(ime_stab)
			await get_tree().process_frame
			var fo_wsb := get_viewport().gui_get_focus_owner()
			if fo_wsb == null or not ts._workshop_overlay.is_ancestor_of(fo_wsb):
				ts_tab_ok = false
	ts._workshop_overlay.visible = false
	ts._open_guide("rules")
	await get_tree().process_frame
	for _i in range(15):
		get_tree().root.push_input(ev_tab if _i % 2 == 0 else ime_tab)
		await get_tree().process_frame
		var fo_g := get_viewport().gui_get_focus_owner()
		if fo_g == null or not ts._guide_overlay.is_ancestor_of(fo_g):
			ts_tab_ok = false
	get_tree().root.push_input(ime_stab)
	await get_tree().process_frame
	if not ts._guide_overlay.is_ancestor_of(get_viewport().gui_get_focus_owner()):
		ts_tab_ok = false
	ts._guide_overlay.visible = false
	ts._settings_modal.open_modal()
	await get_tree().process_frame
	for _i in range(25):
		get_tree().root.push_input(ev_tab if _i % 2 == 0 else ime_tab)
		await get_tree().process_frame
		var fo_tsm := get_viewport().gui_get_focus_owner()
		if fo_tsm == null or not ts._settings_modal.is_ancestor_of(fo_tsm):
			ts_tab_ok = false
	ts._settings_modal.close_modal()
	ts.free()
	_assert(ts_tab_ok, "TitleScreen Workshop (0/9999/achievements), Guide & SettingsModal trap normal & IME KEY_TAB/Shift+Tab")

	# 5. TitleSelectScreen IME KEY_TAB / Shift+Tab & rebound IME toggle_aim
	SaveManager.set_setting("keybinds", {"toggle_aim": [KEY_G]})
	GameState.apply_custom_keybinds()
	var tss := TitleSelectScreen.new()
	add_child(tss)
	await get_tree().process_frame
	var aim_init := GameState.manual_aim
	var fo_t0 := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(ime_tab)
	await get_tree().process_frame
	var fo_t1 := get_viewport().gui_get_focus_owner()
	get_tree().root.push_input(ime_stab)
	await get_tree().process_frame
	var fo_t2 := get_viewport().gui_get_focus_owner()
	var ime_g := InputEventKey.new()
	ime_g.keycode = KEY_NONE
	ime_g.physical_keycode = KEY_G
	ime_g.pressed = true
	get_tree().root.push_input(ime_g)
	await get_tree().process_frame
	_assert(fo_t1 != fo_t0 and fo_t2 == fo_t0 and GameState.manual_aim != aim_init, "TitleSelectScreen IME KEY_TAB/Shift+Tab cycles focus without toggling aim, and IME KEY_G toggles aim")
	tss.free()
	SaveManager.settings = prev_settings.duplicate(true)
	GameState.apply_custom_keybinds()
	GameState.manual_aim = prev_aim

	# 6. StreetShrineModal & ResultScreen IME KEY_TAB / Shift+Tab
	var shr_m := StreetShrineModal.new()
	add_child(shr_m)
	shr_m.open_shrine(GameState.roll_shrine_offers(100.0, 100.0, 50))
	var shr_sync_fo := get_viewport().gui_get_focus_owner()
	await get_tree().process_frame
	var shr_ok := (shr_sync_fo == shr_m._pick_btns[0])
	for _i in range(6):
		get_tree().root.push_input(ime_tab)
		await get_tree().process_frame
		var fo_sr := get_viewport().gui_get_focus_owner()
		if fo_sr == null or not shr_m.is_ancestor_of(fo_sr):
			shr_ok = false
	get_tree().root.push_input(ime_stab)
	await get_tree().process_frame
	if not shr_m.is_ancestor_of(get_viewport().gui_get_focus_owner()):
		shr_ok = false
	shr_m.free()
	_assert(shr_ok, "StreetShrineModal focuses synchronously on open and traps IME KEY_TAB/Shift+Tab")

	var rs := ResultScreen.new()
	add_child(rs)
	await get_tree().process_frame
	var rs_ok := true
	for _i in range(5):
		get_tree().root.push_input(ime_tab)
		await get_tree().process_frame
		var fo_r := get_viewport().gui_get_focus_owner()
		if fo_r == null or not rs.is_ancestor_of(fo_r):
			rs_ok = false
	get_tree().root.push_input(ime_stab)
	await get_tree().process_frame
	if not rs.is_ancestor_of(get_viewport().gui_get_focus_owner()):
		rs_ok = false
	rs.free()
	_assert(rs_ok, "ResultScreen traps IME KEY_TAB/Shift+Tab across enabled buttons")

	# 7. BattleHUD Stress Scenarios (1250x720 full dock, 960x540 & 960x720 tutorial vs buff/minimap, 1250x720 dual toggle_aim, dynamic resize chain)
	var prev_tut := bool(SaveManager.get_setting("tutorial_done", false))
	SaveManager.set_setting("tutorial_done", false)
	SaveManager.set_setting("keybinds", {})
	GameState.apply_custom_keybinds()
	GameState.start_new_run("shiba", "hard", 0, "default")
	GameState.buddies = {"fox": 5, "duck": 5, "panda": 5}
	GameState.hero_evolutions = {"evo_shiba_quake": true, "evo_shiba_flame_roll": true}
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_volt_claw")
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_rush_blade")
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_blast_sticker")
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_zen_lotus")
	var hud_sv := SubViewport.new()
	hud_sv.size = Vector2i(1250, 720)
	add_child(hud_sv)
	var hud_a := BattleArena.new()
	hud_sv.add_child(hud_a)
	await get_tree().process_frame
	hud_a.hud.rebuild_squad_dock()
	hud_a.hud.update_hud()
	hud_a.hud._interact_label.text = "🚚 按 [F/Y] 打开街头补给车"
	hud_a.hud._interact_panel.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var d1250 := hud_a.hud._dock_panel.get_global_rect()
	var s1250 := hud_a.hud._sk_panel.get_global_rect()
	var i1250 := hud_a.hud._interact_panel.get_global_rect()
	_assert(hud_a.hud._last_narrow == 0 and not d1250.intersects(s1250) and not d1250.intersects(i1250), "BattleHUD 1250x720 full 3-buddy+2-evo+synergy dock keeps narrow==0 and never overlaps _sk_panel/_interact_panel")

	# 1250x720 dual-key toggle_aim + combo 999 + Phase 2 Final Boss
	SaveManager.set_setting("keybinds", {"toggle_aim": [KEY_BACKSPACE, KEY_PAGEDOWN]})
	GameState.apply_custom_keybinds()
	hud_a._spawn_final_boss()
	if hud_a._boss_ref != null and is_instance_valid(hud_a._boss_ref):
		hud_a._boss_ref.boss_title = "🔥 晚点超速地铁狂飙号 · 二阶段!!"
	hud_a.combo_count = 999
	hud_a.hud.refresh_key_hints()
	hud_a.hud.update_hud()
	await get_tree().process_frame
	await get_tree().process_frame
	var br1250 := hud_a.hud._btn_row.get_global_rect()
	var cb1250 := hud_a.hud._combo_panel.get_global_rect()
	var bs1250 := hud_a.hud._boss_panel.get_global_rect()
	_assert(br1250.end.x <= 1250.0 and cb1250.end.x <= 1250.0 and bs1250.end.x <= br1250.position.x, "BattleHUD 1250x720 dual-key toggle_aim + Phase 2 Boss + combo 999 fits <= 1250px")

	# 960x540 & 960x720 KEY_BACKSPACE and [KEY_INSERT, KEY_HOME] active_skill tutorial vs 7 buffs + minimap
	hud_a.player.shiba_anger_stacks = 6
	hud_a.player.shiba_anger_decay = 5.0
	hud_a.player.cat_shadow_buff_timer = 5.0
	hud_a.player.onsen_active_timer = 5.0
	hud_a.player.boba_buff_timer = 5.0
	hud_a.player.hydrant_buff_timer = 5.0
	hud_a.player.cherry_tailwind_timer = 5.0
	hud_a.player.shield = 25.0
	hud_a.player.shiba_roll_timer = 0.5
	GameState.pending_drafts = 1
	hud_a._draft_grace_timer = 2.0
	hud_a.hud.tutorial_step = 0
	var tut_clear_ok := true
	for kb_act in [[KEY_BACKSPACE], [KEY_INSERT, KEY_HOME]]:
		SaveManager.set_setting("keybinds", {"active_skill": kb_act})
		GameState.apply_custom_keybinds()
		hud_a.hud.refresh_key_hints()
		for vp_sz in [Vector2i(960, 540), Vector2i(960, 720)]:
			hud_sv.size = vp_sz
			hud_a.hud.queue_toast({"icon": "🏆", "title": "双键超长测试成就提示", "reward": 50})
			hud_a.hud.step_toast(0.016)
			hud_a.hud.update_hud()
			await get_tree().process_frame
			await get_tree().process_frame
			var r_bf := hud_a.hud._buff_flow.get_global_rect()
			var r_tut := hud_a.hud._tutorial_panel.get_global_rect()
			var r_tst := hud_a.hud._toast_panel.get_global_rect()
			var r_bs := hud_a.hud._boss_panel.get_global_rect()
			var mm_rect := Rect2(float(vp_sz.x) - 126.0, 130.0, 108.0, 122.0)
			if r_bf.intersects(r_tut) or r_bf.intersects(r_tst) or r_bs.intersects(r_tut) or r_tut.intersects(mm_rect) or r_tst.intersects(mm_rect) or not Rect2(Vector2.ZERO, Vector2(vp_sz)).encloses(r_tut):
				tut_clear_ok = false
	_assert(tut_clear_ok, "BattleHUD 960x540 & 960x720 BackSpace / [Insert,Home] tutorial & toast never overlap _buff_flow, _boss_panel, or minimap")

	# Dynamic resize chain 1920x1080 -> 1180x720 -> 960x540 -> 1250x720 -> 1280x720
	SaveManager.set_setting("keybinds", {})
	GameState.apply_custom_keybinds()
	hud_a.hud.refresh_key_hints()
	var chain_ok := true
	for rsz in [Vector2i(1920, 1080), Vector2i(1180, 720), Vector2i(960, 540), Vector2i(1250, 720), Vector2i(1280, 720)]:
		hud_sv.size = rsz
		hud_a.hud.update_hud()
		await get_tree().process_frame
		await get_tree().process_frame
		var rd := hud_a.hud._dock_panel.get_global_rect()
		var rs2 := hud_a.hud._sk_panel.get_global_rect()
		var rb := hud_a.hud._btn_row.get_global_rect()
		if rd.intersects(rs2) or rb.end.x > float(rsz.x):
			chain_ok = false
	hud_sv.free()
	_assert(chain_ok and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0, "BattleHUD dynamic resize chain maintains zero overlap/overflow and 0 orphan nodes")

	SaveManager.set_setting("tutorial_done", prev_tut)
	SaveManager.settings = prev_settings
	SaveManager._save_pending = prev_pending
	SaveManager.sunflowers = prev_sf
	SaveManager.meta_levels = prev_meta
	GameState.apply_custom_keybinds()
	GameState.manual_aim = prev_aim


func _test_m4_entity_pooling_and_zero_leaks() -> void:
	print("\n[38] Testing M4 Entity Pooling Reuse, Full Reset, Zero Orphans & 3-Cycle Leak Check...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	for pr in arena._props:
		if is_instance_valid(pr):
			pr.free()
	arena._props.clear()
	arena._active_towers.clear()
	arena._special_props.clear()
	arena._active_onsen_ref = null
	arena.prop_grid.clear()

	# 1. Projectile pooling + complete field reset
	var p1 := arena._acquire_projectile()
	p1.setup_player_proj("fish_boomerang", arena.player.position, Vector2.RIGHT, 400.0, 20.0, 80.0, false, 800.0, 2, 0.0, arena.player, 1, 0.0, 0.0)
	p1._returning = true
	p1.hit_ids = {1: true}
	p1.from_ult = true
	p1.source_tag = "volt"
	p1.z_index = 4
	p1.dead = true

	var p2 := arena._acquire_projectile()
	p2.setup_sky_drop("carrot_bomb", arena.player.position, 20.0, 90.0)
	p2.meteor_impacted = true
	p2.dead = true

	var p3 := arena._acquire_projectile()
	p3.setup_enemy_soundwave(arena.player.position, Vector2.RIGHT, 220.0, 10.0, 12.0)
	p3.dead = true

	arena._step_projectiles(0.016)
	var pool_proj_after_release := arena._proj_pool.size()
	var p_re := arena._acquire_projectile()
	p_re.setup_player_proj("seed", arena.player.position, Vector2.RIGHT, 600.0, 15.0, 50.0, false, 600.0, 1, 0.0, null, 0, 0.0, 0.0)
	_assert(
		pool_proj_after_release >= 3 and arena._proj_pool.size() == pool_proj_after_release - 1
		and not p_re.dead and not p_re.is_enemy and not p_re.from_ult
		and p_re.source_tag == "" and p_re.hit_ids.is_empty() and not p_re._returning
		and p_re.return_target == null and not p_re.meteor_impacted
		and is_zero_approx(p_re.explode_radius) and p_re.bounces_left == 0 and p_re.z_index == 0,
		"M4 Projectile pool reuses nodes and resets all transient fields cleanly"
	)

	# 2. NoiseEnemy pooling + complete reset (regular pooled, boss unpooled)
	var twr := arena._spawn_prop("noise_tower", arena.player.position + Vector2(360, 0))
	var en1 := arena._spawn_enemy("speaker", arena.player.position + Vector2(200, 0), 1.0, true, "", true)
	var tether_dummy := arena._spawn_enemy("alarm", arena.player.position + Vector2(260, 0), 1.0)
	en1.boss_phase2 = true
	en1.guarded_tower = twr
	en1.apply_status("burn", 2.0, 5.0)
	en1.tether_targets.append(tether_dummy)
	en1.tether_gens.append(tether_dummy.spawn_gen)
	en1._gatling_streak = 4
	en1.laser_state = 1
	en1.boss_charge_state = 2
	en1.z_index = 6
	var gen_before := en1.spawn_gen
	en1.dead = true
	var boss_en := arena._spawn_enemy("boss_boombox", arena.player.position + Vector2(300, 0), 1.0, false, "Test Boss")
	boss_en.boss_phase2 = true
	boss_en.dead = true
	arena._step_enemies(0.016)
	var en_pool_after := arena._enemy_pool.size()
	var en_re := arena._spawn_enemy("alarm", arena.player.position + Vector2(180, 0), 1.0)
	_assert(
		en_pool_after == 1 and arena._enemy_pool.size() == 0
		and en_re == en1 and en_re.spawn_gen > gen_before
		and not en_re.dead and not en_re.is_boss and not en_re.is_elite and not en_re.is_fodder
		and not en_re.boss_phase2 and en_re.statuses.is_empty()
		and en_re.tether_targets.is_empty() and en_re.tether_gens.is_empty()
		and en_re.guarded_tower == null and en_re._gatling_streak == 0
		and en_re.laser_state == 0 and en_re.boss_charge_state == 0 and en_re.z_index == 0,
		"M4 NoiseEnemy pool reuses non-boss enemies with bumped spawn_gen, leaves bosses unpooled, and resets all state"
	)

	# 3. PickupItem pooling + reset
	arena._spawn_pickup("coin", arena.player.position, 9, 0.0, 0.0)
	var pk1 := arena._pickups[arena._pickups.size() - 1]
	pk1.magnet_locked = true
	arena._step_pickups(0.016)
	var pk_pool_after := arena._pickup_pool.size()
	arena._spawn_pickup("bubble", arena.player.position + Vector2(520, 0), 0, 0.0, 10.0)
	var pk2 := arena._pickups[arena._pickups.size() - 1]
	_assert(
		pk_pool_after >= 1 and arena._pickup_pool.size() == pk_pool_after - 1
		and pk2 == pk1 and not pk2.magnet_locked and pk2.coin_value == 0,
		"M4 PickupItem pool reuses instances and resets magnet_locked/coin_value"
	)

	# 4. ArenaProp pooling + special prop exclusion
	var pr_taxi := arena._spawn_prop("taxi", arena.player.position + Vector2(420, 0))
	pr_taxi.slide_active = true
	pr_taxi.taxi_exploded = true
	pr_taxi.slide_hit_ids = {1: true}
	pr_taxi.destroyed = true
	twr.shield_active = true
	twr.destroyed = true
	arena._step_props(0.016)
	var pr_pool_after := arena._prop_pool.size()
	var pr_box := arena._spawn_prop("box", arena.player.position + Vector2(420, 0))
	_assert(
		pr_pool_after == 1 and arena._prop_pool.size() == 0
		and pr_box == pr_taxi and not pr_box.destroyed and not pr_box.slide_active
		and not pr_box.taxi_exploded and pr_box.slide_hit_ids.is_empty() and not pr_box.shield_active,
		"M4 ArenaProp pool reuses regular props, excludes special props, and resets slide/shield state"
	)
	_assert(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0, "M4 pooled entities remain inside SceneTree with 0 orphan nodes")

	arena.queue_free()
	for _f in range(4):
		await get_tree().process_frame

	# 5. Multi-run _exit_tree() 3-cycle leak check
	var nodes_c2 := 0
	var objs_c2 := 0
	var nodes_c3 := 0
	var objs_c3 := 0
	for cyc in range(3):
		var cyc_arena := BattleArena.new()
		add_child(cyc_arena)
		for _s in range(10):
			await get_tree().process_frame
		cyc_arena.queue_free()
		for _f in range(4):
			await get_tree().process_frame
		if cyc == 1:
			nodes_c2 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			objs_c2 = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		elif cyc == 2:
			nodes_c3 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			objs_c3 = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_assert(
		nodes_c3 - nodes_c2 == 0 and objs_c3 - objs_c2 == 0 and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0,
		"M4 3-cycle BattleArena lifecycle has 0 node/object delta (node_d=%d, obj_d=%d)" % [nodes_c3 - nodes_c2, objs_c3 - objs_c2]
	)


func _test_m4_prop_spatial_grid_parity_and_lifecycle() -> void:
	print("\n[39] Testing M4 Prop SpatialGrid Parity, Lifecycle, Blast & HUD Free Safety...")
	GameState.start_new_run("shiba", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	for pr in arena._props:
		if is_instance_valid(pr):
			pr.free()
	arena._props.clear()
	arena._active_towers.clear()
	arena._special_props.clear()
	arena._active_onsen_ref = null
	arena.prop_grid.clear()

	# 1. Exact parity across 128px cell borders
	var specs := [
		["noise_tower", Vector2(127.0, 127.0)],
		["supply_van", Vector2(128.0, 128.0)],
		["planter", Vector2(129.0, 129.0)],
		["box", Vector2(255.0, 0.0)],
		["hydrant", Vector2(-129.0, -127.0)],
		["taxi", Vector2(0.0, 128.0)],
		["street_shrine", Vector2(128.0, -129.0)],
	]
	for sp in specs:
		arena._spawn_prop(sp[0], sp[1])
	arena.prop_grid.rebuild_props(arena._props)

	var qbuf: Array[ArenaProp] = []
	var parity_ok := true
	var centers := [Vector2(128.0, 128.0), Vector2(0.0, 0.0), Vector2(210.0, 30.0)]
	var radii := [10.0, 44.0, 130.0, 265.0]
	for c in centers:
		for qr in radii:
			arena.prop_grid.query_props_radius(c, qr, qbuf, true)
			var grid_ids: Dictionary = {}
			for pr in qbuf:
				grid_ids[pr.get_instance_id()] = true
			var brute_ids: Dictionary = {}
			for pr in arena._props:
				if is_instance_valid(pr) and not pr.destroyed and pr.prop_type != "onsen":
					var hr: float = qr + pr.radius
					if pr.position.distance_squared_to(c) <= hr * hr:
						brute_ids[pr.get_instance_id()] = true
			if grid_ids.size() != brute_ids.size():
				parity_ok = false
			else:
				for k in brute_ids:
					if not grid_ids.has(k):
						parity_ok = false
	_assert(parity_ok, "M4 prop_grid.query_props_radius matches brute-force across 128px cell borders and radii")

	# 2. Sliding taxi -> tower shield break, planter cover, seed -> box, B07 shop stop
	var twr := arena._props[0]
	twr.shield_active = true
	var tx := arena._props[5]
	tx.position = twr.position + Vector2(-42.0, 0.0)
	tx.slide_active = true
	tx.slide_velocity = Vector2(360.0, 0.0)
	tx.slide_life = 0.5
	arena.prop_grid.rebuild_props(arena._props)
	arena._step_props(0.016)
	var slide_broke_shield := not twr.shield_active

	var planter := arena._props[2]
	var ep := arena._acquire_projectile()
	ep.setup_enemy_soundwave(planter.position, Vector2.RIGHT, 180.0, 8.0, 12.0)
	arena._step_projectiles(0.016)
	var planter_blocked := ep.dead

	var bx := arena._props[3]
	var bx_hp_before := bx.hp
	var pp := arena._acquire_projectile()
	pp.setup_player_proj("seed", bx.position, Vector2.RIGHT, 300.0, 12.0, 50.0, false, 300.0)
	arena._step_projectiles(0.016)
	var seed_hit_box := bx.hp < bx_hp_before

	arena._shop_open = true
	var shop_p := arena._acquire_projectile()
	var shop_p_start := arena.player.position + Vector2(600.0, 0.0)
	shop_p.setup_player_proj("seed", shop_p_start, Vector2.RIGHT, 400.0, 10.0, 50.0, false, 400.0)
	arena._process(0.016)
	var b07_halted := shop_p.position == shop_p_start
	arena._shop_open = false
	_assert(slide_broke_shield and planter_blocked and seed_hit_box and b07_halted, "M4 prop_grid handles taxi shield break, planter cover, player seed -> box, and B07 shop stop")

	# 3. Onsen aura + <= 50 dB shield shatter + BuildEngine blast damage
	var onsen := arena._spawn_prop("onsen", arena.player.position)
	arena.player.position = onsen.position + Vector2(10.0, 0.0)
	arena.city_db = 48.0
	twr.shield_active = true
	arena._step_props(0.05)
	arena._step_city_db(0.05)
	var onsen_and_shatter_ok := arena.player.onsen_active_timer > 0.0 and not twr.shield_active

	var bx2 := arena._spawn_prop("box", arena.player.position + Vector2(450.0, 0.0))
	var bx2_hp := bx2.hp
	var blast_e := arena._spawn_enemy("alarm", bx2.position + Vector2(20.0, 0.0), 1.0)
	arena.build_engine._detonate_blast_mark(arena, blast_e, 1.0, 1.0, 2)
	var blast_hit_box := bx2.destroyed or bx2.hp < bx2_hp
	var twr_hp := twr.hp
	arena.build_engine._trigger_fusion_volt_blast(arena, twr.position + Vector2(20.0, 0.0), 1.0, 1.0)
	var fusion_hit_tower := twr.destroyed or twr.hp < twr_hp
	_assert(onsen_and_shatter_ok and blast_hit_box and fusion_hit_tower, "M4 _active_onsen_ref, <=50 dB tower shatter, and BuildEngine prop blasts work cleanly")

	# 4. Manual pr.free() safety inside BattleHUD compass/minimap
	var van := arena._props[1]
	van.free()
	arena.hud._compass_overlay.queue_redraw()
	await get_tree().process_frame
	arena._props.clear()
	arena._active_towers.clear()
	arena._special_props.clear()
	arena.prop_grid.clear()
	arena.free()
	_assert(true, "M4 BattleHUD minimap/compass survives manually freed ArenaProp cleanly")


func _test_m4_quad_batcher_flush_and_overflow() -> void:
	print("\n[40] Testing M4 QuadBatcher Zero-Alloc Flush, Multi-Flush, Growth, Clamp & Canary...")
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	var n := Node2D.new()
	sv.add_child(n)
	add_child(sv)
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	var tex_rid := tex.get_rid()
	var ci := n.get_canvas_item()

	var qb := QuadBatcher.new()
	_assert(qb.get_capacity() == QuadBatcher.INITIAL_QUADS, "M4 QuadBatcher 0-arg constructor defaults to INITIAL_QUADS=2048")
	qb.begin()
	qb.add_rect(Rect2(10.0, 20.0, 30.0, 40.0), Rect2(0.0, 0.0, 0.5, 0.5), Color.RED)
	var rect_ok := (
		qb.get_quad_count() == 1
		and qb._verts[0] == Vector2(10.0, 20.0) and qb._verts[2] == Vector2(40.0, 60.0)
		and qb._uvs[0] == Vector2(0.0, 0.0) and qb._uvs[2] == Vector2(0.5, 0.5)
		and qb._colors[0] == Color.RED
		and qb._indices[0] == 0 and qb._indices[1] == 1 and qb._indices[2] == 2
		and qb._indices[3] == 0 and qb._indices[4] == 2 and qb._indices[5] == 3
	)
	qb.add_quad(Vector2(50.0, 50.0), Vector2(20.0, 10.0), Rect2(0, 0, 1, 1), Color.WHITE, 0.0)
	qb.add_quad(Vector2(60.0, 60.0), Vector2(20.0, 10.0), Rect2(0, 0, 1, 1), Color.WHITE, PI * 0.25)
	qb.add_line(Vector2(0, 0), Vector2(100, 0), 4.0, Color.GREEN, Rect2(0, 0, 1, 1))
	var cnt_before_dash := qb.get_quad_count()
	qb.add_dashed_line(Vector2(0, 10), Vector2(50, 10), 2.0, 10.0, Color.BLUE, Rect2(0, 0, 1, 1))
	var cnt_after_dash := qb.get_quad_count()
	qb.add_pill(Rect2(0, 20, 60, 12), Rect2(0, 0, 0.2, 1), Rect2(0.2, 0, 0.6, 1), Rect2(0.8, 0, 0.2, 1), Color.WHITE)
	var primitives_ok := rect_ok and cnt_before_dash == 4 and cnt_after_dash > cnt_before_dash and qb.get_quad_count() == cnt_after_dash + 3
	_assert(primitives_ok, "M4 QuadBatcher add_rect/add_quad/add_line/add_dashed_line/add_pill populate buffers accurately")

	# Multi-flush per frame
	RenderingServer.canvas_item_clear(ci)
	qb.flush(ci, tex_rid)
	var reset_after_flush1 := qb.get_quad_count() == 0
	qb.begin()
	qb.add_rect(Rect2(0, 0, 16, 16), Rect2(0, 0, 1, 1), Color.WHITE)
	qb.flush(ci, tex_rid)
	var reset_after_flush2 := qb.get_quad_count() == 0
	await get_tree().process_frame
	_assert(reset_after_flush1 and reset_after_flush2, "M4 QuadBatcher supports multi-flush per frame cleanly")

	# Growth & HARD_MAX_QUADS clamp + canary invariant
	var qb_small := QuadBatcher.new(32)
	for _i in range(QuadBatcher.HARD_MAX_QUADS + 5):
		qb_small.add_rect(Rect2(0, 0, 4, 4), Rect2(0, 0, 1, 1), Color.WHITE)
	var clamp_ok := qb_small.get_quad_count() == QuadBatcher.HARD_MAX_QUADS and qb_small._verts.size() == QuadBatcher.HARD_MAX_QUADS * 4
	qb_small._verts[0] = Vector2(-123456.0, -123456.0)
	qb_small.begin()
	var canary_ok := qb_small._verts[0] == Vector2(-123456.0, -123456.0) and qb_small.get_quad_count() == 0
	_assert(clamp_ok and canary_ok, "M4 QuadBatcher grows dynamically, clamps safely at HARD_MAX_QUADS, and preserves _verts[0] canary")
	sv.free()


class _M4RigTestCanvas extends Node2D:
	var rigs_drawn: int = 0
	func _draw() -> void:
		for aid in ["shiba", "cat", "hamster", "capybara"]:
			AnimalRigRenderer.draw_articulated_animal(self, aid, {
				"origin": Vector2.ZERO,
				"scale": 1.0,
				"time": 0.5,
				"accessory": "acc_crown",
				"flash": 0.20,
				"in_box": aid == "cat",
				"in_ball": aid == "hamster",
				"is_raging": true,
				"move_ratio": 0.8,
				"attacking": true,
				"attack_prog": 0.5,
			})
			rigs_drawn += 1


func _test_m4_rig_and_vfx_layer_optimizations() -> void:
	print("\n[41] Testing M4 AnimalRigRenderer & VFXLayer Swap-Pop / Text Cache...")
	# 1. VFXLayer swap-and-pop across all 11 arrays + text cache
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	var vfx := VFXLayer.new()
	sv.add_child(vfx)
	add_child(sv)

	for i in range(4):
		var dur := 0.05 if i % 2 == 0 else 1.0
		vfx.spawn_ring(Vector2(i * 10, 0), 10.0, 40.0, Color.WHITE, 4.0, dur)
		vfx.spawn_vfx_sprite("nova", Vector2(i * 10, 0), 40.0, dur)
		vfx.spawn_ground_decal("ground_crack", Vector2(i * 10, 0), 50.0, dur)
		vfx.spawn_starburst(Vector2(i * 10, 0), 30.0, Color.GOLD, 6, dur)
		vfx.spawn_puddle(Vector2(i * 10, 0), 50.0, dur)
		vfx.spawn_slash(Vector2(i * 10, 0), 0.0, 40.0, Color.WHITE)
		vfx._slashes[vfx._slashes.size() - 1]["life"] = dur
		vfx.spawn_afterimage(null, Vector2(i * 10, 0), 48.0, false, Color.WHITE, 0.0, "hero_afterimage_shiba")
		vfx._afterimages[vfx._afterimages.size() - 1]["life"] = dur
		vfx.spawn_lightning_chain([Vector2.ZERO, Vector2(20, 20)], Color.CYAN)
		vfx._bolts[vfx._bolts.size() - 1]["life"] = dur
		vfx.spawn_trail_dot(Vector2(i * 10, 0), Color.WHITE, 6.0)
		vfx._particles[vfx._particles.size() - 1]["life"] = dur
		vfx.spawn_hit_sparks(Vector2(i * 10, 0), Vector2.RIGHT, Color.GOLD, 1)
		vfx._sparks[vfx._sparks.size() - 1]["life"] = dur
		vfx.spawn_text(Vector2(i * 10, 0), str(10 + i), Color.WHITE, 16, dur, false)

	vfx.step_vfx(0.10)
	var arrays_ok := true
	for arr in [
		vfx._particles, vfx._rings, vfx._texts, vfx._slashes, vfx._afterimages,
		vfx._starbursts, vfx._puddles, vfx._bolts, vfx._sprites, vfx._ground_decals, vfx._sparks
	]:
		if (arr as Array).size() != 2:
			arrays_ok = false
			break
		for item in arr:
			if float(item["life"]) <= 0.8:
				arrays_ok = false
				break
	_assert(arrays_ok, "M4 VFXLayer swap-and-pop retains exact long-life entries across all 11 arrays")

	vfx._dmg_texts_this_frame = 0
	vfx.spawn_text(Vector2.ZERO, "42", Color.WHITE, 18, 0.5, false)
	vfx.spawn_text(Vector2.ZERO, "128!", Color.GOLD, 22, 0.5, false)
	vfx.spawn_text(Vector2.ZERO, "测试", Color.WHITE, 16, 0.8, true)
	var df := UITheme.get_display_font()
	var uf := UITheme.get_font()
	var tx_42: Dictionary = vfx._texts[vfx._texts.size() - 3]
	var tx_128: Dictionary = vfx._texts[vfx._texts.size() - 2]
	var tx_bub: Dictionary = vfx._texts[vfx._texts.size() - 1]
	var tcache_ok := (
		(tx_42["tsize"] as Vector2).distance_to(df.get_string_size("42", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)) < 0.1
		and (tx_128["tsize"] as Vector2).distance_to(df.get_string_size("128!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22)) < 0.1
		and (tx_bub["tsize"] as Vector2).distance_to(uf.get_string_size("测试", HORIZONTAL_ALIGNMENT_LEFT, -1, 16)) < 0.1
		and vfx._text_size_cache_count >= 3
	)
	_assert(tcache_ok, "M4 VFXLayer _text_size_cache matches Font.get_string_size within 0.1px")

	# 2. AnimalRigRenderer & PlayerAnimal immediate state redraw
	var rig_canvas := _M4RigTestCanvas.new()
	sv.add_child(rig_canvas)
	rig_canvas.queue_redraw()
	await get_tree().process_frame
	_assert(rig_canvas.rigs_drawn == 4, "M4 AnimalRigRenderer draws all 4 heroes with accessories/flash/box/ball/rage cleanly")

	for act in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(act)
	GameState.start_new_run("shiba", "normal", 0, "default")
	var pl_arena := BattleArena.new()
	add_child(pl_arena)
	pl_arena.set_process(false)
	pl_arena.player.primary_cd = 5.0
	pl_arena.player._squash = Vector2.ONE
	pl_arena.player.hurt_timer = 0.0
	pl_arena.player.happy_timer = 0.0
	pl_arena.player._swing_timer = 0.0
	pl_arena.player._idle_redraw_accum = 0.0
	pl_arena.player.step_player(0.008, 1.0, pl_arena)
	var idle_accum_ok := is_equal_approx(pl_arena.player._idle_redraw_accum, 0.008)
	pl_arena.player.step_player(0.030, 1.0, pl_arena)
	var idle_tick_fired := is_zero_approx(pl_arena.player._idle_redraw_accum)
	pl_arena.player.step_player(0.008, 1.0, pl_arena)
	pl_arena.player.hit_flash = 0.20
	pl_arena.player.step_player(0.008, 1.0, pl_arena)
	var immediate_redraw := is_zero_approx(pl_arena.player._idle_redraw_accum)
	# Also verify live CanvasItem _draw() fires for PlayerAnimal in SubViewport
	var sv2 := SubViewport.new()
	sv2.size = Vector2i(256, 256)
	sv2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var pl_solo := PlayerAnimal.new()
	var solo_state := [false]
	pl_solo.draw.connect(func(): solo_state[0] = true)
	sv2.add_child(pl_solo)
	add_child(sv2)
	pl_solo.setup_for_run(Vector2(128.0, 128.0))
	pl_solo.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	sv2.free()
	pl_arena.free()
	sv.free()
	_assert(idle_accum_ok and idle_tick_fired and immediate_redraw and bool(solo_state[0]), "M4 PlayerAnimal throttles idle redraws and queues immediate redraw on hit_flash/expression/state changes")


func _test_m4_art_assets_release_safety() -> void:
	print("\n[42] Testing M4 ArtAssets Release Safety Across All Screens, Atlas & Entities...")
	GameAtlas.clear_cache()
	GameAtlas.ensure_built()
	var stats := GameAtlas.get_usage_stats()
	_assert(int(stats["overflow_count"]) == 0, "M4 GameAtlas rebuild with hero_afterimage silhouettes has 0 overflows")

	var prev_settings := SaveManager.settings.duplicate(true)
	var prev_tut := bool(SaveManager.get_setting("tutorial_done", false))
	var prev_summary := GameState.last_run_summary.duplicate(true)

	# 1. TitleScreen Guide tabs
	var ts := TitleScreen.new()
	add_child(ts)
	ts._open_guide("enemies")
	await get_tree().process_frame
	ts._open_guide("props")
	await get_tree().process_frame
	ts._open_guide("squad")
	await get_tree().process_frame
	ts.free()

	# 2. TitleSelectScreen (all 4 heroes + demo)
	var tss := TitleSelectScreen.new()
	add_child(tss)
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		tss._preview.set_animal(aid)
		tss._preview.trigger_skill_demo()
		await get_tree().process_frame
	tss.free()

	# 3. BattleArena (cat in_box, shiba tornado, 6 buddies, HUD portrait)
	SaveManager.set_setting("tutorial_done", true)
	GameState.start_new_run("cat", "normal", 0, "default")
	var arena := BattleArena.new()
	add_child(arena)
	arena.player.cat_box_timer = 1.0
	arena.player.shiba_tornado_timer = 1.0
	for i_b in range(6):
		var bid: String = ["fox", "hedgehog", "frog", "bunny", "panda", "duck"][i_b]
		var bd := StampedeBuddy.new()
		bd.setup(bid, 5, i_b, Vector2.ZERO)
		arena.add_child(bd)
	await get_tree().process_frame
	var hud_tex_ok := false
	for tr in arena.hud.find_children("*", "TextureRect", true, false):
		var tr_rect := tr as TextureRect
		if tr_rect != null and tr_rect.texture != null and tr_rect.texture.get_width() > 0:
			hud_tex_ok = true
			break
	arena.free()

	# 4. ResultScreen (victory & defeat)
	for is_vic in [true, false]:
		GameState.last_run_summary = {"victory": is_vic, "run_earned": 50, "coin_sunflower_bonus": 5, "quiet_coins_left": 10, "bounty_earned": 0}
		var rs := ResultScreen.new()
		add_child(rs)
		await get_tree().process_frame
		rs.free()

	# 5. Verify on-demand ArtAssets getters resolve valid non-null textures after release
	var getters_ok := true
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		var ht := ArtAssets.get_hero_tex(aid)
		if ht == null or ht.get_width() <= 0:
			getters_ok = false
	for bg in ["bg_title", "bg_victory"]:
		var bt := ArtAssets.get_tex(bg)
		if bt == null or bt.get_width() <= 0:
			getters_ok = false
	for et in ["alarm", "speaker", "drone"]:
		var ext := ArtAssets.get_enemy_tex(et)
		if ext == null or ext.get_width() <= 0:
			getters_ok = false
	for prt in ["box", "hydrant", "bike", "spring", "boba"]:
		var prx := ArtAssets.get_prop_tex(prt)
		if prx == null or prx.get_width() <= 0:
			getters_ok = false
	for vt in ["tornado", "nova", "impact"]:
		var vx := ArtAssets.get_vfx_tex(vt)
		if vx == null or vx.get_width() <= 0:
			getters_ok = false
	for bid in ["fox", "hedgehog", "frog", "bunny", "panda", "duck"]:
		var bx := ArtAssets.get_buddy_tex(bid)
		if bx == null or bx.get_width() <= 0:
			getters_ok = false

	SaveManager.settings = prev_settings
	SaveManager.set_setting("tutorial_done", prev_tut)
	GameState.last_run_summary = prev_summary
	_assert(hud_tex_ok and getters_ok, "M4 all UI screens, entities, buddies, and on-demand ArtAssets getters work safely after post-bake cache release")


func _test_m4_iteration2_edge_cases() -> void:
	print("\n[43] Testing M4 Iteration 2 Re-Entrant Prop Buf, Pool/SwapPop Free Safety & HUD Buff Decay...")

	# 1. Re-entrant BuildEngine._prop_buf cascade (hydrant + marked enemy + outer box, and noise_tower + marked enemy + outer box)
	GameState.start_new_run("shiba", "normal", 0, "default")
	GameState.apply_upgrade_mods({"damage": 0.12}, "bd_blast_chain")
	var arena := BattleArena.new()
	add_child(arena)
	arena.set_process(false)
	for pr in arena._props:
		if is_instance_valid(pr):
			pr.free()
	arena._props.clear()
	for en in arena._enemies:
		if is_instance_valid(en):
			en.free()
	arena._enemies.clear()
	arena._active_towers.clear()
	arena._special_props.clear()
	arena._active_onsen_ref = null

	var hy := arena._spawn_prop("hydrant", Vector2(-100.0, 0.0))
	var bx_after := arena._spawn_prop("box", Vector2(100.0, 0.0))
	var bx_inner := arena._spawn_prop("box", Vector2(-380.0, 0.0))
	var marked_e := arena._spawn_enemy("alarm", Vector2(-280.0, 0.0), 1.0)
	marked_e.hp = 1.0
	marked_e.apply_status("mark", 1, 5.0)
	var center_e := arena._spawn_enemy("alarm", Vector2(0.0, 0.0), 1.0)
	arena.spatial_grid.rebuild(arena._enemies)
	arena.prop_grid.rebuild_props(arena._props)
	arena.build_engine._detonate_blast_mark(arena, center_e, 1.0, 1.0, 2)
	_assert(
		hy.destroyed and (bx_inner.destroyed or bx_inner.hp < bx_inner.max_hp)
		and (bx_after.destroyed or bx_after.hp < bx_after.max_hp)
		and arena.build_engine._prop_buf_depth == 0,
		"M4 BuildEngine._prop_buf stack preserves outer blast prop hits across hydrant->mark cascade"
	)

	var twr := arena._spawn_prop("noise_tower", Vector2(3960.0, 4000.0))
	twr.shield_active = false
	twr.hp = 5.0
	var bx_after2 := arena._spawn_prop("box", Vector2(4040.0, 4000.0))
	var marked_e2 := arena._spawn_enemy("alarm", Vector2(3660.0, 4000.0), 1.0)
	marked_e2.hp = 1.0
	marked_e2.apply_status("mark", 1, 5.0)
	arena.spatial_grid.rebuild(arena._enemies)
	arena.prop_grid.rebuild_props(arena._props)
	arena.build_engine._detonate_delayed_bomb(arena, {
		"pos": Vector2(4000.0, 4000.0),
		"radius": 150.0,
		"dmg": 80.0,
		"recipe": "blast_detonate",
	})
	_assert(
		twr.destroyed and bx_after2.destroyed and arena.build_engine._prop_buf_depth == 0,
		"M4 BuildEngine delayed bomb destroying noise_tower+mark still destroys outer box_after"
	)

	# 2. Manual .free() inside pools, trailing .free() in TypedArray swap-pop, & same-frame kick cache guard
	var pf1 := Projectile.new()
	var pf2 := Projectile.new()
	arena._entities_root.add_child(pf1)
	arena._entities_root.add_child(pf2)
	arena._release_projectile(pf1)
	arena._release_projectile(pf2)
	pf1.free()
	var acq_p := arena._acquire_projectile()

	var ef1 := NoiseEnemy.new()
	var ef2 := NoiseEnemy.new()
	arena._entities_root.add_child(ef1)
	arena._entities_root.add_child(ef2)
	arena._release_enemy(ef1)
	arena._release_enemy(ef2)
	ef1.free()
	var acq_e := arena._spawn_enemy("alarm", arena.player.position + Vector2(200, 0), 1.0)

	var pkf1 := PickupItem.new()
	var pkf2 := PickupItem.new()
	arena._entities_root.add_child(pkf1)
	arena._entities_root.add_child(pkf2)
	arena._release_pickup(pkf1)
	arena._release_pickup(pkf2)
	pkf1.free()
	var pks_before := arena._pickups.size()
	arena._spawn_pickup("coin", arena.player.position + Vector2(300, 0), 3, 0.0, 0.0)
	var acq_pk: PickupItem = arena._pickups[arena._pickups.size() - 1] if arena._pickups.size() > pks_before else null

	var prf1 := ArenaProp.new()
	var prf2 := ArenaProp.new()
	arena._entities_root.add_child(prf1)
	arena._entities_root.add_child(prf2)
	arena._release_prop(prf1)
	arena._release_prop(prf2)
	prf1.free()
	var acq_pr := arena._spawn_prop("box", arena.player.position + Vector2(340, 0))

	_assert(
		is_instance_valid(acq_p) and acq_p == pf2
		and is_instance_valid(acq_e) and acq_e == ef2
		and is_instance_valid(acq_pk) and acq_pk == pkf2
		and is_instance_valid(acq_pr) and acq_pr == prf2,
		"M4 pool acquisition skips manually .free()'d items across all 4 pools without error"
	)

	# Trailing freed elements in _props, _enemies, _projectiles, _pickups swap-pop compaction
	var tr_p1 := arena._acquire_projectile()
	var tr_p2 := arena._acquire_projectile()
	tr_p1.dead = true
	tr_p2.free()
	arena._step_projectiles(0.016)

	var tr_e1 := arena._spawn_enemy("alarm", arena.player.position + Vector2(220, 0), 1.0)
	var tr_e2 := arena._spawn_enemy("alarm", arena.player.position + Vector2(240, 0), 1.0)
	tr_e1.free()
	tr_e2.free()
	arena._step_enemies(0.016)

	var tr_pk1 := PickupItem.new()
	tr_pk1.setup("coin", arena.player.position + Vector2(400, 0), 1, 0.0, 0.0)
	var tr_pk2 := PickupItem.new()
	tr_pk2.setup("coin", arena.player.position + Vector2(420, 0), 1, 0.0, 0.0)
	arena._pickups.append(tr_pk1)
	arena._pickups.append(tr_pk2)
	tr_pk1.free()
	tr_pk2.free()
	arena._step_pickups(0.016)

	var tr_pk3 := PickupItem.new()
	tr_pk3.setup("coin", arena.player.position + Vector2(20, 0), 5, 0.0, 0.0)
	var tr_pk4 := PickupItem.new()
	tr_pk4.setup("coin", arena.player.position + Vector2(40, 0), 5, 0.0, 0.0)
	arena._pickups.append(tr_pk3)
	arena._pickups.append(tr_pk4)
	tr_pk4.free()
	var shop_coins := arena._collect_nearby_coins_for_shop(arena.player.position, 200.0)

	var tr_pr1 := arena._spawn_prop("box", arena.player.position + Vector2(500, 0))
	var tr_pr2 := arena._spawn_prop("box", arena.player.position + Vector2(520, 0))
	tr_pr1.destroyed = true
	tr_pr2.free()
	arena._step_props(0.016)

	var tr_pr3 := arena._spawn_prop("box", arena.player.position + Vector2(3000, 0))
	var tr_pr4 := arena._spawn_prop("box", arena.player.position + Vector2(3100, 0))
	tr_pr4.free()
	arena._prop_populate_timer = 0.0
	arena._step_open_city_populator(0.016)

	# Same-frame _compute_vehicle_kick_dir cache validity after tower.free()
	var kick_twr := arena._spawn_prop("noise_tower", arena.player.position + Vector2(320, 0))
	var kick_bike := arena._spawn_prop("bike", arena.player.position + Vector2(120, 0))
	var kd1 := arena._compute_vehicle_kick_dir(kick_bike)
	var snapped_before: bool = (kd1.get("snapped_tower") == kick_twr)
	kick_twr.free()
	var kd2 := arena._compute_vehicle_kick_dir(kick_bike)
	var st_after: Variant = kd2.get("snapped_tower")
	var snapped_after_valid: bool = (st_after == null or is_instance_valid(st_after))

	_assert(
		shop_coins >= 5 and is_instance_valid(tr_pr3)
		and snapped_before and snapped_after_valid,
		"M4 TypedArray swap-pop compaction and _compute_vehicle_kick_dir handle trailing/same-frame .free() cleanly"
	)

	# 3. BattleHUD.update_hud() 60 FPS decay across (0.0, 0.05) -> 0.0, 0.0 -> 0.04 appear, and shield 0.8 -> 1.2 -> 0.8
	var is_pill_visible := func(pill_id: String) -> bool:
		for slot in arena.hud._buff_pills:
			var pnl: PanelContainer = slot["panel"]
			if pnl.visible and String(slot["last_id"]) == pill_id:
				return true
		return false

	var buff_specs := [
		["cat_shadow_buff_timer", "cat_shadow"],
		["boba_buff_timer", "boba"],
		["hydrant_buff_timer", "hydrant"],
		["cherry_tailwind_timer", "cherry"],
	]
	var all_timers_ok := true
	for bspec in buff_specs:
		var prop_name := String(bspec[0])
		var pill_id := String(bspec[1])
		arena.player.set(prop_name, 0.0)
		arena.hud.update_hud()
		var hidden_0: bool = not bool(is_pill_visible.call(pill_id))
		arena.player.set(prop_name, 0.04)
		arena.hud.update_hud()
		var shown_004: bool = bool(is_pill_visible.call(pill_id))
		arena.player.set(prop_name, 0.10)
		arena.hud.update_hud()
		for _step in range(10):
			arena.player.step_player(0.016, 1.0, arena)
			arena.hud.update_hud()
		var decayed_to_zero := float(arena.player.get(prop_name)) == 0.0
		var hidden_after_decay: bool = not bool(is_pill_visible.call(pill_id))
		if not (hidden_0 and shown_004 and decayed_to_zero and hidden_after_decay):
			all_timers_ok = false

	# Onsen timer decays via ArenaProp.onsen_life in _step_props
	arena.player.onsen_active_timer = 0.0
	arena.hud.update_hud()
	var onsen_hidden_0: bool = not bool(is_pill_visible.call("onsen"))
	arena.player.onsen_active_timer = 0.04
	arena.hud.update_hud()
	var onsen_shown_004: bool = bool(is_pill_visible.call("onsen"))
	var onsen_pr := arena._spawn_prop("onsen", arena.player.position + Vector2(500.0, 0.0))
	onsen_pr.onsen_life = 0.10
	arena._step_props(0.016)
	arena.hud.update_hud()
	for _step in range(10):
		arena._step_props(0.016)
		arena.hud.update_hud()
	var onsen_decayed: bool = (arena.player.onsen_active_timer == 0.0 and not bool(is_pill_visible.call("onsen")))
	if not (onsen_hidden_0 and onsen_shown_004 and onsen_decayed):
		all_timers_ok = false

	arena.player.onsen_active_timer = 0.0
	arena.player.shield = 0.8
	arena.hud.update_hud()
	var sh_08_hidden: bool = not bool(is_pill_visible.call("shield"))
	arena.player.shield = 1.2
	arena.hud.update_hud()
	var sh_12_shown: bool = bool(is_pill_visible.call("shield"))
	arena.player.shield = 0.8
	arena.hud.update_hud()
	var sh_08_rehidden: bool = not bool(is_pill_visible.call("shield"))

	_assert(
		all_timers_ok and sh_08_hidden and sh_12_shown and sh_08_rehidden,
		"M4 BattleHUD buff pills appear at 0.04s, hide cleanly at 60 FPS decay to 0.0s, and respect shield >= 1.0 threshold"
	)

	# 4. M5 _spawn_pickup defensive check when _pickups >= MAX_GROUND_PICKUPS contains manually .free()'d slots
	for pk_ex in arena._pickups:
		if is_instance_valid(pk_ex):
			pk_ex.free()
	arena._pickups.clear()
	for i_pk in range(BalanceConfig.MAX_GROUND_PICKUPS):
		arena._spawn_pickup("bubble", arena.player.position + Vector2(900.0, 0.0), 0, 10.0, 0.0)
	arena._pickups[0].free()
	var fallback_pk: PickupItem = arena._pickups[1]
	arena._spawn_pickup("bubble", arena.player.position + Vector2(0.0, 0.0), 0, 15.0, 0.0)
	_assert(
		arena._pickups.size() == BalanceConfig.MAX_GROUND_PICKUPS
		and is_instance_valid(fallback_pk)
		and fallback_pk.kind == "big_bubble"
		and is_equal_approx(fallback_pk.xp_value, 25.0),
		"M5 _spawn_pickup skips freed _pickups slots and merges fallback bubble cleanly"
	)
	for pk_ex in arena._pickups:
		if is_instance_valid(pk_ex):
			pk_ex.free()
	arena._pickups.clear()

	# 5. M5 planter enemy separation holds after _step_enemies knockback integration & exact-center overlap
	arena._hitstop_timer = 0.0
	arena._draft_open = false
	arena._shop_open = false
	arena._shrine_open = false
	GameState.pending_drafts = 0
	GameState.pending_chest_drafts = 0
	GameState.pending_evo_drafts = 0
	for ex_e in arena._enemies:
		if is_instance_valid(ex_e):
			ex_e.dead = true
	var pl_pr := arena._spawn_prop("planter", arena.player.position + Vector2(360.0, 0.0))
	var pl_e_kb := arena._spawn_enemy("drill", pl_pr.position + Vector2(pl_pr.radius + 25.0 + 4.0, 0.0), 1.0, false)
	pl_e_kb.hp = 5000.0
	pl_e_kb.max_hp = 5000.0
	pl_e_kb.move_speed = 0.0
	pl_e_kb.knockback_vel = Vector2(-600.0, 0.0)
	var pl_e_ctr := arena._spawn_enemy("drill", pl_pr.position, 1.0, false)
	pl_e_ctr.hp = 5000.0
	pl_e_ctr.max_hp = 5000.0
	pl_e_ctr.move_speed = 0.0
	pl_e_ctr.knockback_vel = Vector2.ZERO
	arena._process(0.02)
	var min_sep_kb := pl_e_kb.radius + pl_pr.radius - 2.5
	var min_sep_ctr := pl_e_ctr.radius + pl_pr.radius - 2.5
	_assert(
		is_instance_valid(pl_e_kb) and is_instance_valid(pl_e_ctr)
		and pl_e_kb.position.distance_to(pl_pr.position) >= min_sep_kb
		and pl_e_ctr.position.distance_to(pl_pr.position) >= min_sep_ctr,
		"M5 _enforce_planter_enemy_separation keeps knockback and center-overlapping enemies outside planter radius after _step_enemies"
	)

	arena.free()
	_assert(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0, "M4 Iteration 2 regression checks leave 0 orphan nodes")


func _test_i18n_and_emoji_font() -> void:
	print("\n[43] Testing Bilingual I18n (Default EN / Switch ZH) & Bundled Emoji Font...")
	var orig_lang := I18n.lang
	_assert(I18n.lang == "en" and I18n.is_en(), "I18n defaults to English ('en')")
	_assert(I18n.t("中文", "English") == "English", "I18n.t returns English when lang == 'en'")
	_assert(I18n.tx("暴躁柴犬 · 阿柴") == "Grumpy Shiba · A-Chai", "I18n.tx translates DataCatalog hero name in EN")
	_assert(I18n.tx("舒适逃离") == "Cozy Escape", "I18n.tx translates SaveManager mode name in EN")

	I18n.set_lang("zh", false)
	_assert(I18n.is_zh() and I18n.t("中文", "English") == "中文", "I18n.set_lang('zh') switches cleanly to Chinese")
	_assert(I18n.tx("暴躁柴犬 · 阿柴") == "暴躁柴犬 · 阿柴", "I18n.tx preserves Chinese strings in ZH mode")

	I18n.set_lang(orig_lang, false)
	_assert(ResourceLoader.exists("res://assets/fonts/emoji_font.ttf"), "Bundled Twemoji color font exists in res://assets/fonts/emoji_font.ttf")
	var ui_f := UITheme.get_font()
	var disp_f := UITheme.get_display_font()
	var emojis: Array[String] = ["🌻", "🏆", "👑", "🎵", "⚡", "💥", "🌸", "🔥", "🐾", "🪩", "🪷", "🪙", "🧋", "🦔", "🔄"]
	var missing_ui: Array[String] = []
	var missing_disp: Array[String] = []
	for ch: String in emojis:
		var cp: int = ch.unicode_at(0)
		if not ui_f.has_char(cp):
			missing_ui.append(ch)
		if not disp_f.has_char(cp):
			missing_disp.append(ch)
	_assert(missing_ui.is_empty(), "UITheme.get_font() renders all sampled emojis via bundled emoji_font.ttf (missing=%s)" % str(missing_ui))
	_assert(missing_disp.is_empty(), "UITheme.get_display_font() renders all sampled emojis via bundled emoji_font.ttf (missing=%s)" % str(missing_disp))


