## Cópia do desenho de field_action.gd ANTES da revisão das interações (master e3ca855),
## só para as prévias antes/depois de tests/capture_interactions.gd.
extends RefCounted
## A ação só altera inventário e mundo no fim do gesto, nunca no primeiro clique.
## O corpo usa os quadros desenhados de assets/art/player_actions.png; ferramentas e
## itens são desenhados por código, presos ao ponto da mão de cada quadro.
const DURATIONS := {"pickup": 1.1, "salvage": 1.1, "barrier": 1.2, "dig": 1.8, "plant": 1.7, "water": 1.6, "repair": 2.2, "inspect": 1.2}
## Fração do gesto em que as mãos fecham sobre o item e ele sai do chão.
const GRAB_AT := 0.45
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

## Ponto onde o jogador deve ficar para alcançar `point` olhando em `facing` (4 direções).
static func stand_point(type: String, point: Vector2, facing: Vector2) -> Vector2:
	var reach: Array = REACH.get(type, REACH.repair)
	var dir := CharacterArt.cardinal(facing)
	var offset: Vector2 = reach[1] if dir == Vector2.DOWN else reach[2] if dir == Vector2.UP else reach[0] * Vector2(dir.x, 1)
	return point - offset

func start(type: String, point: Vector2, callback: Callable, walk := Vector2.ZERO) -> void:
	kind = type
	target = point
	completed = callback
	elapsed = 0
	origin = actor
	approach = walk.limit_length(APPROACH_SPEED * MAX_APPROACH) if walk.length() > 10.0 else Vector2.ZERO
	lead = approach.length() / APPROACH_SPEED
	gesture = DURATIONS.get(type, 1.2)
	duration = lead + gesture
	active = true

func advance(delta: float) -> bool:
	if not active: return false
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
	return clampf((elapsed - lead) / gesture, 0, 1)

func approaching() -> bool:
	return active and elapsed < lead

## Posição desejada do jogador agora (os passos de aproximação).
func actor_goal() -> Vector2:
	if lead <= 0.0:
		return origin
	return origin + approach * clampf(elapsed / lead, 0, 1)

func item_lifted() -> bool:
	return active and kind in ["pickup", "salvage"] and not approaching() and gesture_progress() >= GRAB_AT

func cancel() -> void:
	active = false
	completed = Callable()

## Nome do quadro de ação (coluna de CharacterArt.ACTION_COLUMNS) no momento atual.
func frame() -> String:
	var g := gesture_progress()
	match kind:
		"pickup", "salvage":
			return "pickup_0" if g < 0.2 else "pickup_1" if g < GRAB_AT else "pickup_2" if g < 0.64 else "pickup_3"
		"plant", "barrier":
			return "pickup_0" if g < 0.2 else "kneel_0" if g < 0.55 else "kneel_1" if g < 0.92 else "kneel_0"
		"water":
			return "water_0" if g < 0.15 or g > 0.92 else "water_1"
		"inspect":
			return "tool_1"
		_:
			var strikes := 4.0 if kind == "repair" else 3.0
			if g > 0.94:
				return "tool_2" if kind == "dig" else "tool_1"
			var phase := fposmod(g * strikes, 1.0)
			return "tool_0" if phase < 0.42 else "tool_1" if phase < 0.62 else "tool_2"

## Ângulo da ferramenta em cada quadro (antes de espelhar para a esquerda).
func _tool_angle(name: String) -> float:
	match kind:
		"dig":
			return {"tool_0": -2.1, "tool_1": -0.9, "tool_2": 0.05}.get(name, 0.0)
		"repair":
			return {"tool_0": -0.9, "tool_1": 0.0, "tool_2": 0.85}.get(name, 0.0)
		"water":
			return 0.5 if name == "water_1" else 0.1
	return 0.0

func draw(canvas: CanvasItem, equipped: bool, facing: Vector2) -> void:
	var dir := CharacterArt.cardinal(facing)
	if approaching():
		CharacterArt.draw_player(canvas, Vector2.ZERO, CharacterArt.facing8(approach), int(elapsed * 9.0) % 4, equipped)
		_draw_bar(canvas)
		return
	var g := gesture_progress()
	var name := frame()
	var hand := CharacterArt.action_hand(dir, name)
	var side := -1.0 if dir.x < 0 else 1.0
	var behind := dir == Vector2.UP
	var ground := (target - actor).limit_length(26)
	if ground.length() < 6:
		ground = Vector2(0, 8) if dir == Vector2.DOWN else Vector2(0, -6) if dir == Vector2.UP else Vector2(side * 16, 2)
	CharacterArt.draw_shadow(canvas, Vector2.ZERO)
	if behind:
		_draw_held(canvas, name, hand, side, g, ground)
	CharacterArt.draw_action(canvas, Vector2.ZERO, dir, name, equipped)
	if not behind:
		_draw_held(canvas, name, hand, side, g, ground)
	_draw_effects(canvas, name, hand, side, g, ground)
	_draw_bar(canvas)

func _draw_held(canvas: CanvasItem, name: String, hand: Vector2, side: float, g: float, ground: Vector2) -> void:
	match kind:
		"pickup", "salvage":
			if g < GRAB_AT:
				return
			var fade := 1.0 - smoothstep(0.86, 1.0, g)
			var scale := Vector2(0.5, 0.5) if kind == "pickup" else Vector2(0.62, 0.62)
			canvas.draw_set_transform(hand + Vector2(0, 3), 0.0, scale)
			if kind == "pickup":
				WorldProps.draw_planks(canvas, Vector2(0, 8), fade)
			else:
				WorldProps.draw_hose(canvas, Vector2(0, 6), fade)
			canvas.draw_set_transform(Vector2.ZERO)
		"barrier":
			canvas.draw_set_transform(hand + Vector2(side * 3, 1), 0.0)
			WorldProps.draw_tool(canvas, "barrier")
			canvas.draw_set_transform(Vector2.ZERO)
		"plant":
			# Vaso na mão (pequeno o bastante para não cobrir o rosto).
			canvas.draw_set_transform(hand + Vector2(side * 0.5, -6), 0.0, Vector2(side * 0.72, 0.72))
			WorldProps.draw_tool(canvas, "plant")
			canvas.draw_set_transform(Vector2.ZERO)
		"inspect":
			canvas.draw_set_transform(hand + Vector2(-5, -8), 0.0)
			WorldProps.draw_tool(canvas, "inspect")
			canvas.draw_set_transform(Vector2.ZERO)
		"dig", "repair", "water":
			canvas.draw_set_transform(hand, side * _tool_angle(name), Vector2(side, 1))
			WorldProps.draw_tool(canvas, kind)
			canvas.draw_set_transform(Vector2.ZERO)

func _draw_effects(canvas: CanvasItem, name: String, hand: Vector2, side: float, g: float, ground: Vector2) -> void:
	var effort := sin(PI * g)
	if kind == "water" and name == "water_1":
		var spout := hand + (Vector2(21, 0).rotated(_tool_angle(name)) * Vector2(side, 1))
		for i in range(6):
			var drop := fposmod(g * 3.0 + i / 6.0, 1.0)
			var point := spout.lerp(ground + Vector2(float(i - 2) * 2, 0), drop)
			point.y -= sin(drop * PI) * 3.0
			canvas.draw_rect(Rect2(point.round(), Vector2(2, 3)), Color("b7e3ed") * Color(1, 1, 1, effort))
		# Respingos: cada gota que toca o chão espirra dois pingos para os lados
		# e a terra molhada escurece aos poucos.
		var soak := smoothstep(0.2, 0.9, g) * effort
		canvas.draw_rect(Rect2((ground + Vector2(-7, -1)).round(), Vector2(14, 3)), Color(0.27, 0.36, 0.38, 0.35 * soak))
		for i in range(3):
			var splash := fposmod(g * 3.0 + i / 3.0, 1.0)
			if splash > 0.55:
				continue
			var arc := splash / 0.55
			var lift := Vector2(0, -sin(arc * PI) * 4.0)
			var tint := Color("d9f3f5") * Color(1, 1, 1, effort * (1.0 - arc))
			canvas.draw_rect(Rect2((ground + Vector2(-2 - arc * 6, 0) + lift).round(), Vector2(2, 2)), tint)
			canvas.draw_rect(Rect2((ground + Vector2(1 + arc * 6, 0) + lift).round(), Vector2(2, 2)), tint)
	elif kind == "dig" and name == "tool_2":
		# Terra solta só quando a pá bate no chão.
		var phase := fposmod(g * 3.0, 1.0)
		for i in range(4):
			var fly := clampf((phase - 0.62) / 0.38 + i * 0.08, 0, 1)
			var point := ground + Vector2((i - 1.5) * 5 * fly, -sin(fly * PI) * 8)
			canvas.draw_rect(Rect2(point.round(), Vector2(2, 2)), Color("a47c55"))

func _draw_bar(canvas: CanvasItem) -> void:
	var t := progress()
	canvas.draw_style_box(EcoTheme.panel(Color("2b483a"), 2), Rect2(-15, 8, 30, 4))
	if t > 0:
		canvas.draw_style_box(EcoTheme.panel(Color("eed18a"), 2), Rect2(-14, 9, 28 * t, 2))
