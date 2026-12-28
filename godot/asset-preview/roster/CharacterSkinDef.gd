class_name CharacterSkinDef
extends Resource

@export var id := "hero_001"
@export var display_name := "Aurelia"
@export var skin_name := "Base"
@export_enum("hero", "mob", "boss") var role := "hero"
@export_enum("NE", "SW") var direction := "NE"
@export var idle_texture: Texture2D
@export var hframes := 4
@export var tint := Color.WHITE
@export var target_scale_mult := 1.0
