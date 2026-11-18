extends SceneTree
var failures := 0
func _init() -> void: call_deferred("run")
func run() -> void:
	var gs := root.get_node("GameState")
	var saved := {"first": gs.exploration_completed, "second": gs.restoration_completed, "progress": gs.restoration_progress.duplicate(true), "level": gs.current_level}
	# SceneTree avisa antes de _ready: transições reais sem escrever no save do jogador.
	node_added.connect(func(node: Node) -> void:
		if node.has_method("_receive_backpack"): node.persist_progress = false)
	gs.exploration_completed = false
	gs.enter_chapter(2)
	assert(not gs.transitioning, "Should not transition to chapter 2 before completing exploration")
	gs.exploration_completed = true
	gs.restoration_progress = {}
	var village = load("res://scenes/exploration.tscn").instantiate()
	root.add_child(village)
	current_scene = village
	village._next_chapter()
	await create_timer(0.85).timeout
	check(current_scene.get_script().resource_path == "res://scripts/exploration/restoration.gd", "conclusão da vila abre a segunda fase com transição")
	check(current_scene.task.has_backpack and current_scene.task.has_seed_kit and not gs.transitioning, "fase 2 inicia equipada e com controles liberados")
	current_scene._return_to_village()
	await create_timer(0.85).timeout
	check(current_scene.get_script().resource_path == "res://scripts/exploration/exploration.gd", "retorno leva à vila")
	check(current_scene.world.bridge_built and current_scene.world.planted and current_scene.task.has_backpack, "retorno preserva ponte, árvore e mochila")
	current_scene.queue_free()
	await process_frame
	gs.exploration_completed = saved.first
	gs.restoration_completed = saved.second
	gs.restoration_progress = saved.progress
	gs.current_level = saved.level
	print("CAMPANHA: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
