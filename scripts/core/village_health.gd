class_name VillageHealth
extends RefCounted
## Objetivo maior da campanha: a Saúde de VerdeVale.
## Quatro indicadores de até 25% cada. A história principal (3 capítulos) leva a vila a 70%;
## os 100% só vêm ajudando os moradores. Cada conquista vale uma única vez.
const INDICATORS := ["agua", "mata", "residuos", "comunidade"]
const INDICATOR_MAX := 25
const NAMES := {"agua": "Água", "mata": "Mata", "residuos": "Resíduos", "comunidade": "Comunidade"}
const COLORS := {"agua": Color("3f8fb2"), "mata": Color("3f8a4a"), "residuos": Color("c08a2e"), "comunidade": Color("b65a7a")}
## chapter: 1, 2, 3 ou 0 (moradores). side: tarefa opcional de um morador.
const ACHIEVEMENTS := {
	"ponte_sem_cortes": {"chapter": 1, "title": "Passagem reaberta sem cortar árvores", "points": {"mata": 5, "comunidade": 5}},
	"madeira_reaproveitada": {"chapter": 1, "title": "Madeira da vila reaproveitada", "points": {"residuos": 5}},
	"primeiro_ipe": {"chapter": 1, "title": "Primeiro ipê plantado", "points": {"mata": 5}},
	"fonte_encontrada": {"chapter": 2, "title": "Fonte da poluição descoberta", "points": {"agua": 5}},
	"vazamento_contido": {"chapter": 2, "title": "Vazamento de óleo contido", "points": {"agua": 5}},
	"clareira_limpa": {"chapter": 2, "title": "Resíduos da clareira separados", "points": {"residuos": 10}},
	"clareira_irrigada": {"chapter": 2, "title": "Clareira irrigada e replantada", "points": {"mata": 5, "agua": 5}},
	"moradores_seguros": {"chapter": 3, "title": "Moradores em segurança no abrigo", "points": {"comunidade": 5}},
	"ecoponto_protegido": {"chapter": 3, "title": "Ecoponto protegido da cheia", "points": {"residuos": 5}},
	"enxurrada_desviada": {"chapter": 3, "title": "Enxurrada desviada das casas", "points": {"agua": 5}},
	"encosta_firme": {"chapter": 3, "title": "Encosta firme com raízes", "points": {"mata": 5}},
	"latas_tiago": {"chapter": 0, "side": "tiago", "title": "Latas levadas à reciclagem com o Tiago", "points": {"residuos": 5, "comunidade": 5}},
	"horta_cida": {"chapter": 0, "side": "cida", "title": "Muda plantada na horta da Dona Cida", "points": {"mata": 5, "comunidade": 5}},
	"peixes_bento": {"chapter": 0, "side": "bento", "title": "Seu Bento viu os peixes voltarem", "points": {"agua": 5, "comunidade": 5}},
}
## Faixas da vila: limite mínimo (%), nome e frase.
const RANKS := [
	[0, "Vila em alerta", "A cheia e a poluição deixaram marcas."],
	[25, "Vila em recuperação", "Os primeiros caminhos e mudas já fazem diferença."],
	[50, "Vila em equilíbrio", "Água, mata e moradores começam a se cuidar juntos."],
	[75, "Vila sustentável", "VerdeVale virou exemplo para a região."],
	[100, "VerdeVale modelo", "Cada canto da vila foi cuidado. Selo de vila sustentável!"],
]

static func is_valid(id: String) -> bool:
	return ACHIEVEMENTS.has(id)

static func points(done: Array) -> Dictionary:
	var totals := {}
	for indicator in INDICATORS: totals[indicator] = 0
	var seen := {}
	for id in done:
		if not ACHIEVEMENTS.has(id) or seen.has(id): continue
		seen[id] = true
		for indicator in ACHIEVEMENTS[id].points:
			totals[indicator] = mini(INDICATOR_MAX, totals[indicator] + int(ACHIEVEMENTS[id].points[indicator]))
	return totals

static func percent(done: Array) -> int:
	var total := 0
	var totals := points(done)
	for indicator in INDICATORS: total += totals[indicator]
	return total

static func rank(value: int) -> Array:
	var current: Array = RANKS[0]
	for entry in RANKS:
		if value >= int(entry[0]): current = entry
	return current

static func next_rank(value: int) -> Array:
	for entry in RANKS:
		if value < int(entry[0]): return entry
	return []

## Conquistas que a história já garante, para saves feitos antes deste sistema.
static func implied_by_progress(exploration_done: bool, restoration_done: bool, storm_done := false) -> Array:
	var ids: Array = []
	for id in ACHIEVEMENTS:
		var chapter := int(ACHIEVEMENTS[id].chapter)
		if (chapter == 1 and exploration_done) or (chapter == 2 and restoration_done) or (chapter == 3 and storm_done): ids.append(id)
	return ids

static func gain_text(id: String) -> String:
	var parts: Array = []
	for indicator in ACHIEVEMENTS[id].points:
		parts.append("+%d %s" % [ACHIEVEMENTS[id].points[indicator], NAMES[indicator]])
	return "  ".join(parts)
