extends PanelContainer

signal toggle_light_pressed
signal toggle_skin_pressed
signal toggle_squad_pressed
signal open_hero_card_pressed
signal reset_pressed

var _btn_light: Button
var _btn_skin: Button
var _btn_squad: Button


func _ready() -> void:
	visible = false
	position = Vector2(78, 28)
	size = Vector2(924, 62)
	z_index = 35
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.086, 0.118, 0.157, 0.90)
	bg.border_color = Color("#C99E4E")
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(12)
	bg.content_margin_left = 14
	bg.content_margin_right = 14
	bg.content_margin_top = 8
	bg.content_margin_bottom = 8
	add_theme_stylebox_override("panel", bg)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	add_child(hbox)

	_btn_light = _make_pill("Day / Sunset")
	_btn_light.pressed.connect(func() -> void: toggle_light_pressed.emit())
	hbox.add_child(_btn_light)

	_btn_skin = _make_pill("Base / Skin")
	_btn_skin.pressed.connect(func() -> void: toggle_skin_pressed.emit())
	hbox.add_child(_btn_skin)

	_btn_squad = _make_pill("Squad: 3v3")
	_btn_squad.pressed.connect(func() -> void: toggle_squad_pressed.emit())
	hbox.add_child(_btn_squad)

	var btn_card := _make_pill("Hero Card")
	btn_card.pressed.connect(func() -> void: open_hero_card_pressed.emit())
	hbox.add_child(btn_card)

	var btn_reset := _make_pill("Reset")
	btn_reset.pressed.connect(func() -> void: reset_pressed.emit())
	hbox.add_child(btn_reset)


func update_labels(is_sunset: bool, is_skin: bool, is_boss: bool) -> void:
	if _btn_light:
		_btn_light.text = "Sunset" if is_sunset else "Daylight"
	if _btn_skin:
		_btn_skin.text = "Skin: Alt" if is_skin else "Skin: Base"
	if _btn_squad:
		_btn_squad.text = "3v(Boss+2)" if is_boss else "Squad: 3v3"


func _make_pill(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(160, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color("#FFF5D6"))
	b.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#1F2B3B")
	normal.border_color = Color("#7A6845")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#2C3E54")
	hover.border_color = Color("#E5C470")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	return b
