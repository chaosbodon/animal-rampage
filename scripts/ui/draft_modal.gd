class_name DraftModal
extends ColorRect

signal choice_picked(choice: Dictionary)
signal reroll_requested
signal banish_requested(choice: Dictionary)
signal declined

var _card_panel: PanelContainer = null
var _content: VBoxContainer = null
var _choices: Array = []
var _draft_mode: String = "level" # "level", "chest", "evo", "shrine"
var _open_guard: float = 0.0
var _pending_swap_choice: Dictionary = {}
var _swap_candidates: Array = []
var _pick_btns: Array[Button] = []
var _ban_btns: Array[Button] = []
var _reroll_btn: Button = null
var _decl_btn: Button = null
var _swap_btns: Array[Button] = []
var _swap_back_btn: Button = null
var _focused_card_idx: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.16, 0.10, 0.07, 0.58)
	visible = false
	theme = UITheme.get_theme()

	var dc := CenterContainer.new()
	dc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dc)

	_card_panel = PanelContainer.new()
	_card_panel.custom_minimum_size = Vector2(880, 0)
	_card_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_BG, UITheme.OUTLINE, 26, 4, 12, 24, 18))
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
	_card_panel.custom_minimum_size.x = minf(880.0, maxf(680.0, vw - 40.0))


func step_guard(delta: float) -> void:
	if visible and _open_guard > 0.0:
		_open_guard = maxf(0.0, _open_guard - delta)


func is_guard_ready() -> bool:
	return _open_guard <= 0.0


func open_draft(is_chest: bool, choices: Array, is_evo: bool = false, mode_override: String = "") -> void:
	_draft_mode = mode_override if mode_override != "" else ("evo" if is_evo else ("chest" if is_chest else "level"))
	_pending_swap_choice.clear()
	_swap_candidates.clear()
	_focused_card_idx = 0
	_open_guard = 0.42
	_update_responsive_width()
	refresh_choices(choices)
	UIAnimator.pop_in_modal(self, _card_panel)
	restore_focus()


func _get_first_enabled_btn(btns: Array[Button], preferred_idx: int = 0) -> Button:
	if btns.is_empty():
		return null
	var n := btns.size()
	var start := clampi(preferred_idx, 0, n - 1)
	for off in range(n):
		var b := btns[(start + off) % n]
		if is_instance_valid(b) and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			return b
	return null


func _sync_swap_disabled_if_dirty() -> void:
	if _pending_swap_choice.is_empty():
		return
	var swap_dirty := false
	for sb in _swap_btns:
		if is_instance_valid(sb) and sb.disabled != (sb.focus_mode == Control.FOCUS_NONE):
			swap_dirty = true
			break
	if swap_dirty:
		_wire_swap_focus_neighbors()


func _get_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	if not _pending_swap_choice.is_empty():
		for sb in _swap_btns:
			if is_instance_valid(sb) and not sb.disabled and sb.focus_mode != Control.FOCUS_NONE:
				ring.append(sb)
		if is_instance_valid(_swap_back_btn) and not _swap_back_btn.disabled and _swap_back_btn.focus_mode != Control.FOCUS_NONE:
			ring.append(_swap_back_btn)
		return ring
	for i in range(_pick_btns.size()):
		var pb := _pick_btns[i]
		if is_instance_valid(pb) and not pb.disabled and pb.focus_mode != Control.FOCUS_NONE:
			ring.append(pb)
		if i < _ban_btns.size():
			var bb := _ban_btns[i]
			if is_instance_valid(bb) and not bb.disabled and bb.focus_mode != Control.FOCUS_NONE:
				ring.append(bb)
	if is_instance_valid(_reroll_btn) and not _reroll_btn.disabled and _reroll_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_reroll_btn)
	if is_instance_valid(_decl_btn) and not _decl_btn.disabled and _decl_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_decl_btn)
	return ring


func _wire_focus_ring() -> void:
	var ring := _get_focus_ring()
	if is_instance_valid(_reroll_btn) and _reroll_btn.disabled:
		_reroll_btn.focus_next = NodePath("")
		_reroll_btn.focus_previous = NodePath("")
	UITheme.wire_focus_ring(ring)


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	_sync_swap_disabled_if_dirty()
	UITheme.handle_tab_ring_input(self, event, _get_focus_ring())


func restore_focus() -> void:
	if not visible:
		return
	if not _pending_swap_choice.is_empty():
		_sync_swap_disabled_if_dirty()
		var tgt := _get_first_enabled_btn(_swap_btns)
		if tgt == null and is_instance_valid(_swap_back_btn) and not _swap_back_btn.disabled:
			tgt = _swap_back_btn
		if tgt != null:
			UITheme.safe_grab_focus(tgt)
			UITheme.defer_grab_focus(tgt)
		return
	if _pick_btns.size() > 0:
		var idx := clampi(_focused_card_idx, 0, _pick_btns.size() - 1)
		var tgt := _get_first_enabled_btn(_pick_btns, idx)
		if tgt != null:
			UITheme.safe_grab_focus(tgt)
			UITheme.defer_grab_focus(tgt)


func refresh_choices(choices: Array, guard_sec: float = 0.0) -> void:
	_choices = choices
	_pending_swap_choice.clear()
	_swap_candidates.clear()
	if guard_sec > 0.0:
		_open_guard = guard_sec
	_rebuild_ui()


func close_draft() -> void:
	_pending_swap_choice.clear()
	_swap_candidates.clear()
	UIAnimator.hide_modal(self)


func _on_pick_choice(ch: Dictionary) -> void:
	if not is_guard_ready() or not _pending_swap_choice.is_empty():
		return
	if bool(ch.get("requires_swap", false)) and _pending_swap_choice.is_empty():
		var cur_ids: Array = GameState.buddies.keys()
		if cur_ids.size() >= BalanceConfig.MAX_SQUAD_BUDDIES:
			_pending_swap_choice = ch.duplicate(true)
			_swap_candidates = cur_ids
			_open_guard = 0.14
			AudioSynth.play("ui_click", -5.0, 1.1)
			_rebuild_ui()
			return
	choice_picked.emit(ch)


func _confirm_swap(old_bid: String) -> void:
	if not is_guard_ready() or _pending_swap_choice.is_empty():
		return
	var final_ch := _pending_swap_choice.duplicate(true)
	final_ch["replace_buddy_id"] = old_bid
	_pending_swap_choice.clear()
	_swap_candidates.clear()
	choice_picked.emit(final_ch)


func _cancel_swap() -> void:
	if not is_guard_ready():
		return
	_pending_swap_choice.clear()
	_swap_candidates.clear()
	_open_guard = 0.12
	AudioSynth.play("ui_click", -5.0, 0.92)
	_rebuild_ui()


func _on_reroll_pressed() -> void:
	if not is_guard_ready():
		return
	reroll_requested.emit()


func _on_banish_pressed(ch: Dictionary) -> void:
	if not is_guard_ready():
		return
	banish_requested.emit(ch)


func _on_decline_pressed() -> void:
	if not is_guard_ready():
		return
	AudioSynth.play("ui_click")
	declined.emit()


func _handle_wasd_focus(k: int, fallback_btn: Control) -> bool:
	var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if fo == null or not is_ancestor_of(fo):
		if k in [KEY_W, KEY_A, KEY_S, KEY_D] and fallback_btn != null and is_instance_valid(fallback_btn):
			UITheme.safe_grab_focus(fallback_btn)
			return true
		return false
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


func handle_input(event: InputEvent) -> bool:
	if not visible or _open_guard > 0.0:
		return false
	if not _pending_swap_choice.is_empty():
		_sync_swap_disabled_if_dirty()
		if event is InputEventKey and event.pressed and not event.echo:
			var k := GameState.get_event_key(event)
			if k == KEY_ESCAPE or k == KEY_R:
				_cancel_swap()
				return true
			elif k == KEY_1 and _swap_candidates.size() >= 1:
				if _swap_btns.size() < 1 or _swap_btns[0] == null or not _swap_btns[0].disabled:
					_confirm_swap(String(_swap_candidates[0]))
				return true
			elif k == KEY_2 and _swap_candidates.size() >= 2:
				if _swap_btns.size() < 2 or _swap_btns[1] == null or not _swap_btns[1].disabled:
					_confirm_swap(String(_swap_candidates[1]))
				return true
			elif k == KEY_3 and _swap_candidates.size() >= 3:
				if _swap_btns.size() < 3 or _swap_btns[2] == null or not _swap_btns[2].disabled:
					_confirm_swap(String(_swap_candidates[2]))
				return true
			var fb_swap: Control = _get_first_enabled_btn(_swap_btns)
			if fb_swap == null:
				fb_swap = _swap_back_btn
			if _handle_wasd_focus(k, fb_swap):
				return true
		elif event is InputEventJoypadButton and event.pressed and not event.is_echo():
			match (event as InputEventJoypadButton).button_index:
				JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_START:
					_cancel_swap()
					return true
				JOY_BUTTON_A:
					var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
					if fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
						(fo as BaseButton).pressed.emit()
						return true
		return false

	if event is InputEventKey and event.pressed and not event.echo:
		var k := GameState.get_event_key(event)
		if k == KEY_ESCAPE and _draft_mode == "shrine":
			_on_decline_pressed()
			return true
		elif k == KEY_1 and _choices.size() >= 1:
			_on_pick_choice(_choices[0])
			return true
		elif k == KEY_2 and _choices.size() >= 2:
			_on_pick_choice(_choices[1])
			return true
		elif k == KEY_3 and _choices.size() >= 3:
			_on_pick_choice(_choices[2])
			return true
		elif k == KEY_R and _draft_mode != "evo" and _draft_mode != "shrine":
			_on_reroll_pressed()
			return true
		elif (k == KEY_X or k == KEY_B) and _draft_mode != "evo" and _draft_mode != "shrine":
			var bidx := clampi(_focused_card_idx, 0, maxi(0, _choices.size() - 1))
			if bidx < _choices.size():
				var ch: Dictionary = _choices[bidx]
				if bool(ch.get("can_banish", false)) and GameState.draft_banishes > 0:
					_on_banish_pressed(ch)
					return true
		var fb_pick: Control = _get_first_enabled_btn(_pick_btns)
		if _handle_wasd_focus(k, fb_pick):
			return true
	elif event is InputEventJoypadButton and event.pressed and not event.is_echo():
		match event.button_index:
			JOY_BUTTON_A:
				var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
					(fo as BaseButton).pressed.emit()
					return true
			JOY_BUTTON_B, JOY_BUTTON_START:
				if _draft_mode == "shrine":
					_on_decline_pressed()
					return true
			JOY_BUTTON_X:
				if _draft_mode != "evo" and _draft_mode != "shrine":
					var bidx := clampi(_focused_card_idx, 0, maxi(0, _choices.size() - 1))
					if bidx < _choices.size():
						var ch: Dictionary = _choices[bidx]
						if bool(ch.get("can_banish", false)) and GameState.draft_banishes > 0:
							_on_banish_pressed(ch)
							return true
			JOY_BUTTON_Y:
				if _draft_mode != "evo" and _draft_mode != "shrine":
					_on_reroll_pressed()
					return true
	return false


func _rebuild_ui() -> void:
	if _content == null:
		return
	for c in _content.get_children():
		c.queue_free()
	_pick_btns.clear()
	_ban_btns.clear()
	_reroll_btn = null
	_decl_btn = null
	_swap_btns.clear()
	_swap_back_btn = null

	if not _pending_swap_choice.is_empty():
		_rebuild_swap_picker_ui()
		return

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	match _draft_mode:
		"evo":
			title.text = I18n.t("🌟 %s 专属形态进化！选择一项永久机制质变！", "🌟 %s Hero Evolution! Pick a Permanent Upgrade!") % I18n.tx(GameState.get_animal_data()["name"])
			title.add_theme_color_override("font_color", Color("#C46A00"))
		"shrine":
			title.text = I18n.t("🔮 黑市神龛血契！选择 1 项「变律遗物」（或安全离开）", "🔮 Shrine Blood Pact! Choose 1 Curse Relic (or Leave Safely)")
			title.add_theme_color_override("font_color", Color("#6B3FA0"))
		"chest":
			title.text = I18n.t("✨ 暴走觉醒宝箱！挑选强力小伙伴或高品质成长卡！", "✨ Rampage Chest! Pick a Buddy or High-Tier Card!")
		_:
			title.text = I18n.t("⭐ 暴走升级 Lv.%d！选一张成长卡！", "⭐ Level Up Lv.%d! Pick an Upgrade!") % GameState.level
	_content.add_child(title)

	# --- LIVE BUILD OVERVIEW STRIP (4 Archetypes + Active / 1-Away Duo Fusions!) ---
	_build_overview_strip()

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	if _draft_mode == "evo":
		sub.text = I18n.t(
			"点击或 [1/2/3] · 方向键/摇杆选择 + [Enter/A] 确认 · 专属形态进化池（绝不稀释普通 BD 池！）",
			"Click or [1/2/3] · Arrows/Stick + [Enter/A] · Dedicated Hero Evolution Pool!"
		)
	elif _draft_mode == "shrine":
		sub.text = I18n.t(
			"点击或 [1/2/3] · 方向键/摇杆选择 + [Enter/A] 确认 · [ESC/B] 婉拒所有遗物并安全离开",
			"Click or [1/2/3] · Arrows/Stick + [Enter/A] · [ESC/B] Decline All & Leave Safely"
		)
	else:
		sub.text = I18n.t(
			"点击或 [1/2/3] · 方向键/摇杆选择 + [Enter/A] 确认 · [X] 禁用 · [R/Y] 换一批 · [%s/Start] 暂停",
			"Click or [1/2/3] · [Enter/A] Pick · [X] Banish · [R/Y] Reroll · [%s/Start] Pause"
		) % GameState.get_action_key_label("pause_game")
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	_content.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_content.add_child(row)

	var card_nodes: Array = []
	for idx in range(_choices.size()):
		var ch: Dictionary = _choices[idx]
		var card := _make_choice_card(ch, idx)
		row.add_child(card)
		UIAnimator.attach_card_hover(card, 1.032)
		card_nodes.append(card)

	# Bottom Reroll & Banish Status Row (or Decline button in Shrine mode!)
	if _draft_mode == "shrine":
		var bot_row := HBoxContainer.new()
		bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_content.add_child(bot_row)
		var decl_btn := Button.new()
		decl_btn.custom_minimum_size = Vector2(300, 42)
		decl_btn.text = I18n.t("🚶 婉拒所有遗物，安全离开 [ESC/B]", "🚶 Decline All & Leave Safely [ESC/B]")
		UITheme.style_button(decl_btn, Color("#ECE5DC"), UITheme.TEXT_MAIN, 14)
		decl_btn.pressed.connect(_on_decline_pressed)
		bot_row.add_child(decl_btn)
		_decl_btn = decl_btn
	elif _draft_mode != "evo":
		var bot_row := HBoxContainer.new()
		bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
		bot_row.add_theme_constant_override("separation", 14)
		_content.add_child(bot_row)

		var reroll_btn := Button.new()
		reroll_btn.custom_minimum_size = Vector2(270, 40)
		reroll_btn.text = I18n.t("🎲 [R / Y] 换一批成长卡 (剩余 %d 次)", "🎲 [R / Y] Reroll Cards (%d left)") % GameState.draft_rerolls
		reroll_btn.disabled = (GameState.draft_rerolls <= 0)
		UITheme.style_button(reroll_btn, UITheme.CARD_WARM, UITheme.TEXT_MAIN, 14, not reroll_btn.disabled)
		reroll_btn.pressed.connect(_on_reroll_pressed)
		bot_row.add_child(reroll_btn)
		_reroll_btn = reroll_btn

		var ban_pill := PanelContainer.new()
		ban_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF2F2") if GameState.draft_banishes > 0 else Color("#EFEAE4"), Color("#E87A7A") if GameState.draft_banishes > 0 else UITheme.OUTLINE_SOFT, 14, 2, 0, 14, 8))
		bot_row.add_child(ban_pill)
		var ban_lbl := Label.new()
		ban_lbl.text = I18n.t("🚫 本局剩余禁用：%d 次（已禁用 %d 张）", "🚫 Banishes Left: %d (Banished: %d)") % [GameState.draft_banishes, GameState.banished_ids.size()]
		ban_lbl.add_theme_font_size_override("font_size", 13)
		ban_lbl.add_theme_color_override("font_color", Color("#B8323F") if GameState.draft_banishes > 0 else UITheme.TEXT_MUTED)
		ban_pill.add_child(ban_lbl)

	_wire_choice_focus_neighbors()
	restore_focus()
	UIAnimator.stagger_in(card_nodes, 0.05)


func _wire_choice_focus_neighbors() -> void:
	var n := _pick_btns.size()
	if n == 0:
		return
	if is_instance_valid(_reroll_btn) and _reroll_btn.disabled:
		_reroll_btn.focus_mode = Control.FOCUS_NONE
		_reroll_btn.focus_neighbor_left = NodePath("")
		_reroll_btn.focus_neighbor_right = NodePath("")
		_reroll_btn.focus_neighbor_top = NodePath("")
		_reroll_btn.focus_neighbor_bottom = NodePath("")
	var bot_tgt: Button = _decl_btn if _decl_btn != null else (_reroll_btn if (_reroll_btn != null and not _reroll_btn.disabled) else null)
	for i in range(n):
		var pb := _pick_btns[i]
		var bb: Button = _ban_btns[i] if i < _ban_btns.size() else null
		var prev_pb := _pick_btns[(i - 1 + n) % n]
		var prev_bb: Button = _ban_btns[(i - 1 + n) % n] if ((i - 1 + n) % n) < _ban_btns.size() else null
		var nxt_pb := _pick_btns[(i + 1) % n]

		pb.focus_neighbor_left = prev_bb.get_path() if prev_bb != null else prev_pb.get_path()
		pb.focus_neighbor_right = bb.get_path() if bb != null else nxt_pb.get_path()
		if bot_tgt != null:
			pb.focus_neighbor_bottom = bot_tgt.get_path()
			pb.focus_neighbor_top = bot_tgt.get_path()
		else:
			pb.focus_neighbor_bottom = pb.get_path()
			pb.focus_neighbor_top = pb.get_path()
		if bb != null:
			bb.focus_neighbor_left = pb.get_path()
			bb.focus_neighbor_right = nxt_pb.get_path()
			if bot_tgt != null:
				bb.focus_neighbor_bottom = bot_tgt.get_path()
				bb.focus_neighbor_top = bot_tgt.get_path()
			else:
				bb.focus_neighbor_bottom = bb.get_path()
				bb.focus_neighbor_top = bb.get_path()
	if bot_tgt != null:
		var mid_pb := _pick_btns[mini(1, n - 1)]
		bot_tgt.focus_neighbor_top = mid_pb.get_path()
		bot_tgt.focus_neighbor_bottom = mid_pb.get_path()
		bot_tgt.focus_neighbor_left = _pick_btns[0].get_path()
		bot_tgt.focus_neighbor_right = _pick_btns[n - 1].get_path()
	_wire_focus_ring()


func _build_overview_strip() -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CARD_WARM, UITheme.OUTLINE_SOFT, 14, 2, 0, 14, 8))
	_content.add_child(strip)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 5)
	strip.add_child(sv)

	var pts := GameState.get_archetype_points()
	var arch_row := HBoxContainer.new()
	arch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	arch_row.add_theme_constant_override("separation", 10)
	sv.add_child(arch_row)

	var hdr := Label.new()
	hdr.text = I18n.t("🧭 当前构筑：", "🧭 Build:")
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", UITheme.OUTLINE)
	arch_row.add_child(hdr)

	for arch_id in DataCatalog.ARCHETYPE_ORDER:
		var ad: Dictionary = DataCatalog.BD_ARCHETYPES[arch_id]
		var p: int = int(pts.get(arch_id, 0))
		var is_4 := p >= BalanceConfig.RESONANCE_TIER_2
		var is_2 := p >= BalanceConfig.RESONANCE_TIER_1
		var chip := PanelContainer.new()
		var bg: Color = Color("#FFF3CC") if is_4 else (Color("#EEF7FF") if is_2 else Color("#F6F0E8"))
		var bd: Color = Color("#FFB703") if is_4 else (Color(ad["color"]) if is_2 else UITheme.OUTLINE_SOFT)
		chip.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg, bd, 10, 2, 0, 8, 3))
		arch_row.add_child(chip)
		var cl := Label.new()
		var tag := I18n.t("★4件觉醒", "★4pc") if is_4 else (I18n.t("·2件共振", "·2pc") if is_2 else ("(%d/2)" % p))
		cl.text = "%s %s %d %s" % [ad["icon"], I18n.tx(ad["short"]), p, tag]
		cl.add_theme_font_size_override("font_size", 12)
		cl.add_theme_color_override("font_color", UITheme.OUTLINE if p > 0 else UITheme.TEXT_MUTED)
		chip.add_child(cl)

	# Row 2: Active Duo Fusions OR 1-point-away fusion hints!
	var active_fusions := GameState.get_active_fusions()
	var active_names: Array[String] = []
	var near_names: Array[String] = []
	for f in DataCatalog.DUO_FUSIONS:
		var fid := String(f["id"])
		if fid in active_fusions:
			active_names.append("%s%s" % [f["icon"], I18n.tx(f["name"])])
		else:
			var req: Array = f["req"]
			var p0 := int(pts.get(String(req[0]), 0))
			var p1 := int(pts.get(String(req[1]), 0))
			if (p0 >= 2 and p1 == 1) or (p1 >= 2 and p0 == 1):
				var need_id := String(req[1]) if p0 >= 2 else String(req[0])
				var need_ad: Dictionary = DataCatalog.BD_ARCHETYPES[need_id]
				near_names.append(I18n.t("%s%s(差1%s)", "%s%s(need 1 %s)") % [f["icon"], I18n.tx(f["name"]), I18n.tx(need_ad["short"])])

	var fline := Label.new()
	fline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fline.add_theme_font_size_override("font_size", 12)
	var parts: Array[String] = []
	if active_names.size() > 0:
		parts.append(I18n.t("💫 已激活融合：", "💫 Active Fusions: ") + " · ".join(active_names))
	if near_names.size() > 0:
		parts.append(I18n.t("🔥 即将解锁：", "🔥 1 Away: ") + " / ".join(near_names.slice(0, 2)))
	if parts.is_empty():
		parts.append(I18n.t("💡 任意双流派各 ≥2 点即可解锁 6 大跨流派 3D 双核融合技！", "💡 Reach ≥2 pts in any 2 styles to unlock 6 Duo-Archetype Fusions!"))
	fline.text = "   |   ".join(parts)
	fline.add_theme_color_override("font_color", Color("#C46A00") if (active_names.size() > 0 or near_names.size() > 0) else UITheme.TEXT_MUTED)
	sv.add_child(fline)


func _make_choice_card(ch: Dictionary, idx: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var is_hl := bool(ch.get("activates_synergy", false))
	var rarity := int(ch.get("rarity", 1))
	var card_bg: Color = ch.get("card_bg", Color("#FFFBF0") if is_hl else Color("#FFFDF8"))
	var border_w := 4 if (is_hl or rarity >= 3) else 3
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(card_bg, ch["color"], 20, border_w, 6, 14, 12))
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_on_pick_choice(ch)
	)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	cv.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(cv)

	var badge := Label.new()
	badge.text = ch["badge"]
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size", 12)
	var badge_col: Color = Color("#8E4CE6") if rarity >= 4 else (UITheme.SKY_DARK if rarity == 3 else (UITheme.MINT_DARK if rarity == 2 else UITheme.PINK_DARK))
	badge.add_theme_color_override("font_color", badge_col)
	cv.add_child(badge)

	var icon_l := Label.new()
	icon_l.text = ch["icon"]
	icon_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_l.add_theme_font_size_override("font_size", 36)
	cv.add_child(icon_l)

	var name_l := Label.new()
	name_l.text = ch["title"]
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l.add_theme_font_size_override("font_size", 19)
	cv.add_child(name_l)

	var stat_line: String = String(ch.get("stat_line", ""))
	if stat_line != "":
		var stat_pill := PanelContainer.new()
		stat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stat_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF8E8") if rarity >= 2 else Color("#F6F1EA"), ch["color"], 9, 1, 0, 8, 3))
		cv.add_child(stat_pill)
		var stl := Label.new()
		stl.text = stat_line
		stl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stl.add_theme_font_size_override("font_size", 12)
		stl.add_theme_color_override("font_color", UITheme.OUTLINE)
		stat_pill.add_child(stl)

	var syn_note: String = String(ch.get("synergy_note", ""))
	if syn_note != "":
		var syn_l := Label.new()
		syn_l.text = syn_note
		syn_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		syn_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		syn_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		syn_l.add_theme_font_size_override("font_size", 12)
		syn_l.add_theme_color_override("font_color", Color("#D97706") if is_hl else UITheme.SKY_DARK)
		cv.add_child(syn_l)

	var desc_l := Label.new()
	desc_l.text = GameState.format_key_tokens(String(ch["desc"]))
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.custom_minimum_size = Vector2(0, 62)
	desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_l.add_theme_font_size_override("font_size", 13)
	desc_l.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	cv.add_child(desc_l)

	var btn_sp := Control.new()
	btn_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(btn_sp)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	cv.add_child(act_row)

	var pick_btn := Button.new()
	pick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick_btn.custom_minimum_size = Vector2(0, 42)
	pick_btn.text = I18n.t("[%d] 就选这个！", "[%d] Pick This!") % (idx + 1)
	UITheme.style_button(pick_btn, ch["color"], UITheme.TEXT_MAIN, 14)
	pick_btn.focus_entered.connect(func(): _focused_card_idx = idx)
	pick_btn.pressed.connect(func(): _on_pick_choice(ch))
	act_row.add_child(pick_btn)
	_pick_btns.append(pick_btn)

	if bool(ch.get("can_banish", false)) and GameState.draft_banishes > 0:
		var ban_btn := Button.new()
		ban_btn.custom_minimum_size = Vector2(72, 42)
		ban_btn.text = I18n.t("🚫禁[X]", "🚫Ban[X]")
		ban_btn.tooltip_text = I18n.t("本局永久禁用此卡并刷新（消耗 1 次禁用，快捷键 [X]）", "Banish this card for the rest of the run & reroll ([X])")
		UITheme.style_button(ban_btn, Color("#FFE8E8"), Color("#B8323F"), 12)
		ban_btn.focus_entered.connect(func(): _focused_card_idx = idx)
		ban_btn.pressed.connect(func(): _on_banish_pressed(ch))
		act_row.add_child(ban_btn)
		_ban_btns.append(ban_btn)
	else:
		_ban_btns.append(null)

	return card


func _rebuild_swap_picker_ui() -> void:
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.text = I18n.t("🔄 满编换阵：选择要替换的现有小伙伴 → 迎入 %s %s", "🔄 Squad Full: Choose a Buddy to Replace with %s %s") % [_pending_swap_choice.get("icon", "🐾"), _pending_swap_choice.get("title", "")]
	_content.add_child(title)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.text = I18n.t("新小伙伴将继承旧小伙伴的等级 -1（最低 Lv.1）！按 [1/2/3] 确认替换，或按 [ESC/R] 返回重选", "New buddy inherits old level -1 (min Lv.1)! Press [1/2/3] to swap, or [ESC/R] to go back")
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	_content.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_content.add_child(row)

	var joy_tags := ["X", "A", "B"]
	var card_nodes: Array = []
	for idx in range(_swap_candidates.size()):
		var old_bid := String(_swap_candidates[idx])
		var bd: Dictionary = DataCatalog.BUDDIES[old_bid]
		var old_lv := int(GameState.buddies.get(old_bid, 1))
		var inh_lv := clampi(maxi(1, old_lv - 1), 1, GameState.MAX_BUDDY_LEVEL)
		var b_arch := String(DataCatalog.BUDDY_ARCHETYPE.get(old_bid, ""))
		var arch_tag := ""
		if DataCatalog.BD_ARCHETYPES.has(b_arch):
			var bad: Dictionary = DataCatalog.BD_ARCHETYPES[b_arch]
			arch_tag = "%s%s" % [bad["icon"], I18n.tx(bad["short"])]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF8"), bd["accent"], 20, 3, 6, 14, 12))
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				_confirm_swap(old_bid)
		)
		row.add_child(card)
		UIAnimator.attach_card_hover(card, 1.03)
		card_nodes.append(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 7)
		cv.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_child(cv)

		var bdg := Label.new()
		bdg.text = I18n.t("当前 Lv.%d · %s", "Current Lv.%d · %s") % [old_lv, arch_tag]
		bdg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bdg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bdg.add_theme_font_size_override("font_size", 12)
		bdg.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		cv.add_child(bdg)

		var ic := Label.new()
		ic.text = String(bd["icon"])
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.add_theme_font_size_override("font_size", 36)
		cv.add_child(ic)

		var nm := Label.new()
		nm.text = I18n.tx(String(bd["name"]))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.add_theme_font_size_override("font_size", 18)
		cv.add_child(nm)

		var info := Label.new()
		info.text = I18n.t("替换后：%s %s 将以 Lv.%d 入队", "After swap: %s %s joins at Lv.%d") % [_pending_swap_choice.get("icon", "🐾"), _pending_swap_choice.get("title", ""), inh_lv]
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_font_size_override("font_size", 13)
		info.add_theme_color_override("font_color", Color("#C46A00"))
		cv.add_child(info)

		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(sp)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 42)
		btn.text = I18n.t("[%d] 替换它!", "[%d] Swap!") % (idx + 1)
		UITheme.style_button(btn, bd["accent"], UITheme.TEXT_MAIN, 14)
		btn.pressed.connect(func(): _confirm_swap(old_bid))
		cv.add_child(btn)
		_swap_btns.append(btn)

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(bot)
	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(260, 40)
	back_btn.text = I18n.t("↩️ 返回重选抽卡 [ESC/R/B]", "↩️ Back to Draft [ESC/R/B]")
	UITheme.style_button(back_btn, Color("#ECE5DC"), UITheme.TEXT_MAIN, 14)
	back_btn.pressed.connect(_cancel_swap)
	bot.add_child(back_btn)
	_swap_back_btn = back_btn

	_wire_swap_focus_neighbors()
	restore_focus()
	UIAnimator.stagger_in(card_nodes, 0.04)


func _wire_swap_focus_neighbors() -> void:
	var active_swaps: Array[Button] = []
	for sb in _swap_btns:
		if not is_instance_valid(sb):
			continue
		if sb.disabled:
			sb.focus_mode = Control.FOCUS_NONE
			sb.focus_neighbor_left = NodePath("")
			sb.focus_neighbor_right = NodePath("")
			sb.focus_neighbor_top = NodePath("")
			sb.focus_neighbor_bottom = NodePath("")
			sb.focus_next = NodePath("")
			sb.focus_previous = NodePath("")
		else:
			sb.focus_mode = Control.FOCUS_ALL
			active_swaps.append(sb)
	var an := active_swaps.size()
	var back_path := _swap_back_btn.get_path() if is_instance_valid(_swap_back_btn) else NodePath("")
	for i in range(an):
		var sb := active_swaps[i]
		sb.focus_neighbor_left = active_swaps[(i - 1 + an) % an].get_path()
		sb.focus_neighbor_right = active_swaps[(i + 1) % an].get_path()
		sb.focus_neighbor_bottom = back_path
		sb.focus_neighbor_top = back_path
	if is_instance_valid(_swap_back_btn):
		if an > 0:
			_swap_back_btn.focus_neighbor_top = active_swaps[mini(1, an - 1)].get_path()
			_swap_back_btn.focus_neighbor_bottom = active_swaps[mini(1, an - 1)].get_path()
			_swap_back_btn.focus_neighbor_left = active_swaps[0].get_path()
			_swap_back_btn.focus_neighbor_right = active_swaps[an - 1].get_path()
		else:
			_swap_back_btn.focus_neighbor_top = back_path
			_swap_back_btn.focus_neighbor_bottom = back_path
			_swap_back_btn.focus_neighbor_left = back_path
			_swap_back_btn.focus_neighbor_right = back_path
	_wire_focus_ring()
	var vp := get_viewport() if is_inside_tree() else null
	var fo := vp.gui_get_focus_owner() if vp != null else null
	if fo is Button and (fo as Button) in _swap_btns and (fo as Button).disabled:
		restore_focus()
