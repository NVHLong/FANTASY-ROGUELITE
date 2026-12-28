extends RefCounted

# Separate channels allow the location pin to bob while its parent travels.
static func _replace(node: Node, key: StringName) -> Tween:
	var old: Tween = node.get_meta(key) if node.has_meta(key) else null
	if old != null and old.is_valid():
		old.kill()
	var tween := node.create_tween()
	node.set_meta(key, tween)
	return tween


static func apply_fire_flicker(light_node: Light2D, base_energy: float, speed: float, phase: float) -> Tween:
	var tween := _replace(light_node, &"_fire_fx")
	var update := func(t: float):
		var a := t + phase
		light_node.energy = maxf(0.0, base_energy * (1.0 + 0.10 * sin(a) + 0.06 * sin(3.0 * a)))
	update.call(0.0)
	if speed <= 0.0:
		tween.tween_interval(0.001)
	else:
		tween.set_loops().tween_method(update, 0.0, TAU, TAU / speed)
	return tween


static func move_token_along_path(token_node: Node2D, curve_points: PackedVector2Array,
		duration: float, on_arrived: Callable = Callable()) -> Tween:
	var tween := _replace(token_node, &"_route_fx")
	if curve_points.is_empty():
		tween.tween_interval(0.001)
		return tween
	var path := Curve2D.new()
	for point in curve_points:
		if path.point_count == 0 or path.get_point_position(path.point_count - 1) != point:
			path.add_point(point)
	token_node.position = curve_points[0]
	var length_px := path.get_baked_length()
	if duration > 0.0 and length_px > 0.0:
		tween.tween_method(func(distance: float):
			token_node.position = path.sample_baked(distance)
		, 0.0, length_px, duration)
	var end := curve_points[-1]
	tween.tween_callback(func():
		token_node.position = end
		if on_arrived.is_valid():
			on_arrived.call()
	)
	return tween


static func bob_marker(marker: Node2D, amplitude := 5.0, period := 1.6) -> Tween:
	var tween := _replace(marker, &"_bob_fx")
	if not marker.has_meta("_bob_base"):
		marker.set_meta("_bob_base", marker.position.y)
	var base: float = marker.get_meta("_bob_base")
	tween.set_loops().tween_method(func(t: float):
		marker.position.y = base - amplitude * sin(t)
	, 0.0, TAU, maxf(period, 0.01))
	return tween
