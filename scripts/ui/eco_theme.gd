class_name EcoTheme
extends RefCounted

const INK := Color("234434")
const PAPER := Color("f5f5e9")
const GREEN := Color("315c43")
const MUTED := Color("687963")

static func panel(color: Color = PAPER, radius: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

static func label(text: String, size: int = 18, color: Color = INK) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node

static func button(text: String, action: Callable, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size.y = 42
	node.add_theme_font_size_override("font_size", 17)
	node.add_theme_stylebox_override("normal", panel(GREEN if primary else Color("e6ebda"), 9))
	node.add_theme_stylebox_override("hover", panel(Color("56734b"), 9))
	node.add_theme_stylebox_override("pressed", panel(Color("193b2c"), 9))
	for state in ["normal", "hover", "pressed"]:
		var style := node.get_theme_stylebox(state)
		style.content_margin_top = 8
		style.content_margin_bottom = 8
	node.add_theme_color_override("font_color", Color.WHITE if primary else INK)
	node.add_theme_color_override("font_hover_color", Color.WHITE)
	node.add_theme_color_override("font_pressed_color", Color.WHITE)
	node.pressed.connect(action)
	return node

static func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
