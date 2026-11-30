class_name Villagers
extends Node2D
## Moradores de VerdeVale: posições, falas que mudam com o progresso e as tarefas
## que completam a Saúde de VerdeVale (Tiago, Dona Cida e Seu Bento). Carlos aparece
## na praça depois do Capítulo 1 e resume o estado da vila. As falas acompanham a
## campanha (story_phase): clareira pendente, temporal a caminho (Cap. 3) ou pós-festa.
## Sprites: tools/gen_npc_frames.py. Retratos: assets/art/portraits.
const VILLAGE := {
	"tiago": {"position": Vector2(232, 624), "facing": Vector2.DOWN},
	"cida": {"position": Vector2(520, 905), "facing": Vector2.RIGHT},
	"bento": {"position": Vector2(905, 690), "facing": Vector2.RIGHT},
	"carlos": {"position": Vector2(820, 470), "facing": Vector2.DOWN},
}
const CLEARING := {
	"bento": {"position": Vector2(360, 432), "facing": Vector2.UP},
}
## Latas da tarefa do Tiago: perto da oficina, atrás da associação e além do rio.
const CANS := {"lata_oficina": Vector2(565, 700), "lata_associacao": Vector2(214, 996), "lata_viveiro": Vector2(1520, 640)}
const CIDA_GARDEN := Rect2(556, 880, 84, 50)
const TALK_RANGE := 120.0
## Fim do jogo (Cap. 3 concluído): cada morador numa atividade (desenhos em
## EpilogueProps). O Seu Bento pesca na ponta do píer (VillageWorld.PIER), a Dona
## Cida segura a cesta com o que colheu na horta e o Tiago brinca na praça com o
## Lata, o cachorro que ele montou com latas, preso numa guia de cordão. Só o Seu
## Bento muda de lugar.
const EPILOGUE := {
	"bento": {"position": Vector2(990, 727), "facing": Vector2.RIGHT},
}
## Percurso em oito do Lata na frente do Tiago (centro e raios).
const DOG_HOME := Vector2(232, 652)
const DOG_RADIUS := Vector2(42, 13)
var host: Node
var region := "vila"
var visuals: Dictionary = {}
var facings: Dictionary = {}
var props: Node2D
var clock := 0.0
var dog: Node2D
var dog_phase := 0.0
var dog_heading := 1.0
var dog_running := true
var dog_leash_hand := Vector2.INF

func setup(owner_node: Node, area: String) -> void:
	host = owner_node
	region = area
	props = Node2D.new()
	props.draw.connect(_draw_props)
	add_child(props)
	_sync()

## Moradores presentes agora (dependem do capítulo e do progresso).
func present() -> Dictionary:
	if region == "clareira":
		return CLEARING
	var people := VILLAGE.duplicate()
	if not GameState.exploration_completed:
		people.erase("carlos")
	if epilogue():
		for id in EPILOGUE:
			if people.has(id):
				people[id] = EPILOGUE[id]
	return people

## Vila depois do fim do jogo: os moradores ficam nas atividades do epílogo.
func epilogue() -> bool:
	return region == "vila" and GameState.storm_completed

## Fase da história para as falas: 1 = Capítulo 2 pendente (ou antes), 2 = Capítulo 2
## concluído e Capítulo 3 pendente (o temporal vem aí), 3 = Capítulo 3 concluído (pós-festa).
func story_phase() -> int:
	if GameState.storm_completed: return 3
	if GameState.restoration_completed: return 2
	return 1

func revision() -> int:
	return hash([region, GameState.exploration_completed, GameState.restoration_completed, GameState.storm_completed, GameState.villager_progress, GameState.health_done.size(), _has_backpack(), _has_seed_kit()])

func _sync() -> void:
	var people := present()
	for id in visuals.keys():
		if not people.has(id):
			visuals[id].queue_free()
			visuals.erase(id)
	for id in people:
		if visuals.has(id): continue
		var node := Node2D.new()
		node.position = people[id].position
		node.z_index = int(people[id].position.y)
		node.draw.connect(_draw_villager.bind(node, id))
		add_child(node)
		visuals[id] = node
		facings[id] = people[id].facing
	props.queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	if host == null:
		return
	if visuals.size() != present().size():
		_sync()
	var ending := epilogue()
	_update_dog(delta, ending and visuals.has("tiago"))
	if dancing():
		for id in visuals:
			visuals[id].queue_redraw()
		return
	for id in visuals:
		var node: Node2D = visuals[id]
		var toward: Vector2 = host.player_position - node.position
		var wanted: Vector2 = present()[id].facing
		# O Tiago acompanha o Lata com o olhar; o Seu Bento não tira o olho da boia.
		if id == "tiago" and dog != null:
			wanted = CharacterArt.facing8_sticky(dog.position - node.position, facings[id], 20.0)
		if toward.length() < TALK_RANGE and faces_player(id):
			wanted = CharacterArt.facing8_sticky(toward, facings[id])
		if wanted != facings[id]:
			facings[id] = wanted
			node.queue_redraw()
		elif _quest_mark(id) != "" or (ending and id == "bento"):
			node.queue_redraw()

## Se o morador se vira para o jogador que chega perto. O Seu Bento, pescando, não tira
## o olho da boia.
func faces_player(id: String) -> bool:
	return not (epilogue() and id == "bento")

## Cria, move e remove o Lata (cachorro de latas do Tiago). Ele corre em oito na frente
## do Tiago e, de tempos em tempos, para e abana o rabo.
func _update_dog(delta: float, wanted: bool) -> void:
	if not wanted:
		if dog != null:
			dog.queue_free()
			dog = null
		return
	if dog == null:
		dog = Node2D.new()
		dog.name = "LataDog"
		dog.draw.connect(func() -> void: EpilogueProps.draw_can_dog(dog, clock, dog_heading, dog_running, dog_leash_hand))
		add_child(dog)
	dog_running = fmod(clock, 7.0) < 5.4
	if dog_running:
		dog_phase += delta * 1.25
	var before := dog.position
	dog.position = DOG_HOME + Vector2(cos(dog_phase) * DOG_RADIUS.x, sin(dog_phase * 2.0) * DOG_RADIUS.y)
	var step := dog.position.x - before.x
	if absf(step) > 0.01:
		dog_heading = signf(step)
	# A guia sai da mão do Tiago do lado em que o Lata está (relativa ao Lata).
	var tiago: Vector2 = visuals.tiago.position
	var side := clampf((dog.position.x - tiago.x) / 10.0, -1.0, 1.0)
	dog_leash_hand = tiago + Vector2(roundf(side * 7.0), -17) - dog.position
	dog.z_index = int(dog.position.y)
	dog.queue_redraw()

## Se o morador está dançando agora (a festa do Cap. 3; ver StormVillagers).
func dancing() -> bool:
	return false

func _draw_villager(node: Node2D, id: String) -> void:
	if dancing():
		PartyDance.draw(node, CharacterArt.NPC_WALK.get(id, CharacterArt.LIA_WALK), id, clock)
		return
	var facing: Vector2 = facings.get(id, Vector2.DOWN)
	var ending := epilogue()
	if ending and id == "bento":
		EpilogueProps.draw_fish_bucket(node, Vector2(-15, 0))
	if ending and id == "cida" and facing.y < 0:
		EpilogueProps.draw_basket(node, EpilogueProps.basket_spot(facing))
	CharacterArt.draw_npc(node, id, Vector2.ZERO, facing)
	if ending and id == "bento":
		EpilogueProps.draw_fishing(node, clock)
	if ending and id == "cida" and facing.y >= 0:
		EpilogueProps.draw_basket(node, EpilogueProps.basket_spot(facing))
	var mark := _quest_mark(id)
	if mark != "" and host != null and not host.cutscene_active():
		var bob := roundf(sin(clock * 4.0) * 2.0)
		var top := Vector2(0, -60 + bob)
		node.draw_rect(Rect2(top + Vector2(-8, -12), Vector2(16, 20)), EcoTheme.WOOD_OUTLINE)
		node.draw_rect(Rect2(top + Vector2(-6, -10), Vector2(12, 16)), EcoTheme.BRASS_LIGHT if mark == "!" else Color("bfe6a8"))
		node.draw_string(EcoTheme.DISPLAY, top + Vector2(-6, 4), mark, HORIZONTAL_ALIGNMENT_CENTER, 12, 14, EcoTheme.BROWN_INK)

## "!" = tem algo novo a dizer ou pedir; "✓" = tarefa pronta para entregar.
func _quest_mark(id: String) -> String:
	var state := GameState.villager_state(id)
	match id:
		"tiago":
			if state.get("done", false) or not _has_backpack(): return ""
			if not state.get("accepted", false): return "!"
			return "✓" if _cans(state).size() == CANS.size() else ""
		"cida":
			if state.get("done", false): return ""
			return "!" if _has_seed_kit() else ""
		"bento":
			return "!" if GameState.restoration_completed and not state.get("done", false) else ""
		"carlos":
			return "!" if not state.get("met", false) else ""
	return ""

func _draw_props() -> void:
	if region != "vila":
		return
	var state := GameState.villager_state("tiago")
	if state.get("accepted", false) and not state.get("done", false):
		for can in CANS:
			if not _cans(state).has(can):
				_draw_can(CANS[can])
	# Horta comunitária da Dona Cida: canteiro baixo com couves; a muda nova cresce no meio.
	var garden := CIDA_GARDEN
	props.draw_rect(garden.grow(3), EcoTheme.WOOD_OUTLINE)
	props.draw_rect(garden, Color("8a6747"))
	props.draw_rect(garden.grow(-4), Color("6b4f36"))
	for i in 4:
		var leaf := garden.position + Vector2(12 + i * 20, 16)
		props.draw_rect(Rect2(leaf, Vector2(10, 8)), Color("5f9b4c"))
		props.draw_rect(Rect2(leaf + Vector2(2, -4), Vector2(6, 5)), Color("8fd06a"))
	if GameState.villager_state("cida").get("done", false):
		var sprout := garden.get_center() + Vector2(0, 8)
		props.draw_line(sprout, sprout + Vector2(0, -16), Color("3f6f34"), 3)
		props.draw_rect(Rect2(sprout + Vector2(-8, -20), Vector2(16, 6)), Color("8fd06a"))
		props.draw_rect(Rect2(sprout + Vector2(-4, -26), Vector2(8, 7)), Color("6fa64f"))

func _draw_can(point: Vector2) -> void:
	props.draw_rect(Rect2(point + Vector2(-6, -14), Vector2(12, 15)), EcoTheme.WOOD_OUTLINE)
	props.draw_rect(Rect2(point + Vector2(-4, -12), Vector2(8, 11)), Color("c9d0d2"))
	props.draw_rect(Rect2(point + Vector2(-4, -8), Vector2(8, 4)), Color("d2483a"))
	props.draw_rect(Rect2(point + Vector2(-2, -12), Vector2(2, 11)), Color("eef2f3"))

# --- Interação -------------------------------------------------------------------------
func candidates() -> Array:
	var options: Array = []
	var people := present()
	for id in people:
		options.append({"id": "npc:" + id, "position": people[id].position, "label": "Conversar com " + CharacterArt.profile(id).name})
	var state := GameState.villager_state("tiago")
	if region == "vila" and state.get("accepted", false) and not state.get("done", false):
		for can in CANS:
			if not _cans(state).has(can):
				options.append({"id": "can:" + can, "position": CANS[can], "label": "Recolher lata para reciclar"})
	return options

func owns(id: String) -> bool:
	return id.begins_with("npc:") or id.begins_with("can:")

func blocks(point: Vector2) -> bool:
	var body := Rect2(point + Vector2(-10, -7), Vector2(20, 14))
	if region == "vila" and CIDA_GARDEN.intersects(body):
		return true
	for id in present():
		if point.distance_to(present()[id].position) < 22.0:
			return true
	return false

func interact(object: Dictionary) -> void:
	var id: String = object.id
	if id.begins_with("can:"):
		host._start_action("pickup", object.position, _collect_can.bind(id.get_slice(":", 1)))
		return
	match id.get_slice(":", 1):
		"tiago": _talk_tiago()
		"cida": _talk_cida()
		"bento": _talk_bento()
		"carlos": _talk_carlos()

func _say(pages: Array, done: Callable = Callable()) -> void:
	host._begin_dialogue(pages, done)

static func page(text: String, who: String, mood: String = "happy") -> Dictionary:
	return CharacterArt.page(text, who, mood)

# --- Tiago: latas para a reciclagem ----------------------------------------------------
func _talk_tiago() -> void:
	var state := GameState.villager_state("tiago")
	var phase := story_phase()
	if state.get("done", false):
		match phase:
			2: _say([page("Já levei tudo pro ponto de coleta! O rádio diz que vem um temporal daqueles. Ainda bem que nenhuma lata ficou na rua pra enxurrada levar.", "tiago")])
			3: _say([
				page("Já levei tudo pro ponto de coleta! E o ecoponto aguentou a Grande Chuva: nem uma gota de óleo voltou pro rio.", "tiago"),
				page("E esse aqui é o Lata, meu cachorro de latinha! Montei com as latas amassadas demais pra vender. Ele não late, mas faz um barulhão quando corre!", "tiago"),
			])
			_: _say([page("Já levei tudo pro ponto de coleta! O Carlos disse que o ecoponto vai ter até uma balança pra pesar o que a gente junta.", "tiago")])
	elif not _has_backpack():
		_say([page("Oi! Eu junto latas pra reciclar. Lata no lixo comum vira entulho; reciclada vira lata nova! Mas preciso de alguém com uma mochila boa pra me ajudar.", "tiago")])
	elif not state.get("accepted", false):
		_say([
			page("Que mochila maneira! Achei três latas jogadas pela vila: uma perto da oficina, uma atrás da associação e outra lá do outro lado do rio, perto do viveiro.", "tiago"),
			page("Me ajuda a juntar? Se a chuva leva lata pro rio, ela vai parar no córrego e nos peixes do Seu Bento." if phase < 3 else "Me ajuda a juntar? A Grande Chuva espalhou lata pra todo lado, e na próxima cheia elas vão parar no rio.", "tiago"),
		], func() -> void:
			state.accepted = true
			state.cans = []
			_save("tiago", state)
			host._toast("Tarefa do Tiago: recolha 3 latas pela vila."))
	elif _cans(state).size() < CANS.size():
		var missing := CANS.size() - _cans(state).size()
		_say([page("Falta%s %d lata%s! Uma fica perto da oficina, outra atrás da associação e a última do outro lado do rio." % ["m" if missing > 1 else "", missing, "s" if missing > 1 else ""], "tiago")])
	else:
		_say([
			page("Você achou todas! Três latas a menos no rio. Vou levar agora mesmo pro ponto de coleta.", "tiago"),
			page("Sabia que reciclar alumínio gasta muito menos energia do que fazer lata nova? Valeu, parceiro!", "tiago"),
		], func() -> void:
			state.done = true
			_save("tiago", state)
			host.award_health("latas_tiago"))

func _collect_can(can: String) -> void:
	var state := GameState.villager_state("tiago")
	var cans := _cans(state)
	if cans.has(can):
		return
	cans.append(can)
	state.cans = cans
	_save("tiago", state)
	host._pickup_effect(host.player_position, "+1 lata (%d/3)" % cans.size(), Color("dfe6ea"))
	host._chime(760.0)
	host._toast("Lata recolhida. " + ("Leve as três ao Tiago, na praça." if cans.size() == CANS.size() else "Faltam %d." % (CANS.size() - cans.size())))
	props.queue_redraw()

# --- Dona Cida: muda para a horta comunitária -----------------------------------------
func _talk_cida() -> void:
	var state := GameState.villager_state("cida")
	var phase := story_phase()
	if state.get("done", false):
		match phase:
			2: _say([page("Olha como a muda pegou! Só tô de olho no céu: dizem que vem chuva forte. Raiz firme segura a terra, se Deus quiser.", "cida")])
			3: _say([
				page("A muda aguentou a Grande Chuva, acredita? A enxurrada foi desviada das casas e a horta ficou inteirinha.", "cida"),
				page("Olha só a cesta: couve, cenoura e tomate, tudo colhido hoje cedo. Quem passa leva um pé de couve pra casa!", "cida"),
			])
			_: _say([page("Olha como a muda pegou! A horta é de todo mundo: quem planta, colhe, e quem passa leva um pé de couve pra casa.", "cida")])
	elif not _has_seed_kit():
		match phase:
			2: _say([page("Bom dia, meu bem. A cheia levou quase tudo da minha horta, e agora falam de outro temporal... Se você conseguir um kit de mudas no viveiro, do outro lado do rio, planta uma aqui comigo?", "cida", "worried")])
			3: _say([page("Bom dia, meu bem. Passamos a Grande Chuva no abrigo, graças a você. Agora a horta precisa recomeçar: se conseguir um kit de mudas no viveiro, do outro lado do rio, planta uma aqui comigo?", "cida")])
			_: _say([page("Bom dia, meu bem. A cheia levou quase tudo da minha horta comunitária. Se você conseguir um kit de mudas no viveiro, do outro lado do rio, planta uma aqui comigo?", "cida")])
	else:
		_say([
			page("Você trouxe o kit do viveiro! Planta uma muda aqui no meio do canteiro? A terra já está fofinha.", "cida"),
		], func() -> void:
			host._start_action("plant", CIDA_GARDEN.get_center() + Vector2(0, 8), _plant_for_cida))

func _plant_for_cida() -> void:
	var state := GameState.villager_state("cida")
	state.done = true
	_save("cida", state)
	host._chime(880.0)
	props.queue_redraw()
	_say([page("Que capricho! Daqui a umas semanas essa horta alimenta a vizinhança de novo. Obrigada, viu?", "cida")], func() -> void: host.award_health("horta_cida"))

# --- Seu Bento: os peixes do córrego ---------------------------------------------------
func _talk_bento() -> void:
	var state := GameState.villager_state("bento")
	var phase := story_phase()
	if GameState.restoration_completed and not state.get("done", false):
		_say([
			page("Vi lambari no rio de novo! Desde que vocês contiveram o óleo lá na clareira, a água voltou a ficar clarinha." if phase < 3 else "O rio baixou e vi lambari de novo! Nem a Grande Chuva levou o óleo de volta: a água continua clarinha.", "bento"),
			page("Trinta anos pescando aqui e nunca tinha visto o córrego tão doente. Agora sei que dá pra cuidar dele. Obrigado, de coração.", "bento"),
		], func() -> void:
			state.done = true
			_save("bento", state)
			host.award_health("peixes_bento"))
	elif state.get("done", false):
		match phase:
			2: _say([page("O rio tá generoso, mas o céu tá fechando pros lados do morro. Se a água subir, eu saio do píer na hora, prometo.", "bento", "worried")])
			3: _say([
				page("Psiu... fala baixinho, que o lambari tá beliscando a isca!", "bento"),
				page("A mata da margem segurou o barranco na Grande Chuva, como eu dizia. Hoje só pesco o que preciso: peixe pequeno volta pra água pra crescer.", "bento"),
			])
			_: _say([page("Hoje o rio tá generoso! Mas só pesco o que preciso. Peixe pequeno volta pra água pra crescer.", "bento")])
	elif region == "clareira":
		var stage := int(host.recovery.stage) if "recovery" in host else 0
		if stage <= RestorationTask.Stage.INVESTIGATE:
			_say([page("Os peixes boiam do meio do córrego pra baixo. Lá em cima, perto da oficina velha, ainda vejo lambari nadando... Estranho, não é?", "bento", "worried")])
		else:
			_say([page("Vocês acharam a origem da sujeira! Termine de cuidar da clareira, que depois eu volto a pescar no rio da vila.", "bento")])
	elif GameState.exploration_completed:
		_say([page("Dizem que o córrego da clareira tá com cheiro de óleo e peixe morto boiando. Se essa água chega no rio... Ai, ai.", "bento", "worried")])
	else:
		_say([page("Sem a passagem, nem consigo levar o peixe pro outro lado da vila. Tomara que a Lia dê um jeito sem derrubar a mata.", "bento", "worried")])

# --- Carlos: o prefeito em pessoa ------------------------------------------------------
func _talk_carlos() -> void:
	var state := GameState.villager_state("carlos")
	var value := GameState.health_percent()
	var rank: Array = VillageHealth.rank(value)
	var phase := story_phase()
	var greeting := "Finalmente nos encontramos fora do rádio!"
	if phase == 3: greeting = "Que festa, hein! Depois da Grande Chuva, VerdeVale está de pé."
	elif state.get("met", false): greeting = "Bom te ver de novo!"
	var pages: Array = [page("%s A Saúde de VerdeVale está em %d%%: %s." % [greeting, value, str(rank[1]).to_lower()], "carlos")]
	if value >= 100:
		pages.append(page("Cem por cento! VerdeVale ganhou o selo de vila sustentável. Você mostrou que dá pra crescer cuidando da água, da mata e das pessoas.", "carlos"))
	elif phase == 2:
		pages.append(page(_carlos_tip(), "carlos", "worried"))
	else:
		pages.append(page(_carlos_tip(), "carlos", "thinking"))
	_say(pages, func() -> void:
		state.met = true
		_save("carlos", state)
		host._open_health())

func _carlos_tip() -> String:
	for id in VillageHealth.ACHIEVEMENTS:
		if GameState.health_done.has(id): continue
		var data: Dictionary = VillageHealth.ACHIEVEMENTS[id]
		match data.get("side", ""):
			"tiago": return "O Tiago, lá na praça, anda juntando latas sozinho. Uma mão ajudaria a vila inteira."
			"cida": return "A Dona Cida perdeu a horta na cheia. Uma muda do viveiro faria diferença para a vizinhança."
			"bento": return "O Seu Bento anda olhando o rio todo dia. Dê uma passada no píer: ele tem novidades sobre os peixes." if GameState.restoration_completed else "O Seu Bento espera notícias do córrego da clareira. Quando a água voltar a ficar limpa, conte a ele."
		if int(data.get("chapter", 0)) >= 3 or GameState.restoration_completed:
			return "A Defesa Civil avisou: vem um temporal forte e o rio pode transbordar ainda hoje. Quando estiver pronto, siga para o Capítulo 3 · A Grande Chuva. A Lia vai precisar de você."
		return "Ainda temos trabalho na Clareira das Águas. A Lia está esperando você para seguir."
	return "Converse com os moradores: cada ajuda deixa a vila mais forte."

# --- Estado ----------------------------------------------------------------------------
func _save(id: String, state: Dictionary) -> void:
	if host.persist_progress:
		GameState.set_villager_state(id, state)
	else:
		GameState.villager_progress[id] = state

func _cans(state: Dictionary) -> Array:
	var cans: Variant = state.get("cans", [])
	var valid: Array = []
	if cans is Array:
		for can in cans:
			if can is String and CANS.has(can) and not valid.has(can): valid.append(can)
	return valid

func _has_backpack() -> bool:
	return host != null and host.task.has_backpack

func _has_seed_kit() -> bool:
	return host != null and host.task.has_seed_kit
