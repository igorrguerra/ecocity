extends SceneTree
## Revisão visual sem alterar o progresso salvo. Requer uma sessão gráfica.
func _init() -> void:
	call_deferred("capture")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/ecocity-godot-" + name + ".png")

func capture() -> void:
	var game_state := root.get_node("GameState")
	var saved: Dictionary = game_state.stars.duplicate(true)
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await shot("menu")
	menu._help()
	await shot("help")
	menu._close_overlay()
	menu._story()
	await shot("story")
	menu.queue_free()
	await process_frame
	var scene = load("res://scenes/level.tscn").instantiate()
	root.add_child(scene)
	await shot("intro")
	scene._start_tutorial()
	scene._click("A")
	scene._click("C")
	await shot("level")
	scene._pause()
	await shot("pause")
	scene._close_modal()
	scene._confirm_connection()
	scene._connect("C", "D")
	await shot("event")
	scene._close_modal()
	scene._connect("D", "R")
	scene._connect("B", "R")
	game_state.stars["1"] = 3
	scene._verify()
	await shot("result")
	game_state.stars = saved
	scene.queue_free()
	await create_timer(0.3).timeout
	quit()
