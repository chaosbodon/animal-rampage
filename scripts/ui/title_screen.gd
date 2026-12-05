class_name TitleScreen
extends Control

signal play_pressed

var _time: float = 0.0
var _bgm_btn: Button = null
var _sfx_btn: Button = null
var _lang_btn: Button = null
var _set_btn: Button = null
var _start_btn: Button = null
var _workshop_btn: Button = null
var _guide_btn: Button = null
var _profile_label: Label = null
var _guide_overlay: ColorRect = null
var _guide_body: VBoxContainer = null
var _guide_scroll: ScrollContainer = null
var _guide_close_btn: Button = null
var _guide_tab: String = "rules"
var _guide_tab_btns: Dictionary = {}
var _workshop_overlay: ColorRect = null
var _workshop_body: VBoxContainer = null
var _workshop_scroll: ScrollContainer = null
var _workshop_close_btn: Button = null
var _workshop_tab: String = "upgrades"
var _workshop_tab_btns: Dictionary = {}
var _workshop_body_btns: Array[Button] = []
var _workshop_sf_label: Label = null
var _settings_modal: SettingsModal = null

# Interactive hopping animals right on the Title Screen meadow!
var _parade: Array = [] # {id, x_ratio, phase, hop_vel, hop_y, happy, speech, speech_t, pet_n}
var _title_hearts: Array = []
var _plaque_node: Control = null
var _redraw_accum: float = 0.0

static var _heart_tri: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var ratios := [0.18, 0.34, 0.66, 0.82]
	for i in range(DataCatalog.ANIMAL_ORDER.size()):
		_parade.append({
			"id": DataCatalog.ANIMAL_ORDER[i],
			"x_ratio": ratios[i],
			"phase": float(i) * 1.4,
			"hop_vel": 0.0,
			"hop_y": 0.0,
			"happy": 0.0,
			"speech": "",
			"speech_t": 0.0,
			"pet_n": 0,
		})
	_build_ui()
	AudioSynth.settings_changed.connect(_sync_audio_pills)
	if SaveManager != null:
		SaveManager.save_updated.connect(_refresh_profile_pill)
	_sync_audio_pills()
	_refresh_profile_pill()


func _exit_tree() -> void:
	if AudioSynth.settings_changed.is_connected(_sync_audio_pills):
		AudioSynth.settings_changed.disconnect(_sync_audio_pills)
	if SaveManager != null and SaveManager.save_updated.is_connected(_refresh_profile_pill):
		SaveManager.save_updated.disconnect(_refresh_profile_pill)


func _move_focus_side(fo: Control, side: Side) -> void:
	if fo == null:
		return
	var nxt := fo.find_valid_focus_neighbor(side)
	UITheme.safe_grab_focus(nxt)


func _has_active_workshop_body_btn() -> bool:
	for bb in _workshop_body_btns:
		if is_instance_valid(bb) and not bb.disabled:
			return true
	return false


func _get_main_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for c in [_start_btn, _workshop_btn, _guide_btn, _lang_btn, _bgm_btn, _sfx_btn, _set_btn]:
		if is_instance_valid(c) and not c.disabled and c.focus_mode != Control.FOCUS_NONE:
			ring.append(c)
	return ring


func _get_workshop_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for tk in ["upgrades", "wardrobe", "achievements"]:
		if _workshop_tab_btns.has(tk):
			var tb: Button = _workshop_tab_btns[tk]
			if is_instance_valid(tb) and not tb.disabled and tb.focus_mode != Control.FOCUS_NONE:
				ring.append(tb)
	if is_instance_valid(_workshop_close_btn) and not _workshop_close_btn.disabled and _workshop_close_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_workshop_close_btn)
	for bb in _workshop_body_btns:
		if is_instance_valid(bb) and not bb.disabled and not bb.is_queued_for_deletion() and bb.focus_mode != Control.FOCUS_NONE:
			ring.append(bb)
	return ring


func _get_guide_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for gk in ["rules", "squad", "enemies", "props", "history"]:
		if _guide_tab_btns.has(gk):
			var gb: Button = _guide_tab_btns[gk]
			if is_instance_valid(gb) and not gb.disabled and gb.focus_mode != Control.FOCUS_NONE:
				ring.append(gb)
	if is_instance_valid(_guide_close_btn) and not _guide_close_btn.disabled and _guide_close_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_guide_close_btn)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	if _settings_modal != null and _settings_modal.visible:
		return
	if _workshop_overlay != null and _workshop_overlay.visible and not UITheme.has_higher_visible_sibling(_workshop_overlay):
		if UITheme.handle_tab_ring_input(_workshop_overlay, event, _get_workshop_focus_ring()):
			return
	elif _guide_overlay != null and _guide_overlay.visible and not UITheme.has_higher_visible_sibling(_guide_overlay):
		if UITheme.handle_tab_ring_input(_guide_overlay, event, _get_guide_focus_ring()):
			return
	else:
		if UITheme.handle_tab_ring_input(self, event, _get_main_focus_ring()):
			return
	var scroll_delta := 0
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := GameState.get_event_key(event)
		if k == KEY_UP:
			scroll_delta = -96
		elif k == KEY_DOWN:
			scroll_delta = 96
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo():
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_DPAD_UP:
			scroll_delta = -96
		elif jb == JOY_BUTTON_DPAD_DOWN:
			scroll_delta = 96
	if scroll_delta == 0:
		return
	var vp := get_viewport()
	if _workshop_overlay != null and _workshop_overlay.visible:
		if _workshop_tab == "achievements" or not _has_active_workshop_body_btn():
			var fo := vp.gui_get_focus_owner() if vp != null else null
			if fo == null or not _workshop_overlay.is_ancestor_of(fo):
				var tb: Button = _workshop_tab_btns.get(_workshop_tab, _workshop_close_btn)
				UITheme.safe_grab_focus(tb)
			if _workshop_scroll != null:
				_workshop_scroll.scroll_vertical = maxi(0, _workshop_scroll.scroll_vertical + scroll_delta)
			if vp != null:
				vp.set_input_as_handled()
		return
	if _guide_overlay != null and _guide_overlay.visible:
		var fo := vp.gui_get_focus_owner() if vp != null else null
		if fo == null or not _guide_overlay.is_ancestor_of(fo):
			var gtb: Button = _guide_tab_btns.get(_guide_tab, _guide_close_btn)
			UITheme.safe_grab_focus(gtb)
		if _guide_scroll != null:
			_guide_scroll.scroll_vertical = maxi(0, _guide_scroll.scroll_vertical + scroll_delta)
		if vp != null:
			vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _settings_modal != null and _settings_modal.visible:
		if _settings_modal.handle_input(event):
			get_viewport().set_input_as_handled()
		return

	var is_back_joy: bool = event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B
	var is_esc_key: bool = event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and GameState.get_event_key(event) == KEY_ESCAPE
	var is_back: bool = event.is_action_pressed("pause_game") or is_esc_key or is_back_joy

	if _workshop_overlay != null and _workshop_overlay.visible:
		if is_back:
			AudioSynth.play("ui_click")
			UIAnimator.hide_modal(_workshop_overlay)
			UITheme.defer_grab_focus(_workshop_btn)
			get_viewport().set_input_as_handled()
			return
		var w_tabs: Array[String] = ["upgrades", "wardrobe", "achievements"]
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo():
			var jb := (event as InputEventJoypadButton).button_index
			if jb == JOY_BUTTON_A:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo is BaseButton and not (fo as BaseButton).disabled and _workshop_overlay.is_ancestor_of(fo):
					(fo as BaseButton).pressed.emit()
					get_viewport().set_input_as_handled()
					return
			elif jb == JOY_BUTTON_LEFT_SHOULDER or jb == JOY_BUTTON_RIGHT_SHOULDER:
				var wi := w_tabs.find(_workshop_tab)
				var nxt_w := w_tabs[(wi + (-1 if jb == JOY_BUTTON_LEFT_SHOULDER else 1) + w_tabs.size()) % w_tabs.size()]
				AudioSynth.play("ui_click")
				_open_workshop(nxt_w)
				get_viewport().set_input_as_handled()
				return
			elif (_workshop_tab == "achievements" or not _has_active_workshop_body_btn()) and (jb == JOY_BUTTON_DPAD_UP or jb == JOY_BUTTON_DPAD_DOWN):
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo == null or not _workshop_overlay.is_ancestor_of(fo):
					var tb: Button = _workshop_tab_btns.get(_workshop_tab, _workshop_close_btn)
					UITheme.safe_grab_focus(tb)
				if _workshop_scroll != null:
					_workshop_scroll.scroll_vertical = maxi(0, _workshop_scroll.scroll_vertical + (-96 if jb == JOY_BUTTON_DPAD_UP else 96))
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var k := GameState.get_event_key(event)
			if k == KEY_Q or k == KEY_E:
				var wi := w_tabs.find(_workshop_tab)
				var nxt_w := w_tabs[(wi + (-1 if k == KEY_Q else 1) + w_tabs.size()) % w_tabs.size()]
				AudioSynth.play("ui_click")
				_open_workshop(nxt_w)
				get_viewport().set_input_as_handled()
				return
			if (_workshop_tab == "achievements" or not _has_active_workshop_body_btn()) and (k == KEY_W or k == KEY_S or k == KEY_UP or k == KEY_DOWN):
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo == null or not _workshop_overlay.is_ancestor_of(fo):
					var tb: Button = _workshop_tab_btns.get(_workshop_tab, _workshop_close_btn)
					UITheme.safe_grab_focus(tb)
				if _workshop_scroll != null:
					_workshop_scroll.scroll_vertical = maxi(0, _workshop_scroll.scroll_vertical + (-96 if (k == KEY_W or k == KEY_UP) else 96))
				get_viewport().set_input_as_handled()
				return
			if k in [KEY_W, KEY_A, KEY_S, KEY_D]:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo == null or not _workshop_overlay.is_ancestor_of(fo):
					var tb: Button = _workshop_tab_btns.get(_workshop_tab, _workshop_close_btn)
					UITheme.safe_grab_focus(tb)
				else:
					_move_focus_side(fo, SIDE_TOP if k == KEY_W else (SIDE_BOTTOM if k == KEY_S else (SIDE_LEFT if k == KEY_A else SIDE_RIGHT)))
				get_viewport().set_input_as_handled()
		return

	if _guide_overlay != null and _guide_overlay.visible:
		if is_back:
			AudioSynth.play("ui_click")
			UIAnimator.hide_modal(_guide_overlay)
			UITheme.defer_grab_focus(_guide_btn)
			get_viewport().set_input_as_handled()
			return
		var g_tabs: Array[String] = ["rules", "squad", "enemies", "props", "history"]
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo():
			var jb := (event as InputEventJoypadButton).button_index
			if jb == JOY_BUTTON_A:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo is BaseButton and not (fo as BaseButton).disabled and _guide_overlay.is_ancestor_of(fo):
					(fo as BaseButton).pressed.emit()
					get_viewport().set_input_as_handled()
					return
			elif jb == JOY_BUTTON_LEFT_SHOULDER or jb == JOY_BUTTON_RIGHT_SHOULDER:
				var gi := g_tabs.find(_guide_tab)
				var nxt_g := g_tabs[(gi + (-1 if jb == JOY_BUTTON_LEFT_SHOULDER else 1) + g_tabs.size()) % g_tabs.size()]
				AudioSynth.play("ui_click")
				_open_guide(nxt_g)
				get_viewport().set_input_as_handled()
				return
			elif jb == JOY_BUTTON_DPAD_UP or jb == JOY_BUTTON_DPAD_DOWN:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo == null or not _guide_overlay.is_ancestor_of(fo):
					var gtb: Button = _guide_tab_btns.get(_guide_tab, _guide_close_btn)
					UITheme.safe_grab_focus(gtb)
				if _guide_scroll != null:
					_guide_scroll.scroll_vertical = maxi(0, _guide_scroll.scroll_vertical + (-96 if jb == JOY_BUTTON_DPAD_UP else 96))
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var k := GameState.get_event_key(event)
			if k == KEY_Q or k == KEY_E:
				var gi := g_tabs.find(_guide_tab)
				var nxt_g := g_tabs[(gi + (-1 if k == KEY_Q else 1) + g_tabs.size()) % g_tabs.size()]
				AudioSynth.play("ui_click")
				_open_guide(nxt_g)
				get_viewport().set_input_as_handled()
				return
			if k == KEY_W or k == KEY_S or k == KEY_UP or k == KEY_DOWN:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo == null or not _guide_overlay.is_ancestor_of(fo):
					var gtb: Button = _guide_tab_btns.get(_guide_tab, _guide_close_btn)
					UITheme.safe_grab_focus(gtb)
				if _guide_scroll != null:
					_guide_scroll.scroll_vertical = maxi(0, _guide_scroll.scroll_vertical + (-96 if (k == KEY_W or k == KEY_UP) else 96))
				get_viewport().set_input_as_handled()
				return
			if k in [KEY_A, KEY_D]:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo == null or not _guide_overlay.is_ancestor_of(fo):
					var tb: Button = _guide_tab_btns.get(_guide_tab, _guide_close_btn)
					UITheme.safe_grab_focus(tb)
				else:
					_move_focus_side(fo, SIDE_LEFT if k == KEY_A else SIDE_RIGHT)
				get_viewport().set_input_as_handled()
		return

	var k_main := GameState.get_event_key(event) if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) else KEY_NONE
	if k_main in [KEY_W, KEY_A, KEY_S, KEY_D]:
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or not is_ancestor_of(fo):
			UITheme.safe_grab_focus(_start_btn)
		else:
			_move_focus_side(fo, SIDE_TOP if k_main == KEY_W else (SIDE_BOTTOM if k_main == KEY_S else (SIDE_LEFT if k_main == KEY_A else SIDE_RIGHT)))
		get_viewport().set_input_as_handled()
		return

	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo() and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A:
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
			(fo as BaseButton).pressed.emit()
			get_viewport().set_input_as_handled()
			return
		elif fo == null:
			AudioSynth.play("buy", -4.0)
			play_pressed.emit()
			get_viewport().set_input_as_handled()
			return

	if k_main == KEY_ENTER or k_main == KEY_KP_ENTER:
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or fo == _start_btn:
			AudioSynth.play("buy", -4.0)
			play_pressed.emit()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if (_guide_overlay != null and _guide_overlay.visible) or (_workshop_overlay != null and _workshop_overlay.visible) or (_settings_modal != null and _settings_modal.visible):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var mp: Vector2 = event.position
		for item in _parade:
			var ap := Vector2(size.x * float(item["x_ratio"]), size.y * 0.80)
			if mp.distance_to(ap) < 66.0:
				var aid: String = String(item["id"])
				item["hop_vel"] = -340.0
				item["happy"] = 1.9
				item["pet_n"] = int(item["pet_n"]) + 1
				var quips: Array = DataCatalog.ANIMALS[aid]["pet_quips"]
				item["speech"] = I18n.tx(String(quips[int(item["pet_n"]) % quips.size()]))
				if SaveManager != null:
					var pet_res := SaveManager.try_add_pet_bond_xp(aid, 3)
					if bool(pet_res.get("leveled_up", false)):
						item["speech"] = I18n.t("💕 亲密度 Lv.%d!!", "💕 Bond Lv.%d!!") % SaveManager.get_hero_bond_level(aid)
					elif int(pet_res.get("granted", 0)) == 0 and not bool(item.get("cap_warned", false)):
						item["cap_warned"] = true
						item["speech"] = I18n.t("💕 撸毛上限已满~ 跑完一局再来!", "💕 Pet limit reached! Play a run for more!")
				item["speech_t"] = 2.2
				AudioSynth.play("pet", -5.0, randf_range(0.95, 1.15))
				for h in range(6):
					_title_hearts.append({
						"pos": ap + Vector2(randf_range(-28, 28), randf_range(-40, -10)),
						"vel": Vector2(randf_range(-34, 34), randf_range(-115, -60)),
						"life": 0.95,
						"max_life": 0.95,
					})
				queue_redraw()
				break


func _process(delta: float) -> void:
	_time += delta
	if _plaque_node != null:
		_plaque_node.pivot_offset = _plaque_node.size * 0.5
		_plaque_node.rotation = sin(_time * 1.6) * 0.012
	var any_hop := false
	for item in _parade:
		if float(item["happy"]) > 0.0:
			item["happy"] = maxf(0.0, float(item["happy"]) - delta)
		if float(item["speech_t"]) > 0.0:
			item["speech_t"] = maxf(0.0, float(item["speech_t"]) - delta)
		if float(item["hop_y"]) < 0.0 or float(item["hop_vel"]) < 0.0:
			any_hop = true
			item["hop_y"] = float(item["hop_y"]) + float(item["hop_vel"]) * delta
			item["hop_vel"] = float(item["hop_vel"]) + 1050.0 * delta
			if float(item["hop_y"]) >= 0.0:
				item["hop_y"] = 0.0
				item["hop_vel"] = 0.0

	var i := 0
	while i < _title_hearts.size():
		var h: Dictionary = _title_hearts[i]
		h["life"] = float(h["life"]) - delta
		if float(h["life"]) <= 0.0:
			var last := _title_hearts.size() - 1
			if i != last:
				_title_hearts[i] = _title_hearts[last]
			_title_hearts.pop_back()
		else:
			h["pos"] = h["pos"] + h["vel"] * delta
			i += 1

	var overlay_open := (_guide_overlay != null and _guide_overlay.visible) or (_workshop_overlay != null and _workshop_overlay.visible) or (_settings_modal != null and _settings_modal.visible)
	var redraw_interval := 0.0667 if overlay_open else 0.0333
	if any_hop or not _title_hearts.is_empty():
		_redraw_accum = 0.0
		queue_redraw()
	else:
		_redraw_accum += delta
		if _redraw_accum >= redraw_interval:
			_redraw_accum = 0.0
			queue_redraw()


func _draw() -> void:
	var bg := ArtAssets.get_tex("bg_title")
	if bg != null:
		draw_texture_rect(bg, Rect2(Vector2.ZERO, size), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#FFF6E9"))

	# Gentle sunlit sparkles drifting across the storybook sky
	for i in range(18):
		var px := fmod(i * 95.0 + _time * (18.0 + (i % 4) * 6.0), size.x)
		var py := fmod(i * 47.0 + sin(_time * 1.4 + i) * 24.0 + 40.0, size.y * 0.72)
		var a := 0.35 + sin(_time * 3.0 + i) * 0.25
		draw_circle(Vector2(px, py), 4.0 + (i % 3) * 1.8, Color("#FFFCE6", a))

	# Draw the 4 lively articulated Q-animals along the foreground meadow (tracking cursor!)
	var mp := get_local_mouse_position()
	var f := UITheme.get_font()
	for item in _parade:
		var pos := Vector2(size.x * float(item["x_ratio"]), size.y * 0.80)
		var auto_hop := -absf(sin(_time * 4.2 + float(item["phase"]))) * 12.0
		var tilt := sin(_time * 4.2 + float(item["phase"])) * 0.06
		var to_m := mp - pos
		var look_v := to_m.normalized() if to_m.length() > 14.0 else Vector2(1.0 if float(item["x_ratio"]) < 0.5 else -1.0, 0.0)
		CartoonRenderer.draw_animal(self, String(item["id"]), {
			"origin": pos,
			"time": _time + float(item["phase"]),
			"facing": 1.0 if float(item["x_ratio"]) < 0.5 else -1.0,
			"expression": "happy" if float(item["happy"]) > 0.0 else "normal",
			"scale": 1.52,
			"hop_y": auto_hop + float(item["hop_y"]),
			"walk_tilt": tilt,
			"move_ratio": 0.35,
			"walk_phase": _time * 8.4 + float(item["phase"]),
			"look_vec": look_v,
		})
		if float(item["speech_t"]) > 0.0 and String(item["speech"]) != "":
			var sp_txt: String = String(item["speech"])
			var tsz := f.get_string_size(sp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var bp := pos + Vector2(0, -86.0 + float(item["hop_y"]))
			CartoonRenderer.draw_outlined_rounded_rect(self, Rect2(bp - Vector2(tsz.x * 0.5 + 10.0, 16.0), Vector2(tsz.x + 20.0, 24.0)), Color("#FFFDF8", 0.96), 10.0, 2.2)
			draw_string(f, bp + Vector2(-tsz.x * 0.5, 0.0), sp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.TEXT_MAIN)

	# Floating hearts from petting title-screen animals!
	for h in _title_hearts:
		var r := clampf(float(h["life"]) / float(h["max_life"]), 0.0, 1.0)
		var pos: Vector2 = h["pos"]
		var sz := 9.0 * (0.6 + 0.4 * r)
		var col := Color("#FF7AA2", r)
		draw_circle(pos + Vector2(-sz * 0.35, -sz * 0.15), sz * 0.45, col)
		draw_circle(pos + Vector2(sz * 0.35, -sz * 0.15), sz * 0.45, col)
		if sz >= 1.5:
			draw_set_transform(pos, 0.0, Vector2.ONE)
			_heart_tri[0] = Vector2(-sz * 0.78, 0)
			_heart_tri[1] = Vector2(sz * 0.78, 0)
			_heart_tri[2] = Vector2(0, sz * 0.9)
			draw_colored_polygon(_heart_tri, col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_ui() -> void:
	# Top-right audio pills
	var top_bar := MarginContainer.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.add_theme_constant_override("margin_top", 18)
	top_bar.add_theme_constant_override("margin_right", 22)
	top_bar.add_theme_constant_override("margin_left", 22)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 10)
	arow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(arow)

	# Top-left Persistent Progress Pill (Sunflowers, Achievements, Victories!)
	var prof_pill := PanelContainer.new()
	prof_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.92), UITheme.OUTLINE, 16, 2, 3, 14, 7))
	arow.add_child(prof_pill)
	_profile_label = Label.new()
	_profile_label.add_theme_font_size_override("font_size", 14)
	_profile_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	prof_pill.add_child(_profile_label)

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arow.add_child(top_sp)

	_lang_btn = Button.new()
	_lang_btn.text = "🌐 中文" if I18n.is_en() else "🌐 EN"
	UITheme.style_button(_lang_btn, Color("#FFF7DC", 0.94), UITheme.TEXT_MAIN, 14)
	_lang_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		if I18n != null:
			I18n.toggle_lang()
	)
	arow.add_child(_lang_btn)

	_bgm_btn = Button.new()
	_bgm_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		AudioSynth.toggle_bgm()
	)
	arow.add_child(_bgm_btn)

	_sfx_btn = Button.new()
	_sfx_btn.pressed.connect(func():
		var on := AudioSynth.toggle_sfx()
		if on: AudioSynth.play("ui_click")
	)
	arow.add_child(_sfx_btn)

	var set_btn := Button.new()
	set_btn.text = I18n.t("⚙️ 设置", "⚙️ Settings")
	UITheme.style_button(set_btn, Color("#FFFDF8", 0.92), UITheme.TEXT_MAIN, 14)
	set_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		if _settings_modal != null:
			_settings_modal.open_modal()
	)
	arow.add_child(set_btn)
	_set_btn = set_btn

	# Centered Storybook Title Emblem & Clean Menu Stack
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 18)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(stack)

	# Title Plaque (gently floats!)
	var plaque := PanelContainer.new()
	plaque.custom_minimum_size = Vector2(560, 0)
	plaque.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.93), UITheme.OUTLINE, 30, 4, 10, 32, 22))
	stack.add_child(plaque)
	_plaque_node = plaque

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 8)
	plaque.add_child(pv)

	var badge := Label.new()
	badge.text = I18n.t("✨ 可爱软萌肉鸽割草 · 逃离喧闹城市 ✨", "✨ Cozy Action Roguelite · Escape the Noisy City ✨")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 15)
	badge.add_theme_color_override("font_color", UITheme.PINK_DARK)
	pv.add_child(badge)

	var title := Label.new()
	title.text = I18n.t("🐾 毛绒大暴走", "🐾 Animal Rampage")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_display_label(title, 54 if I18n.is_zh() else 48, Color("#FFFDF8"), 7, UITheme.OUTLINE)
	pv.add_child(title)

	var sub := Label.new()
	sub.text = I18n.t("逃离喧嚣 · ANIMAL RAMPAGE", "ESCAPE THE NOISE · 毛绒大暴走")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_display_label(sub, 20, UITheme.BUTTER_DARK, 0)
	pv.add_child(sub)

	# Menu Buttons
	var btn_box := VBoxContainer.new()
	btn_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_box.add_theme_constant_override("separation", 12)
	stack.add_child(btn_box)

	var start_btn := Button.new()
	start_btn.custom_minimum_size = Vector2(330, 58)
	start_btn.text = I18n.t("🚀 选择萌宠 · 开始暴走！", "🚀 Pick a Hero · Start Rampage!")
	start_btn.add_theme_font_size_override("font_size", 22 if I18n.is_zh() else 20)
	UITheme.style_button(start_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 20)
	start_btn.pressed.connect(func():
		AudioSynth.play("buy", -4.0)
		play_pressed.emit()
	)
	btn_box.add_child(start_btn)
	_start_btn = start_btn

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 12)
	btn_box.add_child(sub_row)

	var workshop_btn := Button.new()
	workshop_btn.custom_minimum_size = Vector2(205, 48)
	workshop_btn.text = I18n.t("🌻 阳光工坊 & 装扮", "🌻 Sunny Workshop")
	workshop_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(workshop_btn, UITheme.MINT, UITheme.TEXT_MAIN, 16)
	workshop_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		_open_workshop("upgrades")
	)
	sub_row.add_child(workshop_btn)
	_workshop_btn = workshop_btn

	var guide_btn := Button.new()
	guide_btn.custom_minimum_size = Vector2(195, 48)
	guide_btn.text = I18n.t("📖 玩法 & 怪物图鉴", "📖 Guide & Bestiary")
	guide_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(guide_btn, Color("#FFFDF8", 0.94), UITheme.TEXT_MAIN, 16)
	guide_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		_open_guide("rules")
	)
	sub_row.add_child(guide_btn)
	_guide_btn = guide_btn

	UIAnimator.stagger_in([plaque, start_btn, sub_row], 0.08)

	var pet_pill := PanelContainer.new()
	pet_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pet_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.88), UITheme.OUTLINE_SOFT, 14, 2, 2, 16, 6))
	stack.add_child(pet_pill)
	var pet_hint := Label.new()
	pet_hint.text = I18n.t("💡 小彩蛋：直接点下方草地上蹦跳的小动物可以摸摸头哦~", "💡 Tip: Click the hopping animals on the meadow below to pet them!")
	pet_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pet_hint.add_theme_font_size_override("font_size", 13)
	pet_hint.add_theme_color_override("font_color", UITheme.OUTLINE)
	pet_pill.add_child(pet_hint)

	# Spacer to push plaque nicely into upper-center sky area above the animal parade!
	var bot_sp := Control.new()
	bot_sp.custom_minimum_size = Vector2(0, 120)
	bot_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(bot_sp)

	# --- ENCYCLOPEDIA / GUIDE MODAL ---
	_guide_overlay = ColorRect.new()
	_guide_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guide_overlay.color = Color(0.18, 0.12, 0.08, 0.56)
	_guide_overlay.visible = false
	add_child(_guide_overlay)

	var gc := CenterContainer.new()
	gc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gc.mouse_filter = Control.MOUSE_FILTER_PASS
	_guide_overlay.add_child(gc)

	var gcard := PanelContainer.new()
	gcard.custom_minimum_size = Vector2(820, 540)
	gcard.mouse_filter = Control.MOUSE_FILTER_STOP
	gcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_BG, UITheme.OUTLINE, 24, 4, 10, 24, 20))
	gc.add_child(gcard)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 12)
	gcard.add_child(gv)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	gv.add_child(tab_row)

	for pair in [
		["rules", I18n.t("🎮 核心玩法", "🎮 How to Play")],
		["squad", I18n.t("🐾 流派/进化", "🐾 Builds/Evos")],
		["enemies", I18n.t("📢 噪音图鉴 (%d)", "📢 Bestiary (%d)") % DataCatalog.ENEMY_GUIDE.size()],
		["props", I18n.t("🚲 城市机关", "🚲 Props")],
		["history", I18n.t("📜 历史战绩", "📜 History")],
	]:
		var tb := Button.new()
		tb.text = pair[1]
		UITheme.style_button(tb, UITheme.BUTTER, UITheme.TEXT_MAIN, 14)
		tb.pressed.connect(func():
			AudioSynth.play("ui_click")
			_open_guide(pair[0])
		)
		_guide_tab_btns[pair[0]] = tb
		tab_row.add_child(tb)

	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(tsp)

	var close_btn := Button.new()
	close_btn.text = I18n.t("✖ 关闭", "✖ Close")
	UITheme.style_button(close_btn, UITheme.PINK, UITheme.TEXT_MAIN, 14)
	close_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		UIAnimator.hide_modal(_guide_overlay)
		UITheme.defer_grab_focus(_guide_btn)
	)
	tab_row.add_child(close_btn)
	_guide_close_btn = close_btn

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	gv.add_child(scroll)
	_guide_scroll = scroll

	_guide_body = VBoxContainer.new()
	_guide_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_guide_body)

	# --- SUNNY MEADOW WORKSHOP & ACHIEVEMENTS MODAL ---
	_workshop_overlay = ColorRect.new()
	_workshop_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_workshop_overlay.color = Color(0.18, 0.12, 0.08, 0.56)
	_workshop_overlay.visible = false
	add_child(_workshop_overlay)

	var wc := CenterContainer.new()
	wc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wc.mouse_filter = Control.MOUSE_FILTER_PASS
	_workshop_overlay.add_child(wc)

	var wcard := PanelContainer.new()
	wcard.custom_minimum_size = Vector2(860, 560)
	wcard.mouse_filter = Control.MOUSE_FILTER_STOP
	wcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_BG, UITheme.OUTLINE, 24, 4, 10, 24, 20))
	wc.add_child(wcard)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 12)
	wcard.add_child(wv)

	var w_top := HBoxContainer.new()
	w_top.add_theme_constant_override("separation", 10)
	wv.add_child(w_top)

	for pair in [
		["upgrades", I18n.t("🌻 永久强化", "🌻 Upgrades")],
		["wardrobe", I18n.t("🎀 萌宠装扮屋", "🎀 Wardrobe")],
		["achievements", I18n.t("🎯 悬赏 & 🏆成就", "🎯 Bounties & 🏆")],
	]:
		var wb := Button.new()
		wb.text = pair[1]
		UITheme.style_button(wb, UITheme.BUTTER, UITheme.TEXT_MAIN, 14)
		wb.pressed.connect(func():
			AudioSynth.play("ui_click")
			_open_workshop(pair[0])
		)
		_workshop_tab_btns[pair[0]] = wb
		w_top.add_child(wb)

	var wsp := Control.new()
	wsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_top.add_child(wsp)

	var sf_pill := PanelContainer.new()
	sf_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC"), Color("#FFB703"), 14, 2, 0, 12, 6))
	w_top.add_child(sf_pill)
	_workshop_sf_label = Label.new()
	_workshop_sf_label.add_theme_font_size_override("font_size", 15)
	_workshop_sf_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	sf_pill.add_child(_workshop_sf_label)

	var wclose := Button.new()
	wclose.text = I18n.t("✖ 关闭", "✖ Close")
	UITheme.style_button(wclose, UITheme.PINK, UITheme.TEXT_MAIN, 14)
	wclose.pressed.connect(func():
		AudioSynth.play("ui_click")
		UIAnimator.hide_modal(_workshop_overlay)
		UITheme.defer_grab_focus(_workshop_btn)
	)
	w_top.add_child(wclose)
	_workshop_close_btn = wclose

	var wscroll := ScrollContainer.new()
	wscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wscroll.follow_focus = true
	wv.add_child(wscroll)
	_workshop_scroll = wscroll

	_workshop_body = VBoxContainer.new()
	_workshop_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_workshop_body.add_theme_constant_override("separation", 10)
	wscroll.add_child(_workshop_body)

	# --- COMMERCIAL SETTINGS MODAL ---
	_settings_modal = SettingsModal.new()
	_settings_modal.save_reset_completed.connect(_refresh_profile_pill)
	_settings_modal.closed.connect(func():
		UITheme.defer_grab_focus(_set_btn)
	)
	add_child(_settings_modal)

	_wire_main_focus_neighbors()
	UITheme.defer_grab_focus(_start_btn)


func _wire_main_focus_neighbors() -> void:
	if _bgm_btn == null or _sfx_btn == null or _set_btn == null or _start_btn == null or _workshop_btn == null or _guide_btn == null:
		return
	if _lang_btn != null:
		_lang_btn.focus_neighbor_left = _set_btn.get_path()
		_lang_btn.focus_neighbor_right = _bgm_btn.get_path()
		_lang_btn.focus_neighbor_bottom = _start_btn.get_path()
		_lang_btn.focus_neighbor_top = _workshop_btn.get_path()
		_bgm_btn.focus_neighbor_left = _lang_btn.get_path()
		_set_btn.focus_neighbor_right = _lang_btn.get_path()
	else:
		_bgm_btn.focus_neighbor_left = _set_btn.get_path()
		_set_btn.focus_neighbor_right = _bgm_btn.get_path()
	_bgm_btn.focus_neighbor_right = _sfx_btn.get_path()
	_bgm_btn.focus_neighbor_bottom = _start_btn.get_path()
	_bgm_btn.focus_neighbor_top = _workshop_btn.get_path()

	_sfx_btn.focus_neighbor_left = _bgm_btn.get_path()
	_sfx_btn.focus_neighbor_right = _set_btn.get_path()
	_sfx_btn.focus_neighbor_bottom = _start_btn.get_path()
	_sfx_btn.focus_neighbor_top = _guide_btn.get_path()

	_set_btn.focus_neighbor_left = _sfx_btn.get_path()
	_set_btn.focus_neighbor_bottom = _start_btn.get_path()
	_set_btn.focus_neighbor_top = _guide_btn.get_path()

	_start_btn.focus_neighbor_top = _set_btn.get_path()
	_start_btn.focus_neighbor_bottom = _workshop_btn.get_path()
	_start_btn.focus_neighbor_left = _workshop_btn.get_path()
	_start_btn.focus_neighbor_right = _guide_btn.get_path()

	_workshop_btn.focus_neighbor_left = _guide_btn.get_path()
	_workshop_btn.focus_neighbor_right = _guide_btn.get_path()
	_workshop_btn.focus_neighbor_top = _start_btn.get_path()
	_workshop_btn.focus_neighbor_bottom = _bgm_btn.get_path()

	_guide_btn.focus_neighbor_left = _workshop_btn.get_path()
	_guide_btn.focus_neighbor_right = _workshop_btn.get_path()
	_guide_btn.focus_neighbor_top = _start_btn.get_path()
	_guide_btn.focus_neighbor_bottom = _set_btn.get_path()
	UITheme.wire_focus_ring(_get_main_focus_ring())


func _sync_audio_pills() -> void:
	if _bgm_btn != null:
		_bgm_btn.text = I18n.t("🎵 音乐：开", "🎵 BGM: On") if AudioSynth.bgm_enabled else I18n.t("🎵 音乐：关", "🎵 BGM: Off")
		UITheme.style_button(_bgm_btn, Color("#FFFDF8", 0.92) if AudioSynth.bgm_enabled else Color("#E5DDD5", 0.92), UITheme.TEXT_MAIN, 14)
	if _sfx_btn != null:
		_sfx_btn.text = I18n.t("🔊 音效：开", "🔊 SFX: On") if AudioSynth.sfx_enabled else I18n.t("🔇 音效：关", "🔇 SFX: Off")
		UITheme.style_button(_sfx_btn, Color("#FFFDF8", 0.92) if AudioSynth.sfx_enabled else Color("#E5DDD5", 0.92), UITheme.TEXT_MAIN, 14)
	_wire_main_focus_neighbors()


func _refresh_profile_pill() -> void:
	if _profile_label == null or SaveManager == null:
		return
	var ach_done := SaveManager.get_unlocked_count()
	var ach_total := SaveManager.ACHIEVEMENTS.size()
	var wins := int(SaveManager.records.get("victories", 0))
	_profile_label.text = I18n.t(
		"🌻 阳光花朵: %d   🏆 成就: %d/%d   👑 通关: %d 次",
		"🌻 Sunflowers: %d   🏆 Trophies: %d/%d   👑 Clears: %d"
	) % [SaveManager.sunflowers, ach_done, ach_total, wins]
	if _workshop_sf_label != null:
		_workshop_sf_label.text = I18n.t("🌻 余额：%d 朵", "🌻 Balance: %d") % SaveManager.sunflowers


func _open_workshop(tab: String, focus_item_idx: int = -1) -> void:
	_workshop_tab = tab
	var was_open := _workshop_overlay.visible
	_workshop_overlay.visible = true
	if not was_open:
		var wcard := _workshop_overlay.get_child(0).get_child(0) as Control
		UIAnimator.pop_in_modal(_workshop_overlay, wcard)
	_refresh_profile_pill()
	for k in _workshop_tab_btns.keys():
		var btn: Button = _workshop_tab_btns[k]
		UITheme.style_button(btn, UITheme.BUTTER if k == tab else Color("#F5ECE0"), UITheme.TEXT_MAIN, 14)
	for c in _workshop_body.get_children():
		c.queue_free()
	_workshop_body_btns.clear()

	if SaveManager == null:
		_wire_workshop_focus_neighbors(tab, focus_item_idx, was_open)
		return

	if tab == "upgrades":
		var hint := Label.new()
		hint.text = I18n.t("💡 每局逃亡都能收获「🌻 阳光花朵」，永久强化对全部 4 只小动物生效！", "💡 Earn 🌻 Sunflowers every run! Permanent upgrades apply to all 4 heroes.")
		hint.add_theme_font_size_override("font_size", 14)
		hint.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		_workshop_body.add_child(hint)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		_workshop_body.add_child(grid)

		for up in SaveManager.META_UPGRADES:
			var uid: String = String(up["id"])
			var lv := SaveManager.get_meta_level(uid)
			var max_lv := int(up["max_lv"])
			var cost := SaveManager.get_meta_cost(up)
			var maxed := lv >= max_lv

			var pc := PanelContainer.new()
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8"), up["color"], 16, 3, 3, 14, 12))
			grid.add_child(pc)
			UIAnimator.attach_card_hover(pc, 1.025)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			pc.add_child(row)

			var ic := Label.new()
			ic.text = up["icon"]
			ic.add_theme_font_size_override("font_size", 34)
			row.add_child(ic)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 4)
			row.add_child(info)

			var tl := Label.new()
			tl.text = "%s  (Lv.%d / %d)" % [I18n.tx(up["title"]), lv, max_lv]
			tl.add_theme_font_size_override("font_size", 16)
			info.add_child(tl)

			var dl := Label.new()
			dl.text = I18n.tx(up["desc"])
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.add_theme_font_size_override("font_size", 13)
			dl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
			info.add_child(dl)

			var buy_btn := Button.new()
			buy_btn.custom_minimum_size = Vector2(118, 44)
			buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var b_idx := _workshop_body_btns.size()
			if maxed:
				buy_btn.text = I18n.t("✨ 已满级", "✨ MAX")
				buy_btn.disabled = true
				UITheme.style_button(buy_btn, UITheme.MINT, UITheme.TEXT_MAIN, 12)
			else:
				buy_btn.text = I18n.t("🌻 %d 升级", "🌻 %d Up") % cost
				buy_btn.disabled = SaveManager.sunflowers < cost
				UITheme.style_button(buy_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 12)
				buy_btn.pressed.connect(func():
					if SaveManager.buy_meta_upgrade(uid):
						AudioSynth.play("merge", -4.0)
						_open_workshop("upgrades", b_idx)
				)
			row.add_child(buy_btn)
			_workshop_body_btns.append(buy_btn)

		var boon_hdr := Label.new()
		boon_hdr.text = I18n.t("✨ 局前消耗祝福（2,955🌻满级后无限续杯 · 每次出战自动生效 1 份）", "✨ Pre-Run Consumable Boons (1 charge auto-used each run)")
		boon_hdr.add_theme_font_size_override("font_size", 14)
		boon_hdr.add_theme_color_override("font_color", Color("#C46A00"))
		_workshop_body.add_child(boon_hdr)

		var bgrid := GridContainer.new()
		bgrid.columns = 2
		bgrid.add_theme_constant_override("h_separation", 12)
		bgrid.add_theme_constant_override("v_separation", 10)
		_workshop_body.add_child(bgrid)

		for b in SaveManager.RUN_BOONS:
			var bid: String = String(b["id"])
			var owned_cnt := SaveManager.get_run_boon_count(bid)
			var bcost := int(b["cost"])

			var bpc := PanelContainer.new()
			bpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bpc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFBF0") if owned_cnt > 0 else Color("#FFFDF8"), b["color"], 16, 3, 3, 14, 10))
			bgrid.add_child(bpc)
			UIAnimator.attach_card_hover(bpc, 1.025)

			var brow := HBoxContainer.new()
			brow.add_theme_constant_override("separation", 12)
			bpc.add_child(brow)

			var bic := Label.new()
			bic.text = b["icon"]
			bic.add_theme_font_size_override("font_size", 32)
			brow.add_child(bic)

			var binfo := VBoxContainer.new()
			binfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			binfo.add_theme_constant_override("separation", 3)
			brow.add_child(binfo)

			var btl := Label.new()
			btl.text = I18n.t("%s  (储备：%d 份)", "%s  (Stock: %d)") % [I18n.tx(b["title"]), owned_cnt]
			btl.add_theme_font_size_override("font_size", 15)
			binfo.add_child(btl)

			var bdl := Label.new()
			bdl.text = I18n.tx(b["desc"])
			bdl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bdl.add_theme_font_size_override("font_size", 12)
			bdl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
			binfo.add_child(bdl)

			var bbuy := Button.new()
			bbuy.custom_minimum_size = Vector2(118, 42)
			bbuy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bbuy.text = I18n.t("🌻 %d 备战", "🌻 %d Prep") % bcost
			bbuy.disabled = SaveManager.sunflowers < bcost
			UITheme.style_button(bbuy, b["color"] if SaveManager.sunflowers >= bcost else Color("#E5DDD5"), UITheme.TEXT_MAIN, 12)
			var bb_idx := _workshop_body_btns.size()
			bbuy.pressed.connect(func():
				if SaveManager.buy_run_boon(bid):
					AudioSynth.play("buy", -4.0, 1.15)
					_open_workshop("upgrades", bb_idx)
			)
			brow.add_child(bbuy)
			_workshop_body_btns.append(bbuy)
	elif tab == "wardrobe":
		var hint := Label.new()
		hint.text = I18n.t("🎀 解锁并穿戴萌宠专属饰品！会实时戴在所有小动物头顶/脖子上，并附带强力开局被动！", "🎀 Unlock & equip cute accessories worn live on every hero with starter passives!")
		hint.add_theme_font_size_override("font_size", 14)
		hint.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		_workshop_body.add_child(hint)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		_workshop_body.add_child(grid)

		for acc in SaveManager.ACCESSORIES:
			var aid: String = String(acc["id"])
			var owned := SaveManager.is_accessory_unlocked(aid)
			var eq := (SaveManager.equipped_accessory == aid)
			var cost := int(acc["cost"])

			var pc := PanelContainer.new()
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC") if eq else Color("#FFFDF8"), Color("#FFB703") if eq else acc["color"], 16, 4 if eq else 3, 3, 14, 12))
			grid.add_child(pc)
			UIAnimator.attach_card_hover(pc, 1.025)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			pc.add_child(row)

			var ic := Label.new()
			ic.text = acc["icon"]
			ic.add_theme_font_size_override("font_size", 34)
			row.add_child(ic)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 4)
			row.add_child(info)

			var tl := Label.new()
			tl.text = "%s%s" % [I18n.tx(acc["name"]), I18n.t("  ✨穿戴中", "  ✨Equipped") if eq else ""]
			tl.add_theme_font_size_override("font_size", 16)
			info.add_child(tl)

			var dl := Label.new()
			dl.text = I18n.tx(acc["desc"])
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.add_theme_font_size_override("font_size", 13)
			dl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
			info.add_child(dl)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(114, 42)
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var w_idx := _workshop_body_btns.size()
			if eq:
				btn.text = I18n.t("✅ 已穿戴", "✅ Worn")
				btn.disabled = true
				UITheme.style_button(btn, UITheme.MINT, UITheme.TEXT_MAIN, 12)
			elif owned:
				btn.text = I18n.t("🎀 立刻穿戴", "🎀 Equip")
				UITheme.style_button(btn, UITheme.SKY, UITheme.TEXT_MAIN, 12)
				btn.pressed.connect(func():
					SaveManager.buy_or_equip_accessory(aid)
					AudioSynth.play("pet", -5.0)
					_open_workshop("wardrobe", w_idx)
				)
			else:
				btn.text = I18n.t("🌻 %d 解锁", "🌻 %d Unlock") % cost
				btn.disabled = SaveManager.sunflowers < cost
				UITheme.style_button(btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 12)
				btn.pressed.connect(func():
					if SaveManager.buy_or_equip_accessory(aid):
						AudioSynth.play("merge", -4.0)
						_open_workshop("wardrobe", w_idx)
				)
			row.add_child(btn)
			_workshop_body_btns.append(btn)
	else:
		# Active Rolling Bounty Quests (always 3 fresh goals!)
		var bt_title := Label.new()
		bt_title.text = I18n.t("🎯 当前暴走悬赏（完成后自动领奖并刷新新任务！）", "🎯 Active Bounties (auto-claim & refresh on completion!)")
		bt_title.add_theme_font_size_override("font_size", 16)
		_workshop_body.add_child(bt_title)

		var b_row := HBoxContainer.new()
		b_row.add_theme_constant_override("separation", 10)
		_workshop_body.add_child(b_row)
		for q in SaveManager.get_active_bounty_list():
			var qpc := PanelContainer.new()
			qpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			qpc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3"), UITheme.MINT_DARK, 14, 2, 0, 12, 10))
			b_row.add_child(qpc)
			var qv := VBoxContainer.new()
			qv.add_theme_constant_override("separation", 4)
			qpc.add_child(qv)
			var qt := Label.new()
			qt.text = "%s %s (+%d🌻)" % [q["icon"], I18n.tx(q["title"]), int(q["reward"])]
			qt.add_theme_font_size_override("font_size", 14)
			qv.add_child(qt)
			var qd := Label.new()
			qd.text = I18n.tx(q["desc"])
			qd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			qd.add_theme_font_size_override("font_size", 12)
			qd.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
			qv.add_child(qd)

		# Best Records summary bar (Normal + Endless!) + 12 Achievements grid!
		var rec := SaveManager.records
		var fast_sec := float(rec.get("fastest_win_sec", 0.0))
		var fast_txt := ("%02d:%02d" % [int(fast_sec) / 60, int(fast_sec) % 60]) if fast_sec > 0.1 else "--:--"
		var end_sec := float(rec.get("best_endless_sec", 0.0))
		var end_txt := ("%02d:%02d" % [int(end_sec) / 60, int(end_sec) % 60]) if end_sec > 0.1 else "--:--"
		var rec_card := PanelContainer.new()
		rec_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CARD_WARM, UITheme.OUTLINE_SOFT, 14, 2, 0, 14, 10))
		_workshop_body.add_child(rec_card)
		var rl := Label.new()
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_font_size_override("font_size", 13)
		rl.text = I18n.t(
			"📊 总场次: %d   👑 通关: %d   ⏱ 最快通关: %s   ♾️ 无尽最长: %s (%d轮)   💥 最高击飞: %d   🔥 最高连击: %d",
			"📊 Runs: %d   👑 Clears: %d   ⏱ Fastest: %s   ♾️ Endless: %s (%d loops)   💥 Best KOs: %d   🔥 Max Combo: %d"
		) % [
			int(rec.get("runs_played", 0)), int(rec.get("victories", 0)), fast_txt,
			end_txt, int(rec.get("best_endless_loops", 0)),
			int(rec.get("best_kills", 0)), int(rec.get("best_combo", 0))
		]
		rec_card.add_child(rl)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 10)
		_workshop_body.add_child(grid)

		for a in SaveManager.ACHIEVEMENTS:
			var done := SaveManager.is_achievement_unlocked(String(a["id"]))
			var pc := PanelContainer.new()
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC") if done else Color("#F5EFE8"), Color("#FFB703") if done else UITheme.OUTLINE_SOFT, 14, 2, 0, 12, 10))
			grid.add_child(pc)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			pc.add_child(h)
			var ic := Label.new()
			ic.text = a["icon"] if done else "🔒"
			ic.add_theme_font_size_override("font_size", 28)
			h.add_child(ic)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(v)
			var tl := Label.new()
			tl.text = "%s  (%s)" % [I18n.tx(a["title"]), I18n.t("✅ 已达成", "✅ Unlocked") if done else (I18n.t("奖励 +%d🌻", "+%d🌻") % int(a["reward"]))]
			tl.add_theme_font_size_override("font_size", 15)
			v.add_child(tl)
			var dl := Label.new()
			dl.text = I18n.tx(a["desc"])
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.add_theme_font_size_override("font_size", 12)
			dl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
			v.add_child(dl)

	_wire_workshop_focus_neighbors(tab, focus_item_idx, was_open)


func _wire_workshop_focus_neighbors(tab: String, focus_item_idx: int, was_open: bool) -> void:
	var top_btns: Array[Button] = []
	for tk in ["upgrades", "wardrobe", "achievements"]:
		if _workshop_tab_btns.has(tk):
			top_btns.append(_workshop_tab_btns[tk])
	if _workshop_close_btn != null:
		top_btns.append(_workshop_close_btn)
	var tn := top_btns.size()
	var active_tab_btn: Button = _workshop_tab_btns.get(tab, top_btns[0] if tn > 0 else null)
	var active_body_btns: Array[Button] = []
	for bb in _workshop_body_btns:
		if is_instance_valid(bb) and not bb.disabled:
			active_body_btns.append(bb)

	for i in range(tn):
		var tb := top_btns[i]
		tb.focus_neighbor_left = top_btns[(i - 1 + tn) % tn].get_path()
		tb.focus_neighbor_right = top_btns[(i + 1) % tn].get_path()
		if active_body_btns.size() > 0:
			tb.focus_neighbor_bottom = active_body_btns[0].get_path()
			tb.focus_neighbor_top = active_body_btns[active_body_btns.size() - 1].get_path()
		else:
			tb.focus_neighbor_bottom = tb.get_path()
			tb.focus_neighbor_top = tb.get_path()

	var bn := _workshop_body_btns.size()
	for i in range(bn):
		var bb := _workshop_body_btns[i]
		if not is_instance_valid(bb) or bb.disabled:
			continue
		var up_btn: Button = active_tab_btn
		var r := i - 2
		while r >= 0:
			if not _workshop_body_btns[r].disabled:
				up_btn = _workshop_body_btns[r]
				break
			r -= 2
		var down_btn: Button = active_tab_btn
		var d := i + 2
		while d < bn:
			if not _workshop_body_btns[d].disabled:
				down_btn = _workshop_body_btns[d]
				break
			d += 2
		var left_btn: Button = bb
		for step in range(1, bn):
			var li := (i - step + bn) % bn
			if not _workshop_body_btns[li].disabled:
				left_btn = _workshop_body_btns[li]
				break
		var right_btn: Button = bb
		for step in range(1, bn):
			var ri := (i + step) % bn
			if not _workshop_body_btns[ri].disabled:
				right_btn = _workshop_body_btns[ri]
				break
		bb.focus_neighbor_top = up_btn.get_path() if up_btn != null else NodePath()
		bb.focus_neighbor_bottom = down_btn.get_path() if down_btn != null else NodePath()
		bb.focus_neighbor_left = left_btn.get_path()
		bb.focus_neighbor_right = right_btn.get_path()

	for bb in _workshop_body_btns:
		if is_instance_valid(bb) and bb.disabled:
			bb.focus_next = NodePath("")
			bb.focus_previous = NodePath("")
	UITheme.wire_focus_ring(_get_workshop_focus_ring())

	var picked: Button = null
	if focus_item_idx >= 0 and bn > 0:
		for off in range(bn):
			var cand_i := (focus_item_idx + off) % bn
			if not _workshop_body_btns[cand_i].disabled:
				picked = _workshop_body_btns[cand_i]
				break
	if picked != null:
		UITheme.safe_grab_focus(picked)
		UITheme.defer_grab_focus(picked)
		return
	if active_tab_btn != null:
		UITheme.safe_grab_focus(active_tab_btn)
		UITheme.defer_grab_focus(active_tab_btn)


func _open_guide(tab: String) -> void:
	_guide_tab = tab
	var was_open := _guide_overlay.visible
	_guide_overlay.visible = true
	if not was_open:
		var gcard := _guide_overlay.get_child(0).get_child(0) as Control
		UIAnimator.pop_in_modal(_guide_overlay, gcard)
	for k in _guide_tab_btns.keys():
		var btn: Button = _guide_tab_btns[k]
		UITheme.style_button(btn, UITheme.BUTTER if k == tab else Color("#F5ECE0"), UITheme.TEXT_MAIN, 14)
	var g_top: Array[Button] = []
	for gk in ["rules", "squad", "enemies", "props", "history"]:
		if _guide_tab_btns.has(gk):
			g_top.append(_guide_tab_btns[gk])
	if _guide_close_btn != null:
		g_top.append(_guide_close_btn)
	var gtn := g_top.size()
	for i in range(gtn):
		g_top[i].focus_neighbor_left = g_top[(i - 1 + gtn) % gtn].get_path()
		g_top[i].focus_neighbor_right = g_top[(i + 1) % gtn].get_path()
		g_top[i].focus_neighbor_top = g_top[i].get_path()
		g_top[i].focus_neighbor_bottom = g_top[i].get_path()
	UITheme.wire_focus_ring(_get_guide_focus_ring())
	if _guide_tab_btns.has(tab):
		var gtb := _guide_tab_btns[tab] as Button
		UITheme.safe_grab_focus(gtb)
		UITheme.defer_grab_focus(gtb)
	if _guide_scroll != null:
		_guide_scroll.scroll_vertical = 0
	for c in _guide_body.get_children():
		c.queue_free()

	match tab:
		"rules":
			var blocks := [
				[
					I18n.t("🏃 无边界自由大逃亡 + 本体连招", "🏃 Seamless Open-City Escape + Hero Combos"),
					GameState.format_key_tokens(I18n.t(
						"不再受限于小方块关卡！在无边界无缝衔接的城市街道自由狂飙，每只小动物拥有独特的本体连招重击 + 专属主动技 (Space/右键) + 暴走大招 (E)，按 Tab 可随时切换自动/鼠标手动瞄准！",
						"Sprint across seamless city streets with no tiny room walls! Every hero packs signature combos, an Active Skill (Space/RMB), and a screen-clearing Ult (E). Press Tab anytime to toggle Auto/Manual aim!"
					))
				],
				[
					I18n.t("🐾 原创核心：「3 席战术暴走小队 + 主动羁绊」", "🐾 Signature System: 3-Buddy Stampede Squad & Synergies"),
					I18n.t(
						"告别无脑站桩的悬浮武器！升级或砸爆「📢 噪音基站」觉醒宝箱时，可从 6 位性格迥异的小伙伴中精选 3 位组成专属暴走小队（升至 Lv.5 解锁 ★终极觉醒），凑齐组合立刻激活「雷暴新星 / 拆迁空袭 / 莲华静音结界 / 合体冲锋」等 3D 联动大技！持续走位保持高「⚡ 暴走动能」可让全队火力全开！",
						"Recruit up to 3 bouncing buddies from 6 quirky pals (Lv.5 unlocks ★Awakening!) and pair them to unleash Volt Nova, Carrot Airstrikes, Lotus Barriers & Full-Squad Stampedes. Keep moving to maintain ⚡Momentum!"
					)
				],
				[
					I18n.t("💥 核心玩法法则：3 幕出城主线 + 基站破盾因果链", "💥 3-Act Escape Loop + Shield-Break Tactics"),
					I18n.t(
						"• 跟着脚下的「金色出城箭头」沿 3 大街区一路突围（居民区 → 商业大道 → 樱花绿道），每幕拆毁 2 座、共 6 座「📢 噪音基站」，并在幕间偶遇「🚐 街头盲盒补给车」用静音币购置强力补给，最终击败 Boss 即可通关！\n• 每座基站自带「🛡️ 声波护盾(减伤70%)」，三种聪明破盾方式任选：① 撞飞路边单车/小黄车直接砸碎护盾并爆 35% 血量；② 打爆消防栓/撞樱花树把分贝压至 ≤50 dB 过载破盾；③ 击杀基站旁的「👑 护卫精英」！\n• 城市分贝（dB）：≥80 dB 进入「噪音警报」（怪更激进，但暴击+15%、怒气+40%）；≤50 dB 进入「静音破防」（自动破盾 + 清风回血）。",
						"• Follow the golden arrow across 3 districts (Suburbs → Boulevard → Sakura Greenway), smashing 6 Noise Towers, shopping at Supply Vans, and defeating the Final Boss!\n• Towers have a 70% Shield. Break it 3 ways: ① Kick bikes/taxis into it (-35% HP!); ② Drop city noise ≤50 dB via hydrants/sakura trees; ③ Defeat its 👑 Guard Elite!\n• City dB: ≥80 dB = Noise Alert (fiercer mobs, +15% Crit & +40% Rage); ≤50 dB = Quiet Break (auto shield-shatter + heal)."
					)
				],
			]
			for b in blocks:
				var p := PanelContainer.new()
				p.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8"), UITheme.OUTLINE_SOFT, 16, 2, 2, 16, 12))
				_guide_body.add_child(p)
				var bv := VBoxContainer.new()
				bv.add_theme_constant_override("separation", 6)
				p.add_child(bv)
				var bt := Label.new()
				bt.text = b[0]
				bt.add_theme_font_size_override("font_size", 18)
				bv.add_child(bt)
				var bd := Label.new()
				bd.text = b[1]
				bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				bd.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
				bv.add_child(bd)

		"squad":
			var disc_fus: Array = SaveManager.discovered_fusions if SaveManager != null else []
			var disc_evo: Array = SaveManager.discovered_evolutions if SaveManager != null else []
			var bd_title := Label.new()
			bd_title.text = I18n.t(
				"💫 6 大跨流派双核融合技（已发现 %d/%d · 任意双流派各≥2点解锁！）",
				"💫 6 Duo-Archetype Fusions (Found %d/%d · Unlock at ≥2 pts in any 2 styles!)"
			) % [disc_fus.size(), DataCatalog.DUO_FUSIONS.size()]
			bd_title.add_theme_font_size_override("font_size", 17)
			_guide_body.add_child(bd_title)
			var fgrid := GridContainer.new()
			fgrid.columns = 2
			fgrid.add_theme_constant_override("h_separation", 10)
			fgrid.add_theme_constant_override("v_separation", 10)
			_guide_body.add_child(fgrid)
			for f in DataCatalog.DUO_FUSIONS:
				var found_f := String(f["id"]) in disc_fus
				var fpc := PanelContainer.new()
				fpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				fpc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7E8") if found_f else Color("#F5EFE8"), f["color"] if found_f else UITheme.OUTLINE_SOFT, 14, 2, 0, 12, 10))
				fgrid.add_child(fpc)
				var fv := VBoxContainer.new()
				fv.add_theme_constant_override("separation", 4)
				fpc.add_child(fv)
				var ft := Label.new()
				ft.text = "%s %s  %s" % [f["icon"], I18n.tx(f["name"]), I18n.t("✅ 已发现", "✅ Found") if found_f else I18n.t("🔍 未发现", "🔍 Undiscovered")]
				ft.add_theme_font_size_override("font_size", 15)
				fv.add_child(ft)
				var fd := Label.new()
				fd.text = I18n.tx(f["desc"])
				fd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				fd.add_theme_font_size_override("font_size", 12)
				fd.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
				fv.add_child(fd)

			var evo_title := Label.new()
			evo_title.text = I18n.t(
				"🌟 12 张萌宠专属形态进化（已发现 %d/12 · Lv.4 & 第2幕结束独立池抽选！）",
				"🌟 12 Hero Evolutions (Found %d/12 · Offered at Lv.4 & Act 2 Clear!)"
			) % disc_evo.size()
			evo_title.add_theme_font_size_override("font_size", 17)
			_guide_body.add_child(evo_title)
			var egrid := GridContainer.new()
			egrid.columns = 2
			egrid.add_theme_constant_override("h_separation", 10)
			egrid.add_theme_constant_override("v_separation", 8)
			_guide_body.add_child(egrid)
			for hid in DataCatalog.ANIMAL_ORDER:
				var hname := I18n.tx(String(DataCatalog.ANIMALS[hid]["short_name"]))
				for ev in DataCatalog.HERO_EVOLUTIONS.get(hid, []):
					var found_e := String(ev["id"]) in disc_evo
					var epc := PanelContainer.new()
					epc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					epc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF9E6") if found_e else Color("#F5EFE8"), ev["color"] if found_e else UITheme.OUTLINE_SOFT, 12, 2, 0, 10, 8))
					egrid.add_child(epc)
					var evb := VBoxContainer.new()
					evb.add_theme_constant_override("separation", 3)
					epc.add_child(evb)
					var etl := Label.new()
					etl.text = "%s [%s] %s %s" % [ev["icon"], hname, I18n.tx(ev["title"]), "✅" if found_e else ""]
					etl.add_theme_font_size_override("font_size", 14)
					evb.add_child(etl)
					var edl := Label.new()
					edl.text = I18n.tx(String(ev["desc"]))
					edl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					edl.add_theme_font_size_override("font_size", 12)
					edl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
					evb.add_child(edl)

			var syn_title := Label.new()
			syn_title.text = I18n.t("✨ 暴走小队羁绊（同时招募指定小伙伴自动激活！）", "✨ Squad Synergies (auto-active when paired!)")
			syn_title.add_theme_font_size_override("font_size", 17)
			_guide_body.add_child(syn_title)
			var sgrid := GridContainer.new()
			sgrid.columns = 2
			sgrid.add_theme_constant_override("h_separation", 10)
			sgrid.add_theme_constant_override("v_separation", 10)
			_guide_body.add_child(sgrid)
			for syn in DataCatalog.SYNERGIES:
				var spc := PanelContainer.new()
				spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				spc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFBF0"), syn["color"], 14, 2, 0, 12, 10))
				sgrid.add_child(spc)
				var sv := VBoxContainer.new()
				sv.add_theme_constant_override("separation", 4)
				spc.add_child(sv)
				var st := Label.new()
				st.text = "%s %s" % [syn["icon"], I18n.tx(syn["name"])]
				st.add_theme_font_size_override("font_size", 15)
				sv.add_child(st)
				var sd := Label.new()
				sd.text = I18n.tx(syn["desc"])
				sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				sd.add_theme_font_size_override("font_size", 13)
				sd.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
				sv.add_child(sd)

			var bud_title := Label.new()
			bud_title.text = I18n.t("🐾 6 位候补小伙伴（每局精选 3 位出战，Lv.5 解锁 ★终极觉醒！）", "🐾 6 Stampede Buddies (Pick 3 per run · Lv.5 unlocks ★Awakening!)")
			bud_title.add_theme_font_size_override("font_size", 17)
			_guide_body.add_child(bud_title)
			var bgrid := GridContainer.new()
			bgrid.columns = 2
			bgrid.add_theme_constant_override("h_separation", 10)
			bgrid.add_theme_constant_override("v_separation", 10)
			_guide_body.add_child(bgrid)
			for bid in DataCatalog.BUDDY_IDS:
				var bd: Dictionary = DataCatalog.BUDDIES[bid]
				var bpc := PanelContainer.new()
				bpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bpc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8"), bd["accent"], 14, 2, 0, 12, 10))
				bgrid.add_child(bpc)
				var bv := VBoxContainer.new()
				bv.add_theme_constant_override("separation", 4)
				bpc.add_child(bv)
				var bt := Label.new()
				bt.text = "%s %s · %s" % [bd["icon"], I18n.tx(bd["name"]), I18n.tx(bd["role"])]
				bt.add_theme_font_size_override("font_size", 15)
				bv.add_child(bt)
				var bdsc := Label.new()
				bdsc.text = "%s\n%s" % [I18n.tx(bd["desc"]), I18n.tx(bd["awaken_desc"])]
				bdsc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				bdsc.add_theme_font_size_override("font_size", 12)
				bdsc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
				bv.add_child(bdsc)

		"enemies":
			var kills_map: Dictionary = SaveManager.enemy_kills_by_type if SaveManager != null else {}
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			_guide_body.add_child(grid)
			for item in DataCatalog.ENEMY_GUIDE:
				var eid := String(item["id"])
				var kc := int(kills_map.get(eid, 0))
				var tex := _make_atlas_icon("enemy_" + eid)
				if tex == null:
					tex = ArtAssets.get_enemy_tex(eid)
				var title_s := I18n.t("%s  (已击破: %d)", "%s  (KOs: %d)") % [I18n.tx(item["name"]), kc]
				grid.add_child(_make_illustrated_entry(tex, title_s, I18n.tx(item["desc"])))

		"props":
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			_guide_body.add_child(grid)
			for item in DataCatalog.PROP_GUIDE:
				var pid := String(item["id"])
				var ptex := _make_atlas_icon("prop_" + pid)
				if ptex == null:
					ptex = ArtAssets.get_prop_tex(pid)
				grid.add_child(_make_illustrated_entry(ptex, I18n.tx(item["name"]), I18n.tx(item["desc"])))

		"history":
			var hist: Array = SaveManager.run_history if SaveManager != null else []
			var h_title := Label.new()
			h_title.text = I18n.t("📜 最近 10 局毛绒大暴走战绩档案（共记录 %d 局）", "📜 Recent 10 Run Records (%d logged)") % hist.size()
			h_title.add_theme_font_size_override("font_size", 17)
			_guide_body.add_child(h_title)
			if hist.is_empty():
				var empty_l := Label.new()
				empty_l.text = I18n.t("还没有出城记录哦！快去选一只毛绒主角开启第一局吧！", "No runs recorded yet! Pick a hero and start your escape!")
				empty_l.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
				_guide_body.add_child(empty_l)
			else:
				for row in hist:
					var r: Dictionary = row
					var won := bool(r.get("victory", false))
					var aid := String(r.get("animal_id", "shiba"))
					var aname := I18n.tx(String(DataCatalog.ANIMALS.get(aid, DataCatalog.ANIMALS["shiba"])["short_name"]))
					var ltag := I18n.t("第二流派", "Alt") if String(r.get("loadout", "default")) == "alt" else I18n.t("默认流派", "Default")
					var asc := int(r.get("ascension", 0))
					var sec := int(r.get("elapsed", 0))
					var pc := PanelContainer.new()
					pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3") if won else Color("#FFF4F4"), Color("#64C987") if won else Color("#FF8FAB"), 14, 2, 0, 14, 10))
					_guide_body.add_child(pc)
					var lbl := Label.new()
					lbl.text = I18n.t(
						"%s  🐾 %s(%s) · %s · 喧嚣Lv.%d  |  ⏱️ %02d:%02d  💥 击飞 %d  📢 拆塔 %d  💫 融合 %d  🌟 进化 %d  🌻 +%d",
						"%s  🐾 %s(%s) · %s · Asc.%d  |  ⏱️ %02d:%02d  💥 KOs %d  📢 Towers %d  💫 Fus %d  🌟 Evo %d  🌻 +%d"
					) % [
						I18n.t("🏆 逃离成功!", "🏆 Victory!") if won else I18n.t("💨 遗憾落败", "💨 Defeat"),
						aname, ltag,
						I18n.tx(String(SaveManager.GAME_MODES.get(String(r.get("mode", "normal")), SaveManager.GAME_MODES["normal"])["name"])),
						asc, sec / 60, sec % 60,
						int(r.get("kills", 0)), int(r.get("towers", 0)),
						(r.get("fusions", []) as Array).size(),
						(r.get("evolutions", []) as Array).size(),
						int(r.get("sunflowers", 0)),
					]
					lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					lbl.add_theme_font_size_override("font_size", 13)
					pc.add_child(lbl)


func _make_atlas_icon(atlas_key: String) -> Texture2D:
	var uv := GameAtlas.get_uv(atlas_key)
	var main_tex := GameAtlas.get_main_tex()
	if main_tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = main_tex
	var sz := float(GameAtlas.MAIN_SIZE)
	at.region = Rect2(uv.position.x * sz, uv.position.y * sz, uv.size.x * sz, uv.size.y * sz)
	return at


func _make_illustrated_entry(tex: Texture2D, title: String, desc: String) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8"), UITheme.OUTLINE_SOFT, 16, 2, 2, 12, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var tl := Label.new()
	tl.text = title
	tl.add_theme_font_size_override("font_size", 16)
	v.add_child(tl)
	var dl := Label.new()
	dl.text = desc
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_size_override("font_size", 13)
	dl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	v.add_child(dl)
	return pc
