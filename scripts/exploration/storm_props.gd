class_name StormProps
extends RefCounted
## Arte do Capítulo 3, desenhada por código no estilo do jogo: blocos de pixel,
## contorno escuro, luz do alto-esquerda e sombra de contato (oclusão suave).
const OUTLINE := Color("2f1d12")
const WOOD := Color("8a5a33")
const WOOD_LIGHT := Color("cf9a5c")
const WOOD_DARK := Color("5d3a20")
const STEEL := Color("4d6b78")
const STEEL_LIGHT := Color("7fa3ad")
const STEEL_DARK := Color("314852")
const OIL_LID := Color("c8443a")
const CLEAN_LID := Color("eef0e8")
const SAND_BAG := Color("c9b27a")
const SAND_BAG_DARK := Color("9c8352")

## Sombra de contato: elipse achatada e translúcida sob o objeto.
static func shadow(canvas: CanvasItem, foot: Vector2, radius: float, alpha := 0.28) -> void:
	for i in 3:
		var r := radius * (1.0 - i * 0.22)
		var points := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			points.append(foot + Vector2(cos(a) * r, sin(a) * r * 0.36))
		canvas.draw_colored_polygon(points, Color(0.05, 0.06, 0.04, alpha * 0.45))

## Tambor de 200 L em pé: corpo de aço com aros, tampa vermelha (óleo) ou branca (vazio).
static func draw_barrel(canvas: CanvasItem, foot: Vector2, oil: bool, wet := 0.0, with_shadow := true) -> void:
	if with_shadow:
		shadow(canvas, foot + Vector2(0, 1), 11)
	var o := foot + Vector2(-9, -24)
	canvas.draw_rect(Rect2(o + Vector2(-1, 0), Vector2(20, 25)), OUTLINE)
	canvas.draw_rect(Rect2(o + Vector2(0, 2), Vector2(18, 21)), STEEL)
	canvas.draw_rect(Rect2(o + Vector2(1, 3), Vector2(4, 19)), STEEL_LIGHT)
	canvas.draw_rect(Rect2(o + Vector2(14, 3), Vector2(3, 19)), STEEL_DARK)
	for y in [7, 15]:
		canvas.draw_rect(Rect2(o + Vector2(0, y), Vector2(18, 2)), STEEL_DARK)
	# Tampa (vista um pouco de cima) e bujão.
	var lid := OIL_LID if oil else CLEAN_LID
	canvas.draw_rect(Rect2(o + Vector2(0, -2), Vector2(18, 5)), OUTLINE)
	canvas.draw_rect(Rect2(o + Vector2(1, -1), Vector2(16, 3)), lid)
	canvas.draw_rect(Rect2(o + Vector2(2, -1), Vector2(6, 1)), lid.lightened(0.35))
	canvas.draw_rect(Rect2(o + Vector2(11, -1), Vector2(3, 2)), lid.darkened(0.35))
	# Etiqueta: gota de óleo ou "vazio" (faixa clara).
	if oil:
		canvas.draw_rect(Rect2(o + Vector2(6, 9), Vector2(6, 5)), Color("f2e6c2"))
		canvas.draw_rect(Rect2(o + Vector2(8, 10), Vector2(2, 3)), Color("2d2622"))
	else:
		canvas.draw_rect(Rect2(o + Vector2(4, 10), Vector2(10, 3)), Color("dfe7d6"))
	if wet > 0.0:
		canvas.draw_rect(Rect2(o + Vector2(2, 4), Vector2(1, 3)), Color(0.85, 0.93, 1.0, 0.6 * wet))
		canvas.draw_rect(Rect2(o + Vector2(12, 12), Vector2(1, 4)), Color(0.85, 0.93, 1.0, 0.5 * wet))

## Plataforma elevada do ecoponto: deque de tábuas sobre estacas, com escada e placa.
static func draw_platform(canvas: CanvasItem, foot: Vector2, barrels: Array, time := 0.0) -> void:
	shadow(canvas, foot + Vector2(0, 2), 40, 0.3)
	var deck := Rect2(foot + Vector2(-36, -30), Vector2(72, 20))
	for x in [-32, -2, 28]:
		canvas.draw_rect(Rect2(foot + Vector2(x - 1, -12), Vector2(6, 14)), OUTLINE)
		canvas.draw_rect(Rect2(foot + Vector2(x, -12), Vector2(4, 13)), WOOD_DARK)
	canvas.draw_rect(deck.grow(1), OUTLINE)
	for i in 9:
		var tone := WOOD if i % 2 == 0 else WOOD.lightened(0.08)
		canvas.draw_rect(Rect2(deck.position + Vector2(i * 8, 0), Vector2(7, deck.size.y)), tone)
		canvas.draw_rect(Rect2(deck.position + Vector2(i * 8 + 1, 1), Vector2(2, deck.size.y - 2)), WOOD_LIGHT)
	canvas.draw_rect(Rect2(deck.position + Vector2(0, deck.size.y - 3), Vector2(deck.size.x, 3)), WOOD_DARK)
	# Escadinha à esquerda.
	for i in 3:
		canvas.draw_rect(Rect2(foot + Vector2(-46 + i * 3, -8 - i * 7), Vector2(10, 3)), WOOD_LIGHT if i == 2 else WOOD)
	# Placa "Ecoponto" com o símbolo da reciclagem.
	canvas.draw_rect(Rect2(foot + Vector2(30, -54), Vector2(2, 24)), WOOD_DARK)
	canvas.draw_rect(Rect2(foot + Vector2(18, -60), Vector2(28, 14)), OUTLINE)
	canvas.draw_rect(Rect2(foot + Vector2(19, -59), Vector2(26, 12)), Color("3f7f4a"))
	canvas.draw_string(EcoTheme.DISPLAY, foot + Vector2(19, -50), "ECO", HORIZONTAL_ALIGNMENT_CENTER, 26, 9, Color("eef7d8"))
	# Tambores já salvos, em fileira sobre o deque.
	for i in barrels.size():
		var spot := foot + Vector2(-28 + (i % 4) * 16, -16 - (i / 4) * 10)
		draw_barrel(canvas, spot, barrels[i] != "vazio", 0.6, false)

## Mural de avisos da Associação, com o mapa das rotas preso.
static func draw_mural(canvas: CanvasItem, foot: Vector2) -> void:
	shadow(canvas, foot + Vector2(0, 2), 20)
	for x in [-18, 15]:
		canvas.draw_rect(Rect2(foot + Vector2(x, -22), Vector2(4, 23)), WOOD_DARK)
	canvas.draw_rect(Rect2(foot + Vector2(-24, -48), Vector2(48, 30)), OUTLINE)
	canvas.draw_rect(Rect2(foot + Vector2(-23, -47), Vector2(46, 28)), WOOD)
	canvas.draw_rect(Rect2(foot + Vector2(-20, -44), Vector2(40, 22)), Color("eadfba"))
	canvas.draw_line(foot + Vector2(-16, -26), foot + Vector2(-4, -38), Color("b65a3a"), 2)
	canvas.draw_line(foot + Vector2(-4, -38), foot + Vector2(12, -30), Color("b65a3a"), 2)
	canvas.draw_rect(Rect2(foot + Vector2(10, -42), Vector2(6, 6)), Color("3f8fb2"))
	canvas.draw_rect(Rect2(foot + Vector2(-25, -50), Vector2(50, 4)), WOOD_DARK)

## Pilha de sacos de areia junto à porta de uma casa.
static func draw_sandbags(canvas: CanvasItem, foot: Vector2, count := 5) -> void:
	shadow(canvas, foot + Vector2(0, 1), 18, 0.25)
	var spots := [Vector2(-12, 0), Vector2(0, 0), Vector2(12, 0), Vector2(-6, -6), Vector2(6, -6), Vector2(0, -12)]
	for i in mini(count, spots.size()):
		var c: Vector2 = foot + spots[i]
		canvas.draw_rect(Rect2(c + Vector2(-7, -5), Vector2(14, 7)), OUTLINE)
		canvas.draw_rect(Rect2(c + Vector2(-6, -4), Vector2(12, 5)), SAND_BAG)
		canvas.draw_rect(Rect2(c + Vector2(-6, -4), Vector2(12, 1)), SAND_BAG.lightened(0.2))
		canvas.draw_rect(Rect2(c + Vector2(-6, 0), Vector2(12, 1)), SAND_BAG_DARK)
		canvas.draw_rect(Rect2(c + Vector2(4, -3), Vector2(1, 3)), SAND_BAG_DARK)

## Barranco da encosta: terra exposta com rachaduras que fecham conforme `firm` (0–1).
static func draw_slope(canvas: CanvasItem, area: Rect2, firm: float) -> void:
	var soil := Color("9b7a52")
	canvas.draw_style_box(EcoTheme.panel(Color(soil, 0.55), 18), area.grow(6))
	canvas.draw_style_box(EcoTheme.panel(soil, 14), area)
	for i in 14:
		var p := area.position + Vector2(fposmod(i * 47.0, area.size.x - 10) + 4, fposmod(i * 29.0, area.size.y - 8) + 4)
		canvas.draw_rect(Rect2(p, Vector2(3, 2)), Color("7d603f") if i % 2 else Color("b8976a"))
	# Rachaduras em zigue-zague; somem com as raízes.
	var crack := Color(0.2, 0.12, 0.06, 0.85 * (1.0 - firm))
	if crack.a > 0.01:
		for line in [[Vector2(18, 10), Vector2(30, 22), Vector2(26, 34), Vector2(40, 48)], [Vector2(96, 6), Vector2(88, 20), Vector2(100, 30)], [Vector2(150, 18), Vector2(140, 34), Vector2(152, 50), Vector2(146, 62)]]:
			var points := PackedVector2Array()
			for point in line:
				points.append(area.position + point)
			canvas.draw_polyline(points, crack, 2)
	# Capim cobrindo a terra conforme ela firma.
	for i in int(18 * firm):
		var g := area.position + Vector2(fposmod(i * 37.0 + 9, area.size.x - 8), fposmod(i * 23.0 + 5, area.size.y - 6))
		canvas.draw_rect(Rect2(g, Vector2(2, 4)), Color("5f9b4c"))
		canvas.draw_rect(Rect2(g + Vector2(2, 1), Vector2(2, 3)), Color("8fd06a"))

## Cova marcada com estaca e fita; cavada mostra terra fofa.
static func draw_pit(canvas: CanvasItem, center: Vector2, dug: bool, marked: bool) -> void:
	canvas.draw_rect(Rect2(center + Vector2(-12, -4), Vector2(24, 9)), Color(0.18, 0.11, 0.06, 0.5))
	canvas.draw_rect(Rect2(center + Vector2(-10, -3), Vector2(20, 7)), Color("5e432a") if dug else Color("846443"))
	if dug:
		canvas.draw_rect(Rect2(center + Vector2(-14, 2), Vector2(6, 3)), Color("6f5034"))
		canvas.draw_rect(Rect2(center + Vector2(9, 1), Vector2(5, 3)), Color("6f5034"))
	if marked:
		canvas.draw_rect(Rect2(center + Vector2(12, -22), Vector2(3, 22)), WOOD_DARK)
		canvas.draw_rect(Rect2(center + Vector2(15, -22), Vector2(8, 4)), Color("f2c14e"))

## Raízes descendo pela encosta (crescem com `growth`).
static func draw_roots(canvas: CanvasItem, base: Vector2, growth: float, seed: int) -> void:
	if growth <= 0.0:
		return
	var color := Color("6b4a2c")
	for k in 4:
		var angle := 0.6 + k * 0.62 + (seed % 3) * 0.1
		var length := (10.0 + k * 3.0) * growth
		var mid := base + Vector2(cos(angle) * length * 0.5, sin(angle) * length * 0.6 + 2)
		var end := base + Vector2(cos(angle) * length, sin(angle) * length + 4)
		canvas.draw_line(base, mid, color, 2)
		canvas.draw_line(mid, end, color.lightened(0.15), 1)

## Cordão de bandeirinhas entre dois postes (festa de VerdeVale).
static func draw_bunting(canvas: CanvasItem, from: Vector2, to: Vector2, sag: float, sway := 0.0) -> void:
	var colors := [Color("d2483a"), Color("f2c14e"), Color("3f8fc4"), Color("2f7a45"), Color("f08a70"), Color("fbf2d9")]
	var steps := int(from.distance_to(to) / 12.0)
	var prev := from
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var point := from.lerp(to, t) + Vector2(0, sin(PI * t) * sag)
		canvas.draw_line(prev, point, Color("4b3725"), 1)
		if i < steps:
			var flag := point + Vector2(0, 1)
			var swing := sin(sway * 3.0 + i) * 1.5
			canvas.draw_colored_polygon(PackedVector2Array([flag + Vector2(-4, 0), flag + Vector2(4, 0), flag + Vector2(swing, 8)]), colors[i % colors.size()])
		prev = point

static func draw_pole(canvas: CanvasItem, foot: Vector2, height: float) -> void:
	shadow(canvas, foot, 5)
	canvas.draw_rect(Rect2(foot + Vector2(-2, -height), Vector2(4, height)), OUTLINE)
	canvas.draw_rect(Rect2(foot + Vector2(-1, -height), Vector2(2, height)), WOOD)
	canvas.draw_rect(Rect2(foot + Vector2(-3, -height - 3), Vector2(6, 4)), Color("f2c14e"))

## Arco-íris em faixas de pixel (coordenadas de tela).
static func draw_rainbow(canvas: CanvasItem, center: Vector2, radius: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var bands := [Color("e5534b"), Color("f0944a"), Color("f2d14e"), Color("6fbf5a"), Color("4f9fd6"), Color("7a6cc9")]
	for i in bands.size():
		var r := radius - i * 9.0
		var c: Color = bands[i]
		c.a = alpha * 0.55
		canvas.draw_arc(center, r, PI * 1.04, PI * 1.96, 64, c, 9.0)

## Pássaro em voo: duas asas em "v" que batem.
static func draw_bird(canvas: CanvasItem, point: Vector2, flap: float, color := Color("2b2b33")) -> void:
	var lift := 3.0 * sin(flap)
	canvas.draw_line(point, point + Vector2(-5, -lift), color, 2)
	canvas.draw_line(point, point + Vector2(5, -lift), color, 2)
	canvas.draw_rect(Rect2(point - Vector2(1, 0), Vector2(2, 2)), color)

## Tábua solta da ponte com o prego (minijogo do reparo).
static func draw_plank(canvas: CanvasItem, rect: Rect2, loose: bool) -> void:
	canvas.draw_rect(rect.grow(1), OUTLINE)
	canvas.draw_rect(rect, WOOD if not loose else Color("9a6a3e"))
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, 3)), WOOD_LIGHT)
	for i in 3:
		canvas.draw_line(rect.position + Vector2(8 + i * rect.size.x / 3.0, 7), rect.position + Vector2(20 + i * rect.size.x / 3.0, 9), WOOD_DARK, 1)

## Raízes expostas de uma árvore da margem segurando o barranco: saem da base do
## tronco, grossas e afinando, com curvas naturais, contorno escuro e luz no alto,
## e entram na terra junto à água (bank_x), presas a torrões e pedras.
static func draw_bank_roots(canvas: CanvasItem, base: Vector2, bank_x: float, seed: int) -> void:
	var bark := Color("6b4a2c")
	var bark_light := Color("9a7048")
	var outline := Color("2f1d12")
	# Barranco de terra exposta entre a árvore e a água, com sombra (oclusão) na base.
	var reach := maxf(bank_x - base.x, 24.0)
	var bank := PackedVector2Array([base + Vector2(6, -4), Vector2(bank_x + 2, base.y - 10), Vector2(bank_x + 4, base.y + 16), base + Vector2(4, 12)])
	canvas.draw_colored_polygon(bank, Color(0.36, 0.25, 0.15, 0.55))
	for k in 5:
		var angle := -0.55 + k * 0.32 + float((seed * 7 + k * 3) % 5) * 0.03
		var length := reach * (0.75 + 0.07 * ((seed + k) % 4))
		var start := base + Vector2(2 + k * 2 - 4, 2 - absi(k - 2))
		var end := start + Vector2(cos(angle), sin(angle) * 0.55) * length
		end.x = minf(end.x, bank_x + 3)
		var bend := Vector2(0, (6.0 if k % 2 == 0 else -5.0) + (seed % 3))
		var points: Array = []
		for s in 7:
			var t := s / 6.0
			var p := start.lerp(end, t) + bend * sin(t * PI)
			points.append(p.round())
		# Contorno grosso na base e afinando até a ponta.
		for s in 6:
			var w := 5.0 - s * 0.7
			canvas.draw_line(points[s], points[s + 1], outline, w + 2.0)
		for s in 6:
			var w := 5.0 - s * 0.7
			canvas.draw_line(points[s], points[s + 1], bark, w)
			if s < 4:
				canvas.draw_line(points[s] + Vector2(0, -1), points[s + 1] + Vector2(0, -1), bark_light, 1)
		# Ponta entrando na terra: torrão preso e, às vezes, uma pedra.
		var tip: Vector2 = points[6]
		canvas.draw_rect(Rect2(tip + Vector2(-3, -2), Vector2(6, 5)), outline)
		canvas.draw_rect(Rect2(tip + Vector2(-2, -1), Vector2(4, 3)), Color("7d5a37"))
		if (seed + k) % 2 == 0:
			canvas.draw_rect(Rect2(tip + Vector2(1, 1), Vector2(4, 3)), Color("8d877c"))
			canvas.draw_rect(Rect2(tip + Vector2(1, 1), Vector2(2, 1)), Color("b8b2a5"))
	# Duas raízes curtas para trás, para a árvore não parecer "pendurada".
	for k in 2:
		var back := base + Vector2(-8 - k * 4, 4 + k * 3)
		canvas.draw_line(base + Vector2(-2, 2), back, outline, 4)
		canvas.draw_line(base + Vector2(-2, 2), back, bark, 2)
