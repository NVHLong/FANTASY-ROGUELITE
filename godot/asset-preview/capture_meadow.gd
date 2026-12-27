extends SceneTree

# --resolution 1080x1920 --script res://capture_meadow.gd
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1080, 1920)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(stage)
	var folder := ProjectSettings.globalize_path("res://../previews/env_001").simplify_path()
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var key := InputEventKey.new()
	key.keycode = KEY_B
	key.pressed = true
	for mode in ["1v1", "3v3", "3v_boss"]:
		stage.set_formation(mode, 5)
		var pair := Image.create(2160, 1920, false, Image.FORMAT_RGB8)
		for i in 4:
			stage._unhandled_key_input(key)
			print("mode ", stage.floor_mode, " viewport ", viewport.size)
			if stage.floor_mode != (i+1)%4:
				quit(1)
				return
			if i > 1:
				continue
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := viewport.get_texture().get_image()

			if frame == null or frame.get_size() != Vector2i(1080, 1920):
				quit(1)
				return
			frame.convert(Image.FORMAT_RGB8)
			var file := "%s_%s.png" % [mode, "soft" if i == 0 else "pixel"]
			if frame.save_png(folder.path_join(file)) != OK:
				quit(1)
				return
			pair.blit_rect(frame, Rect2i(0,0,1080,1920), Vector2i(1080*i,0))
			print("Saved ", file)
		if pair.save_png(folder.path_join(mode + "_comparison.png")) != OK:
			quit(1)
			return
		pair.resize(900, 800, Image.INTERPOLATE_BILINEAR)
		pair.save_png("res://.godot/" + mode + "_review.png")
	quit(0)
