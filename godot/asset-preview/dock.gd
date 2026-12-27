extends Control

const GOLD := Color("#cca466")
const LIT := Color("#f7db97")
const DARK := Color("#080f1d")
const COPPER := Color("#81562f")

func line(a: Vector2, b: Vector2, c := GOLD, w := 2.0) -> void:
	draw_line(a,b,c,w,true)


func diamond(p: Vector2, radius: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*radius,p+Vector2.RIGHT*radius,
		p+Vector2.DOWN*radius,p+Vector2.LEFT*radius]), c)


func badge(p: Vector2, mana: bool) -> void:
	var jewel := Color("#167a94") if mana else Color("#933e40")
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		diamond(p+d*65,10,GOLD)
		diamond(p+d*65,6,COPPER)
	for ring in [[74,DARK],[70,GOLD],[66,COPPER],[60,LIT],[57,DARK],[53,jewel.darkened(.45)],[49,jewel]]:
		draw_circle(p,ring[0],ring[1],true,-1,true)
	if mana:
		for i in 4:
			var q := p+Vector2.from_angle(PI*.25+i*PI*.5)*69
			draw_circle(q,9,COPPER)
			draw_circle(q,5,LIT)
		diamond(p,44,Color("#103955"))
		draw_set_transform(p)
		facet([0,-49,29,-21,29,21,0,49,-29,21,-29,-21],Color("#a5fafa"))
		facet([0,-43,23,-18,0,37,-23,19,-23,-18],Color("#17bada"))
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-32),p+Vector2(18,1),p+Vector2(0,32)]),Color("#1997cd"))
		diamond(p+Vector2(-8,-8),10,Color.WHITE)
	else:
		for dir in [-1,1]:
			var q := p+Vector2(0,27*dir)
			line(q-Vector2(22,0),q+Vector2(22,0),LIT,5)
			line(q-Vector2(17,0),p,LIT,4)
			line(q+Vector2(17,0),p,LIT,4)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-11,21),p+Vector2(11,21),p+Vector2(0,9)]),LIT)


@onready var row: Control = $"../CardRowAnchor"
const GAP := 20.0
const CARD_COLORS := ["#334f69","#795136","#604555","#31605d"]


func rounded(box: Rect2, radius: int, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,box)


func card(index: int) -> void:
	var width := (row.size.x-3*GAP)/4
	var box := Rect2(row.position+Vector2(index*(width+GAP),0),Vector2(width,row.size.y))
	var p := box.get_center()
	var c := Color(CARD_COLORS[index])
	for i in range(12,0,-1):
		rounded(Rect2(box.position+Vector2(0,10),box.size).grow(i),12+i,Color(0,0,0,.065))
	rounded(box,12,DARK)
	var trim: Color = [Color("#abc5de"),Color("#ffcc64"),GOLD,Color("#76bd92")][index]
	rounded(box.grow(-3),10,trim)
	rounded(box.grow(-6),8,c.darkened(.64))
	rounded(box.grow(-10),6,c)
	line(p+Vector2(-89,-119),p+Vector2(89,-119),trim.lightened(.53),3)
	var shade := Color(DARK,.48)
	draw_polygon(PackedVector2Array([p+Vector2(-97,-114),p+Vector2(97,-114),
		p+Vector2(97,114),p+Vector2(-97,114)]),PackedColorArray([Color(DARK,0),Color(DARK,0),shade,shade]))
	for dx in [-1,1]:
		for dy in [-1,1]:
			var q := p+Vector2(dx*95,dy*113)
			var v := Vector2(dx*25,0)
			var w := Vector2(0,dy*25)
			draw_colored_polygon(PackedVector2Array([q,q-v,q-w]),COPPER)
			line(q-v,q-w,LIT)
			diamond(q-(v+w)*.22,4,LIT)
	symbol(index,p)


# Temporary symbols drawn only by the showcase. No combat card resources.
func facet(coords: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(pts,color)


func glint(p: Vector2, r: float) -> void:
	draw_set_transform(p)
	facet([0,-r,r*.18,-r*.2,r*.75,0,r*.18,r*.2,0,r,-r*.18,r*.2,-r*.75,0,-r*.18,-r*.2],Color("#fffadc"))
	draw_set_transform(Vector2.ZERO)


func sword(p: Vector2, fire: bool) -> void:
	var edge := Color("#ffc137") if fire else Color("#99ddff")
	var core := Color("#fff6a7") if fire else Color("#f1ffff")
	var ink := Color("#452316") if fire else Color("#0e182a")
	draw_set_transform(p,.73)
	line(Vector2(0,42),Vector2(0,103),ink,20)
	line(Vector2(0,44),Vector2(0,103),Color("#904832"),11)
	for i in 5:
		line(Vector2(-5,61+i*8),Vector2(5,56+i*8),Color("#f3a861"),3)
	diamond(Vector2(0,103),16,ink)
	diamond(Vector2(0,103),11,GOLD)
	diamond(Vector2(0,102),6,edge)
	facet([-19,49,-25,-77,0,-119,25,-77,19,49],ink)
	facet([-14,47,-20,-75,0,-111,20,-75,14,47],edge)
	facet([-14,47,-20,-75,0,-111,0,47],core)
	facet([0,-96,13,-72,10,36,0,46],Color("#ec8b25") if fire else Color("#4878aa"))
	facet([-3,34,0,-106,4,34],Color.WHITE)
	for s in [-1,1]:
		facet([0,39,42*s,26,55*s,32,54*s,45,8*s,60,0,68],ink)
		facet([0,44,42*s,31,50*s,35,48*s,42,0,56],GOLD)
		line(Vector2(0,45),Vector2(s*43,32),LIT,4)
	diamond(Vector2(0,48),19,ink)
	diamond(Vector2(0,48),15,GOLD)
	diamond(Vector2(0,48),10,Color("#ec5920") if fire else Color("#277fbe"))
	diamond(Vector2(-2,45),5,core)
	draw_set_transform(Vector2.ZERO)


func buckler(p: Vector2) -> void:
	draw_set_transform(p,.33)
	for ring in [[87,DARK],[83,GOLD],[80,COPPER],[75,Color("#ac926f")],[67,DARK],[63,Color("#673820")]]:
		draw_circle(Vector2.ZERO,ring[0],ring[1])
	for i in range(-2,3):
		var x := i*22
		var h := sqrt(3900.-x*x)
		line(Vector2(x,-h+6),Vector2(x,h-6),Color("#985329").lightened(.06*(i+2)),19)
		line(Vector2(x-6,-h+8),Vector2(x-6,h-9),Color("#efb66c"),2)
	for i in 12:
		var pt := Vector2.from_angle(i*TAU/12)*73
		draw_circle(pt,5,DARK)
		draw_circle(pt-Vector2.ONE,3,LIT)
	for ring in [[34,DARK],[29,GOLD],[26,COPPER],[22,Color("#cc8d47")]]:
		draw_circle(Vector2.ZERO,ring[0],ring[1])
	draw_circle(Vector2(-5,-6),15,GOLD)
	draw_circle(Vector2(-9,-11),8,LIT)
	draw_arc(Vector2.ZERO,81,PI,1.66*PI,32,LIT,4,true)
	draw_set_transform(Vector2.ZERO)


func tonic(p: Vector2) -> void:
	draw_set_transform(p+Vector2(-5,18),.38)
	var ink := Color("#0b2431")
	var glass := Color("#b4eee2")
	facet([-22,-73,-24,-106,24,-106,22,-73],ink)
	facet([-16,-73,-18,-101,18,-101,16,-73],Color("#cc8046"))
	line(Vector2(-16,-97),Vector2(16,-97),LIT,5)
	for ring in [[70,ink],[64,glass],[59,Color("#286267")]]:
		draw_circle(Vector2.ZERO,ring[0],ring[1])
	facet([-24,-48,-24,-77,24,-77,24,-48],glass)
	facet([-16,-42,-16,-76,16,-76,16,-42],Color("#467c81"))
	line(Vector2(-28,-78),Vector2(28,-78),ink,18)
	line(Vector2(-24,-78),Vector2(24,-78),glass,9)
	draw_set_transform(p+Vector2(-5,18))
	for y in range(-14,56):
		var w := sqrt(56*56-y*y)
		draw_rect(Rect2(-w,y,2*w,1),Color("#b3ff53").lerp(Color("#08613e"),(y+14.)/70.))
	line(Vector2(-53,-13),Vector2(53,-13),Color("#edff92"),5)
	for dot in [Vector2(-30,8),Vector2(13,26),Vector2(-15,-24),Vector2(20,-31)]:
		draw_circle(dot,4,Color("#d1ffaf"))
	draw_arc(Vector2.ZERO,56,3.38,4.17,18,Color.WHITE,9,true)
	draw_arc(Vector2.ZERO,53,.47,1.89,18,Color("#60dc97"),5,true)
	draw_set_transform(Vector2.ZERO)
	glint(p+Vector2(49,-17),21)


func symbol(index: int, p: Vector2) -> void:
	var tint: Color = [Color("#499df4"),Color("#ffad21"),Color("#d49349"),Color("#47bc81")][index]
	for i in 20:
		draw_circle(p,95-i*4,Color(tint,.06))
	if index == 1:
		draw_set_transform(p)
		for i in 22:
			var d := Vector2.from_angle(i*TAU/22)
			var point := d*minf(90./maxf(.1,absf(d.x)),108./maxf(.1,absf(d.y)))
			draw_colored_polygon(PackedVector2Array([d.orthogonal()*9,point,-d.orthogonal()*9]),Color(LIT,.6 if i%2 else .26))
		draw_set_transform(Vector2.ZERO)
	elif index == 0:
		for i in 3:
			draw_arc(p+Vector2(-22,5),69+i*10,3.45,5.52,36,Color("#99eaff",.8-i*.2),9-i*3,true)
	if index < 2:
		sword(p,index==1)
	elif index == 2:
		buckler(p)
	else:
		tonic(p)
	glint(p+Vector2(-57,-68),11)
	glint(p+Vector2(61,65),8)


func _draw() -> void:
	for dir in [-1,1]:
		var bottom := Vector2(540+dir*518,1898)
		var inward := Vector2(-dir,0)
		var up := Vector2.UP
		var brass := Color(GOLD,.78)
		line(bottom,bottom+up*326,brass,1.6)
		line(bottom,bottom+inward*144,brass,1.6)
		for axis in [inward,up]:
			var other := up if axis==inward else inward
			diamond(bottom+axis*70,5,GOLD)
			line(bottom+axis*15+other*12,bottom+axis*59+other*12,brass,1.4)
			draw_arc(bottom+axis*44+other*23,11,0,TAU,28,brass,1.5,true)
		diamond(bottom+(up+inward)*18,7,GOLD)
		diamond(bottom+up*326,6,GOLD)
	# Procedural placeholder badges & cards replaced by live Direction-A CombatCard / Mana / EndTurn nodes under HUD/Dock.
