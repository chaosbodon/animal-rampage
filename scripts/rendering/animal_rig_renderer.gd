class_name AnimalRigRenderer
extends RefCounted

const OUTLINE := Color("#4A3528")
const GRID_N := 8 # 8x8 Live2D deformable mesh (9x9 vertices -> 128 smooth triangles, 1 GPU draw call!)

static var _cached_indices: PackedInt32Array = PackedInt32Array()
static var _cached_uvs: PackedVector2Array = PackedVector2Array()
static var _cached_pts: PackedVector2Array = PackedVector2Array()
static var _empty_bones: PackedInt32Array = PackedInt32Array()
static var _empty_weights: PackedFloat32Array = PackedFloat32Array()

static var _base_u: PackedFloat32Array = PackedFloat32Array()
static var _base_v: PackedFloat32Array = PackedFloat32Array()
static var _w_torso: PackedFloat32Array = PackedFloat32Array()
static var _w_head_row: PackedFloat32Array = PackedFloat32Array()
static var _w_ear_row: PackedFloat32Array = PackedFloat32Array()
static var _w_yuzu: PackedFloat32Array = PackedFloat32Array()
static var _w_tail_shiba: PackedFloat32Array = PackedFloat32Array()
static var _w_tail_cat: PackedFloat32Array = PackedFloat32Array()
static var _w_foot_row: PackedFloat32Array = PackedFloat32Array()
static var _w_paw: PackedFloat32Array = PackedFloat32Array()
static var _w_cheek: PackedFloat32Array = PackedFloat32Array()

static var _colors_white: PackedColorArray = PackedColorArray()
static var _colors_hurt: PackedColorArray = PackedColorArray()
static var _colors_flash: PackedColorArray = PackedColorArray()

static var _scratch_tri: PackedVector2Array = PackedVector2Array()
static var _scratch_quad: PackedVector2Array = PackedVector2Array()
static var _scratch_crown: PackedVector2Array = PackedVector2Array()

# Exact pixel-calibrated anchor points (normalized 0..1 on the 256x256 studio-illustrated PNGs!)
const ANCHORS := {
	"shiba": {
		"crown": Vector2(0.45, 0.14),
		"ear_acc": Vector2(0.64, 0.16),
		"eyes": Vector2(0.57, 0.39),
		"eye_span": 0.22,
		"neck": Vector2(0.52, 0.64),
		"head_center": Vector2(0.50, 0.36),
		"head_rx": 0.33,
	},
	"cat": {
		"crown": Vector2(0.58, 0.13),
		"ear_acc": Vector2(0.40, 0.16),
		"eyes": Vector2(0.64, 0.36),
		"eye_span": 0.22,
		"neck": Vector2(0.60, 0.58),
		"head_center": Vector2(0.60, 0.35),
		"head_rx": 0.31,
	},
	"hamster": {
		"crown": Vector2(0.55, 0.12),
		"ear_acc": Vector2(0.71, 0.14),
		"eyes": Vector2(0.65, 0.34),
		"eye_span": 0.20,
		"neck": Vector2(0.60, 0.62),
		"head_center": Vector2(0.56, 0.36),
		"head_rx": 0.33,
	},
	"capybara": {
		"crown": Vector2(0.48, 0.05), # Playfully perched right atop the Yuzu!
		"ear_acc": Vector2(0.32, 0.23),
		"eyes": Vector2(0.54, 0.39),
		"eye_span": 0.18,
		"neck": Vector2(0.50, 0.64),
		"head_center": Vector2(0.52, 0.45),
		"head_rx": 0.29,
	},
}


static func _ensure_mesh_topology() -> void:
	if _cached_indices.size() > 0:
		return
	var cols := GRID_N + 1
	var total := cols * cols
	_cached_uvs.resize(total)
	_cached_pts.resize(total)
	_base_u.resize(total)
	_base_v.resize(total)
	_w_torso.resize(total)
	_w_head_row.resize(cols)
	_w_ear_row.resize(cols)
	_w_yuzu.resize(total)
	_w_tail_shiba.resize(total)
	_w_tail_cat.resize(total)
	_w_foot_row.resize(cols)
	_w_paw.resize(total)
	_w_cheek.resize(total)
	_colors_white.resize(total)
	_colors_hurt.resize(total)
	_colors_flash.resize(total)
	_scratch_tri.resize(3)
	_scratch_quad.resize(4)
	_scratch_crown.resize(7)

	var hurt_col := Color(1.0, 0.88, 0.88, 1.0)
	var flash_col := Color(1.65, 1.38, 1.38, 1.0)

	for gy in range(cols):
		var v := float(gy) / float(GRID_N)
		var head_w := 1.0 - _smoothstep(0.48, 0.66, v)
		var ear_w := 1.0 - _smoothstep(0.06, 0.27, v)
		var foot_w := _smoothstep(0.76, 0.94, v)
		var torso_w := _smoothstep(0.42, 0.68, v) * (1.0 - _smoothstep(0.84, 1.0, v))
		var tail_s_v := _smoothstep(0.55, 0.74, v)
		var tail_c_v := _smoothstep(0.40, 0.62, v)
		var paw_v := _smoothstep(0.46, 0.60, v) * (1.0 - _smoothstep(0.74, 0.88, v))
		var chk_v := _smoothstep(0.30, 0.45, v) * (1.0 - _smoothstep(0.56, 0.72, v))
		_w_head_row[gy] = head_w
		_w_ear_row[gy] = ear_w
		_w_foot_row[gy] = foot_w
		for gx in range(cols):
			var u := float(gx) / float(GRID_N)
			var vi := gy * cols + gx
			_cached_uvs[vi] = Vector2(u, v)
			_base_u[vi] = u
			_base_v[vi] = v
			_w_torso[vi] = torso_w
			_w_yuzu[vi] = ear_w * (1.0 - _smoothstep(0.16, 0.34, absf(u - 0.49)))
			_w_tail_shiba[vi] = (1.0 - _smoothstep(0.08, 0.29, u)) * tail_s_v
			_w_tail_cat[vi] = (1.0 - _smoothstep(0.10, 0.36, u)) * tail_c_v
			_w_paw[vi] = _smoothstep(0.60, 0.80, u) * paw_v
			_w_cheek[vi] = chk_v * _smoothstep(0.28, 0.48, u)
			_colors_white[vi] = Color.WHITE
			_colors_hurt[vi] = hurt_col
			_colors_flash[vi] = flash_col

	var idx: Array[int] = []
	for gy in range(GRID_N):
		for gx in range(GRID_N):
			var i0 := gy * cols + gx
			var i1 := i0 + 1
			var i2 := i0 + cols
			var i3 := i2 + 1
			idx.append(i0); idx.append(i1); idx.append(i3)
			idx.append(i0); idx.append(i3); idx.append(i2)
	_cached_indices = PackedInt32Array(idx)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(edge1 - edge0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func draw_articulated_animal(canvas: CanvasItem, animal_id: String, params: Dictionary = {}) -> void:
	_ensure_mesh_topology()

	var origin: Vector2 = params.get("origin", Vector2.ZERO)
	var t: float = float(params.get("time", 0.0))
	var facing: float = float(params.get("facing", 1.0))
	var expr: String = String(params.get("expression", "normal"))
	var squash: Vector2 = params.get("squash", Vector2.ONE)
	var scale_mult: float = float(params.get("scale", 1.0))
	var hop_y: float = float(params.get("hop_y", 0.0))
	var flash: float = float(params.get("flash", 0.0))
	var anger_stacks: int = int(params.get("anger_stacks", 0))
	var cheek_puff: int = int(params.get("cheek_puff", 0))
	var in_box: bool = bool(params.get("in_box", false))
	var in_ball: bool = bool(params.get("in_ball", false))
	var yuzu_scale: float = float(params.get("yuzu_scale", 1.0))
	var is_raging: bool = bool(params.get("is_raging", false))
	var roll_angle: float = float(params.get("roll_angle", 0.0))
	var walk_tilt: float = float(params.get("walk_tilt", 0.0))
	var move_ratio: float = clampf(float(params.get("move_ratio", 0.0)), 0.0, 1.0)
	var walk_phase: float = float(params.get("walk_phase", t * 13.0))
	var look_vec: Vector2 = params.get("look_vec", Vector2(facing, 0.0))
	var attacking: bool = bool(params.get("attacking", false))
	var attack_prog: float = clampf(float(params.get("attack_prog", 0.0)), 0.0, 1.0)
	var accessory: String = String(params.get("accessory", SaveManager.equipped_accessory if SaveManager != null else "acc_bow"))

	# Soft grounded oval shadow — anchored strictly to true feet origin (0 allocations, 0 Earcut!)
	var shadow_origin: Vector2 = params.get("shadow_origin", origin)
	var shadow_scale := clampf(1.0 - absf(hop_y) * 0.007, 0.42, 1.0)
	canvas.draw_set_transform(shadow_origin + Vector2(0, 26.0 * scale_mult), 0.0, Vector2(24.0 * scale_mult * shadow_scale, 8.5 * scale_mult * shadow_scale))
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.24))

	var flip_x := 1.0 if facing >= 0.0 else -1.0
	var sx := squash.x * scale_mult * flip_x
	var sy := squash.y * scale_mult
	var run_lean := move_ratio * 0.09
	var atk_lean := sin(attack_prog * PI) * 0.14 if attacking else 0.0
	canvas.draw_set_transform(origin + Vector2(0, hop_y), roll_angle + walk_tilt + (run_lean + atk_lean) * flip_x, Vector2(sx, sy))

	# Radiant Rampage Ult aura behind hero
	if is_raging:
		var pulse := 1.0 + sin(t * 16.0) * 0.1
		canvas.draw_circle(Vector2(0, -6), 46.0 * pulse, Color("#FFD166", 0.24))
		canvas.draw_circle(Vector2(0, -6), 38.0 * pulse, Color("#FF7A6B", 0.26))
		for r_i in range(6):
			var ra := t * 4.5 + r_i * (TAU / 6.0)
			canvas.draw_line(Vector2(cos(ra), sin(ra)) * 28.0, Vector2(cos(ra), sin(ra)) * (48.0 * pulse), Color("#FFF8EE", 0.78), 3.0, true)

	# Cat hiding inside illustrated Cardboard Box!
	if animal_id == "cat" and in_box:
		var box_tex := ArtAssets.get_prop_tex("box")
		var peek := sin(t * 16.0) * 2.5
		_scratch_tri[0] = Vector2(-18, -16 + peek)
		_scratch_tri[1] = Vector2(-22, -35 + peek)
		_scratch_tri[2] = Vector2(-4, -21 + peek)
		CartoonRenderer.draw_outlined_poly(canvas, _scratch_tri, Color("#FFAB66"), 3.0)
		_scratch_tri[0] = Vector2(18, -16 + peek)
		_scratch_tri[1] = Vector2(22, -35 + peek)
		_scratch_tri[2] = Vector2(4, -21 + peek)
		CartoonRenderer.draw_outlined_poly(canvas, _scratch_tri, Color("#FFAB66"), 3.0)
		if box_tex != null:
			canvas.draw_texture_rect(box_tex, Rect2(-32, -28, 64, 64), false)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	# Pick the EXACT matching studio-illustrated expression texture (with natural automatic blinking!)
	var expr_key := "idle"
	if expr == "hurt":
		expr_key = "hurt"
	elif expr == "happy":
		expr_key = "happy"
	elif expr == "angry" or is_raging or attacking or anger_stacks >= 2:
		expr_key = "angry"
	elif fmod(t, 3.6) > 3.45:
		expr_key = "blink"

	var tex := ArtAssets.get_hero_expr_tex(animal_id, expr_key)
	var colors := _colors_white
	if flash > 0.05:
		colors = _colors_flash
	elif expr == "hurt":
		colors = _colors_hurt

	# --- LIVE2D CONTINUOUS MESH DEFORMATION ON THE REAL 256x256 STUDIO ILLUSTRATION! ---
	var draw_size := 78.0
	var local_look := Vector2(look_vec.x * flip_x, look_vec.y)
	if local_look.length() > 1.0:
		local_look = local_look.normalized()

	var breathe := sin(t * 4.6)
	var stride := sin(walk_phase) * move_ratio
	var wag_freq := 16.0 if (expr == "happy" or move_ratio > 0.2 or is_raging) else 6.8
	var wag := sin(t * wag_freq) * (1.0 if (expr == "happy" or move_ratio > 0.2) else 0.55)
	var atk_wave := sin(attack_prog * PI) if attacking else 0.0
	var ear_twitch := sin(t * 22.0) * 1.8 if (fmod(t, 4.3) > 4.02 or expr == "happy") else 0.0
	var head_offset := Vector2(
		local_look.x * 2.4 + atk_wave * 3.8 + stride * 1.4,
		local_look.y * 1.6 - absf(stride) * 2.0 + breathe * 0.9 - (2.2 if expr == "happy" else 0.0)
	)
	var head_nod_rot := sin(t * 3.2) * 0.032 + (sin(t * 14.0) * 0.06 if expr == "happy" else 0.0) + atk_wave * 0.08

	var rect_origin := Vector2(-draw_size * 0.5, -draw_size * 0.5 - 6.0)
	var pivot := rect_origin + Vector2(0.52 * draw_size, 0.56 * draw_size)
	var cols := GRID_N + 1
	var pts := _cached_pts
	var is_shiba := (animal_id == "shiba")
	var is_cat := (animal_id == "cat")
	var is_capy := (animal_id == "capybara")
	var do_hamster_cheek := (animal_id == "hamster" and (cheek_puff > 0 or attacking))
	var puff_amt := (float(cheek_puff) * 1.3 + (3.2 * atk_wave if attacking else 0.0)) if do_hamster_cheek else 0.0
	var do_foot := (move_ratio > 0.03)
	var do_paw := (attacking or expr == "happy")
	var happy_wave := (3.5 + sin(t * 16.0) * 3.5) if (expr == "happy" and not attacking) else 0.0
	var y_jiggle := (-absf(stride) * 4.2 + clampf(-hop_y * 0.08, -3.0, 6.0) + sin(t * 7.5) * 1.2) if is_capy else 0.0
	var y_sin := (sin(t * 5.0) * 1.4) if is_capy else 0.0
	var ear_y_off := clampf(-hop_y * 0.05, -2.5, 4.0) + absf(stride) * 1.6
	var ear_x_base := -move_ratio * 3.8

	for gy in range(cols):
		var head_w := _w_head_row[gy]
		var ear_w := _w_ear_row[gy]
		var foot_w := _w_foot_row[gy]
		var use_head := (head_w > 0.001)
		var ca := 1.0
		var sa := 0.0
		if use_head:
			var ang := head_nod_rot * head_w
			ca = cos(ang)
			sa = sin(ang)
		var row_base := gy * cols
		for gx in range(cols):
			var vi := row_base + gx
			var u := _base_u[vi]
			var v := _base_v[vi]
			var px := rect_origin.x + u * draw_size
			var py := rect_origin.y + v * draw_size

			# 1. Organic chest breathing
			var torso_w := _w_torso[vi]
			if torso_w > 0.001:
				px += (u - 0.5) * breathe * 2.8 * torso_w
				py -= breathe * 1.2 * torso_w

			# 2. Big-head independent bob, cursor parallax & subtle nod rotation!
			if use_head:
				var rx := px - pivot.x
				var ry := py - pivot.y
				var rot_x := pivot.x + (rx * ca - ry * sa)
				var rot_y := pivot.y + (rx * sa + ry * ca)
				px = px + (rot_x - px) * head_w + head_offset.x * head_w
				py = py + (rot_y - py) * head_w + head_offset.y * head_w

			# 3. Spring-delayed ears (or Capybara bouncing glossy Yuzu!)
			if ear_w > 0.001:
				if is_capy:
					var yuzu_w := _w_yuzu[vi]
					py += y_jiggle * yuzu_w
					px += y_sin * yuzu_w
				else:
					px += (ear_x_base + ear_twitch * (1.0 if u > 0.5 else -1.0)) * ear_w
					py += ear_y_off * ear_w

			# 4. Real illustrated tail wagging (Shiba curled tail & Cat striped S-tail!)
			if is_shiba:
				var tail_w := _w_tail_shiba[vi]
				py += wag * 4.6 * tail_w
				px -= absf(wag) * 2.0 * tail_w
			elif is_cat:
				var tail_w := _w_tail_cat[vi]
				px += wag * 4.8 * tail_w
				py -= wag * 3.8 * tail_w

			# 5. Real illustrated scurrying little feet alternating left & right!
			if do_foot and foot_w > 0.001:
				var ph := stride if (u >= 0.50) else -stride
				px += ph * 5.8 * foot_w
				py -= maxf(0.0, ph) * 4.8 * foot_w

			# 6. Front action paw thrust on attack & cheerful wave on happy!
			if do_paw:
				var paw_w := _w_paw[vi]
				if paw_w > 0.001:
					if attacking:
						px += atk_wave * 6.5 * paw_w
						py -= atk_wave * 3.2 * paw_w
					else:
						py -= happy_wave * paw_w

			# 7. Hamster chubby cheek-puff inflation!
			if do_hamster_cheek:
				var chk_w := _w_cheek[vi]
				if chk_w > 0.001:
					px += (u - 0.55) * puff_amt * 2.2 * chk_w
					py += (v - 0.48) * puff_amt * 1.4 * chk_w

			pts[vi] = Vector2(px, py)

	if tex != null:
		RenderingServer.canvas_item_add_triangle_array(
			canvas.get_canvas_item(),
			_cached_indices,
			pts,
			colors,
			_cached_uvs,
			_empty_bones,
			_empty_weights,
			tex.get_rid()
		)

	# --- PIXEL-CALIBRATED WEARABLE ACCESSORY (attached to the exact Live2D head/neck!) ---
	_draw_calibrated_accessory(canvas, accessory, animal_id, rect_origin, draw_size, head_offset, head_nod_rot, t, move_ratio)

	# --- DYNAMIC MOOD & HERO OVERLAYS ---
	if expr == "happy":
		for i in range(3):
			var sa := t * 4.5 + i * 2.1
			var sp := Vector2(cos(sa) * 34.0, -24.0 + sin(sa * 1.5) * 10.0)
			canvas.draw_circle(sp, 3.0, Color("#FFD166"))
			canvas.draw_line(sp + Vector2(-5.5, 0), sp + Vector2(5.5, 0), Color("#FFFDF8"), 2.0, true)
			canvas.draw_line(sp + Vector2(0, -5.5), sp + Vector2(0, 5.5), Color("#FFFDF8"), 2.0, true)
	elif expr == "hurt":
		var drop_y := fmod(t * 28.0, 11.0)
		CartoonRenderer.draw_outlined_circle(canvas, Vector2(-24.0, -24.0 + drop_y), 4.6, Color("#7CC6FE"), 2.0)

	# Shiba fiery "气鼓鼓" stacks orbiting overhead
	if animal_id == "shiba" and anger_stacks > 0:
		for i in range(mini(anger_stacks, 5)):
			var fa := t * 5.0 + float(i) * (TAU / float(maxi(anger_stacks, 1)))
			var fp := Vector2(cos(fa) * 28.0, -40.0 + sin(fa) * 6.0)
			CartoonRenderer.draw_outlined_circle(canvas, fp, 4.5, Color("#FF7A6B"), 1.6)
			canvas.draw_circle(fp, 2.2, Color("#FFD166"))

	# Hamster cheek-puff sparkle halo (Lv.1..4)
	if animal_id == "hamster" and cheek_puff > 0:
		for i in range(cheek_puff):
			var ha := t * 4.2 + float(i) * (TAU / float(cheek_puff))
			var hp := Vector2(cos(ha) * 32.0, -4.0 + sin(ha) * 14.0)
			CartoonRenderer.draw_outlined_circle(canvas, hp, 4.0, Color("#FFE082"), 1.5)

	# Capybara inflating Giant Golden Yuzu Tangerine during E Ult!
	if animal_id == "capybara" and yuzu_scale > 1.05:
		var yr := 11.5 * yuzu_scale
		var yp := Vector2(0, -34.0 - yr * 0.72) + head_offset
		for r_i in range(8):
			var ra := t * 3.5 + r_i * (TAU / 8.0)
			canvas.draw_line(yp, yp + Vector2(cos(ra), sin(ra)) * (yr * 1.65), Color("#FFD166", 0.55), 4.0, true)
		CartoonRenderer.draw_outlined_circle(canvas, yp, yr, Color("#FFA822"), 3.2)
		canvas.draw_circle(yp + Vector2(-yr * 0.28, -yr * 0.28), yr * 0.28, Color("#FFE299", 0.9))
		_scratch_tri[0] = yp + Vector2(0, -yr)
		_scratch_tri[1] = yp + Vector2(10 * yuzu_scale * 0.6, -yr - 7 * yuzu_scale * 0.6)
		_scratch_tri[2] = yp + Vector2(13 * yuzu_scale * 0.6, -yr + 2)
		CartoonRenderer.draw_outlined_poly(canvas, _scratch_tri, Color("#64C987"), 2.4)

	# Translucent iridescent Rainbow Hamster Ball overlay
	if in_ball:
		canvas.draw_circle(Vector2(0, -4), 40.0, Color("#A8E6FF", 0.28))
		canvas.draw_arc(Vector2(0, -4), 40.0, 0.0, TAU, 36, Color("#FF8FAB", 0.95), 4.0, true)
		canvas.draw_arc(Vector2(0, -4), 35.0, t * 8.0, t * 8.0 + PI, 20, Color("#FFD166", 0.8), 3.0, true)
		canvas.draw_arc(Vector2(0, -4), 35.0, t * 8.0 + PI, t * 8.0 + TAU, 20, Color("#7ED9B8", 0.8), 3.0, true)
		canvas.draw_arc(Vector2(-12, -18), 11.0, PI * 1.05, PI * 1.55, 10, Color.WHITE, 4.0, true)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _anchor_to_local(rect_origin: Vector2, draw_size: float, uv: Vector2, head_offset: Vector2, head_nod_rot: float, is_head: bool) -> Vector2:
	var p := rect_origin + uv * draw_size
	if is_head:
		var pivot := rect_origin + Vector2(0.52 * draw_size, 0.56 * draw_size)
		p = pivot + (p - pivot).rotated(head_nod_rot) + head_offset
	return p


static func _draw_calibrated_accessory(canvas: CanvasItem, accessory: String, aid: String, rect_origin: Vector2, draw_size: float, head_offset: Vector2, head_nod_rot: float, t: float, move_ratio: float) -> void:
	if accessory == "none" or accessory == "":
		return
	var anc: Dictionary = ANCHORS.get(aid, ANCHORS["shiba"])
	match accessory:
		"acc_bow":
			var bp := _anchor_to_local(rect_origin, draw_size, anc["ear_acc"], head_offset, head_nod_rot, true)
			var sway := sin(t * 7.5) * 1.4
			_scratch_tri[0] = bp
			_scratch_tri[1] = bp + Vector2(-9.5, -5.5 + sway)
			_scratch_tri[2] = bp + Vector2(-8.5, 4.5 + sway)
			CartoonRenderer.draw_outlined_poly(canvas, _scratch_tri, Color("#FF8FAB"), 2.0)
			_scratch_tri[1] = bp + Vector2(9.5, -5.5 - sway)
			_scratch_tri[2] = bp + Vector2(8.5, 4.5 - sway)
			CartoonRenderer.draw_outlined_poly(canvas, _scratch_tri, Color("#FF8FAB"), 2.0)
			CartoonRenderer.draw_outlined_circle(canvas, bp, 3.6, Color("#FFD166"), 1.8)
		"acc_crown":
			var cp := _anchor_to_local(rect_origin, draw_size, anc["crown"], head_offset, head_nod_rot, true)
			_scratch_crown[0] = cp + Vector2(-9, 3)
			_scratch_crown[1] = cp + Vector2(-11, -7)
			_scratch_crown[2] = cp + Vector2(-3.5, -2)
			_scratch_crown[3] = cp + Vector2(0, -10)
			_scratch_crown[4] = cp + Vector2(3.5, -2)
			_scratch_crown[5] = cp + Vector2(11, -7)
			_scratch_crown[6] = cp + Vector2(9, 3)
			CartoonRenderer.draw_outlined_poly(canvas, _scratch_crown, Color("#FFD166"), 2.2)
			canvas.draw_circle(cp + Vector2(0, -1), 2.1, Color("#FF5964"))
		"acc_shades":
			var ep := _anchor_to_local(rect_origin, draw_size, anc["eyes"], head_offset, head_nod_rot, true)
			var span: float = float(anc["eye_span"]) * draw_size
			var half_w := span * 0.56
			CartoonRenderer.draw_outlined_rounded_rect(canvas, Rect2(ep.x - span * 0.5 - half_w * 0.5, ep.y - 4.8, half_w, 9.2), Color("#3B2B23"), 3.5, 2.0)
			CartoonRenderer.draw_outlined_rounded_rect(canvas, Rect2(ep.x + span * 0.5 - half_w * 0.5, ep.y - 4.8, half_w, 9.2), Color("#3B2B23"), 3.5, 2.0)
			canvas.draw_line(Vector2(ep.x - span * 0.16, ep.y - 0.8), Vector2(ep.x + span * 0.16, ep.y - 0.8), OUTLINE, 2.4, true)
			canvas.draw_line(Vector2(ep.x - span * 0.6, ep.y - 2.4), Vector2(ep.x - span * 0.35, ep.y + 1.8), Color(1, 1, 1, 0.72), 1.8, true)
			canvas.draw_line(Vector2(ep.x + span * 0.35, ep.y - 2.4), Vector2(ep.x + span * 0.6, ep.y + 1.8), Color(1, 1, 1, 0.72), 1.8, true)
		"acc_headphones":
			var hc := _anchor_to_local(rect_origin, draw_size, anc["head_center"], head_offset, head_nod_rot, true)
			var rx: float = float(anc["head_rx"]) * draw_size
			canvas.draw_arc(hc + Vector2(0, -1.0), rx, PI * 1.08, PI * 1.92, 20, OUTLINE, 6.8, true)
			canvas.draw_arc(hc + Vector2(0, -1.0), rx, PI * 1.08, PI * 1.92, 20, Color("#7ED9B8"), 3.6, true)
			CartoonRenderer.draw_outlined_ellipse(canvas, hc + Vector2(-rx, 1.5), 4.8, 8.5, Color("#FF8FAB"), 2.2)
			CartoonRenderer.draw_outlined_ellipse(canvas, hc + Vector2(rx, 1.5), 4.8, 8.5, Color("#FF8FAB"), 2.2)
		"acc_sakura":
			var sp := _anchor_to_local(rect_origin, draw_size, anc["ear_acc"], head_offset, head_nod_rot, true)
			for i in range(5):
				var a := t * 0.7 + float(i) * (TAU / 5.0)
				CartoonRenderer.draw_outlined_circle(canvas, sp + Vector2(cos(a), sin(a)) * 5.2, 3.8, Color("#FFB5C8"), 1.5)
			canvas.draw_circle(sp, 2.8, Color("#FFD166"))
		"acc_scarf":
			var np := _anchor_to_local(rect_origin, draw_size, anc["neck"], head_offset * 0.3, 0.0, false)
			var flutter := sin(t * (14.0 if move_ratio > 0.1 else 5.0)) * (4.2 if move_ratio > 0.1 else 1.5)
			CartoonRenderer.draw_outlined_rounded_rect(canvas, Rect2(np.x - 15.0, np.y - 3.5, 30.0, 7.5), Color("#FF5964"), 3.8, 2.2)
			_scratch_quad[0] = np + Vector2(-11.0, 0.0)
			_scratch_quad[1] = np + Vector2(-22.0, 5.0 + flutter)
			_scratch_quad[2] = np + Vector2(-19.0, 12.0 + flutter)
			_scratch_quad[3] = np + Vector2(-7.0, 3.0)
			CartoonRenderer.draw_outlined_poly(canvas, _scratch_quad, Color("#FF5964"), 2.0)
			canvas.draw_line(np + Vector2(-12, 0), np + Vector2(12, 0), Color("#FFD166"), 1.6, true)
