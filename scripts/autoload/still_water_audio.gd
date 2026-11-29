extends "res://scripts/autoload/rain_audio.gd"
## Água parada (lago, brejo, poças): marolinha lenta batendo na margem e borbulhas raras.
## Reutiliza o buffer limitado e o ciclo start/stop da chuva; sem correnteza nem chiado.
## Só gera frames enquanto tocando: o ambiente para o player quando o ganho chega a zero.
var pan := 0.0
var lap_time := 0.0
var lap_period := 2.6
var lap_amplitude := 0.8
var plip_next := 0
var plip_age := 1.0
var plip_phase := 0.0
var plip_frequency := 700.0
var hiss := Vector2.ZERO

func _ready() -> void:
	super._ready()
	plip_next = int(RATE * rng.randf_range(2.0, 5.0))

func render_frames(count: int) -> PackedVector2Array:
	var started := Time.get_ticks_usec()
	var frames := PackedVector2Array()
	frames.resize(count)
	var stereo := Vector2(sqrt((1.0 - pan) * 0.5), sqrt((1.0 + pan) * 0.5))
	for i in count:
		var white := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		# Banda grave e arredondada (~200 Hz) menos o rumor lento: "chap" abafado, sem chiado.
		low = low * 0.92 + white * 0.08
		brown = brown * 0.996 + white * 0.004
		hiss = hiss * 0.6 + white * 0.4
		lap_time += 1.0 / RATE
		if lap_time >= lap_period:
			lap_time -= lap_period
			lap_period = rng.randf_range(2.2, 4.2)
			lap_amplitude = rng.randf_range(0.45, 1.0)
		# A marola chega rápido e escoa devagar; o resto do ciclo fica quase em silêncio.
		var phase := lap_time / lap_period
		var swell := 0.0
		if phase < 0.55:
			swell = pow(sin(PI * phase / 0.55), 2.0) * (1.0 - phase * 0.8)
		var lap := (low - brown * 0.5) * swell * lap_amplitude * 1.6 + hiss * swell * lap_amplitude * 0.015
		var sample := lap + brown * 0.35
		plip_next -= 1
		if plip_next <= 0:
			plip_next = int(RATE * rng.randf_range(3.5, 9.0))
			plip_age = 0.0
			plip_phase = 0.0
			plip_frequency = rng.randf_range(480.0, 900.0)
		if plip_age < 0.07:
			# Gota/bolha: tom curto que sobe, como uma bolha estourando na superfície.
			plip_phase += TAU * plip_frequency * (1.0 + plip_age * 6.0) / RATE
			sample += Vector2.ONE * sin(plip_phase) * sin(PI * plip_age / 0.07) * 0.06
			plip_age += 1.0 / RATE
		var attack := 1.0
		if attack_remaining > 0:
			attack = 1.0 - float(attack_remaining) / (RATE * 0.04)
			attack_remaining -= 1
		frames[i] = Vector2(sample.x * stereo.x, sample.y * stereo.y) * attack
	generated_frames += count
	synthesis_usec += Time.get_ticks_usec() - started
	return frames
