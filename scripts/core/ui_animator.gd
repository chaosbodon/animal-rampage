class_name UIAnimator
extends RefCounted


static func _sync_pivot(ctrl: Control) -> void:
	if is_instance_valid(ctrl):
		var sz := ctrl.size if ctrl.size.x > 2.0 and ctrl.size.y > 2.0 else ctrl.custom_minimum_size
		ctrl.pivot_offset = sz * 0.5


static func _run_scale_tween(ctrl: Control, target: Vector2, dur: float, trans: Tween.TransitionType = Tween.TRANS_BACK, ease_t: Tween.EaseType = Tween.EASE_OUT) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	_sync_pivot(ctrl)
	if ctrl.has_meta("_ui_scale_tw"):
		var prev: Variant = ctrl.get_meta("_ui_scale_tw")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
	var tw := ctrl.create_tween()
	tw.set_trans(trans).set_ease(ease_t)
	tw.tween_property(ctrl, "scale", target, dur)
	ctrl.set_meta("_ui_scale_tw", tw)


static func attach_button_juice(btn: Button, hover_scale: float = 1.055) -> void:
	if not is_instance_valid(btn) or btn.has_meta("_ui_juice_attached"):
		return
	btn.set_meta("_ui_juice_attached", true)
	btn.resized.connect(func(): _sync_pivot(btn))
	btn.call_deferred("set", "pivot_offset", btn.size * 0.5)

	btn.mouse_entered.connect(func():
		if btn.disabled:
			return
		AudioSynth.play("ui_hover", -15.0, randf_range(0.96, 1.08))
		_run_scale_tween(btn, Vector2(hover_scale, hover_scale), 0.16, Tween.TRANS_BACK, Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		var tgt := Vector2(hover_scale, hover_scale) if (btn.has_focus() and not btn.disabled) else Vector2.ONE
		_run_scale_tween(btn, tgt, 0.14, Tween.TRANS_QUAD, Tween.EASE_OUT)
	)
	btn.focus_entered.connect(func():
		if btn.disabled or not btn.is_visible_in_tree():
			return
		AudioSynth.play("ui_hover", -15.0, randf_range(0.96, 1.08))
		_run_scale_tween(btn, Vector2(hover_scale, hover_scale), 0.16, Tween.TRANS_BACK, Tween.EASE_OUT)
	)
	btn.focus_exited.connect(func():
		var tgt := Vector2(hover_scale, hover_scale) if (btn.is_hovered() and not btn.disabled) else Vector2.ONE
		_run_scale_tween(btn, tgt, 0.14, Tween.TRANS_QUAD, Tween.EASE_OUT)
	)
	btn.button_down.connect(func():
		if btn.disabled:
			return
		_run_scale_tween(btn, Vector2(0.93, 0.90), 0.06, Tween.TRANS_QUAD, Tween.EASE_OUT)
	)
	btn.button_up.connect(func():
		if btn.disabled:
			return
		var tgt := Vector2(hover_scale, hover_scale) if (btn.is_hovered() or btn.has_focus()) else Vector2.ONE
		_run_scale_tween(btn, tgt, 0.18, Tween.TRANS_BACK, Tween.EASE_OUT)
	)


static func attach_card_hover(card: Control, hover_scale: float = 1.04) -> void:
	if not is_instance_valid(card) or card.has_meta("_ui_card_juice"):
		return
	card.set_meta("_ui_card_juice", true)
	card.resized.connect(func(): _sync_pivot(card))
	card.mouse_entered.connect(func():
		AudioSynth.play("ui_hover", -17.0, randf_range(0.98, 1.06))
		_run_scale_tween(card, Vector2(hover_scale, hover_scale), 0.18, Tween.TRANS_BACK, Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func():
		_run_scale_tween(card, Vector2.ONE, 0.15, Tween.TRANS_QUAD, Tween.EASE_OUT)
	)


static func _kill_modal_tween(overlay: Control) -> void:
	if is_instance_valid(overlay) and overlay.has_meta("_ui_modal_tw"):
		var prev: Variant = overlay.get_meta("_ui_modal_tw")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()


static func pop_in_modal(overlay: Control, card: Control) -> void:
	if not is_instance_valid(overlay):
		return
	_kill_modal_tween(overlay)
	overlay.visible = true
	overlay.modulate.a = 0.0
	var tw := overlay.create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(card):
		_sync_pivot(card)
		card.scale = Vector2(0.86, 0.86)
		tw.tween_property(card, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	overlay.set_meta("_ui_modal_tw", tw)


static func hide_modal(overlay: Control) -> void:
	if not is_instance_valid(overlay):
		return
	_kill_modal_tween(overlay)
	overlay.modulate.a = 1.0
	overlay.visible = false


static func stagger_in(nodes: Array, delay_step: float = 0.065) -> void:
	for i in range(nodes.size()):
		var ctrl := nodes[i] as Control
		if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
			continue
		ctrl.modulate.a = 0.0
		ctrl.scale = Vector2(0.86, 0.86)
		ctrl.call_deferred("set", "pivot_offset", ctrl.size * 0.5)
		var tw := ctrl.create_tween()
		if i > 0:
			tw.tween_interval(float(i) * delay_step)
		tw.set_parallel(true)
		tw.tween_property(ctrl, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ctrl, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func punch(ctrl: Control, amp: float = 1.18, dur: float = 0.24) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	_sync_pivot(ctrl)
	if ctrl.has_meta("_ui_punch_tw"):
		var prev: Variant = ctrl.get_meta("_ui_punch_tw")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
	ctrl.scale = Vector2(amp, amp)
	var tw := ctrl.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, dur)
	ctrl.set_meta("_ui_punch_tw", tw)
