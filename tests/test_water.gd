extends SceneTree
## Água animada: camadas próprias, relógio avançando e cenário estático em cache.
var failures := 0

func _init() -> void:
	call_deferred("run")

func run() -> void:
	await village()
	await clearing()
	await irrigation()
	print("ÁGUA: %d falha(s)" % failures)
	quit(1 if failures > 0 else 0)

func village() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	await process_frame
	var world: VillageWorld = scene.world
	var river: WaterSurface = world.river_water
	check(is_instance_valid(river) and river.get_parent() == world.water_layer, "rio da vila tem camada de água própria")
	check(Rect2(river.position, river.size) == VillageWorld.RIVER, "camada cobre exatamente o rio")
	check(river.material is ShaderMaterial and (river.material as ShaderMaterial).shader == WaterSurface.FLOW_SHADER, "rio usa o shader de correnteza")
	check(world.water_layer.get_index() < world.water_overlay.get_index(), "ponte (WaterOverlay) fica acima da água")
	check(world.water_layer.z_index == 0 and world.z_index < scene.prop_layer.z_index + 1, "água fica abaixo de objetos e personagens")
	var world_draws := [0]
	var overlay_draws := [0]
	world.draw.connect(func() -> void: world_draws[0] += 1)
	world.water_overlay.draw.connect(func() -> void: overlay_draws[0] += 1)
	var start: float = river.get_param("flow_time")
	for i in range(120):
		scene.player_position = Vector2(920 + sin(i * 0.05) * 40, 500)
		await process_frame
	var later: float = river.get_param("flow_time")
	check(later > start + 0.5, "relógio da correnteza avança (%.2f → %.2f s)" % [start, later])
	check(world_draws[0] == 0, "cenário estático não redesenha em 120 quadros (%d)" % world_draws[0])
	check(overlay_draws[0] == 0, "ponte não redesenha em 120 quadros (%d)" % overlay_draws[0])
	check(river.get_param("shadow_band").x < 0, "sem ponte: sem sombra no rio")
	world.bridge_built = true
	world.queue_redraw()
	await process_frame
	await process_frame
	check(world_draws[0] == 1 and overlay_draws[0] == 1, "mudança da missão redesenha cenário e ponte uma vez")
	check(river.get_param("shadow_band").x > 0 and river.get_param("obstacle_a").z > 0, "ponte construída: espuma nas pilastras e sombra")
	for i in range(30): await process_frame
	check(world_draws[0] == 1, "depois da ponte, o cenário volta ao cache")
	scene.queue_free()
	await process_frame

func clearing() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	await process_frame
	var world: RestorationWorld = scene.world
	check(world.stream_waters.size() == RestorationWorld.STREAMS.size(), "córrego tem camada animada por trecho")
	check(is_instance_valid(world.wetland_water) and Rect2(world.wetland_water.position, world.wetland_water.size) == RestorationWorld.WETLAND, "brejo / ponto de água tem superfície animada")
	check(is_instance_valid(world.pond_water), "lago tem superfície animada")
	check(not world.repaired and world.cistern_water.get_param("alive") == 0.0 and not world.cistern_water.animated, "cisterna sem conserto: água parada e turva")
	check(not world.tap_water.visible, "torneira seca antes do conserto")
	check(world.cistern_water.z_index > int(RestorationWorld.CISTERN.y) + 5 and not world.cistern_water.z_as_relative, "água da cisterna desenha logo acima da cisterna")
	world.update_cistern(true)
	check(world.cistern_water.get_param("alive") == 1.0 and world.cistern_water.animated and world.tap_water.visible, "cisterna reparada: água viva e torneira correndo")
	var before: float = world.wetland_water.get_param("flow_time")
	for i in range(30): await process_frame
	check(world.wetland_water.get_param("flow_time") > before, "margem ondula com o tempo")
	world.pollution = 0.25
	world.queue_redraw()
	await process_frame
	await process_frame
	check(is_equal_approx(world.stream_waters[0].get_param("pollution"), 0.25), "poluição do córrego chega ao shader")
	scene.queue_free()
	await process_frame

func irrigation() -> void:
	var planner := IrrigationPlanner.new()
	planner.recovery = RestorationTask.new()
	root.add_child(planner)
	await process_frame
	planner._test()
	var cells: int = planner.wet_cells.size()
	check(cells > 0, "teste abre a cisterna")
	var draws := [0]
	planner.draw.connect(func() -> void: draws[0] += 1)
	planner._process(IrrigationPlanner.CELL_TIME * cells + 0.49)
	check(planner.testing, "temporização lógica mantida (0,12 s por célula + 0,5 s)")
	planner._process(0.02)
	check(not planner.testing, "teste termina no tempo previsto")
	# O fim do teste já deixa um redesenho pendente: descarta-o antes de medir,
	# para que só o processamento contínuo do planner conte.
	await process_frame
	await process_frame
	draws[0] = 0
	for i in range(20): await process_frame
	check(draws[0] > 0, "água continua correndo nos canos depois do teste (%d redesenhos)" % draws[0])
	planner.queue_free()
	await process_frame

func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)
