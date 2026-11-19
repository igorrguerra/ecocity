extends SceneTree
## Capturas da Oficina comunitária. Uso (com janela, não headless):
## godot --path . -s res://tests/capture_workshop.gd -- <pasta> <sufixo> <LxA>
## Sem a API do interior (master antiga) só grava a frente da oficina.
var out_dir := "res://docs/previews/oficina"
var suffix := ""
var window_size := Vector2i(1280, 720)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String, wait := 0.3) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

func settle(scene, frames := 4) -> void:
	for i in frames:
		scene._process(0.016)
		await process_frame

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
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	task.inspect("bank")
	scene._update_hud()
	scene._rebuild_props()
	scene.moved = true
	scene.toast_time = 0
	# Frente da oficina com o marcador "Inspecionar" do apoio antigo (caso da captura do usuário).
	scene.player_position = Vector2(700, 540)
	scene.facing = Vector2.UP
	await settle(scene)
	await shot("frente-inspecionar")
	if scene.get("interior") == null:
		scene.queue_free()
		quit()
		return
	task.inspect("support")
	scene._update_hud()
	scene._rebuild_props()
	scene.player_position = scene.WORKSHOP_DOOR + Vector2(0, 10)
	await settle(scene)
	await shot("frente-portao")
	scene.enter_workshop(true)
	scene.toast_time = 0
	scene.player_position = scene.interior.room_point(Vector2(150, 170))
	scene.facing = Vector2(1, -1)
	await settle(scene)
	await shot("interior-antes")
	scene.player_position = scene.interior.bench_point() + Vector2(0, 14)
	scene.interact()
	for i in 34:
		scene._process(0.05)
		await process_frame
	await shot("interior-reparando", 0.0)
	for i in 40:
		scene._process(0.05)
		await process_frame
	scene.toast_time = 0
	scene.player_position = scene.interior.room_point(Vector2(176, 150))
	scene.facing = Vector2.UP
	await settle(scene)
	await shot("interior-depois", 0.5)
	scene.player_position = scene.interior.room_point(Vector2(200, 246))
	scene.facing = Vector2.DOWN
	await settle(scene)
	await shot("interior-porta")
	scene.exit_workshop(true)
	scene.toast_time = 0
	await settle(scene)
	await shot("frente-saida")
	scene.queue_free()
	await create_timer(0.2).timeout
	quit()
