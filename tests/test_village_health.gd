extends SceneTree
## Saúde de VerdeVale (objetivo maior) e moradores com tarefas. Usa o save isolado de teste.
var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	logic()
	await village()
	await story_lines()
	await epilogue_activities()
	print("SAÚDE DE VERDEVALE: %d falha(s)" % failures)
	quit(failures)

func logic() -> void:
	var all: Array = VillageHealth.ACHIEVEMENTS.keys()
	check(VillageHealth.percent(all) == 100, "todas as conquistas somam 100%")
	var totals := VillageHealth.points(all)
	for indicator in VillageHealth.INDICATORS:
		check(totals[indicator] == VillageHealth.INDICATOR_MAX, "indicador completo: " + indicator)
	var story: Array = []
	var sides: Array = []
	for id in all:
		if int(VillageHealth.ACHIEVEMENTS[id].chapter) > 0: story.append(id)
		else: sides.append(id)
	check(VillageHealth.percent(story) == 70 and sides.size() == 3, "a história (3 capítulos) leva a 70%; os 100% exigem os três moradores")
	check(VillageHealth.percent(["inventada", "ponte_sem_cortes", "ponte_sem_cortes"]) == 10, "ids inválidos e repetidos não contam em dobro")
	check(VillageHealth.rank(0)[1] == "Vila em alerta" and VillageHealth.rank(65)[1] == "Vila em equilíbrio" and VillageHealth.rank(100)[1] == "VerdeVale modelo", "faixas da vila por porcentagem")
	check(VillageHealth.next_rank(100).is_empty() and VillageHealth.next_rank(30)[0] == 50, "próxima faixa")
	check(VillageHealth.implied_by_progress(true, false).size() == 3 and VillageHealth.implied_by_progress(true, true).size() == 7 and VillageHealth.implied_by_progress(true, true, true).size() == 11, "saves antigos recebem as conquistas da história")
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "health_done": ["latas_tiago", "x", 5]})
	check(gs.health_done.has("latas_tiago") and gs.health_done.has("ponte_sem_cortes") and not gs.health_done.has("x"), "save valida conquistas e completa as do capítulo 1")
	gs._apply_save({})
	var gains: Array = []
	gs.health_gained.connect(func(id: String, before: int, after: int) -> void: gains.append([id, before, after]))
	check(gs.award_health("primeiro_ipe", false) and not gs.award_health("primeiro_ipe", false) and not gs.award_health("nada", false), "conquista vale uma única vez")
	check(gains.size() == 1 and gains[0][1] == 0 and gains[0][2] == 5, "ganho avisa antes e depois")

func village() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({})
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var people: Dictionary = scene.villagers.present()
	check(people.has("tiago") and people.has("cida") and people.has("bento") and not people.has("carlos"), "vila tem três moradores e Carlos só aparece depois do capítulo 1")
	check(scene.game_hud.health_badge != null and scene.game_hud.health_badge.caption.text == "Vila 0%", "selo da saúde na HUD")
	for id in people:
		check(not scene.can_stand(people[id].position), "morador tem colisão: " + id)
		check(near_reachable(scene, people[id].position), "morador acessível: " + id)
	for can in scene.villagers.CANS:
		check(near_reachable(scene, scene.villagers.CANS[can], true), "lata acessível depois da ponte: " + can)
	# Tiago sem mochila só conversa.
	talk(scene, "tiago")
	check(not gs.villager_state("tiago").get("accepted", false), "Tiago espera o jogador ter mochila")
	scene.task.has_backpack = true
	scene.interaction_revision = -1
	talk(scene, "tiago")
	check(gs.villager_state("tiago").get("accepted", false), "Tiago pede ajuda com as latas")
	for can in scene.villagers.CANS:
		scene.player_position = scene.villagers.CANS[can] + Vector2(0, 16)
		scene.interaction_revision = -1
		scene.interact()
		check(scene.field_action.active, "recolher lata é uma ação animada: " + can)
		scene.field_action.advance(3)
	check(scene.villagers._cans(gs.villager_state("tiago")).size() == 3, "três latas recolhidas")
	talk(scene, "tiago")
	check(gs.villager_state("tiago").get("done", false) and gs.health_done.has("latas_tiago"), "entregar as latas completa a tarefa e soma saúde")
	# Dona Cida precisa do kit do viveiro.
	talk(scene, "cida")
	check(not gs.villager_state("cida").get("done", false), "Dona Cida espera o kit de mudas")
	scene.task.has_seed_kit = true
	scene.interaction_revision = -1
	talk(scene, "cida")
	check(scene.field_action.active and scene.field_action.kind == "plant", "plantar na horta é uma ação animada")
	scene.field_action.advance(3)
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	check(gs.health_done.has("horta_cida"), "muda na horta soma saúde")
	# Seu Bento só comemora depois do córrego limpo.
	talk(scene, "bento")
	check(not gs.health_done.has("peixes_bento"), "Seu Bento espera o córrego ser recuperado")
	gs.restoration_completed = true
	gs.exploration_completed = true
	scene.interaction_revision = -1
	scene._process(0.016)
	check(scene.villagers.present().has("carlos"), "Carlos chega à praça depois do capítulo 1")
	talk(scene, "bento")
	check(gs.health_done.has("peixes_bento"), "Seu Bento comemora os peixes de volta")
	talk(scene, "carlos")
	check(scene.modal_kind == "health", "Carlos resume a vila e abre o painel")
	scene._close_modal()
	await process_frame
	var key := InputEventKey.new()
	key.keycode = KEY_V
	key.pressed = true
	scene._input(key)
	check(scene.modal_kind == "health", "tecla V abre o painel da saúde")
	scene._close_modal()
	for i in range(80): scene.game_hud.health_badge._process(0.5)
	check(scene.game_hud.health_badge.caption.text == "Vila %d%%" % gs.health_percent(), "selo acompanha os ganhos")
	scene.queue_free()
	await process_frame
	gs._apply_save({"exploration_completed": true})
	var clearing = load("res://scenes/restoration.tscn").instantiate()
	clearing.persist_progress = false
	root.add_child(clearing)
	await process_frame
	clearing.cutscene.skip()
	check(clearing.villagers.present().keys() == ["bento"], "na clareira só o Seu Bento aparece, pescando no lago")
	check(not clearing.can_stand(Villagers_position(clearing)) and near_reachable(clearing, Villagers_position(clearing)), "Seu Bento acessível na clareira")
	talk(clearing, "bento")
	check(clearing.dialogue.is_empty() and not gs.health_done.has("peixes_bento"), "na investigação Seu Bento dá uma pista, sem conquista")
	# Canto dos pássaros na clareira acompanha a recuperação (e não cai abaixo da Saúde).
	var env = root.get_node("AudioManager").environment
	var start_level: float = env.birdsong_for(clearing)
	var stage: int = clearing.recovery.stage
	clearing.recovery.stage = RestorationTask.Stage.COMPLETE
	var end_level: float = env.birdsong_for(clearing)
	clearing.recovery.stage = stage
	check(start_level > 0.0 and start_level < end_level and is_equal_approx(end_level, 1.0), "canto na clareira cresce com a recuperação (%.2f → %.2f)" % [start_level, end_level])
	clearing.queue_free()
	await process_frame
	gs._apply_save({})

## Falas acompanham a campanha: Cap. 2 pendente (clareira), Cap. 3 pendente (temporal)
## e Cap. 3 concluído (pós-festa). Só falas: as tarefas e conquistas não mudam.
func story_lines() -> void:
	var gs := root.get_node("GameState")
	var cases := [
		["cap2_pendente", {"exploration_completed": true}, 1],
		["cap3_pendente", {"exploration_completed": true, "restoration_completed": true}, 2],
		["cap3_concluido", {"exploration_completed": true, "restoration_completed": true, "storm_completed": true}, 3],
	]
	for entry in cases:
		var label: String = entry[0]
		gs._apply_save(entry[1])
		var scene = load("res://scenes/exploration.tscn").instantiate()
		scene.persist_progress = false
		root.add_child(scene)
		await process_frame
		check(scene.villagers.story_phase() == entry[2], label + ": fase da história")
		var carlos := said(scene, "carlos")
		scene._close_modal()
		var done_before: Array = gs.health_done.duplicate()
		gs.villager_progress = {"tiago": {"done": true}, "cida": {"done": true}, "bento": {"done": true}}
		var tiago := said(scene, "tiago")
		var cida := said(scene, "cida")
		var bento := said(scene, "bento")
		gs.villager_progress = {}
		var cida_kit := said(scene, "cida")
		check(gs.health_done == done_before, label + ": conversar não muda conquistas")
		match label:
			"cap2_pendente":
				check(carlos.contains("Clareira") and not carlos.contains("temporal"), label + ": Carlos aponta a Clareira das Águas")
				check(not (tiago + cida + bento + cida_kit).contains("Grande Chuva") and not (tiago + cida + bento).contains("temporal"), label + ": moradores ainda não falam do temporal")
			"cap3_pendente":
				check(carlos.contains("temporal") and carlos.contains("Capítulo 3") and not carlos.contains("Clareira"), label + ": Carlos avisa do temporal e convida para o Capítulo 3")
				check(tiago.contains("temporal") and cida.contains("chuva forte") and bento.contains("céu") and cida_kit.contains("temporal"), label + ": Tiago, Dona Cida e Seu Bento comentam o temporal que vem")
			"cap3_concluido":
				check(carlos.contains("Grande Chuva") and not carlos.contains("Clareira") and not carlos.contains("temporal forte"), label + ": Carlos fala da festa depois da Grande Chuva")
				check(tiago.contains("Grande Chuva") and cida.contains("Grande Chuva") and bento.contains("Grande Chuva") and cida_kit.contains("Grande Chuva"), label + ": moradores lembram da Grande Chuva vencida")
		scene.queue_free()
		await process_frame
	gs._apply_save({})

## Fim do jogo: Seu Bento pesca na ponta do píer, Dona Cida segura a cesta da horta e o
## Tiago brinca com o Lata (cachorro de latas). Antes do fim, tudo fica como era.
func epilogue_activities() -> void:
	var gs := root.get_node("GameState")
	gs._apply_save({"exploration_completed": true, "restoration_completed": true})
	var before = load("res://scenes/exploration.tscn").instantiate()
	before.persist_progress = false
	root.add_child(before)
	await process_frame
	before.villagers._process(0.1)
	check(not before.villagers.epilogue() and before.villagers.dog == null, "antes do fim do jogo não há atividades do epílogo")
	check(before.villagers.present()["bento"].position == before.villagers.VILLAGE.bento.position, "antes do fim, Seu Bento fica no lugar de sempre")
	before.queue_free()
	await process_frame
	gs._apply_save({"exploration_completed": true, "restoration_completed": true, "storm_completed": true})
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var villagers = scene.villagers
	var spot: Vector2 = villagers.present()["bento"].position
	check(villagers.epilogue() and scene.world.PIER.has_point(spot), "no fim, Seu Bento pesca na ponta do píer")
	check(not scene.can_stand(spot) and near_reachable(scene, spot), "Seu Bento no píer tem colisão e continua acessível")
	# Conversa a partir de um ponto do píer/margem em que o jogador cabe de verdade.
	var stand := Vector2.INF
	for radius in [24, 28, 32, 36, 40]:
		for k in 24:
			var candidate: Vector2 = spot + Vector2.RIGHT.rotated(TAU * k / 24.0) * radius
			if stand == Vector2.INF and scene.can_stand(candidate): stand = candidate
	check(stand != Vector2.INF, "há onde parar ao lado do Seu Bento no píer")
	scene.player_position = stand
	scene.interaction_revision = -1
	scene.interact()
	check(not scene.dialogue.is_empty() and str(scene.dialogue[0].character) == "bento", "dá para conversar com o Seu Bento pescando")
	while not scene.dialogue.is_empty(): scene._advance_dialogue()
	# O Seu Bento não tira o olho da boia, mesmo com o jogador do lado.
	scene.player_position = spot + Vector2(-40, 0)
	villagers._process(0.1)
	check(villagers.facings["bento"] == Vector2.RIGHT, "Seu Bento continua virado para o rio enquanto pesca")
	# O Lata corre na frente do Tiago e o Tiago acompanha com o olhar.
	scene.player_position = Vector2(900, 300)
	villagers._process(0.1)
	check(villagers.dog != null, "o Lata (cachorro de latas) aparece com o Tiago")
	var first: Vector2 = villagers.dog.position if villagers.dog != null else Vector2.ZERO
	for i in 20: villagers._process(0.05)
	check(villagers.dog.position != first and villagers.dog.position.distance_to(villagers.DOG_HOME) <= villagers.DOG_RADIUS.x + 1.0, "o Lata corre perto do Tiago")
	var tiago_pos: Vector2 = villagers.present()["tiago"].position
	var hand: Vector2 = villagers.dog.position + villagers.dog_leash_hand
	check(villagers.dog_leash_hand != Vector2.INF and hand.distance_to(tiago_pos + Vector2(0, -17)) <= 8.0, "o Lata está na guia, presa na mão do Tiago")
	check(villagers.dog_leash_hand.length() <= EpilogueProps_leash() + 12.0, "a guia alcança o Lata em todo o percurso")
	check(villagers.facings["tiago"] == CharacterArt.facing8_sticky(villagers.dog.position - tiago_pos, villagers.facings["tiago"], 20.0), "Tiago olha para o Lata")
	gs.villager_progress = {"tiago": {"done": true}, "cida": {"done": true}}
	check(said(scene, "tiago").contains("Lata") and said(scene, "cida").contains("cesta"), "falas do fim citam o Lata e a cesta")
	gs.villager_progress = {}
	scene.queue_free()
	await process_frame
	gs._apply_save({})

## Texto de todas as páginas da conversa com um morador; depois encerra o diálogo.
func said(scene, id: String) -> String:
	scene.villagers.interact({"id": "npc:" + id, "position": scene.villagers.present()[id].position})
	var text := ""
	for entry in scene.dialogue: text += str(entry.text) + "\n"
	var guard := 0
	while not scene.dialogue.is_empty() and guard < 20:
		scene._advance_dialogue()
		guard += 1
	return text

## Comprimento da guia lido do script (referência direta à classe não compila em -s).
func EpilogueProps_leash() -> float:
	return load("res://scripts/exploration/epilogue_props.gd").LEASH_LENGTH

func Villagers_position(scene) -> Vector2:
	return scene.villagers.present()["bento"].position

func talk(scene, id: String) -> void:
	scene.player_position = scene.villagers.present()[id].position + Vector2(0, 30)
	scene.interaction_revision = -1
	scene.interact()
	var guard := 0
	while not scene.dialogue.is_empty() and guard < 20:
		scene._advance_dialogue()
		guard += 1

func near_reachable(scene, target: Vector2, bridge := false) -> bool:
	scene.world.bridge_built = bridge
	var start := Vector2i(22, 26)
	var queue: Array[Vector2i] = [start]
	var found := {start: true}
	var ok := false
	while not queue.is_empty() and not ok:
		var current: Vector2i = queue.pop_front()
		if (Vector2(current) * 20).distance_to(target) < 60: ok = true
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = current + direction
			if not found.has(next) and scene.can_stand(Vector2(next) * 20):
				found[next] = true
				queue.append(next)
	scene.world.bridge_built = false
	return ok

func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
