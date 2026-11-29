extends Node
## Síntese original preparada fora da thread principal, nunca durante o disparo.
## Três variantes, cada uma com versão próxima (crack) e distante (grave).
## Duas vozes fixas; ganho máximo de 0,5 por voz mantém a soma abaixo de 0,88.
const RATE := 16000
const SECONDS := 5.4
var cache: Array = []
var worker := Thread.new()
var synthesis_usec := 0
var play_usec := 0
var events := 0
var next_variant := 0
var pending: Array = []
var voices: Array[AudioStreamPlayer] = []
var fades: Array = [null, null]
var manager: Node
## Evento vencido há mais que isso (cache ainda não pronto, vozes ocupadas) é
## descartado: tocaria fora de sincronia com o relâmpago.
const STALE_SECONDS := 0.5

func _ready() -> void:
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Ambience"
		add_child(player)
		voices.append(player)
	worker.start(_build_cache)

func _build_cache() -> Dictionary:
	var started := Time.get_ticks_usec()
	var result: Array = []
	for variant in 3:
		result.append([synthesize(variant, false), synthesize(variant, true)])
	return {"streams": result, "usec": Time.get_ticks_usec() - started}

static func synthesize(variant: int, distant: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 84931 + variant * 571
	var data := PackedByteArray()
	var count := int(RATE * SECONDS)
	data.resize(count * 4)
	var brown := 0.0
	var low := 0.0
	var side := 0.0
	var dc := 0.0
	var cutoff := 110.0 if distant else 340.0
	var alpha := 1.0 - exp(-TAU * cutoff / RATE)
	for i in count:
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		brown = brown * 0.985 + white * 0.15
		low += alpha * (brown - low)
		dc += 0.002 * (low - dc)
		side += alpha * (rng.randf_range(-1.0, 1.0) * 0.12 - side)
		var swell := 0.55 + 0.25 * sin(t * 8.1 + variant) + 0.20 * sin(t * 13.7)
		var attack := minf(1.0, t / (0.3 if distant else 0.035))
		var tail := exp(-t * 0.53) * minf(1.0, (SECONDS - t) / 0.65)
		var rumble := (low - dc) * 5.0 * swell * attack * tail
		var crack := 0.0 if distant else white * 0.85 * exp(-t * 38.0) * minf(1.0, t / 0.002)
		for channel in 2:
			var sample := tanh(rumble + crack + side * tail * attack * (0.35 if channel == 0 else -0.35)) * 0.88
			data.encode_s16(i * 4 + channel * 2, int(sample * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = true
	wav.data = data
	return wav

func request(intensity := 1.0, distance := 0.0) -> void:
	# Distância normalizada: atraso de até 0,6 s, menos ganho e sem crack >= 0,65.
	var started := Time.get_ticks_usec()
	if manager.general_sound and manager.ambience_volume > 0.0 and intensity > 0.0:
		if pending.size() < 2:
			pending.append({"gain": clampf(intensity, 0.0, 1.0), "distance": clampf(distance, 0.0, 1.0), "delay": clampf(distance, 0.0, 1.0) * 0.6})
	play_usec += Time.get_ticks_usec() - started

func _process(delta: float) -> void:
	if cache.is_empty() and worker.is_started() and not worker.is_alive():
		# Só recolhe o resultado concluído; não espera pela síntese no quadro.
		_store_result(worker.wait_to_finish())
	if not manager.general_sound or manager.ambience_volume <= 0.0:
		stop_all(0.0)
		return
	for event in pending.duplicate():
		event.delay -= delta
		if event.delay < -STALE_SECONDS:
			pending.erase(event)
			continue
		if event.delay > 0.0 or cache.is_empty():
			continue
		var slot := -1
		for i in voices.size():
			if not voices[i].playing:
				slot = i
				break
		if slot < 0:
			continue
		var player := voices[slot]
		player.stream = cache[next_variant][1 if event.distance >= 0.65 else 0]
		next_variant = (next_variant + 1) % cache.size()
		player.volume_linear = event.gain * lerpf(0.5, 0.24, event.distance)
		player.play()
		events += 1
		pending.erase(event)

func stop_all(seconds := 0.15) -> void:
	pending.clear()
	for i in voices.size():
		var player := voices[i]
		if fades[i] != null and fades[i].is_valid():
			if seconds > 0.0: continue
			fades[i].kill()
		if seconds <= 0.0:
			player.stop()
		elif player.playing:
			fades[i] = create_tween()
			fades[i].tween_property(player, "volume_linear", 0.0, seconds)
			fades[i].tween_callback(player.stop)

func _store_result(result) -> void:
	if cache.is_empty() and result is Dictionary and result.has("streams"):
		cache = result.streams
		synthesis_usec = result.usec

func _exit_tree() -> void:
	if worker.is_started():
		_store_result(worker.wait_to_finish())
	stop_all(0.0)
