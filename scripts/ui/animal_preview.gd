class_name AnimalPreview
extends Control

signal petted(quip: String)

var animal_id: String = "shiba"
var interactive_pet: bool = true
var show_pet_hint: bool = true
var preview_scale: float = 2.15
var celebrate_mode: bool = false

var _time: float = 0.0
var _happy_timer: float = 0.0
var _hop_vel: float = 0.0
var _hop_y: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _hearts: Array = [] # {pos, vel, life, max_life, size, col, shape}
var _rings: Array = []  # {r0, r1, col, life, max_life, mandala}
var _slashes: Array = [] # {angle, col, life, max_life}
var _vfx_sprites: Array = [] # {kind, size, rot, spin, tint, life, max_life}
var _speech_text: String = ""
var _speech_timer: float = 0.0
var _pet_count: int = 0
var _pet_cap_warned: bool = false
var _demo_timer: float = 0.0
var _idle_redraw_accum: float = 0.0
var _last_mouse_pos: Vector2 = Vector2.INF

static var _heart_tri: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if interactive_pet else Control.CURSOR_ARROW
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(260, 260)


func set_animal(new_id: String) -> void:
	animal_id = new_id
	_hop_vel = -230.0
	_squash = Vector2(0.82, 1.24)
	_happy_timer = 0.8
	_demo_timer = 0.0
	_speech_text = ""
	_speech_timer = 0.0
	_pet_cap_warned = false
	_vfx_sprites.clear()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not interactive_pet:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		trigger_pet()


func trigger_pet() -> void:
	_pet_count += 1
	_happy_timer = 1.7
	_hop_vel = -210.0
	_squash = Vector2(1.28, 0.74)
	AudioSynth.play("pet", -5.0, randf_range(0.96, 1.12))

	var center := Vector2(size.x * 0.5, size.y * 0.55)
	for i in range(7):
		_hearts.append({
			"pos": center + Vector2(randf_range(-48, 48), randf_range(-56, -12)),
			"vel": Vector2(randf_range(-40, 40), randf_range(-115, -60)),
			"life": randf_range(0.7, 1.1),
			"max_life": 1.1,
			"size": randf_range(7.5, 11.5),
			"col": Color("#FF7AA2"),
			"shape": "heart",
		})

	var quips: Array = DataCatalog.ANIMALS[animal_id]["pet_quips"]
	_speech_text = I18n.tx(String(quips[_pet_count % quips.size()]))
	# Petting grants Hero Bond XP up to per-run-cycle cap (keeps animations/SFX/hearts active!)
	if SaveManager != null:
		var pet_res := SaveManager.try_add_pet_bond_xp(animal_id, 4)
		if bool(pet_res.get("leveled_up", false)):
			_speech_text = I18n.t("💕 亲密度升级 Lv.%d!! 实力更强啦!", "💕 Bond Lv.%d!! Power up!") % SaveManager.get_hero_bond_level(animal_id)
			AudioSynth.play("achievement", -5.0)
		elif int(pet_res.get("granted", 0)) == 0 and not _pet_cap_warned:
			_pet_cap_warned = true
			_speech_text = I18n.t("💕 撸毛上限已满~ 跑完一局再继续培养亲密度吧！", "💕 Pet limit reached! Finish a run to bond more!")
	_speech_timer = 2.4
	petted.emit(_speech_text)
	queue_redraw()


func trigger_skill_demo() -> void:
	_demo_timer = 1.25
	_hop_vel = -250.0
	_squash = Vector2(1.32, 0.72)
	var center := Vector2(size.x * 0.5, size.y * 0.56)
	var adata: Dictionary = DataCatalog.ANIMALS[animal_id]
	_speech_text = "%s %s!" % [adata["skill_icon"], I18n.tx(String(adata["skill_name"]))]
	_speech_timer = 1.8

	match animal_id:
		"shiba":
			AudioSynth.play("ult", -6.0, 1.05)
			_vfx_sprites.append({"kind": "impact", "size": 210.0, "rot": 0.0, "spin": 0.0, "tint": Color("#FFE082"), "life": 0.52, "max_life": 0.52})
			_rings.append({"r0": 20.0, "r1": 115.0, "col": Color("#FF9E5E"), "life": 0.55, "max_life": 0.55, "mandala": false})
			for i in range(10):
				var a := float(i) / 10.0 * TAU
				_hearts.append({"pos": center, "vel": Vector2(cos(a), sin(a)) * 165.0, "life": 0.65, "max_life": 0.65, "size": 9.0, "col": Color("#FF7A6B"), "shape": "star"})
		"cat":
			AudioSynth.play("crit", -5.0, 1.1)
			_vfx_sprites.append({"kind": "slash", "size": 225.0, "rot": -0.35, "spin": 1.6, "tint": Color("#FFB5C8"), "life": 0.44, "max_life": 0.44})
			for off: float in [-0.38, 0.0, 0.38]:
				_slashes.append({"angle": off, "col": Color("#FF7AA2"), "life": 0.42, "max_life": 0.42})
			_rings.append({"r0": 20.0, "r1": 98.0, "col": Color("#FFD166"), "life": 0.45, "max_life": 0.45, "mandala": false})
		"hamster":
			AudioSynth.play("spring", -5.0, 1.25)
			var rcols := [Color("#FF8FAB"), Color("#FFD166"), Color("#7ED9B8"), Color("#7CC6FE"), Color("#C5A3FF")]
			_vfx_sprites.append({"kind": "nova", "size": 205.0, "rot": 0.0, "spin": 3.5, "tint": Color("#FFE082"), "life": 0.52, "max_life": 0.52})
			_rings.append({"r0": 18.0, "r1": 110.0, "col": Color("#7CC6FE"), "life": 0.50, "max_life": 0.50, "mandala": false})
			for i in range(12):
				var a := float(i) / 12.0 * TAU
				_hearts.append({"pos": center, "vel": Vector2(cos(a), sin(a)) * 185.0, "life": 0.65, "max_life": 0.65, "size": 8.5, "col": rcols[i % rcols.size()], "shape": "star"})
		"capybara":
			AudioSynth.play("onsen", -4.0)
			_vfx_sprites.append({"kind": "mandala", "size": 230.0, "rot": 0.0, "spin": 1.0, "tint": Color.WHITE, "life": 0.72, "max_life": 0.72})
			_rings.append({"r0": 20.0, "r1": 120.0, "col": Color("#FFA822"), "life": 0.70, "max_life": 0.70, "mandala": true})
			for i in range(8):
				var a := float(i) / 8.0 * TAU
				_hearts.append({"pos": center + Vector2(cos(a), sin(a)) * 30.0, "vel": Vector2(cos(a) * 60.0, -90.0), "life": 0.85, "max_life": 0.85, "size": 9.0, "col": Color("#FF8FAB"), "shape": "heart"})
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 9.0))
	if _happy_timer > 0.0: _happy_timer = maxf(0.0, _happy_timer - delta)
	if _speech_timer > 0.0: _speech_timer = maxf(0.0, _speech_timer - delta)
	if _demo_timer > 0.0: _demo_timer = maxf(0.0, _demo_timer - delta)

	if _hop_y < 0.0 or _hop_vel < 0.0:
		_hop_y += _hop_vel * delta
		_hop_vel += 980.0 * delta
		if _hop_y >= 0.0:
			_hop_y = 0.0
			_hop_vel = 0.0
			_squash = Vector2(1.22, 0.80)
	elif celebrate_mode and fmod(_time, 0.9) < delta:
		_hop_vel = -240.0
		_happy_timer = 1.0

	var i := 0
	while i < _hearts.size():
		var h: Dictionary = _hearts[i]
		h["life"] = float(h["life"]) - delta
		if float(h["life"]) <= 0.0:
			var last := _hearts.size() - 1
			if i != last:
				_hearts[i] = _hearts[last]
			_hearts.pop_back()
		else:
			h["pos"] = h["pos"] + h["vel"] * delta
			i += 1

	var ri := 0
	while ri < _rings.size():
		var r: Dictionary = _rings[ri]
		r["life"] = float(r["life"]) - delta
		if float(r["life"]) <= 0.0:
			var last := _rings.size() - 1
			if ri != last:
				_rings[ri] = _rings[last]
			_rings.pop_back()
		else:
			ri += 1

	var si := 0
	while si < _slashes.size():
		var sl: Dictionary = _slashes[si]
		sl["life"] = float(sl["life"]) - delta
		if float(sl["life"]) <= 0.0:
			var last := _slashes.size() - 1
			if si != last:
				_slashes[si] = _slashes[last]
			_slashes.pop_back()
		else:
			si += 1

	var vi := 0
	while vi < _vfx_sprites.size():
		var vs: Dictionary = _vfx_sprites[vi]
		vs["life"] = float(vs["life"]) - delta
		if float(vs["life"]) <= 0.0:
			var last := _vfx_sprites.size() - 1
			if vi != last:
				_vfx_sprites[vi] = _vfx_sprites[last]
			_vfx_sprites.pop_back()
		else:
			vs["rot"] = float(vs["rot"]) + float(vs["spin"]) * delta
			vi += 1

	var mouse_moved := false
	var cur_mp := get_local_mouse_position()
	if cur_mp.distance_squared_to(_last_mouse_pos) > 36.0:
		_last_mouse_pos = cur_mp
		mouse_moved = true

	var active_anim := (
		_happy_timer > 0.0
		or _demo_timer > 0.0
		or _hop_y < 0.0
		or _hop_vel < 0.0
		or not _hearts.is_empty()
		or not _rings.is_empty()
		or not _slashes.is_empty()
		or not _vfx_sprites.is_empty()
		or _squash.distance_squared_to(Vector2.ONE) > 0.0004
		or mouse_moved
	)
	if active_anim:
		_idle_redraw_accum = 0.0
		queue_redraw()
	else:
		_idle_redraw_accum += delta
		if _idle_redraw_accum >= 0.0333:
			_idle_redraw_accum = 0.0
			queue_redraw()


func _draw() -> void:
	var compact := size.y < 195.0
	var center := Vector2(size.x * 0.5, size.y * (0.52 if compact else 0.57))
	var stage_r := minf(size.x, size.y) * (0.39 if compact else 0.35)
	var tint: Color = DataCatalog.ANIMALS[animal_id]["bg_tint"]
	var accent: Color = DataCatalog.ANIMALS[animal_id]["accent"]

	# Cozy glowing pastel stage podium
	draw_circle(center + Vector2(0, 6), stage_r + 8.0, Color(accent.r, accent.g, accent.b, 0.22))
	CartoonRenderer.draw_outlined_circle(self, center + Vector2(0, 6), stage_r, tint, 3.5, UITheme.OUTLINE)

	# Demo rings behind hero
	for r in _rings:
		var t := 1.0 - float(r["life"]) / float(r["max_life"])
		var rad := lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - t, 2.4))
		var col: Color = r["col"]
		draw_arc(center, rad, 0.0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - t) * 0.9), 7.0 * (1.0 - t * 0.4), true)
		if bool(r["mandala"]):
			for p_i in range(10):
				var pa := t * 3.0 + float(p_i) / 10.0 * TAU
				draw_circle(center + Vector2(cos(pa), sin(pa)) * rad, 7.0 * (1.0 - t * 0.5), Color("#FFD166", 1.0 - t))

	# Draw articulated living Q-animal cleanly centered on the podium with live mouse eye-tracking!
	var expr := "happy" if (_happy_timer > 0.0 or celebrate_mode) else ("angry" if _demo_timer > 0.25 else "normal")
	var demo_roll := _time * 18.0 if (_demo_timer > 0.55 and animal_id in ["shiba", "hamster"]) else 0.0
	var local_mouse := get_local_mouse_position() - center
	var look_v := local_mouse.normalized() if local_mouse.length() > 16.0 else Vector2.RIGHT
	var demo_atk_prog := clampf(1.0 - _demo_timer / 1.25, 0.0, 1.0) if _demo_timer > 0.0 else 0.0
	CartoonRenderer.draw_animal(self, animal_id, {
		"origin": center + Vector2(0, 6),
		"time": _time,
		"facing": 1.0,
		"expression": expr,
		"squash": _squash,
		"scale": preview_scale,
		"hop_y": _hop_y - absf(sin(_time * 3.5)) * 4.5,
		"cheek_puff": 3 if animal_id == "hamster" else 0,
		"in_ball": _demo_timer > 0.25 and animal_id == "hamster",
		"in_box": _demo_timer > 0.65 and animal_id == "cat",
		"yuzu_scale": 2.3 if (_demo_timer > 0.25 and animal_id == "capybara") else 1.0,
		"is_raging": _demo_timer > 0.15 and animal_id == "shiba",
		"roll_angle": demo_roll,
		"move_ratio": 0.45 if (_demo_timer > 0.0 or celebrate_mode) else 0.0,
		"walk_phase": _time * 12.0,
		"look_vec": look_v,
		"attacking": _demo_timer > 0.2,
		"attack_prog": demo_atk_prog,
	})

	# Demo volumetric 3D VFX sprites over hero!
	if not _vfx_sprites.is_empty():
		var vfx_tex := GameAtlas.get_vfx_tex()
		if vfx_tex != null:
			var vfx_sz := Vector2(vfx_tex.get_width(), vfx_tex.get_height())
			for vs in _vfx_sprites:
				var uv := GameAtlas.get_vfx_uv(String(vs["kind"]))
				var src_rect := Rect2(uv.position * vfx_sz, uv.size * vfx_sz)
				var t := 1.0 - clampf(float(vs["life"]) / float(vs["max_life"]), 0.0, 1.0)
				var sc := lerpf(0.45, 1.12, 1.0 - pow(1.0 - t, 2.4))
				var s := float(vs["size"]) * sc
				var alpha := clampf((1.0 - t) * 1.45, 0.0, 1.0)
				var col: Color = vs["tint"]
				col.a = alpha
				draw_set_transform(center, float(vs["rot"]), Vector2.ONE)
				draw_texture_rect_region(vfx_tex, Rect2(-s * 0.5, -s * 0.5, s, s), src_rect, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Demo slashes over hero
	for sl in _slashes:
		var t := 1.0 - float(sl["life"]) / float(sl["max_life"])
		var a: float = float(sl["angle"])
		var col: Color = sl["col"]
		draw_arc(center, 92.0, a - 0.8, a + 0.8, 18, Color(col.r, col.g, col.b, (1.0 - t) * 0.9), 14.0 * (1.0 - t * 0.5), true)

	# Floating hearts & stars
	for h in _hearts:
		var r := clampf(float(h["life"]) / float(h["max_life"]), 0.0, 1.0)
		var col: Color = h["col"]
		col.a = r
		var sz := float(h["size"]) * (0.6 + 0.4 * r)
		var pos: Vector2 = h["pos"]
		if String(h["shape"]) == "star":
			draw_circle(pos, sz * 0.7, col)
			draw_line(pos + Vector2(-sz * 1.4, 0), pos + Vector2(sz * 1.4, 0), Color(1, 1, 1, r), 2.2, true)
			draw_line(pos + Vector2(0, -sz * 1.4), pos + Vector2(0, sz * 1.4), Color(1, 1, 1, r), 2.2, true)
		else:
			draw_circle(pos + Vector2(-sz * 0.35, -sz * 0.15), sz * 0.45, col)
			draw_circle(pos + Vector2(sz * 0.35, -sz * 0.15), sz * 0.45, col)
			if sz >= 1.5:
				draw_set_transform(pos, 0.0, Vector2.ONE)
				_heart_tri[0] = Vector2(-sz * 0.78, 0)
				_heart_tri[1] = Vector2(sz * 0.78, 0)
				_heart_tri[2] = Vector2(0, sz * 0.9)
				draw_colored_polygon(_heart_tri, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Speech bubble when petted or demoed!
	if _speech_timer > 0.0 and _speech_text != "":
		var f := UITheme.get_font()
		var tsz := f.get_string_size(_speech_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		var bp := Vector2(size.x * 0.5, 24.0)
		var rect := Rect2(bp - Vector2(tsz.x * 0.5 + 14.0, tsz.y * 0.5 + 9.0), tsz + Vector2(28.0, 18.0))
		CartoonRenderer.draw_outlined_rounded_rect(self, rect, Color("#FFFDF8"), 12.0, 2.8)
		draw_string(f, bp + Vector2(-tsz.x * 0.5, 5.0), _speech_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT_MAIN)
	elif interactive_pet and show_pet_hint:
		var f := UITheme.get_font()
		var hint := I18n.t("👆 点击小动物摸摸头！", "👆 Click to pet!")
		var hsz := f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		draw_string(f, Vector2(size.x * 0.5 - hsz.x * 0.5, size.y - 6.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.TEXT_MUTED)
