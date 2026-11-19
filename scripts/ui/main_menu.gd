extends Control
## Tela de título: a vila ao vivo ao fundo, logo animado e menu de jogo.
## Primeiro "Pressione Enter"; depois o menu com continuar, capítulos e opções.
enum Screen { TITLE, MENU }
const CHAPTERS := [
	{"title": "Um caminho sem cortes", "summary": "A passagem do rio caiu. Reconstrua com materiais reaproveitados sem derrubar a mata."},
	{"title": "Águas Turvas", "summary": "Peixes mortos no córrego. Descubra a fonte da poluição, contenha o vazamento e recupere a clareira."},
]
var screen := Screen.TITLE
var time := 0.0
var backdrop: Node2D
var village: VillageWorld
var petals: Node2D
var shade: Control
var logo: Control
var leaf: Control
var title_label: Label
var subtitle_label: Label
var press_label: Label
var menu_panel: PanelContainer
var items: VBoxContainer
var marker: Control
var info_card: PanelContainer
var play_button: Button
var continue_button: Button
var new_button: Button
var chapters_button: Button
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
	_show_title()

# --- Cenário ----------------------------------------------------------------------------
func _build_backdrop() -> void:
	backdrop = Node2D.new()
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(backdrop)
	village = VillageWorld.new()
	village.bridge_built = true
	village.planted = true
	village.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.add_child(village)
	var scenery := Node2D.new()
	scenery.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scenery.draw.connect(_draw_scenery.bind(scenery))
	village.add_child(scenery)
	backdrop.scale = Vector2(1.35, 1.35)
	shade = Control.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(_draw_shade)
	add_child(shade)
	petals = Node2D.new()
	petals.draw.connect(_draw_petals)
	add_child(petals)

func _draw_scenery(scenery: Node2D) -> void:
	var props := village.depth_props()
	props.append({"kind": "player", "position": Vector2(1000, 548), "sort_y": 548.0})
	props.append({"kind": "lia", "position": Vector2(1040, 556), "sort_y": 556.0})
	props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sort_y < b.sort_y)
	for prop in props:
		match prop.kind:
			"player": CharacterArt.draw_player(scenery, prop.position, Vector2.RIGHT, -1, true)
			"lia": CharacterArt.draw_lia(scenery, prop.position, Vector2.LEFT)
			_: village.draw_prop(scenery, prop)

func _draw_shade() -> void:
	# Vinheta e faixa escura para leitura do menu.
	var menu_weight := 1.0 if screen == Screen.MENU else 0.45
	for i in range(28):
		var alpha := (1.0 - i / 28.0) * 0.72 * menu_weight
		shade.draw_rect(Rect2(i * 22, 0, 22, 720), Color(0.04, 0.09, 0.08, alpha))
	for i in range(12):
		var alpha := (1.0 - i / 12.0) * 0.45
		shade.draw_rect(Rect2(0, i * 8, 1280, 8), Color(0.04, 0.08, 0.07, alpha))
		shade.draw_rect(Rect2(0, 712 - i * 8, 1280, 8), Color(0.04, 0.08, 0.07, alpha))

func _draw_petals() -> void:
	for i in range(46):
		var seed := float(i) * 7.31
		var speed := 26.0 + fposmod(seed * 13.7, 30.0)
		var y := fposmod(seed * 97.0 + time * speed, 780.0) - 30.0
		var x := fposmod(seed * 211.0 + sin(time * 0.6 + seed) * 40.0 - time * 12.0, 1320.0) - 20.0
		var size := 3.0 + fposmod(seed, 3.0)
		var color := Color("f2c84b") if i % 4 else Color("f7e08a")
		petals.draw_set_transform(Vector2(x, y), sin(time * 2.0 + seed) * 0.8)
		petals.draw_rect(Rect2(-size, -size * 0.5, size * 2, size), color)
	petals.draw_set_transform(Vector2.ZERO)

# --- Logo e menu ------------------------------------------------------------------------
func _build_logo() -> void:
	logo = Control.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(logo, Rect2(0, 0, 1280, 720))
	add_child(logo)
	leaf = Control.new()
	leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(leaf, Rect2(0, 0, 1280, 720))
	leaf.draw.connect(func() -> void:
		var center := title_label.position + Vector2(title_label.size.x * 0.5 + 248, 30)
		leaf.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -26), center + Vector2(22, -6), center + Vector2(14, 18), center + Vector2(-6, 20), center + Vector2(-16, 0)]), Color("7fbf62"))
		leaf.draw_line(center + Vector2(-10, 16), center + Vector2(12, -14), Color("2f6a43"), 3))
	logo.add_child(leaf)
	title_label = _styled_label("EcoCity", 128, Color("fff3c7"), 14)
	subtitle_label = _styled_label("Vila do Ipê", 40, Color("f2c84b"), 8)
	for label in [title_label, subtitle_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		logo.add_child(label)
	EcoTheme.place(title_label, Rect2(240, 168, 800, 150))
	EcoTheme.place(subtitle_label, Rect2(240, 318, 800, 56))
	press_label = _styled_label("Pressione Enter ou clique para começar", 24, Color("f4f1d8"), 6)
	press_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EcoTheme.place(press_label, Rect2(240, 560, 800, 40))
	add_child(press_label)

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
	var style := EcoTheme.panel(Color(0.05, 0.11, 0.10, 0.0), 0)
	menu_panel.add_theme_stylebox_override("panel", style)
	EcoTheme.place(menu_panel, Rect2(70, 250, 360, 420))
	add_child(menu_panel)
	items = VBoxContainer.new()
	items.add_theme_constant_override("separation", 4)
	menu_panel.add_child(items)
	continue_button = _menu_item("Continuar", _continue)
	new_button = _menu_item("Novo jogo", _new_game)
	chapters_button = _menu_item("Capítulos", _chapters)
	options_button = _menu_item("Opções", _options)
	help_button = _menu_item("Como jogar", _help)
	credits_button = _menu_item("Créditos", _credits)
	quit_button = _menu_item("Sair", _quit)
	continue_button.visible = _has_progress()
	play_button = continue_button if continue_button.visible else new_button
	marker = Control.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.draw.connect(func() -> void:
		marker.draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(14, -2), Vector2(9, 9), Vector2(-3, 8), Vector2(-8, 0)]), Color("f2c84b"))
		marker.draw_line(Vector2(-5, 6), Vector2(8, -5), Color("6b5a1e"), 2))
	add_child(marker)
	info_card = PanelContainer.new()
	var card := EcoTheme.frame(Color(0.96, 0.95, 0.88, 0.94))
	card.content_margin_left = 22
	card.content_margin_right = 22
	info_card.add_theme_stylebox_override("panel", card)
	EcoTheme.place(info_card, Rect2(820, 470, 400, 180))
	add_child(info_card)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info_card.add_child(info)
	var chapter := _current_chapter()
	info.add_child(EcoTheme.label("Capítulo %d" % (chapter + 1), 16, EcoTheme.MUTED))
	info.add_child(EcoTheme.label(CHAPTERS[chapter].title, 26, EcoTheme.INK))
	var summary := EcoTheme.label(CHAPTERS[chapter].summary, 16)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(summary)

func _menu_item(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(320, 50)
	button.add_theme_font_override("font", EcoTheme.DISPLAY)
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", Color("d9dfcb"))
	button.add_theme_color_override("font_hover_color", Color("fff3c7"))
	button.add_theme_color_override("font_focus_color", Color("fff3c7"))
	button.add_theme_color_override("font_pressed_color", Color("f2c84b"))
	button.add_theme_color_override("font_outline_color", Color("10241b"))
	button.add_theme_constant_override("outline_size", 6)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var flat := StyleBoxEmpty.new()
		flat.content_margin_left = 34
		button.add_theme_stylebox_override(state, flat)
	button.pressed.connect(func() -> void:
		_sound(880)
		action.call())
	button.focus_entered.connect(_on_focus.bind(button))
	button.mouse_entered.connect(_on_hover.bind(button))
	items.add_child(button)
	return button

func _on_hover(button: Button) -> void:
	if screen == Screen.MENU and not is_instance_valid(overlay) and not button.disabled:
		button.grab_focus()

func _on_focus(button: Control) -> void:
	if last_focus != null and last_focus != button:
		_sound(560)
	last_focus = button

# --- Telas ------------------------------------------------------------------------------
func _show_title() -> void:
	screen = Screen.TITLE
	menu_panel.visible = false
	marker.visible = false
	info_card.visible = false
	press_label.visible = true

func _open_menu() -> void:
	if screen == Screen.MENU:
		return
	screen = Screen.MENU
	press_label.visible = false
	_sound(660)
	var move := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_property(title_label, "position", Vector2(-40, 40), 0.55)
	move.tween_property(title_label, "scale", Vector2(0.62, 0.62), 0.55)
	move.tween_property(subtitle_label, "position", Vector2(-100, 150), 0.55)
	move.tween_property(leaf, "modulate:a", 0.0, 0.25)
	move.tween_property(subtitle_label, "scale", Vector2(0.8, 0.8), 0.55)
	menu_panel.visible = true
	info_card.visible = true
	marker.visible = true
	menu_panel.modulate.a = 0
	info_card.modulate.a = 0
	menu_panel.position.x = 20
	move.tween_property(menu_panel, "modulate:a", 1.0, 0.45).set_delay(0.15)
	move.tween_property(menu_panel, "position:x", 70.0, 0.45).set_delay(0.15)
	move.tween_property(info_card, "modulate:a", 1.0, 0.5).set_delay(0.3)
	last_focus = play_button
	play_button.grab_focus()

func _process(delta: float) -> void:
	time += delta
	# A câmera passeia devagar pela vila, entre a praça e o rio.
	backdrop.position = Vector2(-520 + sin(time * 0.045) * 150, -300 + cos(time * 0.06) * 40)
	if screen == Screen.TITLE:
		var bob := sin(time * 1.6) * 5
		title_label.position.y = 168 + bob
		subtitle_label.position.y = 318 + bob * 0.6
		press_label.modulate.a = 0.45 + 0.55 * absf(sin(time * 2.2))
	var focused := get_viewport().gui_get_focus_owner()
	if screen == Screen.MENU and focused is Button and focused.get_parent() == items and not is_instance_valid(overlay):
		marker.visible = true
		var target := focused.global_position + Vector2(10 + sin(time * 4) * 2, focused.size.y * 0.5)
		marker.position = marker.position.lerp(target, minf(1.0, delta * 18)) if marker.position != Vector2.ZERO else target
		marker.queue_redraw()
	else:
		marker.visible = false
	shade.queue_redraw()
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

# --- Progresso --------------------------------------------------------------------------
func _has_progress() -> bool:
	return GameState.exploration_completed or not GameState.village_progress.is_empty() or not GameState.restoration_progress.is_empty()

func _current_chapter() -> int:
	return 1 if GameState.exploration_completed else 0

func _continue() -> void:
	_lock_menu()
	GameState.enter_village()

func _new_game() -> void:
	if _has_progress():
		_show_overlay("Começar do zero?", "O progresso salvo dos dois capítulos será apagado. Suas preferências de som continuam.", [["Apagar e começar", _start_new_game, true], ["Voltar", _close_overlay, false]])
	else:
		_start_new_game()

func _start_new_game() -> void:
	GameState.village_progress = {}
	GameState.restoration_progress = {}
	GameState.exploration_completed = false
	GameState.restoration_completed = false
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
	_show_overlay("Capítulos", "", [["Voltar", _close_overlay, false]], Vector2(900, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_add_content(row)
	overlay.set_meta("cards", row)
	var states := [
		{"done": GameState.exploration_completed, "open": true, "started": not GameState.village_progress.is_empty()},
		{"done": GameState.restoration_completed, "open": GameState.exploration_completed, "started": not GameState.restoration_progress.is_empty()},
	]
	for i in CHAPTERS.size():
		row.add_child(_chapter_card(i, states[i]))

func _chapter_card(index: int, state: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(390, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := EcoTheme.paper_slot()
	if not state.open:
		style.bg_color = Color("e4d9bd")
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var art := Control.new()
	art.custom_minimum_size = Vector2(360, 120)
	art.draw.connect(_draw_chapter_art.bind(art, index, state.open))
	column.add_child(art)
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
	summary.custom_minimum_size.x = 340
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

func _draw_chapter_art(canvas: Control, index: int, open: bool) -> void:
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("8abc68") if open else Color("9da896"))
	if index == 0:
		canvas.draw_rect(Rect2(size.x * 0.55, 0, 46, size.y), Color("65a9bf"))
		for x in range(int(size.x * 0.55) - 6, int(size.x * 0.55) + 52, 8):
			canvas.draw_rect(Rect2(x, size.y * 0.45, 6, 24), Color("a87e4e"))
		for point in [Vector2(40, 30), Vector2(90, 80), Vector2(150, 34), Vector2(300, 40), Vector2(320, 90)]:
			canvas.draw_circle(point, 20, Color("4f8a55"))
			canvas.draw_rect(Rect2(point + Vector2(-3, 14), Vector2(6, 12)), Color("6d4f35"))
		CharacterArt.draw_player(canvas, Vector2(120, size.y * 0.5 + 30), Vector2.RIGHT, -1, true)
	else:
		canvas.draw_rect(Rect2(size.x * 0.68, 0, 40, size.y), Color("6c6447") if open else Color("7a7c72"))
		for i in range(4):
			canvas.draw_rect(Rect2(size.x * 0.68 + 8, 14 + i * 28, 12, 5), Color(0.33, 0.27, 0.4, 0.6))
		for i in range(3):
			canvas.draw_rect(Rect2(170 + i * 18, 40 + (i % 2) * 5, 15, 20), Color("7f4f3a"))
		canvas.draw_rect(Rect2(40, 70, 70, 36), Color("967653"))
		canvas.draw_rect(Rect2(46, 76, 58, 24), Color("806447"))
		CharacterArt.draw_lia(canvas, Vector2(150, size.y * 0.5 + 34), Vector2.RIGHT)
	if not open:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.12, 0.1, 0.35))
	# Moldura fina de madeira em volta da ilustração.
	canvas.draw_rect(Rect2(Vector2.ZERO, size), EcoTheme.WOOD_OUTLINE, false, 2)
	canvas.draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(EcoTheme.WOOD_LIGHT, 0.7), false, 1)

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
	_show_overlay("A história", CHAPTERS[0].summary + "\n\n" + CHAPTERS[1].summary, [["Voltar ao menu", _close_overlay, true]])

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
