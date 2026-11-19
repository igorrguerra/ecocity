extends SceneTree
## Oficina comunitária: porta, câmera, colisões, reparo na bancada, cache e checkpoint.
var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var interior: WorkshopInterior = scene.interior
	var task: FirstTask = scene.task
	check(is_instance_valid(interior), "vila cria o interior da oficina na mesma cena")
	check(not Rect2(WorkshopInterior.ORIGIN, WorkshopInterior.SIZE).intersects(scene.world.bounds()), "interior fica fora dos limites do mapa da vila")
	task.stage = FirstTask.Stage.REPAIR
	scene._rebuild_props()
	await process_frame
	var toolbox := false
	for child in scene.prop_layer.get_children():
		toolbox = toolbox or child.z_index == 413
	check(not toolbox and scene.can_stand(Vector2(789, 413)), "caixa de ferramentas externa foi removida")
	task.stage = FirstTask.Stage.MEET_LIA
	scene._rebuild_props()
	check(scene.world.can_stand(scene.WORKSHOP_DOOR + Vector2(0, 6)), "frente do portão da oficina é caminhável")
	check(scene.world.can_stand(scene.WORKSHOP_EXIT), "ponto de saída da oficina é caminhável")
	check(near_reachable(flood(scene), scene.WORKSHOP_EXIT), "portão da oficina é alcançável pela vila")

	# Antes da etapa REPAIR: a porta já abre e a bancada só explica o que falta.
	scene.player_position = scene.WORKSHOP_DOOR + Vector2(0, 8)
	check(scene.nearest_interaction().get("label") == "Entrar na oficina", "portão oferece 'Entrar na oficina' desde o início")
	task.meet_lia()
	scene.enter_workshop(true)
	check(scene.inside_workshop and scene.player_position == interior.entry_point(), "entrar leva ao tapete de entrada")
	scene.player_position = interior.bench_point() + Vector2(0, 12)
	scene.interact()
	check(not scene.dialogue.is_empty() and not scene.field_action.active and task.planks == 0 and task.stage == FirstTask.Stage.COLLECT, "bancada antes do reparo explica o que falta sem gastar nada")
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	scene.exit_workshop(true)
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	task.inspect("bank")
	scene.enter_workshop(true)
	scene.player_position = interior.bench_point() + Vector2(0, 12)
	scene.interact()
	check(not scene.dialogue.is_empty() and task.planks == 12 and not task.repaired_tools, "na inspeção a bancada pede os apoios e não gasta tábuas")
	while not scene.dialogue.is_empty():
		scene._advance_dialogue()
	scene.exit_workshop(true)
	task.inspect("support")
	check(task.stage == FirstTask.Stage.REPAIR, "etapa de reparo liberada")
	check(task.objective().contains("Entre na oficina"), "objetivo da etapa aponta para a oficina")
	scene._update_hud()
	await process_frame
	check(scene._map_name("workshop_door") == "Ferramentas", "mapa marca a oficina na etapa de reparo")

	# Porta com fade curto; Lia não entra.
	var lia_before: Vector2 = scene.lia_position
	scene.player_position = scene.WORKSHOP_DOOR + Vector2(0, 8)
	scene.interact()
	check(scene.door_busy and not scene.inside_workshop, "porta começa com fade")
	scene._process(0.016)
	await create_timer(0.6).timeout
	check(scene.inside_workshop and not scene.door_busy, "fade termina dentro da oficina")
	check(scene.facing == Vector2.UP and scene.player_position == interior.entry_point(), "jogador entra olhando para o fundo")
	check(scene.lia_position == lia_before, "Lia fica do lado de fora")
	scene._process(0.016)
	check(scene.camera.position == interior.camera_center() and is_equal_approx(scene.camera.zoom.x, WorkshopInterior.ZOOM), "câmera fixa e centrada no cômodo")
	check(scene.camera.limit_right > int(WorkshopInterior.ORIGIN.x + WorkshopInterior.SIZE.x), "limites da câmera liberados dentro")
	check(scene.location_label.text == "Oficina comunitária", "HUD mostra o local")

	# Colisões dos móveis e paredes.
	check(interior.can_stand(interior.entry_point()), "entrada é caminhável")
	for blocked in [Vector2(176, 100), Vector2(358, 140), Vector2(340, 228), Vector2(70, 188), Vector2(300, 92), Vector2(30, 248), Vector2(200, 60), Vector2(8, 180), Vector2(392, 180), Vector2(120, 272)]:
		check(not scene.can_stand(interior.room_point(blocked)), "colisão no cômodo: " + str(blocked))
	scene.player_position = interior.entry_point()
	for i in 120:
		scene._move(Vector2(0, -2))
	var local_y: float = interior.to_room(scene.player_position).y
	check(local_y >= 131 and local_y < 140, "andar para cima para na frente da bancada")
	scene.player_position = interior.room_point(Vector2(60, 230))
	for i in 120:
		scene._move(Vector2(0, 3))
	check(interior.to_room(scene.player_position).y < 264 and scene.inside_workshop, "parede da frente fora da porta segura o jogador")

	# Mochila, diário, mapa e pausa funcionam dentro.
	for opener in ["_inventory", "_open_journal", "_open_map", "_pause"]:
		scene.call(opener)
		check(is_instance_valid(scene.modal), "abre dentro da oficina: " + opener)
		scene._close_modal()

	# Reparo: mesma ação 'repair', mesma regra de 2 tábuas; Esc cancela sem gastar.
	scene.player_position = interior.bench_point() + Vector2(0, 14)
	check(scene.nearest_interaction().get("label") == "Recuperar ferramentas (2 tábuas)", "bancada oferece o reparo com custo")
	scene.interact()
	check(scene.field_action.active and scene.field_action.kind == "repair" and task.planks == 12, "reparo usa a ação 'repair' e não gasta no início")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	scene._input(esc)
	check(not scene.field_action.active and task.planks == 12 and task.stage == FirstTask.Stage.REPAIR, "Esc cancela o reparo sem gastar tábuas")
	var draws_before: int = interior.state_draws
	scene.interact()
	for i in 30:
		scene._process(0.05)
	check(scene.field_action.active and scene.field_action.gesture_progress() > 0.0, "animação de reparo em andamento")
	for i in 40:
		scene._process(0.05)
	check(not scene.field_action.active, "gesto de reparo termina")
	check(task.planks == 10 and task.repaired_tools and task.stage == FirstTask.Stage.PLAN, "reparo dentro gasta 2 tábuas e avança para o projeto")
	check(interior.repaired and interior.sparkles.size() > 0, "ferramentas aparecem organizadas e brilhando")
	await process_frame
	check(interior.state_draws > draws_before, "estado das ferramentas é redesenhado após o reparo")
	scene.interact()
	check(task.planks == 10 and not scene.field_action.active, "bancada não repete o reparo")
	for i in 60:
		scene._process(0.016)
		await process_frame
	check(interior.backdrop_draws == 1, "cenário do interior desenhado uma única vez (cache)")

	# Saída andando pela porta.
	scene.toast_time = 0
	scene.player_position = interior.room_point(Vector2(200, 248))
	scene.move_override = Vector2.DOWN
	for i in 40:
		scene._process(0.03)
		if scene.door_busy: break
	scene.move_override = Vector2.INF
	check(scene.door_busy, "cruzar a soleira inicia a saída")
	await create_timer(0.6).timeout
	check(not scene.inside_workshop and scene.player_position == scene.WORKSHOP_EXIT and scene.facing == Vector2.DOWN, "sai na frente do portão olhando para baixo")
	scene._process(0.016)
	check(is_equal_approx(scene.camera.zoom.x, 1.5) and scene.camera.limit_right == int(scene.world.bounds().size.x), "câmera volta a seguir na vila")
	# Saída pelo capacho com E.
	scene.enter_workshop(true)
	scene.player_position = interior.room_point(WorkshopInterior.MAT)
	check(scene.nearest_interaction().get("label") == "Sair da oficina", "capacho oferece 'Sair da oficina'")
	scene.interact()
	await create_timer(0.6).timeout
	check(not scene.inside_workshop, "E no capacho sai da oficina")

	# Checkpoint: o estado salvo restaura o reparo; a cena sempre carrega do lado de fora.
	var saved := task.snapshot()
	var reloaded = load("res://scenes/exploration.tscn").instantiate()
	reloaded.persist_progress = false
	reloaded.task.restore(saved)
	root.add_child(reloaded)
	await process_frame
	check(reloaded.task.stage == FirstTask.Stage.PLAN and reloaded.task.planks == 10 and reloaded.task.repaired_tools, "checkpoint preserva o reparo e as tábuas")
	check(reloaded.interior.repaired and not reloaded.inside_workshop, "recarregar mostra ferramentas organizadas e começa do lado de fora")
	reloaded.queue_free()

	# Rótulos de interação não cobrem placas.
	var board := VillageScene.sign_board_of(scene.world, "Oficina comunitária")
	for point in [VillageWorld.HEAD_INSPECT_POINT, VillageWorld.SUPPORT_INSPECT_POINT, scene.WORKSHOP_DOOR]:
		var area := Rect2(point + Vector2(-45, -68), Vector2(90, 34))
		var shifted := Rect2(area.position + scene._clear_of_signs(area, [Vector2(89, 0), Vector2(-89, 0), Vector2(0, -30)]), area.size)
		check(not shifted.intersects(board), "rótulo em %s não cobre a placa da oficina" % str(point))
	var overlapping := Rect2(board.position + Vector2(10, 4), Vector2(60, 20))
	check(scene._clear_of_signs(overlapping, [Vector2(0, -60), Vector2(140, 0)]) != Vector2.ZERO, "rótulo sobre uma placa é deslocado")
	scene.queue_free()
	await process_frame
	print("OFICINA: %d falha(s)" % failures)
	quit(failures)

class VillageScene:
	static func sign_board_of(world: VillageWorld, text: String) -> Rect2:
		for prop in world.props:
			if prop.kind == "sign" and prop.text == text:
				return Rect2(prop.position + Vector2(-6, -14), Vector2(116, 46))
		return Rect2()

func flood(scene: Node2D) -> Dictionary:
	var first := Vector2(400, 592)
	var queue: Array[Vector2] = [first]
	var seen := {first: true}
	var head := 0
	while head < queue.size():
		var current: Vector2 = queue[head]
		head += 1
		for delta in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
			var next: Vector2 = current + delta
			if not seen.has(next) and scene.can_stand(next):
				seen[next] = true
				queue.append(next)
	return seen

func near_reachable(seen: Dictionary, point: Vector2) -> bool:
	for key in seen:
		if key.distance_to(point) < 12:
			return true
	return false

func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)
