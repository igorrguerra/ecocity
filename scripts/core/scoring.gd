class_name Scoring
extends RefCounted
## Avalia conectividade, eficiência das rotas e recursos gastos.

static func ideal_solution(graph: CityGraph, level: Dictionary) -> CityGraph:
	var root: String = level["raiz"]
	if level.get("objetivo") == "arvore_minima":
		return graph.minimum_spanning_tree(root)
	return graph.shortest_path_tree(root)

static func route_cost(graph: CityGraph, level: Dictionary) -> float:
	var root: String = level["raiz"]
	var distances: Dictionary = graph.dijkstra(root)["dist"]
	var weights: Dictionary = level.get("pesos_rotas", {})
	var total := 0.0
	for id in graph.nodes:
		if id != root:
			total += float(distances[id]) * float(weights.get(id, 1))
	return total

static func stars(player: CityGraph, ideal: CityGraph, level: Dictionary) -> int:
	var root: String = level["raiz"]
	if player.reachable_from(root).size() < ideal.reachable_from(root).size():
		return 0
	var ratio := float(player.total_cost()) / maxi(ideal.total_cost(), 1)
	if level.get("objetivo") == "caminho_minimo":
		# Só ligar todos os bairros não garante que os caminhos sejam curtos.
		ratio = maxf(ratio, route_cost(player, level) / maxf(route_cost(ideal, level), 1.0))
	var limits: Dictionary = level.get("estrelas", {})
	if ratio <= float(limits.get("3", 1.0)):
		return 3
	if ratio <= float(limits.get("2", 1.25)):
		return 2
	return 1
