extends SceneTree
## Capturas da coleta de amostras (Missão 2): seta para a estaca 1, estacas nos três
## estados, quadros do minijogo e placas da vila e da clareira.
## Uso (janela fora da tela, nunca headless):
## godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_amostras.gd -- <pasta> <sufixo> <LxA>
## Também roda no código antigo (sem minijogo) para as capturas "antes".
var out_dir := "res://docs/previews/amostras"
var suffix := ""
var window_size := Vector2i(1280, 720)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String, wait := 0.8) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.2).timeout
	root.size = window_size
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.3).timeout
	# Vila: placas.
	var village = load("res://scenes/exploration.tscn").instantiate()
	village.persist_progress = false
	root.add_child(village)
	await process_frame
	village.task.meet_lia()
	village._update_hud()
	village.toast_time = 0
	village.player_position = Vector2(420, 440)
	await shot("placas-vila-praca")
	village.player_position = Vector2(800, 650)
	await shot("placas-vila-trilha")
	village.player_position = Vector2(1250, 560)
	await shot("placas-vila-viveiro")
	village.queue_free()
	await create_timer(0.3).timeout
	# Clareira.
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	for i in 10: scene._process(0.1)
	scene.cutscene.skip()
	await process_frame
	scene.toast_time = 0
	await shot("seta-apos-conversa", 1.4)
	scene.player_position = Vector2(2070, 330)
	await shot("seta-estaca1")
	scene.player_position = Vector2(1900, 420)
	await shot("placa-oficina-fechada")
	# Estacas nos três estados: 2 limpa, 3 não coletada, 4 contaminada.
	scene._take_sample(1)
	scene._take_sample(3)
	scene.toast_time = 0
	scene.player_position = Vector2(2080, 650)
	await shot("estacas-estados", 1.6)
	if not "sampler" in scene:
		scene.queue_free()
		await create_timer(0.3).timeout
		quit()
		return
	# Minijogo na estaca 5 (contaminada): mergulho, tira mudando de cor e resultado.
	scene.player_position = scene._sample_point(4)
	scene.interact()
	scene.field_action.advance(3)
	var game = scene.sampler
	game.set_process(false)
	game.clock = game.SWING_PERIOD * 0.25
	game.advance(0.0)
	await shot("minijogo-1-mergulho")
	game.press()
	game.advance(0.6)
	game.press()
	game.advance(game.REACT_TIME * 0.5)
	await shot("minijogo-2-tira", 0.3)
	game.advance(game.REACT_TIME)
	await shot("minijogo-3-resultado", 0.3)
	game.press()
	scene.toast_time = 0
	scene.queue_free()
	await create_timer(0.3).timeout
	quit()
