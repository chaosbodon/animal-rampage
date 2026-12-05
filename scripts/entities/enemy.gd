class_name NoiseEnemy
extends Node2D

var enemy_type: String = "alarm"
var is_boss: bool = false
var is_mid_boss: bool = false
var is_elite: bool = false
var is_fodder: bool = false
var boss_title: String = ""
var hp: float = 34.0
var max_hp: float = 34.0
var move_speed: float = 140.0
var contact_damage: float = 12.0
var radius: float = 22.0
var xp_drop: float = 4.0
var noise_rate: float = 1.2

var knockback_vel: Vector2 = Vector2.ZERO
var stun_timer: float = 0.0
var slow_timer: float = 0.0
var speed_buff_timer: float = 0.0
var confused: bool = false
var dead: bool = false
var statuses: Dictionary = {} # Unified BD status effects: "shock", "mark", "soothe" -> {stacks, timer, hits}

var _time: float = 0.0
var _facing: float = 1.0
var _flash: float = 0.0
var _hit_jitter_timer: float = 0.0
var _hit_stall_timer: float = 0.0
var _hit_dir: Vector2 = Vector2.RIGHT
var _squash: Vector2 = Vector2.ONE
var _action_timer: float = 1.2
var _noise_note_timer: float = 2.0

var _drill_state: int = 0
var _drill_dir: Vector2 = Vector2.RIGHT
var _drill_timer: float = 0.0

# Milestone C1: Tactical Enemy & Multi-Boss States
var shield_front_dir: Vector2 = Vector2.RIGHT # For "barrier" frontal DR shield
var tether_targets: Array[NoiseEnemy] = []    # For "dancer_speaker" neon ally tethers
var tether_gens: Array[int] = []
var spawn_gen: int = 0
var laser_state: int = 0                      # For "drone" sniper sightline telegraph (0=idle, 1=aiming)
var laser_dir: Vector2 = Vector2.RIGHT
var laser_timer: float = 0.0
var boss_charge_state: int = 0                # For "boss_roller" & "boss_subway" dash lanes (0=normal, 1=telegraph, 2=charging)
var boss_charge_dir: Vector2 = Vector2.RIGHT
var boss_charge_timer: float = 0.0
var boss_charge_repeats: int = 0

var guarded_tower: Node = null # Elite Guardian linked to a Noise Tower's Sonic Shield!
var _boss_pattern: int = 0
var boss_phase2: bool = false
var _crane_rivet_tick: float = 0.0
var _gatling_cd: float = 0.0
var _gatling_streak: int = 0
var _gatling_decay_timer: float = 0.0


func release_to_pool() -> void:
	z_index = 0
	dead = true
	visible = false
	guarded_tower = null
	tether_targets.clear()
	tether_gens.clear()
	statuses.clear()


func setup(p_type: String, pos: Vector2, difficulty: float, p_elite: bool = false, p_boss_title: String = "", p_fodder: bool = false) -> void:
	spawn_gen += 1
	z_index = 0
	visible = true
	enemy_type = p_type
	position = pos
	is_boss = false
	is_mid_boss = false
	is_elite = p_elite
	is_fodder = p_fodder and (not p_elite) and (not p_type.begins_with("boss_"))
	boss_title = ""
	guarded_tower = null
	knockback_vel = Vector2.ZERO
	stun_timer = 0.0
	slow_timer = 0.0
	speed_buff_timer = 0.0
	confused = false
	_facing = 1.0
	_flash = 0.0
	_hit_jitter_timer = 0.0
	_hit_stall_timer = 0.0
	_hit_dir = Vector2.RIGHT
	_squash = Vector2.ONE
	_action_timer = 1.2
	_drill_state = 0
	_drill_dir = Vector2.RIGHT
	_drill_timer = 0.0
	shield_front_dir = Vector2.RIGHT
	tether_targets.clear()
	tether_gens.clear()
	laser_state = 0
	laser_dir = Vector2.RIGHT
	laser_timer = 0.0
	boss_charge_state = 0
	boss_charge_dir = Vector2.RIGHT
	boss_charge_timer = 0.0
	boss_charge_repeats = 0
	_boss_pattern = 0
	boss_phase2 = false
	_crane_rivet_tick = 0.0
	_gatling_cd = 0.0
	_gatling_streak = 0
	_gatling_decay_timer = 0.0
	_time = randf() * 5.0
	_noise_note_timer = randf_range(1.6, 3.6)
	dead = false

	match enemy_type:
		"alarm":
			max_hp = 34.0 * difficulty
			move_speed = 148.0 + difficulty * 10.0
			contact_damage = 11.0 + difficulty * 3.0
			radius = 21.0
			xp_drop = 2.0
			noise_rate = 0.75
		"scooter":
			max_hp = 42.0 * difficulty
			move_speed = 205.0 + difficulty * 14.0
			contact_damage = 13.0 + difficulty * 3.2
			radius = 24.0
			xp_drop = 2.8
			noise_rate = 1.35
			_action_timer = randf_range(1.5, 2.5)
		"megaphone":
			max_hp = 52.0 * difficulty
			move_speed = 118.0 + difficulty * 8.0
			contact_damage = 11.0 + difficulty * 3.2
			radius = 22.0
			xp_drop = 3.2
			noise_rate = 1.4
			_action_timer = randf_range(1.2, 2.1)
		"drill":
			max_hp = 72.0 * difficulty
			move_speed = 128.0 + difficulty * 9.0
			contact_damage = 16.0 + difficulty * 3.8
			radius = 25.0
			xp_drop = 4.0
			noise_rate = 1.5
			_action_timer = randf_range(1.4, 2.4)
		"speaker":
			max_hp = 78.0 * difficulty
			move_speed = 108.0 + difficulty * 7.0
			contact_damage = 12.0 + difficulty * 3.0
			radius = 25.0
			xp_drop = 4.5
			noise_rate = 2.6
			_action_timer = 0.85
		"traffic":
			max_hp = 86.0 * difficulty
			move_speed = 102.0 + difficulty * 7.0
			contact_damage = 14.0 + difficulty * 3.4
			radius = 26.0
			xp_drop = 4.5
			noise_rate = 1.3
			_action_timer = randf_range(1.9, 2.9)
		"coffee":
			max_hp = 135.0 * difficulty
			move_speed = 94.0 + difficulty * 6.0
			contact_damage = 17.0 + difficulty * 4.0
			radius = 30.0
			xp_drop = 5.5
			noise_rate = 1.2
		"barrier":
			max_hp = 128.0 * difficulty
			move_speed = 92.0 + difficulty * 6.5
			contact_damage = 16.0 + difficulty * 3.5
			radius = 28.0
			xp_drop = 5.0
			noise_rate = 1.15
		"dancer_speaker":
			max_hp = 92.0 * difficulty
			move_speed = 110.0 + difficulty * 7.0
			contact_damage = 13.0 + difficulty * 3.0
			radius = 26.0
			xp_drop = 5.2
			noise_rate = 2.8
			_action_timer = 0.75
		"drone":
			max_hp = 58.0 * difficulty
			move_speed = 172.0 + difficulty * 11.0
			contact_damage = 14.0 + difficulty * 3.2
			radius = 23.0
			xp_drop = 4.2
			noise_rate = 1.45
			_action_timer = randf_range(1.4, 2.2)
		"sprinkler":
			max_hp = 148.0 * difficulty
			move_speed = 98.0 + difficulty * 6.0
			contact_damage = 17.0 + difficulty * 3.6
			radius = 31.0
			xp_drop = 5.8
			noise_rate = 1.1
			_action_timer = 1.2
		"boss_boombox":
			is_boss = true
			boss_title = p_boss_title if p_boss_title != "" else I18n.t("📻 终极广场舞低音炮之王", "📻 King Boombox")
			max_hp = 1900.0 * difficulty
			move_speed = 136.0 + difficulty * 8.0
			contact_damage = 24.0 + difficulty * 5.0
			radius = 58.0
			xp_drop = 60.0
			noise_rate = 12.0
			_action_timer = 1.4
		"boss_roller":
			is_boss = true
			boss_title = p_boss_title if p_boss_title != "" else I18n.t("🚜 暴躁压路机工头", "🚜 Steamroller Foreman")
			max_hp = 1450.0 * difficulty
			move_speed = 128.0 + difficulty * 7.5
			contact_damage = 25.0 + difficulty * 5.0
			radius = 60.0
			xp_drop = 52.0
			noise_rate = 10.5
			_action_timer = 1.35
		"boss_crane":
			is_boss = true
			boss_title = p_boss_title if p_boss_title != "" else I18n.t("🏗️ 疯狂塔吊工长", "🏗️ Mad Crane Foreman")
			max_hp = 1520.0 * difficulty
			move_speed = 114.0 + difficulty * 7.0
			contact_damage = 23.0 + difficulty * 4.8
			radius = 60.0
			xp_drop = 54.0
			noise_rate = 10.5
			_action_timer = 1.35
		"boss_subway":
			is_boss = true
			boss_title = p_boss_title if p_boss_title != "" else I18n.t("🚇 早高峰地铁狂飙号", "🚇 Rush-Hour Express Subway")
			max_hp = 2050.0 * difficulty
			move_speed = 146.0 + difficulty * 8.5
			contact_damage = 26.0 + difficulty * 5.2
			radius = 62.0
			xp_drop = 65.0
			noise_rate = 13.0
			_action_timer = 1.30

	if is_elite and not is_boss:
		max_hp *= 3.8
		move_speed *= 1.18
		contact_damage *= 1.35
		radius *= 1.32
		xp_drop *= 3.0
		noise_rate *= 2.2
	elif is_fodder:
		# Lightweight horde fodder: crispy to cleave in large waves, compact hitbox & low noise!
		max_hp *= 0.62
		radius *= 0.84
		contact_damage *= 0.80
		xp_drop *= 0.60
		noise_rate *= 0.38

	hp = max_hp
	statuses.clear()


func apply_status(kind: String, add_stacks: int, dur: float) -> int:
	if dead:
		return 0
	var max_s := BalanceConfig.MAX_SHOCK_STACKS if kind == "shock" else 1
	var cur: Dictionary = statuses.get(kind, {"stacks": 0, "timer": 0.0, "hits": 0})
	cur["stacks"] = mini(max_s, int(cur["stacks"]) + add_stacks)
	cur["timer"] = maxf(float(cur["timer"]), dur)
	statuses[kind] = cur
	return int(cur["stacks"])


func has_status(kind: String) -> bool:
	return statuses.has(kind) and int(statuses[kind]["stacks"]) > 0


func get_status_stacks(kind: String) -> int:
	return int(statuses[kind]["stacks"]) if statuses.has(kind) else 0


func increment_mark_hit() -> int:
	if not statuses.has("mark"):
		return 0
	var cur: Dictionary = statuses["mark"]
	cur["hits"] = int(cur["hits"]) + 1
	statuses["mark"] = cur
	return int(cur["hits"])


func clear_status(kind: String) -> void:
	statuses.erase(kind)


func take_damage(amount: float, kb_dir: Vector2 = Vector2.ZERO, kb_force: float = 0.0, stun_sec: float = 0.0, slow_sec: float = 0.0) -> bool:
	if dead:
		return false
	hp -= amount
	_flash = 0.12
	_hit_jitter_timer = 0.085 if not is_boss else 0.065
	if not is_boss:
		_hit_stall_timer = maxf(_hit_stall_timer, 0.055)
	if kb_dir.length_squared() > 0.001:
		_hit_dir = kb_dir.normalized()
	_squash = Vector2(1.44, 0.60) if not is_boss else Vector2(1.22, 0.80)
	var resist := 0.18 if is_boss else (0.38 if is_elite else (0.45 if enemy_type in ["coffee", "traffic", "barrier", "sprinkler"] else 1.0))
	if kb_force > 0.0:
		knockback_vel += kb_dir.normalized() * kb_force * resist
	if stun_sec > 0.0:
		stun_timer = maxf(stun_timer, stun_sec * (0.4 if is_boss else (0.65 if is_elite else 1.0)))
	if slow_sec > 0.0:
		slow_timer = maxf(slow_timer, slow_sec)
	if hp <= 0.0:
		dead = true
		return true
	return false


const STATUS_KEYS := ["shock", "mark", "soothe"]

func step_enemy(delta: float, target_pos: Vector2, player_hidden: bool, arena: Node, db_alarm_mult: float = 1.0) -> void:
	if dead:
		return
	_time += delta
	if _squash != Vector2.ONE:
		_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
		if absf(_squash.x - 1.0) < 0.005 and absf(_squash.y - 1.0) < 0.005:
			_squash = Vector2.ONE
	if _flash > 0.0: _flash = maxf(0.0, _flash - delta)
	if _hit_jitter_timer > 0.0: _hit_jitter_timer = maxf(0.0, _hit_jitter_timer - delta)
	if _hit_stall_timer > 0.0: _hit_stall_timer = maxf(0.0, _hit_stall_timer - delta)
	if slow_timer > 0.0: slow_timer = maxf(0.0, slow_timer - delta)
	if stun_timer > 0.0: stun_timer = maxf(0.0, stun_timer - delta)
	if speed_buff_timer > 0.0: speed_buff_timer = maxf(0.0, speed_buff_timer - delta)
	if _gatling_cd > 0.0: _gatling_cd = maxf(0.0, _gatling_cd - delta)
	if _gatling_decay_timer > 0.0:
		_gatling_decay_timer -= delta
		if _gatling_decay_timer <= 0.0:
			_gatling_streak = 0
	if not statuses.is_empty():
		for sk in STATUS_KEYS:
			if statuses.has(sk):
				var sd: Dictionary = statuses[sk]
				sd["timer"] = float(sd["timer"]) - delta
				if float(sd["timer"]) <= 0.0:
					statuses.erase(sk)

	_noise_note_timer -= delta
	if _noise_note_timer <= 0.0:
		_noise_note_timer = randf_range(3.0, 5.4) if not is_boss else 0.75
		if position.distance_squared_to(target_pos) < 302500.0: # 550^2
			arena.spawn_enemy_note(position)

	if knockback_vel.length_squared() > 9.0:
		position += knockback_vel * delta
		knockback_vel *= pow(0.04, delta)

	confused = player_hidden
	var soothe_slow := 0.72 if has_status("soothe") else 1.0
	var spd_mult := (0.48 if slow_timer > 0.0 else 1.0) * (1.38 if speed_buff_timer > 0.0 else 1.0) * db_alarm_mult * soothe_slow
	var id_phase := float(get_instance_id() % 1000) * 0.01

	if stun_timer <= 0.0 and _hit_stall_timer <= 0.0:
		var to_target := target_pos - position
		var dist := to_target.length()
		var dir := to_target.normalized() if dist > 1.0 else Vector2.RIGHT
		if absf(dir.x) > 0.05:
			_facing = 1.0 if dir.x >= 0.0 else -1.0

		if confused:
			var wander := Vector2(cos(_time * 2.2 + id_phase), sin(_time * 1.9 + id_phase))
			position += wander * move_speed * 0.45 * spd_mult * delta
			_drill_state = 0
			laser_state = 0
			boss_charge_state = 0
			boss_charge_repeats = 0
		else:
			match enemy_type:
				"alarm", "coffee":
					position += dir * move_speed * spd_mult * delta
				"scooter":
					var perp := Vector2(-dir.y, dir.x)
					var weave := sin(_time * 5.6 + id_phase) * 0.58
					position += (dir + perp * weave).normalized() * move_speed * spd_mult * delta
					_action_timer -= delta
					if _action_timer <= 0.0 and dist < 340.0:
						_action_timer = randf_range(2.2, 3.2)
						_squash = Vector2(1.26, 0.78)
						if arena.has_method("trigger_scooter_honk"):
							arena.trigger_scooter_honk(position)
				"megaphone":
					if dist > 260.0:
						position += dir * move_speed * spd_mult * delta
					elif dist < 160.0:
						position -= dir * move_speed * 0.6 * spd_mult * delta
					_action_timer -= delta
					if _action_timer <= 0.0 and dist < 500.0:
						_action_timer = randf_range(1.8, 2.5)
						_squash = Vector2(1.34, 0.76)
						if arena.has_method("spawn_enemy_soundwave"):
							arena.spawn_enemy_soundwave(position + Vector2(_facing * 20, -2), dir, 290.0, contact_damage * 0.85, 12.0)
				"speaker":
					if dist > 220.0:
						position += dir * move_speed * spd_mult * delta
					elif dist < 140.0:
						position -= dir * move_speed * 0.5 * spd_mult * delta
					_action_timer -= delta
					if _action_timer <= 0.0:
						_action_timer = 0.85
						_squash = Vector2(1.24, 0.8)
						if arena.has_method("trigger_speaker_buff_pulse"):
							arena.trigger_speaker_buff_pulse(position, 175.0)
				"traffic":
					if dist > 280.0:
						position += dir * move_speed * spd_mult * delta
					elif dist < 180.0:
						position -= dir * move_speed * 0.5 * spd_mult * delta
					_action_timer -= delta
					if _action_timer <= 0.0 and dist < 480.0:
						_action_timer = randf_range(2.7, 3.6)
						_squash = Vector2(0.82, 1.26)
						if arena.has_method("spawn_enemy_floor_hazard"):
							arena.spawn_enemy_floor_hazard(
								target_pos + Vector2(randf_range(-32, 32), randf_range(-32, 32)),
								74.0, 1.05, contact_damage * 0.95, I18n.t("🚫 红灯停!", "🚫 Red Light!"), Color("#FF5964")
							)
				"drill":
					_step_drill(delta, dir, dist, spd_mult)
				"barrier":
					# Steadily advances with weighty shield turn inertia so flanking feels genuinely rewarding!
					shield_front_dir = shield_front_dir.lerp(dir, minf(1.0, delta * 1.65)).normalized()
					if shield_front_dir.length_squared() < 0.01:
						shield_front_dir = dir
					position += dir * move_speed * spd_mult * delta
				"dancer_speaker":
					if dist > 235.0:
						position += dir * move_speed * spd_mult * delta
					elif dist < 150.0:
						position -= dir * move_speed * 0.55 * spd_mult * delta
					_action_timer -= delta
					if _action_timer <= 0.0:
						_action_timer = 0.65
						_squash = Vector2(1.22, 0.80)
						if arena.has_method("update_dancer_tethers"):
							arena.update_dancer_tethers(self)
				"drone":
					_step_drone(delta, target_pos, dir, dist, spd_mult, arena)
				"sprinkler":
					var lane_w := sin(_time * 1.8 + id_phase) * 0.25
					var perp_s := Vector2(-dir.y, dir.x)
					position += (dir + perp_s * lane_w).normalized() * move_speed * spd_mult * delta
					_action_timer -= delta
					if _action_timer <= 0.0 and dist < 440.0:
						_action_timer = 1.45
						_squash = Vector2(1.18, 0.84)
						if arena.has_method("spawn_enemy_soundwave"):
							arena.spawn_enemy_soundwave(position - dir * 24.0, -dir.rotated(randf_range(-0.35, 0.35)), 155.0, contact_damage * 0.65, 11.0)
				"boss_boombox":
					_step_boss(delta, target_pos, dir, dist, spd_mult, arena)
				"boss_roller":
					_step_boss_roller(delta, target_pos, dir, dist, spd_mult, arena)
				"boss_crane":
					_step_boss_crane(delta, target_pos, dir, dist, spd_mult, arena)
				"boss_subway":
					_step_boss_subway(delta, target_pos, dir, dist, spd_mult, arena)
	elif stun_timer > 0.0:
		_drill_state = 0
		laser_state = 0
		boss_charge_state = 0
		boss_charge_repeats = 0
	# Rendered centrally by ArenaBatchRenderer (1 GPU draw call for all enemies!)


func _step_drill(delta: float, dir: Vector2, dist: float, spd_mult: float) -> void:
	match _drill_state:
		0:
			position += dir * move_speed * spd_mult * delta
			_action_timer -= delta
			if _action_timer <= 0.0 and dist < 390.0:
				_drill_state = 1
				_drill_dir = dir
				_drill_timer = 0.58
				_squash = Vector2(0.74, 1.28)
		1:
			_drill_timer -= delta
			if _drill_timer <= 0.0:
				_drill_state = 2
				_drill_timer = 0.68
		2:
			_drill_timer -= delta
			position += _drill_dir * 480.0 * spd_mult * delta
			if _drill_timer <= 0.0:
				_drill_state = 0
				_action_timer = randf_range(1.9, 2.8)


func _step_boss(delta: float, target_pos: Vector2, dir: Vector2, dist: float, spd_mult: float, arena: Node) -> void:
	if not boss_phase2 and hp <= max_hp * 0.50:
		boss_phase2 = true
		move_speed *= 1.22
		_squash = Vector2(1.48, 0.58)
		if arena.has_method("on_boss_enter_phase2"):
			arena.on_boss_enter_phase2(self)

	if dist > 180.0:
		var catchup := 1.65 if dist > 700.0 else 1.0
		position += dir * move_speed * spd_mult * catchup * delta
	_action_timer -= delta
	if _action_timer <= 0.0:
		_boss_pattern = (_boss_pattern + 1) % (4 if boss_phase2 else 3)
		_squash = Vector2(1.36, 0.68)
		match _boss_pattern:
			0:
				var count := 18 if boss_phase2 else 14
				var offset := _time
				for i in range(count):
					var a := offset + float(i) / float(count) * TAU
					if arena.has_method("spawn_enemy_soundwave"):
						arena.spawn_enemy_soundwave(position, Vector2(cos(a), sin(a)), 305.0 if boss_phase2 else 275.0, contact_damage * 0.85, 14.0)
				AudioSynth.play("boss_boom", -5.0, 1.18 if boss_phase2 else 1.1)
				_action_timer = 1.65 if boss_phase2 else 2.0
			1:
				var rings := 7 if boss_phase2 else 5
				for i in range(rings):
					var offset_v := Vector2.ZERO if i == 0 else Vector2(randf_range(-230, 230), randf_range(-175, 175))
					if arena.has_method("spawn_enemy_floor_hazard"):
						arena.spawn_enemy_floor_hazard(
							target_pos + offset_v, 88.0 if boss_phase2 else 84.0, 0.92 if boss_phase2 else 1.0, contact_damage * 1.2, I18n.t("咚! 重低音", "BOOM! Bass"), Color("#FF5964")
						)
				_action_timer = 1.85 if boss_phase2 else 2.2
			2:
				if arena.has_method("summon_boss_minions"):
					arena.summon_boss_minions(position, 8 if boss_phase2 else 6)
				AudioSynth.play("boss_boom", -6.0, 0.9)
				_action_timer = 1.9 if boss_phase2 else 2.2
			3:
				# Phase 2 Exclusive: Double-Spiral Cross Soundwave Nova!
				for arm in range(4):
					var base_a := _time * 1.7 + float(arm) * (PI * 0.5)
					for step in range(3):
						var a := base_a + float(step) * 0.16
						if arena.has_method("spawn_enemy_soundwave"):
							arena.spawn_enemy_soundwave(position, Vector2(cos(a), sin(a)), 260.0 + float(step) * 45.0, contact_damage * 0.90, 15.0)
				AudioSynth.play("boss_phase2", -5.0, 1.15)
				_action_timer = 1.75


func _step_drone(delta: float, _target_pos: Vector2, dir: Vector2, dist: float, spd_mult: float, arena: Node) -> void:
	if laser_state == 1:
		# Aiming red laser sightline: slows down and locks onto final angle before firing!
		if laser_timer > 0.22:
			laser_dir = laser_dir.lerp(dir, minf(1.0, delta * 5.0)).normalized()
		laser_timer -= delta
		if laser_timer <= 0.0:
			laser_state = 0
			_action_timer = randf_range(2.1, 2.9)
			_squash = Vector2(1.36, 0.72)
			if arena.has_method("spawn_enemy_soundwave"):
				arena.spawn_enemy_soundwave(position + laser_dir * 20.0, laser_dir, 470.0, contact_damage * 1.15, 13.0)
				AudioSynth.play("shoot", -8.0, 1.55)
		return
	var perp := Vector2(-dir.y, dir.x)
	var orbit := 0.85 if (get_instance_id() % 2 == 0) else -0.85
	var desired := (dir * (1.0 if dist > 270.0 else (-0.5 if dist < 170.0 else 0.1)) + perp * orbit).normalized()
	position += desired * move_speed * spd_mult * delta
	_action_timer -= delta
	if _action_timer <= 0.0 and dist < 520.0:
		laser_state = 1
		laser_dir = dir
		laser_timer = 0.78
		_squash = Vector2(0.84, 1.22)


func _step_boss_roller(delta: float, target_pos: Vector2, dir: Vector2, dist: float, spd_mult: float, arena: Node) -> void:
	if not boss_phase2 and hp <= max_hp * 0.50:
		boss_phase2 = true
		move_speed *= 1.24
		_squash = Vector2(1.48, 0.58)
		if arena.has_method("on_boss_enter_phase2"):
			arena.on_boss_enter_phase2(self)

	# Steamroller Charge State Machine (telegraph -> high-speed roll)
	if boss_charge_state == 1:
		boss_charge_timer -= delta
		if boss_charge_timer <= 0.0:
			boss_charge_state = 2
			boss_charge_timer = 0.74
			_squash = Vector2(1.42, 0.68)
			AudioSynth.play("boss_boom", -4.0, 0.85)
		return
	elif boss_charge_state == 2:
		boss_charge_timer -= delta
		position += boss_charge_dir * (560.0 if boss_phase2 else 490.0) * spd_mult * delta
		if boss_charge_timer <= 0.0:
			# End of roll: seismic shockwave!
			if arena.has_method("spawn_enemy_soundwave"):
				var ring_n := 12 if boss_phase2 else 8
				for i in range(ring_n):
					var a := float(i) / float(ring_n) * TAU
					arena.spawn_enemy_soundwave(position, Vector2(cos(a), sin(a)), 260.0, contact_damage * 0.85, 14.0)
			if boss_charge_repeats > 0:
				boss_charge_repeats -= 1
				boss_charge_state = 1
				boss_charge_dir = dir
				boss_charge_timer = 0.52
			else:
				boss_charge_state = 0
				_action_timer = 1.45 if boss_phase2 else 1.85
		return

	if dist > 160.0:
		var catchup := 2.4 if dist > 900.0 else (1.65 if dist > 680.0 else 1.0)
		position += dir * move_speed * spd_mult * catchup * delta
	_action_timer -= delta
	if _action_timer <= 0.0:
		_boss_pattern = (_boss_pattern + 1) % 3
		match _boss_pattern:
			0:
				# Signature Steamroller Charge (double-charge in Phase 2!)
				boss_charge_state = 1
				boss_charge_dir = dir
				boss_charge_timer = 0.68 if boss_phase2 else 0.78
				boss_charge_repeats = 1 if boss_phase2 else 0
				_squash = Vector2(0.76, 1.30)
			1:
				# Seismic Traffic-Cone Slam Zones!
				var slams := 6 if boss_phase2 else 4
				for i in range(slams):
					var off := Vector2.ZERO if i == 0 else Vector2(randf_range(-210, 210), randf_range(-170, 170))
					if arena.has_method("spawn_enemy_floor_hazard"):
						arena.spawn_enemy_floor_hazard(target_pos + off, 92.0, 0.92, contact_damage * 1.25, I18n.t("🚜 压路重击!", "🚜 Roller Slam!"), Color("#FFB703"))
				_action_timer = 1.75 if boss_phase2 else 2.1
			2:
				if arena.has_method("summon_boss_minions"):
					arena.summon_boss_minions(position, 6 if boss_phase2 else 4)
				AudioSynth.play("boss_boom", -6.0, 0.85)
				_action_timer = 1.75 if boss_phase2 else 2.1


func _step_boss_crane(delta: float, target_pos: Vector2, dir: Vector2, dist: float, spd_mult: float, arena: Node) -> void:
	if not boss_phase2 and hp <= max_hp * 0.50:
		boss_phase2 = true
		move_speed *= 1.20
		_squash = Vector2(1.48, 0.58)
		if arena.has_method("on_boss_enter_phase2"):
			arena.on_boss_enter_phase2(self)

	# Rotating Crane-Boom Rivet Sweep State Machine (reuses boss_charge_state for B10/B11 safety!)
	if boss_charge_state == 1:
		boss_charge_timer -= delta
		if boss_charge_timer <= 0.0:
			boss_charge_state = 2
			boss_charge_timer = 1.15 if boss_phase2 else 0.95
			_crane_rivet_tick = 0.0
			_squash = Vector2(1.38, 0.72)
			AudioSynth.play("boss_boom", -4.0, 1.08)
		return
	elif boss_charge_state == 2:
		boss_charge_timer -= delta
		boss_charge_dir = boss_charge_dir.rotated((3.2 if boss_phase2 else 2.4) * delta).normalized()
		_crane_rivet_tick -= delta
		if _crane_rivet_tick <= 0.0:
			_crane_rivet_tick = 0.18
			if arena.has_method("spawn_enemy_soundwave"):
				arena.spawn_enemy_soundwave(position + boss_charge_dir * 40.0, boss_charge_dir, 300.0 if boss_phase2 else 270.0, contact_damage * 0.82, 13.0)
				arena.spawn_enemy_soundwave(position - boss_charge_dir * 40.0, -boss_charge_dir, 300.0 if boss_phase2 else 270.0, contact_damage * 0.82, 13.0)
		if boss_charge_timer <= 0.0:
			if arena.has_method("spawn_enemy_soundwave"):
				var ring_n := 12 if boss_phase2 else 8
				for i in range(ring_n):
					var a := float(i) / float(ring_n) * TAU
					arena.spawn_enemy_soundwave(position, Vector2(cos(a), sin(a)), 265.0, contact_damage * 0.85, 14.0)
			boss_charge_state = 0
			_action_timer = 1.45 if boss_phase2 else 1.80
		return

	if dist > 195.0:
		var catchup := 2.2 if dist > 900.0 else (1.55 if dist > 680.0 else 1.0)
		position += dir * move_speed * spd_mult * catchup * delta
	_action_timer -= delta
	if _action_timer <= 0.0:
		_boss_pattern = (_boss_pattern + 1) % (4 if boss_phase2 else 3)
		match _boss_pattern:
			0:
				# Rotating Crane-Boom Rivet Sweep!
				boss_charge_state = 1
				boss_charge_dir = dir
				boss_charge_timer = 0.60 if boss_phase2 else 0.72
				_squash = Vector2(0.78, 1.28)
			1:
				# Cross-Line Hook Drop Hazards!
				var perp := Vector2(-dir.y, dir.x)
				var cnt := 7 if boss_phase2 else 5
				var half_k := cnt / 2
				for k in range(-half_k, half_k + 1):
					var hp_pos := target_pos + perp * float(k) * 76.0
					if arena.has_method("spawn_enemy_floor_hazard"):
						arena.spawn_enemy_floor_hazard(hp_pos, 88.0, 0.95, contact_damage * 1.15, I18n.t("🏗️ 吊钩坠落!", "🏗️ Hook Drop!"), Color("#FFB703"))
				_action_timer = 1.70 if boss_phase2 else 2.05
			2:
				# Summon Construction Crew + Escorts!
				if arena.has_method("summon_boss_minions"):
					arena.summon_boss_minions(position, 4)
				if arena.has_method("_spawn_enemy"):
					var esc_cnt := 2 if boss_phase2 else 1
					for ei in range(esc_cnt):
						var et := "barrier" if ei % 2 == 0 else "drill"
						var ea := dir.angle() + (0.6 if ei == 0 else -0.6)
						arena._spawn_enemy(et, position + Vector2(cos(ea), sin(ea)) * 96.0, 1.25, false)
				AudioSynth.play("boss_boom", -6.0, 0.92)
				_action_timer = 1.80 if boss_phase2 else 2.15
			3:
				# Phase 2 Exclusive: 14-way radial volley + 3 staggered Wrecking Hammer zones!
				for i in range(14):
					var a := _time + float(i) / 14.0 * TAU
					if arena.has_method("spawn_enemy_soundwave"):
						arena.spawn_enemy_soundwave(position, Vector2(cos(a), sin(a)), 295.0, contact_damage * 0.88, 14.0)
				for k in range(3):
					var off := Vector2.ZERO if k == 0 else Vector2(randf_range(-190, 190), randf_range(-150, 150))
					if arena.has_method("spawn_enemy_floor_hazard"):
						arena.spawn_enemy_floor_hazard(target_pos + off, 96.0, 0.88 + float(k) * 0.16, contact_damage * 1.25, I18n.t("🏗️ 塔吊重锤!", "🏗️ Crane Smash!"), Color("#FF5964"))
				AudioSynth.play("boss_phase2", -5.0, 1.12)
				_action_timer = 1.75


func _step_boss_subway(delta: float, target_pos: Vector2, dir: Vector2, dist: float, spd_mult: float, arena: Node) -> void:
	if not boss_phase2 and hp <= max_hp * 0.50:
		boss_phase2 = true
		move_speed *= 1.22
		_squash = Vector2(1.48, 0.58)
		if arena.has_method("on_boss_enter_phase2"):
			arena.on_boss_enter_phase2(self)

	# Express Rail-Track Piercing Dash!
	if boss_charge_state == 1:
		boss_charge_timer -= delta
		if boss_charge_timer <= 0.0:
			boss_charge_state = 2
			boss_charge_timer = 0.66
			_squash = Vector2(1.52, 0.64)
			AudioSynth.play("boss_phase2", -4.0, 1.30)
		return
	elif boss_charge_state == 2:
		boss_charge_timer -= delta
		position += boss_charge_dir * (650.0 if boss_phase2 else 570.0) * spd_mult * delta
		if boss_charge_timer <= 0.0:
			if boss_charge_repeats > 0:
				boss_charge_repeats -= 1
				boss_charge_state = 1
				boss_charge_dir = dir
				boss_charge_timer = 0.48
			else:
				boss_charge_state = 0
				_action_timer = 1.35 if boss_phase2 else 1.75
		return

	if dist > 200.0:
		var catchup := 1.7 if dist > 700.0 else 1.0
		position += dir * move_speed * spd_mult * catchup * delta
	_action_timer -= delta
	if _action_timer <= 0.0:
		_boss_pattern = (_boss_pattern + 1) % (4 if boss_phase2 else 3)
		match _boss_pattern:
			0:
				# High-Speed Express Rail Dash!
				boss_charge_state = 1
				boss_charge_dir = dir
				boss_charge_timer = 0.62 if boss_phase2 else 0.75
				boss_charge_repeats = 1 if boss_phase2 else 0
				_squash = Vector2(0.78, 1.28)
			1:
				# Crossing Rail-Corridor Ground Hazards!
				var perp := Vector2(-dir.y, dir.x)
				for k in range(-2, 3):
					var hp_pos := target_pos + perp * float(k) * 86.0
					if arena.has_method("spawn_enemy_floor_hazard"):
						arena.spawn_enemy_floor_hazard(hp_pos, 72.0, 0.96, contact_damage * 1.15, I18n.t("🚇 列车进站!", "🚇 Express Train!"), Color("#FF5964"))
				_action_timer = 1.75 if boss_phase2 else 2.05
			2:
				# Rush-Hour Whistle Radial Volley + Minions!
				var cnt := 16 if boss_phase2 else 12
				for i in range(cnt):
					var a := _time + float(i) / float(cnt) * TAU
					if arena.has_method("spawn_enemy_soundwave"):
						arena.spawn_enemy_soundwave(position, Vector2(cos(a), sin(a)), 310.0, contact_damage * 0.85, 14.0)
				if arena.has_method("summon_boss_minions"):
					arena.summon_boss_minions(position, 6 if boss_phase2 else 4)
				AudioSynth.play("boss_boom", -5.0, 1.22)
				_action_timer = 1.80 if boss_phase2 else 2.15
			3:
				# Phase 2 Exclusive: Dual Express Whistle Spiral!
				for arm in range(5):
					var ba := _time * 2.0 + float(arm) * (TAU / 5.0)
					for step in range(3):
						if arena.has_method("spawn_enemy_soundwave"):
							arena.spawn_enemy_soundwave(position, Vector2(cos(ba + float(step) * 0.14), sin(ba + float(step) * 0.14)), 270.0 + float(step) * 52.0, contact_damage * 0.90, 14.0)
				AudioSynth.play("boss_phase2", -5.0, 1.25)
				_action_timer = 1.65


func _draw() -> void:
	# Batched by ArenaBatchRenderer into a single GPU draw call!
	pass
