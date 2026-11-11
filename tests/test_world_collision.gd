extends SceneTree
var failures := 0
func _init() -> void:
	call_deferred("run")
func run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var world: VillageWorld = scene.world
	for sign in VillageWorld.SIGNS:
		check(not world.can_stand(sign.position + Vector2(45, 6)), "placa bloqueia passagem: " + str(sign.text))
	var sign_position := Vector2(565, 688)
	scene.player_position = sign_position + Vector2(0, 55)
	for i in range(60):
		scene._move(Vector2(0, -2))
	check(scene.player_position.y >= 717, "caminhada contínua não atravessa a placa")
	check(scene.nearest_interaction().get("label") == "Ler placa", "placa pode ser lida perto do obstáculo")
	scene.interact()
	check(scene.toast_label.text.contains("Trilha do viveiro"), "interação mostra texto da placa")
	check(not world.can_stand(Vector2(461, 420)), "banco bloqueia o corpo do jogador")
	check(not world.can_stand(VillageWorld.BOARD_POSITION), "painel de construção tem colisão")
	check(not world.can_stand(VillageWorld.NURSERY_POSITION), "armário tem colisão")
	check(world.can_stand(Vector2(1256, 520)), "armário continua alcançável pela frente")
	check(not world.can_stand(Vector2(1330, 934)), "cerca bloqueia passagem")
	world.bridge_built = true
	for step in [2.5, 4.93, 7.4]:
		scene.player_position = Vector2(945, 548)
		for i in range(120):
			scene._move(Vector2(step, 0))
		check(scene.player_position.x > 1110, "ponte construída atravessável com passo %.2f" % step)
	check(not world.can_stand(Vector2(1040, 600)), "rio continua bloqueado fora da ponte")
	var path_clear := true
	for x in range(1120, 1300, 4):
		path_clear = path_clear and world.can_stand(Vector2(x, 548))
	check(path_clear, "caminho após a ponte livre até o viveiro")
	scene.player_position = Vector2(1180, 548)
	for i in range(80):
		scene._move(Vector2(0, -3))
	check(scene.player_position.y < 520, "subida da ponte ao viveiro livre de placas")
	scene.player_position = Vector2(1256, 548)
	for i in range(80):
		scene._move(Vector2(0, -3))
	check(scene.player_position.y <= 515, "caminho do viveiro leva até a frente do armário")
	world.bridge_built = false
	scene.player_position = Vector2(945, 548)
	for i in range(60):
		scene._move(Vector2(4, 0))
	check(scene.player_position.x < 970, "sem ponte o rio bloqueia a travessia")
	var sign_prop: Dictionary = {}
	for prop in world.depth_props():
		if prop.get("id") == "sign:4":
			sign_prop = prop
	check(sign_prop.sort_y > sign_position.y, "placa tem base de profundidade abaixo da tabuleta")
	var ordered: Array[Dictionary] = [sign_prop, {"kind": "player", "sort_y": sign_prop.sort_y - 1}]
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sort_y < b.sort_y)
	check(ordered[1].kind == "sign", "placa desenha na frente de quem está atrás")
	scene.queue_free()
	await process_frame
	print("COLISÕES E PROFUNDIDADE: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)
