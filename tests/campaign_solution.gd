extends RefCounted
## Solução de custo mínimo (28 trechos) da rede da fase 2, verificada por solver exato.
const IRRIGATION := IrrigationPlanner.SUGGESTED_NETWORK
## Armadilha: a rota mais barata (22) liga tudo, mas sem pressão nos canteiros distantes.
const CHEAPEST_WEAK := [Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 5), Vector2i(6, 1), Vector2i(6, 4), Vector2i(6, 5), Vector2i(7, 0), Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4)]
## Busca binária: meio do córrego, depois acima. Duas tiras cercam o cano.
const SAMPLES := [3, 1]

## Resolve pela API o minijogo de coleta aberto em `scene.sampler`: frasco na meia
## água, tira mergulhada, reação até a leitura e fechar. Devolve a leitura (ou -1).
static func solve_sample_minigame(scene) -> int:
	var game: SampleMinigame = scene.sampler
	if game == null or not is_instance_valid(game):
		return -1
	game.depth = 0.5
	game.press()
	game.press()
	game.advance(SampleMinigame.REACT_TIME + 0.1)
	var value := game.value
	game.press()
	return value

## Coleta completa de uma estaca: aproximar, E, gesto e minijogo.
static func collect_sample(scene, index: int) -> int:
	scene.player_position = scene._sample_point(index)
	scene.interact()
	scene.field_action.advance(3)
	return solve_sample_minigame(scene)

## Resolve pela API, passo a passo como o jogador, o minijogo de plantio aberto em
## `scene.planting`: escolhe `species` (se pedir), cava, solta a muda sobre a cova,
## aperta a terra, rega até a faixa verde e conclui. Devolve false se algo travou.
static func solve_planting(scene, species := "") -> bool:
	var game: PlantingMinigame = scene.planting
	if game == null or not is_instance_valid(game):
		return false
	game.advance(0.05)
	for i in 40:
		if game.done:
			return true
		match game.step:
			PlantingMinigame.Step.CHOOSE:
				game._pick(species)
			PlantingMinigame.Step.DIG, PlantingMinigame.Step.EMPTY, PlantingMinigame.Step.DONE:
				game.press()
				game.release()
			PlantingMinigame.Step.PLANT:
				if game.drop < 0.0:
					game.swing_clock = 0.0
					game.seed_x = 0.0
				game.press()
				game.release()
			PlantingMinigame.Step.WATER:
				game.press()
				while game.moisture < (PlantingMinigame.WET_MIN + PlantingMinigame.WET_MAX) * 0.5:
					game.advance(0.05)
				game.release()
		game.advance(PlantingMinigame.BEAT + PlantingMinigame.DROP_TIME)
	return game.done

## Plantio completo do canteiro do tutorial (Missão 1): aproximar, E e o minijogo.
static func plant_tutorial(scene) -> bool:
	scene.player_position = Vector2(1352, 708)
	scene.interact()
	return solve_planting(scene)
