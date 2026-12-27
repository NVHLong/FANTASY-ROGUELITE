extends Node2D

# Preview-only pixel glyphs. Each row spans one square texel.
const SWORD := [
	"............####",
	"...........#yyy#",
	"..........#ywwy#",
	".........#ywwwy#",
	"........#ywwwy#.",
	".......#ywwwy#..",
	"......#ywwwy#...",
	"..##.#ywwwy#....",
	".#yy#ywwwy#.....",
	"..#oyywwy#......",
	"...#oyyy#.......",
	"...#royy#.......",
	"..#rr##oy#......",
	".#rr#..##.......",
	"#yo#............",
	".##............."]
const SHIELD := [
	"......####......",
	"....##yyyy##....",
	"..##yywwwwyy##..",
	".#yywwyyyywwyy#.",
	".#ywygggrrrryy#.",
	".#yyggggrrrroy#.",
	".#yyggggrrrroy#.",
	".#yyggggrrrroy#.",
	".#oyggggrrrroy#.",
	"..#yggggrrroy#..",
	"..#oygggrrroy#..",
	"...#oyggrroy#...",
	"....#oygroy#....",
	".....#oyoy#.....",
	"......#oo#......",
	".......##......."]
const PALETTE := {"#":Color("#37181a"),"y":Color("#ffd779"),"o":Color("#b76528"),
	"g":Color("#ffa938"),"w":Color("#fffbe0"),"r":Color("#c43f26")}

func _draw() -> void:
	var rows := SHIELD if get_parent().get_parent().name == "Mob3" else SWORD
	for y in rows.size():
		for x in rows[y].length():
			var c: String = rows[y][x]
			if PALETTE.has(c):
				draw_rect(Rect2((x-8)*3,(y-8)*3,3,3),PALETTE[c])

