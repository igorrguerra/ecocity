extends SceneTree
func _init() -> void:
	call_deferred("run")
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-explore-" + name + ".png")
func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await shot("village")
	scene.facing = Vector2.UP
	await shot("without-backpack")
	scene.facing = Vector2.DOWN
	scene.player_position = Vector2(540, 560)
	scene.interact()
	await shot("carlos-intro")
	scene._advance_dialogue()
	await shot("lia")
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	scene._tick_handoff(1.0)
	await shot("handoff")
	scene._tick_handoff(1.9)
	scene.facing = Vector2.UP
	await shot("with-backpack")
	scene.facing = Vector2.DOWN
	scene._inventory()
	await shot("inventory")
	scene._close_modal()
	for id in FirstTask.PACKS:
		scene.player_position = scene.PACK_POSITIONS[id]
		scene.interact()
		scene.field_action.advance(3)
	scene.task.inspect("bank")
	scene.task.inspect("support")
	scene.enter_workshop(true)
	scene.player_position = scene.interior.bench_point() + Vector2(0, 14)
	scene.interact()
	scene.field_action.advance(3)
	scene.exit_workshop(true)
	scene.player_position = Vector2(900, 576)
	scene.interact()
	scene.planner._toggle(0)
	scene.planner._toggle(1)
	await shot("planner")
	scene.planner._test()
	for i in 120:
		scene.planner._process(0.05)
	await shot("tested")
	scene.planner._apply()
	scene.player_position = Vector2(1104, 548)
	await shot("bridge")
	scene.player_position = Vector2(1256, 520)
	scene.interact()
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	var gs := root.get_node("GameState")
	var old_completed: bool = gs.exploration_completed
	scene.player_position = Vector2(1352, 708)
	for i in range(3):
		scene.interact()
		scene.field_action.advance(3)
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	scene._close_modal()
	await shot("garden")
	gs.exploration_completed = old_completed
	await create_timer(0.2).timeout
	scene.queue_free()
	await create_timer(0.2).timeout
	quit()
