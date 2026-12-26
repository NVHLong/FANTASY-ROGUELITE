extends SceneTree

# Run with --resolution 1080x1920 --script res://capture_idle.gd
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	root.add_child(stage)
	var folder := ProjectSettings.globalize_path("res://../previews").simplify_path()
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for unit in stage.units:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for equal in [true, false]:
		stage.set_timing(equal)
		var counts := [0, 0, 0, 0]
		for tick in 80:
			for i in stage.units.size():
				var unit: Sprite2D = stage.units[i]
				var phase: int = (tick + [0, 0, 20, 40][i]) % 80
				var expected := int(phase / 20.0) if equal else (0 if phase < 10 else 1 if phase < 40 else 2 if phase < 70 else 3)
				var player := unit.get_node("AnimationPlayer") as AnimationPlayer
				player.advance(0.00625 if tick == 0 else 0.0125)
				if unit.frame != expected:
					push_error("Unexpected frame at tick %d for %s" % [tick, unit.name])
					quit(1)
					return
			counts[stage.units[0].frame] += 1
		print("Equal timing ", equal, " ticks at 80 Hz ", counts)
	stage.set_timing(false)
	for warm in [true, false]:
		stage.set_floor(warm)
		for count in [1, 3]:
			stage.set_group(count == 3)
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame == null or frame.get_size() != Vector2i(1080, 1920):
				quit(1)
				return
			var file := "idle_1v%d_%s.png" % [count, "stone" if warm else "slate"]
			if frame.save_png(folder.path_join(file)) != OK:
				quit(1)
				return
			print("Captured ", file)
	quit(0)
