extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var stage = preload("res://ShowcaseStage.tscn").instantiate()
	root.add_child(stage)
	var folder := ProjectSettings.globalize_path("res://../previews").simplify_path()
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var layouts := {}
	for mode in ["3v3", "3v_boss"]:
		var pair := Image.create(2160, 1920, false, Image.FORMAT_RGB8)
		for zoom in [5, 4]:
			stage.set_formation(mode, zoom)
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame == null or frame.get_size() != Vector2i(1080, 1920):
				quit(1)
				return
			var id := "%s_%dx" % [mode, zoom]
			layouts[id] = {}
			for actor in stage.heroes + stage.enemies + [stage.boss]:
				if actor.visible:
					var bar: Rect2 = actor.get_node("Overlay/HP").get_global_rect()
					layouts[id][actor.name] = [actor.position.x, actor.position.y, zoom, bar.position.x, bar.position.y, actor.frame]
			frame.convert(Image.FORMAT_RGB8)
			if frame.save_png(folder.path_join(id + ".png")) != OK:
				quit(1)
				return
			pair.blit_rect(frame, Rect2i(0, 0, 1080, 1920), Vector2i(1080 * (5 - zoom), 0))
			print(id, " ", layouts[id])
		if pair.save_png(folder.path_join(mode + "_comparison.png")) != OK:
			quit(1)
			return
	var report := FileAccess.open("res://.godot/formation_layouts.json", FileAccess.WRITE)
	report.store_string(JSON.stringify(layouts))
	report.close()
	quit(0)
