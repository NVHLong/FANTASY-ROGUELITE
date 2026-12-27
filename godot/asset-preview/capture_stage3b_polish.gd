extends "res://capture_stage3b.gd"

# Render only the selected terrain to prove it masks the boundary without
# relying on clouds, units, props, mist or UI. Include both outermost columns.
func verify_cut() -> void:
	var village = stage.get_node("Village")
	var path := "BasePlinth" if village.modular else "FullShell"
	var source := village.get_node(path).get_child(0) as Sprite2D
	var cut: float = stage.get_node("Background/Rays/Navy").polygon[0].y
	var probe := SubViewport.new()
	probe.transparent_bg = true
	probe.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(probe)
	var island := source.duplicate() as Sprite2D
	probe.add_child(island)
	island.transform = source.global_transform
	island.modulate = source.modulate
	for divisor in [1,2]:
		probe.size = Vector2i(1080,1920)/divisor
		probe.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE/divisor)
		await process_frame
		await RenderingServer.frame_post_draw
		var pixels := probe.get_texture().get_image()
		var leaks := 0
		var center := floori(cut/divisor)
		var radius := int(6/divisor)
		for y in range(center-radius,center+radius+1):
			for x in pixels.get_width():
				if pixels.get_pixel(x,y).a < 1.0:
					leaks += 1
		print(path," ",village.zone.resource_path," width ",pixels.get_width()," cut ",cut," exposed pixels ",leaks)
		assert(leaks == 0)
	probe.queue_free()


func run() -> void:
	folder = folder.get_base_dir().path_join("stage3b_polish")
	DirAccess.make_dir_recursive_absolute(folder)
	viewport.size = Vector2i(1080,1920)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	stage = preload("res://ShowcaseStage.tscn").instantiate()
	viewport.add_child(stage)
	assert(stage.zoom == 4)
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	press(KEY_3)
	await verify_cut()
	await shot("shell_1v3_4x_daylight")
	press(KEY_Z)
	await verify_cut()
	await shot("shell_1v3_4x_sunset")
	press(KEY_Z)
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
	print("Polish checks complete")
	quit()
