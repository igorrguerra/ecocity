extends SceneTree
## Ferramenta de revisão visual. Requer uma sessão gráfica do Godot.
func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-godot-menu.png")
	menu.queue_free()
	await process_frame
	var scene = load("res://scenes/level.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene._start_tutorial()
	scene._click("A")
	scene._click("C")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-godot-level.png")
	scene.queue_free()
	await process_frame
	quit()
