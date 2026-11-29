extends SceneTree
## Capturas do cano de drenagem da Missão 2: registro aberto (descarga, 3 quadros),
## girando o volante e registro fechado; cada tela inteira + um recorte ampliado 3×.
## Uso (janela fora da tela, nunca headless):
## godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_cano.gd -- <pasta> <sufixo>
## Também roda no código antigo (sem PipeDischarge) para as capturas "antes".
var out_dir := "res://docs/previews/cano"
var suffix := ""
var scene

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	call_deferred("run")

func shot(name: String, wait := 0.8) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join(name + suffix + ".png"))
	# Recorte ampliado (3×, sem suavizar) em volta do cano e do registro.
	var pipe: Vector2 = RestorationWorld.SUSPECT_POINTS.cano
	var xform: Transform2D = scene.world.get_viewport().get_canvas_transform() * scene.world.get_global_transform()
	var a: Vector2 = xform * (pipe + Vector2(-80, -52))
	var b: Vector2 = xform * (pipe + Vector2(64, 40))
	var rect := Rect2i(Vector2i(a.round()), Vector2i((b - a).round())).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(rect)
	crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join(name + "-zoom" + suffix + ".png"))
	print("captura: ", out_dir.path_join(name + suffix + ".png"))

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.2).timeout
	root.size = Vector2i(1280, 720)
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.3).timeout
	scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	for i in 10: scene._process(0.1)
	scene.cutscene.skip()
	await process_frame
	# Contenção: fonte achada, registro aberto, o cano despejando no córrego.
	scene.recovery.stage = RestorationTask.Stage.CONTAIN
	scene.recovery.source_found = true
	scene.stream_fx.set_meta("leak", true)
	scene._sync_world()
	scene._update_hud()
	scene.toast_time = 0
	var pipe: Vector2 = RestorationWorld.SUSPECT_POINTS.cano
	scene.player_position = pipe + Vector2(-90, 120)
	scene.facing = Vector2.UP
	await shot("aberto-1", 1.4)
	await shot("aberto-2", 0.13)
	await shot("aberto-3", 0.13)
	# Girando o volante (animação "valve" do personagem, a partir do ponto de sempre).
	scene.player_position = pipe + Vector2(-30, 30)
	scene.interact()
	await shot("girando", 0.9)
	await create_timer(2.0).timeout
	scene.toast_time = 0
	scene.player_position = pipe + Vector2(-90, 120)
	await shot("fechado", 1.0)
	await shot("fechado-2", 0.13)
	scene.queue_free()
	await create_timer(0.3).timeout
	quit()
