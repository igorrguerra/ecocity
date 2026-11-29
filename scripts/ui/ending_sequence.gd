class_name EndingSequence
extends Control
## Encerramento do jogo (Cap. 3): epílogo em três cartelas com os lugares recuperados,
## créditos rolando e "FIM — Obrigado por jogar". Enter/E/clique avançam, Esc pula
## direto para o FIM; no FIM, qualquer um deles termina (sinal `finished`).
signal finished

enum Phase { CARDS, CREDITS, END }
const VIEW := Vector2(1280, 720)
const CARD_TIME := 6.0
const CREDIT_SPEED := 46.0
const TEAM := ["Igor Romero Guerra", "João Gabriel Leite Borges", "Pedro Maia Araujo Costa", "Vinni Lorenzo Gomes"]

var phase := Phase.CARDS
var card := 0
var card_time := 0.0
var clock := 0.0
var cards: Array = []
var health := 0
var missing: Array = []
var stage_root: Control
var credits_box: VBoxContainer
var end_box: VBoxContainer
var card_nodes: Array = []
var done := false

## health_value: Saúde final; missing_tasks: moradores que ainda podem ser ajudados.
func setup(health_value: int, missing_tasks: Array) -> EndingSequence:
	health = health_value
	missing = missing_tasks
	name = "EndingSequence"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	cards = [
		{"preview": 0, "title": "Vila do Ipê", "text": "A passagem segue firme sobre o rio. Nenhuma árvore foi cortada, e a mata da margem segurou o barranco na cheia."},
		{"preview": 1, "title": "Clareira das Águas", "text": "O córrego corre limpo, os peixes voltaram e as quatro mudas já fazem sombra na clareira."},
		{"preview": 2, "title": "VerdeVale depois da chuva", "text": _last_card_text()},
	]
	return self

func _last_card_text() -> String:
	var text := "Os moradores estão seguros, o óleo não voltou ao rio e a encosta firmou com raízes. Saúde de VerdeVale: %d%%." % health
	if health < 100 and not missing.is_empty():
		text += "\nAinda dá para chegar a 100%%: ajude %s." % _join(missing)
	elif health >= 100:
		text += "\nVerdeVale é uma vila modelo!"
	return text

static func _join(names: Array) -> String:
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " e " + str(names[-1])

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("0d1a14")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var glow := Control.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func() -> void:
		for i in 18:
			glow.draw_circle(VIEW * 0.5 + Vector2(0, 40), 620.0 - i * 30.0, Color(0.16, 0.30, 0.20, 0.05)))
	add_child(glow)
	stage_root = Control.new()
	stage_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage_root)
	for i in cards.size():
		card_nodes.append(_build_card(cards[i]))
	_build_credits()
	_build_end()
	var skip := EcoTheme.label("Enter  avançar     Esc  pular", 15, Color("cfd8c2"))
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	EcoTheme.place(skip, Rect2(880, 680, 380, 26))
	skip.name = "SkipHint"
	add_child(skip)
	_show_card(0)

func _build_card(data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(box, Rect2(140, 70, 1000, 580))
	box.modulate.a = 0.0
	stage_root.add_child(box)
	var heading := EcoTheme.label("Epílogo", 20, Color("f2d38a"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var title := EcoTheme.label(data.title, 44, Color("fff5d8"))
	title.add_theme_font_override("font", EcoTheme.DISPLAY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("1d3a2c"))
	title.add_theme_constant_override("outline_size", 8)
	box.add_child(title)
	var preview := ChapterPreview.new().setup(int(data.preview), "done")
	preview.name = "Preview"
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(preview)
	var text := EcoTheme.label(data.text, 22, Color("eef2df"))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.custom_minimum_size.x = 900
	box.add_child(text)
	return box

func _credit_line(text: String, size: int, color: Color, display := false) -> Label:
	var line := EcoTheme.label(text, size, color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.x = VIEW.x
	if display:
		line.add_theme_font_override("font", EcoTheme.DISPLAY)
	return line

func _build_credits() -> void:
	credits_box = VBoxContainer.new()
	credits_box.name = "Credits"
	credits_box.add_theme_constant_override("separation", 10)
	credits_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits_box.position = Vector2(0, VIEW.y)
	credits_box.visible = false
	stage_root.add_child(credits_box)
	var gold := Color("f2d38a")
	var light := Color("eef2df")
	var muted := Color("b9c7ad")
	credits_box.add_child(_credit_line("EcoCity — Vila do Ipê", 46, Color("fff5d8"), true))
	credits_box.add_child(_credit_line("Uma aventura sobre caminhos, água e cuidado com a mata.", 20, muted))
	var sections := [
		["Equipe", TEAM],
		["Jogo", ["Feito com Godot Engine."]],
		["Personagens", ["Lia, engenheira ambiental", "Carlos, prefeito de VerdeVale", "Tiago, catador de recicláveis", "Dona Cida, da horta comunitária", "Seu Bento, pescador do córrego"]],
		["Arte", ["Pixel-art original desenhada para o jogo e por código."]],
		["Música", ["Cozy Farm Music — Bramble & Byte (itch.io: aquumgifts), demo gratuita", "Pelican Breeze — An Evening at the Bar, por Agavius (CC0)"]],
		["Sons", ["Chuva, trovões, pássaros, passos e água sintetizados pelo próprio jogo."]],
		["Fonte", ["Outfit, licença SIL Open Font."]],
		["Agradecimento especial", ["A você, que cuidou de VerdeVale."]],
	]
	for section in sections:
		var gap := Control.new()
		gap.custom_minimum_size.y = 28
		credits_box.add_child(gap)
		credits_box.add_child(_credit_line(section[0], 26, gold, true))
		for line in section[1]:
			credits_box.add_child(_credit_line(line, 21, light))

func _build_end() -> void:
	end_box = VBoxContainer.new()
	end_box.name = "End"
	end_box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_box.add_theme_constant_override("separation", 12)
	end_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(end_box, Rect2(0, 180, VIEW.x, 360))
	end_box.visible = false
	stage_root.add_child(end_box)
	var fim := _credit_line("FIM", 96, Color("f2c84b"), true)
	fim.add_theme_color_override("font_outline_color", Color("1d3a2c"))
	fim.add_theme_constant_override("outline_size", 12)
	end_box.add_child(fim)
	end_box.add_child(_credit_line("Obrigado por jogar!", 34, Color("fff5d8"), true))
	end_box.add_child(_credit_line("Saúde de VerdeVale: %d%%" % health, 22, Color("cfe8b8")))
	end_box.add_child(_credit_line("Enter para continuar explorando a vila", 18, Color("b9c7ad")))

func _show_card(index: int) -> void:
	card = index
	card_time = 0.0
	for i in card_nodes.size():
		var node: Control = card_nodes[i]
		var target := 1.0 if i == index else 0.0
		node.create_tween().tween_property(node, "modulate:a", target, 0.6)

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	clock += delta
	match phase:
		Phase.CARDS:
			card_time += delta
			if card_time >= CARD_TIME:
				next()
		Phase.CREDITS:
			credits_box.position.y -= CREDIT_SPEED * delta
			if credits_box.position.y + credits_box.size.y < 40.0:
				_show_end()
		Phase.END:
			pass

## Enter/E/clique: próxima cartela, acelera os créditos ou termina.
func next() -> void:
	match phase:
		Phase.CARDS:
			if card + 1 < card_nodes.size():
				_show_card(card + 1)
			else:
				_start_credits()
		Phase.CREDITS:
			credits_box.position.y -= 240.0
			if credits_box.position.y + credits_box.size.y < 40.0:
				_show_end()
		Phase.END:
			_finish()

func _start_credits() -> void:
	phase = Phase.CREDITS
	for node in card_nodes:
		node.visible = false
	credits_box.visible = true
	credits_box.position.y = VIEW.y

func _show_end() -> void:
	phase = Phase.END
	for node in card_nodes:
		node.visible = false
	credits_box.visible = false
	end_box.visible = true
	end_box.modulate.a = 0.0
	end_box.create_tween().tween_property(end_box, "modulate:a", 1.0, 1.2)

## Esc: vai direto ao FIM (no FIM, termina).
func skip() -> void:
	if phase == Phase.END:
		_finish()
	else:
		_show_end()

func _finish() -> void:
	if done:
		return
	done = true
	set_process(false)
	finished.emit()

func _input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			skip()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]:
			next()
		elif event.keycode == KEY_F11 or event.alt_pressed:
			return
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		next()
		accept_event()
