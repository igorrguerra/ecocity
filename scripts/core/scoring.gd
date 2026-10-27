class_name Scoring
extends RefCounted
## Compara a rede do jogador com a solução ideal e devolve 0–3 estrelas.
## Regra inicial (custo total do jogador / custo ideal); o João ajusta os limites no balanceamento.


static func ideal_solution(graph: CityGraph, level: Dictionary) -> CityGraph:
	var root: String = level["raiz"]
	if level.get("objetivo") == "arvore_minima":
		return graph.minimum_spanning_tree(root)
	return graph.shortest_path_tree(root)


## 0 = ainda tem local sem ligação; 1–3 conforme a eficiência.
static func stars(player: CityGraph, ideal: CityGraph, level: Dictionary) -> int:
	var root: String = level["raiz"]
	if player.reachable_from(root).size() < ideal.reachable_from(root).size():
		return 0
	var ratio := float(player.total_cost()) / maxi(ideal.total_cost(), 1)
	var limits: Dictionary = level.get("estrelas", {})
	if ratio <= float(limits.get("3", 1.0)):
		return 3
	if ratio <= float(limits.get("2", 1.25)):
		return 2
	return 1
