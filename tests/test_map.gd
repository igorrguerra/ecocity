extends SceneTree
## Mapa (M) e nitidez das fontes: ícones pixel-art (HudIcons) para cada tipo de alvo nas
## duas missões, objetivo atual destacado, rótulos sem sobreposição e em pixels inteiros,
## fonte com rasterização nítida e rótulos do mundo compensando o zoom da câmera.
var failures := 0
var seen_icons := {}

func _init() -> void:
	call_deferred("run")

func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		print("  ✗ " + text)

func run() -> void:

	await village_map()
	await restoration_map()
	var expected: Array = HudIcons.LABELS.keys().filter(func(id: String) -> bool: return id != "flag" and id != "lia")
	var missing: Array = expected.filter(func(id: String) -> bool: return not seen_icons.has(id))
	check(missing.is_empty(), "o mapa usa o ícone de cada tipo de alvo da seta (faltando: %s)" % [missing])
	print("MAPA E FONTES: %d falha(s)" % failures)
	quit(failures)

func font_checks(scene) -> void:
	check(EcoTheme.is_sharp(EcoTheme.FONT) and EcoTheme.is_sharp(EcoTheme.DISPLAY), "fonte com hinting leve, sem subpixel, tons de cinza, sem mipmaps/MSDF")
	var source: FontFile = EcoTheme.FONT_SOURCE
	check(source.oversampling == 0.0, "oversampling segue o viewport (stretch canvas_items)")
	check(ProjectSettings.get_setting("gui/fonts/dynamic_fonts/use_oversampling", true), "oversampling dinâmico ligado no projeto")
	check(scene.marker_font_size(1.5) == 24 and scene.marker_font_size(2.0) == 32 and scene.marker_font_size(1.0) == 16, "rótulo do mundo em tamanho inteiro compensado pelo zoom")
	check(scene.MAP_LABEL_SIZE is int and scene.MAP_LEGEND_SIZE is int, "tamanhos de fonte do mapa inteiros")
	var baseline: float = scene.map_baseline(Rect2(10, 20, 50, 18), scene.MAP_LABEL_SIZE)
	check(baseline == roundf(baseline) and baseline > 20 and baseline < 38, "linha de base do rótulo do mapa em pixel inteiro (%s)" % baseline)

## Confere um layout do mapa; `stage` só nomeia o caso nas mensagens.
func check_layout(scene, stage: String) -> void:
	var layout: Dictionary = scene.map_layout()
	var bounds := Rect2(Vector2.ZERO, scene.MAP_SIZE)
	var icons_ok := true
	var integer_ok := true
	for icon in layout.icons:
		seen_icons[icon.icon] = true
		if not HudIcons.has_icon(icon.icon) or icon.icon == "flag":
			icons_ok = false
			print("    sem ícone: ", icon.id, " -> ", icon.icon)
		if icon.center != icon.center.round():
			integer_ok = false
	check(icons_ok and not layout.icons.is_empty(), "%s: todo ponto do mapa tem ícone pixel-art próprio" % stage)
	var targets: Array = scene.objective_targets()
	var highlighted: Array = layout.icons.filter(func(icon: Dictionary) -> bool: return icon.objective)
	var same := highlighted.size() == targets.size()
	for target in targets:
		var found: Array = highlighted.filter(func(icon: Dictionary) -> bool: return icon.id == target.id and icon.icon == target.icon)
		if found.size() != 1:
			same = false
			print("    objetivo sem destaque: ", target.id, " (", target.icon, ")")
	var ids: Array = targets.map(func(target: Dictionary) -> String: return str(target.id))
	check(same and layout.lia_objective == ids.has("lia"), "%s: destaque = alvos da seta %s, com o mesmo ícone" % [stage, ids])
	var overlap := false
	var inside := true
	for i in layout.labels.size():
		var rect: Rect2 = layout.labels[i].rect
		if rect.position != rect.position.round() or rect.size != rect.size.round():
			integer_ok = false
		if not bounds.encloses(rect):
			inside = false
		for j in range(i + 1, layout.labels.size()):
			if rect.intersects(layout.labels[j].rect):
				overlap = true
				print("    sobreposição: ", layout.labels[i].text, " x ", layout.labels[j].text)
	check(not overlap and not layout.labels.is_empty(), "%s: rótulos sem sobreposição (%d)" % [stage, layout.labels.size()])
	check(inside, "%s: rótulos dentro do mapa" % stage)
	check(integer_ok and layout.player == layout.player.round() and layout.lia == layout.lia.round(), "%s: ícones, rótulos e jogador em pixels inteiros" % stage)
	var places: Array = layout.labels.filter(func(label: Dictionary) -> bool: return label.place)
	check(places.size() == scene._map_locations().size(), "%s: todos os nomes de lugares aparecem" % stage)
	var named: Array = layout.icons.filter(func(icon: Dictionary) -> bool: return not str(icon.name).is_empty())
	check(layout.labels.size() == places.size() + named.size(), "%s: nenhum nome de ponto foi descartado (%d de %d)" % [stage, layout.labels.size() - places.size(), named.size()])

func village_map() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var task: FirstTask = scene.task
	font_checks(scene)
	check(is_equal_approx(scene.marker_zoom(), scene.camera.zoom.x), "rótulos do mundo usam o zoom atual da câmera")
	check_layout(scene, "vila/início")
	check(scene.map_layout().lia_objective, "vila/início: a Lia é o objetivo destacado no mapa")
	task.meet_lia()
	check_layout(scene, "vila/tábuas")
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	check_layout(scene, "vila/inspeção")
	task.inspect("bank")
	task.inspect("support")
	check_layout(scene, "vila/oficina")
	scene.enter_workshop(true)
	check_layout(scene, "vila/bancada (dentro)")
	var bench: Array = scene.map_layout().icons.filter(func(icon: Dictionary) -> bool: return icon.objective)
	check(bench.size() == 1 and bench[0].id == "workbench" and bench[0].center == scene.map_layout().player, "dentro da oficina: bancada destacada no portão, junto ao jogador")
	task.repair_tools()
	check_layout(scene, "vila/saída da oficina")
	var exit_icons: Array = scene.map_layout().icons.filter(func(icon: Dictionary) -> bool: return icon.objective)
	check(exit_icons.size() == 1 and exit_icons[0].id == "workshop_exit" and exit_icons[0].icon == "exit", "reparado dentro: saída da oficina destacada com a porta")
	scene.exit_workshop(true)
	check_layout(scene, "vila/passagem")
	task.apply_route([0, 1])
	check_layout(scene, "vila/viveiro")
	task.claim_seed_kit()
	check_layout(scene, "vila/canteiro")
	scene._open_map()
	await process_frame
	var drawing: Control = scene.modal_column.get_node_or_null("MapDrawing")
	check(scene.modal_kind == "map" and drawing != null and drawing.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "mapa abre com desenho em filtro nearest")
	check(drawing != null and drawing.get_child_count() == 1 and drawing.get_child(0) is Timer, "mapa redesenha para o pulso do objetivo")
	scene._close_modal()
	# Texto flutuante de coleta: redesenha a cada quadro e cai no pixel inteiro da TELA,
	# mesmo com zoom 1,5 e câmera em posição fracionária.
	scene.camera.zoom = Vector2.ONE * 1.5
	scene._pickup_effect(Vector2(400.4, 300.6), "+1 tábua", Color.WHITE)
	var effect: Node2D = scene.get_child(scene.get_child_count() - 1)
	var draws := [0]
	effect.draw.connect(func() -> void: draws[0] += 1)
	var aligned := true
	for i in 6:
		scene.camera.position += Vector2(0.37, 0.21)
		await process_frame
		var screen: Vector2 = effect.get_global_transform_with_canvas().origin + scene.world_text_spot(effect, Vector2(-110, 0))
		if not screen.is_equal_approx(screen.round()):
			aligned = false
			print("    fora do pixel: ", screen)
	check(draws[0] >= 4, "texto flutuante redesenha enquanto sobe (%d desenhos)" % draws[0])
	check(aligned, "texto flutuante cai em pixel inteiro da tela a cada quadro")
	var origin: Vector2 = effect.get_global_transform_with_canvas().origin + Vector2(-110, 0) * 1.5
	check(not origin.is_equal_approx(origin.round()), "caso de teste realmente parte de meio pixel (%s)" % origin)
	scene.queue_free()
	await process_frame

func restoration_map() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var recovery: RestorationTask = scene.recovery
	check_layout(scene, "clareira/briefing")
	check(scene.map_layout().lia_objective, "clareira/briefing: a Lia é o objetivo destacado no mapa")
	for i in 10: scene._process(0.1)
	scene.cutscene.skip()
	await process_frame
	check_layout(scene, "clareira/amostras")
	for i in [0, 1, 2]:
		recovery.sample(i)
	recovery.strips = 0
	check_layout(scene, "clareira/tiras")
	recovery.refill_strips()
	for i in [3, 4, 5]:
		recovery.sample(i)
	check_layout(scene, "clareira/suspeitos")
	recovery.accuse("cano")
	check_layout(scene, "clareira/registro")
	recovery.close_valve()
	check_layout(scene, "clareira/barreiras")
	for i in RestorationTask.BARRIER_COUNT:
		recovery.place_barrier(i)
	check_layout(scene, "clareira/resíduos")
	for id in RestorationTask.DEBRIS:
		recovery.collect(id)
	check_layout(scene, "clareira/cisterna")
	recovery.repair_cistern()
	recovery.stage = RestorationTask.Stage.PLANT
	recovery.water = 2
	check_layout(scene, "clareira/plantio")
	recovery.prepared.append(0)
	recovery.sown.append(0)
	check_layout(scene, "clareira/regar")
	recovery.water = 0
	check_layout(scene, "clareira/reabastecer")
	scene.queue_free()
	await process_frame
