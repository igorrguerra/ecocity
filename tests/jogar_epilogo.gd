extends SceneTree
## Abre a vila jogável já no fim do jogo (Cap. 3 concluído, moradores ajudados, Vila
## 100%), com o jogador na praça perto do Tiago, para conferir as atividades do
## epílogo: Seu Bento pescando no píer, Dona Cida com a cesta e o Tiago com o Lata.
## Usa o save isolado de teste (TestStorage): o save do jogador não é lido nem alterado.
## Uso: godot --path . -s res://tests/jogar_epilogo.gd   (opcional: -- --quit-after=5)
const Solution = preload("res://tests/storm_solution.gd")
var quit_after := 0.0

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--quit-after="): quit_after = float(argument.trim_prefix("--quit-after="))
	call_deferred("run")

func run() -> void:
	var gs := root.get_node("GameState")
	gs.show_village_intro = false
	gs._apply_save({"exploration_completed": true, "restoration_completed": true, "storm_completed": true})
	gs.health_done = VillageHealth.ACHIEVEMENTS.keys()
	gs.villager_progress = {
		"tiago": {"accepted": true, "done": true, "cans": ["lata_oficina", "lata_associacao", "lata_viveiro"]},
		"cida": {"done": true},
		"bento": {"done": true},
		"carlos": {"met": true},
	}
	gs.storm_progress = finished_storm().snapshot()
	gs.current_level = 3
	var scene = load("res://scenes/storm.tscn").instantiate()
	scene.persist_progress = true
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	for i in 6:
		if scene.cutscene_active():
			scene.cutscene.skip()
		while not scene.dialogue.is_empty():
			scene._advance_dialogue()
		await process_frame
	# Na praça, entre o Tiago e a Associação; a Dona Cida fica ao sul e o Seu Bento no
	# píer, a leste (atravessando a praça até o rio).
	scene.player_position = Vector2(300, 690)
	scene.facing = Vector2.LEFT
	if quit_after > 0.0:
		await create_timer(quit_after).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("user://jogar_epilogo.png"))
		quit()

## Capítulo 3 resolvido pela API (como em tests/test_storm.gd), até COMPLETE.
func finished_storm() -> StormTask:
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
	task.finish()
	return task
