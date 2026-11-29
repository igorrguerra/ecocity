extends SceneTree
## Tempo de quadro da vila (mesma oscilação de tests/benchmark_rendering.gd) em três
## pontos: praça (x = 440), rio e ponte (x = 920) e área sul (x = 640, y = 860).
## Roda também no código antigo. Uso (fora da tela, sem som, save isolado):
## ECOCITY_TEST_MODE=1 godot --path . --windowed --position -10000,-10000 --resolution 1280x720 --audio-driver Dummy -s res://tests/benchmark_vila_viva.gd -- --health=100
var health_level := 0

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--health="): health_level = int(argument.trim_prefix("--health="))
	call_deferred("run")

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	state().show_village_intro = false
	state().health_done = VillageHealth.ACHIEVEMENTS.keys() if health_level >= 100 else []
	var report := {}
	for spot in [["praca", Vector2(440, 500)], ["rio", Vector2(920, 500)], ["sul", Vector2(640, 860)]]:
		var scene = load("res://scenes/exploration.tscn").instantiate()
		scene.persist_progress = false
		root.add_child(scene)
		await create_timer(0.3).timeout
		scene.hud.visible = false
		var durations: Array[float] = []
		var previous := Time.get_ticks_usec()
		for i in range(240):
			scene.player_position = spot[1] + Vector2(sin(i * 0.04) * 45, 0)
			await process_frame
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if i > 30:
				durations.append((now - previous) / 1000.0)
			previous = now
		durations.sort()
		var total := 0.0
		for value in durations: total += value
		report[spot[0]] = {"mean_ms": snappedf(total / durations.size(), 0.001), "p95_ms": snappedf(durations[int(durations.size() * 0.95)], 0.001)}
		scene.queue_free()
		await process_frame
	print("BENCH ", JSON.stringify(report))
	quit()

## Autoload pelo caminho (scripts -s não enxergam o nome global na compilação).
func state() -> Node:
	return root.get_node("GameState")
