extends SceneTree
## Capturas do HUD e da seta de objetivo. Uso (com janela, não headless):
## godot --path . -s res://tests/capture_hud.gd -- <pasta> <sufixo> <LxA>
## Também roda no código antigo (sem seta) para as capturas "antes".
var out_dir := "res://docs/previews/hud"
var suffix := ""
var window_size := Vector2i(1280, 720)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.8).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.2).timeout
	root.size = window_size
	await create_timer(0.3).timeout
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var task: FirstTask = scene.task
	task.meet_lia()
	task.collect_pack("praca")
	task.collect_pack("oficina")
	scene._update_hud()
	scene.toast_time = 0
	scene.player_position = Vector2(560, 610)
	await shot("vila-coleta")
	scene.player_position = scene.PACK_POSITIONS.trilha + Vector2(-40, -30)
	scene._toast("Mochila equipada. Use I para abrir e E para recolher materiais.")
	await shot("vila-interacao")
	scene.toast_time = 0
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	task.inspect("bank")
	task.inspect("support")
	scene._update_hud()
	if scene.has_method("enter_workshop"):
		scene.player_position = Vector2(560, 560)
		await shot("vila-reparo-portao")
		scene.enter_workshop(true)
		await shot("oficina-bancada")
		scene.exit_workshop(true)
	task.repair_tools()
	scene._update_hud()
	scene.player_position = Vector2(300, 520)
	await shot("vila-seta-borda")
	scene.player_position = Vector2(760, 560)
	await shot("vila-marcador")
	scene.queue_free()
	await create_timer(0.3).timeout
	var clearing = load("res://scenes/restoration.tscn").instantiate()
	clearing.persist_progress = false
	root.add_child(clearing)
	for i in 10: clearing._process(0.1)
	clearing.cutscene.skip()
	await process_frame
	clearing.toast_time = 0
	clearing.recovery.sample(2)
	clearing._update_hud()
	clearing.player_position = Vector2(560, 540)
	await shot("clareira-seta-borda")
	var recovery: RestorationTask = clearing.recovery
	recovery.sample(0)
	recovery.sample(3)
	recovery.accuse("cano")
	recovery.close_valve()
	recovery.place_barrier(0)
	recovery.place_barrier(1)
	recovery.collect("bobina")
	clearing._sync_world()
	clearing._update_hud()
	clearing.player_position = Vector2(560, 560)
	await shot("clareira-marcador")
	clearing.queue_free()
	await create_timer(0.3).timeout
	quit()
