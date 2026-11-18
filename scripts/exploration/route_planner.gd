class_name RoutePlanner
extends Control
## Pequeno desafio de construir e testar, aberto no painel da passagem.
signal constructed(indices: Array)
signal cancelled
const POINTS := {"S": Vector2(210, 335), "N": Vector2(440, 205), "T": Vector2(475, 335), "B": Vector2(370, 475), "C": Vector2(650, 475), "V": Vector2(775, 335)}
var task: FirstTask
var selected: Array = []
var status: Label
var advisor_portrait: TextureRect
var advisor_name: Label
var materials: Label
var test_button: Button
var apply_button: Button
var reset_button: Button
var testing := false
var approved := false
var finished := false
var path: Array = []
var cart_position := Vector2.ZERO
var segment := 0
var travelled := 0.0
var show_solution_hint := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	var back := EcoTheme.button("Voltar à vila  Esc", _cancel)
	sidebar.add_child(back)
	_update_materials()

func _toggle_solution_hint() -> void:
	if testing or finished:
		return
	show_solution_hint = not show_solution_hint
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed and event.keycode == KEY_ENTER:
			return
		if event.keycode == KEY_ESCAPE:
			_cancel()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if approved:
				_apply()
			else:
				_test()
			get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if testing or finished:
		return
	for index in FirstTask.ROUTES.size():
		var edge: Dictionary = FirstTask.ROUTES[index]
		var nearest := Geometry2D.get_closest_point_to_segment(event.position, POINTS[edge.a], POINTS[edge.b])
		if event.position.distance_to(nearest) <= 22:
			_toggle(index)
			accept_event()
			return

func _toggle(index: int) -> void:
	if testing or finished or index < 0 or index >= FirstTask.ROUTES.size():
		return
	if selected.has(index):
		selected.erase(index)
	else:
		selected.append(index)
	approved = false
	apply_button.disabled = true
	status.text = "Projeto alterado. Teste novamente para conferir se ele funciona."
	_advisor("thinking")
	status.add_theme_color_override("font_color", EcoTheme.INK)
	_update_materials()
	queue_redraw()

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
	if result.ok:
		_advisor("thinking")
		testing = true
		test_button.disabled = true
		reset_button.disabled = true
		path = result.path
		segment = 0
		travelled = 0
		cart_position = POINTS[path[0]]
		status.text = "Testando o carrinho...\nOs materiais ainda não foram gastos."
	else:
		_advisor("worried")
		status.add_theme_color_override("font_color", Color("a85643"))
	queue_redraw()

func _process(delta: float) -> void:
	if not testing:
		return
	var from: Vector2 = POINTS[path[segment]]
	var to: Vector2 = POINTS[path[segment + 1]]
	travelled += 220.0 * delta
	cart_position = from.move_toward(to, travelled)
	if travelled >= from.distance_to(to):
		segment += 1
		travelled = 0
		if segment >= path.size() - 1:
			testing = false
			approved = true
			_advisor("happy")
			test_button.disabled = false
			reset_button.disabled = false
			apply_button.disabled = false
			status.text = "Funcionou! O carrinho chegou e a mata ficou intacta. Construa para aplicar o projeto."
			status.add_theme_color_override("font_color", EcoTheme.GREEN)
	queue_redraw()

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
	status.text = "Projeto limpo. Compare custo, resistência e impacto antes de testar."
	_advisor("thinking")
	status.add_theme_color_override("font_color", EcoTheme.INK)
	_update_materials()
	queue_redraw()

func _cancel() -> void:
	if finished:
		return
	finished = true
	cancelled.emit()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.13, 0.09, 0.87))
	draw_style_box(EcoTheme.panel(EcoTheme.PAPER, 18), Rect2(80, 66, 1120, 590))
	draw_style_box(EcoTheme.panel(Color("dce7c7"), 12), Rect2(108, 180, 752, 380))
	draw_rect(Rect2(568, 180, 48, 380), Color("7db6c2"))
	for y in range(195, 550, 25):
		draw_rect(Rect2(577, y, 24, 2), Color("b0d6d4"))
	for tree in [Vector2(490, 280), Vector2(545, 327), Vector2(505, 384)]:
		draw_rect(Rect2(tree + Vector2(-4, 0), Vector2(8, 18)), Color("8c7350"))
		draw_rect(Rect2(tree + Vector2(-22, -32), Vector2(44, 36)), Color("5d8d52"))
		draw_rect(Rect2(tree + Vector2(-14, -44), Vector2(28, 12)), Color("72a15c"))
	for index in FirstTask.ROUTES.size():
		var edge: Dictionary = FirstTask.ROUTES[index]
		var a: Vector2 = POINTS[edge.a]
		var b: Vector2 = POINTS[edge.b]
		if show_solution_hint and index in [0, 1]:
			draw_line(a, b, Color("f2cf6c"), 21, true)
		if selected.has(index):
			draw_line(a, b, Color("826344"), 15, true)
			draw_dashed_line(a, b, Color("d7b678"), 10, 10)
		else:
			draw_dashed_line(a, b, Color("95a184"), 4, 9)
		var mid := (a + b) / 2
		draw_circle(mid, 16, Color("fff8db"))
		draw_string(EcoTheme.FONT, mid + Vector2(-12, 6), str(edge.cost), HORIZONTAL_ALIGNMENT_CENTER, 24, 19, EcoTheme.INK)
		draw_string(EcoTheme.FONT, mid + Vector2(-20, 32), "R%d" % edge.get("strength", 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 13, EcoTheme.INK)
	for id in POINTS:
		var point: Vector2 = POINTS[id]
		draw_circle(point, 14, EcoTheme.GREEN if id in ["S", "V"] else Color("788c67"))
		draw_string(EcoTheme.FONT, point + Vector2(-13, 6), id, HORIZONTAL_ALIGNMENT_CENTER, 26, 17, Color.WHITE)
	draw_string(EcoTheme.FONT, Vector2(151, 382), "Partida", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, EcoTheme.INK)
	draw_string(EcoTheme.FONT, Vector2(722, 382), "Viveiro", HORIZONTAL_ALIGNMENT_CENTER, 110, 18, EcoTheme.INK)
	if testing or approved:
		draw_rect(Rect2(cart_position + Vector2(-15, -21), Vector2(30, 18)), Color("cf9d54"))
		draw_rect(Rect2(cart_position + Vector2(-12, -3), Vector2(7, 7)), Color("3a4c40"))
		draw_rect(Rect2(cart_position + Vector2(6, -3), Vector2(7, 7)), Color("3a4c40"))
