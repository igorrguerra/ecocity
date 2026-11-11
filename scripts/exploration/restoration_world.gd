class_name RestorationWorld
extends VillageWorld
const POND := Rect2(164, 204, 240, 176)
const WETLAND := Rect2(2170, 820, 130, 130)
const WATER_POINT := Vector2(2140, 970)
const SHED := Rect2(660, 170, 192, 178)
const CISTERN := Vector2(930, 330)
const REGION := Rect2(0, 0, 2400, 1600)
const GARDENS := [Vector2(1180, 400), Vector2(2070, 1010), Vector2(1300, 1150), Vector2(1780, 1330)]
var prepared_beds: Array[int] = []
var sown_beds: Array[int] = []
var repaired := false
var recovered: Array[int] = []
var irrigated := false

func _init() -> void:
	props.clear()
	for y in [70, 135]:
		for x in range(80, 2380, 76):
			_add_tree(Vector2(x, y))
	for y in range(220, 1560, 80):
		_add_tree(Vector2(48, y))
		_add_tree(Vector2(2352, y))
	for x in range(120, 2300, 76):
		_add_tree(Vector2(x, 1540))
	for tree in [Vector2(500, 300), Vector2(550, 270), Vector2(1080, 260), Vector2(1160, 230), Vector2(1370, 300), Vector2(1410, 370), Vector2(800, 760), Vector2(850, 840), Vector2(1190, 940), Vector2(400, 850), Vector2(310, 800)]:
		_add_tree(tree)
	props.append({"kind": "cistern", "position": CISTERN, "sort_y": CISTERN.y + 5, "repaired": false, "solid": Rect2(CISTERN + Vector2(-42, -78), Vector2(84, 88))})
	props.append({"kind": "sign", "position": Vector2(390, 650), "text": "← Vila do Ipê", "id": "return", "sort_y": 672.0, "solid": Rect2(386, 642, 110, 30)})
	props.append({"kind": "bench", "position": Vector2(600, 550), "sort_y": 570.0, "solid": Rect2(598, 542, 52, 28)})

func depth_props() -> Array[Dictionary]:
	return props

func can_stand(point: Vector2) -> bool:
	var body := Rect2(point - Vector2(10, 7), Vector2(20, 14))
	if not REGION.grow(-70).encloses(body) or POND.grow(8).intersects(body) or WETLAND.grow(8).intersects(body) or SHED.intersects(body):
		return false
	for prop in props:
		if prop.solid.intersects(body):
			return false
	for garden in GARDENS:
		if Rect2(garden - Vector2(38, 30), Vector2(76, 60)).intersects(body):
			return false
	return true

func _draw() -> void:
	draw_rect(REGION, Color("7da467"))
	for y in range(0, 1600, 24):
		for x in range(0, 2400, 24):
			var n := (x * 17 + y * 31) % 97
			if n < 35:
				draw_rect(Rect2(x + 5, y + 8, 3, 5), Color("6d9659"))
			if n > 88:
				draw_rect(Rect2(x + 10, y + 15, 4, 2), Color("abc482"))
	# Vestígios do uso anterior: solo exposto, troncos caídos e brotos nativos.
	for patch in [Vector2(730, 670), Vector2(1020, 510), Vector2(650, 850), Vector2(1350, 850)]:
		draw_colored_polygon(PackedVector2Array([patch + Vector2(-70, -30), patch + Vector2(12, -42), patch + Vector2(70, -10), patch + Vector2(55, 36), patch + Vector2(-50, 32)]), Color("a4976d"))
	for point in [Vector2(340, 460), Vector2(750, 890), Vector2(1410, 760)]:
		draw_rect(Rect2(point, Vector2(54, 12)), Color("725b40"))
		draw_rect(Rect2(point + Vector2(3, 1), Vector2(48, 4)), Color("a28652"))
		draw_rect(Rect2(point + Vector2(46, 0), Vector2(9, 12)), Color("c4ab72"))
	for point in [Vector2(470, 720), Vector2(1090, 680), Vector2(1200, 870), Vector2(600, 420), Vector2(1410, 580)]:
		for offset in [-9, 0, 9]:
			draw_line(point + Vector2(offset, 5), point + Vector2(offset - 3, -5), Color("477448"), 2)
			draw_rect(Rect2(point + Vector2(offset - 3, -7), Vector2(5, 4)), Color("e9d799"))
	# Uma trilha contínua liga a chegada, a cisterna e os quatro canteiros.
	for road in [Rect2(210, 498, 1180, 72), Rect2(890, 348, 64, 430), Rect2(650, 550, 64, 350), Rect2(935, 770, 360, 64), Rect2(1144, 420, 64, 120), Rect2(1248, 560, 64, 660), Rect2(1290, 1140, 780, 64), Rect2(1740, 440, 64, 950), Rect2(890, 440, 1220, 64), Rect2(2036, 460, 64, 650), Rect2(1500, 1300, 330, 64)]:
		_path(road)
	draw_rect(POND.grow(12), Color("9baa78"))
	draw_rect(POND, Color("5795ab"))
	for y in range(220, 370, 24):
		draw_line(Vector2(184 + y % 23, y), Vector2(355 + y % 17, y), Color("91c2c5"), 2)
	for point in [Vector2(194, 232), Vector2(355, 300), Vector2(230, 344)]:
		draw_rect(Rect2(point, Vector2(18, 7)), Color("729b66"))
		draw_rect(Rect2(point + Vector2(4, -3), Vector2(10, 3)), Color("91b578"))
	for x in range(180, 396, 28):
		draw_line(Vector2(x, 394), Vector2(x + 3, 378), Color("4b754d"), 3)
	draw_rect(WETLAND.grow(8), Color("9baa78"))
	draw_rect(WETLAND, Color("5795ab"))
	for y in range(835, 945, 22): draw_line(Vector2(2180, y), Vector2(2288, y), Color("91c2c5"), 2)
	for rock in [Vector2(1720, 1280), Vector2(1850, 1320), Vector2(1810, 1260)]:
		draw_colored_polygon(PackedVector2Array([rock + Vector2(-12, 0), rock + Vector2(-7, -11), rock + Vector2(9, -8), rock + Vector2(14, 3)]), Color("a4a58e"))
		draw_line(rock + Vector2(-6, -8), rock + Vector2(7, -7), Color("c9c7ad"), 2)
	_house(SHED, Color("758a65"), "Abrigo de campo")
	for i in range(GARDENS.size()):
		var garden: Vector2 = GARDENS[i]
		draw_rect(Rect2(garden - Vector2(43, 35), Vector2(86, 70)), Color("c3aa76"))
		draw_rect(Rect2(garden - Vector2(38, 30), Vector2(76, 60)), Color("625d43") if recovered.has(i) else Color("806447") if prepared_beds.has(i) else Color("967653"))
		for x in [-22, 0, 22]:
			for y in [-16, 8]:
				var base: Vector2 = garden + Vector2(x, y)
				if sown_beds.has(i) or recovered.has(i):
					draw_line(base + Vector2(0, 9), base + Vector2(0, -7), Color("335c3e"), 3)
					draw_rect(Rect2(base + Vector2(-8, -8), Vector2(16, 5)), Color("9bc56c") if recovered.has(i) else Color("769459"))
					draw_rect(Rect2(base + Vector2(-4, -14), Vector2(8, 9)), Color("5e9b54"))
				else:
					draw_line(base + Vector2(-5, 5), base + Vector2(5, -3), Color("684d3b"), 2)
	if irrigated:
		for garden in GARDENS:
			draw_line(CISTERN + Vector2(0, 30), Vector2(CISTERN.x, garden.y + 40), Color("3e7180"), 5)
			draw_line(Vector2(CISTERN.x, garden.y + 40), garden + Vector2(0, 40), Color("3e7180"), 5)
			draw_line(garden + Vector2(0, 40), garden + Vector2(0, 30), Color("94c6c8"), 3)

func bounds() -> Rect2:
	return REGION

func update_cistern(is_repaired: bool) -> void:
	repaired = is_repaired
	for prop in props:
		if prop.kind == "cistern": prop.repaired = is_repaired
