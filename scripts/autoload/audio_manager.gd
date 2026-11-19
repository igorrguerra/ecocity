extends Node
## Música independente do save da campanha. Dois players, fades lineares e loops importados.
const TRACKS := {
	"menu_evening_at_the_bar": "res://assets/audio/music/menu_evening_at_the_bar.ogg",
	"vila_spring_morning": "res://assets/audio/music/vila_spring_morning.ogg",
	"vila_spring_morning_calm": "res://assets/audio/music/vila_spring_morning_calm.ogg",
	"clareira_firefly_night": "res://assets/audio/music/clareira_firefly_night.ogg",
}
const FADE_SECONDS := 1.2
var settings_path := "user://settings.cfg"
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
	load_settings()

func _exit_tree() -> void:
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
	return "vila_spring_morning_calm" if calm and current_id == "vila_spring_morning" else current_id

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
	if calm and current_id != "vila_spring_morning":
		target *= db_to_linear(-6.0)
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
	_update_bus(true)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "music_enabled", music_enabled)
	var error := config.save(settings_path)
	if error != OK:
		push_warning("Não foi possível salvar as preferências de música: %s" % error)
