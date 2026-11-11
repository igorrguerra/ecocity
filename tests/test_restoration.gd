extends SceneTree
var failures := 0
const SOLUTION = preload("res://tests/campaign_solution.gd").IRRIGATION
func _init() -> void:
	call_deferred("run")
func run() -> void:
	var task := RestorationTask.new()
	check(not task.collect("lata") and not task.plant(0), "fase 2 exige orientação antes de coletar e água antes de plantar")
	task.begin()
	for id in RestorationTask.DEBRIS:
		check(task.collect(id), "resíduo recolhido: " + id)
	check(task.hose == 19 and not task.collect("lata"), "resíduos não duplicam mangueira")
	check(task.repair_cistern() and task.hose == 17, "filtro reparado consome duas peças")
	check(not task.repair_cistern(), "reparo não duplica benefícios")
	check(not task.evaluate([]).ok, "rede vazia não irriga")
	check(not task.evaluate([Vector2i(2, 1)]).ok, "raízes protegidas reprovam projeto")
	check(not task.evaluate([Vector2i(-1, 0)]).ok and not task.evaluate(["errado"]).ok, "coordenadas inválidas rejeitadas")
	check(not task.evaluate(SOLUTION + [SOLUTION[0]]).ok, "peças duplicadas rejeitadas")
	check(not task.evaluate(SOLUTION.slice(0, 7)).ok, "precisa irrigar os quatro destinos")
	check(task.evaluate(SOLUTION).ok and task.hose == 17, "teste não gasta mangueira")
	check(not task.evaluate(SOLUTION + [Vector2i(0, 4)]).ok, "peças desconectadas reprovam projeto")
	check(not task.evaluate(SOLUTION + [Vector2i(1, 1)]).ok, "rede acima do orçamento rejeitada")
	var pressure := RestorationTask.new()
	pressure.hose = 99
	var long_route := [Vector2i(0,1),Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(3,0),Vector2i(3,1),Vector2i(3,2),Vector2i(3,3),Vector2i(3,4),Vector2i(4,4),Vector2i(5,4),Vector2i(6,4),Vector2i(6,3),Vector2i(6,2),Vector2i(6,1),Vector2i(6,0),Vector2i(5,3),Vector2i(5,2)]
	check(not pressure.evaluate(long_route).ok and pressure.evaluate(long_route).reached.size() < 4, "distância excessiva perde pressão mesmo com peças suficientes")
	check(task.install(SOLUTION) and task.hose == 0, "rede instalada usa os dezessete trechos disponíveis")
	check(not task.install(SOLUTION) and task.hose == 0, "não instala duas vezes")
	check(not task.plant(0), "não rega canteiro sem muda")
	check(task.prepare(0) and not task.sow(0, "Ingá"), "espécie deve combinar com solo")
	check(task.sow(0, RestorationTask.SPECIES[0]), "espécie correta permite plantio")
	check(task.plant(0) and not task.plant(0), "não planta duas vezes no mesmo canteiro")
	var resumed := RestorationTask.new()
	resumed.restore(task.snapshot())
	check(resumed.hose == 0 and resumed.planted == [0] and resumed.stage == RestorationTask.Stage.PLANT, "checkpoint recupera rede, itens e plantio")
	var corrupt := RestorationTask.new()
	corrupt.restore({"version": 2, "started": true, "cleared": ["inventado", null], "installed": [[999, 0], [0, "erro"]], "planted": [999], "completed": true})
	check(corrupt.stage == RestorationTask.Stage.CLEAN and corrupt.hose == 0, "save adulterado não libera progresso")
	for i in range(1, 4):
		task.prepare(i)
		task.sow(i, RestorationTask.SPECIES[i])
		if task.water == 0:
			check(not task.plant(i), "regador vazio impede rega")
			task.refill()
		task.plant(i)
	check(task.finish() and not task.finish(), "conclusão exige os quatro canteiros e só ocorre uma vez")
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
		scene.field_action.advance(3)
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	check(scene.field_action.kind == "repair", "cisterna exige reparo físico")
	scene.field_action.advance(3)
	scene.interact()
	check(scene.planner is IrrigationPlanner, "cisterna abre planejador de irrigação")
	for cell in SOLUTION: scene.planner._toggle_cell(cell)
	scene.planner._test()
	check(scene.recovery.hose == 17 and scene.planner.testing, "água simulada antes de gastar materiais")
	for i in range(65): scene.planner._process(0.1)
	check(scene.planner.approved, "água alcança os quatro canteiros na simulação")
	scene.planner._apply()
	check(scene.world.irrigated and scene.recovery.hose == 0, "instalação muda o mundo")
	for i in range(4):
		scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
		scene.interact()
		check(scene.field_action.active and scene.field_action.kind == "dig", "preparo anima canteiro " + str(i))
		scene.field_action.advance(3)
		scene.interact()
		check(scene.modal_kind == "seeds", "plantio exige escolha de espécie")
		scene._select_seed(i, RestorationTask.SPECIES[i])
		scene.field_action.advance(3)
		if scene.recovery.water == 0:
			scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
			scene.interact()
			scene.field_action.advance(3)
		scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
		scene.interact()
		scene.field_action.advance(3)
	check(scene.world.recovered.size() == 4 and scene.recovery.stage == RestorationTask.Stage.REPORT, "quatro canteiros preparados, plantados e regados")
	var gs := root.get_node("GameState")
	var old_completed: bool = gs.restoration_completed
	scene.player_position = Vector2(540, 560)
	scene.interact()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	check(scene.recovery.stage == RestorationTask.Stage.COMPLETE and scene.modal_kind == "complete", "segunda missão termina com diálogo e resultado")
	gs.restoration_completed = old_completed
	scene._close_modal()
	scene.field_action.active = false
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
