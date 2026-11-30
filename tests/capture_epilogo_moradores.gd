extends SceneTree
const Solution = preload("res://tests/storm_solution.gd")
## Capturas dos moradores depois do fim do jogo (Cap. 3 concluído): Seu Bento pescando,
## Dona Cida com a cesta de verduras, Tiago brincando com o cachorro de lata e o Carlos.
## Uso (fora da tela, sem som, save isolado; nunca headless):
## ECOCITY_TEST_MODE=1 godot --path . --windowed --position -10000,-10000 --resolution 1280x720 --audio-driver Dummy -s res://tests/capture_epilogo_moradores.gd -- --out=docs/previews/epilogo-moradores --prefix=depois
var out_dir := "res://docs/previews/epilogo-moradores"
var prefix := "depois"
var frames := 0

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="): out_dir = argument.trim_prefix("--out=")
		if argument.begins_with("--prefix="): prefix = argument.trim_prefix("--prefix=")
		if argument.begins_with("--frames="): frames = int(argument.trim_prefix("--frames="))
	call_deferred("run")

func shot(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("%s-%s.png" % [name, prefix])
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	var gs := state()
	gs.show_village_intro = false
	gs._apply_save({"exploration_completed": true, "restoration_completed": true, "storm_completed": true})
	gs.health_done = VillageHealth.ACHIEVEMENTS.keys()
	for id in ["tiago", "cida", "bento"]:
		gs.villager_progress[id] = {"done": true, "accepted": true}
	gs.storm_progress = finished_storm().snapshot()
	await create_timer(0.3).timeout
	var scene = load("res://scenes/storm.tscn").instantiate()
	scene.persist_progress = true  # restaura o Cap. 3 concluído; o save de teste é isolado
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
	scene.hud.visible = false
	var people: Dictionary = scene.villagers.present()
	# O jogador fica longe, para os moradores não se virarem para ele.
	for id in ["bento", "cida", "tiago", "carlos"]:
		var spot: Vector2 = people[id].position
		scene.player_position = spot + Vector2(-150, 140)
		scene.facing = Vector2.UP
		await shot(id)
		await shot(id + "-b", 0.45)
		# --frames=N: sequência para montar GIFs da animação (Seu Bento e Tiago).
		for i in frames:
			await shot("%s-quadro-%02d" % [id, i], 0.1)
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

func state() -> Node:
	return root.get_node("GameState")
