extends Node
## Adaptador da exploração: não altera cenários, movimentação ou lógica de missões.
const Synth = preload("res://scripts/autoload/nature_synth.gd")
const River = preload("res://scripts/autoload/river_audio.gd")
const StillWater = preload("res://scripts/autoload/still_water_audio.gd")
## Ganho máximo do player (antes do bus Ambience) junto à margem. Correnteza
## 0,18 (−14,9 dB) ≈ −34,6 dBFS RMS junto à margem: 12 dB abaixo da versão anterior
## e uns 20 dB abaixo da música (−14,3 dBFS). Água parada: 0,14 ≈ −47 dBFS RMS.
const RUNNING_MAX_GAIN := 0.18
const STILL_MAX_GAIN := 0.14
## Alcance (px até o contorno): correnteza só de perto (200 px); marolinha só na beira.
const RUNNING_FAR := 200.0
const RUNNING_NEAR := 24.0
const STILL_FAR := 120.0
const STILL_NEAR := 8.0
const BIRD_POOL_SIZE := 12 # Quatro espécies, três variantes; reutilizado entre cenas.
var bird_pool: Array[AudioStreamWAV] = []
var bird_pool_frame := -1
var last_bird := -1
var bird_panner: AudioEffectPanner
var bird_play_usec := 0
var manager: Node
var host: WeakRef
var host_id := 0
var daytime := true
var birds_allowed := false
var bird_wait := 4.0
var bird_gain := 0.0
## Nível do canto (0–1) lido do mundo atual a cada quadro (só um índice de array).
var bird_level := 0.0
var bird_clock := 0.0
const BIRD_MAX_GAIN := 0.18
var bird_events := 0
var step_events := 0
var last_surface := ""
var last_contact := 0
var river_target := 0.0
var river_gain := 0.0
var river_pan := 0.0
var still_target := 0.0
var still_gain := 0.0
var still_pan := 0.0
var spatial_clock := 0.0
var bird_player: AudioStreamPlayer
var river_player: River
var still_player: StillWater
var step_players: Array[AudioStreamPlayer] = []
var step_cache := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_priority = 100 # Depois do movimento, inclusive em subclasses da exploração.
	rng.randomize()
	var bird_bus := AudioServer.get_bus_index("Birds")
	if bird_bus < 0:
		AudioServer.add_bus()
		bird_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bird_bus, "Birds")
		AudioServer.set_bus_send(bird_bus, "Ambience")
	for index in AudioServer.get_bus_effect_count(bird_bus):
		if AudioServer.get_bus_effect(bird_bus, index) is AudioEffectPanner:
			bird_panner = AudioServer.get_bus_effect(bird_bus, index)
			break
	if bird_panner == null:
		bird_panner = AudioEffectPanner.new()
		AudioServer.add_bus_effect(bird_bus, bird_panner)
	bird_player = AudioStreamPlayer.new()
	bird_player.bus = "Birds"
	add_child(bird_player)
	river_player = River.new()
	add_child(river_player)
	still_player = StillWater.new()
	add_child(still_player)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Master" # Passos são efeitos; não dependem do volume do ambiente.
		add_child(player)
		step_players.append(player)
	set_process(false)

func follow(scene: Node) -> void:
	host = weakref(scene)
	host_id = scene.get_instance_id()
	last_contact = int(floor(scene.walk_time * 4.0))
	daytime = true
	bird_wait = rng.randf_range(3.0, 7.0)
	spatial_clock = 0.0
	bird_clock = 0.0
	if not scene.tree_exiting.is_connected(release.bind(host_id)):
		scene.tree_exiting.connect(release.bind(host_id))
	set_process(true)

func release(id: int) -> void:
	if id != host_id: return
	host = null
	host_id = 0
	birds_allowed = false
	river_target = 0.0
	still_target = 0.0
	for player in step_players: player.stop()

func _process(delta: float) -> void:
	var scene: Node = host.get_ref() if host != null else null
	var effects: bool = manager.general_sound
	var ambience: bool = effects and manager.ambience_volume > 0.0
	var outdoors: bool = scene != null and not scene.inside_workshop
	var light: bool = daytime and (scene == null or scene.tint.color.get_luminance() > 0.6)
	# Nível do canto (0–1) vem do mundo: Saúde da vila, recuperação da clareira, zero na chuva.
	# Relido a cada 0,25 s: nada de custo por quadro.
	bird_clock -= delta
	if not outdoors:
		bird_level = 0.0
		bird_clock = 0.0
	elif bird_clock <= 0.0:
		bird_clock = 0.25
		bird_level = birdsong_for(scene)
	birds_allowed = outdoors and light and manager.rain_target == 0.0 and manager.rain_amount == 0.0 and ambience and bird_level > 0.0
	if birds_allowed:
		_prepare_bird()
		bird_wait -= delta
		if bird_wait <= 0.0 and not bird_player.playing and bird_pool.size() == BIRD_POOL_SIZE:
			_play_bird()
	else:
		bird_wait = maxf(bird_wait, 3.0)
	bird_gain = move_toward(bird_gain, BIRD_MAX_GAIN * lerpf(0.6, 1.0, bird_level) if birds_allowed else 0.0, delta * 1.2)
	if not ambience: bird_gain = 0.0
	bird_player.volume_linear = bird_gain
	if bird_gain == 0.0: bird_player.stop()
	spatial_clock -= delta
	if not outdoors or not ambience:
		river_target = 0.0
		still_target = 0.0
	elif spatial_clock <= 0.0:
		spatial_clock = 0.1
		# Cada tipo de água tem sua camada: correnteza (flow 1) e água parada (flow 0).
		var water := nearest_water(scene.world, scene.player_position)
		river_target = water.running * water.strength
		still_target = water.still
		river_pan = clampf((water.point.x - scene.player_position.x) / 240.0, -0.85, 0.85)
		still_pan = clampf((water.point.x - scene.player_position.x) / 240.0, -0.85, 0.85)
		river_player.pollution = water.pollution
	var fade := delta * (0.8 if outdoors else 8.0)
	river_gain = move_toward(river_gain, river_target, fade)
	still_gain = move_toward(still_gain, still_target, fade)
	if not ambience:
		river_gain = 0.0
		still_gain = 0.0
	river_player.volume_linear = river_gain * RUNNING_MAX_GAIN
	river_player.pan = move_toward(river_player.pan, river_pan, delta * 1.5)
	river_player.brightness = 0.15 + river_gain * 0.85
	if river_gain > 0.0: river_player.start_rain()
	else: river_player.stop_rain()
	still_player.volume_linear = still_gain * STILL_MAX_GAIN
	still_player.pan = move_toward(still_player.pan, still_pan, delta * 1.5)
	if still_gain > 0.0: still_player.start_rain()
	else: still_player.stop_rain()
	if scene != null:
		var allowed: bool = effects and not get_tree().paused and scene.walking and not scene.ui_busy() and not scene.door_busy
		var surface := last_surface
		if allowed and int(floor(scene.walk_time * 4.0)) > last_contact:
			surface = surface_at(scene.world, scene.player_position, scene.inside_workshop)
			if not scene.inside_workshop:
				surface = wet_surface(surface, ground_wet(scene), on_puddle(scene, scene.player_position))
		update_steps(scene.walk_time, allowed, surface)
	if not effects:
		for player in step_players: player.stop()
	if scene == null and river_gain == 0.0 and still_gain == 0.0 and bird_gain == 0.0:
		set_process(false)

func _prepare_bird() -> void:
	if bird_pool.size() >= BIRD_POOL_SIZE or bird_pool_frame == Engine.get_process_frames():
		return
	bird_pool_frame = Engine.get_process_frames()
	# Preparação progressiva durante a espera inicial, sem síntese ao disparar o canto.
	bird_pool.append(Synth.wav(Synth.bird(bird_pool.size() % 4, rng, 0.0)))

func _play_bird() -> void:
	if bird_pool.size() != BIRD_POOL_SIZE: return
	var started := Time.get_ticks_usec()
	# Vila pobre: poucas espécies; vila viva: as quatro (o pool guarda a espécie em i % 4).
	var choices := bird_choices(bird_level)
	if last_bird >= 0 and choices.size() > 1: choices.erase(last_bird)
	var index: int = choices[rng.randi() % choices.size()]
	last_bird = index
	bird_player.stream = bird_pool[index]
	bird_player.pitch_scale = rng.randf_range(0.96, 1.04)
	bird_panner.pan = rng.randf_range(-0.8, 0.8)
	bird_player.play()
	bird_events += 1
	var interval := bird_interval(bird_level)
	bird_wait = rng.randf_range(interval.x, interval.y)
	bird_play_usec += Time.get_ticks_usec() - started

## Espera entre cantos (mín., máx. em s) para um nível 0–1. Nível 0: nenhum canto.
## 0,35 (vila em alerta) ≈ 11–30 s; 1,0 (VerdeVale modelo) 2,5–7 s.
static func bird_interval(level: float) -> Vector2:
	if level <= 0.0: return Vector2(INF, INF)
	var rate := 0.25 + 1.75 * level * level
	return Vector2(5.0, 14.0) / rate

## Cantos por minuto esperados para um nível (média do intervalo). Zero sem canto.
static func bird_rate(level: float) -> float:
	if level <= 0.0: return 0.0
	var interval := bird_interval(level)
	return 60.0 / ((interval.x + interval.y) * 0.5)

## Índices do pool permitidos: 1 espécie em nível baixo até as 4 com a vila viva.
static func bird_choices(level: float) -> Array:
	var species := clampi(1 + int(round(clampf(level, 0.0, 1.0) * 3.0)), 1, 4)
	var choices: Array = []
	for i in BIRD_POOL_SIZE:
		if i % 4 < species: choices.append(i)
	return choices

## Nível do canto para a cena atual. Vila: birdsong_level() do mundo (Saúde; a
## StormWorld zera na chuva). Clareira: acompanha a recuperação (etapa da missão),
## nunca abaixo do nível que a Saúde da vila daria.
static func birdsong_for(scene: Node) -> float:
	if scene == null: return 0.0
	var world: Node = scene.world
	if world == null or not world.has_method("birdsong_level"): return 0.0
	if world is RestorationWorld:
		var progress := 0.0
		if "recovery" in scene and scene.recovery != null:
			progress = float(scene.recovery.stage) / float(RestorationTask.Stage.COMPLETE)
		var state := scene.get_node_or_null("/root/GameState")
		var health := 0.0
		if state != null:
			health = [0.35, 0.5, 0.65, 0.82, 1.0][VillageWorld.health_band_of(int(state.call("health_percent")))]
		return maxf(lerpf(0.15, 1.0, progress), health * 0.8)
	return clampf(float(world.birdsong_level()), 0.0, 1.0)

func update_steps(walk_clock: float, allowed: bool, surface: String) -> void:
	# Quadros 0 e 2: dois contatos por ciclo de quatro quadros a walk_time * 8.
	var contact := int(floor(walk_clock * 4.0))
	if allowed and contact > last_contact:
		var variant := rng.randi_range(0, 3)
		if not surface in Synth.STEP_SURFACES: surface = "grass" # Cache limitado às superfícies conhecidas.
		var key := "%s:%d" % [surface, variant]
		if not step_cache.has(key): step_cache[key] = Synth.wav(Synth.step(surface, rng))
		var player := step_players[step_events % 2]
		player.stream = step_cache[key]
		player.pitch_scale = rng.randf_range(0.92, 1.08)
		player.volume_linear = rng.randf_range(0.45, 0.6)
		player.play()
		step_events += 1
		last_surface = surface
	last_contact = contact

## Curva de distância da correnteza: 0 a partir de RUNNING_FAR, máximo a RUNNING_NEAR.
static func proximity_gain(distance: float) -> float:
	return smoothstep(RUNNING_FAR, RUNNING_NEAR, distance)

## Curva da água parada: curta, a marolinha só aparece perto da beira.
static func still_proximity_gain(distance: float) -> float:
	return smoothstep(STILL_FAR, STILL_NEAR, distance)

## Ponto de água mais próximo, com o tipo da água ao redor. `flow` é a média
## das linhas da WaterShape ponderada por 1/(d+12)^3: a linha mais próxima domina,
## e trechos mistos ou a transição córrego → brejo interpolam sem degraus.
## running = curva da correnteza × flow; still = curva curta × (1 - flow).
static func nearest_water(world: Node, point: Vector2) -> Dictionary:
	var shapes: Array = [world.stream_shape, world.pond_shape] if world is RestorationWorld else [world.river_shape]
	var result := {"distance": INF, "point": point, "flow": 0.0, "pollution": 0.0, "strength": 0.65 if world is RestorationWorld else 1.0,
		"running": 0.0, "still": 0.0}
	var reach := maxf(RUNNING_FAR, STILL_FAR)
	var weight_sum := 0.0
	var flow_sum := 0.0
	for shape: WaterShape in shapes:
		if not shape.bounds.grow(reach).has_point(point): continue
		for row in range(maxi(0, shape.row_of(point.y - reach)), mini(shape.spans.size(), shape.row_of(point.y + reach) + 1)):
			var span := shape.spans[row]
			var nearest := Vector2(clampf(point.x, span.x, span.y), clampf(point.y, shape.top + row * WaterShape.ROW, shape.top + (row + 1) * WaterShape.ROW))
			var distance := point.distance_to(nearest)
			if distance > reach: continue
			var weight := 1.0 / pow(distance + 12.0, 3.0)
			weight_sum += weight
			flow_sum += weight * shape.flow[row]
			if distance < result.distance:
				result.distance = distance
				result.point = nearest
				result.pollution = world.pollution_at(nearest.y) if world is RestorationWorld and shape == world.stream_shape else 0.0
	if weight_sum > 0.0:
		result.flow = flow_sum / weight_sum
		result.running = proximity_gain(result.distance) * result.flow
		result.still = still_proximity_gain(result.distance) * (1.0 - result.flow)
		# Camadas abaixo de 1% são inaudíveis: zeradas para o gerador nem iniciar.
		if result.running < 0.01: result.running = 0.0
		if result.still < 0.01: result.still = 0.0
	return result

static func surface_at(world: Node, point: Vector2, indoors := false) -> String:
	if indoors: return "wood"
	if world is RestorationWorld:
		if RestorationWorld.POND_PIER.has_point(point): return "wood"
	else:
		if (world.bridge_built and VillageWorld.BRIDGE.has_point(point)) or VillageWorld.PIER.has_point(point): return "wood"
	var water := nearest_water(world, point)
	if water.distance == 0.0: return "water"
	if water.distance <= 22.0: return "sand"
	var trails: Array = RestorationWorld.CLEARING_TRAILS if world is RestorationWorld else VillageWorld.TRAILS
	for rect: Rect2 in trails:
		if rect.has_point(point): return "dirt"
	return "grass"

## Chão molhado: com chuva, grama/terra/areia viram variantes encharcadas e qualquer
## chão (menos madeira e água) sobre uma poça visível vira "puddle". Sem chuva, nada muda.
static func wet_surface(surface: String, wet: bool, puddle := false) -> String:
	if not wet or surface == "wood" or surface == "water": return surface
	if puddle: return "puddle"
	match surface:
		"grass": return "wet_grass"
		"dirt": return "mud"
		"sand": return "wet_sand"
	return surface

## Está chovendo agora: chuva pedida/tocando no AudioManager ou a RainLayer da cena ativa.
func ground_wet(scene: Node) -> bool:
	if manager.rain_target > 0.0 or manager.rain_amount > 0.0: return true
	return scene != null and "weather" in scene and scene.weather != null and scene.weather.raining

## O ponto está numa poça visível (RainLayer: puddle_spots e puddle_fill)?
static func on_puddle(scene: Node, point: Vector2) -> bool:
	if scene == null or not "weather" in scene or scene.weather == null: return false
	var layer: Node = scene.weather
	if layer.wetness <= 0.0: return false
	for spot: Dictionary in layer.puddle_spots:
		var offset: Vector2 = point - spot.center
		var half: Vector2 = spot.size * 0.5 + Vector2(4, 3) # Pés têm largura: pequena folga.
		if absf(offset.x) > half.x or absf(offset.y) > half.y: continue
		if layer.puddle_fill(spot) >= 0.5 and pow(offset.x / half.x, 2.0) + pow(offset.y / half.y, 2.0) <= 1.0:
			return true
	return false

func shutdown() -> void:
	bird_player.stop()
	bird_player.stream = null
	river_player.stop_rain()
	river_player.stream = null
	still_player.stop_rain()
	still_player.stream = null
	for player in step_players:
		player.stop()
		player.stream = null
	step_cache.clear()
	bird_pool.clear()
