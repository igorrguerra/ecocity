class_name PlantingMinigame
extends VBoxContainer
## Minijogo de plantio (Missões 1 e 2), dentro de uma janela de madeira, com a terra
## vista de perto em pixel-art. Tudo numa interação só, em passos curtos:
## 0) ESCOLHER (só na Missão 2): a muda certa para o solo. Errar não gasta muda.
## 1) CAVAR: E/clique repetido (ou segurado) aprofunda a cova até a marca. Passar do
##    ponto não existe: a terra só volta um pouco para o lugar.
## 2) PLANTAR: a muda balança devagar sobre a terra; E/clique com ela sobre a cova (ou
##    arraste com o mouse) a solta lá dentro. Depois, E aperta a terra em volta.
## 3) AGUAR: segure E/clique; o regador inclina, a terra escurece e a barra de umidade
##    sobe. Soltar na faixa verde conclui; passar dela só faz a água escorrer e baixar.
## O anfitrião aplica o estado a cada passo (sinais `dug` e `planted`) e o resultado
## final em `finished`. Esc (`cancelled`) fecha sem desfazer o que já foi feito.
signal dug
signal planted(species: String)
signal watered
signal finished
signal cancelled(step: int)
## Regador vazio (Missão 2): a janela fecha com o canteiro plantado e não regado.
signal can_empty
signal choice_made(species: String, ok: bool)

enum Step { CHOOSE, DIG, PLANT, WATER, EMPTY, DONE }
const STEP_NAMES := {Step.CHOOSE: "Escolher", Step.DIG: "Cavar", Step.PLANT: "Plantar", Step.WATER: "Aguar"}
## Cena em pixels lógicos, desenhada em 3×.
const PIXEL := 3.0
const CANVAS_SIZE := Vector2(588, 252)
const GROUND_Y := 40.0
const HOLE_X := 98.0
const HOLE_DEPTH := 20.0
const DIG_PER_PRESS := 0.2
const DIG_RATE := 0.8
const SWING_PERIOD := 3.4
const SWING_RANGE := 46.0
## Fração do balanço em que a muda conta como "sobre a cova" (generoso para crianças).
const ALIGN_TOLERANCE := 0.24
const DROP_TIME := 0.3
const COVER_PRESSES := 2
const WATER_RATE := 0.45
const WET_MIN := 0.62
const WET_MAX := 0.84
const DRAIN_RATE := 0.35
const BEAT := 0.55
## Regador: posição (pixels lógicos) e inclinação máxima ao regar.
const CAN_BASE := Vector2(60, 16)
const CAN_TILT := 0.6
const DONE_TIME := 1.8
const SOIL := Color("8a6b4d")
const SOIL_DEEP := Color("745840")
const SOIL_WET := Color("4e3a29")
const HOLE := Color("3f2c1d")
const HOLE_SHADE := Color("2c1f15")
const PILE := Color("9a7652")
const SPECK := Color("6c5039")
const SPECK_LIGHT := Color("a88663")

var step := Step.DIG
var plan: Array = []
var species := FieldAction.DEFAULT_SPECIES
var choices: Array = []
var choose: Callable
var water_left := -1
var soil_text := ""
var depth := 0.0
var stroke := 0.0
var holding := false
var beat := 0.0
var next_step := -1
var clock := 0.0
var swing_clock := 0.0
var seed_x := 0.0
var dragging := false
var drop := -1.0
var cover := 0
var moisture := 0.0
var pouring := false
var tilt := 0.0
var done_time := 0.0
var feedback := ""
var feedback_error := false
var particles: Array = []
var done := false
var armed := false
var canvas: Control
var status: Label
var steps_row: HBoxContainer
var choice_grid: GridContainer
var action_button: Button
var cancel_button: Button

## config: species, choices (Array de espécies; vazio = sem escolha), choose (Callable
## espécie -> bool), soil (texto do solo), start ("dig", "plant" ou "water") e water
## (regas no regador; -1 = ilimitado).
func setup(config: Dictionary) -> PlantingMinigame:
	name = "PlantingMinigame"
	species = str(config.get("species", FieldAction.DEFAULT_SPECIES))
	choices = config.get("choices", [])
	choose = config.get("choose", Callable())
	soil_text = str(config.get("soil", ""))
	water_left = int(config.get("water", -1))
	var start := str(config.get("start", "dig"))
	if not choices.is_empty() and start != "water":
		plan.append(Step.CHOOSE)
	if start == "dig":
		plan.append(Step.DIG)
	if start in ["dig", "plant"]:
		plan.append(Step.PLANT)
	plan.append(Step.WATER)
	step = plan[0]
	if start != "dig":
		depth = 1.0
	if start == "water":
		drop = DROP_TIME
		cover = COVER_PRESSES
	add_theme_constant_override("separation", 10)
	steps_row = HBoxContainer.new()
	steps_row.alignment = BoxContainer.ALIGNMENT_CENTER
	steps_row.add_theme_constant_override("separation", 6)
	add_child(steps_row)
	status = EcoTheme.label("", 18, EcoTheme.BROWN_INK)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(CANVAS_SIZE.x, 50)
	add_child(status)
	canvas = Control.new()
	canvas.name = "PlantingCanvas"
	canvas.custom_minimum_size = CANVAS_SIZE
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.clip_contents = true
	canvas.draw.connect(_draw_canvas)
	canvas.gui_input.connect(_canvas_input)
	add_child(canvas)
	if not choices.is_empty():
		choice_grid = GridContainer.new()
		choice_grid.name = "SeedChoices"
		choice_grid.columns = 2
		choice_grid.add_theme_constant_override("h_separation", 12)
		choice_grid.add_theme_constant_override("v_separation", 10)
		choice_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for option in choices:
			var button := EcoTheme.wood_button(option, _pick.bind(option))
			button.name = "Seed_" + str(option)
			button.custom_minimum_size = Vector2(286, 54)
			add_seed_icon(button, option)
			choice_grid.add_child(button)
		add_child(choice_grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	action_button = EcoTheme.wood_button("", Callable(), true)
	action_button.name = "PlantingAction"
	action_button.custom_minimum_size = Vector2(260, 42)
	# Segurar o botão também vale (cavar e aguar).
	action_button.button_down.connect(press)
	action_button.button_up.connect(release)
	row.add_child(action_button)
	cancel_button = EcoTheme.wood_button("Sair  [Esc]", escape)
	cancel_button.name = "PlantingCancel"
	cancel_button.custom_minimum_size = Vector2(160, 42)
	row.add_child(cancel_button)
	_enter(step)
	return self

## Ícone da muda (mesmo desenho do canteiro) à esquerda do botão da espécie.
static func add_seed_icon(button: Button, option: String) -> void:
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBox
		style.content_margin_left = 64
		button.add_theme_stylebox_override(state, style)
	var icon := Control.new()
	icon.name = "SeedIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = Vector2(32, 49)
	icon.draw.connect(func() -> void: WorldProps.draw_seedling(icon, option, "recovered", 0.67, 0))
	button.add_child(icon)

func _ready() -> void:
	_focus_default.call_deferred()

func _focus_default() -> void:
	if done or not is_inside_tree():
		return
	var target: Control = action_button
	if step == Step.CHOOSE and is_instance_valid(choice_grid) and choice_grid.get_child_count() > 0:
		target = choice_grid.get_child(0)
	if is_instance_valid(target) and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
		target.grab_focus()

func _process(delta: float) -> void:
	advance(delta)

func seed_button(option: String) -> Button:
	if not is_instance_valid(choice_grid):
		return null
	for child in choice_grid.get_children():
		if child is Button and child.text == option:
			return child
	return null

# --- Lógica -------------------------------------------------------------------------
func advance(delta: float) -> void:
	armed = true
	clock += delta
	if beat > 0.0:
		beat -= delta
		if beat <= 0.0 and next_step >= 0:
			var target := next_step
			next_step = -1
			_enter(target)
	match step:
		Step.DIG:
			stroke = maxf(stroke - delta * 3.5, 0.0)
			if holding and beat <= 0.0:
				_dig(DIG_RATE * delta)
		Step.PLANT:
			if drop < 0.0 and not dragging:
				swing_clock += delta
				seed_x = sin(swing_clock * TAU / SWING_PERIOD)
			elif drop >= 0.0 and drop < DROP_TIME:
				drop = minf(drop + delta, DROP_TIME)
				if drop >= DROP_TIME:
					_burst(Vector2(HOLE_X, GROUND_Y + 6), 4, PILE)
					_refresh()
		Step.WATER:
			tilt = move_toward(tilt, 1.0 if pouring else 0.0, delta * 5.0)
			if pouring and beat <= 0.0:
				moisture = minf(moisture + WATER_RATE * delta, 1.0)
				if fposmod(clock, 0.08) < delta:
					_spawn_drop()
			elif moisture > WET_MAX and beat <= 0.0:
				# Encharcou: a água escorre e a umidade baixa sozinha até a faixa.
				moisture = maxf(moisture - DRAIN_RATE * delta, WET_MAX - 0.03)
				if moisture <= WET_MAX:
					_water_ok()
			if moisture > WET_MAX and fposmod(clock, 0.1) < delta:
				_spawn_runoff()
		Step.DONE:
			done_time += delta
			if done_time >= DONE_TIME:
				_close(true)
				return
	_tick_particles(delta)
	if is_instance_valid(canvas):
		canvas.queue_redraw()

## E / Espaço / clique / botão: a ação do passo atual.
func press() -> void:
	if done:
		return
	match step:
		Step.CHOOSE:
			var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
			if focused is Button and focused.get_parent() == choice_grid:
				_pick(focused.text)
		Step.DIG:
			holding = true
			if beat > 0.0:
				# Já está na fundura certa: a terra só volta um pouco para o lugar.
				_burst(Vector2(HOLE_X + 14, GROUND_Y - 2), 4, PILE, -1.0)
				feedback = "Já está na fundura certa! A terra volta para o lugar."
				feedback_error = false
				_refresh()
				return
			_dig(DIG_PER_PRESS)
		Step.PLANT:
			if drop < 0.0:
				if aligned():
					_drop_seedling()
				else:
					feedback = "Quase! Espere a muda ficar bem em cima da cova."
					feedback_error = false
					_refresh()
			elif drop >= DROP_TIME and cover < COVER_PRESSES:
				cover += 1
				_burst(Vector2(HOLE_X - 8 + cover * 6, GROUND_Y + 2), 5, PILE)
				if cover >= COVER_PRESSES:
					planted.emit(species)
					feedback = ""
					_finish_step()
				_refresh()
		Step.WATER:
			if beat <= 0.0:
				pouring = true
				feedback = ""
				_refresh()
		Step.EMPTY:
			_close_empty()
		Step.DONE:
			_close(true)

## Soltar E / clique / botão.
func release() -> void:
	holding = false
	if done or step != Step.WATER or not pouring:
		return
	pouring = false
	if moisture >= WET_MIN and moisture <= WET_MAX:
		_water_ok()
	elif moisture < WET_MIN:
		feedback = "Mais um pouquinho de água: segure até a faixa verde." if moisture > 0.05 else ""
		feedback_error = false
		_refresh()
	else:
		feedback = "Encharcou um pouco: a água escorre e a terra absorve."
		feedback_error = false
		_refresh()

## A muda está sobre a cova?
func aligned() -> bool:
	return absf(seed_x) <= ALIGN_TOLERANCE

func _dig(amount: float) -> void:
	if depth >= 1.0:
		return
	var before := depth
	depth = minf(depth + amount, 1.0)
	if int(before * 5.0) != int(depth * 5.0) or amount >= DIG_PER_PRESS:
		stroke = 1.0
		_burst(Vector2(HOLE_X + 4, GROUND_Y + depth * HOLE_DEPTH - 2), 5, PILE)
	feedback = ""
	if depth >= 1.0:
		dug.emit()
		_finish_step()
	_refresh()

func _drop_seedling() -> void:
	drop = 0.0
	seed_x = 0.0
	dragging = false
	feedback = ""
	_refresh()

func _water_ok() -> void:
	if step != Step.WATER or next_step >= 0:
		return
	pouring = false
	moisture = clampf(moisture, WET_MIN, WET_MAX)
	if water_left > 0:
		water_left -= 1
	watered.emit()
	_finish_step()
	_refresh()

## Conclui o passo atual e passa ao próximo depois de uma pequena pausa.
func _finish_step() -> void:
	holding = false
	var index := plan.find(step)
	next_step = plan[index + 1] if index >= 0 and index + 1 < plan.size() else Step.DONE
	beat = BEAT

func _enter(target: int) -> void:
	step = target as Step
	feedback = ""
	feedback_error = false
	holding = false
	if step == Step.WATER and water_left == 0:
		step = Step.EMPTY
	if step == Step.DONE:
		done_time = 0.0
	canvas.visible = step != Step.CHOOSE
	if is_instance_valid(choice_grid):
		choice_grid.visible = step == Step.CHOOSE
	_refresh()
	if is_inside_tree():
		_focus_default.call_deferred()

## Escolha da espécie (Missão 2): o anfitrião valida e dá o retorno (vermelho/tremor).
func _pick(option: String) -> void:
	if done or step != Step.CHOOSE:
		return
	var ok: bool = choose.call(option) if choose.is_valid() else true
	choice_made.emit(option, ok)
	if ok:
		species = option
		_finish_step()
		_refresh()

## Mostra a explicação do erro em vermelho, no lugar das instruções.
func show_error(text: String) -> void:
	feedback = text
	feedback_error = true
	_refresh()

func _close_empty() -> void:
	done = true
	set_process(false)
	can_empty.emit()

## Esc: no fim conclui; antes, só fecha (o que já foi feito no canteiro fica).
func escape() -> void:
	if done:
		return
	if step == Step.DONE or next_step == Step.DONE:
		_close(true)
	elif step == Step.EMPTY:
		_close_empty()
	else:
		_close(false)

## Passo atingido no canteiro: "dug" (cavado), "planted" (plantado) ou "" (nada).
func reached() -> String:
	if step == Step.WATER or step == Step.EMPTY or step == Step.DONE or next_step == Step.WATER:
		return "planted"
	if depth >= 1.0:
		return "dug"
	return ""

func _close(complete: bool) -> void:
	done = true
	pouring = false
	set_process(false)
	if complete:
		finished.emit()
	else:
		cancelled.emit(step)

func _input(event: InputEvent) -> void:
	if done or not is_visible_in_tree():
		return
	if event is InputEventKey and not event.echo:
		match event.keycode:
			# E (e Espaço) é a ação principal, seja qual for o foco; segurar vale.
			KEY_E, KEY_SPACE:
				if event.keycode == KEY_SPACE and event.pressed and _cancel_focused():
					escape()
				elif event.pressed:
					if armed: press()
				else:
					release()
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER:
				if event.pressed:
					activate_focused()
				else:
					release()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if event.pressed:
					escape()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		# Soltar o clique fora do desenho também solta o regador.
		if dragging:
			_end_drag()
		release()

func _cancel_focused() -> bool:
	return get_viewport().gui_get_focus_owner() == cancel_button

## Enter: aciona o botão com foco (Sair → escape; espécie → escolhe; senão, a ação).
func activate_focused() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == cancel_button:
		escape()
	elif focused is Button and focused.get_parent() == choice_grid:
		_pick(focused.text)
	else:
		press()
		if step != Step.WATER:
			release()

func _canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if step == Step.PLANT and drop < 0.0 and _near_seedling(event.position):
				dragging = true
			else:
				press()
		else:
			if dragging:
				_end_drag()
			release()
		canvas.accept_event()
	elif event is InputEventMouseMotion and dragging:
		seed_x = clampf((event.position.x / PIXEL - HOLE_X) / SWING_RANGE, -1.0, 1.0)
		canvas.accept_event()

func _near_seedling(at: Vector2) -> bool:
	var foot := Vector2(HOLE_X + seed_x * SWING_RANGE, _seed_foot_y()) * PIXEL
	return Rect2(foot + Vector2(-20, -44) * PIXEL * 0.6, Vector2(40, 64) * PIXEL * 0.6).has_point(at)

func _end_drag() -> void:
	dragging = false
	if aligned():
		_drop_seedling()
	else:
		swing_clock = asin(clampf(seed_x, -1.0, 1.0)) * SWING_PERIOD / TAU
		feedback = "Solte a muda bem em cima da cova."
		_refresh()

func _refresh() -> void:
	if not is_instance_valid(status):
		return
	var text := ""
	var button := ""
	match step:
		Step.CHOOSE:
			text = "%s.\nQual muda combina com este solo? Ipê: sol e solo seco. Ingá: umidade. Embaúba: área degradada. Aroeira: pedregoso." % soil_text
			button = "Escolher  [E]"
		Step.DIG:
			text = "Cave a cova: aperte E (ou clique) várias vezes, ou segure, até a marca dourada."
			button = "Cavar  [E]"
			if next_step >= 0:
				text = "Cova pronta, na fundura certa!"
		Step.PLANT:
			if drop < 0.0:
				text = "Aperte E (ou clique) quando a muda estiver em cima da cova. Também dá para arrastar com o mouse."
				button = "Soltar a muda  [E]"
			elif cover < COVER_PRESSES:
				text = "A muda entrou na cova! Aperte E para cobrir e apertar a terra em volta (%d/%d)." % [cover, COVER_PRESSES]
				button = "Apertar a terra  [E]"
			else:
				text = "Muda firme na terra!"
				button = "Apertar a terra  [E]"
		Step.WATER:
			text = "Segure E (ou o clique) para regar. Solte quando a umidade chegar à faixa verde."
			button = "Regar (segure)  [E]"
			if next_step >= 0:
				text = "Terra úmida na medida certa!"
		Step.EMPTY:
			text = "O regador está vazio! Encha na torneira da cisterna e volte: a muda fica plantada esperando a água."
			button = "Fechar  [E]"
		Step.DONE:
			text = "Plantio concluído! A muda está plantada e regada."
			button = "Concluir  [E]"
	if feedback != "":
		text = feedback
	status.text = text
	status.add_theme_color_override("font_color", EcoTheme.ERROR_INK if feedback_error else EcoTheme.SUCCESS_EDGE if step == Step.DONE else EcoTheme.BROWN_INK)
	action_button.text = button
	action_button.visible = step != Step.CHOOSE
	cancel_button.text = "Sair  [Esc]"
	cancel_button.visible = step not in [Step.DONE, Step.EMPTY]
	_refresh_steps()

func _refresh_steps() -> void:
	for child in steps_row.get_children():
		steps_row.remove_child(child)
		child.queue_free()
	var all: Array = ([Step.CHOOSE] if not choices.is_empty() else []) + [Step.DIG, Step.PLANT, Step.WATER]
	var current := step
	if step == Step.EMPTY:
		current = Step.WATER
	for i in all.size():
		var item: int = all[i]
		var finished_step := current == Step.DONE or all.find(current) > i or (next_step >= 0 and current == item)
		var chip := PanelContainer.new()
		var on := item == current and not finished_step
		chip.add_theme_stylebox_override("panel", EcoTheme.panel(EcoTheme.BRASS_LIGHT if on else EcoTheme.LEAF if finished_step else EcoTheme.PARCHMENT_DEEP, 6))
		var caption := EcoTheme.label(("✓ " if finished_step else "%d  " % (i + 1 if choices.is_empty() else i)) + STEP_NAMES[item], 15, EcoTheme.PARCHMENT_PAGE if finished_step else EcoTheme.BROWN_INK)
		caption.add_theme_constant_override("outline_size", 0)
		var margin := MarginContainer.new()
		for side in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + side, 10)
		margin.add_child(caption)
		chip.add_child(margin)
		steps_row.add_child(chip)
		if i < all.size() - 1:
			steps_row.add_child(EcoTheme.label("›", 16, EcoTheme.BROWN_MUTED))

# --- Partículas ---------------------------------------------------------------------
func _burst(at: Vector2, count: int, color: Color, side := 1.0) -> void:
	for i in count:
		var spread := float(i) / maxf(count - 1, 1) - 0.5
		particles.append({"p": at, "v": Vector2((18.0 + spread * 36.0) * side, -38.0 - absf(spread) * 20.0), "life": 0.7, "color": color.lerp(Color.WHITE, 0.08 * (i % 2))})

func _spawn_drop() -> void:
	particles.append({"p": _spout() + Vector2(0, 1), "v": Vector2(14, 6), "life": 1.0, "color": Color("b7e3ed"), "water": true})

func _spawn_runoff() -> void:
	for s in [-1.0, 1.0]:
		particles.append({"p": Vector2(HOLE_X + s * 22.0, GROUND_Y - 1), "v": Vector2(s * 24.0, 0), "life": 0.8, "color": Color("9fd0dc"), "flat": true})

func _tick_particles(delta: float) -> void:
	var alive: Array = []
	for item in particles:
		item.life -= delta
		if item.life <= 0.0:
			continue
		if not item.get("flat", false):
			item.v.y += 140.0 * delta
		item.p += item.v * delta
		if item.get("water", false) and item.p.y >= GROUND_Y:
			continue
		alive.append(item)
	particles = alive

# --- Desenho ------------------------------------------------------------------------
func _seed_foot_y() -> float:
	if drop < 0.0:
		return GROUND_Y - 22.0 + roundf(sin(clock * 2.0))
	return lerpf(GROUND_Y - 22.0, GROUND_Y + 1.0, smoothstep(0.0, 1.0, drop / DROP_TIME))

func _spout() -> Vector2:
	return CAN_BASE + Vector2(21, 2).rotated(CAN_TILT * tilt)

func _px(c: Control, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(Vector2(roundf(x), roundf(y)) * PIXEL, Vector2(roundf(w), roundf(h)) * PIXEL), color)

func _draw_canvas() -> void:
	var c := canvas
	var w := CANVAS_SIZE.x / PIXEL
	var h := CANVAS_SIZE.y / PIXEL
	# Céu de pergaminho, mata ao fundo e a linha de grama.
	_px(c, 0, 0, w, GROUND_Y, Color("d8e6c8"))
	for i in 14:
		var x := float(i * 15 - 4)
		_px(c, x, GROUND_Y - 9 - (i * 7) % 5, 13, 9 + (i * 7) % 5, Color("a9c58f"))
	_px(c, 0, GROUND_Y - 3, w, 3, Color("6f9d4f"))
	for i in 24:
		var x := float(i * 8 + (i * 5) % 3)
		if absf(x - HOLE_X) < 24:
			continue
		_px(c, x, GROUND_Y - 5, 1, 2, Color("4f7d3c"))
		_px(c, x + 2, GROUND_Y - 4, 1, 1, Color("8fbf68"))
	# Terra em camadas, com pedrinhas e grãos.
	_px(c, 0, GROUND_Y, w, h - GROUND_Y, SOIL)
	_px(c, 0, GROUND_Y + 26, w, h - GROUND_Y - 26, SOIL_DEEP)
	for i in 60:
		# Grãos espalhados por um hash simples (sem fileiras diagonais).
		var hashed := (i * 2654435761) % 1000003
		var x := float(hashed % int(w))
		var y := GROUND_Y + 2 + float((hashed / 7) % int(h - GROUND_Y - 3))
		_px(c, x, y, 2 if i % 3 == 0 else 1, 1, SPECK if i % 2 else SPECK_LIGHT)
	for stone in [Vector2(22, 50), Vector2(160, 56), Vector2(140, 74), Vector2(40, 76)]:
		_px(c, stone.x, stone.y, 5, 3, Color("8f8a78"))
		_px(c, stone.x + 1, stone.y, 3, 1, Color("b4ae98"))
	# Terra molhada: escurece em volta da muda conforme a umidade.
	if moisture > 0.0:
		var spread := 14.0 + moisture * 26.0
		var deep := 4.0 + moisture * 18.0
		var wet := Color(SOIL_WET, clampf(moisture * 0.95, 0.0, 0.85))
		_px(c, HOLE_X - spread, GROUND_Y, spread * 2.0, deep * 0.6, wet)
		_px(c, HOLE_X - spread * 0.7, GROUND_Y + deep * 0.6, spread * 1.4, deep * 0.4, wet)
	var fill := float(cover) / COVER_PRESSES
	var hole_depth := depth * HOLE_DEPTH * (1.0 - fill * 0.9)
	# Monte de terra tirada da cova (diminui ao cobrir).
	var pile := depth * (1.0 - fill * 0.8)
	if pile > 0.02:
		var ph := roundf(2.0 + pile * 8.0)
		for k in int(ph):
			var half := roundf((ph - k) * 2.2 + 2.0)
			_px(c, HOLE_X + 34 - half, GROUND_Y - 1 - k, half * 2.0, 1, PILE if k % 3 else PILE.darkened(0.08))
		_px(c, HOLE_X + 30, GROUND_Y - ph + 1, 2, 1, SPECK_LIGHT)
	# A cova: trapézio escuro em degraus.
	if hole_depth >= 1.0:
		for row in int(hole_depth):
			var half := lerpf(16.0, 10.0, float(row) / HOLE_DEPTH)
			_px(c, HOLE_X - half, GROUND_Y + row, half * 2.0, 1, HOLE if row < hole_depth - 2 else HOLE_SHADE)
		_px(c, HOLE_X - 16, GROUND_Y, 32, 1, HOLE_SHADE)
	elif depth < 0.01 and step in [Step.DIG, Step.CHOOSE]:
		# Onde cavar: anel de pedrinhas claras (nada de estaca no meio da terra).
		for k in 6:
			var a := TAU * k / 6.0
			_px(c, HOLE_X + cos(a) * 12.0 - 1, GROUND_Y + 3 + sin(a) * 2.0, 2, 1, Color("c8b48e"))
	if fill > 0.0:
		_px(c, HOLE_X - 15, GROUND_Y - 1, 30, 2, PILE.darkened(0.05 if moisture <= 0.0 else 0.35))
	# Marca da fundura certa (só ao cavar).
	if step == Step.DIG:
		var mark_y := GROUND_Y + HOLE_DEPTH
		var gold := EcoTheme.FOCUS_GOLD if depth >= 1.0 else EcoTheme.BRASS
		for x in range(int(HOLE_X) - 22, int(HOLE_X) + 22, 4):
			_px(c, x, mark_y, 2, 1, gold)
		c.draw_style_box(EcoTheme.panel(Color("f5dc8c") if depth >= 1.0 else Color("e9dfb8"), 3), Rect2(Vector2(HOLE_X + 26, mark_y - 4) * PIXEL, Vector2(96, 20)))
		c.draw_string(EcoTheme.FONT, Vector2(HOLE_X + 26, mark_y - 4) * PIXEL + Vector2(0, 15), "fundura certa", HORIZONTAL_ALIGNMENT_CENTER, 96, 13, EcoTheme.BROWN_INK)
		_draw_shovel(c)
	if step == Step.PLANT or step in [Step.WATER, Step.EMPTY, Step.DONE] or next_step == Step.WATER:
		_draw_seedling(c)
	if step in [Step.WATER, Step.EMPTY]:
		_draw_can(c)
	for item in particles:
		var p: Vector2 = item.p
		var a := clampf(item.life / 0.4, 0.0, 1.0)
		_px(c, p.x, p.y, 1 if item.get("water", false) else 2, 2 if item.get("water", false) else 1, Color(item.color, a))
	if step in [Step.WATER, Step.EMPTY, Step.DONE]:
		_draw_moisture(c)
	if step == Step.PLANT and drop < 0.0:
		_draw_aim(c)

func _draw_shovel(c: Control) -> void:
	# A pá entra na cova e alavanca a terra a cada pazada.
	var tip := Vector2(HOLE_X + 2, GROUND_Y + depth * HOLE_DEPTH - 1 - stroke * 9.0)
	var lean := Vector2(14, -26) + Vector2(-4, 4) * stroke
	var handle := tip + lean
	c.draw_line((tip + Vector2(0, -6)) * PIXEL, handle * PIXEL, Color("263d42"), 3 * PIXEL)
	c.draw_line((tip + Vector2(0, -6)) * PIXEL, handle * PIXEL, Color("bb8957"), 1.6 * PIXEL)
	_px(c, handle.x - 3, handle.y - 1, 7, 2, Color("263d42"))
	_px(c, handle.x - 2, handle.y - 1, 5, 1, Color("d9a86c"))
	_px(c, tip.x - 4, tip.y - 7, 8, 7, Color("263d42"))
	_px(c, tip.x - 3, tip.y - 6, 6, 5, Color("bdcfce"))
	_px(c, tip.x - 3, tip.y - 6, 2, 4, Color("e6f0ef"))
	_px(c, tip.x - 2, tip.y - 1, 4, 1, Color("263d42"))

func _draw_seedling(c: Control) -> void:
	var foot := Vector2(HOLE_X + seed_x * SWING_RANGE, _seed_foot_y()).round()
	var planted_now := drop >= DROP_TIME
	# Torrão com raízes sob o pé da muda (some na cova quando ela entra).
	if not planted_now:
		_px(c, foot.x - 4, foot.y + 1, 8, 6, Color("5f4630"))
		_px(c, foot.x - 3, foot.y + 7, 6, 2, Color("5f4630"))
		_px(c, foot.x - 3, foot.y + 2, 2, 2, Color("7c5c3e"))
		for r in [-3, 0, 3]:
			_px(c, foot.x + r, foot.y + 9, 1, 3, Color("d9c7a0"))
	var texture := WorldProps.seedling_texture(species, "sown", 0.0, 0)
	var origin := foot - Vector2(WorldProps.SEEDLING_FOOT)
	c.draw_texture_rect(texture, Rect2(origin * PIXEL, Vector2(WorldProps.SEEDLING_SIZE) * PIXEL), false)
	if not planted_now:
		# A mão segura o torrão pelo lado.
		_px(c, foot.x - 8, foot.y + 2, 4, 4, Color("2f1d12"))
		_px(c, foot.x - 7, foot.y + 3, 3, 2, Color("e0a878"))

func _draw_aim(c: Control) -> void:
	var on := aligned()
	var gold := EcoTheme.FOCUS_GOLD if on else Color(EcoTheme.BRASS, 0.7)
	var x := HOLE_X + seed_x * SWING_RANGE
	for y in range(int(GROUND_Y - 10), int(GROUND_Y - 1), 3):
		_px(c, x, y, 1, 2, gold)
	# Moldura da cova: dourada quando a muda está em cima dela.
	_px(c, HOLE_X - 18, GROUND_Y - 1, 3, 1, gold)
	_px(c, HOLE_X + 15, GROUND_Y - 1, 3, 1, gold)
	_px(c, HOLE_X - 18, GROUND_Y - 1, 1, 3, gold)
	_px(c, HOLE_X + 17, GROUND_Y - 1, 1, 3, gold)

func _draw_can(c: Control) -> void:
	c.draw_set_transform(CAN_BASE * PIXEL, CAN_TILT * tilt, Vector2.ONE * PIXEL)
	var edge := Color("263d42")
	var body := Color("5f9db0") if step != Step.EMPTY else Color("8aa3a8")
	c.draw_rect(Rect2(-10, -2, 20, 14), edge)
	c.draw_rect(Rect2(-9, -1, 18, 12), body)
	c.draw_rect(Rect2(-9, -1, 18, 2), body.lightened(0.3))
	c.draw_rect(Rect2(-7, 1, 2, 8), Color(1, 1, 1, 0.35))
	# Bico e crivo.
	c.draw_line(Vector2(8, 6), Vector2(20, 2), edge, 3)
	c.draw_line(Vector2(8, 6), Vector2(20, 2), body, 1.4)
	c.draw_rect(Rect2(19, 0, 4, 4), edge)
	c.draw_rect(Rect2(20, 1, 2, 2), Color("c9a24e"))
	# Alça.
	c.draw_arc(Vector2(-2, -3), 7, PI, TAU, 8, edge, 2)
	c.draw_set_transform(Vector2.ZERO)
	if water_left >= 0:
		c.draw_style_box(EcoTheme.panel(EcoTheme.PARCHMENT, 4), Rect2(8, 8, 118, 22))
		c.draw_string(EcoTheme.FONT, Vector2(8, 24), "Regador: %d/2" % maxi(water_left, 0), HORIZONTAL_ALIGNMENT_CENTER, 118, 14, EcoTheme.ERROR_INK if water_left == 0 else EcoTheme.BROWN_INK)
	if pouring:
		var spout := _spout()
		for i in 6:
			var t := fposmod(clock * 3.0 + i / 6.0, 1.0)
			var p := spout.lerp(Vector2(HOLE_X - 6 + i * 2, GROUND_Y - 1), t)
			p.y -= sin(t * PI) * 2.0
			_px(c, p.x, p.y, 1, 2, Color("b7e3ed"))

func _draw_moisture(c: Control) -> void:
	var bar := Rect2(CANVAS_SIZE.x - 58, 30, 26, CANVAS_SIZE.y - 46)
	c.draw_style_box(EcoTheme.panel(EcoTheme.PARCHMENT, 4), Rect2(bar.position.x - 22, 4, 72, CANVAS_SIZE.y - 8))
	c.draw_string(EcoTheme.FONT, Vector2(bar.position.x - 22, 22), "umidade", HORIZONTAL_ALIGNMENT_CENTER, 72, 13, EcoTheme.BROWN_INK)
	c.draw_rect(bar.grow(2), Color("3a2a1c"))
	c.draw_rect(bar, Color("d9c7a0"))
	var band_top := bar.end.y - bar.size.y * WET_MAX
	var band_bottom := bar.end.y - bar.size.y * WET_MIN
	c.draw_rect(Rect2(bar.position.x, band_top, bar.size.x, band_bottom - band_top), Color("9ccf7a"))
	var level := bar.size.y * moisture
	c.draw_rect(Rect2(bar.position.x + 4, bar.end.y - level, bar.size.x - 8, level), Color("4f8fb0") if moisture <= WET_MAX else Color("6fa9c9"))
	var hot := moisture >= WET_MIN and moisture <= WET_MAX
	for y in [band_top, band_bottom]:
		c.draw_line(Vector2(bar.position.x - 5, y), Vector2(bar.end.x + 5, y), EcoTheme.SUCCESS_EDGE if hot else EcoTheme.LEAF_DARK, 2)
	if moisture > WET_MAX:
		c.draw_string(EcoTheme.FONT, Vector2(bar.position.x - 22, bar.position.y + 14), "escorre!", HORIZONTAL_ALIGNMENT_CENTER, 72, 12, Color("2f6f8f"))
