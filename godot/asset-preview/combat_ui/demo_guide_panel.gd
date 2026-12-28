extends Control

signal cycle_formation_pressed
signal cycle_biome_pressed
signal toggle_light_pressed
signal ko_hero_pressed
signal ko_mob_pressed
signal ko_boss_pressed
signal revive_all_pressed
signal reset_pressed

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
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#131C29", 0.96)
	st.border_color = Color("#D9B25F")
	st.set_border_width_all(3)
	st.set_corner_radius_all(22)
	st.content_margin_left = 36
	st.content_margin_right = 36
	st.content_margin_top = 30
	st.content_margin_bottom = 30
	_panel.add_theme_stylebox_override("panel", st)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_panel.add_child(vbox)

	# Header row
	var hrow := HBoxContainer.new()
	vbox.add_child(hrow)

	var title := Label.new()
	title.text = "HƯỚNG DẪN & BẢNG TEST CẢM ỨNG"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#FFD659"))
	hrow.add_child(title)

	var close_btn := _make_touch_btn("Đóng [F1]", Vector2(160, 52), Color("#243144"), Color("#FFF5D6"))
	close_btn.pressed.connect(func() -> void: visible = false)
	hrow.add_child(close_btn)

	# Quick hotkey cheatsheet
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_color", Color("#DCE6F2"))
	info.text = (
		"Phím tắt (Desktop) & Thao tác chạm:\n"
		+ "• 1 – 4 / Chạm lá bài: Tung chiêu (1: Strike · 2: Heavy · 3: Guard + Cael · 4: Heal + Veyra)\n"
		+ "• Nút Đồng hồ cát (phải): Kết thúc lượt — Quái / Boss diễn animation 2×2\n"
		+ "• Chạm / Click vào Hero trên sân: Mở thẻ HeroCardParallax tương tác nghiêng\n"
		+ "• G: Đội hình 3v3   ·   V: Wave Boss   ·   Z: Đổi sáng Ngày/Hoàng hôn\n"
		+ "• K: Test KO   ·   C: Mana 3/3 ↔ 1/3   ·   R: Thu gọn tay bài   ·   Tab: Thanh trình diễn\n"
		+ "• F1: Bật/tắt bảng này   ·   Esc: Đóng modal"
	)
	vbox.add_child(info)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var sub := Label.new()
	sub.text = "NÚT TEST NHANH (ĐIỆN THOẠI KHÔNG CẦN BÀN PHÍM)"
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color("#A7C7E7"))
	vbox.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	vbox.add_child(grid)

	var buttons := [
		["Đổi đội hình (1v3 / 3v3 / Boss)", Color("#22344B"), Color("#FFD659"), cycle_formation_pressed],
		["Cycle Biome (Village/Grove/Ruins)", Color("#22344B"), Color("#86E6B8"), cycle_biome_pressed],
		["Đổi sáng (Ngày / Hoàng hôn)", Color("#22344B"), Color("#FFE08A"), toggle_light_pressed],
		["KO Hero", Color("#472229"), Color("#FFB3B3"), ko_hero_pressed],
		["KO Quái", Color("#472229"), Color("#FFB3B3"), ko_mob_pressed],
		["KO Boss", Color("#472229"), Color("#FFB3B3"), ko_boss_pressed],
		["Hồi sinh tất cả", Color("#1D3D34"), Color("#7BFFB2"), revive_all_pressed],
		["Reset Sân đấu", Color("#E5C05A"), Color("#1B1416"), reset_pressed],
	]
	for item in buttons:
		var b := _make_touch_btn(item[0], Vector2(416, 68), item[1], item[2])
		var sig: Signal = item[3]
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


func _make_touch_btn(txt: String, sz: Vector2, bg_col: Color, txt_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = sz
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", txt_col)
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = Color("#D9B25F")
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	return b
