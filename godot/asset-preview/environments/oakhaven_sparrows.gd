extends Node2D
## Ambient flying sparrows gliding smoothly across the sunlit sky of Map 1 (Oakhaven Village).
## Reuses existing sparrow_flap_a.png & sparrow_flap_b.png with TEXTURE_FILTER_NEAREST.

const FLAP_A := preload("res://assets/env/sparrow_flap_a.png")
const FLAP_B := preload("res://assets/env/sparrow_flap_b.png")

var _birds: Array[Dictionary] = []
var _clock := 0.0


func _ready() -> void:
	name = "OakhavenSparrows"
	z_index = -4 # Above sky & village rooftops, never overlapping top HUD or units
	# Two staggered sparrows gliding lazily across the bright upper village sky
	var specs := [
		{"x": 280.0, "base_y": 248.0, "speed": 108.0, "dir": 1.0,  "amp": 24.0, "scale": 0.30, "phase": 0.0},
		{"x": 760.0, "base_y": 172.0, "speed": 88.0,  "dir": -1.0, "amp": 18.0, "scale": 0.22, "phase": 2.4},
	]
	for s in specs:
		var sp := Sprite2D.new()
		sp.texture = FLAP_A
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sc: float = float(s["scale"])
		sp.scale = Vector2(sc, sc)
		sp.flip_h = float(s["dir"]) < 0.0
		sp.position = Vector2(float(s["x"]), float(s["base_y"]))
		add_child(sp)
		_birds.append({
			"node": sp,
			"x": float(s["x"]),
			"base_y": float(s["base_y"]),
			"speed": float(s["speed"]),
			"dir": float(s["dir"]),
			"amp": float(s["amp"]),
			"phase": float(s["phase"]),
			"flap_rate": 10.5 if sc > 0.25 else 12.0,
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	for b in _birds:
		var sp := b["node"] as Sprite2D
		var dir: float = float(b["dir"])
		var x: float = float(b["x"]) + dir * float(b["speed"]) * delta
		# Wrap cleanly with generous off-screen pause margin so sparrows feel organic, not robotic
		if dir > 0.0 and x > 1320.0:
			x = -260.0
			b["base_y"] = 185.0 + fmod(_clock * 37.0, 150.0)
		elif dir < 0.0 and x < -260.0:
			x = 1340.0
			b["base_y"] = 150.0 + fmod(_clock * 43.0, 140.0)
		b["x"] = x
		var ph: float = float(b["phase"])
		var y: float = float(b["base_y"]) + sin(_clock * 2.2 + ph) * float(b["amp"])
		sp.position = Vector2(x, y)
		sp.rotation = cos(_clock * 2.2 + ph) * 0.08 * dir
		sp.texture = FLAP_A if (int((_clock + ph) * float(b["flap_rate"])) % 2 == 0) else FLAP_B
