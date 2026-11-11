extends SceneTree
func _init() -> void: call_deferred("run")
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-action-" + name + ".png")
func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	scene.set_process(false)
	scene.task.meet_lia()
	scene.player_position = Vector2(310, 450)
	scene.interact()
	scene._process(0.55)
	await shot("pickup")
	scene.field_action.cancel()
	scene._process(0)
	scene._open_map()
	await shot("map")
	scene.queue_free()
	await process_frame
	scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	scene.set_process(false)
	scene.recovery.begin()
	for id in RestorationTask.DEBRIS: scene.recovery.collect(id)
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	scene._process(1)
	await shot("cistern-repair")
	scene.field_action.advance(3)
	scene.recovery.install(preload("res://tests/campaign_solution.gd").IRRIGATION)
	scene.world.irrigated = true
	scene._update_hud()
	scene.player_position = RestorationWorld.GARDENS[0] + Vector2(0, 54)
	scene.interact()
	scene._process(0.85)
	await shot("dig")
	scene.field_action.advance(3)
	scene.interact()
	await shot("seeds")
	scene._select_seed(0, RestorationTask.SPECIES[0])
	scene._process(0.8)
	await shot("plant")
	scene.field_action.advance(3)
	scene.interact()
	scene._process(0.8)
	await shot("water")
	scene.queue_free()
	await process_frame
	quit()
