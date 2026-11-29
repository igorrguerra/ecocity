extends "res://scripts/exploration/exploration.gd"
## Capítulo 2 — Águas Turvas: investigação da poluição, contenção, limpeza,
## irrigação sob pressão e recuperação da clareira, com cutscenes animadas.
const DEBRIS_POSITIONS := {"lata": Vector2(710, 650), "bobina": Vector2(1020, 510), "tubos": Vector2(650, 850), "deposito": Vector2(1760, 440), "encosta": Vector2(1940, 1080), "trilha": Vector2(1540, 1330)}
const CAMP := Vector2(540, 510)
const STAGE_LIGHT := {
	RestorationTask.Stage.BRIEFING: Color(1.0, 0.95, 0.88),
	RestorationTask.Stage.INVESTIGATE: Color(1.0, 0.97, 0.92),
	RestorationTask.Stage.CONTAIN: Color(0.95, 0.94, 0.93),
	RestorationTask.Stage.CLEAN: Color(0.93, 0.93, 0.94),
	RestorationTask.Stage.REPAIR: Color(0.91, 0.91, 0.93),
	RestorationTask.Stage.DESIGN: Color(0.89, 0.89, 0.92),
	RestorationTask.Stage.PLANT: Color(0.86, 0.87, 0.91),
	RestorationTask.Stage.REPORT: Color(0.80, 0.82, 0.88),
	RestorationTask.Stage.COMPLETE: Color(1.0, 0.95, 0.85),
}
const SUSPECT_TEXT := {
	"tambores": "Três tambores velhos ao lado da oficina fechada. Enferrujados por fora, mas as tampas parecem lacradas.",
	"cano": "Um cano antigo sai do barranco e termina sobre o córrego. Está quieto agora, mas há manchas escuras nas pedras logo abaixo.",
	"pneus": "Pneus descartados na margem. A água em volta parece escura e parada. Acumulam lixo, mas soltariam óleo?",
}
var recovery := RestorationTask.new()
var stream_fx: Node2D
var debris_visuals: Dictionary = {}
var fx_time := 0.0
var fx_clock := 0.0
## Minijogo de coleta aberto (janela de madeira em `modal`, kind "sample").
var sampler: SampleMinigame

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
	stream_fx = Node2D.new()
	stream_fx.z_index = -1900
	stream_fx.draw.connect(_draw_stream_fx)
	add_child(stream_fx)
	_sync_world()
	for id in DEBRIS_POSITIONS:
		var prop := Node2D.new()
		prop.position = DEBRIS_POSITIONS[id]
		prop.z_index = int(prop.position.y)
		prop.draw.connect(WorldProps.draw_debris.bind(prop, id))
		prop.add_child(WorldProps.debris_flies(id))
		debris_visuals[id] = prop
		add_child(prop)
	_sync_debris()
	set_world_tint(STAGE_LIGHT[recovery.stage])
	if recovery.stage == RestorationTask.Stage.BRIEFING:
		play_cutscene(_intro_scene(), _start_investigation)
	else:
		_toast("Capítulo 2 — Águas Turvas. " + recovery.objective())

func _sync_world() -> void:
	var clearing := world as RestorationWorld
	clearing.irrigated = recovery.stage >= RestorationTask.Stage.PLANT
	clearing.recovered.assign(recovery.planted)
	clearing.prepared_beds.assign(recovery.prepared)
	clearing.sown_beds.assign(recovery.sown)
	clearing.valve_closed = recovery.valve_closed
	clearing.barriers_placed.assign(recovery.barriers)
	clearing.pollution = 0.0 if recovery.stage == RestorationTask.Stage.COMPLETE else 0.45 if recovery.stage >= RestorationTask.Stage.CLEAN else 1.0
	clearing.bloom = 1.0 if recovery.stage == RestorationTask.Stage.COMPLETE else 0.0
	clearing.update_cistern(recovery.cistern_repaired)
	_sync_stakes()
	_rebuild_props()
	world.queue_redraw()

# --- Cutscenes -------------------------------------------------------------------------
func _intro_scene() -> Array:
	return [
		{"do": "call", "fn": func() -> void:
			player_position = Vector2(150, 534)
			lia_position = Vector2(190, 556)
			facing = Vector2.RIGHT
			lia_facing_override = Vector2.RIGHT},
		{"do": "cam", "to": Vector2(2080, 260), "zoom": 1.7, "t": 0.01},
		{"do": "cam", "to": Vector2(2080, 1180), "zoom": 1.45, "t": 7.5, "wait": false},
		{"do": "title", "text": "Capítulo 2", "sub": "Águas Turvas", "t": 4.0},
		{"do": "wait", "t": 0.6},
		{"do": "say", "pages": [
			CharacterArt.page("Lia, aqui é o Carlos, pelo rádio. Os pescadores acharam peixes mortos no córrego da clareira... e essa água desce direto para o rio da vila.", "carlos", "worried"),
		]},
		{"do": "sync"},
		{"do": "cam", "to": Vector2(380, 470), "zoom": 1.6, "t": 2.6},
		{"do": "walk", "who": "player", "to": Vector2(440, 560), "t": 2.0, "wait": false},
		{"do": "walk", "who": "lia", "to": CAMP, "t": 2.3},
		{"do": "sync"},
		{"do": "face", "who": "lia", "dir": Vector2.LEFT},
		{"do": "face", "who": "player", "dir": Vector2.RIGHT},
		{"do": "say", "pages": [
			CharacterArt.page("Olhe a cor desse córrego... e esse cheiro de óleo. Não adianta plantar nada enquanto a água estiver contaminada.", "lia", "worried"),
			CharacterArt.page("Precisamos achar a fonte. Trouxe só três tiras de teste. Há estacas numeradas na margem: acima da fonte a água chega limpa, abaixo dela vem contaminada.", "lia", "thinking"),
			CharacterArt.page("Pense antes de gastar cada tira. Quando tiver certeza, examine o suspeito e registre a fonte. O diário (J) guarda as leituras.", "lia", "thinking"),
		]},
	]

func _discovery_scene() -> Array:
	var pipe: Vector2 = RestorationWorld.SUSPECT_POINTS.cano
	return [
		{"do": "cam", "to": pipe + Vector2(-40, -10), "zoom": 2.1, "t": 1.8},
		{"do": "shake", "t": 0.8, "amp": 4.0},
		{"do": "sfx", "freq": 180},
		{"do": "call", "fn": func() -> void: stream_fx.set_meta("leak", true)},
		{"do": "wait", "t": 1.6},
		{"do": "say", "pages": [
			CharacterArt.page("Achamos! O cano vem da antiga oficina de motores. Quando ela fechou, enterraram os tambores de óleo usado no quintal... e eles estão vazando para o córrego.", "lia", "worried"),
			CharacterArt.page("Lia, a Defesa Civil avisou: temporal no fim da tarde. Se esse óleo descer com a enxurrada, chega ao rio da vila e às nossas torneiras.", "carlos", "worried"),
			CharacterArt.page("Então vamos conter agora: fechar o registro do cano e esticar duas barreiras absorventes no córrego, abaixo do vazamento. Depois salvamos a clareira.", "lia", "thinking"),
		]},
		{"do": "tint", "color": STAGE_LIGHT[RestorationTask.Stage.CONTAIN], "t": 2.0, "wait": false},
		{"do": "title", "text": "O temporal chega ao entardecer", "sub": "Contenha o vazamento", "t": 3.2},
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.4},
	]

func _storm_scene() -> Array:
	var clearing := world as RestorationWorld
	var cleanse := {"step": -1}
	return [
		{"do": "say", "pages": [
			CharacterArt.page("Quatro canteiros plantados e o vazamento contido. Bem a tempo... olhe o céu.", "lia", "worried"),
		]},
		# Lia e o jogador olham para o céu enquanto a luz escurece e a chuva engrossa.
		{"do": "face", "who": "lia", "dir": Vector2.UP},
		{"do": "face", "who": "player", "dir": Vector2.UP},
		{"do": "tint", "color": Color(0.52, 0.57, 0.68), "t": 3.0, "wait": false},
		{"do": "rain", "on": true},
		# Plano geral sem parar: a câmera passa pelo ponto e segue até o córrego.
		{"do": "cam", "to": Vector2(1300, 820), "zoom": 1.05, "t": 3.2, "through": true},
		{"do": "flash", "amp": 1.0},
		{"do": "shake", "t": 0.6, "amp": 5.0},
		{"do": "sfx", "freq": 90},
		{"do": "cam", "to": Vector2(2120, 1000), "zoom": 1.6, "t": 3.0},
		# A chuva lava o córrego enquanto a câmera se aproxima devagar.
		# A água (shader) acompanha a cada quadro; o barranco, no cenário estático, só é
		# redesenhado a cada 5% de mudança.
		{"do": "tween", "from": clearing.pollution, "to": 0.0, "t": 4.5, "wait": false, "fn": func(value: float) -> void:
			clearing.pollution = value
			if roundi(value * 20.0) != cleanse.step:
				cleanse.step = roundi(value * 20.0)
				world.queue_redraw()
			else:
				clearing._sync_water()},
		{"do": "cam", "to": Vector2(2110, 1030), "zoom": 1.72, "t": 4.5},
		{"do": "cam", "to": Vector2(1500, 1120), "zoom": 1.25, "t": 2.6},
		# Mudas crescem aos poucos (só a camada das mudas é redesenhada).
		{"do": "tween", "from": 0.0, "to": 1.0, "t": 3.5, "wait": false, "fn": func(value: float) -> void:
			clearing.bloom = value
			clearing.seedling_layer.queue_redraw()},
		{"do": "cam", "to": Vector2(1530, 1140), "zoom": 1.32, "t": 3.5},
		{"do": "rain", "on": false},
		{"do": "tint", "color": Color(1.0, 0.93, 0.80), "t": 3.0, "wait": false},
		# Volta ao jogador sem pressa, por baixo da cartela (antes: 2 s, um chicote).
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 4.8, "wait": false},
		{"do": "title", "text": "A clareira voltou a respirar", "sub": "Capítulo 2 concluído", "t": 4.2},
		{"do": "sync"},
		{"do": "face", "who": "player", "dir": Vector2.DOWN},
		{"do": "say", "pages": [
			CharacterArt.page("As barreiras seguraram o óleo! A equipe já está retirando os tambores da oficina. E vamos abrir um ecoponto na vila: resíduo perigoso nunca mais vai para debaixo da terra.", "carlos", "happy"),
			CharacterArt.page("A chuva limpa agora corre pela rede até os canteiros. A mata faz o resto. Você investigou, conteve e recuperou. Obrigada!", "lia", "happy"),
		]},
	]

func _start_investigation() -> void:
	recovery.begin()
	lia_position = CAMP
	_update_hud()
	_toast("Investigue: colete amostras nas estacas do córrego, a leste. J abre o laudo.")

# --- Interações ------------------------------------------------------------------------
func _interaction_candidates() -> Array:
	var options: Array = [{"id": "lia", "position": lia_position, "label": "Conversar com Lia"}, {"id": "return", "position": Vector2(440, 690), "label": "Voltar à vila"}]
	match recovery.stage:
		RestorationTask.Stage.INVESTIGATE:
			for i in RestorationTask.SAMPLE_Y.size():
				if not recovery.sampled.has(i):
					options.append({"id": "sample:%d" % i, "position": _sample_point(i), "label": "Coletar amostra %d" % (i + 1)})
			for suspect in RestorationTask.SUSPECTS:
				options.append({"id": "suspect:" + suspect, "position": RestorationWorld.SUSPECT_POINTS[suspect], "label": "Examinar: " + RestorationTask.SUSPECT_NAMES[suspect]})
			if recovery.strips == 0:
				options.append({"id": "strips", "position": RestorationWorld.STRIP_POINT, "label": "Pegar tiras de teste no abrigo"})
		RestorationTask.Stage.CONTAIN:
			if not recovery.valve_closed:
				options.append({"id": "valve", "position": RestorationWorld.SUSPECT_POINTS.cano, "label": "Fechar o registro do cano"})
			for i in RestorationTask.BARRIER_COUNT:
				if not recovery.barriers.has(i):
					options.append({"id": "barrier:%d" % i, "position": RestorationWorld.BARRIER_POINTS[i], "label": "Instalar barreira absorvente %d" % (i + 1)})
		RestorationTask.Stage.CLEAN:
			for id in DEBRIS_POSITIONS:
				if not recovery.cleared.has(id):
					options.append({"id": id, "position": DEBRIS_POSITIONS[id], "label": "Separar resíduos e reaproveitar mangueira"})
	if recovery.stage >= RestorationTask.Stage.REPAIR:
		var cistern_label := "Consertar filtro" if recovery.stage == RestorationTask.Stage.REPAIR else "Projetar irrigação" if recovery.stage == RestorationTask.Stage.DESIGN else "Encher regador"
		options.append({"id": "cistern", "position": RestorationWorld.CISTERN + Vector2(0, 52), "label": cistern_label})
	if recovery.stage == RestorationTask.Stage.PLANT:
		for i in range(RestorationWorld.GARDENS.size()):
			if not recovery.planted.has(i):
				options.append({"id": "garden:%d" % i, "position": RestorationWorld.GARDENS[i] + Vector2(0, 54), "label": _garden_label(i)})
	return options

## Beira d'água do córrego na altura `y`: amostra e barreira são feitas ajoelhado na
## margem, de frente para a água (o FieldAction para o jogador a alguns px, em terra).
func _bank_point(y: float) -> Vector2:
	var span: Vector2 = (world as RestorationWorld).stream_shape.span_at(y)
	return Vector2(span.x, y) if span != Vector2.ZERO else Vector2(RestorationWorld.SAMPLE_X + 21, y)

## Centro do volante do registro fixo junto ao cano (RestorationWorld.VALVE_WHEEL quando
## existir; senão o ponto onde o registro é desenhado hoje, cano + (-30, -16)).
static func valve_wheel() -> Vector2:
	var constants: Dictionary = (RestorationWorld as Script).get_script_constant_map()
	return constants.get("VALVE_WHEEL", RestorationWorld.SUSPECT_POINTS.cano + Vector2(-30, -16))

func _sample_point(index: int) -> Vector2:
	return Vector2(RestorationWorld.SAMPLE_X, RestorationTask.SAMPLE_Y[index])

func _interaction_revision() -> int:
	return hash([recovery.stage, recovery.sampled.size(), recovery.strips, recovery.valve_closed, recovery.barriers.size(), recovery.cleared.size(), recovery.planted.size(), recovery.prepared.size(), recovery.sown.size(), recovery.water, lia_position])

func interact() -> void:
	if cutscene_active() or field_action.active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var object := nearest_interaction()
	if object.is_empty():
		return
	var id: String = object.id
	if villagers != null and villagers.owns(id):
		villagers.interact(object)
		return
	if id == "lia":
		_talk_to_lia()
	elif id.begins_with("sample:"):
		var index := int(id.get_slice(":", 1))
		if recovery.strips <= 0:
			_toast("Sem tiras de teste. Pegue mais no abrigo de campo, a oeste (isso pesa na avaliação).")
		else:
			_start_action("sample", _bank_point(object.position.y), _open_sampler.bind(index))
	elif id.begins_with("suspect:"):
		_examine_suspect(id.get_slice(":", 1))
	elif id == "strips":
		if recovery.refill_strips():
			_chime(600)
			_update_hud()
			_toast("+%d tiras de teste. Use-as com cuidado." % RestorationTask.REFILL_STRIPS)
	elif id == "valve":
		_start_action("valve", valve_wheel(), _close_valve)
	elif id.begins_with("barrier:"):
		_start_action("barrier", _bank_point(object.position.y), _place_barrier.bind(int(id.get_slice(":", 1))))
	elif RestorationTask.DEBRIS.has(id):
		_start_action("salvage", object.position, _collect_debris.bind(id))
	elif id == "cistern":
		if recovery.stage == RestorationTask.Stage.REPAIR:
			_start_action("filter", RestorationWorld.CISTERN + Vector2(0, 10), _repair_cistern)
		elif recovery.stage == RestorationTask.Stage.DESIGN:
			var irrigation := IrrigationPlanner.new()
			irrigation.recovery = recovery
			planner = irrigation
			planner.constructed.connect(_install_irrigation)
			planner.cancelled.connect(_close_planner)
			hud.add_child(planner)
		elif recovery.cistern_repaired and recovery.water < 2:
			_start_action("fill", object.position, _refill_can)
		else: _toast("O regador já está cheio.")
	elif id.begins_with("garden:"):
		var index := int(id.get_slice(":", 1))
		if not recovery.prepared.has(index):
			_start_action("dig", RestorationWorld.GARDENS[index], _prepare_bed.bind(index))
		elif not recovery.sown.has(index):
			_choose_seed(index)
		elif recovery.water <= 0:
			_toast("Regador vazio. Reabasteça na torneira da cisterna.")
		else:
			_start_action("water", RestorationWorld.GARDENS[index], _water_bed.bind(index))
	elif id == "return":
		GameState.enter_chapter(1, true)

func _talk_to_lia() -> void:
	match recovery.stage:
		RestorationTask.Stage.BRIEFING:
			play_cutscene(_intro_scene(), _start_investigation)
		RestorationTask.Stage.REPORT:
			play_cutscene(_storm_scene(), _complete_chapter)
		RestorationTask.Stage.INVESTIGATE:
			var hint := "Comece pelo meio do córrego: uma leitura no meio corta o problema pela metade. Depois teste acima ou abaixo." if recovery.sampled.is_empty() else "Procure duas leituras vizinhas: uma limpa e a seguinte contaminada. A fonte está entre elas."
			_begin_dialogue([CharacterArt.page(hint, "lia", "thinking")])
		RestorationTask.Stage.CONTAIN:
			_begin_dialogue([CharacterArt.page("Registro primeiro, depois as barreiras abaixo do cano. Elas seguram o óleo e deixam a água passar.", "lia", "worried")])
		RestorationTask.Stage.DESIGN:
			_begin_dialogue([CharacterArt.page("Cuidado: a rota que gasta menos mangueira deixa a água fraca nos canteiros distantes. Às vezes dois troncos funcionam melhor que um ramal longo.", "lia", "thinking")])
		_:
			_begin_dialogue([CharacterArt.page(recovery.objective(), "lia", "thinking" if recovery.stage != RestorationTask.Stage.COMPLETE else "happy")])

# --- Coleta de amostra: minijogo (scripts/ui/sample_minigame.gd) ----------------------
## Abre a janela da coleta. Nada é gasto até a tira ser mergulhada (_record_sample).
func _open_sampler(index: int) -> void:
	if is_instance_valid(modal) or recovery.stage != RestorationTask.Stage.INVESTIGATE or recovery.sampled.has(index) or recovery.strips <= 0:
		return
	var window := EcoTheme.wood_window(hud, "Coleta — estaca %d" % (index + 1), 620)
	modal = window.root
	modal_kind = "sample"
	modal_column = window.column
	modal_body = null
	sampler = SampleMinigame.new().setup(index, _record_sample.bind(index))
	window.column.add_child(sampler)
	sampler.missed.connect(func(_zone: String) -> void: _chime(196))
	sampler.filled.connect(func() -> void: _chime(660))
	sampler.finished.connect(_finish_sampler.bind(index))
	sampler.cancelled.connect(_cancel_sampler)
	AudioManager.set_calm(true)
	_hold_sample_pose(true)

## Tira mergulhada: mesma regra de antes (gasta 1 tira e devolve a leitura).
func _record_sample(index: int) -> int:
	var value := recovery.sample(index)
	if value < 0:
		return -1
	_chime(760 if RestorationTask.is_clean(value) else 300)
	_sync_stakes()
	_update_hud()
	return value

func _finish_sampler(value: int, index: int) -> void:
	_close_sampler()
	if value >= 0:
		_announce_sample(index, value)

func _cancel_sampler() -> void:
	_close_sampler()
	_toast("Coleta cancelada. Nenhuma tira foi gasta.")

func _close_sampler() -> void:
	sampler = null
	_hold_sample_pose(false)
	if modal_kind == "sample":
		_close_modal()

## Fechar a janela por fora (Esc do jogo, pausa) equivale a cancelar/terminar a coleta.
func _close_modal() -> void:
	if modal_kind == "sample" and is_instance_valid(sampler) and not sampler.done:
		if not sampler.can_cancel():
			sampler.phase = SampleMinigame.Phase.RESULT
		sampler.escape()
		return
	super._close_modal()

## Gancho isolado para a pose de coleta do personagem enquanto a janela está aberta
## (o worker de animação expõe field_action.hold("sample")/release()).
func _hold_sample_pose(on: bool) -> void:
	if on and field_action.has_method("hold"):
		field_action.call("hold", "sample")
	elif not on and field_action.has_method("release"):
		field_action.call("release")

func _announce_sample(index: int, value: int) -> void:
	var clean := RestorationTask.is_clean(value)
	_pickup_effect(player_position, "Amostra %d: %d%%" % [index + 1, value], Color("c8f0c0") if clean else Color("f2a58a"))
	_toast(("Água limpa aqui. A fonte está mais abaixo." if clean else "Contaminada! A fonte está neste trecho ou acima.") + " Tiras restantes: %d." % recovery.strips)

## Coleta direta, sem minijogo (mesmo resultado lógico): usada por testes e capturas.
func _take_sample(index: int) -> void:
	var value := _record_sample(index)
	if value >= 0:
		_announce_sample(index, value)

## Estacas no mundo: leitura de cada estaca coletada (plaquinha e fita de estado).
func _sync_stakes() -> void:
	var clearing := world as RestorationWorld
	var readings := {}
	for i in recovery.sampled:
		readings[i] = RestorationTask.reading(i)
	clearing.sample_readings = readings
	world.queue_redraw()

func _examine_suspect(suspect: String) -> void:
	var evidence := "Provas: há uma amostra limpa logo acima e uma contaminada logo abaixo." if recovery.has_evidence(suspect) else "Provas: ainda faltam amostras que cerquem este ponto."
	_show_modal(RestorationTask.SUSPECT_NAMES[suspect], SUSPECT_TEXT[suspect] + "\n\n" + evidence + "\n\nRegistrar a fonte errada pesa na sua avaliação.", [["Registrar como fonte da poluição", _accuse.bind(suspect)], ["Continuar investigando", _close_modal]], "suspect")

func _accuse(suspect: String) -> void:
	_close_modal()
	match recovery.accuse(suspect):
		"confirmed":
			_update_hud()
			award_health("fonte_encontrada")
			play_cutscene(_discovery_scene(), func() -> void: _toast(recovery.objective()))
		"no_evidence":
			_begin_dialogue([CharacterArt.page("Pode até ser aqui, mas precisamos provar: uma amostra limpa acima e uma contaminada logo abaixo, sem outro suspeito no meio.", "lia", "thinking")])
		"wrong":
			_update_hud()
			var reason := "Os tambores estão lacrados, e a água logo abaixo deles ainda chega limpa." if suspect == "tambores" else "Os pneus são feios, mas a água já chega contaminada antes deles. A fonte está mais acima."
			_begin_dialogue([CharacterArt.page("Registramos errado... " + reason + " Confie nas amostras, não na aparência.", "lia", "worried")])

func _close_valve() -> void:
	if recovery.close_valve():
		stream_fx.set_meta("leak", false)
		_after_containment_step("Registro fechado. O cano parou de despejar óleo.")

func _place_barrier(index: int) -> void:
	if recovery.place_barrier(index):
		_after_containment_step("Barreira absorvente instalada no córrego.")

func _after_containment_step(message: String) -> void:
	_chime(700)
	var clearing := world as RestorationWorld
	clearing.valve_closed = recovery.valve_closed
	clearing.barriers_placed.assign(recovery.barriers)
	world.queue_redraw()
	_update_hud()
	if recovery.stage == RestorationTask.Stage.CLEAN:
		award_health("vazamento_contido")
		play_cutscene([
			{"do": "cam", "to": Vector2(2120, 900), "zoom": 1.5, "t": 1.6},
			{"do": "tween", "from": 1.0, "to": 0.45, "t": 2.4, "fn": func(value: float) -> void:
				clearing.pollution = value
				world.queue_redraw()},
			{"do": "say", "pages": [CharacterArt.page("Vazamento contido! A água ainda está turva, mas parou de piorar. Agora a clareira: separe os resíduos. Tem muita mangueira boa no meio desse lixo.", "lia", "happy")]},
			{"do": "tint", "color": STAGE_LIGHT[RestorationTask.Stage.CLEAN], "t": 1.0, "wait": false},
			{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.4},
		], func() -> void: _toast(recovery.objective()))
	else:
		_toast(message + " " + recovery.objective())

func _complete_chapter() -> void:
	if not recovery.finish():
		return
	GameState.restoration_completed = true
	if persist_progress:
		GameState.save_game()
	award_health("clareira_irrigada")
	_sync_world()
	set_world_tint(STAGE_LIGHT[RestorationTask.Stage.COMPLETE])
	_update_hud()
	_finish()

func _install_irrigation(cells: Array) -> void:
	if recovery.install(cells):
		_close_planner()
		_sync_world()
		_chime(820)
		set_world_tint(STAGE_LIGHT[recovery.stage])
		_toast("Água nos quatro canteiros! Agora prepare, plante e regue cada um.")

func _close_planner() -> void:
	super._close_planner()
	_update_hud()

func _process(delta: float) -> void:
	super._process(delta)
	_sync_debris()
	fx_time += delta
	fx_clock += delta
	if fx_clock > 0.08:
		fx_clock = 0
		stream_fx.queue_redraw()
	var signature := _interaction_revision()
	if not actors.has_meta("recovery") or actors.get_meta("recovery") != signature:
		actors.set_meta("recovery", signature)
		actors.queue_redraw()

func _sync_debris() -> void:
	for id in debris_visuals:
		var lifting: bool = field_action.item_lifted() and field_action.kind == "salvage" and field_action.target == DEBRIS_POSITIONS[id]
		debris_visuals[id].visible = not recovery.cleared.has(id) and not lifting

func _collect_debris(id: String) -> void:
	if recovery.collect(id):
		_pickup_effect(player_position, "+%d mangueira" % RestorationTask.DEBRIS[id], Color("c9edf0"))
		_toast(recovery.objective())
		_update_hud()
		if recovery.cleared.size() == RestorationTask.DEBRIS.size():
			award_health("clareira_limpa")

func _repair_cistern() -> void:
	if recovery.repair_cistern():
		_sync_world()
		_update_hud()
		_toast("Filtro reparado. A pressão alcança %d passos por ramal." % RestorationTask.PRESSURE_LIMIT)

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
	modal_column.add_theme_constant_override("separation", 7)
	for child in modal_column.get_children():
		if child is Button:
			child.custom_minimum_size.y = 36
			if child.text in RestorationTask.SPECIES:
				_add_seed_icon(child, child.text)

const SEED_ICON_HEIGHT := 50.0
const SEED_ICON_SCALE := 1.0

## Ícone da muda (mesmo desenho do canteiro) à esquerda do botão da espécie.
func _add_seed_icon(button: Button, species: String) -> void:
	button.custom_minimum_size.y = SEED_ICON_HEIGHT
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBox
		style.content_margin_left = 64
		button.add_theme_stylebox_override(state, style)
	var icon := Control.new()
	icon.name = "SeedIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = Vector2(32, SEED_ICON_HEIGHT - 5)
	icon.draw.connect(func() -> void:
		icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * SEED_ICON_SCALE)
		WorldProps.draw_seedling(icon, species, "recovered", 0.67, 0)
		icon.draw_set_transform(Vector2.ZERO))
	button.add_child(icon)

func _seed_button(species: String) -> Button:
	if not is_instance_valid(modal_column):
		return null
	for child in modal_column.get_children():
		if child is Button and child.text == species:
			return child
	return null

func _select_seed(index: int, species: String) -> void:
	var button := _seed_button(species)
	if species != RestorationTask.SPECIES[index]:
		# Erro: botão vermelho com X, card treme, explicação em vermelho; a muda não é gasta.
		if is_instance_valid(modal_body):
			# Mesmo tamanho de fonte e quebra por palavra do texto normal; a área do texto
			# guarda a altura que já tinha, então o card não encolhe nem pula (só cresce,
			# se a explicação precisar de mais linhas).
			var font_size := modal_body.get_theme_font_size("font_size")
			modal_body.custom_minimum_size.y = maxf(modal_body.custom_minimum_size.y, modal_body.size.y)
			modal_body.text = "Escolha incompatível.\nEste canteiro é: " + RestorationTask.SOILS[index] + ".\n\nIpê: seco. Ingá: úmido.\nEmbaúba: degradado. Aroeira: pedregoso."
			modal_body.add_theme_font_size_override("font_size", font_size)
			modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			modal_body.clip_text = false
			modal_body.add_theme_color_override("font_color", EcoTheme.ERROR_INK)
		if button != null:
			EcoTheme.flag_button(button, false, 1.0)
		if is_instance_valid(modal):
			EcoTheme.shake(modal.get_child(1), 8.0, 0.35)
		_chime(196)
		return
	# Acerto: destaque verde no botão enquanto o modal se fecha e o plantio começa.
	if button != null:
		EcoTheme.flag_button(button, true, 0.6)
	_chime(784)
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
		if recovery.stage == RestorationTask.Stage.REPORT:
			play_cutscene([{"do": "tint", "color": STAGE_LIGHT[RestorationTask.Stage.REPORT], "t": 2.0}, {"do": "shake", "t": 0.5, "amp": 3.0}, {"do": "sfx", "freq": 110}], func() -> void: _toast("Um trovão ao longe. Volte até a Lia, na entrada."))
		else:
			_toast(recovery.objective())

func _sync_beds() -> void:
	var clearing := world as RestorationWorld
	clearing.prepared_beds.assign(recovery.prepared)
	clearing.sown_beds.assign(recovery.sown)
	clearing.recovered.assign(recovery.planted)
	world.queue_redraw()
	_update_hud()

func _update_hud() -> void:
	task.planks = recovery.hose
	if persist_progress:
		GameState.restoration_progress = recovery.snapshot()
		GameState.save_game()
	game_hud.set_objective(recovery.objective())
	backpack_button.visible = true
	game_hud.set_progress(_hud_progress())
	match recovery.stage:
		RestorationTask.Stage.BRIEFING, RestorationTask.Stage.INVESTIGATE:
			inventory_label.text = "Tiras de teste: %d   Amostras: %d/6" % [recovery.strips, recovery.sampled.size()]
		RestorationTask.Stage.CONTAIN:
			inventory_label.text = "Registro: %s   Barreiras: %d/2" % ["fechado" if recovery.valve_closed else "aberto", recovery.barriers.size()]
		_:
			inventory_label.text = "Mangueira: %d   Regador: %d/2" % [recovery.hose, recovery.water]

func _hud_progress() -> Array:
	match recovery.stage:
		RestorationTask.Stage.BRIEFING, RestorationTask.Stage.INVESTIGATE:
			return [["strips", str(recovery.strips)], ["sample", "%d/6" % recovery.sampled.size()]]
		RestorationTask.Stage.CONTAIN:
			return [["valve", "fechado" if recovery.valve_closed else "aberto"], ["barrier", "%d/2" % recovery.barriers.size()]]
		RestorationTask.Stage.CLEAN:
			return [["debris", "%d/6" % recovery.cleared.size()], ["hose", str(recovery.hose)]]
		RestorationTask.Stage.REPAIR, RestorationTask.Stage.DESIGN:
			return [["hose", str(recovery.hose)], ["can", "%d/2" % recovery.water]]
	return [["garden", "%d/4" % recovery.planted.size()], ["hose", str(recovery.hose)], ["can", "%d/2" % recovery.water]]

# --- Seta de objetivo (Missão 2) -------------------------------------------------------
func _objective_ids() -> Array:
	var ids: Array = []
	match recovery.stage:
		RestorationTask.Stage.BRIEFING, RestorationTask.Stage.REPORT:
			ids.append("lia")
		RestorationTask.Stage.INVESTIGATE:
			# Com a fonte cercada pelas amostras, o próximo passo é registrar o cano.
			if recovery.has_evidence(RestorationTask.SOURCE_SUSPECT):
				ids.append("suspect:" + RestorationTask.SOURCE_SUSPECT)
			elif recovery.strips == 0:
				ids.append("strips")
			else:
				# A seta sugere a ordem numérica (estaca 1 primeiro, depois a próxima não
				# coletada), não a mais próxima. Coletar fora de ordem continua permitido.
				for i in RestorationTask.SAMPLE_Y.size():
					if not recovery.sampled.has(i):
						ids.append("sample:%d" % i)
						break
		RestorationTask.Stage.CONTAIN:
			if not recovery.valve_closed:
				ids.append("valve")
			else:
				for i in RestorationTask.BARRIER_COUNT:
					if not recovery.barriers.has(i): ids.append("barrier:%d" % i)
		RestorationTask.Stage.CLEAN:
			for id in DEBRIS_POSITIONS:
				if not recovery.cleared.has(id): ids.append(id)
		RestorationTask.Stage.REPAIR, RestorationTask.Stage.DESIGN:
			ids.append("cistern")
		RestorationTask.Stage.PLANT:
			# Canteiro já semeado e regador vazio: primeiro reabastecer na cisterna.
			for i in RestorationWorld.GARDENS.size():
				if recovery.planted.has(i):
					continue
				if recovery.sown.has(i) and recovery.water <= 0:
					if not ids.has("cistern"): ids.append("cistern")
				else:
					ids.append("garden:%d" % i)
	return ids

func _objective_style(id: String) -> Dictionary:
	if id.begins_with("sample:"): return {"icon": "sample", "anchor": Vector2(16, -26)}
	if id.begins_with("suspect:"): return {"icon": "inspect"}
	if id.begins_with("barrier:"): return {"icon": "barrier"}
	if id.begins_with("garden:"):
		var bed := int(id.get_slice(":", 1))
		return {"icon": "can" if recovery.sown.has(bed) else "garden", "anchor": Vector2(0, -54)}
	if DEBRIS_POSITIONS.has(id): return {"icon": "debris"}
	match id:
		"strips": return {"icon": "strips"}
		"valve": return {"icon": "valve"}
		"cistern": return {"icon": "tap" if recovery.stage == RestorationTask.Stage.PLANT else "cistern", "anchor": Vector2(0, -90)}
	return super._objective_style(id)

func _draw_actors() -> void:
	for id in DEBRIS_POSITIONS:
		if recovery.cleared.has(id):
			continue
		var point: Vector2 = DEBRIS_POSITIONS[id]
		if recovery.stage == RestorationTask.Stage.CLEAN:
			_marker(point, "Reaproveitar")
	if recovery.stage == RestorationTask.Stage.INVESTIGATE:
		# A leitura fica numa plaquinha presa à própria estaca (RestorationWorld).
		for i in RestorationTask.SAMPLE_Y.size():
			if not recovery.sampled.has(i):
				_marker(_sample_point(i) + Vector2(16, -26), "Amostra %d" % (i + 1))
		if recovery.strips == 0:
			_marker(RestorationWorld.STRIP_POINT, "Tiras")
	elif recovery.stage == RestorationTask.Stage.CONTAIN:
		if not recovery.valve_closed: _marker(RestorationWorld.SUSPECT_POINTS.cano, "Registro")
		for i in RestorationTask.BARRIER_COUNT:
			if not recovery.barriers.has(i): _marker(RestorationWorld.BARRIER_POINTS[i], "Barreira %d" % (i + 1))
	if recovery.stage in [RestorationTask.Stage.BRIEFING, RestorationTask.Stage.REPORT]:
		_marker(lia_position + Vector2(0, -33), "Lia")
	elif recovery.stage in [RestorationTask.Stage.REPAIR, RestorationTask.Stage.DESIGN]:
		_marker(RestorationWorld.CISTERN + Vector2(0, -38), "Reparar" if recovery.stage == RestorationTask.Stage.REPAIR else "Irrigar", "cistern")
	elif recovery.stage == RestorationTask.Stage.PLANT:
		if recovery.water == 0:
			_marker(RestorationWorld.CISTERN, "Reabastecer", "cistern")
		for i in range(RestorationWorld.GARDENS.size()):
			if not recovery.planted.has(i):
				_marker(RestorationWorld.GARDENS[i], _garden_label(i), "garden:%d" % i)
	# O aviso "E" acima do jogador agora é o balão de interação do HUD (GameHud).

func _draw_stream_fx() -> void:
	var clearing := world as RestorationWorld
	var reaches: Array = RestorationWorld.STREAMS + [RestorationWorld.WETLAND]
	for reach: Rect2 in reaches:
		for i in range(ceili(reach.size.y / 20.0)):
			var y := reach.position.y + fposmod(i * 22.0 + fx_time * 38.0, reach.size.y - 3.0)
			var dirty := clearing.pollution_at(y)
			var x := reach.position.x + 4.0 + fposmod(i * 29.0, reach.size.x - 23.0)
			var ripple := Color("a9dcdd").lerp(Color("a9a579"), dirty)
			var length := 15.0 + float(i % 3) * 3.0
			stream_fx.draw_line(Vector2(x, y), Vector2(x + length, y), ripple, 2)
			if reach == RestorationWorld.WETLAND and i % 2 == 0:
				stream_fx.draw_line(Vector2(x + 4, y + 3), Vector2(x + length - 2, y + 3), ripple.darkened(0.22), 1)
			if dirty > 0.08 and i % 3 == 1:
				var film := Color(0.22, 0.16, 0.22, 0.64 * dirty)
				stream_fx.draw_rect(Rect2(x, y, 14, 4), film)
				stream_fx.draw_rect(Rect2(x + 5, y - 1, 7, 2), Color(0.61, 0.58, 0.37, 0.6 * dirty))
	if stream_fx.get_meta("leak", false) or (recovery.source_found and not recovery.valve_closed):
		var mouth: Vector2 = RestorationWorld.SUSPECT_POINTS.cano + Vector2(36, -4)
		for i in range(10):
			var t := fmod(fx_time * 0.9 + i * 0.1, 1.0)
			stream_fx.draw_rect(Rect2(mouth + Vector2(4 + t * 18 + sin(i) * 3, t * 70), Vector2(5, 5)), Color(0.12, 0.10, 0.08, 0.85 * (1.0 - t)))

func _inventory() -> void:
	if field_action.active or cutscene_active():
		return
	super._inventory()
	if is_instance_valid(modal):
		_replace_material_label(modal)
		if recovery.stage == RestorationTask.Stage.COMPLETE:
			var reward := EcoTheme.label("Kit de irrigação conquistado", 18, EcoTheme.BROWN_INK)
			modal_column.add_child(reward)
			modal_column.move_child(reward, 0)

func _replace_material_label(node: Node) -> void:
	if node is Label:
		if node.text == "Tábuas": node.text = "Mangueira"
		elif node.text.ends_with("disponíveis"): node.text = "%d trecho%s" % [recovery.hose, "" if recovery.hose == 1 else "s"]
		elif node.text == "Madeira para a passagem.": node.text = "Leva água até os canteiros."
	for child in node.get_children():
		_replace_material_label(child)

func _finish() -> void:
	var stars := recovery.rating()
	var star_line := "★".repeat(stars) + "☆".repeat(3 - stars)
	var notes := "Tiras extras: %s\nRegistros errados: %d\nTestes da rede: %d" % ["nenhuma" if recovery.strip_refills == 0 else str(recovery.strip_refills * RestorationTask.REFILL_STRIPS), recovery.wrong_accusations, recovery.design_tests]
	_show_modal("Águas Turvas  " + star_line, "Fonte da poluição encontrada e contida\n6 depósitos de resíduos separados\n4 canteiros irrigados sem cortar raízes\n\n" + notes + "\n\n3 estrelas: sem tiras extras, sem registro errado e até 3 testes da rede.\n\n" + _health_line(), [["Explorar a clareira", _close_modal], ["Voltar à vila", _return_to_village], ["Menu", _menu]], "complete")

func _return_to_village() -> void:
	GameState.enter_chapter(1, true)

func _restart() -> void:
	GameState.restoration_progress = {}
	if persist_progress:
		GameState.save_game()
	get_tree().reload_current_scene()

func _tool_inventory_entry() -> Array:
	return ["Regador", "%d/2 regas" % recovery.water, "Reabasteça na cisterna.", 3, true]

func _draw_item_icon(canvas: Control, kind: int, available: bool) -> void:
	if kind == 3:
		canvas.draw_set_transform(Vector2(canvas.size.x * 0.5 - 9, 30), 0.2, Vector2.ONE * 1.8)
		WorldProps.draw_tool(canvas, "water")
		canvas.draw_set_transform(Vector2.ZERO)
		return
	if kind != 1:
		super._draw_item_icon(canvas, kind, available)
		return
	var center := Vector2(canvas.size.x / 2, 36)
	var color := Color("3e7180") if available else Color("909c91")
	canvas.draw_arc(center, 24, 0, TAU, 24, color, 5)
	canvas.draw_arc(center, 15, 0, TAU, 24, color, 4)
	canvas.draw_line(center + Vector2(24, 0), center + Vector2(31, 20), color, 5)

func _phase_hint() -> String:
	match recovery.stage:
		RestorationTask.Stage.BRIEFING: return "Fale com a Lia no abrigo da entrada."
		RestorationTask.Stage.INVESTIGATE: return "Compare as estacas 4 e 2. A água fica contaminada entre essas duas estacas. Depois examine o registro do cano na margem e indique o cano como origem."
		RestorationTask.Stage.CONTAIN: return "Feche o registro perto do cano. Depois coloque uma barreira em cada ponto indicado no mapa, ao norte e ao sul do brejo."
		RestorationTask.Stage.CLEAN: return "Use M para achar os depósitos de resíduos. Recolha os seis para conseguir mangueira."
		RestorationTask.Stage.REPAIR: return "Vá até a cisterna ao lado do abrigo e conserte o filtro."
		RestorationTask.Stage.DESIGN: return "Abra a cisterna. Mantenha os ramais diretos para preservar pressão e use Dica da rede no painel para realçar um traçado aprovado."
		RestorationTask.Stage.PLANT: return "Use ipê no solo seco, ingá no úmido, embaúba no degradado e aroeira no pedregoso. Se o regador esvaziar, encha na cisterna."
		RestorationTask.Stage.REPORT: return "Volte ao abrigo e fale com Lia antes do temporal."
		_: return "A clareira está recuperada. Converse com Lia para ver o desfecho."

func _journal_text() -> String:
	match recovery.stage:
		RestorationTask.Stage.BRIEFING, RestorationTask.Stage.INVESTIGATE:
			return recovery.objective() + "\n\nLaudo do córrego, da nascente para baixo. Água limpa: abaixo de %d%%." % RestorationTask.CLEAN_LIMIT
		RestorationTask.Stage.CONTAIN:
			return recovery.objective() + "\n\nFonte: cano de drenagem da oficina fechada.\nRegistro: %s\nBarreiras: %d/2" % ["fechado" if recovery.valve_closed else "aberto", recovery.barriers.size()]
	return recovery.objective() + "\n\nResíduos: %d/6\nCanteiros preparados: %d/4\nMudas plantadas: %d/4\nCanteiros regados: %d/4\nRegador: %d/2\n\nIpê: sol e solo seco. Ingá: umidade. Embaúba: área degradada. Aroeira: pedras.\nRede: até %d passos até cada canteiro; pedras custam 2 trechos; solo contaminado bloqueia." % [recovery.cleared.size(), recovery.prepared.size(), recovery.sown.size(), recovery.planted.size(), recovery.water, RestorationTask.PRESSURE_LIMIT]

func _pause_progress() -> Array:
	match recovery.stage:
		RestorationTask.Stage.BRIEFING, RestorationTask.Stage.INVESTIGATE:
			return ["Tiras de teste: %d" % recovery.strips, "Amostras: %d/6" % recovery.sampled.size()]
		RestorationTask.Stage.CONTAIN:
			return ["Registro: %s" % ("fechado" if recovery.valve_closed else "aberto"), "Barreiras: %d/2" % recovery.barriers.size()]
	return ["Resíduos: %d/6" % recovery.cleared.size(), "Mudas plantadas: %d/4" % recovery.sown.size(), "Canteiros regados: %d/4" % recovery.planted.size()]

func _open_journal() -> void:
	if cutscene_active() or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty(): return
	super._open_journal()
	if recovery.stage > RestorationTask.Stage.INVESTIGATE or not is_instance_valid(modal):
		return
	# Laudo visual: o córrego de cima para baixo, com leituras e suspeitos na mesma escala.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(540, 296)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_column.add_child(holder)
	modal_column.move_child(holder, modal_body.get_index() + 1)
	var chart := Control.new()
	chart.name = "Laudo"
	EcoTheme.place(chart, Rect2(0, 14, 540, 280))
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(chart)
	chart.draw.connect(_draw_report.bind(chart))

func _draw_report(chart: Control) -> void:
	var top := 140.0
	var bottom := 1450.0
	chart.draw_rect(Rect2(236, 4, 22, 270), Color("7aa9b5"))
	chart.draw_string(EcoTheme.FONT, Vector2(222, 0), "nascente", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, EcoTheme.MUTED)
	for i in RestorationTask.SAMPLE_Y.size():
		var y := 14.0 + (float(RestorationTask.SAMPLE_Y[i]) - top) / (bottom - top) * 250.0
		chart.draw_line(Vector2(206, y), Vector2(236, y), Color("8b6b47"), 2)
		var text := "?"
		var color := Color("e7e2c8")
		if recovery.sampled.has(i):
			var value := RestorationTask.reading(i)
			text = "%d%%" % value
			color = Color("cfeac4") if RestorationTask.is_clean(value) else Color("f0b9a4")
		chart.draw_style_box(EcoTheme.panel(color, 4), Rect2(92, y - 11, 110, 22))
		chart.draw_string(EcoTheme.FONT, Vector2(98, y + 5), "Estaca %d   %s" % [i + 1, text], HORIZONTAL_ALIGNMENT_LEFT, 100, 13, EcoTheme.INK)
	for suspect in RestorationTask.SUSPECTS:
		var y := 14.0 + (float(RestorationTask.SUSPECTS[suspect]) - top) / (bottom - top) * 250.0
		chart.draw_line(Vector2(258, y), Vector2(280, y), Color("b0583f"), 2)
		chart.draw_circle(Vector2(286, y), 5, Color("b0583f"))
		chart.draw_string(EcoTheme.FONT, Vector2(296, y + 5), RestorationTask.SUSPECT_NAMES[suspect], HORIZONTAL_ALIGNMENT_LEFT, 230, 14, EcoTheme.INK)

func _map_name(id: String) -> String:
	if id.begins_with("sample:"): return "Estaca " + str(int(id.get_slice(":", 1)) + 1)
	if id.begins_with("suspect:"): return ""
	if id.begins_with("barrier:"): return "Barreira"
	if id == "valve": return "Registro"
	if id == "strips": return "Tiras"
	return super._map_name(id)

func _garden_label(index: int) -> String:
	if not recovery.prepared.has(index): return "Preparar canteiro %d" % (index + 1)
	if not recovery.sown.has(index): return "Escolher muda %d" % (index + 1)
	return "Regar canteiro %d" % (index + 1)
