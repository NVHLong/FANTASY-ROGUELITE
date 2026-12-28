extends Node
## WebGL2-safe SFX pool (6 AudioStreamPlayers). Plays only after the first user gesture.

const POOL_SIZE := 6
const SFX_PATHS := {
	"ui_click": "res://audio/sfx/ui_click.wav",
	"map_pin_step": "res://audio/sfx/map_pin_step.wav",
	"card_pick": "res://audio/sfx/card_pick.wav",
	"slash_hit": "res://audio/sfx/slash_hit.wav",
	"arrow_release": "res://audio/sfx/arrow_release.wav",
	"lantern_heal": "res://audio/sfx/lantern_heal.wav",
	"boss_slam": "res://audio/sfx/boss_slam.wav",
	"ko_drop": "res://audio/sfx/ko_drop.wav",
}

const NODE_NAME := &"_DemoSfxPlayer"
const BGM := preload("res://audio/bgm_manager.gd")
const PREFS_PATH := "user://audio_prefs.cfg"

static var _muted := false
static var _prefs_loaded := false
static var _unlocked := false

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _cursor := 0


static func _load_prefs_once() -> void:
	if _prefs_loaded:
		return
	_prefs_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PREFS_PATH) == OK:
		_muted = bool(cfg.get_value("audio", "muted", false))
	BGM.set_muted(_muted)


static func _save_prefs() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "muted", _muted)
	cfg.save(PREFS_PATH)


func _ready() -> void:
	_load_prefs_once()
	var target_bus := "SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else "Master"
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = target_bus
		add_child(p)
		_players.append(p)
	for k in SFX_PATHS.keys():
		var path: String = SFX_PATHS[k]
		if ResourceLoader.exists(path):
			_streams[k] = load(path) as AudioStream


func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			unlock()


static func _inst():
	_load_prefs_once()
	var ml := Engine.get_main_loop()
	if not (ml is SceneTree):
		return null
	var root := (ml as SceneTree).root
	var node := root.get_node_or_null(NodePath(String(NODE_NAME)))
	if node == null:
		node = new()
		node.name = NODE_NAME
		root.add_child.call_deferred(node)
	return node


static func unlock() -> void:
	_load_prefs_once()
	_unlocked = true
	_inst()
	BGM.unlock()


static func is_muted() -> bool:
	_load_prefs_once()
	return _muted


static func set_muted(m: bool) -> void:
	_prefs_loaded = true
	_muted = m
	_save_prefs()
	BGM.set_muted(m)


static func toggle_muted() -> bool:
	_load_prefs_once()
	_unlocked = true
	_muted = not _muted
	_save_prefs()
	_inst()
	BGM.unlock()
	BGM.set_muted(_muted)
	return _muted


static func play(sfx_id: String, volume_db: float = -4.0) -> void:
	if _muted or not _unlocked:
		return
	var s = _inst()
	if s == null or not s.is_inside_tree() or s._players.is_empty():
		return
	if not s._streams.has(sfx_id):
		return
	var p: AudioStreamPlayer = s._players[s._cursor % s._players.size()]
	s._cursor += 1
	p.stream = s._streams[sfx_id]
	p.volume_db = volume_db
	p.play()
