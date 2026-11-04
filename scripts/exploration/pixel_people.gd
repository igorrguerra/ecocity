class_name PixelPeople
extends RefCounted
## Personagens originais desenhados em pixels pelo Godot, sem sprites de terceiros.
const FRONT := [
	"     oooooo     ",
	"    oaaaaaao    ",
	"   oaaaaaaaao   ",
	"   oaaaaaaaao   ",
	"  oaaaaaaaaaao  ",
	"   ohssssssho   ",
	"   ohsossosh o  ",
	"    osssssso    ",
	"     osssso     ",
	"    obvvvvoo    ",
	"   osvkvkvvso   ",
	"   osvkvkvvso   ",
	"   osvkvkvvso   ",
	"    ovvvvvo     ",
	"    ovvvvvo     ",
	"    opppppo     ",
	"    oppoppo     ",
	"    oppoppo     ",
	"    obb obbo    ",
	"    ooo ooo     ",
]
const BACK := [
	"     oooooo     ",
	"    oaaaaaao    ",
	"   oaaaaaaaao   ",
	"   oaaaaaaaao   ",
	"   oaaaaaaaao   ",
	"   ohhhhhhho    ",
	"   ohhhhhhho    ",
	"    ohhhhho     ",
	"     ovvvo      ",
	"    ovvvvvo     ",
	"   osvbbvvso    ",
	"   osvbbbbso    ",
	"   osvbbbbso    ",
	"    ovbbbvo     ",
	"    ovvvvvo     ",
	"    opppppo     ",
	"    oppoppo     ",
	"    oppoppo     ",
	"    obb obbo    ",
	"    ooo ooo     ",
]
const SIDE := [
	"     ooooo      ",
	"    oaaaaao     ",
	"   oaaaaaao     ",
	"   oaaaaaaao    ",
	"   oaaaaaaaao   ",
	"   ohsssssso    ",
	"   ohssosso     ",
	"    ossssso     ",
	"     ossso      ",
	"    obvvvo      ",
	"   obbvvvso     ",
	"   obbvvvso     ",
	"   obbvvvso     ",
	"    ovvvvo      ",
	"    ovvvvo      ",
	"    oppppo      ",
	"    oppppo      ",
	"    oppppo      ",
	"    obbbbo      ",
	"    oooooo      ",
]
static func draw(canvas: CanvasItem, foot: Vector2, direction: Vector2, frame: int, lia: bool = false) -> void:
	var palette := {"o": Color("2c403b"), "a": Color("e4bd57") if lia else Color("c16650"), "h": Color("473d36"), "s": Color("dbab7a"), "v": Color("6e9952") if lia else Color("6b9eae"), "k": Color("dbe0b1"), "p": Color("43576b"), "b": Color("b28b52")}
	canvas.draw_rect(Rect2(foot + Vector2(-13, -1), Vector2(28, 8)), Color(0.11, 0.25, 0.18, 0.22))
	var sprite: Array = BACK if direction.y < 0 else SIDE if direction.x != 0 else FRONT
	var bob := -2 if frame % 2 == 1 else 0
	for y in sprite.size():
		for x in sprite[y].length():
			var symbol: String = sprite[y][x]
			if palette.has(symbol):
				var px: int = 15 - x if direction.x < 0 else x
				var offset := 0
				if y >= 16 and frame % 2 == 1:
					offset = 2 if x < 8 else -2
				canvas.draw_rect(Rect2(foot + Vector2((px - 8) * 2, (y - 19) * 2 + bob + offset), Vector2(2, 2)), palette[symbol])
	if lia:
		canvas.draw_rect(Rect2(foot + Vector2(8, -17 + bob), Vector2(9, 12)), Color("3d5560"))
		canvas.draw_rect(Rect2(foot + Vector2(10, -15 + bob), Vector2(5, 6)), Color("a6d0c2"))
