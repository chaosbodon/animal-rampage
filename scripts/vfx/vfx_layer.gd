class_name VFXLayer
extends Node2D

var _particles: Array = []    # {pos, vel, size, color, life, max_life, shape, spin}
var _rings: Array = []        # {pos, r0, r1, color, width, life, max_life, fill, mandala}
var _texts: Array = []        # {pos, vel, text, color, size, life, max_life, bubble, burst}
var _slashes: Array = []      # {pos, angle, radius, spread, color, life, max_life, width}
var _afterimages: Array = []  # {tex, pos, size, flip_x, tint, life, max_life, angle}
var _starbursts: Array = []   # {pos, r, rays, color, life, max_life, rot}
var _puddles: Array = []      # {pos, radius, life, max_life}
var _bolts: Array = []        # {points: PackedVector2Array, color, life, max_life}
var _sprites: Array = []      # {kind, pos, size, rot, spin, tint, scale0, scale1, life, max_life, anchor_y, additive}
var _ground_decals: Array = [] # {kind, pos, size, rot, tint, life, max_life} drawn by ArenaBatchRenderer at z=-10!
var _sparks: Array = []        # Directional velocity-stretched hit spark streaks {pos, vel, len, w, col, life, max_life}
var _scheduled: Array = []     # Delayed multi-layer choreographed VFX calls {delay, cb}
var _batcher: QuadBatcher = QuadBatcher.new(512)
var _vfx_batcher: QuadBatcher = QuadBatcher.new(64)
var _glow_batcher: QuadBatcher = QuadBatcher.new(48)
var _glow_spark_batcher: QuadBatcher = QuadBatcher.new(256)
var _glow_layer: Node2D = null
var _dmg_texts_this_frame: int = 0
var _particle_pool: Array[Dictionary] = []
var _spark_pool: Array[Dictionary] = []
var _text_size_cache: Dictionary = {0: {}, 1: {}}
var _text_size_cache_count: int = 0
var _glow_had_content: bool = false
var _fired_cbs: Array[Callable] = []
const MAX_STARBURSTS := 18
const MAX_BOLTS := 10
const MAX_PUDDLES := 6
const MAX_GROUND_DECALS := 14
const MAX_SPARKS := 90
const MAX_DMG_TEXTS_PER_FRAME := 4
const MAX_TEXT_CACHE := 512


func _ready() -> void:
	# Dedicated additive luminous glow pass (BLEND_MODE_ADD) -> blazing white-hot cores & arcade energy bursts!
	_glow_layer = Node2D.new()
	_glow_layer.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_layer.material = mat
	_glow_layer.draw.connect(_on_draw_glow_layer)
	add_child(_glow_layer)


func get_ground_decals() -> Array:
	return _ground_decals


func step_vfx(delta: float) -> void:
	_dmg_texts_this_frame = 0
	var dirty := false
	var glow_needed := _glow_had_content

	if not _particles.is_empty():
		dirty = true
		var i := 0
		while i < _particles.size():
			var p: Dictionary = _particles[i]
			var life := float(p["life"]) - delta
			if life <= 0.0:
				var last := _particles.size() - 1
				if i != last:
					_particles[i] = _particles[last]
				_particles.pop_back()
				if _particle_pool.size() < BalanceConfig.MAX_VFX_PARTICLES:
					_particle_pool.append(p)
			else:
				p["life"] = life
				p["pos"] = p["pos"] + p["vel"] * delta
				p["vel"] = p["vel"] * pow(0.16, delta)
				p["rot"] = float(p.get("rot", 0.0)) + float(p.get("spin", 0.0)) * delta
				i += 1

	if not _rings.is_empty():
		dirty = true
		var i := 0
		while i < _rings.size():
			var r: Dictionary = _rings[i]
			var life := float(r["life"]) - delta
			if life <= 0.0:
				var last := _rings.size() - 1
				if i != last:
					_rings[i] = _rings[last]
				_rings.pop_back()
			else:
				r["life"] = life
				i += 1

	if not _texts.is_empty():
		dirty = true
		var i := 0
		while i < _texts.size():
			var tx: Dictionary = _texts[i]
			var life := float(tx["life"]) - delta
			if life <= 0.0:
				var last := _texts.size() - 1
				if i != last:
					_texts[i] = _texts[last]
				_texts.pop_back()
			else:
				tx["life"] = life
				tx["pos"] = tx["pos"] + tx["vel"] * delta
				tx["vel"] = tx["vel"] * pow(0.32, delta)
				i += 1

	if not _slashes.is_empty():
		dirty = true
		var i := 0
		while i < _slashes.size():
			var sl: Dictionary = _slashes[i]
			var life := float(sl["life"]) - delta
			if life <= 0.0:
				var last := _slashes.size() - 1
				if i != last:
					_slashes[i] = _slashes[last]
				_slashes.pop_back()
			else:
				sl["life"] = life
				i += 1

	if not _afterimages.is_empty():
		dirty = true
		var i := 0
		while i < _afterimages.size():
			var af: Dictionary = _afterimages[i]
			var life := float(af["life"]) - delta
			if life <= 0.0:
				var last := _afterimages.size() - 1
				if i != last:
					_afterimages[i] = _afterimages[last]
				_afterimages.pop_back()
			else:
				af["life"] = life
				i += 1

	if not _starbursts.is_empty():
		dirty = true
		var i := 0
		while i < _starbursts.size():
			var sb: Dictionary = _starbursts[i]
			var life := float(sb["life"]) - delta
			if life <= 0.0:
				var last := _starbursts.size() - 1
				if i != last:
					_starbursts[i] = _starbursts[last]
				_starbursts.pop_back()
			else:
				sb["life"] = life
				sb["rot"] = float(sb["rot"]) + delta * 4.5
				i += 1

	if not _puddles.is_empty():
		dirty = true
		var i := 0
		while i < _puddles.size():
			var pd: Dictionary = _puddles[i]
			var life := float(pd["life"]) - delta
			if life <= 0.0:
				var last := _puddles.size() - 1
				if i != last:
					_puddles[i] = _puddles[last]
				_puddles.pop_back()
			else:
				pd["life"] = life
				i += 1

	if not _bolts.is_empty():
		dirty = true
		var i := 0
		while i < _bolts.size():
			var bt: Dictionary = _bolts[i]
			var life := float(bt["life"]) - delta
			if life <= 0.0:
				var last := _bolts.size() - 1
				if i != last:
					_bolts[i] = _bolts[last]
				_bolts.pop_back()
			else:
				bt["life"] = life
				i += 1

	if not _sprites.is_empty():
		dirty = true
		var i := 0
		while i < _sprites.size():
			var sp: Dictionary = _sprites[i]
			var life := float(sp["life"]) - delta
			if life <= 0.0:
				var last := _sprites.size() - 1
				if i != last:
					_sprites[i] = _sprites[last]
				_sprites.pop_back()
			else:
				sp["life"] = life
				sp["rot"] = float(sp["rot"]) + float(sp["spin"]) * delta
				if bool(sp.get("additive", false)):
					glow_needed = true
				i += 1

	if not _ground_decals.is_empty():
		var gi := 0
		while gi < _ground_decals.size():
			var dc: Dictionary = _ground_decals[gi]
			var life := float(dc["life"]) - delta
			if life <= 0.0:
				var last := _ground_decals.size() - 1
				if gi != last:
					_ground_decals[gi] = _ground_decals[last]
				_ground_decals.pop_back()
			else:
				dc["life"] = life
				gi += 1

	if not _sparks.is_empty():
		glow_needed = true
		var ski := 0
		while ski < _sparks.size():
			var sk: Dictionary = _sparks[ski]
			var life := float(sk["life"]) - delta
			if life <= 0.0:
				var last := _sparks.size() - 1
				if ski != last:
					_sparks[ski] = _sparks[last]
				_sparks.pop_back()
				if _spark_pool.size() < MAX_SPARKS:
					_spark_pool.append(sk)
			else:
				sk["life"] = life
				sk["pos"] = sk["pos"] + sk["vel"] * delta
				sk["vel"] = sk["vel"] * pow(0.05, delta)
				ski += 1

	if not _scheduled.is_empty():
		_fired_cbs.clear()
		var si := 0
		while si < _scheduled.size():
			var sc_item: Dictionary = _scheduled[si]
			var delay := float(sc_item["delay"]) - delta
			if delay <= 0.0:
				var last := _scheduled.size() - 1
				if si != last:
					_scheduled[si] = _scheduled[last]
				_scheduled.pop_back()
				var fn: Callable = sc_item["cb"]
				if fn.is_valid():
					_fired_cbs.append(fn)
			else:
				sc_item["delay"] = delay
				si += 1
		for fn in _fired_cbs:
			fn.call()
		_fired_cbs.clear()

	if dirty:
		queue_redraw()
	if glow_needed and _glow_layer != null:
		_glow_layer.queue_redraw()


func get_active_puddles() -> Array:
	return _puddles


func _draw() -> void:
	var ci := get_canvas_item()
	var main_tex := GameAtlas.get_main_tex()
	var vfx_tex := GameAtlas.get_vfx_tex()
	var uv_disc := GameAtlas.get_uv("fx_disc")
	var uv_ring := GameAtlas.get_uv("fx_ring")
	var uv_ring_thin := GameAtlas.get_uv("fx_ring_thin")
	var uv_star := GameAtlas.get_uv("fx_star")
	var uv_heart := GameAtlas.get_uv("fx_heart")
	var uv_leaf := GameAtlas.get_uv("fx_leaf")
	var uv_bone := GameAtlas.get_uv("fx_bone")
	var uv_note := GameAtlas.get_uv("fx_note")
	var uv_starburst := GameAtlas.get_uv("fx_starburst")
	var uv_pill_l := GameAtlas.get_uv("fx_pill_l")
	var uv_pill_m := GameAtlas.get_uv("fx_pill_m")
	var uv_pill_r := GameAtlas.get_uv("fx_pill_r")
	var uv_white := GameAtlas.get_uv("white_px")

	# === PASS 1: ALL Puddles + 2.5D Rings + Starbursts + Lightning + Particles + Bubble BGs -> 1 GPU DRAW CALL! ===
	_batcher.begin()

	# 0. Shimmering Cooling Water Puddles
	for pd in _puddles:
		var ratio := clampf(float(pd["life"]) / maxf(0.01, float(pd["max_life"])), 0.0, 1.0)
		var alpha := minf(1.0, ratio * 2.5)
		var pos: Vector2 = pd["pos"]
		var d := float(pd["radius"]) * 2.0
		_batcher.add_quad(pos, Vector2(d, d), uv_disc, Color("#7CC6FE", 0.24 * alpha))
		_batcher.add_quad(pos, Vector2(d * 0.72, d * 0.72), uv_disc, Color("#B6EAFF", 0.22 * alpha))
		_batcher.add_quad(pos, Vector2(d, d), uv_ring_thin, Color("#4FA3E8", 0.58 * alpha))

	# 3. 2.5D Perspective Ground Shockwave Rings (Isometric Y=0.66 depth foreshortening, 0 transforms / 0 Earcut!)
	for r in _rings:
		var t: float = clampf(1.0 - float(r["life"]) / maxf(0.01, float(r["max_life"])), 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 2.5)
		var rad := lerpf(float(r["r0"]), float(r["r1"]), ease_t)
		var col: Color = r["color"]
		var alpha := (1.0 - t) * 0.92
		var pos: Vector2 = r["pos"]
		var sz := Vector2(rad * 2.08, rad * 2.08 * 0.66)
		_batcher.add_quad(pos + Vector2(0, 6.0), sz * 1.02, uv_ring, Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, alpha * 0.28))
		if bool(r.get("fill", false)):
			_batcher.add_quad(pos, sz * 0.96, uv_disc, Color(col.r, col.g, col.b, (1.0 - t) * 0.22))
		_batcher.add_quad(pos, sz, uv_ring, Color(col.r, col.g, col.b, alpha))
		_batcher.add_quad(pos, sz * 0.85, uv_ring_thin, Color(1.0, 1.0, 1.0, alpha * 0.65))
		if bool(r.get("mandala", false)):
			var p_sz := 20.0 * (1.0 - t * 0.5)
			var p_col := Color("#FFD166", alpha)
			for p_i in range(12):
				var pa := t * 2.4 + float(p_i) * (TAU / 12.0)
				var pp := pos + Vector2(cos(pa) * rad, sin(pa) * rad * 0.66)
				_batcher.add_quad(pp, Vector2(p_sz, p_sz * 0.72), uv_disc, p_col)

	# 4. Comic Starbursts (1 rotated textured quad instead of Earcut polygon!)
	for sb in _starbursts:
		var ratio := clampf(float(sb["life"]) / maxf(0.01, float(sb["max_life"])), 0.0, 1.0)
		var r: float = maxf(4.0, float(sb["r"]) * (0.65 + (1.0 - ratio) * 0.7))
		var col: Color = sb["color"]
		col.a = ratio
		_batcher.add_quad(sb["pos"], Vector2(r * 2.2, r * 2.2), uv_starburst, col, float(sb["rot"]))

	# 4.5. Jumping Lightning Chains (batched oriented line quads!)
	for bt in _bolts:
		var ratio := clampf(float(bt["life"]) / maxf(0.01, float(bt["max_life"])), 0.0, 1.0)
		var pts: PackedVector2Array = bt["points"]
		var col: Color = bt["color"]
		var c_glow := Color(col.r, col.g, col.b, ratio * 0.42)
		var c_mid := Color(col.r, col.g, col.b, ratio)
		var c_core := Color(1.0, 1.0, 1.0, ratio * 0.92)
		for bi in range(pts.size() - 1):
			var a := pts[bi]
			var b := pts[bi + 1]
			_batcher.add_line(a, b, 11.0, c_glow, uv_white)
			_batcher.add_line(a, b, 5.0, c_mid, uv_white)
			_batcher.add_line(a, b, 2.2, c_core, uv_white)

	# 5. Rich Particles (100% single-batch textured quads — including SDF musical notes!)
	for p in _particles:
		var ratio := clampf(float(p["life"]) / maxf(0.01, float(p["max_life"])), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = ratio
		var sz := maxf(2.0, float(p["size"]) * (0.45 + 0.55 * ratio))
		var pos: Vector2 = p["pos"]
		if not is_finite(pos.x) or not is_finite(pos.y):
			continue
		var shape: String = String(p["shape"])
		match shape:
			"heart":
				_batcher.add_quad(pos, Vector2(sz * 2.2, sz * 2.2), uv_heart, col)
			"star":
				_batcher.add_quad(pos, Vector2(sz * 2.8, sz * 2.8), uv_star, col)
			"leaf":
				_batcher.add_quad(pos, Vector2(sz * 2.7, sz * 1.5), uv_leaf, col, float(p.get("rot", 0.0)))
			"note":
				_batcher.add_quad(pos, Vector2(sz * 2.4, sz * 2.4), uv_note, col)
			"bone":
				_batcher.add_quad(pos, Vector2(sz * 2.4, sz * 1.15), uv_bone, Color(1, 1, 1, ratio), float(p.get("rot", 0.0)))
			"flame":
				_batcher.add_quad(pos, Vector2(sz * 2.1, sz * 2.1), uv_disc, col)
				_batcher.add_quad(pos + Vector2(0, sz * 0.18), Vector2(sz * 1.15, sz * 1.15), uv_disc, Color(1.0, 0.95, 0.65, ratio))
			_:
				if bool(p.get("outlined", false)):
					_batcher.add_quad(pos, Vector2(sz * 2.35, sz * 2.35), uv_disc, Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, ratio * 0.72))
				_batcher.add_quad(pos, Vector2(sz * 2.0, sz * 2.0), uv_disc, col)

	# 5.5. Batched Hero Afterimages (when backed by GameAtlas!)
	var has_unbatched_afterimages := false
	for af in _afterimages:
		var akey := String(af.get("atlas_key", ""))
		if akey == "":
			has_unbatched_afterimages = true
			continue
		var ratio := clampf(float(af["life"]) / maxf(0.01, float(af["max_life"])), 0.0, 1.0)
		var tint: Color = af["tint"]
		tint.a = ratio * 0.52
		var sz: float = float(af["size"])
		var w := -sz if bool(af["flip_x"]) else sz
		var ang := float(af["angle"])
		var pos: Vector2 = af["pos"] + Vector2(0.0, -8.0).rotated(ang)
		_batcher.add_quad(pos, Vector2(w, sz), GameAtlas.get_uv(akey), tint, ang)

	_batcher.flush(ci, main_tex.get_rid())

	# === PASS 2: Fallback Unbatched Afterimages (only if a custom non-atlas Texture2D was supplied) ===
	if has_unbatched_afterimages:
		for af in _afterimages:
			if String(af.get("atlas_key", "")) != "":
				continue
			var ratio := clampf(float(af["life"]) / maxf(0.01, float(af["max_life"])), 0.0, 1.0)
			var tex: Texture2D = af["tex"]
			if tex == null:
				continue
			var tint: Color = af["tint"]
			tint.a = ratio * 0.52
			var sz: float = float(af["size"])
			var fx: float = -1.0 if bool(af["flip_x"]) else 1.0
			draw_set_transform(af["pos"], float(af["angle"]), Vector2(fx, 1.0))
			draw_texture_rect(tex, Rect2(-sz * 0.5, -sz * 0.5 - 8.0, sz, sz), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# === PASS 3: ALL Studio 3D Volumetric VFX Sprites + Anime Slashes -> 1 SINGLE GPU DRAW CALL! ===
	_vfx_batcher.begin()
	for sl in _slashes:
		var t: float = clampf(1.0 - float(sl["life"]) / maxf(0.01, float(sl["max_life"])), 0.0, 1.0)
		var col: Color = sl["color"]
		var a_alpha := (1.0 - t * t) * 0.96
		var rad := float(sl["radius"]) * (0.86 + t * 0.28)
		var sz := rad * 2.15
		var sl_kind: String = String(sl.get("kind", "slash"))
		var sl_uv := GameAtlas.get_vfx_uv(sl_kind)
		var c_mod := Color.WHITE if sl_kind == "claw_arc" else Color(lerpf(1.0, col.r, 0.35), lerpf(1.0, col.g, 0.35), lerpf(1.0, col.b, 0.35), a_alpha)
		c_mod.a = a_alpha
		var anchor: Variant = sl.get("anchor", null)
		var spos: Vector2 = (anchor as Node2D).position if (anchor != null and is_instance_valid(anchor)) else (sl["pos"] as Vector2)
		var base_ang: float = float(sl["angle"]) + (0.0 if sl_kind == "claw_arc" else PI)
		_vfx_batcher.add_quad(spos, Vector2(sz, sz * 0.88), sl_uv, c_mod, base_ang + (t - 0.5) * 0.26)

	for sp in _sprites:
		var t: float = 1.0 - clampf(float(sp["life"]) / maxf(0.01, float(sp["max_life"])), 0.0, 1.0)
		var kind: String = String(sp["kind"])
		var uv := GameAtlas.get_vfx_uv(kind)
		var ease_pop := 1.0 - pow(1.0 - minf(1.0, t * 2.6), 3.0)
		var sc := lerpf(float(sp["scale0"]), float(sp["scale1"]), ease_pop)
		var alpha := minf(1.0, (1.0 - t) * 2.2)
		var tint: Color = sp["tint"]
		tint.a *= alpha
		var w_base: float = float(sp["size"]) * sc
		var h_base := w_base * GameAtlas.get_vfx_aspect(kind)
		var ay: float = float(sp.get("anchor_y", 0.5))
		_vfx_batcher.add_quad(sp["pos"], Vector2(w_base, h_base), uv, tint, float(sp["rot"]), Vector2(0.5, ay))

	_vfx_batcher.flush(ci, vfx_tex.get_rid())

	if _texts.is_empty():
		return

	# === PASS 3.5: 3-slice Crisp Comic Bubble Pills ABOVE 3D Volumetric VFX (skipped when 0 bubbles!) ===
	var has_bubbles := false
	for tx in _texts:
		if bool(tx.get("bubble", false)):
			if not has_bubbles:
				_batcher.begin()
				has_bubbles = true
			var ratio := clampf(float(tx["life"]) / maxf(0.01, float(tx["max_life"])), 0.0, 1.0)
			var alpha := minf(1.0, ratio * 2.2)
			var pos: Vector2 = tx["pos"]
			var tsize: Vector2 = tx["tsize"]
			var rect := Rect2(pos - Vector2(tsize.x * 0.5 + 14.0, tsize.y + 8.0), tsize + Vector2(28.0, 14.0))
			_batcher.add_pill(rect, uv_pill_l, uv_pill_m, uv_pill_r, Color(1.0, 1.0, 1.0, alpha * 0.97))
	if has_bubbles:
		_batcher.flush(ci, main_tex.get_rid())

	# === PASS 4: Pop-In Outlined Display Damage Numbers (batched settled pass first, then popping/bubbles!) ===
	var ui_font := UITheme.get_font()
	var disp_font := UITheme.get_display_font()
	var has_popping := false
	for tx in _texts:
		if bool(tx.get("bubble", false)):
			continue
		var age := float(tx["max_life"]) - float(tx["life"])
		if age < 0.085:
			var pt := age / 0.085
			if lerpf(1.48, 1.0, 1.0 - pow(1.0 - pt, 3.0)) > 1.02:
				has_popping = true
				continue
		var ratio := clampf(float(tx["life"]) / maxf(0.01, float(tx["max_life"])), 0.0, 1.0)
		var pos: Vector2 = tx["pos"]
		var text: String = String(tx["text"])
		var fsize: int = int(tx["size"])
		var col: Color = tx["color"]
		var alpha := minf(1.0, ratio * 2.4)
		var tsize: Vector2 = tx["tsize"]
		var draw_p := pos - Vector2(tsize.x * 0.5, 0.0)
		draw_string_outline(disp_font, draw_p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 5 if fsize >= 17 else 4, Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, alpha))
		draw_string(disp_font, draw_p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(col.r, col.g, col.b, alpha))

	if has_popping:
		for tx in _texts:
			if bool(tx.get("bubble", false)):
				continue
			var age := float(tx["max_life"]) - float(tx["life"])
			if age >= 0.085:
				continue
			var pt := age / 0.085
			var pop_s := lerpf(1.48, 1.0, 1.0 - pow(1.0 - pt, 3.0))
			if pop_s <= 1.02:
				continue
			var ratio := clampf(float(tx["life"]) / maxf(0.01, float(tx["max_life"])), 0.0, 1.0)
			var pos: Vector2 = tx["pos"]
			var text: String = String(tx["text"])
			var fsize: int = int(tx["size"])
			var col: Color = tx["color"]
			var alpha := minf(1.0, ratio * 2.4)
			var tsize: Vector2 = tx["tsize"]
			draw_set_transform(pos, 0.0, Vector2(pop_s, pop_s))
			var lp := Vector2(-tsize.x * 0.5, 0.0)
			draw_string_outline(disp_font, lp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 5 if fsize >= 17 else 4, Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, alpha))
			draw_string(disp_font, lp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(col.r, col.g, col.b, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if has_bubbles:
		for tx in _texts:
			if not bool(tx.get("bubble", false)):
				continue
			var ratio := clampf(float(tx["life"]) / maxf(0.01, float(tx["max_life"])), 0.0, 1.0)
			var pos: Vector2 = tx["pos"]
			var text: String = String(tx["text"])
			var fsize: int = int(tx["size"])
			var alpha := minf(1.0, ratio * 2.4)
			var tsize: Vector2 = tx["tsize"]
			draw_string(ui_font, pos + Vector2(-tsize.x * 0.5, -2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(UITheme.OUTLINE.r, UITheme.OUTLINE.g, UITheme.OUTLINE.b, alpha))


func _on_draw_glow_layer() -> void:
	if _glow_layer == null:
		return
	var ci := _glow_layer.get_canvas_item()
	var main_tex := GameAtlas.get_main_tex()
	var vfx_tex := GameAtlas.get_vfx_tex()
	var uv_white := GameAtlas.get_uv("white_px")
	var drew_content := false

	# 1. Directional High-Speed Impact Sparks (velocity-stretched luminous needles!)
	if not _sparks.is_empty():
		drew_content = true
		_glow_spark_batcher.begin()
		for sk in _sparks:
			var ratio := clampf(float(sk["life"]) / maxf(0.01, float(sk["max_life"])), 0.0, 1.0)
			var pos: Vector2 = sk["pos"]
			var vel: Vector2 = sk["vel"]
			var vlen := vel.length()
			var dir := (vel / vlen) if vlen > 1.0 else Vector2.RIGHT
			var seg_len := maxf(8.0, float(sk["len"]) * (0.45 + 0.55 * ratio))
			var w := maxf(1.8, float(sk["w"]) * ratio)
			var col: Color = sk["col"]
			_glow_spark_batcher.add_line(pos - dir * seg_len, pos + dir * (seg_len * 0.35), w * 2.1, Color(col.r, col.g, col.b, ratio * 0.55), uv_white)
			_glow_spark_batcher.add_line(pos - dir * (seg_len * 0.72), pos + dir * (seg_len * 0.25), w, Color(1.0, 0.99, 0.92, ratio * 0.96), uv_white)
		_glow_spark_batcher.flush(ci, main_tex.get_rid())

	# 2. Luminous Additive Core Overlay on flagged VFX Sprites (bright comic energy pop!)
	if not _sprites.is_empty():
		_glow_batcher.begin()
		var added_any := false
		for sp in _sprites:
			if not bool(sp.get("additive", false)):
				continue
			added_any = true
			var t: float = 1.0 - clampf(float(sp["life"]) / maxf(0.01, float(sp["max_life"])), 0.0, 1.0)
			var kind: String = String(sp["kind"])
			var uv := GameAtlas.get_vfx_uv(kind)
			var ease_pop := 1.0 - pow(1.0 - minf(1.0, t * 2.8), 3.0)
			var sc := lerpf(float(sp["scale0"]), float(sp["scale1"]), ease_pop)
			var alpha := minf(1.0, (1.0 - t) * 1.9) * 0.52
			var tint: Color = sp["tint"]
			tint.a *= alpha
			var w_base: float = float(sp["size"]) * sc
			var h_base := w_base * GameAtlas.get_vfx_aspect(kind)
			var ay: float = float(sp.get("anchor_y", 0.5))
			_glow_batcher.add_quad(sp["pos"], Vector2(w_base, h_base), uv, tint, float(sp["rot"]), Vector2(0.5, ay))
		if added_any:
			drew_content = true
			_glow_batcher.flush(ci, vfx_tex.get_rid())
	_glow_had_content = drew_content


static func _evict_oldest_idx(arr: Array, life_key: String = "life") -> int:
	var min_i := 0
	var min_life := float(arr[0].get(life_key, 0.0))
	for i in range(1, arr.size()):
		var l := float(arr[i].get(life_key, 0.0))
		if l < min_life:
			min_life = l
			min_i = i
	return min_i


func _get_cached_text_size(font_key: int, measure_font: Font, text: String, fsize: int) -> Vector2:
	var by_font: Dictionary = _text_size_cache[font_key]
	if by_font.has(fsize):
		var by_text: Dictionary = by_font[fsize]
		if by_text.has(text):
			return by_text[text]
	if _text_size_cache_count >= MAX_TEXT_CACHE:
		_text_size_cache[0].clear()
		_text_size_cache[1].clear()
		_text_size_cache_count = 0
	var tsize := measure_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	if not by_font.has(fsize):
		by_font[fsize] = {}
	(by_font[fsize] as Dictionary)[text] = tsize
	_text_size_cache_count += 1
	return tsize


func spawn_afterimage(tex: Texture2D, pos: Vector2, size_px: float, flip_x: bool, tint: Color, angle: float = 0.0, atlas_key: String = "") -> void:
	if tex == null and atlas_key == "":
		return
	var slot: Dictionary
	if _afterimages.size() >= BalanceConfig.MAX_VFX_AFTERIMAGES:
		slot = _afterimages[_evict_oldest_idx(_afterimages)]
	else:
		slot = {}
		_afterimages.append(slot)
	slot["tex"] = tex
	slot["atlas_key"] = atlas_key
	slot["pos"] = pos
	slot["size"] = size_px
	slot["flip_x"] = flip_x
	slot["tint"] = tint
	slot["angle"] = angle
	slot["life"] = 0.22
	slot["max_life"] = 0.22
	queue_redraw()


func spawn_vfx_sprite(kind: String, pos: Vector2, size_px: float, duration: float = 0.42, rot: float = 0.0, spin: float = 0.0, tint: Color = Color.WHITE, scale_from: float = 0.45, scale_to: float = 1.22, additive: bool = false) -> void:
	var slot: Dictionary
	if _sprites.size() >= BalanceConfig.MAX_VFX_SPRITES:
		slot = _sprites[_evict_oldest_idx(_sprites)]
	else:
		slot = {}
		_sprites.append(slot)
	slot["kind"] = kind
	slot["pos"] = pos
	slot["size"] = size_px
	slot["rot"] = rot
	slot["spin"] = spin
	slot["tint"] = tint
	slot["scale0"] = scale_from
	slot["scale1"] = scale_to
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)
	slot["anchor_y"] = 0.5
	slot["additive"] = additive
	queue_redraw()
	if (additive or _glow_had_content) and _glow_layer != null:
		_glow_layer.queue_redraw()


func spawn_ground_decal(kind: String, pos: Vector2, size_px: float = 210.0, duration: float = 0.85, rot: float = 0.0, tint: Color = Color.WHITE) -> void:
	var slot: Dictionary
	if _ground_decals.size() >= MAX_GROUND_DECALS:
		slot = _ground_decals[_evict_oldest_idx(_ground_decals)]
	else:
		slot = {}
		_ground_decals.append(slot)
	slot["kind"] = kind
	slot["pos"] = pos
	slot["size"] = size_px
	slot["rot"] = rot
	slot["tint"] = tint
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)


func spawn_hit_sparks(pos: Vector2, dir: Vector2, col: Color = Color("#FFD166"), count: int = 5, heavy: bool = false) -> void:
	var base_ang := dir.angle() if dir.length_squared() > 0.01 else randf() * TAU
	var n := mini(count, 10)
	var spread := 0.85 if not heavy else 1.45
	for _i in range(n):
		var sk: Dictionary
		if _sparks.size() >= MAX_SPARKS:
			sk = _sparks[_evict_oldest_idx(_sparks)]
		elif not _spark_pool.is_empty():
			sk = _spark_pool.pop_back()
			_sparks.append(sk)
		else:
			sk = {}
			_sparks.append(sk)
		var a := base_ang + randf_range(-spread, spread)
		var spd := randf_range(290.0, 560.0) if heavy else randf_range(210.0, 410.0)
		var dur := randf_range(0.14, 0.24) if heavy else randf_range(0.10, 0.18)
		var ca := cos(a)
		var sa := sin(a)
		sk["pos"] = pos + Vector2(ca, sa) * randf_range(4.0, 12.0)
		sk["vel"] = Vector2(ca, sa) * spd
		sk["len"] = randf_range(22.0, 42.0) if heavy else randf_range(14.0, 26.0)
		sk["w"] = randf_range(3.2, 5.0) if heavy else randf_range(2.2, 3.6)
		sk["col"] = col
		sk["life"] = dur
		sk["max_life"] = dur
	if _glow_layer != null:
		_glow_layer.queue_redraw()


func spawn_starburst(pos: Vector2, r: float = 42.0, color: Color = Color("#FFD166"), rays: int = 8, duration: float = 0.26) -> void:
	var slot: Dictionary
	if _starbursts.size() >= MAX_STARBURSTS:
		slot = _starbursts[_evict_oldest_idx(_starbursts)]
	else:
		slot = {}
		_starbursts.append(slot)
	slot["pos"] = pos
	slot["r"] = r
	slot["rays"] = rays
	slot["color"] = color
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)
	slot["rot"] = randf() * TAU
	queue_redraw()


func spawn_lightning_chain(nodes: Array, color: Color = Color("#C5A3FF")) -> void:
	if nodes.size() < 2:
		return
	var slot: Dictionary
	if _bolts.size() >= MAX_BOLTS:
		slot = _bolts[_evict_oldest_idx(_bolts)]
	else:
		slot = {}
		_bolts.append(slot)
	var jagged := PackedVector2Array()
	for i in range(nodes.size() - 1):
		var a: Vector2 = nodes[i]
		var b: Vector2 = nodes[i + 1]
		jagged.append(a)
		var mid := (a + b) * 0.5 + Vector2(randf_range(-16, 16), randf_range(-16, 16))
		jagged.append(mid)
	jagged.append(nodes[nodes.size() - 1])
	slot["points"] = jagged
	slot["color"] = color
	slot["life"] = 0.28
	slot["max_life"] = 0.28
	queue_redraw()


func spawn_puddle(pos: Vector2, radius: float = 125.0, duration: float = 4.5) -> void:
	var slot: Dictionary
	if _puddles.size() >= MAX_PUDDLES:
		slot = _puddles[_evict_oldest_idx(_puddles)]
	else:
		slot = {}
		_puddles.append(slot)
	slot["pos"] = pos
	slot["radius"] = radius
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)
	queue_redraw()


func _alloc_particle() -> Dictionary:
	if _particles.size() >= BalanceConfig.MAX_VFX_PARTICLES:
		var slot: Dictionary = _particles[_evict_oldest_idx(_particles)]
		slot["rot"] = 0.0
		slot["spin"] = 0.0
		slot["outlined"] = false
		return slot
	var d: Dictionary
	if not _particle_pool.is_empty():
		d = _particle_pool.pop_back()
		d["rot"] = 0.0
		d["spin"] = 0.0
		d["outlined"] = false
	else:
		d = {}
	_particles.append(d)
	return d


func spawn_trail_dot(pos: Vector2, color: Color, size: float = 10.0, shape: String = "circle") -> void:
	var p := _alloc_particle()
	p["pos"] = pos + Vector2(randf_range(-6, 6), randf_range(-6, 6))
	p["vel"] = Vector2(randf_range(-28, 28), randf_range(-28, 28))
	p["size"] = size
	p["color"] = color
	p["life"] = 0.30
	p["max_life"] = 0.30
	p["shape"] = shape
	queue_redraw()


func spawn_vortex_debris(pos: Vector2) -> void:
	for i in range(3):
		var a := randf() * TAU
		var pt := pos + Vector2(cos(a), sin(a)) * randf_range(40.0, 120.0)
		var tangent := Vector2(-sin(a), cos(a)) * 220.0
		var p := _alloc_particle()
		p["pos"] = pt
		p["vel"] = tangent
		p["size"] = randf_range(7.0, 11.0)
		p["color"] = Color("#FF9E5E") if i % 2 == 0 else Color("#FFD166")
		p["life"] = 0.38
		p["max_life"] = 0.38
		p["shape"] = "bone" if i == 0 else "flame"
		p["spin"] = 10.0
	queue_redraw()


func spawn_pop_cloud(pos: Vector2, main_color: Color = Color("#FFFDF8"), count: int = 8) -> void:
	var palette := [main_color, Color("#FFFDF8"), Color("#FFD166"), Color("#FF8FAB"), Color("#7ED9B8")]
	var n := mini(count, 10)
	for i in range(n):
		var a := randf() * TAU
		var spd := randf_range(65.0, 210.0)
		var p := _alloc_particle()
		p["pos"] = pos + Vector2(randf_range(-6, 6), randf_range(-6, 6))
		p["vel"] = Vector2(cos(a), sin(a)) * spd
		p["size"] = randf_range(5.5, 11.5)
		p["color"] = palette[i % palette.size()]
		p["life"] = randf_range(0.28, 0.50)
		p["max_life"] = 0.50
		p["shape"] = "star" if i % 3 == 0 else "circle"
		p["outlined"] = i < 3
	queue_redraw()


func spawn_hearts(pos: Vector2, count: int = 4) -> void:
	for i in range(mini(count, 6)):
		var p := _alloc_particle()
		p["pos"] = pos + Vector2(randf_range(-18, 18), randf_range(-24, 0))
		p["vel"] = Vector2(randf_range(-38, 38), randf_range(-115, -60))
		p["size"] = randf_range(6.5, 10.0)
		p["color"] = Color("#FF7AA2")
		p["life"] = randf_range(0.55, 0.85)
		p["max_life"] = 0.85
		p["shape"] = "heart"
	queue_redraw()


func spawn_breeze_leaves(center: Vector2, count: int = 16) -> void:
	for i in range(mini(count, 18)):
		var p := _alloc_particle()
		p["pos"] = center + Vector2(randf_range(-460, 460), randf_range(-270, 270))
		p["vel"] = Vector2(randf_range(140, 280), randf_range(-45, 45))
		p["size"] = randf_range(7.0, 10.5)
		p["color"] = Color("#7ED9B8") if i % 2 == 0 else Color("#A9E8B5")
		p["life"] = randf_range(0.80, 1.25)
		p["max_life"] = 1.25
		p["shape"] = "leaf"
	queue_redraw()


func spawn_noise_note(pos: Vector2) -> void:
	var p := _alloc_particle()
	p["pos"] = pos + Vector2(randf_range(-12, 12), -22)
	p["vel"] = Vector2(randf_range(-28, 28), randf_range(-80, -48))
	p["size"] = 9.0
	p["color"] = Color("#FF5964")
	p["life"] = 0.65
	p["max_life"] = 0.65
	p["shape"] = "note"
	queue_redraw()


func spawn_ring(pos: Vector2, r0: float, r1: float, color: Color, width: float = 5.5, duration: float = 0.36, fill: bool = false, mandala: bool = false) -> void:
	var slot: Dictionary
	if _rings.size() >= BalanceConfig.MAX_VFX_RINGS:
		slot = _rings[_evict_oldest_idx(_rings)]
	else:
		slot = {}
		_rings.append(slot)
	slot["pos"] = pos
	slot["r0"] = r0
	slot["r1"] = r1
	slot["color"] = color
	slot["width"] = width
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)
	slot["fill"] = fill
	slot["mandala"] = mandala
	queue_redraw()


func spawn_slash(pos: Vector2, angle: float, radius: float, color: Color, spread: float = 1.65, width: float = 15.0, anchor: Node2D = null, kind: String = "slash") -> void:
	var slot: Dictionary
	if _slashes.size() >= 14:
		slot = _slashes[_evict_oldest_idx(_slashes)]
	else:
		slot = {}
		_slashes.append(slot)
	slot["pos"] = pos
	slot["anchor"] = anchor
	slot["kind"] = kind
	slot["angle"] = angle
	slot["radius"] = radius
	slot["spread"] = spread
	slot["color"] = color
	slot["life"] = 0.22
	slot["max_life"] = 0.22
	slot["width"] = width
	queue_redraw()


func spawn_text(pos: Vector2, text: String, color: Color = Color("#FFFDF8"), size: int = 16, duration: float = 0.72, bubble: bool = false) -> void:
	if not bubble:
		if _dmg_texts_this_frame >= MAX_DMG_TEXTS_PER_FRAME:
			return
		_dmg_texts_this_frame += 1
	var evict_slot: Dictionary = {}
	var reuse_slot := false
	if not bubble and _texts.size() >= BalanceConfig.MAX_VFX_TEXTS:
		return # Drop low-priority damage spam when full; always allow important speech bubbles!
	var spawn_pos := pos
	if bubble:
		# Deduplicate identical rapid comic callout spam & cap active bubbles to 5 for crisp readability + low text draw calls!
		var b_count := 0
		var oldest_bi := -1
		var oldest_b_life := INF
		for bi in range(_texts.size()):
			var ex: Dictionary = _texts[bi]
			if bool(ex.get("bubble", false)):
				b_count += 1
				var el := float(ex["life"])
				if el < oldest_b_life:
					oldest_b_life = el
					oldest_bi = bi
				if String(ex["text"]) == text and float(ex["max_life"]) - el < 0.50:
					return
		if b_count >= 5 and oldest_bi >= 0:
			var bl: Dictionary = _texts[oldest_bi]
			var last_b := _texts.size() - 1
			if oldest_bi != last_b:
				_texts[oldest_bi] = _texts[last_b]
			_texts.pop_back()
			evict_slot = bl
			reuse_slot = true
		if _texts.size() >= BalanceConfig.MAX_VFX_TEXTS:
			var oi := _evict_oldest_idx(_texts)
			var gl: Dictionary = _texts[oi]
			var last_g := _texts.size() - 1
			if oi != last_g:
				_texts[oi] = _texts[last_g]
			_texts.pop_back()
			if not reuse_slot:
				evict_slot = gl
				reuse_slot = true
		# Auto-stagger overlapping comic callout bubbles vertically so two banners NEVER cover each other!
		for attempt in range(4):
			var clash := false
			for ex in _texts:
				if bool(ex.get("bubble", false)):
					var ep: Vector2 = ex["pos"]
					if absf(ep.x - spawn_pos.x) < 220.0 and absf(ep.y - spawn_pos.y) < 30.0:
						clash = true
						break
			if clash:
				spawn_pos.y -= 32.0
			else:
				break
	var font_key := 1 if bubble else 0
	var measure_font := UITheme.get_font() if bubble else UITheme.get_display_font()
	var tsize := _get_cached_text_size(font_key, measure_font, text, size)
	var slot := evict_slot if reuse_slot else {}
	slot["pos"] = spawn_pos
	slot["vel"] = Vector2(randf_range(-20, 20), -72.0 if not bubble else -34.0)
	slot["text"] = text
	slot["color"] = color
	slot["size"] = size
	slot["tsize"] = tsize
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)
	slot["bubble"] = bubble
	_texts.append(slot)
	queue_redraw()


func schedule_fx(delay: float, cb: Callable) -> void:
	if _scheduled.size() >= 24:
		return
	_scheduled.append({"delay": delay, "cb": cb})


func spawn_pillar_sprite(kind: String, ground_pos: Vector2, width_px: float = 210.0, duration: float = 0.54, tint: Color = Color.WHITE) -> void:
	var slot: Dictionary
	if _sprites.size() >= BalanceConfig.MAX_VFX_SPRITES:
		slot = _sprites[_evict_oldest_idx(_sprites)]
	else:
		slot = {}
		_sprites.append(slot)
	slot["kind"] = kind
	slot["pos"] = ground_pos
	slot["size"] = width_px
	slot["rot"] = 0.0
	slot["spin"] = 0.0
	slot["tint"] = tint
	slot["scale0"] = 0.45
	slot["scale1"] = 1.12
	slot["life"] = duration
	slot["max_life"] = maxf(0.01, duration)
	slot["anchor_y"] = 0.86
	slot["additive"] = false
	queue_redraw()


# ==============================================================================
# COMMERCIAL MULTI-LAYER CHOREOGRAPHED LINKAGE VFX RECIPES (3-LAYER SEQUENCES!)
# ==============================================================================

func play_combo_fx(recipe: String, pos: Vector2, dir: Vector2 = Vector2.RIGHT, sc: float = 1.0) -> void:
	match recipe:
		"volt_detonate":
			spawn_vfx_sprite("volt_arc", pos, 235.0 * sc, 0.42, randf() * TAU, 2.2, Color.WHITE, 0.48, 1.24, true)
			spawn_vfx_sprite("hit_flash", pos, 150.0 * sc, 0.18, randf() * TAU, 0.0, Color("#7CC6FE"), 0.55, 1.15, true)
			spawn_ring(pos, 18.0, 185.0 * sc, Color("#5CAEFF"), 7.5, 0.36, true)
			spawn_hit_sparks(pos, dir, Color("#7CC6FE"), 8, true)
		"volt_pillar":
			# Staggered 4-Layer Sky-to-Ground Thunder Pillar!
			spawn_ground_decal("ground_crack", pos, 220.0 * sc, 0.95, randf() * TAU, Color("#A8E6FF"))
			spawn_pillar_sprite("bolt_pillar", pos + Vector2(0, 14.0), 235.0 * sc, 0.58, Color.WHITE)
			spawn_vfx_sprite("volt_arc", pos, 270.0 * sc, 0.48, randf() * TAU, 2.8, Color.WHITE, 0.42, 1.28, true)
			spawn_hit_sparks(pos, Vector2.UP, Color("#FFD166"), 10, true)
			schedule_fx(0.05, func():
				spawn_vfx_sprite("nova", pos, 240.0 * sc, 0.44, randf() * TAU, 2.6, Color("#A8E6FF"), 0.5, 1.22, true)
				spawn_ring(pos, 22.0, 220.0 * sc, Color("#5CAEFF"), 9.0, 0.44, true)
			)
		"blast_detonate":
			spawn_ground_decal("ground_crack", pos, 215.0 * sc, 0.90, randf() * TAU, Color.WHITE)
			spawn_vfx_sprite("fire_burst", pos, 235.0 * sc, 0.42, randf() * TAU, 1.8, Color.WHITE, 0.44, 1.26, true)
			spawn_vfx_sprite("impact", pos + Vector2(0, -10.0), 220.0 * sc, 0.44, 0.0, 0.0, Color("#FFE082"), 0.46, 1.24, true)
			spawn_hit_sparks(pos, dir, Color("#FF7A45"), 9, true)
			spawn_pop_cloud(pos, Color("#FF8C42"), 8)
		"zen_bloom":
			spawn_ground_decal("zen_wave", pos, 285.0 * sc, 0.88, randf() * TAU, Color.WHITE)
			spawn_vfx_sprite("mandala", pos, 275.0 * sc, 0.72, 0.0, 0.9, Color.WHITE, 0.40, 1.22, true)
			spawn_ring(pos, 22.0, 235.0 * sc, Color("#64C987"), 8.0, 0.52, true, true)
			schedule_fx(0.06, func():
				spawn_vfx_sprite("sakura", pos, 250.0 * sc, 0.58, randf() * TAU, 2.1, Color.WHITE, 0.45, 1.18, true)
				spawn_breeze_leaves(pos, 14)
			)
		"rush_slash":
			spawn_vfx_sprite("claw_arc", pos, 210.0 * sc, 0.30, dir.angle(), 1.2, Color.WHITE, 0.55, 1.22, true)
			spawn_vfx_sprite("cross_slash", pos, 205.0 * sc, 0.36, dir.angle(), 1.5, Color.WHITE, 0.48, 1.20, true)
			spawn_hit_sparks(pos, dir, Color("#FF7AA2"), 8, true)
			spawn_ring(pos, 14.0, 135.0 * sc, Color("#FF7AA2"), 6.0, 0.28)
		"fusion_volt_blast":
			# DUO FUSION ⚡💥 磁暴破城炮 (Ground Crater + Sky Pillar + Lightning Web + Fire Burst!)
			spawn_ground_decal("ground_crack", pos, 305.0 * sc, 1.15, randf() * TAU, Color.WHITE)
			spawn_pillar_sprite("bolt_pillar", pos + Vector2(0, 16.0), 285.0 * sc, 0.70, Color.WHITE)
			spawn_vfx_sprite("volt_arc", pos, 315.0 * sc, 0.54, randf() * TAU, 3.0, Color.WHITE, 0.42, 1.30, true)
			spawn_hit_sparks(pos, Vector2.RIGHT, Color("#FFD166"), 12, true)
			schedule_fx(0.05, func():
				spawn_vfx_sprite("fire_burst", pos, 310.0 * sc, 0.50, randf() * TAU, 2.0, Color.WHITE, 0.44, 1.28, true)
				spawn_vfx_sprite("impact", pos + Vector2(0, -14.0), 305.0 * sc, 0.52, 0.0, 0.0, Color("#FFE082"), 0.42, 1.26, true)
				spawn_ring(pos, 26.0, 290.0 * sc, Color("#FFB703"), 11.0, 0.54, true, true)
			)
			schedule_fx(0.11, func():
				spawn_vfx_sprite("nova", pos, 265.0 * sc, 0.44, randf() * TAU, 3.2, Color.WHITE, 0.5, 1.22, true)
			)
		"fusion_volt_zen":
			# DUO FUSION ⚡🌸 雷樱静音穹顶 (Ground Zen Wave + Crystalline Dome + Electric Arcs + Sakura Vortex!)
			spawn_ground_decal("zen_wave", pos, 325.0 * sc, 1.05, randf() * TAU, Color("#A8F0FF"))
			spawn_vfx_sprite("fusion_dome", pos + Vector2(0, -16.0), 330.0 * sc, 0.80, 0.0, 0.38, Color.WHITE, 0.38, 1.20, true)
			spawn_vfx_sprite("volt_arc", pos, 295.0 * sc, 0.52, randf() * TAU, 2.4, Color("#7CC6FE"), 0.44, 1.24, true)
			spawn_ring(pos, 24.0, 295.0 * sc, Color("#7CC6FE"), 9.5, 0.58, true, true)
			schedule_fx(0.06, func():
				spawn_vfx_sprite("sakura", pos, 290.0 * sc, 0.62, randf() * TAU, 2.4, Color.WHITE, 0.42, 1.24, true)
				spawn_breeze_leaves(pos, 16)
			)
		"fusion_blast_rush":
			# DUO FUSION 💥🔥 疾风连环轰 (Crater + Fire Burst + Razor Claw Cross-Slash + Sparks!)
			spawn_ground_decal("ground_crack", pos, 235.0 * sc, 0.95, randf() * TAU, Color.WHITE)
			spawn_vfx_sprite("fire_burst", pos, 255.0 * sc, 0.44, randf() * TAU, 2.2, Color.WHITE, 0.45, 1.26, true)
			spawn_vfx_sprite("claw_arc", pos, 235.0 * sc, 0.34, dir.angle(), 1.6, Color("#FFE082"), 0.50, 1.24, true)
			spawn_vfx_sprite("cross_slash", pos, 220.0 * sc, 0.38, dir.angle(), 1.8, Color("#FFE082"), 0.45, 1.20, true)
			spawn_hit_sparks(pos, dir, Color("#FF7A45"), 10, true)
			spawn_ring(pos, 18.0, 200.0 * sc, Color("#FF7A6B"), 8.5, 0.42, true)
		"fusion_zen_rush":
			# DUO FUSION 🌸🔥 花舞十字绝影 (Zen Wave + Twin Claw Cross-Slash + Sakura Vortex!)
			spawn_ground_decal("zen_wave", pos, 280.0 * sc, 0.95, randf() * TAU, Color("#FFB5C8"))
			spawn_vfx_sprite("claw_arc", pos, 270.0 * sc, 0.36, dir.angle(), 1.8, Color.WHITE, 0.50, 1.26, true)
			spawn_vfx_sprite("cross_slash", pos, 270.0 * sc, 0.44, dir.angle(), 1.6, Color("#FFB5C8"), 0.46, 1.26, true)
			spawn_hit_sparks(pos, dir, Color("#FF8FAB"), 10, true)
			schedule_fx(0.05, func():
				spawn_vfx_sprite("sakura", pos, 290.0 * sc, 0.60, randf() * TAU, 2.5, Color.WHITE, 0.45, 1.24, true)
				spawn_vfx_sprite("mandala", pos, 255.0 * sc, 0.60, 0.0, 1.0, Color("#FFFDF8"), 0.42, 1.18, true)
			)
		"fusion_volt_rush":
			# DUO FUSION ⚡🔥 极速雷影连闪 (Electric Claw + Fractal Volt Web + Cross-Slash + Sparks!)
			spawn_vfx_sprite("volt_arc", pos, 265.0 * sc, 0.42, randf() * TAU, 3.0, Color.WHITE, 0.48, 1.26, true)
			spawn_vfx_sprite("claw_arc", pos, 255.0 * sc, 0.32, dir.angle(), 2.2, Color("#7CC6FE"), 0.52, 1.24, true)
			spawn_vfx_sprite("cross_slash", pos, 255.0 * sc, 0.40, dir.angle(), 2.2, Color("#7CC6FE"), 0.48, 1.24, true)
			spawn_hit_sparks(pos, dir, Color("#7CC6FE"), 10, true)
			schedule_fx(0.05, func():
				spawn_vfx_sprite("nova", pos, 255.0 * sc, 0.44, randf() * TAU, 3.2, Color("#FFE082"), 0.48, 1.24, true)
				spawn_ring(pos, 20.0, 230.0 * sc, Color("#5CAEFF"), 8.5, 0.44, true)
			)
		"fusion_blast_zen":
			# DUO FUSION 💥🌸 莲华震荡破城 (Crater + Zen Wave + Lotus Mandala + Blazing Fire Burst!)
			spawn_ground_decal("ground_crack", pos, 290.0 * sc, 1.05, randf() * TAU, Color("#FFE082"))
			spawn_ground_decal("zen_wave", pos, 315.0 * sc, 1.00, randf() * TAU, Color.WHITE)
			spawn_vfx_sprite("mandala", pos, 295.0 * sc, 0.68, 0.0, 1.1, Color("#FFE082"), 0.42, 1.24, true)
			spawn_hit_sparks(pos, Vector2.RIGHT, Color("#FFA552"), 12, true)
			schedule_fx(0.05, func():
				spawn_vfx_sprite("fire_burst", pos, 295.0 * sc, 0.48, randf() * TAU, 2.0, Color.WHITE, 0.44, 1.28, true)
				spawn_vfx_sprite("sakura", pos, 275.0 * sc, 0.58, randf() * TAU, 2.2, Color.WHITE, 0.45, 1.22, true)
				spawn_breeze_leaves(pos, 14)
			)
		"tower_shield_break":
			# Tower Sonic Shield Shatter Spectacle!
			spawn_ground_decal("ground_crack", pos, 320.0 * sc, 1.25, randf() * TAU, Color("#A8E6FF"))
			spawn_vfx_sprite("fusion_dome", pos + Vector2(0, -18.0), 340.0 * sc, 0.64, 0.0, 1.2, Color("#A8E6FF"), 0.55, 1.40, true)
			spawn_vfx_sprite("volt_arc", pos, 320.0 * sc, 0.52, randf() * TAU, 2.5, Color("#7CC6FE"), 0.48, 1.32, true)
			spawn_hit_sparks(pos, Vector2.UP, Color("#7CC6FE"), 14, true)
			schedule_fx(0.05, func():
				spawn_vfx_sprite("impact", pos + Vector2(0, -14.0), 300.0 * sc, 0.48, 0.0, 0.0, Color("#FFE082"), 0.42, 1.28, true)
				spawn_ring(pos, 26.0, 300.0 * sc, Color("#7CC6FE"), 10.0, 0.52, true, true)
			)
