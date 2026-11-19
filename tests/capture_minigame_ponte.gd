extends SceneTree
## Capturas do minigame do painel do rio (maquete + teste animado). Uso (janela fora da tela):
## godot --path . --windowed --position -10000,-10000 --resolution 1280x720 \
##   -s res://tests/capture_minigame_ponte.gd -- <pasta> <sufixo> <LxA>
## Também roda no código antigo (sem a animação com o jogador) para as capturas "antes".
var out_dir := "res://docs/previews/minigame-ponte"
var suffix := ""
var window_size := Vector2i(1280, 720)
var planner: Control

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String) -> void:
	planner.queue_redraw()
	for child in planner.get_children():
		if child is CanvasItem: child.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir)
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

## Avança a animação em passos fixos até a condição valer (ou o limite de passos).
func advance_until(condition: Callable, limit := 1500) -> void:
	for i in limit:
		if condition.call():
			return
		planner._process(0.01)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.2).timeout
	root.size = window_size
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.3).timeout
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.task.meet_lia()
	for id in FirstTask.PACKS:
		scene.task.collect_pack(id)
	scene.task.inspect("bank")
	scene.task.inspect("support")
	scene.task.repair_tools()
	scene.player_position = Vector2(900, 576)
	scene._update_hud()
	scene.toast_time = 0
	scene._open_planner()
	await create_timer(0.6).timeout
	planner = scene.planner
	planner.set_process(false)
	var animated := "phase" in planner
	await shot("01-vazio")
	if animated:
		var motion := InputEventMouseMotion.new()
		motion.position = (planner.POINTS.S + planner.POINTS.T) * 0.5
		planner._gui_input(motion)
		await shot("02-hover-atalho")
		motion.position = Vector2(140, 200)
		planner._gui_input(motion)
	planner._toggle(0)
	planner._toggle(1)
	await shot("03-trechos-escolhidos")
	planner._test()
	if animated:
		var e := func() -> Dictionary: return planner.anim_edges[planner.current]
		advance_until(func() -> bool: return planner.placed_log.size() == 1 and planner.sub == "place" and planner.sub_t > planner.PLACE_TIME * 0.45)
		await shot("04-jogador-coloca-tabua-1")
		advance_until(func() -> bool: return planner.placed_log.size() == 3 and planner.sub == "place" and planner.sub_t > planner.PLACE_TIME * 0.86)
		await shot("05-jogador-martela-tabua-4")
		advance_until(func() -> bool: return planner.phase == "cart" and planner.current == 0 and planner.cart_position.distance_to(e.call().from) > 120.0)
		await shot("06-carrinho-atravessa")
		advance_until(func() -> bool: return planner.placed_log.size() == 7 and planner.sub == "place" and planner.sub_t > planner.PLACE_TIME * 0.5)
		await shot("07-jogador-monta-ponte-sobre-rio")
		advance_until(func() -> bool: return planner.phase == "party" and planner.party_t > 0.25)
		await shot("08-aprovado-festa")
		advance_until(func() -> bool: return planner.phase == "done")
		await shot("09-aprovado")
	else:
		for i in 20: planner._process(0.05)
		await shot("04-testando")
		for i in 200: planner._process(0.05)
		await shot("09-aprovado")
	planner._reset()
	for index in [4, 5, 6]:
		planner._toggle(index)
	planner._test()
	if animated:
		advance_until(func() -> bool: return planner.phase == "cart")
		advance_until(func() -> bool: return planner.phase == "crack" and planner.crack_t > planner.CRACK_TIME * 0.45)
		await shot("10-falha-tabua-cede")
		advance_until(func() -> bool: return not planner.testing and planner.particles.is_empty())
	await shot("11-falha-resistencia")
	planner._reset()
	planner._toggle(2)
	planner._toggle(3)
	planner._test()
	await shot("12-atalho-corta-arvores")
	scene.queue_free()
	await process_frame
	quit()
