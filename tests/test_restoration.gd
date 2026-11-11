extends SceneTree
var failures := 0
const SOLUTION := [Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0)]
func _init() -> void:
	call_deferred("run")
func run() -> void:
	var task := RestorationTask.new()
	check(not task.collect("lata") and not task.plant(0), "fase 2 exige orientação antes de coletar e água antes de plantar")
	task.begin()
	for id in RestorationTask.DEBRIS:
		check(task.collect(id), "resíduo recolhido: " + id)
	check(task.hose == 10 and not task.collect("lata"), "resíduos não duplicam mangueira")
	check(not task.evaluate([]).ok, "rede vazia não irriga")
	check(not task.evaluate([Vector2i(2, 1)]).ok, "raízes protegidas reprovam projeto")
	check(not task.evaluate([Vector2i(-1, 0)]).ok and not task.evaluate(["errado"]).ok, "coordenadas inválidas rejeitadas")
	check(not task.evaluate(SOLUTION + [SOLUTION[0]]).ok, "peças duplicadas rejeitadas")
	check(not task.evaluate(SOLUTION.slice(0, 7)).ok, "precisa irrigar os três destinos")
	check(task.evaluate(SOLUTION).ok and task.hose == 10, "teste não gasta mangueira")
	check(not task.evaluate(SOLUTION + [Vector2i(1, 0)]).ok, "peças desconectadas reprovam projeto")
	check(not task.evaluate(SOLUTION + [Vector2i(1, 2), Vector2i(1, 1)]).ok, "rede acima do orçamento rejeitada")
	check(task.install(SOLUTION) and task.hose == 1, "rede instalada usa nove dos dez trechos")
	check(not task.install(SOLUTION) and task.hose == 1, "não instala duas vezes")
	check(task.plant(0) and not task.plant(0), "não planta duas vezes no mesmo canteiro")
	var resumed := RestorationTask.new()
	resumed.restore(task.snapshot())
	check(resumed.hose == 1 and resumed.planted == [0] and resumed.stage == RestorationTask.Stage.PLANT, "checkpoint recupera rede, itens e plantio")
	var corrupt := RestorationTask.new()
	corrupt.restore({"started": true, "cleared": ["inventado", null], "installed": [[999, 0], [0, "erro"]], "planted": [999], "completed": true})
	check(corrupt.stage == RestorationTask.Stage.CLEAN and corrupt.hose == 0, "save adulterado não libera progresso")
	task.plant(1)
	task.plant(2)
	check(task.finish() and not task.finish(), "conclusão exige os três canteiros e só ocorre uma vez")
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	check(scene.task.has_backpack and scene.task.has_seed_kit, "segunda fase preserva equipamentos da primeira")
	var reachable := flood(scene)
	var targets: Array = [Vector2(540, 560), RestorationWorld.CISTERN + Vector2(0, 65)]
	targets.append_array(scene.DEBRIS_POSITIONS.values())
	for garden in RestorationWorld.GARDENS:
		targets.append(garden + Vector2(0, 65))
	for target in targets:
		check(near(reachable, target), "objetivo acessível na clareira: " + str(target))
	check(not scene.world.can_stand(RestorationWorld.POND.get_center()), "lago impede atravessar água")
	check(not scene.world.can_stand(RestorationWorld.SHED.get_center()), "abrigo tem colisão")
	scene.player_position = Vector2(540, 560)
	scene.interact()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	check(scene.recovery.stage == RestorationTask.Stage.CLEAN, "Lia explica a segunda missão")
	for id in scene.DEBRIS_POSITIONS:
		scene.player_position = scene.DEBRIS_POSITIONS[id]
		scene.interact()
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	check(scene.planner is IrrigationPlanner, "cisterna abre planejador de irrigação")
	for cell in SOLUTION: scene.planner._toggle_cell(cell)
	scene.planner._test()
	check(scene.recovery.hose == 10 and scene.planner.testing, "água simulada antes de gastar materiais")
	for i in range(45): scene.planner._process(0.1)
	check(scene.planner.approved, "água alcança os três canteiros na simulação")
	scene.planner._apply()
	check(scene.world.irrigated and scene.recovery.hose == 1, "instalação muda o mundo")
	for i in range(3):
		scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
		scene.interact()
		check(scene.planting_index == i, "plantio anima canteiro " + str(i))
		scene._process(1.3)
	check(scene.world.recovered.size() == 3 and scene.recovery.stage == RestorationTask.Stage.REPORT, "plantio aparece no cenário e libera retorno à Lia")
	var gs := root.get_node("GameState")
	var old_completed: bool = gs.restoration_completed
	scene.player_position = Vector2(540, 560)
	scene.interact()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	check(scene.recovery.stage == RestorationTask.Stage.COMPLETE and scene.modal_kind == "complete", "segunda missão termina com diálogo e resultado")
	gs.restoration_completed = old_completed
	scene._close_modal()
	scene._process(0.016)
	var redraws: int = scene.visual_redraws
	for i in range(600): scene._process(0.016)
	check(scene.visual_redraws == redraws, "600 quadros parado não redesenham o personagem")
	scene.queue_free()
	await process_frame
	print("FASE 2: %d falha(s)" % failures)
	quit(failures)
func flood(scene: Node) -> Dictionary:
	var start := Vector2i(11, 14)
	var queue: Array[Vector2i] = [start]
	var found := {start: true}
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = current + direction
			if not found.has(next) and scene.can_stand(Vector2(next) * 40):
				found[next] = true
				queue.append(next)
	return found
func near(points: Dictionary, target: Vector2) -> bool:
	for point in points:
		if (Vector2(point) * 40).distance_to(target) < 65: return true
	return false
func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
