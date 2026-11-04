class_name CityGraph
extends RefCounted
## Grafo da cidade guardado em lista de adjacência.
## Nós = locais (bairros, usina, reciclagem...). Arestas = ruas/ligações com custo.

var nodes: Dictionary = {}      # id -> {"tipo": String, "pos": Vector2, "capacidade": int}
var adjacency: Dictionary = {}  # id -> {vizinho_id: custo}
var _blocked: Dictionary = {}   # edge_key -> true


static func edge_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func from_level(level: Dictionary) -> CityGraph:
	var g := CityGraph.new()
	for n in level.get("nos", []):
		g.add_node(n["id"], {
			"tipo": n.get("tipo", "bairro"),
			"pos": Vector2(n.get("x", 0), n.get("y", 0)),
			"capacidade": int(n.get("capacidade", 0)),
		})
	for e in level.get("arestas", []):
		g.add_edge(e["a"], e["b"], int(e["custo"]))
		if e.get("bloqueada", false):
			g.set_blocked(e["a"], e["b"], true)
	return g


static func path_to(prev: Dictionary, target: String) -> Array:
	var path: Array = [target]
	while prev.has(path[0]):
		path.push_front(prev[path[0]])
	return path


func add_node(id: String, data: Dictionary = {}) -> void:
	nodes[id] = data
	if not adjacency.has(id):
		adjacency[id] = {}


func add_edge(a: String, b: String, cost: int) -> void:
	adjacency[a][b] = cost
	adjacency[b][a] = cost


func remove_edge(a: String, b: String) -> void:
	adjacency[a].erase(b)
	adjacency[b].erase(a)
	_blocked.erase(edge_key(a, b))


func has_edge(a: String, b: String) -> bool:
	return adjacency.has(a) and adjacency[a].has(b)


func cost(a: String, b: String) -> int:
	return adjacency[a][b]


func set_blocked(a: String, b: String, value: bool) -> void:
	if value:
		_blocked[edge_key(a, b)] = true
	else:
		_blocked.erase(edge_key(a, b))


func is_blocked(a: String, b: String) -> bool:
	return _blocked.has(edge_key(a, b))


func neighbors(id: String) -> Array:
	var result: Array = []
	for v in adjacency[id]:
		if not is_blocked(id, v):
			result.append(v)
	return result


## Cada aresta uma única vez, como [a, b, custo].
func edges() -> Array:
	var result: Array = []
	for a in adjacency:
		for b in adjacency[a]:
			if a < b:
				result.append([a, b, adjacency[a][b]])
	return result


func total_cost() -> int:
	var total := 0
	for e in edges():
		total += e[2]
	return total


## Menor custo de `source` até todos os nós. O(n²): as fases têm poucos nós.
## Retorna {"dist": {id: float}, "prev": {id: id_anterior}}.
func dijkstra(source: String) -> Dictionary:
	var dist := {}
	var prev := {}
	for id in nodes:
		dist[id] = INF
	dist[source] = 0.0
	var open: Array = nodes.keys()
	while not open.is_empty():
		var u: String = open[0]
		for id in open:
			if dist[id] < dist[u]:
				u = id
		if dist[u] == INF:
			break
		open.erase(u)
		for v in neighbors(u):
			var alt: float = dist[u] + adjacency[u][v]
			# Em empate, fica com a ligação final mais barata (árvore de menor custo).
			if alt < dist[v] or (alt == dist[v] and prev.has(v) and adjacency[u][v] < adjacency[prev[v]][v]):
				dist[v] = alt
				prev[v] = u
	return {"dist": dist, "prev": prev}


## União dos menores caminhos de todos os nós até `root`.
## Solução ideal das fases de rota (coleta de lixo e transporte).
func shortest_path_tree(root: String) -> CityGraph:
	var tree := CityGraph.new()
	for id in nodes:
		tree.add_node(id, nodes[id])
	var prev: Dictionary = dijkstra(root)["prev"]
	for v in prev:
		tree.add_edge(prev[v], v, adjacency[prev[v]][v])
	return tree


## Prim: liga todos os nós alcançáveis com o menor custo total.
## Solução ideal das fases de rede (energia e água).
func minimum_spanning_tree(root: String) -> CityGraph:
	var tree := CityGraph.new()
	for id in nodes:
		tree.add_node(id, nodes[id])
	var visited := {root: true}
	while true:
		var best: Array = []
		for a in visited:
			for b in neighbors(a):
				if not visited.has(b) and (best.is_empty() or adjacency[a][b] < best[2]):
					best = [a, b, adjacency[a][b]]
		if best.is_empty():
			break
		tree.add_edge(best[0], best[1], best[2])
		visited[best[1]] = true
	return tree


func reachable_from(root: String) -> Dictionary:
	var seen := {root: true}
	var queue: Array = [root]
	while not queue.is_empty():
		var u: String = queue.pop_front()
		for v in neighbors(u):
			if not seen.has(v):
				seen[v] = true
				queue.append(v)
	return seen
