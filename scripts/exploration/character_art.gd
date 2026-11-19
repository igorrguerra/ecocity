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
		"happy": preload("res://assets/art/portraits/lia_feliz_transparente.png"),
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
## Identidade visual de cada personagem no card de diálogo: nome curto, cargo,
## cor da plaquinha (accent), fundo do retrato (tint) e brilho central (glow).
const PROFILES := {
	"lia": {"name": "Lia", "role": "engenheira ambiental", "accent": Color("3c7449"), "tint": Color("cfe3c4"), "glow": Color("f3f8e4")},
	"carlos": {"name": "Carlos", "role": "prefeito de VerdeVale", "accent": Color("2e5674"), "tint": Color("cddbe8"), "glow": Color("f2f1e6")},
}

static func profile(character: String) -> Dictionary:
	return PROFILES.get(character, PROFILES.lia)

static func portrait(character: String, expression: String) -> Texture2D:
	var portraits: Dictionary = PORTRAITS.get(character, PORTRAITS.lia)
	return portraits.get(expression, portraits.happy)

static func portrait_view(minimum := Vector2.ZERO) -> TextureRect:
	var view := TextureRect.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size = minimum
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view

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
		var image: Image = PLAYER_SHEET.get_image().duplicate()
		for column in range(3):
			for row in range(4):
				_remove_pack_from_frame(image, Vector2i(column * CELL.x, row * CELL.y), row)
		unequipped_player = ImageTexture.create_from_image(image)
	return unequipped_player

static func _remove_pack_from_frame(image: Image, origin: Vector2i, row: int) -> void:
	var outline := Color("172433")
	var shadow := Color("36576d")
	var shirt := Color("557e95")
	var light := Color("7099a9")
	if row == 0:
		for y in range(23, 31):
			for x in [11, 12, 19, 20]:
				var point := origin + Vector2i(x, y)
				var pixel := image.get_pixelv(point)
				if pixel.a > 0 and pixel.r > pixel.b and pixel.r > pixel.g:
					image.set_pixelv(point, light if x < 16 else shadow)
	elif row == 3:
		for y in range(24, 36):
			var inset := 1 if y >= 33 else 0
			for x in range(10, 22):
				var point := origin + Vector2i(x, y)
				var pixel := image.get_pixelv(point)
				if pixel.a <= 0:
					continue
				var color := shirt
				if x <= 10 + inset or x >= 21 - inset or y >= 34:
					color = shadow
				elif y == 24 or x == 12:
					color = light
				image.set_pixelv(point, color)
	else:
		# Os dois perfis usam a mesma borda do tronco espelhada.
		var edge := [20, 20, 20, 20, 20, 20, 20, 20, 20, 19, 19]
		for y in range(23, 34):
			for x in range(edge[y - 23], 28):
				var point := origin + Vector2i(x if row == 1 else 31 - x, y)
				if image.get_pixelv(point).a > 0:
					image.set_pixelv(point, outline if x == edge[y - 23] else Color.TRANSPARENT)
			var inside := origin + Vector2i(edge[y - 23] - 1 if row == 1 else 32 - edge[y - 23], y)
			if image.get_pixelv(inside).a > 0:
				image.set_pixelv(inside, shadow)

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
