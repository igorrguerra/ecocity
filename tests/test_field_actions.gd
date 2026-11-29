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
	await check_kinds()
	scene.queue_free()
	await process_frame
	print("AÇÕES DE CAMPO: %d falha(s)" % failures)
	quit(failures)
## Durações antes desta revisão (os kinds novos herdam a do kind que substituíram).
## (salvage: base 1,4 s da revisão das interações, quando virou coleta de lixo.)
const OLD_DURATIONS := {"pickup": 1.1, "salvage": 1.4, "barrier": 1.2, "dig": 1.8, "plant": 1.7, "water": 1.6, "repair": 2.2, "inspect": 1.2, "valve": 2.2, "filter": 2.2, "fill": 1.6, "sample": 1.2}
## Quadros que cada interação precisa mostrar (coerentes com o gesto).
const SIGNATURE := {
	"pickup": ["pickup_1", "pickup_2", "pickup_3"],
	"salvage": ["pickup_2", "squat_0", "reel_0", "pickup_1", "pickup_3"],
	"barrier": ["kneel_0", "reach_0", "kneel_1"],
	"inspect": ["squat_0", "squat_1"],
	"repair": ["bench_0", "bench_1", "bench_2", "bench_3"],
	"valve": ["turn_0", "turn_1"],
	"filter": ["squat_1", "pickup_3", "squat_0", "reel_0"],
	"dig": ["tool_0", "dig_foot", "tool_2"],
	"plant": ["kneel_0", "kneel_1"],
	"water": ["water_0", "water_1"],
	"fill": ["squat_0", "pickup_2", "pickup_3"],
	"sample": ["kneel_0", "reach_0", "squat_0"],
}
## Item na mão no meio do gesto.
const HELD_MID := {"pickup": "planks", "salvage": "trash", "barrier": "boom", "inspect": "clipboard", "repair": "hammer", "valve": "valve_wheel", "filter": "old_filter", "dig": "shovel", "plant": "seedling", "water": "watering_can", "fill": "watering_can", "sample": "flask"}
const HELD_AT := {"pickup": 0.6, "salvage": 0.35, "barrier": 0.45, "inspect": 0.5, "repair": 0.2, "valve": 0.5, "filter": 0.4, "dig": 0.5, "plant": 0.5, "water": 0.5, "fill": 0.8, "sample": 0.7}
var drawn := 0

func sequence(kind: String) -> Array:
	var action := FieldAction.new()
	action.start(kind, Vector2(20, 0), Callable())
	var frames := []
	for i in range(201):
		action.elapsed = action.lead + action.gesture * i / 200.0
		var name := action.frame()
		if frames.is_empty() or frames[-1] != name:
			frames.append(name)
	return frames

func check_kinds() -> void:
	var sequences := {}
	for kind in SIGNATURE:
		check(FieldAction.DURATIONS.has(kind) and FieldAction.REACH.has(kind), "%s: kind mapeado (duração e alcance)" % kind)
		var ratio: float = FieldAction.DURATIONS[kind] / OLD_DURATIONS[kind]
		check(ratio >= 0.7 and ratio <= 1.3, "%s: duração %.1f s dentro de ±30%% da anterior" % [kind, FieldAction.DURATIONS[kind]])
		var frames := sequence(kind)
		sequences[kind] = frames
		var known := true
		for name in frames:
			known = known and CharacterArt.ACTION_COLUMNS.has(name)
		var missing := []
		for name in SIGNATURE[kind]:
			if not frames.has(name):
				missing.append(name)
		check(known and missing.is_empty(), "%s: quadros próprios da planilha %s (faltando %s)" % [kind, str(frames), str(missing)])
		var action := FieldAction.new()
		action.start(kind, Vector2(20, 0), Callable())
		action.elapsed = action.lead + action.gesture * HELD_AT[kind]
		check(action.held_item() == HELD_MID[kind], "%s: item na mão no meio do gesto é %s (%s)" % [kind, HELD_MID[kind], action.held_item()])
		# Resultado só no fim, uma vez.
		var calls := [0]
		var early := false
		action = FieldAction.new()
		action.start(kind, Vector2(20, 0), func(): calls[0] += 1, Vector2(30, 0))
		var guard := 0
		while action.active and guard < 400:
			guard += 1
			if calls[0] > 0: early = true
			action.advance(0.02)
		check(not early and calls[0] == 1 and not action.active, "%s: resultado aplicado só no fim do gesto, uma única vez" % kind)
		# Cancelar no meio não aplica nada.
		calls[0] = 0
		action.start(kind, Vector2(20, 0), func(): calls[0] += 1)
		action.advance(action.duration * 0.6)
		action.cancel()
		action.advance(5.0)
		check(calls[0] == 0 and not action.active, "%s: cancelar no meio preserva o estado" % kind)
	var kinds := sequences.keys()
	var distinct := true
	for i in kinds.size():
		for j in range(i + 1, kinds.size()):
			if sequences[kinds[i]] == sequences[kinds[j]]:
				distinct = false
				printerr("    sequência igual: %s e %s" % [kinds[i], kinds[j]])
	check(distinct, "cada interação tem a própria sequência de quadros")
	# A barreira não fica parada segurando a peça atravessada: estende e solta na água.
	var barrier := FieldAction.new()
	barrier.start("barrier", Vector2(20, 0), Callable())
	var standing := 0
	for i in range(101):
		barrier.elapsed = barrier.gesture * i / 100.0
		if barrier.frame() == "pickup_3": standing += 1
	barrier.elapsed = barrier.gesture * 0.9
	check(standing <= 15 and barrier.held_item() == "boom_rope" and not sequences.barrier.has("tool_1"), "barreira: só um instante em pé, termina assentada na água com a corda na mão")
	var inspect_frames: Array = sequences.inspect
	check(not inspect_frames.has("tool_1") and inspect_frames.size() > 3, "inspecionar agacha e anota (não fica parado em pé)")
	# Espécie da muda vem do callback do plantio (ipê no tutorial).
	var plant := FieldAction.new()
	plant.start("plant", Vector2.ZERO, (func(_i, _s): pass).bind(2, "Ingá"))
	check(plant.species == "Ingá", "plantio mostra a muda da espécie escolhida")
	plant.start("plant", Vector2.ZERO, Callable())
	check(plant.species == FieldAction.DEFAULT_SPECIES, "sem espécie usa o ipê do tutorial")
	# hold()/release(): pose mantida enquanto uma janela está aberta.
	var sample := FieldAction.new()
	var opened := [false]
	sample.start("sample", Vector2(20, 0), func(): opened[0] = true; sample.hold())
	sample.advance(5.0)
	check(opened[0] and sample.active and sample.holding and sample.kind == "sample", "callback da amostra pode manter a pose com hold()")
	sample.advance(30.0)
	check(sample.active and is_equal_approx(sample.gesture_progress(), FieldAction.HOLD_AT.sample) and sample.frame() == "squat_0" and sample.held_item() == "flask", "pose de amostra mantida sem prazo (frasco erguido à frente)")
	sample.release()
	check(not sample.active and not sample.holding, "release() solta a pose")
	sample.hold("sample", Vector2(5, 5))
	sample.cancel()
	check(not sample.active and not sample.holding, "Esc/cancel também solta a pose mantida")
	# Bancada: sempre de costas para a câmera, colado ao tampo, martelo → serrote → chave.
	check(FieldAction.facing_for("repair") == Vector2.UP and FieldAction.facing_for("inspect") == Vector2.ZERO, "reparo na bancada é feito de frente para ela; inspeção olha para o alvo")
	check(FieldAction.stand_point("repair", Vector2(100, 100), Vector2.LEFT) == Vector2(100, 110), "parada do reparo fica colada à frente da bancada mesmo chegando de lado")
	var bench := FieldAction.new()
	bench.start("repair", Vector2(0, -10), Callable())
	var tools := []
	for i in range(101):
		bench.elapsed = bench.gesture * i / 100.0
		var item := bench.held_item()
		if tools.is_empty() or tools[-1] != item:
			tools.append(item)
	check(tools == ["hammer", "saw", "wrench"], "bancada alterna martelo, serrote e chave em ordem: " + str(tools))
	bench.elapsed = bench.gesture * 0.2
	var work: Vector2 = FieldAction.BENCH_WORK
	var strike := CharacterArt.action_hand(Vector2.UP, "bench_1")
	check(work.y < -34 and work.y > -52 and absf(work.x) > 8 and strike.distance_to(work) < 14, "trabalho sobre o tampo, ao lado da cabeça, ao alcance da mão (%s / %s)" % [work, strike])
	# Inspeções: cabeceira bate no pilar; apoio aponta e anota; selo de análise no fim.
	var head := FieldAction.new()
	head.start("inspect", Vector2(0, -10), (func(_id): pass).bind("bank"))
	var head_frames := []
	for i in range(101):
		head.elapsed = head.lead + head.gesture * i / 100.0
		if head_frames.is_empty() or head_frames[-1] != head.frame():
			head_frames.append(head.frame())
	check(head.focus == "bank" and head_frames.has("knock_0") and head_frames.has("knock_1") and head_frames.has("squat_1"), "cabeceira: agacha, bate no pilar e anota " + str(head_frames))
	var far := FieldAction.new()
	far.start("inspect", Vector2(40, 0), (func(_id): pass).bind("support"))
	var far_frames := []
	for i in range(101):
		far.elapsed = far.lead + far.gesture * i / 100.0
		if far_frames.is_empty() or far_frames[-1] != far.frame():
			far_frames.append(far.frame())
	check(far.focus == "support" and far_frames[0] == "point_0" and far_frames[-1] == "point_0" and far_frames.has("squat_1"), "apoio: aponta da margem, anota e aponta de novo " + str(far_frames))
	check(FieldAction.stand_point("inspect", VillageWorld.HEAD_INSPECT_POINT, Vector2.RIGHT, (func(_id): pass).bind("bank")).x <= VillageWorld.HEAD_PILLAR_SOLID.position.x - 10, "parada na cabeceira encosta no pilar sem atravessar a colisão")
	# hold do plantio (minijogo de plantio aberto): ajoelhado, mãos na terra, sem muda solta.
	var sowing := FieldAction.new()
	sowing.start("plant", Vector2(20, 0), Callable())
	sowing.elapsed = sowing.gesture * 0.8
	check(sowing.ground_item() == "seedling", "plantio normal põe a muda na cova")
	sowing.hold("plant")
	check(sowing.holding and sowing.frame().begins_with("kneel") and sowing.ground_item() == "" and sowing.held_item() == "", "hold('plant') fica ajoelhado sem desenhar muda no chão nem na mão")
	var rest: String = FileAccess.get_file_as_string("res://scripts/exploration/restoration.gd")
	for call in ['_start_action("sample", _bank_point(object.position.y), _open_sampler', '_start_action("valve", object.position, _close_valve)', '_start_action("filter", RestorationWorld.CISTERN', '_start_action("fill", object.position, _refill_can)']:
		check(rest.contains(call), "restoration usa o kind novo: " + call)
	# Todas as combinações desenham sem erro de script (4 direções × 12 instantes + hold).
	var node := Node2D.new()
	node.draw.connect(_draw_all.bind(node))
	root.add_child(node)
	await process_frame
	await process_frame
	var expected := SIGNATURE.size() * 4 * 13 + 2 * 4 * 13
	check(drawn == expected, "desenho de todas as ações em 4 direções sem erro (%d/%d)" % [drawn, expected])
	node.queue_free()

func _draw_all(canvas: CanvasItem) -> void:
	drawn = 0
	for kind in SIGNATURE:
		for facing in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			var action := FieldAction.new()
			action.start(kind, FieldAction.stand_point(kind, Vector2.ZERO, facing) * -1.0, Callable())
			for i in range(12):
				action.elapsed = action.lead + action.gesture * i / 11.0
				action.draw(canvas, i % 2 == 0, facing)
				drawn += 1
			action.hold()
			action.draw(canvas, true, facing)
			drawn += 1
	for focus in ["bank", "support"]:
		for facing in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			var action := FieldAction.new()
			action.start("inspect", facing * 30.0, (func(_id): pass).bind(focus))
			for i in range(13):
				action.elapsed = action.lead + action.gesture * i / 12.0
				action.draw(canvas, true, facing)
				drawn += 1

func check(condition: bool, message: String) -> void:
	if condition: print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)
