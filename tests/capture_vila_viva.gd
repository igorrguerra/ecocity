extends SceneTree
## Capturas da vila viva: praça, entradas das casas, ponte e painel do rio, área sul e a
## vila em 0%, 50% e 100% de saúde (com pássaros). Roda também no código antigo (antes).
## Uso (fora da tela, sem som, save isolado; nunca headless):
## ECOCITY_TEST_MODE=1 godot --path . --windowed --position -10000,-10000 --resolution 1280x720 --audio-driver Dummy -s res://tests/capture_vila_viva.gd -- --out=docs/previews/vila-viva --prefix=depois
var out_dir := "res://docs/previews/vila-viva"
var prefix := "depois"
const HALF_STORY := ["ponte_sem_cortes", "madeira_reaproveitada", "primeiro_ipe", "fonte_encontrada", "vazamento_contido", "clareira_limpa"]

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="): out_dir = argument.trim_prefix("--out=")
		if argument.begins_with("--prefix="): prefix = argument.trim_prefix("--prefix=")
	call_deferred("run")

func shot(name: String, wait := 0.5) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("%s-%s.png" % [name, prefix])
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

## A câmera segue o jogador (centro = jogador - (0, 100)).
func look(scene, center: Vector2, player: Vector2 = Vector2.INF) -> void:
	scene.player_position = player if player != Vector2.INF else center + Vector2(0, 100)
	scene.facing = Vector2.DOWN

func health(scene, ids: Array) -> void:
	state().health_done = ids.duplicate()
	if scene.world.has_method("set_health"):
		scene.world.set_health(state().health_percent())

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	state().show_village_intro = false
	state().health_done = []
	await create_timer(0.3).timeout
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.hud.visible = false
	# Etapa de planejar: o painel do rio aparece com o marcador.
	scene.task.meet_lia()
	look(scene, Vector2(900, 470), Vector2(880, 530))
	await shot("painel")
	look(scene, Vector2(300, 470), Vector2(300, 560))
	await shot("praca")
	look(scene, Vector2(220, 330), Vector2(200, 430))
	await shot("entrada-casa-praca")
	look(scene, Vector2(720, 330), Vector2(730, 420))
	await shot("entrada-oficina")
	look(scene, Vector2(220, 820), Vector2(320, 900))
	await shot("entrada-associacao")
	look(scene, Vector2(1320, 420), Vector2(1250, 540))
	await shot("entrada-viveiro")
	scene.world.bridge_built = true
	scene.world.queue_redraw()
	look(scene, Vector2(1030, 520), Vector2(1040, 548))
	await shot("ponte")
	look(scene, Vector2(640, 860), Vector2(640, 870))
	await shot("area-sul")
	# Saúde: 0%, ~50% e 100%, com pássaros e borboletas (só existem no código novo).
	scene.world.planted = true
	scene.world.queue_redraw()
	var life = scene.world.get("wildlife")
	for level in [["saude-0", []], ["saude-50", HALF_STORY], ["saude-100", VillageHealth.ACHIEVEMENTS.keys()]]:
		health(scene, level[1])
		look(scene, Vector2(400, 380), Vector2(560, 600))
		if life != null:
			life.spawn_flock(Vector2(150, 300), 1)
		await shot(level[0], 1.6)
	look(scene, Vector2(1240, 640), Vector2(1250, 760))
	await shot("saude-100-viveiro", 1.0)
	health(scene, [])
	quit()

## Autoload pelo caminho (scripts -s não enxergam o nome global na compilação).
func state() -> Node:
	return root.get_node("GameState")
