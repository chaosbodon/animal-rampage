class_name ResultScreen
extends Control

signal retry_requested
signal title_requested
signal main_menu_requested

var _time: float = 0.0
var _petals: Array = []
var _open_guard: float = 0.35
var _retry_btn: Button = null
var _char_btn: Button = null
var _menu_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	_open_guard = 0.35
	for i in range(32):
		var cols := [Color("#FF8FAB"), Color("#FFD166"), Color("#7ED9B8"), Color("#FFFDF8"), Color("#C5A3FF")]
		_petals.append({
			"x": randf() * 1400.0,
			"y": randf() * 800.0,
			"spd_x": randf_range(24.0, 68.0),
			"spd_y": randf_range(35.0, 82.0),
			"r": randf_range(5.0, 9.0),
			"col": cols[i % cols.size()],
		})
	_build_ui()


func _get_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for c in [_retry_btn, _char_btn, _menu_btn]:
		if is_instance_valid(c) and not c.disabled and c.focus_mode != Control.FOCUS_NONE:
			ring.append(c)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	UITheme.handle_tab_ring_input(self, event, _get_focus_ring())


func _unhandled_input(event: InputEvent) -> void:
	if _open_guard > 0.0:
		return
	var is_back_joy := event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B
	var is_char_joy := event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X
	var is_retry_joy := event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not event.is_echo() and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	var k := GameState.get_event_key(event) if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) else KEY_NONE

	if event.is_action_pressed("pause_game") or is_back_joy or k == KEY_ESCAPE:
		AudioSynth.play("ui_click")
		main_menu_requested.emit()
		get_viewport().set_input_as_handled()
	elif k == KEY_C or k == KEY_X or is_char_joy:
		AudioSynth.play("ui_click")
		title_requested.emit()
		get_viewport().set_input_as_handled()
	elif k == KEY_A or k == KEY_D:
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or not is_ancestor_of(fo):
			UITheme.safe_grab_focus(_retry_btn)
		else:
			var nxt := fo.find_valid_focus_neighbor(SIDE_LEFT if k == KEY_A else SIDE_RIGHT)
			UITheme.safe_grab_focus(nxt)
		get_viewport().set_input_as_handled()
	elif k == KEY_ENTER or k == KEY_KP_ENTER or is_retry_joy:
		var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or fo == _retry_btn:
			AudioSynth.play("buy", -4.0)
			retry_requested.emit()
			get_viewport().set_input_as_handled()
		elif is_retry_joy and fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
			(fo as BaseButton).pressed.emit()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	if _open_guard > 0.0:
		_open_guard = maxf(0.0, _open_guard - delta)
	for p in _petals:
		p["x"] = fmod(float(p["x"]) + float(p["spd_x"]) * delta, maxf(size.x, 1280.0))
		p["y"] = fmod(float(p["y"]) + float(p["spd_y"]) * delta, maxf(size.y, 720.0))
	queue_redraw()


func _draw() -> void:
	if GameState.victory:
		var vbg := ArtAssets.get_tex("bg_victory")
		if vbg != null:
			draw_texture_rect(vbg, Rect2(Vector2.ZERO, size), false)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color("#DDF4FF"))
		for p in _petals:
			draw_circle(Vector2(float(p["x"]), float(p["y"])), float(p["r"]), p["col"])
	else:
		var tbg := ArtAssets.get_tex("bg_title")
		if tbg != null:
			draw_texture_rect(tbg, Rect2(Vector2.ZERO, size), false, Color(0.75, 0.72, 0.85, 1.0))
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color("#EFE6F5"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("#2A1D2E", 0.28))


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var summary: Dictionary = GameState.last_run_summary
	var asc_unlocked := bool(summary.get("ascension_unlocked", false))
	var dmg_stats_cnt := (1 if float(GameState.damage_stats.get("hero", 0.0)) > 0.0 else 0) + (1 if float(GameState.damage_stats.get("fusions", 0.0)) > 0.0 else 0) + (1 if float(GameState.damage_stats.get("props", 0.0)) > 0.0 else 0) + (GameState.damage_stats.get("buddies", {}) as Dictionary).size()
	var extra_rows := (1 if summary.get("completed_bounties", []).size() > 0 else 0) + (1 if summary.get("new_achievements", []).size() > 0 else 0) + (1 if asc_unlocked else 0)
	var compact := extra_rows > 0 or dmg_stats_cnt > 4

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(660, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8", 0.96), UITheme.OUTLINE, 24, 4, 10, 24, 14 if compact else 18))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7 if compact else 10)
	card.add_child(v)

	var endless_heroic := (GameState.game_mode == "endless" and GameState.endless_loops >= 1)
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26 if compact else 28)
	if GameState.victory:
		title.text = I18n.t("🌻 逃离成功！欢迎来到阳光大草地！", "🌻 Escaped! Welcome to the Sunny Meadow!")
		title.add_theme_color_override("font_color", UITheme.MINT_DARK)
	elif endless_heroic:
		title.text = I18n.t("♾️ 无尽大暴走收官！成功突破 %d 轮循环！", "♾️ Endless Rampage Complete! Cleared %d Loop(s)!") % GameState.endless_loops
		title.add_theme_color_override("font_color", Color("#8E5CE6"))
	else:
		title.text = I18n.t("😵 哎呀，城市实在太吵啦…", "😵 Whew, the city got way too loud...")
		title.add_theme_color_override("font_color", UITheme.CORAL)
	v.add_child(title)

	var preview := AnimalPreview.new()
	preview.custom_minimum_size = Vector2(138, 108) if compact else Vector2(170, 138)
	preview.preview_scale = 1.05 if compact else 1.40
	preview.show_pet_hint = false
	preview.celebrate_mode = GameState.victory or endless_heroic
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(preview)
	preview.set_animal(GameState.animal_id)

	var adata := GameState.get_animal_data()
	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13 if compact else 14)
	if GameState.victory:
		sub.text = I18n.t(
			"%s 率领毛绒暴走小队砸哑了终极城市噪音 Boss，终于冲出喧闹城市在阳光草地打滚啦！(点小动物摸摸头庆祝~)",
			"%s led the fluffy squad to silence the Final Boss and roll onto the sunny meadow! (Click hero to celebrate!)"
		) % I18n.tx(adata["name"])
	else:
		sub.text = I18n.t(
			"%s 在逃离进度 %d%% 处暂时钻回纸箱歇口气… 花朵已存入「阳光工坊」，强化后再冲一次吧！",
			"%s ducked into a box at %d%% escape progress... Sunflowers banked in Sunny Workshop—power up and try again!"
		) % [I18n.tx(adata["name"]), int(round(GameState.escape_progress))]
	v.add_child(sub)

	var stat_card := PanelContainer.new()
	stat_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CARD_WARM, UITheme.OUTLINE_SOFT, 16, 2, 0, 14, 8 if compact else 10))
	v.add_child(stat_card)

	var mins := int(GameState.elapsed_time) / 60
	var secs := int(GameState.elapsed_time) % 60
	var earned := int(summary.get("run_earned", 0))
	var coin_bonus := int(summary.get("coin_sunflower_bonus", 0))
	var coins_left := int(summary.get("quiet_coins_left", GameState.quiet_coins))
	var bounty_earned := int(summary.get("bounty_earned", 0))
	var bond_gain := int(summary.get("bond_gain", 0))
	var bond_lv := int(summary.get("bond_level", 1))
	var bond_up := bool(summary.get("bond_leveled", false))
	var total_sf := int(summary.get("total_sunflowers", SaveManager.sunflowers if SaveManager != null else 0))
	var syn_ids: Array = summary.get("synergies", GameState.get_active_synergies())
	var syn_names: Array[String] = []
	for syn in DataCatalog.SYNERGIES:
		if String(syn["id"]) in syn_ids:
			syn_names.append("%s%s" % [syn["icon"], I18n.tx(syn["name"])])
	var sep := "、" if I18n.is_zh() else ", "
	var syn_line := I18n.t("✨ 激活羁绊：%s", "✨ Synergies: %s") % (sep.join(syn_names) if syn_names.size() > 0 else I18n.t("无", "None"))
	var mode_d: Dictionary = SaveManager.GAME_MODES.get(GameState.game_mode, SaveManager.GAME_MODES["normal"]) if SaveManager != null else {"icon": "🌿", "name": "舒适逃离"}
	var extra_mode := (I18n.t(" · 无尽循环 %d 轮", " · Loop %d") % GameState.endless_loops) if GameState.game_mode == "endless" else ""
	var asc_tag := (I18n.t(" · 🔥喧嚣Lv.%d", " · 🔥Asc.%d") % GameState.ascension_level) if GameState.ascension_level > 0 else ""
	var l_tag := (" [%s]" % I18n.tx(String(GameState.get_loadout_data().get("name", "")))) if GameState.is_alt_loadout() else ""
	var bond_str := I18n.t("💕 亲密度 +%d（当前 Lv.%d%s）", "💕 Bond +%d (Lv.%d%s)") % [bond_gain, bond_lv, I18n.t(" ⬆️升级!!", " ⬆️UP!!") if bond_up else ""]

	var tower_str := (I18n.t("📢 总基站：%d 座", "📢 Towers: %d") % GameState.towers_smashed) if GameState.game_mode == "endless" else (I18n.t("📢 基站：%d/%d", "📢 Towers: %d/%d") % [GameState.towers_smashed, GameState.TARGET_TOWERS])
	var coin_str := (I18n.t("%d (结余 %d→+%d🌻)", "%d (left %d→+%d🌻)") % [GameState.total_coins_earned, coins_left, coin_bonus]) if coin_bonus > 0 else ("%d" % GameState.total_coins_earned)
	var extra_sf := ""
	if coin_bonus > 0:
		extra_sf += I18n.t(" + 结余币 +%d 🌻", " + Coins +%d 🌻") % coin_bonus
	if bounty_earned > 0:
		extra_sf += I18n.t(" + 悬赏 +%d 🌻", " + Bounties +%d 🌻") % bounty_earned
	var stats := Label.new()
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 13 if compact else 14)
	stats.text = I18n.t(
		"%s %s%s%s%s   ⏱ 用时：%02d:%02d   %s\n" +
		"💥 击飞：%d (👑精英 %d)   🔥 最高连击：%d   🪙 静音币：%s   🌟 进化：%d\n" +
		"%s   ·   %s\n" +
		"🌻 本局收获：+%d 阳光花朵%s（当前余额：%d 🌻）",
		"%s %s%s%s%s   ⏱ Time: %02d:%02d   %s\n" +
		"💥 KOs: %d (👑Elites %d)   🔥 Max Combo: %d   🪙 Coins: %s   🌟 Evos: %d\n" +
		"%s   ·   %s\n" +
		"🌻 Earned: +%d Sunflowers%s (Total: %d 🌻)"
	) % [
		mode_d["icon"], I18n.tx(mode_d["name"]), extra_mode, asc_tag, l_tag, mins, secs, tower_str,
		GameState.total_kills, GameState.elites_killed, GameState.max_combo, coin_str, GameState.hero_evolutions.size(),
		syn_line, bond_str, earned, extra_sf, total_sf
	]
	stat_card.add_child(stats)

	# --- POST-RUN DAMAGE ATTRIBUTION BREAKDOWN & BD SHOWCASE (Screenshot-Worthy Commercial Finish!) ---
	var dmg_total := float(GameState.damage_stats.get("total", 0.0))
	var active_fusions := GameState.get_active_fusions()
	var pts := GameState.get_archetype_points()
	if dmg_total > 1.0 or active_fusions.size() > 0:
		var bd_panel := PanelContainer.new()
		bd_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#F8FBFF"), UITheme.SKY_DARK, 15, 2, 0, 14, 9))
		v.add_child(bd_panel)
		var bdv := VBoxContainer.new()
		bdv.add_theme_constant_override("separation", 5)
		bd_panel.add_child(bdv)

		# Row A: Active BD Archetypes & Duo Fusions
		var arch_parts: Array[String] = []
		for aid in DataCatalog.ARCHETYPE_ORDER:
			var pv: int = int(pts.get(aid, 0))
			if pv >= 2:
				var ad: Dictionary = DataCatalog.BD_ARCHETYPES[aid]
				arch_parts.append("%s%s(%d%s)" % [ad["icon"], I18n.tx(ad["short"]), pv, "★" if pv >= 4 else ""])
		var fus_parts: Array[String] = []
		for f in DataCatalog.DUO_FUSIONS:
			if String(f["id"]) in active_fusions:
				fus_parts.append("💫%s" % I18n.tx(f["name"]))
		if arch_parts.size() > 0 or fus_parts.size() > 0:
			var blbl := Label.new()
			blbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			blbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			blbl.add_theme_font_size_override("font_size", 12)
			blbl.add_theme_color_override("font_color", UITheme.OUTLINE)
			var line := I18n.t("🧭 成型流派：", "🧭 Build: ") + ("  ".join(arch_parts) if arch_parts.size() > 0 else I18n.t("自由混搭", "Hybrid"))
			if fus_parts.size() > 0:
				line += I18n.t("   |   双核融合：", "   |   Fusions: ") + " · ".join(fus_parts)
			blbl.text = line
			bdv.add_child(blbl)

		# Row B: Visual Horizontal Damage Contribution Bars (All active sources, scrollable if >6!)
		if dmg_total > 1.0:
			var entries: Array = []
			var h_dmg := float(GameState.damage_stats.get("hero", 0.0))
			if h_dmg > 0.0:
				entries.append({"name": "🐾 " + I18n.tx(String(adata["short_name"])), "val": h_dmg, "col": UITheme.PINK})
			var f_dmg := float(GameState.damage_stats.get("fusions", 0.0))
			if f_dmg > 0.0:
				entries.append({"name": I18n.t("💫 联动/融合/羁绊", "💫 Fusions/Procs"), "val": f_dmg, "col": Color("#FFB703")})
			var p_dmg := float(GameState.damage_stats.get("props", 0.0))
			if p_dmg > 0.0:
				entries.append({"name": I18n.t("🚕 城市机关", "🚕 Street Props"), "val": p_dmg, "col": UITheme.MINT})
			var bd_map: Dictionary = GameState.damage_stats.get("buddies", {})
			for bid in bd_map.keys():
				var bv := float(bd_map[bid])
				if bv > 0.0 and DataCatalog.BUDDIES.has(bid):
					var binfo: Dictionary = DataCatalog.BUDDIES[bid]
					entries.append({"name": "%s %s" % [binfo["icon"], I18n.tx(binfo["name"])], "val": bv, "col": binfo["accent"]})
			entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["val"]) > float(b["val"]))

			var bar_grid := GridContainer.new()
			bar_grid.columns = 2
			bar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar_grid.add_theme_constant_override("h_separation", 16)
			bar_grid.add_theme_constant_override("v_separation", 4)
			if entries.size() > 6:
				var bar_scroll := ScrollContainer.new()
				bar_scroll.custom_minimum_size = Vector2(0, 74)
				bar_scroll.add_child(bar_grid)
				bdv.add_child(bar_scroll)
			else:
				bdv.add_child(bar_grid)
			for idx in range(entries.size()):
				var en: Dictionary = entries[idx]
				var pct := clampf(float(en["val"]) / dmg_total * 100.0, 0.0, 100.0)
				var rh := HBoxContainer.new()
				rh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rh.add_theme_constant_override("separation", 6)
				bar_grid.add_child(rh)
				var nl := Label.new()
				nl.text = String(en["name"])
				nl.custom_minimum_size = Vector2(106, 0)
				nl.add_theme_font_size_override("font_size", 12)
				rh.add_child(nl)
				var pb := ProgressBar.new()
				pb.max_value = 100.0
				pb.value = pct
				pb.custom_minimum_size = Vector2(85, 12)
				pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				pb.show_percentage = false
				var pf := StyleBoxFlat.new()
				pf.bg_color = en["col"]
				pf.set_corner_radius_all(5)
				pb.add_theme_stylebox_override("fill", pf)
				rh.add_child(pb)
				var pl := Label.new()
				pl.text = "%d%% (%d)" % [int(round(pct)), int(round(float(en["val"])))]
				pl.custom_minimum_size = Vector2(78, 0)
				pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				pl.add_theme_font_size_override("font_size", 11)
				pl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
				rh.add_child(pl)

	if asc_unlocked:
		var new_max_asc := int(summary.get("max_ascension_unlocked", 1))
		var ad: Dictionary = DataCatalog.ASCENSION_LEVELS[clampi(new_max_asc, 0, DataCatalog.ASCENSION_LEVELS.size() - 1)]
		var asc_box := PanelContainer.new()
		asc_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF2EE"), Color("#FF7A6B"), 14, 2, 0, 12, 6))
		v.add_child(asc_box)
		var al := Label.new()
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		al.add_theme_font_size_override("font_size", 13)
		al.add_theme_color_override("font_color", Color("#C93442"))
		al.text = I18n.t(
			"🔥 解锁新喧嚣度挑战：%s %s！下次选角可调高难度收获更多花朵！",
			"🔥 New Ascension Unlocked: %s %s! Raise difficulty next run for bonus Sunflowers!"
		) % [ad["icon"], I18n.tx(ad["name"])]
		asc_box.add_child(al)

	var done_bounties: Array = summary.get("completed_bounties", [])
	if done_bounties.size() > 0:
		var b_box := PanelContainer.new()
		b_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEFBF3"), UITheme.MINT_DARK, 14, 2, 0, 12, 7))
		v.add_child(b_box)
		var bp: Array[String] = []
		for q in done_bounties:
			bp.append("%s %s (+%d🌻)" % [q["icon"], I18n.tx(q["title"]), int(q["reward"])])
		var bl := Label.new()
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.add_theme_font_size_override("font_size", 13)
		bl.text = I18n.t("🎯 完成暴走悬赏：", "🎯 Bounties Cleared: ") + "  ·  ".join(bp)
		b_box.add_child(bl)

	var new_achs: Array = summary.get("new_achievements", [])
	if new_achs.size() > 0:
		var ach_box := PanelContainer.new()
		ach_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC"), Color("#FFB703"), 14, 2, 0, 12, 8))
		v.add_child(ach_box)
		var ach_parts: Array[String] = []
		for a in new_achs:
			ach_parts.append("%s %s (+%d🌻)" % [a["icon"], I18n.tx(a["title"]), int(a["reward"])])
		var ach_l := Label.new()
		ach_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ach_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ach_l.add_theme_font_size_override("font_size", 13)
		ach_l.text = I18n.t("🏆 本局新解锁成就：", "🏆 New Trophies: ") + "  ·  ".join(ach_parts)
		ach_box.add_child(ach_l)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	v.add_child(btns)

	var retry_btn := Button.new()
	retry_btn.custom_minimum_size = Vector2(185, 48)
	retry_btn.text = I18n.t("🐾 [Enter] 再暴走一局！", "🐾 [Enter] Play Again!")
	UITheme.style_button(retry_btn, UITheme.BUTTER, UITheme.TEXT_MAIN, 15)
	retry_btn.pressed.connect(func():
		AudioSynth.play("buy", -4.0)
		retry_requested.emit()
	)
	btns.add_child(retry_btn)
	_retry_btn = retry_btn

	var char_btn := Button.new()
	char_btn.custom_minimum_size = Vector2(185, 48)
	char_btn.text = I18n.t("🐱 [X/C] 换只小动物", "🐱 [X/C] Swap Hero")
	UITheme.style_button(char_btn, UITheme.SKY, UITheme.TEXT_MAIN, 15)
	char_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		title_requested.emit()
	)
	btns.add_child(char_btn)
	_char_btn = char_btn

	var menu_btn := Button.new()
	menu_btn.custom_minimum_size = Vector2(185, 48)
	menu_btn.text = I18n.t("🏡 [ESC] 返回主菜单", "🏡 [ESC] Main Menu")
	UITheme.style_button(menu_btn, UITheme.PINK, UITheme.TEXT_MAIN, 15)
	menu_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		main_menu_requested.emit()
	)
	btns.add_child(menu_btn)
	_menu_btn = menu_btn

	retry_btn.focus_neighbor_left = menu_btn.get_path()
	retry_btn.focus_neighbor_right = char_btn.get_path()
	char_btn.focus_neighbor_left = retry_btn.get_path()
	char_btn.focus_neighbor_right = menu_btn.get_path()
	menu_btn.focus_neighbor_left = char_btn.get_path()
	menu_btn.focus_neighbor_right = retry_btn.get_path()
	UITheme.wire_focus_ring(_get_focus_ring())
	UITheme.safe_grab_focus(retry_btn)
	UITheme.defer_grab_focus(retry_btn)
	UIAnimator.stagger_in([card], 0.0)
