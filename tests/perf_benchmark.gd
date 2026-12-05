extends Node

const WARMUP_FRAMES := 30
const MEASURE_FRAMES := 300
const BENCH_SEED := 20261124

const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]


func _release_move_actions() -> void:
	for act in MOVE_ACTIONS:
		Input.action_release(act)


func _drive_circular_input(frame_idx: int) -> void:
	var ang := float(frame_idx) * 0.06
	var dir := Vector2(cos(ang), sin(ang))
	if dir.x >= 0.0:
		Input.action_press("move_right", dir.x)
		Input.action_release("move_left")
	else:
		Input.action_press("move_left", -dir.x)
		Input.action_release("move_right")
	if dir.y >= 0.0:
		Input.action_press("move_down", dir.y)
		Input.action_release("move_up")
	else:
		Input.action_press("move_up", -dir.y)
		Input.action_release("move_down")


func _ready() -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	var mode_str := "headless" if is_headless else "windowed_gl_compatibility"
	if not is_headless:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	# Settle autoloads & capture clean pre-arena baseline
	await get_tree().process_frame
	await get_tree().process_frame
	UITheme.clear_cache()
	ArtAssets.clear_cache()
	WorldGround.clear_cache()
	GameAtlas.clear_cache()
	await get_tree().process_frame

	var base_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var base_objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))

	# Fixed-seed high-load scenario
	seed(BENCH_SEED)
	GameState.start_new_run("hamster", "normal", 0, "default")
	GameState.unlock_evolution("evo_hamster_ricochet")
	GameState.unlock_evolution("evo_hamster_auto_ring")
	GameState.buddies.clear()
	GameState.buddies["fox"] = GameState.MAX_BUDDY_LEVEL
	GameState.buddies["frog"] = GameState.MAX_BUDDY_LEVEL
	GameState.buddies["bunny"] = GameState.MAX_BUDDY_LEVEL
	GameState.invalidate_cache()

	var arena := BattleArena.new()
	add_child(arena)

	# Prevent modal interruptions or player death during benchmark
	GameState.xp_to_next = 1e12
	arena.player.invuln_timer = 9999.0
	arena.player.hp = arena.player.max_hp

	# Count existing props & top up to 2 Noise Towers + 16 non-tower Props (0 supply_van)
	var tower_count := 0
	var non_tower_prop_count := 0
	for pr in arena._props:
		if is_instance_valid(pr) and not pr.destroyed:
			if pr.prop_type == "noise_tower":
				tower_count += 1
				pr.max_hp = 999999.0
				pr.hp = 999999.0
			elif pr.prop_type != "supply_van":
				non_tower_prop_count += 1

	while tower_count < 2:
		var ta := float(tower_count) * PI * 0.65 + 0.4
		var tpos := arena.player.position + Vector2(cos(ta), sin(ta)) * 520.0
		var tower := arena._spawn_prop("noise_tower", tpos, 1.0)
		tower.max_hp = 999999.0
		tower.hp = 999999.0
		tower_count += 1

	var extra_prop_types := ["bike", "taxi", "hydrant", "box"]
	var prop_idx := 0
	while non_tower_prop_count < 16:
		var pa := float(prop_idx) * 0.85
		var pdist := 240.0 + float(prop_idx % 4) * 70.0
		arena._spawn_prop(extra_prop_types[prop_idx % extra_prop_types.size()], arena.player.position + Vector2(cos(pa), sin(pa)) * pdist)
		non_tower_prop_count += 1
		prop_idx += 1

	# Top up non-boss enemies to 115 mixed tactical enemies + 1 boss_boombox in Phase 2
	var non_boss_count := 0
	for e in arena._enemies:
		if is_instance_valid(e) and not e.dead and not e.is_boss:
			e.max_hp = 600.0
			e.hp = 600.0
			non_boss_count += 1

	var enemy_types := ["alarm", "scooter", "megaphone", "drill", "barrier", "dancer_speaker", "drone", "sprinkler"]
	var ei := 0
	while non_boss_count < 115:
		var ea := float(ei) * 0.37
		var edist := 190.0 + float(ei % 7) * 42.0
		var epos := arena.player.position + Vector2(cos(ea), sin(ea)) * edist
		var spawned := arena._spawn_enemy(enemy_types[ei % enemy_types.size()], epos, 1.5, false, "", ei % 3 == 0)
		spawned.max_hp = 600.0
		spawned.hp = 600.0
		non_boss_count += 1
		ei += 1

	var boss := arena._spawn_enemy("boss_boombox", arena.player.position + Vector2(360.0, 0.0), 2.5, false, "Benchmark Boombox")
	boss.hp = boss.max_hp * 0.45
	arena._boss_spawned = true
	arena._boss_ref = boss

	# Spawn 55 pickups (45 bubble + 5 big_bubble + 5 coin)
	var pk_idx := 0
	for i in range(45):
		var a := float(pk_idx) * 0.41
		var d := 360.0 + float(pk_idx % 6) * 46.0
		arena._spawn_pickup("bubble", arena.player.position + Vector2(cos(a), sin(a)) * d, 0, 2.0, 0.0)
		pk_idx += 1
	for i in range(5):
		var a := float(pk_idx) * 0.41
		var d := 380.0 + float(pk_idx % 5) * 45.0
		arena._spawn_pickup("big_bubble", arena.player.position + Vector2(cos(a), sin(a)) * d, 0, 8.0, 0.0)
		pk_idx += 1
	for i in range(5):
		var a := float(pk_idx) * 0.41
		var d := 400.0 + float(pk_idx % 5) * 45.0
		arena._spawn_pickup("coin", arena.player.position + Vector2(cos(a), sin(a)) * d, 3, 0.0, 0.0)
		pk_idx += 1

	# Warmup loop (30 ticks)
	for f in range(WARMUP_FRAMES):
		_drive_circular_input(f)
		arena.player.invuln_timer = 9999.0
		arena.player.hp = arena.player.max_hp
		GameState.pending_drafts = 0
		GameState.pending_chest_drafts = 0
		GameState.pending_evo_drafts = 0
		if is_instance_valid(boss) and not boss.dead:
			boss.hp = clampf(boss.hp, boss.max_hp * 0.15, boss.max_hp * 0.45)
		if arena.player.skill_cooldown <= 0.0:
			arena.player.trigger_active_skill(arena)
		if arena.player.hamster_gatling_timer <= 0.0:
			arena.player.rage = arena.player.max_rage
			arena.player.ult_hard_cooldown = 0.0
			arena.player.trigger_ultimate(arena)
		await get_tree().process_frame

	# Measurement loop (300 ticks)
	var frame_ms: Array[float] = []
	frame_ms.resize(MEASURE_FRAMES)
	var cpu_ms: Array[float] = []
	cpu_ms.resize(MEASURE_FRAMES)
	var draw_calls_sum: float = 0.0
	var primitives_sum: float = 0.0
	var max_node_count: int = 0
	var max_orphan_nodes: int = 0
	var max_object_count: int = 0
	var max_static_mem: int = 0

	var prev_us := Time.get_ticks_usec()
	for f in range(MEASURE_FRAMES):
		_drive_circular_input(WARMUP_FRAMES + f)
		arena.player.invuln_timer = 9999.0
		arena.player.hp = arena.player.max_hp
		GameState.pending_drafts = 0
		GameState.pending_chest_drafts = 0
		GameState.pending_evo_drafts = 0
		if is_instance_valid(boss) and not boss.dead:
			boss.hp = clampf(boss.hp, boss.max_hp * 0.15, boss.max_hp * 0.45)
		if arena.player.skill_cooldown <= 0.0:
			arena.player.trigger_active_skill(arena)
		if arena.player.hamster_gatling_timer <= 0.0:
			arena.player.rage = arena.player.max_rage
			arena.player.ult_hard_cooldown = 0.0
			arena.player.trigger_ultimate(arena)

		await get_tree().process_frame
		var now_us := Time.get_ticks_usec()
		frame_ms[f] = float(now_us - prev_us) / 1000.0
		prev_us = now_us
		cpu_ms[f] = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0

		draw_calls_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		max_node_count = maxi(max_node_count, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		max_orphan_nodes = maxi(max_orphan_nodes, int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
		max_object_count = maxi(max_object_count, int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		max_static_mem = maxi(max_static_mem, int(Performance.get_monitor(Performance.MEMORY_STATIC)))

	var sorted: Array[float] = []
	sorted.assign(frame_ms)
	sorted.sort()
	var sum_ms := 0.0
	for v in frame_ms:
		sum_ms += v
	var avg_ms: float = sum_ms / float(MEASURE_FRAMES)
	var p50_ms: float = sorted[149]
	var p95_ms: float = sorted[284]
	var p99_ms: float = sorted[296]
	var max_ms: float = sorted[299]
	var avg_fps: float = 1000.0 / maxf(avg_ms, 0.001)
	var worst_1pct_ms: float = (sorted[297] + sorted[298] + sorted[299]) / 3.0
	var low_1pct_fps: float = 1000.0 / maxf(worst_1pct_ms, 0.001)

	# Teardown & post-free leak delta check
	_release_move_actions()
	AudioSynth.stop_all_sfx()
	arena.queue_free()
	for _t in range(5):
		await get_tree().process_frame
	UITheme.clear_cache()
	ArtAssets.clear_cache()
	WorldGround.clear_cache()
	GameAtlas.clear_cache()
	await get_tree().process_frame
	await get_tree().process_frame

	var post_free_node_delta := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - base_nodes
	var post_free_object_delta := int(Performance.get_monitor(Performance.OBJECT_COUNT)) - base_objects

	var result := {
		"mode": mode_str,
		"p50_ms": snappedf(p50_ms, 0.001),
		"p95_ms": snappedf(p95_ms, 0.001),
		"p99_ms": snappedf(p99_ms, 0.001),
		"max_ms": snappedf(max_ms, 0.001),
		"avg_fps": snappedf(avg_fps, 0.01),
		"low_1pct_fps": snappedf(low_1pct_fps, 0.01),
		"draw_calls": int(round(draw_calls_sum / float(MEASURE_FRAMES))),
		"primitives": int(round(primitives_sum / float(MEASURE_FRAMES))),
		"node_count": max_node_count,
		"orphan_nodes": max_orphan_nodes,
		"object_count": max_object_count,
		"static_mem_bytes": max_static_mem,
		"post_free_node_delta": post_free_node_delta,
		"post_free_object_delta": post_free_object_delta,
	}
	print("=== PerfBenchmark (%s) ===" % mode_str)
	print("PERF_BENCHMARK_JSON:" + JSON.stringify(result))
	get_tree().quit(0)
