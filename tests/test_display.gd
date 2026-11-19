extends SceneTree
## Teste gráfico: tela cheia, atalhos, movimentação real e clique no planejador.
var failures := 0
func _init() -> void:
	call_deferred("run")
func key(code: Key, pressed: bool = true, alt: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.alt_pressed = alt
	Input.parse_input_event(event)
func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	var window_point := root.get_final_transform() * point
	event.position = window_point
	event.global_position = window_point
	event.pressed = true
	Input.parse_input_event(event)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
func run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Teste gráfico requer uma sessão com tela.")
		quit(1)
		return
	await create_timer(1.5).timeout
	check(root.mode == Window.MODE_FULLSCREEN, "jogo inicia em tela cheia")
	var gs := root.get_node("GameState")
	key(KEY_F11)
	key(KEY_F11, false)
	await create_timer(1.5).timeout
	print("Modo após F11: ", root.mode)
	check(root.mode == Window.MODE_WINDOWED, "F11 sai de tela cheia")
	key(KEY_F11)
	key(KEY_F11, false)
	await create_timer(1.5).timeout
	print("Modo após segundo F11: ", root.mode)
	check(root.mode == Window.MODE_FULLSCREEN, "F11 volta à tela cheia")
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await create_timer(1.5).timeout
	root.grab_focus()
	await create_timer(0.5).timeout
	var before: Vector2 = scene.player_position
	key(KEY_D)
	await create_timer(0.25).timeout
	key(KEY_D, false)
	print("Foco da janela: ", root.has_focus(), " posição: ", scene.player_position, " inicial: ", before)
	check(scene.player_position.x > before.x and scene.facing == Vector2.RIGHT, "tecla D movimenta e vira personagem")
	key(KEY_I)
	key(KEY_I, false)
	await process_frame
	check(not is_instance_valid(scene.modal), "I não abre mochila antes da entrega")
	scene.task.meet_lia()
	scene._update_hud()
	key(KEY_I)
	key(KEY_I, false)
	await process_frame
	check(scene.modal_kind == "inventory", "I abre mochila depois da entrega")
	before = scene.player_position
	key(KEY_D)
	await create_timer(0.15).timeout
	key(KEY_D, false)
	check(scene.player_position == before, "mochila bloqueia movimento")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE, false)
	await process_frame
	check(not is_instance_valid(scene.modal), "Esc fecha mochila")
	scene.task.meet_lia()
	for id in FirstTask.PACKS:
		scene.task.collect_pack(id)
	scene.task.inspect("bank")
	scene.task.inspect("support")
	scene.task.repair_tools()
	scene._open_planner()
	await process_frame
	print("Transformação da janela: ", root.get_final_transform())
	click(Vector2(325, 270))
	await process_frame
	click(Vector2(607, 270))
	await process_frame
	check(scene.planner.selected.has(0) and scene.planner.selected.has(1), "cliques reais selecionam os dois trechos do desvio")
	scene.planner._test()
	for i in 50:
		if scene.planner.approved: break
		await create_timer(0.2).timeout
	check(scene.planner.approved, "carrinho percorre caminho durante a simulação gráfica")
	key(KEY_F11)
	key(KEY_F11, false)
	await create_timer(1.5).timeout
	print("Modo pelo planejador: ", root.mode)
	check(root.mode == Window.MODE_WINDOWED, "atalho funciona com planejador aberto")
	key(KEY_F11)
	key(KEY_F11, false)
	await create_timer(1.5).timeout
	key(KEY_ENTER, true, true)
	key(KEY_ENTER, false, true)
	await create_timer(1.5).timeout
	check(root.mode == Window.MODE_WINDOWED and not scene.task.bridge_built, "Alt+Enter alterna janela sem construir por engano")
	scene.queue_free()
	await process_frame
	print("TELA E CONTROLES: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)
