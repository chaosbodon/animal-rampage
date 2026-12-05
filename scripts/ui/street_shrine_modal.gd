class_name StreetShrineModal
extends ColorRect

signal option_picked(offer: Dictionary)
signal closed

var _card_panel: PanelContainer = null
var _content: VBoxContainer = null
var _offers: Array = []
var _open_guard: float = 0.0
var _pick_btns: Array[Button] = []
var _leave_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.14, 0.09, 0.18, 0.62)
	visible = false
	theme = UITheme.get_theme()

	var dc := CenterContainer.new()
	dc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dc)

	_card_panel = PanelContainer.new()
	_card_panel.custom_minimum_size = Vector2(900, 0)
	_card_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FAF5FF"), Color("#8E5CE6"), 26, 4, 12, 24, 18))
	dc.add_child(_card_panel)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	_card_panel.add_child(_content)
	if not resized.is_connected(_update_responsive_width):
		resized.connect(_update_responsive_width)
	_update_responsive_width()


func _update_responsive_width() -> void:
	if _card_panel == null:
		return
	var vw: float = size.x if size.x > 1.0 else (get_viewport_rect().size.x if is_inside_tree() else 1280.0)
	if vw <= 1.0:
		vw = 1280.0
	_card_panel.custom_minimum_size.x = minf(900.0, maxf(680.0, vw - 40.0))


func step_guard(delta: float) -> void:
	if visible and _open_guard > 0.0:
		_open_guard = maxf(0.0, _open_guard - delta)


func is_guard_ready() -> bool:
	return _open_guard <= 0.0


func open_shrine(offers: Array) -> void:
	_offers = offers
	_open_guard = 0.25
	_update_responsive_width()
	UIAnimator.pop_in_modal(self, _card_panel)
	_rebuild_ui()


func _get_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for pb in _pick_btns:
		if is_instance_valid(pb) and not pb.disabled and pb.focus_mode != Control.FOCUS_NONE:
			ring.append(pb)
	if is_instance_valid(_leave_btn) and not _leave_btn.disabled and _leave_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_leave_btn)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	UITheme.handle_tab_ring_input(self, event, _get_focus_ring())


func close_shrine() -> void:
	UIAnimator.hide_modal(self)
	closed.emit()


func _on_option_pressed(off: Dictionary) -> void:
	if not is_guard_ready():
		return
	option_picked.emit(off)


func _on_leave_pressed() -> void:
	if not is_guard_ready():
		return
	AudioSynth.play("ui_click")
	close_shrine()


func handle_input(event: InputEvent) -> bool:
	if not visible or _open_guard > 0.0:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		var k := GameState.get_event_key(event)
		if k == KEY_ESCAPE:
			_on_leave_pressed()
			return true
		elif k == KEY_1 and _offers.size() >= 1:
			_on_option_pressed(_offers[0])
			return true
		elif k == KEY_2 and _offers.size() >= 2:
			_on_option_pressed(_offers[1])
			return true
		elif k == KEY_3 and _offers.size() >= 3:
			_on_option_pressed(_offers[2])
			return true
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or not is_ancestor_of(fo):
			if k in [KEY_W, KEY_A, KEY_S, KEY_D] and _pick_btns.size() > 0:
				UITheme.safe_grab_focus(_pick_btns[0])
				return true
		elif k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			var side := -1
			match k:
				KEY_W: side = SIDE_TOP
				KEY_S: side = SIDE_BOTTOM
				KEY_A: side = SIDE_LEFT
				KEY_D: side = SIDE_RIGHT
			if side >= 0:
				var nxt := fo.find_valid_focus_neighbor(side as Side)
				UITheme.safe_grab_focus(nxt)
				return true
	elif event is InputEventJoypadButton and event.pressed and not event.is_echo():
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_A:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
					(fo as BaseButton).pressed.emit()
					return true
			JOY_BUTTON_B, JOY_BUTTON_START:
				_on_leave_pressed()
				return true
	return false


func _rebuild_ui() -> void:
	if _content == null:
		return
	for c in _content.get_children():
		c.queue_free()
	_pick_btns.clear()
	_leave_btn = null

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	_content.add_child(hdr)

	var title := Label.new()
	title.text = I18n.t("🔮 街头黑市神龛 · 高风险高回报祈愿契约", "🔮 Black-Market Shrine · High-Risk Pacts")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#6B3FA0"))
	hdr.add_child(title)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC"), Color("#FFB703"), 14, 3, 2, 12, 5))
	hdr.add_child(coin_pill)
	var coin_lbl := Label.new()
	coin_lbl.text = "🪙 %d" % GameState.quiet_coins
	coin_lbl.add_theme_font_size_override("font_size", 16)
	coin_lbl.add_theme_color_override("font_color", UITheme.OUTLINE)
	coin_pill.add_child(coin_lbl)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.text = I18n.t("点击或按 [1/2/3] · 方向键/摇杆选择 + [Enter/A] 签订契约 · [ESC/B] 暂不祈愿离开", "Click or [1/2/3] · Arrows/Stick + [Enter/A] to Sign Pact · [ESC/B] to Leave")
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	_content.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_content.add_child(row)

	var card_nodes: Array = []
	for idx in range(_offers.size()):
		var off: Dictionary = _offers[idx]
		var col: Color = off.get("color", Color("#B983FF"))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8"), col, 20, 3, 6, 14, 12))
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				_on_option_pressed(off)
		)
		row.add_child(card)
		UIAnimator.attach_card_hover(card, 1.03)
		card_nodes.append(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 7)
		cv.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_child(cv)

		var ic := Label.new()
		ic.text = String(off.get("icon", "🔮"))
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.add_theme_font_size_override("font_size", 36)
		cv.add_child(ic)

		var ttl := Label.new()
		ttl.text = String(off.get("title", ""))
		ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ttl.add_theme_font_size_override("font_size", 19)
		cv.add_child(ttl)

		var cost_pill := PanelContainer.new()
		cost_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF1F2"), Color("#FF7A6B"), 9, 1, 0, 8, 4))
		cv.add_child(cost_pill)
		var clbl := Label.new()
		clbl.text = String(off.get("cost_line", ""))
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clbl.add_theme_font_size_override("font_size", 12)
		clbl.add_theme_color_override("font_color", Color("#B8323F"))
		cost_pill.add_child(clbl)

		var rew_pill := PanelContainer.new()
		rew_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rew_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3"), Color("#64C987"), 9, 1, 0, 8, 4))
		cv.add_child(rew_pill)
		var rlbl := Label.new()
		rlbl.text = String(off.get("reward_line", ""))
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rlbl.add_theme_font_size_override("font_size", 12)
		rlbl.add_theme_color_override("font_color", Color("#2E8555"))
		rew_pill.add_child(rlbl)

		var dlbl := Label.new()
		dlbl.text = String(off.get("desc", ""))
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.custom_minimum_size = Vector2(0, 56)
		dlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dlbl.add_theme_font_size_override("font_size", 12)
		dlbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		cv.add_child(dlbl)

		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(sp)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(0, 42)
		pick_btn.text = I18n.t("[%d] 签订契约!", "[%d] Sign Pact!") % (idx + 1)
		UITheme.style_button(pick_btn, col, UITheme.TEXT_MAIN, 14)
		pick_btn.pressed.connect(func(): _on_option_pressed(off))
		cv.add_child(pick_btn)
		_pick_btns.append(pick_btn)

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(bot)

	var leave_btn := Button.new()
	leave_btn.custom_minimum_size = Vector2(280, 42)
	leave_btn.text = I18n.t("🚶 暂不祈愿，离开神龛 [ESC/B]", "🚶 Leave Shrine Safely [ESC/B]")
	UITheme.style_button(leave_btn, Color("#ECE5DC"), UITheme.TEXT_MAIN, 14)
	leave_btn.pressed.connect(_on_leave_pressed)
	bot.add_child(leave_btn)
	_leave_btn = leave_btn

	var n := _pick_btns.size()
	for i in range(n):
		var pb := _pick_btns[i]
		pb.focus_neighbor_left = _pick_btns[(i - 1 + n) % n].get_path()
		pb.focus_neighbor_right = _pick_btns[(i + 1) % n].get_path()
		pb.focus_neighbor_bottom = leave_btn.get_path()
		pb.focus_neighbor_top = leave_btn.get_path()
	if n > 0:
		leave_btn.focus_neighbor_top = _pick_btns[mini(1, n - 1)].get_path()
		leave_btn.focus_neighbor_bottom = _pick_btns[mini(1, n - 1)].get_path()
		leave_btn.focus_neighbor_left = _pick_btns[0].get_path()
		leave_btn.focus_neighbor_right = _pick_btns[n - 1].get_path()
		UITheme.wire_focus_ring(_get_focus_ring())
		UITheme.safe_grab_focus(_pick_btns[0])
		UITheme.defer_grab_focus(_pick_btns[0])
	else:
		UITheme.wire_focus_ring(_get_focus_ring())

	UIAnimator.stagger_in(card_nodes, 0.05)
