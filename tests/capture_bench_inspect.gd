extends SceneTree
## Tiras do reparo na bancada, das inspeções da cabeceira e do apoio e das interações da
## Missão 2 (amostra, registro, barreira, resíduos) NO CENÁRIO REAL (vila, oficina, clareira), recortadas em volta do jogador e ampliadas 4× (nearest).
## Rode fora da tela (precisa de renderização):
##   Godot --path . --windowed --position -10000,-10000 --audio-driver Dummy --resolution 1280x720 -s res://tests/capture_bench_inspect.gd -- [pasta] [sufixo]
## Padrão: docs/previews/animacao/ com sufixo "depois". O "antes" é gerado rodando o mesmo
## script numa cópia do commit anterior com sufixo "antes".
const SAMPLES := 9
const SCALE := 4
var out_dir := "res://docs/previews/animacao/"
var suffix := "depois"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	call_deferred("run")

func settle(scene, frames := 3) -> void:
	for i in frames:
		scene._process(0.016)
		await process_frame

func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var task: FirstTask = scene.task
	task.meet_lia()
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	scene._update_hud()
	scene._rebuild_props()
	scene.moved = true
	# Inspeções (etapa INSPECT): chega pela areia, a oeste das ruínas.
	for spec in [["bank", VillageWorld.HEAD_INSPECT_POINT, [Vector2(-34, 4), Vector2(-30, 0), Vector2(-26, 12), Vector2(0, 26)], Vector2(10, -18)], ["support", VillageWorld.SUPPORT_INSPECT_POINT, [Vector2(-44, 0), Vector2(-40, -6), Vector2(-48, 6), Vector2(-36, 4)], Vector2(22, -22)]]:
		var start := Vector2.INF
		for offset in spec[2]:
			var p: Vector2 = spec[1] + offset
			scene.player_position = p
			if start == Vector2.INF and scene.world.can_stand(p) and scene.nearest_interaction().get("id") == spec[0]:
				start = p
		if start == Vector2.INF:
			printerr("sem ponto de partida para ", spec[0])
			continue
		scene.player_position = start
		scene.facing = Vector2.RIGHT
		await settle(scene)
		await capture_action(scene, "inspecao-%s" % ("cabeceira" if spec[0] == "bank" else "apoio"), spec[3])
	# Bancada (etapa REPAIR): chega pelo lado esquerdo, como na captura do usuário.
	task.inspect("bank")
	task.inspect("support")
	scene._update_hud()
	scene._rebuild_props()
	scene.enter_workshop(true)
	await settle(scene)
	scene.player_position = scene.interior.bench_point() + Vector2(-34, 22)
	scene.facing = Vector2.RIGHT
	await settle(scene)
	await capture_action(scene, "bancada", Vector2(0, -26))
	scene.queue_free()
	await process_frame
	await capture_m2()
	quit()

## Missão 2: amostra (estaca 4), registro do cano, barreira e recolher resíduos.
func capture_m2() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	for i in 10: scene._process(0.1)
	scene.cutscene.skip()
	await settle(scene)
	scene.moved = true
	scene.player_position = scene._sample_point(3) + Vector2(-6, 0)
	scene.facing = Vector2.UP
	await settle(scene)
	await capture_action(scene, "m2-amostra", Vector2(10, -20), Vector2(96, 88))
	for index in preload("res://tests/campaign_solution.gd").SAMPLES: scene.recovery.sample(index)
	scene.recovery.accuse("cano")
	scene._sync_world()
	scene._update_hud()
	scene.player_position = RestorationWorld.SUSPECT_POINTS.cano + Vector2(-30, 30)
	await settle(scene)
	await capture_action(scene, "m2-registro", Vector2(4, -22), Vector2(96, 88))
	scene.player_position = RestorationWorld.BARRIER_POINTS[0] + Vector2(-20, 0)
	await settle(scene)
	await capture_action(scene, "m2-barreira", Vector2(26, -18), Vector2(128, 88))
	scene.recovery.close_valve()
	scene.recovery.place_barrier(0)
	scene.recovery.place_barrier(1)
	scene._sync_world()
	scene._update_hud()
	await settle(scene)
	if scene.cutscene_active():
		scene.cutscene.skip()
	# Barreira já instalada no mundo (tábuas, estacas e óleo represado a montante).
	scene.player_position = RestorationWorld.BARRIER_POINTS[0] + Vector2(-34, 30)
	scene.facing = Vector2.RIGHT
	await settle(scene)
	await process_frame
	await RenderingServer.frame_post_draw
	var still := crop(scene, Vector2(56, -30), Vector2(128, 88))
	still.save_png(ProjectSettings.globalize_path(out_dir.path_join("m2-barreira-instalada-%s.png" % suffix)))
	scene.player_position = scene.DEBRIS_POSITIONS["lata"] + Vector2(-24, 0)
	scene.facing = Vector2.RIGHT
	await settle(scene)
	await capture_action(scene, "m2-residuos", Vector2(10, -18), Vector2(112, 88))
	scene.queue_free()
	await process_frame

## Dispara a interação, deixa o jogador chegar e grava SAMPLES instantes do gesto.
func capture_action(scene, name: String, focus: Vector2, size := Vector2(96, 88)) -> void:
	scene.toast_time = 0
	scene.interact()
	var action = scene.field_action
	if not action.active:
		printerr("ação não começou: ", name)
		return
	var guard := 0
	while action.active and action.approaching() and guard < 60:
		guard += 1
		scene._process(0.05)
		await process_frame
	var cells: Array[Image] = []
	for i in SAMPLES:
		var g := lerpf(0.04, 0.97, float(i) / (SAMPLES - 1))
		action.elapsed = action.lead + g * action.gesture
		scene.player_visual.queue_redraw()
		scene.toast_time = 0
		await process_frame
		await RenderingServer.frame_post_draw
		cells.append(crop(scene, focus, size))
	action.cancel()
	scene._input(_esc())
	await settle(scene)
	var strip := Image.create_empty(cells[0].get_width() * cells.size(), cells[0].get_height(), false, Image.FORMAT_RGBA8)
	for i in cells.size():
		strip.blit_rect(cells[i], Rect2i(Vector2i.ZERO, cells[i].get_size()), Vector2i(i * cells[i].get_width(), 0))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := ProjectSettings.globalize_path(out_dir.path_join("%s-%s.png" % [name, suffix]))
	strip.save_png(path)
	print("salvo ", path)

func crop(scene, focus: Vector2, size: Vector2) -> Image:
	var zoom: float = scene.camera.zoom.x
	var image := root.get_texture().get_image()
	# Coordenadas do canvas (1280×720, stretch canvas_items) → pixels da imagem da janela.
	var stretch := float(image.get_width()) / root.get_visible_rect().size.x
	var screen: Vector2 = (scene.player_visual.get_global_transform_with_canvas().origin + focus * zoom) * stretch
	var rect := Rect2i((screen - size * zoom * stretch * 0.5).round(), (size * zoom * stretch).round())
	rect = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var cell := image.get_region(rect)
	cell.resize(int(size.x) * SCALE, int(size.y) * SCALE, Image.INTERPOLATE_NEAREST)
	return cell

func _esc() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	return key
