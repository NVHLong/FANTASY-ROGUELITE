extends CanvasLayer
## Persistent non-blocking bilingual (VI + EN) prototype disclaimer footer across all 5 screens.
## Uses bundled BeVietnamPro-Regular.ttf so Vietnamese diacritics render cleanly on WebGL2.

const VI_FONT_PATH := "res://ui/fonts/BeVietnamPro-Regular.ttf"
const LINE_VI := "Đây là dự án thử nghiệm, chưa phải bản chính thức nên vẫn chưa hoàn thiện."
const LINE_EN := "Experimental prototype — not an official release; still a work in progress."


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "FooterRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var bar := ColorRect.new()
	bar.name = "FooterStrip"
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -36.0
	bar.offset_bottom = 0.0
	bar.color = Color("#0B121A", 0.56)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)

	var top_rule := ColorRect.new()
	top_rule.anchor_left = 0.0
	top_rule.anchor_right = 1.0
	top_rule.offset_top = 0.0
	top_rule.offset_bottom = 1.0
	top_rule.color = Color("#D9B25F", 0.22)
	top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(top_rule)

	var lbl := Label.new()
	lbl.name = "DisclaimerLabel"
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 12.0
	lbl.offset_right = -12.0
	lbl.offset_top = 2.0
	lbl.offset_bottom = -2.0
	lbl.text = "%s\n%s" % [LINE_VI, LINE_EN]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VI_FONT_PATH):
		lbl.add_theme_font_override("font", load(VI_FONT_PATH) as Font)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_constant_override("line_spacing", -1)
	lbl.add_theme_color_override("font_color", Color("#E6D5B4", 0.76))
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	bar.add_child(lbl)
