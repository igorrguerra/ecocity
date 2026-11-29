class_name ShelterMinigame
extends VBoxContainer
## Desafio 1 (Cap. 3): mapa das rotas seguras, num pergaminho dentro da janela de madeira.
## Clique nas trilhas para traçar o caminho do morador até o abrigo e aperte Guiar.
## Um marcador anda pelo caminho: alagada, escada (Dona Cida) ou falta de tempo param
## o morador. Aprovado, ele chega ao abrigo e a próxima rodada começa com o rio mais alto.
## As regras ficam em StormTask (evaluate_route/submit_route).
signal guided(result: Dictionary)
signal completed
signal cancelled

const CANVAS_SIZE := Vector2(720, 330)
const SCALE_Y := 330.0 / 380.0
const WALK_SPEED := 2.6
const RIVER_X := 676.0
const PORTRAIT_COLORS := {"bento": Color("3f8fb2"), "cida": Color("b65a7a"), "tiago": Color("e0a03a")}

var task: StormTask
var selected: Array = []
var hover := -1
var cursor := 0
var feedback := ""
var feedback_ok := false
var walking := false
var walk_path: Array = []
var walk_reach := 0
var walk_t := 0.0
var walk_result: Dictionary = {}
var clock := 0.0
var show_hint := false
var done := false
var canvas: Control
var status: Label
var info: Label
var guide_button: Button
var clear_button: Button
var hint_button: Button
var back_button: Button

func setup(storm: StormTask) -> ShelterMinigame:
	task = storm
	name = "ShelterMinigame"
	add_theme_constant_override("separation", 10)
	info = EcoTheme.label("", 18, EcoTheme.BROWN_INK)
	info.add_theme_font_override("font", EcoTheme.DISPLAY)
	add_child(info)
	canvas = Control.new()
	canvas.name = "RouteMap"
	canvas.custom_minimum_size = CANVAS_SIZE
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_canvas)
	canvas.gui_input.connect(_canvas_input)
	add_child(canvas)
	status = EcoTheme.label("", 17, EcoTheme.BROWN_INK)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(CANVAS_SIZE.x, 44)
	add_child(status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	guide_button = EcoTheme.wood_button("Guiar  [Enter]", guide, true)
	guide_button.custom_minimum_size = Vector2(190, 42)
	row.add_child(guide_button)
	clear_button = EcoTheme.wood_button("Limpar", clear)
	clear_button.custom_minimum_size = Vector2(120, 42)
	row.add_child(clear_button)
	hint_button = EcoTheme.wood_button("Dica", toggle_hint)
	hint_button.custom_minimum_size = Vector2(110, 42)
	row.add_child(hint_button)
	back_button = EcoTheme.wood_button("Voltar  [Esc]", escape)
	back_button.custom_minimum_size = Vector2(150, 42)
	row.add_child(back_button)
	_refresh()
	return self

func _ready() -> void:
	guide_button.grab_focus.call_deferred()

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	clock += delta
	if walking:
		walk_t += delta * WALK_SPEED
		if walk_t >= float(walk_reach) + (0.0 if walk_result.ok else 0.5):
			_finish_walk()
	if is_instance_valid(canvas):
		canvas.queue_redraw()

func round_info() -> Dictionary:
	return task.current_round()

static func node_point(id: String) -> Vector2:
	var p: Vector2 = StormTask.NODES[id][1]
	return Vector2(p.x, p.y * SCALE_Y)

func toggle_edge(edge: int) -> void:
	if walking or done or edge < 0:
		return
	if selected.has(edge): selected.erase(edge)
	else: selected.append(edge)
	feedback = ""
	_refresh()

func clear() -> void:
	if walking: return
	selected.clear()
	feedback = ""
	_refresh()

func toggle_hint() -> void:
	show_hint = not show_hint
	_refresh()

## Guiar: avalia pela regra; o marcador anda até onde o caminho permitir.
func guide() -> void:
	if walking or done:
		return
	if selected.is_empty():
		feedback = StormTask.route_message(task.round_index, {"reason": "vazio"})
		feedback_ok = false
		_refresh()
		return
	var preview := StormTask.evaluate_route(task.round_index, selected)
	if preview.reason == "desconectado" or preview.path.size() < 2:
		# Sem caminho contínuo não há o que animar.
		_commit(preview)
		return
	walk_result = preview
	walk_path = preview.path
	walk_reach = int(preview.reach)
	walk_t = 0.0
	walking = true
	_refresh()

## Pula a caminhada (Esc/Enter durante a animação, testes).
func skip_walk() -> void:
	if walking:
		walk_t = float(walk_reach) + 1.0
		_finish_walk()

func _finish_walk() -> void:
	walking = false
	_commit(walk_result)

func _commit(preview: Dictionary) -> void:
	var round_number := task.round_index
	var result := task.submit_route(selected)
	feedback = StormTask.route_message(round_number, result)
	feedback_ok = result.ok
	guided.emit(result)
	if result.ok:
		selected.clear()
		show_hint = false
		if task.stage != StormTask.Stage.SHELTER:
			done = true
			set_process(false)
			completed.emit()
			return
	else:
		EcoTheme.shake(canvas, 6.0, 0.3)
	_refresh()

func escape() -> void:
	if walking:
		skip_walk()
		return
	if done:
		return
	done = true
	set_process(false)
	cancelled.emit()

func _input(event: InputEvent) -> void:
	if done or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_E:
			if walking: skip_walk()
			else:
				var focused := get_viewport().gui_get_focus_owner()
				if focused is Button and focused != guide_button and focused.get_parent() == guide_button.get_parent():
					focused.pressed.emit()
				else:
					guide()
		KEY_ESCAPE: escape()
		KEY_LEFT, KEY_UP:
			cursor = posmod(cursor - 1, StormTask.EDGES.size())
			hover = cursor
		KEY_RIGHT, KEY_DOWN:
			cursor = posmod(cursor + 1, StormTask.EDGES.size())
			hover = cursor
		KEY_SPACE: toggle_edge(cursor)
		_: return
	get_viewport().set_input_as_handled()
	canvas.queue_redraw()

func _canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var near := edge_at(event.position)
		if near != hover:
			hover = near
			canvas.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_edge(edge_at(event.position))
		canvas.accept_event()

## Trilha mais próxima do ponto (até 14 px da linha), ou -1.
func edge_at(point: Vector2) -> int:
	var best := -1
	var best_distance := 14.0
	for i in StormTask.EDGES.size():
		var a := node_point(StormTask.EDGES[i][0])
		var b := node_point(StormTask.EDGES[i][1])
		var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
		var distance := point.distance_to(closest)
		if distance < best_distance and point.distance_to(a) > 14 and point.distance_to(b) > 14:
			best_distance = distance
			best = i
	return best

func _refresh() -> void:
	if task.stage != StormTask.Stage.SHELTER and not done:
		return
	var info_round := round_info()
	var who: String = StormTask.SHELTER_NAMES[info_round.who]
	var rule := "  ·  sem escadas" if info_round.no_stairs else "  ·  passe na oficina" if info_round.via != "" else ""
	info.text = "Rodada %d/3  ·  %s  ·  água chega em %d min%s" % [mini(task.round_index + 1, 3), who, info_round.limit, rule]
	var minutes := 0
	for edge in selected:
		minutes += int(StormTask.EDGES[edge][2])
	if feedback != "":
		status.text = feedback
		status.add_theme_color_override("font_color", EcoTheme.SUCCESS_EDGE if feedback_ok else EcoTheme.ERROR_INK)
	elif walking:
		status.text = "%s está a caminho..." % who
		status.add_theme_color_override("font_color", EcoTheme.BROWN_INK)
	else:
		status.text = "Clique nas trilhas (ou setas + Espaço) para ligar %s ao abrigo. Trilhas azuis alagaram. Escolhido: %d min." % [who, minutes]
		status.add_theme_color_override("font_color", EcoTheme.BROWN_INK)
	hint_button.text = "Esconder dica" if show_hint else "Dica"
	if is_instance_valid(canvas):
		canvas.queue_redraw()

# --- Desenho -------------------------------------------------------------------------
func _draw_canvas() -> void:
	var c := canvas
	var info_round := round_info()
	var flooded: Array = info_round.flooded
	c.draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), EcoTheme.PARCHMENT_PAGE)
	c.draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), EcoTheme.PARCHMENT_DEEP, false, 3)
	# Manchas de grama e o morro do abrigo.
	for blob in [[Vector2(70, 270), 64], [Vector2(170, 60), 50], [Vector2(480, 290), 54], [Vector2(330, 160), 40]]:
		c.draw_circle(blob[0], blob[1], Color(0.62, 0.74, 0.5, 0.25))
	c.draw_circle(Vector2(78, 262), 44, Color(0.55, 0.47, 0.32, 0.18))
	# Rio cheio à direita: sobe a cada rodada.
	var rise := 10.0 * task.round_index
	var river := Rect2(RIVER_X - rise, 0, CANVAS_SIZE.x - RIVER_X + rise, CANVAS_SIZE.y)
	c.draw_rect(river, Color("6fa3b8"))
	for i in 14:
		var y := fposmod(i * 27.0 + clock * 40.0, CANVAS_SIZE.y)
		c.draw_line(Vector2(river.position.x + 6 + (i % 3) * 10, y), Vector2(river.position.x + 18 + (i % 3) * 10, y), Color("cfe8ee"), 2)
	c.draw_rect(Rect2(river.position.x - 3, 0, 3, CANVAS_SIZE.y), Color("4f86a0"))
	# Trilhas.
	var hint_edges: Array = StormTask.reference_route(mini(task.round_index, 2)) if show_hint else []
	for i in StormTask.EDGES.size():
		_draw_edge(c, i, flooded.has(i), selected.has(i), hover == i, hint_edges.has(i), info_round.no_stairs)
	# Pontos.
	for id in StormTask.NODES:
		_draw_node(c, id, info_round)
	# Moradores já no abrigo.
	for i in task.sheltered.size():
		var at := node_point("abrigo") + Vector2(-20 + i * 20, 30)
		_draw_person(c, at, PORTRAIT_COLORS[task.sheltered[i]])
	# Marcador do morador andando.
	if walking or done:
		pass
	var mover := node_point(info_round.from)
	if walking and walk_path.size() >= 2:
		var t := clampf(walk_t, 0.0, float(walk_reach) + (0.5 if not walk_result.ok else 0.0))
		var seg := mini(int(t), walk_path.size() - 2)
		var frac := t - seg
		if not walk_result.ok and seg >= walk_reach:
			frac = minf(frac, 0.45)
		mover = node_point(walk_path[seg]).lerp(node_point(walk_path[seg + 1]), clampf(frac, 0.0, 1.0))
		if not walk_result.ok and t >= walk_reach + 0.4 and walk_result.reason in ["alagada", "escada"]:
			for k in 6:
				var a := TAU * k / 6.0 + clock * 3.0
				c.draw_circle(mover + Vector2(cos(a), sin(a)) * 10.0, 2.5, Color("d7eef5"))
	if task.stage == StormTask.Stage.SHELTER:
		_draw_person(c, mover + Vector2(0, -2), PORTRAIT_COLORS[info_round.who], true)

func _draw_edge(c: Control, index: int, flooded: bool, chosen: bool, hovered: bool, hinted: bool, no_stairs: bool) -> void:
	var edge: Array = StormTask.EDGES[index]
	var a := node_point(edge[0])
	var b := node_point(edge[1])
	var dir := (b - a).normalized()
	var normal := Vector2(-dir.y, dir.x)
	if hinted:
		c.draw_line(a, b, Color(EcoTheme.FOCUS_GOLD, 0.55), 16)
	if hovered and not flooded:
		c.draw_line(a, b, Color(EcoTheme.FOCUS_GOLD, 0.8), 13)
	if flooded:
		c.draw_line(a, b, Color("4f86a0"), 11)
		c.draw_line(a, b, Color("8cc4d6"), 7)
		var length := a.distance_to(b)
		for k in int(length / 14.0):
			var p := a + dir * (8 + k * 14 + fposmod(clock * 12.0, 14.0))
			if p.distance_to(a) < length - 6:
				c.draw_line(p - normal * 2, p + dir * 4 - normal * 2, Color("e6f4f8"), 1)
	elif chosen:
		c.draw_line(a, b, EcoTheme.WOOD_OUTLINE, 11)
		c.draw_line(a, b, EcoTheme.WOOD_LIGHT, 7)
		var length := a.distance_to(b)
		for k in int(length / 8.0):
			var p := a + dir * (4 + k * 8)
			c.draw_line(p - normal * 3, p + normal * 3, EcoTheme.WOOD_SHADOW, 1)
	else:
		c.draw_line(a, b, Color("b79b6a"), 9)
		c.draw_line(a, b, Color("dcc797"), 5)
		var length := a.distance_to(b)
		for k in int(length / 12.0):
			var p := a + dir * (6 + k * 12)
			c.draw_line(p, p + dir * 5, Color("9c825a"), 1)
	if edge[3] == "escada":
		var mid := (a + b) * 0.5
		for k in 4:
			var p := mid + dir * (k - 1.5) * 6
			c.draw_line(p - normal * 6, p + normal * 6, EcoTheme.ERROR_INK if no_stairs else EcoTheme.BROWN_INK, 2)
	# Tempo da trilha num selo redondo.
	var label_at := (a + b) * 0.5 + normal * 12
	c.draw_circle(label_at, 9, EcoTheme.WOOD_OUTLINE)
	c.draw_circle(label_at, 8, Color("8cc4d6") if flooded else EcoTheme.PARCHMENT)
	c.draw_string(EcoTheme.DISPLAY, label_at + Vector2(-8, 5), str(edge[2]), HORIZONTAL_ALIGNMENT_CENTER, 16, 13, EcoTheme.BROWN_INK)

func _draw_node(c: Control, id: String, info_round: Dictionary) -> void:
	var p := node_point(id)
	var is_shelter := id == "abrigo"
	var is_via: bool = info_round.via == id
	c.draw_circle(p + Vector2(1, 2), 11, Color(0, 0, 0, 0.25))
	c.draw_circle(p, 11, EcoTheme.WOOD_OUTLINE)
	c.draw_circle(p, 9, EcoTheme.LEAF if is_shelter else EcoTheme.BRASS if is_via else EcoTheme.WOOD_HIGHLIGHT)
	if is_shelter:
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 0), p + Vector2(0, -6), p + Vector2(6, 0)]), EcoTheme.PARCHMENT_PAGE)
		c.draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 5)), EcoTheme.PARCHMENT_PAGE)
	elif is_via:
		StormProps.draw_sandbags(c, p + Vector2(0, 6), 3)
	var name: String = StormTask.NODES[id][0]
	var width := EcoTheme.DISPLAY.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10
	var tag := Rect2(p + Vector2(-width * 0.5, 13), Vector2(width, 17))
	c.draw_style_box(EcoTheme.panel(EcoTheme.PARCHMENT, 3), tag)
	c.draw_string(EcoTheme.DISPLAY, tag.position + Vector2(5, 13), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, EcoTheme.BROWN_INK)

func _draw_person(c: Control, at: Vector2, color: Color, current := false) -> void:
	if current:
		var bob := sin(clock * 5.0) * 2.0
		at.y += bob
		c.draw_circle(at, 12, Color(EcoTheme.FOCUS_GOLD, 0.45))
	c.draw_circle(at + Vector2(0, 4), 7, EcoTheme.WOOD_OUTLINE)
	c.draw_circle(at + Vector2(0, 4), 5.5, color)
	c.draw_circle(at + Vector2(0, -5), 5, EcoTheme.WOOD_OUTLINE)
	c.draw_circle(at + Vector2(0, -5), 3.8, Color("e8b48a"))
