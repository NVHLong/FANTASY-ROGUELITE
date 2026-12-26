extends SceneTree

# Run with --script res://capture_refs.gd using a 1080x1920 window.
func _initialize() -> void:
	capture.call_deferred()


func capture() -> void:
	var stage := preload("res://ReferenceStage.tscn").instantiate()
	root.add_child(stage)
	var folder := ProjectSettings.globalize_path("res://../previews").simplify_path()
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for count in [1, 3]:
		stage.get_node("Mob2").visible = count == 3
		stage.get_node("Mob3").visible = count == 3
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame == null or frame.get_size() != Vector2i(1080, 1920):
			push_error("Expected 1080x1920 viewport")
			quit(1)
			return
		if frame.save_png(folder.path_join("ref1_1v%d.png" % count)) != OK:
			quit(1)
			return
		if count == 1:
			# Align the actual rendered cells on one baseline without resampling.
			var pair := Image.create(640, 320, false, frame.get_format())
			for i in 2:
				var sprite := stage.get_node(["Hero", "Mob"][i]) as Sprite2D
				var origin := Vector2i(sprite.position) - Vector2i(32, 58) * 5
				pair.blit_rect(frame, Rect2i(origin, Vector2i(320, 320)), Vector2i(i * 320, 0))
			if pair.save_png(folder.path_join("ref1_pair_5x.png")) != OK:
				quit(1)
				return
		print("Captured 1v", count, " in ", folder)
	quit(0)
