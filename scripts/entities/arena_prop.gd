class_name ArenaProp
extends Node2D

var prop_type: String = "box" # "box", "hydrant", "bike", "spring", "boba", "taxi", "cherry_tree", "noise_tower", "onsen", "planter", "supply_van", "extraction_gate", "street_shrine"
var hp: float = 28.0
var max_hp: float = 28.0
var radius: float = 24.0
var destroyed: bool = false

# Bowling bike / skidding taxi state
var slide_velocity: Vector2 = Vector2.ZERO
var slide_active: bool = false
var slide_life: float = 0.0
var slide_damage_mult: float = 1.0
var slide_hit_ids: Dictionary = {}
var taxi_exploded: bool = false

# Reusable cooldowns (spring & cherry tree)
var action_cooldown: float = 0.0
var uses_left: int = 3

# Noise Tower pulsing timer, Sonic Shield & district title
var tower_pulse_timer: float = 1.6
var tower_label: String = "📢 Noise Tower! Smash It!"
var shield_active: bool = false
var shield_break_flash: float = 0.0

# Onsen (Capybara active skill!)
var onsen_life: float = 5.0
var onsen_tick: float = 0.0

var _time: float = 0.0
var _hit_flash: float = 0.0
var _kick_cache_frame: int = -1
var _kick_cache_tver: int = -1
var _kick_cache_ppos: Vector2 = Vector2.INF
var _kick_cache_res: Dictionary = {"dir": Vector2.RIGHT, "snapped_tower": null}


func release_to_pool() -> void:
	destroyed = true
	visible = false
	slide_active = false
	taxi_exploded = false
	slide_hit_ids.clear()
	z_index = 0


func setup(p_type: String, pos: Vector2, tower_hp_scale: float = 1.0) -> void:
	visible = true
	z_index = 0
	prop_type = p_type
	position = pos
	_time = randf() * 5.0
	destroyed = false
	slide_velocity = Vector2.ZERO
	slide_active = false
	slide_life = 0.0
	slide_damage_mult = 1.0
	slide_hit_ids.clear()
	taxi_exploded = false
	action_cooldown = 0.0
	uses_left = 3
	tower_pulse_timer = 1.6
	tower_label = I18n.t("📢 噪音基站! 砸烂它!", "📢 Noise Tower! Smash It!")
	shield_active = false
	shield_break_flash = 0.0
	onsen_life = 5.0
	onsen_tick = 0.0
	_hit_flash = 0.0
	_kick_cache_frame = -1
	_kick_cache_tver = -1
	match prop_type:
		"box":
			max_hp = 26.0
			radius = 24.0
		"hydrant":
			max_hp = 24.0
			radius = 22.0
		"bike":
			max_hp = 35.0
			radius = 26.0
		"taxi":
			max_hp = 55.0
			radius = 36.0
		"cherry_tree":
			max_hp = 9999.0
			radius = 40.0
			uses_left = 4
		"noise_tower":
			max_hp = 520.0 * tower_hp_scale
			radius = 44.0
			shield_active = true
			shield_break_flash = 0.0
		"spring":
			max_hp = 9999.0
			radius = 26.0
			uses_left = 4
		"boba":
			max_hp = 9999.0
			radius = 24.0
		"onsen":
			max_hp = 9999.0
			radius = 122.0
			onsen_life = 4.4
			z_index = -3
		"planter":
			max_hp = 9999.0
			radius = 34.0
		"supply_van":
			max_hp = 9999.0
			radius = 46.0
			uses_left = 1
		"extraction_gate":
			max_hp = 9999.0
			radius = 56.0
			uses_left = 1
		"street_shrine":
			max_hp = 9999.0
			radius = 40.0
			uses_left = 1
	hp = max_hp


func launch_slide(dir: Vector2, speed: float, dmg_mult: float = 1.0) -> void:
	if not (prop_type in ["bike", "taxi"]):
		return
	slide_active = true
	slide_velocity = dir.normalized() * speed
	slide_life = 1.65 if prop_type == "taxi" else 1.9
	slide_damage_mult = dmg_mult
	slide_hit_ids.clear()


func take_damage(amount: float) -> bool:
	if prop_type in ["spring", "boba", "onsen", "cherry_tree", "planter", "supply_van", "extraction_gate", "street_shrine"] or destroyed:
		return false
	var eff_dmg := amount
	if prop_type == "noise_tower" and shield_active:
		eff_dmg *= (1.0 - BalanceConfig.TOWER_SHIELD_DR)
	hp -= eff_dmg
	_hit_flash = 0.16
	if hp <= 0.0:
		destroyed = true
		return true
	return false


func break_shield(bonus_dmg: float = 0.0) -> bool:
	if prop_type != "noise_tower" or destroyed:
		return false
	shield_active = false
	shield_break_flash = 0.65
	_hit_flash = 0.28
	if bonus_dmg > 0.0:
		hp -= bonus_dmg
		if hp <= 0.0:
			destroyed = true
			return true
	return false


func step_prop(delta: float) -> void:
	_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)
	if shield_break_flash > 0.0:
		shield_break_flash = maxf(0.0, shield_break_flash - delta)
	if action_cooldown > 0.0:
		action_cooldown = maxf(0.0, action_cooldown - delta)

	if prop_type == "onsen":
		onsen_life -= delta
		onsen_tick -= delta
		if onsen_life <= 0.0:
			destroyed = true

	if prop_type == "noise_tower":
		tower_pulse_timer -= delta

	if slide_active:
		slide_life -= delta
		position += slide_velocity * delta
		slide_velocity *= pow(0.68, delta)
		if slide_life <= 0.0 or slide_velocity.length() < 95.0:
			if prop_type == "taxi":
				taxi_exploded = true
			slide_active = false
			destroyed = true
	# Rendered centrally by ArenaBatchRenderer (1 GPU draw call for all props!)


func _draw() -> void:
	pass
