extends Control
## Tela de abertura: o cenário e os personagens do jogo, com ações em um único painel.
var overlay: Control
var play_button: Button
var sound_button: Button
var menu_panel: PanelContainer
var help_button: Button
var story_button: Button
var title_label: Label

func _ready() -> void:
	# A abertura usa a mesma vila e os mesmos sprites da exploração.
	var village := VillageWorld.new()
	village.position = Vector2(370, -180)
	village.scale = Vector2(1.12, 1.12)
	village.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(village)
	var scenery := Node2D.new()
	scenery.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scenery.draw.connect(func() -> void:
		for prop in village.depth_props():
			village.draw_prop(scenery, prop)
		CharacterArt.draw_player(scenery, Vector2(440, 500), Vector2.RIGHT)
		CharacterArt.draw_lia(scenery, Vector2(540, 510), Vector2.LEFT))
	village.add_child(scenery)
	var rail := Panel.new()
	rail.add_theme_stylebox_override("panel", EcoTheme.frame(Color("253d4e")))
	EcoTheme.place(rail, Rect2(-8, -8, 444, 736))
	add_child(rail)
	_text("Vila do Ipê", Rect2(52, 60, 320, 34), 24, Color("b3cfce"))
	var sign := Panel.new()
	sign.add_theme_stylebox_override("panel", EcoTheme.frame(Color("76513c")))
	EcoTheme.place(sign, Rect2(30, 118, 376, 124))
	add_child(sign)
	title_label = _text("EcoCity", Rect2(48, 124, 346, 103), 80, Color("fff0bb"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text("Água para a clareira" if GameState.exploration_completed else "Um caminho sem cortes", Rect2(52, 264, 330, 36), 23, Color("e5e4cd"))
	menu_panel = PanelContainer.new()
	menu_panel.add_theme_stylebox_override("panel", EcoTheme.panel(Color.TRANSPARENT, 0))
	EcoTheme.place(menu_panel, Rect2(34, 332, 368, 244))
	add_child(menu_panel)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	menu_panel.add_child(actions)
	play_button = _menu_button("Jogar", _on_play, true)
	actions.add_child(play_button)
	help_button = _menu_button("Como jogar", _help)
	actions.add_child(help_button)
	story_button = _menu_button("A história", _story)
	actions.add_child(story_button)
	_text("WASD  Andar     E  Conversar", Rect2(52, 620, 338, 28), 17, Color("b3cfce"))
	sound_button = _menu_button("", _toggle_sound)
	_update_sound()
	EcoTheme.place(sound_button, Rect2(52, 662, 190, 38))
	add_child(sound_button)
	var quit := _menu_button("Sair", get_tree().quit)
	EcoTheme.place(quit, Rect2(264, 662, 118, 38))
	add_child(quit)
	var location := PanelContainer.new()
	location.add_theme_stylebox_override("panel", EcoTheme.frame(Color("253d4e")))
	EcoTheme.place(location, Rect2(932, 36, 312, 54))
	location.add_child(EcoTheme.label("A praça de VerdeVale", 21, Color("f0edcf")))
	add_child(location)
	if GameState.exploration_completed:
		var replay := _menu_button("Rejogar tutorial", _replay_tutorial)
		replay.add_theme_font_size_override("font_size", 16)
		EcoTheme.place(replay, Rect2(52, 566, 330, 44))
		add_child(replay)
	play_button.grab_focus()

func _replay_tutorial() -> void:
	GameState.village_progress = {}
	GameState.save_game()
	GameState.enter_chapter(1)

func _menu_button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := EcoTheme.button(text, action, primary)
	button.custom_minimum_size.y = 54 if primary else 44
	button.add_theme_font_size_override("font_size", 26 if primary else 21)
	return button

func _text(text: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := EcoTheme.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(label, rect)
	add_child(label)
	return label

func _on_play() -> void:
	play_button.disabled = true
	GameState.enter_village()

func _help() -> void:
	_show_overlay("Seu primeiro dia na vila", "WASD ou setas: caminhar. Shift: correr.\nE: conversar e interagir com objetos próximos.\nI: abrir a mochila. Esc: pausar e retomar.\nF11 ou Alt+Enter: tela cheia e janela.\n\nConverse com Lia e teste uma passagem até o viveiro. Depois, siga para a clareira e projete uma irrigação. Os materiais só são gastos ao confirmar a construção.")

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
	panel.add_theme_stylebox_override("panel", EcoTheme.frame())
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
