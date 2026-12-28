extends RefCounted
## Shared SoC-inspired slim translucent UI theme locked to the game's original palette.
## WebGL2 (gl_compatibility) safe.

const NAVY_GLASS := Color("#141F2B", 0.82)
const GOLD_BORDER := Color("#D9B25F", 0.65)
const GOLD_SOLID := Color("#D9B25F", 1.0)
const GOLD_BRIGHT := Color("#FFF0C2", 1.0)
const CREAM_TEXT := Color("#F4E6C8", 1.0)
const WORLD_MAP_PARCHMENT := Color("#E6D5B4", 0.90)
const DARK_INK := Color("#261B1A", 1.0)
const LANDMARK_TAG := Color("#1C2938", 0.84)
const BOSS_TAG := Color("#8E2E26", 0.88)

const FONT_DIR := "res://ui/fonts"
static var _cached_font: Font = null
static var _font_checked := false


static func get_serif_font() -> Font:
	if not _font_checked:
		_font_checked = true
		var candidates := [
			"res://ui/fonts/static/Cinzel-Bold.ttf",
			"res://ui/fonts/static/Cinzel-SemiBold.ttf",
			"res://ui/fonts/static/Cinzel-Regular.ttf",
			"res://ui/fonts/Cinzel-VariableFont_wght.ttf",
			"res://ui/fonts/Cinzel-Bold.ttf",
			"res://ui/fonts/Cinzel-SemiBold.ttf",
			"res://ui/fonts/Cinzel-Regular.ttf",
		]
		for p in candidates:
			if ResourceLoader.exists(p):
				_cached_font = load(p) as Font
				break
		if _cached_font == null:
			var da := DirAccess.open(FONT_DIR)
			if da:
				da.list_dir_begin()
				var f := da.get_next()
				while f != "":
					if not da.current_is_dir() and (f.ends_with(".ttf") or f.ends_with(".otf")):
						var full := FONT_DIR + "/" + f
						if ResourceLoader.exists(full):
							_cached_font = load(full) as Font
							break
					f = da.get_next()
				da.list_dir_end()
	return _cached_font


static func has_local_serif_font() -> bool:
	return get_serif_font() != null


static func apply_font(ctrl: Control, font_size: int) -> void:
	var f := get_serif_font()
	if f:
		ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", font_size)


static func make_glass_panel(corner_radius: int = 12, border_width: int = 2) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = NAVY_GLASS
	st.border_color = GOLD_BORDER
	st.set_border_width_all(border_width)
	st.set_corner_radius_all(corner_radius)
	return st


static func make_dock_bar_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = NAVY_GLASS
	st.border_color = GOLD_BORDER
	st.border_width_top = 2
	st.border_width_left = 0
	st.border_width_right = 0
	st.border_width_bottom = 0
	return st


static func make_nav_button_style(is_active: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	if is_active:
		st.bg_color = Color("#D9B25F", 0.94)
		st.border_color = GOLD_BRIGHT
	else:
		st.bg_color = NAVY_GLASS
		st.border_color = GOLD_SOLID
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 12
	st.content_margin_right = 12
	return st


static func make_parchment_sheet_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = WORLD_MAP_PARCHMENT
	st.border_color = GOLD_SOLID
	st.border_width_top = 2
	st.border_width_left = 0
	st.border_width_right = 0
	st.border_width_bottom = 0
	return st


static func make_landmark_tag_style(is_boss: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = BOSS_TAG if is_boss else LANDMARK_TAG
	st.border_color = GOLD_BORDER
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	return st
