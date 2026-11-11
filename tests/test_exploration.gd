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
	for target in [Vector2(540, 560), Vector2(310, 450), Vector2(744, 650), Vector2(600, 830), Vector2(900, 576)]:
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
	scene.interact()
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("lia", "thinking"), "dica de coleta mostra Lia pensativa")
	scene._advance_dialogue()
	for id in FirstTask.PACKS:
		scene.player_position = scene.PACK_POSITIONS[id]
		scene.interact()
		scene.field_action.advance(3)
	check(scene.task.inspect("bank") and scene.task.inspect("support") and scene.task.repair_tools(), "etapas de inspeção e reparo concluídas")
	check(scene.task.planks == 10 and scene.task.stage == FirstTask.Stage.PLAN, "coleta por proximidade avança missão")
	scene.player_position = Vector2(900, 576)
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
	for i in 120:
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
	scene.player_position = Vector2(1352, 708)
	for i in range(3):
		scene.interact()
		scene.field_action.advance(3)
	check(scene.task.stage == FirstTask.Stage.COMPLETE and scene.world.planted, "plantio muda cenário e conclui missão")
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("carlos", "happy"), "conclusão comemora com Carlos")
	scene._advance_dialogue()
	check(scene.dialogue_portrait.texture == CharacterArt.portrait("lia", "happy"), "fecho retorna à Lia")
	game_state.exploration_completed = old_completed
	scene.queue_free()
	await process_frame
	print("EXPLORAÇÃO: %d falha(s)" % failures)
	quit(failures)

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
