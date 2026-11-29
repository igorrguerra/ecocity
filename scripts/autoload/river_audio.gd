extends "res://scripts/autoload/rain_audio.gd"
## Reutiliza o buffer limitado e o ciclo start/stop da chuva; síntese própria de correnteza.
## Timbre limpo: murmúrio de ruído passa-baixa de dois polos (~750–1300 Hz, conforme
## o brilho), sem rumor sub-grave nem chiado largo, com modulação lenta e gotejos raros.
var brightness := 0.5
var pollution := 0.0
var pan := 0.0
var flow_time := 0.0
var lp1 := Vector2.ZERO
var lp2 := Vector2.ZERO
var rumble := Vector2.ZERO
var babble := 0.0
var bubble_phase := 0.0
var bubble_age := 1.0
var bubble_next := 0
var bubble_frequency := 1200.0

func render_frames(count: int) -> PackedVector2Array:
	var started := Time.get_ticks_usec()
	var frames := PackedVector2Array()
	frames.resize(count)
	var stereo := Vector2(sqrt((1.0 - pan) * 0.5), sqrt((1.0 + pan) * 0.5))
	var bright := brightness * (1.0 - pollution * 0.65)
	var cutoff := lerpf(750.0, 1300.0, clampf(bright, 0.0, 1.0))
	var c := 1.0 - exp(-TAU * cutoff / RATE)
	for i in count:
		var white := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		lp1 += (white - lp1) * c
		lp2 += (lp1 - lp2) * c
		# Remove o rumor abaixo de ~40 Hz: sem "barulho" grave constante.
		rumble = rumble * 0.985 + lp2 * 0.015
		flow_time += 1.0 / RATE
		# Murmúrio: ondulação lenta e um balbucio aleatório bem suave.
		babble = babble * 0.9997 + white.x * 0.0003
		var modulation := 0.78 + 0.12 * sin(flow_time * 1.3) + 0.07 * sin(flow_time * 0.47 + 1.1) + clampf(babble * 6.0, -0.1, 0.1)
		var murmur := (lp2 - rumble) * 0.85
		var sample := (murmur.x + murmur.y * 0.35) * modulation
		var sample_r := (murmur.y + murmur.x * 0.35) * modulation
		bubble_next -= 1
		if bubble_next <= 0:
			bubble_next = int(RATE * rng.randf_range(0.6, 2.4) * (1.0 - pollution * 0.5))
			bubble_age = 0.0
			bubble_phase = 0.0
			bubble_frequency = rng.randf_range(900.0, 1700.0) * (1.0 - pollution * 0.5)
		if bubble_age < 0.045:
			# Gotejo discreto: tom curto que sobe, como gota caindo na corrente.
			bubble_phase += TAU * bubble_frequency * (1.0 + bubble_age * 8.0) / RATE
			var drip := sin(bubble_phase) * sin(PI * bubble_age / 0.045) * 0.015 * (1.0 + pollution)
			sample += drip
			sample_r += drip
			bubble_age += 1.0 / RATE
		var attack := 1.0
		if attack_remaining > 0:
			attack = 1.0 - float(attack_remaining) / (RATE * 0.04)
			attack_remaining -= 1
		frames[i] = Vector2(sample * stereo.x, sample_r * stereo.y) * attack
	generated_frames += count
	synthesis_usec += Time.get_ticks_usec() - started
	return frames
