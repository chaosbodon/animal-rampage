class_name PlayerAnimal
extends Node2D

var hp: float = 125.0
var max_hp: float = 125.0
var shield: float = 0.0
var rage: float = 0.0
var max_rage: float = 100.0
var radius: float = 22.0

var facing: float = 1.0
var move_dir: Vector2 = Vector2.ZERO
var last_move_dir: Vector2 = Vector2.RIGHT
var momentum: float = 0.65       # 0.0 (AFK) .. 1.0 (Active Moving/Kiting!)
var stationary_time: float = 0.0 # Tracks AFK standing still to trigger dodgeable city warning strikes!

# Native primary attack rhythm
var primary_cd: float = 0.2
var primary_combo_step: int = 0

# Cooldowns & active states
var skill_cooldown: float = 0.0
var skill_max_cooldown: float = 3.5
var ult_hard_cooldown: float = 0.0
var _rage_kill_budget: float = BalanceConfig.MAX_RAGE_PER_SEC_FROM_KILLS
var invuln_timer: float = 0.0
var hit_flash: float = 0.0
var happy_timer: float = 0.0
var hurt_timer: float = 0.0

# Buffs from interactive city props & skills
var boba_buff_timer: float = 0.0
var hydrant_buff_timer: float = 0.0
var cherry_tailwind_timer: float = 0.0
var onsen_active_timer: float = 0.0
var in_onsen: bool = false

# Spring jump state
var spring_air_timer: float = 0.0
var spring_air_max: float = 0.56
var spring_vel: Vector2 = Vector2.ZERO

# Animal-specific skill states
var shiba_roll_timer: float = 0.0
var shiba_roll_dir: Vector2 = Vector2.RIGHT
var shiba_tornado_timer: float = 0.0
var shiba_tornado_tick: float = 0.0
var shiba_anger_stacks: int = 0
var shiba_anger_decay: float = 0.0

var cat_box_timer: float = 0.0
var cat_box_vel: Vector2 = Vector2.ZERO
var cat_shadow_buff_timer: float = 0.0
var cat_fish_rain_left: int = 0
var cat_fish_rain_timer: float = 0.0

var hamster_ball_timer: float = 0.0
var hamster_ball_bonus_used: float = 0.0
var hamster_ball_vel: Vector2 = Vector2.ZERO
var hamster_ball_burst_tick: float = 0.0
var hamster_gatling_timer: float = 0.0
var hamster_gatling_tick: float = 0.0
var hamster_gatling_angle: float = 0.0
var hamster_bubble_count: int = 0
var hamster_cheek_puff: int = 0

var capy_yuzu_ult_timer: float = 0.0
var capy_yuzu_slammed: bool = false
var capy_passive_cd: float = 0.0

# Kinetic Action-Linked Choreography Channels!
var _lunge_offset: Vector2 = Vector2.ZERO
var _action_tilt: float = 0.0
var _action_hop_y: float = 0.0
var _action_hop_vel: float = 0.0
var _action_hop_grav: float = 1450.0
var _pending_shiba_slam: bool = false
var _pending_shiba_slam_dir: Vector2 = Vector2.RIGHT
var _swing_timer: float = 0.0
var _swing_max: float = 0.24
var _swing_kind: String = "" # "bone_sweep", "bone_slam", "cat_claw", "hamster_muzzle", "capy_nod"
var _swing_angle: float = 0.0
var _swing_side: float = 1.0
var _footstep_timer: float = 0.0

var _time: float = 0.0
var _walk_phase: float = 0.0
var _sakura_aura_cd: float = 8.0
var _squash: Vector2 = Vector2.ONE
var _roll_angle: float = 0.0
var _regen_accum: float = 0.0
var _quip_cd: float = 0.0
var _vfx_trail_tick: float = 0.0
var _last_hit_enemies: Dictionary = {}

const INPUT_BUFFER_WINDOW := 0.15
var last_aim_dir: Vector2 = Vector2.RIGHT
var _using_rstick_aim: bool = false
var _last_mouse_screen_pos: Vector2 = Vector2.ZERO
var _active_skill_buffer: float = 0.0
var _ult_skill_buffer: float = 0.0
var _rstick_axes: Dictionary = {}
var last_rstick_vec: Vector2 = Vector2.ZERO
var _idle_redraw_accum: float = 0.0


func setup_for_run(pos: Vector2) -> void:
	position = pos
	var stats := GameState.get_stats()
	max_hp = float(stats["max_hp"])
	hp = max_hp
	shield = float(GameState.active_boon_mods.get("start_shield", 0.0))
	rage = max_rage if float(GameState.active_boon_mods.get("start_full_rage", 0.0)) >= 1.0 else 20.0
	ult_hard_cooldown = 0.0
	_rage_kill_budget = BalanceConfig.MAX_RAGE_PER_SEC_FROM_KILLS
	var adata := GameState.get_animal_data()
	skill_max_cooldown = float(adata["skill_cd"]) * float(stats["skill_cd_mult"])
	skill_cooldown = 0.0
	primary_cd = 0.2
	primary_combo_step = 0
	invuln_timer = 0.8
	boba_buff_timer = 0.0
	hydrant_buff_timer = 0.0
	cherry_tailwind_timer = 0.0
	onsen_active_timer = 0.0
	in_onsen = false
	spring_air_timer = 0.0
	shiba_roll_timer = 0.0
	shiba_tornado_timer = 0.0
	shiba_anger_stacks = 0
	cat_box_timer = 0.0
	cat_shadow_buff_timer = 0.0
	cat_fish_rain_left = 0
	hamster_ball_timer = 0.0
	hamster_ball_bonus_used = 0.0
	hamster_gatling_timer = 0.0
	hamster_bubble_count = 0
	hamster_cheek_puff = 0
	capy_yuzu_ult_timer = 0.0
	capy_passive_cd = 0.0
	_roll_angle = 0.0
	_walk_phase = 0.0
	_sakura_aura_cd = 8.0
	momentum = 0.7
	stationary_time = 0.0
	_lunge_offset = Vector2.ZERO
	_action_tilt = 0.0
	_action_hop_y = 0.0
	_action_hop_vel = 0.0
	_action_hop_grav = 1450.0
	_pending_shiba_slam = false
	_swing_timer = 0.0
	last_aim_dir = Vector2.RIGHT
	_using_rstick_aim = false
	_last_mouse_screen_pos = get_viewport().get_mouse_position() if (is_inside_tree() and get_viewport() != null) else Vector2.ZERO
	_rstick_axes.clear()
	clear_input_buffers()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_RIGHT_X or jm.axis == JOY_AXIS_RIGHT_Y:
			var v: Vector2 = _rstick_axes.get(jm.device, Vector2.ZERO)
			if jm.axis == JOY_AXIS_RIGHT_X:
				v.x = jm.axis_value
			else:
				v.y = jm.axis_value
			_rstick_axes[jm.device] = v


func clear_input_buffers() -> void:
	_active_skill_buffer = 0.0
	_ult_skill_buffer = 0.0


func can_trigger_active_skill() -> bool:
	return skill_cooldown <= 0.0 and spring_air_timer <= 0.0 and shiba_roll_timer <= 0.0 and cat_box_timer <= 0.0 and hamster_ball_timer <= 0.0


func can_trigger_ultimate() -> bool:
	return rage >= max_rage and ult_hard_cooldown <= 0.0 and not is_raging_visual()


func get_right_stick_vec() -> Vector2:
	var pads := Input.get_connected_joypads()
	var best := Vector2.ZERO
	var best_l2 := 0.0
	for jid in pads:
		var v := Vector2(Input.get_joy_axis(jid, JOY_AXIS_RIGHT_X), Input.get_joy_axis(jid, JOY_AXIS_RIGHT_Y))
		var l2 := v.length_squared()
		if l2 > best_l2:
			best_l2 = l2
			best = v
	for jid in range(4):
		if jid in pads:
			continue
		var v := Vector2(Input.get_joy_axis(jid, JOY_AXIS_RIGHT_X), Input.get_joy_axis(jid, JOY_AXIS_RIGHT_Y))
		var l2 := v.length_squared()
		if l2 > best_l2:
			best_l2 = l2
			best = v
	for jid in _rstick_axes.keys():
		var v: Vector2 = _rstick_axes[jid]
		var l2 := v.length_squared()
		if l2 > best_l2:
			best_l2 = l2
			best = v
	return best if best_l2 > 0.0625 else Vector2.ZERO


func is_using_rstick_aim() -> bool:
	return _using_rstick_aim


func get_aim_direction(arena: Node = null) -> Vector2:
	if GameState.manual_aim:
		var rstick := get_right_stick_vec()
		if rstick.length_squared() > 0.0625:
			_using_rstick_aim = true
			last_aim_dir = rstick.normalized()
			return last_aim_dir
		if _using_rstick_aim and last_aim_dir.length_squared() > 0.01:
			return last_aim_dir
		var mpos: Vector2 = arena.get_mouse_world_pos() if (arena != null and arena.has_method("get_mouse_world_pos")) else get_global_mouse_position()
		var to_m := mpos - position
		if to_m.length() > 6.0:
			last_aim_dir = to_m.normalized()
		if last_aim_dir.length_squared() > 0.01:
			return last_aim_dir
		return last_move_dir
	if arena != null and arena.has_method("find_nearest_enemy"):
		var nearest: NoiseEnemy = arena.find_nearest_enemy(position, 490.0)
		if nearest != null:
			var to_n := nearest.position - position
			if to_n.length_squared() > 1.0:
				return to_n.normalized()
		if arena.has_method("find_nearest_breakable_prop"):
			var nearest_prop: ArenaProp = arena.find_nearest_breakable_prop(position, 320.0)
			if nearest_prop != null:
				var to_p := nearest_prop.position - position
				if to_p.length_squared() > 1.0:
					return to_p.normalized()
	return move_dir.normalized() if move_dir.length() > 0.1 else last_move_dir


func sync_max_hp() -> void:
	var stats := GameState.get_stats()
	var new_max := float(stats["max_hp"])
	if new_max > max_hp:
		hp += (new_max - max_hp)
	max_hp = new_max
	hp = minf(hp, max_hp)


func is_invulnerable() -> bool:
	return invuln_timer > 0.0 or shiba_roll_timer > 0.0 or cat_box_timer > 0.0 or hamster_ball_timer > 0.0 or spring_air_timer > 0.0


func is_hidden_from_enemies() -> bool:
	return cat_box_timer > 0.0


func is_raging_visual() -> bool:
	return shiba_tornado_timer > 0.0 or hamster_gatling_timer > 0.0 or cat_fish_rain_left > 0 or capy_yuzu_ult_timer > 0.0


func add_rage(amount: float, db_mult: float = 1.0, source: String = "kill") -> void:
	# HARD RULE: Never gain rage during an active Ult, during Ult hard cooldown, or from Ult kills!
	if source == "ult" or is_raging_visual() or ult_hard_cooldown > 0.0:
		return
	var stats := GameState.get_stats()
	var gain := amount * float(stats["rage_gain"]) * db_mult
	if source == "kill":
		gain = minf(gain, _rage_kill_budget)
		_rage_kill_budget = maxf(0.0, _rage_kill_budget - gain)
	rage = minf(max_rage, rage + gain)


func heal(amount: float, arena: Node = null) -> void:
	if amount <= 0.0:
		return
	var before := hp
	hp = minf(max_hp, hp + amount)
	happy_timer = maxf(happy_timer, 0.65)
	if arena != null and hp > before + 0.5 and arena.has_method("spawn_heal_text"):
		arena.spawn_heal_text(position + Vector2(0, -38), "+%d" % int(round(hp - before)))


func on_prop_broken(arena: Node) -> void:
	if GameState.animal_id == "shiba":
		shiba_anger_stacks = mini(5, shiba_anger_stacks + 1)
		shiba_anger_decay = 8.0
		if arena.has_method("spawn_quip") and _quip_cd <= 0.0:
			_quip_cd = 3.5
			arena.spawn_quip(position + Vector2(0, -52), I18n.t("气鼓鼓×%d！", "Puffed ×%d!") % shiba_anger_stacks)


func on_bubble_collected(arena: Node) -> void:
	if GameState.animal_id == "hamster":
		hamster_bubble_count += 1
		var new_puff := mini(4, hamster_bubble_count / 20)
		if new_puff > hamster_cheek_puff:
			hamster_cheek_puff = new_puff
			_squash = Vector2(1.36, 0.74)
			if arena.has_method("spawn_quip"):
				arena.spawn_quip(position + Vector2(0, -52), I18n.t("腮帮充能 Lv.%d！", "Cheeks Lv.%d!") % hamster_cheek_puff)


func _flush_pending_shiba_slam(arena: Node) -> void:
	if _pending_shiba_slam and arena != null:
		_pending_shiba_slam = false
		arena.execute_shiba_primary(position, _pending_shiba_slam_dir, true, GameState.get_stats())


func launch_spring(dir: Vector2, arena: Node = null) -> void:
	_flush_pending_shiba_slam(arena)
	_action_hop_grav = 1450.0
	spring_air_timer = spring_air_max
	spring_vel = (dir.normalized() if dir.length() > 0.1 else last_move_dir) * 480.0
	_squash = Vector2(0.68, 1.44)
	AudioSynth.play("spring", -5.0)


func trigger_active_skill(arena: Node) -> void:
	if not can_trigger_active_skill():
		_active_skill_buffer = INPUT_BUFFER_WINDOW
		return
	_active_skill_buffer = 0.0
	_flush_pending_shiba_slam(arena)
	var stats := GameState.get_stats()
	var adata := GameState.get_animal_data()
	skill_max_cooldown = float(adata["skill_cd"]) * float(stats["skill_cd_mult"])
	skill_cooldown = skill_max_cooldown
	var dir := get_aim_direction(arena) if GameState.manual_aim else (move_dir.normalized() if move_dir.length() > 0.1 else last_move_dir)
	if absf(dir.x) > 0.15:
		facing = 1.0 if dir.x >= 0.0 else -1.0
	_last_hit_enemies.clear()
	momentum = 1.0
	stationary_time = 0.0
	# Curse Relic: Blood Dash costs 6 non-lethal HP in exchange for -30% skill CD & +18% damage!
	if GameState.get_upgrade_rank("curse_blood_dash") > 0 and hp > 7.0:
		hp = maxf(1.0, hp - 6.0)
		arena.spawn_damage_taken_text(position + Vector2(0, -42), I18n.t("-6 燃血", "-6 Blood"))
	if arena.has_method("trigger_full_parade_charge"):
		arena.trigger_full_parade_charge(position, dir)
	if arena.has_method("on_player_active_skill_used"):
		arena.on_player_active_skill_used(position, dir)
	AudioSynth.play_hero_voice(GameState.animal_id)

	match GameState.animal_id:
		"shiba":
			shiba_roll_timer = 0.66 if GameState.has_evolution("evo_shiba_flame_roll") else 0.48
			shiba_roll_dir = dir
			_squash = Vector2(1.42, 0.65)
			AudioSynth.play("skill", -4.0, 0.95)
			if GameState.has_evolution("evo_shiba_flame_roll"):
				arena.vfx.spawn_vfx_sprite("fire_burst", position, 185.0, 0.36, dir.angle(), 2.4, Color.WHITE, 0.45, 1.24, true)
				arena.vfx.spawn_ground_decal("ground_crack", position, 150.0, 1.8, dir.angle(), Color("#5A3420", 0.72))
			else:
				arena.vfx.spawn_vfx_sprite("impact", position, 165.0, 0.34, dir.angle(), 0.0, Color("#FFB870"))
				arena.vfx.spawn_vfx_sprite("hit_flash", position, 120.0, 0.18, dir.angle(), 0.0, Color("#FFF3D0"), 0.50, 1.15, true)
			arena.vfx.spawn_hit_sparks(position, -dir, Color("#FFB870"), 9, true)
			arena.vfx.spawn_ring(position, 18.0, 108.0, Color("#FFD166"), 6.5, 0.30)
			if arena.has_method("add_cam_kick"):
				arena.add_cam_kick(-dir * 10.0)
			arena.spawn_quip(position + Vector2(0, -54), I18n.t("烈焰轮滑撞！", "Blaze Roll!") if GameState.has_evolution("evo_shiba_flame_roll") else I18n.t("铁头翻滚撞！", "Iron-Head Roll!"))
			if GameState.has_evolution("evo_shiba_flame_roll"):
				var bdmg := 54.0 * float(stats["damage"])
				var brad := 142.0 * float(stats["area_mult"])
				for k in range(3):
					arena.build_engine.spawn_custom_bomb(position + dir * (65.0 + float(k) * 95.0), 0.48 + float(k) * 0.22, bdmg, brad, "blast_detonate", Color("#FF7A6B"), false, "mark", "hero")
		"cat":
			cat_box_timer = 1.25
			cat_box_vel = dir * 480.0
			_squash = Vector2(1.38, 0.64)
			_action_hop_grav = 1450.0
			_action_hop_vel = -180.0
			AudioSynth.play("skill", -4.0, 1.2)
			arena.vfx.spawn_pop_cloud(position, Color("#F5CFA0"), 12)
			arena.vfx.spawn_vfx_sprite("claw_arc", position + dir * 24.0, 145.0, 0.26, dir.angle(), 0.0, Color.WHITE)
			arena.vfx.spawn_hit_sparks(position, dir, Color("#FF8FAB"), 8, false)
			arena.vfx.spawn_ring(position, 16.0, 90.0, Color("#FF8FAB"), 5.5, 0.30)
			if arena.has_method("add_cam_kick"):
				arena.add_cam_kick(dir * 8.0)
			arena.spawn_quip(position + Vector2(0, -54), I18n.t("诱饵炸弹箱喵~", "Bomb Box Ambush~") if GameState.has_evolution("evo_cat_box_bomb") else I18n.t("纸箱奇袭喵~", "Box Ambush~"))
			if GameState.has_evolution("evo_cat_box_bomb"):
				arena.build_engine.spawn_custom_bomb(position, 1.05, 86.0 * float(stats["damage"]), 175.0 * float(stats["area_mult"]), "blast_detonate", Color("#FF8FAB"), true, "mark", "hero")
		"hamster":
			hamster_ball_timer = 1.15
			hamster_ball_bonus_used = 0.0
			hamster_ball_vel = dir * 660.0
			hamster_ball_burst_tick = 0.06
			_squash = Vector2(1.36, 0.68)
			AudioSynth.play("skill", -4.0, 1.35)
			arena.vfx.spawn_vfx_sprite("volt_arc", position, 175.0, 0.32, 0.0, 3.8, Color.WHITE, 0.48, 1.24, true)
			arena.vfx.spawn_vfx_sprite("nova", position, 155.0, 0.36, 0.0, 4.0, Color("#FFE082"))
			arena.vfx.spawn_hit_sparks(position, -dir, Color("#7CC6FE"), 9, true)
			arena.vfx.spawn_ring(position, 18.0, 108.0, Color("#7CC6FE"), 6.5, 0.30)
			if arena.has_method("add_cam_kick"):
				arena.add_cam_kick(-dir * 9.0)
			arena.spawn_quip(position + Vector2(0, -54), I18n.t("彩虹仓鼠球冲撞！", "Rainbow Ball!"))
		"capybara":
			# Cannonball hop + splash into the Yuzu Hot Spring!
			_squash = Vector2(0.76, 1.34)
			_action_hop_grav = 1450.0
			_action_hop_vel = -260.0
			AudioSynth.play("onsen", -4.0)
			arena.spawn_onsen(position)
			arena.vfx.spawn_ground_decal("zen_wave", position, 240.0, 2.2, 0.0, Color("#FFFDF8", 0.85))
			arena.vfx.spawn_vfx_sprite("zen_wave", position, 220.0, 0.54, 0.0, 1.6, Color.WHITE)
			arena.vfx.spawn_vfx_sprite("mandala", position, 195.0, 0.56, 0.0, -1.2, Color("#FFFDF8"), 0.45, 1.18, true)
			arena.vfx.spawn_hearts(position, 6)
			arena.spawn_quip(position + Vector2(0, -54), I18n.t("噗通！橘子温泉~", "Splash! Yuzu Spa~"))


func trigger_ultimate(arena: Node) -> void:
	if not can_trigger_ultimate():
		_ult_skill_buffer = INPUT_BUFFER_WINDOW
		return
	_ult_skill_buffer = 0.0
	_flush_pending_shiba_slam(arena)
	rage = 0.0
	ult_hard_cooldown = BalanceConfig.ULT_HARD_COOLDOWN
	GameState.ults_used += 1
	if arena.has_method("on_player_ult_used"):
		arena.on_player_ult_used()
	AudioSynth.play("ult", -3.0)
	AudioSynth.play_hero_voice(GameState.animal_id)
	_squash = Vector2(1.46, 0.64)
	_action_hop_grav = 1450.0
	_action_hop_vel = -310.0
	var adata := GameState.get_animal_data()
	arena.vfx.spawn_ground_decal("ground_crack", position, 230.0, 2.8, 0.0, Color("#5A3420", 0.78))
	arena.vfx.spawn_vfx_sprite("hit_flash", position, 240.0, 0.24, 0.0, 2.0, Color("#FFF3D0"), 0.52, 1.24, true)
	arena.vfx.spawn_vfx_sprite("fire_burst", position, 250.0, 0.42, 0.0, 2.6, Color.WHITE, 0.44, 1.28, true)
	arena.vfx.spawn_starburst(position, 118.0, Color("#FFD166"), 16, 0.44)
	arena.vfx.spawn_ring(position, 24.0, 235.0, Color("#FF8FAB"), 9.5, 0.46, true)
	arena.vfx.spawn_hit_sparks(position, Vector2.RIGHT, Color("#FFD166"), 10, true)
	arena.spawn_quip(position + Vector2(0, -60), I18n.t("暴走！%s！", "RAMPAGE! %s!") % I18n.tx(adata["ult_name"]))
	arena.add_shake(13.0)
	if arena.has_method("add_hitstop"):
		arena.add_hitstop(0.055)

	match GameState.animal_id:
		"shiba":
			shiba_tornado_timer = 5.2
			shiba_tornado_tick = 0.0
		"cat":
			cat_fish_rain_left = 18
			cat_fish_rain_timer = 0.04
		"hamster":
			hamster_gatling_timer = 4.5
			hamster_gatling_tick = 0.0
			hamster_gatling_angle = 0.0
		"capybara":
			capy_yuzu_ult_timer = 0.50
			capy_yuzu_slammed = false
			invuln_timer = maxf(invuln_timer, 0.95)
			arena.vfx.spawn_ring(position, 220.0, 20.0, Color("#FFA822"), 8.0, 0.44)


func take_damage(raw_damage: float, _knock_dir: Vector2, arena: Node) -> bool:
	if is_invulnerable():
		return false
	var stats := GameState.get_stats()
	var dmg := maxf(3.0, raw_damage - float(stats["armor"]) * 0.75)
	if shield > 0.0:
		var absorbed := minf(shield, dmg)
		shield -= absorbed
		dmg -= absorbed
	if dmg > 0.0:
		hp -= dmg
		hit_flash = 0.22
		hurt_timer = 0.5
		invuln_timer = 0.48
		_squash = Vector2(1.38, 0.64)
		_action_tilt = -0.26 * facing
		AudioSynth.play("player_hurt", -4.0)
		arena.add_shake(8.0)
		arena.spawn_damage_taken_text(position + Vector2(0, -38), "-%d" % int(round(dmg)))
		add_rage(BalanceConfig.RAGE_ON_DAMAGE_TAKEN, 1.0, "hurt")
		if GameState.animal_id == "shiba":
			shiba_anger_stacks = mini(5, shiba_anger_stacks + 1)
			shiba_anger_decay = 8.0
		elif GameState.animal_id == "capybara" and capy_passive_cd <= 0.0:
			capy_passive_cd = 2.4
			arena.trigger_capybara_yuzu_ping(position)

	if hp <= 0.0:
		hp = 0.0
		return true
	return false


func step_player(delta: float, fever_mult: float, arena: Node) -> void:
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
	_lunge_offset = _lunge_offset.lerp(Vector2.ZERO, 1.0 - exp(-22.0 * delta))
	if _lunge_offset.length_squared() < 0.04:
		_lunge_offset = Vector2.ZERO
	_action_tilt = lerpf(_action_tilt, 0.0, 1.0 - exp(-13.0 * delta))
	if _swing_timer > 0.0: _swing_timer = maxf(0.0, _swing_timer - delta)
	if invuln_timer > 0.0: invuln_timer = maxf(0.0, invuln_timer - delta)
	if hit_flash > 0.0: hit_flash = maxf(0.0, hit_flash - delta)
	if happy_timer > 0.0: happy_timer = maxf(0.0, happy_timer - delta)
	if hurt_timer > 0.0: hurt_timer = maxf(0.0, hurt_timer - delta)
	if skill_cooldown > 0.0: skill_cooldown = maxf(0.0, skill_cooldown - delta)
	if ult_hard_cooldown > 0.0 and not is_raging_visual():
		ult_hard_cooldown = maxf(0.0, ult_hard_cooldown - delta)
	_rage_kill_budget = minf(BalanceConfig.MAX_RAGE_PER_SEC_FROM_KILLS, _rage_kill_budget + BalanceConfig.MAX_RAGE_PER_SEC_FROM_KILLS * delta)
	if boba_buff_timer > 0.0: boba_buff_timer = maxf(0.0, boba_buff_timer - delta)
	if hydrant_buff_timer > 0.0: hydrant_buff_timer = maxf(0.0, hydrant_buff_timer - delta)
	if cherry_tailwind_timer > 0.0: cherry_tailwind_timer = maxf(0.0, cherry_tailwind_timer - delta)
	if cat_shadow_buff_timer > 0.0: cat_shadow_buff_timer = maxf(0.0, cat_shadow_buff_timer - delta)
	if capy_passive_cd > 0.0: capy_passive_cd = maxf(0.0, capy_passive_cd - delta)
	if _quip_cd > 0.0: _quip_cd = maxf(0.0, _quip_cd - delta)

	# Action parabolic leap/slam physics!
	if _action_hop_y < 0.0 or _action_hop_vel < 0.0:
		_action_hop_y += _action_hop_vel * delta
		_action_hop_vel += _action_hop_grav * delta
		if _action_hop_y >= 0.0:
			_action_hop_y = 0.0
			_action_hop_vel = 0.0
			_action_hop_grav = 1450.0
			_squash = Vector2(1.42, 0.62)
			# Sync Shiba 3rd-hit ground quake to the EXACT landing frame!
			if _pending_shiba_slam:
				_pending_shiba_slam = false
				arena.execute_shiba_primary(position, _pending_shiba_slam_dir, true, GameState.get_stats())

	if shiba_anger_stacks > 0:
		shiba_anger_decay -= delta
		if shiba_anger_decay <= 0.0:
			shiba_anger_stacks = maxi(0, shiba_anger_stacks - 1)
			shiba_anger_decay = 3.0

	var stats := GameState.get_stats()

	if float(stats["hp_regen"]) > 0.0 and hp < max_hp:
		_regen_accum += float(stats["hp_regen"]) * delta
		if _regen_accum >= 1.0:
			var whole := floorf(_regen_accum)
			_regen_accum -= whole
			hp = minf(max_hp, hp + whole)

	var inp := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if inp.length_squared() > 1.0:
		inp = inp.normalized()
	move_dir = inp
	if inp.length() > 0.1:
		last_move_dir = inp.normalized()
		_walk_phase += delta * 15.0 * clampf(inp.length(), 0.5, 1.2)
		momentum = minf(1.0, momentum + delta * 1.4)
		stationary_time = 0.0
		if absf(inp.x) > 0.05:
			facing = 1.0 if inp.x >= 0.0 else -1.0
	else:
		var in_safe_stance: bool = (
			shiba_roll_timer > 0.0
			or hamster_ball_timer > 0.0
			or spring_air_timer > 0.0
			or cat_box_timer > 0.0
			or GameState.elapsed_time < 5.0
			or (arena.has_method("is_standing_in_onsen") and bool(arena.is_standing_in_onsen()))
		)
		if not in_safe_stance:
			momentum = maxf(0.0, momentum - delta * 0.55)
			stationary_time += delta
		else:
			stationary_time = 0.0
			var m_floor := 0.85 if (GameState.has_evolution("evo_capy_mobile_onsen") and in_onsen) else 0.78
			momentum = maxf(momentum, m_floor)

	# Wearable Sakura Hairpin periodic calming petal wave!
	if float(stats.get("sakura_aura", 0.0)) > 0.5:
		_sakura_aura_cd -= delta
		if _sakura_aura_cd <= 0.0:
			_sakura_aura_cd = 12.0
			heal(5.0, arena)
			if arena.has_method("trigger_sakura_hairpin_pulse"):
				arena.trigger_sakura_hairpin_pulse(position)

	_vfx_trail_tick -= delta

	if spring_air_timer > 0.0:
		spring_air_timer -= delta
		if move_dir.length() > 0.1:
			spring_vel = spring_vel.lerp(move_dir.normalized() * 480.0, minf(1.0, delta * 4.5))
		position += spring_vel * delta
		if _vfx_trail_tick <= 0.0:
			_vfx_trail_tick = 0.055
			arena.vfx.spawn_afterimage(null, position, 76.0, facing < 0.0, Color("#C5A3FF"), 0.0, "hero_afterimage_" + GameState.animal_id)
		if spring_air_timer <= 0.0:
			_squash = Vector2(1.42, 0.62)
			arena.trigger_spring_slam(position)
	elif shiba_roll_timer > 0.0:
		shiba_roll_timer -= delta
		_roll_angle += delta * 26.0 * facing
		position += shiba_roll_dir * 720.0 * delta
		if _vfx_trail_tick <= 0.0:
			_vfx_trail_tick = 0.04
			arena.vfx.spawn_afterimage(null, position, 80.0, facing < 0.0, Color("#FFA822"), _roll_angle, "hero_afterimage_" + GameState.animal_id)
			arena.vfx.spawn_trail_dot(position - shiba_roll_dir * 18.0, Color("#FF7A6B"), 14.0, "flame")
		arena.handle_shiba_roll_collisions(position, shiba_roll_dir, _last_hit_enemies)
		if shiba_roll_timer <= 0.0:
			_roll_angle = 0.0
			invuln_timer = maxf(invuln_timer, 0.35)
	elif hamster_ball_timer > 0.0:
		hamster_ball_timer -= delta
		_roll_angle += delta * 22.0 * facing
		if move_dir.length() > 0.1:
			hamster_ball_vel = hamster_ball_vel.lerp(move_dir.normalized() * 660.0, minf(1.0, delta * 3.8))
		position += hamster_ball_vel * delta
		if _vfx_trail_tick <= 0.0:
			_vfx_trail_tick = 0.036
			var rcols := [Color("#FF8FAB"), Color("#FFD166"), Color("#7ED9B8"), Color("#7CC6FE"), Color("#C5A3FF")]
			var rc: Color = rcols[int(_time * 24.0) % rcols.size()]
			arena.vfx.spawn_trail_dot(position, rc, 16.0, "circle")
			arena.vfx.spawn_afterimage(null, position, 76.0, facing < 0.0, rc, _roll_angle, "hero_afterimage_" + GameState.animal_id)
		hamster_ball_burst_tick -= delta
		if hamster_ball_burst_tick <= 0.0:
			hamster_ball_burst_tick = 0.26
			arena.spawn_hamster_bounce_seeds(position, 8 + hamster_cheek_puff * 2)
		arena.handle_hamster_ball_collisions(position, hamster_ball_vel, _last_hit_enemies)
		if hamster_ball_timer <= 0.0:
			_roll_angle = 0.0
			arena.spawn_hamster_bounce_seeds(position, 10 + hamster_cheek_puff * 2)
	elif cat_box_timer > 0.0:
		cat_box_timer -= delta
		cat_box_vel *= pow(0.08, delta)
		var spd := float(stats["move_speed"]) * 1.22
		position += (cat_box_vel + move_dir * spd) * delta
		if _vfx_trail_tick <= 0.0:
			_vfx_trail_tick = 0.08
			arena.vfx.spawn_trail_dot(position + Vector2(0, 16), Color("#FFFDF8", 0.72), 9.0, "circle")
		if cat_box_timer <= 0.0:
			# Explosive upward leap out of cardboard box + triple claw swipe!
			var exit_dir := get_aim_direction(arena) if GameState.manual_aim else last_move_dir
			if absf(exit_dir.x) > 0.15:
				facing = 1.0 if exit_dir.x >= 0.0 else -1.0
			_squash = Vector2(0.70, 1.44)
			_action_hop_grav = 1450.0
			_action_hop_vel = -270.0
			_lunge_offset = exit_dir * 7.0
			arena.vfx.spawn_pop_cloud(position, Color("#E8B982"), 16)
			arena.trigger_cat_box_exit_claws(position, exit_dir)
	else:
		if hamster_gatling_timer > 0.0 or shiba_tornado_timer > 0.0:
			_roll_angle += delta * 18.0 * facing
		else:
			_roll_angle = lerpf(_roll_angle, 0.0, minf(1.0, delta * 14.0))
		var spd := float(stats["move_speed"]) * fever_mult
		if hydrant_buff_timer > 0.0: spd *= 1.32
		if cherry_tailwind_timer > 0.0: spd *= 1.25
		if cat_shadow_buff_timer > 0.0: spd *= 1.18
		if shiba_tornado_timer > 0.0: spd *= 1.25
		if shiba_anger_stacks > 0: spd *= (1.0 + shiba_anger_stacks * 0.04)
		position += move_dir * spd * delta

		# Cute warm footstep dust puffs while running!
		if move_dir.length() > 0.15:
			_footstep_timer -= delta
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.16
				arena.vfx.spawn_trail_dot(position + Vector2(-move_dir.x * 12.0, 20.0), Color("#FFFDF8", 0.65), 7.5, "circle")

	# Process active Ultimates
	if shiba_tornado_timer > 0.0:
		shiba_tornado_timer -= delta
		shiba_tornado_tick -= delta
		if shiba_tornado_tick <= 0.0:
			shiba_tornado_tick = 0.25
			arena.trigger_shiba_tornado_pulse(position)

	if cat_fish_rain_left > 0:
		cat_fish_rain_timer -= delta
		if cat_fish_rain_timer <= 0.0:
			cat_fish_rain_left -= 1
			cat_fish_rain_timer = 0.14
			arena.spawn_cat_fish_meteor(position)

	if hamster_gatling_timer > 0.0:
		hamster_gatling_timer -= delta
		hamster_gatling_tick -= delta
		hamster_gatling_angle += delta * 8.6
		if hamster_gatling_tick <= 0.0:
			hamster_gatling_tick = 0.080
			arena.fire_hamster_gatling_volley(position, hamster_gatling_angle)

	if capy_yuzu_ult_timer > 0.0:
		capy_yuzu_ult_timer -= delta
		if not capy_yuzu_slammed and capy_yuzu_ult_timer <= 0.12:
			capy_yuzu_slammed = true
			_squash = Vector2(1.48, 0.58)
			arena.trigger_capybara_mega_yuzu_slam(position)

	if is_inside_tree() and get_viewport() != null:
		var cur_m_screen := get_viewport().get_mouse_position()
		if cur_m_screen.distance_squared_to(_last_mouse_screen_pos) > 4.0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_using_rstick_aim = false
			_last_mouse_screen_pos = cur_m_screen
	var rstick_live := get_right_stick_vec()
	last_rstick_vec = rstick_live
	if rstick_live.length_squared() > 0.0625:
		_using_rstick_aim = true
		last_aim_dir = rstick_live.normalized()

	if _active_skill_buffer > 0.0:
		_active_skill_buffer = maxf(0.0, _active_skill_buffer - delta)
		if can_trigger_active_skill():
			_active_skill_buffer = 0.0
			trigger_active_skill(arena)
	if _ult_skill_buffer > 0.0:
		_ult_skill_buffer = maxf(0.0, _ult_skill_buffer - delta)
		if can_trigger_ultimate():
			_ult_skill_buffer = 0.0
			trigger_ultimate(arena)

	if cat_box_timer <= 0.0 and shiba_roll_timer <= 0.0 and hamster_ball_timer <= 0.0 and spring_air_timer <= 0.0:
		_step_native_primary(delta, stats, fever_mult, arena)

	var active_anim := (
		move_dir.length_squared() > 0.01
		or _swing_timer > 0.0
		or hit_flash > 0.0
		or hurt_timer > 0.0
		or happy_timer > 0.0
		or _action_hop_y < 0.0
		or _action_hop_vel < 0.0
		or shiba_roll_timer > 0.0
		or hamster_ball_timer > 0.0
		or spring_air_timer > 0.0
		or cat_box_timer > 0.0
		or shiba_tornado_timer > 0.0
		or cat_fish_rain_left > 0
		or hamster_gatling_timer > 0.0
		or capy_yuzu_ult_timer > 0.0
		or boba_buff_timer > 0.0
		or _squash.distance_squared_to(Vector2.ONE) > 0.0004
	)
	if active_anim:
		_idle_redraw_accum = 0.0
		queue_redraw()
	else:
		_idle_redraw_accum += delta
		if _idle_redraw_accum >= 0.0333:
			_idle_redraw_accum = 0.0
			queue_redraw()


func _step_native_primary(delta: float, stats: Dictionary, fever_mult: float, arena: Node) -> void:
	var aspd := float(stats["attack_speed"]) * fever_mult
	if boba_buff_timer > 0.0: aspd *= 1.45
	if shiba_anger_stacks > 0: aspd *= (1.0 + shiba_anger_stacks * 0.08)
	if hamster_cheek_puff > 0: aspd *= (1.0 + hamster_cheek_puff * 0.05)

	primary_cd -= delta * aspd
	if _pending_shiba_slam:
		primary_cd = maxf(primary_cd, 0.02)
		return
	if primary_cd > 0.0:
		return

	var aim_dir := last_move_dir
	if GameState.manual_aim:
		var rstick := get_right_stick_vec()
		var lmb_held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if lmb_held and is_inside_tree() and get_viewport() != null:
			var hov := get_viewport().gui_get_hovered_control()
			if hov is BaseButton and hov.is_visible_in_tree():
				lmb_held = false
		if not lmb_held and rstick.length_squared() <= 0.0625:
			return
		aim_dir = get_aim_direction(arena)
	else:
		var nearest: NoiseEnemy = arena.find_nearest_enemy(position, 490.0)
		var nearest_prop: ArenaProp = arena.find_nearest_breakable_prop(position, 320.0)
		if nearest == null and nearest_prop == null:
			return
		if nearest != null:
			var to_n := nearest.position - position
			aim_dir = to_n.normalized() if to_n.length_squared() > 1.0 else last_move_dir
		elif nearest_prop != null:
			var to_pr := nearest_prop.position - position
			aim_dir = to_pr.normalized() if to_pr.length_squared() > 1.0 else last_move_dir

	if absf(aim_dir.x) > 0.15:
		facing = 1.0 if aim_dir.x >= 0.0 else -1.0

	primary_combo_step += 1
	_swing_side = 1.0 if (primary_combo_step % 2 == 0) else -1.0
	_swing_angle = aim_dir.angle()

	match GameState.animal_id:
		"shiba":
			primary_cd = 0.54
			var is_finisher := (primary_combo_step % 3 == 0)
			if is_finisher:
				# REAL LEAP-AND-SLAM CHOREOGRAPHY! Shiba jumps high with Bone Hammer raised, slams down on landing!
				var hop_scale := clampf(aspd, 1.0, 2.5)
				_action_hop_vel = -480.0 * hop_scale
				_action_hop_grav = 2300.0 * hop_scale * hop_scale
				_squash = Vector2(0.76, 1.32)
				_lunge_offset = aim_dir * 7.0
				_swing_kind = "bone_slam"
				_swing_max = clampf(0.34 / hop_scale, 0.16, 0.34)
				_swing_timer = _swing_max
				_pending_shiba_slam = true
				_pending_shiba_slam_dir = aim_dir
			else:
				_lunge_offset = aim_dir * 6.0
				_action_tilt = 0.24 * facing
				_squash = Vector2(1.30, 0.76)
				_swing_kind = "bone_sweep"
				_swing_max = 0.24
				_swing_timer = _swing_max
				arena.execute_shiba_primary(position, aim_dir, false, stats)
		"cat":
			primary_cd = 0.40
			var is_finisher := (primary_combo_step % 4 == 0)
			_lunge_offset = aim_dir * (7.0 if is_finisher else 5.5)
			_action_tilt = (0.30 if is_finisher else 0.20) * _swing_side
			_squash = Vector2(1.32, 0.74)
			_swing_kind = "cat_claw"
			_swing_max = 0.20
			_swing_timer = _swing_max
			arena.execute_cat_primary(position, aim_dir, is_finisher, stats)
		"hamster":
			primary_cd = 0.42
			var is_finisher := (primary_combo_step % 5 == 0)
			# Crisp subtle recoil (never drags sprite behind anchor!)
			_lunge_offset = -aim_dir * (5.0 if is_finisher else 3.0)
			_squash = Vector2(0.78, 1.28) if is_finisher else Vector2(1.22, 0.84)
			_swing_kind = "hamster_muzzle"
			_swing_max = 0.16
			_swing_timer = _swing_max
			arena.execute_hamster_primary(position, aim_dir, is_finisher, hamster_cheek_puff, stats)
			if GameState.has_evolution("evo_hamster_auto_ring") and (primary_combo_step % 3 == 0):
				arena.spawn_hamster_bounce_seeds(position, 12 if hamster_cheek_puff >= 2 else 8)
		"capybara":
			primary_cd = 0.56
			var is_finisher := (primary_combo_step % 3 == 0)
			# Serene head-nod boop launching Yuzu off head!
			_action_tilt = 0.18 * facing
			_squash = Vector2(1.24, 0.80)
			if is_finisher:
				_action_hop_grav = 1450.0
				_action_hop_vel = -220.0
			_swing_kind = "capy_nod"
			_swing_max = 0.24
			_swing_timer = _swing_max
			arena.execute_capybara_primary(position, aim_dir, is_finisher, stats)


func _draw() -> void:
	# Cat Ult: Glowing golden fish summoning magic circle under paws!
	if cat_fish_rain_left > 0:
		var pulse := 1.0 + sin(_time * 12.0) * 0.08
		draw_arc(Vector2(0, 12), 54.0 * pulse, 0.0, TAU, 32, Color("#FFD166", 0.85), 4.0, true)
		draw_arc(Vector2(0, 12), 40.0 * pulse, _time * 4.0, _time * 4.0 + PI * 1.4, 20, Color("#FF8FAB", 0.8), 3.0, true)

	# Shiba tornado 3D volumetric whirlwind funnel visual!
	if shiba_tornado_timer > 0.0:
		var vfx_tex := GameAtlas.get_vfx_tex()
		if vfx_tex != null:
			var pulse := 1.0 + sin(_time * 14.0) * 0.08
			var tsz := 230.0 * pulse
			var uv := GameAtlas.get_vfx_uv("tornado")
			var tex_sz := Vector2(vfx_tex.get_width(), vfx_tex.get_height())
			var src_rect := Rect2(uv.position * tex_sz, uv.size * tex_sz)
			draw_set_transform(Vector2(0, -24.0), sin(_time * 10.0) * 0.12, Vector2(1.0 if int(_time * 14.0) % 2 == 0 else -1.0, 1.0))
			draw_texture_rect_region(vfx_tex, Rect2(-tsz * 0.5, -tsz * 0.5, tsz, tsz), src_rect, Color(1, 1, 1, 0.88))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			for i in range(4):
				var r := 66.0 + i * 28.0 + sin(_time * 18.0 + i) * 8.0
				var a := _time * (11.0 + i * 3.2) * (1.0 if i % 2 == 0 else -1.0)
				var col := Color("#FFD166", 0.68 - i * 0.12) if i % 2 == 0 else Color("#FF8FAB", 0.58 - i * 0.1)
				draw_arc(Vector2.ZERO, r, a, a + PI * 1.45, 24, col, 10.0 - i * 1.6, true)

	# Elastic walking bounce + squash-stretch + leap-slam height!
	var hop_y := _action_hop_y
	var walk_tilt := _action_tilt
	var dyn_squash := _squash
	if spring_air_timer > 0.0:
		var p := 1.0 - (spring_air_timer / spring_air_max)
		hop_y -= sin(p * PI) * 112.0
	elif capy_yuzu_ult_timer > 0.12:
		# Capybara serene levitation during Mega Yuzu charge!
		var cp := 1.0 - ((capy_yuzu_ult_timer - 0.12) / 0.38)
		hop_y -= sin(cp * PI * 0.5) * 34.0
	elif move_dir.length() > 0.1 and cat_box_timer <= 0.0 and _action_hop_y >= 0.0:
		var step_wave := absf(sin(_time * 14.0))
		hop_y -= step_wave * 10.5
		walk_tilt += sin(_time * 14.0) * 0.11 + move_dir.x * 0.09
		# Elastic step squash on landing, stretch at apex!
		dyn_squash = Vector2(
			_squash.x * lerpf(1.10, 0.92, step_wave),
			_squash.y * lerpf(0.90, 1.09, step_wave)
		)

	var expr := "normal"
	if hurt_timer > 0.0: expr = "hurt"
	elif happy_timer > 0.0: expr = "happy"
	elif shiba_anger_stacks >= 2 or is_raging_visual(): expr = "angry"

	var scale_m := 1.28 if shiba_tornado_timer > 0.0 else 1.0
	var yuzu_s := 1.0
	if capy_yuzu_ult_timer > 0.0:
		var p := 1.0 - (capy_yuzu_ult_timer / 0.50)
		yuzu_s = lerpf(1.0, 4.3, minf(1.0, p * 1.45))

	var atk_prog := (1.0 - (_swing_timer / maxf(_swing_max, 0.01))) if _swing_timer > 0.0 else 0.0
	var clamped_lunge := _lunge_offset.limit_length(8.0)
	CartoonRenderer.draw_animal(self, GameState.animal_id, {
		"origin": clamped_lunge,
		"shadow_origin": Vector2.ZERO,
		"time": _time,
		"facing": facing,
		"expression": expr,
		"squash": dyn_squash,
		"scale": scale_m,
		"hop_y": hop_y,
		"flash": hit_flash,
		"anger_stacks": shiba_anger_stacks,
		"cheek_puff": hamster_cheek_puff,
		"in_box": cat_box_timer > 0.0,
		"in_ball": hamster_ball_timer > 0.0,
		"yuzu_scale": yuzu_s,
		"is_raging": is_raging_visual(),
		"roll_angle": _roll_angle,
		"walk_tilt": walk_tilt,
		"move_ratio": move_dir.length(),
		"walk_phase": _walk_phase,
		"look_vec": last_aim_dir if GameState.manual_aim else last_move_dir,
		"attacking": _swing_timer > 0.0,
		"attack_prog": atk_prog,
	})

	# --- ACTION-LINKED ATTACHED LIMB / WEAPON / MUZZLE CHOREOGRAPHY ---
	var body_anchor := clamped_lunge + Vector2(0, hop_y - 4.0)
	if _swing_timer > 0.0 and cat_box_timer <= 0.0:
		var prog := 1.0 - (_swing_timer / maxf(_swing_max, 0.01))
		match _swing_kind:
			"bone_sweep":
				# Shiba physically swings a giant Bone Hammer right from its paws across a 180-deg arc!
				var sa := _swing_angle + lerpf(-1.55, 1.55, prog) * _swing_side
				var bpos := body_anchor + Vector2(cos(sa), sin(sa)) * 34.0
				CartoonRenderer.draw_weapon(self, "bone_club", 3, bpos, sa, 0.0)
			"bone_slam":
				# Shiba holds a HUGE glowing golden Bone Hammer overhead during leap, then smashes downward!
				var lift_a := -PI * 0.5 + lerpf(-0.6, 1.2, prog) * facing
				var bpos := body_anchor + Vector2(cos(lift_a), sin(lift_a)) * 42.0
				CartoonRenderer.draw_weapon(self, "bone_club", 5, bpos, lift_a, 0.0, 1.55)
			"cat_claw":
				# Cat extends a glowing pastel paw swipe directly connected to the claw slash!
				var sa := _swing_angle + lerpf(-1.2, 1.2, prog) * _swing_side
				var ppos := body_anchor + Vector2(cos(sa), sin(sa)) * 38.0
				CartoonRenderer.draw_weapon(self, "cat_paw", 4, ppos, sa, 0.0)
			"hamster_muzzle":
				# Bright comic starburst muzzle flash directly at Hamster's cheeks!
				var mpos := body_anchor + Vector2(cos(_swing_angle), sin(_swing_angle)) * 32.0
				var mr := 22.0 * (1.0 - prog * 0.5)
				draw_circle(mpos, mr, Color("#FFE082", (1.0 - prog) * 0.85))
				draw_circle(mpos, mr * 0.55, Color(1, 1, 1, 1.0 - prog))
			"capy_nod":
				# Golden zen ripple radiating directly from Capybara's head yuzu!
				var yp := body_anchor + Vector2(0, -34.0)
				draw_arc(yp, 12.0 + prog * 34.0, 0.0, TAU, 20, Color("#FFA822", 1.0 - prog), 4.0, true)

	# Directional wind-shear chevron cone during Shiba Roll & Hamster Ball!
	if shiba_roll_timer > 0.0 or hamster_ball_timer > 0.0:
		var rdir := shiba_roll_dir if shiba_roll_timer > 0.0 else hamster_ball_vel.normalized()
		var cone_col := Color("#FFD166", 0.85) if shiba_roll_timer > 0.0 else Color("#7CC6FE", 0.85)
		draw_set_transform(body_anchor, rdir.angle(), Vector2.ONE)
		draw_arc(Vector2(10, 0), 42.0, -0.85, 0.85, 16, cone_col, 7.0, true)
		draw_arc(Vector2(18, 0), 34.0, -0.65, 0.65, 14, Color(1, 1, 1, 0.85), 3.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Hamster Gatling Ult 4-way cheek muzzle flashes!
	if hamster_gatling_timer > 0.0:
		for i in range(4):
			var ga := hamster_gatling_angle + float(i) * (TAU / 4.0)
			var gp := body_anchor + Vector2(cos(ga), sin(ga)) * 36.0
			draw_circle(gp, 11.0, Color("#FFD166", 0.8))
			draw_circle(gp, 5.5, Color.WHITE)

	# Orbiting sweet Boba Tea buff bubbles!
	if boba_buff_timer > 0.0:
		for b in range(5):
			var ba := _time * 5.6 + b * (TAU / 5.0)
			var bp := body_anchor + Vector2(cos(ba) * 40.0, -2.0 + sin(ba) * 24.0)
			CartoonRenderer.draw_outlined_circle(self, bp, 5.5, Color("#FF9EB5", 0.88), 1.8)

	if shield > 0.5:
		draw_arc(body_anchor + Vector2(0, 2.0), 42.0, 0.0, TAU, 28, Color("#7CC6FE", 0.84), 3.5, true)


func get_hud_buffs() -> Dictionary:
	var aid := GameState.animal_id
	var active: Array[Dictionary] = []
	if aid == "shiba" and shiba_anger_stacks > 0:
		active.append({
			"id": "shiba_anger",
			"icon": "💢",
			"text": I18n.t("💢 气鼓鼓 ×%d (%.1fs)", "💢 Puffed ×%d (%.1fs)") % [shiba_anger_stacks, shiba_anger_decay],
			"stacks": shiba_anger_stacks,
			"timer": shiba_anger_decay,
			"color": Color("#FF7A6B"),
		})
	elif aid == "hamster":
		var rem := hamster_bubble_count % 20
		var h_txt := (I18n.t("🌻 颊囊 Lv.%d (MAX)", "🌻 Cheeks Lv.%d (MAX)") % hamster_cheek_puff) if hamster_cheek_puff >= 4 else (I18n.t("🌻 颊囊 Lv.%d (%d/20)", "🌻 Cheeks Lv.%d (%d/20)") % [hamster_cheek_puff, rem])
		active.append({
			"id": "hamster_puff",
			"icon": "🌻",
			"text": h_txt,
			"stacks": hamster_cheek_puff,
			"timer": 0.0,
			"color": Color("#FFD166"),
		})
	elif aid == "capybara":
		var ready := capy_passive_cd <= 0.0
		active.append({
			"id": "capy_ping",
			"icon": "🍊",
			"text": I18n.t("🍊 橘子反击 就绪!", "🍊 Yuzu Ding Ready!") if ready else (I18n.t("🍊 橘子反击 %.1fs", "🍊 Yuzu Ding %.1fs") % capy_passive_cd),
			"stacks": 1 if ready else 0,
			"timer": capy_passive_cd,
			"color": Color("#FFA822") if ready else Color("#B8A494"),
		})
	if cat_shadow_buff_timer > 0.0:
		active.append({
			"id": "cat_shadow",
			"icon": "⚡",
			"text": I18n.t("⚡ 疾影爆发 %.1fs", "⚡ Shadow Burst %.1fs") % cat_shadow_buff_timer,
			"stacks": 1,
			"timer": cat_shadow_buff_timer,
			"color": Color("#C5A3FF"),
		})
	if onsen_active_timer > 0.0:
		var sh_s := (I18n.t(" · %d盾", " · %d SH") % int(round(shield))) if shield >= 1.0 else ""
		active.append({
			"id": "onsen",
			"icon": "♨️",
			"text": I18n.t("♨️ 温泉 %.1fs%s", "♨️ Hot Spring %.1fs%s") % [onsen_active_timer, sh_s],
			"stacks": int(round(shield)),
			"timer": onsen_active_timer,
			"color": Color("#64C987"),
		})
	elif shield >= 1.0:
		active.append({
			"id": "shield",
			"icon": "🛡️",
			"text": I18n.t("🛡️ 护盾 %d", "🛡️ Shield %d") % int(round(shield)),
			"stacks": int(round(shield)),
			"timer": 0.0,
			"color": Color("#7CC6FE"),
		})
	if boba_buff_timer > 0.0:
		active.append({
			"id": "boba",
			"icon": "🧋",
			"text": I18n.t("🧋 奶茶超频 %.1fs", "🧋 Boba Boost %.1fs") % boba_buff_timer,
			"stacks": 1,
			"timer": boba_buff_timer,
			"color": Color("#FF8FAB"),
		})
	if hydrant_buff_timer > 0.0:
		active.append({
			"id": "hydrant",
			"icon": "💦",
			"text": I18n.t("💦 水柱加速 %.1fs", "💦 Hydro Speed %.1fs") % hydrant_buff_timer,
			"stacks": 1,
			"timer": hydrant_buff_timer,
			"color": Color("#7CC6FE"),
		})
	if cherry_tailwind_timer > 0.0:
		active.append({
			"id": "cherry",
			"icon": "🌸",
			"text": I18n.t("🌸 樱花顺风 %.1fs", "🌸 Sakura Wind %.1fs") % cherry_tailwind_timer,
			"stacks": 1,
			"timer": cherry_tailwind_timer,
			"color": Color("#FFB5C8"),
		})
	return {
		"animal_id": aid,
		"shiba_anger_stacks": shiba_anger_stacks,
		"shiba_anger_decay": shiba_anger_decay,
		"hamster_cheek_puff": hamster_cheek_puff,
		"hamster_bubble_progress": hamster_bubble_count % 20,
		"capy_passive_cd": capy_passive_cd,
		"cat_shadow_buff_timer": cat_shadow_buff_timer,
		"shield": shield,
		"onsen_timer": onsen_active_timer,
		"in_onsen": in_onsen,
		"boba_timer": boba_buff_timer,
		"hydrant_timer": hydrant_buff_timer,
		"cherry_tailwind_timer": cherry_tailwind_timer,
		"active": active,
	}
