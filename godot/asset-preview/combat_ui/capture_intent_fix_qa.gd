extends SceneTree

const QA_DIR := "D:/FANTASY-ROGUELITE/FANTASY-ROGUELITE/art/environments/_qa/stage4_intent_fix"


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

	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	_press(KEY_G)
	_press(KEY_5)
	assert(stage.zoom == 5 and stage.formation == "3v3")

	for enemy in stage.enemies:
		enemy.get_node("Overlay/Intent").bob_enabled = false

	var dock: Node = stage.get_node("HUD/Dock")
	var village: Node = stage.get_node("Village")
	dock.set_qa_ui(-1, 3)

	# 1. Daylight capture
	village.zone = village.DAY
	village.apply_light()
	for _i in range(4):
		await process_frame
	var day_img := vp.get_texture().get_image()
	day_img.save_png(QA_DIR + "/stage4_intent_fixed_daylight.png")
	print("PASS captured stage4_intent_fixed_daylight.png (%dx%d)" % [day_img.get_width(), day_img.get_height()])

	# 2. 2x nearest-neighbor zoom crop across all 3 Goblin heads + badges (x: 280..1040, y: 610..960)
	var crop_rect := Rect2i(280, 610, 760, 350)
	var crop_img := day_img.get_region(crop_rect)
	crop_img.resize(crop_rect.size.x * 2, crop_rect.size.y * 2, Image.INTERPOLATE_NEAREST)
	crop_img.save_png(QA_DIR + "/stage4_intent_zoom_crop.png")
	print("PASS captured stage4_intent_zoom_crop.png (%dx%d)" % [crop_img.get_width(), crop_img.get_height()])

	# 3. Sunset capture
	village.zone = village.SUNSET
	village.apply_light()
	for _i in range(4):
		await process_frame
	var sun_img := vp.get_texture().get_image()
	sun_img.save_png(QA_DIR + "/stage4_intent_fixed_sunset.png")
	print("PASS captured stage4_intent_fixed_sunset.png (%dx%d)" % [sun_img.get_width(), sun_img.get_height()])

	quit(0)
