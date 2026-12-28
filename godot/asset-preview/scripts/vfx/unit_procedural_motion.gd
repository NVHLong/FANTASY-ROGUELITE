extends Node
## Preload this script and call the static API. One local driver per visual node.
const FLASH := preload("res://shaders/hit_flash_white.gdshader")
const DRIVER := &"_UnitProceduralMotion"
const RECOIL_TIME := 0.18
const SLAM_TIME := 0.32

var _rest: Vector2
var _angle: float
var _amp := 0.0
var _sway := 0.0
var _phase := 0.0
var _rate := 0.0
var _pull := 0.0
var _pull_time := 0.0
var _pull_left := 0.0
var _knock := Vector2.ZERO
var _hit_left := 0.0
var _freeze := 0.0
var _speed := 1.0
var _original: Material
var _flash: ShaderMaterial
var _shake := 0.0
var _slam_left := 0.0
var _is_wave := false
var _wave_scale: Vector2
var _wave_alpha: float


static func _driver(node: Node2D):
	var driver = node.get_node_or_null(NodePath(String(DRIVER)))
	if driver == null:
		driver = new()
		driver.name = DRIVER
		driver._rest = node.position
		driver._angle = node.rotation
		node.add_child(driver)
	driver.set_process(true)
	return driver


static func apply_idle_breathe(node: Node2D, amp_y: float, period: float, sway_rad: float, phase_offset: float) -> void:
	var d = _driver(node)
	d._amp = amp_y
	d._sway = sway_rad
	d._rate = TAU / maxf(period, 0.01)
	d._phase = phase_offset
	d._pose(node)


static func play_windup_pullback(node: Node2D, offset_x: float, duration: float) -> void:
	var d = _driver(node)
	d._pull = offset_x
	d._pull_time = maxf(0.001, duration)
	d._pull_left = d._pull_time


static func play_hit_react(node: Node2D, knock_dir: Vector2, flash_material: ShaderMaterial, hitstop_ms: float) -> void:
	var d = _driver(node)
	d._restore_hit(node)
	d._pull_left = 0.0
	d._original = node.material
	if flash_material != null and flash_material.shader != null:
		d._flash = flash_material.duplicate()
	else:
		d._flash = ShaderMaterial.new()
		d._flash.shader = FLASH
	node.material = d._flash
	d._flash.set_shader_parameter("flash_amount", 1.0)
	d._freeze = maxf(0.0, hitstop_ms * 0.001)
	d._hit_left = RECOIL_TIME
	d._knock = knock_dir.normalized() * 16.0
	if node is AnimatedSprite2D:
		d._speed = node.speed_scale
		if d._freeze > 0.0:
			node.speed_scale = 0.0


static func play_boss_slam_juice(camera: Camera2D, origin_pos: Vector2, shockwave_node: Node2D, shake_strength: float) -> void:
	if is_instance_valid(camera):
		var d = _driver(camera)
		if d._slam_left <= 0.0:
			d._rest = camera.offset
		d._shake = maxf(shake_strength, 0.0)
		d._slam_left = SLAM_TIME
		camera.offset = d._rest + Vector2.DOWN * d._shake
	if is_instance_valid(shockwave_node):
		var wave = _driver(shockwave_node)
		if wave._slam_left <= 0.0:
			wave._is_wave = true
			wave._wave_scale = shockwave_node.scale
			wave._wave_alpha = shockwave_node.modulate.a
		wave._slam_left = SLAM_TIME
		shockwave_node.global_position = origin_pos
		shockwave_node.scale = wave._wave_scale * 0.2
		shockwave_node.modulate.a = wave._wave_alpha
		shockwave_node.show()


static func stop(node: Node2D) -> void:
	var d = node.get_node_or_null(NodePath(String(DRIVER)))
	if d != null:
		node.remove_child(d)
		d.free()


func _restore_hit(node: Node2D) -> void:
	if _flash == null:
		return
	if node is AnimatedSprite2D and _freeze > 0.0:
		node.speed_scale = _speed
	if node.material == _flash:
		node.material = _original
	_flash = null
	_original = null
	_freeze = 0.0
	_hit_left = 0.0


func _pose(node: Node2D) -> void:
	var delta_pos := Vector2(0.0, -_amp * sin(_phase))
	if _pull_left > 0.0:
		delta_pos.x += _pull * sin(PI * _pull_left / _pull_time)
	if _hit_left > 0.0:
		var t := 1.0 - _hit_left / RECOIL_TIME
		delta_pos += _knock * (1.0 - absf(t - 0.25) / (0.25 if t < 0.25 else 0.75))
	node.position = _rest + delta_pos.round()
	node.rotation = _angle + _sway * sin(_phase)


func _process(delta: float) -> void:
	var node := get_parent() as Node2D
	if _slam_left > 0.0:
		_slam_left = maxf(0.0, _slam_left - delta)
		var f := _slam_left / SLAM_TIME
		if node is Camera2D:
			node.offset = _rest + (Vector2(sin(37*f), cos(48*f)) * _shake * f*f).round()
		elif f > 0.0:
			node.scale = _wave_scale * (1.65 - 1.45*f*f)
			node.modulate.a = _wave_alpha * f
		else:
			_end_wave(node)
		set_process(f > 0.0)
		return
	if _freeze > 0.0:
		var held := minf(delta, _freeze)
		_freeze -= held
		delta -= held
		if _freeze > 0.0:
			return
		if node is AnimatedSprite2D:
			node.speed_scale = _speed
	_phase = fmod(_phase + delta * _rate, TAU)
	_pull_left = maxf(0.0, _pull_left - delta)
	if _flash != null:
		_hit_left = maxf(0.0, _hit_left - delta)
		_flash.set_shader_parameter("flash_amount", maxf(0.0, 1.0 - (RECOIL_TIME-_hit_left)/0.085))
		if _hit_left == 0.0:
			_restore_hit(node)
	_pose(node)
	set_process(_amp != 0.0 or _sway != 0.0 or _pull_left > 0.0 or _hit_left > 0.0)


func _end_wave(node: Node2D) -> void:
	node.hide()
	node.scale = _wave_scale
	node.modulate.a = _wave_alpha


func _exit_tree() -> void:
	var node := get_parent() as Node2D
	if node is Camera2D:
		node.offset = _rest
	elif _is_wave:
		_end_wave(node)
	else:
		_restore_hit(node)
		node.position = _rest
		node.rotation = _angle
	_pull_left = 0.0
	_slam_left = 0.0
	set_process(false)

