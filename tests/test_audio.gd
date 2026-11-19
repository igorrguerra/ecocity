extends SceneTree
var failures := 0
var manager: Node

## Consumidor determinístico com o contrato de AudioStreamGeneratorPlayback.
## Não usa a thread do driver: avançamos o consumo em frames, não em tempo de parede.
class BufferConsumer extends RefCounted:
	var capacity := 16000
	var queued := 0
	var underruns := 0
	var overflows := 0
	func get_frames_available() -> int:
		return capacity - queued
	func push_buffer(frames: PackedVector2Array) -> bool:
		if frames.size() > get_frames_available():
			overflows += 1
			return false
		queued += frames.size()
		return true
	func consume(frames: int) -> void:
		if frames > queued: underruns += 1
		queued = maxi(0, queued - frames)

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
	if "--rain-sample-only" in OS.get_cmdline_user_args():
		write_rain_sample()
		quit(failures)
		return
	manager = root.get_node("AudioManager")
	# Nunca escreve nas preferências ou no save reais do jogador.
	var isolated_path: String = manager.settings_path
	check(isolated_path.begins_with("user://test_settings_%d_" % OS.get_process_id()), "configuração isolada antes de inicializar o AudioManager")
	check(not FileAccess.file_exists(isolated_path) and is_equal_approx(manager.music_volume, 0.7), "teste inicia com defaults sem ler as preferências reais")
	manager.settings_path = "user://settings.cfg"
	check(manager.settings_path == isolated_path, "modo de teste impede redirecionamento ao arquivo real")
	var original_volume: float = manager.music_volume
	var original_enabled: bool = manager.music_enabled
	var original_ambience: float = manager.ambience_volume
	var original_sound: bool = root.get_node("GameState").sound_enabled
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
	var menu_ambience: HSlider = menu.options_panel.find_child("AmbienceVolume", true, false)
	check(menu_ambience != null and menu.options_panel.ambience_slider == menu_ambience, "OptionsPanel do menu mostra um único controle do ambiente")
	menu_ambience.value = 55
	check(is_equal_approx(manager.ambience_volume, 0.55) and menu.options_panel.ambience_percent.text == "55%", "OptionsPanel aplica volume do ambiente e atualiza percentual")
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
	var ambience: HSlider = village.pause_menu.options.ambience_slider
	ambience.grab_focus()
	var old_ambience: float = manager.ambience_volume
	village.pause_menu.handle_key(key)
	check(is_equal_approx(manager.ambience_volume, old_ambience + 0.05) and village.pause_menu.current == 2, "slider do ambiente da pausa usa teclado sem trocar de aba")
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
	await test_weather()
	if "--rain-sample" in OS.get_cmdline_user_args():
		write_rain_sample()
	manager.music_volume = original_volume
	manager.music_enabled = original_enabled
	manager.ambience_volume = original_ambience
	root.get_node("GameState").sound_enabled = original_sound
	manager._update_ambience_bus()
	manager._update_bus(true)
	print("ÁUDIO: %d falha(s)" % failures)
	quit(1 if failures > 0 else 0)

func test_weather() -> void:
	var gs := root.get_node("GameState")
	gs.sound_enabled = true
	await process_frame
	manager.set_ambience_volume(0.65)
	manager.set_calm(false)
	manager.play_music("vila_spring_morning")
	await settled()
	check(not manager.rain_player.playing and not manager.rain_player.is_processing(), "tempo limpo não mantém player nem gerador de chuva ativos")
	var player_before: int = manager.active_player
	manager.set_rain(true)
	manager.set_rain(false)
	await process_frame
	check(not manager.fading and manager.active_player == player_before and manager.active_track == "vila_spring_morning", "chuva ligada/desligada no mesmo quadro não dispara crossfade cosmético")
	manager.set_rain(true)
	await settled()
	var music_bus := AudioServer.get_bus_index("Music")
	var ambience_bus := AudioServer.get_bus_index("Ambience")
	check(manager.rain_player.playing and manager.rain_player.generated_frames > 0, "set_rain(true) inicia síntese procedural")
	check(manager.active_track == "vila_spring_morning_calm" and is_equal_approx(manager.rain_filter.cutoff_hz, 1200.0), "chuva troca para versão calma e passa-baixa de 1200 Hz")
	check(AudioServer.is_bus_effect_enabled(music_bus, manager.rain_effect_index), "passa-baixa habilitado durante chuva")
	var count: int = manager.rain_player.generated_frames
	var child_count: int = manager.get_child_count()
	await create_timer(2.0).timeout
	check(manager.rain_player.generated_frames > count and manager.get_child_count() == child_count and manager.rain_player.peak_buffer_frames <= 16384, "chuva contínua usa buffer limitado e não acumula players")
	test_buffer_consumption()
	# Mais 12,8 segundos de síntese sem esperar o relógio real: buffers descartados a cada bloco.
	var max_peak := 0.0
	var start := Time.get_ticks_usec()
	for i in 200:
		var frames: PackedVector2Array = manager.rain_player.render_frames(1024)
		check_block_size(frames.size() == 1024)
		for frame in frames:
			max_peak = maxf(max_peak, maxf(absf(frame.x), absf(frame.y)))
	var elapsed := Time.get_ticks_usec() - start
	print("  Síntese de 12,8 s: %.1f ms de CPU/parede, %.2f%% de um núcleo estimado" % [elapsed / 1000.0, elapsed / 128000.0])
	check(max_peak < 0.95 and manager.rain_player.drop_age.size() == 4, "síntese prolongada sem clipping e com quatro vozes fixas")
	gs.sound_enabled = false
	await process_frame
	await process_frame
	check(AudioServer.is_bus_mute(ambience_bus) and not manager.rain_player.playing, "Som geral desligado silencia ambiência e para a síntese")
	count = manager.rain_player.generated_frames
	await create_timer(0.1).timeout
	check(count == manager.rain_player.generated_frames, "mudo não gera amostras")
	gs.sound_enabled = true
	await process_frame
	await process_frame
	check(manager.rain_player.playing, "religar Som geral retoma o clima ainda ativo")
	manager.set_ambience_volume(0.35)
	manager.ambience_volume = 1.0
	manager.load_settings()
	check(is_equal_approx(manager.ambience_volume, 0.35) and is_equal_approx(AudioServer.get_bus_volume_linear(ambience_bus), 0.35), "volume do ambiente persiste e se aplica ao bus")
	manager.set_rain(false)
	# Regressão: um resíduo dentro da tolerância de is_equal_approx não pode ficar preso.
	manager.rain_amount = 0.000001
	manager._process(0.016)
	check(manager.rain_amount == 0.0 and not manager.rain_player.playing and not manager.rain_player.is_processing(), "resíduo menor que 1e-5 chega exatamente a zero e encerra o gerador")
	await settled()
	check(not manager.rain_player.playing and not manager.rain_player.is_processing() and not AudioServer.is_bus_effect_enabled(music_bus, manager.rain_effect_index), "set_rain(false) para gerador e remove filtro")
	check(manager.active_track == "vila_spring_morning", "fim da chuva restaura arranjo normal")
	manager.set_weather("drizzle")
	check(is_equal_approx(manager.rain_target, 0.3), "preset chuvisco tem intensidade 0,3")
	manager.set_weather("storm", 0.8, 0.0, 4500.0, -3.0, true)
	check(is_equal_approx(manager.rain_amount, 0.8) and manager.rain_player.thunder_enabled, "clima aceita intensidade, filtro e trovão opcionais por cena")
	manager.set_weather("clear", 0.0, 0.0)
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	scene.cutscene.skip()
	scene.cutscene.start(scene, scene._storm_scene())
	scene.set_rain(true)
	await create_timer(1.4).timeout
	check(absf(AudioServer.get_bus_volume_db(music_bus) - linear_to_db(manager.music_volume) + 8.0) < 0.1, "chuva na clareira reduz música em 8 dB")
	scene.cutscene.skip()
	await settled()
	check(not scene.rain_on and not manager.rain_player.playing and not AudioServer.is_bus_effect_enabled(music_bus, manager.rain_effect_index), "pular cutscene real do temporal limpa chuva e passa-baixa")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(music_bus), manager.music_volume), "pular temporal restaura volume da música")
	scene.set_rain(true)
	await create_timer(1.4).timeout
	var cutoff_before: float = manager.rain_filter.cutoff_hz
	var gain_before: float = AudioServer.get_bus_volume_db(music_bus)
	# remove_child emite tree_exiting sem avançar o relógio: detecta salto na limpeza.
	root.remove_child(scene)
	check(is_equal_approx(manager.rain_filter.cutoff_hz, cutoff_before) and is_equal_approx(AudioServer.get_bus_volume_db(music_bus), gain_before), "saída durante temporal preserva cutoff e duck antes do fade")
	scene.queue_free()
	await settled()
	check(not manager.rain_player.playing, "sair da cena durante chuva também limpa a ambiência")

func check_block_size(valid: bool) -> void:
	if not valid:
		failures += 1

func test_buffer_consumption() -> void:
	var synth = load("res://scripts/autoload/rain_audio.gd").new()
	root.add_child(synth)
	var consumer := BufferConsumer.new()
	consumer.capacity = int(synth.stream.mix_rate * synth.stream.buffer_length)
	synth._fill_buffer(consumer)
	check(consumer.get_frames_available() == 0, "preenchimento inicial ocupa a capacidade configurada do buffer")
	var generated: int = synth.generated_frames
	synth._fill_buffer(consumer)
	check(synth.generated_frames == generated, "buffer cheio não produz amostras adicionais")
	var consumed := 0
	for i in 120:
		var frames := [160, 267, 533, 800][i % 4] as int
		consumer.consume(frames)
		consumed += frames
		synth._fill_buffer(consumer)
	check(consumer.underruns == 0 and consumer.overflows == 0 and consumer.queued == consumer.capacity and synth.generated_frames == generated + consumed, "consumo irregular simulado repõe exatamente os frames sem underrun nem acúmulo")
	consumer.consume(int(synth.stream.mix_rate * 0.6))
	synth._fill_buffer(consumer)
	check(consumer.underruns == 0 and consumer.queued == consumer.capacity, "buffer suporta 600 ms de consumo simulado sem preenchimento")
	# Controle negativo: prova que o consumidor detecta falta real de capacidade.
	consumer.consume(consumer.capacity + 1)
	check(consumer.underruns == 1, "simulador detecta consumo superior à capacidade")
	synth.free()

func write_rain_sample() -> void:
	var synth = load("res://scripts/autoload/rain_audio.gd").new()
	synth.rng.seed = 20261119
	var frames: PackedVector2Array = synth.render_frames(16000 * 8)
	var bytes := PackedByteArray()
	bytes.resize(frames.size() * 4)
	for i in frames.size():
		var gain := 0.8 * minf(1.0, minf(float(i) / 8000.0, float(frames.size() - 1 - i) / 8000.0))
		bytes.encode_s16(i * 4, int(clampf(frames[i].x * gain, -1, 1) * 32767))
		bytes.encode_s16(i * 4 + 2, int(clampf(frames[i].y * gain, -1, 1) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 16000
	wav.stereo = true
	wav.data = bytes
	var path := "res://docs/previews/audio/chuva-amostra.wav"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	check(wav.save_to_wav(path) == OK, "amostra WAV de oito segundos gravada")
	synth.free()
