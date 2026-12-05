class_name SpatialGrid
extends RefCounted

# ==============================================================================
# 128px ZERO-ALLOCATION UNIFORM SPATIAL HASH GRID FOR O(1) NEIGHBOR & AOE QUERIES
# Reuses cell Array buckets across frames -> ZERO GC churn at 115+ enemies!
# ==============================================================================

const CELL_SIZE := 128.0
const INV_CELL := 1.0 / CELL_SIZE
const MAX_PROP_RADIUS := 56.0
const _EMPTY_EXCLUDE := {}

var _cells: Dictionary = {}        # Vector2i -> Array
var _used_keys: Array[Vector2i] = []
var _bucket_pool: Array = []       # Recycled empty Array buckets


func clear() -> void:
	for k in _used_keys:
		var b: Array = _cells[k]
		b.clear()
		_bucket_pool.append(b)
	_cells.clear()
	_used_keys.clear()


func _cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x * INV_CELL)), int(floor(pos.y * INV_CELL)))


func insert(e) -> void:
	if not is_instance_valid(e) or not (e is NoiseEnemy) or e.dead:
		return
	var c := _cell_of(e.position)
	if _cells.has(c):
		(_cells[c] as Array).append(e)
	else:
		var bucket: Array = _bucket_pool.pop_back() if _bucket_pool.size() > 0 else []
		bucket.append(e)
		_cells[c] = bucket
		_used_keys.append(c)


func rebuild(enemies: Array[NoiseEnemy]) -> void:
	# Recycle all buckets from previous frame in-place (0 heap allocations!)
	for k in _used_keys:
		var b: Array = _cells[k]
		b.clear()
		_bucket_pool.append(b)
	_cells.clear()
	_used_keys.clear()

	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			var c := Vector2i(int(floor(e.position.x * INV_CELL)), int(floor(e.position.y * INV_CELL)))
			if _cells.has(c):
				(_cells[c] as Array).append(e)
			else:
				var bucket: Array = _bucket_pool.pop_back() if _bucket_pool.size() > 0 else []
				bucket.append(e)
				_cells[c] = bucket
				_used_keys.append(c)


func query_radius(center: Vector2, radius: float, out: Array[NoiseEnemy]) -> void:
	out.clear()
	var pad := radius + 64.0 # Account for largest Boss radius
	var min_x := int(floor((center.x - pad) * INV_CELL))
	var max_x := int(floor((center.x + pad) * INV_CELL))
	var min_y := int(floor((center.y - pad) * INV_CELL))
	var max_y := int(floor((center.y + pad) * INV_CELL))
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			var key := Vector2i(cx, cy)
			if not _cells.has(key):
				continue
			var bucket: Array = _cells[key]
			for e in bucket:
				if is_instance_valid(e) and not e.dead:
					var hr: float = radius + e.radius
					if e.position.distance_squared_to(center) <= hr * hr:
						out.append(e)


func find_nearest(center: Vector2, max_range: float, exclude_ids: Dictionary = _EMPTY_EXCLUDE) -> NoiseEnemy:
	var best: NoiseEnemy = null
	var best_d2 := max_range * max_range
	var min_x := int(floor((center.x - max_range) * INV_CELL))
	var max_x := int(floor((center.x + max_range) * INV_CELL))
	var min_y := int(floor((center.y - max_range) * INV_CELL))
	var max_y := int(floor((center.y + max_range) * INV_CELL))
	var has_ex := exclude_ids.size() > 0
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			var key := Vector2i(cx, cy)
			if not _cells.has(key):
				continue
			var bucket: Array = _cells[key]
			for e in bucket:
				if not is_instance_valid(e) or e.dead:
					continue
				if has_ex and exclude_ids.has(e.get_instance_id()):
					continue
				var d2 := center.distance_squared_to(e.position)
				if d2 < best_d2:
					best_d2 = d2
					best = e
	return best


func get_neighbors(e, max_count: int, out: Array[NoiseEnemy]) -> void:
	out.clear()
	if not is_instance_valid(e) or not (e is NoiseEnemy):
		return
	var c := Vector2i(int(floor(e.position.x * INV_CELL)), int(floor(e.position.y * INV_CELL)))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var key := Vector2i(c.x + dx, c.y + dy)
			if not _cells.has(key):
				continue
			var bucket: Array = _cells[key]
			for other in bucket:
				if not is_instance_valid(other) or other == e or other.dead:
					continue
				out.append(other)
				if out.size() >= max_count:
					return


func insert_prop(pr) -> void:
	if not is_instance_valid(pr) or not (pr is ArenaProp) or pr.destroyed or pr.prop_type == "onsen":
		return
	var c := _cell_of(pr.position)
	if _cells.has(c):
		(_cells[c] as Array).append(pr)
	else:
		var bucket: Array = _bucket_pool.pop_back() if _bucket_pool.size() > 0 else []
		bucket.append(pr)
		_cells[c] = bucket
		_used_keys.append(c)


func rebuild_props(props: Array[ArenaProp]) -> void:
	for k in _used_keys:
		var b: Array = _cells[k]
		b.clear()
		_bucket_pool.append(b)
	_cells.clear()
	_used_keys.clear()

	for pr in props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type != "onsen":
			var c := Vector2i(int(floor(pr.position.x * INV_CELL)), int(floor(pr.position.y * INV_CELL)))
			if _cells.has(c):
				(_cells[c] as Array).append(pr)
			else:
				var bucket: Array = _bucket_pool.pop_back() if _bucket_pool.size() > 0 else []
				bucket.append(pr)
				_cells[c] = bucket
				_used_keys.append(c)


func query_props_radius(center: Vector2, radius: float, out: Array[ArenaProp], include_prop_radius: bool = true) -> void:
	out.clear()
	var q_r := maxf(0.0, radius)
	var pad := q_r + (MAX_PROP_RADIUS if include_prop_radius else 0.0)
	var min_x := int(floor((center.x - pad) * INV_CELL))
	var max_x := int(floor((center.x + pad) * INV_CELL))
	var min_y := int(floor((center.y - pad) * INV_CELL))
	var max_y := int(floor((center.y + pad) * INV_CELL))
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			var key := Vector2i(cx, cy)
			if not _cells.has(key):
				continue
			var bucket: Array = _cells[key]
			for pr in bucket:
				if is_instance_valid(pr) and not pr.destroyed:
					var hr: float = maxf(0.0, (radius + pr.radius) if include_prop_radius else radius)
					if pr.position.distance_squared_to(center) <= hr * hr:
						out.append(pr)


func find_nearest_breakable_prop(center: Vector2, max_range: float) -> ArenaProp:
	var best: ArenaProp = null
	var best_d2 := max_range * max_range
	var min_x := int(floor((center.x - max_range) * INV_CELL))
	var max_x := int(floor((center.x + max_range) * INV_CELL))
	var min_y := int(floor((center.y - max_range) * INV_CELL))
	var max_y := int(floor((center.y + max_range) * INV_CELL))
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			var key := Vector2i(cx, cy)
			if not _cells.has(key):
				continue
			var bucket: Array = _cells[key]
			for pr in bucket:
				if not is_instance_valid(pr) or pr.destroyed:
					continue
				if not (pr.prop_type in ["box", "hydrant", "noise_tower"]):
					continue
				var d2 := center.distance_squared_to(pr.position)
				if d2 < best_d2:
					best_d2 = d2
					best = pr
	return best
