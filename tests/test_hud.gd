extends SceneTree
## HUD novo e seta de objetivo: alvos por estágio nas duas missões, seta na borda e
## marcador na tela, sumiço perto do alvo e em diálogo/modal/cena, opção de desligar e
## atualização do painel de missão.
var failures := 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		print("  ✗ " + text)

func frames(scene, count: int = 3) -> void:
	for i in count:
		await process_frame
		scene.game_hud._process(0.05)
		scene.objective_arrow._process(0.05)

func run() -> void:
	ObjectiveArrow.settings_path = "user://test_hud_settings.cfg"
	ObjectiveArrow.set_enabled(true)
	icon_checks()
	await village_targets()
	await village_arrow()
	await restoration_targets()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ObjectiveArrow.settings_path))
	print("HUD E SETA: %d falha(s)" % failures)
	quit(failures)

func village_targets() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var task: FirstTask = scene.task
	check(scene.objective_target() == scene.lia_position, "Missão 1: alvo inicial é a Lia")
	check(scene.objective_target_info().icon == "lia", "ícone do alvo identifica a Lia")
	check(scene.game_hud.region_label.text == "Vila do Ipê", "placa mostra a região")
	check(scene.objective_label.text == task.objective(), "cartão mostra o objetivo atual")
	check(scene.game_hud.progress_texts().is_empty(), "sem mochila, sem linha de progresso")
	task.meet_lia()
	scene._update_hud()
	scene.player_position = scene.PACK_POSITIONS.oficina + Vector2(10, 0)
	check(scene.objective_target() == scene.PACK_POSITIONS.oficina, "coleta: aponta a pilha de tábuas mais próxima")
	task.collect_pack("oficina")
	scene._update_hud()
	check(scene.objective_target() != scene.PACK_POSITIONS.oficina and scene.PACK_POSITIONS.values().has(scene.objective_target()), "pilha recolhida sai da lista de alvos")
	check(scene.game_hud.progress_texts() == ["1/6"], "progresso conta as pilhas recolhidas")
	check(scene.objective_label.text == task.objective(), "objetivo acompanha a coleta")
	for id in FirstTask.PACKS:
		task.collect_pack(id)
	scene._update_hud()
	scene.player_position = Vector2(960, 604)
	check(scene.objective_target() == VillageWorld.SUPPORT_INSPECT_POINT, "inspeção: apoio antigo mais próximo (da areia ao sul)")
	task.inspect("support")
	scene._update_hud()
	check(scene.objective_target() == VillageWorld.HEAD_INSPECT_POINT, "inspeção: depois a cabeceira quebrada")
	check(scene.game_hud.progress_texts() == ["12", "1/2"], "progresso mostra tábuas e apoios")
	task.inspect("bank")
	scene._update_hud()
	check(scene.objective_target() == scene.WORKSHOP_DOOR and scene._workshop_objective_ids() == ["workshop_door"], "reparo, fora: aponta o portão da oficina")
	scene.enter_workshop(true)
	check(scene.objective_target() == WorkshopInterior.ORIGIN + WorkshopInterior.BENCH_TARGET, "reparo, dentro: aponta a bancada")
	scene.exit_workshop(true)
	check(not scene.inside_workshop and scene.objective_target() == scene.WORKSHOP_DOOR, "ao sair, volta a apontar o portão")
	scene.enter_workshop(true)
	task.repair_tools()
	scene._update_hud()
	check(scene.inside_workshop and scene.objective_target() == WorkshopInterior.ORIGIN + WorkshopInterior.MAT, "reparado dentro: seta aponta a saída da oficina")
	check(scene.objective_target_info().icon == "exit", "saída usa a porta com seta")
	scene.exit_workshop(true)
	check(not scene.inside_workshop and scene.objective_target() == scene.BOARD_POSITION, "ao sair, aponta o painel do rio")
	check(scene.objective_target_info().icon == "bridge", "painel do rio usa a pontezinha")
	check(scene.objective_target_info().anchor == scene.BOARD_POSITION + Vector2(0, -28), "marcador usa o mesmo deslocamento do _marker")
	task.apply_route([0, 1])
	scene._update_hud()
	check(scene.objective_target() == scene.NURSERY_POSITION, "travessia: armário do viveiro")
	task.claim_seed_kit()
	scene._update_hud()
	check(scene.objective_target() == scene.PLANT_POSITION, "plantio: canteiro")
	task.plant()
	scene._update_hud()
	check(scene.objective_target() == scene.lia_position, "missão concluída: voltar à Lia")
	scene.queue_free()
	await process_frame

func village_arrow() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	var arrow: ObjectiveArrow = scene.objective_arrow
	var hud: GameHud = scene.game_hud
	scene.task.meet_lia()
	for id in FirstTask.PACKS:
		scene.task.collect_pack(id)
	scene.task.inspect("bank")
	scene.task.inspect("support")
	scene.task.repair_tools()
	scene._update_hud()
	# Painel do rio longe, fora da tela: medalhão na borda.
	scene.player_position = Vector2(300, 520)
	scene.toast_time = 0
	scene._process(0.05)
	await frames(scene, 6)
	check(arrow.visible and arrow.mode == "edge", "alvo fora da tela: seta na borda")
	var view := Rect2(Vector2.ZERO, arrow.get_viewport_rect().size)
	check(view.grow(-20).has_point(arrow.shown_point) and not view.grow(-80).has_point(arrow.shown_point), "seta fica junto à borda da tela")
	check(arrow.shown_point.x > view.get_center().x, "seta aponta para o lado do alvo (leste)")
	for rect in hud.region_rects():
		check(not rect.has_point(arrow.shown_point), "seta não cobre o painel nem os botões")
	var before: Vector2 = arrow.shown_point
	arrow._process(0.016)
	check(arrow.shown_point.distance_to(before) < 1.0, "seta parada não treme")
	# Alvo na tela: marcador saltitante acima do painel.
	scene.player_position = Vector2(820, 560)
	scene._process(0.05)
	await frames(scene, 6)
	var target_screen: Vector2 = arrow.get_viewport().get_canvas_transform() * scene.BOARD_POSITION
	check(arrow.visible and arrow.mode == "marker", "alvo na tela: marcador sobre o alvo")
	check(arrow.shown_point.y < target_screen.y and absf(arrow.shown_point.x - target_screen.x) < 4, "marcador fica acima do alvo")
	# Perto do alvo, a seta some.
	scene.player_position = scene.BOARD_POSITION + Vector2(0, 30)
	scene._process(0.05)
	await frames(scene, 10)
	check(not arrow.visible, "seta some perto do alvo")
	# Diálogo, modal e opção desligada também escondem.
	scene.player_position = Vector2(300, 520)
	scene._process(0.05)
	await frames(scene, 10)
	check(arrow.visible, "seta volta ao se afastar")
	scene._begin_dialogue(["Teste."])
	await frames(scene, 10)
	check(not arrow.visible, "seta some durante o diálogo")
	scene._advance_dialogue()
	await frames(scene, 10)
	scene._open_journal()
	await frames(scene, 10)
	check(not arrow.visible and not hud.mission.visible, "seta e painel somem com modal")
	scene._close_modal()
	await frames(scene, 10)
	check(arrow.visible and hud.mission.visible, "seta e painel voltam ao fechar o modal")
	scene._pause()
	var toggle := scene.pause_menu.find_child("ObjectiveArrowToggle", true, false) as Button
	check(toggle != null and EcoTheme.switch_on(toggle), "aba Opções tem a linha 'Seta de objetivo'")
	toggle.pressed.emit()
	check(not ObjectiveArrow.is_enabled() and not EcoTheme.switch_on(toggle), "opção desliga a seta")
	var config := ConfigFile.new()
	check(config.load(ObjectiveArrow.settings_path) == OK and config.get_value("hud", "objective_arrow") == false, "preferência é salva")
	scene._close_modal()
	await frames(scene, 10)
	check(not arrow.visible, "seta desligada não aparece")
	ObjectiveArrow.set_enabled(true)
	await frames(scene, 10)
	check(arrow.visible, "seta religada aparece")
	scene.play_cutscene([{"do": "wait", "t": 5.0}])
	await frames(scene, 10)
	check(not arrow.is_visible_in_tree() or not arrow.visible, "seta some durante a cena")
	scene.cutscene.skip()
	# Objetivo novo anima e o rodapé mostra o balão de interação.
	scene.player_position = scene.BOARD_POSITION + Vector2(0, 30)
	scene._process(0.05)
	await frames(scene, 2)
	check(hud.interaction.visible and scene.context_label.text == "Examinar painel da passagem", "balão de interação mostra a ação próxima")
	check(not hud.hints.visible or hud.hints_alpha < 0.9, "dicas de controle cedem lugar ao balão")
	scene.task.apply_route([0, 1])
	scene._update_hud()
	await process_frame
	check(scene.objective_label.text == scene.task.objective() and scene.objective_label.modulate.a < 1.0, "troca de objetivo anima o texto novo")
	scene._toast("Teste de aviso.")
	scene._process(0.05)
	await frames(scene, 2)
	check(hud.toast.visible and scene.toast_label.text == "Teste de aviso.", "toast aparece no estilo pergaminho")
	scene.queue_free()
	await process_frame

func restoration_scene():
	var scene = load("res://scenes/restoration.tscn").instantiate()
	scene.persist_progress = false
	root.add_child(scene)
	await process_frame
	return scene

func restoration_targets() -> void:
	var scene = await restoration_scene()
	var recovery: RestorationTask = scene.recovery
	check(scene.objective_target() == scene.lia_position, "Missão 2: briefing aponta a Lia")
	check(scene.game_hud.region_label.text == "Clareira das Águas", "placa mostra a clareira")
	for i in 10: scene._process(0.1)
	scene.cutscene.skip()
	await process_frame
	check(recovery.stage == RestorationTask.Stage.INVESTIGATE, "investigação começou")
	check(scene.objective_target() == scene._sample_point(0) and scene.objective_target_info().icon == "sample", "depois da conversa com a Lia: seta aponta a amostra 1")
	scene.player_position = scene._sample_point(2) + Vector2(-40, 0)
	check(scene.objective_target() == scene._sample_point(0), "seta segue a ordem numérica, não a estaca mais próxima")
	recovery.sample(2)
	scene._update_hud()
	check(scene.objective_target() == scene._sample_point(0), "coletar fora de ordem é permitido; a seta continua na amostra 1")
	check(scene.objective_targets().size() == 1, "só uma estaca sugerida por vez")
	check(scene.game_hud.progress_texts() == ["2", "1/6"], "progresso mostra tiras e amostras")
	recovery.sample(0)
	scene._update_hud()
	check(scene.objective_target() == scene._sample_point(1), "depois da amostra 1: próxima não coletada em ordem (2)")
	var ids_skip: Array = scene._objective_ids()
	recovery.sampled.append(1)
	check(scene._objective_ids() == ["sample:3"], "estaca já coletada fora de ordem é pulada")
	recovery.sampled.erase(1)
	check(ids_skip == ["sample:1"], "ids em ordem numérica")
	recovery.sample(5)
	scene._update_hud()
	check(recovery.strips == 0 and scene.objective_target() == RestorationWorld.STRIP_POINT, "sem tiras: aponta o abrigo das tiras")
	recovery.refill_strips()
	recovery.sample(3)
	scene._update_hud()
	check(recovery.has_evidence("cano") and scene.objective_target() == RestorationWorld.SUSPECT_POINTS.cano, "com provas: aponta o cano para registrar a fonte")
	recovery.accuse("cano")
	scene._update_hud()
	check(scene.objective_target() == RestorationWorld.SUSPECT_POINTS.cano and scene.objective_target_info().icon == "valve", "contenção: registro do cano primeiro")
	recovery.close_valve()
	scene.player_position = RestorationWorld.BARRIER_POINTS[1] + Vector2(-50, 0)
	check(scene.objective_target() == RestorationWorld.BARRIER_POINTS[1], "contenção: barreira mais próxima")
	recovery.place_barrier(1)
	check(scene.objective_target() == RestorationWorld.BARRIER_POINTS[0], "contenção: barreira restante")
	recovery.place_barrier(0)
	scene._update_hud()
	scene.player_position = scene.DEBRIS_POSITIONS.lata + Vector2(30, 0)
	check(scene.objective_target() == scene.DEBRIS_POSITIONS.lata, "limpeza: depósito mais próximo")
	check(scene.objective_target_info().icon == "debris" and scene.objective_target_info().label == "Resíduos", "depósito usa o saco de reciclagem e o rótulo Resíduos")
	for id in RestorationTask.DEBRIS:
		recovery.collect(id)
	scene._update_hud()
	check(scene.objective_target() == RestorationWorld.CISTERN + Vector2(0, 52), "reparo: cisterna")
	check(scene.objective_target_info().icon == "cistern", "cisterna usa a caixa d.água")
	check(scene.game_hud.progress_texts()[0] == str(recovery.hose), "progresso mostra a mangueira")
	recovery.repair_cistern()
	check(scene.objective_target() == RestorationWorld.CISTERN + Vector2(0, 52), "projeto: cisterna")
	recovery.stage = RestorationTask.Stage.PLANT
	recovery.water = 2
	scene.player_position = RestorationWorld.GARDENS[0] + Vector2(0, 90)
	check(scene.objective_target() == RestorationWorld.GARDENS[0] + Vector2(0, 54), "plantio: canteiro pendente mais próximo")
	recovery.prepared.append(0)
	recovery.sown.append(0)
	recovery.water = 0
	check(scene.objective_target() == RestorationWorld.CISTERN + Vector2(0, 52), "regador vazio com muda a regar: aponta a cisterna")
	check(scene.objective_target_info().icon == "tap", "ícone de água (gota) no reabastecimento")
	recovery.water = 2
	check(scene.objective_target() == RestorationWorld.GARDENS[0] + Vector2(0, 54), "regador cheio: volta ao canteiro")
	check(scene.objective_target_info().icon == "can", "canteiro com muda a regar usa o regador")
	scene._update_hud()
	check(scene.game_hud.progress_texts() == ["0/4", str(recovery.hose), "2/2"], "progresso mostra canteiros, mangueira e regador")
	recovery.stage = RestorationTask.Stage.REPORT
	check(scene.objective_target() == scene.lia_position, "relatório: voltar à Lia")
	recovery.stage = RestorationTask.Stage.COMPLETE
	check(scene.objective_target() == Vector2.INF, "capítulo concluído: sem alvo")
	scene.queue_free()
	await process_frame

## Cada tipo de alvo tem um ícone próprio, válido e visualmente distinto.
const TARGET_ICONS := {
	"Lia": "lia", "tábuas": "planks", "apoios/inspeção": "inspect", "oficina": "tools",
	"painel do rio": "bridge", "viveiro": "nursery", "canteiro": "garden", "regar": "can",
	"encher regador": "tap", "amostras": "sample", "tiras": "strips", "registro": "valve",
	"barreiras": "barrier", "cisterna": "cistern", "resíduos": "debris", "saída da oficina": "exit",
}

func icon_checks() -> void:
	var valid := true
	for id in HudIcons.GRIDS:
		var rows: Array = HudIcons.GRIDS[id]
		var ok := rows.size() == 10
		for row in rows:
			ok = ok and str(row).length() == 10
			for key in str(row):
				ok = ok and (key == "." or HudIcons.COLORS.has(key))
		if not ok:
			print("    grade inválida: ", id)
		valid = valid and ok
	check(valid, "todas as grades de ícone têm 10x10 células e cores conhecidas")
	var signatures := {}
	for kind in TARGET_ICONS:
		var id: String = TARGET_ICONS[kind]
		check(HudIcons.has_icon(id) and HudIcons.label_for(id) != "", "alvo '%s' tem ícone e rótulo próprios" % kind)
		var colors := {}
		var dark := false
		for row in HudIcons.GRIDS.get(id, []):
			for key in str(row):
				if key != ".": colors[key] = true
				dark = dark or key == "O"
		check(dark and colors.size() >= 3 and colors.size() <= 5, "ícone '%s' tem contorno escuro e poucas cores (%d)" % [id, colors.size()])
		signatures[str(HudIcons.GRIDS.get(id, []))] = id
	check(signatures.size() == TARGET_ICONS.size(), "ícones dos alvos são todos diferentes entre si")
