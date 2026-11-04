extends SceneTree
## Testes da lógica de grafos. Rode com: tools/run_tests.sh

var failures := 0


func _init() -> void:
	var level := LevelLoader.load_level(1)
	var g := CityGraph.from_level(level)

	var dist: Dictionary = g.dijkstra("R")["dist"]
	check(dist["D"] == 2 and dist["B"] == 3 and dist["C"] == 5 and dist["A"] == 7, "dijkstra da fase 1: %s" % dist)
	check(CityGraph.path_to(g.dijkstra("R")["prev"], "A") == ["R", "D", "C", "A"], "caminho R→A")
	check(g.shortest_path_tree("R").total_cost() == 10, "árvore de menores caminhos custa 10")
	check(g.minimum_spanning_tree("R").total_cost() == 10, "árvore geradora mínima custa 10")

	g.set_blocked("D", "R", true)
	check(g.dijkstra("R")["dist"]["D"] == 8, "aresta bloqueada é ignorada")
	g.set_blocked("D", "R", false)

	var ideal := Scoring.ideal_solution(g, level)
	check(Scoring.stars(ideal, ideal, level) == 3, "solução ideal ganha 3 estrelas")
	var partial := CityGraph.new()
	for id in g.nodes:
		partial.add_node(id)
	partial.add_edge("D", "R", 2)
	check(Scoring.stars(partial, ideal, level) == 0, "rede incompleta ganha 0 estrelas")

	var detour := CityGraph.new()
	for id in g.nodes:
		detour.add_node(id)
	detour.add_edge("A", "C", 2)
	detour.add_edge("A", "B", 4)
	detour.add_edge("B", "R", 3)
	detour.add_edge("D", "R", 2)
	check(Scoring.route_cost(detour, level) == 21, "rede conectada pode ter rotas ruins")
	check(Scoring.stars(detour, ideal, level) == 2, "desvio não ganha três estrelas por mera conectividade")
	var weighted := level.duplicate(true)
	weighted["pesos_rotas"] = {"C": 2}
	check(Scoring.route_cost(detour, weighted) == 30, "evento de C altera eficiência das rotas")
	check(Scoring.stars(detour, ideal, weighted) == 1, "rota ineficiente de C pesa na avaliação")

	print("%s — %d falha(s)" % ["OK" if failures == 0 else "FALHOU", failures])
	quit(failures)


func check(condition: bool, label: String) -> void:
	if condition:
		print("  ✓ " + label)
	else:
		failures += 1
		printerr("  ✗ " + label)
