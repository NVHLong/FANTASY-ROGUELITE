extends RefCounted
## Shared profile. Keep transient encounter metadata separate from saved progress.
const FILE := "user://demo_profile.cfg"
const BASE := ["base_aurelia", "base_veyra", "base_cael"]
const ALT := ["ssr_aurelia", "sr_veyra", "r_cael"]
const STAGE_ORDER := ["oakhaven_village", "sporecap_grove", "ashen_ruins", "verdant_sanctum"]
const COST := 30
const MAX_RANK := 3
static var current: RefCounted
var unlocked_skins := {}
var equipped_skin := {}
var star_rank := {}
var unseen := {}
var soul_shards := 0
var unlocked_stage := 0
var save_error := OK
var config := ConfigFile.new()

static func get_profile():
	if current == null:
		current = new()
		current.restore()
	return current

func restore() -> void:
	var err := config.load(FILE)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		save_error = err
		return
	soul_shards = maxi(0, int(config.get_value("collection","soul_shards",0)))
	unlocked_stage = clampi(int(config.get_value("campaign","unlocked_stage",0)), 0, STAGE_ORDER.size() - 1)
	for key in ["unlocked_skins","equipped_skin","star_rank","unseen"]:
		var value: Variant = config.get_value("collection",key,{})
		if value is Dictionary:
			set(key,value)
	for i in 3:
		unlocked_skins[BASE[i]] = true
		equipped_skin[BASE[i]] = selected(i)
		star_rank[BASE[i]] = rank(i)

func save() -> void:
	for key in ["unlocked_skins","equipped_skin","star_rank","soul_shards","unseen"]:
		config.set_value("collection",key,get(key))
	config.set_value("campaign","unlocked_stage",unlocked_stage)
	save_error = config.save(FILE)


func is_stage_unlocked(stage_id: String) -> bool:
	var idx := STAGE_ORDER.find(stage_id)
	if idx < 0:
		return true
	return idx <= unlocked_stage


func mark_stage_cleared(stage_id: String) -> void:
	var idx := STAGE_ORDER.find(stage_id)
	if idx >= 0 and idx + 1 > unlocked_stage and idx + 1 < STAGE_ORDER.size():
		unlocked_stage = idx + 1
		save()

func selected(i: int) -> String:
	if equipped_skin.get(BASE[i]) == ALT[i] and unlocked_skins.get(ALT[i],false):
		return ALT[i]
	return BASE[i]

func rank(i: int) -> int:
	return clampi(int(star_rank.get(BASE[i],1)),1,MAX_RANK)

func award(preset: String, bonus: bool) -> bool:
	assert(preset in ALT)
	var duplicate_skin := bool(unlocked_skins.get(preset,false))
	if not duplicate_skin:
		unlocked_skins[preset] = true
		unseen[preset] = true
	if duplicate_skin or bonus:
		soul_shards += 10
	save()
	return duplicate_skin

func seen(preset: String) -> void:
	if unseen.erase(preset):
		save()

func equip(i: int, preset: String) -> void:
	if preset in [BASE[i],ALT[i]] and unlocked_skins.get(preset,false):
		equipped_skin[BASE[i]] = preset
		unseen.erase(preset)
		save()

func awaken(i: int) -> bool:
	if rank(i) >= MAX_RANK or soul_shards < COST:
		return false
	soul_shards -= COST
	star_rank[BASE[i]] = rank(i)+1
	save()
	return true
