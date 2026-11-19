class_name FieldAction
extends RefCounted
## A ação só altera inventário e mundo no fim do gesto, nunca no primeiro clique.
## O corpo usa os quadros desenhados de assets/art/player_actions.png; ferramentas e
## itens são desenhados por código, presos ao ponto da mão de cada quadro
## (CharacterArt.ACTION_HANDS). Cada tipo tem a própria sequência de quadros, o próprio
## item na mão em cada fase e efeitos no chão/água (docs/animacao-personagens.md).
const DURATIONS := {"pickup": 1.1, "salvage": 1.4, "barrier": 1.5, "dig": 1.8, "plant": 2.0, "water": 1.6, "repair": 2.2, "inspect": 1.5, "valve": 2.0, "filter": 2.2, "fill": 1.6, "sample": 1.4}
## Fração do gesto em que as mãos fecham sobre o item e ele sai do chão.
const GRAB_AT := 0.45
const GRABS := {"pickup": GRAB_AT, "salvage": 0.35}
## hold(): fração do gesto em que a pose fica parada enquanto uma janela está aberta.
const HOLD_AT := {"sample": 0.8, "inspect": 0.5, "fill": 0.5, "valve": 0.5, "filter": 0.7, "barrier": 0.75, "plant": 0.65}
const DEFAULT_SPECIES := "Ipê-amarelo"
const SAMPLE_WATER := Color(0.45, 0.41, 0.29, 0.92)
const CAN_WATER := Color(0.55, 0.78, 0.84, 0.95)
## Antes do gesto o jogador dá alguns passos até ficar com o alvo ao alcance das mãos.
const APPROACH_SPEED := 160.0
const MAX_APPROACH := 0.45
## Onde as mãos/ferramenta trabalham, relativo ao pé, para quem olha para a direita/baixo/cima.
const REACH := {
	"pickup": [Vector2(8, 0), Vector2(0, 6), Vector2(0, -6)],
	"salvage": [Vector2(8, 0), Vector2(0, 6), Vector2(0, -6)],
	"plant": [Vector2(11, 0), Vector2(0, 7), Vector2(0, -6)],
	"barrier": [Vector2(11, 0), Vector2(0, 7), Vector2(0, -6)],
	"dig": [Vector2(18, 2), Vector2(0, 12), Vector2(0, -10)],
	"water": [Vector2(22, 2), Vector2(0, 14), Vector2(0, -12)],
	"repair": [Vector2(14, 0), Vector2(0, 10), Vector2(0, -10)],
	"inspect": [Vector2(14, 0), Vector2(0, 10), Vector2(0, -10)],
	"valve": [Vector2(14, 0), Vector2(0, 10), Vector2(0, -10)],
	"filter": [Vector2(12, 0), Vector2(0, 9), Vector2(0, -8)],
	"fill": [Vector2(12, 2), Vector2(0, 9), Vector2(0, -7)],
	"sample": [Vector2(12, 0), Vector2(0, 8), Vector2(0, -7)],
}
var kind := ""
var elapsed := 0.0
var duration := 1.0
var gesture := 1.0
var lead := 0.0
var target := Vector2.ZERO
var actor := Vector2.ZERO
var origin := Vector2.ZERO
var approach := Vector2.ZERO
var completed: Callable
var active := false
## Pose mantida por hold() (sem prazo nem callback) enquanto uma janela está aberta.
var holding := false
var hold_time := 0.0
## Espécie da muda do plantio (lida dos argumentos do callback; ipê no tutorial).
var species := DEFAULT_SPECIES

## Ponto onde o jogador deve ficar para alcançar `point` olhando em `facing` (4 direções).
static func stand_point(type: String, point: Vector2, facing: Vector2) -> Vector2:
	var reach: Array = REACH.get(type, REACH.repair)
	var dir := CharacterArt.cardinal(facing)
	var offset: Vector2 = reach[1] if dir == Vector2.DOWN else reach[2] if dir == Vector2.UP else reach[0] * Vector2(dir.x, 1)
	return point - offset

static func _species_of(callback: Callable) -> String:
	if callback.is_valid():
		for argument in callback.get_bound_arguments():
			if argument is String and argument != "":
				return argument
	return DEFAULT_SPECIES

func start(type: String, point: Vector2, callback: Callable, walk := Vector2.ZERO) -> void:
	kind = type
	target = point
	completed = callback
	elapsed = 0
	origin = actor
	holding = false
	species = _species_of(callback)
	approach = walk.limit_length(APPROACH_SPEED * MAX_APPROACH) if walk.length() > 10.0 else Vector2.ZERO
	lead = approach.length() / APPROACH_SPEED
	gesture = DURATIONS.get(type, 1.2)
	duration = lead + gesture
	active = true

## Mantém a pose de `type` (por padrão a da última ação) parada, com um leve movimento,
## enquanto uma janela/minigame está aberta: sem prazo, sem callback, sem barra.
## release() solta; cancel() (Esc no mundo) também.
func hold(type: String = "", point: Variant = null) -> void:
	if type != "":
		kind = type
	if point is Vector2:
		target = point
	completed = Callable()
	origin = actor
	approach = Vector2.ZERO
	lead = 0.0
	gesture = DURATIONS.get(kind, 1.2)
	duration = gesture
	elapsed = gesture * float(HOLD_AT.get(kind, 0.6))
	hold_time = 0.0
	holding = true
	active = true

func release() -> void:
	holding = false
	active = false
	completed = Callable()

func advance(delta: float) -> bool:
	if not active: return false
	if holding:
		hold_time += delta
		return false
	elapsed = minf(elapsed + delta, duration)
	if elapsed < duration: return false
	active = false
	var callback := completed
	completed = Callable()
	if callback.is_valid(): callback.call()
	return true

func progress() -> float:
	return clampf(elapsed / duration, 0, 1)

## Progresso só do gesto (0 enquanto ainda caminha até o alvo).
func gesture_progress() -> float:
	if holding:
		return float(HOLD_AT.get(kind, 0.6))
	return clampf((elapsed - lead) / gesture, 0, 1)

func approaching() -> bool:
	return active and not holding and elapsed < lead

## Posição desejada do jogador agora (os passos de aproximação).
func actor_goal() -> Vector2:
	if lead <= 0.0:
		return origin
	return origin + approach * clampf(elapsed / lead, 0, 1)

func item_lifted() -> bool:
	return active and GRABS.has(kind) and not approaching() and gesture_progress() >= GRABS[kind]

func cancel() -> void:
	active = false
	holding = false
	completed = Callable()

static func _seq(g: float, steps: Array) -> String:
	for step in steps:
		if g < step[0]:
			return step[1]
	return steps[-1][1]

## Repete `frames` `cycles` vezes entre `from` e `to` (cada quadro com a mesma fatia).
static func _alt(g: float, from: float, to: float, cycles: float, frames: Array) -> String:
	var phase := fposmod((g - from) / (to - from) * cycles, 1.0)
	return frames[mini(int(phase * frames.size()), frames.size() - 1)]

static func _phase(g: float, from: float, to: float, cycles: float) -> float:
	return fposmod(clampf((g - from) / (to - from), 0, 0.9999) * cycles, 1.0)

## Nome do quadro de ação (coluna de CharacterArt.ACTION_COLUMNS) no momento atual.
func frame() -> String:
	var g := gesture_progress()
	match kind:
		"pickup":
			return "pickup_0" if g < 0.2 else "pickup_1" if g < GRAB_AT else "pickup_2" if g < 0.64 else "pickup_3"
		"salvage":
			# Agacha, puxa o saco para o lado, enrola a mangueira e levanta com o rolo.
			if g < 0.35: return _seq(g, [[0.1, "pickup_0"], [0.22, "pickup_1"], [0.35, "pickup_2"]])
			if g < 0.82: return _alt(g, 0.35, 0.82, 4.0, ["reel_0", "reel_1"])
			return "pickup_0" if g < 0.9 else "pickup_3"
		"barrier":
			# Feixe junto ao quadril, ajoelha na margem, estende a barreira na água e firma a corda.
			return _seq(g, [[0.14, "pickup_3"], [0.28, "kneel_0"], [0.62, "reach_0"], [0.86, "kneel_1"], [2.0, "kneel_0"]])
		"inspect":
			# Agacha com a prancheta e anota (lápis vai e volta).
			if g < 0.12 or g >= 0.92: return "pickup_0"
			return _alt(g, 0.12, 0.92, 5.0, ["squat_0", "squat_1"])
		"repair":
			# Bancada: três marteladas e três passadas de serrote.
			if g < 0.5: return _alt(g, 0.0, 0.5, 3.0, ["tool_0", "tool_0", "tool_1"])
			if g < 0.94: return _alt(g, 0.5, 0.94, 3.0, ["saw_0", "saw_1"])
			return "tool_1"
		"valve":
			# Volante com as duas mãos: mão de cima / de baixo alternando enquanto gira.
			if g < 0.08 or g >= 0.94: return "turn_0"
			return _alt(g, 0.08, 0.94, 4.0, ["turn_0", "turn_1"])
		"filter":
			# Abre a tampa, tira o refil sujo, encaixa o novo e aperta com a chave.
			if g < 0.6: return _seq(g, [[0.1, "pickup_0"], [0.28, "squat_1"], [0.46, "pickup_3"], [0.6, "squat_0"]])
			if g < 0.9: return _alt(g, 0.6, 0.9, 3.0, ["reel_0", "reel_1"])
			return "pickup_0"
		"dig":
			# Posiciona a pá, empurra com o pé e alavanca a terra (3×).
			if g > 0.94: return "tool_2"
			return _alt(g, 0.0, 0.94, 3.0, ["tool_0", "tool_0", "tool_0", "dig_foot", "dig_foot", "dig_foot", "tool_2", "tool_2", "tool_2", "tool_2"])
		"plant":
			# Ajoelha, cava a cova com a mão, põe a muda e aperta a terra.
			if g < 0.2: return "pickup_0" if g < 0.1 else "kneel_0"
			if g < 0.45: return _alt(g, 0.2, 0.45, 3.0, ["kneel_1", "kneel_0"])
			if g < 0.72: return "kneel_0" if g < 0.6 else "kneel_1"
			if g < 0.94: return _alt(g, 0.72, 0.94, 2.0, ["kneel_0", "kneel_1"])
			return "kneel_0"
		"water":
			return "water_0" if g < 0.15 or g > 0.9 else "water_1"
		"fill":
			# Agacha com o regador sob a torneira, segura pela alça e levanta pesado.
			return _seq(g, [[0.12, "pickup_0"], [0.72, "squat_0"], [0.84, "pickup_2"], [2.0, "pickup_3"]])
		"sample":
			# Ajoelha na margem, mergulha o frasco, ergue e observa a água coletada.
			return _seq(g, [[0.12, "pickup_0"], [0.24, "kneel_0"], [0.5, "reach_0"], [0.62, "kneel_0"], [2.0, "squat_0"]])
	return "tool_1"

## O que está nas mãos agora (o desenho e os testes usam o mesmo nome).
func held_item() -> String:
	var g := gesture_progress()
	match kind:
		"pickup": return "planks" if g >= GRAB_AT else ""
		"salvage": return "hose_reel" if g >= GRABS.salvage else ""
		"barrier": return "boom_bundle" if g < 0.28 else "boom" if g < 0.62 else "boom_rope"
		"inspect": return "clipboard"
		"repair": return "hammer" if g < 0.5 else "saw"
		"valve": return "valve_wheel"
		"filter": return "lid" if g < 0.28 else "old_filter" if g < 0.46 else "new_filter" if g < 0.6 else "wrench" if g < 0.9 else ""
		"dig": return "shovel"
		"plant": return "seedling" if g >= 0.45 and g < 0.6 else ""
		"water", "fill": return "watering_can"
		"sample": return "flask"
	return ""

## Ângulo da ferramenta em cada quadro (antes de espelhar para a esquerda).
func _tool_angle(name: String) -> float:
	match kind:
		"dig":
			return {"tool_0": -2.1, "dig_foot": 0.4, "tool_2": 0.05}.get(name, 0.0)
		"repair":
			return {"tool_0": -0.9, "tool_1": 0.6}.get(name, 0.0)
		"water":
			var g := gesture_progress()
			return lerpf(0.1, 0.55, smoothstep(0.1, 0.3, g) * (1.0 - smoothstep(0.86, 0.95, g))) + sin(g * 24.0) * 0.04 * float(name == "water_1")
	return 0.0

## Pequeno deslocamento do corpo: acompanha o giro do volante, pesa ao erguer o regador cheio.
func _body_offset(g: float) -> Vector2:
	if kind == "valve" and g > 0.08 and g < 0.94:
		return Vector2(roundf(sin(_phase(g, 0.08, 0.94, 4.0) * TAU)), 0)
	if kind == "fill" and g >= 0.84 and g < 0.94:
		return Vector2(0, 1)
	return Vector2.ZERO

func draw(canvas: CanvasItem, equipped: bool, facing: Vector2) -> void:
	var dir := CharacterArt.cardinal(facing)
	if approaching():
		var walk := CharacterArt.facing8(approach)
		CharacterArt.draw_player(canvas, Vector2.ZERO, walk, int(elapsed * 9.0) % 4, equipped)
		_draw_carried(canvas, CharacterArt.cardinal(walk))
		_draw_bar(canvas)
		return
	var g := gesture_progress()
	var name := frame()
	var body := _body_offset(g)
	var hand := CharacterArt.action_hand(dir, name) + body
	var side := -1.0 if dir.x < 0 else 1.0
	var behind := dir == Vector2.UP
	var ground := (target - actor).limit_length(26)
	if ground.length() < 6:
		ground = Vector2(0, 8) if dir == Vector2.DOWN else Vector2(0, -6) if dir == Vector2.UP else Vector2(side * 16, 2)
	CharacterArt.draw_shadow(canvas, Vector2.ZERO)
	# O que fica no chão/água atrás do corpo (de costas ou ao lado) vem antes do sprite.
	var ground_first := ground.y <= 2.0
	if ground_first:
		_draw_ground(canvas, dir, side, g, ground, hand)
	if behind:
		# De costas, respingos e lascas acontecem à frente dele, isto é, atrás do corpo.
		_draw_effects(canvas, dir, name, hand, side, g, ground)
		_draw_held(canvas, dir, name, hand, side, g, ground)
	CharacterArt.draw_action(canvas, body, dir, name, equipped)
	if not ground_first:
		_draw_ground(canvas, dir, side, g, ground, hand)
	if not behind:
		_draw_held(canvas, dir, name, hand, side, g, ground)
		_draw_effects(canvas, dir, name, hand, side, g, ground)
	_draw_bar(canvas)

func _put(canvas: CanvasItem, at: Vector2, angle: float, scale: Vector2, paint: Callable) -> void:
	canvas.draw_set_transform(at, angle, scale)
	paint.call()
	canvas.draw_set_transform(Vector2.ZERO)

static func _forward(dir: Vector2) -> Vector2:
	return dir if dir != Vector2.ZERO else Vector2.DOWN

## Itens levados durante os passos de aproximação.
func _draw_carried(canvas: CanvasItem, dir: Vector2) -> void:
	var s := -1.0 if dir.x < 0 else 1.0
	var at := Vector2(s * 7, -19) if dir.x != 0 else Vector2(8, -19)
	match kind:
		"barrier":
			WorldProps.draw_boom_bundle(canvas, at + Vector2(s, 1))
		"water", "fill":
			_put(canvas, at + Vector2(0, -1), 0.0, Vector2(s * 0.8, 0.8), func(): WorldProps.draw_tool(canvas, "water"))
		"dig":
			_put(canvas, at + Vector2(0, -6), -0.5 * s, Vector2(s, 1), func(): WorldProps.draw_tool(canvas, "dig"))
		"sample":
			WorldProps.draw_flask(canvas, at + Vector2(0, 4), 0.0, SAMPLE_WATER)

## Chão e água: o que a ação muda ou deixa ao lado do corpo.
func _draw_ground(canvas: CanvasItem, dir: Vector2, side: float, g: float, ground: Vector2, hand: Vector2) -> void:
	var fwd := _forward(dir)
	var across := Vector2(0, 5) if dir.x != 0 else Vector2(9, 0)
	match kind:
		"salvage":
			if g < GRABS.salvage:
				return
			# O saco desliza para o lado; a mangueira solta encurta enquanto é enrolada.
			var push := smoothstep(GRABS.salvage, GRABS.salvage + 0.12, g)
			WorldProps.draw_small_bag(canvas, ground + across * push + Vector2(side * 2, 0) * push)
			if g < 0.82:
				var left := 1.0 - smoothstep(GRABS.salvage, 0.82, g)
				var reel := _reel_center(dir, hand)
				var tail := reel.lerp(ground - across + fwd * 6, left)
				WorldProps.draw_loose_hose(canvas, reel, tail, 3.0 * left)
		"barrier":
			if g < 0.28:
				return
			# A barreira sai das mãos e assenta na água à frente, boiando.
			var p := smoothstep(0.28, 0.6, g)
			WorldProps.draw_float_boom(canvas, hand + fwd * 2, _water_tip(dir, hand, ground, p), g * 12.0)
		"filter":
			# Caixa do filtro aberta no chão; tampa e refil sujo deixados ao lado.
			var box := ground
			canvas.draw_rect(Rect2(box + Vector2(-6, -3), Vector2(12, 6)), Color("1b2420"))
			canvas.draw_rect(Rect2(box + Vector2(-5, -2), Vector2(10, 4)), Color("3b4a4c"))
			if g < 0.28:
				WorldProps.draw_lid(canvas, box + Vector2(0, 2), smoothstep(0.1, 0.28, g))
			elif g < 0.92:
				WorldProps.draw_lid(canvas, box + across + Vector2(0, 2), 0.0)
			else:
				WorldProps.draw_lid(canvas, box + Vector2(0, 2), 0.0)
			if g >= 0.46:
				WorldProps.draw_filter_cartridge(canvas, box - across + Vector2(0, -2), true)
			if g >= 0.6 and g < 0.92:
				canvas.draw_rect(Rect2(box + Vector2(-3, -4), Vector2(6, 3)), Color("e9efe9"))
		"dig":
			# Terra revolvida cresce a cada pazada; monte de terra ao lado.
			var dug := smoothstep(0.1, 0.95, g)
			canvas.draw_circle(ground, 2.0 + dug * 5.0, Color(0.36, 0.25, 0.16, 0.85))
			canvas.draw_circle(ground + Vector2(-1, -1), 1.0 + dug * 3.0, Color(0.25, 0.17, 0.11, 0.9))
			if dug > 0.2:
				canvas.draw_circle(ground + across + Vector2(0, -1), 1.5 + dug * 2.5, Color("8a6843"))
		"plant":
			# Cova aberta com a mão, muda da espécie posta nela e terra apertada em volta.
			if g >= 0.2 and g < 0.72:
				canvas.draw_circle(ground, 1.5 + smoothstep(0.2, 0.45, g) * 3.0, Color(0.27, 0.18, 0.11, 0.95))
			if g >= 0.2:
				canvas.draw_circle(ground + across * 0.8, 1.0 + smoothstep(0.2, 0.45, g) * 2.0, Color("8a6843"))
			if g >= 0.6:
				var seed_spot := ground + Vector2(0, 1)
				_put(canvas, seed_spot, 0.0, Vector2(0.55, 0.55), func(): WorldProps.draw_seedling(canvas, species, "sown", 0.0, 0))
			if g >= 0.72:
				canvas.draw_rect(Rect2(ground + Vector2(-4, 0), Vector2(8, 2)), Color(0.4, 0.28, 0.17, 0.9))
		"water":
			# Terra molhada escurece aos poucos.
			var soak := smoothstep(0.2, 0.9, g)
			canvas.draw_rect(Rect2((ground + Vector2(-7, -1)).round(), Vector2(14, 3)), Color(0.27, 0.36, 0.38, 0.45 * soak))
		"fill":
			if g >= 0.72:
				return
			# Regador no chão sob a torneira, enchendo.
			var can := ground + (Vector2(-8, -4) if dir == Vector2.DOWN else Vector2(-8, -10))
			var level := smoothstep(0.18, 0.7, g)
			_draw_can(canvas, can, 1.0, level)
		"sample":
			if g >= 0.26 and g < 0.7:
				WorldProps.draw_ripple(canvas, ground, (g - 0.26) / 0.44, 9.0)

## Tudo que fica preso à mão (atrás do corpo quando ele está de costas).
func _draw_held(canvas: CanvasItem, dir: Vector2, name: String, hand: Vector2, side: float, g: float, ground: Vector2) -> void:
	var fwd := _forward(dir)
	match kind:
		"pickup":
			if g < GRAB_AT:
				return
			var fade := 1.0 - smoothstep(0.86, 1.0, g)
			_put(canvas, hand + Vector2(0, 3), 0.0, Vector2(0.5, 0.5), func(): WorldProps.draw_planks(canvas, Vector2(0, 8), fade))
		"salvage":
			if g < GRABS.salvage:
				return
			var wound := smoothstep(GRABS.salvage, 0.82, g)
			var fade := 1.0 - smoothstep(0.9, 1.0, g)
			if g < 0.82:
				WorldProps.draw_hose_reel(canvas, _reel_center(dir, hand), wound, g * 40.0 * side, fade)
			else:
				# Levanta com o rolo enrolado junto ao corpo.
				_put(canvas, hand + Vector2(0, 2), 0.0, Vector2(0.55, 0.55), func(): WorldProps.draw_hose(canvas, Vector2(0, 6), fade))
		"barrier":
			if g < 0.28:
				# Feixe enrolado ao lado do quadril — nunca atravessado na frente do corpo.
				var at := hand + (Vector2(side * 4, 2) if dir.x != 0 else Vector2(7, 1))
				WorldProps.draw_boom_bundle(canvas, at)
			elif g >= 0.6:
				# Corda da barreira firmada na mão/estaca da margem.
				canvas.draw_line(hand, hand + fwd * 3 + Vector2(0, 2), Color("8a6a2a"), 1.0)
		"inspect":
			_draw_clipboard(canvas, dir, hand, side, g)
		"repair":
			if name.begins_with("saw"):
				var saw_angle := (0.1 if name == "saw_0" else 0.02) if dir.x != 0 else (1.35 if dir == Vector2.DOWN else -1.35)
				_put(canvas, hand, side * saw_angle, Vector2(side, 1), func(): WorldProps.draw_saw(canvas))
			else:
				_put(canvas, hand, side * _tool_angle(name), Vector2(side, 1), func(): WorldProps.draw_tool(canvas, "repair"))
		"valve":
			var center := _wheel_center(dir) + _body_offset(g)
			WorldProps.draw_valve_wheel(canvas, center, 6.0, g * TAU * 2.5 * side, center + Vector2(0, 9))
		"filter":
			if g < 0.28:
				return
			if g < 0.46:
				WorldProps.draw_filter_cartridge(canvas, hand + Vector2(0, -2), true)
			elif g < 0.6:
				WorldProps.draw_filter_cartridge(canvas, hand.lerp(ground + Vector2(0, -3), smoothstep(0.5, 0.6, g)), false)
			elif g < 0.9:
				var turn := sin(_phase(g, 0.6, 0.9, 3.0) * TAU) * 0.6
				var toward := (ground - hand).angle() if (ground - hand).length() > 1.0 else PI * 0.5
				_put(canvas, hand, toward + turn, Vector2.ONE, func(): WorldProps.draw_wrench(canvas))
		"dig":
			_put(canvas, hand, side * _tool_angle(name), Vector2(side, 1), func(): WorldProps.draw_tool(canvas, "dig"))
		"plant":
			if g >= 0.45 and g < 0.6:
				_put(canvas, hand + Vector2(0, 1), 0.0, Vector2(0.45, 0.45), func(): WorldProps.draw_seedling(canvas, species, "sown", 0.0, 0))
		"water":
			_put(canvas, hand, side * _tool_angle(name), Vector2(side, 1), func(): WorldProps.draw_tool(canvas, "water"))
		"fill":
			if g < 0.72:
				return
			# Regador cheio: segura pela alça, pende um pouco (peso).
			var tilt := 0.12 * side * (1.0 - smoothstep(0.84, 1.0, g))
			_put(canvas, hand + Vector2(-side * 3, 0), tilt, Vector2(side * 0.85, 0.85), _paint_can.bind(canvas, 1.0))
		"sample":
			var fill := smoothstep(0.38, 0.5, g)
			var at := hand + Vector2(0, 2)
			if g >= 0.62:
				# Ergue o frasco à frente do peito e observa (no hold, balança devagar).
				at = hand + Vector2(side * 3 if dir.x != 0 else 5, 0) + Vector2(roundf(sin(hold_time * 3.0) * 0.6), 0)
			WorldProps.draw_flask(canvas, at, fill, SAMPLE_WATER)

func _draw_effects(canvas: CanvasItem, dir: Vector2, name: String, hand: Vector2, side: float, g: float, ground: Vector2) -> void:
	match kind:
		"water":
			if name != "water_1":
				return
			var spout := hand + (Vector2(21, 0).rotated(_tool_angle(name)) * Vector2(side, 1))
			var flow := smoothstep(0.15, 0.3, g) * (1.0 - smoothstep(0.85, 0.9, g))
			for i in range(7):
				var drop := fposmod(g * 3.5 + i / 7.0, 1.0)
				var point := spout.lerp(ground + Vector2(float(i - 3) * 2, 0), drop)
				point.y -= sin(drop * PI) * 3.0
				canvas.draw_rect(Rect2(point.round(), Vector2(2, 3)), Color("b7e3ed") * Color(1, 1, 1, flow))
			# Respingos: cada gota que toca o chão espirra dois pingos para os lados.
			for i in range(3):
				var splash := fposmod(g * 3.0 + i / 3.0, 1.0)
				if splash > 0.55:
					continue
				var arc := splash / 0.55
				var lift := Vector2(0, -sin(arc * PI) * 4.0)
				var tint := Color("d9f3f5") * Color(1, 1, 1, flow * (1.0 - arc))
				canvas.draw_rect(Rect2((ground + Vector2(-2 - arc * 6, 0) + lift).round(), Vector2(2, 2)), tint)
				canvas.draw_rect(Rect2((ground + Vector2(1 + arc * 6, 0) + lift).round(), Vector2(2, 2)), tint)
		"dig":
			if name != "tool_2":
				return
			# Terra solta só quando a pá alavanca.
			var phase := _phase(g, 0.0, 0.94, 3.0)
			for i in range(5):
				var fly := clampf((phase - 0.6) / 0.4 + i * 0.07, 0, 1)
				var point := ground + Vector2((i - 2) * 4 * fly * side, -sin(fly * PI) * 9)
				canvas.draw_rect(Rect2(point.round(), Vector2(2, 2)), Color("a47c55"))
		"plant":
			# Terra espirra das mãos ao cavar; poeirinha ao apertar.
			if g >= 0.2 and g < 0.45 and name == "kneel_1":
				var phase := _phase(g, 0.2, 0.45, 3.0)
				for i in range(3):
					var point := ground + Vector2((i - 1) * 4 * phase, -sin(phase * PI) * 5)
					canvas.draw_rect(Rect2(point.round(), Vector2(1, 1)), Color("8a6843"))
			elif g >= 0.72 and g < 0.94 and name == "kneel_1":
				for i in range(2):
					canvas.draw_rect(Rect2((ground + Vector2(-6 + i * 11, -1)).round(), Vector2(2, 1)), Color(0.75, 0.62, 0.45, 0.8))
		"barrier":
			# Respingo quando a barreira toca a água; ondas abrindo em volta.
			var tip := _water_tip(dir, hand, ground, 1.0)
			if g >= 0.5 and g < 0.95:
				WorldProps.draw_ripple(canvas, tip, (g - 0.5) / 0.45, 12.0)
			if g >= 0.55 and g < 0.72:
				var t := (g - 0.55) / 0.17
				for i in range(4):
					var point := tip + Vector2((i - 1.5) * 4 * t, -sin(t * PI) * 7 - i % 2)
					canvas.draw_rect(Rect2(point.round(), Vector2(2, 2)), Color("e7f8f7") * Color(1, 1, 1, 1.0 - t))
		"repair":
			var bench := hand + (Vector2(side * 6, 4) if dir.x != 0 else Vector2(0, 6 if dir == Vector2.DOWN else -4))
			if g < 0.5 and name == "tool_1":
				# Lascas de madeira a cada martelada.
				var t := fposmod((g / 0.5) * 3.0 - 0.67, 1.0) / 0.33
				for i in range(3):
					var point := bench + Vector2((i - 1) * 4 * t, -sin(t * PI) * 5)
					canvas.draw_rect(Rect2(point.round(), Vector2(1, 1)), Color("e1c08a"))
			elif g >= 0.5 and g < 0.94:
				# Serragem caindo sob o corte.
				for i in range(3):
					var fall := fposmod(g * 6.0 + i / 3.0, 1.0)
					canvas.draw_rect(Rect2((bench + Vector2(side * (i - 1) * 2, fall * 8)).round(), Vector2(1, 1)), Color(0.88, 0.75, 0.54, 1.0 - fall))
		"valve":
			# "Rangido": dois risquinhos ao lado do volante a cada meia-volta.
			var phase := _phase(g, 0.08, 0.94, 4.0)
			if g > 0.08 and g < 0.94 and phase > 0.35 and phase < 0.65:
				var center := _wheel_center(dir) + _body_offset(g)
				for i in range(2):
					var at := center + Vector2(side * (9 + i * 3), -4 + i * 2)
					canvas.draw_line(at, at + Vector2(side * 2, -2), Color(1, 1, 1, 0.8), 1.0)
		"fill":
			if g >= 0.15 and g < 0.72:
				# Fio d'água da torneira entrando no regador.
				var mouth := ground + Vector2(-1, -16 if dir == Vector2.DOWN else -22)
				canvas.draw_rect(Rect2(mouth + Vector2(-2, -2), Vector2(5, 3)), Color("6f6c64"))
				for i in range(4):
					var fall := fposmod(g * 5.0 + i / 4.0, 1.0)
					canvas.draw_rect(Rect2((mouth + Vector2(0, 1 + fall * 9)).round(), Vector2(2, 2)), Color("b7e3ed"))
			elif g >= 0.84:
				# Pingos caindo do regador cheio.
				var drip := fposmod(g * 4.0, 1.0)
				canvas.draw_rect(Rect2((hand + Vector2(side * 6, 8 + drip * 6)).round(), Vector2(1, 2)), Color(0.72, 0.89, 0.93, 1.0 - drip))
		"sample":
			if g >= 0.5 and g < 0.62:
				var drip := (g - 0.5) / 0.12
				canvas.draw_rect(Rect2((hand + Vector2(0, 3 + drip * 6)).round(), Vector2(1, 2)), Color(0.72, 0.89, 0.93, 1.0 - drip))

## Prancheta inclinada para o rosto, lápis riscando e linhas se enchendo de anotações.
func _draw_clipboard(canvas: CanvasItem, dir: Vector2, hand: Vector2, side: float, g: float) -> void:
	var at := hand + Vector2(-3 if dir.x >= 0 else -4, -2)
	var tilt := -0.2 * side if dir.x != 0 else 0.0
	var written := smoothstep(0.15, 0.9, g)
	_put(canvas, at, tilt, Vector2(0.7, 0.7), _paint_clipboard.bind(canvas, g, written))

func _paint_clipboard(canvas: CanvasItem, g: float, written: float) -> void:
	WorldProps.draw_tool(canvas, "inspect")
	for row in range(3):
		var amount := clampf(written * 3.0 - row, 0.0, 1.0)
		if amount > 0.0:
			canvas.draw_rect(Rect2(2, 3 + row * 3, 6 * amount, 1), Color("2e4a3b"))
	# Lápis: a ponta corre pela linha que está sendo escrita.
	var line := mini(int(written * 3.0), 2)
	var tip := Vector2(2.0 + fposmod(g * 9.0, 1.0) * 6.0, 3 + line * 3)
	canvas.draw_line(tip, tip + Vector2(5, -6), Color("263d42"), 2.5)
	canvas.draw_line(tip + Vector2(0.5, -0.5), tip + Vector2(5, -6), Color("e2b84a"), 1.5)

## Regador desenhado por WorldProps com a água subindo dentro (`level` 0..1).
func _draw_can(canvas: CanvasItem, at: Vector2, scale: float, level: float) -> void:
	_put(canvas, at, 0.0, Vector2(scale, scale), _paint_can.bind(canvas, level))

func _paint_can(canvas: CanvasItem, level: float) -> void:
	WorldProps.draw_tool(canvas, "water")
	var h := roundf(9.0 * clampf(level, 0.0, 1.0))
	if h > 0.0:
		canvas.draw_rect(Rect2(3, 9 - h, 11, h), CAN_WATER)
		canvas.draw_rect(Rect2(4, 9 - h, 9, 1), Color(0.86, 0.96, 0.98, 0.95))

## Centro do rolo de mangueira entre as mãos (enrolar).
func _reel_center(dir: Vector2, hand: Vector2) -> Vector2:
	var mid := CharacterArt.action_hand(dir, "reel_0").lerp(CharacterArt.action_hand(dir, "reel_1"), 0.5)
	return mid + (_forward(dir) * 2 if dir.x != 0 else Vector2(0, 1 if dir == Vector2.DOWN else -1))

## Centro do volante: entre a mão de cima e a de baixo, um pouco à frente.
func _wheel_center(dir: Vector2) -> Vector2:
	var mid := CharacterArt.action_hand(dir, "turn_0").lerp(CharacterArt.action_hand(dir, "turn_1"), 0.5)
	return mid + _forward(dir) * 2

## Ponta da barreira na água conforme ela é estendida (p de 0 a 1).
func _water_tip(dir: Vector2, hand: Vector2, ground: Vector2, p: float) -> Vector2:
	var fwd := _forward(dir)
	if dir.x != 0:
		return Vector2(hand.x + fwd.x * lerpf(3.0, 24.0, p), lerpf(hand.y, ground.y, p))
	return hand + fwd * lerpf(2.0, 18.0 if dir == Vector2.DOWN else 30.0, p)

## Barra de progresso discreta acima da cabeça (não cobre mãos, itens nem o chão).
func _draw_bar(canvas: CanvasItem) -> void:
	if holding:
		return
	var t := progress()
	var bar := Rect2(-11, -56, 22, 3)
	canvas.draw_rect(bar.grow(1), Color(0.09, 0.16, 0.12, 0.55))
	if t > 0:
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * t, bar.size.y)), Color("eed18a"))
