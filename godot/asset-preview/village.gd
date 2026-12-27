extends Node2D

const DAY := preload("res://zone_01_daylight.tres")
const SUNSET := preload("res://zone_02_sunset.tres")
const PREFIX := "res://assets/env/"
const WIND := preload("res://WindSway.gdshader")
const FILTER := CanvasItem.TEXTURE_FILTER_NEAREST
const SHELL_TOP := 179
const SHELL_CENTER := 555
const BASE_TOP := 855
const SHELL_SCALE := 1.66
const BASE_SCALE := 1.39
# Map the original hand-traced placements to the new plinths, without scaling bodies.
const SHELL_RATIO := SHELL_SCALE / 1.08
const BASE_RATIO := BASE_SCALE / 1.30
# Interior edge of the painted curb, surveyed in screen pixels from the top of each plinth.
const SHELL_FLOOR := [Vector2(158,596),Vector2(365,493),Vector2(372,463),Vector2(450,445),Vector2(545,411),Vector2(644,454),Vector2(748,437),Vector2(834,467),Vector2(793,519),Vector2(910,581),Vector2(585,715),Vector2(564,702),Vector2(532,742),Vector2(420,782),Vector2(268,711),Vector2(293,661),Vector2(240,625)]
const BASE_FLOOR := [Vector2(98,270),Vector2(540,57),Vector2(984,268),Vector2(540,479)]
const OVERLAYS := [
	["threshold_stone_nw_se",906,1133,.60], ["patch_grass_dirt_corner",170,1151,.58],
	["strip_grass_wildflower_nw_se",853,1093,.68]]
const PIECES := [
	["house_2story_se",515,1008,.94], ["cottage_1story_nw_se",756,1023,.80],
	["archway_stone_nw_se",918,1135,.66], ["tree_oak_round",178,1080,.74],
	["shed_firewood_annex",218,1092,.54],
	["bush_leafy",146,1133,.29], ["barrel_wooden_bronze",902,1147,.23],
	["crate_wooden_iso",974,1154,.23], ["flower_pot_terracotta",180,1157,.28],
	["lantern_stone_post",94,1144,.47], ["cat_sleep_ginger",917,1171,.30],
	["sparrow_perch",717,708,.21]]
const WIND_IDS := ["tree_oak_round","bush_leafy"]
var zone: ZoneLightingPreset = DAY
var modular := false
var harmony := true
var bird: Sprite2D
var flight := 0.0
var perched := Vector2.ZERO
var critters := Node2D.new()
var terrain := []
var contact := []
@onready var world := $"../YSortWorld"
@onready var shadows := $"../UnitShadows"
@onready var air := $"../Atmosphere"


func tex(id: String) -> Texture2D:
	return load(PREFIX + id + ".png")


func base_anchor(pos: Vector2) -> Vector2:
	return Vector2(540,BASE_TOP) + (pos - Vector2(540,852))*BASE_RATIO


func shell_anchor(local: Vector2) -> Vector2:
	return Vector2(SHELL_CENTER,SHELL_TOP) + (local - Vector2(540,0))*SHELL_RATIO


func setup(actors: Array) -> void:
	shadows.setup(actors)
	make_sprite("env_001_plinth_v001",$FullShell,Vector2(SHELL_CENTER,SHELL_TOP+861*SHELL_SCALE),SHELL_SCALE)
	make_sprite("env_base_plinth_cobble_v001",$BasePlinth,Vector2(540,BASE_TOP+456*BASE_SCALE),BASE_SCALE)
	for row in OVERLAYS:
		make_sprite(row[0], $GroundOverlays, base_anchor(Vector2(row[1],row[2])),row[3])
	critters.name = "AmbientCritters"
	critters.y_sort_enabled = true
	world.add_child(critters)
	for row in PIECES:
		var id: String = row[0]
		var pos := base_anchor(Vector2(row[1],row[2]))
		if id == "sparrow_perch":
			# The roof keeps its size when the cottage moves.
			pos = base_anchor(Vector2(756,1023)) + Vector2(-8,-306)
		var parent := critters if id in ["sparrow_perch","cat_sleep_ginger"] else world
		var prop := make_sprite(id,parent,pos,row[3])
		if id in WIND_IDS:
			prop.material = ShaderMaterial.new()
			prop.material.shader = WIND
			prop.material.set_shader_parameter("phase",pos.x)
		if id == "sparrow_perch":
			bird = prop
			bird.z_index = 1
			perched = pos
		elif id == "cat_sleep_ginger":
			var breath := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			breath.tween_property(prop,"scale",Vector2.ONE*.309,1.15)
			breath.tween_property(prop,"scale",Vector2.ONE*.30,1.15)
		if id != "sparrow_perch":
			var foot := Polygon2D.new()
			var outline := PackedVector2Array()
			for j in 32:
				var angle := TAU*j/32
				outline.append(Vector2(cos(angle),sin(angle)*.24)*prop.texture.get_width()*prop.scale.x*.39)
			foot.polygon = outline
			if id == "tree_oak_round":
				# Contact belongs under the trunk, not the full canopy.
				foot.scale = Vector2.ONE*.32
			foot.position = pos-Vector2(0,prop.texture.get_height()*prop.scale.y*.078)
			$PropShadows.add_child(foot)
			contact.append(foot)
	apply_light()


func make_sprite(id: String, parent: Node, pos: Vector2, factor: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = id
	sprite.texture = tex(id)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if factor < .28 and id in ["barrel_wooden_bronze","crate_wooden_iso"] else FILTER
	sprite.position = pos
	sprite.scale = Vector2.ONE*factor
	sprite.offset.y = -sprite.texture.get_height()*.5
	parent.add_child(sprite)
	terrain.append(sprite)
	return sprite


func layout(mode: String) -> void:
	$FullShell.visible = not modular
	$BasePlinth.visible = modular
	$GroundOverlays.visible = modular
	$PropShadows.visible = modular
	world.visible = visible and modular
	# All perimeter art receives the same light pass, behind the units.
	world.z_index = -5
	air.tip = Vector2(540,1478) if modular else shell_anchor(Vector2(515,893))
	# Native rows 211 and 577 are fully opaque across the visible crop.
	var cut := roundf(BASE_TOP+211*BASE_SCALE if modular else SHELL_TOP+577*SHELL_SCALE)
	$"../Background/Rays/Navy".polygon = PackedVector2Array([
		Vector2(0,cut),Vector2(1080,cut),Vector2(1080,1920),Vector2(0,1920)])
	$"../Insects".anchors = [Vector2(158,1050),Vector2(964,1079),Vector2(730,1007),Vector2(244,1020)] if modular else [Vector2(292,949),Vector2(816,1014),Vector2(555,1230),Vector2(343,999)]
	var insects := $"../Insects"
	for i in insects.anchors.size():
		var pt: Vector2 = insects.anchors[i]
		insects.anchors[i] = base_anchor(pt) if modular else shell_anchor(pt-Vector2(0,522))
	apply_light()


func floor_polygon() -> PackedVector2Array:
	var points := PackedVector2Array()
	for pt in BASE_FLOOR if modular else SHELL_FLOOR:
		points.append(base_anchor(pt+Vector2(0,852)) if modular else shell_anchor(pt))
	return points


func apply_light() -> void:
	var sky := $"../Background/Sky".material as ShaderMaterial
	sky.set_shader_parameter("modular",modular)
	for key in ["zenith","haze","cloud","shade"]:
		sky.set_shader_parameter(key,zone.get(key))
	$Sunbeams.material.set_shader_parameter("sun",zone.sunlight)
	$CourtyardLight.material.set_shader_parameter("modular",modular)
	$CourtyardLight.material.set_shader_parameter("twilight",zone == SUNSET)
	$"../Pollen".color = Color(zone.sunlight,.76)
	air.tint = zone.cloud
	var navy := $"../Background/Rays/Navy".material as ShaderMaterial
	navy.set_shader_parameter("twilight",zone == SUNSET)
	for sprite in terrain:
		sprite.modulate = zone.terrain
	for foot in contact:
		foot.color = Color(zone.shadow_color,.20)
	shadows.apply(zone,harmony and visible)


func burst() -> void:
	if modular and visible:
		flight = 1.8


func _process(delta: float) -> void:
	if flight <= 0:
		return
	flight = maxf(0,flight-delta)
	var t := 1.0-flight/1.8
	bird.position = perched + Vector2(166*sin(TAU*t),-260*sin(PI*t))
	var id := "sparrow_perch" if flight == 0 else ("sparrow_flap_a" if int(t*22)%2==0 else "sparrow_flap_b")
	bird.texture = tex(id)
	bird.offset.y = -bird.texture.get_height()*.5


func positions(mode: String) -> Dictionary:
	var big: bool = get_parent().zoom == 5
	var squad := mode.begins_with("3v")
	var spots: Dictionary
	if modular:
		spots = {"Hero":Vector2(267,1143),"Hero2":Vector2(466,1247),"Hero3":Vector2(627,1249),
			"Mob":Vector2(431,1040),"Mob2":Vector2(617,1035),"Mob3":Vector2(805,1138),"Boss":Vector2(564,1048)}
		if mode == "3v_boss":
			spots.Mob2 = Vector2(805,1138)
			spots.Mob = Vector2(441,1039)
			spots.Hero2 = Vector2(454,1247)
			spots.Hero3 = Vector2(628,1244)
		if squad and big:
			spots.Hero = Vector2(266,1136)
			spots.Hero2 = Vector2(432,1216)
			spots.Hero3 = Vector2(637,1221)
			spots.Mob = Vector2(438,1041)
			spots.Boss = Vector2(602,1047)
		if not squad:
			spots.Hero = Vector2(453,1250)
			spots.Mob2 = Vector2(404,1056)
			spots.Mob = Vector2(611,1122)
			spots.Mob3 = Vector2(793,1150)
			if big:
				spots.Hero = Vector2(471,1250)
				spots.Mob2 = Vector2(333,1104)
				spots.Mob = Vector2(581,1040)
				spots.Mob3 = Vector2(803,1146)
		for id in spots:
			spots[id] = base_anchor(spots[id])
		return spots
	# Close framing uses authored screen-space foot positions on the enlarged shell.
	if mode == "3v3":
		# Approved shell layout, in 1080 x 1920 foot coordinates.
		if big:
			return {"Hero":Vector2(171,1127),"Hero2":Vector2(340,1302),"Hero3":Vector2(605,1225),
				"Mob":Vector2(404,927),"Mob2":Vector2(674,925),"Mob3":Vector2(928,1081)}
		return {"Hero":Vector2(164,1110),"Hero2":Vector2(369,1315),"Hero3":Vector2(586,1236),
			"Mob":Vector2(435,924),"Mob2":Vector2(675,931),"Mob3":Vector2(922,1081)}
	if mode == "3v_boss":
		return {"Hero":Vector2(159,1112),"Hero2":Vector2(359,1310),"Hero3":Vector2(587,1224),
			"Mob":Vector2(427,935),"Boss":Vector2(635,945),"Mob2":Vector2(914,1062)}
	if mode == "1v1":
		return {"Hero":Vector2(270,1286),"Mob":Vector2(742,1013)}
	if big:
		return {"Hero":Vector2(262,1290),"Mob":Vector2(697,1027),
			"Mob2":Vector2(457,932),"Mob3":Vector2(936,1102)}
	return {"Hero":Vector2(264,1290),"Mob":Vector2(730,1046),
		"Mob2":Vector2(536,947),"Mob3":Vector2(923,1118)}
