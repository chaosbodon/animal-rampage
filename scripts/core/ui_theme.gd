class_name UITheme
extends RefCounted

# Cute Macaron / Storybook Pastel Palette
const OUTLINE := Color("#4A3528")       # Warm cocoa brown outline (never harsh black)
const OUTLINE_SOFT := Color("#6E5241")
const CREAM_BG := Color("#FFF8EE")
const CARD_BG := Color("#FFFDF8")
const CARD_WARM := Color("#FFF2DC")
const PINK := Color("#FF8FAB")
const PINK_DARK := Color("#E86A8C")
const MINT := Color("#7ED9B8")
const MINT_DARK := Color("#4FB894")
const BUTTER := Color("#FFD166")
const BUTTER_DARK := Color("#E5A93B")
const SKY := Color("#7CC6FE")
const SKY_DARK := Color("#4FA3E8")
const LAVENDER := Color("#C5A3FF")
const CORAL := Color("#FF7A6B")
const TEXT_MAIN := Color("#4A3528")
const TEXT_MUTED := Color("#836958")

const TIER_COLORS := {
	1: Color("#A89888"), # 1★ 白/奶灰
	2: Color("#64C987"), # 2★ 薄荷绿
	3: Color("#5CAEFF"), # 3★ 天空蓝
	4: Color("#B983FF"), # 4★ 香芋紫
	5: Color("#FFB703"), # 5★ 蜂蜜金
}

const TIER_BG_COLORS := {
	1: Color("#F7F2EB"),
	2: Color("#EBFBF0"),
	3: Color("#EAF4FF"),
	4: Color("#F5EEFF"),
	5: Color("#FFF7DC"),
}

const TIER_NAMES := {
	1: "1★ 软萌",
	2: "2★ 精致",
	3: "3★ 闪耀",
	4: "4★ 传说",
	5: "5★ 暴走金",
}

static var _cached_font: Font = null
static var _cached_display_font: Font = null
static var _cached_theme: Theme = null
static var _cached_focus_styles: Dictionary = {}


static func clear_cache() -> void:
	_cached_theme = null
	_cached_font = null
	_cached_display_font = null
	_cached_focus_styles.clear()


static func _make_emoji_fallback() -> Font:
	# Bundled Twemoji COLRv0 font ensures crisp color emoji on Web (WASM), Linux, Windows & macOS
	# where SystemFont cannot access host OS emoji fonts.
	var emoji_sf := SystemFont.new()
	emoji_sf.font_names = PackedStringArray([
		"Apple Color Emoji",
		"Segoe UI Emoji",
		"Noto Color Emoji",
		"Segoe UI Symbol",
		"Apple Symbols",
	])
	if ResourceLoader.exists("res://assets/fonts/emoji_font.ttf"):
		var ef := load("res://assets/fonts/emoji_font.ttf") as Font
		if ef != null:
			var efv := FontVariation.new()
			efv.base_font = ef
			efv.fallbacks = [emoji_sf]
			return efv
	return emoji_sf


static func _make_cjk_fallback() -> SystemFont:
	var cjk_sf := SystemFont.new()
	cjk_sf.font_names = PackedStringArray([
		"PingFang SC",
		"Hiragino Sans GB",
		"Microsoft YaHei UI",
		"Microsoft YaHei",
		"Noto Sans CJK SC",
		"Source Han Sans SC",
		"WenQuanYi Micro Hei",
		"sans-serif",
	])
	cjk_sf.font_weight = 650
	cjk_sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	cjk_sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return cjk_sf


static func get_font() -> Font:
	if _cached_font != null:
		return _cached_font
	var emoji_sf := _make_emoji_fallback()
	var cjk_sf := _make_cjk_fallback()

	# Primary Game UI Font: Noto Sans SC Semibold/Bold (wght=680) — clean, sturdy commercial game readability!
	for candidate in ["res://assets/fonts/game_font.ttf", "res://assets/fonts/game_font.otf"]:
		if ResourceLoader.exists(candidate):
			var f := load(candidate) as Font
			if f != null:
				var fv := FontVariation.new()
				fv.base_font = f
				fv.variation_opentype = {"wght": 680}
				fv.fallbacks = [emoji_sf, cjk_sf]
				_cached_font = fv
				return _cached_font
	cjk_sf.fallbacks = [emoji_sf]
	_cached_font = cjk_sf
	return _cached_font


static func get_display_font() -> Font:
	if _cached_display_font != null:
		return _cached_display_font
	var base_ui := get_font()
	var emoji_sf := _make_emoji_fallback()
	# Display / Title / Damage-Number Font: Smiley Sans (得意黑) with clean Noto Sans SC Bold fallback!
	for candidate in ["res://assets/fonts/game_display_font.ttf", "res://assets/fonts/game_display_font.otf"]:
		if ResourceLoader.exists(candidate):
			var f := load(candidate) as Font
			if f != null:
				var fv := FontVariation.new()
				fv.base_font = f
				fv.fallbacks = [emoji_sf, base_ui]
				_cached_display_font = fv
				return _cached_display_font
	_cached_display_font = base_ui
	return _cached_display_font


static func style_display_label(lbl: Label, font_size: int, color: Color = TEXT_MAIN, outline_size: int = 4, outline_col: Color = OUTLINE) -> void:
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_constant_override("outline_size", outline_size)
		lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.add_theme_color_override("font_shadow_color", Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.25))


static func make_panel_style(
	bg_color: Color = CARD_BG,
	border_color: Color = OUTLINE,
	radius: int = 18,
	border_width: int = 3,
	shadow_size: int = 5,
	pad_h: int = 14,
	pad_v: int = 12
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if shadow_size > 0:
		sb.shadow_color = Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.16)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_button_style(
	bg_color: Color = BUTTER,
	border_color: Color = OUTLINE,
	radius: int = 16,
	border_width: int = 3,
	shadow_offset_y: float = 4.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.22)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, shadow_offset_y)
	return sb


static func make_focus_style(radius: int = 16) -> StyleBoxFlat:
	if _cached_focus_styles.has(radius):
		return _cached_focus_styles[radius]
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color("#FF6B35")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius + 3)
	sb.set_expand_margin_all(3.5)
	_cached_focus_styles[radius] = sb
	return sb


static func style_button(btn: Button, bg: Color = BUTTER, text_color: Color = TEXT_MAIN, radius: int = 16, allow_focus: bool = true) -> void:
	var can_focus := allow_focus and not btn.has_meta("_ui_no_focus")
	btn.add_theme_stylebox_override("normal", make_button_style(bg, OUTLINE, radius, 3, 4.0))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.08), OUTLINE, radius, 3, 5.0))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.08), OUTLINE, radius, 3, 1.0))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color("#E8DFD5"), Color("#B4A597"), radius, 2, 0.0))
	btn.add_theme_stylebox_override("focus", make_focus_style(radius) if can_focus else StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color("#9C8D80"))
	btn.focus_mode = Control.FOCUS_ALL if can_focus else Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIAnimator.attach_button_juice(btn)


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	var t := Theme.new()
	var f := get_font()
	t.default_font = f
	t.default_font_size = 16

	t.set_color("font_color", "Label", TEXT_MAIN)
	t.set_color("font_color", "Button", TEXT_MAIN)
	t.set_color("font_hover_color", "Button", TEXT_MAIN)
	t.set_color("font_pressed_color", "Button", TEXT_MAIN)
	t.set_color("font_disabled_color", "Button", Color("#A49486"))

	t.set_stylebox("normal", "Button", make_button_style(BUTTER))
	t.set_stylebox("hover", "Button", make_button_style(BUTTER.lightened(0.08), OUTLINE, 16, 3, 5.0))
	t.set_stylebox("pressed", "Button", make_button_style(BUTTER.darkened(0.08), OUTLINE, 16, 3, 1.0))
	t.set_stylebox("disabled", "Button", make_button_style(Color("#E8DFD5"), Color("#B4A597"), 16, 2, 0.0))
	t.set_stylebox("focus", "Button", make_focus_style(16))

	t.set_stylebox("panel", "PanelContainer", make_panel_style())
	t.set_stylebox("panel", "Panel", make_panel_style())

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("#EADFD2")
	pb_bg.border_color = OUTLINE
	pb_bg.set_border_width_all(2)
	pb_bg.set_corner_radius_all(10)

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = PINK
	pb_fill.set_corner_radius_all(8)

	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	_cached_theme = t
	return _cached_theme


static func has_higher_visible_sibling(ctrl: Control) -> bool:
	if not is_instance_valid(ctrl):
		return false
	var p := ctrl.get_parent()
	if p == null:
		return false
	var my_idx := ctrl.get_index()
	for i in range(my_idx + 1, p.get_child_count()):
		var ch := p.get_child(i)
		if ch is Control:
			var cc := ch as Control
			if cc.visible and not cc.is_queued_for_deletion() and cc.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				return true
	return false


static func safe_grab_focus(ctrl: Variant) -> void:
	if not is_instance_valid(ctrl) or not (ctrl is Control):
		return
	var c := ctrl as Control
	if c.is_queued_for_deletion() or not c.is_inside_tree() or not c.is_visible_in_tree():
		return
	if c.focus_mode == Control.FOCUS_NONE:
		return
	if c is BaseButton and (c as BaseButton).disabled:
		return
	c.grab_focus()


static func safe_grab_focus_by_id(inst_id: int) -> void:
	safe_grab_focus(instance_from_id(inst_id))


static func defer_grab_focus(ctrl: Control) -> void:
	if not is_instance_valid(ctrl) or ctrl.is_queued_for_deletion():
		return
	var wid := ctrl.get_instance_id()
	(func(): UITheme.safe_grab_focus_by_id(wid)).call_deferred()


static func wire_focus_ring(ring: Array[Control]) -> void:
	var rn := ring.size()
	for i in range(rn):
		var c := ring[i]
		c.focus_next = ring[(i + 1) % rn].get_path()
		c.focus_previous = ring[(i - 1 + rn) % rn].get_path()


static func handle_tab_ring_input(owner: Control, event: InputEvent, ring: Array[Control]) -> bool:
	var is_next := event.is_action_pressed("ui_focus_next")
	var is_prev := event.is_action_pressed("ui_focus_prev")
	if not is_next and not is_prev:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			if GameState.get_event_key(event) == KEY_TAB:
				if (event as InputEventKey).shift_pressed:
					is_prev = true
				else:
					is_next = true
	if not is_next and not is_prev:
		return false
	if not ring.is_empty() and is_instance_valid(owner):
		var vp := owner.get_viewport()
		var fo := vp.gui_get_focus_owner() if vp != null else null
		var idx := ring.find(fo) if (fo != null and owner.is_ancestor_of(fo)) else -1
		var next_idx := 0
		if idx >= 0:
			next_idx = (idx + (1 if is_next else -1) + ring.size()) % ring.size()
		elif is_prev:
			next_idx = ring.size() - 1
		UITheme.safe_grab_focus(ring[next_idx])
	var vp2 := owner.get_viewport() if is_instance_valid(owner) else null
	if vp2 != null:
		vp2.set_input_as_handled()
	return true
