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
	await create_timer(3.2).timeout

func run() -> void:
	if "--nature-samples-only" in OS.get_cmdline_user_args():
		write_nature_samples()
		quit(failures)
		return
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
	var overlapping := 0
	for p in manager.players:
		if p.playing and p.volume_linear > 0.0 and p.volume_linear < 1.0: overlapping += 1
	check(overlapping >= 2, "transição sobrepõe dois players com ganho intermediário")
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
	await create_timer(0.5).timeout
	var bus := AudioServer.get_bus_index("Music")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(bus), 0.4), "volume aplicado ao bus Music")
	var toggle: Button = village.pause_menu.find_child("MusicEnabled", true, false)
	if not manager.music_enabled: toggle.pressed.emit()
	toggle.pressed.emit()
	await create_timer(0.5).timeout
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
	await create_timer(1.4).timeout
	check(manager.active_track == "clareira_firefly_night" and absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.4) + 6.0) < 0.05, "diálogo da clareira reduz 6 dB sem trocar a faixa")
	restoration._abort_dialogue()
	await create_timer(1.4).timeout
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
	await test_transitions()
	await test_weather()
	await test_thunder()
	await test_nature()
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
	await create_timer(2.0).timeout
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

func test_nature() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	scene.set_process(false)
	var env = manager.environment
	env.set_process(false)
	var gs := root.get_node("GameState")
	gs.sound_enabled = true
	manager._process(0.0)
	manager.set_ambience_volume(0.7)
	manager.set_weather("clear", 0.0, 0.0)
	env.bird_player.stop()
	env.bird_pool.clear()
	env.bird_pool_frame = -1
	env.last_bird = -1
	env._prepare_bird()
	env._prepare_bird()
	check(env.bird_pool.size() == 1, "pool prepara no máximo um canto por quadro")
	for i in 12:
		await process_frame
		env._prepare_bird()
	check(env.bird_pool.size() == 12, "pool limitado a quatro espécies com três variantes")
	var pooled_streams: Array = env.bird_pool.duplicate()
	var pan_changed := false
	var previous_pan: float = env.bird_panner.pan
	var previous_index := -1
	var no_repeats := true
	env.bird_play_usec = 0
	for i in 100:
		env.bird_player.stop()
		env._play_bird()
		no_repeats = no_repeats and env.last_bird != previous_index
		previous_index = env.last_bird
		pan_changed = pan_changed or not is_equal_approx(previous_pan, env.bird_panner.pan)
		previous_pan = env.bird_panner.pan
	check(env.bird_pool == pooled_streams and no_repeats and pan_changed, "100 disparos reutilizam streams sem síntese, variam pan e não repetem o último canto")
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("Birds")) == "Ambience", "pan exclusivo dos pássaros mantém volume e mudo do ambiente")
	print("PASSAROS COM POOL: %.4f ms por disparo (100 cantos)" % (env.bird_play_usec / 100000.0))
	env.bird_player.stop()
	env.bird_wait = 0.0
	env._process(0.2)
	check(env.birds_allowed and env.bird_player.playing, "pássaros cantam ao ar livre de dia")
	env.daytime = false
	env._process(0.3)
	check(not env.birds_allowed and not env.bird_player.playing, "pássaros silenciam à noite")
	env.daytime = true
	manager.set_rain(true)
	env._process(0.3)
	check(not env.birds_allowed, "pássaros silenciam assim que a chuva é solicitada")
	manager.set_weather("clear", 0.0, 0.0)
	scene.inside_workshop = true
	env._process(0.3)
	check(not env.birds_allowed and env.river_target == 0.0, "interior da oficina não recebe pássaros nem rio")
	scene.inside_workshop = false
	scene.world.bridge_built = true
	check(env.surface_at(scene.world, Vector2(500, 650)) == "grass", "grama usa passo abafado")
	check(env.surface_at(scene.world, Vector2(440, 540)) == "dirt", "trilha usa passo de terra")
	check(env.surface_at(scene.world, Vector2(1040, 544)) == "wood" and env.surface_at(scene.world, Vector2.ZERO, true) == "wood", "ponte e oficina usam madeira")
	check(env.surface_at(scene.world, Vector2(980, 724)) == "wood", "deque tem prioridade sobre água")
	var bank: float = scene.world.river_shape.span_at(650).x
	check(env.surface_at(scene.world, Vector2(bank - 10, 650)) == "sand" and env.surface_at(scene.world, Vector2(bank + 1, 650)) == "water", "contorno da água distingue areia e água rasa")
	await test_wet_steps(scene, env)
	test_birdsong_density(scene, env)
	var events: int = env.step_events
	env.last_contact = 0
	for clock in [0.1, 0.24, 0.25, 0.375, 0.5]: env.update_steps(clock, true, "grass")
	check(env.step_events == events + 2, "passos disparam apenas nos dois contatos do ciclo de quatro quadros")
	for running in [false, true]:
		env.last_contact = 0
		var before: int = env.step_events
		var speed: float = scene.walk_velocity(Vector2.RIGHT, running).length()
		for frame in range(1, 61): env.update_steps(speed / 148.0 * frame / 60.0, true, "dirt")
		if not running: events = env.step_events - before
		else: check(env.step_events - before > events, "velocidade real da corrida produz contatos mais frequentes")
	scene.walking = true
	scene.walk_time = 10
	events = env.step_events
	scene._begin_dialogue(["Teste de passos"])
	env._process(0.1)
	scene._abort_dialogue()
	scene.field_action.active = true
	scene.walk_time += 1.0
	env._process(0.1)
	scene.field_action.active = false
	scene.play_cutscene([{"do": "wait", "t": 10.0}])
	scene.walk_time += 1.0
	env._process(0.1)
	scene.cutscene.skip()
	check(env.step_events == events, "diálogo, ação e cutscene não produzem passos")
	scene.walking = false
	scene.player_position = Vector2(900, 650)
	env.spatial_clock = 0
	env._process(0.3)
	var middle: float = env.river_target
	check(middle > 0.0 and env.river_pan > 0.0, "rio à direita ganha volume e pan à direita")
	scene.player_position = Vector2(bank - 24, 650)
	env.spatial_clock = 0
	env._process(0.3)
	check(env.river_target > middle and env.river_player.brightness > 0.15, "volume e brilho aumentam perto da margem")
	scene.inside_workshop = true
	for i in 8: env._process(1.0 / 60.0)
	check(env.river_gain == 0.0 and not env.river_player.playing and not env.river_player.is_processing(), "entrada na oficina silencia rio e para gerador em até 133 ms")
	scene.inside_workshop = false
	scene.player_position = Vector2(1150, 650)
	env.spatial_clock = 0
	env._process(0.3)
	check(env.river_pan < 0.0, "rio à esquerda inverte o pan")
	var clearing := RestorationWorld.new()
	var dirty: Dictionary = env.nearest_water(clearing, Vector2(2180, 640))
	clearing.pollution = 0
	var clean: Dictionary = env.nearest_water(clearing, Vector2(2180, 640))
	check(dirty.pollution > clean.pollution and dirty.strength < 1.0, "clareira usa água mais suave e informa poluição ao sintetizador")
	clearing.free()
	test_water_kinds(scene, env)
	manager.set_ambience_volume(0.0)
	env._process(0.2)
	check(not env.bird_player.playing and not env.river_player.playing and not env.river_player.is_processing(), "ambiente em zero para pássaros e gerador do rio")
	events = env.step_events
	env.update_steps(scene.walk_time + 1.0, true, "wood")
	check(env.step_events == events + 1, "volume do ambiente não silencia passos de efeitos sonoros")
	gs.sound_enabled = false
	manager._process(0.0)
	scene.walking = true
	scene.walk_time += 2
	events = env.step_events
	env._process(0.2)
	check(env.step_events == events and not env.step_players[0].playing and not env.step_players[1].playing, "Efeitos sonoros desligado silencia também os passos")
	gs.sound_enabled = true
	manager._process(0.0)
	manager.set_ambience_volume(0.7)
	scene.player_position = Vector2(200, 650)
	scene.walking = false
	env.spatial_clock = 0
	env._process(2.0)
	check(env.river_target == 0.0 and not env.river_player.playing and not env.river_player.is_processing(), "longe da água o rio zera e não gera amostras")
	check(env.still_target == 0.0 and env.still_gain == 0.0 and not env.still_player.playing and not env.still_player.is_processing(), "longe da água a água parada também não gera amostras")
	scene.queue_free()
	await process_frame
	env._process(2.0)
	check(not env.birds_allowed and not env.is_processing() and not env.bird_player.playing, "sem cena de exploração (menu), ambiente fica inativo")
	var synth = load("res://scripts/autoload/nature_synth.gd")
	check(env.step_cache.size() <= synth.STEP_SURFACES.size() * 4, "cache de passos limitado às %d superfícies (secas e molhadas) por quatro variantes" % synth.STEP_SURFACES.size())

## Passo de verdade pelo _process: anda um contato e devolve a superfície tocada.
func step_surface(scene: Node, env: Node, point: Vector2) -> String:
	scene.player_position = point
	scene.walking = true
	scene.walk_time = maxf(scene.walk_time, env.last_contact / 4.0) + 1.0 # Garante um contato novo.
	env._process(0.016)
	scene.walking = false
	return env.last_surface

func test_wet_steps(scene: Node, env: Node) -> void:
	var grass := Vector2(500, 650)
	var trail := Vector2(440, 540)
	manager.set_weather("clear", 0.0, 0.0)
	check(not env.ground_wet(scene) and step_surface(scene, env, grass) == "grass" and step_surface(scene, env, trail) == "dirt", "sem chuva os passos continuam secos (grama e terra)")
	check(env.wet_surface("grass", false) == "grass" and env.wet_surface("dirt", false, true) == "dirt", "sem chuva nem poça muda o passo")
	check(env.wet_surface("grass", true) == "wet_grass" and env.wet_surface("dirt", true) == "mud" and env.wet_surface("sand", true) == "wet_sand", "com chuva grama, terra e areia viram variantes molhadas")
	check(env.wet_surface("wood", true, true) == "wood" and env.wet_surface("water", true, true) == "water", "madeira continua madeira e água continua água na chuva")
	manager.set_rain(true)
	check(env.ground_wet(scene) and step_surface(scene, env, grass) == "wet_grass" and step_surface(scene, env, trail) == "mud", "durante a chuva os passos na grama e na trilha soam molhados")
	check(step_surface(scene, env, Vector2(1040, 544)) == "wood", "ponte segue com passo de madeira na chuva")
	# Poça visível da RainLayer (trilhas encharcadas): splash curto.
	var spots: Array = scene.weather.puddle_spots
	check(not spots.is_empty(), "a chuva tem poças nas trilhas")
	if not spots.is_empty():
		var wetness: float = scene.weather.wetness
		scene.weather.wetness = 0.0
		check(not env.on_puddle(scene, spots[0].center), "poça ainda vazia não chapinha")
		scene.weather.wetness = 1.0
		check(env.on_puddle(scene, spots[0].center) and step_surface(scene, env, spots[0].center) == "puddle", "pisar numa poça cheia vira splash de poça")
		scene.weather.wetness = wetness
	for surface in ["wet_grass", "mud", "wet_sand", "puddle"]:
		var frames: PackedVector2Array = load("res://scripts/autoload/nature_synth.gd").step(surface, RandomNumberGenerator.new())
		var peak := 0.0
		for frame in frames: peak = maxf(peak, absf(frame.x))
		check(peak > 0.02 and peak < 1.0 and frames[0].length() < 0.001 and frames[frames.size() - 1].length() < 0.001, "%s: sintetizado audível, sem clipe e com bordas zeradas" % surface)
	var cached: int = env.step_cache.size()
	for i in 20: env.update_steps(scene.walk_time + i + 1.0, true, "mud")
	check(env.step_cache.size() <= cached + 4, "passos molhados reaproveitam o cache (no máximo quatro variantes novas)")
	manager.set_weather("clear", 0.0, 0.0)
	check(not env.ground_wet(scene) and step_surface(scene, env, grass) == "grass", "a chuva passou: passos voltam ao seco")
	scene.player_position = Vector2(900, 650)
	await process_frame

func test_birdsong_density(scene: Node, env: Node) -> void:
	var levels := [0.35, 0.5, 0.65, 0.82, 1.0]
	var growing := true
	var varied := true
	for i in range(1, levels.size()):
		growing = growing and env.bird_rate(levels[i]) > env.bird_rate(levels[i - 1])
		varied = varied and env.bird_choices(levels[i]).size() >= env.bird_choices(levels[i - 1]).size()
	check(growing, "taxa de cantos cresce com birdsong_level (%.1f → %.1f por minuto)" % [env.bird_rate(0.35), env.bird_rate(1.0)])
	check(env.bird_rate(1.0) >= env.bird_rate(0.35) * 3.0, "vila 100%% canta bem mais que vila em alerta")
	check(varied and env.bird_choices(0.35).size() < env.bird_choices(1.0).size() and env.bird_choices(1.0).size() == env.BIRD_POOL_SIZE, "vila viva tem cantos mais variados (todas as espécies do pool)")
	check(env.bird_rate(0.0) == 0.0, "nível zero: nenhum canto")
	check(is_equal_approx(env.birdsong_for(scene), scene.world.birdsong_level()), "o áudio usa birdsong_level() do mundo atual")
	var original: int = scene.world.health_band
	scene.world.health_band = 0
	env.bird_clock = 0.0
	env._process(0.01)
	var low: float = env.bird_level
	scene.world.health_band = 4
	env.bird_clock = 0.0
	env._process(0.01)
	check(low < env.bird_level and is_equal_approx(env.bird_level, 1.0), "nível do canto acompanha a faixa da Saúde (%.2f → %.2f)" % [low, env.bird_level])
	scene.world.health_band = original
	manager.set_rain(true)
	env.bird_clock = 0.0
	env.bird_wait = 0.0
	env.bird_player.stop()
	env._process(0.01)
	check(not env.birds_allowed and not env.bird_player.playing, "na chuva nenhum canto")
	manager.set_weather("clear", 0.0, 0.0)

## Assenta os ganhos do ambiente em `point` simulando `seconds` a 60 quadros/s.
func settle_water(scene: Node, env: Node, point: Vector2, seconds := 2.0) -> void:
	scene.player_position = point
	env.spatial_clock = 0
	for i in int(seconds * 60): env._process(1.0 / 60.0)

func test_water_kinds(scene: Node, env: Node) -> void:
	var village: VillageWorld = scene.world
	var bank: float = village.river_shape.span_at(650).x
	# Rio da vila (correnteza): presente, mas limitado pelo teto definido.
	settle_water(scene, env, Vector2(bank - 4, 650))
	check(env.river_gain == 1.0 and env.still_target == 0.0, "margem do rio da vila: correnteza no máximo, sem camada de água parada")
	check(env.river_player.volume_linear <= env.RUNNING_MAX_GAIN + 0.0001 and env.RUNNING_MAX_GAIN <= 0.2, "correnteza junto ao rio respeita o teto (%.2f linear, %.1f dB)" % [env.river_player.volume_linear, linear_to_db(env.river_player.volume_linear)])
	var murmur: PackedVector2Array = env.river_player.render_frames(16000 * 4)
	var murmur_energy := 0.0
	var hiss_energy := 0.0
	for i in range(1, murmur.size()):
		murmur_energy += murmur[i].x * murmur[i].x
		var diff: float = murmur[i].x - murmur[i - 1].x # diferença ≈ passa-alta: mede o chiado
		hiss_energy += diff * diff
	var river_rms: float = sqrt(murmur_energy / murmur.size()) * env.RUNNING_MAX_GAIN
	check(linear_to_db(river_rms) < -32.0 and linear_to_db(river_rms) > -40.0, "correnteza na margem fica presente e baixa (%.1f dBFS RMS antes do bus)" % linear_to_db(river_rms))
	check(hiss_energy / murmur_energy < 0.5, "timbre limpo: pouca energia aguda (razão %.2f)" % (hiss_energy / murmur_energy))
	check(env.proximity_gain(env.RUNNING_FAR) == 0.0 and env.proximity_gain(env.RUNNING_NEAR) == 1.0 and env.proximity_gain(120.0) < 0.5, "curva de distância da correnteza: zero a %d px, máximo a %d px" % [env.RUNNING_FAR, env.RUNNING_NEAR])
	# Lago da Clareira (píer de Seu Bento): sem correnteza, só marolinha baixa.
	var clearing := RestorationWorld.new()
	scene.world = clearing
	check(clearing.pond_shape.flow.max() == 0.0 and env.nearest_water(clearing, Vector2(260, 392)).flow == 0.0, "lago tem flow zero em todas as linhas")
	settle_water(scene, env, Vector2(260, 392), 3.0)
	check(env.river_target == 0.0 and env.river_gain == 0.0 and not env.river_player.playing and not env.river_player.is_processing(), "perto do lago a correnteza fica em zero e não gera amostras")
	check(env.still_gain > 0.8 and env.still_player.playing, "perto do lago toca a marolinha de água parada")
	check(env.still_player.volume_linear <= env.STILL_MAX_GAIN + 0.0001, "água parada respeita o teto (%.2f linear, %.1f dB)" % [env.still_player.volume_linear, linear_to_db(env.still_player.volume_linear)])
	var lapping: PackedVector2Array = env.still_player.render_frames(16000 * 4)
	var energy := 0.0
	for v in lapping: energy += v.x * v.x
	var rms: float = sqrt(energy / lapping.size()) * env.STILL_MAX_GAIN
	check(rms > 0.0 and linear_to_db(rms) < -38.0 and linear_to_db(rms) < linear_to_db(river_rms) - 8.0, "marolinha no máximo fica abaixo de −38 dBFS RMS e 8 dB abaixo do rio (%.1f dB)" % linear_to_db(rms))
	# Córrego → brejo: a troca entre as camadas é gradual, sem saltos.
	clearing.pollution = 0.0
	settle_water(scene, env, Vector2(2190, 600), 3.0)
	check(env.river_gain > 0.5 and env.still_gain == 0.0, "córrego corrente toca só a correnteza (mais suave na clareira)")
	var max_step := 0.0
	var crossed := false
	var previous := Vector2(env.river_gain, env.still_gain)
	for frame in 360:
		scene.player_position = Vector2(2190, 600).lerp(Vector2(2150, 880), minf(1.0, frame / 120.0))
		env._process(1.0 / 60.0)
		var now := Vector2(env.river_gain, env.still_gain)
		max_step = maxf(max_step, maxf(absf(now.x - previous.x), absf(now.y - previous.y)))
		crossed = crossed or (env.still_gain > 0.0 and env.river_gain > 0.0)
		previous = now
	check(max_step <= 0.8 / 60.0 + 0.0001 and crossed, "troca córrego → brejo é suave (passo máximo %.4f por quadro) e cruza as camadas" % max_step)
	check(env.still_gain > 0.5 and env.river_gain < 0.5, "junto ao brejo predomina a água parada")
	# Linha com correnteza parcial interpola as duas camadas.
	var mixed := VillageWorld.new()
	mixed.river_shape = WaterShape.build("teste:misto", 0, 64, [[0, 100, 200, 0.5]], true)
	var half: Dictionary = env.nearest_water(mixed, Vector2(150, 32))
	check(is_equal_approx(half.running, 0.5) and is_equal_approx(half.still, 0.5) and is_equal_approx(half.flow, 0.5), "flow 0,5 divide igualmente correnteza e água parada")
	mixed.free()
	scene.world = village
	clearing.free()
	settle_water(scene, env, Vector2(200, 650), 3.0)
	check(not env.still_player.playing and not env.still_player.is_processing() and not env.river_player.playing, "longe de toda água nenhum gerador produz frames")

func write_nature_samples() -> void:
	var synth = load("res://scripts/autoload/nature_synth.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261119
	var frames := PackedVector2Array()
	frames.resize(16000 * 8)
	var bird_usec := 0
	for species in 4:
		var started := Time.get_ticks_usec()
		var song: PackedVector2Array = synth.bird(species, rng, -0.7 + species * 0.45)
		bird_usec += Time.get_ticks_usec() - started
		for i in song.size(): frames[int((0.3 + species * 1.8) * 16000) + i] += song[i] * 0.65
	print("PASSAROS: %.2f ms por canto gerado" % (bird_usec / 4000.0))
	save_nature_sample("passaros", frames, synth)
	frames.fill(Vector2.ZERO)
	var materials := ["grass", "dirt", "wood"]
	var step_usec := 0
	for index in 6:
		var started := Time.get_ticks_usec()
		var step: PackedVector2Array = synth.step(materials[index / 2], rng)
		step_usec += Time.get_ticks_usec() - started
		for i in step.size(): frames[int((0.5 + index * 0.85) * 16000) + i] += step[i] * 0.8
	print("PASSOS: %.2f ms por variante gerada; depois usa cache" % (step_usec / 6000.0))
	save_nature_sample("passos-grama-terra-madeira", frames, synth)
	var env_script = load("res://scripts/autoload/environment_audio.gd")
	var river = load("res://scripts/autoload/river_audio.gd").new()
	root.add_child(river)
	river.rng.seed = 20261119
	var start := Time.get_ticks_usec()
	for offset in range(0, frames.size(), 256):
		var proximity := sin(PI * float(offset) / frames.size())
		river.brightness = 0.15 + proximity * 0.85
		river.pan = -0.6 + float(offset) / frames.size() * 1.2
		var block: PackedVector2Array = river.render_frames(mini(256, frames.size() - offset))
		for i in block.size(): frames[offset + i] = block[i] * proximity * env_script.RUNNING_MAX_GAIN
	print("RIO: 8 s sintetizados em %.2f ms (%.2f%% de um núcleo estimado)" % [(Time.get_ticks_usec() - start) / 1000.0, (Time.get_ticks_usec() - start) / 80000.0])
	save_nature_sample("rio-aproximando", frames, synth)
	# Rio da vila na margem (0–4 s) e lago da Clareira junto ao píer (4–8 s), nos
	# ganhos reais dos players antes do bus Ambience, com troca cruzada de 0,5 s.
	var still = load("res://scripts/autoload/still_water_audio.gd").new()
	root.add_child(still)
	still.rng.seed = 20261119
	river.brightness = 1.0
	river.pan = 0.3
	still.pan = -0.2
	start = Time.get_ticks_usec()
	var river_frames: PackedVector2Array = river.render_frames(frames.size())
	var still_frames: PackedVector2Array = still.render_frames(frames.size())
	print("LAGO: 8 s sintetizados em %.2f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	for i in frames.size():
		var t := float(i) / 16000.0
		var mix := smoothstep(3.75, 4.25, t)
		var edge := minf(1.0, minf(t, 8.0 - t) / 0.2)
		frames[i] = (river_frames[i] * (1.0 - mix) * env_script.RUNNING_MAX_GAIN + still_frames[i] * mix * env_script.STILL_MAX_GAIN) * edge
	save_nature_sample("agua-rio-vs-lago", frames, synth)
	still.free()
	river.free()

func save_nature_sample(id: String, frames: PackedVector2Array, synth: Script) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/previews/audio"))
	check(synth.wav(frames).save_to_wav("res://docs/previews/audio/" + id + ".wav") == OK, "amostra gravada: " + id)

func test_thunder() -> void:
	var thunder = manager.thunder_audio
	var deadline := Time.get_ticks_msec() + 10000
	while thunder.cache.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	check(thunder.cache.size() == 3, "três variações de trovão preparadas em background")
	if thunder.cache.is_empty(): return
	thunder.set_process(false)
	thunder.stop_all(0.0)
	var cached: Array = thunder.cache.duplicate()
	var peak := 0
	var energy := 0.0
	for pair in thunder.cache:
		for wav in pair:
			var bytes: PackedByteArray = wav.data
			for i in range(0, bytes.size(), 2):
				var sample := absi(bytes.decode_s16(i))
				peak = maxi(peak, sample)
				energy += sample * sample
	check(peak < 28836 and energy > 1000000.0, "cache contém áudio estéreo não silencioso com picos limitados")
	var gs := root.get_node("GameState")
	gs.sound_enabled = true
	manager.set_ambience_volume(0.7)
	var generated: int = thunder.synthesis_usec
	var started := Time.get_ticks_usec()
	for i in 100:
		thunder.stop_all(0.0)
		manager.play_thunder()
		thunder._process(0.0)
	var elapsed := Time.get_ticks_usec() - started
	check(thunder.cache == cached and thunder.synthesis_usec == generated, "100 disparos reutilizam cache sem sintetizar")
	check(thunder.voices[0].bus == "Ambience" and is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Ambience")), 0.7), "trovão respeita volume do ambiente")
	print("TROVÃO: cache background %.2f ms; disparo completo %.4f ms" % [generated / 1000.0, elapsed / 100000.0])
	thunder.stop_all(0.0)
	gs.sound_enabled = false
	manager.play_thunder()
	check(thunder.pending.is_empty(), "mudo rejeita trovão imediatamente")
	gs.sound_enabled = true
	manager.set_ambience_volume(0.0)
	manager.play_thunder()
	check(thunder.pending.is_empty(), "volume zero rejeita trovão")
	manager.set_ambience_volume(0.7)
	manager.play_thunder(0.7, 1.0)
	var before: int = thunder.events
	thunder._process(0.59)
	check(thunder.events == before, "trovão longe aguarda propagação")
	thunder._process(0.02)
	check(thunder.events == before + 1 and thunder.voices[0].stream == cached[(thunder.next_variant + 2) % 3][1], "trovão distante usa versão grave sem crack")
	thunder.stop_all(0.0)
	manager.set_weather("storm", 0.8, 0.0, 3600.0, -4.0, true)
	thunder.stop_all(0.0)
	manager.rain_player.thunder_left = 0
	manager.rain_player._process(0.01)
	check(thunder.pending.size() == 1, "chuva aleatória solicita o mesmo cache")
	manager.set_weather("clear", 0.0, 0.0)
	thunder.stop_all(0.0)
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	scene.set_process(false)
	scene.cutscene.skip()
	var steps: Array = scene._storm_scene()
	var thunder_count := 0
	var flash_index := -1
	var thunder_index := -1
	for i in steps.size():
		if steps[i].do == "flash": flash_index = i
		if steps[i].do == "thunder":
			thunder_count += 1
			thunder_index = i
	check(thunder_count == 1 and thunder_index == flash_index + 2, "temporal tem um trovão junto ao flash e shake")
	scene.cutscene.start(scene, [steps[flash_index], steps[thunder_index], {"do": "wait", "t": 10.0}])
	before = thunder.events
	thunder._process(0.29)
	check(thunder.events == before, "flash antecede trovão em 0,3 s")
	thunder._process(0.02)
	check(thunder.events == before + 1, "passo thunder dispara exatamente uma vez")
	scene.cutscene.skip()
	check(thunder.voices[0].playing and thunder.pending.is_empty(), "Esc começa fade suave e cancela pendências")
	await create_timer(0.25).timeout
	check(not thunder.voices[0].playing and not thunder.voices[1].playing, "Esc encerra trovão após fade")
	scene.cutscene.start(scene, [steps[thunder_index], {"do": "wait", "t": 10.0}])
	scene.cutscene.skip()
	before = thunder.events
	thunder._process(1.0)
	check(thunder.events == before, "Esc durante atraso impede trovão tardio")
	thunder.stop_all(0.0)
	thunder.cache = []
	manager.play_thunder()
	thunder._process(0.3)
	thunder._process(0.3)
	thunder.cache = cached
	before = thunder.events
	thunder._process(0.0)
	check(thunder.events == before and thunder.pending.is_empty(), "trovão vencido há mais de 0,5 s à espera do cache é descartado")
	manager.play_thunder()
	thunder._process(0.0)
	manager.play_thunder(0.7, 1.0)
	check(thunder.voices[0].playing and thunder.pending.size() == 1, "trovão tocando e outro pendente antes de sair da cena")
	root.remove_child(scene)
	check(not thunder.voices[0].playing and not thunder.voices[1].playing and thunder.pending.is_empty(), "sair da cena corta trovão e descarta pendências")
	before = thunder.events
	thunder._process(1.0)
	check(thunder.events == before, "nenhum trovão tardio depois de sair da cena")
	scene.queue_free()
	thunder.set_process(true)
	if "--thunder-sample" in OS.get_cmdline_user_args():
		var data := PackedByteArray()
		data.resize(16000 * 12 * 4)
		for part in 2:
			var source: PackedByteArray = cached[part][part].data
			var offset := (3200 if part == 0 else 105600) * 4
			var gain := 0.5 if part == 0 else 0.24
			for i in range(0, source.size(), 2):
				data.encode_s16(offset + i, int(source.decode_s16(i) * gain))
		var sample := AudioStreamWAV.new()
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate = 16000
		sample.stereo = true
		sample.data = data
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/previews/audio"))
		check(sample.save_to_wav("res://docs/previews/audio/trovao-perto-longe.wav") == OK, "amostra de trovões gravada sem reproduzir")

# --- Transições da música (tempo simulado, quadro a quadro) --------------------------------
const FRAME := 1.0 / 60.0
## Maior variação de ganho permitida num quadro de 60 Hz, acima do piso de −40 dB.
const MAX_STEP_DB := 3.0
const FLOOR_DB := -40.0

func music_bus_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))

## Ganho de cada player (0 se parado).
func gains() -> Array:
	var out := []
	for p in manager.players:
		out.append(p.volume_linear if p.playing else 0.0)
	return out

func power_db(g: Array) -> float:
	var sum := 0.0
	for v in g:
		sum += v * v
	return 10.0 * log(maxf(sum, 1e-12)) / log(10.0)

func gain_db(v: float) -> float:
	return linear_to_db(maxf(v, 1e-6))

## Avança o AudioManager sem o relógio real; devolve um registro por quadro.
func simulate(seconds: float) -> Array:
	var trace := []
	for i in roundi(seconds / FRAME):
		manager._process(FRAME)
		trace.append({"gains": gains(), "bus": music_bus_db(), "cutoff": manager.rain_filter.cutoff_hz})
	return trace

func player_of(track: String) -> int:
	for i in manager.players.size():
		if manager.players[i].playing and manager.voice_tracks[i] == track:
			return i
	return -1

## Tempo até o player chegar ao ganho final (duração efetiva da rampa).
func ramp_seconds(trace: Array, index: int, target: float) -> float:
	for i in trace.size():
		if absf(trace[i].gains[index] - target) < 0.0005:
			return (i + 1) * FRAME
	return INF

func max_step(trace: Array, index: int) -> float:
	var worst := 0.0
	for i in range(1, trace.size()):
		var a: float = gain_db(trace[i - 1].gains[index])
		var b: float = gain_db(trace[i].gains[index])
		if maxf(a, b) > FLOOR_DB:
			worst = maxf(worst, absf(b - a))
	return worst

## Crossfade entre faixas diferentes: duração, curva equal-power e potência total
## constante (sem buraco nem salto), com a faixa antiga ainda viva no início.
func check_crossfade(label: String, from_track: String, to_track: String) -> void:
	var a := player_of(from_track)
	var b := player_of(to_track)
	check(a >= 0 and b >= 0 and a != b and manager.active_track == to_track, label + ": as duas faixas soam juntas no início")
	if a < 0 or b < 0 or a == b:
		return
	var trace := simulate(3.0)
	var mid: Dictionary = trace[roundi(manager.CROSSFADE_SECONDS * 0.5 / FRAME) - 1]
	var lowest := 0.0
	var worst_power_step := 0.0
	for i in trace.size():
		var p := power_db(trace[i].gains)
		lowest = minf(lowest, p)
		if i > 0:
			worst_power_step = maxf(worst_power_step, absf(p - power_db(trace[i - 1].gains)))
	var in_s := ramp_seconds(trace, b, 1.0)
	var out_s := ramp_seconds(trace, a, 0.0)
	check(in_s >= 2.0 and in_s <= 3.0 and out_s >= 2.0 and out_s <= 3.0, label + ": crossfade de %.2f s (entrada) / %.2f s (saída)" % [in_s, out_s])
	check(absf(mid.gains[a] - 0.7071) < 0.03 and absf(mid.gains[b] - 0.7071) < 0.03, label + ": curva equal-power (%.3f/%.3f no meio)" % [mid.gains[a], mid.gains[b]])
	check(lowest > -0.1 and worst_power_step < 0.05, label + ": potência total constante (mín. %.3f dB, passo %.3f dB)" % [lowest, worst_power_step])
	check(max_step(trace, b) <= MAX_STEP_DB and max_step(trace, a) <= MAX_STEP_DB, label + ": nenhum salto > %.0f dB por quadro" % MAX_STEP_DB)
	check(not manager.players[a].playing and manager.players[b].playing and not manager.fading, label + ": faixa antiga para só depois do fade")

func reset_music() -> void:
	manager.stop_music(0.0)
	manager.set_calm(false)
	manager.set_weather("clear", 0.0, 0.0)
	manager._update_bus(true)

func test_transitions() -> void:
	manager.set_process(false)
	manager.set_music_enabled(true)
	manager.set_music_volume(0.7)
	reset_music()
	var all_silent := true
	for p in manager.players:
		all_silent = all_silent and not p.playing
	check(all_silent and manager.current_id.is_empty(), "stop_music(0) deixa o pool em silêncio")
	# (b) Abertura: menu entra do silêncio, ~2 s, curva suave, nunca no volume cheio.
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	var m := player_of("menu_evening_at_the_bar")
	check(m >= 0 and manager.players[m].volume_linear < 0.001, "menu começa em silêncio")
	var trace := simulate(2.5)
	var first: float = trace[0].gains[m]
	var fade_in := ramp_seconds(trace, m, 1.0)
	var monotonic := true
	for i in range(1, trace.size()):
		monotonic = monotonic and trace[i].gains[m] >= trace[i - 1].gains[m]
	check(first < 0.01 and fade_in >= 1.8 and fade_in <= 2.3 and monotonic, "fade-in do menu: %.2f s, 1º quadro %.4f, monotônico" % [fade_in, first])
	check(max_step(trace, m) <= MAX_STEP_DB, "fade-in sem saltos > %.0f dB por quadro (máx. %.2f)" % [MAX_STEP_DB, max_step(trace, m)])
	# (a) Troca de cena no mesmo quadro em que a antiga é liberada: menu → vila.
	menu.free()
	var village = load("res://scenes/exploration.tscn").instantiate()
	village.persist_progress = false
	root.add_child(village)
	check_crossfade("menu → vila (cena antiga liberada no mesmo quadro)", "menu_evening_at_the_bar", "vila_spring_morning")
	# (d) Diálogo na vila: arranjo calmo sincronizado, rampa ≥ 0,8 s e soma de ganhos 1.
	var normal := player_of("vila_spring_morning")
	village._begin_dialogue(["Teste de transição"])
	var calm_index := player_of("vila_spring_morning_calm")
	trace = simulate(2.0)
	var calm_s := ramp_seconds(trace, calm_index, 1.0)
	var mid: Dictionary = trace[roundi(manager.ARRANGEMENT_SECONDS * 0.5 / FRAME) - 1]
	var sum: float = mid.gains[normal] + mid.gains[calm_index]
	check(calm_s >= 0.8 and calm_s <= 2.0 and absf(sum - 1.0) < 0.02, "diálogo: arranjo calmo em %.2f s, soma de ganhos %.3f (sinais correlacionados)" % [calm_s, sum])
	village._abort_dialogue()
	trace = simulate(2.0)
	check(ramp_seconds(trace, normal, 1.0) >= 0.8 and manager.active_track == "vila_spring_morning", "fim do diálogo volta ao arranjo normal com rampa ≥ 0,8 s")
	# (g) Pausa: a música continua (só troca para o arranjo calmo), com a árvore pausada.
	village._pause()
	paused = true
	trace = simulate(2.0)
	var audible := true
	for entry in trace:
		var total := 0.0
		for g in entry.gains:
			total += g
		audible = audible and total > 0.98 # arranjos correlacionados: soma de ganhos
	var active: AudioStreamPlayer = manager.players[manager.active_player]
	check(audible and manager.active_track == "vila_spring_morning_calm" and active.playing and not active.stream_paused, "pausar mantém a música tocando (arranjo calmo, sem corte)")
	village._close_modal()
	paused = false
	simulate(2.0)
	# (a) vila → clareira, com a cena antiga liberada no mesmo quadro.
	village.free()
	var clearing = load("res://scenes/restoration.tscn").instantiate()
	clearing.persist_progress = false
	root.add_child(clearing)
	check_crossfade("vila → clareira", "vila_spring_morning", "clareira_firefly_night")
	clearing.cutscene.skip()
	simulate(3.0)
	# (d) Diálogo na clareira: −6 dB no bus com rampa ≥ 0,8 s e passos pequenos.
	var before := music_bus_db()
	clearing._begin_dialogue(["Teste de redução"])
	trace = simulate(1.5)
	var reached := INF
	var worst := 0.0
	for i in trace.size():
		if absf(trace[i].bus - (before - 6.0)) < 0.05 and reached == INF:
			reached = (i + 1) * FRAME
		if i > 0:
			worst = maxf(worst, absf(trace[i].bus - trace[i - 1].bus))
	check(reached >= 0.8 and reached <= 1.3 and worst < 0.2, "diálogo da clareira: −6 dB em %.2f s, passo máx. %.3f dB/quadro" % [reached, worst])
	clearing._abort_dialogue()
	trace = simulate(0.3)
	check(trace[0].bus < before - 5.5 and trace[-1].bus < before - 0.5, "fim do diálogo restaura o ganho devagar (sem salto)")
	simulate(1.5)
	# (d) Chuva instantânea (fade 0): o som ambiente muda na hora, a música desliza.
	before = music_bus_db()
	manager.set_weather("storm", 1.0, 0.0, 1500.0, -8.0)
	trace = simulate(2.0)
	worst = 0.0
	var worst_cut := 0.0
	var cut_reached := INF
	for i in range(1, trace.size()):
		worst = maxf(worst, absf(trace[i].bus - trace[i - 1].bus))
		worst_cut = maxf(worst_cut, absf(log(trace[i].cutoff) - log(trace[i - 1].cutoff)))
		if cut_reached == INF and absf(trace[i].cutoff - 1500.0) < 1.0:
			cut_reached = (i + 1) * FRAME
	check(absf(trace[0].bus - before) < 0.2 and worst < 0.15 and cut_reached >= 0.8, "chuva instantânea abafa a música em rampa (filtro em %.2f s, passo %.3f dB)" % [cut_reached, worst])
	check(worst_cut <= manager.CUTOFF_SLEW * FRAME + 1e-4 and absf(trace[-1].bus - (before - 8.0)) < 0.1, "passa-baixa sem degraus e redução final de 8 dB")
	manager.set_weather("clear", -1.0, 0.0)
	trace = simulate(2.5)
	check(trace[0].bus < before - 7.5 and absf(trace[-1].bus - before) < 0.1, "fim instantâneo da chuva também volta em rampa")
	# (a) clareira → vila.
	clearing.free()
	village = load("res://scenes/exploration.tscn").instantiate()
	village.persist_progress = false
	root.add_child(village)
	check_crossfade("clareira → vila", "clareira_firefly_night", "vila_spring_morning")
	check(manager.resolve_track("storm_rain") == "vila_spring_morning", "storm_rain ausente usa a vila como reserva")
	# Recomeçar/recarregar a mesma cena mantém a faixa sem reiniciar nem refazer fade.
	var keep: AudioStreamPlayer = manager.players[manager.active_player]
	var at := keep.get_playback_position()
	village.free()
	village = load("res://scenes/exploration.tscn").instantiate()
	village.persist_progress = false
	root.add_child(village)
	check(manager.players[manager.active_player] == keep and keep.get_playback_position() >= at - 0.05 and not manager.fading, "recomeçar a cena mantém a música contínua")
	# Faixa nova do Cap. 3: com o arquivo presente, a cena storm a usa, com crossfade igual.
	manager.optional_tracks["storm_rain"] = [manager.TRACKS["clareira_firefly_night"], "vila_spring_morning"]
	village.free()
	var storm = load("res://scenes/storm.tscn").instantiate()
	storm.persist_progress = false
	root.add_child(storm)
	check(manager.current_id == "storm_rain", "Capítulo 3 chuvoso usa storm_rain quando o arquivo existe")
	check_crossfade("vila → Capítulo 3 (storm_rain)", "vila_spring_morning", "storm_rain")
	# (e) Encerramento: festa e créditos com crossfade, sem silêncio.
	storm._gather_party()
	check_crossfade("festa do Cap. 3", "storm_rain", "menu_evening_at_the_bar")
	storm._end_credits()
	check_crossfade("fim dos créditos", "menu_evening_at_the_bar", "vila_spring_morning")
	manager.optional_tracks = manager.OPTIONAL_TRACKS.duplicate(true)
	# Voltar ao menu pela pausa: a vila sai em fade, o menu entra em crossfade.
	storm.free()
	manager.set_weather("clear", -1.0, 0.0)
	menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	check_crossfade("pausa → menu", "vila_spring_morning", "menu_evening_at_the_bar")
	# Pedidos rápidos e opostos: invertem as rampas, nenhum player é cortado com ganho.
	manager.play_music("vila_spring_morning")
	simulate(0.5)
	manager.play_music("clareira_firefly_night")
	simulate(0.3)
	manager.play_music("menu_evening_at_the_bar")
	var cut := false
	var prev := gains()
	for i in roundi(4.0 / FRAME):
		manager._process(FRAME)
		var now := gains()
		for k in now.size():
			if prev[k] > 0.02 and now[k] == 0.0:
				cut = true
		prev = now
	check(not cut and manager.active_track == "menu_evening_at_the_bar" and not manager.fading, "pedidos rápidos convergem sem cortar nenhuma faixa com ganho")
	# (f) Opções: volume e liga/desliga com rampa curta (~0,3 s), sem salto.
	manager.set_music_volume(0.2)
	trace = simulate(0.6)
	reached = INF
	for i in trace.size():
		if absf(trace[i].bus - linear_to_db(0.2)) < 0.01 and reached == INF:
			reached = (i + 1) * FRAME
	check(trace[0].bus > linear_to_db(0.2) + 0.5 and reached >= 0.25 and reached <= 0.4, "volume nas Opções muda em rampa de %.2f s" % reached)
	manager.set_music_enabled(false)
	trace = simulate(0.6)
	check(trace[0].bus > -40.0 and trace[-1].bus < -60.0, "desligar a música faz fade curto até o silêncio")
	manager.set_music_enabled(true)
	trace = simulate(0.6)
	check(trace[0].bus < -20.0 and absf(trace[-1].bus - linear_to_db(0.2)) < 0.01, "religar a música volta em rampa curta")
	# stop_music: saída para o silêncio com fade, nunca corte.
	var last := manager.active_player as int
	manager.stop_music()
	trace = simulate(2.5)
	check(trace[0].gains[last] > 0.9 and ramp_seconds(trace, last, 0.0) >= 1.8 and not manager.players[last].playing, "stop_music sai em fade de ~2 s")
	menu.free()
	await test_same_frame_requests()
	test_loop_seams()
	manager.set_music_volume(0.4)
	manager._update_bus(true)
	manager.set_process(true)

## (c) Emenda do loop decodificada pelo próprio Godot: amostras do fim e do início.
func test_loop_seams() -> void:
	var rate := AudioServer.get_mix_rate()
	for id in manager.TRACKS:
		var stream: AudioStream = load(manager.TRACKS[id])
		var playback: AudioStreamPlayback = stream.instantiate_playback()
		var lead := 0.05
		playback.start(stream.get_length() - lead)
		var count := int(rate * 0.1)
		var frames: PackedVector2Array = playback.mix_audio(1.0, count)
		var seam := int(round(lead * rate))
		# Referência: segunda diferença típica nesta janela (fim + começo da música).
		var d2 := PackedFloat32Array()
		d2.resize(frames.size())
		for i in range(2, frames.size()):
			var v := frames[i] - frames[i - 1] * 2.0 + frames[i - 2]
			d2[i] = maxf(absf(v.x), absf(v.y))
		var sorted := d2.duplicate()
		sorted.sort()
		var reference: float = sorted[int(sorted.size() * 0.995)]
		var at_seam := 0.0
		for i in range(seam - 4, seam + 4):
			at_seam = maxf(at_seam, d2[i])
		var silent := 0
		for i in range(seam, seam + int(rate * 0.01)):
			if frames[i].length() < 1e-5:
				silent += 1
		check(frames.size() == count and at_seam <= maxf(reference * 1.5, 0.05) and silent < 20, "%s: emenda do loop sem estalo nem buraco (2ª dif. %.4f, ref. p99,5 %.4f)" % [id, at_seam, reference])

func audible_count() -> int:
	var n := 0
	for g in gains():
		if g > 0.0005: n += 1
	return n

func free_count() -> int:
	var n := 0
	for p in manager.players:
		if not p.playing: n += 1
	return n

## Regressões da revisão: voz substituída antes do 1º avanço e vários pedidos no mesmo quadro.
func test_same_frame_requests() -> void:
	reset_music()
	manager.play_music("menu_evening_at_the_bar")
	manager.play_music("vila_spring_morning")
	# A faixa do menu foi substituída sem avançar: rampa 0 → 0, nula. Deve liberar o player.
	simulate(FRAME)
	check(player_of("menu_evening_at_the_bar") < 0 and free_count() == manager.PLAYER_COUNT - 1, "voz substituída antes do 1º avanço libera o player")
	simulate(3.0)
	reset_music()
	for id in ["menu_evening_at_the_bar", "vila_spring_morning", "clareira_firefly_night", "menu_evening_at_the_bar"]:
		manager.play_music(id)
	check(not manager.pending, "4 pedidos no mesmo quadro não ficam pendentes")
	simulate(3.0)
	check(manager.active_track == "menu_evening_at_the_bar" and audible_count() == 1 and free_count() == manager.PLAYER_COUNT - 1 and not manager.fading, "4 pedidos no mesmo quadro: 1 voz audível (a última faixa) e as outras livres")
	# Três faixas audíveis de verdade + um quarto pedido: espera e converge para o último.
	reset_music()
	manager.play_music("menu_evening_at_the_bar")
	simulate(2.5)
	manager.play_music("vila_spring_morning")
	simulate(0.5)
	manager.play_music("clareira_firefly_night")
	simulate(0.5)
	manager.play_music("vila_spring_morning_calm")
	manager.play_music("menu_evening_at_the_bar")
	simulate(6.0)
	check(manager.active_track == "menu_evening_at_the_bar" and audible_count() == 1 and not manager.pending and not manager.fading, "pedidos durante três faixas sobrepostas convergem para o último")
	# Carregar o Capítulo 3 (storm_rain ausente → reserva) toca música de fato.
	reset_music()
	manager.optional_tracks = manager.OPTIONAL_TRACKS.duplicate(true)
	var storm = load("res://scenes/storm.tscn").instantiate()
	storm.persist_progress = false
	root.add_child(storm)
	await process_frame
	simulate(3.0)
	var playing: AudioStreamPlayer = manager.players[manager.active_player]
	check(manager.current_id == "vila_spring_morning" and playing.playing and playing.volume_linear > 0.99 and playing.stream != null, "carregar storm.tscn toca música (reserva da vila: %s)" % manager.active_track)
	storm.free()
	manager.set_weather("clear", -1.0, 0.0)
	reset_music()
