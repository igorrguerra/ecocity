class_name PushCart
extends RefCounted
## Carrinho de mão do ecoponto (Cap. 3) e a pose do jogador EMPURRANDO.
## - Pose: o tronco vem de um quadro de ação com os braços à frente (bench_2 de lado,
##   pickup_0 de frente/costas, em player_actions.png) e as pernas do ciclo de
##   caminhada (player_walk8.png), cortados na cintura (SPLIT). O tronco vai 1 px à
##   frente (inclinação) e as mãos ficam no ponto ACTION_HANDS do quadro do tronco.
## - Carrinho: pixel-art por código, contorno escuro, luz do alto-esquerda e sombra de
##   contato. Caçamba de metal com borda dobrada, amassado, ferrugem e brilho da chuva,
##   armação e dois cabos de madeira, pés de apoio e roda com pneu, aro e raios que
##   giram com a distância. Três vistas (lado espelhado, frente e costas); as diagonais
##   usam a vista de lado. Os cabos terminam exatamente nas mãos (grips()).
const SPLIT := 32
const LEAN := 1.0
const WHEEL_RADIUS := 5.0
const OUTLINE := Color("2b1c12")
const METAL := Color("5f8a96")
const METAL_LIGHT := Color("9cc3cb")
const METAL_DARK := Color("3d5f69")
const INSIDE := Color("2f4a52")
const RUST := Color("a2552c")
const WOOD := Color("8a5a33")
const WOOD_LIGHT := Color("c48a52")
const WOOD_DARK := Color("5d3a20")
const TIRE := Color("262626")
const RIM := Color("b9bec0")
const SKIN := Color("e8b48a")
const SKIN_DARK := Color("b9835c")
const RAIN_GLINT := Color(0.86, 0.94, 1.0, 0.85)

## Direção de empurrar em 4 vistas: qualquer componente horizontal vira perfil.
static func dir4(direction: Vector2) -> Vector2:
	var d := CharacterArt.facing8(direction)
	if d.x != 0.0:
		return Vector2(signf(d.x), 0)
	return Vector2(0, signf(d.y) if d.y != 0.0 else 1.0)

static func view(direction: Vector2) -> String:
	var d := dir4(direction)
	return "side" if d.x != 0.0 else "front" if d.y > 0.0 else "back"

## Quadro de ação usado para o tronco (braços à frente).
static func upper_frame(direction: Vector2) -> String:
	return "bench_2" if view(direction) == "side" else "pickup_0"

static func lean_offset(direction: Vector2) -> Vector2:
	var d := dir4(direction)
	return Vector2(d.x * LEAN, 0) if d.x != 0.0 else Vector2(0, 0)

## Ponto das mãos (relativo ao pé) na pose de empurrar.
static func hand_point(direction: Vector2) -> Vector2:
	var d := dir4(direction)
	return CharacterArt.action_hand(d, upper_frame(d)) + lean_offset(d)

## Onde as mãos seguram os dois cabos (relativo ao pé). De lado os cabos se
## sobrepõem (o de trás 1 px acima); de frente/costas ficam um de cada lado.
static func grips(direction: Vector2) -> Array:
	var hand := hand_point(direction)
	if view(direction) == "side":
		return [hand, hand + Vector2(0, -1)]
	return [hand + Vector2(-5, 0), hand + Vector2(5, 0)]

## Ponto do eixo da roda (relativo ao pé), para respingos e testes.
static func wheel_point(direction: Vector2) -> Vector2:
	var d := dir4(direction)
	match view(d):
		"side": return Vector2(hand_point(d).x + 27.0 * d.x, -WHEEL_RADIUS)
		"front": return Vector2(0, 24)
	return Vector2(0, -46)

## Ângulo da roda para a distância percorrida (rola sem escorregar).
static func wheel_angle(distance: float) -> float:
	return fposmod(distance / WHEEL_RADIUS, TAU)

## Carrinho na frente do jogador: de costas (subindo) o carrinho fica atrás dele na
## tela e é desenhado antes; de frente (descendo) e de lado, depois.
static func cart_before_player(direction: Vector2) -> bool:
	return view(direction) == "back"

# --- Pose ------------------------------------------------------------------------------
static func draw_pusher(canvas: CanvasItem, foot: Vector2, direction: Vector2, step: int, has_backpack: bool) -> void:
	var d := dir4(direction)
	CharacterArt.draw_shadow(canvas, foot)
	var cell := Vector2(CharacterArt.CELL)
	var origin := foot - CharacterArt.FOOT
	var legs := CharacterArt.frame_region(d, step)
	legs.position.y += SPLIT
	legs.size.y = cell.y - SPLIT
	canvas.draw_texture_rect_region(CharacterArt.player_texture(has_backpack), Rect2(origin + Vector2(0, SPLIT), Vector2(cell.x, cell.y - SPLIT)), legs)
	var torso := CharacterArt.action_region(d, upper_frame(d))
	torso.size.y = SPLIT
	# Passo: o tronco sobe 1 px no contato oposto (passadas curtas, com peso à frente).
	var bob := Vector2(0, -1) if step >= 0 and step % 2 == 1 else Vector2.ZERO
	canvas.draw_texture_rect_region(CharacterArt.action_texture(has_backpack), Rect2(origin + lean_offset(d) + bob, Vector2(cell.x, SPLIT)), torso)

## Mãos fechadas sobre os cabos (por cima dos cabos).
static func draw_hands(canvas: CanvasItem, foot: Vector2, direction: Vector2) -> void:
	var points := grips(direction)
	if view(direction) == "back":
		points = [points[0]]
	for point in points:
		var p: Vector2 = (foot + point).round()
		canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), OUTLINE)
		canvas.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), SKIN)
		canvas.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(2, 1)), SKIN_DARK)

## Jogador + carrinho na ordem certa para a direção. `lifted` = andando (pés do
## carrinho fora do chão); parado, o carrinho descansa nos pés de apoio.
static func draw_pushing(canvas: CanvasItem, foot: Vector2, direction: Vector2, step: int, has_backpack: bool, load: Array, distance: float, wet := 0.0) -> void:
	var lifted := step >= 0
	if cart_before_player(direction):
		draw_cart(canvas, foot, direction, load, distance, lifted, wet)
		draw_pusher(canvas, foot, direction, step, has_backpack)
		draw_hands(canvas, foot, direction)
	else:
		draw_pusher(canvas, foot, direction, step, has_backpack)
		draw_cart(canvas, foot, direction, load, distance, lifted, wet)
		draw_hands(canvas, foot, direction)

# --- Carrinho --------------------------------------------------------------------------
## Quantos tambores o último desenho mostrou dentro da caçamba (para testes).
static var last_barrels := 0
static var last_view := ""

static func draw_cart(canvas: CanvasItem, foot: Vector2, direction: Vector2, load: Array, distance: float, lifted := true, wet := 0.0) -> void:
	var d := dir4(direction)
	last_view = view(d)
	last_barrels = mini(load.size(), StormTask.CART_CAPACITY)
	match last_view:
		"side": _draw_side(canvas, foot, d.x, load, distance, lifted, wet)
		"front": _draw_front(canvas, foot, load, distance, lifted, wet, false)
		"back": _draw_front(canvas, foot, load, distance, lifted, wet, true)

static func _px(canvas: CanvasItem, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(at.round(), size), color)

static func _thick_line(canvas: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	canvas.draw_line(a.round(), b.round(), color, width)

## Vista de lado (s = 1 direita, −1 esquerda).
static func _draw_side(canvas: CanvasItem, foot: Vector2, s: float, load: Array, distance: float, lifted: bool, wet: float) -> void:
	var dir := Vector2(s, 0)
	var grip: Vector2 = foot + grips(dir)[0]
	var wheel: Vector2 = foot + wheel_point(dir)
	var tilt := float(mini(load.size(), 2))
	# Caçamba: da traseira (perto das mãos) até a frente, acima da roda.
	var rear_top := grip + Vector2(8 * s, 1)
	var front_top := Vector2(wheel.x + 1 * s, rear_top.y + 1 + tilt)
	var rear_bottom := rear_top + Vector2(4 * s, 8)
	var front_bottom := Vector2(wheel.x - 4 * s, rear_top.y + 9 + tilt * 0.5)
	# Sombra de contato sob a roda e os pés.
	StormProps.shadow(canvas, Vector2((grip.x + wheel.x) * 0.5, foot.y + 1), 16, 0.22)
	# Cabo e trilho de trás (o mais distante), 1 px acima.
	_thick_line(canvas, grip + Vector2(0, -1), rear_top + Vector2(0, -1), 3, OUTLINE)
	_thick_line(canvas, grip + Vector2(0, -1), rear_top + Vector2(0, -1), 1, WOOD_DARK)
	# Pés de apoio: tocam o chão parado; sobem 3 px andando.
	var leg_top := rear_bottom + Vector2(1 * s, -1)
	var leg_foot := Vector2(leg_top.x - 1 * s, foot.y - (3.0 if lifted else 0.0))
	_thick_line(canvas, leg_top, leg_foot, 3, OUTLINE)
	_thick_line(canvas, leg_top, leg_foot, 1, METAL_DARK)
	_px(canvas, leg_foot - Vector2(2, 1), Vector2(4, 2), OUTLINE)
	# Armação: da traseira até o eixo da roda.
	_thick_line(canvas, rear_bottom, wheel, 3, OUTLINE)
	_thick_line(canvas, rear_bottom, wheel, 1, METAL_DARK)
	# Caçamba com contorno, interior escuro, borda dobrada clara e brilho de chuva.
	var tub := PackedVector2Array([rear_top, front_top + Vector2(2 * s, -2), front_bottom, rear_bottom])
	var outline := PackedVector2Array()
	for p in tub:
		outline.append((p + (p - _center(tub)).normalized() * 1.2).round())
	canvas.draw_colored_polygon(outline, OUTLINE)
	canvas.draw_colored_polygon(_rounded(tub), METAL)
	canvas.draw_colored_polygon(_rounded(PackedVector2Array([rear_top + Vector2(1 * s, 3), front_top + Vector2(0, 2), front_bottom + Vector2(-1 * s, -2), rear_bottom + Vector2(1 * s, -2)])), METAL_DARK)
	_thick_line(canvas, rear_top, front_top + Vector2(2 * s, -2), 2, METAL_LIGHT)
	# Amassado e ferrugem na lateral.
	var mid := (rear_bottom + front_top) * 0.5
	_px(canvas, mid + Vector2(-1, 1), Vector2(3, 1), METAL_LIGHT.darkened(0.1))
	_px(canvas, mid + Vector2(-1, 2), Vector2(3, 1), INSIDE)
	_px(canvas, rear_bottom + Vector2(2 * s - 1, -3), Vector2(2, 2), RUST)
	_px(canvas, front_bottom + Vector2(-3 * s, -2), Vector2(1, 1), RUST.lightened(0.15))
	if wet > 0.0:
		_px(canvas, rear_top + Vector2(3 * s, 2), Vector2(4, 1), Color(RAIN_GLINT, 0.8 * wet))
		_px(canvas, mid + Vector2(2 * s, -1), Vector2(1, 2), Color(RAIN_GLINT, 0.6 * wet))
	# Tambores deitados dentro da caçamba (o segundo atrás e mais alto).
	for i in range(mini(load.size(), 2) - 1, -1, -1):
		var c := (rear_top + front_top) * 0.5 + Vector2((-3.0 + i * 6.0) * s, -3 - i * 2 + tilt * 0.5)
		_lying_barrel_side(canvas, c, s, str(load[i]) != "vazio")
	# Cabo da frente (perto da câmera), por cima de tudo, até a mão.
	_thick_line(canvas, grip, rear_top, 3, OUTLINE)
	_thick_line(canvas, grip, rear_top, 1, WOOD_LIGHT)
	_px(canvas, grip - Vector2(1, 0), Vector2(2, 1), WOOD)
	# Roda: pneu, aro e raios que giram com a distância.
	_wheel_side(canvas, wheel, wheel_angle(distance) * s)

static func _center(points: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in points: c += p
	return c / maxf(points.size(), 1)

static func _rounded(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points: result.append(p.round())
	return result

static func _wheel_side(canvas: CanvasItem, center: Vector2, angle: float) -> void:
	var c := center.round()
	canvas.draw_circle(c, WHEEL_RADIUS + 1, OUTLINE)
	canvas.draw_circle(c, WHEEL_RADIUS, TIRE)
	canvas.draw_circle(c, WHEEL_RADIUS - 2, RIM)
	canvas.draw_circle(c, WHEEL_RADIUS - 3, Color("6e7476"))
	for k in 3:
		var a := angle + k * TAU / 3.0
		canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * (WHEEL_RADIUS - 2), RIM, 1)
	_px(canvas, c - Vector2(1, 1), Vector2(2, 2), OUTLINE)
	# Brilho do pneu no alto-esquerda.
	_px(canvas, c + Vector2(-3, -4), Vector2(2, 1), Color("4a4a4a"))

static func _lying_barrel_side(canvas: CanvasItem, center: Vector2, s: float, oil: bool) -> void:
	var c := center.round()
	_px(canvas, c + Vector2(-7, -5), Vector2(14, 10), OUTLINE)
	_px(canvas, c + Vector2(-6, -4), Vector2(12, 8), StormProps.STEEL)
	_px(canvas, c + Vector2(-6, -4), Vector2(12, 2), StormProps.STEEL_LIGHT)
	_px(canvas, c + Vector2(-6, 2), Vector2(12, 2), StormProps.STEEL_DARK)
	_px(canvas, c + Vector2(-2, -4), Vector2(1, 8), StormProps.STEEL_DARK)
	_px(canvas, c + Vector2(2, -4), Vector2(1, 8), StormProps.STEEL_DARK)
	# Tampa voltada para a frente do carrinho: vermelha (óleo) ou branca (vazio).
	_px(canvas, c + Vector2(4 * s - 1 if s > 0 else -6, -4), Vector2(3, 8), StormProps.OIL_LID if oil else StormProps.CLEAN_LID)

## Vista de frente (descendo: o carrinho vem para perto da câmera) ou de costas
## (subindo: o carrinho vai à frente, mais alto na tela, atrás do jogador).
static func _draw_front(canvas: CanvasItem, foot: Vector2, load: Array, distance: float, lifted: bool, wet: float, away: bool) -> void:
	var g: Array = grips(Vector2.UP if away else Vector2.DOWN)
	var left: Vector2 = foot + g[0]
	var right: Vector2 = foot + g[1]
	var sign_y := -1.0 if away else 1.0
	var tilt := float(mini(load.size(), 2))
	var rear_y := foot.y + (-26.0 if away else 3.0)
	var front_y := rear_y + sign_y * 14.0 + sign_y * tilt * 0.5
	var wheel := Vector2(foot.x, foot.y + (-46.0 if away else 24.0))
	StormProps.shadow(canvas, Vector2(foot.x, (rear_y + wheel.y) * 0.5 + 6 * sign_y + (0.0 if away else 4.0)), 15, 0.2)
	# Roda (vista de frente: elipse estreita) com as marcas do pneu correndo.
	if not away:
		_wheel_front(canvas, wheel, distance)
	# Pés de apoio nas quinas de trás.
	for x in [-9.0, 9.0]:
		var top := Vector2(foot.x + x, rear_y + 2 * sign_y)
		var bottom := top + Vector2(0, 5.0 - (3.0 if lifted else 0.0))
		_thick_line(canvas, top, bottom, 3, OUTLINE)
		_thick_line(canvas, top, bottom, 1, METAL_DARK)
	# Caçamba vista de cima: trapézio (largo atrás, estreito na frente).
	var near_w := 12.0
	var far_w := 9.0
	var tub := PackedVector2Array([Vector2(foot.x - near_w, rear_y), Vector2(foot.x + near_w, rear_y), Vector2(foot.x + far_w, front_y), Vector2(foot.x - far_w, front_y)])
	var shell := PackedVector2Array([Vector2(foot.x - near_w - 1, rear_y - sign_y), Vector2(foot.x + near_w + 1, rear_y - sign_y), Vector2(foot.x + far_w + 1, front_y + sign_y), Vector2(foot.x - far_w - 1, front_y + sign_y)])
	canvas.draw_colored_polygon(_rounded(shell), OUTLINE)
	canvas.draw_colored_polygon(_rounded(tub), METAL)
	var inner := PackedVector2Array([Vector2(foot.x - near_w + 2, rear_y + sign_y * 2), Vector2(foot.x + near_w - 2, rear_y + sign_y * 2), Vector2(foot.x + far_w - 2, front_y - sign_y * 2), Vector2(foot.x - far_w + 2, front_y - sign_y * 2)])
	canvas.draw_colored_polygon(_rounded(inner), INSIDE)
	# Borda dobrada: faixa clara à esquerda e atrás (luz do alto-esquerda).
	_thick_line(canvas, Vector2(foot.x - near_w, rear_y), Vector2(foot.x - far_w, front_y), 1, METAL_LIGHT)
	_thick_line(canvas, Vector2(foot.x - near_w, rear_y), Vector2(foot.x + near_w, rear_y), 1, METAL_LIGHT)
	_px(canvas, Vector2(foot.x + near_w - 3, rear_y + sign_y * 3), Vector2(2, 2), RUST)
	if wet > 0.0:
		_px(canvas, Vector2(foot.x - 6, rear_y + sign_y * 4), Vector2(1, 3), Color(RAIN_GLINT, 0.7 * wet))
		_px(canvas, Vector2(foot.x + 3, (rear_y + front_y) * 0.5), Vector2(3, 1), Color(RAIN_GLINT, 0.6 * wet))
	# Tambores deitados ao comprido, lado a lado, tampa virada para a frente.
	var count := mini(load.size(), 2)
	for i in count:
		var x := foot.x + (0.0 if count == 1 else (-4.5 if i == 0 else 4.5))
		_lying_barrel_top(canvas, Vector2(x, (rear_y + front_y) * 0.5 - 2), sign_y, str(load[i]) != "vazio")
	# Cabos de madeira: das mãos até as quinas de trás da caçamba.
	for side in [[left, Vector2(foot.x - near_w + 1, rear_y)], [right, Vector2(foot.x + near_w - 1, rear_y)]]:
		_thick_line(canvas, side[0], side[1], 3, OUTLINE)
		_thick_line(canvas, side[0], side[1], 1, WOOD_LIGHT)
	if away:
		_wheel_front(canvas, wheel, distance)

static func _wheel_front(canvas: CanvasItem, center: Vector2, distance: float) -> void:
	var c := center.round()
	canvas.draw_rect(Rect2(c + Vector2(-3, -6), Vector2(6, 12)), OUTLINE)
	canvas.draw_rect(Rect2(c + Vector2(-2, -5), Vector2(4, 10)), TIRE)
	# Marcas do pneu correm conforme a distância (a roda gira).
	var offset := int(floor(fposmod(distance, 4.0)))
	for y in range(-5 + offset, 5, 4):
		canvas.draw_rect(Rect2(c + Vector2(-2, y), Vector2(4, 1)), Color("4a4a4a"))
	canvas.draw_rect(Rect2(c + Vector2(-4, -1), Vector2(8, 2)), RIM)

static func _lying_barrel_top(canvas: CanvasItem, center: Vector2, sign_y: float, oil: bool) -> void:
	var c := center.round()
	_px(canvas, c + Vector2(-4, -6), Vector2(8, 12), OUTLINE)
	_px(canvas, c + Vector2(-3, -5), Vector2(6, 10), StormProps.STEEL)
	_px(canvas, c + Vector2(-3, -5), Vector2(2, 10), StormProps.STEEL_LIGHT)
	_px(canvas, c + Vector2(-3, -1), Vector2(6, 1), StormProps.STEEL_DARK)
	var lid_y := 3.0 if sign_y > 0 else -5.0
	_px(canvas, c + Vector2(-3, lid_y), Vector2(6, 2), StormProps.OIL_LID if oil else StormProps.CLEAN_LID)

## Respingo de poça onde a roda passa: anel achatado e gotinhas (t = 0..1 da vida).
static func draw_splash(canvas: CanvasItem, center: Vector2, t: float) -> void:
	var alpha := 1.0 - t
	WorldProps.draw_flat_ring(canvas, center, 3.0 + t * 7.0, Color(0.82, 0.92, 0.98, 0.7 * alpha), 0.4, 1.0)
	for k in 3:
		var a := -PI * (0.25 + 0.25 * k)
		var p := center + Vector2(cos(a) * (2.0 + t * 6.0), sin(a) * (2.0 + t * 6.0) - sin(t * PI) * 4.0)
		canvas.draw_rect(Rect2(p.round(), Vector2(1, 1)), Color(0.86, 0.94, 1.0, alpha))
