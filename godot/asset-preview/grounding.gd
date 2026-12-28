extends Node2D

var units := []
var shadows := []
var enabled := true
var zone: ZoneLightingPreset


func setup(actors: Array) -> void:
	units = actors
	RenderingServer.frame_pre_draw.connect(sync_casts)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://Cast.gdshader")
	for actor in units:
		var shadow := Sprite2D.new()
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shadow.material = ink
		add_child(shadow)
		shadows.append(shadow)
		var foot := actor.get_node("ContactShadow") as Polygon2D
		foot.z_index = -2
		actor.material = ShaderMaterial.new()
		actor.material.shader = preload("res://UnitHarmony.gdshader")


func apply(preset: ZoneLightingPreset, active: bool) -> void:
	zone = preset
	enabled = active
	visible = active
	shadows[0].material.set_shader_parameter("modular",$"../Village".modular)
	for unit in units:
		var foot := unit.get_node("ContactShadow") as Polygon2D
		foot.visible = (active or not $"../Village".visible) and unit.visible
		# Use unified soft translucent shadow color across all units including Boss (no opaque dark purple override)
		foot.color = Color("#18121a", 0.44) if active else Color(0.095, 0.068, 0.044, 0.28)
		if unit.material is ShaderMaterial:
			unit.material.set_shader_parameter("enabled", active and unit.name != "Boss")
			unit.material.set_shader_parameter("rim", zone.rim)
			unit.material.set_shader_parameter("shade", zone.shadow_color)


func sync_casts() -> void:
	if not enabled or not zone:
		return
	for i in units.size():
		var actor: Sprite2D = units[i]
		var cast: Sprite2D = shadows[i]
		cast.visible = actor.visible
		if not cast.visible:
			continue
		cast.texture = actor.texture
		cast.hframes = actor.hframes
		cast.frame = actor.frame
		cast.offset = actor.offset
		var k := actor.scale.x
		var projection := Vector2(-.87,-.38) if $"../Village".modular else Vector2(-.70,.235)
		cast.transform = Transform2D(Vector2(.92*k,0),projection*k,actor.position)
		cast.modulate = zone.shadow_color
