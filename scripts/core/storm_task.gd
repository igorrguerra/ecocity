class_name StormTask
extends RefCounted
## Capítulo 3 — A Grande Chuva: regras puras dos cinco desafios, nota e save.
## O save guarda as AÇÕES; restore() as repete por estas mesmas regras, então
## valores adulterados não liberam etapas (como RestorationTask).
enum Stage { BRIEFING, SHELTER, ECOPOINT, DRAINAGE, SLOPE, BRIDGE, FINALE, COMPLETE }
const VERSION := 1

# --- Desafio 1: Alerta e abrigo (grafo) -----------------------------------------------
## Pontos do mapa das rotas: nome e posição no pergaminho (720 × 380).
const NODES := {
	"abrigo": ["Abrigo", Vector2(78, 300)],
	"escada": ["Escadaria", Vector2(196, 214)],
	"praca": ["Praça", Vector2(156, 86)],
	"oficina": ["Oficina", Vector2(352, 58)],
	"trilha": ["Trilha", Vector2(372, 196)],
	"horta": ["Horta", Vector2(304, 318)],
	"pomar": ["Pomar", Vector2(500, 314)],
	"margem": ["Margem", Vector2(560, 136)],
	"pier": ["Píer", Vector2(636, 236)],
}
## [a, b, minutos, tipo]. "escada" = degraus (a Dona Cida não sobe).
const EDGES := [
	["praca", "escada", 2, ""], ["escada", "abrigo", 2, "escada"], ["praca", "abrigo", 4, ""],
	["praca", "trilha", 2, ""], ["praca", "oficina", 2, ""], ["oficina", "trilha", 2, ""],
	["oficina", "margem", 2, ""], ["margem", "pier", 1, ""], ["margem", "trilha", 2, ""],
	["trilha", "escada", 2, ""], ["trilha", "horta", 2, ""], ["horta", "abrigo", 3, ""],
	["horta", "pomar", 2, ""], ["pomar", "pier", 2, ""], ["pomar", "trilha", 3, ""],
	["horta", "escada", 3, ""],
]
## Rodadas: o mais perto do rio primeiro. As trilhas alagadas só aumentam.
const ROUNDS := [
	{"who": "bento", "from": "pier", "limit": 7, "flooded": [6], "no_stairs": false, "via": ""},
	{"who": "cida", "from": "horta", "limit": 8, "flooded": [6, 7, 8, 11, 13], "no_stairs": true, "via": ""},
	{"who": "tiago", "from": "praca", "limit": 8, "flooded": [2, 6, 7, 8, 10, 11, 13, 14], "no_stairs": false, "via": "oficina"},
]
const SHELTER_NAMES := {"bento": "Seu Bento", "cida": "Dona Cida", "tiago": "Tiago"}

# --- Desafio 2: Ecoponto em perigo (transporte) ---------------------------------------
## Tambores na margem: faixa 1 = mais perto do rio. O de tampa branca está vazio.
const BARRELS := {
	"b1": {"position": Vector2(938, 792), "band": 1, "oil": true},
	"vazio": {"position": Vector2(942, 840), "band": 1, "oil": false},
	"b2": {"position": Vector2(936, 884), "band": 1, "oil": true},
	"b3": {"position": Vector2(898, 812), "band": 2, "oil": true},
	"b4": {"position": Vector2(900, 848), "band": 2, "oil": true},
	"b5": {"position": Vector2(858, 792), "band": 3, "oil": true},
	"b6": {"position": Vector2(860, 856), "band": 3, "oil": true},
}
const CART_CAPACITY := 2
const TRIPS := 3
const PLATFORM := Vector2(800, 904)

# --- Desafio 3: Drenagem com a natureza (grade) ---------------------------------------
const GRID_W := 8
const GRID_H := 6
## S nascente, P pedra, R raízes, C casa, L brejo, . terra.
const GRID := [
	".S..S...",
	"...R....",
	".P...R..",
	"...P.P.L",
	"R....R.L",
	".CC.CC.L",
]
const PIECE_LIMITS := {"vala": 3, "saco": 2, "jardim": 1}
const PIECE_NAMES := {"vala": "Vala", "saco": "Saco de areia", "jardim": "Jardim de chuva"}
## Solução de referência (também usada pela Dica do painel).
const DRAIN_SOLUTION := {Vector2i(2, 3): "jardim", Vector2i(4, 3): "saco", Vector2i(6, 3): "vala"}

# --- Desafio 4: Encosta e raízes (espécies) -------------------------------------------
const SLOPE_POINTS := [Vector2(494, 262), Vector2(552, 216), Vector2(604, 252), Vector2(550, 284)]
const SLOPE_SOILS := [
	"Pé do barranco: a água da chuva empoça aqui",
	"Topo do barranco: seco e no sol forte",
	"Meio do barranco: pedras soltas no chão",
	"Cicatriz de terra nua, onde já desmoronou",
]
const SLOPE_SPECIES := ["Ingá", "Ipê-amarelo", "Aroeira", "Embaúba"]
const SPECIES := ["Ipê-amarelo", "Ingá", "Embaúba", "Aroeira"]
const ROOTS := {
	"Ipê-amarelo": "raiz funda, aguenta seca e sol",
	"Ingá": "raízes fortes, gosta de umidade",
	"Embaúba": "pioneira, cobre a terra nua depressa",
	"Aroeira": "raízes que agarram as pedras",
}

# --- Desafio 5: a ponte ---------------------------------------------------------------
const NAILS := 4

var stage := Stage.BRIEFING
# Abrigo
var round_index := 0
var routes: Array = []
var sheltered: Array = []
var route_fails := 0
# Ecoponto
var cart: Array = []
var on_platform: Array = []
var lost: Array = []
var sunk_empty := false
var trips := 0
var eco_log: Array = []
# Drenagem
var drain_tests := 0
var drain_pieces: Dictionary = {}
# Encosta
var dug: Array = []
var planted: Array = []
var slope_errors := 0
# Ponte
var bridge_seen := false
var nails := 0
var repair_misses := 0

func begin() -> bool:
	if stage != Stage.BRIEFING:
		return false
	stage = Stage.SHELTER
	return true

# --- Abrigo ---------------------------------------------------------------------------
func current_round() -> Dictionary:
	return ROUNDS[mini(round_index, ROUNDS.size() - 1)]

static func edge_between(a: String, b: String) -> int:
	for i in EDGES.size():
		if (EDGES[i][0] == a and EDGES[i][1] == b) or (EDGES[i][0] == b and EDGES[i][1] == a):
			return i
	return -1

## Avalia um traçado (índices de trilhas) da rodada. Devolve ok, motivo, tempo,
## a sequência de pontos e até onde o morador consegue andar (`reach`).
static func evaluate_route(round_number: int, edges: Array) -> Dictionary:
	var info: Dictionary = ROUNDS[clampi(round_number, 0, ROUNDS.size() - 1)]
	var result := {"ok": false, "reason": "vazio", "time": 0, "path": [], "reach": 0, "bad_edge": -1}
	var chosen: Array = []
	for edge in edges:
		if (edge is int or edge is float) and int(edge) >= 0 and int(edge) < EDGES.size() and not chosen.has(int(edge)):
			chosen.append(int(edge))
	if chosen.is_empty():
		return result
	# Segue o caminho a partir do morador; precisa ser simples e usar todas as trilhas.
	var path: Array = [info.from]
	var used: Array = []
	var node: String = info.from
	while true:
		var next_edge := -1
		for edge in chosen:
			if used.has(edge): continue
			if EDGES[edge][0] == node or EDGES[edge][1] == node:
				if next_edge != -1:
					result.reason = "desconectado"
					return result
				next_edge = edge
		if next_edge == -1:
			break
		used.append(next_edge)
		node = EDGES[next_edge][1] if EDGES[next_edge][0] == node else EDGES[next_edge][0]
		if path.has(node):
			result.reason = "desconectado"
			return result
		path.append(node)
		if node == "abrigo":
			break
	result.path = path
	if node != "abrigo" or used.size() != chosen.size():
		result.reason = "desconectado"
		result.reach = used.size()
		return result
	var minutes := 0
	for i in used.size():
		var edge: int = used[i]
		if info.flooded.has(edge):
			result.reason = "alagada"
			result.reach = i
			result.bad_edge = edge
			return result
		if info.no_stairs and EDGES[edge][3] == "escada":
			result.reason = "escada"
			result.reach = i
			result.bad_edge = edge
			return result
		minutes += int(EDGES[edge][2])
	result.time = minutes
	result.reach = used.size()
	if info.via != "" and not path.has(info.via):
		result.reason = "parada"
		return result
	if minutes > int(info.limit):
		result.reason = "lento"
		return result
	result.ok = true
	result.reason = "ok"
	return result

static func route_message(round_number: int, result: Dictionary) -> String:
	var info: Dictionary = ROUNDS[clampi(round_number, 0, ROUNDS.size() - 1)]
	var who: String = SHELTER_NAMES[info.who]
	match result.reason:
		"ok": return "%s chegou ao abrigo em %d minutos!" % [who, result.time]
		"vazio": return "Clique nas trilhas para traçar o caminho até o abrigo."
		"desconectado": return "O caminho precisa ir, sem pausas nem desvios, de %s até o abrigo." % who
		"alagada": return "Essa trilha alagou! Procure outra passagem."
		"escada": return "A Dona Cida não consegue subir a escadaria. Procure um caminho sem degraus."
		"parada": return "O Tiago precisa passar na oficina para buscar os sacos de areia."
		"lento": return "%d minutos: a água chega antes (limite %d). Procure um caminho mais curto." % [result.time, info.limit]
	return ""

## Guiar o morador: aprovado, ele vai para o abrigo; reprovado, conta na nota.
func submit_route(edges: Array) -> Dictionary:
	if stage != Stage.SHELTER:
		return {"ok": false, "reason": "fora"}
	var result := evaluate_route(round_index, edges)
	if result.ok:
		routes.append(edges.duplicate())
		sheltered.append(current_round().who)
		round_index += 1
		if round_index >= ROUNDS.size():
			stage = Stage.ECOPOINT
	else:
		route_fails += 1
	return result

## Rota aprovada de referência de uma rodada (dica e testes).
static func reference_route(round_number: int) -> Array:
	var stops: Array = [["pier", "margem", "trilha", "escada", "abrigo"], ["horta", "trilha", "praca", "abrigo"], ["praca", "oficina", "trilha", "escada", "abrigo"]][round_number]
	var edges: Array = []
	for i in stops.size() - 1:
		edges.append(edge_between(stops[i], stops[i + 1]))
	return edges

# --- Ecoponto -------------------------------------------------------------------------
func barrel_state(id: String) -> String:
	if on_platform.has(id): return "plataforma"
	if cart.has(id): return "carrinho"
	if lost.has(id): return "perdido"
	if id == "vazio" and sunk_empty: return "submerso"
	return "margem"

func flood_band() -> int:
	return trips

func load_barrel(id: String) -> bool:
	if stage != Stage.ECOPOINT or not BARRELS.has(id) or barrel_state(id) != "margem" or cart.size() >= CART_CAPACITY:
		return false
	cart.append(id)
	eco_log.append("load:" + id)
	return true

## Descarrega na plataforma. Cada viagem é uma maré: a faixa `trips` alaga.
## Devolve {saved, flooded (óleo alcançado), empty (o vazio foi levado)}.
func unload() -> Dictionary:
	if stage != Stage.ECOPOINT or cart.is_empty():
		return {}
	var report := {"saved": cart.duplicate(), "flooded": [], "empty": cart.has("vazio")}
	on_platform.append_array(cart)
	cart.clear()
	trips += 1
	eco_log.append("unload")
	for id in BARRELS:
		if int(BARRELS[id].band) <= trips and barrel_state(id) == "margem":
			if BARRELS[id].oil:
				lost.append(id)
				report.flooded.append(id)
			else:
				sunk_empty = true
	if trips >= TRIPS or oil_left() == 0:
		# Depois da última maré, o que ficou na margem é alcançado pela água.
		for id in BARRELS:
			if barrel_state(id) == "margem" and BARRELS[id].oil:
				lost.append(id)
				report.flooded.append(id)
		stage = Stage.DRAINAGE
	return report

func oil_left() -> int:
	var count := 0
	for id in BARRELS:
		if BARRELS[id].oil and barrel_state(id) in ["margem", "carrinho"]:
			count += 1
	return count

func oil_saved() -> int:
	var count := 0
	for id in on_platform:
		if BARRELS[id].oil: count += 1
	return count

## Ordem de referência: em cada viagem, os dois tambores de óleo mais perto da água.
const ECO_SOLUTION := [["b1", "b2"], ["b3", "b4"], ["b5", "b6"]]

# --- Drenagem -------------------------------------------------------------------------
static func terrain(cell: Vector2i) -> String:
	if cell.x < 0 or cell.y < 0 or cell.x >= GRID_W or cell.y >= GRID_H:
		return "#"
	return String(GRID[cell.y])[cell.x]

static func sources() -> Array:
	var list: Array = []
	for x in GRID_W:
		if terrain(Vector2i(x, 0)) == "S": list.append(Vector2i(x, 0))
	return list

static func can_place(cell: Vector2i, piece: String) -> bool:
	return PIECE_LIMITS.has(piece) and terrain(cell) == "."

static func count_pieces(pieces: Dictionary, piece: String) -> int:
	var count := 0
	for cell in pieces:
		if pieces[cell] == piece: count += 1
	return count

## Peças válidas (tipo certo, terreno livre e dentro dos limites).
static func valid_pieces(pieces: Dictionary) -> bool:
	for cell in pieces:
		if not cell is Vector2i or not can_place(cell, str(pieces[cell])):
			return false
	for piece in PIECE_LIMITS:
		if count_pieces(pieces, piece) > int(PIECE_LIMITS[piece]):
			return false
	return true

## Caminho de uma enxurrada: [{cells, outcome}]. outcome: "brejo", "jardim",
## "casa", "rua" ou "poca" (empoçou).
static func flow(source: Vector2i, pieces: Dictionary) -> Dictionary:
	var cells: Array = [source]
	var visited := {source: true}
	var cell := source
	for step in 80:
		var here := terrain(cell)
		var piece: String = pieces.get(cell, "")
		if here == "L": return {"cells": cells, "outcome": "brejo"}
		if piece == "jardim": return {"cells": cells, "outcome": "jardim"}
		if here == "C": return {"cells": cells, "outcome": "casa"}
		var next := Vector2i(-99, -99)
		if piece == "vala":
			# Segue a vala: prefere descer, depois ir ao brejo (→), depois ←, depois ↑.
			for offset in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
				var candidate: Vector2i = cell + offset
				if visited.has(candidate): continue
				if pieces.get(candidate, "") in ["vala", "jardim"] or terrain(candidate) == "L":
					next = candidate
					break
		if next.x == -99:
			var below := cell + Vector2i.DOWN
			if below.y >= GRID_H:
				return {"cells": cells, "outcome": "rua"}
			if _blocks(below, pieces):
				var east := cell + Vector2i.RIGHT
				var west := cell + Vector2i.LEFT
				if not _blocks(east, pieces) and not visited.has(east): next = east
				elif not _blocks(west, pieces) and not visited.has(west): next = west
				else: return {"cells": cells, "outcome": "poca"}
			else:
				next = below
		if visited.has(next):
			return {"cells": cells, "outcome": "poca"}
		visited[next] = true
		cells.append(next)
		cell = next
	return {"cells": cells, "outcome": "poca"}

static func _blocks(cell: Vector2i, pieces: Dictionary) -> bool:
	var here := terrain(cell)
	return here == "#" or here == "P" or pieces.get(cell, "") == "saco"

static func simulate(pieces: Dictionary) -> Dictionary:
	var flows: Array = []
	var ok := valid_pieces(pieces)
	for source in sources():
		var result := flow(source, pieces)
		flows.append(result)
		if not result.outcome in ["brejo", "jardim"]:
			ok = false
	return {"ok": ok, "flows": flows}

static func drain_message(result: Dictionary) -> String:
	if result.ok:
		return "As duas enxurradas foram desviadas! Nenhuma casa molhou."
	for i in result.flows.size():
		var side := "da esquerda" if i == 0 else "da direita"
		match result.flows[i].outcome:
			"casa": return "A enxurrada %s chegou a uma casa. Desvie antes que ela desça." % side
			"rua": return "A enxurrada %s desceu para a rua das casas." % side
			"poca": return "A enxurrada %s ficou presa e empoçou. Deixe um lado livre para ela escorrer." % side
	return "Use no máximo 3 valas, 2 sacos e 1 jardim, só em terra livre."

func test_drainage(pieces: Dictionary) -> Dictionary:
	drain_tests += 1
	return simulate(pieces)

func install_drainage(pieces: Dictionary) -> bool:
	if stage != Stage.DRAINAGE or not simulate(pieces).ok:
		return false
	drain_pieces = pieces.duplicate()
	stage = Stage.SLOPE
	return true

# --- Encosta --------------------------------------------------------------------------
func dig(index: int) -> bool:
	if stage != Stage.SLOPE or index < 0 or index >= SLOPE_POINTS.size() or dug.has(index):
		return false
	dug.append(index)
	return true

## Escolha da espécie no minijogo de plantio: errada conta na nota e não gasta a muda.
func choose_species(index: int, species: String) -> bool:
	if stage != Stage.SLOPE or index < 0 or index >= SLOPE_POINTS.size():
		return false
	if species != SLOPE_SPECIES[index]:
		slope_errors += 1
		return false
	return true

## "ok", "errada" (não gasta a muda, conta na nota) ou "" (ação inválida).
func plant(index: int, species: String) -> String:
	if stage != Stage.SLOPE or not dug.has(index) or planted.has(index):
		return ""
	if species != SLOPE_SPECIES[index]:
		slope_errors += 1
		return "errada"
	planted.append(index)
	if planted.size() == SLOPE_POINTS.size():
		stage = Stage.BRIDGE
	return "ok"

# --- Ponte e final --------------------------------------------------------------------
func see_bridge() -> bool:
	if stage != Stage.BRIDGE or bridge_seen:
		return false
	bridge_seen = true
	return true

## Uma martelada: acerto prega, erro só conta.
func hammer(hit: bool) -> bool:
	if stage != Stage.BRIDGE or not bridge_seen:
		return false
	if hit:
		nails += 1
		if nails >= NAILS:
			stage = Stage.FINALE
	else:
		repair_misses += 1
	return true

func finish() -> bool:
	if stage != Stage.FINALE:
		return false
	stage = Stage.COMPLETE
	return true

# --- Nota e textos --------------------------------------------------------------------
func penalties() -> Array:
	var list: Array = []
	if route_fails > 1: list.append("rotas")
	if not lost.is_empty(): list.append("tambores")
	if drain_tests > 3: list.append("drenagem")
	if slope_errors > 1: list.append("mudas")
	if repair_misses > 3: list.append("marteladas")
	return list

func rating() -> int:
	return maxi(1, 3 - penalties().size())

func objective() -> String:
	match stage:
		Stage.BRIEFING: return "Fale com a Lia na praça: um temporal está chegando."
		Stage.SHELTER: return "Abra o mapa das rotas no mural da Associação e leve %s ao abrigo (%d/3)." % [SHELTER_NAMES[current_round().who], sheltered.size()]
		Stage.ECOPOINT: return "Leve os tambores de óleo à plataforma antes da água (viagem %d/3, carrinho %d/2)." % [mini(trips + 1, TRIPS), cart.size()]
		Stage.DRAINAGE: return "No painel do rio, desvie a enxurrada das casas para o brejo."
		Stage.SLOPE: return "Segure a encosta: cave e plante a muda certa em cada cova (%d/4)." % planted.size()
		Stage.BRIDGE: return "Prenda as tábuas soltas da ponte (%d/%d pregos)." % [nails, NAILS] if bridge_seen else "A cheia chegou à passagem! Corra até a ponte."
		Stage.FINALE: return "A chuva está passando. Fale com a Lia na ponte."
	return "VerdeVale venceu a Grande Chuva! Explore a vila e ajude os moradores."

# --- Save -----------------------------------------------------------------------------
func snapshot() -> Dictionary:
	var drain: Array = []
	for cell in drain_pieces:
		drain.append([cell.x, cell.y, drain_pieces[cell]])
	var slope: Array = []
	for index in planted:
		slope.append([index, SLOPE_SPECIES[index]])
	return {
		"version": VERSION, "begun": stage >= Stage.SHELTER, "routes": routes.duplicate(true), "route_fails": route_fails,
		"eco": eco_log.duplicate(), "drain": drain, "drain_tests": drain_tests, "dug": dug.duplicate(), "slope": slope,
		"slope_errors": slope_errors, "bridge_seen": bridge_seen, "nails": nails, "repair_misses": repair_misses,
		"finished": stage == Stage.COMPLETE,
	}

## Repete as ações salvas pelas regras; o que não for válido é ignorado.
func restore(data: Variant) -> void:
	if not data is Dictionary or int(data.get("version", 0)) != VERSION:
		return
	if data.get("begun", false) == true:
		begin()
	for edges in _array(data.get("routes")):
		if edges is Array and stage == Stage.SHELTER:
			submit_route(edges)
	route_fails = _count(data.get("route_fails"))
	for entry in _array(data.get("eco")):
		if not entry is String: continue
		if entry.begins_with("load:"): load_barrel(entry.substr(5))
		elif entry == "unload": unload()
	var pieces := {}
	for item in _array(data.get("drain")):
		if item is Array and item.size() == 3 and (item[0] is int or item[0] is float) and (item[1] is int or item[1] is float) and item[2] is String:
			pieces[Vector2i(int(item[0]), int(item[1]))] = item[2]
	install_drainage(pieces)
	drain_tests = maxi(_count(data.get("drain_tests")), 1 if stage > Stage.DRAINAGE else 0)
	for index in _array(data.get("dug")):
		if index is int or index is float: dig(int(index))
	for item in _array(data.get("slope")):
		if item is Array and item.size() == 2 and (item[0] is int or item[0] is float) and item[1] is String:
			plant(int(item[0]), item[1])
	slope_errors = _count(data.get("slope_errors"))
	if data.get("bridge_seen", false) == true:
		see_bridge()
	for i in mini(_count(data.get("nails")), NAILS):
		hammer(true)
	repair_misses = _count(data.get("repair_misses"))
	if data.get("finished", false) == true:
		finish()

static func _array(value: Variant) -> Array:
	return value if value is Array else []

static func _count(value: Variant) -> int:
	return clampi(int(value), 0, 999) if (value is int or value is float) and is_finite(float(value)) else 0
