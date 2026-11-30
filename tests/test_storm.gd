extends SceneTree
## Capítulo 3 — A Grande Chuva: regras dos desafios, save/checkpoints, Saúde de
## VerdeVale, campanha completa pela API (sem softlock), encerramento e menu.
## Usa o save isolado de teste (TestStorage); nada toca o save do jogador.
const Solution = preload("res://tests/storm_solution.gd")
var failures := 0

func _init() -> void:
	call_deferred("run")

func run() -> void:
	health_rules()
	shelter_rules()
	ecopoint_rules()
	drainage_rules()
	slope_and_bridge_rules()
	save_rules()
	game_state_rules()
	await campaign()
	await checkpoint_reload()
	await ending_escapes()
	await party_everyone_visible()
	await complete_load()
	await menu_and_invite()
	print("CAPÍTULO 3: %d falha(s)" % failures)
	quit(failures)

func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)

# --- Regras ----------------------------------------------------------------------------
func health_rules() -> void:
	var all: Array = VillageHealth.ACHIEVEMENTS.keys()
	check(VillageHealth.percent(all) == 100, "todas as conquistas (com as do Cap. 3) somam 100%")
	var chapter3: Array = all.filter(func(id: String) -> bool: return int(VillageHealth.ACHIEVEMENTS[id].chapter) == 3)
	check(chapter3.size() == 4 and VillageHealth.percent(chapter3) == 20, "quatro conquistas do Cap. 3 valem 20%")
	check(VillageHealth.implied_by_progress(true, true, true).size() == 11, "save do jogo concluído recebe as conquistas dos três capítulos")

func shelter_rules() -> void:
	for i in StormTask.ROUNDS.size():
		var result := StormTask.evaluate_route(i, StormTask.reference_route(i))
		check(result.ok and result.time <= StormTask.ROUNDS[i].limit, "rodada %d: rota de referência aprovada (%d min)" % [i + 1, result.time])
		if i > 0:
			var before: Array = StormTask.ROUNDS[i - 1].flooded
			check(before.all(func(edge: int) -> bool: return StormTask.ROUNDS[i].flooded.has(edge)), "rodada %d: trilhas alagadas só aumentam" % (i + 1))
	var traps: Array = Solution.trap_routes()
	check(StormTask.evaluate_route(1, traps[0]).reason == "escada", "Dona Cida não sobe a escadaria (armadilha do caminho curto)")
	check(StormTask.evaluate_route(2, traps[1]).reason == "parada", "Tiago precisa passar na oficina")
	var flooded := [StormTask.edge_between("pier", "margem"), StormTask.edge_between("margem", "oficina"), StormTask.edge_between("oficina", "praca"), StormTask.edge_between("praca", "abrigo")]
	check(StormTask.evaluate_route(1, [StormTask.edge_between("horta", "abrigo")]).reason == "alagada", "trilha alagada reprova")
	check(StormTask.evaluate_route(0, flooded).reason in ["desconectado", "alagada"], "rota que não sai do morador reprova")
	check(StormTask.evaluate_route(0, [StormTask.edge_between("pier", "pomar"), StormTask.edge_between("pomar", "trilha"), StormTask.edge_between("trilha", "escada"), StormTask.edge_between("escada", "abrigo")]).reason == "lento", "rota longa demais reprova pelo tempo")
	check(StormTask.evaluate_route(0, []).reason == "vazio" and StormTask.evaluate_route(0, [99, -3, "x"]).reason == "vazio", "traçado vazio ou inválido não quebra")
	var task := StormTask.new()
	check(task.submit_route(StormTask.reference_route(0)).reason == "fora", "rotas só valem durante o desafio")
	task.begin()
	task.submit_route(traps[1])
	check(task.route_fails == 1 and task.sheltered.is_empty(), "rota reprovada conta na nota e não leva ninguém")
	for edges in Solution.routes(): task.submit_route(edges)
	check(task.sheltered == ["bento", "cida", "tiago"] and task.stage == StormTask.Stage.ECOPOINT, "três moradores no abrigo liberam o ecoponto")

func eco_task() -> StormTask:
	var task := StormTask.new()
	task.begin()
	for edges in Solution.routes(): task.submit_route(edges)
	return task

func ecopoint_rules() -> void:
	var task := eco_task()
	check(task.load_barrel("b1") and task.load_barrel("b2") and not task.load_barrel("b3"), "carrinho leva só dois tambores")
	task.unload()
	check(task.trips == 1 and task.lost.is_empty() and task.barrel_state("vazio") == "submerso", "maré 1 alaga a faixa da beira; o vazio afunda sem perigo")
	for trip in Solution.ECOPOINT.slice(1):
		for id in trip: task.load_barrel(id)
		task.unload()
	check(task.oil_saved() == 6 and task.lost.is_empty() and task.stage == StormTask.Stage.DRAINAGE, "ordem de referência salva os seis tambores")
	var bad := eco_task()
	bad.load_barrel("vazio")
	bad.load_barrel("b1")
	bad.unload()
	check(bad.lost == ["b2"], "levar o vazio deixa um tambor de óleo para a água")
	bad.load_barrel("b5")
	bad.load_barrel("b6")
	bad.unload()
	check(bad.lost.has("b3") and bad.lost.has("b4"), "pular a faixa do meio perde os tambores dela")
	bad.load_barrel("b3")
	bad.unload()
	check(bad.stage == StormTask.Stage.DRAINAGE and bad.rating() == 2, "depois da última maré o desafio termina sem travar (perda pesa na nota)")
	check(not bad.load_barrel("b1") and bad.unload().is_empty(), "nada de carregar fora do desafio")

func drainage_rules() -> void:
	var empty := StormTask.simulate({})
	check(not empty.ok and empty.flows[0].outcome == "casa" and empty.flows[1].outcome == "casa", "sem peças, as duas enxurradas descem para as casas")
	var reference := StormTask.simulate(Solution.DRAINAGE)
	check(reference.ok and reference.flows[0].outcome == "jardim" and reference.flows[1].outcome == "brejo", "referência: jardim de chuva e brejo bebem a água")
	check(not StormTask.can_place(Vector2i(1, 2), "vala") and not StormTask.can_place(Vector2i(3, 1), "jardim") and not StormTask.can_place(Vector2i(1, 5), "saco"), "pedra, raízes e casas não recebem peças")
	check(not StormTask.valid_pieces({Vector2i(0, 1): "jardim", Vector2i(0, 2): "jardim"}), "limite de peças respeitado")
	check(StormTask.simulate({Vector2i(4, 3): "saco"}).flows[1].outcome == "rua", "saco sozinho só empurra a água até a rua")
	var sealed := StormTask.simulate({Vector2i(2, 2): "saco", Vector2i(3, 2): "saco"})
	check(sealed.flows[0].outcome in ["poca", "casa", "rua"] and not sealed.ok, "água presa empoça e reprova")
	var task := eco_task()
	for trip in Solution.ECOPOINT:
		for id in trip: task.load_barrel(id)
		task.unload()
	check(not task.install_drainage({}), "instalar exige uma rede aprovada")
	task.test_drainage(Solution.DRAINAGE)
	check(task.install_drainage(Solution.DRAINAGE) and task.stage == StormTask.Stage.SLOPE and task.drain_tests == 1, "rede aprovada é instalada e libera a encosta")

func slope_task() -> StormTask:
	var task := eco_task()
	for trip in Solution.ECOPOINT:
		for id in trip: task.load_barrel(id)
		task.unload()
	task.install_drainage(Solution.DRAINAGE)
	return task

func slope_and_bridge_rules() -> void:
	var task := slope_task()
	check(task.plant(0, "Ingá") == "", "plantar exige cavar antes")
	task.dig(0)
	check(task.plant(0) == "ok" and task.planted == [0] and task.rating() == 3 and not task.penalties().has("mudas"), "a muda certa da cova é plantada automaticamente, sem escolha nem penalidade")
	for i in 4:
		task.dig(i)
		task.plant(i, Solution.SLOPE[i])
	check(task.stage == StormTask.Stage.BRIDGE, "quatro mudas certas firmam a encosta e levam à ponte")
	check(not task.hammer(true), "martelar só depois de ver a cheia na ponte")
	task.see_bridge()
	task.hammer(false)
	for i in StormTask.NAILS: task.hammer(true)
	check(task.stage == StormTask.Stage.FINALE and task.repair_misses == 1, "quatro pregos terminam o reparo")
	check(task.finish() and task.stage == StormTask.Stage.COMPLETE and task.rating() == 3, "final conclui o capítulo com três estrelas (erros dentro da folga)")

func save_rules() -> void:
	var task := slope_task()
	task.dig(0)
	task.plant(0, "Ingá")
	task.route_fails = 2
	var copy := StormTask.new()
	copy.restore(JSON.parse_string(JSON.stringify(task.snapshot())))
	check(copy.stage == StormTask.Stage.SLOPE and copy.planted == [0] and copy.route_fails == 2 and copy.oil_saved() == 6, "checkpoint repete as ações e volta à mesma etapa")
	var cheat := StormTask.new()
	cheat.restore({"version": 1, "begun": true, "finished": true, "nails": 4, "bridge_seen": true})
	check(cheat.stage == StormTask.Stage.SHELTER, "save adulterado não pula etapas")
	var junk := StormTask.new()
	junk.restore({"version": 1, "begun": true, "routes": "x", "eco": [5, null], "drain": [[1, "a"]], "slope": [[0]], "route_fails": INF})
	check(junk.stage == StormTask.Stage.SHELTER and junk.route_fails == 0, "valores inválidos são ignorados sem erro")
	var old := StormTask.new()
	old.restore({"stage": 5})
	check(old.stage == StormTask.Stage.BRIEFING, "save sem versão recomeça o capítulo")
	var legacy := slope_task()
	legacy.dig(0)
	var legacy_data: Dictionary = legacy.snapshot()
	legacy_data.slope = [[0, "Ingá"]]
	legacy_data.slope_errors = 4
	var reloaded := StormTask.new()
	reloaded.restore(legacy_data)
	check(reloaded.planted == [0] and reloaded.rating() == 3, "save antigo com escolhas de espécie carrega a encosta sem penalidade")

func game_state_rules() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	check(not gs.storm_completed and gs.storm_progress.is_empty(), "save antigo (sem Cap. 3) carrega com o capítulo novo")
	gs._apply_save({"exploration_completed": true, "storm_completed": true, "storm_progress": {"version": 1}})
	check(not gs.storm_completed and gs.storm_progress.is_empty(), "Cap. 3 só vale depois do Cap. 2")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true, "storm_completed": true})
	check(gs.storm_completed and gs.health_done.has("encosta_firme") and gs.health_percent() == 70, "jogo concluído: história completa leva a 70%")
	gs._apply_save({})
	gs.enter_chapter(3)
	check(not gs.transitioning, "Capítulo 3 bloqueado antes de concluir o Capítulo 2")

# --- Campanha completa -----------------------------------------------------------------
func new_scene(persist := false):
	var scene = load("res://scenes/storm.tscn").instantiate()
	scene.persist_progress = persist
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	return scene

func settle(scene) -> void:
	for i in 4:
		if scene.cutscene_active():
			scene.cutscene.skip()
		while not scene.dialogue.is_empty():
			scene._advance_dialogue()
		await process_frame

func reachable(scene, point: Vector2) -> bool:
	for radius in [24, 36, 48, 60]:
		for k in 16:
			var candidate: Vector2 = point + Vector2.RIGHT.rotated(TAU * k / 16.0) * radius
			if scene.can_stand(candidate):
				return true
	return false

func targets_ok(scene, label: String) -> void:
	var targets: Array = scene.objective_targets()
	var ok := not targets.is_empty()
	for target in targets:
		ok = ok and reachable(scene, target.position)
	check(ok, "seta e alvos acessíveis: " + label)
	# Nada (Lia, morador, placa) "rouba" a interação de quem está junto ao alvo.
	var keep: Vector2 = scene.player_position
	var own := true
	for target in targets:
		scene.player_position = target.position + Vector2(0, 6)
		scene.interaction_revision = -1
		own = own and str(scene.nearest_interaction().get("id", "")) == target.id
	scene.player_position = keep
	scene.interaction_revision = -1
	check(own, "a interação mais próxima de cada alvo é o próprio alvo: " + label)
	# Mapa (M): os mesmos alvos destacados, com ícone próprio e rótulos sem sobreposição.
	var layout: Dictionary = scene.map_layout()
	var highlighted: Array = layout.icons.filter(func(icon: Dictionary) -> bool: return icon.objective)
	var same := highlighted.size() == targets.size()
	for target in targets:
		same = same and highlighted.filter(func(icon: Dictionary) -> bool: return icon.id == target.id and icon.icon == target.icon).size() == 1
	var icons_ok: bool = layout.icons.all(func(icon: Dictionary) -> bool: return HudIcons.has_icon(icon.icon) and icon.icon != "flag")
	var overlap := false
	for i in layout.labels.size():
		for j in range(i + 1, layout.labels.size()):
			overlap = overlap or layout.labels[i].rect.intersects(layout.labels[j].rect)
	check(same and icons_ok and not overlap, "mapa destaca os alvos da etapa com ícones próprios: " + label)
	scene._open_map()
	check(scene.modal_kind == "map", "mapa (M) abre: " + label)
	scene._close_modal()

func campaign() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	var scene = await new_scene()
	check(scene.cutscene_active() and scene.storm.stage == StormTask.Stage.BRIEFING, "abertura em cutscene com a cartela do capítulo")
	await settle(scene)
	check(scene.storm.stage == StormTask.Stage.SHELTER, "abertura leva ao desafio do abrigo")
	check(scene.rain_on and scene.weather.raining and root.get_node("AudioManager").weather == "rain", "a chuva cai durante o capítulo")
	check(not (scene.world as StormWorld).fauna_visible() and (scene.world as StormWorld).birdsong_level() == 0.0, "pássaros e borboletas da vila somem durante a chuva")
	var env = root.get_node("AudioManager").environment
	check(env.birdsong_for(scene) == 0.0 and env.bird_rate(env.birdsong_for(scene)) == 0.0, "áudio: nenhum canto de pássaro durante a chuva")
	check(env.ground_wet(scene) and env.wet_surface(env.surface_at(scene.world, Vector2(500, 650)), env.ground_wet(scene)) == "wet_grass", "áudio: passos na grama soam molhados durante a chuva")
	targets_ok(scene, "abrigo")
	scene._pause()
	check(scene.modal_kind == "pause", "pausa abre durante a chuva")
	scene._close_modal()
	await process_frame
	Solution.solve_shelter(scene)
	await settle(scene)
	check(scene.storm.stage == StormTask.Stage.ECOPOINT and gs.health_done.has("moradores_seguros") and not is_instance_valid(scene.modal), "abrigo concluído: moradores em segurança")
	var people: Dictionary = scene.villagers.present()
	check(people.bento.position == scene.villagers.SHELTER_SPOTS.bento and people.carlos.position == scene.villagers.ECOPOINT_CARLOS, "moradores no abrigo; Carlos ajuda no ecoponto")
	targets_ok(scene, "ecoponto")
	for id in StormTask.BARRELS:
		check(reachable(scene, StormTask.BARRELS[id].position), "tambor acessível: " + id)
	await cart_checks(scene)
	Solution.solve_ecopoint(scene)
	await settle(scene)
	check(scene.storm.stage == StormTask.Stage.DRAINAGE and scene.storm.oil_saved() == 6 and gs.health_done.has("ecoponto_protegido"), "ecoponto protegido com os seis tambores")
	var eco_world: StormWorld = scene.world
	eco_world.eco_shown = 3.0
	var rows: Array = eco_world.eco_rows()
	var lefts := {}
	var hugs := true
	for item in rows:
		lefts[int(item[1])] = true
		hugs = hugs and is_equal_approx(item[2], eco_world.river_shape.spans[eco_world.river_shape.row_of(item[0])].x)
	check(rows.size() > 8 and lefts.size() > 4 and hugs, "cheia do ecoponto segue o contorno do rio (bordas irregulares, não um retângulo)")
	check((scene.world as StormWorld).eco_band == 3, "a maré do ecoponto subiu em três etapas")
	targets_ok(scene, "drenagem")
	Solution.solve_drainage(scene)
	await settle(scene)
	check(scene.storm.stage == StormTask.Stage.SLOPE and gs.health_done.has("enxurrada_desviada"), "enxurrada desviada")
	targets_ok(scene, "encosta")
	# Encosta: minijogo de plantio direto em Cavar → Plantar → Aguar, com a muda certa.
	scene.player_position = StormTask.SLOPE_POINTS[0] + Vector2(0, 24)
	scene.interaction_revision = -1
	scene.interact()
	check(scene.modal_kind == "planting" and is_instance_valid(scene.planting), "cova abre o minijogo de plantio")
	var plan: Array = scene.planting.plan
	check(plan == [PlantingMinigame.Step.DIG, PlantingMinigame.Step.PLANT, PlantingMinigame.Step.WATER] and scene.planting.step == PlantingMinigame.Step.DIG and scene.planting.choice_grid == null, "cova começa em 1 Cavar, sem o passo de escolher a planta")
	check(scene.planting.species == StormTask.SLOPE_SPECIES[0] and scene.modal_column.get_child(0).name == "SlopeSeedling" and scene.slope_seedling_text(0).begins_with("Muda de ingá"), "a cova mostra a muda certa com a frase da raiz")
	scene._close_modal()
	await process_frame
	check(not is_instance_valid(scene.modal) and not scene.field_action.holding, "Esc fecha o plantio e solta a pose")
	check(Solution.solve_slope(scene), "as quatro covas são plantadas pelo minijogo")
	await settle(scene)
	check(scene.storm.stage == StormTask.Stage.BRIDGE and gs.health_done.has("encosta_firme") and scene.slope_firm >= 1.0, "encosta firme com raízes")
	check(root.get_node("AudioManager").weather == "storm", "clímax em tempestade")
	targets_ok(scene, "ponte")
	var sw: StormWorld = scene.world
	var roots_before: int = sw.roots_draws
	check(sw.roots_layer.visible and roots_before >= 1, "raízes da mata já estão no barranco antes da cena (sem crescer)")
	root_geometry(sw)
	scene.player_position = scene.BRIDGE_POINT + Vector2(-30, 0)
	scene.interaction_revision = -1
	scene.interact()
	check(scene.cutscene_active() and scene.storm.bridge_seen, "cena da cheia na ponte")
	# Roda a cena quadro a quadro: só a água sobe, gradual até o pico, e depois baixa um pouco.
	var levels: Array = []
	for i in 800:
		if not scene.cutscene_active(): break
		if not scene.dialogue.is_empty(): scene._advance_dialogue()
		scene._process(0.05)
		levels.append(sw.surge)
	var peak := levels.find(levels.max())
	var rising := true
	for i in range(1, peak + 1):
		rising = rising and levels[i] >= levels[i - 1] - 0.0001
	check(not scene.cutscene_active() and levels.max() >= 0.99 and rising and peak > 20, "a cheia sobe pelo barranco de forma monotônica até o pico (%d quadros)" % peak)
	check(levels[-1] < levels.max() and levels[-1] > 0.7, "depois do pico a água estabiliza um pouco mais baixa")
	check(sw.roots_draws == roots_before, "raízes estáticas: a camada não é redesenhada na cena (só a água anima)")
	Solution.solve_repair(scene)
	await process_frame
	check(scene.storm.stage == StormTask.Stage.FINALE and scene.cutscene_active(), "reparo concluído abre o final")
	await settle(scene)
	check(scene.storm.stage == StormTask.Stage.COMPLETE and gs.storm_completed, "capítulo e jogo concluídos")
	check(not scene.rain_on and scene.rainbow >= 1.0 and scene.festive, "chuva passou, arco-íris e festa na praça")
	check((scene.world as StormWorld).fauna_visible(), "a fauna da vila volta quando a chuva passa")
	# Arco-íris ancorado no mundo, atrás de personagens e props, suave.
	var bow: Node2D = sw.rainbow_layer
	var in_screen_layer := false
	var parent: Node = bow.get_parent()
	while parent != null:
		in_screen_layer = in_screen_layer or parent is CanvasLayer
		parent = parent.get_parent()
	var bow_at: Vector2 = bow.global_position
	scene.camera.position += Vector2(300, 120)
	check(not in_screen_layer and bow.global_position == bow_at and bow.z_as_relative and sw.z_index + bow.z_index < scene.player_visual.z_index and sw.z_index + bow.z_index < 0, "arco-íris fixo no mundo, atrás de personagens e props")
	check(sw.rainbow_alpha() <= StormWorld.RAINBOW_MAX_ALPHA and StormWorld.RAINBOW_MAX_ALPHA <= 0.3 and (bow.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "arco-íris suave (alfa máximo %.2f, mistura aditiva)" % StormWorld.RAINBOW_MAX_ALPHA)
	# A cheia recua até o leito (monotônico) e deixa só chão molhado por um tempo.
	var recede: Array = []
	for i in 80:
		sw._process(0.1)
		recede.append(sw.eco_shown)
	var falling := true
	for i in range(1, recede.size()):
		falling = falling and recede[i] <= recede[i - 1] + 0.0001
	check(sw.eco_band == 0 and sw.surge == 0.0 and sw.flood == 0.0 and falling and recede[-1] == 0.0, "depois da chuva a água recua até o leito normal, sempre baixando")
	check(sw.wet_mark > 0.0, "a margem fica molhada por um tempo depois do recuo")
	for i in 70:
		sw._process(1.0)
	check(sw.flood_idle() and sw.eco_rows().is_empty(), "um minuto depois nada da cheia permanece")
	check(root.get_node("AudioManager").environment.birdsong_for(scene) > 0.0, "áudio: os pássaros voltam a cantar quando a chuva passa")
	check(scene.modal_kind == "journey" and scene.journey_rows().size() == 3, "resumo da jornada com os três capítulos")
	check(gs.health_percent() == 70, "história completa: Saúde de VerdeVale em 70%")
	scene._start_ending()
	await process_frame
	check(is_instance_valid(scene.ending) and scene.ui_busy(), "epílogo e créditos em tela cheia")
	check(scene.ending.cards[2].text.contains("100%"), "epílogo convida a ajudar os moradores que faltam")
	scene.ending.next()
	scene.ending.next()
	scene.ending.next()
	check(scene.ending.phase == EndingSequence.Phase.CREDITS, "cartelas do epílogo levam aos créditos")
	check(no_movement(scene), "ninguém anda durante os créditos")
	scene.ending.skip()
	check(scene.ending.phase == EndingSequence.Phase.END, "créditos terminam em FIM — Obrigado por jogar")
	scene.ending.next()
	await process_frame
	check(not is_instance_valid(scene.ending) and not scene.ui_busy(), "depois do FIM, exploração livre")
	scene._process(100.0)
	check(scene.rainbow == 0.0 and not (scene.world as StormWorld).rainbow_layer.visible, "na exploração livre o arco-íris some devagar")
	var free_people: Dictionary = scene.villagers.present()
	check(free_people.cida.position == scene.villagers.VILLAGE.cida.position and scene.villagers._quest_mark("cida") == "!", "moradores voltam aos seus lugares com as tarefas da Saúde")
	var carlos_text := said(scene, "carlos")
	check(carlos_text.contains("Grande Chuva") and not carlos_text.contains("Clareira") and not carlos_text.contains("temporal"), "depois da festa Carlos fala da Grande Chuva vencida, não da clareira")
	scene._close_modal()
	gs.villager_progress["bento"] = {"done": true} # Só a fala: sem somar conquista aqui.
	check(said(scene, "bento").contains("Grande Chuva"), "depois da festa Seu Bento lembra da Grande Chuva")
	gs.villager_progress.erase("bento")
	check(scene.objective_label.text.contains("Grande Chuva") or scene.objective_label.text.contains("venceu"), "HUD mostra a vila salva")
	scene.queue_free()
	await process_frame

## Checkpoint no save real (isolado): recarregar a cena volta à mesma etapa.
func checkpoint_reload() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	var task := slope_task()
	task.dig(1)
	gs.storm_progress = task.snapshot()
	var scene = await new_scene(true)
	check(scene.storm.stage == StormTask.Stage.SLOPE and scene.storm.dug == [1] and not scene.cutscene_active(), "checkpoint: a cena recarrega na encosta, sem repetir a abertura")
	check(scene.weather.raining and scene.lia_position == scene.LIA_SPOTS[StormTask.Stage.SLOPE], "clima e Lia da etapa restaurados")
	scene.queue_free()
	await process_frame
	gs.storm_progress = {}

func menu_and_invite() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true, "storm_completed": true})
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu._current_chapter() == 2 and menu.info_card.text.contains("Jogo concluído"), "menu mostra o jogo concluído")
	menu._chapters()
	await process_frame
	var row: HBoxContainer = menu.overlay.get_meta("cards")
	check(row.get_child_count() == 3, "janela Capítulos com três cartões")
	var preview: ChapterPreview = row.get_child(2).find_child("Preview", true, false)
	check(preview != null and preview.state == "done" and preview.chapter == 2, "prévia do Capítulo 3 com selo de concluído")
	menu.queue_free()
	await process_frame
	# Fim do Cap. 2 convida para o Cap. 3.
	gs._apply_save({"exploration_completed": true})
	var clearing = load("res://scenes/restoration.tscn").instantiate()
	clearing.persist_progress = false
	root.add_child(clearing)
	await process_frame
	if clearing.cutscene_active(): clearing.cutscene.skip()
	clearing._finish()
	var labels: Array = []
	for child in clearing.modal_column.get_children():
		if child is Button: labels.append(child.text)
	check(labels.size() > 0 and labels[0] == "Seguir para o Capítulo 3", "conclusão do Cap. 2 convida para o Cap. 3")
	clearing.queue_free()
	await process_frame
	gs._apply_save({})

# --- Encerramento: Esc em cada tela termina num estado jogável ---------------------------
## Texto das falas de um morador (todas as páginas) e encerra o diálogo.
func said(scene, id: String) -> String:
	scene.villagers.interact({"id": "npc:" + id, "position": scene.villagers.present()[id].position})
	var text := ""
	for entry in scene.dialogue: text += str(entry.text) + "\n"
	var guard := 0
	while not scene.dialogue.is_empty() and guard < 20:
		scene._advance_dialogue()
		guard += 1
	return text

func key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event

## Teclas de movimento (simuladas) não mexem o jogador enquanto o encerramento está na tela.
func no_movement(scene) -> bool:
	var before: Vector2 = scene.player_position
	var facing: Vector2 = scene.facing
	scene.move_override = Vector2.RIGHT
	scene._process(0.1)
	scene._process(0.1)
	scene.move_override = Vector2.LEFT + Vector2.DOWN
	scene._process(0.1)
	scene.move_override = Vector2.INF
	return scene.player_position == before and scene.facing == facing

func finale_task() -> StormTask:
	var task := slope_task()
	for i in 4:
		task.dig(i)
		task.plant(i, Solution.SLOPE[i])
	task.see_bridge()
	for i in StormTask.NAILS: task.hammer(true)
	return task

## Abre a cena já no final (checkpoint) e roda a festa até o resumo da jornada.
func scene_at_journey():
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	gs.storm_progress = finale_task().snapshot()
	var scene = await new_scene(true)
	scene._start_finale()
	await settle(scene)
	return scene

func playable(scene, label: String) -> void:
	await process_frame
	await process_frame
	var free_people: Dictionary = scene.villagers.present()
	check(not is_instance_valid(scene.ending) and not is_instance_valid(scene.modal) and not scene.ui_busy(), label + ": exploração livre")
	check(not scene.villagers.party and free_people.cida.position == scene.villagers.VILLAGE.cida.position and scene.villagers._quest_mark("cida") == "!", label + ": moradores nos seus lugares com as tarefas")
	var before: Vector2 = scene.player_position
	scene.move_override = Vector2.RIGHT
	scene._process(0.1)
	scene.move_override = Vector2.INF
	check(scene.player_position != before, label + ": o jogador volta a andar")

## Na festa estão todos juntos na praça, e ninguém fica escondido atrás de outro.
func party_everyone_visible() -> void:
	var scene = await scene_at_journey()
	var spots := {"jogador": scene.player_position, "lia": scene.lia_position}
	var people: Dictionary = scene.villagers.present()
	for id in ["carlos", "tiago", "cida", "bento"]:
		check(people.has(id), "festa: %s está na praça" % id)
		if people.has(id): spots[id] = people[id].position
	var close := []
	var ids := spots.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Vector2 = spots[ids[i]]
			var b: Vector2 = spots[ids[j]]
			# Sprites de 32 px: perto demais na horizontal e na vertical, um cobre o outro.
			if absf(a.x - b.x) < 20.0 and absf(a.y - b.y) < 26.0:
				close.append("%s/%s" % [ids[i], ids[j]])
	check(spots.size() == 6 and close.is_empty(), "festa: os seis aparecem sem um cobrir o outro %s" % [close])
	check(scene.villagers.dancing() and scene.party_dancing(), "festa: os moradores, a Lia e o jogador dançam")
	# A dança usa os quadros de caminhada: pulinho, balanço e o corpo virado para a câmera
	# (só de costas no meio de um giro).
	var poses := []
	for i in 16:
		poses.append(PartyDance.pose("carlos", i * 0.25))
	var moves := poses.any(func(p): return p.offset != Vector2.ZERO) and poses.any(func(p): return p.step != poses[0].step)
	check(moves, "festa: a dança tem passos e pulinhos")
	scene.queue_free()
	await process_frame

func ending_escapes() -> void:
	# Esc no resumo da jornada segue para o epílogo; Esc no epílogo vai ao FIM; Esc no FIM termina.
	var scene = await scene_at_journey()
	check(scene.modal_kind == "journey" and scene.villagers.party, "final carregado do checkpoint chega ao resumo da jornada")
	check(no_movement(scene), "ninguém anda com o resumo da jornada aberto")
	scene._input(key(KEY_ESCAPE))
	await process_frame
	check(is_instance_valid(scene.ending) and scene.ending.phase == EndingSequence.Phase.CARDS, "Esc no resumo da jornada abre o epílogo (não prende a festa)")
	check(no_movement(scene), "ninguém anda durante o epílogo")
	scene.ending._input(key(KEY_ESCAPE))
	check(scene.ending.phase == EndingSequence.Phase.END, "Esc no epílogo vai direto ao FIM")
	check(no_movement(scene), "ninguém anda na tela do FIM")
	scene.ending._input(key(KEY_ESCAPE))
	await playable(scene, "Esc no resumo, no epílogo e no FIM")
	scene.queue_free()
	await process_frame
	# Esc no meio dos créditos.
	scene = await scene_at_journey()
	scene._start_ending()
	await process_frame
	for i in 3: scene.ending.next()
	check(scene.ending.phase == EndingSequence.Phase.CREDITS and no_movement(scene), "créditos rolando sem movimento")
	scene.ending._input(key(KEY_ESCAPE))
	scene.ending._input(key(KEY_ESCAPE))
	await playable(scene, "Esc nos créditos")
	scene.queue_free()
	await process_frame
	root.get_node("GameState").storm_progress = {}

# --- Carrinho de mão e pose de empurrar ------------------------------------------------
const DIRS8 := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]

## Desenha o carrinho num nó de teste e devolve quantos tambores apareceram na caçamba.
func drawn_barrels(load: Array, direction: Vector2) -> int:
	var node := Node2D.new()
	node.draw.connect(func() -> void: PushCart.draw_cart(node, Vector2.ZERO, direction, load, 0.0, true, 1.0))
	root.add_child(node)
	PushCart.last_barrels = -1
	node.queue_redraw()
	await process_frame
	await process_frame
	var count := PushCart.last_barrels
	node.queue_free()
	return count

func cart_checks(scene) -> void:
	# Mãos nos cabos em todas as direções (mesmo ponto ACTION_HANDS do quadro do tronco).
	var aligned := true
	for d in DIRS8:
		var hand: Vector2 = PushCart.hand_point(d)
		var grips: Array = PushCart.grips(d)
		var expected: Vector2 = CharacterArt.action_hand(PushCart.dir4(d), PushCart.upper_frame(d)) + PushCart.lean_offset(d)
		var grip_center: Vector2 = grips[0] if PushCart.view(d) == "side" else (grips[0] + grips[1]) * 0.5
		aligned = aligned and hand == expected and grip_center.distance_to(hand) <= 1.0
	check(aligned, "cabos do carrinho alinhados às mãos nas 8 direções")
	# Carrinho à frente na direção do movimento e ordem de desenho por direção.
	check(PushCart.wheel_point(Vector2.RIGHT).x > 20 and PushCart.wheel_point(Vector2.LEFT).x < -20 and PushCart.wheel_point(Vector2.DOWN).y > 10 and PushCart.wheel_point(Vector2.UP).y < -30, "carrinho vai à frente do jogador na direção do movimento")
	check(PushCart.cart_before_player(Vector2.UP) and not PushCart.cart_before_player(Vector2.DOWN) and not PushCart.cart_before_player(Vector2.RIGHT) and not PushCart.cart_before_player(Vector2(-1, -1)), "ordem: subindo o carrinho fica atrás do jogador; descendo e de lado, por cima")
	check(PushCart.view(Vector2(1, 1)) == "side" and PushCart.view(Vector2(-1, -1)) == "side" and PushCart.view(Vector2.DOWN) == "front" and PushCart.view(Vector2.UP) == "back", "vistas do carrinho nas 8 direções (diagonais de perfil, espelhadas)")
	# Roda gira com a distância.
	check(PushCart.wheel_angle(0.0) == 0.0 and is_equal_approx(PushCart.wheel_angle(PushCart.WHEEL_RADIUS), 1.0) and PushCart.wheel_angle(3.0) != PushCart.wheel_angle(9.0), "roda gira conforme a distância (rola sem escorregar)")
	# Tambores na caçamba conforme a carga.
	var counts: Array = []
	for load in [[], ["b1"], ["b1", "vazio"]]:
		counts.append(await drawn_barrels(load, Vector2.RIGHT))
	counts.append(await drawn_barrels(["vazio", "b2"], Vector2.DOWN))
	check(counts == [0, 1, 2, 2], "tambores desenhados dentro da caçamba conforme a carga %s" % [counts])
	# Pose de empurrar só com o carrinho (no ecoponto, sem gesto).
	check(scene.pushing(), "no ecoponto o jogador empurra o carrinho")
	scene.player_position = Vector2(700, 816)
	scene.facing = Vector2.RIGHT
	scene.cart_last = Vector2.INF
	PushCart.last_view = ""
	var before: float = scene.cart_distance
	scene.move_override = Vector2.RIGHT
	for i in 6:
		scene._process(1.0 / 60.0)
		await process_frame
	scene.move_override = Vector2.INF
	scene._process(1.0 / 60.0)
	await process_frame
	check(scene.cart_distance > before + 5.0 and PushCart.last_view == "side", "andando, o carrinho roda (%.1f px) e é desenhado de perfil à frente" % (scene.cart_distance - before))
	var push_speed: float = scene.walk_velocity(Vector2.RIGHT).length()
	check(push_speed < 148.0 and push_speed > 100.0, "passos mais curtos e lentos empurrando o carrinho")
	scene.player_position = StormTask.BARRELS.b1.position + Vector2(0, 14)
	scene.interaction_revision = -1
	scene.interact()
	check(not scene.pushing() and scene.field_action.active, "ao carregar um tambor o jogador solta os cabos (gesto de pegar)")
	await process_frame
	check(scene.cart_node.visible, "durante o gesto o carrinho fica estacionado, apoiado nos pés")
	scene.field_action.advance(5)
	await process_frame
	check(scene.pushing() and scene.storm.cart == ["b1"] and not scene.cart_node.visible, "depois do gesto ele volta a segurar os cabos, com o tambor na caçamba")
	# Esc em vários instantes do gesto de pegar: o tambor volta a aparecer no lugar
	# certo, continua interagível e não duplica (nem some, nem entra no carrinho).
	var esc_ok := true
	for fraction in [0.1, 0.5, 0.7, 0.95]:
		scene.player_position = StormTask.BARRELS.b2.position + Vector2(0, 14)
		scene.interaction_revision = -1
		scene.interact()
		var total: float = scene.field_action.duration
		scene.field_action.advance(total * fraction)
		scene._process(0.0)
		var lifted: bool = scene.field_action.item_lifted()
		var hidden_while_lifted: bool = not lifted or not scene.barrel_nodes.b2.visible
		scene._input(key(KEY_ESCAPE))
		scene._process(1.0 / 60.0)
		scene.interaction_revision = -1
		var near: Dictionary = scene.nearest_interaction()
		var fine: bool = hidden_while_lifted and not scene.field_action.active and scene.barrel_nodes.b2.visible and scene.barrel_nodes.b2.position == StormTask.BARRELS.b2.position and scene.storm.barrel_state("b2") == "margem" and scene.storm.cart.count("b2") == 0 and str(near.get("id", "")) == "barrel:b2" and scene.pushing() and not scene.cart_node.visible
		if not fine:
			print("    Esc em %.2f do gesto: visível=%s estado=%s carrinho=%s alvo=%s" % [fraction, scene.barrel_nodes.b2.visible, scene.storm.barrel_state("b2"), scene.storm.cart, near.get("id", "")])
		esc_ok = esc_ok and fine
	check(esc_ok, "Esc em qualquer instante do gesto de pegar devolve o tambor visível e interagível, sem duplicar")
	# Esc no gesto de descarregar: os tambores continuam no carrinho (nada vai à plataforma).
	scene.player_position = StormTask.PLATFORM + Vector2(0, -40)
	scene.interaction_revision = -1
	scene.interact()
	scene.field_action.advance(scene.field_action.duration * 0.6)
	scene._input(key(KEY_ESCAPE))
	scene._process(1.0 / 60.0)
	check(scene.storm.cart == ["b1"] and scene.storm.on_platform.is_empty() and scene.storm.trips == 0 and scene.barrel_nodes.b1.visible == false and scene.pushing(), "Esc ao descarregar mantém o tambor no carrinho, sem maré")
	# Volta ao estado inicial da solução (o tambor b1 sai do carrinho de novo).
	scene.storm.cart.clear()
	scene.storm.eco_log.clear()

## Save com o jogo concluído: o rio está no leito, sem cheia, sem chão molhado nem arco-íris.
func complete_load() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true, "storm_completed": true})
	var task := finale_task()
	task.finish()
	gs.storm_progress = task.snapshot()
	var scene = await new_scene(true)
	var sw: StormWorld = scene.world
	check(scene.storm.stage == StormTask.Stage.COMPLETE and sw.flood_idle() and sw.eco_band == 0 and sw.eco_rows().is_empty(), "save concluído: a camada de cheia tem nível 0 e não desenha")
	check(sw.rainbow == 0.0 and not sw.rainbow_layer.visible and not scene.rain_on, "save concluído: céu limpo, sem arco-íris preso")
	scene.queue_free()
	await process_frame
	gs.storm_progress = {}

## Raízes só na base dos troncos (curtas) e na face do barranco (finas e baixas):
## nenhum risco longo atravessando a grama.
func root_geometry(sw: StormWorld) -> void:
	var strokes: Array = sw.build_root_strokes()
	var base_ok := true
	var bank_ok := true
	var short_ok := true
	var bases := 0
	var banks := 0
	for stroke in strokes:
		var points: PackedVector2Array = stroke.points
		var length := 0.0
		for i in points.size() - 1:
			var segment := points[i].distance_to(points[i + 1])
			length += segment
			short_ok = short_ok and segment <= 6.0
		if stroke.kind == "base":
			bases += 1
			var near := false
			for tree in StormWorld.BANK_TREES:
				near = near or points[0].distance_to(tree) <= 6.0
			for p in points:
				base_ok = base_ok and StormWorld.BANK_TREES.any(func(tree: Vector2) -> bool: return p.distance_to(tree) <= StormProps.BASE_ROOT_MAX + 4.0)
			base_ok = base_ok and near and length <= StormProps.BASE_ROOT_MAX + 2.0
		else:
			banks += 1
			for p in points:
				var edge: float = sw._bank_edge(p.y)
				bank_ok = bank_ok and p.x >= edge - 16.0 and p.x <= edge + 2.0
			bank_ok = bank_ok and length <= StormProps.BANK_ROOT_MAX + 3.0
	check(bases >= 9 and base_ok, "raízes de apoio só na base dos troncos, curtas (≤ %d px)" % int(StormProps.BASE_ROOT_MAX))
	check(banks >= 20 and bank_ok, "raízes finas só na face do barranco, a no máximo 16 px da água")
	check(short_ok, "nenhum segmento longo atravessando a grama (≤ 6 px)")
