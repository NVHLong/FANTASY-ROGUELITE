extends Control

const NAV_BAR_SCRIPT := preload("res://demo_nav/demo_nav_bar.gd")
const HERO_MODAL_SCRIPT := preload("res://combat_ui/hero_card_modal.gd")
const FOIL_SH := preload("res://hero_card/shaders/hero_card_foil.gdshader")
const PEDESTAL_TEX := preload("res://hero_card/assets/ui_hero_card_pedestal_stone_v001.png")

const RARITY_GLOW_SH := preload("res://hero_card/shaders/hero_card_backdrop.gdshader")

const SKIN_CARDS := [
	{
		"preset": "ssr_aurelia", "rarity": "SSR", "title": "AURELIA", "sub": "Astral Vanguard",
		"sprite": "res://hero_card/assets/hero_001_skin_01_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_ssr_gold_obsidian.png",
		"accent": Color("#FFD659"), "bg": Color("#191728"), "bg_bot": Color("#2A2232"),
		"glow": Color("#FFC94D"), "rect": Rect2(275, 250, 530, 728),
	},
	{
		"preset": "sr_veyra", "rarity": "SR", "title": "VEYRA", "sub": "Solstice Oracle",
		"sprite": "res://hero_card/assets/hero_002_skin_01_card_front.png",
		"sprite_fallback": "res://hero_card/assets/hero_002_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_sr_jade_amber.png",
		"accent": Color("#48D9A4"), "bg": Color("#112123"), "bg_bot": Color("#1A2E2B"),
		"glow": Color("#52D6A0"), "rect": Rect2(80, 1028, 434, 596),
	},
	{
		"preset": "r_cael", "rarity": "R", "title": "CAEL", "sub": "Frostcrow Hunter",
		"sprite": "res://hero_card/assets/hero_003_skin_01_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_r_frost_silver.png",
		"accent": Color("#7BC8F5"), "bg": Color("#121E2C"), "bg_bot": Color("#1A2B3D"),
		"glow": Color("#6EC2F2"), "rect": Rect2(566, 1028, 434, 596),
	},
]

const BASE_CARDS := [
	{
		"preset": "base_aurelia", "rarity": "HERO", "title": "AURELIA", "sub": "Sunblade Knight",
		"sprite": "res://hero_card/assets/hero_001_card_front_sprite_v001.png",
		"frame": "res://hero_card/assets/ui_hero_card_frame_hollow_v001.png",
		"accent": Color("#E5C470"), "bg": Color("#16202E"), "bg_bot": Color("#212E3F"),
		"glow": Color("#E8BC5A"), "rect": Rect2(275, 250, 530, 728),
	},
	{
		"preset": "base_veyra", "rarity": "HERO", "title": "VEYRA", "sub": "Starweave Arcanist",
		"sprite": "res://hero_card/assets/hero_002_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_sr_jade_amber.png",
		"accent": Color("#6CB8F2"), "bg": Color("#131C2B"), "bg_bot": Color("#1C283C"),
		"glow": Color("#64B2F0"), "rect": Rect2(80, 1028, 434, 596),
	},
	{
		"preset": "base_cael", "rarity": "HERO", "title": "CAEL", "sub": "Verdant Strider",
		"sprite": "res://hero_card/assets/hero_003_card_front.png",
		"frame": "res://hero_card/assets/frame_rarity_r_frost_silver.png",
		"accent": Color("#78C98A"), "bg": Color("#13221E"), "bg_bot": Color("#1C3028"),
		"glow": Color("#74C886"), "rect": Rect2(566, 1028, 434, 596),
	},
]

var _active_tab := "skins"
var _grid_root: Control
var _btn_skins: Button
var _btn_base: Button
var _modal: Control
var _foil_mats: Array[ShaderMaterial] = []
var _time := 0.0


func _ready() -> void:
	size = Vector2(1080, 1920)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var bg := ColorRect.new()
	bg.color = Color("#101722")
	bg.offset_right = 1080.0
	bg.offset_bottom = 1920.0
	add_child(bg)

	# Filter Tabs: Skin (3) & Hero Gốc (3)
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(210, 118)
	tab_row.size = Vector2(660, 62)
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 20)
	add_child(tab_row)

	_btn_skins = _make_tab_btn("Skin (3)")
	_btn_skins.pressed.connect(func() -> void: _switch_tab("skins"))
	tab_row.add_child(_btn_skins)

	_btn_base = _make_tab_btn("Hero Gốc (3)")
	_btn_base.pressed.connect(func() -> void: _switch_tab("base"))
	tab_row.add_child(_btn_base)

	_grid_root = Control.new()
	_grid_root.offset_right = 1080.0
	_grid_root.offset_bottom = 1920.0
	add_child(_grid_root)

	_modal = HERO_MODAL_SCRIPT.new()
	_modal.name = "HeroCardModal"
	add_child(_modal)

	var nav := NAV_BAR_SCRIPT.new()
	nav.active_tab = "collection"
	add_child(nav)

	_switch_tab("skins")


func _process(delta: float) -> void:
	_time += delta
	for i in range(_foil_mats.size()):
		var mat := _foil_mats[i]
		var sweep := sin(_time * 1.1 + float(i) * 2.1) * 0.85
		mat.set_shader_parameter("tilt", Vector2(sweep, 0.15))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE and _modal.visible:
			_modal.close_modal()


func _switch_tab(tab: String) -> void:
	_active_tab = tab
	_style_tab(_btn_skins, tab == "skins")
	_style_tab(_btn_base, tab == "base")
	_rebuild_cards(SKIN_CARDS if tab == "skins" else BASE_CARDS)


func _rebuild_cards(cards: Array) -> void:
	_foil_mats.clear()
	for child in _grid_root.get_children():
		child.queue_free()

	for idx in range(cards.size()):
		var c: Dictionary = cards[idx]
		var rect: Rect2 = c["rect"]
		var slot := Button.new()
		slot.position = rect.position
		slot.size = rect.size
		slot.flat = true
		slot.focus_mode = Control.FOCUS_NONE
		var preset_name: String = c["preset"]
		slot.pressed.connect(func() -> void: _modal.open_modal(true, preset_name))
		_grid_root.add_child(slot)

		# Subtle golden outer aura behind featured SSR card
		if c["rarity"] == "SSR":
			var outer_glow := ColorRect.new()
			outer_glow.position = Vector2(-58, -58)
			outer_glow.size = rect.size + Vector2(116, 116)
			outer_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			outer_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var og_sh := Shader.new()
			og_sh.code = """shader_type canvas_item;
render_mode blend_add;
void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.1, 0.95);
	float r = length(d);
	float g = exp(-r * r * 5.2) * 0.42;
	COLOR = vec4(vec3(1.0, 0.82, 0.36) * g, clamp(g, 0.0, 0.7));
}
"""
			var og_mat := ShaderMaterial.new()
			og_mat.shader = og_sh
			outer_glow.material = og_mat
			slot.add_child(outer_glow)

		# Clipped inner card window (keeps backdrop, particles, pedestal & hero strictly inside frame)
		var inner_clip := Control.new()
		inner_clip.clip_contents = true
		inner_clip.position = Vector2(rect.size.x * 0.09, rect.size.y * 0.075)
		inner_clip.size = Vector2(rect.size.x * 0.82, rect.size.y * 0.82)
		inner_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(inner_clip)

		# Rarity gradient + radial aura backdrop (prevents flat dark interior)
		var panel := ColorRect.new()
		panel.position = Vector2.ZERO
		panel.size = inner_clip.size
		panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var bg_mat := ShaderMaterial.new()
		bg_mat.shader = RARITY_GLOW_SH
		bg_mat.set_shader_parameter("color_top", c["bg"])
		bg_mat.set_shader_parameter("color_bottom", c["bg_bot"])
		bg_mat.set_shader_parameter("glow_color", c["glow"])
		panel.material = bg_mat
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_clip.add_child(panel)

		# Lightweight drifting additive sparkles (mobile WebGL2 GPU-friendly particle budget)
		var sp := CPUParticles2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = add_mat
		sp.position = inner_clip.size * 0.5
		sp.amount = 8 if idx == 0 else 5
		sp.lifetime = 3.5
		sp.preprocess = float(idx) * 1.1
		sp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		sp.emission_rect_extents = inner_clip.size * 0.36
		sp.gravity = Vector2(0, -10)
		sp.scale_amount_min = 2.0
		sp.scale_amount_max = 4.5
		sp.color = Color(c["accent"].r, c["accent"].g, c["accent"].b, 0.72)
		inner_clip.add_child(sp)

		# Stone pedestal (Nearest — set expand_mode BEFORE texture!)
		var ped := TextureRect.new()
		ped.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ped.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ped.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ped.position = Vector2(inner_clip.size.x * 0.06, inner_clip.size.y * 0.53)
		ped.size = Vector2(inner_clip.size.x * 0.88, inner_clip.size.y * 0.42)
		ped.texture = PEDESTAL_TEX
		ped.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_clip.add_child(ped)

		# Pixel character sprite (strictly NEAREST — set expand_mode BEFORE texture!)
		var hero := TextureRect.new()
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hero.position = Vector2(inner_clip.size.x * 0.08, inner_clip.size.y * 0.14)
		hero.size = Vector2(inner_clip.size.x * 0.84, inner_clip.size.y * 0.58)
		var sp_path: String = c["sprite"]
		if not ResourceLoader.exists(sp_path) and c.has("sprite_fallback"):
			sp_path = c["sprite_fallback"]
		hero.texture = load(sp_path) as Texture2D
		hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_clip.add_child(hero)

		# Rarity hollow frame
		var frame_tex := load(c["frame"]) as Texture2D
		var fr := TextureRect.new()
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fr.size = rect.size
		fr.texture = frame_tex
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(fr)

		# Out-of-phase additive foil sheen (Linear)
		var foil := TextureRect.new()
		foil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		foil.size = rect.size
		foil.texture = frame_tex
		foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fm := ShaderMaterial.new()
		fm.shader = FOIL_SH
		fm.set_shader_parameter("intensity", 0.24 if idx == 0 else 0.14)
		fm.set_shader_parameter("warm_color", c["accent"])
		foil.material = fm
		_foil_mats.append(fm)
		slot.add_child(foil)

		# Compact rarity pill/ribbon badge inset cleanly away from metallic corner borders
		var pill := PanelContainer.new()
		pill.position = Vector2(rect.size.x * 0.145, rect.size.y * 0.095)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color("#121923", 0.90)
		pst.border_color = c["accent"]
		pst.set_border_width_all(2)
		pst.set_corner_radius_all(10)
		pst.content_margin_left = 12
		pst.content_margin_right = 12
		pst.content_margin_top = 3
		pst.content_margin_bottom = 3
		pill.add_theme_stylebox_override("panel", pst)
		slot.add_child(pill)

		var badge := Label.new()
		badge.text = c["rarity"]
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 20 if idx == 0 else 16)
		badge.add_theme_color_override("font_color", c["accent"])
		badge.add_theme_color_override("font_outline_color", Color("#1B1416"))
		badge.add_theme_constant_override("outline_size", 4)
		pill.add_child(badge)

		# Card nameplate vertically centered inside the bottom stone plaque
		var nm := Label.new()
		nm.text = c["title"]
		nm.position = Vector2(rect.size.x * 0.14, rect.size.y * 0.916)
		nm.size = Vector2(rect.size.x * 0.72, rect.size.y * 0.064)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 25 if idx == 0 else 20)
		nm.add_theme_color_override("font_color", Color("#FFF5D6"))
		nm.add_theme_color_override("font_outline_color", Color("#1B1416"))
		nm.add_theme_constant_override("outline_size", 5)
		slot.add_child(nm)


func _make_tab_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(260, 56)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	return b


func _style_tab(b: Button, active: bool) -> void:
	b.add_theme_color_override("font_color", Color("#1B1416") if active else Color("#E8DFC8"))
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#E5C470") if active else Color("#1D2838")
	st.border_color = Color("#FFF0B8") if active else Color("#5C6C80")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
