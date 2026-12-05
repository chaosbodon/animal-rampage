class_name ArenaBatchRenderer
extends RefCounted

var _ground_batcher: QuadBatcher = QuadBatcher.new(512)
var _decal_batcher: QuadBatcher = QuadBatcher.new(16)
var _world_batcher: QuadBatcher = QuadBatcher.new(1024)
var last_ground_quads: int = 0
var last_world_quads: int = 0
var _y_nodes: Array[Node2D] = [] # Zero-allocation reusable flat Y-sort buffer!
var _visible_enemies: Array[NoiseEnemy] = [] # Reusable visible-enemy list for HP/status overlay pass
var _label_size_cache: Dictionary = {} # String -> Vector2
var _enemy_uv_cache: Dictionary = {} # enemy_type -> Rect2
var _prop_uv_cache: Dictionary = {} # prop_type -> Rect2
var _pickup_uv_cache: Dictionary = {} # kind -> Rect2
var _proj_uv_cache: Dictionary = {} # style -> Rect2
var _uv_cache_tex: Texture2D = null

var _wt_pos: PackedVector2Array = PackedVector2Array()
var _wt_text: Array[String] = []
var _wt_col: PackedColorArray = PackedColorArray()
var _wt_size: PackedInt32Array = PackedInt32Array()
var _wt_count: int = 0

const ENEMY_BASE_SIZES := {
	"coffee": 72.0,
	"traffic": 74.0,
	"scooter": 68.0,
	"barrier": 74.0,
	"dancer_speaker": 70.0,
	"drone": 64.0,
	"sprinkler": 78.0,
	"boss_boombox": 112.0,
	"boss_roller": 118.0,
	"boss_crane": 122.0,
	"boss_subway": 128.0,
}


func _get_cached_text_size(font: Font, txt: String, fsize: int) -> Vector2:
	var key := str(fsize) + ":" + txt
	if _label_size_cache.has(key):
		return _label_size_cache[key]
	if _label_size_cache.size() > 96:
		_label_size_cache.clear()
	var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	_label_size_cache[key] = sz
	return sz


func _push_world_text(pos: Vector2, text: String, col: Color, fsize: int) -> void:
	if _wt_count >= _wt_pos.size():
		var next_cap := maxi(16, _wt_pos.size() * 2)
		_wt_pos.resize(next_cap)
		_wt_text.resize(next_cap)
		_wt_col.resize(next_cap)
		_wt_size.resize(next_cap)
	_wt_pos[_wt_count] = pos
	_wt_text[_wt_count] = text
	_wt_col[_wt_count] = col
	_wt_size[_wt_count] = fsize
	_wt_count += 1


func _ensure_uv_caches(main_tex: Texture2D) -> void:
	if _uv_cache_tex == main_tex and main_tex != null:
		return
	_uv_cache_tex = main_tex
	_enemy_uv_cache.clear()
	_prop_uv_cache.clear()
	_pickup_uv_cache.clear()
	_proj_uv_cache.clear()
	for pk in ["bubble", "big_bubble", "snack", "fish", "magnet", "chest", "coin"]:
		_pickup_uv_cache[pk] = GameAtlas.get_uv("pickup_" + pk)
	for prk in ["box", "hydrant", "bike", "spring", "boba", "taxi", "cherry_ready", "cherry_cd", "tower_body", "onsen", "planter", "supply_van", "extraction_gate", "street_shrine"]:
		_prop_uv_cache[prk] = GameAtlas.get_uv("prop_" + prk)
	for sj in ["seed", "water", "golden_nut", "yuzu", "hedgehog", "frog_bubble", "duck_gust", "soundwave", "fish_boom", "carrot"]:
		_proj_uv_cache[sj] = GameAtlas.get_uv("proj_" + sj)


# ==============================================================================
# PASS 1 (z = -10): ALL GROUND SHADOWS, AURAS, ONSENS, HAZARDS, CHEVRONS, AIM -> 1 DRAW CALL!
# ==============================================================================

func draw_ground_pass(canvas: CanvasItem, arena: BattleArena, cull_rect: Rect2) -> void:
	var main_tex := GameAtlas.get_main_tex()
	var uv_shadow := GameAtlas.get_uv("shadow_oval")
	var uv_disc := GameAtlas.get_uv("fx_disc")
	var uv_ring := GameAtlas.get_uv("fx_ring")
	var uv_ring_thin := GameAtlas.get_uv("fx_ring_thin")
	var uv_onsen := GameAtlas.get_uv("prop_onsen")
	var uv_white := GameAtlas.get_uv("white_px")

	var b := _ground_batcher
	b.begin()
	var t := GameState.elapsed_time
	var player := arena.player
	var wide_cull := cull_rect.grow(360.0)

	# 1. Onsen Pools + Speaker Buff Auras + Tower Pulse Waves + Prop Ground Shadows & Glow Rings
	for pr in arena._props:
		if not is_instance_valid(pr) or pr.destroyed:
			continue
		var p_cull := wide_cull if pr.prop_type in ["onsen", "noise_tower", "extraction_gate", "street_shrine"] else cull_rect
		if not p_cull.has_point(pr.position):
			continue
		var p := pr.position
		match pr.prop_type:
			"onsen":
				var pulse := 1.0 + sin(pr._time * 4.2) * 0.025
				var sz := 240.0 * pulse
				b.add_quad(p, Vector2(sz, sz), uv_onsen, Color.WHITE, pr._time * 0.15)
				var rip := fmod(pr._time * 0.6, 1.0)
				var rd := 216.0 * (0.3 + rip * 0.65)
				b.add_quad(p, Vector2(rd, rd), uv_ring_thin, Color(1, 1, 1, (1.0 - rip) * 0.72))
				for s in range(5):
					var st := fmod(pr._time * 0.85 + float(s) * 0.29, 1.0)
					var sp := p + Vector2(sin(float(s) * 2.1 + pr._time * 1.4) * 52.0, -st * 58.0 + 18.0)
					var sd := (7.0 + st * 9.0) * 2.0
					b.add_quad(sp, Vector2(sd, sd), uv_disc, Color(1, 1, 1, (1.0 - st) * 0.48))
			"noise_tower":
				var rp := fmod(pr._time * 0.9, 1.0)
				var rd := (44.0 + rp * 115.0) * 2.0
				b.add_quad(p, Vector2(rd, rd * 0.72), uv_ring, Color("#FF5964", (1.0 - rp) * 0.72))
				b.add_quad(p + Vector2(0, 34), Vector2(82, 28), uv_shadow, Color(1, 1, 1, 0.25))
			"taxi":
				b.add_quad(p + Vector2(0, 22), Vector2(78, 24), uv_shadow, Color(1, 1, 1, 0.22))
				if not pr.slide_active:
					var a := 0.35 + sin(pr._time * 6.0) * 0.2
					b.add_quad(p + Vector2(0, 4), Vector2(82, 62), uv_ring_thin, Color("#FFD166", a))
			"cherry_tree":
				b.add_quad(p + Vector2(0, 28), Vector2(70, 24), uv_shadow, Color(1, 1, 1, 0.18))
			"planter":
				b.add_quad(p + Vector2(0, 22), Vector2(74, 24), uv_shadow, Color(1, 1, 1, 0.22))
			"supply_van":
				b.add_quad(p + Vector2(0, 28), Vector2(104, 28), uv_shadow, Color(1, 1, 1, 0.24))
				if pr.uses_left > 0:
					var vp_a := 0.42 + sin(pr._time * 5.5) * 0.22
					b.add_quad(p + Vector2(0, 6), Vector2(126, 86), uv_ring, Color("#64C987", vp_a))
			"extraction_gate":
				b.add_quad(p + Vector2(0, 32), Vector2(120, 34), uv_shadow, Color(1, 1, 1, 0.24))
				var gp := 1.0 + sin(pr._time * 6.0) * 0.08
				b.add_quad(p + Vector2(0, 4), Vector2(162 * gp, 114 * gp), uv_disc, Color("#7ED9B8", 0.24))
				b.add_quad(p + Vector2(0, 4), Vector2(158 * gp, 112 * gp), uv_ring, Color("#FFD166", 0.88))
				b.add_quad(p + Vector2(0, 4), Vector2(126 * gp, 90 * gp), uv_ring_thin, Color("#64C987", 0.92))
			"street_shrine":
				b.add_quad(p + Vector2(0, 26), Vector2(88, 26), uv_shadow, Color(1, 1, 1, 0.22))
				if pr.uses_left > 0:
					var sp_a := 0.44 + sin(pr._time * 5.2) * 0.24
					b.add_quad(p + Vector2(0, 4), Vector2(114, 82), uv_disc, Color("#B983FF", 0.16))
					b.add_quad(p + Vector2(0, 4), Vector2(116, 84), uv_ring, Color("#B983FF", sp_a))
			_:
				b.add_quad(p + Vector2(0, 20), Vector2(44, 16), uv_shadow, Color(1, 1, 1, 0.18))
				if pr.prop_type == "boba":
					b.add_quad(p + Vector2(0, 2), Vector2(54, 42), uv_ring_thin, Color("#FF8FAB", 0.35 + sin(pr._time * 6.0) * 0.2))
				elif pr.prop_type == "bike" and not pr.slide_active:
					b.add_quad(p + Vector2(0, 4), Vector2(60, 46), uv_ring_thin, Color("#7ED9B8", 0.3 + sin(pr._time * 5.0) * 0.16))
				elif pr.prop_type == "spring" and pr.action_cooldown <= 0.0:
					b.add_quad(p + Vector2(0, 4), Vector2(58, 44), uv_ring_thin, Color("#C5A3FF", 0.35 + sin(pr._time * 6.0) * 0.2))

	# 2. Enemy Ground Shadows, Speaker Buff Auras, Elite Auras, Drill Charge Lanes
	for e in arena._enemies:
		if not is_instance_valid(e) or e.dead or not wide_cull.has_point(e.position):
			continue
		var p := e.position
		var sc := 1.38 if e.is_boss else (1.36 if e.is_elite else (0.84 if e.is_fodder else 1.0))
		var can_telegraph := not e.confused and e.stun_timer <= 0.0
		if can_telegraph and e.enemy_type == "drill" and e._drill_state == 1:
			var end_p := p + e._drill_dir * 300.0
			b.add_line(p, end_p, 24.0, Color("#FFD166", 0.50), uv_white)
			b.add_dashed_line(p, end_p, 4.5, 14.0, Color("#FF5964", 0.94), uv_white)
		if can_telegraph and e.enemy_type == "drone" and e.laser_state == 1:
			var l_end := p + e.laser_dir * 520.0
			var l_alpha := 0.55 + sin(e._time * 28.0) * 0.35
			b.add_line(p, l_end, 6.0, Color("#FF5964", l_alpha * 0.45), uv_white)
			b.add_dashed_line(p, l_end, 2.8, 12.0, Color("#FF2A4A", l_alpha), uv_white)
		if can_telegraph and e.enemy_type == "dancer_speaker" and e.tether_targets.size() > 0:
			for ti in range(e.tether_targets.size()):
				var ally := e.tether_targets[ti]
				var expected_gen := e.tether_gens[ti] if ti < e.tether_gens.size() else -1
				if ally != null and is_instance_valid(ally) and not ally.dead and (expected_gen < 0 or ally.spawn_gen == expected_gen):
					b.add_line(p, ally.position, 5.5, Color("#FF8FAB", 0.48), uv_white)
					b.add_dashed_line(p, ally.position, 3.0, 12.0, Color("#FFD166", 0.88), uv_white)
		if can_telegraph and e.is_boss and e.boss_charge_state >= 1:
			if e.enemy_type == "boss_crane":
				var sw_dir := e.boss_charge_dir
				var sw_perp := Vector2(-sw_dir.y, sw_dir.x)
				if e.boss_charge_state == 1:
					b.add_quad(p, Vector2(560.0, 560.0), uv_ring, Color("#FFB703", 0.45))
					b.add_line(p - sw_dir * 280.0, p + sw_dir * 280.0, 32.0, Color("#FFB703", 0.34), uv_white)
					b.add_dashed_line(p - sw_dir * 280.0, p + sw_dir * 280.0, 5.0, 16.0, Color("#FF2A4A", 0.92), uv_white)
					b.add_line(p - sw_perp * 280.0, p + sw_perp * 280.0, 24.0, Color("#FFB703", 0.24), uv_white)
				else:
					b.add_line(p - sw_dir * 280.0, p + sw_dir * 280.0, 14.0, Color("#FF5964", 0.65), uv_white)
			elif e.boss_charge_state == 1:
				var lane_len := 520.0 if e.enemy_type == "boss_subway" else 420.0
				var lane_w := 86.0 if e.enemy_type == "boss_subway" else 76.0
				var end_b := p + e.boss_charge_dir * lane_len
				var lcol := Color("#FF5964") if e.enemy_type == "boss_subway" else Color("#FFB703")
				b.add_line(p, end_b, lane_w, Color(lcol.r, lcol.g, lcol.b, 0.32), uv_white)
				b.add_dashed_line(p, end_b, 6.0, 18.0, Color("#FF2A4A", 0.95), uv_white)
		if not cull_rect.has_point(p):
			continue
		if e.enemy_type == "speaker":
			var pulse := 1.0 + sin(e._time * 7.0) * 0.08
			var sd := 310.0 * pulse
			b.add_quad(p, Vector2(sd, sd), uv_disc, Color("#C5A3FF", 0.12))
			b.add_quad(p, Vector2(sd, sd), uv_ring_thin, Color("#B983FF", 0.55))
		if can_telegraph and e.enemy_type == "barrier":
			var s_dir := e.shield_front_dir
			var s_perp := Vector2(-s_dir.y, s_dir.x)
			var s_center := p + s_dir * (e.radius + 7.0)
			b.add_line(s_center - s_perp * 24.0, s_center + s_perp * 24.0, 9.0, Color("#7CC6FE", 0.85), uv_white)
			b.add_line(s_center - s_perp * 22.0, s_center + s_perp * 22.0, 4.0, Color("#FFFDF8", 0.90), uv_white)
		if e.is_boss and e.boss_phase2:
			var bp := 1.0 + sin(e._time * 12.0) * 0.10
			var bd2 := e.radius * 2.9 * bp
			b.add_quad(p, Vector2(bd2, bd2 * 0.72), uv_disc, Color("#FF5964", 0.24))
			b.add_quad(p, Vector2(bd2, bd2 * 0.72), uv_ring, Color("#FFD166", 0.92))
		if e.is_elite and not e.is_boss:
			var ep := 1.0 + sin(e._time * 8.0) * 0.09
			var ed := e.radius * 2.36 * ep
			b.add_quad(p, Vector2(ed, ed * 0.78), uv_disc, Color("#B983FF", 0.22))
			b.add_quad(p, Vector2(ed, ed * 0.78), uv_ring, Color("#FFD166", 0.88))
		if e.speed_buff_timer > 0.0 and e.enemy_type != "speaker":
			var bd := (e.radius + 5.0) * 2.0
			b.add_quad(p + Vector2(0, 14), Vector2(bd, bd * 0.65), uv_ring_thin, Color("#B983FF", 0.7))
		b.add_quad(p + Vector2(0, 22.0 * sc), Vector2(42.0 * sc, 16.0 * sc), uv_shadow, Color(1, 1, 1, 0.22))

	# 3. Sky-Drop Projectile Ground Target Rings
	for proj in arena._projectiles:
		if not is_instance_valid(proj) or proj.dead:
			continue
		if proj.style in ["fish_meteor", "carrot_bomb"] and cull_rect.has_point(proj.position):
			var prog := 1.0 - clampf(proj.life / maxf(0.01, proj.max_life), 0.0, 1.0)
			var col := Color("#FFD166") if proj.style == "fish_meteor" else Color("#FF8C42")
			var fd := proj.radius * 2.0 * prog
			b.add_quad(proj.position, Vector2(fd, fd * 0.70), uv_disc, Color(col.r, col.g, col.b, 0.24))
			b.add_quad(proj.position, Vector2(proj.radius * 2.0, proj.radius * 1.40), uv_ring, Color(col.r, col.g, col.b, 0.88))

	# 4. BuildEngine Delayed Blast Bomb Telegraphs
	for bm in arena.build_engine._delayed_bombs:
		var bpos: Vector2 = bm["pos"]
		var br: float = float(bm["radius"])
		if not cull_rect.grow(br).has_point(bpos):
			continue
		var bcol: Color = bm["color"]
		var bratio := clampf(1.0 - float(bm["timer"]) / maxf(0.01, float(bm["max_time"])), 0.0, 1.0)
		b.add_quad(bpos, Vector2(br * 2.0, br * 1.36), uv_disc, Color(bcol.r, bcol.g, bcol.b, 0.14 + bratio * 0.16))
		b.add_quad(bpos, Vector2(br * 2.0 * bratio, br * 1.36 * bratio), uv_disc, Color(bcol.r, bcol.g, bcol.b, 0.28 + bratio * 0.22))
		b.add_quad(bpos, Vector2(br * 2.0, br * 1.36), uv_ring, Color(bcol.r, bcol.g, bcol.b, 0.92))

	# 5. Enemy Floor Hazards & Anti-AFK Hazards (2.5D perspective!)
	for ehz in arena._enemy_hazards:
		var epos: Vector2 = ehz["pos"]
		var er: float = float(ehz["radius"])
		if not cull_rect.grow(er).has_point(epos):
			continue
		var ecol: Color = ehz["color"]
		var eratio := clampf(1.0 - float(ehz["timer"]) / maxf(0.01, float(ehz["max_time"])), 0.0, 1.0)
		b.add_quad(epos, Vector2(er * 2.0, er * 1.36), uv_disc, Color(ecol.r, ecol.g, ecol.b, 0.14 + eratio * 0.14))
		b.add_quad(epos, Vector2(er * 2.0 * eratio, er * 1.36 * eratio), uv_disc, Color(ecol.r, ecol.g, ecol.b, 0.28 + eratio * 0.24))
		b.add_quad(epos, Vector2(er * 2.0, er * 1.36), uv_ring, Color(ecol.r, ecol.g, ecol.b, 0.92))

	for hz in arena._afk_hazards:
		var hpos: Vector2 = hz["pos"]
		var hr: float = float(hz["radius"])
		if not cull_rect.grow(hr).has_point(hpos):
			continue
		var ratio := clampf(1.0 - float(hz["timer"]) / maxf(0.01, float(hz["max_time"])), 0.0, 1.0)
		b.add_quad(hpos, Vector2(hr * 2.0, hr * 1.36), uv_disc, Color(1.0, 0.25, 0.30, 0.14 + ratio * 0.16))
		b.add_quad(hpos, Vector2(hr * 2.0 * ratio, hr * 1.36 * ratio), uv_disc, Color(1.0, 0.30, 0.32, 0.28 + ratio * 0.26))
		b.add_quad(hpos, Vector2(hr * 2.0, hr * 1.36), uv_ring, Color(1.0, 0.22, 0.28, 0.92))
		b.add_quad(hpos, Vector2(hr * 2.0 * ratio, hr * 1.36 * ratio), uv_ring_thin, Color("#FFE082", 0.95))

	# 6. Ground Escape Wayfinding Chevrons
	var obj_pos := Vector2.ZERO
	var has_obj := false
	var obj_col := Color("#FFB703")
	if arena._extraction_active and arena._extraction_gate_ref != null and is_instance_valid(arena._extraction_gate_ref) and not arena._extraction_gate_ref.destroyed:
		obj_pos = arena._extraction_gate_ref.position
		has_obj = true
		obj_col = Color("#64C987")
	elif arena._boss_ref != null and is_instance_valid(arena._boss_ref) and not arena._boss_ref.dead:
		obj_pos = arena._boss_ref.position
		has_obj = true
		obj_col = Color("#FF5964")
	elif arena._pre_final_boss_pending and arena._pre_final_boss_van != null and is_instance_valid(arena._pre_final_boss_van) and arena._pre_final_boss_van.uses_left > 0:
		obj_pos = arena._pre_final_boss_van.position
		has_obj = true
		obj_col = Color("#64C987")
	else:
		for pr in arena._active_towers:
			if is_instance_valid(pr) and not pr.destroyed:
				obj_pos = pr.position
				has_obj = true
				break
	if has_obj and player != null:
		var to_obj := obj_pos - player.position
		var dist_obj := to_obj.length()
		if dist_obj > 240.0:
			var dir_o := to_obj / dist_obj
			var perp_o := Vector2(-dir_o.y, dir_o.x)
			var flow := fmod(t * 1.8, 1.0)
			for ci in range(3):
				var step_d := 82.0 + (float(ci) + flow) * 34.0
				var alpha_c := clampf(sin(((float(ci) + flow) / 3.0) * PI), 0.18, 0.88)
				var cp := player.position + dir_o * step_d
				var tip := cp + dir_o * 11.0
				var wing1 := cp - dir_o * 5.0 + perp_o * 12.0
				var wing2 := cp - dir_o * 5.0 - perp_o * 12.0
				var oc := Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, alpha_c * 0.75)
				var fc := Color(obj_col.r, obj_col.g, obj_col.b, alpha_c)
				b.add_line(wing1, tip, 6.2, oc, uv_white)
				b.add_line(wing2, tip, 6.2, oc, uv_white)
				b.add_line(wing1, tip, 3.4, fc, uv_white)
				b.add_line(wing2, tip, 3.4, fc, uv_white)

	# 7. Nearby Vehicle Magnetic Aim-Assist Trajectories
	if player != null:
		arena.prop_grid.query_props_radius(player.position, 165.0, arena._prop_query_buf, false)
		for pr in arena._prop_query_buf:
			if pr.destroyed or pr.slide_active or not (pr.prop_type in ["bike", "taxi"]):
				continue
			if pr.position.distance_squared_to(player.position) < 27225.0: # 165^2
				var aim := arena._compute_vehicle_kick_dir(pr)
				var kdir: Vector2 = aim["dir"]
				var snapped: ArenaProp = aim["snapped_tower"]
				var is_taxi := pr.prop_type == "taxi"
				var start_off := 42.0 if is_taxi else 32.0
				if snapped != null:
					var col := Color("#FF9E44", 0.95) if is_taxi else Color("#FFD166", 0.95)
					b.add_dashed_line(pr.position + kdir * start_off, snapped.position - kdir * (snapped.radius + 8.0), 5.5, 12.0, col, uv_white)
					var lr := (snapped.radius + 11.0 + sin(t * 10.0) * 3.0) * 2.0
					b.add_quad(snapped.position, Vector2(lr, lr * 0.80), uv_ring, col)
				else:
					var col := Color("#FFB703", 0.90) if is_taxi else Color("#4FB894", 0.88)
					var end_p := pr.position + kdir * (130.0 if is_taxi else 105.0)
					b.add_dashed_line(pr.position + kdir * start_off, end_p, 5.0, 10.0, col, uv_white)
					b.add_quad(end_p, Vector2(14.0, 14.0), uv_disc, col)

	last_ground_quads = b.get_quad_count()
	b.flush(canvas.get_canvas_item(), main_tex.get_rid())

	# 8. Ground Impact Decals (Earth-Shatter Cracks & Zen Ripples carved right into the street pavement!)
	if arena.vfx != null:
		var decals: Array = arena.vfx.get_ground_decals()
		if not decals.is_empty():
			var vfx_tex := GameAtlas.get_vfx_tex()
			_decal_batcher.begin()
			for dc in decals:
				var dpos: Vector2 = dc["pos"]
				if not cull_rect.grow(float(dc["size"]) * 0.55).has_point(dpos):
					continue
				var ratio := clampf(float(dc["life"]) / maxf(0.01, float(dc["max_life"])), 0.0, 1.0)
				var alpha := minf(1.0, ratio * 2.4)
				var prog := 1.0 - ratio
				var ease_pop := 1.0 - pow(1.0 - minf(1.0, prog * 5.0), 3.0)
				var sz := float(dc["size"]) * lerpf(0.62, 1.06, ease_pop)
				var tint: Color = dc["tint"]
				tint.a *= alpha
				var uv := GameAtlas.get_vfx_uv(String(dc["kind"]))
				# 2.5D perspective foreshortening (Y = 0.72) so craters sit flat on the street!
				_decal_batcher.add_quad(dpos, Vector2(sz, sz * 0.72), uv, tint, float(dc["rot"]))
			_decal_batcher.flush(canvas.get_canvas_item(), vfx_tex.get_rid())


# ==============================================================================
# PASS 2 (z = 2): ALL PICKUPS + Y-SORTED PROPS/ENEMIES + PROJECTILES + HP/STATUS + MOTES -> 1 DRAW CALL!
# ==============================================================================

func draw_world_pass(canvas: CanvasItem, arena: BattleArena, cull_rect: Rect2) -> void:
	var main_tex := GameAtlas.get_main_tex()
	_ensure_uv_caches(main_tex)
	var uv_disc := GameAtlas.get_uv("fx_disc")
	var uv_ring := GameAtlas.get_uv("fx_ring")
	var uv_ring_thin := GameAtlas.get_uv("fx_ring_thin")
	var uv_crown := GameAtlas.get_uv("fx_crown")
	var uv_mark := GameAtlas.get_uv("fx_mark")
	var uv_bolt := GameAtlas.get_uv("fx_bolt_icon")
	var uv_star := GameAtlas.get_uv("fx_star")
	var uv_pill_l := GameAtlas.get_uv("fx_pill_l")
	var uv_pill_m := GameAtlas.get_uv("fx_pill_m")
	var uv_pill_r := GameAtlas.get_uv("fx_pill_r")
	var uv_white := GameAtlas.get_uv("white_px")

	var uv_pk_bubble: Rect2 = _pickup_uv_cache["bubble"]
	var uv_pk_big_bubble: Rect2 = _pickup_uv_cache["big_bubble"]
	var uv_pk_snack: Rect2 = _pickup_uv_cache["snack"]
	var uv_pk_fish: Rect2 = _pickup_uv_cache["fish"]
	var uv_pk_magnet: Rect2 = _pickup_uv_cache["magnet"]
	var uv_pk_chest: Rect2 = _pickup_uv_cache["chest"]
	var uv_pk_coin: Rect2 = _pickup_uv_cache["coin"]

	var uv_pr_taxi: Rect2 = _prop_uv_cache["taxi"]
	var uv_pr_cherry_ready: Rect2 = _prop_uv_cache["cherry_ready"]
	var uv_pr_cherry_cd: Rect2 = _prop_uv_cache["cherry_cd"]
	var uv_pr_planter: Rect2 = _prop_uv_cache["planter"]
	var uv_pr_van: Rect2 = _prop_uv_cache["supply_van"]
	var uv_pr_gate: Rect2 = _prop_uv_cache["extraction_gate"]
	var uv_pr_shrine: Rect2 = _prop_uv_cache["street_shrine"]
	var uv_pr_tower: Rect2 = _prop_uv_cache["tower_body"]

	var uv_pj_seed: Rect2 = _proj_uv_cache["seed"]
	var uv_pj_water: Rect2 = _proj_uv_cache["water"]
	var uv_pj_nut: Rect2 = _proj_uv_cache["golden_nut"]
	var uv_pj_yuzu: Rect2 = _proj_uv_cache["yuzu"]
	var uv_pj_hog: Rect2 = _proj_uv_cache["hedgehog"]
	var uv_pj_frog: Rect2 = _proj_uv_cache["frog_bubble"]
	var uv_pj_duck: Rect2 = _proj_uv_cache["duck_gust"]
	var uv_pj_wave: Rect2 = _proj_uv_cache["soundwave"]
	var uv_pj_fish: Rect2 = _proj_uv_cache["fish_boom"]
	var uv_pj_carrot: Rect2 = _proj_uv_cache["carrot"]

	var b := _world_batcher
	b.begin()
	var t := GameState.elapsed_time
	var player := arena.player
	var font := UITheme.get_font()

	# 1. ALL Visible Pickups
	for pk in arena._pickups:
		if not is_instance_valid(pk) or not cull_rect.has_point(pk.position):
			continue
		var bob := sin(pk._time * 6.0) * 3.5
		var pos := pk.position + Vector2(0, bob)
		match pk.kind:
			"bubble":
				b.add_quad(pos, Vector2(24, 24), uv_pk_bubble)
			"big_bubble":
				b.add_quad(pos, Vector2(36, 36), uv_pk_big_bubble)
			"snack":
				b.add_quad(pos, Vector2(30, 30), uv_pk_snack)
			"fish":
				b.add_quad(pos, Vector2(38, 24), uv_pk_fish)
			"magnet":
				var sc := 1.0 + sin(pk._time * 8.0) * 0.08
				b.add_quad(pos, Vector2(44 * sc, 44 * sc), uv_pk_magnet)
			"chest":
				var sc := 1.0 + sin(pk._time * 8.0) * 0.08
				b.add_quad(pos, Vector2(54 * sc, 54 * sc), uv_pk_chest)
			"coin":
				var sc := 1.0 + sin(pk._time * 9.0) * 0.08
				b.add_quad(pos, Vector2(28 * sc, 28 * sc), uv_pk_coin)

	# 2. Y-Sorted Props (excluding onsen) + Enemies! (Zero Dictionary allocs + O(N) insertion sort!)
	_y_nodes.clear()
	_visible_enemies.clear()
	var tall_cull := cull_rect.grow(140.0)
	for pr in arena._props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type != "onsen":
			var p_cull := tall_cull if pr.prop_type in ["noise_tower", "supply_van", "extraction_gate", "street_shrine"] else cull_rect
			if p_cull.has_point(pr.position):
				_y_nodes.append(pr)
	for e in arena._enemies:
		if is_instance_valid(e) and not e.dead:
			var e_cull := tall_cull if e.is_boss else cull_rect
			if e_cull.has_point(e.position):
				_y_nodes.append(e)
				_visible_enemies.append(e)
	var yn_cnt := _y_nodes.size()
	for yi in range(1, yn_cnt):
		var key_n := _y_nodes[yi]
		var ky := key_n.position.y
		var yj := yi - 1
		while yj >= 0 and _y_nodes[yj].position.y > ky:
			_y_nodes[yj + 1] = _y_nodes[yj]
			yj -= 1
		_y_nodes[yj + 1] = key_n

	_wt_count = 0

	for node_item in _y_nodes:
		if node_item is NoiseEnemy:
			var e: NoiseEnemy = node_item as NoiseEnemy
			var sc := 1.38 if e.is_boss else (1.36 if e.is_elite else (0.84 if e.is_fodder else 1.0))
			var wobble := sin(e._time * 14.0) * 0.09
			var hop := -absf(sin(e._time * 10.0)) * 4.5
			var flip_x := 1.0 if e._facing >= 0.0 else -1.0
			# True hit-flash encoding: RGB > 1.0 triggers pure blazing white silhouette in _batch_world hit-flash shader!
			var flash_w := clampf(e._flash / 0.12, 0.0, 1.0)
			var mod := Color(1.0 + flash_w * 0.95, 1.0 + flash_w * 0.95, 1.0 + flash_w * 0.95, 1.0) if e._flash > 0.01 else (Color(0.76, 0.90, 1.0, 1.0) if e.slow_timer > 0.0 else Color.WHITE)
			# Crisp perpendicular hit-jitter shudder so every strike visibly rocks the enemy!
			var jitter_off := Vector2.ZERO
			if e._hit_jitter_timer > 0.0:
				var j_amp := (e._hit_jitter_timer / 0.085) * 5.2
				var perp := Vector2(-e._hit_dir.y, e._hit_dir.x)
				jitter_off = perp * (sin(e._time * 110.0) * j_amp) + e._hit_dir * (j_amp * 0.45)
			var base_sz: float = float(ENEMY_BASE_SIZES.get(e.enemy_type, 60.0))
			var uv: Rect2
			if _enemy_uv_cache.has(e.enemy_type):
				uv = _enemy_uv_cache[e.enemy_type]
			else:
				uv = GameAtlas.get_uv("enemy_" + e.enemy_type)
				_enemy_uv_cache[e.enemy_type] = uv
			var draw_w := base_sz * e._squash.x * sc * flip_x
			var draw_h := base_sz * e._squash.y * sc
			b.add_quad(e.position + jitter_off + Vector2(0, hop - 4.0 * sc), Vector2(draw_w, draw_h), uv, mod, wobble)
			if e.slow_timer > 0.0:
				var sd := base_sz * 0.84 * sc
				b.add_quad(e.position + Vector2(0, -2), Vector2(sd, sd), uv_ring_thin, Color("#7CC6FE", 0.72))
		else:
			var pr: ArenaProp = node_item as ArenaProp
			var mov_ang := sin(pr._time * 24.0) * 0.16 if pr.slide_active else 0.0
			match pr.prop_type:
				"taxi":
					var wob := mov_ang + (sin(pr._time * 28.0) * 0.04 if not pr.slide_active else 0.0)
					b.add_quad(pr.position + Vector2(0, -6), Vector2(88, 70), uv_pr_taxi, Color.WHITE, wob)
				"cherry_tree":
					var ready := pr.action_cooldown <= 0.0
					var sway := sin(pr._time * 2.8) * 0.04
					b.add_quad(pr.position + Vector2(0, -14), Vector2(96, 102), uv_pr_cherry_ready if ready else uv_pr_cherry_cd, Color.WHITE, sway)
				"planter":
					b.add_quad(pr.position + Vector2(0, -4), Vector2(74, 74), uv_pr_planter)
				"supply_van":
					var vbob := sin(pr._time * 5.0) * 2.5 if pr.uses_left > 0 else 0.0
					var vmod := Color.WHITE if pr.uses_left > 0 else Color(0.84, 0.84, 0.84, 0.92)
					b.add_quad(pr.position + Vector2(0, -10.0 + vbob), Vector2(118, 92), uv_pr_van, vmod)
					var inter_k := GameState.get_action_key_label("interact")
					var vtxt := I18n.t("🚚 街头补给车! 按 [%s/Y] 逛店(🪙%d)", "🚚 Supply Van! [%s/Y] Shop (🪙%d)") % [inter_k, GameState.quiet_coins]
					if pr.uses_left <= 0:
						vtxt = I18n.t("✅ 本幕货架已买空", "✅ Stock Cleared")
					elif pr.action_cooldown > 0.0:
						vtxt = I18n.t("🚚 稍后可再逛 (%.1fs)", "🚚 Reopens in %.1fs") % pr.action_cooldown
					var vsz := _get_cached_text_size(font, vtxt, 12)
					var vbg := Color("#EEFBF3", 0.96) if pr.uses_left > 0 else Color("#EFEAE4", 0.88)
					b.add_pill(Rect2(pr.position.x - vsz.x * 0.5 - 12.0, pr.position.y - 78.0, vsz.x + 24.0, 22.0), uv_pill_l, uv_pill_m, uv_pill_r, vbg)
					_push_world_text(Vector2(pr.position.x - vsz.x * 0.5, pr.position.y - 62.0), vtxt, UITheme.OUTLINE, 12)
				"extraction_gate":
					var gbob := sin(pr._time * 4.5) * 4.0
					b.add_quad(pr.position + Vector2(0, -18.0 + gbob), Vector2(132, 132), uv_pr_gate, Color.WHITE)
					var gtxt := I18n.t("🌻 阳光大草地出口！冲入获胜！", "🌻 Sunny Meadow Exit! Dash In to Win!")
					var gsz := _get_cached_text_size(font, gtxt, 13)
					b.add_pill(Rect2(pr.position.x - gsz.x * 0.5 - 12.0, pr.position.y - 102.0, gsz.x + 24.0, 24.0), uv_pill_l, uv_pill_m, uv_pill_r, Color("#EEFBF3", 0.97))
					_push_world_text(Vector2(pr.position.x - gsz.x * 0.5, pr.position.y - 85.0), gtxt, Color("#2E8555"), 13)
				"street_shrine":
					var sbob := sin(pr._time * 3.8) * 3.0 if pr.uses_left > 0 else 0.0
					var smod := Color.WHITE if pr.uses_left > 0 else Color(0.80, 0.78, 0.85, 0.88)
					b.add_quad(pr.position + Vector2(0, -12.0 + sbob), Vector2(96, 102), uv_pr_shrine, smod)
					var inter_s := GameState.get_action_key_label("interact")
					var stxt := I18n.t("🔮 黑市神龛! 按 [%s/Y] 祈愿契约", "🔮 Street Shrine! [%s/Y] Pact") % inter_s
					if pr.uses_left <= 0:
						stxt = I18n.t("✅ 神龛契约已完成", "✅ Shrine Complete")
					elif pr.action_cooldown > 0.0:
						stxt = I18n.t("🔮 稍后可再祈愿 (%.1fs)", "🔮 Ready in %.1fs") % pr.action_cooldown
					var s_sz := _get_cached_text_size(font, stxt, 12)
					var sbg := Color("#F7EEFF", 0.96) if pr.uses_left > 0 else Color("#EFEAE4", 0.88)
					b.add_pill(Rect2(pr.position.x - s_sz.x * 0.5 - 12.0, pr.position.y - 82.0, s_sz.x + 24.0, 22.0), uv_pill_l, uv_pill_m, uv_pill_r, sbg)
					_push_world_text(Vector2(pr.position.x - s_sz.x * 0.5, pr.position.y - 66.0), stxt, Color("#6B3FA0") if pr.uses_left > 0 else UITheme.TEXT_MUTED, 12)
				"noise_tower":
					var shake_x := sin(pr._time * 42.0) * 3.0 if pr._hit_flash > 0.0 else 0.0
					var beat := 1.0 + absf(sin(pr._time * 7.5)) * 0.09
					b.add_quad(pr.position + Vector2(shake_x, -18), Vector2(86.0 * beat, 114.0 * (2.0 - beat)), uv_pr_tower)
					if pr.shield_active:
						var sp := 1.0 + sin(pr._time * 6.5) * 0.05
						var sd := 124.0 * sp
						b.add_quad(pr.position + Vector2(0, -14), Vector2(sd, sd), uv_disc, Color("#7CC6FE", 0.22))
						b.add_quad(pr.position + Vector2(0, -14), Vector2(sd, sd), uv_ring, Color("#4FA3E8", 0.92))
					elif pr.shield_break_flash > 0.0:
						var bd := (64.0 + (0.65 - pr.shield_break_flash) * 80.0) * 2.0
						b.add_quad(pr.position + Vector2(0, -14), Vector2(bd, bd), uv_ring, Color("#FFD166", pr.shield_break_flash))
					# Tower HP Bar
					var hp_ratio := clampf(pr.hp / maxf(pr.max_hp, 1.0), 0.0, 1.0)
					var bw := 88.0
					b.add_rect(Rect2(pr.position.x - bw * 0.5, pr.position.y - 88.0, bw, 10.0), uv_white, Color("#4A3528", 0.88))
					b.add_rect(Rect2(pr.position.x - bw * 0.5 + 1.5, pr.position.y - 86.5, (bw - 3.0) * hp_ratio, 7.0), uv_white, Color("#7CC6FE") if pr.shield_active else Color("#FF5964"))
					var tlbl := I18n.tx(pr.tower_label)
					var tsz := _get_cached_text_size(font, tlbl, 13)
					b.add_pill(Rect2(pr.position.x - tsz.x * 0.5 - 12.0, pr.position.y - 117.0, tsz.x + 24.0, 24.0), uv_pill_l, uv_pill_m, uv_pill_r, Color("#FFF2DC", 0.96))
					_push_world_text(Vector2(pr.position.x - tsz.x * 0.5, pr.position.y - 100.0), tlbl, Color("#D93848"), 13)
					var sub_txt := I18n.t("🛡️ 声波护盾(减伤70%) · 撞车 / 降噪≤50dB / 杀护卫破盾!", "🛡️ 70% Shield · Kick Vehicle / ≤50dB / Kill Guard!") if pr.shield_active else I18n.t("💥 护盾已破! 全力拆毁!", "💥 Shield Broken! Smash It!")
					var ssz := _get_cached_text_size(font, sub_txt, 11)
					var sub_bg := Color("#E6F4FF", 0.95) if pr.shield_active else Color("#FFF3CC", 0.96)
					var sub_col := Color("#1E6FA8") if pr.shield_active else Color("#D93848")
					b.add_pill(Rect2(pr.position.x - ssz.x * 0.5 - 10.0, pr.position.y - 142.0, ssz.x + 20.0, 21.0), uv_pill_l, uv_pill_m, uv_pill_r, sub_bg)
					_push_world_text(Vector2(pr.position.x - ssz.x * 0.5, pr.position.y - 127.0), sub_txt, sub_col, 11)
				_:
					var hp_r := clampf(pr.hp / maxf(pr.max_hp, 1.0), 0.0, 1.0)
					var bob := sin(pr._time * 5.0) * 3.0 if pr.prop_type == "boba" else 0.0
					var sh_x := sin(pr._time * 44.0) * 2.5 if (pr.prop_type in ["box", "hydrant"] and hp_r < 0.99) else 0.0
					var sz := 62.0 if pr.prop_type == "bike" else 56.0
					var pr_uv: Rect2 = _prop_uv_cache.get(pr.prop_type, uv_white)
					b.add_quad(pr.position + Vector2(sh_x, bob - 4.0), Vector2(sz, sz), pr_uv, Color.WHITE, mov_ang)

	# 3. ALL Visible Projectiles
	var hc_bullets := bool(SaveManager.get_setting("high_contrast_bullets", false)) if SaveManager != null else false
	for proj in arena._projectiles:
		if not is_instance_valid(proj) or proj.dead:
			continue
		if not cull_rect.has_point(proj.position):
			continue
		if proj.is_enemy:
			var halo_s := proj.radius * (3.15 if hc_bullets else 2.55)
			if hc_bullets:
				b.add_quad(proj.position, Vector2(halo_s * 1.18, halo_s * 1.18), uv_disc, Color("#FFFFFF", 0.92))
				b.add_quad(proj.position, Vector2(halo_s * 1.32, halo_s * 1.32), uv_ring, Color("#FF1E42", 0.98))
			else:
				b.add_quad(proj.position, Vector2(halo_s, halo_s), uv_ring_thin, Color("#FF4D6D", 0.55))
		match proj.style:
			"seed":
				b.add_quad(proj.position, Vector2(22, 14), uv_pj_seed, Color.WHITE, proj.velocity.angle())
			"volt_dart":
				var vang := proj.velocity.angle()
				b.add_quad(proj.position, Vector2(26, 26), uv_disc, Color("#5CAEFF", 0.35))
				b.add_quad(proj.position, Vector2(32, 18), uv_pj_fish, Color("#7CC6FE"), vang)
				b.add_quad(proj.position, Vector2(18, 18), uv_bolt, Color("#FFFDF8", 0.92), vang)
			"water":
				b.add_quad(proj.position, Vector2(24, 18), uv_pj_water, proj._color_tint, proj.velocity.angle())
			"golden_nut":
				b.add_quad(proj.position, Vector2(36, 36), uv_pj_nut, Color.WHITE, proj._spin)
			"fish_boomerang":
				b.add_quad(proj.position, Vector2(56, 32), uv_pj_fish, Color.WHITE, proj._spin * 1.1)
			"yuzu_bounce":
				b.add_quad(proj.position, Vector2(32, 32), uv_pj_yuzu, Color.WHITE, proj._spin)
			"hedgehog_ball":
				b.add_quad(proj.position, Vector2(44, 44), uv_pj_hog, Color.WHITE, proj._spin * 1.6)
			"frog_bubble":
				var ps := 38.0 * (1.0 + sin(proj._spin * 0.6) * 0.1)
				b.add_quad(proj.position, Vector2(ps, ps), uv_pj_frog)
			"duck_gust":
				b.add_quad(proj.position, Vector2(88, 88), uv_pj_duck, Color.WHITE, proj.velocity.angle())
			"soundwave":
				var sw := proj.radius * 2.4 * (1.0 + sin(proj._spin * 1.4) * 0.14)
				b.add_quad(proj.position, Vector2(sw, sw), uv_pj_wave)
			"fish_meteor":
				b.add_quad(proj.position + Vector2(0, -proj.meteor_height), Vector2(54, 32), uv_pj_fish, Color.WHITE, PI * 0.5)
			"carrot_bomb":
				b.add_quad(proj.position + Vector2(0, -proj.meteor_height), Vector2(50, 36), uv_pj_carrot, Color.WHITE, PI * 0.5)

	# 4. Enemy HP Bars, Elite Crowns, BD Status Markers (Shock / Mark / Soothe / Stun / Confused)
	for e in _visible_enemies:
		var p := e.position
		var sc := 1.38 if e.is_boss else (1.36 if e.is_elite else (0.84 if e.is_fodder else 1.0))
		if e.is_elite and not e.is_boss:
			b.add_quad(p + Vector2(0, -e.radius - 16.0), Vector2(28, 19), uv_crown)
		if not e.is_boss and (e.hp < e.max_hp or e.is_elite):
			var w := 52.0 if e.is_elite else 38.0
			var ratio := clampf(e.hp / maxf(e.max_hp, 1.0), 0.0, 1.0)
			b.add_rect(Rect2(p.x - w * 0.5, p.y - e.radius - 22.0, w, 6.5), uv_white, Color("#4A3528", 0.76))
			b.add_rect(Rect2(p.x - w * 0.5 + 1.0, p.y - e.radius - 21.0, (w - 2.0) * ratio, 4.5), uv_white, Color("#FFB703") if e.is_elite else Color("#FF7A6B"))
		if e.stun_timer > 0.0:
			var sy := (-32.0 - 10.0) * sc
			for si in range(3):
				var sa := e._time * 7.5 + float(si) * (TAU / 3.0)
				b.add_quad(p + Vector2(cos(sa) * 18.0 * sc, sy + sin(sa) * 5.0), Vector2(12, 12), uv_star, Color("#FFD166"))
		if e.confused:
			var cp := p + Vector2(0.0, (-34.0 - 14.0) * sc)
			b.add_quad(cp, Vector2(24, 24), uv_disc, UITheme.OUTLINE)
			b.add_quad(cp, Vector2(20, 20), uv_disc, Color("#FFFDF8"))
			_push_world_text(cp + Vector2(-4.5, 5.0), "?", Color("#FF5964"), 15)
		if e.has_status("shock"):
			var s_cnt := e.get_status_stacks("shock")
			var pa := 0.75 + sin(e._time * 22.0) * 0.25
			for zi in range(s_cnt):
				var za := e._time * 5.0 + float(zi) * (TAU / float(maxi(1, s_cnt)))
				b.add_quad(p + Vector2(cos(za), sin(za)) * (e.radius + 6.0), Vector2(15, 15), uv_bolt, Color(1, 1, 1, pa))
				var px := (float(zi) - float(s_cnt - 1) * 0.5) * 9.0
				b.add_quad(p + Vector2(px, -e.radius - 28.0), Vector2(7.5, 7.5), uv_disc, Color("#5CAEFF"))
		if e.has_status("mark"):
			var ms := (8.5 + sin(e._time * 14.0) * 1.5) * 2.4
			b.add_quad(p + Vector2(0, -e.radius - 34.0), Vector2(ms, ms), uv_mark)
		if e.has_status("soothe"):
			for fi in range(3):
				var fa := e._time * 3.2 + float(fi) * (TAU / 3.0)
				var fp := p + Vector2(cos(fa) * (e.radius + 7.0), sin(fa) * (e.radius * 0.65) - 6.0)
				b.add_quad(fp, Vector2(8.5, 8.5), uv_disc, Color("#FF9EB5", 0.85))
				b.add_quad(fp, Vector2(4.2, 4.2), uv_disc, Color("#7ED9B8", 0.95))

	# 5. Floating Ambient Sunlight Motes (28 quads batched right in — ZERO separate draw_circle calls!)
	if player != null:
		var biome := arena._current_spatial_biome
		for m in arena._motes:
			var a := 0.38 + sin(t * 2.5 + float(m["phase"])) * 0.2
			var col := Color("#FFFCE6", a) if biome < 2 else Color("#FFD0E0", a + 0.18)
			var md := float(m["r"]) * 2.0
			b.add_quad(player.position + m["offset"], Vector2(md, md), uv_disc, col)

	# 6. Collect & Batch Background Pills for Nearby Prop Prompts & Active Floor Hazard Labels
	if player != null:
		var has_shielded_tower := false
		for tpr in arena._active_towers:
			if is_instance_valid(tpr) and not tpr.destroyed and tpr.shield_active and tpr.position.distance_squared_to(player.position) < 490000.0:
				has_shielded_tower = true
				break
		arena.prop_grid.query_props_radius(player.position, 165.0, arena._prop_query_buf, false)
		for pr in arena._prop_query_buf:
			if pr.destroyed or pr.prop_type in ["onsen", "noise_tower", "planter"]:
				continue
			if pr.position.distance_squared_to(player.position) < 27225.0:
				var label := ""
				var col := UITheme.BUTTER
				if pr.prop_type == "bike" and not pr.slide_active:
					var aim_b := arena._compute_vehicle_kick_dir(pr)
					var sn: ArenaProp = aim_b["snapped_tower"]
					if sn != null:
						label = I18n.t("🎯 锁定基站破盾!", "🎯 Aim: Break Shield!") if sn.shield_active else I18n.t("🎯 锁定基站重击!", "🎯 Aim: Smash Tower!")
						col = Color("#FFD166")
					else:
						label = I18n.t("🚲 踢向基站破盾!", "🚲 Kick at Tower!") if has_shielded_tower else I18n.t("🚲 撞飞保龄球!", "🚲 Bike Bowling!")
						col = UITheme.MINT
				elif pr.prop_type == "taxi" and not pr.slide_active:
					var aim_t := arena._compute_vehicle_kick_dir(pr)
					var sn: ArenaProp = aim_t["snapped_tower"]
					if sn != null:
						label = I18n.t("🎯 锁定基站轰炸破盾!", "🎯 Aim: Taxi Break!") if sn.shield_active else I18n.t("🎯 锁定基站轰炸!", "🎯 Aim: Taxi Blast!")
						col = Color("#FF9E44")
					else:
						label = I18n.t("🚕 撞向基站破盾!", "🚕 Ram into Tower!") if has_shielded_tower else I18n.t("🚕 撞飞小黄车轰炸!", "🚕 Launch Taxi!")
						col = UITheme.BUTTER
				elif pr.prop_type == "cherry_tree" and pr.action_cooldown <= 0.0:
					label = I18n.t("🌸 撞树撒樱花魅惑!", "🌸 Shake Sakura Charm!")
					col = UITheme.PINK
				elif pr.prop_type == "spring" and pr.action_cooldown <= 0.0:
					label = I18n.t("🕳️ 踩上起飞震晕!", "🕳️ Bounce Slam!")
					col = UITheme.LAVENDER
				elif pr.prop_type == "boba":
					label = I18n.t("🧋 喝奶茶超频!", "🧋 Boba Overclock!")
					col = UITheme.PINK
				elif pr.prop_type == "hydrant":
					label = I18n.t("🚒 打爆喷水降噪!", "🚒 Burst to Drop dB!")
					col = UITheme.SKY
				if label != "":
					var tsz := _get_cached_text_size(font, label, 13)
					var bp := pr.position + Vector2(0, -48.0 + sin(t * 6.0) * 3.0)
					b.add_pill(Rect2(bp.x - tsz.x * 0.5 - 12.0, bp.y - 17.0, tsz.x + 24.0, 24.0), uv_pill_l, uv_pill_m, uv_pill_r, Color(col.r, col.g, col.b, 0.94))
					_push_world_text(Vector2(bp.x - tsz.x * 0.5, bp.y), label, UITheme.OUTLINE, 13)

	for hz in arena._afk_hazards:
		var hpos: Vector2 = hz["pos"]
		if not cull_rect.has_point(hpos):
			continue
		var warn_txt := I18n.t("🚫 禁停警告! 快跑!", "🚫 No Parking! Move!")
		var wsz := _get_cached_text_size(font, warn_txt, 13)
		var wp := hpos + Vector2(0.0, -float(hz["radius"]) * 0.68 - 10.0)
		b.add_pill(Rect2(wp.x - wsz.x * 0.5 - 12.0, wp.y - 17.0, wsz.x + 24.0, 24.0), uv_pill_l, uv_pill_m, uv_pill_r, Color("#FF5964", 0.94))
		_push_world_text(Vector2(wp.x - wsz.x * 0.5, wp.y), warn_txt, Color.WHITE, 13)

	for ehz in arena._enemy_hazards:
		var epos: Vector2 = ehz["pos"]
		if not cull_rect.has_point(epos):
			continue
		var elbl := String(ehz["label"])
		var esz := _get_cached_text_size(font, elbl, 13)
		_push_world_text(epos + Vector2(-esz.x * 0.5, 4.0), elbl, ehz["color"], 13)

	# 7. Manual Aim Crosshair & Sightline (rendered ON TOP of enemies & props so reticle is always crystal clear!)
	if GameState.manual_aim and not arena._paused and not arena._draft_open and not arena._shop_open and not arena._shrine_open and not arena._run_ended and arena._victory_celebrate_timer <= 0.0 and player != null:
		var rstick := player.last_rstick_vec
		var mpos := arena.get_mouse_world_pos()
		if rstick.length_squared() > 0.0625 or player.is_using_rstick_aim():
			var rdir := rstick.normalized() if rstick.length_squared() > 0.0625 else player.last_aim_dir
			if rdir.length_squared() < 0.01:
				rdir = player.last_move_dir
			var rlen := 145.0 * clampf(maxf(rstick.length(), 0.75), 0.75, 1.0)
			mpos = player.position + rdir * rlen
		var to_m := mpos - player.position
		if to_m.length_squared() > 1296.0:
			var mdir := to_m.normalized()
			b.add_dashed_line(player.position + mdir * 32.0, mpos - mdir * 16.0, 2.5, 9.0, Color("#FF8FAB", 0.50), uv_white)
		var pr_d := (13.0 + sin(t * 10.0) * 1.5) * 2.0
		b.add_quad(mpos, Vector2(pr_d + 4.0, pr_d + 4.0), uv_ring, UITheme.OUTLINE)
		b.add_quad(mpos, Vector2(pr_d, pr_d), uv_ring_thin, Color("#FF8FAB", 0.95))
		b.add_line(mpos + Vector2(-19, 0), mpos + Vector2(-8, 0), 2.5, Color("#FFD166", 0.95), uv_white)
		b.add_line(mpos + Vector2(8, 0), mpos + Vector2(19, 0), 2.5, Color("#FFD166", 0.95), uv_white)
		b.add_line(mpos + Vector2(0, -19), mpos + Vector2(0, -8), 2.5, Color("#FFD166", 0.95), uv_white)
		b.add_line(mpos + Vector2(0, 8), mpos + Vector2(0, 19), 2.5, Color("#FFD166", 0.95), uv_white)
		b.add_quad(mpos, Vector2(6.0, 6.0), uv_disc, Color("#FFD166"))

	last_world_quads = b.get_quad_count()
	b.flush(canvas.get_canvas_item(), main_tex.get_rid())

	# 7. Crisp World Labels (only the 1-4 visible banners!)
	for wti in range(_wt_count):
		canvas.draw_string(font, _wt_pos[wti], _wt_text[wti], HORIZONTAL_ALIGNMENT_LEFT, -1, _wt_size[wti], _wt_col[wti])
