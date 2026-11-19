extends SceneTree
## Capturas da janela Capítulos. Rode com a janela fora da área visível:
## godot --path . --windowed --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_chapters.gd -- <pasta> <sufixo> <LxA>
var out_dir := "res://docs/previews/capitulos"
var suffix := ""
var window_size := Vector2i(1280, 720)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.6).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-10000, -10000)
	root.size = window_size
	await create_timer(0.3).timeout
	var gs := root.get_node("GameState")
	# Estados só na memória; nada é salvo.
	var old := {"e": gs.exploration_completed, "r": gs.restoration_completed, "v": gs.village_progress.duplicate(true), "p": gs.restoration_progress.duplicate(true)}
	var states := [
		["andamento-bloqueado", false, false, {"task": {"backpack": true, "collected": ["praca", "oficina"]}}],
		["concluidos", true, true, {}],
	]
	for entry in states:
		gs.exploration_completed = entry[1]
		gs.restoration_completed = entry[2]
		gs.village_progress = entry[3]
		gs.restoration_progress = {}
		var menu = load("res://scenes/main_menu.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		menu._open_menu()
		await create_timer(0.8).timeout
		menu._chapters()
		await shot("capitulos-" + entry[0])
		menu.queue_free()
		await create_timer(0.3).timeout
	gs.exploration_completed = old.e
	gs.restoration_completed = old.r
	gs.village_progress = old.v
	gs.restoration_progress = old.p
	quit()
