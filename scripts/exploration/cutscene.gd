class_name Cutscene
extends RefCounted
## Roteiro de cena animada. Cada passo é um dicionário com "do":
##   cam (to, zoom, t, through)  câmera desliza até um ponto (ease cúbico; "through"
##                               não para no ponto: segue direto para o próximo "cam")
##   walk (who, to, t)          Lia ou o jogador caminha até um ponto
##   face (who, dir)            vira o personagem
##   say (pages)                diálogo; a cena continua quando o jogador avança
##   title (text, sub, t)       cartela de título
##   tint (color, t)            luz do mundo (amanhecer, tempestade, pôr do sol)
##   tween (fn, from, to, t)    anima qualquer valor do mundo
##   rain (on) / flash (amp) / shake (t, amp) / sfx (freq) / call (fn) / wait (t) / sync
##   thunder (intensity, distance) som em cache, atraso conforme distância (0 a 1)
## "wait": false deixa o passo correndo em paralelo; "sync" espera todos terminarem.
## Esc pula: todos os passos restantes aplicam o estado final, sem diálogos.
const BLOCKING := {"cam": true, "walk": true, "tint": false, "tween": true, "wait": true, "title": true, "shake": false}
var host: Node
var steps: Array = []
var index := 0
var running: Array = []
var blocking: Dictionary = {}
var active := false
var in_dialogue := false
var on_done: Callable
## Velocidade da câmera (faixa válida/s e zoom-log/s) herdada pelo próximo "cam": sem trancos.
var cam_velocity := Vector2.ZERO
var zoom_velocity := 0.0

func start(owner: Node, script: Array, done: Callable = Callable()) -> void:
	host = owner
	steps = script
	index = 0
	running.clear()
	blocking = {}
	in_dialogue = false
	on_done = done
	cam_velocity = Vector2.ZERO
	zoom_velocity = 0.0
	active = true
	host._cinema_enter()
	_next()

func advance(delta: float) -> void:
	if not active:
		return
	for task in running.duplicate():
		if _update(task, delta):
			running.erase(task)
	var leftover := 0.0
	if not blocking.is_empty():
		if blocking.step.do == "sync":
			if running.is_empty(): blocking = {}
		elif _update(blocking, delta):
			leftover = blocking.get("overflow", 0.0)
			blocking = {}
	_next()
	# Sobra do quadro vai para o próximo movimento de câmera: sem quadro parado na emenda.
	if leftover > 0.0 and not blocking.is_empty() and blocking.step.do == "cam" and blocking.time == 0.0:
		_update(blocking, leftover)

func skip() -> void:
	if not active:
		return
	host.get_node("/root/AudioManager").stop_thunder()
	if in_dialogue:
		host._abort_dialogue()
		in_dialogue = false
	if not blocking.is_empty() and blocking.step.do != "sync":
		_update(blocking, INF)
	for task in running:
		_update(task, INF)
	running.clear()
	blocking = {}
	while index < steps.size():
		var step: Dictionary = steps[index]
		index += 1
		match step.do:
			"cam":
				host.cine_cam = step.to
				host.cine_zoom = step.get("zoom", host.cine_zoom)
			"walk": host.cine_actor(step.who, step.to, Vector2.ZERO, false)
			"face": host.cine_actor(step.who, host.cine_actor_position(step.who), step.dir, false)
			"tint": host.set_world_tint(step.color)
			"tween": step.fn.call(float(step.to))
			"rain": host.set_rain(step.on)
			"call": step.fn.call()
	cam_velocity = Vector2.ZERO
	zoom_velocity = 0.0
	if host.has_method("cinema_settle"):
		host.cinema_settle()
	_end()

func _next() -> void:
	while active and blocking.is_empty() and not in_dialogue:
		if index >= steps.size():
			if running.is_empty():
				_end()
			else:
				blocking = {"step": {"do": "sync"}}
			return
		var step: Dictionary = steps[index]
		index += 1
		_begin(step)

func _begin(step: Dictionary) -> void:
	var task := {"step": step, "time": 0.0}
	if holds_camera(step):
		# O tempo passa com a câmera parada: o próximo "cam" parte do repouso.
		cam_velocity = Vector2.ZERO
		zoom_velocity = 0.0
	match step.do:
		"cam":
			_begin_cam(task)
		"walk":
			task.from = host.cine_actor_position(step.who)
		"tint":
			task.from = host.world_tint()
		"title":
			host._cinema_title(step.get("text", ""), step.get("sub", ""), float(step.t))
		"shake":
			host.cine_shake_time = 0.0
		"wait", "tween":
			pass
		"say":
			in_dialogue = true
			host._begin_dialogue(step.pages, _dialogue_done)
			return
		"call":
			step.fn.call()
			return
		"face":
			host.cine_actor(step.who, host.cine_actor_position(step.who), step.dir, false)
			return
		"rain":
			host.set_rain(step.on)
			return
		"flash":
			if host.has_method("rain_flash"):
				host.rain_flash(float(step.get("amp", 1.0)))
			return
		"thunder":
			host.get_node("/root/AudioManager").play_thunder(float(step.get("intensity", 1.0)), float(step.get("distance", 0.0)))
			return
		"sfx":
			host._chime(float(step.get("freq", 660)))
			return
		"sync":
			blocking = {"step": step}
			return
		_:
			push_warning("Passo de cutscene desconhecido: " + str(step.do))
			return
	if step.get("wait", BLOCKING.get(step.do, true)):
		blocking = task
	else:
		running.append(task)

## Trajeto de Hermite cúbico: parte com a velocidade herdada e chega parada (ou, com
## "through", com a velocidade que leva suavemente ao próximo "cam"). O zoom anda em
## escala logarítmica, então aproximar e afastar têm o mesmo ritmo visual. Os pontos
## já respeitam os limites do mapa: a câmera nunca "bate" na borda no meio do trajeto.
func _begin_cam(task: Dictionary) -> void:
	var step: Dictionary = task.step
	var duration := maxf(float(step.get("t", 0.0)), 0.001)
	var zoom_to := float(step.get("zoom", host.cine_zoom))
	task.from = _to_u(host.cine_cam, host.cine_zoom)
	task.from_zoom = log(maxf(host.cine_zoom, 0.01))
	task.to = _to_u(step.to, zoom_to)
	task.to_zoom = log(maxf(zoom_to, 0.01))
	task.v0 = cam_velocity * duration
	task.z0 = zoom_velocity * duration
	task.v1 = Vector2.ZERO
	task.z1 = 0.0
	if step.get("through", false):
		var following := _next_cam()
		if not following.is_empty():
			var next_zoom := float(following.get("zoom", zoom_to))
			var next_t := maxf(float(following.get("t", 1.0)), 0.001)
			var next_to := _to_u(following.to, next_zoom)
			# Catmull-Rom com tempos desiguais: tangente pelo ponto anterior e o seguinte.
			var velocity: Vector2 = (next_to - (task.from as Vector2)) / (duration + next_t)
			var zoom_speed := (log(maxf(next_zoom, 0.01)) - float(task.from_zoom)) / (duration + next_t)
			task.v1 = velocity * duration
			task.z1 = zoom_speed * duration
			task.exit_velocity = velocity
			task.exit_zoom = zoom_speed
	cam_velocity = Vector2.ZERO
	zoom_velocity = 0.0

## A posição anda em coordenadas relativas à faixa de centros válidos para o zoom
## atual (0 = borda esquerda/topo, 1 = direita/base): o trajeto respeita os limites do
## mapa enquanto o zoom muda, sem a câmera "bater" na borda e parar de repente.
func _range(zoom: float) -> Rect2:
	return host.cine_range(zoom) if host.has_method("cine_range") else Rect2(-1e6, -1e6, 2e6, 2e6)

func _to_u(point: Vector2, zoom: float) -> Vector2:
	var area := _range(zoom)
	var u := Vector2(0.5, 0.5)
	for axis in 2:
		if area.size[axis] > 0.001:
			u[axis] = clampf((point[axis] - area.position[axis]) / area.size[axis], 0.0, 1.0)
	return u

func _from_u(u: Vector2, zoom: float) -> Vector2:
	var area := _range(zoom)
	return area.position + u.clamp(Vector2.ZERO, Vector2.ONE) * area.size

## Passos instantâneos (sem duração).
const INSTANT := ["face", "rain", "flash", "thunder", "sfx", "call"]

## Passo que faz o tempo passar com a câmera parada: qualquer passo bloqueante com
## duração que não seja "cam" (inclusive tint/shake com "wait": true, diálogo e sync).
## Depois dele o próximo "cam" parte do repouso, e um "through" antes dele para no ponto.
static func holds_camera(step: Dictionary) -> bool:
	if step.do == "cam" or INSTANT.has(step.do):
		return false
	if step.do in ["say", "sync"]:
		return true
	return bool(step.get("wait", BLOCKING.get(step.do, true)))

func _next_cam() -> Dictionary:
	for i in range(index, steps.size()):
		var step: Dictionary = steps[i]
		if step.do == "cam":
			return step
		if holds_camera(step):
			return {}
	return {}

static func hermite(p0: Variant, m0: Variant, p1: Variant, m1: Variant, s: float) -> Variant:
	var s2 := s * s
	var s3 := s2 * s
	return p0 * (2.0 * s3 - 3.0 * s2 + 1.0) + m0 * (s3 - 2.0 * s2 + s) + p1 * (-2.0 * s3 + 3.0 * s2) + m1 * (s3 - s2)

## Ease in/out cúbico.
static func ease_cubic(x: float) -> float:
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5

func _update(task: Dictionary, delta: float) -> bool:
	var step: Dictionary = task.step
	var duration := maxf(float(step.get("t", 0.0)), 0.001)
	task.overflow = maxf(0.0, task.time + delta - duration) if delta < INF else 0.0
	task.time = minf(task.time + delta, duration)
	# Tolerância de arredondamento: 3,2 s a 60 qps termina no quadro 192, não num 193 vazio.
	if duration - task.time < 1e-5:
		task.time = duration
	var linear: float = task.time / duration
	var eased := ease_cubic(linear)
	var done: bool = task.time >= duration
	match step.do:
		"cam":
			host.cine_zoom = exp(float(hermite(task.from_zoom, task.z0, task.to_zoom, task.z1, linear)))
			host.cine_cam = _from_u(hermite(task.from, task.v0, task.to, task.v1, linear), host.cine_zoom)
			if done:
				cam_velocity = task.get("exit_velocity", Vector2.ZERO)
				zoom_velocity = task.get("exit_zoom", 0.0)
		"walk":
			var from: Vector2 = task.from
			var to: Vector2 = step.to
			var direction := to - from
			var facing := Vector2(signf(direction.x), 0) if absf(direction.x) > absf(direction.y) else Vector2(0, signf(direction.y))
			host.cine_actor(step.who, from.lerp(to, linear), facing, not done)
		"tint":
			host.set_world_tint((task.from as Color).lerp(step.color, eased))
		"tween":
			step.fn.call(lerpf(float(step.from), float(step.to), eased))
		"shake":
			# Impacto curto e amortecido (quadrático): forte no início, some sem degrau.
			var falloff := 1.0 - linear
			host.cine_shake = 0.0 if done else float(step.get("amp", 5.0)) * falloff * falloff
	return done

func _dialogue_done() -> void:
	in_dialogue = false

func _end() -> void:
	if not active:
		return
	active = false
	host.cine_shake = 0.0
	host._cinema_exit()
	var callback := on_done
	on_done = Callable()
	if callback.is_valid():
		callback.call()
