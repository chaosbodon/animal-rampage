class_name StreetShopModal
extends ColorRect

signal item_purchased(item: Dictionary)
signal closed

var _card_panel: PanelContainer = null
var _content: VBoxContainer = null
var _inventory: Array = []
var _act_idx: int = 1
var _reroll_cost: int = 10
var _open_guard: float = 0.0
var _focus_idx: int = 0
var _focus_target: String = "buy_0"
var _card_panels: Array[PanelContainer] = []
var _lock_btns: Array[Button] = []
var _buy_btns: Array[Button] = []
var _reroll_btn: Button = null
var _go_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.14, 0.10, 0.08, 0.62)
	visible = false
	theme = UITheme.get_theme()

	var dc := CenterContainer.new()
	dc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dc)

	_card_panel = PanelContainer.new()
	_card_panel.custom_minimum_size = Vector2(880, 0)
	_card_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_BG, UITheme.OUTLINE, 26, 4, 12, 22, 18))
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


func open_shop(act_idx: int, preserve_inventory: bool = false) -> void:
	_act_idx = act_idx
	_open_guard = 0.25
	_update_responsive_width()
	if not preserve_inventory or _inventory.is_empty():
		_reroll_cost = 10 + maxi(0, act_idx - 1) * 4
		_inventory = GameState.roll_shop_inventory(act_idx)
		_focus_idx = 0
		_focus_target = "buy_0"
	else:
		_inventory = GameState.validate_shop_inventory(_inventory, act_idx)
		_focus_idx = clampi(_focus_idx, 0, maxi(0, _inventory.size() - 1))
		_focus_target = "buy_%d" % _focus_idx
	_rebuild_ui()
	UIAnimator.pop_in_modal(self, _card_panel)
	_restore_shop_focus()


func are_all_items_sold() -> bool:
	if _inventory.is_empty():
		return true
	for it in _inventory:
		if not bool((it as Dictionary).get("sold", false)):
			return false
	return true


func close_shop(force: bool = false) -> void:
	if not force and not is_guard_ready():
		return
	GameState.save_locked_shop_items(_inventory)
	UIAnimator.hide_modal(self)
	closed.emit()


func get_inventory() -> Array:
	return _inventory


func _set_focus_card(idx: int, target_key: String) -> void:
	_focus_idx = idx
	_focus_target = target_key
	for i in range(_card_panels.size()):
		var cp := _card_panels[i]
		if not is_instance_valid(cp) or i >= _inventory.size():
			continue
		var it: Dictionary = _inventory[i]
		var sold := bool(it.get("sold", false))
		var locked := bool(it.get("locked", false))
		var focused := (i == _focus_idx)
		var bg := Color("#EFEAE4") if sold else (Color("#FFF9E6") if (locked or focused) else Color("#FFFDF8"))
		var bcol: Color = UITheme.OUTLINE_SOFT if sold else (Color("#FFB703") if (locked or focused) else it["color"])
		cp.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg, bcol, 18, 4 if (locked or focused) else 3, 4, 12, 10))


func _get_shop_focus_ring() -> Array[Control]:
	var ring: Array[Control] = []
	for lb in _lock_btns:
		if is_instance_valid(lb) and not lb.disabled and lb.focus_mode != Control.FOCUS_NONE:
			ring.append(lb)
	for bb in _buy_btns:
		if is_instance_valid(bb) and not bb.disabled and bb.focus_mode != Control.FOCUS_NONE:
			ring.append(bb)
	if is_instance_valid(_reroll_btn) and not _reroll_btn.disabled and _reroll_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_reroll_btn)
	if is_instance_valid(_go_btn) and not _go_btn.disabled and _go_btn.focus_mode != Control.FOCUS_NONE:
		ring.append(_go_btn)
	return ring


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or UITheme.has_higher_visible_sibling(self):
		return
	UITheme.handle_tab_ring_input(self, event, _get_shop_focus_ring())


func _move_shop_focus(side: Side) -> void:
	var vp := get_viewport()
	var fo := vp.gui_get_focus_owner() if vp != null else null
	if fo == null or not is_ancestor_of(fo):
		_restore_shop_focus()
		fo = vp.gui_get_focus_owner() if vp != null else null
		if fo == null or not is_ancestor_of(fo):
			return
	var nxt := fo.find_valid_focus_neighbor(side)
	if nxt != null and nxt != fo:
		UITheme.safe_grab_focus(nxt)
		var bi := _buy_btns.find(nxt)
		if bi >= 0:
			_set_focus_card(bi, "buy_%d" % bi)
		else:
			var li := _lock_btns.find(nxt)
			if li >= 0:
				_set_focus_card(li, "lock_%d" % li)
			elif nxt == _reroll_btn:
				_focus_target = "reroll"
			elif nxt == _go_btn:
				_focus_target = "go"
		AudioSynth.play("ui_hover", -9.0)


func handle_input(event: InputEvent) -> bool:
	if not visible or not is_guard_ready():
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		var k := GameState.get_event_key(event)
		if k == KEY_ESCAPE or k == KEY_ENTER or k == KEY_KP_ENTER:
			AudioSynth.play("ui_click")
			close_shop(false)
			return true
		elif k == KEY_R:
			_on_reroll()
			return true
		elif k == KEY_W or k == KEY_UP:
			_move_shop_focus(SIDE_TOP)
			return true
		elif k == KEY_S or k == KEY_DOWN:
			_move_shop_focus(SIDE_BOTTOM)
			return true
		elif k == KEY_LEFT or k == KEY_A:
			_move_shop_focus(SIDE_LEFT)
			return true
		elif k == KEY_RIGHT or k == KEY_D:
			_move_shop_focus(SIDE_RIGHT)
			return true
		elif k >= KEY_1 and k <= KEY_4:
			var idx := k - KEY_1
			if idx < _inventory.size():
				_focus_idx = idx
				_focus_target = "buy_%d" % idx
				_try_buy(idx)
				return true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_B or event.button_index == JOY_BUTTON_START:
			AudioSynth.play("ui_click")
			close_shop(false)
			return true
		elif event.button_index == JOY_BUTTON_Y:
			_on_reroll()
			return true
		elif event.button_index == JOY_BUTTON_DPAD_UP:
			_move_shop_focus(SIDE_TOP)
			return true
		elif event.button_index == JOY_BUTTON_DPAD_DOWN:
			_move_shop_focus(SIDE_BOTTOM)
			return true
		elif event.button_index == JOY_BUTTON_DPAD_LEFT or event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_move_shop_focus(SIDE_LEFT)
			return true
		elif event.button_index == JOY_BUTTON_DPAD_RIGHT or event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_move_shop_focus(SIDE_RIGHT)
			return true
		elif event.button_index == JOY_BUTTON_A and not event.is_echo():
			var fo := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if fo is BaseButton and not (fo as BaseButton).disabled and is_ancestor_of(fo):
				(fo as BaseButton).pressed.emit()
				return true
			if fo == null or not is_ancestor_of(fo):
				_try_buy(_focus_idx)
			return true
		elif event.button_index == JOY_BUTTON_X:
			_toggle_lock(_focus_idx)
			return true
	return false


func _try_buy(idx: int) -> void:
	if not visible or not is_guard_ready():
		return
	if idx < 0 or idx >= _inventory.size():
		return
	var it: Dictionary = _inventory[idx]
	if bool(it.get("sold", false)):
		return
	if not GameState.is_shop_item_valid(it):
		_inventory = GameState.validate_shop_inventory(_inventory, _act_idx)
		AudioSynth.play("player_hurt", -8.0, 1.3)
		_rebuild_ui()
		return
	var cost := int(it.get("cost", 0))
	if not GameState.spend_coins(cost):
		AudioSynth.play("player_hurt", -8.0, 1.3)
		return
	it["sold"] = true
	it["locked"] = false
	AudioSynth.play("buy", -4.0, 1.1)
	item_purchased.emit(it)
	_rebuild_ui()


func _toggle_lock(idx: int) -> void:
	if not visible or not is_guard_ready():
		return
	if idx < 0 or idx >= _inventory.size():
		return
	var it: Dictionary = _inventory[idx]
	if bool(it.get("sold", false)):
		return
	it["locked"] = not bool(it.get("locked", false))
	AudioSynth.play("ui_click", -5.0, 1.15 if bool(it["locked"]) else 0.9)
	_rebuild_ui()


func _on_reroll() -> void:
	if not visible or not is_guard_ready():
		return
	if not GameState.spend_coins(_reroll_cost):
		AudioSynth.play("player_hurt", -8.0, 1.3)
		return
	AudioSynth.play("ui_click", -4.0, 1.2)
	_reroll_cost += 6
	# Preserve locked items across reroll!
	GameState.save_locked_shop_items(_inventory)
	_inventory = GameState.roll_shop_inventory(_act_idx)
	_rebuild_ui()


func _rebuild_ui() -> void:
	if _content == null:
		return
	for c in _content.get_children():
		c.queue_free()
	_card_panels.clear()
	_lock_btns.clear()
	_buy_btns.clear()
	_reroll_btn = null
	_go_btn = null

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	_content.add_child(hdr)

	var title := Label.new()
	title.text = I18n.t("🚚 街头盲盒补给车 · 第 %d 幕休整", "🚚 Street Supply Van · Act %d Pit Stop") % _act_idx
	title.add_theme_font_size_override("font_size", 24)
	hdr.add_child(title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7DC"), Color("#FFB703"), 14, 3, 2, 14, 6))
	hdr.add_child(coin_pill)
	var coin_lbl := Label.new()
	coin_lbl.text = I18n.t("🪙 静音币：%d", "🪙 Coins: %d") % GameState.quiet_coins
	coin_lbl.add_theme_font_size_override("font_size", 17)
	coin_lbl.add_theme_color_override("font_color", UITheme.OUTLINE)
	coin_pill.add_child(coin_lbl)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.text = I18n.t("按 [1~4] / 手柄[◀▶+A] 购买 · 🔒/[X] 锁定保留至下一幕 · [R/Y] 刷新 · [Enter/ESC/B] 离开（未买完可再次进店）", "[1-4] or ◀▶+A to Buy · 🔒/[X] Lock for Next Act · [R/Y] Reroll · [Enter/ESC/B] Leave")
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	_content.add_child(sub)

	# 4-Column Shop Grid
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_content.add_child(row)

	for idx in range(_inventory.size()):
		var it: Dictionary = _inventory[idx]
		var sold := bool(it.get("sold", false))
		var locked := bool(it.get("locked", false))
		var focused := (idx == _focus_idx)
		var cost := int(it.get("cost", 0))
		var afford := GameState.quiet_coins >= cost

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg := Color("#EFEAE4") if sold else (Color("#FFF9E6") if (locked or focused) else Color("#FFFDF8"))
		var bcol: Color = UITheme.OUTLINE_SOFT if sold else (Color("#FFB703") if (locked or focused) else it["color"])
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg, bcol, 18, 4 if (locked or focused) else 3, 4, 12, 10))
		row.add_child(card)
		_card_panels.append(card)
		if not sold:
			UIAnimator.attach_card_hover(card, 1.028)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		cv.add_child(top_r)
		var bdg := Label.new()
		bdg.text = String(it.get("badge", ""))
		bdg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bdg.add_theme_font_size_override("font_size", 11)
		bdg.add_theme_color_override("font_color", UITheme.PINK_DARK)
		top_r.add_child(bdg)

		if not sold:
			var lock_btn := Button.new()
			lock_btn.text = "🔒" if locked else "🔓"
			lock_btn.tooltip_text = I18n.t("锁定商品保留到下一次刷新/下一幕", "Lock item across rerolls & next act")
			lock_btn.custom_minimum_size = Vector2(34, 26)
			UITheme.style_button(lock_btn, Color("#FFD166") if locked else Color("#F4EDE4"), UITheme.TEXT_MAIN, 8)
			lock_btn.focus_entered.connect(_set_focus_card.bind(idx, "lock_%d" % idx))
			lock_btn.pressed.connect(_toggle_lock.bind(idx))
			top_r.add_child(lock_btn)
			_lock_btns.append(lock_btn)
		else:
			_lock_btns.append(null)

		var ic := Label.new()
		ic.text = "✅" if sold else String(it["icon"])
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.add_theme_font_size_override("font_size", 34)
		cv.add_child(ic)

		var nm := Label.new()
		nm.text = String(it["title"])
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 17)
		cv.add_child(nm)

		var sl: String = String(it.get("stat_line", ""))
		if sl != "":
			var spc := PanelContainer.new()
			spc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFF7E4"), bcol, 8, 1, 0, 6, 3))
			cv.add_child(spc)
			var sll := Label.new()
			sll.text = sl
			sll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sll.add_theme_font_size_override("font_size", 11)
			spc.add_child(sll)

		var desc := Label.new()
		desc.text = GameState.format_key_tokens(String(it["desc"]))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(0, 58)
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		cv.add_child(desc)

		var bsp := Control.new()
		bsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(bsp)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(0, 40)
		if sold:
			buy_btn.text = I18n.t("✅ 已售罄", "✅ Sold Out")
			buy_btn.disabled = true
			UITheme.style_button(buy_btn, Color("#E5DDD5"), UITheme.TEXT_MUTED, 12, false)
		else:
			buy_btn.text = I18n.t("[%d] 🪙 %d 购买", "[%d] 🪙 %d Buy") % [idx + 1, cost]
			buy_btn.disabled = not afford
			UITheme.style_button(buy_btn, it["color"] if afford else Color("#E5DDD5"), UITheme.TEXT_MAIN, 12, afford)
			buy_btn.focus_entered.connect(_set_focus_card.bind(idx, "buy_%d" % idx))
			buy_btn.pressed.connect(_try_buy.bind(idx))
		cv.add_child(buy_btn)
		_buy_btns.append(buy_btn)

	# Bottom Actions
	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 16)
	_content.add_child(bot)

	var reroll_btn := Button.new()
	reroll_btn.custom_minimum_size = Vector2(240, 44)
	reroll_btn.text = I18n.t("🎲 [R] 刷新货架 (🪙 %d)", "🎲 [R] Reroll Stock (🪙 %d)") % _reroll_cost
	reroll_btn.disabled = GameState.quiet_coins < _reroll_cost
	UITheme.style_button(reroll_btn, UITheme.CARD_WARM, UITheme.TEXT_MAIN, 14, not reroll_btn.disabled)
	reroll_btn.focus_entered.connect(func(): _focus_target = "reroll")
	reroll_btn.pressed.connect(_on_reroll)
	bot.add_child(reroll_btn)
	_reroll_btn = reroll_btn

	var go_btn := Button.new()
	go_btn.custom_minimum_size = Vector2(260, 44)
	go_btn.text = I18n.t("▶ [Enter] 继续出城狂飙！", "▶ [Enter] Back to the Rampage!")
	UITheme.style_button(go_btn, UITheme.MINT, UITheme.TEXT_MAIN, 15)
	go_btn.focus_entered.connect(func(): _focus_target = "go")
	go_btn.pressed.connect(func():
		if not is_guard_ready():
			return
		AudioSynth.play("ui_click")
		close_shop(false)
	)
	bot.add_child(go_btn)
	_go_btn = go_btn

	_wire_shop_focus_neighbors()
	_restore_shop_focus()


func _wire_shop_focus_neighbors() -> void:
	if _go_btn == null:
		return
	var active_locks: Array[Button] = []
	for lb in _lock_btns:
		if lb != null and not lb.disabled:
			active_locks.append(lb)
	var active_buys: Array[Button] = []
	for bb in _buy_btns:
		if bb != null and not bb.disabled:
			active_buys.append(bb)
		elif bb != null:
			bb.focus_mode = Control.FOCUS_NONE
			bb.focus_neighbor_left = NodePath("")
			bb.focus_neighbor_right = NodePath("")
			bb.focus_neighbor_top = NodePath("")
			bb.focus_neighbor_bottom = NodePath("")
			bb.focus_next = NodePath("")
			bb.focus_previous = NodePath("")

	var p_go := _go_btn.get_path()
	var has_reroll := _reroll_btn != null and not _reroll_btn.disabled
	var p_reroll := _reroll_btn.get_path() if has_reroll else p_go
	var p_first_buy: NodePath = active_buys[0].get_path() if active_buys.size() > 0 else NodePath("")
	var p_last_buy: NodePath = active_buys[active_buys.size() - 1].get_path() if active_buys.size() > 0 else NodePath("")
	var p_first_lock: NodePath = active_locks[0].get_path() if active_locks.size() > 0 else NodePath("")
	var p_last_lock: NodePath = active_locks[active_locks.size() - 1].get_path() if active_locks.size() > 0 else NodePath("")
	var p_first_card: NodePath = p_first_buy if not p_first_buy.is_empty() else p_first_lock
	var p_last_card: NodePath = p_last_buy if not p_last_buy.is_empty() else p_last_lock

	for i in range(active_locks.size()):
		var lb := active_locks[i]
		if active_locks.size() > 1:
			lb.focus_neighbor_left = active_locks[(i - 1 + active_locks.size()) % active_locks.size()].get_path()
			lb.focus_neighbor_right = active_locks[(i + 1) % active_locks.size()].get_path()
		else:
			lb.focus_neighbor_left = p_go
			lb.focus_neighbor_right = p_first_buy if not p_first_buy.is_empty() else (p_reroll if has_reroll else p_go)
		var idx := _lock_btns.find(lb)
		lb.focus_neighbor_top = p_reroll if (idx <= 1 and has_reroll) else p_go
		var match_buy: Button = null
		if idx >= 0 and idx < _buy_btns.size() and _buy_btns[idx] != null and not _buy_btns[idx].disabled:
			match_buy = _buy_btns[idx]
		else:
			for bb in _buy_btns:
				if bb != null and not bb.disabled:
					match_buy = bb
					break
		lb.focus_neighbor_bottom = match_buy.get_path() if match_buy != null else (p_reroll if (idx <= 1 and has_reroll) else p_go)

	for i in range(active_buys.size()):
		var bb := active_buys[i]
		if active_buys.size() > 1:
			bb.focus_neighbor_left = active_buys[(i - 1 + active_buys.size()) % active_buys.size()].get_path()
			bb.focus_neighbor_right = active_buys[(i + 1) % active_buys.size()].get_path()
		else:
			bb.focus_neighbor_left = p_reroll if has_reroll else (p_last_lock if not p_last_lock.is_empty() else p_go)
			bb.focus_neighbor_right = p_go
		var idx := _buy_btns.find(bb)
		var up_lock: Button = _lock_btns[idx] if (idx >= 0 and idx < _lock_btns.size()) else null
		bb.focus_neighbor_top = up_lock.get_path() if (up_lock != null and not up_lock.disabled) else (p_first_lock if not p_first_lock.is_empty() else p_go)
		bb.focus_neighbor_bottom = p_reroll if (idx <= 1 and has_reroll) else p_go

	if has_reroll:
		_reroll_btn.focus_neighbor_left = p_last_card if not p_last_card.is_empty() else p_go
		_reroll_btn.focus_neighbor_right = p_go
		_reroll_btn.focus_neighbor_top = p_first_buy if not p_first_buy.is_empty() else (p_first_lock if not p_first_lock.is_empty() else p_go)
		_reroll_btn.focus_neighbor_bottom = p_first_lock if not p_first_lock.is_empty() else (p_first_buy if not p_first_buy.is_empty() else p_go)
	elif _reroll_btn != null:
		_reroll_btn.focus_mode = Control.FOCUS_NONE
		_reroll_btn.focus_neighbor_left = NodePath("")
		_reroll_btn.focus_neighbor_right = NodePath("")
		_reroll_btn.focus_neighbor_top = NodePath("")
		_reroll_btn.focus_neighbor_bottom = NodePath("")
		_reroll_btn.focus_next = NodePath("")
		_reroll_btn.focus_previous = NodePath("")

	_go_btn.focus_neighbor_left = p_reroll if has_reroll else (p_last_card if not p_last_card.is_empty() else p_go)
	_go_btn.focus_neighbor_right = p_first_card if not p_first_card.is_empty() else (p_reroll if has_reroll else p_go)
	_go_btn.focus_neighbor_top = p_last_buy if not p_last_buy.is_empty() else (p_last_lock if not p_last_lock.is_empty() else (p_reroll if has_reroll else p_go))
	_go_btn.focus_neighbor_bottom = p_first_lock if not p_first_lock.is_empty() else (p_first_buy if not p_first_buy.is_empty() else (p_reroll if has_reroll else p_go))

	UITheme.wire_focus_ring(_get_shop_focus_ring())


func _restore_shop_focus() -> void:
	var tgt: Button = null
	if _focus_target == "reroll" and _reroll_btn != null and not _reroll_btn.disabled:
		tgt = _reroll_btn
	elif _focus_target == "go" and _go_btn != null:
		tgt = _go_btn
	elif _focus_target.begins_with("lock_"):
		var li := clampi(_focus_idx, 0, maxi(0, _lock_btns.size() - 1))
		if li < _lock_btns.size() and _lock_btns[li] != null and not _lock_btns[li].disabled:
			tgt = _lock_btns[li]
		else:
			for lb in _lock_btns:
				if lb != null and not lb.disabled:
					tgt = lb
					break
	if tgt == null:
		var bi := clampi(_focus_idx, 0, maxi(0, _buy_btns.size() - 1))
		if bi < _buy_btns.size() and _buy_btns[bi] != null and not _buy_btns[bi].disabled:
			tgt = _buy_btns[bi]
	if tgt == null:
		for bb in _buy_btns:
			if bb != null and not bb.disabled:
				tgt = bb
				break
	if tgt == null and _reroll_btn != null and not _reroll_btn.disabled:
		tgt = _reroll_btn
	if tgt == null:
		tgt = _go_btn
	if tgt != null and tgt.is_inside_tree():
		UITheme.safe_grab_focus(tgt)
		UITheme.defer_grab_focus(tgt)
