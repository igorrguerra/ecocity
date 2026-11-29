class_name VillageDecor
extends RefCounted
## Arte pixel-art do cenário da vila, toda desenhada por código: caminhos de terra
## batida, calçamento, árvores (três espécies), arbustos, canteiros, capim, pedras,
## cogumelos, cercas, caixotes, vasos, o painel do rio, pássaros, borboletas e
## bandeirinhas. Texturas repetidas (grama, terra, pedras) são geradas uma vez e
## guardadas em cache; o cenário estático continua desenhado só quando muda.

const DIRT := Color("d4bf8f")
const DIRT_SHADE := Color("b9a274")
const DIRT_RIM := Color("a58f63")
const DIRT_LIGHT := Color("e6d7ad")
const DIRT_DEEP := Color("9c845a")
const TRAMPLED := Color("a9aa76")
const STONE := Color("a9a393")
const STONE_LIGHT := Color("cfc9b6")
const STONE_DARK := Color("7d776a")
const MORTAR := Color("8c8574")
const LEAF_OUTLINE := Color("2c5537")
const TRUNK := Color("6e5235")
const TRUNK_LIGHT := Color("9b7a4c")
const TRUNK_DARK := Color("4b3824")
const FLOWER_COLORS := [Color("f2dc91"), Color("e4a196"), Color("f4f1e4"), Color("b48fd0"), Color("e06b5a"), Color("f0b24a")]

static var _tiles := {}

# --- Utilidades --------------------------------------------------------------------------

## Hash inteiro determinístico de um ponto (mesmo desenho a cada redraw).
static func hash_point(point: Vector2, salt: int = 0) -> int:
	var x := int(floorf(point.x))
	var y := int(floorf(point.y))
	var h := (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

static func _box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.anti_aliasing = false
	return style

## Elipse de sombra de contato (octógono achatado, sem textura).
static func shadow(canvas: CanvasItem, center: Vector2, radii: Vector2, alpha: float = 0.28) -> void:
	var points := PackedVector2Array()
	for i in 12:
		var angle := TAU * i / 12.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	canvas.draw_colored_polygon(points, Color(0.09, 0.17, 0.11, alpha))

## Desenha `texture` repetida dentro de `rect`, alinhada à grade do mundo: retângulos
## que se sobrepõem mostram exatamente os mesmos pixels (sem emendas).
static func tile(canvas: CanvasItem, texture: Texture2D, rect: Rect2, modulate: Color = Color.WHITE) -> void:
	if not rect.has_area():
		return
	var size := texture.get_size()
	var gx0 := int(floorf(rect.position.x / size.x))
	var gy0 := int(floorf(rect.position.y / size.y))
	var gx1 := int(ceilf(rect.end.x / size.x))
	var gy1 := int(ceilf(rect.end.y / size.y))
	for gy in range(gy0, gy1):
		for gx in range(gx0, gx1):
			var cell := Rect2(Vector2(gx, gy) * size, size)
			var clip := cell.intersection(rect)
			if clip.has_area():
				canvas.draw_texture_rect_region(texture, clip, Rect2(clip.position - cell.position, clip.size), modulate)

static func _img(size: int) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return image

## Retângulo com volta nas bordas (a textura repete sem emenda).
static func _wrap_rect(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	var size := image.get_width()
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			image.set_pixel(posmod(xx, size), posmod(yy, size), color)

# --- Texturas em cache -------------------------------------------------------------------

## Folhas de grama (transparente): duas cores de lâmina e trevinhos.
static func grass_tile() -> ImageTexture:
	if _tiles.has("grass"):
		return _tiles.grass
	var rng := RandomNumberGenerator.new()
	rng.seed = 7101
	var image := _img(128)
	for i in 520:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		var tall := rng.randi_range(2, 3)
		_wrap_rect(image, x, y, 1, tall, Color(0.29, 0.50, 0.25, 0.42))
	for i in 300:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		_wrap_rect(image, x, y, 1, 2, Color(0.78, 0.90, 0.58, 0.45))
	for i in 14:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		_wrap_rect(image, x, y, 3, 2, Color(0.36, 0.58, 0.30, 0.5))
		_wrap_rect(image, x + 1, y - 1, 1, 1, Color(0.36, 0.58, 0.30, 0.5))
	_tiles.grass = ImageTexture.create_from_image(image)
	return _tiles.grass

## Terra batida: grãos claros e escuros, pedrinhas com luz, rachaduras finas.
static func dirt_tile() -> ImageTexture:
	if _tiles.has("dirt"):
		return _tiles.dirt
	var rng := RandomNumberGenerator.new()
	rng.seed = 4420
	var image := _img(128)
	for i in 230:
		_wrap_rect(image, rng.randi_range(0, 127), rng.randi_range(0, 127), rng.randi_range(1, 2), 1, DIRT_SHADE)
	for i in 150:
		_wrap_rect(image, rng.randi_range(0, 127), rng.randi_range(0, 127), rng.randi_range(1, 2), 1, DIRT_LIGHT)
	for i in 22:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		var w := rng.randi_range(2, 4)
		var tone := STONE if rng.randf() < 0.6 else Color("b8a98c")
		_wrap_rect(image, x, y + 1, w, 1, DIRT_DEEP)
		_wrap_rect(image, x, y, w, 1, tone)
		_wrap_rect(image, x, y - 1, w - 1, 1, STONE_LIGHT if w > 2 else tone)
	for i in 7:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		for k in rng.randi_range(3, 6):
			_wrap_rect(image, x + k, y + (k / 2) * (1 if i % 2 else -1), 1, 1, DIRT_RIM)
	_tiles.dirt = ImageTexture.create_from_image(image)
	return _tiles.dirt

## Paralelepípedos: fiadas de 8 px com pedras de largura variada e juntas escuras.
static func cobble_tile() -> ImageTexture:
	if _tiles.has("cobble"):
		return _tiles.cobble
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var image := _img(64)
	image.fill(MORTAR)
	var tones := [Color("b6af9e"), Color("a9a291"), Color("c4bdab"), Color("a19a87"), Color("bab09a")]
	for row in 8:
		var y := row * 8
		var shift := rng.randi_range(0, 63)
		var x := 0
		while x < 64:
			var w := rng.randi_range(8, 12)
			if 64 - x - w < 7:
				w = 64 - x
			var tone: Color = tones[rng.randi_range(0, tones.size() - 1)]
			var sx := x + shift
			_wrap_rect(image, sx, y, w - 1, 7, tone)
			_wrap_rect(image, sx, y, w - 1, 1, tone.lightened(0.18))
			_wrap_rect(image, sx, y + 6, w - 1, 1, tone.darkened(0.16))
			_wrap_rect(image, sx + w - 2, y + 1, 1, 6, tone.darkened(0.1))
			if rng.randf() < 0.25:
				_wrap_rect(image, sx + 2, y + 2, 1, 1, tone.darkened(0.2))
			x += w
	_tiles.cobble = ImageTexture.create_from_image(image)
	return _tiles.cobble

## Lajotas maiores e quentes para as entradas das casas.
static func slab_tile() -> ImageTexture:
	if _tiles.has("slab"):
		return _tiles.slab
	var rng := RandomNumberGenerator.new()
	rng.seed = 3307
	var image := _img(64)
	image.fill(Color("8f846d"))
	var tones := [Color("d2c4a3"), Color("c8b994"), Color("dacdb0"), Color("c2b390")]
	for row in 4:
		var y := row * 16
		var shift := rng.randi_range(0, 63)
		var x := 0
		while x < 64:
			var w := rng.randi_range(14, 22)
			if 64 - x - w < 12:
				w = 64 - x
			var tone: Color = tones[rng.randi_range(0, tones.size() - 1)]
			var sx := x + shift
			_wrap_rect(image, sx, y, w - 1, 15, tone)
			_wrap_rect(image, sx, y, w - 1, 1, tone.lightened(0.15))
			_wrap_rect(image, sx, y + 14, w - 1, 1, tone.darkened(0.14))
			_wrap_rect(image, sx + w - 2, y + 1, 1, 14, tone.darkened(0.08))
			for k in 2:
				_wrap_rect(image, sx + rng.randi_range(2, w - 4), y + rng.randi_range(3, 12), 2, 1, tone.darkened(0.08))
			x += w
	_tiles.slab = ImageTexture.create_from_image(image)
	return _tiles.slab

# --- Caminhos ----------------------------------------------------------------------------

## Caminhos de terra batida com bordas irregulares, grama invadindo, pedrinhas, sulcos de
## roda e pegadas. Os retângulos continuam sendo o traçado de referência (colisão, passos,
## poças e mapa); a arte fica a até 5 px deles.
static func draw_trails(canvas: CanvasItem, trails: Array, grass: Color) -> void:
	var joins: Array[Rect2] = []
	for i in trails.size():
		for j in range(i + 1, trails.size()):
			var a: Rect2 = trails[i]
			var b: Rect2 = trails[j]
			if a.intersects(b):
				joins.append(a.intersection(b))
	# 1. Faixa de grama pisada e cantos arredondados nas junções.
	var worn := grass.lerp(TRAMPLED, 0.75)
	for t: Rect2 in trails:
		canvas.draw_style_box(_box(worn, 12), t.grow(4))
	for c in joins:
		canvas.draw_style_box(_box(worn, 14), c.grow(15))
	# 2. Borda de terra mais escura (aparece só no contorno externo) e a terra.
	for t: Rect2 in trails:
		canvas.draw_style_box(_box(DIRT_RIM, 10), t)
	for c in joins:
		canvas.draw_style_box(_box(DIRT_RIM, 12), c.grow(12))
	for t: Rect2 in trails:
		canvas.draw_style_box(_box(DIRT, 9), t.grow(-2))
	for c in joins:
		canvas.draw_style_box(_box(DIRT, 11), c.grow(10))
	# 3. Faixa central mais clara (onde mais se pisa).
	for t: Rect2 in trails:
		var along_x := t.size.x > t.size.y
		var lane := t.grow_individual(0, -t.size.y * 0.28, 0, -t.size.y * 0.28) if along_x else t.grow_individual(-t.size.x * 0.28, 0, -t.size.x * 0.28, 0)
		canvas.draw_style_box(_box(DIRT.lerp(DIRT_LIGHT, 0.35), 8), lane.grow(-6))
	# 4. Grãos e pedrinhas: textura em cache, alinhada à grade.
	var dirt := dirt_tile()
	for t: Rect2 in trails:
		tile(canvas, dirt, t.grow(-4))
	# 5. Contorno irregular: línguas de grama entrando e beiradas de terra saindo.
	for t: Rect2 in trails:
		_ragged_edges(canvas, t, trails, joins, grass)
	# 6. Sulcos de roda nos trechos longos e pegadas nos estreitos.
	for t: Rect2 in trails:
		_wear_marks(canvas, t)

static func _inside_other(point: Vector2, own: Rect2, trails: Array, joins: Array[Rect2]) -> bool:
	for other: Rect2 in trails:
		if other != own and other.grow(3).has_point(point):
			return true
	for c in joins:
		if c.grow(14).has_point(point):
			return true
	return false

static func _ragged_edges(canvas: CanvasItem, t: Rect2, trails: Array, joins: Array[Rect2], grass: Color) -> void:
	var blade := grass.darkened(0.18)
	var light := grass.lightened(0.12)
	# [início, passo, normal para fora]
	var sides := [
		[t.position, Vector2(1, 0), Vector2(0, -1), t.size.x],
		[Vector2(t.position.x, t.end.y), Vector2(1, 0), Vector2(0, 1), t.size.x],
		[t.position, Vector2(0, 1), Vector2(-1, 0), t.size.y],
		[Vector2(t.end.x, t.position.y), Vector2(0, 1), Vector2(1, 0), t.size.y],
	]
	for side in sides:
		var origin: Vector2 = side[0]
		var step: Vector2 = side[1]
		var out: Vector2 = side[2]
		var length: float = side[3]
		var d := 12.0
		while d < length - 12.0:
			var p: Vector2 = origin + step * d
			var h := hash_point(p, 5)
			d += 4.0 + float(h % 4)
			if _inside_other(p + out * 3, t, trails, joins) or _inside_other(p - out * 3, t, trails, joins):
				continue
			var along := 3.0 + float(h % 5)
			match h % 10:
				0, 1:
					# Grama invadindo a trilha (2–4 px para dentro), com uma lâmina mais escura.
					var depth := 2.0 + float((h >> 3) % 3)
					canvas.draw_rect(_edge_rect(p, step, out, along, -depth, 2.0), grass)
					canvas.draw_rect(_edge_rect(p + step, step, out, 1.0, -depth - 1.0, 2.0), blade)
					canvas.draw_rect(_edge_rect(p + step * 3.0, step, out, 1.0, -depth, 1.0), light)
				2, 3:
					# Terra avançando sobre a grama.
					canvas.draw_rect(_edge_rect(p, step, out, along, 2.0 + float((h >> 4) % 2), 0.0), DIRT_RIM)
				4:
					# Borda gasta, mais clara.
					canvas.draw_rect(_edge_rect(p, step, out, along + 2.0, -1.0, 1.0), DIRT)
				5:
					# Seixo na beirada.
					var c := p - out * 3.0
					canvas.draw_rect(Rect2(c + Vector2(-1, 0), Vector2(4, 2)), STONE_DARK)
					canvas.draw_rect(Rect2(c + Vector2(-1, -1), Vector2(3, 2)), STONE)
					canvas.draw_rect(Rect2(c + Vector2(-1, -1), Vector2(1, 1)), STONE_LIGHT)
				6:
					# Tufinho de capim crescendo na borda.
					var b := p + out * 2.0
					canvas.draw_rect(Rect2(b + Vector2(-1, -3), Vector2(1, 4)), blade)
					canvas.draw_rect(Rect2(b + Vector2(1, -4), Vector2(1, 5)), blade)
					canvas.draw_rect(Rect2(b + Vector2(0, -2), Vector2(1, 3)), light)

## Retângulo apoiado na borda: `along` px ao longo do passo; de `inner` (negativo = para
## dentro da trilha) até `outer` px na direção da normal.
static func _edge_rect(p: Vector2, step: Vector2, out: Vector2, along: float, inner: float, outer: float) -> Rect2:
	var a := p + out * minf(inner, outer)
	var b := p + step * along + out * maxf(inner, outer)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()).abs()

static func _wear_marks(canvas: CanvasItem, t: Rect2) -> void:
	var along_x := t.size.x > t.size.y
	var length := t.size.x if along_x else t.size.y
	var width := t.size.y if along_x else t.size.x
	var rut_shadow := Color(DIRT_DEEP, 0.55)
	var rut_light := Color(DIRT_LIGHT, 0.8)
	if length >= 300.0 and width >= 60.0:
		# Dois sulcos de carrinho, interrompidos.
		for offset: float in [-11.0, 11.0]:
			var d := 16.0
			while d < length - 20.0:
				var h := hash_point(t.position + Vector2(d, offset), 11)
				var seg := 16.0 + float(h % 26)
				seg = minf(seg, length - 16.0 - d)
				if along_x:
					var y := t.get_center().y + offset
					canvas.draw_rect(Rect2(t.position.x + d, y, seg, 1), rut_shadow)
					canvas.draw_rect(Rect2(t.position.x + d + 1, y + 1, seg - 2, 1), rut_light)
				else:
					var x := t.get_center().x + offset
					canvas.draw_rect(Rect2(x, t.position.y + d, 1, seg), rut_shadow)
					canvas.draw_rect(Rect2(x + 1, t.position.y + d + 1, 1, seg - 2), rut_light)
				d += seg + 6.0 + float((h >> 5) % 10)
	if width <= 100.0 and length >= 120.0:
		# Pegadas suaves alternadas no meio da trilha.
		var mark := Color(DIRT_SHADE, 0.7)
		var d := 20.0
		var k := 0
		while d < length - 16.0:
			var side := -3.0 if k % 2 == 0 else 3.0
			var c := t.get_center()
			var p := Vector2(t.position.x + d, c.y + side - 6.0) if along_x else Vector2(c.x + side + 5.0, t.position.y + d)
			if hash_point(p, 3) % 5 != 0:
				canvas.draw_rect(Rect2(p, Vector2(2, 3) if not along_x else Vector2(3, 2)), mark)
				canvas.draw_rect(Rect2(p + (Vector2(0, -2) if not along_x else Vector2(4, 0)), Vector2(2, 1) if not along_x else Vector2(1, 2)), mark)
			d += 13.0
			k += 1

## Calçamento de paralelepípedos (ou lajotas) com meio-fio de pedras e cantos suaves.
static func draw_paving(canvas: CanvasItem, rect: Rect2, slabs: bool = false) -> void:
	canvas.draw_style_box(_box(Color(0.12, 0.16, 0.1, 0.18), 6), rect.grow(3))
	canvas.draw_style_box(_box(STONE_DARK, 5), rect.grow(1))
	canvas.draw_style_box(_box(MORTAR, 4), rect)
	tile(canvas, slab_tile() if slabs else cobble_tile(), rect.grow(-3))
	# Meio-fio: blocos com luz em cima.
	var x := rect.position.x + 4.0
	while x < rect.end.x - 6.0:
		var w := 6.0 + float(hash_point(Vector2(x, rect.position.y), 2) % 4)
		w = minf(w, rect.end.x - 4.0 - x)
		for y in [rect.position.y, rect.end.y - 3.0]:
			canvas.draw_rect(Rect2(x, y, w - 1.0, 3), STONE)
			canvas.draw_rect(Rect2(x, y, w - 1.0, 1), STONE_LIGHT)
		x += w
	var y2 := rect.position.y + 4.0
	while y2 < rect.end.y - 6.0:
		var h := 6.0 + float(hash_point(Vector2(rect.position.x, y2), 4) % 4)
		h = minf(h, rect.end.y - 4.0 - y2)
		for xx in [rect.position.x, rect.end.x - 3.0]:
			canvas.draw_rect(Rect2(xx, y2, 3, h - 1.0), STONE)
			canvas.draw_rect(Rect2(xx, y2, 1, h - 1.0), STONE_LIGHT)
		y2 += h

## Mosaico de pedras amarelas em forma de flor de ipê no centro da praça.
static func draw_ipe_mosaic(canvas: CanvasItem, center: Vector2) -> void:
	var petal := Color("e6c14a")
	var petal_light := Color("f6dc7c")
	for offset in [Vector2(0, -7), Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0)]:
		var r := Rect2(center + offset - Vector2(3, 3), Vector2(6, 6))
		canvas.draw_rect(r.grow(1), MORTAR)
		canvas.draw_rect(r, petal)
		canvas.draw_rect(Rect2(r.position, Vector2(6, 1)), petal_light)
	canvas.draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)).grow(1), MORTAR)
	canvas.draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)), Color("b9733a"))
	canvas.draw_rect(Rect2(center - Vector2(1, 1), Vector2(2, 2)), Color("e08a42"))

## Pedras de passo (pisantes) ligando dois pontos.
static func draw_stepping_stones(canvas: CanvasItem, from: Vector2, to: Vector2, count: int) -> void:
	for i in count:
		var p := from.lerp(to, (i + 0.5) / count).round()
		var w := 9.0 + float(i % 2) * 2.0
		canvas.draw_rect(Rect2(p + Vector2(-w * 0.5, 0), Vector2(w, 6)).grow(1), Color(0.12, 0.16, 0.1, 0.2))
		canvas.draw_rect(Rect2(p + Vector2(-w * 0.5, -1), Vector2(w, 6)), STONE)
		canvas.draw_rect(Rect2(p + Vector2(-w * 0.5, -1), Vector2(w, 1)), STONE_LIGHT)
		canvas.draw_rect(Rect2(p + Vector2(-w * 0.5, 4), Vector2(w, 1)), STONE_DARK)

# --- Vegetação ---------------------------------------------------------------------------

## Árvores: "round" (copa arredondada com volume e luz), "ipe" (ipê-amarelo florido) e
## "medium" (copa média, com pitangas quando a vila está saudável). `base` é o pé do tronco.
static func draw_tree(canvas: CanvasItem, base: Vector2, species: String, scale: float, seed: int, band: int = 0) -> void:
	canvas.draw_set_transform(base, 0, Vector2.ONE * scale)
	shadow(canvas, Vector2(2, 1), Vector2(26, 7), 0.3)
	match species:
		"ipe": _tree_ipe(canvas, seed, band)
		"medium": _tree_medium(canvas, seed, band)
		_: _tree_round(canvas, seed, band)
	canvas.draw_set_transform(Vector2.ZERO)

static func _trunk(canvas: CanvasItem, height: float, width: float, lean: float) -> void:
	# Raízes aparentes e tronco com luz à esquerda.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-width - 5, 2), Vector2(-width * 0.5, -4), Vector2(-width * 0.5 + lean, -height), Vector2(width * 0.5 + lean, -height), Vector2(width * 0.5, -4), Vector2(width + 5, 2), Vector2(width * 0.5, 0), Vector2(0, 3), Vector2(-width * 0.5, 0)]), TRUNK)
	canvas.draw_rect(Rect2(-width - 5, 1, 4, 2), TRUNK_DARK)
	canvas.draw_rect(Rect2(width + 1, 1, 4, 2), TRUNK_DARK)
	canvas.draw_line(Vector2(-width * 0.5 + 1.5, -2), Vector2(-width * 0.5 + 1.5 + lean, -height + 2), TRUNK_LIGHT, 2)
	canvas.draw_line(Vector2(width * 0.5 - 1, -2), Vector2(width * 0.5 - 1 + lean, -height + 2), TRUNK_DARK, 2)
	for y: float in [-9.0, -17.0, -25.0]:
		if -y < height - 2:
			var x := lean * (-y / height)
			canvas.draw_rect(Rect2(x - 1, y, 3, 1), TRUNK_DARK)

## Copa feita de tufos: contorno escuro, sombra embaixo, corpo e luz no alto à esquerda.
static func _crown(canvas: CanvasItem, blobs: Array, dark: Color, mid: Color, light: Color, seed: int) -> void:
	for b in blobs:
		canvas.draw_circle(Vector2(b[0], b[1]), b[2] + 2.0, LEAF_OUTLINE.lerp(dark, 0.3))
	for b in blobs:
		canvas.draw_circle(Vector2(b[0], b[1]), b[2], dark)
	for b in blobs:
		canvas.draw_circle(Vector2(b[0] - 2.0, b[1] - 3.0), b[2] - 2.5, mid)
	for b in blobs:
		if b[1] < -40.0 or b[0] < 0.0:
			canvas.draw_circle(Vector2(b[0] - 4.0, b[1] - 6.0), maxf(b[2] * 0.42, 2.0), light)
	# Folhinhas soltas (pixels claros e escuros), determinísticas.
	for k in 14:
		var b: Array = blobs[(seed + k) % blobs.size()]
		var angle := float((seed >> (k % 8)) % 360 + k * 47) * 0.0174533
		var r := float(b[2]) * (0.35 + float((seed + k * 13) % 50) / 100.0)
		var p := (Vector2(b[0], b[1]) + Vector2(cos(angle), sin(angle)) * r).round()
		canvas.draw_rect(Rect2(p, Vector2(2, 1)), light if p.y < float(b[1]) else dark.darkened(0.12))

static func _tree_round(canvas: CanvasItem, seed: int, band: int) -> void:
	_trunk(canvas, 36, 10, -1)
	var jitter := float(seed % 5) - 2.0
	var blobs := [[-20.0, -44.0, 16.0], [20.0, -45.0, 16.0], [0.0, -58.0 + jitter, 21.0], [-10.0, -34.0, 13.0], [11.0, -33.0, 13.0], [0.0, -44.0, 18.0], [-24.0 - jitter, -54.0, 11.0], [24.0, -56.0, 10.0]]
	_crown(canvas, blobs, Color("3f7446"), Color("4f8c52"), Color("7dba6a"), seed)
	if band >= 3:
		# Vila saudável: florzinhas brancas na copa.
		for k in 6:
			var p := Vector2(-22 + (seed * (k + 3)) % 44, -66 + ((seed >> 2) * (k + 1)) % 32)
			canvas.draw_rect(Rect2(p, Vector2(2, 2)), Color("f4f1e4"))

static func _tree_medium(canvas: CanvasItem, seed: int, band: int) -> void:
	_trunk(canvas, 30, 8, 2)
	var blobs := [[-13.0, -38.0, 12.0], [13.0, -38.0, 12.0], [0.0, -50.0, 15.0], [0.0, -36.0, 13.0], [-7.0, -58.0, 9.0], [8.0, -60.0, 9.0]]
	_crown(canvas, blobs, Color("2f6040"), Color("3f7a4c"), Color("6aa65e"), seed)
	if band >= 2:
		# Pitangas maduras.
		for k in 5 + band:
			var p := Vector2(-16 + (seed * (k + 5)) % 32, -60 + ((seed >> 3) * (k + 2)) % 28)
			canvas.draw_rect(Rect2(p, Vector2(2, 2)), Color("d2452f"))
			canvas.draw_rect(Rect2(p, Vector2(1, 1)), Color("f08a6a"))

static func _tree_ipe(canvas: CanvasItem, seed: int, band: int) -> void:
	# Tronco mais fino e torto, com galhos aparecendo entre os cachos amarelos.
	_trunk(canvas, 34, 8, 3)
	canvas.draw_line(Vector2(2, -30), Vector2(-14, -46), TRUNK, 3)
	canvas.draw_line(Vector2(4, -32), Vector2(18, -48), TRUNK, 3)
	canvas.draw_line(Vector2(3, -32), Vector2(3, -56), TRUNK, 2)
	var blobs := [[-17.0, -50.0, 12.0], [18.0, -52.0, 12.0], [2.0, -62.0, 15.0], [-6.0, -44.0, 10.0], [10.0, -44.0, 10.0], [-24.0, -42.0, 7.0], [26.0, -44.0, 7.0]]
	_crown(canvas, blobs, Color("c3901f"), Color("e7bd35"), Color("f9e27a"), seed)
	# Alguns galhinhos e folhas verdes aparecendo; mais flores com a vila saudável.
	for k in 4:
		var p := Vector2(-18 + (seed * (k + 2)) % 36, -64 + ((seed >> 1) * (k + 3)) % 26)
		canvas.draw_rect(Rect2(p, Vector2(2, 1)), Color("6c8f3f"))
	for k in 4 + band * 2:
		var p := Vector2(-26 + (seed * (k + 7)) % 52, -72 + ((seed >> 2) * (k + 5)) % 36)
		canvas.draw_rect(Rect2(p, Vector2(2, 2)), Color("fff1a8"))
	# Flores caídas em volta do pé.
	for k in 5 + band:
		var p := Vector2(-22 + (seed * (k + 11)) % 46, -3 + ((seed >> 4) * (k + 1)) % 9)
		canvas.draw_rect(Rect2(p, Vector2(2, 1)), Color("efc94a"))

## Arbusto/moita: tufos redondos (claros ou escuros), com flores quando floresce.
static func draw_bush(canvas: CanvasItem, base: Vector2, size: float, dark: bool, flowers: Color, seed: int) -> void:
	var tones := [Color("3a6d43"), Color("4b8550"), Color("78b264")] if dark else [Color("4f8a4a"), Color("67a356"), Color("9acb74")]
	shadow(canvas, base + Vector2(1, 0), Vector2(size + 3, 4), 0.28)
	var blobs := [[-size * 0.5, -size * 0.55, size * 0.62], [size * 0.5, -size * 0.55, size * 0.62], [0.0, -size * 0.9, size * 0.7], [0.0, -size * 0.45, size * 0.66]]
	for b in blobs:
		canvas.draw_circle(base + Vector2(b[0], b[1]), b[2] + 1.5, LEAF_OUTLINE)
	for b in blobs:
		canvas.draw_circle(base + Vector2(b[0], b[1]), b[2], tones[0])
	for b in blobs:
		canvas.draw_circle(base + Vector2(b[0] - 1.0, b[1] - 2.0), b[2] - 2.0, tones[1])
	canvas.draw_circle(base + Vector2(-size * 0.3, -size * 1.05), maxf(size * 0.25, 2.0), tones[2])
	canvas.draw_circle(base + Vector2(-size * 0.75, -size * 0.7), maxf(size * 0.16, 1.5), tones[2])
	for k in 6:
		var p := base + Vector2(-size + float((seed * (k + 3)) % int(size * 2)), -size * 1.3 + float(((seed >> 2) * (k + 1)) % int(size * 1.2)))
		canvas.draw_rect(Rect2(p.round(), Vector2(2, 1)), tones[2] if k % 2 else tones[0].darkened(0.15))
	if flowers.a > 0.0:
		for k in int(size * 0.8):
			var p := base + Vector2(-size * 0.9 + float((seed * (k + 5)) % int(size * 1.8)), -size * 1.35 + float(((seed >> 3) * (k + 2)) % int(size * 1.15)))
			p = p.round()
			canvas.draw_rect(Rect2(p, Vector2(2, 2)), flowers)
			canvas.draw_rect(Rect2(p, Vector2(1, 1)), flowers.lightened(0.35))

## Canteiro de flores com bordinha de tijolos; `bloom` 0–1 abre as flores.
static func draw_flower_bed(canvas: CanvasItem, rect: Rect2, bloom: float, seed: int) -> void:
	canvas.draw_rect(rect.grow(1), Color(0.12, 0.16, 0.1, 0.2))
	canvas.draw_rect(rect, Color("a5583e"))
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), Color("cf7c58"))
	var soil := rect.grow(-2)
	canvas.draw_rect(soil, Color("6f523a"))
	canvas.draw_rect(Rect2(soil.position, Vector2(soil.size.x, 1)), Color("5a412e"))
	var x := soil.position.x + 3.0
	var k := 0
	while x < soil.end.x - 2.0:
		var y := soil.position.y + soil.size.y * 0.5
		canvas.draw_rect(Rect2(x - 2, y - 1, 5, 3), Color("4b8550"))
		canvas.draw_rect(Rect2(x, y - 4, 1, 4), Color("3a6d43"))
		var opened := float((seed + k * 37) % 100) / 100.0 < bloom
		var color: Color = FLOWER_COLORS[(seed + k) % FLOWER_COLORS.size()]
		if opened:
			canvas.draw_rect(Rect2(x - 1, y - 6, 3, 3), color)
			canvas.draw_rect(Rect2(x, y - 5, 1, 1), Color("f6e27a") if color != FLOWER_COLORS[0] else Color("c9752f"))
		else:
			canvas.draw_rect(Rect2(x, y - 5, 1, 2), Color("8fbf68"))
		x += 6.0
		k += 1

## Uma flor ou um tufinho de 3 flores no gramado.
static func draw_ground_flower(canvas: CanvasItem, point: Vector2, color: Color, cluster: bool) -> void:
	var spots := [Vector2.ZERO, Vector2(4, 2), Vector2(-3, 3)] if cluster else [Vector2.ZERO]
	for s in spots:
		var p: Vector2 = point + s
		canvas.draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 4)), Color("4e8d52"))
		canvas.draw_rect(Rect2(p + Vector2(1, 3), Vector2(2, 1)), Color("5c9b57"))
		canvas.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 3)), color)
		canvas.draw_rect(Rect2(p, Vector2(1, 1)), color.lightened(0.4) if color.v < 0.85 else Color("e2a44a"))

## Capim alto: lâminas finas inclinadas em dois tons.
static func draw_tall_grass(canvas: CanvasItem, base: Vector2, seed: int, grass: Color) -> void:
	var dark := grass.darkened(0.28)
	var light := grass.lightened(0.18)
	for k in 6:
		var x := float(k * 2 - 6)
		var h := 6.0 + float((seed >> k) % 6)
		var lean := float(((seed >> (k + 2)) % 5) - 2)
		canvas.draw_line(base + Vector2(x, 0), base + Vector2(x + lean, -h), dark if k % 2 == 0 else light, 1)
	canvas.draw_rect(Rect2(base + Vector2(-7, 0), Vector2(14, 1)), Color(dark, 0.6))

## Pedra solta com luz no topo e um pouco de musgo.
static func draw_stone(canvas: CanvasItem, center: Vector2, size: float, seed: int) -> void:
	var w := size * 2.0
	var h := size * 1.3
	shadow(canvas, center + Vector2(1, h * 0.35), Vector2(size + 2, 2.5), 0.25)
	canvas.draw_rect(Rect2(center + Vector2(-w * 0.5, -h * 0.6), Vector2(w, h)).grow(1), STONE_DARK.darkened(0.25))
	canvas.draw_rect(Rect2(center + Vector2(-w * 0.5, -h * 0.6), Vector2(w, h)), STONE)
	canvas.draw_rect(Rect2(center + Vector2(-w * 0.5, -h * 0.6), Vector2(w - 2, 2)), STONE_LIGHT)
	canvas.draw_rect(Rect2(center + Vector2(-w * 0.5, h * 0.4 - 1), Vector2(w, 1)), STONE_DARK)
	if seed % 2 == 0:
		canvas.draw_rect(Rect2(center + Vector2(w * 0.5 - 4, -h * 0.6), Vector2(3, 1)), Color("6e9b55"))

## Cogumelos na sombra das árvores.
static func draw_mushrooms(canvas: CanvasItem, base: Vector2, seed: int) -> void:
	var caps := [Color("c4553d"), Color("b98a55"), Color("e2d6b8")]
	for k in 1 + seed % 3:
		var p := base + Vector2(k * 5 - 4, (k % 2) * 2)
		var cap: Color = caps[(seed + k) % caps.size()]
		canvas.draw_rect(Rect2(p + Vector2(0, -3), Vector2(2, 3)), Color("efe6cf"))
		canvas.draw_rect(Rect2(p + Vector2(-2, -6), Vector2(6, 3)), cap)
		canvas.draw_rect(Rect2(p + Vector2(-1, -7), Vector2(4, 1)), cap.lightened(0.15))
		if cap == caps[0]:
			canvas.draw_rect(Rect2(p + Vector2(0, -5), Vector2(1, 1)), Color.WHITE)

## Cerca baixa de madeira (horizontal) de `from` até `to`.
static func draw_fence(canvas: CanvasItem, from: Vector2, to: Vector2) -> void:
	var length := to.x - from.x
	canvas.draw_rect(Rect2(from + Vector2(0, 1), Vector2(length, 2)), Color(0.1, 0.16, 0.1, 0.22))
	for y in [-9.0, -5.0]:
		canvas.draw_rect(Rect2(from + Vector2(0, y - 1), Vector2(length, 4)), EcoTheme.WOOD_OUTLINE)
		canvas.draw_rect(Rect2(from + Vector2(0, y), Vector2(length, 2)), Color("b58a55"))
		canvas.draw_rect(Rect2(from + Vector2(0, y), Vector2(length, 1)), Color("d8b47a"))
	var posts: Array[float] = []
	var x := 0.0
	while x < length - 4.0:
		posts.append(x)
		x += 12.0
	posts.append(length)
	for px in posts:
		var post := Rect2(from + Vector2(px - 2.0, -13), Vector2(4, 14))
		canvas.draw_rect(post.grow(1), EcoTheme.WOOD_OUTLINE)
		canvas.draw_rect(post, Color("9c7244"))
		canvas.draw_rect(Rect2(post.position, Vector2(1, post.size.y)), Color("c49860"))
		canvas.draw_rect(Rect2(post.position + Vector2(0, -1), Vector2(4, 1)), Color("c49860"))

## Caixote de madeira com tábuas e travessa.
static func draw_crate(canvas: CanvasItem, base: Vector2, stacked: bool = false) -> void:
	shadow(canvas, base + Vector2(1, 0), Vector2(10, 3), 0.3)
	var boxes := [Rect2(base + Vector2(-8, -12), Vector2(16, 12))]
	if stacked:
		boxes.append(Rect2(base + Vector2(-6, -23), Vector2(13, 11)))
	for box: Rect2 in boxes:
		canvas.draw_rect(box.grow(1), EcoTheme.WOOD_OUTLINE)
		canvas.draw_rect(box, Color("b07c48"))
		canvas.draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color("d1a066"))
		canvas.draw_rect(Rect2(box.position.x, box.get_center().y, box.size.x, 1), Color("8a5a33"))
		canvas.draw_line(box.position + Vector2(1, box.size.y - 1), box.position + Vector2(box.size.x - 1, 2), Color("8a5a33"), 1)
		canvas.draw_rect(Rect2(box.position, Vector2(2, box.size.y)), Color("8a5a33"))
		canvas.draw_rect(Rect2(box.end.x - 2, box.position.y, 2, box.size.y), Color("8a5a33"))

## Vaso de barro com planta ou flores.
static func draw_pot(canvas: CanvasItem, base: Vector2, flowers: Color) -> void:
	shadow(canvas, base, Vector2(6, 2), 0.3)
	canvas.draw_rect(Rect2(base + Vector2(-4, -7), Vector2(8, 7)).grow(1), Color("5c2f1e"))
	canvas.draw_rect(Rect2(base + Vector2(-4, -7), Vector2(8, 7)), Color("c4704f"))
	canvas.draw_rect(Rect2(base + Vector2(-5, -9), Vector2(10, 2)), Color("d98a63"))
	canvas.draw_rect(Rect2(base + Vector2(-3, -6), Vector2(1, 5)), Color("e3a07a"))
	canvas.draw_circle(base + Vector2(-2, -12), 3.0, Color("4b8550"))
	canvas.draw_circle(base + Vector2(2, -13), 3.0, Color("5f9d55"))
	canvas.draw_circle(base + Vector2(0, -15), 2.5, Color("78b264"))
	if flowers.a > 0.0:
		for p in [Vector2(-3, -15), Vector2(2, -17), Vector2(3, -12)]:
			canvas.draw_rect(Rect2(base + p, Vector2(2, 2)), flowers)

# --- Painel do rio -----------------------------------------------------------------------

## Quadro de projeto da passagem num cavalete de madeira: planta com rio, margens, trechos
## S–N–V, régua e bilhete preso. `point` é o pé (mesmo ponto de interação de antes).
static func draw_project_board(canvas: CanvasItem, point: Vector2) -> void:
	var o := EcoTheme.WOOD_OUTLINE
	var p := point
	shadow(canvas, p + Vector2(0, 18), Vector2(30, 5), 0.32)
	# Pernas do cavalete e travessa.
	for x in [-23.0, 19.0]:
		var leg := Rect2(p + Vector2(x, -12), Vector2(4, 30))
		canvas.draw_rect(leg.grow(1), o)
		canvas.draw_rect(leg, EcoTheme.WOOD_SHADOW)
		canvas.draw_rect(Rect2(leg.position, Vector2(2, leg.size.y)), EcoTheme.WOOD)
	canvas.draw_rect(Rect2(p + Vector2(-21, 7), Vector2(42, 4)).grow(1), o)
	canvas.draw_rect(Rect2(p + Vector2(-21, 7), Vector2(42, 3)), EcoTheme.WOOD_LIGHT)
	# Tábua de cima (telhadinho) e moldura.
	var frame := Rect2(p + Vector2(-29, -48), Vector2(58, 42))
	canvas.draw_rect(frame.grow(1), o)
	canvas.draw_rect(frame, EcoTheme.WOOD)
	canvas.draw_rect(Rect2(frame.position, Vector2(frame.size.x, 1)), EcoTheme.WOOD_HIGHLIGHT)
	canvas.draw_rect(Rect2(frame.position.x, frame.end.y - 2, frame.size.x, 2), EcoTheme.WOOD_SHADOW)
	var cap := Rect2(p + Vector2(-33, -53), Vector2(66, 5))
	canvas.draw_rect(cap.grow(1), o)
	canvas.draw_rect(cap, EcoTheme.WOOD_LIGHT)
	canvas.draw_rect(Rect2(cap.position, Vector2(cap.size.x, 1)), EcoTheme.WOOD_HIGHLIGHT)
	canvas.draw_rect(Rect2(cap.position.x, cap.end.y - 1, cap.size.x, 1), EcoTheme.WOOD_SHADOW)
	# Folha da planta (papel com sombra).
	var paper := Rect2(frame.position + Vector2(4, 4), Vector2(50, 31))
	canvas.draw_rect(Rect2(paper.position + Vector2(1, 1), paper.size), Color(0, 0, 0, 0.25))
	canvas.draw_rect(paper, Color("f1e8cb"))
	canvas.draw_rect(Rect2(paper.position.x, paper.end.y - 1, paper.size.x, 1), Color("d7caa3"))
	# Terreno: duas margens verdes e o rio azul com correnteza.
	canvas.draw_rect(Rect2(paper.position + Vector2(1, 1), Vector2(28, 29)), Color("d4e3b2"))
	canvas.draw_rect(Rect2(paper.position + Vector2(39, 1), Vector2(10, 29)), Color("d4e3b2"))
	var river := Rect2(paper.position + Vector2(29, 1), Vector2(10, 29))
	canvas.draw_rect(Rect2(river.position + Vector2(-1, 0), Vector2(1, river.size.y)), Color("e2cf97"))
	canvas.draw_rect(Rect2(river.end.x, river.position.y, 1, river.size.y), Color("e2cf97"))
	canvas.draw_rect(river, Color("5f9fc0"))
	for k in 4:
		canvas.draw_rect(Rect2(river.position + Vector2(2 + (k % 2) * 4, 3 + k * 7), Vector2(3, 1)), Color("b6dcea"))
	# Trechos: S → N (terra, tracejado) e N → V (ponte de tábuas sobre o rio).
	var s := paper.position + Vector2(7, 22)
	var n := paper.position + Vector2(20, 10)
	var v := paper.position + Vector2(44, 19)
	_dashed(canvas, s, n, Color("8a5a33"))
	var bridge_y := roundf((n.y + v.y) * 0.5)
	canvas.draw_rect(Rect2(n.x, n.y, 1, 1), Color("8a5a33"))
	_dashed(canvas, n, Vector2(river.position.x - 1, bridge_y), Color("8a5a33"))
	canvas.draw_rect(Rect2(river.position.x - 1, bridge_y - 2, river.size.x + 2, 4), Color("a8743f"))
	for x in range(int(river.position.x), int(river.end.x), 2):
		canvas.draw_rect(Rect2(x, bridge_y - 2, 1, 4), Color("cf9a5c"))
	_dashed(canvas, Vector2(river.end.x + 1, bridge_y), v, Color("8a5a33"))
	# Nós com letras de pixel.
	_node(canvas, s, "S", Color("5f9a4f"))
	_node(canvas, n, "N", Color("f6f0dc"))
	_node(canvas, v, "V", Color("e8c14b"))
	# Régua de medição presa embaixo da folha.
	var ruler := Rect2(frame.position + Vector2(4, 36), Vector2(50, 3))
	canvas.draw_rect(ruler.grow(1), o)
	canvas.draw_rect(ruler, Color("e9d48d"))
	for k in range(0, 50, 4):
		canvas.draw_rect(Rect2(ruler.position + Vector2(k, 0), Vector2(1, 2 if k % 8 == 0 else 1)), Color("5c3a21"))
	# Bilhete amarelo com alfinete vermelho e pregos de latão nos cantos.
	var note := Rect2(paper.end + Vector2(-11, -32), Vector2(10, 9))
	canvas.draw_rect(Rect2(note.position + Vector2(1, 1), note.size), Color(0, 0, 0, 0.2))
	canvas.draw_rect(note, Color("f6e27a"))
	for k in 3:
		canvas.draw_rect(Rect2(note.position + Vector2(2, 3 + k * 2), Vector2(6 - k, 1)), Color("b89a3a"))
	canvas.draw_rect(Rect2(note.position + Vector2(4, -1), Vector2(2, 2)), Color("c4432f"))
	for nail in [frame.position + Vector2(1, 1), Vector2(frame.end.x - 3, frame.position.y + 1), Vector2(frame.position.x + 1, frame.end.y - 4), Vector2(frame.end.x - 3, frame.end.y - 4)]:
		canvas.draw_rect(Rect2(nail, Vector2(2, 2)), EcoTheme.BRASS)
		canvas.draw_rect(Rect2(nail, Vector2(1, 1)), EcoTheme.BRASS_LIGHT)

static func _dashed(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color) -> void:
	var length := a.distance_to(b)
	var count := int(length / 3.0)
	for i in count:
		if i % 2 == 0:
			canvas.draw_rect(Rect2(a.lerp(b, float(i) / maxf(count, 1)).round(), Vector2(2, 1)), color)

## Letras 3×5 em pixel (S, N, V) dentro de um círculo.
const GLYPHS := {"S": ["111", "100", "111", "001", "111"], "N": ["101", "111", "111", "111", "101"], "V": ["101", "101", "101", "101", "010"]}

static func _node(canvas: CanvasItem, center: Vector2, letter: String, fill: Color) -> void:
	var c := center.round()
	canvas.draw_rect(Rect2(c + Vector2(-3, -4), Vector2(7, 8)), EcoTheme.WOOD_OUTLINE)
	canvas.draw_rect(Rect2(c + Vector2(-4, -3), Vector2(9, 6)), EcoTheme.WOOD_OUTLINE)
	canvas.draw_rect(Rect2(c + Vector2(-2, -3), Vector2(5, 6)), fill)
	canvas.draw_rect(Rect2(c + Vector2(-3, -2), Vector2(7, 4)), fill)
	var ink := Color("24402f") if fill.v > 0.7 else Color("fbf2d9")
	var rows: Array = GLYPHS[letter]
	for y in rows.size():
		for x in 3:
			if rows[y][x] == "1":
				canvas.draw_rect(Rect2(c + Vector2(x - 1, y - 2), Vector2(1, 1)), ink)

# --- Fauna e festa -----------------------------------------------------------------------

## Espécies de pássaro: corpo, barriga, cabeça e bico.
const BIRDS := [
	{"body": Color("8a6a4a"), "belly": Color("d98a43"), "head": Color("8a6a4a"), "beak": Color("e2b84a")}, # sabiá-laranjeira
	{"body": Color("7a6436"), "belly": Color("f2d23c"), "head": Color("2a2a2a"), "beak": Color("2a2a2a")}, # bem-te-vi
	{"body": Color("6f8eae"), "belly": Color("a9c3d8"), "head": Color("7f9fbd"), "beak": Color("3b3b3b")}, # sanhaço
	{"body": Color("9a7a52"), "belly": Color("e8dcc0"), "head": Color("b04b32"), "beak": Color("3b3b3b")}, # tico-tico
]

## Pássaro pousado (8×7 px). `facing` 1 = direita. `peck` abaixa a cabeça.
static func draw_bird_perched(canvas: CanvasItem, foot: Vector2, species: int, facing: int, peck: bool) -> void:
	var c: Dictionary = BIRDS[species % BIRDS.size()]
	var f := float(facing)
	var p := foot.round()
	var o := Color("2b2118")
	canvas.draw_rect(Rect2(p + Vector2(-3, -5), Vector2(7, 5)), o)
	canvas.draw_rect(Rect2(p + Vector2(-2, -5), Vector2(5, 4)), c.body)
	canvas.draw_rect(Rect2(p + Vector2(-1 + f, -3), Vector2(3, 2)), c.belly)
	canvas.draw_rect(Rect2(p + Vector2(-f * 4 - (1 if f > 0 else 0), -5), Vector2(2, 2)), c.body.darkened(0.2))
	var head := p + (Vector2(f * 3, -4) if peck else Vector2(f * 2, -7))
	canvas.draw_rect(Rect2(head + Vector2(-2, -1), Vector2(4, 4)), o)
	canvas.draw_rect(Rect2(head + Vector2(-1, 0), Vector2(3, 3)) if f > 0 else Rect2(head + Vector2(-2, 0), Vector2(3, 3)), c.head)
	if species % BIRDS.size() == 1:
		canvas.draw_rect(Rect2(head + Vector2(-1 if f > 0 else -2, 1), Vector2(3, 1)), Color("f4f1e4"))
	canvas.draw_rect(Rect2(head + Vector2(f * 2 + (0 if f > 0 else -1), 1), Vector2(2, 1)), c.beak)
	canvas.draw_rect(Rect2(head + Vector2(f * 1 if f > 0 else -1, 0), Vector2(1, 1)), Color("111111"))
	canvas.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(1, 1)), Color("4a3a2a"))
	canvas.draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 1)), Color("4a3a2a"))

## Pássaro em voo: três quadros de asa (0 alto, 1 meio, 2 baixo).
static func draw_bird_flying(canvas: CanvasItem, center: Vector2, species: int, facing: int, frame: int, with_shadow: float = 0.0) -> void:
	var c: Dictionary = BIRDS[species % BIRDS.size()]
	var p := center.round()
	var f := float(facing)
	if with_shadow > 0.0:
		canvas.draw_rect(Rect2(p + Vector2(-3, with_shadow), Vector2(6, 2)), Color(0.08, 0.14, 0.1, 0.16))
	var o := Color("2b2118")
	canvas.draw_rect(Rect2(p + Vector2(-3, -1), Vector2(7, 3)), o)
	canvas.draw_rect(Rect2(p + Vector2(-2, -1), Vector2(5, 2)), c.body)
	canvas.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), c.belly)
	canvas.draw_rect(Rect2(p + Vector2(f * 3 + (0 if f > 0 else -1), -1), Vector2(2, 2)), c.head)
	canvas.draw_rect(Rect2(p + Vector2(f * 5 + (0 if f > 0 else -1), 0), Vector2(1, 1)), c.beak)
	var wing: Color = (c.body as Color).darkened(0.15)
	match frame % 3:
		0:
			canvas.draw_rect(Rect2(p + Vector2(-2, -4), Vector2(2, 3)), wing)
			canvas.draw_rect(Rect2(p + Vector2(1, -5), Vector2(2, 4)), wing)
		1:
			canvas.draw_rect(Rect2(p + Vector2(-5, -1), Vector2(4, 1)), wing)
			canvas.draw_rect(Rect2(p + Vector2(2, -1), Vector2(4, 1)), wing)
		_:
			canvas.draw_rect(Rect2(p + Vector2(-2, 2), Vector2(2, 3)), wing)
			canvas.draw_rect(Rect2(p + Vector2(1, 2), Vector2(2, 3)), wing)

## Borboleta: asas abertas (frame par) ou fechadas.
static func draw_butterfly(canvas: CanvasItem, center: Vector2, color: Color, frame: int) -> void:
	var p := center.round()
	canvas.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color("2b2118"))
	if frame % 2 == 0:
		canvas.draw_rect(Rect2(p + Vector2(-3, -2), Vector2(3, 2)), color)
		canvas.draw_rect(Rect2(p + Vector2(1, -2), Vector2(3, 2)), color)
		canvas.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(2, 2)), color.darkened(0.15))
		canvas.draw_rect(Rect2(p + Vector2(1, 0), Vector2(2, 2)), color.darkened(0.15))
	else:
		canvas.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(1, 3)), color)
		canvas.draw_rect(Rect2(p + Vector2(1, -3), Vector2(1, 3)), color)

## Mastro das bandeirinhas.
static func draw_pole(canvas: CanvasItem, foot: Vector2, height: float) -> void:
	shadow(canvas, foot, Vector2(4, 1.5), 0.3)
	canvas.draw_rect(Rect2(foot + Vector2(-2, -height), Vector2(4, height)).grow(1), EcoTheme.WOOD_OUTLINE)
	canvas.draw_rect(Rect2(foot + Vector2(-2, -height), Vector2(4, height)), EcoTheme.WOOD)
	canvas.draw_rect(Rect2(foot + Vector2(-2, -height), Vector2(1, height)), EcoTheme.WOOD_HIGHLIGHT)

## Cordão de bandeirinhas juninas entre dois mastros, com leve balanço.
static func draw_bunting(canvas: CanvasItem, a: Vector2, b: Vector2, sway: float) -> void:
	var colors := [Color("e06b5a"), Color("f2c94c"), Color("5fae4c"), Color("4f8fc4"), Color("f4f1e4"), Color("c36fb0")]
	var count := int(a.distance_to(b) / 7.0)
	var prev := a
	for i in range(1, count + 1):
		var t := float(i) / count
		var sag := sin(t * PI) * (9.0 + sway)
		var point := a.lerp(b, t) + Vector2(0, sag)
		canvas.draw_line(prev, point, Color("5c4630"), 1)
		if i < count:
			var color: Color = colors[i % colors.size()]
			var flutter := roundf(sin(sway * 2.0 + i) * 0.8)
			canvas.draw_colored_polygon(PackedVector2Array([point + Vector2(-2.5, 0), point + Vector2(2.5, 0), point + Vector2(flutter, 6)]), color)
		prev = point
