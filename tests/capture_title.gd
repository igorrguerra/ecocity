extends SceneTree
## Capturas da tela de título. Rode com a janela fora da área visível:
## godot --path . --windowed --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_title.gd -- <pasta> <sufixo> <LxA>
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
	var old := {"e": gs.exploration_completed, "v": gs.village_progress.duplicate(true), "r": gs.restoration_progress.duplicate(true)}
	for entry in [["sem-save", false, {}], ["com-save", true, {"task": {}}]]:
		gs.exploration_completed = entry[1]
		gs.village_progress = entry[2]
		gs.restoration_progress = {}
		var menu = load("res://scenes/main_menu.tscn").instantiate()
		root.add_child(menu)
		await create_timer(1.2).timeout
		if entry[0] == "sem-save":
			await shot("titulo-inicial")
		menu._open_menu()
		await create_timer(1.0).timeout
		await shot("titulo-menu-" + entry[0])
		menu.queue_free()
		await create_timer(0.3).timeout
	gs.exploration_completed = old.e
	gs.village_progress = old.v
	gs.restoration_progress = old.r
	quit()
