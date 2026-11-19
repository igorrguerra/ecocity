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

## Controles compartilhados pela pausa e pelo menu; setas ajustam o slider em 5%.
static func music_controls(manager: Node) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var caption := label("Volume da música", 21, BROWN_INK)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	var percent := label("%d%%" % roundi(manager.music_volume * 100), 21, BROWN_INK)
	percent.custom_minimum_size.x = 54
	row.add_child(percent)
	var slider := HSlider.new()
	slider.name = "MusicVolume"
	slider.max_value = 100
	slider.step = 5
	slider.value = manager.music_volume * 100
	slider.custom_minimum_size = Vector2(280, 30)
	slider.focus_mode = Control.FOCUS_ALL
	slider.add_theme_stylebox_override("slider", panel(BROWN_MUTED, 4))
	slider.add_theme_stylebox_override("grabber_area", panel(GREEN, 4))
	slider.add_theme_stylebox_override("grabber_area_highlight", panel(GREEN.lightened(0.2), 4))
	slider.value_changed.connect(func(value: float) -> void:
		manager.set_music_volume(value / 100.0)
		percent.text = "%d%%" % roundi(value))
	column.add_child(slider)
	var toggle := wood_button("Música: ligada" if manager.music_enabled else "Música: desligada", Callable())
	toggle.name = "MusicEnabled"
	toggle.pressed.connect(func() -> void:
		manager.set_music_enabled(not manager.music_enabled)
		toggle.text = "Música: ligada" if manager.music_enabled else "Música: desligada")
	column.add_child(toggle)
	return column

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

# --- Moldura de madeira e pergaminho (menu de pausa e modais) -----------------
# Tudo desenhado por código em blocos inteiros para manter o ar de pixel-art.
const WOOD_OUTLINE := Color("2f1d12")
const WOOD_SHADOW := Color("5c3a21")
const WOOD := Color("8a5a33")
const WOOD_GRAIN := Color("74492a")
const WOOD_LIGHT := Color("a8743f")
const WOOD_HIGHLIGHT := Color("cf9a5c")
const PARCHMENT := Color("f4e7c4")
const PARCHMENT_DEEP := Color("e8d3a2")
const PARCHMENT_PAGE := Color("fbf2d9")
const BROWN_INK := Color("4a2e1b")
const BROWN_MUTED := Color("86684a")
const BRASS := Color("c9a24e")
const BRASS_LIGHT := Color("f5dc8c")
const FOCUS_GOLD := Color("f2c14e")
const WOOD_THICKNESS := 16

## Painel com moldura de madeira e interior de pergaminho; o conteúdo vai dentro.
static func wood_panel(min_size := Vector2.ZERO) -> PanelContainer:
	var node := PanelContainer.new()
	var style := StyleBoxEmpty.new()
	style.content_margin_left = WOOD_THICKNESS + 24
	style.content_margin_right = WOOD_THICKNESS + 24
	style.content_margin_top = WOOD_THICKNESS + 34
	style.content_margin_bottom = WOOD_THICKNESS + 20
	node.add_theme_stylebox_override("panel", style)
	node.custom_minimum_size = min_size
	node.draw.connect(func() -> void: draw_wood_frame(node, node.size))
	return node

static func draw_wood_frame(canvas: CanvasItem, size: Vector2, thickness: int = WOOD_THICKNESS) -> void:
	var w := floorf(size.x)
	var h := floorf(size.y)
	var t := float(thickness)
	canvas.draw_rect(Rect2(6, 8, w, h), Color(0.06, 0.03, 0.01, 0.38))
	canvas.draw_rect(Rect2(0, 0, w, h), WOOD_OUTLINE)
	canvas.draw_rect(Rect2(2, 2, w - 4, h - 4), WOOD)
	canvas.draw_rect(Rect2(2, 2, w - 4, 2), WOOD_HIGHLIGHT)
	canvas.draw_rect(Rect2(2, 2, 2, h - 4), WOOD_LIGHT)
	canvas.draw_rect(Rect2(2, h - 5, w - 4, 3), WOOD_SHADOW)
	canvas.draw_rect(Rect2(w - 5, 2, 3, h - 4), WOOD_SHADOW)
	# Veios: segmentos determinísticos ao longo das quatro tábuas.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2417
	for i in int(w / 22.0):
		var length := rng.randi_range(10, 34)
		var x := rng.randi_range(8, int(w) - length - 8)
		var row := rng.randi_range(6, int(t) - 4)
		canvas.draw_rect(Rect2(x, row, length, 1), WOOD_GRAIN)
		canvas.draw_rect(Rect2(x + 3, row - 1, length / 2, 1), WOOD_LIGHT)
		x = rng.randi_range(8, int(w) - length - 8)
		canvas.draw_rect(Rect2(x, h - t + rng.randi_range(2, int(t) - 7), length, 1), WOOD_GRAIN)
	for i in int(h / 26.0):
		var length := rng.randi_range(10, 30)
		var y := rng.randi_range(int(t) + 4, int(h - t) - length - 4)
		canvas.draw_rect(Rect2(rng.randi_range(5, int(t) - 5), y, 1, length), WOOD_GRAIN)
		y = rng.randi_range(int(t) + 4, int(h - t) - length - 4)
		canvas.draw_rect(Rect2(w - t + rng.randi_range(2, int(t) - 7), y, 1, length), WOOD_GRAIN)
	# Encaixe da madeira no papel: sombra, contorno e pergaminho com textura leve.
	var paper := Rect2(t, t, w - t * 2, h - t * 2)
	canvas.draw_rect(paper.grow(3), WOOD_SHADOW)
	canvas.draw_rect(paper.grow(2), WOOD_OUTLINE)
	canvas.draw_rect(paper, PARCHMENT)
	canvas.draw_rect(Rect2(paper.position, Vector2(paper.size.x, 3)), PARCHMENT_DEEP)
	canvas.draw_rect(Rect2(paper.position, Vector2(3, paper.size.y)), PARCHMENT_DEEP)
	for i in int(paper.size.x * paper.size.y / 1500.0):
		var speck := Vector2(rng.randi_range(int(paper.position.x) + 4, int(paper.end.x) - 6), rng.randi_range(int(paper.position.y) + 4, int(paper.end.y) - 6))
		canvas.draw_rect(Rect2(speck, Vector2(2, 2) if i % 3 else Vector2(3, 1)), Color(PARCHMENT_DEEP, 0.55))
	for point in [Vector2(t * 0.5 + 1, t * 0.5 + 1), Vector2(w - t * 0.5 - 1, t * 0.5 + 1), Vector2(t * 0.5 + 1, h - t * 0.5 - 1), Vector2(w - t * 0.5 - 1, h - t * 0.5 - 1)]:
		draw_rivet(canvas, point.floor())
	if w > 600:
		draw_rivet(canvas, Vector2(floorf(w * 0.5), floorf(h - t * 0.5 - 1)))

static func draw_rivet(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_rect(Rect2(center - Vector2(4, 4), Vector2(8, 8)), WOOD_OUTLINE)
	canvas.draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)), BRASS)
	canvas.draw_rect(Rect2(center - Vector2(3, 3), Vector2(3, 2)), BRASS_LIGHT)
	canvas.draw_rect(Rect2(center + Vector2(1, 1), Vector2(2, 2)), WOOD_SHADOW)

## Placa de madeira com o título, para sobrepor ao topo da moldura.
static func plaque(text: String, font_size: int = 26) -> PanelContainer:
	var node := PanelContainer.new()
	var style := StyleBoxEmpty.new()
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 7
	style.content_margin_bottom = 11
	node.add_theme_stylebox_override("panel", style)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(func() -> void: draw_board(node, node.size))
	var title := label(text, font_size, PARCHMENT_PAGE)
	title.add_theme_font_override("font", DISPLAY)
	title.add_theme_color_override("font_shadow_color", Color(WOOD_OUTLINE, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_child(title)
	return node

static func draw_board(canvas: CanvasItem, size: Vector2) -> void:
	var w := floorf(size.x)
	var h := floorf(size.y)
	canvas.draw_rect(Rect2(3, 5, w, h), Color(0.06, 0.03, 0.01, 0.35))
	canvas.draw_rect(Rect2(0, 0, w, h), WOOD_OUTLINE)
	canvas.draw_rect(Rect2(2, 2, w - 4, h - 4), WOOD_LIGHT)
	canvas.draw_rect(Rect2(2, 2, w - 4, 2), WOOD_HIGHLIGHT)
	canvas.draw_rect(Rect2(2, h - 6, w - 4, 4), WOOD_SHADOW)
	canvas.draw_rect(Rect2(14, floorf(h * 0.36), floorf(w * 0.3), 1), WOOD)
	canvas.draw_rect(Rect2(floorf(w * 0.55), floorf(h * 0.68), floorf(w * 0.32), 1), WOOD)
	draw_rivet(canvas, Vector2(13, floorf(h * 0.5)))
	draw_rivet(canvas, Vector2(w - 14, floorf(h * 0.5)))

static func _box(bg: Color, border: Color, top: int = 2, bottom: int = 4, radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.border_width_top = top
	style.border_width_bottom = bottom
	style.set_corner_radius_all(radius)
	style.anti_aliasing = false
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 4 + top
	style.content_margin_bottom = 2 + bottom
	return style

static func _focus_ring(radius: int = 5) -> StyleBoxFlat:
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = FOCUS_GOLD
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(radius)
	focus.set_expand_margin_all(4)
	return focus

## Botão de madeira (primário) ou pergaminho, com foco dourado visível no teclado.
static func wood_button(text: String, action: Callable, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_override("font", DISPLAY)
	node.add_theme_font_size_override("font_size", 18)
	node.custom_minimum_size.y = 42
	var base := WOOD if primary else PARCHMENT_DEEP
	var edge := WOOD_OUTLINE if primary else WOOD
	node.add_theme_stylebox_override("normal", _box(base, edge))
	node.add_theme_stylebox_override("hover", _box(WOOD_LIGHT if primary else Color("f7e9c2"), edge))
	node.add_theme_stylebox_override("pressed", _box(WOOD_SHADOW if primary else Color("d6bb82"), edge, 4, 2))
	node.add_theme_stylebox_override("disabled", _box(Color(base, 0.5), Color(edge, 0.5)))
	node.add_theme_stylebox_override("focus", _focus_ring())
	var ink := PARCHMENT_PAGE if primary else BROWN_INK
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		node.add_theme_color_override(state, ink)
	node.add_theme_color_override("font_disabled_color", Color(ink, 0.5))
	if action.is_valid():
		node.pressed.connect(action)
	return node

## Aba do menu: madeira quando inativa, papel quando ativa; ícone desenhado por código.
static func tab_button(text: String, icon: String) -> Button:
	var node := Button.new()
	node.text = text
	node.toggle_mode = true
	node.add_theme_font_override("font", DISPLAY)
	node.add_theme_font_size_override("font_size", 18)
	node.custom_minimum_size = Vector2(156, 44)
	node.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var inactive := _box(WOOD_LIGHT, WOOD_OUTLINE, 2, 0, 0)
	inactive.corner_radius_top_left = 6
	inactive.corner_radius_top_right = 6
	inactive.content_margin_left = 46
	var hover: StyleBoxFlat = inactive.duplicate()
	hover.bg_color = WOOD_HIGHLIGHT
	var active: StyleBoxFlat = inactive.duplicate()
	active.bg_color = PARCHMENT_PAGE
	active.border_color = WOOD
	active.expand_margin_bottom = 2
	node.add_theme_stylebox_override("normal", inactive)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", active)
	node.add_theme_stylebox_override("hover_pressed", active)
	var focus := _focus_ring(8)
	focus.set_expand_margin_all(3)
	node.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		node.add_theme_color_override(state, PARCHMENT_PAGE)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		node.add_theme_color_override(state, BROWN_INK)
	node.draw.connect(func() -> void:
		draw_icon(node, icon, Vector2(16, floorf(node.size.y * 0.5) - 10), BROWN_INK if node.button_pressed else PARCHMENT_PAGE))
	return node

## Ícones 20x20 em blocos de 2 px: "jogo" (broto), "controles" (controle), "opcoes" (engrenagem).
static func draw_icon(canvas: CanvasItem, icon: String, origin: Vector2, color: Color) -> void:
	var cells: Array = []
	match icon:
		"jogo":
			cells = [[4, 5, 1, 4], [5, 2, 3, 1], [4, 3, 2, 2], [6, 1, 3, 1], [8, 2, 1, 1], [1, 3, 2, 1], [2, 4, 2, 2], [2, 9, 6, 1], [3, 8, 4, 1]]
		"controles":
			cells = [[1, 3, 8, 1], [0, 4, 10, 3], [0, 7, 3, 2], [7, 7, 3, 2]]
		"opcoes":
			cells = [[3, 2, 4, 6], [2, 3, 6, 4], [4, 0, 2, 2], [4, 8, 2, 2], [0, 4, 2, 2], [8, 4, 2, 2], [1, 1, 2, 2], [7, 1, 2, 2], [1, 7, 2, 2], [7, 7, 2, 2]]
	for cell in cells:
		canvas.draw_rect(Rect2(origin + Vector2(cell[0], cell[1]) * 2, Vector2(cell[2], cell[3]) * 2), color)
	var hole := WOOD_LIGHT if color == BROWN_INK else WOOD_SHADOW
	if icon == "controles":
		canvas.draw_rect(Rect2(origin + Vector2(4, 9), Vector2(2, 6)), hole)
		canvas.draw_rect(Rect2(origin + Vector2(2, 11), Vector2(6, 2)), hole)
		canvas.draw_rect(Rect2(origin + Vector2(13, 9), Vector2(3, 3)), hole)
	elif icon == "opcoes":
		canvas.draw_rect(Rect2(origin + Vector2(8, 8), Vector2(4, 4)), hole)

## Tampa de tecla. "up", "down", "left" e "right" desenham setas.
static func keycap(key: String, font_size: int = 16) -> PanelContainer:
	var node := PanelContainer.new()
	var style := _box(Color("fdf7e6"), WOOD, 2, 4, 4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 1
	style.content_margin_bottom = 3
	node.add_theme_stylebox_override("panel", style)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.custom_minimum_size = Vector2(32, 32)
	if key in ["up", "down", "left", "right"]:
		var arrow := Control.new()
		arrow.custom_minimum_size = Vector2(14, 14)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.draw.connect(func() -> void:
			var c := (arrow.size * 0.5).floor()
			var points := {
				"up": [c + Vector2(0, -5), c + Vector2(6, 4), c + Vector2(-6, 4)],
				"down": [c + Vector2(0, 5), c + Vector2(-6, -4), c + Vector2(6, -4)],
				"left": [c + Vector2(-5, 0), c + Vector2(4, -6), c + Vector2(4, 6)],
				"right": [c + Vector2(5, 0), c + Vector2(-4, 6), c + Vector2(-4, -6)],
			}
			arrow.draw_colored_polygon(PackedVector2Array(points[key]), BROWN_INK))
		node.add_child(arrow)
	else:
		var text := label(key, font_size, BROWN_INK)
		text.add_theme_font_override("font", DISPLAY)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		node.add_child(text)
	return node

## Página interna de pergaminho mais claro, ligada às abas.
static func page() -> StyleBoxFlat:
	var style := _box(PARCHMENT_PAGE, WOOD, 2, 2, 4)
	style.corner_radius_top_left = 0
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 18
	return style

## Espaço de item (mochila) em papel.
static func paper_slot() -> StyleBoxFlat:
	var style := _box(Color("faf0d2"), Color("b08a5a"), 2, 3, 4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style
