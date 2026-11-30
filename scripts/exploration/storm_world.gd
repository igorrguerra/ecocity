class_name StormWorld
extends VillageWorld
## Vila do Ipê durante a Grande Chuva. Herda o cenário inteiro de VillageWorld
## (casas, ruas, árvores, rio orgânico, ruínas e ponte) e só acrescenta camadas
## próprias por cima do chão, sem redesenhar o cenário estático:
## - FloodLayer: cheia que sobe e RECUA seguindo o contorno do rio (WaterShape),
##   linha a linha com bordas irregulares, espuma e marola; a maré do ecoponto e a
##   cheia do clímax (surge) que bate nas raízes; depois do recuo, chão molhado,
##   pocinhas e galhos que somem aos poucos. Nada disso muda colisões.
## - BankRoots: raízes expostas da mata preservada segurando o barranco (estáticas,
##   desenhadas uma vez).
## - Rainbow: arco-íris ancorado no mundo, suave e aditivo, atrás de personagens e
##   props, com reflexo no rio.
## Faixas do ecoponto: até onde (x) a água chega em cada maré (0 = seco).
const ECO_FLOOD_X := [962.0, 922.0, 882.0, 842.0]
const ECO_FLOOD_Y := Vector2(770, 902)
const FLOOD_WIDTH := 16.0
## Cheia do clímax: trecho da margem oeste junto à mata preservada, e o trecho sem
## mata (ao sul da ponte) onde um pouco de terra desliza para a água.
const SURGE_Y := Vector2(232, 496)
const SURGE_WIDTH := 22.0
const BARE_BANK_Y := Vector2(628, 692)
## Árvores da mata da margem (VillageWorld.TREES) cujas raízes seguram o barranco.
const BANK_TREES := [Vector2(896, 256), Vector2(944, 352), Vector2(864, 384)]
## Arco-íris: centro e raio no mundo (nasce atrás do rio e desce para o norte-leste).
const RAINBOW_CENTER := Vector2(1240, 780)
const RAINBOW_RADIUS := 440.0
const RAINBOW_MAX_ALPHA := 0.24
const WATER := Color(0.36, 0.56, 0.66, 0.72)
const MUDDY := Color(0.52, 0.47, 0.34, 0.78)
const FOAM := Color(0.88, 0.93, 0.92, 0.85)
## 0 = rio normal, 1 = cheia máxima (água rasa nas margens).
var flood := 0.0
## Cheia do clímax junto à mata (0–1), animada na cena da ponte.
var surge := 0.0
## Correnteza: 0 = normal, 1 = tempestade.
var agitation := 0.0
## Maré do ecoponto (0–3) e o valor animado que a acompanha (sobe e recua devagar).
var eco_band := 0
var eco_shown := 0.0
## Chão molhado deixado pela cheia (1 logo após o recuo, some até 0).
var wet_mark := 0.0
## Arco-íris (0–1, multiplicado por RAINBOW_MAX_ALPHA).
var rainbow := 0.0
var flood_layer: Node2D
var roots_layer: Node2D
var rainbow_layer: Node2D
var clock := 0.0
var last_wave := -1
var roots_draws := 0
## Maior alcance que a cheia teve (o chão molhado fica até onde a água chegou).
var max_reach := 0.0

func _ready() -> void:
	super._ready()
	flood_layer = Node2D.new()
	flood_layer.name = "FloodLayer"
	flood_layer.draw.connect(_draw_flood)
	add_child(flood_layer)
	# Entre a água animada e a ponte/deque: a passagem fica por cima da cheia.
	move_child(flood_layer, water_overlay.get_index())
	roots_layer = Node2D.new()
	roots_layer.name = "BankRoots"
	roots_layer.draw.connect(_draw_roots)
	add_child(roots_layer)
	move_child(roots_layer, flood_layer.get_index())
	rainbow_layer = Node2D.new()
	rainbow_layer.name = "Rainbow"
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rainbow_layer.material = additive
	rainbow_layer.draw.connect(_draw_rainbow)
	rainbow_layer.visible = false
	add_child(rainbow_layer)
	set_agitation(agitation)

func set_agitation(value: float) -> void:
	agitation = clampf(value, 0.0, 1.0)
	if is_instance_valid(river_water):
		river_water.set_param("speed", 38.0 + 52.0 * agitation)
		river_water.set_param("wake_length", 30.0 + 26.0 * agitation)

func set_flood(value: float) -> void:
	var before := flood
	flood = clampf(value, 0.0, 1.0)
	max_reach = maxf(max_reach, flood)
	# Água baixando: o chão por onde ela passou fica molhado por um tempo.
	if flood < before and before > 0.05:
		wet_mark = maxf(wet_mark, before)
	if is_instance_valid(flood_layer):
		flood_layer.queue_redraw()

func set_surge(value: float) -> void:
	surge = clampf(value, 0.0, 1.0)
	if is_instance_valid(flood_layer):
		flood_layer.queue_redraw()

func set_rainbow(value: float) -> void:
	rainbow = clampf(value, 0.0, 1.0)
	if is_instance_valid(rainbow_layer):
		rainbow_layer.visible = rainbow > 0.0
		rainbow_layer.queue_redraw()

## Fim da chuva: tudo recua para o leito normal (a maré do ecoponto também).
func recede() -> void:
	if eco_band > 0 or eco_shown > 0.0:
		wet_mark = maxf(wet_mark, 1.0)
	eco_band = 0
	set_surge(0.0)

## Estado final (save concluído): sem cheia, sem chão molhado.
func clear_flood() -> void:
	flood = 0.0
	surge = 0.0
	eco_band = 0
	eco_shown = 0.0
	wet_mark = 0.0
	max_reach = 0.0
	if is_instance_valid(flood_layer):
		flood_layer.queue_redraw()

## Nada da cheia aparece (nível 0 e sem marcas).
func flood_idle() -> bool:
	return flood <= 0.0 and surge <= 0.0 and eco_shown <= 0.0 and wet_mark <= 0.0

func _process(delta: float) -> void:
	clock += delta
	var target := float(eco_band)
	if not is_equal_approx(eco_shown, target):
		eco_shown = move_toward(eco_shown, target, delta * 0.8)
		flood_layer.queue_redraw()
	if wet_mark > 0.0 and flood <= 0.0 and eco_shown <= 0.0:
		# O chão molhado seca em cerca de um minuto.
		wet_mark = maxf(0.0, wet_mark - delta / 60.0)
		if wet_mark <= 0.0:
			max_reach = 0.0
	# Ondinhas da água rasa a ~8 qps (só esta camada é redesenhada).
	var wave := int(clock * 8.0)
	if not flood_idle() and wave != last_wave:
		last_wave = wave
		flood_layer.queue_redraw()

static func _noise(a: int, b: int) -> int:
	return absi((a * 73856093) ^ (b * 19349663)) % 1000

## Largura extra da água em cada linha do rio: irregular, nunca uma caixa.
func flood_width(row: int, amount: float, side: int) -> float:
	if amount <= 0.0:
		return 0.0
	var bump := float(_noise(row / 2, 11 + side) % 7) - 3.0
	var wobble := 2.0 * sin(clock * 2.2 + row * 0.9 + side)
	return maxf(0.0, (FLOOD_WIDTH + bump) * amount + wobble * amount)

## Linhas da cheia do ecoponto: [y, x esquerdo, x direito (borda do rio)].
func eco_rows() -> Array:
	var rows: Array = []
	if eco_shown <= 0.0:
		return rows
	var band := clampf(eco_shown, 0.0, 3.0)
	var low := int(floor(band))
	var high := mini(low + 1, 3)
	var reach: float = lerpf(ECO_FLOOD_X[low], ECO_FLOOD_X[high], band - low)
	for row in river_shape.spans.size():
		var y: float = river_shape.top + row * WaterShape.ROW
		if y < ECO_FLOOD_Y.x or y > ECO_FLOOD_Y.y:
			continue
		var span: Vector2 = river_shape.spans[row]
		# Pontas arredondadas (a água entra pela margem) e borda recortada.
		var t := (y - ECO_FLOOD_Y.x) / (ECO_FLOOD_Y.y - ECO_FLOOD_Y.x)
		var taper := sin(t * PI)
		var ragged := float(_noise(row, 29) % 9) - 4.0
		var left := lerpf(span.x, reach, taper) + ragged
		if left < span.x - 2.0:
			rows.append([y, left, span.x])
	return rows

func _draw_flood() -> void:
	var canvas := flood_layer
	var spans: Array = river_shape.spans
	var surge_water := WATER.lerp(MUDDY, 0.75)
	for row in spans.size():
		var span: Vector2 = spans[row]
		var y: float = river_shape.top + row * WaterShape.ROW
		var h := float(WaterShape.ROW)
		var near_forest := y >= SURGE_Y.x and y <= SURGE_Y.y
		# Chão molhado e escurecido por onde a cheia passou (seca devagar).
		if wet_mark > 0.0:
			var wet_w := flood_width(row, maxf(max_reach, 0.6), 0) + 6.0
			canvas.draw_rect(Rect2(span.x - wet_w, y, wet_w, h), Color(0.18, 0.22, 0.12, 0.22 * wet_mark))
			canvas.draw_rect(Rect2(span.y, y, wet_w, h), Color(0.18, 0.22, 0.12, 0.22 * wet_mark))
			if _noise(row, 3) % 9 == 0:
				canvas.draw_rect(Rect2(span.x - wet_w * 0.6, y + 2, 5, 2), Color(0.55, 0.72, 0.80, 0.55 * wet_mark))
			if _noise(row, 5) % 13 == 0:
				canvas.draw_line(Vector2(span.x - wet_w * 0.4, y + 3), Vector2(span.x - wet_w * 0.4 + 7, y + 1), Color(0.36, 0.25, 0.14, wet_mark), 1)
		var left_w := flood_width(row, flood, 0)
		var right_w := flood_width(row, flood, 1)
		if near_forest and surge > 0.0:
			left_w = maxf(left_w, flood_width(row, surge, 2) * SURGE_WIDTH / FLOOD_WIDTH)
		if left_w > 0.0:
			var color := surge_water if near_forest and surge > 0.0 else WATER
			canvas.draw_rect(Rect2(span.x - left_w, y, left_w, h), color)
			_foam(canvas, Vector2(span.x - left_w, y), row, -1)
		if right_w > 0.0:
			canvas.draw_rect(Rect2(span.y, y, right_w, h), WATER)
			_foam(canvas, Vector2(span.y + right_w, y), row, 1)
		# Detritos boiando na cheia do clímax.
		if near_forest and surge > 0.3 and _noise(row, 41) % 6 == 0:
			var drift := fposmod(clock * 18.0 + row * 7.0, maxf(left_w, 1.0))
			canvas.draw_rect(Rect2(span.x - drift, y + 3, 4, 2), Color("6b4a2c"))
		# Trecho sem mata: torrões de terra escorregam para a água na cheia.
		if y >= BARE_BANK_Y.x and y <= BARE_BANK_Y.y and surge > 0.5:
			var slide := (surge - 0.5) * 2.0
			for k in 2:
				var drop := fposmod(clock * 10.0 + k * 5.0 + row, 10.0) * slide
				canvas.draw_rect(Rect2(span.x - 12 + k * 5 + drop * 0.6, y + drop * 0.4, 3, 3), Color("7d5a37"))
			canvas.draw_rect(Rect2(span.x - 6, y, 6, h), Color(0.55, 0.42, 0.28, 0.55 * slide))
	for item in eco_rows():
		var top: float = item[0]
		canvas.draw_rect(Rect2(item[1], top, item[2] - item[1] + 2, WaterShape.ROW), WATER)
		_foam(canvas, Vector2(item[1], top), int(top), -1)

## Espuma e marola na borda da água (linhas curtas que vão e voltam).
func _foam(canvas: CanvasItem, edge: Vector2, row: int, side: int) -> void:
	var lap := 1.0 + float((row * 3 + int(clock * 5.0)) % 3)
	canvas.draw_rect(Rect2(edge.x - (2.0 if side > 0 else 0.0), edge.y, 2, WaterShape.ROW), FOAM)
	if _noise(row, 17) % 3 == 0:
		canvas.draw_rect(Rect2(edge.x + side * (-lap - 3.0), edge.y + 3, 3, 1), Color(FOAM, 0.6))

# --- Raízes da mata da margem ----------------------------------------------------------
## Quase todas sob a terra: só as raízes de apoio curtas na base dos troncos e um
## emaranhado baixo e fino na face do barranco junto à água, nas cores da terra.
## No trecho com mata o barranco fica firme e verde por cima; no trecho sem mata
## (BARE_BANK_Y), terra exposta. Desenhado uma vez (camada estática).
var root_strokes: Array = []

func build_root_strokes() -> Array:
	var strokes: Array = []
	for i in BANK_TREES.size():
		strokes.append_array(StormProps.base_root_strokes(BANK_TREES[i], i))
	var k := 0
	var y := SURGE_Y.x + 6.0
	while y < SURGE_Y.y - 4.0:
		strokes.append_array(StormProps.bank_root_strokes(_bank_edge(y), y, k))
		y += 18.0
		k += 1
	return strokes

func _draw_roots() -> void:
	roots_draws += 1
	root_strokes = build_root_strokes()
	var k := 0
	var y := SURGE_Y.x
	while y < SURGE_Y.y:
		StormProps.draw_firm_bank(roots_layer, _bank_edge(y), y, k)
		y += 12.0
		k += 1
	y = BARE_BANK_Y.x
	while y < BARE_BANK_Y.y:
		StormProps.draw_bare_bank(roots_layer, _bank_edge(y), y, k)
		y += 8.0
		k += 1
	StormProps.draw_root_strokes(roots_layer, root_strokes)

## x da borda do rio (leito) na altura y.
func _bank_edge(y: float) -> float:
	var row := clampi(river_shape.row_of(y), 0, river_shape.spans.size() - 1)
	return river_shape.spans[row].x

# --- Arco-íris -------------------------------------------------------------------------
func rainbow_alpha() -> float:
	return RAINBOW_MAX_ALPHA * rainbow

func _draw_rainbow() -> void:
	var alpha := rainbow_alpha()
	if alpha <= 0.0:
		return
	var bands := [Color("e5534b"), Color("f0944a"), Color("f2d14e"), Color("6fbf5a"), Color("4f9fd6"), Color("7a6cc9")]
	for i in bands.size():
		var r := RAINBOW_RADIUS - i * 4.0
		var c: Color = bands[i]
		# Faixa fina com bordas esfumadas: miolo + duas bordas mais fracas.
		rainbow_layer.draw_arc(RAINBOW_CENTER, r, PI * 1.06, PI * 1.94, 96, Color(c, alpha), 3.0)
		rainbow_layer.draw_arc(RAINBOW_CENTER, r + 2.5, PI * 1.06, PI * 1.94, 96, Color(c, alpha * 0.35), 2.0)
		rainbow_layer.draw_arc(RAINBOW_CENTER, r - 2.5, PI * 1.06, PI * 1.94, 96, Color(c, alpha * 0.35), 2.0)
	# Reflexo no rio: traços coloridos tremidos onde o arco cruza a água.
	for i in bands.size():
		var r := RAINBOW_RADIUS - i * 4.0
		var dx := RIVER.get_center().x - RAINBOW_CENTER.x
		if absf(dx) >= r:
			continue
		var y := RAINBOW_CENTER.y - sqrt(r * r - dx * dx)
		for k in 4:
			var ry := y + 30.0 + k * 9.0 + i * 2.0
			rainbow_layer.draw_rect(Rect2(RIVER.position.x + 14 + k * 3 + i * 2, ry, 18, 1), Color(bands[i], alpha * 0.45 * (1.0 - k * 0.2)))

# --- Fauna ----------------------------------------------------------------------------
## Pássaros e borboletas da vila viva (WildlifeLayer): somem durante a chuva e voltam
## quando ela passa. Só esconde e pausa; não muda a faixa de saúde nem os poleiros.
func set_fauna(on: bool) -> void:
	if is_instance_valid(wildlife):
		wildlife.visible = on
		wildlife.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

func fauna_visible() -> bool:
	return is_instance_valid(wildlife) and wildlife.visible

## Canto dos pássaros só sem chuva (o áudio de ambiente pode ler este valor).
func birdsong_level() -> float:
	return super.birdsong_level() if fauna_visible() else 0.0
