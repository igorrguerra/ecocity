class_name WorldProps
extends RefCounted
## Objetos em desenho vetorial, com a mesma escala e paleta dos sprites.
static func draw_cistern(canvas: CanvasItem, foot: Vector2, repaired: bool) -> void:
	canvas.draw_set_transform(foot)
	canvas.draw_style_box(EcoTheme.panel(Color("b7b297"), 8), Rect2(-46, -5, 92, 15))
	canvas.draw_rect(Rect2(-35, -65, 70, 67), Color("496d7c"))
	canvas.draw_rect(Rect2(-29, -60, 12, 57), Color("7296a0"))
	canvas.draw_rect(Rect2(23, -60, 8, 58), Color("375462"))
	for y in [-58, -36, -10]:
		canvas.draw_line(Vector2(-35, y), Vector2(35, y), Color("a3bcc0"), 3)
	canvas.draw_style_box(EcoTheme.panel(Color("9fb9bc"), 10), Rect2(-37, -72, 74, 17))
	canvas.draw_rect(Rect2(-16, -77, 32, 5), Color("365564"))
	canvas.draw_rect(Rect2(-5, -36, 10, 29), Color("294850"))
	canvas.draw_rect(Rect2(-2, -30 if repaired else -15, 4, 21 if repaired else 6), Color("80cbd1"))
	canvas.draw_line(Vector2(31, -16), Vector2(48, -16), Color("c0b784"), 6)
	canvas.draw_line(Vector2(48, -16), Vector2(48, -5), Color("c0b784"), 6)
	canvas.draw_circle(Vector2(43, -23), 7, Color("659477") if repaired else Color("b46c4f"), false, 3)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_planks(canvas: CanvasItem, point: Vector2, fade: float = 1.0) -> void:
	for i in range(4):
		var offset := Vector2(-20 + (i % 2) * 5, -4 - i * 5)
		canvas.draw_rect(Rect2(point + offset, Vector2(40, 5)), Color(0.57, 0.39, 0.24, fade))
		canvas.draw_rect(Rect2(point + offset + Vector2(2, 0), Vector2(35, 2)), Color(0.82, 0.65, 0.40, fade))
		canvas.draw_rect(Rect2(point + offset + Vector2(6, 2), Vector2(2, 2)), Color(0.36, 0.33, 0.28, fade))

static func draw_tool(canvas: CanvasItem, kind: String) -> void:
	var edge := Color("263d42")
	var steel := Color("bdcfce")
	var wood := Color("bb8957")
	match kind:
		"dig":
			canvas.draw_line(Vector2(-2, -7), Vector2(8, 14), edge, 5)
			canvas.draw_line(Vector2(-2, -7), Vector2(8, 14), wood, 3)
			var blade := PackedVector2Array([Vector2(3, 10), Vector2(11, 8), Vector2(17, 18), Vector2(14, 22), Vector2(9, 21)])
			canvas.draw_colored_polygon(blade, edge)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(6, 12), Vector2(10, 10), Vector2(15, 18), Vector2(13, 20), Vector2(10, 19)]), steel)
		"plant":
			canvas.draw_line(Vector2(4, 7), Vector2(3, -6), Color("3c693b"), 2)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(4, -3), Vector2(0, -9), Vector2(-6, -10), Vector2(-4, -4), Vector2(0, -1)]), Color("9fb969"))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(4, 0), Vector2(7, -6), Vector2(13, -8), Vector2(11, -2), Vector2(6, 2)]), Color("7b9f53"))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-1, 5), Vector2(10, 5), Vector2(8, 11), Vector2(1, 11)]), Color("80583f"))
			canvas.draw_line(Vector2(0, 6), Vector2(9, 6), Color("b1835a"), 2)
		"repair":
			canvas.draw_line(Vector2(-3, 5), Vector2(12, -8), edge, 6)
			canvas.draw_line(Vector2(-3, 5), Vector2(12, -8), wood, 3)
			canvas.draw_rect(Rect2(7, -13, 13, 9), edge)
			canvas.draw_rect(Rect2(8, -12, 10, 5), steel)
		"water":
			canvas.draw_arc(Vector2(1, 0), 6, 1.4, 4.8, 10, edge, 3, true)
			canvas.draw_line(Vector2(11, 6), Vector2(21, 0), edge, 6)
			canvas.draw_line(Vector2(11, 6), Vector2(21, 0), steel, 3)
			canvas.draw_style_box(EcoTheme.panel(edge, 3), Rect2(1, -4, 15, 15))
			canvas.draw_style_box(EcoTheme.panel(Color("76a7ac"), 2), Rect2(3, -2, 11, 11))
			canvas.draw_rect(Rect2(5, -1, 3, 7), Color("a5caca"))
		"barrier":
			# Duas tábuas encaixadas entre estacas (barreira de madeira do córrego).
			draw_plank_barrier(canvas, Vector2(-11, 0), Vector2(15, 0))
		"inspect":
			canvas.draw_rect(Rect2(-2, -3, 14, 17), edge)
			canvas.draw_rect(Rect2(0, -1, 10, 13), Color("ead8ad"))
			for y in [3, 6, 9]:
				canvas.draw_rect(Rect2(2, y, 6, 1), Color("788879"))


# --- Depósitos de resíduos (Capítulo 2) ------------------------------------------------
# Cada depósito é uma pequena pixel-art (1 texel = 1 px do mundo) montada uma vez por id
# e guardada em cache, com composição própria (_debris_<id>, no fim do arquivo) e um trecho
# discreto de mangueira reaproveitável. Cada objeto ganha contorno escuro próprio e luz do
# alto-esquerda; a sombra de contato suave é desenhada por baixo.
const DEBRIS_SIZE := Vector2i(100, 60)
const DEBRIS_FOOT := Vector2i(50, 46)
const DEBRIS_SHADOW := {"lata": Vector2(78, 20), "bobina": Vector2(76, 22), "tubos": Vector2(88, 20), "deposito": Vector2(82, 22), "encosta": Vector2(86, 22), "trilha": Vector2(92, 18)}
const OUTLINE := Color("1b2420")
const HOSE := [Color("1f5226"), Color("2f7a33"), Color("49a443"), Color("82d063"), Color("c4f095")]
const HOSE_GAP := Color("173a1d")
const BRASS := [Color("7a5a22"), Color("c49a3c"), Color("f2d77c")]
const BAG := [Color("23292f"), Color("3a434d"), Color("5d6976"), Color("94a1ad")]
const BAG_BLUE := [Color("1f3247"), Color("2f4f70"), Color("4f7aa0"), Color("96bdd8")]
const WOOD := [Color("5e3b22"), Color("94623a"), Color("c38f58"), Color("3a2414")]
const BUCKET := [Color("8a3f17"), Color("cc6a2a"), Color("f0a15c"), Color("4a2410")]
const PVC := [Color("7f8b89"), Color("c9d2ce"), Color("f2f6f3"), Color("434d4b")]
const DIRT := [Color("5d4329"), Color("8a6843"), Color("b18a5a"), Color("cfae7c")]
const CAN_COLORS := [[Color("7d2a25"), Color("bf463b"), Color("ea7a66")], [Color("2a5f38"), Color("3f8f52"), Color("7ac68a")], [Color("27486e"), Color("3c6ea4"), Color("80b0dc")], [Color("6f7a7c"), Color("a9b4b4"), Color("e2e9e6")]]
const STEEL := [Color("5f6a6c"), Color("a9b4b4"), Color("e2e9e6")]
const PET := [Color("4f8a9a"), Color("93cad6"), Color("dff5f7"), Color("2d63b0")]
static var _debris_cache := {}
static var _soft_shadow_texture: GradientTexture2D

static func draw_debris(canvas: CanvasItem, id: String = "deposito") -> void:
	var shadow: Vector2 = DEBRIS_SHADOW.get(id, Vector2(80, 20))
	canvas.draw_texture_rect(_soft_shadow(), Rect2(Vector2(-shadow.x * 0.5, -shadow.y * 0.5 - 2), shadow), false)
	canvas.draw_texture(debris_texture(id), -Vector2(DEBRIS_FOOT))

## Textura em cache do depósito `id` (o pé do monte fica em DEBRIS_FOOT).
static func debris_texture(id: String) -> ImageTexture:
	if _debris_cache.has(id):
		return _debris_cache[id]
	var img := _layer()
	var f := Vector2(DEBRIS_FOOT)
	match id:
		"lata": _debris_lata(img, f)
		"bobina": _debris_bobina(img, f)
		"tubos": _debris_tubos(img, f)
		"deposito": _debris_deposito(img, f)
		"encosta": _debris_encosta(img, f)
		_: _debris_trilha(img, f)
	var texture := ImageTexture.create_from_image(img)
	_debris_cache[id] = texture
	return texture

## Mosquinhas discretas sobre o depósito: indicam que ele é interagível.
static func debris_flies(id: String) -> Node2D:
	var flies := DebrisFlies.new()
	flies.phase = float(id.hash() % 628) / 100.0
	return flies

class DebrisFlies extends Node2D:
	var phase := 0.0
	var time := 0.0
	var tick := 0.0
	func _process(delta: float) -> void:
		time += delta
		tick += delta
		if tick >= 0.09 and is_visible_in_tree():
			tick = 0.0
			queue_redraw()
	func _draw() -> void:
		for i in range(3):
			var a := time * (2.3 + i * 0.8) + phase + i * 2.1
			var p := Vector2(cos(a) * (6.0 + i * 4.0) - 4.0, sin(a * 1.7) * 3.0 - 28.0 - i * 3.0).round()
			draw_rect(Rect2(p, Vector2(2, 1) if int(time * 14.0 + i) % 2 == 0 else Vector2(1, 1)), Color(0.07, 0.09, 0.08, 0.8))

## Rolo de mangueira carregado pelo jogador (mesma espiral verde do depósito, em vetor
## para escalar bem durante o gesto de levantar).
static func draw_hose(canvas: CanvasItem, point: Vector2, fade := 1.0) -> void:
	var alpha := Color(1, 1, 1, fade)
	var center := point + Vector2(0, -6)
	var side := PackedVector2Array()
	var top := PackedVector2Array()
	for i in range(41):
		var t := float(i) / 40.0
		side.append(center + Vector2(cos(t * TAU) * 10.0, sin(t * TAU) * 7.0 + 2.5))
	for i in range(97):
		var t := float(i) / 96.0
		var angle := t * TAU * 2.6 + 0.6
		var radius := 3.0 + t * 7.0
		top.append(center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.7))
	canvas.draw_polyline(side, OUTLINE * alpha, 5.0, true)
	canvas.draw_polyline(side, HOSE[0] * alpha, 3.0, true)
	canvas.draw_polyline(top, OUTLINE * alpha, 4.2, true)
	canvas.draw_polyline(top, HOSE[2] * alpha, 2.4, true)
	var shine := PackedVector2Array()
	for p in top:
		var d := p - center
		if d.x + d.y < -4.0 and d.length() > 4.0: shine.append(p + Vector2(-0.4, -0.5))
		elif shine.size() > 1:
			canvas.draw_polyline(shine, HOSE[3] * alpha, 1.0, true)
			shine.clear()
		else:
			shine.clear()
	if shine.size() > 1: canvas.draw_polyline(shine, HOSE[3] * alpha, 1.0, true)
	var tail := PackedVector2Array([top[top.size() - 1], center + Vector2(13, 3), center + Vector2(15, 8)])
	canvas.draw_polyline(tail, OUTLINE * alpha, 4.2, true)
	canvas.draw_polyline(tail, HOSE[2] * alpha, 2.4, true)
	var nozzle := center + Vector2(15, 8)
	canvas.draw_rect(Rect2(nozzle + Vector2(-2.5, -0.5), Vector2(5, 5)), OUTLINE * alpha)
	canvas.draw_rect(Rect2(nozzle + Vector2(-1.5, 0.5), Vector2(3, 3)), BRASS[1] * alpha)
	canvas.draw_rect(Rect2(nozzle + Vector2(-1.5, 0.5), Vector2(1, 2)), BRASS[2] * alpha)

# --- Pintura em pixel (camadas com contorno automático) ---------------------------------
static func _soft_shadow() -> GradientTexture2D:
	if _soft_shadow_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0.08, 0.16, 0.12, 0.34))
		gradient.set_color(1, Color(0.08, 0.16, 0.12, 0.0))
		gradient.add_point(0.55, Color(0.08, 0.16, 0.12, 0.2))
		_soft_shadow_texture = GradientTexture2D.new()
		_soft_shadow_texture.width = 64
		_soft_shadow_texture.height = 16
		_soft_shadow_texture.gradient = gradient
		_soft_shadow_texture.fill = GradientTexture2D.FILL_RADIAL
		_soft_shadow_texture.fill_from = Vector2(0.5, 0.5)
		_soft_shadow_texture.fill_to = Vector2(1, 0.5)
	return _soft_shadow_texture

static func _layer() -> Image:
	return Image.create_empty(DEBRIS_SIZE.x, DEBRIS_SIZE.y, false, Image.FORMAT_RGBA8)

static func _put(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, color)

static func _box(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_put(img, xx, yy, color)

static func _oval(img: Image, center: Vector2, radii: Vector2, color: Color, lower_only := false) -> void:
	for y in range(floori(center.y - radii.y) - 1, ceili(center.y + radii.y) + 1):
		if lower_only and y + 0.5 < center.y:
			continue
		for x in range(floori(center.x - radii.x) - 1, ceili(center.x + radii.x) + 1):
			var d := Vector2((x + 0.5 - center.x) / radii.x, (y + 0.5 - center.y) / radii.y)
			if d.length_squared() <= 1.0:
				_put(img, x, y, color)

static func _stroke(img: Image, a: Vector2, b: Vector2, radius: float, color: Color) -> void:
	var steps := maxi(1, ceili(a.distance_to(b) * 2.0))
	for i in range(steps + 1):
		_oval(img, a.lerp(b, float(i) / steps), Vector2(radius, radius), color)

static func _poly(img: Image, points: PackedVector2Array, color: Color) -> void:
	var area := Rect2(points[0], Vector2.ZERO)
	for p in points: area = area.expand(p)
	for y in range(floori(area.position.y), ceili(area.end.y) + 1):
		for x in range(floori(area.position.x), ceili(area.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				_put(img, x, y, color)

static func _same(a: Color, b: Color) -> bool:
	return a.a > 0.5 and absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.03

## Reaplica luz do alto-esquerda nos pixels da cor base de uma forma arredondada.
static func _shade(img: Image, center: Vector2, radii: Vector2, base: Color, light: Color, dark: Color, high := 0.38, low := -0.32) -> void:
	var area := img.get_used_rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if not _same(img.get_pixel(x, y), base):
				continue
			var n := Vector2((x + 0.5 - center.x) / radii.x, (y + 0.5 - center.y) / radii.y)
			var lit := -(n.x + n.y) * 0.7071
			if lit > high: img.set_pixel(x, y, light)
			elif lit < low: img.set_pixel(x, y, dark)

## Contorna a camada (1 px por fora) e a funde sobre o depósito.
static func _stamp(dst: Image, layer: Image) -> void:
	var area := layer.get_used_rect().grow(1).intersection(Rect2i(Vector2i.ZERO, layer.get_size()))
	var edge: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if layer.get_pixel(x, y).a > 0.5:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < layer.get_width() and q.y < layer.get_height() and layer.get_pixelv(q).a > 0.5:
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		layer.set_pixelv(p, OUTLINE)
	dst.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)

## Rolo de mangueira: espiral de várias voltas, lateral empilhada, ponta solta e engate.
static func _paint_coil(dst: Image, center: Vector2, r_out: float, tail: PackedVector2Array) -> void:
	var layer := _layer()
	var squash := 0.68
	var spacing := 4.2
	var tube := 3.0
	var r_in := maxf(3.2, r_out - 3.0 * spacing)
	for k in range(3, 0, -1):
		var c := center + Vector2(0, k)
		for y in range(floori(c.y - r_out * squash) - 1, ceili(c.y + r_out * squash) + 1):
			for x in range(floori(c.x - r_out) - 1, ceili(c.x + r_out) + 1):
				var rr := Vector2(x + 0.5 - c.x, (y + 0.5 - c.y) / squash).length()
				if rr <= r_out and rr >= r_in - 0.4:
					_put(layer, x, y, HOSE[0] if k == 2 else HOSE[1])
	for y in range(floori(center.y - r_out * squash) - 1, ceili(center.y + r_out * squash) + 1):
		for x in range(floori(center.x - r_out) - 1, ceili(center.x + r_out) + 1):
			var d := Vector2(x + 0.5 - center.x, (y + 0.5 - center.y) / squash)
			var rr := d.length()
			if rr > r_out or rr < r_in - 0.4:
				continue
			var t := (atan2(d.y, d.x) + PI) / TAU
			var phase := fposmod(rr - r_in - t * spacing, spacing)
			if phase >= tube:
				_put(layer, x, y, HOSE_GAP)
				continue
			var across := 1.0 - absf(phase / tube - 0.5) * 2.0
			var lit := -(d.x + d.y) / maxf(rr, 0.01) * 0.7071
			var v := lit * 0.55 + across * 0.7 - 0.25
			_put(layer, x, y, HOSE[4] if v > 0.72 else HOSE[3] if v > 0.38 else HOSE[2] if v > -0.02 else HOSE[1])
	# Ponta solta: sai da volta externa e termina num engate de latão.
	var points := PackedVector2Array()
	if tail.size() > 0:
		var first := Vector2(DEBRIS_FOOT) + tail[0]
		var aim := atan2((first.y - center.y) / squash, first.x - center.x)
		points.append(center + Vector2(cos(aim) * (r_out - 1.5), sin(aim) * (r_out - 1.5) * squash))
		for p in tail: points.append(Vector2(DEBRIS_FOOT) + p)
	for i in range(points.size() - 1):
		_stroke(layer, points[i] + Vector2(0, 0.6), points[i + 1] + Vector2(0, 0.6), 1.5, HOSE[1])
	for i in range(points.size() - 1):
		_stroke(layer, points[i] + Vector2(0, -0.3), points[i + 1] + Vector2(0, -0.3), 0.9, HOSE[2])
	for i in range(points.size() - 1):
		_stroke(layer, points[i] + Vector2(-0.3, -0.9), points[i + 1] + Vector2(-0.3, -0.9), 0.45, HOSE[3])
	_stamp(dst, layer)
	if points.size() > 1:
		var end := points[points.size() - 1]
		var dir := (end - points[points.size() - 2]).normalized()
		var nozzle := _layer()
		_stroke(nozzle, end, end + dir * 4.5, 2.0, BRASS[1])
		_stroke(nozzle, end + dir * 4.5, end + dir * 7.0, 1.2, BRASS[0])
		_stroke(nozzle, end + dir * 1.0 + Vector2(-0.4, -0.8), end + dir * 3.5 + Vector2(-0.4, -0.8), 0.45, BRASS[2])
		_stroke(nozzle, end + dir * 2.2 + Vector2(0, -1.5), end + dir * 2.2 + Vector2(0, 1.5), 0.45, BRASS[0])
		_stamp(dst, nozzle)

## Saco de lixo preto/azul amarrado, com nó e fitilho.
static func _paint_bag(dst: Image, foot: Vector2, size: Vector2, tones: Array, tie: Color) -> void:
	var layer := _layer()
	var center := foot - Vector2(0, size.y * 0.45)
	_oval(layer, center, Vector2(size.x * 0.5, size.y * 0.45), tones[1])
	_oval(layer, foot - Vector2(0, size.y * 0.22), Vector2(size.x * 0.54, size.y * 0.22), tones[1])
	var top := foot - Vector2(0, size.y * 0.9)
	_oval(layer, top + Vector2(0, -1), Vector2(1.6, 2.2), tones[1])
	_poly(layer, PackedVector2Array([top + Vector2(-1, -1), top + Vector2(-5, -5), top + Vector2(-2, -4), top + Vector2(0, -2)]), tones[1])
	_poly(layer, PackedVector2Array([top + Vector2(1, -1), top + Vector2(5, -6), top + Vector2(3, -2)]), tones[1])
	_shade(layer, center, Vector2(size.x * 0.5, size.y * 0.5), tones[1], tones[2], tones[0])
	_stroke(layer, top + Vector2(0, 3), top + Vector2(-3, 8), 0.45, tones[0])
	_stroke(layer, top + Vector2(1, 3), top + Vector2(4, 7), 0.45, tones[0])
	_stroke(layer, foot + Vector2(size.x * 0.1, -size.y * 0.35), foot + Vector2(size.x * 0.25, -size.y * 0.15), 0.45, tones[0])
	_oval(layer, center + Vector2(-size.x * 0.22, -size.y * 0.15), Vector2(1.3, 2.0), tones[3])
	_box(layer, roundi(top.x) - 2, roundi(top.y) + 1, 4, 1, tie)
	_stamp(dst, layer)

## Lata de alumínio deitada ou em pé, amassada ou não.
static func _paint_can(dst: Image, center: Vector2, tones: Array, standing: bool, crushed: bool) -> void:
	var layer := _layer()
	var x := roundi(center.x)
	var y := roundi(center.y)
	if standing:
		_box(layer, x - 3, y - 4, 6, 8, tones[1])
		_box(layer, x - 3, y - 4, 1, 8, tones[2])
		_box(layer, x + 2, y - 4, 1, 8, tones[0])
		_box(layer, x - 3, y - 6, 6, 2, STEEL[1])
		_box(layer, x - 2, y - 6, 3, 1, STEEL[2])
		_box(layer, x - 3, y - 1, 6, 2, Color(1, 1, 1, 0.9))
		if crushed:
			_box(layer, x - 3, y, 2, 2, Color(0, 0, 0, 0))
			_box(layer, x - 1, y - 1, 1, 3, tones[0])
	else:
		_box(layer, x - 4, y - 2, 8, 5, tones[1])
		_box(layer, x - 4, y - 2, 8, 1, tones[2])
		_box(layer, x - 4, y + 2, 8, 1, tones[0])
		_box(layer, x - 1, y - 1, 2, 3, Color("f1ede0"))
		_box(layer, x - 5, y - 2, 1, 5, STEEL[1])
		_box(layer, x - 5, y - 2, 1, 1, STEEL[2])
		_box(layer, x + 4, y - 2, 1, 5, STEEL[0])
		_put(layer, x + 4, y, OUTLINE)
		if crushed:
			_box(layer, x + 1, y - 2, 2, 1, Color(0, 0, 0, 0))
			_box(layer, x + 1, y - 1, 1, 3, tones[0])
	_stamp(dst, layer)

## Garrafa PET deitada (ou inclinada), com rótulo e tampa azul.
static func _paint_bottle(dst: Image, center: Vector2, tilted: bool) -> void:
	var layer := _layer()
	var dir := Vector2(1, -0.35).normalized() if tilted else Vector2.RIGHT
	var body_a := center - dir * 6.0
	var body_b := center + dir * 3.0
	_stroke(layer, body_a, body_b, 2.4, PET[1])
	_stroke(layer, body_b, body_b + dir * 3.0, 1.4, PET[1])
	_stroke(layer, body_b + dir * 3.5, body_b + dir * 5.0, 1.2, PET[3])
	_stroke(layer, body_a + Vector2(0.5, -1.3), body_b + Vector2(0, -1.3), 0.5, PET[2])
	_stroke(layer, body_a + Vector2(0, 1.6), body_b + Vector2(0, 1.6), 0.5, PET[0])
	_stroke(layer, center - dir * 2.5 + Vector2(0, -2), center - dir * 2.5 + Vector2(0, 2), 0.9, Color("d0473c"))
	_stamp(dst, layer)

static func _paint_cap(dst: Image, center: Vector2, color: Color) -> void:
	var layer := _layer()
	_box(layer, roundi(center.x) - 1, roundi(center.y) - 1, 3, 2, color)
	_put(layer, roundi(center.x) - 1, roundi(center.y) - 1, color.lightened(0.4))
	_stamp(dst, layer)

## Papel/plástico amassado.
static func _paint_scrap(dst: Image, center: Vector2) -> void:
	var layer := _layer()
	_poly(layer, PackedVector2Array([center + Vector2(-3, -1), center + Vector2(0, -3), center + Vector2(3, -1), center + Vector2(2, 2), center + Vector2(-2, 2)]), Color("e9e4d2"))
	_put(layer, roundi(center.x), roundi(center.y), Color("a8a28d"))
	_put(layer, roundi(center.x) + 1, roundi(center.y) - 1, Color("a8a28d"))
	_stamp(dst, layer)

## Caixote de madeira com tábua quebrada.
static func _paint_crate(dst: Image, front: Rect2i, broken: bool) -> void:
	var layer := _layer()
	var x := front.position.x
	var y := front.position.y
	_box(layer, x + 1, y - 4, front.size.x - 1, 4, WOOD[2])
	_box(layer, x + 1, y - 4, front.size.x - 1, 1, WOOD[2].lightened(0.2))
	_box(layer, x, y, front.size.x, front.size.y, WOOD[1])
	for row in range(y + 4, y + front.size.y, 4):
		_box(layer, x, row, front.size.x, 1, WOOD[0])
	_box(layer, x, y, 2, front.size.y, WOOD[0])
	_box(layer, x + front.size.x - 2, y, 2, front.size.y, WOOD[0])
	_box(layer, x + 2, y + 1, front.size.x - 4, 1, WOOD[2])
	if broken:
		var hx := x + front.size.x / 2 - 2
		_poly(layer, PackedVector2Array([Vector2(hx, y + 5), Vector2(hx + 6, y + 4), Vector2(hx + 5, y + 7), Vector2(hx + 7, y + 8), Vector2(hx, y + 8)]), WOOD[3])
		_box(layer, x + 2, y - 4, 3, 4, Color(0, 0, 0, 0))
	_stamp(dst, layer)

## Tábuas soltas no chão (trilha).
static func _paint_planks(dst: Image, origin: Vector2) -> void:
	var layer := _layer()
	_poly(layer, PackedVector2Array([origin + Vector2(-9, 1), origin + Vector2(10, -3), origin + Vector2(11, 0), origin + Vector2(-8, 4)]), WOOD[1])
	_stroke(layer, origin + Vector2(-8, 1.2), origin + Vector2(10, -2.6), 0.4, WOOD[2])
	_put(layer, roundi(origin.x) + 4, roundi(origin.y) - 1, WOOD[3])
	_stamp(dst, layer)
	layer = _layer()
	_poly(layer, PackedVector2Array([origin + Vector2(-4, 5), origin + Vector2(12, 4), origin + Vector2(12, 7), origin + Vector2(-4, 8)]), WOOD[1])
	_box(layer, roundi(origin.x) - 4, roundi(origin.y) + 5, 16, 1, WOOD[2])
	_box(layer, roundi(origin.x) + 9, roundi(origin.y) + 5, 1, 3, WOOD[0])
	_stamp(dst, layer)

## Balde plástico tombado e rachado.
static func _paint_bucket(dst: Image, center: Vector2) -> void:
	var layer := _layer()
	_poly(layer, PackedVector2Array([center + Vector2(-7, -6), center + Vector2(6, -4), center + Vector2(6, 4), center + Vector2(-7, 6)]), BUCKET[1])
	_shade(layer, center, Vector2(7, 6), BUCKET[1], BUCKET[2], BUCKET[0], 0.5, -0.4)
	_oval(layer, center + Vector2(-7, 0), Vector2(2.6, 6.2), BUCKET[2])
	_oval(layer, center + Vector2(-7, 0.4), Vector2(1.6, 4.8), BUCKET[3])
	_stroke(layer, center + Vector2(0, -5), center + Vector2(2, -1), 0.45, BUCKET[0])
	_stroke(layer, center + Vector2(2, -1), center + Vector2(0, 2), 0.45, BUCKET[0])
	_box(layer, roundi(center.x) - 4, roundi(center.y) + 6, 7, 1, Color("8c9493"))
	_stamp(dst, layer)

## Cano de PVC deitado, com a boca aparente na ponta `b`.
static func _paint_pipe(dst: Image, a: Vector2, b: Vector2, radius: float) -> void:
	var layer := _layer()
	_stroke(layer, a, b, radius, PVC[1])
	var up := (b - a).orthogonal().normalized()
	if up.y > 0: up = -up
	_stroke(layer, a + up * radius * 0.5, b + up * radius * 0.5, maxf(0.5, radius * 0.3), PVC[2])
	_stroke(layer, a - up * radius * 0.65, b - up * radius * 0.65, 0.5, PVC[0])
	_oval(layer, b, Vector2(radius * 0.7, radius), PVC[2])
	_oval(layer, b + Vector2(0.3, 0.3), Vector2(radius * 0.4, radius * 0.6), PVC[3])
	_stamp(dst, layer)

## Joelho de PVC laranja (conexão de esgoto).
static func _paint_elbow(dst: Image, corner: Vector2) -> void:
	var layer := _layer()
	_stroke(layer, corner + Vector2(-8, 0), corner, 2.6, BUCKET[1])
	_stroke(layer, corner, corner + Vector2(0, -7), 2.6, BUCKET[1])
	_stroke(layer, corner + Vector2(-8, -1.3), corner + Vector2(-1, -1.3), 0.6, BUCKET[2])
	_stroke(layer, corner + Vector2(-1.3, -1), corner + Vector2(-1.3, -7), 0.6, BUCKET[2])
	_box(layer, roundi(corner.x) - 3, roundi(corner.y) - 9, 6, 2, BUCKET[2])
	_oval(layer, corner + Vector2(0, -9), Vector2(1.6, 0.8), BUCKET[3])
	_stamp(dst, layer)

## Monte de terra; `front` desenha só a borda da frente, que cobre o entulho enterrado.
static func _paint_mound(dst: Image, center: Vector2, radii: Vector2, front: bool) -> void:
	var layer := _layer()
	var k := radii / Vector2(40, 12)
	if front:
		for p in [Vector2(-29, 1), Vector2(-14, 2), Vector2(1, 1), Vector2(16, 2), Vector2(30, 0)]:
			_oval(layer, center + p * k, Vector2(9.5, 4.6) * k, DIRT[1])
		_shade(layer, center + Vector2(0, -2), Vector2(radii.x, 6), DIRT[1], DIRT[2], DIRT[0], 0.5, -0.45)
		for p in [Vector2(-26, 0), Vector2(-9, 2), Vector2(8, 1), Vector2(28, -1)]:
			_box(layer, roundi(center.x + p.x * k.x), roundi(center.y + p.y), 2, 1, DIRT[3])
		for p in [Vector2(-18, 3), Vector2(14, 4), Vector2(34, 1)]:
			_put(layer, roundi(center.x + p.x * k.x), roundi(center.y + p.y), DIRT[0])
	else:
		_oval(layer, center + Vector2(0, -4) * k, Vector2(40, 10) * k, DIRT[1])
		_oval(layer, center + Vector2(-14, -9) * k, Vector2(13, 8) * k, DIRT[1])
		_oval(layer, center + Vector2(9, -11) * k, Vector2(14, 8) * k, DIRT[1])
		_oval(layer, center + Vector2(27, -6) * k, Vector2(9, 6) * k, DIRT[1])
		_shade(layer, center + Vector2(0, -8) * k, Vector2(40, 14) * k, DIRT[1], DIRT[2], DIRT[0], 0.3, -0.35)
		for p in [Vector2(-22, -14), Vector2(4, -17), Vector2(18, -15)]:
			_box(layer, roundi(center.x + p.x * k.x), roundi(center.y + p.y * k.y), 2, 1, DIRT[3])
		for p in [Vector2(-34, -8), Vector2(30, -10), Vector2(-6, -18)]:
			_box(layer, roundi(center.x + p.x * k.x), roundi(center.y + p.y * k.y), 1, 2, Color("6f9a49"))
			_put(layer, roundi(center.x + p.x * k.x) + 1, roundi(center.y + p.y * k.y), Color("8fb85c"))
	_stamp(dst, layer)

# --- Props aquáticos (desenhados em WaterOverlay, só quando o cenário muda) ----

static func draw_lily_pad(canvas: CanvasItem, center: Vector2, radius: float, flower: bool = false) -> void:
	var c := center.round()
	var r := roundf(radius)
	canvas.draw_rect(Rect2(c + Vector2(-r, -r * 0.5 + 1), Vector2(r * 2, r)), Color("3f7448"))
	canvas.draw_rect(Rect2(c + Vector2(-r + 2, -r * 0.5 - 1), Vector2(r * 2 - 4, r + 2)), Color("4f8a52"))
	canvas.draw_rect(Rect2(c + Vector2(-r + 3, -r * 0.5), Vector2(r - 2, 2)), Color("74ad68"))
	# Recorte característico da folha.
	canvas.draw_line(c, c + Vector2(r - 1, 0), Color("2f5a3a"), 1)
	if flower:
		canvas.draw_rect(Rect2(c + Vector2(-3, -4), Vector2(6, 4)), Color("f2b6c6"))
		canvas.draw_rect(Rect2(c + Vector2(-1, -6), Vector2(2, 2)), Color("fbe3ea"))
		canvas.draw_rect(Rect2(c + Vector2(-1, -3), Vector2(2, 2)), Color("f2d36b"))

static func draw_reeds(canvas: CanvasItem, base: Vector2, count: int = 3, seed: int = 0) -> void:
	for i in count:
		var x := roundf(base.x + i * 4 - count * 2)
		var height := 12.0 + float((seed * 7 + i * 5) % 9)
		var lean := float((seed + i) % 3 - 1)
		canvas.draw_line(Vector2(x, base.y), Vector2(x + lean, base.y - height), Color("4d7a3f"), 2)
		canvas.draw_line(Vector2(x + 1, base.y), Vector2(x + 3 + lean, base.y - height * 0.6), Color("6f9c4f"), 1)
		if (seed + i) % 2 == 0:
			canvas.draw_rect(Rect2(Vector2(x - 1 + lean, base.y - height - 2), Vector2(3, 6)), Color("7a5232"))

static func draw_grass_tuft(canvas: CanvasItem, base: Vector2) -> void:
	for offset in [-3, 0, 3]:
		canvas.draw_line(base + Vector2(offset, 0), base + Vector2(offset * 1.4, -6 - absf(offset)), Color("5e8f48"), 1)

static func draw_flower(canvas: CanvasItem, point: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(point.round() + Vector2(0, 2), Vector2(1, 4)), Color("4e8d52"))
	canvas.draw_rect(Rect2(point.round() + Vector2(-1, 0), Vector2(3, 3)), color)

static func draw_pier(canvas: CanvasItem, deck: Rect2, horizontal: bool, posts: Array) -> void:
	for post: Vector2 in posts:
		canvas.draw_rect(Rect2(post + Vector2(-2, 0), Vector2(5, 9)), Color("4e3a27"))
		canvas.draw_rect(Rect2(post + Vector2(-2, 7), Vector2(5, 2)), Color(0.85, 0.93, 0.92, 0.7))
	canvas.draw_rect(Rect2(deck.position + Vector2(2, 3), deck.size), Color(0.1, 0.18, 0.2, 0.3))
	canvas.draw_rect(deck, Color("8a6440"))
	var step := 6.0
	if horizontal:
		var x := deck.position.x
		while x < deck.end.x:
			canvas.draw_rect(Rect2(x, deck.position.y, minf(5, deck.end.x - x), deck.size.y), Color("b08356"))
			canvas.draw_rect(Rect2(x + 1, deck.position.y + 1, 1, deck.size.y - 2), Color("cfa572"))
			x += step
	else:
		var y := deck.position.y
		while y < deck.end.y:
			canvas.draw_rect(Rect2(deck.position.x, y, deck.size.x, minf(5, deck.end.y - y)), Color("b08356"))
			canvas.draw_rect(Rect2(deck.position.x + 1, y + 1, deck.size.x - 2, 1), Color("cfa572"))
			y += step

static func draw_submerged_log(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(0.24, 0.20, 0.13, 0.42))
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 1), Vector2(rect.size.x - 6, 2)), Color(0.45, 0.38, 0.24, 0.35))
	canvas.draw_rect(Rect2(rect.end - Vector2(5, rect.size.y), Vector2(5, rect.size.y)), Color(0.33, 0.27, 0.17, 0.45))

static func draw_rock_shadow(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var c := center.round()
	canvas.draw_rect(Rect2(c + Vector2(-radius, -radius * 0.5), Vector2(radius * 2, radius)), Color(0.12, 0.22, 0.26, 0.28))
	canvas.draw_rect(Rect2(c + Vector2(-radius + 3, -radius * 0.5 - 2), Vector2(radius * 2 - 6, radius + 4)), Color(0.12, 0.22, 0.26, 0.2))

static func draw_bank_rock(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var c := center.round()
	canvas.draw_rect(Rect2(c + Vector2(-size, -size * 0.6), Vector2(size * 2, size * 1.2)), Color("857a68"))
	canvas.draw_rect(Rect2(c + Vector2(-size + 2, -size * 0.6), Vector2(size * 2 - 5, 2)), Color("b3a88f"))
	canvas.draw_rect(Rect2(c + Vector2(-size, size * 0.6 - 2), Vector2(size * 2, 2)), Color("5d5446"))

## Lixo flutuante leve do trecho contaminado: garrafa, sacolinha ou folhas mortas.
static func draw_trash(canvas: CanvasItem, point: Vector2, kind: int, alpha: float) -> void:
	var p := point.round()
	match kind % 3:
		0:
			canvas.draw_rect(Rect2(p, Vector2(9, 4)), Color(0.55, 0.78, 0.72, alpha))
			canvas.draw_rect(Rect2(p + Vector2(9, 1), Vector2(3, 2)), Color(0.85, 0.35, 0.28, alpha))
			canvas.draw_rect(Rect2(p + Vector2(2, 1), Vector2(4, 1)), Color(0.9, 0.97, 0.95, alpha))
		1:
			canvas.draw_rect(Rect2(p, Vector2(8, 6)), Color(0.92, 0.92, 0.88, alpha * 0.85))
			canvas.draw_rect(Rect2(p + Vector2(1, -2), Vector2(2, 2)), Color(0.92, 0.92, 0.88, alpha * 0.85))
			canvas.draw_rect(Rect2(p + Vector2(5, -2), Vector2(2, 2)), Color(0.92, 0.92, 0.88, alpha * 0.85))
		2:
			canvas.draw_rect(Rect2(p, Vector2(5, 3)), Color(0.55, 0.40, 0.20, alpha))
			canvas.draw_rect(Rect2(p + Vector2(6, 3), Vector2(4, 3)), Color(0.66, 0.50, 0.24, alpha))
			canvas.draw_rect(Rect2(p + Vector2(2, 5), Vector2(3, 2)), Color(0.47, 0.35, 0.18, alpha))

# --- Mudas por espécie (Capítulo 2) -------------------------------------------------------
# Cada espécie tem silhueta própria em dois estágios: "sown" (muda recém-plantada) e
# "recovered" (planta firmada; `growth` 0..1 faz crescer e florir/frutificar). `variant`
# (0..5, uma por cova do canteiro) muda altura, espelhamento, inclinação e número de folhas
# de forma determinística, para que as seis mudas não sejam cópias. Mesma técnica dos
# depósitos: camadas pintadas pixel a pixel, contorno escuro automático e luz do alto-esquerda.
const SEEDLING_SIZE := Vector2i(34, 48)
const SEEDLING_FOOT := Vector2i(17, 44)
const GROWTH_STEPS := 4
const LEAF := [Color("2e5a2f"), Color("4c8a41"), Color("79b653"), Color("b1db7c")]
const LEAF_DARK := [Color("1f4429"), Color("2f603a"), Color("467f4c"), Color("74a96a")]
const BARK := [Color("4e3220"), Color("7a5232"), Color("a87a4c")]
const PALE_STEM := [Color("8c8768"), Color("c4bd98"), Color("ebe5c6")]
const SILVER := [Color("8f9e98"), Color("c3cfc8"), Color("eef3ee")]
const IPE_FLOWER := [Color("c48a1e"), Color("f2c230"), Color("fde38a")]
const POD := [Color("4f7a2a"), Color("86ad45"), Color("c0dc7c")]
const BERRY := [Color("7e1c1a"), Color("c8322b"), Color("f27a62")]
# Variação por cova: [altura, espelho, inclinação das folhas, folhas extras].
const SEED_VARIANTS := [[0, 1, 0, 0], [2, -1, 1, 1], [-2, 1, -1, 0], [3, -1, 0, -1], [-1, -1, -1, 1], [1, 1, 1, 0]]
static var _seedling_cache := {}

## Desenha a muda com o pé em `origin` do `canvas`, com sombra de contato suave.
static func draw_seedling(canvas: CanvasItem, species: String, stage: String = "sown", growth: float = 0.0, variant: int = 0, origin := Vector2.ZERO) -> void:
	var width := 14.0 if stage == "sown" else 22.0
	canvas.draw_texture_rect(_soft_shadow(), Rect2(origin + Vector2(-width * 0.5, -3), Vector2(width, 6)), false)
	canvas.draw_texture(seedling_texture(species, stage, growth, variant), origin - Vector2(SEEDLING_FOOT))

## Textura em cache da muda (pé em SEEDLING_FOOT). `growth` é quantizado em GROWTH_STEPS.
static func seedling_texture(species: String, stage: String = "sown", growth: float = 0.0, variant: int = 0) -> ImageTexture:
	var step := 0 if stage == "sown" else clampi(roundi(clampf(growth, 0.0, 1.0) * (GROWTH_STEPS - 1)), 0, GROWTH_STEPS - 1)
	variant = posmod(variant, SEED_VARIANTS.size())
	var key := "%s|%s|%d|%d" % [species, stage, step, variant]
	if _seedling_cache.has(key):
		return _seedling_cache[key]
	var img := _seed_layer()
	var g := float(step) / (GROWTH_STEPS - 1)
	var v: Array = SEED_VARIANTS[variant]
	var grown := stage != "sown"
	_paint_seed_soil(img, grown)
	match species:
		"Ipê-amarelo": _paint_ipe(img, grown, g, v)
		"Ingá": _paint_inga(img, grown, g, v)
		"Embaúba": _paint_embauba(img, grown, g, v)
		_: _paint_aroeira(img, grown, g, v)
	var texture := ImageTexture.create_from_image(img)
	_seedling_cache[key] = texture
	return texture

static func _seed_layer() -> Image:
	return Image.create_empty(SEEDLING_SIZE.x, SEEDLING_SIZE.y, false, Image.FORMAT_RGBA8)

## Ponto relativo ao pé, espelhado conforme a variante (a luz continua do alto-esquerda).
static func _sp(x: float, y: float, mirror: int) -> Vector2:
	return Vector2(SEEDLING_FOOT) + Vector2(x * mirror, y)

## Cova de terra fofa ao pé da muda (quase some quando a planta firma).
static func _paint_seed_soil(dst: Image, grown: bool) -> void:
	var layer := _seed_layer()
	var f := Vector2(SEEDLING_FOOT)
	_oval(layer, f + Vector2(0, 0.5), Vector2(4.5 if grown else 6.0, 1.8), DIRT[0] if grown else DIRT[1])
	if not grown:
		_box(layer, int(f.x) - 4, int(f.y) - 1, 3, 1, DIRT[2])
		_put(layer, int(f.x) + 3, int(f.y) + 1, DIRT[0])
	dst.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)

## Haste com luz à esquerda (fina ou com 2 px).
static func _seed_stem(layer: Image, a: Vector2, b: Vector2, wide: bool, tones: Array) -> void:
	_stroke(layer, a, b, 0.9 if wide else 0.5, tones[1])
	if wide:
		_stroke(layer, a + Vector2(-0.6, 0), b + Vector2(-0.6, 0), 0.35, tones[2])

## Folhinha elíptica com luz do alto-esquerda e nervura escura.
static func _seed_leaf(layer: Image, center: Vector2, radii: Vector2, tones: Array, vein := true) -> void:
	# Sombreado só dentro da própria folha (folhas vizinhas não se reiluminam).
	for y in range(floori(center.y - radii.y) - 1, ceili(center.y + radii.y) + 1):
		for x in range(floori(center.x - radii.x) - 1, ceili(center.x + radii.x) + 1):
			var n := Vector2((x + 0.5 - center.x) / radii.x, (y + 0.5 - center.y) / radii.y)
			if n.length_squared() > 1.0: continue
			var lit := -(n.x + n.y) * 0.7071
			_put(layer, x, y, tones[2] if lit > 0.32 else tones[0] if lit < -0.38 else tones[1])
	if vein and radii.x >= 2.5:
		_put(layer, roundi(center.x), roundi(center.y), tones[0])

## Ipê-amarelo: caule fino marrom e folhas compostas miúdas; floresce em copinha amarela.
static func _paint_ipe(dst: Image, grown: bool, g: float, v: Array) -> void:
	var m: int = v[1]
	var lean: int = v[2]
	var h: float = (13.0 + v[0]) if not grown else (13.0 + v[0] + g * 6.0)
	var stem := _seed_layer()
	var top := _sp(lean, -h, m)
	_seed_stem(stem, _sp(0, 0, m), top, grown, BARK)
	var petioles: Array = []
	var count := (2 if not grown else 3) + (1 if v[3] > 0 else 0)
	for i in count:
		var y := -h * (0.45 + 0.45 * float(i) / maxf(1.0, count - 1))
		var side := 1 if i % 2 == 0 else -1
		var base := _sp(lean * (i + 1.0) / (count + 1.0), y, m)
		var tip := _sp(side * (4.0 + (2.0 if grown else 0.0)), y - 2.0 - lean * side, m)
		_stroke(stem, base, tip, 0.4, BARK[1])
		petioles.append([base, tip])
	_stamp(dst, stem)
	# Folíolos: pares miúdos ao longo de cada pecíolo e um terminal.
	var leaves := _seed_layer()
	for pair: Array in petioles:
		var base: Vector2 = pair[0]
		var tip: Vector2 = pair[1]
		for k in [0.45, 0.8]:
			var p: Vector2 = base.lerp(tip, k)
			_seed_leaf(leaves, p + Vector2(0, -1.4), Vector2(1.4, 1.0), LEAF, false)
			_seed_leaf(leaves, p + Vector2(0, 1.2), Vector2(1.4, 1.0), LEAF, false)
		_seed_leaf(leaves, tip + (tip - base).normalized() * 1.5, Vector2(1.8, 1.2), LEAF, false)
	_seed_leaf(leaves, top + Vector2(0, -1.5), Vector2(1.6, 2.0), LEAF, false)
	_stamp(dst, leaves)
	if grown and g > 0.5:
		# Copinha de flores amarelas no alto.
		var crown := _seed_layer()
		var spread := 3.0 + g * 4.0
		for p in [Vector2(0, -2), Vector2(-spread, 0), Vector2(spread, 0.5), Vector2(-spread * 0.5, -3.5), Vector2(spread * 0.6, -3), Vector2(0, 1)]:
			_oval(crown, top + Vector2(p.x * m, p.y), Vector2(2.4, 2.0), IPE_FLOWER[1])
		_shade(crown, top + Vector2(0, -1.5), Vector2(spread + 2, 4.5), IPE_FLOWER[1], IPE_FLOWER[2], IPE_FLOWER[0], 0.3, -0.45)
		for p in [Vector2(-1, -2), Vector2(spread - 1, 0), Vector2(-spread + 1, 0)]:
			_put(crown, roundi(top.x + p.x * m), roundi(top.y + p.y), Color("a35a17"))
		_stamp(dst, crown)

## Ingá: folhas largas verde-escuras em pares; firmada, carrega vagens compridas.
static func _paint_inga(dst: Image, grown: bool, g: float, v: Array) -> void:
	var m: int = v[1]
	var lean: int = v[2]
	var h: float = (11.0 + v[0]) if not grown else (15.0 + v[0] + g * 5.0)
	var stem := _seed_layer()
	var top := _sp(lean * 0.5, -h, m)
	_seed_stem(stem, _sp(0, 0, m), top, grown, [BARK[0], Color("6a5a34"), Color("9a8a5a")])
	_stamp(dst, stem)
	var pairs := (2 if not grown else 3) + (1 if v[3] > 0 and grown else 0) - (1 if v[3] < 0 and grown else 0)
	var leaves := _seed_layer()
	var tips: Array = []
	for i in pairs:
		var y := -h * (0.38 + 0.62 * float(i) / maxf(1.0, pairs))
		var size := Vector2(4.6 - i * 0.5, 2.0) * (1.0 if not grown else 1.15)
		for side in [-1, 1]:
			var droop: float = 1.0 + (lean * side) * 0.6 - i * 0.3
			var c := _sp(side * (size.x + 0.5), y + droop, m)
			_seed_leaf(leaves, c, size, LEAF_DARK)
			tips.append(c + Vector2(side * m * size.x * 0.4, 1))
	_seed_leaf(leaves, top + Vector2(0, -1.6), Vector2(1.8, 2.4), LEAF_DARK)
	_stamp(dst, leaves)
	if grown and g > 0.3:
		# Vagens verdes compridas pendendo sob as folhas.
		var pods := _seed_layer()
		var length := 4.0 + g * 5.0
		var chosen := [tips[0], tips[1]]
		if tips.size() > 3: chosen.append(tips[3])
		for i in chosen.size():
			var start: Vector2 = chosen[i] + Vector2(0, 1.5)
			var end := start + Vector2((1 - i % 2 * 2) * 1.5, length - i)
			_stroke(pods, start, end, 0.9, POD[1])
			_stroke(pods, start + Vector2(-0.5, 0), end + Vector2(-0.5, -1), 0.3, POD[2])
			for k in [0.35, 0.7]:
				_put(pods, roundi(lerpf(start.x, end.x, k)) + 1, roundi(lerpf(start.y, end.y, k)), POD[0])
		_stamp(dst, pods)

## Embaúba: haste reta e clara com folhas palmadas grandes, verso prateado.
static func _paint_embauba(dst: Image, grown: bool, g: float, v: Array) -> void:
	var m: int = v[1]
	var lean: int = v[2]
	var h: float = (14.0 + v[0]) if not grown else (14.0 + v[0] + g * 4.0)
	var stem := _seed_layer()
	var top := _sp(0, -h, m)
	_seed_stem(stem, _sp(0, 0, m), top, true, PALE_STEM)
	for ring in range(-4, int(-h) + 2, -4):
		_put(stem, SEEDLING_FOOT.x, SEEDLING_FOOT.y + ring, PALE_STEM[0])
	_stamp(dst, stem)
	var crowns: Array = [[top, 1.0 if not grown else 1.15]]
	if grown:
		crowns.push_front([_sp(0, -h * 0.58, m), 0.85 + (0.1 if v[3] > 0 else 0.0)])
	for crown: Array in crowns:
		_paint_palmate(dst, crown[0], crown[1], m, lean, v[3])

## Folha palmada: lobos irradiando do pecíolo; os lobos laterais caem e mostram o verso prateado.
static func _paint_palmate(dst: Image, center: Vector2, scale: float, m: int, lean: int, extra: int) -> void:
	var under := _seed_layer()
	var over := _seed_layer()
	var lobes := 7 + (1 if extra > 0 else 0)
	for i in lobes:
		var a := PI + 0.1 + (PI - 0.2) * float(i) / (lobes - 1) + lean * 0.12
		var dir := Vector2(cos(a) * m, sin(a) * 0.75)
		var length := (7.5 - absf(float(i) - (lobes - 1) * 0.5) * 0.55) * scale
		_stroke(over, center + dir * 1.0, center + dir * length, 0.8 * scale, LEAF[1])
		_oval(over, center + dir * (length - 1.2 * scale), Vector2(1.2, 1.0) * scale, LEAF[1])
		if i == 0 or i == lobes - 1:
			var droop: Vector2 = center + Vector2(dir.x * length * 0.9, 2.5 * scale)
			_stroke(under, center + Vector2(dir.x, 1), droop, 1.0 * scale, SILVER[1])
			_stroke(under, center + Vector2(dir.x, 0.6), droop + Vector2(0, -0.6), 0.3, SILVER[2])
	_stamp(dst, under)
	_shade(over, center + Vector2(0, -2), Vector2(6, 4) * scale, LEAF[1], LEAF[2], LEAF[0], 0.3, -0.5)
	for i in range(1, lobes - 1, 2):
		var a := PI + 0.1 + (PI - 0.2) * float(i) / (lobes - 1) + lean * 0.12
		_stroke(over, center, center + Vector2(cos(a) * m, sin(a) * 0.75) * 3.5 * scale, 0.3, LEAF[0])
	_box(over, roundi(center.x) - 1, roundi(center.y), 2, 1, SILVER[0])
	_stamp(dst, over)

## Aroeira: folhagem miúda e densa; firmada, cachinhos de frutinhas vermelhas.
static func _paint_aroeira(dst: Image, grown: bool, g: float, v: Array) -> void:
	var m: int = v[1]
	var lean: int = v[2]
	var h: float = (10.0 + v[0]) if not grown else (12.0 + v[0] + g * 4.0)
	var radius := Vector2(5.0, 4.5) if not grown else Vector2(7.5 + g * 2.0, 6.0 + g * 1.5)
	var stem := _seed_layer()
	var center := _sp(lean, -h, m)
	_seed_stem(stem, _sp(0, 0, m), center + Vector2(0, radius.y * 0.5), grown, [Color("4a2a20"), Color("7a4332"), Color("a8664c")])
	_stamp(dst, stem)
	var bush := _seed_layer()
	var lobes := [Vector2(0, 0), Vector2(-0.55, 0.25), Vector2(0.55, 0.3), Vector2(-0.2, -0.45), Vector2(0.3, -0.35)]
	if v[3] > 0: lobes.append(Vector2(0.75, -0.1))
	if v[3] < 0: lobes.pop_back()
	for p: Vector2 in lobes:
		_oval(bush, center + Vector2(p.x * radius.x * m, p.y * radius.y), radius * 0.62, LEAF_DARK[1])
	_shade(bush, center, radius, LEAF_DARK[1], LEAF_DARK[2], LEAF_DARK[0], 0.25, -0.35)
	# Folhinhas miúdas: salpicado determinístico de claros e escuros.
	var area := bush.get_used_rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if bush.get_pixel(x, y).a < 0.5: continue
			var n := posmod(x * 7 + y * 13 + m * 5, 11)
			if n == 0: bush.set_pixel(x, y, LEAF[2] if y < center.y else LEAF_DARK[2])
			elif n == 5: bush.set_pixel(x, y, LEAF_DARK[0])
	for p in [Vector2(-1.0, 0.1), Vector2(1.05, 0.2), Vector2(0.2, -1.0)]:
		_put(bush, roundi(center.x + p.x * radius.x * m), roundi(center.y + p.y * radius.y), LEAF_DARK[2])
	_stamp(dst, bush)
	if grown and g > 0.5:
		var berries := _seed_layer()
		var spots := [Vector2(-0.45, 0.05), Vector2(0.4, -0.25), Vector2(0.1, 0.45)]
		if g > 0.9: spots.append(Vector2(-0.1, -0.55))
		for s: Vector2 in spots:
			var c := center + Vector2(s.x * radius.x * m, s.y * radius.y)
			for o in [Vector2(0, 0), Vector2(1, 1), Vector2(-1, 1), Vector2(0, 2)]:
				_put(berries, roundi(c.x + o.x), roundi(c.y + o.y), BERRY[1])
			_put(berries, roundi(c.x), roundi(c.y), BERRY[2])
			_put(berries, roundi(c.x), roundi(c.y) + 2, BERRY[0])
		_stamp(dst, berries)

# --- Ruínas da ponte antiga (vila, WaterOverlay) ---------------------------------
const RUIN_STONE := Color("857a68")
const RUIN_STONE_LIGHT := Color("b3a88f")
const RUIN_STONE_DARK := Color("5d5446")
const RUIN_CRACK := Color("3b342b")
const RUIN_WOOD := Color("856343")
const RUIN_WOOD_LIGHT := Color("a87e4e")
const RUIN_WOOD_DARK := Color("5a4330")
const RUIN_WOOD_END := Color("c09a66")
const RUIN_ROPE := Color("c9b07a")
const RUIN_MOSS := Color("5e8f48")
const RUIN_MOSS_LIGHT := Color("7fb062")
const RUIN_FOAM := Color(0.9, 0.96, 0.94, 0.85)

## Bloco de pedra com fiadas, juntas e borda clara: base das ruínas.
static func _stone_block(canvas: CanvasItem, rect: Rect2, courses: int = 2) -> void:
	canvas.draw_rect(rect, RUIN_STONE)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), RUIN_STONE_LIGHT)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 2), Vector2(rect.size.x, 2)), RUIN_STONE_DARK)
	canvas.draw_rect(Rect2(rect.end.x - 2, rect.position.y + 2, 2, rect.size.y - 2), RUIN_STONE_DARK)
	courses = maxi(courses, 1)
	var step := rect.size.y / float(courses)
	for i in courses:
		var y := rect.position.y + step * i
		if i > 0:
			canvas.draw_rect(Rect2(rect.position.x, y, rect.size.x, 1), RUIN_STONE_DARK)
		var joint := rect.position.x + roundf(rect.size.x * (0.35 if i % 2 == 0 else 0.65))
		canvas.draw_rect(Rect2(joint, y + 1, 1, step - 1), RUIN_STONE_DARK)

## Musgo em tufos sobre a pedra.
static func _moss(canvas: CanvasItem, point: Vector2, width: float) -> void:
	canvas.draw_rect(Rect2(point, Vector2(width, 3)), RUIN_MOSS)
	canvas.draw_rect(Rect2(point + Vector2(1, -1), Vector2(maxf(roundf(width * 0.5), 2), 2)), RUIN_MOSS_LIGHT)
	canvas.draw_rect(Rect2(point + Vector2(width - 2, 3), Vector2(2, 3)), RUIN_MOSS)

## Pilar norte da cabeceira oeste: base de pedra rachada, poste partido e corda
## arrebentada. `foot` é o pé do pilar (centro da base).
static func draw_bridge_head_pillar(canvas: CanvasItem, foot: Vector2, built: bool) -> void:
	var f := foot.round()
	canvas.draw_rect(Rect2(f + Vector2(-12, -2), Vector2(26, 5)), Color(0.12, 0.16, 0.1, 0.3))
	_stone_block(canvas, Rect2(f + Vector2(-10, -14), Vector2(20, 14)))
	# Rachadura em zigue-zague descendo pela pedra.
	for segment in [[Vector2(-1, -14), Vector2(2, -10)], [Vector2(2, -10), Vector2(-1, -6)], [Vector2(-1, -6), Vector2(1, -1)]]:
		canvas.draw_line(f + segment[0], f + segment[1], RUIN_CRACK, 1)
	_moss(canvas, f + Vector2(-10, -15), 7)
	# Poste de madeira: lascado no alto antes da obra; com a ponte nova, aparado e com corda nova.
	canvas.draw_rect(Rect2(f + Vector2(-4, -30), Vector2(7, 16)), RUIN_WOOD)
	canvas.draw_rect(Rect2(f + Vector2(-3, -29), Vector2(2, 14)), RUIN_WOOD_LIGHT)
	canvas.draw_rect(Rect2(f + Vector2(2, -29), Vector2(1, 14)), RUIN_WOOD_DARK)
	if built:
		canvas.draw_rect(Rect2(f + Vector2(-5, -32), Vector2(9, 3)), RUIN_WOOD_DARK)
		canvas.draw_rect(Rect2(f + Vector2(-4, -24), Vector2(7, 2)), RUIN_ROPE)
		canvas.draw_line(f + Vector2(3, -23), f + Vector2(12, -17), RUIN_ROPE, 1)
		return
	canvas.draw_colored_polygon(PackedVector2Array([f + Vector2(-4, -30), f + Vector2(-2, -35), f + Vector2(0, -31), f + Vector2(1, -37), f + Vector2(3, -30)]), RUIN_WOOD_LIGHT)
	canvas.draw_rect(Rect2(f + Vector2(-4, -24), Vector2(7, 2)), RUIN_ROPE)
	# Corda partida pendendo para o rio, com a ponta desfiada.
	canvas.draw_line(f + Vector2(3, -23), f + Vector2(9, -19), RUIN_ROPE, 1)
	canvas.draw_line(f + Vector2(9, -19), f + Vector2(11, -9), RUIN_ROPE, 1)
	for tip in [Vector2(10, -6), Vector2(12, -6), Vector2(11, -5)]:
		canvas.draw_line(f + Vector2(11, -9), f + tip, Color("e2cf9c"), 1)

## Pé sul da cabeceira: só sobrou um toco de pedra e pedras caídas.
static func draw_bridge_head_rubble(canvas: CanvasItem, foot: Vector2) -> void:
	var f := foot.round()
	canvas.draw_rect(Rect2(f + Vector2(-11, -1), Vector2(24, 4)), Color(0.12, 0.16, 0.1, 0.28))
	_stone_block(canvas, Rect2(f + Vector2(-9, -8), Vector2(16, 8)), 1)
	canvas.draw_line(f + Vector2(-3, -8), f + Vector2(-1, -2), RUIN_CRACK, 1)
	canvas.draw_rect(Rect2(f + Vector2(-3, -12), Vector2(5, 4)), RUIN_WOOD_DARK)
	canvas.draw_rect(Rect2(f + Vector2(-2, -14), Vector2(2, 3)), RUIN_WOOD)
	for stone in [[Vector2(10, -2), 3.0], [Vector2(-13, 1), 2.0], [Vector2(5, 3), 2.0]]:
		draw_bank_rock(canvas, f + stone[0], stone[1])
	_moss(canvas, f + Vector2(-9, -9), 5)

## Mureta de pedra onde o tabuleiro antigo se apoiava (margem oeste). Sem a
## ponte nova, tocos e tábuas soltas pendem dela para a água; depois o
## tabuleiro novo assenta sobre ela e a cobre (não é desenhada: as frestas
## entre as tábuas mostram só a água).
static func draw_bridge_head_ledge(canvas: CanvasItem, ledge: Rect2, built: bool) -> void:
	if built:
		return
	canvas.draw_rect(Rect2(ledge.position + Vector2(2, 2), ledge.size), Color(0.08, 0.14, 0.16, 0.35))
	_stone_block(canvas, ledge, int(ledge.size.y / 8))
	_moss(canvas, ledge.position + Vector2(1, 18), 5)
	_moss(canvas, ledge.position + Vector2(3, 44), 4)
	var edge := ledge.position + Vector2(ledge.size.x, 0)
	# Tocos de tábuas presos à mureta, partidos em comprimentos diferentes.
	for stub in [[4.0, 11.0], [14.0, 6.0], [38.0, 9.0], [50.0, 4.0]]:
		var y: float = edge.y + stub[0]
		canvas.draw_rect(Rect2(edge.x - 2, y, stub[1], 6), RUIN_WOOD_LIGHT)
		canvas.draw_rect(Rect2(edge.x - 2, y + 4, stub[1], 2), RUIN_WOOD_DARK)
		canvas.draw_rect(Rect2(edge.x - 2 + stub[1], y + 1, 2, 3), RUIN_WOOD_END)
	# Tábuas soltas penduradas pela corda, inclinadas e mergulhando na correnteza.
	var hang := edge + Vector2(4, 22)
	canvas.draw_colored_polygon(PackedVector2Array([hang, hang + Vector2(5, -2), hang + Vector2(17, 9), hang + Vector2(12, 12)]), RUIN_WOOD)
	canvas.draw_line(hang + Vector2(2, 0), hang + Vector2(13, 9), RUIN_WOOD_LIGHT, 1)
	canvas.draw_colored_polygon(PackedVector2Array([hang + Vector2(1, 12), hang + Vector2(6, 10), hang + Vector2(14, 22), hang + Vector2(9, 24)]), RUIN_WOOD_DARK)
	canvas.draw_rect(Rect2(hang + Vector2(9, 23), Vector2(7, 2)), RUIN_FOAM)
	canvas.draw_rect(Rect2(hang + Vector2(14, 11), Vector2(5, 2)), RUIN_FOAM)
	canvas.draw_line(edge + Vector2(-1, 18), hang + Vector2(2, 0), RUIN_ROPE, 1)
	canvas.draw_line(hang + Vector2(2, 0), hang + Vector2(3, 11), RUIN_ROPE, 1)

## Apoio antigo no meio do rio: pilar de pedra com musgo, viga de tronco no
## alto (quebrada antes da obra) e espuma da correnteza no pé. Com a ponte
## nova, o tabuleiro cobre o topo e o pilar vira a base da pilastra oeste.
static func draw_old_support(canvas: CanvasItem, pillar: Rect2, built: bool) -> void:
	var p := Rect2(pillar.position.round(), pillar.size.round())
	var base_y := p.end.y
	# Sombra na água e ondinhas em volta do pé.
	canvas.draw_rect(Rect2(p.position.x - 4, base_y - 4, p.size.x + 8, 7), Color(0.07, 0.17, 0.2, 0.35))
	canvas.draw_rect(Rect2(p.position.x - 2, base_y + 3, p.size.x + 4, 2), Color(0.07, 0.17, 0.2, 0.2))
	if built:
		# Só aparece o trecho abaixo do tabuleiro (passe o pilar já recortado):
		# pedra antiga com lodo e um calço novo de madeira sob a borda da ponte.
		_stone_block(canvas, p, int(p.size.y / 8))
		canvas.draw_rect(Rect2(p.position.x, base_y - 14, p.size.x, 3), Color("4f7a3f"))
		canvas.draw_rect(Rect2(p.position.x + 2, base_y - 16, 5, 2), RUIN_MOSS_LIGHT)
		canvas.draw_rect(Rect2(p.position.x + 14, base_y - 16, 4, 2), RUIN_MOSS_LIGHT)
		canvas.draw_rect(Rect2(p.position + Vector2(-2, 0), Vector2(p.size.x + 4, 4)), RUIN_WOOD_LIGHT)
		canvas.draw_rect(Rect2(p.position + Vector2(-2, 3), Vector2(p.size.x + 4, 1)), RUIN_WOOD_DARK)
		for foam in [Rect2(-6, -3, 5, 2), Rect2(p.size.x + 1, -3, 5, 2), Rect2(3, 1, 6, 2)]:
			canvas.draw_rect(Rect2(Vector2(p.position.x, base_y) + foam.position, foam.size), RUIN_FOAM)
		return
	_stone_block(canvas, Rect2(p.position + Vector2(0, 8), p.size - Vector2(0, 8)), int((p.size.y - 8) / 8))
	# Pedras maiores e salientes no pé, como um enrocamento.
	for stone in [Rect2(-4, -9, 8, 8), Rect2(p.size.x - 5, -11, 9, 9), Rect2(6, -5, 7, 5)]:
		var rect := Rect2(Vector2(p.position.x, base_y) + stone.position, stone.size)
		canvas.draw_rect(rect, RUIN_STONE_DARK)
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x - 1, 2)), RUIN_STONE)
	# Faixa de musgo e lodo na linha d'água.
	canvas.draw_rect(Rect2(p.position.x, base_y - 14, p.size.x, 3), Color("4f7a3f"))
	for x in [1.0, 8.0, 16.0]:
		if x < p.size.x - 3:
			canvas.draw_rect(Rect2(p.position.x + x, base_y - 16, 4, 2), RUIN_MOSS_LIGHT)
			canvas.draw_rect(Rect2(p.position.x + x + 1, base_y - 11, 2, 3), RUIN_MOSS)
	_moss(canvas, p.position + Vector2(2, 10), 8)
	# Espuma da correnteza batendo nos lados e na frente do pilar.
	for foam in [Rect2(-7, -3, 5, 2), Rect2(-5, 0, 3, 2), Rect2(p.size.x + 2, -4, 5, 2), Rect2(p.size.x + 1, 0, 4, 2), Rect2(2, 1, 6, 2), Rect2(p.size.x - 9, 2, 5, 2)]:
		canvas.draw_rect(Rect2(Vector2(p.position.x, base_y) + foam.position, foam.size), RUIN_FOAM)
	# Viga de tronco atravessada no topo.
	var top := p.position
	canvas.draw_rect(Rect2(top + Vector2(-5, 2), Vector2(p.size.x + 10, 7)), RUIN_WOOD_DARK)
	canvas.draw_rect(Rect2(top + Vector2(-5, 2), Vector2(p.size.x + 10, 3)), RUIN_WOOD)
	for end_x in [-6.0, p.size.x + 4.0]:
		canvas.draw_rect(Rect2(top + Vector2(end_x, 2), Vector2(3, 7)), RUIN_WOOD_END)
		canvas.draw_rect(Rect2(top + Vector2(end_x + 1, 4), Vector2(1, 2)), RUIN_WOOD_DARK)
	canvas.draw_rect(Rect2(top + Vector2(4, 2), Vector2(2, 7)), RUIN_ROPE)
	canvas.draw_rect(Rect2(top + Vector2(p.size.x - 8, 2), Vector2(2, 7)), RUIN_ROPE)
	# Vigas quebradas: uma inclinada rumo à margem oeste, outra lascada para cima.
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-2, 3), top + Vector2(2, 0), top + Vector2(-16, -12), top + Vector2(-19, -9)]), RUIN_WOOD)
	canvas.draw_line(top + Vector2(0, 1), top + Vector2(-16, -10), RUIN_WOOD_LIGHT, 1)
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-19, -9), top + Vector2(-16, -12), top + Vector2(-17, -16), top + Vector2(-19, -12), top + Vector2(-22, -13)]), RUIN_WOOD_END)
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(p.size.x - 6, 2), top + Vector2(p.size.x - 1, 2), top + Vector2(p.size.x + 3, -12), top + Vector2(p.size.x, -9), top + Vector2(p.size.x - 3, -14)]), RUIN_WOOD_DARK)
	canvas.draw_rect(Rect2(top + Vector2(p.size.x - 3, -6), Vector2(2, 6)), RUIN_WOOD)

## Toco do apoio da margem leste: poste partido sobre uma base baixa de pedra.
static func draw_bridge_east_stub(canvas: CanvasItem, foot: Vector2) -> void:
	var f := foot.round()
	canvas.draw_rect(Rect2(f + Vector2(-9, -1), Vector2(20, 4)), Color(0.12, 0.16, 0.1, 0.28))
	_stone_block(canvas, Rect2(f + Vector2(-8, -9), Vector2(16, 9)), 1)
	canvas.draw_rect(Rect2(f + Vector2(-3, -18), Vector2(6, 9)), RUIN_WOOD)
	canvas.draw_rect(Rect2(f + Vector2(-2, -17), Vector2(2, 8)), RUIN_WOOD_LIGHT)
	canvas.draw_colored_polygon(PackedVector2Array([f + Vector2(-3, -18), f + Vector2(-1, -22), f + Vector2(1, -19), f + Vector2(3, -21), f + Vector2(3, -18)]), RUIN_WOOD_LIGHT)
	_moss(canvas, f + Vector2(2, -10), 5)

# --- Itens das animações de interação (FieldAction) ----------------------------------
# Desenhados em vetor, pequenos (escala do sprite 32×48) e sem mexer no transform do canvas.
const BOOM := [Color("e2b84a"), Color("f4dc86"), Color("8a6a2a")]
const VALVE_RED := [Color("7a3a2a"), Color("b0583f"), Color("e08a6a")]

## Elipse achatada (vista de cima) como polilinha, sem draw_set_transform.
static func draw_flat_ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, squash := 0.42, width := 1.0) -> void:
	var points := PackedVector2Array()
	for i in range(19):
		var a := float(i) / 18.0 * TAU
		points.append(center + Vector2(cos(a) * radius, sin(a) * radius * squash))
	canvas.draw_polyline(points, color, width)

## Ondinha que abre na água (t de 0 a 1) e some.
static func draw_ripple(canvas: CanvasItem, center: Vector2, t: float, size := 10.0) -> void:
	if t <= 0.0 or t >= 1.0:
		return
	draw_flat_ring(canvas, center, 2.0 + t * size, Color("e7f8f7") * Color(1, 1, 1, 0.9 * (1.0 - t)))
	if t > 0.25:
		draw_flat_ring(canvas, center, 1.0 + (t - 0.25) * size * 0.8, Color("bfe4ea") * Color(1, 1, 1, 0.7 * (1.0 - t)))

## Rolo de mangueira nas mãos: cresce com `amount` e gira com `angle`.
static func draw_hose_reel(canvas: CanvasItem, center: Vector2, amount: float, angle: float, fade := 1.0) -> void:
	var a := Color(1, 1, 1, fade)
	var r := lerpf(2.5, 6.0, clampf(amount, 0.0, 1.0))
	canvas.draw_circle(center, r + 1.0, OUTLINE * a)
	canvas.draw_circle(center, r, HOSE[1] * a)
	if r > 3.5:
		canvas.draw_arc(center, r * 0.6, 0, TAU, 12, HOSE[2] * a, 1.0)
	var spoke := Vector2.from_angle(angle)
	canvas.draw_line(center + spoke * 1.2, center + spoke * r, HOSE[4] * a, 1.0)
	canvas.draw_line(center - spoke * 1.2, center - spoke * r, HOSE[3] * a, 1.0)
	canvas.draw_circle(center, 1.1, HOSE_GAP * a)

## Trecho solto de mangueira entre dois pontos, com barriga para baixo.
static func draw_loose_hose(canvas: CanvasItem, from: Vector2, to: Vector2, sag: float, fade := 1.0) -> void:
	var points := PackedVector2Array()
	for i in range(9):
		var t := float(i) / 8.0
		points.append(from.lerp(to, t) + Vector2(0, sin(t * PI) * sag))
	canvas.draw_polyline(points, OUTLINE * Color(1, 1, 1, fade), 3.0)
	canvas.draw_polyline(points, HOSE[2] * Color(1, 1, 1, fade), 1.4)

## Saco de lixo pequeno (empurrado para o lado ao separar os resíduos).
static func draw_small_bag(canvas: CanvasItem, foot: Vector2, fade := 1.0) -> void:
	var a := Color(1, 1, 1, fade)
	canvas.draw_circle(foot + Vector2(0, -4), 5.0, OUTLINE * a)
	canvas.draw_circle(foot + Vector2(0, -4), 4.0, BAG[1] * a)
	canvas.draw_circle(foot + Vector2(-1.5, -5.5), 1.6, BAG[2] * a)
	canvas.draw_rect(Rect2(foot + Vector2(-1, -10), Vector2(2, 2)), Color("d8b44a") * a)

## Barreira flutuante estendida de `from` a `to` (boias amarelas como as do córrego).
static func draw_float_boom(canvas: CanvasItem, from: Vector2, to: Vector2, bob := 0.0, fade := 1.0) -> void:
	var a := Color(1, 1, 1, fade)
	canvas.draw_line(from, to, OUTLINE * a, 6.0)
	canvas.draw_line(from, to, BOOM[0] * a, 4.0)
	var count := maxi(1, int(from.distance_to(to) / 6.0))
	for i in range(count + 1):
		var p := from.lerp(to, float(i) / count) + Vector2(0, sin(bob + i * 1.3) * 0.6)
		canvas.draw_rect(Rect2((p - Vector2(1.5, 1.5)).round(), Vector2(3, 3)), BOOM[1] * a)

## Barreira enrolada em feixe, amarrada com corda (como é carregada).
static func draw_boom_bundle(canvas: CanvasItem, center: Vector2) -> void:
	for i in range(3):
		var c := center + Vector2(0, (i - 1) * 3)
		canvas.draw_rect(Rect2(c + Vector2(-6, -2), Vector2(12, 4)), OUTLINE)
		canvas.draw_rect(Rect2(c + Vector2(-5, -1), Vector2(10, 2)), BOOM[0])
		canvas.draw_rect(Rect2(c + Vector2(-2, -1), Vector2(2, 2)), BOOM[1])
	canvas.draw_line(center + Vector2(2, -5), center + Vector2(2, 5), BOOM[2], 1.0)

## Volante do registro: aro vermelho, três raios girando em `angle` e haste até `stem`.
static func draw_valve_wheel(canvas: CanvasItem, center: Vector2, radius: float, angle: float, stem := Vector2.INF) -> void:
	if stem != Vector2.INF:
		canvas.draw_line(center, stem, OUTLINE, 4.0)
		canvas.draw_line(center, stem, Color("6f6c64"), 2.0)
	canvas.draw_arc(center, radius, 0, TAU, 18, OUTLINE, 3.5)
	canvas.draw_arc(center, radius, 0, TAU, 18, VALVE_RED[1], 2.0)
	for k in range(3):
		canvas.draw_line(center, center + Vector2.from_angle(angle + k * TAU / 3.0) * (radius - 1.0), VALVE_RED[0], 1.5)
	canvas.draw_circle(center + Vector2.from_angle(angle) * radius, 1.4, VALVE_RED[2])
	canvas.draw_circle(center, 1.5, Color("e8dcae"))

## Serrote preso à mão (cabo na origem, lâmina para +x).
static func draw_saw(canvas: CanvasItem) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1, -3), Vector2(16, -1), Vector2(16, 2), Vector2(1, 3)]), Color("263d42"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(2, -2), Vector2(15, 0), Vector2(15, 1), Vector2(2, 2)]), Color("bdcfce"))
	for x in range(4, 15, 3):
		canvas.draw_rect(Rect2(x, 1, 1, 1), Color("263d42"))
	canvas.draw_rect(Rect2(-3, -3, 5, 6), Color("263d42"))
	canvas.draw_rect(Rect2(-2, -2, 3, 4), Color("bb8957"))

## Chave de boca presa à mão (cabo na origem, boca para +x).
static func draw_wrench(canvas: CanvasItem) -> void:
	canvas.draw_line(Vector2(0, 0), Vector2(9, 0), Color("263d42"), 4.0)
	canvas.draw_line(Vector2(0, 0), Vector2(9, 0), Color("bdcfce"), 2.0)
	canvas.draw_rect(Rect2(8, -3, 4, 6), Color("263d42"))
	canvas.draw_rect(Rect2(9, -2, 2, 4), Color("bdcfce"))
	canvas.draw_rect(Rect2(11, -1, 1, 2), Color("263d42"))

## Refil do filtro da cisterna: limpo (branco) ou sujo (marrom com manchas).
static func draw_filter_cartridge(canvas: CanvasItem, center: Vector2, dirty: bool) -> void:
	var body := Color("7b6a4c") if dirty else Color("e9efe9")
	canvas.draw_rect(Rect2(center + Vector2(-4, -5), Vector2(8, 10)), OUTLINE)
	canvas.draw_rect(Rect2(center + Vector2(-3, -4), Vector2(6, 8)), body)
	canvas.draw_rect(Rect2(center + Vector2(-3, -4), Vector2(6, 1)), Color("8f9a96"))
	canvas.draw_rect(Rect2(center + Vector2(-3, 3), Vector2(6, 1)), Color("8f9a96"))
	if dirty:
		canvas.draw_rect(Rect2(center + Vector2(-2, -2), Vector2(2, 2)), Color("4b3d28"))
		canvas.draw_rect(Rect2(center + Vector2(1, 0), Vector2(1, 2)), Color("4b3d28"))
	else:
		canvas.draw_rect(Rect2(center + Vector2(-2, -3), Vector2(1, 6)), Color("ffffff"))

## Tampa redonda da caixa do filtro: `open` 0 fechada (deitada), 1 erguida.
static func draw_lid(canvas: CanvasItem, hinge: Vector2, open: float) -> void:
	var h := lerpf(3.0, 9.0, clampf(open, 0.0, 1.0))
	canvas.draw_rect(Rect2(hinge + Vector2(-7, -h - 1), Vector2(14, h + 2)), OUTLINE)
	canvas.draw_rect(Rect2(hinge + Vector2(-6, -h), Vector2(12, h)), Color("8a9396"))
	canvas.draw_rect(Rect2(hinge + Vector2(-6, -h), Vector2(12, 1)), Color("c3cbcc"))
	canvas.draw_rect(Rect2(hinge + Vector2(-2, -h * 0.5 - 1), Vector2(4, 2)), Color("4a4842"))

## Frasco de coleta com tampa azul; `fill` de 0 a 1 com a cor da água.
static func draw_flask(canvas: CanvasItem, base: Vector2, fill: float, water: Color) -> void:
	canvas.draw_rect(Rect2(base + Vector2(-3, -10), Vector2(6, 10)), OUTLINE)
	canvas.draw_rect(Rect2(base + Vector2(-2, -9), Vector2(4, 8)), Color(0.86, 0.95, 0.97, 0.95))
	var level := roundi(8.0 * clampf(fill, 0.0, 1.0))
	if level > 0:
		canvas.draw_rect(Rect2(base + Vector2(-2, -1 - level), Vector2(4, level)), water)
	canvas.draw_rect(Rect2(base + Vector2(-1, -8), Vector2(1, 5)), Color(1, 1, 1, 0.7))
	canvas.draw_rect(Rect2(base + Vector2(-3, -12), Vector2(6, 2)), Color("3c6ea4"))

# --- Cano de drenagem da oficina (Capítulo 2) ---------------------------------------------
## Paleta do cano de concreto/ferro velho: contorno, luz, meio, sombra, fundo.
const PIPE := [Color("1f1d1a"), Color("aeaa9d"), Color("7f7b70"), Color("5d5a52"), Color("43413b")]
const PIPE_RUST := [Color("6e3a20"), Color("a4582f"), Color("d0864a")]
const PIPE_SLIME := [Color("2f4227"), Color("4f6b35"), Color("7c9446")]
## Volante do registro relativo ao ponto do cano: onde as mãos do personagem fecham
## na animação "valve" olhando para a direita (pé em ponto - REACH.valve = (-14, 0);
## mãos de turn_0/turn_1 em (7, -20)/(7, -14), centro do volante 2 px à frente).
const PIPE_WHEEL := Vector2(-5, -17)
## Boca do cano (de onde sai a descarga), relativa ao ponto do cano.
const PIPE_MOUTH := Vector2(36, -4)
## Descarga: quadros por segundo, quadros por ciclo (o pingo do registro fechado cai
## uma vez por ciclo) e altura da queda da boca até a água.
const PIPE_FPS := 8.0
const PIPE_CYCLE := 16
const PIPE_FALL := 12.0

## Cano de drenagem saindo do barranco sobre a água, com a caixa do registro.
## `point` é o ponto de interação do cano; `closed` gira o volante e troca o indicador.
## Devolve o centro do volante desenhado.
static func draw_drain_pipe(canvas: CanvasItem, point: Vector2, closed: bool) -> Vector2:
	var p := point.round()
	var ol: Color = PIPE[0]
	# Sombra de contato do trecho exposto.
	canvas.draw_rect(Rect2(p + Vector2(-44, 2), Vector2(70, 3)), Color(0.08, 0.07, 0.05, 0.38))
	canvas.draw_rect(Rect2(p + Vector2(-40, 5), Vector2(58, 1)), Color(0.08, 0.07, 0.05, 0.18))
	# Plaquinha "REGISTRO" num poste atrás do cano (o pé some atrás dele).
	_draw_pipe_sign(canvas, p, closed)
	# Corpo do cano: cilindro com luz em cima, sombra embaixo e contorno escuro.
	var body := Rect2(p + Vector2(-40, -10), Vector2(68, 12))
	canvas.draw_rect(body.grow(1), ol)
	canvas.draw_rect(body, PIPE[2])
	canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 2)), PIPE[1])
	canvas.draw_rect(Rect2(body.position + Vector2(0, 2), Vector2(body.size.x, 1)), PIPE[1].lerp(PIPE[2], 0.5))
	canvas.draw_rect(Rect2(body.position + Vector2(0, 8), Vector2(body.size.x, 2)), PIPE[3])
	canvas.draw_rect(Rect2(body.position + Vector2(0, 10), Vector2(body.size.x, 2)), PIPE[4])
	# Riscos de desgaste do concreto.
	for x in [-35, -19, -9, 7, 19]:
		canvas.draw_rect(Rect2(p + Vector2(x, -6 + posmod(x, 3)), Vector2(3, 1)), PIPE[3])
	# Juntas (anéis) a intervalos.
	for x in [-28, 12]:
		var ring := Rect2(p + Vector2(x, -11), Vector2(4, 14))
		canvas.draw_rect(ring.grow(1), ol)
		canvas.draw_rect(ring, PIPE[2])
		canvas.draw_rect(Rect2(ring.position, Vector2(4, 2)), PIPE[1])
		canvas.draw_rect(Rect2(ring.position, Vector2(1, 12)), PIPE[1].lerp(PIPE[2], 0.4))
		canvas.draw_rect(Rect2(ring.position + Vector2(3, 0), Vector2(1, 14)), PIPE[4])
		canvas.draw_rect(Rect2(ring.position + Vector2(0, 11), Vector2(4, 3)), PIPE[4])
		canvas.draw_rect(Rect2(ring.position + Vector2(1, 4), Vector2(2, 2)), PIPE_RUST[1])
	# Ferrugem escorrendo das juntas e manchas no corpo.
	for spot: Rect2 in [Rect2(-34, -7, 3, 2), Rect2(-22, -3, 4, 2), Rect2(-24, -1, 1, 3), Rect2(16, -8, 3, 2), Rect2(17, -6, 1, 4), Rect2(6, -2, 3, 2)]:
		canvas.draw_rect(Rect2(p + spot.position, spot.size), PIPE_RUST[1])
	for spot: Rect2 in [Rect2(-33, -7, 1, 1), Rect2(16, -8, 1, 1), Rect2(-21, -3, 1, 1)]:
		canvas.draw_rect(Rect2(p + spot.position, spot.size), PIPE_RUST[2])
	# Lodo verde na metade de baixo, mais grosso perto da água, com pingos.
	for spot: Rect2 in [Rect2(14, -1, 12, 3), Rect2(20, -3, 6, 2), Rect2(-6, 0, 5, 2)]:
		canvas.draw_rect(Rect2(p + spot.position, spot.size), PIPE_SLIME[1])
	for spot: Rect2 in [Rect2(16, 2, 1, 2), Rect2(22, 2, 1, 3), Rect2(25, 2, 1, 2), Rect2(14, 0, 3, 1)]:
		canvas.draw_rect(Rect2(p + spot.position, spot.size), PIPE_SLIME[0])
	canvas.draw_rect(Rect2(p + Vector2(21, -3), Vector2(2, 1)), PIPE_SLIME[2])
	# Barranco recortado sob a boca: torrão de terra com raízes penduradas.
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(10, 3), p + Vector2(28, 3), p + Vector2(31, 6), p + Vector2(24, 8), p + Vector2(14, 7)]), DIRT[0])
	canvas.draw_rect(Rect2(p + Vector2(12, 3), Vector2(14, 1)), DIRT[1])
	for root: Array in [[Vector2(15, 6), 4], [Vector2(20, 7), 3], [Vector2(26, 6), 5]]:
		canvas.draw_rect(Rect2(p + root[0], Vector2(1, root[1])), Color("3e2a18"))
	# Boca com aro saliente e o interior escuro (lodo e ferrugem no lábio).
	var flange := Rect2(p + Vector2(26, -13), Vector2(7, 18))
	canvas.draw_rect(flange.grow(1), ol)
	canvas.draw_rect(flange, PIPE[2])
	canvas.draw_rect(Rect2(flange.position, Vector2(7, 2)), PIPE[1])
	canvas.draw_rect(Rect2(flange.position, Vector2(1, 16)), PIPE[1].lerp(PIPE[2], 0.4))
	canvas.draw_rect(Rect2(flange.position + Vector2(0, 14), Vector2(7, 4)), PIPE[4])
	for bolt in [Vector2(29, -11), Vector2(29, 2)]:
		canvas.draw_rect(Rect2(p + bolt, Vector2(2, 1)), ol)
	canvas.draw_rect(Rect2(p + Vector2(31, -2), Vector2(2, 4)), PIPE_RUST[0])
	var mouth := Rect2(p + Vector2(33, -11), Vector2(4, 14))
	canvas.draw_rect(mouth.grow(1), ol)
	canvas.draw_rect(mouth, Color("16130f"))
	canvas.draw_rect(Rect2(mouth.position, Vector2(1, 14)), PIPE[3])
	canvas.draw_rect(Rect2(mouth.position + Vector2(1, 10), Vector2(3, 4)), PIPE_SLIME[0])
	canvas.draw_rect(Rect2(mouth.position + Vector2(1, 12), Vector2(2, 1)), PIPE_SLIME[2].darkened(0.3))
	# Trecho enterrado: o cano entra num monte de terra com capim por cima.
	var mound := PackedVector2Array([p + Vector2(-68, 4), p + Vector2(-64, -6), p + Vector2(-54, -14), p + Vector2(-44, -15), p + Vector2(-37, -11), p + Vector2(-35, -4), p + Vector2(-36, 4)])
	canvas.draw_colored_polygon(_grow_polygon(mound, 1.0), ol)
	canvas.draw_colored_polygon(mound, DIRT[1])
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-62, -6), p + Vector2(-54, -12), p + Vector2(-44, -13), p + Vector2(-46, -9), p + Vector2(-58, -4)]), DIRT[2])
	canvas.draw_rect(Rect2(p + Vector2(-66, 1), Vector2(30, 3)), DIRT[0])
	for pebble in [Vector2(-58, -1), Vector2(-46, -4), Vector2(-40, 0)]:
		canvas.draw_rect(Rect2(p + pebble, Vector2(2, 2)), DIRT[3])
	for blade: Array in [[Vector2(-60, -7), -2], [Vector2(-55, -12), 1], [Vector2(-50, -14), -1], [Vector2(-45, -14), 2], [Vector2(-40, -12), 1], [Vector2(-64, -2), -2]]:
		var root: Vector2 = p + blade[0]
		canvas.draw_line(root, root + Vector2(blade[1], -5), Color("3f6b3f"), 1.0)
		canvas.draw_line(root + Vector2(1, 0), root + Vector2(blade[1] + 2, -4), Color("6d9659"), 1.0)
	# Capim alto no pé do monte, emendando com o gramado.
	for tuft in [Vector2(-67, 5), Vector2(-50, 5), Vector2(-37, 6)]:
		draw_grass_tuft(canvas, p + tuft)
	# Caixa de inspeção do registro, construída sobre o cano.
	return _draw_valve_box(canvas, p, closed)

## Caixa de concreto com o volante vermelho e o indicador de estado.
static func _draw_valve_box(canvas: CanvasItem, p: Vector2, closed: bool) -> Vector2:
	var ol: Color = PIPE[0]
	var box := Rect2(p + Vector2(-14, -14), Vector2(18, 19))
	canvas.draw_rect(Rect2(box.position + Vector2(-2, box.size.y), Vector2(box.size.x + 5, 2)), Color(0.08, 0.07, 0.05, 0.4))
	canvas.draw_rect(box.grow(1), ol)
	# Tampo (face de cima, mais clara) e frente.
	canvas.draw_rect(Rect2(box.position, Vector2(18, 4)), Color("c9c5b6"))
	canvas.draw_rect(Rect2(box.position, Vector2(18, 1)), Color("e0dccd"))
	canvas.draw_rect(Rect2(box.position + Vector2(0, 4), Vector2(18, 1)), ol)
	canvas.draw_rect(Rect2(box.position + Vector2(0, 5), Vector2(18, 14)), Color("98948a"))
	canvas.draw_rect(Rect2(box.position + Vector2(0, 5), Vector2(1, 14)), Color("b3afa3"))
	canvas.draw_rect(Rect2(box.position + Vector2(16, 5), Vector2(2, 14)), Color("736f66"))
	canvas.draw_rect(Rect2(box.position + Vector2(0, 17), Vector2(18, 2)), Color("6a665d"))
	canvas.draw_rect(Rect2(box.position + Vector2(1, 16), Vector2(6, 1)), PIPE_SLIME[1])
	# Rachadura e a abertura no tampo por onde sobe a haste.
	canvas.draw_line(box.position + Vector2(14, 6), box.position + Vector2(12, 10), Color("5a564f"), 1.0)
	canvas.draw_rect(Rect2(box.position + Vector2(5, 1), Vector2(8, 2)), Color("3a3833"))
	# Indicador na frente: vermelho com seta (aberto) / verde com barra (fechado).
	var plate := Rect2(box.position + Vector2(3, 8), Vector2(12, 6))
	canvas.draw_rect(plate.grow(1), ol)
	canvas.draw_rect(plate, Color("4e9a4a") if closed else Color("c4432f"))
	canvas.draw_rect(Rect2(plate.position, Vector2(12, 1)), Color("8fd07c") if closed else Color("ea7a66"))
	var ink := Color("f4efe0")
	if closed:
		canvas.draw_rect(Rect2(plate.position + Vector2(5, 1), Vector2(2, 5)), ink)
	else:
		canvas.draw_rect(Rect2(plate.position + Vector2(2, 3), Vector2(6, 1)), ink)
		canvas.draw_colored_polygon(PackedVector2Array([plate.position + Vector2(7, 1), plate.position + Vector2(10, 3.5), plate.position + Vector2(7, 6)]), ink)
	# Volante: mesma peça e raio da animação "valve"; fechado fica meia-volta girado
	# (onde o gesto de 2,5 voltas termina).
	var center := p + PIPE_WHEEL
	canvas.draw_rect(Rect2(center + Vector2(-5, 8), Vector2(11, 2)), Color(0.08, 0.07, 0.05, 0.35))
	draw_valve_wheel(canvas, center, 6.0, PI if closed else 0.0, p + Vector2(-5, -12))
	return center

## Poste com a plaquinha "REGISTRO" e, com o registro fechado, a etiqueta verde "FECHADO".
static func _draw_pipe_sign(canvas: CanvasItem, p: Vector2, closed: bool) -> void:
	var ol := Color("2f1d12")
	var post := Rect2(p + Vector2(-34, -27), Vector2(3, 18))
	canvas.draw_rect(post.grow(1), ol)
	canvas.draw_rect(post, WOOD[1])
	canvas.draw_rect(Rect2(post.position, Vector2(1, post.size.y)), WOOD[2])
	var font_size := 9
	var text := "REGISTRO"
	var width := roundf(EcoTheme.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var board := Rect2(p + Vector2(-33 - roundf(width * 0.5) - 3, -37), Vector2(width + 6, 10))
	canvas.draw_rect(board.grow(1), ol)
	canvas.draw_rect(board, Color("ecdcae"))
	canvas.draw_rect(Rect2(board.position, Vector2(board.size.x, 1)), Color("fbf2d9"))
	canvas.draw_rect(Rect2(board.position + Vector2(0, board.size.y - 1), Vector2(board.size.x, 1)), Color("c9b07a"))
	canvas.draw_rect(Rect2(board.position + Vector2(0, 1), Vector2(2, board.size.y - 2)), Color("c4432f"))
	var baseline := board.position.y + (board.size.y - EcoTheme.DISPLAY.get_height(font_size)) * 0.5 + EcoTheme.DISPLAY.get_ascent(font_size)
	canvas.draw_string(EcoTheme.DISPLAY, Vector2(board.position.x + 3, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, board.size.x - 3, font_size, Color("24402f"))
	if not closed:
		return
	var tag_text := "FECHADO"
	var tag_w := roundf(EcoTheme.DISPLAY.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 7
	var nail := Vector2(post.position.x - 1, board.end.y + 2)
	var tag := Rect2(Vector2(nail.x - tag_w - 1, nail.y + 3), Vector2(tag_w, 9))
	canvas.draw_line(nail, tag.position + Vector2(tag_w * 0.45, 0), Color("4a2e1b"), 1.0)
	canvas.draw_line(nail, tag.position + Vector2(tag_w * 0.9, 0), Color("4a2e1b"), 1.0)
	canvas.draw_rect(Rect2(nail + Vector2(-1, -1), Vector2(2, 2)), BRASS[1])
	canvas.draw_rect(tag.grow(1), ol)
	canvas.draw_rect(tag, Color("d7efcf"))
	canvas.draw_rect(Rect2(tag.position, Vector2(3, tag.size.y)), Color("5fae4c"))
	var tb := tag.position.y + (tag.size.y - EcoTheme.DISPLAY.get_height(font_size)) * 0.5 + EcoTheme.DISPLAY.get_ascent(font_size)
	canvas.draw_string(EcoTheme.DISPLAY, Vector2(tag.position.x + 3, tb), tag_text, HORIZONTAL_ALIGNMENT_CENTER, tag_w - 3, font_size, Color("24402f"))

## Polígono inflado `amount` px a partir do centroide (contorno de formas simples).
static func _grow_polygon(points: PackedVector2Array, amount: float) -> PackedVector2Array:
	var center := Vector2.ZERO
	for v in points: center += v
	center /= maxf(points.size(), 1)
	var grown := PackedVector2Array()
	for v in points:
		grown.append(v + (v - center).normalized() * amount)
	return grown

## Descarga do cano no quadro `frame` (0..PIPE_CYCLE-1, a PIPE_FPS). Vazando: fio de
## água escura e oleosa caindo da boca, com mancha iridescente e espuma onde bate na
## água. Fechado: um pingo por ciclo e um anelzinho. `mouth` é a boca do cano.
static func draw_pipe_discharge(canvas: CanvasItem, mouth: Vector2, frame: int, leaking: bool) -> void:
	var lip := mouth.round() + Vector2(1, 2)
	var water := lip + Vector2(5, PIPE_FALL)
	if not leaking:
		var f := posmod(frame, PIPE_CYCLE)
		if f < 3:
			# Pingo na borda da boca, caindo.
			var drop := lip + Vector2(1 + f, [0, 4, 9][f])
			canvas.draw_rect(Rect2(drop + Vector2(-1, -1), Vector2(3, 3)), Color(0.12, 0.13, 0.12, 0.7))
			canvas.draw_rect(Rect2(drop, Vector2(1, 1 + mini(f, 1))), Color("9fb7b4"))
		elif f < 6:
			draw_flat_ring(canvas, water, 2.0 + (f - 3) * 2.0, Color(0.85, 0.9, 0.86, 0.75 - (f - 3) * 0.22), 0.42, 1.0)
		return
	# Mancha de óleo iridescente onde a água cai (faixas de cor deslizando).
	var slick := water + Vector2(4, 2)
	var shift := posmod(frame, 4)
	canvas.draw_rect(Rect2(slick + Vector2(-10, -3), Vector2(22, 7)), Color(0.13, 0.11, 0.09, 0.55))
	canvas.draw_rect(Rect2(slick + Vector2(-7, -4), Vector2(15, 1)), Color(0.13, 0.11, 0.09, 0.35))
	canvas.draw_rect(Rect2(slick + Vector2(-7, 4), Vector2(15, 1)), Color(0.13, 0.11, 0.09, 0.35))
	var bands := [Color(0.42, 0.29, 0.52, 0.75), Color(0.25, 0.5, 0.47, 0.75), Color(0.71, 0.6, 0.29, 0.75), Color(0.55, 0.33, 0.3, 0.65)]
	for k in 4:
		canvas.draw_rect(Rect2(slick + Vector2(-8 + k * 4, -2 + (k % 2)), Vector2(4, 1)), bands[(k + shift) % 4])
		canvas.draw_rect(Rect2(slick + Vector2(-6 + k * 4, 1 - (k % 2)), Vector2(3, 1)), bands[(k + shift + 2) % 4])
	# Rastro oleoso descendo a correnteza a partir da mancha.
	for k in 3:
		var y := (k * 5 + frame) % 15
		canvas.draw_rect(Rect2(slick + Vector2(-2 + k * 3, 5 + y), Vector2(4 - k, 1)), Color(0.2, 0.15, 0.2, 0.5 * (1.0 - y / 15.0)))
	# Fio da descarga: curva leve para fora, com brilho oleoso escorrendo.
	for i in int(PIPE_FALL):
		var t := float(i) / PIPE_FALL
		var at := lip + Vector2(roundf(t * t * 5.0), i)
		canvas.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(4, 1)), Color("1b1712"))
		canvas.draw_rect(Rect2(at, Vector2(2, 1)), Color("3a3123"))
		var glint := posmod(i - frame * 2, 6)
		if glint < 2:
			canvas.draw_rect(Rect2(at + Vector2(1, 0), Vector2(1, 1)), Color("8c8a62"))
		elif glint == 3:
			canvas.draw_rect(Rect2(at, Vector2(1, 1)), Color("6b5a7a"))
	# Espuma suja no ponto de impacto (borbulha quadro a quadro).
	var foam := [Vector2(-3, 0), Vector2(3, -1), Vector2(-1, 2), Vector2(5, 1), Vector2(1, -2), Vector2(-5, 1)]
	for k in foam.size():
		if (k + frame) % 3 != 0:
			canvas.draw_rect(Rect2(water + foam[k], Vector2(2 if k % 2 == 0 else 1, 1)), Color("d6d0b4"))
	draw_flat_ring(canvas, water + Vector2(1, 1), 3.0 + shift, Color(0.84, 0.81, 0.66, 0.55 - shift * 0.12), 0.42, 1.0)


## Selo de "análise" sobre uma ruína inspecionada: lupa que surge (`pop` 0..1),
## com marcas de medição e um ponto de exclamação pulsando (`t` anima).
static func draw_analysis_badge(canvas: CanvasItem, center: Vector2, pop: float, t: float) -> void:
	if pop <= 0.0:
		return
	var a := Color(1, 1, 1, pop)
	var c := center + Vector2(0, roundf(sin(t * 18.0)))
	canvas.draw_circle(c, 8.0 * pop, Color(0.1, 0.16, 0.12, 0.45 * pop))
	canvas.draw_arc(c + Vector2(-1, -1), 4.0, 0, TAU, 14, Color("263d42") * a, 2.5)
	canvas.draw_circle(c + Vector2(-1, -1), 3.0, Color(0.78, 0.93, 0.97, 0.75 * pop))
	canvas.draw_line(c + Vector2(2, 2), c + Vector2(6, 6), Color("263d42") * a, 3.0)
	canvas.draw_line(c + Vector2(2, 2), c + Vector2(6, 6), Color("bb8957") * a, 1.5)
	# Marcas de medição ao lado e "!" de atenção.
	for i in range(3):
		canvas.draw_rect(Rect2(c + Vector2(8, -5 + i * 3), Vector2(2 + (i % 2) * 2, 1)), Color("f2d77c") * a)
	canvas.draw_rect(Rect2(c + Vector2(-9, -7), Vector2(2, 5)), Color("e2683c") * a)
	canvas.draw_rect(Rect2(c + Vector2(-9, -1), Vector2(2, 2)), Color("e2683c") * a)

## Sacola de coleta (ráfia verde) no chão: enche com `fill` 0..1; `tied` fecha a boca.
static func draw_collection_sack(canvas: CanvasItem, foot: Vector2, fill: float, tied: bool) -> void:
	var h := lerpf(6.0, 11.0, clampf(fill, 0.0, 1.0))
	canvas.draw_rect(Rect2(foot + Vector2(-5, -h - 1), Vector2(10, h + 2)), OUTLINE)
	canvas.draw_rect(Rect2(foot + Vector2(-4, -h), Vector2(8, h)), Color("4f7a3a"))
	canvas.draw_rect(Rect2(foot + Vector2(-4, -h), Vector2(2, h)), Color("6f9a4f"))
	for y in range(int(-h) + 2, 0, 3):
		canvas.draw_rect(Rect2(foot + Vector2(-4, y), Vector2(8, 1)), Color("3f6430"))
	if tied:
		canvas.draw_rect(Rect2(foot + Vector2(-2, -h - 3), Vector2(4, 3)), Color("4f7a3a"))
		canvas.draw_rect(Rect2(foot + Vector2(-3, -h - 1), Vector2(6, 1)), Color("e1cc8d"))
	elif fill > 0.0:
		# Pontinhas do que já foi recolhido aparecendo na boca.
		canvas.draw_rect(Rect2(foot + Vector2(-2, -h - 2), Vector2(2, 2)), Color("bf463b"))
		if fill > 0.4:
			canvas.draw_rect(Rect2(foot + Vector2(1, -h - 3), Vector2(2, 3)), Color("93cad6"))

## Raios do volante girando (desenhados sobre o volante fixo do registro).
static func draw_valve_spokes(canvas: CanvasItem, center: Vector2, radius: float, angle: float) -> void:
	for k in range(3):
		canvas.draw_line(center, center + Vector2.from_angle(angle + k * TAU / 3.0) * (radius - 1.0), VALVE_RED[0], 1.5)
	canvas.draw_circle(center + Vector2.from_angle(angle) * radius, 1.4, VALVE_RED[2])
	canvas.draw_circle(center, 1.5, Color("e8dcae"))

# --- Barreira de tábuas do córrego (Capítulo 2) ------------------------------------------
const PLANK := [Color("5e3b22"), Color("8a5a34"), Color("b07a48"), Color("d2a06a")]

## Barreira de madeira de `from` a `to` (linha da água): duas pranchas encaixadas, com juntas,
## estacas nas pontas (`stakes`), espuma na linha d'água e, com `oil` > 0, a mancha de óleo
## e sujeira represada a montante (acima). `bob` balança de leve as pranchas recém-postas.
static func draw_plank_barrier(canvas: CanvasItem, from: Vector2, to: Vector2, oil := 0.0, stakes := true, bob := 0.0) -> void:
	var lift := Vector2(0, roundf(sin(bob) * 0.6))
	var a := from + lift
	var b := to + lift
	if oil > 0.0:
		var top := PackedVector2Array([a + Vector2(3, -4), b + Vector2(-3, -4), b + Vector2(-6, -11), a.lerp(b, 0.5) + Vector2(0, -14), a + Vector2(6, -10)])
		canvas.draw_colored_polygon(top, Color(0.13, 0.11, 0.08, 0.55 * oil))
		canvas.draw_line(a + Vector2(8, -7), a.lerp(b, 0.45) + Vector2(0, -9), Color(0.55, 0.35, 0.7, 0.45 * oil), 1.0)
		canvas.draw_line(a.lerp(b, 0.5) + Vector2(0, -6), b + Vector2(-8, -7), Color(0.35, 0.65, 0.45, 0.4 * oil), 1.0)
	# Espuma onde a água bate nas tábuas.
	canvas.draw_line(a + Vector2(1, 5), b + Vector2(-1, 5), Color(1, 1, 1, 0.45), 1.0)
	for row in [[-2.0, PLANK[1], PLANK[2]], [2.0, PLANK[0], PLANK[1]]]:
		var dy := Vector2(0, row[0])
		canvas.draw_line(a + dy, b + dy, OUTLINE, 5.0)
		canvas.draw_line(a + dy, b + dy, row[1], 3.0)
		canvas.draw_line(a + dy + Vector2(0, -1), b + dy + Vector2(0, -1), row[2], 1.0)
	var length := a.distance_to(b)
	var step := 13.0
	var k := step
	while k < length - 3.0:
		var joint := a.lerp(b, k / length)
		canvas.draw_rect(Rect2((joint + Vector2(0, -4)).round(), Vector2(1, 8)), OUTLINE)
		k += step
	if stakes:
		for end in [a, b]:
			canvas.draw_rect(Rect2((end + Vector2(-2, -10)).round(), Vector2(5, 14)), OUTLINE)
			canvas.draw_rect(Rect2((end + Vector2(-1, -9)).round(), Vector2(3, 12)), PLANK[1])
			canvas.draw_rect(Rect2((end + Vector2(-1, -9)).round(), Vector2(1, 12)), PLANK[3])
			canvas.draw_rect(Rect2((end + Vector2(-1, -10)).round(), Vector2(3, 1)), PLANK[3])

## Feixe de tábuas curtas amarradas, como é carregado debaixo do braço.
static func draw_plank_bundle(canvas: CanvasItem, center: Vector2) -> void:
	for i in range(3):
		var c := center + Vector2((i - 1), (i - 1) * 3)
		canvas.draw_rect(Rect2(c + Vector2(-7, -2), Vector2(14, 4)), OUTLINE)
		canvas.draw_rect(Rect2(c + Vector2(-6, -1), Vector2(12, 2)), PLANK[1 + i % 2])
	canvas.draw_line(center + Vector2(2, -5), center + Vector2(2, 5), Color("e1cc8d"), 1.0)

# --- Depósitos de resíduos: composições próprias por id (variedade) --------------------
# Cada depósito tem silhueta, tamanho e paleta próprios; a mangueira reaproveitável aparece
# em todos, mas discreta e de um jeito diferente (ponta sob o tambor, enrolada no carretel,
# amarrada nos canos, laçada entre os sacos, saindo da terra, enroscada na rede).
const DEBRIS_ITEMS := {
	"lata": ["lata", "tambor", "tampinha", "mangueira"],
	"bobina": ["carretel", "pneu", "tabua", "mangueira"],
	"tubos": ["cano", "calha", "joelho", "balde", "mangueira"],
	"deposito": ["saco", "caixa", "sacola", "mangueira"],
	"encosta": ["tijolo", "telha", "garrafa", "mangueira"],
	"trilha": ["sacola", "garrafa", "embalagem", "rede", "mangueira"],
}
const VD_RUST := [Color("5e2016"), Color("a63a24"), Color("d86a44")]
const VD_LABELS := [[Color("7d2a25"), Color("c7402f"), Color("f07a5e")], [Color("8a6512"), Color("dcae28"), Color("f7e07a")], [Color("27486e"), Color("3c6ea4"), Color("80b0dc")], [Color("8a3d10"), Color("e07a26"), Color("f8b46a")], [Color("4d2c66"), Color("7c4fa6"), Color("b994dc")], [Color("6f7a7c"), Color("a9b4b4"), Color("e2e9e6")]]
const VD_TIRE := [Color("141618"), Color("2c3034"), Color("50575c"), Color("767e82")]
const VD_GALV := [Color("4e5a64"), Color("8796a1"), Color("c4d0d8")]
const VD_PVC_GRAY := [Color("4b5357"), Color("7d878b"), Color("aeb8bb"), Color("2b3133")]
const VD_YELLOW := [Color("7d5d0f"), Color("d6a51f"), Color("f6d867"), Color("4a370a")]
const VD_CARD := [Color("7a5530"), Color("a87a48"), Color("d4a96a"), Color("3e2a16")]
const VD_BRICK := [Color("6e2b1c"), Color("b04f34"), Color("de8460")]
const VD_TILE := [Color("8a5a1e"), Color("cf9140"), Color("f3c77c")]
const VD_AMBER := [Color("5e3108"), Color("a8621a"), Color("eab05a")]
const VD_CLEAR := [Color("6d8389"), Color("b4c7cb"), Color("eef6f6")]
const VD_WHITE_BAG := [Color("8e979a"), Color("d3d9d8"), Color("f7f9f7")]
const VD_PINK_BAG := [Color("8f3a5c"), Color("d4709a"), Color("f5b8cf")]
const VD_NET := [Color("1d5a5e"), Color("2f8f93"), Color("74c6c4")]
const VD_FLOAT := [Color("9a3a10"), Color("ee6a22"), Color("ffb36b")]

## Itens visíveis no depósito `id` (para animações de coleta coerentes).
static func debris_items(id: String) -> Array:
	return DEBRIS_ITEMS.get(id, DEBRIS_ITEMS.deposito).duplicate()

# lata: tambor enferrujado com faixa amarela, pirâmide de latas coloridas e a ponta da
# mangueira saindo de baixo do tambor.
static func _debris_lata(img: Image, f: Vector2) -> void:
	_vd_hose(img, PackedVector2Array([f + Vector2(-8, 1), f + Vector2(-19, 5), f + Vector2(-26, 3), f + Vector2(-30, 6)]))
	_vd_drum(img, f + Vector2(-11, 3), 15, 19, VD_RUST, VD_LABELS[1][1])
	for p in [[Vector2(1, -1), 0], [Vector2(8, -1), 2], [Vector2(15, -1), 4], [Vector2(4, -11), 1], [Vector2(11, -11), 0], [Vector2(8, -21), 3]]:
		_paint_can(img, f + p[0], VD_LABELS[p[1]], true, p[0].y > -15 and int(p[0].x) % 2 == 1)
	_paint_can(img, f + Vector2(25, 3), VD_LABELS[5], false, true)
	_paint_can(img, f + Vector2(-1, 7), VD_LABELS[3], false, true)
	_paint_cap(img, f + Vector2(12, 7), Color("d94a3a"))
	_paint_cap(img, f + Vector2(31, -2), Color("f2c230"))

# bobina: carretel de madeira de pé com a mangueira enrolada no miolo, pneu deitado e
# tábua solta.
static func _debris_bobina(img: Image, f: Vector2) -> void:
	_paint_planks(img, f + Vector2(-27, 0))
	_vd_reel(img, f + Vector2(-9, -15), 15.0)
	_vd_hose(img, PackedVector2Array([f + Vector2(4, -5), f + Vector2(5, 2), f + Vector2(-3, 6), f + Vector2(-14, 6), f + Vector2(-19, 3)]))
	_vd_tire(img, f + Vector2(22, -1), Vector2(11, 5))

# tubos: canos de PVC cruzados sobre uma calha, mangueira amarrada no cruzamento,
# joelhos laranja e balde amarelo quebrado.
static func _debris_tubos(img: Image, f: Vector2) -> void:
	_vd_gutter(img, f + Vector2(-30, -19), f + Vector2(34, -17))
	_paint_pipe(img, f + Vector2(-42, -13), f + Vector2(24, 1), 3.0)
	_vd_pipe(img, f + Vector2(-34, 3), f + Vector2(32, -9), 2.4, VD_PVC_GRAY)
	_vd_hose(img, PackedVector2Array([f + Vector2(-6, -11), f + Vector2(-5, -1)]), false)
	_vd_hose(img, PackedVector2Array([f + Vector2(-1, -11), f + Vector2(0, -1)]), false)
	_vd_hose(img, PackedVector2Array([f + Vector2(0, -1), f + Vector2(6, 4), f + Vector2(14, 5)]))
	_paint_elbow(img, f + Vector2(-22, 6))
	_vd_bucket(img, f + Vector2(39, 0), VD_YELLOW)

# deposito: sacos pretos e azul empilhados, caixa de papelão rasgada, sacola branca e um
# laço de mangueira escapando por baixo.
static func _debris_deposito(img: Image, f: Vector2) -> void:
	_vd_hose(img, PackedVector2Array([f + Vector2(12, -1), f + Vector2(22, 5), f + Vector2(29, 4), f + Vector2(32, 1)]))
	_paint_bag(img, f + Vector2(2, -6), Vector2(28, 28), BAG, Color("d8b44a"))
	_paint_bag(img, f + Vector2(-13, 1), Vector2(20, 19), BAG_BLUE, Color("e0e0d0"))
	_paint_bag(img, f + Vector2(15, 2), Vector2(18, 15), BAG, Color("c94a3a"))
	_vd_box(img, Rect2i(int(f.x) - 36, int(f.y) - 11, 15, 13), VD_CARD)
	_vd_sacola(img, f + Vector2(3, 7), VD_WHITE_BAG)

# encosta: barranco com tijolos e telhas meio enterrados, garrafas de vidro e a mangueira
# brotando da terra.
static func _debris_encosta(img: Image, f: Vector2) -> void:
	_paint_mound(img, f + Vector2(0, -2), Vector2(44, 12), false)
	_vd_brick(img, f + Vector2(-22, -12), -0.3)
	_vd_brick(img, f + Vector2(-11, -16), 0.45)
	_vd_tile(img, f + Vector2(3, -17), -0.2)
	_vd_brick(img, f + Vector2(15, -13), -0.1)
	_vd_tile(img, f + Vector2(27, -9), 0.35)
	_vd_glass_bottle(img, f + Vector2(-32, -6), Vector2(1, -0.5), VD_AMBER)
	_vd_glass_bottle(img, f + Vector2(35, -3), Vector2(-1, -0.4), VD_CLEAR)
	_paint_mound(img, f + Vector2(0, -2), Vector2(44, 12), true)
	_vd_brick(img, f + Vector2(-8, 4), 0.15)
	_vd_hose(img, PackedVector2Array([f + Vector2(7, 2), f + Vector2(10, -2), f + Vector2(15, -1), f + Vector2(18, 4)]))

# trilha: fileira de lixo pelo caminho (caixinha, sacolas, garrafas, embalagens) e uma
# rede de pesca embolada com a mangueira enroscada.
static func _debris_trilha(img: Image, f: Vector2) -> void:
	_vd_carton(img, f + Vector2(-43, -1))
	_vd_sacola(img, f + Vector2(-32, 3), VD_WHITE_BAG)
	_paint_bottle(img, f + Vector2(-19, 5), false)
	_vd_wrapper(img, f + Vector2(-11, 7))
	_vd_net(img, f + Vector2(6, -3), Vector2(13, 7))
	_vd_hose(img, PackedVector2Array([f + Vector2(-4, -6), f + Vector2(3, -1), f + Vector2(10, -5), f + Vector2(17, -1), f + Vector2(21, 2)]))
	_vd_net_strands(img, f + Vector2(6, -3), Vector2(13, 7))
	_vd_tray(img, f + Vector2(24, 5))
	_vd_sacola(img, f + Vector2(32, -3), VD_PINK_BAG)
	_vd_glass_bottle(img, f + Vector2(40, 3), Vector2(1, 0.15), VD_AMBER)

## Trecho de mangueira verde (tubo com contorno e brilho), com engate de latão na ponta.
static func _vd_hose(dst: Image, pts: PackedVector2Array, nozzle := true) -> void:
	var layer := _layer()
	for i in range(pts.size() - 1):
		_stroke(layer, pts[i], pts[i + 1], 1.4, HOSE[1])
	for i in range(pts.size() - 1):
		_stroke(layer, pts[i] + Vector2(-0.2, -0.5), pts[i + 1] + Vector2(-0.2, -0.5), 0.7, HOSE[2])
	for i in range(pts.size() - 1):
		_stroke(layer, pts[i] + Vector2(-0.3, -1.0), pts[i + 1] + Vector2(-0.3, -1.0), 0.45, HOSE[3])
	_stamp(dst, layer)
	if nozzle and pts.size() > 1:
		var end := pts[pts.size() - 1]
		var dir := (end - pts[pts.size() - 2]).normalized()
		var tip := _layer()
		_stroke(tip, end, end + dir * 3.5, 1.8, BRASS[1])
		_stroke(tip, end + dir * 3.5, end + dir * 5.5, 1.1, BRASS[0])
		_stroke(tip, end + dir * 0.8 + Vector2(-0.4, -0.8), end + dir * 2.8 + Vector2(-0.4, -0.8), 0.45, BRASS[2])
		_stamp(dst, tip)

## Tambor pequeno de pé, com aros, faixa de rótulo, amassado lateral e ferrugem.
static func _vd_drum(dst: Image, foot: Vector2, w: int, h: int, tones: Array, band: Color) -> void:
	var layer := _layer()
	var x0 := roundi(foot.x - w * 0.5)
	var top := roundi(foot.y) - h
	_oval(layer, Vector2(foot.x, foot.y - 1), Vector2(w * 0.5, 2.5), tones[1], true)
	_box(layer, x0, top, w, h, tones[1])
	_box(layer, x0 + 1, top, 2, h, tones[2])
	_box(layer, x0 + w - 3, top, 3, h, tones[0])
	_box(layer, x0, top + 4, w, 4, band)
	_box(layer, x0 + 1, top + 4, 2, 4, band.lightened(0.35))
	_box(layer, x0 + w - 3, top + 4, 3, 4, band.darkened(0.35))
	_box(layer, x0 + 4, top + 5, 5, 2, Color("2a2420"))
	for ry in [top + 11, top + h - 3]:
		_box(layer, x0, ry, w, 1, tones[0])
		_box(layer, x0, ry - 1, w, 1, tones[2])
	# amassado: concavidade escura com borda clara
	_poly(layer, PackedVector2Array([Vector2(x0 + w - 6, top + 12), Vector2(x0 + w - 1, top + 10), Vector2(x0 + w - 1, top + 16), Vector2(x0 + w - 5, top + 15)]), tones[0].darkened(0.3))
	_box(layer, x0 + w - 6, top + 12, 1, 3, tones[2])
	for p in [Vector2i(3, 13), Vector2i(6, 16), Vector2i(9, 2)]:
		_put(layer, x0 + p.x, top + p.y, Color("7a3a14"))
	_oval(layer, Vector2(foot.x, top), Vector2(w * 0.5, 2.5), STEEL[1])
	_oval(layer, Vector2(foot.x - 0.5, top - 0.3), Vector2(w * 0.5 - 2, 1.4), STEEL[2])
	_box(layer, roundi(foot.x) + 2, top - 1, 2, 1, STEEL[0])
	_stamp(dst, layer)

## Carretel de madeira de pé (eixo para a direita), com a mangueira enrolada no miolo.
static func _vd_reel(dst: Image, c: Vector2, r: float) -> void:
	var rx := r * 0.5
	var depth := 14.0
	var back := _layer()
	_oval(back, c + Vector2(depth, -1), Vector2(rx, r), WOOD[0])
	_oval(back, c + Vector2(depth + 1, -1), Vector2(rx - 1.5, r - 1.5), WOOD[3])
	_stamp(dst, back)
	var drum := _layer()
	var rd := r * 0.62
	for y in range(floori(c.y - rd), ceili(c.y + rd)):
		var dy := (y + 0.5 - c.y) / rd
		var bulge := rx * 0.62 * sqrt(maxf(0.0, 1.0 - dy * dy))
		for x in range(floori(c.x), ceili(c.x + depth)):
			var u := fposmod(x + 0.5 - c.x + bulge, 3.0)
			var col: Color = HOSE_GAP if u >= 2.3 else ((HOSE[3] if dy < -0.3 else HOSE[2]) if u < 1.2 else HOSE[1])
			if dy > 0.55 and col != HOSE_GAP: col = HOSE[0]
			_put(drum, x, y, col)
	_stamp(dst, drum)
	var front := _layer()
	_oval(front, c, Vector2(rx, r), WOOD[1])
	_shade(front, c, Vector2(rx, r), WOOD[1], WOOD[2], WOOD[0], 0.45, -0.45)
	for dx in [-4, 0, 4]:
		for y in range(floori(c.y - r), ceili(c.y + r)):
			if front.get_pixel(roundi(c.x) + dx, y).a > 0.5:
				_put(front, roundi(c.x) + dx, y, WOOD[0])
	_oval(front, c, Vector2(2.6, 3.8), WOOD[3])
	_oval(front, c, Vector2(1.2, 1.8), Color("120c08"))
	for o in [Vector2(0, -7), Vector2(0, 7), Vector2(-3, 0), Vector2(3, 0)]:
		_put(front, roundi(c.x + o.x), roundi(c.y + o.y), STEEL[2])
	_stamp(dst, front)

## Pneu velho deitado no chão (anel com banda de rodagem e furo escuro).
static func _vd_tire(dst: Image, c: Vector2, radii: Vector2) -> void:
	var layer := _layer()
	_oval(layer, c + Vector2(0, 2), radii, VD_TIRE[0])
	_oval(layer, c, radii, VD_TIRE[1])
	_shade(layer, c, radii, VD_TIRE[1], VD_TIRE[2], VD_TIRE[0], 0.55, -0.5)
	var inner := radii * Vector2(0.5, 0.48)
	_oval(layer, c, inner + Vector2(1, 1), VD_TIRE[3])
	_oval(layer, c + Vector2(0, 0.5), inner, VD_TIRE[0])
	for i in range(10):
		var a := TAU * i / 10.0
		var p := c + Vector2(cos(a) * (radii.x - 1.2), sin(a) * (radii.y - 1.0))
		if sin(a) > -0.2: _put(layer, roundi(p.x), roundi(p.y), VD_TIRE[0])
	_box(layer, roundi(c.x) - 5, roundi(c.y - radii.y) + 1, 3, 1, VD_TIRE[3])
	_stamp(dst, layer)

## Cano de PVC com paleta própria (cinza de esgoto, por exemplo).
static func _vd_pipe(dst: Image, a: Vector2, b: Vector2, radius: float, tones: Array) -> void:
	var layer := _layer()
	_stroke(layer, a, b, radius, tones[1])
	var up := (b - a).orthogonal().normalized()
	if up.y > 0: up = -up
	_stroke(layer, a + up * radius * 0.5, b + up * radius * 0.5, maxf(0.5, radius * 0.3), tones[2])
	_stroke(layer, a - up * radius * 0.65, b - up * radius * 0.65, 0.5, tones[0])
	_oval(layer, b, Vector2(radius * 0.7, radius), tones[2])
	_oval(layer, b + Vector2(0.3, 0.3), Vector2(radius * 0.4, radius * 0.6), tones[3])
	_stamp(dst, layer)

## Calha de metal galvanizado (perfil em U visto de cima, com o canal escuro).
static func _vd_gutter(dst: Image, a: Vector2, b: Vector2) -> void:
	var layer := _layer()
	var up := (b - a).orthogonal().normalized()
	if up.y > 0: up = -up
	_stroke(layer, a, b, 2.6, VD_GALV[1])
	_stroke(layer, a + up * 0.5, b + up * 0.5, 1.1, VD_GALV[0])
	_stroke(layer, a + up * 2.0, b + up * 2.0, 0.5, VD_GALV[2])
	_stroke(layer, a - up * 2.0, b - up * 2.0, 0.5, VD_GALV[0])
	for t in [0.25, 0.6]:
		var p := a.lerp(b, t)
		_stroke(layer, p + up * 2.4, p - up * 2.4, 0.45, VD_GALV[2])
	_stamp(dst, layer)

## Balde tombado com um pedaço quebrado na borda e alça de arame.
static func _vd_bucket(dst: Image, c: Vector2, tones: Array) -> void:
	var layer := _layer()
	_poly(layer, PackedVector2Array([c + Vector2(-6, -7), c + Vector2(6, -5), c + Vector2(6, 4), c + Vector2(-6, 6)]), tones[1])
	_shade(layer, c, Vector2(6, 6), tones[1], tones[2], tones[0], 0.5, -0.4)
	_box(layer, roundi(c.x) - 6, roundi(c.y) - 7, 12, 1, tones[2])
	_oval(layer, c + Vector2(6, -0.5), Vector2(2.4, 5.0), tones[2])
	_oval(layer, c + Vector2(6, -0.2), Vector2(1.4, 3.8), tones[3])
	# pedaço quebrado da borda
	_poly(layer, PackedVector2Array([c + Vector2(3, -6), c + Vector2(8.5, -6), c + Vector2(8.5, -1), c + Vector2(5, -2)]), Color(0, 0, 0, 0))
	_stroke(layer, c + Vector2(1, -5), c + Vector2(3, -1), 0.45, tones[0])
	_stamp(dst, layer)
	var handle := _layer()
	for i in range(9):
		var a := PI * 0.6 + PI * 0.9 * i / 8.0
		_put(handle, roundi(c.x + 7 + cos(a) * 5.0), roundi(c.y + 1 + sin(a) * 4.5), STEEL[1])
	dst.blend_rect(handle, Rect2i(Vector2i.ZERO, handle.get_size()), Vector2i.ZERO)

## Caixa de papelão aberta, com abas erguidas, fita e um rasgo na frente.
static func _vd_box(dst: Image, front: Rect2i, tones: Array) -> void:
	var layer := _layer()
	var x := front.position.x
	var y := front.position.y
	var w := front.size.x
	var h := front.size.y
	var d := 6
	_poly(layer, PackedVector2Array([Vector2(x + w, y), Vector2(x + w + d, y - d * 0.5), Vector2(x + w + d, y + h - d * 0.5), Vector2(x + w, y + h)]), tones[0])
	_poly(layer, PackedVector2Array([Vector2(x, y), Vector2(x + d, y - d * 0.5), Vector2(x + w + d, y - d * 0.5), Vector2(x + w, y)]), tones[3])
	_box(layer, x, y, w, h, tones[1])
	_box(layer, x, y, w, 1, tones[2])
	_box(layer, x, y, 1, h, tones[2])
	_box(layer, x + w / 2 - 1, y, 2, h, Color("cdb88e"))
	# abas abertas
	_poly(layer, PackedVector2Array([Vector2(x, y), Vector2(x + w * 0.5, y), Vector2(x + w * 0.35, y - 6), Vector2(x - 3, y - 5)]), tones[2])
	_poly(layer, PackedVector2Array([Vector2(x + w + 1, y - 2), Vector2(x + w + d + 1, y - d * 0.5 - 1), Vector2(x + w + d + 5, y - 7), Vector2(x + w + 3, y - 6)]), tones[1])
	# rasgo no canto de baixo (papelão mostrando a onda)
	_poly(layer, PackedVector2Array([Vector2(x + 2, y + h), Vector2(x + 3, y + h - 5), Vector2(x + 6, y + h - 3), Vector2(x + 8, y + h - 6), Vector2(x + 10, y + h)]), tones[3])
	for px in range(x + 4, x + 9, 2): _put(layer, px, y + h - 2, tones[2])
	# setas impressas
	_box(layer, x + 2, y + 3, 1, 3, tones[0])
	_box(layer, x + 1, y + 3, 3, 1, tones[0])
	_stamp(dst, layer)

## Sacola plástica amassada com as duas alças.
static func _vd_sacola(dst: Image, foot: Vector2, tones: Array) -> void:
	var layer := _layer()
	_poly(layer, PackedVector2Array([foot + Vector2(-6, 0), foot + Vector2(-5, -5), foot + Vector2(-2, -7), foot + Vector2(3, -6), foot + Vector2(6, -3), foot + Vector2(5, 1), foot + Vector2(0, 2)]), tones[1])
	for s in [-1, 1]:
		for i in range(6):
			var a := PI + PI * i / 5.0
			_put(layer, roundi(foot.x + s * 2.5 + cos(a) * 1.8), roundi(foot.y - 7 + sin(a) * 2.6), tones[1])
	_shade(layer, foot + Vector2(0, -3), Vector2(6, 5), tones[1], tones[2], tones[0], 0.45, -0.35)
	_stroke(layer, foot + Vector2(-2, -4), foot + Vector2(1, -1), 0.45, tones[0])
	_stroke(layer, foot + Vector2(2, -5), foot + Vector2(4, -2), 0.45, tones[0])
	_stamp(dst, layer)

## Tijolo de oito furos meio inclinado.
static func _vd_brick(dst: Image, c: Vector2, angle: float) -> void:
	var layer := _layer()
	var u := Vector2(cos(angle), sin(angle))
	var v := u.orthogonal()
	var hw := 5.0
	var hh := 2.6
	_poly(layer, PackedVector2Array([c - u * hw - v * hh, c + u * hw - v * hh, c + u * hw + v * hh, c - u * hw + v * hh]), VD_BRICK[1])
	_stroke(layer, c - u * (hw - 0.8) - v * (hh - 0.7), c + u * (hw - 0.8) - v * (hh - 0.7), 0.5, VD_BRICK[2])
	_stroke(layer, c - u * (hw - 0.8) + v * (hh - 0.7), c + u * (hw - 0.8) + v * (hh - 0.7), 0.5, VD_BRICK[0])
	for k: float in [-2.6, 0.0, 2.6]:
		var p := c + u * k
		_put(layer, roundi(p.x), roundi(p.y), Color("3a140c"))
	_stamp(dst, layer)

## Telha colonial (meia-cana) com faixa clara no lombo.
static func _vd_tile(dst: Image, c: Vector2, angle: float) -> void:
	var layer := _layer()
	var u := Vector2(cos(angle), sin(angle))
	var v := u.orthogonal()
	_poly(layer, PackedVector2Array([c - u * 7 - v * 3, c + u * 6 - v * 2.4, c + u * 6 + v * 2.4, c - u * 7 + v * 3]), VD_TILE[1])
	_stroke(layer, c - u * 6 - v * 1.2, c + u * 5 - v * 1.0, 0.6, VD_TILE[2])
	_stroke(layer, c - u * 6 + v * 2.0, c + u * 5 + v * 1.6, 0.5, VD_TILE[0])
	_oval(layer, c - u * 7, Vector2(1.0, 2.6), VD_TILE[0])
	_stamp(dst, layer)

## Garrafa de vidro deitada (âmbar ou transparente), com gargalo e reflexo.
static func _vd_glass_bottle(dst: Image, c: Vector2, dir: Vector2, tones: Array) -> void:
	var layer := _layer()
	dir = dir.normalized()
	_stroke(layer, c - dir * 4.5, c + dir * 2.0, 2.2, tones[1])
	_stroke(layer, c + dir * 2.0, c + dir * 6.0, 1.0, tones[1])
	_stroke(layer, c + dir * 6.0, c + dir * 7.0, 1.2, tones[0])
	_stroke(layer, c - dir * 3.5 + Vector2(0, -1.2), c + dir * 1.5 + Vector2(0, -1.2), 0.5, tones[2])
	_stroke(layer, c - dir * 4.0 + Vector2(0, 1.4), c + dir * 1.5 + Vector2(0, 1.4), 0.5, tones[0])
	_stamp(dst, layer)

## Caixinha de leite amassada (branca com faixa azul).
static func _vd_carton(dst: Image, foot: Vector2) -> void:
	var layer := _layer()
	var x := roundi(foot.x) - 3
	var y := roundi(foot.y)
	_box(layer, x, y - 9, 6, 9, Color("e9ecea"))
	_box(layer, x, y - 9, 1, 9, Color("ffffff"))
	_box(layer, x + 5, y - 9, 1, 9, Color("a9b0b0"))
	_box(layer, x, y - 6, 6, 3, Color("3c74c4"))
	_box(layer, x + 1, y - 5, 2, 1, Color("f2f2f2"))
	_poly(layer, PackedVector2Array([Vector2(x, y - 9), Vector2(x + 3, y - 12), Vector2(x + 6, y - 9)]), Color("cfd5d4"))
	_box(layer, x + 4, y - 3, 2, 2, Color(0, 0, 0, 0))
	_stamp(dst, layer)

## Embalagem de salgadinho amassada (amarela com faixa vermelha).
static func _vd_wrapper(dst: Image, c: Vector2) -> void:
	var layer := _layer()
	_poly(layer, PackedVector2Array([c + Vector2(-5, -2), c + Vector2(-1, -4), c + Vector2(5, -3), c + Vector2(4, 2), c + Vector2(-4, 2)]), Color("f0c43a"))
	_stroke(layer, c + Vector2(-3, -1), c + Vector2(3, -1), 0.6, Color("d23c2e"))
	_put(layer, roundi(c.x) - 3, roundi(c.y) - 3, Color("fbe7a0"))
	for p in [Vector2(-5, -2), Vector2(5, -3)]:
		_box(layer, roundi(c.x + p.x) - (1 if p.x < 0 else 0), roundi(c.y + p.y), 1, 4, Color("b98c1c"))
	_stamp(dst, layer)

## Bandeja de isopor rachada.
static func _vd_tray(dst: Image, c: Vector2) -> void:
	var layer := _layer()
	_box(layer, roundi(c.x) - 6, roundi(c.y) - 3, 12, 5, Color("f3f1ea"))
	_box(layer, roundi(c.x) - 5, roundi(c.y) - 2, 10, 3, Color("d9d6cc"))
	_box(layer, roundi(c.x) - 5, roundi(c.y) - 2, 10, 1, Color("bdb9ad"))
	_stroke(layer, c + Vector2(1, -3), c + Vector2(3, 2), 0.45, Color("a29d90"))
	_stamp(dst, layer)

## Rede de pesca embolada: malha azul-esverdeada sobre o chão com boias laranja.
static func _vd_net(dst: Image, c: Vector2, radii: Vector2) -> void:
	var layer := _layer()
	for y in range(floori(c.y - radii.y) - 1, ceili(c.y + radii.y) + 1):
		for x in range(floori(c.x - radii.x) - 1, ceili(c.x + radii.x) + 1):
			var d := Vector2((x + 0.5 - c.x) / radii.x, (y + 0.5 - c.y) / radii.y)
			var wob := 1.0 + 0.12 * sin(x * 1.3) + 0.1 * cos(y * 2.1)
			if d.length() > wob: continue
			var rope := (x + y) % 3 == 0 or posmod(x - y, 3) == 0
			if rope: _put(layer, x, y, VD_NET[2] if d.x + d.y < -0.5 else VD_NET[1])
			else: _put(layer, x, y, Color(0.06, 0.18, 0.18, 0.35))
	_stamp(dst, layer)
	for p in [Vector2(-10, -2), Vector2(-3, 4), Vector2(9, 3), Vector2(12, -3)]:
		var fl := _layer()
		_oval(fl, c + p, Vector2(2.2, 1.6), VD_FLOAT[1])
		_put(fl, roundi(c.x + p.x) - 1, roundi(c.y + p.y) - 1, VD_FLOAT[2])
		_put(fl, roundi(c.x + p.x) + 1, roundi(c.y + p.y) + 1, VD_FLOAT[0])
		_stamp(dst, fl)

## Fios soltos da rede passando por cima da mangueira (enroscada).
static func _vd_net_strands(dst: Image, c: Vector2, radii: Vector2) -> void:
	for x0 in [-6.0, 1.0, 8.0, 14.0]:
		for i in range(6):
			var p := c + Vector2(x0 + i * 0.5, -radii.y * 0.6 + i * 1.2)
			_put(dst, roundi(p.x), roundi(p.y), VD_NET[2] if i % 2 == 0 else VD_NET[1])

# --- Banco de praça ----------------------------------------------------------------------

## Variantes do banco.
const BENCH_BACKREST := 0
const BENCH_BACKLESS := 1
const BENCH_WOOD := [Color("2f1d12"), Color("7a5232"), Color("b98a52"), Color("d7a96a"), Color("ecc489")]
const BENCH_IRON := [Color("1d1f1e"), Color("34383a"), Color("575d5c")]
## Quantas vezes draw_bench foi chamado (testes: todos os bancos usam esta função).
static var bench_draws := 0

## Banco de praça pixel-art em 3/4: ripas de madeira separadas no assento (e no encosto,
## na variante BENCH_BACKREST), veios, pregos, pés de ferro fundido com travessa, desgaste,
## contorno escuro, luz do alto à esquerda e sombra de contato. `point` é o canto de cima
## à esquerda do assento (mesma área de antes: x −2…50, y −12…22).
## `wet`: madeira escura com reflexos, gotas e poça embaixo (temporal do Cap. 3).
## `extra`: "" | "leaves" (folhas caídas) | "pot" (vaso com planta ao lado) | "cat" (gatinho).
static func draw_bench(canvas: CanvasItem, point: Vector2, variant: int = BENCH_BACKREST, wet: bool = false, extra: String = "") -> void:
	bench_draws += 1
	var p := point.round()
	var o: Color = BENCH_WOOD[0]
	var wood: Array = BENCH_WOOD.duplicate()
	if wet:
		for i in range(1, wood.size()):
			wood[i] = (wood[i] as Color).darkened(0.28).lerp(Color("4f6470"), 0.12)
	var iron: Array = BENCH_IRON
	# Sombra de contato (e poça, quando molhado).
	if wet:
		_bench_ellipse(canvas, p + Vector2(24, 20), Vector2(31, 5), Color(0.33, 0.48, 0.58, 0.55))
		_bench_ellipse(canvas, p + Vector2(22, 19), Vector2(20, 2.5), Color(0.72, 0.84, 0.9, 0.35))
	_bench_ellipse(canvas, p + Vector2(24, 19), Vector2(27, 4), Color(0.09, 0.14, 0.1, 0.32))
	# Pés de ferro fundido: perna curva com pé alargado e travessa entre eles.
	for x in [4.0, 39.0]:
		canvas.draw_rect(Rect2(p + Vector2(x - 1, 9), Vector2(7, 11)), iron[0])
		canvas.draw_rect(Rect2(p + Vector2(x, 10), Vector2(5, 9)), iron[1])
		canvas.draw_rect(Rect2(p + Vector2(x, 10), Vector2(1, 9)), iron[2])
		canvas.draw_rect(Rect2(p + Vector2(x - 2, 18), Vector2(9, 3)), iron[0])
		canvas.draw_rect(Rect2(p + Vector2(x - 1, 18), Vector2(7, 1)), iron[2])
		canvas.draw_rect(Rect2(p + Vector2(x + 1, 13), Vector2(2, 2)), iron[0])
	canvas.draw_rect(Rect2(p + Vector2(9, 15), Vector2(30, 3)), iron[0])
	canvas.draw_rect(Rect2(p + Vector2(9, 15), Vector2(30, 1)), iron[2])
	# Encosto: dois montantes de ferro e duas ripas.
	if variant == BENCH_BACKREST:
		for x in [5.0, 40.0]:
			canvas.draw_rect(Rect2(p + Vector2(x - 1, -12), Vector2(5, 15)), iron[0])
			canvas.draw_rect(Rect2(p + Vector2(x, -11), Vector2(3, 13)), iron[1])
			canvas.draw_rect(Rect2(p + Vector2(x, -11), Vector2(1, 13)), iron[2])
		for y in [-11.0, -6.0]:
			_bench_slat(canvas, Rect2(p + Vector2(-1, y), Vector2(50, 4)), wood, o, int(y) + 7, wet)
	# Assento: três ripas vistas de cima, com frestas, e a frente da tábua.
	canvas.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(52, 13)), o)
	for i in 3:
		_bench_slat(canvas, Rect2(p + Vector2(-1, 1 + i * 3), Vector2(50, 2)), wood, o, i * 11 + 3, wet)
	canvas.draw_rect(Rect2(p + Vector2(-1, 10), Vector2(50, 2)), wood[1])
	canvas.draw_rect(Rect2(p + Vector2(-1, 10), Vector2(50, 1)), (wood[1] as Color).lightened(0.08))
	# Desgaste: lugar mais claro onde se senta e uma rachadura.
	canvas.draw_rect(Rect2(p + Vector2(15, 4), Vector2(9, 1)), Color(wood[4], 0.55))
	canvas.draw_rect(Rect2(p + Vector2(31, 7), Vector2(4, 1)), wood[1])
	canvas.draw_rect(Rect2(p + Vector2(34, 8), Vector2(2, 1)), wood[1])
	if wet:
		# Reflexos e gotas pingando da frente do assento.
		for k in 5:
			canvas.draw_rect(Rect2(p + Vector2(3 + k * 10, 2 + (k % 3) * 3), Vector2(3, 1)), Color(0.86, 0.93, 0.98, 0.7))
		for x in [7.0, 21.0, 33.0, 45.0]:
			canvas.draw_rect(Rect2(p + Vector2(x, 12), Vector2(1, 2)), Color("8fbcd4"))
			canvas.draw_rect(Rect2(p + Vector2(x, 16 + int(x) % 3), Vector2(1, 1)), Color("b9dcec"))
	match extra:
		"leaves":
			for leaf in [[Vector2(8, 3), Color("c27a2e")], [Vector2(27, 6), Color("a8552a")], [Vector2(-4, 21), Color("c9a03a")], [Vector2(18, 22), Color("b0632b")], [Vector2(46, 21), Color("c27a2e")]]:
				canvas.draw_rect(Rect2(p + leaf[0], Vector2(3, 2)), leaf[1])
				canvas.draw_rect(Rect2(p + leaf[0] + Vector2(1, 0), Vector2(1, 1)), (leaf[1] as Color).lightened(0.25))
		"pot":
			_bench_pot(canvas, p + Vector2(57, 20))
		"cat":
			_bench_cat(canvas, p + Vector2(30, 6))

## Ripa de madeira com contorno, luz em cima, veios e pregos nas pontas.
static func _bench_slat(canvas: CanvasItem, rect: Rect2, wood: Array, outline: Color, seed: int, wet: bool) -> void:
	canvas.draw_rect(rect.grow(1), outline)
	canvas.draw_rect(rect, wood[2])
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), wood[3])
	if rect.size.y > 2:
		canvas.draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), wood[1])
	for k in 3:
		var gx := rect.position.x + 4 + float((seed * 7 + k * 17) % int(rect.size.x - 12))
		canvas.draw_rect(Rect2(gx, rect.position.y + float(k % int(rect.size.y)), 5 + (seed + k) % 4, 1), (wood[1] as Color).lerp(wood[2], 0.4))
	var nail := Color("8a8f8c") if not wet else Color("6d7a80")
	for x in [rect.position.x + 6, rect.end.x - 8]:
		canvas.draw_rect(Rect2(x, rect.position.y + floorf(rect.size.y * 0.5) - (0 if rect.size.y > 2 else 1), 1, 1), nail)

static func _bench_ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 12:
		var angle := TAU * i / 12.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	canvas.draw_colored_polygon(points, color)

## Vasinho de barro com muda, ao lado do banco (vila saudável).
static func _bench_pot(canvas: CanvasItem, base: Vector2) -> void:
	_bench_ellipse(canvas, base, Vector2(6, 2), Color(0.09, 0.14, 0.1, 0.3))
	canvas.draw_rect(Rect2(base + Vector2(-5, -8), Vector2(10, 8)), Color("5c2f1e"))
	canvas.draw_rect(Rect2(base + Vector2(-4, -7), Vector2(8, 7)), Color("c4704f"))
	canvas.draw_rect(Rect2(base + Vector2(-5, -10), Vector2(10, 3)), Color("d98a63"))
	canvas.draw_rect(Rect2(base + Vector2(-3, -6), Vector2(1, 5)), Color("e3a07a"))
	canvas.draw_rect(Rect2(base + Vector2(0, -16), Vector2(1, 6)), Color("3a6d43"))
	for leaf in [Vector2(-4, -15), Vector2(1, -18), Vector2(1, -13)]:
		canvas.draw_rect(Rect2(base + leaf, Vector2(4, 2)), Color("5f9d55"))
		canvas.draw_rect(Rect2(base + leaf, Vector2(2, 1)), Color("8fc56c"))

## Gatinho laranja sentado no assento, rabo pendurado (vila modelo).
static func _bench_cat(canvas: CanvasItem, seat: Vector2) -> void:
	var o := Color("2b1a10")
	var fur := Color("e08a3c")
	var light := Color("f4b26a")
	canvas.draw_rect(Rect2(seat + Vector2(-1, -6), Vector2(10, 8)), o)
	canvas.draw_rect(Rect2(seat + Vector2(0, -5), Vector2(8, 6)), fur)
	canvas.draw_rect(Rect2(seat + Vector2(1, -5), Vector2(3, 2)), light)
	canvas.draw_rect(Rect2(seat + Vector2(2, -4), Vector2(1, 4)), Color("b8642a"))
	canvas.draw_rect(Rect2(seat + Vector2(5, -4), Vector2(1, 4)), Color("b8642a"))
	# Cabeça com orelhas, olhos e focinho.
	canvas.draw_rect(Rect2(seat + Vector2(5, -11), Vector2(7, 6)), o)
	canvas.draw_rect(Rect2(seat + Vector2(6, -10), Vector2(5, 4)), fur)
	canvas.draw_rect(Rect2(seat + Vector2(5, -12), Vector2(2, 2)), o)
	canvas.draw_rect(Rect2(seat + Vector2(10, -12), Vector2(2, 2)), o)
	canvas.draw_rect(Rect2(seat + Vector2(6, -11), Vector2(1, 1)), fur)
	canvas.draw_rect(Rect2(seat + Vector2(10, -11), Vector2(1, 1)), fur)
	canvas.draw_rect(Rect2(seat + Vector2(7, -9), Vector2(1, 1)), Color("2a3a20"))
	canvas.draw_rect(Rect2(seat + Vector2(9, -9), Vector2(1, 1)), Color("2a3a20"))
	canvas.draw_rect(Rect2(seat + Vector2(8, -8), Vector2(1, 1)), Color("e88a8a"))
	# Rabo caindo pela frente do assento.
	canvas.draw_rect(Rect2(seat + Vector2(-2, 0), Vector2(2, 8)), o)
	canvas.draw_rect(Rect2(seat + Vector2(-2, 1), Vector2(1, 6)), fur)
