class_name StormWorld
extends VillageWorld
## Vila do Ipê durante a Grande Chuva. Herda o cenário inteiro de VillageWorld
## (casas, ruas, árvores, rio orgânico, ruínas e ponte) e só acrescenta por cima:
## rio cheio e mais rápido, água rasa subindo nas margens e a maré do ecoponto.
## A cheia é visual: não muda colisões, então nenhum caminho fica bloqueado.
## Faixas do ecoponto: x mínimo que a água alcança em cada maré (0 = seco).
const ECO_FLOOD_X := [962.0, 922.0, 882.0, 842.0]
const ECO_FLOOD_Y := Vector2(770, 902)
const FLOOD_WIDTH := 16.0
## 0 = rio normal, 1 = cheia máxima (faixa de água rasa nas margens).
var flood := 0.0
## Correnteza: 0 = normal, 1 = tempestade.
var agitation := 0.0
## Maré do ecoponto (0–3) e o valor animado que a acompanha.
var eco_band := 0
var eco_shown := 0.0
var flood_layer: Node2D
var clock := 0.0
var last_wave := -1

func _ready() -> void:
	super._ready()
	flood_layer = Node2D.new()
	flood_layer.name = "FloodLayer"
	flood_layer.draw.connect(_draw_flood)
	add_child(flood_layer)
	# Entre a água animada e a ponte/deque: a passagem fica por cima da cheia.
	move_child(flood_layer, water_overlay.get_index())
	set_agitation(agitation)

func set_agitation(value: float) -> void:
	agitation = clampf(value, 0.0, 1.0)
	if is_instance_valid(river_water):
		river_water.set_param("speed", 38.0 + 52.0 * agitation)
		river_water.set_param("wake_length", 30.0 + 26.0 * agitation)

func set_flood(value: float) -> void:
	flood = clampf(value, 0.0, 1.0)
	if is_instance_valid(flood_layer):
		flood_layer.queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	var target := float(eco_band)
	if not is_equal_approx(eco_shown, target):
		eco_shown = move_toward(eco_shown, target, delta * 0.8)
		flood_layer.queue_redraw()
	# Ondinhas da água rasa a ~8 qps (só esta camada é redesenhada).
	var wave := int(clock * 8.0)
	if (flood > 0.0 or eco_shown > 0.0) and wave != last_wave:
		last_wave = wave
		flood_layer.queue_redraw()

func _draw_flood() -> void:
	var canvas := flood_layer
	var water := Color(0.36, 0.56, 0.66, 0.72)
	var rim := Color(0.80, 0.90, 0.94, 0.75)
	if flood > 0.0:
		var spans: Array = river_shape.spans
		for row in spans.size():
			var span: Vector2 = spans[row]
			var y: float = river_shape.top + row * WaterShape.ROW
			var wobble := 2.0 * float((row * 7 + int(clock * 3.0)) % 3)
			var width := FLOOD_WIDTH * flood + wobble * flood
			canvas.draw_rect(Rect2(span.x - width, y, width, WaterShape.ROW), water)
			canvas.draw_rect(Rect2(span.y, y, width, WaterShape.ROW), water)
			canvas.draw_rect(Rect2(span.x - width, y, 2, WaterShape.ROW), rim)
			canvas.draw_rect(Rect2(span.y + width - 2, y, 2, WaterShape.ROW), rim)
	if eco_shown > 0.0:
		var band := clampf(eco_shown, 0.0, 3.0)
		var low := int(floor(band))
		var high := mini(low + 1, 3)
		var edge: float = lerpf(ECO_FLOOD_X[low], ECO_FLOOD_X[high], band - low)
		var top := ECO_FLOOD_Y.x
		var bottom := ECO_FLOOD_Y.y
		var area := Rect2(edge, top, 966.0 - edge, bottom - top)
		canvas.draw_style_box(EcoTheme.panel(water, 10), area)
		for i in int(area.size.y / 10.0):
			var y := top + 4 + i * 10
			var x := edge + 3 + float((i * 5 + int(clock * 4.0)) % 6)
			canvas.draw_rect(Rect2(x, y, 6, 1), rim)
		canvas.draw_rect(Rect2(edge, top + 6, 2, area.size.y - 12), rim)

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
