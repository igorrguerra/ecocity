class_name RestorationTask
extends RefCounted
## Fase 2: limpar, projetar uma rede ramificada, testar e recuperar quatro canteiros.
enum Stage { BRIEFING, CLEAN, REPAIR, DESIGN, PLANT, REPORT, COMPLETE }
const WIDTH := 7
const HEIGHT := 5
const PRESSURE_LIMIT := 12
const SOURCE := Vector2i(0, 2)
const GOALS := [Vector2i(6, 0), Vector2i(6, 4), Vector2i(3, 4), Vector2i(5, 2)]
const ROOTS := [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 3)]
const ROCKY := [Vector2i(1, 0), Vector2i(1, 4)]
const SPECIES := ["Ipê-amarelo", "Ingá", "Embaúba", "Aroeira"]
const SOILS := ["Ensolarado e seco", "Úmido, perto da água", "Solo degradado e aberto", "Pedregoso e resistente"]
const DEBRIS := {"lata": 3, "bobina": 3, "tubos": 4, "deposito": 3, "encosta": 3, "trilha": 3}
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var stage: Stage = Stage.BRIEFING
var cleared: Array[String] = []
var planted: Array[int] = []
var hose := 0
var installed: Array[Vector2i] = []
var prepared: Array[int] = []
var sown: Array[int] = []
var water := 2
var cistern_repaired := false

func begin() -> void:
	if stage == Stage.BRIEFING:
		stage = Stage.CLEAN

func collect(id: String) -> bool:
	if stage != Stage.CLEAN or not DEBRIS.has(id) or cleared.has(id):
		return false
	cleared.append(id)
	hose += int(DEBRIS[id])
	if cleared.size() == DEBRIS.size():
		stage = Stage.REPAIR
	return true

func evaluate(cells: Array) -> Dictionary:
	var result := {"ok": false, "message": "", "reached": [], "wet": [], "cost": cells.size()}
	var selected: Array[Vector2i] = [SOURCE]
	var cost := 0
	for cell in cells:
		if not cell is Vector2i or cell.x < 0 or cell.x >= WIDTH or cell.y < 0 or cell.y >= HEIGHT or cell == SOURCE or selected.has(cell):
			result.message = "O projeto contém uma peça inválida ou repetida."
			return result
		if ROOTS.has(cell):
			result.message = "Esse trecho atravessa raízes. Contorne a área protegida."
			return result
		selected.append(cell)
		cost += 2 if ROCKY.has(cell) else 1
	var queue: Array[Vector2i] = [SOURCE]
	var visited: Array[Vector2i] = [SOURCE]
	var distances := {SOURCE: 0}
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for direction in DIRECTIONS:
			var neighbor: Vector2i = current + direction
			if selected.has(neighbor) and not visited.has(neighbor):
				distances[neighbor] = int(distances[current]) + 1
				visited.append(neighbor)
				queue.append(neighbor)
	result.wet = []
	for cell in visited:
		if int(distances[cell]) <= PRESSURE_LIMIT: result.wet.append(cell)
	for goal in GOALS:
		if visited.has(goal) and int(distances[goal]) <= PRESSURE_LIMIT:
			result.reached.append(goal)
	result.cost = cost
	if cost > hose:
		result.message = "Você tem %d trechos de mangueira; o projeto usa %d." % [hose, cost]
	elif result.reached.size() < GOALS.size():
		result.message = "Pressão suficiente em %d/4 canteiros. Cada destino deve ficar a até 12 passos da cisterna." % result.reached.size()
	elif visited.size() != selected.size():
		result.message = "Há peças soltas. Retire-as ou conecte-as à rede."
	else:
		result.ok = true
		result.message = "Os quatro canteiros recebem água. Raízes preservadas!"
	return result

func install(cells: Array) -> bool:
	if stage != Stage.DESIGN or not evaluate(cells).ok:
		return false
	installed.assign(cells)
	hose -= int(evaluate(cells).cost)
	stage = Stage.PLANT
	return true

func plant(index: int) -> bool:
	if stage != Stage.PLANT or not sown.has(index) or water <= 0 or planted.has(index):
		return false
	planted.append(index)
	water -= 1
	if planted.size() == GOALS.size():
		stage = Stage.REPORT
	return true

func finish() -> bool:
	if stage != Stage.REPORT:
		return false
	stage = Stage.COMPLETE
	return true

func objective() -> String:
	match stage:
		Stage.BRIEFING: return "Converse com Lia na entrada da clareira."
		Stage.CLEAN: return "Recolha os resíduos da clareira: %d/6." % cleared.size()
		Stage.REPAIR: return "Conserte o filtro da cisterna com 2 trechos de mangueira."
		Stage.DESIGN: return "Monte a irrigação na cisterna ao norte."
		Stage.PLANT: return "Prepare, plante e regue os canteiros: %d/4." % planted.size()
		Stage.REPORT: return "Mostre o resultado à Lia."
		_: return "Clareira recuperada. A mata pode voltar a crescer."

func snapshot() -> Dictionary:
	var cells: Array = []
	for cell in installed:
		cells.append([cell.x, cell.y])
	return {"started": stage != Stage.BRIEFING, "cleared": cleared.duplicate(), "installed": cells, "planted": planted.duplicate(), "completed": stage == Stage.COMPLETE, "version": 2, "prepared": prepared.duplicate(), "sown": sown.duplicate(), "water": water, "cistern_repaired": cistern_repaired}

func restore(data: Dictionary) -> void:
	if data.get("started") != true:
		return
	var legacy: bool = data.get("version", 0) != 2
	begin()
	if data.get("cleared") is Array:
		for id in data.cleared:
			if id is String:
				collect(id)
	# A versão antiga preserva as coletas; a rede ampliada precisa de um novo projeto.
	if legacy: return
	if data.get("cistern_repaired") == true: repair_cistern()
	if data.get("installed") is Array and stage == Stage.DESIGN:
		var cells: Array = []
		for cell in data.installed:
			if cell is Array and cell.size() == 2 and (cell[0] is int or cell[0] is float) and (cell[1] is int or cell[1] is float):
				if is_finite(float(cell[0])) and is_finite(float(cell[1])) and cell[0] == int(cell[0]) and cell[1] == int(cell[1]):
					cells.append(Vector2i(int(cell[0]), int(cell[1])))
		install(cells)
	if data.get("prepared") is Array:
		for index in data.prepared:
			if index is int or index is float: prepare(int(index))
	if data.get("sown") is Array:
		for index in data.sown:
			if index is int or index is float:
				var i := int(index)
				if i >= 0 and i < SPECIES.size(): sow(i, SPECIES[i])
	if data.get("planted") is Array:
		for index in data.planted:
			if index is int or index is float:
				if is_finite(float(index)) and index == int(index):
					water = 2
					plant(int(index))
	if data.get("water") is int or data.get("water") is float: water = clampi(int(data.water), 0, 2)
	if data.get("completed") == true:
		finish()

func repair_cistern() -> bool:
	if stage != Stage.REPAIR or hose < 2: return false
	hose -= 2
	cistern_repaired = true
	stage = Stage.DESIGN
	return true

func prepare(index: int) -> bool:
	if stage != Stage.PLANT or index < 0 or index >= GOALS.size() or prepared.has(index): return false
	prepared.append(index)
	return true

func sow(index: int, species: String) -> bool:
	if not prepared.has(index) or sown.has(index) or SPECIES[index] != species: return false
	sown.append(index)
	return true

func refill() -> bool:
	if not cistern_repaired or water == 2: return false
	water = 2
	return true
