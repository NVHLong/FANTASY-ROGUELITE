extends Control

const SHOW_TITLE_ON_HOME := true
const GAME_TITLE := "VERDANT OATH"

const SOC_THEME := preload("res://ui/soc_ui_theme.gd")
const SFX := preload("res://audio/sfx_player.gd")
const BGM := preload("res://audio/bgm_manager.gd")

const BG_TEX := "res://home_camp/assets/home_camp_bg_9x16.png"
const CAMPFIRE_STRIP := "res://home_camp/assets/campfire_loop_strip.png"
const EMBLEM_OPT3 := "res://ui/logo/ff_logo_emblem_opt3.png"
const EMBLEM_FALLBACK := "res://ui/logo/ff_logo_emblem.png"
const ICON_AUDIO_ON := "res://ui/icons/icon_audio_on.png"
const ICON_AUDIO_OFF := "res://ui/icons/icon_audio_off.png"

# Exact coordinate conversion from Codex 945x1680 background -> 1080x1920 viewport (scale = 1080/945 = 1.142857)
const BG_TO_VP := 1080.0 / 945.0
const CAMPFIRE_POS := Vector2(472.0 * BG_TO_VP, 1188.0 * BG_TO_VP)

var _fire_glow: Sprite2D
var _fire_glow_inner: Sprite2D
var _fire_ground_glow: Sprite2D
var _audio_btn: Button
var _time := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	BGM.play_track("camp_map")
	_build_background()
	if SHOW_TITLE_ON_HOME:
		_build_minimal_title()
	_build_campfire_ground_light()
	_build_sitting_heroes()
	_build_campfire()
	_build_top_audio_toggle()
	_build_minimal_bottom_nav()


func _process(delta: float) -> void:
	_time += delta
	var pulse := 0.88 + 0.08 * sin(_time * 6.8) + 0.04 * sin(_time * 15.1)
	if _fire_glow:
		_fire_glow.modulate.a = 0.54 * pulse
		_fire_glow.scale = Vector2.ONE * (1.0 + 0.04 * sin(_time * 8.2))
	if _fire_glow_inner:
		_fire_glow_inner.modulate.a = 0.46 * (0.90 + 0.10 * sin(_time * 9.7 + 1.1))
	if _fire_ground_glow:
		_fire_ground_glow.modulate.a = 0.48 * pulse
		_fire_ground_glow.scale = Vector2(2.6, 1.05) * (1.0 + 0.03 * sin(_time * 7.4))


func _build_background() -> void:
	if not ResourceLoader.exists(BG_TEX):
		return
	var bg := TextureRect.new()
	bg.texture = load(BG_TEX) as Texture2D
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


func _build_minimal_title() -> void:
	var root := Control.new()
	root.name = "MinimalTitleRoot"
	root.position = Vector2(0, 42)
	root.size = Vector2(1080, 460)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Option 3 emblem (LINEAR, ~1.2x wider than title text)
	var emb_path := EMBLEM_OPT3 if ResourceLoader.exists(EMBLEM_OPT3) else EMBLEM_FALLBACK
	if ResourceLoader.exists(emb_path):
		var emb := TextureRect.new()
		emb.texture = load(emb_path) as Texture2D
		emb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emb.position = Vector2(170, 0)
		emb.size = Vector2(740, 440)
		emb.modulate = Color(1.0, 1.0, 1.0, 0.94)
		emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(emb)

	# Uniform uppercase serif "VERDANT OATH" overlapping ~58-68% of emblem height (y ~ 260..326)
	var title := Label.new()
	title.text = GAME_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.position = Vector2(120, 248)
	title.size = Vector2(840, 72)
	SOC_THEME.apply_font(title, 56)
	title.add_theme_color_override("font_color", Color("#F4E6C8"))
	title.add_theme_color_override("font_outline_color", Color("#261B1A"))
	title.add_theme_constant_override("outline_size", 3)
	title.add_theme_color_override("font_shadow_color", Color("#141F2B", 0.85))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 5)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)

	# Thin antique-gold underline right beneath title inside the ~68% band
	var rule := ColorRect.new()
	rule.position = Vector2(280, 322)
	rule.size = Vector2(520, 2)
	rule.color = Color("#D9B25F", 0.82)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rule)


func _build_campfire_ground_light() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fire_ground_glow = Sprite2D.new()
	_fire_ground_glow.name = "CampfireGroundLight"
	_fire_ground_glow.texture = _make_radial_glow_tex(256, Color(1.0, 0.56, 0.16, 0.85), Color(1.0, 0.36, 0.05, 0.0))
	_fire_ground_glow.material = add_mat
	_fire_ground_glow.position = CAMPFIRE_POS + Vector2(0.0, 10.0)
	_fire_ground_glow.scale = Vector2(2.6, 1.05)
	_fire_ground_glow.z_index = 4
	add_child(_fire_ground_glow)


const Profile = preload("res://collection/demo_profile.gd")

func _build_sitting_heroes() -> void:
	var camp_layer := Node2D.new()
	camp_layer.name = "SittingHeroes"
	camp_layer.z_index = 8
	add_child(camp_layer)

	# Specs from home_camp_minimal_status.json (4x1 strip, 512x576 cell, 7 fps, seat_local_px=[256,568])
	var specs := [
		{
			"name": "Aurelia",
			"strip": "res://home_camp/assets/hero_001_sit_fire_v002.png",
			"pos": Vector2(197.0 * BG_TO_VP, 1192.0 * BG_TO_VP),
			"seq": [0, 1, 2, 1, 0, 1, 2, 1, 0, 1, 2, 1, 3, 1, 2, 1],
			"shadow_off": Vector2(-38.0, -4.0),
		},
		{
			"name": "Veyra",
			"strip": "res://home_camp/assets/hero_002_sit_fire_v002.png",
			"pos": Vector2(472.0 * BG_TO_VP, 1080.0 * BG_TO_VP),
			"seq": [1, 2, 3, 0, 1, 2, 3, 0, 1, 2, 3, 0, 1, 2, 3, 0],
			"shadow_off": Vector2(0.0, -24.0),
		},
		{
			"name": "Cael",
			"strip": "res://home_camp/assets/hero_003_sit_fire_v002.png",
			"pos": Vector2(747.0 * BG_TO_VP, 1192.0 * BG_TO_VP),
			"seq": [2, 1, 0, 1, 2, 1, 3, 1, 2, 1, 0, 1, 2, 1, 0, 1],
			"shadow_off": Vector2(38.0, -4.0),
		},
	]

	var shadow_tex := _make_oval_shadow_tex()
	# Scale 512x576 cell to ~292x329 px on 1080x1920 (matching preview_cell_px 256x288 * BG_TO_VP)
	var cell_scale := (256.0 * BG_TO_VP) / 512.0

	for i in specs.size():
		var s: Dictionary = specs[i]
		if not ResourceLoader.exists(s["strip"]):
			continue
		var tex := load(s["strip"]) as Texture2D
		var cw := int(tex.get_width() / 4.0)
		var ch := tex.get_height()
		var seat: Vector2 = s["pos"]

		# Cast shadow pushed away from campfire + tight contact shadow beneath seated rock/boots
		var cast_sh := Sprite2D.new()
		cast_sh.texture = shadow_tex
		cast_sh.position = seat + (s["shadow_off"] as Vector2)
		cast_sh.scale = Vector2(2.05, 0.48)
		cast_sh.modulate = Color("#070912", 0.45)
		camp_layer.add_child(cast_sh)

		var contact_sh := Sprite2D.new()
		contact_sh.texture = shadow_tex
		contact_sh.position = seat + Vector2(0.0, 2.0)
		contact_sh.scale = Vector2(1.55, 0.38)
		contact_sh.modulate = Color("#0D1019", 0.56)
		camp_layer.add_child(contact_sh)

		var frames := SpriteFrames.new()
		frames.add_animation("sit_idle")
		frames.set_animation_loop("sit_idle", true)
		frames.set_animation_speed("sit_idle", 7.0)
		for f_idx in (s["seq"] as Array):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(int(f_idx) * cw, 0, cw, ch)
			frames.add_frame("sit_idle", at)

		var anim := AnimatedSprite2D.new()
		anim.name = s["name"]
		if Profile.get_profile().selected(i) == Profile.ALT[i]:
			var skin := load("res://roster/defs/hero_%03d_skin_01.tres" % (i+1))
			anim.modulate = skin.get("tint")
		var tap := Button.new()
		tap.flat = true
		tap.focus_mode = Control.FOCUS_NONE
		tap.position = seat - Vector2(120,270)
		tap.size = Vector2(240,265)
		tap.pressed.connect(_inspect_hero.bind(i))
		camp_layer.add_child(tap)
		anim.sprite_frames = frames
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anim.position = seat
		anim.scale = Vector2(cell_scale, cell_scale)
		# seat_local_px = [256, 568] inside 512x576 cell -> center is (256, 288) -> offset.y = -(568 - 288) = -280
		anim.offset = Vector2(0.0, -280.0)
		anim.play("sit_idle")
		camp_layer.add_child(anim)


func _build_campfire() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var fire_layer := Node2D.new()
	fire_layer.name = "CampfireLayer"
	fire_layer.position = CAMPFIRE_POS
	fire_layer.z_index = 12
	add_child(fire_layer)

	_fire_glow = Sprite2D.new()
	_fire_glow.texture = _make_radial_glow_tex(380, Color(1.0, 0.48, 0.14, 0.72), Color(1.0, 0.35, 0.05, 0.0))
	_fire_glow.material = add_mat
	_fire_glow.position = Vector2(0, -18)
	fire_layer.add_child(_fire_glow)

	_fire_glow_inner = Sprite2D.new()
	_fire_glow_inner.texture = _make_radial_glow_tex(190, Color(1.0, 0.84, 0.38, 0.65), Color(1.0, 0.52, 0.10, 0.0))
	_fire_glow_inner.material = add_mat
	_fire_glow_inner.position = Vector2(0, -24)
	fire_layer.add_child(_fire_glow_inner)

	if ResourceLoader.exists(CAMPFIRE_STRIP):
		var strip := load(CAMPFIRE_STRIP) as Texture2D
		var fw := int(strip.get_width() / 4.0)
		var fh := strip.get_height()
		var frames := SpriteFrames.new()
		frames.add_animation("burn")
		frames.set_animation_loop("burn", true)
		frames.set_animation_speed("burn", 7.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = strip
			at.region = Rect2(i * fw, 0, fw, fh)
			frames.add_frame("burn", at)
		var anim := AnimatedSprite2D.new()
		anim.name = "CampfireSprite"
		anim.sprite_frames = frames
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anim.scale = Vector2(3.5, 3.5)
		anim.offset = Vector2(0, -fh * 0.40)
		anim.play("burn")
		fire_layer.add_child(anim)

	var embers := CPUParticles2D.new()
	embers.position = Vector2(0, -34)
	embers.amount = 28
	embers.lifetime = 2.8
	embers.preprocess = 1.5
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(48, 10)
	embers.direction = Vector2(0.08, -1.0)
	embers.spread = 24.0
	embers.gravity = Vector2(5.0, -18.0)
	embers.initial_velocity_min = 24.0
	embers.initial_velocity_max = 60.0
	embers.scale_amount_min = 3.5
	embers.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([
		Color("#FFE98A", 0.0),
		Color("#FFBC4A", 0.95),
		Color("#FF6828", 0.72),
		Color("#B83214", 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.68, 1.0])
	embers.color_ramp = ramp
	fire_layer.add_child(embers)


func _build_top_audio_toggle() -> void:
	_audio_btn = Button.new()
	_audio_btn.name = "AudioToggleButton"
	_audio_btn.position = Vector2(1002, 24)
	_audio_btn.size = Vector2(56, 56)
	_audio_btn.z_index = 35
	_audio_btn.focus_mode = Control.FOCUS_NONE
	_audio_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_audio_btn.expand_icon = true
	var st := SOC_THEME.make_glass_panel(28, 2)
	_audio_btn.add_theme_stylebox_override("normal", st)
	_audio_btn.add_theme_stylebox_override("hover", st)
	_audio_btn.add_theme_stylebox_override("pressed", st)
	_audio_btn.pressed.connect(func() -> void:
		SFX.toggle_muted()
		_sync_audio_btn()
		SFX.play("ui_click")
	)
	add_child(_audio_btn)
	_sync_audio_btn()


func _sync_audio_btn() -> void:
	if not _audio_btn:
		return
	var p := ICON_AUDIO_OFF if SFX.is_muted() else ICON_AUDIO_ON
	if ResourceLoader.exists(p):
		_audio_btn.icon = load(p) as Texture2D


func _build_minimal_bottom_nav() -> void:
	# Minimal, responsive 3-button bottom navigation (>= 64 px tall): Map | Collection | Gacha
	var row := HBoxContainer.new()
	row.name = "MinimalNavRow"
	row.position = Vector2(90, 1774)
	row.size = Vector2(900, 74)
	row.z_index = 30
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	add_child(row)

	var entries := [
		["Map", "res://WorldMap.tscn", true],
		["Collection", "res://SkinCollection.tscn", false],
		["Gacha", "res://GachaShowcase.tscn", false],
	]
	for item in entries:
		var lbl: String = item[0]
		var target: String = item[1]
		var is_primary: bool = item[2]
		var btn := Button.new()
		btn.text = lbl
		btn.custom_minimum_size = Vector2(276, 72)
		btn.focus_mode = Control.FOCUS_NONE
		SOC_THEME.apply_font(btn, 28)
		btn.add_theme_color_override("font_color", SOC_THEME.CREAM_TEXT)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#8E2E26", 0.92) if is_primary else Color("#141F2B", 0.86)
		st.border_color = Color("#D9B25F", 0.90)
		st.set_border_width_all(2)
		st.set_corner_radius_all(12)
		var st_h := st.duplicate() as StyleBoxFlat
		st_h.bg_color = Color("#A83A30", 0.96) if is_primary else Color("#223447", 0.92)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st_h)
		btn.add_theme_stylebox_override("pressed", st_h)
		btn.pressed.connect(func() -> void:
			SFX.play("ui_click")
			get_tree().change_scene_to_file(target)
		)
		row.add_child(btn)


func _make_oval_shadow_tex() -> Texture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.36), Color(0, 0, 0, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new()
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = grad
	return gt


func _make_radial_glow_tex(sz: int, c_in: Color, c_out: Color) -> Texture2D:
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

func _inspect_hero(i: int) -> void:
	var modal = get_node_or_null("CampHeroCard")
	if modal == null:
		modal = preload("res://combat_ui/hero_card_modal.gd").new()
		modal.name = "CampHeroCard"
		add_child(modal)
	modal.open_modal(true,Profile.get_profile().selected(i))
