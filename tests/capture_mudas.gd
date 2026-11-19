extends SceneTree
## Capturas das mudas por espécie (Missão 2): canteiros recém-plantados e recuperados,
## modal de escolha com ícones e três quadros do erro (vermelho + tremor).
## Uso (com janela): godot --path . --resolution 1280x720 -s res://tests/capture_mudas.gd -- [sufixo]
var out_dir := "res://docs/previews/mudas/"
var suffix := ""

func _init() -> void: call_deferred("run")

func shot(name: String) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out_dir + name + suffix + ".png")
	return image

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(1280, 720)
	if not args.is_empty():
		suffix = "-" + args[0]
		size = Vector2i(int(args[0].get_slice("x", 0)), int(args[0].get_slice("x", 1)))
	root.mode = Window.MODE_WINDOWED
	root.size = size
	await create_timer(0.3).timeout
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.cutscene.skip()
	for index in preload("res://tests/campaign_solution.gd").SAMPLES: scene.recovery.sample(index)
	scene.recovery.accuse("cano")
	scene.recovery.close_valve()
	scene.recovery.place_barrier(0)
	scene.recovery.place_barrier(1)
	for id in RestorationTask.DEBRIS: scene.recovery.collect(id)
	scene.recovery.repair_cistern()
	scene.recovery.install(preload("res://tests/campaign_solution.gd").IRRIGATION)
	scene._sync_world()
	scene._sync_debris()
	scene.world.irrigated = true
	for i in 4: scene.recovery.prepare(i)
	scene._sync_beds()
	# Modal de escolha no canteiro 1 (Ipê-amarelo) e o erro escolhendo Ingá.
	scene.player_position = RestorationWorld.GARDENS[0] + Vector2(0, 54)
	scene.moved = true
	for i in 10: scene._process(0.05)
	scene.interact()
	await create_timer(0.4).timeout
	await shot("modal-escolha")
	var wrong: Button = scene._seed_button("Ingá")
	wrong.grab_focus()
	scene._select_seed(0, "Ingá")
	await create_timer(0.02).timeout
	await shot("erro-1")
	await create_timer(0.07).timeout
	await shot("erro-2")
	await create_timer(0.12).timeout
	await shot("erro-3")
	await create_timer(1.2).timeout
	scene._close_modal()
	await create_timer(0.3).timeout
	# Canteiros recém-plantados (antes) e recuperados com bloom 1 (depois).
	for i in 4: scene.recovery.sow(i, RestorationTask.SPECIES[i])
	scene._sync_beds()
	var before: Array[Image] = []
	for i in 4:
		before.append(await garden_shot(scene, i, "canteiro-%d-plantado" % (i + 1)))
	scene.world.recovered.assign([0, 1, 2, 3])
	scene.world.bloom = 1.0
	scene.world.queue_redraw()
	var after: Array[Image] = []
	for i in 4:
		after.append(await garden_shot(scene, i, "canteiro-%d-recuperado" % (i + 1)))
	montage(before, after, scene)
	scene.queue_free()
	await create_timer(0.5).timeout
	quit()

func garden_shot(scene, i: int, name: String) -> Image:
	scene.player_position = RestorationWorld.GARDENS[i] + Vector2(70, 60)
	scene.moved = true
	scene.toast_time = 0
	for k in 30: scene._process(0.05)
	scene.world.queue_redraw()
	await create_timer(0.15).timeout
	var image := await shot(name)
	# Recorte do canteiro (em pixels da tela) para o quadro antes/depois.
	var to_screen: Transform2D = root.get_final_transform() * scene.world.get_global_transform_with_canvas()
	var top_left: Vector2 = to_screen * (RestorationWorld.GARDENS[i] + Vector2(-60, -62))
	var bottom_right: Vector2 = to_screen * (RestorationWorld.GARDENS[i] + Vector2(60, 38))
	var rect := Rect2i(Vector2i(top_left), Vector2i(bottom_right - top_left)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	return image.get_region(rect)

## Antes/depois lado a lado: recorte de cada canteiro ampliado.
func montage(before: Array[Image], after: Array[Image], _scene) -> void:
	var crop := Vector2i(120, 100)
	var scale := 3
	var sheet := Image.create_empty(crop.x * scale * 4 + 50, crop.y * scale * 2 + 30, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("2f1d12"))
	for row in 2:
		var images: Array[Image] = before if row == 0 else after
		for i in 4:
			var part: Image = images[i].duplicate()
			part.resize(crop.x * scale, crop.y * scale, Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(10 + i * (crop.x * scale + 10), 10 + row * (crop.y * scale + 10)))
	sheet.save_png(out_dir + "canteiros-antes-depois" + suffix + ".png")
