class_name PartyDance
extends RefCounted
## Dança da festa de VerdeVale (fim do Cap. 3), feita com os quadros de caminhada:
## passinhos no lugar, um pulinho a cada batida, balanço para os lados, corpo virando
## de um lado para o outro e, de vez em quando, um giro completo. Cada pessoa tem o
## seu tempo (PHASE) e a sua energia (ENERGY): a Dona Cida e o Seu Bento dançam mais
## devagar e com pulos menores.
const BEAT := 0.5  # segundos por batida (~120 bpm)
const PHASE := {"player": 0.0, "lia": 0.5, "tiago": 1.25, "cida": 2.0, "bento": 3.5, "carlos": 4.75}
const ENERGY := {"player": 1.0, "lia": 1.0, "tiago": 1.2, "cida": 0.5, "bento": 0.6, "carlos": 0.8}
## Vira o corpo de um lado para o outro (de frente para a câmera) a cada batida.
const SWAY_FACINGS := [Vector2(0, 1), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1)]
## Giro completo nas 8 direções.
const SPIN := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1)]

## Pose de quem dança no instante `clock`: direção, quadro de caminhada e deslocamento
## do corpo (o pé/sombra fica no chão).
static func pose(who: String, clock: float) -> Dictionary:
	var energy: float = ENERGY.get(who, 1.0)
	var t := clock / (BEAT / sqrt(energy)) + float(PHASE.get(who, 0.0))
	var beat := int(floor(t))
	var within := t - beat
	var facing: Vector2 = SWAY_FACINGS[posmod(beat, SWAY_FACINGS.size())]
	# A cada 8 batidas, um giro (os mais animados giram; os mais velhos só balançam).
	if posmod(beat, 8) == 7 and energy >= 0.8:
		facing = SPIN[int(within * SPIN.size()) % SPIN.size()]
	var hop := -roundf(sin(within * PI) * 3.0 * energy)
	var sway := roundf(sin(t * PI * 0.5) * 2.0)
	return {"facing": facing, "step": int(t * 2.0) % 4, "offset": Vector2(sway, hop)}

## Desenha a pessoa dançando a partir da planilha de caminhada (8 direções).
static func draw(canvas: CanvasItem, sheet: Texture2D, who: String, clock: float) -> void:
	var p := pose(who, clock)
	CharacterArt.draw_shadow(canvas, Vector2.ZERO)
	CharacterArt.draw_pose(canvas, sheet, p.offset, p.facing, p.step)
