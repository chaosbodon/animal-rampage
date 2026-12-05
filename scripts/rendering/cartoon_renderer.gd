class_name CartoonRenderer
extends RefCounted

const OUTLINE := Color("#4A3528")
const BLUSH := Color("#FF8FAB", 0.65)

static var _scratch_ellipse_pts: PackedVector2Array = PackedVector2Array()
static var _scratch_ellipse_closed: PackedVector2Array = PackedVector2Array()
static var _scratch_rrect_pts: PackedVector2Array = PackedVector2Array()
static var _scratch_rrect_closed: PackedVector2Array = PackedVector2Array()
static var _scratch_poly_closed: PackedVector2Array = PackedVector2Array()
static var _scratch_boomerang_pts: PackedVector2Array = PackedVector2Array()


static func draw_outlined_circle(canvas: CanvasItem, pos: Vector2, radius: float, fill: Color, outline_w: float = 3.0, outline_col: Color = OUTLINE) -> void:
	canvas.draw_circle(pos, radius, fill)
	if outline_w > 0.0:
		canvas.draw_arc(pos, radius, 0.0, TAU, 18, outline_col, outline_w, false)


static func draw_outlined_ellipse(canvas: CanvasItem, pos: Vector2, rx: float, ry: float, fill: Color, outline_w: float = 3.0, outline_col: Color = OUTLINE, segments: int = 16) -> void:
	if rx < 1.2 or ry < 1.2 or not is_finite(pos.x) or not is_finite(pos.y) or segments <= 0:
		return
	if _scratch_ellipse_pts.size() != segments:
		_scratch_ellipse_pts.resize(segments)
	for i in range(segments):
		var a := float(i) / float(segments) * TAU
		var pt := Vector2(pos.x + cos(a) * rx, pos.y + sin(a) * ry)
		_scratch_ellipse_pts[i] = pt
	canvas.draw_colored_polygon(_scratch_ellipse_pts, fill)
	if outline_w > 0.0:
		if _scratch_ellipse_closed.size() != segments + 1:
			_scratch_ellipse_closed.resize(segments + 1)
		for i in range(segments):
			_scratch_ellipse_closed[i] = _scratch_ellipse_pts[i]
		_scratch_ellipse_closed[segments] = _scratch_ellipse_pts[0]
		canvas.draw_polyline(_scratch_ellipse_closed, outline_col, outline_w, false)


static func draw_outlined_rounded_rect(canvas: CanvasItem, rect: Rect2, fill: Color, radius: float = 10.0, outline_w: float = 3.0, outline_col: Color = OUTLINE) -> void:
	if not is_finite(rect.position.x) or not is_finite(rect.position.y) or not is_finite(rect.size.x) or not is_finite(rect.size.y) or not is_finite(radius):
		return
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var r := maxf(0.0, minf(radius, minf(rect.size.x, rect.size.y) * 0.5))
	if _scratch_rrect_pts.size() != 20:
		_scratch_rrect_pts.resize(20)
		_scratch_rrect_closed.resize(21)
	var x0 := rect.position.x + r
	var x1 := rect.position.x + rect.size.x - r
	var y0 := rect.position.y + r
	var y1 := rect.position.y + rect.size.y - r
	var idx := 0
	for c_idx in range(4):
		var cx := x1 if (c_idx == 0 or c_idx == 1) else x0
		var cy := y0 if (c_idx == 0 or c_idx == 3) else y1
		var sa := -PI * 0.5 + float(c_idx) * (PI * 0.5)
		for s in range(5):
			var a := sa + (PI * 0.5) * (float(s) / 4.0)
			var pt := Vector2(cx + cos(a) * r, cy + sin(a) * r)
			_scratch_rrect_pts[idx] = pt
			_scratch_rrect_closed[idx] = pt
			idx += 1
	canvas.draw_colored_polygon(_scratch_rrect_pts, fill)
	if outline_w > 0.0:
		_scratch_rrect_closed[20] = _scratch_rrect_pts[0]
		canvas.draw_polyline(_scratch_rrect_closed, outline_col, outline_w, true)


static func draw_outlined_poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color, outline_w: float = 3.0, outline_col: Color = OUTLINE) -> void:
	canvas.draw_colored_polygon(pts, fill)
	if outline_w > 0.0 and pts.size() > 0:
		var n := pts.size()
		if _scratch_poly_closed.size() != n + 1:
			_scratch_poly_closed.resize(n + 1)
		for i in range(n):
			_scratch_poly_closed[i] = pts[i]
		_scratch_poly_closed[n] = pts[0]
		canvas.draw_polyline(_scratch_poly_closed, outline_col, outline_w, true)


static func draw_animal(canvas: CanvasItem, animal_id: String, params: Dictionary = {}) -> void:
	AnimalRigRenderer.draw_articulated_animal(canvas, animal_id, params)


static func draw_weapon(canvas: CanvasItem, weapon_id: String, tier: int, pos: Vector2, angle: float, recoil: float = 0.0, scale_m: float = 1.0) -> void:
	var tier_col: Color = UITheme.TIER_COLORS.get(tier, Color.WHITE)
	canvas.draw_set_transform(pos, angle, Vector2(scale_m, scale_m))
	var ox := -recoil * 8.0

	# Tier halo glow for upgraded weapons
	if tier >= 2:
		canvas.draw_circle(Vector2(ox + 6, 0), 14.0 + tier * 1.4, Color(tier_col.r, tier_col.g, tier_col.b, 0.22 + tier * 0.05))

	match weapon_id:
		"bone_club":
			draw_outlined_rounded_rect(canvas, Rect2(ox - 6, -4.5, 25, 9), Color("#FFF6E8"), 4.5, 2.6)
			draw_outlined_circle(canvas, Vector2(ox + 19, -5.5), 5.6, Color("#FFF6E8"), 2.5)
			draw_outlined_circle(canvas, Vector2(ox + 19, 5.5), 5.6, Color("#FFF6E8"), 2.5)
		"cat_paw":
			draw_outlined_rounded_rect(canvas, Rect2(ox - 8, -3.5, 19, 7), Color("#FFAB66"), 3.5, 2.4)
			draw_outlined_circle(canvas, Vector2(ox + 14, 0), 10.0, Color("#FFF6E8"), 2.6)
			canvas.draw_circle(Vector2(ox + 14, 0), 4.4, Color("#FF8FAB"))
			canvas.draw_circle(Vector2(ox + 19, -5.0), 2.3, Color("#FF8FAB"))
			canvas.draw_circle(Vector2(ox + 21, 0), 2.3, Color("#FF8FAB"))
			canvas.draw_circle(Vector2(ox + 19, 5.0), 2.3, Color("#FF8FAB"))
		"feather_pillow":
			draw_outlined_rounded_rect(canvas, Rect2(ox - 4, -13, 28, 26), Color("#E6F5FF"), 9.0, 2.6)
			canvas.draw_line(Vector2(ox + 2, -6), Vector2(ox + 18, 6), Color("#7CC6FE"), 2.5, true)
			canvas.draw_line(Vector2(ox + 18, -6), Vector2(ox + 2, 6), Color("#7CC6FE"), 2.5, true)
		"seed_blaster":
			draw_outlined_rounded_rect(canvas, Rect2(ox - 6, -6.5, 23, 13), Color("#FFD166"), 5.5, 2.6)
			draw_outlined_rounded_rect(canvas, Rect2(ox + 15, -4.5, 7, 9), Color("#FF8FAB"), 3.0, 2.3)
		"boba_cannon":
			draw_outlined_rounded_rect(canvas, Rect2(ox - 8, -7.5, 26, 15), Color("#E6B89C"), 6.5, 2.6)
			canvas.draw_circle(Vector2(ox + 2, 0), 3.2, OUTLINE)
			canvas.draw_circle(Vector2(ox + 10, -2), 3.2, OUTLINE)
		"carrot_boomerang":
			if _scratch_boomerang_pts.size() != 4:
				_scratch_boomerang_pts.resize(4)
			_scratch_boomerang_pts[0] = Vector2(ox - 6, -13)
			_scratch_boomerang_pts[1] = Vector2(ox + 18, 0)
			_scratch_boomerang_pts[2] = Vector2(ox - 6, 13)
			_scratch_boomerang_pts[3] = Vector2(ox + 3, 0)
			draw_outlined_poly(canvas, _scratch_boomerang_pts, Color("#FF8C42"), 2.6)
			canvas.draw_circle(Vector2(ox - 6, -13), 4.0, Color("#64C987"))
		"headphone_pulse":
			canvas.draw_arc(Vector2(ox + 4, 0), 12.0, -PI * 0.75, PI * 0.75, 14, OUTLINE, 5.5, true)
			canvas.draw_arc(Vector2(ox + 4, 0), 12.0, -PI * 0.75, PI * 0.75, 14, Color("#7ED9B8"), 3.0, true)
			draw_outlined_circle(canvas, Vector2(ox - 3, -10), 5.5, Color("#FF8FAB"), 2.4)
			draw_outlined_circle(canvas, Vector2(ox - 3, 10), 5.5, Color("#FF8FAB"), 2.4)
		"zen_woodfish":
			draw_outlined_ellipse(canvas, Vector2(ox + 6, 0), 13.0, 10.5, Color("#D8A47F"), 2.6)
			canvas.draw_line(Vector2(ox + 6, 0), Vector2(ox + 17, 0), OUTLINE, 3.0, true)
			canvas.draw_circle(Vector2(ox + 4, -2), 2.4, OUTLINE)
		"flying_slipper":
			draw_outlined_ellipse(canvas, Vector2(ox + 6, 0), 14.5, 7.8, Color("#FF7A90"), 2.6)
			draw_outlined_rounded_rect(canvas, Rect2(ox + 1, -6.5, 9, 13), Color("#FFFDF8"), 3.5, 2.2)
		"rainbow_squirt":
			draw_outlined_rounded_rect(canvas, Rect2(ox - 6, -6.5, 21, 12), Color("#7CC6FE"), 4.5, 2.5)
			draw_outlined_circle(canvas, Vector2(ox + 2, -10), 5.5, Color("#FFD166"), 2.3)
			draw_outlined_rounded_rect(canvas, Rect2(ox + 14, -3.5, 7, 7), Color("#FF8FAB"), 2.2, 2.1)
		_:
			draw_outlined_circle(canvas, Vector2(ox + 6, 0), 8.5, tier_col, 2.5)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_prop(canvas: CanvasItem, prop_type: String, t: float, hp_ratio: float = 1.0, moving_angle: float = 0.0) -> void:
	if prop_type == "onsen":
		# Lush multi-layered Capybara Steaming Yuzu Hot Spring!
		var pulse := 1.0 + sin(t * 4.2) * 0.025
		var r := 108.0 * pulse
		# Warm wooden stone rim
		canvas.draw_circle(Vector2.ZERO, r + 10.0, Color("#D7BC9A", 0.85))
		canvas.draw_arc(Vector2.ZERO, r + 10.0, 0.0, TAU, 40, OUTLINE, 3.5, true)
		# Shimmering turquoise thermal water
		canvas.draw_circle(Vector2.ZERO, r, Color("#8CE4F7", 0.65))
		canvas.draw_circle(Vector2.ZERO, r * 0.78, Color("#B6F0FC", 0.45))
		# Concentric ripples
		var rip := fmod(t * 0.6, 1.0)
		canvas.draw_arc(Vector2.ZERO, r * (0.3 + rip * 0.65), 0.0, TAU, 32, Color(1, 1, 1, (1.0 - rip) * 0.75), 2.5, true)
		# Floating yuzu tangerines
		for i in range(5):
			var a := t * 0.75 + i * (TAU / 5.0)
			var yp := Vector2(cos(a) * r * 0.56, sin(a) * r * 0.48)
			draw_outlined_circle(canvas, yp, 8.0, Color("#FFA822"), 2.2)
			canvas.draw_circle(yp + Vector2(-2.5, -2.5), 2.2, Color("#FFE299"))
			canvas.draw_circle(yp + Vector2(2, -8), 3.0, Color("#64C987"))
		# Rising soft steam puffs
		for s in range(6):
			var st := fmod(t * 0.85 + s * 0.29, 1.0)
			var sp := Vector2(sin(s * 2.1 + t * 1.4) * 52.0, -st * 58.0 + 18.0)
			canvas.draw_circle(sp, 7.0 + st * 9.0, Color(1.0, 1.0, 1.0, (1.0 - st) * 0.5))
		return

	# Ground shadow for props
	draw_outlined_ellipse(canvas, Vector2(0, 20), 21, 8, Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.18), 0.0, Color.TRANSPARENT)

	var bob := sin(t * 5.0) * 3.0 if prop_type == "boba" else 0.0
	var shake := Vector2(sin(t * 44.0) * 2.5, 0) if (prop_type in ["box", "hydrant"] and hp_ratio < 0.99) else Vector2.ZERO
	canvas.draw_set_transform(Vector2(shake.x, bob), moving_angle, Vector2.ONE)

	var tex := ArtAssets.get_prop_tex(prop_type)
	var sz := 62.0 if prop_type == "bike" else 56.0
	if tex != null:
		canvas.draw_texture_rect(tex, Rect2(-sz * 0.5, -sz * 0.5 - 4.0, sz, sz), false)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
