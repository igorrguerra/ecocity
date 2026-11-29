extends Control
## Tela de título: a vila ao vivo ao fundo, logo grande no centro e menu de madeira logo abaixo.
## Primeiro "Pressione Enter"; depois o menu com continuar, capítulos e opções.
enum Screen { TITLE, MENU }
const CHAPTERS := [
	{"title": "Um caminho sem cortes", "summary": "A passagem do rio caiu. Reconstrua com materiais reaproveitados sem derrubar a mata."},
	{"title": "Águas Turvas", "summary": "Peixes mortos no córrego. Descubra a fonte da poluição, contenha o vazamento e recupere a clareira."},
	{"title": "A Grande Chuva", "summary": "Um temporal ameaça VerdeVale. Proteja moradores, ecoponto, casas e encosta, e celebre o fim da jornada."},
]
const VIEW := Vector2(1280, 720)
const LOGO_TITLE_Y := 150.0
const LOGO_MENU_Y := 26.0
const MENU_WIDTH := 320.0
## Pan lento da câmera sobre a vila (em coordenadas do mundo, escala BACKDROP_SCALE).
const BACKDROP_SCALE := 1.35
const PAN_CENTER := Vector2(-560, -330)
var screen := Screen.TITLE
var time := 0.0
var backdrop: Node2D
var village: VillageWorld
var light: ColorRect
var petals: Node2D
var shade: Control
var logo: Control
var title_label: Label
var subtitle_label: Control
var press_label: Label
var menu_panel: PanelContainer
var items: VBoxContainer
var info_card: Label
var footer: Control
var play_button: Button
var continue_button: Button
var new_button: Button
var chapters_button: Button
var health_button: Button
var options_button: Button
var help_button: Button
var credits_button: Button
var quit_button: Button
var options_panel: OptionsPanel
var overlay: Control
var overlay_return: Button
var blip: AudioStreamPlayer
var last_focus: Control

func _ready() -> void:
	AudioManager.play_music("menu_evening_at_the_bar")
	_build_backdrop()
	_build_logo()
	_build_menu()
	_build_footer()
	_show_title()

# --- Cenário ----------------------------------------------------------------------------
# A vila real (sem placas nem HUD) é desenhada uma vez; só a câmera, a luz e as pétalas animam.
func _build_backdrop() -> void:
	backdrop = Node2D.new()
	backdrop.name = "Backdrop"
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(backdrop)
	village = ChapterPreview.build_world(0, true, false)
	village.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.add_child(village)
	backdrop.scale = Vector2.ONE * BACKDROP_SCALE
	backdrop.position = PAN_CENTER
	# Manhã dourada: um véu quente que respira devagar.
	light = ColorRect.new()
	light.name = "MorningLight"
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	light.color = Color(1.0, 0.78, 0.38, 0.1)
	add_child(light)
	petals = Node2D.new()
	petals.name = "Petals"
	petals.draw.connect(_draw_petals)
	add_child(petals)
	shade = Control.new()
	shade.name = "Shade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(_draw_shade)
	add_child(shade)

## Vinheta e escurecimento suave atrás do bloco central (desenhado uma vez).
func _draw_shade() -> void:
	for i in range(24):
		var alpha := (1.0 - i / 24.0) * 0.5
		shade.draw_rect(Rect2(Vector2.ONE * i * 7, VIEW - Vector2.ONE * i * 14), Color(0.03, 0.06, 0.05, alpha * 0.35), false, 7)
	# Faixa central: mais escura no meio, sumindo para as laterais.
	for i in range(20):
		var half := 150.0 + i * 22.0
		var alpha := 0.055 * (1.0 - i / 20.0) + 0.012
		shade.draw_rect(Rect2(VIEW.x * 0.5 - half, 0, half * 2, VIEW.y), Color(0.03, 0.06, 0.05, alpha))
	for i in range(10):
		var alpha := (1.0 - i / 10.0) * 0.4
		shade.draw_rect(Rect2(0, VIEW.y - (i + 1) * 9, VIEW.x, 9), Color(0.03, 0.06, 0.05, alpha * 0.6))

## Flores de ipê caindo: cinco pétalas em blocos que giram devagar.
func _draw_petals() -> void:
	for i in range(34):
		var seed := float(i) * 7.31
		var speed := 18.0 + fposmod(seed * 13.7, 22.0)
		var y := fposmod(seed * 97.0 + time * speed, VIEW.y + 60.0) - 30.0
		var x := fposmod(seed * 211.0 + sin(time * 0.5 + seed) * 46.0 - time * 14.0, VIEW.x + 40.0) - 20.0
		var size := 2.0 + fposmod(seed, 2.0)
		var color := Color("f2c84b") if i % 5 else Color("f7a8b8")
		petals.draw_set_transform(Vector2(x, y).floor(), sin(time * 1.3 + seed) * 1.2)
		if i % 3 == 0:
			for k in 5:
				var dir := Vector2.UP.rotated(k * TAU / 5.0) * size * 1.6
				petals.draw_rect(Rect2(dir - Vector2.ONE * size * 0.7, Vector2.ONE * size * 1.4), color)
			petals.draw_rect(Rect2(-Vector2.ONE, Vector2(2, 2)), Color("c9792e"))
		else:
			petals.draw_rect(Rect2(-size, -size * 0.5, size * 2, size), color)
			petals.draw_rect(Rect2(-size, -size * 0.5, size, size * 0.5), color.lightened(0.25))
	petals.draw_set_transform(Vector2.ZERO)

# --- Logo e menu ------------------------------------------------------------------------
func _build_logo() -> void:
	logo = Control.new()
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(logo, Rect2(0, LOGO_TITLE_Y, VIEW.x, 230))
	logo.pivot_offset = Vector2(VIEW.x * 0.5, 0)
	add_child(logo)
	title_label = Label.new()
	title_label.text = "EcoCity"
	title_label.visible = false # Texto para acessibilidade/testes; o desenho é feito em _draw_logo.
	title_label.add_theme_font_override("font", EcoTheme.DISPLAY)
	title_label.add_theme_font_size_override("font_size", 150)
	logo.add_child(title_label)
	logo.draw.connect(_draw_logo)
	var plaque := EcoTheme.plaque("Vila do Ipê", 30)
	plaque.name = "Subtitle"
	logo.add_child(plaque)
	subtitle_label = plaque
	_center_plaque.call_deferred()
	press_label = _styled_label("Pressione Enter ou clique para começar", 24, Color("f4f1d8"), 6)
	press_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EcoTheme.place(press_label, Rect2(240, 520, 800, 40))
	add_child(press_label)

func _center_plaque() -> void:
	subtitle_label.position = Vector2(roundf((VIEW.x - subtitle_label.size.x) * 0.5), 168)

## Retângulo do texto do logo (coordenadas do Control logo).
func logo_text_rect() -> Rect2:
	var font: Font = EcoTheme.DISPLAY
	var size := font.get_string_size("EcoCity", HORIZONTAL_ALIGNMENT_LEFT, -1, 150)
	return Rect2(Vector2(roundf((VIEW.x - size.x) * 0.5), 0), size)

## Logotipo pixel-art: sombra em degraus, contorno grosso, preenchimento em duas faixas
## (realce em cima) e uma flor de ipê no pingo do "i".
func _draw_logo() -> void:
	var font: Font = EcoTheme.DISPLAY
	var rect := logo_text_rect()
	var base := Vector2(rect.position.x, font.get_ascent(150) * 0.92)
	var dark := Color("1d3a2c")
	for d in [10, 8, 6]:
		logo.draw_string_outline(font, base + Vector2(0, d), "EcoCity", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, 22, Color(0.02, 0.06, 0.04, 0.55))
	logo.draw_string_outline(font, base, "EcoCity", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, 22, dark)
	logo.draw_string_outline(font, base, "EcoCity", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, 10, Color("2f6a43"))
	# Preenchimento em três camadas deslocadas: topo claro, meio dourado, base âmbar.
	for layer in [[-3, Color("fff3c7")], [1, Color("f2c84b")], [4, Color("e3a93b")]]:
		logo.draw_string(font, base + Vector2(0, layer[0]), "EcoCity", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, layer[1])
	# Flor de ipê sobre o "i".
	var before := font.get_string_size("EcoC", HORIZONTAL_ALIGNMENT_LEFT, -1, 150).x
	var i_width := font.get_string_size("i", HORIZONTAL_ALIGNMENT_LEFT, -1, 150).x
	var bloom := Vector2(rect.position.x + before + i_width * 0.5, base.y - font.get_ascent(150) * 0.78).floor()
	var pulse := 1.0 + 0.06 * sin(time * 2.0)
	for k in 5:
		var dir := Vector2.UP.rotated(k * TAU / 5.0 + 0.2) * 13.0 * pulse
		logo.draw_rect(Rect2((bloom + dir - Vector2(9, 9)).floor(), Vector2(18, 18)), dark)
	for k in 5:
		var dir := Vector2.UP.rotated(k * TAU / 5.0 + 0.2) * 13.0 * pulse
		logo.draw_rect(Rect2((bloom + dir - Vector2(7, 7)).floor(), Vector2(14, 14)), Color("f7d24a") if k % 2 == 0 else Color("efb93a"))
	logo.draw_rect(Rect2(bloom - Vector2(5, 5), Vector2(10, 10)), Color("b8642a"))
	logo.draw_rect(Rect2(bloom - Vector2(5, 5), Vector2(4, 4)), Color("e9a04a"))

func _styled_label(text: String, font_size: int, color: Color, outline: int) -> Label:
	var label := EcoTheme.label(text, font_size, color)
	label.add_theme_font_override("font", EcoTheme.DISPLAY)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", Color("1d3a2c"))
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.07, 0.05, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", maxi(3, font_size / 14))
	return label

func _build_menu() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.name = "Menu"
	menu_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	EcoTheme.place(menu_panel, Rect2((VIEW.x - MENU_WIDTH) * 0.5, 252, MENU_WIDTH, 420))
	add_child(menu_panel)
	items = VBoxContainer.new()
	items.add_theme_constant_override("separation", 8)
	menu_panel.add_child(items)
	continue_button = _menu_item("Continuar", _continue)
	info_card = _styled_label("", 15, Color("f4f1d8"), 4)
	info_card.name = "ChapterHint"
	info_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var chapter := _current_chapter()
	info_card.text = ("Jogo concluído ★   ·   Vila %d%%" % GameState.health_percent()) if GameState.storm_completed else "Capítulo %d · %s   ·   Vila %d%%" % [chapter + 1, CHAPTERS[chapter].title, GameState.health_percent()]
	items.add_child(info_card)
	new_button = _menu_item("Novo jogo", _new_game)
	chapters_button = _menu_item("Capítulos", _chapters)
	health_button = _menu_item("VerdeVale", _village_health)
	options_button = _menu_item("Opções", _options)
	help_button = _menu_item("Como jogar", _help)
	credits_button = _menu_item("Créditos", _credits)
	quit_button = _menu_item("Sair", _quit)
	continue_button.visible = _has_progress()
	info_card.visible = continue_button.visible
	play_button = continue_button if continue_button.visible else new_button
	play_button.add_theme_stylebox_override("normal", EcoTheme._box(EcoTheme.WOOD, EcoTheme.WOOD_OUTLINE))
	play_button.add_theme_stylebox_override("hover", EcoTheme._box(EcoTheme.WOOD_LIGHT, EcoTheme.WOOD_OUTLINE))
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		play_button.add_theme_color_override(state, EcoTheme.PARCHMENT_PAGE)
	_link_menu_focus()

func _menu_item(text: String, action: Callable) -> Button:
	var button := EcoTheme.wood_button(text, Callable())
	button.custom_minimum_size = Vector2(MENU_WIDTH, 42)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(func() -> void:
		_sound(880)
		action.call())
	button.focus_entered.connect(_on_focus.bind(button))
	button.focus_exited.connect(_lift.bind(button, false))
	button.mouse_entered.connect(_on_hover.bind(button))
	items.add_child(button)
	return button

## Setas circulam pelo menu: do último volta ao primeiro e vice-versa.
func _link_menu_focus() -> void:
	var visible_buttons: Array = items.get_children().filter(func(node: Node) -> bool: return node is Button and node.visible)
	for i in visible_buttons.size():
		var button: Button = visible_buttons[i]
		var above: Button = visible_buttons[posmod(i - 1, visible_buttons.size())]
		var below: Button = visible_buttons[posmod(i + 1, visible_buttons.size())]
		button.focus_neighbor_top = button.get_path_to(above)
		button.focus_neighbor_bottom = button.get_path_to(below)
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_previous = button.get_path_to(above)
		button.focus_next = button.get_path_to(below)

func _on_hover(button: Button) -> void:
	if screen == Screen.MENU and not is_instance_valid(overlay) and not button.disabled:
		button.grab_focus()

func _on_focus(button: Control) -> void:
	if last_focus != null and last_focus != button:
		_sound(560)
	last_focus = button
	_lift(button, true)

## Foco/hover: o botão cresce um pouco e se desloca para a direita.
func _lift(button: Control, up: bool) -> void:
	button.pivot_offset = button.size * 0.5
	var tween := button.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * (1.04 if up else 1.0), 0.1)

func _build_footer() -> void:
	footer = Control.new()
	footer.name = "Footer"
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(footer, Rect2(0, VIEW.y - 36, VIEW.x, 30))
	add_child(footer)
	var credit := _styled_label("EcoCity · Vila do Ipê · feito com Godot", 14, Color(0.96, 0.94, 0.85, 0.7), 3)
	EcoTheme.place(credit, Rect2(24, 4, 500, 24))
	footer.add_child(credit)
	var hint := _styled_label("↑ ↓ escolher   Enter confirmar   Esc voltar", 14, Color(0.96, 0.94, 0.85, 0.7), 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	EcoTheme.place(hint, Rect2(VIEW.x - 524, 4, 500, 24))
	footer.add_child(hint)

# --- Telas ------------------------------------------------------------------------------
func _show_title() -> void:
	screen = Screen.TITLE
	menu_panel.visible = false
	info_card.visible = false
	footer.visible = false
	press_label.visible = true
	logo.position.y = LOGO_TITLE_Y

func _open_menu() -> void:
	if screen == Screen.MENU:
		return
	screen = Screen.MENU
	press_label.visible = false
	_sound(660)
	var move := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_property(logo, "position:y", LOGO_MENU_Y, 0.5)
	move.tween_property(logo, "scale", Vector2.ONE * 0.86, 0.5)
	menu_panel.visible = true
	info_card.visible = continue_button.visible
	footer.visible = true
	menu_panel.modulate.a = 0
	footer.modulate.a = 0
	menu_panel.position.y = 282
	move.tween_property(menu_panel, "modulate:a", 1.0, 0.4).set_delay(0.12)
	move.tween_property(menu_panel, "position:y", 252.0, 0.4).set_delay(0.12)
	move.tween_property(footer, "modulate:a", 1.0, 0.5).set_delay(0.3)
	last_focus = play_button
	play_button.grab_focus()

func _process(delta: float) -> void:
	time += delta
	# A câmera passeia devagar pela vila, entre a praça, o rio e a ponte.
	backdrop.position = (PAN_CENTER + Vector2(sin(time * 0.04) * 170, cos(time * 0.055) * 46)).round()
	light.color.a = 0.08 + 0.04 * sin(time * 0.12)
	if screen == Screen.TITLE:
		logo.position.y = LOGO_TITLE_Y + sin(time * 1.6) * 5
		press_label.modulate.a = 0.45 + 0.55 * absf(sin(time * 2.2))
	logo.queue_redraw()
	petals.queue_redraw()

func _input(event: InputEvent) -> void:
	if screen == Screen.TITLE:
		var pressed_key: bool = event is InputEventKey and event.pressed and not event.echo and not [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_F11].has(event.keycode) and not event.alt_pressed
		var clicked: bool = event is InputEventMouseButton and event.pressed
		if pressed_key or clicked:
			_open_menu()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and is_instance_valid(overlay):
		if event.keycode == KEY_ESCAPE and not event.echo:
			_close_overlay()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB:
			EcoTheme.cycle_focus(overlay, event.shift_pressed)
			get_viewport().set_input_as_handled()
		elif is_instance_valid(options_panel) and options_panel.handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			EcoTheme.cycle_focus(menu_panel, event.shift_pressed)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			# Esc no menu leva o foco a "Sair" (sem sair de imediato).
			quit_button.grab_focus()
			get_viewport().set_input_as_handled()

# --- Progresso --------------------------------------------------------------------------
func _has_progress() -> bool:
	return GameState.exploration_completed or not GameState.village_progress.is_empty() or not GameState.restoration_progress.is_empty() or not GameState.storm_progress.is_empty()

func _current_chapter() -> int:
	return 2 if GameState.restoration_completed else 1 if GameState.exploration_completed else 0

func _continue() -> void:
	_lock_menu()
	GameState.enter_village()

func _new_game() -> void:
	if _has_progress():
		_show_overlay("Começar do zero?", "O progresso salvo dos três capítulos será apagado. Suas preferências de som continuam.", [["Apagar e começar", _start_new_game, true], ["Voltar", _close_overlay, false]])
	else:
		_start_new_game()

func _start_new_game() -> void:
	GameState.village_progress = {}
	GameState.restoration_progress = {}
	GameState.exploration_completed = false
	GameState.restoration_completed = false
	GameState.storm_completed = false
	GameState.storm_progress = {}
	GameState.health_done = []
	GameState.villager_progress = {}
	GameState.save_game()
	_lock_menu()
	GameState.enter_chapter(1, false, true)

func _lock_menu() -> void:
	for button in items.get_children():
		if button is Button: button.disabled = true
	if is_instance_valid(overlay):
		overlay.queue_free()

# --- Sobreposições ----------------------------------------------------------------------
# Todas as janelas usam a moldura de madeira compartilhada (EcoTheme.wood_window).
func _chapters() -> void:
	_show_overlay("Capítulos", "", [["Voltar", _close_overlay, false]], Vector2(1080, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if CHAPTERS.size() > 2 else 20)
	_add_content(row)
	overlay.set_meta("cards", row)
	var states := [
		{"done": GameState.exploration_completed, "open": true, "started": not GameState.village_progress.is_empty()},
		{"done": GameState.restoration_completed, "open": GameState.exploration_completed, "started": not GameState.restoration_progress.is_empty()},
		{"done": GameState.storm_completed, "open": GameState.restoration_completed, "started": not GameState.storm_progress.is_empty()},
	]
	for i in CHAPTERS.size():
		row.add_child(_chapter_card(i, states[i]))

static func preview_state(state: Dictionary) -> String:
	return "done" if state.done else "locked" if not state.open else "progress" if state.started else "new"

## Objetivo salvo do capítulo em andamento (uma linha na prévia).
func _chapter_objective(index: int) -> String:
	if index == 0:
		var saved: Variant = GameState.village_progress.get("task")
		if not saved is Dictionary:
			return ""
		var task := FirstTask.new()
		task.restore(saved)
		return task.objective()
	if index == 2:
		var storm := StormTask.new()
		storm.restore(GameState.storm_progress)
		return storm.objective()
	var recovery := RestorationTask.new()
	recovery.restore(GameState.restoration_progress)
	return recovery.objective()

## Avaliação em estrelas, quando o capítulo tem uma (Capítulos 2 e 3).
func _chapter_rating(index: int) -> int:
	if index == 2:
		var storm := StormTask.new()
		storm.restore(GameState.storm_progress)
		return storm.rating() if storm.stage == StormTask.Stage.COMPLETE else 0
	if index != 1 or GameState.restoration_progress.is_empty():
		return 0
	var recovery := RestorationTask.new()
	recovery.restore(GameState.restoration_progress)
	return recovery.rating() if recovery.stage == RestorationTask.Stage.COMPLETE else 0

func _chapter_card(index: int, state: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := EcoTheme.paper_slot()
	if not state.open:
		style.bg_color = Color("e4d9bd")
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var mode := preview_state(state)
	var preview := ChapterPreview.new().setup(index, mode, _chapter_objective(index) if mode == "progress" else "", _chapter_rating(index) if mode == "done" else 0, CHAPTERS.size() > 2)
	preview.name = "Preview"
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(preview)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	column.add_child(heading)
	var title := EcoTheme.label("Capítulo %d · %s" % [index + 1, CHAPTERS[index].title], 20, EcoTheme.BROWN_INK)
	title.add_theme_font_override("font", EcoTheme.DISPLAY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var status := "Concluído" if state.done else "Em andamento" if state.started else "Novo" if state.open else "Bloqueado"
	heading.add_child(_status_tag(status, state))
	var summary := EcoTheme.label(CHAPTERS[index].summary if state.open else "Conclua o capítulo anterior para liberar.", 16, EcoTheme.BROWN_INK if state.open else EcoTheme.BROWN_MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size.x = 300 if CHAPTERS.size() > 2 else 400
	column.add_child(summary)
	return card

func _status_tag(text: String, state: Dictionary) -> PanelContainer:
	var tag := PanelContainer.new()
	var color := EcoTheme.LEAF_DARK if state.done else EcoTheme.WOOD if state.open else EcoTheme.BROWN_MUTED
	var style := EcoTheme.panel(color, 4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 1
	style.content_margin_bottom = 2
	tag.add_theme_stylebox_override("panel", style)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_child(EcoTheme.label(text, 14, EcoTheme.PARCHMENT_PAGE))
	return tag

func _options() -> void:
	_show_overlay("Opções", "", [["Voltar", _close_overlay, false]], Vector2(620, 0))
	options_panel = OptionsPanel.new()
	_add_content(options_panel)
	var hints := HBoxContainer.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.add_theme_constant_override("separation", 6)
	PauseMenu.key_hint(hints, ["up", "down"], "navegar")
	PauseMenu.key_hint(hints, ["left", "right"], "volume")
	PauseMenu.key_hint(hints, ["Enter"], "alternar")
	PauseMenu.key_hint(hints, ["Esc"], "voltar")
	_add_content(hints)
	options_panel.first_control().grab_focus()

func _help() -> void:
	_show_overlay("Como jogar", "", [["Voltar ao menu", _close_overlay, true]], Vector2(860, 0))
	var rows: Array = PauseMenu.CONTROLS.duplicate(true)
	for row in rows:
		if row[0] == ["Esc"]: row[1] = "Pausar, cancelar uma ação ou pular uma cena"
		elif row[0] == ["F11"]: row[1] = "Tela cheia (ou Alt+Enter)"
	_add_content(PauseMenu.controls_table(rows))
	var tip := EcoTheme.label("Teste seus projetos antes de construir: testar nunca gasta materiais. No Capítulo 2, cada tira de teste conta. Investigue com cuidado.", 17, EcoTheme.BROWN_INK)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x = 760
	_add_content(tip)

## O objetivo maior da campanha: a Saúde de VerdeVale (o mesmo painel do jogo).
func _village_health() -> void:
	_show_overlay("Saúde de VerdeVale", "", [["Voltar ao menu", _close_overlay, true]], Vector2(800, 0))
	_add_content(HealthView.create(GameState.health_done))

func _credits() -> void:
	_show_overlay("Créditos", "", [["Voltar ao menu", _close_overlay, true]], Vector2(880, 0))
	var intro := EcoTheme.label("EcoCity — Vila do Ipê", 24, EcoTheme.BROWN_INK)
	intro.add_theme_font_override("font", EcoTheme.DISPLAY)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_content(intro)
	var tagline := EcoTheme.label("Uma aventura sobre caminhos, água e cuidado com a mata.", 17, EcoTheme.BROWN_MUTED)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_content(tagline)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	_add_content(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	_credit_section(left, "Jogo", ["Feito com Godot Engine."])
	_credit_section(left, "Arte", ["Personagens: Lia, engenheira ambiental, e Carlos, prefeito de VerdeVale."])
	_credit_section(left, "Fonte", ["Fonte Outfit, licença SIL Open Font."])
	# Música em destaque: cartão de papel com faixa de latão.
	var music := PanelContainer.new()
	var style := EcoTheme.paper_slot()
	style.border_color = EcoTheme.BRASS
	style.set_border_width_all(3)
	style.content_margin_left = 18
	style.content_margin_right = 18
	music.add_theme_stylebox_override("panel", style)
	music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(music)
	var music_column := VBoxContainer.new()
	music_column.add_theme_constant_override("separation", 10)
	music.add_child(music_column)
	music_column.add_child(EcoTheme.section_header("Música"))
	for credit in [["Cozy Farm Music", "by Bramble & Byte (itch.io: aquumgifts) — demo gratuita"], ["Pelican Breeze — An Evening at the Bar", "por Agavius (CC0)"]]:
		var name := EcoTheme.label(credit[0], 19, EcoTheme.BROWN_INK)
		name.add_theme_font_override("font", EcoTheme.DISPLAY)
		music_column.add_child(name)
		var by := EcoTheme.label(credit[1], 16, EcoTheme.BROWN_MUTED)
		by.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		by.custom_minimum_size.x = 330
		music_column.add_child(by)
	var thanks := EcoTheme.label("Obrigado por jogar!", 20, EcoTheme.LEAF_DARK)
	thanks.add_theme_font_override("font", EcoTheme.DISPLAY)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_content(thanks)

func _credit_section(parent: VBoxContainer, title: String, lines: Array) -> void:
	parent.add_child(EcoTheme.section_header(title))
	for line in lines:
		var text := EcoTheme.label(line, 17, EcoTheme.BROWN_INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = 330
		parent.add_child(text)

func _story() -> void:
	_show_overlay("A história", CHAPTERS[0].summary + "\n\n" + CHAPTERS[1].summary + "\n\n" + CHAPTERS[2].summary, [["Voltar ao menu", _close_overlay, true]])

func _quit() -> void:
	get_tree().quit()

## Abre uma janela com corpo opcional e uma fileira de botões centralizada.
## panel_size.x define a largura; a altura acompanha o conteúdo.
func _show_overlay(title: String, body: String, actions: Array, panel_size: Vector2 = Vector2(640, 0)) -> void:
	if is_instance_valid(overlay):
		_close_overlay()
	options_panel = null
	var window := EcoTheme.wood_window(self, title, panel_size.x)
	overlay = window.root
	var column: VBoxContainer = window.column
	overlay.set_meta("column", column)
	if body != "":
		var description := EcoTheme.label(body, 20, EcoTheme.BROWN_INK)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.x = panel_size.x - 100
		column.add_child(description)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	overlay.set_meta("actions", row)
	var first: Button
	for action in actions:
		var button := EcoTheme.wood_button(action[0], action[1], action[2])
		button.custom_minimum_size.x = 220
		button.pressed.connect(_sound.bind(880))
		row.add_child(button)
		if first == null: first = button
	overlay_return = first
	if first != null: first.grab_focus()

## Insere conteúdo antes da fileira de botões da janela aberta.
func _add_content(node: Control) -> void:
	var column: VBoxContainer = overlay.get_meta("column")
	column.add_child(node)
	column.move_child(node, (overlay.get_meta("actions") as Control).get_index())

func _close_overlay() -> void:
	if is_instance_valid(overlay):
		EcoTheme.close_window(overlay)
	overlay = null
	options_panel = null
	if screen == Screen.MENU and is_instance_valid(play_button):
		play_button.grab_focus()

func _sound(frequency: float) -> void:
	if not GameState.sound_enabled or DisplayServer.get_name() == "headless":
		return
	if blip == null:
		blip = AudioStreamPlayer.new()
		blip.volume_db = -14
		add_child(blip)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var samples := PackedByteArray()
	var count := 1800
	samples.resize(count * 2)
	for i in count:
		var envelope := (1.0 - float(i) / count) * minf(1.0, i / 60.0)
		var sample := int((sin(TAU * frequency * i / 22050.0) + 0.3 * sin(TAU * frequency * 2.0 * i / 22050.0)) * 1800 * envelope)
		samples[i * 2] = sample & 255
		samples[i * 2 + 1] = (sample >> 8) & 255
	wave.data = samples
	blip.stream = wave
	blip.play()
