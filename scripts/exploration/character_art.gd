class_name CharacterArt
extends RefCounted
## Assets entregues pelo usuário. A spritesheet normalizada tem 3 colunas e 4 direções.
const PLAYER_SHEET = preload("res://assets/art/raw/jogador_spritesheet_96x192.png")
const LIA_SHEET = preload("res://assets/art/raw/lia_spritesheet_96x192.png")
## Planilhas geradas por tools/gen_character_frames.py a partir das originais
## (layout em docs/animacao-personagens.md). Caminhada: 5 colunas (parado, contato,
## passagem, contato oposto, passagem) × 8 linhas na ordem de DIRECTION_ROWS.
const PLAYER_WALK = preload("res://assets/art/player_walk8.png")
const PLAYER_WALK_BARE = preload("res://assets/art/player_walk8_sem_mochila.png")
const LIA_WALK = preload("res://assets/art/lia_walk8.png")
## Ações: 28 colunas (ACTION_COLUMNS) × 4 linhas (baixo, esquerda, direita, cima).
const PLAYER_ACTIONS = preload("res://assets/art/player_actions.png")
const PLAYER_ACTIONS_BARE = preload("res://assets/art/player_actions_sem_mochila.png")
const WALK_COLUMNS := 5
const DIRECTION_ROWS := [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]
const ACTION_COLUMNS := ["pickup_0", "pickup_1", "pickup_2", "pickup_3", "tool_0", "tool_1", "tool_2", "water_0", "water_1", "kneel_0", "kneel_1", "squat_0", "squat_1", "reel_0", "reel_1", "turn_0", "turn_1", "saw_0", "saw_1", "reach_0", "dig_foot", "bench_0", "bench_1", "bench_2", "bench_3", "knock_0", "knock_1", "point_0"]
## Ponto da mão (relativo ao pé) de cada quadro de ação, por linha da planilha.
const ACTION_HANDS := [
	[Vector2(0, -10), Vector2(0, -3), Vector2(0, -4), Vector2(0, -14), Vector2(6, -21), Vector2(0, -14), Vector2(0, -9), Vector2(0, -15), Vector2(2, -14), Vector2(0, -3), Vector2(0, -3), Vector2(0, -11), Vector2(-1, -9), Vector2(0, -9), Vector2(0, -9), Vector2(0, -16), Vector2(0, -16), Vector2(0, -12), Vector2(0, -16), Vector2(0, -4), Vector2(0, -19), Vector2(10, -38), Vector2(9, -32), Vector2(11, -36), Vector2(8, -29), Vector2(10, -25), Vector2(9, -28), Vector2(13, -24)],
	[Vector2(-5, -11), Vector2(-8, -4), Vector2(-7, -5), Vector2(-6, -16), Vector2(-6, -23), Vector2(-8, -18), Vector2(-8, -10), Vector2(-7, -18), Vector2(-8, -16), Vector2(-9, -5), Vector2(-10, -3), Vector2(-7, -13), Vector2(-8, -11), Vector2(-9, -14), Vector2(-7, -8), Vector2(-14, -20), Vector2(-14, -14), Vector2(-10, -16), Vector2(-5, -15), Vector2(-13, -7), Vector2(-6, -20), Vector2(-6, -23), Vector2(-8, -18), Vector2(-10, -18), Vector2(-6, -17), Vector2(-8, -20), Vector2(-10, -18), Vector2(-11, -22)],
	[Vector2(4, -11), Vector2(7, -4), Vector2(6, -5), Vector2(5, -16), Vector2(5, -23), Vector2(7, -18), Vector2(7, -10), Vector2(6, -18), Vector2(7, -16), Vector2(8, -5), Vector2(9, -3), Vector2(6, -13), Vector2(7, -11), Vector2(8, -14), Vector2(6, -8), Vector2(13, -20), Vector2(13, -14), Vector2(9, -16), Vector2(4, -15), Vector2(12, -7), Vector2(5, -20), Vector2(5, -23), Vector2(7, -18), Vector2(9, -18), Vector2(5, -17), Vector2(7, -20), Vector2(9, -18), Vector2(10, -22)],
	[Vector2(0, -10), Vector2(0, -3), Vector2(0, -4), Vector2(0, -14), Vector2(6, -21), Vector2(0, -14), Vector2(0, -9), Vector2(0, -15), Vector2(2, -14), Vector2(0, -3), Vector2(0, -3), Vector2(0, -11), Vector2(-1, -9), Vector2(0, -9), Vector2(0, -9), Vector2(0, -16), Vector2(0, -16), Vector2(0, -12), Vector2(0, -16), Vector2(0, -4), Vector2(0, -19), Vector2(10, -38), Vector2(9, -32), Vector2(11, -36), Vector2(8, -29), Vector2(10, -25), Vector2(9, -28), Vector2(13, -24)],
]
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
	# Moradores: retratos gerados no mesmo traço (assets/GENERATION.md).
	"bento": {
		"happy": preload("res://assets/art/portraits/bento_feliz.png"),
		"worried": preload("res://assets/art/portraits/bento_preocupado.png"),
	},
	"tiago": {"happy": preload("res://assets/art/portraits/tiago_feliz.png")},
	"cida": {"happy": preload("res://assets/art/portraits/cida_feliz.png")},
}
## Planilhas de caminhada dos moradores (tools/gen_npc_frames.py), mesmo layout da Lia.
const NPC_WALK := {
	"carlos": preload("res://assets/art/npc_carlos_walk8.png"),
	"bento": preload("res://assets/art/npc_bento_walk8.png"),
	"tiago": preload("res://assets/art/npc_tiago_walk8.png"),
	"cida": preload("res://assets/art/npc_cida_walk8.png"),
}
const NAMES := {"lia": "Lia · engenheira ambiental", "carlos": "Carlos · prefeito de VerdeVale"}
## Identidade visual de cada personagem no card de diálogo: nome curto, cargo,
## cor da plaquinha (accent), fundo do retrato (tint) e brilho central (glow).
const PROFILES := {
	"lia": {"name": "Lia", "role": "engenheira ambiental", "accent": Color("3c7449"), "tint": Color("cfe3c4"), "glow": Color("f3f8e4")},
	"carlos": {"name": "Carlos", "role": "prefeito de VerdeVale", "accent": Color("2e5674"), "tint": Color("cddbe8"), "glow": Color("f2f1e6")},
	"bento": {"name": "Seu Bento", "role": "pescador do córrego", "accent": Color("4a7a3e"), "tint": Color("dfe6c8"), "glow": Color("f6f3e2")},
	"tiago": {"name": "Tiago", "role": "catador de recicláveis", "accent": Color("b07d16"), "tint": Color("f2e2b0"), "glow": Color("fbf5e2")},
	"cida": {"name": "Dona Cida", "role": "horta comunitária", "accent": Color("6f5390"), "tint": Color("e3d9ee"), "glow": Color("f7f2f8")},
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

## Direção em 8 setores de 45°, com componentes -1, 0 ou 1 (Vector2(1, 1) = baixo-direita).
static func facing8(direction: Vector2) -> Vector2:
	if direction.length_squared() < 0.0001:
		return Vector2.DOWN
	var sector := posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	return [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)][sector]

## Como facing8, mas só troca de setor quando a direção sai do setor atual com folga
## (histerese): evita a Lia piscar entre dois setores ao seguir o jogador.
static func facing8_sticky(direction: Vector2, current: Vector2, margin_degrees: float = 12.0) -> Vector2:
	if current != Vector2.ZERO and direction.length_squared() > 0.0001 and absf(direction.angle_to(current)) <= PI / 8.0 + deg_to_rad(margin_degrees):
		return current
	return facing8(direction)

## Eixo dominante de uma direção (para o que só existe em 4 direções, como as ações).
static func cardinal(direction: Vector2) -> Vector2:
	if direction.length_squared() < 0.0001:
		return Vector2.DOWN
	if absf(direction.x) > absf(direction.y):
		return Vector2(signf(direction.x), 0)
	return Vector2(0, signf(direction.y))

static func direction_row(direction: Vector2) -> int:
	return DIRECTION_ROWS.find(facing8(direction))

## Quadro da planilha de caminhada: parado (step < 0) ou um dos 4 quadros do ciclo.
static func frame_region(direction: Vector2, step: int = -1) -> Rect2:
	var column := 0 if step < 0 else 1 + posmod(step, 4)
	return Rect2(column * CELL.x, direction_row(direction) * CELL.y, CELL.x, CELL.y)

static func action_row(direction: Vector2) -> int:
	return DIRECTION_ROWS.find(cardinal(direction))

static func action_region(direction: Vector2, frame: String) -> Rect2:
	return Rect2(maxi(ACTION_COLUMNS.find(frame), 0) * CELL.x, action_row(direction) * CELL.y, CELL.x, CELL.y)

static func action_hand(direction: Vector2, frame: String) -> Vector2:
	return ACTION_HANDS[action_row(direction)][maxi(ACTION_COLUMNS.find(frame), 0)]

static func action_texture(has_backpack: bool) -> Texture2D:
	return PLAYER_ACTIONS if has_backpack else PLAYER_ACTIONS_BARE

static func draw_action(canvas: CanvasItem, foot: Vector2, direction: Vector2, frame: String, has_backpack: bool) -> void:
	canvas.draw_texture_rect_region(action_texture(has_backpack), Rect2(foot - FOOT, Vector2(CELL)), action_region(direction, frame))

static func draw_npc(canvas: CanvasItem, id: String, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	draw_character(canvas, NPC_WALK.get(id, LIA_WALK), foot, direction, step)

static func draw_lia(canvas: CanvasItem, foot: Vector2, direction: Vector2, step: int = -1) -> void:
	draw_character(canvas, LIA_WALK, foot, direction, step)

## Planilha de caminhada em 8 direções; sem mochila usa a versão gerada sem ela.
static func player_texture(has_backpack: bool) -> Texture2D:
	return PLAYER_WALK if has_backpack else PLAYER_WALK_BARE

## Visual antigo de 4 direções sem mochila (mantido para comparação e testes).
static func legacy_player_texture(has_backpack: bool) -> Texture2D:
	if has_backpack:
		return PLAYER_SHEET
	if unequipped_player == null:
		var image: Image = PLAYER_SHEET.get_image().duplicate()
		for column in range(3):
			for row in range(4):
				_remove_pack_from_frame(image, Vector2i(column * CELL.x, row * CELL.y), row)
		unequipped_player = ImageTexture.create_from_image(image)
	return unequipped_player

# Camisa de trabalho nos quadros sem mochila. Cada caractere ocupa um pixel.
# Espaços preservam a gola, as mãos e as bordas do quadro original.
const FRONT_SHIRT := [
	"l   ll   m",
	"llmmmmmmms",
	"lmmmmmmmms",
	"lmmmmmmmms",
	"mmmmmmmmms",
	"mmmmmmmmms",
	"mmmmmmmmms",
	"mmmmmmmmss",
	"mmmmmmmsss",
	"ssssssssss",
]
const BACK_SHIRT := [
	" lllllllll  ",
	"lmmmmmmmmmms",
	"lmmmmmmmmmms",
	"lmmmmmmmmmms",
	"mmmmmmmmmmms",
	"mmmmmmmmmmms",
	"mmmmmmmmmmms",
	"mmmmmmmmmmms",
	"mmmmmmmmmmss",
	" mmmmmmmmss ",
	" ssssssssss ",
]
const WORK_SHIRT := {
	"l": Color("7b9aac"),
	"m": Color("537c94"),
	"s": Color("3a566d"),
}

static func _remove_pack_from_frame(image: Image, origin: Vector2i, row: int) -> void:
	if row == 0:
		_paint_shirt(image, origin + Vector2i(11, 24), FRONT_SHIRT)
		return
	if row == 3:
		_paint_shirt(image, origin + Vector2i(10, 24), BACK_SHIRT)
		# Remove a base da bolsa, preservando os pontos escuros do contorno da cintura.
		for x in range(10, 22):
			var point := origin + Vector2i(x, 35)
			var pixel := image.get_pixelv(point)
			if pixel.a > 0 and pixel.r > pixel.b:
				image.set_pixelv(point, WORK_SHIRT.s)
		return
	# Aparar o volume da bolsa atrás do ombro em cada perfil.
	for y in range(23, 36):
		var edge := 20 if y < 31 else 19 if y < 34 else 20
		for x in range(edge - 2, 28):
			var point := origin + Vector2i(x if row == 1 else 31 - x, y)
			if image.get_pixelv(point).a <= 0:
				continue
			if x > edge:
				image.set_pixelv(point, Color.TRANSPARENT)
			elif x == edge:
				image.set_pixelv(point, Color("172433"))
			else:
				image.set_pixelv(point, WORK_SHIRT.s if x == edge - 1 else WORK_SHIRT.m)

static func _paint_shirt(image: Image, origin: Vector2i, pattern: Array) -> void:
	for y in pattern.size():
		var line: String = pattern[y]
		for x in line.length():
			var ink: String = line[x]
			var point := origin + Vector2i(x, y)
			if WORK_SHIRT.has(ink) and image.get_pixelv(point).a > 0:
				image.set_pixelv(point, WORK_SHIRT[ink])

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
