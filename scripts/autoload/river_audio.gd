extends "res://scripts/autoload/rain_audio.gd"
## Reutiliza o buffer limitado e o ciclo start/stop da chuva; síntese própria de correnteza.
var brightness := 0.5
var pollution := 0.0
var pan := 0.0
var flow_time := 0.0
var bubble_phase := 0.0
var bubble_age := 1.0
var bubble_next := 0
var bubble_frequency := 320.0

func render_frames(count: int) -> PackedVector2Array:
	var started := Time.get_ticks_usec()
	var frames := PackedVector2Array()
	frames.resize(count)
	var stereo := Vector2(sqrt((1.0 - pan) * 0.5), sqrt((1.0 + pan) * 0.5))
	for i in count:
		var white := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		low = low * 0.94 + white * 0.06
		brown = brown * 0.995 + white * 0.005
		flow_time += 1.0 / RATE
		var modulation := 0.8 + 0.12 * sin(flow_time * 1.7) + 0.08 * sin(flow_time * 0.63)
		var bright := brightness * (1.0 - pollution * 0.65)
		var sample := (low.x + low.y) * 0.8 + (brown.x + brown.y) * 2.1 + (white.x + white.y) * bright * 0.07
		bubble_next -= 1
		if bubble_next <= 0:
			bubble_next = int(RATE * rng.randf_range(0.08, 0.45))
			bubble_age = 0.0
			bubble_phase = 0.0
			bubble_frequency = rng.randf_range(200.0, 650.0) * (1.0 - pollution * 0.4)
		if bubble_age < 0.16:
			bubble_phase += TAU * bubble_frequency * (1.0 - bubble_age * 3.0) / RATE
			sample += sin(bubble_phase) * sin(PI * bubble_age / 0.16) * 0.055 * (1.0 + pollution)
			bubble_age += 1.0 / RATE
		var attack := 1.0
		if attack_remaining > 0:
			attack = 1.0 - float(attack_remaining) / (RATE * 0.04)
			attack_remaining -= 1
		frames[i] = stereo * sample * modulation * attack
	generated_frames += count
	synthesis_usec += Time.get_ticks_usec() - started
	return frames
