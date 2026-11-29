extends SceneTree
## Capturas do Capítulo 3 (cada desafio, festa, resumo, epílogo e créditos) em
## docs/previews/capitulo3/. Precisa de renderer (NÃO funciona em --headless):
##   godot --path . --windowed --position -10000,-10000 --resolution 1280x720 \
##         --audio-driver Dummy -s res://tests/capture_storm.gd -- [960x540]
## Não grava progresso (persist_progress = false; save isolado de teste).
const Solution = preload("res://tests/storm_solution.gd")
const OUT := "res://docs/previews/capitulo3/"
var suffix := ""

func _init() -> void:
	call_deferred("run")

func shot(scene, name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	var image := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	image.save_png(ProjectSettings.globalize_path(OUT + name + suffix + ".png"))
	print("captura: ", name + suffix)

func settle(scene) -> void:
	for i in 4:
		if scene.cutscene_active(): scene.cutscene.skip()
		while not scene.dialogue.is_empty(): scene._advance_dialogue()
		await process_frame

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "960x540":
			root.size = Vector2i(960, 540)
			suffix = "-960"
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	var scene = load("res://scenes/storm.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	current_scene = scene
	await shot(scene, "00-abertura", 150)
	await settle(scene)
	scene.player_position = scene.MURAL + Vector2(0, 30)
	await shot(scene, "01-abrigo-mundo")
	scene.interaction_revision = -1
	scene.interact()
	scene.minigame.selected = StormTask.reference_route(0).duplicate()
	await shot(scene, "02-abrigo-mapa")
	scene._close_modal()
	Solution.solve_shelter(scene)
	await settle(scene)
	scene.player_position = StormTask.BARRELS.b3.position + Vector2(-20, 14)
	await shot(scene, "03-ecoponto")
	Solution.solve_ecopoint(scene)
	await settle(scene)
	scene.player_position = scene.BOARD + Vector2(0, 40)
	scene.interaction_revision = -1
	scene.interact()
	scene.minigame.pieces = Solution.DRAINAGE.duplicate()
	scene.minigame.test()
	await shot(scene, "04-drenagem", 60)
	scene.minigame.skip_animation()
	scene.minigame.install()
	await settle(scene)
	scene.player_position = StormTask.SLOPE_POINTS[1] + Vector2(0, 30)
	await shot(scene, "05-encosta")
	Solution.solve_slope(scene)
	await settle(scene)
	scene.player_position = scene.BRIDGE_POINT + Vector2(-30, 0)
	scene.interaction_revision = -1
	scene.interact()
	await shot(scene, "06-ponte-cheia", 200)
	await settle(scene)
	scene.player_position = scene.REPAIR_POINT + Vector2(-20, 0)
	scene.interaction_revision = -1
	scene.interact()
	await shot(scene, "07-ponte-reparo")
	scene.minigame.escape()
	Solution.solve_repair(scene)
	await shot(scene, "08-arco-iris", 420)
	await settle(scene)
	await shot(scene, "09-resumo-jornada")
	scene._start_ending()
	await shot(scene, "10-epilogo", 60)
	scene.ending.next()
	scene.ending.next()
	scene.ending.next()
	await shot(scene, "11-creditos", 240)
	scene.ending.skip()
	await shot(scene, "12-fim", 90)
	scene.ending.next()
	await shot(scene, "13-vila-final", 60)
	quit()
