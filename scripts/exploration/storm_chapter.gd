extends "res://scripts/exploration/exploration.gd"
## Capítulo 3 — A Grande Chuva (encerramento). A Vila do Ipê sob o temporal:
## abrigo (grafo), ecoponto (transporte), drenagem (grade), encosta (espécies) e a
## ponte, seguidos da festa, do resumo da jornada, do epílogo e dos créditos.
## Regras em StormTask; design em docs/capitulo3.md.
const MURAL := Vector2(404, 912)
const BOARD := VillageWorld.BOARD_POSITION
const BRIDGE_POINT := Vector2(944, 546)
const REPAIR_POINT := Vector2(1030, 544)
const SLOPE_AREA := Rect2(474, 200, 150, 96)
const PRACA := Vector2(276, 540)
const DOOR_SANDBAGS := [Vector2(264, 384), Vector2(744, 372), Vector2(232, 904)]
const BUNTING_POLES := [Vector2(196, 490), Vector2(348, 490), Vector2(196, 604), Vector2(348, 604)]
## Onde a Lia espera em cada etapa.
const LIA_SPOTS := {
	StormTask.Stage.BRIEFING: Vector2(540, 510),
	StormTask.Stage.SHELTER: Vector2(468, 936),
	StormTask.Stage.ECOPOINT: Vector2(770, 772),
	StormTask.Stage.DRAINAGE: Vector2(850, 524),
	StormTask.Stage.SLOPE: Vector2(430, 380),
	StormTask.Stage.BRIDGE: Vector2(912, 560),
	StormTask.Stage.FINALE: Vector2(912, 560),
	StormTask.Stage.COMPLETE: Vector2(300, 548),
}
## Chuva por etapa: intensidade (−1 = céu limpo) e luz do mundo.
const WEATHER := {
	StormTask.Stage.BRIEFING: 0.35, StormTask.Stage.SHELTER: 0.5, StormTask.Stage.ECOPOINT: 0.6,
	StormTask.Stage.DRAINAGE: 0.7, StormTask.Stage.SLOPE: 0.8, StormTask.Stage.BRIDGE: 1.0,
	StormTask.Stage.FINALE: 1.0, StormTask.Stage.COMPLETE: -1.0,
}
const STAGE_LIGHT := {
	StormTask.Stage.BRIEFING: Color(0.86, 0.88, 0.94), StormTask.Stage.SHELTER: Color(0.78, 0.81, 0.90),
	StormTask.Stage.ECOPOINT: Color(0.74, 0.78, 0.88), StormTask.Stage.DRAINAGE: Color(0.70, 0.74, 0.86),
	StormTask.Stage.SLOPE: Color(0.66, 0.70, 0.83), StormTask.Stage.BRIDGE: Color(0.58, 0.62, 0.76),
	StormTask.Stage.FINALE: Color(0.58, 0.62, 0.76), StormTask.Stage.COMPLETE: Color(1.0, 0.95, 0.85),
}
const GOLDEN := Color(1.0, 0.93, 0.80)
var storm := StormTask.new()
var minigame: Control
var barrel_nodes: Dictionary = {}
var platform_node: Node2D
var cart_node: Node2D
var mural_node: Node2D
var slope_node: Node2D
var seedling_nodes: Array = []
var fest_node: Node2D
var pole_nodes: Array = []
var bags_nodes: Array = []
var sky_layer: CanvasLayer
var sky_fx: Node2D
var ending: EndingSequence
var ending_layer: CanvasLayer
var rainbow := 0.0
var festive := false
var slope_firm := 0.0
## Carrinho de mão (PushCart): distância rodada, onde fica estacionado durante um gesto
## (carregar/descarregar) e respingos da roda nas poças.
var cart_distance := 0.0
var cart_last := Vector2.INF
var cart_park := Vector2.ZERO
var cart_park_dir := Vector2.RIGHT
var splash_node: Node2D
var splashes: Array = []
var splash_step := 0.0
var was_pushing := false
var fx_clock := 0.0
var weather_stage := -1
var last_redraw_tick := -1

func _create_world() -> VillageWorld:
	return StormWorld.new()

func _ready() -> void:
	if persist_progress:
		storm.restore(GameState.storm_progress)
		if storm.stage != StormTask.Stage.COMPLETE: GameState.storm_completed = false
	# O jogador chega equipado: mochila, kit de mudas, ferramentas e a ponte de pé.
	task.has_backpack = true
	task.has_seed_kit = true
	task.collected.assign(FirstTask.PACKS)
	task.bridge_built = true
	task.repaired_tools = true
	task.inspected.assign(["bank", "support"])
	task.planks = 2
	task.stage = FirstTask.Stage.COMPLETE
	player_position = Vector2(480, 534)
	lia_position = LIA_SPOTS[storm.stage]
	super._ready()
	world.bridge_built = true
	world.planted = true
	world.queue_redraw()
	_rebuild_props()
	# Moradores do capítulo (sem editar villagers.gd): resgate, abrigo e festa.
	villagers.queue_free()
	villagers = StormVillagers.new()
	add_child(villagers)
	villagers.setup(self, "vila")
	location_label.text = "Vila do Ipê"
	_build_storm_visuals()
	festive = storm.stage == StormTask.Stage.COMPLETE
	slope_firm = 1.0 if storm.stage > StormTask.Stage.SLOPE else 0.4 * storm.planted.size() / 4.0
	(world as StormWorld).eco_band = storm.trips
	(world as StormWorld).eco_shown = float(storm.trips)
	if storm.stage == StormTask.Stage.COMPLETE:
		# Jogo concluído: o rio já voltou ao leito e o arco-íris já se foi.
		(world as StormWorld).clear_flood()
	# Na abertura o céu ainda está limpo: a chuva começa na própria cena.
	if storm.stage != StormTask.Stage.BRIEFING:
		_apply_weather(true)
	interaction_revision = -1
	_update_hud()
	if storm.stage == StormTask.Stage.BRIEFING:
		play_cutscene(_storm_opening(), _start_shelter)
	elif storm.stage == StormTask.Stage.COMPLETE:
		_toast("VerdeVale venceu a Grande Chuva! Explore a vila e ajude os moradores.")
	else:
		_toast("Capítulo 3 — A Grande Chuva. " + storm.objective())

## Durante o temporal toca "storm_rain" quando o arquivo existir (senão, a vila com o
## arranjo calmo da chuva); depois da festa, a vila de sempre.
func _music_id() -> String:
	return "vila_spring_morning" if storm.stage == StormTask.Stage.COMPLETE else "storm_rain"

func _chapter_title() -> String:
	return "A Grande Chuva"

# --- Clima ------------------------------------------------------------------------------
func weather_level() -> float:
	return float(WEATHER.get(storm.stage, -1.0))

## Chuva visual e sonora da etapa atual (intensidade cresce até o clímax).
func _apply_weather(instant := false) -> void:
	weather_stage = storm.stage
	var level := weather_level()
	var storm_world := world as StormWorld
	if level < 0.0:
		rain_on = false
		weather.set_raining(false)
		AudioManager.set_weather("clear", -1.0, 0.0 if instant else 3.0)
		storm_world.set_flood(0.0)
		storm_world.set_agitation(0.0)
		storm_world.set_fauna(true)
		set_world_tint(STAGE_LIGHT[StormTask.Stage.COMPLETE])
		if instant: weather.settle()
		return
	rain_on = true
	weather.set_raining(true)
	weather.modulate.a = 0.55 + 0.45 * level
	_weather_audio(level, instant)
	storm_world.set_flood(clampf((level - 0.3) / 0.7, 0.0, 1.0))
	storm_world.set_agitation(level)
	storm_world.set_fauna(false)
	if not cutscene_active():
		set_world_tint(STAGE_LIGHT[storm.stage])
	if instant: weather.settle()

func _weather_audio(level: float, instant := false) -> void:
	# Chuva longa: cutoff 6000→2600 Hz e redução −3→−6 dB; trovões a partir de 0,75.
	AudioManager.set_weather("storm" if level >= 1.0 else "rain", level, 0.0 if instant else 2.5, lerpf(6000.0, 2600.0, level), lerpf(-3.0, -6.0, level), level >= 0.75)

## Passo "rain" das cenas: mantém o som da etapa (não o abafado das cutscenes antigas).
func set_rain(on: bool) -> void:
	rain_on = on
	weather.set_raining(on)
	(world as StormWorld).set_fauna(not on)
	if on:
		_weather_audio(maxf(weather_level(), 0.35))
	else:
		AudioManager.set_weather("clear", -1.0, 3.0)

## Trovão: usa AudioManager.play_thunder quando existir (outro trabalho em andamento);
## senão, o clarão com o som grave da cena. Gancho único para o merge.
func thunder(intensity := 1.0, distance := 0.2) -> void:
	rain_flash(intensity)
	if AudioManager.has_method("play_thunder"):
		AudioManager.call("play_thunder", intensity, distance)
	else:
		_chime(70.0 + 40.0 * distance)

func _thunder_step(intensity := 1.0, distance := 0.2) -> Dictionary:
	return {"do": "call", "fn": thunder.bind(intensity, distance)}

# --- Visuais do capítulo ---------------------------------------------------------------
func _build_storm_visuals() -> void:
	slope_node = _world_node(-1500, _draw_slope)
	for i in StormTask.SLOPE_POINTS.size():
		var node := _world_node(int(StormTask.SLOPE_POINTS[i].y), _draw_seedling.bind(i))
		node.position = StormTask.SLOPE_POINTS[i]
		seedling_nodes.append(node)
	mural_node = _world_node(int(MURAL.y), func() -> void: StormProps.draw_mural(mural_node, Vector2.ZERO))
	mural_node.position = MURAL
	platform_node = _world_node(int(StormTask.PLATFORM.y), func() -> void: StormProps.draw_platform(platform_node, Vector2.ZERO, storm.on_platform, fx_clock))
	platform_node.position = StormTask.PLATFORM
	for id in StormTask.BARRELS:
		var node := _world_node(int(StormTask.BARRELS[id].position.y), _draw_barrel.bind(id))
		node.position = StormTask.BARRELS[id].position
		barrel_nodes[id] = node
	cart_node = _world_node(0, _draw_cart)
	splash_node = _world_node(-1400, _draw_splashes)
	for point in DOOR_SANDBAGS:
		var bags := _world_node(int(point.y), func() -> void: pass)
		bags.position = point
		bags.draw.connect(func() -> void: StormProps.draw_sandbags(bags, Vector2.ZERO, 6))
		bags_nodes.append(bags)
	for point in BUNTING_POLES:
		var pole := _world_node(int(point.y), func() -> void: pass)
		pole.position = point
		pole.draw.connect(func() -> void: StormProps.draw_pole(pole, Vector2.ZERO, 60))
		pole_nodes.append(pole)
	fest_node = _world_node(1700, _draw_fest)
	sky_layer = CanvasLayer.new()
	sky_layer.layer = 1
	add_child(sky_layer)
	sky_fx = Node2D.new()
	sky_fx.name = "SkyFx"
	sky_fx.draw.connect(_draw_sky)
	sky_layer.add_child(sky_fx)
	_sync_storm_visuals()

func _world_node(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter)
	add_child(node)
	return node

## Visibilidade dos tambores: some só enquanto as mãos seguram o tambor no gesto de pegar.
## Chamada também pela exploração a cada quadro do gesto e no Esc (field_action.cancel),
## então cancelar depois de levantar devolve o tambor ao chão, no mesmo lugar.
func _sync_barrels() -> void:
	for id in barrel_nodes:
		var state := storm.barrel_state(id)
		var lifting: bool = field_action.item_lifted() and field_action.kind == "pickup" and field_action.target == StormTask.BARRELS[id].position
		var shown: bool = storm.stage >= StormTask.Stage.ECOPOINT and storm.stage < StormTask.Stage.COMPLETE and state in ["margem", "perdido", "submerso"] and not lifting or (storm.stage <= StormTask.Stage.SHELTER and state == "margem")
		if barrel_nodes[id].visible != shown:
			barrel_nodes[id].visible = shown
			barrel_nodes[id].queue_redraw()
	if is_instance_valid(cart_node):
		var parked := storm.stage == StormTask.Stage.ECOPOINT and not pushing()
		if parked and not cart_node.visible:
			_show_parked_cart()
		elif not parked and cart_node.visible:
			cart_node.visible = false
	if is_instance_valid(player_visual):
		player_visual.queue_redraw()

func _sync_pack_visibility() -> void:
	super._sync_pack_visibility()
	if not barrel_nodes.is_empty():
		_sync_barrels()

func _sync_storm_visuals() -> void:
	if not is_instance_valid(slope_node):
		return
	_sync_barrels()
	for id in barrel_nodes:
		barrel_nodes[id].queue_redraw()
	platform_node.queue_redraw()

	mural_node.visible = storm.stage <= StormTask.Stage.SHELTER or storm.stage == StormTask.Stage.COMPLETE
	for bags in bags_nodes:
		bags.visible = storm.stage > StormTask.Stage.SHELTER
	for pole in pole_nodes:
		pole.visible = festive
	fest_node.visible = festive
	slope_node.queue_redraw()
	for node in seedling_nodes:
		node.queue_redraw()
	sky_fx.queue_redraw()

func _draw_barrel(id: String) -> void:
	var node: Node2D = barrel_nodes[id]
	var data: Dictionary = StormTask.BARRELS[id]
	var state := storm.barrel_state(id)
	if state in ["perdido", "submerso"]:
		# Alcançado pela água: meio afundado e tombado na água rasa.
		node.draw_set_transform(Vector2(0, 4), 0.35)
		StormProps.draw_barrel(node, Vector2.ZERO, data.oil, 1.0, false)
		node.draw_set_transform(Vector2.ZERO)
		node.draw_rect(Rect2(-14, -2, 28, 8), Color(0.36, 0.56, 0.66, 0.85))
		return
	StormProps.draw_barrel(node, Vector2.ZERO, data.oil, 0.8)

func _draw_cart() -> void:
	PushCart.draw_cart(cart_node, Vector2.ZERO, cart_park_dir, storm.cart, cart_distance, false, weather.wetness)

func _draw_slope() -> void:
	StormProps.draw_slope(slope_node, SLOPE_AREA, slope_firm)
	for i in StormTask.SLOPE_POINTS.size():
		var point: Vector2 = StormTask.SLOPE_POINTS[i]
		StormProps.draw_pit(slope_node, point, storm.dug.has(i), storm.stage == StormTask.Stage.SLOPE and not storm.planted.has(i))
		if storm.planted.has(i):
			StormProps.draw_roots(slope_node, point + Vector2(0, 2), slope_firm, i)

func _draw_seedling(index: int) -> void:
	if not storm.planted.has(index):
		return
	var node: Node2D = seedling_nodes[index]
	var grown := storm.stage > StormTask.Stage.SLOPE
	WorldProps.draw_seedling(node, StormTask.SLOPE_SPECIES[index], "recovered" if grown else "sown", slope_firm if grown else 0.0, index)

func _draw_fest() -> void:
	var sway := fx_clock
	var p: Array = BUNTING_POLES
	var top := Vector2(0, -58)
	StormProps.draw_bunting(fest_node, p[0] + top, p[1] + top, 14, sway)
	StormProps.draw_bunting(fest_node, p[2] + top, p[3] + top, 14, sway + 1.0)
	StormProps.draw_bunting(fest_node, p[0] + top, p[3] + top, 22, sway + 2.0)
	StormProps.draw_bunting(fest_node, p[1] + top, p[2] + top, 22, sway + 3.0)

func _draw_sky() -> void:
	if festive:
		for i in 7:
			var x := fposmod(i * 211.0 + fx_clock * (38.0 + i * 4.0), 1480.0) - 100.0
			var y := 90.0 + (i * 37) % 140 + sin(fx_clock * 1.3 + i) * 8.0
			StormProps.draw_bird(sky_fx, Vector2(x, y).round(), fx_clock * 9.0 + i)

func _process(delta: float) -> void:
	super._process(delta)
	fx_clock += delta
	_update_cart(delta)
	if rainbow_fading and rainbow > 0.0:
		set_rainbow(rainbow - delta / RAINBOW_FADE)
	# Bandeirinhas, pássaros e arco-íris a ~12 qps (só estas camadas).
	var tick := int(fx_clock * 12.0)
	if tick != last_redraw_tick:
		last_redraw_tick = tick
		if festive and is_instance_valid(fest_node): fest_node.queue_redraw()
		if festive and is_instance_valid(sky_fx): sky_fx.queue_redraw()
	# Rede de segurança: a festa nunca fica presa depois do encerramento.
	if storm.stage == StormTask.Stage.COMPLETE and (villagers as StormVillagers).party and not ending_active() and not cutscene_active():
		(villagers as StormVillagers).party = false
	if storm.stage == StormTask.Stage.ECOPOINT and field_action.active:
		_sync_storm_visuals()
	if party_dancing() and is_instance_valid(player_visual):
		player_visual.queue_redraw()
		lia_visual.queue_redraw()
	var signature := _interaction_revision()
	if not actors.has_meta("storm") or actors.get_meta("storm") != signature:
		actors.set_meta("storm", signature)
		actors.queue_redraw()

# --- Cenas -----------------------------------------------------------------------------
func _storm_opening() -> Array:
	return [
		{"do": "call", "fn": func() -> void:
			player_position = Vector2(480, 534)
			lia_position = LIA_SPOTS[StormTask.Stage.BRIEFING]
			facing = Vector2.RIGHT
			lia_facing_override = Vector2.LEFT
			rain_on = false
			weather.set_raining(false)
			set_world_tint(Color(0.98, 0.95, 0.9))},
		{"do": "cam", "to": Vector2(820, 420), "zoom": 1.3, "t": 0.01},
		{"do": "cam", "to": Vector2(1040, 760), "zoom": 1.45, "t": 7.0, "wait": false},
		{"do": "tint", "color": STAGE_LIGHT[StormTask.Stage.SHELTER], "t": 6.0, "wait": false},
		{"do": "title", "text": "Capítulo 3", "sub": "A Grande Chuva", "t": 4.2},
		{"do": "rain", "on": true},
		{"do": "wait", "t": 0.8},
		_thunder_step(0.6, 0.7),
		{"do": "say", "pages": [
			CharacterArt.page("Lia, é o Carlos, pelo rádio! A Defesa Civil avisou: vem um temporal forte e o rio vai transbordar ainda hoje.", "carlos", "worried"),
			CharacterArt.page("A ponte, o ecoponto com os tambores de óleo da clareira, a encosta do morro... e os moradores! Tudo o que construímos está perto da água.", "carlos", "worried"),
		]},
		{"do": "sync"},
		{"do": "cam", "to": PRACA - Vector2(0, 60), "zoom": 1.7, "t": 2.6},
		{"do": "face", "who": "player", "dir": Vector2.RIGHT},
		{"do": "say", "pages": [
			CharacterArt.page("Calma, vamos por partes: primeiro as pessoas, depois o óleo, depois a água e a terra.", "lia", "thinking"),
			CharacterArt.page("Seu Bento, Dona Cida e Tiago precisam chegar ao abrigo da Associação. No mural de lá está o mapa das rotas seguras.", "lia", "worried"),
			CharacterArt.page("Você já planejou caminhos na passagem do rio. Agora cada minuto conta. Vamos!", "lia", "happy"),
		]},
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.2},
	]

func _start_shelter() -> void:
	if storm.begin():
		_after_stage("Leve os moradores ao abrigo: abra o mapa das rotas no mural da Associação, a sudoeste.")

## Etapa avançou: Lia muda de lugar, o clima engrossa e o progresso é salvo.
func _after_stage(message: String = "") -> void:
	lia_position = LIA_SPOTS[storm.stage]
	interaction_revision = -1
	if weather_stage != storm.stage:
		_apply_weather()
	_sync_storm_visuals()
	_update_hud()
	if message != "":
		_toast(message)

func _shelter_done_scene() -> Array:
	return [
		{"do": "cam", "to": Vector2(250, 930), "zoom": 1.8, "t": 1.6},
		{"do": "say", "pages": [
			CharacterArt.page("Chegamos inteiros! Sem escada, como eu pedi. Obrigada, meu bem.", "cida", "happy"),
			CharacterArt.page("E os sacos de areia já estão nas portas das casas!", "tiago", "happy"),
			CharacterArt.page("Todo mundo seguro. Agora o ecoponto: se a água chegar nos tambores de óleo, tudo o que fizemos na clareira volta para o rio. Corra até a margem, perto do píer!", "lia", "worried"),
		]},
		_thunder_step(0.5, 0.6),
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.4},
	]

func _drainage_done_scene() -> Array:
	return [
		{"do": "cam", "to": Vector2(500, 300), "zoom": 1.6, "t": 1.8},
		{"do": "say", "pages": [
			CharacterArt.page("A enxurrada do morro agora escorre para o brejo, sem passar pelas casas. O jardim de chuva bebe o resto!", "lia", "happy"),
			CharacterArt.page("Mas olhe a encosta acima das casas: a terra está rachando. Precisamos de raízes segurando esse barranco. Você lembra das espécies da clareira?", "lia", "worried"),
		]},
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.4},
	]

func _slope_done_scene() -> Array:
	var center := SLOPE_AREA.get_center()
	return [
		{"do": "cam", "to": center, "zoom": 2.0, "t": 1.4},
		{"do": "tween", "from": slope_firm, "to": 1.0, "t": 3.0, "fn": func(value: float) -> void:
			slope_firm = value
			slope_node.queue_redraw()
			for node in seedling_nodes: node.queue_redraw()},
		{"do": "say", "pages": [CharacterArt.page("Veja as raízes descendo pela terra! Cada espécie no lugar certo: a encosta firmou.", "lia", "happy")]},
		_thunder_step(1.0, 0.1),
		{"do": "shake", "t": 0.8, "amp": 5.0},
		{"do": "say", "pages": [
			CharacterArt.page("Lia! A cheia chegou na passagem! A água está batendo no tabuleiro da ponte!", "carlos", "worried"),
			CharacterArt.page("A ponte! Corra comigo até o rio!", "lia", "worried"),
		]},
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.2},
	]

func _bridge_scene() -> Array:
	var storm_world := world as StormWorld
	return [
		{"do": "call", "fn": func() -> void:
			lia_position = LIA_SPOTS[StormTask.Stage.BRIDGE]
			facing = Vector2.RIGHT
			lia_facing_override = Vector2.RIGHT},
		{"do": "tint", "color": Color(0.52, 0.56, 0.70), "t": 1.5, "wait": false},
		{"do": "cam", "to": Vector2(1040, 520), "zoom": 1.8, "t": 2.0},
		_thunder_step(1.0, 0.0),
		{"do": "shake", "t": 0.9, "amp": 6.0},
		{"do": "tween", "from": storm_world.flood, "to": 1.0, "t": 1.5, "wait": false, "fn": func(value: float) -> void: storm_world.set_flood(value)},
		# A única animação da margem: a cheia barrenta sobe devagar pelo barranco e bate
		# nas raízes, que já estão lá; no trecho sem mata a terra escorrega.
		# Sobe até o pico (80% do tempo) e depois estabiliza um pouco mais baixa.
		{"do": "tween", "from": 0.0, "to": 1.0, "t": 9.0, "wait": false, "fn": func(value: float) -> void: storm_world.set_surge(surge_curve(value))},
		{"do": "say", "pages": [CharacterArt.page("A água chegou ao tabuleiro... mas a passagem está aguentando! É a resistência 3 que escolhemos para o carrinho.", "lia", "worried")]},
		{"do": "cam", "to": Vector2(930, 390), "zoom": 2.0, "t": 2.4},
		{"do": "wait", "t": 2.4},
		{"do": "say", "pages": [
			CharacterArt.page("Olhe a mata da margem: as raízes estão segurando o barranco. Se tivéssemos aberto o atalho cortando essas árvores, esse barranco já teria descido com a ponte junto.", "lia", "thinking"),
			CharacterArt.page("Vocês escolheram o caminho mais difícil, sem cortar a mata. Hoje ele salvou a vila.", "carlos", "happy"),
		]},
		{"do": "cam", "to": Vector2(1040, 540), "zoom": 1.9, "t": 1.6},
		_thunder_step(0.8, 0.3),
		{"do": "say", "pages": [CharacterArt.page("Mas duas tábuas se soltaram com a correnteza! Pegue o martelo e prenda antes que elas vão embora.", "lia", "worried")]},
		{"do": "cam", "to": player_position - Vector2(0, 100), "zoom": 1.5, "t": 1.2},
	]

## A chuva passa, surge o arco-íris e VerdeVale faz festa na praça.
func _finale_scene() -> Array:
	var storm_world := world as StormWorld
	return [
		{"do": "say", "pages": [CharacterArt.page("Ouviu isso? ...Silêncio. A chuva está passando.", "lia", "thinking")]},
		{"do": "face", "who": "lia", "dir": Vector2.UP},
		{"do": "face", "who": "player", "dir": Vector2.UP},
		{"do": "rain", "on": false},
		{"do": "call", "fn": storm_world.recede},
		{"do": "tint", "color": GOLDEN, "t": 4.0, "wait": false},
		{"do": "tween", "from": storm_world.flood, "to": 0.0, "t": 4.0, "wait": false, "fn": func(value: float) -> void:
			storm_world.set_flood(value)
			storm_world.set_agitation(value)},
		{"do": "cam", "to": Vector2(1000, 420), "zoom": 1.25, "t": 3.0},
		{"do": "tween", "from": 0.0, "to": 1.0, "t": 3.0, "fn": func(value: float) -> void:
			set_rainbow(value)},
		{"do": "title", "text": "A chuva passou", "sub": "VerdeVale resistiu", "t": 3.6},
		# Corte para a praça: escurece, todos se reúnem e a festa começa.
		{"do": "tint", "color": Color(0.08, 0.08, 0.07), "t": 0.6},
		{"do": "call", "fn": _gather_party},
		{"do": "cam", "to": PRACA - Vector2(0, 40), "zoom": 1.85, "t": 0.01},
		{"do": "tint", "color": GOLDEN, "t": 1.2},
		{"do": "say", "pages": _party_pages()},
		{"do": "cam", "to": PRACA - Vector2(0, 30), "zoom": 1.6, "t": 1.5},
	]

func _gather_party() -> void:
	festive = true
	(villagers as StormVillagers).party = true
	player_position = PRACA + Vector2(-46, 18)
	lia_position = PRACA + Vector2(4, 4)
	facing = Vector2.DOWN
	lia_facing_override = Vector2.DOWN
	set_rainbow(maxf(rainbow, 1.0))
	AudioManager.play_music("menu_evening_at_the_bar")
	_sync_storm_visuals()

## Discurso da Lia: retoma as escolhas dos três capítulos e a Saúde da vila.
func _party_pages() -> Array:
	var helped := 0
	for id in ["latas_tiago", "horta_cida", "peixes_bento"]:
		if GameState.health_done.has(id): helped += 1
	var value := GameState.health_percent()
	var pages: Array = [
		CharacterArt.page("Pessoal, VerdeVale aguentou a maior chuva dos últimos trinta anos! Isso merece uma festa!", "carlos", "happy"),
		CharacterArt.page("Eu nunca andei tão rápido! Valeu por achar o caminho certo.", "tiago", "happy"),
		CharacterArt.page("E o meu joelho agradece o caminho sem escada!", "cida", "happy"),
		CharacterArt.page("O óleo não voltou para o rio. Amanhã cedo eu volto a pescar.", "bento", "happy"),
		CharacterArt.page("Lembra do começo? Reabrimos a passagem sem derrubar a mata, e hoje foram essas raízes que seguraram o barranco.", "lia", "happy"),
		CharacterArt.page("Na clareira, achamos a fonte do óleo, contivemos o vazamento e irrigamos as mudas. Hoje o óleo ficou longe da água e a enxurrada passou longe das casas.", "lia", "happy"),
	]
	var people := "Você ajudou os três moradores com as tarefas deles." if helped == 3 else "Você ajudou %d de 3 moradores com as tarefas deles, e ainda dá tempo de ajudar os outros." % helped
	pages.append(CharacterArt.page(people + " A Saúde de VerdeVale está em %d%%." % value, "lia", "happy"))
	pages.append(CharacterArt.page("Cuidar da natureza não é uma tarefa de um dia. É um jeito de viver junto. Obrigada por tudo!", "lia", "happy"))
	return pages

func _start_finale() -> void:
	play_cutscene(_finale_scene(), _complete_chapter)

func _complete_chapter() -> void:
	if not storm.finish():
		return
	GameState.storm_completed = true
	# A festa continua na praça até o fim dos créditos.
	if persist_progress:
		GameState.save_game()
	festive = true
	_after_stage()
	_show_journey()

# --- Resumo da jornada, epílogo e créditos ---------------------------------------------
static func stars_text(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)

func _chapter_two_rating() -> int:
	var recovery := RestorationTask.new()
	recovery.restore(GameState.restoration_progress)
	return recovery.rating() if recovery.stage == RestorationTask.Stage.COMPLETE else 3

func journey_rows() -> Array:
	return [
		["Capítulo 1 · Um caminho sem cortes", 3, "Passagem reaberta sem cortar nenhuma árvore."],
		["Capítulo 2 · Águas Turvas", _chapter_two_rating(), "Óleo contido e clareira irrigada."],
		["Capítulo 3 · A Grande Chuva", storm.rating(), "Moradores, ecoponto, casas, encosta e ponte a salvo."],
	]

func _show_journey() -> void:
	if is_instance_valid(modal):
		super._close_modal()
	var column := _build_modal_frame("Sua jornada em VerdeVale", "journey", 820)
	for row in journey_rows():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := EcoTheme.label(row[0], 21, EcoTheme.BROWN_INK)
		title.add_theme_font_override("font", EcoTheme.DISPLAY)
		texts.add_child(title)
		texts.add_child(EcoTheme.label(row[2], 16, EcoTheme.BROWN_MUTED))
		line.add_child(texts)
		var stars := EcoTheme.label(stars_text(int(row[1])), 30, EcoTheme.BRASS)
		stars.add_theme_color_override("font_outline_color", EcoTheme.WOOD_OUTLINE)
		stars.add_theme_constant_override("outline_size", 4)
		line.add_child(stars)
		column.add_child(line)
	var value := GameState.health_percent()
	var health := EcoTheme.label("Saúde de VerdeVale: %d%% · %s" % [value, VillageHealth.rank(value)[1]], 20, EcoTheme.LEAF_DARK)
	health.add_theme_font_override("font", EcoTheme.DISPLAY)
	column.add_child(health)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(700, 22)
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), EcoTheme.WOOD_OUTLINE)
		bar.draw_rect(Rect2(Vector2(2, 2), Vector2(bar.size.x - 4, bar.size.y - 4)), EcoTheme.PARCHMENT_DEEP)
		bar.draw_rect(Rect2(Vector2(2, 2), Vector2((bar.size.x - 4) * value / 100.0, bar.size.y - 4)), EcoTheme.LEAF))
	column.add_child(bar)
	var notes := "Nota do Capítulo 3: rotas reprovadas %d · tambores alcançados %d · testes da drenagem %d · marteladas erradas %d." % [storm.route_fails, storm.lost.size(), storm.drain_tests, storm.repair_misses]
	var note := EcoTheme.label(notes, 15, EcoTheme.BROWN_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var button := EcoTheme.wood_button("Ver o epílogo", _start_ending, true)
	column.add_child(button)
	button.grab_focus()

## Moradores que ainda podem ser ajudados (para o convite do epílogo).
static func missing_helpers() -> Array:
	var names: Array = []
	for entry in [["latas_tiago", "o Tiago"], ["horta_cida", "a Dona Cida"], ["peixes_bento", "o Seu Bento"]]:
		if not GameState.health_done.has(entry[0]): names.append(entry[1])
	return names

func _start_ending() -> void:
	super._close_modal()
	if is_instance_valid(ending):
		return
	ending_layer = CanvasLayer.new()
	ending_layer.layer = 6
	add_child(ending_layer)
	ending = EndingSequence.new().setup(GameState.health_percent(), missing_helpers())
	ending.finished.connect(_end_credits)
	ending_layer.add_child(ending)
	AudioManager.set_calm(false)

func _end_credits() -> void:
	rainbow_fading = true
	(villagers as StormVillagers).party = false
	if is_instance_valid(ending_layer):
		ending_layer.queue_free()
	ending = null
	AudioManager.play_music("vila_spring_morning")
	player_position = PRACA + Vector2(-46, 18)
	lia_position = LIA_SPOTS[StormTask.Stage.COMPLETE]
	_update_hud()
	var missing := missing_helpers()
	_toast("Exploração livre. " + ("Ajude %s para levar VerdeVale a 100%%." % EndingSequence._join(missing) if not missing.is_empty() else "VerdeVale é uma vila modelo!"))

func ui_busy() -> bool:
	return super.ui_busy() or ending_active()

# --- Interações ------------------------------------------------------------------------
func _interaction_candidates() -> Array:
	var options: Array = [{"id": "lia", "position": lia_position, "label": "Conversar com Lia"}]
	for prop in world.props:
		if prop.kind == "sign":
			options.append({"id": prop.id, "position": prop.position + Vector2(48, 8), "label": "Ler placa", "message": prop.text})
	match storm.stage:
		StormTask.Stage.SHELTER:
			options.append({"id": "mural", "position": MURAL, "label": "Abrir o mapa das rotas seguras"})
		StormTask.Stage.ECOPOINT:
			for id in StormTask.BARRELS:
				if storm.barrel_state(id) == "margem":
					options.append({"id": "barrel:" + id, "position": StormTask.BARRELS[id].position, "label": "Pôr tambor no carrinho (%s)" % ("tampa vermelha" if StormTask.BARRELS[id].oil else "tampa branca")})
			if not storm.cart.is_empty():
				options.append({"id": "platform", "position": StormTask.PLATFORM, "label": "Descarregar na plataforma (%d)" % storm.cart.size()})
		StormTask.Stage.DRAINAGE:
			options.append({"id": "board", "position": BOARD, "label": "Abrir o mapa da enxurrada"})
		StormTask.Stage.SLOPE:
			for i in StormTask.SLOPE_POINTS.size():
				if not storm.planted.has(i):
					options.append({"id": "pit:%d" % i, "position": StormTask.SLOPE_POINTS[i], "label": ("Plantar na cova %d" if storm.dug.has(i) else "Cavar e plantar na cova %d") % (i + 1)})
		StormTask.Stage.BRIDGE:
			if storm.bridge_seen:
				options.append({"id": "repair", "position": REPAIR_POINT, "label": "Prender as tábuas soltas"})
			else:
				options.append({"id": "bridge", "position": BRIDGE_POINT, "label": "Ver a cheia na ponte"})
	return options

func _interaction_revision() -> int:
	return hash([storm.stage, storm.round_index, storm.cart.size(), storm.trips, storm.dug.size(), storm.planted.size(), storm.bridge_seen, storm.nails, lia_position, festive])

func interact() -> void:
	if ui_busy():
		return
	var object := nearest_interaction()
	if object.is_empty():
		_toast("Aproxime-se da Lia, de um morador ou de um objetivo e pressione E.")
		return
	var id: String = object.id
	if villagers != null and villagers.owns(id):
		villagers.interact(object)
	elif id.begins_with("sign:"):
		_toast(object.message)
	elif id == "lia":
		_talk_to_lia()
	elif id == "mural":
		_open_shelter()
	elif id.begins_with("barrel:"):
		if storm.cart.size() >= StormTask.CART_CAPACITY:
			_toast("O carrinho está cheio (2 tambores). Leve-os até a plataforma.")
		else:
			_start_action("pickup", object.position, _load_barrel.bind(id.get_slice(":", 1)))
	elif id == "platform":
		_start_action("barrier", StormTask.PLATFORM + Vector2(-20, -6), _unload_cart)
	elif id == "board":
		_open_drainage()
	elif id.begins_with("pit:"):
		_open_slope_planting(int(id.get_slice(":", 1)))
	elif id == "bridge":
		_see_bridge()
	elif id == "repair":
		_open_repair()

func _talk_to_lia() -> void:
	match storm.stage:
		StormTask.Stage.BRIEFING:
			play_cutscene(_storm_opening(), _start_shelter)
		StormTask.Stage.SHELTER:
			_begin_dialogue([CharacterArt.page("No mural da Associação está o mapa. Comece por quem está mais perto do rio. Trilhas azuis já alagaram, e cada morador tem um limite de tempo.", "lia", "worried")])
		StormTask.Stage.ECOPOINT:
			_begin_dialogue([CharacterArt.page("O carrinho leva dois tambores. A cada viagem a água sobe uma faixa. Leve primeiro os de tampa vermelha mais perto do rio. O de tampa branca está vazio e limpo.", "lia", "thinking")])
		StormTask.Stage.DRAINAGE:
			_begin_dialogue([CharacterArt.page("No painel do rio está o mapa da enxurrada. Você levou água até os canteiros na clareira; agora é o contrário: tire a água das casas e leve para o brejo.", "lia", "thinking")])
		StormTask.Stage.SLOPE:
			_begin_dialogue([CharacterArt.page("Raiz funda segura a terra. Cada cova já tem a muda certa para o solo dela, das espécies da clareira: é só cavar, plantar e firmar a terra.", "lia", "thinking")])
		StormTask.Stage.BRIDGE:
			if storm.bridge_seen:
				_begin_dialogue([CharacterArt.page("Martele quando o martelo passar bem em cima do prego dourado. Com calma, mesmo na chuva!", "lia", "worried")])
			else:
				_see_bridge()
		StormTask.Stage.FINALE:
			_start_finale()
		_:
			var missing := missing_helpers()
			_begin_dialogue([CharacterArt.page("Que dia! Olhe essa vila brilhando depois da chuva." + (" Ainda dá para ajudar %s." % EndingSequence._join(missing) if not missing.is_empty() else " Cada canto foi cuidado. Obrigada!"), "lia", "happy")])

# --- Desafio 1: abrigo -----------------------------------------------------------------
func _open_shelter() -> void:
	if is_instance_valid(modal) or storm.stage != StormTask.Stage.SHELTER:
		return
	var window := EcoTheme.wood_window(hud, "Mapa das rotas seguras", 800)
	_attach_minigame(window, "shelter", ShelterMinigame.new().setup(storm))
	minigame.guided.connect(_on_route_guided)
	minigame.completed.connect(_on_shelter_completed)
	minigame.cancelled.connect(_close_minigame)

func _attach_minigame(window: Dictionary, kind: String, game: Control) -> void:
	modal = window.root
	modal_kind = kind
	modal_column = window.column
	modal_body = null
	minigame = game
	window.column.add_child(game)
	AudioManager.set_calm(true)

func _on_route_guided(result: Dictionary) -> void:
	_chime(760 if result.ok else 220)
	if result.ok:
		interaction_revision = -1
		villagers.queue_redraw()
	_update_hud()

func _on_shelter_completed() -> void:
	_close_minigame()
	award_health("moradores_seguros")
	_after_stage()
	play_cutscene(_shelter_done_scene(), func() -> void: _toast(storm.objective()))

func _close_minigame() -> void:
	if field_action.holding and field_action.has_method("release"):
		field_action.call("release")
	minigame = null
	if modal_kind in ["shelter", "drainage", "repair"]:
		super._close_modal()
	_update_hud()

## Esc/pausa com um minijogo aberto equivale a Voltar nele. No resumo da jornada, Esc
## segue para o epílogo (nunca deixa a festa presa e os moradores indisponíveis).
func _close_modal() -> void:
	if modal_kind in ["shelter", "drainage", "repair"] and is_instance_valid(minigame) and not minigame.done:
		minigame.escape()
		return
	if modal_kind == "journey":
		_start_ending()
		return
	super._close_modal()

## Encerramento (resumo, epílogo e créditos) na tela: nada de andar nem interagir.
func ending_active() -> bool:
	return is_instance_valid(ending) or modal_kind == "journey"

func walk_velocity(direction: Vector2, running: bool = false) -> Vector2:
	if ending_active():
		return Vector2.ZERO
	# Empurrando o carrinho carregado, o passo é mais curto e mais lento.
	return super.walk_velocity(direction, running) * (0.82 if pushing() else 1.0)

func _update_walk_facing(direction: Vector2, delta: float) -> void:
	if not ending_active():
		super._update_walk_facing(direction, delta)

# --- Desafio 2: ecoponto ---------------------------------------------------------------
func _load_barrel(id: String) -> void:
	if storm.load_barrel(id):
		_chime(620)
		_pickup_effect(player_position, "Tambor no carrinho (%d/2)" % storm.cart.size(), Color("e8eef0"))
		if id == "vazio":
			_toast("Tampa branca: este tambor está vazio e lavado. Ele ocupa uma vaga no carrinho...")
		elif storm.cart.size() >= StormTask.CART_CAPACITY:
			_toast("Carrinho cheio! Leve os tambores até a plataforma elevada.")
		_sync_storm_visuals()
		_update_hud()

func _unload_cart() -> void:
	var report := storm.unload()
	if report.is_empty():
		return
	(world as StormWorld).eco_band = storm.trips
	_chime(700)
	_pickup_effect(player_position, "+%d na plataforma" % report.saved.size(), Color("d7ecae"))
	_sync_storm_visuals()
	_update_hud()
	var pages: Array = []
	if report.empty:
		pages.append(CharacterArt.page("Esse de tampa branca estava vazio e limpo! Ocupou a vaga de um tambor de óleo.", "lia", "thinking"))
	if not report.flooded.is_empty():
		pages.append(CharacterArt.page("A água alcançou %d tambor%s de óleo! Segurei com a corda antes de ele virar no rio, mas foi por pouco. Leve primeiro os mais perto da água!" % [report.flooded.size(), "" if report.flooded.size() == 1 else "es"], "carlos", "worried"))
	if storm.stage == StormTask.Stage.ECOPOINT:
		if pages.is_empty():
			_toast("A água subiu mais uma faixa (maré %d/3). %s" % [storm.trips, storm.objective()])
		else:
			_begin_dialogue(pages)
		return
	award_health("ecoponto_protegido")
	var saved := storm.oil_saved()
	pages.append(CharacterArt.page(("Os seis tambores de óleo estão na plataforma, bem acima da água!" if saved == 6 else "%d tambores de óleo estão a salvo na plataforma, e o Carlos segurou os outros." % saved) + " O óleo da clareira não volta para o rio.", "lia", "happy"))
	pages.append(CharacterArt.page("Agora a enxurrada que desce do morro está indo para as casas. Venha ao painel do rio: vamos desviar essa água com a ajuda da natureza.", "lia", "worried"))
	_begin_dialogue(pages, func() -> void: _after_stage(storm.objective()))

# --- Carrinho de mão: empurrar, estacionar e respingos (PushCart) ----------------------
## Empurrando = no ecoponto, sem gesto nem cena: a pose muda e o carrinho vai à frente.
func pushing() -> bool:
	return storm.stage == StormTask.Stage.ECOPOINT and not field_action.active and not cutscene_active()

## Passos curtos com o peso à frente: o ciclo de caminhada anda mais rápido por pixel.
func push_step() -> int:
	return -1 if not walking else int(walk_time * 10.0) % 4

func _update_cart(delta: float) -> void:
	if pushing() != was_pushing:
		was_pushing = pushing()
		player_visual.queue_redraw()
	if storm.stage != StormTask.Stage.ECOPOINT and splashes.is_empty():
		cart_last = Vector2.INF
		return
	var moved := 0.0 if cart_last == Vector2.INF else player_position.distance_to(cart_last)
	cart_last = player_position
	if pushing():
		if moved > 0.0 and moved < 40.0:
			cart_distance += moved
			splash_step += moved
			# Respingos da roda nas poças quando o chão está molhado.
			if splash_step >= 14.0 and weather.wetness > 0.2:
				splash_step = 0.0
				splashes.append({"at": player_position + PushCart.wheel_point(facing), "t": 0.0})
		if walking or moved > 0.0:
			player_visual.queue_redraw()
		cart_park = player_position
		cart_park_dir = facing
		if cart_node.visible:
			cart_node.visible = false
	elif storm.stage == StormTask.Stage.ECOPOINT and not cart_node.visible:
		# Gesto de carregar/descarregar: o jogador solta os cabos e o carrinho fica
		# estacionado, apoiado nos pés, onde estava.
		_show_parked_cart()
	if not splashes.is_empty():
		for splash in splashes:
			splash.t += delta / 0.4
		splashes = splashes.filter(func(splash: Dictionary) -> bool: return splash.t < 1.0)
		splash_node.queue_redraw()

func _draw_splashes() -> void:
	for splash in splashes:
		PushCart.draw_splash(splash_node, splash.at, splash.t)

## Antes do gesto, lembra onde o carrinho estava (ele fica parado lá durante o gesto).
func _start_action(kind: String, point: Vector2, callback: Callable) -> void:
	if storm.stage == StormTask.Stage.ECOPOINT and not field_action.active:
		cart_park = player_position
		cart_park_dir = facing
	super._start_action(kind, point, callback)

## A Lia e o jogador também dançam na festa (os moradores dançam em StormVillagers).
func party_dancing() -> bool:
	return (villagers as StormVillagers).party and not field_action.active

func _draw_lia_visual() -> void:
	if party_dancing():
		PartyDance.draw(lia_visual, CharacterArt.LIA_WALK, "lia", fx_clock)
		return
	super._draw_lia_visual()

func _draw_player_visual() -> void:
	if party_dancing():
		PartyDance.draw(player_visual, CharacterArt.player_texture(task.has_backpack), "player", fx_clock)
		return
	if pushing():
		PushCart.draw_pushing(player_visual, Vector2.ZERO, facing, push_step(), task.has_backpack, storm.cart, cart_distance, weather.wetness)
		return
	super._draw_player_visual()

# --- Desafio 3: drenagem ---------------------------------------------------------------
func _open_drainage() -> void:
	if is_instance_valid(modal) or storm.stage != StormTask.Stage.DRAINAGE:
		return
	var window := EcoTheme.wood_window(hud, "Mapa da enxurrada", 820)
	_attach_minigame(window, "drainage", DrainageMinigame.new().setup(storm))
	minigame.tested.connect(func(result: Dictionary) -> void:
		_chime(760 if result.ok else 220)
		_update_hud())
	minigame.installed.connect(_on_drainage_installed)
	minigame.cancelled.connect(_close_minigame)

func _on_drainage_installed(_pieces: Dictionary) -> void:
	_close_minigame()
	award_health("enxurrada_desviada")
	_after_stage()
	play_cutscene(_drainage_done_scene(), func() -> void: _toast(storm.objective()))

# --- Desafio 4: encosta (minijogo de plantio: cavar, plantar e firmar) -----------------
## Cada cova já vem com a muda certa para aquele solo (mostrada com a arte da espécie e
## o tipo de raiz). Um E abre o mesmo minijogo de plantio dos Caps. 1 e 2, direto em
## 1 Cavar → 2 Plantar → 3 Aguar (sem o passo de escolher). Esc guarda o que já foi feito.
func _open_slope_planting(index: int) -> void:
	if is_instance_valid(modal) or storm.stage != StormTask.Stage.SLOPE or storm.planted.has(index):
		return
	var species: String = StormTask.SLOPE_SPECIES[index]
	var config := {
		"species": species,
		"soil": "Cova %d: %s" % [index + 1, StormTask.SLOPE_SOILS[index]],
		"start": "plant" if storm.dug.has(index) else "dig",
		"water": -1,
	}
	var game := _open_planting_window("Encosta · cova %d" % (index + 1), config, StormTask.SLOPE_POINTS[index])
	_add_slope_seedling_card(index, species)
	game.dug.connect(_dig_pit.bind(index))
	game.finished.connect(func() -> void:
		_close_planting()
		_plant_pit(index, species))
	game.cancelled.connect(func(_step: int) -> void:
		_close_planting()
		_toast(_planting_paused_text()))

## Texto curto da muda da cova: "Muda de embaúba — pioneira, cobre a terra nua depressa."
static func slope_seedling_text(index: int) -> String:
	var species: String = StormTask.SLOPE_SPECIES[index]
	return "Muda de %s — %s. %s." % [species.to_lower(), StormTask.ROOTS[species], StormTask.SLOPE_SOILS[index]]

## Cartão no topo da janela: a arte da espécie e a frase da raiz.
func _add_slope_seedling_card(index: int, species: String) -> void:
	if not is_instance_valid(modal_column):
		return
	var row := HBoxContainer.new()
	row.name = "SlopeSeedling"
	row.add_theme_constant_override("separation", 12)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(56, 52)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void: WorldProps.draw_seedling(icon, species, "recovered", 0.67, index, Vector2(28, 48)))
	row.add_child(icon)
	var text := EcoTheme.label(slope_seedling_text(index), 17, EcoTheme.BROWN_INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 520
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	modal_column.add_child(row)
	modal_column.move_child(row, 0)

func _dig_pit(index: int) -> void:
	if storm.dig(index):
		_sync_storm_visuals()
		_update_hud()

func _plant_pit(index: int, species: String) -> void:
	if storm.plant(index, species) != "ok":
		return
	slope_firm = maxf(slope_firm, 0.4 * storm.planted.size() / 4.0)
	_pickup_effect(player_position, "%s plantado" % species, Color("d7ecae"))
	_sync_storm_visuals()
	_update_hud()
	if storm.stage == StormTask.Stage.SLOPE:
		_toast("Muda firme na encosta. " + storm.objective())
		return
	award_health("encosta_firme")
	_after_stage()
	play_cutscene(_slope_done_scene(), func() -> void: _toast(storm.objective()))

# --- Desafio 5: ponte e final ----------------------------------------------------------
func _see_bridge() -> void:
	if storm.stage != StormTask.Stage.BRIDGE or storm.bridge_seen:
		return
	storm.see_bridge()
	_update_hud()
	play_cutscene(_bridge_scene(), func() -> void:
		interaction_revision = -1
		_toast(storm.objective()))

func _open_repair() -> void:
	if is_instance_valid(modal) or storm.stage != StormTask.Stage.BRIDGE or not storm.bridge_seen:
		return
	var window := EcoTheme.wood_window(hud, "Reparo da ponte", 680)
	_attach_minigame(window, "repair", BridgeRepairMinigame.new().setup(storm))
	minigame.hammered.connect(func(hit: bool) -> void:
		_chime(880 if hit else 180)
		_update_hud())
	minigame.completed.connect(_on_repair_completed)
	minigame.cancelled.connect(_close_minigame)
	if field_action.has_method("hold"):
		field_action.actor = player_position
		field_action.call("hold", "repair", REPAIR_POINT)

func _on_repair_completed() -> void:
	if field_action.has_method("release"):
		field_action.call("release")
	_close_minigame()
	_after_stage()
	_start_finale()

# --- HUD, seta, diário, mapa e pausa ---------------------------------------------------
func _update_hud() -> void:
	if persist_progress:
		GameState.storm_progress = storm.snapshot()
		GameState.save_game()
	game_hud.set_objective(storm.objective())
	backpack_button.visible = true
	game_hud.set_progress(_hud_progress())
	inventory_label.text = "  ".join(_pause_progress())

func _hud_progress() -> Array:
	match storm.stage:
		StormTask.Stage.SHELTER: return [["comunidade", "%d/3 no abrigo" % storm.sheltered.size()]]
		StormTask.Stage.ECOPOINT: return [["debris", "%d/6" % storm.oil_saved()], ["tap", "maré %d/3" % storm.trips]]
		StormTask.Stage.DRAINAGE: return [["tap", "testes: %d" % storm.drain_tests]]
		StormTask.Stage.SLOPE: return [["garden", "%d/4" % storm.planted.size()]]
		StormTask.Stage.BRIDGE: return [["bridge", "%d/%d" % [storm.nails, StormTask.NAILS]]]
		StormTask.Stage.COMPLETE: return [["saude", "Vila %d%%" % GameState.health_percent()]]
	return []

func _pause_progress() -> Array:
	match storm.stage:
		StormTask.Stage.SHELTER: return ["No abrigo: %d/3" % storm.sheltered.size(), "Rotas reprovadas: %d" % storm.route_fails]
		StormTask.Stage.ECOPOINT: return ["Óleo na plataforma: %d/6" % storm.oil_saved(), "Carrinho: %d/2" % storm.cart.size(), "Maré: %d/3" % storm.trips]
		StormTask.Stage.DRAINAGE: return ["Testes da drenagem: %d" % storm.drain_tests]
		StormTask.Stage.SLOPE: return ["Mudas na encosta: %d/4" % storm.planted.size()]
		StormTask.Stage.BRIDGE, StormTask.Stage.FINALE: return ["Pregos: %d/%d" % [storm.nails, StormTask.NAILS]]
		StormTask.Stage.COMPLETE: return ["Nota: %s" % stars_text(storm.rating()), "Saúde: %d%%" % GameState.health_percent()]
	return ["Temporal chegando"]

func _objective_ids() -> Array:
	var ids: Array = []
	match storm.stage:
		StormTask.Stage.BRIEFING, StormTask.Stage.FINALE: ids.append("lia")
		StormTask.Stage.SHELTER: ids.append("mural")
		StormTask.Stage.ECOPOINT:
			if storm.cart.size() >= StormTask.CART_CAPACITY or (not storm.cart.is_empty() and storm.oil_left() == storm.cart.size()):
				ids.append("platform")
			else:
				for id in StormTask.BARRELS:
					if storm.barrel_state(id) == "margem": ids.append("barrel:" + id)
		StormTask.Stage.DRAINAGE: ids.append("board")
		StormTask.Stage.SLOPE:
			for i in StormTask.SLOPE_POINTS.size():
				if not storm.planted.has(i): ids.append("pit:%d" % i)
		StormTask.Stage.BRIDGE: ids.append("repair" if storm.bridge_seen else "bridge")
	return ids

func _objective_style(id: String) -> Dictionary:
	if id.begins_with("barrel:"): return {"icon": "debris", "label": "Tambor", "anchor": Vector2(0, -26)}
	if id.begins_with("pit:"): return {"icon": "garden", "label": "Cova", "anchor": Vector2(0, -10)}
	match id:
		"mural": return {"icon": "comunidade", "label": "Abrigo", "anchor": Vector2(0, -50)}
		"platform": return {"icon": "planks", "label": "Plataforma", "anchor": Vector2(0, -36)}
		"board": return {"icon": "tap", "label": "Drenagem", "anchor": Vector2(0, -28)}
		"bridge": return {"icon": "bridge", "label": "Ponte"}
		"repair": return {"icon": "tools", "label": "Reparo"}
	return super._objective_style(id)

func _draw_actors() -> void:
	match storm.stage:
		StormTask.Stage.BRIEFING, StormTask.Stage.FINALE: _marker(lia_position + Vector2(0, -33), "Lia")
		StormTask.Stage.SHELTER: _marker(MURAL + Vector2(0, -50), "Rotas seguras", "mural")
		StormTask.Stage.ECOPOINT:
			if not storm.cart.is_empty(): _marker(StormTask.PLATFORM + Vector2(0, -36), "Plataforma", "platform")
		StormTask.Stage.DRAINAGE: _marker(BOARD + Vector2(0, -28), "Enxurrada", "board")
		StormTask.Stage.SLOPE:
			for i in StormTask.SLOPE_POINTS.size():
				if not storm.planted.has(i): _marker(StormTask.SLOPE_POINTS[i] + Vector2(0, -10), "Cova %d" % (i + 1), "pit:%d" % i)
		StormTask.Stage.BRIDGE: _marker((REPAIR_POINT if storm.bridge_seen else BRIDGE_POINT) + Vector2(0, -20), "Tábuas" if storm.bridge_seen else "Ponte")

func _map_name(id: String) -> String:
	if id.begins_with("barrel:"): return ""
	if id.begins_with("pit:"): return "Cova " + str(int(id.get_slice(":", 1)) + 1)
	match id:
		"mural": return "Abrigo"
		"platform": return "Plataforma"
		"board": return "Enxurrada"
		"bridge", "repair": return "Ponte"
	return super._map_name(id)

func _phase_hint() -> String:
	match storm.stage:
		StormTask.Stage.BRIEFING: return "Fale com a Lia na praça."
		StormTask.Stage.SHELTER:
			return ["Seu Bento, no píer: vá pela margem e pela trilha até a escadaria (7 min), ou pelo pomar e pela horta.", "Dona Cida não sobe escadas e a rampa da horta alagou: vá pela trilha até a praça e desça a rua até o abrigo (8 min).", "Tiago precisa passar na oficina: praça, oficina, trilha, escadaria e abrigo (8 min)."][mini(storm.round_index, 2)] + " O botão Dica do mapa realça o caminho."
		StormTask.Stage.ECOPOINT: return "Em cada viagem, leve os dois tambores de tampa vermelha mais perto do rio: primeiro os da beira, depois os do meio e por último os do fundo. Deixe o de tampa branca."
		StormTask.Stage.DRAINAGE: return "Nascente da esquerda: ela bate na pedra e escorre para a direita. Um jardim de chuva logo abaixo bebe essa água. Nascente da direita: um saco de areia faz a água escorrer até perto do brejo, e uma vala a leva para lá. O botão Dica do painel mostra onde."
		StormTask.Stage.SLOPE: return "Cada cova já vem com a muda certa (ingá na água empoçada, ipê no topo seco, aroeira nas pedras, embaúba na terra nua). Em cada uma: cave até a marca, solte a muda sobre a cova e regue até a faixa verde."
		StormTask.Stage.BRIDGE: return "Martele quando o martelo cobrir o prego dourado." if storm.bridge_seen else "Vá até a ponte, a leste da praça."
		StormTask.Stage.FINALE: return "Fale com a Lia perto da ponte."
	return "Ajude os moradores que faltam (V mostra a Saúde de VerdeVale). O Carlos, na praça, diz quem ainda precisa de ajuda."

func _journal_text() -> String:
	var text := storm.objective() + "\n\n"
	match storm.stage:
		StormTask.Stage.SHELTER:
			var names: Array = []
			for who in storm.sheltered: names.append(StormTask.SHELTER_NAMES[who])
			text += "No abrigo: %s\nOrdem: quem está mais perto do rio primeiro.\nTrilhas alagadas não voltam a secar durante a chuva." % (", ".join(names) if not names.is_empty() else "ninguém ainda")
		StormTask.Stage.ECOPOINT:
			text += "Carrinho: %d/2\nNa plataforma: %d tambores de óleo\nMaré: %d/3 (cada descarga sobe uma faixa)\nTampa vermelha = óleo usado. Tampa branca = vazio e lavado." % [storm.cart.size(), storm.oil_saved(), storm.trips]
		StormTask.Stage.DRAINAGE:
			text += "Peças: 3 valas, 2 sacos de areia, 1 jardim de chuva.\nA água desce; saco e pedra a desviam para o brejo (→).\nRaízes não se cortam: a mata fica."
		StormTask.Stage.SLOPE:
			for species in StormTask.SPECIES: text += "%s: %s.\n" % [species, StormTask.ROOTS[species]]
		StormTask.Stage.COMPLETE:
			text += "Nota do capítulo: %s\nSaúde de VerdeVale: %d%%" % [stars_text(storm.rating()), GameState.health_percent()]
	return text

func _pause() -> void:
	if field_action.active or handoff_active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty() or is_instance_valid(ending):
		return
	var column := _build_modal_frame("Uma pausa na chuva", "pause", 860)
	pause_menu = PauseMenu.new()
	column.add_child(pause_menu)
	pause_menu.setup({
		"chapter": "Capítulo 3 · A Grande Chuva",
		"objective": objective_label.text,
		"progress": _pause_progress(),
		"tip": "Testar rotas e a drenagem não gasta nada: experimente antes de confirmar.",
		"can_restart": storm.stage != StormTask.Stage.COMPLETE,
		"on_continue": _close_modal,
		"on_restart": _restart,
		"on_menu": _menu,
	})

func _restart() -> void:
	if storm.stage == StormTask.Stage.COMPLETE:
		return
	GameState.storm_progress = {}
	if persist_progress:
		GameState.save_game()
	get_tree().reload_current_scene()

func _tool_inventory_entry() -> Array:
	return ["Ferramentas", "Martelo e pá", "Para segurar a vila na chuva.", 3, true]

func _rain_puddle_rects() -> Array:
	var rects: Array = []
	for trail: Rect2 in VillageWorld.TRAILS:
		rects.append(trail.grow(-6))
	return rects

## Nível da cheia do clímax ao longo da cena: sobe monotonicamente até o pico e
## depois baixa um pouco (estabiliza em 0,85).
static func surge_curve(t: float) -> float:
	return t / 0.8 if t < 0.8 else 1.0 - (t - 0.8) / 0.2 * 0.15

## Arco-íris no mundo (StormWorld.rainbow_layer): surge com o fim da chuva e, na
## exploração livre, some devagar em RAINBOW_FADE segundos.
const RAINBOW_FADE := 90.0
var rainbow_fading := false

func set_rainbow(value: float) -> void:
	rainbow = clampf(value, 0.0, 1.0)
	(world as StormWorld).set_rainbow(rainbow)

## Carrinho estacionado (apoiado nos pés) onde o jogador soltou os cabos.
func _show_parked_cart() -> void:
	cart_node.position = cart_park
	cart_node.z_index = int(cart_park.y) + (-30 if PushCart.view(cart_park_dir) == "back" else 20 if PushCart.view(cart_park_dir) == "front" else 0)
	cart_node.visible = true
	cart_node.queue_redraw()
