extends Node2D
## Protótipo de fase: desenha o grafo e deixa o jogador construir ligações.
## Clique em um nó e depois em outro para ligar; Ctrl+Z desfaz; Enter verifica; Esc volta ao menu.

const NODE_RADIUS := 26.0
const SYSTEM_COLORS := {
	"lixo": Color("b5541c"),
	"energia": Color("e0a800"),
	"agua": Color("2a6db5"),
	"transporte": Color("2e7d4f"),
}

var level: Dictionary
var graph: CityGraph
var built: CityGraph
var ideal: CityGraph
var budget := 0
var selected := ""
var history: Array = []  # ligações na ordem em que foram feitas, para desfazer

@onready var info: Label = $HUD/Info


func _ready() -> void:
	level = LevelLoader.load_level(GameState.current_level)
	graph = CityGraph.from_level(level)
	ideal = Scoring.ideal_solution(graph, level)
	built = CityGraph.new()
	for id in graph.nodes:
		built.add_node(id, graph.nodes[id])
	budget = int(level.get("orcamento", 0))
	_update_info(level.get("objetivo_texto", ""))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(_node_at(get_global_mouse_position()))
	elif event.is_action_pressed("ui_undo"):
		_undo()
	elif event.is_action_pressed("ui_accept"):
		_verify()
	elif event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _node_at(point: Vector2) -> String:
	for id in graph.nodes:
		if graph.nodes[id]["pos"].distance_to(point) <= NODE_RADIUS:
			return id
	return ""


func _click(id: String) -> void:
	if id != "" and selected != "" and selected != id:
		_connect(selected, id)
	selected = id
	queue_redraw()


func _connect(a: String, b: String) -> void:
	if not graph.has_edge(a, b):
		_update_info("Não existe rua entre %s e %s." % [a, b])
		return
	if graph.is_blocked(a, b):
		_update_info("Essa ligação está bloqueada.")
		return
	if built.has_edge(a, b):
		return
	var c := graph.cost(a, b)
	if c > budget:
		_update_info("Recursos insuficientes (custo %d)." % c)
		return
	built.add_edge(a, b, c)
	budget -= c
	history.append([a, b])
	_update_info("Ligação %s–%s construída (custo %d)." % [a, b, c])


func _undo() -> void:
	if history.is_empty():
		return
	var last: Array = history.pop_back()
	budget += built.cost(last[0], last[1])
	built.remove_edge(last[0], last[1])
	_update_info("Ligação %s–%s desfeita." % [last[0], last[1]])
	queue_redraw()


func _verify() -> void:
	var earned := Scoring.stars(built, ideal, level)
	if earned == 0:
		_update_info("Ainda há locais sem ligação.")
		return
	GameState.record_result(GameState.current_level, earned)
	_update_info("Fase concluída! %d estrela(s). Seu custo: %d · Ideal: %d" % [earned, built.total_cost(), ideal.total_cost()])


func _update_info(message: String) -> void:
	info.text = "Fase %d — %s    Recursos: %d\n%s\n[Enter] verificar   [Ctrl+Z] desfazer   [Esc] menu" % [
		GameState.current_level, level.get("titulo", ""), budget, message]


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var color: Color = SYSTEM_COLORS.get(level.get("sistema", ""), Color("2e7d4f"))
	for e in graph.edges():
		var pa: Vector2 = graph.nodes[e[0]]["pos"]
		var pb: Vector2 = graph.nodes[e[1]]["pos"]
		var is_built := built.has_edge(e[0], e[1])
		var line_color: Color = Color(0.6, 0.6, 0.6)
		if is_built:
			line_color = color
		elif graph.is_blocked(e[0], e[1]):
			line_color = Color(0.75, 0.3, 0.3)
		draw_line(pa, pb, line_color, 6.0 if is_built else 3.0)
		var mid := (pa + pb) / 2.0
		draw_circle(mid, 13.0, Color.WHITE)
		draw_string(font, mid + Vector2(-13, 6), str(e[2]), HORIZONTAL_ALIGNMENT_CENTER, 26, 16, Color.BLACK)
	for id in graph.nodes:
		var node: Dictionary = graph.nodes[id]
		var fill: Color = Color(0.4, 0.4, 0.4) if node["tipo"] == "bairro" else color
		draw_circle(node["pos"], NODE_RADIUS, fill)
		if id == selected:
			draw_arc(node["pos"], NODE_RADIUS + 5, 0, TAU, 32, Color.ORANGE_RED, 3.0)
		draw_string(font, node["pos"] + Vector2(-NODE_RADIUS, 7), id, HORIZONTAL_ALIGNMENT_CENTER, NODE_RADIUS * 2, 20, Color.WHITE)
