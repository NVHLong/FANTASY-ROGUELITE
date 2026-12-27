extends SceneTree

const QA_DIR := "D:/FANTASY-ROGUELITE/FANTASY-ROGUELITE/art/ui/_qa/combat_ui"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(QA_DIR)
	call_deferred("_capture")


func _capture() -> void:
	var packed := load("res://combat_ui/CombatHudPreview.tscn") as PackedScene
	if packed == null:
		push_error("Failed to load res://combat_ui/CombatHudPreview.tscn")
		quit(1)
		return

	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)

	var scene := packed.instantiate()
	vp.add_child(scene)

	for _i in range(4):
		await process_frame

	# Compare Nearest vs Linear on tilted +-4 deg cards at 540x960 first
	var compare_shots := [
		["_tmp_arch_linear_540.png", -1, 3, true],
		["_tmp_arch_nearest_540.png", -1, 3, false],
	]
	for cs in compare_shots:
		var c_fname: String = cs[0]
		scene.set_qa_state(cs[1], cs[2], cs[3])
		for _i in range(3):
			await process_frame
		var img := vp.get_texture().get_image()
		img.resize(540, 960, Image.INTERPOLATE_BILINEAR)
		img.save_png(QA_DIR + "/" + c_fname)

	# Final 3 1080x1920 QA captures (default Linear on tilted compact cards, Nearest when straightened to 0 deg)
	var shots := [
		["combat_hud_arch_compact_3of3.png", -1, 3, true],
		["combat_hud_arch_card2_expanded.png", 1, 3, true],
		["combat_hud_arch_low_mana_1of3.png", -1, 1, true],
	]
	for shot in shots:
		var fname: String = shot[0]
		scene.set_qa_state(shot[1], shot[2], shot[3])
		for _i in range(3):
			await process_frame
		var img := vp.get_texture().get_image()
		var out_path := QA_DIR + "/" + fname
		var err := img.save_png(out_path)
		if err != OK:
			push_error("Failed saving %s: %d" % [out_path, err])
			quit(1)
			return
		print("PASS captured %s (%dx%d)" % [fname, img.get_width(), img.get_height()])

	quit(0)
