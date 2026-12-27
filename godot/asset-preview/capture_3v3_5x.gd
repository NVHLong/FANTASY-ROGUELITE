extends "res://capture_stage3b_polish.gd"


func run() -> void:
	folder = folder.get_base_dir().path_join("mockup_match")
	DirAccess.make_dir_recursive_absolute(folder)
	viewport.size = Vector2i(1080,1920)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	stage = preload("res://ShowcaseStage.tscn").instantiate()
	viewport.add_child(stage)
	assert(stage.zoom == 4)
	assert(stage.get_node("HUD/Dock/CardRowAnchor").get_rect() == Rect2(80,1615,920,250))
	assert(stage.get_node("HUD/Dock/ManaAnchor").position == Vector2(135,1470))
	assert(stage.get_node("HUD/Dock/EndTurnAnchor").position == Vector2(945,1470))
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	press(KEY_G)
	press(KEY_5)
	assert(stage.zoom == 5 and stage.formation == "3v3")
	var expected := [Vector2(171,1127),Vector2(340,1302),Vector2(605,1225),
		Vector2(404,927),Vector2(674,925),Vector2(928,1081)]
	var actors = stage.heroes + stage.enemies
	for i in actors.size():
		assert(actors[i].position == expected[i])
		assert(actors[i].get_node("Overlay").global_position == expected[i])
		assert(actors[i].scale == Vector2(5,5))
	await verify_cut()
	await shot("shell_3v3_5x_locked")
	press(KEY_U)
	assert(stage.zoom == 4)
	press(KEY_U)
	for i in actors.size():
		assert(actors[i].position == expected[i])
	print("Layout verified")
	quit()
