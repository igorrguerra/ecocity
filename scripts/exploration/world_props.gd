class_name WorldProps
extends RefCounted
## Objetos em desenho vetorial, com a mesma escala e paleta dos sprites.
static func draw_cistern(canvas: CanvasItem, foot: Vector2, repaired: bool) -> void:
	canvas.draw_set_transform(foot)
	canvas.draw_style_box(EcoTheme.panel(Color("b7b297"), 8), Rect2(-46, -5, 92, 15))
	canvas.draw_rect(Rect2(-35, -65, 70, 67), Color("496d7c"))
	canvas.draw_rect(Rect2(-29, -60, 12, 57), Color("7296a0"))
	canvas.draw_rect(Rect2(23, -60, 8, 58), Color("375462"))
	for y in [-58, -36, -10]:
		canvas.draw_line(Vector2(-35, y), Vector2(35, y), Color("a3bcc0"), 3)
	canvas.draw_style_box(EcoTheme.panel(Color("9fb9bc"), 10), Rect2(-37, -72, 74, 17))
	canvas.draw_rect(Rect2(-16, -77, 32, 5), Color("365564"))
	canvas.draw_rect(Rect2(-5, -36, 10, 29), Color("294850"))
	canvas.draw_rect(Rect2(-2, -30 if repaired else -15, 4, 21 if repaired else 6), Color("80cbd1"))
	canvas.draw_line(Vector2(31, -16), Vector2(48, -16), Color("c0b784"), 6)
	canvas.draw_line(Vector2(48, -16), Vector2(48, -5), Color("c0b784"), 6)
	canvas.draw_circle(Vector2(43, -23), 7, Color("659477") if repaired else Color("b46c4f"), false, 3)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_planks(canvas: CanvasItem, point: Vector2, fade: float = 1.0) -> void:
	for i in range(4):
		var offset := Vector2(-20 + (i % 2) * 5, -4 - i * 5)
		canvas.draw_rect(Rect2(point + offset, Vector2(40, 5)), Color(0.57, 0.39, 0.24, fade))
		canvas.draw_rect(Rect2(point + offset + Vector2(2, 0), Vector2(35, 2)), Color(0.82, 0.65, 0.40, fade))
		canvas.draw_rect(Rect2(point + offset + Vector2(6, 2), Vector2(2, 2)), Color(0.36, 0.33, 0.28, fade))

static func draw_tool(canvas: CanvasItem, kind: String) -> void:
	var edge := Color("263d42")
	var steel := Color("bdcfce")
	var wood := Color("bb8957")
	match kind:
		"dig":
			canvas.draw_line(Vector2(-2, -7), Vector2(8, 14), edge, 5)
			canvas.draw_line(Vector2(-2, -7), Vector2(8, 14), wood, 3)
			var blade := PackedVector2Array([Vector2(3, 10), Vector2(11, 8), Vector2(17, 18), Vector2(14, 22), Vector2(9, 21)])
			canvas.draw_colored_polygon(blade, edge)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(6, 12), Vector2(10, 10), Vector2(15, 18), Vector2(13, 20), Vector2(10, 19)]), steel)
		"plant":
			canvas.draw_line(Vector2(4, 7), Vector2(3, -6), Color("3c693b"), 2)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(4, -3), Vector2(0, -9), Vector2(-6, -10), Vector2(-4, -4), Vector2(0, -1)]), Color("9fb969"))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(4, 0), Vector2(7, -6), Vector2(13, -8), Vector2(11, -2), Vector2(6, 2)]), Color("7b9f53"))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-1, 5), Vector2(10, 5), Vector2(8, 11), Vector2(1, 11)]), Color("80583f"))
			canvas.draw_line(Vector2(0, 6), Vector2(9, 6), Color("b1835a"), 2)
		"repair":
			canvas.draw_line(Vector2(-3, 5), Vector2(12, -8), edge, 6)
			canvas.draw_line(Vector2(-3, 5), Vector2(12, -8), wood, 3)
			canvas.draw_rect(Rect2(7, -13, 13, 9), edge)
			canvas.draw_rect(Rect2(8, -12, 10, 5), steel)
		"water":
			canvas.draw_arc(Vector2(1, 0), 6, 1.4, 4.8, 10, edge, 3, true)
			canvas.draw_line(Vector2(11, 6), Vector2(21, 0), edge, 6)
			canvas.draw_line(Vector2(11, 6), Vector2(21, 0), steel, 3)
			canvas.draw_style_box(EcoTheme.panel(edge, 3), Rect2(1, -4, 15, 15))
			canvas.draw_style_box(EcoTheme.panel(Color("76a7ac"), 2), Rect2(3, -2, 11, 11))
			canvas.draw_rect(Rect2(5, -1, 3, 7), Color("a5caca"))
		"barrier":
			canvas.draw_style_box(EcoTheme.panel(edge, 4), Rect2(-12, -4, 28, 8))
			canvas.draw_style_box(EcoTheme.panel(Color("d7ad61"), 3), Rect2(-10, -3, 24, 5))
			for x in [-4, 6]:
				canvas.draw_rect(Rect2(x, -3, 2, 5), Color("997142"))
		"inspect":
			canvas.draw_rect(Rect2(-2, -3, 14, 17), edge)
			canvas.draw_rect(Rect2(0, -1, 10, 13), Color("ead8ad"))
			for y in [3, 6, 9]:
				canvas.draw_rect(Rect2(2, y, 6, 1), Color("788879"))

static func draw_hose(canvas: CanvasItem, point: Vector2, fade := 1.0) -> void:
	canvas.draw_arc(point + Vector2(0, -5), 9, 0, TAU, 18, Color("365952") * Color(1, 1, 1, fade), 4, true)
	canvas.draw_arc(point + Vector2(0, -5), 6, 1.2, 6.8, 16, Color("87ada0") * Color(1, 1, 1, fade), 2, true)
	canvas.draw_rect(Rect2(point + Vector2(7, -1), Vector2(5, 4)), Color("c3aa76") * Color(1, 1, 1, fade))

static func draw_debris(canvas: CanvasItem) -> void:
	canvas.draw_style_box(EcoTheme.panel(Color("827559"), 8), Rect2(-25, -8, 51, 17))
	for i in range(3):
		var offset := Vector2(i * 9 - 21, -13 + (i % 2) * 5)
		canvas.draw_rect(Rect2(offset, Vector2(11, 9)), Color("656d60"))
		canvas.draw_rect(Rect2(offset + Vector2(1, 1), Vector2(8, 3)), Color("a4ae9c"))
	draw_hose(canvas, Vector2(11, 1))
