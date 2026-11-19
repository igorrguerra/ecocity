class_name SampleMinigame
extends VBoxContainer
## Minijogo da coleta de água (Missão 2), dentro de uma janela de madeira:
## 1) MERGULHAR: o frasco sobe e desce; E/clique com ele na faixa de meia água
##    (nem espuma/óleo da superfície, nem lodo do fundo). Errar só pede outra tentativa.
## 2) TIRA: a tira de teste é mergulhada (só aqui gasta 1 tira, via `record`) e
##    a cor muda aos poucos até a leitura, comparada com a escala ao lado.
## 3) RESULTADO: "Amostra N: X%" e fechar.
## Esc cancela sem gastar nada até a tira ser mergulhada; depois só pula para o fim.
signal missed(zone: String)
signal filled
signal dipped(value: int)
signal finished(value: int)
signal cancelled

enum Phase { DIP, READY, REACT, RESULT }
## Faixas da coluna d'água (0 = superfície, 1 = fundo). Meia água: 38% do curso.
const SURFACE := 0.31
const BOTTOM := 0.69
const SWING_PERIOD := 2.6
const REACT_TIME := 1.8
const CANVAS_SIZE := Vector2(580, 236)
const WATER_TOP := 34.0
const WATER_BOTTOM := 222.0
const FLASK_X := 150.0
const DRY_STRIP := Color("efe6c8")
## Escala de cores da tira: [leitura %, cor]. Verde = limpa; laranja/marrom = contaminada.
const SCALE := [[0, Color("4f9f45")], [20, Color("a8bf45")], [45, Color("e2b23a")], [70, Color("d8792c")], [100, Color("764424")]]

var index := 0
var value := -1
var phase := Phase.DIP
var depth := 0.0
var clock := 0.0
var react := 0.0
var fill := 0.0
var misses := 0
var feedback := ""
var record: Callable
var canvas: Control
var status: Label
var action_button: Button
var cancel_button: Button
var done := false

## Cor da tira para uma leitura (interpolada na escala).
static func reading_color(reading: float) -> Color:
	for i in range(1, SCALE.size()):
		if reading <= SCALE[i][0]:
			var a: Array = SCALE[i - 1]
			var b: Array = SCALE[i]
			return (a[1] as Color).lerp(b[1], clampf((reading - a[0]) / float(b[0] - a[0]), 0.0, 1.0))
	return SCALE[-1][1]

## Faixa da coluna d'água: "surface", "middle" ou "bottom".
static func zone(at_depth: float) -> String:
	return "surface" if at_depth < SURFACE else "bottom" if at_depth > BOTTOM else "middle"

func setup(sample_index: int, record_callback: Callable) -> SampleMinigame:
	index = sample_index
	record = record_callback
	name = "SampleMinigame"
	add_theme_constant_override("separation", 10)
	status = EcoTheme.label("", 17, EcoTheme.BROWN_INK)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(CANVAS_SIZE.x, 48)
	add_child(status)
	canvas = Control.new()
	canvas.name = "SampleCanvas"
	canvas.custom_minimum_size = CANVAS_SIZE
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_canvas)
	canvas.gui_input.connect(_canvas_input)
	add_child(canvas)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	action_button = EcoTheme.wood_button("", press, true)
	action_button.name = "SampleAction"
	action_button.custom_minimum_size = Vector2(240, 42)
	row.add_child(action_button)
	cancel_button = EcoTheme.wood_button("Cancelar  [Esc]", escape)
	cancel_button.name = "SampleCancel"
	cancel_button.custom_minimum_size = Vector2(180, 42)
	row.add_child(cancel_button)
	_advance_depth()
	_refresh()
	return self

func _ready() -> void:
	action_button.grab_focus.call_deferred()

func _process(delta: float) -> void:
	advance(delta)

## Avança animações (frasco oscilando, enchimento e reação da tira).
func advance(delta: float) -> void:
	clock += delta
	match phase:
		Phase.DIP:
			_advance_depth()
		Phase.READY:
			fill = minf(fill + delta * 2.5, 1.0)
		Phase.REACT:
			react = minf(react + delta, REACT_TIME)
			if react >= REACT_TIME:
				phase = Phase.RESULT
				_refresh()
	if is_instance_valid(canvas):
		canvas.queue_redraw()

func _advance_depth() -> void:
	depth = 0.5 - 0.5 * cos(clock * TAU / SWING_PERIOD)

## Leitura mostrada agora (conta de 0 até o valor durante a reação).
func shown_reading() -> int:
	if value < 0:
		return 0
	return int(round(value * smoothstep(0.0, 1.0, react / REACT_TIME)))

func strip_color() -> Color:
	if phase in [Phase.DIP, Phase.READY] or value < 0:
		return DRY_STRIP
	var t := clampf(react / (REACT_TIME * 0.35), 0.0, 1.0)
	return DRY_STRIP.lerp(reading_color(shown_reading()), t)

## E / Enter / Espaço / clique: a ação da etapa atual.
func press() -> void:
	if done:
		return
	match phase:
		Phase.DIP:
			var where := zone(depth)
			if where == "middle":
				phase = Phase.READY
				fill = 0.0
				feedback = ""
				filled.emit()
			else:
				misses += 1
				feedback = "Muita espuma e óleo na superfície: a amostra não vale. Tente de novo." if where == "surface" else "Encostou no lodo do fundo e turvou a amostra. Tente de novo."
				missed.emit(where)
				EcoTheme.shake(canvas, 6.0, 0.3)
		Phase.READY:
			value = record.call() if record.is_valid() else -1
			if value < 0:
				_close(false)
				return
			phase = Phase.REACT
			react = 0.0
			dipped.emit(value)
		Phase.REACT:
			react = REACT_TIME
			phase = Phase.RESULT
		Phase.RESULT:
			_close(true)
			return
	_refresh()
	canvas.queue_redraw()

## Esc: cancela sem gastar enquanto a tira está seca; depois pula/fecha.
func escape() -> void:
	if done:
		return
	match phase:
		Phase.DIP, Phase.READY:
			_close(false)
		Phase.REACT:
			press()
		Phase.RESULT:
			_close(true)

func can_cancel() -> bool:
	return phase in [Phase.DIP, Phase.READY]

func _close(with_result: bool) -> void:
	done = true
	set_process(false)
	if with_result:
		finished.emit(value)
	else:
		cancelled.emit()

func _input(event: InputEvent) -> void:
	if done or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		# E é o atalho da ação principal, seja qual for o foco.
		KEY_E:
			press()
			get_viewport().set_input_as_handled()
		# Enter/Espaço ativam o botão focado: com foco em "Cancelar", cancelam.
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			activate_focused()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			escape()
			get_viewport().set_input_as_handled()

## Enter/Espaço: aciona o botão com foco (Cancelar → escape; senão, a ação principal).
func activate_focused() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == cancel_button and cancel_button.visible and not cancel_button.disabled:
		escape()
	else:
		press()

func _canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and phase == Phase.DIP:
		press()
		canvas.accept_event()

func _refresh() -> void:
	match phase:
		Phase.DIP:
			status.text = feedback if feedback != "" else "Mergulhe o frasco na MEIA ÁGUA, a faixa marcada: nem na espuma da superfície, nem no lodo do fundo. Aperte E ou clique."
			status.add_theme_color_override("font_color", EcoTheme.ERROR_INK if feedback != "" else EcoTheme.BROWN_INK)
			action_button.text = "Mergulhar o frasco  [E]"
		Phase.READY:
			status.text = "Frasco cheio de meia água! Agora mergulhe a tira de teste (usa 1 tira). Esc cancela sem gastar."
			status.add_theme_color_override("font_color", EcoTheme.BROWN_INK)
			action_button.text = "Mergulhar a tira  [E]"
		Phase.REACT:
			status.text = "A tira está reagindo... compare a cor com a escala ao lado."
			action_button.text = "Ver leitura  [E]"
		Phase.RESULT:
			var clean := RestorationTask.is_clean(value)
			status.text = "Amostra %d: %d%%. %s" % [index + 1, value, "Água limpa (abaixo de %d%%)." % RestorationTask.CLEAN_LIMIT if clean else "Água contaminada!"]
			status.add_theme_color_override("font_color", EcoTheme.SUCCESS_EDGE if clean else EcoTheme.ERROR_INK)
			action_button.text = "Fechar  [E]"
	cancel_button.visible = can_cancel()

# --- Desenho -------------------------------------------------------------------------
func _depth_y(at_depth: float) -> float:
	return lerpf(WATER_TOP + 10.0, WATER_BOTTOM - 12.0, at_depth)

func _draw_canvas() -> void:
	var c := canvas
	var water_w := 330.0
	var surface_y := lerpf(WATER_TOP, WATER_BOTTOM, SURFACE)
	var bottom_y := lerpf(WATER_TOP, WATER_BOTTOM, BOTTOM)
	# Fundo: céu de pergaminho, margem de terra e corte do córrego.
	c.draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), EcoTheme.PARCHMENT_PAGE)
	c.draw_rect(Rect2(0, 0, water_w + 20, WATER_TOP), Color("cfe0c6"))
	c.draw_rect(Rect2(0, WATER_TOP - 8, 26, WATER_BOTTOM - WATER_TOP + 14), Color("8a6a45"))
	c.draw_rect(Rect2(water_w - 6, WATER_TOP - 8, 26, WATER_BOTTOM - WATER_TOP + 14), Color("8a6a45"))
	for x in [4, 12, 330, 340]:
		c.draw_line(Vector2(x, WATER_TOP - 8), Vector2(x - 3, WATER_TOP - 18), Color("4e7547"), 2)
	# Água em três faixas.
	var water := Rect2(26, WATER_TOP, water_w - 32, WATER_BOTTOM - WATER_TOP)
	c.draw_rect(water, Color("5d8f98"))
	c.draw_rect(Rect2(water.position, Vector2(water.size.x, surface_y - WATER_TOP)), Color("6e8a78"))
	c.draw_rect(Rect2(water.position.x, bottom_y, water.size.x, WATER_BOTTOM - bottom_y), Color("6b5a3e"))
	# Superfície: espuma e manchas de óleo iridescentes.
	for i in 9:
		var x := 30.0 + fposmod(i * 37.0 + clock * 22.0, water.size.x - 30.0)
		c.draw_rect(Rect2(x, WATER_TOP + 2 + (i % 3) * 5, 14, 3), Color("eef0e2"))
		if i % 2 == 0:
			c.draw_rect(Rect2(x + 6, WATER_TOP + 12 + (i % 4) * 4, 18, 4), Color(0.32, 0.22, 0.36, 0.7))
			c.draw_rect(Rect2(x + 9, WATER_TOP + 11 + (i % 4) * 4, 8, 2), Color(0.75, 0.70, 0.36, 0.8))
	# Meia água: correnteza.
	for i in 8:
		var x := 30.0 + fposmod(i * 53.0 + clock * 46.0, water.size.x - 40.0)
		var y := surface_y + 10.0 + (i * 13) % int(bottom_y - surface_y - 16.0)
		c.draw_line(Vector2(x, y), Vector2(x + 22, y), Color("9ccbcf"), 2)
	# Fundo: lodo e seixos.
	for i in 12:
		var x := 30.0 + i * 25.0
		c.draw_rect(Rect2(x, WATER_BOTTOM - 8 - (i % 3) * 3, 12, 6), Color("4e402c"))
		if i % 3 == 0:
			c.draw_circle(Vector2(x + 16, WATER_BOTTOM - 5), 4, Color("9a9478"))
	for i in 5:
		var x := 40.0 + fposmod(i * 61.0 + clock * 9.0, water.size.x - 30.0)
		c.draw_circle(Vector2(x, bottom_y + 6 + (i % 2) * 6), 2, Color("8b7652"))
	# Faixa alvo: moldura dourada tracejada e rótulos à esquerda.
	var target := Rect2(water.position.x + 2, surface_y + 2, water.size.x - 4, bottom_y - surface_y - 4)
	var hot := phase == Phase.DIP and zone(depth) == "middle"
	var gold := EcoTheme.FOCUS_GOLD if hot else EcoTheme.BRASS
	for x in range(int(target.position.x), int(target.end.x), 12):
		c.draw_line(Vector2(x, target.position.y), Vector2(minf(x + 7, target.end.x), target.position.y), gold, 2)
		c.draw_line(Vector2(x, target.end.y), Vector2(minf(x + 7, target.end.x), target.end.y), gold, 2)
	_tag(c, Vector2(water.end.x - 92, WATER_TOP + 4), "espuma/óleo", Color("f1c0ad"))
	_tag(c, Vector2(water.end.x - 92, surface_y + 6), "meia água", Color("f5dc8c") if hot else Color("e9dfb8"))
	_tag(c, Vector2(water.end.x - 92, bottom_y + 4), "lodo", Color("e0c9a6"))
	# Frasco preso a uma vara.
	var flask_y := _depth_y(depth)
	c.draw_line(Vector2(FLASK_X + 30, 0), Vector2(FLASK_X + 6, flask_y - 18), Color("6b4a2c"), 4)
	c.draw_line(Vector2(FLASK_X + 29, 0), Vector2(FLASK_X + 5, flask_y - 18), Color("a8743f"), 1)
	_draw_flask(c, Vector2(FLASK_X, flask_y), fill if phase != Phase.DIP else 0.0)
	# Bolhas quando o frasco enche.
	if phase == Phase.READY and fill < 1.0:
		for i in 4:
			var t := fposmod(clock * 1.8 + i * 0.25, 1.0)
			c.draw_circle(Vector2(FLASK_X + 4 + i * 3, flask_y - 14 - t * 26), 2, Color(0.9, 0.97, 0.98, 1.0 - t))
	_draw_strip_panel(c, Vector2(water_w + 34, 6))

func _tag(c: Control, at: Vector2, text: String, color: Color) -> void:
	c.draw_style_box(EcoTheme.panel(color, 3), Rect2(at, Vector2(86, 18)))
	c.draw_string(EcoTheme.FONT, at + Vector2(0, 14), text, HORIZONTAL_ALIGNMENT_CENTER, 86, 12, EcoTheme.BROWN_INK)

func _draw_flask(c: Control, center: Vector2, amount: float) -> void:
	var body := Rect2(center + Vector2(-9, -16), Vector2(18, 32))
	c.draw_rect(body.grow(2), Color("2f3a3a"))
	c.draw_rect(body, Color(0.86, 0.95, 0.96, 0.85))
	if amount > 0.0:
		var h := body.size.y * amount
		c.draw_rect(Rect2(body.position.x, body.end.y - h, body.size.x, h), Color("7fb3ba"))
	c.draw_rect(Rect2(body.position + Vector2(3, 3), Vector2(3, body.size.y - 8)), Color(1, 1, 1, 0.75))
	c.draw_rect(Rect2(center + Vector2(-11, -24), Vector2(22, 8)), Color("b8392b"))
	c.draw_rect(Rect2(center + Vector2(-11, -24), Vector2(22, 2)), Color("e06a52"))
	for k in 3:
		c.draw_line(center + Vector2(4, -8 + k * 8), center + Vector2(9, -8 + k * 8), Color("2f3a3a"), 1)

func _draw_strip_panel(c: Control, origin: Vector2) -> void:
	var panel := Rect2(origin, Vector2(CANVAS_SIZE.x - origin.x - 6, CANVAS_SIZE.y - 12))
	c.draw_style_box(EcoTheme.panel(EcoTheme.PARCHMENT, 6), panel)
	c.draw_string(EcoTheme.DISPLAY, origin + Vector2(0, 20), "Tira de teste", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 14, EcoTheme.BROWN_INK)
	# Tira: cabo branco e almofada reagente embaixo.
	var strip_x := origin.x + 26
	var dunk := 0.0
	if phase == Phase.REACT:
		dunk = 8.0 * sin(clampf(react / 0.5, 0.0, 1.0) * PI)
	var top := origin.y + 34 + dunk
	c.draw_rect(Rect2(strip_x - 1, top - 1, 20, 150), Color("3a2a1c"))
	c.draw_rect(Rect2(strip_x, top, 18, 148), Color("fbf7ea"))
	c.draw_rect(Rect2(strip_x, top + 108, 18, 40), strip_color())
	c.draw_rect(Rect2(strip_x + 2, top + 110, 3, 34), Color(1, 1, 1, 0.35))
	if phase in [Phase.REACT, Phase.RESULT]:
		var reading := shown_reading()
		c.draw_string(EcoTheme.DISPLAY, Vector2(strip_x - 16, top + 172), "%d%%" % reading, HORIZONTAL_ALIGNMENT_CENTER, 50, 20, EcoTheme.BROWN_INK)
	# Escala de cores com a marca de "limpa".
	var scale_x := origin.x + 82
	var scale_top := origin.y + 40
	var scale_h := 160.0
	for i in 32:
		var reading := 100.0 * i / 31.0
		c.draw_rect(Rect2(scale_x, scale_top + scale_h * i / 32.0, 22, ceilf(scale_h / 32.0) + 1), reading_color(reading))
	c.draw_rect(Rect2(scale_x - 1, scale_top - 1, 24, scale_h + 2), Color("3a2a1c"), false, 1)
	for mark: int in [0, 20, 50, 100]:
		var y := scale_top + scale_h * mark / 100.0
		c.draw_line(Vector2(scale_x + 22, y), Vector2(scale_x + 28, y), Color("3a2a1c"), 1)
		c.draw_string(EcoTheme.FONT, Vector2(scale_x + 30, y + 4), "%d%%" % mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, EcoTheme.BROWN_INK)
	var limit_y := scale_top + scale_h * RestorationTask.CLEAN_LIMIT / 100.0
	c.draw_string(EcoTheme.FONT, Vector2(scale_x + 30, scale_top + 22), "limpa", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, EcoTheme.SUCCESS_EDGE)
	c.draw_string(EcoTheme.FONT, Vector2(scale_x + 30, scale_top + scale_h - 16), "suja", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, EcoTheme.ERROR_INK)
	c.draw_line(Vector2(scale_x - 4, limit_y), Vector2(scale_x + 26, limit_y), EcoTheme.BROWN_INK, 2)
	if phase in [Phase.REACT, Phase.RESULT]:
		var y := scale_top + scale_h * shown_reading() / 100.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(scale_x - 3, y), Vector2(scale_x - 11, y - 5), Vector2(scale_x - 11, y + 5)]), EcoTheme.BROWN_INK)
