class_name EpilogueProps
extends RefCounted
## Desenhos das atividades dos moradores no fim do jogo (Villagers.EPILOGUE), em
## pixel-art por código, relativos ao pé do personagem (origem do nó):
## - Seu Bento: vara de pesca, linha e boia que balança (e às vezes afunda) no rio,
##   com o balde do lado;
## - Dona Cida: cesta de vime com couve, cenoura e tomate;
## - Tiago: o Lata, cachorro montado com latas recicladas, na guia de cordão.
const OUTLINE := Color("2f1d12")
const ROD := Color("6b4a2a")
const ROD_LIGHT := Color("9a7246")
const LINE := Color(0.93, 0.96, 0.96, 0.85)
const FOAM := Color(0.92, 0.97, 0.98, 0.8)
const CAN := Color("c9d0d2")
const CAN_DARK := Color("8e989c")
const CAN_LIGHT := Color("eef2f3")
const CAN_RED := Color("d2483a")
const CAN_BLUE := Color("3f78c4")
const WICKER := Color("b8864b")
const WICKER_DARK := Color("8a5f30")
const WICKER_LIGHT := Color("d6a868")
## Mão que segura a vara (Seu Bento virado para a direita), ponta da vara e boia.
const ROD_HAND := Vector2(4, -19)
const ROD_TIP := Vector2(31, -45)
const BOBBER := Vector2(46, -6)
## Ciclo da boia: a cada BITE_EVERY segundos o peixe belisca por BITE_TIME.
const BITE_EVERY := 6.5
const BITE_TIME := 0.7

# --- Seu Bento: pescaria na ponta do píer ---------------------------------------------
static func draw_fishing(canvas: CanvasItem, clock: float) -> void:
	var cycle := fmod(clock, BITE_EVERY)
	var biting := cycle > BITE_EVERY - BITE_TIME
	var bob := roundf(sin(clock * 2.4) * 1.0)
	if biting:
		bob = 2.0 + roundf(absf(sin(clock * 18.0)) * 1.0)
	var bobber := BOBBER + Vector2(0, bob)
	# Ondinhas em volta da boia: um anel que se abre e some.
	var ring := fmod(clock, 1.8) / 1.8
	var spread := 3.0 + ring * 7.0
	var foam := FOAM
	foam.a = 0.75 * (1.0 - ring)
	canvas.draw_rect(Rect2(BOBBER + Vector2(-spread - 3, 2), Vector2(3, 1)), foam)
	canvas.draw_rect(Rect2(BOBBER + Vector2(spread, 2), Vector2(3, 1)), foam)
	if biting:
		for i in 3:
			var drop := BOBBER + Vector2(-4 + i * 4, -2 - roundf(absf(sin(clock * 12.0 + i)) * 3.0))
			canvas.draw_rect(Rect2(drop, Vector2(1, 1)), FOAM)
	# Vara: cabo grosso na mão, ponta fina; carretilha pequena.
	var tip := ROD_TIP + Vector2(0, 1.0 if biting else 0.0)
	var middle := ROD_HAND.lerp(tip, 0.5)
	canvas.draw_line(ROD_HAND + Vector2(-3, 3), middle, ROD, 2.0)
	canvas.draw_line(middle, tip, ROD_LIGHT, 1.0)
	canvas.draw_rect(Rect2(ROD_HAND + Vector2(-2, 0), Vector2(3, 3)), Color("3b3530"))
	# Linha com uma leve barriga até a boia.
	var sag := tip.lerp(bobber, 0.5) + Vector2(2, 3)
	canvas.draw_polyline(PackedVector2Array([tip, sag, bobber + Vector2(0, -2)]), LINE, 1.0)
	# Boia vermelha e branca.
	canvas.draw_rect(Rect2(bobber + Vector2(-2, -3), Vector2(4, 2)), CAN_RED)
	canvas.draw_rect(Rect2(bobber + Vector2(-2, -1), Vector2(4, 2)), Color("f5f5e9"))
	canvas.draw_rect(Rect2(bobber + Vector2(0, -5), Vector2(1, 2)), OUTLINE)

static func draw_fish_bucket(canvas: CanvasItem, foot: Vector2) -> void:
	canvas.draw_rect(Rect2(foot + Vector2(-6, -1), Vector2(13, 3)), Color(0.1, 0.18, 0.2, 0.3))
	canvas.draw_rect(Rect2(foot + Vector2(-5, -10), Vector2(11, 10)), OUTLINE)
	canvas.draw_rect(Rect2(foot + Vector2(-4, -9), Vector2(9, 8)), Color("6f8fa0"))
	canvas.draw_rect(Rect2(foot + Vector2(-4, -9), Vector2(9, 2)), Color("9fb6c2"))
	canvas.draw_rect(Rect2(foot + Vector2(-3, -8), Vector2(7, 1)), Color("4f86a8"))
	canvas.draw_rect(Rect2(foot + Vector2(-3, -5), Vector2(2, 3)), Color("8aa6b5"))
	# Rabo de um lambari aparecendo na borda.
	canvas.draw_rect(Rect2(foot + Vector2(1, -12), Vector2(2, 3)), Color("b9c7cc"))
	canvas.draw_rect(Rect2(foot + Vector2(0, -13), Vector2(4, 1)), Color("e2b04a"))
	# Alça.
	canvas.draw_line(foot + Vector2(-5, -10), foot + Vector2(0, -14), Color("4e5a60"), 1.0)
	canvas.draw_line(foot + Vector2(0, -14), foot + Vector2(5, -10), Color("4e5a60"), 1.0)

# --- Dona Cida: cesta da horta --------------------------------------------------------
## Onde a cesta fica (pendurada no braço) para cada direção da Dona Cida.
static func basket_spot(facing: Vector2) -> Vector2:
	if facing.x > 0:
		return Vector2(7, -14)
	if facing.x < 0:
		return Vector2(-7, -14)
	if facing.y < 0:
		return Vector2(-8, -16)
	return Vector2(9, -14)

## Cesta de vime com o que foi colhido; center = centro da boca da cesta.
static func draw_basket(canvas: CanvasItem, center: Vector2) -> void:
	var c := center.round()
	# Alça por trás das verduras.
	canvas.draw_rect(Rect2(c + Vector2(-5, -8), Vector2(1, 6)), WICKER_DARK)
	canvas.draw_rect(Rect2(c + Vector2(4, -8), Vector2(1, 6)), WICKER_DARK)
	canvas.draw_rect(Rect2(c + Vector2(-4, -9), Vector2(8, 1)), WICKER_DARK)
	# Verduras saindo da cesta: couve, cenoura (rama verde) e tomate.
	canvas.draw_rect(Rect2(c + Vector2(-6, -5), Vector2(6, 5)), Color("3f7a3a"))
	canvas.draw_rect(Rect2(c + Vector2(-5, -6), Vector2(4, 4)), Color("5f9b4c"))
	canvas.draw_rect(Rect2(c + Vector2(-4, -5), Vector2(1, 3)), Color("a9d98a"))
	canvas.draw_rect(Rect2(c + Vector2(0, -6), Vector2(2, 5)), Color("e0781f"))
	canvas.draw_rect(Rect2(c + Vector2(1, -6), Vector2(1, 3)), Color("f29a3a"))
	canvas.draw_rect(Rect2(c + Vector2(-1, -9), Vector2(1, 3)), Color("6fa64f"))
	canvas.draw_rect(Rect2(c + Vector2(1, -10), Vector2(1, 4)), Color("8fd06a"))
	canvas.draw_rect(Rect2(c + Vector2(3, -4), Vector2(4, 4)), Color("b8322a"))
	canvas.draw_rect(Rect2(c + Vector2(3, -4), Vector2(3, 3)), Color("e04a3a"))
	canvas.draw_rect(Rect2(c + Vector2(4, -4), Vector2(1, 1)), Color("f7a08f"))
	canvas.draw_rect(Rect2(c + Vector2(4, -5), Vector2(2, 1)), Color("4f8a3a"))
	# Corpo de vime, mais estreito embaixo, com trama.
	canvas.draw_rect(Rect2(c + Vector2(-8, -1), Vector2(16, 3)), OUTLINE)
	canvas.draw_rect(Rect2(c + Vector2(-7, 1), Vector2(14, 6)), OUTLINE)
	canvas.draw_rect(Rect2(c + Vector2(-7, 0), Vector2(14, 1)), WICKER_LIGHT)
	canvas.draw_rect(Rect2(c + Vector2(-6, 1), Vector2(12, 5)), WICKER)
	for x in range(-6, 6, 3):
		canvas.draw_rect(Rect2(c + Vector2(x, 2), Vector2(1, 4)), WICKER_DARK)
	canvas.draw_rect(Rect2(c + Vector2(-6, 4), Vector2(12, 1)), WICKER_DARK)

# --- Tiago: o Lata, cachorro de latas recicladas --------------------------------------
## Comprimento da guia (cordão) do Lata até a mão do Tiago.
const LEASH_LENGTH := 70.0
const LEASH := Color("c8412f")
const LEASH_DARK := Color("7a2a1e")
const COLLAR := Color("d2483a")

## heading: 1 = olhando para a direita, -1 = esquerda. running: correndo ou parado
## abanando o rabo. leash_hand: mão do Tiago relativa ao Lata (Vector2.INF = sem
## guia). Origem = chão entre as patas.
static func draw_can_dog(canvas: CanvasItem, clock: float, heading: float, running: bool, leash_hand: Vector2 = Vector2.INF) -> void:
	var h := 1.0 if heading >= 0.0 else -1.0
	var hop := -roundf(absf(sin(clock * 11.0)) * 3.0) if running else 0.0
	canvas.draw_rect(Rect2(Vector2(-8, -2), Vector2(16, 4)), Color(0.08, 0.16, 0.12, 0.3))
	var body := Vector2(0, -7 + hop)
	var head := body + Vector2(9 * h, -7)
	var ring := head + Vector2(-3 * h, 4)
	# A guia sai da coleira por trás do Lata: o Tiago fica atrás dele na cena, então o
	# corpo e a cabeça cobrem o cordão onde ele cruza.
	if leash_hand != Vector2.INF:
		draw_leash(canvas, ring + Vector2(0, 1), leash_hand)
	# Patas: tampinhas de garrafa nas pontas; correndo, alternam os pares.
	var stride := roundf(sin(clock * 22.0)) if running else 0.0
	for leg in [[-5.0, stride], [-2.0, -stride], [3.0, -stride], [6.0, stride]]:
		var x: float = leg[0] * h
		var lift: float = minf(0.0, leg[1]) * 2.0
		canvas.draw_rect(Rect2(Vector2(x - 1, -6 + hop + lift), Vector2(2, 5)), CAN_DARK)
		canvas.draw_rect(Rect2(Vector2(x - 1, -2 + hop + lift), Vector2(3, 2)), CAN_RED)
	# Rabo de mola (anel de lata) abanando; mais rápido quando está parado.
	var wag := sin(clock * (14.0 if running else 24.0)) * 0.8
	var base := body + Vector2(-8 * h, -3)
	var tail := base + Vector2(-5 * h, -5).rotated(wag * h)
	canvas.draw_line(base, tail, CAN_DARK, 2.0)
	canvas.draw_rect(Rect2(tail - Vector2(1, 1), Vector2(2, 2)), CAN_LIGHT)
	# Corpo: lata deitada, com faixa vermelha e brilho no alto.
	canvas.draw_rect(Rect2(body + Vector2(-9, -6), Vector2(18, 9)), OUTLINE)
	canvas.draw_rect(Rect2(body + Vector2(-8, -5), Vector2(16, 7)), CAN)
	canvas.draw_rect(Rect2(body + Vector2(-3, -5), Vector2(6, 7)), CAN_RED)
	canvas.draw_rect(Rect2(body + Vector2(-8, -5), Vector2(16, 1)), CAN_LIGHT)
	canvas.draw_rect(Rect2(body + Vector2(-8, 1), Vector2(16, 1)), CAN_DARK)
	canvas.draw_rect(Rect2(body + Vector2((-8 if h > 0 else 7), -4), Vector2(1, 5)), CAN_DARK)
	# Cabeça: latinha em pé, rótulo azul, orelhas de lacre, olho e focinho.
	canvas.draw_rect(Rect2(head + Vector2(-4, -5), Vector2(9, 10)), OUTLINE)
	canvas.draw_rect(Rect2(head + Vector2(-3, -4), Vector2(7, 8)), CAN)
	canvas.draw_rect(Rect2(head + Vector2(-3, -1), Vector2(7, 3)), CAN_BLUE)
	canvas.draw_rect(Rect2(head + Vector2(-3, -4), Vector2(7, 1)), CAN_LIGHT)
	var ear_flop := 1.0 if running and fmod(clock * 11.0, TAU) < PI else 0.0
	canvas.draw_rect(Rect2(head + Vector2(-3 * h - 1, -7 + ear_flop), Vector2(2, 3)), CAN_DARK)
	canvas.draw_rect(Rect2(head + Vector2(1 * h - 1, -7), Vector2(2, 3)), CAN_DARK)
	canvas.draw_rect(Rect2(head + Vector2(2 * h, -3), Vector2(1, 1)), OUTLINE)
	canvas.draw_rect(Rect2(head + Vector2((5 if h > 0 else -6), 0), Vector2(2, 2)), OUTLINE)
	# Coleira vermelha no pescoço, com a argolinha da guia.
	canvas.draw_rect(Rect2(head + Vector2(-3, 3), Vector2(7, 2)), COLLAR)
	canvas.draw_rect(Rect2(ring - Vector2(1, 0), Vector2(2, 2)), Color("e2b04a"))

## Guia de cordão entre a coleira e a mão: frouxa (barriga para baixo) quando o Lata
## está perto, quase reta quando ele chega no fim do cordão.
static func draw_leash(canvas: CanvasItem, collar: Vector2, hand: Vector2) -> void:
	var span := collar.distance_to(hand)
	var sag := sqrt(maxf(LEASH_LENGTH * LEASH_LENGTH - span * span, 0.0)) * 0.42
	# A sobra do cordão encosta no chão: o ponto mais baixo da curva (meio + sag/2)
	# não desce além de alguns pixels abaixo da ponta mais baixa.
	var middle := collar.lerp(hand, 0.5)
	sag = clampf(sag, 0.0, maxf(2.0 * (maxf(collar.y, hand.y) + 5.0 - middle.y), 0.0))
	var control := middle + Vector2(0, sag)
	var points := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		points.append(collar.lerp(control, t).lerp(control.lerp(hand, t), t).round())
	var shadow := PackedVector2Array()
	for point in points:
		shadow.append(point + Vector2(0, 1))
	canvas.draw_polyline(shadow, LEASH_DARK, 1.0)
	canvas.draw_polyline(points, LEASH, 1.0)
	# Laço do cordão na mão do Tiago.
	canvas.draw_rect(Rect2(hand - Vector2(1, 1), Vector2(3, 3)), LEASH_DARK)
	canvas.draw_rect(Rect2(hand - Vector2(1, 1), Vector2(2, 2)), LEASH)
