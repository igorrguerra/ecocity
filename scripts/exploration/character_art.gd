class_name CharacterArt
extends RefCounted
## Assets entregues pelo usuário. A spritesheet normalizada tem 3 colunas e 4 direções.
const PLAYER_SHEET = preload("res://assets/art/raw/jogador_spritesheet_96x192.png")
const LIA_SHEET = preload("res://assets/art/raw/lia_spritesheet_96x192.png")
const CELL := Vector2i(32, 48)
const FOOT := Vector2(16, 47)
const PORTRAITS := {
	"lia": {
		"happy": preload("res://assets/art/raw/lia_feliz.png"),
		"worried": preload("res://assets/art/raw/lia_preocupada.png"),
		"thinking": preload("res://assets/art/raw/lia_pensativa.png"),
	},
	"carlos": {
		"happy": preload("res://assets/art/raw/carlos_feliz.png"),
		"worried": preload("res://assets/art/raw/carlos_preocupado.png"),
		"thinking": preload("res://assets/art/raw/carlos_pensativo.png"),
	},
}
const NAMES := {"lia": "Lia · engenheira ambiental", "carlos": "Carlos · prefeito de VerdeVale"}

static func portrait(character: String, expression: String) -> Texture2D:
	var portraits: Dictionary = PORTRAITS.get(character, PORTRAITS.lia)
	return portraits.get(expression, portraits.happy)

static func page(text: String, character: String = "lia", expression: String = "happy") -> Dictionary:
	return {"text": text, "character": character, "expression": expression}

static func frame_region(direction: Vector2, step: int = -1) -> Rect2:
	var row := 0
	if direction.x < 0:
		row = 1
	elif direction.x > 0:
		row = 2
	elif direction.y < 0:
		row = 3
	var column: int = 1 if step < 0 else [1, 0, 1, 2][posmod(step, 4)]
	return Rect2(column * CELL.x, row * CELL.y, CELL.x, CELL.y)

static func draw_lia(canvas: CanvasItem, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	draw_character(canvas, LIA_SHEET, foot, direction, step)

static func draw_player(canvas: CanvasItem, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	draw_character(canvas, PLAYER_SHEET, foot, direction, step)

static func draw_character(canvas: CanvasItem, sheet: Texture2D, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	canvas.draw_rect(Rect2(foot + Vector2(-11, 0), Vector2(24, 6)), Color(0.11, 0.25, 0.18, 0.2))
	canvas.draw_texture_rect_region(sheet, Rect2(foot - FOOT, Vector2(CELL)), frame_region(direction, step))
