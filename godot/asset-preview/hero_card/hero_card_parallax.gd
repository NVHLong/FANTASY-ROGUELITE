extends Node2D

const MAX_OFFSET_PX := Vector2(26.0, 18.0)
const DAMP_SPEED := 7.5
const IDLE_AMP := Vector2(0.55, 0.35)

@export var mode_b_tilt := false
# Keep Nearest as the default baseline for crispness; toggle to true for mobile linear-mipmap motion testing.
@export var mode_b_linear_filter := false
@export var idle_drift_enabled := true
@export var show_nameplate_label := false

var _target_tilt := Vector2.ZERO
var _current_tilt := Vector2.ZERO
var _time := 0.0
var _pointer_active := false
var _qa_override := false

@onready var card_viewport: SubViewport = $CardViewport
@onready var card_display: Sprite2D = $CardDisplay
@onready var backdrop_rect: ColorRect = $CardViewport/CardRoot/WindowMask/BackdropRect
@onready var dust_particles: CPUParticles2D = $CardViewport/CardRoot/WindowMask/DustParticles
@onready var pedestal_layer: Node2D = $CardViewport/CardRoot/WindowMask/PedestalLayer
@onready var plinth_shadow: ColorRect = $CardViewport/CardRoot/WindowMask/PedestalLayer/PlinthShadow
@onready var hero_shadow_layer: Node2D = $CardViewport/CardRoot/WindowMask/HeroShadowLayer
@onready var hero_layer: Node2D = $CardViewport/CardRoot/HeroLayer
@onready var foil_glare: Sprite2D = $CardViewport/CardRoot/FoilGlare
@onready var nameplate_label: Label = $CardViewport/CardRoot/NameplateLabel
@onready var status_label: Label = $HUD/StatusLabel

var _backdrop_base := Vector2.ZERO
var _dust_base := Vector2.ZERO
var _pedestal_base := Vector2.ZERO
var _plinth_shadow_base := Vector2.ZERO
var _hero_base := Vector2.ZERO
var _tilt_material: ShaderMaterial = null


func _ready() -> void:
	_backdrop_base = backdrop_rect.position
	_dust_base = dust_particles.position
	_pedestal_base = pedestal_layer.position
	_plinth_shadow_base = plinth_shadow.position
	_hero_base = hero_layer.position

	_tilt_material = card_display.material as ShaderMaterial
	card_display.texture = card_viewport.get_texture()
	_apply_mode_settings()
	_apply_parallax(_current_tilt)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var vp_size := get_viewport_rect().size
		if vp_size.x > 0.0 and vp_size.y > 0.0:
			var norm: Vector2 = (motion.position / vp_size) * 2.0 - Vector2.ONE
			_target_tilt = norm.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
			_pointer_active = true
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_T:
				mode_b_tilt = not mode_b_tilt
				_apply_mode_settings()
			elif key_ev.keycode == KEY_P:
				idle_drift_enabled = not idle_drift_enabled
				_update_status_text()
			elif key_ev.keycode == KEY_L:
				show_nameplate_label = not show_nameplate_label
				nameplate_label.visible = show_nameplate_label
				_update_status_text()


func _process(delta: float) -> void:
	if not _qa_override:
		_time += delta
		var desired := _target_tilt
		if not _pointer_active:
			# Mobile-ready guarded gravity tilt hook (desktop mouse takes priority)
			var grav := Input.get_gravity()
			if grav.length() > 0.5 and abs(grav.x) + abs(grav.y) > 0.05:
				desired = Vector2(clamp(grav.x / 5.5, -1.0, 1.0), clamp((grav.y + 4.5) / 5.5, -1.0, 1.0))
			elif idle_drift_enabled:
				desired = Vector2(sin(_time * 1.05) * IDLE_AMP.x, sin(_time * 2.10) * 0.5 * IDLE_AMP.y)
			else:
				desired = Vector2.ZERO
		elif idle_drift_enabled:
			# Subtle breathing micro-drift blended on top of pointer
			desired += Vector2(sin(_time * 1.05) * 0.08, sin(_time * 2.10) * 0.04)
			desired = desired.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))

		_current_tilt = _current_tilt.lerp(desired, clamp(delta * DAMP_SPEED, 0.0, 1.0))

	_apply_parallax(_current_tilt)


func set_qa_state(p_mode_b: bool, p_tilt: Vector2, p_show_label: bool = false, p_linear_mode_b: bool = true) -> void:
	_qa_override = true
	mode_b_tilt = p_mode_b
	mode_b_linear_filter = p_linear_mode_b
	show_nameplate_label = p_show_label
	_current_tilt = p_tilt.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	_apply_mode_settings()
	_apply_parallax(_current_tilt)


func _apply_mode_settings() -> void:
	nameplate_label.visible = show_nameplate_label
	if mode_b_tilt:
		card_display.material = _tilt_material
		card_display.texture_filter = (
			CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if mode_b_linear_filter
			else CanvasItem.TEXTURE_FILTER_NEAREST
		)
	else:
		card_display.material = null
		card_display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_update_status_text()


func _apply_parallax(tilt: Vector2) -> void:
	var offset := tilt * MAX_OFFSET_PX
	# Layer 0: Deep Backdrop (-0.25)
	backdrop_rect.position = _backdrop_base + offset * -0.25
	# Layer 1: Depth Dust (+0.08)
	dust_particles.position = _dust_base + offset * 0.08
	# Layer 2: Pedestal (+0.30) + Plinth Shadow moving slightly opposite behind pedestal
	pedestal_layer.position = _pedestal_base + offset * 0.30
	plinth_shadow.position = _plinth_shadow_base - offset * 0.14
	# Layer 3: Hero + Grounding Shadows (+0.60; shadows clipped cleanly inside window mask)
	var hero_pos := _hero_base + offset * 0.60
	hero_layer.position = hero_pos
	hero_shadow_layer.position = hero_pos
	# Layer 5: Foil Glare reacts to tilt
	var foil_mat := foil_glare.material as ShaderMaterial
	if foil_mat:
		foil_mat.set_shader_parameter("tilt", tilt)
		foil_mat.set_shader_parameter("intensity", 0.22 if mode_b_tilt else 0.14)
	# Mode B: 2.5D Perspective Tilt shader
	if _tilt_material:
		_tilt_material.set_shader_parameter("tilt", tilt if mode_b_tilt else Vector2.ZERO)


func _update_status_text() -> void:
	if not status_label:
		return
	var mode_str := "Mode B (2.5D Tilt + Foil | %s)" % ("Linear" if mode_b_linear_filter else "Nearest") if mode_b_tilt else "Mode A (X/Y Parallax | Nearest)"
	var drift_str := "ON" if idle_drift_enabled else "OFF"
	var lbl_str := "ON" if show_nameplate_label else "OFF"
	status_label.text = "%s   |   [T] Mode   [P] Drift: %s   [L] Label: %s" % [mode_str, drift_str, lbl_str]
