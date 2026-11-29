extends RefCounted
## Sons originais, PCM estéreo a 16 kHz; envelopes zerados nas duas bordas.
const RATE := 16000

static func bird(species: int, rng: RandomNumberGenerator, pan: float) -> PackedVector2Array:
	var frames := PackedVector2Array()
	frames.resize(RATE)
	var pulses := 2 + species
	var phase := 0.0
	var base := rng.randf_range(1700.0, 2200.0) + species * 160.0
	var spread := rng.randf_range(350.0, 850.0)
	var stereo := Vector2(sqrt((1.0 - pan) * 0.5), sqrt((1.0 + pan) * 0.5))
	for i in frames.size():
		var t := float(i) / RATE
		var pulse := fposmod(t * pulses, 1.0)
		var frequency := base + spread * (pulse if species % 2 == 0 else 1.0 - pulse)
		frequency += sin(t * TAU * (12.0 + species * 8)) * (70.0 if species < 2 else 230.0)
		phase += TAU * frequency / RATE
		var envelope := pow(sin(PI * clampf(pulse / 0.68, 0.0, 1.0)), 2.0) if pulse < 0.68 else 0.0
		envelope *= sin(PI * t) * 0.23
		frames[i] = stereo * envelope * (sin(phase) + 0.13 * sin(phase * 2.0))
	return frames

## Superfícies de passo conhecidas. As molhadas (chuva) são mais graves, com um
## chapinhado leve; "puddle" é o splash curto de pisar numa poça visível.
const STEP_SURFACES := ["grass", "dirt", "wood", "sand", "water", "wet_grass", "mud", "wet_sand", "puddle"]

static func step(surface: String, rng: RandomNumberGenerator) -> PackedVector2Array:
	var frames := PackedVector2Array()
	frames.resize(int(RATE * (0.2 if surface == "puddle" else 0.18 if surface in ["wet_grass", "mud", "wet_sand"] else 0.16)))
	var filtered := 0.0
	var dull := 0.0
	var tone := rng.randf_range(145.0, 200.0)
	var squelch := rng.randf_range(520.0, 760.0)
	for i in frames.size():
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		filtered = filtered * 0.78 + white * 0.22
		dull = dull * 0.93 + white * 0.07 # Passa-baixa mais forte: pisada encharcada, grave.
		var envelope := sin(PI * float(i) / (frames.size() - 1)) * exp(-t * 26.0)
		# Chapinhado: um pouco depois do toque, ruído agudo curto com um "plic" descendente.
		var splash := exp(-maxf(t - 0.025, 0.0) * 55.0) * (1.0 if t > 0.02 else t / 0.02)
		var sample := filtered * 0.45
		match surface:
			"dirt": sample = white * 0.22 + filtered * 0.28
			"wood": sample = sin(TAU * tone * t) * 0.24 + sin(TAU * tone * 2.7 * t) * 0.07 + filtered * 0.13
			"sand": sample = white * 0.13 + filtered * 0.13
			"water": sample = white * 0.15 + sin(TAU * (360.0 * t - 550.0 * t * t)) * 0.14
			"wet_grass": sample = dull * 1.2 + filtered * 0.12 + splash * (white * 0.07 + sin(TAU * (squelch * t - 900.0 * t * t)) * 0.05)
			"mud": sample = dull * 1.3 + sin(TAU * tone * 0.55 * t) * 0.12 + splash * (filtered * 0.2 + sin(TAU * (squelch * 0.7 * t - 700.0 * t * t)) * 0.07)
			"wet_sand": sample = dull * 0.9 + white * 0.05 + splash * white * 0.08
			"puddle":
				var drop := exp(-maxf(t - 0.012, 0.0) * 30.0)
				sample = dull * 0.7 + drop * (white * 0.2 + sin(TAU * (squelch * 1.2 * t - 1600.0 * t * t)) * 0.1)
				envelope = sin(PI * float(i) / (frames.size() - 1)) * exp(-t * 16.0)
		frames[i] = Vector2.ONE * sample * envelope
	return frames

static func wav(frames: PackedVector2Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(frames.size() * 4)
	for i in frames.size():
		data.encode_s16(i * 4, int(clampf(frames[i].x, -1.0, 1.0) * 32767))
		data.encode_s16(i * 4 + 2, int(clampf(frames[i].y, -1.0, 1.0) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = true
	stream.data = data
	return stream
