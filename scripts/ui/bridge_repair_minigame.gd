class_name BridgeRepairMinigame
extends VBoxContainer
## Desafio 5 (Cap. 3): último reparo da ponte, debaixo de chuva. O martelo balança
## sobre a tábua; aperte E/Espaço/clique quando ele estiver sobre o prego (faixa
## dourada). Quatro pregos. Errar só faz a tábua tremer (StormTask.hammer).
signal hammered(hit: bool)
signal completed
signal cancelled

const CANVAS_SIZE := Vector2(600, 230)
## Pregos: [tábua, posição x no canvas].
const NAIL_SPOTS := [[0, 150.0], [0, 450.0], [1, 210.0], [1, 390.0]]
const ZONE := 26.0
const STRIKE_TIME := 0.22

var task: StormTask
var clock := 0.0
var swing := 0.0
var strike := 0.0
var last_hit := true
var shake := 0.0
var feedback := ""
var done := false
var canvas: Control
var status: Label
var action_button: Button

func setup(storm: StormTask) -> BridgeRepairMinigame:
	task = storm
	name = "BridgeRepairMinigame"
	add_theme_constant_override("separation", 10)
	status = EcoTheme.label("", 17, EcoTheme.BROWN_INK)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(CANVAS_SIZE.x, 44)
	add_child(status)
	canvas = Control.new()
	canvas.name = "RepairCanvas"
	canvas.custom_minimum_size = CANVAS_SIZE
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_canvas)
	canvas.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			press()
			canvas.accept_event())
	add_child(canvas)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	action_button = EcoTheme.wood_button("Martelar  [E]", press, true)
	action_button.custom_minimum_size = Vector2(220, 42)
	row.add_child(action_button)
	var back := EcoTheme.wood_button("Pausar reparo  [Esc]", escape)
	back.custom_minimum_size = Vector2(220, 42)
	row.add_child(back)
	_refresh()
	return self

func _ready() -> void:
	action_button.grab_focus.call_deferred()

func _process(delta: float) -> void:
	advance(delta)

## Velocidade do martelo: um pouco mais rápida a cada prego.
func speed() -> float:
	return 1.5 + 0.25 * task.nails

func current_nail() -> Array:
	return NAIL_SPOTS[mini(task.nails, NAIL_SPOTS.size() - 1)]

## Posição x do martelo agora (vai e volta sobre a tábua).
func hammer_x() -> float:
	return lerpf(70.0, 530.0, 0.5 - 0.5 * cos(swing))

func on_target() -> bool:
	return absf(hammer_x() - float(current_nail()[1])) <= ZONE

func advance(delta: float) -> void:
	clock += delta
	if strike <= 0.0:
		swing += delta * speed()
	strike = maxf(0.0, strike - delta)
	shake = maxf(0.0, shake - delta)
	if is_instance_valid(canvas):
		canvas.queue_redraw()

func press() -> void:
	if done or strike > 0.0:
		return
	var hit := on_target()
	strike = STRIKE_TIME
	last_hit = hit
	task.hammer(hit)
	hammered.emit(hit)
	if hit:
		feedback = "Prego firme! %d/%d" % [task.nails, StormTask.NAILS]
	else:
		feedback = "Escorregou na chuva! Espere o martelo passar sobre o prego dourado."
		shake = 0.35
	_refresh()
	if task.nails >= StormTask.NAILS:
		done = true
		set_process(false)
		completed.emit()

## Pula para um acerto (testes e capturas).
func aim() -> void:
	var target := float(current_nail()[1])
	var t := clampf((target - 70.0) / 460.0, 0.0, 1.0)
	swing = acos(1.0 - 2.0 * t)
	strike = 0.0

func escape() -> void:
	if done: return
	done = true
	set_process(false)
	cancelled.emit()

func _input(event: InputEvent) -> void:
	if done or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: press()
		KEY_ESCAPE: escape()
		_: return
	get_viewport().set_input_as_handled()

func _refresh() -> void:
	if feedback == "":
		status.text = "Duas tábuas se soltaram. Martele quando o martelo estiver sobre o prego dourado. Pregos: %d/%d." % [task.nails, StormTask.NAILS]
		status.add_theme_color_override("font_color", EcoTheme.BROWN_INK)
	else:
		status.text = feedback
		status.add_theme_color_override("font_color", EcoTheme.SUCCESS_EDGE if last_hit else EcoTheme.ERROR_INK)

func _draw_canvas() -> void:
	var c := canvas
	# Rio cheio por baixo, correndo rápido, e chuva caindo.
	c.draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), Color("3e6f84"))
	for i in 22:
		var x := fposmod(i * 61.0 + clock * 160.0, CANVAS_SIZE.x + 40) - 20
		var y := 12.0 + (i * 37) % int(CANVAS_SIZE.y - 20)
		c.draw_line(Vector2(x, y), Vector2(x + 26, y), Color("8cc4d6"), 2)
	# Vigas da ponte e as duas tábuas soltas.
	for y in [52.0, 140.0]:
		c.draw_rect(Rect2(30, y - 10, 540, 6), Color("4b3725"))
	for plank in 2:
		var offset := Vector2.ZERO
		var current: bool = int(current_nail()[0]) == plank and task.nails < StormTask.NAILS
		if current and shake > 0.0:
			offset.x = sin(shake * 60.0) * 4.0
		var rect := Rect2(Vector2(40, 40 + plank * 88) + offset, Vector2(520, 46))
		StormProps.draw_plank(c, rect, current)
		for i in NAIL_SPOTS.size():
			if int(NAIL_SPOTS[i][0]) != plank:
				continue
			var nail := Vector2(float(NAIL_SPOTS[i][1]), rect.get_center().y) + offset
			if i < task.nails:
				c.draw_circle(nail, 5, Color("2e2e2e"))
				c.draw_circle(nail, 3, Color("b8b8b8"))
			elif i == task.nails:
				var zone := Rect2(nail.x - ZONE, rect.position.y - 4, ZONE * 2, rect.size.y + 8)
				c.draw_rect(zone, Color(EcoTheme.FOCUS_GOLD, 0.35 + 0.15 * sin(clock * 6.0)))
				c.draw_rect(zone, EcoTheme.FOCUS_GOLD, false, 2)
				c.draw_line(nail + Vector2(0, -10), nail + Vector2(0, 2), Color("9a9a9a"), 3)
				c.draw_circle(nail + Vector2(0, -10), 4, Color("c9c9c9"))
	# Martelo.
	if task.nails < StormTask.NAILS:
		var plank := int(current_nail()[0])
		var head_y := 40.0 + plank * 88.0 - 26.0 + (18.0 if strike > 0.0 else 0.0)
		var x := hammer_x()
		var tilt := 0.0 if strike > 0.0 else -0.35
		c.draw_set_transform(Vector2(x, head_y), tilt)
		c.draw_rect(Rect2(-3, -2, 6, 30), Color("5d3a20"))
		c.draw_rect(Rect2(-2, -2, 2, 30), Color("a8743f"))
		c.draw_rect(Rect2(-13, -8, 26, 12), Color("2e2e2e"))
		c.draw_rect(Rect2(-12, -7, 24, 4), Color("8a8a8a"))
		c.draw_set_transform(Vector2.ZERO)
		if strike > 0.0 and last_hit:
			for k in 5:
				var a := -PI * k / 4.0
				c.draw_line(Vector2(x, head_y + 26) + Vector2(cos(a), sin(a)) * 8, Vector2(x, head_y + 26) + Vector2(cos(a), sin(a)) * 15, EcoTheme.BRASS_LIGHT, 2)
	for i in 40:
		var x := fposmod(i * 47.0 + clock * 90.0, CANVAS_SIZE.x)
		var y := fposmod(i * 83.0 + clock * 420.0, CANVAS_SIZE.y)
		c.draw_line(Vector2(x, y), Vector2(x - 3, y + 10), Color(0.85, 0.92, 1.0, 0.45), 1)
