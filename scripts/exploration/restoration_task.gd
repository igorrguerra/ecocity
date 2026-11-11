class_name RestorationTask
extends RefCounted
## Fase 2: limpar, projetar uma rede ramificada, testar e recuperar três canteiros.
enum Stage { BRIEFING, CLEAN, DESIGN, PLANT, REPORT, COMPLETE }
const SOURCE := Vector2i(0, 1)
const GOALS := [Vector2i(4, 0), Vector2i(4, 2), Vector2i(2, 3)]
const ROOTS := [Vector2i(2, 1), Vector2i(2, 2)]
const DEBRIS := {"lata": 3, "bobina": 3, "tubos": 4}
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var stage: Stage = Stage.BRIEFING
var cleared: Array[String] = []
var planted: Array[int] = []
var hose := 0
var installed: Array[Vector2i] = []

func begin() -> void:
	if stage == Stage.BRIEFING:
		stage = Stage.CLEAN

func collect(id: String) -> bool:
	if stage != Stage.CLEAN or not DEBRIS.has(id) or cleared.has(id):
		return false
	cleared.append(id)
	hose += int(DEBRIS[id])
	if cleared.size() == DEBRIS.size():
		stage = Stage.DESIGN
	return true

func evaluate(cells: Array) -> Dictionary:
	var result := {"ok": false, "message": "", "reached": [], "wet": [], "cost": cells.size()}
	var selected: Array[Vector2i] = [SOURCE]
	for cell in cells:
		if not cell is Vector2i or cell.x < 0 or cell.x >= 5 or cell.y < 0 or cell.y >= 4 or cell == SOURCE or selected.has(cell):
			result.message = "O projeto contém uma peça inválida ou repetida."
			return result
		if ROOTS.has(cell):
			result.message = "Esse trecho atravessa raízes. Contorne a área protegida."
			return result
		selected.append(cell)
	var queue: Array[Vector2i] = [SOURCE]
	var visited: Array[Vector2i] = [SOURCE]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for direction in DIRECTIONS:
			var neighbor: Vector2i = current + direction
			if selected.has(neighbor) and not visited.has(neighbor):
				visited.append(neighbor)
				queue.append(neighbor)
	result.wet = visited
	for goal in GOALS:
		if visited.has(goal):
			result.reached.append(goal)
	if cells.size() > hose:
		result.message = "Você tem %d trechos de mangueira; o projeto usa %d." % [hose, cells.size()]
	elif result.reached.size() < GOALS.size():
		result.message = "Água em %d/3 canteiros. Ligue todos à cisterna." % result.reached.size()
	elif visited.size() != selected.size():
		result.message = "Há peças soltas. Retire-as ou conecte-as à rede."
	else:
		result.ok = true
		result.message = "Os três canteiros recebem água. Raízes preservadas!"
	return result

func install(cells: Array) -> bool:
	if stage != Stage.DESIGN or not evaluate(cells).ok:
		return false
	installed.assign(cells)
	hose -= cells.size()
	stage = Stage.PLANT
	return true

func plant(index: int) -> bool:
	if stage != Stage.PLANT or index < 0 or index >= 3 or planted.has(index):
		return false
	planted.append(index)
	if planted.size() == 3:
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
		Stage.CLEAN: return "Recolha os resíduos da clareira: %d/3." % cleared.size()
		Stage.DESIGN: return "Monte a irrigação na cisterna ao norte."
		Stage.PLANT: return "Recupere os canteiros irrigados: %d/3." % planted.size()
		Stage.REPORT: return "Mostre o resultado à Lia."
		_: return "Clareira recuperada. A mata pode voltar a crescer."

func snapshot() -> Dictionary:
	var cells: Array = []
	for cell in installed:
		cells.append([cell.x, cell.y])
	return {"started": stage != Stage.BRIEFING, "cleared": cleared.duplicate(), "installed": cells, "planted": planted.duplicate(), "completed": stage == Stage.COMPLETE}

func restore(data: Dictionary) -> void:
	if data.get("started") != true:
		return
	begin()
	if data.get("cleared") is Array:
		for id in data.cleared:
			if id is String:
				collect(id)
	if data.get("installed") is Array and stage == Stage.DESIGN:
		var cells: Array = []
		for cell in data.installed:
			if cell is Array and cell.size() == 2 and (cell[0] is int or cell[0] is float) and (cell[1] is int or cell[1] is float):
				if is_finite(float(cell[0])) and is_finite(float(cell[1])) and cell[0] == int(cell[0]) and cell[1] == int(cell[1]):
					cells.append(Vector2i(int(cell[0]), int(cell[1])))
		install(cells)
	if data.get("planted") is Array:
		for index in data.planted:
			if index is int or index is float:
				if is_finite(float(index)) and index == int(index):
					plant(int(index))
	if data.get("completed") == true:
		finish()
