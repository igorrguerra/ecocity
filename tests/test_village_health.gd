extends SceneTree
## Saúde de VerdeVale (objetivo maior) e moradores com tarefas. Usa o save isolado de teste.
var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	logic()
	await village()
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
	clearing.queue_free()
	await process_frame
	gs._apply_save({})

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
