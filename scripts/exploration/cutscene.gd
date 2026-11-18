class_name Cutscene
extends RefCounted
## Roteiro de cena animada. Cada passo é um dicionário com "do":
##   cam (to, zoom, t)          câmera desliza até um ponto
##   walk (who, to, t)          Lia ou o jogador caminha até um ponto
##   face (who, dir)            vira o personagem
##   say (pages)                diálogo; a cena continua quando o jogador avança
##   title (text, sub, t)       cartela de título
##   tint (color, t)            luz do mundo (amanhecer, tempestade, pôr do sol)
##   tween (fn, from, to, t)    anima qualquer valor do mundo
##   rain (on) / shake (t, amp) / sfx (freq) / call (fn) / wait (t) / sync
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

func start(owner: Node, script: Array, done: Callable = Callable()) -> void:
	host = owner
	steps = script
	index = 0
	running.clear()
	blocking = {}
	in_dialogue = false
	on_done = done
	active = true
	host._cinema_enter()
	_next()

func advance(delta: float) -> void:
	if not active:
		return
	for task in running.duplicate():
		if _update(task, delta):
			running.erase(task)
	if not blocking.is_empty():
		if blocking.step.do == "sync":
			if running.is_empty(): blocking = {}
		elif _update(blocking, delta):
			blocking = {}
	_next()

func skip() -> void:
	if not active:
		return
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
	match step.do:
		"cam":
			task.from = host.cine_cam
			task.from_zoom = host.cine_zoom
		"walk":
			task.from = host.cine_actor_position(step.who)
		"tint":
			task.from = host.world_tint()
		"title":
			host._cinema_title(step.get("text", ""), step.get("sub", ""), float(step.t))
		"shake":
			pass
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

func _update(task: Dictionary, delta: float) -> bool:
	var step: Dictionary = task.step
	var duration := maxf(float(step.get("t", 0.0)), 0.001)
	task.time = minf(task.time + delta, duration)
	var linear: float = task.time / duration
	var eased := smoothstep(0.0, 1.0, linear)
	var done: bool = task.time >= duration
	match step.do:
		"cam":
			host.cine_cam = (task.from as Vector2).lerp(step.to, eased)
			host.cine_zoom = lerpf(task.from_zoom, float(step.get("zoom", task.from_zoom)), eased)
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
			host.cine_shake = 0.0 if done else float(step.get("amp", 5.0)) * (1.0 - linear)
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
