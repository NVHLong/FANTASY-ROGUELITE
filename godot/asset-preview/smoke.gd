extends SceneTree

# Renderer test only. No textures are written to disk.
func _initialize() -> void:
	run_test.call_deferred()


func solid_texture(width: int, color: Color) -> ImageTexture:
	var pixels := Image.create(width, 16, false, Image.FORMAT_RGBA8)
	pixels.fill(color)
	return ImageTexture.create_from_image(pixels)


func run_test() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	root.add_child(stage)
	stage.get_node("Hero").texture = solid_texture(16, Color.RED)
	var prop = stage.get_node("Prop")
	prop.slices = 8
	prop.spacing = 2
	prop.sheet = solid_texture(128, Color.GREEN)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.get_size() != Vector2i(1080, 1920):
		push_error("Expected a 1080x1920 graphical viewport")
		quit(1)
		return
	var hero := frame.get_pixel(300, 1060)
	var top := frame.get_pixel(760, 1164)
	var base := frame.get_pixel(760, 1220)
	print("Hero ", hero, " stack top ", top, " base ", base)
	if hero.r < 0.9 or top.g < 0.9 or base.g < 0.75 or base.g >= top.g:
		push_error("Missing sprite or stack layers")
		quit(1)
		return
	print("PASS 1080x1920 hero and eight-slice SpriteStack2D")
	quit(0)
