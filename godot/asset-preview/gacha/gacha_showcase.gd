extends Control

enum State { IDLE, CHARGE, PLAYING_VIDEO, REVEAL }

const HERO_CARD_SCENE := preload("res://HeroCardParallax.tscn")
const SOC_THEME := preload("res://ui/soc_ui_theme.gd")
const UI_STYLE := preload("res://ui/demo_ui_style.gd")
const SFX := preload("res://audio/sfx_player.gd")
const BGM := preload("res://audio/bgm_manager.gd")
const ICON_BACK := "res://ui/icons/icon_back.png"
const ICON_AUDIO_ON := "res://ui/icons/icon_audio_on.png"
const ICON_AUDIO_OFF := "res://ui/icons/icon_audio_off.png"

const TEMPLE_TEX := "res://gacha/assets/gacha_temple_base.png"
const STATUE_TEX := "res://gacha/assets/gacha_goddess_statue.png"
const RUNE_OUTER_TEX := "res://gacha/assets/gacha_rune_outer.png"
const RUNE_INNER_TEX := "res://gacha/assets/gacha_rune_inner.png"
const ORB_TEX := "res://gacha/assets/gacha_orb_seal.png"

const RARITY_DATA := {
	"SSR": {"preset": "ssr_aurelia", "stars": 5, "color": Color("#FFD659"), "label": "SSR · AURELIA — ASTRAL VANGUARD"},
	"SR":  {"preset": "sr_veyra",    "stars": 4, "color": Color("#48D9A4"), "label": "SR · VEYRA — SOLSTICE ORACLE"},
	"R":   {"preset": "r_cael",      "stars": 3, "color": Color("#6EC8F5"), "label": "R · CAEL — FROSTCROW HUNTER"},
}

# Exact anchor coordinates on 1080x1920 sanctuary coordinate space (relative to center 540,960)
const CANDLE_POSITIONS := [
	Vector2(-406.0, 52.0),  # outer_L (134, 1012)
	Vector2(-253.0, 56.0),  # inner_L (287, 1016)
	Vector2(251.0,  58.0),  # inner_R (791, 1018)
	Vector2(404.0,  50.0),  # outer_R (944, 1010)
]
const COLUMN_RUNE_RECTS := [
	Rect2(-479.0, -408.0, 34.0, 236.0), # outer_L
	Rect2(-341.0, -252.0, 26.0, 174.0), # inner_L
	Rect2(315.0,  -252.0, 26.0, 174.0), # inner_R
	Rect2(445.0,  -408.0, 34.0, 236.0), # outer_R
]
const RUNE_CENTER := Vector2(0.0, -144.0)      # (540, 816)
const DAIS_SHADOW_POS := Vector2(0.0, 214.0)   # (540, 1174)
const STATUE_BASE_POS := Vector2(0.0, 190.0)   # Feet hover >= 24 px above dais
const ORB_POS := Vector2(0.0, 286.0)           # (540, 1246) right atop low stone altar

var _state: int = State.IDLE
var _is_summoning := false
var _time := 0.0
var _shake := 0.0
var _outer_speed_deg := 8.0
var _inner_speed_deg := -13.0
var _charge_boost := 0.0
var _shoot_timer := 2.4
var _last_rarity := "SSR"
var _pending_pulls := 1
const Profile = preload("res://collection/demo_profile.gd")
var _rng := RandomNumberGenerator.new()

var _stage: Node2D
var _stars: Array[Dictionary] = []
var _shooting_star: Line2D
var _rune_outer: Sprite2D
var _rune_inner: Sprite2D
var _moon_rays: Array[Polygon2D] = []
var _statue_shadow: Sprite2D
var _statue: Sprite2D
var _candle_flames: Array[Node2D] = []
var _column_glows: Array[Sprite2D] = []
var _orb: Sprite2D
var _orb_glow: Sprite2D
var _orb_spill: Sprite2D
var _orb_hit_btn: Button
var _bottom_ui: Control
var _audio_btn: Button
var _flash_rect: ColorRect
var _reveal_root: Control
var _reveal_aura: Sprite2D
var _reveal_card: Node2D
var _reveal_title: Label
var _reveal_stars: Label
var _reveal_new_badge: PanelContainer
var _reveal_shard_chip: PanelContainer
var _reveal_shard_lbl: Label
var _reveal_tilt_btn: Button
var _js_video_cb: Variant = null


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	BGM.play_track("camp_map")
	_build_sanctuary_stage()
	_build_bottom_ui()
	_build_flash_and_reveal()
	var dt := _get_device_tilt()
	if dt and not dt.status_changed.is_connected(_sync_reveal_tilt_btn):
		dt.status_changed.connect(_sync_reveal_tilt_btn)


func _exit_tree() -> void:
	var dt := _get_device_tilt()
	if dt:
		if dt.status_changed.is_connected(_sync_reveal_tilt_btn):
			dt.status_changed.disconnect(_sync_reveal_tilt_btn)
		dt.arm_ios_gesture(false)
	BGM.duck_for_cutscene(false)
	_cleanup_web_video_dom()


func _get_device_tilt() -> Node:
	return get_node_or_null("/root/DeviceTilt")


func _sync_reveal_tilt_btn() -> void:
	if not is_instance_valid(_reveal_tilt_btn):
		return
	var dt := _get_device_tilt()
	if dt == null or _state != State.REVEAL or not dt.should_show_tilt_button():
		_reveal_tilt_btn.visible = false
		return
	_reveal_tilt_btn.visible = true
	_reveal_tilt_btn.text = dt.get_button_label()
	UI_STYLE.apply_gold_pill(_reveal_tilt_btn, 20, dt.is_button_active_visual())


func set_ui_visible(vis: bool) -> void:
	if _bottom_ui:
		_bottom_ui.visible = vis


func _build_sanctuary_stage() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_stage = Node2D.new()
	_stage.name = "SanctuaryStage"
	_stage.position = Vector2(540.0, 960.0)
	_stage.scale = Vector2(1.04, 1.04) # 104% overscan so zoom/shake never exposes black edges
	add_child(_stage)

	# z = 0: Deep night sky gradient (#0E1629 -> #1E2C47) + twinkling stars + shooting star visible through oculus
	var sky_grad := Gradient.new()
	sky_grad.colors = PackedColorArray([Color("#0E1629"), Color("#1E2C47")])
	var sky_tex := GradientTexture2D.new()
	sky_tex.width = 64
	sky_tex.height = 256
	sky_tex.fill_from = Vector2(0.5, 0.0)
	sky_tex.fill_to = Vector2(0.5, 1.0)
	sky_tex.gradient = sky_grad

	var sky := Sprite2D.new()
	sky.name = "NightSky"
	sky.texture = sky_tex
	sky.position = Vector2(0.0, -720.0)
	sky.scale = Vector2(10.0, 1.8)
	sky.z_index = 0
	_stage.add_child(sky)

	var star_layer := Node2D.new()
	star_layer.name = "NightStars"
	star_layer.z_index = 0
	_stage.add_child(star_layer)
	for i in range(28):
		var st := Polygon2D.new()
		var sz := _rng.randf_range(1.6, 3.4)
		st.polygon = PackedVector2Array([Vector2(-sz, 0), Vector2(0, -sz), Vector2(sz, 0), Vector2(0, sz)])
		st.position = Vector2(_rng.randf_range(-240.0, 240.0), _rng.randf_range(-830.0, -640.0))
		st.color = Color("#E8F2FF", 0.85)
		star_layer.add_child(st)
		_stars.append({"node": st, "phase": _rng.randf_range(0.0, TAU), "speed": _rng.randf_range(1.6, 3.8)})

	_shooting_star = Line2D.new()
	_shooting_star.z_index = 0
	_shooting_star.width = 2.6
	_shooting_star.default_color = Color("#F4F8FF", 0.0)
	_shooting_star.material = add_mat
	_shooting_star.points = PackedVector2Array([Vector2.ZERO, Vector2(-58.0, -24.0)])
	_stage.add_child(_shooting_star)

	# z = 1: Temple stone sanctuary (540x960 NEAREST, skylight oculus punched transparent)
	if ResourceLoader.exists(TEMPLE_TEX):
		var temple := Sprite2D.new()
		temple.name = "TempleBase"
		temple.texture = load(TEMPLE_TEX) as Texture2D
		temple.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		temple.scale = Vector2(2.0, 2.0)
		temple.z_index = 1
		_stage.add_child(temple)

	# z = 2: Counter-rotating concentric golden rune rings (~0.89x size so they fit cleanly inside the stone arch)
	if ResourceLoader.exists(RUNE_OUTER_TEX):
		_rune_outer = Sprite2D.new()
		_rune_outer.name = "RuneOuter"
		_rune_outer.texture = load(RUNE_OUTER_TEX) as Texture2D
		_rune_outer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_rune_outer.material = add_mat
		_rune_outer.position = RUNE_CENTER
		_rune_outer.scale = Vector2(0.76, 0.76)
		_rune_outer.modulate = Color("#FFD982", 0.72)
		_rune_outer.z_index = 2
		_stage.add_child(_rune_outer)

	if ResourceLoader.exists(RUNE_INNER_TEX):
		_rune_inner = Sprite2D.new()
		_rune_inner.name = "RuneInner"
		_rune_inner.texture = load(RUNE_INNER_TEX) as Texture2D
		_rune_inner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_rune_inner.material = add_mat
		_rune_inner.position = RUNE_CENTER
		_rune_inner.scale = Vector2(0.62, 0.62)
		_rune_inner.modulate = Color("#F4E6C8", 0.65)
		_rune_inner.z_index = 2
		_stage.add_child(_rune_inner)

	# z = 3: Cool moonlight shafts pouring from skylight down onto circular dais
	var ray_specs := [
		[Vector2(-155, -810), Vector2(-35, -810), Vector2(-95, 225), Vector2(-245, 225), 0.08],
		[Vector2(-65,  -810), Vector2(65,  -810), Vector2(125, 235), Vector2(-125, 235), 0.12],
		[Vector2(35,   -810), Vector2(155, -810), Vector2(245, 225), Vector2(95,  225), 0.08],
	]
	for rs in ray_specs:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([rs[0], rs[1], rs[2], rs[3]])
		poly.vertex_colors = PackedColorArray([
			Color("#A8CCF0", float(rs[4]) * 1.15),
			Color("#A8CCF0", float(rs[4]) * 1.15),
			Color("#A8CCF0", 0.0),
			Color("#A8CCF0", 0.0),
		])
		poly.material = add_mat
		poly.z_index = 3
		_stage.add_child(poly)
		_moon_rays.append(poly)

	# z = 4: Soft oval shadow on dais beneath floating statue (wider & richer, anti-phase with float)
	_statue_shadow = Sprite2D.new()
	_statue_shadow.name = "StatueShadow"
	_statue_shadow.texture = _make_radial_tex(128, Color(0.02, 0.03, 0.06, 0.86), Color(0.02, 0.03, 0.06, 0.0))
	_statue_shadow.position = DAIS_SHADOW_POS
	_statue_shadow.scale = Vector2(1.72, 0.44)
	_statue_shadow.z_index = 4
	_stage.add_child(_statue_shadow)

	# z = 5: Floating mossy stone goddess statue (NEAREST, feet >= 20 px above dais)
	if ResourceLoader.exists(STATUE_TEX):
		var stex := load(STATUE_TEX) as Texture2D
		_statue = Sprite2D.new()
		_statue.name = "GoddessStatue"
		_statue.texture = stex
		_statue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_statue.position = STATUE_BASE_POS
		_statue.scale = Vector2(1.64, 1.64)
		_statue.offset = Vector2(0.0, -stex.get_height() * 0.5)
		_statue.z_index = 5
		_stage.add_child(_statue)

	# z = 6: 4 warm flickering candle flames + 4 warm column diamond rune glows
	var warm_glow_tex := _make_radial_tex(128, Color("#FFB85C", 0.72), Color("#C2763A", 0.0))
	var rune_glow_tex := _make_radial_tex(96, Color("#F2C266", 0.58), Color("#C2763A", 0.0))
	for i in range(CANDLE_POSITIONS.size()):
		var cpos: Vector2 = CANDLE_POSITIONS[i]
		var holder := Node2D.new()
		holder.position = cpos
		holder.z_index = 6
		_stage.add_child(holder)

		var halo := Sprite2D.new()
		halo.texture = warm_glow_tex
		halo.material = add_mat
		halo.scale = Vector2(0.75, 0.75) if (i == 0 or i == 3) else Vector2(0.58, 0.58)
		halo.position = Vector2(0.0, -10.0)
		holder.add_child(halo)

		var outer_f := Polygon2D.new()
		var fs := 1.0 if (i == 0 or i == 3) else 0.78
		outer_f.polygon = PackedVector2Array([
			Vector2(0, -24 * fs), Vector2(7 * fs, -9 * fs), Vector2(5 * fs, 0),
			Vector2(-5 * fs, 0), Vector2(-7 * fs, -9 * fs),
		])
		outer_f.color = Color("#E88635", 0.95)
		holder.add_child(outer_f)

		var core_f := Polygon2D.new()
		core_f.polygon = PackedVector2Array([
			Vector2(0, -16 * fs), Vector2(3.5 * fs, -6 * fs), Vector2(2.5 * fs, -1 * fs),
			Vector2(-2.5 * fs, -1 * fs), Vector2(-3.5 * fs, -6 * fs),
		])
		core_f.color = Color("#FFF2B8", 0.98)
		holder.add_child(core_f)
		_candle_flames.append(holder)

	for r in COLUMN_RUNE_RECTS:
		var rg := Sprite2D.new()
		rg.texture = rune_glow_tex
		rg.material = add_mat
		rg.position = r.position + r.size * 0.5
		rg.scale = Vector2(r.size.x / 44.0, r.size.y / 66.0)
		rg.modulate = Color(1.0, 0.88, 0.58, 0.58)
		rg.z_index = 6
		_stage.add_child(rg)
		_column_glows.append(rg)

	# z = 7: Glowing Seal Orb on low stone altar + warm stone spill + radial glow
	_orb_spill = Sprite2D.new()
	_orb_spill.texture = _make_radial_tex(192, Color("#F5C86A", 0.55), Color("#C2763A", 0.0))
	_orb_spill.material = add_mat
	_orb_spill.position = ORB_POS + Vector2(0.0, 36.0)
	_orb_spill.scale = Vector2(1.45, 0.52)
	_orb_spill.z_index = 7
	_stage.add_child(_orb_spill)

	_orb_glow = Sprite2D.new()
	_orb_glow.texture = _make_radial_tex(192, Color("#FFF0B8", 0.78), Color("#D9B25F", 0.0))
	_orb_glow.material = add_mat
	_orb_glow.position = ORB_POS
	_orb_glow.scale = Vector2(1.18, 1.18)
	_orb_glow.z_index = 7
	_stage.add_child(_orb_glow)

	if ResourceLoader.exists(ORB_TEX):
		_orb = Sprite2D.new()
		_orb.name = "SealOrb"
		_orb.texture = load(ORB_TEX) as Texture2D
		_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_orb.position = ORB_POS
		_orb.scale = Vector2(1.22, 1.22)
		_orb.z_index = 7
		_stage.add_child(_orb)

	# Small cream-gold radial core glow (#F4E6C8, BLEND_MODE_ADD) centered right on the Seal Orb
	var orb_core := Sprite2D.new()
	orb_core.name = "OrbCoreGlow"
	orb_core.texture = _make_radial_tex(128, Color("#F4E6C8", 0.62), Color("#F4E6C8", 0.0))
	orb_core.material = add_mat
	orb_core.position = ORB_POS
	orb_core.scale = Vector2(0.72, 0.72)
	orb_core.z_index = 7
	_stage.add_child(orb_core)

	# z = 8: Floating golden-cream dust + cool moonlight motes (WebGL2 CPUParticles2D)
	var gold_dust := CPUParticles2D.new()
	gold_dust.material = add_mat
	gold_dust.position = Vector2(0.0, 60.0)
	gold_dust.z_index = 8
	gold_dust.amount = 36
	gold_dust.lifetime = 4.2
	gold_dust.preprocess = 2.5
	gold_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	gold_dust.emission_rect_extents = Vector2(220.0, 340.0)
	gold_dust.direction = Vector2(0.0, -1.0)
	gold_dust.spread = 28.0
	gold_dust.gravity = Vector2(0.0, -6.0)
	gold_dust.initial_velocity_min = 8.0
	gold_dust.initial_velocity_max = 22.0
	gold_dust.scale_amount_min = 2.5
	gold_dust.scale_amount_max = 5.5
	gold_dust.color = Color("#F4E6C8", 0.68)
	_stage.add_child(gold_dust)

	var moon_dust := CPUParticles2D.new()
	moon_dust.material = add_mat
	moon_dust.position = Vector2(0.0, -340.0)
	moon_dust.z_index = 8
	moon_dust.amount = 24
	moon_dust.lifetime = 5.0
	moon_dust.preprocess = 3.0
	moon_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	moon_dust.emission_rect_extents = Vector2(180.0, 260.0)
	moon_dust.direction = Vector2(0.1, 1.0)
	moon_dust.spread = 20.0
	moon_dust.gravity = Vector2(0.0, 3.0)
	moon_dust.initial_velocity_min = 6.0
	moon_dust.initial_velocity_max = 16.0
	moon_dust.scale_amount_min = 2.0
	moon_dust.scale_amount_max = 4.2
	moon_dust.color = Color("#B8DAFF", 0.52)
	_stage.add_child(moon_dust)


func _build_bottom_ui() -> void:
	_bottom_ui = Control.new()
	_bottom_ui.name = "GachaMinimalUI"
	_bottom_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bottom_ui.z_index = 20
	_bottom_ui.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_bottom_ui)

	# Invisible >= 64x64 touch hotspot over Seal Orb (triggers x1 summon)
	_orb_hit_btn = Button.new()
	_orb_hit_btn.name = "OrbTouchHotspot"
	var orb_screen := Vector2(540.0, 960.0) + ORB_POS * 1.04
	_orb_hit_btn.position = orb_screen - Vector2(68.0, 68.0)
	_orb_hit_btn.size = Vector2(136.0, 136.0)
	_orb_hit_btn.flat = true
	_orb_hit_btn.focus_mode = Control.FOCUS_NONE
	_orb_hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_orb_hit_btn.pressed.connect(func() -> void: start_summon(1))
	_bottom_ui.add_child(_orb_hit_btn)

	# Top-left circular Back button & top-right circular Mute toggle matching Codex Collection
	var top_back := Button.new()
	top_back.name = "TopBackButton"
	top_back.position = Vector2(36.0, 22.0)
	top_back.size = Vector2(72.0, 72.0)
	UI_STYLE.apply_round_icon(top_back, 72.0)
	if ResourceLoader.exists(ICON_BACK):
		top_back.icon = load(ICON_BACK) as Texture2D
	top_back.pressed.connect(func() -> void:
		SFX.play("ui_click")
		_cleanup_web_video_dom()
		get_tree().change_scene_to_file("res://home_camp/HomeCamp.tscn")
	)
	_bottom_ui.add_child(top_back)

	_audio_btn = Button.new()
	_audio_btn.name = "AudioToggleButton"
	_audio_btn.position = Vector2(972.0, 22.0)
	_audio_btn.size = Vector2(72.0, 72.0)
	UI_STYLE.apply_round_icon(_audio_btn, 72.0)
	_audio_btn.pressed.connect(func() -> void:
		SFX.toggle_muted()
		_sync_audio_btn()
		SFX.play("ui_click")
	)
	_bottom_ui.add_child(_audio_btn)
	_sync_audio_btn()

	# Unified Collection-style bottom Summon CTAs cleared well above bilingual footer
	var row := HBoxContainer.new()
	row.name = "BottomButtons"
	row.position = Vector2(76.0, 1736.0)
	row.size = Vector2(928.0, 92.0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_bottom_ui.add_child(row)

	var btn_x1 := Button.new()
	btn_x1.text = "SUMMON ×1"
	btn_x1.custom_minimum_size = Vector2(448.0, 88.0)
	UI_STYLE.apply_primary_crimson(btn_x1, 28, true)
	btn_x1.pressed.connect(func() -> void: start_summon(1))
	row.add_child(btn_x1)

	var btn_x10 := Button.new()
	btn_x10.text = "SUMMON ×10"
	btn_x10.custom_minimum_size = Vector2(448.0, 88.0)
	UI_STYLE.apply_secondary_navy(btn_x10, 28, true, true)
	btn_x10.pressed.connect(func() -> void: start_summon(10))
	row.add_child(btn_x10)


func _sync_audio_btn() -> void:
	if not _audio_btn:
		return
	var p := ICON_AUDIO_OFF if SFX.is_muted() else ICON_AUDIO_ON
	if ResourceLoader.exists(p):
		_audio_btn.icon = load(p) as Texture2D


func _build_flash_and_reveal() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color("#FFF4D4", 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.z_index = 40
	add_child(_flash_rect)

	_reveal_root = Control.new()
	_reveal_root.name = "RevealOverlay"
	_reveal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reveal_root.visible = false
	_reveal_root.z_index = 45
	add_child(_reveal_root)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color("#0B111A", 0.60)
	_reveal_root.add_child(scrim)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_reveal_aura = Sprite2D.new()
	_reveal_aura.texture = _make_radial_tex(384, Color("#FFD659", 0.92), Color("#FFD659", 0.0))
	_reveal_aura.material = add_mat
	_reveal_aura.position = Vector2(540.0, 920.0)
	_reveal_aura.scale = Vector2(2.4, 2.8)
	_reveal_root.add_child(_reveal_aura)

	_reveal_stars = Label.new()
	_reveal_stars.position = Vector2(90.0, 140.0)
	_reveal_stars.size = Vector2(900.0, 62.0)
	_reveal_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SOC_THEME.apply_font(_reveal_stars, 46)
	_reveal_stars.add_theme_color_override("font_color", Color("#FFD659"))
	_reveal_stars.add_theme_color_override("font_outline_color", Color("#261B1A"))
	_reveal_stars.add_theme_constant_override("outline_size", 6)
	_reveal_root.add_child(_reveal_stars)

	_reveal_title = Label.new()
	_reveal_title.position = Vector2(60.0, 212.0)
	_reveal_title.size = Vector2(960.0, 56.0)
	_reveal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SOC_THEME.apply_font(_reveal_title, 30)
	_reveal_title.add_theme_color_override("font_color", Color("#F4E6C8"))
	_reveal_title.add_theme_color_override("font_outline_color", Color("#261B1A"))
	_reveal_title.add_theme_constant_override("outline_size", 5)
	_reveal_root.add_child(_reveal_title)

	# Prominent NEW SKIN ribbon pill on reveal whenever an unowned skin is unlocked
	_reveal_new_badge = PanelContainer.new()
	_reveal_new_badge.position = Vector2(390.0, 276.0)
	_reveal_new_badge.size = Vector2(300.0, 48.0)
	_reveal_new_badge.visible = false
	var nst := StyleBoxFlat.new()
	nst.bg_color = Color("#8E2E26", 0.96)
	nst.border_color = Color("#FFD659", 1.0)
	nst.set_border_width_all(2)
	nst.set_corner_radius_all(22)
	nst.content_margin_left = 18
	nst.content_margin_right = 18
	nst.content_margin_top = 4
	nst.content_margin_bottom = 4
	_reveal_new_badge.add_theme_stylebox_override("panel", nst)
	var nlbl := Label.new()
	nlbl.text = "NEW SKIN UNLOCKED!"
	nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SOC_THEME.apply_font(nlbl, 20)
	nlbl.add_theme_color_override("font_color", Color("#FFF8DC"))
	_reveal_new_badge.add_child(nlbl)
	_reveal_root.add_child(_reveal_new_badge)

	# Duplicate Soul Shard chip (>= 16 px horizontal padding)
	_reveal_shard_chip = PanelContainer.new()
	_reveal_shard_chip.position = Vector2(290.0, 1524.0)
	_reveal_shard_chip.size = Vector2(500.0, 50.0)
	_reveal_shard_chip.visible = false
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color("#141F2B", 0.90)
	cst.border_color = Color("#D9B25F", 0.85)
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(22)
	cst.content_margin_left = 20
	cst.content_margin_right = 20
	cst.content_margin_top = 6
	cst.content_margin_bottom = 6
	_reveal_shard_chip.add_theme_stylebox_override("panel", cst)
	_reveal_shard_lbl = Label.new()
	_reveal_shard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_shard_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SOC_THEME.apply_font(_reveal_shard_lbl, 22)
	_reveal_shard_lbl.add_theme_color_override("font_color", Color("#F4E6C8"))
	_reveal_shard_chip.add_child(_reveal_shard_lbl)
	_reveal_root.add_child(_reveal_shard_chip)

	var btn_col := Button.new()
	btn_col.text = "COLLECTION"
	btn_col.position = Vector2(150.0, 1612.0)
	btn_col.size = Vector2(370.0, 86.0)
	UI_STYLE.apply_secondary_navy(btn_col, 27, true, true)
	btn_col.pressed.connect(func() -> void:
		SFX.play("ui_click")
		BGM.duck_for_cutscene(false)
		get_tree().change_scene_to_file("res://SkinCollection.tscn")
	)
	_reveal_root.add_child(btn_col)

	var btn_ok := Button.new()
	btn_ok.text = "CONTINUE"
	btn_ok.position = Vector2(560.0, 1612.0)
	btn_ok.size = Vector2(370.0, 86.0)
	UI_STYLE.apply_primary_crimson(btn_ok, 27, true)
	btn_ok.pressed.connect(func() -> void:
		SFX.play("ui_click")
		close_reveal()
	)
	_reveal_root.add_child(btn_ok)

	_reveal_tilt_btn = Button.new()
	_reveal_tilt_btn.name = "RevealTiltButton"
	_reveal_tilt_btn.position = Vector2(856.0, 36.0)
	_reveal_tilt_btn.size = Vector2(184.0, 52.0)
	_reveal_tilt_btn.text = "TILT"
	_reveal_tilt_btn.visible = false
	_reveal_tilt_btn.pressed.connect(func() -> void:
		SFX.play("ui_click")
		var dt := _get_device_tilt()
		if dt:
			dt.toggle_or_request()
		_sync_reveal_tilt_btn()
	)
	_reveal_root.add_child(_reveal_tilt_btn)


func _process(delta: float) -> void:
	_time += delta

	# Camera shake decay
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 28.0)
		_stage.position = Vector2(540.0, 960.0) + Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
	else:
		_stage.position = Vector2(540.0, 960.0)

	# 1. Twinkling skylight stars + occasional shooting star every 4-7s
	for s in _stars:
		var st := s["node"] as Polygon2D
		st.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_shoot_timer = _rng.randf_range(4.2, 6.8)
		_trigger_shooting_star()

	# 2. Counter-rotating rune circles
	if _rune_outer:
		_rune_outer.rotation_degrees += _outer_speed_deg * delta
		_rune_outer.modulate.a = clampf(0.70 + 0.08 * sin(_time * 1.9) + _charge_boost * 0.25, 0.0, 1.0)
	if _rune_inner:
		_rune_inner.rotation_degrees += _inner_speed_deg * delta
		_rune_inner.modulate.a = clampf(0.62 + 0.08 * cos(_time * 2.3) + _charge_boost * 0.28, 0.0, 1.0)

	# 3. Moonlight shaft gentle breath
	for i in range(_moon_rays.size()):
		_moon_rays[i].modulate.a = 0.82 + 0.18 * sin(_time * 1.1 + float(i) * 1.2) + _charge_boost * 0.55

	# 4 & 5. Floating goddess statue (+-9 px) & anti-phase oval dais shadow
	var float_s := sin(_time * 1.55)
	if _statue:
		_statue.position.y = STATUE_BASE_POS.y - float_s * 9.0
	if _statue_shadow:
		var sh_scale := 1.0 - float_s * 0.10 # Smaller/fainter as statue rises
		_statue_shadow.scale = Vector2(1.72 * sh_scale, 0.44 * sh_scale)
		_statue_shadow.modulate.a = 0.84 - float_s * 0.14

	# 6. 4 staggered flickering candle flames + 4 column rune glows
	for i in range(_candle_flames.size()):
		var fl := _candle_flames[i]
		var f_t := _time * (7.2 + float(i) * 1.1) + float(i) * 1.7
		fl.scale = Vector2(0.95 + 0.08 * sin(f_t * 1.4), 0.92 + 0.14 * sin(f_t))
		fl.rotation_degrees = sin(f_t * 0.85) * 3.5
	for i in range(_column_glows.size()):
		_column_glows[i].modulate.a = 0.48 + 0.14 * sin(_time * 2.6 + float(i) * 1.4) + _charge_boost * 0.28

	# 7. Seal Orb breathing glow + stone spill
	var orb_p := 0.88 + 0.12 * sin(_time * 2.4) + _charge_boost * 0.55
	if _orb_glow:
		_orb_glow.scale = Vector2.ONE * (1.15 + 0.10 * sin(_time * 2.4) + _charge_boost * 0.45)
		_orb_glow.modulate.a = clampf(0.75 * orb_p, 0.0, 1.0)
	if _orb_spill:
		_orb_spill.modulate.a = clampf(0.55 * orb_p, 0.0, 1.0)


func _trigger_shooting_star() -> void:
	if not _shooting_star:
		return
	var start_p := Vector2(_rng.randf_range(-190.0, 20.0), _rng.randf_range(-820.0, -760.0))
	var end_p := start_p + Vector2(210.0, 88.0)
	_shooting_star.position = start_p
	_shooting_star.default_color.a = 0.0
	var tw := create_tween()
	tw.tween_property(_shooting_star, "default_color:a", 0.88, 0.08)
	tw.parallel().tween_property(_shooting_star, "position", end_p, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_shooting_star, "default_color:a", 0.0, 0.14)


func start_summon(pulls: int = 1, forced_rarity: String = "") -> void:
	if _is_summoning or _state != State.IDLE:
		return
	_is_summoning = true
	_pending_pulls = pulls
	if forced_rarity != "" and RARITY_DATA.has(forced_rarity):
		_last_rarity = forced_rarity
	else:
		# Prioritize unowned skins on early demo pulls so players immediately unlock & equip skins in Collection!
		var prof = Profile.get_profile()
		var unowned: Array[String] = []
		for rk in ["SSR", "SR", "R"]:
			var preset_k: String = RARITY_DATA[rk]["preset"]
			if not bool(prof.unlocked_skins.get(preset_k, false)):
				unowned.append(rk)
		if not unowned.is_empty():
			if pulls >= 10:
				_last_rarity = unowned[0] # SSR first if unowned, else SR, else R
			else:
				_last_rarity = unowned[_rng.randi() % unowned.size()]
		else:
			var r := _rng.randf()
			_last_rarity = "SSR" if (pulls >= 10 or r < 0.35) else ("SR" if r < 0.72 else "R")

	# STATE: CHARGE (~0.32s) -> brief golden flash into cutscene
	_state = State.CHARGE
	if not OS.has_feature("web"):
		SFX.play("lantern_heal")
	if _bottom_ui:
		_bottom_ui.visible = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_stage, "scale", Vector2(1.09, 1.09), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_outer_speed_deg", 145.0, 0.30)
	tw.tween_property(self, "_inner_speed_deg", -190.0, 0.30)
	tw.tween_property(self, "_charge_boost", 1.0, 0.30)
	tw.tween_property(_flash_rect, "color:a", 0.55, 0.14).set_delay(0.16)
	tw.chain().tween_callback(_begin_video_or_fallback)


func _begin_video_or_fallback() -> void:
	_state = State.PLAYING_VIDEO
	if OS.has_feature("web") and ClassDB.class_exists(&"JavaScriptBridge"):
		_play_web_cutscene_video()
	else:
		_play_desktop_fallback_flash()


func _play_desktop_fallback_flash() -> void:
	_shake = 8.0
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.92, 0.12)
	tw.tween_interval(0.08)
	tw.tween_property(_flash_rect, "color:a", 0.0, 0.18)
	tw.tween_callback(_show_reveal)


func _play_web_cutscene_video() -> void:
	BGM.duck_for_cutscene(true)
	_flash_rect.color.a = 0.0
	_js_video_cb = JavaScriptBridge.create_callback(_on_web_video_finished)
	var win := JavaScriptBridge.get_interface("window")
	if win:
		win.__gachaVideoDone = _js_video_cb
	var muted_js := "true" if SFX.is_muted() else "false"
	var js := """
	(function() {
		var oldWrap = document.getElementById('gacha-video-wrap');
		if (oldWrap) oldWrap.remove();
		var wrap = document.createElement('div');
		wrap.id = 'gacha-video-wrap';
		wrap.style.cssText = 'position:fixed;inset:0;z-index:9999;background:#080c14;display:flex;align-items:center;justify-content:center;opacity:0;transition:opacity 0.14s ease-out;';
		var v = document.createElement('video');
		v.id = 'gacha-summon-video';
		v.src = './media/gacha_summon.mp4';
		v.playsInline = true;
		v.setAttribute('playsinline', '');
		v.preload = 'auto';
		v.muted = %s;
		v.volume = 1.0;
		v.style.cssText = 'max-width:100vw;max-height:100vh;aspect-ratio:9/16;object-fit:cover;';
		var skip = document.createElement('button');
		skip.id = 'gacha-video-skip';
		skip.textContent = 'SKIP';
		skip.style.cssText = 'position:fixed;top:18px;right:18px;z-index:10000;min-width:112px;min-height:50px;padding:10px 24px;border-radius:14px;border:3px solid #D9B25F;border-bottom:5px solid #D9B25F;background:rgba(20,31,43,0.94);color:#F4E6C8;font:700 18px Georgia,serif;letter-spacing:1.2px;box-shadow:0 4px 10px rgba(0,0,0,0.48);cursor:pointer;';
		var done = false;
		function finish() {
			if (done) return;
			done = true;
			try { v.pause(); } catch(e) {}
			if (wrap && wrap.parentNode) wrap.parentNode.removeChild(wrap);
			if (window.__gachaVideoDone) window.__gachaVideoDone();
		}
		v.onended = finish;
		v.onerror = finish;
		skip.onclick = finish;
		wrap.appendChild(v);
		wrap.appendChild(skip);
		document.body.appendChild(wrap);
		requestAnimationFrame(function() { wrap.style.opacity = '1'; });
		var p = v.play();
		if (p && p.catch) p.catch(function(err) {
			console.warn('[GachaVideo] Unmuted autoplay rejected, retrying muted:', err);
			v.muted = true;
			var p2 = v.play();
			if (p2 && p2.catch) p2.catch(finish);
		});
	})();
	""" % muted_js
	JavaScriptBridge.eval(js, true)


func _on_web_video_finished(_args: Array = []) -> void:
	BGM.duck_for_cutscene(false)
	_cleanup_web_video_dom()
	if _state == State.PLAYING_VIDEO:
		# Impact flash + micro shake bridging peak beam straight into REVEAL card
		_shake = 7.0
		_flash_rect.color.a = 0.90
		_show_reveal()
		var tw := create_tween()
		tw.tween_property(_flash_rect, "color:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _cleanup_web_video_dom() -> void:
	if OS.has_feature("web") and ClassDB.class_exists(&"JavaScriptBridge"):
		JavaScriptBridge.eval("""
		(function() {
			var w = document.getElementById('gacha-video-wrap');
			if (w) {
				var v = document.getElementById('gacha-summon-video');
				if (v) { try { v.pause(); } catch(e) {} }
				w.remove();
			}
		})();
		""", true)


func _show_reveal(grant_reward := true) -> void:
	_state = State.REVEAL
	_stage.scale = Vector2(1.04, 1.04)
	_outer_speed_deg = 8.0
	_inner_speed_deg = -13.0
	_charge_boost = 0.0

	var info: Dictionary = RARITY_DATA[_last_rarity]
	var preset: String = info["preset"]
	var col: Color = info["color"]
	var stars_count: int = int(info["stars"])
	var is_dup := false
	if grant_reward:
		is_dup = Profile.get_profile().award(preset,_pending_pulls >= 10)

	_reveal_aura.texture = _make_radial_tex(384, Color(col.r, col.g, col.b, 0.88), Color(col.r, col.g, col.b, 0.0))
	# Cinzel does not include a star glyph on Web. Draw the rarity pips directly.
	for previous in _reveal_stars.get_children():
		previous.queue_free()
	for j in stars_count:
		var star := ColorRect.new()
		star.size = Vector2(54,54)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://collection/star.gdshader")
		star.material = mat
		star.position = Vector2(423 + 30 * (2*j-stars_count+1),4)
		star.color = col
		_reveal_stars.add_child(star)
	_reveal_title.text = str(info["label"])
	if _reveal_new_badge:
		_reveal_new_badge.visible = not is_dup
	_reveal_shard_chip.visible = is_dup or (_pending_pulls >= 10)
	_reveal_shard_lbl.text = "Duplicate: +10 Soul Shards" if is_dup else "×10 Pull Bonus: +10 Soul Shards"

	if _reveal_card and is_instance_valid(_reveal_card):
		_reveal_card.queue_free()
	_reveal_card = HERO_CARD_SCENE.instantiate() as Node2D
	_reveal_card.set("preset_id", preset)
	_reveal_card.set("mode_b_tilt", true)
	_reveal_card.set("show_nameplate_label", true)
	_reveal_card.position = Vector2(0.0, -40.0)
	_reveal_root.add_child(_reveal_card)
	_reveal_root.move_child(_reveal_card, _reveal_aura.get_index() + 1)
	var cbg := _reveal_card.get_node_or_null("StageBackdrop")
	if cbg:
		cbg.visible = false
	var chud := _reveal_card.get_node_or_null("HUD")
	if chud:
		chud.visible = false
	if _reveal_card.has_method("set_card_preset"):
		_reveal_card.call("set_card_preset", preset)
	var np := _reveal_card.get_node_or_null("CardViewport/CardRoot/NameplateLabel") as Label
	if np:
		np.visible = true
	_reveal_root.visible = true
	_is_summoning = false
	var dt := _get_device_tilt()
	if dt:
		dt.recalibrate()
		dt.arm_ios_gesture(true)
	_sync_reveal_tilt_btn()


func close_reveal() -> void:
	var dt := _get_device_tilt()
	if dt:
		dt.arm_ios_gesture(false)
	_reveal_root.visible = false
	if _reveal_tilt_btn:
		_reveal_tilt_btn.visible = false
	if _reveal_card and is_instance_valid(_reveal_card):
		_reveal_card.queue_free()
		_reveal_card = null
	_state = State.IDLE
	_is_summoning = false
	if _bottom_ui:
		_bottom_ui.visible = true


func show_qa_reveal(rarity: String = "SSR") -> void:
	_last_rarity = rarity if RARITY_DATA.has(rarity) else "SSR"
	_pending_pulls = 10
	if _bottom_ui:
		_bottom_ui.visible = false
	_show_reveal(false)


func _make_clean_btn(txt: String, sz: Vector2, bg_col: Color, border_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = sz
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	SOC_THEME.apply_font(b, 28)
	b.add_theme_color_override("font_color", Color("#F4E6C8"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = bg_col.lightened(0.12)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st_h)
	b.add_theme_stylebox_override("pressed", st_h)
	return b


func _make_radial_tex(sz: int, c_in: Color, c_out: Color) -> Texture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([c_in, c_out])
	var gt := GradientTexture2D.new()
	gt.width = sz
	gt.height = sz
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = grad
	return gt
