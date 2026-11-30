extends RefCounted
## Rampas de ganho da música (sem Tween: avançam pelo `_process` do AudioManager,
## que roda com a árvore pausada e pode ser simulado quadro a quadro nos testes).
##
## Curvas:
## - EQUAL_POWER: entrada sin(s·π/2), saída cos(s·π/2), com s = smoothstep(t). A soma das potências é 1 durante
##   todo o crossfade entre faixas diferentes (sem o "buraco" de −3/−6 dB do linear).
## - SMOOTH: entrada sin²(t·π/2), saída cos²(t·π/2). A soma dos ganhos é 1 — certo para
##   arranjos sincronizados da mesma música (sinais correlacionados) — e começa/termina
##   com inclinação zero, ideal para entrar do silêncio ou sair para ele.

enum Shape { EQUAL_POWER, SMOOTH }

var from := 0.0
var to := 0.0
var duration := 0.0
var elapsed := 0.0
var curve := Shape.SMOOTH
var value := 0.0

static func shape(kind: Shape, t: float, rising: bool) -> float:
	t = clampf(t, 0.0, 1.0)
	var angle := t * PI * 0.5
	match kind:
		Shape.EQUAL_POWER:
			# Ângulo com smoothstep: ainda sin²+cos² = 1, mas as pontas não têm degrau de
			# inclinação, então a faixa que sai some sem pular dezenas de dB no último quadro.
			angle = (t * t * (3.0 - 2.0 * t)) * PI * 0.5
			return sin(angle) if rising else cos(angle)
		_:
			return sin(angle) * sin(angle) if rising else cos(angle) * cos(angle)

## Começa uma rampa a partir do valor atual (nunca salta). Duração nula ou alvo igual ao
## valor atual conclui na hora: active() fica false e quem usa a rampa trata como pronta.
func start(target: float, seconds: float, kind: Shape) -> void:
	from = value
	to = target
	curve = kind
	elapsed = 0.0
	duration = maxf(seconds, 0.0)
	if duration <= 0.0 or is_equal_approx(from, to):
		value = to
		duration = 0.0

func snap(target: float) -> void:
	from = target
	to = target
	value = target
	duration = 0.0
	elapsed = 0.0

func active() -> bool:
	return duration > 0.0 and elapsed < duration

## Avança e devolve true quando a rampa acabou neste passo.
func advance(delta: float) -> bool:
	if not active():
		return false
	elapsed = minf(elapsed + delta, duration)
	var t := elapsed / duration
	if to >= from:
		value = from + (to - from) * shape(curve, t, true)
	else:
		value = to + (from - to) * shape(curve, t, false)
	if elapsed >= duration:
		value = to
		return true
	return false
