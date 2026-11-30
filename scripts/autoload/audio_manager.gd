extends Node
const ThunderAudio = preload("res://scripts/autoload/thunder_audio.gd")
const RainAudio = preload("res://scripts/autoload/rain_audio.gd")
const EnvironmentAudio = preload("res://scripts/autoload/environment_audio.gd")
const TestStorage = preload("res://scripts/autoload/test_storage.gd")
const MusicFade = preload("res://scripts/autoload/music_fade.gd")
## Música independente do save da campanha. Nada na música começa, para ou troca de
## repente: um pool de players vive neste autoload (sobrevive a qualquer troca de cena,
## mesmo quando a cena antiga é liberada no mesmo quadro) e cada player tem uma rampa
## de ganho própria (MusicFade), avançada no _process — que roda com a árvore pausada.
const TRACKS := {
	"menu_evening_at_the_bar": "res://assets/audio/music/menu_evening_at_the_bar.ogg",
	"vila_spring_morning": "res://assets/audio/music/vila_spring_morning.ogg",
	"vila_spring_morning_calm": "res://assets/audio/music/vila_spring_morning_calm.ogg",
	"clareira_firefly_night": "res://assets/audio/music/clareira_firefly_night.ogg",
}
## Faixas previstas que ainda podem não existir: id → [caminho, faixa de reserva].
## Assim que o arquivo for adicionado (e importado com loop), a cena passa a usá-lo.
const OPTIONAL_TRACKS := {
	"storm_rain": ["res://assets/audio/music/storm_rain.ogg", "vila_spring_morning"],
}
const CROSSFADE_SECONDS := 2.5    # faixas diferentes (troca de cena, festa, créditos): equal-power
const FADE_IN_SECONDS := 2.0      # entrada a partir do silêncio (abertura do jogo/menu)
const FADE_OUT_SECONDS := 2.0     # stop_music: saída para o silêncio
const ARRANGEMENT_SECONDS := 1.5  # vila ↔ arranjo calmo (mesma música, posição sincronizada)
const VOLUME_RAMP_SECONDS := 0.3  # volume e liga/desliga nas Opções
const CALM_DUCK_DB := -6.0        # diálogos/modais/pausa em faixas sem arranjo calmo
const DUCK_SLEW_DB := 6.0         # dB/s: −6 dB levam 1 s; nenhuma redução salta
const CUTOFF_SLEW := 3.0          # ln(Hz)/s: varrer 20 kHz → 1,2 kHz leva ~0,9 s; → 600 Hz, ~1,2 s
const OPEN_CUTOFF := 20000.0
const PLAYER_COUNT := 3
var _settings_path := "user://settings.cfg"
var _isolated_settings_path := ""
var settings_path: String:
	get:
		return _isolated_settings_path if not _isolated_settings_path.is_empty() else _settings_path
	set(value):
		# Um teste não pode escapar do isolamento ao tentar restaurar/trocar o caminho.
		if _isolated_settings_path.is_empty():
			_settings_path = value
var music_volume := 0.7
var music_enabled := true
var current_id := ""
var active_track := ""
var calm := false
var players: Array[AudioStreamPlayer] = []
## Rampa de ganho e faixa carregada de cada player (mesmo índice de `players`).
var voices: Array = []
var voice_tracks: PackedStringArray = []
var active_player := 0
## Pedido aguardando um player livre (só com três faixas sobrepostas ao mesmo tempo).
var pending := false
## Há alguma rampa de música em andamento.
var fading: bool:
	get:
		for voice in voices:
			if voice.active():
				return true
		return pending
## Faixas opcionais configuráveis (os testes apontam para arquivos existentes).
var optional_tracks := OPTIONAL_TRACKS.duplicate(true)
## Ganho do usuário (volume × ligado) e saídas suavizadas do bus Music.
var user_gain := MusicFade.new()
var bus_duck_db := 0.0
var bus_log_cutoff := log(OPEN_CUTOFF)
var ambience_volume := 0.7
var thunder_audio: ThunderAudio
var rain_player: RainAudio
var rain_filter: AudioEffectLowPassFilter
var rain_effect_index := -1
var weather := "clear"
var rain_amount := 0.0
var rain_target := 0.0
var rain_speed := 0.8
var rain_cutoff := 3600.0
var rain_duck_db := -4.0
var general_sound := true
var environment: EnvironmentAudio

func _init() -> void:
	if TestStorage.is_test_run():
		_isolated_settings_path = TestStorage.unique_path("settings", ".cfg")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Também funciona com AudioServer Dummy, sem depender de um dispositivo físico.
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_linear = 0.0
		add_child(player)
		players.append(player)
		voices.append(MusicFade.new())
		voice_tracks.append("")
	if AudioServer.get_bus_index("Ambience") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Ambience")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var music_bus := AudioServer.get_bus_index("Music")
	for index in AudioServer.get_bus_effect_count(music_bus):
		if AudioServer.get_bus_effect(music_bus, index) is AudioEffectLowPassFilter:
			rain_effect_index = index
			rain_filter = AudioServer.get_bus_effect(music_bus, index)
			break
	if rain_filter == null:
		rain_filter = AudioEffectLowPassFilter.new()
		rain_effect_index = AudioServer.get_bus_effect_count(music_bus)
		AudioServer.add_bus_effect(music_bus, rain_filter)
	thunder_audio = ThunderAudio.new()
	thunder_audio.manager = self
	add_child(thunder_audio)
	rain_player = RainAudio.new()
	rain_player.thunder_requested.connect(play_thunder)
	add_child(rain_player)
	environment = EnvironmentAudio.new()
	environment.manager = self
	add_child(environment)
	general_sound = GameState.sound_enabled
	load_settings()
	_apply_rain()

func _process(delta: float) -> void:
	if general_sound != GameState.sound_enabled:
		general_sound = GameState.sound_enabled
		_update_ambience_bus()
		_sync_rain_player()
	if rain_amount != rain_target:
		rain_amount = move_toward(rain_amount, rain_target, rain_speed * delta)
		_apply_rain()
	_advance_music(delta)
	_apply_bus(delta)

func follow_environment(scene: Node) -> void:
	environment.follow(scene)

## Clima reutilizável: drizzle/rain/storm são presets de intensidade 0,3/0,65/1.
## A música continua inteligível por padrão; cutscenes podem pedir cutoff=1200, duck=-8.
## A chuva (som ambiente) pode mudar na hora (fade_s = 0); o efeito na música — filtro e
## redução — sempre desliza, limitado por DUCK_SLEW_DB e CUTOFF_SLEW.
func set_weather(kind: String, intensity := -1.0, fade_s := 1.25, cutoff_hz := 3600.0, music_db := -4.0, thunder := false) -> void:
	if kind not in ["clear", "rain", "drizzle", "storm"]:
		push_warning("Clima desconhecido: " + kind)
		return
	weather = kind
	# Limpar o clima preserva o tratamento vigente até a intensidade chegar a zero.
	if kind != "clear":
		rain_cutoff = clampf(cutoff_hz, 600.0, 18000.0)
		rain_duck_db = clampf(music_db, -16.0, 0.0)
	rain_player.thunder_enabled = thunder
	var presets := {"clear": 0.0, "drizzle": 0.3, "rain": 0.65, "storm": 1.0}
	rain_target = 0.0 if kind == "clear" else clampf(float(presets[kind]) if intensity < 0.0 else intensity, 0.0, 1.0)
	rain_speed = absf(rain_target - rain_amount) / maxf(0.01, fade_s)
	if fade_s <= 0.0:
		rain_amount = rain_target
	_apply_rain()
	_update_music()

func set_rain(on: bool) -> void:
	var destination := 1.0 if on else 0.0
	set_weather("rain" if on else "clear", 1.0, absf(destination - rain_amount) / 0.8, 1200.0, -8.0)

func _apply_rain() -> void:
	rain_player.intensity = maxf(rain_amount, 0.05)
	rain_player.volume_linear = rain_amount * 0.8
	_sync_rain_player()
	if _target_track() != active_track:
		_update_music()

func _sync_rain_player() -> void:
	if (rain_target > 0.0 or rain_amount > 0.0) and general_sound and ambience_volume > 0.0:
		rain_player.start_rain()
	else:
		rain_player.stop_rain()

func _update_ambience_bus() -> void:
	var bus := AudioServer.get_bus_index("Ambience")
	AudioServer.set_bus_volume_linear(bus, ambience_volume)
	AudioServer.set_bus_mute(bus, not general_sound)

func set_ambience_volume(value: float) -> void:
	ambience_volume = clampf(value, 0.0, 1.0)
	_update_ambience_bus()
	_sync_rain_player()
	_save_settings()

func _exit_tree() -> void:
	environment.shutdown()
	if not _isolated_settings_path.is_empty() and FileAccess.file_exists(_isolated_settings_path):
		DirAccess.remove_absolute(_isolated_settings_path)
	rain_player.stop_rain()
	rain_player.stream = null
	for player in players:
		player.stop()
		player.stream = null
	if DisplayServer.get_name() == "headless":
		# Dummy libera playbacks na thread de mixagem. No encerramento sem janela,
		# dê uma breve janela para consumir os stops antes de destruir o servidor.
		OS.delay_msec(100)

# --- Faixas -------------------------------------------------------------------------------
func has_track(id: String) -> bool:
	return TRACKS.has(id) or optional_tracks.has(id)

## Faixa que realmente toca para `id`: a opcional, se o arquivo existir, ou a de reserva.
func resolve_track(id: String) -> String:
	if TRACKS.has(id) or not optional_tracks.has(id):
		return id
	var entry: Array = optional_tracks[id]
	return id if ResourceLoader.exists(entry[0]) else resolve_track(entry[1])

func track_path(id: String) -> String:
	return TRACKS[id] if TRACKS.has(id) else optional_tracks[id][0]

func _calm_variant(id: String) -> String:
	return id + "_calm" if TRACKS.has(id + "_calm") else ""

## Arranjos da mesma música (sincronizados): somam ganho, não potência.
func _same_piece(a: String, b: String) -> bool:
	return not a.is_empty() and not b.is_empty() and a.trim_suffix("_calm") == b.trim_suffix("_calm")

func play_music(id: String) -> void:
	if not has_track(id):
		push_warning("Música desconhecida: " + id)
		return
	var resolved := resolve_track(id)
	if current_id == resolved:
		return
	current_id = resolved
	calm = false
	_update_music()
	_update_bus()

## Sai para o silêncio com fade (nunca corta). A próxima play_music entra do silêncio.
func stop_music(seconds := FADE_OUT_SECONDS) -> void:
	current_id = ""
	active_track = ""
	pending = false
	for i in players.size():
		if seconds <= 0.0: # Só para testes/encerramento: limpa o pool já em silêncio.
			voices[i].snap(0.0)
			players[i].volume_linear = 0.0
			players[i].stop()
			players[i].stream = null
			voice_tracks[i] = ""
		elif players[i].playing:
			voices[i].start(0.0, seconds, MusicFade.Shape.SMOOTH)

func set_calm(value: bool) -> void:
	if calm == value:
		return
	calm = value
	_update_music()
	_update_bus()

func _target_track() -> String:
	# Só a chuva que começou altera o arranjo; ligar/desligar no mesmo quadro é neutro.
	var variant := _calm_variant(current_id)
	return variant if (calm or rain_amount > 0.0) and not variant.is_empty() else current_id

func _update_music() -> void:
	if current_id.is_empty():
		return
	var target := _target_track()
	if active_track == target and players[active_player].playing and voices[active_player].to == 1.0:
		pending = false
		return
	_crossfade_to(target)

## Crossfade a partir dos ganhos atuais: pedidos rápidos e opostos apenas invertem as
## rampas (o player que estava saindo volta), sem reiniciar nem cortar nenhuma faixa.
func _crossfade_to(target: String) -> void:
	var previous := active_track if players[active_player].playing else ""
	var index := -1
	for i in players.size():
		if players[i].playing and voice_tracks[i] == target:
			index = i
	if index < 0:
		for i in players.size():
			if i != active_player and (not players[i].playing or _silent_outgoing(i)):
				_release(i)
				index = i
				break
		if index < 0:
			pending = true # Três faixas soando: atende quando a mais antiga terminar de sair.
			return
		var stream: AudioStream = load(track_path(target))
		var position := 0.0
		if _same_piece(previous, target):
			position = fposmod(players[active_player].get_playback_position(), stream.get_length())
		players[index].stream = stream
		voices[index].snap(0.0)
		players[index].volume_linear = 0.0
		players[index].play(position)
		voice_tracks[index] = target
	var audible := false
	for i in players.size():
		if i != index and players[i].playing and voices[i].value > 0.0005:
			audible = true
	var kind := MusicFade.Shape.SMOOTH
	var seconds := FADE_IN_SECONDS
	if audible and _same_piece(previous, target):
		seconds = ARRANGEMENT_SECONDS
	elif audible:
		kind = MusicFade.Shape.EQUAL_POWER
		seconds = CROSSFADE_SECONDS
	for i in players.size():
		if i == index:
			voices[i].start(1.0, seconds, kind)
		elif players[i].playing:
			voices[i].start(0.0, seconds, kind)
	active_player = index
	active_track = target
	pending = false

## Player que saiu de cena e já está em silêncio, com ou sem rampa ativa (uma voz
## substituída antes do primeiro avanço fica numa rampa 0 → 0, que é instantânea).
func _silent_outgoing(i: int) -> bool:
	var voice = voices[i]
	return players[i].playing and not voice.active() and voice.to == 0.0 and voice.value <= 0.0005 		and (i != active_player or current_id.is_empty())

func _release(i: int) -> void:
	voices[i].snap(0.0)
	players[i].volume_linear = 0.0
	players[i].stop()
	players[i].stream = null
	voice_tracks[i] = ""

func _advance_music(delta: float) -> void:
	var freed := false
	for i in players.size():
		var voice = voices[i]
		if voice.active():
			voice.advance(delta)
			players[i].volume_linear = voice.value
		if _silent_outgoing(i):
			_release(i)
			freed = true
	if freed and pending:
		_update_music()

# --- Bus Music: volume do usuário, redução por diálogo/chuva e passa-baixa ----------------
func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_update_bus()
	_save_settings()

func set_music_enabled(value: bool) -> void:
	music_enabled = value
	_update_bus()
	_save_settings()

func _user_target() -> float:
	return music_volume if music_enabled else 0.0

## Redução desejada agora (dB): −6 dB em diálogo nas faixas sem arranjo calmo; nelas a
## chuva também reduz proporcionalmente à intensidade.
func _duck_target_db() -> float:
	if not _calm_variant(current_id).is_empty():
		return 0.0
	var reduction := CALM_DUCK_DB if calm else 0.0
	return minf(reduction, rain_duck_db * rain_amount)

func _cutoff_target_log() -> float:
	return lerpf(log(OPEN_CUTOFF), log(rain_cutoff), rain_amount)

## Pede a nova meta; `immediate` só para carregar preferências (antes de soar música).
func _update_bus(immediate := false) -> void:
	var target := _user_target()
	if immediate:
		user_gain.snap(target)
		bus_duck_db = _duck_target_db()
		bus_log_cutoff = _cutoff_target_log()
		_apply_bus(0.0)
	elif not is_equal_approx(user_gain.to, target) or not user_gain.active() and not is_equal_approx(user_gain.value, target):
		user_gain.start(target, VOLUME_RAMP_SECONDS, MusicFade.Shape.SMOOTH)

func _apply_bus(delta: float) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		return
	user_gain.advance(delta)
	bus_duck_db = move_toward(bus_duck_db, _duck_target_db(), DUCK_SLEW_DB * delta)
	bus_log_cutoff = move_toward(bus_log_cutoff, _cutoff_target_log(), CUTOFF_SLEW * delta)
	AudioServer.set_bus_volume_linear(bus, user_gain.value * db_to_linear(bus_duck_db))
	var cutoff := exp(bus_log_cutoff)
	if rain_filter != null:
		rain_filter.cutoff_hz = cutoff
		AudioServer.set_bus_effect_enabled(bus, rain_effect_index, cutoff < OPEN_CUTOFF * 0.995)

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		music_volume = clampf(float(config.get_value("audio", "music_volume", 0.7)), 0.0, 1.0)
		music_enabled = bool(config.get_value("audio", "music_enabled", true))
		ambience_volume = clampf(float(config.get_value("audio", "ambience_volume", 0.7)), 0.0, 1.0)
	_update_bus(true)
	_update_ambience_bus()
	_sync_rain_player()

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "ambience_volume", ambience_volume)
	var error := config.save(settings_path)
	if error != OK:
		push_warning("Não foi possível salvar as preferências de música: %s" % error)

## Intensidade e distância normalizadas; respeita o volume do ambiente.
func play_thunder(intensity := 1.0, distance := 0.0) -> void:
	general_sound = GameState.sound_enabled
	_update_ambience_bus()
	thunder_audio.request(intensity, distance)

func stop_thunder(fade_s := 0.15) -> void:
	thunder_audio.stop_all(fade_s)
