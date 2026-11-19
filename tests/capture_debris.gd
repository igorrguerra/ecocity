extends SceneTree
## Capturas dos depósitos de resíduos da Clareira das Águas (não roda nos testes).
## Uso: godot --path . -s res://tests/capture_debris.gd -- <prefixo>
## Salva em docs/previews/residuos/<prefixo>-<id>.png, <prefixo>-geral.png e
## <prefixo>-mangueira-carregada.png (o prefixo padrão é "depois").
var prefix := "depois"
var out_dir := ""

func _init() -> void: call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(prefix + "-" + name + ".png"))

func frame(scene, focus: Vector2, zoom: float) -> void:
	scene._process(0.016)
	scene.set_process(false)
	scene.hud.visible = false
	scene.camera.zoom = Vector2.ONE * zoom
	scene.camera.position = focus.round()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): prefix = args[0]
	out_dir = ProjectSettings.globalize_path("res://docs/previews/residuos")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	for i in 10: scene._process(0.1)
	scene.cutscene.skip()
	for index in preload("res://tests/campaign_solution.gd").SAMPLES: scene.recovery.sample(index)
	scene.recovery.accuse("cano")
	scene.recovery.close_valve()
	scene.recovery.place_barrier(0)
	scene.recovery.place_barrier(1)
	scene._sync_world()
	# Visão de perto de cada depósito, com o jogador ao lado para escala.
	for id in scene.DEBRIS_POSITIONS:
		var point: Vector2 = scene.DEBRIS_POSITIONS[id]
		scene.player_position = point + Vector2(-62, 6)
		scene.facing = Vector2.RIGHT
		frame(scene, point + Vector2(-12, -22), 3.2)
		await shot(id)
	# Profundidade: jogador atrás (acima) e na frente (abaixo) do depósito.
	var bobina: Vector2 = scene.DEBRIS_POSITIONS.bobina
	scene.player_position = bobina + Vector2(6, -10)
	scene.facing = Vector2.DOWN
	frame(scene, bobina + Vector2(0, -24), 3.2)
	await shot("profundidade-atras")
	scene.player_position = bobina + Vector2(-4, 14)
	scene.facing = Vector2.UP
	frame(scene, bobina + Vector2(0, -20), 3.2)
	await shot("profundidade-frente")
	# Visão geral da clareira com os marcadores da etapa de limpeza.
	scene.set_process(true)
	scene.player_position = Vector2(900, 640)
	scene._process(0.016)
	scene.set_process(false)
	scene._update_hud()
	scene.camera.zoom = Vector2.ONE * 0.9
	scene.camera.position = Vector2(1000, 640)
	await shot("geral")
	scene.camera.zoom = Vector2.ONE * 0.62
	scene.camera.position = Vector2(1300, 900)
	await shot("geral-mapa")
	# Mangueira sendo carregada (ação de campo "salvage").
	scene.set_process(true)
	var lata: Vector2 = scene.DEBRIS_POSITIONS.lata
	scene.player_position = lata + Vector2(-34, 4)
	scene.facing = Vector2.RIGHT
	scene.interact()
	var duration: float = scene.field_action.duration
	scene.field_action.advance(duration * 0.6)
	frame(scene, lata + Vector2(-26, -26), 3.6)
	await shot("mangueira-carregada")
	scene.field_action.advance(duration * 0.2)
	frame(scene, lata + Vector2(-26, -26), 3.6)
	await shot("mangueira-carregada-2")
	scene.queue_free()
	await create_timer(0.5).timeout
	quit()
