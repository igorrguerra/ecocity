extends SceneTree

var failures := 0

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game_state := root.get_node("GameState")
	var saved: Dictionary = game_state.stars.duplicate(true)
	game_state.stars["1"] = 3 # Não grava progresso do teste no save do usuário.
	var scene = load("res://scenes/level.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(is_instance_valid(scene.modal), "abertura do tutorial aguarda clique")
	scene._start_tutorial()
	scene._click("B")
	check(scene.selected == "", "tutorial destaca A antes de outras regiões")
	scene._click("A")
	scene._click("C")
	check(scene.budget == 14 and not scene.built.has_edge("A", "C"), "planejamento mostra preço sem gastar")
	scene.verify_button.grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	Input.parse_input_event(enter)
	await process_frame
	check(scene.budget == 12 and scene.built.has_edge("A", "C"), "confirmação constrói e desconta custo")
	check(not scene._connect("A", "C") and scene.budget == 12, "não cobra ligação duplicada")
	check(not scene._connect("A", "R"), "não cria rua inexistente")
	check(scene.pending.is_empty(), "Enter confirma preço mesmo com foco no botão verificar")
	check(not "Disponível: 14" in scene.node_info.text, "construção limpa orçamento antigo no painel")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(scene.modal_kind == "pause", "Esc abre a pausa antes do tratamento de foco")
	check(not scene._connect("B", "R"), "pausa bloqueia alterações no mapa")
	Input.parse_input_event(escape)
	await process_frame
	check(not is_instance_valid(scene.modal), "Esc retoma a partida")
	scene._click("A")
	scene._click("")
	check(scene.node_info.text.begins_with("Selecione"), "cancelar limpa os dados do bairro")
	scene._verify()
	check(not scene.completed, "rede incompleta não conclui fase")
	scene._connect("C", "D")
	check(scene.event_seen and is_instance_valid(scene.modal), "evento de C após duas construções")
	scene._close_modal()
	scene._undo()
	check(scene.budget == 12 and not scene.built.has_edge("C", "D"), "desfazer devolve custo")
	scene._connect("C", "D")
	check(not is_instance_valid(scene.modal), "evento não se repete após desfazer")
	scene._connect("D", "R")
	scene._connect("B", "R")
	check(scene.budget == 4, "solução ideal custa 10")
	check(not scene._connect("B", "D") and scene.budget == 4, "orçamento impede gasto excedente")
	var a: Vector2 = scene.graph.nodes["A"]["pos"]
	var c: Vector2 = scene.graph.nodes["C"]["pos"]
	scene._remove_at((a + c) / 2)
	check(scene.budget == 6 and not scene.built.has_edge("A", "C"), "botão direito remove a rua e restitui custo")
	scene._connect("A", "C")
	scene._verify()
	check(scene.completed and is_instance_valid(scene.modal), "rede ideal abre resultado")
	var weighted: Dictionary = scene.level.duplicate(true)
	weighted["pesos_rotas"] = {"C": 2}
	check(Scoring.route_cost(scene.built, weighted) == 22, "evento dobra peso da rota C")
	check(Scoring.stars(scene.built, scene.ideal, weighted) == 3, "tutorial ideal ganha três estrelas")
	var final_budget: int = scene.budget
	check(not scene._connect("A", "B"), "resultado bloqueia nova construção")
	scene._remove("A", "C")
	check(scene.budget == final_budget and scene.built.has_edge("A", "C"), "resultado bloqueia remoção")
	game_state.stars = saved
	scene.queue_free()
	await process_frame
	print("TUTORIAL: %d falha(s)" % failures)
	quit(failures)

func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
