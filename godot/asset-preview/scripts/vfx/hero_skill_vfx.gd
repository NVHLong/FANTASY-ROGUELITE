extends RefCounted
## All positions are local to container. Trigger Cael at F3 and Veyra at F2/F3.
## Each callback takes no arguments and fires once unless the cast is cleared.

const TAG := &"_hero_skill_fx"
const ICE := Color("#65caff")
const GOLD := Color("#ffb638")
const WHITE := Color("#e6fcff")


static func _root(container: Node2D) -> Node2D:
	var fx := Node2D.new()
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = blend
	fx.set_meta(TAG, true)
	container.add_child(fx)
	return fx


static func _shape(parent: Node2D, points: Array, color: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array(points)
	poly.color = color
	poly.use_parent_material = true
	parent.add_child(poly)
	return poly


static func _line(parent: Node2D, points: PackedVector2Array, color: Color, width: float) -> Line2D:
	var line := Line2D.new()
	line.points = points
	line.width = width
	line.default_color = color
	line.use_parent_material = true
	parent.add_child(line)
	return line


static func _burst(fx: Node2D, center: Vector2, tint: Color, radius: float) -> void:
	for i in 8:
		var dir := Vector2.RIGHT.rotated(i * PI / 4.0)
		var ray := _line(fx, [Vector2.ZERO, dir * (12 if i % 2 else 20)],
			tint if i % 2 else ICE, 3.0)
		ray.position = center
		var t := ray.create_tween().set_parallel()
		t.tween_property(ray, "position", center + dir * radius, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(ray, "modulate:a", 0.0, 0.16)


static func _finish(fx: Node2D, callback: Callable) -> void:
	if not fx.is_inside_tree() or fx.is_queued_for_deletion():
		return
	fx.create_tween().tween_callback(fx.queue_free).set_delay(0.19)
	if callback.is_valid():
		callback.call()


static func spawn_cael_arrow(container: Node2D, from_pos: Vector2, to_pos: Vector2,
		on_impact: Callable = Callable()) -> Node2D:
	var fx := _root(container)
	var arrow := _shape(fx, [Vector2.ZERO, Vector2(-12,-9), Vector2(-12,-5),
		Vector2(-20,-5), Vector2(-20,5), Vector2(-12,5), Vector2(-12,9)], ICE)
	arrow.position = from_pos
	arrow.rotation = (to_pos - from_pos).angle()
	_line(arrow, [Vector2(-5,0), Vector2(-48,0)], WHITE, 4)
	_line(arrow, [Vector2(-48,0), Vector2(-91,0)], ICE, 2)
	var flight := fx.create_tween()
	flight.tween_property(arrow, "position", to_pos, clampf(from_pos.distance_to(to_pos) / 2400.0, 0.10, 0.32))
	flight.tween_callback(func():
		arrow.hide()
		_burst(fx, to_pos, WHITE, 32)
		_finish(fx, on_impact)
	)
	return fx


static func spawn_veyra_lantern_cast(container: Node2D, staff_pos: Vector2,
		ally_positions: PackedVector2Array, on_pulse: Callable = Callable()) -> Node2D:
	var fx := _root(container)
	var circle := PackedVector2Array()
	for i in 17:
		circle.append(Vector2.RIGHT.rotated(i * TAU / 16.0) * 32.0)
	var ring := _line(fx, circle, GOLD, 4)
	ring.position = staff_pos
	ring.scale = Vector2.ONE * 0.25
	_burst(fx, staff_pos, GOLD, 36)
	var t := fx.create_tween()
	t.tween_property(ring, "scale", Vector2.ONE, 0.12)
	t.tween_property(ring, "modulate:a", 0.0, 0.18)
	var targets := ally_positions.duplicate()
	t.parallel().tween_interval(0.34)
	for target in targets:
		for i in 3:
			var s := 5.0 if i == 0 else 3.0
			var mote := _shape(fx, [Vector2(-s,-s), Vector2(s,-s), Vector2(s,s), Vector2(-s,s)],
				ICE if i == 1 else GOLD)
			mote.position = staff_pos
			mote.hide()
			var middle := (staff_pos + target) * 0.5 + Vector2(0, -32 - 16 * i)
			t.parallel().tween_method(_move_mote.bind(mote, staff_pos, middle, target),
				0.0, 1.0, 0.28).set_delay(0.03 * i)
	t.tween_callback(func():
		for pos in targets:
			_burst(fx, pos, GOLD, 16)
		_finish(fx, on_pulse)
	)
	return fx


static func _move_mote(t: float, mote: Polygon2D, start: Vector2, middle: Vector2, end: Vector2) -> void:
	mote.visible = t < 1.0
	mote.position = start.lerp(middle, t).lerp(middle.lerp(end, t), t).round()


static func clear_all(container: Node2D) -> void:
	for child in container.get_children():
		if child.get_meta(TAG, false):
			container.remove_child(child)
			child.queue_free()


## Trigger on the slam's contact frame. Renders BELOW red HP bars with chunky pixel-square dust bursts + flying rubble cubes.
static func spawn_boss_slam(container: Node2D, pos: Vector2,
		on_impact: Callable = Callable()) -> Node2D:
	var fx := _root(container)
	fx.position = pos
	fx.z_index = -1
	fx.z_as_relative = false
	var t := fx.create_tween().set_parallel()
	# Layered square pixel dust bursts exploding outward from Boss feet (zero smooth ovals!)
	var ring_specs := [
		[18, 152.0, 11.0, Color("#7A5937", 0.94), Color("#2B1F1B", 0.85), 0.32, 0.00],
		[14, 108.0,  9.0, Color("#C69B56", 0.92), Color("#4A3524", 0.80), 0.26, 0.02],
		[10,  68.0,  7.0, Color("#EFE0B8", 0.88), Color("#7D633A", 0.72), 0.22, 0.04],
	]
	for spec in ring_specs:
		var count: int = spec[0]
		var max_r: float = spec[1]
		var sz: float = spec[2]
		var col: Color = spec[3]
		var edge: Color = spec[4]
		var dur: float = spec[5]
		var dly: float = spec[6]
		for i in range(count):
			var ang := TAU * float(i) / float(count) + (0.14 if count == 14 else 0.0)
			var dir := Vector2(cos(ang), sin(ang) * 0.46)
			var box_s := sz + (2.0 if (i % 2 == 0) else -1.5)
			var border := _shape(fx, [
				Vector2(-box_s - 2.0, -box_s - 2.0), Vector2(box_s + 2.0, -box_s - 2.0),
				Vector2(box_s + 2.0, box_s + 2.0), Vector2(-box_s - 2.0, box_s + 2.0),
			], edge)
			border.use_parent_material = false
			border.position = (dir * 28.0).round()
			var core := _shape(border, [
				Vector2(-box_s, -box_s), Vector2(box_s, -box_s),
				Vector2(box_s, box_s), Vector2(-box_s, box_s),
			], col)
			core.use_parent_material = false
			var target := (dir * max_r + Vector2(0.0, -8.0 if (i % 3 == 0) else 4.0)).round()
			t.tween_property(border, "position", target, dur).set_delay(dly).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(border, "modulate:a", 0.0, dur * 0.82).set_delay(dly + dur * 0.18)
	# Crisp flying square pixel gravel chunks
	for i in range(16):
		var axis := Vector2.RIGHT.rotated(TAU * i / 16.0) * Vector2(1.0, 0.46)
		var gsz := 5.0 if (i % 2 == 0) else 3.5
		var rock := _shape(fx, [Vector2(-gsz, -gsz), Vector2(gsz, -gsz),
			Vector2(gsz, gsz), Vector2(-gsz, gsz)], Color("#8A7A6C") if (i % 2 == 0) else Color("#D9B25F"))
		rock.use_parent_material = false
		rock.position = (axis * 26.0).round()
		var apex := axis * 64.0 - Vector2(0, 26.0 + (i % 4) * 7.0)
		t.tween_method(_move_mote.bind(rock, rock.position, apex, axis * (96.0 + (i % 4) * 12.0)),
			0.0, 1.0, 0.26 + (i % 3) * 0.02)
	t.chain().tween_callback(fx.queue_free)
	if on_impact.is_valid():
		on_impact.call()
	return fx
