extends SceneTree
## Capturas da área da ponte na etapa INSPECT da Missão 1 e depois da ponte construída.
## Uso (com janela fora da tela, não headless):
## godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_apoios.gd -- <pasta> <sufixo>
## Também roda no código antigo (pontos de inspeção antigos) para as capturas "antes".
var out_dir := "res://docs/previews/apoios"
var suffix := ""

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.6).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir)
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

## Ponto em terra, a até 60 px do alvo, de onde a interação mais próxima é `id`.
func stand_for(scene, id: String, target: Vector2) -> Vector2:
	var best := Vector2.INF
	for radius in range(18, 62, 4):
		for step in 32:
			var angle := TAU * step / 32.0
			var point := (target + Vector2(cos(angle), sin(angle)) * radius).round()
			if not scene.can_stand(point):
				continue
			scene.player_position = point
			if scene.nearest_interaction().get("id") == id and point.distance_to(target) < best.distance_to(target):
				best = point
		if best != Vector2.INF:
			return best
	return target + Vector2(0, 30)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.3).timeout
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var task: FirstTask = scene.task
	task.meet_lia()
	task.has_backpack = true
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	scene._sync_pack_visibility()
	scene._update_hud()
	scene.toast_time = 0
	var points := {}
	for option in scene._interaction_candidates():
		if option.id in ["bank", "support"]:
			points[option.id] = option.position
	print("pontos de inspeção: ", points)
	# Visão geral: os dois marcadores "Inspecionar" e o painel.
	scene.player_position = Vector2(900, 620)
	scene.facing = Vector2.UP
	await shot("inspecao-visao-geral")
	for id in ["bank", "support"]:
		var stand := stand_for(scene, id, points[id])
		scene.player_position = stand
		var toward: Vector2 = points[id] - stand
		scene.facing = Vector2(signf(toward.x), 0) if absf(toward.x) >= absf(toward.y) * 0.5 else Vector2(0, signf(toward.y))
		print("%s: jogador em %s" % [id, stand])
		await shot("inspecao-" + ("cabeceira" if id == "bank" else "apoio"))
	# Detalhe das ruínas, mais perto.
	scene.player_position = Vector2(930, 660)
	await detail(scene, "inspecao-detalhe", Rect2(890, 460, 250, 170))
	# Ponte construída sobre as ruínas.
	task.inspect("bank")
	task.inspect("support")
	task.repair_tools()
	task.apply_route([0, 1])
	scene.world.bridge_built = true
	scene.world.queue_redraw()
	scene._rebuild_props()
	scene._update_hud()
	scene.toast_time = 0
	scene.player_position = Vector2(1040, 544)
	scene.facing = Vector2.RIGHT
	await shot("ponte-construida")
	scene.player_position = Vector2(930, 660)
	await detail(scene, "ponte-construida-detalhe", Rect2(890, 460, 250, 170))
	scene.queue_free()
	await create_timer(0.3).timeout
	quit()

## Recorte ampliado (3×, sem suavizar) de uma área do mundo.
func detail(scene, name: String, area: Rect2) -> void:
	await create_timer(0.6).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var xf: Transform2D = scene.get_viewport().get_canvas_transform()
	var a: Vector2 = xf * area.position
	var b: Vector2 = xf * area.end
	var region := Rect2i(Vector2i(a.round()), Vector2i((b - a).round())).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(region)
	crop.resize(region.size.x * 3, region.size.y * 3, Image.INTERPOLATE_NEAREST)
	var path := out_dir.path_join(name + suffix + ".png")
	crop.save_png(path)
	print("captura: ", path)
