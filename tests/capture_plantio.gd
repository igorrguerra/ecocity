extends SceneTree
## Capturas do minijogo de plantio: canteiro do tutorial (Missão 1) antes/depois, quadros
## do minijogo nas duas missões (escolha da muda, cavar, plantar, aguar, concluído e
## regador vazio) e a pose do personagem enquanto a janela está aberta.
## Uso (janela fora da tela, nunca headless; ECOCITY_TEST_MODE=1 não toca no save):
## godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_plantio.gd -- <pasta> <sufixo> <LxA>
var out_dir := "res://docs/previews/plantio"
var suffix := ""
var window_size := Vector2i(1280, 720)
const SOLUTION = preload("res://tests/campaign_solution.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(name: String, wait := 0.5) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

## Congela a cena e aproxima a câmera de `point` (para ver o canteiro de perto).
func close_up(scene, point: Vector2, zoom := 3.0) -> void:
	scene._process(0.0)
	scene.set_process(false)
	scene.camera.zoom = Vector2.ONE * zoom
	scene.camera.position = point
	scene.hud.visible = false
	scene.player_visual.queue_redraw()
	scene.actors.queue_redraw()

func release_view(scene) -> void:
	scene.set_process(true)
	scene.hud.visible = true

func freeze(game: PlantingMinigame) -> void:
	game.set_process(false)
	game.canvas.queue_redraw()

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.2).timeout
	root.size = window_size
	root.position = Vector2i(-10000, -10000)
	await create_timer(0.3).timeout
	await village()
	await clearing()
	quit()

func village() -> void:
	var gs := root.get_node("GameState")
	gs.show_village_intro = false
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var task: FirstTask = scene.task
	task.has_backpack = true
	task.has_seed_kit = true
	task.bridge_built = true
	task.repaired_tools = true
	task.inspected.assign(["bank", "support"])
	task.collected.assign(FirstTask.PACKS)
	task.planks = 1
	task.stage = FirstTask.Stage.PLANT
	scene.world.bridge_built = true
	scene.world.queue_redraw()
	scene._rebuild_props()
	scene._update_hud()
	scene.toast_time = 0
	var plot: Vector2 = scene.PLANT_POSITION
	var view := plot + Vector2(0, 26)
	# Como na captura do pedido: o jogador chega pela esquerda do canteiro.
	var side := Vector2(1290, 652)
	scene.player_position = side
	scene.facing = Vector2.RIGHT
	# ANTES: o chão da vila sem a camada nova (cruz no meio da terra) e a animação antiga
	# do plantio no meio do gesto (muda na mão, barra de progresso acima da cabeça).
	scene.plot_layer.visible = false
	close_up(scene, view)
	await shot("m1-canteiro-antes")
	scene.set_process(true)
	scene._start_action("plant", plot, Callable())
	# Anda com colisão (como no jogo) até a metade do gesto.
	while scene.field_action.active and scene.field_action.gesture_progress() < 0.5:
		scene._process(0.02)
	close_up(scene, view)
	await shot("m1-canteiro-antes-acao")
	scene.field_action.cancel()
	scene.action_locked = false
	release_view(scene)
	# DEPOIS: terra com o anel de pedrinhas, cova, muda plantada e terra molhada com o ipê.
	scene.plot_layer.visible = true
	scene.player_position = Vector2(1300, 720)
	scene.facing = Vector2.RIGHT
	for state in [[0, "m1-canteiro-depois-1-terra"], [1, "m1-canteiro-depois-2-cova"], [2, "m1-canteiro-depois-3-muda"]]:
		scene.tutorial_plot = state[0]
		scene._sync_plot()
		close_up(scene, view)
		await shot(state[1], 0.3)
		release_view(scene)
	scene.tutorial_plot = 0
	scene._sync_plot()
	# Minijogo da Missão 1 (E pela esquerda do canteiro).
	scene.player_position = side
	scene.interact()
	var game: PlantingMinigame = scene.planting
	await create_timer(0.3).timeout
	freeze(game)
	game.advance(0.0)
	await shot("m1-minijogo-0-inicio", 0.1)
	for i in 3:
		game.press()
		game.release()
	game.advance(0.12)
	freeze(game)
	await shot("m1-minijogo-1-cavar", 0.1)
	# Pose no mundo com a janela escondida: ajoelhado e parado, sem barra.
	scene.modal.visible = false
	close_up(scene, view)
	await shot("m1-pose-janela-aberta")
	release_view(scene)
	scene.modal.visible = true
	game.press()
	game.press()
	game.release()
	game.advance(PlantingMinigame.BEAT + 0.05)
	game.swing_clock = PlantingMinigame.SWING_PERIOD * 0.03
	game.advance(0.0)
	freeze(game)
	await shot("m1-minijogo-2-plantar", 0.1)
	game.seed_x = 0.0
	game.press()
	game.advance(PlantingMinigame.DROP_TIME + 0.01)
	game.press()
	freeze(game)
	await shot("m1-minijogo-2b-apertar", 0.1)
	game.press()
	game.advance(PlantingMinigame.BEAT + 0.05)
	game.press()
	for i in 12: game.advance(0.05)
	freeze(game)
	await shot("m1-minijogo-3-aguar", 0.1)
	while game.moisture < 0.72: game.advance(0.05)
	game.release()
	game.advance(PlantingMinigame.BEAT + 0.05)
	freeze(game)
	await shot("m1-minijogo-4-concluido", 0.1)
	game.press()
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	if scene.modal_kind == "complete": scene._close_modal()
	scene.toast_time = 0
	await create_timer(0.3).timeout
	scene.player_position = Vector2(1300, 720)
	scene.facing = Vector2.RIGHT
	close_up(scene, view)
	await shot("m1-canteiro-depois-4-regado")
	scene.queue_free()
	await create_timer(0.3).timeout

func clearing() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.cutscene.skip()
	await process_frame
	var recovery: RestorationTask = scene.recovery
	for index in SOLUTION.SAMPLES: recovery.sample(index)
	recovery.accuse("cano")
	recovery.close_valve()
	recovery.place_barrier(0)
	recovery.place_barrier(1)
	for id in RestorationTask.DEBRIS: recovery.collect(id)
	recovery.repair_cistern()
	recovery.install(SOLUTION.IRRIGATION)
	scene._sync_world()
	scene.set_world_tint(scene.STAGE_LIGHT[recovery.stage])
	scene._update_hud()
	scene.toast_time = 0
	# Canteiro 2 (úmido): escolha da muda com erro, cavar, plantar o ingá e aguar.
	scene.player_position = RestorationWorld.GARDENS[1] + Vector2(0, 54)
	scene.interact()
	var game: PlantingMinigame = scene.planting
	await create_timer(0.3).timeout
	freeze(game)
	await shot("m2-minijogo-0-escolha", 0.1)
	game._pick("Aroeira")
	await shot("m2-minijogo-0b-escolha-errada", 0.5)
	await create_timer(0.8).timeout
	game.set_process(true)
	game._pick("Ingá")
	game.advance(PlantingMinigame.BEAT + 0.05)
	for i in 3:
		game.press()
		game.release()
	game.advance(0.12)
	freeze(game)
	await shot("m2-minijogo-1-cavar", 0.1)
	game.press()
	game.press()
	game.release()
	game.advance(PlantingMinigame.BEAT + 0.05)
	game.swing_clock = PlantingMinigame.SWING_PERIOD * 0.04
	game.advance(0.0)
	freeze(game)
	await shot("m2-minijogo-2-plantar", 0.1)
	game.seed_x = 0.0
	game.press()
	game.advance(PlantingMinigame.DROP_TIME + 0.01)
	game.press()
	game.press()
	game.advance(PlantingMinigame.BEAT + 0.05)
	game.press()
	for i in 12: game.advance(0.05)
	freeze(game)
	await shot("m2-minijogo-3-aguar", 0.1)
	while game.moisture < 0.72: game.advance(0.05)
	game.release()
	game.advance(PlantingMinigame.BEAT + 0.05)
	freeze(game)
	await shot("m2-minijogo-4-concluido", 0.1)
	game.press()
	scene.toast_time = 0
	await create_timer(0.3).timeout
	# Regador vazio no canteiro 3: a muda é plantada e a janela avisa e fecha.
	recovery.water = 0
	scene._update_hud()
	scene.player_position = RestorationWorld.GARDENS[2] + Vector2(0, 54)
	scene.interact()
	game = scene.planting
	game._pick(RestorationTask.SPECIES[2])
	game.advance(PlantingMinigame.BEAT + 0.05)
	for i in 5:
		game.press()
		game.release()
	game.advance(PlantingMinigame.BEAT + 0.05)
	game.seed_x = 0.0
	game.press()
	game.advance(PlantingMinigame.DROP_TIME + 0.01)
	game.press()
	game.press()
	game.advance(PlantingMinigame.BEAT + 0.05)
	freeze(game)
	await shot("m2-minijogo-5-regador-vazio", 0.3)
	game.press()
	await create_timer(0.3).timeout
	scene._process(0.0)
	await shot("m2-regador-vazio-aviso", 0.4)
	scene.queue_free()
	await create_timer(0.3).timeout
