class_name PickupItem
extends Node2D

var kind: String = "bubble" # "bubble", "big_bubble", "snack", "fish", "magnet", "chest", "coin"
var coin_value: int = 0
var xp_value: float = 4.0
var heal_value: float = 0.0
var magnet_locked: bool = false
var _time: float = 0.0
var _pop_vel: Vector2 = Vector2.ZERO


func release_to_pool() -> void:
	visible = false
	magnet_locked = false


func setup(p_kind: String, pos: Vector2, c_val: int = 0, x_val: float = 4.0, h_val: float = 0.0) -> void:
	visible = true
	kind = p_kind
	position = pos
	coin_value = c_val
	xp_value = x_val
	heal_value = h_val
	magnet_locked = false
	var a := randf() * TAU
	_pop_vel = Vector2(cos(a), sin(a)) * randf_range(65.0, 155.0)
	_time = randf() * 6.0


func step_pickup(delta: float) -> void:
	_time += delta
	if _pop_vel.length_squared() > 4.0:
		position += _pop_vel * delta
		_pop_vel *= pow(0.05, delta)
	# Rendered centrally by ArenaBatchRenderer (1 GPU draw call for all pickups!)


func _draw() -> void:
	pass
