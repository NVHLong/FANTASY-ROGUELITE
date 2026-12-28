extends Node2D

const MAX_OFFSET_PX := Vector2(24.0, 16.0)
const DAMP_SPEED := 8.5
const IDLE_SWAY_AMP := Vector2(0.18, 0.14)
const TOUCH_DRAG_RANGE := Vector2(220.0, 260.0)

const PRESETS := {
	"ssr_aurelia": {
		"name": "AURELIA",
		"subtitle": "SSR · Astral Vanguard",
		"rarity": 0,
		"sprite": "res://hero_card/assets/hero_001_skin_01_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_ssr_gold_obsidian.png",
		"sprite_scale": 0.44,
		"sprite_pos": Vector2(12, -38),
		"bg_top": Color(0.08, 0.09, 0.15, 1.0),
		"bg_bot": Color(0.14, 0.12, 0.20, 1.0),
		"glow_col": Color(0.98, 0.78, 0.36, 1.0),
		"particle_col": Color(1.0, 0.88, 0.48, 0.78),
		"particle_dir": Vector2(0, -1),
		"particle_grav": Vector2(0, -14),
		"foil_warm": Color(1.0, 0.88, 0.52, 1.0),
		"foil_cyan": Color(0.47, 0.89, 0.95, 1.0),
		"show_circle": true,
		"circle_speed": 0.24,
	},
	"sr_veyra": {
		"name": "VEYRA",
		"subtitle": "SR · Solstice Oracle",
		"rarity": 1,
		"sprite": "res://hero_card/assets/hero_002_skin_01_card_front.png",
		"sprite_fallback": "res://hero_card/assets/hero_002_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_sr_jade_amber.png",
		"sprite_scale": 0.45,
		"sprite_pos": Vector2(10, -34),
		"bg_top": Color(0.06, 0.13, 0.15, 1.0),
		"bg_bot": Color(0.11, 0.18, 0.17, 1.0),
		"glow_col": Color(0.95, 0.72, 0.34, 1.0),
		"particle_col": Color(0.48, 0.96, 0.74, 0.75),
		"particle_dir": Vector2(0, -1),
		"particle_grav": Vector2(0, -8),
		"foil_warm": Color(0.98, 0.76, 0.34, 1.0),
		"foil_cyan": Color(0.36, 0.92, 0.72, 1.0),
		"show_circle": true,
		"circle_speed": -0.30,
	},
	"r_cael": {
		"name": "CAEL",
		"subtitle": "R · Frostcrow Hunter",
		"rarity": 2,
		"sprite": "res://hero_card/assets/hero_003_skin_01_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_r_frost_silver.png",
		"sprite_scale": 0.24,
		"sprite_pos": Vector2(8, -36),
		"bg_top": Color(0.08, 0.13, 0.20, 1.0),
		"bg_bot": Color(0.12, 0.18, 0.25, 1.0),
		"glow_col": Color(0.62, 0.84, 0.98, 1.0),
		"particle_col": Color(0.84, 0.95, 1.0, 0.70),
		"particle_dir": Vector2(-0.7, 0.55),
		"particle_grav": Vector2(-12, 10),
		"foil_warm": Color(0.86, 0.94, 1.0, 1.0),
		"foil_cyan": Color(0.55, 0.84, 1.0, 1.0),
		"show_circle": false,
		"circle_speed": 0.0,
	},
	"base_aurelia": {
		"name": "AURELIA",
		"subtitle": "Hero · Sunblade Knight",
		"rarity": 0,
		"sprite": "res://hero_card/assets/hero_001_card_front_sprite_v001.png",
		"frame": "res://hero_card/assets/ui_hero_card_frame_hollow_v001.png",
		"sprite_scale": 0.47,
		"sprite_pos": Vector2(14, -40),
		"bg_top": Color(0.086, 0.129, 0.188, 1.0),
		"bg_bot": Color(0.114, 0.165, 0.227, 1.0),
		"glow_col": Color(0.92, 0.72, 0.34, 1.0),
		"particle_col": Color(0.96, 0.85, 0.48, 0.65),
		"particle_dir": Vector2(0, -1),
		"particle_grav": Vector2(0, -6),
		"foil_warm": Color(1.0, 0.88, 0.62, 1.0),
		"foil_cyan": Color(0.48, 0.90, 1.0, 1.0),
		"show_circle": false,
		"circle_speed": 0.0,
	},
	"base_veyra": {
		"name": "VEYRA",
		"subtitle": "Hero · Starweave Arcanist",
		"rarity": 1,
		"sprite": "res://hero_card/assets/hero_002_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_sr_jade_amber.png",
		"sprite_scale": 0.45,
		"sprite_pos": Vector2(10, -34),
		"bg_top": Color(0.07, 0.11, 0.18, 1.0),
		"bg_bot": Color(0.11, 0.15, 0.24, 1.0),
		"glow_col": Color(0.55, 0.78, 0.98, 1.0),
		"particle_col": Color(0.68, 0.88, 1.0, 0.70),
		"particle_dir": Vector2(0, -1),
		"particle_grav": Vector2(0, -8),
		"foil_warm": Color(0.92, 0.84, 0.62, 1.0),
		"foil_cyan": Color(0.48, 0.86, 1.0, 1.0),
		"show_circle": false,
		"circle_speed": 0.0,
	},
	"base_cael": {
		"name": "CAEL",
		"subtitle": "Hero · Verdant Strider",
		"rarity": 2,
		"sprite": "res://hero_card/assets/hero_003_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_r_frost_silver.png",
		"sprite_scale": 0.45,
		"sprite_pos": Vector2(10, -36),
		"bg_top": Color(0.07, 0.13, 0.13, 1.0),
		"bg_bot": Color(0.11, 0.18, 0.16, 1.0),
		"glow_col": Color(0.62, 0.86, 0.64, 1.0),
		"particle_col": Color(0.76, 0.94, 0.66, 0.65),
		"particle_dir": Vector2(-0.5, 0.4),
		"particle_grav": Vector2(-8, 6),
		"foil_warm": Color(0.92, 0.90, 0.74, 1.0),
		"foil_cyan": Color(0.55, 0.86, 0.72, 1.0),
		"show_circle": false,
		"circle_speed": 0.0,
	},
}

@export var preset_id := "base_aurelia"
@export var mode_b_tilt := false
# Keep Nearest as the default baseline for crispness; toggle to true for mobile linear-mipmap motion testing.
@export var mode_b_linear_filter := false
@export var idle_drift_enabled := true
@export var show_nameplate_label := false
@export var device_tilt_enabled := true

var _tilt_target := Vector2.ZERO
var _current_tilt := Vector2.ZERO
var _time := 0.0
var _pointer_active := false
var _touch_dragging := false
var _touch_origin := Vector2.ZERO
var _last_touch_ms := 0
var _qa_override := false
var _circle_speed := 0.0

@onready var card_viewport: SubViewport = $CardViewport
@onready var card_display: Sprite2D = $CardDisplay
@onready var backdrop_rect: ColorRect = $CardViewport/CardRoot/WindowMask/BackdropRect
@onready var rarity_vfx_rect: ColorRect = $CardViewport/CardRoot/WindowMask/RarityVfxRect
@onready var magic_circle: Sprite2D = $CardViewport/CardRoot/WindowMask/MagicCircle
@onready var dust_particles: CPUParticles2D = $CardViewport/CardRoot/WindowMask/DustParticles
@onready var pedestal_layer: Node2D = $CardViewport/CardRoot/WindowMask/PedestalLayer
@onready var plinth_shadow: ColorRect = $CardViewport/CardRoot/WindowMask/PedestalLayer/PlinthShadow
@onready var hero_shadow_layer: Node2D = $CardViewport/CardRoot/WindowMask/HeroShadowLayer
@onready var hero_cast_shadow: Sprite2D = $CardViewport/CardRoot/WindowMask/HeroShadowLayer/HeroCastShadow
@onready var hero_layer: Node2D = $CardViewport/CardRoot/HeroLayer
@onready var hero_sprite: Sprite2D = $CardViewport/CardRoot/HeroLayer/HeroSprite
@onready var frame_sprite: Sprite2D = $CardViewport/CardRoot/FrameSprite
@onready var foil_glare: Sprite2D = $CardViewport/CardRoot/FoilGlare
@onready var nameplate_label: Label = $CardViewport/CardRoot/NameplateLabel
@onready var status_label: Label = $HUD/StatusLabel

var _backdrop_base := Vector2.ZERO
var _dust_base := Vector2.ZERO
var _pedestal_base := Vector2.ZERO
var _plinth_shadow_base := Vector2.ZERO
var _hero_base := Vector2.ZERO
var _tilt_material: ShaderMaterial = null
var _ssr_outer_halo: ColorRect = null


func _ready() -> void:
	_backdrop_base = backdrop_rect.position
	_dust_base = dust_particles.position
	_pedestal_base = pedestal_layer.position
	_plinth_shadow_base = plinth_shadow.position
	_hero_base = hero_layer.position

	# Soft warm golden outer halo behind CardDisplay (active on SSR to elevate rarity hierarchy)
	_ssr_outer_halo = ColorRect.new()
	_ssr_outer_halo.name = "SsrOuterHalo"
	_ssr_outer_halo.position = Vector2(540 - 480, 930 - 630)
	_ssr_outer_halo.size = Vector2(960, 1260)
	_ssr_outer_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ssr_outer_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var halo_sh := Shader.new()
	halo_sh.code = """shader_type canvas_item;
render_mode blend_add;
void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.12, 0.94);
	float r = length(d);
	float ang = atan(d.y, d.x);
	float rays = (sin(ang * 12.0 + TIME * 0.35) * 0.5 + 0.5) * 0.45 + 0.55;
	float glow = exp(-r * r * 5.5) * 0.52 + exp(-r * r * 2.6) * rays * 0.24;
	COLOR = vec4(vec3(1.0, 0.82, 0.36) * glow, clamp(glow, 0.0, 0.85));
}
"""
	var hmat := ShaderMaterial.new()
	hmat.shader = halo_sh
	_ssr_outer_halo.material = hmat
	add_child(_ssr_outer_halo)
	move_child(_ssr_outer_halo, card_display.get_index())

	_tilt_material = card_display.material as ShaderMaterial
	card_display.texture = card_viewport.get_texture()
	set_card_preset(preset_id)
	_apply_mode_settings()
	_apply_parallax(_current_tilt)
	if get_parent() == get_tree().root:
		var dt := _get_device_tilt()
		if dt:
			dt.recalibrate()
			dt.arm_ios_gesture(true)


func _exit_tree() -> void:
	if get_parent() == get_tree().root:
		var dt := _get_device_tilt()
		if dt:
			dt.arm_ios_gesture(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_pointer_active = false


func _get_device_tilt() -> Node:
	return get_node_or_null("/root/DeviceTilt")


func get_current_tilt() -> Vector2:
	return _current_tilt


static func oracle_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://collection/round_portrait.gdshader")
	mat.set_shader_parameter("circular",false)
	mat.set_shader_parameter("oracle",true)
	return mat

func set_card_preset(p_id: String) -> void:
	if not PRESETS.has(p_id):
		p_id = "base_aurelia"
	preset_id = p_id
	if not is_node_ready():
		return
	var cfg: Dictionary = PRESETS[p_id]
	var tex_path: String = cfg["sprite"]
	hero_sprite.material = oracle_material() if p_id == "sr_veyra" and not ResourceLoader.exists(tex_path) else null
	if not ResourceLoader.exists(tex_path) and cfg.has("sprite_fallback"):
		tex_path = cfg["sprite_fallback"]
	if ResourceLoader.exists(tex_path):
		var sp_tex := load(tex_path) as Texture2D
		hero_sprite.texture = sp_tex
		hero_cast_shadow.texture = sp_tex
	var frame_path: String = cfg["frame"]
	if ResourceLoader.exists(frame_path):
		var fr_tex := load(frame_path) as Texture2D
		frame_sprite.texture = fr_tex
		foil_glare.texture = fr_tex

	if _ssr_outer_halo:
		_ssr_outer_halo.visible = (p_id == "ssr_aurelia")

	# Keep pixel character sprite strictly NEAREST; VFX shaders & particles remain LINEAR + additive
	hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s: float = cfg["sprite_scale"]
	hero_sprite.scale = Vector2(s, s)
	hero_cast_shadow.scale = Vector2(s * 0.76, s * 0.34)
	_hero_base = cfg["sprite_pos"]
	nameplate_label.text = cfg["name"]

	var bg_mat := backdrop_rect.material as ShaderMaterial
	if bg_mat:
		bg_mat.set_shader_parameter("color_top", cfg["bg_top"])
		bg_mat.set_shader_parameter("color_bottom", cfg["bg_bot"])
		bg_mat.set_shader_parameter("glow_color", cfg["glow_col"])

	var vfx_mat := rarity_vfx_rect.material as ShaderMaterial
	if vfx_mat:
		vfx_mat.set_shader_parameter("rarity_mode", int(cfg["rarity"]))

	var foil_mat := foil_glare.material as ShaderMaterial
	if foil_mat:
		foil_mat.set_shader_parameter("warm_color", cfg["foil_warm"])
		foil_mat.set_shader_parameter("cyan_color", cfg["foil_cyan"])

	magic_circle.visible = bool(cfg["show_circle"])
	_circle_speed = float(cfg["circle_speed"])
	magic_circle.modulate = Color(1.0, 0.86, 0.42, 0.56) if int(cfg["rarity"]) == 0 else Color(0.45, 0.92, 0.72, 0.34)

	dust_particles.color = cfg["particle_col"]
	dust_particles.direction = cfg["particle_dir"]
	dust_particles.gravity = cfg["particle_grav"]
	_apply_parallax(_current_tilt)


func set_collection_pointer(direction: Vector2, active: bool) -> void:
	_pointer_active = active
	_tilt_target = direction.clamp(-Vector2.ONE,Vector2.ONE)

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_last_touch_ms = Time.get_ticks_msec()
		if st.pressed:
			_touch_dragging = true
			_touch_origin = st.position
			_pointer_active = false
		else:
			_touch_dragging = false
			_tilt_target = Vector2.ZERO
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_last_touch_ms = Time.get_ticks_msec()
		_touch_dragging = true
		var rel := (sd.position - _touch_origin) / TOUCH_DRAG_RANGE
		_tilt_target = rel.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	elif event is InputEventMouseMotion:
		# Ignore emulated mouse motion immediately after touch so mobile tilt never snaps
		if event.device == InputEvent.DEVICE_ID_EMULATION or _touch_dragging or (Time.get_ticks_msec() - _last_touch_ms) < 400:
			return
		var motion := event as InputEventMouseMotion
		var vp_size := get_viewport_rect().size
		if vp_size.x > 0.0 and vp_size.y > 0.0:
			var norm: Vector2 = (motion.position / vp_size) * 2.0 - Vector2.ONE
			_tilt_target = norm.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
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
	if not is_visible_in_tree():
		return
	if magic_circle.visible:
		magic_circle.rotation += delta * _circle_speed
	if not _qa_override:
		_time += delta
		var desired := _tilt_target
		var sway := Vector2(sin(_time * 1.15) * IDLE_SWAY_AMP.x, cos(_time * 0.90) * IDLE_SWAY_AMP.y)
		var dt := _get_device_tilt()
		var has_gyro: bool = device_tilt_enabled and dt != null and dt.is_active()
		if _touch_dragging:
			desired = _tilt_target
		elif _pointer_active:
			desired = (_tilt_target + (sway * 0.35 if idle_drift_enabled else Vector2.ZERO)).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
		elif has_gyro:
			desired = dt.get_tilt()
		else:
			desired = sway if idle_drift_enabled else Vector2.ZERO

		# Frame-rate independent exponential smoothing (silky on 60Hz & 120Hz mobile/desktop WebGL2)
		var alpha := 1.0 - exp(-DAMP_SPEED * delta)
		_current_tilt = _current_tilt.lerp(desired, alpha)

	_apply_parallax(_current_tilt)


func set_qa_state(p_mode_b: bool, p_tilt: Vector2, p_show_label: bool = false, p_linear_mode_b: bool = false) -> void:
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
	backdrop_rect.position = _backdrop_base + offset * -0.25
	dust_particles.position = _dust_base + offset * 0.08
	magic_circle.position = Vector2(0, -34) + offset * -0.10
	pedestal_layer.position = _pedestal_base + offset * 0.30
	plinth_shadow.position = _plinth_shadow_base - offset * 0.14
	var hero_pos := _hero_base + offset * 0.60
	hero_layer.position = hero_pos
	hero_shadow_layer.position = hero_pos
	var vfx_mat := rarity_vfx_rect.material as ShaderMaterial
	if vfx_mat:
		vfx_mat.set_shader_parameter("tilt", tilt)
	var foil_mat := foil_glare.material as ShaderMaterial
	if foil_mat:
		foil_mat.set_shader_parameter("tilt", tilt)
		foil_mat.set_shader_parameter("intensity", [0.24,0.18,0.12][PRESETS[preset_id].rarity] if mode_b_tilt else 0.16)
	if _tilt_material:
		_tilt_material.set_shader_parameter("tilt", tilt if mode_b_tilt else Vector2.ZERO)


func _update_status_text() -> void:
	if not status_label:
		return
	var mode_str := "Mode B (2.5D Tilt + Foil | %s)" % ("Linear" if mode_b_linear_filter else "Nearest") if mode_b_tilt else "Mode A (X/Y Parallax | Nearest)"
	var drift_str := "ON" if idle_drift_enabled else "OFF"
	var lbl_str := "ON" if show_nameplate_label else "OFF"
	status_label.text = "%s   |   [T] Mode   [P] Drift: %s   [L] Label: %s" % [mode_str, drift_str, lbl_str]
