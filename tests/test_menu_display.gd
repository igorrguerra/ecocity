extends SceneTree
var failures := 0
func _init() -> void:
	call_deferred("run")
func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.pressed = true
	Input.parse_input_event(event)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
func escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	Input.parse_input_event(event)
func run() -> void:
	node_added.connect(func(node: Node) -> void:
		if node.has_method("_receive_backpack"): node.persist_progress = false)
	var gs := root.get_node("GameState")
	var old := {"e": gs.exploration_completed, "v": gs.village_progress.duplicate(true)}
	# "Continuar" não grava o save; Novo jogo nunca é clicado aqui.
	gs.exploration_completed = false
	gs.village_progress = {"task": {}}
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	root.grab_focus()
	await create_timer(0.5).timeout
	click(Vector2(640, 400))
	await create_timer(0.9).timeout
	check(menu.screen == menu.Screen.MENU, "clique na tela de título abre o menu")
	click(menu.help_button.get_global_rect().get_center())
	await process_frame
	check(is_instance_valid(menu.overlay), "clique em Como jogar abre ajuda")
	escape()
	await process_frame
	check(not is_instance_valid(menu.overlay), "Esc retorna da ajuda ao menu")
	click(menu.chapters_button.get_global_rect().get_center())
	await process_frame
	check(is_instance_valid(menu.overlay), "clique em Capítulos abre os cartões")
	escape()
	await process_frame
	click(menu.continue_button.get_global_rect().get_center())
	await process_frame
	check(root.get_node("GameState").transitioning, "Continuar inicia transição e bloqueia entrada duplicada")
	await create_timer(0.85).timeout
	check(not root.get_node("GameState").transitioning, "transição termina e libera os controles")
	check(current_scene != menu and current_scene.has_method("interact"), "Continuar abre a vila sem sobreposição do menu")
	current_scene.persist_progress = false
	current_scene.queue_free()
	await process_frame
	gs.exploration_completed = old.e
	gs.village_progress = old.v
	print("MENU GRÁFICO: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
