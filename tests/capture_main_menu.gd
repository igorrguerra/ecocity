extends SceneTree
## Capturas das janelas do menu principal e da aba Opções da pausa. Uso (com janela):
## godot --path . -s res://tests/capture_main_menu.gd -- <pasta> <sufixo> <LxA>
var out_dir := "res://docs/previews/menu-principal"
var suffix := ""
var window_size := Vector2i(1280, 720)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.35).timeout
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
	# Volume só em memória (sem salvar) para o slider aparecer preenchido.
	var audio := root.get_node("AudioManager")
	var old_volume: float = audio.music_volume
	audio.music_volume = 0.65
	var old := {"e": gs.exploration_completed, "v": gs.village_progress.duplicate(true), "r": gs.restoration_progress.duplicate(true)}
	# Progresso fictício só na memória, para mostrar Continuar e a confirmação.
	gs.village_progress = {"task": {}}
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._open_menu()
	await create_timer(0.8).timeout
	for entry in [["opcoes", "_options"], ["capitulos", "_chapters"], ["comecar-do-zero", "_new_game"], ["como-jogar", "_help"], ["creditos", "_credits"], ["historia", "_story"]]:
		menu.call(entry[1])
		await shot(entry[0])
		menu._close_overlay()
		await create_timer(0.25).timeout
	menu.queue_free()
	gs.exploration_completed = old.e
	gs.village_progress = old.v
	gs.restoration_progress = old.r
	await create_timer(0.3).timeout
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.toast_time = 0
	scene._pause()
	scene.pause_menu.select_tab(2)
	await shot("pausa-opcoes")
	scene._close_modal()
	scene.queue_free()
	await create_timer(0.3).timeout
	audio.music_volume = old_volume
	quit()
