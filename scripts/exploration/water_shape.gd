class_name WaterShape
extends RefCounted
## Contorno orgânico de um corpo d'água em degraus de pixel art: uma faixa
## [esquerda, direita) por linha de ROW px. A mesma forma define a colisão, a
## margem desenhada no cenário estático e a máscara (gerada uma vez e cacheada)
## que recorta a água animada do shader.
const ROW := 8
const TEXEL := 2
const PAD := 4.0
const DEPTH_TEXELS := 12.0
const SAND := Color("dcb672")
const SAND_LIGHT := Color("ead08f")
const SAND_DARK := Color("c49a5a")
const BANK := Color("6b4f33")
const BANK_DARK := Color("4b3725")
const PEBBLES := [Color("a39a86"), Color("8a7f6c"), Color("c9bfa6")]
static var _masks := {}
var key := ""
var top := 0.0
var spans: Array[Vector2] = []
var flow: Array[float] = []
var closed := true
var bounds := Rect2()

## segments: lista de [y, esquerda, direita, (correnteza)] — cada um vale até o próximo.
static func build(shape_key: String, from_y: float, to_y: float, segments: Array, is_closed: bool) -> WaterShape:
	var shape := WaterShape.new()
	shape.key = shape_key
	shape.top = from_y
	shape.closed = is_closed
	var index := 0
	var y := from_y
	var min_x := INF
	var max_x := -INF
	while y < to_y:
		while index + 1 < segments.size() and float(segments[index + 1][0]) <= y:
			index += 1
		var segment: Array = segments[index]
		shape.spans.append(Vector2(segment[1], segment[2]))
		shape.flow.append(float(segment[3]) if segment.size() > 3 else 1.0)
		min_x = minf(min_x, segment[1])
		max_x = maxf(max_x, segment[2])
		y += ROW
	var pad_y := PAD if is_closed else 0.0
	shape.bounds = Rect2(min_x - PAD, from_y - pad_y, max_x - min_x + PAD * 2, shape.spans.size() * ROW + pad_y * 2)
	return shape

func row_of(y: float) -> int:
	return int(floorf((y - top) / ROW))

func span_at(y: float) -> Vector2:
	var row := row_of(y)
	if row < 0 or row >= spans.size():
		return Vector2.ZERO
	return spans[row]

func contains(point: Vector2) -> bool:
	var span := span_at(point.y)
	return point.x >= span.x and point.x < span.y

## Retângulo que envolve a parte de `body` que está sobre a água (vazio se nenhuma).
func overlap(body: Rect2) -> Rect2:
	var result := Rect2()
	var found := false
	var first := maxi(row_of(body.position.y), 0)
	var last := mini(row_of(body.end.y - 0.001), spans.size() - 1)
	for row in range(first, last + 1):
		var span := spans[row]
		var row_rect := Rect2(span.x, top + row * ROW, span.y - span.x, ROW).intersection(body)
		if row_rect.has_area():
			result = row_rect if not found else result.merge(row_rect)
			found = true
	return result

func intersects(body: Rect2) -> bool:
	return overlap(body).has_area()

## Máscara RGBA8, 1 texel = TEXEL px: R = água, G = profundidade (distância à
## margem), B = correnteza. Calculada uma vez por forma e guardada em cache.
func mask() -> ImageTexture:
	if _masks.has(key):
		return _masks[key]
	var width := int(bounds.size.x / TEXEL)
	var height := int(bounds.size.y / TEXEL)
	var inside := PackedByteArray()
	inside.resize(width * height)
	var distance := PackedFloat32Array()
	distance.resize(width * height)
	for j in height:
		var wy := bounds.position.y + (j + 0.5) * TEXEL
		var span := span_at(wy)
		for i in width:
			var wx := bounds.position.x + (i + 0.5) * TEXEL
			var wet := wx >= span.x and wx < span.y
			inside[j * width + i] = 1 if wet else 0
			distance[j * width + i] = 1e6 if wet else 0.0
	# Distância chanfrada em duas passadas. Fora da imagem não conta como margem,
	# para que o rio continue além das bordas do mapa.
	var diagonal := 1.41
	for j in height:
		for i in width:
			var k := j * width + i
			var d := distance[k]
			if d == 0.0: continue
			if i > 0: d = minf(d, distance[k - 1] + 1)
			if j > 0:
				d = minf(d, distance[k - width] + 1)
				if i > 0: d = minf(d, distance[k - width - 1] + diagonal)
				if i < width - 1: d = minf(d, distance[k - width + 1] + diagonal)
			distance[k] = d
	for j in range(height - 1, -1, -1):
		for i in range(width - 1, -1, -1):
			var k := j * width + i
			var d := distance[k]
			if d == 0.0: continue
			if i < width - 1: d = minf(d, distance[k + 1] + 1)
			if j < height - 1:
				d = minf(d, distance[k + width] + 1)
				if i < width - 1: d = minf(d, distance[k + width + 1] + diagonal)
				if i > 0: d = minf(d, distance[k + width - 1] + diagonal)
			distance[k] = d
	var data := PackedByteArray()
	data.resize(width * height * 4)
	for j in height:
		var row_flow := flow[clampi(row_of(bounds.position.y + (j + 0.5) * TEXEL), 0, flow.size() - 1)]
		for i in width:
			var k := j * width + i
			data[k * 4] = 255 if inside[k] else 0
			data[k * 4 + 1] = int(clampf(distance[k] / DEPTH_TEXELS, 0.0, 1.0) * 255.0) if inside[k] else 0
			data[k * 4 + 2] = int(row_flow * 255.0)
			data[k * 4 + 3] = 255
	var texture := ImageTexture.create_from_image(Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data))
	_masks[key] = texture
	return texture

static func _noise(a: int, b: int) -> int:
	return absi((a * 73856093) ^ (b * 19349663)) % 97

## Areia amarelo-alaranjada com seixos, barranco escuro e degraus de terra
## onde a água se alarga. Desenhado no cenário estático (em cache).
func draw_banks(canvas: CanvasItem, tint: Callable = Callable()) -> void:
	var rows := spans.size()
	for row in range(-2 if closed else 0, rows + (2 if closed else 0)):
		var span := spans[clampi(row, 0, rows - 1)]
		var y := top + row * ROW
		var extra := 14.0 + 4.0 * float(_noise(row / 2, 3) % 3)
		var left := span.x - extra
		var right := span.y + 14.0 + 4.0 * float(_noise(row / 2, 7) % 3)
		if row < 0 or row >= rows:
			var inset := 12.0 if row == -2 or row == rows + 1 else 4.0
			left += inset
			right -= inset
		var sand := _tinted(SAND, y, tint)
		canvas.draw_rect(Rect2(left, y, right - left, ROW), sand)
		if _noise(row, 11) % 3 == 0:
			canvas.draw_rect(Rect2(left + 2, y + 2, 4, 2), _tinted(SAND_LIGHT, y, tint))
		if _noise(row, 13) % 4 == 0:
			canvas.draw_rect(Rect2(right - 6, y + 4, 4, 2), _tinted(SAND_DARK, y, tint))
		# Seixos na areia, dos dois lados.
		if _noise(row, 17) % 5 == 0:
			canvas.draw_rect(Rect2(left + 3, y + 3, 3, 2), PEBBLES[_noise(row, 19) % 3])
		if _noise(row, 23) % 6 == 0:
			canvas.draw_rect(Rect2(right - 5, y + 1, 2, 2), PEBBLES[_noise(row, 29) % 3])
	for row in rows:
		var span := spans[row]
		var y := top + row * ROW
		canvas.draw_rect(Rect2(span.x - 4, y, span.y - span.x + 8, ROW), BANK)
		var previous := spans[row - 1] if row > 0 else (Vector2(span.y, span.y) if closed else span)
		# Onde a água se alarga, o barranco aparece como um degrau mais escuro.
		if previous.x > span.x:
			canvas.draw_rect(Rect2(span.x - 4, y - 4, previous.x - span.x + 4, 4), BANK_DARK)
		if previous.y < span.y:
			canvas.draw_rect(Rect2(previous.y, y - 4, span.y - previous.y + 4, 4), BANK_DARK)
	if closed:
		var last := spans[rows - 1]
		canvas.draw_rect(Rect2(last.x - 4, top + rows * ROW, last.y - last.x + 8, 4), BANK)
	for row in rows:
		var span := spans[row]
		canvas.draw_rect(Rect2(span.x, top + row * ROW, span.y - span.x, ROW), Color("5f9fb0"))

func _tinted(color: Color, y: float, tint: Callable) -> Color:
	return tint.call(color, y) if tint.is_valid() else color
