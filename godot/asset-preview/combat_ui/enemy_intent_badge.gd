extends Control

const ICON_ATTACK := preload("res://combat_ui/assets/intent_attack.png")
const ICON_DEFEND := preload("res://combat_ui/assets/intent_defend.png")

const TRIM_ATTACK := Color("#D96248")
const TRIM_DEFEND := Color("#58A8C0")
const TEXT_ATTACK := Color("#FFE0D4")
const TEXT_DEFEND := Color("#DFF4FF")

@export_enum("attack", "defend") var intent_type := "attack":
	set(value):
		intent_type = value
		_sync()

@export var value := 12:
	set(v):
		value = v
		_sync()

@export var custom_text := "":
	set(t):
		custom_text = t
		_sync()

@export var critical_style := false:
	set(c):
		critical_style = c
		_sync()

@export var bob_enabled := true
@export var bob_amplitude_px := 3.0
@export var bob_speed := 3.0
@export var bob_phase := 0.0

var _time := 0.0
var _base_pos := Vector2.ZERO

@onready var bob_root: Control = $BobRoot
@onready var inner_trim: Panel = $BobRoot/InnerTrim
@onready var icon_rect: TextureRect = $BobRoot/Content/IconRect
@onready var value_label: Label = $BobRoot/Content/ValueLabel


func _ready() -> void:
	_base_pos = bob_root.position
	_sync()


func _process(delta: float) -> void:
	if bob_enabled:
		_time += delta
		bob_root.position.y = _base_pos.y + sin(_time * bob_speed + bob_phase) * bob_amplitude_px
	else:
		bob_root.position.y = _base_pos.y


func _sync() -> void:
	if not is_node_ready():
		return
	var is_atk := (intent_type == "attack")
	icon_rect.texture = ICON_ATTACK if is_atk else ICON_DEFEND
	value_label.text = custom_text if custom_text != "" else str(value)
	var plate := bob_root.get_node_or_null("OuterPlate") as Panel
	if critical_style:
		bob_root.offset_left = -22.0
		bob_root.offset_right = 22.0
		value_label.add_theme_color_override("font_color", Color("#FFF4DC"))
		if plate:
			var p_st := StyleBoxFlat.new()
			p_st.bg_color = Color("#461116", 0.96)
			p_st.border_color = Color("#261B1A")
			p_st.set_border_width_all(2)
			p_st.set_corner_radius_all(9)
			plate.add_theme_stylebox_override("panel", p_st)
	else:
		bob_root.offset_left = 0.0
		bob_root.offset_right = 0.0
		value_label.add_theme_color_override("font_color", TEXT_ATTACK if is_atk else TEXT_DEFEND)
		if plate:
			var p_st2 := StyleBoxFlat.new()
			p_st2.bg_color = Color("#161E28", 0.92)
			p_st2.border_color = Color("#261B1A")
			p_st2.set_border_width_all(2)
			p_st2.set_corner_radius_all(9)
			plate.add_theme_stylebox_override("panel", p_st2)

	# Class-tinted 1px inner trim inside the 2px #261B1A dark espresso outer stroke
	var trim_style := StyleBoxFlat.new()
	trim_style.draw_center = false
	trim_style.border_color = Color("#FF4A3D") if critical_style else (TRIM_ATTACK if is_atk else TRIM_DEFEND)
	trim_style.set_border_width_all(2 if critical_style else 1)
	trim_style.set_corner_radius_all(7)
	inner_trim.add_theme_stylebox_override("panel", trim_style)

	# Slight warm tint boost on attack steel blades so they blend naturally with 5x Goblins
	var mat := icon_rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(
			"tint_color",
			Color(1.06, 0.96, 0.86, 1.0) if is_atk else Color(0.98, 1.02, 1.04, 1.0),
		)
