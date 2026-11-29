class_name DrainageMinigame
extends VBoxContainer
## Desafio 3 (Cap. 3): mapa da enxurrada, grade 8 × 6 do morro até a rua das casas.
## Escolha a peça (vala, saco de areia, jardim de chuva) e clique nas casas de terra.
## "Testar água" anima as duas enxurradas sem gastar nada; "Instalar" só depois de
## um teste aprovado. As regras ficam em StormTask (flow/simulate).
signal installed(pieces: Dictionary)
signal tested(result: Dictionary)
signal cancelled

const TILE := 50
const GRID_ORIGIN := Vector2(10, 10)
const CANVAS_SIZE := Vector2(StormTask.GRID_W * TILE + 20, StormTask.GRID_H * TILE + 20)
const CELL_TIME := 0.14
const TOOLS := ["vala", "saco", "jardim", "apagar"]

var task: StormTask
var pieces: Dictionary = {}
var tool := "vala"
var cursor := Vector2i(0, 1)
var approved := false
var animating := false
var anim_time := 0.0
var last_result: Dictionary = {}
var show_hint := false
var clock := 0.0
var done := false
var feedback := ""
var feedback_ok := false
var canvas: Control
var status: Label
var tool_buttons: Dictionary = {}
var test_button: Button
var install_button: Button

func setup(storm: StormTask) -> DrainageMinigame:
	task = storm
	name = "DrainageMinigame"
	add_theme_constant_override("separation", 10)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	add_child(body)
	canvas = Control.new()
	canvas.name = "FloodMap"
	canvas.custom_minimum_size = CANVAS_SIZE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_canvas)
	canvas.gui_input.connect(_canvas_input)
	body.add_child(canvas)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.custom_minimum_size.x = 300
	body.add_child(side)
	side.add_child(EcoTheme.section_header("Peças"))
	for id in TOOLS:
		var button := EcoTheme.wood_button("", select_tool.bind(id))
		button.custom_minimum_size = Vector2(300, 36)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(button)
		tool_buttons[id] = button
	var rules := EcoTheme.label("A água desce. Saco e pedra seguram e ela escorre para o brejo (→). A vala leva a água pelo caminho cavado. Jardim e brejo bebem a água. Raízes ficam: a mata não se corta.", 15, EcoTheme.BROWN_MUTED)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.custom_minimum_size.x = 300
	side.add_child(rules)
	status = EcoTheme.label("", 17, EcoTheme.BROWN_INK)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(CANVAS_SIZE.x + 318, 44)
	add_child(status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	test_button = EcoTheme.wood_button("Testar água  [Enter]", test, true)
	test_button.custom_minimum_size = Vector2(210, 42)
	row.add_child(test_button)
	install_button = EcoTheme.wood_button("Instalar", install, true)
	install_button.custom_minimum_size = Vector2(130, 42)
	row.add_child(install_button)
	for entry in [["Limpar", clear, 110], ["Dica", toggle_hint, 100], ["Voltar  [Esc]", escape, 150]]:
		var button := EcoTheme.wood_button(entry[0], entry[1])
		button.custom_minimum_size = Vector2(entry[2], 42)
		row.add_child(button)
	_refresh()
	return self

func _ready() -> void:
	test_button.grab_focus.call_deferred()

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	clock += delta
	if animating:
		anim_time += delta
		if anim_time >= _anim_length():
			animating = false
			_refresh()
	if is_instance_valid(canvas):
		canvas.queue_redraw()

func _anim_length() -> float:
	var longest := 0
	for f in last_result.get("flows", []):
		longest = maxi(longest, f.cells.size())
	return longest * CELL_TIME + 0.4

func select_tool(id: String) -> void:
	tool = id
	_refresh()

func remaining(piece: String) -> int:
	return int(StormTask.PIECE_LIMITS[piece]) - StormTask.count_pieces(pieces, piece)

## Coloca a peça escolhida (ou apaga). Mudar a rede pede um novo teste.
func place(cell: Vector2i) -> void:
	if animating or done:
		return
	var here := StormTask.terrain(cell)
	if tool == "apagar" or pieces.get(cell, "") == tool:
		pieces.erase(cell)
	elif here != ".":
		feedback = {"P": "Pedra: não dá para cavar aqui.", "R": "Raízes da mata: cavar aqui cortaria a árvore.", "C": "Casa: aqui não.", "L": "O brejo já bebe a água.", "S": "Aqui nasce a enxurrada."}.get(here, "")
		feedback_ok = false
		_refresh()
		return
	elif remaining(tool) <= 0 and pieces.get(cell, "") != tool:
		feedback = "Acabaram as peças de %s. Retire uma para usar em outro lugar." % StormTask.PIECE_NAMES[tool].to_lower()
		feedback_ok = false
		_refresh()
		return
	else:
		pieces[cell] = tool
	approved = false
	feedback = ""
	last_result = {}
	_refresh()

func clear() -> void:
	if animating: return
	pieces.clear()
	approved = false
	last_result = {}
	feedback = ""
	_refresh()

func toggle_hint() -> void:
	show_hint = not show_hint
	_refresh()

func test() -> void:
	if animating or done:
		return
	if approved:
		install()
		return
	last_result = task.test_drainage(pieces)
	approved = last_result.ok
	feedback = StormTask.drain_message(last_result)
	feedback_ok = approved
	animating = true
	anim_time = 0.0
	tested.emit(last_result)
	_refresh()

func skip_animation() -> void:
	if animating:
		anim_time = _anim_length()
		animating = false
		_refresh()

func install() -> void:
	if animating or done or not approved:
		return
	if task.install_drainage(pieces):
		done = true
		set_process(false)
		installed.emit(pieces.duplicate())

func escape() -> void:
	if animating:
		skip_animation()
		return
	if done: return
	done = true
	set_process(false)
	cancelled.emit()

func _input(event: InputEvent) -> void:
	if done or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if animating: skip_animation()
			else:
				var focused := get_viewport().gui_get_focus_owner()
				if focused is Button and focused != test_button and is_ancestor_of(focused):
					focused.pressed.emit()
				else:
					test()
		KEY_ESCAPE: escape()
		KEY_SPACE, KEY_E: place(cursor)
		KEY_LEFT: cursor.x = maxi(0, cursor.x - 1)
		KEY_RIGHT: cursor.x = mini(StormTask.GRID_W - 1, cursor.x + 1)
		KEY_UP: cursor.y = maxi(0, cursor.y - 1)
		KEY_DOWN: cursor.y = mini(StormTask.GRID_H - 1, cursor.y + 1)
		KEY_1: select_tool("vala")
		KEY_2: select_tool("saco")
		KEY_3: select_tool("jardim")
		KEY_4: select_tool("apagar")
		_: return
	get_viewport().set_input_as_handled()
	canvas.queue_redraw()

func _canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var cell := Vector2i(((event.position - GRID_ORIGIN) / TILE).floor())
		if cell.x >= 0 and cell.y >= 0 and cell.x < StormTask.GRID_W and cell.y < StormTask.GRID_H:
			cursor = cell
			if event.button_index == MOUSE_BUTTON_RIGHT:
				var keep := tool
				tool = "apagar"
				place(cell)
				tool = keep
			elif event.button_index == MOUSE_BUTTON_LEFT:
				place(cell)
			canvas.accept_event()

func _refresh() -> void:
	for id in TOOLS:
		var button: Button = tool_buttons[id]
		var label := "Apagar peça" if id == "apagar" else "%s  ·  %d" % [StormTask.PIECE_NAMES[id], remaining(id)]
		button.text = ("▶ " if tool == id else "   ") + label + ("  [%d]" % (TOOLS.find(id) + 1))
	install_button.disabled = not approved or animating
	if feedback != "":
		status.text = feedback + ("  Use Instalar." if approved and not animating else "")
		status.add_theme_color_override("font_color", EcoTheme.SUCCESS_EDGE if feedback_ok else EcoTheme.ERROR_INK)
	else:
		status.text = "Desvie as duas enxurradas das casas. Clique numa casa de terra para colocar a peça (botão direito apaga). Testar não gasta nada."
		status.add_theme_color_override("font_color", EcoTheme.BROWN_INK)
	if is_instance_valid(canvas):
		canvas.queue_redraw()

# --- Desenho -------------------------------------------------------------------------
func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(GRID_ORIGIN + Vector2(cell) * TILE, Vector2(TILE, TILE))

func _draw_canvas() -> void:
	var c := canvas
	c.draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), EcoTheme.WOOD_OUTLINE)
	for y in StormTask.GRID_H:
		for x in StormTask.GRID_W:
			_draw_cell(c, Vector2i(x, y))
	# Inclinação: setas discretas para baixo e para o brejo.
	for y in range(1, StormTask.GRID_H - 1):
		var p := GRID_ORIGIN + Vector2(StormTask.GRID_W * TILE - 4, y * TILE + 25)
		c.draw_string(EcoTheme.FONT, p + Vector2(-14, 4), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.35))
	# Dica: solução de referência em dourado.
	if show_hint:
		for cell in StormTask.DRAIN_SOLUTION:
			var r := _cell_rect(cell).grow(-3)
			c.draw_rect(r, Color(EcoTheme.FOCUS_GOLD, 0.35))
			c.draw_rect(r, EcoTheme.FOCUS_GOLD, false, 2)
			c.draw_string(EcoTheme.FONT, r.position + Vector2(0, r.size.y - 4), StormTask.PIECE_NAMES[StormTask.DRAIN_SOLUTION[cell]].get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, EcoTheme.BROWN_INK)
	# Água do teste, célula a célula.
	if not last_result.is_empty():
		var shown := int(anim_time / CELL_TIME) + 1 if animating else 999
		for f in last_result.flows:
			var cells: Array = f.cells
			var count := mini(shown, cells.size())
			for i in count:
				var center := _cell_rect(cells[i]).get_center()
				if i > 0:
					var previous := _cell_rect(cells[i - 1]).get_center()
					c.draw_line(previous, center, Color("2f6f9a"), 10)
					c.draw_line(previous, center, Color("8fd0ea"), 5)
				c.draw_circle(center, 5, Color("bfe6f5"))
			if count >= cells.size() and count > 0:
				var end := _cell_rect(cells[count - 1]).get_center()
				var good: bool = f.outcome in ["brejo", "jardim"]
				c.draw_circle(end, 13, Color(EcoTheme.SUCCESS_GREEN if good else EcoTheme.ERROR_RED, 0.55))
				c.draw_string(EcoTheme.DISPLAY, end + Vector2(-10, 6), "✓" if good else "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 18, EcoTheme.PARCHMENT_PAGE)
	# Cursor do teclado.
	var focus := _cell_rect(cursor)
	c.draw_rect(focus.grow(-1), EcoTheme.FOCUS_GOLD, false, 2)

func _draw_cell(c: Control, cell: Vector2i) -> void:
	var r := _cell_rect(cell)
	var here := StormTask.terrain(cell)
	var soil := Color("8fae6c") if (cell.x + cell.y) % 2 == 0 else Color("86a565")
	c.draw_rect(r, soil)
	c.draw_rect(Rect2(r.position + Vector2(8, 10), Vector2(3, 2)), Color("a9c884"))
	c.draw_rect(Rect2(r.position + Vector2(32, 34), Vector2(2, 3)), Color("6f8f50"))
	match here:
		"S":
			c.draw_rect(r, Color("7a6a4c"))
			for k in 3:
				var x := r.position.x + 12 + k * 12
				var y := r.position.y + fposmod(clock * 30.0 + k * 9, r.size.y - 10)
				c.draw_line(Vector2(x, y), Vector2(x, y + 8), Color("8fd0ea"), 3)
			c.draw_string(EcoTheme.DISPLAY, r.position + Vector2(0, 14), "nascente", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, EcoTheme.PARCHMENT_PAGE)
		"P":
			c.draw_rect(Rect2(r.position + Vector2(8, 14), Vector2(34, 26)), Color("4f4a44"))
			c.draw_rect(Rect2(r.position + Vector2(10, 16), Vector2(30, 21)), Color("8d877c"))
			c.draw_rect(Rect2(r.position + Vector2(12, 17), Vector2(12, 4)), Color("b8b2a5"))
		"R":
			c.draw_circle(r.position + Vector2(25, 18), 16, Color("2f5a2c"))
			c.draw_circle(r.position + Vector2(21, 15), 11, Color("4f8a43"))
			c.draw_rect(Rect2(r.position + Vector2(22, 28), Vector2(6, 12)), Color("5d3a20"))
			for k in 3:
				c.draw_line(r.position + Vector2(25, 40), r.position + Vector2(12 + k * 13, 48), Color("6b4a2c"), 2)
		"C":
			c.draw_rect(r, Color("c9b48a"))
			c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(4, 24), r.position + Vector2(25, 6), r.position + Vector2(46, 24)]), Color("b0583f"))
			c.draw_rect(Rect2(r.position + Vector2(10, 24), Vector2(30, 20)), Color("efe3c4"))
			c.draw_rect(Rect2(r.position + Vector2(21, 31), Vector2(8, 13)), Color("6b4426"))
		"L":
			c.draw_rect(r, Color("5f9fb0"))
			for k in 3:
				var y := r.position.y + 10 + k * 14
				c.draw_line(Vector2(r.position.x + 8 + fposmod(clock * 10.0 + k * 7, 16), y), Vector2(r.position.x + 22 + fposmod(clock * 10.0 + k * 7, 16), y), Color("cfe8ee"), 2)
			c.draw_line(r.position + Vector2(40, 46), r.position + Vector2(38, 30), Color("4e7547"), 2)
			c.draw_line(r.position + Vector2(44, 46), r.position + Vector2(45, 28), Color("4e7547"), 2)
	var piece: String = pieces.get(cell, "")
	match piece:
		"vala":
			c.draw_rect(r.grow(-6), Color("5b4128"))
			c.draw_rect(r.grow(-10), Color("3e2c1b"))
			for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var other: Vector2i = cell + offset
				if pieces.get(other, "") in ["vala", "jardim"] or StormTask.terrain(other) == "L":
					var mid := r.get_center() + Vector2(offset) * TILE * 0.5
					c.draw_line(r.get_center(), mid, Color("3e2c1b"), 18)
		"saco":
			StormProps.draw_sandbags(c, r.position + Vector2(25, 38), 6)
		"jardim":
			c.draw_circle(r.get_center(), 20, Color("3f6f34"))
			c.draw_circle(r.get_center(), 16, Color("6b4f36"))
			for k in 5:
				var a := TAU * k / 5.0
				var p := r.get_center() + Vector2(cos(a), sin(a)) * 11
				c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("8fd06a"))
				c.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color("f2c84b") if k % 2 else Color("e4a196"))
	c.draw_rect(r, Color(0, 0, 0, 0.12), false, 1)
