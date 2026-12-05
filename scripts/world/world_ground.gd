class_name WorldGround
extends Node2D

const T := 256
const TF := 256.0
const ATLAS_GRID := 4
const ATLAS_PX := T * ATLAS_GRID

static var _atlas_tex: ImageTexture = null
static var _tile_uvs: Dictionary = {} # key -> Rect2 (normalized UV)

var camera_ref: Camera2D = null
var _last_bounds: Vector4i = Vector4i(999999, 999999, -999999, -999999)
var _batcher: QuadBatcher = QuadBatcher.new(128)
var last_tile_count: int = 0


static func clear_cache() -> void:
	_atlas_tex = null
	_tile_uvs.clear()


func _ready() -> void:
	z_index = -20
	if _atlas_tex == null:
		_bake_all_tiles()
	queue_redraw()


func _compute_bounds() -> Vector4i:
	var center := camera_ref.get_screen_center_position() if camera_ref != null else Vector2.ZERO
	var vp := get_viewport_rect().size
	if vp.x <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var z := camera_ref.zoom if camera_ref != null else Vector2.ONE
	var world_vp := Vector2(vp.x / maxf(z.x, 0.35), vp.y / maxf(z.y, 0.35))
	# Extra 1.5-tile hysteresis pad so camera movement inside a tile needs ZERO redraws!
	var half := world_vp * 0.5 + Vector2(TF * 1.5, TF * 1.5)
	return Vector4i(
		int(floor((center.x - half.x) / TF)),
		int(floor((center.y - half.y) / TF)),
		int(floor((center.x + half.x) / TF)),
		int(floor((center.y + half.y) / TF))
	)


func _process(_delta: float) -> void:
	var b := _compute_bounds()
	if b != _last_bounds:
		_last_bounds = b
		queue_redraw()


func _draw() -> void:
	if _atlas_tex == null:
		return
	var b := _compute_bounds()
	_last_bounds = b
	_batcher.begin()
	for gx in range(b.x, b.z + 1):
		var wx := float(gx) * TF
		for gy in range(b.y, b.w + 1):
			var key := _pick_tile_key(gx, gy)
			var uv: Rect2 = _tile_uvs[key]
			_batcher.add_rect(Rect2(wx, float(gy) * TF, TF, TF), uv, Color.WHITE)
	last_tile_count = _batcher.get_quad_count()
	_batcher.flush(get_canvas_item(), _atlas_tex.get_rid())


func _hash2i(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	h = ((h >> 13) ^ h) * 1274126177
	return absi(h)


func _pick_tile_key(gx: int, gy: int) -> String:
	var h := _hash2i(gx, gy)
	# Organic spatial biome transition based on distance from downtown (0,0) with subtle organic neighborhood wobble!
	var world_center := Vector2((float(gx) + 0.5) * TF, (float(gy) + 0.5) * TF)
	var wobble := float((h % 280) - 140)
	var dist := world_center.length() + wobble

	var biome := 0
	if dist >= BalanceConfig.BIOME_GREENWAY_RADIUS:
		biome = 2
	elif dist >= BalanceConfig.BIOME_COMMERCIAL_RADIUS:
		biome = 1

	var is_vx := (posmod(gx, 4) == 0)
	var is_hy := (posmod(gy, 4) == 0)

	match biome:
		0:
			if is_vx and is_hy: return "res_cross"
			if is_vx: return "res_road_v"
			if is_hy: return "res_road_h"
			return "res_garden" if (h % 5 == 0) else "res_plaza"
		1:
			if is_vx and is_hy: return "com_cross"
			if is_vx: return "com_road_v"
			if is_hy: return "com_road_h"
			return "com_cafe" if (h % 5 == 0) else "com_plaza"
		_:
			if is_vx and is_hy: return "grn_cross"
			if is_vx: return "grn_path_v"
			if is_hy: return "grn_path_h"
			return "grn_daisy" if (h % 2 == 0) else "grn_meadow"


# ==============================================================================
# ONE-TIME STARTUP BAKER FOR PAINTERLY PASTEL 256x256 SEAMLESS MODULAR BLOCKS
# ==============================================================================

static func _bake_all_tiles() -> void:
	var defs := [
		["res_plaza", _make_plaza_tile(Color("#F7EFE2"), Color("#F1E4D1"), Color("#E4D4BE"), false)],
		["res_garden", _make_garden_plaza_tile(Color("#F7EFE2"), Color("#E4D4BE"), Color("#B9E6A8"), Color("#FFB5C8"))],
		["res_road_h", _make_road_tile(false, Color("#DFD5CA"), Color("#F3E8D8"), Color("#FFD166"), Color("#C9BBAF"))],
		["res_road_v", _make_road_tile(true, Color("#DFD5CA"), Color("#F3E8D8"), Color("#FFD166"), Color("#C9BBAF"))],
		["res_cross", _make_crosswalk_tile(Color("#DFD5CA"), Color("#F3E8D8"), Color("#FFB3C6"), Color("#FFF2DC"))],
		["com_plaza", _make_plaza_tile(Color("#EFF6F2"), Color("#E4F0EA"), Color("#D2E3DB"), true)],
		["com_cafe", _make_garden_plaza_tile(Color("#EFF6F2"), Color("#D2E3DB"), Color("#CBEFD8"), Color("#FFD166"))],
		["com_road_h", _make_road_tile(false, Color("#D6E2E0"), Color("#EDF5F2"), Color("#FFD166"), Color("#BCCBC8"))],
		["com_road_v", _make_road_tile(true, Color("#D6E2E0"), Color("#EDF5F2"), Color("#FFD166"), Color("#BCCBC8"))],
		["com_cross", _make_crosswalk_tile(Color("#D6E2E0"), Color("#EDF5F2"), Color("#7ED9B8"), Color("#FFF8E1"))],
		["grn_meadow", _make_meadow_tile(Color("#BEE8A4"), Color("#B0DF95"), false)],
		["grn_daisy", _make_meadow_tile(Color("#BEE8A4"), Color("#B0DF95"), true)],
		["grn_path_h", _make_park_path_tile(false)],
		["grn_path_v", _make_park_path_tile(true)],
		["grn_cross", _make_park_cross_tile()],
	]
	var atlas := Image.create(ATLAS_PX, ATLAS_PX, false, Image.FORMAT_RGBA8)
	_tile_uvs.clear()
	var inv := 1.0 / float(ATLAS_PX)
	for i in range(defs.size()):
		var key: String = String(defs[i][0])
		var src_img: Image = defs[i][1]
		var gx := i % ATLAS_GRID
		var gy := i / ATLAS_GRID
		var ox := gx * T
		var oy := gy * T
		atlas.blit_rect(src_img, Rect2i(0, 0, T, T), Vector2i(ox, oy))
		# 0.5px texel inset eliminates seam bleeding between adjacent atlas slots!
		_tile_uvs[key] = Rect2((float(ox) + 0.5) * inv, (float(oy) + 0.5) * inv, (TF - 1.0) * inv, (TF - 1.0) * inv)
	_atlas_tex = ImageTexture.create_from_image(atlas)


static func _fill_rect_safe(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var rx0 := clampi(x0, 0, T)
	var ry0 := clampi(y0, 0, T)
	var rx1 := clampi(x0 + w, 0, T)
	var ry1 := clampi(y0 + h, 0, T)
	for y in range(ry0, ry1):
		for x in range(rx0, rx1):
			img.set_pixel(x, y, col)


static func _draw_disc(img: Image, cx: int, cy: int, r: int, col: Color, alpha_blend: bool = false) -> void:
	var r2 := r * r
	for y in range(maxi(0, cy - r), mini(T, cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(T, cx + r + 1)):
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r2:
				if alpha_blend:
					img.set_pixel(x, y, img.get_pixel(x, y).blend(col))
				else:
					img.set_pixel(x, y, col)


static func _make_plaza_tile(c1: Color, c2: Color, line_c: Color, diamond: bool) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	var cell := 64
	for y in range(T):
		for x in range(T):
			var gx := x / cell
			var gy := y / cell
			var col := c1 if ((gx + gy) % 2 == 0) else c2
			if x % cell == 0 or y % cell == 0 or x % cell == 1 or y % cell == 1:
				col = line_c
			elif diamond and (absi((x % cell) - 32) + absi((y % cell) - 32) < 9):
				col = col.lightened(0.05)
			img.set_pixel(x, y, col)
	# Subtle warm dappled sunlight flecks
	_draw_disc(img, 54, 48, 22, Color(1.0, 0.99, 0.92, 0.16), true)
	_draw_disc(img, 196, 180, 26, Color(1.0, 0.99, 0.92, 0.14), true)
	return img


static func _make_garden_plaza_tile(base_c: Color, line_c: Color, bush_c: Color, flower_c: Color) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	for y in range(T):
		for x in range(T):
			var col := base_c
			if x % 64 < 2 or y % 64 < 2:
				col = line_c
			img.set_pixel(x, y, col)
	# Walkable cozy rounded flowerbed emblem in center!
	_draw_disc(img, 128, 128, 56, Color("#D8C3AA"))
	_draw_disc(img, 128, 128, 48, bush_c)
	_draw_disc(img, 128, 128, 36, bush_c.lightened(0.08))
	for pos in [Vector2i(104, 112), Vector2i(148, 114), Vector2i(126, 146), Vector2i(126, 102), Vector2i(144, 142)]:
		_draw_disc(img, pos.x, pos.y, 7, flower_c)
		_draw_disc(img, pos.x, pos.y, 3, Color("#FFF8EE"))
	return img


static func _make_road_tile(vertical: bool, asphalt: Color, sidewalk: Color, dash_c: Color, curb_c: Color) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(sidewalk)
	# Road spans middle 176px (from 40 to 216), leaving 40px seamless curb sidewalks on both edges!
	if vertical:
		_fill_rect_safe(img, 36, 0, 184, T, curb_c)
		_fill_rect_safe(img, 42, 0, 172, T, asphalt)
		# Soft butter-yellow dashed center line
		for seg in [16, 80, 144, 208]:
			_fill_rect_safe(img, 124, seg, 8, 36, dash_c)
	else:
		_fill_rect_safe(img, 0, 36, T, 184, curb_c)
		_fill_rect_safe(img, 0, 42, T, 172, asphalt)
		for seg in [16, 80, 144, 208]:
			_fill_rect_safe(img, seg, 124, 36, 8, dash_c)
	return img


static func _make_crosswalk_tile(asphalt: Color, sidewalk: Color, stripe_c: Color, center_c: Color) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(asphalt)
	# Rounded sidewalk corners (matching 40px sidewalk of roads seamlessly!)
	_fill_rect_safe(img, 0, 0, 42, 42, sidewalk)
	_fill_rect_safe(img, T - 42, 0, 42, 42, sidewalk)
	_fill_rect_safe(img, 0, T - 42, 42, 42, sidewalk)
	_fill_rect_safe(img, T - 42, T - 42, 42, 42, sidewalk)
	# Cute pastel zebra crosswalk stripes on all 4 road entries!
	for i in range(5):
		var s := 56 + i * 31
		_fill_rect_safe(img, s, 8, 18, 32, stripe_c)
		_fill_rect_safe(img, s, T - 40, 18, 32, stripe_c)
		_fill_rect_safe(img, 8, s, 32, 18, stripe_c)
		_fill_rect_safe(img, T - 40, s, 32, 18, stripe_c)
	# Center sunny circular intersection decal
	_draw_disc(img, 128, 128, 44, center_c.lerp(asphalt, 0.35))
	_draw_disc(img, 128, 128, 34, center_c)
	return img


static func _make_meadow_tile(g1: Color, g2: Color, with_daisies: bool) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(g1)
	# Soft painterly sunlit clover patches
	_draw_disc(img, 68, 72, 46, g2)
	_draw_disc(img, 192, 186, 52, g2)
	_draw_disc(img, 180, 66, 36, Color("#D2F3B9", 0.55), true)
	_draw_disc(img, 76, 196, 34, Color("#D2F3B9", 0.55), true)
	if with_daisies:
		var daisies := [
			[48, 52, Color("#FFFDF8")], [186, 62, Color("#FFD166")], [124, 132, Color("#FFFDF8")],
			[62, 194, Color("#FFB5C8")], [206, 182, Color("#FFFDF8")], [142, 212, Color("#FFD166")],
		]
		for d in daisies:
			_draw_disc(img, int(d[0]), int(d[1]), 7, d[2])
			_draw_disc(img, int(d[0]), int(d[1]), 3, Color("#FFB703"))
	return img


static func _make_park_path_tile(vertical: bool) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(Color("#BEE8A4"))
	var path_c := Color("#F5EBD6")
	var edge_c := Color("#DFD1B5")
	if vertical:
		_fill_rect_safe(img, 48, 0, 160, T, edge_c)
		_fill_rect_safe(img, 56, 0, 144, T, path_c)
	else:
		_fill_rect_safe(img, 0, 48, T, 160, edge_c)
		_fill_rect_safe(img, 0, 56, T, 144, path_c)
	# Scattered daisies & pink cherry petals along park edges!
	for p in [Vector2i(22, 64), Vector2i(232, 178), Vector2i(128, 128)]:
		_draw_disc(img, p.x, p.y, 6, Color("#FFB5C8"))
	return img


static func _make_park_cross_tile() -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(Color("#BEE8A4"))
	var path_c := Color("#F5EBD6")
	var edge_c := Color("#DFD1B5")
	_fill_rect_safe(img, 48, 0, 160, T, edge_c)
	_fill_rect_safe(img, 0, 48, T, 160, edge_c)
	_fill_rect_safe(img, 56, 0, 144, T, path_c)
	_fill_rect_safe(img, 0, 56, T, 144, path_c)
	_draw_disc(img, 128, 128, 72, edge_c)
	_draw_disc(img, 128, 128, 64, Color("#FFF6E6"))
	for p in [Vector2i(24, 24), Vector2i(230, 26), Vector2i(24, 230), Vector2i(230, 230)]:
		_draw_disc(img, p.x, p.y, 8, Color("#FFFDF8"))
		_draw_disc(img, p.x, p.y, 4, Color("#FFB703"))
	return img
