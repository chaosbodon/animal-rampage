class_name BattleHUD
extends Control

signal aim_toggle_requested
signal pause_requested
signal skill_pressed
signal ult_pressed

var _arena: BattleArena = null
var _hud_cache: Dictionary = {}
var _compass_frame: int = 0

var _hp_bar: ProgressBar = null
var _hp_label: Label = null
var _xp_bar: ProgressBar = null
var _level_label: Label = null
var _kills_label: Label = null
var _escape_label: Label = null
var _escape_bar: ProgressBar = null
var _time_label: Label = null
var _db_bar: ProgressBar = null
var _db_label: Label = null
var _db_state_label: Label = null
var _boss_panel: PanelContainer = null
var _boss_name_label: Label = null
var _boss_hp_bar: ProgressBar = null
var _combo_panel: PanelContainer = null
var _combo_label: Label = null
var _aim_btn: Button = null
var _bgm_btn: Button = null
var _sfx_btn: Button = null
var _squad_dock_hbox: HBoxContainer = null
var _synergy_dock_hbox: HBoxContainer = null
var _momentum_label: Label = null
var _momentum_bar: ProgressBar = null
var _momentum_fill: StyleBoxFlat = null
var _skill_btn: Button = null
var _skill_cd_bar: ProgressBar = null
var _ult_btn: Button = null
var _ult_bar: ProgressBar = null
var _compass_overlay: Control = null

var _db_fill_green: StyleBoxFlat = null
var _db_fill_yellow: StyleBoxFlat = null
var _db_fill_red: StyleBoxFlat = null
var _last_db_zone: int = -1
var _last_ult_ui_state: int = -1

var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_timer: float = 0.0
var _toast_queue: Array[Dictionary] = []

var _tutorial_panel: PanelContainer = null
var _tutorial_label: Label = null
var tutorial_step: int = -1

var _grace_panel: PanelContainer = null
var _grace_label: Label = null
var _grace_bar: ProgressBar = null
var _last_grace_q: int = 0
var _buff_flow: HFlowContainer = null
var _buff_pills: Array[Dictionary] = [] # Pre-allocated 7-slot pool {panel, label, style, last_id, last_color}

var _top_margin: MarginContainer = null
var _top_hbox: HBoxContainer = null
var _left_vbox: VBoxContainer = null
var _left_panel: PanelContainer = null
var _esc_panel: PanelContainer = null
var _btn_row: HBoxContainer = null
var _pause_btn: Button = null
var _dock_panel: PanelContainer = null
var _center_skill_hbox: HBoxContainer = null
var _sk_panel: PanelContainer = null
var _ult_panel: PanelContainer = null
var _mom_panel: PanelContainer = null
var _toast_margin: MarginContainer = null
var _tut_margin: MarginContainer = null
var _interact_panel: PanelContainer = null
var _interact_label: Label = null
var _last_narrow: int = -1
var _last_compact_wide: int = -1
var _last_dock_lifted: int = -1
var _last_banner_vw: float = -1.0
var _last_tut_left_m: int = -1
var _last_tut_txt: String = ""
var _last_toast_txt: String = ""
var _last_tut_y: int = -1
var _last_toast_y: int = -1
var _last_hud_input_device: String = ""
var _last_hud_kb_ver: int = -1
var _cached_sk_key: String = ""
var _cached_ult_key: String = ""
var _cached_inter_key: String = ""
var _last_clearance_vw: float = -1.0
var _clearance_dirty: bool = true

var _last_hp_i: int = -1
var _last_mhp_i: int = -1
var _last_sh_i: int = -1
var _last_lvl_i: int = -1
var _last_lvl_q: int = -1
var _last_grace_vis: int = -1
var _last_grace_mode: int = -1
var _last_grace_t10: int = -1
var _last_grace_q2: int = -1
var _last_kills_k: int = -1
var _last_kills_t: int = -1
var _last_kills_c: int = -1
var _last_kills_mode: String = ""
var _last_esc_state: int = -1
var _last_esc_towers: int = -1
var _last_esc_biome: int = -1
var _last_esc_loops: int = -1
var _last_esc_mode: String = ""
var _last_esc_bname: String = ""
var _last_combo_state: int = -1
var _last_combo_cnt: int = -1
var _last_db_i: int = -1
var _last_boss_id: int = -1
var _last_boss_hp: int = -1
var _last_boss_mhp: int = -1
var _last_sk_ready: int = -1
var _last_sk_cd10: int = -1
var _last_sk_key_seen: String = ""
var _last_ult_ready_btn: int = -1
var _last_ult_cd10: int = -1
var _last_ult_rage: int = -1
var _last_ult_key_seen: String = ""
var _last_inter_id: int = -1
var _last_inter_type: String = ""
var _last_inter_coins: int = -1
var _last_inter_key_seen: String = ""
var _last_mom_zone: int = -1
var _last_mom_pct: int = -1

var _last_buff_aid: String = ""
var _last_buff_stamp: PackedInt32Array = PackedInt32Array()
var _compass_targets: Array = []
var _compass_arrow_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _compass_sz_cache: Dictionary = {}


func setup(arena: BattleArena) -> void:
	_arena = arena
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.get_theme()
	_build_hud()
	if not resized.is_connected(_apply_responsive_layout):
		resized.connect(_apply_responsive_layout)
	if not tree_entered.is_connected(_apply_responsive_layout):
		tree_entered.connect(_apply_responsive_layout)
	_apply_responsive_layout()


func _mark_no_focus_hud_btn(btn: Button) -> void:
	if btn == null:
		return
	btn.set_meta("_ui_no_focus", true)
	btn.focus_mode = Control.FOCUS_NONE


func _build_hud() -> void:
	_compass_overlay = Control.new()
	_compass_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_compass_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_overlay.draw.connect(_draw_compass_indicators)
	add_child(_compass_overlay)

	# --- TOP BAR ---
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.grow_vertical = Control.GROW_DIRECTION_END
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)
	_top_margin = top_margin

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 14)
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_hbox)
	_top_hbox = top_hbox

	# TOP-LEFT: Hero Portrait + HP / XP / Level / Kills / Coins + Draft Grace + Buff Pills
	var left_vbox := VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(300, 0)
	left_vbox.add_theme_constant_override("separation", 6)
	left_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(left_vbox)
	_left_vbox = left_vbox

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(300, 0)
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.94), UITheme.OUTLINE, 18, 3, 5, 12, 10))
	left_vbox.add_child(left_panel)
	_left_panel = left_panel

	var lhbox := HBoxContainer.new()
	lhbox.add_theme_constant_override("separation", 10)
	lhbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.add_child(lhbox)

	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(62, 62)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(GameState.get_animal_data()["bg_tint"], UITheme.OUTLINE, 14, 2, 0, 4, 4))
	lhbox.add_child(portrait_frame)
	var portrait := TextureRect.new()
	portrait.texture = ArtAssets.get_hero_tex(GameState.animal_id)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)

	var lvbox := VBoxContainer.new()
	lvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvbox.add_theme_constant_override("separation", 4)
	lvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lhbox.add_child(lvbox)

	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lvbox.add_child(name_row)
	var aname := Label.new()
	aname.text = GameState.get_animal_data()["short_name"]
	aname.add_theme_font_size_override("font_size", 16)
	aname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(aname)
	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(sp1)
	_level_label = Label.new()
	_level_label.text = "Lv.1"
	_level_label.add_theme_color_override("font_color", UITheme.BUTTER_DARK)
	_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_level_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 20)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lvbox.add_child(_hp_bar)
	_hp_label = Label.new()
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_label.add_theme_font_size_override("font_size", 12)
	_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.add_child(_hp_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 9)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = UITheme.MINT
	xp_fill.set_corner_radius_all(5)
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	lvbox.add_child(_xp_bar)

	_kills_label = Label.new()
	_kills_label.text = "💥 0   📢 0/%d   🪙 0" % GameState.TARGET_TOWERS
	_kills_label.add_theme_font_size_override("font_size", 12)
	_kills_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lvbox.add_child(_kills_label)

	_grace_panel = PanelContainer.new()
	_grace_panel.visible = false
	_grace_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grace_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF8E6", 0.95), Color("#FFB703"), 12, 2, 2, 10, 5))
	left_vbox.add_child(_grace_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 3)
	gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grace_panel.add_child(gv)
	_grace_label = Label.new()
	_grace_label.add_theme_font_size_override("font_size", 11)
	_grace_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	_grace_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gv.add_child(_grace_label)
	_grace_bar = ProgressBar.new()
	_grace_bar.max_value = BalanceConfig.DRAFT_GRACE_SECONDS
	_grace_bar.custom_minimum_size = Vector2(0, 6)
	_grace_bar.show_percentage = false
	_grace_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gfill := StyleBoxFlat.new()
	gfill.bg_color = Color("#FFB703")
	gfill.set_corner_radius_all(3)
	_grace_bar.add_theme_stylebox_override("fill", gfill)
	gv.add_child(_grace_bar)

	_buff_flow = HFlowContainer.new()
	_buff_flow.custom_minimum_size = Vector2(300, 0)
	_buff_flow.add_theme_constant_override("h_separation", 5)
	_buff_flow.add_theme_constant_override("v_separation", 4)
	_buff_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vbox.add_child(_buff_flow)
	_buff_pills.clear()
	for _pi in range(7):
		var bp := PanelContainer.new()
		bp.visible = false
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bst := UITheme.make_panel_style(Color("#FFFDF8", 0.92), Color("#FFB703"), 10, 2, 0, 8, 3)
		bp.add_theme_stylebox_override("panel", bst)
		var bl := Label.new()
		bl.add_theme_font_size_override("font_size", 11)
		bl.add_theme_color_override("font_color", UITheme.OUTLINE)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.add_child(bl)
		_buff_flow.add_child(bp)
		_buff_pills.append({"panel": bp, "label": bl, "style": bst, "last_id": "", "last_color": Color.TRANSPARENT})

	# TOP-CENTER: 3-Act Escape Progress + Time + City dB Gauge + Boss Bar
	var center_vbox := VBoxContainer.new()
	center_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vbox.add_theme_constant_override("separation", 6)
	center_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(center_vbox)

	var esc_panel := PanelContainer.new()
	esc_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	esc_panel.custom_minimum_size = Vector2(420, 0)
	esc_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esc_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.94), UITheme.OUTLINE, 18, 3, 5, 16, 8))
	center_vbox.add_child(esc_panel)
	_esc_panel = esc_panel

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 4)
	ev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esc_panel.add_child(ev)

	var erow := HBoxContainer.new()
	erow.add_theme_constant_override("separation", 10)
	erow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(erow)

	_escape_label = Label.new()
	_escape_label.text = I18n.t("🏙️ 第1幕 · 喧闹居民街区 · 逃离 0%", "🏙️ Act 1 · Noisy Suburbs · 0%")
	_escape_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_escape_label.clip_text = true
	_escape_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_escape_label.add_theme_font_size_override("font_size", 14)
	_escape_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	erow.add_child(_escape_label)

	_time_label = Label.new()
	_time_label.text = "00:00"
	_time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_display_label(_time_label, 19, UITheme.CORAL, 0)
	erow.add_child(_time_label)

	_escape_bar = ProgressBar.new()
	_escape_bar.min_value = 0.0
	_escape_bar.max_value = 100.0
	_escape_bar.custom_minimum_size = Vector2(0, 12)
	_escape_bar.show_percentage = false
	_escape_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var efill := StyleBoxFlat.new()
	efill.bg_color = UITheme.MINT
	efill.set_corner_radius_all(6)
	_escape_bar.add_theme_stylebox_override("fill", efill)
	ev.add_child(_escape_bar)

	var db_row := HBoxContainer.new()
	db_row.add_theme_constant_override("separation", 8)
	db_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(db_row)

	_db_label = Label.new()
	_db_label.text = "🔊 62 dB"
	_db_label.custom_minimum_size = Vector2(82, 0)
	_db_label.add_theme_font_size_override("font_size", 13)
	_db_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	db_row.add_child(_db_label)

	_db_bar = ProgressBar.new()
	_db_bar.min_value = BalanceConfig.DB_MIN
	_db_bar.max_value = BalanceConfig.DB_MAX
	_db_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_db_bar.custom_minimum_size = Vector2(120, 13)
	_db_bar.show_percentage = false
	_db_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	db_row.add_child(_db_bar)

	_db_fill_green = StyleBoxFlat.new()
	_db_fill_green.bg_color = Color("#64C987")
	_db_fill_green.set_corner_radius_all(6)
	_db_fill_yellow = StyleBoxFlat.new()
	_db_fill_yellow.bg_color = UITheme.BUTTER
	_db_fill_yellow.set_corner_radius_all(6)
	_db_fill_red = StyleBoxFlat.new()
	_db_fill_red.bg_color = Color("#FF5964")
	_db_fill_red.set_corner_radius_all(6)
	_last_db_zone = -1
	_last_ult_ui_state = -1

	_db_state_label = Label.new()
	_db_state_label.text = I18n.t("街区喧闹", "Bustling")
	_db_state_label.add_theme_font_size_override("font_size", 12)
	_db_state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	db_row.add_child(_db_state_label)

	_boss_panel = PanelContainer.new()
	_boss_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_panel.custom_minimum_size = Vector2(425, 0)
	_boss_panel.visible = false
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF0F3", 0.96), Color("#FF5964"), 14, 3, 4, 14, 6))
	center_vbox.add_child(_boss_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 3)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_child(bv)
	_boss_name_label = Label.new()
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_label.clip_text = true
	_boss_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_boss_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_display_label(_boss_name_label, 17, Color("#D93848"), 0)
	bv.add_child(_boss_name_label)
	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0, 16)
	_boss_hp_bar.show_percentage = false
	_boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color("#FF5964")
	bfill.set_corner_radius_all(7)
	_boss_hp_bar.add_theme_stylebox_override("fill", bfill)
	bv.add_child(_boss_hp_bar)

	# TOP-RIGHT: Controls + Combo Fever Badge
	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(right_vbox)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vbox.add_child(btn_row)
	_btn_row = btn_row

	_aim_btn = Button.new()
	_mark_no_focus_hud_btn(_aim_btn)
	_aim_btn.pressed.connect(func(): aim_toggle_requested.emit())
	btn_row.add_child(_aim_btn)

	_bgm_btn = Button.new()
	_mark_no_focus_hud_btn(_bgm_btn)
	_bgm_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		AudioSynth.toggle_bgm()
	)
	btn_row.add_child(_bgm_btn)

	_sfx_btn = Button.new()
	_mark_no_focus_hud_btn(_sfx_btn)
	_sfx_btn.pressed.connect(func():
		var on := AudioSynth.toggle_sfx()
		if on:
			AudioSynth.play("ui_click")
	)
	btn_row.add_child(_sfx_btn)

	var pause_btn := Button.new()
	pause_btn.text = I18n.t("⏸ 暂停", "⏸ Pause")
	_mark_no_focus_hud_btn(pause_btn)
	UITheme.style_button(pause_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 14, false)
	pause_btn.pressed.connect(func(): pause_requested.emit())
	btn_row.add_child(pause_btn)
	_pause_btn = pause_btn

	_combo_panel = PanelContainer.new()
	_combo_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_combo_panel.visible = false
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF2DC", 0.96), UITheme.CORAL, 14, 3, 3, 14, 6))
	right_vbox.add_child(_combo_panel)
	_combo_label = Label.new()
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_display_label(_combo_label, 22, Color("#FF5964"), 3, UITheme.OUTLINE)
	_combo_panel.add_child(_combo_label)

	# --- BOTTOM-LEFT: Squad + Synergies/Evolutions Dock ---
	var dock_panel := PanelContainer.new()
	dock_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	dock_panel.offset_left = 16.0
	dock_panel.offset_bottom = -14.0
	dock_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.94), UITheme.OUTLINE, 14, 2, 3, 10, 7))
	add_child(dock_panel)
	_dock_panel = dock_panel

	var dock_vbox := VBoxContainer.new()
	dock_vbox.add_theme_constant_override("separation", 5)
	dock_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_panel.add_child(dock_vbox)

	_squad_dock_hbox = HBoxContainer.new()
	_squad_dock_hbox.add_theme_constant_override("separation", 5)
	_squad_dock_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_vbox.add_child(_squad_dock_hbox)

	_synergy_dock_hbox = HBoxContainer.new()
	_synergy_dock_hbox.add_theme_constant_override("separation", 5)
	_synergy_dock_hbox.visible = false
	_synergy_dock_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_vbox.add_child(_synergy_dock_hbox)

	# --- BOTTOM-CENTER: Skill & Ultimate Cards ---
	var adata := GameState.get_animal_data()
	var center_skill_hbox := HBoxContainer.new()
	center_skill_hbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	center_skill_hbox.offset_bottom = -14.0
	center_skill_hbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center_skill_hbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	center_skill_hbox.add_theme_constant_override("separation", 12)
	center_skill_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_skill_hbox)
	_center_skill_hbox = center_skill_hbox

	var sk_panel := PanelContainer.new()
	sk_panel.custom_minimum_size = Vector2(238, 0)
	sk_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sk_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.95), UITheme.OUTLINE, 16, 3, 4, 10, 8))
	center_skill_hbox.add_child(sk_panel)
	_sk_panel = sk_panel
	var sk_v := VBoxContainer.new()
	sk_v.add_theme_constant_override("separation", 4)
	sk_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sk_panel.add_child(sk_v)
	_skill_btn = Button.new()
	_skill_btn.text = "%s [%s] %s" % [adata["skill_icon"], GameState.get_action_key_label("active_skill"), adata["skill_name"]]
	_skill_btn.clip_text = true
	_skill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mark_no_focus_hud_btn(_skill_btn)
	UITheme.style_button(_skill_btn, UITheme.SKY, UITheme.TEXT_MAIN, 12, false)
	_skill_btn.pressed.connect(func(): skill_pressed.emit())
	sk_v.add_child(_skill_btn)
	_skill_cd_bar = ProgressBar.new()
	_skill_cd_bar.custom_minimum_size = Vector2(0, 10)
	_skill_cd_bar.show_percentage = false
	_skill_cd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sk_fill := StyleBoxFlat.new()
	sk_fill.bg_color = UITheme.SKY_DARK
	sk_fill.set_corner_radius_all(5)
	_skill_cd_bar.add_theme_stylebox_override("fill", sk_fill)
	sk_v.add_child(_skill_cd_bar)

	var ult_panel := PanelContainer.new()
	ult_panel.custom_minimum_size = Vector2(252, 0)
	ult_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.95), UITheme.OUTLINE, 16, 3, 4, 10, 8))
	center_skill_hbox.add_child(ult_panel)
	_ult_panel = ult_panel
	var ult_v := VBoxContainer.new()
	ult_v.add_theme_constant_override("separation", 4)
	ult_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult_panel.add_child(ult_v)
	_ult_btn = Button.new()
	_ult_btn.text = "%s [%s] %s (0%%)" % [adata["ult_icon"], GameState.get_action_key_label("ultimate_skill"), adata["ult_name"]]
	_ult_btn.clip_text = true
	_ult_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mark_no_focus_hud_btn(_ult_btn)
	UITheme.style_button(_ult_btn, UITheme.PINK, UITheme.TEXT_MAIN, 12, false)
	_ult_btn.pressed.connect(func(): ult_pressed.emit())
	ult_v.add_child(_ult_btn)
	_ult_bar = ProgressBar.new()
	_ult_bar.custom_minimum_size = Vector2(0, 10)
	_ult_bar.max_value = 100.0
	_ult_bar.show_percentage = false
	_ult_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var u_fill := StyleBoxFlat.new()
	u_fill.bg_color = UITheme.CORAL
	u_fill.set_corner_radius_all(5)
	_ult_bar.add_theme_stylebox_override("fill", u_fill)
	ult_v.add_child(_ult_bar)

	# --- BOTTOM-RIGHT: Kinetic Momentum Pill ---
	var mom_panel := PanelContainer.new()
	mom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	mom_panel.offset_left = -220.0
	mom_panel.offset_top = -62.0
	mom_panel.offset_right = -16.0
	mom_panel.offset_bottom = -14.0
	mom_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mom_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	mom_panel.custom_minimum_size = Vector2(204, 0)
	mom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mom_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.94), UITheme.OUTLINE, 14, 2, 3, 12, 8))
	add_child(mom_panel)
	_mom_panel = mom_panel

	var mom_v := VBoxContainer.new()
	mom_v.add_theme_constant_override("separation", 5)
	mom_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mom_panel.add_child(mom_v)
	_momentum_label = Label.new()
	_momentum_label.text = I18n.t("⚡ 暴走动能 100%", "⚡ Momentum 100%")
	_momentum_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_momentum_label.clip_text = true
	_momentum_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_momentum_label.add_theme_font_size_override("font_size", 12)
	_momentum_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	_momentum_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mom_v.add_child(_momentum_label)
	_momentum_bar = ProgressBar.new()
	_momentum_bar.custom_minimum_size = Vector2(0, 10)
	_momentum_bar.max_value = 100.0
	_momentum_bar.value = 85.0
	_momentum_bar.show_percentage = false
	_momentum_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_momentum_fill = StyleBoxFlat.new()
	_momentum_fill.bg_color = Color("#4FB894")
	_momentum_fill.set_corner_radius_all(5)
	_momentum_bar.add_theme_stylebox_override("fill", _momentum_fill)
	mom_v.add_child(_momentum_bar)

	# --- NEARBY INTERACTABLE PILL (Supply Van / Street Shrine) ---
	_interact_panel = PanelContainer.new()
	_interact_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_panel.offset_bottom = -96.0
	_interact_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_interact_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_interact_panel.visible = false
	_interact_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3", 0.97), UITheme.MINT_DARK, 16, 3, 5, 16, 7))
	add_child(_interact_panel)
	_interact_label = Label.new()
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.add_theme_font_size_override("font_size", 14)
	_interact_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	_interact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_panel.add_child(_interact_label)

	# --- ACHIEVEMENT TOAST BANNER ---
	var toast_box := MarginContainer.new()
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_box.add_theme_constant_override("margin_top", 122)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	_toast_margin = toast_box
	var toast_c := CenterContainer.new()
	toast_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_child(toast_c)
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC", 0.97), Color("#FFB703"), 18, 3, 6, 18, 8))
	toast_c.add_child(_toast_panel)
	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", UITheme.OUTLINE)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)

	# --- FIRST-RUN 3-STEP ONBOARDING PILL ---
	if SaveManager == null or not bool(SaveManager.get_setting("tutorial_done", false)):
		tutorial_step = 0
		var tut_margin := MarginContainer.new()
		tut_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		tut_margin.add_theme_constant_override("margin_top", 104)
		tut_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tut_margin)
		_tut_margin = tut_margin
		var tut_c := CenterContainer.new()
		tut_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tut_margin.add_child(tut_c)
		_tutorial_panel = PanelContainer.new()
		_tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tutorial_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3", 0.96), UITheme.MINT_DARK, 14, 2, 4, 16, 6))
		tut_c.add_child(_tutorial_panel)
		_tutorial_label = Label.new()
		_tutorial_label.add_theme_font_size_override("font_size", 13)
		_tutorial_label.add_theme_color_override("font_color", UITheme.OUTLINE)
		_tutorial_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tutorial_panel.add_child(_tutorial_label)
		_refresh_tutorial_text()

	sync_aim_button()
	sync_audio_buttons()
	if I18n != null and not I18n.language_changed.is_connected(_on_lang_changed):
		I18n.language_changed.connect(_on_lang_changed)


func _exit_tree() -> void:
	if I18n != null and I18n.language_changed.is_connected(_on_lang_changed):
		I18n.language_changed.disconnect(_on_lang_changed)


func _on_lang_changed(_new_lang: String) -> void:
	_hud_cache.clear()
	_last_hp_i = -1
	_last_esc_state = -1
	_last_combo_state = -1
	_last_db_zone = -1
	_last_sk_ready = -1
	_last_ult_ui_state = -1
	_last_inter_id = -1
	_last_mom_zone = -1
	_last_boss_id = -1
	_last_buff_aid = ""
	if _pause_btn != null:
		_pause_btn.text = I18n.t("⏸ 暂停", "⏸ Pause")
	sync_aim_button()
	sync_audio_buttons()
	_refresh_tutorial_text()
	rebuild_squad_dock()
	update_hud()


func queue_toast(ach_data: Dictionary) -> void:
	_toast_queue.append(ach_data)


func step_toast(delta: float) -> void:
	if _toast_panel == null:
		return
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _toast_timer <= 0.0 and _toast_queue.size() > 0:
		var item: Dictionary = _toast_queue.pop_front()
		_toast_label.text = I18n.t("🏆 成就解锁：%s %s（+%d 🌻阳光花朵！）", "🏆 Trophy Unlocked: %s %s (+%d 🌻!)") % [item["icon"], I18n.tx(item["title"]), int(item["reward"])]
		_toast_panel.visible = true
		_update_banner_bounds(_get_viewport_width())
		UIAnimator.punch(_toast_panel, 1.15, 0.30)
		_toast_timer = 3.2


func punch_combo() -> void:
	if _combo_panel != null:
		UIAnimator.punch(_combo_panel, 1.24, 0.22)


func _get_viewport_width() -> float:
	var vw: float = size.x
	if vw <= 1.0 and is_inside_tree():
		vw = get_viewport_rect().size.x
	if vw <= 1.0:
		vw = 1280.0
	return vw


func _apply_hud_btn_responsive_style(btn: Button, is_n: bool, normal_font: int = 14) -> void:
	if btn == null:
		return
	var compact_wide := (not is_n) and (_get_viewport_width() < 1280.0)
	var h_pad := 8 if is_n else (12 if compact_wide else 16)
	btn.add_theme_font_size_override("font_size", maxi(11, normal_font - 2) if is_n else normal_font)
	for sb_name in ["normal", "hover", "pressed", "disabled"]:
		var sb := btn.get_theme_stylebox(sb_name)
		if sb is StyleBoxFlat:
			var sbf := sb as StyleBoxFlat
			sbf.content_margin_left = h_pad
			sbf.content_margin_right = h_pad
			sbf.content_margin_top = 7 if is_n else 10
			sbf.content_margin_bottom = 7 if is_n else 10


func _update_bottom_dock_clearance(vw: float, is_n: bool) -> void:
	if _dock_panel == null or _center_skill_hbox == null:
		return
	if not _clearance_dirty and is_equal_approx(vw, _last_clearance_vw):
		return
	_last_clearance_vw = vw
	_clearance_dirty = false
	var dock_w: float = _dock_panel.get_combined_minimum_size().x
	var sk_w: float = maxf(_center_skill_hbox.get_combined_minimum_size().x, 376.0 if is_n else 502.0)
	var sk_x: float = (vw - sk_w) * 0.5
	var lift: int = 1 if (is_n or (16.0 + dock_w + 6.0 > sk_x)) else 0
	if lift == _last_dock_lifted:
		return
	_last_dock_lifted = lift
	_dock_panel.offset_bottom = -98.0 if lift == 1 else -14.0
	if _interact_panel != null:
		_interact_panel.offset_bottom = -176.0 if lift == 1 else -96.0


func _fit_banner_label(lbl: Label, font_size: int, max_lbl_w: float) -> void:
	if lbl == null:
		return
	var f := UITheme.get_font()
	var str_w: float = f.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if f != null else 0.0
	if str_w > max_lbl_w:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size.x = max_lbl_w
	else:
		lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		lbl.custom_minimum_size.x = 0.0


func _update_banner_bounds(vw: float, force: bool = false) -> void:
	var is_n := vw < 1250.0
	var left_clear: int = 248 if is_n else 328
	if _left_vbox != null:
		var lv_w: float = _left_vbox.size.x if _left_vbox.size.x > 1.0 else _left_vbox.custom_minimum_size.x
		var lv_x: float = _left_vbox.global_position.x if _left_vbox.size.x > 1.0 else (8.0 if is_n else 16.0)
		left_clear = maxi(left_clear, int(ceil(lv_x + lv_w)) + 10)
	var right_clear: int = 138
	var tut_txt := _tutorial_label.text if _tutorial_label != null else ""
	var toast_txt := _toast_label.text if _toast_label != null else ""
	if not force and is_equal_approx(vw, _last_banner_vw) and left_clear == _last_tut_left_m and tut_txt == _last_tut_txt and toast_txt == _last_toast_txt:
		return
	_last_banner_vw = vw
	_last_tut_left_m = left_clear
	_last_tut_txt = tut_txt
	_last_toast_txt = toast_txt
	var max_lbl_w: float = maxf(160.0, vw - float(left_clear + right_clear) - 44.0)
	if _tut_margin != null:
		_tut_margin.add_theme_constant_override("margin_left", left_clear)
		_tut_margin.add_theme_constant_override("margin_right", right_clear)
		_fit_banner_label(_tutorial_label, 13, max_lbl_w)
	if _toast_margin != null:
		_toast_margin.add_theme_constant_override("margin_left", left_clear)
		_toast_margin.add_theme_constant_override("margin_right", right_clear)
		_fit_banner_label(_toast_label, 16, max_lbl_w)


func _apply_responsive_layout() -> void:
	var vw: float = _get_viewport_width()
	var narrow: int = 1 if vw < 1250.0 else 0
	var compact_wide: int = 1 if (narrow == 0 and vw < 1280.0) else 0
	_update_banner_bounds(vw)
	if narrow == _last_narrow:
		if compact_wide != _last_compact_wide:
			_last_compact_wide = compact_wide
			_clearance_dirty = true
			for top_btn in [_aim_btn, _bgm_btn, _sfx_btn, _pause_btn]:
				_apply_hud_btn_responsive_style(top_btn, narrow == 1, 14)
		_update_bottom_dock_clearance(vw, narrow == 1)
		return
	_last_narrow = narrow
	_last_compact_wide = compact_wide
	_clearance_dirty = true
	var is_n := narrow == 1
	if _top_margin != null:
		_top_margin.add_theme_constant_override("margin_left", 8 if is_n else 16)
		_top_margin.add_theme_constant_override("margin_right", 8 if is_n else 16)
	if _top_hbox != null:
		_top_hbox.add_theme_constant_override("separation", 6 if is_n else 14)
	if _btn_row != null:
		_btn_row.add_theme_constant_override("separation", 4 if is_n else 8)
	for top_btn in [_aim_btn, _bgm_btn, _sfx_btn, _pause_btn]:
		_apply_hud_btn_responsive_style(top_btn, is_n, 14)
	if _left_vbox != null:
		_left_vbox.custom_minimum_size.x = 225.0 if is_n else 300.0
	if _left_panel != null:
		_left_panel.custom_minimum_size.x = 225.0 if is_n else 300.0
	if _buff_flow != null:
		_buff_flow.custom_minimum_size.x = 225.0 if is_n else 300.0
	if _kills_label != null:
		_kills_label.clip_text = is_n
		_kills_label.add_theme_font_size_override("font_size", 11 if is_n else 12)
	if _esc_panel != null:
		_esc_panel.custom_minimum_size.x = 240.0 if is_n else 420.0
		_esc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_n else Control.SIZE_SHRINK_CENTER
	if _escape_label != null:
		_escape_label.clip_text = true
		_escape_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_escape_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_escape_label.add_theme_font_size_override("font_size", 13 if is_n else 14)
	if _db_label != null:
		_db_label.custom_minimum_size.x = 68.0 if is_n else 82.0
		_db_label.add_theme_font_size_override("font_size", 12 if is_n else 13)
	if _db_bar != null:
		_db_bar.custom_minimum_size.x = 56.0 if is_n else 120.0
	if _db_state_label != null:
		_db_state_label.clip_text = is_n
		_db_state_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_n else Control.SIZE_SHRINK_BEGIN
		_db_state_label.add_theme_font_size_override("font_size", 11 if is_n else 12)
	if _boss_panel != null:
		_boss_panel.custom_minimum_size.x = 240.0 if is_n else 425.0
		_boss_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_n else Control.SIZE_SHRINK_CENTER
	if _boss_name_label != null:
		_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_name_label.clip_text = true
		_boss_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _center_skill_hbox != null:
		_center_skill_hbox.add_theme_constant_override("separation", 6 if is_n else 12)
	if _sk_panel != null:
		_sk_panel.custom_minimum_size.x = 180.0 if is_n else 238.0
	if _ult_panel != null:
		_ult_panel.custom_minimum_size.x = 190.0 if is_n else 252.0
	_apply_hud_btn_responsive_style(_skill_btn, is_n, 13)
	_apply_hud_btn_responsive_style(_ult_btn, is_n, 13)
	if _mom_panel != null:
		var mom_w: float = 165.0 if is_n else 204.0
		_mom_panel.custom_minimum_size.x = mom_w
		_mom_panel.offset_right = -16.0
		_mom_panel.offset_left = -16.0 - mom_w
		_mom_panel.size.x = mom_w
	if _momentum_label != null:
		_momentum_label.clip_text = true
		_momentum_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_momentum_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_momentum_label.add_theme_font_size_override("font_size", 11 if is_n else 12)
	_update_bottom_dock_clearance(vw, is_n)


func sync_aim_button() -> void:
	if _aim_btn == null:
		return
	var k := GameState.get_action_key_label("toggle_aim")
	if k.find("/") >= 0:
		k = k.split("/")[0]
	_aim_btn.text = (I18n.t("🎯 手动 [%s]", "🎯 Manual [%s]") % k) if GameState.manual_aim else (I18n.t("🎯 自动 [%s]", "🎯 Auto [%s]") % k)
	_mark_no_focus_hud_btn(_aim_btn)
	UITheme.style_button(_aim_btn, UITheme.SKY if GameState.manual_aim else UITheme.MINT, UITheme.TEXT_MAIN, 14, false)
	_apply_hud_btn_responsive_style(_aim_btn, _last_narrow == 1, 14)


func sync_audio_buttons() -> void:
	if _bgm_btn != null:
		_bgm_btn.text = I18n.t("🎵 音乐", "🎵 BGM") if AudioSynth.bgm_enabled else I18n.t("🎵 关", "🎵 Off")
		_mark_no_focus_hud_btn(_bgm_btn)
		UITheme.style_button(_bgm_btn, UITheme.CARD_WARM if AudioSynth.bgm_enabled else Color("#E5DDD5"), UITheme.TEXT_MAIN, 14, false)
		_apply_hud_btn_responsive_style(_bgm_btn, _last_narrow == 1, 14)
	if _sfx_btn != null:
		_sfx_btn.text = I18n.t("🔊 音效", "🔊 SFX") if AudioSynth.sfx_enabled else I18n.t("🔇 关", "🔇 Off")
		_mark_no_focus_hud_btn(_sfx_btn)
		UITheme.style_button(_sfx_btn, UITheme.CARD_WARM if AudioSynth.sfx_enabled else Color("#E5DDD5"), UITheme.TEXT_MAIN, 14, false)
		_apply_hud_btn_responsive_style(_sfx_btn, _last_narrow == 1, 14)


func refresh_key_hints() -> void:
	_last_hud_input_device = GameState.last_input_device
	_last_hud_kb_ver = GameState._keybind_version
	_cached_sk_key = GameState.get_action_key_label("active_skill")
	_cached_ult_key = GameState.get_action_key_label("ultimate_skill")
	_cached_inter_key = GameState.get_action_key_label("interact")
	_clearance_dirty = true
	sync_aim_button()
	_refresh_tutorial_text()
	_hud_cache.erase("sk")
	_hud_cache.erase("ult")
	_hud_cache.erase("interact")
	_last_sk_key_seen = ""
	_last_ult_key_seen = ""
	_last_inter_key_seen = ""


func _refresh_tutorial_text() -> void:
	if _tutorial_panel == null or _tutorial_label == null:
		return
	var sk := GameState.get_action_key_label("active_skill")
	var ult := GameState.get_action_key_label("ultimate_skill")
	var alt_tip := "" if GameState.last_input_device == "gamepad" else I18n.t("或右键", "or RMB ")
	match tutorial_step:
		0:
			_tutorial_label.text = I18n.t(
				"💡 新手引导 (1/3)：WASD / 左摇杆走位，按 [%s] %s释放萌宠招牌技！",
				"💡 Tip (1/3): Move with WASD / Stick, press [%s] %sto use your Active Skill!"
			) % [sk, alt_tip]
			_tutorial_panel.visible = true
		1:
			_tutorial_label.text = I18n.t(
				"💡 新手引导 (2/3)：撞飞单车/小黄车砸碎基站护盾，或打爆消防栓降噪≤50dB！",
				"💡 Tip (2/3): Kick bikes/taxis into Noise Towers to break shields, or burst hydrants to ≤50 dB!"
			)
			_tutorial_panel.visible = true
		2:
			_tutorial_label.text = I18n.t(
				"💡 新手引导 (3/3)：满怒气按 [%s] 释放暴走大招！收集 🪙静音币 在幕间补给车大采购！",
				"💡 Tip (3/3): Press [%s] at full Rage for your Ult! Spend 🪙 Coins at Street Supply Vans!"
			) % ult
			_tutorial_panel.visible = true
		_:
			_tutorial_panel.visible = false
	_update_banner_bounds(_get_viewport_width())


func advance_tutorial(to_step: int) -> void:
	if tutorial_step < 0 or to_step <= tutorial_step:
		return
	tutorial_step = to_step
	if tutorial_step >= 3:
		tutorial_step = -1
		if SaveManager != null:
			SaveManager.set_setting("tutorial_done", true)
	_refresh_tutorial_text()


func rebuild_squad_dock() -> void:
	if _squad_dock_hbox == null:
		return
	for c in _squad_dock_hbox.get_children():
		_squad_dock_hbox.remove_child(c)
		c.queue_free()
	var lbl := Label.new()
	lbl.text = I18n.t("🐾小队(%d/%d)", "🐾Squad(%d/%d)") % [GameState.buddies.size(), BalanceConfig.MAX_SQUAD_BUDDIES]
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_squad_dock_hbox.add_child(lbl)
	for bid in GameState.buddies.keys():
		var lv := int(GameState.buddies[bid])
		var bd: Dictionary = DataCatalog.BUDDIES[bid]
		var is_aw := lv >= GameState.MAX_BUDDY_LEVEL
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC") if is_aw else Color("#F7F2EB"), Color("#FFB703") if is_aw else bd["accent"], 9, 2, 0, 6, 3))
		var cl := Label.new()
		cl.text = "%s%s" % [bd["icon"], I18n.t("★觉醒", "★MAX") if is_aw else ("Lv%d" % lv)]
		cl.add_theme_font_size_override("font_size", 11)
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(cl)
		_squad_dock_hbox.add_child(chip)
	if GameState.hero_evolutions.size() > 0:
		var evc := PanelContainer.new()
		evc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF3CC"), Color("#FFB703"), 9, 2, 0, 6, 3))
		var evl := Label.new()
		evl.text = I18n.t("🌟进化×%d", "🌟Evo×%d") % GameState.hero_evolutions.size()
		evl.add_theme_font_size_override("font_size", 11)
		evl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evc.add_child(evl)
		_squad_dock_hbox.add_child(evc)

	if _synergy_dock_hbox != null:
		for c in _synergy_dock_hbox.get_children():
			_synergy_dock_hbox.remove_child(c)
			c.queue_free()
		var pts := GameState.get_archetype_points()
		var active_fusions := GameState.get_active_fusions()
		var active_syns := GameState.get_active_synergies()
		var added := 0
		for arch_id in DataCatalog.ARCHETYPE_ORDER:
			var p: int = int(pts.get(arch_id, 0))
			if p >= BalanceConfig.RESONANCE_TIER_1:
				var ad: Dictionary = DataCatalog.BD_ARCHETYPES[arch_id]
				var is_4 := p >= BalanceConfig.RESONANCE_TIER_2
				var ac := PanelContainer.new()
				ac.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ac.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC") if is_4 else Color("#F5F9FF"), Color("#FFB703") if is_4 else ad["color"], 8, 2, 0, 5, 2))
				var al := Label.new()
				al.text = "%s%d%s" % [ad["icon"], p, "★" if is_4 else ""]
				al.add_theme_font_size_override("font_size", 11)
				al.add_theme_color_override("font_color", UITheme.OUTLINE)
				al.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ac.add_child(al)
				_synergy_dock_hbox.add_child(ac)
				added += 1
		var badge_slots := 0
		for f in DataCatalog.DUO_FUSIONS:
			if String(f["id"]) in active_fusions and badge_slots < 2:
				var fc := PanelContainer.new()
				fc.mouse_filter = Control.MOUSE_FILTER_IGNORE
				fc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF3D6"), f["color"], 8, 2, 0, 6, 2))
				var fl := Label.new()
				fl.text = "💫%s" % I18n.tx(f["name"])
				fl.add_theme_font_size_override("font_size", 11)
				fl.add_theme_color_override("font_color", UITheme.OUTLINE)
				fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				fc.add_child(fl)
				_synergy_dock_hbox.add_child(fc)
				badge_slots += 1
				added += 1
		for syn in DataCatalog.SYNERGIES:
			if String(syn["id"]) in active_syns and badge_slots < 2:
				var sc := PanelContainer.new()
				sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF2DC"), syn["color"], 8, 2, 0, 6, 2))
				var sl := Label.new()
				sl.text = "✨%s" % I18n.tx(syn["name"])
				sl.add_theme_font_size_override("font_size", 11)
				sl.add_theme_color_override("font_color", UITheme.OUTLINE)
				sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sc.add_child(sl)
				_synergy_dock_hbox.add_child(sc)
				badge_slots += 1
				added += 1
		_synergy_dock_hbox.visible = added > 0
	var vw := _get_viewport_width()
	_clearance_dirty = true
	_update_bottom_dock_clearance(vw, vw < 1250.0)


func _set_lbl_if_changed(key: String, lbl: Label, txt: String) -> void:
	if _hud_cache.get(key, "") != txt:
		_hud_cache[key] = txt
		lbl.text = txt


func _set_btn_if_changed(key: String, btn: Button, txt: String) -> void:
	if _hud_cache.get(key, "") != txt:
		_hud_cache[key] = txt
		btn.text = txt


func _set_bar_if_changed(bar: ProgressBar, val: float, max_v: float = -1.0) -> void:
	if max_v > 0.0 and not is_equal_approx(bar.max_value, max_v):
		bar.max_value = max_v
	if not is_equal_approx(bar.value, val):
		bar.value = val


func update_hud() -> void:
	if _arena == null or _arena.player == null:
		return
	if GameState.last_input_device != _last_hud_input_device or GameState._keybind_version != _last_hud_kb_ver or _cached_sk_key == "":
		refresh_key_hints()
	var player := _arena.player
	_set_bar_if_changed(_hp_bar, player.hp, player.max_hp)
	var hp_i := int(ceil(player.hp))
	var mhp_i := int(round(player.max_hp))
	var sh_i := int(round(player.shield))
	if hp_i != _last_hp_i or mhp_i != _last_mhp_i or sh_i != _last_sh_i:
		_last_hp_i = hp_i
		_last_mhp_i = mhp_i
		_last_sh_i = sh_i
		var sh_txt := (I18n.t(" (+%d盾)", " (+%d SH)") % sh_i) if sh_i >= 1 else ""
		_set_lbl_if_changed("hp", _hp_label, "❤️ %d / %d%s" % [hp_i, mhp_i, sh_txt])

	_set_bar_if_changed(_xp_bar, GameState.xp, GameState.xp_to_next)
	var q_drafts := GameState.pending_drafts + GameState.pending_chest_drafts + GameState.pending_evo_drafts
	if GameState.level != _last_lvl_i or q_drafts != _last_lvl_q:
		_last_lvl_i = GameState.level
		_last_lvl_q = q_drafts
		_set_lbl_if_changed("lvl", _level_label, ("Lv.%d · 🎁×%d" % [GameState.level, q_drafts]) if q_drafts > 0 else ("Lv.%d" % GameState.level))
	if _grace_panel != null:
		var is_raging := player.is_raging_visual()
		var show_grace := q_drafts > 0 and (_arena._draft_grace_timer > 0.0 or is_raging)
		var g_vis := 1 if show_grace else 0
		if g_vis != _last_grace_vis:
			_last_grace_vis = g_vis
			_grace_panel.visible = show_grace
		if show_grace:
			if q_drafts > _last_grace_q:
				UIAnimator.punch(_grace_panel, 1.08, 0.20)
			var g_mode := 2 if is_raging else (1 if (GameState.pending_evo_drafts > 0 or GameState.pending_chest_drafts > 0) else 0)
			var wait_s := _grace_bar.max_value if g_mode == 2 else (maxf(0.0, _arena._draft_grace_timer - 1.5) if g_mode == 1 else _arena._draft_grace_timer)
			var wait_10 := int(round(wait_s * 10.0))
			if g_mode != _last_grace_mode or wait_10 != _last_grace_t10 or q_drafts != _last_grace_q2:
				_last_grace_mode = g_mode
				_last_grace_t10 = wait_10
				_last_grace_q2 = q_drafts
				if g_mode == 2:
					_set_lbl_if_changed("grace", _grace_label, I18n.t("🌟 大招结束后开启选卡 (🎁×%d)", "🌟 Draft opens after Ult (🎁×%d)") % q_drafts)
				elif g_mode == 1:
					_set_lbl_if_changed("grace", _grace_label, I18n.t("✨ 进化/宝箱 %.1fs 后开启 (🎁×%d)", "✨ Evo/Chest in %.1fs (🎁×%d)") % [wait_s, q_drafts])
				else:
					_set_lbl_if_changed("grace", _grace_label, I18n.t("⭐ 升级选卡 %.1fs 后开启 (🎁×%d)", "⭐ Level-Up Draft in %.1fs (🎁×%d)") % [wait_s, q_drafts])
			_set_bar_if_changed(_grace_bar, _grace_bar.max_value if g_mode == 2 else clampf(wait_s, 0.0, _grace_bar.max_value))
		_last_grace_q = q_drafts

	if _buff_pills.size() > 0:
		if _last_buff_stamp.size() != 12:
			_last_buff_stamp.resize(12)
			_last_buff_stamp.fill(-999)
		var aid := GameState.animal_id
		var s0 := player.shiba_anger_stacks
		var s1 := int(round(player.shiba_anger_decay * 10.0))
		var s2 := player.hamster_cheek_puff
		var s3 := player.hamster_bubble_count % 20
		var s4 := 1 if player.capy_passive_cd <= 0.0 else 0
		var s5 := int(round(player.capy_passive_cd * 10.0))
		var s6 := 0 if player.cat_shadow_buff_timer <= 0.0 else (1 + int(round(player.cat_shadow_buff_timer * 10.0)))
		var s7 := 0 if player.onsen_active_timer <= 0.0 else (1 + int(round(player.onsen_active_timer * 10.0)))
		var s8 := 0 if player.shield < 1.0 else (1 + int(round(player.shield)))
		var s9 := 0 if player.boba_buff_timer <= 0.0 else (1 + int(round(player.boba_buff_timer * 10.0)))
		var s10 := 0 if player.hydrant_buff_timer <= 0.0 else (1 + int(round(player.hydrant_buff_timer * 10.0)))
		var s11 := 0 if player.cherry_tailwind_timer <= 0.0 else (1 + int(round(player.cherry_tailwind_timer * 10.0)))
		var buff_dirty := (
			aid != _last_buff_aid
			or _last_buff_stamp[0] != s0 or _last_buff_stamp[1] != s1 or _last_buff_stamp[2] != s2
			or _last_buff_stamp[3] != s3 or _last_buff_stamp[4] != s4 or _last_buff_stamp[5] != s5
			or _last_buff_stamp[6] != s6 or _last_buff_stamp[7] != s7 or _last_buff_stamp[8] != s8
			or _last_buff_stamp[9] != s9 or _last_buff_stamp[10] != s10 or _last_buff_stamp[11] != s11
		)
		if buff_dirty:
			_last_buff_aid = aid
			_last_buff_stamp[0] = s0; _last_buff_stamp[1] = s1; _last_buff_stamp[2] = s2
			_last_buff_stamp[3] = s3; _last_buff_stamp[4] = s4; _last_buff_stamp[5] = s5
			_last_buff_stamp[6] = s6; _last_buff_stamp[7] = s7; _last_buff_stamp[8] = s8
			_last_buff_stamp[9] = s9; _last_buff_stamp[10] = s10; _last_buff_stamp[11] = s11
			var buffs_d := player.get_hud_buffs()
			var active_list: Array = buffs_d.get("active", [])
			var n_act := mini(active_list.size(), _buff_pills.size())
			for bi in range(_buff_pills.size()):
				var slot: Dictionary = _buff_pills[bi]
				var pnl: PanelContainer = slot["panel"]
				if bi < n_act:
					var binfo: Dictionary = active_list[bi]
					var bid := String(binfo.get("id", ""))
					var btxt := String(binfo.get("text", ""))
					var bcol: Color = binfo.get("color", Color("#FFB703"))
					if not pnl.visible:
						pnl.visible = true
					var lbl: Label = slot["label"]
					if lbl.text != btxt:
						lbl.text = btxt
					if String(slot["last_id"]) != bid or (slot["last_color"] as Color) != bcol:
						slot["last_id"] = bid
						slot["last_color"] = bcol
						var st: StyleBoxFlat = slot["style"]
						st.border_color = bcol
						st.bg_color = Color(lerpf(1.0, bcol.r, 0.10), lerpf(1.0, bcol.g, 0.10), lerpf(1.0, bcol.b, 0.10), 0.94)
				elif pnl.visible:
					pnl.visible = false

	if GameState.total_kills != _last_kills_k or GameState.towers_smashed != _last_kills_t or GameState.quiet_coins != _last_kills_c or GameState.game_mode != _last_kills_mode:
		_last_kills_k = GameState.total_kills
		_last_kills_t = GameState.towers_smashed
		_last_kills_c = GameState.quiet_coins
		_last_kills_mode = GameState.game_mode
		if GameState.game_mode == "endless":
			_set_lbl_if_changed("kills", _kills_label, "💥 %d   📢 %d   🪙 %d" % [GameState.total_kills, GameState.towers_smashed, GameState.quiet_coins])
		else:
			_set_lbl_if_changed("kills", _kills_label, "💥 %d   📢 %d/%d   🪙 %d" % [GameState.total_kills, GameState.towers_smashed, GameState.TARGET_TOWERS, GameState.quiet_coins])

	var total_sec := int(GameState.elapsed_time)
	if int(_hud_cache.get("sec", -1)) != total_sec:
		_hud_cache["sec"] = total_sec
		_time_label.text = "%02d:%02d" % [total_sec / 60, total_sec % 60]

	_set_bar_if_changed(_escape_bar, GameState.escape_progress)
	var mid_alive := _arena._mid_boss_ref != null and is_instance_valid(_arena._mid_boss_ref) and not _arena._mid_boss_ref.dead
	var esc_state := 4 if _arena._extraction_active else (3 if _arena._boss_spawned else (2 if _arena._pre_final_boss_pending else (1 if mid_alive else 0)))
	var loop_towers := (GameState.towers_smashed % GameState.TARGET_TOWERS) if GameState.game_mode == "endless" else GameState.towers_smashed
	var bname := (_arena._boss_ref.boss_title if (_arena._boss_ref != null and is_instance_valid(_arena._boss_ref)) else I18n.t("终极噪音 Boss", "Final Noise Boss")) if esc_state == 3 else ""
	if esc_state != _last_esc_state or loop_towers != _last_esc_towers or _arena._current_spatial_biome != _last_esc_biome or GameState.endless_loops != _last_esc_loops or GameState.game_mode != _last_esc_mode or bname != _last_esc_bname:
		_last_esc_state = esc_state
		_last_esc_towers = loop_towers
		_last_esc_biome = _arena._current_spatial_biome
		_last_esc_loops = GameState.endless_loops
		_last_esc_mode = GameState.game_mode
		_last_esc_bname = bname
		var mode_tag := ""
		if GameState.game_mode == "hard":
			mode_tag = I18n.t("🔥狂飙 · ", "🔥Hard · ")
		elif GameState.game_mode == "endless":
			mode_tag = I18n.t("♾️第%d轮 · ", "♾️Loop %d · ") % (GameState.endless_loops + 1)
		match esc_state:
			4:
				_set_lbl_if_changed("esc", _escape_label, I18n.t("%s🌻 城市已静音！冲入阳光大草地传送门!!", "%s🌻 City Silenced! Dash into the Meadow Portal!!") % mode_tag)
			3:
				_set_lbl_if_changed("esc", _escape_label, I18n.t("%s🌻 城市出口！击败 %s！", "%s🌻 City Exit! Defeat %s!") % [mode_tag, bname])
			2:
				_set_lbl_if_changed("esc", _escape_label, I18n.t("%s🚚 决战整备中！逛完第3幕补给车迎战终极 Boss！", "%s🚚 Final Prep! Visit Act 3 Supply Van before Boss!") % mode_tag)
			1:
				_set_lbl_if_changed("esc", _escape_label, I18n.t("%s🚜 第2幕守门战！击败中段 Boss 解锁补给车！", "%s🚜 Act 2 Gatekeeper! Defeat Mid-Boss for Supply Van!") % mode_tag)
			_:
				var act_num := clampi((loop_towers / BalanceConfig.TOWERS_PER_ACT) + 1, 1, 3)
				_set_lbl_if_changed("esc", _escape_label, I18n.t("%s第%d幕 · %s (基站 %d/%d)", "%sAct %d · %s (Towers %d/%d)") % [mode_tag, act_num, BalanceConfig.get_biome_name(_arena._current_spatial_biome), loop_towers, GameState.TARGET_TOWERS])

	var fever_on := _arena.is_fever_active()
	var combo_state := 2 if fever_on else (1 if _arena.combo_count >= 3 else 0)
	if combo_state != _last_combo_state or (combo_state > 0 and _arena.combo_count != _last_combo_cnt):
		_last_combo_state = combo_state
		_last_combo_cnt = _arena.combo_count
		if combo_state == 2:
			if not _combo_panel.visible:
				_combo_panel.visible = true
			_set_lbl_if_changed("combo", _combo_label, I18n.t("🔥 FEVER! %d 连击!", "🔥 FEVER! %d COMBO!") % maxi(_arena.combo_count, 1))
		elif combo_state == 1:
			if not _combo_panel.visible:
				_combo_panel.visible = true
			_set_lbl_if_changed("combo", _combo_label, I18n.t("🔥 %d 连击!", "🔥 %d COMBO!") % _arena.combo_count)
		elif _combo_panel.visible:
			_combo_panel.visible = false

	_set_bar_if_changed(_db_bar, _arena.city_db)
	var db_i := int(round(_arena.city_db))
	if db_i != _last_db_i:
		_last_db_i = db_i
		_set_lbl_if_changed("db", _db_label, "🔊 %d dB" % db_i)
	var db_zone := 2 if _arena.city_db >= BalanceConfig.DB_FEVER_THRESHOLD else (0 if _arena.city_db <= BalanceConfig.DB_QUIET_THRESHOLD else 1)
	if db_zone != _last_db_zone:
		_last_db_zone = db_zone
		match db_zone:
			2:
				_db_bar.add_theme_stylebox_override("fill", _db_fill_red)
				_db_state_label.text = I18n.t("🔴警报(暴击/怒气↑)", "🔴Alert(Crit/Rage↑)")
				_db_state_label.add_theme_color_override("font_color", Color("#D93848"))
			0:
				_db_bar.add_theme_stylebox_override("fill", _db_fill_green)
				_db_state_label.text = I18n.t("🍃静音破防(破盾!)", "🍃Quiet(Break!)")
				_db_state_label.add_theme_color_override("font_color", Color("#3EA065"))
			_:
				_db_bar.add_theme_stylebox_override("fill", _db_fill_yellow)
				_db_state_label.text = I18n.t("街区喧闹", "Bustling")
				_db_state_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)

	var active_boss: NoiseEnemy = null
	if _arena._boss_ref != null and is_instance_valid(_arena._boss_ref) and not _arena._boss_ref.dead:
		active_boss = _arena._boss_ref
	elif _arena._mid_boss_ref != null and is_instance_valid(_arena._mid_boss_ref) and not _arena._mid_boss_ref.dead:
		active_boss = _arena._mid_boss_ref
	if active_boss != null:
		if not _boss_panel.visible:
			_boss_panel.visible = true
		var b_id := active_boss.get_instance_id()
		var bhp_i := int(ceil(active_boss.hp))
		var bmhp_i := int(round(active_boss.max_hp))
		if b_id != _last_boss_id or bhp_i != _last_boss_hp or bmhp_i != _last_boss_mhp:
			_last_boss_id = b_id
			_last_boss_hp = bhp_i
			_last_boss_mhp = bmhp_i
			_set_lbl_if_changed("boss", _boss_name_label, "%s (%d / %d)" % [active_boss.boss_title, bhp_i, bmhp_i])
		_set_bar_if_changed(_boss_hp_bar, active_boss.hp, active_boss.max_hp)
	elif _boss_panel.visible:
		_boss_panel.visible = false
		_last_boss_id = -1

	var adata := GameState.get_animal_data()
	var sk_key := _cached_sk_key
	var ult_key := _cached_ult_key
	var sk_ready := player.skill_cooldown <= 0.0
	var sk_ready_i := 1 if sk_ready else 0
	var sk_cd10 := 0 if sk_ready else int(ceil(player.skill_cooldown * 10.0))
	_set_bar_if_changed(_skill_cd_bar, player.skill_max_cooldown - player.skill_cooldown, maxf(0.1, player.skill_max_cooldown))
	if sk_ready_i != _last_sk_ready or sk_cd10 != _last_sk_cd10 or sk_key != _last_sk_key_seen:
		if sk_ready_i != _last_sk_ready:
			_skill_btn.disabled = not sk_ready
		_last_sk_ready = sk_ready_i
		_last_sk_cd10 = sk_cd10
		_last_sk_key_seen = sk_key
		_set_btn_if_changed("sk", _skill_btn, "%s [%s] %s %s" % [adata["skill_icon"], sk_key, I18n.tx(adata["skill_name"]), I18n.t("就绪!", "READY!") if sk_ready else ("(%.1fs)" % player.skill_cooldown)])

	var ult_active := player.is_raging_visual()
	var ult_cd := player.ult_hard_cooldown > 0.0
	var ult_ready := (not ult_active) and (not ult_cd) and (player.rage >= player.max_rage)
	var ult_state := 3 if ult_active else (2 if ult_cd else (1 if ult_ready else 0))
	var ult_ready_i := 1 if ult_ready else 0
	var ult_cd10 := int(ceil(player.ult_hard_cooldown * 10.0)) if ult_cd else 0
	var ult_rage_i := int(floor(player.rage))
	if ult_active:
		_set_bar_if_changed(_ult_bar, 100.0)
	elif ult_cd:
		_set_bar_if_changed(_ult_bar, (1.0 - player.ult_hard_cooldown / BalanceConfig.ULT_HARD_COOLDOWN) * 100.0)
	else:
		_set_bar_if_changed(_ult_bar, player.rage)
	if ult_state != _last_ult_ui_state or ult_cd10 != _last_ult_cd10 or ult_rage_i != _last_ult_rage or ult_key != _last_ult_key_seen:
		_last_ult_cd10 = ult_cd10
		_last_ult_rage = ult_rage_i
		_last_ult_key_seen = ult_key
		if ult_active:
			_set_btn_if_changed("ult", _ult_btn, I18n.t("%s 暴走释放中!!", "%s RAMPAGING!!") % adata["ult_icon"])
		elif ult_cd:
			_set_btn_if_changed("ult", _ult_btn, I18n.t("⏳ 大招冷却 (%.1fs)", "⏳ Ult CD (%.1fs)") % player.ult_hard_cooldown)
		else:
			_set_btn_if_changed("ult", _ult_btn, "%s [%s] %s %s" % [adata["ult_icon"], ult_key, I18n.tx(adata["ult_name"]), I18n.t("✨可释放!!", "✨READY!!") if ult_ready else ("(%d%%)" % ult_rage_i)])
	if ult_ready_i != _last_ult_ready_btn:
		_last_ult_ready_btn = ult_ready_i
		_ult_btn.disabled = not ult_ready
	if ult_state != _last_ult_ui_state:
		_last_ult_ui_state = ult_state
		var col := UITheme.BUTTER if (ult_state == 1 or ult_state == 3) else (Color("#E0D5C8") if ult_state == 2 else UITheme.PINK)
		_mark_no_focus_hud_btn(_ult_btn)
		UITheme.style_button(_ult_btn, col, UITheme.TEXT_MAIN, 12, false)
		_apply_hud_btn_responsive_style(_ult_btn, _last_narrow == 1, 13)
		if ult_state == 1:
			UIAnimator.punch(_ult_btn, 1.15, 0.28)

	# Nearby Interactable Pill (Supply Van / Street Shrine)
	if _interact_panel != null and _interact_label != null:
		var iprop: ArenaProp = _arena.get_nearby_interact_prop() if _arena.has_method("get_nearby_interact_prop") else null
		if iprop != null and is_instance_valid(iprop) and not _arena._draft_open and not _arena._shop_open and not _arena._shrine_open and not _arena._paused and not _arena._run_ended:
			var iid := iprop.get_instance_id()
			var ik := _cached_inter_key
			if iid != _last_inter_id or iprop.prop_type != _last_inter_type or GameState.quiet_coins != _last_inter_coins or ik != _last_inter_key_seen:
				_last_inter_id = iid
				_last_inter_type = iprop.prop_type
				_last_inter_coins = GameState.quiet_coins
				_last_inter_key_seen = ik
				var key_hint := ("[%s]" % ik) if (GameState.last_input_device == "gamepad" or ik == "Y") else ("[%s/Y]" % ik)
				if iprop.prop_type == "supply_van":
					_set_lbl_if_changed("interact", _interact_label, I18n.t("🚚 按 %s 打开街头补给车 (🪙%d)", "🚚 Press %s for Supply Van (🪙%d)") % [key_hint, GameState.quiet_coins])
				else:
					_set_lbl_if_changed("interact", _interact_label, I18n.t("🔮 按 %s 祈愿黑市神龛", "🔮 Press %s to Pray at Shrine") % key_hint)
			if not _interact_panel.visible:
				_interact_panel.visible = true
		elif _interact_panel.visible:
			_interact_panel.visible = false
			_last_inter_id = -1

	# Dynamic non-overlapping vertical stacking for top-center banners (below esc_panel & _boss_panel)
	var hud_vw := _get_viewport_width()
	if (_tutorial_panel != null and _tutorial_panel.visible) or (_toast_panel != null and _toast_panel.visible) or not is_equal_approx(hud_vw, _last_banner_vw):
		_update_banner_bounds(hud_vw)
	if _clearance_dirty or not is_equal_approx(hud_vw, _last_clearance_vw):
		_update_bottom_dock_clearance(hud_vw, hud_vw < 1250.0)
	var stack_y := 104
	if _esc_panel != null:
		var esc_bot := int(_esc_panel.global_position.y + _esc_panel.size.y)
		if esc_bot > 20:
			stack_y = maxi(stack_y, esc_bot + 6)
	if _boss_panel != null and _boss_panel.visible:
		var boss_bot := int(_boss_panel.global_position.y + _boss_panel.size.y)
		if boss_bot > 20:
			stack_y = maxi(stack_y, boss_bot + 6)
		else:
			stack_y = maxi(stack_y, 168)
	if _tut_margin != null:
		if stack_y != _last_tut_y:
			_last_tut_y = stack_y
			_tut_margin.add_theme_constant_override("margin_top", stack_y)
		if _tutorial_panel != null and _tutorial_panel.visible:
			stack_y += maxi(32, int(_tutorial_panel.size.y)) + 6
	if _toast_margin != null and stack_y != _last_toast_y:
		_last_toast_y = stack_y
		_toast_margin.add_theme_constant_override("margin_top", stack_y)

	if _momentum_bar != null and _momentum_label != null:
		var m_pct := int(round(player.momentum * 100.0))
		_set_bar_if_changed(_momentum_bar, player.momentum * 100.0)
		var m_zone := 0 if player.stationary_time >= 1.3 else (2 if player.momentum >= 0.75 else 1)
		if m_zone != _last_mom_zone or m_pct != _last_mom_pct:
			_last_mom_zone = m_zone
			_last_mom_pct = m_pct
			if m_zone == 0:
				_set_lbl_if_changed("mom", _momentum_label, I18n.t("⚠️ 站桩衰减! 快跑! (%d%%)", "⚠️ Stalling! Keep Moving! (%d%%)") % m_pct)
			elif m_zone == 2:
				_set_lbl_if_changed("mom", _momentum_label, I18n.t("⚡ 暴走动能 满速 (%d%%)", "⚡ Momentum MAX (%d%%)") % m_pct)
			else:
				_set_lbl_if_changed("mom", _momentum_label, I18n.t("⚡ 暴走动能 (%d%%)", "⚡ Momentum (%d%%)") % m_pct)
		if int(_hud_cache.get("m_zone", -1)) != m_zone:
			_hud_cache["m_zone"] = m_zone
			if m_zone == 0:
				_momentum_label.add_theme_color_override("font_color", Color("#D93848"))
				if _momentum_fill != null: _momentum_fill.bg_color = Color("#FF5964")
			elif m_zone == 2:
				_momentum_label.add_theme_color_override("font_color", Color("#3B8F63"))
				if _momentum_fill != null: _momentum_fill.bg_color = Color("#4FB894")
			else:
				_momentum_label.add_theme_color_override("font_color", UITheme.OUTLINE)
				if _momentum_fill != null: _momentum_fill.bg_color = Color("#F5B700")

	_compass_frame += 1
	if _compass_overlay != null and (_compass_frame % 2 == 0):
		_compass_overlay.queue_redraw()


func _draw_compass_indicators() -> void:
	if _compass_overlay == null or _arena == null or _arena.player == null or _arena.camera == null:
		return
	var vp := _compass_overlay.size
	var half := vp * 0.5
	var f := UITheme.get_font()
	var cam_center := _arena.camera.get_screen_center_position()
	var cam_zoom := _arena.camera.zoom

	_compass_targets.clear()
	var has_active_boss := false
	if _arena._boss_ref != null and is_instance_valid(_arena._boss_ref) and not _arena._boss_ref.dead:
		_compass_targets.append({"pos": _arena._boss_ref.position, "label": I18n.t("🔥 终极Boss", "🔥 Final Boss"), "col": Color("#FF5964")})
		has_active_boss = true
	elif _arena._mid_boss_ref != null and is_instance_valid(_arena._mid_boss_ref) and not _arena._mid_boss_ref.dead:
		_compass_targets.append({"pos": _arena._mid_boss_ref.position, "label": I18n.t("🚜 中段Boss", "🚜 Mid-Boss"), "col": Color("#FFB703")})
		has_active_boss = true

	for pr in _arena._special_props:
		if not is_instance_valid(pr) or pr.destroyed:
			continue
		match pr.prop_type:
			"noise_tower":
				if not has_active_boss:
					_compass_targets.append({"pos": pr.position, "label": I18n.t("📢 噪音基站", "📢 Noise Tower"), "col": Color("#FF7A6B")})
			"supply_van":
				if pr.uses_left > 0:
					_compass_targets.append({"pos": pr.position, "label": I18n.t("🚚 补给商店", "🚚 Supply Van"), "col": Color("#4FB894")})
			"street_shrine":
				if pr.uses_left > 0:
					_compass_targets.append({"pos": pr.position, "label": I18n.t("🔮 黑市神龛", "🔮 Street Shrine"), "col": Color("#B983FF")})
			"extraction_gate":
				_compass_targets.append({"pos": pr.position, "label": I18n.t("🌻 阳光草地", "🌻 Sunny Meadow"), "col": Color("#64C987")})
	if _arena.swarm_director != null and not _arena.swarm_director.active_event_marker.is_empty():
		var mk: Dictionary = _arena.swarm_director.active_event_marker
		_compass_targets.append({"pos": mk["pos"], "label": String(mk["label"]), "col": mk["col"]})
	for pk in _arena._pickups:
		if is_instance_valid(pk) and pk.kind == "chest":
			_compass_targets.append({"pos": pk.position, "label": I18n.t("✨ 觉醒宝箱", "✨ Rampage Chest"), "col": Color("#FFB703")})

	for tg in _compass_targets:
		var world_rel: Vector2 = tg["pos"] - cam_center
		var screen_rel := Vector2(world_rel.x * cam_zoom.x, world_rel.y * cam_zoom.y)
		if absf(screen_rel.x) < half.x - 45.0 and absf(screen_rel.y) < half.y - 45.0:
			continue
		var dir := screen_rel.normalized()
		var margin_x := half.x - 68.0
		var margin_y := half.y - 98.0
		var sx := margin_x / maxf(absf(dir.x), 0.001)
		var sy := margin_y / maxf(absf(dir.y), 0.001)
		var edge_pos := half + dir * minf(sx, sy)
		var col: Color = tg["col"]

		CartoonRenderer.draw_outlined_circle(_compass_overlay, edge_pos, 20.0, col, 3.0)
		var tip := edge_pos + dir * 28.0
		var perp := Vector2(-dir.y, dir.x) * 10.0
		_compass_arrow_pts[0] = tip
		_compass_arrow_pts[1] = edge_pos + dir * 14.0 + perp
		_compass_arrow_pts[2] = edge_pos + dir * 14.0 - perp
		CartoonRenderer.draw_outlined_poly(_compass_overlay, _compass_arrow_pts, Color("#FFD166"), 2.2)

		var dist_m := int(world_rel.length() / 22.0)
		var txt := "%s %dm" % [tg["label"], dist_m]
		var tsz: Vector2
		if _compass_sz_cache.has(txt):
			tsz = _compass_sz_cache[txt]
		else:
			if _compass_sz_cache.size() > 128:
				_compass_sz_cache.clear()
			tsz = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			_compass_sz_cache[txt] = tsz
		var lp := edge_pos + Vector2(-tsz.x * 0.5, 34.0)
		lp.x = clampf(lp.x, 12.0, vp.x - tsz.x - 12.0)
		lp.y = clampf(lp.y, 90.0, vp.y - 80.0)
		CartoonRenderer.draw_outlined_rounded_rect(_compass_overlay, Rect2(lp - Vector2(6, 14), Vector2(tsz.x + 12, 20)), Color("#FFFDF8", 0.94), 8.0, 2.0)
		_compass_overlay.draw_string(f, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.OUTLINE)

	# Corner Tactical Minimap (Toggleable via Settings or [M] key!)
	var show_mm := bool(SaveManager.get_setting("show_minimap", true)) if SaveManager != null else true
	if show_mm:
		_draw_tactical_minimap(vp, f)


func _draw_tactical_minimap(vp: Vector2, f: Font) -> void:
	var rad := 54.0
	# Positioned cleanly below top-right button row + Combo Fever badge (Y=184 -> top edge 130px, zero overlap!)
	var center := Vector2(vp.x - rad - 18.0, 184.0)
	var world_range := 1450.0
	var scale_f := (rad - 6.0) / world_range
	var ppos := _arena.player.position

	# Cozy pastel radar disc + warm outline
	CartoonRenderer.draw_outlined_circle(_compass_overlay, center, rad, Color("#FFF8EE", 0.86), 3.0)
	_compass_overlay.draw_arc(center, rad * 0.52, 0.0, TAU, 32, Color("#4A3528", 0.14), 1.2)
	_compass_overlay.draw_line(center + Vector2(-rad + 6, 0), center + Vector2(rad - 6, 0), Color("#4A3528", 0.12), 1.0)
	_compass_overlay.draw_line(center + Vector2(0, -rad + 6), center + Vector2(0, rad - 6), Color("#4A3528", 0.12), 1.0)

	# Nearby enemies (subtle soft coral dots, capped for clarity)
	var e_step := maxi(1, _arena._enemies.size() / 48)
	for idx in range(0, _arena._enemies.size(), e_step):
		var e: Variant = _arena._enemies[idx]
		if not is_instance_valid(e) or e.dead or e.is_boss:
			continue
		var rel: Vector2 = ((e as NoiseEnemy).position - ppos) * scale_f
		if rel.length_squared() <= (rad - 5.0) * (rad - 5.0):
			var ne := e as NoiseEnemy
			_compass_overlay.draw_circle(center + rel, 2.4 if ne.is_elite else 1.7, Color("#B983FF") if ne.is_elite else Color("#FF7A6B", 0.72))

	# Tactical Props: Vehicles (cyan), Supply Van (emerald), Noise Towers (crimson)
	for pr in _arena._props:
		if not is_instance_valid(pr) or pr.destroyed:
			continue
		var rel := (pr.position - ppos) * scale_f
		if rel.length() > rad - 6.0:
			if pr.prop_type in ["noise_tower", "supply_van", "extraction_gate", "street_shrine"]:
				rel = rel.normalized() * (rad - 6.0)
			else:
				continue
		match pr.prop_type:
			"noise_tower":
				_compass_overlay.draw_circle(center + rel, 5.2, Color("#FF4D6D"))
				_compass_overlay.draw_arc(center + rel, 6.2, 0.0, TAU, 16, UITheme.OUTLINE, 1.4)
			"supply_van":
				if pr.uses_left > 0:
					_compass_overlay.draw_circle(center + rel, 5.5, Color("#4FB894"))
					_compass_overlay.draw_arc(center + rel, 6.5, 0.0, TAU, 16, Color("#FFFDF8"), 1.6)
			"extraction_gate":
				_compass_overlay.draw_circle(center + rel, 6.0, Color("#64C987"))
				_compass_overlay.draw_arc(center + rel, 7.2, 0.0, TAU, 18, Color("#FFD166"), 1.8)
			"street_shrine":
				if pr.uses_left > 0:
					_compass_overlay.draw_circle(center + rel, 4.8, Color("#B983FF"))
					_compass_overlay.draw_arc(center + rel, 5.8, 0.0, TAU, 16, Color("#FFFDF8"), 1.4)
			"bike", "taxi":
				_compass_overlay.draw_circle(center + rel, 2.5, Color("#4FA3E8", 0.85))

	# Active Boss / Mid-Boss marker
	for b_ref in [_arena._boss_ref, _arena._mid_boss_ref]:
		if b_ref != null and is_instance_valid(b_ref) and not b_ref.dead:
			var brel: Vector2 = (b_ref.position - ppos) * scale_f
			if brel.length() > rad - 6.0:
				brel = brel.normalized() * (rad - 6.0)
			_compass_overlay.draw_circle(center + brel, 6.5, Color("#FFB703") if b_ref.is_mid_boss else Color("#FF2A4A"))
			_compass_overlay.draw_arc(center + brel, 7.8, 0.0, TAU, 18, UITheme.OUTLINE, 1.8)

	# Player center dot + facing indicator
	var fdir := _arena.player.last_move_dir.normalized()
	_compass_overlay.draw_line(center, center + fdir * 9.0, UITheme.OUTLINE, 2.2)
	_compass_overlay.draw_circle(center, 4.4, Color("#64C987"))
	_compass_overlay.draw_arc(center, 4.8, 0.0, TAU, 16, UITheme.OUTLINE, 1.6)

	var mm_lbl := "🗺️ [M]"
	var msz := f.get_string_size(mm_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	_compass_overlay.draw_string(f, center + Vector2(-msz.x * 0.5, rad + 13.0), mm_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.TEXT_MUTED)
