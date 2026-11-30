class_name VillageWorld
extends Node2D
## Vila original em pixel art. A geometria desenhada também define as colisões.
const WORLD := Rect2(0, 0, 1600, 1088)
const RIVER := Rect2(992, 0, 96, 1088)
const BRIDGE := Rect2(976, 512, 128, 64)
const HOUSES := [Rect2(160, 160, 224, 208), Rect2(640, 144, 224, 208), Rect2(128, 704, 224, 176), Rect2(1216, 288, 240, 160)]
## A árvore que ficava em (920, 432) saiu para o painel do rio caber na grama, fora da rua.
const TREES := [Vector2(420, 176), Vector2(496, 160), Vector2(572, 192), Vector2(896, 256), Vector2(944, 352), Vector2(864, 384), Vector2(1120, 192), Vector2(1216, 160), Vector2(1328, 192), Vector2(1456, 160), Vector2(1152, 768), Vector2(1248, 832), Vector2(1456, 800), Vector2(1512, 736), Vector2(416, 944), Vector2(512, 992), Vector2(736, 960), Vector2(864, 960)]
## Painel do rio: na grama ao norte da rua principal, logo antes da cabeceira da ponte.
## Lido da rua (o jogador fica de frente para ele, ~30 px abaixo).
const BOARD_POSITION := Vector2(896, 466)
const NURSERY_POSITION := Vector2(1256, 476)
## Placas ao lado dos caminhos, na grama: nenhuma invade trilha, porta, ruína, casa,
## árvore ou ponto de interação (tests/test_village_scenery.gd).
const SIGNS := [
	# À esquerda do caminho que sai da porta da Casa da praça.
	{"position": Vector2(120, 384), "text": "Casa da praça"},
	# Ao lado do portão (não na frente): a porta da oficina fica livre para entrar.
	{"position": Vector2(566, 372), "text": "Oficina comunitária"},
	# À esquerda da entrada da Associação, longe da porta.
	{"position": Vector2(96, 900), "text": "Associação"},
	# À direita da estufa, sem tapar a porta de vidro.
	{"position": Vector2(1440, 476), "text": "Viveiro"},
	# Na grama ao sul da rua, entre a trilha da oficina e o rio: aponta para a ponte.
	{"position": Vector2(782, 600), "text": "Trilha do viveiro  →"},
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
## Calçamento de paralelepípedos na praça (junção do caminho da Casa da praça com a rua).
## Bancos da praça (posições e colisões de sempre).
const BENCHES := [Vector2(440, 416), Vector2(584, 592)]
const PLAZA := Rect2(204, 484, 136, 104)
## Lajotas diante das portas: Casa da praça, Oficina, Associação e Viveiro.
const DOOR_YARDS := [Rect2(238, 346, 52, 24), Rect2(704, 338, 80, 22), Rect2(208, 856, 48, 30), Rect2(1264, 424, 40, 24)]
## Pisantes da porta da Associação até a trilha do sul.
const STEPPING_STONES := [[Vector2(262, 872), Vector2(300, 848), 3]]
## Canteiros de flores junto às casas (abrem conforme a Saúde de VerdeVale).
const FLOWER_BEDS := [Rect2(310, 372, 64, 12), Rect2(776, 356, 60, 10), Rect2(276, 884, 60, 10), Rect2(1320, 452, 56, 10)]
## Hortinhas com cerca baixa na frente: ao lado da Casa da praça e do Viveiro.
const VEG_GARDENS := [Rect2(400, 296, 64, 32), Rect2(1136, 388, 56, 30)]
const FENCES := [[Vector2(396, 336), Vector2(468, 336)], [Vector2(1132, 424), Vector2(1196, 424)]]
## Arbustos: [pé, raio, escuro, cor da flor, faixa de saúde em que floresce].
const BUSHES := [
	[Vector2(484, 340), 12.0, false, Color("e48aa8"), 1],
	[Vector2(140, 334), 13.0, true, Color("f4f1e4"), 3],
	[Vector2(624, 338), 11.0, false, Color("e4a196"), 1],
	[Vector2(368, 872), 12.0, false, Color("f4f1e4"), 2],
	[Vector2(612, 462), 10.0, false, Color("f2dc91"), 0],
	[Vector2(1160, 484), 13.0, true, Color("c36fb0"), 3],
	[Vector2(1500, 548), 12.0, false, Color("e48aa8"), 2],
	[Vector2(612, 756), 13.0, true, Color("b48fd0"), 2],
	[Vector2(900, 880), 11.0, false, Color("f2dc91"), 1],
	[Vector2(1340, 880), 14.0, true, Color("e06b5a"), 4],
	[Vector2(1210, 868), 10.0, false, Color("f2dc91"), 1],
	[Vector2(60, 470), 11.0, true, Color("f4f1e4"), 2],
	[Vector2(560, 1010), 12.0, false, Color("e48aa8"), 3],
]
## Caixotes junto às paredes da oficina e vasos nas portas.
const CRATES := [[Vector2(626, 300), true], [Vector2(882, 338), false]]
const POTS := [[Vector2(200, 890), Color("e06b5a")], [Vector2(264, 890), Color("f2dc91")], [Vector2(1318, 446), Color("e48aa8")]]
## Bandeirinhas da praça aos 100%: pontas dos cordões (os mastros ficam 44 px abaixo).
const BUNTING := [[Vector2(196, 446), Vector2(348, 446)], [Vector2(348, 446), Vector2(500, 446)]]
## Pontos onde nenhuma decoração pode ficar: coletas, latas, porta da oficina, canteiro.
## Cópia de Villagers.VILLAGE/CANS/CIDA_GARDEN (sem depender do script dos moradores,
## que usa o autoload); tests/test_village_scenery.gd confere que continuam iguais.
const VILLAGER_SPOTS := [Vector2(232, 624), Vector2(520, 905), Vector2(905, 690), Vector2(820, 470), Vector2(565, 700), Vector2(214, 996), Vector2(1520, 640)]
const CIDA_GARDEN := Rect2(556, 880, 84, 50)
const KEEP_CLEAR := [Vector2(310, 450), Vector2(744, 650), Vector2(600, 830), Vector2(348, 940), Vector2(780, 900), Vector2(920, 760), Vector2(744, 360), Vector2(1352, 652), Vector2(540, 510)]
## Gramado por faixa de saúde (0, 25, 50, 75, 100%): mais verde e saturado.
const GRASS_BY_BAND := [Color("98b578"), Color("93b876"), Color("8dba72"), Color("86bc6c"), Color("7fbf66")]
const BED_BLOOM := [0.15, 0.35, 0.6, 0.85, 1.0]
## Muda quando a faixa de saúde da vila muda (para o canto dos pássaros acompanhar).
signal life_changed(band: int)
var props: Array[Dictionary] = []
## Faixa da Saúde de VerdeVale desenhada agora (-1 antes do _ready).
var health_band := -1
var wildlife: WildlifeLayer
## Flores, capim, pedras e cogumelos do chão (desenhados no cenário estático).
var ground_decor: Array[Dictionary] = []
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
		# Colisão do tamanho da tabuleta desenhada (placas curtas ocupam menos grama).
		var drawn := sign_rect(sign.position, sign.text)
		props.append({"kind": "sign", "position": sign.position, "text": sign.text, "id": "sign:%d" % i, "sort_y": sign.position.y + 22, "solid": Rect2(drawn.position.x, sign.position.y - 8, drawn.size.x, 30)})
	# Bancos da praça: o primeiro com encosto, o segundo sem (WorldProps.draw_bench).
	for i in BENCHES.size():
		var point: Vector2 = BENCHES[i]
		props.append({"kind": "bench", "position": point, "variant": i % 2, "bench_index": i, "sort_y": point.y + 20, "solid": Rect2(point + Vector2(-2, -8), Vector2(52, 28))})
	props.append({"kind": "board", "position": BOARD_POSITION, "sort_y": BOARD_POSITION.y + 18, "solid": Rect2(BOARD_POSITION + Vector2(-30, -12), Vector2(60, 32))})
	_add_scenery_props()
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
	if not self is RestorationWorld:
		_build_ground_decor()
		wildlife = WildlifeLayer.new()
		wildlife.name = "WildlifeLayer"
		add_child(wildlife)
		wildlife.setup(self, perch_points(), flower_spots(), BUNTING)
		# Busca o autoload pelo caminho: o mundo também é montado por scripts de teste e
		# pela prévia de capítulos, onde o nome global pode não estar registrado.
		var state := get_node_or_null("/root/GameState")
		set_health(int(state.call("health_percent")) if state != null else 0)
		if state != null:
			state.connect("health_gained", _on_health_gained)

func _on_health_gained(_id: String, _before: int, after: int) -> void:
	set_health(after)

## Faixa da Saúde de VerdeVale (0–4) para um percentual, nas faixas de VillageHealth.RANKS.
static func health_band_of(percent: int) -> int:
	var band := 0
	for i in VillageHealth.RANKS.size():
		if percent >= int(VillageHealth.RANKS[i][0]):
			band = i
	return band

## Ajusta flores, gramado, arbustos e fauna à saúde da vila. O cenário estático só é
## redesenhado quando a faixa muda; os props (arbustos floridos, pitangas) são refeitos
## pela cena que os desenha.
func set_health(percent: int) -> void:
	var band := health_band_of(percent)
	if band == health_band:
		return
	var first := health_band < 0
	health_band = band
	queue_redraw()
	if is_instance_valid(wildlife):
		wildlife.set_band(band)
	if not first:
		var host := get_parent()
		if host != null and host.has_method("_rebuild_props"):
			host.call("_rebuild_props")
	for child in get_children():
		if child.name == "Scenery" and child is CanvasItem:
			child.queue_redraw()
	life_changed.emit(band)

## Intensidade sugerida para o canto dos pássaros (0–1). O áudio de ambiente pode ler
## isto (ou ouvir `life_changed`) sem depender da arte.
func birdsong_level() -> float:
	return [0.35, 0.5, 0.65, 0.82, 1.0][maxi(health_band, 0)]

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
	props.append({"kind": "tree", "position": base, "small": small, "yellow": false, "species": tree_species(base, small), "sort_y": base.y, "solid": Rect2(base + Vector2(-17, -14) * factor, Vector2(34, 24) * factor)})

## Espécie de cada árvore, fixa pela posição: copa arredondada, copa média ou ipê-amarelo.
static func tree_species(base: Vector2, small: bool) -> String:
	var roll := VillageDecor.hash_point(base, 17) % 100
	if small:
		return "round" if roll < 55 else "medium" if roll < 95 else "ipe"
	return "ipe" if roll < 20 else "round" if roll < 62 else "medium"

## Arbustos, cercas, caixotes e vasos (com profundidade). Colisão só nos arbustos
## grandes, nas cercas e nos caixotes, sempre fora dos caminhos e das interações.
func _add_scenery_props() -> void:
	for bush in BUSHES:
		var base: Vector2 = bush[0]
		var size: float = bush[1]
		var solid := Rect2(base + Vector2(-size * 0.7, -6), Vector2(size * 1.4, 8)) if size >= 12.0 else Rect2(-100, -100, 0, 0)
		props.append({"kind": "bush", "position": base, "size": size, "dark": bush[2], "flower": bush[3], "bloom_band": bush[4], "seed": VillageDecor.hash_point(base, 7), "sort_y": base.y, "solid": solid})
	for fence in FENCES:
		var from: Vector2 = fence[0]
		var to: Vector2 = fence[1]
		props.append({"kind": "fence", "position": from, "to": to, "sort_y": from.y, "solid": Rect2(from + Vector2(-2, -4), Vector2(to.x - from.x + 4, 6))})
	for crate in CRATES:
		var base: Vector2 = crate[0]
		props.append({"kind": "crate", "position": base, "stacked": crate[1], "sort_y": base.y, "solid": Rect2(base + Vector2(-8, -6), Vector2(16, 7))})
	for pot in POTS:
		props.append({"kind": "pot", "position": pot[0], "flower": pot[1], "sort_y": pot[0].y, "solid": Rect2(-100, -100, 0, 0)})

func depth_props() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var band := maxi(health_band, 0)
	for prop in props:
		if prop.kind in ["tree", "bush", "pot", "bench"]:
			var copy: Dictionary = prop.duplicate()
			copy.band = band
			result.append(copy)
		else:
			result.append(prop)
	if planted:
		result.append({"kind": "tree", "position": Vector2(1352, 652), "small": false, "yellow": true, "species": "ipe", "band": band, "sort_y": 652.0})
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
	var band := maxi(health_band, 0)
	var grass := grass_color()
	draw_rect(WORLD, grass)
	for patch in [Rect2(24, 32, 930, 260), Rect2(12, 890, 870, 230), Rect2(1120, 24, 480, 240), Rect2(1110, 730, 490, 370)]:
		draw_style_box(EcoTheme.panel(grass.darkened(0.07), 96), patch)
	# Lâminas de grama: uma textura em cache repetida (≈120 comandos para o mapa todo).
	VillageDecor.tile(self, VillageDecor.grass_tile(), WORLD)
	# Areia, barranco e leito seguem o contorno orgânico (river_shape). A água
	# animada vem de WaterLayer; ponte, deque e plantas, de WaterOverlay.
	river_shape.draw_banks(self)
	_paths(TRAILS)
	VillageDecor.draw_paving(self, PLAZA)
	VillageDecor.draw_ipe_mosaic(self, PLAZA.get_center().round())
	for yard in DOOR_YARDS:
		VillageDecor.draw_paving(self, yard, true)
	for stones in STEPPING_STONES:
		VillageDecor.draw_stepping_stones(self, stones[0], stones[1], stones[2])
	_draw_ground_decor(band, grass)
	_house(HOUSES[0], Color("c77962"), "Casa da praça")
	_house(HOUSES[1], Color("6c8f97"), "Oficina comunitária")
	_house(HOUSES[2], Color("ad9662"), "Associação")
	_house(HOUSES[3], Color("6f9d67"), "Viveiro")
	# Cerca do pomar (mesma área de colisão de antes): tábuas com contorno e luz.
	draw_rect(Rect2(1158, 950, 352, 3), Color(0.12, 0.16, 0.1, 0.22))
	for y in [924, 938]:
		draw_rect(Rect2(1160, y - 1, 349, 6), EcoTheme.WOOD_OUTLINE)
		draw_rect(Rect2(1160, y, 349, 4), Color("c9a46b"))
		draw_rect(Rect2(1160, y, 349, 1), Color("e6c88e"))
		draw_rect(Rect2(1160, y + 3, 349, 1), Color("a07c4c"))
	for x in range(1160, 1512, 48):
		draw_rect(Rect2(x - 1, 911, 7, 42), EcoTheme.WOOD_OUTLINE)
		draw_rect(Rect2(x, 912, 5, 40), Color("b58a55"))
		draw_rect(Rect2(x, 912, 1, 40), Color("dcb87e"))
		draw_rect(Rect2(x, 911, 5, 1), Color("dcb87e"))
	for bed in [Rect2(1168, 640, 80, 40), Rect2(1408, 576, 80, 40)]:
		_wood_frame(bed)
		var soil: Rect2 = bed.grow(-4)
		draw_rect(soil, Color("7a5c40"))
		for x in range(int(soil.position.x) + 8, int(soil.end.x) - 4, 16):
			draw_rect(Rect2(x - 1, soil.position.y + 6, 3, soil.size.y - 12), Color("6a4e36"))
			draw_circle(Vector2(x, soil.position.y + 12), 5.0, Color("3a6d43"))
			draw_circle(Vector2(x - 1, soil.position.y + 11), 3.5, Color("5f9d55"))
			draw_rect(Rect2(x - 2, soil.position.y + 8, 2, 1), Color("9acb74"))
			draw_circle(Vector2(x + 3, soil.position.y + 23), 4.0, Color("3a6d43"))
			draw_circle(Vector2(x + 2, soil.position.y + 22), 2.5, Color("67a356"))
	# Canteiro do tutorial: só a moldura e a terra; cova, muda e terra molhada vêm da
	# camada TutorialPlot (exploration.gd).
	_wood_frame(Rect2(1312, 608, 80, 72))
	draw_rect(Rect2(1318, 614, 68, 60), Color("8a6b4d"))
	draw_rect(Rect2(1318, 614, 68, 2), Color("6f553c"))
	for k in 9:
		draw_rect(Rect2(1322 + (k * 23) % 60, 620 + (k * 17) % 50, 2, 1), Color("a3866a"))

## Moldura de tábuas com contorno, luz em cima e cantos com pregos.
func _wood_frame(rect: Rect2) -> void:
	draw_rect(rect.grow(2), Color(0.12, 0.16, 0.1, 0.2))
	draw_rect(rect.grow(1), EcoTheme.WOOD_OUTLINE)
	draw_rect(rect, Color("a8794a"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), Color("d1a066"))
	draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), Color("7a5232"))
	for corner in [rect.position + Vector2(1, 1), Vector2(rect.end.x - 3, rect.position.y + 1), Vector2(rect.position.x + 1, rect.end.y - 3), rect.end - Vector2(3, 3)]:
		draw_rect(Rect2(corner, Vector2(2, 2)), EcoTheme.BRASS)

## Caminhos de terra batida (VillageDecor.draw_trails). Os retângulos continuam sendo o
## traçado de referência: colisão, som dos passos, poças e mapa não mudam.
func _paths(trails: Array) -> void:
	VillageDecor.draw_trails(self, trails, grass_color())

## Cor do gramado: na vila acompanha a saúde; a clareira mantém o seu tom.
func grass_color() -> Color:
	if self is RestorationWorld:
		return Color("7da467")
	return GRASS_BY_BAND[maxi(health_band, 0)]

const HOUSE_ART := [preload("res://assets/world/house_plaza.svg"), preload("res://assets/world/house_workshop.svg"), preload("res://assets/world/house_association.svg"), preload("res://assets/world/house_nursery.svg")]

func _house(rect: Rect2, roof: Color, title: String) -> void:
	var index := 0
	if title.contains("Oficina"): index = 1
	elif title.contains("Associação"): index = 2
	elif title.contains("Viveiro") or title.contains("Abrigo"): index = 3
	# A arte tem transparência real; nenhum retângulo escuro cobre o terreno.
	draw_texture_rect(HOUSE_ART[index], rect, false)

func _tree(base: Vector2, small: bool = false, yellow: bool = false, canvas: CanvasItem = null) -> void:
	_tree_species(base, small, "ipe" if yellow else tree_species(base, small), 0, canvas)

func _tree_species(base: Vector2, small: bool, species: String, band: int, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	VillageDecor.draw_tree(canvas, base, species, 0.75 if small else 1.0, VillageDecor.hash_point(base, 3), band)

func _flower(point: Vector2, color: Color) -> void:
	draw_rect(Rect2(point, Vector2(2, 6)), Color("4e8d52"))
	draw_rect(Rect2(point + Vector2(-2, -2), Vector2(6, 4)), color)

func _sign(point: Vector2, title: String, canvas: CanvasItem = null) -> void:
	if canvas == null:
		canvas = self
	# Placa de madeira pixel-art: duas tábuas com veios, moldura, pregos, postes com
	# sombra de contato, seta entalhada (quando o texto tem → ou ←) e letreiro claro
	# com contorno escuro. Mesma área de antes (ver Exploration.sign_board).
	var layout := sign_layout(title)
	var arrow: int = layout.arrow
	var text: String = layout.text
	var arrow_space: float = layout.arrow_space
	var font_size: int = layout.font_size
	var text_width: float = layout.text_width
	var width: float = layout.width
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
	# Letreiro nítido: fonte MSDF própria das placas (não é reamostrada pelo zoom da
	# câmera), posição inteira, sombra de 1 px e contorno escuro fino.
	var font := sign_font()
	var baseline := inner.position.y + (inner.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	var at := Vector2(roundf(text_left), roundf(baseline))
	assert(at == sign_text_origin(point, title))
	canvas.draw_string(font, at + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(outline, 0.85))
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, outline)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("fbefcf"))

func _bench(point: Vector2, canvas: CanvasItem = null, prop: Dictionary = {}) -> void:
	if canvas == null:
		canvas = self
	WorldProps.draw_bench(canvas, point, int(prop.get("variant", WorldProps.BENCH_BACKREST)), self is StormWorld, bench_extra(prop))

## Detalhe do banco conforme a Saúde de VerdeVale: folhas caídas na vila em alerta, vaso
## com muda a partir de 50% e um gatinho cochilando na vila modelo (100%).
static func bench_extra(prop: Dictionary) -> String:
	if not prop.has("band") or not prop.has("bench_index"):
		return ""
	var band: int = prop.band
	var index: int = prop.bench_index
	if index == 1:
		return "cat" if band >= 4 else "leaves" if band <= 1 else ""
	return "pot" if band >= 2 else ""

func draw_prop(canvas: CanvasItem, prop: Dictionary) -> void:
	var point: Vector2 = prop.position
	match prop.kind:
		"cistern": WorldProps.draw_cistern(canvas, point, prop.get("repaired", false))
		"tree": _tree_species(point, prop.small, "ipe" if prop.yellow else prop.get("species", tree_species(point, prop.small)), int(prop.get("band", 0)), canvas)
		"sign": _sign(point, prop.text, canvas)
		"bench": _bench(point, canvas, prop)
		"board": VillageDecor.draw_project_board(canvas, point)
		"bush":
			var flowers: Color = prop.flower if int(prop.get("band", 0)) >= int(prop.bloom_band) else Color(0, 0, 0, 0)
			VillageDecor.draw_bush(canvas, point, prop.size, prop.dark, flowers, prop.seed)
		"fence": VillageDecor.draw_fence(canvas, point, prop.to)
		"crate": VillageDecor.draw_crate(canvas, point, prop.stacked)
		"pot": VillageDecor.draw_pot(canvas, point, prop.flower if int(prop.get("band", 0)) >= 1 else Color(0, 0, 0, 0))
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

# --- Placas, decoração do chão e fauna ---------------------------------------------------

## Medidas da tabuleta de uma placa (mesmas do desenho em _sign).
static func sign_layout(title: String) -> Dictionary:
	var arrow := 1 if title.contains("→") else -1 if title.contains("←") else 0
	var text := title.replace("→", "").replace("←", "").strip_edges()
	var arrow_space := 14.0 if arrow != 0 else 0.0
	var font_size := 12
	var text_width := sign_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while text_width > 92 - arrow_space and font_size > 8:
		font_size -= 1
		text_width = sign_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return {"arrow": arrow, "text": text, "arrow_space": arrow_space, "font_size": font_size, "text_width": text_width, "width": clampf(text_width + 18 + arrow_space, 60, 110)}

## Área desenhada de uma placa (tabuleta, postes e sombra), em coordenadas do mundo.
static func sign_rect(point: Vector2, title: String) -> Rect2:
	var width: float = sign_layout(title).width
	var left := point.x + (104.0 - width) * 0.5
	return Rect2(left - 2, point.y - 12, width + 4, 36)

## Área desenhada do painel do rio (cavalete, quadro e sombra).
static func board_rect() -> Rect2:
	return Rect2(BOARD_POSITION + Vector2(-34, -54), Vector2(68, 78))

## Áreas onde nada de decoração entra: caminhos, calçadas, casas, rio, canteiros,
## placas, painel, bancos, troncos e props do cenário.
func decor_blockers() -> Array[Rect2]:
	var blocked: Array[Rect2] = []
	for trail: Rect2 in TRAILS: blocked.append(trail.grow(8))
	blocked.append(PLAZA.grow(8))
	for yard: Rect2 in DOOR_YARDS: blocked.append(yard.grow(6))
	for house: Rect2 in HOUSES: blocked.append(house.grow_individual(4, 0, 4, 4))
	blocked.append(Rect2(928, 0, 214, 1088))
	for bed: Rect2 in BEDS: blocked.append(bed.grow(8))
	blocked.append(Rect2(1150, 896, 364, 64))
	for bed: Rect2 in FLOWER_BEDS: blocked.append(bed.grow(4))
	for garden: Rect2 in VEG_GARDENS: blocked.append(garden.grow(4))
	blocked.append(CIDA_GARDEN.grow(8))
	blocked.append(board_rect().grow(4))
	for prop in props:
		match prop.kind:
			"sign": blocked.append(sign_rect(prop.position, prop.text).grow(6))
			"tree": blocked.append(Rect2(prop.position + Vector2(-12, -30), Vector2(24, 34)))
			"bush": blocked.append(Rect2(prop.position + Vector2(-prop.size - 3, -prop.size * 1.6), Vector2(prop.size * 2 + 6, prop.size * 1.6 + 5)))
			"fence": blocked.append(Rect2(prop.position + Vector2(-4, -16), Vector2(prop.to.x - prop.position.x + 8, 20)))
			_: blocked.append(prop.solid.grow(4))
	return blocked

## Pontos que precisam ficar visíveis e livres: coletas, latas, moradores, porta, painel.
func keep_clear_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for point in KEEP_CLEAR: points.append(point)
	for point in VILLAGER_SPOTS: points.append(point)
	points.append_array([BOARD_POSITION, NURSERY_POSITION, HEAD_INSPECT_POINT, SUPPORT_INSPECT_POINT])
	return points

func _decor_free(point: Vector2, blocked: Array[Rect2], clear: Array[Vector2]) -> bool:
	if not WORLD.grow(-30).has_point(point):
		return false
	for rect in blocked:
		if rect.has_point(point):
			return false
	for spot in clear:
		if spot.distance_to(point) < 26.0:
			return false
	return true

## Flores, capim alto, pedras e cogumelos do chão, em posições fixas. Cada flor tem a faixa
## de saúde a partir da qual aparece: o gramado floresce aos poucos.
func _build_ground_decor() -> void:
	ground_decor.clear()
	var blocked := decor_blockers()
	var clear := keep_clear_points()
	for gy in range(36, 1060, 24):
		for gx in range(40, 1570, 24):
			var h := VillageDecor.hash_point(Vector2(gx, gy), 29)
			var p := Vector2(gx + h % 13 - 6, gy + (h >> 4) % 13 - 6)
			if not _decor_free(p, blocked, clear):
				continue
			var roll := (h >> 8) % 1000
			if roll < 40:
				ground_decor.append({"kind": "tall_grass", "position": p, "seed": h, "min_band": 0})
			elif roll < 56:
				ground_decor.append({"kind": "stone", "position": p, "seed": h, "size": 2.0 + float(h % 3), "min_band": 0})
			elif roll < 196:
				var min_band := (roll - 56) * 5 / 140
				ground_decor.append({"kind": "flower", "position": p, "seed": h, "min_band": min_band, "color": VillageDecor.FLOWER_COLORS[(h >> 14) % VillageDecor.FLOWER_COLORS.size()]})
	# Cogumelos e capim na sombra das árvores grandes.
	var no_rects: Array[Rect2] = []
	for prop in props:
		if prop.kind != "tree" or prop.small:
			continue
		var h := VillageDecor.hash_point(prop.position, 31)
		var side := -1.0 if h % 2 == 0 else 1.0
		var spot: Vector2 = prop.position + Vector2(side * 20.0, 5.0)
		if h % 3 == 0 and _decor_free(spot, no_rects, clear):
			ground_decor.append({"kind": "mushroom", "position": spot, "seed": h, "min_band": 0})
		spot = prop.position + Vector2(-side * 22.0, 3.0)
		if h % 2 == 0 and _decor_free(spot, no_rects, clear):
			ground_decor.append({"kind": "tall_grass", "position": spot, "seed": h, "min_band": 0})

func _draw_ground_decor(band: int, grass: Color) -> void:
	var bloom: float = BED_BLOOM[band]
	for item in ground_decor:
		if int(item.min_band) > band:
			continue
		match item.kind:
			"tall_grass": VillageDecor.draw_tall_grass(self, item.position, item.seed, grass)
			"stone": VillageDecor.draw_stone(self, item.position, item.size, item.seed)
			"mushroom": VillageDecor.draw_mushrooms(self, item.position, item.seed)
			"flower": VillageDecor.draw_ground_flower(self, item.position, item.color, band >= int(item.min_band) + 2)
	for i in FLOWER_BEDS.size():
		VillageDecor.draw_flower_bed(self, FLOWER_BEDS[i], bloom, i * 17 + 3)
	for i in VEG_GARDENS.size():
		var garden: Rect2 = VEG_GARDENS[i]
		draw_rect(garden.grow(1), Color(0.12, 0.16, 0.1, 0.18))
		draw_rect(garden, Color("7a5c40"))
		var y := garden.position.y + 2.0
		var row := 0
		while y + 9.0 <= garden.end.y:
			VillageDecor.draw_flower_bed(self, Rect2(garden.position.x + 2, y, garden.size.x - 4, 9), bloom, i * 31 + row * 7)
			y += 10.0
			row += 1

## Onde os pássaros pousam: topo das copas, cumeeiras, cercas, bancos e o painel.
func perch_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var tops := {"round": -78.0, "ipe": -76.0, "medium": -68.0}
	var small_index := 0
	for prop in props:
		match prop.kind:
			"tree":
				var species: String = prop.get("species", "round")
				if not prop.small:
					points.append(prop.position + Vector2(float(VillageDecor.hash_point(prop.position, 9) % 15) - 7.0, tops[species]))
				else:
					small_index += 1
					if small_index % 5 == 0 and prop.position.y < 120.0:
						points.append(prop.position + Vector2(0, tops[species] * 0.75))
			"fence":
				points.append(prop.position + Vector2(18, -14))
				points.append(prop.position + Vector2(42, -14))
			"bench":
				points.append(prop.position + Vector2(12, -9))
				points.append(prop.position + Vector2(36, -9))
	# Cumeeiras dos telhados (mesmas proporções das artes das casas).
	points.append_array([Vector2(220, 167), Vector2(322, 167), Vector2(692, 157), Vector2(792, 157), Vector2(192, 712), Vector2(290, 712), Vector2(1262, 295), Vector2(1310, 295), Vector2(1394, 312)])
	points.append_array([BOARD_POSITION + Vector2(-14, -54), BOARD_POSITION + Vector2(16, -54)])
	return points

## Onde as borboletas rondam: canteiros, hortas e arbustos floridos.
func flower_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for bed: Rect2 in FLOWER_BEDS: spots.append(bed.get_center())
	for garden: Rect2 in VEG_GARDENS: spots.append(garden.get_center())
	for bush in BUSHES: spots.append(bush[0] + Vector2(0, -12))
	return spots

# --- Fonte das placas do mundo -----------------------------------------------------------

static var _sign_font: FontVariation

## Fonte do letreiro das placas: a mesma Outfit (peso 600) da interface, mas como MSDF,
## sem hinting e sem posicionamento subpixel. O mundo é ampliado 1,5–2× pela câmera; uma
## fonte rasterizada viraria um bitmap reamostrado (borrado e serrilhado). Com MSDF as
## bordas continuam nítidas em qualquer zoom. Não altera as fontes da interface.
static func sign_font() -> FontVariation:
	if _sign_font == null:
		var file: FontFile = EcoTheme.FONT_SOURCE.duplicate()
		file.multichannel_signed_distance_field = true
		file.msdf_pixel_range = 8
		file.msdf_size = 48
		file.hinting = TextServer.HINTING_NONE
		file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		file.generate_mipmaps = false
		_sign_font = FontVariation.new()
		_sign_font.base_font = file
		_sign_font.variation_opentype = {2003265652: 600.0}
	return _sign_font

## Origem (em pixel inteiro) do letreiro de uma placa, como _sign o desenha.
static func sign_text_origin(point: Vector2, title: String) -> Vector2:
	var layout := sign_layout(title)
	var width: float = layout.width
	var inner := Rect2(point + Vector2((104.0 - width) * 0.5, -11), Vector2(width, 24)).grow(-2)
	var text_left: float = inner.position.x + (inner.size.x - layout.arrow_space - layout.text_width) * 0.5
	if int(layout.arrow) < 0:
		text_left += layout.arrow_space
	var font := sign_font()
	var size: int = layout.font_size
	var baseline := inner.position.y + (inner.size.y - font.get_height(size)) * 0.5 + font.get_ascent(size)
	return Vector2(roundf(text_left), roundf(baseline))
