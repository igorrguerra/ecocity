extends SceneTree
var failures := 0
var manager: Node

func _init() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)

func settled() -> void:
	await create_timer(2.6).timeout

func run() -> void:
	manager = root.get_node("AudioManager")
	# Nunca escreve nas preferências ou no save reais do jogador.
	var original_path: String = manager.settings_path
	var original_volume: float = manager.music_volume
	var original_enabled: bool = manager.music_enabled
	manager.settings_path = "user://audio-test-settings.cfg"
	manager.set_music_enabled(true)
	for id in manager.TRACKS:
		var stream = load(manager.TRACKS[id])
		check(stream.loop and stream.get_length() > 40.0, "%s: loop ativo, duração %.3f s" % [id, stream.get_length()])
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	check(manager.current_id == "menu_evening_at_the_bar", "menu seleciona Pelican Breeze")
	await settled()
	var player: AudioStreamPlayer = manager.players[manager.active_player]
	player.seek(12.0)
	await create_timer(0.1).timeout
	var position := player.get_playback_position()
	manager.play_music("menu_evening_at_the_bar")
	check(manager.players[manager.active_player] == player and player.get_playback_position() >= position - 0.05 and not manager.fading, "mesma faixa mantém player e posição, sem novo fade")
	menu._options()
	var menu_slider: HSlider = menu.overlay.find_child("MusicVolume", true, false)
	menu_slider.value = 45
	check(is_equal_approx(manager.music_volume, 0.45), "slider das opções principais controla música")
	menu.queue_free()
	await process_frame
	var village = load("res://scenes/exploration.tscn").instantiate()
	village.persist_progress = false
	root.add_child(village)
	check(manager.current_id == "vila_spring_morning", "vila seleciona Spring Morning")
	await create_timer(0.6).timeout
	check(manager.players[0].playing and manager.players[1].playing and manager.players[0].volume_linear > 0 and manager.players[1].volume_linear > 0, "transição sobrepõe dois players com ganho intermediário")
	await settled()
	player = manager.players[manager.active_player]
	player.seek(20.0)
	await create_timer(0.1).timeout
	position = player.get_playback_position()
	village._begin_dialogue(["Teste de música"])
	var calm_player: AudioStreamPlayer = manager.players[manager.active_player]
	check(manager.active_track == "vila_spring_morning_calm" and calm_player != player, "diálogo inicia crossfade para arranjo calmo")
	await create_timer(0.1).timeout
	check(absf(calm_player.get_playback_position() - position - 0.1) < 0.2, "arranjo calmo preserva posição musical (tolerância 200 ms)")
	# Pedido contrário durante fade deve ser atendido sem interromper nenhum player.
	village._abort_dialogue()
	await settled()
	check(manager.active_track == "vila_spring_morning" and not manager.fading, "fechar rapidamente diálogo converge para versão normal")
	village._pause()
	await settled()
	check(manager.active_track == "vila_spring_morning_calm", "modal de pausa ativa versão calma")
	village.pause_menu.select_tab(2)
	var slider: HSlider = village.pause_menu.find_child("MusicVolume", true, false)
	slider.value = 35
	slider.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	village.pause_menu.handle_key(key)
	check(is_equal_approx(manager.music_volume, 0.4) and village.pause_menu.current == 2, "slider da pausa ajusta volume por teclado sem trocar aba")
	await create_timer(0.3).timeout
	var bus := AudioServer.get_bus_index("Music")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(bus), 0.4), "volume aplicado ao bus Music")
	var toggle: Button = village.pause_menu.find_child("MusicEnabled", true, false)
	if not manager.music_enabled: toggle.pressed.emit()
	toggle.pressed.emit()
	await create_timer(0.3).timeout
	check(AudioServer.get_bus_volume_linear(bus) < 0.001, "desligar música silencia o bus")
	manager.music_volume = 1.0
	manager.music_enabled = true
	manager.load_settings()
	check(is_equal_approx(manager.music_volume, 0.4) and not manager.music_enabled and AudioServer.get_bus_volume_linear(bus) < 0.001, "volume e estado persistem e são reaplicados")
	manager.set_music_enabled(true)
	village._close_modal()
	await settled()
	village.queue_free()
	await process_frame
	var restoration = load("res://scenes/restoration.tscn").instantiate()
	restoration.persist_progress = false
	root.add_child(restoration)
	check(manager.current_id == "clareira_firefly_night", "clareira seleciona Firefly Night")
	restoration.cutscene.skip()
	await settled()
	restoration._begin_dialogue(["Teste de redução"])
	await create_timer(0.3).timeout
	check(manager.active_track == "clareira_firefly_night" and absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.4) + 6.0) < 0.05, "diálogo da clareira reduz 6 dB sem trocar a faixa")
	restoration._abort_dialogue()
	await create_timer(0.3).timeout
	check(is_equal_approx(AudioServer.get_bus_volume_linear(bus), 0.4), "fim do diálogo restaura o ganho")
	paused = true
	manager.play_music("menu_evening_at_the_bar")
	await settled()
	check(not manager.fading and manager.players[manager.active_player].playing, "música e tween continuam com SceneTree pausada")
	paused = false
	restoration.queue_free()
	await process_frame
	var level = load("res://scenes/level.tscn").instantiate()
	root.add_child(level)
	check(manager.current_id == "vila_spring_morning", "fase antiga seleciona Spring Morning")
	level.queue_free()
	await process_frame
	DirAccess.remove_absolute(manager.settings_path)
	manager.settings_path = original_path
	manager.music_volume = original_volume
	manager.music_enabled = original_enabled
	manager._update_bus(true)
	print("ÁUDIO: %d falha(s)" % failures)
	quit(1 if failures > 0 else 0)
