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
