extends Node2D
## Pequena fatia jogável: explorar, conversar, ganhar equipamento e testar uma solução.
const LIA_POSITION := Vector2(540, 510)
const BOARD_POSITION := VillageWorld.BOARD_POSITION
const NURSERY_POSITION := VillageWorld.NURSERY_POSITION
const PLANT_POSITION := Vector2(1352, 652)
const PACK_POSITIONS := {"praca": Vector2(310, 450), "oficina": Vector2(744, 650), "trilha": Vector2(600, 830), "associacao": Vector2(380, 930), "pomar": Vector2(780, 900), "margem": Vector2(920, 760)}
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
var backpack_button: Button
var player_visual: Node2D
var lia_visual: Node2D
var prop_layer: Node2D
var cached_nearby: Dictionary = {}
var last_player_frame := -99
var last_player_facing := Vector2.ZERO
var last_equipped := false
var last_lia_facing := Vector2.ZERO
var marker_signature := 0
var interaction_revision := -1
var interaction_options: Array = []
var field_action := FieldAction.new()
var tutorial_plot := 0
var action_locked := false
var handoff_active := false
var handoff_time := 0.0
var handoff_start := Vector2.ZERO
var handoff_target := Vector2.ZERO
var handoff_bag: Node2D
var visual_redraws := 0
var notification: AudioStreamPlayer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world = _create_world()
	world.z_index = -2000
	add_child(world)
	actors = Node2D.new()
	actors.z_index = 1800
	actors.draw.connect(_draw_actors)
	add_child(actors)
	camera = Camera2D.new()
	camera.position = player_position - Vector2(0, 100)
	camera.zoom = Vector2(1.5, 1.5)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world.bounds().size.x)
	camera.limit_bottom = int(world.bounds().size.y)
	camera.position_smoothing_enabled = false
	add_child(camera)
	hud = CanvasLayer.new()
	add_child(hud)
	_build_hud()
	if persist_progress and not GameState.return_to_village and get_script().resource_path == "res://scripts/exploration/exploration.gd":
		var saved: Dictionary = GameState.village_progress
		if saved.get("task") is Dictionary: task.restore(saved.task)
		if saved.get("plot") is int or saved.get("plot") is float: tutorial_plot = clampi(int(saved.plot), 0, 2)
		world.bridge_built = task.bridge_built
		world.planted = task.stage == FirstTask.Stage.COMPLETE
		world.queue_redraw()
	if GameState.return_to_village and get_script().resource_path == "res://scripts/exploration/exploration.gd":
		GameState.return_to_village = false
		task.has_backpack = true
		task.has_seed_kit = true
		task.bridge_built = true
		task.repaired_tools = true
		task.inspected.assign(["bank", "support"])
		task.planks = 1
		task.route_indices = [0, 1]
		task.collected.assign(FirstTask.PACKS)
		task.stage = FirstTask.Stage.COMPLETE
		world.bridge_built = true
		world.planted = true
		world.queue_redraw()
	_build_visuals()
	_update_hud()
	_sync_visuals()

func _create_world() -> VillageWorld:
	return VillageWorld.new()

func _hud_text(text: String, rect: Rect2, size: int, color: Color) -> Label:
	var label := EcoTheme.label(text, size, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.12, 0.09, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.09, 0.65))
	label.add_theme_constant_override("outline_size", 4)
	EcoTheme.place(label, rect)
	hud.add_child(label)
	return label

func _build_hud() -> void:
	_hud_text("Vila do Ipê", Rect2(28, 22, 300, 34), 24, Color("fff5d8"))
	objective_label = _hud_text("", Rect2(28, 62, 360, 62), 17, Color.WHITE)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_label = _hud_text("", Rect2(28, 130, 300, 26), 16, Color("fff5d8"))
	backpack_button = EcoTheme.button("Mochila  I", _inventory)
	EcoTheme.place(backpack_button, Rect2(1020, 24, 130, 40))
	hud.add_child(backpack_button)
	var pause_button := EcoTheme.button("Esc", _pause)
	EcoTheme.place(pause_button, Rect2(1170, 24, 82, 40))
	hud.add_child(pause_button)
	var controls := Control.new()
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(controls)
	context_label = EcoTheme.label("", 18, Color("fff5d8"))
	context_label.add_theme_color_override("font_outline_color", Color("243c2e"))
	context_label.add_theme_constant_override("outline_size", 6)
	context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EcoTheme.place(context_label, Rect2(340, 658, 600, 36))
	controls.add_child(context_label)
	toast_label = _hud_text("", Rect2(280, 594, 720, 48), 18, Color.WHITE)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _process(delta: float) -> void:
	var had_action := field_action.active
	if had_action:
		field_action.advance(delta)
		player_visual.queue_redraw()
	action_locked = field_action.active
	toast_time = maxf(0, toast_time - delta)
	toast_label.visible = toast_time > 0 and dialogue.is_empty() and not handoff_active and not field_action.active and not is_instance_valid(modal) and not is_instance_valid(planner)
	walking = false
	if handoff_active:
		_tick_handoff(delta)
	context_label.get_parent().visible = dialogue.is_empty() and not handoff_active and not field_action.active and not is_instance_valid(modal) and not is_instance_valid(planner)
	if not action_locked and not handoff_active and not GameState.transitioning and not is_instance_valid(planner) and not is_instance_valid(modal) and dialogue.is_empty() and get_window().has_focus():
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
	var camera_target := player_position - Vector2(0, 100)
	var cinematic_weight := minf(smoothstep(0.0, 0.6, handoff_time), 1.0 - smoothstep(2.25, 2.85, handoff_time)) if handoff_active else 0.0
	camera.zoom = Vector2.ONE * (1.5 + 0.55 * cinematic_weight)
	camera_target = camera_target.lerp((player_position + LIA_POSITION) * 0.5 - Vector2(0, 28), cinematic_weight)
	camera.position = camera_target.round()
	hud.visible = not handoff_active
	var nearby := nearest_interaction()
	cached_nearby = nearby
	if dialogue.is_empty() and not is_instance_valid(planner):
		context_label.text = "E  " + str(nearby.get("label", "")) if not nearby.is_empty() else "WASD / setas para andar   M mapa   J diário" if not moved else ""
	_sync_visuals()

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
	if field_action.active and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		field_action.cancel()
		action_locked = false
		player_visual.queue_redraw()
		_toast("Ação cancelada. Nenhum item foi gasto.")
		get_viewport().set_input_as_handled()
		return
	if action_locked or handoff_active or GameState.transitioning or not event is InputEventKey or not event.pressed or event.echo:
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
		if event.keycode == KEY_ESCAPE or (event.keycode == KEY_I and modal_kind == "inventory") or (event.keycode == KEY_M and modal_kind == "map") or (event.keycode == KEY_J and modal_kind == "journal"):
			_close_modal()
			get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_E:
			interact()
			get_viewport().set_input_as_handled()
		KEY_M:
			_open_map()
			get_viewport().set_input_as_handled()
		KEY_J:
			_open_journal()
			get_viewport().set_input_as_handled()
		KEY_I:
			_inventory()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			_pause()
			get_viewport().set_input_as_handled()

func _interaction_candidates() -> Array:
	var options: Array = [{"id": "lia", "position": LIA_POSITION, "label": "Conversar com Lia"}, {"id": "board", "position": BOARD_POSITION, "label": "Examinar painel da passagem"}, {"id": "nursery", "position": NURSERY_POSITION, "label": "Abrir armário do viveiro"}, {"id": "plant", "position": PLANT_POSITION, "label": ["Preparar terra", "Plantar ipê", "Regar muda"][mini(tutorial_plot, 2)] if task.stage == FirstTask.Stage.PLANT else "Examinar canteiro"}]
	if task.stage == FirstTask.Stage.INSPECT:
		if not task.inspected.has("bank"): options.append({"id": "bank", "position": Vector2(900, 570), "label": "Inspecionar cabeceira da ponte"})
		if not task.inspected.has("support"): options.append({"id": "support", "position": Vector2(780, 430), "label": "Inspecionar apoio antigo"})
	if task.stage == FirstTask.Stage.REPAIR:
		options.append({"id": "workshop", "position": Vector2(744, 390), "label": "Recuperar ferramentas na oficina"})
	for id in PACK_POSITIONS:
		if not task.collected.has(id):
			options.append({"id": id, "position": PACK_POSITIONS[id], "label": "Recolher materiais reaproveitáveis"})
	for prop in world.props:
		if prop.kind == "sign":
			options.append({"id": prop.id, "position": prop.position + Vector2(48, 8), "label": "Ler placa", "message": prop.text})
	return options

func _interaction_revision() -> int:
	return hash([task.stage, task.collected.size(), task.inspected.size(), tutorial_plot])

func nearest_interaction() -> Dictionary:
	var revision := _interaction_revision()
	if revision != interaction_revision:
		interaction_revision = revision
		interaction_options = _interaction_candidates()
	var nearest: Dictionary = {}
	var best := 76.0
	for option in interaction_options:
		var distance: float = player_position.distance_to(option.position)
		if distance < best:
			nearest = option
			best = distance
	return nearest

func interact() -> void:
	if field_action.active or handoff_active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var object := nearest_interaction()
	if object.is_empty():
		_toast("Aproxime-se da Lia, de um objeto ou de uma placa e pressione E.")
		return
	var id: String = object.id
	if id.begins_with("sign:"):
		_toast(object.message)
	elif id == "lia":
		if task.stage == FirstTask.Stage.COMPLETE:
			_begin_dialogue([CharacterArt.page("Vamos seguir para a clareira? Precisamos recuperar o solo e levar água até as mudas.", "lia", "happy")], _next_chapter)
		elif task.stage == FirstTask.Stage.MEET_LIA:
			_begin_dialogue([
				CharacterArt.page("Aqui é o Carlos, prefeito de VerdeVale, falando pelo rádio da Lia. O viveiro ficou isolado e os moradores precisam dessa passagem para cuidar das mudas.", "carlos", "worried"),
				CharacterArt.page("Eu sou a Lia. A passagem sobre o rio caiu. Um atalho pela mata custaria árvores... mas podemos reaproveitar materiais e encontrar outro caminho.", "lia", "worried"),
				CharacterArt.page("Tome uma mochila de coleta! Recolha os seis conjuntos de tábuas pela vila com E. Depois, examine os dois apoios da passagem e recupere as ferramentas na oficina.", "lia", "happy")
			], _receive_backpack)
		else:
			_begin_dialogue([CharacterArt.page(_lia_hint(), "lia", "thinking" if task.stage in [FirstTask.Stage.COLLECT, FirstTask.Stage.PLAN] else "happy")])
	elif FirstTask.PACKS.has(id):
		if not task.has_backpack:
			_toast("Converse com a Lia para receber uma mochila de coleta.")
		elif task.stage == FirstTask.Stage.COLLECT:
			_start_action("pickup", object.position, _collect_planks.bind(id))
	elif id in ["bank", "support"]:
		_start_action("inspect", object.position, _inspect_support.bind(id))
	elif id == "workshop":
		_start_action("repair", object.position, _repair_workshop)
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
		if task.stage != FirstTask.Stage.PLANT:
			_toast("Pegue o kit de mudas no viveiro primeiro." if not task.has_seed_kit else "O ipê já está plantado.")
		elif tutorial_plot == 0:
			_start_action("dig", PLANT_POSITION, _prepare_tutorial_plot)
		elif tutorial_plot == 1:
			_start_action("plant", PLANT_POSITION, _sow_tutorial_plot)
		else:
			_start_action("water", PLANT_POSITION, _finish_tutorial_plot)

func _prepare_tutorial_plot() -> void:
	tutorial_plot = 1
	_toast("Solo preparado. Use E novamente para plantar o ipê.")
	_update_hud()

func _sow_tutorial_plot() -> void:
	tutorial_plot = 2
	_toast("Muda plantada. Regue com E para firmar a terra nas raízes.")
	_update_hud()

func _finish_tutorial_plot() -> void:
	if not task.plant(): return
	_chime(880.0)
	world.planted = true
	_rebuild_props()
	world.queue_redraw()
	GameState.exploration_completed = true
	if persist_progress:
		GameState.save_game()
	_update_hud()
	_begin_dialogue([
		CharacterArt.page("Primeira tarefa concluída! Você reaproveitou materiais, reconectou o viveiro e não cortou nenhuma árvore.", "carlos", "happy"),
		CharacterArt.page("Uma nova muda é só o começo. Seu kit vai abrir outras possibilidades nas próximas aventuras de VerdeVale.", "lia", "happy")
	], _finish)

func _start_action(kind: String, point: Vector2, callback: Callable) -> void:
	if field_action.active: return
	field_action.actor = player_position
	field_action.start(kind, point, callback)
	action_locked = true
	facing = Vector2.RIGHT
	player_visual.queue_redraw()

func _collect_planks(id: String) -> void:
	if task.collect_pack(id):
		_pickup_effect(player_position, "+2 tábuas", Color("fff0b0"))
		_chime(720)
		_toast(task.objective())
		_update_hud()

func _inspect_support(id: String) -> void:
	if task.inspect(id):
		_toast("Apoio inspecionado: o carrinho carregado exige resistência 3. " + task.objective())
		_update_hud()

func _repair_workshop() -> void:
	if task.repair_tools():
		_toast("Ferramentas recuperadas. 2 tábuas usadas. O projeto da passagem foi liberado.")
		_update_hud()

func _receive_backpack() -> void:
	if task.has_backpack or handoff_active:
		return
	handoff_active = true
	handoff_time = 0
	handoff_start = player_position
	# Aproximação curta; a entrega sempre acontece em uma posição caminhável.
	handoff_target = LIA_POSITION + (player_position - LIA_POSITION).normalized() * 38
	if not can_stand(handoff_target):
		handoff_target = player_position
	handoff_bag = Node2D.new()
	handoff_bag.z_index = 1900
	handoff_bag.scale = Vector2(0.62, 0.62)
	handoff_bag.draw.connect(func() -> void: CharacterArt.draw_backpack(handoff_bag, Vector2.ZERO))
	add_child(handoff_bag)
	toast_time = 0

func _tick_handoff(delta: float) -> void:
	handoff_time += delta
	var t := handoff_time
	if t < 0.55:
		player_position = handoff_start.lerp(handoff_target, smoothstep(0.0, 0.55, t))
		facing = (LIA_POSITION - player_position).normalized()
		walking = true
		walk_time += delta
	elif t < 1.45:
		# A bolsa sai da mão de Lia e percorre um arco até as mãos do jogador.
		var progress := smoothstep(0.55, 1.45, t)
		handoff_bag.position = (LIA_POSITION + Vector2(0, -23) + (player_position - LIA_POSITION).normalized() * 17).lerp(player_position + Vector2(0, -25), progress) + Vector2(0, -sin(progress * PI) * 15)
		handoff_bag.rotation = sin(progress * PI) * 0.18
	elif t < 2.25:
		facing = Vector2.UP
		var progress := smoothstep(1.45, 2.25, t)
		handoff_bag.position = player_position + Vector2(13 * sin(progress * PI), lerpf(-25, -18, progress) - 10 * sin(progress * PI))
		handoff_bag.scale = Vector2(0.62, 0.62).lerp(Vector2(0.45, 0.45), progress)
	else:
		if not task.has_backpack:
			task.meet_lia()
			handoff_bag.hide()
			_update_hud()
			_chime(620.0)
		if t >= 2.85:
			handoff_active = false
			facing = Vector2.DOWN
			handoff_bag.queue_free()
			_toast("Mochila equipada. Use I para abrir; E para recolher materiais.")
	if t < 0.55:
		handoff_bag.position = LIA_POSITION + Vector2(0, -23) + (player_position - LIA_POSITION).normalized() * 17
	lia_visual.queue_redraw()
	player_visual.queue_redraw()

func _lia_hint() -> String:
	match task.stage:
		FirstTask.Stage.COLLECT: return "Tem material perto da praça, ao sul da oficina e na trilha mais abaixo. A mochila guarda tudo que você recolher."
		FirstTask.Stage.INSPECT: return "Inspecione a cabeceira junto ao painel e o apoio antigo ao norte da praça. O mapa mostra os dois pontos."
		FirstTask.Stage.REPAIR: return "Na oficina, recupere as ferramentas usando duas tábuas. Depois projetaremos a passagem."
		FirstTask.Stage.PLAN: return "Use o painel perto do rio. Clique nos trechos e teste o carrinho. Compare resistência e custo: uma passagem barata pode ceder com o carrinho carregado."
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
		_toast("Passagem construída! 9 tábuas usadas, nenhuma árvore cortada. Atravesse até o viveiro.")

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
	if persist_progress:
		GameState.village_progress = {"task": task.snapshot(), "plot": tutorial_plot}
		GameState.save_game()
	objective_label.text = task.objective()
	if task.stage == FirstTask.Stage.PLANT:
		objective_label.text = ["Prepare a terra no canteiro do viveiro.", "Plante o ipê no solo preparado.", "Regue a muda para concluir o plantio."][mini(tutorial_plot, 2)]
	backpack_button.visible = task.has_backpack
	inventory_label.text = "Tábuas: %d" % task.planks if task.has_backpack else ""
	inventory_label.visible = task.has_backpack

func _toast(text: String) -> void:
	toast_label.text = text
	toast_time = 6.0
	toast_label.show()

func _inventory() -> void:
	if field_action.active or handoff_active:
		return
	if not task.has_backpack:
		_toast("Converse com a Lia para receber a mochila.")
		return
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
	if field_action.active or handoff_active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	_show_modal("Uma pausa na trilha", "Ande com WASD ou setas. Use E perto de pessoas e objetos. Sua mochila está em I. Você pode experimentar projetos sem gastar materiais até construir.", [["Continuar", _close_modal], ["Recomeçar exploração", _restart], ["Voltar ao menu", _menu]], "pause")

func _finish() -> void:
	_show_modal("Um caminho sem cortes", "Tarefa 1 concluída!\n\n6 conjuntos de madeira recuperados\nPassagem testada e construída\n0 árvores cortadas\n1 ipê plantado\n\nLia vai levar você à Clareira das Águas. A próxima missão é recuperar o solo e irrigar quatro canteiros.", [["Seguir para a clareira", _next_chapter], ["Continuar explorando", _close_modal], ["Voltar ao menu", _menu]], "complete")

func _next_chapter() -> void:
	GameState.enter_chapter(2)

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
	GameState.village_progress = {}
	if persist_progress: GameState.save_game()
	get_tree().reload_current_scene()

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _draw_actors() -> void:
	for id in PACK_POSITIONS:
		if not task.collected.has(id):
			var pack: Vector2 = PACK_POSITIONS[id]
			WorldProps.draw_planks(actors, pack)
			if task.stage == FirstTask.Stage.COLLECT:
				_marker(pack, "Tábuas")
	if task.stage == FirstTask.Stage.MEET_LIA:
		_marker(LIA_POSITION + Vector2(0, -33), "Lia")
	elif task.stage == FirstTask.Stage.INSPECT:
		if not task.inspected.has("bank"): _marker(Vector2(900, 570), "Inspecionar")
		if not task.inspected.has("support"): _marker(Vector2(780, 430), "Inspecionar")
	elif task.stage == FirstTask.Stage.REPAIR:
		_marker(Vector2(744, 390), "Oficina")
	elif task.stage == FirstTask.Stage.PLAN:
		_marker(BOARD_POSITION + Vector2(0, -28), "Planejar")
	elif task.stage == FirstTask.Stage.REACH_NURSERY:
		_marker(NURSERY_POSITION + Vector2(0, -28), "Equipamento")
	elif task.stage == FirstTask.Stage.PLANT:
		_marker(PLANT_POSITION + Vector2(0, -16), ["Preparar", "Plantar", "Regar"][mini(tutorial_plot, 2)])
	var nearby := cached_nearby
	if not handoff_active and not nearby.is_empty() and dialogue.is_empty() and not is_instance_valid(planner) and not is_instance_valid(modal):
		actors.draw_style_box(EcoTheme.panel(Color("f4eed2"), 4), Rect2(player_position + Vector2(-25, -67), Vector2(50, 24)))
		actors.draw_string(EcoTheme.FONT, player_position + Vector2(-20, -50), "E", HORIZONTAL_ALIGNMENT_CENTER, 40, 16, EcoTheme.INK)

func _marker(point: Vector2, text: String) -> void:
	if handoff_active or field_action.active:
		return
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

func _build_visuals() -> void:
	prop_layer = Node2D.new()
	add_child(prop_layer)
	_rebuild_props()
	player_visual = Node2D.new()
	player_visual.draw.connect(_draw_player_visual)
	add_child(player_visual)
	lia_visual = Node2D.new()
	lia_visual.position = LIA_POSITION
	lia_visual.z_index = int(LIA_POSITION.y)
	lia_visual.draw.connect(_draw_lia_visual)
	add_child(lia_visual)

func _rebuild_props() -> void:
	if not is_instance_valid(prop_layer):
		return
	for child in prop_layer.get_children():
		child.queue_free()
	for prop in world.depth_props():
		var item := Node2D.new()
		item.z_index = int(prop.sort_y)
		item.draw.connect(world.draw_prop.bind(item, prop))
		prop_layer.add_child(item)

func _sync_visuals() -> void:
	if not is_instance_valid(player_visual):
		return
	player_visual.position = player_position.round()
	player_visual.z_index = int(player_position.y)
	var frame := -1 if not walking else int(walk_time * 8) % 4
	if frame != last_player_frame or facing != last_player_facing or task.has_backpack != last_equipped:
		player_visual.queue_redraw()
		visual_redraws += 1
		last_player_frame = frame
		last_player_facing = facing
		last_equipped = task.has_backpack
	var direction := Vector2.DOWN
	var difference := player_position - LIA_POSITION
	if difference.length() < 160:
		direction = Vector2(signf(difference.x), 0) if absf(difference.x) > absf(difference.y) else Vector2(0, signf(difference.y))
	if direction != last_lia_facing:
		last_lia_facing = direction
		lia_visual.queue_redraw()
	var signature := hash([task.stage, task.collected.size(), cached_nearby.get("id", ""), dialogue.is_empty(), is_instance_valid(modal), is_instance_valid(planner), player_position if not cached_nearby.is_empty() else Vector2.ZERO, handoff_active, field_action.active, tutorial_plot, task.inspected.size()])
	if signature != marker_signature:
		marker_signature = signature
		actors.queue_redraw()

func _draw_player_visual() -> void:
	if field_action.active:
		field_action.draw(player_visual, task.has_backpack)
		return
	CharacterArt.draw_player(player_visual, Vector2.ZERO, facing, -1 if not walking else int(walk_time * 8) % 4, task.has_backpack)
	if handoff_active and handoff_time > 1.0 and handoff_time < 2.25:
		player_visual.draw_line(Vector2(-8, -22), Vector2(-12, -30), Color("d5a06c"), 3)
		player_visual.draw_line(Vector2(8, -22), Vector2(12, -30), Color("d5a06c"), 3)

func _draw_lia_visual() -> void:
	CharacterArt.draw_lia(lia_visual, Vector2.ZERO, last_lia_facing)
	if handoff_active and handoff_time < 1.45:
		var toward := (player_position - LIA_POSITION).normalized()
		lia_visual.draw_line(Vector2(0, -23), Vector2(0, -23) + toward * 19, Color("cda16e"), 4)

func _pickup_effect(point: Vector2, text: String, color: Color) -> void:
	var effect := Node2D.new()
	effect.position = point + Vector2(0, -44)
	effect.z_index = 2000
	effect.draw.connect(func() -> void:
		effect.draw_string(EcoTheme.DISPLAY, Vector2(-110, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, color))
	add_child(effect)
	var tween := effect.create_tween().set_parallel(true)
	tween.tween_property(effect, "position:y", effect.position.y - 28, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(effect, "modulate:a", 0.0, 0.35).set_delay(0.5)
	tween.chain().tween_callback(effect.queue_free)

func _journal_text() -> String:
	return "Objetivo atual
" + objective_label.text + "

Materiais: %d/6 conjuntos
Apoios inspecionados: %d/2
Ferramentas: %s
Resistência necessária da passagem: 3

M abre o mapa. Esc cancela uma ação antes de gastar itens." % [task.collected.size(), task.inspected.size(), "recuperadas" if task.repaired_tools else "precisam de reparo"]

func _open_journal() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty(): return
	_show_modal("Diário de campo", _journal_text(), [["Voltar ao jogo", _close_modal]], "journal")

func _open_map() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty(): return
	_show_modal("Mapa da região", "Você é o ponto amarelo. Lia e os objetos disponíveis aparecem em verde.", [["Voltar ao jogo", _close_modal]], "map")
	var drawing := Control.new()
	EcoTheme.place(drawing, Rect2(350, 235, 580, 260))
	modal.add_child(drawing)
	drawing.draw.connect(func() -> void:
		drawing.draw_rect(Rect2(0, 0, 580, 260), Color("577956"))
		var scale_map := Vector2(560, 240) / world.bounds().size
		var water_rects := [RestorationWorld.POND, RestorationWorld.WETLAND] if world is RestorationWorld else [VillageWorld.RIVER]
		for water_rect in water_rects:
			drawing.draw_rect(Rect2(Vector2(10, 10) + water_rect.position * scale_map, water_rect.size * scale_map), Color("79b7c6"))
		for candidate in _interaction_candidates():
			var point: Vector2 = Vector2(10, 10) + candidate.position * scale_map
			drawing.draw_circle(point, 4, Color("b9d59b"))
			if _map_name(candidate.id) != "Material":
				drawing.draw_string(EcoTheme.FONT, point + Vector2(6, 1), _map_name(candidate.id), HORIZONTAL_ALIGNMENT_LEFT, 100, 11, Color("edf0d6"))
		drawing.draw_circle(Vector2(10, 10) + player_position * scale_map, 6, Color("f2cf70")))

func _map_name(id: String) -> String:
	if id.begins_with("garden:"): return "Canteiro " + str(int(id.get_slice(":", 1)) + 1)
	return {"lia": "Lia", "cistern": "Cisterna", "spring": "Água", "workshop": "Oficina", "bank": "Inspeção", "support": "Inspeção", "return": "Saída", "nursery": "Viveiro", "plant": "Canteiro", "board": "Projeto"}.get(id, "Material")
