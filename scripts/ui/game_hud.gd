class_name GameHud
extends Control
## HUD da exploração na linguagem de madeira e pergaminho da pausa e do diálogo:
## painel de missão (placa da região, cartão do objetivo e progresso com ícones),
## botões de madeira com tampa de tecla, dicas de controle que somem sozinhas,
## balão de interação e toasts. A exploração continua dona do estado; este nó só
## mostra e consulta o anfitrião (host) para saber se há diálogo, modal ou cena.

const MARGIN := 16.0
const CARD_WIDTH := 344.0
const HINT_FADE_AFTER_MOVE := 3.5
const HINT_IDLE_RETURN := 14.0
const HINTS := [[["W", "A", "S", "D"], "andar"], [["E"], "interagir"], [["M"], "mapa"], [["J"], "diário"], [["Shift"], "correr"]]

var host: Node
## Labels compartilhados com a exploração (os testes e os capítulos usam estes nomes).
var objective_label: Label
var inventory_label: Label
var context_label: Label
var toast_label: Label
var backpack_button: Button
var hint_button: Button
var pause_button: Button

var mission: Control
var region_plaque: PanelContainer
var region_label: Label
var card: PanelContainer
var card_glow: Panel
var objective_margin: MarginContainer
var flag_icon: Control
var progress_row: HBoxContainer
var progress_keys: Array = []
var buttons: HBoxContainer
var hints: HBoxContainer
var interaction: PanelContainer
var toast: PanelContainer
var interaction_allowed := true
var hints_alpha := 1.0
var idle_time := 0.0
var since_move := 0.0
var has_moved := false
var last_toast := ""
var toast_center := 640.0
var last_interaction := ""
var objective_tween: Tween
var health_badge: HealthBadge

func build(owner_node: Node, region: String, actions: Dictionary) -> void:
	host = owner_node
	name = "GameHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_mission(region)
	_build_buttons(actions)
	if actions.has("health"):
		health_badge = HealthBadge.new()
		add_child(health_badge)
		health_badge.setup(owner_node, actions.health)
	_build_hints()
	_build_interaction()
	_build_toast()

# --- Painel de missão ------------------------------------------------------------------
func _build_mission(region: String) -> void:
	mission = Control.new()
	mission.name = "Mission"
	mission.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission.position = Vector2(MARGIN, MARGIN - 2)
	add_child(mission)
	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.position = Vector2(0, 22)
	card.custom_minimum_size.x = CARD_WIDTH
	card.add_theme_stylebox_override("panel", card_style())
	mission.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	column.add_child(header)
	flag_icon = HudIcons.view("flag")
	flag_icon.pivot_offset = Vector2(9, 9)
	header.add_child(flag_icon)
	var caption := EcoTheme.label("OBJETIVO", 13, EcoTheme.BROWN_MUTED)
	caption.add_theme_font_override("font", EcoTheme.DISPLAY)
	header.add_child(caption)
	objective_margin = MarginContainer.new()
	objective_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(objective_margin)
	objective_label = EcoTheme.label("", 17, EcoTheme.BROWN_INK)
	objective_label.name = "Objective"
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size.x = CARD_WIDTH - 28
	objective_label.add_theme_constant_override("line_spacing", -1)
	objective_margin.add_child(objective_label)
	var rule := ColorRect.new()
	rule.color = Color(EcoTheme.BROWN_MUTED, 0.35)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	progress_row = HBoxContainer.new()
	progress_row.name = "Progress"
	progress_row.add_theme_constant_override("separation", 14)
	progress_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(progress_row)
	# Texto do inventário mantido para compatibilidade (o progresso visível são os ícones).
	inventory_label = EcoTheme.label("", 15, EcoTheme.BROWN_INK)
	inventory_label.visible = false
	inventory_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission.add_child(inventory_label)
	card_glow = Panel.new()
	card_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_glow.add_theme_stylebox_override("panel", EcoTheme.outline(EcoTheme.BRASS_LIGHT, 4, 3))
	card_glow.modulate.a = 0.0
	mission.add_child(card_glow)
	region_plaque = EcoTheme.plaque(region, 18)
	region_plaque.name = "Region"
	region_plaque.position = Vector2(10, 0)
	var plaque_style := StyleBoxEmpty.new()
	plaque_style.content_margin_left = 28
	plaque_style.content_margin_right = 28
	plaque_style.content_margin_top = 4
	plaque_style.content_margin_bottom = 8
	region_plaque.add_theme_stylebox_override("panel", plaque_style)
	region_label = region_plaque.get_child(0)
	mission.add_child(region_plaque)

static func card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(EcoTheme.PARCHMENT, 0.96)
	style.border_color = EcoTheme.WOOD_OUTLINE
	style.set_border_width_all(2)
	style.border_width_bottom = 4
	style.set_corner_radius_all(3)
	style.anti_aliasing = false
	style.shadow_color = Color(0.06, 0.03, 0.01, 0.32)
	style.shadow_size = 1
	style.shadow_offset = Vector2(3, 4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 18
	style.content_margin_bottom = 9
	return style

func set_region(text: String) -> void:
	region_label.text = text
	region_plaque.reset_size()

## Troca o objetivo. O texto novo entra deslizando, o antigo some subindo e o cartão brilha.
func set_objective(text: String) -> void:
	var previous := objective_label.text
	if previous == text:
		return
	objective_label.text = text
	card.reset_size()
	if previous == "" or not is_inside_tree():
		return
	if objective_tween != null and objective_tween.is_valid():
		objective_tween.kill()
	var ghost := EcoTheme.label(previous, 17, EcoTheme.BROWN_INK)
	ghost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_theme_constant_override("line_spacing", -1)
	ghost.position = objective_label.global_position - mission.global_position
	ghost.size = Vector2(objective_label.size.x, 0)
	mission.add_child(ghost)
	var leave := ghost.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	leave.tween_property(ghost, "modulate:a", 0.0, 0.18)
	leave.tween_property(ghost, "position:y", ghost.position.y - 10, 0.18)
	leave.chain().tween_callback(ghost.queue_free)
	objective_label.modulate.a = 0.0
	_set_slide(16.0)
	objective_tween = create_tween()
	objective_tween.tween_interval(0.1)
	objective_tween.set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	objective_tween.tween_property(objective_label, "modulate:a", 1.0, 0.26)
	objective_tween.tween_method(_set_slide, 16.0, 0.0, 0.26)
	_pulse_card()

func _set_slide(value: float) -> void:
	objective_margin.add_theme_constant_override("margin_left", int(value))

func _pulse_card() -> void:
	card_glow.position = card.position - Vector2(3, 3)
	card_glow.size = card.get_combined_minimum_size() + Vector2(6, 6)
	card_glow.modulate.a = 1.0
	var glow := card_glow.create_tween()
	glow.tween_property(card_glow, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_delay(0.12)
	flag_icon.scale = Vector2.ONE * 1.5
	flag_icon.create_tween().tween_property(flag_icon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	card.modulate = Color(1.18, 1.14, 1.0)
	card.create_tween().tween_property(card, "modulate", Color.WHITE, 0.45)

## items: [[ícone, texto], ...]. Valores que mudam piscam de leve.
func set_progress(items: Array) -> void:
	var keys := items.map(func(item: Array) -> String: return str(item[0]))
	if keys != progress_keys:
		progress_keys = keys
		for child in progress_row.get_children():
			progress_row.remove_child(child)
			child.queue_free()
		for item in items:
			var chip := HBoxContainer.new()
			chip.add_theme_constant_override("separation", 5)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_child(HudIcons.view(str(item[0])))
			var value := EcoTheme.label(str(item[1]), 16, EcoTheme.BROWN_INK)
			value.add_theme_font_override("font", EcoTheme.DISPLAY)
			chip.add_child(value)
			progress_row.add_child(chip)
	else:
		for i in items.size():
			var value: Label = progress_row.get_child(i).get_child(1)
			if value.text != str(items[i][1]):
				value.text = str(items[i][1])
				value.modulate = Color(1.0, 0.75, 0.35)
				value.create_tween().tween_property(value, "modulate", Color.WHITE, 0.5)
	progress_row.visible = not items.is_empty()
	card.reset_size()

func progress_texts() -> Array:
	var texts: Array = []
	for chip in progress_row.get_children():
		if chip.is_queued_for_deletion(): continue
		texts.append((chip.get_child(1) as Label).text)
	return texts

# --- Botões de madeira -----------------------------------------------------------------
func _build_buttons(actions: Dictionary) -> void:
	buttons = HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 8)
	add_child(buttons)
	hint_button = hud_button("Dicas", "H", "hint", actions.get("hint", Callable()))
	backpack_button = hud_button("Mochila", "I", "backpack", actions.get("inventory", Callable()))
	pause_button = hud_button("Menu", "Esc", "menu", actions.get("pause", Callable()))
	for button in [hint_button, backpack_button, pause_button]:
		buttons.add_child(button)

static func button_style(bg: Color, top: int = 2, bottom: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = EcoTheme.WOOD_OUTLINE
	style.set_border_width_all(2)
	style.border_width_top = top
	style.border_width_bottom = bottom
	style.set_corner_radius_all(4)
	style.anti_aliasing = false
	style.shadow_color = Color(0.06, 0.03, 0.01, 0.3)
	style.shadow_size = 1
	style.shadow_offset = Vector2(2, 3)
	return style

## Botão de madeira com ícone, texto e tampa de tecla; afunda ao pressionar.
static func hud_button(text: String, key: String, icon: String, action: Callable) -> Button:
	var node := Button.new()
	node.name = text
	node.focus_mode = Control.FOCUS_NONE
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_stylebox_override("normal", button_style(EcoTheme.WOOD))
	node.add_theme_stylebox_override("hover", button_style(EcoTheme.WOOD_LIGHT))
	node.add_theme_stylebox_override("pressed", button_style(EcoTheme.WOOD_SHADOW, 4, 2))
	node.add_theme_stylebox_override("hover_pressed", button_style(EcoTheme.WOOD_SHADOW, 4, 2))
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(10, 5)
	node.add_child(row)
	var shine := HudIcons.view(icon)
	row.add_child(shine)
	var caption := EcoTheme.label(text, 16, EcoTheme.PARCHMENT_PAGE)
	caption.add_theme_font_override("font", EcoTheme.DISPLAY)
	caption.add_theme_color_override("font_shadow_color", Color(EcoTheme.WOOD_OUTLINE, 0.85))
	caption.add_theme_constant_override("shadow_offset_x", 0)
	caption.add_theme_constant_override("shadow_offset_y", 2)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(caption)
	row.add_child(small_keycap(key))
	# A largura do texto só é conhecida dentro da árvore: acompanha o tamanho mínimo da linha.
	var fit := func() -> void:
		row.size = row.get_combined_minimum_size()
		node.custom_minimum_size = Vector2(row.size.x + 20, 40)
	row.minimum_size_changed.connect(fit)
	node.ready.connect(fit)
	fit.call()
	node.button_down.connect(func() -> void: row.position.y = 6)
	node.button_up.connect(func() -> void: row.position.y = 5)
	node.mouse_entered.connect(func() -> void: shine.modulate = Color(1.15, 1.15, 1.05))
	node.mouse_exited.connect(func() -> void: shine.modulate = Color.WHITE)
	if action.is_valid():
		node.pressed.connect(action)
	return node

## Tampa de tecla compacta (reaproveita EcoTheme.keycap com tamanho menor).
static func small_keycap(key: String, font_size: int = 12) -> PanelContainer:
	var cap := EcoTheme.keycap(key, font_size)
	cap.custom_minimum_size = Vector2(22, 24)
	var style: StyleBoxFlat = cap.get_theme_stylebox("panel").duplicate()
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 0
	style.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", style)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return cap

# --- Rodapé: dicas de controle e balão de interação -----------------------------------
func _build_hints() -> void:
	hints = HBoxContainer.new()
	hints.name = "Hints"
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_theme_constant_override("separation", 4)
	add_child(hints)
	for entry in HINTS:
		if hints.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 10
			hints.add_child(gap)
		for key in entry[0]:
			hints.add_child(small_keycap(key))
		var caption := EcoTheme.label(entry[1], 14, EcoTheme.PARCHMENT_PAGE)
		caption.add_theme_color_override("font_outline_color", Color(EcoTheme.WOOD_OUTLINE, 0.85))
		caption.add_theme_constant_override("outline_size", 4)
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hints.add_child(caption)

func _build_interaction() -> void:
	interaction = PanelContainer.new()
	interaction.name = "Interaction"
	interaction.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction.add_theme_stylebox_override("panel", balloon_style())
	add_child(interaction)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction.add_child(row)
	row.add_child(small_keycap("E", 13))
	context_label = EcoTheme.label("", 17, EcoTheme.BROWN_INK)
	context_label.add_theme_font_override("font", EcoTheme.DISPLAY)
	context_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	context_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(context_label)
	interaction.visible = false
	interaction.draw.connect(func() -> void:
		# Ponta do balão apontando para baixo, para a cabeça do jogador.
		var c := floorf(interaction.size.x * 0.5)
		var b := interaction.size.y
		interaction.draw_colored_polygon(PackedVector2Array([Vector2(c - 9, b - 2), Vector2(c + 9, b - 2), Vector2(c, b + 8)]), EcoTheme.WOOD_OUTLINE)
		interaction.draw_colored_polygon(PackedVector2Array([Vector2(c - 6, b - 5), Vector2(c + 6, b - 5), Vector2(c, b + 3)]), EcoTheme.PARCHMENT_PAGE))

static func balloon_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(EcoTheme.PARCHMENT_PAGE, 0.97)
	style.border_color = EcoTheme.WOOD_OUTLINE
	style.set_border_width_all(2)
	style.border_width_bottom = 4
	style.set_corner_radius_all(6)
	style.anti_aliasing = false
	style.shadow_color = Color(0.06, 0.03, 0.01, 0.3)
	style.shadow_size = 1
	style.shadow_offset = Vector2(2, 3)
	style.content_margin_left = 8
	style.content_margin_right = 14
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

func _build_toast() -> void:
	toast = PanelContainer.new()
	toast.name = "Toast"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := balloon_style()
	style.border_color = EcoTheme.WOOD
	style.bg_color = Color(EcoTheme.PARCHMENT, 0.97)
	style.border_width_top = 4
	style.content_margin_left = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	toast.add_theme_stylebox_override("panel", style)
	add_child(toast)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(row)
	row.add_child(HudIcons.view("hint"))
	toast_label = EcoTheme.label("", 16, EcoTheme.BROWN_INK)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.visible = false
	row.add_child(toast_label)
	toast.visible = false

## Liberado pela exploração quando não há diálogo, modal, entrega ou ação em andamento.
func set_interaction(text: String) -> void:
	if text == context_label.text:
		return
	context_label.text = text
	if text != "" and is_inside_tree():
		interaction.reset_size()
		interaction.pivot_offset = interaction.get_combined_minimum_size() * 0.5
		interaction.scale = Vector2.ONE * 0.9
		interaction.create_tween().tween_property(interaction, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func note_movement(moving: bool, delta: float) -> void:
	if moving:
		has_moved = true
		idle_time = 0.0
		since_move = 0.0
	else:
		idle_time += delta
	since_move += delta

func region_rects() -> Array[Rect2]:
	## Áreas que a seta de objetivo não deve cobrir (em coordenadas da tela).
	var rects: Array[Rect2] = []
	if mission.visible:
		rects.append(Rect2(mission.position, card.position + card.size).grow(4))
	if buttons.visible:
		rects.append(Rect2(buttons.position, buttons.size).grow(4))
	if health_badge != null and health_badge.visible:
		rects.append(health_badge.rect().grow(4))
	if toast.visible:
		rects.append(Rect2(toast.position, toast.size).grow(4))
	return rects

func _process(delta: float) -> void:
	if host == null:
		return
	var view := get_viewport_rect().size
	var dialogue_open: bool = not host.dialogue.is_empty()
	var modal_open: bool = is_instance_valid(host.modal) or is_instance_valid(host.planner)
	var cinematic: bool = host.cutscene_active()
	# Painel e botões: somem com modais (a moldura cobre a tela, como antes).
	var chrome_alpha := 0.0 if modal_open else 1.0
	mission.modulate.a = move_toward(mission.modulate.a, chrome_alpha, delta * 8.0)
	buttons.modulate.a = mission.modulate.a
	mission.visible = mission.modulate.a > 0.01
	region_plaque.size = region_plaque.get_combined_minimum_size()
	buttons.visible = mission.visible
	buttons.size = buttons.get_combined_minimum_size()
	buttons.position = Vector2(view.x - MARGIN - buttons.size.x, MARGIN)
	if health_badge != null:
		health_badge.visible = buttons.visible
		health_badge.modulate.a = buttons.modulate.a
		health_badge.layout(view, Rect2(buttons.position, buttons.size))
	# Dicas de controle: aparecem no começo, somem depois de andar e voltam se ficar parado.
	var wanted := 0.0
	if not has_moved or since_move < HINT_FADE_AFTER_MOVE:
		wanted = 0.82
	elif idle_time > HINT_IDLE_RETURN:
		wanted = 0.55
	if dialogue_open or modal_open or cinematic or not interaction_allowed or context_label.text != "":
		wanted = 0.0
	hints_alpha = move_toward(hints_alpha, wanted, delta * (3.0 if wanted > hints_alpha else 1.6))
	hints.modulate.a = hints_alpha
	hints.visible = hints_alpha > 0.01
	hints.size = hints.get_combined_minimum_size()
	hints.position = Vector2(MARGIN, view.y - MARGIN - hints.size.y)
	# Balão de interação: tampa E + ação próxima.
	interaction.visible = interaction_allowed and context_label.text != ""
	if interaction.visible:
		interaction.size = interaction.get_combined_minimum_size()
		# Acima da cabeça do jogador (onde ficava o aviso "E"), sem cobrir placas do chão.
		var canvas := get_viewport().get_canvas_transform()
		var head: Vector2 = canvas * ((host.player_position as Vector2) + Vector2(0, -56))
		var at := Vector2(floorf(head.x - interaction.size.x * 0.5), floorf(head.y - 10 - interaction.size.y))
		interaction.position = Vector2(clampf(at.x, MARGIN, view.x - MARGIN - interaction.size.x), clampf(at.y, MARGIN, view.y - MARGIN - interaction.size.y))
	# Toast no topo, entre o painel de missão e os botões.
	var showing := toast_label.visible and toast_label.text != ""
	if showing and toast_label.text != last_toast:
		last_toast = toast_label.text
		var left := mission.position.x + CARD_WIDTH + 14
		var right := buttons.position.x - 14
		var room := maxf(220.0, right - left - 60)
		var width := EcoTheme.FONT.get_string_size(toast_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 2
		toast_label.custom_minimum_size.x = minf(width, room)
		toast_center = floorf(left + (right - left) * 0.5)
		toast.position.y = MARGIN - 8
		toast.modulate.a = 0.0
		var enter := toast.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		enter.tween_property(toast, "modulate:a", 1.0, 0.2)
		enter.tween_property(toast, "position:y", MARGIN, 0.2)
	elif not showing:
		last_toast = ""
	toast.visible = showing
	if showing:
		# Rótulos com quebra só sabem a altura depois de ter largura: reajusta a cada quadro.
		toast.size = toast.get_combined_minimum_size()
		toast.position.x = floorf(toast_center - toast.size.x * 0.5)
	var arrow = host.get("objective_arrow")
	if arrow != null and is_instance_valid(arrow):
		arrow.exclusions = region_rects()
