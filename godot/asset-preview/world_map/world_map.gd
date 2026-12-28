extends Control

const NAV_BAR_SCRIPT := preload("res://demo_nav/demo_nav_bar.gd")
const UI_STYLE := preload("res://ui/demo_ui_style.gd")
const CAMP_FX := preload("res://scripts/vfx/camp_map_fx.gd")
const SFX := preload("res://audio/sfx_player.gd")
const BGM := preload("res://audio/bgm_manager.gd")
const RUN_STATE := preload("res://run_state.gd")
const Profile := preload("res://collection/demo_profile.gd")
const ICON_AUDIO_ON := "res://ui/icons/icon_audio_on.png"
const ICON_AUDIO_OFF := "res://ui/icons/icon_audio_off.png"
const DASH_SH := preload("res://shaders/dashed_path_scroll.gdshader")
const VIGNETTE_SH := preload("res://world_map/map_vignette.gdshader")

const MAP_BG_TEX := preload("res://world_map/assets/world_map_bg_9x16_v003.png")
const MAP_JSON_PATH := "res://world_map/assets/world_map_nodes.json"

const PIN_TEXTURES := {
	"oakhaven_village": preload("res://world_map/assets/pin_oakhaven_village.png"),
	"sporecap_grove": preload("res://world_map/assets/pin_sporecap_grove.png"),
	"ashen_ruins": preload("res://world_map/assets/pin_ashen_ruins.png"),
	"verdant_sanctum": preload("res://world_map/assets/pin_verdant_sanctum.png"),
	"skirmish": preload("res://world_map/assets/pin_skirmish.png"),
	"campfire": preload("res://world_map/assets/pin_campfire.png"),
	"event": preload("res://world_map/assets/pin_event.png"),
}
const PAWN_BASE_TEX := preload("res://world_map/assets/pawn_wood_base.png")
const AURELIA_FRONT_TEX := preload("res://hero_card/assets/hero_001_card_front_sprite_v001.png")

const TEX_PANEL_DARK := preload("res://world_map/assets/nav_inactive.png")
const TEX_RIBBON := preload("res://world_map/assets/landmark_ribbon.png")
const TEX_BTN_BATTLE := preload("res://world_map/assets/btn_battle_red.png")
const TEX_PORTRAIT_FRAME := preload("res://world_map/assets/portrait_frame.png")

const ENEMY_PORTRAITS := {
	"mob_001": preload("res://roster/assets/mob_001_ref1.png"),
	"mob_002": preload("res://roster/assets/mob_002_ref1.png"),
	"mob_003": preload("res://roster/assets/mob_003_ref1.png"),
	"boss_001": preload("res://roster/assets/boss_001_ref1.png"),
}

const MAP_RECT := Rect2(12.0, 12.0, 1056.0, 1896.0)
const MAJOR_PIN_SIZE := 96.0
const MINOR_PIN_SIZE := 48.0 # ~50% of major wax seal diameter for clear readability on parchment
const PAWN_SEAL_OFFSET := Vector2(-68.0, -24.0) # Clear upper-left of wax seal so seal emblem & ribbon stay unobstructed

var _nodes: Array = []
var _route_points := PackedVector2Array()
var _current_node_idx := 0
var _selected_node_idx := -1
var _max_unlocked_route := 0
var _node_buttons: Dictionary = {}
var _map_canvas: Control
var _token: Node2D
var _token_pawn: Node2D
var _ripple_ring: Node2D
var _ripple_t := 0.0
var _clouds: Array[Control] = []
var _tooltip: PanelContainer
var _tooltip_lbl: Label
var _tooltip_tw: Tween
var _preview_card: PanelContainer
var _card_title: Label
var _card_sub: Label
var _portrait_row: HBoxContainer
var _battle_btn: Button
var _audio_btn: Button


func _ready() -> void:
	size = Vector2(1080, 1920)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	BGM.play_track("camp_map")
	_load_map_manifest()
	_compute_campaign_frontier()

	# Commander's dark wooden table backdrop (#151210)
	var table_bg := ColorRect.new()
	table_bg.color = Color("#151210")
	table_bg.offset_right = 1080.0
	table_bg.offset_bottom = 1920.0
	add_child(table_bg)

	# Scrollable map canvas (shifts gently upward when bottom preview card opens so Oakhaven Village stays 100% visible)
	_map_canvas = Control.new()
	_map_canvas.name = "MapCanvas"
	_map_canvas.offset_right = 1080.0
	_map_canvas.offset_bottom = 1920.0
	add_child(_map_canvas)

	# Hand-drawn watercolor parchment map scroll
	var map_rect := TextureRect.new()
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_rect.position = MAP_RECT.position
	map_rect.size = MAP_RECT.size
	map_rect.texture = MAP_BG_TEX
	map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(map_rect)

	_build_mountain_clouds()

	# Split route trail: locked ahead is dimmed dark muted brown; unlocked path scrolls in brick-red ink
	var split_idx := clampi(_max_unlocked_route, 0, maxi(0, _route_points.size() - 1))
	if split_idx < _route_points.size() - 1:
		var locked_pts := PackedVector2Array()
		for k in range(split_idx, _route_points.size()):
			locked_pts.append(_route_points[k])
		var locked_trail := Line2D.new()
		locked_trail.points = locked_pts
		locked_trail.width = 6.0
		locked_trail.default_color = Color("#3F3633", 0.46)
		locked_trail.joint_mode = Line2D.LINE_JOINT_ROUND
		locked_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
		locked_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
		_map_canvas.add_child(locked_trail)

	if split_idx >= 1:
		var unlocked_pts := PackedVector2Array()
		for k in range(0, split_idx + 1):
			unlocked_pts.append(_route_points[k])
		var trail := Line2D.new()
		trail.points = unlocked_pts
		trail.width = 7.0
		trail.default_color = Color("#A8442C", 0.90)
		trail.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		trail.joint_mode = Line2D.LINE_JOINT_ROUND
		trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
		trail.end_cap_mode = Line2D.LINE_CAP_ROUND
		var dash_mat := ShaderMaterial.new()
		dash_mat.shader = DASH_SH
		dash_mat.set_shader_parameter("dash_color", Color("#A8442C", 0.92))
		dash_mat.set_shader_parameter("dash_count", maxf(8.0, 38.0 * float(split_idx) / maxf(1.0, float(_route_points.size() - 1))))
		dash_mat.set_shader_parameter("gap_ratio", 0.44)
		dash_mat.set_shader_parameter("scroll_speed", 0.40)
		dash_mat.set_shader_parameter("glow_strength", 0.14)
		trail.material = dash_mat
		_map_canvas.add_child(trail)

	# Sparse warm golden ambient dust
	var dust := CPUParticles2D.new()
	dust.position = Vector2(540, 960)
	dust.amount = 14
	dust.lifetime = 5.5
	dust.preprocess = 2.5
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(460, 820)
	dust.gravity = Vector2(6, -8)
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.5
	dust.color = Color("#F5D88A", 0.32)
	_map_canvas.add_child(dust)

	# Ink ripple ring under active location (highest unlocked major stage)
	_ripple_ring = Node2D.new()
	_ripple_ring.position = _node_pos(_current_node_idx)
	_ripple_ring.draw.connect(_draw_ripple)
	_map_canvas.add_child(_ripple_ring)

	# Build 6 minor nodes first (below major ribbons) then 4 major wax-seal nodes
	for i in range(_nodes.size()):
		if str(_nodes[i].get("size", "minor")) == "minor":
			_build_minor_pin(i, _nodes[i])
	for i in range(_nodes.size()):
		if str(_nodes[i].get("size", "minor")) == "major":
			_build_major_pin(i, _nodes[i])

	_build_aurelia_token()

	# Warm dark commander-table vignette framing all 4 edges
	var vig := ColorRect.new()
	vig.offset_right = 1080.0
	vig.offset_bottom = 1920.0
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = VIGNETTE_SH
	vmat.set_shader_parameter("vignette_strength", 0.62)
	vig.material = vmat
	add_child(vig)

	_build_coming_soon_tooltip()
	_build_preview_card()

	var nav := NAV_BAR_SCRIPT.new()
	nav.active_tab = "map"
	add_child(nav)

	_audio_btn = Button.new()
	_audio_btn.name = "AudioToggleButton"
	_audio_btn.position = Vector2(996, 14)
	_audio_btn.size = Vector2(56, 56)
	_audio_btn.z_index = 45
	UI_STYLE.apply_round_icon(_audio_btn, 56.0)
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


func _load_map_manifest() -> void:
	_nodes.clear()
	_route_points = PackedVector2Array()
	if not FileAccess.file_exists(MAP_JSON_PATH):
		push_error("Missing world map manifest: " + MAP_JSON_PATH)
		return
	var txt := FileAccess.get_file_as_string(MAP_JSON_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not parsed is Dictionary:
		push_error("Invalid JSON in " + MAP_JSON_PATH)
		return
	var d := parsed as Dictionary
	_nodes = d.get("nodes", [])
	for pt in d.get("route_points", []):
		if pt is Array and pt.size() >= 2:
			_route_points.append(_norm_to_screen(float(pt[0]), float(pt[1])))


func _norm_to_screen(nx: float, ny: float) -> Vector2:
	return MAP_RECT.position + Vector2(nx * MAP_RECT.size.x, ny * MAP_RECT.size.y)


func _node_pos(idx: int) -> Vector2:
	var n: Dictionary = _nodes[idx]
	return _norm_to_screen(float(n.get("x", 0.5)), float(n.get("y", 0.5)))


func _build_mountain_clouds() -> void:
	for cfg in [[Vector2(140, 175), Vector2(360, 52), 10.0], [Vector2(660, 240), Vector2(320, 44), 7.0]]:
		var wisp := ColorRect.new()
		wisp.position = cfg[0]
		wisp.size = cfg[1]
		wisp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wisp.set_meta("speed", cfg[2])
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(2.0, 2.2);
	float m = exp(-dot(d, d) * 2.2);
	COLOR = vec4(0.98, 0.95, 0.88, m * 0.15);
}
"""
		var sm := ShaderMaterial.new()
		sm.shader = sh
		wisp.material = sm
		_map_canvas.add_child(wisp)
		_clouds.append(wisp)


func _compute_campaign_frontier() -> void:
	var prof = Profile.get_profile()
	var unlocked_stage: int = clampi(int(prof.unlocked_stage), 0, Profile.STAGE_ORDER.size() - 1)
	var frontier_id: String = Profile.STAGE_ORDER[unlocked_stage]
	_max_unlocked_route = 0
	_current_node_idx = 0
	for i in range(_nodes.size()):
		if str(_nodes[i].get("id", "")) == frontier_id:
			_max_unlocked_route = int(_nodes[i].get("route_index", 0))
			_current_node_idx = i
			break


func _is_node_unlocked(idx: int) -> bool:
	if idx < 0 or idx >= _nodes.size():
		return false
	var data: Dictionary = _nodes[idx]
	if str(data.get("size", "minor")) == "major":
		var nid: String = str(data.get("id", ""))
		if Profile.STAGE_ORDER.has(nid):
			return Profile.get_profile().is_stage_unlocked(nid) and bool(data.get("demo_playable", true))
		return bool(data.get("demo_playable", true))
	return int(data.get("route_index", 999)) <= _max_unlocked_route


func _make_padlock_badge(pos: Vector2) -> Panel:
	var badge := Panel.new()
	badge.position = pos
	badge.size = Vector2(34, 34)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color("#141F2B", 0.96)
	bst.border_color = Color("#7A6A4E")
	bst.set_border_width_all(2)
	bst.set_corner_radius_all(17)
	badge.add_theme_stylebox_override("panel", bst)
	# Crisp vector padlock shackle + body (WebGL2 safe, zero emoji glyph dependency)
	var shackle := Panel.new()
	shackle.position = Vector2(10, 6)
	shackle.size = Vector2(14, 15)
	shackle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sst := StyleBoxFlat.new()
	sst.bg_color = Color.TRANSPARENT
	sst.border_color = Color("#C8B89A")
	sst.set_border_width_all(2)
	sst.set_corner_radius_all(6)
	shackle.add_theme_stylebox_override("panel", sst)
	badge.add_child(shackle)
	var body := Panel.new()
	body.position = Vector2(7, 14)
	body.size = Vector2(20, 14)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body_st := StyleBoxFlat.new()
	body_st.bg_color = Color("#C8B89A")
	body_st.set_corner_radius_all(3)
	body.add_theme_stylebox_override("panel", body_st)
	badge.add_child(body)
	return badge


func _build_major_pin(idx: int, data: Dictionary) -> void:
	var pos := _node_pos(idx)
	var nid: String = str(data.get("id", ""))
	var is_boss := str(data.get("type", "")) == "boss"
	var unlocked := _is_node_unlocked(idx)
	var pin_tex: Texture2D = PIN_TEXTURES.get(nid, PIN_TEXTURES["oakhaven_village"])
	var sz := MAJOR_PIN_SIZE + (10.0 if is_boss else 0.0)

	var btn := Button.new()
	btn.position = pos - Vector2(sz * 0.5, sz * 0.5)
	btn.size = Vector2(sz, sz)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	btn.pressed.connect(func() -> void: select_node(idx))
	_map_canvas.add_child(btn)
	_node_buttons[idx] = btn

	var sh := Node2D.new()
	sh.position = Vector2(sz * 0.5, sz * 0.5)
	sh.draw.connect(func() -> void:
		sh.draw_circle(Vector2(3, 6), sz * 0.45, Color(0.08, 0.05, 0.03, 0.36 if unlocked else 0.22))
	)
	btn.add_child(sh)

	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.size = Vector2(sz, sz)
	icon.texture = pin_tex
	icon.modulate = Color.WHITE if unlocked else Color(0.36, 0.36, 0.40, 0.86)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)

	if not unlocked:
		btn.add_child(_make_padlock_badge(Vector2(sz - 30.0, sz - 32.0)))

	# Slim landmark tag: full brightness when unlocked, darkened slate when not yet reached
	var rib_w := 268.0 if is_boss else 224.0
	var rib := PanelContainer.new()
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rib.position = pos + Vector2(-rib_w * 0.5, sz * 0.5 + 4.0)
	rib.custom_minimum_size = Vector2(rib_w, 34.0)
	var rst := StyleBoxFlat.new()
	if unlocked:
		rst.bg_color = Color("#8E2E26", 0.92) if is_boss else Color("#1C2938", 0.90)
		rst.border_color = Color("#D9B25F")
	else:
		rst.bg_color = Color("#151920", 0.86)
		rst.border_color = Color("#5A5346")
	rst.set_border_width_all(2)
	rst.set_corner_radius_all(8)
	rst.content_margin_left = 12.0
	rst.content_margin_right = 12.0
	rst.content_margin_top = 3.0
	rst.content_margin_bottom = 3.0
	rib.add_theme_stylebox_override("panel", rst)
	_map_canvas.add_child(rib)

	var lbl := Label.new()
	lbl.text = str(data.get("title", nid))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18 if is_boss else 17)
	lbl.add_theme_color_override("font_color", Color("#F4E6C8") if unlocked else Color("#8A8378"))
	rib.add_child(lbl)


func _build_minor_pin(idx: int, data: Dictionary) -> void:
	var pos := _node_pos(idx)
	var icon_key: String = str(data.get("icon", "skirmish"))
	var pin_tex: Texture2D = PIN_TEXTURES.get(icon_key, PIN_TEXTURES["skirmish"])
	var unlocked := _is_node_unlocked(idx)

	var btn := Button.new()
	btn.position = pos - Vector2(28, 28)
	btn.size = Vector2(56, 56) # >= 48 px touch target
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	btn.pressed.connect(func() -> void: select_node(idx))
	_map_canvas.add_child(btn)
	_node_buttons[idx] = btn

	var rim := Node2D.new()
	rim.position = Vector2(28, 28)
	rim.draw.connect(func() -> void:
		rim.draw_circle(Vector2(1.5, 3.0), MINOR_PIN_SIZE * 0.50, Color(0.08, 0.05, 0.03, 0.34 if unlocked else 0.22))
		rim.draw_circle(Vector2.ZERO, MINOR_PIN_SIZE * 0.50 + 2.0, Color("#F6E7C1", 0.90) if unlocked else Color("#4E4742", 0.65))
	)
	btn.add_child(rim)

	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.position = Vector2(4, 4)
	icon.size = Vector2(MINOR_PIN_SIZE, MINOR_PIN_SIZE)
	icon.texture = pin_tex
	icon.modulate = Color(1.14, 1.10, 1.04, 1.0) if unlocked else Color(0.38, 0.38, 0.42, 0.78)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)


func _build_aurelia_token() -> void:
	_token = Node2D.new()
	_token.name = "AureliaPawn"
	_token.position = _node_pos(_current_node_idx) + PAWN_SEAL_OFFSET
	_token.z_index = 12
	_map_canvas.add_child(_token)

	# Soft paper cast shadow beneath the wooden miniature base
	var sh := Node2D.new()
	sh.draw.connect(func() -> void:
		var pts := PackedVector2Array()
		for k in range(28):
			var a := TAU * float(k) / 28.0
			pts.append(Vector2(cos(a) * 42.0 + 4.0, sin(a) * 20.0 + 10.0))
		sh.draw_colored_polygon(pts, Color(0.08, 0.05, 0.03, 0.36))
	)
	_token.add_child(sh)

	# Carved wooden & brass pawn disc from pins sheet
	var base := Sprite2D.new()
	base.texture = PAWN_BASE_TEX
	base.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	base.scale = Vector2(0.21, 0.21)
	base.position = Vector2(0, 4)
	_token.add_child(base)

	# Pixel Aurelia Base front sprite standing on the wood disc (strictly NEAREST!)
	_token_pawn = Node2D.new()
	_token.add_child(_token_pawn)
	var sp := Sprite2D.new()
	sp.texture = AURELIA_FRONT_TEX
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.scale = Vector2(0.18, 0.18)
	sp.offset = Vector2(0, -AURELIA_FRONT_TEX.get_height() * 0.47)
	_token_pawn.add_child(sp)
	CAMP_FX.bob_marker(_token_pawn, 3.5, 1.8)


func _build_coming_soon_tooltip() -> void:
	_tooltip = PanelContainer.new()
	_tooltip.visible = false
	_tooltip.z_index = 30
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1B1410", 0.94)
	st.border_color = Color("#D4A44C")
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	_tooltip.add_theme_stylebox_override("panel", st)
	_tooltip_lbl = Label.new()
	_tooltip_lbl.text = "Coming Soon"
	_tooltip_lbl.add_theme_font_size_override("font_size", 18)
	_tooltip_lbl.add_theme_color_override("font_color", Color("#FFE08A"))
	_tooltip.add_child(_tooltip_lbl)
	_map_canvas.add_child(_tooltip)


func _show_minor_tooltip(pos: Vector2, msg: String = "Coming Soon") -> void:
	if _tooltip_lbl:
		_tooltip_lbl.text = msg
	_tooltip.reset_size()
	var tw_w := maxf(148.0, _tooltip.size.x)
	_tooltip.position = Vector2(clampf(pos.x - tw_w * 0.5, 24.0, 1056.0 - tw_w), pos.y - 84.0)
	_tooltip.visible = true
	_tooltip.modulate.a = 1.0
	if _tooltip_tw and _tooltip_tw.is_valid():
		_tooltip_tw.kill()
	_tooltip_tw = create_tween()
	_tooltip_tw.tween_interval(1.45)
	_tooltip_tw.tween_property(_tooltip, "modulate:a", 0.0, 0.30)
	_tooltip_tw.tween_callback(func() -> void: _tooltip.visible = false)


func _build_preview_card() -> void:
	# Compact slim semi-transparent parchment bottom strip locked to #E6D5B4 (0.90), border #D9B25F, text #261B1A
	_preview_card = PanelContainer.new()
	_preview_card.name = "RegionPreviewCard"
	_preview_card.position = Vector2(44, 1940)
	_preview_card.size = Vector2(992, 194)
	_preview_card.z_index = 25
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color("#E6D5B4", 0.90)
	pst.border_color = Color("#D9B25F")
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(14)
	pst.content_margin_left = 24.0
	pst.content_margin_right = 24.0
	pst.content_margin_top = 14.0
	pst.content_margin_bottom = 14.0
	_preview_card.add_theme_stylebox_override("panel", pst)
	add_child(_preview_card)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 22)
	_preview_card.add_child(hbox)

	# Left column: 2 enemy portraits inside hollow gold portrait_frame
	_portrait_row = HBoxContainer.new()
	_portrait_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_portrait_row.add_theme_constant_override("separation", 14)
	hbox.add_child(_portrait_row)

	# Right column: Region title, subtitle & octagonal red BATTLE button
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	hbox.add_child(vbox)

	_card_title = Label.new()
	_card_title.add_theme_font_size_override("font_size", 30)
	_card_title.add_theme_color_override("font_color", Color("#261B1A"))
	vbox.add_child(_card_title)

	_card_sub = Label.new()
	_card_sub.add_theme_font_size_override("font_size", 20)
	_card_sub.add_theme_color_override("font_color", Color("#4A3628"))
	vbox.add_child(_card_sub)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(156, 66)
	UI_STYLE.apply_secondary_navy(close_btn, 21, false, false)
	close_btn.pressed.connect(_hide_preview_card)
	btn_row.add_child(close_btn)

	_battle_btn = Button.new()
	_battle_btn.text = "BATTLE"
	_battle_btn.custom_minimum_size = Vector2(280, 66)
	_battle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI_STYLE.apply_primary_crimson(_battle_btn, 25, true)
	_battle_btn.pressed.connect(_on_enter_battle_pressed)
	btn_row.add_child(_battle_btn)


func _rebuild_portraits(enemy_ids: Array) -> void:
	for c in _portrait_row.get_children():
		c.queue_free()
	var list := enemy_ids if not enemy_ids.is_empty() else ["mob_001", "mob_002"]
	for i in range(mini(2, list.size())):
		var eid: String = str(list[i])
		var box := Control.new()
		box.custom_minimum_size = Vector2(138, 138)
		_portrait_row.add_child(box)

		var bg := ColorRect.new()
		bg.color = Color("#1B1615")
		bg.position = Vector2(14, 14)
		bg.size = Vector2(110, 110)
		box.add_child(bg)

		if ENEMY_PORTRAITS.has(eid):
			var sp := TextureRect.new()
			sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.position = Vector2(18, 16)
			sp.size = Vector2(102, 102)
			sp.texture = ENEMY_PORTRAITS[eid]
			box.add_child(sp)

		var fr := TextureRect.new()
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fr.size = Vector2(138, 138)
		fr.texture = TEX_PORTRAIT_FRAME
		box.add_child(fr)


func _process(delta: float) -> void:
	_ripple_t = fmod(_ripple_t + delta * 0.75, 1.0)
	if _ripple_ring:
		_ripple_ring.queue_redraw()
	for w in _clouds:
		w.position.x += float(w.get_meta("speed", 10.0)) * delta
		if w.position.x > 1120.0:
			w.position.x = -w.size.x


func _draw_ripple() -> void:
	var rad := 32.0 + _ripple_t * 42.0
	var a := (1.0 - _ripple_t) * 0.55
	_ripple_ring.draw_arc(Vector2.ZERO, rad, 0.0, TAU, 32, Color("#A8442C", a), 3.0, true)


func select_node_by_id(node_id: String, instant: bool = false) -> void:
	for i in range(_nodes.size()):
		if str(_nodes[i].get("id", "")) == node_id:
			select_node(i, instant)
			return


func select_node(idx: int, instant: bool = false) -> void:
	if idx < 0 or idx >= _nodes.size():
		return
	# Strictly block moving the player pawn to unreached/locked stages!
	if not _is_node_unlocked(idx):
		var dest_locked := _node_pos(idx)
		SFX.play("ko_drop", -10.0)
		_show_minor_tooltip(dest_locked, "Locked · Clear previous stage")
		if _node_buttons.has(idx):
			var btn: Control = _node_buttons[idx]
			var bx := btn.position.x
			var stw := create_tween()
			stw.tween_property(btn, "position:x", bx - 6.0, 0.04)
			stw.tween_property(btn, "position:x", bx + 6.0, 0.05)
			stw.tween_property(btn, "position:x", bx - 3.0, 0.04)
			stw.tween_property(btn, "position:x", bx, 0.04)
		return
	var start_r := int(_nodes[_current_node_idx].get("route_index", 0))
	var end_r := int(_nodes[idx].get("route_index", 0))
	var pts := PackedVector2Array()
	if not _route_points.is_empty():
		var s := clampi(start_r, 0, _route_points.size() - 1)
		var e := clampi(end_r, 0, _route_points.size() - 1)
		if s <= e:
			for k in range(s, e + 1):
				pts.append(_route_points[k])
		else:
			for k in range(s, e - 1, -1):
				pts.append(_route_points[k])
	_current_node_idx = idx
	_selected_node_idx = idx
	var dest := _node_pos(idx)
	_ripple_ring.position = dest
	var data: Dictionary = _nodes[idx]
	var is_minor := str(data.get("size", "minor")) == "minor"
	var pawn_dest := dest + (Vector2(0, -14) if is_minor else PAWN_SEAL_OFFSET)
	if not pts.is_empty():
		pts.append(pawn_dest)

	var on_arrive := func() -> void:
		if is_minor:
			_hide_preview_card()
			_show_minor_tooltip(dest)
		else:
			_tooltip.visible = false
			_show_preview_card(data, instant)

	if instant:
		_token.position = pawn_dest
		on_arrive.call()
	else:
		SFX.play("map_pin_step")
		CAMP_FX.move_token_along_path(_token, pts, 0.60, on_arrive)


func _show_preview_card(data: Dictionary, instant: bool = false) -> void:
	_card_title.text = str(data.get("title", ""))
	_card_sub.text = str(data.get("subtitle", ""))
	_rebuild_portraits(data.get("enemies", []))
	var playable := bool(data.get("demo_playable", true))
	_battle_btn.disabled = not playable
	_battle_btn.text = "BATTLE" if playable else "COMING SOON"
	if playable:
		UI_STYLE.apply_primary_crimson(_battle_btn, 25, true)
	else:
		UI_STYLE.apply_secondary_navy(_battle_btn, 22, false, false)
	# Gently lift map canvas (-150 px) so Oakhaven Village wax seal & label stay 100% unobstructed above card and card clears footer!
	if instant:
		_preview_card.position.y = 1668.0
		_map_canvas.position.y = -150.0
	else:
		var tw := create_tween()
		tw.tween_property(_preview_card, "position:y", 1668.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_map_canvas, "position:y", -150.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _hide_preview_card() -> void:
	var tw := create_tween()
	tw.tween_property(_preview_card, "position:y", 1940.0, 0.20).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(_map_canvas, "position:y", 0.0, 0.20).set_trans(Tween.TRANS_CUBIC)


func _on_enter_battle_pressed() -> void:
	if _selected_node_idx < 0:
		return
	var data: Dictionary = _nodes[_selected_node_idx]
	if not bool(data.get("demo_playable", true)):
		return
	SFX.play("ui_click")
	RUN_STATE.set_encounter(
		get_tree(),
		str(data.get("id", "oakhaven_village")),
		str(data.get("battle_backdrop", "oakhaven_village")),
		str(data.get("encounter_internal", "3v3")),
		str(data.get("ambient_fx", "day_pollen"))
	)
	get_tree().change_scene_to_file("res://ShowcaseStage.tscn")
