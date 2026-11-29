extends SceneTree
## Capítulo 2 — Águas Turvas: regras, save e uma partida completa com as cutscenes.
var failures := 0
const SOLUTION = preload("res://tests/campaign_solution.gd")
func _init() -> void:
	call_deferred("run")

func run() -> void:
	logic()
	check_seedling_art()
	check_bed_layout()
	await check_pipe_art()
	await scene_playthrough()
	await storm_cinema()
	await irrigation_and_sway()
	print("FASE 2: %d falha(s)" % failures)
	quit(failures)

func logic() -> void:
	var task := RestorationTask.new()
	check(task.sample(0) == -1 and not task.collect("lata"), "nada acontece antes da orientação")
	task.begin()
	check(task.stage == RestorationTask.Stage.INVESTIGATE and task.strips == 3, "investigação começa com três tiras")
	check(RestorationTask.is_clean(RestorationTask.reading(2)) and not RestorationTask.is_clean(RestorationTask.reading(3)), "leituras mudam entre as estacas 3 e 4 (cano)")
	check(not RestorationTask.is_clean(RestorationTask.reading(5)), "contaminação segue até a última estaca")
	check(task.accuse("cano") == "no_evidence" and task.wrong_accusations == 0, "suspeito certo sem provas não conclui nem penaliza")
	check(task.sample(SOLUTION.SAMPLES[0]) == RestorationTask.reading(3) and task.strips == 2, "amostra gasta uma tira e devolve leitura")
	check(task.sample(SOLUTION.SAMPLES[0]) == -1 and task.strips == 2, "repetir amostra não gasta tira")
	check(not task.has_evidence("cano"), "uma leitura suja só não prova a fonte")
	task.sample(SOLUTION.SAMPLES[1])
	check(task.has_evidence("cano") and not task.has_evidence("tambores") and not task.has_evidence("pneus"), "limpa acima e suja abaixo cercam apenas o cano")
	check(task.accuse("pneus") == "wrong" and task.wrong_accusations == 1 and task.stage == RestorationTask.Stage.INVESTIGATE, "acusar o suspeito errado penaliza")
	check(task.accuse("cano") == "confirmed" and task.stage == RestorationTask.Stage.CONTAIN, "fonte provada abre a contenção")
	check(task.sample(0) == -1, "amostras encerram depois da descoberta")
	var wide := RestorationTask.new()
	wide.begin()
	wide.sample(0)
	wide.sample(5)
	check(not wide.has_evidence("cano"), "intervalo que cerca dois suspeitos não é prova")
	wide.sample(4)
	check(wide.strips == 0 and wide.sample(2) == -1, "sem tiras não há amostra")
	check(wide.refill_strips() and wide.strips == RestorationTask.REFILL_STRIPS and wide.strips == 3 and wide.strip_refills == 1 and not wide.refill_strips(), "abrigo repõe 3 tiras uma vez por falta")
	check(not task.collect("lata"), "limpeza só depois da contenção")
	check(task.close_valve() and not task.close_valve(), "registro fecha uma vez")
	check(task.place_barrier(0) and not task.place_barrier(0) and not task.place_barrier(7), "barreiras não duplicam nem aceitam índice inválido")
	check(task.stage == RestorationTask.Stage.CONTAIN and task.place_barrier(1) and task.stage == RestorationTask.Stage.CLEAN, "registro e duas barreiras contêm o vazamento")
	for id in RestorationTask.DEBRIS:
		task.collect(id)
	check(task.hose == 31 and task.stage == RestorationTask.Stage.REPAIR, "resíduos rendem 31 trechos")
	check(task.repair_cistern() and task.hose == 29, "filtro consome dois trechos")
	var weak := task.evaluate(SOLUTION.CHEAPEST_WEAK)
	check(not weak.ok and weak.cost == 22 and weak.message.begins_with("Pressão insuficiente"), "rota mais barata falha por pressão")
	check(not task.evaluate([Vector2i(1, 4)]).ok and task.evaluate([Vector2i(1, 4)]).message.begins_with("Solo contaminado"), "solo contaminado bloqueia")
	check(not task.evaluate([Vector2i(2, 2)]).ok, "raízes bloqueiam")
	check(not task.evaluate(SOLUTION.IRRIGATION + [SOLUTION.IRRIGATION[0]]).ok and not task.evaluate(["x"]).ok, "peças inválidas rejeitadas")
	var good := task.evaluate(SOLUTION.IRRIGATION)
	check(good.ok and good.cost == 28 and task.hose == 29, "solução de dois troncos custa 28 e testar não gasta")
	check(not task.evaluate(SOLUTION.IRRIGATION + [Vector2i(3, 3)]).ok, "peça solta reprova")
	check(task.install(SOLUTION.IRRIGATION) and task.hose == 1 and not task.install(SOLUTION.IRRIGATION), "instalação usa 28 trechos uma vez")
	var resumed := RestorationTask.new()
	resumed.restore(task.snapshot())
	check(resumed.stage == RestorationTask.Stage.PLANT and resumed.hose == 1 and resumed.wrong_accusations == 1 and resumed.barriers.size() == 2, "save v3 recupera investigação, contenção e rede")
	var legacy := RestorationTask.new()
	legacy.restore({"version": 2, "started": true, "cleared": ["lata"]})
	check(legacy.stage == RestorationTask.Stage.BRIEFING, "save da versão anterior recomeça o capítulo novo")
	var forged := RestorationTask.new()
	forged.restore({"version": 3, "started": true, "sampled": [99, "x"], "source_found": true, "valve": true, "barriers": [0, 1], "cleared": RestorationTask.DEBRIS.keys(), "completed": true})
	check(forged.stage == RestorationTask.Stage.INVESTIGATE, "save adulterado sem provas não libera etapas")
	for i in range(4):
		task.prepare(i)
		task.sow(i, RestorationTask.SPECIES[i])
		if task.water == 0: task.refill()
		task.plant(i)
	check(task.stage == RestorationTask.Stage.REPORT and task.finish() and not task.finish(), "quatro canteiros levam ao relatório final")
	check(task.rating() == 2, "erro de registro custa uma estrela")
	var perfect := RestorationTask.new()
	check(perfect.rating() == 3, "sem penalidades vale três estrelas")
	perfect.strip_refills = 1
	perfect.wrong_accusations = 2
	perfect.design_tests = 9
	check(perfect.rating() == 1, "nota mínima é uma estrela")

func run_cutscene(scene, limit := 900) -> bool:
	var frames := 0
	while scene.cutscene_active() and frames < limit:
		if not scene.dialogue.is_empty():
			scene._advance_dialogue()
		scene._process(0.1)
		frames += 1
	return not scene.cutscene_active()

## Os seis depósitos têm arte própria ligada ao id: silhueta, tamanho e paleta diferentes,
## com a mangueira reaproveitável presente mas discreta, e a lista de itens visíveis.
func check_debris_art(scene) -> void:
	check(scene.debris_visuals.size() == 6, "seis depósitos de resíduos na clareira")
	var signatures := {}
	var looks := {}
	var item_sets := {}
	for id in scene.DEBRIS_POSITIONS:
		var prop: Node2D = scene.debris_visuals[id]
		check(prop.position == scene.DEBRIS_POSITIONS[id] and prop.z_index == int(prop.position.y), "depósito %s na posição e profundidade originais" % id)
		var bound := false
		for connection in prop.draw.get_connections():
			var callable: Callable = connection.callable
			bound = bound or (callable.get_method() == "draw_debris" and callable.get_bound_arguments().has(id))
		check(bound, "depósito %s desenhado com o próprio id" % id)
		var image := WorldProps.debris_texture(id).get_image()
		var used := image.get_used_rect()
		check(used.size.x >= 60 and used.size.x <= 96 and used.size.y >= 24, "depósito %s com tamanho legível (%s)" % [id, used.size])
		var hose_pixels := 0
		var opaque := 0
		var mask := {}
		var tones := {}
		for y in range(used.position.y, used.end.y):
			for x in range(used.position.x, used.end.x):
				var c := image.get_pixel(x, y)
				if c.a <= 0.5: continue
				opaque += 1
				mask[Vector2i(x, y)] = true
				if c.g > c.r + 0.15 and c.g > c.b + 0.15: hose_pixels += 1
				if c.get_luminance() > 0.12:
					var key := Color(snappedf(c.r, 0.125), snappedf(c.g, 0.125), snappedf(c.b, 0.125)).to_html(false)
					tones[key] = tones.get(key, 0) + 1
		check(hose_pixels >= 20, "depósito %s mostra a mangueira reaproveitável (%d px)" % [id, hose_pixels])
		check(hose_pixels * 5 < opaque, "depósito %s: a mangueira é discreta, não o centro do monte (%d de %d px)" % [id, hose_pixels, opaque])
		var keys := tones.keys()
		keys.sort_custom(func(a, b): return tones[a] > tones[b])
		looks[id] = {"mask": mask, "size": used.size, "palette": keys.slice(0, 4)}
		signatures[Marshalls.raw_to_base64(image.get_data()).md5_text()] = id
		var items := WorldProps.debris_items(id)
		check(items.size() >= 3 and items.has("mangueira"), "depósito %s lista os itens visíveis com a mangueira (%s)" % [id, items])
		item_sets[",".join(items)] = id
	check(signatures.size() == 6, "cada depósito tem composição própria")
	check(item_sets.size() == 6, "cada depósito tem uma lista de itens própria")
	var sizes := {}
	for id in looks: sizes[looks[id].size] = id
	check(sizes.size() == 6, "os seis depósitos têm tamanhos diferentes")
	var ids := looks.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = looks[ids[i]]
			var b: Dictionary = looks[ids[j]]
			var inter := 0
			for p in a.mask:
				if b.mask.has(p): inter += 1
			var overlap: float = float(inter) / (a.mask.size() + b.mask.size() - inter)
			check(overlap < 0.7, "silhuetas de %s e %s diferentes (sobreposição %.2f)" % [ids[i], ids[j], overlap])
			var shared := 0
			for t in a.palette:
				if b.palette.has(t): shared += 1
			check(shared <= 2, "paletas de %s e %s diferentes (%d de 4 tons principais em comum)" % [ids[i], ids[j], shared])

## Cada espécie tem desenho próprio nos dois estágios e as seis covas não se repetem.
func check_seedling_art() -> void:
	var by_species := {}
	for species in RestorationTask.SPECIES:
		for stage in ["sown", "recovered"]:
			var variants := {}
			for v in 6:
				var image := WorldProps.seedling_texture(species, stage, 1.0, v).get_image()
				variants[image.get_data().hex_encode().md5_text()] = v
				if v == 0: by_species["%s|%s" % [species, stage]] = image
			check(variants.size() == 6, "%s (%s): as 6 mudas do canteiro variam" % [species, stage])
		var sown: Image = by_species[species + "|sown"]
		var grown: Image = by_species[species + "|recovered"]
		check(grown.get_used_rect().size.y > sown.get_used_rect().size.y, "%s recuperada fica mais alta que a muda" % species)
		var young := WorldProps.seedling_texture(species, "recovered", 0.0, 0).get_image()
		check(young.get_data() != grown.get_data(), "%s cresce com o florescer (bloom)" % species)
		check(count_pixels(sown, func(c: Color) -> bool: return c.is_equal_approx(WorldProps.OUTLINE)) >= 20, "%s tem contorno escuro" % species)
	var signatures := {}
	for key in by_species:
		signatures[(by_species[key] as Image).get_data().hex_encode().md5_text()] = key
	check(signatures.size() == by_species.size(), "cada espécie gera desenho distinto em cada estágio")
	check(count_pixels(by_species["Ipê-amarelo|recovered"], func(c: Color) -> bool: return c.r > 0.75 and c.g > 0.5 and c.b < 0.45) >= 12, "ipê recuperado tem flores amarelas")
	check(count_pixels(by_species["Aroeira|recovered"], func(c: Color) -> bool: return c.r > 0.6 and c.g < 0.4 and c.b < 0.4) >= 6, "aroeira recuperada tem frutinhas vermelhas")
	check(count_pixels(by_species["Embaúba|sown"], func(c: Color) -> bool: return c.is_equal_approx(WorldProps.SILVER[1]) or c.is_equal_approx(WorldProps.SILVER[2])) >= 4, "embaúba mostra o verso prateado das folhas")
	check(count_pixels(by_species["Ingá|recovered"], func(c: Color) -> bool: return c.is_equal_approx(WorldProps.POD[1])) >= 8, "ingá recuperado carrega vagens")

## Com o balão "E" ativo para um canteiro (ou a cisterna), o rótulo do mundo daquele alvo
## não é desenhado; os outros canteiros, longe do jogador, continuam marcados.
func check_no_duplicate_labels(scene) -> void:
	var targets := []
	for i in RestorationWorld.GARDENS.size():
		targets.append(["garden:%d" % i, RestorationWorld.GARDENS[i] + Vector2(0, 54), scene._garden_label(i)])
	var water_before: int = scene.recovery.water
	scene.recovery.water = 0
	targets.append(["cistern", RestorationWorld.CISTERN + Vector2(0, 52), "Reabastecer"])
	for target in targets:
		scene.player_position = target[1]
		scene.moved = true
		scene._process(0.016)
		scene.actors.queue_redraw()
		await process_frame
		await process_frame
		var balloon: String = scene.game_hud.context_label.text
		var others: Array = scene.drawn_markers.filter(func(t: String) -> bool: return t != target[2])
		check(str(scene.cached_nearby.get("id", "")) == target[0] and not balloon.is_empty() and not scene.drawn_markers.has(target[2]) and not scene.drawn_markers.has(balloon) and not others.is_empty(),
			"balão '%s' sem rótulo de mundo duplicado (rótulos: %s)" % [balloon, scene.drawn_markers])
	scene.recovery.water = water_before
	scene.player_position = RestorationWorld.GARDENS[0] + Vector2(160, 120)
	scene._process(0.016)
	scene.actors.queue_redraw()
	await process_frame
	check(scene.drawn_markers.has(scene._garden_label(0)), "longe do canteiro o rótulo do mundo volta a aparecer")

## Cada canteiro desenha a sua espécie e as seis mudas (em todo estágio e crescimento)
## cabem dentro da moldura, sem encostar na borda.
func check_bed_layout() -> void:
	var expected := ["Ipê-amarelo", "Ingá", "Embaúba", "Aroeira"]
	for i in RestorationWorld.GARDENS.size():
		check(RestorationWorld.garden_species(i) == expected[i] and RestorationTask.SOILS[i] != "", "canteiro %d desenha %s" % [i + 1, expected[i]])
		var frame := RestorationWorld.bed_frame(i).grow(-1)
		var spots := RestorationWorld.seedling_spots(i)
		var worst := Rect2(spots[0], Vector2.ZERO)
		var inside := true
		for stage_growth in [["sown", 0.0], ["recovered", RestorationWorld.RECOVERED_GROWTH], ["recovered", 1.0]]:
			for k in spots.size():
				var image := WorldProps.seedling_texture(expected[i], stage_growth[0], stage_growth[1], k).get_image()
				var used := image.get_used_rect()
				var rect := Rect2(spots[k] - Vector2(WorldProps.SEEDLING_FOOT) + Vector2(used.position), Vector2(used.size))
				worst = worst.merge(rect)
				inside = inside and frame.encloses(rect)
		check(inside, "mudas do canteiro %d cabem na moldura (%s em %s)" % [i + 1, worst, frame])
	# A cena desenha a espécie do canteiro (sem cair no fallback de WorldProps).
	var drawn := {}
	var world := RestorationWorld.new()
	world.sown_beds.assign([0, 1, 2, 3])
	for i in 4:
		var texture := WorldProps.seedling_texture(world.garden_species(i), world.seedling_stage(i), world.seedling_growth(i), 0)
		drawn[texture.get_image().get_data().hex_encode().md5_text()] = i
	world.recovered.assign([0, 1, 2, 3])
	check(world.seedling_stage(0) == "recovered" and world.seedling_growth(0) >= 0.6, "muda regada já mostra a marca da espécie")
	world.free()
	check(drawn.size() == 4, "os quatro canteiros desenham espécies diferentes")

func count_pixels(image: Image, test: Callable) -> int:
	var total := 0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.5 and test.call(c): total += 1
	return total

## Texto do erro inteiro visível (sem corte) e botões dentro da tela na resolução dada.
func check_error_text_visible(scene, size: Vector2i) -> void:
	var previous := root.size
	root.size = size
	for i in 3: await process_frame
	var body: Label = scene.planting.status
	var screen := Rect2(Vector2.ZERO, body.get_viewport_rect().size)
	var lines_fit := body.get_line_count() <= body.get_visible_line_count() and body.get_line_count() >= 4
	var needed := body.get_line_count() * body.get_line_height() - 1
	var buttons_inside := true
	for child in scene.planting.find_children("*", "Button", true, false):
		if child.is_visible_in_tree() and not screen.grow(1).encloses(child.get_global_rect()): buttons_inside = false
	check(lines_fit and not body.clip_text and body.size.y >= needed and screen.grow(1).encloses(body.get_global_rect()) and buttons_inside,
		"texto do erro inteiro e botões na tela em %dx%d (%d linhas)" % [size.x, size.y, body.get_line_count()])
	root.size = previous
	for i in 2: await process_frame

## Passo 0 do minijogo (escolha da muda): erro deixa o botão vermelho, a janela treme e
## volta ao lugar, a muda não é gasta e o minijogo continua na escolha.
func check_seed_choice(scene, index: int) -> void:
	var game: PlantingMinigame = scene.planting
	check(game.step == PlantingMinigame.Step.CHOOSE and not game.canvas.visible, "Missão 2 começa pela escolha da muda, na própria janela")
	var icons := 0
	for species in RestorationTask.SPECIES:
		var b: Button = scene._seed_button(species)
		if b != null and b.get_node_or_null("SeedIcon") != null: icons += 1
	check(icons == 4, "cada espécie no minijogo tem o ícone da muda")
	await create_timer(0.3).timeout
	var card: Control = scene.modal.get_child(1)
	var origin := card.position
	var wrong: String = RestorationTask.SPECIES[(index + 1) % 4]
	var button: Button = scene._seed_button(wrong)
	button.grab_focus()
	var normal_size: int = game.status.get_theme_font_size("font_size")
	var card_size := card.size
	game._pick(wrong)
	await process_frame
	check(game.status.get_theme_font_size("font_size") == normal_size and normal_size >= 18, "texto do erro mantém o tamanho do texto normal (%d px)" % normal_size)
	check(card.scale.is_equal_approx(Vector2.ONE) and card.size.y >= card_size.y - 0.5 and card.size.x == card_size.x, "tremor só move a janela: escala e tamanho iguais")
	await check_error_text_visible(scene, Vector2i(1280, 720))
	await check_error_text_visible(scene, Vector2i(960, 540))
	var style := button.get_theme_stylebox("normal") as StyleBoxFlat
	check(button.get_meta("feedback", "") == "error" and style.bg_color.is_equal_approx(EcoTheme.ERROR_RED), "escolha errada pinta o botão de vermelho")
	check(game.status.get_theme_color("font_color").is_equal_approx(EcoTheme.ERROR_INK) and game.status.text.begins_with("Escolha incompatível."), "explicação aparece em vermelho escuro")
	check(game.step == PlantingMinigame.Step.CHOOSE and not scene.recovery.sown.has(index) and not scene.recovery.prepared.has(index), "erro não gasta a muda e o minijogo continua na escolha")
	var moved := 0.0
	for i in 8:
		await process_frame
		moved = maxf(moved, absf(card.position.x - origin.x))
	check(moved > 2.0, "janela treme na horizontal (%.1f px)" % moved)
	# Cliques rápidos repetidos não podem deixar a janela fora do lugar.
	game._pick(wrong)
	await process_frame
	await process_frame
	game._pick(wrong)
	await create_timer(0.6).timeout
	check(card.position.is_equal_approx(origin), "tremor devolve a janela à posição original")
	check(button.has_focus(), "foco do teclado continua no botão")
	await create_timer(0.7).timeout
	check(not button.has_meta("feedback") and (button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.is_equal_approx(EcoTheme.PARCHMENT_DEEP), "botão volta ao normal depois de ~1 s")

func scene_playthrough() -> void:
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	check(scene.cutscene_active() and scene.recovery.stage == RestorationTask.Stage.BRIEFING, "capítulo abre com cutscene")
	check(not scene.objective_label.is_visible_in_tree() and not scene.backpack_button.is_visible_in_tree(), "HUD sai de cena durante a cutscene")
	scene.interact()
	check(scene.modal == null and scene.field_action.active == false, "interações ficam bloqueadas na cutscene")
	check(run_cutscene(scene), "abertura termina avançando diálogos")
	check(scene.recovery.stage == RestorationTask.Stage.INVESTIGATE and scene.lia_position == scene.CAMP, "Lia chega ao acampamento e a investigação começa")
	check(scene.objective_label.is_visible_in_tree() and scene.player_position.distance_to(Vector2(440, 560)) < 1, "HUD volta e o jogador termina na entrada")
	check(scene.cinema_bars[0].size.y > 0, "barras de cinema recolhem aos poucos")
	for i in range(20): scene._process(0.05)
	check(scene.cinema_bars[0].size.y == 0, "barras somem depois da cena")
	scene.queue_free()
	await process_frame
	scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	scene._input(escape)
	check(not scene.cutscene_active() and scene.recovery.stage == RestorationTask.Stage.INVESTIGATE and scene.dialogue.is_empty(), "Esc pula a abertura sem perder o progresso")
	var reachable := flood(scene)
	var targets: Array = [scene.CAMP + Vector2(0, 50), RestorationWorld.CISTERN + Vector2(0, 65), RestorationWorld.STRIP_POINT]
	targets.append_array(scene.DEBRIS_POSITIONS.values())
	targets.append_array(RestorationWorld.SUSPECT_POINTS.values())
	targets.append_array(RestorationWorld.BARRIER_POINTS)
	for i in RestorationTask.SAMPLE_Y.size(): targets.append(scene._sample_point(i))
	for garden in RestorationWorld.GARDENS: targets.append(garden + Vector2(0, 65))
	for target in targets:
		check(near(reachable, target), "objetivo acessível: " + str(target))
	for stream in RestorationWorld.STREAMS:
		check(not scene.world.can_stand(stream.get_center()), "córrego bloqueia a passagem")
	check(not scene.world.can_stand(RestorationWorld.WORKSHOP.get_center()), "oficina tem colisão")
	await check_sample_minigame(scene)
	check(scene.recovery.sampled.size() == 2 and scene.recovery.strips == 1, "duas amostras registradas")
	scene._open_journal()
	check(scene.modal_kind == "journal" and scene.modal.find_child("Laudo", true, false) != null, "diário mostra o laudo do córrego")
	scene._close_modal()
	scene.player_position = RestorationWorld.SUSPECT_POINTS.tambores + Vector2(0, 30)
	scene.interact()
	check(scene.modal_kind == "suspect", "examinar suspeito abre a ficha")
	scene._close_modal()
	scene.player_position = RestorationWorld.SUSPECT_POINTS.cano + Vector2(-30, 30)
	scene.interact()
	scene._accuse("cano")
	check(scene.cutscene_active() and scene.recovery.stage == RestorationTask.Stage.CONTAIN, "registrar o cano dispara a descoberta")
	check(run_cutscene(scene), "cena da descoberta termina")
	check(scene.recovery.wrong_accusations == 0, "investigação limpa sem penalidade")
	scene.player_position = RestorationWorld.SUSPECT_POINTS.cano + Vector2(-30, 30)
	scene.interact()
	check(scene.field_action.kind == "valve", "fechar registro é uma ação física (girar o volante)")
	walk_to_action(scene)
	var hands: Vector2 = scene.player_position + FieldAction._wheel_center(Vector2.RIGHT)
	check(scene.facing == Vector2.RIGHT and hands.distance_to(scene.valve_wheel()) <= 8.0 and scene.world.can_stand(scene.player_position), "registro: para em terra, de frente para o volante fixo, mãos no volante (%.0f px)" % hands.distance_to(scene.valve_wheel()))
	# A caixa do registro (cano + (-14..4, -14..5)) fica livre: o corpo para à esquerda dela.
	check(scene.player_position.x + 6.0 <= RestorationWorld.SUSPECT_POINTS.cano.x - 14.0, "registro: personagem ao lado da caixa, sem cobri-la (pé em x %.0f)" % scene.player_position.x)
	scene.field_action.advance(scene.field_action.duration * 0.7)
	scene._input(escape)
	check(not scene.field_action.active and not scene.recovery.valve_closed, "Esc no meio do giro não fecha o registro")
	scene.interact()
	scene.field_action.advance(scene.field_action.duration * 0.7)
	check(scene.field_action.active and not scene.recovery.valve_closed, "registro só fecha no fim do giro")
	scene.field_action.advance(3)
	check(scene.recovery.valve_closed, "giro completo fecha o registro")
	for i in RestorationTask.BARRIER_COUNT:
		scene.player_position = RestorationWorld.BARRIER_POINTS[i] + Vector2(-20, 0)
		scene.interact()
		walk_to_action(scene)
		check_bank(scene, "barreira %d" % (i + 1))
		scene.field_action.advance(3)
	check(scene.recovery.stage == RestorationTask.Stage.CLEAN and scene.cutscene_active(), "contenção completa anima a água clareando")
	check(run_cutscene(scene) and is_equal_approx(scene.world.pollution, 0.45), "córrego fica menos poluído após a contenção")
	check_debris_art(scene)
	for id in scene.DEBRIS_POSITIONS:
		check(scene.debris_visuals[id].visible, "depósito %s visível antes da coleta" % id)
		scene.player_position = scene.DEBRIS_POSITIONS[id]
		scene.interact()
		check(scene.field_action.kind == "salvage", "depósito %s anima a separação" % id)
		scene.field_action.advance(scene.field_action.duration * 0.5)
		scene._process(0.0)
		check(scene.debris_visuals[id].visible and scene.field_action.held_item() in ["trash", ""], "depósito %s continua no chão enquanto o lixo é recolhido" % id)
		scene.field_action.advance(scene.field_action.duration * 0.4)
		scene._process(0.0)
		check(not scene.debris_visuals[id].visible, "depósito %s some quando a mangueira é puxada" % id)
		scene.field_action.advance(3)
		scene._process(0.0)
		check(scene.recovery.cleared.has(id) and not scene.debris_visuals[id].visible, "depósito %s some após a coleta" % id)
	scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
	scene.interact()
	check(scene.field_action.kind == "filter", "conserto da cisterna troca o filtro (kind filter)")
	scene.field_action.advance(scene.field_action.duration * 0.6)
	scene._input(escape)
	check(not scene.field_action.active and not scene.recovery.cistern_repaired, "Esc no meio da troca não conserta a cisterna")
	scene.interact()
	scene.field_action.advance(3)
	check(scene.recovery.cistern_repaired, "troca completa conserta a cisterna")
	scene.interact()
	check(scene.planner is IrrigationPlanner, "cisterna abre o planejador")
	for cell in SOLUTION.CHEAPEST_WEAK: scene.planner._toggle_cell(cell)
	scene.planner._test()
	for i in range(80): scene.planner._process(0.1)
	check(not scene.planner.approved and scene.planner.last_distances.has(Vector2i(5, 2)), "teste mostra a pressão fraca")
	scene.planner._reset()
	for cell in SOLUTION.IRRIGATION: scene.planner._toggle_cell(cell)
	scene.planner._toggle_cell(Vector2i(1, 4))
	check(not scene.planner.selected.has(Vector2i(1, 4)), "planejador recusa solo contaminado")
	scene.planner._test()
	for i in range(80): scene.planner._process(0.1)
	check(scene.planner.approved and scene.recovery.design_tests == 2, "solução aprovada no segundo teste")
	scene.planner._apply()
	check(scene.world.irrigated and scene.recovery.hose == 1, "rede instalada")
	await check_no_duplicate_labels(scene)
	for i in range(4):
		scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
		scene.interact()
		check(scene.modal_kind == "planting" and scene.planting is PlantingMinigame, "um E no canteiro %d abre o minijogo de plantio" % (i + 1))
		if i == 0:
			check(scene.field_action.holding and scene.field_action.kind == "plant" and not scene.field_action.approaching(), "personagem fica ajoelhado e parado enquanto a janela está aberta")
			await check_seed_choice(scene, i)
		if i == 1:
			# Esc depois de cavar: o canteiro fica preparado; ao voltar, pula a cova.
			var game: PlantingMinigame = scene.planting
			game._pick(RestorationTask.SPECIES[1])
			game.advance(PlantingMinigame.BEAT + 0.05)
			check(game.step == PlantingMinigame.Step.DIG, "escolha certa passa para cavar")
			for k in 5:
				game.press()
				game.release()
			check(scene.recovery.prepared.has(1) and not scene.recovery.sown.has(1), "cova até a marca prepara o canteiro (mesma regra de antes)")
			game.escape()
			check(scene.modal == null and scene.planting == null and not scene.field_action.active and scene.recovery.prepared.has(1) and not scene.recovery.sown.has(1), "Esc fecha o minijogo e guarda o canteiro cavado")
			scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
			scene.interact()
			check(scene.planting.plan == [PlantingMinigame.Step.CHOOSE, PlantingMinigame.Step.PLANT, PlantingMinigame.Step.WATER], "ao voltar, escolhe a muda e pula a cova já cavada")
		var water_before: int = scene.recovery.water
		check(SOLUTION.solve_planting(scene, RestorationTask.SPECIES[i]), "minijogo do canteiro %d termina" % (i + 1))
		if i == 0: check(scene.recovery.sown.has(0) and scene.recovery.planted.has(0) and scene.recovery.water == 1, "plantar e regar aplicam sow e plant (gasta 1 rega)")
		if water_before == 0:
			check(scene.recovery.sown.has(i) and not scene.recovery.planted.has(i) and scene.modal == null and scene.toast_label.text.begins_with("Regador vazio"), "regador vazio interrompe no passo de aguar com a muda plantada")
			scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
			scene.interact()
			check(scene.modal == null and scene.toast_label.text.begins_with("Regador vazio"), "sem água, o canteiro só lembra de reabastecer")
			scene.player_position = RestorationWorld.CISTERN + Vector2(0, 65)
			scene.interact()
			check(scene.field_action.kind == "fill", "reabastecer o regador usa o kind fill")
			scene.field_action.advance(scene.field_action.duration * 0.6)
			scene._input(escape)
			check(not scene.field_action.active and scene.recovery.water == 0, "Esc no meio do enchimento não enche o regador")
			scene.interact()
			scene.field_action.advance(3)
			scene.player_position = RestorationWorld.GARDENS[i] + Vector2(0, 54)
			scene.interact()
			check(scene.planting != null and scene.planting.plan == [PlantingMinigame.Step.WATER], "com o regador cheio, o minijogo volta direto no passo de aguar")
			check(SOLUTION.solve_planting(scene), "regar o canteiro %d depois de reabastecer" % (i + 1))
		check(scene.recovery.planted.has(i), "canteiro %d recuperado" % (i + 1))
	check(scene.recovery.stage == RestorationTask.Stage.REPORT, "quatro canteiros recuperados")
	check(run_cutscene(scene), "trovão anuncia o temporal")
	var gs := root.get_node("GameState")
	var old_completed: bool = gs.restoration_completed
	scene.player_position = scene.lia_position + Vector2(-40, 30)
	scene.interact()
	check(scene.cutscene_active(), "Lia dispara a cena do temporal")
	var saw_rain := false
	var frames := 0
	while scene.cutscene_active() and frames < 900:
		if not scene.dialogue.is_empty(): scene._advance_dialogue()
		scene._process(0.1)
		saw_rain = saw_rain or scene.rain_on
		frames += 1
	check(saw_rain and not scene.rain_on, "chuva começa e para durante a cena")
	check(is_zero_approx(scene.world.pollution) and is_equal_approx(scene.world.bloom, 1.0), "córrego limpo e canteiros floridos")
	check(scene.recovery.stage == RestorationTask.Stage.COMPLETE and scene.modal_kind == "complete", "capítulo termina com a avaliação")
	check(scene.recovery.rating() == 3, "partida eficiente ganha três estrelas")
	gs.restoration_completed = old_completed
	scene._close_modal()
	scene._process(0.016)
	var redraws: int = scene.visual_redraws
	for i in range(600): scene._process(0.016)
	check(scene.visual_redraws == redraws, "600 quadros parado não redesenham o personagem")
	scene.queue_free()
	await process_frame

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

## Minijogo de coleta: erro de mergulho e Esc não gastam tira; acerto gasta 1 e
## registra a mesma leitura de RestorationTask.reading; estacas mudam de estado.
func check_sample_minigame(scene) -> void:
	var first: int = SOLUTION.SAMPLES[0]
	var clearing: RestorationWorld = scene.world
	check(RestorationWorld.stake_state(int(clearing.sample_readings.get(first, -1))) == "pending", "estaca começa não coletada")
	scene.player_position = scene._sample_point(first)
	scene.interact()
	check(scene.field_action.active, "coleta anima a aproximação da estaca %d" % (first + 1))
	check(scene.sampler == null, "a janela só abre depois do gesto")
	walk_to_action(scene)
	check_bank(scene, "amostra")
	scene.field_action.advance(3)
	check(is_instance_valid(scene.sampler) and scene.modal_kind == "sample" and scene.ui_busy(), "E na estaca abre o minijogo de coleta")
	check(scene.field_action.active and scene.field_action.holding and scene.field_action.kind == "sample" and scene.field_action.frame() == "squat_0" and scene.field_action.held_item() == "flask", "pose de coleta (ajoelhado com o frasco) mantida com o minijogo aberto")
	scene._process(1.0)
	check(scene.field_action.holding and scene.sampler != null, "a pose não termina sozinha enquanto a janela está aberta")
	await process_frame
	await process_frame
	var focus: Control = root.get_viewport().gui_get_focus_owner()
	check(focus != null and scene.modal.is_ancestor_of(focus), "foco preso na janela da coleta")
	var frame_rect: Rect2 = scene.sampler.get_global_rect()
	check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(frame_rect), "minijogo cabe na tela (1280x720 / 960x540): %s" % frame_rect)
	var game: SampleMinigame = scene.sampler
	game.depth = 0.08
	game.press()
	check(game.phase == SampleMinigame.Phase.DIP and game.misses == 1 and scene.recovery.strips == 3, "frasco na espuma: tenta de novo sem gastar tira")
	game.depth = 0.95
	game.press()
	check(game.phase == SampleMinigame.Phase.DIP and game.misses == 2 and scene.recovery.strips == 3 and scene.recovery.sampled.is_empty(), "frasco no lodo: tenta de novo sem gastar tira")
	game.advance(0.4)
	check(game.depth >= 0.0 and game.depth <= 1.0, "frasco oscila na coluna d'água")
	game._input(key(KEY_ESCAPE))
	check(scene.sampler == null and scene.modal == null and scene.recovery.strips == 3 and scene.recovery.sampled.is_empty(), "Esc cancela a coleta sem gastar nada")
	check(not scene.field_action.active and not scene.field_action.holding, "cancelar a coleta solta a pose")
	# Esc depois de encher o frasco, antes da tira: também não gasta.
	scene.interact()
	scene.field_action.advance(3)
	game = scene.sampler
	game.depth = 0.5
	game._input(key(KEY_E))
	check(game.phase == SampleMinigame.Phase.READY and scene.recovery.strips == 3, "E com o frasco na meia água enche a amostra")
	scene._input(key(KEY_ESCAPE))
	game._input(key(KEY_ESCAPE))
	check(scene.sampler == null and scene.recovery.strips == 3 and scene.recovery.sampled.is_empty(), "Esc antes da tira cancela sem gastar")
	# Eventos reais (root.push_input): Tab até "Cancelar" + Enter/Espaço cancela sem gastar.
	for confirm in [KEY_ENTER, KEY_SPACE]:
		scene.interact()
		scene.field_action.advance(3)
		game = scene.sampler
		await process_frame
		await process_frame
		check(root.gui_get_focus_owner() == game.action_button, "foco começa no botão principal")
		game.depth = 0.5
		root.push_input(key(KEY_E))
		check(game.phase == SampleMinigame.Phase.READY and scene.recovery.strips == 3, "E acerta o frasco (evento real)")
		root.push_input(key(KEY_TAB))
		check(root.gui_get_focus_owner() == game.cancel_button, "Tab leva o foco a Cancelar")
		root.push_input(key(confirm))
		check(scene.sampler == null and game.done and scene.recovery.strips == 3 and scene.recovery.sampled.is_empty(), "Tab→%s em Cancelar cancela sem gastar tira" % OS.get_keycode_string(confirm))
		await process_frame
	# Acerto completo com Enter no botão principal: mesma leitura e mesma regra de antes.
	scene.interact()
	scene.field_action.advance(3)
	game = scene.sampler
	await process_frame
	await process_frame
	game.depth = 0.5
	root.push_input(key(KEY_ENTER))
	check(game.phase == SampleMinigame.Phase.READY and scene.recovery.strips == 3, "Enter no botão principal enche o frasco")
	root.push_input(key(KEY_ENTER))
	check(game.phase == SampleMinigame.Phase.REACT and scene.recovery.strips == 2 and scene.recovery.sampled.size() == 1 and scene.recovery.sampled.has(first), "mergulhar a tira gasta 1 tira")
	game.advance(SampleMinigame.REACT_TIME * 0.4)
	var midway := game.shown_reading()
	check(midway > 0 and midway < RestorationTask.reading(first), "a leitura sobe aos poucos enquanto a tira muda de cor")
	game.advance(SampleMinigame.REACT_TIME)
	check(game.phase == SampleMinigame.Phase.RESULT and game.value == RestorationTask.reading(first), "resultado mostra a leitura do ponto")
	check(game.status.text.begins_with("Amostra %d: %d%%" % [first + 1, RestorationTask.reading(first)]), "texto do resultado: Amostra N: X%")
	check(game.strip_color().is_equal_approx(SampleMinigame.reading_color(RestorationTask.reading(first))), "cor final da tira segue a escala")
	game.press()
	check(scene.sampler == null and scene.modal == null, "fechar o resultado volta ao jogo")
	check(not scene.field_action.active and not scene.field_action.holding, "fechar o resultado solta a pose")
	check(int(clearing.sample_readings.get(first, -1)) == RestorationTask.reading(first), "estaca guarda a leitura na plaquinha")
	check(RestorationWorld.stake_state(clearing.sample_readings[first]) == "dirty", "estaca contaminada: fita laranja")
	check(SampleMinigame.reading_color(5).g > SampleMinigame.reading_color(5).r and SampleMinigame.reading_color(85).r > SampleMinigame.reading_color(85).g, "escala: verde limpa, laranja/marrom contaminada")
	var second: int = SOLUTION.SAMPLES[1]
	check(SOLUTION.collect_sample(scene, second) == RestorationTask.reading(second), "segunda amostra pelo minijogo")
	check(RestorationWorld.stake_state(clearing.sample_readings[second]) == "clean", "estaca limpa: fita verde")

## Deixa o jogador dar os passos de aproximação da ação atual (sem completar o gesto).
func walk_to_action(scene) -> void:
	var guard := 0
	while scene.field_action.active and scene.field_action.approaching() and guard < 40:
		guard += 1
		scene._process(0.05)

## Amostra e barreira: ajoelha na margem, em terra, a no máximo 16 px da água, virado para ela.
func check_bank(scene, what: String) -> void:
	var pos: Vector2 = scene.player_position
	var span: Vector2 = scene.world.stream_shape.span_at(pos.y)
	var gap := span.x - pos.x
	check(scene.facing == Vector2.RIGHT and gap > 0.0 and gap <= 16.0 and scene.world.can_stand(pos) and not scene.world.stream_shape.contains(pos), "%s: na margem a %.0f px da água, virado para ela, em terra" % [what, gap])

func flood(scene: Node) -> Dictionary:
	var start := Vector2i(22, 28)
	var queue: Array[Vector2i] = [start]
	var found := {start: true}
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = current + direction
			if not found.has(next) and scene.can_stand(Vector2(next) * 20):
				found[next] = true
				queue.append(next)
	return found

func near(points: Dictionary, target: Vector2) -> bool:
	for point in points:
		if (Vector2(point) * 20).distance_to(target) < 65: return true
	return false

## Cano de drenagem: volante onde as mãos alcançam, descarga só com o registro aberto,
## e a animação da descarga não redesenha o cenário.
func check_pipe_art() -> void:
	var pipe: Vector2 = RestorationWorld.SUSPECT_POINTS.cano
	# O volante desenhado fica onde a animação "valve" põe as mãos (olhando para a direita,
	# a partir do mesmo ponto de interação de sempre).
	var drawn := {"wheel": Vector2.INF}
	var probe := Node2D.new()
	probe.draw.connect(func() -> void: drawn.wheel = WorldProps.draw_drain_pipe(probe, pipe, false))
	root.add_child(probe)
	await process_frame
	await process_frame
	var action := FieldAction.new()
	var hands := FieldAction.stand_point("valve", pipe, Vector2.RIGHT) + action._wheel_center(Vector2.RIGHT)
	check(drawn.wheel != Vector2.INF and drawn.wheel.distance_to(hands) <= 1.0, "cano desenhado com o volante do registro ao alcance das mãos (%s ~ %s)" % [drawn.wheel, hands])
	check(drawn.wheel == RestorationWorld.VALVE_WHEEL and RestorationWorld.VALVE_WHEEL == pipe + WorldProps.PIPE_WHEEL, "posição pública do volante (RestorationWorld.VALVE_WHEEL) é a desenhada")
	# Os quadrados escuros antigos caindo da boca (stream_fx) foram substituídos.
	var fx_source := FileAccess.get_file_as_string("res://scripts/exploration/restoration.gd")
	check(not fx_source.contains("SUSPECT_POINTS.cano + Vector2(36, -4)") and fx_source.contains("PipeDischarge"), "efeito antigo da descarga em stream_fx removido")
	probe.queue_free()
	var world := RestorationWorld.new()
	root.add_child(world)
	await process_frame
	await process_frame
	var layer = world.pipe_discharge
	check(is_instance_valid(layer) and layer.get_parent() == world and layer.mouth == pipe + WorldProps.PIPE_MOUTH, "descarga numa camada própria, saindo da boca do cano")
	check(world.discharge_active() and layer.leaking, "registro aberto: cano despeja água oleosa")
	var counts := {"world": 0, "overlay": 0}
	world.draw.connect(func() -> void: counts.world += 1)
	world.water_overlay.draw.connect(func() -> void: counts.overlay += 1)
	var before: int = layer.draws
	for i in 6:
		layer._process(1.0 / WorldProps.PIPE_FPS + 0.001)
		await process_frame
	check(layer.draws >= before + 5 and counts.world == 0 and counts.overlay == 0, "descarga anima sozinha sem redesenhar o cenário (%d quadros, cenário %d/%d)" % [layer.draws - before, counts.world, counts.overlay])
	world.valve_closed = true
	world.queue_redraw()
	await process_frame
	await process_frame
	check(not world.discharge_active() and not layer.leaking, "registro fechado: a descarga para (só pinga)")
	world.valve_closed = false
	world.pollution = 0.0
	world.queue_redraw()
	await process_frame
	await process_frame
	check(not layer.leaking, "córrego limpo: nada de descarga")
	world.queue_free()
	await process_frame

func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)

## Leva a recuperação direto ao relatório final (antes da cena do temporal).
func reach_report(scene) -> void:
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

func storm_scene_fresh():
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	if scene.cutscene_active(): scene.cutscene.skip()
	reach_report(scene)
	scene.player_position = scene.lia_position + Vector2(-40, 30)
	for i in 3: scene._process(1.0 / 60.0)
	return scene

## Cena do temporal a 60 qps: câmera sem saltos, chuva em camada própria, mundo reage.
func storm_cinema() -> void:
	var scene = await storm_scene_fresh()
	check(scene.world.irrigated and scene.recovery.stage == RestorationTask.Stage.REPORT, "temporal: clareira pronta para a cena final")
	# Linhas azuis: a rede segue as trilhas (antes: retas de x = 930 até cada canteiro).
	# Cada ponto fica numa trilha ou na calçada do próprio canteiro, fora da terra das mudas,
	# e a rota termina no registro da moldura (ligado ao gotejador).
	var on_trails := true
	var reaches_valve := true
	for i in RestorationWorld.GARDENS.size():
		var route := RestorationWorld.irrigation_route(i)
		reaches_valve = reaches_valve and route[route.size() - 1] == RestorationWorld.garden_valve(i) and route[0].distance_to(RestorationWorld.CISTERN) < 40
		for s in range(route.size() - 1):
			var a: Vector2 = route[s]
			var b: Vector2 = route[s + 1]
			for k in int(a.distance_to(b)) + 1:
				var point := a.move_toward(b, k)
				var covered := RestorationWorld.bed_frame(i).grow(24.0).has_point(point) and not Rect2(RestorationWorld.GARDENS[i] - RestorationWorld.BED_SOIL, RestorationWorld.BED_SOIL * 2).has_point(point)
				for trail: Rect2 in RestorationWorld.CLEARING_TRAILS:
					covered = covered or trail.grow(8.0).has_point(point)
				for g in RestorationWorld.GARDENS.size():
					if g != i and RestorationWorld.bed_frame(g).has_point(point): covered = false
				on_trails = on_trails and covered
	check(on_trails, "rede de irrigação desenhada só sobre as trilhas (sem linhas cruzando a tela)")
	check(reaches_valve, "rede sai da cisterna e chega ao registro de cada canteiro")
	var world_draws := [0]
	scene.world.draw.connect(func() -> void: world_draws[0] += 1)
	var dt := 1.0 / 60.0
	var cutscene_ok := true
	# Quadros reais (o desenho acontece), mas o relógio da cena é fixo em 60 qps.
	scene.set_process(false)
	scene.play_cutscene(scene._storm_scene())
	var frames := 0
	var cine_time := 0.0
	var centers: Array[Vector2] = []
	var gaps: Array[bool] = []
	var zooms: Array[float] = []
	var gap := true
	var shaking: Array[bool] = []
	var max_flash := 0.0
	var max_splashes := 0
	var max_wet := 0.0
	var max_sway := 0.0
	var drop_moves := true
	var seen_rain_frames := 0
	var rain_layer_redraws: int = scene.weather.redraws
	var alpha_steps := 0.0
	var last_alpha := 0.0
	var agitated := false
	var flow_before: float = scene.world.wetland_water.flow_time
	while scene.cutscene_active() and frames < 60 * 90:
		if not scene.dialogue.is_empty():
			scene._finish_typing()
			scene._advance_dialogue()
			gap = true
		else:
			cine_time += dt
		var before_y: float = scene.weather.planes_y[2]
		var was_raining: bool = scene.rain_on
		scene._process(dt)
		await process_frame
		frames += 1
		if scene.dialogue.is_empty() and scene.cutscene_active():
			centers.append(scene.cine_clamp(scene.camera.position, scene.camera.zoom.x))
			zooms.append(scene.camera.zoom.x)
			shaking.append(scene.cine_shake > 0.0)
			gaps.append(gap)
			gap = false
		if scene.rain_on and was_raining:
			seen_rain_frames += 1
			drop_moves = drop_moves and scene.weather.planes_y[2] > before_y
		alpha_steps = maxf(alpha_steps, absf(scene.rain_alpha - last_alpha))
		last_alpha = scene.rain_alpha
		max_flash = maxf(max_flash, scene.weather.flash)
		max_splashes = maxi(max_splashes, scene.weather.splash_list.size())
		max_wet = maxf(max_wet, scene.weather.wetness)
		max_sway = maxf(max_sway, absf(scene.world.seedling_sway(3)))
		agitated = agitated or scene.world.rain_intensity > 0.5
	cutscene_ok = not scene.cutscene_active()
	check(cutscene_ok, "temporal termina sem travar (%.1f s de animação)" % cine_time)
	check(cine_time > 23.0 * 0.8 and cine_time < 23.0 * 1.2, "duração parecida com a original (~23 s): %.1f s" % cine_time)
	# Saltos e trancos: deslocamento do centro por quadro (em pixels de tela = mundo × zoom) e variação dessa velocidade.
	var max_step := 0.0
	var max_jerk := 0.0
	for i in range(1, centers.size()):
		if gaps[i] or (i >= 2 and gaps[i - 1]):
			continue
		max_step = maxf(max_step, centers[i].distance_to(centers[i - 1]) * zooms[i])
		if i >= 2 and not shaking[i] and not shaking[i - 1] and not shaking[i - 2]:
			max_jerk = maxf(max_jerk, ((centers[i] - centers[i - 1]) - (centers[i - 1] - centers[i - 2])).length() * zooms[i])
	check(centers.size() > 600 and max_step < 14.0, "câmera sem saltos: maior passo %.1f px de tela por quadro" % max_step)
	check(max_jerk < 3.0, "câmera sem paradas bruscas: maior variação de velocidade %.2f px/quadro" % max_jerk)
	check(seen_rain_frames > 300 and drop_moves, "gotas caem a cada quadro enquanto chove")
	check(alpha_steps < 0.02, "chuva entra e sai em fade gradual (passo máx. %.3f por quadro)" % alpha_steps)
	check(scene.weather.get_parent() is CanvasLayer and scene.weather.redraws - rain_layer_redraws > 300, "chuva desenhada na própria CanvasLayer")
	check(world_draws[0] > 0 and world_draws[0] <= 30, "cenário estático não é redesenhado por quadro (%d redesenhos em %d quadros)" % [world_draws[0], frames])
	check(max_flash > 0.5, "relâmpago com clarão (pico %.2f)" % max_flash)
	check(max_splashes > 10 and max_wet > 0.4, "respingos (%d) e poças (umidade %.2f) durante a chuva" % [max_splashes, max_wet])
	check(max_sway > 0.05 and agitated and scene.world.wetland_water.flow_time > flow_before, "mudas balançam e o córrego fica agitado com a chuva")
	check(is_zero_approx(scene.world.pollution) and is_equal_approx(scene.world.bloom, 1.0) and not scene.rain_on, "temporal limpa o córrego e faz as mudas crescerem")
	check(scene.cine_shake == 0.0, "tremor do trovão termina amortecido")
	for i in 60 * 30:
		scene._process(dt)
		if scene.world.is_processing(): scene.world._process(dt)
	check(scene.weather.idle() and not scene.weather.visible and not scene.world.is_processing(), "depois da chuva nada fica animando à toa")
	scene.queue_free()
	await process_frame
	await storm_skip()

## Esc no meio da tempestade restaura câmera, luz, chuva, poças, tremor e som.
func storm_skip() -> void:
	var scene = await storm_scene_fresh()
	scene.play_cutscene(scene._storm_scene())
	var frames := 0
	while scene.cutscene_active() and frames < 60 * 40 and not (scene.rain_on and scene.cine_shake > 0.0):
		if not scene.dialogue.is_empty():
			scene._finish_typing()
			scene._advance_dialogue()
		scene._process(1.0 / 60.0)
		frames += 1
	check(scene.rain_on and scene.cine_shake > 0.0, "pular: chuva e trovão em andamento")
	scene.cutscene.skip()
	scene._process(1.0 / 60.0)
	var audio := root.get_node("AudioManager")
	check(not scene.cutscene_active() and not scene.rain_on and scene.rain_alpha == 0.0 and scene.weather.wetness == 0.0 and scene.weather.flash == 0.0, "pular: chuva, poças e clarão somem na hora")
	check(scene.cine_shake == 0.0 and scene.world_tint().is_equal_approx(Color(1.0, 0.93, 0.80)), "pular: tremor zerado e luz final")
	check(scene.camera.zoom.is_equal_approx(Vector2.ONE * 1.5) and scene.camera.position.distance_to(scene.player_position - Vector2(0, 100)) < 1.5, "pular: câmera volta ao jogador")
	check(is_zero_approx(audio.rain_target) and is_zero_approx(audio.rain_amount), "pular: som da chuva desligado")
	check(is_zero_approx(scene.world.pollution) and is_equal_approx(scene.world.bloom, 1.0) and is_zero_approx(scene.world.rain_intensity), "pular: córrego limpo, mudas crescidas e sem vento")
	scene.queue_free()
	await process_frame

## Rede sem trechos repetidos (a vala tem alfa) e mudas retas quando a chuva para.
func irrigation_and_sway() -> void:
	var segments := RestorationWorld.irrigation_segments()
	var overlap := false
	for a in segments.size():
		for b in range(a + 1, segments.size()):
			var r1 := Rect2(segments[a][0], segments[a][1] - segments[a][0]).abs()
			var r2 := Rect2(segments[b][0], segments[b][1] - segments[b][0]).abs()
			var inter := r1.intersection(r2)
			# Encostar num ponto (junção) é normal; sobrepor ao longo do trecho não.
			if r1.intersects(r2, true) and maxf(inter.size.x, inter.size.y) > 0.5:
				overlap = true
	var trunk_ok := true
	for i in RestorationWorld.GARDENS.size():
		var route := RestorationWorld.irrigation_route(i)
		var covered := false
		for segment in segments:
			var r := Rect2(segment[0], segment[1] - segment[0]).abs().grow(0.5)
			covered = covered or (r.has_point(route[1]) and r.has_point(route[2]))
		trunk_ok = trunk_ok and covered
	check(not overlap and trunk_ok, "tronco da irrigação desenhado uma vez só (sem faixas mais escuras), cobrindo todos os ramais")
	var scene = await storm_scene_fresh()
	var world: RestorationWorld = scene.world
	world.set_rain_intensity(1.0)
	# Momento em que a cova 0 está reta (degrau 0) mas outras covas estão inclinadas.
	var found := false
	for i in 4000:
		world._process(0.01)
		var others := 0.0
		for k in range(1, 24): others = maxf(others, absf(roundf(world.seedling_sway(k) / RestorationWorld.SWAY_STEP)))
		if roundi(world.seedling_sway(0) / RestorationWorld.SWAY_STEP) == 0 and others > 0.0:
			found = true
			break
	world.seedling_layer.queue_redraw()
	await process_frame
	await process_frame
	check(found and world.drawn_max_skew > 0.0, "chuva inclina mudas de outras covas com a cova 0 reta")
	world.set_rain_intensity(0.0)
	await process_frame
	await process_frame
	check(is_zero_approx(world.drawn_max_skew) and not world.is_processing(), "chuva parou: todas as mudas voltam retas na hora")
	# Clarão sem chuva (passo "flash" isolado) precisa acender.
	scene.weather.settle()
	scene.weather.advance(1.0 / 60.0)
	scene.rain_flash(1.0)
	scene.weather.advance(1.0 / 60.0)
	check(not scene.rain_on and scene.weather.flash > 0.2, "relâmpago acende mesmo sem chuva (%.2f)" % scene.weather.flash)
	check(Cutscene.holds_camera({"do": "tint", "wait": true}) and Cutscene.holds_camera({"do": "shake", "wait": true}) and not Cutscene.holds_camera({"do": "tint"}) and not Cutscene.holds_camera({"do": "sfx"}) and not Cutscene.holds_camera({"do": "cam"}), "tint/shake bloqueantes param a câmera; paralelos e instantâneos não")
	scene.queue_free()
	await process_frame
