extends SceneTree
## Capturas de diagnóstico dos canteiros da Missão 2: canteiros 1-4 nos estados
## preparado, semeado e regado (recuperado), com o jogador ao lado (balão "E" ativo)
## e sem ele. Gera uma folha por estado com os quatro canteiros.
## Uso (fora da tela): godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_canteiros_bugfix.gd -- antes
var out_dir := "res://docs/previews/mudas/"
var tag := "depois"

func _init() -> void: call_deferred("run")

func shot() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): tag = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	await create_timer(0.3).timeout
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.cutscene.skip()
	var solution := preload("res://tests/campaign_solution.gd")
	for index in solution.SAMPLES: scene.recovery.sample(index)
	scene.recovery.accuse("cano")
	scene.recovery.close_valve()
	scene.recovery.place_barrier(0)
	scene.recovery.place_barrier(1)
	for id in RestorationTask.DEBRIS: scene.recovery.collect(id)
	scene.recovery.repair_cistern()
	scene.recovery.install(solution.IRRIGATION)
	scene._sync_world()
	scene._sync_debris()
	scene.world.irrigated = true
	for i in 4: scene.recovery.prepare(i)
	scene._sync_beds()
	await sheet(scene, "preparado")
	for i in 4: scene.recovery.sow(i, RestorationTask.SPECIES[i])
	scene._sync_beds()
	await sheet(scene, "semeado")
	# Regado: o canteiro conta como recuperado (estado da captura do usuário, bloom 0).
	scene.world.recovered.assign([0, 1, 2, 3])
	scene.world.queue_redraw()
	await sheet(scene, "regado")
	scene.queue_free()
	await create_timer(0.3).timeout
	quit()

## Folha 4x2: linha de cima com o jogador ao lado (balão ativo), de baixo sem jogador por perto.
func sheet(scene, state: String) -> void:
	var crop := Vector2i(420, 300)
	var page := Image.create_empty(crop.x * 4 + 50, crop.y * 2 + 30, false, Image.FORMAT_RGBA8)
	page.fill(Color("2f1d12"))
	for row in 2:
		for i in 4:
			var garden: Vector2 = RestorationWorld.GARDENS[i]
			# Com jogador: no ponto de interação (abaixo do canteiro). Sem: longe, câmera fixa.
			scene.player_position = garden + Vector2(0, 54) if row == 0 else garden + Vector2(0, 260)
			scene.moved = true
			scene.toast_time = 0
			for k in 20: scene._process(0.05)
			if row == 1:
				scene.camera.position = (garden - Vector2(0, 30)).round()
			scene.world.queue_redraw()
			scene.actors.queue_redraw()
			await create_timer(0.12).timeout
			var image := await shot()
			if i == 3 and row == 0 and state == "regado":
				image.save_png(out_dir + "bugfix-%s-canteiro4-jogador.png" % tag)
			var center := Vector2i(image.get_size() / 2)
			var to_screen: Transform2D = root.get_final_transform() * scene.world.get_global_transform_with_canvas()
			center = Vector2i(to_screen * (garden + Vector2(0, -10)))
			var rect := Rect2i(center - crop / 2, crop).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
			var part := image.get_region(rect)
			page.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(10 + i * (crop.x + 10), 10 + row * (crop.y + 10)))
	page.save_png(out_dir + "bugfix-%s-%s.png" % [tag, state])
