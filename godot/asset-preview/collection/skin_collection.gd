extends Control

const Profile = preload("res://collection/demo_profile.gd")
const Card = preload("res://hero_card/hero_card_parallax.gd")
const CARD_SCENE = preload("res://HeroCardParallax.tscn")
const DECKS = preload("res://combat_ui/combat_dock.gd").HERO_DECKS
const SFX = preload("res://audio/sfx_player.gd")
const UI_STYLE = preload("res://ui/demo_ui_style.gd")
const FONT = preload("res://ui/fonts/static/Cinzel-Bold.ttf")
const GOLD = Color("#D9B25F")
const IVORY = Color("#F4E6C8")
const NAVY = Color("#141F2B")
const RED = Color("#8E2E26")
const DIM = Color("#766545")
const IDLES = ["res://hero_001_idle_NE_strip_64.png","res://hero_card/assets/hero_002_card_front.png","res://roster/assets/hero_003_ref1.png"]
const ACTIONS = ["res://hero_001_attack_NE_strip.png","res://roster/assets/hero_002_cast_2x2_v001_strip.png","res://roster/assets/hero_003_attack_2x2_v001_strip.png"]
const TINTS = [preload("res://roster/defs/hero_001_skin_01.tres"),preload("res://roster/defs/hero_002_skin_01.tres"),preload("res://roster/defs/hero_003_skin_01.tres")]
var profile = Profile.get_profile()
var hero := 0
var preset: String
var sprite_mode := false
var card: Card
var ui: Control
var preview: Control
var actor: Sprite2D
var hint: Label
var action_time := -1.0
var elapsed := 0.0
var transition: Tween
var star_flash: ColorRect
var touch_id := -1
var touch_start := Vector2.ZERO
var _tilt_btn: Button = null

func _ready() -> void:
	SFX.unlock()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sky := image(self,preload("res://home_camp/assets/home_camp_bg_9x16.png"),Rect2(0,0,1080,1920))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://collection/twilight.gdshader")
	sky.material = mat
	var stars := CPUParticles2D.new()
	stars.position = Vector2(540,720)
	stars.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	stars.emission_rect_extents = Vector2(498,300)
	stars.gravity = Vector2(1,-5)
	stars.lifetime = 5.0
	stars.amount = 48
	stars.preprocess = 5.0
	stars.color = Color("#F4E6C8",0.56)
	stars.scale_amount_min = 1.5
	stars.scale_amount_max = 4.0
	add_child(stars)
	card = CARD_SCENE.instantiate()
	card.mode_b_tilt = true
	add_child(card)
	card.get_node("HUD").hide()
	card.get_node("StageBackdrop").hide()
	card.set_process_unhandled_input(false)
	card.scale = Vector2.ONE * 0.77
	card.position = Vector2(540,769) - Vector2(540,930)*0.77
	preset = profile.selected(hero)
	var dt := _get_device_tilt()
	if dt:
		if not dt.status_changed.is_connected(_sync_tilt_btn):
			dt.status_changed.connect(_sync_tilt_btn)
		dt.recalibrate()
		dt.arm_ios_gesture(true)
	refresh()


func _exit_tree() -> void:
	var dt := _get_device_tilt()
	if dt:
		if dt.status_changed.is_connected(_sync_tilt_btn):
			dt.status_changed.disconnect(_sync_tilt_btn)
		dt.arm_ios_gesture(false)


func _get_device_tilt() -> Node:
	return get_node_or_null("/root/DeviceTilt")


func _sync_tilt_btn() -> void:
	if not is_instance_valid(_tilt_btn):
		return
	var dt := _get_device_tilt()
	if dt == null or sprite_mode or not dt.should_show_tilt_button():
		_tilt_btn.visible = false
		return
	_tilt_btn.visible = true
	_tilt_btn.text = dt.get_button_label()
	UI_STYLE.apply_gold_pill(_tilt_btn, 20, dt.is_button_active_visual())

func panel(parent: Node, rect: Rect2, fill: Color, edge: Color, radius: int, border := 2) -> Panel:
	var box := Panel.new()
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	box.add_theme_stylebox_override("panel",style)
	parent.add_child(box)
	return box

func label(parent: Node, title: String, rect: Rect2, px: int, color := IVORY, serif := false) -> Label:
	var l := Label.new()
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	if serif:
		l.add_theme_font_override("font",FONT)
	parent.add_child(l)
	return l

func image(parent: Node, tex: Texture2D, rect: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = tex
	icon.position = rect.position
	icon.size = rect.size
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func button(parent: Node, rect: Rect2, title: String, cb: Callable, fill := NAVY, edge := GOLD, rad := 16, px := 30) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = title
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",px)
	for state in ["normal","hover","pressed","disabled"]:
		var st := StyleBoxFlat.new()
		st.bg_color = fill.lightened(0.1) if state == "hover" else fill
		st.border_color = edge
		st.set_border_width_all(3)
		st.set_corner_radius_all(rad)
		b.add_theme_stylebox_override(state,st)
		b.add_theme_color_override("font_"+state+"_color",IVORY)
	b.add_theme_color_override("font_color",IVORY)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func portrait(parent: Control, key: String, diameter: int) -> void:
	var data: Dictionary = Card.PRESETS[key]
	var path: String = data.sprite
	if not ResourceLoader.exists(path):
		path = data.sprite_fallback
	var atlas := AtlasTexture.new()
	atlas.atlas = load(path)
	var i := Profile.BASE.find(key)
	var crops := [Rect2(65,0,387,387),Rect2(76,0,363,363),Rect2(30,0,404,404)]
	if i < 0:
		i = Profile.ALT.find(key)
		crops = [Rect2(65,0,452,452),Rect2(76,0,363,363),Rect2(60,0,782,782)]
	atlas.region = crops[i]
	var face := image(parent,atlas,Rect2(7,7,diameter-14,diameter-14))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://collection/round_portrait.gdshader")
	var pos := atlas.region.position / atlas.atlas.get_size()
	var extent := atlas.region.size / atlas.atlas.get_size()
	mat.set_shader_parameter("region",Vector4(pos.x,pos.y,extent.x,extent.y))
	face.material = mat
	if key == "sr_veyra":
		mat.set_shader_parameter("oracle",not ResourceLoader.exists(data.sprite))

func refresh() -> void:
	if transition:
		transition.kill()
	if ui:
		remove_child(ui)
		ui.queue_free()
	ui = Control.new()
	ui.size = size
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ui)
	var data: Dictionary = Card.PRESETS[preset]
	card.set_card_preset(preset)

	card.nameplate_label.visible = true
	card.nameplate_label.add_theme_font_size_override("font_size",28)
	card.nameplate_label.text = data.name
	var back := button(ui,Rect2(42,19,88,88),"",go.bind("res://home_camp/HomeCamp.tscn"),NAVY,GOLD,44)
	image(back,preload("res://ui/icons/icon_back.png"),Rect2(10,10,68,68))
	label(ui,"COLLECTION",Rect2(263,13,554,96),51,IVORY,true)

	label(ui,"SOUL SHARDS",Rect2(829,20,217,33),21,GOLD,true)
	label(ui,str(profile.soul_shards),Rect2(829,48,217,54),36)

	for i in 3:
		var cx := 292+i*248
		var active := i == hero
		var pick := button(ui,Rect2(cx-83,120,166,166),"",choose.bind(i),Color("#584126") if active else NAVY,GOLD if active else DIM,83)
		portrait(pick,profile.selected(i),166)
		label(ui,Card.PRESETS[Profile.BASE[i]].name,Rect2(cx-120,286,240,44),29,GOLD if active else IVORY,true)
		if profile.unseen.has(Profile.ALT[i]):
			panel(pick,Rect2(111,-4,76,40),RED,GOLD,20)
			label(pick,"NEW",Rect2(111,-4,76,40),19)
		if active:
			for state in ["normal","hover","pressed"]:
				var ring := pick.get_theme_stylebox(state) as StyleBoxFlat
				ring.shadow_color = Color(GOLD,0.24)
				ring.shadow_size = 12
				ring.set_border_width_all(5)
	button(ui,Rect2(792,385,183,72),"CARD" if sprite_mode else "SPRITE",toggle_mode,NAVY,GOLD,13,27).name = "SwitchMode"
	_tilt_btn = Button.new()
	_tilt_btn.name = "TiltButton"
	_tilt_btn.position = Vector2(792, 468)
	_tilt_btn.size = Vector2(183, 52)
	_tilt_btn.text = "TILT"
	_tilt_btn.pressed.connect(func() -> void:
		SFX.play("ui_click")
		var dt := _get_device_tilt()
		if dt:
			dt.toggle_or_request()
		_sync_tilt_btn()
	)
	ui.add_child(_tilt_btn)
	_sync_tilt_btn()
	var rarity: String = ["SSR","SR","R"][data.rarity]
	panel(ui,Rect2(105,385,183,72),Color(NAVY,0.92),GOLD,13)
	label(ui,rarity,Rect2(105,384,183,72),34,GOLD,true)
	var rank: int = profile.rank(hero)
	label(ui,data.subtitle.get_slice(" · ",1),Rect2(40,1201,1000,73),46,IVORY,true)
	label(ui,"HP  %d" % ([100,80,90][hero]+5*(rank-1)),Rect2(216,1266,165,54),29)
	label(ui,"ATK  %d" % ([12,10,11][hero]+rank-1),Rect2(753,1266,165,54),29)
	draw_stars(rank)
	image(ui,preload("res://combat_ui/assets/icon_flask_heal.png"),Rect2(185,1269,46,46)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image(ui,preload("res://combat_ui/assets/icon_sword_strike.png"),Rect2(720,1269,46,46)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for j in 2:
		var key: String = [Profile.BASE[hero],Profile.ALT[hero]][j]
		var selected := key == preset
		var cx := 375 + j*330
		var thumb := button(ui,Rect2(cx-139,1336,278,243),"",select_skin.bind(key),Color.TRANSPARENT,Color.TRANSPARENT,6)
		var cfg: Dictionary = Card.PRESETS[key]
		var art: String = cfg.sprite
		var fallback := not ResourceLoader.exists(art)
		if fallback:
			art = cfg.sprite_fallback
		if selected:
			var rim := panel(thumb,Rect2(61,-2,156,206),Color("#534226"),GOLD,14,3)
			var highlight := rim.get_theme_stylebox("panel") as StyleBoxFlat
			highlight.shadow_color = Color(GOLD,0.26)
			highlight.shadow_size = 18
		panel(thumb,Rect2(73,10,132,183),cfg.bg_bot,DIM,9)
		var mini := image(thumb,load(art),Rect2(81,21,116,139))
		mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if fallback and key == "sr_veyra":
			mini.material = Card.oracle_material()
		image(thumb,load(cfg.frame),Rect2(65,3,148,197))
		label(thumb,"BASE" if j == 0 else rarity,Rect2(96,166,86,30),17,IVORY,true)
		label(thumb,cfg.subtitle.get_slice(" · ",1),Rect2(-20,206,318,37),25,GOLD if selected else IVORY)
		if not profile.unlocked_skins.has(key):
			mini.modulate = Color(0.52,0.52,0.6)
			var lock := panel(thumb,Rect2(177,143,54,54),NAVY,GOLD,27)
			panel(lock,Rect2(17,10,20,25),NAVY,IVORY,10,3)
			panel(lock,Rect2(11,23,32,22),IVORY,IVORY,4)
		elif profile.selected(hero) == key:
			var check := panel(thumb,Rect2(177,143,54,54),GOLD,IVORY,27)
			var tick := Line2D.new()
			tick.points = PackedVector2Array([Vector2(12,27),Vector2(23,38),Vector2(42,16)])
			tick.width = 6
			tick.default_color = NAVY
			check.add_child(tick)
		elif profile.unseen.has(key):
			panel(thumb,Rect2(166,0,80,41),RED,GOLD,20)
			label(thumb,"NEW",Rect2(166,0,80,41),21,IVORY)
	var cap := rank == Profile.MAX_RANK
	label(ui,"SOUL SHARDS",Rect2(58,1583,260,48),26,GOLD,true)
	label(ui,"MAX" if cap else "%d / %d" % [profile.soul_shards,Profile.COST],Rect2(812,1583,206,48),28)
	panel(ui,Rect2(76,1643,928,24),Color("#080F17"),DIM,12)
	var ratio := 1.0 if cap else minf(1.0,float(profile.soul_shards)/Profile.COST)
	panel(ui,Rect2(80,1647,920*ratio,16),GOLD,GOLD,8,0)
	var awaken := button(ui,Rect2(76,1712,451,128),"AWAKEN" if not cap else "MAX RANK",upgrade,Color("#223B59"),GOLD,19,36)
	awaken.disabled = cap or ratio < 1.0
	if awaken.disabled:
		awaken.modulate = Color(1,1,1,0.49)
	var equipped: bool = profile.selected(hero) == preset
	var primary := button(ui,Rect2(553,1712,451,128),"EQUIPPED" if equipped else ("EQUIP" if profile.unlocked_skins.has(preset) else "SUMMON"),activate,RED,GOLD,19,36)
	primary.disabled = equipped
	if equipped:
		primary.modulate = Color(1,1,1,0.77)
	for btn in [awaken,primary]:
		panel(btn,Rect2(8,8,435,112),Color.TRANSPARENT,Color(GOLD,0.7),13,2)
		for side in [27,424]:
			var gem := panel(btn,Rect2(side,57,13,13),GOLD,IVORY,1,1)
			gem.rotation = PI/4.0
		for state in ["normal","hover","pressed","disabled"]:
			var surface := btn.get_theme_stylebox(state) as StyleBoxFlat
			surface.shadow_color = Color(0,0,0,0.48)
			surface.shadow_size = 6
			surface.shadow_offset = Vector2(0,5)
			surface.border_width_bottom = 6
	if profile.save_error != OK:
		label(ui,"Progress could not be saved.",Rect2(0,1844,1080,60),24)
	build_sprite()
	show_mode(false)

func draw_stars(rank: int) -> void:
	for j in 3:
		var star := ColorRect.new()
		star.size = Vector2(54,54)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://collection/star.gdshader")
		star.material = mat
		star.position = Vector2(445+68*j,1266)
		star.color = GOLD if j < rank else Color("#405064")
		ui.add_child(star)

func go(path: String) -> void:
	SFX.play("ui_click")
	get_tree().change_scene_to_file(path)

func choose(i: int) -> void:
	hero = i
	select_skin(Profile.ALT[i] if profile.unseen.has(Profile.ALT[i]) else profile.selected(i))

func select_skin(key: String) -> void:
	SFX.play("card_pick")
	preset = key
	profile.seen(key)
	var dt := _get_device_tilt()
	if dt:
		dt.recalibrate()
	refresh()

func activate() -> void:
	if not profile.unlocked_skins.has(preset):
		go("res://GachaShowcase.tscn")
		return
	profile.equip(hero,preset)
	SFX.play("card_pick")
	refresh()

func upgrade() -> void:
	if profile.awaken(hero):
		SFX.play("lantern_heal")
		refresh()
		star_flash = ColorRect.new()
		star_flash.color = Color(1.0,0.85,0.45,0.46)
		star_flash.size = size
		star_flash.mouse_filter = MOUSE_FILTER_IGNORE
		ui.add_child(star_flash)
		star_flash.create_tween().tween_property(star_flash,"color:a",0.0,0.44)

func build_sprite() -> void:
	preview = Control.new()
	preview.size = size
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(preview)
	actor = Sprite2D.new()
	actor.texture_filter = TEXTURE_FILTER_NEAREST
	actor.position = Vector2(540,877 if hero == 1 else 869)
	if preset == "sr_veyra":
		actor.material = Card.oracle_material()
	elif preset == Profile.ALT[hero]:
		actor.modulate = TINTS[hero].tint
	preview.add_child(actor)
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = FOCUS_NONE
	tap.position = Vector2(301,485)
	tap.size = Vector2(478,399)
	tap.pressed.connect(perform)
	preview.add_child(tap)
	var deck: Array = DECKS["hero_%03d" % (hero+1)]
	var count := 4 if hero == 0 else 2
	panel(preview,Rect2(283,919,514,193),Color("#101927",0.77),Color(GOLD,0.46),24)
	for i in count:
		var skill: Dictionary = deck[i]
		var cx := 540 + (2*i-count+1)*58
		var chip := button(preview,Rect2(cx-45,932,90,90),"",inspect_skill.bind(skill),NAVY,GOLD,16)
		image(chip,load(skill.icon),Rect2(8,8,74,74)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		label(preview,skill.title,Rect2(cx-57,1025,114,34),19,GOLD)
	hint = label(preview,"Tap the hero to preview",Rect2(299,1060,482,44),22)
	idle()

func inspect_skill(skill: Dictionary) -> void:
	hint.text = skill.desc
	SFX.play("ui_click")

func idle() -> void:
	action_time = -1
	actor.frame = 0
	actor.hframes = 4 if hero == 0 else 1
	actor.texture = load(IDLES[hero])
	actor.offset = [Vector2(0,-26),Vector2(0,-269),Vector2(0,-598)][hero]
	actor.scale = Vector2.ONE * [7.0,312.0/538.0,329.0/1197.0][hero]

func perform() -> void:
	if action_time >= 0:
		return
	action_time = 0
	actor.hframes = 4
	actor.texture = load(ACTIONS[hero])
	actor.offset = Vector2(0,-actor.texture.get_height()*0.5+4)
	actor.frame = 0
	actor.scale = Vector2.ONE*7
	SFX.play(["slash_hit","lantern_heal","arrow_release"][hero])

func toggle_mode() -> void:
	sprite_mode = not sprite_mode
	var mode_button := ui.get_node("SwitchMode") as Button
	mode_button.text = "CARD" if sprite_mode else "SPRITE"
	idle()
	hint.text = "Tap the hero to preview"
	show_mode(true)
	SFX.play("card_pick")

func show_mode(animate: bool) -> void:
	touch_id = -1
	card.set_collection_pointer(Vector2.ZERO,false)
	var dt := _get_device_tilt()
	if dt:
		if not sprite_mode:
			dt.recalibrate()
		dt.arm_ios_gesture(not sprite_mode)
	_sync_tilt_btn()
	card.nameplate_label.text = Card.PRESETS[preset].name
	if transition:
		transition.kill()
	if not animate:
		preview.modulate.a = float(sprite_mode)
		card.hero_layer.modulate.a = float(not sprite_mode)
		card.hero_shadow_layer.modulate.a = float(not sprite_mode)
		_finish_mode()
		return
	preview.show()
	card.hero_layer.show()
	card.hero_shadow_layer.show()
	transition = create_tween().set_parallel()
	transition.tween_property(preview,"modulate:a",float(sprite_mode),0.22)
	transition.tween_property(card.hero_layer,"modulate:a",float(not sprite_mode),0.22)
	transition.tween_property(card.hero_shadow_layer,"modulate:a",float(not sprite_mode),0.22)
	transition.chain().tween_callback(_finish_mode)

func _finish_mode() -> void:
	preview.visible = sprite_mode
	card.hero_layer.visible = not sprite_mode
	card.hero_shadow_layer.visible = not sprite_mode

func _process(delta: float) -> void:
	if not sprite_mode or not is_instance_valid(actor):
		return
	elapsed += delta
	if action_time >= 0:
		action_time += delta
		if action_time >= 0.6:
			idle()
		else:
			actor.frame = mini(3,int(action_time / 0.15))
	elif hero == 0:
		actor.frame = int(elapsed*4.0)%4
	else:
		actor.scale.y = actor.scale.x*(1.0+sin(elapsed*3.8)*0.014)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go("res://home_camp/HomeCamp.tscn")
	if sprite_mode:
		return
	var bounds := Rect2(230,375,620,817)
	if event is InputEventScreenTouch:
		if event.pressed and bounds.has_point(event.position):
			touch_id = event.index
			touch_start = event.position
		elif event.index == touch_id:
			touch_id = -1
			card.set_collection_pointer(Vector2.ZERO,false)
	elif event is InputEventScreenDrag and event.index == touch_id:
		card.set_collection_pointer((event.position-touch_start)/210.0,true)
	elif event is InputEventMouseMotion and touch_id == -1 and event.device != InputEvent.DEVICE_ID_EMULATION:
		card.set_collection_pointer((event.position-bounds.get_center())/(bounds.size*0.5),bounds.has_point(event.position))
