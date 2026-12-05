extends RefCounted

const E2EHarnessClass := preload("res://tests/e2e/e2e_harness.gd")


func get_tier() -> int:
	return 1


func get_module_name() -> String:
	return "tier1_builds_world_economy"


func _wrap(method_name: String) -> Callable:
	var me := self
	return func(h): await me.call(method_name, h)


func register_tests(runner) -> void:
	# F4: Stampede Buddies & Squad Synergies (5 tests)
	runner.add_test(1, "F4", "f4_six_buddies_recruit_and_lv5_awakening", _wrap("f4_six_buddies_recruit_and_lv5_awakening"))
	runner.add_test(1, "F4", "f4_max_squad_buddies_swap_inheritance_and_draft_pacing", _wrap("f4_max_squad_buddies_swap_inheritance_and_draft_pacing"))
	runner.add_test(1, "F4", "f4_synergies_bubble_zap_demo_crew_zen_spa", _wrap("f4_synergies_bubble_zap_demo_crew_zen_spa"))
	runner.add_test(1, "F4", "f4_full_parade_differentiated_mechanics", _wrap("f4_full_parade_differentiated_mechanics"))
	runner.add_test(1, "F4", "f4_buddy_damage_attribution_and_hero_primary_share", _wrap("f4_buddy_damage_attribution_and_hero_primary_share"))

	# F5: Build Engine, Cards, Fusions & Curses (6 tests)
	runner.add_test(1, "F5", "f5_four_archetypes_2pc_and_4pc_resonances", _wrap("f5_four_archetypes_2pc_and_4pc_resonances"))
	runner.add_test(1, "F5", "f5_twenty_bd_cards_rarity_and_rank_cap", _wrap("f5_twenty_bd_cards_rarity_and_rank_cap"))
	runner.add_test(1, "F5", "f5_lv1_bd_blast_sticker_and_zen_lotus_all_heroes", _wrap("f5_lv1_bd_blast_sticker_and_zen_lotus_all_heroes"))
	runner.add_test(1, "F5", "f5_all_six_duo_fusions_and_is_proc_zero_recursion", _wrap("f5_all_six_duo_fusions_and_is_proc_zero_recursion"))
	runner.add_test(1, "F5", "f5_ten_curse_relics_shrine_isolation_and_loud_pride", _wrap("f5_ten_curse_relics_shrine_isolation_and_loud_pride"))
	runner.add_test(1, "F5", "f5_street_shrine_encounter_and_curse_bargain_flow", _wrap("f5_street_shrine_encounter_and_curse_bargain_flow"))

	# F6: Enemies, Bosses, Towers & Props (6 tests)
	runner.add_test(1, "F6", "f6_eleven_enemy_types_elite_and_fodder", _wrap("f6_eleven_enemy_types_elite_and_fodder"))
	runner.add_test(1, "F6", "f6_six_tower_profiles_and_three_shield_break_paths", _wrap("f6_six_tower_profiles_and_three_shield_break_paths"))
	runner.add_test(1, "F6", "f6_mid_bosses_roller_and_crane_and_boss_swarm_suppression", _wrap("f6_mid_bosses_roller_and_crane_and_boss_swarm_suppression"))
	runner.add_test(1, "F6", "f6_final_bosses_boombox_and_subway_no_crash", _wrap("f6_final_bosses_boombox_and_subway_no_crash"))
	runner.add_test(1, "F6", "f6_swarm_events_randomization_and_biome_transitions", _wrap("f6_swarm_events_randomization_and_biome_transitions"))
	runner.add_test(1, "F6", "f6_ten_props_mechanics_and_b06_safe_iteration", _wrap("f6_ten_props_mechanics_and_b06_safe_iteration"))

	# F7: City dB, Rage, XP, Draft & Street Shop (5 tests)
	runner.add_test(1, "F7", "f7_logarithmic_db_alarm_and_quiet_breakthrough", _wrap("f7_logarithmic_db_alarm_and_quiet_breakthrough"))
	runner.add_test(1, "F7", "f7_xp_leveling_evo_queue_draft_reroll_banish_and_grace", _wrap("f7_xp_leveling_evo_queue_draft_reroll_banish_and_grace"))
	runner.add_test(1, "F7", "f7_street_shop_four_slots_reroll_and_lock_dedup_b09", _wrap("f7_street_shop_four_slots_reroll_and_lock_dedup_b09"))
	runner.add_test(1, "F7", "f7_supply_van_reentry_and_coin_auto_collect", _wrap("f7_supply_van_reentry_and_coin_auto_collect"))
	runner.add_test(1, "F7", "f7_quiet_coins_to_sunflower_conversion", _wrap("f7_quiet_coins_to_sunflower_conversion"))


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
# F4: Stampede Buddies & Squad Synergies
# ==============================================================================

func f4_six_buddies_recruit_and_lv5_awakening(h: E2EHarnessClass) -> void:
	h.assert_eq(DataCatalog.BUDDY_IDS.size(), 6, "Must have 6 buddies in catalog")
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	for bid in DataCatalog.BUDDY_IDS:
		GameState.buddies.clear()
		for _lv in range(5):
			GameState.add_buddy_level(bid)
		h.assert_eq(int(GameState.buddies.get(bid, 0)), 5, "%s reaches Lv.5 Awakening" % bid)
		arena._sync_buddies_from_state()
		h.assert_eq(arena._buddies.size(), 1, "%s spawns 1 StampedeBuddy entity" % bid)
		var b_ent: StampedeBuddy = arena._buddies[0]
		h.assert_eq(b_ent.level, GameState.MAX_BUDDY_LEVEL, "%s StampedeBuddy entity reaches Lv.5 awakened state (level >= MAX_BUDDY_LEVEL)" % bid)

		# Clear leftover entities/projectiles/pickups from previous buddy
		for e in arena._enemies:
			if is_instance_valid(e):
				e.dead = true
		for pr in arena._projectiles:
			if is_instance_valid(pr):
				pr.dead = true
		for pk in arena._pickups:
			if is_instance_valid(pk):
				pk.queue_free()
		arena._pickups.clear()
		await h.step_frames(2)

		# Suppress hero primary so buddy skill & awakening effects are isolated cleanly
		arena.player.invuln_timer = 15.0
		arena.player.primary_cd = 20.0
		arena.city_db = 75.0
		var db_before := arena.city_db

		var targets: Array[NoiseEnemy] = []
		if bid == "fox":
			for fi in range(6):
				var ft := arena._spawn_enemy("drill", b_ent.position + Vector2(110.0 + float(fi) * 95.0, 0.0), 20.0, false)
				ft.hp = 5000.0
				ft.move_speed = 0.0
				ft.contact_damage = 0.0
				targets.append(ft)
		elif bid == "panda":
			var pt0 := arena._spawn_enemy("drill", b_ent.position + Vector2(180.0, 0.0), 20.0, false)
			pt0.hp = 5000.0
			pt0.move_speed = 0.0
			pt0.contact_damage = 0.0
			# 160px from primary target: > unawakened 135px radius, <= awakened 185px radius!
			var pt_far := arena._spawn_enemy("drill", pt0.position + Vector2(160.0, 0.0), 20.0, false)
			pt_far.hp = 5000.0
			pt_far.move_speed = 0.0
			pt_far.contact_damage = 0.0
			targets.append(pt0)
			targets.append(pt_far)
		else:
			var tgt := arena._spawn_enemy("drill", b_ent.position + Vector2(180.0, 0.0), 20.0, false)
			tgt.hp = 5000.0
			tgt.move_speed = 0.0
			tgt.contact_damage = 0.0
			targets.append(tgt)

		# Let the real StampedeBuddy entity fire its Lv.5 awakened skill!
		b_ent._cd = 0.01
		await h.step_seconds(0.08)

		match bid:
			"hedgehog":
				var balls := 0
				var crit_balls := 0
				for pr in arena._projectiles:
					if is_instance_valid(pr) and not pr.dead and pr.style == "hedgehog_ball":
						balls += 1
						if pr.is_crit:
							crit_balls += 1
				h.assert_eq(balls, 2, "Hedgehog Lv.5 awakened fires 2 hedgehog_ball projectiles (vs 1 unawakened)")
				h.assert_eq(crit_balls, 2, "Hedgehog Lv.5 awakened balls are guaranteed crits")
			"frog":
				var bubbles := 0
				var big_rad := 0
				for pr in arena._projectiles:
					if is_instance_valid(pr) and not pr.dead and pr.style == "frog_bubble":
						bubbles += 1
						if pr.explode_radius >= 104.0:
							big_rad += 1
				h.assert_eq(bubbles, 4, "Frog Lv.5 awakened fires 4 frog_bubble projectiles (vs 3 unawakened)")
				h.assert_eq(big_rad, 4, "Frog Lv.5 awakened bubbles have 105px explode radius")
			"bunny":
				var carrots := 0
				var big_carrots := 0
				for pr in arena._projectiles:
					if is_instance_valid(pr) and not pr.dead and pr.style == "carrot_bomb":
						carrots += 1
						if pr.radius >= 109.0:
							big_carrots += 1
				h.assert_eq(carrots, 4, "Bunny Lv.5 awakened drops 4 carrot_bomb projectiles (vs 3 unawakened)")
				h.assert_eq(big_carrots, 4, "Bunny Lv.5 awakened carrots have 110px radius")
			"duck":
				var gusts := 0
				for pr in arena._projectiles:
					if is_instance_valid(pr) and not pr.dead and pr.style == "duck_gust":
						gusts += 1
				h.assert_eq(gusts, 2, "Duck Lv.5 awakened fires 2 duck_gust projectiles (vs 1 unawakened)")
				h.assert_lt(arena.city_db, db_before - 10.0, "Duck Lv.5 skill lowers city_db by 12.5")
			"panda":
				h.assert_lt(targets[1].hp, 5000.0, "Panda Lv.5 awakened 185px slam hits enemy at 160px (> 135px unawakened)")
				var saw_snack := false
				for pk in arena._pickups:
					if is_instance_valid(pk) and pk.kind == "snack":
						saw_snack = true
						break
				h.assert_true(saw_snack, "Panda Lv.5 awakened deterministically drops heal snack")
				h.assert_true(GameState.damage_stats["buddies"].has("panda"), "Panda Lv.5 records buddy damage")
			"fox":
				var hit_cnt := 0
				var stunned := 0
				for ft in targets:
					if ft.hp < 5000.0:
						hit_cnt += 1
					if ft.stun_timer >= 0.15:
						stunned += 1
				h.assert_ge(hit_cnt, 5, "Fox Lv.5 awakened chains across >= 5 enemies")
				h.assert_ge(stunned, 5, "Fox Lv.5 awakened applies 0.25s shock stun to chained targets")
				h.assert_true(GameState.damage_stats["buddies"].has("fox"), "Fox Lv.5 records buddy damage")

		await h.step_seconds(0.25)

	# Verify buddy_awaken achievement on run completion
	arena._finish_run(true)
	h.assert_true(SaveManager.is_achievement_unlocked("buddy_awaken"), "Lv.5 buddy unlocks buddy_awaken achievement")
	await h.cleanup_mounted()


func f4_max_squad_buddies_swap_inheritance_and_draft_pacing(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.buddies.clear()
	GameState.buddies["hedgehog"] = 4
	GameState.buddies["frog"] = 2
	GameState.buddies["bunny"] = 1
	GameState.invalidate_cache()
	h.assert_eq(GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES, "Squad has 3/3 buddies")

	# Chest draft when 3/3 full offers swap candidate (never permanent hard lock)
	var saw_swap := false
	for _r in range(10):
		var chs := GameState.roll_draft_choices(true)
		for ch in chs:
			if bool(ch.get("requires_swap", false)):
				saw_swap = true
	h.assert_true(saw_swap, "Full 3-buddy squad must offer requires_swap candidate without permanent lock")

	# Swap inheritance: replace Lv.4 hedgehog with duck -> duck inherits Lv.3
	var inh := GameState.replace_buddy("hedgehog", "duck")
	h.assert_eq(inh, 3, "Replacing Lv.4 buddy inherits Lv.3 (old_lv - 1)")
	h.assert_false(GameState.buddies.has("hedgehog"), "Old buddy removed on swap")
	h.assert_eq(int(GameState.buddies.get("duck", 0)), 3, "New buddy takes inherited Lv.3")

	# Alternating 3-BD draft pacing on odd levels >= 3 when squad >= 2
	GameState.level = 3
	var odd_choices := GameState.roll_draft_choices(false)
	h.assert_eq(odd_choices.size(), 3, "Lv.3 draft has 3 choices")
	for ch in odd_choices:
		h.assert_eq(String(ch.get("kind", "")), "upgrade", "Odd levels >= 3 offer 3 BD cards (no buddy lock)")
	await h.cleanup_mounted()


func f4_synergies_bubble_zap_demo_crew_zen_spa(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# 1. bubble_zap (frog + fox) -> frog_bubble impact chains thunder lightning to nearby enemy
	GameState.buddies = {"frog": 1, "fox": 1}
	GameState.invalidate_cache()
	h.assert_true(GameState.has_synergy("bubble_zap"), "frog + fox activates bubble_zap")
	var bz_e1 := arena._spawn_enemy("drill", arena.player.position + Vector2(220, 0), 10.0, false)
	var bz_e2 := arena._spawn_enemy("drill", arena.player.position + Vector2(400, 0), 10.0, false)
	bz_e1.hp = 5000.0
	bz_e2.hp = 5000.0
	bz_e1.move_speed = 0.0
	bz_e2.move_speed = 0.0
	var bz_e2_hp0 := bz_e2.hp
	var fb := Projectile.new()
	fb.setup_player_proj("frog_bubble", bz_e1.position - Vector2(10, 0), Vector2.RIGHT, 400.0, 20.0, 100.0, false, 300.0, 1, 1.0, arena.player, 0, 82.0, 0.35)
	arena._entities_root.add_child(fb)
	arena._projectiles.append(fb)
	await h.step_frames(3)
	h.assert_lt(bz_e2.hp, bz_e2_hp0, "bubble_zap chains frog_bubble lightning onto nearby second enemy")
	bz_e1.dead = true
	bz_e2.dead = true

	# 2. demo_crew (hedgehog + bunny) -> kicking vehicle spawns carrot_bomb
	GameState.buddies = {"hedgehog": 1, "bunny": 1}
	GameState.invalidate_cache()
	h.assert_true(GameState.has_synergy("demo_crew"), "hedgehog + bunny activates demo_crew")
	var projs_before := arena._projectiles.size()
	var bike := arena._spawn_prop("bike", arena.player.position + Vector2(120, 0))
	arena._launch_vehicle_prop(bike, Vector2.RIGHT, 1.0)
	h.assert_gt(arena._projectiles.size(), projs_before, "demo_crew spawns bonus carrot_bomb when kicking vehicle")

	# 3. zen_spa (duck + panda) -> +1.0 hp_regen & sanctuary projectile clear/heal
	var regen_base := float(GameState.get_stats()["hp_regen"])
	GameState.buddies = {"duck": 1, "panda": 1}
	GameState.invalidate_cache()
	h.assert_true(GameState.has_synergy("zen_spa"), "duck + panda activates zen_spa")
	h.assert_near(float(GameState.get_stats()["hp_regen"]), regen_base + 1.0, 0.01, "zen_spa adds +1.0 hp_regen")
	arena.player.hp = arena.player.max_hp - 30.0
	var hp_pre := arena.player.hp
	arena._trigger_zen_sanctuary_synergy(arena.player.position)
	h.assert_gt(arena.player.hp, hp_pre, "zen_spa sanctuary heals player")
	await h.cleanup_mounted()


func f4_full_parade_differentiated_mechanics(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# Squad A: duck + panda + bunny -> lowers city_db by 8, heals/shields, spawns carrot_bomb
	GameState.buddies = {"duck": 1, "panda": 1, "bunny": 1}
	GameState.invalidate_cache()
	arena._sync_buddies_from_state()
	h.assert_true(GameState.has_synergy("full_parade"), "3 buddies activate full_parade")
	arena.city_db = 75.0
	arena.player.hp = arena.player.max_hp - 20.0
	var hp_a := arena.player.hp
	var projs_a := arena._projectiles.size()
	arena.trigger_full_parade_charge(arena.player.position, Vector2.RIGHT)
	h.assert_le(arena.city_db, 67.5, "full_parade with duck lowers city_db by 8")
	h.assert_gt(arena.player.hp, hp_a, "full_parade with panda heals wounded player")
	h.assert_gt(arena._projectiles.size(), projs_a, "full_parade with bunny spawns carrot_bomb")

	# Squad B: fox + frog + hedgehog -> lightning chain + shock
	GameState.buddies = {"fox": 1, "frog": 1, "hedgehog": 1}
	GameState.invalidate_cache()
	arena._sync_buddies_from_state()
	var foe := arena._spawn_enemy("drill", arena.player.position + Vector2(140, 0), 20.0, false)
	foe.hp = 5000.0
	arena.trigger_full_parade_charge(arena.player.position, Vector2.RIGHT)
	h.assert_true(foe.has_status("shock"), "full_parade with fox/frog applies shock to hit foes")
	await h.cleanup_mounted()


func f4_buddy_damage_attribution_and_hero_primary_share(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.buddies = {"fox": 2, "bunny": 2, "panda": 2}
	GameState.invalidate_cache()
	arena._sync_buddies_from_state()
	arena.player.invuln_timer = 15.0

	for off in [Vector2(110, 0), Vector2(130, 50), Vector2(130, -50)]:
		var e := arena._spawn_enemy("drill", arena.player.position + off, 50.0, false)
		e.hp = 99999.0
		e.move_speed = 75.0
		e.contact_damage = 0.0

	await h.step_seconds(4.0)
	var hero_dmg := float(GameState.damage_stats.get("hero", 0.0))
	var b_dict: Dictionary = GameState.damage_stats.get("buddies", {})
	h.assert_gt(hero_dmg, 0.0, "Hero damage must be recorded")
	h.assert_gt(b_dict.size(), 0, "Buddy damage buckets must be recorded")
	for bid in b_dict.keys():
		h.assert_lt(float(b_dict[bid]), hero_dmg, "Individual buddy (%s) must not eclipse primary hero damage" % bid)
	await h.cleanup_mounted()


# ==============================================================================
# F5: Build Engine, Cards, Fusions & Curses
# ==============================================================================

func f5_four_archetypes_2pc_and_4pc_resonances(h: E2EHarnessClass) -> void:
	# 1. VOLT 2pc (isolated from bd_volt_chain/bd_volt_claw) & 4pc (Sky Thunder Pillar 6-jump)
	var ctx_v := await _launch_arena(h, "hamster", "normal")
	var av: BattleArena = ctx_v["arena"]
	GameState.buddies.clear()
	GameState.invalidate_cache()
	GameState.apply_upgrade_mods({}, "bd_volt_overload") # 1 native + 1 = 2pc, zero bd_volt_claw/chain!
	h.assert_eq(GameState.get_archetype_tier("volt"), 2, "volt reaches 2pc tier without helper cards")
	av.build_engine.check_and_announce_milestones(av)
	var vt := av._spawn_enemy("drill", av.player.position + Vector2(105, 0), 30.0, false)
	vt.hp = 50000.0
	vt.move_speed = 0.0
	var v_hp0 := vt.hp
	for _hit in range(3):
		av.build_engine.on_enemy_hit(av, vt, 20.0, true, false, false, "")
	h.assert_eq(av.build_engine._volt_detonations, 1, "Volt 2pc alone applies shock & detonates at 3 stacks without bd_volt_chain")
	h.assert_lt(vt.hp, v_hp0, "Volt 2pc detonation deals shock damage")

	GameState.apply_upgrade_mods({}, "bd_volt_arc")
	GameState.apply_upgrade_mods({}, "bd_volt_chain")
	h.assert_eq(GameState.get_archetype_tier("volt"), 4, "volt reaches 4pc tier")
	av.build_engine.check_and_announce_milestones(av)
	var vchain: Array[NoiseEnemy] = [vt]
	for vi in range(1, 6):
		var ve := av._spawn_enemy("drill", vt.position + Vector2(float(vi) * 100.0, 0.0), 30.0, false)
		ve.hp = 50000.0
		ve.move_speed = 0.0
		vchain.append(ve)
	await h.step_seconds(0.50)
	av.build_engine._volt_detonations = 2 # Next detonation (#3) triggers Volt 4pc Sky Thunder Pillar (6 jumps)!
	for _hit in range(3):
		av.build_engine.on_enemy_hit(av, vt, 20.0, true, false, false, "")
	h.assert_eq(av.build_engine._volt_detonations, 3, "Volt 4pc reaches 3rd detonation")
	h.assert_lt(vchain[5].hp, 50000.0, "Volt 4pc Sky Thunder Pillar chains to 6th target (vs 4 on normal detonation)")

	# 2. BLAST 2pc (isolated from bd_blast_sticker/chain: 2-hit mark detonation) & 4pc (cluster bombs)
	var ctx_b := await _launch_arena(h, "shiba", "normal")
	var ab: BattleArena = ctx_b["arena"]
	GameState.buddies.clear()
	GameState.invalidate_cache()
	GameState.apply_upgrade_mods({}, "bd_blast_demo") # 1 native + 1 = 2pc, zero bd_blast_sticker/chain!
	h.assert_eq(GameState.get_archetype_tier("blast"), 2, "blast reaches 2pc tier without helper cards")
	var bt := ab._spawn_enemy("drill", ab.player.position + Vector2(105, 0), 30.0, false)
	bt.hp = 50000.0
	bt.move_speed = 0.0
	ab.build_engine.on_enemy_hit(ab, bt, 20.0, false, true, false, "")
	h.assert_true(bt.has_status("mark"), "Blast 2pc applies mark on finisher without bd_blast_sticker")
	ab.build_engine.on_enemy_hit(ab, bt, 20.0, false, false, false, "")
	ab.build_engine.on_enemy_hit(ab, bt, 20.0, false, false, false, "")
	h.assert_false(bt.has_status("mark"), "Blast 2pc detonates mark in 2 hits (instead of 3)")
	h.assert_lt(bt.hp, 50000.0, "Blast 2pc detonation deals damage")

	GameState.apply_upgrade_mods({}, "bd_blast_shrapnel")
	GameState.apply_upgrade_mods({}, "bd_blast_chain")
	h.assert_eq(GameState.get_archetype_tier("blast"), 4, "blast reaches 4pc tier")
	await h.step_seconds(0.60)
	ab.build_engine._delayed_bombs.clear()
	ab.build_engine.on_enemy_hit(ab, bt, 20.0, false, true, false, "")
	ab.build_engine.on_enemy_hit(ab, bt, 20.0, false, false, false, "")
	ab.build_engine.on_enemy_hit(ab, bt, 20.0, false, false, false, "")
	h.assert_eq(ab.build_engine._delayed_bombs.size(), 2, "Blast 4pc spawns 2 delayed cluster bombs on detonation")

	# 3. ZEN 2pc (isolated from bd_zen_breeze/lotus: finisher soothe + kill heal/dB) & 4pc (Silence Domain)
	var ctx_z := await _launch_arena(h, "capybara", "normal")
	var az: BattleArena = ctx_z["arena"]
	GameState.buddies.clear()
	GameState.invalidate_cache()
	GameState.apply_upgrade_mods({}, "bd_zen_calm") # 1 native + 1 = 2pc, zero bd_zen_breeze/lotus!
	h.assert_eq(GameState.get_archetype_tier("zen"), 2, "zen reaches 2pc tier without helper cards")
	var zt := az._spawn_enemy("drill", az.player.position + Vector2(105, 0), 30.0, false)
	zt.hp = 50000.0
	zt.move_speed = 0.0
	az.build_engine.on_enemy_hit(az, zt, 20.0, false, true, false, "")
	h.assert_true(zt.has_status("soothe"), "Zen 2pc finisher applies soothe without bd_zen_breeze/lotus")
	az.player.hp = az.player.max_hp - 25.0
	az.city_db = 70.0
	var z_hp0 := az.player.hp
	var z_db0 := az.city_db
	az.build_engine.on_enemy_killed(az, zt, false)
	h.assert_gt(az.player.hp, z_hp0, "Zen 2pc heals player on soothe kill")
	h.assert_lt(az.city_db, z_db0, "Zen 2pc lowers city_db on soothe kill")

	GameState.apply_upgrade_mods({}, "bd_zen_breeze")
	GameState.apply_upgrade_mods({}, "bd_zen_earmuff")
	h.assert_eq(GameState.get_archetype_tier("zen"), 4, "zen reaches 4pc tier")
	var z_hp1 := az.player.hp
	var z_db1 := az.city_db
	az.build_engine._zen_4pc_timer = 0.05
	var eproj := Projectile.new()
	eproj.setup_enemy_soundwave(az.player.position + Vector2(80, 0), Vector2.LEFT, 100.0, 5.0)
	az._entities_root.add_child(eproj)
	az._projectiles.append(eproj)
	await h.step_seconds(0.12)
	h.assert_true(not is_instance_valid(eproj) or eproj.dead, "Zen 4pc domain deletes nearby enemy projectiles")
	h.assert_gt(az.player.hp, z_hp1, "Zen 4pc domain heals player")
	h.assert_lt(az.city_db, z_db1 - 10.0, "Zen 4pc domain drops city_db by 15")

	# 4. RUSH 2pc (isolated from bd_rush_dash: 160px slash) & 4pc (215px radius + 2nd scheduled slash)
	var ctx_r := await _launch_arena(h, "cat", "normal")
	var ar: BattleArena = ctx_r["arena"]
	GameState.buddies.clear()
	GameState.invalidate_cache()
	GameState.apply_upgrade_mods({}, "bd_rush_tempo") # 1 native + 1 = 2pc, zero bd_rush_dash!
	h.assert_eq(GameState.get_archetype_tier("rush"), 2, "rush reaches 2pc tier without bd_rush_dash")
	var rt_near := ar._spawn_enemy("drill", ar.player.position + Vector2(110, 0), 30.0, false)
	rt_near.hp = 50000.0
	rt_near.move_speed = 0.0
	# r_pos is player.position + Vector2(110, 0); +195px is outside 2pc 160px, inside 4pc 215px!
	var rt_far := ar._spawn_enemy("drill", ar.player.position + Vector2(110.0 + 195.0, 0.0), 30.0, false)
	rt_far.hp = 50000.0
	rt_far.move_speed = 0.0
	ar.build_engine.on_player_active_skill(ar, ar.player.position, Vector2.RIGHT)
	h.assert_lt(rt_near.hp, 50000.0, "Rush 2pc cross-slash damages nearby foe without bd_rush_dash")
	h.assert_eq(rt_far.hp, 50000.0, "Rush 2pc 160px radius does not reach 195px")

	GameState.apply_upgrade_mods({}, "bd_rush_adrenaline")
	GameState.apply_upgrade_mods({}, "bd_rush_blade")
	h.assert_eq(GameState.get_archetype_tier("rush"), 4, "rush reaches 4pc tier")
	ar.build_engine.on_player_active_skill(ar, ar.player.position, Vector2.RIGHT)
	h.assert_lt(rt_far.hp, 50000.0, "Rush 4pc expands cross-slash radius to 215px")
	h.assert_gt(ar.vfx._scheduled.size(), 0, "Rush 4pc schedules 2nd follow-up slash VFX")
	await h.step_seconds(0.12)
	await h.cleanup_mounted()


func f5_twenty_bd_cards_rarity_and_rank_cap(h: E2EHarnessClass) -> void:
	var normal_cards := []
	for up in DataCatalog.HERO_UPGRADES:
		if String(up.get("archetype", "")) != "curse":
			normal_cards.append(up)
	h.assert_eq(normal_cards.size(), 20, "DataCatalog must define exactly 20 normal BD cards")
	h.assert_eq(DataCatalog.CARD_RARITIES.size(), 4, "CARD_RARITIES must define tiers 1..4")

	# Verify rank cap 3 & scaled rarity mods
	var sample: Dictionary = normal_cards[0]
	var uid := String(sample["id"])
	h.assert_eq(DataCatalog.get_upgrade_max_rank(uid), BalanceConfig.MAX_UPGRADE_RANK, "BD card max rank is 3")
	var scaled_r4 := GameState.scale_mods_by_rarity(sample["mods"], float(DataCatalog.CARD_RARITIES[4]["mult"]))
	for k in sample["mods"].keys():
		var raw_v := float(sample["mods"][k])
		var s_v := float(scaled_r4[k])
		if k == "skill_cd_mult" and raw_v < 0.0:
			h.assert_lt(s_v, raw_v, "Negative beneficial skill_cd_mult scales stronger at Rarity 4")
		elif raw_v > 0.0:
			h.assert_gt(s_v, raw_v, "Positive mod %s scales with Rarity 4 multiplier" % k)

	# Maxing a card removes it from roll_draft_choices
	for _r in range(4):
		GameState.apply_upgrade_mods(sample["mods"], uid)
	h.assert_eq(GameState.get_upgrade_rank(uid), 3, "Upgrade rank caps cleanly at 3")
	for _d in range(10):
		for ch in GameState.roll_draft_choices(false):
			h.assert_ne(String(ch.get("id", "")), uid, "Maxed rank-3 card must not appear in future drafts")
	await h.cleanup_mounted()


func f5_lv1_bd_blast_sticker_and_zen_lotus_all_heroes(h: E2EHarnessClass) -> void:
	seed(20261124)
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		# 1. Lv.1 bd_blast_sticker works via real hero primary attacks on all 4 heroes
		var ctx_b := await _launch_arena(h, aid, "normal")
		var ab: BattleArena = ctx_b["arena"]
		GameState.buddies.clear()
		GameState.invalidate_cache()
		ab._sync_buddies_from_state()
		ab.player.invuln_timer = 20.0
		GameState.apply_upgrade_mods({"damage": 0.12}, "bd_blast_sticker")
		var foe_b := ab._spawn_enemy("drill", ab.player.position + Vector2(80, 0), 20.0, false)
		foe_b.hp = 50000.0
		foe_b.max_hp = 50000.0
		foe_b.move_speed = 65.0
		foe_b.contact_damage = 0.0
		var saw_mark := false
		var saw_det := false
		var elapsed_b := 0.0
		while elapsed_b < 7.5 and not saw_det:
			await h.step_seconds(0.08)
			elapsed_b += 0.08
			if foe_b.has_status("mark"):
				saw_mark = true
			elif saw_mark and not foe_b.has_status("mark") and float(GameState.damage_stats.get("fusions", 0.0)) > 0.0:
				saw_det = true
		h.assert_true(saw_mark, "%s real primary finisher marks foe with Lv.1 bd_blast_sticker" % aid)
		h.assert_true(saw_det, "%s real primary attacks detonate Lv.1 bd_blast_sticker mark" % aid)

		# 2. Lv.1 bd_zen_lotus applies soothe via real hero primary hits and triggers death wave on kill
		var ctx_z := await _launch_arena(h, aid, "normal")
		var az: BattleArena = ctx_z["arena"]
		GameState.buddies.clear()
		GameState.invalidate_cache()
		az._sync_buddies_from_state()
		az.player.invuln_timer = 20.0
		GameState.apply_upgrade_mods({"hp_regen": 0.6}, "bd_zen_lotus")
		var cluster: Array[NoiseEnemy] = []
		for off in [Vector2(105, 0), Vector2(115, -24), Vector2(115, 24), Vector2(130, 0)]:
			var fe := az._spawn_enemy("drill", az.player.position + off, 1.0, false)
			fe.hp = 50000.0
			fe.max_hp = 50000.0
			fe.move_speed = 0.0
			fe.contact_damage = 0.0
			cluster.append(fe)
		var soothed_foe: NoiseEnemy = null
		var elapsed_z := 0.0
		while elapsed_z < 8.5 and soothed_foe == null:
			await h.step_seconds(0.10)
			elapsed_z += 0.10
			for fe in cluster:
				if is_instance_valid(fe) and not fe.dead and fe.has_status("soothe"):
					soothed_foe = fe
					break
		h.assert_ne(soothed_foe, null, "%s real primary attacks apply soothe via Lv.1 bd_zen_lotus" % aid)
		if soothed_foe != null:
			# Re-gather soothed_foe and cluster teammates inside hero reach & 155px death-bloom radius after prior primary knockback
			soothed_foe.position = az.player.position + Vector2(105.0, 0.0)
			soothed_foe.knockback_vel = Vector2.ZERO
			soothed_foe._drill_state = 0
			soothed_foe.stun_timer = 0.0
			var gather_i := 0
			for fe in cluster:
				if is_instance_valid(fe) and not fe.dead and fe != soothed_foe:
					fe.position = soothed_foe.position + Vector2(36.0 + float(gather_i) * 8.0, 0.0)
					fe.knockback_vel = Vector2.ZERO
					fe._drill_state = 0
					gather_i += 1
			az.spatial_grid.rebuild(az._enemies)
			az.player.hp = az.player.max_hp - 25.0
			az.city_db = 70.0
			var hp_pre := az.player.hp
			var db_pre := az.city_db
			var fus_pre := float(GameState.damage_stats.get("fusions", 0.0))
			soothed_foe.hp = 1.0
			var kill_t := 0.0
			while kill_t < 2.5 and is_instance_valid(soothed_foe) and not soothed_foe.dead:
				await h.step_seconds(0.08)
				kill_t += 0.08
			h.assert_true(not is_instance_valid(soothed_foe) or soothed_foe.dead, "%s real primary kills soothed foe" % aid)
			h.assert_gt(az.player.hp, hp_pre, "%s Lv.1 bd_zen_lotus heals on real soothe kill" % aid)
			h.assert_lt(az.city_db, db_pre, "%s Lv.1 bd_zen_lotus lowers city_db on real soothe kill" % aid)
			h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), fus_pre, "%s Lv.1 bd_zen_lotus triggers death bloom proc damage" % aid)
	await h.cleanup_mounted()


func f5_all_six_duo_fusions_and_is_proc_zero_recursion(h: E2EHarnessClass) -> void:
	h.assert_eq(DataCatalog.DUO_FUSIONS.size(), 6, "Must have 6 Duo Fusions")
	var arch_pairs := {
		"volt_blast": ["volt", "blast"],
		"volt_zen": ["volt", "zen"],
		"blast_zen": ["blast", "zen"],
		"volt_rush": ["volt", "rush"],
		"blast_rush": ["blast", "rush"],
		"zen_rush": ["zen", "rush"],
	}
	var card_for_arch := {
		"volt": ["bd_volt_claw", "bd_volt_chain"],
		"blast": ["bd_blast_sticker", "bd_blast_chain"],
		"zen": ["bd_zen_breeze", "bd_zen_lotus"],
		"rush": ["bd_rush_blade", "bd_rush_dash"],
	}

	for fid in arch_pairs.keys():
		var ctx := await _launch_arena(h, "shiba", "normal")
		var arena: BattleArena = ctx["arena"]
		GameState.buddies.clear()
		var pair: Array = arch_pairs[fid]
		for a in pair:
			for c in card_for_arch[a]:
				GameState.apply_upgrade_mods({}, c)
		h.assert_true(GameState.has_fusion(fid), "Fusion %s must activate at 2+2 points" % fid)

		var tgt := arena._spawn_enemy("drill", arena.player.position + Vector2(100, 0), 30.0, false)
		tgt.hp = 50000.0
		tgt.move_speed = 0.0
		arena.player.momentum = 1.0
		arena.city_db = 75.0
		arena.player.hp = arena.player.max_hp - 25.0
		var hp_pre := arena.player.hp
		var tgt_hp0 := tgt.hp

		match fid:
			"volt_blast":
				# Place breakable box inside 265px fusion blast radius; fusion consumes BOTH mark & shock and destroys box
				var vb_box := arena._spawn_prop("box", tgt.position + Vector2(140, 0))
				vb_box.hp = 50.0
				tgt.apply_status("mark", 1, 5.0)
				tgt.apply_status("shock", 2, 5.0)
				arena.build_engine.on_enemy_hit(arena, tgt, 20.0, true, true, false, "volt")
				h.assert_false(tgt.has_status("mark") or tgt.has_status("shock"), "volt_blast consumes both mark and shock")
				h.assert_true(vb_box.destroyed, "volt_blast blasts nearby breakable props")
			"volt_zen":
				var vz_proj := Projectile.new()
				vz_proj.setup_enemy_soundwave(tgt.position + Vector2(60, 0), Vector2.LEFT, 100.0, 5.0)
				arena._entities_root.add_child(vz_proj)
				arena._projectiles.append(vz_proj)
				tgt.apply_status("soothe", 1, 5.0)
				tgt.apply_status("shock", 2, 5.0)
				arena.build_engine.on_enemy_hit(arena, tgt, 20.0, true, true, false, "volt")
				h.assert_false(tgt.has_status("soothe") or tgt.has_status("shock"), "volt_zen consumes both soothe and shock")
				h.assert_le(arena.city_db, 56.0, "volt_zen drops city_db by 20")
				h.assert_gt(arena.player.hp, hp_pre, "volt_zen heals player")
				h.assert_true(vz_proj.dead, "volt_zen clears enemy projectiles inside dome")
			"blast_zen":
				var bz_proj := Projectile.new()
				bz_proj.setup_enemy_soundwave(tgt.position + Vector2(60, 0), Vector2.LEFT, 100.0, 5.0)
				arena._entities_root.add_child(bz_proj)
				arena._projectiles.append(bz_proj)
				var bz_other := arena._spawn_enemy("drill", tgt.position + Vector2(120, 0), 30.0, false)
				bz_other.hp = 50000.0
				bz_other.move_speed = 0.0
				tgt.apply_status("soothe", 1, 5.0)
				tgt.apply_status("mark", 1, 5.0)
				arena.build_engine.on_enemy_hit(arena, tgt, 20.0, true, true, false, "blast")
				arena.build_engine.on_enemy_hit(arena, tgt, 20.0, true, true, false, "blast")
				h.assert_le(arena.city_db, 58.0, "blast_zen drops city_db by 18")
				h.assert_gt(arena.player.hp, hp_pre, "blast_zen heals player")
				h.assert_true(bz_proj.dead, "blast_zen clears enemy projectiles")
				h.assert_true(bz_other.has_status("soothe"), "blast_zen applies soothe to hit enemies")
			"volt_rush":
				arena.player.skill_cooldown = 2.0
				arena.build_engine.on_player_active_skill(arena, arena.player.position, Vector2.RIGHT)
				h.assert_le(arena.player.skill_cooldown, 1.40, "volt_rush refunds 0.65s skill_cooldown")
				h.assert_lt(tgt.hp, tgt_hp0, "volt_rush deals chain slash damage")
			"blast_rush":
				arena.build_engine._delayed_bombs.clear()
				arena.build_engine.on_player_active_skill(arena, arena.player.position, Vector2.RIGHT)
				h.assert_ge(arena.build_engine._delayed_bombs.size(), 3, "blast_rush spawns >= 3 delayed trail bombs")
				await h.step_seconds(0.95) # detonate delayed blast_rush bombs
				h.assert_lt(tgt.hp, tgt_hp0, "blast_rush delayed bombs damage enemies")
			"zen_rush":
				arena.build_engine.on_player_active_skill(arena, arena.player.position, Vector2.RIGHT)
				h.assert_le(arena.city_db, 61.5, "zen_rush drops city_db by 14")
				h.assert_ge(arena.player.hp, hp_pre + 11.5, "zen_rush heals player by 12")
				h.assert_true(tgt.has_status("soothe"), "zen_rush applies soothe to hit enemies")
		h.assert_gt(float(GameState.damage_stats.get("fusions", 0.0)), 0.0, "Fusion %s must deal measurable fusion damage" % fid)

		# Verify is_proc == true causes ZERO extra procs / zero recursion
		var hp_before_proc := tgt.hp
		var dmg_before_proc := float(GameState.damage_stats.get("fusions", 0.0))
		arena.build_engine.on_enemy_hit(arena, tgt, 999.0, true, true, true, "volt")
		h.assert_eq(tgt.hp, hp_before_proc, "is_proc=true must return immediately without extra damage")
		h.assert_eq(float(GameState.damage_stats.get("fusions", 0.0)), dmg_before_proc, "is_proc=true must cause 0 recursive procs")
	await h.cleanup_mounted()


func f5_ten_curse_relics_shrine_isolation_and_loud_pride(h: E2EHarnessClass) -> void:
	var curses := []
	for up in DataCatalog.HERO_UPGRADES:
		if String(up.get("archetype", "")) == "curse":
			curses.append(up)
	h.assert_eq(curses.size(), 10, "Must have 10 Curse Relics")

	# Curse Relics NEVER appear in normal level-up / chest drafts
	for _r in range(15):
		for ch in GameState.roll_draft_choices(true):
			h.assert_ne(String(ch.get("archetype", "")), "curse", "Normal/chest draft must exclude Curse Relics")

	# roll_curse_choices returns Curse Relics
	if h.assert_true(GameState.has_method("roll_curse_choices"), "GameState must expose roll_curse_choices"):
		var cc: Array = GameState.call("roll_curse_choices", 3)
		h.assert_eq(cc.size(), 3, "roll_curse_choices(3) returns 3 Curse Relics")
		for c in cc:
			h.assert_eq(String(c.get("archetype", "")), "curse", "Shrine curse choice must be archetype 'curse'")

	# curse_loud_pride negative db_resist (-0.25, NOT clamped to 0)
	var lp := {}
	for u in curses:
		if String(u["id"]) == "curse_loud_pride":
			lp = u
			break
	h.assert_false(lp.is_empty(), "curse_loud_pride exists")

	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.apply_upgrade_mods(lp["mods"], "curse_loud_pride")
	var resist := float(GameState.get_stats()["db_resist"])
	h.assert_near(resist, -0.25, 0.001, "curse_loud_pride must preserve negative db_resist = -0.25")
	arena.city_db = 50.0
	arena.raise_city_db(20.0)
	h.assert_near(arena.city_db, 75.0, 0.05, "Negative db_resist (-0.25) amplifies dB rise by 1.25x (50 + 20*1.25 = 75)")
	await h.cleanup_mounted()


func f5_street_shrine_encounter_and_curse_bargain_flow(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	if not h.assert_true(GameState.has_method("roll_shrine_offers") and GameState.has_method("roll_curse_choices"), "GameState must implement Shrine offer & Curse choice rollers"):
		await h.cleanup_mounted()
		return

	var shrine := arena._spawn_prop("street_shrine", arena.player.position + Vector2(10, 0))
	await h.step_frames(2)
	h.assert_false(arena._shrine_open, "Overlapping street_shrine must not auto-hijack before pressing interact")
	await h.tap_action(&"interact", 1)
	await h.step_frames(2)
	h.assert_true(arena._shrine_open and arena._shrine_modal.visible, "Pressing interact near street_shrine opens StreetShrineModal")

	await h.step_seconds(0.30) # clear _open_guard
	var coins_before := GameState.quiet_coins
	h.assert_true(await h.click_control_by_text(arena._shrine_modal, "血契遗物祭坛"), "Pick Curse Bargain offer in StreetShrineModal")
	await h.step_frames(3)

	h.assert_true(arena._draft_open and arena._shrine_draft_active, "Curse Bargain opens DraftModal in shrine mode")
	h.assert_gt(GameState.quiet_coins, coins_before, "Curse Bargain awards +25 coins")
	await h.step_seconds(0.46)
	h.assert_true(await h.click_button_by_text(arena._draft_modal, "就选这个"), "Pick a Curse Relic from Shrine Draft")
	await h.step_frames(3)
	h.assert_false(arena._draft_open, "Shrine draft closes after picking Curse Relic")
	h.assert_false(shrine.uses_left > 0, "Consumed shrine has uses_left == 0")
	await h.cleanup_mounted()


# ==============================================================================
# F6: Enemies, Bosses, Towers & Props
# ==============================================================================

func f6_eleven_enemy_types_elite_and_fodder(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var types := ["alarm", "scooter", "megaphone", "drill", "speaker", "traffic", "coffee", "barrier", "dancer_speaker", "drone", "sprinkler"]

	for et in types:
		var e := arena._spawn_enemy(et, arena.player.position + Vector2(360, 0), 1.5, false)
		h.assert_true(is_instance_valid(e) and e.hp > 0.0, "Enemy '%s' spawns cleanly" % et)

	# Elite vs Fodder scaling
	var e_norm := arena._spawn_enemy("drill", arena.player.position + Vector2(500, 0), 1.0, false, "", false)
	var e_elite := arena._spawn_enemy("drill", arena.player.position + Vector2(540, 0), 1.0, true, "", false)
	var e_fodder := arena._spawn_enemy("alarm", arena.player.position + Vector2(580, 0), 1.0, false, "", true)
	h.assert_gt(e_elite.max_hp, e_norm.max_hp * 3.0, "Elite HP multiplier ~3.8x")
	h.assert_true(e_fodder.is_fodder and e_fodder.xp_drop < 4.0, "Fodder modifier reduces XP/noise")

	# Barrier frontal 65% DR vs flank
	var bar := arena._spawn_enemy("barrier", arena.player.position + Vector2(300, 0), 1.0, false)
	bar.shield_front_dir = Vector2.LEFT
	bar._facing = -1.0
	bar.hp = 1000.0
	arena._damage_enemy(bar, 100.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0) # hit from left (front)
	var dmg_front := 1000.0 - bar.hp
	bar.hp = 1000.0
	arena._damage_enemy(bar, 100.0, Vector2.LEFT, 0.0, false, 0.0, 0.0) # hit from right (behind)
	var dmg_back := 1000.0 - bar.hp
	h.assert_lt(dmg_front, dmg_back * 0.5, "Barrier must enforce frontal 65% DR compared to back hit")

	# Sprinkler death lowers city_db by 8
	var spr := arena._spawn_enemy("sprinkler", arena.player.position + Vector2(400, 0), 1.0, false)
	arena.city_db = 75.0
	arena._damage_enemy(spr, 99999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0)
	h.assert_le(arena.city_db, 66.5, "Killing sprinkler lowers city_db by >= 8")

	# Dancer speaker tether stuns allies on death (isolated spot so tethered ally is deterministic)
	var ally := arena._spawn_enemy("alarm", arena.player.position + Vector2(2000, 40), 1.0, false)
	var dancer := arena._spawn_enemy("dancer_speaker", arena.player.position + Vector2(2000, 0), 1.0, false)
	arena.update_dancer_tethers(dancer)
	h.assert_gt(dancer.tether_targets.size(), 0, "Dancer tethers nearby allies")
	arena._damage_enemy(dancer, 99999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0)
	h.assert_gt(ally.stun_timer, 0.5, "Killing dancer_speaker stuns tethered allies")

	await h.step_frames(4)
	await h.cleanup_mounted()


func f6_six_tower_profiles_and_three_shield_break_paths(h: E2EHarnessClass) -> void:
	h.assert_eq(DataCatalog.TOWER_PROFILES.size(), 6, "Must have 6 Tower Profiles")
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# Path 1: Vehicle kick breaks shield (35% max HP blast)
	var t1 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(220, 0), 1.0)
	var bike := arena._spawn_prop("bike", arena.player.position + Vector2(90, 0))
	arena._launch_vehicle_prop(bike, Vector2.RIGHT, 1.0)
	await h.step_seconds(0.35)
	h.assert_false(t1.shield_active, "Path 1: Sliding vehicle breaks Noise Tower shield")

	# Path 2: city_db <= 50 within 540px breaks shield
	var t2 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(300, 0), 1.0)
	arena.city_db = 42.0
	arena._silence_reward_cd = 0.0
	arena._db_scan_timer = 0.0
	GameState.elapsed_time = 10.0
	await h.step_seconds(0.15)
	h.assert_false(t2.shield_active, "Path 2: city_db <= 50 within 540px breaks Noise Tower shield")

	# Path 3: Killing guarded_tower Elite breaks shield
	var t3 := arena._spawn_prop("noise_tower", arena.player.position + Vector2(450, 0), 1.0)
	var guard := arena._spawn_enemy("drill", t3.position + Vector2(60, 0), 1.0, true)
	guard.guarded_tower = t3
	arena._damage_enemy(guard, 99999.0, Vector2.RIGHT, 0.0, false, 0.0, 0.0)
	h.assert_false(t3.shield_active, "Path 3: Killing guarded_tower Elite breaks Noise Tower shield")
	await h.cleanup_mounted()


func f6_mid_bosses_roller_and_crane_and_boss_swarm_suppression(h: E2EHarnessClass) -> void:
	for i in range(2):
		var ctx := await _launch_arena(h, "shiba", "normal")
		var arena: BattleArena = ctx["arena"]
		SaveManager.records["runs_played"] = i
		arena._spawn_mid_boss(arena.player.position + Vector2(300, 0))
		var mb := arena._mid_boss_ref
		h.assert_true(is_instance_valid(mb), "Mid-Boss spawns cleanly for runs_played=%d" % i)
		h.assert_eq(mb.enemy_type, "boss_roller" if i == 0 else "boss_crane", "Mid-Boss alternates boss_roller and boss_crane")
		h.assert_true(arena.is_boss_encounter_active() and arena.is_swarm_suppressed(), "Active Mid-Boss suppresses SwarmDirector")

		# Verify SwarmDirector spawns 0 regular packs/surges while Boss active
		arena.swarm_director.spawn_timer = 0.01
		arena.swarm_director.surge_timer = 0.01
		var cnt_before := arena._enemies.size()
		await h.step_seconds(0.25)
		h.assert_le(arena._enemies.size(), cnt_before, "SwarmDirector must not spawn regular packs/surges during Mid-Boss")

		# Trigger Phase 2 & step
		mb.hp = mb.max_hp * 0.45
		mb.boss_phase2 = true
		arena.on_boss_enter_phase2(mb)
		await h.step_seconds(0.25)
	await h.cleanup_mounted()


func f6_final_bosses_boombox_and_subway_no_crash(h: E2EHarnessClass) -> void:
	for run_idx in [0, 1]:
		var ctx := await _launch_arena(h, "shiba", "normal")
		var arena: BattleArena = ctx["arena"]
		SaveManager.records["runs_played"] = run_idx
		arena._spawn_final_boss()
		h.assert_true(arena._boss_spawned and is_instance_valid(arena._boss_ref), "Final Boss spawns cleanly without SaveManager.total_runs crash")
		h.assert_eq(arena._boss_ref.enemy_type, "boss_boombox" if run_idx == 0 else "boss_subway", "Final Boss alternates boss_boombox and boss_subway")
		h.assert_true(arena.is_swarm_suppressed(), "Final Boss suppresses SwarmDirector")
		arena._boss_ref.hp = arena._boss_ref.max_hp * 0.45
		arena._boss_ref.boss_phase2 = true
		arena.on_boss_enter_phase2(arena._boss_ref)
		await h.step_seconds(0.2)
	await h.cleanup_mounted()


func f6_swarm_events_randomization_and_biome_transitions(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# Verify randomized street event bag (not strictly fixed 0,1,2,3) and includes event 4 (street_shrine)
	var seq: Array[int] = []
	for _i in range(5):
		seq.append(arena.swarm_director._next_event_kind())
	h.assert_true(4 in seq, "5-bag street events include Risk Shrine (4)")
	var saw_diff := false
	for idx in range(5):
		if seq[idx] != idx:
			saw_diff = true
	var seq2: Array[int] = []
	for _j in range(5):
		seq2.append(arena.swarm_director._next_event_kind())
	h.assert_true(saw_diff or seq != seq2, "Street event order is randomized rather than strictly fixed 0..3")

	# Verify biome transitions at 1650px and 3250px
	h.assert_eq(arena._current_spatial_biome, 0, "Starts in Biome 0")
	arena.player.position = Vector2(1700.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 1, "Crossing 1650px transitions to Biome 1 (Commercial)")
	arena.player.position = Vector2(3300.0, 0.0)
	await h.step_frames(2)
	h.assert_eq(arena._current_spatial_biome, 2, "Crossing 3250px transitions to Biome 2 (Greenway)")
	await h.cleanup_mounted()


func f6_ten_props_mechanics_and_b06_safe_iteration(h: E2EHarnessClass) -> void:
	seed(20261124)
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	arena.player.hp = arena.player.max_hp - 30.0
	arena.city_db = 80.0

	# 1. Boba buff + heal
	var boba := arena._spawn_prop("boba", arena.player.position + Vector2(5, 0))
	await h.step_frames(2)
	h.assert_true((not is_instance_valid(boba) or boba.destroyed) and arena.player.boba_buff_timer > 0.0, "Boba prop heals and activates boba_buff_timer")

	# 2. Hydrant lowers dB and grants speed buff
	var hyd := arena._spawn_prop("hydrant", arena.player.position + Vector2(80, 0))
	arena._hit_prop(hyd, 9999.0, Vector2.RIGHT)
	h.assert_true((not is_instance_valid(hyd) or hyd.destroyed) and arena.player.hydrant_buff_timer > 0.0, "Hydrant breaks and activates hydrant_buff_timer")
	h.assert_lt(arena.city_db, 70.0, "Hydrant break lowers city_db")

	# 3. Cherry tree charms & lowers dB
	var tree := arena._spawn_prop("cherry_tree", arena.player.position + Vector2(140, 0))
	var db_pre := arena.city_db
	arena._hit_prop(tree, 50.0, Vector2.RIGHT)
	h.assert_lt(arena.city_db, db_pre - 20.0, "Cherry tree petals lower city_db by 24")

	# 4. Spring launches player airborne (clear any prior hitstop first)
	await h.step_seconds(0.08)
	var _spr := arena._spawn_prop("spring", arena.player.position + Vector2(2, 0))
	await h.step_frames(3)
	h.assert_gt(arena.player.spring_air_timer, 0.0, "Spring launches player into spring_air_timer")
	arena.player.spring_air_timer = 0.0

	# 5. Onsen heals, shields, damages nearby foes & lowers dB
	var onsen_e := arena._spawn_enemy("drill", arena.player.position + Vector2(40, 0), 1.0, false)
	onsen_e.hp = 500.0
	onsen_e.move_speed = 0.0
	onsen_e.contact_damage = 0.0
	arena.player.hp = arena.player.max_hp - 25.0
	arena.player.shield = 0.0
	arena.city_db = 75.0
	var hp_on0 := arena.player.hp
	var db_on0 := arena.city_db
	var onsen := arena._spawn_prop("onsen", arena.player.position)
	await h.step_seconds(0.45)
	h.assert_true(arena.player.in_onsen, "Onsen sets player.in_onsen when standing inside")
	h.assert_gt(arena.player.hp, hp_on0, "Onsen heals player")
	h.assert_gt(arena.player.shield, 0.0, "Onsen grants shield")
	h.assert_lt(onsen_e.hp, 500.0, "Onsen damages enemies inside pool")
	h.assert_lt(arena.city_db, db_on0, "Onsen lowers city_db")
	onsen.destroyed = true
	onsen_e.dead = true
	for proj in arena._projectiles:
		if is_instance_valid(proj):
			arena._release_projectile(proj)
	arena._projectiles.clear()
	GameState.buddies.clear()
	arena._sync_buddies_from_state()
	var planter_pos := arena.player.position + Vector2(500, 0)
	for existing_pr in arena._props:
		if is_instance_valid(existing_pr) and existing_pr.prop_type == "planter" and existing_pr.position.distance_to(planter_pos) < 160.0:
			existing_pr.destroyed = true
	await h.step_frames(1)

	# 6. Planter pushes player & regular enemies out cleanly (navigable cover)
	var planter := arena._spawn_prop("planter", planter_pos)
	var pl_foe := arena._spawn_enemy("drill", planter.position + Vector2(8, 0), 1.0, false)
	pl_foe.hp = 5000.0
	pl_foe.max_hp = 5000.0
	pl_foe.move_speed = 0.0
	pl_foe.contact_damage = 0.0
	pl_foe.knockback_vel = Vector2.ZERO
	arena.player.position = planter.position + Vector2(6, 0)
	await h.step_frames(2)
	h.assert_ge(arena.player.position.distance_to(planter.position), arena.player.radius + planter.radius - 2.5, "Planter pushes player outside collision radius")
	h.assert_true(is_instance_valid(pl_foe), "Planter test enemy survives collision push")
	if is_instance_valid(pl_foe):
		h.assert_ge(pl_foe.position.distance_to(planter.position), pl_foe.radius + planter.radius - 2.5, "Planter pushes enemies outside collision radius")
		pl_foe.dead = true
	planter.destroyed = true
	await h.step_frames(1)

	# 7. Bike bowling slide destroys box cleanly
	var bike_box := arena._spawn_prop("box", arena.player.position + Vector2(110, 0))
	var bike := arena._spawn_prop("bike", arena.player.position + Vector2(40, 0))
	arena._launch_vehicle_prop(bike, Vector2.RIGHT, 1.0)
	await h.step_seconds(0.30)
	h.assert_true(not is_instance_valid(bike_box) or bike_box.destroyed, "Sliding bike destroys target box")

	# 8-10. Taxi + Box + Noise Tower simultaneous destruction (B06)
	var tower := arena._spawn_prop("noise_tower", arena.player.position + Vector2(220, 0))
	tower.shield_active = false
	tower.hp = 10.0
	var box := arena._spawn_prop("box", arena.player.position + Vector2(120, 0))
	var taxi := arena._spawn_prop("taxi", arena.player.position + Vector2(90, 0))
	arena._launch_vehicle_prop(taxi, Vector2.RIGHT, 2.0)
	await h.step_seconds(0.45)
	h.assert_true((not is_instance_valid(tower) or tower.destroyed) and (not is_instance_valid(box) or box.destroyed), "Simultaneous prop destruction resolves safely (B06)")
	await h.cleanup_mounted()


# ==============================================================================
# F7: City dB, Rage, XP, Draft & Street Shop
# ==============================================================================

func f7_logarithmic_db_alarm_and_quiet_breakthrough(h: E2EHarnessClass) -> void:
	h.assert_near(BalanceConfig.compute_target_db(0.0), 42.0, 0.01, "Target dB at 0 noise is 42.0")
	var db_mid := BalanceConfig.compute_target_db(22.0)
	var db_high := BalanceConfig.compute_target_db(120.0)
	h.assert_gt(db_mid, 60.0, "Moderate noise raises target dB logarithmically")
	h.assert_lt(db_high, 115.0, "High noise stays logarithmically bounded below 120")

	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# Alarm >= 80 grants rage over time
	arena.city_db = 85.0
	h.assert_true(arena.is_db_alarm_active(), "city_db >= 80 activates Alarm")
	var rage_pre := arena.player.rage
	arena._db_scan_timer = 0.0
	await h.step_seconds(0.2)
	h.assert_gt(arena.player.rage, rage_pre, "Alarm (>= 80 dB) generates passive Rage")

	# Quiet Breakthrough <= 50 breaks tower within 540px and rewards heal + big_bubble on 14s CD
	var t := arena._spawn_prop("noise_tower", arena.player.position + Vector2(400, 0), 1.0)
	arena.city_db = 44.0
	GameState.elapsed_time = 12.0
	arena._silence_reward_cd = 0.0
	arena._db_scan_timer = 0.0
	arena.player.hp = arena.player.max_hp - 25.0
	var hp_pre := arena.player.hp
	await h.step_seconds(0.2)
	h.assert_false(t.shield_active, "Quiet Breakthrough breaks tower shield <= 540px")
	h.assert_gt(arena.player.hp, hp_pre, "Quiet Breakthrough heals player")
	h.assert_near(arena._silence_reward_cd, BalanceConfig.SILENCE_REWARD_COOLDOWN, 0.5, "Quiet Breakthrough enters 14s cooldown")
	await h.cleanup_mounted()


func f7_xp_leveling_evo_queue_draft_reroll_banish_and_grace(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]

	# Level 2 & 3 queue normal drafts; Level 4 queues pending_evo_drafts
	GameState.add_xp(BalanceConfig.get_xp_for_level(1))
	h.assert_eq(GameState.level, 2, "Exact XP reaches Lv.2")
	h.assert_eq(GameState.pending_drafts, 1, "Lv.2 queues 1 pending_drafts")
	GameState.pending_drafts = 0
	GameState.add_xp(BalanceConfig.get_xp_for_level(2) + BalanceConfig.get_xp_for_level(3))
	h.assert_eq(GameState.level, 4, "XP reaches Lv.4")
	h.assert_eq(GameState.pending_evo_drafts, 1, "Lv.4 queues pending_evo_drafts")
	GameState.pending_evo_drafts = 0

	# Open normal draft, wait guard, reroll and banish
	GameState.pending_drafts = 1
	arena._draft_grace_timer = 0.0
	await h.step_frames(2)
	h.assert_true(arena._draft_open, "Pending draft opens DraftModal")
	await h.step_seconds(0.46)

	var r_before := GameState.draft_rerolls
	h.assert_true(await h.click_button_by_text(arena._draft_modal, "换一批成长卡"), "Click Reroll in DraftModal")
	await h.step_frames(2)
	h.assert_eq(GameState.draft_rerolls, r_before - 1, "Reroll decrements draft_rerolls")

	await h.step_seconds(0.16)
	var b_before := GameState.draft_banishes
	var ban_btn := h.find_button_by_text(arena._draft_modal, "禁", false)
	h.assert_ne(ban_btn, null, "Banish button must be visible on DraftModal")
	h.assert_true(await h.click_button_by_text(arena._draft_modal, "禁"), "Click Banish on a card")
	await h.step_frames(2)
	h.assert_eq(GameState.draft_banishes, b_before - 1, "Banish decrements draft_banishes")

	await h.step_seconds(0.16)
	h.assert_true(await h.click_button_by_text(arena._draft_modal, "就选这个"), "Pick a card from DraftModal")
	await h.step_frames(2)
	h.assert_false(arena._draft_open, "DraftModal closes after pick")
	h.assert_near(arena._draft_grace_timer, BalanceConfig.DRAFT_GRACE_SECONDS, 0.2, "Picking draft starts DRAFT_GRACE_SECONDS (4.5s)")
	await h.cleanup_mounted()


func f7_street_shop_four_slots_reroll_and_lock_dedup_b09(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	GameState.quiet_coins = 200
	arena._open_street_shop(1, false)
	await h.step_seconds(0.30)

	var inv: Array = arena._shop_modal.get_inventory()
	h.assert_eq(inv.size(), 4, "Street Shop offers 4 slots (A-D)")
	var seen := {}
	for it in inv:
		var sid := String(it["id"])
		h.assert_false(seen.has(sid), "Initial shop slots have no duplicate IDs")
		seen[sid] = true

	# Lock Slot C and Slot D
	inv[2]["locked"] = true
	inv[3]["locked"] = true
	var locked_c := String(inv[2]["id"])
	var locked_d := String(inv[3]["id"])

	# Reroll and verify locked preserved + zero duplicates + cost scaled
	var cost_before := arena._shop_modal._reroll_cost
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "刷新货架"), "Click Shop Reroll")
	await h.step_frames(2)
	var inv2: Array = arena._shop_modal.get_inventory()
	h.assert_eq(inv2.size(), 4, "Rerolled shop still has 4 slots")
	h.assert_gt(arena._shop_modal._reroll_cost, cost_before, "Shop reroll cost scales up")
	var seen2 := {}
	for it in inv2:
		var sid := String(it["id"])
		h.assert_false(seen2.has(sid), "B09: Locked + rerolled shop slots must have 0 duplicate IDs (%s)" % sid)
		seen2[sid] = true
	h.assert_true(seen2.has(locked_c) and seen2.has(locked_d), "Locked items from Slots C & D carry over")
	await h.cleanup_mounted()


func f7_supply_van_reentry_and_coin_auto_collect(h: E2EHarnessClass) -> void:
	var ctx := await _launch_arena(h, "shiba", "normal")
	var arena: BattleArena = ctx["arena"]
	var van := arena._spawn_prop("supply_van", arena.player.position + Vector2(10, 0))
	arena._spawn_pickup("coin", arena.player.position + Vector2(200, 0), 10, 0.0, 0.0)
	await h.step_frames(2)
	h.assert_false(arena._shop_open, "Overlapping supply_van waits for safe interact key")
	await h.tap_action(&"interact", 1)
	await h.step_frames(2)

	h.assert_true(arena._shop_open, "Pressing interact near supply_van opens StreetShopModal")
	h.assert_ge(GameState.quiet_coins, 10, "Nearby coins within 450px auto-collect before shop opens")
	var first_ids := []
	for it in arena._shop_modal.get_inventory():
		first_ids.append(String(it["id"]))

	await h.step_seconds(0.30)
	h.assert_true(await h.click_button_by_text(arena._shop_modal, "继续出城狂飙"), "Close shop with unsold items")
	await h.step_frames(2)
	h.assert_false(arena._shop_open, "Shop closed cleanly")
	h.assert_near(van.action_cooldown, 3.5, 0.2, "Closing shop with unsold items sets 3.5s re-entry cooldown")

	# Re-enter after cooldown -> inventory preserved without free reroll
	van.action_cooldown = 0.0
	await h.step_frames(2)
	await h.tap_action(&"interact", 1)
	await h.step_frames(2)
	h.assert_true(arena._shop_open, "Re-entering same van after cooldown opens shop")
	var second_ids := []
	for it in arena._shop_modal.get_inventory():
		second_ids.append(String(it["id"]))
	h.assert_eq(second_ids, first_ids, "Re-entering same van preserves unsold inventory without free reroll")
	await h.cleanup_mounted()


func f7_quiet_coins_to_sunflower_conversion(h: E2EHarnessClass) -> void:
	var sf0 := SaveManager.sunflowers
	var r1 := SaveManager.record_run_result({
		"is_victory": true, "animal_id": "shiba", "game_mode": "normal",
		"kills": 20, "towers": 6, "quiet_coins": 25,
	})
	h.assert_eq(int(r1.get("coin_sunflower_bonus", -1)), 5, "25 unspent quiet_coins converts to 5 bonus Sunflowers")
	h.assert_gt(SaveManager.sunflowers, sf0 + 4, "Sunflowers include coin_sunflower_bonus")

	var r2 := SaveManager.record_run_result({
		"is_victory": false, "animal_id": "cat", "game_mode": "normal",
		"kills": 10, "towers": 1, "quiet_coins": 15,
	})
	h.assert_eq(int(r2.get("coin_sunflower_bonus", -1)), 3, "15 unspent quiet_coins converts to 3 bonus Sunflowers on defeat too")
	await h.cleanup_mounted()
