extends Control
## Startup bilingual (VI + EN) Asset Showcase splash screen.
## Appears once on app launch; tapping Continue unlocks WebGL2 audio cleanly and transitions to HomeCamp.

const UI_STYLE := preload("res://ui/demo_ui_style.gd")
const SOC_THEME := preload("res://ui/soc_ui_theme.gd")
const SFX := preload("res://audio/sfx_player.gd")
const BGM := preload("res://audio/bgm_manager.gd")

const VI_FONT := preload("res://ui/fonts/BeVietnamPro-Regular.ttf")
const EMBLEM_OPT3 := "res://ui/logo/ff_logo_emblem_opt3.png"
const HOME_SCENE := "res://home_camp/HomeCamp.tscn"

const NOTICE_VI := "Đây là một sản phẩm trình diễn Asset,\nkhông phải gameplay hay giao diện (UI) chính thức."
const NOTICE_EN := "This is an Asset Showcase build —\nnot the official gameplay or final UI."

var _transitioning := false
var _fade_rect: ColorRect
var _continue_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	_build_center_notice()
	_build_fade_overlay()


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			_proceed_to_camp()


func _build_backdrop() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0D151F")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Subtle radial warm navy-gold vignette center glow
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("#223244", 0.72), Color("#141F2B", 0.35), Color("#0B1119", 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var gt := GradientTexture2D.new()
	gt.width = 256
	gt.height = 256
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.42)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = grad

	var glow := TextureRect.new()
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.texture = gt
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	# Soft floating antique-gold ambient dust
	var dust := CPUParticles2D.new()
	dust.position = Vector2(540.0, 960.0)
	dust.amount = 30
	dust.lifetime = 5.5
	dust.preprocess = 3.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(480.0, 780.0)
	dust.direction = Vector2(0.0, -1.0)
	dust.gravity = Vector2(2.0, -6.0)
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 18.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.2
	dust.color = Color("#D9B25F", 0.38)
	add_child(dust)

	# Thin decorative antique-gold inner page frame
	var frame := Panel.new()
	frame.position = Vector2(28.0, 28.0)
	frame.size = Vector2(1024.0, 1844.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color.TRANSPARENT
	fst.border_color = Color("#D9B25F", 0.32)
	fst.set_border_width_all(2)
	fst.set_corner_radius_all(18)
	frame.add_theme_stylebox_override("panel", fst)
	add_child(frame)


func _build_center_notice() -> void:
	# Top logo crest + VERDANT OATH title
	if ResourceLoader.exists(EMBLEM_OPT3):
		var emb := TextureRect.new()
		emb.texture = load(EMBLEM_OPT3) as Texture2D
		emb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emb.position = Vector2(200.0, 170.0)
		emb.size = Vector2(680.0, 400.0)
		emb.modulate = Color(1.0, 1.0, 1.0, 0.94)
		emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(emb)

	var game_title := Label.new()
	game_title.text = "VERDANT OATH"
	game_title.position = Vector2(120.0, 392.0)
	game_title.size = Vector2(840.0, 76.0)
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SOC_THEME.apply_font(game_title, 54)
	game_title.add_theme_color_override("font_color", UI_STYLE.IVORY)
	game_title.add_theme_color_override("font_outline_color", Color("#141F2B"))
	game_title.add_theme_constant_override("outline_size", 4)
	game_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(game_title)

	var title_rule := ColorRect.new()
	title_rule.position = Vector2(300.0, 470.0)
	title_rule.size = Vector2(480.0, 2.0)
	title_rule.color = Color("#D9B25F", 0.78)
	title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_rule)

	# Notice Card matching Collection / Victory-Defeat modal language
	var card := PanelContainer.new()
	card.name = "SplashNoticeCard"
	card.position = Vector2(90.0, 620.0)
	card.size = Vector2(900.0, 560.0)
	card.add_theme_stylebox_override("panel", UI_STYLE.make_modal_panel_style(UI_STYLE.GOLD))
	add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 26)
	card.add_child(vb)

	var header := Label.new()
	header.text = "ASSET SHOWCASE · THÔNG BÁO"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_override("font", VI_FONT)
	header.add_theme_font_size_override("font_size", 24)
	header.add_theme_color_override("font_color", UI_STYLE.GOLD)
	vb.add_child(header)

	var top_div := ColorRect.new()
	top_div.custom_minimum_size = Vector2(0, 2)
	top_div.color = Color("#D9B25F", 0.55)
	vb.add_child(top_div)

	var lbl_vi := Label.new()
	lbl_vi.name = "NoticeVI"
	lbl_vi.text = NOTICE_VI
	lbl_vi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_vi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_vi.add_theme_font_override("font", VI_FONT)
	lbl_vi.add_theme_font_size_override("font_size", 29)
	lbl_vi.add_theme_constant_override("line_spacing", 8)
	lbl_vi.add_theme_color_override("font_color", UI_STYLE.IVORY)
	vb.add_child(lbl_vi)

	var mid_div := ColorRect.new()
	mid_div.custom_minimum_size = Vector2(0, 1)
	mid_div.color = Color("#D9B25F", 0.30)
	vb.add_child(mid_div)

	var lbl_en := Label.new()
	lbl_en.name = "NoticeEN"
	lbl_en.text = NOTICE_EN
	lbl_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_en.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_en.add_theme_font_override("font", VI_FONT)
	lbl_en.add_theme_font_size_override("font_size", 25)
	lbl_en.add_theme_constant_override("line_spacing", 6)
	lbl_en.add_theme_color_override("font_color", Color("#D8C7A6"))
	vb.add_child(lbl_en)

	# Unified Collection-style Primary Crimson CTA button (unlocks WebGL2 audio & enters HomeCamp)
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.text = "TIẾP TỤC  ·  CONTINUE"
	_continue_btn.position = Vector2(270.0, 1270.0)
	_continue_btn.size = Vector2(540.0, 92.0)
	UI_STYLE.apply_primary_crimson(_continue_btn, 26, true)
	_continue_btn.add_theme_font_override("font", VI_FONT)
	_continue_btn.pressed.connect(_proceed_to_camp)
	add_child(_continue_btn)

	# Subtle fade-in of card & button on launch
	card.modulate.a = 0.0
	_continue_btn.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_continue_btn, "modulate:a", 1.0, 0.35).set_delay(0.12).set_trans(Tween.TRANS_SINE)


func _build_fade_overlay() -> void:
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color("#0B1119", 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.z_index = 40
	add_child(_fade_rect)


func _proceed_to_camp() -> void:
	if _transitioning:
		return
	_transitioning = true
	if _continue_btn:
		_continue_btn.disabled = true
	SFX.unlock()
	SFX.play("ui_click")
	BGM.play_track("camp_map")
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(HOME_SCENE)
	)
