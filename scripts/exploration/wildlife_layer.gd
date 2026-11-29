class_name WildlifeLayer
extends Node2D
## Vida da vila que acompanha a Saúde de VerdeVale: pássaros pousados (telhados, copas,
## cercas e bancos) que levantam voo quando o jogador chega perto e pousam em outro lugar,
## bandos que cruzam o céu, borboletas nos canteiros e, aos 100%, bandeirinhas na praça.
## Camada própria e barata: poucos sprites desenhados por código e um _process leve. O
## cenário estático da vila nunca é redesenhado por causa dela.

## Por faixa de saúde (0, 25, 50, 75 e 100%).
const PERCHED := [2, 4, 6, 8, 10]
const FLOCK_SIZE := [2, 3, 4, 5, 6]
const FLOCK_EVERY := [22.0, 16.0, 12.0, 9.0, 7.0]
const BUTTERFLIES := [0, 2, 4, 7, 10]
const BUTTERFLY_COLORS := [Color("f2d23c"), Color("f0a040"), Color("f4f1e4"), Color("6fa8dc"), Color("e48aa8")]
const FLUSH_RADIUS := 58.0
const FLY_SPEED := 120.0

var world: Node2D
var band := 0
var perches: Array[Vector2] = []
var flower_spots: Array[Vector2] = []
var bunting: Array = []
var birds: Array[Dictionary] = []
var flocks: Array[Dictionary] = []
var butterflies: Array[Dictionary] = []
var clock := 0.0
var flock_timer := 4.0
var rng := RandomNumberGenerator.new()
## Quantos quadros foram desenhados (testes de desempenho).
var redraws := 0

func setup(owner_world: Node2D, perch_points: Array[Vector2], flowers: Array[Vector2], bunting_lines: Array) -> void:
	world = owner_world
	perches = perch_points
	flower_spots = flowers
	bunting = bunting_lines
	rng.seed = 20261129
	_place_in_canvas()
	_populate()

## No jogo, a fauna é o céu: acima de props e personagens (z absoluto 1900) e abaixo da
## HUD, que fica numa CanvasLayer. Como fundo (tela de título, prévia de capítulos) ela
## divide o canvas com a interface: fica no z do próprio mundo e por último dentro dele,
## então aparece sobre o cenário e por baixo do logo, do menu e das janelas.
func _place_in_canvas() -> void:
	if in_game():
		z_as_relative = false
		z_index = 1900
	else:
		z_as_relative = true
		z_index = 0
		# O cenário da prévia é movido para o fim do mundo no sinal `ready`; a fauna vai
		# para depois dele em seguida.
		move_to_front.call_deferred()

## Verdadeiro na cena de exploração (o mundo pertence a uma cena com jogador).
func in_game() -> bool:
	var host := world.get_parent() if world != null else null
	return host != null and "player_position" in host

func set_band(value: int) -> void:
	value = clampi(value, 0, 4)
	if value == band and not birds.is_empty():
		return
	band = value
	_populate()

func perched_count() -> int:
	var total := 0
	for bird in birds:
		if bird.state == "perch": total += 1
	return total

func flying_count() -> int:
	var total := birds.size() - perched_count()
	for flock in flocks: total += flock.members.size()
	return total

## Ponto do jogador (cena de exploração); a tela de título não tem jogador.
func _player() -> Vector2:
	var host := world.get_parent() if world != null else null
	if host != null and "player_position" in host:
		return host.player_position
	return Vector2.INF

func _populate() -> void:
	birds.clear()
	butterflies.clear()
	var free := range(perches.size())
	for i in mini(PERCHED[band], perches.size()):
		var pick: int = free.pop_at(rng.randi_range(0, free.size() - 1))
		birds.append({"state": "perch", "perch": pick, "pos": perches[pick], "species": rng.randi_range(0, 3), "facing": 1 if rng.randf() < 0.5 else -1, "timer": rng.randf_range(1.0, 6.0), "peck": false, "vel": Vector2.ZERO, "target": -1, "wander": rng.randf_range(10.0, 30.0)})
	for i in mini(BUTTERFLIES[band], flower_spots.size() * 2):
		var home: Vector2 = flower_spots[(i * 7) % flower_spots.size()] if not flower_spots.is_empty() else Vector2.ZERO
		butterflies.append({"home": home + Vector2(rng.randf_range(-10, 10), rng.randf_range(-14, -4)), "phase": rng.randf_range(0, TAU), "speed": rng.randf_range(0.5, 0.9), "color": BUTTERFLY_COLORS[i % BUTTERFLY_COLORS.size()], "pos": home})
	flock_timer = minf(flock_timer, 3.0)
	queue_redraw()

func _occupied(index: int) -> bool:
	for bird in birds:
		if bird.perch == index or bird.target == index:
			return true
	return false

## Poleiro livre longe do jogador, para onde o pássaro vai pousar.
func _free_perch(from: Vector2) -> int:
	var player := _player()
	var best := -1
	var best_score := INF
	for attempt in 8:
		var index := rng.randi_range(0, perches.size() - 1)
		if _occupied(index):
			continue
		var point := perches[index]
		if player != Vector2.INF and point.distance_to(player) < FLUSH_RADIUS * 2.0:
			continue
		var score := absf(point.distance_to(from) - 260.0)
		if score < best_score:
			best_score = score
			best = index
	return best

func _process(delta: float) -> void:
	if world == null:
		return
	delta = minf(delta, 0.1)
	clock += delta
	var player := _player()
	for bird in birds:
		_update_bird(bird, delta, player)
	_update_flocks(delta)
	for b in butterflies:
		var t: float = clock * b.speed + b.phase
		b.pos = b.home + Vector2(sin(t * 1.3) * 16.0 + sin(t * 3.1) * 4.0, cos(t * 0.9) * 8.0 + sin(t * 4.7) * 2.0)
	queue_redraw()

func _update_bird(bird: Dictionary, delta: float, player: Vector2) -> void:
	match bird.state:
		"perch":
			bird.timer -= delta
			if bird.timer <= 0.0:
				# Bica, vira ou, às vezes, troca de poleiro por conta própria.
				bird.timer = rng.randf_range(0.6, 3.5)
				var roll := rng.randf()
				if roll < 0.45:
					bird.peck = not bird.peck
				elif roll < 0.8:
					bird.facing = -bird.facing
					bird.peck = false
				else:
					bird.wander -= 1.0
			bird.wander -= delta
			var scared: bool = player != Vector2.INF and player.distance_to(bird.pos) < FLUSH_RADIUS
			if scared or bird.wander <= 0.0:
				_take_off(bird, player)
		"flee":
			bird.pos += bird.vel * delta
			bird.timer -= delta
			if bird.timer <= 0.0:
				bird.target = _free_perch(bird.pos)
				bird.state = "travel" if bird.target >= 0 else "flee"
				bird.timer = 1.0
		"travel":
			var goal: Vector2 = perches[bird.target]
			var to_goal: Vector2 = goal - bird.pos
			if to_goal.length() < 3.0:
				bird.pos = goal
				bird.perch = bird.target
				bird.target = -1
				bird.state = "perch"
				bird.peck = false
				bird.timer = rng.randf_range(1.0, 4.0)
				bird.wander = rng.randf_range(14.0, 40.0)
			else:
				bird.vel = bird.vel.lerp(to_goal.normalized() * FLY_SPEED, minf(1.0, delta * 3.0))
				bird.pos += bird.vel * delta
				bird.facing = 1 if bird.vel.x >= 0.0 else -1

func _take_off(bird: Dictionary, player: Vector2) -> void:
	var away := Vector2(rng.randf_range(-1, 1), -1).normalized()
	if player != Vector2.INF:
		away = (bird.pos - player).normalized() + Vector2(0, -0.8)
		if away.length() < 0.1:
			away = Vector2(0, -1)
	bird.vel = away.normalized() * FLY_SPEED
	bird.facing = 1 if bird.vel.x >= 0.0 else -1
	bird.state = "flee"
	bird.perch = -1
	bird.peck = false
	bird.timer = rng.randf_range(0.7, 1.3)

func _update_flocks(delta: float) -> void:
	flock_timer -= delta
	var area: Rect2 = world.call("bounds") if world.has_method("bounds") else Rect2(0, 0, 1600, 1088)
	if flock_timer <= 0.0:
		flock_timer = FLOCK_EVERY[band] * rng.randf_range(0.8, 1.25)
		var direction := 1 if rng.randf() < 0.5 else -1
		var start := Vector2(area.position.x - 30.0 if direction > 0 else area.end.x + 30.0, rng.randf_range(area.position.y + 60.0, area.end.y - 120.0))
		spawn_flock(start, direction)
		flocks[-1].speed = rng.randf_range(70.0, 95.0)
	_move_flocks(delta, area)

## Solta um bando agora, a partir de `start` (capturas e testes).
func spawn_flock(start: Vector2, direction: int) -> void:
	var members: Array[Vector2] = []
	for i in FLOCK_SIZE[band]:
		members.append(Vector2(-direction * (i / 2 + 1) * 11.0 if i > 0 else 0.0, (i / 2 + 1) * (7.0 if i % 2 else -7.0) if i > 0 else 0.0))
	flocks.append({"pos": start, "dir": direction, "speed": 80.0, "members": members, "species": rng.randi_range(0, 3), "phase": rng.randf_range(0, TAU)})

func _move_flocks(delta: float, area: Rect2) -> void:
	for i in range(flocks.size() - 1, -1, -1):
		var flock: Dictionary = flocks[i]
		flock.pos += Vector2(flock.dir * flock.speed * delta, sin(clock * 1.7 + flock.phase) * 6.0 * delta)
		if flock.pos.x < area.position.x - 120.0 or flock.pos.x > area.end.x + 120.0:
			flocks.remove_at(i)

func _draw() -> void:
	redraws += 1
	if band >= 4:
		for line in bunting:
			VillageDecor.draw_pole(self, line[0] + Vector2(0, 44), 46)
			VillageDecor.draw_pole(self, line[1] + Vector2(0, 44), 46)
			VillageDecor.draw_bunting(self, line[0], line[1], sin(clock * 1.6 + line[0].x) * 1.5)
	for b in butterflies:
		VillageDecor.draw_butterfly(self, b.pos, b.color, int(clock * 9.0 + b.phase * 3.0))
	for bird in birds:
		if bird.state == "perch":
			VillageDecor.draw_bird_perched(self, bird.pos, bird.species, bird.facing, bird.peck)
		else:
			VillageDecor.draw_bird_flying(self, bird.pos, bird.species, bird.facing, int(clock * 14.0 + bird.species), 14.0)
	for flock in flocks:
		var k := 0
		for offset: Vector2 in flock.members:
			VillageDecor.draw_bird_flying(self, flock.pos + offset, flock.species + k % 2, flock.dir, int(clock * 10.0 + k), 26.0)
			k += 1
