extends SceneTree
var failures := 0
const SOLUTION = preload("res://tests/campaign_solution.gd").IRRIGATION
func _init() -> void: call_deferred("run")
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
func run() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	root.grab_focus()
	await process_frame
	scene.cutscene.skip()
	for index in preload("res://tests/campaign_solution.gd").SAMPLES: scene.recovery.sample(index)
	scene.recovery.accuse("cano")
	scene.recovery.close_valve()
	scene.recovery.place_barrier(0)
	scene.recovery.place_barrier(1)
	for id in RestorationTask.DEBRIS: scene.recovery.collect(id)
	scene.recovery.repair_cistern()
	scene._update_hud()
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	await create_timer(0.5).timeout
	click(IrrigationPlanner.ORIGIN + Vector2(2, 1) * IrrigationPlanner.TILE + Vector2.ONE * 30)
	await process_frame
	click(IrrigationPlanner.ORIGIN + Vector2(1, 4) * IrrigationPlanner.TILE + Vector2.ONE * 30)
	await process_frame
	check(scene.planner.selected.is_empty(), "cliques em raízes e solo contaminado não constroem")
	for cell in SOLUTION:
		click(IrrigationPlanner.ORIGIN + Vector2(cell) * IrrigationPlanner.TILE + Vector2.ONE * 30)
		await process_frame
	check(scene.planner.selected.size() == SOLUTION.size(), "cliques reais montam a rede")
	click(scene.planner.test_button.get_global_rect().get_center())
	await process_frame
	check(scene.planner.testing and scene.recovery.hose == 29, "teste real inicia água sem gastar")
	await create_timer(4.5).timeout
	check(scene.planner.approved and not scene.planner.apply_button.disabled, "simulação libera instalação")
	click(scene.planner.apply_button.get_global_rect().get_center())
	await process_frame
	check(not is_instance_valid(scene.planner) and scene.world.irrigated and scene.recovery.hose == 1, "clique instala rede no mundo")
	scene.queue_free()
	await process_frame
	print("FASE 2 GRÁFICA: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
