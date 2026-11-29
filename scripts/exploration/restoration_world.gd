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
## Centro do volante do registro do cano (sempre desenhado, aberto ou fechado): onde as
## mãos do personagem fecham na animação "valve" a partir do ponto de interação do cano
## (= SUSPECT_POINTS.cano + WorldProps.PIPE_WHEEL). Raio 6 px.
const VALVE_WHEEL := Vector2(2175, 623)
const WORKSHOP := Rect2(1860, 176, 190, 140)
const BARRIER_POINTS := [Vector2(2186, 790), Vector2(2186, 1150)]
const STRIP_POINT := Vector2(756, 372)
const CLEARING_TRAILS := [Rect2(210, 498, 1180, 72), Rect2(890, 348, 64, 430), Rect2(650, 550, 64, 350), Rect2(935, 770, 360, 64), Rect2(1144, 420, 64, 120), Rect2(1248, 560, 64, 660), Rect2(1290, 1140, 780, 64), Rect2(1740, 440, 64, 950), Rect2(890, 440, 1220, 64), Rect2(2036, 460, 64, 650), Rect2(1500, 1300, 330, 64)]
## Córrego + brejo num único contorno orgânico: [y, esquerda, direita, correnteza].
## A margem oeste fica a partir de x = 2207, longe das estacas (x = 2186).
const STREAM_SEGMENTS := [[140, 2215, 2265, 1], [200, 2215, 2273, 1], [264, 2207, 2281, 1], [336, 2215, 2281, 1], [400, 2215, 2265, 1], [456, 2207, 2273, 1], [536, 2215, 2281, 1], [600, 2215, 2273, 1], [672, 2207, 2265, 1], [736, 2215, 2273, 1], [804, 2199, 2281, 0], [820, 2186, 2292, 0], [836, 2170, 2300, 0], [920, 2178, 2300, 0], [936, 2194, 2292, 0], [948, 2207, 2281, 1], [964, 2215, 2273, 1], [1040, 2207, 2281, 1], [1112, 2215, 2273, 1], [1200, 2215, 2281, 1], [1264, 2207, 2273, 1], [1336, 2215, 2265, 1], [1400, 2207, 2273, 1], [1480, 2215, 2281, 1]]
const POND_SEGMENTS := [[204, 228, 332, 0], [212, 196, 364, 0], [228, 180, 388, 0], [244, 172, 396, 0], [268, 164, 404, 0], [316, 172, 396, 0], [340, 180, 388, 0], [356, 196, 372, 0], [368, 220, 348, 0]]
## Deque do lago: entra na água pela margem sul e pode ser pisado.
const POND_PIER := Rect2(296, 344, 24, 52)
const POND_PIER_POSTS := [Vector2(298, 348), Vector2(316, 348), Vector2(298, 366), Vector2(316, 366)]
const TRASH := [[Vector2(2232, 700), 0], [Vector2(2262, 742), 2], [Vector2(2196, 860), 1], [Vector2(2262, 900), 2], [Vector2(2240, 1004), 0], [Vector2(2226, 1124), 2], [Vector2(2252, 1290), 1], [Vector2(2232, 1430), 2]]
var stream_shape := WaterShape.build("clareira:corrego", 140, 1550, STREAM_SEGMENTS, false)
var pond_shape := WaterShape.build("clareira:lago", 204, 380, POND_SEGMENTS, true)
var pollution := 1.0
var valve_closed := false
var barriers_placed: Array[int] = []
var bloom := 0.0
var prepared_beds: Array[int] = []
var sown_beds: Array[int] = []
var repaired := false
var recovered: Array[int] = []
var irrigated := false
var stream_waters: Array[WaterSurface] = []
var pond_water: WaterSurface
var wetland_water: WaterSurface
var cistern_water: WaterSurface
var tap_water: WaterSurface
## Leitura (%) de cada estaca já coletada: {índice: leitura}. Define fita, selo e plaquinha.
var sample_readings: Dictionary = {}

## Estado visual da estaca: "pending" (não coletada), "clean" ou "dirty".
static func stake_state(reading: int) -> String:
	if reading < 0:
		return "pending"
	return "clean" if RestorationTask.is_clean(reading) else "dirty"

## Estaca de medição: tronco de madeira com régua de nível, placa numerada pintada,
## fita sinalizadora (amarela, verde ou laranja) e, depois da coleta, selo e plaquinha
## pendurada com a leitura. `point` é o ponto de coleta; a estaca fica na beira d'água.
static func draw_sample_stake(canvas: CanvasItem, point: Vector2, number: int, reading: int = -1) -> void:
	var state := stake_state(reading)
	var base := point + Vector2(16, 0)
	var outline := Color("2f1d12")
	# Sombra de contato e terra revolvida no pé.
	canvas.draw_rect(Rect2(base + Vector2(-8, -1), Vector2(18, 4)), Color(0.12, 0.10, 0.06, 0.35))
	canvas.draw_rect(Rect2(base + Vector2(-6, -2), Vector2(14, 2)), Color("6d5434"))
	# Tronco (7 px), com luz à esquerda e veios.
	var post := Rect2(base + Vector2(-3, -40), Vector2(7, 40))
	canvas.draw_rect(post.grow(1), outline)
	canvas.draw_rect(post, Color("8a5a33"))
	canvas.draw_rect(Rect2(post.position, Vector2(2, post.size.y)), Color("b07a45"))
	canvas.draw_rect(Rect2(post.position + Vector2(5, 0), Vector2(2, post.size.y)), Color("5c3a21"))
	# Régua de nível d'água pintada na face do tronco (branco e vermelho).
	for k in 5:
		var y := base.y - 4 - k * 4
		canvas.draw_rect(Rect2(base.x - 1, y - 3, 4, 3), Color("f4efe0") if k % 2 == 0 else Color("c4432f"))
		canvas.draw_rect(Rect2(base.x + 3, y - 1, 2, 1), Color("2f1d12"))
	# Fita sinalizadora amarrada abaixo da placa, com pontas ao vento.
	var tape := {"pending": Color("f0c63c"), "clean": Color("5fae4c"), "dirty": Color("e2782e")}[state] as Color
	var tape_y := base.y - 27
	canvas.draw_rect(Rect2(base.x - 4, tape_y, 9, 4), tape)
	canvas.draw_rect(Rect2(base.x - 4, tape_y, 9, 1), tape.lightened(0.3))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(base.x + 5, tape_y), Vector2(base.x + 15, tape_y + 2), Vector2(base.x + 12, tape_y + 5), Vector2(base.x + 5, tape_y + 4)]), tape.darkened(0.12))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(base.x + 5, tape_y + 2), Vector2(base.x + 13, tape_y + 8), Vector2(base.x + 9, tape_y + 9), Vector2(base.x + 5, tape_y + 4)]), tape)
	if state == "pending":
		for x in [base.x - 2, base.x + 2]:
			canvas.draw_rect(Rect2(x, tape_y, 1, 4), Color("2f1d12"))
	# Placa numerada no topo: tábua clara com número grande pintado.
	var board := Rect2(base + Vector2(-10, -56), Vector2(21, 18))
	canvas.draw_rect(board.grow(1), outline)
	canvas.draw_rect(board, Color("ecdcae"))
	canvas.draw_rect(Rect2(board.position, Vector2(board.size.x, 2)), Color("fbf2d9"))
	canvas.draw_rect(Rect2(board.position + Vector2(0, board.size.y - 2), Vector2(board.size.x, 2)), Color("c9b07a"))
	for nail in [board.position + Vector2(2, 2), board.position + Vector2(board.size.x - 4, 2)]:
		canvas.draw_rect(Rect2(nail, Vector2(2, 2)), Color("6b5a44"))
	var label := str(number)
	var font_size := 16
	var width := EcoTheme.DISPLAY.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := board.position.y + (board.size.y - EcoTheme.DISPLAY.get_height(font_size)) * 0.5 + EcoTheme.DISPLAY.get_ascent(font_size)
	canvas.draw_string(EcoTheme.DISPLAY, Vector2(board.get_center().x - width * 0.5, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("24402f"))
	if state == "pending":
		return
	# Selo da coleta no canto da placa (✓ verde ou ! laranja).
	var seal := board.position + Vector2(board.size.x, 0)
	canvas.draw_circle(seal, 5.5, outline)
	canvas.draw_circle(seal, 4.5, tape)
	if state == "clean":
		canvas.draw_line(seal + Vector2(-2.5, 0), seal + Vector2(-0.5, 2), Color("fbf2d9"), 1.5)
		canvas.draw_line(seal + Vector2(-0.5, 2), seal + Vector2(2.5, -2.5), Color("fbf2d9"), 1.5)
	else:
		canvas.draw_rect(Rect2(seal + Vector2(-0.5, -3), Vector2(1.5, 3.5)), Color("fbf2d9"))
		canvas.draw_rect(Rect2(seal + Vector2(-0.5, 1.5), Vector2(1.5, 1.5)), Color("fbf2d9"))
	# Plaquinha da leitura pendurada num prego, do lado da terra.
	var text := "%d%%" % reading
	var tag_font := 12
	var tag_w := maxf(EcoTheme.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_font).x + 8, 26)
	var nail_point := base + Vector2(-4, -22)
	var tag := Rect2(Vector2(nail_point.x - tag_w - 2, nail_point.y + 3), Vector2(tag_w, 14))
	canvas.draw_line(nail_point, tag.position + Vector2(tag_w * 0.3, 0), Color("4a2e1b"), 1)
	canvas.draw_line(nail_point, tag.position + Vector2(tag_w * 0.7, 0), Color("4a2e1b"), 1)
	canvas.draw_rect(Rect2(nail_point + Vector2(-1, -1), Vector2(2, 2)), Color("c9a24e"))
	var paint := Color("d7efcf") if state == "clean" else Color("f6c7a4")
	canvas.draw_rect(tag.grow(1), outline)
	canvas.draw_rect(tag, paint)
	canvas.draw_rect(Rect2(tag.position, Vector2(3, tag.size.y)), tape)
	var tb := tag.position.y + (tag.size.y - EcoTheme.DISPLAY.get_height(tag_font)) * 0.5 + EcoTheme.DISPLAY.get_ascent(tag_font)
	canvas.draw_string(EcoTheme.DISPLAY, Vector2(tag.position.x + 3, tb), text, HORIZONTAL_ALIGNMENT_CENTER, tag_w - 3, tag_font, Color("24402f") if state == "clean" else Color("6a2412"))
## Chuva (0..1): mudas balançam e a água corre mais agitada.
var rain_intensity := 0.0
var sway_time := 0.0
var sway_step := 0
var seedling_layer: Node2D
var pipe_discharge: PipeDischarge
## Maior inclinação usada no último desenho das mudas (para os testes).
var drawn_max_skew := 0.0
const SWAY_STEP := 0.06
## Rede de irrigação ao longo das trilhas (ver irrigation_route): tronco na borda norte
## da trilha leste-oeste e, para os canteiros 1-3, a descida pela trilha de cada um (x).
const IRRIGATION_TRUNK_Y := 446.0
const IRRIGATION_LANES := [0.0, 2042.0, 1252.0, 1746.0]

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
	if not REGION.grow(-70).encloses(body) or SHED.intersects(body) or WORKSHOP.intersects(body) or stream_shape.intersects(body):
		return false
	var pond_wet := pond_shape.overlap(body)
	if pond_wet.has_area() and not POND_PIER.encloses(pond_wet):
		return false
	for prop in props:
		if prop.solid.intersects(body):
			return false
	for garden in GARDENS:
		if Rect2(garden - BED_SOIL, BED_SOIL * 2).intersects(body):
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
	# Lago: areia, barranco e leito seguem pond_shape; reflexos, folhas e deque
	# vêm de WaterLayer e WaterOverlay.
	pond_shape.draw_banks(self)
	# As pedras do canteiro 4 (pedregoso) ficam dentro do próprio canteiro, em _draw_gardens():
	# soltas no capim, ao lado da trilha, pareciam um artefato cinza.
	_house(SHED, Color("758a65"), "Abrigo de campo")
	_house(WORKSHOP, Color("7a6f66"), "Oficina de motores")
	# Janelas quebradas e mato: a oficina está fechada há anos.
	for x in [WORKSHOP.position.x + 30, WORKSHOP.end.x - 52]:
		draw_line(Vector2(x, WORKSHOP.position.y + 100), Vector2(x + 18, WORKSHOP.position.y + 120), Color("3d4a46"), 2)
	for x in range(int(WORKSHOP.position.x), int(WORKSHOP.end.x), 22):
		draw_line(Vector2(x, WORKSHOP.end.y + 2), Vector2(x + 4, WORKSHOP.end.y - 10), Color("4e7547"), 2)
	_draw_stream()
	_draw_gardens()

# --- Canteiros ----------------------------------------------------------------------------
## Moldura do canteiro (tábuas) e área de terra; o jogador não atravessa BED_SOIL.
const BED_FRAME := Vector2(43, 35)
const BED_SOIL := Vector2(38, 30)
## Pé das seis mudas, relativo ao centro do canteiro (fileira de trás primeiro). A fileira
## de trás fica baixa o bastante para a copa caber dentro da moldura.
const SEEDLING_SPOTS := [Vector2(-24, -5), Vector2(0, -5), Vector2(24, -5), Vector2(-24, 21), Vector2(0, 21), Vector2(24, 21)]
## Crescimento mínimo das mudas regadas: já mostram a marca da espécie (flor do ipê,
## vagens do ingá, frutinhas da aroeira) antes da floração final (bloom 1).
const RECOVERED_GROWTH := 0.67
## Pedrinhas do canteiro pedregoso (aroeira), entre as covas.
const PEBBLES := [Vector2(-12, 9), Vector2(13, 11), Vector2(-32, 11), Vector2(33, -21), Vector2(-12, -23)]

## Pés das mudas do canteiro `index`, em coordenadas do mundo.
static func seedling_spots(index: int) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for offset: Vector2 in SEEDLING_SPOTS: spots.append(GARDENS[index] + offset)
	return spots

## Retângulo da moldura do canteiro `index` (as mudas devem caber aqui dentro).
static func bed_frame(index: int) -> Rect2:
	return Rect2(GARDENS[index] - BED_FRAME, BED_FRAME * 2)

## Espécie desenhada em cada canteiro (a única aceita por RestorationTask.sow).
static func garden_species(index: int) -> String:
	return RestorationTask.SPECIES[index]

## Estágio desenhado no canteiro: "" (sem muda), "sown" ou "recovered".
func seedling_stage(index: int) -> String:
	if recovered.has(index): return "recovered"
	if sown_beds.has(index): return "sown"
	return ""

## Crescimento com que as mudas regadas são desenhadas.
func seedling_growth(index: int) -> float:
	return maxf(bloom, RECOVERED_GROWTH) if recovered.has(index) else 0.0

func _draw_gardens() -> void:
	for i in range(GARDENS.size()):
		var garden: Vector2 = GARDENS[i]
		var frame := bed_frame(i)
		# Calçada de terra batida em volta: cobre a borda clara e irregular da trilha que
		# passava por baixo da moldura e deixa os cantos retos.
		draw_style_box(EcoTheme.panel(Color("a9ac77"), 9), frame.grow(8))
		draw_style_box(EcoTheme.panel(Color("d9c89a"), 7), frame.grow(6))
		# Moldura de tábuas com luz no alto e emendas.
		draw_rect(frame, Color("6e4f30"))
		draw_rect(frame.grow(-1), Color("9a7448"))
		draw_rect(Rect2(frame.position + Vector2(1, 1), Vector2(frame.size.x - 2, 2)), Color("c49a62"))
		for x in [-22, 22]:
			draw_rect(Rect2(garden + Vector2(x, -BED_FRAME.y + 1), Vector2(1, 4)), Color("6e4f30"))
			draw_rect(Rect2(garden + Vector2(x, BED_FRAME.y - 5), Vector2(1, 4)), Color("6e4f30"))
		var soil := Rect2(garden - BED_SOIL, BED_SOIL * 2)
		draw_rect(soil, Color("6f5a3e") if recovered.has(i) else Color("806447") if prepared_beds.has(i) else Color("967653"))
		draw_rect(Rect2(soil.position, Vector2(soil.size.x, 2)), Color(0, 0, 0, 0.18))
		if RestorationTask.SOILS[i].begins_with("Pedregoso"):
			for p: Vector2 in PEBBLES:
				draw_rect(Rect2(garden + p + Vector2(-3, -1), Vector2(6, 4)), Color("8c8573"))
				draw_rect(Rect2(garden + p + Vector2(-2, -1), Vector2(4, 1)), Color("bdb59c"))
				draw_rect(Rect2(garden + p + Vector2(-3, 2), Vector2(6, 1)), Color("5f5848"))
		if irrigated:
			_draw_drip_line(garden)
		# Covas vazias; as mudas ficam em SeedlingLayer (balançam com o vento na chuva).
		if seedling_stage(i).is_empty():
			for foot: Vector2 in seedling_spots(i):
				draw_line(foot + Vector2(-5, 0), foot + Vector2(5, -8), Color("684d3b"), 2)
	if irrigated:
		_draw_irrigation()
	if is_instance_valid(seedling_layer):
		seedling_layer.queue_redraw()

## Mangueira de gotejamento entre as fileiras, com um gotejador por coluna.
func _draw_drip_line(garden: Vector2) -> void:
	var y := garden.y + 8
	draw_line(Vector2(garden.x - BED_SOIL.x, y), Vector2(garden.x + BED_SOIL.x - 3, y), Color("2f5a66"), 2)
	for x in [-24, 0, 24]:
		draw_rect(Rect2(garden.x + x - 1, y - 1, 3, 3), Color("94c6c8"))

## Registro na moldura esquerda do canteiro, onde a rede vira mangueira de gotejamento.
static func garden_valve(index: int) -> Vector2:
	return GARDENS[index] + Vector2(-BED_FRAME.x, 8)

## Trajeto da rede (polilinha) da cisterna até o registro do canteiro `index`: tronco
## pela borda norte da trilha leste-oeste (y = 446), descida pela trilha do canteiro e
## um trecho curto pela calçada até o registro. Nada atravessa grama ou canteiros.
static func irrigation_route(index: int) -> PackedVector2Array:
	var garden: Vector2 = GARDENS[index]
	var valve := garden_valve(index)
	var side_x := valve.x - 14.0
	var top := garden.y - BED_FRAME.y - 12.0
	var trunk := [Vector2(CISTERN.x, CISTERN.y + 30), Vector2(CISTERN.x, IRRIGATION_TRUNK_Y)]
	match index:
		0:
			# Canteiro logo acima do tronco: sobe pela calçada até o registro.
			return PackedVector2Array(trunk + [Vector2(side_x, IRRIGATION_TRUNK_Y), Vector2(side_x, valve.y), valve])
		_:
			var lane: float = IRRIGATION_LANES[index]
			return PackedVector2Array(trunk + [Vector2(lane, IRRIGATION_TRUNK_Y), Vector2(lane, top), Vector2(side_x, top), Vector2(side_x, valve.y), valve])

## Rede semienterrada: vala escura com a mangueira aparecendo em trechos e brilho de
## 1 px; o último trecho até o registro fica exposto. (Antes: retas de 5 px da cisterna
## até cada canteiro, duas delas atravessando a tela inteira na cena do temporal.)
func _draw_irrigation() -> void:
	for segment in irrigation_segments():
		_draw_hose(segment[0], segment[1], segment[2])
	for i in GARDENS.size():
		# Registro sobre a moldura, ligado à mangueira de gotejamento.
		var valve := garden_valve(i)
		draw_rect(Rect2(valve.x - 4, valve.y - 5, 8, 10), Color("2c4f59"))
		draw_rect(Rect2(valve.x - 3, valve.y - 4, 6, 2), Color("94c6c8"))

## Trechos da rede sem sobreposição: [a, b, exposto]. A descida da cisterna e o tronco
## horizontal são compartilhados pelas quatro rotas e entram uma única vez (o tronco vai
## até o ramal mais distante); a vala tem alfa, então trechos repetidos escureciam.
static func irrigation_segments() -> Array:
	var segments: Array = []
	var trunk_end := CISTERN.x
	for i in GARDENS.size():
		var route := irrigation_route(i)
		trunk_end = maxf(trunk_end, route[2].x)
		for k in range(2, route.size() - 1):
			segments.append([route[k], route[k + 1], k >= route.size() - 3])
	var first := irrigation_route(0)
	segments.push_front([first[1], Vector2(trunk_end, IRRIGATION_TRUNK_Y), false])
	segments.push_front([first[0], first[1], false])
	return segments

func _draw_hose(a: Vector2, b: Vector2, exposed: bool) -> void:
	var horizontal := absf(b.x - a.x) > absf(b.y - a.y)
	var trench := Rect2(a, b - a).abs().grow(2.0)
	draw_rect(trench, Color(0.42, 0.33, 0.22, 0.35))
	if exposed:
		var line := Rect2(a, b - a).abs().grow(1.0)
		draw_rect(line, Color("3e6f7c"))
		draw_rect(Rect2(line.position, Vector2(line.size.x, 1) if horizontal else Vector2(1, line.size.y)), Color("8fbfc4"))
		return
	var length := trench.size.x if horizontal else trench.size.y
	for offset in range(0, int(length) - 4, 18):
		var piece := Rect2(trench.position + (Vector2(offset + 2, 1) if horizontal else Vector2(1, offset + 2)), Vector2(10, 2) if horizontal else Vector2(2, 10))
		draw_rect(piece, Color("3e6f7c"))
		draw_rect(Rect2(piece.position, Vector2(piece.size.x, 1) if horizontal else Vector2(1, piece.size.y)), Color("8fbfc4"))

func set_rain_intensity(value: float) -> void:
	var was_raining := rain_intensity > 0.0
	rain_intensity = clampf(value, 0.0, 1.0)
	if was_raining and rain_intensity <= 0.0:
		# O degrau observado é só o da cova 0; as outras podem ter ficado inclinadas.
		# Sem vento, todas voltam retas de uma vez.
		sway_step = 0
		if is_instance_valid(seedling_layer):
			seedling_layer.queue_redraw()
	set_process(rain_intensity > 0.0 or sway_step != 0)

func _process(delta: float) -> void:
	# Chuva: o córrego e o lago correm mais rápido (avança o relógio do shader sem
	# mudar a velocidade, então o desenho da água não salta) e as mudas balançam.
	sway_time += delta
	for surface in [wetland_water, pond_water]:
		if is_instance_valid(surface) and surface.animated:
			surface.flow_time += delta * rain_intensity * (1.1 if surface == wetland_water else 0.6)
	var step := roundi(seedling_sway(0) / SWAY_STEP)
	if step != sway_step:
		sway_step = step
		seedling_layer.queue_redraw()
	if rain_intensity <= 0.0 and sway_step == 0:
		set_process(false)

## Inclinação (cisalhamento) das mudas; cada cova tem uma fase própria.
func seedling_sway(index: int) -> float:
	if rain_intensity <= 0.0:
		return 0.0
	var gust := 0.55 + 0.45 * sin(sway_time * 0.9 + index * 0.37)
	return rain_intensity * (0.10 * sin(sway_time * 3.1 + index * 0.8) + 0.12 * gust)

func _draw_seedlings() -> void:
	drawn_max_skew = 0.0
	for i in range(GARDENS.size()):
		var stage := seedling_stage(i)
		if stage.is_empty():
			continue
		# Seis covas; cada uma com uma variante da espécie do canteiro.
		var spots := seedling_spots(i)
		for k in spots.size():
			# Balanço quantizado em degraus: lê como animação pixel-art, não borrão.
			var skew := roundf(seedling_sway(i * 6 + k) / SWAY_STEP) * SWAY_STEP
			drawn_max_skew = maxf(drawn_max_skew, absf(skew))
			seedling_layer.draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE, -skew, spots[k]))
			WorldProps.draw_seedling(seedling_layer, garden_species(i), stage, seedling_growth(i), k, Vector2.ZERO)
	seedling_layer.draw_set_transform_matrix(Transform2D.IDENTITY)

func _ready() -> void:
	super._ready()
	pipe_discharge = PipeDischarge.new()
	pipe_discharge.name = "PipeDischarge"
	pipe_discharge.mouth = SUSPECT_POINTS.cano + WorldProps.PIPE_MOUTH
	# Logo acima do WaterOverlay (cano e estacas), abaixo das mudas e dos efeitos.
	pipe_discharge.z_index = 1
	add_child(pipe_discharge)
	_sync_discharge()
	seedling_layer = Node2D.new()
	seedling_layer.name = "SeedlingLayer"
	# Acima das poças da chuva (z -1999), abaixo dos respingos (z -1997).
	seedling_layer.z_index = 2
	seedling_layer.draw.connect(_draw_seedlings)
	add_child(seedling_layer)
	set_process(false)

## Descarga do cano: vaza enquanto o registro está aberto; fechado, só pinga.
func discharge_active() -> bool:
	return not valve_closed and pollution > 0.0

func _sync_discharge() -> void:
	if is_instance_valid(pipe_discharge):
		pipe_discharge.set_leaking(discharge_active())

## Camada própria da água que sai do cano: só ela é redesenhada, a PIPE_FPS quadros/s.
class PipeDischarge extends Node2D:
	var mouth := Vector2.ZERO
	var leaking := true
	var clock := 0.0
	var frame := 0
	## Quantos desenhos já fez (os testes conferem que só esta camada anima).
	var draws := 0

	func set_leaking(value: bool) -> void:
		if value != leaking:
			leaking = value
			queue_redraw()

	func _process(delta: float) -> void:
		clock += delta
		var next := int(clock * WorldProps.PIPE_FPS) % WorldProps.PIPE_CYCLE
		if next != frame:
			frame = next
			queue_redraw()

	func _draw() -> void:
		draws += 1
		WorldProps.draw_pipe_discharge(self, mouth, frame, leaking)

func bounds() -> Rect2:
	return REGION

func pollution_at(y: float) -> float:
	var outlet: float = RestorationTask.SUSPECTS[RestorationTask.SOURCE_SUSPECT]
	return pollution * smoothstep(outlet - 10.0, outlet + 85.0, y)

func water_color(y: float) -> Color:
	return Color("5795ab").lerp(Color("6c6447"), pollution_at(y))

func _draw_stream() -> void:
	# Areia e barranco do córrego e do brejo; a areia escurece onde há óleo.
	stream_shape.draw_banks(self, func(color: Color, y: float) -> Color: return color.lerp(Color("8d845d"), pollution_at(y) * 0.8))
	# Cano, estacas e barreiras ficam em WaterOverlay, acima da água animada.

func _build_water() -> void:
	var outlet: float = RestorationTask.SUSPECTS[RestorationTask.SOURCE_SUSPECT]
	# Córrego e brejo numa só superfície: a máscara diz onde a água corre e onde
	# fica parada. Os anéis nascem junto à margem do ponto de água (WATER_POINT).
	var ring := Vector2(2186, 930) - stream_shape.bounds.position
	wetland_water = add_water(WaterSurface.create_body(stream_shape, {"speed": 30.0, "outlet_y": outlet, "pollution": pollution, "ring_center": ring, "ring_radius": 34.0}))
	stream_waters.append(wetland_water)
	pond_water = add_water(WaterSurface.create_body(pond_shape, {"ring_center": Vector2(150, 74), "ring_radius": 40.0}))
	# Cisterna: lâmina d'água no tampo e jato da torneira, logo acima do objeto
	# na ordenação por profundidade (sort_y da cisterna = CISTERN.y + 5).
	cistern_water = add_water(WaterSurface.create(Rect2(CISTERN + Vector2(-27, -68), Vector2(54, 8)), WaterSurface.STILL_SHADER, {"ring_center": Vector2(27, 4), "ring_radius": 24.0, "light_color": Color("9fc9cc")}))
	tap_water = add_water(WaterSurface.create(Rect2(CISTERN + Vector2(-2, -30), Vector2(4, 21)), WaterSurface.FLOW_SHADER, {"pixel": 1.0, "lane_width": 2.0, "banks": 0.0, "speed": 70.0, "base_color": Color("80cbd1"), "glint_color": Color("c6eef0"), "deep_color": Color("5fa9b3")}))
	for surface: WaterSurface in [cistern_water, tap_water]:
		surface.z_as_relative = false
		surface.z_index = int(CISTERN.y) + 6
	_sync_cistern_water()

func _sync_water() -> void:
	super._sync_water()
	if is_instance_valid(wetland_water):
		wetland_water.set_param("pollution", pollution)
		var held := Vector2(-1, -1)
		if barriers_placed.has(0): held.x = BARRIER_POINTS[0].y
		if barriers_placed.has(1): held.y = BARRIER_POINTS[1].y
		wetland_water.set_param("barriers", held)
	_sync_cistern_water()

func _sync_cistern_water() -> void:
	if not is_instance_valid(cistern_water):
		return
	# Sem conserto a água fica parada e turva; reparada, ondula e corre pela torneira.
	cistern_water.set_param("alive", 1.0 if repaired else 0.0)
	cistern_water.animated = repaired
	tap_water.visible = repaired
	tap_water.animated = repaired

func _draw_water_overlay() -> void:
	var canvas := water_overlay
	_draw_pond_details(canvas)
	_draw_stream_details(canvas)
	# Cano velho saindo do barranco sobre a água, com a caixa do registro (volante).
	# A descarga animada fica em PipeDischarge: o cenário não é redesenhado por quadro.
	WorldProps.draw_drain_pipe(canvas, SUSPECT_POINTS.cano, valve_closed)
	_sync_discharge()
	# Pontos de coleta: estacas de medição numeradas na margem oeste.
	for i in RestorationTask.SAMPLE_Y.size():
		draw_sample_stake(canvas, Vector2(SAMPLE_X, RestorationTask.SAMPLE_Y[i]), i + 1, int(sample_readings.get(i, -1)))
	# Barreiras de tábuas encaixadas atravessando o córrego, com estacas nas margens e o
	# óleo represado a montante enquanto a água ainda está suja.
	for i in barriers_placed:
		var y: float = BARRIER_POINTS[i].y
		var span := stream_shape.span_at(y)
		WorldProps.draw_plank_barrier(canvas, Vector2(span.x - 4, y), Vector2(span.y + 4, y), clampf(pollution * 1.4, 0.0, 1.0))
		# Lixo e óleo retidos do lado de montante da barreira.
		if pollution > 0.05:
			for k in 3:
				WorldProps.draw_trash(canvas, Vector2(span.x + 6 + k * 16, y - 14 - (k % 2) * 6), k + i, clampf(pollution * 1.6, 0.0, 1.0))

func _draw_pond_details(canvas: CanvasItem) -> void:
	for rock in [[Vector2(250, 300), 8.0], [Vector2(352, 254), 6.0]]:
		WorldProps.draw_rock_shadow(canvas, rock[0], rock[1])
	WorldProps.draw_submerged_log(canvas, Rect2(206, 324, 40, 6))
	for pad in [[Vector2(204, 238), 6.0, true], [Vector2(220, 250), 4.0, false], [Vector2(372, 300), 6.0, false], [Vector2(360, 318), 5.0, true], [Vector2(240, 352), 5.0, false], [Vector2(330, 222), 4.0, false]]:
		WorldProps.draw_lily_pad(canvas, pad[0], pad[1], pad[2])
	WorldProps.draw_pier(canvas, POND_PIER, false, POND_PIER_POSTS)
	var index := 0
	for y in range(212, 380, 24):
		index += 1
		var span := pond_shape.span_at(y)
		WorldProps.draw_reeds(canvas, Vector2(span.x - 4, y + 8), 3, index)
		if index % 2 == 0:
			WorldProps.draw_reeds(canvas, Vector2(span.y + 4, y + 8), 2, index + 5)
		else:
			WorldProps.draw_flower(canvas, Vector2(span.y + 10, y + 4), Color("f2dc91") if index % 4 == 1 else Color("e4a196"))
	for x in [188, 236, 356, 384]:
		WorldProps.draw_grass_tuft(canvas, Vector2(x, 392))
	for rock in [[Vector2(168, 220), 5.0], [Vector2(400, 360), 6.0]]:
		WorldProps.draw_bank_rock(canvas, rock[0], rock[1])

func _draw_stream_details(canvas: CanvasItem) -> void:
	# Margem leste (a oeste ficam as estacas): juncos e capim; no brejo, folhas.
	var index := 0
	for y in range(160, 1540, 56):
		index += 1
		var span := stream_shape.span_at(y)
		if index % 2 == 0:
			WorldProps.draw_reeds(canvas, Vector2(span.y + 5, y + 10), 3, index)
		else:
			WorldProps.draw_grass_tuft(canvas, Vector2(span.y + 10, y + 10))
	for x in [2178, 2290]:
		WorldProps.draw_reeds(canvas, Vector2(x, 846), 3, x)
	if pollution_at(WETLAND.get_center().y) < 0.1:
		for pad in [[Vector2(2280, 860), 6.0, true], [Vector2(2196, 900), 5.0, false], [Vector2(2268, 920), 4.0, false]]:
			WorldProps.draw_lily_pad(canvas, pad[0], pad[1], pad[2])
	# Lixo flutuante leve enquanto o trecho está contaminado.
	for item in TRASH:
		var alpha := clampf(pollution_at(item[0].y) * 1.4, 0.0, 1.0)
		if alpha > 0.08:
			WorldProps.draw_trash(canvas, item[0], item[1], alpha)

func update_cistern(is_repaired: bool) -> void:
	repaired = is_repaired
	for prop in props:
		if prop.kind == "cistern": prop.repaired = is_repaired
	_sync_cistern_water()
