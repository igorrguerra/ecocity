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
	var shape: WaterShape = world.river_shape
	check(Rect2(river.position, river.size) == shape.bounds, "camada cobre o contorno orgânico do rio")
	check(river.material is ShaderMaterial and (river.material as ShaderMaterial).shader == WaterSurface.BODY_SHADER, "rio usa o shader de água com máscara")
	var mask: ImageTexture = river.get_param("mask")
	check(mask != null and mask == shape.mask(), "máscara do contorno é gerada uma vez e reaproveitada")
	check(mask.get_width() == int(shape.bounds.size.x / WaterShape.TEXEL), "máscara tem 1 texel a cada %d px" % WaterShape.TEXEL)
	var widths := {}
	for span in shape.spans: widths[span.y - span.x] = true
	check(widths.size() >= 4, "margem é irregular (%d larguras diferentes)" % widths.size())
	water_layout(world, shape, scene)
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
	check(is_instance_valid(world.wetland_water) and Rect2(world.wetland_water.position, world.wetland_water.size) == world.stream_shape.bounds, "córrego e brejo animados no mesmo contorno orgânico")
	check(world.stream_shape.bounds.encloses(RestorationWorld.WETLAND) and world.stream_shape.contains(RestorationWorld.WETLAND.get_center()), "contorno cobre o brejo")
	for stream: Rect2 in RestorationWorld.STREAMS:
		check(not world.can_stand(stream.get_center()), "córrego bloqueia a passagem em " + str(stream.get_center()))
	var mask: Image = world.stream_shape.mask().get_image()
	var probe := (RestorationWorld.WETLAND.get_center() - world.stream_shape.bounds.position) / WaterShape.TEXEL
	var flowing := (Vector2(2240, 400) - world.stream_shape.bounds.position) / WaterShape.TEXEL
	check(mask.get_pixelv(Vector2i(probe)).b < 0.5 and mask.get_pixelv(Vector2i(flowing)).b > 0.5, "máscara: brejo parado, córrego com correnteza")
	check(is_instance_valid(world.pond_water) and world.pond_water.get_param("mask") == world.pond_shape.mask(), "lago tem superfície animada recortada")
	check(not world.can_stand(world.pond_shape.bounds.get_center()), "lago bloqueia a passagem")
	check(world.can_stand(RestorationWorld.POND_PIER.get_center()), "deque do lago pode ser pisado")
	for i in RestorationTask.SAMPLE_Y.size():
		var stake := Vector2(RestorationWorld.SAMPLE_X, RestorationTask.SAMPLE_Y[i])
		check(world.can_stand(stake), "estaca %d continua acessível fora da água" % (i + 1))
	for point: Vector2 in RestorationWorld.BARRIER_POINTS + [RestorationWorld.WATER_POINT]:
		check(world.can_stand(point), "ponto de interação acessível: " + str(point))
	var static_draws := [0]
	var count := func() -> void: static_draws[0] += 1
	world.draw.connect(count)
	world.water_overlay.draw.connect(count)
	for i in range(60):
		scene.player_position = Vector2(2140 + sin(i * 0.1) * 30, 900)
		await process_frame
	check(static_draws[0] == 0, "clareira: cenário e margens não redesenham em 60 quadros (%d)" % static_draws[0])
	world.draw.disconnect(count)
	world.water_overlay.draw.disconnect(count)
	world.barriers_placed.assign([0])
	world.pollution = 0.6
	world.queue_redraw()
	await process_frame
	await process_frame
	check(world.wetland_water.get_param("barriers").x == RestorationWorld.BARRIER_POINTS[0].y and world.wetland_water.get_param("barriers").y < 0, "barreira instalada segura a mancha no shader")
	world.barriers_placed.clear()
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

## Contorno da vila: água bloqueia, areia e deque são pisáveis, ponte atravessa
## e os pontos de interação perto do rio continuam fora da água.
func water_layout(world: VillageWorld, shape: WaterShape, scene: Node) -> void:
	var blocked := true
	var sand := true
	for row in range(0, shape.spans.size(), 3):
		var span: Vector2 = shape.spans[row]
		var y := shape.top + row * WaterShape.ROW + 4
		if y > 480 and y < 600:
			continue
		blocked = blocked and not world.can_stand(Vector2((span.x + span.y) / 2, y))
		if y > 40 and y < 1040 and not world.can_stand(Vector2(span.x - 24, y)) and not world.can_stand(Vector2(span.y + 24, y)):
			sand = false
	check(blocked, "água bloqueia a passagem ao longo de todo o rio")
	check(sand, "areia da margem é pisável em algum dos lados")
	check(world.can_stand(VillageWorld.PIER.get_center()), "deque pode ser pisado")
	check(not world.can_stand(VillageWorld.PIER.get_center() + Vector2(0, 24)), "água ao lado do deque continua bloqueada")
	check(world.can_stand(scene.PACK_POSITIONS.margem), "coleta da margem continua em terra")
	check(world.can_stand(VillageWorld.BOARD_POSITION + Vector2(0, 36)), "painel do rio continua acessível pela frente")
	check(not world.can_stand(Vector2(1040, 544)), "sem ponte, o rio bloqueia a travessia")
	world.bridge_built = true
	check(world.can_stand(Vector2(1040, 544)), "ponte construída atravessa o novo contorno")
	world.bridge_built = false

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
