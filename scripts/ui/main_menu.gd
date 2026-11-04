extends Control
## Tela de abertura: o cenário e os personagens do jogo, com ações em um único painel.
const BACKDROP = preload("res://assets/praca-tutorial.png")
var overlay: Control
var play_button: Button
var sound_button: Button
var menu_panel: PanelContainer
var help_button: Button
var story_button: Button
var title_label: Label

func _ready() -> void:
	var background := TextureRect.new()
	background.texture = BACKDROP
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.06, 0.18, 0.13, 0.98), Color(0.06, 0.18, 0.13, 0.86), Color(0.06, 0.18, 0.13, 0.06)])
	gradient.offsets = PackedFloat32Array([0.0, 0.43, 1.0])
	var shade_texture := GradientTexture2D.new()
	shade_texture.gradient = gradient
	shade_texture.width = 1280
	shade_texture.height = 720
	shade_texture.fill_from = Vector2.ZERO
	shade_texture.fill_to = Vector2.RIGHT
	var shade := TextureRect.new()
	shade.texture = shade_texture
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	title_label = _text("EcoCity", Rect2(76, 54, 525, 142), 108, Color("f4eed4"))
	_text("Uma aventura por VerdeVale", Rect2(83, 202, 470, 36), 24, Color("cad7b8"))
	menu_panel = PanelContainer.new()
	var panel_style := EcoTheme.panel(Color("234e3e"), 12)
	panel_style.border_color = Color("8b9a65")
	panel_style.set_border_width_all(2)
	panel_style.content_margin_left = 20
	panel_style.content_margin_right = 20
	panel_style.content_margin_top = 20
	panel_style.content_margin_bottom = 20
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	EcoTheme.place(menu_panel, Rect2(80, 280, 398, 300))
	add_child(menu_panel)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	menu_panel.add_child(actions)
	play_button = _menu_button("Começar aventura", _on_play, true)
	actions.add_child(play_button)
	help_button = _menu_button("Como jogar", _help)
	actions.add_child(help_button)
	story_button = _menu_button("A história de VerdeVale", _story)
	actions.add_child(story_button)
	var chapter := EcoTheme.label("Capítulo 1 · Um caminho sem cortes", 16, Color("c9d6b7"))
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actions.add_child(chapter)
	_text("Explore a vila.\nCuide do que é nosso.", Rect2(718, 256, 460, 100), 38, Color("234e3c"))
	var characters := Node2D.new()
	characters.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	characters.draw.connect(_draw_characters.bind(characters))
	add_child(characters)
	_text("Você", Rect2(754, 592, 150, 28), 19, Color("294d39"))
	_text("Lia", Rect2(946, 592, 150, 28), 19, Color("294d39"))
	var progress := "Primeira tarefa concluída. A vila continua esperando por você." if GameState.exploration_completed else "A ponte caiu. Encontre um caminho que preserve a mata."
	_text(progress, Rect2(82, 611, 570, 48), 17, Color("d8e0c7"))
	_text("WASD / setas · E para interagir · F11 tela cheia", Rect2(82, 674, 730, 28), 15, Color("bbcbae"))
	sound_button = _menu_button("", _toggle_sound)
	_update_sound()
	EcoTheme.place(sound_button, Rect2(969, 30, 166, 44))
	add_child(sound_button)
	var quit := _menu_button("Sair", get_tree().quit)
	EcoTheme.place(quit, Rect2(1150, 30, 94, 44))
	add_child(quit)
	play_button.grab_focus()

func _menu_button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := EcoTheme.button(text, action, primary)
	button.custom_minimum_size.y = 52 if primary else 46
	button.add_theme_font_size_override("font_size", 23 if primary else 20)
	var normal := EcoTheme.panel(Color("e8ca76") if primary else Color("315e48"), 8)
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", EcoTheme.panel(Color("f2dfa3") if primary else Color("496f50"), 8))
	button.add_theme_stylebox_override("pressed", EcoTheme.panel(Color("c7a45a") if primary else Color("1a3e30"), 8))
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("234434") if primary else Color("f1efd7"))
	return button

func _draw_characters(canvas: Node2D) -> void:
	canvas.draw_set_transform(Vector2(828, 574), 0, Vector2(4, 4))
	CharacterArt.draw_player(canvas, Vector2.ZERO, Vector2.DOWN)
	canvas.draw_set_transform(Vector2(1018, 574), 0, Vector2(4, 4))
	CharacterArt.draw_lia(canvas, Vector2.ZERO, Vector2.DOWN)
	canvas.draw_set_transform(Vector2.ZERO)

func _text(text: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := EcoTheme.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(label, rect)
	add_child(label)
	return label

func _on_play() -> void:
	GameState.current_level = 1
	get_tree().change_scene_to_file("res://scenes/exploration.tscn")

func _help() -> void:
	_show_overlay("Seu primeiro dia na vila", "WASD ou setas: caminhar. Shift: correr.\nE: conversar e interagir com objetos próximos.\nI: abrir a mochila. Esc: pausar e retomar.\nF11 ou Alt+Enter: tela cheia e janela.\n\nConverse com a Lia, recolha materiais e teste uma passagem até o viveiro. Você só gasta tábuas quando confirma a construção.")

func _story() -> void:
	_show_overlay("Um caminho sem cortes", "O viveiro de VerdeVale ficou isolado depois que a passagem sobre o rio caiu. Um atalho pela mata parece fácil, mas custaria árvores.\n\nCom a ajuda da Lia, explore a vila, reaproveite materiais e encontre uma solução que cuide da comunidade e da floresta.")

func _show_overlay(title: String, body: String) -> void:
	if is_instance_valid(overlay):
		return
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.12, 0.09, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.panel())
	EcoTheme.place(panel, Rect2(310, 110, 660, 500))
	overlay.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	var heading := EcoTheme.label(title, 31)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	var description := EcoTheme.label(body, 21)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(description)
	var close := _menu_button("Voltar ao menu", _close_overlay, true)
	column.add_child(close)
	close.grab_focus()

func _close_overlay() -> void:
	if is_instance_valid(overlay):
		overlay.get_parent().remove_child(overlay)
		overlay.queue_free()
		overlay = null
	play_button.grab_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and is_instance_valid(overlay):
		_close_overlay()
		get_viewport().set_input_as_handled()

func _toggle_sound() -> void:
	GameState.sound_enabled = not GameState.sound_enabled
	GameState.save_game()
	_update_sound()

func _update_sound() -> void:
	sound_button.text = "Som ligado" if GameState.sound_enabled else "Som desligado"
