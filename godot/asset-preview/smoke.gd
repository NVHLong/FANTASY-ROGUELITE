extends SceneTree

# Test with opaque cells to cover the full animation envelope.
func _initialize() -> void:
	run_test.call_deferred()


func solid_texture(width: int, height: int, color: Color) -> ImageTexture:
	var pixels := Image.create(width, height, false, Image.FORMAT_RGBA8)
	pixels.fill(color)
	return ImageTexture.create_from_image(pixels)


func check_layout(stage: Node, zoom: int, count: int) -> bool:
	var colors := [Color.RED, Color.BLUE, Color.YELLOW, Color.CYAN]
	var slots := ["Hero", "Mob", "Mob2", "Mob3"]
	var boxes: Array[Rect2i] = []
	var margin := 1080
	var gap := 1080
	for i in slots.size():
		var unit := stage.get_node(slots[i]) as Sprite2D
		unit.visible = i <= count
		if not unit.visible:
			continue
		unit.texture = solid_texture(64, 64, colors[i])
		unit.scale = Vector2.ONE * zoom
		var box := Rect2i(Vector2i(unit.position) - Vector2i(32, 58) * zoom, Vector2i(64, 64) * zoom)
		margin = mini(margin, mini(box.position.x, 1080 - box.end.x))
		if margin < 0 or box.position.y < 0 or box.end.y > stage.get_node("HUD/Cards").position.y:
			return false
		for other in boxes:
			var separation := (box.get_center() - other.get_center()).abs() - box.size
			gap = mini(gap, maxi(separation.x, separation.y))
		boxes.append(box)
	if gap < 0:
		return false
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.get_size() != Vector2i(1080, 1920):
		return false
	for i in boxes.size():
		var box := boxes[i]
		for point in [box.position, box.get_center(), box.end - Vector2i.ONE]:
			if not frame.get_pixelv(point).is_equal_approx(colors[i]):
				return false
		if frame.get_pixelv(box.end).is_equal_approx(colors[i]):
			return false
	var top := frame.get_pixel(855, 1374)
	var base := frame.get_pixel(855, 1430)
	if top.g < 0.9 or base.g < 0.75 or base.g >= top.g:
		return false
	print("PASS 1080x1920 ", zoom, "x 1v", count, " side margin=", margin, " min axis gap=", gap)
	return true


func check_idle(stage: Node) -> bool:
	var units: Array[Sprite2D] = [stage.get_node("Hero"), stage.get_node("Mob")]
	for unit in units:
		var player := unit.get_node("AnimationPlayer") as AnimationPlayer
		var clip := "idle_" + str(unit.get_meta("direction"))
		if player.autoplay != clip or unit.hframes != 4 or unit.scale != Vector2(5, 5):
			return false
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		unit.get_node("ContactShadow").visible = false
		player.play(clip)
		player.advance(0.05)
	for index in [0, 1, 2, 3, 0]:
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame == null or frame.get_size() != Vector2i(1080, 1920):
			return false
		for unit in units:
			if unit.frame != index or not check_cell(unit, frame, index):
				return false
			unit.get_node("AnimationPlayer").advance([0.25, 0.25, 0.375, 0.125][index])
		print("PASS NE and SW 5x frame ", index)
	return true


func check_cell(unit: Sprite2D, frame: Image, index: int) -> bool:
	var strip := unit.texture.get_image()
	var origin := Vector2i(unit.position) - Vector2i(32, 58) * 5
	var background := frame.get_pixelv(origin)
	for y in 64:
		for x in 64:
			var expected := strip.get_pixel(index * 64 + x, y)
			if expected.a == 0:
				expected = background
			var corner := origin + Vector2i(x, y) * 5
			for point in [corner, corner + Vector2i(4, 4)]:
				var actual := frame.get_pixelv(point)
				if Vector3(actual.r - expected.r, actual.g - expected.g, actual.b - expected.b).length() > 0.02:
					print("Unexpected pixel ", point, " ", actual, " vs ", expected)
					return false
	return true


func run_test() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	root.add_child(stage)
	if not await check_idle(stage):
		push_error("Paired idle playback failed")
		quit(1)
		return
	stage.set_group(true)
	for actor in stage.units:
		actor.get_node("AnimationPlayer").stop()
		actor.hframes = 1
	var prop = stage.get_node("Prop")
	prop.slices = 8
	prop.spacing = 2
	prop.sheet = solid_texture(128, 16, Color.GREEN)
	for zoom in [5, 6]:
		for count in [1, 2, 3]:
			if not await check_layout(stage, zoom, count):
				push_error("Layout or stack failed at %dx 1v%d" % [zoom, count])
				quit(1)
				return
	quit(0)
