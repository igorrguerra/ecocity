extends SceneTree
func _init() -> void: call_deferred("run")
func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	scene.set_process(false)
	scene.player_position = Vector2(540, 560)
	scene.interact()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	for i in range(180):
		scene._process(1.0 / 60.0)
		await process_frame
		await RenderingServer.frame_post_draw
		if i in [30, 60, 105, 150, 179]:
			root.get_texture().get_image().save_png("/tmp/ecocity-handoff-%d.png" % i)
	scene.queue_free()
	await process_frame
	quit()
