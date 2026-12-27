extends SceneTree

var stage
var viewport := SubViewport.new()
var folder := ProjectSettings.globalize_path("res://../../art/environments/_qa/stage3b_fix").simplify_path()


func _initialize() -> void:
	run.call_deferred()


func press(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	stage._unhandled_key_input(key)


# Conservative screen-space bounds. Include all idle poses and fill internal gaps per row.
func check_clearance() -> void:
	var shapes := {}
	var edge := 1080
	var cards := 1920
	var row_gap := 1080
	var curb := 1080.0
	var poly: PackedVector2Array = stage.get_node("Village").floor_polygon()
	var k: int = stage.zoom
	var top: int = int(stage.get_node("HUD/Dock/CardRowAnchor").global_position.y)
	for item in stage.get_node("Village").terrain:
		assert(is_equal_approx(item.scale.x,item.scale.y))
	for unit in stage.heroes + stage.enemies + [stage.boss]:
		if not unit.visible:
			continue
		var img: Image = unit.texture.get_image()
		var rows := []
		var width := int(img.get_width()/unit.hframes)
		var origin: Vector2 = unit.position + (unit.offset - Vector2(width,img.get_height())/2)*k
		# The dashed guide is transparent and may extend behind the rear rank.
		# Only the solid oval occupies ground.
		var boss: bool = unit == stage.boss
		var r := (17.25 if boss else (10.0 if unit in stage.heroes else 12.0))*k
		for j in 65:
			var x := j/32.0-1.0
			var height := 4.0*k*sqrt(maxf(0,1.-x*x)) if boss else float(k)
			for side in [-1,1]:
				var pt: Vector2 = unit.position + Vector2(r*x,height*side)
				if curb>=0 and not Geometry2D.is_point_in_polygon(pt,poly):
					print("OUT ",unit.name,pt)
					curb = -1
				for n in poly.size():
					curb = minf(curb,pt.distance_to(Geometry2D.get_closest_point_to_segment(pt,poly[n-1],poly[n])))
		if boss:
			rows.append(Rect2(unit.position-Vector2(r,4*k),Vector2(r*2,8*k)))
		for y in (0 if boss else img.get_height()):
			var left := width
			var right := -1
			for x in img.get_width():
				if img.get_pixel(x,y).a > 0:
					left = mini(left,x%width)
					right = maxi(right,x%width)
			if right >= 0:
				rows.append(Rect2(origin+Vector2(left,y)*k,Vector2(1+right-left,1)*k))
		shapes[str(unit.name)] = rows
		shapes[str(unit.name)+" HP"] = [unit.get_node("Overlay/HP").get_global_rect()]
	var gap := 1080
	var bodies := 1080
	var keys := shapes.keys()
	for i in keys.size():
		for a in shapes[keys[i]]:
			edge = mini(edge,int(min(a.position.x,a.position.y,1080-a.end.x,1920-a.end.y)))
			cards = mini(cards,int(top-a.end.y))
			for j in range(i):
				for b in shapes[keys[j]]:
					var dist := int(max(a.position.x-b.end.x,b.position.x-a.end.x,a.position.y-b.end.y,b.position.y-a.end.y))
					gap = mini(gap,dist)
					if keys[i].begins_with("Hero") != keys[j].begins_with("Hero"):
						row_gap = mini(row_gap,dist)
					if not (" HP" in keys[i] or " HP" in keys[j]):
						bodies = mini(bodies,dist)
	print("Minimum gaps in px - bodies ",bodies,", including HP ",gap,", opposite ranks ",row_gap,", edge ",edge,", cards ",cards,", curb ",snappedf(curb,.1))
	assert(edge>0 and curb>0)
	if k == 4 or not stage.formation.begins_with("3v"):
		assert(gap>0)


func shot(id: String) -> void:
	check_clearance()
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	assert(frame.get_size() == Vector2i(1080,1920))
	var result := frame.save_png(folder.path_join(id+".png"))
	assert(result == OK)
	print(id)


func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	viewport.size = Vector2i(1080,1920)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	stage = preload("res://ShowcaseStage.tscn").instantiate()
	viewport.add_child(stage)
	for unit in stage.heroes + stage.enemies:
		unit.get_node("AnimationPlayer").callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	press(KEY_3)
	await shot("shell_1v3_4x_H_on")
	press(KEY_H)
	await shot("shell_1v3_4x_H_off")
	press(KEY_H)
	press(KEY_U)
	await shot("shell_1v3_5x_H_on")
	var pair := Image.create(2160,1920,false,Image.FORMAT_RGBA8)
	for i in 2:
		var side := Image.load_from_file(folder.path_join("shell_1v3_%dx_H_on.png" % (4+i)))
		side.convert(Image.FORMAT_RGBA8)
		pair.blit_rect(side,Rect2i(0,0,1080,1920),Vector2i(i*1080,0))
	var saved := pair.save_png(folder.path_join("shell_1v3_4x_vs_5x.png"))
	assert(saved == OK)
	press(KEY_U)
	press(KEY_Z)
	await shot("shell_1v3_4x_sunset")
	press(KEY_Z)
	press(KEY_G)
	await shot("shell_3v3_4x_daylight")
	press(KEY_V)
	await shot("shell_3vBoss2_4x_daylight")
	press(KEY_3)
	press(KEY_M)
	await shot("modular_1v3_4x_daylight")
	# Compare the same tiny imports at the desktop preview's actual raster size.
	viewport.size = Vector2i(540,960)
	viewport.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(.5,.5))
	var comparison := Image.create(1080,960,false,Image.FORMAT_RGB8)
	for i in 2:
		for piece in stage.get_node("Village").terrain:
			if piece.scale.x < .28:
				piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if i==0 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		await process_frame
		await RenderingServer.frame_post_draw
		var img := viewport.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		comparison.blit_rect(img,Rect2i(0,0,540,960),Vector2i(i*540,0))
	comparison.save_png(folder.path_join("tiny_filters_nearest_vs_mips.png"))
	press(KEY_1)
	for code in [KEY_A,KEY_E,KEY_SPACE,KEY_X]:
		press(code)
		assert(stage.attacking)
		if code in [KEY_SPACE,KEY_X]:
			stage.sample_dash(.30)
			assert(stage.actor.frame == 1)
			assert(stage.target.material.get_shader_parameter("strength") > .8)
			assert(stage.get_node("Village").flight > 0)
		await process_frame
		stage.cancel_preview()
		assert(not stage.attacking)
	press(KEY_B)
	assert(not stage.get_node("Village").visible)
	press(KEY_M)
	press(KEY_M)
	assert(not stage.get_node("Village").modular)
	for is_modular in [false,true]:
		if is_modular:
			press(KEY_M)
		for size_px in [4,5]:
			for mode in ["1v1","1v3","3v3","3v_boss"]:
				stage.set_formation(mode,size_px)
				printraw("Modular=",is_modular," ",mode," ",size_px,"x ")
				check_clearance()
	quit()
