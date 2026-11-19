class_name WorkshopInterior
extends Node2D
## Interior da Oficina comunitária (Vila do Ipê): um cômodo visto de cima em 3/4,
## montado na mesma cena da vila, numa área fora dos limites do mapa. Toda a arte é
## desenhada por código em pixels do mundo (1 unidade = 1 px), com contorno escuro,
## luz do alto-esquerda (janela) e do lampião, e sombras de contato.
##
## Desempenho: o cenário fixo (paredes, piso, janela, prateleiras, tapetes) e cada móvel
## são CanvasItems desenhados uma única vez; só o estado das ferramentas é redesenhado,
## e apenas quando o reparo acontece. Luz e brilhos animam por modulate (sem redesenho).
const ORIGIN := Vector2(2400, 120)
const SIZE := Vector2(400, 280)
const ZOOM := 2.0
## Área do piso (o corpo do jogador precisa caber nela) e o vão da porta embaixo.
const FLOOR := Rect2(16, 98, 368, 166)
const DOOR_WAY := Rect2(178, 240, 44, 42)
const EXIT_Y := 270.0
const ENTRY := Vector2(200, 236)
const MAT := Vector2(200, 252)
const BENCH_TARGET := Vector2(176, 122)
const SHELF_TARGET := Vector2(320, 110)
## Colisões dos móveis (coordenadas locais do cômodo).
const SOLIDS := [
	Rect2(106, 84, 140, 40),  # bancada
	Rect2(266, 84, 112, 20),  # armário sob as prateleiras
	Rect2(342, 132, 32, 18),  # barril
	Rect2(34, 180, 84, 16),   # cavalete com tábua
	Rect2(316, 218, 64, 22),  # caixotes
	Rect2(18, 234, 32, 26),   # sacos de areia
]
const INK := Color("24180f")
const WOOD_DARK := Color("5a4030")
const WOOD_MID := Color("8a6a40")
const WOOD_LIGHT := Color("b08a58")
const STEEL_DARK := Color("4f5a5c")
const STEEL := Color("8a9ea0")
const STEEL_LIGHT := Color("d6e2e0")
const HANDLE := Color("bb8957")
const WARM := Color(1.0, 0.82, 0.5)

var repaired := false
var backdrop: Node2D
var state_layer: Node2D
var bench: Node2D
var light: Node2D
var lamp_glow: Sprite2D
var sparkles: Array[Node2D] = []
## Quantas vezes o cenário fixo foi desenhado (os testes verificam o cache).
var backdrop_draws := 0
var state_draws := 0

func _ready() -> void:
	position = ORIGIN
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop = _layer(-1000, _draw_backdrop)
	state_layer = _layer(-999, _draw_state)
	bench = _layer(int(ORIGIN.y) + 124, _draw_bench)
	_layer(int(ORIGIN.y) + 102, _draw_cabinet)
	_layer(int(ORIGIN.y) + 150, _draw_barrel)
	_layer(int(ORIGIN.y) + 196, _draw_sawhorse)
	_layer(int(ORIGIN.y) + 240, _draw_crates)
	_layer(int(ORIGIN.y) + 260, _draw_sacks)
	light = _layer(1700, _draw_light)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = additive
	lamp_glow = Sprite2D.new()
	lamp_glow.texture = _glow_texture()
	lamp_glow.position = Vector2(258, 40)
	lamp_glow.scale = Vector2(2.6, 2.2)
	lamp_glow.modulate = Color(1.0, 0.78, 0.42, 0.34)
	lamp_glow.material = additive
	lamp_glow.z_index = 1701
	lamp_glow.z_as_relative = false
	add_child(lamp_glow)
	var flicker := lamp_glow.create_tween().set_loops()
	flicker.tween_property(lamp_glow, "modulate:a", 0.27, 0.9).set_trans(Tween.TRANS_SINE)
	flicker.tween_property(lamp_glow, "modulate:a", 0.36, 1.3).set_trans(Tween.TRANS_SINE)
	_sync_sparkles()

func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.z_as_relative = false
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node

## Muda o estado das ferramentas (quebradas e espalhadas -> organizadas no painel).
func set_repaired(value: bool) -> void:
	if value == repaired:
		return
	repaired = value
	if is_instance_valid(state_layer):
		state_layer.queue_redraw()
		bench.queue_redraw()
		_sync_sparkles()

# --- Regras do cômodo ------------------------------------------------------------------
func to_room(point: Vector2) -> Vector2:
	return point - ORIGIN

func room_point(local: Vector2) -> Vector2:
	return ORIGIN + local

func camera_center() -> Vector2:
	return ORIGIN + Vector2(SIZE.x * 0.5, 140)

func entry_point() -> Vector2:
	return ORIGIN + ENTRY

func bench_point() -> Vector2:
	return ORIGIN + BENCH_TARGET

func contains(point: Vector2) -> bool:
	return Rect2(ORIGIN - Vector2(40, 40), SIZE + Vector2(80, 80)).has_point(point)

func can_stand(point: Vector2) -> bool:
	var body := Rect2(to_room(point) + Vector2(-10, -7), Vector2(20, 14))
	if not FLOOR.encloses(body):
		# Só o vão da porta deixa o corpo passar da parede da frente.
		if body.position.y < FLOOR.position.y or body.position.x < DOOR_WAY.position.x or body.end.x > DOOR_WAY.end.x or body.end.y > DOOR_WAY.end.y:
			return false
	for solid in SOLIDS:
		if solid.intersects(body):
			return false
	return true

## O jogador cruzou a soleira para baixo: hora de sair.
func at_exit(point: Vector2) -> bool:
	var local := to_room(point)
	return local.y >= EXIT_Y and local.x > DOOR_WAY.position.x and local.x < DOOR_WAY.end.x

func interaction_options(stage: int) -> Array:
	var label := "Recuperar ferramentas (2 tábuas)" if stage == FirstTask.Stage.REPAIR else "Examinar bancada"
	return [
		{"id": "workbench", "position": ORIGIN + BENCH_TARGET, "label": label},
		{"id": "workshop_shelves", "position": ORIGIN + SHELF_TARGET, "label": "Examinar prateleiras", "message": "Latas de pregos separados por tamanho, potes de parafusos e óleo para as dobradiças. Tudo reaproveitado de obras antigas."},
		{"id": "workshop_exit", "position": ORIGIN + MAT, "label": "Sair da oficina"},
	]

# --- Desenho: utilidades ---------------------------------------------------------------
static func _r(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), color)

## Retângulo com contorno escuro de 1 px.
static func _box(c: CanvasItem, x: float, y: float, w: float, h: float, fill: Color, outline: Color = INK) -> void:
	c.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), outline)
	c.draw_rect(Rect2(x, y, w, h), fill)

static func _shadow(c: CanvasItem, x: float, y: float, w: float, h: float, alpha := 0.28) -> void:
	c.draw_rect(Rect2(x + 2, y, w - 4, h), Color(0.1, 0.05, 0.02, alpha))
	c.draw_rect(Rect2(x, y + 1, w, h - 2), Color(0.1, 0.05, 0.02, alpha * 0.6))

static func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.35, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	return texture

# --- Cenário fixo (desenhado uma vez) --------------------------------------------------
func _draw_backdrop(c: Node2D) -> void:
	backdrop_draws += 1
	# Escuro ao redor: o mundo de fora não aparece.
	_r(c, -700, -500, SIZE.x + 1400, SIZE.y + 1000, Color("0e0b09"))
	_draw_floor(c)
	_draw_back_wall(c)
	_draw_window(c)
	_draw_panel_board(c)
	_draw_shelves(c)
	_draw_lamp(c)
	_draw_floor_details(c)
	_draw_walls(c)

func _draw_floor(c: CanvasItem) -> void:
	var tones := [Color("b88a58"), Color("ad7f4f"), Color("b3865a"), Color("a97b4c")]
	var row := 0
	for y in range(98, 264, 12):
		var tone: Color = tones[row % tones.size()]
		_r(c, 16, y, 368, 12, tone)
		_r(c, 16, y, 368, 1, tone.lightened(0.12))
		_r(c, 16, y + 11, 368, 1, Color("7d5a3a"))
		var shift := (row * 37) % 64
		for x in range(16 + shift, 384, 64):
			_r(c, x, y + 1, 1, 10, Color("7d5a3a"))
			_r(c, x + 3, y + 5, 1, 1, Color("6e5034"))
			_r(c, x - 3, y + 5, 1, 1, Color("6e5034"))
		for k in range(3):
			var gx := 16 + ((row * 53 + k * 97) % 360)
			_r(c, gx, y + 4 + k * 2, 9 + k * 3, 1, tone.darkened(0.08))
		row += 1
	# Entrada de tijolos junto à porta.
	_r(c, 150, 238, 100, 26, Color("7a4a36"))
	for by in range(238, 264, 8):
		var offset := 0 if (by / 8) % 2 == 0 else 8
		for bx in range(150 - offset, 250, 16):
			var left := maxf(bx + 1, 151)
			var right := minf(bx + 15, 249)
			if right <= left:
				continue
			var brick := Color("a8644a") if (bx + by) % 3 else Color("9a5a41")
			_r(c, left, by + 1, right - left, 6, brick)
			_r(c, left, by + 1, right - left, 1, brick.lightened(0.15))
	# Sombra de contato na base da parede do fundo e das laterais.
	_r(c, 16, 98, 368, 6, Color(0.12, 0.06, 0.02, 0.32))
	_r(c, 16, 104, 368, 3, Color(0.12, 0.06, 0.02, 0.16))
	_r(c, 16, 98, 6, 166, Color(0.12, 0.06, 0.02, 0.22))
	_r(c, 378, 98, 6, 166, Color(0.12, 0.06, 0.02, 0.3))
	_r(c, 16, 256, 368, 8, Color(0.12, 0.06, 0.02, 0.18))

func _draw_back_wall(c: CanvasItem) -> void:
	for x in range(16, 384, 16):
		var tone := Color("a07a4f") if (x / 16) % 2 == 0 else Color("95714a")
		_r(c, x, 10, 16, 84, tone)
		_r(c, x, 10, 1, 84, Color("6e5034"))
		_r(c, x + 1, 10, 1, 84, tone.lightened(0.1))
		for k in range(2):
			var ky := 22 + ((x * 7 + k * 31) % 60)
			_r(c, x + 6, ky, 3, 2, Color("7a5a3a"))
			_r(c, x + 7, ky + 2, 1, 1, Color("6e5034"))
	# Viga horizontal e sombra do teto.
	_r(c, 16, 10, 368, 6, Color(0.1, 0.05, 0.02, 0.35))
	_r(c, 16, 46, 368, 4, Color("7a5a3a"))
	_r(c, 16, 46, 368, 1, Color("a5845d"))
	_r(c, 16, 50, 368, 1, Color("5a4030"))
	# Rodapé.
	_r(c, 16, 90, 368, 8, WOOD_DARK)
	_r(c, 16, 90, 368, 1, Color("7a5a3f"))
	_r(c, 16, 97, 368, 1, INK)

func _draw_window(c: CanvasItem) -> void:
	_box(c, 36, 20, 60, 50, Color("6e5034"))
	_r(c, 40, 24, 52, 42, Color("cfe8df"))
	_r(c, 40, 46, 52, 20, Color("e8efcf"))
	# Lá fora: copa de árvore e o telhado azul da vila, sem detalhe.
	_r(c, 40, 56, 52, 10, Color("8fbf74"))
	_r(c, 44, 52, 18, 6, Color("7fae6a"))
	_r(c, 70, 54, 16, 4, Color("7fae6a"))
	_r(c, 42, 26, 6, 3, Color("ffffff"))
	_r(c, 46, 29, 3, 2, Color("ffffff"))
	_r(c, 65, 24, 3, 42, Color("6e5034"))
	_r(c, 40, 43, 52, 3, Color("6e5034"))
	_r(c, 40, 24, 52, 1, Color("8a6a40"))
	# Peitoril com vasinho.
	_box(c, 32, 70, 68, 5, WOOD_LIGHT)
	_r(c, 32, 70, 68, 1, Color("d2ae78"))
	_box(c, 80, 62, 10, 8, Color("b0603e"))
	_r(c, 80, 62, 10, 2, Color("c97a52"))
	_r(c, 82, 55, 2, 7, Color("4d8052"))
	_r(c, 79, 55, 5, 3, Color("7fb35e"))
	_r(c, 84, 57, 5, 3, Color("9fcb6c"))

func _draw_panel_board(c: CanvasItem) -> void:
	_box(c, 108, 16, 136, 60, Color("7b5a3f"))
	_r(c, 111, 19, 130, 54, Color("b58e5c"))
	_r(c, 111, 19, 130, 1, Color("cfa774"))
	for y in range(23, 72, 6):
		for x in range(115, 240, 6):
			_r(c, x, y, 1, 1, Color("8f6a42"))
	# Silhuetas pintadas: cada ferramenta tem seu lugar marcado.
	var paint := Color("6b4c33")
	# martelo
	_r(c, 118, 26, 18, 6, paint)
	_r(c, 125, 32, 4, 16, paint)
	# serrote
	c.draw_colored_polygon(PackedVector2Array([Vector2(146, 30), Vector2(176, 34), Vector2(176, 42), Vector2(150, 42)]), paint)
	_r(c, 176, 31, 8, 12, paint)
	# trena e lata de pregos
	_r(c, 190, 28, 10, 10, paint)
	_r(c, 188, 52, 12, 12, paint)
	# pá (vertical)
	_r(c, 209, 22, 4, 36, paint)
	c.draw_colored_polygon(PackedVector2Array([Vector2(204, 56), Vector2(218, 56), Vector2(216, 70), Vector2(211, 73), Vector2(206, 70)]), paint)
	# regador
	_r(c, 222, 52, 14, 14, paint)
	c.draw_line(Vector2(236, 60), Vector2(242, 52), paint, 3)
	# Ferramentas que já moram ali: alicate e chave inglesa.
	for peg in [Vector2(122, 54), Vector2(140, 54), Vector2(160, 52)]:
		_r(c, peg.x, peg.y - 2, 2, 2, STEEL_DARK)
	c.draw_line(Vector2(120, 56), Vector2(118, 70), INK, 3)
	c.draw_line(Vector2(124, 56), Vector2(127, 70), INK, 3)
	c.draw_line(Vector2(120, 56), Vector2(118, 70), Color("b3473a"), 1)
	c.draw_line(Vector2(124, 56), Vector2(127, 70), Color("b3473a"), 1)
	_r(c, 119, 53, 6, 4, STEEL)
	c.draw_line(Vector2(141, 55), Vector2(141, 71), INK, 4)
	c.draw_line(Vector2(141, 55), Vector2(141, 71), STEEL, 2)
	_box(c, 138, 53, 7, 4, STEEL)
	_box(c, 156, 52, 10, 3, Color("d7ad61"))
	_r(c, 158, 55, 2, 12, INK)
	_r(c, 158, 55, 1, 11, Color("6e5034"))
	# Plaquinha "FERRAMENTAS" pintada no alto.
	_r(c, 160, 20, 32, 5, Color("e4d6a0"))
	for x in range(162, 190, 4):
		_r(c, x, 21, 2, 3, Color("7b5a3f"))

func _draw_shelves(c: CanvasItem) -> void:
	for x in [272, 370]:
		_box(c, x, 16, 4, 56, WOOD_DARK)
	for y in [40, 64]:
		_box(c, 270, y, 108, 4, WOOD_MID)
		_r(c, 270, y, 108, 1, WOOD_LIGHT)
		_r(c, 274, y + 4, 100, 2, Color(0.1, 0.05, 0.02, 0.3))
	# Prateleira de cima: latas de tinta, potes de pregos e parafusos, caixa, almotolia.
	_can(c, 278, 28, 11, 12, Color("3c6ea4"))
	_can(c, 291, 31, 9, 9, Color("bf463b"))
	_jar(c, 303, 27, 9, 13, Color("8a9ea0"))
	_jar(c, 315, 29, 9, 11, Color("c9a659"))
	_box(c, 328, 29, 20, 11, Color("c49a63"))
	_r(c, 328, 33, 20, 1, Color("8a6a40"))
	_r(c, 352, 32, 8, 8, Color("2a5f38"))
	_r(c, 355, 26, 2, 6, Color("2a5f38"))
	_r(c, 352, 32, 2, 8, Color("3f8f52"))
	# Prateleira do meio: potes de sementes, panos, pincéis, latinhas empilhadas.
	_jar(c, 278, 52, 9, 12, Color("a47c55"))
	_jar(c, 289, 54, 9, 10, Color("7fae6a"))
	_box(c, 302, 58, 16, 6, Color("c9b48a"))
	_r(c, 302, 60, 16, 1, Color("a6926a"))
	_can(c, 323, 55, 9, 9, Color("a9b4b4"))
	_can(c, 323, 46, 9, 9, Color("ea7a66"))
	_can(c, 335, 55, 9, 9, Color("f2d77c"))
	_r(c, 350, 50, 3, 14, HANDLE)
	_r(c, 349, 46, 5, 5, Color("e8e2cc"))
	_r(c, 357, 52, 3, 12, HANDLE)
	_r(c, 356, 48, 5, 5, Color("4f7aa0"))

func _can(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	_box(c, x, y, w, h, color)
	_r(c, x, y, w, 2, color.lightened(0.3))
	_r(c, x + 1, y + 2, 2, h - 2, color.lightened(0.18))
	_r(c, x + w - 2, y + 2, 2, h - 2, color.darkened(0.25))
	_r(c, x + 2, y + 4, w - 4, 3, Color("efe6cf"))

func _jar(c: CanvasItem, x: float, y: float, w: float, h: float, content: Color) -> void:
	_box(c, x, y + 2, w, h - 2, Color("b9d6d2"))
	_r(c, x + 1, y + 5, w - 2, h - 6, content)
	for i in range(3):
		_r(c, x + 2 + (i * 3) % (int(w) - 3), y + 6 + i * 2, 1, 1, content.lightened(0.35))
	_box(c, x + 1, y, w - 2, 2, Color("6e5034"))
	_r(c, x + 1, y + 3, 1, h - 4, Color(1, 1, 1, 0.55))

func _draw_lamp(c: CanvasItem) -> void:
	for y in range(0, 18, 3):
		_r(c, 257, y, 2, 2, STEEL_DARK)
	_box(c, 251, 18, 14, 3, Color("3e4a4c"))
	_box(c, 253, 21, 10, 12, Color("ffe7a0"))
	_r(c, 255, 23, 6, 8, Color("fff6d2"))
	_r(c, 257, 25, 2, 4, Color("ffffff"))
	_r(c, 253, 21, 1, 12, Color("3e4a4c"))
	_r(c, 262, 21, 1, 12, Color("3e4a4c"))
	_r(c, 257, 21, 2, 12, Color(0.25, 0.29, 0.3, 0.5))
	_box(c, 252, 33, 12, 3, Color("3e4a4c"))
	_r(c, 252, 33, 12, 1, Color("6f878a"))

func _draw_floor_details(c: CanvasItem) -> void:
	# Serragem debaixo da bancada e perto do cavalete.
	for i in range(28):
		var px := 112 + (i * 47) % 130
		var py := 124 + (i * 13) % 10
		_r(c, px, py, 2 + i % 2, 1, Color("e6cf9d"))
	for i in range(16):
		_r(c, 46 + (i * 29) % 70, 196 + (i * 7) % 8, 2, 1, Color("e6cf9d"))
	_r(c, 70, 198, 14, 3, Color("dcc28c"))
	# Sombras de contato dos móveis.
	_shadow(c, 104, 122, 144, 6)
	_shadow(c, 266, 100, 112, 5)
	_shadow(c, 340, 146, 36, 5)
	_shadow(c, 34, 194, 86, 5, 0.22)
	_shadow(c, 314, 236, 68, 5)
	_shadow(c, 16, 256, 36, 5)
	# Vassoura encostada no canto esquerdo.
	_r(c, 22, 100, 3, 42, INK)
	_r(c, 22, 100, 2, 41, HANDLE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(17, 140), Vector2(30, 140), Vector2(33, 154), Vector2(14, 154)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(18, 141), Vector2(29, 141), Vector2(31, 153), Vector2(16, 153)]), Color("d7b46a"))
	for x in range(18, 31, 3):
		_r(c, x, 146, 1, 7, Color("b08a40"))
	# Balde perto do barril.
	_box(c, 354, 166, 14, 12, Color("6f878a"))
	_r(c, 354, 166, 14, 2, Color("a9b4b4"))
	_r(c, 355, 169, 2, 8, Color("9fb4b6"))
	c.draw_arc(Vector2(361, 166), 7, PI, TAU, 8, STEEL_DARK, 1)
	# Rolo de corda no chão.
	for i in range(4):
		var radius := 12 - i * 3
		c.draw_arc(Vector2(298, 230), radius, 0, TAU, 20, INK if i == 0 else Color("9a7a48"), 3)
		c.draw_arc(Vector2(298, 230), radius, PI * 1.1, PI * 1.6, 6, Color("e0c088"), 1)
	_r(c, 296, 228, 4, 4, Color("6e5034"))
	c.draw_line(Vector2(308, 236), Vector2(318, 244), Color("9a7a48"), 3)
	# Tapete de entrada listrado.
	_box(c, 156, 204, 88, 28, Color("7a3a2e"))
	_r(c, 159, 207, 82, 22, Color("b4523f"))
	for y in [211, 223]:
		_r(c, 159, y, 82, 2, Color("e0b469"))
	_r(c, 159, 217, 82, 2, Color("4f7d78"))
	for x in range(162, 240, 8):
		_r(c, x, 214, 3, 2, Color("e7c98a"))
		_r(c, x + 4, 226, 3, 1, Color("8f3f31"))
	for x in range(158, 244, 3):
		_r(c, x, 202, 1, 2, Color("e7d7b0"))
		_r(c, x, 232, 1, 2, Color("e7d7b0"))
	# Capacho de fibra junto à soleira.
	_box(c, 180, 244, 40, 15, Color("8a6a40"))
	for y in range(246, 258, 2):
		for x in range(182 + (y % 4), 218, 4):
			_r(c, x, y, 2, 1, Color("6e5034"))
	_r(c, 180, 244, 40, 1, Color("b08a58"))
	# Manchas de tinta e uma tábua solta no piso.
	_r(c, 252, 180, 6, 3, Color(0.3, 0.42, 0.6, 0.5))
	_r(c, 256, 183, 3, 2, Color(0.3, 0.42, 0.6, 0.5))
	_r(c, 128, 230, 5, 2, Color(0.75, 0.35, 0.28, 0.4))

func _draw_walls(c: CanvasItem) -> void:
	# Teto/viga do fundo.
	_r(c, 0, 0, SIZE.x, 10, Color("3b2a1e"))
	_r(c, 0, 3, SIZE.x, 5, WOOD_DARK)
	_r(c, 0, 3, SIZE.x, 1, Color("7a5a3f"))
	_r(c, 0, 9, SIZE.x, 1, INK)
	# Paredes laterais vistas de cima.
	for x in [0.0, 384.0]:
		_r(c, x, 0, 16, SIZE.y, Color("4a3526"))
		_r(c, x + 3, 0, 10, SIZE.y, WOOD_DARK)
		for y in range(12, int(SIZE.y), 24):
			_r(c, x + 3, y, 10, 1, Color("3b2a1e"))
	_r(c, 15, 10, 1, 254, Color("7a5a3f"))
	_r(c, 384, 10, 1, 254, Color("2e2016"))
	# Parede da frente com o vão da porta.
	for part in [Rect2(0, 264, 178, 16), Rect2(222, 264, 178, 16)]:
		_r(c, part.position.x, part.position.y, part.size.x, part.size.y, Color("4a3526"))
		_r(c, part.position.x, part.position.y + 3, part.size.x, 10, WOOD_DARK)
		_r(c, part.position.x, part.position.y, part.size.x, 1, Color("7a5a3f"))
	_r(c, 178, 264, 44, 16, Color("15100c"))
	_r(c, 178, 262, 44, 3, Color("8a6a40"))
	_r(c, 178, 262, 44, 1, Color("c49a63"))
	# Batentes da porta.
	_r(c, 174, 258, 4, 22, Color("6e5034"))
	_r(c, 222, 258, 4, 22, Color("6e5034"))
	_r(c, 174, 258, 4, 1, Color("a5845d"))
	_r(c, 222, 258, 4, 1, Color("a5845d"))
	# Contorno externo.
	c.draw_rect(Rect2(-1, -1, SIZE.x + 2, SIZE.y + 2), INK, false, 2)

# --- Móveis com profundidade -----------------------------------------------------------
func _draw_bench(c: Node2D) -> void:
	# Pernas e prateleira de baixo com balde.
	for x in [112, 232]:
		_box(c, x, 104, 8, 20, Color("6e5034"))
		_r(c, x, 104, 2, 20, Color("8d6d48"))
	_box(c, 120, 114, 112, 4, WOOD_MID)
	_box(c, 196, 104, 14, 10, Color("6f878a"))
	_r(c, 196, 104, 14, 2, Color("a9b4b4"))
	_box(c, 130, 108, 22, 6, Color("c49a63"))
	# Tampo visto de cima com veios e borda frontal.
	_box(c, 108, 80, 136, 18, Color("c9a26c"))
	_r(c, 108, 80, 136, 2, Color("e0bd84"))
	for y in [85, 90, 94]:
		_r(c, 112 + (y * 7) % 20, y, 60, 1, Color("b48c58"))
		_r(c, 180 + (y * 3) % 16, y, 50, 1, Color("b48c58"))
	_box(c, 108, 98, 136, 7, Color("8d6a43"))
	_r(c, 108, 98, 136, 1, Color("a5845d"))
	# Morsa na ponta esquerda.
	_box(c, 110, 72, 16, 10, STEEL_DARK)
	_r(c, 111, 73, 14, 3, STEEL)
	_r(c, 116, 70, 4, 2, STEEL_DARK)
	_box(c, 112, 82, 12, 6, Color("3e4a4c"))
	c.draw_line(Vector2(106, 92), Vector2(128, 92), INK, 3)
	c.draw_line(Vector2(106, 92), Vector2(128, 92), STEEL_LIGHT, 1)
	_r(c, 104, 90, 3, 5, STEEL_DARK)
	_r(c, 127, 90, 3, 5, STEEL_DARK)
	# Serragem sobre o tampo.
	for i in range(9):
		_r(c, 132 + (i * 23) % 100, 84 + (i * 5) % 10, 3, 1, Color("f0dcaa"))
	_r(c, 226, 90, 10, 3, Color("ecd6a0"))
	if repaired:
		_bench_tidy(c)
	else:
		_bench_broken(c)

func _bench_broken(c: CanvasItem) -> void:
	# Martelo: cabo partido em dois e a cabeça solta.
	c.draw_line(Vector2(134, 92), Vector2(148, 86), INK, 4)
	c.draw_line(Vector2(134, 92), Vector2(148, 86), HANDLE, 2)
	c.draw_line(Vector2(151, 90), Vector2(160, 93), INK, 4)
	c.draw_line(Vector2(151, 90), Vector2(160, 93), HANDLE, 2)
	_r(c, 148, 85, 2, 2, Color("f0dcaa"))
	_box(c, 164, 85, 9, 5, STEEL)
	_r(c, 164, 85, 9, 1, STEEL_LIGHT)
	# Serrote com a lâmina torta e dentes faltando.
	c.draw_colored_polygon(PackedVector2Array([Vector2(178, 84), Vector2(206, 88), Vector2(214, 84), Vector2(212, 91), Vector2(180, 93)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(179, 85), Vector2(205, 89), Vector2(212, 86), Vector2(210, 90), Vector2(180, 92)]), Color("a7b6b4"))
	for x in range(182, 206, 4):
		_r(c, x, 92, 2, 1, INK)
	_box(c, 172, 85, 7, 8, HANDLE)
	_r(c, 174, 87, 3, 3, Color("8d6a43"))
	# Pregos espalhados e trena aberta com a fita enrolada.
	for p in [Vector2(216, 84), Vector2(222, 88), Vector2(219, 93), Vector2(228, 85), Vector2(232, 92), Vector2(213, 95), Vector2(226, 95)]:
		_r(c, p.x, p.y, 3, 1, STEEL_DARK)
		_r(c, p.x, p.y, 1, 1, STEEL_LIGHT)
	_box(c, 234, 82, 7, 7, Color("e0b83c"))
	_r(c, 236, 84, 3, 3, Color("4f5a5c"))
	c.draw_polyline(PackedVector2Array([Vector2(234, 88), Vector2(226, 90), Vector2(222, 86), Vector2(226, 83), Vector2(230, 86)]), Color("f2d77c"), 1)
	# Lascas e uma tábua rachada no canto.
	_r(c, 112, 88, 16, 4, Color("d2ae78"))
	_r(c, 118, 88, 1, 4, INK)

func _bench_tidy(c: CanvasItem) -> void:
	# Caixa de ferramentas fechada, pote de pregos e trena guardada.
	_box(c, 188, 84, 32, 12, Color("b3473a"))
	_r(c, 188, 84, 32, 2, Color("d86a55"))
	_r(c, 188, 89, 32, 1, Color("7d2a25"))
	_box(c, 199, 80, 10, 3, STEEL_DARK)
	_r(c, 202, 90, 4, 2, Color("f2d77c"))
	_jar(c, 150, 83, 9, 12, Color("8a9ea0"))
	_box(c, 166, 87, 8, 8, Color("e0b83c"))
	_r(c, 168, 89, 4, 4, Color("4f5a5c"))
	_box(c, 226, 86, 12, 5, Color("d2ae78"))
	# Bancada varrida: só um montinho de serragem guardado.
	_r(c, 132, 92, 10, 3, Color("ecd6a0"))

func _draw_cabinet(c: Node2D) -> void:
	_box(c, 268, 70, 108, 8, WOOD_LIGHT)
	_r(c, 268, 70, 108, 1, Color("d2ae78"))
	_box(c, 268, 78, 108, 24, WOOD_MID)
	for x in [270, 322]:
		_box(c, x + 2, 81, 48, 18, Color("9a7449"))
		_r(c, x + 2, 81, 48, 1, Color("b48c58"))
	_r(c, 318, 89, 2, 3, Color("e8c77a"))
	_r(c, 326, 89, 2, 3, Color("e8c77a"))
	# Em cima do armário: lata de óleo e um pote de pincéis.
	_can(c, 280, 62, 10, 10, Color("6c8f97"))
	_box(c, 352, 62, 10, 9, Color("8d6a43"))
	_r(c, 354, 56, 2, 6, HANDLE)
	_r(c, 358, 57, 2, 5, HANDLE)
	_r(c, 353, 54, 4, 3, Color("e8e2cc"))

func _draw_barrel(c: Node2D) -> void:
	_box(c, 344, 116, 28, 32, Color("8a5a3a"))
	for x in [348, 354, 360, 366]:
		_r(c, x, 117, 1, 30, Color("6e4630"))
	_r(c, 345, 117, 3, 30, Color("a8714b"))
	for y in [121, 132, 143]:
		_r(c, 344, y, 28, 2, STEEL_DARK)
		_r(c, 344, y, 28, 1, STEEL)
	_box(c, 345, 110, 26, 7, Color("a0714c"))
	_r(c, 347, 111, 22, 2, Color("c08a5e"))
	_r(c, 356, 112, 4, 2, Color("6e4630"))

func _draw_sawhorse(c: Node2D) -> void:
	for x in [46.0, 102.0]:
		c.draw_line(Vector2(x - 6, 196), Vector2(x, 172), INK, 4)
		c.draw_line(Vector2(x + 6, 196), Vector2(x, 172), INK, 4)
		c.draw_line(Vector2(x - 6, 196), Vector2(x, 172), Color("8d6d48"), 2)
		c.draw_line(Vector2(x + 6, 196), Vector2(x, 172), Color("8d6d48"), 2)
	_box(c, 40, 170, 68, 5, Color("8d6d48"))
	# Tábua sobre o cavalete, com marca de lápis e o serrote da casa.
	_box(c, 30, 160, 92, 9, Color("d2ae78"))
	_r(c, 30, 160, 92, 2, Color("ecd09a"))
	_r(c, 30, 166, 92, 1, Color("b48c58"))
	_r(c, 30, 160, 3, 9, Color("c49a63"))
	_r(c, 74, 160, 1, 9, Color("5c6b6e"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(82, 156), Vector2(110, 158), Vector2(110, 163), Vector2(84, 162)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(83, 157), Vector2(109, 159), Vector2(109, 162), Vector2(84, 161)]), Color("bfcdcb"))
	_box(c, 110, 155, 7, 8, HANDLE)
	_r(c, 112, 157, 3, 3, Color("8d6a43"))
	_r(c, 52, 159, 10, 2, Color("e0b83c"))

func _draw_crates(c: Node2D) -> void:
	_crate(c, 318, 206, 32, 32)
	_crate(c, 350, 214, 28, 24)
	_crate(c, 322, 186, 24, 20)
	# Martelo velho de reserva sobre o caixote menor.
	c.draw_line(Vector2(352, 210), Vector2(366, 204), INK, 4)
	c.draw_line(Vector2(352, 210), Vector2(366, 204), HANDLE, 2)
	_box(c, 364, 200, 6, 8, STEEL_DARK)

func _crate(c: CanvasItem, x: float, y: float, w: float, h: float) -> void:
	_box(c, x, y, w, h, Color("b08a58"))
	_r(c, x, y, w, 3, Color("c9a26c"))
	for sy in range(int(y) + 3, int(y + h), 7):
		_r(c, x, sy, w, 1, Color("8a6a40"))
	c.draw_line(Vector2(x + 2, y + 4), Vector2(x + w - 2, y + h - 2), Color("8a6a40"), 2)
	_r(c, x, y, 2, h, Color("8a6a40"))
	_r(c, x + w - 2, y, 2, h, Color("8a6a40"))

func _draw_sacks(c: Node2D) -> void:
	for sack in [Rect2(18, 238, 18, 20), Rect2(32, 242, 18, 18)]:
		_box(c, sack.position.x, sack.position.y, sack.size.x, sack.size.y, Color("c9b48a"))
		_r(c, sack.position.x, sack.position.y, sack.size.x, 3, Color("ddcca4"))
		_r(c, sack.position.x + sack.size.x - 3, sack.position.y + 3, 3, sack.size.y - 3, Color("a6926a"))
		_r(c, sack.position.x + 5, sack.position.y + 8, 8, 1, Color("8a7a58"))

# --- Estado das ferramentas da fase ----------------------------------------------------
func _draw_state(c: Node2D) -> void:
	state_draws += 1
	if repaired:
		_hung_tools(c)
	else:
		_floor_clutter(c)

func _floor_clutter(c: CanvasItem) -> void:
	# Pá com o cabo partido caída ao lado da bancada.
	c.draw_line(Vector2(262, 148), Vector2(284, 140), INK, 5)
	c.draw_line(Vector2(262, 148), Vector2(284, 140), HANDLE, 3)
	c.draw_line(Vector2(287, 141), Vector2(296, 146), INK, 5)
	c.draw_line(Vector2(287, 141), Vector2(296, 146), HANDLE, 3)
	c.draw_colored_polygon(PackedVector2Array([Vector2(246, 146), Vector2(262, 144), Vector2(264, 154), Vector2(250, 158), Vector2(244, 152)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(247, 147), Vector2(261, 145), Vector2(262, 153), Vector2(250, 156), Vector2(245, 152)]), Color("a7b6b4"))
	_r(c, 285, 139, 2, 2, Color("f0dcaa"))
	# Regador tombado, amassado, com uma poça.
	_r(c, 58, 146, 22, 5, Color(0.42, 0.62, 0.68, 0.45))
	_box(c, 50, 134, 16, 12, Color("5f8a8f"))
	_r(c, 50, 134, 16, 2, Color("8fb4b6"))
	_r(c, 58, 138, 3, 4, Color("3e5f63"))
	c.draw_line(Vector2(66, 142), Vector2(76, 146), INK, 4)
	c.draw_line(Vector2(66, 142), Vector2(76, 146), Color("8fb4b6"), 2)
	c.draw_arc(Vector2(52, 140), 5, 1.6, 4.6, 8, INK, 2)
	# Pregos e um parafuso pelo chão.
	for p in [Vector2(150, 140), Vector2(158, 146), Vector2(204, 138), Vector2(238, 160), Vector2(120, 152)]:
		_r(c, p.x, p.y, 3, 1, STEEL_DARK)
		_r(c, p.x, p.y, 1, 1, STEEL_LIGHT)

func _hung_tools(c: CanvasItem) -> void:
	# Martelo
	_box(c, 118, 26, 18, 6, STEEL)
	_r(c, 118, 26, 18, 1, STEEL_LIGHT)
	_box(c, 125, 32, 4, 16, HANDLE)
	_r(c, 125, 32, 1, 16, Color("d9a774"))
	# Serrote
	c.draw_colored_polygon(PackedVector2Array([Vector2(146, 30), Vector2(176, 34), Vector2(176, 42), Vector2(150, 42)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(147, 31), Vector2(175, 35), Vector2(175, 41), Vector2(151, 41)]), Color("c6d3d1"))
	for x in range(152, 176, 3):
		_r(c, x, 41, 1, 1, INK)
	_r(c, 150, 33, 20, 1, STEEL_LIGHT)
	_box(c, 176, 31, 8, 12, HANDLE)
	_r(c, 178, 34, 4, 5, Color("8d6a43"))
	# Trena e lata de pregos organizados.
	_box(c, 190, 28, 10, 10, Color("e0b83c"))
	_r(c, 193, 31, 4, 4, Color("4f5a5c"))
	_r(c, 190, 28, 10, 1, Color("f6dc7a"))
	_can(c, 188, 52, 12, 12, Color("a9b4b4"))
	for i in range(4):
		_r(c, 190 + i * 2, 51 - i % 2, 1, 3, STEEL_DARK)
	# Pá consertada, cabo novo com amarração.
	_box(c, 209, 22, 4, 36, Color("d9a774"))
	_r(c, 209, 22, 1, 36, Color("efc690"))
	_r(c, 208, 40, 6, 3, Color("9a7a48"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(204, 56), Vector2(218, 56), Vector2(216, 70), Vector2(211, 73), Vector2(206, 70)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(205, 57), Vector2(217, 57), Vector2(215, 69), Vector2(211, 72), Vector2(207, 69)]), Color("bdcfce"))
	_r(c, 207, 58, 2, 8, STEEL_LIGHT)
	# Regador desamassado.
	_box(c, 222, 52, 14, 14, Color("76a7ac"))
	_r(c, 222, 52, 14, 2, Color("a5caca"))
	_r(c, 224, 55, 3, 9, Color("a5caca"))
	c.draw_line(Vector2(236, 60), Vector2(242, 52), INK, 4)
	c.draw_line(Vector2(236, 60), Vector2(242, 52), Color("a5caca"), 2)
	c.draw_arc(Vector2(222, 59), 5, 1.6, 4.6, 8, INK, 2)

func _sync_sparkles() -> void:
	for sparkle in sparkles:
		if is_instance_valid(sparkle):
			sparkle.queue_free()
	sparkles.clear()
	if not repaired:
		return
	var points := [Vector2(134, 25), Vector2(170, 33), Vector2(198, 27), Vector2(216, 55), Vector2(240, 51), Vector2(214, 84)]
	for i in points.size():
		var star := Node2D.new()
		star.position = points[i]
		star.z_index = 1710
		star.z_as_relative = false
		star.draw.connect(_draw_star.bind(star))
		add_child(star)
		star.modulate.a = 0.0
		var twinkle := star.create_tween().set_loops()
		twinkle.tween_interval(0.25 * i)
		twinkle.tween_property(star, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		twinkle.tween_property(star, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		twinkle.tween_interval(1.1)
		sparkles.append(star)

func _draw_star(star: Node2D) -> void:
	star.draw_rect(Rect2(-1, -4, 2, 8), Color("fff6c8"))
	star.draw_rect(Rect2(-4, -1, 8, 2), Color("fff6c8"))
	star.draw_rect(Rect2(-1, -1, 2, 2), Color.WHITE)

# --- Luz quente (camada aditiva, desenhada uma vez) -----------------------------------
func _draw_light(c: Node2D) -> void:
	# Feixe da janela caindo no piso, da esquerda-alto para a direita-baixo.
	c.draw_colored_polygon(PackedVector2Array([Vector2(40, 74), Vector2(92, 74), Vector2(140, 206), Vector2(78, 206)]), Color(WARM, 0.07))
	c.draw_colored_polygon(PackedVector2Array([Vector2(52, 98), Vector2(84, 98), Vector2(122, 196), Vector2(90, 196)]), Color(WARM, 0.06))
	c.draw_rect(Rect2(40, 24, 52, 42), Color(1.0, 0.9, 0.7, 0.12))
	# Poça de luz do lampião sobre a bancada e o piso, em faixas (sem textura: o
	# desenho fica em cache e não depende de gradiente gerado depois).
	for i in range(4):
		_ellipse(c, Vector2(240, 128), Vector2(108, 56) * (1.0 - i * 0.2), Color(1.0, 0.75, 0.4, 0.035))
	for i in range(3):
		_ellipse(c, Vector2(258, 34), Vector2(30, 24) * (1.0 - i * 0.28), Color(1.0, 0.85, 0.5, 0.06))

static func _ellipse(c: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in range(24):
		var angle := TAU * k / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	c.draw_colored_polygon(points, color)
