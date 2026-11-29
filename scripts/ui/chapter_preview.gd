class_name ChapterPreview
extends Control
## Miniatura real do mapa de um capítulo para a janela Capítulos.
## O mundo do jogo (VillageWorld/RestorationWorld + props + personagens) é desenhado
## uma única vez num SubViewport; a imagem vai para um cache estático e o viewport é
## liberado. Depois disso nada do mundo é redesenhado: só a textura é exibida.

const MAP_SIZE := Vector2i(420, 190)
## Tamanho compacto: três cartões lado a lado na janela Capítulos.
const COMPACT_SIZE := Vector2i(300, 136)
const BORDER := 8
## Recorte do mundo enquadrado em cada capítulo (coordenadas do mundo).
const FRAMES := {
	"vila": Rect2(380, 250, 880, 398), # oficina, praça leste, rio com ponte e viveiro
	"clareira": Rect2(860, 180, 1460, 660), # cisterna, canteiro, oficina fechada e córrego
	"chuva": Rect2(420, 380, 860, 389), # praça, ecoponto, rio cheio e a ponte (Cap. 3)
}
const LOCK_SHADER := """
shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 grey = vec3(g) * vec3(0.86, 0.9, 0.84);
	c.rgb = mix(c.rgb, grey, amount) * (1.0 - 0.38 * amount);
	COLOR = c;
}
"""

static var cache: Dictionary = {}
static var render_count := 0
static var lock_material: ShaderMaterial

var chapter := 0
## Estado: "locked", "new", "progress" ou "done".
var state := "new"
var objective := ""
var stars := 0
var map: TextureRect
var overlay: Control
var viewport: SubViewport
var map_size := MAP_SIZE

static func key_for(index: int, done: bool) -> String:
	if index == 0:
		return "vila:" + ("concluida" if done else "aberta")
	if index == 2:
		return "chuva:" + ("festa" if done else "temporal")
	return "clareira:" + ("limpa" if done else "poluida")

func setup(index: int, preview_state: String, objective_text: String = "", rating: int = 0, compact := false) -> ChapterPreview:
	chapter = index
	state = preview_state
	objective = objective_text
	stars = rating
	map_size = COMPACT_SIZE if compact else MAP_SIZE
	custom_minimum_size = Vector2(map_size) + Vector2.ONE * BORDER * 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self

func _ready() -> void:
	map = TextureRect.new()
	map.name = "Map"
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map.stretch_mode = TextureRect.STRETCH_KEEP
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(map, Rect2(Vector2.ONE * BORDER, Vector2(map_size)))
	add_child(map)
	if state == "locked":
		if lock_material == null:
			var shader := Shader.new()
			shader.code = LOCK_SHADER
			lock_material = ShaderMaterial.new()
			lock_material.shader = shader
			lock_material.set_shader_parameter("amount", 1.0)
		map.material = lock_material
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	var key := key_for(chapter, state == "done") + ("" if map_size == MAP_SIZE else ":compacta")
	if cache.has(key):
		map.texture = cache[key]
	else:
		_render(key)

## Há GPU para desenhar e ler a imagem? (Falso em headless/servidor e no driver Dummy.)
static func has_renderer() -> bool:
	return DisplayServer.get_name() != "headless" and not OS.has_feature("dedicated_server") and RenderingServer.get_video_adapter_name() != ""

## Esboço simplificado do mapa, usado quando não há renderer (nada é renderizado nem lido).
static func fallback_image(index: int, done: bool, size: Vector2i = MAP_SIZE) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var w := size.x
	var h := size.y
	image.fill(Color("91b977") if index == 0 else Color("6f8a8f") if index == 2 and not done else Color("7da467"))
	image.fill_rect(Rect2i(0, h / 2 - 12, w, 24), Color("d9c89a"))
	if index == 2:
		image.fill_rect(Rect2i(int(w * 0.66) - 8, 0, 56, h), Color("5795ab"))
		image.fill_rect(Rect2i(int(w * 0.66) - 6, h / 2 - 14, 52, 28), Color("a87e4e"))
		if done:
			image.fill_rect(Rect2i(w / 6, h / 4, w / 3, 3), Color("f2c14e"))
	elif index == 0:
		image.fill_rect(Rect2i(int(w * 0.66), 0, 40, h), Color("5795ab"))
		image.fill_rect(Rect2i(int(w * 0.66) - 6, h / 2 - 14, 52, 28), Color("a87e4e"))
	else:
		image.fill_rect(Rect2i(w - 40, 0, 22, h), Color("5795ab") if done else Color("6c6447"))
	return image

## Desenha o mundo uma vez e guarda a imagem no cache.
func _render(key: String) -> void:
	render_count += 1
	if not has_renderer():
		var sketch := ImageTexture.create_from_image(fallback_image(chapter, state == "done", map_size))
		cache[key] = sketch
		map.texture = sketch
		return
	viewport = SubViewport.new()
	viewport.name = "Render"
	viewport.size = map_size
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(viewport)
	var frame: Rect2 = FRAMES[["vila", "clareira", "chuva"][clampi(chapter, 0, 2)]]
	viewport.add_child(build_world(chapter, state == "done", false))
	var camera := Camera2D.new()
	camera.position = frame.get_center()
	camera.zoom = Vector2.ONE * (float(map_size.x) / frame.size.x)
	viewport.add_child(camera)
	camera.make_current()
	map.texture = viewport.get_texture()
	for i in 2:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(viewport):
		return
	var image := viewport.get_texture().get_image()
	var texture: Texture2D
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	else:
		texture = ImageTexture.create_from_image(fallback_image(chapter, state == "done", map_size))
	cache[key] = texture
	if is_instance_valid(map):
		map.texture = texture
	viewport.queue_free()
	viewport = null

## Monta o mundo real de um capítulo, com props ordenados por profundidade e personagens.
## Também usado pelo fundo da tela de título (sem placas).
static func build_world(index: int, done: bool, with_signs: bool = false) -> Node2D:
	var world: VillageWorld
	if index == 0:
		world = VillageWorld.new()
		world.bridge_built = true
		world.planted = done
	elif index == 2:
		# Capítulo 3: a vila na Grande Chuva (rio cheio) ou em festa depois dela.
		var storm := StormWorld.new()
		storm.bridge_built = true
		storm.planted = true
		storm.flood = 0.0 if done else 1.0
		storm.agitation = 0.0 if done else 1.0
		world = storm
	else:
		var clearing := RestorationWorld.new()
		if done:
			clearing.pollution = 0.0
			clearing.valve_closed = true
			clearing.barriers_placed.assign([0, 1])
			clearing.repaired = true
			clearing.prepared_beds.assign([0, 1, 2, 3])
			clearing.sown_beds.assign([0, 1, 2, 3])
			clearing.recovered.assign([0, 1, 2, 3])
			clearing.irrigated = true
			clearing.bloom = 1.0
			for prop in clearing.props:
				if prop.kind == "cistern":
					prop.repaired = true
		world = clearing
	var scenery := Node2D.new()
	scenery.name = "Scenery"
	world.set_meta("with_signs", with_signs)
	scenery.draw.connect(_draw_scenery.bind(scenery, world, index, with_signs))
	world.add_child(scenery)
	# A água e a ponte (WaterLayer/WaterOverlay) nascem no _ready do mundo; o cenário
	# com props e personagens precisa ficar acima delas.
	world.ready.connect(func() -> void: world.move_child(scenery, world.get_child_count() - 1))
	return world

static func _draw_scenery(scenery: Node2D, world: VillageWorld, index: int, with_signs: bool) -> void:
	var props: Array = world.depth_props().duplicate()
	if index == 0:
		props.append({"kind": "player", "position": Vector2(1000, 548), "sort_y": 548.0})
		props.append({"kind": "lia", "position": Vector2(1040, 556), "sort_y": 556.0})
	elif index == 2:
		props.append({"kind": "player", "position": Vector2(560, 530), "sort_y": 530.0})
		props.append({"kind": "lia", "position": Vector2(600, 524), "sort_y": 524.0})
	else:
		props.append({"kind": "lia", "position": Vector2(1010, 420), "sort_y": 420.0})
	props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sort_y < b.sort_y)
	for prop in props:
		match prop.kind:
			"player": CharacterArt.draw_player(scenery, prop.position, Vector2.RIGHT, -1, true)
			"lia": CharacterArt.draw_lia(scenery, prop.position, Vector2.LEFT if index == 0 else Vector2.DOWN)
			"sign":
				if with_signs:
					world.draw_prop(scenery, prop)
			_: world.draw_prop(scenery, prop)
	if index == 2:
		_draw_storm_overlay(scenery, (world as StormWorld).flood <= 0.0)

## Capítulo 3: chuva escura sobre a vila ou bandeirinhas, ecoponto e arco-íris depois dela.
static func _draw_storm_overlay(canvas: Node2D, done: bool) -> void:
	var frame: Rect2 = FRAMES.chuva
	if done:
		StormProps.draw_platform(canvas, StormTask.PLATFORM, ["b1", "b2", "b3", "b4", "b5", "b6"])
		for pole in [Vector2(452, 470), Vector2(650, 470)]:
			StormProps.draw_pole(canvas, pole, 60)
		StormProps.draw_bunting(canvas, Vector2(452, 410), Vector2(650, 410), 16)
		StormProps.draw_rainbow(canvas, frame.position + Vector2(frame.size.x * 0.55, frame.size.y * 1.05), frame.size.y * 0.95, 0.9)
		return
	for id in StormTask.BARRELS:
		StormProps.draw_barrel(canvas, StormTask.BARRELS[id].position, StormTask.BARRELS[id].oil)
	canvas.draw_rect(frame.grow(40), Color(0.10, 0.16, 0.30, 0.38))
	for i in 160:
		var p := frame.position + Vector2(fposmod(i * 97.0, frame.size.x), fposmod(i * 61.0, frame.size.y))
		canvas.draw_line(p, p + Vector2(-4, 14), Color(0.82, 0.9, 1.0, 0.55), 1.5)

func _draw_overlay() -> void:
	var size := Vector2(map_size) + Vector2.ONE * BORDER * 2
	var inner := Rect2(Vector2.ONE * BORDER, Vector2(map_size))
	var c := overlay
	if state == "locked":
		# Vinheta: bordas mais escuras em degraus.
		for i in range(8):
			var alpha := 0.07 * (8 - i) / 8.0
			c.draw_rect(inner.grow(-i * 6), Color(0.05, 0.04, 0.03, alpha), false, 6)
		_draw_padlock(c, (inner.get_center() - Vector2(0, 14)).floor())
		var band := Rect2(inner.position.x, inner.end.y - 34, inner.size.x, 30)
		c.draw_rect(band, Color(EcoTheme.WOOD_OUTLINE, 0.85))
		c.draw_rect(Rect2(band.position + Vector2(0, 2), Vector2(band.size.x, 2)), Color(EcoTheme.WOOD_LIGHT, 0.8))
		c.draw_string(EcoTheme.DISPLAY, band.position + Vector2(0, 21), "Conclua o capítulo anterior", HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 17, EcoTheme.PARCHMENT_PAGE)
	elif state == "progress":
		# Realce dourado sutil e o objetivo atual numa faixa de pergaminho.
		c.draw_rect(inner.grow(-2), Color(EcoTheme.FOCUS_GOLD, 0.55), false, 3)
		if objective != "":
			var strip := Rect2(inner.position.x + 8, inner.end.y - 32, inner.size.x - 16, 24)
			c.draw_rect(strip, Color(EcoTheme.PARCHMENT_PAGE, 0.92))
			c.draw_rect(strip, EcoTheme.WOOD, false, 2)
			c.draw_rect(Rect2(strip.position + Vector2(8, 8), Vector2(8, 8)), EcoTheme.FOCUS_GOLD)
			c.draw_string(EcoTheme.FONT, strip.position + Vector2(22, 17), _ellipsis(objective, 50), HORIZONTAL_ALIGNMENT_LEFT, strip.size.x - 28, 13, EcoTheme.BROWN_INK)
	elif state == "done":
		_draw_seal(c, Vector2(inner.end.x - 38, inner.position.y + 36))
	# Moldura de madeira: contorno, tábua, rebites e filete de pergaminho.
	c.draw_rect(Rect2(Vector2(3, 4), size), Color(0.06, 0.03, 0.01, 0.3))
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, BORDER)), EcoTheme.WOOD)
	c.draw_rect(Rect2(0, size.y - BORDER, size.x, BORDER), EcoTheme.WOOD)
	c.draw_rect(Rect2(0, 0, BORDER, size.y), EcoTheme.WOOD)
	c.draw_rect(Rect2(size.x - BORDER, 0, BORDER, size.y), EcoTheme.WOOD)
	c.draw_rect(Rect2(2, 2, size.x - 4, 2), EcoTheme.WOOD_HIGHLIGHT)
	c.draw_rect(Rect2(2, size.y - 4, size.x - 4, 2), EcoTheme.WOOD_SHADOW)
	c.draw_rect(Rect2(Vector2.ZERO, size), EcoTheme.WOOD_OUTLINE, false, 2)
	c.draw_rect(inner.grow(1), EcoTheme.WOOD_OUTLINE, false, 2)
	c.draw_rect(inner.grow(-1), Color(EcoTheme.PARCHMENT_PAGE, 0.45), false, 1)
	for point in [Vector2(4, 4), Vector2(size.x - 4, 4), Vector2(4, size.y - 4), Vector2(size.x - 4, size.y - 4)]:
		EcoTheme.draw_rivet(c, point.floor())

static func _ellipsis(text: String, limit: int) -> String:
	return text if text.length() <= limit else text.substr(0, limit - 1).strip_edges() + "…"

## Cadeado de latão em blocos de 3 px.
static func _draw_padlock(c: CanvasItem, center: Vector2) -> void:
	var s := 3.0
	var o := center - Vector2(9, 11) * s
	var px := func(x: float, y: float, w: float, h: float, color: Color) -> void:
		c.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), color)
	px.call(1, 22, 18, 2, Color(0, 0, 0, 0.35))
	# Alça.
	px.call(3, 0, 12, 2, EcoTheme.WOOD_OUTLINE)
	px.call(2, 1, 3, 9, EcoTheme.WOOD_OUTLINE)
	px.call(13, 1, 3, 9, EcoTheme.WOOD_OUTLINE)
	px.call(4, 1, 10, 1, Color("d8dcd6"))
	px.call(3, 2, 1, 8, Color("d8dcd6"))
	px.call(14, 2, 1, 8, Color("9ea39b"))
	# Corpo.
	px.call(0, 9, 18, 13, EcoTheme.WOOD_OUTLINE)
	px.call(1, 10, 16, 11, EcoTheme.BRASS)
	px.call(1, 10, 16, 2, EcoTheme.BRASS_LIGHT)
	px.call(1, 19, 16, 2, Color("9c7a34"))
	px.call(8, 13, 2, 2, EcoTheme.WOOD_OUTLINE)
	px.call(8, 15, 2, 3, EcoTheme.WOOD_OUTLINE)

## Selo de concluído: medalha de latão com visto e estrelas (quando há avaliação).
func _draw_seal(c: CanvasItem, center: Vector2) -> void:
	c.draw_circle(center + Vector2(2, 3), 25, Color(0, 0, 0, 0.3))
	c.draw_circle(center, 25, EcoTheme.WOOD_OUTLINE)
	c.draw_circle(center, 23, EcoTheme.BRASS)
	c.draw_circle(center, 18, EcoTheme.LEAF_DARK)
	c.draw_polyline(PackedVector2Array([center + Vector2(-9, 0), center + Vector2(-3, 7), center + Vector2(10, -7)]), EcoTheme.PARCHMENT_PAGE, 4)
	if stars > 0:
		var ribbon := Rect2(center + Vector2(-34, 24), Vector2(68, 18))
		c.draw_rect(ribbon, EcoTheme.WOOD_OUTLINE)
		c.draw_rect(ribbon.grow(-2), EcoTheme.WOOD)
		for i in 3:
			var star := ribbon.position + Vector2(14 + i * 20, 9)
			_draw_star(c, star, EcoTheme.BRASS_LIGHT if i < stars else Color(EcoTheme.WOOD_SHADOW))

static func _draw_star(c: CanvasItem, center: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var radius := 7.0 if i % 2 == 0 else 3.0
		var angle := -PI / 2 + i * PI / 5
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	c.draw_colored_polygon(points, color)
