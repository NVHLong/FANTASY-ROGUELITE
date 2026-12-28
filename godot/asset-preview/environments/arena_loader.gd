extends RefCounted
## Data-driven battle arena loader supporting both "full_island" and "modular_kitbash" modes.
## WebGL2 (gl_compatibility) safe; all pixel sprites/props strictly use TEXTURE_FILTER_NEAREST.
## Locked z-order: Sky(-10) < Atmosphere(-7) < BaseDeck(-6) < BackProps(-5) < UnitShadows(-3) < Units(0) < FrontProps(2) < HUD(10+)

const TARGET_SHELL_HEIGHT_PX := 861.0 * 1.66
const FULL_SHELL_POS := Vector2(555.0, 179.0 + 861.0 * 1.66)
const DEFAULT_OAKHAVEN_TEX := "res://assets/env/env_001_plinth_v001.png"
const DEFAULT_BASE_DECK_TEX := "res://environments/battle_arenas/base_deck_stone.png"
const VERDANT_DYNAMIC_STAGE := preload("res://environments/verdant_sanctum_stage.gd")
const BIOME_DYNAMIC_STAGE := preload("res://environments/dynamic_biome_stage.gd")
const OAKHAVEN_SPARROWS := preload("res://environments/oakhaven_sparrows.gd")

static var _prop_shadow_tex: Texture2D = null

const BIOME_DEFAULTS := {
	"oakhaven_village": {
		"mode": "full_island",
		"texture_path": "res://assets/env/env_001_plinth_v001.png",
		"sky_zenith": null,
		"dock_color": Color(0.0, 0.0, 0.0, 0.0),
		"terrain_tint": Color.WHITE,
		"atmosphere_tint": null,
		"sunbeam_color": null,
		"ambient_fx": "day_pollen",
		"back_props": [],
		"front_props": [],
	},
	"sporecap_grove": {
		"mode": "dynamic_biome_island",
		"biome_key": "sporecap_grove",
		"texture_path": "res://environments/battle_arenas/env_002_sporecap_grove.png",
		"sky_zenith": null,
		"dock_color": Color(0.0, 0.0, 0.0, 0.0),
		"terrain_tint": Color.WHITE,
		"atmosphere_tint": Color("#D7EAD8"),
		"sunbeam_color": null,
		"ambient_fx": "floating_spores",
		"back_props": [],
		"front_props": [],
	},
	"ashen_ruins": {
		"mode": "dynamic_biome_island",
		"biome_key": "ashen_ruins",
		"texture_path": "res://environments/battle_arenas/env_003_ashen_ruins.png",
		"sky_zenith": null,
		"dock_color": Color(0.0, 0.0, 0.0, 0.0),
		"terrain_tint": Color.WHITE,
		"atmosphere_tint": Color("#CEC4CE"),
		"sunbeam_color": null,
		"ambient_fx": "drifting_ash",
		"back_props": [],
		"front_props": [],
	},
	"verdant_sanctum": {
		"mode": "dynamic_island_sanctum",
		"texture_path": "res://environments/battle_arenas/verdant_sanctum_island.png",
		"sky_zenith": null,
		"dock_color": Color(0.0, 0.0, 0.0, 0.0),
		"terrain_tint": Color.WHITE,
		"atmosphere_tint": Color("#DCE2D1"),
		"sunbeam_color": null,
		"ambient_fx": "sanctum_motes",
		"back_props": [],
		"front_props": [],
	},
	"skirmish_roadside": {
		"mode": "modular_kitbash",
		"base_arena": DEFAULT_BASE_DECK_TEX,
		"layout_json": "res://environments/battle_arenas/arena_skirmish_roadside_layout.json",
		"sky_zenith": Color("#896451"),
		"sky_haze": Color("#E6C091"),
		"sky_cloud": Color("#E6D5B4"),
		"sky_shade": Color("#B59378"),
		"dock_color": Color("#141F2B", 1.0),
		"terrain_tint": Color(1.0, 0.96, 0.90, 1.0),
		"atmosphere_tint": Color("#E6CCA8"),
		"sunbeam_color": Color("#FFE0B0", 0.78),
		"ambient_fx": "day_pollen",
		"back_props": [],
		"front_props": [],
	},
}


static func load_biome(stage: Node2D, biome_id: String) -> void:
	var cfg: Dictionary = BIOME_DEFAULTS.get(biome_id, BIOME_DEFAULTS["oakhaven_village"]).duplicate(true)
	var json_path: String = str(cfg.get("layout_json", ""))
	if json_path != "" and FileAccess.file_exists(json_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		if parsed is Dictionary:
			for k in (parsed as Dictionary).keys():
				cfg[k] = parsed[k]
			if parsed.has("base_arena"):
				cfg["mode"] = "modular_kitbash"
			if parsed.has("sky") and parsed["sky"] is Dictionary:
				var sky_d: Dictionary = parsed["sky"]
				if sky_d.has("gradient") and sky_d["gradient"] is Dictionary:
					var gd: Dictionary = sky_d["gradient"]
					if gd.has("top"):
						cfg["sky_zenith"] = Color(str(gd["top"]))
					if gd.has("middle"):
						cfg["sky_haze"] = Color(str(gd["middle"]))
					if gd.has("bottom"):
						cfg["dock_color"] = Color(str(gd["bottom"]))
				if sky_d.has("pixel_clouds") and sky_d["pixel_clouds"] is Dictionary:
					var cd: Dictionary = sky_d["pixel_clouds"]
					if cd.has("color"):
						cfg["sky_cloud"] = Color(str(cd["color"]))
	load_arena(stage, cfg)


static func load_arena(stage: Node2D, config: Dictionary) -> void:
	var mode: String = str(config.get("mode", "full_island"))
	var village := stage.get_node_or_null("Village")
	if village == null:
		return

	# Handle dynamic layered Map 2 (Sporecap Grove) & Map 3 (Ashen Ruins) + Map 4 (Verdant Sanctum · Boss)
	var dyn_node := stage.get_node_or_null("VerdantSanctumDynamicStage") as Node2D
	var biome_dyn := stage.get_node_or_null("DynamicBiomeStage") as Node2D
	var sparrows := stage.get_node_or_null("OakhavenSparrows") as Node2D

	if mode == "dynamic_island_sanctum" and ResourceLoader.exists(str(config.get("texture_path", ""))):
		if dyn_node == null:
			dyn_node = VERDANT_DYNAMIC_STAGE.new()
			stage.add_child(dyn_node)
		dyn_node.visible = true
		if biome_dyn:
			biome_dyn.visible = false
		if sparrows:
			sparrows.visible = false
		var old_baked := stage.get_node_or_null("BakedArenaLayer")
		if old_baked:
			old_baked.visible = false
		village.visible = false
		if stage.has_node("UnitShadows"):
			stage.get_node("UnitShadows").apply(village.zone, true)
		if stage.has_node("Background/Sky"):
			stage.get_node("Background/Sky").visible = false
		if stage.has_node("Background/Rays"):
			stage.get_node("Background/Rays").visible = false
		if stage.has_node("BiomePropsLayer"):
			stage.get_node("BiomePropsLayer").visible = false
		if stage.has_node("PixelBackdropLayer"):
			stage.get_node("PixelBackdropLayer").visible = false
		if stage.has_node("Atmosphere"):
			stage.get_node("Atmosphere").visible = false
		if stage.has_node("Pollen"):
			stage.get_node("Pollen").visible = false
		if stage.has_node("Insects"):
			stage.get_node("Insects").visible = false
		return
	elif mode == "dynamic_biome_island" and ResourceLoader.exists(str(config.get("texture_path", ""))):
		if dyn_node:
			dyn_node.visible = false
		if sparrows:
			sparrows.visible = false
		if biome_dyn == null:
			biome_dyn = BIOME_DYNAMIC_STAGE.new()
			biome_dyn.name = "DynamicBiomeStage"
			stage.add_child(biome_dyn)
		biome_dyn.configure(str(config.get("biome_key", "sporecap_grove")))
		var old_baked2 := stage.get_node_or_null("BakedArenaLayer")
		if old_baked2:
			old_baked2.visible = false
		village.visible = false
		if stage.has_node("UnitShadows"):
			stage.get_node("UnitShadows").apply(village.zone, true)
		if stage.has_node("Background/Sky"):
			stage.get_node("Background/Sky").visible = false
		if stage.has_node("Background/Rays"):
			stage.get_node("Background/Rays").visible = false
		if stage.has_node("BiomePropsLayer"):
			stage.get_node("BiomePropsLayer").visible = false
		if stage.has_node("PixelBackdropLayer"):
			stage.get_node("PixelBackdropLayer").visible = false
		if stage.has_node("Atmosphere"):
			stage.get_node("Atmosphere").visible = false
		if stage.has_node("Pollen"):
			stage.get_node("Pollen").visible = false
		if stage.has_node("Insects"):
			stage.get_node("Insects").visible = false
		return
	else:
		if dyn_node:
			dyn_node.visible = false
		if biome_dyn:
			biome_dyn.visible = false
		if stage.has_node("Pollen"):
			stage.get_node("Pollen").visible = true
		if stage.has_node("Insects"):
			stage.get_node("Insects").visible = true
		# Map 1 (Oakhaven Village): attach & show flying sparrows across sunlit village sky!
		if str(config.get("texture_path", "")) == DEFAULT_OAKHAVEN_TEX:
			if sparrows == null:
				sparrows = OAKHAVEN_SPARROWS.new()
				stage.add_child(sparrows)
			sparrows.visible = true
		elif sparrows:
			sparrows.visible = false

	# Handle single baked full-screen 1080x1920 arena (fallback if any)
	var baked_node := stage.get_node_or_null("BakedArenaLayer") as Sprite2D
	var is_baked := (mode == "baked_full_screen") and ResourceLoader.exists(str(config.get("texture_path", "")))
	if is_baked:
		if baked_node == null:
			baked_node = Sprite2D.new()
			baked_node.name = "BakedArenaLayer"
			baked_node.z_index = -6
			stage.add_child(baked_node)
		var btex := load(str(config["texture_path"])) as Texture2D
		baked_node.texture = btex
		baked_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		baked_node.position = Vector2(540.0, 960.0)
		baked_node.scale = Vector2(1080.0 / maxf(1.0, float(btex.get_width())), 1920.0 / maxf(1.0, float(btex.get_height())))
		baked_node.visible = true
		village.visible = false
		if stage.has_node("Background/Sky"):
			stage.get_node("Background/Sky").visible = false
		if stage.has_node("Background/Rays"):
			stage.get_node("Background/Rays").visible = false
		if stage.has_node("BiomePropsLayer"):
			stage.get_node("BiomePropsLayer").visible = false
		if stage.has_node("PixelBackdropLayer"):
			stage.get_node("PixelBackdropLayer").visible = false
		if stage.has_node("Atmosphere"):
			stage.get_node("Atmosphere").visible = false
		_apply_ambient_fx(stage, str(config.get("ambient_fx", "sanctum_motes")), village)
		return
	else:
		if baked_node:
			baked_node.visible = false
		village.visible = true
		if stage.has_node("Background/Sky"):
			stage.get_node("Background/Sky").visible = true
		if stage.has_node("Background/Rays"):
			stage.get_node("Background/Rays").visible = true
		if stage.has_node("Atmosphere"):
			stage.get_node("Atmosphere").visible = true

	var has_coords := (mode == "modular_kitbash") and (config.get("coordinates") is Dictionary)
	var deck_tl := Vector2(-279.0, 35.0)
	var deck_sc := 1.6
	if has_coords:
		var coords: Dictionary = config["coordinates"]
		var dtl: Array = coords.get("deck_top_left", [-279.0, 35.0])
		deck_tl = Vector2(float(dtl[0]), float(dtl[1]))
		deck_sc = float(coords.get("deck_scale", 1.6))

	# 1. Swap island / base_deck texture on $Village/FullShell/env_001_plinth_v001 (z = -6)
	var shell := village.get_node_or_null("FullShell/env_001_plinth_v001") as Sprite2D
	if shell:
		var tex_path := str(config.get("base_arena", DEFAULT_BASE_DECK_TEX)) if mode == "modular_kitbash" else str(config.get("texture_path", DEFAULT_OAKHAVEN_TEX))
		if not ResourceLoader.exists(tex_path):
			tex_path = DEFAULT_OAKHAVEN_TEX
			has_coords = false
		if ResourceLoader.exists(tex_path):
			var tex := load(tex_path) as Texture2D
			shell.texture = tex
			shell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if has_coords:
				shell.offset = Vector2.ZERO
				shell.scale = Vector2.ONE * deck_sc
				shell.position = deck_tl + Vector2(tex.get_width() * 0.5, tex.get_height() * 0.5) * deck_sc
			else:
				shell.position = FULL_SHELL_POS
				shell.offset = Vector2(0.0, -tex.get_height() * 0.5)
				shell.scale = Vector2.ONE * (TARGET_SHELL_HEIGHT_PX / maxf(1.0, float(tex.get_height())))

	# 2. Rebuild dynamic back_props (z = -5, ABOVE base_deck -6, BELOW shadows -3 & units 0) and front_props (z = 2)
	var props_root := stage.get_node_or_null("BiomePropsLayer") as Node2D
	if props_root:
		var back_layer := props_root.get_node_or_null("BackWallProps") as Node2D
		var front_layer := props_root.get_node_or_null("FrontCurbProps") as Node2D
		if back_layer:
			back_layer.z_index = -5
			for c in back_layer.get_children():
				c.queue_free()
		if front_layer:
			front_layer.z_index = 2
			for c in front_layer.get_children():
				c.queue_free()
		var back_list: Array = config.get("back_props", []).duplicate()
		back_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("z_order", 0)) < int(b.get("z_order", 0))
		)
		var front_list: Array = config.get("front_props", [])
		props_root.visible = (not back_list.is_empty()) or (not front_list.is_empty())
		if back_layer:
			for item in back_list:
				_spawn_prop(back_layer, item, has_coords, deck_tl, deck_sc, false)
		if front_layer:
			for item in front_list:
				_spawn_prop(front_layer, item, has_coords, deck_tl, deck_sc, true)

	# 3. Optional pixel backdrop layers (clouds_pixel_strip + horizon_sanctum_strip, z = -8 behind island)
	_apply_pixel_backdrop(stage, config, mode)

	# 4. Apply minimalist gradient sky + dock color + terrain tint
	village.zone = village.DAY
	village.apply_light()
	var sky := stage.get_node_or_null("Background/Sky").material as ShaderMaterial
	if sky and config.get("sky_zenith") is Color:
		sky.set_shader_parameter("zenith", config["sky_zenith"])
		sky.set_shader_parameter("haze", config.get("sky_haze", config["sky_zenith"]))
		sky.set_shader_parameter("cloud", config.get("sky_cloud", Color.WHITE))
		sky.set_shader_parameter("shade", config.get("sky_shade", Color.GRAY))
	var navy := stage.get_node_or_null("Background/Rays/Navy").material as ShaderMaterial
	if navy:
		navy.set_shader_parameter("biome_dock_override", config.get("dock_color", Color(0, 0, 0, 0)))
	var beams := village.get_node_or_null("Sunbeams").material as ShaderMaterial
	if beams and config.get("sunbeam_color") is Color:
		beams.set_shader_parameter("sun", config["sunbeam_color"])
	var tint: Color = config.get("terrain_tint", Color.WHITE)
	for sprite in village.terrain:
		sprite.modulate = tint
	if config.get("atmosphere_tint") is Color and stage.has_node("Atmosphere"):
		stage.get_node("Atmosphere").tint = config["atmosphere_tint"]

	# 5. Apply ambient particle preset (day_pollen / floating_spores / drifting_ash / sanctum_motes)
	_apply_ambient_fx(stage, str(config.get("ambient_fx", "day_pollen")), village)


static func _apply_pixel_backdrop(stage: Node2D, config: Dictionary, mode: String) -> void:
	var layer := stage.get_node_or_null("PixelBackdropLayer") as Node2D
	if layer == null:
		layer = Node2D.new()
		layer.name = "PixelBackdropLayer"
		layer.z_index = -8
		stage.add_child(layer)
	for c in layer.get_children():
		c.queue_free()
	if mode != "modular_kitbash":
		layer.visible = false
		return
	var clouds_path := "res://environments/battle_arenas/clouds_pixel_strip.png"
	var horizon_path := "res://environments/battle_arenas/horizon_sanctum_strip.png"
	var has_any := false
	if ResourceLoader.exists(clouds_path):
		var ctex := load(clouds_path) as Texture2D
		var cs := Sprite2D.new()
		cs.texture = ctex
		cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cs.position = Vector2(540.0, 260.0)
		var sc := 1080.0 / maxf(1.0, float(ctex.get_width()))
		cs.scale = Vector2(sc, sc)
		cs.modulate = Color(1.0, 1.0, 1.0, 0.80)
		layer.add_child(cs)
		has_any = true
	if ResourceLoader.exists(horizon_path):
		var htex := load(horizon_path) as Texture2D
		var hs := Sprite2D.new()
		hs.texture = htex
		hs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hs.position = Vector2(540.0, 740.0)
		var sc := 1080.0 / maxf(1.0, float(htex.get_width()))
		hs.scale = Vector2(sc, sc)
		var tint: Color = config.get("terrain_tint", Color.WHITE)
		hs.modulate = Color(tint.r, tint.g, tint.b, 0.68)
		layer.add_child(hs)
		has_any = true
	layer.visible = has_any


static func _get_prop_shadow_tex() -> Texture2D:
	if _prop_shadow_tex == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(0.07, 0.05, 0.04, 0.90), Color(0.07, 0.05, 0.04, 0.42), Color(0.07, 0.05, 0.04, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		var gt := GradientTexture2D.new()
		gt.width = 64
		gt.height = 64
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.gradient = grad
		_prop_shadow_tex = gt
	return _prop_shadow_tex


static func _spawn_prop(parent: Node2D, item: Dictionary, use_deck_coords: bool, deck_tl: Vector2, deck_sc: float, is_front: bool) -> void:
	var tex_path: String = str(item.get("tex_path", ""))
	if tex_path == "" or not ResourceLoader.exists(tex_path):
		return
	var tex := load(tex_path) as Texture2D
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.flip_h = bool(item.get("flip_h", false))
	sp.z_index = 0 # Strict child-order layering inside parent z_index (-5 for back, 2 for front)

	var is_bottom_pivot := true
	if use_deck_coords and item.has("anchor"):
		var anc: Array = item.get("anchor", [512.0, 512.0])
		var off: Array = item.get("offset", [0.0, 0.0])
		var deck_pt := Vector2(float(anc[0]) + float(off[0]), float(anc[1]) + float(off[1]))
		sp.position = deck_tl + deck_pt * deck_sc
		var sc_val: float = float(item.get("scale", 0.25)) * deck_sc
		sp.scale = Vector2(sc_val, sc_val)
		var pivot_str: String = str(item.get("pivot", "bottom_center"))
		if pivot_str == "top_center":
			sp.offset = Vector2(0.0, tex.get_height() * 0.5)
			is_bottom_pivot = false
		else:
			sp.offset = Vector2(0.0, -tex.get_height() * 0.5)
	else:
		var off2: Variant = item.get("offset", [540.0, 900.0])
		sp.position = Vector2(float(off2[0]), float(off2[1])) if off2 is Array else (off2 as Vector2)
		var sc: Variant = item.get("scale", 5.0)
		sp.scale = Vector2(float(sc[0]), float(sc[1])) if sc is Array else Vector2.ONE * float(sc)
		if bool(item.get("hang_top", false)):
			sp.offset = Vector2(0.0, tex.get_height() * 0.25)
			is_bottom_pivot = false
		else:
			sp.offset = Vector2(0.0, -tex.get_height() * 0.5 + 2.0)

	# Soft dark oval ground shadow under bottom-anchored back props (alpha ~0.40)
	if not is_front and is_bottom_pivot:
		var sh := Sprite2D.new()
		sh.texture = _get_prop_shadow_tex()
		sh.show_behind_parent = true
		sh.position = Vector2(0.0, -tex.get_height() * 0.04)
		sh.scale = Vector2(float(tex.get_width()) / 64.0 * 0.92, float(tex.get_width()) / 64.0 * 0.28)
		sh.modulate = Color(1.0, 1.0, 1.0, 0.40)
		sp.add_child(sh)

	parent.add_child(sp)


static func _apply_ambient_fx(stage: Node2D, fx_name: String, village: Node) -> void:
	var pollen := stage.get_node_or_null("Pollen") as CPUParticles2D
	if pollen == null:
		return
	match fx_name:
		"floating_spores":
			pollen.amount = 88
			pollen.scale_amount_min = 4.0
			pollen.scale_amount_max = 7.5
			pollen.color = Color("#9BFFCA", 0.88)
			pollen.direction = Vector2(0.25, -1.0)
			pollen.gravity = Vector2(4.0, -12.0)
		"drifting_ash":
			pollen.amount = 88
			pollen.scale_amount_min = 3.5
			pollen.scale_amount_max = 7.0
			pollen.color = Color("#DFDDE8", 0.84)
			pollen.direction = Vector2(-0.6, 0.8)
			pollen.gravity = Vector2(-10.0, 16.0)
		"sanctum_motes":
			pollen.amount = 64
			pollen.scale_amount_min = 4.0
			pollen.scale_amount_max = 7.5
			pollen.color = Color("#D9B25F", 0.85)
			pollen.direction = Vector2(0.0, -1.0)
			pollen.gravity = Vector2(0.0, -12.0)
		_:
			pollen.amount = 68
			pollen.scale_amount_min = 2.0
			pollen.scale_amount_max = 4.5
			pollen.color = Color(village.zone.sunlight, 0.76)
			pollen.direction = Vector2(1.0, -1.0)
			pollen.gravity = Vector2.ZERO
