extends SceneTree
func _init() -> void: call_deferred("run")
func run() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-godot-menu.png")
	menu.queue_free()
	await process_frame
	quit()
