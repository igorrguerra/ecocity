class_name RestorationTask
extends RefCounted
## Capítulo 2 — Águas Turvas.
## Investigar a poluição do córrego, conter o vazamento, limpar a clareira,
## projetar a irrigação sob pressão limitada e recuperar quatro canteiros.
enum Stage { BRIEFING, INVESTIGATE, CONTAIN, CLEAN, REPAIR, DESIGN, PLANT, REPORT, COMPLETE }
const SAVE_VERSION := 3

# --- Investigação: amostras ao longo do córrego (de cima para baixo) -------------------
## Altura (y no mundo) de cada ponto de coleta e de cada suspeito.
const SAMPLE_Y := [230, 420, 560, 760, 1080, 1380]
const SUSPECTS := {"tambores": 330, "cano": 640, "pneus": 1230}
const SUSPECT_NAMES := {"tambores": "Tambores da oficina", "cano": "Cano de drenagem", "pneus": "Pilha de pneus"}
const SOURCE_SUSPECT := "cano"
const START_STRIPS := 3
const REFILL_STRIPS := 3
const CLEAN_LIMIT := 20

# --- Rede de irrigação: 8×6, pressão e orçamento verificados por solver ----------------
## A rota mais barata (22 trechos) não tem pressão para os quatro canteiros;
## a solução válida usa dois troncos e custa 28. O jogador termina a limpeza com 29.
const WIDTH := 8
const HEIGHT := 6
const PRESSURE_LIMIT := 11
const SOURCE := Vector2i(0, 2)
const GOALS := [Vector2i(7, 0), Vector2i(7, 4), Vector2i(3, 5), Vector2i(5, 2)]
const ROOTS := [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(4, 1), Vector2i(4, 3), Vector2i(6, 2), Vector2i(6, 3)]
const CONTAMINATED := [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 2), Vector2i(5, 4), Vector2i(6, 0)]
const ROCKY := [Vector2i(1, 0), Vector2i(3, 0), Vector2i(5, 1), Vector2i(5, 5), Vector2i(7, 2), Vector2i(0, 4)]
const SPECIES := ["Ipê-amarelo", "Ingá", "Embaúba", "Aroeira"]
const SOILS := ["Ensolarado e seco", "Úmido, perto da água", "Solo degradado e aberto", "Pedregoso e resistente"]
const DEBRIS := {"lata": 5, "bobina": 5, "tubos": 6, "deposito": 5, "encosta": 5, "trilha": 5}
const REPAIR_COST := 2
const BARRIER_COUNT := 2
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var stage: Stage = Stage.BRIEFING
# investigação
var strips := START_STRIPS
var strip_refills := 0
var sampled: Array[int] = []
var wrong_accusations := 0
var source_found := false
# contenção
var valve_closed := false
var barriers: Array[int] = []
# clareira
var cleared: Array[String] = []
var planted: Array[int] = []
var hose := 0
var installed: Array[Vector2i] = []
var prepared: Array[int] = []
var sown: Array[int] = []
var water := 2
var cistern_repaired := false
var design_tests := 0

func begin() -> void:
	if stage == Stage.BRIEFING:
		stage = Stage.INVESTIGATE

# --- Investigação ----------------------------------------------------------------------
## Leitura de contaminação (%) do ponto. Acima do cano a água chega limpa da nascente.
static func reading(index: int) -> int:
	var y: int = SAMPLE_Y[index]
	var source_y: int = SUSPECTS[SOURCE_SUSPECT]
	if y < source_y:
		return 3 + index
	return int(round(94.0 - (y - source_y) * 0.03))

static func is_clean(value: int) -> bool:
	return value < CLEAN_LIMIT

## Coleta uma amostra: gasta uma tira e devolve a leitura, ou -1 se não for possível.
func sample(index: int) -> int:
	if stage != Stage.INVESTIGATE or index < 0 or index >= SAMPLE_Y.size() or sampled.has(index) or strips <= 0:
		return -1
	strips -= 1
	sampled.append(index)
	return reading(index)

func refill_strips() -> bool:
	if stage != Stage.INVESTIGATE or strips > 0:
		return false
	strips = REFILL_STRIPS
	strip_refills += 1
	return true

## Há provas quando a amostra limpa mais baixa acima do suspeito e a suja mais alta abaixo
## dele cercam apenas esse suspeito.
func has_evidence(suspect: String) -> bool:
	if not SUSPECTS.has(suspect):
		return false
	var y: int = SUSPECTS[suspect]
	var clean_above := -1
	var dirty_below := 1 << 30
	for index in sampled:
		var sample_y: int = SAMPLE_Y[index]
		if sample_y < y and is_clean(reading(index)): clean_above = maxi(clean_above, sample_y)
		if sample_y > y and not is_clean(reading(index)): dirty_below = mini(dirty_below, sample_y)
	if clean_above < 0 or dirty_below == 1 << 30:
		return false
	for other in SUSPECTS:
		if other != suspect and SUSPECTS[other] > clean_above and SUSPECTS[other] < dirty_below:
			return false
	return true

## "confirmed": fonte provada. "no_evidence": suspeito certo, faltam amostras. "wrong": não é a fonte.
func accuse(suspect: String) -> String:
	if stage != Stage.INVESTIGATE or not SUSPECTS.has(suspect):
		return "invalid"
	if suspect != SOURCE_SUSPECT:
		wrong_accusations += 1
		return "wrong"
	if not has_evidence(suspect):
		return "no_evidence"
	source_found = true
	stage = Stage.CONTAIN
	return "confirmed"

# --- Contenção -------------------------------------------------------------------------
func close_valve() -> bool:
	if stage != Stage.CONTAIN or valve_closed:
		return false
	valve_closed = true
	_check_contained()
	return true

func place_barrier(index: int) -> bool:
	if stage != Stage.CONTAIN or index < 0 or index >= BARRIER_COUNT or barriers.has(index):
		return false
	barriers.append(index)
	_check_contained()
	return true

func _check_contained() -> void:
	if valve_closed and barriers.size() == BARRIER_COUNT:
		stage = Stage.CLEAN

# --- Clareira --------------------------------------------------------------------------
func collect(id: String) -> bool:
	if stage != Stage.CLEAN or not DEBRIS.has(id) or cleared.has(id):
		return false
	cleared.append(id)
	hose += int(DEBRIS[id])
	if cleared.size() == DEBRIS.size():
		stage = Stage.REPAIR
	return true

static func cell_cost(cell: Vector2i) -> int:
	return 2 if ROCKY.has(cell) else 1

func evaluate(cells: Array) -> Dictionary:
	var result := {"ok": false, "message": "", "reached": [], "wet": [], "cost": 0, "distances": {}}
	var selected: Array[Vector2i] = [SOURCE]
	var cost := 0
	for cell in cells:
		if not cell is Vector2i or cell.x < 0 or cell.x >= WIDTH or cell.y < 0 or cell.y >= HEIGHT or cell == SOURCE or selected.has(cell):
			result.message = "O projeto contém uma peça inválida ou repetida."
			return result
		if ROOTS.has(cell):
			result.message = "Esse trecho atravessa raízes. Contorne a área protegida."
			return result
		if CONTAMINATED.has(cell):
			result.message = "Solo contaminado: a água sairia poluída. Desvie dessa área."
			return result
		selected.append(cell)
		cost += cell_cost(cell)
	var queue: Array[Vector2i] = [SOURCE]
	var distances := {SOURCE: 0}
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for direction in DIRECTIONS:
			var neighbor: Vector2i = current + direction
			if selected.has(neighbor) and not distances.has(neighbor):
				distances[neighbor] = int(distances[current]) + 1
				queue.append(neighbor)
	var ordered: Array = distances.keys()
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return distances[a] < distances[b])
	for cell in ordered:
		if int(distances[cell]) <= PRESSURE_LIMIT: result.wet.append(cell)
	for goal in GOALS:
		if distances.has(goal) and int(distances[goal]) <= PRESSURE_LIMIT:
			result.reached.append(goal)
	result.cost = cost
	result.distances = distances
	if cost > hose:
		result.message = "Você tem %d trechos de mangueira; o projeto usa %d." % [hose, cost]
	elif result.reached.size() < GOALS.size():
		var weak := 0
		for goal in GOALS:
			if distances.has(goal) and int(distances[goal]) > PRESSURE_LIMIT: weak += 1
		if weak > 0:
			result.message = "Pressão insuficiente em %d canteiro(s): a água perde força depois de %d passos. Encurte o caminho." % [weak, PRESSURE_LIMIT]
		else:
			result.message = "A água chega a %d/4 canteiros. Conecte todos à cisterna." % result.reached.size()
	elif distances.size() != selected.size():
		result.message = "Há peças soltas. Retire-as ou conecte-as à rede."
	else:
		result.ok = true
		result.message = "Os quatro canteiros recebem água limpa. Raízes preservadas!"
	return result

func install(cells: Array) -> bool:
	if stage != Stage.DESIGN or not evaluate(cells).ok:
		return false
	installed.assign(cells)
	hose -= int(evaluate(cells).cost)
	stage = Stage.PLANT
	return true

func repair_cistern() -> bool:
	if stage != Stage.REPAIR or hose < REPAIR_COST: return false
	hose -= REPAIR_COST
	cistern_repaired = true
	stage = Stage.DESIGN
	return true

func prepare(index: int) -> bool:
	if stage != Stage.PLANT or index < 0 or index >= GOALS.size() or prepared.has(index): return false
	prepared.append(index)
	return true

func sow(index: int, species: String) -> bool:
	if index < 0 or index >= SPECIES.size() or not prepared.has(index) or sown.has(index) or SPECIES[index] != species: return false
	sown.append(index)
	return true

func plant(index: int) -> bool:
	if stage != Stage.PLANT or not sown.has(index) or water <= 0 or planted.has(index):
		return false
	planted.append(index)
	water -= 1
	if planted.size() == GOALS.size():
		stage = Stage.REPORT
	return true

func refill() -> bool:
	if not cistern_repaired or water == 2: return false
	water = 2
	return true

func finish() -> bool:
	if stage != Stage.REPORT:
		return false
	stage = Stage.COMPLETE
	return true

## 3 estrelas: sem tiras extras, sem acusações erradas e no máximo 3 testes da rede.
func rating() -> int:
	var penalties := int(strip_refills > 0) + int(wrong_accusations > 0) + int(design_tests > 3)
	return clampi(3 - penalties, 1, 3)

func objective() -> String:
	match stage:
		Stage.BRIEFING: return "Converse com Lia na entrada da clareira."
		Stage.INVESTIGATE: return "Descubra a fonte da poluição: colete amostras no córrego (tiras: %d)." % strips
		Stage.CONTAIN:
			var done := int(valve_closed) + barriers.size()
			return "Contenha o vazamento antes da chuva: %d/3 (registro e 2 barreiras)." % done
		Stage.CLEAN: return "Recolha os resíduos da clareira: %d/6." % cleared.size()
		Stage.REPAIR: return "Conserte o filtro da cisterna com %d trechos de mangueira." % REPAIR_COST
		Stage.DESIGN: return "Projete a irrigação na cisterna: quatro canteiros, pressão até %d passos." % PRESSURE_LIMIT
		Stage.PLANT: return "Prepare, plante e regue os canteiros: %d/4." % planted.size()
		Stage.REPORT: return "O céu escureceu. Fale com a Lia."
		_: return "Clareira recuperada. O córrego voltou a correr limpo."

func snapshot() -> Dictionary:
	var cells: Array = []
	for cell in installed:
		cells.append([cell.x, cell.y])
	return {"version": SAVE_VERSION, "started": stage != Stage.BRIEFING, "sampled": sampled.duplicate(), "wrong": wrong_accusations, "source_found": source_found, "valve": valve_closed, "barriers": barriers.duplicate(), "cleared": cleared.duplicate(), "cistern_repaired": cistern_repaired, "installed": cells, "design_tests": design_tests, "prepared": prepared.duplicate(), "sown": sown.duplicate(), "planted": planted.duplicate(), "water": water, "completed": stage == Stage.COMPLETE}

## Reconstrói o progresso repetindo as ações; valores adulterados não liberam etapas.
func restore(data: Dictionary) -> void:
	if data.get("version") != SAVE_VERSION or data.get("started") != true:
		return
	begin()
	for index in _ints(data.get("sampled")):
		if strips == 0: refill_strips()
		sample(index)
	wrong_accusations = clampi(_int(data.get("wrong"), 0), 0, 99)
	if data.get("source_found") == true and has_evidence(SOURCE_SUSPECT):
		source_found = true
		stage = Stage.CONTAIN
	if data.get("valve") == true: close_valve()
	for index in _ints(data.get("barriers")): place_barrier(index)
	if data.get("cleared") is Array:
		for id in data.cleared:
			if id is String: collect(id)
	if data.get("cistern_repaired") == true: repair_cistern()
	design_tests = clampi(_int(data.get("design_tests"), 0), 0, 999)
	if data.get("installed") is Array and stage == Stage.DESIGN:
		var cells: Array = []
		for cell in data.installed:
			if cell is Array and cell.size() == 2 and _is_whole(cell[0]) and _is_whole(cell[1]):
				cells.append(Vector2i(int(cell[0]), int(cell[1])))
		install(cells)
	for index in _ints(data.get("prepared")): prepare(index)
	for index in _ints(data.get("sown")):
		if index >= 0 and index < SPECIES.size(): sow(index, SPECIES[index])
	for index in _ints(data.get("planted")):
		water = 2
		plant(index)
	water = clampi(_int(data.get("water"), water), 0, 2)
	if data.get("completed") == true:
		finish()

static func _is_whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))

static func _int(value: Variant, fallback: int) -> int:
	return int(value) if _is_whole(value) else fallback

static func _ints(value: Variant) -> Array[int]:
	var result: Array[int] = []
	if value is Array:
		for item in value:
			if _is_whole(item): result.append(int(item))
	return result
