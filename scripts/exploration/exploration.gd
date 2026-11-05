extends Node2D
## Pequena fatia jogável: explorar, conversar, ganhar equipamento e testar uma solução.
const LIA_POSITION := Vector2(540, 510)
const BOARD_POSITION := VillageWorld.BOARD_POSITION
const NURSERY_POSITION := VillageWorld.NURSERY_POSITION
const PLANT_POSITION := Vector2(1352, 652)
const PACK_POSITIONS := {"praca": Vector2(310, 450), "oficina": Vector2(744, 650), "trilha": Vector2(600, 830)}
var task := FirstTask.new()
var persist_progress := true
var player_position := Vector2(440, 500)
var facing := Vector2.DOWN
var walking := false
var walk_time := 0.0
var moved := false
var world: VillageWorld
var actors: Node2D
var camera: Camera2D
var hud: CanvasLayer
var objective_label: Label
var inventory_label: Label
var context_label: Label
var toast_label: Label
var toast_time := 0.0
var planner: RoutePlanner
var modal: Control
var modal_kind := ""
var dialogue: Array[Dictionary] = []
var dialogue_index := 0
var dialogue_callback: Callable
var dialogue_text: Label
var dialogue_portrait: TextureRect
var dialogue_speaker: Label
var dialogue_panel: Control
var notification: AudioStreamPlayer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world = VillageWorld.new()
	add_child(world)
	actors = Node2D.new()
	actors.draw.connect(_draw_actors)
	add_child(actors)
	camera = Camera2D.new()
	camera.position = player_position - Vector2(0, 100)
	camera.zoom = Vector2(1.5, 1.5)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1600
	camera.limit_bottom = 1088
	camera.position_smoothing_enabled = false
	add_child(camera)
	hud = CanvasLayer.new()
	add_child(hud)
	_build_hud()
	_update_hud()
	_toast("Bem-vindo à Vila do Ipê! Use WASD ou as setas para explorar.")

func _build_hud() -> void:
	var location := PanelContainer.new()
	location.add_theme_stylebox_override("panel", EcoTheme.frame(Color("253d4e")))
	EcoTheme.place(location, Rect2(20, 20, 254, 54))
	location.add_child(EcoTheme.label("Vila do Ipê", 23, Color("f4f1d8")))
	hud.add_child(location)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	EcoTheme.place(actions, Rect2(1002, 20, 258, 44))
	actions.add_child(EcoTheme.button("Mochila  I", _inventory))
	actions.add_child(EcoTheme.button("Pausa  Esc", _pause))
	hud.add_child(actions)
	var quest := PanelContainer.new()
	quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest.add_theme_stylebox_override("panel", EcoTheme.frame(Color("253d4e")))
	EcoTheme.place(quest, Rect2(20, 88, 302, 138))
	hud.add_child(quest)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	quest.add_child(column)
	objective_label = EcoTheme.label("", 18, Color("f4f1d8"))
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(objective_label)
	inventory_label = EcoTheme.label("", 15, Color("c6d3be"))
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(inventory_label)
	var controls := PanelContainer.new()
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_theme_stylebox_override("panel", EcoTheme.frame(Color("253d4e")))
	EcoTheme.place(controls, Rect2(260, 658, 760, 46))
	hud.add_child(controls)
	context_label = EcoTheme.label("", 17, Color("f4f1d8"))
	context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(context_label)
	toast_label = EcoTheme.label("", 18, Color.WHITE)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_stylebox_override("normal", EcoTheme.frame(Color("354f60")))
	EcoTheme.place(toast_label, Rect2(280, 578, 720, 60))
	hud.add_child(toast_label)

func _process(delta: float) -> void:
	toast_time = maxf(0, toast_time - delta)
	toast_label.visible = toast_time > 0
	walking = false
	context_label.get_parent().visible = dialogue.is_empty() and not is_instance_valid(modal) and not is_instance_valid(planner)
	if not is_instance_valid(planner) and not is_instance_valid(modal) and dialogue.is_empty() and get_window().has_focus():
		var direction := Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if direction != Vector2.ZERO:
			walking = true
			moved = true
			facing = Vector2(signf(direction.x), 0) if absf(direction.x) > 0 else Vector2(0, signf(direction.y))
			var speed := 220.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 148.0
			_move(direction.normalized() * speed * minf(delta, 0.05))
			walk_time += delta
	camera.position = (player_position - Vector2(0, 100)).round()
	var nearby := nearest_interaction()
	if dialogue.is_empty() and not is_instance_valid(planner):
		context_label.text = "E · " + str(nearby.get("label", "")) + "     |     I · mochila     Esc · pausa" if not nearby.is_empty() else "WASD / setas: andar     Shift: correr     E: interagir     I: mochila     F11: tela cheia"
	actors.queue_redraw()

func _move(amount: Vector2) -> void:
	var next := player_position + Vector2(amount.x, 0)
	if can_stand(next):
		player_position.x = next.x
	next = player_position + Vector2(0, amount.y)
	if can_stand(next):
		player_position.y = next.y

func can_stand(point: Vector2) -> bool:
	return world.can_stand(point) and point.distance_to(LIA_POSITION) > 24

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.alt_pressed and event.keycode == KEY_ENTER:
		return
	if is_instance_valid(planner):
		return
	if not dialogue.is_empty():
		if event.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			_advance_dialogue()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(modal):
		if event.keycode == KEY_ESCAPE or (event.keycode == KEY_I and modal_kind == "inventory"):
			_close_modal()
			get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_E:
			interact()
			get_viewport().set_input_as_handled()
		KEY_I:
			_inventory()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			_pause()
			get_viewport().set_input_as_handled()

func nearest_interaction() -> Dictionary:
	var options: Array = [{"id": "lia", "position": LIA_POSITION, "label": "Conversar com Lia"}, {"id": "board", "position": BOARD_POSITION, "label": "Examinar painel da passagem"}, {"id": "nursery", "position": NURSERY_POSITION, "label": "Abrir armário do viveiro"}, {"id": "plant", "position": PLANT_POSITION, "label": "Cuidar do canteiro"}]
	for id in PACK_POSITIONS:
		if not task.collected.has(id):
			options.append({"id": id, "position": PACK_POSITIONS[id], "label": "Recolher materiais reaproveitáveis"})
	for prop in world.props:
		if prop.kind == "sign":
			options.append({"id": prop.id, "position": prop.position + Vector2(48, 8), "label": "Ler placa", "message": prop.text})
	var nearest: Dictionary = {}
	var best := 76.0
	for option in options:
		var distance: float = player_position.distance_to(option.position)
		if distance < best:
			nearest = option
			best = distance
	return nearest

func interact() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var object := nearest_interaction()
	if object.is_empty():
		_toast("Aproxime-se da Lia, de um objeto ou de uma placa e pressione E.")
		return
	var id: String = object.id
	if id.begins_with("sign:"):
		_toast(object.message)
	elif id == "lia":
		if task.stage == FirstTask.Stage.MEET_LIA:
			_begin_dialogue([
				CharacterArt.page("Aqui é o Carlos, prefeito de VerdeVale, falando pelo rádio da Lia. O viveiro ficou isolado e os moradores precisam dessa passagem para cuidar das mudas.", "carlos", "worried"),
				CharacterArt.page("Eu sou a Lia. A passagem sobre o rio caiu. Um atalho pela mata custaria árvores... mas podemos reaproveitar materiais e encontrar outro caminho.", "lia", "worried"),
				CharacterArt.page("Tome uma mochila de coleta! Recolha os três montinhos de tábuas pela vila com E. Depois, encontre o painel ao lado do rio.", "lia", "happy")
			], _receive_backpack)
		else:
			_begin_dialogue([CharacterArt.page(_lia_hint(), "lia", "thinking" if task.stage in [FirstTask.Stage.COLLECT, FirstTask.Stage.PLAN] else "happy")])
	elif FirstTask.PACKS.has(id):
		if not task.has_backpack:
			_toast("Converse com a Lia para receber uma mochila de coleta.")
		elif task.collect_pack(id):
			_chime(720.0)
			_toast("+2 tábuas reaproveitadas! " + ("Tudo coletado. Vá ao painel perto do rio." if task.stage == FirstTask.Stage.PLAN else "%d/3 montinhos recolhidos." % task.collected.size()))
			_update_hud()
	elif id == "board":
		if task.stage == FirstTask.Stage.PLAN:
			_open_planner()
		elif task.bridge_built:
			_begin_dialogue(["O desvio preservou a mata e a passagem está pronta! Atravesse e visite o viveiro para receber seu próximo equipamento."])
		else:
			_toast("Precisamos das tábuas primeiro. " + task.objective())
	elif id == "nursery":
		if task.claim_seed_kit():
			_chime(780.0)
			_begin_dialogue(["O armário do viveiro guarda um kit de mudas, uma pá pequena e um regador. Equipamento recebido: Kit de mudas!", "Agora você pode recuperar canteiros. Experimente plantar um ipê no terreno marcado, aqui ao sul do viveiro."])
			_update_hud()
		else:
			_toast("Viveiro comunitário: as mudas daqui ajudam a recuperar a mata.")
	elif id == "plant":
		if task.plant():
			_chime(880.0)
			world.planted = true
			world.queue_redraw()
			GameState.exploration_completed = true
			if persist_progress:
				GameState.save_game()
			_update_hud()
			_begin_dialogue([
				CharacterArt.page("Primeira tarefa concluída! Você reaproveitou materiais, reconectou o viveiro e não cortou nenhuma árvore.", "carlos", "happy"),
				CharacterArt.page("Uma nova muda é só o começo. Seu kit vai abrir outras possibilidades nas próximas aventuras de VerdeVale.", "lia", "happy")
			], _finish)
		elif not task.has_seed_kit:
			_toast("Você precisa de um kit de mudas. Procure o armário do viveiro.")
		else:
			_toast("Seu primeiro ipê. Este cantinho já começou a mudar!")

func _receive_backpack() -> void:
	task.meet_lia()
	_chime(620.0)
	_update_hud()
	_toast("Equipamento recebido: Mochila de coleta. Pressione I para ver seus itens.")

func _lia_hint() -> String:
	match task.stage:
		FirstTask.Stage.COLLECT: return "Tem material perto da praça, ao sul da oficina e na trilha mais abaixo. A mochila guarda tudo que você recolher."
		FirstTask.Stage.PLAN: return "Use o painel perto do rio. Clique nos trechos e teste o carrinho. O desvio de cima usa cinco tábuas e preserva a mata."
		FirstTask.Stage.REACH_NURSERY: return "Você conseguiu! Atravesse a passagem até o viveiro. Há um kit de mudas esperando no armário."
		FirstTask.Stage.PLANT: return "Com seu kit, cuide do canteiro ao sul do viveiro. Um pequeno ipê pode começar a recuperação desse lugar."
		_: return "Ficou bonito, não foi? Uma boa solução cuida da comunidade e da floresta ao mesmo tempo."

func _open_planner() -> void:
	if is_instance_valid(planner) or task.stage != FirstTask.Stage.PLAN:
		return
	planner = RoutePlanner.new()
	planner.task = task
	planner.constructed.connect(_construct)
	planner.cancelled.connect(_close_planner)
	hud.add_child(planner)

func _construct(indices: Array) -> void:
	if task.apply_route(indices):
		_chime(740.0)
		world.bridge_built = true
		world.queue_redraw()
		_close_planner()
		_update_hud()
		_toast("Passagem construída! 5 tábuas usadas, nenhuma árvore cortada. Atravesse até o viveiro.")

func _close_planner() -> void:
	if is_instance_valid(planner):
		planner.get_parent().remove_child(planner)
		planner.queue_free()
	planner = null

func _begin_dialogue(pages: Array, callback: Callable = Callable()) -> void:
	toast_time = 0
	toast_label.hide()
	dialogue.clear()
	for entry in pages:
		dialogue.append(entry if entry is Dictionary else CharacterArt.page(str(entry)))
	if dialogue.is_empty():
		return
	dialogue_index = 0
	dialogue_callback = callback
	dialogue_panel = Control.new()
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(dialogue_panel)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.frame(Color("e8eddb")))
	EcoTheme.place(panel, Rect2(104, 466, 1072, 238))
	dialogue_panel.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	panel.add_child(row)
	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", EcoTheme.frame(Color("d2dcc8")))
	portrait_frame.custom_minimum_size = Vector2(176, 185)
	row.add_child(portrait_frame)
	dialogue_portrait = TextureRect.new()
	dialogue_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(dialogue_portrait)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	dialogue_speaker = EcoTheme.label("", 23)
	column.add_child(dialogue_speaker)
	dialogue_text = EcoTheme.label("", 23)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(dialogue_text)
	var advance := EcoTheme.button("Continuar  E / Enter", _advance_dialogue, true)
	advance.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(advance)
	_show_dialogue_page()

func _show_dialogue_page() -> void:
	var entry: Dictionary = dialogue[dialogue_index]
	dialogue_portrait.texture = CharacterArt.portrait(entry.character, entry.expression)
	dialogue_speaker.text = CharacterArt.NAMES.get(entry.character, CharacterArt.NAMES.lia)
	dialogue_text.text = entry.text

func _advance_dialogue() -> void:
	if dialogue.is_empty():
		return
	dialogue_index += 1
	if dialogue_index < dialogue.size():
		_show_dialogue_page()
	else:
		dialogue.clear()
		dialogue_panel.queue_free()
		var callback := dialogue_callback
		dialogue_callback = Callable()
		if callback.is_valid():
			callback.call()

func _update_hud() -> void:
	objective_label.text = task.objective()
	inventory_label.text = "Tábuas: %d   |   %s" % [task.planks, "Kit de mudas" if task.has_seed_kit else "Mochila" if task.has_backpack else "Sem equipamento"]

func _toast(text: String) -> void:
	toast_label.text = text
	toast_time = 6.0
	toast_label.show()

func _inventory() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	modal_kind = "inventory"
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.12, 0.17, 0.8)
	shade.size = Vector2(1280, 720)
	modal.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.frame())
	EcoTheme.place(panel, Rect2(270, 130, 740, 460))
	modal.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	panel.add_child(column)
	column.add_child(EcoTheme.label("Sua mochila", 32))
	var items := HBoxContainer.new()
	items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items.add_theme_constant_override("separation", 16)
	column.add_child(items)
	var entries := [
		["Mochila de coleta", "Equipada" if task.has_backpack else "Fale com a Lia", "Recolhe materiais pela vila.", 0, task.has_backpack],
		["Tábuas", str(task.planks) + " disponíveis", "Madeira para a passagem.", 1, task.planks > 0],
		["Kit de mudas", "Na mochila" if task.has_seed_kit else "No viveiro", "Recupera os canteiros.", 2, task.has_seed_kit]]
	for entry in entries:
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_stylebox_override("panel", EcoTheme.frame(Color("dce4d1")))
		items.add_child(slot)
		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation", 10)
		slot.add_child(content)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(150, 72)
		icon.draw.connect(_draw_item_icon.bind(icon, int(entry[3]), bool(entry[4])))
		content.add_child(icon)
		content.add_child(EcoTheme.label(entry[0], 20))
		content.add_child(EcoTheme.label(entry[1], 17))
		var note := EcoTheme.label(entry[2], 16, EcoTheme.MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(note)
	column.add_child(EcoTheme.button("Voltar ao jogo  I / Esc", _close_modal, true))

func _draw_item_icon(canvas: Control, kind: int, available: bool) -> void:
	var ink := Color("354f60") if available else Color("909c91")
	var center := Vector2(canvas.size.x / 2, 36)
	if kind == 0:
		canvas.draw_rect(Rect2(center + Vector2(-17, -24), Vector2(34, 48)), ink)
		canvas.draw_rect(Rect2(center + Vector2(-11, 1), Vector2(22, 16)), Color("c9a05f"))
		canvas.draw_rect(Rect2(center + Vector2(-8, -31), Vector2(16, 7)), ink, false, 4)
	elif kind == 1:
		for y in [-18, -2, 14]:
			canvas.draw_rect(Rect2(center + Vector2(-28, y), Vector2(56, 11)), Color("a27a4e") if available else ink)
			canvas.draw_line(center + Vector2(-23, y + 5), center + Vector2(19, y + 5), Color("cfb380"), 2)
	else:
		canvas.draw_rect(Rect2(center + Vector2(-17, 4), Vector2(34, 24)), Color("a27a4e") if available else ink)
		canvas.draw_line(center + Vector2(0, 5), center + Vector2(0, -22), ink, 4)
		canvas.draw_rect(Rect2(center + Vector2(-18, -24), Vector2(18, 10)), ink)
		canvas.draw_rect(Rect2(center + Vector2(0, -15), Vector2(18, 10)), ink)

func _pause() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	_show_modal("Uma pausa na trilha", "Ande com WASD ou setas. Use E perto de pessoas e objetos. Sua mochila está em I. Você pode experimentar projetos sem gastar materiais até construir.", [["Continuar", _close_modal], ["Recomeçar exploração", _restart], ["Voltar ao menu", _menu]], "pause")

func _finish() -> void:
	_show_modal("Um caminho sem cortes", "Tarefa 1 concluída!\n\n3 montinhos reaproveitados\nPassagem testada e construída\n0 árvores cortadas\n1 ipê plantado\n\nA vila continua aberta para explorar. Este é o começo da aventura.", [["Continuar explorando", _close_modal], ["Voltar ao menu", _menu]], "complete")

func _show_modal(title: String, body: String, actions: Array, kind: String) -> void:
	modal_kind = kind
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.16, 0.11, 0.75)
	shade.size = Vector2(1280, 720)
	modal.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.frame())
	EcoTheme.place(panel, Rect2(320, 90, 640, 540))
	modal.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(EcoTheme.label(title, 31))
	var description := EcoTheme.label(body, 20)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(description)
	for action in actions:
		column.add_child(EcoTheme.button(action[0], action[1], true))

func _close_modal() -> void:
	if is_instance_valid(modal):
		modal.get_parent().remove_child(modal)
		modal.queue_free()
	modal = null
	modal_kind = ""

func _restart() -> void:
	get_tree().reload_current_scene()

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _draw_actors() -> void:
	for id in PACK_POSITIONS:
		if not task.collected.has(id):
			var pack: Vector2 = PACK_POSITIONS[id]
			actors.draw_rect(Rect2(pack + Vector2(-17, -6), Vector2(36, 11)), Color("705f45"))
			for offset in [-7, 0, 7]:
				actors.draw_rect(Rect2(pack + Vector2(-16, offset - 12), Vector2(30, 5)), Color("c3a16d"))
				actors.draw_rect(Rect2(pack + Vector2(-13, offset - 11), Vector2(23, 1)), Color("e3c891"))
			if task.stage == FirstTask.Stage.COLLECT:
				_marker(pack, "Tábuas")
	var people: Array[Dictionary] = world.depth_props()
	people.append({"kind": "lia", "position": LIA_POSITION, "sort_y": LIA_POSITION.y})
	people.append({"kind": "player", "position": player_position, "sort_y": player_position.y})
	people.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sort_y < b.sort_y)
	for person in people:
		if person.kind == "lia":
			var direction := Vector2.DOWN
			var delta: Vector2 = player_position - LIA_POSITION
			if delta.length() < 160:
				direction = Vector2(signf(delta.x), 0) if absf(delta.x) > absf(delta.y) else Vector2(0, signf(delta.y))
			CharacterArt.draw_lia(actors, person.position, direction)
		elif person.kind == "player":
			CharacterArt.draw_player(actors, person.position.round(), facing, -1 if not walking else int(walk_time * 8) % 4)
		else:
			world.draw_prop(actors, person)
	if task.stage == FirstTask.Stage.MEET_LIA:
		_marker(LIA_POSITION + Vector2(0, -33), "Lia")
	elif task.stage == FirstTask.Stage.PLAN:
		_marker(BOARD_POSITION + Vector2(0, -28), "Planejar")
	elif task.stage == FirstTask.Stage.REACH_NURSERY:
		_marker(NURSERY_POSITION + Vector2(0, -28), "Equipamento")
	elif task.stage == FirstTask.Stage.PLANT:
		_marker(PLANT_POSITION + Vector2(0, -16), "Plantar")
	var nearby := nearest_interaction()
	if not nearby.is_empty() and dialogue.is_empty() and not is_instance_valid(planner) and not is_instance_valid(modal):
		actors.draw_style_box(EcoTheme.panel(Color("f4eed2"), 4), Rect2(player_position + Vector2(-25, -67), Vector2(50, 24)))
		actors.draw_string(EcoTheme.FONT, player_position + Vector2(-20, -50), "E", HORIZONTAL_ALIGNMENT_CENTER, 40, 16, EcoTheme.INK)

func _marker(point: Vector2, text: String) -> void:
	actors.draw_colored_polygon(PackedVector2Array([point + Vector2(-7, -44), point + Vector2(7, -44), point + Vector2(0, -35)]), Color("fff3b4"))
	actors.draw_string(EcoTheme.FONT, point + Vector2(-65, -52), text, HORIZONTAL_ALIGNMENT_CENTER, 130, 16, Color("254e3d"))

func _chime(frequency: float) -> void:
	if not GameState.sound_enabled or DisplayServer.get_name() == "headless":
		return
	if notification == null:
		notification = AudioStreamPlayer.new()
		add_child(notification)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(6600)
	for i in 3300:
		var sample := int(sin(TAU * frequency * i / 22050.0) * 2200 * (1.0 - float(i) / 3300))
		samples[i * 2] = sample & 255
		samples[i * 2 + 1] = (sample >> 8) & 255
	wave.data = samples
	notification.stream = wave
	notification.play()

func _exit_tree() -> void:
	if is_instance_valid(notification):
		notification.stop()
