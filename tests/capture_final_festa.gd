extends SceneTree
## Capturas do encerramento do Cap. 3 em tempo real: a chuva passa, o arco-íris surge,
## a festa na praça com todos juntos (Lia, Carlos, Tiago, Dona Cida, Seu Bento e o
## jogador) e cada fala da festa; depois o resumo da jornada, o epílogo, o FIM e a vila
## em exploração livre (moradores nas atividades do fim). Save de teste isolado.
## Uso: ECOCITY_TEST_MODE=1 godot --path . --windowed --resolution 1280x720 --audio-driver Dummy -s res://tests/capture_final_festa.gd -- --out=docs/previews/final-festa
const Solution = preload("res://tests/storm_solution.gd")
var out_dir := "res://docs/previews/final-festa"
var count := 0
var scene

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="): out_dir = argument.trim_prefix("--out=")
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("%02d-%s.png" % [count, label])
	count += 1
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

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
	root.mode = Window.MODE_WINDOWED
	var gs := root.get_node("GameState")
	gs.show_village_intro = false
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	gs.health_done = VillageHealth.ACHIEVEMENTS.keys()
	gs.villager_progress = {"tiago": {"accepted": true, "done": true}, "cida": {"done": true}, "bento": {"done": true}, "carlos": {"met": true}}
	gs.storm_progress = finale_task().snapshot()
	scene = load("res://scenes/storm.tscn").instantiate()
	scene.persist_progress = true
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	# Some com o que estiver aberto ao carregar (intro do checkpoint).
	for i in 4:
		if scene.cutscene_active(): scene.cutscene.skip()
		while not scene.dialogue.is_empty(): scene._advance_dialogue()
		await process_frame
	scene._start_finale()
	# Cutscene em tempo real: uma captura por fala e algumas no caminho.
	var clock := 0.0
	var page_clock := 0.0
	var last_shot := -10.0
	var page := 0
	while scene.cutscene_active() or not scene.dialogue.is_empty():
		await create_timer(0.25).timeout
		clock += 0.25
		if not scene.dialogue.is_empty():
			page_clock += 0.25
			if page_clock >= 2.5:
				var who: String = str(scene.dialogue[0].get("character", "fala")) if scene.dialogue[0] is Dictionary else "fala"
				await shot("fala-%02d-%s" % [page, who])
				page += 1
				page_clock = 0.0
				scene._advance_dialogue()
		elif clock - last_shot >= 1.5:
			last_shot = clock
			await shot("cena-%04.1fs" % clock)
		if clock > 120.0:
			break
	await create_timer(1.0).timeout
	await shot("resumo-da-jornada")
	scene._start_ending()
	await create_timer(2.0).timeout
	await shot("epilogo")
	scene.ending.skip()
	await create_timer(1.5).timeout
	await shot("fim")
	scene.ending.skip()
	await create_timer(1.0).timeout
	await shot("exploracao-livre-praca")
	quit()
