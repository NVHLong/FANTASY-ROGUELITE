extends Node2D

var clock := 0.0
var anchors := [Vector2(222,765), Vector2(920,800), Vector2(138,900), Vector2(810,954)]
var tint := Color.WHITE
var tip := Vector2(520,1270)


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	if name == "Insects":
		draw_insects()
		return
	# Concentric low-opacity discs give each wisp a soft radial falloff.
	for i in 11:
		var dx := (i-5)*46.0
		var p := tip + Vector2(dx+sin(clock*.24+i)*17,
			-absf(dx)*.34 + 7 + 15*cos(clock*.38+i*4.))
		var radius := 60.+18.*cos(i*2.)
		for layer in 16:
			draw_circle(p,radius*(1.-layer/17.),Color(tint,.010))
	for i in 3:
		var p := tip + Vector2((i-1)*77+11,34+sin(clock+i*3.)*7-abs(i-1)*12)
		var r := 10.-2.*i
		draw_circle(p,r,Color("#60504c"))
		draw_circle(p+Vector2(-1,-3),r*.76,Color("#b29c7b"))


func draw_insects() -> void:
	for i in 8:
		var phase := clock*.74+i*2.4
		var p: Vector2 = anchors[i%4]+Vector2(40*cos(phase),23*sin(1.72*phase))
		var wing := absf(sin(phase*13.0))
		if i%3==0:
			p.y += fmod(clock*19+i*11,100)-60
			draw_set_transform(p,phase,Vector2(1,.53))
			draw_circle(Vector2.ZERO,6,Color("#bc8035"))
			draw_set_transform(Vector2.ZERO)
		elif i%3==1:
			for side in [-1,1]:
				draw_circle(p+Vector2(side*5*wing,-3),4*wing+2,Color("#ffab4a"))
			draw_rect(Rect2(p-Vector2(1,4),Vector2(3,8)),Color("#52362d"))
		else:
			draw_circle(p-Vector2(0,5),3*wing+1,Color("#dbefff"))
			draw_rect(Rect2(p,Vector2(8,5)),Color("#593722"))
			draw_rect(Rect2(p+Vector2(2,0),Vector2(4,5)),Color("#ffcf43"))
