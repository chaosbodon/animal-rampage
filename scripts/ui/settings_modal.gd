class_name SettingsModal
extends ColorRect

signal closed
signal save_reset_completed

var allow_reset_save: bool = true
var _card: PanelContainer = null
var _fs_btn: Button = null
var _shake_btn: Button = null
var _dmg_num_btn: Button = null
var _aim_btn: Button = null
var _minimap_btn: Button = null
var _hc_bullets_btn: Button = null
var _keybind_btns: Dictionary = {} # action -> Button (primary)
var _keybind_sec_btns: Dictionary = {} # action -> Button (secondary)
var _kb_title_lbl: Label = null
var _rebinding_action: String = ""
var _rebinding_slot: int = 0
var _close_btn: Button = null
var _lang_btn: Button = null
var _title_lbl: Label = null
var _a_hdr_lbl: Label = null
var _m_row_lbl: Label = null
var _b_row_lbl: Label = null
var _s_row_lbl: Label = null
var _v_hdr_lbl: Label = null
var _gp_lbl: Label = null
var _kb_reset_btn: Button = null
var _ok_btn: Button = null
var _reset_btn: Button = null
var _reset_confirm_timer: float = 0.0
var _master_slider: HSlider = null
var _master_lbl: Label = null
var _bgm_slider: HSlider = null
var _bgm_lbl: Label = null
var _sfx_slider: HSlider = null
var _sfx_lbl: Label = null
var _syncing: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.16, 0.11, 0.08, 0.62)
	visible = false
	theme = UITheme.get_theme()
	_build_ui()


func _process(delta: float) -> void:
	if _reset_confirm_timer > 0.0:
		_reset_confirm_timer -= delta
		if _reset_confirm_timer <= 0.0 and _reset_btn != null:
			_reset_btn.text = I18n.t("🗑️ 重置本地存档", "🗑️ Reset Save Data")
			UITheme.style_button(_reset_btn, Color("#FFE8E8"), Color("#B8323F"), 13)


func open_modal() -> void:
	_rebinding_action = ""
	_rebinding_slot = 0
	if _kb_title_lbl != null:
		_kb_title_lbl.text = I18n.t("⌨️ 自定义快捷键（点击按钮后按新键位，ESC 取消）", "⌨️ Keybinds (click then press a new key, ESC to cancel)")
	if _reset_btn != null:
		_reset_btn.visible = allow_reset_save
	_sync_from_state()
	_update_focus_neighbors()
	UIAnimator.pop_in_modal(self, _card)
	UITheme.safe_grab_focus(_master_slider)
	UITheme.defer_grab_focus(_master_slider)


func close_modal() -> void:
	_rebinding_action = ""
	_rebinding_slot = 0
	AudioSynth.save_audio_prefs()
	AudioSynth.play_ui_test()
	UIAnimator.hide_modal(self)
	closed.emit()


const RESERVED_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2, KEY_3, KEY_4, KEY_R, KEY_M, KEY_F, KEY_ENTER, KEY_KP_ENTER]


func _restore_rebind_focus(act_id: String, slot_idx: int) -> void:
	var tgt: Button = (_keybind_sec_btns.get(act_id, null) as Button) if slot_idx == 1 else (_keybind_btns.get(act_id, null) as Button)
	if tgt != null and tgt.is_inside_tree():
		UITheme.defer_grab_focus(tgt)


func _try_step_focused_slider_dpad(event: InputEvent) -> bool:
	if not (event is InputEventJoypadButton):
		return false
	var jb := event as InputEventJoypadButton
	if not jb.pressed or jb.is_echo():
		return false
	var bidx := jb.button_index
	if bidx != JOY_BUTTON_DPAD_LEFT and bidx != JOY_BUTTON_DPAD_RIGHT:
		return false
	var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if fo is HSlider and is_ancestor_of(fo):
		var sl := fo as HSlider
		sl.value = clampf(sl.value + (-sl.step if bidx == JOY_BUTTON_DPAD_LEFT else sl.step), sl.min_value, sl.max_value)
		AudioSynth.save_audio_prefs()
		return true
	return false


func _get_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	var cands: Array[Control] = [
		_lang_btn, _close_btn,
		_master_slider, _bgm_slider, _sfx_slider,
		_fs_btn, _shake_btn, _dmg_num_btn, _aim_btn, _minimap_btn, _hc_bullets_btn,
		_kb_reset_btn,
	]
	for act_id in ["active_skill", "ultimate_skill", "toggle_aim", "pause_game"]:
		if _keybind_btns.has(act_id):
			cands.append(_keybind_btns[act_id])
		if _keybind_sec_btns.has(act_id):
			cands.append(_keybind_sec_btns[act_id])
	if is_instance_valid(_reset_btn) and _reset_btn.visible:
		cands.append(_reset_btn)
	cands.append(_ok_btn)
	for c in cands:
		if is_instance_valid(c) and c.visible and c.focus_mode != Control.FOCUS_NONE:
			if c is BaseButton and (c as BaseButton).disabled:
				continue
			ring.append(c)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	if _rebinding_action == "":
		if UITheme.handle_tab_ring_input(self, event, _get_focus_ring()):
			return
		if _try_step_focused_slider_dpad(event):
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			var prev_act := _rebinding_action
			var prev_slot := _rebinding_slot
			if jb.button_index == JOY_BUTTON_B or jb.button_index == JOY_BUTTON_START:
				_rebinding_action = ""
				_rebinding_slot = 0
				if _kb_title_lbl != null:
					_kb_title_lbl.text = I18n.t("⌨️ 自定义快捷键（已取消改键）", "⌨️ Keybinds (rebind cancelled)")
				AudioSynth.play("ui_click", -7.0, 0.9)
				_sync_from_state()
				_restore_rebind_focus(prev_act, prev_slot)
			else:
				if _kb_title_lbl != null:
					_kb_title_lbl.text = I18n.t("🎮 手柄键位固定（请按键盘键位，ESC / 手柄B 取消）", "🎮 Gamepad layout is fixed (press a keyboard key, ESC / B to cancel)")
				AudioSynth.play("player_hurt", -8.0, 1.35)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.35:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			get_viewport().set_input_as_handled()
			return
		var kc := GameState.get_event_key(kev)
		var prev_act := _rebinding_action
		var prev_slot := _rebinding_slot
		# Pressing ESC cancels rebinding unless rebinding pause_game primary slot (slot 0)!
		if kc == KEY_ESCAPE and (_rebinding_action != "pause_game" or _rebinding_slot == 1):
			_rebinding_action = ""
			_rebinding_slot = 0
			if _kb_title_lbl != null:
				_kb_title_lbl.text = I18n.t("⌨️ 自定义快捷键（已取消改键）", "⌨️ Keybinds (rebind cancelled)")
			AudioSynth.play("ui_click", -7.0, 0.9)
			_sync_from_state()
			_restore_rebind_focus(prev_act, prev_slot)
			get_viewport().set_input_as_handled()
			return
		var res := GameState.set_custom_keybind(_rebinding_action, kc, _rebinding_slot)
		if not bool(res.get("ok", false)):
			if _kb_title_lbl != null:
				_kb_title_lbl.text = String(res.get("message", I18n.t("⚠️ 该键位不可用，请按其他键（ESC 取消）", "⚠️ Key unavailable, try another (ESC to cancel)")))
			AudioSynth.play("player_hurt", -8.0, 1.35)
			get_viewport().set_input_as_handled()
			return
		AudioSynth.play("buy", -6.0, 1.2)
		_rebinding_action = ""
		_rebinding_slot = 0
		if _kb_title_lbl != null:
			_kb_title_lbl.text = I18n.t("⌨️ 自定义快捷键（点击按钮后按新键位，ESC 取消）", "⌨️ Keybinds (click then press a new key, ESC to cancel)")
		_sync_from_state()
		_restore_rebind_focus(prev_act, prev_slot)
		get_viewport().set_input_as_handled()


func handle_input(event: InputEvent) -> bool:
	if not visible or _rebinding_action != "":
		return false
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo():
		var bidx := (event as InputEventJoypadButton).button_index
		if bidx == JOY_BUTTON_B or bidx == JOY_BUTTON_START:
			close_modal()
			return true
		elif bidx == JOY_BUTTON_DPAD_LEFT or bidx == JOY_BUTTON_DPAD_RIGHT:
			if _try_step_focused_slider_dpad(event):
				return true
		elif bidx == JOY_BUTTON_A:
			var fo_j := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo_j == null or not is_ancestor_of(fo_j):
				UITheme.safe_grab_focus(_master_slider)
				return true
			if fo_j is BaseButton and not (fo_j as BaseButton).disabled:
				(fo_j as BaseButton).pressed.emit()
				return true
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := GameState.get_event_key(event)
		if k == KEY_ESCAPE:
			close_modal()
			return true
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or not is_ancestor_of(fo):
			if k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
				UITheme.safe_grab_focus(_master_slider)
				return true
			return false
		if fo is HSlider and (k == KEY_A or k == KEY_D):
			var sl := fo as HSlider
			sl.value = clampf(sl.value + (-sl.step if k == KEY_A else sl.step), sl.min_value, sl.max_value)
			AudioSynth.save_audio_prefs()
			return true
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
	return false


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(580, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_BG, UITheme.OUTLINE, 22, 4, 10, 20, 14))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_card.add_child(v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var title := Label.new()
	title.text = I18n.t("⚙️ 游戏设置中心", "⚙️ Settings")
	title.add_theme_font_size_override("font_size", 22)
	hdr.add_child(title)
	_title_lbl = title
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hsp)
	_lang_btn = Button.new()
	_lang_btn.text = "🌐 Language: English" if I18n.is_en() else "🌐 语言：中文"
	UITheme.style_button(_lang_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 13)
	_lang_btn.pressed.connect(func():
		AudioSynth.play_ui_test()
		if I18n != null:
			I18n.toggle_lang()
		_sync_from_state()
	)
	hdr.add_child(_lang_btn)
	var xbtn := Button.new()
	xbtn.text = I18n.t("✖ 关闭", "✖ Close")
	UITheme.style_button(xbtn, UITheme.PINK, UITheme.TEXT_MAIN, 13)
	xbtn.pressed.connect(close_modal)
	hdr.add_child(xbtn)
	_close_btn = xbtn

	# --- Audio Section ---
	var audio_box := PanelContainer.new()
	audio_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CARD_WARM, UITheme.OUTLINE_SOFT, 14, 2, 0, 14, 8))
	v.add_child(audio_box)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 5)
	audio_box.add_child(av)

	var a_hdr := Label.new()
	a_hdr.text = I18n.t("🎵 声音与混音", "🎵 Audio & Mix")
	a_hdr.add_theme_font_size_override("font_size", 15)
	av.add_child(a_hdr)
	_a_hdr_lbl = a_hdr

	var r_m := _make_slider_row(av, I18n.t("🔊 主音量", "🔊 Master"))
	_master_slider = r_m[0]; _master_lbl = r_m[1]; _m_row_lbl = r_m[2]
	_master_slider.value_changed.connect(_on_vol_changed)
	_master_slider.drag_ended.connect(func(_changed: bool): AudioSynth.save_audio_prefs())

	var r_b := _make_slider_row(av, I18n.t("🎶 背景音乐", "🎶 Music"))
	_bgm_slider = r_b[0]; _bgm_lbl = r_b[1]; _b_row_lbl = r_b[2]
	_bgm_slider.value_changed.connect(_on_vol_changed)
	_bgm_slider.drag_ended.connect(func(_changed: bool): AudioSynth.save_audio_prefs())

	var r_s := _make_slider_row(av, I18n.t("✨ 战斗音效", "✨ SFX"))
	_sfx_slider = r_s[0]; _sfx_lbl = r_s[1]; _s_row_lbl = r_s[2]
	_sfx_slider.value_changed.connect(_on_vol_changed)
	_sfx_slider.drag_ended.connect(func(_changed: bool):
		AudioSynth.save_audio_prefs()
		AudioSynth.play_ui_test()
	)

	# --- Display & Comfort Section ---
	var vis_box := PanelContainer.new()
	vis_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#F6FBFF"), UITheme.SKY_DARK, 14, 2, 0, 14, 8))
	v.add_child(vis_box)
	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 5)
	vis_box.add_child(vv)

	var v_hdr := Label.new()
	v_hdr.text = I18n.t("🖥️ 画面与手感舒适度", "🖥️ Display & Comfort")
	v_hdr.add_theme_font_size_override("font_size", 14)
	vv.add_child(v_hdr)
	_v_hdr_lbl = v_hdr

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	vv.add_child(grid)

	_fs_btn = Button.new()
	_fs_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fs_btn.pressed.connect(func():
		if SaveManager != null:
			SaveManager.set_setting("fullscreen", not bool(SaveManager.get_setting("fullscreen", false)))
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	grid.add_child(_fs_btn)

	_shake_btn = Button.new()
	_shake_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shake_btn.pressed.connect(func():
		if SaveManager != null:
			var cur := float(SaveManager.get_setting("shake_scale", 1.0))
			var nxt := 0.5 if cur > 0.75 else (0.0 if cur > 0.2 else 1.0)
			SaveManager.set_setting("shake_scale", nxt)
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	grid.add_child(_shake_btn)

	_dmg_num_btn = Button.new()
	_dmg_num_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dmg_num_btn.pressed.connect(func():
		if SaveManager != null:
			SaveManager.set_setting("show_damage_numbers", not bool(SaveManager.get_setting("show_damage_numbers", true)))
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	grid.add_child(_dmg_num_btn)

	_aim_btn = Button.new()
	_aim_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aim_btn.pressed.connect(func():
		GameState.manual_aim = not GameState.manual_aim
		if SaveManager != null:
			SaveManager.set_setting("default_manual_aim", GameState.manual_aim)
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	grid.add_child(_aim_btn)

	_minimap_btn = Button.new()
	_minimap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap_btn.pressed.connect(func():
		if SaveManager != null:
			SaveManager.set_setting("show_minimap", not bool(SaveManager.get_setting("show_minimap", true)))
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	grid.add_child(_minimap_btn)

	_hc_bullets_btn = Button.new()
	_hc_bullets_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hc_bullets_btn.pressed.connect(func():
		if SaveManager != null:
			SaveManager.set_setting("high_contrast_bullets", not bool(SaveManager.get_setting("high_contrast_bullets", false)))
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	grid.add_child(_hc_bullets_btn)

	# --- Custom Keybinding Section ---
	var kb_box := PanelContainer.new()
	kb_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFBF0"), UITheme.BUTTER_DARK, 14, 2, 0, 12, 7))
	v.add_child(kb_box)
	var kbv := VBoxContainer.new()
	kbv.add_theme_constant_override("separation", 5)
	kb_box.add_child(kbv)
	var kbh := HBoxContainer.new()
	kbv.add_child(kbh)
	_kb_title_lbl = Label.new()
	_kb_title_lbl.text = I18n.t("⌨️ 自定义快捷键（点击按钮后按新键位，ESC 取消）", "⌨️ Keybinds (click then press a new key, ESC to cancel)")
	_kb_title_lbl.add_theme_font_size_override("font_size", 12)
	kbh.add_child(_kb_title_lbl)
	var kbsp := Control.new()
	kbsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kbh.add_child(kbsp)
	var kb_rst := Button.new()
	kb_rst.text = I18n.t("🔄 恢复默认", "🔄 Reset")
	UITheme.style_button(kb_rst, Color("#F3ECE2"), UITheme.TEXT_MAIN, 11)
	kb_rst.pressed.connect(func():
		_rebinding_action = ""
		_rebinding_slot = 0
		if SaveManager != null:
			SaveManager.set_setting("keybinds", {})
		GameState.apply_custom_keybinds()
		if _kb_title_lbl != null:
			_kb_title_lbl.text = I18n.t("⌨️ 已恢复全部默认快捷键！", "⌨️ All default keybinds restored!")
		AudioSynth.play_ui_test()
		_sync_from_state()
	)
	kbh.add_child(kb_rst)
	_kb_reset_btn = kb_rst

	var kb_grid := GridContainer.new()
	kb_grid.columns = 2
	kb_grid.add_theme_constant_override("h_separation", 8)
	kb_grid.add_theme_constant_override("v_separation", 5)
	kbv.add_child(kb_grid)
	for act_id in ["active_skill", "ultimate_skill", "toggle_aim", "pause_game"]:
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 4)
		kb_grid.add_child(cell)

		var kbtn := Button.new()
		kbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kbtn.pressed.connect(func():
			_rebinding_action = act_id
			_rebinding_slot = 0
			if _kb_title_lbl != null:
				_kb_title_lbl.text = I18n.t("⌨️ 请按「%s」的新主键位（ESC 取消）", "⌨️ Press new primary key for [%s] (ESC to cancel)") % I18n.tx(String(GameState.ACTION_DISPLAY_NAMES.get(act_id, act_id)))
			AudioSynth.play("ui_click")
			_sync_from_state()
		)
		_keybind_btns[act_id] = kbtn
		cell.add_child(kbtn)

		var sec_btn := Button.new()
		sec_btn.custom_minimum_size = Vector2(54, 0)
		sec_btn.tooltip_text = I18n.t("副键位（点击改绑副键，Backspace 清除副键）", "Secondary key (click to bind, Backspace to clear)")
		sec_btn.pressed.connect(func():
			_rebinding_action = act_id
			_rebinding_slot = 1
			if _kb_title_lbl != null:
				_kb_title_lbl.text = I18n.t("⌨️ 请按「%s」的副键位（Backspace 清除，ESC 取消）", "⌨️ Press secondary key for [%s] (Backspace to clear, ESC to cancel)") % I18n.tx(String(GameState.ACTION_DISPLAY_NAMES.get(act_id, act_id)))
			AudioSynth.play("ui_click")
			_sync_from_state()
		)
		_keybind_sec_btns[act_id] = sec_btn
		cell.add_child(sec_btn)

	# --- Gamepad Info Strip ---
	var gp_box := PanelContainer.new()
	gp_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3"), UITheme.MINT_DARK, 12, 2, 0, 12, 6))
	v.add_child(gp_box)
	var gp_l := Label.new()
	gp_l.custom_minimum_size = Vector2(520, 0)
	gp_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp_l.add_theme_font_size_override("font_size", 11)
	gp_l.text = I18n.t(
		"🎮 手柄/Steam Deck：左摇杆移动 · 右摇杆瞄准 · A/RB 主动技 · Y/LB 大招 · X 切瞄准 · 商店◀▶+A买/X锁 · Start 暂停",
		"🎮 Gamepad: L-Stick Move · R-Stick Aim · A/RB Skill · Y/LB Ult · X Aim · Shop ◀▶+A/X · Start Pause"
	)
	gp_box.add_child(gp_l)
	_gp_lbl = gp_l

	# --- Bottom Row: Save Reset + Confirm ---
	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 12)
	v.add_child(bot)

	_reset_btn = Button.new()
	_reset_btn.text = I18n.t("🗑️ 重置本地存档", "🗑️ Reset Save Data")
	UITheme.style_button(_reset_btn, Color("#FFE8E8"), Color("#B8323F"), 12)
	_reset_btn.pressed.connect(_on_reset_pressed)
	bot.add_child(_reset_btn)

	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.add_child(bsp)

	var ok_btn := Button.new()
	ok_btn.custom_minimum_size = Vector2(130, 36)
	ok_btn.text = I18n.t("✅ 完成", "✅ Done")
	UITheme.style_button(ok_btn, UITheme.MINT, UITheme.TEXT_MAIN, 14)
	ok_btn.pressed.connect(close_modal)
	bot.add_child(ok_btn)
	_ok_btn = ok_btn
	_update_focus_neighbors()


func _make_slider_row(parent: VBoxContainer, title_txt: String) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.custom_minimum_size = Vector2(108, 0)
	lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 100.0
	sl.step = 2.0
	sl.focus_mode = Control.FOCUS_ALL
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_entered.connect(func():
		lbl.add_theme_color_override("font_color", UITheme.CORAL)
		if sl.is_visible_in_tree():
			AudioSynth.play("ui_hover", -15.0)
	)
	sl.focus_exited.connect(func():
		lbl.add_theme_color_override("font_color", UITheme.TEXT_MAIN)
		AudioSynth.save_audio_prefs()
	)
	row.add_child(sl)
	var val_l := Label.new()
	val_l.custom_minimum_size = Vector2(48, 0)
	val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_l.add_theme_font_size_override("font_size", 13)
	row.add_child(val_l)
	return [sl, val_l, lbl]


func _update_focus_neighbors() -> void:
	if _close_btn == null or _master_slider == null or _ok_btn == null:
		return
	var p_close := _close_btn.get_path()
	var p_ms := _master_slider.get_path()
	var p_bs := _bgm_slider.get_path()
	var p_ss := _sfx_slider.get_path()
	var p_fs := _fs_btn.get_path()
	var p_sh := _shake_btn.get_path()
	var p_dn := _dmg_num_btn.get_path()
	var p_am := _aim_btn.get_path()
	var p_mm := _minimap_btn.get_path()
	var p_hc := _hc_bullets_btn.get_path()
	var p_kbr := _kb_reset_btn.get_path()
	var p_k_as := (_keybind_btns["active_skill"] as Button).get_path()
	var p_k_as2 := (_keybind_sec_btns["active_skill"] as Button).get_path()
	var p_k_us := (_keybind_btns["ultimate_skill"] as Button).get_path()
	var p_k_us2 := (_keybind_sec_btns["ultimate_skill"] as Button).get_path()
	var p_k_ta := (_keybind_btns["toggle_aim"] as Button).get_path()
	var p_k_ta2 := (_keybind_sec_btns["toggle_aim"] as Button).get_path()
	var p_k_pg := (_keybind_btns["pause_game"] as Button).get_path()
	var p_k_pg2 := (_keybind_sec_btns["pause_game"] as Button).get_path()
	var p_ok := _ok_btn.get_path()
	var has_rst := _reset_btn != null and _reset_btn.visible
	var p_rst := _reset_btn.get_path() if has_rst else p_ok

	_close_btn.focus_neighbor_top = p_ok
	_close_btn.focus_neighbor_bottom = p_ms
	_close_btn.focus_neighbor_left = p_close
	_close_btn.focus_neighbor_right = p_close

	_master_slider.focus_neighbor_top = p_close
	_master_slider.focus_neighbor_bottom = p_bs
	_master_slider.focus_neighbor_left = p_ms
	_master_slider.focus_neighbor_right = p_ms
	_bgm_slider.focus_neighbor_top = p_ms
	_bgm_slider.focus_neighbor_bottom = p_ss
	_bgm_slider.focus_neighbor_left = p_bs
	_bgm_slider.focus_neighbor_right = p_bs
	_sfx_slider.focus_neighbor_top = p_bs
	_sfx_slider.focus_neighbor_bottom = p_fs
	_sfx_slider.focus_neighbor_left = p_ss
	_sfx_slider.focus_neighbor_right = p_ss

	_fs_btn.focus_neighbor_top = p_ss; _fs_btn.focus_neighbor_bottom = p_dn
	_fs_btn.focus_neighbor_left = p_sh; _fs_btn.focus_neighbor_right = p_sh
	_shake_btn.focus_neighbor_top = p_ss; _shake_btn.focus_neighbor_bottom = p_am
	_shake_btn.focus_neighbor_left = p_fs; _shake_btn.focus_neighbor_right = p_fs

	_dmg_num_btn.focus_neighbor_top = p_fs; _dmg_num_btn.focus_neighbor_bottom = p_mm
	_dmg_num_btn.focus_neighbor_left = p_am; _dmg_num_btn.focus_neighbor_right = p_am
	_aim_btn.focus_neighbor_top = p_sh; _aim_btn.focus_neighbor_bottom = p_hc
	_aim_btn.focus_neighbor_left = p_dn; _aim_btn.focus_neighbor_right = p_dn

	_minimap_btn.focus_neighbor_top = p_dn; _minimap_btn.focus_neighbor_bottom = p_k_as
	_minimap_btn.focus_neighbor_left = p_hc; _minimap_btn.focus_neighbor_right = p_hc
	_hc_bullets_btn.focus_neighbor_top = p_am; _hc_bullets_btn.focus_neighbor_bottom = p_kbr
	_hc_bullets_btn.focus_neighbor_left = p_mm; _hc_bullets_btn.focus_neighbor_right = p_mm

	_kb_reset_btn.focus_neighbor_top = p_hc
	_kb_reset_btn.focus_neighbor_bottom = p_k_us
	_kb_reset_btn.focus_neighbor_left = p_kbr
	_kb_reset_btn.focus_neighbor_right = p_kbr

	(_keybind_btns["active_skill"] as Button).focus_neighbor_top = p_mm
	(_keybind_btns["active_skill"] as Button).focus_neighbor_bottom = p_k_ta
	(_keybind_btns["active_skill"] as Button).focus_neighbor_left = p_k_us2
	(_keybind_btns["active_skill"] as Button).focus_neighbor_right = p_k_as2
	(_keybind_sec_btns["active_skill"] as Button).focus_neighbor_top = p_mm
	(_keybind_sec_btns["active_skill"] as Button).focus_neighbor_bottom = p_k_ta2
	(_keybind_sec_btns["active_skill"] as Button).focus_neighbor_left = p_k_as
	(_keybind_sec_btns["active_skill"] as Button).focus_neighbor_right = p_k_us

	(_keybind_btns["ultimate_skill"] as Button).focus_neighbor_top = p_kbr
	(_keybind_btns["ultimate_skill"] as Button).focus_neighbor_bottom = p_k_pg
	(_keybind_btns["ultimate_skill"] as Button).focus_neighbor_left = p_k_as2
	(_keybind_btns["ultimate_skill"] as Button).focus_neighbor_right = p_k_us2
	(_keybind_sec_btns["ultimate_skill"] as Button).focus_neighbor_top = p_kbr
	(_keybind_sec_btns["ultimate_skill"] as Button).focus_neighbor_bottom = p_k_pg2
	(_keybind_sec_btns["ultimate_skill"] as Button).focus_neighbor_left = p_k_us
	(_keybind_sec_btns["ultimate_skill"] as Button).focus_neighbor_right = p_k_as

	(_keybind_btns["toggle_aim"] as Button).focus_neighbor_top = p_k_as
	(_keybind_btns["toggle_aim"] as Button).focus_neighbor_bottom = p_rst
	(_keybind_btns["toggle_aim"] as Button).focus_neighbor_left = p_k_pg2
	(_keybind_btns["toggle_aim"] as Button).focus_neighbor_right = p_k_ta2
	(_keybind_sec_btns["toggle_aim"] as Button).focus_neighbor_top = p_k_as2
	(_keybind_sec_btns["toggle_aim"] as Button).focus_neighbor_bottom = p_rst
	(_keybind_sec_btns["toggle_aim"] as Button).focus_neighbor_left = p_k_ta
	(_keybind_sec_btns["toggle_aim"] as Button).focus_neighbor_right = p_k_pg

	(_keybind_btns["pause_game"] as Button).focus_neighbor_top = p_k_us
	(_keybind_btns["pause_game"] as Button).focus_neighbor_bottom = p_ok
	(_keybind_btns["pause_game"] as Button).focus_neighbor_left = p_k_ta2
	(_keybind_btns["pause_game"] as Button).focus_neighbor_right = p_k_pg2
	(_keybind_sec_btns["pause_game"] as Button).focus_neighbor_top = p_k_us2
	(_keybind_sec_btns["pause_game"] as Button).focus_neighbor_bottom = p_ok
	(_keybind_sec_btns["pause_game"] as Button).focus_neighbor_left = p_k_pg
	(_keybind_sec_btns["pause_game"] as Button).focus_neighbor_right = p_k_ta

	if has_rst:
		_reset_btn.focus_neighbor_top = p_k_ta
		_reset_btn.focus_neighbor_bottom = p_close
		_reset_btn.focus_neighbor_left = p_ok
		_reset_btn.focus_neighbor_right = p_ok
	elif _reset_btn != null:
		_reset_btn.focus_neighbor_top = NodePath("")
		_reset_btn.focus_neighbor_bottom = NodePath("")
		_reset_btn.focus_neighbor_left = NodePath("")
		_reset_btn.focus_neighbor_right = NodePath("")
		_reset_btn.focus_next = NodePath("")
		_reset_btn.focus_previous = NodePath("")
	_ok_btn.focus_neighbor_top = p_k_pg
	_ok_btn.focus_neighbor_bottom = p_close
	_ok_btn.focus_neighbor_left = p_rst
	_ok_btn.focus_neighbor_right = p_rst
	UITheme.wire_focus_ring(_get_focus_ring())


func _sync_from_state() -> void:
	_syncing = true
	_master_slider.value = round(AudioSynth.master_volume * 100.0)
	_bgm_slider.value = round(AudioSynth.bgm_volume * 100.0)
	_sfx_slider.value = round(AudioSynth.sfx_volume * 100.0)
	_master_lbl.text = "%d%%" % int(_master_slider.value)
	_bgm_lbl.text = "%d%%" % int(_bgm_slider.value)
	_sfx_lbl.text = "%d%%" % int(_sfx_slider.value)
	_syncing = false

	if _title_lbl != null:
		_title_lbl.text = I18n.t("⚙️ 游戏设置中心", "⚙️ Settings")
	if _lang_btn != null:
		_lang_btn.text = "🌐 Language: English" if I18n.is_en() else "🌐 语言：中文"
	if _close_btn != null:
		_close_btn.text = I18n.t("✖ 关闭", "✖ Close")
	if _a_hdr_lbl != null:
		_a_hdr_lbl.text = I18n.t("🎵 声音与混音", "🎵 Audio & Mix")
	if _m_row_lbl != null:
		_m_row_lbl.text = I18n.t("🔊 主音量", "🔊 Master")
	if _b_row_lbl != null:
		_b_row_lbl.text = I18n.t("🎶 背景音乐", "🎶 Music")
	if _s_row_lbl != null:
		_s_row_lbl.text = I18n.t("✨ 战斗音效", "✨ SFX")
	if _v_hdr_lbl != null:
		_v_hdr_lbl.text = I18n.t("🖥️ 画面与手感舒适度", "🖥️ Display & Comfort")
	if _kb_reset_btn != null:
		_kb_reset_btn.text = I18n.t("🔄 恢复默认", "🔄 Reset")
	if _gp_lbl != null:
		_gp_lbl.text = I18n.t(
			"🎮 手柄/Steam Deck：左摇杆移动 · 右摇杆瞄准 · A/RB 主动技 · Y/LB 大招 · X 切瞄准 · 商店◀▶+A买/X锁 · Start 暂停",
			"🎮 Gamepad: L-Stick Move · R-Stick Aim · A/RB Skill · Y/LB Ult · X Aim · Shop ◀▶+A/X · Start Pause"
		)
	if _ok_btn != null:
		_ok_btn.text = I18n.t("✅ 完成", "✅ Done")
	if _reset_btn != null and _reset_confirm_timer <= 0.0:
		_reset_btn.text = I18n.t("🗑️ 重置本地存档", "🗑️ Reset Save Data")
	if _kb_title_lbl != null and _rebinding_action == "":
		_kb_title_lbl.text = I18n.t("⌨️ 自定义快捷键（点击按钮后按新键位，ESC 取消）", "⌨️ Keybinds (click then press a new key, ESC to cancel)")

	var fs := bool(SaveManager.get_setting("fullscreen", false)) if SaveManager != null else false
	_fs_btn.text = I18n.t("🖥️ 显示：全屏模式", "🖥️ Display: Fullscreen") if fs else I18n.t("🖥️ 显示：窗口模式", "🖥️ Display: Windowed")
	UITheme.style_button(_fs_btn, UITheme.SKY if fs else Color("#FFFDF8"), UITheme.TEXT_MAIN, 13)

	var sh := float(SaveManager.get_setting("shake_scale", 1.0)) if SaveManager != null else 1.0
	var sh_txt := I18n.t("强 (100%)", "High (100%)") if sh > 0.75 else (I18n.t("柔 (50%)", "Soft (50%)") if sh > 0.2 else I18n.t("关闭 (0%)", "Off (0%)"))
	_shake_btn.text = I18n.t("📳 震屏强度：%s", "📳 Screen Shake: %s") % sh_txt
	UITheme.style_button(_shake_btn, UITheme.BUTTER if sh > 0.2 else Color("#E9E2D8"), UITheme.TEXT_MAIN, 13)

	var dn := bool(SaveManager.get_setting("show_damage_numbers", true)) if SaveManager != null else true
	_dmg_num_btn.text = I18n.t("💥 伤害飘字：开", "💥 Damage Popups: On") if dn else I18n.t("💥 伤害飘字：关", "💥 Damage Popups: Off")
	UITheme.style_button(_dmg_num_btn, UITheme.MINT if dn else Color("#E9E2D8"), UITheme.TEXT_MAIN, 13)

	_aim_btn.text = I18n.t("🎯 默认瞄准：手动", "🎯 Default Aim: Manual") if GameState.manual_aim else I18n.t("🎯 默认瞄准：自动", "🎯 Default Aim: Auto")
	UITheme.style_button(_aim_btn, UITheme.SKY if GameState.manual_aim else UITheme.MINT, UITheme.TEXT_MAIN, 13)

	var mm := bool(SaveManager.get_setting("show_minimap", true)) if SaveManager != null else true
	if _minimap_btn != null:
		_minimap_btn.text = I18n.t("🗺️ 战术小地图：开 [M]", "🗺️ Minimap: On [M]") if mm else I18n.t("🗺️ 战术小地图：关 [M]", "🗺️ Minimap: Off [M]")
		UITheme.style_button(_minimap_btn, UITheme.MINT if mm else Color("#E9E2D8"), UITheme.TEXT_MAIN, 13)

	var hc := bool(SaveManager.get_setting("high_contrast_bullets", false)) if SaveManager != null else false
	if _hc_bullets_btn != null:
		_hc_bullets_btn.text = I18n.t("🔴 高对比弹幕：开", "🔴 High-Contrast Bullets: On") if hc else I18n.t("🔴 高对比弹幕：关", "🔴 High-Contrast Bullets: Off")
		UITheme.style_button(_hc_bullets_btn, UITheme.PINK if hc else Color("#FFFDF8"), UITheme.TEXT_MAIN, 13)

	var kb_labels := {
		"active_skill": I18n.t("⚡ 主动技", "⚡ Skill"),
		"ultimate_skill": I18n.t("🔥 暴走大招", "🔥 Ult"),
		"toggle_aim": I18n.t("🎯 切换瞄准", "🎯 Aim"),
		"pause_game": I18n.t("⏸ 暂停", "⏸ Pause"),
	}
	for act_id in _keybind_btns.keys():
		var kbtn: Button = _keybind_btns[act_id]
		var sec_btn: Button = _keybind_sec_btns.get(act_id, null)
		var keys := GameState.get_action_keycodes(act_id)
		var prim_lbl := OS.get_keycode_string(keys[0] as Key) if keys.size() >= 1 else GameState.get_action_key_label(act_id, "primary")
		if _rebinding_action == act_id and _rebinding_slot == 0:
			kbtn.text = I18n.t("%s：⏳ 按键...", "%s: ⏳ Key...") % kb_labels[act_id]
			UITheme.style_button(kbtn, UITheme.BUTTER, UITheme.TEXT_MAIN, 12)
		else:
			kbtn.text = "%s: [%s]" % [kb_labels[act_id], prim_lbl]
			UITheme.style_button(kbtn, Color("#FFFDF8"), UITheme.TEXT_MAIN, 12)
		if sec_btn != null:
			if _rebinding_action == act_id and _rebinding_slot == 1:
				sec_btn.text = "⏳"
				UITheme.style_button(sec_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 10)
			elif keys.size() >= 2:
				sec_btn.text = "+[%s]" % OS.get_keycode_string(keys[1] as Key)
				UITheme.style_button(sec_btn, Color("#FFF7DC"), UITheme.TEXT_MAIN, 10)
			elif act_id == "active_skill":
				sec_btn.text = "RMB"
				UITheme.style_button(sec_btn, Color("#F3ECE2"), UITheme.TEXT_MUTED, 10)
			else:
				sec_btn.text = I18n.t("+副", "+Alt")
				UITheme.style_button(sec_btn, Color("#F3ECE2"), UITheme.TEXT_MUTED, 10)
	_update_focus_neighbors()


func _on_vol_changed(_v: float) -> void:
	if _syncing:
		return
	_master_lbl.text = "%d%%" % int(_master_slider.value)
	_bgm_lbl.text = "%d%%" % int(_bgm_slider.value)
	_sfx_lbl.text = "%d%%" % int(_sfx_slider.value)
	AudioSynth.set_volumes(_master_slider.value / 100.0, _bgm_slider.value / 100.0, _sfx_slider.value / 100.0, false)


func _on_reset_pressed() -> void:
	if _reset_confirm_timer <= 0.0:
		_reset_confirm_timer = 3.2
		_reset_btn.text = I18n.t("⚠️ 再点一次确认清空!", "⚠️ Click again to confirm!")
		UITheme.style_button(_reset_btn, Color("#FF5964"), Color.WHITE, 13)
		AudioSynth.play_ui_test()
	else:
		_reset_confirm_timer = 0.0
		if SaveManager != null:
			SaveManager.reset_save_data()
		_reset_btn.text = I18n.t("✅ 存档已重置", "✅ Save Reset")
		UITheme.style_button(_reset_btn, UITheme.MINT, UITheme.TEXT_MAIN, 13)
		save_reset_completed.emit()
