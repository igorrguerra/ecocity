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
