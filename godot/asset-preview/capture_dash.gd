extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func check_dash(stage, reverse: bool, mode: String, zoom: int) -> bool:
	stage.set_formation(mode, zoom)
	stage.play_dash(reverse)
	var tween: Tween = stage.motion
	tween.pause()
	var actor: Sprite2D = stage.actor
	var target: Sprite2D = stage.target
	var home := actor.position
	var other := target.position
	var texture: Texture2D = stage.home_texture
	var last := 0.0
	for time in [0.075, 0.15, 0.285, 0.295, 0.33, 0.395, 0.55, 0.73, 0.83]:
		tween.custom_step(time - last)
		last = time
		if actor.get_node("Overlay").global_position.distance_to(home) > 0.01 or target.get_node("Overlay").global_position.distance_to(other) > 0.01:
			push_error("Overlay drift")
			return false
		if time == 0.075 or time == 0.73:
			if actor.offset.y >= -26 or actor.position == home:
				return false
		if time == 0.285 and actor.frame != 0:
			return false
		if time == 0.295 or time == 0.33:
			if actor.frame != 1 or actor.position != stage.contact or target.position != other:
				push_error("Hitstop mismatch: frame %d" % actor.frame)
				return false
			if time == 0.33 and zoom == 5:
				await process_frame
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				var id := "goblin_to_hero" if reverse else "hero_to_goblin"
				var path := "res://../previews/impact_%s_%s.png" % [mode, id]
				if frame.get_size() != Vector2i(1080, 1920) or frame.save_png(ProjectSettings.globalize_path(path).simplify_path()) != OK:
					return false
		if time == 0.395 and target.position.distance_to(other) < 19:
			return false
		if time == 0.55 and target.position != other:
			return false
	await process_frame
	return not stage.attacking and actor.texture == texture and actor.position == home and target.position == other and actor.get_node("AnimationPlayer").is_playing() and target.get_node("AnimationPlayer").is_playing()


func run() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	root.add_child(stage)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../previews").simplify_path())
	for mode in ["1v1", "3v3"]:
		for zoom in [5, 4]:
			for reverse in [false, true]:
				if not await check_dash(stage, reverse, mode, zoom):
					push_error("Dash failed " + mode)
					quit(1)
					return
				print("PASS ", mode, " ", zoom, "x reverse=", reverse)
	stage.set_formation("1v1", 5)
	var mob := stage.get_node("Mob") as Sprite2D
	var player := mob.get_node("AnimationPlayer") as AnimationPlayer
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var home := mob.position
	var idle := mob.texture
	for equal in [true, false]:
		for lunge in [true, false]:
			stage.set_timing(equal)
			stage.play_attack(lunge, true)
			player.advance(0.16)
			if mob.frame != 1 or mob.position != home + (Vector2(-35, 30) if lunge else Vector2.ZERO):
				quit(1)
				return
			player.advance(0.31)
			if stage.attacking or mob.position != home or mob.texture != idle:
				quit(1)
				return
	print("PASS goblin attacks")
	quit(0)
