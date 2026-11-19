extends AudioStreamPlayer
## Síntese original contínua: ruído colorido, quatro vozes de gotas e trovão opcional.
## Nenhum asset externo; buffer de um segundo, sem geração quando parado.
const RATE := 16000.0
const VOICES := 4
var rng := RandomNumberGenerator.new()
var low := Vector2.ZERO
var brown := Vector2.ZERO
var wind := 0.8
var wind_target := 0.8
var wind_left := 0
var next_drop := 0
var drop_age := PackedFloat32Array([1, 1, 1, 1])
var drop_duration := PackedFloat32Array([0.1, 0.1, 0.1, 0.1])
var drop_frequency := PackedFloat32Array([400, 500, 600, 700])
var drop_pan := PackedFloat32Array([0, 0, 0, 0])
var voice := 0
var intensity := 1.0
var thunder_enabled := false
var thunder_left := 0
var thunder_age := 10.0
var generated_frames := 0
var peak_buffer_frames := 0
var synthesis_usec := 0
var attack_remaining := 0

func _ready() -> void:
	rng.randomize()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = RATE
	generator.buffer_length = 1.0
	stream = generator
	bus = "Ambience"
	volume_linear = 0.0
	thunder_left = int(RATE * rng.randf_range(35.0, 95.0))
	set_process(false)

func start_rain() -> void:
	if playing:
		return
	attack_remaining = int(RATE * 0.04)
	play()
	_fill_buffer()
	set_process(true)

func stop_rain() -> void:
	stop()
	set_process(false)

func _process(_delta: float) -> void:
	_fill_buffer()

func _fill_buffer(playback = null) -> void:
	# O consumidor pode ser injetado pelos testes; em jogo é sempre o playback nativo.
	if playback == null:
		playback = get_stream_playback()
	if playback == null:
		return
	var count: int = playback.get_frames_available()
	if count <= 0:
		return
	peak_buffer_frames = maxi(peak_buffer_frames, count)
	playback.push_buffer(render_frames(count))

func render_frames(count: int) -> PackedVector2Array:
	var started := Time.get_ticks_usec()
	var frames := PackedVector2Array()
	frames.resize(count)
	for i in count:
		if wind_left <= 0:
			wind_target = rng.randf_range(0.6, 1.0)
			wind_left = int(RATE * rng.randf_range(9.0, 23.0))
		wind_left -= 1
		wind = lerpf(wind, wind_target, 0.000012)
		var white := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		low = low * 0.88 + white * 0.12
		brown = brown * 0.996 + white * 0.004
		# Soma de bandas aproxima ruído rosa; grave lento evita chiado fatigante.
		var sample := (white * 0.10 + low * 0.40 + brown * 1.2) * wind
		next_drop -= 1
		if next_drop <= 0:
			voice = (voice + 1) % VOICES
			drop_age[voice] = 0.0
			drop_duration[voice] = rng.randf_range(0.035, 0.14)
			drop_frequency[voice] = rng.randf_range(900.0, 2700.0) if rng.randf() > 0.15 else rng.randf_range(150.0, 320.0)
			drop_pan[voice] = rng.randf_range(-0.8, 0.8)
			next_drop = int(RATE * rng.randf_range(0.035, 0.28) / maxf(0.3, intensity))
		for j in VOICES:
			if drop_age[j] >= drop_duration[j]:
				continue
			var phase := drop_age[j] / drop_duration[j]
			var envelope := sin(PI * phase) * (1.0 - phase) * 0.065
			var splash := (white.x + white.y) * envelope
			if drop_frequency[j] < 700.0:
				# Pingos graves descem de tom; respingos agudos permanecem ruidosos.
				splash = sin(TAU * drop_frequency[j] * drop_age[j] * (1.0 - phase * 0.25)) * envelope
			sample += Vector2(1.0 - drop_pan[j], 1.0 + drop_pan[j]) * splash
			drop_age[j] += 1.0 / RATE
		if thunder_enabled:
			thunder_left -= 1
			if thunder_left <= 0:
				thunder_age = 0.0
				thunder_left = int(RATE * rng.randf_range(35.0, 95.0))
			if thunder_age < 6.0:
				var envelope := pow(sin(PI * thunder_age / 6.0), 2.0)
				sample += Vector2.ONE * (brown.x + brown.y) * envelope * 0.7
				thunder_age += 1.0 / RATE
		if attack_remaining > 0:
			sample *= 1.0 - float(attack_remaining) / (RATE * 0.04)
			attack_remaining -= 1
		frames[i] = sample
	generated_frames += count
	synthesis_usec += Time.get_ticks_usec() - started
	return frames
