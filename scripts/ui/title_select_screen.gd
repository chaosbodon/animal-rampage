class_name TitleSelectScreen
extends Control

signal start_run_requested(animal_id: String, mode_id: String)
signal back_to_title_requested

var selected_id: String = "shiba"
var selected_mode: String = "normal"
var selected_loadout: String = "default"
var selected_ascension: int = 0
var selected_starter_buddy: String = ""
var _starter_buddy_manual: bool = false
var _preview: AnimalPreview = null
var _portrait_cards: Dictionary = {} # aid -> PanelContainer
var _starter_buddy_btns: Dictionary = {} # bid -> Button
var _starter_buddy_lbl: Label = null
var _boon_status_label: Label = null
var _mode_btns: Dictionary = {} # mid -> Button
var _mode_desc_label: Label = null
var _loadout_btns: Dictionary = {} # "default"/"alt" -> Button
var _asc_label: Label = null
var _asc_desc_label: Label = null
var _asc_prev_btn: Button = null
var _asc_next_btn: Button = null
var _bond_label: Label = null
var _bond_bar: ProgressBar = null
var _name_label: Label = null
var _role_label: Label = null
var _weapon_label: Label = null
var _rating_bars: Dictionary = {}
var _skill_label: Label = null
var _ult_label: Label = null
var _passive_label: Label = null
var _aim_toggle_btn: Button = null
var _back_btn: Button = null
var _pet_btn: Button = null
var _demo_btn: Button = null
var _launch_btn: Button = null
var _portrait_list: Array[PanelContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	selected_id = GameState.animal_id
	selected_mode = GameState.game_mode
	selected_ascension = SaveManager.selected_ascension if SaveManager != null else 0
	selected_loadout = SaveManager.get_hero_loadout(selected_id) if SaveManager != null else "default"
	selected_starter_buddy = GameState.preferred_starter_buddy if DataCatalog.BUDDIES.has(GameState.preferred_starter_buddy) else _default_buddy_for_hero(selected_id)
	_starter_buddy_manual = DataCatalog.BUDDIES.has(GameState.preferred_starter_buddy)
	_build_ui()
	_select_animal(selected_id, false)
	_select_mode(selected_mode, false)
	_refresh_ascension_ui()
	_refresh_starter_buddy_ui()
	_wire_focus_neighbors()
	_refresh_boon_status_ui()
	if SaveManager != null:
		SaveManager.save_updated.connect(_refresh_bond_ui)


func _exit_tree() -> void:
	if SaveManager != null and SaveManager.save_updated.is_connected(_refresh_bond_ui):
		SaveManager.save_updated.disconnect(_refresh_bond_ui)


func _is_tab_event(event: InputEvent) -> bool:
	if event.is_action("ui_focus_next") or event.is_action("ui_focus_prev"):
		return true
	return event is InputEventKey and GameState.get_event_key(event) == KEY_TAB


func _get_tab_ring() -> Array[Control]:
	var ring: Array[Control] = []
	var cands: Array[Control] = [_back_btn, _aim_toggle_btn, _pet_btn, _demo_btn]
	for bid in DataCatalog.BUDDY_IDS:
		if _starter_buddy_btns.has(bid):
			cands.append(_starter_buddy_btns[bid])
	for lid in ["default", "alt"]:
		if _loadout_btns.has(lid):
			cands.append(_loadout_btns[lid])
	if SaveManager != null:
		for mid in SaveManager.MODE_ORDER:
			if _mode_btns.has(mid):
				cands.append(_mode_btns[mid])
	cands.append(_asc_prev_btn)
	cands.append(_asc_next_btn)
	cands.append(_launch_btn)
	for c in cands:
		if is_instance_valid(c) and c.focus_mode != Control.FOCUS_NONE:
			if c is BaseButton and (c as BaseButton).disabled:
				continue
			ring.append(c)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	if UITheme.handle_tab_ring_input(self, event, _get_tab_ring()):
		return
	var vp := get_viewport()
	if not _is_tab_event(event) and event.is_action_pressed("toggle_aim"):
		_toggle_aim()
		if vp != null:
			vp.set_input_as_handled()
		return
	var fo := vp.gui_get_focus_owner() if vp != null else null
	if fo == _launch_btn:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var k := GameState.get_event_key(event)
			if k == KEY_LEFT or k == KEY_RIGHT:
				var cur_idx := DataCatalog.ANIMAL_ORDER.find(selected_id)
				var step := -1 if k == KEY_LEFT else 1
				_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx + step + DataCatalog.ANIMAL_ORDER.size()) % DataCatalog.ANIMAL_ORDER.size()], true)
				if vp != null:
					vp.set_input_as_handled()
		elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			var bidx := (event as InputEventJoypadButton).button_index
			if bidx == JOY_BUTTON_DPAD_LEFT or bidx == JOY_BUTTON_DPAD_RIGHT:
				var cur_idx := DataCatalog.ANIMAL_ORDER.find(selected_id)
				var step := -1 if bidx == JOY_BUTTON_DPAD_LEFT else 1
				_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx + step + DataCatalog.ANIMAL_ORDER.size()) % DataCatalog.ANIMAL_ORDER.size()], true)
				if vp != null:
					vp.set_input_as_handled()


func _shortcut_input(event: InputEvent) -> void:
	if visible and is_visible_in_tree() and not _is_tab_event(event) and event.is_action_pressed("toggle_aim"):
		_toggle_aim()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_tab_event(event) and event.is_action_pressed("toggle_aim"):
		_toggle_aim()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_game") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		AudioSynth.play("ui_click")
		back_to_title_requested.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		var cur_idx := DataCatalog.ANIMAL_ORDER.find(selected_id)
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx - 1 + DataCatalog.ANIMAL_ORDER.size()) % DataCatalog.ANIMAL_ORDER.size()], true)
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx + 1) % DataCatalog.ANIMAL_ORDER.size()], true)
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_DPAD_LEFT:
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo == null or fo == _launch_btn:
				_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx - 1 + DataCatalog.ANIMAL_ORDER.size()) % DataCatalog.ANIMAL_ORDER.size()], true)
				get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_DPAD_RIGHT:
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo == null or fo == _launch_btn:
				_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx + 1) % DataCatalog.ANIMAL_ORDER.size()], true)
				get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_A and not event.is_echo():
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo == null or fo == _launch_btn:
				AudioSynth.play("buy", -4.0)
				GameState.preferred_starter_buddy = selected_starter_buddy
				start_run_requested.emit(selected_id, selected_mode)
				get_viewport().set_input_as_handled()
			elif fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
				(fo as BaseButton).pressed.emit()
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := GameState.get_event_key(event)
		var cur_idx := DataCatalog.ANIMAL_ORDER.find(selected_id)
		if k == KEY_ESCAPE:
			AudioSynth.play("ui_click")
			back_to_title_requested.emit()
			get_viewport().set_input_as_handled()
		elif k == KEY_LEFT or k == KEY_RIGHT:
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo == null or fo == _launch_btn:
				var step := -1 if k == KEY_LEFT else 1
				_select_animal(DataCatalog.ANIMAL_ORDER[(cur_idx + step + DataCatalog.ANIMAL_ORDER.size()) % DataCatalog.ANIMAL_ORDER.size()], true)
				get_viewport().set_input_as_handled()
		elif k >= KEY_1 and k <= KEY_4:
			var idx := k - KEY_1
			if idx < DataCatalog.ANIMAL_ORDER.size():
				_select_animal(DataCatalog.ANIMAL_ORDER[idx], true)
				get_viewport().set_input_as_handled()
		elif k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo == null or not is_ancestor_of(fo):
				UITheme.safe_grab_focus(_launch_btn)
			else:
				var side := -1
				match k:
					KEY_W: side = SIDE_TOP
					KEY_S: side = SIDE_BOTTOM
					KEY_A: side = SIDE_LEFT
					KEY_D: side = SIDE_RIGHT
				if side >= 0:
					var nxt := fo.find_valid_focus_neighbor(side as Side)
					UITheme.safe_grab_focus(nxt)
			get_viewport().set_input_as_handled()
		elif k == KEY_ENTER or k == KEY_KP_ENTER:
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo == null or fo == _launch_btn:
				AudioSynth.play("buy", -4.0)
				GameState.preferred_starter_buddy = selected_starter_buddy
				start_run_requested.emit(selected_id, selected_mode)
				get_viewport().set_input_as_handled()


func _toggle_aim() -> void:
	AudioSynth.play("ui_click")
	GameState.manual_aim = not GameState.manual_aim
	if SaveManager != null:
		SaveManager.set_setting("default_manual_aim", GameState.manual_aim)
	var k := GameState.get_action_key_label("toggle_aim")
	_aim_toggle_btn.text = (I18n.t("🎯 手动瞄准 [%s]", "🎯 Manual Aim [%s]") % k) if GameState.manual_aim else (I18n.t("🎯 自动瞄准 [%s]", "🎯 Auto Aim [%s]") % k)
	UITheme.style_button(_aim_toggle_btn, UITheme.SKY if GameState.manual_aim else UITheme.MINT, UITheme.TEXT_MAIN, 14)


func _draw() -> void:
	var bg := ArtAssets.get_tex("bg_title")
	if bg != null:
		draw_texture_rect(bg, Rect2(Vector2.ZERO, size), false)
		# Soft warm cream veil so cards pop with crisp readability
		draw_rect(Rect2(Vector2.ZERO, size), Color("#FFF7EA", 0.72))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#FFF6E9"))


func _build_ui() -> void:
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 16)
	outer.add_theme_constant_override("margin_right", 16)
	outer.add_theme_constant_override("margin_top", 8)
	outer.add_theme_constant_override("margin_bottom", 8)
	add_child(outer)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 7)
	outer.add_child(main_v)

	# --- HEADER ---
	var header_h := HBoxContainer.new()
	header_h.add_theme_constant_override("separation", 12)
	main_v.add_child(header_h)

	var back_btn := Button.new()
	back_btn.text = I18n.t("← 返回主菜单", "← Main Menu")
	UITheme.style_button(back_btn, Color("#FFFDF8", 0.95), UITheme.TEXT_MAIN, 14)
	back_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		back_to_title_requested.emit()
	)
	header_h.add_child(back_btn)
	_back_btn = back_btn

	var title := Label.new()
	title.text = I18n.t("🐾 选择你的暴走主角", "🐾 Choose Your Rampage Hero")
	UITheme.style_display_label(title, 25, UITheme.TEXT_MAIN, 3, Color("#FFFDF8"))
	header_h.add_child(title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_h.add_child(sp)

	var aim_k := GameState.get_action_key_label("toggle_aim")
	_aim_toggle_btn = Button.new()
	_aim_toggle_btn.text = (I18n.t("🎯 手动瞄准 [%s]", "🎯 Manual Aim [%s]") % aim_k) if GameState.manual_aim else (I18n.t("🎯 自动瞄准 [%s]", "🎯 Auto Aim [%s]") % aim_k)
	UITheme.style_button(_aim_toggle_btn, UITheme.SKY if GameState.manual_aim else UITheme.MINT, UITheme.TEXT_MAIN, 14)
	_aim_toggle_btn.pressed.connect(_toggle_aim)
	header_h.add_child(_aim_toggle_btn)

	# --- ROW 1: 4 Illustrated Animal Portrait Selector Cards ---
	var roster_h := HBoxContainer.new()
	roster_h.add_theme_constant_override("separation", 8)
	main_v.add_child(roster_h)

	for aid in DataCatalog.ANIMAL_ORDER:
		var adata: Dictionary = DataCatalog.ANIMALS[aid]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 74)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				_select_animal(aid, true)
		)
		UIAnimator.attach_card_hover(card, 1.04)
		_portrait_cards[aid] = card
		_portrait_list.append(card)
		roster_h.add_child(card)

		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 6)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(ch)

		var tex_rect := TextureRect.new()
		tex_rect.texture = ArtAssets.get_hero_tex(aid)
		tex_rect.custom_minimum_size = Vector2(56, 56)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(tex_rect)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(cv)

		var cleared_arr: Array = SaveManager.records.get("cleared_animals", []) if SaveManager != null else []
		var cn := Label.new()
		cn.text = ("👑 " if (aid in cleared_arr) else "") + I18n.tx(String(adata["name"]))
		cn.clip_text = true
		cn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cn.add_theme_font_size_override("font_size", 15)
		cv.add_child(cn)

		var cr := Label.new()
		cr.text = "✨ " + I18n.tx(String(adata["role"]))
		cr.clip_text = true
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cr.add_theme_font_size_override("font_size", 11)
		cr.add_theme_color_override("font_color", UITheme.PINK_DARK)
		cv.add_child(cr)

		var cs := Label.new()
		cs.text = "%s %s" % [adata["skill_icon"], I18n.tx(String(adata["skill_name"]))]
		cs.clip_text = true
		cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cs.add_theme_font_size_override("font_size", 11)
		cs.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		cv.add_child(cs)

	# --- ROW 2: Spacious 2-Column Showcase (Left Petting + Demo Stage, Right Skill & Stat Sheet) ---
	var body_h := HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 18)
	main_v.add_child(body_h)

	# Left Interactive Petting & Skill-Demo Stage
	var stage_panel := PanelContainer.new()
	stage_panel.custom_minimum_size = Vector2(260, 0)
	stage_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.95), UITheme.OUTLINE, 24, 3, 6, 18, 16))
	body_h.add_child(stage_panel)

	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 6)
	stage_panel.add_child(sv)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 22)
	sv.add_child(_name_label)

	_role_label = Label.new()
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_role_label.add_theme_font_size_override("font_size", 13)
	_role_label.add_theme_color_override("font_color", UITheme.PINK_DARK)
	sv.add_child(_role_label)

	_preview = AnimalPreview.new()
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.custom_minimum_size = Vector2(240, 145)
	_preview.preview_scale = 2.0
	sv.add_child(_preview)

	# Hero Bond / Affection Level Pill!
	var bond_box := VBoxContainer.new()
	bond_box.add_theme_constant_override("separation", 4)
	sv.add_child(bond_box)
	_bond_label = Label.new()
	_bond_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bond_label.add_theme_font_size_override("font_size", 13)
	_bond_label.add_theme_color_override("font_color", UITheme.PINK_DARK)
	bond_box.add_child(_bond_label)
	_bond_bar = ProgressBar.new()
	_bond_bar.custom_minimum_size = Vector2(0, 10)
	_bond_bar.show_percentage = false
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = UITheme.PINK
	bfill.set_corner_radius_all(5)
	_bond_bar.add_theme_stylebox_override("fill", bfill)
	bond_box.add_child(_bond_bar)

	var demo_row := HBoxContainer.new()
	demo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	demo_row.add_theme_constant_override("separation", 10)
	sv.add_child(demo_row)

	var pet_btn := Button.new()
	pet_btn.text = I18n.t("💕 摸摸头", "💕 Headpat")
	UITheme.style_button(pet_btn, UITheme.PINK, UITheme.TEXT_MAIN, 14)
	pet_btn.pressed.connect(func(): _preview.trigger_pet())
	demo_row.add_child(pet_btn)
	_pet_btn = pet_btn

	var demo_btn := Button.new()
	demo_btn.text = I18n.t("✨ 试放技能特效!", "✨ Demo Skill!")
	UITheme.style_button(demo_btn, UITheme.SKY, UITheme.TEXT_MAIN, 14)
	demo_btn.pressed.connect(func(): _preview.trigger_skill_demo())
	demo_row.add_child(demo_btn)
	_demo_btn = demo_btn

	_starter_buddy_lbl = Label.new()
	_starter_buddy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_starter_buddy_lbl.add_theme_font_size_override("font_size", 12)
	_starter_buddy_lbl.add_theme_color_override("font_color", UITheme.OUTLINE)
	sv.add_child(_starter_buddy_lbl)

	var sb_row := HBoxContainer.new()
	sb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sb_row.add_theme_constant_override("separation", 5)
	sv.add_child(sb_row)
	for bid in DataCatalog.BUDDY_IDS:
		var bd: Dictionary = DataCatalog.BUDDIES[bid]
		var sbb := Button.new()
		sbb.custom_minimum_size = Vector2(44, 28)
		sbb.text = String(bd["icon"])
		sbb.tooltip_text = "%s (%s)" % [I18n.tx(bd["name"]), I18n.tx(bd["role"])]
		sbb.pressed.connect(_select_starter_buddy.bind(bid))
		_starter_buddy_btns[bid] = sbb
		sb_row.add_child(sbb)

	_boon_status_label = Label.new()
	_boon_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boon_status_label.clip_text = true
	_boon_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boon_status_label.custom_minimum_size = Vector2(0, 18)
	_boon_status_label.add_theme_font_size_override("font_size", 11)
	_boon_status_label.add_theme_color_override("font_color", Color("#C46A00"))
	sv.add_child(_boon_status_label)

	# Right Detail Card (Compact 720p-safe layout: Visual Stat Bars + Loadout + 3 Skill Cards + Mode/Ascension + Launch CTA)
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.95), UITheme.OUTLINE, 22, 3, 6, 18, 10))
	body_h.add_child(detail_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4 if I18n.is_en() else 5)
	detail_panel.add_child(dv)

	# Visual Attribute Rating Grid
	var rat_grid := GridContainer.new()
	rat_grid.columns = 2
	rat_grid.add_theme_constant_override("h_separation", 16)
	rat_grid.add_theme_constant_override("v_separation", 5)
	dv.add_child(rat_grid)

	for pair in [
		["hp", I18n.t("❤️ 软糯耐打", "❤️ Health"), UITheme.PINK],
		["spd", I18n.t("🐾 脚底抹油", "🐾 Speed"), UITheme.MINT],
		["pwr", I18n.t("💥 暴走火力", "💥 Power"), UITheme.BUTTER],
		["ctl", I18n.t("🌀 控场互动", "🌀 Control"), UITheme.SKY],
	]:
		var rh := HBoxContainer.new()
		rh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_theme_constant_override("separation", 8)
		rat_grid.add_child(rh)
		var rl := Label.new()
		rl.text = pair[1]
		rl.custom_minimum_size = Vector2(96, 0)
		rl.add_theme_font_size_override("font_size", 14)
		rh.add_child(rl)
		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 5.0
		pb.custom_minimum_size = Vector2(110, 14)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = pair[2]
		fill.set_corner_radius_all(6)
		pb.add_theme_stylebox_override("fill", fill)
		rh.add_child(pb)
		_rating_bars[pair[0]] = pb

	# Combat Loadout Selector (Default vs Unlockable 2nd Style -> 8 Total Hero Styles!)
	var loadout_row := HBoxContainer.new()
	loadout_row.add_theme_constant_override("separation", 10)
	dv.add_child(loadout_row)
	for lid in ["default", "alt"]:
		var lb := Button.new()
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.custom_minimum_size = Vector2(0, 34)
		lb.clip_text = true
		lb.pressed.connect(_select_loadout.bind(lid, true))
		_loadout_btns[lid] = lb
		loadout_row.add_child(lb)

	_weapon_label = Label.new()
	_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapon_label.custom_minimum_size = Vector2(360, 0)
	_weapon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_label.add_theme_font_size_override("font_size", 12 if I18n.is_en() else 13)
	_weapon_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	dv.add_child(_weapon_label)

	# 3 Clean Skill Cards
	_skill_label = _make_skill_box(dv, Color("#EAF6FF"), UITheme.SKY_DARK)
	_ult_label = _make_skill_box(dv, Color("#FFF0F4"), UITheme.PINK_DARK)
	_passive_label = _make_skill_box(dv, Color("#EEFBF3"), UITheme.MINT_DARK)

	var sp_bot := Control.new()
	sp_bot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(sp_bot)

	# 3-Mode Persistent Gameplay Selector (Normal / Hard / Endless)!
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	dv.add_child(mode_row)
	for mid in SaveManager.MODE_ORDER:
		var md: Dictionary = SaveManager.GAME_MODES[mid]
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 34)
		mb.clip_text = true
		mb.text = "%s %s (%s)" % [md["icon"], I18n.tx(md["name"]), I18n.tx(md["tag"])]
		mb.add_theme_font_size_override("font_size", 13)
		mb.pressed.connect(_select_mode.bind(mid, true))
		_mode_btns[mid] = mb
		mode_row.add_child(mb)

	_mode_desc_label = Label.new()
	_mode_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_desc_label.clip_text = true
	_mode_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_desc_label.add_theme_font_size_override("font_size", 12)
	_mode_desc_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	dv.add_child(_mode_desc_label)

	# 5-Level Ascension ("城市喧嚣度 0-5") Selector Bar!
	var asc_row := HBoxContainer.new()
	asc_row.add_theme_constant_override("separation", 8)
	asc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_child(asc_row)

	_asc_prev_btn = Button.new()
	_asc_prev_btn.text = "◀"
	_asc_prev_btn.custom_minimum_size = Vector2(36, 30)
	UITheme.style_button(_asc_prev_btn, Color("#F3ECE2"), UITheme.TEXT_MAIN, 13)
	_asc_prev_btn.pressed.connect(func(): _change_ascension(-1))
	asc_row.add_child(_asc_prev_btn)

	_asc_label = Label.new()
	_asc_label.custom_minimum_size = Vector2(165, 0)
	_asc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_asc_label.add_theme_font_size_override("font_size", 13)
	asc_row.add_child(_asc_label)

	_asc_next_btn = Button.new()
	_asc_next_btn.text = "▶"
	_asc_next_btn.custom_minimum_size = Vector2(36, 30)
	UITheme.style_button(_asc_next_btn, Color("#F3ECE2"), UITheme.TEXT_MAIN, 13)
	_asc_next_btn.pressed.connect(func(): _change_ascension(1))
	asc_row.add_child(_asc_next_btn)

	_asc_desc_label = Label.new()
	_asc_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asc_desc_label.clip_text = true
	_asc_desc_label.add_theme_font_size_override("font_size", 12)
	_asc_desc_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	asc_row.add_child(_asc_desc_label)

	var launch_btn := Button.new()
	launch_btn.custom_minimum_size = Vector2(0, 42)
	launch_btn.text = I18n.t("🚀 [Enter] 就选它！出发毛绒大暴走！", "🚀 [Enter] Let's Go! Start Animal Rampage!")
	launch_btn.add_theme_font_size_override("font_size", 19)
	UITheme.style_button(launch_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 18)
	launch_btn.pressed.connect(func():
		AudioSynth.play("buy", -4.0)
		GameState.preferred_starter_buddy = selected_starter_buddy
		start_run_requested.emit(selected_id, selected_mode)
	)
	dv.add_child(launch_btn)
	_launch_btn = launch_btn
	_wire_focus_neighbors()
	UITheme.defer_grab_focus(_launch_btn)


func _make_skill_box(parent: VBoxContainer, bg: Color, border: Color) -> Label:
	var pc := PanelContainer.new()
	pc.focus_mode = Control.FOCUS_NONE
	pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg, border, 13, 2, 0, 12, 4))
	parent.add_child(pc)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.custom_minimum_size = Vector2(420, 0)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 11 if I18n.is_en() else 13)
	pc.add_child(lbl)
	return lbl


func _wire_focus_neighbors() -> void:
	if _back_btn == null or _launch_btn == null or _portrait_list.is_empty():
		return
	var p_back := _back_btn.get_path()
	var p_aim := _aim_toggle_btn.get_path()
	var p_pet := _pet_btn.get_path()
	var p_demo := _demo_btn.get_path()
	var p_launch := _launch_btn.get_path()

	var l_def: Button = _loadout_btns.get("default", null)
	var l_alt: Button = _loadout_btns.get("alt", null)
	var l_alt_enabled := (l_alt != null and not l_alt.disabled)
	for pc in _portrait_list:
		pc.focus_mode = Control.FOCUS_NONE

	_back_btn.focus_neighbor_left = p_aim
	_back_btn.focus_neighbor_right = p_aim
	_back_btn.focus_neighbor_bottom = p_pet
	_back_btn.focus_neighbor_top = p_launch

	_aim_toggle_btn.focus_neighbor_left = p_back
	_aim_toggle_btn.focus_neighbor_right = p_back
	_aim_toggle_btn.focus_neighbor_bottom = l_alt.get_path() if l_alt_enabled else (l_def.get_path() if l_def != null else p_demo)
	_aim_toggle_btn.focus_neighbor_top = p_launch

	var sb_arr: Array[Button] = []
	for bid in DataCatalog.BUDDY_IDS:
		if _starter_buddy_btns.has(bid):
			sb_arr.append(_starter_buddy_btns[bid])

	_pet_btn.focus_neighbor_top = p_back
	_pet_btn.focus_neighbor_left = l_alt.get_path() if l_alt_enabled else (l_def.get_path() if l_def != null else p_demo)
	_pet_btn.focus_neighbor_right = p_demo
	_pet_btn.focus_neighbor_bottom = sb_arr[0].get_path() if sb_arr.size() > 0 else p_launch

	_demo_btn.focus_neighbor_top = p_back
	_demo_btn.focus_neighbor_left = p_pet
	_demo_btn.focus_neighbor_right = l_def.get_path() if l_def != null else p_pet
	_demo_btn.focus_neighbor_bottom = sb_arr[sb_arr.size() - 1].get_path() if sb_arr.size() > 0 else p_launch

	for si in range(sb_arr.size()):
		var sb := sb_arr[si]
		sb.focus_neighbor_left = sb_arr[si - 1].get_path() if si > 0 else _mode_btns["endless"].get_path()
		sb.focus_neighbor_right = sb_arr[si + 1].get_path() if si + 1 < sb_arr.size() else _mode_btns["normal"].get_path()
		sb.focus_neighbor_top = p_pet if si < sb_arr.size() / 2 else p_demo
		sb.focus_neighbor_bottom = p_launch

	if l_def != null:
		l_def.focus_neighbor_left = p_demo
		l_def.focus_neighbor_right = l_alt.get_path() if l_alt_enabled else p_pet
		l_def.focus_neighbor_top = p_aim
		l_def.focus_neighbor_bottom = _mode_btns["normal"].get_path()
	if l_alt_enabled:
		l_alt.focus_neighbor_left = l_def.get_path() if l_def != null else p_demo
		l_alt.focus_neighbor_right = p_pet
		l_alt.focus_neighbor_top = p_aim
		l_alt.focus_neighbor_bottom = _mode_btns["endless"].get_path()
	elif l_alt != null:
		l_alt.focus_neighbor_left = NodePath("")
		l_alt.focus_neighbor_right = NodePath("")
		l_alt.focus_neighbor_top = NodePath("")
		l_alt.focus_neighbor_bottom = NodePath("")
		l_alt.focus_next = NodePath("")
		l_alt.focus_previous = NodePath("")

	var m_arr: Array[Button] = []
	for mid in SaveManager.MODE_ORDER:
		if _mode_btns.has(mid):
			m_arr.append(_mode_btns[mid])
	for mi in range(m_arr.size()):
		var mb := m_arr[mi]
		mb.focus_neighbor_left = m_arr[mi - 1].get_path() if mi > 0 else (sb_arr[sb_arr.size() - 1].get_path() if sb_arr.size() > 0 else p_demo)
		mb.focus_neighbor_right = m_arr[(mi + 1) % m_arr.size()].get_path()
		mb.focus_neighbor_top = l_def.get_path() if (mi == 0 and l_def != null) else (l_alt.get_path() if l_alt_enabled else (l_def.get_path() if l_def != null else p_aim))
		mb.focus_neighbor_bottom = _asc_prev_btn.get_path() if (mi == 0 and not _asc_prev_btn.disabled) else (_asc_next_btn.get_path() if not _asc_next_btn.disabled else p_launch)

	var left_from_asc := sb_arr[sb_arr.size() - 1].get_path() if sb_arr.size() > 0 else p_demo
	var right_from_asc := m_arr[m_arr.size() - 1].get_path() if m_arr.size() > 0 else p_launch
	if _asc_prev_btn.disabled:
		_asc_prev_btn.focus_neighbor_left = NodePath("")
		_asc_prev_btn.focus_neighbor_right = NodePath("")
		_asc_prev_btn.focus_neighbor_top = NodePath("")
		_asc_prev_btn.focus_neighbor_bottom = NodePath("")
		_asc_prev_btn.focus_next = NodePath("")
		_asc_prev_btn.focus_previous = NodePath("")
	else:
		_asc_prev_btn.focus_neighbor_left = left_from_asc
		_asc_prev_btn.focus_neighbor_right = _asc_next_btn.get_path() if not _asc_next_btn.disabled else right_from_asc
		_asc_prev_btn.focus_neighbor_top = _mode_btns["normal"].get_path()
		_asc_prev_btn.focus_neighbor_bottom = p_launch

	if _asc_next_btn.disabled:
		_asc_next_btn.focus_neighbor_left = NodePath("")
		_asc_next_btn.focus_neighbor_right = NodePath("")
		_asc_next_btn.focus_neighbor_top = NodePath("")
		_asc_next_btn.focus_neighbor_bottom = NodePath("")
		_asc_next_btn.focus_next = NodePath("")
		_asc_next_btn.focus_previous = NodePath("")
	else:
		_asc_next_btn.focus_neighbor_left = _asc_prev_btn.get_path() if not _asc_prev_btn.disabled else left_from_asc
		_asc_next_btn.focus_neighbor_right = _asc_prev_btn.get_path() if not _asc_prev_btn.disabled else right_from_asc
		_asc_next_btn.focus_neighbor_top = _mode_btns["hard"].get_path()
		_asc_next_btn.focus_neighbor_bottom = p_launch

	_launch_btn.focus_neighbor_left = sb_arr[sb_arr.size() - 1].get_path() if sb_arr.size() > 0 else p_demo
	_launch_btn.focus_neighbor_right = _asc_next_btn.get_path() if not _asc_next_btn.disabled else _mode_btns["endless"].get_path()
	_launch_btn.focus_neighbor_top = _asc_next_btn.get_path() if not _asc_next_btn.disabled else (_asc_prev_btn.get_path() if not _asc_prev_btn.disabled else _mode_btns["normal"].get_path())
	_launch_btn.focus_neighbor_bottom = p_back

	UITheme.wire_focus_ring(_get_tab_ring())


func _refresh_portrait_styles() -> void:
	for k in _portrait_cards.keys():
		var card: PanelContainer = _portrait_cards[k]
		var a: Dictionary = DataCatalog.ANIMALS[k]
		var has_foc := card.has_focus()
		if k == selected_id:
			var bcol := Color("#FF6B35") if has_foc else Color(a["accent"])
			card.add_theme_stylebox_override("panel", UITheme.make_panel_style(a["bg_tint"], bcol, 18, 4, 6, 8, 8))
		else:
			var bcol := Color("#FF6B35") if has_foc else UITheme.OUTLINE_SOFT
			card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.90), bcol, 18, 3 if has_foc else 2, 2, 8, 8))


func _select_animal(aid: String, play_sound: bool = true) -> void:
	selected_id = aid
	if play_sound:
		AudioSynth.play("ui_click", -5.0)
	_preview.set_animal(aid)

	_refresh_portrait_styles()
	if play_sound and _portrait_cards.has(aid):
		UIAnimator.punch(_portrait_cards[aid], 1.07, 0.22)

	var a: Dictionary = DataCatalog.ANIMALS[aid]
	var bs: Dictionary = a["base_stats"]
	var rats: Dictionary = a["ratings"]

	_name_label.text = I18n.tx(a["name"])
	_role_label.text = I18n.t("✨ 流派特色：%s", "✨ Style: %s") % I18n.tx(a["role"])
	_weapon_label.text = I18n.t("⚔️ 本体招牌普攻 · %s：%s", "⚔️ Primary · %s: %s") % [I18n.tx(a["primary_name"]), I18n.tx(a["primary_desc"])]
	for rk in _rating_bars.keys():
		var pb: ProgressBar = _rating_bars[rk]
		var tgt := float(rats.get(rk, 3))
		if play_sound and pb.is_inside_tree():
			var tw := pb.create_tween()
			tw.tween_property(pb, "value", tgt, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			pb.value = tgt

	var cd_mult := float(bs["skill_cd_mult"])
	if SaveManager != null:
		cd_mult = clampf(cd_mult + float(SaveManager.get_meta_bonuses(aid).get("skill_cd_mult", 0.0)), 0.48, 1.3)
	_skill_label.text = I18n.t(
		"%s [%s] 专属主动技 · %s（冷却 %.1f秒）\n%s",
		"%s [%s] Active Skill · %s (CD %.1fs)\n%s"
	) % [
		a["skill_icon"], GameState.get_action_key_label("active_skill"), I18n.tx(a["skill_name"]), float(a["skill_cd"]) * cd_mult, I18n.tx(a["skill_desc"])
	]
	_ult_label.text = I18n.t(
		"%s [%s] 专属暴走大招 · %s\n%s",
		"%s [%s] Rampage Ult · %s\n%s"
	) % [a["ult_icon"], GameState.get_action_key_label("ultimate_skill"), I18n.tx(a["ult_name"]), I18n.tx(a["ult_desc"])]
	_passive_label.text = I18n.t("🌟 萌宠专属被动\n%s", "🌟 Hero Passive\n%s") % I18n.tx(a["passive_desc"])
	selected_loadout = SaveManager.get_hero_loadout(aid) if SaveManager != null else "default"
	if not _starter_buddy_manual:
		selected_starter_buddy = _default_buddy_for_hero(aid)
	_refresh_loadout_ui()
	_refresh_bond_ui()
	_refresh_starter_buddy_ui()
	_wire_focus_neighbors()
	_refresh_boon_status_ui()


func _select_loadout(lid: String, play_sound: bool = true) -> void:
	var unlocked := SaveManager.is_alt_loadout_unlocked(selected_id) if SaveManager != null else false
	if lid == "alt" and not unlocked:
		AudioSynth.play("ui_click", -8.0, 0.72)
		return
	selected_loadout = lid
	if SaveManager != null:
		SaveManager.set_hero_loadout(selected_id, lid)
	if play_sound:
		AudioSynth.play("ui_click", -5.0, 1.18)
	_refresh_loadout_ui()


func _refresh_loadout_ui() -> void:
	var hmap: Dictionary = DataCatalog.HERO_LOADOUTS.get(selected_id, {})
	var unlocked := SaveManager.is_alt_loadout_unlocked(selected_id) if SaveManager != null else false
	for lid in ["default", "alt"]:
		var btn: Button = _loadout_btns.get(lid, null)
		if btn == null:
			continue
		var ld: Dictionary = hmap.get(lid, {})
		var active: bool = (selected_loadout == String(lid))
		if lid == "alt" and not unlocked:
			btn.disabled = true
			btn.text = I18n.t("🔒 %s (亲密Lv.2 或 通关解锁)", "🔒 %s (Bond Lv.2 or Clear)") % I18n.tx(String(ld.get("name", "第二流派")))
			UITheme.style_button(btn, Color("#ECE5DC"), UITheme.TEXT_MUTED, 12)
		else:
			btn.disabled = false
			btn.text = "%s %s%s" % [ld.get("icon", "⚔️"), I18n.tx(String(ld.get("name", ""))), " ✓" if active else ""]
			UITheme.style_button(btn, UITheme.BUTTER if active else Color("#F5ECE0"), UITheme.TEXT_MAIN if active else UITheme.TEXT_MUTED, 12)
	_wire_focus_neighbors()
	var alt_btn: Button = _loadout_btns.get("alt", null)
	var def_btn: Button = _loadout_btns.get("default", null)
	if alt_btn != null and alt_btn.disabled and alt_btn.has_focus():
		if def_btn != null and not def_btn.disabled:
			UITheme.safe_grab_focus(def_btn)
		else:
			UITheme.safe_grab_focus(_launch_btn)
	var cur_ld: Dictionary = hmap.get(selected_loadout, hmap.get("default", {}))
	var a: Dictionary = DataCatalog.ANIMALS[selected_id]
	if selected_loadout == "alt":
		_weapon_label.text = "%s %s: %s" % [cur_ld.get("icon", "✨"), I18n.tx(String(cur_ld.get("name", ""))), I18n.tx(String(cur_ld.get("desc", "")))]
	else:
		_weapon_label.text = I18n.t("⚔️ 本体招牌普攻 · %s：%s", "⚔️ Primary · %s: %s") % [I18n.tx(a["primary_name"]), I18n.tx(a["primary_desc"])]


func _change_ascension(delta_lv: int) -> void:
	var max_lv := SaveManager.max_ascension_unlocked if SaveManager != null else 0
	var next_lv := clampi(selected_ascension + delta_lv, 0, max_lv)
	if next_lv == selected_ascension:
		AudioSynth.play("ui_click", -9.0, 0.75)
		return
	selected_ascension = next_lv
	if SaveManager != null:
		SaveManager.set_selected_ascension(selected_ascension)
	AudioSynth.play("ui_click", -5.0, 1.0 + float(selected_ascension) * 0.06)
	_refresh_ascension_ui()


func _refresh_ascension_ui() -> void:
	if _asc_label == null:
		return
	var max_lv := SaveManager.max_ascension_unlocked if SaveManager != null else 0
	var ad: Dictionary = DataCatalog.ASCENSION_LEVELS[clampi(selected_ascension, 0, DataCatalog.ASCENSION_LEVELS.size() - 1)]
	_asc_label.text = I18n.t("%s 喧嚣度 %s (已解锁 Lv.%d)", "%s %s (Max Lv.%d)") % [ad["icon"], I18n.tx(ad["name"]), max_lv]
	_asc_label.add_theme_color_override("font_color", UITheme.PINK_DARK if selected_ascension >= 3 else UITheme.OUTLINE)
	_asc_desc_label.text = I18n.tx(String(ad["desc"]))
	_asc_prev_btn.disabled = selected_ascension <= 0
	_asc_next_btn.disabled = selected_ascension >= max_lv
	_wire_focus_neighbors()
	if _asc_prev_btn.has_focus() and _asc_prev_btn.disabled:
		if not _asc_next_btn.disabled:
			UITheme.safe_grab_focus(_asc_next_btn)
		else:
			UITheme.safe_grab_focus(_launch_btn)
	elif _asc_next_btn.has_focus() and _asc_next_btn.disabled:
		if not _asc_prev_btn.disabled:
			UITheme.safe_grab_focus(_asc_prev_btn)
		else:
			UITheme.safe_grab_focus(_launch_btn)


func _refresh_bond_ui() -> void:
	if _bond_label == null or _bond_bar == null or SaveManager == null:
		return
	var bp := SaveManager.get_hero_bond_progress(selected_id)
	var lv := int(bp["level"])
	var bonus_extra := maxi(0, lv - 1)
	if bool(bp["maxed"]):
		_bond_label.text = I18n.t(
			"💕 亲密度 Lv.%d (MAX!) · 生命+%d / 攻速+%d%% / 冷却-%d%%",
			"💕 Bond Lv.%d (MAX!) · HP+%d / SPD+%d%% / CD-%d%%"
		) % [lv, bonus_extra * 8, bonus_extra * 4, bonus_extra * 4]
		_bond_bar.max_value = 1.0
		_bond_bar.value = 1.0
	else:
		_bond_label.text = I18n.t(
			"💕 亲密度 Lv.%d (%d/%d) · 摸摸头或出战可提升！",
			"💕 Bond Lv.%d (%d/%d) · Pet or play runs to level up!"
		) % [lv, int(bp["cur"]), int(bp["need"])]
		_bond_bar.max_value = float(bp["need"])
		_bond_bar.value = float(bp["cur"])


func _select_mode(mid: String, play_sound: bool = true) -> void:
	selected_mode = mid
	if play_sound:
		AudioSynth.play("ui_click", -5.0, 1.1)
	for k in _mode_btns.keys():
		var btn: Button = _mode_btns[k]
		var md: Dictionary = SaveManager.GAME_MODES[k]
		if k == mid:
			UITheme.style_button(btn, md["color"], UITheme.TEXT_MAIN, 12)
			if play_sound:
				UIAnimator.punch(btn, 1.08, 0.20)
		else:
			UITheme.style_button(btn, Color("#F3ECE2"), UITheme.TEXT_MUTED, 12)
	var cur_md: Dictionary = SaveManager.GAME_MODES.get(mid, SaveManager.GAME_MODES["normal"])
	_mode_desc_label.text = "%s %s" % [cur_md["icon"], I18n.tx(cur_md["desc"])]
	_wire_focus_neighbors()


static func _default_buddy_for_hero(aid: String) -> String:
	match aid:
		"shiba": return "hedgehog"
		"cat": return "fox"
		"hamster": return "bunny"
		_: return "frog"


func _select_starter_buddy(bid: String) -> void:
	selected_starter_buddy = bid
	_starter_buddy_manual = true
	GameState.preferred_starter_buddy = bid
	AudioSynth.play("ui_click", -5.0, 1.12)
	_refresh_starter_buddy_ui()
	_wire_focus_neighbors()


func _refresh_starter_buddy_ui() -> void:
	if _starter_buddy_lbl != null and DataCatalog.BUDDIES.has(selected_starter_buddy):
		var bd: Dictionary = DataCatalog.BUDDIES[selected_starter_buddy]
		var ba := String(DataCatalog.BUDDY_ARCHETYPE.get(selected_starter_buddy, ""))
		var bad: Dictionary = DataCatalog.BD_ARCHETYPES.get(ba, {})
		_starter_buddy_lbl.text = I18n.t("🐾 首发小伙伴：%s %s (%s%s)", "🐾 Starter Buddy: %s %s (%s%s)") % [bd["icon"], I18n.tx(bd["name"]), bad.get("icon", ""), I18n.tx(String(bad.get("short", "")))]
	for bid in _starter_buddy_btns.keys():
		var btn: Button = _starter_buddy_btns[bid]
		var bd: Dictionary = DataCatalog.BUDDIES[bid]
		var active := (String(bid) == selected_starter_buddy)
		UITheme.style_button(btn, bd["accent"] if active else Color("#F3ECE2"), UITheme.TEXT_MAIN if active else UITheme.TEXT_MUTED, 10)


func _refresh_boon_status_ui() -> void:
	if _boon_status_label == null:
		return
	if SaveManager == null:
		_boon_status_label.text = ""
		return
	var parts: Array[String] = []
	for b in SaveManager.RUN_BOONS:
		var bid := String(b["id"])
		var cnt := SaveManager.get_run_boon_count(bid)
		if cnt > 0:
			parts.append("%s×%d" % [b["icon"], cnt])
	_boon_status_label.text = (I18n.t("✨ 已备战祝福：", "✨ Active Boons: ") + " ".join(parts)) if parts.size() > 0 else I18n.t("✨ 阳光工坊可备战局前祝福", "✨ Prep boons in Sunny Workshop")
