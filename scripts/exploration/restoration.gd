extends "res://scripts/exploration/exploration.gd"
## Segunda missão: exploração, rede de irrigação e recuperação visível do terreno.
const DEBRIS_POSITIONS := {"lata": Vector2(710, 650), "bobina": Vector2(1020, 510), "tubos": Vector2(650, 850)}
var recovery := RestorationTask.new()
var planting_time := 0.0
var planting_index := -1

func _create_world() -> VillageWorld:
	return RestorationWorld.new()

func _ready() -> void:
	if persist_progress:
		recovery.restore(GameState.restoration_progress)
	task.has_backpack = true
	task.has_seed_kit = true
	task.collected.assign(FirstTask.PACKS)
	task.stage = FirstTask.Stage.COMPLETE
	player_position = Vector2(440, 560)
	super._ready()
	(world as RestorationWorld).irrigated = recovery.stage >= RestorationTask.Stage.PLANT
	(world as RestorationWorld).recovered.assign(recovery.planted)
	world.queue_redraw()
	# A mochila e o kit são os equipamentos conquistados no tutorial.
	for child in hud.get_children():
		if child is Label and child.text == "Vila do Ipê":
			child.text = "Clareira das Águas"
	_toast("Fase 2 — Água para a clareira. Lia está na entrada.")

func _interaction_candidates() -> Array:
	var options: Array = [{"id": "lia", "position": LIA_POSITION, "label": "Conversar com Lia"}, {"id": "cistern", "position": RestorationWorld.CISTERN + Vector2(0, 35), "label": "Projetar irrigação"}, {"id": "return", "position": Vector2(440, 690), "label": "Voltar à vila"}]
	for id in DEBRIS_POSITIONS:
		if not recovery.cleared.has(id):
			options.append({"id": id, "position": DEBRIS_POSITIONS[id], "label": "Separar resíduos e reaproveitar mangueira"})
	for i in range(3):
		if not recovery.planted.has(i):
			options.append({"id": "garden:%d" % i, "position": RestorationWorld.GARDENS[i] + Vector2(0, 54), "label": "Recuperar canteiro %d" % (i + 1)})
	return options

func _interaction_revision() -> int:
	return int(recovery.stage) * 100 + recovery.cleared.size() * 10 + recovery.planted.size()

func interact() -> void:
	if planting_index >= 0 or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var object := nearest_interaction()
	if object.is_empty():
		return
	var id: String = object.id
	if id == "lia":
		if recovery.stage == RestorationTask.Stage.BRIEFING:
			_begin_dialogue([
				CharacterArt.page("Esta clareira foi usada como depósito. O solo está seco e as mudas não sobrevivem sem água. Vamos trazer a mata de volta.", "lia", "worried"),
				CharacterArt.page("Separe os três montes de resíduos. Há mangueira reaproveitável neles. Depois, use a cisterna: uma única rede deve levar água aos três canteiros sem atravessar as raízes.", "lia", "thinking")
			], _start_cleanup)
		elif recovery.finish():
			GameState.restoration_completed = true
			if persist_progress:
				GameState.save_game()
			_update_hud()
			_begin_dialogue([
				CharacterArt.page("Três canteiros irrigados e nenhuma raiz cortada. A clareira agora pode se recuperar sem depender de água trazida da vila.", "lia", "happy"),
				CharacterArt.page("É disso que VerdeVale precisa: aproveitar o que já temos e cuidar do que ainda está vivo. Obrigado, vocês dois!", "carlos", "happy")
			], _finish)
		else:
			_begin_dialogue([CharacterArt.page(recovery.objective(), "lia", "thinking" if recovery.stage != RestorationTask.Stage.COMPLETE else "happy")])
	elif RestorationTask.DEBRIS.has(id):
		if recovery.collect(id):
			_pickup_effect(player_position, "+%d mangueira" % RestorationTask.DEBRIS[id], Color("c9edf0"))
			_chime(700)
			_toast("Resíduos separados. +%d trechos de mangueira." % RestorationTask.DEBRIS[id])
			_update_hud()
		else:
			_toast("Converse com Lia antes de começar a limpeza.")
	elif id == "cistern":
		if recovery.stage == RestorationTask.Stage.DESIGN:
			var irrigation := IrrigationPlanner.new()
			irrigation.recovery = recovery
			planner = irrigation
			planner.constructed.connect(_install_irrigation)
			planner.cancelled.connect(_close_planner)
			hud.add_child(planner)
		else:
			_toast("A rede já está instalada." if recovery.stage > RestorationTask.Stage.DESIGN else "Recolha os três montes de resíduos para recuperar a mangueira.")
	elif id.begins_with("garden:"):
		var index := int(id.get_slice(":", 1))
		if recovery.stage == RestorationTask.Stage.PLANT:
			planting_index = index
			planting_time = 0
			_toast("Preparando o solo e plantando...")
		else:
			_toast("O solo precisa de água. Instale a irrigação antes de plantar.")
	elif id == "return":
		GameState.enter_chapter(1, true)

func _start_cleanup() -> void:
	recovery.begin()
	_update_hud()

func _install_irrigation(cells: Array) -> void:
	if recovery.install(cells):
		(world as RestorationWorld).irrigated = true
		world.queue_redraw()
		_close_planner()
		_update_hud()
		_chime(820)
		_toast("Água nos três canteiros! Use seu kit de mudas para recuperar cada um.")

func _process(delta: float) -> void:
	action_locked = planting_index >= 0
	if planting_index >= 0:
		planting_time += delta
		# O personagem se abaixa; entrada fica bloqueada durante o plantio.
		player_visual.scale.y = 0.80 + 0.20 * absf(cos(planting_time * PI * 2))
		if planting_time >= 1.2:
			if recovery.plant(planting_index):
				(world as RestorationWorld).recovered.assign(recovery.planted)
				world.queue_redraw()
				_pickup_effect(player_position, "Canteiro recuperado", Color("e2f3ad"))
				_chime(880)
				_update_hud()
				_toast("Canteiro recuperado! " + recovery.objective())
			planting_index = -1
			player_visual.scale = Vector2.ONE
		super._process(delta)
		action_locked = planting_index >= 0
	else:
		super._process(delta)
	var signature := _interaction_revision()
	if not actors.has_meta("recovery") or actors.get_meta("recovery") != signature:
		actors.set_meta("recovery", signature)
		actors.queue_redraw()

func _input(event: InputEvent) -> void:
	if planting_index >= 0:
		return
	super._input(event)

func _update_hud() -> void:
	task.planks = recovery.hose
	if persist_progress:
		GameState.restoration_progress = recovery.snapshot()
		GameState.save_game()
	objective_label.text = recovery.objective()
	backpack_button.visible = true
	inventory_label.visible = true
	inventory_label.text = "Mangueira: %d trecho%s" % [recovery.hose, "" if recovery.hose == 1 else "s"]

func _draw_actors() -> void:
	for id in DEBRIS_POSITIONS:
		if recovery.cleared.has(id):
			continue
		var point: Vector2 = DEBRIS_POSITIONS[id]
		actors.draw_rect(Rect2(point - Vector2(28, 12), Vector2(56, 22)), Color("6a6550"))
		for i in range(4):
			actors.draw_rect(Rect2(point + Vector2(i * 11 - 23, -16 + (i % 2) * 6), Vector2(10, 14)), Color("b4b7a0") if i % 2 else Color("8a6747"))
		actors.draw_arc(point + Vector2(12, -4), 12, 0, TAU, 12, Color("405b61"), 4)
		if recovery.stage == RestorationTask.Stage.CLEAN:
			_marker(point, "Reaproveitar")
	if recovery.stage in [RestorationTask.Stage.BRIEFING, RestorationTask.Stage.REPORT]:
		_marker(LIA_POSITION + Vector2(0, -33), "Lia")
	elif recovery.stage == RestorationTask.Stage.DESIGN:
		_marker(RestorationWorld.CISTERN + Vector2(0, -38), "Irrigar")
	elif recovery.stage == RestorationTask.Stage.PLANT:
		for i in range(3):
			if not recovery.planted.has(i):
				_marker(RestorationWorld.GARDENS[i], "Plantar")

func _inventory() -> void:
	if planting_index >= 0:
		return
	super._inventory()
	if is_instance_valid(modal):
		_replace_material_label(modal)
		if recovery.stage == RestorationTask.Stage.COMPLETE:
			var column: VBoxContainer = modal.get_child(1).get_child(0)
			var reward := EcoTheme.label("Kit de irrigação conquistado", 18)
			column.add_child(reward)
			column.move_child(reward, 1)

func _replace_material_label(node: Node) -> void:
	if node is Label:
		if node.text == "Tábuas": node.text = "Mangueira"
		elif node.text.ends_with("disponíveis"): node.text = "%d trecho%s" % [recovery.hose, "" if recovery.hose == 1 else "s"]
		elif node.text == "Madeira para a passagem.": node.text = "Leva água até os canteiros."
	for child in node.get_children():
		_replace_material_label(child)

func _finish() -> void:
	_show_modal("A clareira voltou a respirar", "Fase 2 concluída!\n\n3 montes de resíduos separados\n3 canteiros com água e mudas\nNenhuma raiz cortada\n\nEquipamento conquistado: kit de irrigação. A clareira permanece aberta para explorar.", [["Explorar a clareira", _close_modal], ["Voltar à vila", _return_to_village], ["Menu", _menu]], "complete")

func _return_to_village() -> void:
	GameState.enter_chapter(1, true)

func _restart() -> void:
	GameState.restoration_progress = {}
	if persist_progress:
		GameState.save_game()
	get_tree().reload_current_scene()

func _draw_item_icon(canvas: Control, kind: int, available: bool) -> void:
	if kind != 1:
		super._draw_item_icon(canvas, kind, available)
		return
	var center := Vector2(canvas.size.x / 2, 36)
	var color := Color("3e7180") if available else Color("909c91")
	canvas.draw_arc(center, 24, 0, TAU, 24, color, 5)
	canvas.draw_arc(center, 15, 0, TAU, 24, color, 4)
	canvas.draw_line(center + Vector2(24, 0), center + Vector2(31, 20), color, 5)
