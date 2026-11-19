extends SceneTree
## Capturas do card de diálogo. Uso (com janela, não headless):
## godot --path . -s res://tests/capture_dialogue.gd -- <pasta> <sufixo> <LxA>
var out_dir := "res://docs/previews/dialogo"
var suffix := ""
var window_size := Vector2i(1280, 720)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: suffix = args[1]
	if args.size() > 2: window_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	call_deferred("run")

func shot(scene, name: String) -> void:
	await create_timer(0.35).timeout
	if scene.has_method("_finish_typing"):
		scene._finish_typing()
	await create_timer(0.1).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := out_dir.path_join(name + suffix + ".png")
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.2).timeout
	root.size = window_size
	await create_timer(0.3).timeout
	var gs := root.get_node("GameState")
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.player_position = Vector2(540, 560)
	scene.interact()
	await shot(scene, "vila-carlos-preocupado")
	scene._advance_dialogue()
	await shot(scene, "vila-lia-preocupada")
	scene._advance_dialogue()
	await shot(scene, "vila-lia-feliz")
	scene.queue_free()
	await create_timer(0.3).timeout
	var old_state = gs.restoration_completed
	var restoration = load("res://scenes/restoration.tscn").instantiate()
	restoration.persist_progress = false
	root.add_child(restoration)
	for i in 10: restoration._process(0.1)
	restoration.cutscene.skip()
	await process_frame
	restoration._begin_dialogue([
		CharacterArt.page("Lia, a Defesa Civil avisou: temporal no fim da tarde. Se esse óleo descer com a enxurrada, chega ao rio da vila e às nossas torneiras.", "carlos", "worried"),
		CharacterArt.page("Pode até ser aqui, mas precisamos provar: uma amostra limpa acima e uma contaminada logo abaixo, sem outro suspeito no meio.", "lia", "thinking"),
	])
	await shot(restoration, "missao2-carlos-preocupado")
	restoration._advance_dialogue()
	await shot(restoration, "missao2-lia-pensativa")
	restoration._abort_dialogue()
	gs.restoration_completed = old_state
	restoration.queue_free()
	await create_timer(0.3).timeout
	quit()
