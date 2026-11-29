extends SceneTree
## Custo de CPU da vila em modo --headless (sem abrir janela): tempo médio de quadro com o
## jogador oscilando na praça (process + montagem dos comandos de desenho) e tempo de um
## redesenho do cenário estático. Roda também no código antigo.
## ECOCITY_TEST_MODE=1 godot --headless --path . -s res://tests/benchmark_vila_viva_cpu.gd -- --health=100
var health_level := 0

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--health="): health_level = int(argument.trim_prefix("--health="))
	call_deferred("run")

func run() -> void:
	var state := root.get_node("GameState")
	state.show_village_intro = false
	state.health_done = VillageHealth.ACHIEVEMENTS.keys() if health_level >= 100 else []
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	for i in 30: await process_frame
	var frames: Array[float] = []
	for i in 300:
		scene.player_position = Vector2(440 + sin(i * 0.04) * 45, 500)
		var t := Time.get_ticks_usec()
		await process_frame
		frames.append((Time.get_ticks_usec() - t) / 1000.0)
	var redraws: Array[float] = []
	for i in 20:
		var t := Time.get_ticks_usec()
		scene.world.queue_redraw()
		await process_frame
		redraws.append((Time.get_ticks_usec() - t) / 1000.0)
	print("CPU ", JSON.stringify({"frame_mean_ms": snappedf(mean(frames), 0.001), "frame_p95_ms": snappedf(p95(frames), 0.001), "static_redraw_frame_ms": snappedf(mean(redraws), 0.001)}))
	scene.queue_free()
	await process_frame
	quit()

func mean(values: Array[float]) -> float:
	var total := 0.0
	for v in values: total += v
	return total / values.size()

func p95(values: Array[float]) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[int(sorted.size() * 0.95)]
