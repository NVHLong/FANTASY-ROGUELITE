extends RefCounted
## Shared UI button & modal styling unified directly with Codex's Collection screen.
## Palette locked to: Navy #141F2B / #1B2A3B / #223B59, Primary Crimson #8E2E26,
## Antique Gold #D9B25F, Cream Ivory #F4E6C8, Cinzel-Bold typography, 4 full states.

const FONT_SERIF := preload("res://ui/fonts/static/Cinzel-Bold.ttf")

const NAVY := Color("#141F2B")
const NAVY_ALT := Color("#1B2A3B")
const SLATE_BLUE := Color("#223B59")
const CRIMSON := Color("#8E2E26")
const GOLD := Color("#D9B25F")
const GOLD_BRIGHT := Color("#FFF0C2")
const GOLD_DIM := Color("#766545")
const IVORY := Color("#F4E6C8")
const DARK_INK := Color("#141F2B")


static func _make_box(fill: Color, edge: Color, radius: int, border: int, bottom_bevel: int, shadow: bool, pad_x: int = 16, pad_y: int = 8) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(border)
	st.border_width_bottom = bottom_bevel
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	if shadow:
		st.shadow_color = Color(0.0, 0.0, 0.0, 0.46)
		st.shadow_size = 5
		st.shadow_offset = Vector2(0, 4)
	return st


static func _apply_button_core(btn: Button, fill: Color, edge: Color, text_col: Color, font_size: int, radius: int, border: int = 3, bottom_bevel: int = 5, pad_x: int = 18, pad_y: int = 8, shadow: bool = true) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_SERIF)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col.lightened(0.06) if text_col != DARK_INK else DARK_INK)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(text_col.r, text_col.g, text_col.b, 0.48))
	if text_col != DARK_INK:
		btn.add_theme_color_override("font_outline_color", Color("#141F2B", 0.92))
		btn.add_theme_constant_override("outline_size", 2)
		btn.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
		btn.add_theme_constant_override("shadow_offset_x", 0)
		btn.add_theme_constant_override("shadow_offset_y", 2)
	else:
		btn.add_theme_constant_override("outline_size", 0)

	var st_norm := _make_box(fill, edge, radius, border, bottom_bevel, shadow, pad_x, pad_y)
	var st_hov := _make_box(fill.lightened(0.11), edge.lightened(0.08), radius, border, bottom_bevel, shadow, pad_x, pad_y)
	var st_prs := _make_box(fill.darkened(0.10), edge, radius, border, max(border, bottom_bevel - 2), false, pad_x, pad_y + 1)
	var st_dis := _make_box(Color(fill.r * 0.65, fill.g * 0.65, fill.b * 0.65, 0.72), GOLD_DIM, radius, border, bottom_bevel, false, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hov)
	btn.add_theme_stylebox_override("pressed", st_prs)
	btn.add_theme_stylebox_override("disabled", st_dis)


static func _attach_ornate_trim(btn: Button, radius: int, with_gems: bool = true) -> void:
	var old_trim := btn.get_node_or_null("_CollectionInnerTrim")
	if old_trim:
		old_trim.queue_free()
	var trim := Panel.new()
	trim.name = "_CollectionInnerTrim"
	trim.set_anchors_preset(Control.PRESET_FULL_RECT)
	trim.offset_left = 7.0
	trim.offset_top = 7.0
	trim.offset_right = -7.0
	trim.offset_bottom = -9.0
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color.TRANSPARENT
	st.border_color = Color(GOLD, 0.68)
	st.set_border_width_all(2)
	st.set_corner_radius_all(maxi(4, radius - 5))
	trim.add_theme_stylebox_override("panel", st)
	btn.add_child(trim)

	if with_gems:
		for is_right in [false, true]:
			var g := ColorRect.new()
			g.name = "GemR" if is_right else "GemL"
			g.custom_minimum_size = Vector2(9, 9)
			g.size = Vector2(9, 9)
			g.pivot_offset = Vector2(4.5, 4.5)
			g.rotation = PI / 4.0
			g.color = GOLD
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.anchor_top = 0.5
			g.anchor_bottom = 0.5
			if is_right:
				g.anchor_left = 1.0
				g.anchor_right = 1.0
				g.offset_left = -24.0
				g.offset_right = -15.0
			else:
				g.anchor_left = 0.0
				g.anchor_right = 0.0
				g.offset_left = 15.0
				g.offset_right = 24.0
			g.offset_top = -4.5
			g.offset_bottom = 4.5
			trim.add_child(g)


static func apply_primary_crimson(btn: Button, font_size: int = 28, ornate: bool = true) -> void:
	_apply_button_core(btn, CRIMSON, GOLD, IVORY, font_size, 16, 3, 6, 22, 8, true)
	if ornate:
		_attach_ornate_trim(btn, 16, true)


static func apply_secondary_navy(btn: Button, font_size: int = 26, slate: bool = false, ornate: bool = false) -> void:
	var fill := SLATE_BLUE if slate else NAVY
	_apply_button_core(btn, fill, GOLD, IVORY, font_size, 16 if ornate else 14, 3, 6 if ornate else 5, 18, 8, true)
	if ornate:
		_attach_ornate_trim(btn, 16, true)


static func apply_gold_pill(btn: Button, font_size: int = 20, active: bool = true) -> void:
	if active:
		_apply_button_core(btn, GOLD, GOLD_BRIGHT, DARK_INK, font_size, 14, 2, 4, 14, 6, true)
	else:
		_apply_button_core(btn, Color(NAVY, 0.92), GOLD, IVORY, font_size, 14, 2, 4, 14, 6, true)


static func apply_round_icon(btn: Button, diameter: float = 56.0) -> void:
	var rad := int(ceil(diameter * 0.5))
	_apply_button_core(btn, Color(NAVY, 0.94), GOLD, IVORY, 20, rad, 3, 4, 6, 6, true)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true


static func make_modal_panel_style(border_col: Color = GOLD) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(NAVY, 0.96)
	st.border_color = border_col
	st.set_border_width_all(4)
	st.border_width_bottom = 6
	st.set_corner_radius_all(20)
	st.content_margin_left = 40
	st.content_margin_right = 40
	st.content_margin_top = 34
	st.content_margin_bottom = 34
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	st.shadow_size = 18
	st.shadow_offset = Vector2(0, 8)
	return st
