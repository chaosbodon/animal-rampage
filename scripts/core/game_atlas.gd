class_name GameAtlas
extends RefCounted

const OUTLINE := Color("#4A3528")
const MAIN_SIZE := 2048
const VFX_SIZE := 2048
const PAD := 4

static var _main_tex: ImageTexture = null
static var _main_uvs: Dictionary = {} # key -> Rect2 (normalized UV)
static var _vfx_tex: ImageTexture = null
static var _vfx_uvs: Dictionary = {}  # kind -> Rect2 (normalized UV)
static var _vfx_aspects: Dictionary = {} # kind -> float (h / w)
static var _overflow_keys: Array[String] = []
static var _main_used_y: int = 0
static var _vfx_used_y: int = 0
static var _hit_flash_shader: Shader = null
static var _hit_flash_mat: ShaderMaterial = null

# Transient shelf-packer cursor
static var _px: int = PAD
static var _py: int = PAD
static var _row_h: int = 0


static func clear_cache() -> void:
	_main_tex = null
	_main_uvs.clear()
	_vfx_tex = null
	_vfx_uvs.clear()
	_vfx_aspects.clear()
	_overflow_keys.clear()
	_main_used_y = 0
	_vfx_used_y = 0
	_hit_flash_mat = null
	_hit_flash_shader = null


static func get_hit_flash_material() -> ShaderMaterial:
	if _hit_flash_mat == null:
		_hit_flash_shader = Shader.new()
		_hit_flash_shader.code = """shader_type canvas_item;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float fl = clamp(max(COLOR.r, max(COLOR.g, COLOR.b)) - 1.0, 0.0, 1.0);
	vec3 base = tex.rgb * min(COLOR.rgb, vec3(1.0));
	COLOR = vec4(mix(base, vec3(1.0, 0.98, 0.90), fl), tex.a * COLOR.a);
}
"""
		_hit_flash_mat = ShaderMaterial.new()
		_hit_flash_mat.shader = _hit_flash_shader
	return _hit_flash_mat


static func get_overflow_keys() -> Array[String]:
	ensure_built()
	return _overflow_keys.duplicate()


static func get_usage_stats() -> Dictionary:
	ensure_built()
	return {
		"main_size": MAIN_SIZE,
		"main_used_y": _main_used_y,
		"main_sprites": _main_uvs.size(),
		"vfx_size": VFX_SIZE,
		"vfx_used_y": _vfx_used_y,
		"vfx_sprites": _vfx_uvs.size(),
		"overflow_count": _overflow_keys.size(),
	}


static func ensure_built() -> void:
	if _main_tex == null:
		_build_main_atlas()
	if _vfx_tex == null:
		_build_vfx_atlas()


static func get_main_tex() -> ImageTexture:
	if _main_tex == null:
		_build_main_atlas()
	return _main_tex


static func get_uv(key: String) -> Rect2:
	if _main_tex == null:
		_build_main_atlas()
	return _main_uvs.get(key, _main_uvs.get("white_px", Rect2(0, 0, 0.002, 0.002)))


static func get_vfx_tex() -> ImageTexture:
	if _vfx_tex == null:
		_build_vfx_atlas()
	return _vfx_tex


static func get_vfx_uv(kind: String) -> Rect2:
	if _vfx_tex == null:
		_build_vfx_atlas()
	return _vfx_uvs.get(kind, Rect2(0, 0, 0.1, 0.1))


static func get_vfx_aspect(kind: String) -> float:
	if _vfx_tex == null:
		_build_vfx_atlas()
	return float(_vfx_aspects.get(kind, 1.0))


static func _reset_packer() -> void:
	_px = PAD
	_py = PAD
	_row_h = 0


static func _pack(atlas_img: Image, atlas_dim: int, uvs: Dictionary, key: String, src: Image, inset_px: float = 0.5) -> void:
	if src == null or src.is_empty():
		return
	var img := src
	if img.get_format() != Image.FORMAT_RGBA8:
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	if _px + w + PAD > atlas_dim:
		_px = PAD
		_py += _row_h + PAD
		_row_h = 0
	if _py + h + PAD > atlas_dim:
		_overflow_keys.append(key)
		push_warning("GameAtlas overflow for key: " + key)
		return
	atlas_img.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(_px, _py))
	var inv := 1.0 / float(atlas_dim)
	uvs[key] = Rect2(
		(float(_px) + inset_px) * inv,
		(float(_py) + inset_px) * inv,
		maxf(0.0005, (float(w) - inset_px * 2.0) * inv),
		maxf(0.0005, (float(h) - inset_px * 2.0) * inv)
	)
	_px += w + PAD
	_row_h = maxi(_row_h, h)


static func _pack_loaded_tex(atlas_img: Image, atlas_dim: int, uvs: Dictionary, key: String, tex: Texture2D, target_max: int) -> void:
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	if target_max > 0 and (w > target_max or h > target_max):
		var sc := float(target_max) / float(maxi(w, h))
		img.resize(maxi(8, int(round(w * sc))), maxi(8, int(round(h * sc))), Image.INTERPOLATE_LANCZOS)
	_pack(atlas_img, atlas_dim, uvs, key, img)


# ==============================================================================
# BUILD MAIN 2048x2048 MASTER SPRITE ATLAS (ALL ENEMIES, PROPS, PICKUPS, VFX!)
# ==============================================================================

static func _build_main_atlas() -> void:
	var atlas := Image.create(MAIN_SIZE, MAIN_SIZE, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	_main_uvs.clear()
	_reset_packer()

	# 1. Solid white block for batched solid rects / HP bars / beams / lines
	var wimg := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	wimg.fill(Color.WHITE)
	_pack(atlas, MAIN_SIZE, _main_uvs, "white_px", wimg, 3.0)

	# 2. All 14 Hand-Painted Enemy & Boss PNG Illustrations (11 tactical foes + 3 multi-phase Bosses!)
	var enemy_types := [
		"alarm", "megaphone", "drill", "coffee", "scooter", "traffic", "speaker",
		"barrier", "dancer_speaker", "drone", "sprinkler",
		"boss_boombox", "boss_roller", "boss_subway",
	]
	var release_main_keys: Array[String] = []
	for et in enemy_types:
		var t_max := 192 if String(et).begins_with("boss_") else 128
		_pack_loaded_tex(atlas, MAIN_SIZE, _main_uvs, "enemy_" + et, ArtAssets.get_enemy_tex(et), t_max)
		release_main_keys.append("enemy_" + et)
	_pack(atlas, MAIN_SIZE, _main_uvs, "enemy_boss_crane", bake_enemy_boss_crane_image(192))

	# 3. All 5 SVG City Prop Illustrations + All 6 Studio Buddy Illustrations + 4 Hero Afterimage Silhouettes
	for pt in ["box", "hydrant", "bike", "spring", "boba"]:
		_pack_loaded_tex(atlas, MAIN_SIZE, _main_uvs, "prop_" + pt, ArtAssets.get_prop_tex(pt), 128)
		release_main_keys.append("prop_" + pt)
	for bid in ["hedgehog", "frog", "bunny", "duck", "panda", "fox"]:
		_pack_loaded_tex(atlas, MAIN_SIZE, _main_uvs, "buddy_" + bid, ArtAssets.get_buddy_tex(bid), 160)
		release_main_keys.append("buddy_" + bid)
	for aid in ["shiba", "cat", "hamster", "capybara"]:
		_pack_loaded_tex(atlas, MAIN_SIZE, _main_uvs, "hero_afterimage_" + aid, ArtAssets.get_hero_tex(aid), 128)

	# 4. Pre-baked Crisp Procedural Sprites (ZERO runtime Earcut triangulation!)
	_pack(atlas, MAIN_SIZE, _main_uvs, "shadow_oval", _bake_shadow_oval(96, 48))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_disc", _bake_disc(96))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_disc_soft", _bake_soft_disc(96))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_ring", _bake_ring(192, 0.85, 0.96))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_ring_thin", _bake_ring(192, 0.91, 0.97))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_star", _bake_star(64))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_heart", _bake_heart(64))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_leaf", _bake_leaf(64, 40))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_bone", _bake_bone(64, 32))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_starburst", _bake_starburst(144))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_crown", _bake_crown(64, 44))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_mark", _bake_mark(72))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_bolt_icon", _bake_bolt_icon(48))
	_pack(atlas, MAIN_SIZE, _main_uvs, "fx_note", _bake_note_icon(48))
	_pack_pill_3slice(atlas, MAIN_SIZE, _main_uvs)

	# 5. All 7 Pickups (including Quiet Coin!)
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_bubble", _bake_pickup_bubble(48, Color("#8CE6D0"), 4.2))
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_big_bubble", _bake_pickup_bubble(64, Color("#FFD166"), 5.0))
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_snack", _bake_pickup_snack(56))
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_fish", _bake_pickup_fish(72, 44))
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_magnet", _bake_pickup_magnet(72))
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_chest", _bake_pickup_chest(88))
	_pack(atlas, MAIN_SIZE, _main_uvs, "pickup_coin", _bake_pickup_coin(52))

	# 6. All 10 Projectiles
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_seed", _bake_proj_seed(48, 32))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_water", _bake_proj_water(48, 36))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_golden_nut", _bake_proj_golden_nut(64))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_yuzu", _bake_proj_yuzu(56))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_hedgehog", _bake_proj_hedgehog(80))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_frog_bubble", _bake_proj_frog_bubble(72))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_duck_gust", _bake_proj_duck_gust(112))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_soundwave", _bake_proj_soundwave(64))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_fish_boom", _bake_pickup_fish(96, 56))
	_pack(atlas, MAIN_SIZE, _main_uvs, "proj_carrot", _bake_proj_carrot(80, 56))

	# 7. All 7 Procedural Props (including Street Planter & Blind-Box Supply Van!)
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_taxi", _bake_prop_taxi(160, 128))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_cherry_ready", _bake_prop_cherry(144, 152, true))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_cherry_cd", _bake_prop_cherry(144, 152, false))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_tower_body", _bake_prop_tower(144, 192))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_onsen", _bake_prop_onsen(224))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_planter", _bake_prop_planter(128))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_supply_van", _bake_prop_supply_van(176, 136))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_extraction_gate", _bake_prop_extraction_gate(192, 192))
	_pack(atlas, MAIN_SIZE, _main_uvs, "prop_street_shrine", _bake_prop_street_shrine(144, 152))

	_main_used_y = _py + _row_h + PAD
	_main_tex = ImageTexture.create_from_image(atlas)
	ArtAssets.release_keys(release_main_keys)


# ==============================================================================
# BUILD VFX 2048x2048 VOLUMETRIC 3D SPRITE ATLAS (UP TO 16 VFX PNGs = 1 DRAW CALL!)
# ==============================================================================

static func _build_vfx_atlas() -> void:
	var atlas := Image.create(VFX_SIZE, VFX_SIZE, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	_vfx_uvs.clear()
	_vfx_aspects.clear()
	_reset_packer()

	var kinds := [
		"slash", "impact", "tornado", "nova", "mandala", "sakura",
		"bolt_pillar", "cross_slash", "fusion_dome",
		"ground_crack", "claw_arc", "fire_burst", "volt_arc", "zen_wave", "hit_flash",
	]
	var release_vfx_keys: Array[String] = []
	for k in kinds:
		var tex := ArtAssets.get_vfx_tex(k)
		if tex != null:
			var w := maxf(1.0, float(tex.get_width()))
			var h := maxf(1.0, float(tex.get_height()))
			_vfx_aspects[k] = h / w
			_pack_loaded_tex(atlas, VFX_SIZE, _vfx_uvs, k, tex, 384)
		release_vfx_keys.append("vfx_" + String(k))

	_vfx_used_y = _py + _row_h + PAD
	_vfx_tex = ImageTexture.create_from_image(atlas)
	ArtAssets.release_keys(release_vfx_keys)


# ==============================================================================
# CRISP SOFTWARE-AA SDF SPRITE BAKERS (RUNS ONCE AT STARTUP, ~15ms TOTAL!)
# ==============================================================================

static func _blend_px(img: Image, x: int, y: int, col: Color) -> void:
	if col.a <= 0.002 or x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var dst := img.get_pixel(x, y)
	if dst.a <= 0.001:
		img.set_pixel(x, y, col)
	else:
		var out_a := col.a + dst.a * (1.0 - col.a)
		if out_a <= 0.001:
			return
		var r := (col.r * col.a + dst.r * dst.a * (1.0 - col.a)) / out_a
		var g := (col.g * col.a + dst.g * dst.a * (1.0 - col.a)) / out_a
		var b := (col.b * col.a + dst.b * dst.a * (1.0 - col.a)) / out_a
		img.set_pixel(x, y, Color(r, g, b, out_a))


static func _aa_circle(img: Image, cx: float, cy: float, r: float, fill: Color, ow: float = 0.0, ocol: Color = OUTLINE) -> void:
	var outer := r + ow + 1.5
	var x0 := maxi(0, int(floor(cx - outer)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + outer)))
	var y0 := maxi(0, int(floor(cy - outer)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + outer)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - cy).length()
			if ow > 0.0:
				var oa := clampf((r + ow - d) + 0.5, 0.0, 1.0)
				if oa > 0.0:
					var fa := clampf((r - d) + 0.5, 0.0, 1.0)
					if fa >= 0.999:
						_blend_px(img, x, y, fill)
					elif fa > 0.0:
						var mix_c := ocol.lerp(fill, fa)
						mix_c.a = oa * maxf(ocol.a, fill.a)
						_blend_px(img, x, y, mix_c)
					else:
						_blend_px(img, x, y, Color(ocol.r, ocol.g, ocol.b, ocol.a * oa))
			else:
				var fa := clampf((r - d) + 0.5, 0.0, 1.0)
				if fa > 0.0:
					_blend_px(img, x, y, Color(fill.r, fill.g, fill.b, fill.a * fa))


static func _aa_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, fill: Color, ow: float = 0.0, ocol: Color = OUTLINE) -> void:
	var x0 := maxi(0, int(floor(cx - rx - ow - 2.0)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + rx + ow + 2.0)))
	var y0 := maxi(0, int(floor(cy - ry - ow - 2.0)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + ry + ow + 2.0)))
	var avg_r := (rx + ry) * 0.5
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var nx := (float(x) + 0.5 - cx) / maxf(rx, 1.0)
			var ny := (float(y) + 0.5 - cy) / maxf(ry, 1.0)
			var nd := sqrt(nx * nx + ny * ny)
			var d_px := (nd - 1.0) * avg_r
			if ow > 0.0:
				var oa := clampf(ow - d_px + 0.5, 0.0, 1.0)
				if oa > 0.0:
					var fa := clampf(-d_px + 0.5, 0.0, 1.0)
					if fa >= 0.999:
						_blend_px(img, x, y, fill)
					elif fa > 0.0:
						var mc := ocol.lerp(fill, fa)
						mc.a = oa * maxf(ocol.a, fill.a)
						_blend_px(img, x, y, mc)
					else:
						_blend_px(img, x, y, Color(ocol.r, ocol.g, ocol.b, ocol.a * oa))
			else:
				var fa := clampf(-d_px + 0.5, 0.0, 1.0)
				if fa > 0.0:
					_blend_px(img, x, y, Color(fill.r, fill.g, fill.b, fill.a * fa))


static func _aa_round_rect(img: Image, rect: Rect2, rad: float, fill: Color, ow: float = 0.0, ocol: Color = OUTLINE) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	var cy := rect.position.y + rect.size.y * 0.5
	var hx := maxf(1.0, rect.size.x * 0.5 - rad)
	var hy := maxf(1.0, rect.size.y * 0.5 - rad)
	var x0 := maxi(0, int(floor(rect.position.x - ow - 2.0)))
	var x1 := mini(img.get_width() - 1, int(ceil(rect.end.x + ow + 2.0)))
	var y0 := maxi(0, int(floor(rect.position.y - ow - 2.0)))
	var y1 := mini(img.get_height() - 1, int(ceil(rect.end.y + ow + 2.0)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var qx := absf(float(x) + 0.5 - cx) - hx
			var qy := absf(float(y) + 0.5 - cy) - hy
			var d := Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - rad
			if ow > 0.0:
				var oa := clampf(ow - d + 0.5, 0.0, 1.0)
				if oa > 0.0:
					var fa := clampf(-d + 0.5, 0.0, 1.0)
					if fa >= 0.999:
						_blend_px(img, x, y, fill)
					elif fa > 0.0:
						var mc := ocol.lerp(fill, fa)
						mc.a = oa * maxf(ocol.a, fill.a)
						_blend_px(img, x, y, mc)
					else:
						_blend_px(img, x, y, Color(ocol.r, ocol.g, ocol.b, ocol.a * oa))
			else:
				var fa := clampf(-d + 0.5, 0.0, 1.0)
				if fa > 0.0:
					_blend_px(img, x, y, Color(fill.r, fill.g, fill.b, fill.a * fa))


static func _aa_segment(img: Image, a: Vector2, b: Vector2, half_w: float, col: Color) -> void:
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.0001)
	var x0 := maxi(0, int(floor(minf(a.x, b.x) - half_w - 2.0)))
	var x1 := mini(img.get_width() - 1, int(ceil(maxf(a.x, b.x) + half_w + 2.0)))
	var y0 := maxi(0, int(floor(minf(a.y, b.y) - half_w - 2.0)))
	var y1 := mini(img.get_height() - 1, int(ceil(maxf(a.y, b.y) + half_w + 2.0)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var h := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
			var d := (p - (a + ab * h)).length() - half_w
			var fa := clampf(-d + 0.5, 0.0, 1.0)
			if fa > 0.0:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, col.a * fa))


static func _bake_shadow_oval(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.5
	var rx := float(w) * 0.44
	var ry := float(h) * 0.40
	for y in range(h):
		for x in range(w):
			var nx := (float(x) + 0.5 - cx) / rx
			var ny := (float(y) + 0.5 - cy) / ry
			var d := sqrt(nx * nx + ny * ny)
			if d < 1.0:
				var a := clampf((1.0 - d) * 2.2, 0.0, 1.0)
				img.set_pixel(x, y, Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, a))
	return img


static func _bake_disc(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_circle(img, s * 0.5, s * 0.5, s * 0.46, Color.WHITE)
	return img


static func _bake_soft_disc(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	var r := float(s) * 0.48
	for y in range(s):
		for x in range(s):
			var d := Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length() / r
			if d < 1.0:
				var a := (1.0 - d) * (1.0 - d)
				img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


static func _bake_ring(s: int, r_in_ratio: float, r_out_ratio: float) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	var r_in := c * r_in_ratio
	var r_out := c * r_out_ratio
	for y in range(s):
		for x in range(s):
			var d := Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length()
			var a := clampf(r_out - d + 0.5, 0.0, 1.0) * clampf(d - r_in + 0.5, 0.0, 1.0)
			if a > 0.002:
				img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


static func _bake_star(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_segment(img, Vector2(6, c), Vector2(s - 6, c), 3.0, Color.WHITE)
	_aa_segment(img, Vector2(c, 6), Vector2(c, s - 6), 3.0, Color.WHITE)
	_aa_circle(img, c, c, s * 0.19, Color.WHITE)
	return img


static func _bake_heart(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	var sc := float(s) * 0.34
	for y in range(s):
		for x in range(s):
			var px := (float(x) + 0.5 - c) / sc
			var py := -(float(y) + 0.5 - c * 1.06) / sc
			var v := pow(px * px + py * py - 1.0, 3.0) - px * px * py * py * py
			var a := clampf(-v * 2.8 + 0.5, 0.0, 1.0)
			if a > 0.002:
				img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


static func _bake_leaf(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_ellipse(img, w * 0.5, h * 0.5, w * 0.40, h * 0.34, Color.WHITE, 3.0, Color(0.55, 0.42, 0.35, 0.8))
	return img


static func _bake_bone(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_round_rect(img, Rect2(10, 9, w - 20, h - 18), 5.0, Color("#FFF6E8"), 3.0, OUTLINE)
	_aa_circle(img, 12, 10, 6.0, Color("#FFF6E8"), 2.5, OUTLINE)
	_aa_circle(img, 12, h - 10, 6.0, Color("#FFF6E8"), 2.5, OUTLINE)
	_aa_circle(img, w - 12, 10, 6.0, Color("#FFF6E8"), 2.5, OUTLINE)
	_aa_circle(img, w - 12, h - 10, 6.0, Color("#FFF6E8"), 2.5, OUTLINE)
	_aa_round_rect(img, Rect2(12, 11, w - 24, h - 22), 4.0, Color("#FFF6E8"), 0.0)
	return img


static func _bake_starburst(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	var max_r := float(s) * 0.46
	for y in range(s):
		for x in range(s):
			var dx := float(x) + 0.5 - c
			var dy := float(y) + 0.5 - c
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var wave := 0.44 + 0.56 * pow(absf(cos(ang * 4.0)), 1.6)
			var edge := max_r * wave
			var a := clampf(edge - r + 0.8, 0.0, 1.0)
			if a > 0.002:
				var core := clampf((max_r * 0.36 - r) * 0.25 + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * lerpf(0.92, 1.0, core)))
	return img


static func _bake_crown(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pts := [Vector2(10, 34), Vector2(8, 12), Vector2(22, 22), Vector2(32, 6), Vector2(42, 22), Vector2(56, 12), Vector2(54, 34)]
	var poly := PackedVector2Array(pts)
	for y in range(h):
		for x in range(w):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			if Geometry2D.is_point_in_polygon(p, poly):
				img.set_pixel(x, y, Color("#FFD166"))
	for i in range(pts.size()):
		_aa_segment(img, pts[i], pts[(i + 1) % pts.size()], 2.2, OUTLINE)
	return img


static func _bake_mark(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.30, Color("#FF7A6B", 0.35), 4.0, Color("#FF5964"))
	_aa_segment(img, Vector2(6, c), Vector2(s - 6, c), 2.6, Color("#FFD166"))
	_aa_segment(img, Vector2(c, 6), Vector2(c, s - 6), 2.6, Color("#FFD166"))
	return img


static func _bake_bolt_icon(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_segment(img, Vector2(14, 6), Vector2(32, 22), 4.0, Color("#5CAEFF"))
	_aa_segment(img, Vector2(32, 22), Vector2(16, 42), 3.6, Color("#FFD166"))
	return img


static func _pack_pill_3slice(atlas_img: Image, atlas_dim: int, uvs: Dictionary) -> void:
	var full := _bake_rounded_box(128, 48, 20.0, Color("#FFFDF8"), OUTLINE, 3.8)
	var left_img := full.get_region(Rect2i(0, 0, 24, 48))
	var mid_img := full.get_region(Rect2i(48, 0, 16, 48))
	var right_img := full.get_region(Rect2i(104, 0, 24, 48))
	_pack(atlas_img, atlas_dim, uvs, "fx_pill_l", left_img, 0.5)
	_pack(atlas_img, atlas_dim, uvs, "fx_pill_m", mid_img, 0.5)
	_pack(atlas_img, atlas_dim, uvs, "fx_pill_r", right_img, 0.5)
	_pack(atlas_img, atlas_dim, uvs, "fx_bubble_bg", full, 0.5)


static func _bake_rounded_box(w: int, h: int, rad: float, fill: Color, ocol: Color, ow: float) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_round_rect(img, Rect2(ow + 2, ow + 2, w - (ow + 2) * 2.0, h - (ow + 2) * 2.0), rad, fill, ow, ocol)
	return img


static func _bake_pickup_bubble(s: int, col: Color, ow: float) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.35, col, ow, OUTLINE)
	_aa_circle(img, c - s * 0.11, c - s * 0.11, s * 0.11, Color.WHITE)
	return img


static func _bake_pickup_snack(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.36, Color("#FF9EB5"), 4.2, OUTLINE)
	_aa_circle(img, c - 6, c - 4, 3.6, Color("#FFF8EE"))
	_aa_circle(img, c + 6, c + 2, 3.6, Color("#FFF8EE"))
	_aa_circle(img, c, c + 7, 3.6, Color("#FFD166"))
	return img


static func _bake_pickup_fish(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cy := float(h) * 0.5
	# Tail triangle
	var tail := PackedVector2Array([Vector2(w * 0.34, cy), Vector2(w * 0.08, cy - h * 0.30), Vector2(w * 0.08, cy + h * 0.30)])
	for y in range(h):
		for x in range(w):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), tail):
				img.set_pixel(x, y, Color("#FF8C42"))
	_aa_segment(img, tail[0], tail[1], 2.4, OUTLINE)
	_aa_segment(img, tail[1], tail[2], 2.4, OUTLINE)
	_aa_segment(img, tail[2], tail[0], 2.4, OUTLINE)
	_aa_ellipse(img, w * 0.58, cy, w * 0.32, h * 0.30, Color("#FFB703"), 3.6, OUTLINE)
	_aa_circle(img, w * 0.72, cy - h * 0.07, 3.2, OUTLINE)
	return img


static func _bake_pickup_magnet(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.42, Color("#7CC6FE", 0.28))
	for y in range(s):
		for x in range(s):
			var dx := float(x) + 0.5 - c
			var dy := float(y) + 0.5 - c
			if dy <= 2.0:
				var d := sqrt(dx * dx + dy * dy)
				if d >= 10.0 and d <= 22.0:
					var is_out := d < 12.8 or d > 19.2
					_blend_px(img, x, y, OUTLINE if is_out else Color("#FF6B6B"))
	_aa_round_rect(img, Rect2(c - 22, c - 1, 12, 18), 3.0, Color("#E6F4FF"), 2.8, OUTLINE)
	_aa_round_rect(img, Rect2(c + 10, c - 1, 12, 18), 3.0, Color("#E6F4FF"), 2.8, OUTLINE)
	return img


static func _bake_pickup_chest(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.44, Color("#FFD166", 0.34))
	_aa_round_rect(img, Rect2(c - 26, c - 19, 52, 38), 9.0, Color("#FFB703"), 4.0, OUTLINE)
	_aa_round_rect(img, Rect2(c - 23, c - 4, 46, 9), 2.0, Color("#FF7AA2"), 0.0)
	_aa_circle(img, c, c + 1, 7.5, Color("#FFFDF8"), 3.2, OUTLINE)
	return img


static func _bake_proj_seed(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_ellipse(img, w * 0.5, h * 0.5, w * 0.36, h * 0.28, Color("#FFE082"), 3.4, OUTLINE)
	_aa_segment(img, Vector2(w * 0.34, h * 0.5), Vector2(w * 0.66, h * 0.5), 1.6, OUTLINE)
	return img


static func _bake_proj_water(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_aa_ellipse(img, w * 0.5, h * 0.5, w * 0.36, h * 0.32, Color.WHITE, 3.4, OUTLINE)
	_aa_circle(img, w * 0.58, h * 0.38, 3.8, Color.WHITE)
	return img


static func _bake_proj_golden_nut(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.44, Color("#FFD166", 0.32))
	_aa_circle(img, c, c, s * 0.32, Color("#FFB703"), 4.0, OUTLINE)
	_aa_circle(img, c - 6, c - 6, 5.5, Color("#FFF8EE"))
	return img


static func _bake_proj_yuzu(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.40, Color("#FFA822", 0.28))
	_aa_circle(img, c, c + 2, s * 0.30, Color("#FFA822"), 3.6, OUTLINE)
	_aa_circle(img, c - 5, c - 3, 4.2, Color("#FFE299"))
	_aa_circle(img, c + 3, c - 13, 5.0, Color("#64C987"), 2.0, OUTLINE)
	return img


static func _bake_proj_hedgehog(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.42, Color("#FFB703", 0.28))
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		var dir := Vector2(cos(a), sin(a))
		_aa_segment(img, Vector2(c, c), Vector2(c, c) + dir * (s * 0.38), 4.6, OUTLINE)
		_aa_segment(img, Vector2(c, c), Vector2(c, c) + dir * (s * 0.33), 2.4, Color("#FFD166"))
	_aa_circle(img, c, c, s * 0.24, Color("#D8A47F"), 3.6, OUTLINE)
	return img


static func _bake_proj_frog_bubble(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.38, Color("#A8E6FF", 0.45), 4.4, Color("#7CC6FE"))
	_aa_circle(img, c - 9, c - 10, 5.5, Color.WHITE)
	return img


static func _bake_proj_duck_gust(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	for y in range(s):
		for x in range(s):
			var dx := float(x) + 0.5 - c * 0.72
			var dy := float(y) + 0.5 - c
			var ang := atan2(dy, dx)
			if absf(ang) <= 1.02:
				var r := sqrt(dx * dx + dy * dy)
				var a1 := clampf(6.5 - absf(r - s * 0.38), 0.0, 1.0)
				if a1 > 0.0:
					_blend_px(img, x, y, Color("#7ED9B8", a1 * 0.88))
				var a2 := clampf(3.8 - absf(r - s * 0.28), 0.0, 1.0)
				if a2 > 0.0:
					_blend_px(img, x, y, Color("#FFFDF8", a2 * 0.85))
	return img


static func _bake_proj_soundwave(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.38, Color("#FF5964", 0.28), 4.5, Color("#FF5964"))
	_aa_circle(img, c, c, s * 0.20, Color(0, 0, 0, 0), 3.4, Color("#FFD166"))
	return img


static func _bake_proj_carrot(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cy := float(h) * 0.5
	var body := PackedVector2Array([Vector2(w * 0.86, cy), Vector2(w * 0.26, cy - 16), Vector2(w * 0.26, cy + 16)])
	for y in range(h):
		for x in range(w):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), body):
				img.set_pixel(x, y, Color("#FF8C42"))
	_aa_segment(img, body[0], body[1], 2.8, OUTLINE)
	_aa_segment(img, body[1], body[2], 2.8, OUTLINE)
	_aa_segment(img, body[2], body[0], 2.8, OUTLINE)
	_aa_circle(img, w * 0.20, cy - 7, 7.5, Color("#64C987"), 2.8, OUTLINE)
	_aa_circle(img, w * 0.20, cy + 7, 7.5, Color("#64C987"), 2.8, OUTLINE)
	return img


static func _bake_prop_taxi(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.58
	_aa_circle(img, cx - 34, cy + 24, 15.0, Color("#5A453A"), 4.2, OUTLINE)
	_aa_circle(img, cx + 34, cy + 24, 15.0, Color("#5A453A"), 4.2, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 60, cy - 20, 120, 44), 16.0, Color("#FFD166"), 4.8, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 36, cy - 46, 72, 32), 14.0, Color("#FFE599"), 4.4, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 17, cy - 58, 34, 15), 6.0, Color("#FF7A6B"), 3.6, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 26, cy - 40, 52, 20), 7.0, Color("#C9ECFF"), 3.2, OUTLINE)
	for i in range(5):
		_aa_round_rect(img, Rect2(cx - 40 + i * 17, cy, 8, 8), 1.0, OUTLINE, 0.0)
	return img


static func _bake_prop_cherry(w: int, h: int, ready: bool) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.62
	_aa_round_rect(img, Rect2(cx - 14, cy - 14, 28, 52), 8.0, Color("#B8845C"), 4.2, OUTLINE)
	var p1 := Color("#FFB5C8") if ready else Color("#DFC4CB")
	var p2 := Color("#FFD2DF") if ready else Color("#EDE0E4")
	_aa_circle(img, cx - 28, cy - 24, 34.0, p1, 4.2, OUTLINE)
	_aa_circle(img, cx + 28, cy - 24, 34.0, p1, 4.2, OUTLINE)
	_aa_circle(img, cx, cy - 46, 38.0, p2, 4.2, OUTLINE)
	if ready:
		for pt in [Vector2(cx - 34, cy - 34), Vector2(cx + 32, cy - 28), Vector2(cx - 8, cy - 62), Vector2(cx + 14, cy - 42)]:
			_aa_circle(img, pt.x, pt.y, 5.5, Color("#FFFDF8", 0.92))
	return img


static func _bake_prop_tower(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.60
	_aa_round_rect(img, Rect2(cx - 42, cy - 82, 84, 128), 18.0, Color("#FF7AA2"), 5.2, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 50, cy - 100, 100, 26), 11.0, Color("#FFD166"), 4.8, OUTLINE)
	_aa_circle(img, cx, cy - 44, 24.0, OUTLINE, 4.0, OUTLINE)
	_aa_circle(img, cx, cy - 44, 11.5, Color("#7CC6FE"), 3.0, OUTLINE)
	_aa_circle(img, cx, cy + 10, 27.0, OUTLINE, 4.0, OUTLINE)
	_aa_circle(img, cx, cy + 10, 13.0, Color("#FFD166"), 3.0, OUTLINE)
	return img


static func _bake_prop_onsen(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.45, Color("#D7BC9A", 0.88), 4.0, OUTLINE)
	_aa_circle(img, c, c, s * 0.40, Color("#8CE4F7", 0.72))
	_aa_circle(img, c, c, s * 0.31, Color("#B6F0FC", 0.52))
	for i in range(5):
		var a := float(i) * (TAU / 5.0)
		var yp := Vector2(c + cos(a) * s * 0.22, c + sin(a) * s * 0.19)
		_aa_circle(img, yp.x, yp.y, 7.5, Color("#FFA822"), 2.4, OUTLINE)
		_aa_circle(img, yp.x - 2, yp.y - 2, 2.2, Color("#FFE299"))
		_aa_circle(img, yp.x + 2, yp.y - 7.5, 2.8, Color("#64C987"))
	return img


static func _bake_prop_planter(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	# Cozy cream stone street planter rim + lush mint bush + pastel blossoms (navigable cover obstacle!)
	_aa_circle(img, c, c + 4, s * 0.41, Color("#E7D6C2"), 4.2, OUTLINE)
	_aa_circle(img, c, c, s * 0.34, Color("#8CE6A8"), 3.6, OUTLINE)
	_aa_circle(img, c - 12, c - 10, s * 0.19, Color("#A9F0BE"), 0.0)
	_aa_circle(img, c + 14, c + 6, s * 0.16, Color("#73D496"), 0.0)
	for fp in [Vector2(c - 15, c - 10), Vector2(c + 16, c - 8), Vector2(c - 4, c + 14), Vector2(c + 8, c - 20)]:
		_aa_circle(img, fp.x, fp.y, 7.0, Color("#FFB5C8"), 2.2, OUTLINE)
		_aa_circle(img, fp.x, fp.y, 2.6, Color("#FFF8EE"))
	return img


static func _bake_pickup_coin(s: int) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	_aa_circle(img, c, c, s * 0.39, Color("#FFD166"), 3.6, OUTLINE)
	_aa_circle(img, c, c, s * 0.28, Color("#FFB703"), 0.0)
	_aa_circle(img, c - 4.0, c - 4.0, s * 0.12, Color("#FFF8DC", 0.9), 0.0)
	_aa_circle(img, c, c + 2.0, s * 0.10, Color("#FFFDF8", 0.92), 0.0)
	return img


static func _bake_prop_supply_van(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.58
	# Cozy macaron mint-and-butter blind-box supply van!
	_aa_round_rect(img, Rect2(cx - 64, cy - 42, 128, 66), 16.0, Color("#7ED9B8"), 5.0, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 58, cy - 58, 96, 26), 11.0, Color("#FFD166"), 4.6, OUTLINE)
	# Awning stripes (pink/cream cute cafe stall look!)
	for i in range(4):
		var col := Color("#FF8FAB") if i % 2 == 0 else Color("#FFFDF8")
		_aa_round_rect(img, Rect2(cx - 56 + float(i) * 24.0, cy - 34, 22, 14), 5.0, col, 2.4, OUTLINE)
	# Front windshield & serving counter window
	_aa_round_rect(img, Rect2(cx + 28, cy - 30, 26, 24), 7.0, Color("#A8E6FF"), 3.4, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 48, cy - 16, 66, 24), 7.0, Color("#FFF8EE"), 3.4, OUTLINE)
	# Wheels
	_aa_circle(img, cx - 36, cy + 26, 15.0, OUTLINE, 0.0)
	_aa_circle(img, cx - 36, cy + 26, 6.5, Color("#FFFDF8"), 0.0)
	_aa_circle(img, cx + 38, cy + 26, 15.0, OUTLINE, 0.0)
	_aa_circle(img, cx + 38, cy + 26, 6.5, Color("#FFFDF8"), 0.0)
	return img


static func _bake_note_icon(s: int) -> Image:
	# Crisp musical eighth-note (♪) SDF sprite — renders in Pass 1 with ZERO draw_string / Emoji fallback!
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var sc := float(s) / 48.0
	# Stem + flag
	_aa_round_rect(img, Rect2(24.0 * sc, 7.0 * sc, 6.0 * sc, 27.0 * sc), 2.5 * sc, Color.WHITE, 2.2 * sc, OUTLINE)
	_aa_round_rect(img, Rect2(25.0 * sc, 7.0 * sc, 15.0 * sc, 8.0 * sc), 3.5 * sc, Color.WHITE, 2.2 * sc, OUTLINE)
	# Notehead oval
	_aa_ellipse(img, 18.0 * sc, 35.0 * sc, 9.5 * sc, 7.2 * sc, Color.WHITE, 2.4 * sc, OUTLINE)
	return img


static func bake_enemy_boss_crane_image(s: int = 192) -> Image:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	var sc := float(s) / 192.0
	# Crane turret shadow base & crawler treads
	_aa_round_rect(img, Rect2(34 * sc, 118 * sc, 124 * sc, 42 * sc), 14 * sc, Color("#5A453A"), 5.0 * sc, OUTLINE)
	for i in range(4):
		_aa_circle(img, (52 + i * 29) * sc, 139 * sc, 10 * sc, Color("#FFD166"), 3.0 * sc, OUTLINE)
	# Yellow/Coral Crane Cab with hazard stripes
	_aa_round_rect(img, Rect2(44 * sc, 56 * sc, 104 * sc, 72 * sc), 16 * sc, Color("#FFB703"), 5.2 * sc, OUTLINE)
	_aa_round_rect(img, Rect2(56 * sc, 66 * sc, 52 * sc, 30 * sc), 8 * sc, Color("#A8E6FF"), 3.8 * sc, OUTLINE)
	for i in range(4):
		_aa_round_rect(img, Rect2((52 + i * 24) * sc, 104 * sc, 14 * sc, 14 * sc), 3 * sc, OUTLINE if i % 2 == 0 else Color("#FF7A6B"), 0.0)
	# Giant Rotating Boom Arm + Hook
	_aa_segment(img, Vector2(88 * sc, 62 * sc), Vector2(174 * sc, 24 * sc), 9.0 * sc, OUTLINE)
	_aa_segment(img, Vector2(88 * sc, 62 * sc), Vector2(174 * sc, 24 * sc), 5.5 * sc, Color("#FF7A6B"))
	_aa_segment(img, Vector2(18 * sc, 48 * sc), Vector2(88 * sc, 62 * sc), 7.5 * sc, OUTLINE)
	_aa_segment(img, Vector2(18 * sc, 48 * sc), Vector2(88 * sc, 62 * sc), 4.5 * sc, Color("#FFD166"))
	# Counterweight & Wrecking Hook
	_aa_round_rect(img, Rect2(12 * sc, 34 * sc, 28 * sc, 26 * sc), 6 * sc, Color("#FF5964"), 3.6 * sc, OUTLINE)
	_aa_segment(img, Vector2(166 * sc, 28 * sc), Vector2(166 * sc, 76 * sc), 2.5 * sc, OUTLINE)
	_aa_circle(img, 166 * sc, 82 * sc, 11 * sc, Color("#FFD166"), 3.8 * sc, OUTLINE)
	# Angry Cartoon Eyes on Cab
	_aa_circle(img, 124 * sc, 78 * sc, 9.0 * sc, Color("#FFFDF8"), 3.2 * sc, OUTLINE)
	_aa_circle(img, 126 * sc, 79 * sc, 4.2 * sc, Color("#FF5964"), 0.0)
	_aa_segment(img, Vector2(114 * sc, 65 * sc), Vector2(134 * sc, 71 * sc), 2.8 * sc, OUTLINE)
	return img


static func _bake_prop_extraction_gate(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.56
	# Glowing Sunny Meadow Portal Core
	_aa_ellipse(img, cx, cy, w * 0.34, h * 0.36, Color("#7ED9B8", 0.52), 4.5, Color("#64C987"))
	_aa_ellipse(img, cx, cy, w * 0.25, h * 0.27, Color("#FFF8DC", 0.85), 0.0)
	_aa_ellipse(img, cx, cy, w * 0.16, h * 0.18, Color("#FFD166", 0.90), 0.0)
	# Floral Arch Frame
	_aa_round_rect(img, Rect2(cx - 64, cy - 10, 22, 74), 9.0, Color("#FFFDF8"), 4.2, OUTLINE)
	_aa_round_rect(img, Rect2(cx + 42, cy - 10, 22, 74), 9.0, Color("#FFFDF8"), 4.2, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 72, cy - 72, 144, 28), 13.0, Color("#FFD166"), 4.5, OUTLINE)
	# Sun Emblem + Blossoms
	_aa_circle(img, cx, cy - 60, 18.0, Color("#FFB703"), 4.0, OUTLINE)
	_aa_circle(img, cx, cy - 60, 10.0, Color("#FFF8DC"), 0.0)
	for pt in [Vector2(cx - 48, cy - 58), Vector2(cx + 48, cy - 58), Vector2(cx - 53, cy + 28), Vector2(cx + 53, cy + 28)]:
		_aa_circle(img, pt.x, pt.y, 9.5, Color("#FFB5C8"), 3.0, OUTLINE)
		_aa_circle(img, pt.x, pt.y, 3.6, Color("#FFFDF8"), 0.0)
	return img


static func _bake_prop_street_shrine(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w) * 0.5
	var cy := float(h) * 0.62
	# Soft Mystical Aura + Stone Pedestal
	_aa_circle(img, cx, cy - 18, w * 0.36, Color("#B983FF", 0.24), 0.0)
	_aa_round_rect(img, Rect2(cx - 44, cy + 16, 88, 28), 10.0, Color("#D8C8EC"), 4.2, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 32, cy - 14, 64, 34), 8.0, Color("#EDE4FA"), 4.0, OUTLINE)
	# Shrine Canopy Roof
	_aa_round_rect(img, Rect2(cx - 50, cy - 68, 100, 22), 10.0, Color("#9B72FF"), 4.2, OUTLINE)
	_aa_round_rect(img, Rect2(cx - 36, cy - 82, 72, 16), 8.0, Color("#FFD166"), 3.6, OUTLINE)
	# Floating Crystal Orb
	_aa_circle(img, cx, cy - 32, 18.0, Color("#C5A3FF"), 3.8, OUTLINE)
	_aa_circle(img, cx - 5, cy - 37, 6.0, Color("#FFFDF8", 0.92), 0.0)
	return img
