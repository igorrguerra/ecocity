extends SceneTree
## Abre o Capítulo 3 no último checkpoint (ponte consertada, moradores ajudados) e
## começa a cutscene final: a chuva passa, o arco-íris surge e VerdeVale faz a festa
## na praça; depois vêm o resumo da jornada, o epílogo, os créditos e a vila livre.
## As falas avançam com E/Enter/clique, como no jogo. Usa o save isolado de teste
## (TestStorage): o save do jogador não é lido nem alterado.
## Uso: godot --path . -s res://tests/jogar_final.gd
const Solution = preload("res://tests/storm_solution.gd")

func _init() -> void:
	call_deferred("run")

func finale_task() -> StormTask:
	var task := StormTask.new()
	task.begin()
	for edges in Solution.routes(): task.submit_route(edges)
	for trip in Solution.ECOPOINT:
		for id in trip: task.load_barrel(id)
		task.unload()
	task.install_drainage(Solution.DRAINAGE)
	for i in 4:
		task.dig(i)
		task.plant(i, Solution.SLOPE[i])
	task.see_bridge()
	for i in StormTask.NAILS: task.hammer(true)
	return task

func run() -> void:
	var gs := root.get_node("GameState")
	gs.show_village_intro = false
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	gs.health_done = VillageHealth.ACHIEVEMENTS.keys()
	gs.villager_progress = {
		"tiago": {"accepted": true, "done": true, "cans": ["lata_oficina", "lata_associacao", "lata_viveiro"]},
		"cida": {"done": true},
		"bento": {"done": true},
		"carlos": {"met": true},
	}
	gs.storm_progress = finale_task().snapshot()
	gs.current_level = 3
	var scene = load("res://scenes/storm.tscn").instantiate()
	scene.persist_progress = true
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	# Some com o aviso do checkpoint e começa o final.
	for i in 4:
		if scene.cutscene_active(): scene.cutscene.skip()
		while not scene.dialogue.is_empty(): scene._advance_dialogue()
		await process_frame
	await create_timer(0.8).timeout
	scene._start_finale()
