class_name RoutePlanner
extends Control
## Pequeno desafio de construir e testar, aberto no painel da passagem.
## A maquete tem três camadas: o fundo (grama, rio, árvores) é pintado uma única vez
## numa textura em cache; as passarelas, estacas e selos só são redesenhados quando o
## projeto muda; e só os personagens, o carrinho e as partículas mudam a cada quadro.
## No teste, o jogador monta as tábuas de cada trecho uma a uma e a Lia empurra o
## carrinho de mudas logo atrás. A regra continua toda em FirstTask.evaluate.
signal constructed(indices: Array)
signal cancelled
const POINTS := {"S": Vector2(210, 335), "N": Vector2(440, 205), "T": Vector2(475, 335), "B": Vector2(370, 475), "C": Vector2(650, 475), "V": Vector2(775, 335)}
const MAP := Rect2(108, 180, 752, 380)
## A textura do terreno tem metade da resolução e é desenhada em 2× (pixel art).
const GROUND_SCALE := 2
## Árvore que o trecho derrubaria (índice em FirstTask.ROUTES → pé da árvore).
const CUT_TREES := {2: Vector2(398, 343), 3: Vector2(532, 343)}
## Árvores decorativas da maquete: [pé, escala]. Nenhuma encosta nos trechos.
const DECOR_TREES := [
	[Vector2(440, 300), 0.6], [Vector2(505, 302), 0.55], [Vector2(470, 404), 0.6], [Vector2(530, 408), 0.55],
	[Vector2(420, 412), 0.5], [Vector2(255, 228), 0.5], [Vector2(150, 252), 0.6], [Vector2(165, 526), 0.6],
	[Vector2(290, 534), 0.55], [Vector2(480, 548), 0.5], [Vector2(700, 232), 0.6], [Vector2(818, 252), 0.6],
	[Vector2(760, 526), 0.6], [Vector2(822, 474), 0.55],
]
const DECK_HALF := 11.0
const SLAT_STEP := 6.0
## Temporização do teste (segundos e px/s no ritmo normal; "rápido" dobra tudo).
const WALK_SPEED := 320.0
const PLACE_TIME := 0.26
const CART_SPEED := 360.0
const CRACK_TIME := 1.2
const PARTY_TIME := 1.1
const SPEEDS := [1.0, 2.0]
const CART_HOME := Vector2(168, 324)
const SUCCESS_TEXT := "Funcionou! O carrinho chegou e a mata ficou intacta. Construa para aplicar o projeto."
const TESTING_TEXT := "Testando o carrinho...\nOs materiais ainda não foram gastos."
const SLAT_TONES := [Color("b07a45"), Color("a8743f"), Color("bb8650"), Color("9d6b3a")]
var task: FirstTask
var selected: Array = []
var status: Label
var advisor_portrait: TextureRect
var advisor_name: Label
var materials: Label
var test_button: Button
var apply_button: Button
var reset_button: Button
var speed_button: Button
var testing := false
var approved := false
var finished := false
var path: Array = []
var cart_position := Vector2.ZERO
var segment := 0
var travelled := 0.0
var show_solution_hint := false
# --- Camadas e animação do teste ---
static var ground_texture: ImageTexture
var backdrop: Control
var decks: Control
var actors: Control
var backdrop_draws := 0
var decks_draws := 0
var hovered := -1
var speed_index := 0
var test_speed := 1.0
## "" (sem teste), "build", "cart", "crack" (testando), "broken", "party", "done".
var phase := ""
var anim_edges: Array = []
var current := 0
var sub := ""
var sub_t := 0.0
var reveal := 0.0
var weak_index := -1
var failed_index := -1
var fail_point := Vector2.ZERO
var crack_t := 0.0
var party_t := 0.0
var anim_clock := 0.0
var pending_result: Dictionary = {}
## Ordem em que as tábuas foram colocadas: [índice do trecho, tábua].
var placed_log: Array = []
var worker_pos := Vector2.ZERO
var worker_dir := Vector2.RIGHT
var worker_moving := false
var cart_dir := Vector2.RIGHT
var cart_moving := false
var particles: Array = []
var rng := RandomNumberGenerator.new()
var decks_dirty := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rng.seed = 2026
	backdrop = _layer("Maquete", _draw_backdrop)
	decks = _layer("Passarelas", _draw_decks)
	actors = _layer("Teste", _draw_actors)
	var heading := EcoTheme.label("Um caminho sem cortes", 30)
	EcoTheme.place(heading, Rect2(108, 88, 900, 45))
	add_child(heading)
	var explanation := EcoTheme.label("Clique nos trechos para colocar ou retirar tábuas. Teste o carrinho antes de construir.", 17)
	EcoTheme.place(explanation, Rect2(108, 136, 1050, 35))
	add_child(explanation)
	var sidebar := VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 8)
	EcoTheme.place(sidebar, Rect2(900, 190, 250, 439))
	add_child(sidebar)
	materials = EcoTheme.label("", 18)
	sidebar.add_child(materials)
	var advisor := PanelContainer.new()
	advisor.add_theme_stylebox_override("panel", EcoTheme.panel(Color("e1e8d5"), 8))
	sidebar.add_child(advisor)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	advisor.add_child(row)
	advisor_portrait = CharacterArt.portrait_view(Vector2(60, 62))
	row.add_child(advisor_portrait)
	advisor_name = EcoTheme.label("", 16)
	row.add_child(advisor_name)
	_advisor("thinking")
	status = EcoTheme.label("Chegue ao viveiro sem cortar árvores, usando até 10 tábuas e resistência 3. Os números indicam o custo.", 16)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(status)
	test_button = EcoTheme.button("Testar carrinho", _test, true)
	sidebar.add_child(test_button)
	apply_button = EcoTheme.button("Construir passagem", _apply, true)
	apply_button.disabled = true
	sidebar.add_child(apply_button)
	reset_button = EcoTheme.button("Limpar projeto", _reset)
	EcoTheme.place(reset_button, Rect2(108, 587, 220, 42))
	add_child(reset_button)
	var hint := EcoTheme.button("Dica da passagem", _toggle_solution_hint)
	EcoTheme.place(hint, Rect2(344, 587, 200, 42))
	add_child(hint)
	speed_button = EcoTheme.button(_speed_text(), _toggle_speed)
	EcoTheme.place(speed_button, Rect2(560, 587, 220, 42))
	add_child(speed_button)
	var back := EcoTheme.button("Voltar à vila  Esc", _cancel)
	sidebar.add_child(back)
	_update_materials()

func _layer(layer_name: String, painter: Callable) -> Control:
	var node := Control.new()
	node.name = layer_name
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.draw.connect(painter)
	add_child(node)
	return node

## Redesenha o que depende do projeto (passarelas e personagens), nunca o fundo.
func _refresh() -> void:
	queue_redraw()
	if is_instance_valid(decks):
		decks.queue_redraw()
	if is_instance_valid(actors):
		actors.queue_redraw()

func _toggle_solution_hint() -> void:
	if testing or finished:
		return
	show_solution_hint = not show_solution_hint
	_refresh()

func _speed_text() -> String:
	return "Ritmo do teste: %s" % ("normal" if speed_index == 0 else "rápido")

func _toggle_speed() -> void:
	speed_index = (speed_index + 1) % SPEEDS.size()
	test_speed = SPEEDS[speed_index]
	speed_button.text = _speed_text()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed and event.keycode == KEY_ENTER:
			return
		if event.keycode == KEY_ESCAPE:
			# Durante o teste, Esc só pula a animação e mostra o resultado.
			if testing:
				_skip_test()
			else:
				_cancel()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if testing:
				_skip_test()
			elif approved:
				_apply()
			else:
				_test()
			get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(-1 if testing or finished else _edge_at(event.position))
		return
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if testing:
		_skip_test()
		accept_event()
		return
	if finished:
		return
	var index := _edge_at(event.position)
	if index >= 0:
		_toggle(index)
		accept_event()

func _edge_at(point: Vector2) -> int:
	for index in FirstTask.ROUTES.size():
		var edge: Dictionary = FirstTask.ROUTES[index]
		var nearest := Geometry2D.get_closest_point_to_segment(point, POINTS[edge.a], POINTS[edge.b])
		if point.distance_to(nearest) <= 22:
			return index
	return -1

func _set_hover(index: int) -> void:
	if index == hovered:
		return
	hovered = index
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if index >= 0 else Control.CURSOR_ARROW
	_refresh()

func _toggle(index: int) -> void:
	if testing or finished or index < 0 or index >= FirstTask.ROUTES.size():
		return
	if selected.has(index):
		selected.erase(index)
	else:
		selected.append(index)
	approved = false
	apply_button.disabled = true
	_clear_test_visuals()
	status.text = "Projeto alterado. Teste novamente para conferir se ele funciona."
	_advisor("thinking")
	status.add_theme_color_override("font_color", EcoTheme.INK)
	_update_materials()
	_refresh()

func _advisor(expression: String) -> void:
	advisor_portrait.texture = CharacterArt.portrait("carlos", expression)
	advisor_name.text = "Prefeito Carlos\nPelo rádio"

func _update_materials() -> void:
	var cost := 0
	var trees := 0
	for index in selected:
		cost += int(FirstTask.ROUTES[index].cost)
		trees += int(FirstTask.ROUTES[index].trees)
	materials.text = "Tábuas: %d / %d\nÁrvores afetadas: %d\nCarga do carrinho: 3" % [cost, task.planks, trees]
	materials.add_theme_color_override("font_color", Color("a85643") if cost > task.planks or trees > 0 else EcoTheme.INK)

func _test() -> void:
	if testing or finished:
		return
	var result := task.evaluate(selected)
	approved = false
	apply_button.disabled = true
	status.text = result.message
	_clear_test_visuals()
	var plan := {}
	if result.ok:
		plan = {"path": result.path, "weak": -1}
	elif _is_weak_failure(result):
		plan = _weak_plan()
	if plan.is_empty():
		_advisor("worried")
		status.add_theme_color_override("font_color", Color("a85643"))
		_refresh()
		return
	_advisor("thinking")
	testing = true
	test_button.disabled = true
	reset_button.disabled = true
	pending_result = result
	path = plan.path
	weak_index = plan.weak
	_start_animation()
	status.text = TESTING_TEXT
	status.add_theme_color_override("font_color", EcoTheme.INK)
	_refresh()

## Mesmo critério de FirstTask.evaluate: chega ao viveiro, não corta árvores, mas há
## algum trecho com resistência abaixo de 3 (a mensagem de reprovação é a de evaluate).
func _is_weak_failure(result: Dictionary) -> bool:
	if result.ok or int(result.get("trees", 0)) > 0:
		return false
	var weak := false
	for index in selected:
		if not index is int or index < 0 or index >= FirstTask.ROUTES.size():
			return false
		weak = weak or _strength(index) < 3
	return weak and _selected_graph().reachable_from("S").has("V")

static func _strength(index: int) -> int:
	return int(FirstTask.ROUTES[index].get("strength", 1))

func _selected_graph() -> CityGraph:
	var graph := CityGraph.new()
	for id in POINTS:
		graph.add_node(id)
	for index in selected:
		var edge: Dictionary = FirstTask.ROUTES[index]
		graph.add_edge(edge.a, edge.b, edge.cost)
	return graph

## Caminho que o teste percorre até o trecho fraco: o mais barato até o viveiro se ele
## passar por um trecho fraco; senão, o caminho até o trecho fraco que está fora dele.
func _weak_plan() -> Dictionary:
	var search := _selected_graph().dijkstra("S")
	var dist: Dictionary = search.dist
	var prev: Dictionary = search.prev
	if dist.get("V", INF) < INF:
		var main_path := CityGraph.path_to(prev, "V")
		for i in range(main_path.size() - 1):
			var index := _route_between(main_path[i], main_path[i + 1])
			if _strength(index) < 3:
				return {"path": main_path.slice(0, i + 2), "weak": index}
	var sorted_selection := selected.duplicate()
	sorted_selection.sort()
	for index in sorted_selection:
		if _strength(index) >= 3:
			continue
		var edge: Dictionary = FirstTask.ROUTES[index]
		for ends in [[edge.a, edge.b], [edge.b, edge.a]]:
			if dist.get(ends[0], INF) < INF:
				var spur := CityGraph.path_to(prev, ends[0])
				spur.append(ends[1])
				return {"path": spur, "weak": index}
	return {}

func _route_between(a: String, b: String) -> int:
	for index in selected:
		var edge: Dictionary = FirstTask.ROUTES[index]
		if (edge.a == a and edge.b == b) or (edge.a == b and edge.b == a):
			return index
	return -1

func _start_animation() -> void:
	anim_edges.clear()
	for i in range(path.size() - 1):
		var index := _route_between(path[i], path[i + 1])
		var edge: Dictionary = FirstTask.ROUTES[index]
		anim_edges.append({"route": index, "from": POINTS[path[i]], "to": POINTS[path[i + 1]], "reverse": edge.a != path[i], "units": int(edge.cost), "built": 0})
		if index == weak_index:
			break
	current = 0
	phase = "build"
	sub = "walk"
	sub_t = 0.0
	reveal = 0.0
	crack_t = 0.0
	party_t = 0.0
	anim_clock = 0.0
	placed_log.clear()
	particles.clear()
	var first: Dictionary = anim_edges[0]
	var direction: Vector2 = (first.to - first.from).normalized()
	worker_pos = first.from
	worker_dir = direction
	cart_dir = direction
	cart_position = first.from - direction * 28.0
	segment = 0
	travelled = 0.0

func _clear_test_visuals() -> void:
	phase = ""
	failed_index = -1
	weak_index = -1
	anim_edges.clear()
	particles.clear()
	placed_log.clear()
	reveal = 0.0
	sub = ""

func _process(delta: float) -> void:
	if phase == "" or phase == "done" or (phase == "broken" and particles.is_empty()):
		return
	var dt := delta * test_speed
	anim_clock += dt
	_update_particles(dt)
	match phase:
		"build": _step_build(dt)
		"cart": _step_cart(dt)
		"crack":
			var before := crack_t
			crack_t += dt
			if before < CRACK_TIME * 0.3 and crack_t >= CRACK_TIME * 0.3:
				_burst(fail_point, 16, "chip")
				_burst(fail_point, 6, "dust")
			decks_dirty = true
			if crack_t >= CRACK_TIME:
				crack_t = CRACK_TIME
				_conclude()
		"party":
			party_t += dt
			if party_t >= PARTY_TIME and particles.is_empty():
				phase = "done"
	if is_instance_valid(actors):
		actors.queue_redraw()
	if decks_dirty and is_instance_valid(decks):
		decks.queue_redraw()
	decks_dirty = false

func _step_build(dt: float) -> void:
	var e: Dictionary = anim_edges[current]
	var direction: Vector2 = (e.to - e.from).normalized()
	match sub:
		"walk", "exit":
			var target := _stand_point(e, e.built) if sub == "walk" else _aside_point(e)
			worker_moving = worker_pos.distance_to(target) > 0.5
			if worker_moving:
				worker_dir = (target - worker_pos).normalized()
			worker_pos = worker_pos.move_toward(target, WALK_SPEED * dt)
			if worker_pos.distance_to(target) <= 0.5:
				worker_pos = target
				worker_moving = false
				if sub == "walk":
					worker_dir = direction
					sub = "place"
					sub_t = 0.0
				else:
					worker_dir = -direction if absf(direction.x) < 0.3 else Vector2(-signf(direction.x), 0)
					phase = "cart"
		"place":
			var before := sub_t
			sub_t += dt
			reveal = clampf((sub_t / PLACE_TIME - 0.3) / 0.35, 0.0, 1.0)
			decks_dirty = true
			var unit_center := _unit_center(e, e.built)
			if before < PLACE_TIME * 0.65 and sub_t >= PLACE_TIME * 0.65:
				_burst(unit_center, 7, "dust")
			if before < PLACE_TIME * 0.9 and sub_t >= PLACE_TIME * 0.9:
				_burst(worker_pos + direction * 10.0, 3, "dust")
			if sub_t >= PLACE_TIME:
				placed_log.append([e.route, e.built])
				e.built += 1
				reveal = 0.0
				sub = "exit" if e.built >= e.units else "walk"

func _step_cart(dt: float) -> void:
	var e: Dictionary = anim_edges[current]
	var direction: Vector2 = (e.to - e.from).normalized()
	var stop := _cart_stop(current)
	cart_dir = direction
	cart_moving = true
	cart_position = cart_position.move_toward(stop, CART_SPEED * dt)
	if e.route == weak_index:
		var length: float = e.from.distance_to(e.to)
		if (cart_position - e.from).dot(direction) / length >= 0.5:
			cart_position = e.from.lerp(e.to, 0.5)
			fail_point = cart_position
			cart_moving = false
			phase = "crack"
			crack_t = 0.0
			_burst(fail_point, 4, "dust")
			return
	if cart_position.distance_to(stop) <= 0.5:
		cart_position = stop
		cart_moving = false
		current += 1
		if current >= anim_edges.size():
			_conclude()
		else:
			phase = "build"
			sub = "walk"

func _stand_point(e: Dictionary, unit: int) -> Vector2:
	return e.from.lerp(e.to, float(unit) / e.units)

func _unit_center(e: Dictionary, unit: int) -> Vector2:
	return e.from.lerp(e.to, (unit + 0.5) / e.units)

## Onde o jogador espera o carrinho: ao lado do fim do trecho, fora da passarela.
func _aside_point(e: Dictionary) -> Vector2:
	var direction: Vector2 = (e.to - e.from).normalized()
	var side := Vector2(-direction.y, direction.x)
	if side.y < 0 or (absf(side.y) < 0.01 and side.x < 0):
		side = -side
	return e.to + side * 20.0 - direction * 4.0

func _cart_stop(edge_index: int) -> Vector2:
	var e: Dictionary = anim_edges[edge_index]
	var direction: Vector2 = (e.to - e.from).normalized()
	return e.to - direction * (30.0 if edge_index == anim_edges.size() - 1 else 14.0)

## Encerra o teste com exatamente o mesmo resultado lógico de antes.
func _conclude() -> void:
	testing = false
	test_button.disabled = false
	reset_button.disabled = false
	sub = ""
	reveal = 0.0
	worker_moving = false
	cart_moving = false
	if weak_index < 0:
		approved = true
		_advisor("happy")
		apply_button.disabled = false
		status.text = SUCCESS_TEXT
		status.add_theme_color_override("font_color", EcoTheme.GREEN)
		phase = "party"
		party_t = 0.0
		_burst(POINTS.V + Vector2(0, -12), 28, "leaf")
	else:
		approved = false
		apply_button.disabled = true
		failed_index = weak_index
		crack_t = CRACK_TIME
		status.text = pending_result.get("message", "")
		_advisor("worried")
		status.add_theme_color_override("font_color", Color("a85643"))
		phase = "broken"
	_refresh()

## Pula a animação (Esc ou clique) e mostra o mesmo resultado do teste completo.
func _skip_test() -> void:
	if not testing:
		return
	particles.clear()
	for e in anim_edges:
		e.built = e.units
	current = anim_edges.size() - 1
	var last: Dictionary = anim_edges[current]
	worker_pos = _aside_point(last)
	var direction: Vector2 = (last.to - last.from).normalized()
	worker_dir = -direction if absf(direction.x) < 0.3 else Vector2(-signf(direction.x), 0)
	cart_dir = direction
	if weak_index >= 0:
		fail_point = last.from.lerp(last.to, 0.5)
		cart_position = fail_point
	else:
		cart_position = _cart_stop(current)
	_conclude()

func _apply() -> void:
	if not approved or testing or finished:
		return
	finished = true
	constructed.emit(selected.duplicate())

func _reset() -> void:
	if testing or finished:
		return
	selected.clear()
	approved = false
	apply_button.disabled = true
	_clear_test_visuals()
	status.text = "Projeto limpo. Compare custo, resistência e impacto antes de testar."
	_advisor("thinking")
	status.add_theme_color_override("font_color", EcoTheme.INK)
	_update_materials()
	_refresh()

func _cancel() -> void:
	if finished:
		return
	finished = true
	cancelled.emit()

# --- Partículas: poeira das tábuas, lascas da tábua que cede, folhinhas da festa ---

func _burst(origin: Vector2, count: int, kind: String) -> void:
	for i in count:
		var angle := rng.randf_range(0, TAU)
		var particle := {"kind": kind, "p": origin + Vector2(rng.randf_range(-6, 6), rng.randf_range(-3, 3)), "age": 0.0}
		match kind:
			"dust":
				particle.v = Vector2(cos(angle), sin(angle) * 0.5) * rng.randf_range(14, 34)
				particle.life = rng.randf_range(0.3, 0.5)
				particle.color = Color("e9dcc0")
			"chip":
				particle.v = Vector2(rng.randf_range(-70, 70), rng.randf_range(-150, -60))
				particle.life = rng.randf_range(0.5, 0.8)
				particle.color = SLAT_TONES[i % SLAT_TONES.size()].darkened(0.1 * (i % 3))
				particle.size = Vector2(rng.randi_range(2, 4), 2)
			"leaf":
				particle.p = origin + Vector2(rng.randf_range(-30, 30), rng.randf_range(-10, 6))
				particle.v = Vector2(rng.randf_range(-50, 50), rng.randf_range(-130, -60))
				particle.life = rng.randf_range(0.8, 1.2)
				particle.color = [EcoTheme.LEAF, EcoTheme.LEAF_DARK, Color("a5d46a"), EcoTheme.BRASS_LIGHT][i % 4]
				particle.phase = rng.randf_range(0, TAU)
		particles.append(particle)

func _update_particles(dt: float) -> void:
	for particle in particles:
		particle.age += dt
		match particle.kind:
			"dust": particle.v *= 0.9
			"chip": particle.v.y += 420.0 * dt
			"leaf":
				particle.v.y += 120.0 * dt
				particle.v.y = minf(particle.v.y, 40.0)
				particle.v.x = lerpf(particle.v.x, sin(particle.age * 7.0 + particle.phase) * 30.0, 0.1)
		particle.p += particle.v * dt
	particles = particles.filter(func(particle: Dictionary) -> bool: return particle.age < particle.life)

# --- Terreno da maquete (pintado uma vez) ---

## Margens do rio (x esquerda, x direita) na altura y: contorno orgânico.
static func river_span(y: float) -> Vector2:
	var center := 592.0 + 9.0 * sin(y * 0.021 + 0.6) + 4.0 * sin(y * 0.057 + 2.0)
	var half := 23.0 + 3.0 * sin(y * 0.033 + 1.2)
	return Vector2(center - half, center + half)

static func over_water(point: Vector2, margin := 4.0) -> bool:
	var span := river_span(point.y)
	return point.x >= span.x - margin and point.x <= span.y + margin

static func _hash(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0

static func ground() -> ImageTexture:
	if ground_texture == null:
		ground_texture = ImageTexture.create_from_image(ground_image())
	return ground_texture

static func ground_image() -> Image:
	var width := int(MAP.size.x) / GROUND_SCALE
	var height := int(MAP.size.y) / GROUND_SCALE
	var data := PackedByteArray()
	data.resize(width * height * 4)
	var i := 0
	for y in height:
		var world_y := MAP.position.y + (y + 0.5) * GROUND_SCALE
		var span := river_span(world_y)
		for x in width:
			var color := _ground_color(Vector2(MAP.position.x + (x + 0.5) * GROUND_SCALE, world_y), span, x, y)
			data[i] = color.r8
			data[i + 1] = color.g8
			data[i + 2] = color.b8
			data[i + 3] = 255
			i += 4
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data)

static func _ground_color(world: Vector2, span: Vector2, x: int, y: int) -> Color:
	var noise := _hash(x, y)
	if world.x >= span.x and world.x <= span.y:
		var edge := minf(world.x - span.x, span.y - world.x)
		if edge < 2.5:
			return Color("d9eee9")
		if edge > 6.0 and _hash(x / 5, y) > 0.93:
			return Color("8cc3cc")
		if edge < 7.0:
			return Color("7fb7c3")
		return Color("5f9fb0") if edge < 15.0 else Color("4f8ea3")
	var out := minf(absf(world.x - span.x), absf(world.x - span.y))
	if out < 3.0:
		return WaterShape.SAND_DARK
	if out < 9.0 + 4.0 * _hash(int(world.y / 10.0), 7):
		if noise > 0.97:
			return WaterShape.PEBBLES[int(noise * 1000.0) % 3]
		if noise > 0.82:
			return WaterShape.SAND_LIGHT
		return WaterShape.SAND_DARK if noise < 0.1 else WaterShape.SAND
	if out < 12.0:
		return Color("7a9f5f") if noise < 0.5 else Color("86ad69")
	# Clareiras de terra batida em volta dos apoios.
	for id in POINTS:
		var radius := 24.0 if id in ["S", "V"] else 15.0
		var distance := world.distance_to(POINTS[id])
		if distance < radius or (distance < radius + 5.0 and noise > 0.55):
			return Color("c3ad7c") if noise > 0.8 else Color("b39c6b") if noise < 0.15 else Color("bba474")
	var patch := sin(world.x * 0.031) + sin(world.y * 0.043 + world.x * 0.012)
	if noise > 0.996:
		return Color("f2dc91")
	if noise > 0.992:
		return Color("e4a196")
	if noise > 0.9:
		return Color("a5c98a")
	if noise < 0.12:
		return Color("7fa866")
	return Color("88b06e") if patch > 1.1 else Color("91b977")

# --- Desenho ---

func _draw_backdrop() -> void:
	backdrop_draws += 1
	var c := backdrop
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.13, 0.09, 0.87))
	c.draw_style_box(EcoTheme.panel(EcoTheme.PAPER, 18), Rect2(80, 66, 1120, 590))
	# Base de madeira da maquete.
	var frame := MAP.grow(8)
	c.draw_rect(Rect2(frame.position + Vector2(4, 6), frame.size), Color(0.06, 0.03, 0.01, 0.3))
	c.draw_rect(frame, EcoTheme.WOOD_OUTLINE)
	c.draw_rect(frame.grow(-2), EcoTheme.WOOD)
	c.draw_rect(Rect2(frame.position + Vector2(2, 2), Vector2(frame.size.x - 4, 2)), EcoTheme.WOOD_HIGHLIGHT)
	c.draw_rect(Rect2(frame.position.x + 2, frame.end.y - 4, frame.size.x - 4, 2), EcoTheme.WOOD_SHADOW)
	c.draw_texture_rect(ground(), MAP, false)
	c.draw_rect(MAP.grow(1), EcoTheme.WOOD_OUTLINE, false, 1)
	for point in [frame.position + Vector2(4, 4), Vector2(frame.end.x - 4, frame.position.y + 4), Vector2(frame.position.x + 4, frame.end.y - 4), frame.end - Vector2(4, 4)]:
		EcoTheme.draw_rivet(c, point.floor())
	# Margens: pedras, juncos e vitórias-régias longe das travessias.
	for y in [212.0, 300.0, 420.0, 520.0]:
		var span := river_span(y)
		WorldProps.draw_bank_rock(c, Vector2(span.x - 8, y), 4.0)
		WorldProps.draw_bank_rock(c, Vector2(span.y + 9, y + 22), 3.0)
	for y in [198.0, 306.0, 400.0, 546.0]:
		var span := river_span(y)
		WorldProps.draw_reeds(c, Vector2(span.x - 3, y), 3, int(y))
		WorldProps.draw_reeds(c, Vector2(span.y + 4, y + 14), 2, int(y) + 3)
	for pad in [[204.0, 5.0, false], [404.0, 6.0, true], [530.0, 5.0, false]]:
		var span := river_span(pad[0])
		WorldProps.draw_lily_pad(c, Vector2((span.x + span.y) * 0.5 + 6, pad[0]), pad[1], pad[2])
	var trees := DECOR_TREES.duplicate()
	trees.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	for tree in trees:
		_draw_tree(c, tree[0], tree[1])

## Mesma árvore do mundo (copa arredondada com sombra), em escala de maquete.
static func _draw_tree(c: CanvasItem, base: Vector2, scale_factor: float, crown := Color("457851")) -> void:
	c.draw_set_transform(base, 0, Vector2.ONE * scale_factor)
	CharacterArt.draw_shadow(c, Vector2.ZERO)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-11, 4), Vector2(-5, -7), Vector2(-7, -38), Vector2(4, -42), Vector2(7, -8), Vector2(13, 3), Vector2(4, 1), Vector2(0, 5)]), Color("725635"))
	c.draw_line(Vector2(-3, -30), Vector2(-2, 0), Color("a18150"), 3)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-35, -39), Vector2(-38, -50), Vector2(-30, -60), Vector2(-22, -62), Vector2(-17, -74), Vector2(-6, -79), Vector2(9, -78), Vector2(20, -72), Vector2(22, -64), Vector2(33, -60), Vector2(39, -49), Vector2(36, -36), Vector2(31, -32), Vector2(27, -22), Vector2(14, -17), Vector2(3, -20), Vector2(-8, -15), Vector2(-23, -18), Vector2(-30, -26), Vector2(-36, -30)]), crown.darkened(0.27))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-32, -48), Vector2(-25, -57), Vector2(-15, -60), Vector2(-12, -71), Vector2(1, -75), Vector2(15, -71), Vector2(18, -62), Vector2(31, -55), Vector2(35, -44), Vector2(26, -35), Vector2(16, -36), Vector2(8, -30), Vector2(-5, -33), Vector2(-15, -29), Vector2(-26, -34)]), crown)
	for patch in [Rect2(-20, -52, 11, 4), Rect2(-6, -66, 13, 5), Rect2(14, -51, 12, 4), Rect2(-6, -43, 9, 3), Rect2(-23, -44, 5, 3)]:
		c.draw_rect(patch, crown.lightened(0.18))
	c.draw_set_transform(Vector2.ZERO)

## Trecho de tábuas visível no momento, em parâmetro de a → b (x = início, y = fim).
func deck_range(index: int) -> Vector2:
	if testing:
		for i in anim_edges.size():
			var e: Dictionary = anim_edges[i]
			if e.route != index:
				continue
			var extra := reveal if i == current and phase == "build" and sub == "place" else 0.0
			var amount: float = (e.built + extra) / float(e.units)
			return Vector2(1.0 - amount, 1.0) if e.reverse else Vector2(0.0, amount)
		# Trecho escolhido fora do caminho testado: o jogador ainda não montou.
		return Vector2.ZERO
	return Vector2(0, 1) if selected.has(index) else Vector2.ZERO

func _draw_decks() -> void:
	decks_draws += 1
	var c := decks
	var pulse := 0.5 + 0.5 * sin(anim_clock * 9.0)
	for index in FirstTask.ROUTES.size():
		var edge: Dictionary = FirstTask.ROUTES[index]
		var a: Vector2 = POINTS[edge.a]
		var b: Vector2 = POINTS[edge.b]
		if show_solution_hint and index in [0, 1]:
			c.draw_line(a, b, Color(EcoTheme.FOCUS_GOLD, 0.65), 30)
		if index == hovered:
			c.draw_line(a, b, Color(1.0, 0.93, 0.62, 0.55), 34)
			c.draw_line(a, b, Color(1.0, 0.98, 0.85, 0.5), 26)
		var cracking := index == failed_index or (phase == "crack" and index == weak_index)
		if cracking:
			var glow := 0.4 if index == failed_index else 0.25 + 0.25 * pulse
			c.draw_line(a, b, Color(EcoTheme.ERROR_RED, glow), DECK_HALF * 2 + 10)
		var shown := deck_range(index)
		if shown.y - shown.x < 0.999:
			if shown.x > 0.001:
				_draw_trail(c, a, b, 0.0, shown.x)
			if shown.y < 0.999:
				_draw_trail(c, a, b, maxf(shown.y, 0.0), 1.0)
		if shown.y > shown.x:
			_draw_deck(c, a, b, index, shown.x, shown.y, cracking)
	for index in CUT_TREES:
		_draw_cut_tree(c, index)
	for id in POINTS:
		if id == "S":
			_draw_start_sign(c, POINTS[id])
		elif id == "V":
			_draw_nursery_sign(c, POINTS[id])
		else:
			_draw_stake(c, POINTS[id], id)
	for index in FirstTask.ROUTES.size():
		_draw_seal(c, index)

## Trilha ainda vazia: terra pisada, linha de giz tracejada e estacas com corda.
func _draw_trail(c: CanvasItem, a: Vector2, b: Vector2, t0: float, t1: float) -> void:
	var length := a.distance_to(b)
	var direction := (b - a) / length
	var side := Vector2(-direction.y, direction.x)
	var p0 := a + direction * length * t0
	var p1 := a + direction * length * t1
	c.draw_line(p0, p1, Color(0.55, 0.44, 0.28, 0.22), 14)
	var s := 0.0
	while s < length:
		var dash_end := minf(s + 6.0, length)
		if s / length >= t0 and dash_end / length <= t1:
			c.draw_line(a + direction * s, a + direction * dash_end, Color(0.98, 0.97, 0.9, 0.9), 2)
		s += 12.0
	var stakes: Array = []
	var count := maxi(2, int(length / 38.0))
	for k in range(1, count):
		var t := float(k) / count
		if t >= t0 and t <= t1:
			stakes.append(a.lerp(b, t))
	for sign_side in [-1.0, 1.0]:
		var previous := Vector2.INF
		for point: Vector2 in stakes:
			var stake: Vector2 = (point + side * sign_side * (DECK_HALF + 2)).round()
			if previous != Vector2.INF:
				c.draw_line(previous + Vector2(0, -4), stake + Vector2(0, -4), Color("d9c08a"), 1)
			c.draw_rect(Rect2(stake + Vector2(-1, -6), Vector2(3, 7)), EcoTheme.WOOD_OUTLINE)
			c.draw_rect(Rect2(stake + Vector2(0, -6), Vector2(1, 5)), EcoTheme.WOOD_HIGHLIGHT)
			previous = stake

## Passarela: tábuas transversais com pregos e sombra; sobre o rio vira ponte com
## pilares e corrimão.
func _draw_deck(c: CanvasItem, a: Vector2, b: Vector2, index: int, t0: float, t1: float, cracking: bool) -> void:
	var length := a.distance_to(b)
	var direction := (b - a) / length
	var side := Vector2(-direction.y, direction.x)
	var count := maxi(1, int(length / SLAT_STEP))
	var step := length / count
	var p0 := a + direction * length * t0
	var p1 := a + direction * length * t1
	var crack := clampf(crack_t / CRACK_TIME, 0.0, 1.0) if cracking else 0.0
	c.draw_line(p0 + Vector2(3, 5), p1 + Vector2(3, 5), Color(0.08, 0.1, 0.06, 0.3), DECK_HALF * 2 + 2)
	var bridge: Array = []
	for i in count:
		var center: Vector2 = a + direction * (i + 0.5) * step
		var t := (i + 0.5) / count
		if t >= t0 and t <= t1 and over_water(center, 7.0):
			bridge.append(i)
	for i in bridge:
		if i % 3 != 0:
			continue
		var center: Vector2 = a + direction * (i + 0.5) * step
		for sign_side in [-1.0, 1.0]:
			var post: Vector2 = (center + side * sign_side * (DECK_HALF - 1)).round()
			c.draw_rect(Rect2(post + Vector2(-2, 0), Vector2(5, 10)), Color("4e3a27"))
			c.draw_rect(Rect2(post + Vector2(-3, 8), Vector2(7, 1)), Color(0.85, 0.93, 0.92, 0.75))
	for sign_side in [-1.0, 1.0]:
		c.draw_line(p0 + side * sign_side * (DECK_HALF - 2), p1 + side * sign_side * (DECK_HALF - 2), EcoTheme.WOOD_SHADOW, 3)
	for i in count:
		var t := (i + 0.5) / count
		if t < t0 or t > t1:
			continue
		var center: Vector2 = a + direction * (i + 0.5) * step
		var tone: Color = SLAT_TONES[int(_hash(index * 97 + i, 11) * 3.999)]
		var half_along := direction * (step - 1.4) * 0.5
		var across := side * DECK_HALF
		var near_fail := cracking and center.distance_to(fail_point) < 10.0
		if near_fail and crack >= 0.3:
			# A tábua cedeu: buraco escuro e pedaços tortos caindo.
			var drop := (crack - 0.3) / 0.7
			c.draw_colored_polygon(PackedVector2Array([center - half_along - across * 0.8, center + half_along - across * 0.8, center + half_along + across * 0.8, center - half_along + across * 0.8]), Color(0.16, 0.12, 0.08, 0.75))
			if drop < 1.0:
				for piece in [-1.0, 1.0]:
					var piece_center: Vector2 = center + across * piece * 0.5 + Vector2(0, drop * 10.0)
					var tilt := side.rotated(piece * (0.5 + drop * 0.6)) * DECK_HALF * 0.45
					c.draw_line(piece_center - tilt, piece_center + tilt, Color(tone.darkened(0.25), 1.0 - drop), step - 1.4)
			continue
		if near_fail:
			tone = tone.darkened(crack * 1.4)
		c.draw_colored_polygon(PackedVector2Array([center - half_along - across, center + half_along - across, center + half_along + across, center - half_along + across]), EcoTheme.WOOD_OUTLINE)
		var inner_along := direction * maxf(step - 3.0, 1.0) * 0.5
		var inner_across := side * (DECK_HALF - 1.0)
		c.draw_colored_polygon(PackedVector2Array([center - inner_along - inner_across, center + inner_along - inner_across, center + inner_along + inner_across, center - inner_along + inner_across]), tone)
		c.draw_line(center - inner_along * 0.4 - inner_across * 0.85, center - inner_along * 0.4 + inner_across * 0.85, tone.lightened(0.2), 1)
		if _hash(index * 31 + i, 5) > 0.6:
			c.draw_line(center + inner_along * 0.3 - inner_across * 0.3, center + inner_along * 0.3 + inner_across * 0.2, tone.darkened(0.2), 1)
		for sign_side in [-1.0, 1.0]:
			c.draw_rect(Rect2((center + side * sign_side * (DECK_HALF - 3.5)).round() - Vector2(1, 1), Vector2(2, 2)), Color("3b3328"))
		if near_fail and crack > 0.05:
			var zig := side * DECK_HALF * 0.8
			c.draw_polyline(PackedVector2Array([center - zig, center - zig * 0.3 + direction * 1.5, center + zig * 0.2 - direction * 1.5, center + zig]), Color("2a1a10"), 1)
	if bridge.size() > 1:
		for sign_side in [-1.0, 1.0]:
			var tops := PackedVector2Array()
			for i in bridge:
				if i % 3 != 0 and i != bridge[0] and i != bridge[-1]:
					continue
				var base: Vector2 = (a + direction * (i + 0.5) * step + side * sign_side * (DECK_HALF + 1.5)).round()
				c.draw_line(base, base + Vector2(0, -7), EcoTheme.WOOD_OUTLINE, 3)
				c.draw_line(base, base + Vector2(0, -7), EcoTheme.WOOD_LIGHT, 1)
				tops.append(base + Vector2(0, -7))
			if tops.size() > 1:
				c.draw_polyline(tops, EcoTheme.WOOD_OUTLINE, 3)
				c.draw_polyline(tops, EcoTheme.WOOD_HIGHLIGHT, 1)

func _draw_cut_tree(c: CanvasItem, index: int) -> void:
	var base: Vector2 = CUT_TREES[index]
	var strong := selected.has(index) or index == hovered
	_draw_tree(c, base, 0.62)
	var center := base + Vector2(0, -24)
	var arm := 7.0 if strong else 5.0
	var color := Color(0.75, 0.15, 0.1, 0.95 if strong else 0.6)
	c.draw_line(center - Vector2(arm, arm), center + Vector2(arm, arm), Color(1, 0.96, 0.9, 0.7 if strong else 0.4), 5 if strong else 4)
	c.draw_line(center - Vector2(arm, -arm), center + Vector2(arm, -arm), Color(1, 0.96, 0.9, 0.7 if strong else 0.4), 5 if strong else 4)
	c.draw_line(center - Vector2(arm, arm), center + Vector2(arm, arm), color, 3 if strong else 2)
	c.draw_line(center - Vector2(arm, -arm), center + Vector2(arm, -arm), color, 3 if strong else 2)

func _draw_stake(c: CanvasItem, point: Vector2, letter: String) -> void:
	var p := point.round()
	# N fica colado à borda de cima e B/C têm trechos chegando por cima: a placa vai
	# numa estaca logo abaixo do apoio, onde não cobre nenhum trecho.
	var below := letter in ["N", "B", "C"]
	var foot := p + (Vector2(0, 33) if below else Vector2(0, 5))
	CharacterArt.draw_shadow(c, foot)
	c.draw_rect(Rect2(foot + Vector2(-2, -14), Vector2(5, 14)), EcoTheme.WOOD_OUTLINE)
	c.draw_rect(Rect2(foot + Vector2(-1, -14), Vector2(2, 13)), EcoTheme.WOOD_LIGHT)
	c.draw_rect(Rect2(p + Vector2(-3, -3), Vector2(6, 6)), EcoTheme.WOOD_OUTLINE)
	c.draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 4)), EcoTheme.BRASS)
	var plate := Rect2(p + (Vector2(-11, 8) if below else Vector2(-11, -28)), Vector2(22, 20))
	c.draw_rect(Rect2(plate.position + Vector2(1, 2), plate.size), Color(0.06, 0.03, 0.01, 0.35))
	c.draw_rect(plate, EcoTheme.WOOD_OUTLINE)
	c.draw_rect(plate.grow(-1), EcoTheme.WOOD)
	c.draw_rect(Rect2(plate.position + Vector2(1, 1), Vector2(plate.size.x - 2, 2)), EcoTheme.WOOD_HIGHLIGHT)
	_centered_text(c, letter, Rect2(plate.position + Vector2(0, 1), plate.size), 15, EcoTheme.PARCHMENT_PAGE)

func _board(c: CanvasItem, rect: Rect2, title: String) -> void:
	for x in [rect.position.x + 8, rect.end.x - 12]:
		c.draw_rect(Rect2(x, rect.end.y - 2, 4, 8), EcoTheme.WOOD_OUTLINE)
		c.draw_rect(Rect2(x + 1, rect.end.y - 2, 1, 7), EcoTheme.WOOD_LIGHT)
	c.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0.06, 0.03, 0.01, 0.35))
	c.draw_rect(rect, EcoTheme.WOOD_OUTLINE)
	c.draw_rect(rect.grow(-2), EcoTheme.WOOD_LIGHT)
	c.draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, 2)), EcoTheme.WOOD_HIGHLIGHT)
	c.draw_rect(Rect2(rect.position.x + 2, rect.end.y - 4, rect.size.x - 4, 2), EcoTheme.WOOD_SHADOW)
	_centered_text(c, title, rect, 14, EcoTheme.PARCHMENT_PAGE, true)

## Partida: placa de madeira e bandeirinha verde e amarela.
func _draw_start_sign(c: CanvasItem, point: Vector2) -> void:
	var p := point.round()
	CharacterArt.draw_shadow(c, p + Vector2(0, 4))
	c.draw_rect(Rect2(p + Vector2(-1, -34), Vector2(3, 38)), EcoTheme.WOOD_OUTLINE)
	c.draw_rect(Rect2(p + Vector2(0, -34), Vector2(1, 37)), EcoTheme.WOOD_HIGHLIGHT)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(2, -34), p + Vector2(22, -28), p + Vector2(2, -21)]), Color("3c7449"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(2, -31), p + Vector2(13, -28), p + Vector2(2, -25)]), EcoTheme.BRASS_LIGHT)
	c.draw_rect(Rect2(p + Vector2(-2, -37), Vector2(5, 4)), EcoTheme.BRASS)
	_board(c, Rect2(p + Vector2(-36, 16), Vector2(72, 22)), "Partida")

## Viveiro: placa de madeira com uma mudinha ao lado.
func _draw_nursery_sign(c: CanvasItem, point: Vector2) -> void:
	var p := point.round()
	CharacterArt.draw_shadow(c, p + Vector2(0, 4))
	c.draw_rect(Rect2(p + Vector2(-9, -6), Vector2(18, 10)), Color("6b4f33"))
	c.draw_rect(Rect2(p + Vector2(-8, -6), Vector2(16, 3)), Color("8a6a45"))
	WorldProps.draw_seedling(c, "Ipê-amarelo", "grown", 0.6, 0, p + Vector2(0, -2))
	_board(c, Rect2(p + Vector2(-36, 16), Vector2(72, 22)), "Viveiro")

## Selo do trecho: pilha de tábuas com o custo e escudo com a resistência.
func _draw_seal(c: CanvasItem, index: int) -> void:
	var edge: Dictionary = FirstTask.ROUTES[index]
	var a: Vector2 = POINTS[edge.a]
	var b: Vector2 = POINTS[edge.b]
	var direction := (b - a).normalized()
	var side := Vector2(-direction.y, direction.x)
	if side.y > 0 or (absf(side.y) < 0.01 and side.x > 0):
		side = -side
	var center := ((a + b) * 0.5 + side * 26.0).round()
	var strength := _strength(index)
	var strong := strength >= 3
	var rect := Rect2(center - Vector2(36, 12), Vector2(72, 24))
	c.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0.06, 0.03, 0.01, 0.28))
	c.draw_rect(rect, EcoTheme.FOCUS_GOLD if index == hovered else EcoTheme.BROWN_MUTED)
	c.draw_rect(rect.grow(-1), EcoTheme.PARCHMENT_PAGE)
	c.draw_rect(Rect2(rect.position.x + 1, rect.end.y - 3, rect.size.x - 2, 2), EcoTheme.PARCHMENT_DEEP)
	if index == hovered:
		c.draw_rect(rect.grow(1), EcoTheme.FOCUS_GOLD, false, 2)
	var origin := rect.position
	for k in 3:
		var plank := Rect2(origin + Vector2(5 + (k % 2) * 2, 15 - k * 4), Vector2(15, 4))
		c.draw_rect(plank, EcoTheme.WOOD_OUTLINE)
		c.draw_rect(Rect2(plank.position + Vector2(1, 1), Vector2(13, 2)), SLAT_TONES[k])
		c.draw_rect(Rect2(plank.position + Vector2(2, 1), Vector2(5, 1)), EcoTheme.WOOD_HIGHLIGHT)
	_centered_text(c, str(edge.cost), Rect2(origin + Vector2(22, 0), Vector2(14, 24)), 17, EcoTheme.BROWN_INK, true)
	c.draw_rect(Rect2(origin + Vector2(37, 4), Vector2(1, 16)), EcoTheme.PARCHMENT_DEEP)
	var shield_color := EcoTheme.SUCCESS_GREEN if strong else EcoTheme.ERROR_RED
	var s := origin + Vector2(41, 5)
	var shield := PackedVector2Array([s, s + Vector2(11, 0), s + Vector2(11, 7), s + Vector2(5.5, 13), s + Vector2(0, 7)])
	c.draw_colored_polygon(shield, EcoTheme.SUCCESS_EDGE if strong else EcoTheme.ERROR_EDGE)
	var inner := PackedVector2Array([s + Vector2(1.5, 1.5), s + Vector2(9.5, 1.5), s + Vector2(9.5, 6.5), s + Vector2(5.5, 11), s + Vector2(1.5, 6.5)])
	c.draw_colored_polygon(inner, shield_color)
	c.draw_rect(Rect2(s + Vector2(2, 2), Vector2(3, 2)), Color(1, 1, 1, 0.45))
	c.draw_string(EcoTheme.DISPLAY, origin + Vector2(54, 17), "R%d" % strength, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, EcoTheme.SUCCESS_EDGE if strong else EcoTheme.ERROR_INK)

func _centered_text(c: CanvasItem, text: String, rect: Rect2, font_size: int, color: Color, display := false) -> void:
	var font: Font = EcoTheme.DISPLAY if display else EcoTheme.FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := (rect.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	var at := (rect.position + Vector2((rect.size.x - width) * 0.5, baseline)).round()
	if color.v > 0.7:
		c.draw_string(font, at + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(EcoTheme.WOOD_OUTLINE, 0.85))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_actors() -> void:
	var c := actors
	var has_backpack := task != null and task.has_backpack
	var cart_foot := CART_HOME
	var direction := Vector2.RIGHT
	if phase != "":
		cart_foot = cart_position
		direction = cart_dir
	var crack := clampf(crack_t / CRACK_TIME, 0.0, 1.0) if phase in ["crack", "broken"] else 0.0
	var tilt := 0.0
	if crack > 0.0:
		var settle := clampf(crack / 0.35, 0.0, 1.0)
		tilt = 0.26 * settle + sin(crack_t * 26.0) * 0.08 * (1.0 - crack)
		cart_foot += Vector2(0, 4 * settle)
	var lia_foot := cart_foot - direction * 24.0 + Vector2(0, 1)
	var step := int(anim_clock * 10.0) % 4 if cart_moving else -1
	var entries: Array = []
	entries.append({"y": lia_foot.y, "kind": "lia", "foot": lia_foot.round(), "dir": direction, "step": step})
	entries.append({"y": cart_foot.y, "kind": "cart", "foot": cart_foot.round(), "dir": direction, "tilt": tilt})
	if phase != "":
		var foot := worker_pos
		if phase == "party":
			foot += Vector2(0, -absf(sin(party_t * 11.0)) * 5.0)
		entries.append({"y": worker_pos.y, "kind": "worker", "foot": foot.round()})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.y < b.y)
	for entry in entries:
		match entry.kind:
			"lia": CharacterArt.draw_lia(c, entry.foot, entry.dir, entry.step)
			"cart": _draw_cart(c, entry.foot, entry.dir.x >= -0.01, entry.tilt)
			"worker": _draw_worker(c, entry.foot, has_backpack)
	for particle in particles:
		var fade: float = 1.0 - particle.age / particle.life
		match particle.kind:
			"dust": c.draw_circle(particle.p, 2.0 + particle.age * 9.0, Color(particle.color, 0.7 * fade))
			"chip": c.draw_rect(Rect2(particle.p.round(), particle.size), Color(particle.color, minf(1.0, fade * 2.0)))
			"leaf":
				var flip := absf(sin(particle.age * 9.0 + particle.phase))
				c.draw_rect(Rect2(particle.p.round(), Vector2(maxf(1.0, 4.0 * flip), 2)), Color(particle.color, minf(1.0, fade * 2.5)))
	if failed_index >= 0 or phase == "crack":
		_draw_fail_marker(c)
	if testing:
		var chip := Rect2(MAP.end.x - 196, MAP.end.y - 30, 188, 22)
		c.draw_rect(chip, Color(EcoTheme.WOOD_OUTLINE, 0.8))
		c.draw_rect(chip.grow(-1), Color(EcoTheme.PARCHMENT_PAGE, 0.92))
		_centered_text(c, "Esc ou clique: pular teste", chip, 13, EcoTheme.BROWN_INK)

func _draw_worker(c: CanvasItem, foot: Vector2, has_backpack: bool) -> void:
	if phase == "build" and sub == "place":
		var progress := sub_t / PLACE_TIME
		var frame := "kneel_0"
		if progress >= 0.82:
			frame = "tool_2"
		elif progress >= 0.65:
			frame = "tool_0"
		elif progress >= 0.3:
			frame = "kneel_1"
		var facing := CharacterArt.cardinal(worker_dir)
		var hand := foot + CharacterArt.action_hand(facing, frame)
		var behind := facing == Vector2.UP
		CharacterArt.draw_shadow(c, foot)
		if behind and frame.begins_with("tool"):
			_draw_hammer(c, hand, frame)
		CharacterArt.draw_action(c, foot, facing, frame, has_backpack)
		if not behind and frame.begins_with("tool"):
			_draw_hammer(c, hand, frame)
		return
	var walking := worker_moving
	var step := int(anim_clock * 12.0) % 4 if walking else -1
	var facing := worker_dir if phase != "party" and phase != "done" else Vector2.DOWN
	CharacterArt.draw_character(c, CharacterArt.player_texture(has_backpack), foot, facing, step)
	if walking and phase == "build" and sub == "walk":
		# Leva a próxima tábua debaixo do braço.
		var plank := Rect2(foot + Vector2(-9, -23), Vector2(18, 4))
		c.draw_rect(plank, EcoTheme.WOOD_OUTLINE)
		c.draw_rect(plank.grow(-1), SLAT_TONES[placed_log.size() % SLAT_TONES.size()])

func _draw_hammer(c: CanvasItem, hand: Vector2, frame: String) -> void:
	var head := hand + (Vector2(0, -7) if frame == "tool_0" else Vector2(3, 2))
	c.draw_line(hand, head, Color("7a5232"), 2)
	c.draw_rect(Rect2(head + Vector2(-3, -2), Vector2(6, 3)), Color("566266"))
	c.draw_rect(Rect2(head + Vector2(-3, -2), Vector2(6, 1)), Color("bdcfce"))

## Carrinho de madeira com dois caixotes de mudas; vira para o lado do movimento.
func _draw_cart(c: CanvasItem, foot: Vector2, facing_right: bool, tilt: float) -> void:
	CharacterArt.draw_shadow(c, foot + Vector2(0, -1))
	c.draw_set_transform(foot, tilt if facing_right else -tilt, Vector2(1 if facing_right else -1, 1))
	c.draw_line(Vector2(-14, -12), Vector2(-25, -19), EcoTheme.WOOD_OUTLINE, 3)
	c.draw_line(Vector2(-14, -12), Vector2(-25, -19), EcoTheme.WOOD_LIGHT, 1)
	c.draw_rect(Rect2(-17, -17, 34, 11), EcoTheme.WOOD_OUTLINE)
	c.draw_rect(Rect2(-16, -16, 32, 9), EcoTheme.WOOD)
	c.draw_rect(Rect2(-16, -16, 32, 2), EcoTheme.WOOD_HIGHLIGHT)
	for x in [-6, 5]:
		c.draw_rect(Rect2(x, -14, 1, 6), EcoTheme.WOOD_GRAIN)
	for x in [-15, 1]:
		c.draw_rect(Rect2(x, -27, 14, 11), EcoTheme.WOOD_OUTLINE)
		c.draw_rect(Rect2(x + 1, -26, 12, 9), Color("c9a063"))
		c.draw_rect(Rect2(x + 1, -22, 12, 1), Color("9b7546"))
		for k in 3:
			var leaf := Vector2(x + 2 + k * 4, -31 - (k % 2) * 2)
			c.draw_rect(Rect2(leaf, Vector2(3, 5)), EcoTheme.LEAF_DARK)
			c.draw_rect(Rect2(leaf + Vector2(1, -1), Vector2(2, 3)), EcoTheme.LEAF)
	var roll := anim_clock * 9.0 if cart_moving else 0.0
	for x in [-9.0, 9.0]:
		var hub := Vector2(x, -4)
		c.draw_circle(hub, 5.5, EcoTheme.WOOD_OUTLINE)
		c.draw_circle(hub, 4.0, Color("7a5232"))
		var spoke := Vector2(3.5, 0).rotated(roll)
		c.draw_line(hub - spoke, hub + spoke, EcoTheme.WOOD_OUTLINE, 1)
		c.draw_line(hub - spoke.orthogonal(), hub + spoke.orthogonal(), EcoTheme.WOOD_OUTLINE, 1)
		c.draw_rect(Rect2(hub - Vector2(1, 1), Vector2(2, 2)), EcoTheme.BRASS)
	c.draw_set_transform(Vector2.ZERO)

## Marca clara do ponto que cedeu: anel vermelho e plaquinha com a resistência.
func _draw_fail_marker(c: CanvasItem) -> void:
	var index := failed_index if failed_index >= 0 else weak_index
	if index < 0:
		return
	var pulse := 0.5 + 0.5 * sin(anim_clock * 8.0)
	c.draw_arc(fail_point, 20.0 + pulse * 2.0, 0, TAU, 24, Color(EcoTheme.ERROR_RED, 0.85), 2)
	if phase == "crack" and crack_t < CRACK_TIME * 0.5:
		return
	# A placa fica do lado oposto ao selo do trecho, sem cobrir placas nem o carrinho.
	var edge: Dictionary = FirstTask.ROUTES[index]
	var direction: Vector2 = (POINTS[edge.b] - POINTS[edge.a]).normalized()
	var away := Vector2(-direction.y, direction.x)
	if away.y < 0 or (absf(away.y) < 0.01 and away.x < 0):
		away = -away
	var tag_center := fail_point + away * 46.0
	var tag := Rect2((tag_center - Vector2(44, 11)).round(), Vector2(88, 22))
	var ring_edge := fail_point + (tag_center - fail_point).normalized() * 22.0
	c.draw_line(ring_edge, tag_center, EcoTheme.ERROR_EDGE, 3)
	c.draw_line(ring_edge, tag_center, EcoTheme.ERROR_RED, 1)
	c.draw_rect(Rect2(tag.position + Vector2(2, 3), tag.size), Color(0.06, 0.03, 0.01, 0.3))
	c.draw_rect(tag, EcoTheme.ERROR_EDGE)
	c.draw_rect(tag.grow(-1), EcoTheme.ERROR_RED)
	_centered_text(c, "Cedeu! R%d < 3" % _strength(index), tag, 13, Color.WHITE, true)
