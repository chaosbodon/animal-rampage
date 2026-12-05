class_name ArtAssets
extends RefCounted

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func release_keys(keys: Array[String]) -> void:
	for k in keys:
		_cache.erase(k)

const PATHS := {
	"app_icon": "res://assets/art/app_icon.png",
	"bg_title": "res://assets/art/bg_title.png",
	"bg_victory": "res://assets/art/bg_victory.png",
	"hero_shiba": "res://assets/art/anim/hero_shiba_idle.png",
	"hero_cat": "res://assets/art/anim/hero_cat_idle.png",
	"hero_hamster": "res://assets/art/anim/hero_hamster_idle.png",
	"hero_capybara": "res://assets/art/anim/hero_capybara_idle.png",
	"hero_shiba_idle": "res://assets/art/anim/hero_shiba_idle.png",
	"hero_shiba_blink": "res://assets/art/anim/hero_shiba_blink.png",
	"hero_shiba_happy": "res://assets/art/anim/hero_shiba_happy.png",
	"hero_shiba_hurt": "res://assets/art/anim/hero_shiba_hurt.png",
	"hero_shiba_angry": "res://assets/art/anim/hero_shiba_angry.png",
	"hero_cat_idle": "res://assets/art/anim/hero_cat_idle.png",
	"hero_cat_blink": "res://assets/art/anim/hero_cat_blink.png",
	"hero_cat_happy": "res://assets/art/anim/hero_cat_happy.png",
	"hero_cat_hurt": "res://assets/art/anim/hero_cat_hurt.png",
	"hero_cat_angry": "res://assets/art/anim/hero_cat_angry.png",
	"hero_hamster_idle": "res://assets/art/anim/hero_hamster_idle.png",
	"hero_hamster_blink": "res://assets/art/anim/hero_hamster_blink.png",
	"hero_hamster_happy": "res://assets/art/anim/hero_hamster_happy.png",
	"hero_hamster_hurt": "res://assets/art/anim/hero_hamster_hurt.png",
	"hero_hamster_angry": "res://assets/art/anim/hero_hamster_angry.png",
	"hero_capybara_idle": "res://assets/art/anim/hero_capybara_idle.png",
	"hero_capybara_blink": "res://assets/art/anim/hero_capybara_blink.png",
	"hero_capybara_happy": "res://assets/art/anim/hero_capybara_happy.png",
	"hero_capybara_hurt": "res://assets/art/anim/hero_capybara_hurt.png",
	"hero_capybara_angry": "res://assets/art/anim/hero_capybara_angry.png",
	"buddy_hedgehog": "res://assets/art/buddy_hedgehog.png",
	"buddy_frog": "res://assets/art/buddy_frog.png",
	"buddy_bunny": "res://assets/art/buddy_bunny.png",
	"buddy_duck": "res://assets/art/buddy_duck.png",
	"buddy_panda": "res://assets/art/buddy_panda.png",
	"buddy_fox": "res://assets/art/buddy_fox.png",
	"enemy_alarm": "res://assets/art/enemy_alarm.png",
	"enemy_megaphone": "res://assets/art/enemy_megaphone.png",
	"enemy_drill": "res://assets/art/enemy_drill.png",
	"enemy_coffee": "res://assets/art/enemy_coffee.png",
	"enemy_scooter": "res://assets/art/enemy_scooter.png",
	"enemy_traffic": "res://assets/art/enemy_traffic.png",
	"enemy_speaker": "res://assets/art/enemy_speaker.png",
	"enemy_barrier": "res://assets/art/enemy_barrier.png",
	"enemy_dancer_speaker": "res://assets/art/enemy_dancer_speaker.png",
	"enemy_drone": "res://assets/art/enemy_drone.png",
	"enemy_sprinkler": "res://assets/art/enemy_sprinkler.png",
	"enemy_boss_boombox": "res://assets/art/enemy_boss_boombox.png",
	"enemy_boss_roller": "res://assets/art/enemy_boss_roller.png",
	"enemy_boss_subway": "res://assets/art/enemy_boss_subway.png",
	"prop_box": "res://assets/art/prop_box.svg",
	"prop_hydrant": "res://assets/art/prop_hydrant.svg",
	"prop_bike": "res://assets/art/prop_bike.svg",
	"prop_spring": "res://assets/art/prop_spring.svg",
	"prop_boba": "res://assets/art/prop_boba.svg",
	"vfx_slash": "res://assets/art/vfx/vfx_slash.png",
	"vfx_impact": "res://assets/art/vfx/vfx_impact.png",
	"vfx_tornado": "res://assets/art/vfx/vfx_tornado.png",
	"vfx_nova": "res://assets/art/vfx/vfx_nova.png",
	"vfx_mandala": "res://assets/art/vfx/vfx_mandala.png",
	"vfx_sakura": "res://assets/art/vfx/vfx_sakura.png",
	"vfx_bolt_pillar": "res://assets/art/vfx/vfx_bolt_pillar.png",
	"vfx_cross_slash": "res://assets/art/vfx/vfx_cross_slash.png",
	"vfx_fusion_dome": "res://assets/art/vfx/vfx_fusion_dome.png",
	"vfx_ground_crack": "res://assets/art/vfx/vfx_ground_crack.png",
	"vfx_claw_arc": "res://assets/art/vfx/vfx_claw_arc.png",
	"vfx_fire_burst": "res://assets/art/vfx/vfx_fire_burst.png",
	"vfx_volt_arc": "res://assets/art/vfx/vfx_volt_arc.png",
	"vfx_zen_wave": "res://assets/art/vfx/vfx_zen_wave.png",
	"vfx_hit_flash": "res://assets/art/vfx/vfx_hit_flash.png",
}


static func get_tex(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	if not PATHS.has(key):
		return null
	var path: String = PATHS[key]
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_cache[key] = tex
	return tex


static func get_hero_tex(animal_id: String) -> Texture2D:
	return get_tex("hero_" + animal_id)


static func get_hero_expr_tex(animal_id: String, expr_state: String) -> Texture2D:
	var t := get_tex("hero_%s_%s" % [animal_id, expr_state])
	return t if t != null else get_hero_tex(animal_id)


static func get_buddy_tex(buddy_id: String) -> Texture2D:
	return get_tex("buddy_" + buddy_id)


static func get_enemy_tex(enemy_type: String) -> Texture2D:
	var key := "enemy_" + enemy_type
	if _cache.has(key):
		return _cache[key]
	if enemy_type == "boss_crane":
		var tex := ImageTexture.create_from_image(GameAtlas.bake_enemy_boss_crane_image(192))
		_cache[key] = tex
		return tex
	return get_tex(key)


static func get_prop_tex(prop_type: String) -> Texture2D:
	return get_tex("prop_" + prop_type)


static func get_vfx_tex(kind: String) -> Texture2D:
	return get_tex("vfx_" + kind)
