extends SceneTree

const QA_DIR := "D:/FANTASY-ROGUELITE/FANTASY-ROGUELITE/art/environments/_qa/stage4_integrated"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(QA_DIR)
	call_deferred("_run")


func _press(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	root.get_child(0).get_child(0)._unhandled_key_input(ev)


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)

	var packed := load("res://ShowcaseStage.tscn") as PackedScene
	var stage := packed.instantiate()
	vp.add_child(stage)

	# Verify Codex's locked G -> 5 assertions remain 100% intact!
	assert(stage.get_node("HUD/Dock/CardRowAnchor").get_rect() == Rect2(80, 1615, 920, 250))
	assert(stage.get_node("HUD/Dock/ManaAnchor").position == Vector2(135, 1470))
	assert(stage.get_node("HUD/Dock/EndTurnAnchor").position == Vector2(945, 1470))
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	_press(KEY_G)
	_press(KEY_5)
	assert(stage.zoom == 5 and stage.formation == "3v3")
	var expected := [
		Vector2(171, 1127), Vector2(340, 1302), Vector2(605, 1225),
		Vector2(404, 927), Vector2(674, 925), Vector2(928, 1081),
	]
	var actors: Array = stage.heroes + stage.enemies
	for i in range(actors.size()):
		assert(actors[i].position == expected[i])
		assert(actors[i].scale == Vector2(5, 5))

	# Pause intent bob at neutral phase for deterministic QA captures
	for enemy in stage.enemies:
		enemy.get_node("Overlay/Intent").bob_enabled = false

	var dock: Node = stage.get_node("HUD/Dock")
	var village: Node = stage.get_node("Village")

	var shots := [
		["stage4_3v3_5x_daylight_compact.png", village.DAY, -1, 3],
		["stage4_3v3_5x_sunset_compact.png", village.SUNSET, -1, 3],
		["stage4_3v3_5x_card2_expanded.png", village.DAY, 1, 3],
		["stage4_3v3_5x_low_mana_1of3.png", village.DAY, -1, 1],
	]

	for s in shots:
		var fname: String = s[0]
		village.zone = s[1]
		village.apply_light()
		dock.set_qa_ui(s[2], s[3])
		for _i in range(4):
			await process_frame
		var img := vp.get_texture().get_image()
		var out_path := QA_DIR + "/" + fname
		var err := img.save_png(out_path)
		if err != OK:
			push_error("Failed saving %s: %d" % [out_path, err])
			quit(1)
			return
		print("PASS captured %s (%dx%d)" % [fname, img.get_width(), img.get_height()])

	print("PASS Stage 4 locked G->5 assertions + 4 milestone captures")
	quit(0)
