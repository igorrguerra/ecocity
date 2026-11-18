extends SceneTree

var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game_state := root.get_node("GameState")
	var saved: Dictionary = game_state.stars.duplicate(true)
	var old_sound: bool = game_state.sound_enabled
	game_state._apply_save({"stars": [1, 2, 3], "sound_enabled": "inválido"})
	check(game_state.stars.is_empty() and game_state.sound_enabled, "save com estrelas em lista não causa erro")
	game_state._apply_save({"stars": {"1": 999, "2": -1, "3": "erro", "4": null, "99": 3}, "sound_enabled": false})
	check(game_state.get_stars(1) == 3 and game_state.get_stars(2) == 0 and game_state.get_stars(3) == 0 and not game_state.stars.has("99"), "save normaliza valores inválidos")
	check(not game_state.sound_enabled, "preferência de som é recuperada")
	game_state._apply_save(null)
	check(game_state.stars.is_empty(), "JSON ausente ou inválido inicia progresso vazio")
	check(not game_state.is_unlocked(0) and not game_state.is_unlocked(6), "fase fora do intervalo não é liberada")
	game_state.stars = saved
	game_state.sound_enabled = old_sound
	# Menu: só leitura do progresso em memória; nenhuma ação aqui grava o save.
	var old_progress := {"e": game_state.exploration_completed, "v": game_state.village_progress.duplicate(true), "r": game_state.restoration_progress.duplicate(true)}
	game_state.exploration_completed = false
	game_state.village_progress = {}
	game_state.restoration_progress = {}
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.screen == menu.Screen.TITLE and not menu.menu_panel.visible and menu.press_label.visible, "jogo abre na tela de título, não direto na vila")
	check(not menu.continue_button.visible and menu.play_button == menu.new_button, "sem progresso, a ação principal é Novo jogo")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	menu._input(enter)
	await create_timer(0.9).timeout
	check(menu.screen == menu.Screen.MENU and menu.menu_panel.visible and menu.play_button.has_focus(), "Enter abre o menu com foco na ação principal")
	var view := Rect2(0, 0, 1280, 720)
	var visible_items: Array = []
	for button in menu.items.get_children():
		if button.visible: visible_items.append(button)
	for i in visible_items.size():
		check(view.encloses(visible_items[i].get_global_rect()), "item dentro da tela: " + visible_items[i].text)
		if i > 0: check(not visible_items[i].get_global_rect().intersects(visible_items[i - 1].get_global_rect()), "itens não se sobrepõem: " + visible_items[i].text)
	var title_font: Font = menu.title_label.get_theme_font("font")
	var text_width: float = title_font.get_string_size(menu.title_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, menu.title_label.get_theme_font_size("font_size")).x * menu.title_label.scale.x
	var text_left: float = menu.title_label.position.x + (menu.title_label.size.x * menu.title_label.scale.x - text_width) * 0.5
	check(text_left >= 16 and menu.subtitle_label.position.y + 50 < menu.menu_panel.position.y, "logo no topo, dentro da tela e sem invadir o menu")
	check(not menu.info_card.get_global_rect().intersects(menu.menu_panel.get_global_rect()), "cartão do capítulo não cobre o menu")
	menu._help()
	await process_frame
	check(is_instance_valid(menu.overlay), "como jogar abre instruções")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(not is_instance_valid(menu.overlay) and menu.play_button.has_focus(), "Esc fecha ajuda e devolve foco")
	menu._chapters()
	await process_frame
	var cards: HBoxContainer = menu.overlay.get_meta("column").get_child(1)
	check(cards.get_child_count() == 2, "capítulos mostram dois cartões")
	check(find_button(cards.get_child(1)) == null and find_button(cards.get_child(0)) == null, "should not show launch buttons on chapter cards before chapter 1 completion")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	game_state.exploration_completed = true
	game_state.village_progress = {"task": {}}
	menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.continue_button.visible and menu.play_button == menu.continue_button, "com progresso, Continuar vem primeiro")
	menu._open_menu()
	menu._new_game()
	await process_frame
	check(is_instance_valid(menu.overlay) and not game_state.transitioning, "Novo jogo pede confirmação antes de apagar progresso")
	menu._close_overlay()
	menu._chapters()
	await process_frame
	cards = menu.overlay.get_meta("column").get_child(1)
	check(find_button(cards.get_child(1)) == null, "should not show launch button on chapter 2 card even after chapter 1 completion")
	menu._credits()
	await process_frame
	check(is_instance_valid(menu.overlay), "créditos abrem")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	game_state.exploration_completed = old_progress.e
	game_state.village_progress = old_progress.v
	game_state.restoration_progress = old_progress.r
	print("INTERFACE E SAVE: %d falha(s)" % failures)
	quit(failures)

func find_button(node: Node) -> Button:
	if node is Button: return node
	for child in node.get_children():
		var found := find_button(child)
		if found != null: return found
	return null

func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
