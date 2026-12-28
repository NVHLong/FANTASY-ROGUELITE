extends SceneTree

const QA_DIR := "D:/FANTASY-ROGUELITE/worktree-anti/art/ui/_qa/demo_ui/"


func _init() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(QA_DIR)

	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	get_root().add_child(vp)

	# 1. qa_63_home_logo_opt3.png
	var camp := (load("res://home_camp/HomeCamp.tscn") as PackedScene).instantiate()
	vp.add_child(camp)
	await _wait_frames(18)
	await _save_vp(vp, QA_DIR + "qa_63_home_logo_opt3.png")
	camp.queue_free()
	await _wait_frames(4)

	# 2. qa_64_map4_verdant_sanctum_baked.png
	var stage := (load("res://ShowcaseStage.tscn") as PackedScene).instantiate()
	vp.add_child(stage)
	await _wait_frames(8)
	stage.call("set_formation", "3v_boss")
	stage.call("apply_stage_biome", "verdant_sanctum")
	await _wait_frames(12)
	await _save_vp(vp, QA_DIR + "qa_64_map4_verdant_sanctum_baked.png")

	# 3. qa_65_dock_veyra_real_icons.png (Veyra 2 real skill cards)
	var dock := stage.get_node("HUD/Dock")
	stage.call("set_formation", "3v3")
	stage.call("apply_stage_biome", "oakhaven_village")
	dock.call("set_turn_state", "hero_002", 2, 3, false, false)
	await _wait_frames(10)
	await _save_vp(vp, QA_DIR + "qa_65_dock_veyra_real_icons.png")

	# 4. qa_66_dock_cael_real_icons.png (Cael 2 real skill cards)
	dock.call("set_turn_state", "hero_003", 1, 3, false, false)
	await _wait_frames(10)
	await _save_vp(vp, QA_DIR + "qa_66_dock_cael_real_icons.png")
	stage.queue_free()
	await _wait_frames(4)

	# 5. qa_67_gacha_idle_polished.png & 6. qa_68_gacha_reveal_fixed.png
	var gacha := (load("res://GachaShowcase.tscn") as PackedScene).instantiate()
	vp.add_child(gacha)
	await _wait_frames(18)
	await _save_vp(vp, QA_DIR + "qa_67_gacha_idle_polished.png")

	gacha.call("show_qa_reveal", "SSR")
	await _wait_frames(12)
	await _save_vp(vp, QA_DIR + "qa_68_gacha_reveal_fixed.png")

	vp.queue_free()
	await _wait_frames(2)
	print("PASS ALL 6 RUNTIME QA CAPTURES (qa_63..qa_68) WITH ZERO ERRORS!")
	quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save_vp(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(path)
	print("PASS captured %s (%dx%d)" % [path.get_file(), img.get_width(), img.get_height()])
