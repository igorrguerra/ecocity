extends Control

const BACKDROP = preload("res://assets/praca-tutorial.png")
const HOUSES = preload("res://assets/art/raw/casas_sustentavel.svg")
const RECYCLING = preload("res://assets/art/raw/reciclagem_sustentavel.svg")
const PARK = preload("res://assets/art/raw/parque_sustentavel.svg")
var overlay: Control
var play_button: Button
var sound_button: Button

func _ready() -> void:
	var background := TextureRect.new()
	background.texture = BACKDROP
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.21, 0.16, 0.52)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var left := ColorRect.new()
	left.color = Color("173f35")
	EcoTheme.place(left, Rect2(0, 0, 600, 720))
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left)
	_text("EcoCity", Rect2(64, 46, 450, 95), 80, Color("eff3d8"))
	_text("Planejar é cuidar.", Rect2(68, 142, 430, 35), 22, Color("bdccaa"))
	_text("Uma cidade melhor\ncomeça com você.", Rect2(64, 218, 480, 116), 43, Color.WHITE)
	var intro := _text("Explore a vila, conheça a Lia e abra um caminho para o viveiro sem derrubar a mata.", Rect2(68, 360, 425, 86), 22, Color("c5d3c1"))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play_button = EcoTheme.button("Explorar a vila   →", _on_play, true)
	play_button.add_theme_stylebox_override("normal", EcoTheme.panel(Color("e8cb72"), 12))
	play_button.add_theme_stylebox_override("hover", EcoTheme.panel(Color("f5dda0"), 12))
	play_button.add_theme_color_override("font_color", Color("173f35"))
	play_button.add_theme_color_override("font_focus_color", Color("173f35"))
	play_button.add_theme_color_override("font_hover_color", Color("173f35"))
	play_button.add_theme_font_size_override("font_size", 23)
	EcoTheme.place(play_button, Rect2(68, 474, 430, 62))
	add_child(play_button)
	var help := EcoTheme.button("Como jogar", _help)
	EcoTheme.place(help, Rect2(68, 552, 208, 44))
	add_child(help)
	var story := EcoTheme.button("A história", _story)
	EcoTheme.place(story, Rect2(290, 552, 208, 44))
	add_child(story)
	_text("Sem pressa. F11 alterna tela cheia e janela.", Rect2(68, 624, 455, 30), 16, Color("b1c4ac"))
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", EcoTheme.panel(Color("ffffff"), 26))
	EcoTheme.place(board, Rect2(648, 108, 568, 476))
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	_text("Bem-vindo a VerdeVale", Rect2(680, 130, 500, 40), 28)
	_text("Primeira tarefa: um caminho sem cortes.", Rect2(680, 175, 500, 30), 18, EcoTheme.MUTED)
	var map_art := Node2D.new()
	map_art.draw.connect(_draw_routes.bind(map_art))
	add_child(map_art)
	_art(HOUSES, Rect2(676, 222, 225, 225))
	_art(RECYCLING, Rect2(960, 260, 223, 223))
	_art(PARK, Rect2(800, 376, 150, 150))
	_text("Bairros", Rect2(730, 407, 150, 30), 18)
	_text("Reciclagem", Rect2(1020, 467, 150, 30), 18)
	var progress := "Primeira tarefa concluída · Jogue novamente" if GameState.exploration_completed else "Explore · Reaproveite · Construa · Plante"
	_text(progress, Rect2(684, 542, 500, 26), 17, EcoTheme.MUTED)
	sound_button = EcoTheme.button("", _toggle_sound)
	_update_sound()
	EcoTheme.place(sound_button, Rect2(958, 620, 144, 42))
	add_child(sound_button)
	var quit := EcoTheme.button("Sair", get_tree().quit)
	EcoTheme.place(quit, Rect2(1118, 620, 98, 42))
	add_child(quit)
	_text("Capítulo 1 / Vila do Ipê", Rect2(650, 629, 295, 28), 18, Color.WHITE)
	play_button.grab_focus()

func _draw_routes(canvas: Node2D) -> void:
	canvas.draw_dashed_line(Vector2(833, 337), Vector2(1070, 370), Color("d8b861"), 5, 10)
	canvas.draw_dashed_line(Vector2(852, 458), Vector2(1070, 370), Color("99b988"), 5, 10)

func _text(text: String, rect: Rect2, font_size: int, color: Color = EcoTheme.INK) -> Label:
	var label := EcoTheme.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	EcoTheme.place(label, rect)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _art(texture: Texture2D, rect: Rect2) -> void:
	var view := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = texture
	crop.region = Rect2(190, 190, 644, 644)
	view.texture = crop
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(view, rect)
	add_child(view)

func _on_play() -> void:
	GameState.current_level = 1
	get_tree().change_scene_to_file("res://scenes/exploration.tscn")

func _help() -> void:
	_show_overlay("Sua aventura começa na vila", "WASD ou setas: caminhar. Shift: correr.\nE: conversar e interagir com objetos próximos.\nI: abrir a mochila. Esc: pausar e retomar.\n\nFale com a Lia, recolha materiais e teste um caminho até o viveiro. Seus equipamentos abrem novas possibilidades. Nenhum material é gasto durante os testes.")

func _story() -> void:
	_show_overlay("Um caminho sem cortes", "O viveiro de VerdeVale ficou isolado depois que a passagem sobre o rio caiu. Um atalho pela mata parece fácil, mas custaria árvores.\n\nCom a ajuda da Lia, explore a vila, reaproveite materiais e encontre uma solução que cuide da comunidade e da floresta.")

func _show_overlay(title: String, body: String) -> void:
	if is_instance_valid(overlay):
		return
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.12, 0.09, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.panel())
	EcoTheme.place(panel, Rect2(310, 125, 660, 470))
	overlay.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	column.add_child(EcoTheme.label(title, 32))
	var description := EcoTheme.label(body, 22)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(description)
	var close := EcoTheme.button("Voltar ao menu", _close_overlay, true)
	column.add_child(close)
	close.grab_focus()

func _close_overlay() -> void:
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
	play_button.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(overlay):
		_close_overlay()
		get_viewport().set_input_as_handled()

func _toggle_sound() -> void:
	GameState.sound_enabled = not GameState.sound_enabled
	GameState.save_game()
	_update_sound()

func _update_sound() -> void:
	sound_button.text = "Som ligado" if GameState.sound_enabled else "Som desligado"
