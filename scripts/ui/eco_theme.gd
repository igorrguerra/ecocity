class_name EcoTheme
extends RefCounted

const FONT_SOURCE = preload("res://assets/fonts/Outfit.ttf")
static var FONT: FontVariation = _make_font(450.0)
static var DISPLAY: FontVariation = _make_font(600.0)

## Rasterização nítida da Outfit (vale para todo texto do jogo, que usa FONT/DISPLAY):
## tons de cinza (sem LCD colorido), hinting leve (encaixa as hastes no pixel sem
## deformar), glifos em pixel inteiro (sem subpixel, que borra tamanhos pequenos),
## sem mipmaps/MSDF e oversampling automático do viewport (stretch canvas_items).
## Texto desenhado no mundo deve compensar o zoom da câmera (ver Exploration._marker).
const SHARP_ANTIALIASING := TextServer.FONT_ANTIALIASING_GRAY
const SHARP_HINTING := TextServer.HINTING_LIGHT
const SHARP_SUBPIXEL := TextServer.SUBPIXEL_POSITIONING_DISABLED

static func sharpen(font: FontFile) -> void:
	# Só grava o que mudou: cada atribuição limpa o cache de glifos.
	if font.antialiasing != SHARP_ANTIALIASING: font.antialiasing = SHARP_ANTIALIASING
	if font.hinting != SHARP_HINTING: font.hinting = SHARP_HINTING
	if font.subpixel_positioning != SHARP_SUBPIXEL: font.subpixel_positioning = SHARP_SUBPIXEL
	if font.generate_mipmaps: font.generate_mipmaps = false
	if font.multichannel_signed_distance_field: font.multichannel_signed_distance_field = false
	if font.oversampling != 0.0: font.oversampling = 0.0

static func is_sharp(font: Font) -> bool:
	var data: Font = font
	if data is FontVariation:
		data = (data as FontVariation).base_font
	if not data is FontFile:
		return false
	var file := data as FontFile
	return file.antialiasing == SHARP_ANTIALIASING and file.hinting == SHARP_HINTING and file.subpixel_positioning == SHARP_SUBPIXEL and not file.generate_mipmaps and not file.multichannel_signed_distance_field

static func _make_font(weight: float) -> FontVariation:
	sharpen(FONT_SOURCE)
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

# --- Janela de madeira reutilizável e controles de opção -----------------------
const LEAF := Color("6fa64f")
const LEAF_DARK := Color("3f6f34")
static var brass_pin: ImageTexture
static var brass_pin_hot: ImageTexture

## Janela modal: fundo escurecido, moldura de madeira, placa de título e animação
## de abertura (escala + fade, 0,15 s). Devolve {root, center, frame, column}.
static func wood_window(parent: Node, title: String, width: float = 640) -> Dictionary:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.09, 0.06, 0.03, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)
	var offset := MarginContainer.new()
	offset.add_theme_constant_override("margin_top", 24)
	offset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(offset)
	var frame := wood_panel(Vector2(width, 0))
	offset.add_child(frame)
	var board := plaque(title)
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	holder.add_child(board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)
	center.pivot_offset = Vector2(640, 360)
	center.scale = Vector2.ONE * 0.94
	root.modulate.a = 0.0
	var opening := root.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	opening.tween_property(center, "scale", Vector2.ONE, 0.15)
	opening.tween_property(root, "modulate:a", 1.0, 0.12)
	trap_focus(root)
	return {"root": root, "center": center, "frame": frame, "column": column}

## Prende o foco do teclado dentro de uma janela: se algo de fora receber foco
## (setas, clique, código), o foco volta para o último controle da janela.
static func trap_focus(root: Control) -> void:
	var viewport := root.get_viewport()
	if viewport == null:
		return
	root.set_meta("focus_trap", true)
	var guard := func(node: Control) -> void:
		if not is_instance_valid(root) or not root.get_meta("focus_trap", false):
			return
		if node != null and root.is_ancestor_of(node):
			root.set_meta("last_focus", node)
		else:
			_restore_focus.call_deferred(root)
	viewport.gui_focus_changed.connect(guard)
	root.tree_exiting.connect(func() -> void:
		if viewport.gui_focus_changed.is_connected(guard):
			viewport.gui_focus_changed.disconnect(guard))

## Solta a janela (ao fechar), para o foco poder voltar ao fundo.
static func release_focus_trap(root: Control) -> void:
	if is_instance_valid(root):
		root.set_meta("focus_trap", false)

static func _restore_focus(root: Control) -> void:
	if not is_instance_valid(root) or not root.get_meta("focus_trap", false) or not root.is_inside_tree():
		return
	var owner := root.get_viewport().gui_get_focus_owner()
	if owner != null and root.is_ancestor_of(owner):
		return
	var last: Variant = root.get_meta("last_focus", null)
	var controls := focusables(root)
	if last is Control and is_instance_valid(last) and controls.has(last):
		last.grab_focus()
	elif not controls.is_empty():
		controls[0].grab_focus()

## Controles visíveis e focáveis da janela, na ordem da árvore.
static func focusables(root: Control) -> Array:
	return root.find_children("*", "Control", true, false).filter(func(node: Control) -> bool:
		return node.focus_mode == Control.FOCUS_ALL and node.is_visible_in_tree() and not (node is BaseButton and node.disabled))

## Tab/Shift+Tab: circula só entre os controles da janela, voltando ao início no fim.
static func cycle_focus(root: Control, backward: bool = false) -> void:
	var controls := focusables(root)
	if controls.is_empty():
		return
	var index := controls.find(root.get_viewport().gui_get_focus_owner())
	if index < 0:
		index = controls.size() if backward else -1
	controls[posmod(index + (-1 if backward else 1), controls.size())].grab_focus()

## Fecha uma janela criada por wood_window: desliga a interação e some em 0,15 s.
static func close_window(root: Control) -> void:
	if not is_instance_valid(root):
		return
	release_focus_trap(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node in root.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
		if node is BaseButton:
			node.disabled = true
	var leaving := root.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	leaving.tween_property(root.get_child(1), "scale", Vector2.ONE * 0.95, 0.15)
	leaving.tween_property(root, "modulate:a", 0.0, 0.15)
	leaving.chain().tween_callback(root.queue_free)

## Cabeçalho de seção: título em versalete e um friso de madeira até a borda.
static func section_header(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var caption := label(text.to_upper(), 15, BROWN_MUTED)
	caption.add_theme_font_override("font", DISPLAY)
	row.add_child(caption)
	var rule := Control.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.custom_minimum_size.y = 6
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.draw.connect(func() -> void:
		rule.draw_rect(Rect2(0, 2, rule.size.x, 2), Color(WOOD, 0.55))
		rule.draw_rect(Rect2(0, 4, rule.size.x, 1), Color(PARCHMENT_PAGE, 0.9)))
	row.add_child(rule)
	return row

## Linha de opção: rótulo (e nota opcional) à esquerda, controle à direita.
static func option_row(caption: String, control: Control, note: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size.y = 40
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	text.add_child(label(caption, 19, BROWN_INK))
	if note != "":
		text.add_child(label(note, 14, BROWN_MUTED))
	row.add_child(text)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	return row

## Interruptor de madeira: trilho entalhado, pino de latão e estado escrito ao lado.
## O estado fica em get_meta("on"); use set_switch() para mudar sem emitir sinal.
static func wood_switch(on: bool) -> Button:
	var node := Button.new()
	node.custom_minimum_size = Vector2(176, 34)
	node.focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "disabled"]:
		node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	node.add_theme_stylebox_override("focus", _focus_ring(6))
	node.set_meta("on", on)
	node.mouse_entered.connect(node.queue_redraw)
	node.mouse_exited.connect(node.queue_redraw)
	node.draw.connect(func() -> void: _draw_switch(node))
	return node

static func set_switch(node: Button, on: bool) -> void:
	node.set_meta("on", on)
	node.queue_redraw()

static func switch_on(node: Button) -> bool:
	return bool(node.get_meta("on", false))

static func _draw_switch(node: Button) -> void:
	var on := switch_on(node)
	var track := Rect2(node.size.x - 66, floorf((node.size.y - 26) * 0.5), 64, 26)
	var hot := node.is_hovered()
	node.draw_rect(Rect2(track.position + Vector2(0, 2), track.size), Color(WOOD_OUTLINE, 0.35))
	node.draw_rect(track, WOOD_OUTLINE)
	node.draw_rect(track.grow(-2), LEAF if on else WOOD_SHADOW)
	node.draw_rect(Rect2(track.position + Vector2(2, 2), Vector2(track.size.x - 4, 2)), LEAF_DARK if on else Color("4a2e1b"))
	# Marcas de ligado (traço) e desligado (círculo vazado) gravadas no trilho.
	if on:
		node.draw_rect(Rect2(track.position + Vector2(14, 9), Vector2(3, 10)), PARCHMENT_PAGE)
	else:
		node.draw_rect(Rect2(track.end - Vector2(20, 18), Vector2(8, 10)), WOOD_LIGHT)
		node.draw_rect(Rect2(track.end - Vector2(18, 16), Vector2(4, 6)), WOOD_SHADOW)
	var knob := Rect2(track.position + Vector2(36 if on else 2, 0), Vector2(26, 26))
	node.draw_rect(knob, WOOD_OUTLINE)
	node.draw_rect(knob.grow(-2), BRASS_LIGHT if hot else BRASS)
	node.draw_rect(Rect2(knob.position + Vector2(2, 2), Vector2(22, 3)), BRASS_LIGHT)
	node.draw_rect(Rect2(knob.position + Vector2(2, 20), Vector2(22, 4)), Color("9c7a34"))
	for x in [9, 13, 17]:
		node.draw_rect(Rect2(knob.position + Vector2(x, 9), Vector2(1, 8)), Color("8a6a2c"))
	var caption := "Ligado" if on else "Desligado"
	node.draw_string(DISPLAY, Vector2(0, floorf(node.size.y * 0.5) + 7), caption, HORIZONTAL_ALIGNMENT_RIGHT, node.size.x - 76, 18, LEAF_DARK if on else BROWN_MUTED)

static func _make_pin(hot: bool) -> ImageTexture:
	var image := Image.create_empty(18, 26, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(1, 0, 16, 24), WOOD_OUTLINE)
	image.fill_rect(Rect2i(3, 2, 12, 20), BRASS_LIGHT if hot else BRASS)
	image.fill_rect(Rect2i(3, 2, 12, 3), BRASS_LIGHT)
	image.fill_rect(Rect2i(3, 18, 12, 4), Color("9c7a34"))
	for x in [6, 9, 12]:
		image.fill_rect(Rect2i(x, 8, 1, 8), Color("8a6a2c"))
	image.fill_rect(Rect2i(3, 24, 14, 2), Color(WOOD_OUTLINE, 0.35))
	return ImageTexture.create_from_image(image)

## Slider de volume: trilho de madeira entalhado, preenchimento verde-folha e pino de latão.
static func wood_slider(value: float, step: float = 5) -> HSlider:
	if brass_pin == null:
		brass_pin = _make_pin(false)
		brass_pin_hot = _make_pin(true)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(220, 30)
	slider.focus_mode = Control.FOCUS_ALL
	var groove := _box(WOOD_SHADOW, WOOD_OUTLINE, 2, 2, 2)
	groove.content_margin_top = 5
	groove.content_margin_bottom = 5
	groove.content_margin_left = 0
	groove.content_margin_right = 0
	slider.add_theme_stylebox_override("slider", groove)
	var fill := _box(LEAF, WOOD_OUTLINE, 2, 2, 2)
	fill.border_color = LEAF_DARK
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	slider.add_theme_stylebox_override("grabber_area", fill)
	var fill_hot: StyleBoxFlat = fill.duplicate()
	fill_hot.bg_color = LEAF.lightened(0.12)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hot)
	slider.add_theme_icon_override("grabber", brass_pin)
	slider.add_theme_icon_override("grabber_highlight", brass_pin_hot)
	slider.add_theme_stylebox_override("focus", _focus_ring(5))
	return slider

# --- Retorno de escolha (erro/acerto) -------------------------------------------------
const ERROR_RED := Color("b8392b")
const ERROR_EDGE := Color("5a170f")
const ERROR_INK := Color("8a2116")
const SUCCESS_GREEN := Color("4d8a43")
const SUCCESS_EDGE := Color("1d4424")
const FEEDBACK_STATES := ["normal", "hover", "pressed", "disabled"]
const FEEDBACK_INKS := ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]

## Pinta o botão de vermelho com X (erro) ou de verde com visto (acerto) por `duration`
## segundos e depois devolve o visual original. Não mexe no foco nem desabilita o botão;
## chamadas repetidas apenas reiniciam o tempo.
static func flag_button(node: Button, ok: bool, duration := 1.0) -> void:
	if not node.has_meta("feedback_styles"):
		var styles := {}
		for state in FEEDBACK_STATES:
			styles[state] = node.get_theme_stylebox(state)
		var inks := {}
		for state in FEEDBACK_INKS:
			inks[state] = node.get_theme_color(state)
		node.set_meta("feedback_styles", styles)
		node.set_meta("feedback_inks", inks)
		node.draw.connect(_draw_feedback_mark.bind(node))
	var previous: Variant = node.get_meta("feedback_tween") if node.has_meta("feedback_tween") else null
	if previous is Tween and previous.is_valid():
		previous.kill()
	node.set_meta("feedback", "ok" if ok else "error")
	var styles: Dictionary = node.get_meta("feedback_styles")
	for state in FEEDBACK_STATES:
		var style := (styles[state] as StyleBox).duplicate() as StyleBox
		if style is StyleBoxFlat:
			var fill := SUCCESS_GREEN if ok else ERROR_RED
			style.bg_color = fill.lightened(0.12) if state == "hover" else fill.darkened(0.12) if state == "pressed" else fill
			style.border_color = SUCCESS_EDGE if ok else ERROR_EDGE
		node.add_theme_stylebox_override(state, style)
	for state in FEEDBACK_INKS:
		node.add_theme_color_override(state, PARCHMENT_PAGE)
	node.queue_redraw()
	var timer := node.create_tween()
	timer.tween_interval(duration)
	timer.tween_callback(clear_button_flag.bind(node))
	node.set_meta("feedback_tween", timer)

## Devolve o botão marcado por flag_button ao visual original.
static func clear_button_flag(node: Button) -> void:
	if not is_instance_valid(node) or not node.has_meta("feedback"):
		return
	var styles: Dictionary = node.get_meta("feedback_styles")
	for state in FEEDBACK_STATES:
		node.add_theme_stylebox_override(state, styles[state])
	var inks: Dictionary = node.get_meta("feedback_inks")
	for state in FEEDBACK_INKS:
		node.add_theme_color_override(state, inks[state])
	node.remove_meta("feedback")
	node.queue_redraw()

static func _draw_feedback_mark(node: Button) -> void:
	var kind: String = node.get_meta("feedback", "")
	if kind == "":
		return
	var c := Vector2(node.size.x - 26, floorf(node.size.y * 0.5))
	var lines: Array = [[c + Vector2(-6, -6), c + Vector2(6, 6)], [c + Vector2(6, -6), c + Vector2(-6, 6)]]
	if kind == "ok":
		lines = [[c + Vector2(-7, 0), c + Vector2(-2, 5)], [c + Vector2(-2, 5), c + Vector2(7, -6)]]
	for line in lines:
		node.draw_line(line[0], line[1], ERROR_EDGE if kind == "error" else SUCCESS_EDGE, 6)
	for line in lines:
		node.draw_line(line[0], line[1], PARCHMENT_PAGE, 3)

## Treme `node` na horizontal (oscilações amortecidas de `distance` px em `duration` s) e o
## devolve exatamente à posição de antes, mesmo se chamado de novo no meio do tremor.
static func shake(node: Control, distance := 8.0, duration := 0.35) -> Tween:
	var previous: Variant = node.get_meta("shake_tween") if node.has_meta("shake_tween") else null
	if previous is Tween and previous.is_valid():
		previous.kill()
	if not node.has_meta("shake_origin"):
		node.set_meta("shake_origin", node.position)
	var origin: Vector2 = node.get_meta("shake_origin")
	node.position = origin
	var steps := [1.0, -0.75, 0.5, -0.25, 0.0]
	var tween := node.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for k in steps:
		tween.tween_property(node, "position:x", origin.x + distance * k, duration / steps.size())
	tween.tween_callback(func() -> void:
		node.position = origin
		node.remove_meta("shake_origin")
		node.remove_meta("shake_tween"))
	node.set_meta("shake_tween", tween)
	return tween
