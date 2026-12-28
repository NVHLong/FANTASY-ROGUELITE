extends Control

signal focus_requested(card: Control)
signal focus_released(card: Control)
signal card_clicked(card: Control)

const FRAME_TEXTURES := {
	"attack": preload("res://combat_ui/assets/frame_attack_blue.png"),
	"heavy": preload("res://combat_ui/assets/frame_heavy_gold.png"),
	"guard": preload("res://combat_ui/assets/frame_guard_bronze.png"),
	"skill": preload("res://combat_ui/assets/frame_skill_teal.png"),
}

const GLOW_COLORS := {
	"attack": Color(0.42, 0.76, 0.96, 0.28),
	"heavy": Color(0.96, 0.74, 0.30, 0.34),
	"guard": Color(0.88, 0.64, 0.36, 0.28),
	"skill": Color(0.32, 0.88, 0.72, 0.32),
}

# Native 288x456 3-band pixel split (zero vertical squashing so circular Mana socket stays round)
const NATIVE_W := 288.0
const TOP_H := 299.0
const MID_H := 119.0
const BOT_H := 38.0

const COMPACT_W := 215.0
const COMPACT_H := 252.0
const EXPANDED_W := 274.0 # Uniform scale -> 274x434 (~2:3), zero distortion
const EXPAND_LIFT_Y := -196.0

@export_enum("attack", "heavy", "guard", "skill") var card_type := "attack":
	set(value):
		card_type = value
		_sync_visuals()

@export var title := "STRIKE":
	set(value):
		title = value
		_sync_visuals()

@export var cost := 1:
	set(value):
		cost = value
		_sync_visuals()

@export_multiline var description := "Deal 6 damage.":
	set(value):
		description = value
		_sync_visuals()

@export var icon_texture: Texture2D:
	set(value):
		icon_texture = value
		_sync_visuals()

@export var is_playable := true:
	set(value):
		is_playable = value
		_sync_playable_visuals(true)

@export var rest_rotation_deg := 0.0:
	set(value):
		rest_rotation_deg = value
		if is_node_ready():
			_apply_layout(_expand_t)

@export var tilted_linear_filter := true:
	set(value):
		tilted_linear_filter = value
		if is_node_ready():
			_apply_filter_mode()

var _expand_t := 0.0
var _tween: Tween = null
var _is_expanded := false
var _is_sibling_dimmed := false
var _dim_tween: Tween = null

@onready var visual_root: Control = $VisualRoot
@onready var drop_shadow: ColorRect = $VisualRoot/DropShadow
@onready var top_band: TextureRect = $VisualRoot/TopBand
@onready var top_rim: TextureRect = $VisualRoot/TopRim
@onready var mid_clip: Control = $VisualRoot/MidClip
@onready var mid_band: TextureRect = $VisualRoot/MidClip/MidBand
@onready var bot_band: TextureRect = $VisualRoot/BotBand
@onready var art_glow: ColorRect = $VisualRoot/TopBand/ArtGlow
@onready var icon_rect: TextureRect = $VisualRoot/TopBand/IconRect
@onready var cost_label: Label = $VisualRoot/CostLabel
@onready var title_label: Label = $VisualRoot/TopBand/TitleLabel
@onready var desc_label: Label = $VisualRoot/MidClip/DescLabel


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	pivot_offset = Vector2(COMPACT_W * 0.5, COMPACT_H)
	mouse_entered.connect(func() -> void: focus_requested.emit(self))
	mouse_exited.connect(func() -> void: focus_released.emit(self))
	focus_entered.connect(func() -> void: focus_requested.emit(self))
	focus_exited.connect(func() -> void: focus_released.emit(self))
	gui_input.connect(_on_gui_input)
	_sync_visuals()
	_apply_layout(0.0)
	_sync_playable_visuals(true)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				focus_requested.emit(self)
				card_clicked.emit(self)
			else:
				focus_released.emit(self)


func set_expanded(expanded: bool, instant: bool = false) -> void:
	_is_expanded = expanded
	z_index = 20 if expanded else 0
	var target := 1.0 if expanded else 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	if instant:
		_expand_t = target
		_apply_layout(_expand_t)
	else:
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_set_expand_t, _expand_t, target, 0.18)
	_sync_playable_visuals(instant)


func set_dimmed(dimmed: bool, instant: bool = false) -> void:
	_is_sibling_dimmed = dimmed
	_sync_playable_visuals(instant)


func _set_expand_t(val: float) -> void:
	_expand_t = val
	_apply_layout(val)


func _apply_filter_mode() -> void:
	var tilted := absf(rotation_degrees) > 0.1
	var mode := (
		CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if (tilted and tilted_linear_filter)
		else CanvasItem.TEXTURE_FILTER_NEAREST
	)
	top_band.texture_filter = mode
	bot_band.texture_filter = mode
	mid_band.texture_filter = mode
	icon_rect.texture_filter = mode


func _sync_playable_visuals(instant: bool) -> void:
	if not is_node_ready():
		return
	var target_mod := Color.WHITE
	if not is_playable:
		target_mod = Color(0.52, 0.54, 0.62, 1.0)
	elif _is_sibling_dimmed:
		target_mod = Color(0.60, 0.63, 0.70, 1.0)

	# Keep CostLabel completely independent of the unplayable card dim so coral-red digit pops cleanly
	var cost_mod := Color(0.68, 0.70, 0.76, 1.0) if (_is_sibling_dimmed and is_playable) else Color.WHITE

	if _dim_tween and _dim_tween.is_valid():
		_dim_tween.kill()
	if instant:
		top_band.modulate = target_mod
		mid_clip.modulate = target_mod
		bot_band.modulate = target_mod
		cost_label.modulate = cost_mod
	else:
		_dim_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_dim_tween.tween_property(top_band, "modulate", target_mod, 0.16)
		_dim_tween.tween_property(mid_clip, "modulate", target_mod, 0.16)
		_dim_tween.tween_property(bot_band, "modulate", target_mod, 0.16)
		_dim_tween.tween_property(cost_label, "modulate", cost_mod, 0.16)

	# Cost digit tint: bright pale coral-red #FF9E9E with bold dark #1F0B0D outline when unplayable
	if is_playable:
		cost_label.add_theme_color_override("font_color", Color("#FFFDF5"))
		cost_label.add_theme_color_override("font_outline_color", Color("#1B1416"))
	else:
		cost_label.add_theme_color_override("font_color", Color("#FF9E9E"))
		cost_label.add_theme_color_override("font_outline_color", Color("#1F0B0D"))

	var glow_mat := art_glow.material as ShaderMaterial
	if glow_mat:
		var base_col: Color = GLOW_COLORS.get(card_type, GLOW_COLORS["attack"])
		if not is_playable:
			base_col.a *= 0.30
		glow_mat.set_shader_parameter("glow_color", base_col)

	var rim_mat := top_rim.material as ShaderMaterial
	if rim_mat:
		rim_mat.set_shader_parameter("intensity", 0.15 if (is_playable and _is_expanded) else 0.0)


func _apply_layout(t: float) -> void:
	if not is_node_ready():
		return
	rotation_degrees = lerpf(rest_rotation_deg, 0.0, t)
	_apply_filter_mode()

	var w: float = lerpf(COMPACT_W, EXPANDED_W, t)
	var s: float = w / NATIVE_W
	var top_h: float = TOP_H * s
	var mid_h_full: float = MID_H * s
	var mid_h: float = mid_h_full * t
	var bot_h: float = BOT_H * s
	var total_h: float = top_h + mid_h + bot_h

	var dx: float = (COMPACT_W - w) * 0.5
	var dy: float = EXPAND_LIFT_Y * t
	visual_root.position = Vector2(dx, dy)
	visual_root.size = Vector2(w, total_h)

	drop_shadow.position = Vector2(-10.0, 10.0 + 8.0 * t)
	drop_shadow.size = Vector2(w + 20.0, total_h + 14.0)

	top_band.position = Vector2.ZERO
	top_band.size = Vector2(w, top_h)
	top_rim.position = Vector2.ZERO
	top_rim.size = Vector2(w, top_h)

	# Position CostLabel directly over the top-left circular Mana gem socket (un-dimmed sibling of TopBand)
	cost_label.position = Vector2(w * 0.032, top_h * 0.032)
	cost_label.size = Vector2(w * 0.226, top_h * 0.216)

	mid_clip.position = Vector2(0.0, top_h)
	mid_clip.size = Vector2(w, mid_h)
	mid_clip.visible = t > 0.01
	mid_band.position = Vector2.ZERO
	mid_band.size = Vector2(w, mid_h_full)
	desc_label.position = Vector2(w * 0.11, mid_h_full * 0.10)
	desc_label.size = Vector2(w * 0.78, mid_h_full * 0.80)
	desc_label.modulate.a = clampf((t - 0.30) / 0.70, 0.0, 1.0)

	bot_band.position = Vector2(0.0, top_h + mid_h)
	bot_band.size = Vector2(w, bot_h)

	cost_label.add_theme_font_size_override("font_size", roundi(27.0 * s / (COMPACT_W / NATIVE_W)))
	title_label.add_theme_font_size_override("font_size", roundi(20.0 * s / (COMPACT_W / NATIVE_W)))
	desc_label.add_theme_font_size_override("font_size", roundi(21.0 * s / (EXPANDED_W / NATIVE_W)))


func _make_atlas(tex: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = region
	return atlas


func _sync_visuals() -> void:
	if not is_node_ready():
		return
	var tex: Texture2D = FRAME_TEXTURES.get(card_type, FRAME_TEXTURES["attack"])
	var top_atlas := _make_atlas(tex, Rect2(0, 0, NATIVE_W, TOP_H))
	top_band.texture = top_atlas
	top_rim.texture = top_atlas
	mid_band.texture = _make_atlas(tex, Rect2(0, TOP_H, NATIVE_W, MID_H))
	bot_band.texture = _make_atlas(tex, Rect2(0, TOP_H + MID_H, NATIVE_W, BOT_H))

	icon_rect.texture = icon_texture
	cost_label.text = str(cost)
	title_label.text = title
	desc_label.text = description

	if card_type == "heavy":
		title_label.add_theme_color_override("font_color", Color("#261B1A"))
		title_label.add_theme_color_override("font_outline_color", Color("#FFF0B8"))
		title_label.add_theme_constant_override("outline_size", 2)
		title_label.add_theme_color_override("font_shadow_color", Color(0.15, 0.09, 0.04, 0.35))
		title_label.add_theme_constant_override("shadow_offset_y", 1)
	else:
		title_label.add_theme_color_override("font_color", Color("#FFFDF5"))
		title_label.add_theme_color_override("font_outline_color", Color("#1B1416"))
		title_label.add_theme_constant_override("outline_size", 5)
		title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
		title_label.add_theme_constant_override("shadow_offset_y", 2)

	_sync_playable_visuals(true)
