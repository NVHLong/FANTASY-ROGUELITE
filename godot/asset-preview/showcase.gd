extends Node2D

enum FloorMode { STONE, SOFT, PIXEL, SLATE }
const SOFT_MEADOW := preload("res://env_001_soft_hi.png")
const PIXEL_MEADOW := preload("res://env_001_pixel_216x384.png")
var floor_mode := FloorMode.STONE

const STONE := Color("#b9b280")
const SLATE := Color(0.07, 0.09, 0.14)
const PHASES := [0.0, 0.0, 0.25, 0.5]
const HEROES := [Vector2(175, 820), Vector2(365, 1095), Vector2(555, 1370)]
const MOBS := [Vector2(515, 480), Vector2(705, 755), Vector2(895, 1030)]
const ESCORTS := [Vector2(310, 480), Vector2(895, 1060)]
const BOSS := Vector2(730, 750)

@export_enum("1v1", "1v3", "3v3", "3v_boss") var formation := "1v3"
@export_range(4, 5) var zoom := 4
@onready var units := [$Hero, $Mob, $Mob2, $Mob3]
@onready var heroes := [$Hero]
@onready var enemies := [$Mob, $Mob2, $Mob3]
var boss := Sprite2D.new()
var equal_timing := false
var heading := Label.new()


const ATTACK_PATH := "res://hero_001_attack_NE_strip.png"
const MOB_ATTACK := preload("res://mob_001_attack_SW_strip.png")
const INTENT_BADGE := preload("res://combat_ui/EnemyIntentBadge.tscn")
const ENEMY_INTENTS := [["attack", 12], ["attack", 10], ["defend", 8]]

const DASH_TIME := 0.15
const HITSTOP := 0.05
const RETURN_TIME := 0.18
const ATTACK_TIME := 0.44
const IMPACT := DASH_TIME + 0.14
const RETURN_START := DASH_TIME + ATTACK_TIME + HITSTOP
const TOTAL := RETURN_START + RETURN_TIME

var actor: Sprite2D
var target: Sprite2D
var home_texture: Texture2D
var target_home: Vector2
var contact: Vector2
var motion: Tween
var attack_strip: Texture2D
var attack_home := Vector2.ZERO
var attacking := false
var lunging := false
@onready var idle_strip: Texture2D = $Hero.texture

func _ready() -> void:
	if ResourceLoader.exists(ATTACK_PATH):
		attack_strip = load(ATTACK_PATH)
	set_floor(true)
	for i in [2, 3]:
		var copy := $Hero.duplicate() as Sprite2D
		copy.name = "Hero%d" % i
		add_child(copy)
		heroes.append(copy)
	for fighter in [$Hero, $Mob]:
		fighter.get_node("AnimationPlayer").animation_finished.connect(finish_attack)
		fighter.frame_changed.connect(update_attack_offset.bind(fighter))

	make_boss()
	for unit in heroes + enemies + [boss]:
		add_bar(unit)
	$Village.setup(heroes + enemies + [boss])
	show_village(true)
	heading.position = Vector2(50, 56)
	heading.add_theme_font_size_override("font_size", 32)
	$HUD.add_child(heading)
	set_formation(formation, zoom)
	get_window().title = "1-4 Card Focus   R Reset Hand   C Mana 3/1   G 3v3   5/U Scale   H Harmony   Z Light   M Village   B Floor   V Boss   F1/F2 Solo   F3/F4 4x/5x   A/E Attack   Space/X Dash   T Timing"


func make_boss() -> void:
	# The rectangle spans rows 21..116 in a 128 px cell with the foot on row 116.
	var cell := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var body := Rect2i(16, 21, 96, 96)
	cell.fill_rect(body, Color("#283a57",.28))
	for i in range(0,96,4):
		for edge in [0,95]:
			cell.fill_rect(Rect2i(16+i,21+edge,2,1),Color("#ffda85"))
			cell.fill_rect(Rect2i(16+edge,21+i,1,2),Color("#ffda85"))
	boss.name = "Boss"
	boss.texture = ImageTexture.create_from_image(cell)
	boss.offset = Vector2(0, -52)
	add_child(boss)
	boss.z_index = -1
	var shadow := $Mob.get_node("ContactShadow").duplicate() as Polygon2D
	shadow.scale = Vector2(1.15, 1.25)
	boss.add_child(shadow)
	var label := Label.new()
	label.text = "BOSS   96 × 96"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(384, 128)
	label.position = Vector2(-48, -34)
	label.scale = Vector2.ONE / 4
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#ffe9bb"))
	boss.add_child(label)


func add_bar(unit: Sprite2D) -> void:
	var bar := ColorRect.new()
	bar.name = "HP"
	bar.color = Color("#261b1a")
	bar.size = Vector2(140, 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var overlay := Node2D.new()
	overlay.name = "Overlay"
	overlay.top_level = true
	overlay.z_index = 4
	unit.add_child(overlay)
	overlay.add_child(bar)
	var fill := ColorRect.new()
	fill.position = Vector2(3, 3)
	fill.size = Vector2(112, 10)
	fill.color = Color("#65dfaa") if unit in heroes else Color("#ff775c")
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	var shine := ColorRect.new()
	shine.name = "Shine"
	shine.color = Color(1,.94,.78,.38)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_child(shine)
	if unit in enemies:
		var e_idx := enemies.find(unit)
		var spec: Array = ENEMY_INTENTS[clampi(e_idx, 0, ENEMY_INTENTS.size() - 1)]
		var intent := INTENT_BADGE.instantiate()
		intent.name = "Intent"
		intent.intent_type = spec[0]
		intent.value = spec[1]
		intent.bob_phase = e_idx * 2.1
		overlay.add_child(intent)


func place(unit: Sprite2D, anchor: Vector2, squad: bool) -> void:
	unit.scale = Vector2.ONE * zoom
	# Center the reduced footprint between the HUD and cards, including the bars.
	if squad and zoom == 4:
		anchor = Vector2(540, 870) + (anchor - Vector2(545, 840)) * 0.8
	unit.position = anchor.round()
	var bar := unit.get_node("Overlay/HP") as ColorRect
	bar.visible = $Village.visible or squad or $Background/Meadow.visible
	unit.get_node("Overlay").global_position = unit.position
	var close_view: bool = $Village.visible and not $Village.modular and not squad and not formation.begins_with("3v")
	var fill := bar.get_child(0) as ColorRect
	fill.color = Color("#57d4cf") if unit in heroes else Color("#e65043")
	fill.get_node("Shine").visible = close_view
	if unit in enemies:
		var intent := unit.get_node("Overlay/Intent") as Control
		intent.visible = $Village.visible
		var badge_scale := 1.0 if zoom == 5 else 0.86
		intent.scale = Vector2.ONE * badge_scale
		# Goblin highest head/ear pixel is -44 * zoom (-220 px at 5x); keep exact 24 px clear gap above scalp
		intent.position = Vector2(-46.0 * badge_scale, -44.0 * zoom - 24.0 - 44.0 * badge_scale)
	if close_view:
		bar.size = Vector2(120,17)
		bar.position = Vector2(-60,22)
		fill.size = Vector2(114 if unit in heroes else 98,11)
		fill.get_node("Shine").size = Vector2(fill.size.x,3)
	elif $Village.visible and formation.begins_with("3v") and ($Village.modular or zoom == 5):
		bar.size = Vector2(86,10)
		bar.get_child(0).size = Vector2(65,4)
		bar.position = Vector2(-43,-38 if unit == boss else 12)
	elif $Village.visible:
		bar.size = Vector2(106,13)
		bar.get_child(0).size = Vector2(82,7)
		bar.position = Vector2(-53,-38 if unit == boss else 18)
	else:
		bar.size = Vector2(140,16)
		bar.get_child(0).size = Vector2(112,10)
		bar.position = Vector2(-70,(7 if unit == boss else 4)*zoom + 10)


func set_formation(mode: String, scale_px: int) -> void:
	cancel_preview()
	formation = mode
	zoom = scale_px
	var squad := mode.begins_with("3v")
	boss.visible = mode == "3v_boss"
	var spots := ESCORTS if boss.visible else MOBS
	for i in 3:
		heroes[i].visible = squad or i == 0
		enemies[i].visible = i < spots.size() if squad else (mode == "1v3" or i == 0)
		place(heroes[i], HEROES[i] if squad else Vector2(270, 1290), squad)
		if squad and i < spots.size():
			place(enemies[i], spots[i], true)
		elif not squad:
			var solo := [Vector2(810, 795 if mode == "1v3" else 770), Vector2(605, 405), Vector2(690, 1190)]
			place(enemies[i], solo[i], false)
	place(boss, BOSS, squad)
	$VFX.scale = Vector2.ONE * zoom
	heading.visible = squad and not $Village.visible
	$Village.layout(mode)
	if $Village.visible:
		var layout: Dictionary = $Village.positions(mode)
		for unit in heroes + enemies + [boss]:
			if unit.visible:
				place(unit, layout[str(unit.name)], false)
	heading.text = "%s     /     %d×" % ["3 v BOSS + 2" if boss.visible else "3 v 3", zoom]
	set_timing(equal_timing)


func show_village(active: bool) -> void:
	for item in [$Village, $Atmosphere, $Insects, $Pollen, $Background/Sky, $Background/Rays, $HUD/Dock]:
		item.visible = active
	$HUD/Cards.visible = not active
	if active:
		$Background/Meadow.hide()


func set_floor(warm: bool) -> void:
	set_backdrop(FloorMode.STONE if warm else FloorMode.SLATE)


func set_backdrop(mode: FloorMode) -> void:
	floor_mode = mode
	var meadow := $Background/Meadow as TextureRect
	meadow.visible = mode in [FloorMode.SOFT, FloorMode.PIXEL]
	meadow.texture = PIXEL_MEADOW if mode == FloorMode.PIXEL else SOFT_MEADOW
	$Background/Backdrop.color = SLATE if mode == FloorMode.SLATE else STONE
	heading.add_theme_color_override("font_color", STONE if mode == FloorMode.SLATE else Color("#39352a"))
	for unit in heroes + enemies + [boss]:
		if unit.has_node("Overlay/HP"):
			unit.get_node("Overlay/HP").visible = meadow.visible or formation.begins_with("3v")
	for button in $HUD/Cards.get_children():
		if meadow.visible:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#252735")
			style.border_color = Color("#c8b389")
			style.set_border_width_all(3)
			style.set_corner_radius_all(8)
			button.add_theme_stylebox_override("normal", style)
			button.add_theme_color_override("font_color", Color("#fff3d8"))
		else:
			button.remove_theme_stylebox_override("normal")
			button.remove_theme_color_override("font_color")


func set_group(group: bool) -> void:
	set_formation("1v3" if group else "1v1", zoom)


func set_timing(equal: bool) -> void:
	cancel_preview()
	equal_timing = equal
	var squad := formation.begins_with("3v")
	var actors := heroes + enemies if squad else units
	for i in actors.size():
		var player := actors[i].get_node("AnimationPlayer") as AnimationPlayer
		var prefix := "equal_" if equal else "idle_"
		player.play(prefix + str(actors[i].get_meta("direction")))
		var phase: float = [0, 0.333, 0.667, 0.167, 0.5, 0.833][i] if squad else PHASES[i]
		player.seek(phase, true)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_A:
			play_attack(not event.shift_pressed)
		KEY_E:
			play_attack(not event.shift_pressed, true)
		KEY_SPACE, KEY_X:
			play_dash(event.shift_pressed or event.keycode == KEY_X)
			get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4:
			$HUD/Dock.toggle_card_focus(event.keycode - KEY_1)
		KEY_R:
			$HUD/Dock.reset_hand()
		KEY_C:
			$HUD/Dock.toggle_mana()
		KEY_M:
			if $Village.visible:
				$Village.modular = not $Village.modular
			show_village(true)
			set_formation(formation, zoom)
		KEY_H:
			$Village.harmony = not $Village.harmony
			$Village.apply_light()
		KEY_Z:
			$Village.zone = $Village.SUNSET if $Village.zone == $Village.DAY else $Village.DAY
			$Village.apply_light()
		KEY_B:
			show_village(false)
			set_backdrop((floor_mode + 1) % FloorMode.size())
			set_formation(formation, zoom)
		KEY_F1, KEY_F2:
			set_group(event.keycode == KEY_F2)
		KEY_G, KEY_V:
			set_formation("3v3" if event.keycode == KEY_G else "3v_boss", zoom)
		KEY_U:
			set_formation(formation, 5 if zoom == 4 else 4)
		KEY_F3, KEY_F4:
			set_formation(formation, 4 if event.keycode == KEY_F3 else 5)
		KEY_5:
			set_formation(formation, 5)
		KEY_T:
			set_timing(not equal_timing)


func begin_attack(reverse: bool) -> void:
	actor = $Mob if reverse else $Hero
	target = $Hero if reverse else $Mob
	attack_home = actor.position
	target_home = target.position
	home_texture = actor.texture
	attacking = true
	actor.texture = MOB_ATTACK if reverse else attack_strip
	# The goblin sheet was shifted three texels right to fit the dagger.
	actor.offset.x = -3 if reverse else 0


func play_attack(lunge: bool, reverse := false) -> void:
	if attacking or (not reverse and not attack_strip):
		return
	begin_attack(reverse)
	lunging = lunge
	var player := actor.get_node("AnimationPlayer") as AnimationPlayer
	player.play(("attack_equal_" if equal_timing else "attack_") + str(actor.get_meta("direction")))
	player.advance(0)
	update_attack_offset(actor)


func move_unit(unit: Sprite2D, ground: Vector2, lift := 0.0) -> void:
	unit.position = ground.round()
	# Move only the body vertically. The shadow tracks the ground projection.
	unit.offset.y = -26 - round(lift / zoom)



func update_attack_offset(unit: Sprite2D) -> void:
	if attacking and lunging and unit == actor:
		var steps := [Vector2.ZERO, Vector2(7, -6), Vector2(3, -3), Vector2.ZERO]
		var sign_x := -1 if actor == $Mob else 1
		move_unit(actor, attack_home + steps[actor.frame] * zoom * sign_x)


func play_dash(reverse := false) -> void:
	if attacking or (not reverse and not attack_strip):
		return
	begin_attack(reverse)
	$Village.burst()
	# Position the F2 weapon tip against the opposite torso at either zoom.
	contact = target_home + (Vector2(36, -24) if reverse else Vector2(-36, 6)) * zoom
	var player := actor.get_node("AnimationPlayer") as AnimationPlayer
	player.play("attack_SW" if reverse else "attack_NE")
	player.advance(0)
	player.pause()
	target.get_node("AnimationPlayer").pause()
	motion = create_tween()
	motion.tween_method(sample_dash, 0.0, TOTAL, TOTAL)
	motion.tween_callback(finish_dash)


func sample_dash(time: float) -> void:
	var elapsed := maxf(0.0, time - IMPACT - HITSTOP)
	var hit := time >= IMPACT
	var pose_time := 0.14 + elapsed if hit else maxf(0.0, time - DASH_TIME)
	actor.get_node("AnimationPlayer").seek(minf(pose_time, ATTACK_TIME - 0.001), true)
	var returning := time >= RETURN_START
	var t := (time - RETURN_START) / RETURN_TIME if returning else minf(time / DASH_TIME, 1.0)
	var travel := t * t * (3.0 - 2.0 * t) if returning else (1.0 - t) * (1.0 - t)
	move_unit(actor, contact.lerp(attack_home, travel), 20.0 * sin(PI * t))
	var flash := 0.82 * (1.0 - smoothstep(0.0, 0.07, elapsed)) if hit else 0.0
	target.material.set_shader_parameter("strength", flash)
	var recoil := smoothstep(0.0, 0.055, elapsed) * (1.0 - smoothstep(0.055, 0.21, elapsed))
	var direction := Vector2(4, -3) if actor == $Hero else Vector2(-4, 3)
	move_unit(target, target_home + direction * zoom * recoil)


func restore_units() -> void:
	attacking = false
	lunging = false
	actor.texture = home_texture
	actor.offset.x = 0
	move_unit(actor, attack_home)
	move_unit(target, target_home)
	target.material.set_shader_parameter("strength", 0.0)


func cancel_preview() -> void:
	if not attacking:
		return
	if motion and motion.is_valid():
		motion.kill()
	restore_units()


func finish_dash() -> void:
	motion = null
	target.get_node("AnimationPlayer").play()
	finish_attack(&"attack_SW" if actor == $Mob else &"attack_NE")


func finish_attack(clip: StringName) -> void:
	if attacking and clip.begins_with("attack_"):
		restore_units()
		actor.get_node("AnimationPlayer").play(("equal_" if equal_timing else "idle_") + str(actor.get_meta("direction")))
