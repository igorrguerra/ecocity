extends Node
const ThunderAudio = preload("res://scripts/autoload/thunder_audio.gd")
const RainAudio = preload("res://scripts/autoload/rain_audio.gd")
const EnvironmentAudio = preload("res://scripts/autoload/environment_audio.gd")
const TestStorage = preload("res://scripts/autoload/test_storage.gd")
## Música independente do save da campanha. Dois players, fades lineares e loops importados.
const TRACKS := {
	"menu_evening_at_the_bar": "res://assets/audio/music/menu_evening_at_the_bar.ogg",
	"vila_spring_morning": "res://assets/audio/music/vila_spring_morning.ogg",
	"vila_spring_morning_calm": "res://assets/audio/music/vila_spring_morning_calm.ogg",
	"clareira_firefly_night": "res://assets/audio/music/clareira_firefly_night.ogg",
}
const FADE_SECONDS := 1.2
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
var active_player := 0
var fading := false
var fade: Tween
var duck: Tween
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
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_linear = 0.0
		add_child(player)
		players.append(player)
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

func follow_environment(scene: Node) -> void:
	environment.follow(scene)

## Clima reutilizável: drizzle/rain/storm são presets de intensidade 0,3/0,65/1.
## A música continua inteligível por padrão; cutscenes podem pedir cutoff=1200, duck=-8.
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
	var music_bus := AudioServer.get_bus_index("Music")
	rain_filter.cutoff_hz = exp(lerpf(log(20000.0), log(rain_cutoff), rain_amount))
	AudioServer.set_bus_effect_enabled(music_bus, rain_effect_index, rain_amount > 0.001)
	rain_player.intensity = maxf(rain_amount, 0.05)
	rain_player.volume_linear = rain_amount * 0.8
	_sync_rain_player()
	_update_bus(true)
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
	if fade != null and fade.is_valid():
		fade.kill()
	if duck != null and duck.is_valid():
		duck.kill()
	for player in players:
		player.stop()
		player.stream = null
	if DisplayServer.get_name() == "headless":
		# Dummy libera playbacks na thread de mixagem. No encerramento sem janela,
		# dê uma breve janela para consumir os stops antes de destruir o servidor.
		OS.delay_msec(100)

func play_music(id: String) -> void:
	if not TRACKS.has(id):
		push_warning("Música desconhecida: " + id)
		return
	if current_id == id:
		return
	current_id = id
	calm = false
	_update_music()

func set_calm(value: bool) -> void:
	if calm == value:
		return
	calm = value
	_update_music()

func _target_track() -> String:
	# Só a chuva que começou altera o arranjo; ligar/desligar no mesmo quadro é neutro.
	return "vila_spring_morning_calm" if (calm or rain_amount > 0.0) and current_id == "vila_spring_morning" else current_id

func _update_music() -> void:
	_update_bus()
	if current_id.is_empty() or fading:
		return # Conclui o fade em andamento; depois atende ao pedido mais recente, sem cortar áudio.
	var target := _target_track()
	if active_track == target:
		return
	var outgoing := players[active_player]
	var incoming := players[1 - active_player]
	var position := 0.0
	if active_track.begins_with("vila_spring_morning") and target.begins_with("vila_spring_morning"):
		position = outgoing.get_playback_position()
	incoming.stream = load(TRACKS[target])
	incoming.volume_linear = 0.0
	incoming.play(fposmod(position, incoming.stream.get_length()))
	active_player = 1 - active_player
	active_track = target
	fading = true
	fade = create_tween().set_parallel(true)
	fade.tween_property(outgoing, "volume_linear", 0.0, FADE_SECONDS)
	fade.tween_property(incoming, "volume_linear", 1.0, FADE_SECONDS)
	fade.chain().tween_callback(func() -> void:
		outgoing.stop()
		fading = false
		_update_music())

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_update_bus()
	_save_settings()

func set_music_enabled(value: bool) -> void:
	music_enabled = value
	_update_bus()
	_save_settings()

func _update_bus(immediate := false) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		return
	var target := music_volume if music_enabled else 0.0
	var reduction := -6.0 if calm and current_id != "vila_spring_morning" else 0.0
	if current_id != "vila_spring_morning":
		reduction = minf(reduction, rain_duck_db * rain_amount)
	target *= db_to_linear(reduction)
	if duck != null and duck.is_valid():
		duck.kill()
	if immediate:
		AudioServer.set_bus_volume_linear(bus, target)
	else:
		duck = create_tween()
		duck.tween_method(func(value: float) -> void: AudioServer.set_bus_volume_linear(bus, value), AudioServer.get_bus_volume_linear(bus), target, 0.25)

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
