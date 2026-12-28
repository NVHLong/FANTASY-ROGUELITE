extends Node2D

const ZOOM := 5
const PHASES := [0.0, 0.0, 0.25, 0.5]
const HEROES := [Vector2(175, 820), Vector2(365, 1095), Vector2(555, 1370)]
const MOBS := [Vector2(515, 480), Vector2(705, 755), Vector2(895, 1030)]
const ESCORTS := [Vector2(310, 480), Vector2(895, 1060)]
const BOSS := Vector2(730, 750)

const ATTACK_PATH := "res://hero_001_attack_NE_strip.png"
const HERO2_CAST_PATH := "res://roster/assets/hero_002_cast_2x2_v001_strip.png"
const HERO3_ATTACK_PATH := "res://roster/assets/hero_003_attack_2x2_v001_strip.png"
const HERO_KO_PATHS := [
	"res://roster/assets/hero_001_ko_2x2_v001_strip.png",
	"res://roster/assets/hero_002_ko_2x2_v001_strip.png",
	"res://roster/assets/hero_003_ko_2x2_v001_strip.png",
]
const MOB1_HEAVY_STRIP := preload("res://roster/assets/mob_001_heavy_attack_2x2_v001_strip.png")
const MOB2_CAST_STRIP := preload("res://roster/assets/mob_002_cast_2x2_v001_strip.png")
const MOB3_ATTACK_STRIP := preload("res://roster/assets/mob_003_attack_2x2_v001_strip.png")
const BOSS_SLAM_STRIP := preload("res://roster/assets/boss_001_slam_2x2_v001_strip.png")
const MOB1_KO_STRIP := preload("res://roster/assets/mob_001_ko_2x2_v001_strip.png")
const MOB2_KO_STRIP := preload("res://roster/assets/mob_002_ko_2x2_v001_strip.png")
const MOB3_KO_STRIP := preload("res://roster/assets/mob_003_ko_2x2_v001_strip.png")
const BOSS_KO_STRIP := preload("res://roster/assets/boss_001_ko_2x2_v001_strip.png")
const HERO2_BASE_TEX := preload("res://roster/assets/hero_002_ref1.png")
const HERO3_BASE_TEX := preload("res://roster/assets/hero_003_ref1.png")
const HERO_TOMBSTONE_PATH := "res://roster/assets/hero_tombstone.png"

const UNIT_MOTION := preload("res://scripts/vfx/unit_procedural_motion.gd")
const UNIT_ACTION := preload("res://scripts/vfx/unit_action_player.gd")
const HERO_SKILL_VFX := preload("res://scripts/vfx/battle_skill_fx.gd")
const SFX := preload("res://audio/sfx_player.gd")
const BGM := preload("res://audio/bgm_manager.gd")
const SOC_THEME := preload("res://ui/soc_ui_theme.gd")
const UI_STYLE := preload("res://ui/demo_ui_style.gd")
const ICON_AUDIO_ON := "res://ui/icons/icon_audio_on.png"
const ICON_AUDIO_OFF := "res://ui/icons/icon_audio_off.png"
const ICON_GUIDE := "res://ui/icons/icon_guide.png"
const ARENA_LOADER := preload("res://environments/arena_loader.gd")
const RUNE_PULSE_SH := preload("res://shaders/rune_core_pulse.gdshader")
const KO_DESAT_SH := preload("res://shaders/ko_fade_desat.gdshader")
const BIOME_GROUND_SH := preload("res://shaders/biome_ground_procedural.gdshader")

const BIOME_ARENA_TEXTURES := {
	"oakhaven_village": "res://assets/env/env_001_plinth_v001.png",
	"sporecap_grove": "res://environments/battle_arenas/env_002_sporecap_grove.png",
	"ashen_ruins": "res://environments/battle_arenas/env_003_ashen_ruins.png",
}

# (layer: "back"|"front", texture_path, screen_pos, z_extra)
const BIOME_PROP_LAYOUT := {
	"sporecap_grove": [
		["back", "res://environments/battle_props/sporecap_grove/mushroom_cluster_amber.png", Vector2(288, 845), 0],
		["back", "res://environments/battle_props/sporecap_grove/hollow_moss_log.png", Vector2(560, 815), 0],
		["back", "res://environments/battle_props/sporecap_grove/moss_fern_bush.png", Vector2(880, 885), 0],
		["back", "res://environments/battle_props/sporecap_grove/mushroom_cluster_teal.png", Vector2(180, 945), 0],
		["front", "res://environments/battle_props/sporecap_grove/hanging_vine_mushrooms.png", Vector2(495, 1485), 0],
	],
	"ashen_ruins": [
		["back", "res://environments/battle_props/ashen_ruins/broken_column.png", Vector2(840, 850), 0],
		["back", "res://environments/battle_props/ashen_ruins/rubble_tiles_pile.png", Vector2(538, 820), 0],
		["back", "res://environments/battle_props/ashen_ruins/iron_ash_brazier.png", Vector2(960, 938), 0],
		["back", "res://environments/battle_props/ashen_ruins/cracked_monolith.png", Vector2(265, 845), 0],
		["back", "res://environments/battle_props/ashen_ruins/dead_brush_twigs.png", Vector2(175, 955), 0],
		["front", "res://environments/battle_props/ashen_ruins/dead_brush_twigs.png", Vector2(535, 1425), 0],
	],
}

const INTENT_BADGE := preload("res://combat_ui/EnemyIntentBadge.tscn")
const ENEMY_INTENTS := [["attack", 12], ["attack", 10], ["defend", 8]]
const SHOWCASE_FX_SCRIPT := preload("res://combat_ui/showcase_fx.gd")
const HERO_MODAL_SCRIPT := preload("res://combat_ui/hero_card_modal.gd")
const PRESENTER_BAR_SCRIPT := preload("res://combat_ui/presenter_bar.gd")
const DEMO_NAV_SCRIPT := preload("res://demo_nav/demo_nav_bar.gd")
const DEMO_GUIDE_SCRIPT := preload("res://combat_ui/demo_guide_panel.gd")
const BATTLE_INTRO_SCRIPT := preload("res://combat_ui/battle_intro_banner.gd")
const RUN_STATE := preload("res://run_state.gd")

const HERO_SKIN_DEFS := [
	preload("res://roster/defs/hero_001_skin_01.tres"),
	preload("res://roster/defs/hero_002_skin_01.tres"),
	preload("res://roster/defs/hero_003_skin_01.tres"),
]

# Logical body heights (in 1x pixel-grid units) for accurate dynamic EnemyIntentBadge placement
const UNIT_BODY_HEIGHT_PX := {
	"Mob": 44.0,
	"Mob2": 48.0,
	"Mob3": 48.0,
	"Boss": 61.0,
}

@export_enum("1v3", "3v3", "3v_boss") var formation := "1v3"
@onready var units := [$Hero, $Mob, $Mob2, $Mob3]
@onready var heroes := [$Hero]
@onready var enemies := [$Mob, $Mob2, $Mob3]
@onready var idle_strip: Texture2D = $Hero.texture

var boss := Sprite2D.new()
var attack_strip: Texture2D
var showcase_busy := false
var use_alt_skins := false
const Profile = preload("res://collection/demo_profile.gd")

func _hero_preset(i: int) -> String:
	return Profile.ALT[i] if use_alt_skins else Profile.get_profile().selected(i)

var _hp_ratios: Dictionary = {}
var _unit_hp: Dictionary = {}
var _unit_max_hp: Dictionary = {}
var _unit_block: Dictionary = {}
var _enemy_dmg: Dictionary = {}
var _battle_ended := false
var is_intro_playing := false
var _intro_banner: Control = null
var _active_combat_tw: Tween = null
var _result_overlay: Control = null
var _fx: Node2D
var _hero_modal: Control
var _presenter_bar: PanelContainer
var _guide_panel: Control
var _wave_boss_btn: Button
var _guide_btn: Button
var _audio_btn: Button
var _stage_cam: Camera2D
var _boss_shockwave: Node2D
var _boss_rune_mat: ShaderMaterial
var _ko_mat: ShaderMaterial
var _unit_base_mats: Dictionary = {}
var _hero_tombstones: Dictionary = {}
var _ko_tweens: Dictionary = {}
var _ko_saved_visuals: Dictionary = {}
var _tombstone_tex: Texture2D
var _biome_props_layer: Node2D
var _biome_back_props: Node2D
var _biome_front_props: Node2D
var _biome_ground_layer: Polygon2D
var _biome_ground_mat: ShaderMaterial
var _active_biome := "oakhaven_village"
var _last_hero_tap_ms := 0
var _active_turn_ring: Node2D
var _turn_queue: Array[int] = []
var _turn_cursor := 0
var _turn_actions_max := 3
var _turn_actions_left := 3
var _waiting_end_turn := false


func _ready() -> void:
	if ResourceLoader.exists(ATTACK_PATH):
		attack_strip = load(ATTACK_PATH)

	# Keep village shell active; hide legacy meadow/cards nodes cleanly
	if has_node("Background/Meadow"):
		$Background/Meadow.visible = false
	if has_node("HUD/Cards"):
		$HUD/Cards.visible = false
	$Village.modular = false
	$Village.harmony = true
	for item in [$Village, $Atmosphere, $Insects, $Pollen, $Background/Sky, $Background/Rays, $HUD/Dock]:
		item.visible = true

	for i in [2, 3]:
		var copy := $Hero.duplicate() as Sprite2D
		copy.name = "Hero%d" % i
		add_child(copy)
		heroes.append(copy)

	make_boss()
	for unit in heroes + enemies + [boss]:
		add_bar(unit)
	$Village.setup(heroes + enemies + [boss])
	for unit in heroes + enemies + [boss]:
		_unit_base_mats[unit] = unit.material
	_tombstone_tex = _load_or_make_tombstone_tex()
	for h in heroes:
		_create_hero_tombstone(h)

	# BiomeGroundLayer: sits directly over env_001 cobblestone (z=-5) and below UnitShadows (z=-3), Units (z=0), HP & Props
	_biome_ground_layer = Polygon2D.new()
	_biome_ground_layer.name = "BiomeGroundLayer"
	_biome_ground_layer.z_index = -5
	_biome_ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_biome_ground_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_biome_ground_layer.polygon = $Village.floor_polygon()
	_biome_ground_layer.visible = false
	_biome_ground_mat = ShaderMaterial.new()
	_biome_ground_mat.shader = BIOME_GROUND_SH
	_biome_ground_layer.material = _biome_ground_mat
	add_child(_biome_ground_layer)

	# BiomePropsLayer: split into BackWallProps (behind units) and FrontCurbProps (foreground stone curb)
	_biome_props_layer = Node2D.new()
	_biome_props_layer.name = "BiomePropsLayer"
	add_child(_biome_props_layer)
	_biome_back_props = Node2D.new()
	_biome_back_props.name = "BackWallProps"
	_biome_back_props.z_index = -5
	_biome_props_layer.add_child(_biome_back_props)
	_biome_front_props = Node2D.new()
	_biome_front_props.name = "FrontCurbProps"
	_biome_front_props.y_sort_enabled = true
	_biome_front_props.z_index = 2
	_biome_props_layer.add_child(_biome_front_props)

	_stage_cam = Camera2D.new()
	_stage_cam.name = "StageCamera"
	_stage_cam.position = Vector2(540, 960)
	add_child(_stage_cam)
	_stage_cam.make_current()

	_boss_shockwave = _make_boss_shockwave()
	add_child(_boss_shockwave)
	_active_turn_ring = _make_active_turn_ring()
	add_child(_active_turn_ring)

	_boss_rune_mat = ShaderMaterial.new()
	_boss_rune_mat.shader = RUNE_PULSE_SH
	_boss_rune_mat.set_shader_parameter("period", 1.8)
	_boss_rune_mat.set_shader_parameter("intensity", 0.28)
	_boss_rune_mat.set_shader_parameter("amber_core", true)
	_boss_rune_mat.set_shader_parameter("cyan_runes", true)

	_ko_mat = ShaderMaterial.new()
	_ko_mat.shader = KO_DESAT_SH

	_fx = SHOWCASE_FX_SCRIPT.new()
	_fx.name = "ShowcaseFX"
	add_child(_fx)
	_fx.setup(self)

	_hero_modal = HERO_MODAL_SCRIPT.new()
	_hero_modal.name = "HeroCardModal"
	$HUD.add_child(_hero_modal)

	_presenter_bar = PRESENTER_BAR_SCRIPT.new()
	_presenter_bar.name = "PresenterBar"
	_presenter_bar.position.y = 82.0
	$HUD.add_child(_presenter_bar)
	_presenter_bar.toggle_light_pressed.connect(_on_presenter_toggle_light)
	_presenter_bar.toggle_skin_pressed.connect(_on_presenter_toggle_skin)
	_presenter_bar.toggle_squad_pressed.connect(_on_presenter_toggle_squad)
	_presenter_bar.open_hero_card_pressed.connect(func() -> void: _hero_modal.open_modal(true, _hero_preset(0)))
	_presenter_bar.reset_pressed.connect(_on_presenter_reset)

	var nav := DEMO_NAV_SCRIPT.new()
	nav.name = "DemoNavBar"
	nav.active_tab = "battle"
	$HUD.add_child(nav)

	# Touch-friendly ? Guide button (>= 48 px tall) on top-left + compact Audio ON/OFF icon toggle
	_guide_btn = _make_top_pill("Guide", Vector2(18, 14), Vector2(146, 48))
	_guide_btn.name = "GuideButton"
	if ResourceLoader.exists(ICON_GUIDE):
		_guide_btn.icon = load(ICON_GUIDE) as Texture2D
		_guide_btn.expand_icon = true
	_guide_btn.pressed.connect(func() -> void:
		SFX.play("ui_click")
		_guide_panel.toggle_guide()
	)
	$HUD.add_child(_guide_btn)

	_audio_btn = Button.new()
	_audio_btn.name = "AudioToggleButton"
	_audio_btn.position = Vector2(172, 13)
	_audio_btn.size = Vector2(52, 52)
	UI_STYLE.apply_round_icon(_audio_btn, 52.0)
	_audio_btn.pressed.connect(_on_toggle_audio)
	$HUD.add_child(_audio_btn)
	_sync_audio_btn()

	# Touch-friendly Boss Wave toggle (>= 48 px tall) on top-right
	_wave_boss_btn = _make_top_pill("Boss Wave", Vector2(886, 14), Vector2(176, 48))
	_wave_boss_btn.name = "WaveBossButton"
	_wave_boss_btn.pressed.connect(func() -> void:
		SFX.play("ui_click")
		_on_presenter_toggle_squad()
	)
	$HUD.add_child(_wave_boss_btn)

	_guide_panel = DEMO_GUIDE_SCRIPT.new()
	_guide_panel.name = "DemoGuidePanel"
	_guide_panel.cycle_formation_pressed.connect(_cycle_formation)
	_guide_panel.cycle_biome_pressed.connect(_cycle_biome)
	_guide_panel.toggle_light_pressed.connect(_on_presenter_toggle_light)
	_guide_panel.ko_hero_pressed.connect(func() -> void: trigger_ko_target("hero"))
	_guide_panel.ko_mob_pressed.connect(func() -> void: trigger_ko_target("mob"))
	_guide_panel.ko_boss_pressed.connect(func() -> void: trigger_ko_target("boss"))
	_guide_panel.revive_all_pressed.connect(revive_all)
	_guide_panel.reset_pressed.connect(_on_presenter_reset)
	$HUD.add_child(_guide_panel)

	if $HUD/Dock.has_signal("cast_requested"):
		$HUD/Dock.cast_requested.connect(_on_dock_cast_requested)
	if $HUD/Dock.has_signal("end_turn_requested"):
		$HUD/Dock.end_turn_requested.connect(_on_dock_end_turn_requested)

	for u in heroes + enemies + [boss]:
		_hp_ratios[u] = 0.85
		u.set_meta("is_ko", false)
		u.set_meta("is_dead", false)

	var enc := RUN_STATE.consume_encounter(get_tree())
	if enc.has("formation") and str(enc["formation"]) != "":
		formation = str(enc["formation"])
	_active_biome = str(enc.get("biome", "oakhaven_village"))
	set_formation(formation)
	apply_stage_biome(_active_biome)
	_init_stage_combat_stats()
	_update_presenter_labels()
	get_window().title = "F1 Hướng dẫn  1-4 Lá bài  End Turn  G 3v3  V Boss  Z Sáng  K KO  C Mana  R Reset  Tab Trình diễn"
	_play_battle_intro()


func _exit_tree() -> void:
	_abort_active_combat_and_vfx()


func _make_top_pill(txt: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	UI_STYLE.apply_gold_pill(b, 18, false)
	return b


func make_boss() -> void:
	boss.name = "Boss"
	boss.texture = BOSS_SLAM_STRIP
	boss.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boss.use_parent_material = false
	boss.hframes = 4
	boss.frame = 3
	boss.offset = Vector2(0, -30.0)
	boss.z_index = 0
	add_child(boss)
	var shadow := $Mob.get_node("ContactShadow").duplicate() as Polygon2D
	shadow.show_behind_parent = true
	shadow.z_index = 0
	shadow.position = Vector2(0, 1.4)
	shadow.scale = Vector2(2.45, 1.52)
	shadow.color = Color(0.075, 0.052, 0.036, 0.56)
	boss.add_child(shadow)


func add_bar(unit: Sprite2D) -> void:
	var is_boss := (unit == boss)
	var bar_sz := Vector2(144, 22) if is_boss else Vector2(110, 18)
	var bar := ColorRect.new()
	bar.name = "HP"
	bar.color = Color("#261B1A")
	bar.size = bar_sz
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var overlay := Node2D.new()
	overlay.name = "Overlay"
	overlay.top_level = true
	overlay.z_index = 4
	unit.add_child(overlay)
	overlay.add_child(bar)

	# Dark recessed trough (#3A2727) inside 3 px border so missing HP reads clearly on mobile
	var trough := ColorRect.new()
	trough.name = "Trough"
	trough.color = Color("#3A2727")
	trough.position = Vector2(3, 3)
	trough.size = bar_sz - Vector2(6, 6)
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(trough)

	# Thick colored HP fill (12 px for hero/mob, 16 px for boss)
	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.position = Vector2(3, 3)
	fill.size = bar_sz - Vector2(6, 6)
	fill.color = Color("#57D4CF") if unit in heroes else Color("#E65043")
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)

	# Crisp top shine highlight (3 px hero/mob, 4 px boss)
	var shine := ColorRect.new()
	shine.name = "Shine"
	shine.position = Vector2.ZERO
	shine.size = Vector2(fill.size.x, 4.0 if is_boss else 3.0)
	shine.color = Color(1.0, 0.94, 0.78, 0.36)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_child(shine)

	# Crisp numeric HP label centered inside bar (e.g., 24/24, 75/75)
	var hp_lbl := Label.new()
	hp_lbl.name = "HpText"
	hp_lbl.position = Vector2(0, -1)
	hp_lbl.size = bar_sz + Vector2(0, 2)
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_lbl.add_theme_font_size_override("font_size", 15 if is_boss else 13)
	hp_lbl.add_theme_color_override("font_color", Color("#FFFDF5"))
	hp_lbl.add_theme_color_override("font_outline_color", Color("#1B1416"))
	hp_lbl.add_theme_constant_override("outline_size", 4)
	bar.add_child(hp_lbl)

	if unit in enemies or unit == boss:
		var intent := INTENT_BADGE.instantiate()
		intent.name = "Intent"
		if unit == boss:
			intent.intent_type = "attack"
			intent.value = 18
			intent.bob_phase = 0.8
		else:
			var e_idx := enemies.find(unit)
			var spec: Array = ENEMY_INTENTS[clampi(e_idx, 0, ENEMY_INTENTS.size() - 1)]
			intent.intent_type = spec[0]
			intent.value = spec[1]
			intent.bob_phase = e_idx * 2.1
		overlay.add_child(intent)


func place(unit: Sprite2D, anchor: Vector2) -> void:
	unit.scale = Vector2.ONE * ZOOM
	unit.position = anchor.round()
	var overlay := unit.get_node("Overlay") as Node2D
	overlay.global_position = unit.position
	overlay.visible = unit.visible
	var is_boss := (unit == boss)
	var bar_sz := Vector2(144, 22) if is_boss else Vector2(110, 18)
	var bar := unit.get_node("Overlay/HP") as ColorRect
	bar.visible = unit.visible
	bar.size = bar_sz
	bar.position = Vector2(-bar_sz.x * 0.5, 14.0 if is_boss else 12.0)
	var trough := bar.get_node("Trough") as ColorRect
	trough.position = Vector2(3, 3)
	trough.size = bar_sz - Vector2(6, 6)
	var fill := bar.get_node("Fill") as ColorRect
	fill.position = Vector2(3, 3)
	fill.size.y = bar_sz.y - 6.0
	var shine := fill.get_node("Shine") as ColorRect
	shine.size.y = 4.0 if is_boss else 3.0
	_set_unit_hp_ratio(unit, _hp_ratios.get(unit, 0.85))
	if unit.has_node("Overlay/Intent"):
		var intent := unit.get_node("Overlay/Intent") as Control
		intent.visible = unit.visible and not unit.get_meta("is_ko", false)
		intent.scale = Vector2.ONE
		# Dynamic height clearance based on each enemy's real logical body height
		var body_h: float = UNIT_BODY_HEIGHT_PX.get(str(unit.name), 46.0)
		intent.position = Vector2(-46.0, -body_h * ZOOM - 22.0 - 44.0)


func set_formation(mode: String, _ignored_scale: int = ZOOM) -> void:
	# Stop procedural motion & restore any KO state cleanly before repositioning units
	for tomb in _hero_tombstones.values():
		if is_instance_valid(tomb):
			tomb.visible = false
	for u in heroes + enemies + [boss]:
		UNIT_MOTION.stop(u)
		if _ko_tweens.has(u):
			var ktw: Tween = _ko_tweens[u]
			if ktw and ktw.is_valid():
				ktw.kill()
			_ko_tweens.erase(u)
		u.set_meta("is_dead", false)
		u.set_meta("is_ko", false)
		if _ko_saved_visuals.has(u):
			var sv: Dictionary = _ko_saved_visuals[u]
			u.region_enabled = sv["region_enabled"]
			u.texture = sv["texture"]
			u.hframes = sv["hframes"]
			u.vframes = sv["vframes"]
			u.frame = sv["frame"]
			u.offset = sv["offset"]
			u.scale = sv["scale"]
			if u.has_node("ContactShadow"):
				(u.get_node("ContactShadow") as Node2D).scale = sv["cs_scale"]
		u.rotation_degrees = 0.0
		u.modulate = Color.WHITE
		u.material = _boss_rune_mat if u == boss else _unit_base_mats.get(u, u.material)
		if u.has_node("ContactShadow"):
			var cs := u.get_node("ContactShadow") as CanvasItem
			cs.visible = true
			cs.modulate.a = 1.0
		if u.has_node("Overlay"):
			u.get_node("Overlay").modulate.a = 1.0
	_ko_saved_visuals.clear()
	formation = mode
	var squad := mode.begins_with("3v")
	boss.visible = (mode == "3v_boss")
	var spots := ESCORTS if boss.visible else MOBS
	for i in 3:
		heroes[i].visible = squad or i == 0
		enemies[i].visible = i < spots.size() if squad else true
	$VFX.scale = Vector2.ONE * ZOOM
	$Village.layout(mode)
	var layout: Dictionary = $Village.positions(mode)
	for unit in heroes + enemies + [boss]:
		if unit.visible and layout.has(str(unit.name)):
			place(unit, layout[str(unit.name)])
		else:
			unit.get_node("Overlay").visible = false
	_apply_real_squad_roster()
	_init_stage_combat_stats()
	_sync_stage_bgm()
	_style_wave_boss_btn()
	_update_presenter_labels()
	_start_new_player_round(false)


func _cycle_formation() -> void:
	var order := ["1v3", "3v3", "3v_boss"]
	var idx := (order.find(formation) + 1) % order.size()
	set_formation(order[idx])


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F1:
			_guide_panel.toggle_guide()
			get_viewport().set_input_as_handled()
		KEY_TAB:
			if _presenter_bar:
				_presenter_bar.visible = not _presenter_bar.visible
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			if _guide_panel and _guide_panel.visible:
				_guide_panel.visible = false
				get_viewport().set_input_as_handled()
			elif _hero_modal and _hero_modal.visible:
				_hero_modal.close_modal()
				get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4:
			$HUD/Dock.toggle_card_focus(event.keycode - KEY_1)
		KEY_R:
			$HUD/Dock.reset_hand()
		KEY_C:
			$HUD/Dock.toggle_mana()
		KEY_Z:
			_on_presenter_toggle_light()
		KEY_G:
			set_formation("3v3")
		KEY_V:
			set_formation("3v_boss")
		KEY_K:
			trigger_ko_target("boss" if boss.visible else "mob")


func _unhandled_input(event: InputEvent) -> void:
	if (_hero_modal and _hero_modal.visible) or (_guide_panel and _guide_panel.visible):
		return
	var tap_pos := Vector2(-1, -1)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			tap_pos = st.position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			tap_pos = mb.position
	if tap_pos.x < 0.0:
		return
	# Debounce to prevent touch + emulated mouse double-firing modal
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_hero_tap_ms < 220:
		return
	var hero_presets := [_hero_preset(0),_hero_preset(1),_hero_preset(2)]
	for i in range(heroes.size()):
		var h: Sprite2D = heroes[i]
		if not h.visible:
			continue
		var rect := Rect2(h.position + Vector2(-95, -220), Vector2(190, 235))
		if rect.has_point(tap_pos):
			_last_hero_tap_ms = now_ms
			_hero_modal.open_modal(true, hero_presets[clampi(i, 0, hero_presets.size() - 1)])
			get_viewport().set_input_as_handled()
			return


func _on_toggle_audio() -> void:
	SFX.toggle_muted()
	_sync_audio_btn()
	SFX.play("ui_click")


func _sync_audio_btn() -> void:
	if not _audio_btn:
		return
	var p := ICON_AUDIO_OFF if SFX.is_muted() else ICON_AUDIO_ON
	if ResourceLoader.exists(p):
		_audio_btn.icon = load(p) as Texture2D


func _style_wave_boss_btn() -> void:
	if not _wave_boss_btn:
		return
	var is_boss := (formation == "3v_boss")
	_wave_boss_btn.text = "WAVE: BOSS" if is_boss else "BOSS WAVE"
	UI_STYLE.apply_gold_pill(_wave_boss_btn, 18, is_boss)


func _make_boss_shockwave() -> Node2D:
	var root := Node2D.new()
	root.name = "BossSlamShockwave"
	root.visible = false
	root.z_index = 2
	var outer := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(32):
		var a := TAU * float(i) / 32.0
		pts.append(Vector2(cos(a) * 190.0, sin(a) * 95.0))
	outer.polygon = pts
	outer.color = Color("#FFD659", 0.42)
	root.add_child(outer)
	var ring := Line2D.new()
	ring.width = 7.0
	ring.default_color = Color("#FFF4C2", 0.85)
	ring.closed = true
	ring.points = pts
	root.add_child(ring)
	return root


func _apply_unit_idle_breathe(u: Sprite2D, idx: int) -> void:
	if not is_instance_valid(u) or not u.visible or u.get_meta("is_ko", false) or u.get_meta("is_dead", false):
		return
	var amp := 3.0 if u == boss else 2.0
	var period := 2.6 if u == boss else (1.7 + float(idx % 3) * 0.25)
	UNIT_MOTION.apply_idle_breathe(u, amp, period, 0.0, float(idx) * 1.05)


func _trigger_hit_react(u: Sprite2D, knock_dir: Vector2, hitstop_ms: float) -> void:
	if not is_instance_valid(u) or u.get_meta("is_ko", false) or u.get_meta("is_dead", false):
		return
	var flash_mat: ShaderMaterial = _boss_rune_mat if u == boss else null
	UNIT_MOTION.play_hit_react(u, knock_dir, flash_mat, hitstop_ms)
	if hitstop_ms > 0.0 and u.has_node("AnimationPlayer"):
		var ap := u.get_node("AnimationPlayer") as AnimationPlayer
		if ap.is_playing():
			var prev_speed := ap.speed_scale
			ap.speed_scale = 0.0
			var htw := create_tween()
			htw.tween_interval(hitstop_ms * 0.001)
			htw.tween_callback(func() -> void:
				if is_instance_valid(ap):
					ap.speed_scale = prev_speed if prev_speed > 0.0 else 1.0
			)
	if u == boss:
		var rtw := create_tween()
		rtw.tween_interval((hitstop_ms * 0.001) + 0.22)
		rtw.tween_callback(func() -> void:
			if is_instance_valid(boss) and not boss.get_meta("is_ko", false):
				boss.material = _boss_rune_mat
				_boss_rune_mat.set_shader_parameter("flash_amount", 0.0)
		)


func _apply_real_squad_roster() -> void:
	for u in heroes + enemies + [boss]:
		UNIT_MOTION.stop(u)
		u.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		u.use_parent_material = false

	# Hero 0: Aurelia
	heroes[0].texture = idle_strip
	heroes[0].hframes = 4
	heroes[0].offset = Vector2(0, -26)
	heroes[0].scale = Vector2.ONE * float(ZOOM)
	heroes[0].modulate = HERO_SKIN_DEFS[0].tint if _hero_preset(0) == Profile.ALT[0] else Color.WHITE
	if heroes[0].has_node("ContactShadow"):
		heroes[0].get_node("ContactShadow").scale = Vector2(0.87, 1.0)
	if not heroes[0].get_meta("is_ko", false):
		heroes[0].get_node("AnimationPlayer").play("idle_NE")
		_apply_unit_idle_breathe(heroes[0], 0)

	# Hero 1: Veyra
	if heroes.size() > 1:
		var v_mult := 47.0 / 557.0
		heroes[1].texture = HERO2_BASE_TEX
		heroes[1].hframes = 1
		heroes[1].frame = 0
		heroes[1].offset = Vector2(0, -278)
		heroes[1].scale = Vector2.ONE * (float(ZOOM) * v_mult)
		heroes[1].modulate = HERO_SKIN_DEFS[1].tint if _hero_preset(1) == Profile.ALT[1] else Color.WHITE
		if heroes[1].has_node("AnimationPlayer"):
			heroes[1].get_node("AnimationPlayer").stop()
		if heroes[1].has_node("ContactShadow"):
			heroes[1].get_node("ContactShadow").scale = Vector2(0.87 / v_mult, 1.0 / v_mult)
		_apply_unit_idle_breathe(heroes[1], 1)

	# Hero 2: Cael
	if heroes.size() > 2:
		var c_mult := 47.0 / 1197.0
		heroes[2].texture = HERO3_BASE_TEX
		heroes[2].hframes = 1
		heroes[2].frame = 0
		heroes[2].offset = Vector2(0, -598)
		heroes[2].scale = Vector2.ONE * (float(ZOOM) * c_mult)
		heroes[2].modulate = HERO_SKIN_DEFS[2].tint if _hero_preset(2) == Profile.ALT[2] else Color.WHITE
		if heroes[2].has_node("AnimationPlayer"):
			heroes[2].get_node("AnimationPlayer").stop()
		if heroes[2].has_node("ContactShadow"):
			heroes[2].get_node("ContactShadow").scale = Vector2(0.87 / c_mult, 1.0 / c_mult)
		_apply_unit_idle_breathe(heroes[2], 2)

	# Enemy 0: Goblin Raider
	if not enemies[0].get_meta("is_ko", false):
		enemies[0].get_node("AnimationPlayer").play("idle_SW")
		_apply_unit_idle_breathe(enemies[0], 3)

	# Enemy 1: Spore-Shaman
	if enemies.size() > 1:
		enemies[1].texture = MOB2_CAST_STRIP
		enemies[1].hframes = 4
		enemies[1].frame = 3
		enemies[1].offset = Vector2(10, -23)
		enemies[1].scale = Vector2.ONE * float(ZOOM)
		if enemies[1].has_node("AnimationPlayer"):
			enemies[1].get_node("AnimationPlayer").stop()
		_apply_unit_idle_breathe(enemies[1], 4)

	# Enemy 2: Bone-Sentinel
	if enemies.size() > 2:
		enemies[2].texture = MOB3_ATTACK_STRIP
		enemies[2].hframes = 4
		enemies[2].frame = 3
		enemies[2].offset = Vector2(0, -23)
		enemies[2].scale = Vector2.ONE * float(ZOOM)
		if enemies[2].has_node("AnimationPlayer"):
			enemies[2].get_node("AnimationPlayer").stop()
		_apply_unit_idle_breathe(enemies[2], 5)

	_apply_boss_skin()


func _apply_boss_skin() -> void:
	if not boss.visible:
		return
	boss.texture = BOSS_SLAM_STRIP
	boss.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boss.use_parent_material = false
	boss.hframes = 4
	boss.frame = 3
	boss.modulate = Color.WHITE
	boss.offset = Vector2(0, -30.0)
	boss.scale = Vector2.ONE * float(ZOOM)
	if not boss.get_meta("is_ko", false):
		boss.material = _boss_rune_mat
		_apply_unit_idle_breathe(boss, 6)


func apply_roster_skins(alt_skins: bool) -> void:
	use_alt_skins = alt_skins
	_apply_real_squad_roster()
	_update_presenter_labels()


func trigger_ko_target(which: String) -> void:
	SFX.play("ko_drop")
	var target: Sprite2D = null
	if which == "hero":
		for h in heroes:
			if h.visible and not h.get_meta("is_ko", false):
				target = h
				break
	elif which == "boss":
		if not boss.visible:
			set_formation("3v_boss")
		target = boss
	else:
		for e in enemies:
			if e.visible and not e.get_meta("is_ko", false):
				target = e
				break
	if target == null:
		return
	_play_ko(target)


func _sync_contact_shadow(u: Sprite2D) -> void:
	if not is_instance_valid(u) or not u.has_node("ContactShadow"):
		return
	var cs := u.get_node("ContactShadow") as Polygon2D
	if u == boss:
		cs.scale = Vector2(1.45, 1.0)
	else:
		var sx := maxf(0.01, u.scale.x)
		var sy := maxf(0.01, u.scale.y)
		var base_x := 0.87 if u in heroes else 1.0
		cs.scale = Vector2(base_x * (float(ZOOM) / sx), float(ZOOM) / sy)


func _load_or_make_tombstone_tex() -> Texture2D:
	if ResourceLoader.exists(HERO_TOMBSTONE_PATH):
		return load(HERO_TOMBSTONE_PATH) as Texture2D
	# TODO: replace with res://roster/assets/hero_tombstone.png once copied into worktree-anti
	var img := Image.create(24, 28, false, Image.FORMAT_RGBA8)
	var ink := Color("#261B1A")
	var dark := Color("#545B66")
	var mid := Color("#7E8794")
	var hi := Color("#B4BCC8")
	var moss := Color("#6E9448")
	# Rounded stone headstone silhouette + plinth base
	for y in range(4, 25):
		for x in range(4, 20):
			if y < 9 and ((x - 11.5) * (x - 11.5) / 52.0 + (y - 9.0) * (y - 9.0) / 28.0) > 1.0:
				continue
			img.set_pixel(x, y, mid)
	for x in range(2, 22):
		for y in range(23, 27):
			img.set_pixel(x, y, dark)
	# Top-left highlight + right shading + carved cross + moss accent
	for y in range(6, 23):
		img.set_pixel(6, y, hi)
		img.set_pixel(17, y, dark)
	for y in range(10, 19):
		img.set_pixel(11, y, dark)
		img.set_pixel(12, y, dark)
	for x in range(8, 16):
		img.set_pixel(x, 13, dark)
	for pt in [Vector2i(8, 6), Vector2i(9, 6), Vector2i(7, 7), Vector2i(16, 22), Vector2i(17, 22)]:
		img.set_pixel(pt.x, pt.y, moss)
	# 1 px dark espresso outline
	var copy := img.duplicate() as Image
	for y in range(1, 27):
		for x in range(1, 23):
			if copy.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if copy.get_pixel(x + d.x, y + d.y).a > 0.5:
					img.set_pixel(x, y, ink)
					break
	return ImageTexture.create_from_image(img)


func _create_hero_tombstone(hero: Sprite2D) -> void:
	var tomb := Sprite2D.new()
	tomb.name = "%sTombstone" % hero.name
	tomb.texture = _tombstone_tex
	tomb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tomb.scale = Vector2.ONE * float(ZOOM)
	tomb.offset = Vector2(0, -_tombstone_tex.get_height() * 0.5 + 3.0)
	tomb.visible = false
	# Exact same UnitHarmony.gdshader rim & ambient lighting as Heroes
	var harm_mat := ShaderMaterial.new()
	harm_mat.shader = preload("res://UnitHarmony.gdshader")
	tomb.material = harm_mat
	# Exact same Cast.gdshader projected silhouette shadow as grounding.gd (no round contact oval underneath)
	var cast := Sprite2D.new()
	cast.name = "ForwardCastShadow"
	cast.texture = _tombstone_tex
	cast.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cast.show_behind_parent = true
	cast.offset = tomb.offset
	var cast_mat := ShaderMaterial.new()
	cast_mat.shader = preload("res://Cast.gdshader")
	cast_mat.set_shader_parameter("modular", false)
	cast.material = cast_mat
	cast.transform = Transform2D(Vector2(0.92, 0.0), Vector2(-0.70, 0.235), Vector2.ZERO)
	tomb.add_child(cast)
	add_child(tomb)
	_hero_tombstones[hero] = tomb
	_sync_tombstone_lighting(tomb)


func _sync_tombstone_lighting(tomb: Sprite2D) -> void:
	if not is_instance_valid(tomb) or not $Village.zone:
		return
	var z: ZoneLightingPreset = $Village.zone
	if tomb.material is ShaderMaterial:
		var mat := tomb.material as ShaderMaterial
		mat.set_shader_parameter("enabled", true)
		mat.set_shader_parameter("rim", z.rim)
		mat.set_shader_parameter("shade", z.shadow_color)
	var cast := tomb.get_node_or_null("ForwardCastShadow") as Sprite2D
	if cast:
		cast.modulate = z.shadow_color
		if cast.material is ShaderMaterial:
			(cast.material as ShaderMaterial).set_shader_parameter("modular", $Village.modular)


func _play_ko(u: Sprite2D, start_delay: float = 0.0) -> void:
	if not is_instance_valid(u) or u.get_meta("is_dead", false) or u.get_meta("is_ko", false):
		return
	u.set_meta("is_dead", true)
	u.set_meta("is_ko", true)

	# Immediately cancel idle breathing, AnimationPlayer, and any lingering action driver
	UNIT_MOTION.stop(u)
	if u.has_node("AnimationPlayer"):
		u.get_node("AnimationPlayer").stop()
	var old_act := u.get_node_or_null("_UnitActionPlayer")
	if old_act:
		u.remove_child(old_act)
		old_act.queue_free()
	if _ko_tweens.has(u):
		var old_tw: Tween = _ko_tweens[u]
		if old_tw and old_tw.is_valid():
			old_tw.kill()

	# Hide HP bar, Intent badge, and ActiveTurnRing immediately on lethal hit
	if u.has_node("Overlay/Intent"):
		u.get_node("Overlay/Intent").visible = false
	if u.has_node("Overlay/HP"):
		u.get_node("Overlay/HP").visible = false
	_unit_hp[u] = 0
	_unit_block[u] = 0
	_set_unit_hp_ratio(u, 0.0)

	var is_hero := u in heroes
	if is_hero and _active_turn_ring and (_all_visible_heroes_ko() or _active_turn_ring.position.distance_to(u.position) < 40.0):
		_active_turn_ring.visible = false

	# Snapshot original visuals so RETRY / NEXT STAGE restores cleanly
	if not _ko_saved_visuals.has(u):
		var cs_scale := Vector2.ONE
		if u.has_node("ContactShadow"):
			cs_scale = (u.get_node("ContactShadow") as Node2D).scale
		_ko_saved_visuals[u] = {
			"texture": u.texture,
			"hframes": u.hframes,
			"vframes": u.vframes,
			"frame": u.frame,
			"offset": u.offset,
			"scale": u.scale,
			"position": u.position,
			"region_enabled": u.region_enabled,
			"cs_scale": cs_scale,
		}

	# Resolve dedicated 4-frame KO strip if available (played ONCE, no loop)
	var ko_tex: Texture2D = null
	var ko_off := Vector2(0.0, -23.0)
	var ko_frames := [0, 1, 2, 3]
	var h_idx := heroes.find(u)
	if h_idx >= 0 and ResourceLoader.exists(HERO_KO_PATHS[h_idx]):
		ko_tex = load(HERO_KO_PATHS[h_idx]) as Texture2D
		ko_off = Vector2(0.0, -23.0)
	elif u == enemies[0]:
		ko_tex = MOB1_KO_STRIP
		ko_frames = [0, 1, 2] # F2 & F3 nearly identical -> crisp 3-step collapse
	elif u == enemies[1]:
		ko_tex = MOB2_KO_STRIP
	elif u == enemies[2]:
		ko_tex = MOB3_KO_STRIP
	elif u == boss:
		ko_tex = BOSS_KO_STRIP
		ko_off = Vector2(0.0, -29.5)

	var home_pos := u.position
	var tw := create_tween()
	_ko_tweens[u] = tw
	if start_delay > 0.0:
		tw.tween_interval(start_delay)

	# 1. White-red lethal impact flash + isometric knockback recoil
	var recoil_vec := Vector2(-18.0, 10.0) if is_hero else Vector2(14.0, -8.0)
	var recoil_dur := 0.10 if is_hero else 0.08
	tw.tween_callback(func() -> void:
		if not is_instance_valid(u) or not u.get_meta("is_dead", false):
			return
		u.material = null
		u.modulate = Color(2.1, 0.78, 0.78, 1.0)
		SFX.play("ko_drop")
	)
	tw.tween_property(u, "position", (home_pos + recoil_vec).round(), recoil_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 2. Collapse onto the stone floor (dedicated 4-frame KO strip played once, or procedural tip-over fallback)
	var corpse_tint := Color(0.56, 0.52, 0.60, 0.94) if is_hero else Color(0.58, 0.54, 0.60, 0.96)
	if ko_tex != null:
		var step_dur := (0.28 if is_hero else 0.24) / float(maxi(1, ko_frames.size() - 1))
		tw.tween_callback(func() -> void:
			if not is_instance_valid(u) or not u.get_meta("is_dead", false):
				return
			u.region_enabled = false
			u.texture = ko_tex
			u.hframes = 4
			u.vframes = 1
			u.offset = ko_off
			u.scale = Vector2.ONE * float(ZOOM)
			u.rotation_degrees = 0.0
			u.frame = ko_frames[0]
			_sync_contact_shadow(u)
			# Run tint transition on independent tween so frame stepping is never delayed
			var ctw := create_tween()
			ctw.tween_property(u, "modulate", corpse_tint, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		)
		for fi in range(1, ko_frames.size()):
			var f_val: int = ko_frames[fi]
			tw.tween_interval(step_dur)
			tw.tween_callback(func() -> void:
				if not is_instance_valid(u) or not u.get_meta("is_dead", false):
					return
				u.frame = f_val
				if f_val == ko_frames[ko_frames.size() - 1]:
					_fx.spawn_ko_dust(u.position, u == boss)
					if is_hero and u.has_node("ContactShadow"):
						var cs := u.get_node("ContactShadow") as Node2D
						cs.scale = Vector2(cs.scale.x * 1.18, cs.scale.y * 0.72)
			)
	else:
		# Procedural HD-2D tip-over fallback around foot anchor
		var fall_deg := -82.0 if is_hero else 80.0
		var fall_dur := 0.32 if is_hero else 0.28
		tw.tween_property(u, "rotation_degrees", fall_deg, fall_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(u, "modulate", corpse_tint, fall_dur)
		tw.tween_callback(func() -> void:
			if is_instance_valid(u) and u.get_meta("is_dead", false):
				_fx.spawn_ko_dust(u.position, u == boss)
		)

	# 3. Post-collapse resolution:
	# - Heroes: hold fallen pose briefly (~0.22s) -> dissolve Hero -> materialize lit & shadowed stone tombstone
	# - Monsters/Boss: 2 crisp blinks -> dissolve alpha -> 0 -> hide sprite & contact shadow
	if is_hero:
		tw.tween_interval(0.22)
		tw.tween_property(u, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
		if u.has_node("ContactShadow"):
			tw.parallel().tween_property(u.get_node("ContactShadow"), "modulate:a", 0.0, 0.20)
		tw.tween_callback(func() -> void:
			if not is_instance_valid(u) or not u.get_meta("is_dead", false):
				return
			_fx.spawn_ko_dust(home_pos, false)
			u.visible = false
			u.modulate = Color.WHITE
			if u.has_node("ContactShadow"):
				var cs := u.get_node("ContactShadow") as CanvasItem
				cs.visible = false
				cs.modulate.a = 1.0
			if u.has_node("Overlay"):
				u.get_node("Overlay").visible = false
				u.get_node("Overlay").modulate.a = 1.0
			if _hero_tombstones.has(u):
				var tomb: Sprite2D = _hero_tombstones[u]
				tomb.position = home_pos.round()
				tomb.scale = Vector2(float(ZOOM), float(ZOOM) * 0.84)
				tomb.modulate = Color(1.0, 1.0, 1.0, 0.0)
				_sync_tombstone_lighting(tomb)
				tomb.visible = true
				var ttw := create_tween().set_parallel(true)
				ttw.tween_property(tomb, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
				ttw.tween_property(tomb, "scale", Vector2.ONE * float(ZOOM), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
	else:
		tw.tween_interval(0.06)
		tw.tween_property(u, "modulate:a", 0.32, 0.05)
		tw.tween_property(u, "modulate:a", 0.88, 0.05)
		tw.tween_property(u, "modulate:a", 0.32, 0.05)
		tw.tween_property(u, "modulate:a", 0.82, 0.05)
		tw.tween_property(u, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
		if u.has_node("ContactShadow"):
			tw.parallel().tween_property(u.get_node("ContactShadow"), "modulate:a", 0.0, 0.28)
		tw.tween_callback(func() -> void:
			if not is_instance_valid(u) or not u.get_meta("is_dead", false):
				return
			u.visible = false
			if u.has_node("ContactShadow"):
				var cs := u.get_node("ContactShadow") as CanvasItem
				cs.visible = false
				cs.modulate.a = 1.0
			if u.has_node("Overlay"):
				u.get_node("Overlay").visible = false
				u.get_node("Overlay").modulate.a = 1.0
			u.modulate = Color.WHITE
		)


func revive_all(play_intro: bool = false) -> void:
	_abort_active_combat_and_vfx()
	_hide_result_overlay()
	_battle_ended = false
	showcase_busy = false
	for tomb in _hero_tombstones.values():
		tomb.visible = false
	for u in heroes + enemies + [boss]:
		UNIT_ACTION._reset(u)
		UNIT_MOTION.stop(u)
		u.set_meta("is_dead", false)
		u.set_meta("is_ko", false)
		if _ko_saved_visuals.has(u):
			var sv: Dictionary = _ko_saved_visuals[u]
			u.region_enabled = sv["region_enabled"]
			u.texture = sv["texture"]
			u.hframes = sv["hframes"]
			u.vframes = sv["vframes"]
			u.frame = sv["frame"]
			u.offset = sv["offset"]
			u.scale = sv["scale"]
			u.position = sv["position"]
			if u.has_node("ContactShadow"):
				(u.get_node("ContactShadow") as Node2D).scale = sv["cs_scale"]
		u.rotation_degrees = 0.0
		u.modulate = Color.WHITE
		u.material = _boss_rune_mat if u == boss else _unit_base_mats.get(u, u.material)
		if u.has_node("ContactShadow"):
			var cs := u.get_node("ContactShadow") as CanvasItem
			cs.visible = true
			cs.modulate.a = 1.0
		if u.has_node("Overlay"):
			u.get_node("Overlay").visible = true
			u.get_node("Overlay").modulate.a = 1.0
	_ko_saved_visuals.clear()
	if get_tree().has_meta("pending_formation"):
		formation = str(get_tree().get_meta("pending_formation"))
		get_tree().remove_meta("pending_formation")
	set_formation(formation)
	if play_intro:
		_play_battle_intro()


func _cycle_biome() -> void:
	var order := ["oakhaven_village", "sporecap_grove", "ashen_ruins", "verdant_sanctum", "skirmish_roadside"]
	var idx := (order.find(_active_biome) + 1) % order.size()
	apply_stage_biome(order[idx])


func _rebuild_biome_props(biome_id: String) -> void:
	for c in _biome_back_props.get_children():
		c.queue_free()
	for c in _biome_front_props.get_children():
		c.queue_free()
	if not BIOME_PROP_LAYOUT.has(biome_id):
		_biome_props_layer.visible = false
		return
	var has_custom_arena := biome_id != "oakhaven_village" and ResourceLoader.exists(BIOME_ARENA_TEXTURES.get(biome_id, ""))
	_biome_props_layer.visible = true
	for item in BIOME_PROP_LAYOUT[biome_id]:
		var layer_name: String = item[0]
		# Hold back rear props until dedicated biome arena PNG arrives from Codex
		if layer_name == "back" and not has_custom_arena:
			continue
		var tex_path: String = item[1]
		var pos: Vector2 = item[2]
		if not ResourceLoader.exists(tex_path):
			continue
		var tex := load(tex_path) as Texture2D
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = pos
		sp.scale = Vector2.ONE * float(ZOOM)
		if tex_path.ends_with("hanging_vine_mushrooms.png"):
			sp.offset = Vector2(0, tex.get_height() * 0.25)
		else:
			sp.offset = Vector2(0, -tex.get_height() * 0.5 + 2.0)
			var sh := $Mob.get_node("ContactShadow").duplicate() as Polygon2D
			sh.show_behind_parent = true
			sh.z_index = -1
			sh.color = Color("#18121a", 0.34)
			sh.scale = Vector2(tex.get_width() / 32.0, 0.72)
			sp.add_child(sh)
		if layer_name == "front":
			_biome_front_props.add_child(sp)
		else:
			_biome_back_props.add_child(sp)


func _configure_biome_ground(biome_id: String) -> void:
	# Keep BiomeGroundLayer permanently OFF (no tinted ground wash/mask on cobblestone)
	if _biome_ground_layer:
		_biome_ground_layer.visible = false
	# Auto-swap $Village/FullShell island texture to env_002_sporecap_grove.png / env_003_ashen_ruins.png once delivered
	var shell := $Village/FullShell.get_node_or_null("env_001_plinth_v001") as Sprite2D
	if shell:
		var target_path: String = BIOME_ARENA_TEXTURES.get(biome_id, BIOME_ARENA_TEXTURES["oakhaven_village"])
		if not ResourceLoader.exists(target_path):
			target_path = BIOME_ARENA_TEXTURES["oakhaven_village"]
		if ResourceLoader.exists(target_path):
			var tex := load(target_path) as Texture2D
			shell.texture = tex
			shell.offset.y = -tex.get_height() * 0.5
			var target_h := 861.0 * 1.66
			shell.scale = Vector2.ONE * (target_h / maxf(1.0, float(tex.get_height())))


func apply_stage_biome(biome_id: String) -> void:
	_active_biome = biome_id
	if _biome_ground_layer:
		_biome_ground_layer.visible = false
	ARENA_LOADER.load_biome(self, biome_id)
	_init_stage_combat_stats()
	_sync_stage_bgm()


func _sync_stage_bgm() -> void:
	var track := "boss" if (_active_biome == "verdant_sanctum" or formation == "3v_boss") else "battle"
	BGM.play_track(track)


func _stage_display_name() -> String:
	match _active_biome:
		"oakhaven_village":
			return "Oakhaven Village"
		"sporecap_grove":
			return "Sporecap Grove"
		"ashen_ruins":
			return "Ashen Ruins"
		"verdant_sanctum":
			return "Verdant Sanctum · Boss"
		_:
			return "Roadside Skirmish"


func _stop_battle_intro() -> void:
	is_intro_playing = false
	if _intro_banner and is_instance_valid(_intro_banner):
		if _intro_banner.has_method("cancel_and_cleanup"):
			_intro_banner.cancel_and_cleanup()
		_intro_banner.queue_free()
	_intro_banner = null


func _play_battle_intro() -> void:
	_stop_battle_intro()
	is_intro_playing = true
	if _active_turn_ring:
		_active_turn_ring.visible = false
	var banner := BATTLE_INTRO_SCRIPT.new()
	banner.name = "BattleIntroBanner"
	$HUD.add_child(banner)
	_intro_banner = banner
	banner.play_intro(_stage_display_name(), _stage_cam, func() -> void:
		_intro_banner = null
		is_intro_playing = false
		if not _battle_ended:
			_sync_turn_ui(false)
	)


func _abort_active_combat_and_vfx() -> void:
	_stop_battle_intro()
	if _active_combat_tw and _active_combat_tw.is_valid():
		_active_combat_tw.kill()
	_active_combat_tw = null
	for u in _ko_tweens.keys():
		var tw: Tween = _ko_tweens[u]
		if tw and tw.is_valid():
			tw.kill()
	_ko_tweens.clear()
	if _fx and is_instance_valid(_fx):
		HERO_SKILL_VFX.clear_all(_fx)
		_fx.clear_all()
	showcase_busy = false


func _init_stage_combat_stats() -> void:
	# Balanced Demo Combat:
	# - Heroes: 24 / 20 / 22 HP
	# - Map 1-3: 10-14 HP enemies, 3-5 dmg (~2-turn victory showcasing full enemy & hero Codex VFX)
	# - Map 4 (Boss): Boss 75 HP (ALL 99 red lethal intent), escorts 18 HP (4 dmg clamped >= 1 HP)
	var h_max := [24, 20, 22]
	for i in range(heroes.size()):
		var h: Sprite2D = heroes[i]
		_unit_max_hp[h] = h_max[i] if i < h_max.size() else 22
		_unit_hp[h] = _unit_max_hp[h]
		_unit_block[h] = 0
		_set_unit_hp_ratio(h, 1.0)

	var is_boss_stage := (formation == "3v_boss" or _active_biome == "verdant_sanctum")
	var e_hp := [11, 11, 10]
	var e_dmg := [4, 4, 3]
	if is_boss_stage:
		e_hp = [18, 18, 18]
		e_dmg = [4, 4, 4]
	elif _active_biome == "sporecap_grove":
		e_hp = [12, 13, 11]
		e_dmg = [4, 5, 4]
	elif _active_biome == "ashen_ruins":
		e_hp = [13, 14, 12]
		e_dmg = [5, 5, 4]

	for i in range(enemies.size()):
		var e: Sprite2D = enemies[i]
		_unit_max_hp[e] = e_hp[i]
		_unit_hp[e] = e_hp[i]
		_unit_block[e] = 0
		_enemy_dmg[e] = e_dmg[i]
		_set_unit_hp_ratio(e, 1.0)
		if e.has_node("Overlay/Intent"):
			var intent := e.get_node("Overlay/Intent") as Control
			intent.set("intent_type", "attack")
			intent.set("custom_text", "")
			intent.set("critical_style", false)
			intent.set("value", e_dmg[i])

	_unit_max_hp[boss] = 75
	_unit_hp[boss] = 75
	_unit_block[boss] = 0
	_enemy_dmg[boss] = 99
	_set_unit_hp_ratio(boss, 1.0)
	if boss.has_node("Overlay/Intent"):
		var b_int := boss.get_node("Overlay/Intent") as Control
		b_int.set("intent_type", "attack")
		b_int.set("value", 99)
		b_int.set("custom_text", "ALL 99")
		b_int.set("critical_style", true)


func _deal_damage(target: Sprite2D, raw_dmg: int, pierce_block: bool = false, min_hp: int = 0, ko_delay: float = 0.0) -> int:
	if not is_instance_valid(target) or target.get_meta("is_ko", false) or target.get_meta("is_dead", false):
		return 0
	var dmg := raw_dmg
	if not pierce_block:
		var blk := int(_unit_block.get(target, 0))
		if blk > 0:
			var absorbed := mini(blk, dmg)
			_unit_block[target] = blk - absorbed
			dmg -= absorbed
	var max_hp := maxi(1, int(_unit_max_hp.get(target, 20)))
	var cur_hp := int(_unit_hp.get(target, max_hp))
	var next_hp := maxi(min_hp, cur_hp - dmg)
	_unit_hp[target] = next_hp
	_set_unit_hp_ratio(target, float(next_hp) / float(max_hp))
	if next_hp <= 0:
		_play_ko(target, ko_delay)
	return dmg


func _heal_unit(target: Sprite2D, amount: int) -> void:
	if not is_instance_valid(target) or target.get_meta("is_ko", false):
		return
	var max_hp := maxi(1, int(_unit_max_hp.get(target, 20)))
	var cur_hp := int(_unit_hp.get(target, max_hp))
	var next_hp := mini(max_hp, cur_hp + amount)
	_unit_hp[target] = next_hp
	_set_unit_hp_ratio(target, float(next_hp) / float(max_hp))
	_pulse_hp_bar(target)


func _all_visible_enemies_ko() -> bool:
	var any_enemy := false
	for e in enemies + [boss]:
		if e.visible or e.get_meta("is_ko", false):
			if (e == boss and formation == "3v_boss") or (e in enemies and ((formation == "3v_boss" and enemies.find(e) < 2) or formation != "3v_boss")):
				any_enemy = true
				if not e.get_meta("is_ko", false):
					return false
	return any_enemy


func _all_visible_heroes_ko() -> bool:
	for h in heroes:
		if (h == heroes[0] or formation.begins_with("3v")) and not h.get_meta("is_ko", false):
			return false
	return true


func _hide_result_overlay() -> void:
	if _result_overlay and is_instance_valid(_result_overlay):
		_result_overlay.queue_free()
		_result_overlay = null


func _go_scene_clean(scene_path: String) -> void:
	_abort_active_combat_and_vfx()
	_hide_result_overlay()
	get_tree().change_scene_to_file(scene_path)


func _show_battle_result(is_victory: bool) -> void:
	_hide_result_overlay()
	_battle_ended = true
	showcase_busy = true
	if is_victory:
		Profile.get_profile().mark_stage_cleared(_active_biome)
	if _active_turn_ring:
		_active_turn_ring.visible = false

	var ov := Control.new()
	ov.name = "BattleResultOverlay"
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.z_index = 60
	ov.modulate.a = 0.0
	$HUD.add_child(ov)
	_result_overlay = ov
	var fade_in := create_tween()
	fade_in.tween_property(ov, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.06, 0.09, 0.74)
	ov.add_child(dim)

	var card_h := 480.0 if is_victory else 590.0
	var box := PanelContainer.new()
	box.position = Vector2(120.0, (1920.0 - card_h) * 0.5)
	box.size = Vector2(840.0, card_h)
	box.add_theme_stylebox_override("panel", UI_STYLE.make_modal_panel_style(UI_STYLE.GOLD))
	ov.add_child(box)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	box.add_child(vb)

	var title := Label.new()
	title.text = "VICTORY" if is_victory else "DEFEAT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SOC_THEME.apply_font(title, 64)
	title.add_theme_color_override("font_color", Color("#FFD659") if is_victory else Color("#FF7366"))
	title.add_theme_color_override("font_outline_color", Color("#1B1416"))
	title.add_theme_constant_override("outline_size", 6)
	vb.add_child(title)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SOC_THEME.apply_font(sub, 24)
	sub.add_theme_color_override("font_color", UI_STYLE.IVORY)
	if is_victory:
		sub.text = "Stage Cleared! Your party advances deeper into the realm."
	else:
		sub.text = "The Verdant Warden overwhelmed your party.\nSummon stronger skins or awaken heroes in Collection!"
	vb.add_child(sub)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(UI_STYLE.GOLD, 0.72)
	vb.add_child(rule)

	if is_victory:
		var b_next := _make_result_btn("NEXT STAGE", "crimson")
		b_next.pressed.connect(func() -> void:
			SFX.play("ui_click")
			_advance_to_next_stage()
		)
		vb.add_child(b_next)
		var b_map := _make_result_btn("WORLD MAP", "navy")
		b_map.pressed.connect(func() -> void:
			SFX.play("ui_click")
			_go_scene_clean("res://WorldMap.tscn")
		)
		vb.add_child(b_map)
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 20)
		grid.add_theme_constant_override("v_separation", 18)
		vb.add_child(grid)

		var b_retry := _make_result_btn("RETRY", "crimson")
		b_retry.pressed.connect(func() -> void:
			SFX.play("ui_click")
			revive_all(true)
		)
		grid.add_child(b_retry)

		var b_sum := _make_result_btn("SUMMON", "slate")
		b_sum.pressed.connect(func() -> void:
			SFX.play("ui_click")
			_go_scene_clean("res://GachaShowcase.tscn")
		)
		grid.add_child(b_sum)

		var b_col := _make_result_btn("COLLECTION", "slate")
		b_col.pressed.connect(func() -> void:
			SFX.play("ui_click")
			_go_scene_clean("res://SkinCollection.tscn")
		)
		grid.add_child(b_col)

		var b_wmap := _make_result_btn("WORLD MAP", "navy")
		b_wmap.pressed.connect(func() -> void:
			SFX.play("ui_click")
			_go_scene_clean("res://WorldMap.tscn")
		)
		grid.add_child(b_wmap)


func _make_result_btn(txt: String, kind: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(340, 82)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match kind:
		"crimson":
			UI_STYLE.apply_primary_crimson(b, 26, true)
		"slate":
			UI_STYLE.apply_secondary_navy(b, 25, true, true)
		_:
			UI_STYLE.apply_secondary_navy(b, 25, false, true)
	return b


func _advance_to_next_stage() -> void:
	var next_biome := "sporecap_grove"
	var next_form := "3v3"
	match _active_biome:
		"oakhaven_village", "skirmish_roadside":
			next_biome = "sporecap_grove"
			next_form = "3v3"
		"sporecap_grove":
			next_biome = "ashen_ruins"
			next_form = "3v3"
		"ashen_ruins":
			next_biome = "verdant_sanctum"
			next_form = "3v_boss"
		_:
			_go_scene_clean("res://WorldMap.tscn")
			return
	_hide_result_overlay()
	_battle_ended = false
	_active_biome = next_biome
	formation = next_form
	revive_all(false)
	apply_stage_biome(next_biome)
	_play_battle_intro()


func _on_presenter_toggle_light() -> void:
	$Village.zone = $Village.SUNSET if $Village.zone == $Village.DAY else $Village.DAY
	$Village.apply_light()
	for tomb in _hero_tombstones.values():
		_sync_tombstone_lighting(tomb)
	_update_presenter_labels()


func _on_presenter_toggle_skin() -> void:
	apply_roster_skins(not use_alt_skins)


func _on_presenter_toggle_squad() -> void:
	set_formation("3v_boss" if formation != "3v_boss" else "3v3")


func _on_presenter_reset() -> void:
	_fx.clear_all()
	HERO_SKILL_VFX.clear_all(_fx)
	showcase_busy = false
	$Village.zone = $Village.DAY
	$Village.apply_light()
	revive_all()
	set_formation("1v3")
	apply_roster_skins(false)
	$HUD/Dock.reset_hand()


func _update_presenter_labels() -> void:
	if _presenter_bar:
		_presenter_bar.update_labels($Village.zone == $Village.SUNSET, use_alt_skins, formation == "3v_boss")


func _set_unit_hp_ratio(u: Sprite2D, ratio: float) -> void:
	_hp_ratios[u] = clampf(ratio, 0.0, 1.0)
	if u.has_node("Overlay/HP/Fill"):
		var bar := u.get_node("Overlay/HP") as ColorRect
		var fill := bar.get_node("Fill") as ColorRect
		var w := maxf(0.0, (bar.size.x - 6.0) * _hp_ratios[u])
		fill.size.x = w
		fill.size.y = bar.size.y - 6.0
		if fill.has_node("Shine"):
			var shine := fill.get_node("Shine") as ColorRect
			shine.size.x = w
		if bar.has_node("HpText"):
			var lbl := bar.get_node("HpText") as Label
			var mx := int(_unit_max_hp.get(u, 20))
			var cur := int(_unit_hp.get(u, roundi(float(mx) * _hp_ratios[u])))
			var blk := int(_unit_block.get(u, 0))
			lbl.text = "%d/%d (+%d)" % [cur, mx, blk] if blk > 0 else "%d/%d" % [cur, mx]


func _pulse_hp_bar(u: Sprite2D) -> void:
	if not u.has_node("Overlay/HP"):
		return
	var bar := u.get_node("Overlay/HP") as ColorRect
	var tw := create_tween()
	tw.tween_property(bar, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.10)
	tw.tween_property(bar, "modulate", Color.WHITE, 0.22)


func _first_alive_enemy() -> Sprite2D:
	if boss.visible and not boss.get_meta("is_ko", false):
		return boss
	for e in enemies:
		if e.visible and not e.get_meta("is_ko", false):
			return e
	return null


func _on_dock_cast_requested(card_type: String, _cost: int) -> void:
	if showcase_busy or is_intro_playing or _battle_ended or _waiting_end_turn or _turn_actions_left <= 0:
		return
	SFX.play("card_pick")
	match card_type:
		"attack":
			_cast_aurelia_attack(false)
		"heavy":
			_cast_aurelia_attack(true)
		"guard":
			_cast_guard_and_cael()
		"skill", "lantern":
			_cast_heal_veyra()
		"ward":
			_cast_veyra_ward()
		"radiance":
			_cast_veyra_radiance()
		"shot":
			_cast_cael_shot(false)
		"mark":
			_cast_cael_mark()
		"volley":
			_cast_cael_shot(true)


func _make_active_turn_ring() -> Node2D:
	var ring := Node2D.new()
	ring.name = "ActiveTurnRing"
	ring.z_index = -2
	ring.visible = false
	# Soft antique-gold double ellipse under the active Hero's feet
	var fill := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(32):
		var a := TAU * float(i) / 32.0
		pts.append(Vector2(cos(a) * 86.0, sin(a) * 32.0))
	fill.polygon = pts
	fill.color = Color("#D9B25F", 0.45)
	ring.add_child(fill)

	var line := Line2D.new()
	var lpts := pts.duplicate()
	lpts.append(pts[0])
	line.points = lpts
	line.width = 4.5
	line.default_color = Color("#FFE38A", 1.0)
	ring.add_child(line)

	var inner := Line2D.new()
	var ipts := PackedVector2Array()
	for i in range(33):
		var a := TAU * float(i) / 32.0
		ipts.append(Vector2(cos(a) * 68.0, sin(a) * 24.0))
	inner.points = ipts
	inner.width = 2.5
	inner.default_color = Color("#FFF4CE", 0.72)
	ring.add_child(inner)
	return ring


func _start_new_player_round(animate: bool = false) -> void:
	if _battle_ended:
		return
	for h in heroes:
		_unit_block[h] = 0
		if _unit_max_hp.has(h):
			_set_unit_hp_ratio(h, float(_unit_hp.get(h, 0)) / float(maxi(1, int(_unit_max_hp[h]))))
	_turn_queue.clear()
	for i in range(heroes.size()):
		if heroes[i].visible and not heroes[i].get_meta("is_ko", false):
			_turn_queue.append(i)
	_turn_cursor = 0
	_turn_actions_max = maxi(1, _turn_queue.size())
	_turn_actions_left = _turn_queue.size()
	_waiting_end_turn = _turn_queue.is_empty()
	_sync_turn_ui(animate)


func _complete_hero_action() -> void:
	showcase_busy = false
	if _fx and _fx.has_method("fade_out_heal_shafts"):
		_fx.fade_out_heal_shafts()
	if _all_visible_enemies_ko():
		_battle_ended = true
		showcase_busy = true
		if _active_turn_ring:
			_active_turn_ring.visible = false
		if $HUD/Dock.has_method("set_turn_state"):
			$HUD/Dock.set_turn_state($HUD/Dock.active_hero_id, 0, _turn_actions_max, false, false)
		var vtw := create_tween()
		_active_combat_tw = vtw
		vtw.tween_interval(0.95)
		vtw.tween_callback(func() -> void:
			HERO_SKILL_VFX.clear_all(_fx)
			_fx.clear_all()
			_show_battle_result(true)
		)
		return
	_turn_actions_left = maxi(0, _turn_actions_left - 1)
	_turn_cursor += 1
	while _turn_cursor < _turn_queue.size():
		var hi := _turn_queue[_turn_cursor]
		if heroes[hi].visible and not heroes[hi].get_meta("is_ko", false):
			break
		_turn_cursor += 1
	if _turn_actions_left <= 0 or _turn_cursor >= _turn_queue.size() or _first_alive_enemy() == null:
		_turn_actions_left = 0
		_waiting_end_turn = true
	_sync_turn_ui(true)


func _sync_turn_ui(animate: bool) -> void:
	var hero_ids := ["hero_001", "hero_002", "hero_003"]
	if _waiting_end_turn or _turn_cursor >= _turn_queue.size() or _turn_actions_left <= 0:
		if _active_turn_ring:
			_active_turn_ring.visible = false
		var last_hid: String = $HUD/Dock.active_hero_id
		if $HUD/Dock.has_method("set_turn_state"):
			$HUD/Dock.set_turn_state(last_hid, 0, _turn_actions_max, true, false)
		return
	var active_idx := _turn_queue[_turn_cursor]
	var hid: String = hero_ids[clampi(active_idx, 0, hero_ids.size() - 1)]
	if $HUD/Dock.has_method("set_turn_state"):
		$HUD/Dock.set_turn_state(hid, _turn_actions_left, _turn_actions_max, false, animate)
	if _active_turn_ring:
		_active_turn_ring.visible = not is_intro_playing
		_active_turn_ring.position = heroes[active_idx].position + Vector2(0.0, 2.0)


func _cast_veyra_ward() -> void:
	showcase_busy = true
	SFX.play("lantern_heal")
	for h in heroes:
		if h.visible and not h.get_meta("is_ko", false):
			_fx.spawn_barrier(h.position, 0.55)
			_fx.spawn_pop(h.position + Vector2(0, -210), "+6 WARD", Color("#8AE8FF"), 30)
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(_complete_hero_action)


func _cast_veyra_radiance() -> void:
	var veyra: Sprite2D = heroes[1] if heroes.size() > 1 and heroes[1].visible else heroes[0]
	showcase_busy = true
	var allies := PackedVector2Array()
	for h in heroes:
		if h.visible and not h.get_meta("is_ko", false):
			allies.append(h.position + Vector2(0, -110))
	if not veyra.get_meta("is_ko", false) and ResourceLoader.exists(HERO2_CAST_PATH):
		UNIT_MOTION.stop(veyra)
		var orig_tex := veyra.texture
		var orig_hf := veyra.hframes
		var orig_f := veyra.frame
		var orig_off := veyra.offset
		var orig_scale := veyra.scale
		var cast_tex := load(HERO2_CAST_PATH) as Texture2D
		veyra.texture = cast_tex
		veyra.scale = Vector2.ONE * ZOOM
		_sync_contact_shadow(veyra)
		veyra.hframes = 4
		veyra.offset = Vector2(0, 3.0 - cast_tex.get_height() * 0.5)
		veyra.frame = 0
		var tw := create_tween()
		tw.tween_interval(0.11)
		tw.tween_callback(func() -> void: veyra.frame = 1)
		tw.tween_interval(0.11)
		tw.tween_callback(func() -> void:
			veyra.frame = 2
			SFX.play("lantern_heal")
			var beams := PackedVector2Array()
			for target in enemies + [boss]:
				if target.visible and not target.get_meta("is_ko", false):
					beams.append(target.position + Vector2(0, -158 if target == boss else -105))
			HERO_SKILL_VFX.launch(_fx, "radiance", veyra.position + Vector2(92, -185), beams, 0.21)
			HERO_SKILL_VFX.spawn_veyra_lantern_cast(_fx, veyra.position + Vector2(92, -185), allies, func() -> void:
				for h in heroes:
					if h.visible and not h.get_meta("is_ko", false):
						_fx.spawn_heal(h.position + Vector2(0, -100))
						_fx.spawn_pop(h.position + Vector2(0, -210), "+4", Color("#9BFFCA"), 32)
						_heal_unit(h, 4)
				for foe in enemies + [boss]:
					if foe.visible and not foe.get_meta("is_ko", false):
						_fx.spawn_pop(foe.position + Vector2(0, -200), "-5", Color("#FFE066"), 36)
						_deal_damage(foe, 5)
						if not foe.get_meta("is_dead", false):
							_trigger_hit_react(foe, Vector2(0.8, -0.5), 55.0)
			)
		)
		tw.tween_interval(0.24)
		tw.tween_callback(func() -> void: veyra.frame = 3)
		tw.tween_interval(0.14)
		tw.tween_callback(func() -> void:
			veyra.texture = orig_tex
			veyra.hframes = orig_hf
			veyra.frame = orig_f
			veyra.offset = orig_off
			veyra.scale = orig_scale
			_sync_contact_shadow(veyra)
			_apply_unit_idle_breathe(veyra, 1)
			_complete_hero_action()
		)
	else:
		SFX.play("lantern_heal")
		_complete_hero_action()


func _cast_cael_mark() -> void:
	var foe := _first_alive_enemy()
	if foe == null:
		return
	showcase_busy = true
	SFX.play("ui_click")
	_fx.spawn_pop(foe.position + Vector2(0, -225), "MARKED", Color("#FF9E9E"), 32)
	var ring := Line2D.new()
	ring.width = 4.0
	ring.default_color = Color("#FF7A7A", 0.92)
	var pts := PackedVector2Array()
	for i in range(17):
		var a := TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * 38.0, sin(a) * 38.0))
	ring.points = pts
	ring.position = foe.position + Vector2(0, -110)
	_fx.add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector2(0.72, 0.72), 0.16).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.35)
	tw.tween_property(ring, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
		_complete_hero_action()
	)


func _cast_cael_shot(is_volley: bool) -> void:
	var cael: Sprite2D = heroes[2] if heroes.size() > 2 and heroes[2].visible else heroes[0]
	var foe := _first_alive_enemy()
	if foe == null or cael.get_meta("is_ko", false):
		return
	showcase_busy = true
	UNIT_MOTION.stop(cael)
	var orig_tex := cael.texture
	var orig_hf := cael.hframes
	var orig_f := cael.frame
	var orig_off := cael.offset
	var orig_scale := cael.scale
	if ResourceLoader.exists(HERO3_ATTACK_PATH):
		var atk_tex := load(HERO3_ATTACK_PATH) as Texture2D
		cael.texture = atk_tex
		cael.scale = Vector2.ONE * ZOOM
		_sync_contact_shadow(cael)
		cael.hframes = 4
		cael.offset = Vector2(0, 3.0 - atk_tex.get_height() * 0.5)
	cael.frame = 0
	var tw := create_tween()
	tw.tween_interval(0.10)
	tw.tween_callback(func() -> void: cael.frame = 1)
	tw.tween_interval(0.10)
	tw.tween_callback(func() -> void:
		cael.frame = 2
		var from_p := cael.position + Vector2(88, -150)
		var targets_list: Array[Sprite2D] = []
		if is_volley:
			for e in enemies + [boss]:
				if e.visible and not e.get_meta("is_ko", false):
					targets_list.append(e)
		else:
			targets_list.append(foe)
		for s in range(targets_list.size()):
			var dly := float(s) * 0.09
			var target_foe := targets_list[s]
			var stw := create_tween()
			if dly > 0.0:
				stw.tween_interval(dly)
			stw.tween_callback(func() -> void:
				if not is_instance_valid(target_foe) or target_foe.get_meta("is_ko", false):
					return
				SFX.play("arrow_release")
				var to_p := target_foe.position + Vector2(0, -108)
				var dmg_amt := 5 if is_volley else 6
				HERO_SKILL_VFX.spawn_cael_arrow(_fx, from_p, to_p, func() -> void:
					_fx.spawn_pop(target_foe.position + Vector2(0, -195), "-%d" % dmg_amt, Color("#8AE8FF"), 34)
					_deal_damage(target_foe, dmg_amt)
					if not target_foe.get_meta("is_dead", false):
						_trigger_hit_react(target_foe, Vector2(1.0, -0.5), 45.0)
				)
			)
	)
	tw.tween_interval(0.32 if is_volley else 0.16)
	tw.tween_callback(func() -> void: cael.frame = 3)
	tw.tween_interval(0.12)
	tw.tween_callback(func() -> void:
		cael.texture = orig_tex
		cael.hframes = orig_hf
		cael.frame = orig_f
		cael.offset = orig_off
		cael.scale = orig_scale
		_sync_contact_shadow(cael)
		_apply_unit_idle_breathe(cael, 2)
		_complete_hero_action()
	)


func _cast_aurelia_attack(heavy: bool) -> void:
	var caster: Sprite2D = heroes[0]
	var foe := _first_alive_enemy()
	if foe == null or caster.get_meta("is_ko", false):
		return
	showcase_busy = true
	UNIT_MOTION.stop(caster)
	var home := caster.position
	var strike_pos := foe.position + Vector2(-95, 42)
	var orig_tex := caster.texture
	var orig_off := caster.offset
	if caster.has_node("AnimationPlayer"):
		caster.get_node("AnimationPlayer").stop()

	var tw := create_tween()
	if heavy:
		tw.tween_property(caster, "modulate", Color(1.38, 1.24, 0.80, 1.0), 0.12)
	if attack_strip != null:
		tw.tween_callback(func() -> void:
			caster.texture = attack_strip
			caster.hframes = 4
			caster.frame = 0
		)
	tw.tween_property(caster, "position", strike_pos, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		caster.frame = 1
		HERO_SKILL_VFX.launch(_fx, "heavy" if heavy else "slash", foe.position + Vector2(0, -105), [], 0.0)
		if heavy:
			UNIT_MOTION.play_boss_slam_juice(_stage_cam, foe.position, null, 3.0)
		SFX.play("slash_hit")
		var dmg_val := 9 if heavy else 6
		_fx.spawn_pop(foe.position + Vector2(0, -200), "-%d" % dmg_val, Color("#FFE066") if heavy else Color("#FFFDF5"), 42 if heavy else 36)
		_deal_damage(foe, dmg_val)
		if not foe.get_meta("is_dead", false):
			_trigger_hit_react(foe, Vector2(1.0, -0.5), 85.0 if heavy else 50.0)
	)
	tw.tween_interval(0.11)
	tw.tween_callback(func() -> void: caster.frame = 2)
	tw.tween_interval(0.10)
	tw.tween_callback(func() -> void:
		caster.frame = 3
		caster.modulate = HERO_SKIN_DEFS[0].tint if _hero_preset(0) == Profile.ALT[0] else Color.WHITE
	)
	tw.tween_property(caster, "position", home, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		caster.texture = orig_tex
		caster.offset = orig_off
		if not caster.get_meta("is_ko", false):
			caster.get_node("AnimationPlayer").play("idle_NE")
			_apply_unit_idle_breathe(caster, 0)
		_complete_hero_action()
	)


func _cast_guard_and_cael() -> void:
	showcase_busy = true
	SFX.play("ui_click")
	for h in heroes:
		if not h.visible or h.get_meta("is_ko", false):
			continue
		_unit_block[h] = int(_unit_block.get(h, 0)) + 6
		_set_unit_hp_ratio(h, float(_unit_hp.get(h, 20)) / float(maxi(1, int(_unit_max_hp.get(h, 20)))))
		_fx.spawn_barrier(h.position, 0.62)
		_fx.spawn_pop(h.position + Vector2(0, -190), "+6 BLOCK", Color("#8AE8FF"), 28)
	var tw := create_tween()
	_active_combat_tw = tw
	tw.tween_interval(0.55)
	tw.tween_callback(_complete_hero_action)


func _cast_heal_veyra() -> void:
	showcase_busy = true
	var veyra: Sprite2D = heroes[1] if heroes.size() > 1 else null
	var tw := create_tween()
	if veyra != null and veyra.visible and not veyra.get_meta("is_ko", false) and ResourceLoader.exists(HERO2_CAST_PATH):
		UNIT_MOTION.stop(veyra)
		var orig_tex := veyra.texture
		var orig_scale := veyra.scale
		var orig_off := veyra.offset
		var strip := load(HERO2_CAST_PATH) as Texture2D
		tw.tween_callback(func() -> void:
			veyra.texture = strip
			veyra.hframes = 4
			veyra.scale = Vector2.ONE * float(ZOOM)
			veyra.offset = Vector2(0, -25)
			veyra.frame = 0
			_sync_contact_shadow(veyra)
		)
		tw.tween_interval(0.11)
		tw.tween_callback(func() -> void: veyra.frame = 1)
		tw.tween_interval(0.11)
		tw.tween_callback(func() -> void:
			veyra.frame = 2
			var allies := PackedVector2Array()
			for h in heroes:
				if h.visible and not h.get_meta("is_ko", false):
					allies.append(h.position + Vector2(0, -95))
			SFX.play("lantern_heal")
			HERO_SKILL_VFX.spawn_veyra_lantern_cast(_fx, veyra.position + Vector2(92, -185), allies, _apply_heal_all_heroes)
		)
		tw.tween_interval(0.24)
		tw.tween_callback(func() -> void: veyra.frame = 3)
		tw.tween_interval(0.10)
		tw.tween_callback(func() -> void:
			veyra.texture = orig_tex
			veyra.hframes = 1
			veyra.scale = orig_scale
			veyra.offset = orig_off
			_sync_contact_shadow(veyra)
			_apply_unit_idle_breathe(veyra, 1)
		)
	else:
		tw.tween_callback(_apply_heal_all_heroes)
		tw.tween_interval(0.55)
	tw.tween_callback(_complete_hero_action)


func _apply_heal_all_heroes() -> void:
	for h in heroes:
		if not h.visible or h.get_meta("is_ko", false):
			continue
		_fx.spawn_heal(h.position, 0.42)
		_fx.spawn_pop(h.position + Vector2(0, -195), "+6", Color("#7BFFB2"), 36)
		_heal_unit(h, 6)


func _on_dock_end_turn_requested() -> void:
	if showcase_busy or is_intro_playing or _battle_ended:
		return
	var target_h: Sprite2D = null
	for h in heroes:
		if h.visible and not h.get_meta("is_ko", false):
			target_h = h
			break
	if target_h == null:
		return
	showcase_busy = true
	_waiting_end_turn = false
	if _active_turn_ring:
		_active_turn_ring.visible = false
	if $HUD/Dock.has_method("set_turn_state"):
		$HUD/Dock.set_turn_state($HUD/Dock.active_hero_id, 0, _turn_actions_max, false, false)
	var tw := create_tween()
	_active_combat_tw = tw
	var queued := false
	if boss.visible and not boss.get_meta("is_ko", false):
		# Map 4 Boss Turn 1: Surviving escorts attack first (clamped >= 1 HP) -> Cinematic Boss Slam wipes all 3 Heroes!
		if enemies[0].visible and not enemies[0].get_meta("is_ko", false):
			var d0 := int(_enemy_dmg.get(enemies[0], 4))
			_queue_enemy_lunge(tw, enemies[0], target_h, d0, MOB1_HEAVY_STRIP, 1)
			queued = true
		if enemies[1].visible and not enemies[1].get_meta("is_ko", false):
			var h1b: Sprite2D = heroes[1] if (heroes[1].visible and not heroes[1].get_meta("is_ko", false)) else target_h
			var d1 := int(_enemy_dmg.get(enemies[1], 4))
			_queue_strip_action(tw, enemies[1], h1b, d1, 4, 1)
			queued = true
		_queue_boss_wipe_slam(tw)
		return
	else:
		if enemies[0].visible and not enemies[0].get_meta("is_ko", false):
			_queue_enemy_lunge(tw, enemies[0], target_h, int(_enemy_dmg.get(enemies[0], 4)), MOB1_HEAVY_STRIP, 0)
			queued = true
		if enemies[1].visible and not enemies[1].get_meta("is_ko", false):
			var h1: Sprite2D = heroes[1] if (heroes[1].visible and not heroes[1].get_meta("is_ko", false)) else target_h
			_queue_strip_action(tw, enemies[1], h1, int(_enemy_dmg.get(enemies[1], 4)), 4, 0)
			queued = true
		if enemies[2].visible and not enemies[2].get_meta("is_ko", false):
			var h2: Sprite2D = heroes[2] if (heroes[2].visible and not heroes[2].get_meta("is_ko", false)) else target_h
			_queue_strip_action(tw, enemies[2], h2, int(_enemy_dmg.get(enemies[2], 3)), 5, 0)
			queued = true
	if not queued:
		tw.tween_interval(0.15)
	tw.tween_callback(func() -> void:
		showcase_busy = false
		if _all_visible_heroes_ko():
			HERO_SKILL_VFX.clear_all(_fx)
			_fx.clear_all()
			_show_battle_result(false)
		else:
			_start_new_player_round(true)
	)


func _queue_boss_wipe_slam(tw: Tween) -> void:
	# 1. Telegraph charge (~0.30s): warning flash + slight crouch tension
	tw.tween_callback(func() -> void:
		UNIT_MOTION.stop(boss)
		boss.frame = 0
		SFX.play("ko_drop")
	)
	tw.tween_property(boss, "modulate", Color(1.65, 0.72, 0.52, 1.0), 0.15)
	tw.tween_property(boss, "modulate", Color(1.95, 1.25, 0.78, 1.0), 0.15)
	tw.tween_callback(func() -> void: boss.frame = 1)
	tw.tween_interval(0.11)

	# 2. Slam impact: full Codex Boss Slam VFX (shockwave + pixel gravel + quake toward all 3 Heroes + heavy shake)
	tw.tween_callback(func() -> void:
		boss.frame = 2
		boss.modulate = Color.WHITE
		HERO_SKILL_VFX.spawn_boss_slam(_fx, boss.position)
		for h in heroes:
			if h.visible and not h.get_meta("is_ko", false):
				HERO_SKILL_VFX.launch(_fx, "quake", boss.position, [h.position], 0.14)
		UNIT_MOTION.play_boss_slam_juice(_stage_cam, boss.position, null, 15.0)
		SFX.play("boss_slam")
	)
	tw.tween_interval(0.14)

	# 3. True 99 damage piercing all Block/Guard -> staggered 0.00/0.04/0.08s knockback + collapse onto stone floor
	tw.tween_callback(func() -> void:
		if _active_turn_ring:
			_active_turn_ring.visible = false
		for hi in range(heroes.size()):
			var h: Sprite2D = heroes[hi]
			if h.visible and not h.get_meta("is_ko", false):
				HERO_SKILL_VFX.launch(_fx, "impact", h.position + Vector2(0, -55), [], 0.0)
				_fx.spawn_pop(h.position + Vector2(0, -205), "-99", Color("#FF4A3D"), 46)
				_deal_damage(h, 99, true, 0, float(hi) * 0.04)
	)
	tw.tween_interval(0.18)
	tw.tween_callback(func() -> void:
		boss.frame = 3
		_apply_unit_idle_breathe(boss, 6)
	)
	# 4. Wait for all 3 Heroes to collapse -> dissolve -> materialize lit/shadowed tombstones (~1.08s) + 0.85s hold -> DEFEAT
	tw.tween_interval(1.75)
	tw.tween_callback(func() -> void:
		HERO_SKILL_VFX.clear_all(_fx)
		_fx.clear_all()
		_show_battle_result(false)
	)


func _queue_strip_action(tw: Tween, foe: Sprite2D, hero: Sprite2D, dmg_amt: int, breath_idx: int, min_hp: int = 0) -> void:
	tw.tween_callback(func() -> void:
		if not is_instance_valid(foe) or foe.get_meta("is_ko", false):
			return
		UNIT_MOTION.stop(foe)
		foe.frame = 0
		if foe == enemies[2]:
			UNIT_MOTION.play_windup_pullback(foe, 8.0, 0.14)
	)
	tw.tween_interval(0.14 if foe == enemies[2] else 0.11)
	tw.tween_callback(func() -> void:
		if is_instance_valid(foe) and not foe.get_meta("is_ko", false):
			foe.frame = 1
	)
	tw.tween_interval(0.11)
	var flight := 0.20 if foe == enemies[1] else 0.12
	tw.tween_callback(func() -> void:
		if not is_instance_valid(foe) or foe.get_meta("is_ko", false):
			return
		foe.frame = 2
		var shaman: bool = foe == enemies[1]
		var tip := foe.position + (Vector2(-90, -145) if shaman else Vector2(-152, -66))
		HERO_SKILL_VFX.launch(_fx, "spore" if shaman else "spear", tip, [hero.position + Vector2(0, -100)], flight)
	)
	tw.tween_interval(flight)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(hero) or hero.get_meta("is_ko", false):
			return
		var actual := _deal_damage(hero, dmg_amt, false, min_hp)
		_fx.spawn_pop(hero.position + Vector2(0, -195), "-%d" % actual if actual > 0 else "BLOCKED", Color("#FF9E9E") if actual > 0 else Color("#8AE8FF"), 34)
		_trigger_hit_react(hero, Vector2(-1.0, 0.5), 55.0)
		SFX.play("slash_hit")
	)
	tw.tween_interval(0.16)
	tw.tween_callback(func() -> void:
		if is_instance_valid(foe) and not foe.get_meta("is_ko", false):
			foe.frame = 3
			_apply_unit_idle_breathe(foe, breath_idx)
	)
	tw.tween_interval(0.10)


func _queue_enemy_lunge(tw: Tween, foe: Sprite2D, hero: Sprite2D, dmg_amt: int, alt_strip: Texture2D = null, min_hp: int = 0) -> void:
	var home := foe.position
	var hit_pos := hero.position + Vector2(90, -40)
	var orig_tex := foe.texture
	var orig_off := foe.offset
	tw.tween_callback(func() -> void:
		UNIT_MOTION.stop(foe)
		if alt_strip != null:
			if foe.has_node("AnimationPlayer"):
				foe.get_node("AnimationPlayer").stop()
			foe.texture = alt_strip
			foe.hframes = 4
			foe.offset = Vector2(0, -25)
			foe.frame = 0
	)
	tw.tween_property(foe, "position", hit_pos, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if alt_strip != null:
			foe.frame = 1
		HERO_SKILL_VFX.launch(_fx, "claw", hero.position + Vector2(0, -100), [], 0.0)
		SFX.play("slash_hit")
		var actual := _deal_damage(hero, dmg_amt, false, min_hp)
		_fx.spawn_pop(hero.position + Vector2(0, -190), "-%d" % actual if actual > 0 else "BLOCKED", Color("#FF9E9E") if actual > 0 else Color("#8AE8FF"), 34)
		_trigger_hit_react(hero, Vector2(-1.0, 0.5), 50.0)
	)
	tw.tween_interval(0.10)
	if alt_strip != null:
		tw.tween_callback(func() -> void: foe.frame = 2)
		tw.tween_interval(0.09)
		tw.tween_callback(func() -> void: foe.frame = 3)
		tw.tween_interval(0.08)
	tw.tween_property(foe, "position", home, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if alt_strip != null:
			foe.texture = orig_tex
			foe.offset = orig_off
			if foe.has_node("AnimationPlayer") and not foe.get_meta("is_ko", false):
				foe.get_node("AnimationPlayer").play("idle_SW")
		_apply_unit_idle_breathe(foe, 3)
	)
