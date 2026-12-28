extends Node
## WebGL2-safe Background Music Manager on dedicated "BGM" AudioBus.
## Ready to auto-play 3 drop-in .ogg tracks under res://audio/bgm/ with smooth crossfade,
## first-gesture Web Audio unlock, mute control, and cutscene ducking.

const NODE_NAME := &"_DemoBgmManager"
const BUS_NAME := &"BGM"
const DEFAULT_VOL_DB := -6.0
const SILENT_DB := -50.0
const CROSSFADE_SEC := 0.65

const TRACK_PATHS := {
	"camp_map": "res://audio/bgm/bgm_camp_map.ogg",
	"battle":   "res://audio/bgm/bgm_battle.ogg",
	"boss":     "res://audio/bgm/bgm_boss.ogg",
}

const PREFS_PATH := "user://audio_prefs.cfg"

static var _muted := false
static var _prefs_loaded := false
static var _unlocked := false
static var _desired_track := ""
static var _ducked := false
static var _target_vol_db := DEFAULT_VOL_DB

var _players: Array[AudioStreamPlayer] = []
var _active_slot := 0
var _playing_track := ""
var _streams: Dictionary = {}
var _fade_tween: Tween = null


static func _load_prefs_once() -> void:
	if _prefs_loaded:
		return
	_prefs_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PREFS_PATH) == OK:
		_muted = bool(cfg.get_value("audio", "muted", false))


func _ready() -> void:
	_load_prefs_once()
	_ensure_bgm_bus()
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.name = "BgmSlot%d" % i
		p.bus = String(BUS_NAME)
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	_preload_available_tracks()
	_sync_bus_mute()
	if _unlocked and _desired_track != "":
		_start_or_crossfade(_desired_track)


func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			unlock()


static func _ensure_bgm_bus() -> void:
	if AudioServer.get_bus_index(BUS_NAME) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, String(BUS_NAME))
		AudioServer.set_bus_send(idx, "Master")


func _preload_available_tracks() -> void:
	for k in TRACK_PATHS.keys():
		var path: String = TRACK_PATHS[k]
		if ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			if st != null:
				if st is AudioStreamOggVorbis:
					(st as AudioStreamOggVorbis).loop = true
				_streams[k] = st


static func _inst():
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
	_unlocked = true
	var m = _inst()
	if m != null and m.is_inside_tree() and _desired_track != "" and m._playing_track != _desired_track:
		m._start_or_crossfade(_desired_track)


static func play_track(track_id: String) -> void:
	if not TRACK_PATHS.has(track_id):
		return
	_desired_track = track_id
	var m = _inst()
	if m == null or not m.is_inside_tree():
		return
	if not _unlocked:
		return
	if m._playing_track == track_id and m._players[m._active_slot].playing:
		return
	m._start_or_crossfade(track_id)


static func stop_music(fade_sec: float = 0.4) -> void:
	_desired_track = ""
	var m = _inst()
	if m == null or not m.is_inside_tree():
		return
	m._playing_track = ""
	if m._fade_tween and m._fade_tween.is_valid():
		m._fade_tween.kill()
	if fade_sec <= 0.0:
		for p in m._players:
			p.stop()
		return
	m._fade_tween = m.create_tween().set_parallel(true)
	for p in m._players:
		if p.playing:
			m._fade_tween.tween_property(p, "volume_db", SILENT_DB, fade_sec)
	m._fade_tween.chain().tween_callback(func() -> void:
		for p in m._players:
			p.stop()
	)


static func is_muted() -> bool:
	_load_prefs_once()
	return _muted


static func set_muted(muted: bool) -> void:
	_prefs_loaded = true
	_muted = muted
	_ensure_bgm_bus()
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, _muted)


static func set_volume_db(db: float) -> void:
	_target_vol_db = clampf(db, -40.0, 6.0)
	var m = _inst()
	if m != null and m.is_inside_tree() and not _ducked and m._playing_track != "":
		m._players[m._active_slot].volume_db = _target_vol_db


static func duck_for_cutscene(ducked: bool) -> void:
	_ducked = ducked
	var m = _inst()
	if m == null or not m.is_inside_tree() or m._players.is_empty():
		return
	var cur: AudioStreamPlayer = m._players[m._active_slot]
	if not cur.playing:
		return
	if m._fade_tween and m._fade_tween.is_valid():
		m._fade_tween.kill()
		var other: AudioStreamPlayer = m._players[1 - m._active_slot]
		if other.playing:
			other.stop()
	m._fade_tween = m.create_tween()
	m._fade_tween.tween_property(cur, "volume_db", -34.0 if ducked else _target_vol_db, 0.25)


func _sync_bus_mute() -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, _muted)


func _start_or_crossfade(track_id: String) -> void:
	if _players.size() < 2:
		return
	if not _streams.has(track_id):
		# Try lazy-loading if .ogg was added later; stay silent gracefully if missing
		var path: String = TRACK_PATHS.get(track_id, "")
		if path != "" and ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			if st != null:
				if st is AudioStreamOggVorbis:
					(st as AudioStreamOggVorbis).loop = true
				_streams[track_id] = st
		if not _streams.has(track_id):
			_playing_track = ""
			return

	var old_p: AudioStreamPlayer = _players[_active_slot]
	var next_slot := 1 - _active_slot
	var new_p: AudioStreamPlayer = _players[next_slot]
	_active_slot = next_slot
	_playing_track = track_id

	var stream_obj: AudioStream = _streams[track_id]
	if stream_obj is AudioStreamOggVorbis:
		(stream_obj as AudioStreamOggVorbis).loop = true
	new_p.stream = stream_obj
	new_p.volume_db = SILENT_DB
	new_p.play()

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	var dest_db := -34.0 if _ducked else _target_vol_db
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(new_p, "volume_db", dest_db, CROSSFADE_SEC).set_trans(Tween.TRANS_SINE)
	if old_p.playing:
		_fade_tween.tween_property(old_p, "volume_db", SILENT_DB, CROSSFADE_SEC).set_trans(Tween.TRANS_SINE)
		_fade_tween.chain().tween_callback(func() -> void: old_p.stop())
