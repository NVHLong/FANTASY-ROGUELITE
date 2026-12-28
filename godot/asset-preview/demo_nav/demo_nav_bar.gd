extends HBoxContainer

const SOC_THEME := preload("res://ui/soc_ui_theme.gd")
const SFX := preload("res://audio/sfx_player.gd")

const SCENES := {
	"camp": "res://home_camp/HomeCamp.tscn",
	"map": "res://WorldMap.tscn",
	"gacha": "res://GachaShowcase.tscn",
	"collection": "res://SkinCollection.tscn",
}
const NAV_ICONS := {
	"camp": "res://ui/icons/icon_back.png",
	"map": "res://ui/icons/icon_map.png",
}

@export_enum("battle", "map", "gacha", "collection") var active_tab := "battle"


func _ready() -> void:
	position = Vector2(240, 14)
	size = Vector2(600, 48)
	z_index = 45
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var st_inactive := SOC_THEME.make_nav_button_style(false)
	var st_active := SOC_THEME.make_nav_button_style(true)

	for item in [["camp", "Camp"], ["map", "Map"], ["gacha", "Gacha"], ["collection", "Collection"]]:
		var key: String = item[0]
		var lbl: String = item[1]
		var btn := Button.new()
		btn.text = lbl
		btn.custom_minimum_size = Vector2(140, 48) # >= 48 px mobile touch target
		btn.focus_mode = Control.FOCUS_NONE
		if NAV_ICONS.has(key) and ResourceLoader.exists(NAV_ICONS[key]):
			btn.icon = load(NAV_ICONS[key]) as Texture2D
			btn.expand_icon = true
		elif key == "camp":
			btn.text = "← Camp"
		SOC_THEME.apply_font(btn, 20 if key == "camp" else 19)
		# Only highlight Map / Summon / Collection when active; never highlight "Camp"
		var is_active := (key == active_tab) and (key != "camp")
		btn.add_theme_color_override("font_color", Color("#141F2B") if is_active else SOC_THEME.CREAM_TEXT)
		var st := st_active if is_active else st_inactive
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)
		if key != active_tab:
			btn.pressed.connect(func() -> void:
				SFX.play("ui_click")
				get_tree().change_scene_to_file(SCENES[key])
			)
		add_child(btn)
