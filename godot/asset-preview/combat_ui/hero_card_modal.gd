extends Control

signal modal_closed

const HERO_CARD_SCENE := preload("res://HeroCardParallax.tscn")
const UI_STYLE := preload("res://ui/demo_ui_style.gd")
const SFX := preload("res://audio/sfx_player.gd")

var _card_instance: Node = null
var _tilt_btn: Button = null


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	offset_right = 1080.0
	offset_bottom = 1920.0
	z_index = 40

	var dim := ColorRect.new()
	dim.name = "Dimmer"
	dim.color = Color(0.05, 0.08, 0.12, 0.68)
	dim.offset_right = 1080.0
	dim.offset_bottom = 1920.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var hint := Label.new()
	hint.name = "CloseHint"
	hint.text = "Click outside or press [Esc] to close"
	hint.position = Vector2(40, 1745)
	hint.size = Vector2(1000, 44)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color("#E8DFC8", 0.86))
	hint.add_theme_color_override("font_outline_color", Color("#1B1416"))
	hint.add_theme_constant_override("outline_size", 5)
	add_child(hint)

	_tilt_btn = Button.new()
	_tilt_btn.name = "ModalTiltButton"
	_tilt_btn.position = Vector2(856.0, 36.0)
	_tilt_btn.size = Vector2(184.0, 52.0)
	_tilt_btn.text = "TILT"
	_tilt_btn.visible = false
	_tilt_btn.pressed.connect(func() -> void:
		SFX.play("ui_click")
		var dt := _get_device_tilt()
		if dt:
			dt.toggle_or_request()
		_sync_tilt_btn()
	)
	add_child(_tilt_btn)

	var dt := _get_device_tilt()
	if dt and not dt.status_changed.is_connected(_sync_tilt_btn):
		dt.status_changed.connect(_sync_tilt_btn)


func _exit_tree() -> void:
	var dt := _get_device_tilt()
	if dt:
		if dt.status_changed.is_connected(_sync_tilt_btn):
			dt.status_changed.disconnect(_sync_tilt_btn)
		dt.arm_ios_gesture(false)


func _get_device_tilt() -> Node:
	return get_node_or_null("/root/DeviceTilt")


func _sync_tilt_btn() -> void:
	if not is_instance_valid(_tilt_btn):
		return
	var dt := _get_device_tilt()
	if dt == null or not visible or not dt.should_show_tilt_button():
		_tilt_btn.visible = false
		return
	_tilt_btn.visible = true
	_tilt_btn.text = dt.get_button_label()
	UI_STYLE.apply_gold_pill(_tilt_btn, 20, dt.is_button_active_visual())


func open_modal(show_label: bool = true, preset_id: String = "base_aurelia") -> void:
	if _card_instance == null:
		_card_instance = HERO_CARD_SCENE.instantiate()
		_card_instance.set("mode_b_tilt", true)
		add_child(_card_instance)
		if _card_instance.has_node("StageBackdrop"):
			_card_instance.get_node("StageBackdrop").visible = false
		if _card_instance.has_node("HUD"):
			_card_instance.get_node("HUD").visible = false
		if _tilt_btn:
			move_child(_tilt_btn, get_child_count() - 1)
	if _card_instance.has_method("set_card_preset"):
		_card_instance.set_card_preset(preset_id)
	if _card_instance.has_method("set_qa_state") and show_label:
		_card_instance.show_nameplate_label = true
		if _card_instance.has_node("CardViewport/CardRoot/NameplateLabel"):
			_card_instance.get_node("CardViewport/CardRoot/NameplateLabel").visible = true
	visible = true
	var dt := _get_device_tilt()
	if dt:
		dt.recalibrate()
		dt.arm_ios_gesture(true)
	_sync_tilt_btn()


func close_modal() -> void:
	if not visible:
		return
	visible = false
	var dt := _get_device_tilt()
	if dt:
		dt.arm_ios_gesture(false)
	if _tilt_btn:
		_tilt_btn.visible = false
	modal_closed.emit()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# Close when clicking outside the central card rectangle (~150..930, 360..1500)
			var card_rect := Rect2(140, 340, 800, 1180)
			if not card_rect.has_point(mb.position):
				close_modal()
				accept_event()
