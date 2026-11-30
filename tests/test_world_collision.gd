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
	var sign_position: Vector2 = VillageWorld.SIGNS[4].position
	scene.player_position = sign_position + Vector2(45, 55)
	for i in range(60):
		scene._move(Vector2(0, -2))
	check(scene.player_position.y >= sign_position.y + 29, "caminhada contínua não atravessa a placa")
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
	await scenery_checks(scene, world)
	await bench_checks(scene, world)
	scene.queue_free()
	await process_frame
	clearing_sign_checks()
	print("COLISÕES E PROFUNDIDADE: %d falha(s)" % failures)
	quit(failures)

# --- Vila viva: placas, painel, vegetação e fauna -------------------------------------------

## Áreas que placas e vegetação não podem tocar: caminhos, calçadas, portas e ruínas.
func path_like() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for trail: Rect2 in VillageWorld.TRAILS: rects.append(trail)
	rects.append(VillageWorld.PLAZA)
	for yard: Rect2 in VillageWorld.DOOR_YARDS: rects.append(yard)
	return rects

func ruins() -> Array[Rect2]:
	return [VillageWorld.HEAD_PILLAR_SOLID.grow(10), VillageWorld.HEAD_LEDGE.grow(6), VillageWorld.OLD_SUPPORT.grow(6), Rect2(VillageWorld.HEAD_RUBBLE_FOOT - Vector2(18, 18), Vector2(36, 26)), Rect2(VillageWorld.EAST_STUB_FOOT - Vector2(10, 30), Vector2(20, 34)), VillageWorld.BRIDGE]

## Copa aproximada de uma árvore (como desenhada por VillageDecor.draw_tree).
func crown(prop: Dictionary) -> Rect2:
	var s := 0.75 if prop.small else 1.0
	return Rect2(prop.position + Vector2(-38, -84) * s, Vector2(76, 90) * s)

func visual(prop: Dictionary) -> Rect2:
	match prop.kind:
		"bush": return Rect2(prop.position + Vector2(-prop.size - 2, -prop.size * 1.6), Vector2(prop.size * 2 + 4, prop.size * 1.6 + 4))
		"fence": return Rect2(prop.position + Vector2(-3, -15), Vector2(prop.to.x - prop.position.x + 6, 18))
		"crate": return Rect2(prop.position + Vector2(-9, -24 if prop.stacked else -13), Vector2(18, 26 if prop.stacked else 15))
		"pot": return Rect2(prop.position + Vector2(-6, -18), Vector2(12, 20))
	return prop.solid

func scenery_checks(scene, world: VillageWorld) -> void:
	world.bridge_built = true
	var candidates: Array = scene._interaction_candidates() + scene.villagers.candidates()
	var others: Array = candidates.filter(func(c): return not str(c.id).begins_with("sign:"))
	var signs: Array = world.props.filter(func(p): return p.kind == "sign")
	var trees: Array = world.props.filter(func(p): return p.kind == "tree")
	var scenery: Array = world.props.filter(func(p): return p.kind in ["bush", "fence", "crate", "pot"])
	# Placas: na grama, ao lado dos caminhos, sem tocar nada importante.
	for sign in signs:
		var area: Rect2 = VillageWorld.sign_rect(sign.position, sign.text)
		var label := "placa '%s'" % sign.text
		check(not path_like().any(func(r): return r.intersects(area.grow(3))), label + " fora dos caminhos, praça e portas")
		check(not ruins().any(func(r): return r.intersects(area)), label + " longe das ruínas da ponte")
		check(not VillageWorld.HOUSES.any(func(r): return r.intersects(area)), label + " não sobrepõe casas")
		check(not world.river_shape.intersects(area.grow(6)), label + " fora do rio e da margem")
		check(not trees.any(func(t): return crown(t).intersects(area)), label + " não fica sob copas de árvores")
		check(not scenery.any(func(p): return visual(p).intersects(area)), label + " sem arbustos, cercas ou vasos por cima")
		check(not area.intersects(VillageWorld.board_rect()), label + " longe do painel do rio")
		check(not signs.any(func(o): return o != sign and VillageWorld.sign_rect(o.position, o.text).intersects(area.grow(8))), label + " sem encostar em outra placa")
		check(not others.any(func(c): return area.grow(12).has_point(c.position)), label + " longe dos pontos de interação e moradores")
		check(world.can_stand(sign.position + Vector2(48, 40)) or world.can_stand(sign.position + Vector2(48, -30)), label + " pode ser lida de pé na grama")
	# Letreiro nítido: fonte MSDF própria (sem reamostrar no zoom), sem hinting nem
	# subpixel, e texto em pixel inteiro; a interface continua com a fonte dela.
	var sign_file: FontFile = VillageWorld.sign_font().base_font
	check(sign_file.multichannel_signed_distance_field and sign_file.hinting == TextServer.HINTING_NONE and sign_file.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_DISABLED, "placas usam fonte MSDF nítida")
	check(not (EcoTheme.FONT_SOURCE as FontFile).multichannel_signed_distance_field, "fonte da interface não foi alterada")
	for sign in signs:
		var origin := VillageWorld.sign_text_origin(sign.position, sign.text)
		check(origin == origin.round() and VillageWorld.sign_rect(sign.position, sign.text).has_point(origin), "letreiro de '%s' em pixel inteiro, dentro da tabuleta" % sign.text)
	# Setas apontam para o destino (o viveiro fica a leste da ponte).
	for sign in signs:
		if sign.text.contains("→"):
			check(VillageWorld.NURSERY_POSITION.x > sign.position.x + 52, "seta de '%s' aponta para o viveiro" % sign.text)
	# Painel do rio: fora da rua, inteiro na grama, alcançável e longe das inspeções.
	var board := VillageWorld.board_rect()
	check(not path_like().any(func(r): return r.intersects(board)), "painel do rio fora dos caminhos")
	check(not ruins().any(func(r): return r.intersects(board)), "painel do rio não toca as ruínas")
	check(not trees.any(func(t): return crown(t).intersects(board.grow_individual(0, -20, 0, 0))), "painel do rio sem árvore por cima")
	check(VillageWorld.HEAD_INSPECT_POINT.distance_to(VillageWorld.BOARD_POSITION) >= 60 and VillageWorld.SUPPORT_INSPECT_POINT.distance_to(VillageWorld.BOARD_POSITION) >= 60, "painel não disputa com as inspeções")
	scene.player_position = VillageWorld.BOARD_POSITION + Vector2(0, 30)
	check(world.can_stand(scene.player_position) and VillageWorld.TRAILS[0].has_point(scene.player_position), "painel é lido de pé na rua, logo abaixo dele")
	scene.task.meet_lia()
	scene.task.stage = FirstTask.Stage.PLAN
	scene.interaction_revision = -1
	check(scene.nearest_interaction().get("id") == "board", "da frente do painel a interação é o painel")
	scene.task.stage = FirstTask.Stage.INSPECT
	scene.interaction_revision = -1
	scene.player_position = VillageWorld.HEAD_INSPECT_POINT + Vector2(-34, 8)
	check(scene.nearest_interaction().get("id") == "bank", "junto à cabeceira a interação continua sendo a inspeção")
	# Vegetação, cercas e vasos: fora dos caminhos e das interações.
	for prop in scenery:
		var label := "%s em %s" % [prop.kind, prop.position]
		check(not path_like().any(func(r): return r.intersects(visual(prop)) or r.intersects(prop.solid)), label + " fora dos caminhos")
		check(not others.any(func(c): return visual(prop).grow(14).has_point(c.position)), label + " não cobre interações nem moradores")
		check(not VillageWorld.HOUSES.any(func(r): return r.intersects(prop.solid)), label + " não entra nas casas")
	var decor_bad := 0
	for item in world.ground_decor:
		if path_like().any(func(r): return r.has_point(item.position)) or others.any(func(c): return c.position.distance_to(item.position) < 20.0):
			decor_bad += 1
	check(decor_bad == 0, "flores, capim e pedras fora dos caminhos e das interações (%d fora do lugar)" % decor_bad)
	check(world.ground_decor.size() > 60, "gramado tem flores, capim, pedras e cogumelos (%d)" % world.ground_decor.size())
	# Cópia local das posições dos moradores continua igual à de Villagers.
	# (Carregado em tempo de execução: villagers.gd usa o autoload GameState.)
	var villager_consts: Dictionary = load("res://scripts/exploration/villagers.gd").get_script_constant_map()
	var spots: Array = []
	for id in villager_consts.VILLAGE: spots.append(villager_consts.VILLAGE[id].position)
	for id in villager_consts.CANS: spots.append(villager_consts.CANS[id])
	check(spots.all(func(p): return VillageWorld.VILLAGER_SPOTS.has(p)) and VillageWorld.CIDA_GARDEN == villager_consts.CIDA_GARDEN, "VILLAGER_SPOTS acompanha villagers.gd")
	# Tudo continua alcançável a pé (ponte construída).
	var reach := flood(scene, Vector2(440, 500))
	for c in candidates:
		if str(c.id) in ["bank", "support"]:
			continue
		var ok := false
		for dy in range(-48, 49, 8):
			for dx in range(-48, 49, 8):
				var p: Vector2 = (c.position / 8.0).round() * 8.0 + Vector2(dx, dy)
				if reach.has(p) and p.distance_to(c.position) <= 52.0:
					ok = true
		check(ok, "alcançável a pé: %s" % c.id)
	# Fauna: existe, escala com a saúde e não redesenha o cenário estático.
	var life: WildlifeLayer = world.wildlife
	check(life != null and life.is_inside_tree(), "camada de pássaros e borboletas existe")
	check(life.in_game() and not life.z_as_relative and life.z_index > scene.actors.z_index and life.z_index < 4096, "no jogo a fauna fica acima de props e personagens (a HUD é CanvasLayer)")
	var draws := [0]
	world.draw.connect(func() -> void: draws[0] += 1)
	world.set_health(0)
	await process_frame
	await process_frame
	draws[0] = 0
	var low_birds := life.birds.size()
	var low_butterflies := life.butterflies.size()
	check(low_birds >= 2, "aos 0%% já há alguns pássaros (%d)" % low_birds)
	world.set_health(55)
	await process_frame
	await process_frame
	check(draws[0] == 1, "mudar de faixa redesenha o cenário uma vez (%d)" % draws[0])
	world.set_health(100)
	await process_frame
	await process_frame
	check(life.birds.size() > low_birds and life.butterflies.size() > low_butterflies and life.band == 4, "aos 100%% há mais pássaros e borboletas (%d, %d)" % [life.birds.size(), life.butterflies.size()])
	world.set_health(100)
	draws[0] = 0
	var before: int = life.redraws
	scene.player_position = Vector2(440, 500)
	for i in 120:
		scene.player_position.x = 440 + sin(i * 0.1) * 30
		await process_frame
	check(draws[0] == 0, "cenário estático não redesenha com a fauna animando (%d)" % draws[0])
	check(life.redraws - before >= 100, "só a camada da fauna anima (%d quadros)" % (life.redraws - before))
	# Pássaro pousado levanta voo quando o jogador chega perto.
	var bird: Dictionary = {}
	for b in life.birds:
		if b.state == "perch":
			bird = b
			break
	check(not bird.is_empty(), "há pássaro pousado")
	if not bird.is_empty():
		scene.player_position = bird.pos + Vector2(10, 20)
		for i in 5:
			await process_frame
		check(bird.state != "perch", "pássaro levanta voo com o jogador perto")
	world.set_health(0)

func flood(scene, start: Vector2) -> Dictionary:
	var first := (start / 8.0).round() * 8.0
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

## As placas da clareira (mesma função de desenho) também ficam fora das trilhas.
func clearing_sign_checks() -> void:
	var clearing := RestorationWorld.new()
	for prop in clearing.props:
		if prop.kind != "sign":
			continue
		var area := VillageWorld.sign_rect(prop.position, prop.text)
		check(not RestorationWorld.CLEARING_TRAILS.any(func(r): return r.intersects(area.grow(3))), "clareira: placa '%s' fora das trilhas" % prop.text)
		check(not area.intersects(RestorationWorld.SHED) and not area.intersects(RestorationWorld.WORKSHOP), "clareira: placa '%s' não sobrepõe construções" % prop.text)
	clearing.free()
func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)

## Bancos: todos desenhados por WorldProps.draw_bench, nas mesmas posições e colisões.
func bench_checks(scene, world: VillageWorld) -> void:
	var benches: Array = world.props.filter(func(p): return p.kind == "bench")
	check(benches.size() == 2 and benches.all(func(b): return VillageWorld.BENCHES.has(b.position) and b.solid == Rect2(b.position + Vector2(-2, -8), Vector2(52, 28))), "bancos da vila nas mesmas posições e colisões")
	check(benches.any(func(b): return b.variant == WorldProps.BENCH_BACKREST) and benches.any(func(b): return b.variant == WorldProps.BENCH_BACKLESS), "bancos com e sem encosto")
	check(not world.can_stand(Vector2(461, 420)) and world.can_stand(Vector2(461, 452)), "banco bloqueia o assento e não a frente")
	for b in benches:
		check(not VillageWorld.TRAILS.any(func(r): return r.intersects(b.solid)), "banco em %s fora dos caminhos" % b.position)
	var before: int = WorldProps.bench_draws
	scene._rebuild_props()
	for i in 3: await process_frame
	check(WorldProps.bench_draws - before >= benches.size(), "os bancos são desenhados por WorldProps.draw_bench (%d)" % (WorldProps.bench_draws - before))
	# Detalhe conforme a Saúde de VerdeVale.
	check(VillageWorld.bench_extra({"band": 0, "bench_index": 1}) == "leaves" and VillageWorld.bench_extra({"band": 2, "bench_index": 0}) == "pot" and VillageWorld.bench_extra({"band": 4, "bench_index": 1}) == "cat" and VillageWorld.bench_extra({}) == "", "folhas caídas, vaso e gatinho seguem a saúde da vila")
	# Nenhum outro desenho de banco sobrou no código (o retângulo marrom antigo).
	var leftovers := 0
	for path in ["res://scripts/exploration/village_world.gd", "res://scripts/exploration/restoration_world.gd", "res://scripts/exploration/village_decor.gd", "res://scripts/exploration/storm_world.gd", "res://scripts/exploration/storm_props.gd"]:
		if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).contains("Color(\"b59563\")"):
			leftovers += 1
	check(leftovers == 0, "não há mais o banco de retângulos chapados")
	# Clareira e Cap. 3 herdam o mesmo desenho (e a mesma colisão).
	var clearing := RestorationWorld.new()
	var clearing_bench: Array = clearing.props.filter(func(p): return p.kind == "bench")
	check(clearing_bench.size() == 1 and clearing_bench[0].solid == Rect2(598, 542, 52, 28), "banco da clareira com a colisão de sempre")
	clearing.free()
