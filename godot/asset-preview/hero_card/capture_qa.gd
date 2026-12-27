extends SceneTree

const QA_DIR := "D:/FANTASY-ROGUELITE/FANTASY-ROGUELITE/art/ui/_qa/hero_card_parallax"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(QA_DIR)
	call_deferred("_run_captures")


func _run_captures() -> void:
	var packed := load("res://HeroCardParallax.tscn") as PackedScene
	if packed == null:
		push_error("Failed to load res://HeroCardParallax.tscn")
		quit(1)
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	# Let _ready() and initial SubViewport frames settle
	for _i in range(4):
		await process_frame

	var shots := [
		["card_neutral.png", false, Vector2(0.0, 0.0), false, false],
		["card_modeA_left.png", false, Vector2(-0.95, -0.25), false, false],
		["card_modeA_right.png", false, Vector2(0.95, 0.25), false, false],
		["card_modeB_tilt_glare.png", true, Vector2(0.88, -0.45), true, false],
		["card_modeB_tilt_linear_compare.png", true, Vector2(0.88, -0.45), true, true],
	]

	for shot in shots:
		var fname: String = shot[0]
		var mode_b: bool = shot[1]
		var tilt: Vector2 = shot[2]
		var show_lbl: bool = shot[3]
		var linear_b: bool = shot[4]
		scene.set_qa_state(mode_b, tilt, show_lbl, linear_b)
		for _i in range(3):
			await process_frame
		var img := root.get_texture().get_image()
		var out_path := QA_DIR + "/" + fname
		var err := img.save_png(out_path)
		if err != OK:
			push_error("Failed saving %s: %d" % [out_path, err])
			quit(1)
			return
		print("PASS captured %s (%dx%d)" % [fname, img.get_width(), img.get_height()])

	quit(0)
