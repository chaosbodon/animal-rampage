class_name SwarmDirector
extends RefCounted

# ==============================================================================
# 3-ACT ESCALATING SWARM DIRECTOR (90-115 ENEMY FODDER + TACTICAL MIX!)
# Decoupled from BattleArena for clean pacing, biome ecology & street events.
# ==============================================================================

var spawn_timer: float = 0.25
var surge_timer: float = BalanceConfig.SURGE_INTERVAL
var street_event_timer: float = 28.0
var street_event_idx: int = 0
var _event_bag: Array[int] = []
var _last_event_kind: int = -1
var active_event_marker: Dictionary = {} # {pos, label, timer, col}


func reset() -> void:
	spawn_timer = 0.25
	surge_timer = BalanceConfig.SURGE_INTERVAL
	street_event_timer = 28.0
	street_event_idx = 0
	_event_bag.clear()
	_last_event_kind = -1
	active_event_marker.clear()


func on_boss_ended() -> void:
	spawn_timer = maxf(spawn_timer, 1.5)
	surge_timer = maxf(surge_timer, 8.0)


func get_difficulty() -> float:
	var combined := GameState.get_combined_difficulty_mults()
	var base := 1.0 + GameState.elapsed_time * 0.009 + float(GameState.towers_smashed) * 0.24 + float(maxi(0, GameState.level - 1)) * 0.08 + float(GameState.endless_loops) * 0.60
	return base * float(combined["enemy_hp_mult"])


func get_available_enemy_types(biome: int) -> Array:
	var t := GameState.elapsed_time
	if biome == 0 and t < 24.0:
		return ["alarm", "alarm", "scooter", "megaphone"]
	elif biome == 0:
		# Act 1 Residential: classic street noise + Construction Barrier + Morning Sprinkler!
		return ["alarm", "alarm", "scooter", "megaphone", "drill", "barrier", "sprinkler"]
	elif biome == 1:
		# Act 2 Commercial Avenue: Neon Drones + Square-Dance Lead Speakers + Traffic + Coffee!
		return ["alarm", "scooter", "megaphone", "drill", "barrier", "dancer_speaker", "drone", "traffic", "coffee"]
	else:
		# Act 3 Cherry Greenway: Full tactical orchestra!
		return ["alarm", "scooter", "megaphone", "drill", "barrier", "speaker", "dancer_speaker", "drone", "sprinkler", "traffic", "coffee"]


func step(delta: float, arena: BattleArena) -> void:
	var t := GameState.elapsed_time
	var max_enemies := clampi(
		int(float(BalanceConfig.BASE_MAX_ENEMIES) + t * 0.28 + float(GameState.towers_smashed) * 9.0),
		BalanceConfig.BASE_MAX_ENEMIES,
		BalanceConfig.CAP_MAX_ENEMIES
	)

	if not arena.is_swarm_suppressed():
		spawn_timer -= delta
		if spawn_timer <= 0.0 and arena._enemies.size() < max_enemies:
			var interval := clampf(0.92 - t * 0.0022, 0.34, 0.92)
			spawn_timer = interval
			var batch := clampi(int(5 + t * 0.032 + float(GameState.towers_smashed)), 5, 11)
			var elite_chance := 0.09 + float(GameState.get_ascension_data().get("elite_bonus", 0.0))
			var spawn_elite := (t > 24.0 and randf() < elite_chance)
			spawn_pack_around_player(arena, mini(batch, max_enemies - arena._enemies.size()), spawn_elite)

		surge_timer -= delta
		if surge_timer <= 0.0:
			surge_timer = BalanceConfig.SURGE_INTERVAL
			trigger_swarm_surge(arena)

		street_event_timer -= delta
		if street_event_timer <= 0.0:
			street_event_timer = 36.0
			trigger_dynamic_street_event(arena)

	if not active_event_marker.is_empty():
		active_event_marker["timer"] = float(active_event_marker["timer"]) - delta
		if float(active_event_marker["timer"]) <= 0.0 or arena.player.position.distance_squared_to(active_event_marker["pos"]) < 67600.0:
			active_event_marker.clear()


func spawn_pack_around_player(arena: BattleArena, count: int, include_elite: bool) -> void:
	var types := get_available_enemy_types(arena._current_spatial_biome)
	var diff := get_difficulty()
	var cluster_angle := randf() * TAU
	for i in range(count):
		var a := cluster_angle + randf_range(-0.72, 0.72)
		var dist := randf_range(790.0, 1020.0)
		var pos := arena.player.position + Vector2(cos(a), sin(a)) * dist
		var is_el := include_elite and (i == 0)
		# ~55% of pack are crisp fodder swarmers (alarm/scooter) for satisfying high-density cleaving!
		var is_fodder := (not is_el) and (i % 2 == 1 or randf() < 0.30)
		var etype: String
		if is_fodder:
			etype = "alarm" if randf() < 0.72 else "scooter"
		else:
			etype = String(types[randi() % types.size()])
		if is_el and etype == "alarm":
			etype = "coffee" if randf() < 0.5 else "drill"
		arena._spawn_enemy(etype, pos, diff, is_el, "", is_fodder)


func trigger_swarm_surge(arena: BattleArena) -> void:
	AudioSynth.play("boss_boom", -6.0, 1.15)
	arena.add_shake(7.0)
	arena.vfx.spawn_text(arena.player.position + Vector2(0, -82), I18n.t("🚨 城市噪音大潮包围来袭！👑 精英出没！", "🚨 City Noise Surge! 👑 Elites Incoming!"), Color("#FF5964"), 21, 1.8, true)
	var types := get_available_enemy_types(arena._current_spatial_biome)
	var diff := get_difficulty()
	var ring_count := clampi(18 + GameState.towers_smashed * 3, 18, 28)
	for i in range(ring_count):
		if arena._enemies.size() >= BalanceConfig.CAP_MAX_ENEMIES + 10:
			break
		var a := float(i) / float(ring_count) * TAU
		var pos := arena.player.position + Vector2(cos(a), sin(a)) * 870.0
		var is_el := (i == 0 or i == ring_count / 2)
		var is_fodder := (not is_el) and (i % 3 != 0)
		var etype := "alarm" if is_fodder else String(types[i % types.size()])
		arena._spawn_enemy(etype, pos, diff, is_el, "", is_fodder)


func _next_event_kind() -> int:
	if _event_bag.is_empty():
		_event_bag = [0, 1, 2, 3, 4]
		_event_bag.shuffle()
		if _event_bag[0] == _last_event_kind:
			var swap_i := 1 + (randi() % (_event_bag.size() - 1))
			var tmp := _event_bag[0]
			_event_bag[0] = _event_bag[swap_i]
			_event_bag[swap_i] = tmp
	var k: int = _event_bag.pop_front()
	_last_event_kind = k
	return k


func trigger_dynamic_street_event(arena: BattleArena, forced_kind: int = -1) -> void:
	var ev_kind := forced_kind if forced_kind >= 0 else _next_event_kind()
	street_event_idx += 1
	var fwd := arena.player.last_move_dir.angle() + randf_range(-0.45, 0.45)
	var center := arena.player.position + Vector2(cos(fwd), sin(fwd)) * 520.0
	AudioSynth.play("silence_bonus", -5.0, 1.2)
	match ev_kind:
		0:
			for off in [Vector2(-48, -28), Vector2(48, -28), Vector2(-42, 34), Vector2(42, 34)]:
				arena._spawn_prop("box", center + off)
			arena._spawn_pickup("magnet", center, 0, 0.0, 0.0)
			for c in range(3):
				arena._spawn_pickup("coin", center + Vector2(randf_range(-40, 40), randf_range(-40, 40)), 6, 0.0, 0.0)
			arena.vfx.spawn_text(arena.player.position + Vector2(0, -82), I18n.t("🚚 街头事件：快递盲盒车抛锚！拆箱抢静音币与磁铁！", "🚚 Street Event: Delivery Van Spill! Smash boxes for Coins & Magnet!"), Color("#FFB703"), 20, 2.0, true)
			active_event_marker = {"pos": center, "label": I18n.t("🚚 盲盒车", "🚚 Loot Van"), "timer": 18.0, "col": Color("#FFB703")}
		1:
			for off in [Vector2(-56, 0), Vector2(56, 0), Vector2(0, -48)]:
				arena._spawn_prop("boba", center + off)
			arena._spawn_enemy("coffee", center, get_difficulty(), true)
			arena.vfx.spawn_text(arena.player.position + Vector2(0, -82), I18n.t("🧋 街头事件：网红奶茶试喝摊！击败精英咖啡怪畅饮超频！", "🧋 Street Event: Boba Tasting Stand! Beat the Coffee Elite to overclock!"), Color("#FF8FAB"), 20, 2.0, true)
			active_event_marker = {"pos": center, "label": I18n.t("🧋 奶茶摊", "🧋 Boba Stand"), "timer": 18.0, "col": Color("#FF8FAB")}
		2:
			var perp := Vector2(-sin(fwd), cos(fwd))
			for k in range(-2, 3):
				arena._spawn_prop("bike", center - Vector2(cos(fwd), sin(fwd)) * 120.0 + perp * (float(k) * 58.0))
			for k in range(12):
				arena._spawn_enemy("scooter", center + Vector2(cos(fwd), sin(fwd)) * 140.0 + perp * randf_range(-170.0, 170.0), get_difficulty(), false, "", true)
			arena.vfx.spawn_text(arena.player.position + Vector2(0, -82), I18n.t("🚲 街头事件：共享单车保龄球赛道！一脚踢飞整排电驴！", "🚲 Street Event: Bike Bowling Lane! Strike the whole scooter pack!"), Color("#7ED9B8"), 20, 2.0, true)
			active_event_marker = {"pos": center, "label": I18n.t("🚲 单车赛道", "🚲 Bike Lane"), "timer": 18.0, "col": Color("#7ED9B8")}
		3:
			arena._spawn_prop("cherry_tree", center + Vector2(-75, 0))
			arena._spawn_prop("cherry_tree", center + Vector2(75, 0))
			arena.lower_city_db(22.0)
			arena.vfx.spawn_breeze_leaves(arena.player.position, 24)
			arena.vfx.spawn_text(arena.player.position + Vector2(0, -82), I18n.t("🌸 街头事件：樱花飞舞静音潮！前方双树魅惑狂降分贝！", "🌸 Street Event: Sakura Quiet Bloom! Charm foes & drop city dB!"), Color("#FF8FAB"), 20, 2.0, true)
			active_event_marker = {"pos": center, "label": I18n.t("🌸 樱花林", "🌸 Sakura Grove"), "timer": 18.0, "col": Color("#FF8FAB")}
		_:
			arena._spawn_prop("street_shrine", center)
			arena._spawn_pickup("coin", center + Vector2(-46, 22), 6, 0.0, 0.0)
			arena._spawn_pickup("coin", center + Vector2(46, 22), 6, 0.0, 0.0)
			arena.vfx.spawn_ring(center, 18.0, 150.0, Color("#B983FF"), 7.0, 0.50, true)
			arena.vfx.spawn_text(arena.player.position + Vector2(0, -82), I18n.t("🔮 街头事件：神秘黑市神龛降临！用代价换取高风险遗物与厚礼！", "🔮 Street Event: Black-Market Shrine! Trade for Curse Relics & loot!"), Color("#B983FF"), 20, 2.1, true)
			active_event_marker = {"pos": center, "label": I18n.t("🔮 黑市神龛", "🔮 Street Shrine"), "timer": 22.0, "col": Color("#B983FF")}
