class_name PauseModal
extends ColorRect

signal resume_requested
signal settings_requested
signal retry_requested
signal change_animal_requested
signal return_to_title_requested

var _card: PanelContainer = null
var _title_label: Label = null
var _stats_label: Label = null
var _hint_label: Label = null
var _bgm_btn: Button = null
var _sfx_btn: Button = null
var _settings_btn: Button = null
var _resume_btn: Button = null
var _retry_btn: Button = null
var _swap_btn: Button = null
var _back_btn: Button = null
var _last_player: PlayerAnimal = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.18, 0.12, 0.08, 0.56)
	visible = false
	theme = UITheme.get_theme()
	_build_ui()
	if I18n != null and not I18n.language_changed.is_connected(_on_lang_changed):
		I18n.language_changed.connect(_on_lang_changed)


func _exit_tree() -> void:
	if I18n != null and I18n.language_changed.is_connected(_on_lang_changed):
		I18n.language_changed.disconnect(_on_lang_changed)


func _on_lang_changed(_new_lang: String) -> void:
	_refresh_labels()
	if _last_player != null and is_instance_valid(_last_player):
		refresh_stats(_last_player)


func _refresh_labels() -> void:
	if _title_label != null:
		_title_label.text = I18n.t("🐾 逃亡中场休息", "🐾 Paused — Catch Your Breath")
	if _settings_btn != null:
		_settings_btn.text = I18n.t("⚙️ 设置", "⚙️ Settings")
	if _resume_btn != null:
		_resume_btn.text = I18n.t("▶ 继续狂飙逃离！", "▶ Resume Rampage!")
	if _retry_btn != null:
		_retry_btn.text = I18n.t("🔄 重新开局", "🔄 Retry Run")
	if _swap_btn != null:
		_swap_btn.text = I18n.t("🐾 换只小动物", "🐾 Swap Hero")
	if _back_btn != null:
		_back_btn.text = I18n.t("🏡 返回主菜单", "🏡 Main Menu")
	sync_audio_buttons()
	refresh_key_hints()


func _build_ui() -> void:
	var pcenter := CenterContainer.new()
	pcenter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pcenter.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(pcenter)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(520, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_BG, UITheme.OUTLINE, 24, 4, 10, 26, 22))
	pcenter.add_child(_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	_card.add_child(pv)

	var ptitle := Label.new()
	ptitle.text = I18n.t("🐾 逃亡中场休息", "🐾 Paused — Catch Your Breath")
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_size_override("font_size", 24)
	pv.add_child(ptitle)
	_title_label = ptitle

	var stat_box := PanelContainer.new()
	stat_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CARD_WARM, UITheme.OUTLINE_SOFT, 14, 2, 0, 14, 10))
	pv.add_child(stat_box)
	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 13)
	stat_box.add_child(_stats_label)

	_hint_label = Label.new()
	_hint_label.text = I18n.t(
		"WASD 移动 · Space/右键 主动技 · E 暴走大招 · Tab 切换瞄准 · M 小地图 · 1/2/3 快选 · R 换卡",
		"WASD Move · Space/RMB Skill · E Ult · Tab Aim · M Minimap · 1/2/3 Pick · R Reroll"
	)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 12)
	_hint_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	pv.add_child(_hint_label)

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 10)
	pv.add_child(audio_row)

	_bgm_btn = Button.new()
	_bgm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		AudioSynth.toggle_bgm()
	)
	audio_row.add_child(_bgm_btn)

	_sfx_btn = Button.new()
	_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_btn.pressed.connect(func():
		var on := AudioSynth.toggle_sfx()
		if on:
			AudioSynth.play("ui_click")
	)
	audio_row.add_child(_sfx_btn)

	var pause_set_btn := Button.new()
	pause_set_btn.text = I18n.t("⚙️ 设置", "⚙️ Settings")
	UITheme.style_button(pause_set_btn, Color("#FFFDF8"), UITheme.TEXT_MAIN, 14)
	pause_set_btn.pressed.connect(func():
		AudioSynth.play_ui_test()
		settings_requested.emit()
	)
	audio_row.add_child(pause_set_btn)
	_settings_btn = pause_set_btn

	var resume_btn := Button.new()
	resume_btn.custom_minimum_size = Vector2(0, 46)
	resume_btn.text = I18n.t("▶ 继续狂飙逃离！", "▶ Resume Rampage!")
	UITheme.style_button(resume_btn, UITheme.MINT, UITheme.TEXT_MAIN, 16)
	resume_btn.pressed.connect(func(): resume_requested.emit())
	pv.add_child(resume_btn)
	_resume_btn = resume_btn

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 10)
	pv.add_child(nav_row)

	var retry_btn := Button.new()
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.text = I18n.t("🔄 重新开局", "🔄 Retry Run")
	UITheme.style_button(retry_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 14)
	retry_btn.pressed.connect(func():
		AudioSynth.set_paused(false)
		AudioSynth.play("ui_click")
		retry_requested.emit()
	)
	nav_row.add_child(retry_btn)
	_retry_btn = retry_btn

	var swap_btn := Button.new()
	swap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swap_btn.text = I18n.t("🐾 换只小动物", "🐾 Swap Hero")
	UITheme.style_button(swap_btn, UITheme.SKY, UITheme.TEXT_MAIN, 14)
	swap_btn.pressed.connect(func():
		AudioSynth.set_paused(false)
		AudioSynth.play("ui_click")
		change_animal_requested.emit()
	)
	nav_row.add_child(swap_btn)
	_swap_btn = swap_btn

	var back_btn := Button.new()
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.text = I18n.t("🏡 返回主菜单", "🏡 Main Menu")
	UITheme.style_button(back_btn, UITheme.PINK, UITheme.TEXT_MAIN, 14)
	back_btn.pressed.connect(func():
		AudioSynth.set_paused(false)
		AudioSynth.play("ui_click")
		return_to_title_requested.emit()
	)
	nav_row.add_child(back_btn)
	_back_btn = back_btn

	sync_audio_buttons()
	_wire_focus_neighbors()
	refresh_key_hints()


func _wire_focus_neighbors() -> void:
	if _bgm_btn == null or _resume_btn == null or _retry_btn == null:
		return
	var p_bgm := _bgm_btn.get_path()
	var p_sfx := _sfx_btn.get_path()
	var p_set := _settings_btn.get_path()
	var p_res := _resume_btn.get_path()
	var p_ret := _retry_btn.get_path()
	var p_swp := _swap_btn.get_path()
	var p_bak := _back_btn.get_path()

	_bgm_btn.focus_neighbor_left = p_set
	_bgm_btn.focus_neighbor_right = p_sfx
	_bgm_btn.focus_neighbor_top = p_ret
	_bgm_btn.focus_neighbor_bottom = p_res

	_sfx_btn.focus_neighbor_left = p_bgm
	_sfx_btn.focus_neighbor_right = p_set
	_sfx_btn.focus_neighbor_top = p_swp
	_sfx_btn.focus_neighbor_bottom = p_res

	_settings_btn.focus_neighbor_left = p_sfx
	_settings_btn.focus_neighbor_right = p_bgm
	_settings_btn.focus_neighbor_top = p_bak
	_settings_btn.focus_neighbor_bottom = p_res

	_resume_btn.focus_neighbor_left = p_bgm
	_resume_btn.focus_neighbor_right = p_set
	_resume_btn.focus_neighbor_top = p_sfx
	_resume_btn.focus_neighbor_bottom = p_ret

	_retry_btn.focus_neighbor_left = p_bak
	_retry_btn.focus_neighbor_right = p_swp
	_retry_btn.focus_neighbor_top = p_res
	_retry_btn.focus_neighbor_bottom = p_bgm

	_swap_btn.focus_neighbor_left = p_ret
	_swap_btn.focus_neighbor_right = p_bak
	_swap_btn.focus_neighbor_top = p_res
	_swap_btn.focus_neighbor_bottom = p_sfx

	_back_btn.focus_neighbor_left = p_swp
	_back_btn.focus_neighbor_right = p_ret
	_back_btn.focus_neighbor_top = p_res
	_back_btn.focus_neighbor_bottom = p_set

	UITheme.wire_focus_ring(_get_focus_ring())


func _get_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for c in [_bgm_btn, _sfx_btn, _settings_btn, _resume_btn, _retry_btn, _swap_btn, _back_btn]:
		if is_instance_valid(c) and not c.disabled and c.focus_mode != Control.FOCUS_NONE:
			ring.append(c)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	UITheme.handle_tab_ring_input(self, event, _get_focus_ring())


func refresh_key_hints() -> void:
	if _hint_label != null:
		_hint_label.text = I18n.t(
			"WASD 移动 · [%s]/右键 主动技 · [%s] 暴走大招 · [%s] 切换瞄准 · M 小地图 · 1/2/3 快选",
			"WASD Move · [%s]/RMB Skill · [%s] Ult · [%s] Aim · M Minimap · 1/2/3 Pick"
		) % [
			GameState.get_action_key_label("active_skill"),
			GameState.get_action_key_label("ultimate_skill"),
			GameState.get_action_key_label("toggle_aim"),
		]


func restore_focus(prefer_settings: bool = false) -> void:
	if not visible:
		return
	var tgt := _settings_btn if (prefer_settings and _settings_btn != null) else _resume_btn
	if tgt != null and tgt.is_inside_tree():
		UITheme.safe_grab_focus(tgt)
		UITheme.defer_grab_focus(tgt)


func handle_input(event: InputEvent) -> bool:
	if not visible:
		return false
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var bidx := (event as InputEventJoypadButton).button_index
		if bidx == JOY_BUTTON_START or bidx == JOY_BUTTON_B:
			resume_requested.emit()
			return true
	var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if fo == null or not is_ancestor_of(fo):
		if (event is InputEventKey and (event as InputEventKey).pressed) or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed):
			UITheme.safe_grab_focus(_resume_btn)
			if _resume_btn != null:
				return true
		return false
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo():
		if (event as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			if fo is BaseButton and not (fo as BaseButton).disabled:
				(fo as BaseButton).pressed.emit()
				return true
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := GameState.get_event_key(event)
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


func sync_audio_buttons() -> void:
	if _bgm_btn != null:
		_bgm_btn.text = I18n.t("🎵 背景音乐：开", "🎵 Music: On") if AudioSynth.bgm_enabled else I18n.t("🎵 背景音乐：关", "🎵 Music: Off")
		UITheme.style_button(_bgm_btn, UITheme.MINT if AudioSynth.bgm_enabled else Color("#E5DDD5"), UITheme.TEXT_MAIN, 14)
	if _sfx_btn != null:
		_sfx_btn.text = I18n.t("🔊 游戏音效：开", "🔊 SFX: On") if AudioSynth.sfx_enabled else I18n.t("🔇 游戏音效：关", "🔇 SFX: Off")
		UITheme.style_button(_sfx_btn, UITheme.SKY if AudioSynth.sfx_enabled else Color("#E5DDD5"), UITheme.TEXT_MAIN, 14)
	_wire_focus_neighbors()


func open_pause(player: PlayerAnimal) -> void:
	_last_player = player
	_refresh_labels()
	refresh_stats(player)
	UIAnimator.pop_in_modal(self, _card)
	restore_focus(false)


func close_pause() -> void:
	UIAnimator.hide_modal(self)


func refresh_stats(player: PlayerAnimal) -> void:
	if _stats_label == null or player == null:
		return
	var st := GameState.get_stats()
	var syns := GameState.get_active_synergies()
	var syn_names: Array[String] = []
	for syn in DataCatalog.SYNERGIES:
		if String(syn["id"]) in syns:
			syn_names.append("%s%s" % [syn["icon"], I18n.tx(syn["name"])])
	var pts := GameState.get_archetype_points()
	var bd_parts: Array[String] = []
	for arch_id in DataCatalog.ARCHETYPE_ORDER:
		var p: int = int(pts.get(arch_id, 0))
		if p > 0:
			var ad: Dictionary = DataCatalog.BD_ARCHETYPES[arch_id]
			var tier_s := I18n.t("★4件", "★4pc") if p >= 4 else (I18n.t("·2件", "·2pc") if p >= 2 else "")
			bd_parts.append("%s%s(%d%s)" % [ad["icon"], I18n.tx(ad["short"]), p, tier_s])
	var fusions := GameState.get_active_fusions()
	var fus_names: Array[String] = []
	for f in DataCatalog.DUO_FUSIONS:
		if String(f["id"]) in fusions:
			fus_names.append("%s%s" % [f["icon"], I18n.tx(f["name"])])
	var evo_names: Array[String] = []
	var hero_evos: Array = DataCatalog.HERO_EVOLUTIONS.get(GameState.animal_id, [])
	for ev in hero_evos:
		if String(ev["id"]) in GameState.hero_evolutions:
			evo_names.append("%s%s" % [ev["icon"], I18n.tx(ev["title"])])
	var sep := "、" if I18n.is_zh() else ", "
	var syn_str := sep.join(syn_names) if syn_names.size() > 0 else I18n.t("暂未激活", "None yet")
	var bd_str := "  ".join(bd_parts) if bd_parts.size() > 0 else I18n.t("暂无", "None")
	var fus_str := sep.join(fus_names) if fus_names.size() > 0 else I18n.t("任意双流派各 ≥2 点自动解锁！", "Reach ≥2 pts in any 2 styles to unlock!")
	var evo_str := sep.join(evo_names) if evo_names.size() > 0 else I18n.t("Lv.4 & 第2幕结束解锁专属形态进化", "Unlocks at Lv.4 & Act 2 Clear")
	var crit_bonus_pct := int(round(float(st.get("crit_dmg_bonus", 0.0)) * 100.0))
	var crit_extra := (I18n.t(" (+%d%%暴伤)", " (+%d%% CDMG)") % crit_bonus_pct) if crit_bonus_pct > 0 else ""
	_stats_label.text = I18n.t(
		"❤️ 生命: %d/%d   💥 伤害: %d%%   ⚡ 攻速: %d%%   🎯 暴击: %d%%%s\n" +
		"🐾 移速: %d   🛡️ 护甲: %.1f   🌊 范围: %d%%   🪙 静音币: %d\n" +
		"🌟 专属进化: %s\n" +
		"🧭 BD流派: %s\n" +
		"💫 双核融合: %s\n" +
		"✨ 小队羁绊: %s   |   🚫 已禁用: %d 张",
		"❤️ HP: %d/%d   💥 DMG: %d%%   ⚡ ASPD: %d%%   🎯 Crit: %d%%%s\n" +
		"🐾 SPD: %d   🛡️ ARM: %.1f   🌊 Area: %d%%   🪙 Coins: %d\n" +
		"🌟 Evos: %s\n" +
		"🧭 Builds: %s\n" +
		"💫 Fusions: %s\n" +
		"✨ Synergies: %s   |   🚫 Banished: %d"
	) % [
		int(ceil(player.hp)), int(round(player.max_hp)),
		int(round(float(st["damage"]) * 100.0)),
		int(round(float(st["attack_speed"]) * 100.0)),
		int(round(float(st["crit_chance"]) * 100.0)),
		crit_extra,
		int(round(float(st["move_speed"]))),
		float(st["armor"]),
		int(round(float(st["area_mult"]) * 100.0)),
		GameState.quiet_coins,
		evo_str,
		bd_str,
		fus_str,
		syn_str,
		GameState.banished_ids.size(),
	]
