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
	# Ao lado do portão (não na frente): a porta da oficina fica livre para entrar.
	{"position": Vector2(586, 370), "text": "Oficina comunitária"},
	{"position": Vector2(148, 898), "text": "Associação"},
	{"position": Vector2(1432, 470), "text": "Viveiro"},
	{"position": Vector2(520, 688), "text": "Trilha do viveiro  →"},
	# Abaixo do caminho, na saída da ponte: não bloqueia a subida até o viveiro.
	{"position": Vector2(1112, 596), "text": "Viveiro  →"},
]
const BEDS := [Rect2(1168, 640, 80, 40), Rect2(1408, 576, 80, 40), Rect2(1312, 608, 80, 72)]
## Contorno orgânico do rio, em degraus de 8–16 px: [y inicial, esquerda, direita].
## Sob a ponte (y 496–592) o leito fica reto, entre as cabeceiras.
const RIVER_SEGMENTS := [[0, 984, 1096], [48, 992, 1096], [96, 1000, 1088], [160, 992, 1080], [224, 984, 1088], [288, 976, 1096], [352, 984, 1104], [416, 992, 1096], [480, 992, 1088], [600, 984, 1096], [672, 976, 1104], [760, 968, 1112], [832, 960, 1120], [896, 952, 1112], [960, 960, 1104], [1024, 976, 1096], [1064, 984, 1096]]
## Deque de madeira na margem oeste, perto da coleta "margem": pode ser pisado.
const PIER := Rect2(956, 716, 48, 16)
const PIER_POSTS := [Vector2(986, 732), Vector2(999, 732)]
## Ruínas da ponte antiga, que caiu no mesmo trecho onde a nova é construída.
## Cabeceira oeste: pilar norte rachado (com colisão), mureta onde o tabuleiro
## se apoiava (bloqueia a beira só enquanto não há ponte) e o toco do pé sul.
const HEAD_PILLAR_FOOT := Vector2(971, 510)
const HEAD_PILLAR_SOLID := Rect2(961, 498, 20, 12)
const HEAD_LEDGE := Rect2(980, 512, 12, 64)
const HEAD_RUBBLE_FOOT := Vector2(971, 596)
const EAST_STUB_FOOT := Vector2(1098, 510)
## Apoio antigo: pilar de pedra no rio, logo abaixo da linha da ponte. O topo
## fica sob o tabuleiro novo, que passa a se apoiar nele (pilastra oeste).
const OLD_SUPPORT := Rect2(1008, 548, 24, 58)
## Pontos de inspeção da etapa INSPECT (mesmas posições do mapa, marcadores e seta).
## A cabeceira fica junto ao pilar quebrado; o apoio, sobre o pilar no rio,
## é examinado da areia da margem oeste a ~50 px.
const HEAD_INSPECT_POINT := Vector2(970, 512)
const SUPPORT_INSPECT_POINT := Vector2(1020, 594)
const TRAILS := [Rect2(64, 496, 928, 80), Rect2(400, 512, 80, 330), Rect2(242, 360, 61, 170), Rect2(688, 336, 80, 528), Rect2(288, 784, 624, 64), Rect2(1088, 512, 336, 64), Rect2(1216, 448, 96, 128), Rect2(1280, 560, 96, 152)]
var props: Array[Dictionary] = []
var bridge_built := false
var planted := false
## Água animada: camada própria entre o chão (em cache) e a ponte.
var water_layer: Node2D
var water_overlay: Node2D
var water_surfaces: Array[WaterSurface] = []
var river_water: WaterSurface
var river_shape := WaterShape.build("vila:rio", 0, WORLD.size.y, RIVER_SEGMENTS, false)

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

func _ready() -> void:
	water_layer = Node2D.new()
	water_layer.name = "WaterLayer"
	add_child(water_layer)
	_build_water()
	# A ponte e os detalhes sobre a água ficam acima da superfície animada e
	# só são redesenhados junto com o cenário estático.
	water_overlay = Node2D.new()
	water_overlay.name = "WaterOverlay"
	water_overlay.draw.connect(_draw_water_overlay)
	add_child(water_overlay)
	draw.connect(_sync_water)

func _build_water() -> void:
	river_water = add_water(WaterSurface.create_body(river_shape, {"speed": 38.0}))

func add_water(surface: WaterSurface) -> WaterSurface:
	water_surfaces.append(surface)
	water_layer.add_child(surface)
	return surface

## Chamado sempre que o cenário estático é redesenhado (mudança de missão).
func _sync_water() -> void:
	if is_instance_valid(river_water):
		var origin := river_shape.bounds.position
		var top := BRIDGE.position.y - origin.y
		var bottom := BRIDGE.end.y - origin.y
		var left := RIVER.position.x - origin.x
		# O apoio antigo de pedra forma espuma rio abaixo nos dois casos; com a
		# ponte nova ele é a pilastra oeste do tabuleiro.
		var support := Rect2(OLD_SUPPORT.position - origin, OLD_SUPPORT.size)
		river_water.set_param("obstacle_a", Vector4(support.position.x, support.position.y, support.size.x, support.size.y))
		if bridge_built:
			river_water.set_param("obstacle_b", Vector4(left + 64, top + 4, 6, bottom - top - 6))
			river_water.set_param("shadow_band", Vector2(bottom, bottom + 6))
		else:
			# Toco da margem leste: a água bate e forma espuma junto à borda.
			river_water.set_param("obstacle_b", Vector4(left + RIVER.size.x - 2, top + 2, 6, bottom - top - 4))
			river_water.set_param("shadow_band", Vector2(-1, -1))
		# Estacas do deque: ondinhas e espuma rio abaixo.
		for i in PIER_POSTS.size():
			var post: Vector2 = PIER_POSTS[i] - origin
			river_water.set_param(["obstacle_c", "obstacle_d"][i], Vector4(post.x - 2, post.y - 4, 5, 8))
	if is_instance_valid(water_overlay):
		water_overlay.queue_redraw()

func _draw_water_overlay() -> void:
	var canvas := water_overlay
	_draw_river_details(canvas)
	WorldProps.draw_pier(canvas, PIER, true, PIER_POSTS)
	# Ruínas da ponte antiga: a mureta da cabeceira e o apoio no rio ficam sob o
	# tabuleiro novo; os pilares das margens, por cima dele.
	WorldProps.draw_bridge_head_ledge(canvas, HEAD_LEDGE, bridge_built)
	if bridge_built:
		# Topo sob o tabuleiro: só o trecho abaixo da borda da ponte aparece.
		var below := Rect2(OLD_SUPPORT.position.x, BRIDGE.end.y, OLD_SUPPORT.size.x, OLD_SUPPORT.end.y - BRIDGE.end.y)
		WorldProps.draw_old_support(canvas, below, true)
	else:
		WorldProps.draw_old_support(canvas, OLD_SUPPORT, false)
	if bridge_built:
		canvas.draw_rect(Rect2(1056, 574, 6, 5), Color("5f4b35"))
		for x in range(976, 1104, 8):
			canvas.draw_rect(Rect2(x, 512, 6, 64), Color("a87e4e"))
			canvas.draw_rect(Rect2(x + 2, 516, 2, 56), Color("d7b777"))
		canvas.draw_rect(Rect2(976, 512, 128, 5), Color("6d583e"))
		canvas.draw_rect(Rect2(976, 571, 128, 5), Color("6d583e"))
	WorldProps.draw_bridge_head_pillar(canvas, HEAD_PILLAR_FOOT, bridge_built)
	WorldProps.draw_bridge_head_rubble(canvas, HEAD_RUBBLE_FOOT)
	WorldProps.draw_bridge_east_stub(canvas, EAST_STUB_FOOT)

## Vegetação aquática, pedras e um tronco submerso; tudo estático.
func _draw_river_details(canvas: CanvasItem) -> void:
	for pad in [[Vector2(1104, 806), 6.0, true], [Vector2(1094, 822), 4.0, false], [Vector2(970, 916), 6.0, false], [Vector2(984, 936), 5.0, true], [Vector2(1010, 302), 5.0, false], [Vector2(1078, 668), 4.0, false]]:
		WorldProps.draw_lily_pad(canvas, pad[0], pad[1], pad[2])
	WorldProps.draw_submerged_log(canvas, Rect2(1022, 858, 36, 6))
	for rock in [[Vector2(1062, 420), 6.0], [Vector2(1010, 1000), 7.0], [Vector2(1040, 150), 5.0]]:
		WorldProps.draw_rock_shadow(canvas, rock[0], rock[1])
	# Juncos, capim, seixos maiores e florzinhas na areia das margens, longe da ponte e das trilhas.
	var index := 0
	for y in range(24, 1080, 72):
		index += 1
		if y > 470 and y < 620:
			continue
		var span := river_shape.span_at(y)
		if index % 2 == 0:
			WorldProps.draw_reeds(canvas, Vector2(span.x - 5, y + 6), 3, index)
		else:
			WorldProps.draw_grass_tuft(canvas, Vector2(span.x - 10, y + 6))
		if index % 3 == 0:
			WorldProps.draw_reeds(canvas, Vector2(span.y + 5, y + 30), 2, index + 3)
		else:
			WorldProps.draw_grass_tuft(canvas, Vector2(span.y + 10, y + 30))
		if index % 4 == 1:
			WorldProps.draw_flower(canvas, Vector2(span.y + 14, y + 12), Color("f2dc91") if index % 8 == 1 else Color("e4a196"))
	for rock in [[Vector2(968, 140), 5.0], [Vector2(1114, 994), 6.0], [Vector2(1112, 252), 4.0]]:
		WorldProps.draw_bank_rock(canvas, rock[0], rock[1])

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
	# Só a parte do corpo sobre a água precisa estar na ponte; exigir o corpo inteiro
	# travava o jogador na cabeceira quando um passo cruzava a borda do rio.
	var wet := river_shape.overlap(body)
	if wet.has_area() and not (bridge_built and BRIDGE.encloses(wet)) and not PIER.encloses(wet):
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
	if HEAD_PILLAR_SOLID.intersects(body):
		return false
	if not bridge_built and HEAD_LEDGE.intersects(body):
		return false
	return true

func _draw() -> void:
	draw_rect(WORLD, Color("91b977"))
	for patch in [Rect2(24, 32, 930, 260), Rect2(12, 890, 870, 230), Rect2(1120, 24, 480, 240), Rect2(1110, 730, 490, 370)]:
		draw_style_box(EcoTheme.panel(Color("85ad6c"), 96), patch)
	for y in range(0, 1088, 32):
		for x in range(0, 1600, 32):
			var noise := (x * 13 + y * 7) % 101
			if noise < 48:
				draw_rect(Rect2(x + 8, y + 12, 4, 2), Color("7eaf5d"))
				draw_rect(Rect2(x + 20, y + 22, 2, 4), Color("9bca79"))
			if noise > 91 and x < 960:
				_flower(Vector2(x + 12, y + 14), Color("f2dc91") if noise % 2 else Color("e4a196"))
	# Areia, barranco e leito seguem o contorno orgânico (river_shape). A água
	# animada vem de WaterLayer; ponte, deque e plantas, de WaterOverlay.
	river_shape.draw_banks(self)
	_paths(TRAILS)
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

func _paths(trails: Array) -> void:
	for trail in trails:
		draw_style_box(EcoTheme.panel(Color("a9ac77"), 16), trail.grow(5))
	for trail in trails:
		draw_style_box(EcoTheme.panel(Color("d9c89a"), 14), trail)
	for trail in trails:
		var along_x: bool = trail.size.x > trail.size.y
		var length: float = trail.size.x if along_x else trail.size.y
		for i in range(12, int(length) - 8, 21):
			var offset := float((i * 13) % 21 - 10)
			var point: Vector2 = trail.position + (Vector2(i, trail.size.y * 0.5 + offset) if along_x else Vector2(trail.size.x * 0.5 + offset, i))
			draw_rect(Rect2(point, Vector2(3 + i % 3, 2)), Color("c4b386"))

const HOUSE_ART := [preload("res://assets/world/house_plaza.svg"), preload("res://assets/world/house_workshop.svg"), preload("res://assets/world/house_association.svg"), preload("res://assets/world/house_nursery.svg")]

func _house(rect: Rect2, roof: Color, title: String) -> void:
	var index := 0
	if title.contains("Oficina"): index = 1
	elif title.contains("Associação"): index = 2
	elif title.contains("Viveiro") or title.contains("Abrigo"): index = 3
	# A arte tem transparência real; nenhum retângulo escuro cobre o terreno.
	draw_texture_rect(HOUSE_ART[index], rect, false)

func _tree(base: Vector2, small: bool = false, yellow: bool = false, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	var scale_factor := 0.75 if small else 1.0
	canvas.draw_set_transform(base, 0, Vector2.ONE * scale_factor)
	CharacterArt.draw_shadow(canvas, Vector2.ZERO)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-11, 4), Vector2(-5, -7), Vector2(-7, -38), Vector2(4, -42), Vector2(7, -8), Vector2(13, 3), Vector2(4, 1), Vector2(0, 5)]), Color("725635"))
	canvas.draw_line(Vector2(-3, -30), Vector2(-2, 0), Color("a18150"), 3)
	var crown := Color("bba44d") if yellow else Color("457851")
	var outline := PackedVector2Array([Vector2(-35, -39), Vector2(-38, -50), Vector2(-30, -60), Vector2(-22, -62), Vector2(-17, -74), Vector2(-6, -79), Vector2(9, -78), Vector2(20, -72), Vector2(22, -64), Vector2(33, -60), Vector2(39, -49), Vector2(36, -36), Vector2(31, -32), Vector2(27, -22), Vector2(14, -17), Vector2(3, -20), Vector2(-8, -15), Vector2(-23, -18), Vector2(-30, -26), Vector2(-36, -30)])
	canvas.draw_colored_polygon(outline, crown.darkened(0.27))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-32, -48), Vector2(-25, -57), Vector2(-15, -60), Vector2(-12, -71), Vector2(1, -75), Vector2(15, -71), Vector2(18, -62), Vector2(31, -55), Vector2(35, -44), Vector2(26, -35), Vector2(16, -36), Vector2(8, -30), Vector2(-5, -33), Vector2(-15, -29), Vector2(-26, -34)]), crown)
	for patch in [Rect2(-20, -52, 11, 4), Rect2(-6, -66, 13, 5), Rect2(14, -51, 12, 4), Rect2(-6, -43, 9, 3), Rect2(-23, -44, 5, 3)]:
		canvas.draw_rect(patch, crown.lightened(0.18))
	canvas.draw_set_transform(Vector2.ZERO)

func _flower(point: Vector2, color: Color) -> void:
	draw_rect(Rect2(point, Vector2(2, 6)), Color("4e8d52"))
	draw_rect(Rect2(point + Vector2(-2, -2), Vector2(6, 4)), color)

func _sign(point: Vector2, title: String, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	# Placa de madeira pixel-art: duas tábuas com veios, moldura, pregos, postes com
	# sombra de contato, seta entalhada (quando o texto tem → ou ←) e letreiro claro
	# com contorno escuro. Mesma área de antes (ver Exploration.sign_board).
	var arrow := 1 if title.contains("→") else -1 if title.contains("←") else 0
	var text := title.replace("→", "").replace("←", "").strip_edges()
	var arrow_space := 14.0 if arrow != 0 else 0.0
	var font_size := 12
	var text_width := EcoTheme.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while text_width > 92 - arrow_space and font_size > 8:
		font_size -= 1
		text_width = EcoTheme.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var width := clampf(text_width + 18 + arrow_space, 60, 110)
	var height := 24.0
	var left := point + Vector2((104.0 - width) * 0.5, -11)
	var outline := EcoTheme.WOOD_OUTLINE
	# Postes fincados, com sombra de contato no chão.
	CharacterArt.draw_shadow(canvas, point + Vector2(52, 17))
	for x in [width * 0.18, width * 0.82 - 5.0]:
		var post := Rect2(left + Vector2(x, height - 2), Vector2(5, 33 - height))
		canvas.draw_rect(Rect2(post.position.x - 2, post.end.y - 1, 9, 3), Color(0.10, 0.08, 0.05, 0.35))
		canvas.draw_rect(post.grow(1), outline)
		canvas.draw_rect(post, EcoTheme.WOOD_SHADOW)
		canvas.draw_rect(Rect2(post.position, Vector2(2, post.size.y)), EcoTheme.WOOD)
	# Moldura escura e tábuas.
	var board := Rect2(left, Vector2(width, height))
	canvas.draw_rect(board.grow(1), outline)
	canvas.draw_rect(board, EcoTheme.WOOD_SHADOW)
	var inner := board.grow(-2)
	var seam := inner.position.y + floorf(inner.size.y * 0.5)
	canvas.draw_rect(inner, EcoTheme.WOOD)
	canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), EcoTheme.WOOD_HIGHLIGHT)
	canvas.draw_rect(Rect2(inner.position.x, seam, inner.size.x, 1), EcoTheme.WOOD_OUTLINE.lerp(EcoTheme.WOOD_SHADOW, 0.5))
	canvas.draw_rect(Rect2(inner.position.x, seam + 1, inner.size.x, 1), EcoTheme.WOOD_LIGHT)
	# Veios determinísticos (mesmo desenho a cada redraw).
	var seed := absi(hash(title))
	for k in 7:
		var gx := inner.position.x + 3 + float((seed >> k) % int(maxf(inner.size.x - 18, 1)))
		var gy := inner.position.y + 3 + (k % 2) * floorf(inner.size.y * 0.5) + float((seed >> (k + 3)) % 5)
		canvas.draw_rect(Rect2(gx, gy, 6 + (k * 3) % 9, 1), EcoTheme.WOOD_GRAIN)
	canvas.draw_rect(Rect2(inner.position.x, inner.end.y - 1, inner.size.x, 1), EcoTheme.WOOD_GRAIN)
	# Pregos de latão nos cantos.
	for nail in [inner.position + Vector2(1, 1), Vector2(inner.end.x - 3, inner.position.y + 1), Vector2(inner.position.x + 1, inner.end.y - 3), inner.end - Vector2(3, 3)]:
		canvas.draw_rect(Rect2(nail, Vector2(2, 2)), EcoTheme.BRASS)
		canvas.draw_rect(Rect2(nail, Vector2(1, 1)), EcoTheme.BRASS_LIGHT)
	# Seta entalhada na ponta indicada: sulco escuro com luz na borda de baixo.
	var text_left := inner.position.x + (inner.size.x - arrow_space - text_width) * 0.5
	if arrow != 0:
		var tip_x := inner.end.x - 4.0 if arrow > 0 else inner.position.x + 4.0
		var cy := inner.get_center().y
		var back := tip_x - 10.0 * arrow
		var shape := PackedVector2Array([Vector2(back, cy - 1.5), Vector2(tip_x - 5.0 * arrow, cy - 1.5), Vector2(tip_x - 5.0 * arrow, cy - 4.5), Vector2(tip_x, cy), Vector2(tip_x - 5.0 * arrow, cy + 4.5), Vector2(tip_x - 5.0 * arrow, cy + 1.5), Vector2(back, cy + 1.5)])
		var lit := PackedVector2Array()
		for v in shape: lit.append(v + Vector2(0, 1))
		canvas.draw_colored_polygon(lit, EcoTheme.WOOD_HIGHLIGHT)
		canvas.draw_colored_polygon(shape, Color("3b2415"))
		if arrow < 0:
			text_left += arrow_space
	# Letreiro pintado: claro, com contorno escuro para ler sobre a madeira.
	var baseline := inner.position.y + (inner.size.y - EcoTheme.DISPLAY.get_height(font_size)) * 0.5 + EcoTheme.DISPLAY.get_ascent(font_size)
	var at := Vector2(roundf(text_left), roundf(baseline))
	canvas.draw_string_outline(EcoTheme.DISPLAY, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, outline)
	canvas.draw_string(EcoTheme.DISPLAY, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("fbefcf"))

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
		"cistern": WorldProps.draw_cistern(canvas, point, prop.get("repaired", false))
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
			if prop.get("empty", false):
				canvas.draw_rect(Rect2(point + Vector2(-14, -25), Vector2(28, 8)), Color("634d36"))
			else:
				canvas.draw_set_transform(point + Vector2(-2, -29), 0, Vector2.ONE * 0.8)
				WorldProps.draw_tool(canvas, "plant")
				canvas.draw_set_transform(Vector2.ZERO)
		"bin":
			canvas.draw_rect(Rect2(point, Vector2(18, 26)), Color("667b65"))
			canvas.draw_rect(Rect2(point + Vector2(-2, -2), Vector2(22, 5)), Color("456551"))
		"drums":
			for i in range(3):
				var drum := point + Vector2(-22 + i * 17, -18 + (i % 2) * 4)
				canvas.draw_rect(Rect2(drum, Vector2(15, 20)), Color("7f4f3a") if i != 1 else Color("5d6b70"))
				canvas.draw_rect(Rect2(drum + Vector2(0, 5), Vector2(15, 2)), Color("a0715a"))
				canvas.draw_rect(Rect2(drum + Vector2(0, 13), Vector2(15, 2)), Color("a0715a"))
				canvas.draw_rect(Rect2(drum + Vector2(3, 2), Vector2(3, 3)), Color("b88b4c"))
		"tires":
			for i in range(4):
				var tire := point + Vector2(-18 + (i % 2) * 20, -4 - (i / 2) * 9)
				canvas.draw_circle(tire, 9, Color("2e3230"))
				canvas.draw_circle(tire, 4, Color("6d7b5e"))

func bounds() -> Rect2:
	return WORLD
