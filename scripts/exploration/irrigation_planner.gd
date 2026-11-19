class_name IrrigationPlanner
extends RoutePlanner
## Rede ramificada: uma única cisterna deve alimentar quatro canteiros sob pressão limitada.
const ORIGIN := Vector2(128, 204)
const TILE := 64
const SUGGESTED_NETWORK := [
	Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5),
	Vector2i(1, 0), Vector2i(1, 5), Vector2i(2, 0), Vector2i(2, 5), Vector2i(3, 0),
	Vector2i(3, 5), Vector2i(4, 0), Vector2i(4, 5), Vector2i(5, 0), Vector2i(5, 1),
	Vector2i(5, 2), Vector2i(5, 5), Vector2i(6, 1), Vector2i(6, 4), Vector2i(6, 5),
	Vector2i(7, 0), Vector2i(7, 1), Vector2i(7, 4),
]
var recovery: RestorationTask
var cursor := Vector2i.ZERO
var wet_cells: Array = []
var water_time := 0.0
## Relógio só visual: brilhos correndo nos canos. A lógica usa water_time.
var flow_clock := 0.0
var last_flow_redraw := 0.0
const CELL_TIME := 0.12
const FLOW_REDRAW := 0.05
var last_distances: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var heading := EcoTheme.label("Água para a clareira", 32)
	EcoTheme.place(heading, Rect2(116, 98, 950, 44))
	add_child(heading)
	var hint := EcoTheme.label("Leve água limpa aos quatro canteiros. Raízes e solo contaminado bloqueiam a passagem.", 18)
	EcoTheme.place(hint, Rect2(116, 151, 1050, 40))
	add_child(hint)
	materials = EcoTheme.label("", 22)
	EcoTheme.place(materials, Rect2(694, 230, 430, 40))
	add_child(materials)
	var instructions := EcoTheme.label("Terreno comum: 1 trecho. Pedras: 2.\nÁgua passa entre vizinhos pelos lados.\nPressão: até %d passos até cada canteiro." % RestorationTask.PRESSURE_LIMIT, 19)
	EcoTheme.place(instructions, Rect2(694, 286, 430, 102))
	add_child(instructions)
	status = EcoTheme.label("Comece pela cisterna azul à esquerda.", 19)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	EcoTheme.place(status, Rect2(694, 402, 430, 98))
	add_child(status)
	test_button = EcoTheme.button("Testar água  Enter", _test, true)
	EcoTheme.place(test_button, Rect2(694, 513, 218, 44))
	add_child(test_button)
	apply_button = EcoTheme.button("Instalar rede", _apply, true)
	EcoTheme.place(apply_button, Rect2(928, 513, 196, 44))
	apply_button.disabled = true
	add_child(apply_button)
	reset_button = EcoTheme.button("Limpar", _reset)
	EcoTheme.place(reset_button, Rect2(694, 573, 106, 42))
	add_child(reset_button)
	var back := EcoTheme.button("Voltar  Esc", _cancel)
	EcoTheme.place(back, Rect2(998, 573, 126, 42))
	add_child(back)
	var solution_hint := EcoTheme.button("Dica da rede", _toggle_solution_hint)
	EcoTheme.place(solution_hint, Rect2(814, 573, 170, 42))
	add_child(solution_hint)
	var controls := EcoTheme.label("Clique para colocar / retirar. Setas + espaço também funcionam.", 15)
	EcoTheme.place(controls, Rect2(116, 628, 1040, 30))
	add_child(controls)
	_update_materials()

func _update_materials() -> void:
	materials.text = "Mangueira: %d / %d trechos" % [int(recovery.evaluate(selected).cost), recovery.hose]
	materials.add_theme_color_override("font_color", Color("a14d3f") if int(recovery.evaluate(selected).cost) > recovery.hose else EcoTheme.INK)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := Vector2i(((event.position - ORIGIN) / TILE).floor())
		if Rect2(ORIGIN, Vector2(TILE * RestorationTask.WIDTH, TILE * RestorationTask.HEIGHT)).has_point(event.position):
			cursor = cell
			_toggle_cell(cell)
			accept_event()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed:
		return
	match event.keycode:
		KEY_ESCAPE: _cancel()
		KEY_ENTER, KEY_KP_ENTER:
			if approved: _apply()
			else: _test()
		KEY_SPACE: _toggle_cell(cursor)
		KEY_LEFT: cursor.x = maxi(0, cursor.x - 1)
		KEY_RIGHT: cursor.x = mini(RestorationTask.WIDTH - 1, cursor.x + 1)
		KEY_UP: cursor.y = maxi(0, cursor.y - 1)
		KEY_DOWN: cursor.y = mini(RestorationTask.HEIGHT - 1, cursor.y + 1)
		_: return
	queue_redraw()
	get_viewport().set_input_as_handled()

func _toggle_cell(cell: Vector2i) -> void:
	if testing or finished or cell == RestorationTask.SOURCE:
		return
	if RestorationTask.ROOTS.has(cell):
		status.text = "Raízes protegidas. Procure um caminho ao redor."
		return
	if RestorationTask.CONTAMINATED.has(cell):
		status.text = "Solo contaminado: a água sairia poluída. Desvie."
		return
	if selected.has(cell): selected.erase(cell)
	else: selected.append(cell)
	approved = false
	apply_button.disabled = true
	wet_cells.clear()
	last_distances.clear()
	status.text = "Teste para ver quais canteiros recebem água."
	_update_materials()
	queue_redraw()

func _test() -> void:
	if testing or finished:
		return
	var result := recovery.evaluate(selected)
	wet_cells = result.wet
	last_distances = result.distances
	recovery.design_tests += 1
	water_time = 0
	testing = true
	approved = false
	apply_button.disabled = true
	test_button.disabled = true
	reset_button.disabled = true
	status.text = "Abrindo a cisterna... (teste %d)\nTestar não gasta mangueira." % recovery.design_tests
	set_process(true)

func _process(delta: float) -> void:
	flow_clock += delta
	if not testing:
		# Depois do teste a água continua correndo nos canos, em passos de pixel art.
		if not wet_cells.is_empty() and flow_clock - last_flow_redraw >= FLOW_REDRAW:
			last_flow_redraw = flow_clock
			queue_redraw()
		return
	water_time += delta
	if water_time >= CELL_TIME * wet_cells.size() + 0.5:
		testing = false
		var result := recovery.evaluate(selected)
		approved = result.ok
		status.text = result.message
		apply_button.disabled = not approved
		test_button.disabled = false
		reset_button.disabled = false
	queue_redraw()

func _apply() -> void:
	if approved and not testing and not finished:
		finished = true
		constructed.emit(selected.duplicate())

func _reset() -> void:
	if testing or finished:
		return
	selected.clear()
	wet_cells.clear()
	last_distances.clear()
	approved = false
	apply_button.disabled = true
	status.text = "Rede limpa. Planeje um tronco compartilhado e ramificações curtas."
	_update_materials()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.10, 0.09, 0.88))
	draw_style_box(EcoTheme.frame(Color("e8eddb")), Rect2(84, 76, 1112, 600))
	for y in range(RestorationTask.HEIGHT):
		for x in range(RestorationTask.WIDTH):
			var cell := Vector2i(x, y)
			var rect := Rect2(ORIGIN + Vector2(cell) * TILE, Vector2.ONE * (TILE - 5))
			var center := rect.get_center()
			var root := RestorationTask.ROOTS.has(cell)
			var dirty := RestorationTask.CONTAMINATED.has(cell)
			var source := cell == RestorationTask.SOURCE
			var placed := selected.has(cell) or source
			var wet := wet_cells.has(cell) and (not testing or wet_cells.find(cell) * CELL_TIME <= water_time)
			draw_rect(rect, Color("9a9167") if root else Color("8e8170") if dirty else Color("cbd6b7"))
			if dirty:
				for i in range(3):
					draw_rect(Rect2(rect.position + Vector2(8 + i * 17, 12 + (i % 2) * 22), Vector2(14, 7)), Color("4a3d4f"))
					draw_rect(Rect2(rect.position + Vector2(11 + i * 17, 10 + (i % 2) * 22), Vector2(7, 2)), Color("8d9a5a"))
				draw_string(EcoTheme.FONT, rect.position + Vector2(6, rect.size.y - 6), "óleo", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("f0e6cf"))
				continue
			if RestorationTask.ROCKY.has(cell):
				draw_rect(Rect2(rect.position + Vector2(45, 5), Vector2(13, 14)), Color("a19679"))
				draw_string(EcoTheme.FONT, rect.position + Vector2(47, 17), "2", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, EcoTheme.INK)
			if root:
				for offset in [-18, 0, 18]:
					draw_line(center + Vector2(offset, -26), center + Vector2(offset + 8, 26), Color("6c593f"), 5)
					draw_line(center + Vector2(offset, 2), center + Vector2(offset - 14, 20), Color("6c593f"), 3)
				continue
			if show_solution_hint and (source or SUGGESTED_NETWORK.has(cell)):
				draw_rect(rect.grow(-4), Color("fae29a"), false, 4)
			if placed:
				var index := wet_cells.find(cell)
				for direction in RestorationTask.DIRECTIONS:
					var neighbor: Vector2i = cell + direction
					if selected.has(neighbor) or neighbor == RestorationTask.SOURCE:
						draw_line(center, center + Vector2(direction) * TILE / 2, Color("3c6167"), 13)
						_draw_flow(center, Vector2(direction), index, wet_cells.find(neighbor))
				draw_circle(center, 11, Color("83c9cf") if wet else Color("3c6167"))
				if wet:
					var since := water_time - index * CELL_TIME
					if testing and since < 0.3:
						# Onda curta quando a água chega à junção.
						draw_arc(center, 11.0 + since * 20.0, 0, TAU, 16, Color("e6fbfb"), 2)
					draw_rect(Rect2(center + Vector2(-5, -6), Vector2(4, 3)), Color("d8f4f2"))
			if source:
				draw_rect(Rect2(center - Vector2(15, 20), Vector2(30, 34)), Color("437c96"))
				draw_line(center + Vector2(-12, -13), center + Vector2(12, -13), Color("badadb"), 4)
				if not wet_cells.is_empty():
					var shimmer := int(flow_clock * 6.0) % 4
					draw_rect(Rect2(center + Vector2(-12 + shimmer * 6, -15), Vector2(6, 4)), Color("eafafa"))
			var goal := RestorationTask.GOALS.find(cell)
			if goal >= 0:
				draw_rect(Rect2(rect.position + Vector2(8, 7), Vector2(25, 22)), Color("61824d"))
				draw_string(EcoTheme.FONT, rect.position + Vector2(13, 24), str(goal + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
				if not testing and last_distances.has(cell):
					var steps := int(last_distances[cell])
					var strong := steps <= RestorationTask.PRESSURE_LIMIT
					draw_style_box(EcoTheme.panel(Color("cfeac4") if strong else Color("f0b9a4"), 4), Rect2(rect.position + Vector2(rect.size.x - 34, rect.size.y - 22), Vector2(32, 19)))
					draw_string(EcoTheme.FONT, rect.position + Vector2(rect.size.x - 32, rect.size.y - 8), str(steps), HORIZONTAL_ALIGNMENT_CENTER, 28, 13, EcoTheme.INK)
	var cursor_rect := Rect2(ORIGIN + Vector2(cursor) * TILE, Vector2.ONE * (TILE - 5))
	draw_rect(cursor_rect.grow(-2), Color("d6b558"), false, 3)

## Meio cano entre a junção e o vizinho. A água entra pelo lado do vizinho já
## molhado (antes da chegada da célula) e sai para os demais logo depois, com a
## mesma temporização lógica de CELL_TIME por célula.
func _draw_flow(center: Vector2, direction: Vector2, index: int, neighbor_index: int) -> void:
	if index < 0:
		return
	var half := direction * TILE / 2
	var inflow := neighbor_index >= 0 and neighbor_index < index
	var arrival := index * CELL_TIME
	var start := arrival - CELL_TIME / 2 if inflow else arrival
	var fill := 1.0 if not testing else clampf((water_time - start) / (CELL_TIME / 2), 0.0, 1.0)
	if fill <= 0.0:
		return
	var from := center + half if inflow else center
	var to := center + half * (1.0 - fill) if inflow else center + half * fill
	draw_line(from, to, Color("8ccbd1"), 6)
	if fill < 1.0:
		# Frente da água: um bloco claro avançando pelo cano.
		draw_rect(Rect2((to - Vector2(4, 4)).round(), Vector2(8, 8)), Color("e6fbfb"))
		return
	# Brilho correndo no sentido do fluxo, em passos de 4 px.
	var phase := fposmod(flow_clock * 2.2 - index * 0.35, 1.0)
	var along := 1.0 - phase if inflow else phase
	var glint := (center + half * along).snapped(Vector2(4, 4))
	var dash := Vector2(8, 2) if direction.y == 0 else Vector2(2, 8)
	draw_rect(Rect2(glint - dash / 2, dash), Color("dcf6f4"))
