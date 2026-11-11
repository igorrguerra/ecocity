extends SceneTree
const SOLUTION := [Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0)]
func _init() -> void: call_deferred("run")
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-phase2-" + name + ".png")
func run() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await shot("arrival")
	scene.player_position = Vector2(540, 560)
	scene.interact()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	for id in scene.DEBRIS_POSITIONS:
		scene.player_position = scene.DEBRIS_POSITIONS[id]
		scene.interact()
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	for cell in SOLUTION: scene.planner._toggle_cell(cell)
	await shot("design")
	scene.planner._test()
	scene.planner._process(1.4)
	await shot("water")
	scene.planner._process(3)
	scene.planner._apply()
	for i in range(3):
		scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
		scene.interact()
		scene._process(1.3)
	scene.player_position = Vector2(1210, 710)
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
