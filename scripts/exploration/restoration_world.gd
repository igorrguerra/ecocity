class_name RestorationWorld
extends VillageWorld
const POND := Rect2(164, 204, 240, 176)
const WETLAND := Rect2(2170, 820, 130, 130)
const WATER_POINT := Vector2(2140, 970)
const SHED := Rect2(660, 170, 192, 178)
const CISTERN := Vector2(930, 330)
const REGION := Rect2(0, 0, 2400, 1600)
const GARDENS := [Vector2(1180, 400), Vector2(2070, 1010), Vector2(1300, 1150), Vector2(1780, 1330)]
# Córrego que desce do norte, atravessa o brejo e segue para o rio da vila.
const STREAM_X := 2215.0
const STREAM_WIDTH := 50.0
const STREAMS := [Rect2(2215, 140, 50, 680), Rect2(2215, 950, 50, 600)]
const SAMPLE_X := 2186.0
const SUSPECT_POINTS := {"tambores": Vector2(2112, 330), "cano": Vector2(2180, 640), "pneus": Vector2(2130, 1230)}
const WORKSHOP := Rect2(1860, 176, 190, 140)
const BARRIER_POINTS := [Vector2(2186, 790), Vector2(2186, 1150)]
const STRIP_POINT := Vector2(756, 372)
const CLEARING_TRAILS := [Rect2(210, 498, 1180, 72), Rect2(890, 348, 64, 430), Rect2(650, 550, 64, 350), Rect2(935, 770, 360, 64), Rect2(1144, 420, 64, 120), Rect2(1248, 560, 64, 660), Rect2(1290, 1140, 780, 64), Rect2(1740, 440, 64, 950), Rect2(890, 440, 1220, 64), Rect2(2036, 460, 64, 650), Rect2(1500, 1300, 330, 64)]
var pollution := 1.0
var valve_closed := false
var barriers_placed: Array[int] = []
var bloom := 0.0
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
	props.append({"kind": "drums", "position": SUSPECT_POINTS.tambores, "sort_y": SUSPECT_POINTS.tambores.y + 4, "solid": Rect2(SUSPECT_POINTS.tambores + Vector2(-26, -16), Vector2(50, 20))})
	props.append({"kind": "tires", "position": SUSPECT_POINTS.pneus, "sort_y": SUSPECT_POINTS.pneus.y + 4, "solid": Rect2(SUSPECT_POINTS.pneus + Vector2(-28, -14), Vector2(54, 18))})
	props.append({"kind": "sign", "position": Vector2(1880, 340), "text": "Oficina fechada", "id": "workshop_sign", "sort_y": 362.0, "solid": Rect2(1876, 332, 110, 30)})

func depth_props() -> Array[Dictionary]:
	return props

func can_stand(point: Vector2) -> bool:
	var body := Rect2(point - Vector2(10, 7), Vector2(20, 14))
	if not REGION.grow(-70).encloses(body) or POND.grow(8).intersects(body) or WETLAND.grow(8).intersects(body) or SHED.intersects(body) or WORKSHOP.intersects(body):
		return false
	for stream in STREAMS:
		if stream.intersects(body):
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
	_paths(CLEARING_TRAILS)
	draw_rect(POND.grow(12), Color("9baa78"))
	draw_rect(POND, Color("5795ab"))
	for y in range(220, 370, 24):
		draw_line(Vector2(184 + y % 23, y), Vector2(355 + y % 17, y), Color("91c2c5"), 2)
	for point in [Vector2(194, 232), Vector2(355, 300), Vector2(230, 344)]:
		draw_rect(Rect2(point, Vector2(18, 7)), Color("729b66"))
		draw_rect(Rect2(point + Vector2(4, -3), Vector2(10, 3)), Color("91b578"))
	for x in range(180, 396, 28):
		draw_line(Vector2(x, 394), Vector2(x + 3, 378), Color("4b754d"), 3)
	for rock in [Vector2(1720, 1280), Vector2(1850, 1320), Vector2(1810, 1260)]:
		draw_colored_polygon(PackedVector2Array([rock + Vector2(-12, 0), rock + Vector2(-7, -11), rock + Vector2(9, -8), rock + Vector2(14, 3)]), Color("a4a58e"))
		draw_line(rock + Vector2(-6, -8), rock + Vector2(7, -7), Color("c9c7ad"), 2)
	_house(SHED, Color("758a65"), "Abrigo de campo")
	_house(WORKSHOP, Color("7a6f66"), "Oficina de motores")
	# Janelas quebradas e mato: a oficina está fechada há anos.
	for x in [WORKSHOP.position.x + 30, WORKSHOP.end.x - 52]:
		draw_line(Vector2(x, WORKSHOP.position.y + 100), Vector2(x + 18, WORKSHOP.position.y + 120), Color("3d4a46"), 2)
	for x in range(int(WORKSHOP.position.x), int(WORKSHOP.end.x), 22):
		draw_line(Vector2(x, WORKSHOP.end.y + 2), Vector2(x + 4, WORKSHOP.end.y - 10), Color("4e7547"), 2)
	_draw_stream()
	for i in range(GARDENS.size()):
		var garden: Vector2 = GARDENS[i]
		draw_rect(Rect2(garden - Vector2(43, 35), Vector2(86, 70)), Color("c3aa76"))
		draw_rect(Rect2(garden - Vector2(38, 30), Vector2(76, 60)), Color("625d43") if recovered.has(i) else Color("806447") if prepared_beds.has(i) else Color("967653"))
		for x in [-22, 0, 22]:
			for y in [-16, 8]:
				var base: Vector2 = garden + Vector2(x, y)
				if sown_beds.has(i) or recovered.has(i):
					var grow := roundf(bloom * 8) if recovered.has(i) else 0.0
					draw_line(base + Vector2(0, 9), base + Vector2(0, -7 - grow), Color("335c3e"), 3)
					draw_rect(Rect2(base + Vector2(-8, -8 - grow), Vector2(16, 5)), Color("9bc56c") if recovered.has(i) else Color("769459"))
					draw_rect(Rect2(base + Vector2(-4, -14 - grow), Vector2(8, 9)), Color("5e9b54"))
					if bloom > 0.6 and recovered.has(i):
						var petal: Color = [Color("f2c84b"), Color("f4f1e0"), Color("e7a2c0"), Color("d9e27a")][i]
						draw_rect(Rect2(base + Vector2(-3, -18 - grow), Vector2(6, 5)), petal)
				else:
					draw_line(base + Vector2(-5, 5), base + Vector2(5, -3), Color("684d3b"), 2)
	if irrigated:
		for garden in GARDENS:
			draw_line(CISTERN + Vector2(0, 30), Vector2(CISTERN.x, garden.y + 40), Color("3e7180"), 5)
			draw_line(Vector2(CISTERN.x, garden.y + 40), garden + Vector2(0, 40), Color("3e7180"), 5)
			draw_line(garden + Vector2(0, 40), garden + Vector2(0, 30), Color("94c6c8"), 3)

func bounds() -> Rect2:
	return REGION

func pollution_at(y: float) -> float:
	var outlet: float = RestorationTask.SUSPECTS[RestorationTask.SOURCE_SUSPECT]
	return pollution * smoothstep(outlet - 10.0, outlet + 85.0, y)

func water_color(y: float) -> Color:
	return Color("5795ab").lerp(Color("6c6447"), pollution_at(y))

func _draw_stream() -> void:
	var dirty := pollution_at(WETLAND.get_center().y)
	draw_rect(WETLAND.grow(8), Color("9baa78").lerp(Color("8d845d"), dirty))
	for stream: Rect2 in STREAMS:
		for y in range(int(stream.position.y), int(stream.end.y), 8):
			var length := minf(8.0, stream.end.y - y)
			var bank := Color("9baa78").lerp(Color("8d845d"), pollution_at(y))
			draw_rect(Rect2(stream.position.x - 8, y, stream.size.x + 16, length), bank)
			draw_rect(Rect2(stream.position.x, y, stream.size.x, length), water_color(y))
	draw_rect(WETLAND, water_color(WETLAND.get_center().y))
	draw_rect(Rect2(STREAM_X, WETLAND.position.y - 8, STREAM_WIDTH, 8), water_color(WETLAND.position.y))
	draw_rect(Rect2(STREAM_X, WETLAND.end.y, STREAM_WIDTH, 8), water_color(WETLAND.end.y))
	# Cano velho saindo do barranco e o registro.
	var pipe: Vector2 = SUSPECT_POINTS.cano
	draw_rect(Rect2(pipe + Vector2(-56, -10), Vector2(86, 12)), Color("5d5b55"))
	draw_rect(Rect2(pipe + Vector2(-56, -10), Vector2(86, 4)), Color("85827a"))
	draw_rect(Rect2(pipe + Vector2(28, -13), Vector2(8, 18)), Color("4a4842"))
	draw_circle(pipe + Vector2(-30, -16), 7, Color("4e9a6a") if valve_closed else Color("b0583f"))
	draw_line(pipe + Vector2(-36, -16), pipe + Vector2(-24, -16), Color("e8dcae"), 2)
	# Pontos de coleta: estacas numeradas na margem oeste.
	for i in RestorationTask.SAMPLE_Y.size():
		var point := Vector2(SAMPLE_X, RestorationTask.SAMPLE_Y[i])
		draw_rect(Rect2(point + Vector2(14, -26), Vector2(4, 26)), Color("8b6b47"))
		draw_rect(Rect2(point + Vector2(8, -34), Vector2(16, 10)), Color("e8dcae"))
		draw_string(EcoTheme.FONT, point + Vector2(11, -25), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("34503f"))
	# Barreiras absorventes: boias amarelas atravessando o córrego.
	for i in barriers_placed:
		var y: float = BARRIER_POINTS[i].y
		draw_rect(Rect2(STREAM_X - 6, y - 5, STREAM_WIDTH + 12, 10), Color("e2b84a"))
		for x in range(int(STREAM_X), int(STREAM_X + STREAM_WIDTH), 12):
			draw_rect(Rect2(x, y - 3, 6, 6), Color("f4dc86"))

func update_cistern(is_repaired: bool) -> void:
	repaired = is_repaired
	for prop in props:
		if prop.kind == "cistern": prop.repaired = is_repaired
