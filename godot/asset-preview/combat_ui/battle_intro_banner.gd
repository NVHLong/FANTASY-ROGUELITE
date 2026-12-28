extends Control
## Lightweight WebGL2-safe Battle Intro Banner (~1.22s):
## Crossed pixel swords clashing on top + Cinzel "BATTLE START" ribbon below.
## Zero extra image files (reuses icon_sword_strike.png with NEAREST filter).

const SWORD_TEX := preload("res://combat_ui/assets/icon_sword_strike.png")
const FONT_SERIF := preload("res://ui/fonts/static/Cinzel-Bold.ttf")
const SFX := preload("res://audio/sfx_player.gd")
const UNIT_MOTION := preload("res://scripts/vfx/unit_procedural_motion.gd")

const NAVY := Color("#141F2B")
const GOLD := Color("#D9B25F")
const IVORY := Color("#F4E6C8")
const AMBER := Color("#C2763A")

const SWORD_CENTER := Vector2(540.0, 720.0)
const SWORD_SIZE := Vector2(184.0, 184.0)

var _tw: Tween = null
var _on_finished: Callable = Callable()


static func _make_hfade_tex(col: Color, peak_alpha: float) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(col.r, col.g, col.b, 0.0),
		Color(col.r, col.g, col.b, peak_alpha),
		Color(col.r, col.g, col.b, peak_alpha),
		Color(col.r, col.g, col.b, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.14, 0.86, 1.0])
	var gt := GradientTexture2D.new()
	gt.width = 256
	gt.height = 8
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.gradient = grad
	return gt


static func _make_radial_tex(sz: int, c_in: Color, c_out: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([c_in, c_out])
	var gt := GradientTexture2D.new()
	gt.width = sz
	gt.height = sz
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = grad
	return gt


func play_intro(stage_subtitle: String, stage_cam: Camera2D, on_finished: Callable) -> void:
	cancel_and_cleanup()
	_on_finished = on_finished

	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 35 # Above battlefield & CombatDock, cleanly below DemoNavBar (45) & DemoFooter (layer 90)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Master container pivoted at screen center for crisp exit expand + fade
	var group := Control.new()
	group.name = "BannerGroup"
	group.position = Vector2.ZERO
	group.size = Vector2(1080.0, 1920.0)
	group.pivot_offset = Vector2(540.0, 845.0)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(group)

	# 1. Horizontal feathered slate-navy ribbon (#141F2B) framed by twin antique-gold rules (#D9B25F)
	var ribbon := Control.new()
	ribbon.name = "RibbonRoot"
	ribbon.position = Vector2(0.0, 796.0)
	ribbon.size = Vector2(1080.0, 146.0)
	ribbon.pivot_offset = Vector2(540.0, 73.0)
	ribbon.scale = Vector2(0.0, 1.0)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(ribbon)

	var ribbon_bg := TextureRect.new()
	ribbon_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ribbon_bg.stretch_mode = TextureRect.STRETCH_SCALE
	ribbon_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ribbon_bg.texture = _make_hfade_tex(NAVY, 0.86)
	ribbon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(ribbon_bg)

	var amber_wash := TextureRect.new()
	amber_wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	amber_wash.stretch_mode = TextureRect.STRETCH_SCALE
	amber_wash.position = Vector2(160.0, 22.0)
	amber_wash.size = Vector2(760.0, 102.0)
	amber_wash.material = add_mat
	amber_wash.texture = _make_hfade_tex(AMBER, 0.22)
	amber_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(amber_wash)

	var line_tex := _make_hfade_tex(GOLD, 0.96)
	for ly in [0.0, 143.0]:
		var line := TextureRect.new()
		line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		line.stretch_mode = TextureRect.STRETCH_SCALE
		line.position = Vector2(0.0, ly)
		line.size = Vector2(1080.0, 3.0)
		line.texture = line_tex
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ribbon.add_child(line)

	# 2. Crossed Pixel Swords above text (reusing icon_sword_strike.png mirrored cleanly, NEAREST)
	var sword_back_glow := Sprite2D.new()
	sword_back_glow.texture = _make_radial_tex(192, Color(GOLD.r, GOLD.g, GOLD.b, 0.55), Color(AMBER.r, AMBER.g, AMBER.b, 0.0))
	sword_back_glow.material = add_mat
	sword_back_glow.position = SWORD_CENTER
	sword_back_glow.scale = Vector2(1.5, 1.1)
	sword_back_glow.modulate.a = 0.0
	group.add_child(sword_back_glow)

	var sw_left := _make_sword_node(false)
	var sw_right := _make_sword_node(true)
	var start_l := SWORD_CENTER + Vector2(-235.0, -155.0)
	var start_r := SWORD_CENTER + Vector2(235.0, -155.0)
	sw_left.position = start_l
	sw_right.position = start_r
	sw_left.modulate.a = 0.0
	sw_right.modulate.a = 0.0
	group.add_child(sw_left)
	group.add_child(sw_right)

	# 3. Clash cross-star flash + 8 square pixel sparks at blade intersection
	var clash_root := Node2D.new()
	clash_root.position = SWORD_CENTER + Vector2(0.0, 6.0)
	clash_root.scale = Vector2(0.15, 0.15)
	clash_root.modulate.a = 0.0
	group.add_child(clash_root)

	var clash_halo := Sprite2D.new()
	clash_halo.texture = _make_radial_tex(160, Color(IVORY.r, IVORY.g, IVORY.b, 0.95), Color(GOLD.r, GOLD.g, GOLD.b, 0.0))
	clash_halo.material = add_mat
	clash_halo.scale = Vector2(1.35, 1.35)
	clash_root.add_child(clash_halo)

	for ray_cfg in [
		[Vector2(180.0, 8.0), 0.0, IVORY],
		[Vector2(180.0, 8.0), 90.0, IVORY],
		[Vector2(124.0, 5.0), 45.0, GOLD],
		[Vector2(124.0, 5.0), -45.0, GOLD],
	]:
		var ray := Polygon2D.new()
		var hw: float = (ray_cfg[0] as Vector2).x * 0.5
		var hh: float = (ray_cfg[0] as Vector2).y * 0.5
		ray.polygon = PackedVector2Array([Vector2(-hw, 0), Vector2(0, -hh), Vector2(hw, 0), Vector2(0, hh)])
		ray.rotation_degrees = float(ray_cfg[1])
		ray.color = ray_cfg[2]
		ray.material = add_mat
		clash_root.add_child(ray)

	var sparks_root := Node2D.new()
	sparks_root.position = SWORD_CENTER + Vector2(0.0, 6.0)
	group.add_child(sparks_root)

	# 4. "BATTLE START" serif title + ornate gold divider + subtle stage subtitle
	var title_wrap := Control.new()
	title_wrap.name = "TitleWrap"
	title_wrap.position = Vector2(0.0, 804.0)
	title_wrap.size = Vector2(1080.0, 134.0)
	title_wrap.pivot_offset = Vector2(540.0, 62.0)
	title_wrap.scale = Vector2(1.22, 1.22)
	title_wrap.modulate.a = 0.0
	title_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(title_wrap)

	var title_lbl := Label.new()
	title_lbl.text = "BATTLE START"
	title_lbl.position = Vector2(60.0, 6.0)
	title_lbl.size = Vector2(960.0, 82.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", FONT_SERIF)
	title_lbl.add_theme_font_size_override("font_size", 66)
	title_lbl.add_theme_color_override("font_color", IVORY)
	title_lbl.add_theme_color_override("font_outline_color", NAVY)
	title_lbl.add_theme_constant_override("outline_size", 7)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.07, 0.11, 0.85))
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 5)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_wrap.add_child(title_lbl)

	# Decorative gold divider + center diamond pip
	var div_line := TextureRect.new()
	div_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	div_line.stretch_mode = TextureRect.STRETCH_SCALE
	div_line.position = Vector2(310.0, 88.0)
	div_line.size = Vector2(460.0, 2.0)
	div_line.texture = line_tex
	div_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_wrap.add_child(div_line)

	var pip := ColorRect.new()
	pip.position = Vector2(536.0, 85.0)
	pip.size = Vector2(8.0, 8.0)
	pip.pivot_offset = Vector2(4.0, 4.0)
	pip.rotation = PI / 4.0
	pip.color = GOLD
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_wrap.add_child(pip)

	if stage_subtitle != "":
		var sub_lbl := Label.new()
		sub_lbl.text = stage_subtitle.to_upper()
		sub_lbl.position = Vector2(140.0, 96.0)
		sub_lbl.size = Vector2(800.0, 32.0)
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_override("font", FONT_SERIF)
		sub_lbl.add_theme_font_size_override("font_size", 19)
		sub_lbl.add_theme_color_override("font_color", Color(GOLD.r, GOLD.g, GOLD.b, 0.92))
		sub_lbl.add_theme_color_override("font_outline_color", NAVY)
		sub_lbl.add_theme_constant_override("outline_size", 4)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_wrap.add_child(sub_lbl)

	# Subtle warm sheen sweeping horizontally across text during the read hold
	var sheen := TextureRect.new()
	sheen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheen.stretch_mode = TextureRect.STRETCH_SCALE
	sheen.position = Vector2(140.0, 14.0)
	sheen.size = Vector2(150.0, 68.0)
	sheen.material = add_mat
	sheen.texture = _make_hfade_tex(IVORY, 0.16)
	sheen.modulate.a = 0.0
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_wrap.add_child(sheen)

	# === TIMELINE (~1.25s total) ===
	_tw = create_tween()

	# Beat 1 (0.00 -> 0.16s): Ribbon sweeps open horizontally
	_tw.tween_property(ribbon, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Beat 2 (0.16 -> 0.38s, 0.22s): Crossed swords thrust diagonally & lock at center
	_tw.tween_property(sw_left, "position", SWORD_CENTER, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(sw_right, "position", SWORD_CENTER, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(sw_left, "modulate:a", 1.0, 0.10)
	_tw.parallel().tween_property(sw_right, "modulate:a", 1.0, 0.10)

	# Impact clash at 0.38s: cross flash + 8 pixel sparks + slash SFX + subtle 3px camera shake
	_tw.tween_callback(func() -> void:
		SFX.play("slash_hit", -3.0)
		if is_instance_valid(stage_cam):
			UNIT_MOTION.play_boss_slam_juice(stage_cam, Vector2(540.0, 820.0), null, 3.0)
		_spawn_clash_sparks(sparks_root, add_mat)
		var ftw := create_tween().set_parallel(true)
		ftw.tween_property(clash_root, "modulate:a", 1.0, 0.04)
		ftw.tween_property(clash_root, "scale", Vector2(1.32, 1.32), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ftw.tween_property(sword_back_glow, "modulate:a", 0.85, 0.08)
		ftw.chain().tween_property(clash_root, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD)
		ftw.parallel().tween_property(clash_root, "scale", Vector2(0.55, 0.55), 0.18)
	)

	# Beat 3 (0.38 -> 0.56s, 0.18s): "BATTLE START" pops crisply below crossed swords
	_tw.tween_property(title_wrap, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(title_wrap, "modulate:a", 1.0, 0.16)

	# Beat 4 (0.56 -> 1.01s, exact 0.45s): Clear readable hold + gentle sheen sweep across letters
	_tw.tween_property(sheen, "modulate:a", 0.9, 0.10)
	_tw.parallel().tween_property(sheen, "position:x", 790.0, 0.35).set_trans(Tween.TRANS_SINE)
	_tw.tween_property(sheen, "modulate:a", 0.0, 0.10)

	# Beat 5 (1.01 -> 1.25s, 0.24s): Smooth expand & fade out -> unlock gameplay immediately
	_tw.tween_property(group, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(group, "scale", Vector2(1.06, 1.06), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_finish_clean)


func _make_sword_node(flipped: bool) -> Node2D:
	var holder := Node2D.new()
	var sh := Sprite2D.new()
	sh.texture = SWORD_TEX
	sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sh.flip_h = flipped
	sh.modulate = Color(0.04, 0.06, 0.10, 0.60)
	var sc := SWORD_SIZE.x / maxf(1.0, float(SWORD_TEX.get_width()))
	sh.scale = Vector2(sc, sc)
	sh.position = Vector2(0.0, 8.0)
	holder.add_child(sh)

	var sp := Sprite2D.new()
	sp.texture = SWORD_TEX
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.flip_h = flipped
	sp.scale = Vector2(sc, sc)
	holder.add_child(sp)
	return holder


func _spawn_clash_sparks(parent: Node2D, add_mat: CanvasItemMaterial) -> void:
	var dirs := [
		Vector2(-1.0, -0.75), Vector2(1.0, -0.75),
		Vector2(-0.85, 0.55), Vector2(0.85, 0.55),
		Vector2(-0.35, -1.0), Vector2(0.35, -1.0),
		Vector2(-1.15, -0.10), Vector2(1.15, -0.10),
	]
	var cols := [IVORY, GOLD, AMBER, Color("#FFE48A")]
	for i in range(dirs.size()):
		var sq := ColorRect.new()
		var sz := 9.0 if (i % 2 == 0) else 6.0
		sq.size = Vector2(sz, sz)
		sq.position = -sq.size * 0.5
		sq.color = cols[i % cols.size()]
		sq.material = add_mat
		sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(sq)
		var dist := 72.0 + float((i * 19) % 44)
		var dest: Vector2 = (dirs[i] as Vector2).normalized() * dist - sq.size * 0.5
		var stw := create_tween().set_parallel(true)
		stw.tween_property(sq, "position", dest, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stw.tween_property(sq, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD)
		stw.chain().tween_callback(func() -> void:
			if is_instance_valid(sq):
				sq.queue_free()
		)


func _finish_clean() -> void:
	var cb := _on_finished
	_on_finished = Callable()
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = null
	queue_free()
	if cb.is_valid():
		cb.call()


func cancel_and_cleanup() -> void:
	_on_finished = Callable()
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = null
	for c in get_children():
		c.queue_free()
