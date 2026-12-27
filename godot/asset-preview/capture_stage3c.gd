extends "res://capture_stage3b_polish.gd"


func run() -> void:
	folder = folder.get_base_dir().path_join("stage3c_lighting_framing")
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
	press(KEY_3)
	await verify_cut()
	await shot("shell_1v3_4x_daylight")
	press(KEY_Z)
	await verify_cut()
	await shot("shell_1v3_4x_sunset")
	press(KEY_Z)
	press(KEY_G)
	await shot("shell_3v3_4x_daylight")
	press(KEY_V)
	await shot("shell_3vBoss2_4x_daylight")
	press(KEY_3)
	press(KEY_M)
	await verify_cut()
	await shot("modular_1v3_4x_daylight")
	press(KEY_Z)
	await verify_cut()
	press(KEY_Z)
	for layout in 2:
		for code in [KEY_1,KEY_3,KEY_G,KEY_V]:
			press(code)
			check_clearance()
			press(KEY_U)
			assert(stage.zoom == 5)
			check_clearance()
			press(KEY_U)
		press(KEY_M)
	press(KEY_H)
	press(KEY_H)
	press(KEY_1)
	for code in [KEY_A,KEY_E,KEY_SPACE]:
		press(code)
		assert(stage.attacking)
		await process_frame
		stage.cancel_preview()
	press(KEY_B)
	assert(not stage.get_node("Village").visible)
	print("Stage 3C checks complete")
	quit()


