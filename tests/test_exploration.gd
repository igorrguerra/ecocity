extends SceneTree
var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var task := FirstTask.new()
	check(not task.collect_pack("praca"), "materiais exigem mochila")
	check(not task.apply_route([0, 1]), "não constrói antes de receber a missão")
	check(task.meet_lia() and task.has_backpack, "Lia entrega equipamento")
	check(not task.meet_lia(), "não recebe mochila duplicada")
	for id in FirstTask.PACKS:
		check(task.collect_pack(id), "coleta: " + id)
	check(not task.collect_pack("praca") and task.planks == 12, "coleta não duplica recursos")
	check(task.inspect("bank") and task.inspect("support"), "inspeções liberam reparo")
	check(task.repair_tools() and task.planks == 10, "oficina consome duas tábuas")
	check(not task.evaluate([]).ok, "caminho desconectado não passa")
	check(not task.evaluate([2, 3]).ok, "atalho que corta árvores não passa")
	check(not task.evaluate([4, 5, 6]).ok, "trechos de baixa resistência reprovam o carrinho")
	check(not task.evaluate([0, 0, 1]).ok, "trechos duplicados são rejeitados")
	check(not task.evaluate([-1]).ok, "índice inválido é rejeitado")
	check(task.evaluate([0, 1]).ok and task.planks == 10, "testar não gasta tábuas")
	check(task.apply_route([0, 1]) and task.planks == 1, "construir gasta exatamente nove tábuas")
	check(not task.apply_route([0, 1]) and task.planks == 1, "não constrói duas vezes")
	check(not task.plant(), "plantio exige kit")
	check(task.claim_seed_kit() and task.has_seed_kit, "viveiro libera kit de mudas")
	check(task.plant() and task.stage == FirstTask.Stage.COMPLETE, "primeiro plantio conclui tarefa")
	check(not task.plant(), "plantio não duplica conclusão")
	var recovered := FirstTask.new()
	recovered.restore(task.snapshot())
	check(recovered.stage == FirstTask.Stage.COMPLETE and recovered.planks == 1 and recovered.bridge_built, "checkpoint recupera missão completa e materiais corretos")
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	check(not scene.backpack_button.visible, "mochila oculta antes da entrega")
	scene._inventory()
	check(not is_instance_valid(scene.modal), "inventário indisponível sem mochila")
	check(scene.world.can_stand(scene.player_position), "posição inicial é caminhável")
	check(not scene.world.can_stand(Vector2(1040, 544)), "rio bloqueia passagem antes de construir")
	check(not scene.world.can_stand(Vector2(220, 240)), "casas possuem colisão")
	check(not scene.world.can_stand(Vector2(-10, 100)), "bordas impedem sair do mapa")
	var reachable := flood(scene)
	for target in [Vector2(540, 560), Vector2(310, 450), Vector2(744, 650), Vector2(600, 830), VillageWorld.BOARD_POSITION + Vector2(0, 30)]:
		check(near_reachable(reachable, target), "destino acessível antes da ponte: " + str(target))
	scene.player_position = Vector2(540, 560)
	scene.interact()
	check(scene.dialogue.size() == 3 and not scene.task.has_backpack, "diálogo aguarda avanço do jogador")
	check(scene.dialogue_speaker.text.begins_with("Carlos") and scene.dialogue_portrait.texture == CharacterArt.portrait("carlos", "worried"), "apresentação usa Carlos preocupado")
	scene._advance_dialogue()
	check(scene.dialogue_speaker.text.begins_with("Lia") and scene.dialogue_portrait.texture == CharacterArt.portrait("lia", "worried"), "diálogo troca para Lia preocupada")
	scene._advance_dialogue()
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("lia", "happy"), "entrega da mochila mostra Lia feliz")
	scene._advance_dialogue()
	check(scene.handoff_active and not scene.task.has_backpack, "entrega anima antes de equipar")
	scene.interact()
	check(scene.dialogue.is_empty(), "entrega bloqueia interação duplicada")
	scene._tick_handoff(2.3)
	check(scene.task.has_backpack and scene.handoff_active, "mochila equipa durante o gesto final")
	scene._tick_handoff(0.6)
	check(scene.task.has_backpack and scene.backpack_button.visible, "fim do diálogo entrega e libera mochila")
	scene._inventory()
	check(scene.modal_kind == "inventory", "inventário liberado após a entrega")
	scene._close_modal()
	await dialogue_card(scene)
	await pause_menu_checks(scene)
	await modal_focus_checks(scene)
	scene.interact()
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("lia", "thinking"), "dica de coleta mostra Lia pensativa")
	scene._advance_dialogue()
	for id in FirstTask.PACKS:
		scene.player_position = scene.PACK_POSITIONS[id]
		scene.interact()
		scene.field_action.advance(3)
	inspection_checks(scene)
	check(scene.task.inspected.has("bank") and scene.task.inspected.has("support") and scene.task.stage == FirstTask.Stage.REPAIR, "etapas de inspeção concluídas")
	# Reparo dentro da oficina: entra pelo portão, usa a bancada e sai pelo capacho.
	scene.player_position = scene.WORKSHOP_DOOR + Vector2(0, 8)
	check(scene.nearest_interaction().get("id") == "workshop_door", "portão da oficina oferece entrada")
	scene.enter_workshop(true)
	scene.player_position = scene.interior.bench_point() + Vector2(0, 14)
	scene.interact()
	scene.field_action.advance(3)
	scene.exit_workshop(true)
	check(scene.task.repaired_tools and not scene.inside_workshop, "ferramentas recuperadas na bancada da oficina")
	check(scene.task.planks == 10 and scene.task.stage == FirstTask.Stage.PLAN, "coleta por proximidade avança missão")
	scene.player_position = VillageWorld.BOARD_POSITION + Vector2(0, 30)
	scene.interact()
	check(is_instance_valid(scene.planner), "painel abre desafio")
	var planner: RoutePlanner = scene.planner
	check(planner.advisor_portrait.texture == CharacterArt.portrait("carlos", "thinking"), "planejamento usa Carlos pensativo")
	planner._toggle(2)
	planner._toggle(3)
	planner._test()
	check(not planner.approved and not planner.testing, "simulação rejeita desmatamento")
	check(planner.advisor_portrait.texture == CharacterArt.portrait("carlos", "worried"), "projeto reprovado mostra Carlos preocupado")
	planner._reset()
	planner._toggle(0)
	planner._toggle(1)
	planner._test()
	check(planner.testing and scene.task.planks == 10, "teste anima carrinho sem gastar")
	for i in 200:
		planner._process(0.05)
	check(planner.approved and not planner.apply_button.disabled, "carrinho termina teste e libera construção")
	check(planner.advisor_portrait.texture == CharacterArt.portrait("carlos", "happy"), "teste aprovado mostra Carlos feliz")
	planner._apply()
	check(scene.task.bridge_built and not is_instance_valid(scene.planner), "aplicar projeto abre passagem no mundo")
	check(scene.world.can_stand(Vector2(1040, 544)), "ponte construída permite cruzar rio")
	var east_reachable := flood(scene)
	check(near_reachable(east_reachable, Vector2(1256, 476)) and near_reachable(east_reachable, Vector2(1352, 708)), "viveiro e canteiro são acessíveis pela ponte")
	scene.player_position = Vector2(1256, 520)
	scene.interact()
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	check(scene.task.has_seed_kit, "interação com viveiro entrega segundo item")
	var game_state := root.get_node("GameState")
	var old_completed: bool = game_state.exploration_completed
	await planting_minigame_checks(scene)
	check(scene.task.stage == FirstTask.Stage.COMPLETE and scene.world.planted, "plantio muda cenário e conclui missão")
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("carlos", "happy"), "conclusão comemora com Carlos")
	scene._advance_dialogue()
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("lia", "happy"), "fecho retorna à Lia")
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	check(scene.modal_kind == "complete" and scene.modal_column.get_child_count() > 0, "conclusão usa a moldura de madeira")
	scene._close_modal()
	scene._pause()
	check(scene.modal_kind == "pause" and scene.pause_menu.restart_button == null and scene.pause_menu.menu_button != null, "pausa após concluir não oferece recomeçar")
	scene._close_modal()
	game_state.exploration_completed = old_completed
	scene.queue_free()
	await process_frame
	await planner_animation_checks()
	print("EXPLORAÇÃO: %d falha(s)" % failures)
	quit(failures)

## Maquete do painel do rio: teste animado com o jogador colocando as tábuas.
func planner_animation_checks() -> void:
	var task := FirstTask.new()
	task.meet_lia()
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	task.inspect("bank")
	task.inspect("support")
	task.repair_tools()
	var planner := RoutePlanner.new()
	planner.task = task
	root.add_child(planner)
	for i in 3:
		await process_frame
	check(planner.backdrop_draws == 1 and RoutePlanner.ground_texture != null, "fundo da maquete é pintado uma vez, com terreno em textura")
	check(Vector2(RoutePlanner.ground_texture.get_size()) == RoutePlanner.MAP.size / RoutePlanner.GROUND_SCALE, "terreno em meia resolução (pixel art 2×)")
	for tree in RoutePlanner.DECOR_TREES:
		var canopy: Vector2 = tree[0] + Vector2(0, -29) * tree[1]
		var clear := RoutePlanner.MAP.has_point(tree[0])
		for edge in FirstTask.ROUTES:
			var nearest := Geometry2D.get_closest_point_to_segment(canopy, RoutePlanner.POINTS[edge.a], RoutePlanner.POINTS[edge.b])
			clear = clear and canopy.distance_to(nearest) > 39.0 * tree[1] + RoutePlanner.DECK_HALF
		check(clear, "árvore decorativa em %s não encosta nos trechos" % tree[0])
	for index in RoutePlanner.CUT_TREES:
		var edge: Dictionary = FirstTask.ROUTES[index]
		var base: Vector2 = RoutePlanner.CUT_TREES[index]
		check(int(edge.trees) > 0 and Geometry2D.get_closest_point_to_segment(base, RoutePlanner.POINTS[edge.a], RoutePlanner.POINTS[edge.b]).distance_to(base) < 12.0, "árvore marcada com X fica no trecho %d, que corta árvore" % index)
	check(RoutePlanner.over_water((RoutePlanner.POINTS.T + RoutePlanner.POINTS.V) * 0.5 + Vector2(-33, 0)) and not RoutePlanner.over_water(RoutePlanner.POINTS.S), "rio da maquete separa a partida do viveiro")
	# Hover destaca o trecho sob o mouse.
	var motion := InputEventMouseMotion.new()
	motion.position = (RoutePlanner.POINTS.S + RoutePlanner.POINTS.N) * 0.5
	planner._gui_input(motion)
	check(planner.hovered == 0 and planner.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "passar o mouse destaca o trecho")
	# Caminho aprovado: tábuas colocadas em ordem, trecho por trecho.
	planner._toggle(0)
	planner._toggle(1)
	check(planner.deck_range(0) == Vector2(0, 1) and planner.deck_range(2) == Vector2.ZERO, "trechos escolhidos viram passarela")
	planner._test()
	check(planner.testing and planner.phase == "build" and planner.deck_range(0) == Vector2.ZERO, "teste começa com a passarela vazia e o jogador na partida")
	var redraws_before := planner.backdrop_draws
	var decks_before := planner.decks_draws
	for i in 12:
		planner._process(0.03)
		await process_frame
	check(planner.backdrop_draws == redraws_before, "animação não redesenha o fundo por quadro")
	check(planner.decks_draws > decks_before, "tábuas aparecem à medida que o jogador avança")
	var cart_waited := true
	var guard := 0
	while planner.testing and guard < 2000:
		if planner.phase == "build" and planner.current == 1:
			cart_waited = cart_waited and planner.cart_position.distance_to(RoutePlanner.POINTS.N) < 20.0
		planner._process(0.02)
		guard += 1
	var expected := [[0, 0], [0, 1], [0, 2], [0, 3], [1, 0], [1, 1], [1, 2], [1, 3], [1, 4]]
	check(planner.placed_log == expected, "jogador coloca as 9 tábuas em ordem nos trechos escolhidos")
	check(cart_waited, "carrinho só atravessa o trecho depois de montado")
	check(guard * 0.02 < 8.0, "teste completo em menos de 8 s no ritmo normal (%.1f s)" % (guard * 0.02))
	check(planner.approved and not planner.apply_button.disabled and planner.status.text == RoutePlanner.SUCCESS_TEXT, "caminho aprovado chega ao viveiro e libera a construção")
	check(planner.advisor_portrait.texture == CharacterArt.portrait("carlos", "happy") and task.planks == 10, "aprovação mantém Carlos feliz e não gasta tábuas")
	check(planner.cart_position.distance_to(RoutePlanner.POINTS.V) < 40.0 and planner.phase == "party", "carrinho chega ao viveiro com festa")
	for i in 100:
		planner._process(0.05)
	check(planner.phase == "done" and planner.particles.is_empty(), "festa termina e a animação para")
	# Pular dá o mesmo resultado.
	planner._toggle(1)
	planner._toggle(1)
	planner._test()
	planner._process(0.3)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	planner._input(esc)
	check(not planner.finished and not planner.testing and planner.approved and planner.status.text == RoutePlanner.SUCCESS_TEXT, "Esc durante o teste pula a animação com o mesmo resultado")
	check(planner.deck_range(0) == Vector2(0, 1) and planner.deck_range(1) == Vector2(0, 1), "pular mostra a passarela completa")
	# Resistência insuficiente: o trecho fraco cede.
	var weak_message: String = task.evaluate([4, 5, 6]).message
	planner._reset()
	for index in [4, 5, 6]:
		planner._toggle(index)
	planner._test()
	check(planner.testing and planner.weak_index == 4, "teste com trechos fracos anima até o primeiro trecho fraco")
	guard = 0
	var saw_crack := false
	var untouched_hidden := planner.deck_range(5) == Vector2.ZERO and planner.deck_range(6) == Vector2.ZERO
	while planner.testing and guard < 2000:
		planner._process(0.02)
		saw_crack = saw_crack or planner.phase == "crack"
		if planner.testing:
			untouched_hidden = untouched_hidden and planner.deck_range(5) == Vector2.ZERO and planner.deck_range(6) == Vector2.ZERO
		guard += 1
	check(saw_crack and planner.failed_index == 4 and planner.phase == "broken", "tábua range e cede no trecho fraco correto (S–B)")
	check(planner.placed_log == [[4, 0], [4, 1]], "jogador não monta trechos depois do ponto que cedeu")
	check(untouched_hidden, "durante o teste, B–C e C–V (fora do caminho testado) ficam sem tábuas, inclusive enquanto S–B cede")
	check(planner.cart_position.distance_to((RoutePlanner.POINTS.S + RoutePlanner.POINTS.B) * 0.5) < 1.0, "carrinho para em cima da tábua que cedeu")
	check(not planner.approved and planner.apply_button.disabled and planner.status.text == weak_message, "reprovação usa exatamente a mensagem de FirstTask")
	check(planner.advisor_portrait.texture == CharacterArt.portrait("carlos", "worried"), "falha mostra Carlos preocupado")
	var full_state := [planner.failed_index, planner.status.text, planner.approved, planner.cart_position]
	planner._toggle(6)
	planner._toggle(6)
	planner._test()
	planner._process(0.4)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(700, 200)
	planner._gui_input(click)
	check([planner.failed_index, planner.status.text, planner.approved, planner.cart_position] == full_state and planner.selected.size() == 3, "clique pula a falha e mostra o mesmo trecho fraco")
	# Trecho fraco fora do caminho mais barato também é encontrado.
	planner._reset()
	for index in [0, 1, 4]:
		planner._toggle(index)
	planner._test()
	planner._skip_test()
	check(planner.failed_index == 4 and planner.status.text == task.evaluate([0, 1, 4]).message, "trecho fraco fora do caminho principal é o que cede")
	# Trecho fraco que o carrinho nem alcança: reprova na hora, como antes.
	planner._reset()
	for index in [0, 1, 5]:
		planner._toggle(index)
	planner._test()
	check(not planner.testing and planner.phase == "" and planner.status.text == task.evaluate([0, 1, 5]).message, "trecho fraco inalcançável reprova sem animação")
	planner._reset()
	planner._toggle(2)
	planner._toggle(3)
	planner._test()
	check(not planner.testing and not planner.approved and planner.status.text == task.evaluate([2, 3]).message, "atalho pela mata reprova na hora, sem animação")
	check(FirstTask.ROUTES.size() == 7 and task.evaluate([0, 1]).ok and int(task.evaluate([0, 1]).cost) == 9, "regras do desafio continuam as mesmas")
	planner._toggle_speed()
	check(planner.test_speed == 2.0 and planner.speed_button.text.ends_with("rápido"), "ritmo do teste é ajustável")
	var second := RoutePlanner.new()
	second.task = task
	root.add_child(second)
	await process_frame
	check(second.backdrop_draws == 1 and RoutePlanner.ground() == RoutePlanner.ground_texture, "segunda abertura reaproveita o terreno em cache")
	second.queue_free()
	planner.queue_free()
	await process_frame

func flood(scene: Node2D) -> Dictionary:
	var first := Vector2(400, 592)
	var queue: Array[Vector2] = [first]
	var seen := {first: true}
	var head := 0
	while head < queue.size():
		var current: Vector2 = queue[head]
		head += 1
		for delta in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			var next: Vector2 = current + delta
			if not seen.has(next) and scene.can_stand(next):
				seen[next] = true
				queue.append(next)
	return seen

## Etapa INSPECT: os dois pontos ficam junto às ruínas desenhadas da ponte antiga,
## longe do painel e um do outro, e são inspecionados a pé, da margem oeste.
func inspection_checks(scene) -> void:
	check(scene.task.stage == FirstTask.Stage.INSPECT, "coleta leva à inspeção dos apoios")
	var points := {}
	for option in scene._interaction_candidates():
		if option.id in ["bank", "support"]:
			points[option.id] = option.position
	check(points.get("bank") == VillageWorld.HEAD_INSPECT_POINT and points.get("support") == VillageWorld.SUPPORT_INSPECT_POINT, "candidatos usam os pontos das ruínas")
	var head: Vector2 = points.bank
	var support: Vector2 = points.support
	check(head.distance_to(VillageWorld.HEAD_PILLAR_FOOT) <= 60 and rect_distance(VillageWorld.HEAD_LEDGE, head) <= 60, "cabeceira a até 60 px do pilar e da mureta quebrados")
	check(rect_distance(VillageWorld.OLD_SUPPORT, support) <= 60, "apoio a até 60 px do pilar antigo no rio")
	check(scene.world.river_shape.contains(VillageWorld.OLD_SUPPORT.get_center()), "apoio antigo fica dentro do rio")
	check(head.distance_to(scene.BOARD_POSITION) >= 60 and support.distance_to(scene.BOARD_POSITION) >= 60, "inspeções não encostam no painel da passagem")
	check(head.distance_to(support) >= 60, "cabeceira e apoio não disputam a mesma área")
	var reachable := flood(scene)
	for id in ["support", "bank"]:
		var target: Vector2 = points[id]
		# Célula alcançável a pé (malha de 16 px) mais próxima do ponto.
		var stand := Vector2.INF
		for cell: Vector2 in reachable:
			if cell.distance_to(target) < stand.distance_to(target):
				stand = cell
		check(stand.distance_to(target) <= 60, "%s alcançável a pé a %.0f px" % [id, stand.distance_to(target)])
		scene.player_position = stand
		check(scene.nearest_interaction().get("id") == id, "da margem, a interação mais próxima é %s" % id)
		check(scene.world.can_stand(stand) and not scene.world.river_shape.contains(stand), "%s é inspecionado de terra firme" % id)
		scene.interact()
		var toward: Vector2 = target - stand
		var expected := Vector2(signf(toward.x), 0) if absf(toward.x) >= absf(toward.y) * 0.5 else Vector2(0, signf(toward.y))
		check(scene.facing == expected, "jogador olha para %s ao inspecionar" % id)
		scene.field_action.advance(3)
		check(scene.task.inspected.has(id), "inspeção de %s registrada" % id)
		check(scene.toast_label.text.contains("resistência 3"), "inspeção de %s registra a resistência 3" % id)
		check(scene.world.can_stand(scene.player_position), "depois de inspecionar %s, o jogador segue em terra" % id)

func rect_distance(rect: Rect2, point: Vector2) -> float:
	return point.distance_to(Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y)))

func near_reachable(seen: Dictionary, point: Vector2) -> bool:
	for key in seen:
		if key.distance_to(point) < 25:
			return true
	return false

func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)

## Card de diálogo: máquina de escrever, aperto duplo, contador e fechamento.
func dialogue_card(scene) -> void:
	var closed := [0]
	scene._begin_dialogue([
		CharacterArt.page("Primeira fala de teste, longa o bastante para a máquina de escrever.", "carlos", "happy"),
		CharacterArt.page("Segunda fala.", "lia", "thinking"),
	], func() -> void: closed[0] += 1)
	await process_frame
	check(scene.dialogue_typing() and scene.dialogue_text.visible_characters < scene.dialogue_text.text.length(), "texto começa a ser digitado aos poucos")
	check(scene.dialogue_speaker.text == "Carlos" and scene.dialogue_role.text == "prefeito de VerdeVale", "plaquinha separa nome e cargo")
	check(scene.dialogue_counter.visible and scene.dialogue_counter.text == "1/2", "contador mostra página 1/2")
	check(scene.dialogue_hint.text == "Continuar" and scene.dialogue_hint.modulate.a == 0.0, "indicador de continuar oculto durante a digitação")
	await create_timer(0.3).timeout
	var partial: int = scene.dialogue_text.visible_characters
	check(partial > 0 and partial < scene.dialogue_text.text.length(), "digitação revela caracteres com o tempo")
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	scene._input(key)
	check(not scene.dialogue_typing() and scene.dialogue_text.visible_characters == -1 and scene.dialogue_index == 0, "apertar E completa o texto sem avançar")
	check(scene.dialogue_hint.modulate.a == 1.0, "indicador aparece com o texto completo")
	scene._input(key)
	check(scene.dialogue_index == 1 and scene.dialogue_speaker.text == "Lia", "segundo aperto avança para a próxima página")
	check(scene.dialogue_counter.text == "2/2" and scene.dialogue_hint.text == "Fechar", "última página mostra 2/2 e Fechar")
	check((scene.dialogue_tag.get_theme_stylebox("panel") as StyleBoxFlat).bg_color == CharacterArt.profile("lia").accent, "plaquinha usa a cor da personagem")
	await create_timer(0.6).timeout
	check(not scene.dialogue_typing(), "digitação termina sozinha")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var panel: Control = scene.dialogue_panel
	scene._on_dialogue_card_input(click)
	check(scene.dialogue.is_empty() and closed[0] == 1, "clique no card fecha e chama o callback uma vez")
	check(is_instance_valid(panel) and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "card sai com animação sem bloquear o mouse")
	await create_timer(0.4).timeout
	check(not is_instance_valid(panel), "card é liberado após a animação de saída")
	scene._begin_dialogue(["Fala única."])
	await process_frame
	check(not scene.dialogue_counter.visible, "fala única não mostra contador")
	scene._advance_dialogue()
	check(scene.dialogue.is_empty(), "_advance_dialogue avança imediatamente mesmo digitando")

func press(scene, keycode: Key, shift := false) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	key.shift_pressed = shift
	scene._input(key)

## Menu de pausa: Esc abre e fecha, abas, confirmação de saída e Continuar.
func pause_menu_checks(scene) -> void:
	press(scene, KEY_ESCAPE)
	check(scene.modal_kind == "pause" and is_instance_valid(scene.pause_menu), "Esc abre o menu de pausa")
	var menu: PauseMenu = scene.pause_menu
	check(menu.tabs.size() == 3 and menu.tabs[0].text == "Jogo" and menu.tabs[1].text == "Controles" and menu.tabs[2].text == "Opções", "pausa tem abas Jogo, Controles e Opções")
	check(menu.continue_button != null and menu.restart_button != null and menu.menu_button != null, "aba Jogo oferece continuar, recomeçar e menu antes de concluir")
	check(menu.find_children("*", "Label", true, false).any(func(l): return l.text == scene.objective_label.text), "aba Jogo mostra o objetivo atual")
	press(scene, KEY_E)
	check(menu.current == 1 and menu.pages[1].visible and not menu.pages[0].visible, "E vai para a aba Controles")
	check(menu.pages[1].find_children("*", "Label", true, false).any(func(l): return l.text == "F11"), "Controles lista F11 em tampa de tecla")
	press(scene, KEY_TAB)
	check(menu.current == 2 and menu.fullscreen_button != null, "Tab vai para Opções com tela cheia")
	press(scene, KEY_RIGHT)
	check(menu.current == 0, "abas dão a volta")
	press(scene, KEY_Q)
	check(menu.current == 2, "Q volta uma aba")
	press(scene, KEY_TAB, true)
	press(scene, KEY_LEFT)
	check(menu.current == 0 and menu.tabs[0].button_pressed and not menu.tabs[2].button_pressed, "Shift+Tab e seta voltam para Jogo")
	menu.menu_button.pressed.emit()
	check(menu.confirming and menu.confirm_box.visible and not menu.actions_box.visible, "Voltar ao menu pede confirmação")
	press(scene, KEY_ESCAPE)
	check(not menu.confirming and is_instance_valid(scene.modal) and scene.modal_kind == "pause", "Esc cancela a confirmação sem fechar a pausa")
	press(scene, KEY_ESCAPE)
	check(not is_instance_valid(scene.modal) and scene.modal_kind == "" and scene.pause_menu == null, "Esc fecha a pausa")
	await create_timer(0.3).timeout
	check(not is_instance_valid(menu), "moldura é liberada após a animação de saída")
	scene._pause()
	scene.pause_menu.continue_button.pressed.emit()
	check(not is_instance_valid(scene.modal) and scene.modal_kind == "", "Continuar fecha e despausa")
	var before: Vector2 = scene.player_position
	scene._process(0.016)
	check(scene.dialogue.is_empty() and not is_instance_valid(scene.modal) and scene.player_position == before, "jogo volta ao estado normal após continuar")
	# Componente isolado: Enter ativa o botão focado e a confirmação chama o menu.
	var calls := {"continue": 0, "menu": 0}
	var solo := PauseMenu.new()
	root.add_child(solo)
	solo.setup({"chapter": "Teste", "objective": "Objetivo", "progress": [], "can_restart": false,
		"on_continue": func() -> void: calls.continue += 1, "on_menu": func() -> void: calls.menu += 1})
	await process_frame
	check(solo.restart_button == null, "recomeçar some quando não está disponível")
	solo.continue_button.grab_focus()
	solo.handle_key(make_key(KEY_ENTER))
	check(calls.continue == 1, "Enter ativa o botão focado")
	solo.request_menu()
	check(calls.menu == 0, "pedir para sair não sai sem confirmar")
	solo.confirm_yes.pressed.emit()
	check(calls.menu == 1, "confirmar chama a volta ao menu")
	solo.queue_free()
	await process_frame

func make_key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key

## Modais da exploração prendem o foco: setas e foco forçado não alcançam o HUD.
func modal_focus_checks(scene) -> void:
	scene._pause()
	await process_frame
	var window: Control = scene.modal
	var escaped := false
	for keycode in [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP, KEY_UP, KEY_UP, KEY_UP]:
		Input.parse_input_event(make_key(keycode))
		await process_frame
		await process_frame
		var owner := root.get_viewport().gui_get_focus_owner()
		escaped = escaped or owner == null or not window.is_ancestor_of(owner)
	check(not escaped, "setas na pausa não focam nada fora da janela")
	scene.backpack_button.grab_focus()
	await process_frame
	await process_frame
	var owner := root.get_viewport().gui_get_focus_owner()
	check(owner != null and window.is_ancestor_of(owner), "foco forçado no HUD volta para a pausa")
	press(scene, KEY_TAB)
	owner = root.get_viewport().gui_get_focus_owner()
	check(scene.pause_menu.current == 1 and owner != null and window.is_ancestor_of(owner), "Tab na pausa troca de aba sem sair da janela")
	scene._close_modal()
	await create_timer(0.3).timeout
	scene._open_journal()
	await process_frame
	var only: Control = EcoTheme.focusables(scene.modal)[0]
	press(scene, KEY_TAB)
	check(only.has_focus(), "Tab no diário fica no único botão")
	press(scene, KEY_TAB, true)
	check(only.has_focus(), "Shift+Tab no diário fica no único botão")
	scene._close_modal()
	await create_timer(0.3).timeout

## Missão 1: um E no canteiro abre o minijogo de plantio (cavar, plantar, aguar).
## Cada passo salva tutorial_plot; Esc fecha guardando o passo; o fim aplica o plantio.
func planting_minigame_checks(scene) -> void:
	var plot: Node2D = scene.plot_layer
	check(plot != null and plot.z_index > scene.world.z_index, "canteiro do tutorial desenhado por cima do chão (sem a cruz antiga)")
	scene.player_position = Vector2(1352, 708)
	check(scene.nearest_interaction().get("label", "") == "Plantar ipê", "canteiro oferece Plantar ipê")
	scene.interact()
	var game: PlantingMinigame = scene.planting
	check(scene.modal_kind == "planting" and game != null and game.step == PlantingMinigame.Step.DIG and game.plan.size() == 3, "um E abre o minijogo no passo de cavar")
	check(scene.field_action.holding and scene.field_action.kind == "plant" and scene.player_position.y < 708, "personagem ajoelha parado junto ao canteiro, sem barra de progresso")
	await process_frame
	check(is_instance_valid(game.action_button) and game.action_button.has_focus(), "foco no botão de ação dentro da janela")
	game.advance(0.05)
	for i in 3:
		game.press()
		game.release()
	check(scene.tutorial_plot == 0 and game.depth > 0.5 and game.depth < 1.0, "três pazadas ainda não chegam à marca")
	game.press()
	game.advance(0.3)
	game.release()
	check(scene.tutorial_plot == 1 and is_equal_approx(game.depth, 1.0), "segurar também cava até a marca e prepara o canteiro")
	game.press()
	game.release()
	check(is_equal_approx(game.depth, 1.0) and game.feedback.begins_with("Já está"), "cavar além da marca só devolve a terra (sem falhar)")
	game.advance(PlantingMinigame.BEAT + 0.05)
	check(game.step == PlantingMinigame.Step.PLANT, "cova pronta passa para plantar")
	game.escape()
	check(scene.planting == null and scene.modal == null and not scene.field_action.active and scene.tutorial_plot == 1, "Esc fecha o minijogo guardando a cova")
	check(scene.toast_label.text.begins_with("Plantio pausado"), "aviso de plantio pausado")
	scene.player_position = Vector2(1352, 708)
	scene.interact()
	game = scene.planting
	check(game.step == PlantingMinigame.Step.PLANT and game.plan.size() == 2, "ao voltar, o minijogo abre direto em plantar")
	game.seed_x = 0.9
	game.press()
	check(game.drop < 0.0 and game.feedback.begins_with("Quase"), "muda longe da cova não cai e só pede para esperar")
	game.seed_x = 0.0
	game.press()
	game.advance(PlantingMinigame.DROP_TIME + 0.01)
	check(game.drop >= PlantingMinigame.DROP_TIME and scene.tutorial_plot == 1, "muda solta entra na cova")
	game.press()
	game.press()
	check(scene.tutorial_plot == 2, "apertar a terra planta a muda")
	game.advance(PlantingMinigame.BEAT + 0.05)
	check(game.step == PlantingMinigame.Step.WATER and game.water_left == -1, "passa para aguar; regador ilimitado na Missão 1")
	game.press()
	for i in 60:
		game.advance(0.05)
	check(game.moisture > PlantingMinigame.WET_MAX and game.step == PlantingMinigame.Step.WATER, "segurar demais encharca e a água escorre")
	game.release()
	check(scene.task.stage == FirstTask.Stage.PLANT, "soltar fora da faixa não conclui na hora")
	for i in 40:
		game.advance(0.05)
	check(game.step == PlantingMinigame.Step.DONE, "a água escorre até a faixa verde e o passo conclui")
	check(scene.task.stage == FirstTask.Stage.PLANT, "o resultado só é aplicado ao fechar")
	game.press()
	check(scene.planting == null and not scene.field_action.active and scene.task.stage == FirstTask.Stage.COMPLETE, "concluir aplica o plantio numa interação só")
	var gs := root.get_node("GameState")
	check(gs.health_done.has("primeiro_ipe"), "Saúde de VerdeVale: primeiro ipê plantado")
