extends SceneTree

var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game_state := root.get_node("GameState")
	var saved: Dictionary = game_state.stars.duplicate(true)
	var old_sound: bool = game_state.sound_enabled
	game_state._apply_save({"stars": [1, 2, 3], "sound_enabled": "inválido"})
	check(game_state.stars.is_empty() and game_state.sound_enabled, "save com estrelas em lista não causa erro")
	game_state._apply_save({"stars": {"1": 999, "2": -1, "3": "erro", "4": null, "99": 3}, "sound_enabled": false})
	check(game_state.get_stars(1) == 3 and game_state.get_stars(2) == 0 and game_state.get_stars(3) == 0 and not game_state.stars.has("99"), "save normaliza valores inválidos")
	check(not game_state.sound_enabled, "preferência de som é recuperada")
	game_state._apply_save(null)
	check(game_state.stars.is_empty(), "JSON ausente ou inválido inicia progresso vazio")
	check(not game_state.is_unlocked(0) and not game_state.is_unlocked(6), "fase fora do intervalo não é liberada")
	game_state.stars = saved
	game_state.sound_enabled = old_sound
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.play_button.has_focus(), "menu inicia com foco em jogar")
	menu._help()
	await process_frame
	check(is_instance_valid(menu.overlay), "como jogar abre instruções")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(not is_instance_valid(menu.overlay) and menu.play_button.has_focus(), "Esc fecha ajuda e devolve foco")
	menu._story()
	await process_frame
	check(is_instance_valid(menu.overlay), "menu apresenta a premissa")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	print("INTERFACE E SAVE: %d falha(s)" % failures)
	quit(failures)

func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
