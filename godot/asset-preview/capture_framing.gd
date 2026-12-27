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
	press(KEY_3)
	await verify_cut()
	await shot("shell_1v3_4x_daylight")
	press(KEY_U)
	await shot("shell_1v3_5x_daylight")
	press(KEY_U)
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
	var sheet := Image.create(3240,1920,false,Image.FORMAT_RGB8)
	var reference := ProjectSettings.globalize_path("res://../../art/environments/templates/env_001/refs/env_001_mockup_locked_v001.png")
	var paths := [reference,folder.path_join("shell_1v3_4x_daylight.png"),folder.path_join("shell_1v3_5x_daylight.png")]
	for i in paths.size():
		var img := Image.load_from_file(paths[i])
		img.convert(Image.FORMAT_RGB8)
		if img.get_size() != Vector2i(1080,1920):
			img.resize(1080,1920,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img,Rect2i(0,0,1080,1920),Vector2i(i*1080,0))
	var result := sheet.save_png(folder.path_join("reference_4x_5x.png"))
	assert(result == OK)
	print("Framing checks complete")
	quit()
