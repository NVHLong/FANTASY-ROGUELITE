extends Node2D
## Dynamic 9-layer backdrop & environmental VFX for Map 4 (Verdant Sanctum · Boss).
## WebGL2 (gl_compatibility, single-threaded) safe: CPUParticles2D + BLEND_MODE_ADD only.
## Strictly isolated to biome_id == "verdant_sanctum"; does not affect the other 3 maps.

const ISLAND_TEX := "res://environments/battle_arenas/verdant_sanctum_island.png"
const CLOUDS_TEX := "res://environments/battle_arenas/clouds_pixel_strip.png"
const HORIZON_TEX := "res://environments/battle_arenas/horizon_sanctum_strip.png"

const RUNE_PILLAR_POS := Vector2(114.0, 800.0) # Exact golden glyph center on left stone pillar (1080x1920)
const RUNE_PULSE_PERIOD := 2.5

var _cloud_layers: Array[Dictionary] = []
var _mist_layers: Array[Dictionary] = []
var _god_rays: Array[Polygon2D] = []
var _rune_outer: Sprite2D = null
var _rune_inner: Sprite2D = null
var _time := 0.0


class DawnSkyCanvas extends Node2D:
	func _draw() -> void:
		# Layer 1 base: misty jade dawn gradient -> warm upper-left cream -> deep HUD slate-navy #141F2B
		var stops := [
			[0.0,    Color("#4C6B62")],
			[250.0,  Color("#769081")],
			[470.0,  Color("#9CA88D")],
			[670.0,  Color("#B8BE9E")],
			[890.0,  Color("#5C6A66")],
			[1120.0, Color("#24333D")],
			[1460.0, Color("#141F2B")],
			[1920.0, Color("#141F2B")],
		]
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


func _ready() -> void:
	name = "VerdantSanctumDynamicStage"
	_build_layer1_sky_and_horizon()
	_build_layer2_low_mist()
	_build_layer3_island()
	_build_layer4_god_rays()
	_build_layer5_ambient_spores()
	_build_layer6_rune_pillar_pulse()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta

	# Layer 1: Slow left-to-right drifting pixel clouds (5.5 - 11.5 px/s) with seamless horizontal wrap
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

	# Layer 2: Gentle low mist drifting behind rear island walls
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

	# Layer 4: Breathing ~45 deg diagonal sunbeams: sin(msec * 0.001) * 0.03 + 0.18
	var ray_alpha := sin(float(Time.get_ticks_msec()) * 0.001) * 0.03 + 0.18
	for i in range(_god_rays.size()):
		var mult := 1.0 if i == 1 else (0.85 if i == 0 else 0.72)
		_god_rays[i].modulate.a = clampf(ray_alpha * mult / 0.18, 0.55, 1.35)

	# Layer 6: Gentle 2.5s rhythmic pulse on left stone pillar's golden rune
	var p := 0.5 + 0.5 * sin(_time * TAU / RUNE_PULSE_PERIOD)
	if _rune_outer:
		_rune_outer.modulate.a = lerpf(0.38, 0.76, p)
		_rune_outer.scale = Vector2(0.88, 1.26) * lerpf(0.95, 1.08, p)
	if _rune_inner:
		_rune_inner.modulate.a = lerpf(0.50, 0.92, p)
		_rune_inner.scale = Vector2(0.38, 0.66) * lerpf(0.94, 1.06, p)


func _build_layer1_sky_and_horizon() -> void:
	var root := Node2D.new()
	root.name = "Layer1_SkyAndHorizon"
	root.z_index = -10
	add_child(root)

	# Dawn gradient base (#4C6B62 -> #9CA88D -> #141F2B)
	var sky_canvas := DawnSkyCanvas.new()
	root.add_child(sky_canvas)

	# Warm golden-cream dawn sun glow at upper-left (#E6D5B4)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sun_glow := Sprite2D.new()
	sun_glow.texture = _make_radial_tex(256, Color("#E6D5B4", 0.36), Color("#E6D5B4", 0.0))
	sun_glow.material = add_mat
	sun_glow.position = Vector2(180.0, 220.0)
	sun_glow.scale = Vector2(4.0, 3.0)
	root.add_child(sun_glow)

	# Distant misty mountains & ruin silhouettes (#5C6A66, alpha 0.42 - 0.58)
	if ResourceLoader.exists(HORIZON_TEX):
		var htex := load(HORIZON_TEX) as Texture2D
		var ridge_specs := [
			{"y": 465.0, "w": 1760.0, "x": 460.0, "flip": false, "col": Color("#75847C", 0.44)},
			{"y": 555.0, "w": 1680.0, "x": 580.0, "flip": true,  "col": Color("#5C6A66", 0.56)},
			{"y": 645.0, "w": 1520.0, "x": 510.0, "flip": false, "col": Color("#46585A", 0.50)},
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

	# Soft lower haze blending horizon bottom into mid-dark sky so zero straight ridge seam shows
	var haze_poly := Polygon2D.new()
	haze_poly.polygon = PackedVector2Array([
		Vector2(0.0, 560.0), Vector2(1080.0, 560.0),
		Vector2(1080.0, 820.0), Vector2(0.0, 820.0),
	])
	haze_poly.vertex_colors = PackedColorArray([
		Color("#5C6A66", 0.0), Color("#5C6A66", 0.0),
		Color("#4C5E5C", 0.82), Color("#4C5E5C", 0.82),
	])
	root.add_child(haze_poly)

	# 3 drifting pixel cloud layers (left -> right, speed ~5.5 to 11.5 px/s)
	if ResourceLoader.exists(CLOUDS_TEX):
		var ctex := load(CLOUDS_TEX) as Texture2D
		var cloud_specs := [
			{"y": 152.0, "w": 1340.0, "speed": 5.5,  "flip": false, "col": Color("#F5EBD6", 0.80), "x0": 0.0},
			{"y": 248.0, "w": 1440.0, "speed": 8.5,  "flip": true,  "col": Color("#EAE2CE", 0.60), "x0": -320.0},
			{"y": 332.0, "w": 1520.0, "speed": 11.5, "flip": false, "col": Color("#DCE2D1", 0.44), "x0": -620.0},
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


func _build_layer2_low_mist() -> void:
	var root := Node2D.new()
	root.name = "Layer2_LowMistBehindIsland"
	root.z_index = -8
	add_child(root)

	# Procedural crisp low-res pixel mist ribbon texture (64x16 nearest -> blocky soft pixel mist!)
	var mist_tex := _make_pixel_mist_tex()
	var specs := [
		{"y": 545.0, "scale": Vector2(22.0, 8.5), "speed": 6.5,  "alpha": 0.25, "x0": 0.0},
		{"y": 650.0, "scale": Vector2(24.0, 9.5), "speed": 9.0,  "alpha": 0.28, "x0": -480.0},
		{"y": 770.0, "scale": Vector2(22.0, 8.0), "speed": 5.0,  "alpha": 0.22, "x0": -240.0},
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
		m1.modulate = Color("#DCE2D1", float(sp["alpha"]))
		root.add_child(m1)

		var m2 := m1.duplicate() as Sprite2D
		m2.position.x = m1.position.x - span
		root.add_child(m2)
		_mist_layers.append({"a": m1, "b": m2, "speed": float(sp["speed"]), "span": span})

	# Subtle pale under-plinth floating mist tucked below the floating island (y ~ 1510..1600)
	var under := Sprite2D.new()
	under.texture = _make_radial_tex(256, Color("#DCE2D1", 0.20), Color("#DCE2D1", 0.0))
	under.position = Vector2(540.0, 1555.0)
	under.scale = Vector2(3.6, 0.55)
	root.add_child(under)


func _build_layer3_island() -> void:
	if not ResourceLoader.exists(ISLAND_TEX):
		return
	var tex := load(ISLAND_TEX) as Texture2D
	var island := Sprite2D.new()
	island.name = "Layer3_IslandPlatform"
	island.texture = tex
	island.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	island.centered = false
	island.position = Vector2.ZERO
	island.scale = Vector2(1080.0 / maxf(1.0, float(tex.get_width())), 1920.0 / maxf(1.0, float(tex.get_height())))
	island.z_index = -6
	add_child(island)


func _build_layer4_god_rays() -> void:
	var root := Node2D.new()
	root.name = "Layer4_GodRays"
	root.z_index = -5
	add_child(root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# 3 soft ~45 deg sunbeam shafts pouring from top-left down across the courtyard (#F4E6C8, alpha ~0.15-0.22)
	# Each shaft is built as a soft feathered quad pair (outer=0 -> core=alpha -> outer=0) so edges never look harsh
	var shafts := [
		{"x_top": -60.0,  "w_top": 120.0, "dx": 920.0, "h": 1060.0, "w_bot": 260.0, "alpha": 0.14},
		{"x_top": 115.0,  "w_top": 150.0, "dx": 980.0, "h": 1180.0, "w_bot": 340.0, "alpha": 0.17},
		{"x_top": 310.0,  "w_top": 95.0,  "dx": 860.0, "h": 980.0,  "w_bot": 220.0, "alpha": 0.13},
	]
	for sh in shafts:
		var holder := Polygon2D.new()
		var xt: float = float(sh["x_top"])
		var wt: float = float(sh["w_top"])
		var dx: float = float(sh["dx"])
		var h: float = float(sh["h"])
		var wb: float = float(sh["w_bot"])
		var al: float = float(sh["alpha"])
		var c_hi := Color("#F4E6C8", al)
		var c_lo := Color("#F4E6C8", 0.0)

		# Left half (edge 0 -> center al) + right half (center al -> edge 0)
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


func _build_layer5_ambient_spores() -> void:
	var root := Node2D.new()
	root.name = "Layer5_AmbientSpores"
	root.z_index = 2
	add_child(root)

	# 1. Sunlit pixel spores / dust (#F4E6C8 & #D9B25F, 2-3.5 px crisp squares, alpha ~0.42-0.48, drifting TL -> BR)
	var spores := CPUParticles2D.new()
	spores.name = "SunlitSpores"
	spores.position = Vector2(460.0, 680.0)
	spores.amount = 48
	spores.lifetime = 7.5
	spores.preprocess = 5.0
	spores.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spores.emission_rect_extents = Vector2(540.0, 560.0)
	spores.direction = Vector2(0.74, 0.67)
	spores.spread = 22.0
	spores.gravity = Vector2(4.0, 3.0)
	spores.initial_velocity_min = 16.0
	spores.initial_velocity_max = 36.0
	spores.scale_amount_min = 2.0
	spores.scale_amount_max = 3.8
	var s_grad := Gradient.new()
	s_grad.colors = PackedColorArray([
		Color("#F4E6C8", 0.0),
		Color("#F4E6C8", 0.48),
		Color("#D9B25F", 0.42),
		Color("#D9B25F", 0.0),
	])
	s_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	spores.color_ramp = s_grad
	root.add_child(spores)

	# 2. Occasional tiny drifting pixel leaves gliding gently across the sunlit sanctuary
	var leaves := CPUParticles2D.new()
	leaves.name = "DriftingLeaves"
	leaves.position = Vector2(260.0, 480.0)
	leaves.amount = 5
	leaves.lifetime = 9.5
	leaves.preprocess = 5.0
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(360.0, 260.0)
	leaves.direction = Vector2(0.80, 0.60)
	leaves.spread = 18.0
	leaves.gravity = Vector2(6.0, 8.0)
	leaves.initial_velocity_min = 24.0
	leaves.initial_velocity_max = 46.0
	leaves.angular_velocity_min = -45.0
	leaves.angular_velocity_max = 45.0
	leaves.texture = _make_pixel_leaf_tex()
	leaves.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	leaves.scale_amount_min = 1.4
	leaves.scale_amount_max = 2.1
	var l_grad := Gradient.new()
	l_grad.colors = PackedColorArray([
		Color("#B5C878", 0.0),
		Color("#A6BE6A", 0.75),
		Color("#849E52", 0.68),
		Color("#849E52", 0.0),
	])
	l_grad.offsets = PackedFloat32Array([0.0, 0.15, 0.82, 1.0])
	leaves.color_ramp = l_grad
	root.add_child(leaves)


func _build_layer6_rune_pillar_pulse() -> void:
	var root := Node2D.new()
	root.name = "Layer6_RunePillarPulse"
	root.z_index = -4
	root.position = RUNE_PILLAR_POS
	add_child(root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_rune_outer = Sprite2D.new()
	_rune_outer.texture = _make_radial_tex(128, Color("#D9B25F", 0.72), Color("#D9B25F", 0.0))
	_rune_outer.material = add_mat
	_rune_outer.scale = Vector2(0.88, 1.26)
	root.add_child(_rune_outer)

	_rune_inner = Sprite2D.new()
	_rune_inner.texture = _make_radial_tex(96, Color("#FFF4C8", 0.88), Color("#D9B25F", 0.0))
	_rune_inner.material = add_mat
	_rune_inner.scale = Vector2(0.38, 0.66)
	root.add_child(_rune_inner)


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
			# Quantize alpha into 4 crisp pixel-art mist steps
			a = floorf(a * 4.0) / 4.0
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_pixel_leaf_tex() -> ImageTexture:
	var img := Image.create(6, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for pt in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)]:
		img.set_pixel(pt.x, pt.y, Color.WHITE)
	return ImageTexture.create_from_image(img)
