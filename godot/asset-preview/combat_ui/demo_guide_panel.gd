extends Control

signal cycle_formation_pressed
signal cycle_biome_pressed
signal toggle_light_pressed
signal ko_hero_pressed
signal ko_mob_pressed
signal ko_boss_pressed
signal revive_all_pressed
signal reset_pressed

const UI_STYLE := preload("res://ui/demo_ui_style.gd")
const VI_FONT := preload("res://ui/fonts/BeVietnamPro-Regular.ttf")

var _panel: PanelContainer


func _ready() -> void:
	visible = false
	offset_right = 1080.0
	offset_bottom = 1920.0
	z_index = 45
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Tap-outside dark backdrop to close
	var dim := ColorRect.new()
	dim.offset_right = 1080.0
	dim.offset_bottom = 1920.0
	dim.color = Color(0.04, 0.06, 0.10, 0.74)
	dim.gui_input.connect(_on_backdrop_input)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.position = Vector2(70, 220)
	_panel.size = Vector2(940, 1320)
	_panel.add_theme_stylebox_override("panel", UI_STYLE.make_modal_panel_style())
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_panel.add_child(vbox)

	# Header row
	var hrow := HBoxContainer.new()
	vbox.add_child(hrow)

	var title := Label.new()
	title.text = "GUIDE & TOUCH TEST · HƯỚNG DẪN"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", VI_FONT)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UI_STYLE.GOLD)
	hrow.add_child(title)

	var close_btn := _make_touch_btn("Close · Đóng", Vector2(184, 54), "navy")
	close_btn.pressed.connect(func() -> void: visible = false)
	hrow.add_child(close_btn)

	# Bilingual (EN + VI) controls & hotkey cheatsheet
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.add_theme_font_override("font", VI_FONT)
	info.add_theme_font_size_override("font_size", 19)
	info.add_theme_color_override("font_color", UI_STYLE.IVORY)
	info.text = (
		"EN — Controls & Hotkeys:\n"
		+ "• Tap a card (or 1–4): Play 1 skill per Hero in turn order (Aurelia → Veyra → Cael).\n"
		+ "• Hourglass Seal (right): End Turn so Monsters / Boss attack.\n"
		+ "• Tap a Hero on the arena: Open interactive Hero Card view.\n"
		+ "• Hotkeys: G (3v3) · V (Boss) · Z (Day/Sunset) · K (Test KO) · R (Reset Hand) · F1 (Guide)\n\n"
		+ "VI — Thao tác chạm & Phím tắt:\n"
		+ "• Chạm lá bài (hoặc 1–4): Dùng 1 kỹ năng theo lượt từng Hero (Aurelia → Veyra → Cael).\n"
		+ "• Nút Đồng hồ cát (phải): Kết thúc lượt để Quái / Boss ra đòn.\n"
		+ "• Chạm vào Hero trên sân: Mở thẻ nhân vật tương tác nghiêng.\n"
		+ "• Phím tắt: G (3v3) · V (Boss) · Z (Ngày/Hoàng hôn) · K (Test KO) · R (Thu gọn bài) · F1 (Hướng dẫn)"
	)
	vbox.add_child(info)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var sub := Label.new()
	sub.text = "QUICK TEST BUTTONS · NÚT TEST NHANH"
	sub.add_theme_font_override("font", VI_FONT)
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", UI_STYLE.GOLD)
	vbox.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 16)
	vbox.add_child(grid)

	var buttons := [
		["Formation · Đổi đội hình", "slate", cycle_formation_pressed],
		["Switch Map · Đổi bản đồ", "slate", cycle_biome_pressed],
		["Day / Sunset · Đổi sáng", "navy", toggle_light_pressed],
		["Test KO Hero · Hạ Hero", "crimson", ko_hero_pressed],
		["Test KO Mob · Hạ Quái", "crimson", ko_mob_pressed],
		["Test KO Boss · Hạ Boss", "crimson", ko_boss_pressed],
		["Revive All · Hồi sinh", "slate", revive_all_pressed],
		["Reset Stage · Đặt lại sân", "gold", reset_pressed],
	]
	for item in buttons:
		var b := _make_touch_btn(item[0], Vector2(416, 68), item[1])
		var sig: Signal = item[2]
		b.pressed.connect(func() -> void:
			sig.emit()
			visible = false
		)
		grid.add_child(b)


func toggle_guide() -> void:
	visible = not visible


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		visible = false
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		visible = false


func _make_touch_btn(txt: String, sz: Vector2, kind: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = sz
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match kind:
		"crimson":
			UI_STYLE.apply_primary_crimson(b, 20, false)
		"slate":
			UI_STYLE.apply_secondary_navy(b, 20, true, false)
		"gold":
			UI_STYLE.apply_gold_pill(b, 20, true)
		_:
			UI_STYLE.apply_secondary_navy(b, 20, false, false)
	b.add_theme_font_override("font", VI_FONT)
	return b
