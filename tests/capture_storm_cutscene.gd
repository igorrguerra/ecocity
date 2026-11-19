extends SceneTree
## Quadros da cena do temporal (fim do capítulo 2) em momentos fixos da animação.
## Rode FORA da tela, por exemplo:
##   godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_storm_cutscene.gd -- --out=docs/previews/cutscene-chuva --prefix=depois
## O relógio da cena avança 1/60 s por quadro desenhado, então os tempos batem entre versões.
const SOLUTION = preload("res://tests/campaign_solution.gd")
const MOMENTS := [[1.6, "1-inicio-da-chuva"], [3.27, "2-relampago"], [6.4, "3-respingos-pocas"], [9.0, "4-limpeza-corrego"], [12.6, "5-indo-aos-canteiros"], [15.2, "6-mudas-balancam"], [18.0, "7-fim-da-chuva"], [21.4, "8-fim"]]

func _init() -> void:
	call_deferred("run")

func arg(name: String, fallback: String) -> String:
	for item in OS.get_cmdline_user_args():
		if item.begins_with("--" + name + "="):
			return item.split("=", true, 1)[1]
	return fallback

func run() -> void:
	var out := arg("out", "user://cutscene-chuva")
	var prefix := arg("prefix", "depois")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out) if out.begins_with("res://") or out.begins_with("user://") else out)
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	if scene.cutscene_active(): scene.cutscene.skip()
	var task: RestorationTask = scene.recovery
	task.begin()
	for index in SOLUTION.SAMPLES: task.sample(index)
	task.accuse("cano")
	task.close_valve()
	task.place_barrier(0)
	task.place_barrier(1)
	for id in RestorationTask.DEBRIS: task.collect(id)
	task.repair_cistern()
	task.install(SOLUTION.IRRIGATION)
	for i in range(4):
		task.prepare(i)
		task.sow(i, RestorationTask.SPECIES[i])
		if task.water == 0: task.refill()
		task.plant(i)
	scene._sync_world()
	scene.world.queue_redraw()
	scene.player_position = scene.lia_position + Vector2(-40, 30)
	scene.toast_time = 0
	for i in 20:
		scene._process(1.0 / 60.0)
		await process_frame
	scene.set_process(false)
	scene.play_cutscene(scene._storm_scene())
	var clock := 0.0
	var next := 0
	var frames := 0
	while scene.cutscene_active() and next < MOMENTS.size() and frames < 60 * 60:
		if not scene.dialogue.is_empty():
			# Falas não contam no relógio: avança direto.
			scene._finish_typing()
			scene._advance_dialogue()
			scene._process(1.0 / 60.0)
			await process_frame
			continue
		scene._process(1.0 / 60.0)
		clock += 1.0 / 60.0
		frames += 1
		await process_frame
		if clock >= float(MOMENTS[next][0]) - 0.0001:
			await RenderingServer.frame_post_draw
			var path := "%s/%s-%s.png" % [out, prefix, MOMENTS[next][1]]
			root.get_texture().get_image().save_png(path)
			print("captura: ", path, " (t=%.2f s)" % clock)
			next += 1
	scene.queue_free()
	await process_frame
	quit()
