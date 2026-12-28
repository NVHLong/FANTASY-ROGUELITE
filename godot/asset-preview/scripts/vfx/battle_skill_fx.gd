extends Node2D
## One transient canvas item per cast. Coordinates are local to the stage FX layer.
const GOLD := Color("#ffb641")
const IVORY := Color("#fff6cd")
const ICE := Color("#64dafe")
const JADE := Color("#64ecab")
const INK := Color("#384460")
var kind: String
var source: Vector2
var targets: PackedVector2Array
var pulse: Callable
var travel: float
var age := 0.0
var tail := 0.27

static func launch(layer: Node, style: String, start: Vector2, ends: PackedVector2Array, seconds: float, callback := Callable()) -> Node2D:
	var fx := new()
	fx.kind = style
	fx.source = start
	fx.targets = ends
	fx.travel = seconds
	fx.pulse = callback
	if style == "slam":
		fx.tail = 0.43
	fx.set_meta("battle_skill", true)
	layer.add_child(fx)
	return fx

static func clear_all(layer: Node) -> void:
	for child in layer.get_children():
		if child.has_meta("battle_skill"):
			child.set_process(false)
			child.hide()
			child.queue_free()

static func spawn_cael_arrow(layer: Node, start: Vector2, end: Vector2, impact := Callable()) -> Node2D:
	return launch(layer, "ice", start, [end], 0.18, impact)

static func spawn_veyra_lantern_cast(layer: Node, start: Vector2, allies: PackedVector2Array, callback := Callable()) -> Node2D:
	return launch(layer, "lantern", start, allies, 0.21, callback)

static func spawn_boss_slam(layer: Node, pos: Vector2, callback := Callable()) -> Node2D:
	return launch(layer, "slam", pos, [pos], 0.0, callback)

func _process(delta: float) -> void:
	age += delta
	if age >= travel and pulse.is_valid():
		var cb := pulse
		pulse = Callable()
		cb.call()
	if age >= travel + tail:
		queue_free()
	else:
		queue_redraw()

func _stroke(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(a.snapped(Vector2(2,2)), b.snapped(Vector2(2,2)), color, maxf(width, 1.0))

func _star(p: Vector2, radius: float, tint: Color) -> void:
	if radius < 2.0:
		return
	var x := Vector2.RIGHT * radius * 0.72
	var y := Vector2.DOWN * radius
	_stroke(p-x, p+x, tint, radius*0.28)
	_stroke(p-y, p+y, tint, radius*0.28)
	_stroke(p-y*0.55, p+y*0.55, IVORY, radius*0.46)

func _ring(p: Vector2, r: float, aspect: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 65:
		pts.append((p + Vector2.from_angle(TAU*i/64.0)*Vector2(r,r*aspect)).round())
	draw_polyline(pts, color, width)

func _burst(p: Vector2, t: float, color: Color) -> void:
	_star(p, 49*(1-t)*(1-t), color)
	for i in 11:
		var v := Vector2.from_angle(i*2.4) * (66 + i%4*16)
		var head := p + v*(0.15 + 0.85*t*(2-t))
		_stroke(head, head-v*0.36*(1-t), Color(color,1-t*t), 8*(1-t))
		if i%3 == 0:
			_star(head, 10*(1-t), IVORY)

func _cut(t: float) -> void:
	var heavy := kind == "heavy"
	var enemy := kind == "claw"
	var col := GOLD if heavy else (Color("#ff7248") if enemy else ICE.lightened(0.4))
	var radius := 153.0 if heavy else (86.0 if enemy else 116.0)
	for j in (2 if heavy or enemy else 1):
		var prev := source
		for i in 41:
			var k := i/40.0
			var angle := lerpf(-2.25,0.62,k) + t*0.45
			var v := Vector2.from_angle(angle)*Vector2(1,0.63)
			var pt := source + (v.rotated(0.59)*radius + Vector2(-45,14+j*22)) * (-1 if enemy else 1)
			var w := sin(PI*k)*(1-t*t)*(30 if heavy else 19)/(j+1)
			if i > 0:
				_stroke(prev,pt,Color(col,1-t*t),w)
				_stroke(prev,pt,Color(IVORY,1-t),w*0.48)
			prev = pt
	_burst(source,t,col)

func _flight(end: Vector2, f: float, t: float) -> void:
	var spore := kind == "spore"
	var healing := kind == "lantern"
	var beam := kind == "radiance"
	var color := JADE if spore else (GOLD if healing or beam else ICE)
	var bend := 92.0 if healing or spore else (0.0 if beam or kind == "spear" else 32.0)
	var prev := source
	var direction := (end-source).normalized()
	for i in 25:
		var q := i/24.0
		var u := maxf(0, f-(1-q)*(1.0 if beam else 0.48)*(1-t*3.0 if t < 0.333 else 0.0))
		var p := source.lerp(end,u) + Vector2.UP * bend * sin(PI*u)
		if i > 0 and p.distance_squared_to(prev)>1:
			direction = (p-prev).normalized()
			_stroke(prev,p,Color(color,q*0.44+0.22), (18 if beam else 13)*q+3)
			_stroke(prev,p,IVORY if healing or beam else Color.WHITE, 5*q)
			if i%6 == 0:
				_star(p + direction.orthogonal()*sin(i*4.0)*14, q*10,color)
		prev = p
	if age >= travel:
		_burst(end,t,color)
		if healing:
			_ring(end+Vector2.DOWN*88,54+57*t,0.32,Color(JADE,1-t),5)
	elif spore or healing or beam:
		draw_circle(prev,15,color)
		_star(prev,14 if healing else 20,IVORY)
	else:
		var side := direction.orthogonal()
		for sign_x in [-1,1]:
			var wing: Vector2 = prev-direction*39+side*sign_x*15
			_stroke(wing,prev,INK,10)
			_stroke(wing,prev,color,6)
		_stroke(prev-direction*58,prev,Color.WHITE,6)

func _slam(t: float) -> void:
	var r := 46+244*t*(2-t)
	_ring(source,r,0.42,Color("#795038",0.68*(1-t)),19)
	_ring(source,r,0.42,Color(GOLD,1-t),9)
	_ring(source,r*0.81,0.42,Color(JADE,1-t),4)
	for i in 24:
		var v := Vector2.from_angle(i*TAU/24)*Vector2(1,0.42)
		var p := source+v*r
		if i%3 == 0:
			_star(p,24*(1-t),GOLD)
		var rock := p+Vector2.UP*sin(PI*t)*(42+i%5*18)
		_stroke(rock,rock+Vector2(6,6),Color("#644638",1-t),13)
		_stroke(rock,rock+Vector2(5,0),Color("#ead19d",1-t),6)

func _draw() -> void:
	var f := minf(1, age/maxf(0.001,travel))
	var t := clampf((age-travel)/tail,0,1)
	match kind:
		"heavy","slash","claw":
			_cut(t)
		"slam":
			_slam(t)
		"quake":
			for i in 8:
				var progress := i/8.0
				if progress > f:
					break
				var p := source.lerp(targets[0],progress)
				var size := 18.0 + i*3.0
				var alpha := (1.0-t)*(0.4+progress*0.55)
				_stroke(p+Vector2(-size,-size*0.45),p,Color(GOLD,alpha),6)
				_stroke(p+Vector2(size,-size*0.45),p,Color(IVORY,alpha),5)
				var rock := p + Vector2(18 if i%2 else -18,-48*sin((f-progress+t)*PI))
				_stroke(rock,rock+Vector2(5,4),Color("#795038",alpha),10)
		"impact":
			_burst(source,t,GOLD)
		_:
			if kind == "lantern":
				_ring(source,32+25*f,1,Color(GOLD,1-t),4)
				_star(source,(1-t)*27,GOLD)
			for end in targets:
				_flight(end,f,t)
