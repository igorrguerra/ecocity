class_name EcoTheme
extends RefCounted

const FONT_SOURCE = preload("res://assets/fonts/Outfit.ttf")
static var FONT: FontVariation = _make_font(450.0)
static var DISPLAY: FontVariation = _make_font(600.0)

static func _make_font(weight: float) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = FONT_SOURCE
	variation.variation_opentype = {2003265652: weight} # OpenType wght; Godot usa o identificador numérico.
	return variation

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
	node.add_theme_font_override("font", DISPLAY if size >= 28 else FONT)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node

static func frame(color: Color = PAPER) -> StyleBoxFlat:
	var style := panel(color, 2)
	style.border_color = Color("9cae9b")
	style.set_border_width_all(2)
	style.shadow_color = Color(0.06, 0.12, 0.16, 0.55)
	style.shadow_size = 0
	style.shadow_offset = Vector2(0, 5)
	return style

static func button(text: String, action: Callable, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_override("font", DISPLAY)
	node.custom_minimum_size.y = 40
	node.add_theme_font_size_override("font_size", 17)
	node.add_theme_stylebox_override("normal", frame(Color("dfb862") if primary else Color("354f60")))
	node.add_theme_stylebox_override("hover", frame(Color("f2d58a") if primary else Color("4b7180")))
	node.add_theme_stylebox_override("pressed", frame(Color("b99750") if primary else Color("243c4c")))
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		node.add_theme_color_override(state, Color("263c43") if primary else Color("f4f1d8"))
	var focus := panel(Color.TRANSPARENT, 2)
	focus.border_color = Color("fff0bb")
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(4)
	node.add_theme_stylebox_override("focus", focus)
	node.pressed.connect(action)
	return node

## Papel do card de diálogo: cantos arredondados, borda quente e sombra projetada.
static func dialogue_card() -> StyleBoxFlat:
	var style := panel(Color(0.965, 0.937, 0.862, 0.985), 18)
	style.border_color = Color("b9a77a")
	style.set_border_width_all(3)
	style.shadow_color = Color(0.04, 0.09, 0.07, 0.38)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0, 7)
	style.anti_aliasing_size = 1.2
	return style

## Contorno fino sem preenchimento, usado como segunda borda interna.
static func outline(color: Color, radius: int, width: int = 1) -> StyleBoxFlat:
	var style := panel(Color.TRANSPARENT, radius)
	style.border_color = color
	style.set_border_width_all(width)
	style.draw_center = false
	return style

## Plaquinha de nome na cor do personagem, sobreposta à borda do card.
static func name_tag(accent: Color) -> StyleBoxFlat:
	var style := panel(accent, 11)
	style.border_color = accent.lightened(0.35)
	style.set_border_width_all(2)
	style.content_margin_left = 16
	style.content_margin_right = 18
	style.content_margin_top = 4
	style.content_margin_bottom = 6
	style.shadow_color = Color(0.04, 0.09, 0.07, 0.3)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)
	return style

## Quadro do retrato: fundo na cor suave do personagem.
static func portrait_frame(tint: Color, accent: Color) -> StyleBoxFlat:
	var style := panel(tint, 14)
	style.border_color = accent.lerp(tint, 0.45)
	style.set_border_width_all(2)
	return style

static func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
