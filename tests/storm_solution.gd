extends RefCounted
## Solução de referência do Capítulo 3 (A Grande Chuva), usada pelos testes de campanha.
## Abrigo: as três rotas aprovadas (o mais perto do rio primeiro).
static func routes() -> Array:
	return [StormTask.reference_route(0), StormTask.reference_route(1), StormTask.reference_route(2)]
## Armadilhas do abrigo: rodada 2 pela escadaria; rodada 3 sem passar na oficina.
static func trap_routes() -> Array:
	return [
		[StormTask.edge_between("horta", "trilha"), StormTask.edge_between("trilha", "escada"), StormTask.edge_between("escada", "abrigo")],
		[StormTask.edge_between("praca", "escada"), StormTask.edge_between("escada", "abrigo")],
	]
## Ecoponto: em cada viagem, os dois tambores de óleo mais perto da água.
const ECOPOINT := StormTask.ECO_SOLUTION
## Drenagem: jardim de chuva, saco de areia e vala.
const DRAINAGE := StormTask.DRAIN_SOLUTION
## Encosta: espécie de cada cova.
const SLOPE := StormTask.SLOPE_SPECIES

## Joga o desafio 1 pelo minijogo aberto em `scene.minigame`.
static func solve_shelter(scene) -> void:
	scene.player_position = scene.MURAL + Vector2(0, 30)
	scene.interaction_revision = -1
	scene.interact()
	for edges in routes():
		var game: ShelterMinigame = scene.minigame
		game.selected = edges.duplicate()
		game.guide()
		game.skip_walk()

## Desafio 2: carrega e descarrega pelos gestos do mundo.
static func solve_ecopoint(scene) -> void:
	for trip in ECOPOINT:
		for id in trip:
			scene.player_position = StormTask.BARRELS[id].position + Vector2(0, 14)
			scene.interaction_revision = -1
			scene.interact()
			scene.field_action.advance(5)
		scene.player_position = StormTask.PLATFORM + Vector2(0, -40)
		scene.interaction_revision = -1
		scene.interact()
		scene.field_action.advance(5)
		while not scene.dialogue.is_empty():
			scene._advance_dialogue()

static func solve_drainage(scene) -> void:
	scene.player_position = scene.BOARD + Vector2(0, 40)
	scene.interaction_revision = -1
	scene.interact()
	var game: DrainageMinigame = scene.minigame
	game.pieces = DRAINAGE.duplicate()
	game.test()
	game.skip_animation()
	game.install()

## Desafio 4: o minijogo de plantio em cada cova (escolher, cavar, plantar, firmar).
static func solve_slope(scene) -> bool:
	var ok := true
	for i in StormTask.SLOPE_POINTS.size():
		scene.player_position = StormTask.SLOPE_POINTS[i] + Vector2(0, 24)
		scene.interaction_revision = -1
		scene.interact()
		ok = CampaignSolution.solve_planting(scene, SLOPE[i]) and ok
	return ok

const CampaignSolution = preload("res://tests/campaign_solution.gd")

static func solve_repair(scene) -> void:
	scene.player_position = scene.REPAIR_POINT + Vector2(-20, 0)
	scene.interaction_revision = -1
	scene.interact()
	var game: BridgeRepairMinigame = scene.minigame
	for i in StormTask.NAILS:
		game.aim()
		game.press()
		game.strike = 0.0
