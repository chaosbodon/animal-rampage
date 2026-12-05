class_name StampedeBuddy
extends Node2D

var buddy_id: String = "hedgehog"
var level: int = 1
var slot_index: int = 0

var _time: float = 0.0
var _cd: float = 0.8
var _facing: float = 1.0
var _squash: Vector2 = Vector2.ONE
var _action_flash: float = 0.0
var _dash_target: Vector2 = Vector2.ZERO
var _dash_timer: float = 0.0
var _idle_redraw_accum: float = 0.0

static var _crown_pts: PackedVector2Array = PackedVector2Array([
	Vector2(-7, -25), Vector2(-9, -35), Vector2(-2, -30),
	Vector2(0, -38), Vector2(2, -30), Vector2(9, -35), Vector2(7, -25)
])


func setup(p_id: String, p_level: int, p_slot: int, start_pos: Vector2) -> void:
	buddy_id = p_id
	level = p_level
	slot_index = p_slot
	position = start_pos
	_time = float(p_slot) * 1.1
	_cd = 0.4 + float(p_slot) * 0.25


func trigger_team_dash(target_pos: Vector2) -> void:
	_dash_target = target_pos
	_dash_timer = 0.28
	_squash = Vector2(1.38, 0.68)
	_action_flash = 0.35


func step_buddy(delta: float, leader_pos: Vector2, leader_dir: Vector2, total_buddies: int, stats: Dictionary, fever_mult: float, momentum_mult: float, arena: Node) -> void:
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 10.0))
	if _action_flash > 0.0:
		_action_flash = maxf(0.0, _action_flash - delta)

	# Follow smoothly behind leader in a lively fan parade formation!
	var back_dir := -leader_dir.normalized() if leader_dir.length() > 0.1 else Vector2.LEFT
	var spread := (float(slot_index) - float(total_buddies - 1) * 0.5) * 0.68
	var form_offset := back_dir.rotated(spread) * (76.0 + float(slot_index % 2) * 20.0)
	var desired := leader_pos + form_offset

	if _dash_timer > 0.0:
		_dash_timer -= delta
		position = position.lerp(_dash_target, minf(1.0, delta * 14.0))
	else:
		var to_d := desired - position
		if to_d.length() > 5.0:
			position += to_d * minf(1.0, delta * 6.5)
			if absf(to_d.x) > 3.0:
				_facing = 1.0 if to_d.x >= 0.0 else -1.0

	var bdata: Dictionary = DataCatalog.BUDDIES[buddy_id]
	# Controlled smooth growth (Lv.1 -> Lv.5 = ~2.4x total power, so Hero stays #1 DPS at 60-65%!)
	var lv_cd_mult := 1.0 - float(level - 1) * 0.05
	# Buddies surge at full rhythm when YOU are actively moving/kiting (momentum_mult 0.35..1.0)!
	var haste := float(stats["buddy_haste"]) * fever_mult * momentum_mult
	_cd -= delta * haste

	if _cd <= 0.0:
		var nearest: NoiseEnemy = arena.find_nearest_enemy(position, 480.0)
		if nearest != null:
			_cd = maxf(0.95, float(bdata["cooldown"]) * lv_cd_mult)
			_squash = Vector2(1.32, 0.72)
			_action_flash = 0.25
			_facing = 1.0 if nearest.position.x >= position.x else -1.0
			var dmg := float(bdata["damage"]) * (1.0 + float(level - 1) * 0.16) * float(stats["damage"])
			var awakened := (level >= GameState.MAX_BUDDY_LEVEL)
			if buddy_id == "panda":
				_dash_target = nearest.position
				_dash_timer = 0.26
			arena.execute_buddy_skill(buddy_id, position, nearest.position, dmg, level, awakened, stats)

	var active_anim := (_dash_timer > 0.0 or _action_flash > 0.0 or _squash.distance_squared_to(Vector2.ONE) > 0.0004)
	if active_anim:
		_idle_redraw_accum = 0.0
		queue_redraw()
	else:
		_idle_redraw_accum += delta
		if _idle_redraw_accum >= 0.0333:
			_idle_redraw_accum = 0.0
			queue_redraw()


func _draw() -> void:
	var hop := -absf(sin(_time * 9.5)) * 8.5
	var tilt := sin(_time * 9.5) * 0.11
	var awakened := (level >= GameState.MAX_BUDDY_LEVEL)
	var sc := 1.18 if awakened else 0.98
	var spin_roll := _time * 24.0 if (_dash_timer > 0.0 or (_action_flash > 0.0 and buddy_id == "hedgehog")) else 0.0
	var atlas_tex := GameAtlas.get_main_tex()

	# Soft grounded shadow
	draw_circle(Vector2(0, 17 * sc), 13.0 * sc, Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, 0.18))

	draw_set_transform(Vector2(0, hop), tilt + spin_roll, Vector2(_squash.x * sc * _facing, _squash.y * sc))

	# Awakened golden star halo!
	if awakened:
		draw_circle(Vector2(0, -2), 27.0, Color("#FFD166", 0.26))
		draw_arc(Vector2(0, -2), 27.0, 0.0, TAU, 20, Color("#FFB703", 0.88), 2.5, false)

	if atlas_tex != null:
		var sz := 54.0
		var mod := Color(1.18, 1.14, 1.06, 1.0) if _action_flash > 0.0 else Color.WHITE
		var uv := GameAtlas.get_uv("buddy_" + buddy_id)
		var tex_sz := Vector2(atlas_tex.get_width(), atlas_tex.get_height())
		var src_rect := Rect2(uv.position * tex_sz, uv.size * tex_sz)
		draw_texture_rect_region(atlas_tex, Rect2(-sz * 0.5, -sz * 0.5 - 4.0, sz, sz), src_rect, mod)
	else:
		draw_circle(Vector2.ZERO, 16.0, Color("#FFD166"))

	# Golden star crown on Awakened Lv.5 buddies!
	if awakened:
		CartoonRenderer.draw_outlined_poly(self, _crown_pts, Color("#FFD166"), 2.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
