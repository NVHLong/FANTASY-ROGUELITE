extends Node2D

# Lightweight procedural FX + floating pops for Instant Click-to-Cast Showcase Choreography (0 NB3 credits)

var _slashes: Array[Dictionary] = []
var _barriers: Array[Dictionary] = []
var _heal_shafts: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _pops: Array[Dictionary] = []
var _shake_time := 0.0
var _shake_amp := 0.0
var _stage_root: Node2D = null
var _stage_base_pos := Vector2.ZERO


func setup(stage: Node2D) -> void:
	_stage_root = stage
	_stage_base_pos = stage.position
	z_index = 18


func _process(delta: float) -> void:
	var dirty := false
	if _shake_time > 0.0 and _stage_root:
		_shake_time = maxf(0.0, _shake_time - delta)
		var mag := _shake_amp * (_shake_time / 0.22)
		_stage_root.position = _stage_base_pos + Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
		if _shake_time <= 0.0:
			_stage_root.position = _stage_base_pos

	for arr in [_slashes, _barriers, _heal_shafts]:
		for i in range(arr.size() - 1, -1, -1):
			arr[i]["t"] += delta
			dirty = true
			if arr[i]["t"] >= arr[i]["dur"]:
				arr.remove_at(i)

	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["t"] += delta
		sp["pos"] += sp["vel"] * delta
		sp["vel"] *= 0.92
		dirty = true
		if sp["t"] >= sp["dur"]:
			_sparks.remove_at(i)

	for i in range(_pops.size() - 1, -1, -1):
		var pop: Dictionary = _pops[i]
		pop["t"] += delta
		var lbl: Label = pop["node"]
		var frac: float = clampf(pop["t"] / pop["dur"], 0.0, 1.0)
		lbl.position = pop["start"] + Vector2(0.0, -56.0 * ease(frac, 0.35))
		var sc: float = 1.25 - 0.25 * clampf(frac * 3.5, 0.0, 1.0)
		lbl.scale = Vector2.ONE * sc
		lbl.modulate.a = 1.0 - smoothstep(0.65, 1.0, frac)
		if pop["t"] >= pop["dur"]:
			lbl.queue_free()
			_pops.remove_at(i)

	if dirty:
		queue_redraw()
	elif _heal_shafts.is_empty() and _barriers.is_empty() and _slashes.is_empty() and _sparks.is_empty():
		pass


func fade_out_heal_shafts() -> void:
	for h in _heal_shafts:
		h["t"] = maxf(float(h["t"]), float(h["dur"]) * 0.85)
	queue_redraw()


func clear_all() -> void:
	_slashes.clear()
	_barriers.clear()
	_heal_shafts.clear()
	_sparks.clear()
	for pop in _pops:
		if is_instance_valid(pop["node"]):
			pop["node"].queue_free()
	_pops.clear()
	_shake_time = 0.0
	if _stage_root:
		_stage_root.position = _stage_base_pos
	queue_redraw()


func spawn_slash(pos: Vector2, golden: bool, reverse: bool = false) -> void:
	_slashes.append({
		"pos": pos,
		"golden": golden,
		"reverse": reverse,
		"t": 0.0,
		"dur": 0.32 if golden else 0.26,
	})
	var count := 16 if golden else 11
	for _i in range(count):
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(120.0, 310.0 if golden else 240.0)
		_sparks.append({
			"pos": pos + Vector2(randf_range(-16, 16), randf_range(-16, 16)),
			"vel": Vector2.from_angle(ang) * spd,
			"color": Color("#FFE678") if golden else Color("#F2FAFF"),
			"edge": Color("#E37836") if golden else Color("#6FB8E8"),
			"size": randf_range(4.0, 8.0),
			"t": 0.0,
			"dur": randf_range(0.24, 0.44),
		})
	if golden:
		_shake_time = 0.22
		_shake_amp = 7.5
	queue_redraw()


func spawn_barrier(pos: Vector2, duration: float = 0.62) -> void:
	_barriers.append({"pos": pos, "t": 0.0, "dur": duration})
	for _i in range(8):
		var ang := randf_range(0.0, TAU)
		_sparks.append({
			"pos": pos + Vector2(cos(ang) * 44.0, sin(ang) * 62.0),
			"vel": Vector2(cos(ang) * 24.0, -55.0),
			"color": Color("#A8F5FF"),
			"edge": Color("#E5C470"),
			"size": 5.0,
			"t": 0.0,
			"dur": 0.45,
		})
	queue_redraw()


func spawn_heal(pos: Vector2, duration: float = 0.68) -> void:
	_heal_shafts.append({"pos": pos, "t": 0.0, "dur": duration})
	for _i in range(12):
		_sparks.append({
			"pos": pos + Vector2(randf_range(-42, 42), randf_range(-20, 40)),
			"vel": Vector2(randf_range(-14, 14), randf_range(-150, -70)),
			"color": Color("#B8FFCA"),
			"edge": Color("#3AC98A"),
			"size": randf_range(4.0, 7.0),
			"t": 0.0,
			"dur": randf_range(0.42, 0.65),
		})
	queue_redraw()


func spawn_ko_dust(pos: Vector2, is_boss: bool = false) -> void:
	var count := 20 if is_boss else 12
	var spread_x := 85.0 if is_boss else 48.0
	for _i in range(count):
		_sparks.append({
			"pos": pos + Vector2(randf_range(-spread_x, spread_x), randf_range(-36.0, 6.0)),
			"vel": Vector2(randf_range(-32.0, 32.0), randf_range(-95.0, -35.0)),
			"color": Color("#D8D2C5"),
			"edge": Color("#5E5852"),
			"size": randf_range(5.0, 9.0 if is_boss else 7.0),
			"t": 0.0,
			"dur": randf_range(0.40, 0.68),
		})
	queue_redraw()


func spawn_pop(pos: Vector2, text: String, color: Color, font_size: int = 34) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(90, 24)
	lbl.size = Vector2(180, 48)
	lbl.pivot_offset = Vector2(90, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#1B1416"))
	lbl.add_theme_constant_override("outline_size", 7)
	add_child(lbl)
	_pops.append({"node": lbl, "start": lbl.position, "t": 0.0, "dur": 0.78})


func _draw() -> void:
	# 1. Emerald-teal vertical heal shafts
	for h in _heal_shafts:
		var frac: float = clampf(h["t"] / h["dur"], 0.0, 1.0)
		var alpha: float = sin(frac * PI) * 0.52
		var p: Vector2 = h["pos"]
		draw_rect(Rect2(p.x - 46, p.y - 260, 92, 275), Color(0.22, 0.86, 0.62, alpha * 0.42))
		draw_rect(Rect2(p.x - 24, p.y - 275, 48, 290), Color(0.66, 1.0, 0.80, alpha * 0.65))
		draw_rect(Rect2(p.x - 8, p.y - 290, 16, 300), Color(0.92, 1.0, 0.95, alpha * 0.85))
		# Ground emerald ring
		draw_arc(p + Vector2(0, 6), 54.0 * (0.7 + 0.45 * frac), 0.0, TAU, 28, Color(0.42, 0.96, 0.72, alpha), 4.0, true)

	# 2. Cyan-brass barrier shimmer
	for b in _barriers:
		var frac: float = clampf(b["t"] / b["dur"], 0.0, 1.0)
		var alpha: float = sin(frac * PI) * 0.78
		var p: Vector2 = b["pos"] + Vector2(0, -96)
		var pts := PackedVector2Array()
		for k in range(6):
			var a := -PI * 0.5 + k * TAU / 6.0
			pts.append(p + Vector2(cos(a) * 68.0, sin(a) * 86.0))
		draw_colored_polygon(pts, Color(0.34, 0.86, 0.96, alpha * 0.24))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, Color(0.90, 0.77, 0.44, alpha * 0.95), 4.0, true)
		var inner := PackedVector2Array()
		for k in range(6):
			var a := -PI * 0.5 + k * TAU / 6.0
			inner.append(p + Vector2(cos(a) * 56.0, sin(a) * 72.0))
		inner.append(inner[0])
		draw_polyline(inner, Color(0.74, 0.98, 1.0, alpha * 0.85), 2.5, true)

	# 3. White / Golden pixel slash arcs
	for s in _slashes:
		var frac: float = clampf(s["t"] / s["dur"], 0.0, 1.0)
		var alpha: float = 1.0 - smoothstep(0.45, 1.0, frac)
		var p: Vector2 = s["pos"]
		var gold: bool = s["golden"]
		var rev: bool = s["reverse"]
		var radius: float = (128.0 if gold else 98.0) * (0.85 + 0.25 * frac)
		var start_a := (-0.65 if not rev else 2.5)
		var end_a := (1.15 if not rev else 4.3)
		var outer_col := Color(0.95, 0.54, 0.18, alpha * 0.85) if gold else Color(0.44, 0.74, 0.96, alpha * 0.85)
		var mid_col := Color(1.0, 0.84, 0.34, alpha * 0.95) if gold else Color(0.86, 0.95, 1.0, alpha * 0.95)
		var core_col := Color(1.0, 0.99, 0.92, alpha)
		draw_arc(p, radius, start_a, end_a, 24, outer_col, 24.0 if gold else 16.0, false)
		draw_arc(p, radius - 4.0, start_a + 0.06, end_a - 0.06, 24, mid_col, 14.0 if gold else 10.0, false)
		draw_arc(p, radius - 7.0, start_a + 0.14, end_a - 0.14, 24, core_col, 6.0 if gold else 4.5, false)

	# 4. Crisp square pixel sparks
	for sp in _sparks:
		var frac: float = clampf(sp["t"] / sp["dur"], 0.0, 1.0)
		var alpha: float = 1.0 - frac
		var sz: float = sp["size"] * (1.0 - 0.45 * frac)
		var pos: Vector2 = sp["pos"]
		var ec: Color = sp["edge"]
		ec.a = alpha
		var cc: Color = sp["color"]
		cc.a = alpha
		draw_rect(Rect2(pos - Vector2(sz + 1, sz + 1) * 0.5, Vector2(sz + 2, sz + 2)), ec)
		draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), cc)
