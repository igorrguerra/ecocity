class_name FirstTask
extends RefCounted
## Estado da introdução e regras do primeiro desafio. Nenhum material é gasto em testes.
enum Stage { MEET_LIA, COLLECT, INSPECT, REPAIR, PLAN, REACH_NURSERY, PLANT, COMPLETE }
const PACKS := ["praca", "oficina", "trilha", "associacao", "pomar", "margem"]
const ROUTES := [
	{"a": "S", "b": "N", "cost": 4, "trees": 0, "strength": 3},
	{"a": "N", "b": "V", "cost": 5, "trees": 0, "strength": 3},
	{"a": "S", "b": "T", "cost": 1, "trees": 1},
	{"a": "T", "b": "V", "cost": 2, "trees": 1},
	{"a": "S", "b": "B", "cost": 2, "trees": 0},
	{"a": "B", "b": "C", "cost": 3, "trees": 0},
	{"a": "C", "b": "V", "cost": 2, "trees": 0},
]
var stage: Stage = Stage.MEET_LIA
var collected: Array[String] = []
var planks := 0
var has_backpack := false
var has_seed_kit := false
var bridge_built := false
var inspected: Array[String] = []
var repaired_tools := false
var route_indices: Array = []

func meet_lia() -> bool:
	if stage != Stage.MEET_LIA:
		return false
	has_backpack = true
	stage = Stage.COLLECT
	return true

func collect_pack(id: String) -> bool:
	if stage != Stage.COLLECT or not PACKS.has(id) or collected.has(id):
		return false
	collected.append(id)
	planks += 2
	if collected.size() == PACKS.size():
		stage = Stage.INSPECT
	return true

func evaluate(indices: Array) -> Dictionary:
	var cost := 0
	var trees := 0
	var weak := false
	var graph := CityGraph.new()
	for id in ["S", "N", "T", "B", "C", "V"]:
		graph.add_node(id)
	var seen := {}
	for index in indices:
		if not index is int or index < 0 or index >= ROUTES.size() or seen.has(index):
			return {"ok": false, "message": "Seleção de trechos inválida.", "cost": 0, "trees": 0, "path": []}
		seen[index] = true
		var edge: Dictionary = ROUTES[index]
		cost += int(edge.cost)
		trees += int(edge.trees)
		weak = weak or int(edge.get("strength", 1)) < 3
		graph.add_edge(edge.a, edge.b, edge.cost)
	var result := {"ok": false, "cost": cost, "trees": trees, "path": []}
	if not graph.reachable_from("S").has("V"):
		result.message = "O carrinho ainda não chega ao viveiro. Conecte a partida ao destino."
	elif trees > 0:
		result.message = "Esse projeto corta %d árvore(s). Procure outros apoios e preserve a mata." % trees
	elif weak:
		result.message = "As tábuas desse trecho não suportam o carrinho carregado. Procure apoios de classe 3."
	elif cost > planks:
		result.message = "O projeto precisa de %d tábuas; você tem %d. Procure um caminho mais econômico." % [cost, planks]
	else:
		result.ok = true
		result.path = CityGraph.path_to(graph.dijkstra("S")["prev"], "V")
		result.message = "Passagem aprovada: %d tábuas e nenhuma árvore cortada!" % cost
	return result

func apply_route(indices: Array) -> bool:
	if stage != Stage.PLAN or bridge_built:
		return false
	var result := evaluate(indices)
	if not result.ok:
		return false
	route_indices = indices.duplicate()
	planks -= int(result.cost)
	bridge_built = true
	stage = Stage.REACH_NURSERY
	return true

func claim_seed_kit() -> bool:
	if stage != Stage.REACH_NURSERY:
		return false
	has_seed_kit = true
	stage = Stage.PLANT
	return true

func plant() -> bool:
	if stage != Stage.PLANT or not has_seed_kit:
		return false
	stage = Stage.COMPLETE
	return true

func objective() -> String:
	match stage:
		Stage.MEET_LIA: return "Encontre a Lia na praça e converse com ela."
		Stage.COLLECT: return "Recolha os materiais reaproveitáveis: %d/6." % collected.size()
		Stage.INSPECT: return "Inspecione os dois pontos de apoio da passagem: %d/2." % inspected.size()
		Stage.REPAIR: return "Entre na oficina e recupere as ferramentas na bancada (2 tábuas)."
		Stage.PLAN: return "Use o painel perto do rio para planejar a passagem."
		Stage.REACH_NURSERY: return "Atravesse a passagem e visite o armário do viveiro."
		Stage.PLANT: return "Plante sua primeira muda no canteiro do viveiro."
		_: return "Primeira tarefa concluída. VerdeVale ganhou um novo começo!"

func inspect(id: String) -> bool:
	if stage != Stage.INSPECT or not ["bank", "support"].has(id) or inspected.has(id): return false
	inspected.append(id)
	if inspected.size() == 2: stage = Stage.REPAIR
	return true

func repair_tools() -> bool:
	if stage != Stage.REPAIR or planks < 2: return false
	planks -= 2
	repaired_tools = true
	stage = Stage.PLAN
	return true

func snapshot() -> Dictionary:
	return {"backpack": has_backpack, "collected": collected.duplicate(), "inspected": inspected.duplicate(), "repaired": repaired_tools, "route": route_indices.duplicate(), "seed_kit": has_seed_kit, "planted": stage == Stage.COMPLETE}

func restore(data: Dictionary) -> void:
	if data.get("backpack") != true: return
	meet_lia()
	if data.get("collected") is Array:
		for id in data.collected:
			if id is String: collect_pack(id)
	if data.get("inspected") is Array:
		for id in data.inspected:
			if id is String: inspect(id)
	if data.get("repaired") == true: repair_tools()
	if data.get("route") is Array:
		var route: Array = []
		for index in data.route:
			if (index is int or index is float) and is_finite(float(index)) and index == int(index): route.append(int(index))
		apply_route(route)
	if data.get("seed_kit") == true: claim_seed_kit()
	if data.get("planted") == true: plant()
