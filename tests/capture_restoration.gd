extends SceneTree
const SOLUTION = preload("res://tests/campaign_solution.gd").IRRIGATION
func _init() -> void: call_deferred("run")
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-phase2-" + name + ".png")
func run() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	for i in 30: scene._process(0.1)
	await shot("arrival")
	scene.cutscene.skip()
	await shot("investigation")
	for index in preload("res://tests/campaign_solution.gd").SAMPLES: scene.recovery.sample(index)
	scene.recovery.accuse("cano")
	scene.recovery.close_valve()
	scene.recovery.place_barrier(0)
	scene.recovery.place_barrier(1)
	scene._sync_world()
	for id in scene.DEBRIS_POSITIONS:
		scene.player_position = scene.DEBRIS_POSITIONS[id]
		scene.interact()
		scene.field_action.advance(3)
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	scene.field_action.advance(3)
	scene.interact()
	for cell in SOLUTION: scene.planner._toggle_cell(cell)
	await shot("design")
	scene.planner._test()
	scene.planner._process(1.4)
	await shot("water")
	scene.planner._process(6)
	scene.planner._apply()
	for i in range(4):
		scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
		scene.interact()
		scene.field_action.advance(3)
		scene.interact()
		scene._select_seed(i, RestorationTask.SPECIES[i])
		scene.field_action.advance(3)
		if scene.recovery.water == 0: scene.recovery.refill()
		scene.interact()
		scene.field_action.advance(3)
	scene.player_position = Vector2(1710, 1250)
	scene.moved = true
	scene.toast_time = 0
	await create_timer(1.0).timeout
	await shot("restored")
	var gs := root.get_node("GameState")
	var old: bool = gs.restoration_completed
	scene.player_position = Vector2(540, 560)
	scene.interact()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	await shot("complete")
	gs.restoration_completed = old
	scene.queue_free()
	await create_timer(1.0).timeout
	quit()
