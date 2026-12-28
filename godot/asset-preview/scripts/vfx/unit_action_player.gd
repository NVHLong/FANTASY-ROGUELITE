extends Node

const UNIT_MOTION := preload("res://scripts/vfx/unit_procedural_motion.gd")
const KO_SHADER := preload("res://shaders/ko_fade_desat.gdshader")
const DRIVER := ^"_UnitActionPlayer"

var sprite: Sprite2D
var original := {}
var config: Dictionary
var impact: Callable
var done: Callable
var ko := false
var keep := true
var elapsed := 0.0
var duration := 0.0
var destination: Vector2
var index := 0


static func _vec(value: Variant) -> Vector2:
	if value is Array:
		return Vector2(value[0], value[1])
	if value is Vector2:
		return value
	return Vector2.ONE * float(value)


static func _apply(unit: Sprite2D, cfg: Dictionary) -> void:
	unit.frame = 0
	unit.region_enabled = cfg.get("region_enabled", false)
	unit.texture = cfg.get("texture", unit.texture)
	unit.hframes = int(cfg.get("hframes", 1))
	unit.vframes = int(cfg.get("vframes", 1))
	unit.frame = int(cfg.get("frame", 0))
	unit.offset = _vec(cfg.get("offset", unit.offset))
	unit.scale = _vec(cfg.get("scale", unit.scale))
	unit.material = cfg.get("material", unit.material)


static func _idle(unit: Sprite2D, cfg: Dictionary, phase: float) -> void:
	UNIT_MOTION.apply_idle_breathe(unit, cfg.get("amp_y", 1.5), cfg.get("period", 2.0),
		cfg.get("sway_rad", 0.012), phase)


static func _reset(unit: Sprite2D) -> void:
	UNIT_MOTION.stop(unit)
	var old = unit.get_node_or_null(DRIVER)
	if old != null:
		unit.remove_child(old)
		_apply(unit, old.original)
		unit.position = old.original.position
		unit.visible = old.original.visible
		old.queue_free()


static func _start(unit: Sprite2D, cfg: Dictionary, dying: bool, callback: Callable):
	if unit.get_meta("is_ko", false):
		return null
	var data := cfg.duplicate()
	if data.get("texture") is String and ResourceLoader.exists(data.texture):
		data.texture = load(data.texture)
	var cols := int(data.get("hframes", 4))
	var rows := int(data.get("vframes", 1))
	if not data.get("texture") is Texture2D or cols < 1 or rows < 1 or (dying and cols * rows != 4):
		push_error("Expected a prepared texture and valid frame grid (four frames for KO)")
		return null
	data.hframes = cols
	data.vframes = rows
	data.frame = 0
	_reset(unit)
	var d = new()
	d.name = String(DRIVER)
	d.sprite = unit
	d.config = data
	d.done = callback
	d.ko = dying
	d.original = {"texture": unit.texture, "frame": unit.frame, "hframes": unit.hframes,
		"vframes": unit.vframes, "offset": unit.offset, "scale": unit.scale,
		"material": unit.material, "position": unit.position, "visible": unit.visible,
		"region_enabled": unit.region_enabled}
	d.destination = unit.position
	if dying:
		unit.set_meta("is_ko", true)
		unit.material = null
	_apply(unit, data)
	unit.add_child(d)
	return d


static func play_strip_action(unit: Sprite2D, cfg: Dictionary, target_pos_cb: Callable,
		on_impact: Callable, on_done: Callable) -> void:
	var d = _start(unit, cfg, false, on_done)
	if d == null:
		return
	d.impact = on_impact
	if target_pos_cb.is_valid():
		var target: Vector2 = target_pos_cb.call()
		var distance := maxf(0.0, unit.global_position.distance_to(target) - float(cfg.get("reach_px", 0)))
		var end := unit.global_position.move_toward(target, minf(distance, cfg.get("dash_px", distance)))
		d.destination = end
		if unit.get_parent() is Node2D and not unit.top_level:
			d.destination = unit.get_parent().to_local(end)
	d._enter_frame()


static func play_ko_sequence(unit: Sprite2D, ko_cfg: Dictionary, keep_corpse := true,
		on_done: Callable = Callable()) -> void:
	var d = _start(unit, ko_cfg, true, on_done)
	if d != null:
		d.keep = keep_corpse
		d._enter_frame()


static func revive_unit(unit: Sprite2D, idle_cfg: Dictionary, phase_offset: float) -> void:
	_reset(unit)
	unit.remove_meta("is_ko")
	if idle_cfg.has("texture"):
		var data := idle_cfg.duplicate()
		if data.texture is String:
			data.texture = load(data.texture)
		_apply(unit, data)
	_idle(unit, idle_cfg, phase_offset)


func _enter_frame() -> void:
	sprite.frame = index
	elapsed = 0.0
	var times: Array = config.get("durations_ms", [])
	duration = float(times[index]) if index < times.size() else 1000.0 / maxf(0.01, config.get("fps", 10))
	if not ko and index == int(config.get("impact_frame", 1)):
		sprite.position = destination
		duration += maxf(0.0, config.get("hitstop_ms", 0))
		if impact.is_valid():
			impact.call()


func _process(delta: float) -> void:
	elapsed += delta * 1000.0
	var count := sprite.hframes * sprite.vframes
	var hit := int(config.get("impact_frame", 1))
	var t := minf(1.0, elapsed / maxf(duration, 0.001))
	if not ko:
		if index == hit - 1:
			sprite.position = original.position.lerp(destination, t)
		elif index == count - 1 and index > hit:
			sprite.position = destination.lerp(original.position, t)
	if elapsed < duration:
		return
	if index + 1 < count:
		index += 1
		_enter_frame()
		return
	set_process(false)
	var callback := done
	done = Callable()
	if ko:
		sprite.visible = keep
		if keep and config.get("ko_fade", false):
			var mat := ShaderMaterial.new()
			mat.shader = KO_SHADER
			for key in ["desat_amount", "fade_alpha", "flash_amount"]:
				if config.has(key):
					mat.set_shader_parameter(key, clampf(config[key], 0, 1))
			sprite.material = mat
	else:
		_reset(sprite)
		if not sprite.get_meta("is_ko", false):
			var idle: Dictionary = config.get("idle", {})
			_idle(sprite, idle, idle.get("phase_offset", 0.0))
	if callback.is_valid():
		callback.call()
