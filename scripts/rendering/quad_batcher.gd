class_name QuadBatcher
extends RefCounted

const INITIAL_QUADS := 2048
const HARD_MAX_QUADS := 16384

static var _empty_bones: PackedInt32Array = PackedInt32Array()
static var _empty_weights: PackedFloat32Array = PackedFloat32Array()

var _capacity: int = INITIAL_QUADS
var _indices: PackedInt32Array = PackedInt32Array()
var _verts: PackedVector2Array = PackedVector2Array()
var _uvs: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _count: int = 0


func _init(initial_quads: int = INITIAL_QUADS) -> void:
	_capacity = clampi(initial_quads, 16, HARD_MAX_QUADS)
	_ensure_indices(_capacity)
	_verts.resize(_capacity * 4)
	_uvs.resize(_capacity * 4)
	_colors.resize(_capacity * 4)


func _ensure_indices(target_quads: int) -> void:
	var cur_quads := _indices.size() / 6
	if cur_quads >= target_quads:
		return
	_indices.resize(target_quads * 6)
	for i in range(cur_quads, target_quads):
		var v := i * 4
		var idx := i * 6
		_indices[idx] = v
		_indices[idx + 1] = v + 1
		_indices[idx + 2] = v + 2
		_indices[idx + 3] = v
		_indices[idx + 4] = v + 2
		_indices[idx + 5] = v + 3


func _ensure_capacity(needed: int) -> bool:
	if needed <= _capacity:
		return true
	if needed > HARD_MAX_QUADS:
		return false
	var next_cap := _capacity
	while next_cap < needed and next_cap < HARD_MAX_QUADS:
		next_cap = mini(HARD_MAX_QUADS, next_cap * 2)
	_capacity = next_cap
	_ensure_indices(_capacity)
	_verts.resize(_capacity * 4)
	_uvs.resize(_capacity * 4)
	_colors.resize(_capacity * 4)
	return true


func begin() -> void:
	_count = 0


func get_quad_count() -> int:
	return _count


func get_capacity() -> int:
	return _capacity


func add_rect(rect: Rect2, uv: Rect2, color: Color = Color.WHITE) -> void:
	if not _ensure_capacity(_count + 1):
		return
	var vi := _count * 4
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := x0 + rect.size.x
	var y1 := y0 + rect.size.y

	_verts[vi] = Vector2(x0, y0)
	_verts[vi + 1] = Vector2(x1, y0)
	_verts[vi + 2] = Vector2(x1, y1)
	_verts[vi + 3] = Vector2(x0, y1)

	var u0 := uv.position.x
	var v0 := uv.position.y
	var u1 := u0 + uv.size.x
	var v1 := v0 + uv.size.y
	_uvs[vi] = Vector2(u0, v0)
	_uvs[vi + 1] = Vector2(u1, v0)
	_uvs[vi + 2] = Vector2(u1, v1)
	_uvs[vi + 3] = Vector2(u0, v1)

	_colors[vi] = color
	_colors[vi + 1] = color
	_colors[vi + 2] = color
	_colors[vi + 3] = color
	_count += 1


func add_quad(pos: Vector2, size: Vector2, uv: Rect2, color: Color = Color.WHITE, rot: float = 0.0, pivot: Vector2 = Vector2(0.5, 0.5)) -> void:
	if not _ensure_capacity(_count + 1):
		return
	var vi := _count * 4
	var lx0 := -size.x * pivot.x
	var ly0 := -size.y * pivot.y
	var lx1 := lx0 + size.x
	var ly1 := ly0 + size.y

	if absf(rot) < 0.0005:
		_verts[vi] = Vector2(pos.x + lx0, pos.y + ly0)
		_verts[vi + 1] = Vector2(pos.x + lx1, pos.y + ly0)
		_verts[vi + 2] = Vector2(pos.x + lx1, pos.y + ly1)
		_verts[vi + 3] = Vector2(pos.x + lx0, pos.y + ly1)
	else:
		var c := cos(rot)
		var s := sin(rot)
		_verts[vi] = Vector2(pos.x + lx0 * c - ly0 * s, pos.y + lx0 * s + ly0 * c)
		_verts[vi + 1] = Vector2(pos.x + lx1 * c - ly0 * s, pos.y + lx1 * s + ly0 * c)
		_verts[vi + 2] = Vector2(pos.x + lx1 * c - ly1 * s, pos.y + lx1 * s + ly1 * c)
		_verts[vi + 3] = Vector2(pos.x + lx0 * c - ly1 * s, pos.y + lx0 * s + ly1 * c)

	var u0 := uv.position.x
	var v0 := uv.position.y
	var u1 := u0 + uv.size.x
	var v1 := v0 + uv.size.y
	_uvs[vi] = Vector2(u0, v0)
	_uvs[vi + 1] = Vector2(u1, v0)
	_uvs[vi + 2] = Vector2(u1, v1)
	_uvs[vi + 3] = Vector2(u0, v1)

	_colors[vi] = color
	_colors[vi + 1] = color
	_colors[vi + 2] = color
	_colors[vi + 3] = color
	_count += 1


func add_line(a: Vector2, b: Vector2, width: float, color: Color, white_uv: Rect2) -> void:
	if not _ensure_capacity(_count + 1):
		return
	var d := b - a
	var l2 := d.length_squared()
	if l2 < 0.01:
		return
	var inv_l := 1.0 / sqrt(l2)
	var nx := -d.y * inv_l * (width * 0.5)
	var ny := d.x * inv_l * (width * 0.5)

	var vi := _count * 4
	_verts[vi] = Vector2(a.x + nx, a.y + ny)
	_verts[vi + 1] = Vector2(b.x + nx, b.y + ny)
	_verts[vi + 2] = Vector2(b.x - nx, b.y - ny)
	_verts[vi + 3] = Vector2(a.x - nx, a.y - ny)

	var u0 := white_uv.position.x
	var v0 := white_uv.position.y
	var u1 := u0 + white_uv.size.x
	var v1 := v0 + white_uv.size.y
	_uvs[vi] = Vector2(u0, v0)
	_uvs[vi + 1] = Vector2(u1, v0)
	_uvs[vi + 2] = Vector2(u1, v1)
	_uvs[vi + 3] = Vector2(u0, v1)

	_colors[vi] = color
	_colors[vi + 1] = color
	_colors[vi + 2] = color
	_colors[vi + 3] = color
	_count += 1


func add_dashed_line(a: Vector2, b: Vector2, width: float, dash_len: float, color: Color, white_uv: Rect2) -> void:
	var d := b - a
	var dist := d.length()
	if dist < 1.0:
		return
	var dir := d / dist
	var step := maxf(4.0, dash_len * 1.85)
	var cur := 0.0
	while cur < dist and _count < HARD_MAX_QUADS:
		var seg_end := minf(cur + dash_len, dist)
		add_line(a + dir * cur, a + dir * seg_end, width, color, white_uv)
		cur += step


func add_pill(rect: Rect2, uv_l: Rect2, uv_m: Rect2, uv_r: Rect2, color: Color = Color.WHITE) -> void:
	var cap_w := minf(rect.size.y * 0.5, rect.size.x * 0.45)
	var mid_w := maxf(0.0, rect.size.x - cap_w * 2.0)
	add_rect(Rect2(rect.position.x, rect.position.y, cap_w, rect.size.y), uv_l, color)
	if mid_w > 0.5:
		add_rect(Rect2(rect.position.x + cap_w, rect.position.y, mid_w, rect.size.y), uv_m, color)
	add_rect(Rect2(rect.position.x + cap_w + mid_w, rect.position.y, cap_w, rect.size.y), uv_r, color)


func flush(canvas_item: RID, tex_rid: RID) -> void:
	if _count <= 0:
		return
	RenderingServer.canvas_item_add_triangle_array(
		canvas_item,
		_indices,
		_verts,
		_colors,
		_uvs,
		_empty_bones,
		_empty_weights,
		tex_rid,
		_count * 2
	)
	_count = 0
