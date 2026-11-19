extends SceneTree
## Capturas do texto de erro na "Escolha da muda": modal normal e erro (durante e depois
## do tremor) em 1280x720 e 960x540, numa só folha por resolução.
## Uso (fora da tela): godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_erro_texto.gd -- depois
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	for size in [Vector2i(1280, 720), Vector2i(960, 540)]:
		root.mode = Window.MODE_WINDOWED
		root.size = size
		await create_timer(0.3).timeout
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
		scene.world.irrigated = true
		for i in 4: scene.recovery.prepare(i)
		scene._sync_beds()
		scene.player_position = RestorationWorld.GARDENS[0] + Vector2(0, 54)
		scene.moved = true
		for i in 10: scene._process(0.05)
		scene.interact()
		await create_timer(0.4).timeout
		var frames: Array[Image] = [await shot()]
		scene._seed_button("Ingá").grab_focus()
		scene._select_seed(0, "Ingá")
		await create_timer(0.08).timeout
		frames.append(await shot())
		await create_timer(0.5).timeout
		frames.append(await shot())
		var sheet := Image.create_empty(size.x * 3 + 40, size.y + 20, false, Image.FORMAT_RGBA8)
		sheet.fill(Color("2f1d12"))
		for k in frames.size():
			sheet.blit_rect(frames[k], Rect2i(Vector2i.ZERO, frames[k].get_size()), Vector2i(10 + k * (size.x + 10), 10))
		sheet.save_png(out_dir + "erro-texto-%s-%dx%d.png" % [tag, size.x, size.y])
		scene.queue_free()
		await create_timer(0.3).timeout
	quit()
