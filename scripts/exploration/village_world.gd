class_name VillageWorld
extends Node2D
## Vila original em pixel art. A geometria desenhada também define as colisões.
const WORLD := Rect2(0, 0, 1600, 1088)
const RIVER := Rect2(992, 0, 96, 1088)
const BRIDGE := Rect2(976, 512, 128, 64)
const HOUSES := [Rect2(160, 160, 224, 208), Rect2(640, 144, 224, 208), Rect2(128, 704, 224, 176), Rect2(1216, 288, 240, 160)]
const TREES := [Vector2(420, 176), Vector2(496, 160), Vector2(572, 192), Vector2(896, 256), Vector2(944, 352), Vector2(864, 384), Vector2(920, 432), Vector2(1120, 192), Vector2(1216, 160), Vector2(1328, 192), Vector2(1456, 160), Vector2(1152, 768), Vector2(1248, 832), Vector2(1456, 800), Vector2(1512, 736), Vector2(416, 944), Vector2(512, 992), Vector2(736, 960), Vector2(864, 960)]
const BOARD_POSITION := Vector2(900, 542)
const NURSERY_POSITION := Vector2(1256, 476)
const SIGNS := [
	{"position": Vector2(180, 386), "text": "Casa da praça"},
	{"position": Vector2(660, 370), "text": "Oficina comunitária"},
	{"position": Vector2(148, 898), "text": "Associação"},
	{"position": Vector2(1432, 470), "text": "Viveiro"},
	{"position": Vector2(520, 688), "text": "Trilha do viveiro  →"},
	{"position": Vector2(1112, 496), "text": "Viveiro  →"},
]
const BEDS := [Rect2(1168, 640, 80, 40), Rect2(1408, 576, 80, 40), Rect2(1312, 608, 80, 72)]
var props: Array[Dictionary] = []
var bridge_built := false
var planted := false

func _init() -> void:
	for tree in TREES:
		_add_tree(tree)
	for y in [48, 96]:
		for x in range(48, 1580, 64):
			if x < 960 or x > 1100:
				_add_tree(Vector2(x, y), true)
	for y in range(176, 1080, 80):
		_add_tree(Vector2(24, y), true)
		_add_tree(Vector2(1576, y), true)
	for x in range(64, 1560, 64):
		if x < 960 or x > 1100:
			_add_tree(Vector2(x, 1060), true)
	for i in SIGNS.size():
		var sign: Dictionary = SIGNS[i]
		props.append({"kind": "sign", "position": sign.position, "text": sign.text, "id": "sign:%d" % i, "sort_y": sign.position.y + 22, "solid": Rect2(sign.position + Vector2(-4, -8), Vector2(110, 30))})
	for point in [Vector2(440, 416), Vector2(584, 592)]:
		props.append({"kind": "bench", "position": point, "sort_y": point.y + 20, "solid": Rect2(point + Vector2(-2, -8), Vector2(52, 28))})
	props.append({"kind": "board", "position": BOARD_POSITION, "sort_y": BOARD_POSITION.y + 25, "solid": Rect2(BOARD_POSITION + Vector2(-24, -10), Vector2(48, 35))})
	props.append({"kind": "chest", "position": NURSERY_POSITION, "sort_y": NURSERY_POSITION.y + 6, "solid": Rect2(NURSERY_POSITION + Vector2(-18, -26), Vector2(36, 32))})
	for x in [832, 860]:
		var point := Vector2(x, 720)
		props.append({"kind": "bin", "position": point, "sort_y": point.y + 26, "solid": Rect2(point + Vector2(-2, -2), Vector2(22, 28))})

func _add_tree(base: Vector2, small: bool = false) -> void:
	var factor := 0.75 if small else 1.0
	props.append({"kind": "tree", "position": base, "small": small, "yellow": false, "sort_y": base.y, "solid": Rect2(base + Vector2(-17, -14) * factor, Vector2(34, 24) * factor)})

func depth_props() -> Array[Dictionary]:
	var result := props.duplicate()
	if planted:
		result.append({"kind": "tree", "position": Vector2(1352, 652), "small": false, "yellow": true, "sort_y": 652.0})
	return result

func can_stand(point: Vector2) -> bool:
	var body := Rect2(point + Vector2(-10, -7), Vector2(20, 14))
	if not WORLD.grow(-24).encloses(body):
		return false
	if RIVER.intersects(body) and not (bridge_built and BRIDGE.encloses(body)):
		return false
	for house in HOUSES:
		if house.intersects(body):
			return false
	for prop in props:
		if prop.solid.intersects(body):
			return false
	for bed in BEDS:
		if bed.intersects(body):
			return false
	if Rect2(1156, 920, 352, 30).intersects(body):
		return false
	if not bridge_built:
		for x in [968, 1096]:
			if Rect2(x, 514, 8, 60).intersects(body):
				return false
	return true

func _draw() -> void:
	draw_rect(WORLD, Color("8abc68"))
	for y in range(0, 1088, 32):
		for x in range(0, 1600, 32):
			var noise := (x * 13 + y * 7) % 101
			if noise < 48:
				draw_rect(Rect2(x + 8, y + 12, 4, 2), Color("7eaf5d"))
				draw_rect(Rect2(x + 20, y + 22, 2, 4), Color("9bca79"))
			if noise > 91 and x < 960:
				_flower(Vector2(x + 12, y + 14), Color("f2dc91") if noise % 2 else Color("e4a196"))
	for road in [Rect2(64, 496, 928, 80), Rect2(400, 352, 80, 512), Rect2(688, 336, 80, 528), Rect2(288, 784, 624, 64), Rect2(1088, 512, 336, 64), Rect2(1216, 448, 96, 128), Rect2(1280, 560, 96, 152)]:
		_path(road)
	for y in range(0, 1088, 32):
		draw_rect(Rect2(976, y, 16, 32), Color("b3c783"))
		draw_rect(Rect2(1088, y, 16, 32), Color("b3c783"))
	draw_rect(RIVER, Color("65a9bf"))
	for y in range(8, 1088, 32):
		draw_rect(Rect2(1000 + y % 3 * 10, y, 28, 3), Color("a1d4ce"))
		draw_rect(Rect2(1040, y + 16, 30, 2), Color("4a98b4"))
	if bridge_built:
		for x in range(976, 1104, 8):
			draw_rect(Rect2(x, 512, 6, 64), Color("a87e4e"))
			draw_rect(Rect2(x + 2, 516, 2, 56), Color("d7b777"))
		draw_rect(Rect2(976, 512, 128, 5), Color("6d583e"))
		draw_rect(Rect2(976, 571, 128, 5), Color("6d583e"))
	else:
		for x in [968, 1096]:
			draw_rect(Rect2(x, 514, 8, 60), Color("856343"))
			draw_rect(Rect2(x, 532, 8, 6), Color("ebd78c"))
	_house(HOUSES[0], Color("c77962"), "Casa da praça")
	_house(HOUSES[1], Color("6c8f97"), "Oficina comunitária")
	_house(HOUSES[2], Color("ad9662"), "Associação")
	_house(HOUSES[3], Color("6f9d67"), "Viveiro")
	for x in range(1160, 1504, 48):
		draw_rect(Rect2(x, 912, 5, 40), Color("d7bf84"))
		draw_rect(Rect2(x, 924, 48, 4), Color("d7bf84"))
		draw_rect(Rect2(x, 938, 48, 4), Color("c2a36d"))
	for bed in [Rect2(1168, 640, 80, 40), Rect2(1408, 576, 80, 40)]:
		draw_rect(bed, Color("8b7452"))
		for x in range(int(bed.position.x) + 10, int(bed.end.x) - 4, 20):
			draw_rect(Rect2(x, bed.position.y + 14, 4, 14), Color("4d8052"))
			draw_rect(Rect2(x - 5, bed.position.y + 12, 14, 4), Color("add373"))
	draw_rect(Rect2(1312, 608, 80, 72), Color("baa277"))
	draw_rect(Rect2(1318, 614, 68, 60), Color("8a6b4d"))
	if not planted:
		draw_rect(Rect2(1348, 638, 8, 20), Color("66523c"))
		draw_rect(Rect2(1338, 644, 28, 5), Color("c1b383"))

func _path(rect: Rect2) -> void:
	draw_rect(rect.grow(4), Color("a9b57a"))
	draw_rect(rect, Color("ddce99"))
	for y in range(int(rect.position.y) + 12, int(rect.end.y), 24):
		for x in range(int(rect.position.x) + 12, int(rect.end.x), 40):
			draw_rect(Rect2(x, y, 4, 2), Color("c8b883"))

func _house(rect: Rect2, roof: Color, title: String) -> void:
	draw_rect(rect.grow(6), Color(0.17, 0.28, 0.19, 0.15))
	var wall := Rect2(rect.position + Vector2(8, 80), rect.size - Vector2(16, 80))
	draw_rect(wall, Color("ece0b3"))
	draw_rect(Rect2(wall.position + Vector2(0, wall.size.y - 12), Vector2(wall.size.x, 12)), Color("a59d75"))
	for x in range(int(rect.position.x) + 28, int(rect.end.x) - 24, 52):
		draw_rect(Rect2(x, wall.position.y + 20, 28, 30), Color("6a796c"))
		draw_rect(Rect2(x + 4, wall.position.y + 24, 20, 20), Color("a8d0c6"))
		draw_rect(Rect2(x + 13, wall.position.y + 24, 3, 20), Color("e5d8b1"))
	var door := Rect2(rect.position + Vector2(rect.size.x / 2 - 16, rect.size.y - 50), Vector2(32, 50))
	draw_rect(door, Color("6e7963"))
	draw_rect(Rect2(door.position + Vector2(4, 4), door.size - Vector2(8, 4)), Color("947b56"))
	draw_rect(Rect2(door.position + Vector2(23, 27), Vector2(4, 4)), Color("efd493"))
	for row in range(0, 80, 12):
		var inset: float = 16 - row / 6.0
		draw_rect(Rect2(rect.position + Vector2(inset, row), Vector2(rect.size.x - inset * 2, 12)), roof.darkened(row / 320.0))
		for x in range(int(rect.position.x + inset) + 12, int(rect.end.x - inset), 24):
			draw_rect(Rect2(x + (6 if row % 24 else 0), rect.position.y + row, 2, 10), roof.lightened(0.18))

func _tree(base: Vector2, small: bool = false, yellow: bool = false, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	var scale_factor := 0.75 if small else 1.0
	canvas.draw_set_transform(base, 0, Vector2.ONE * scale_factor)
	canvas.draw_rect(Rect2(-25, -8, 50, 16), Color(0.17, 0.3, 0.18, 0.15))
	canvas.draw_rect(Rect2(-6, -34, 12, 38), Color("846a45"))
	canvas.draw_rect(Rect2(-3, -26, 4, 28), Color("ae8e58"))
	var crown := Color("c6b357") if yellow else Color("3e7950")
	for leaf in [Rect2(-20, -78, 40, 15), Rect2(-32, -65, 64, 25), Rect2(-38, -45, 76, 24), Rect2(-28, -22, 56, 12)]:
		canvas.draw_rect(leaf, crown)
		canvas.draw_rect(Rect2(leaf.position + Vector2(5, 2), Vector2(leaf.size.x - 14, 5)), crown.lightened(0.18))
	canvas.draw_rect(Rect2(-24, -54, 12, 7), Color("9bb26c") if not yellow else Color("eee19b"))
	canvas.draw_set_transform(Vector2.ZERO)

func _flower(point: Vector2, color: Color) -> void:
	draw_rect(Rect2(point, Vector2(2, 6)), Color("4e8d52"))
	draw_rect(Rect2(point + Vector2(-2, -2), Vector2(6, 4)), color)

func _sign(point: Vector2, title: String, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	canvas.draw_rect(Rect2(point + Vector2(10, 0), Vector2(5, 22)), Color("8e744f"))
	canvas.draw_rect(Rect2(point + Vector2(-4, -8), Vector2(110, 20)), Color("e4d6a0"))
	canvas.draw_string(EcoTheme.FONT, point + Vector2(0, 6), title, HORIZONTAL_ALIGNMENT_LEFT, 110, 11, Color("405d45"))

func _bench(point: Vector2, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	canvas.draw_rect(Rect2(point, Vector2(48, 12)), Color("b59563"))
	canvas.draw_rect(Rect2(point + Vector2(2, -8), Vector2(44, 5)), Color("c5a773"))
	canvas.draw_rect(Rect2(point + Vector2(5, 12), Vector2(5, 8)), Color("6c7155"))
	canvas.draw_rect(Rect2(point + Vector2(38, 12), Vector2(5, 8)), Color("6c7155"))

func draw_prop(canvas: CanvasItem, prop: Dictionary) -> void:
	var point: Vector2 = prop.position
	match prop.kind:
		"tree": _tree(point, prop.small, prop.yellow, canvas)
		"sign": _sign(point, prop.text, canvas)
		"bench": _bench(point, canvas)
		"board":
			canvas.draw_rect(Rect2(point + Vector2(-4, -6), Vector2(8, 25)), Color("796141"))
			canvas.draw_rect(Rect2(point + Vector2(-24, -38), Vector2(48, 34)), Color("ae9261"))
			canvas.draw_rect(Rect2(point + Vector2(-20, -34), Vector2(40, 25)), Color("e5dfb5"))
			canvas.draw_line(point + Vector2(-14, -17), point + Vector2(12, -27), Color("6b8c68"), 3)
		"chest":
			canvas.draw_rect(Rect2(point + Vector2(-18, -28), Vector2(36, 30)), Color("b5945f"))
			canvas.draw_rect(Rect2(point + Vector2(-14, -24), Vector2(28, 8)), Color("e0c78d"))
			canvas.draw_rect(Rect2(point + Vector2(-2, -10), Vector2(4, 4)), Color("536849"))
		"bin":
			canvas.draw_rect(Rect2(point, Vector2(18, 26)), Color("667b65"))
			canvas.draw_rect(Rect2(point + Vector2(-2, -2), Vector2(22, 5)), Color("456551"))
