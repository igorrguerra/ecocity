extends SceneTree
var failures := 0
func _init() -> void: call_deferred("run")
func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	scene.task.meet_lia()
	scene.player_position = scene.PACK_POSITIONS.praca
	scene.interact()
	check(scene.field_action.active and scene.task.planks == 0, "coleta começa com animação, sem crédito imediato")
	scene.interact()
	scene.field_action.advance(0.4)
	check(scene.task.planks == 0, "interação repetida não antecipa a coleta")
	var cancel := InputEventKey.new()
	cancel.keycode = KEY_ESCAPE
	cancel.pressed = true
	scene._input(cancel)
	check(not scene.field_action.active and scene.task.planks == 0 and not scene.task.collected.has("praca"), "Esc cancela preservando o objeto no chão")
	scene.interact()
	scene.field_action.advance(2)
	scene.field_action.advance(2)
	check(scene.task.planks == 2 and scene.task.collected.size() == 1, "conclusão da coleta concede itens uma única vez")
	var restored := FirstTask.new()
	restored.restore(scene.task.snapshot())
	check(restored.collected == scene.task.collected and restored.planks == 2, "checkpoint preserva madeira sem duplicação")
	# Animação desenhada: aproximação, agachar, pegar e levantar; crédito só no fim.
	var source: String = FileAccess.get_file_as_string("res://scripts/exploration/field_action.gd")
	check(not source.contains("draw_pose") and not source.contains("e1ac79"), "ação não inclina o sprite parado nem desenha a 'mão' extra")
	var pack_id := ""
	var stand := Vector2.ZERO
	for id in scene.PACK_POSITIONS:
		if scene.task.collected.has(id):
			continue
		for offset in [Vector2(-40, 0), Vector2(40, 0), Vector2(0, -40), Vector2(0, 40)]:
			if pack_id == "" and scene.can_stand(scene.PACK_POSITIONS[id] + offset):
				pack_id = id
				stand = scene.PACK_POSITIONS[id] + offset
	check(pack_id != "", "há tábuas com espaço para se aproximar")
	scene.player_position = stand
	var before_planks: int = scene.task.planks
	scene.interact()
	check(scene.field_action.active and scene.field_action.approaching(), "o jogador primeiro caminha até as tábuas")
	var frames := []
	var credited_early := false
	var visible_before_grab := true
	var lifted_without_grab := false
	var guard := 0
	while scene.field_action.active and guard < 200:
		guard += 1
		if not scene.field_action.approaching():
			var name: String = scene.field_action.frame()
			if frames.is_empty() or frames[-1] != name:
				frames.append(name)
			if scene.field_action.gesture_progress() < FieldAction.GRAB_AT and not scene.pack_visuals[pack_id].visible:
				visible_before_grab = false
			if scene.field_action.item_lifted() and scene.field_action.gesture_progress() < FieldAction.GRAB_AT:
				lifted_without_grab = true
		scene._process(0.05)
		if scene.field_action.active and scene.task.planks != before_planks:
			credited_early = true
	check(frames == ["pickup_0", "pickup_1", "pickup_2", "pickup_3"], "pegar do chão usa os 4 quadros de ação em ordem: " + str(frames))
	check(visible_before_grab and not lifted_without_grab, "as tábuas ficam no chão até as mãos as alcançarem")
	check(not credited_early and scene.task.planks == before_planks + 2, "o item só entra na mochila no fim do gesto")
	check(scene.player_position.distance_to(scene.PACK_POSITIONS[pack_id]) < 20, "a aproximação deixa as tábuas ao alcance das mãos")
	# Cancelar depois de erguer o item devolve-o ao chão.
	var next_id := ""
	for id in scene.PACK_POSITIONS:
		if next_id == "" and not scene.task.collected.has(id):
			next_id = id
	scene.player_position = scene.PACK_POSITIONS[next_id]
	var planks_now: int = scene.task.planks
	scene.interact()
	while scene.field_action.active and not scene.field_action.item_lifted():
		scene._process(0.05)
	check(scene.field_action.active and not scene.pack_visuals[next_id].visible, "item erguido sai do chão")
	scene._input(cancel)
	check(not scene.field_action.active and scene.task.planks == planks_now and not scene.task.collected.has(next_id) and scene.pack_visuals[next_id].visible, "Esc depois de erguer preserva o item no chão")
	# Velocidade normalizada e facing em 8 direções.
	var straight: Vector2 = scene.walk_velocity(Vector2(1, 0))
	var diagonal: Vector2 = scene.walk_velocity(Vector2(1, 1))
	check(is_equal_approx(straight.length(), diagonal.length()) and is_equal_approx(scene.walk_velocity(Vector2(-1, 1), true).length(), scene.walk_velocity(Vector2.UP, true).length()), "na diagonal a velocidade é a mesma (andar e correr)")
	# Caminhada diagonal em cena real (teclas simuladas): soltar uma tecla um quadro antes não
	# vira o personagem para reto, segurar a reta de verdade vira, e o desenho fica em pixel inteiro.
	scene.player_position = Vector2(420, 470)
	scene.lia_position = Vector2(350, 430)
	var integer_draw := true
	for i in range(40):
		scene.move_override = Vector2(1, -1)
		scene._process(1.0 / 60.0)
		integer_draw = integer_draw and scene.player_visual.position == scene.player_visual.position.round() and scene.camera.position == scene.camera.position.round() and scene.lia_visual.position == scene.lia_visual.position.round()
	check(scene.facing == Vector2(1, -1) and scene.player_visual.position.x > 420, "W+D anda e olha para cima-direita")
	check(integer_draw, "posição de desenho do jogador, da Lia e da câmera sempre inteira")
	var frames_seen := {}
	for i in range(40):
		scene.move_override = Vector2(1, -1)
		scene._process(1.0 / 60.0)
		frames_seen[scene.last_player_frame] = true
	check(frames_seen.size() == 4, "ciclo de 4 passos na diagonal sem reiniciar")
	scene.move_override = Vector2(1, 0)
	scene._process(1.0 / 60.0)
	scene.move_override = Vector2.ZERO
	scene._process(1.0 / 60.0)
	check(scene.facing == Vector2(1, -1), "soltar W um quadro antes de D mantém a diagonal ao parar")
	for i in range(12):
		scene.move_override = Vector2(1, 0)
		scene._process(1.0 / 60.0)
	check(scene.facing == Vector2.RIGHT, "segurar só D depois da tolerância vira para a direita")
	scene.move_override = Vector2.INF
	check(CharacterArt.facing8(Vector2(1, 1)) == Vector2(1, 1) and CharacterArt.cardinal(Vector2(1, 1)) in [Vector2.RIGHT, Vector2.DOWN], "diagonal preservada ao andar; ações derivam o eixo dominante")
	scene._open_map()
	check(scene.modal_kind == "map", "mapa disponível para exploração")
	scene._close_modal()
	scene._open_journal()
	check(scene.modal_kind == "journal", "diário registra objetivos")
	scene._close_modal()
	for art in VillageWorld.HOUSE_ART:
		check(art.get_image().get_pixel(0, 0).a == 0, "casa usa fundo transparente: " + art.resource_path)
	scene.queue_free()
	await process_frame
	print("AÇÕES DE CAMPO: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
