extends Node2D
## Fase 1: tutorial de rotas de coleta. As outras fases não fazem parte desta entrega.

const NODE_RADIUS := 42.0
const MAP := Rect2(300, 86, 960, 470)
const ORANGE := Color("b86d37")
const BACKDROP = preload("res://assets/praca-tutorial.png")
const LIA = preload("res://assets/art/raw/lia_feliz.png")

var level: Dictionary
var graph: CityGraph
var built: CityGraph
var ideal: CityGraph
var budget := 0
var selected := ""
var history: Array = []
var tutorial_step := 0
var event_seen := false
var completed := false
var modal_kind := ""
var sound_button: Button
var undo_button: Button
var verify_button: Button
var modal: Control
var stats: Label
var info: Label
var guidance: Label
var node_info: Label
var confirm_button: Button
var pending: Array = []
var audio_player: AudioStreamPlayer

func _ready() -> void:
	level = LevelLoader.load_level(1)
	graph = CityGraph.from_level(level)
	ideal = Scoring.ideal_solution(graph, level)
	built = CityGraph.new()
	for id in graph.nodes:
		built.add_node(id, graph.nodes[id])
	budget = int(level.get("orcamento", 14))
	_make_hud()
	_update_info("Bem-vindo a VerdeVale. Vamos planejar a coleta juntos.")
	_intro()

func _make_hud() -> void:
	var old := $HUD/Info
	old.queue_free()
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", EcoTheme.panel(EcoTheme.GREEN, 0))
	EcoTheme.place(top, Rect2(0, 0, 1280, 72))
	$HUD.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 25)
	top.add_child(row)
	row.add_child(EcoTheme.label("ecoCITY", 30, Color("e6ecc9")))
	stats = EcoTheme.label("", 18, Color.WHITE)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stats)
	sound_button = EcoTheme.button("Som ligado" if GameState.sound_enabled else "Som desligado", _toggle_sound)
	row.add_child(sound_button)
	row.add_child(EcoTheme.button("Pausar  Esc", _pause))
	var sidebar := PanelContainer.new()
	sidebar.add_theme_stylebox_override("panel", EcoTheme.panel())
	EcoTheme.place(sidebar, Rect2(16, 86, 268, 470))
	$HUD.add_child(sidebar)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	sidebar.add_child(column)
	column.add_child(EcoTheme.label("01 / Coleta de lixo", 22))
	var objective := EcoTheme.label("Ligue os quatro bairros a R pelos menores caminhos.", 16)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(objective)
	guidance = EcoTheme.label("", 16, EcoTheme.GREEN)
	guidance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(guidance)
	node_info = EcoTheme.label("Selecione um bairro para ver as ruas e seus custos.", 14, EcoTheme.MUTED)
	node_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(node_info)
	confirm_button = EcoTheme.button("Construir ligação", _confirm_connection, true)
	confirm_button.hide()
	column.add_child(confirm_button)
	column.add_child(EcoTheme.button("Dica da Lia", _hint))
	undo_button = EcoTheme.button("Desfazer  Ctrl+Z", _undo)
	column.add_child(undo_button)
	verify_button = EcoTheme.button("Verificar solução  Enter", _verify, true)
	column.add_child(verify_button)
	var bottom := PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", EcoTheme.panel())
	EcoTheme.place(bottom, Rect2(16, 572, 1248, 132))
	$HUD.add_child(bottom)
	var dialogue_row := HBoxContainer.new()
	dialogue_row.add_theme_constant_override("separation", 20)
	bottom.add_child(dialogue_row)
	var portrait := TextureRect.new()
	portrait.texture = LIA
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(94, 100)
	dialogue_row.add_child(portrait)
	var speech := VBoxContainer.new()
	speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_row.add_child(speech)
	speech.add_child(EcoTheme.label("Lia · engenheira ambiental", 19))
	info = EcoTheme.label("", 18)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_child(info)
	speech.add_child(EcoTheme.label("Clique em dois locais para planejar • Confirme o preço • Botão direito na rua: remover", 15, EcoTheme.MUTED))

func _intro() -> void:
	_show_modal("VerdeVale precisa de você", "O lixo se acumula nas ruas. Sou a Lia, engenheira do EcoCity. Vamos criar rotas para levar os resíduos dos bairros até o centro de reciclagem.", [["Conhecer o mapa", _intro_map]])

func _intro_map() -> void:
	_show_modal("Pontos, ruas e escolhas", "Cada bairro é um ponto, e cada rua tem um custo. Temos 14 recursos. Primeiro, selecione o Bairro A; depois, o Bairro C, e confirme a ligação de custo 2.", [["Começar o tutorial", _start_tutorial]])

func _start_tutorial() -> void:
	_close_modal()
	tutorial_step = 1
	_update_info("Clique no Bairro A. O círculo destacado mostra onde começar.")

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action_pressed("ui_cancel"):
		if modal_kind == "pause":
			_close_modal()
		elif not completed and not is_instance_valid(modal):
			_pause()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(modal) or completed:
		return
	if event.keycode == KEY_Z and (event.ctrl_pressed or event.meta_pressed):
		_undo()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if not pending.is_empty():
			_confirm_connection()
		else:
			_verify()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(modal) or completed:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(_node_at(get_global_mouse_position()))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_remove_at(get_global_mouse_position())

func _node_at(point: Vector2) -> String:
	for id in graph.nodes:
		if graph.nodes[id]["pos"].distance_to(point) <= NODE_RADIUS:
			return id
	return ""

func _click(id: String) -> void:
	if completed or is_instance_valid(modal) or (not id.is_empty() and not graph.nodes.has(id)):
		return
	if id.is_empty():
		selected = ""
		pending.clear()
		confirm_button.hide()
		node_info.text = "Selecione um bairro para ver as ruas e seus custos."
		if tutorial_step == 2:
			tutorial_step = 1
		_update_info("Seleção cancelada. Escolha um bairro para planejar uma rua.")
		queue_redraw()
		return
	if tutorial_step == 1 and id != "A":
		_update_info("Vamos começar pelo Bairro A, à esquerda do mapa.")
		return
	if tutorial_step == 2 and selected.is_empty() and id != "A":
		_update_info("Selecione A novamente e depois C para planejar a primeira rua.")
		return
	if tutorial_step == 1:
		tutorial_step = 2
	if selected != "" and selected != id:
		if graph.has_edge(selected, id) and not built.has_edge(selected, id):
			if tutorial_step == 2 and CityGraph.edge_key(selected, id) != "A|C":
				_update_info("No primeiro exercício, escolha a rua A–C, que custa 2.")
				return
			pending = [selected, id]
			confirm_button.text = "Construir %s–%s · %d" % [selected, id, graph.cost(selected, id)]
			confirm_button.disabled = graph.cost(selected, id) > budget
			confirm_button.show()
			node_info.text = "Rua %s–%s\nCusto: %d · Disponível: %d" % [selected, id, graph.cost(selected, id), budget]
			_update_info("Faltam recursos para esta rua. Desfaça uma ligação ou escolha outra rota." if confirm_button.disabled else "Confira o custo no painel e confirme a construção. Você só gasta depois de confirmar.")
			queue_redraw()
			return
		elif not graph.has_edge(selected, id):
			_update_info("Não existe rua entre %s e %s. Escolha uma ligação desenhada no mapa." % [selected, id])
	selected = id
	pending.clear()
	confirm_button.hide()
	var connections: PackedStringArray = []
	for neighbor in graph.neighbors(id):
		connections.append("%s: %d" % [neighbor, graph.cost(id, neighbor)])
	node_info.text = "%s\nRuas → %s" % ["Centro de reciclagem" if id == "R" else "Bairro " + id, " / ".join(connections)]
	queue_redraw()

func _confirm_connection() -> void:
	if pending.is_empty() or completed or is_instance_valid(modal):
		return
	var a: String = pending[0]
	var b: String = pending[1]
	pending.clear()
	confirm_button.hide()
	_connect(a, b)
	selected = ""
	queue_redraw()

func _connect(a: String, b: String) -> bool:
	if completed or is_instance_valid(modal):
		return false
	if not graph.has_edge(a, b) or graph.is_blocked(a, b) or built.has_edge(a, b):
		return false
	var cost: int = graph.cost(a, b)
	if cost > budget:
		_update_info("Faltam recursos: a rua custa %d e você tem %d. Desfaça uma ligação para recuperar o valor." % [cost, budget])
		return false
	built.add_edge(a, b, cost)
	budget -= cost
	history.append([a, b])
	node_info.text = "Rua %s–%s construída.\nSelecione outro bairro para continuar." % [a, b]
	if tutorial_step == 2:
		tutorial_step = 3
	_update_info("Ligação %s–%s construída por %d. Agora conecte todos os bairros a R. Some os custos de cada caminho!" % [a, b, cost])
	_tone(620)
	if history.size() >= 2 and not event_seen:
		event_seen = true
		_show_modal("Imprevisto no Bairro C", "A produção de lixo aumentou no Bairro C! Priorize uma rota eficiente de C até R. O evento aumenta o peso desse bairro na avaliação das rotas.", [["Ajustar o planejamento", _close_modal]])
	queue_redraw()
	return true

func _undo() -> void:
	if completed or is_instance_valid(modal) or history.is_empty():
		return
	var last: Array = history.pop_back()
	_remove(last[0], last[1])

func _remove(a: String, b: String) -> void:
	if completed or is_instance_valid(modal):
		return
	if not built.has_edge(a, b):
		return
	budget += built.cost(a, b)
	built.remove_edge(a, b)
	for i in range(history.size() - 1, -1, -1):
		if CityGraph.edge_key(history[i][0], history[i][1]) == CityGraph.edge_key(a, b):
			history.remove_at(i)
	pending.clear()
	confirm_button.hide()
	selected = ""
	node_info.text = "Selecione um bairro para ver as ruas e seus custos."
	_update_info("Rua %s–%s removida. Seus recursos foram devolvidos." % [a, b])
	queue_redraw()

func _remove_at(point: Vector2) -> void:
	for e in built.edges():
		var a: Vector2 = graph.nodes[e[0]]["pos"]
		var b: Vector2 = graph.nodes[e[1]]["pos"]
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)) < 18:
			_remove(e[0], e[1])
			return

func _verify() -> void:
	if completed or is_instance_valid(modal):
		return
	var scoring_level := level.duplicate(true)
	if event_seen:
		scoring_level["pesos_rotas"] = {"C": 2}
	var earned := Scoring.stars(built, ideal, scoring_level)
	if earned == 0:
		var missing: PackedStringArray = []
		var reachable := built.reachable_from("R")
		for id in graph.nodes:
			if not reachable.has(id):
				missing.append(id)
		_update_info("Ainda falta levar a coleta aos bairros %s. Eles precisam de um caminho até R." % ", ".join(missing))
		return
	completed = true
	GameState.record_result(1, earned)
	_update_info("Já dá para ver a diferença nas ruas! Você concluiu o tutorial de VerdeVale.")
	queue_redraw()
	_tone(880)
	var star_text := "★".repeat(earned) + "☆".repeat(3 - earned)
	var efficiency := Scoring.route_cost(built, scoring_level)
	var best := Scoring.route_cost(ideal, scoring_level)
	_show_modal("%s  Coleta organizada!" % star_text, "Construção: %d recursos. Soma das rotas: %d (ideal: %d).\n%s\nVocê concluiu a Fase 1. As outras fases não fazem parte desta versão." % [built.total_cost(), efficiency, best, "Excelente! Todos os bairros têm os menores caminhos." if earned == 3 else "Todos os bairros atendidos! Repita para buscar rotas mais eficientes."], [["Jogar novamente" if earned == 3 else "Tentar 3 estrelas", _restart], ["Voltar ao menu", _menu]])

func _hint() -> void:
	if completed or is_instance_valid(modal):
		return
	if tutorial_step < 3:
		_update_info("Selecione A, depois C, e confirme a rua de custo 2. Cada rua pode ser desfeita.")
	else:
		_update_info("Compare: A→B→R custa 7; A→C→D→R também custa 7. C→D→R custa 5. Não é preciso construir todas as ruas!")

func _update_info(message: String) -> void:
	if not is_instance_valid(info):
		return
	info.text = message
	var served := built.reachable_from("R").size() - 1
	stats.text = "Recursos  %d / %d     Coleta  %d / %d     Poluição  %d%%" % [budget, int(level.get("orcamento", 14)), served, graph.nodes.size() - 1, 80 - served * 18]
	undo_button.disabled = history.is_empty() or completed
	verify_button.disabled = completed
	guidance.text = "Tutorial concluído!\nTodos os bairros atendidos." if completed else "1. Selecione A" if tutorial_step <= 1 else "2. Ligue A a C por 2" if tutorial_step == 2 else "3. Conecte os bairros a R\n4. Verifique sua solução"

func _show_modal(title: String, text: String, actions: Array, kind: String = "dialogue") -> void:
	_close_modal()
	modal_kind = kind
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$HUD.add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.16, 0.11, 0.75)
	shade.size = Vector2(1280, 720)
	modal.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.panel())
	EcoTheme.place(panel, Rect2(325, 160, 630, 410))
	modal.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var heading := EcoTheme.label(title, 30)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(heading)
	var body := EcoTheme.label(text, 21)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	for action in actions:
		box.add_child(EcoTheme.button(action[0], action[1], true))
	box.get_child(box.get_child_count() - actions.size()).grab_focus()

func _close_modal() -> void:
	modal_kind = ""
	if is_instance_valid(modal):
		modal.get_parent().remove_child(modal)
		modal.queue_free()
	modal = null

func _pause() -> void:
	if completed:
		return
	if is_instance_valid(modal):
		return
	_show_modal("Uma pausa para planejar", "O planejamento não tem limite de tempo. Continue quando quiser.", [["Continuar", _close_modal], ["Recomeçar fase", _restart], ["Menu", _menu]], "pause")

func _restart() -> void:
	get_tree().reload_current_scene()

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _toggle_sound() -> void:
	GameState.sound_enabled = not GameState.sound_enabled
	GameState.save_game()
	sound_button.text = "Som ligado" if GameState.sound_enabled else "Som desligado"
	_update_info("Sons ativados." if GameState.sound_enabled else "Sons desativados.")

func _tone(frequency: float) -> void:
	if not GameState.sound_enabled or DisplayServer.get_name() == "headless":
		return
	if audio_player == null:
		audio_player = AudioStreamPlayer.new()
		add_child(audio_player)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(8800)
	for i in 4400:
		var sample := int(sin(TAU * frequency * i / 22050.0) * 3200 * (1.0 - float(i) / 4400))
		samples[i * 2] = sample & 255
		samples[i * 2 + 1] = (sample >> 8) & 255
	wave.data = samples
	audio_player.stream = wave
	audio_player.play()

func _exit_tree() -> void:
	if is_instance_valid(audio_player):
		audio_player.stop()

func _draw() -> void:
	if graph == null:
		return
	draw_rect(Rect2(0, 0, 1280, 720), EcoTheme.PAPER)
	draw_texture_rect(BACKDROP, MAP, false, Color(0.9, 0.9, 0.82) if not completed else Color.WHITE)
	draw_rect(MAP, Color(0.83, 0.82, 0.7, 0.45) if not completed else Color(1, 1, 1, 0.05))
	var font: Font = EcoTheme.FONT
	for e in graph.edges():
		var a: Vector2 = graph.nodes[e[0]]["pos"]
		var b: Vector2 = graph.nodes[e[1]]["pos"]
		var active := built.has_edge(e[0], e[1])
		var preview := pending.size() == 2 and CityGraph.edge_key(e[0], e[1]) == CityGraph.edge_key(pending[0], pending[1])
		draw_line(a, b, Color("ece8d4"), 23, true)
		draw_line(a, b, ORANGE if active else Color("e0ad43") if preview else Color("9c9d88"), 13 if active else 7, true)
		var mid := (a + b) / 2
		draw_circle(mid, 19, Color("fff9e7"))
		draw_string(font, mid + Vector2(-18, 7), str(e[2]), HORIZONTAL_ALIGNMENT_CENTER, 36, 20, EcoTheme.INK)
	var reachable := built.reachable_from("R")
	for id in graph.nodes:
		var pos: Vector2 = graph.nodes[id]["pos"]
		var connected := reachable.has(id)
		draw_circle(pos + Vector2(0, 10), 45, Color(0.18, 0.24, 0.15, 0.16))
		draw_circle(pos, NODE_RADIUS, Color("e4ecd0") if connected else Color("ddd9c4"))
		if id == selected or (tutorial_step == 1 and id == "A") or (tutorial_step == 2 and id == "C"):
			draw_arc(pos, NODE_RADIUS + 5, 0, TAU, 48, ORANGE, 4, true)
		if id == "R":
			draw_style_box(EcoTheme.panel(EcoTheme.GREEN, 5), Rect2(pos + Vector2(-27, -22), Vector2(54, 38)))
			draw_string(font, pos + Vector2(-22, 7), "R", HORIZONTAL_ALIGNMENT_CENTER, 44, 27, Color.WHITE)
		else:
			_draw_house(pos, connected)
			if not connected:
				for i in (4 if id == "C" and event_seen else 2):
					draw_circle(pos + Vector2(26 + i * 5, 15 - i % 2 * 8), 5, Color("6f705a"))
		draw_string(font, pos + Vector2(-85, 70), "Reciclagem R" if id == "R" else "Bairro " + id, HORIZONTAL_ALIGNMENT_CENTER, 170, 20, EcoTheme.INK)
		if connected and id != "R":
			draw_string(font, pos + Vector2(-55, 89), "coleta ativa", HORIZONTAL_ALIGNMENT_CENTER, 110, 15, Color("365f3b"))
	if completed:
		for x in [550, 660, 900, 1000]:
			draw_rect(Rect2(x - 4, 510, 8, 22), Color("876240"))
			draw_circle(Vector2(x, 500), 19, Color("719b4e"))

func _draw_house(pos: Vector2, connected: bool) -> void:
	var fill := Color("e4b476") if connected else Color("aeaa8b")
	draw_rect(Rect2(pos + Vector2(-23, -10), Vector2(46, 33)), fill)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-30, -10), pos + Vector2(0, -34), pos + Vector2(30, -10)]), Color("bd774a") if connected else Color("857b66"))
	draw_rect(Rect2(pos + Vector2(-5, 5), Vector2(11, 18)), EcoTheme.GREEN)
	draw_rect(Rect2(pos + Vector2(11, -2), Vector2(8, 8)), Color("fff4c7"))
