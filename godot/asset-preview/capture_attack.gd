extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	root.add_child(stage)
	var fixture := "--fixture" in OS.get_cmdline_user_args()
	if fixture:
		# Exercise playback without exporting placeholder screenshots.
		stage.attack_strip = stage.idle_strip
	if not stage.attack_strip:
		push_error("Missing attack strip")
		quit(1)
		return
	var folder := ProjectSettings.globalize_path("res://../previews").simplify_path()
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var hero := stage.get_node("Hero") as Sprite2D
	var player := hero.get_node("AnimationPlayer") as AnimationPlayer
	for mode in ["1v1", "3v3"]:
		stage.set_formation(mode, 5)
		var home := hero.position
		for equal in [false, true]:
			for lunge in [false, true]:
				stage.set_timing(equal)
				stage.play_attack(lunge)
				var times := [0.1, 0.1, 0.1, 0.1] if equal else [0.14, 0.08, 0.12, 0.10]
				player.advance(0.005)
				for i in 4:
					if hero.frame != i or not stage.attacking:
						push_error("Unexpected attack frame %d expected %d" % [hero.frame, i])
						quit(1)
						return
					if i == 1:
						await process_frame
						await RenderingServer.frame_post_draw
						var frame := root.get_texture().get_image()
						var shift := Vector2(35, -30) if lunge else Vector2.ZERO
						if hero.position != home + shift or frame.get_size() != Vector2i(1080, 1920):
							quit(1)
							return
						if not fixture and not equal:
							var name := "attack_%s_f2_%s.png" % [mode, "lunge" if lunge else "stationary"]
							if frame.save_png(folder.path_join(name)) != OK:
								quit(1)
								return
							print("Saved ", name)
					player.advance(times[i])
				await process_frame
				if stage.attacking or hero.texture != stage.idle_strip or hero.position != home or not player.current_animation.contains("NE") or player.current_animation.begins_with("attack"):
					push_error("Failed to restore idle")
					quit(1)
					return
				print("PASS ", mode, " equal=", equal, " lunge=", lunge, " fixture=", fixture)
	quit(0)
