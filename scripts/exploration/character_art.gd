class_name CharacterArt
extends RefCounted
## Assets entregues pelo usuário. A spritesheet normalizada tem 3 colunas e 4 direções.
const PLAYER_SHEET = preload("res://assets/art/raw/jogador_spritesheet_96x192.png")
const LIA_SHEET = preload("res://assets/art/raw/lia_spritesheet_96x192.png")
static var contact_shadow: GradientTexture2D
static var unequipped_player: Texture2D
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

static func player_texture(has_backpack: bool) -> Texture2D:
	if has_backpack:
		return PLAYER_SHEET
	if unequipped_player == null:
		# Troca a área do equipamento pela camisa, sem alterar o asset original.
		var image: Image = PLAYER_SHEET.get_image().duplicate()
		for row in range(4):
			for column in range(3):
				for y in range(24, 37):
					for x in range(5, 27):
						var pixel := Vector2i(column * 32 + x, row * 48 + y)
						var color := image.get_pixelv(pixel)
						var equipment_area := (row == 3 and x >= 9 and x <= 22) or (row == 1 and x >= 19) or (row == 2 and x <= 12) or (row == 0 and x >= 10 and x <= 21 and y <= 30)
						if row == 3 and x >= 11 and x <= 21 and y >= 26 and y <= 35 and color.a > 0:
							image.set_pixelv(pixel, Color("466d86") if x > 12 and x < 20 else Color("293f53"))
							continue
						if equipment_area and color.a > 0 and color.r > color.g * 1.12 and color.g > color.b * 1.15:
							image.set_pixelv(pixel, Color("466d86") if color.r > 0.45 else Color("293f53"))
		unequipped_player = ImageTexture.create_from_image(image)
	return unequipped_player

static func draw_player(canvas: CanvasItem, foot: Vector2, direction: Vector2, step: int = -1, has_backpack: bool = false) -> void:
	draw_character(canvas, player_texture(has_backpack), foot, direction, step)

static func draw_character(canvas: CanvasItem, sheet: Texture2D, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	draw_shadow(canvas, foot)
	draw_pose(canvas, sheet, foot, direction, step)

static func draw_pose(canvas: CanvasItem, sheet: Texture2D, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	canvas.draw_texture_rect_region(sheet, Rect2(foot - FOOT, Vector2(CELL)), frame_region(direction, step))

static func draw_shadow(canvas: CanvasItem, foot: Vector2) -> void:
	if contact_shadow == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0.08, 0.16, 0.12, 0.37))
		gradient.set_color(1, Color(0.08, 0.16, 0.12, 0.0))
		gradient.add_point(0.48, Color(0.08, 0.16, 0.12, 0.23))
		contact_shadow = GradientTexture2D.new()
		contact_shadow.width = 32
		contact_shadow.height = 16
		contact_shadow.gradient = gradient
		contact_shadow.fill = GradientTexture2D.FILL_RADIAL
		contact_shadow.fill_from = Vector2(0.5, 0.5)
		contact_shadow.fill_to = Vector2(1, 0.5)
	canvas.draw_texture_rect(contact_shadow, Rect2(foot + Vector2(-13, -4), Vector2(26, 10)), false)

static func draw_backpack(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_rect(Rect2(center + Vector2(-5, -10), Vector2(10, 5)), Color("493b30"), false, 2)
	canvas.draw_rect(Rect2(center + Vector2(-9, -6), Vector2(18, 21)), Color("3b3530"))
	canvas.draw_rect(Rect2(center + Vector2(-7, -5), Vector2(14, 18)), Color("a47746"))
	canvas.draw_rect(Rect2(center + Vector2(-5, -4), Vector2(10, 7)), Color("c49a62"))
	canvas.draw_rect(Rect2(center + Vector2(-5, 6), Vector2(10, 5)), Color("795338"))
	canvas.draw_rect(Rect2(center + Vector2(-1, 0), Vector2(2, 4)), Color("e1cc8d"))
