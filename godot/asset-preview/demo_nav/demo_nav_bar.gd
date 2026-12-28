extends HBoxContainer

const SOC_THEME := preload("res://ui/soc_ui_theme.gd")
const UI_STYLE := preload("res://ui/demo_ui_style.gd")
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
	size = Vector2(600, 50)
	z_index = 45
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_STOP

	for item in [["camp", "CAMP"], ["map", "MAP"], ["gacha", "SUMMON"], ["collection", "COLLECTION"]]:
		var key: String = item[0]
		var lbl: String = item[1]
		var btn := Button.new()
		btn.text = lbl
		btn.custom_minimum_size = Vector2(142, 50) # >= 48 px mobile touch target
		if NAV_ICONS.has(key) and ResourceLoader.exists(NAV_ICONS[key]):
			btn.icon = load(NAV_ICONS[key]) as Texture2D
			btn.expand_icon = true
		elif key == "camp":
			btn.text = "← CAMP"
		# Only highlight Map / Summon / Collection when active; never highlight "Camp"
		var is_active := (key == active_tab) and (key != "camp")
		UI_STYLE.apply_gold_pill(btn, 18 if key == "collection" else 19, is_active)
		if key != active_tab:
			btn.pressed.connect(func() -> void:
				SFX.play("ui_click")
				get_tree().change_scene_to_file(SCENES[key])
			)
		add_child(btn)
