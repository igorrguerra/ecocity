class_name HudIcons
extends RefCounted
## Ícones 18x18 do HUD em blocos de 2 px (grade 9x9), desenhados por código.
## Usados no painel de missão, nos botões e na seta de objetivo.

const SIZE := 18.0
const COLORS := {
	"O": Color("2f1d12"), "W": Color("8a5a33"), "L": Color("cf9a5c"), "D": Color("5c3a21"),
	"B": Color("c9a24e"), "b": Color("f5dc8c"), "G": Color("3f7a4e"), "g": Color("8fc46a"),
	"A": Color("4f93b8"), "a": Color("a9dcef"), "R": Color("c4513b"), "r": Color("ec8a6c"),
	"P": Color("fbf2d9"), "K": Color("4b5257"), "k": Color("9aa3a6"), "S": Color("e8b48a"),
	"H": Color("6b3f22"), "Y": Color("f2c14e"), "y": Color("fff1b0"),
}
## [x, y, largura, altura, cor] em células de 2 px.
const ICONS := {
	"flag": [[1, 0, 1, 9, "O"], [2, 1, 5, 3, "R"], [2, 1, 5, 1, "r"], [6, 2, 2, 2, "R"], [0, 8, 3, 1, "O"]],
	"planks": [[0, 1, 9, 2, "W"], [0, 1, 9, 1, "L"], [0, 3, 9, 1, "O"], [0, 4, 9, 2, "W"], [0, 4, 9, 1, "L"], [0, 6, 9, 1, "O"], [0, 7, 9, 2, "W"], [0, 7, 9, 1, "L"], [2, 1, 1, 2, "D"], [6, 4, 1, 2, "D"], [3, 7, 1, 2, "D"]],
	"inspect": [[2, 0, 4, 1, "O"], [1, 1, 1, 4, "O"], [6, 1, 1, 4, "O"], [2, 5, 4, 1, "O"], [2, 1, 4, 4, "a"], [2, 1, 2, 1, "P"], [6, 5, 1, 1, "O"], [7, 6, 2, 2, "W"], [7, 6, 1, 1, "L"]],
	"tools": [[1, 1, 6, 2, "K"], [1, 1, 6, 1, "k"], [0, 2, 1, 1, "K"], [3, 3, 2, 6, "W"], [3, 3, 1, 6, "L"], [3, 8, 2, 1, "D"]],
	"plan": [[0, 0, 9, 9, "O"], [1, 1, 7, 7, "P"], [2, 6, 2, 1, "G"], [3, 3, 1, 4, "G"], [3, 3, 3, 1, "G"], [6, 2, 1, 2, "R"], [1, 4, 1, 2, "A"]],
	"nursery": [[1, 3, 7, 6, "W"], [1, 3, 7, 1, "L"], [0, 2, 9, 1, "O"], [4, 5, 1, 2, "B"], [2, 0, 2, 2, "g"], [5, 0, 2, 2, "g"], [4, 1, 1, 1, "G"]],
	"garden": [[0, 6, 9, 3, "W"], [0, 6, 9, 1, "L"], [2, 8, 1, 1, "D"], [6, 7, 1, 1, "D"], [4, 2, 1, 4, "G"], [2, 2, 2, 2, "g"], [5, 1, 2, 2, "g"], [2, 3, 1, 1, "G"]],
	"lia": [[2, 0, 5, 1, "O"], [1, 1, 7, 2, "H"], [2, 2, 5, 3, "S"], [1, 2, 1, 3, "H"], [7, 2, 1, 3, "H"], [3, 3, 1, 1, "O"], [5, 3, 1, 1, "O"], [1, 5, 7, 4, "G"], [1, 5, 7, 1, "g"], [4, 6, 1, 3, "B"]],
	"sample": [[2, 0, 5, 1, "K"], [3, 1, 3, 7, "P"], [3, 4, 3, 4, "A"], [3, 4, 3, 1, "a"], [2, 1, 1, 7, "O"], [6, 1, 1, 7, "O"], [3, 8, 3, 1, "O"]],
	"strips": [[1, 0, 2, 8, "P"], [1, 5, 2, 3, "R"], [4, 1, 2, 8, "P"], [4, 6, 2, 3, "G"], [7, 0, 1, 8, "P"], [7, 5, 1, 3, "Y"], [0, 0, 1, 8, "O"], [3, 1, 1, 8, "O"], [6, 0, 1, 9, "O"]],
	"valve": [[1, 1, 7, 1, "R"], [1, 7, 7, 1, "R"], [1, 1, 1, 7, "R"], [7, 1, 1, 7, "R"], [4, 0, 1, 9, "R"], [0, 4, 9, 1, "R"], [3, 3, 3, 3, "K"], [4, 4, 1, 1, "k"]],
	"barrier": [[0, 3, 9, 3, "Y"], [0, 3, 9, 1, "y"], [2, 3, 1, 3, "O"], [6, 3, 1, 3, "O"], [0, 6, 9, 1, "A"], [0, 7, 9, 2, "a"], [2, 8, 3, 1, "A"]],
	"debris": [[2, 2, 5, 7, "G"], [2, 2, 5, 1, "g"], [3, 1, 3, 1, "G"], [3, 0, 1, 1, "O"], [5, 0, 1, 1, "O"], [3, 5, 3, 1, "D"], [7, 6, 2, 2, "k"], [0, 7, 2, 2, "K"]],
	"hose": [[1, 1, 7, 1, "G"], [1, 7, 6, 1, "G"], [1, 1, 1, 7, "G"], [7, 1, 1, 5, "G"], [3, 3, 3, 1, "g"], [3, 5, 3, 1, "g"], [3, 3, 1, 3, "g"], [7, 6, 2, 1, "G"], [8, 7, 1, 2, "k"]],
	"can": [[2, 3, 5, 5, "A"], [2, 3, 5, 1, "a"], [7, 4, 1, 1, "A"], [8, 3, 1, 1, "A"], [0, 4, 2, 1, "K"], [0, 4, 1, 3, "K"], [3, 2, 3, 1, "K"], [2, 8, 5, 1, "O"]],
	"water": [[4, 0, 1, 1, "A"], [3, 1, 3, 2, "A"], [2, 3, 5, 4, "A"], [3, 7, 3, 1, "A"], [3, 3, 1, 2, "a"], [4, 2, 1, 1, "a"]],
	"backpack": [[2, 2, 5, 7, "W"], [2, 2, 5, 1, "L"], [3, 0, 3, 1, "O"], [3, 1, 1, 1, "O"], [5, 1, 1, 1, "O"], [3, 5, 3, 3, "D"], [4, 5, 1, 1, "B"]],
	"hint": [[3, 0, 3, 1, "Y"], [2, 1, 5, 4, "Y"], [3, 1, 1, 2, "y"], [3, 5, 3, 1, "Y"], [3, 6, 3, 1, "k"], [3, 7, 3, 1, "K"], [4, 8, 1, 1, "K"]],
	"menu": [[1, 1, 7, 2, "P"], [1, 4, 7, 2, "P"], [1, 7, 7, 2, "P"]],
}

static func has_icon(id: String) -> bool:
	return ICONS.has(id)

## Desenha o ícone com o canto superior esquerdo em origin; scale multiplica o bloco de 2 px.
static func draw(canvas: CanvasItem, id: String, origin: Vector2, scale: float = 1.0) -> void:
	var cells: Array = ICONS.get(id, ICONS.flag)
	var unit := 2.0 * scale
	origin = origin.round()
	for cell in cells:
		canvas.draw_rect(Rect2(origin + Vector2(cell[0], cell[1]) * unit, Vector2(cell[2], cell[3]) * unit), COLORS[cell[4]])

## Control de tamanho fixo que mostra um ícone (troque com set_meta("icon", ...) + queue_redraw()).
static func view(id: String, scale: float = 1.0) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2.ONE * SIZE * scale
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.set_meta("icon", id)
	node.draw.connect(func() -> void: draw(node, str(node.get_meta("icon")), Vector2.ZERO, scale))
	return node
