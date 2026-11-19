extends SceneTree
func _init() -> void:
	call_deferred("run")
func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.toast_time = 0
	scene._pause()
	scene.pause_menu.select_tab(2)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var path := "res://docs/previews/pausa/opcoes-audio.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	root.get_texture().get_image().save_png(path)
	print("Captura: ", path)
	scene.queue_free()
	await process_frame
	quit()
