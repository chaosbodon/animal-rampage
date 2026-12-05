class_name Projectile
extends Node2D

const _RAINBOW := [Color("#7CC6FE"), Color("#FF8FAB"), Color("#FFD166"), Color("#7ED9B8"), Color("#C5A3FF")]

var is_enemy: bool = false
var from_ult: bool = false
var dead: bool = false
var style: String = "seed"
var source_tag: String = ""
var velocity: Vector2 = Vector2.ZERO
var damage: float = 14.0
var knockback: float = 95.0
var is_crit: bool = false
var slow_duration: float = 0.0
var stun_duration: float = 0.0
var pierce: int = 1
var bounces_left: int = 0
var explode_radius: float = 0.0
var hit_ids: Dictionary = {}
var life: float = 1.6
var max_life: float = 1.6
var radius: float = 10.0
var return_target: Node2D = null
var _returning: bool = false
var _spin: float = 0.0
var _color_tint: Color = Color("#7CC6FE")

# Sky-drop meteor/carrot state
var meteor_target: Vector2 = Vector2.ZERO
var meteor_height: float = 0.0
var meteor_impacted: bool = false


func reset_for_pool() -> void:
	z_index = 0
	is_enemy = false
	from_ult = false
	dead = false
	style = "seed"
	source_tag = ""
	velocity = Vector2.ZERO
	damage = 14.0
	knockback = 95.0
	is_crit = false
	slow_duration = 0.0
	stun_duration = 0.0
	pierce = 1
	bounces_left = 0
	explode_radius = 0.0
	hit_ids.clear()
	life = 1.6
	max_life = 1.6
	radius = 10.0
	return_target = null
	_returning = false
	_spin = 0.0
	meteor_target = Vector2.ZERO
	meteor_height = 0.0
	meteor_impacted = false


func release_to_pool() -> void:
	dead = true
	visible = false
	return_target = null
	hit_ids.clear()


func setup_player_proj(
	p_style: String,
	pos: Vector2,
	dir: Vector2,
	speed: float,
	p_damage: float,
	p_kb: float,
	p_crit: bool,
	p_range: float,
	p_pierce: int = 1,
	p_slow: float = 0.0,
	p_owner: Node2D = null,
	p_bounces: int = 0,
	p_explode_r: float = 0.0,
	p_stun: float = 0.0
) -> void:
	reset_for_pool()
	visible = true
	is_enemy = false
	style = p_style
	source_tag = ""
	position = pos
	velocity = dir.normalized() * speed
	damage = p_damage
	knockback = p_kb
	is_crit = p_crit
	pierce = p_pierce
	slow_duration = p_slow
	stun_duration = p_stun
	return_target = p_owner
	bounces_left = p_bounces
	explode_radius = p_explode_r
	max_life = clampf(p_range / maxf(speed, 100.0), 0.45, 2.8)
	match style:
		"fish_boomerang":
			max_life *= 1.7
			radius = 24.0
		"golden_nut":
			radius = 15.0
		"yuzu_bounce":
			radius = 13.0
		"hedgehog_ball":
			radius = 18.0
			max_life = 2.2
		"frog_bubble":
			radius = 19.0
			max_life = 1.45
		"duck_gust":
			radius = 44.0
			max_life = 1.2
		_:
			radius = 9.5
	life = max_life
	_color_tint = _RAINBOW[randi() % _RAINBOW.size()]


func setup_enemy_soundwave(pos: Vector2, dir: Vector2, speed: float, p_damage: float, p_radius: float = 12.0) -> void:
	reset_for_pool()
	visible = true
	is_enemy = true
	style = "soundwave"
	source_tag = ""
	position = pos
	velocity = dir.normalized() * speed
	damage = p_damage
	radius = p_radius
	max_life = 3.2
	life = max_life


func setup_sky_drop(p_style: String, target_pos: Vector2, p_damage: float, p_radius: float = 88.0) -> void:
	reset_for_pool()
	visible = true
	is_enemy = false
	style = p_style
	source_tag = "" # "fish_meteor" or "carrot_bomb"
	meteor_target = target_pos
	position = target_pos
	meteor_height = 480.0
	damage = p_damage
	radius = p_radius
	max_life = 0.62 if p_style == "carrot_bomb" else 0.72
	life = max_life


func step_move(delta: float) -> void:
	life -= delta
	_spin += delta * 16.0

	if style in ["fish_meteor", "carrot_bomb"]:
		var progress := 1.0 - clampf(life / max_life, 0.0, 1.0)
		meteor_height = lerpf(480.0, 0.0, progress * progress)
		if life <= 0.0:
			meteor_impacted = true
		return

	if style == "fish_boomerang":
		var elapsed := max_life - life
		if not _returning and elapsed >= max_life * 0.42:
			_returning = true
			hit_ids.clear()
		if _returning and is_instance_valid(return_target):
			var to_owner := return_target.position - position
			if to_owner.length() < 32.0:
				life = -1.0
				return
			velocity = velocity.lerp(to_owner.normalized() * 680.0, minf(1.0, delta * 9.5))

	position += velocity * delta


func _draw() -> void:
	# Batched by ArenaBatchRenderer into a single GPU draw call!
	pass
