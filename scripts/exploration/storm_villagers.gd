class_name StormVillagers
extends Villagers
## Moradores no Capítulo 3. Durante a chuva eles esperam o resgate e depois ficam
## no abrigo (Associação); o Carlos ajuda no ecoponto. Na festa todos vão à praça.
## Depois do capítulo voltam aos lugares de sempre, com as tarefas da Saúde de
## VerdeVale (comportamento herdado de Villagers).
const SHELTER_SPOTS := {"tiago": Vector2(164, 984), "cida": Vector2(262, 1000), "bento": Vector2(306, 980), "carlos": Vector2(120, 950)}
## Na festa, o Carlos (que abre o discurso) fica na frente, entre a Lia e o Seu Bento e
## acima da caixa de diálogo; o jogador
## fica à esquerda (PRACA + (-46, 18)) e a Lia no centro, atrás dele.
const PARTY_SPOTS := {"tiago": Vector2(226, 516), "cida": Vector2(322, 514), "bento": Vector2(334, 572), "carlos": Vector2(300, 574)}
const ECOPOINT_CARLOS := Vector2(700, 904)
## Ligado durante a cena da festa (antes de a etapa virar COMPLETE).
var party := false

func storm() -> StormTask:
	return host.storm if host != null and "storm" in host else null

func calm() -> bool:
	var task := storm()
	return task == null or (task.stage == StormTask.Stage.COMPLETE and not party)

## As atividades do fim do jogo só começam quando a vila volta à calma (depois da festa).
func epilogue() -> bool:
	return super.epilogue() and calm()

func present() -> Dictionary:
	var people := super.present()
	if calm():
		return people
	var task := storm()
	var result := {}
	for id in people:
		var entry: Dictionary = people[id].duplicate()
		if party:
			entry.position = PARTY_SPOTS.get(id, entry.position)
			entry.facing = Vector2.DOWN
		elif id == "carlos":
			entry.position = ECOPOINT_CARLOS if task.stage == StormTask.Stage.ECOPOINT else SHELTER_SPOTS.carlos
			entry.facing = Vector2.RIGHT if task.stage == StormTask.Stage.ECOPOINT else Vector2.DOWN
		elif task.sheltered.has(id) or task.stage > StormTask.Stage.SHELTER:
			entry.position = SHELTER_SPOTS[id]
			entry.facing = Vector2.DOWN
		result[id] = entry
	return result

## Na festa todo mundo dança (PartyDance).
func dancing() -> bool:
	return party

## Na festa todos ficam de frente para a câmera (o jogador fica atrás do Carlos).
func faces_player(id: String) -> bool:
	return not party and super.faces_player(id)

func revision() -> int:
	var task := storm()
	return hash([super.revision(), party, task.stage if task else -1, task.sheltered.size() if task else 0])

func _process(delta: float) -> void:
	super._process(delta)
	var people := present()
	for id in visuals:
		if people.has(id) and visuals[id].position != people[id].position:
			visuals[id].position = people[id].position
			visuals[id].z_index = int(people[id].position.y)
			visuals[id].queue_redraw()

func _quest_mark(id: String) -> String:
	return super._quest_mark(id) if calm() else ""

func candidates() -> Array:
	if calm():
		return super.candidates()
	var options: Array = []
	var people := present()
	for id in people:
		options.append({"id": "npc:" + id, "position": people[id].position, "label": "Conversar com " + CharacterArt.profile(id).name})
	return options

func interact(object: Dictionary) -> void:
	if calm():
		super.interact(object)
		return
	var id: String = str(object.id).get_slice(":", 1)
	var task := storm()
	var safe := task.sheltered.has(id) or task.stage > StormTask.Stage.SHELTER
	match id:
		"tiago":
			_say([page("Valeu por me trazer! Aqui no abrigo está seco. Os sacos de areia que pegamos na oficina já estão nas portas." if safe else "A água está subindo! Me mostra um caminho seguro no mapa do mural da Associação? Passo na oficina e levo os sacos de areia no carrinho.", "tiago", "happy" if safe else "worried")])
		"cida":
			_say([page("Obrigada, meu bem. Daqui eu fico torcendo pela minha horta!" if safe else "Ai, meu joelho... escada eu não subo, viu? Me arranja um caminho plano até o abrigo.", "cida", "happy" if safe else "worried")])
		"bento":
			_say([page("O rio está bravo, mas a mata da margem segura o barranco. Sempre segurou." if safe else "Trinta anos de rio e nunca vi a água subir tão rápido! Me tira aqui do píer?", "bento", "happy" if safe else "worried")])
		"carlos":
			if task.stage == StormTask.Stage.ECOPOINT:
				_say([page("O carrinho leva dois tambores por viagem. Cada vez que você descarrega, a água sobe mais um pouco. Pense em quem está mais perto do rio!", "carlos", "worried")])
			else:
				_say([page("Estou cuidando do abrigo com os moradores. A Saúde de VerdeVale está em %d%%. Você está indo muito bem!" % GameState.health_percent(), "carlos", "happy")])
