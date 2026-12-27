extends SceneTree
# godot --headless --path godot/asset-preview --script ../../pipeline/processing/build_meadow.gd
const SOURCE := "art/environments/env_01/raw/env_001_meadow_v001.png"
const DEST := "art/environments/env_001/processed"
const SIZE := Vector2i(1080, 1920)


func _initialize() -> void:
	var root_path := ProjectSettings.globalize_path("res://../../").simplify_path()
	var folder := root_path.path_join(DEST)
	var source := Image.load_from_file(root_path.path_join(SOURCE))
	if source == null or source.get_size() != Vector2i(756, 1344):
		push_error("Expected the original 756x1344 meadow")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	# Discard all source rows at and below 1056 before interpolation.
	var crop := source.get_region(Rect2i(0, 0, 756, 1056))
	crop.resize(1080, 1509, Image.INTERPOLATE_CUBIC)
	var soft := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	for y in SIZE.y:
		var arena := smoothstep(110, 400, y) * (1.0 - smoothstep(1320, 1510, y))
		# Ease the extension into the card tray, preserving the original field of view.
		var fade := smoothstep(1330, 1670, y)
		var tray := Color("#51513d").lerp(Color("#252832"), smoothstep(1420, 1920, y))
		var sy := y if y < 1509 else 3017 - y
		for x in SIZE.x:
			var c := crop.get_pixel(x, sy)
			var luma := c.get_luminance()
			c = c.lerp(Color(luma, luma, luma), 0.12 * arena)
			c = c.lerp(Color(0.73, 0.73, 0.73), 0.12 * arena)
			soft.set_pixel(x, y, c.lerp(tray, fade))
	# Exact 5x5 area average followed by mild six-bit-per-channel quantization.
	var pixel := Image.create(216, 384, false, Image.FORMAT_RGB8)
	for y in 384:
		for x in 216:
			var total := Vector3.ZERO
			for dy in 5:
				for dx in 5:
					var c := soft.get_pixel(5*x + dx, 5*y + dy)
					total += Vector3(c.r, c.g, c.b)
			var q := (total * (63.0/25.0)).round() / 63.0
			pixel.set_pixel(x, y, Color(q.x, q.y, q.z))
	for variant in {"env_001_soft_hi": soft, "env_001_pixel_216x384": pixel}:
		var image := soft if variant == "env_001_soft_hi" else pixel
		var name: String = variant + ".png"
		if image.save_png(folder.path_join(name)) != OK or image.save_png("res://" + name) != OK:
			quit(1)
			return
		print(name, " ", image.get_size())
	quit(0)
