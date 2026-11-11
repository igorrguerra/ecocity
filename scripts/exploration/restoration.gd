extends "res://scripts/exploration/exploration.gd"
## Segunda missão: exploração, rede de irrigação e recuperação visível do terreno.
const DEBRIS_POSITIONS := {"lata": Vector2(710, 650), "bobina": Vector2(1020, 510), "tubos": Vector2(650, 850), "deposito": Vector2(1760, 440), "encosta": Vector2(1940, 1080), "trilha": Vector2(1540, 1330)}
var recovery := RestorationTask.new()

func _create_world() -> VillageWorld:
	return RestorationWorld.new()

func _ready() -> void:
	if persist_progress:
		recovery.restore(GameState.restoration_progress)
		if recovery.stage != RestorationTask.Stage.COMPLETE: GameState.restoration_completed = false
	task.has_backpack = true
	task.has_seed_kit = true
	task.collected.assign(FirstTask.PACKS)
	task.stage = FirstTask.Stage.COMPLETE
	player_position = Vector2(440, 560)
	super._ready()
	(world as RestorationWorld).irrigated = recovery.stage >= RestorationTask.Stage.PLANT
	(world as RestorationWorld).recovered.assign(recovery.planted)
	(world as RestorationWorld).prepared_beds.assign(recovery.prepared)
	(world as RestorationWorld).sown_beds.assign(recovery.sown)
	(world as RestorationWorld).update_cistern(recovery.cistern_repaired)
	_rebuild_props()
	world.queue_redraw()
	# A mochila e o kit são os equipamentos conquistados no tutorial.
	for child in hud.get_children():
		if child is Label and child.text == "Vila do Ipê":
			child.text = "Clareira das Águas"
	_toast("Fase 2 — Água para a clareira. Lia está na entrada.")

func _interaction_candidates() -> Array:
	var cistern_label := "Consertar filtro" if recovery.stage == RestorationTask.Stage.REPAIR else "Encher regador" if recovery.stage > RestorationTask.Stage.DESIGN else "Projetar irrigação"
	var options: Array = [{"id": "spring", "position": RestorationWorld.WATER_POINT, "label": "Encher regador na margem"}, {"id": "lia", "position": LIA_POSITION, "label": "Conversar com Lia"}, {"id": "cistern", "position": RestorationWorld.CISTERN + Vector2(0, 52), "label": cistern_label}, {"id": "return", "position": Vector2(440, 690), "label": "Voltar à vila"}]
	for id in DEBRIS_POSITIONS:
		if not recovery.cleared.has(id):
			options.append({"id": id, "position": DEBRIS_POSITIONS[id], "label": "Separar resíduos e reaproveitar mangueira"})
	for i in range(RestorationWorld.GARDENS.size()):
		if not recovery.planted.has(i):
			options.append({"id": "garden:%d" % i, "position": RestorationWorld.GARDENS[i] + Vector2(0, 54), "label": _garden_label(i)})
	return options

func _interaction_revision() -> int:
	return hash([recovery.stage, recovery.cleared.size(), recovery.planted.size(), recovery.prepared.size(), recovery.sown.size(), recovery.water])

func interact() -> void:
	if field_action.active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var object := nearest_interaction()
	if object.is_empty():
		return
	var id: String = object.id
	if id == "lia":
		if recovery.stage == RestorationTask.Stage.BRIEFING:
			_begin_dialogue([
				CharacterArt.page("Esta clareira foi usada como depósito. O solo está seco e as mudas não sobrevivem sem água. Vamos trazer a mata de volta.", "lia", "worried"),
				CharacterArt.page("Explore a clareira e separe os seis montes de resíduos. Há mangueira reaproveitável neles. Depois, use a cisterna: conserte o filtro da cisterna e planeje a rede para quatro canteiros. Terrenos pedregosos custam mais, e a pressão limita o comprimento dos ramais.", "lia", "thinking")
			], _start_cleanup)
		elif recovery.finish():
			GameState.restoration_completed = true
			if persist_progress:
				GameState.save_game()
			_update_hud()
			_begin_dialogue([
				CharacterArt.page("Quatro canteiros irrigados e nenhuma raiz cortada. A clareira agora pode se recuperar sem depender de água trazida da vila.", "lia", "happy"),
				CharacterArt.page("É disso que VerdeVale precisa: aproveitar o que já temos e cuidar do que ainda está vivo. Obrigado, vocês dois!", "carlos", "happy")
			], _finish)
		else:
			_begin_dialogue([CharacterArt.page(recovery.objective(), "lia", "thinking" if recovery.stage != RestorationTask.Stage.COMPLETE else "happy")])
	elif RestorationTask.DEBRIS.has(id):
		if recovery.stage == RestorationTask.Stage.CLEAN:
			_start_action("pickup", object.position, _collect_debris.bind(id))
		else: _toast(recovery.objective())
	elif id == "cistern":
		if recovery.stage == RestorationTask.Stage.REPAIR:
			_start_action("repair", RestorationWorld.CISTERN + Vector2(0, 10), _repair_cistern)
		elif recovery.stage == RestorationTask.Stage.DESIGN:
			var irrigation := IrrigationPlanner.new()
			irrigation.recovery = recovery
			planner = irrigation
			planner.constructed.connect(_install_irrigation)
			planner.cancelled.connect(_close_planner)
			hud.add_child(planner)
		elif recovery.cistern_repaired and recovery.water < 2:
			_start_action("water", object.position, _refill_can)
		else: _toast(recovery.objective())
	elif id.begins_with("garden:"):
		var index := int(id.get_slice(":", 1))
		if recovery.stage != RestorationTask.Stage.PLANT:
			_toast("Instale a rede de irrigação antes de trabalhar o solo.")
		elif not recovery.prepared.has(index):
			_start_action("dig", RestorationWorld.GARDENS[index], _prepare_bed.bind(index))
		elif not recovery.sown.has(index):
			_choose_seed(index)
		elif recovery.water <= 0:
			_toast("Regador vazio. Reabasteça na torneira da cisterna.")
		else:
			_start_action("water", RestorationWorld.GARDENS[index], _water_bed.bind(index))
	elif id == "spring":
		if recovery.water == 2:
			_toast("O regador já está cheio.")
			return
		_start_action("water", object.position, _refill_can)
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
		_toast("Água nos quatro canteiros! Use seu kit de mudas para recuperar cada um.")

func _process(delta: float) -> void:
	super._process(delta)
	var signature := _interaction_revision()
	if not actors.has_meta("recovery") or actors.get_meta("recovery") != signature:
		actors.set_meta("recovery", signature)
		actors.queue_redraw()

func _collect_debris(id: String) -> void:
	if recovery.collect(id):
		_pickup_effect(player_position, "+%d mangueira" % RestorationTask.DEBRIS[id], Color("c9edf0"))
		_toast(recovery.objective())
		_update_hud()

func _repair_cistern() -> void:
	if recovery.repair_cistern():
		(world as RestorationWorld).update_cistern(true)
		_rebuild_props()
		_update_hud()
		_toast("Filtro reparado. A cisterna fornece pressão para até 12 passos por ramal.")

func _refill_can() -> void:
	recovery.refill()
	_update_hud()
	_toast("Regador cheio: duas regas disponíveis.")

func _prepare_bed(index: int) -> void:
	if recovery.prepare(index):
		_sync_beds()
		_toast("Solo preparado. " + RestorationTask.SOILS[index] + ". Use E para escolher a espécie.")

func _choose_seed(index: int) -> void:
	var actions: Array = []
	for species in RestorationTask.SPECIES:
		actions.append([species, _select_seed.bind(index, species)])
	actions.append(["Voltar", _close_modal])
	_show_modal("Escolha da muda", "Canteiro %d: %s.\n\nIpê-amarelo: sol e solo seco.\nIngá: umidade e margem de água.\nEmbaúba: coloniza áreas degradadas.\nAroeira: resiste a terreno pedregoso." % [index + 1, RestorationTask.SOILS[index]], actions, "seeds")
	var column: VBoxContainer = modal.get_child(1).get_child(0)
	column.add_theme_constant_override("separation", 7)
	for child in column.get_children():
		if child is Button:
			child.custom_minimum_size.y = 34
			for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
				child.add_theme_color_override(state, Color("f4f1d8"))
			for state in ["normal", "hover", "pressed"]:
				var style := EcoTheme.frame(Color("354f60"))
				style.content_margin_top = 5
				style.content_margin_bottom = 5
				child.add_theme_stylebox_override(state, style)

func _select_seed(index: int, species: String) -> void:
	if species != RestorationTask.SPECIES[index]:
		var column: VBoxContainer = modal.get_child(1).get_child(0)
		var description: Label = column.get_child(1)
		description.text = "Escolha incompatível. Este canteiro é: " + RestorationTask.SOILS[index] + ".\nIpê: seco. Ingá: úmido. Embaúba: degradado. Aroeira: pedregoso."
		return
	_close_modal()
	_start_action("plant", RestorationWorld.GARDENS[index], _sow_bed.bind(index, species))

func _sow_bed(index: int, species: String) -> void:
	if recovery.sow(index, species):
		_sync_beds()
		_toast("Muda plantada. Use E para regar e firmar o solo.")

func _water_bed(index: int) -> void:
	if recovery.plant(index):
		_sync_beds()
		_pickup_effect(player_position, "Canteiro recuperado", Color("d7ecae"))
		_toast(recovery.objective())

func _sync_beds() -> void:
	(world as RestorationWorld).prepared_beds.assign(recovery.prepared)
	(world as RestorationWorld).sown_beds.assign(recovery.sown)
	(world as RestorationWorld).recovered.assign(recovery.planted)
	world.queue_redraw()
	_update_hud()

func _update_hud() -> void:
	task.planks = recovery.hose
	if persist_progress:
		GameState.restoration_progress = recovery.snapshot()
		GameState.save_game()
	objective_label.text = recovery.objective()
	backpack_button.visible = true
	inventory_label.visible = true
	inventory_label.text = "Mangueira: %d   Regador: %d/2" % [recovery.hose, recovery.water]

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
	elif recovery.stage in [RestorationTask.Stage.REPAIR, RestorationTask.Stage.DESIGN]:
		_marker(RestorationWorld.CISTERN + Vector2(0, -38), "Reparar" if recovery.stage == RestorationTask.Stage.REPAIR else "Irrigar")
	elif recovery.stage == RestorationTask.Stage.PLANT:
		if recovery.water == 0:
			_marker(RestorationWorld.CISTERN, "Reabastecer")
			_marker(RestorationWorld.WATER_POINT, "Água")
		for i in range(RestorationWorld.GARDENS.size()):
			if not recovery.planted.has(i):
				_marker(RestorationWorld.GARDENS[i], _garden_label(i))

func _inventory() -> void:
	if field_action.active:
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
	_show_modal("A clareira voltou a respirar", "Fase 2 concluída!\n\n6 depósitos de resíduos separados\n4 canteiros preparados, plantados e regados\nNenhuma raiz cortada\n\nEquipamento conquistado: kit de irrigação. A clareira permanece aberta para explorar.", [["Explorar a clareira", _close_modal], ["Voltar à vila", _return_to_village], ["Menu", _menu]], "complete")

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

func _journal_text() -> String:
	return recovery.objective() + "\n\nResíduos: %d/6\nCanteiros preparados: %d/4\nMudas plantadas: %d/4\nCanteiros regados: %d/4\nRegador: %d/2\n\nIpê: sol e solo seco. Ingá: umidade. Embaúba: área degradada. Aroeira: pedras.\nRede: até 12 passos até cada destino; pedras custam 2 trechos. Reabasteça na cisterna." % [recovery.cleared.size(), recovery.prepared.size(), recovery.sown.size(), recovery.planted.size(), recovery.water]

func _garden_label(index: int) -> String:
	if not recovery.prepared.has(index): return "Preparar canteiro %d" % (index + 1)
	if not recovery.sown.has(index): return "Escolher muda %d" % (index + 1)
	return "Regar canteiro %d" % (index + 1)
