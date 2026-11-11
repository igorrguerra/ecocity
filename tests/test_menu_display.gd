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
	var old_completed: bool = gs.exploration_completed
	gs.exploration_completed = false
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	root.grab_focus()
	await create_timer(0.5).timeout
	click(menu.help_button.get_global_rect().get_center())
	await process_frame
	check(is_instance_valid(menu.overlay), "clique em Como jogar abre ajuda")
	escape()
	await process_frame
	check(not is_instance_valid(menu.overlay), "Esc retorna da ajuda ao menu")
	click(menu.story_button.get_global_rect().get_center())
	await process_frame
	check(is_instance_valid(menu.overlay), "clique em história abre a narrativa")
	escape()
	await process_frame
	click(menu.play_button.get_global_rect().get_center())
	await process_frame
	check(root.get_node("GameState").transitioning, "Jogar inicia transição e bloqueia entrada duplicada")
	await create_timer(0.85).timeout
	check(not root.get_node("GameState").transitioning, "transição termina e libera os controles")
	check(current_scene != menu and current_scene.has_method("interact"), "Jogar abre diretamente a vila sem sobreposição do menu")
	current_scene.persist_progress = false
	current_scene.queue_free()
	await process_frame
	gs.exploration_completed = old_completed
	print("MENU GRÁFICO: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
