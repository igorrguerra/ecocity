extends SceneTree
func _init() -> void: call_deferred("run")
func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var baseline_path := "res://tests/benchmark_baseline.gd"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--baseline="): baseline_path = argument.trim_prefix("--baseline=")
	var report := {}
	for variant in ["baseline", "optimized"]:
		var source := baseline_path if variant == "baseline" else "res://scripts/exploration/exploration.gd"
		var scene = load(source).new()
		scene.persist_progress = false
		root.add_child(scene)
		await create_timer(0.3).timeout
		var durations: Array[float] = []
		var previous := Time.get_ticks_usec()
		for i in range(240):
			# Caminhada lateral repetível; entrada humana não participa da medição.
			scene.player_position = Vector2(440 + sin(i * 0.04) * 45, 500)
			await process_frame
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if i > 30:
				durations.append((now - previous) / 1000.0)
			previous = now
		durations.sort()
		var total := 0.0
		for value in durations: total += value
		report[variant] = {"mean_frame_ms": total / durations.size(), "p95_frame_ms": durations[int(durations.size() * 0.95)], "samples": durations.size()}
		scene.queue_free()
		await process_frame
	var file := FileAccess.open("/tmp/ecocity-render-benchmark.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print(JSON.stringify(report))
	quit()
