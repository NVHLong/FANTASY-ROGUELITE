extends Control

const GOLD := Color("#cca466")


func _draw() -> void:
	# Match ShowcaseStage dock.gd antique-brass hairline corner trim cleanly
	for dir in [-1, 1]:
		var bottom := Vector2(540 + dir * 518, 1898)
		var inward := Vector2(-dir, 0)
		var up := Vector2.UP
		var brass := Color(GOLD, 0.78)
		draw_line(bottom, bottom + up * 326, brass, 1.8, true)
		draw_line(bottom, bottom + inward * 144, brass, 1.8, true)
		for axis in [inward, up]:
			var other := up if axis == inward else inward
			_diamond(bottom + axis * 70, 5.0, GOLD)
			draw_line(bottom + axis * 15 + other * 12, bottom + axis * 59 + other * 12, brass, 1.4, true)
			draw_arc(bottom + axis * 44 + other * 23, 11.0, 0.0, TAU, 24, brass, 1.5, true)
		_diamond(bottom + (up + inward) * 18, 7.0, GOLD)
		_diamond(bottom + up * 326, 6.0, GOLD)


func _diamond(p: Vector2, r: float, c: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array([p + Vector2.UP * r, p + Vector2.RIGHT * r, p + Vector2.DOWN * r, p + Vector2.LEFT * r]),
		c,
	)
