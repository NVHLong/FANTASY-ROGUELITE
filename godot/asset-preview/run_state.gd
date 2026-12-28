extends RefCounted
## Lightweight cross-scene run state stored on SceneTree metadata (no autoload required, WebGL2-safe).

const META_KEY := &"fantasy_run_state"


static func set_encounter(tree: SceneTree, node_id: String, biome_id: String, formation: String, ambient_fx: String = "day_pollen") -> void:
	if tree == null:
		return
	tree.set_meta(META_KEY, {
		"node_id": node_id,
		"biome": biome_id,
		"formation": formation,
		"ambient_fx": ambient_fx,
	})


static func get_encounter(tree: SceneTree) -> Dictionary:
	if tree != null and tree.has_meta(META_KEY):
		var d: Variant = tree.get_meta(META_KEY)
		if d is Dictionary:
			return d
	return {
		"node_id": "oakhaven_village",
		"biome": "oakhaven_village",
		"formation": "1v3",
		"ambient_fx": "day_pollen",
	}


static func consume_encounter(tree: SceneTree) -> Dictionary:
	var data := get_encounter(tree)
	if tree != null and tree.has_meta(META_KEY):
		tree.remove_meta(META_KEY)
	return data
