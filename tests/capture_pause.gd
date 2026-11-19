extends SceneTree
## Capturas do menu de pausa e dos modais. Uso (com janela, não headless):
## godot --path . -s res://tests/capture_pause.gd -- <pasta> <sufixo> <LxA>
var out_dir := "res://docs/previews/pausa"
var suffix := ""
var window_size := Vector2i(1280, 720)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.3).timeout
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
	var gs := root.get_node("GameState")
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.toast_time = 0
	scene._pause()
	await shot("pausa-jogo")
	if scene.get("pause_menu") != null:
		scene.pause_menu.select_tab(1)
		await shot("pausa-controles")
		scene.pause_menu.select_tab(2)
		await shot("pausa-opcoes")
		scene.pause_menu.select_tab(0)
		scene.pause_menu.request_menu()
		await shot("pausa-confirmar-saida")
	scene._close_modal()
	await create_timer(0.3).timeout
	scene._open_journal()
	await shot("diario")
	scene._close_modal()
	await create_timer(0.3).timeout
	var old_completed: bool = gs.exploration_completed
	scene._finish()
	await shot("conclusao-vila")
	scene._close_modal()
	gs.exploration_completed = old_completed
	scene.queue_free()
	await create_timer(0.3).timeout
	var restoration = load("res://scenes/restoration.tscn").instantiate()
	restoration.persist_progress = false
	root.add_child(restoration)
	for i in 10: restoration._process(0.1)
	restoration.cutscene.skip()
	restoration.toast_time = 0
	await process_frame
	restoration._pause()
	await shot("pausa-missao2")
	restoration._close_modal()
	await create_timer(0.3).timeout
	restoration._open_journal()
	await shot("diario-missao2")
	restoration._close_modal()
	await create_timer(0.3).timeout
	var old_restoration: bool = gs.restoration_completed
	restoration._finish()
	await shot("conclusao-missao2")
	restoration._close_modal()
	gs.restoration_completed = old_restoration
	restoration.queue_free()
	await create_timer(0.3).timeout
	quit()
