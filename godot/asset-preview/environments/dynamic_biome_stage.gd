extends Node2D
## Reusable dynamic layered arena stage for Map 2 (Sporecap Grove) and Map 3 (Ashen Ruins).
## Renders biome-matched gradient sky, drifting pixel clouds, horizon mist, isolated island cutout,
## diagonal god rays, local accent lighting, ambient particles, and Map 2 white bunny critter.
## WebGL2 (gl_compatibility, single-threaded) safe.

const CLOUDS_TEX := "res://environments/battle_arenas/clouds_pixel_strip.png"
const HORIZON_TEX := "res://environments/battle_arenas/horizon_sanctum_strip.png"
const RABBIT_TEX := "res://environments/battle_props/sporecap_grove/critter_rabbit.png"

const PRESETS := {
	"sporecap_grove": {
		"island_tex": "res://environments/battle_arenas/env_002_sporecap_grove.png",
		"sky_stops": [
			[0.0,    Color("#4A7A6F")],
			[250.0,  Color("#76A391")],
			[470.0,  Color("#A5C7AF")],
			[670.0,  Color("#CFE0BE")],
			[890.0,  Color("#567465")],
			[1140.0, Color("#203330")],
			[1460.0, Color("#141F2B")],
			[1920.0, Color("#141F2B")],
		],
		"sun_pos": Vector2(180.0, 210.0),
		"sun_col": Color("#FFF2C6", 0.42),
		"ridge_cols": [Color("#7B9E8E", 0.44), Color("#5D8071", 0.56), Color("#46665C", 0.50)],
		"haze_col": Color("#557365"),
		"cloud_cols": [Color("#F7F3DF", 0.86), Color("#EAE8D2", 0.66), Color("#D8E6D4", 0.48)],
		"mist_col": Color("#D7EAD8"),
		"ray_col": Color("#FFF0C4"),
		"ray_alphas": [0.15, 0.19, 0.13],
		"accents": [
			# Soft bioluminescent warm-amber glow on right giant mushrooms & left moss mushrooms
			{"pos": Vector2(968.0, 895.0), "col": Color("#FFB95A", 0.42), "scale": Vector2(1.4, 1.1)},
			{"pos": Vector2(140.0, 902.0), "col": Color("#FFAA52", 0.34), "scale": Vector2(0.95, 0.78)},
			{"pos": Vector2(468.0, 745.0), "col": Color("#B8FFCA", 0.24), "scale": Vector2(1.25, 0.85)},
		],
		"particles": "forest_spores",
		"has_rabbit": true,
		"rabbit_pos": Vector2(805.0, 1344.0),
	},
	"ashen_ruins": {
		"island_tex": "res://environments/battle_arenas/env_003_ashen_ruins.png",
		"sky_stops": [
			[0.0,    Color("#474454")],
			[250.0,  Color("#676173")],
			[470.0,  Color("#8B818D")],
			[670.0,  Color("#B2A1A6")],
			[890.0,  Color("#56505E")],
			[1140.0, Color("#262531")],
			[1460.0, Color("#141F2B")],
			[1920.0, Color("#141F2B")],
		],
		"sun_pos": Vector2(185.0, 225.0),
		"sun_col": Color("#E4C7BD", 0.30),
		"ridge_cols": [Color("#7B7482", 0.44), Color("#5D5767", 0.56), Color("#464251", 0.52)],
		"haze_col": Color("#585260"),
		"cloud_cols": [Color("#DCD2D7", 0.78), Color("#C4B9C1", 0.62), Color("#A69CA8", 0.46)],
		"mist_col": Color("#CEC4CE"),
		"ray_col": Color("#E6D4CF"),
		"ray_alphas": [0.11, 0.14, 0.10],
		"accents": [
			# Warm smoldering ember glow inside the right stone/iron ash brazier
			{"pos": Vector2(962.0, 842.0), "col": Color("#FF8C3B", 0.52), "scale": Vector2(0.92, 0.72), "flicker": true},
			{"pos": Vector2(962.0, 836.0), "col": Color("#FFD684", 0.45), "scale": Vector2(0.42, 0.36), "flicker": true},
		],
		"particles": "ashen_cinders",
		"has_rabbit": false,
	},
}

var _active_biome := ""
var _cloud_layers: Array[Dictionary] = []
var _mist_layers: Array[Dictionary] = []
var _god_rays: Array[Polygon2D] = []
var _accent_nodes: Array[Dictionary] = []
var _rabbit_root: Node2D = null
var _rabbit_sprite: Sprite2D = null
var _rabbit_shadow: Sprite2D = null
var _rabbit_home := Vector2.ZERO
var _rabbit_offset_x := 0.0
var _rabbit_hop_timer := 1.1
var _rabbit_hopping := false
var _time := 0.0


class GradientSkyCanvas extends Node2D:
	var stops: Array = []

	func _draw() -> void:
		for i in range(stops.size() - 1):
			var y0: float = float(stops[i][0])
			var y1: float = float(stops[i + 1][0])
			var c0: Color = stops[i][1]
			var c1: Color = stops[i + 1][1]
			var pts := PackedVector2Array([
				Vector2(0.0, y0), Vector2(1080.0, y0),
				Vector2(1080.0, y1), Vector2(0.0, y1),
			])
			draw_polygon(pts, PackedColorArray([c0, c0, c1, c1]))


func configure(biome_id: String) -> void:
	if not PRESETS.has(biome_id):
		visible = false
		return
	visible = true
	if _active_biome == biome_id and get_child_count() > 0:
		return
	_active_biome = biome_id
	_clear_all()
	var cfg: Dictionary = PRESETS[biome_id]
	_build_sky_and_horizon(cfg)
	_build_low_mist(cfg)
	_build_island(cfg)
	_build_god_rays(cfg)
	_build_accents(cfg)
	_build_particles(cfg)
	if bool(cfg.get("has_rabbit", false)):
		_build_rabbit(cfg["rabbit_pos"])


func _clear_all() -> void:
	_cloud_layers.clear()
	_mist_layers.clear()
	_god_rays.clear()
	_accent_nodes.clear()
	_rabbit_root = null
	_rabbit_sprite = null
	_rabbit_shadow = null
	_rabbit_hopping = false
	for c in get_children():
		c.queue_free()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta

	for cl in _cloud_layers:
		var spd: float = float(cl["speed"])
		var span: float = float(cl["span"])
		var a := cl["a"] as Sprite2D
		var b := cl["b"] as Sprite2D
		a.position.x += spd * delta
		b.position.x += spd * delta
		if a.position.x >= span:
			a.position.x -= span * 2.0
		if b.position.x >= span:
			b.position.x -= span * 2.0

	for ml in _mist_layers:
		var spd: float = float(ml["speed"])
		var span: float = float(ml["span"])
		var s1 := ml["a"] as Sprite2D
		var s2 := ml["b"] as Sprite2D
		s1.position.x += spd * delta
		s2.position.x += spd * delta
		if s1.position.x >= span:
			s1.position.x -= span * 2.0
		if s2.position.x >= span:
			s2.position.x -= span * 2.0

	var ray_mult := 1.0 + 0.14 * sin(_time * 1.15)
	for i in range(_god_rays.size()):
		var phase_m := 1.0 + 0.12 * sin(_time * 1.15 + float(i) * 1.1)
		_god_rays[i].modulate.a = clampf(ray_mult * phase_m * 0.92, 0.60, 1.25)

	for ac in _accent_nodes:
		var sp := ac["node"] as Sprite2D
		var base_a: float = float(ac["base_a"])
		var base_sc: Vector2 = ac["base_sc"]
		var ph: float = float(ac["phase"])
		if bool(ac["flicker"]):
			var fl := 0.80 + 0.14 * sin(_time * 7.8 + ph) + 0.08 * sin(_time * 14.3 + ph * 1.7)
			sp.modulate.a = clampf(base_a * fl, 0.10, 1.0)
			sp.scale = base_sc * (0.94 + 0.10 * fl)
		else:
			var p := 0.78 + 0.22 * sin(_time * 2.1 + ph)
			sp.modulate.a = base_a * p
			sp.scale = base_sc * (0.96 + 0.06 * p)

	# Gentle playful idle breathing & occasional tiny hops for the Map 2 white bunny
	if _rabbit_root and _rabbit_sprite and not _rabbit_hopping:
		_rabbit_sprite.scale = Vector2(3.15, 3.15 * (1.0 + 0.03 * sin(_time * 4.4)))
		_rabbit_hop_timer -= delta
		if _rabbit_hop_timer <= 0.0:
			_trigger_rabbit_hop()


func _trigger_rabbit_hop() -> void:
	if not _rabbit_root or not _rabbit_sprite or _rabbit_hopping:
		return
	_rabbit_hopping = true
	# Keep bunny snugly along the sunny front-right grassy border (-24..+28 px around home)
	var step := -22.0 if _rabbit_offset_x > 8.0 else (22.0 if _rabbit_offset_x < -8.0 else (-18.0 if int(_time * 10.0) % 2 == 0 else 18.0))
	var next_off := clampf(_rabbit_offset_x + step, -28.0, 26.0)
	var dx := next_off - _rabbit_offset_x
	_rabbit_sprite.flip_h = dx < 0.0
	var target_x := _rabbit_home.x + next_off
	var target_y := _rabbit_home.y - next_off * 0.42 # Follows isometric 2:1 grass curb slope!
	_rabbit_offset_x = next_off

	var tw := create_tween()
	# Tiny crouch anticipation -> playful arc hop -> soft land squash
	tw.tween_property(_rabbit_sprite, "scale", Vector2(3.45, 2.72), 0.08).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_rabbit_root, "position:x", target_x, 0.28).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_rabbit_root, "position:y", target_y, 0.28).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_rabbit_sprite, "position:y", -22.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_rabbit_sprite, "scale", Vector2(2.88, 3.45), 0.14)
	if _rabbit_shadow:
		tw.parallel().tween_property(_rabbit_shadow, "scale", Vector2(0.70, 0.24), 0.14)
	tw.tween_property(_rabbit_sprite, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_rabbit_sprite, "scale", Vector2(3.38, 2.86), 0.14)
	if _rabbit_shadow:
		tw.parallel().tween_property(_rabbit_shadow, "scale", Vector2(0.95, 0.34), 0.14)
	tw.tween_property(_rabbit_sprite, "scale", Vector2(3.15, 3.15), 0.10)
	tw.tween_callback(func() -> void:
		_rabbit_hopping = false
		_rabbit_hop_timer = 2.0 + fmod(_time * 1.37, 1.8)
	)


func _build_sky_and_horizon(cfg: Dictionary) -> void:
	var root := Node2D.new()
	root.name = "Layer1_SkyAndHorizon"
	root.z_index = -10
	add_child(root)

	var sky_canvas := GradientSkyCanvas.new()
	sky_canvas.stops = cfg["sky_stops"]
	root.add_child(sky_canvas)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sun_col: Color = cfg["sun_col"]
	var sun_glow := Sprite2D.new()
	sun_glow.texture = _make_radial_tex(256, sun_col, Color(sun_col.r, sun_col.g, sun_col.b, 0.0))
	sun_glow.material = add_mat
	sun_glow.position = cfg["sun_pos"]
	sun_glow.scale = Vector2(4.2, 3.1)
	root.add_child(sun_glow)

	if ResourceLoader.exists(HORIZON_TEX):
		var htex := load(HORIZON_TEX) as Texture2D
		var rcols: Array = cfg["ridge_cols"]
		var ridge_specs := [
			{"y": 465.0, "w": 1760.0, "x": 460.0, "flip": false, "col": rcols[0]},
			{"y": 555.0, "w": 1680.0, "x": 580.0, "flip": true,  "col": rcols[1]},
			{"y": 645.0, "w": 1520.0, "x": 510.0, "flip": false, "col": rcols[2]},
		]
		for rs in ridge_specs:
			var sp := Sprite2D.new()
			sp.texture = htex
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.flip_h = bool(rs["flip"])
			var sc := float(rs["w"]) / maxf(1.0, float(htex.get_width()))
			sp.scale = Vector2(sc, sc)
			sp.position = Vector2(float(rs["x"]), float(rs["y"]))
			sp.modulate = rs["col"]
			root.add_child(sp)

	var hc: Color = cfg["haze_col"]
	var haze_poly := Polygon2D.new()
	haze_poly.polygon = PackedVector2Array([
		Vector2(0.0, 560.0), Vector2(1080.0, 560.0),
		Vector2(1080.0, 820.0), Vector2(0.0, 820.0),
	])
	haze_poly.vertex_colors = PackedColorArray([
		Color(hc.r, hc.g, hc.b, 0.0), Color(hc.r, hc.g, hc.b, 0.0),
		Color(hc.r, hc.g, hc.b, 0.80), Color(hc.r, hc.g, hc.b, 0.80),
	])
	root.add_child(haze_poly)

	if ResourceLoader.exists(CLOUDS_TEX):
		var ctex := load(CLOUDS_TEX) as Texture2D
		var ccols: Array = cfg["cloud_cols"]
		var cloud_specs := [
			{"y": 146.0, "w": 1340.0, "speed": 5.5,  "flip": false, "col": ccols[0], "x0": 0.0},
			{"y": 244.0, "w": 1440.0, "speed": 8.5,  "flip": true,  "col": ccols[1], "x0": -340.0},
			{"y": 330.0, "w": 1520.0, "speed": 11.5, "flip": false, "col": ccols[2], "x0": -640.0},
		]
		for cs in cloud_specs:
			var span: float = float(cs["w"])
			var sc := span / maxf(1.0, float(ctex.get_width()))
			var s1 := Sprite2D.new()
			s1.texture = ctex
			s1.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s1.centered = false
			s1.flip_h = bool(cs["flip"])
			s1.scale = Vector2(sc, sc)
			s1.position = Vector2(float(cs["x0"]), float(cs["y"]))
			s1.modulate = cs["col"]
			root.add_child(s1)

			var s2 := s1.duplicate() as Sprite2D
			s2.position.x = s1.position.x - span
			root.add_child(s2)
			_cloud_layers.append({"a": s1, "b": s2, "speed": float(cs["speed"]), "span": span})


func _build_low_mist(cfg: Dictionary) -> void:
	var root := Node2D.new()
	root.name = "Layer2_LowMistBehindIsland"
	root.z_index = -8
	add_child(root)

	var mc: Color = cfg["mist_col"]
	var mist_tex := _make_pixel_mist_tex()
	var specs := [
		{"y": 545.0, "scale": Vector2(22.0, 8.5), "speed": 6.5, "alpha": 0.24, "x0": 0.0},
		{"y": 655.0, "scale": Vector2(24.0, 9.5), "speed": 9.0, "alpha": 0.26, "x0": -480.0},
		{"y": 770.0, "scale": Vector2(22.0, 8.0), "speed": 5.0, "alpha": 0.20, "x0": -240.0},
	]
	for sp in specs:
		var sc: Vector2 = sp["scale"]
		var span := float(mist_tex.get_width()) * sc.x
		var m1 := Sprite2D.new()
		m1.texture = mist_tex
		m1.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		m1.centered = false
		m1.scale = sc
		m1.position = Vector2(float(sp["x0"]), float(sp["y"]))
		m1.modulate = Color(mc.r, mc.g, mc.b, float(sp["alpha"]))
		root.add_child(m1)

		var m2 := m1.duplicate() as Sprite2D
		m2.position.x = m1.position.x - span
		root.add_child(m2)
		_mist_layers.append({"a": m1, "b": m2, "speed": float(sp["speed"]), "span": span})

	var under := Sprite2D.new()
	under.texture = _make_radial_tex(256, Color(mc.r, mc.g, mc.b, 0.22), Color(mc.r, mc.g, mc.b, 0.0))
	under.position = Vector2(540.0, 1555.0)
	under.scale = Vector2(3.6, 0.55)
	root.add_child(under)


func _build_island(cfg: Dictionary) -> void:
	var p: String = str(cfg["island_tex"])
	if not ResourceLoader.exists(p):
		return
	var tex := load(p) as Texture2D
	var island := Sprite2D.new()
	island.name = "Layer3_IslandPlatform"
	island.texture = tex
	island.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	island.centered = false
	island.position = Vector2.ZERO
	island.scale = Vector2(1080.0 / maxf(1.0, float(tex.get_width())), 1920.0 / maxf(1.0, float(tex.get_height())))
	island.z_index = -6
	add_child(island)


func _build_god_rays(cfg: Dictionary) -> void:
	var root := Node2D.new()
	root.name = "Layer4_GodRays"
	root.z_index = -5
	add_child(root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var rc: Color = cfg["ray_col"]
	var alphas: Array = cfg["ray_alphas"]

	var shafts := [
		{"x_top": -60.0, "w_top": 125.0, "dx": 920.0, "h": 1060.0, "w_bot": 265.0, "alpha": float(alphas[0])},
		{"x_top": 115.0, "w_top": 155.0, "dx": 980.0, "h": 1180.0, "w_bot": 345.0, "alpha": float(alphas[1])},
		{"x_top": 310.0, "w_top": 98.0,  "dx": 860.0, "h": 980.0,  "w_bot": 225.0, "alpha": float(alphas[2])},
	]
	for sh in shafts:
		var holder := Polygon2D.new()
		var xt: float = float(sh["x_top"])
		var wt: float = float(sh["w_top"])
		var dx: float = float(sh["dx"])
		var h: float = float(sh["h"])
		var wb: float = float(sh["w_bot"])
		var al: float = float(sh["alpha"])
		var c_hi := Color(rc.r, rc.g, rc.b, al)
		var c_lo := Color(rc.r, rc.g, rc.b, 0.0)

		var p_tl := Vector2(xt - wt * 0.5, 0.0)
		var p_tc := Vector2(xt, 0.0)
		var p_tr := Vector2(xt + wt * 0.5, 0.0)
		var p_bl := Vector2(xt + dx - wb * 0.5, h)
		var p_bc := Vector2(xt + dx, h)
		var p_br := Vector2(xt + dx + wb * 0.5, h)

		holder.polygon = PackedVector2Array([p_tl, p_tc, p_bc, p_bl])
		holder.vertex_colors = PackedColorArray([c_lo, c_hi, c_lo, c_lo])
		holder.material = add_mat
		root.add_child(holder)

		var right_half := Polygon2D.new()
		right_half.polygon = PackedVector2Array([p_tc, p_tr, p_br, p_bc])
		right_half.vertex_colors = PackedColorArray([c_hi, c_lo, c_lo, c_lo])
		right_half.material = add_mat
		holder.add_child(right_half)
		_god_rays.append(holder)


func _build_accents(cfg: Dictionary) -> void:
	var list: Array = cfg.get("accents", [])
	if list.is_empty():
		return
	var root := Node2D.new()
	root.name = "Layer4B_LocalLighting"
	root.z_index = -4
	add_child(root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in range(list.size()):
		var item: Dictionary = list[i]
		var col: Color = item["col"]
		var sp := Sprite2D.new()
		sp.texture = _make_radial_tex(128, Color(col.r, col.g, col.b, 1.0), Color(col.r, col.g, col.b, 0.0))
		sp.material = add_mat
		sp.position = item["pos"]
		sp.scale = item["scale"]
		sp.modulate.a = col.a
		root.add_child(sp)
		_accent_nodes.append({
			"node": sp,
			"base_a": col.a,
			"base_sc": item["scale"],
			"phase": float(i) * 1.6,
			"flicker": bool(item.get("flicker", false)),
		})


func _build_particles(cfg: Dictionary) -> void:
	var root := Node2D.new()
	root.name = "Layer5_AmbientParticles"
	root.z_index = 2
	add_child(root)

	var kind: String = str(cfg.get("particles", "forest_spores"))
	if kind == "forest_spores":
		var spores := CPUParticles2D.new()
		spores.position = Vector2(520.0, 820.0)
		spores.amount = 54
		spores.lifetime = 6.8
		spores.preprocess = 4.0
		spores.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		spores.emission_rect_extents = Vector2(510.0, 520.0)
		spores.direction = Vector2(0.30, -1.0)
		spores.spread = 32.0
		spores.gravity = Vector2(5.0, -8.0)
		spores.initial_velocity_min = 14.0
		spores.initial_velocity_max = 32.0
		spores.scale_amount_min = 2.5
		spores.scale_amount_max = 4.8
		var sg := Gradient.new()
		sg.colors = PackedColorArray([
			Color("#B8FFCB", 0.0),
			Color("#B8FFCB", 0.72),
			Color("#FFE699", 0.56),
			Color("#FFE699", 0.0),
		])
		sg.offsets = PackedFloat32Array([0.0, 0.24, 0.76, 1.0])
		spores.color_ramp = sg
		root.add_child(spores)

		var leaves := CPUParticles2D.new()
		leaves.position = Vector2(240.0, 480.0)
		leaves.amount = 6
		leaves.lifetime = 9.0
		leaves.preprocess = 4.5
		leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		leaves.emission_rect_extents = Vector2(340.0, 220.0)
		leaves.direction = Vector2(0.82, 0.58)
		leaves.spread = 18.0
		leaves.gravity = Vector2(6.0, 8.0)
		leaves.initial_velocity_min = 24.0
		leaves.initial_velocity_max = 42.0
		leaves.angular_velocity_min = -45.0
		leaves.angular_velocity_max = 45.0
		leaves.texture = _make_pixel_leaf_tex()
		leaves.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		leaves.scale_amount_min = 1.6
		leaves.scale_amount_max = 2.4
		var lg := Gradient.new()
		lg.colors = PackedColorArray([
			Color("#A8CC6C", 0.0), Color("#98BE5E", 0.80),
			Color("#769A4A", 0.70), Color("#769A4A", 0.0),
		])
		lg.offsets = PackedFloat32Array([0.0, 0.15, 0.82, 1.0])
		leaves.color_ramp = lg
		root.add_child(leaves)
	else:
		# Drifting gray ash flakes + sparse smoldering embers rising from right brazier
		var ash := CPUParticles2D.new()
		ash.position = Vector2(540.0, 660.0)
		ash.amount = 62
		ash.lifetime = 7.2
		ash.preprocess = 4.5
		ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		ash.emission_rect_extents = Vector2(540.0, 480.0)
		ash.direction = Vector2(-0.55, 0.84)
		ash.spread = 28.0
		ash.gravity = Vector2(-8.0, 12.0)
		ash.initial_velocity_min = 16.0
		ash.initial_velocity_max = 36.0
		ash.scale_amount_min = 2.5
		ash.scale_amount_max = 4.8
		var ag := Gradient.new()
		ag.colors = PackedColorArray([
			Color("#DFD9E4", 0.0), Color("#DFD9E4", 0.65),
			Color("#B8B0C2", 0.50), Color("#B8B0C2", 0.0),
		])
		ag.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
		ash.color_ramp = ag
		root.add_child(ash)

		var embers := CPUParticles2D.new()
		embers.position = Vector2(962.0, 830.0)
		embers.amount = 14
		embers.lifetime = 3.2
		embers.preprocess = 1.8
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(24.0, 8.0)
		embers.direction = Vector2(-0.15, -1.0)
		embers.spread = 26.0
		embers.gravity = Vector2(-4.0, -14.0)
		embers.initial_velocity_min = 18.0
		embers.initial_velocity_max = 44.0
		embers.scale_amount_min = 2.5
		embers.scale_amount_max = 4.5
		var eg := Gradient.new()
		eg.colors = PackedColorArray([
			Color("#FFE28A", 0.0), Color("#FFA44F", 0.90),
			Color("#E05A2B", 0.65), Color("#902A14", 0.0),
		])
		eg.offsets = PackedFloat32Array([0.0, 0.20, 0.72, 1.0])
		embers.color_ramp = eg
		root.add_child(embers)


func _build_rabbit(pos: Vector2) -> void:
	if not ResourceLoader.exists(RABBIT_TEX):
		return
	var tex := load(RABBIT_TEX) as Texture2D
	_rabbit_home = pos
	_rabbit_offset_x = 0.0
	_rabbit_root = Node2D.new()
	_rabbit_root.name = "CritterRabbit"
	_rabbit_root.position = pos
	_rabbit_root.z_index = 1
	add_child(_rabbit_root)

	_rabbit_shadow = Sprite2D.new()
	_rabbit_shadow.texture = _make_radial_tex(64, Color(0.08, 0.06, 0.05, 0.56), Color(0.08, 0.06, 0.05, 0.0))
	_rabbit_shadow.position = Vector2(0.0, 2.0)
	_rabbit_shadow.scale = Vector2(0.95, 0.34)
	_rabbit_root.add_child(_rabbit_shadow)

	_rabbit_sprite = Sprite2D.new()
	_rabbit_sprite.texture = tex
	_rabbit_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rabbit_sprite.flip_h = true # Facing toward the sunlit courtyard!
	_rabbit_sprite.scale = Vector2(3.15, 3.15)
	_rabbit_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.48)
	_rabbit_root.add_child(_rabbit_sprite)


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


func _make_pixel_mist_tex() -> ImageTexture:
	var w := 64
	var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 1.0, 1.0, 0.0))
	for x in range(w):
		var wave := 0.5 + 0.35 * sin(TAU * float(x) / float(w)) + 0.15 * cos(TAU * float(x) * 2.0 / float(w))
		for y in range(h):
			var vy := 1.0 - absf((float(y) / float(h - 1)) * 2.0 - 1.0)
			var a := clampf(vy * vy * wave, 0.0, 1.0)
			a = floorf(a * 4.0) / 4.0
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_pixel_leaf_tex() -> ImageTexture:
	var img := Image.create(6, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for pt in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)]:
		img.set_pixel(pt.x, pt.y, Color.WHITE)
	return ImageTexture.create_from_image(img)
