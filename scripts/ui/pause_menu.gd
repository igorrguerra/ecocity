class_name PauseMenu
extends VBoxContainer
## Conteúdo do menu de pausa (abas Jogo, Controles e Opções). Fica dentro da moldura
## de madeira montada pela exploração; o anfitrião repassa as teclas via handle_key().

const TABS := [["Jogo", "jogo"], ["Controles", "controles"], ["Opções", "opcoes"]]
const CONTROLS := [
	[["W", "A", "S", "D"], "Andar"],
	[["up", "left", "down", "right"], "Andar (setas)"],
	[["Shift"], "Correr"],
	[["E"], "Conversar e interagir"],
	[["I"], "Mochila"],
	[["M"], "Mapa"],
	[["J"], "Diário de campo"],
	[["H"], "Dicas da fase"],
	[["Esc"], "Pausar e voltar"],
	[["F11"], "Tela cheia"],
]
const PAGE_SIZE := Vector2(0, 286)

var tabs: Array[Button] = []
var pages: Array[Control] = []
var current := 0
var confirming := false
var continue_button: Button
var restart_button: Button
var menu_button: Button
var actions_box: VBoxContainer
var confirm_box: VBoxContainer
var confirm_yes: Button
var confirm_no: Button
var fullscreen_button: Button
var on_close: Callable
var on_menu: Callable

## info: chapter, objective, progress (Array[String]), tip, can_restart,
## on_continue, on_restart, on_menu.
func setup(info: Dictionary) -> void:
	on_close = info.get("on_continue", Callable())
	on_menu = info.get("on_menu", Callable())
	add_theme_constant_override("separation", 0)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	add_child(strip)
	for index in TABS.size():
		var tab := EcoTheme.tab_button(TABS[index][0], TABS[index][1])
		tab.pressed.connect(select_tab.bind(index))
		strip.add_child(tab)
		tabs.append(tab)
	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", EcoTheme.page())
	page.custom_minimum_size = PAGE_SIZE
	add_child(page)
	pages.append(_game_page(info))
	pages.append(_controls_page(str(info.get("tip", ""))))
	pages.append(_options_page())
	for node in pages:
		page.add_child(node)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 6)
	add_child(footer)
	footer.custom_minimum_size.y = 44
	_hint(footer, ["Q", "E"], "trocar aba")
	_hint(footer, ["Enter"], "escolher")
	_hint(footer, ["Esc"], "voltar")
	select_tab(0)

func _hint(row: HBoxContainer, keys: Array, text: String) -> void:
	if row.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.x = 18
		row.add_child(gap)
	for key in keys:
		var cap := EcoTheme.keycap(key, 14)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cap)
	var label := EcoTheme.label(text, 16, EcoTheme.BROWN_MUTED)
	row.add_child(label)

func _game_page(info: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	left.add_child(EcoTheme.label(str(info.get("chapter", "")).to_upper(), 14, EcoTheme.BROWN_MUTED))
	left.add_child(EcoTheme.label("Objetivo atual", 24, EcoTheme.BROWN_INK))
	var objective := EcoTheme.label(str(info.get("objective", "")), 19, EcoTheme.BROWN_INK)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.custom_minimum_size.x = 300
	left.add_child(objective)
	var progress: Array = info.get("progress", [])
	if not progress.is_empty():
		var spacer := Control.new()
		spacer.custom_minimum_size.y = 6
		left.add_child(spacer)
		left.add_child(EcoTheme.label("Progresso", 14, EcoTheme.BROWN_MUTED))
		for line in progress:
			var item := HBoxContainer.new()
			item.add_theme_constant_override("separation", 10)
			var bullet := Control.new()
			bullet.custom_minimum_size = Vector2(10, 22)
			bullet.draw.connect(func() -> void:
				bullet.draw_rect(Rect2(1, 8, 8, 8), EcoTheme.WOOD_OUTLINE)
				bullet.draw_rect(Rect2(2, 9, 6, 6), EcoTheme.GREEN.lightened(0.15)))
			item.add_child(bullet)
			item.add_child(EcoTheme.label(str(line), 17, EcoTheme.BROWN_INK))
			left.add_child(item)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 262
	row.add_child(right)
	actions_box = VBoxContainer.new()
	actions_box.add_theme_constant_override("separation", 10)
	right.add_child(actions_box)
	continue_button = EcoTheme.wood_button("Continuar", on_close, true)
	actions_box.add_child(continue_button)
	if info.get("can_restart", false):
		restart_button = EcoTheme.wood_button("Recomeçar exploração", info.get("on_restart", Callable()))
		actions_box.add_child(restart_button)
	menu_button = EcoTheme.wood_button("Voltar ao menu", request_menu)
	actions_box.add_child(menu_button)
	confirm_box = VBoxContainer.new()
	confirm_box.add_theme_constant_override("separation", 10)
	confirm_box.visible = false
	right.add_child(confirm_box)
	var question := EcoTheme.label("Voltar ao menu principal?", 19, EcoTheme.BROWN_INK)
	question.add_theme_font_override("font", EcoTheme.DISPLAY)
	confirm_box.add_child(question)
	var note := EcoTheme.label("Seu progresso salvo continua no menu.", 15, EcoTheme.BROWN_MUTED)
	confirm_box.add_child(note)
	confirm_yes = EcoTheme.wood_button("Sim, voltar ao menu", _confirm_menu, true)
	confirm_box.add_child(confirm_yes)
	confirm_no = EcoTheme.wood_button("Cancelar", cancel_confirm)
	confirm_box.add_child(confirm_no)
	return row

func _controls_page(tip: String) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for entry in CONTROLS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var keys := HBoxContainer.new()
		keys.add_theme_constant_override("separation", 4)
		keys.custom_minimum_size.x = 150
		for key in entry[0]:
			keys.add_child(EcoTheme.keycap(key))
		row.add_child(keys)
		row.add_child(EcoTheme.label(entry[1], 17, EcoTheme.BROWN_INK))
		grid.add_child(row)
	if tip != "":
		var note := EcoTheme.label(tip, 15, EcoTheme.BROWN_MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(note)
	return column

func _options_page() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(EcoTheme.label("Tela cheia", 21, EcoTheme.BROWN_INK))
	var shortcut := HBoxContainer.new()
	shortcut.add_theme_constant_override("separation", 6)
	shortcut.add_child(EcoTheme.label("Atalho", 15, EcoTheme.BROWN_MUTED))
	shortcut.add_child(EcoTheme.keycap("F11", 13))
	text.add_child(shortcut)
	fullscreen_button = EcoTheme.wood_button("", _toggle_fullscreen)
	fullscreen_button.custom_minimum_size.x = 200
	fullscreen_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(fullscreen_button)
	_refresh_fullscreen()
	column.add_child(EcoTheme.music_controls(get_node("/root/AudioManager")))
	return column

func _is_fullscreen() -> bool:
	return is_inside_tree() and get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func _refresh_fullscreen() -> void:
	fullscreen_button.text = "Ativada" if _is_fullscreen() else "Desativada"

func _toggle_fullscreen() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.toggle_fullscreen()
	_refresh_fullscreen.call_deferred()

func select_tab(index: int) -> void:
	current = posmod(index, TABS.size())
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == current)
		tabs[i].queue_redraw()
		pages[i].visible = i == current
	if current != 0 and confirming:
		cancel_confirm()
	if current == 2:
		_refresh_fullscreen()
	_focus_default()

func _focus_default() -> void:
	if not is_inside_tree():
		return
	match current:
		0: (confirm_no if confirming else continue_button).grab_focus()
		2: fullscreen_button.grab_focus()
		_: tabs[current].grab_focus()

func request_menu() -> void:
	confirming = true
	actions_box.visible = false
	confirm_box.visible = true
	_focus_default()

func cancel_confirm() -> void:
	confirming = false
	actions_box.visible = true
	confirm_box.visible = false
	if is_inside_tree() and current == 0:
		menu_button.grab_focus()

func _confirm_menu() -> void:
	if on_menu.is_valid():
		on_menu.call()

## Teclas do menu. Devolve true quando a tecla foi usada.
func handle_key(event: InputEventKey) -> bool:
	var slider := find_child("MusicVolume", true, false) as HSlider
	if current == 2 and slider != null and slider.has_focus() and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		slider.value += -slider.step if event.keycode == KEY_LEFT else slider.step
		return true
	match event.keycode:
		KEY_ESCAPE:
			if confirming:
				cancel_confirm()
			elif on_close.is_valid():
				on_close.call()
			return true
		KEY_Q, KEY_LEFT:
			select_tab(current - 1)
			return true
		KEY_E, KEY_RIGHT:
			select_tab(current + 1)
			return true
		KEY_TAB:
			select_tab(current - 1 if event.shift_pressed else current + 1)
			return true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
			if focused is BaseButton and is_ancestor_of(focused) and not focused.disabled:
				focused.pressed.emit()
			return true
	return false
