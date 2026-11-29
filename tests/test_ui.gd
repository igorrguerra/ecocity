extends SceneTree

var failures := 0
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game_state := root.get_node("GameState")
	var saved: Dictionary = game_state.stars.duplicate(true)
	var old_sound: bool = game_state.sound_enabled
	game_state._apply_save({"stars": [1, 2, 3], "sound_enabled": "inválido"})
	check(game_state.stars.is_empty() and game_state.sound_enabled, "save com estrelas em lista não causa erro")
	game_state._apply_save({"stars": {"1": 999, "2": -1, "3": "erro", "4": null, "99": 3}, "sound_enabled": false})
	check(game_state.get_stars(1) == 3 and game_state.get_stars(2) == 0 and game_state.get_stars(3) == 0 and not game_state.stars.has("99"), "save normaliza valores inválidos")
	check(not game_state.sound_enabled, "preferência de som é recuperada")
	game_state._apply_save(null)
	check(game_state.stars.is_empty(), "JSON ausente ou inválido inicia progresso vazio")
	check(not game_state.is_unlocked(0) and not game_state.is_unlocked(6), "fase fora do intervalo não é liberada")
	game_state.stars = saved
	game_state.sound_enabled = old_sound
	# Menu: só leitura do progresso em memória; nenhuma ação aqui grava o save.
	var old_progress := {"e": game_state.exploration_completed, "v": game_state.village_progress.duplicate(true), "r": game_state.restoration_progress.duplicate(true)}
	game_state.exploration_completed = false
	game_state.village_progress = {}
	game_state.restoration_progress = {}
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	fauna_behind_title_ui(menu)
	check(menu.screen == menu.Screen.TITLE and not menu.menu_panel.visible and menu.press_label.visible, "jogo abre na tela de título, não direto na vila")
	check(not menu.continue_button.visible and menu.play_button == menu.new_button, "sem progresso, a ação principal é Novo jogo")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	menu._input(enter)
	await create_timer(0.9).timeout
	check(menu.screen == menu.Screen.MENU and menu.menu_panel.visible and menu.play_button.has_focus(), "Enter abre o menu com foco na ação principal")
	var view := Rect2(0, 0, 1280, 720)
	var visible_items: Array = []
	for button in menu.items.get_children():
		if button is Button and button.visible: visible_items.append(button)
	for i in visible_items.size():
		var rect: Rect2 = visible_items[i].get_global_rect()
		check(view.encloses(rect), "item dentro da tela: " + visible_items[i].text)
		check(absf(rect.get_center().x - 640) < 2 and is_equal_approx(visible_items[i].size.x, menu.MENU_WIDTH), "botão na coluna central com largura uniforme: " + visible_items[i].text)
		if i > 0: check(not rect.intersects(visible_items[i - 1].get_global_rect()), "itens não se sobrepõem: " + visible_items[i].text)
	var logo_rect: Rect2 = menu.logo_text_rect()
	var logo_scale: float = menu.logo.scale.x
	var logo_left: float = 640 + (logo_rect.position.x - 640) * logo_scale
	var logo_right: float = 640 + (logo_rect.end.x - 640) * logo_scale
	check(absf((logo_left + logo_right) * 0.5 - 640) < 2 and logo_left >= 16 and logo_rect.size.x * logo_scale > 420, "logo grande e centralizado")
	var plaque: Rect2 = menu.subtitle_label.get_global_rect()
	check(absf(plaque.get_center().x - 640) < 4 and plaque.end.y <= menu.menu_panel.get_global_rect().position.y, "placa Vila do Ipê centralizada e acima do menu")
	check(not menu.continue_button.visible and not menu.info_card.visible, "sem save não há Continuar nem rótulo de capítulo")
	check(menu.footer.visible and view.encloses(menu.footer.get_global_rect()), "rodapé discreto dentro da tela")
	var signs := 0
	for prop in menu.village.depth_props():
		if prop.kind == "sign": signs += 1
	check(signs > 0 and not menu.village.get_meta("with_signs", true) and menu.village.find_children("*", "Label", true, false).is_empty() and not menu.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text in ["Oficina comunitária", "Trilha do viveiro →", "Viveiro"]), "fundo da vila sem placas nem rótulos do mundo")
	var down := InputEventKey.new()
	down.keycode = KEY_TAB
	down.pressed = true
	menu.quit_button.grab_focus()
	menu._input(down)
	check(menu.play_button.has_focus(), "Tab no último item volta ao primeiro")
	var escape_menu := InputEventKey.new()
	escape_menu.keycode = KEY_ESCAPE
	escape_menu.pressed = true
	menu._input(escape_menu)
	check(menu.quit_button.has_focus() and menu.screen == menu.Screen.MENU, "Esc no menu leva o foco a Sair")
	check(menu.quit_button.focus_neighbor_bottom == menu.quit_button.get_path_to(menu.play_button), "seta para baixo no último item volta ao primeiro")
	menu.play_button.grab_focus()
	menu._help()
	await process_frame
	check(is_instance_valid(menu.overlay), "como jogar abre instruções")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(not is_instance_valid(menu.overlay) and menu.play_button.has_focus(), "Esc fecha ajuda e devolve foco")
	menu._chapters()
	await process_frame
	var cards: HBoxContainer = menu.overlay.get_meta("cards")
	check(cards.get_child_count() == 3, "capítulos mostram três cartões")
	check(find_button(cards.get_child(1)) == null and find_button(cards.get_child(0)) == null, "should not show launch buttons on chapter cards before chapter 1 completion")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	game_state.exploration_completed = true
	game_state.village_progress = {"task": {}}
	menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.continue_button.visible and menu.play_button == menu.continue_button, "com progresso, Continuar vem primeiro")
	menu._open_menu()
	check(menu.continue_button.has_focus() and menu.info_card.visible and menu.info_card.get_index() == menu.continue_button.get_index() + 1 and menu.info_card.text.begins_with("Capítulo 2"), "foco inicial em Continuar com o capítulo atual logo abaixo")
	menu._new_game()
	await process_frame
	check(is_instance_valid(menu.overlay) and not game_state.transitioning, "Novo jogo pede confirmação antes de apagar progresso")
	menu._close_overlay()
	menu._chapters()
	await process_frame
	cards = menu.overlay.get_meta("cards")
	check(find_button(cards.get_child(1)) == null, "should not show launch button on chapter 2 card even after chapter 1 completion")
	menu._credits()
	await process_frame
	check(is_instance_valid(menu.overlay), "créditos abrem")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	game_state.exploration_completed = old_progress.e
	game_state.village_progress = old_progress.v
	game_state.restoration_progress = old_progress.r
	await menu_windows()
	await focus_trap_checks()
	await chapter_preview_checks()
	print("INTERFACE E SAVE: %d falha(s)" % failures)
	quit(failures)

func find_button(node: Node) -> Button:
	if node is Button: return node
	for child in node.get_children():
		var found := find_button(child)
		if found != null: return found
	return null

## z efetivo de um item de canvas (soma os z relativos dos ancestrais).
func absolute_z(item: Node) -> int:
	var z := 0
	var node := item
	while node is CanvasItem:
		z += node.z_index
		if not node.z_as_relative:
			break
		node = node.get_parent()
	return z

## Filho direto de `top` que contém `node` (define a ordem de desenho no mesmo z).
func branch_index(top: Node, node: Node) -> int:
	while node != null and node.get_parent() != top:
		node = node.get_parent()
	return node.get_index() if node != null else -1

## Tela de título: pássaros e borboletas do fundo ficam sob o logo, o menu e as janelas.
func fauna_behind_title_ui(menu: Node) -> void:
	var life: Node2D = menu.village.get("wildlife")
	check(life != null and not life.in_game(), "fauna do fundo do título está no modo de cenário")
	if life == null:
		return
	var controls: Array = menu.find_children("*", "Control", true, false).filter(func(c): return not menu.backdrop.is_ancestor_of(c))
	var lowest := 4096
	for control in controls: lowest = mini(lowest, absolute_z(control))
	var fauna_z := absolute_z(life)
	check(not controls.is_empty() and fauna_z <= lowest, "fauna do título não tem z acima da interface (%d ≤ %d)" % [fauna_z, lowest])
	var first_ui := 1 << 30
	for control in controls:
		if absolute_z(control) == fauna_z: first_ui = mini(first_ui, branch_index(menu, control))
	check(branch_index(menu, life) < first_ui, "no mesmo z, o fundo com a fauna é desenhado antes da interface")
	check(life.get_index() == menu.village.get_child_count() - 1, "fauna fica acima do cenário da vila no fundo")

func check(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ " + message)
	else:
		failures += 1
		printerr("  ✗ " + message)

func key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event

func plaque_title(overlay: Control) -> String:
	for label in overlay.find_children("*", "Label", true, false):
		if label.get_parent() is PanelContainer and label.get_parent().get_parent() is PanelContainer and label.get_parent().get_index() == 1:
			return label.text
	return ""

## Janelas do menu principal na moldura de madeira, opções compartilhadas e teclado.
func menu_windows() -> void:
	var game_state := root.get_node("GameState")
	var audio := root.get_node("AudioManager")
	# Nunca grava nas preferências reais do jogador.
	var original := {"volume": audio.music_volume, "enabled": audio.music_enabled, "sound": game_state.sound_enabled}
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._open_menu()
	await create_timer(0.7).timeout
	var windows := [["_options", "Opções"], ["_chapters", "Capítulos"], ["_help", "Como jogar"], ["_credits", "Créditos"], ["_story", "A história"]]
	for entry in windows:
		menu.call(entry[0])
		await process_frame
		var window: Control = menu.overlay
		check(is_instance_valid(window) and plaque_title(window) == entry[1], "%s abre na moldura com placa de título" % entry[1])
		check(window.find_children("*", "Button", true, false).any(func(b): return b.has_focus()), "%s abre com foco de teclado" % entry[1])
		menu._input(key(KEY_ESCAPE))
		check(not is_instance_valid(menu.overlay) and menu.play_button.has_focus(), "Esc fecha %s e devolve o foco" % entry[1])
		await create_timer(0.3).timeout
		check(not is_instance_valid(window), "%s some após a animação de saída" % entry[1])
	game_state.village_progress = {"task": {}}
	menu._new_game()
	await process_frame
	check(is_instance_valid(menu.overlay) and plaque_title(menu.overlay) == "Começar do zero?" and not game_state.transitioning, "Começar do zero? usa a moldura e não apaga nada")
	var actions: HBoxContainer = menu.overlay.get_meta("actions")
	check(actions.get_child_count() == 2 and actions.get_child(0).text == "Apagar e começar" and actions.get_child(0).has_focus(), "confirmação lado a lado com foco no primeiro botão")
	menu._close_overlay()
	game_state.village_progress = {}
	# Opções: mesmo componente da pausa.
	menu._options()
	await process_frame
	var options: OptionsPanel = menu.options_panel
	check(options != null and options.music_switch.has_focus(), "Opções abre com foco no interruptor da música")
	check(options.find_children("*", "Label", true, false).any(func(l): return l.text == "ÁUDIO") and options.find_children("*", "Label", true, false).any(func(l): return l.text == "TELA"), "Opções separa as seções Áudio e Tela")
	var actions_row: HBoxContainer = menu.overlay.get_meta("actions")
	check(actions_row.get_child_count() == 1 and actions_row.get_child(0).text == "Voltar", "Opções tem um único botão Voltar")
	audio.set_music_enabled(true)
	options.refresh()
	options.music_switch.pressed.emit()
	check(not audio.music_enabled and not EcoTheme.switch_on(options.music_switch), "interruptor desliga a música no AudioManager")
	options.music_switch.pressed.emit()
	check(audio.music_enabled and EcoTheme.switch_on(options.music_switch), "interruptor religa a música")
	options.save_effects = false
	var sound_before: bool = game_state.sound_enabled
	options.effects_switch.pressed.emit()
	check(game_state.sound_enabled != sound_before and EcoTheme.switch_on(options.effects_switch) == game_state.sound_enabled, "interruptor de efeitos altera GameState.sound_enabled")
	options.effects_switch.pressed.emit()
	options.music_slider.value = 55
	check(is_equal_approx(audio.music_volume, 0.55) and options.music_percent.text == "55%", "slider altera o volume e mostra a porcentagem")
	options.music_slider.grab_focus()
	menu._input(key(KEY_RIGHT))
	check(is_equal_approx(audio.music_volume, 0.6), "seta → sobe 5%")
	menu._input(key(KEY_LEFT))
	menu._input(key(KEY_LEFT))
	check(is_equal_approx(audio.music_volume, 0.5) and options.music_percent.text == "50%", "seta ← desce 5%")
	audio.music_volume = 1.0
	audio.load_settings()
	check(is_equal_approx(audio.music_volume, 0.5), "volume persiste nas preferências")
	var fullscreen := [false]
	options.fullscreen_probe = func() -> bool: return fullscreen[0]
	await process_frame
	check(not EcoTheme.switch_on(options.fullscreen_switch), "interruptor de tela cheia reflete janela em modo janela")
	fullscreen[0] = true # Simula o F11 tratado pelo GameState.
	await process_frame
	await process_frame
	check(EcoTheme.switch_on(options.fullscreen_switch), "F11 atualiza o interruptor de tela cheia")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	var solo := PauseMenu.new()
	root.add_child(solo)
	solo.setup({"chapter": "Teste", "objective": "Objetivo", "progress": [], "can_restart": false, "on_continue": func() -> void: pass, "on_menu": func() -> void: pass})
	await process_frame
	check(solo.options is OptionsPanel and solo.options.find_child("MusicVolume", true, false) is HSlider, "aba Opções da pausa usa o mesmo componente")
	solo.select_tab(2)
	check(solo.options.music_switch.has_focus(), "aba Opções foca o primeiro controle")
	solo.queue_free()
	await process_frame
	audio.music_volume = original.volume
	audio.music_enabled = original.enabled
	audio._update_bus(true)
	game_state.sound_enabled = original.sound

func inside(window: Control) -> bool:
	var owner := root.get_viewport().gui_get_focus_owner()
	return owner != null and window.is_ancestor_of(owner)

## Foco preso na janela: Tab circula, setas e cliques não alcançam o fundo.
func focus_trap_checks() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._open_menu()
	await create_timer(0.7).timeout
	menu._options()
	await process_frame
	var window: Control = menu.overlay
	var controls := EcoTheme.focusables(window)
	check(controls.size() >= 5 and controls[0] == menu.options_panel.music_switch, "Opções lista os controles da janela em ordem")
	controls.back().grab_focus()
	menu._input(key(KEY_TAB))
	check(controls[0].has_focus(), "Tab no último controle volta ao primeiro")
	var shift_tab := key(KEY_TAB)
	shift_tab.shift_pressed = true
	menu._input(shift_tab)
	check(controls.back().has_focus(), "Shift+Tab no primeiro controle vai ao último")
	for i in controls.size() + 2:
		menu._input(key(KEY_TAB))
		if not inside(window):
			break
	check(inside(window), "Tab repetido nunca sai da janela")
	var escaped := false
	for keycode in [KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP, KEY_UP, KEY_LEFT]:
		Input.parse_input_event(key(keycode))
		await process_frame
		await process_frame
		escaped = escaped or not inside(window)
	check(not escaped and not menu.play_button.has_focus(), "setas não levam o foco aos botões do fundo")
	menu.play_button.grab_focus()
	await process_frame
	await process_frame
	check(inside(window) and not menu.play_button.has_focus(), "foco forçado no fundo volta para a janela")
	menu._close_overlay()
	check(menu.play_button.has_focus(), "ao fechar, o foco volta ao menu")
	await process_frame
	check(menu.play_button.has_focus(), "janela fechando não prende mais o foco")
	menu._credits()
	await process_frame
	var only: Control = EcoTheme.focusables(menu.overlay)[0]
	menu._input(key(KEY_TAB))
	check(only.has_focus(), "janela com um botão mantém o foco nele com Tab")
	menu._close_overlay()
	menu.queue_free()
	await process_frame

func previews(menu) -> Array:
	var result: Array = []
	for card in (menu.overlay.get_meta("cards") as Control).get_children():
		result.append(card.find_child("Preview", true, false))
	return result

func settle_previews() -> void:
	for i in 4:
		await process_frame

## Prévias reais dos mapas: geradas uma vez, cacheadas, estados aplicados, sem mundo por quadro.
func chapter_preview_checks() -> void:
	var game_state := root.get_node("GameState")
	var old := {"e": game_state.exploration_completed, "r": game_state.restoration_completed, "v": game_state.village_progress.duplicate(true), "p": game_state.restoration_progress.duplicate(true)}
	ChapterPreview.cache.clear()
	ChapterPreview.render_count = 0
	game_state.exploration_completed = false
	game_state.restoration_completed = false
	game_state.village_progress = {"task": {"backpack": true}}
	game_state.restoration_progress = {}
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._open_menu()
	menu._chapters()
	await process_frame
	var list := previews(menu)
	check(list.size() == 3 and list[0] is ChapterPreview and list[1] is ChapterPreview and list[2] is ChapterPreview, "cada cartão (três capítulos) tem uma prévia do mapa")
	check(list[2].state == "locked", "Capítulo 3 bloqueado até concluir o 2")
	check(list[0].state == "progress" and list[0].objective != "", "Capítulo 1 em andamento mostra o objetivo atual")
	check(list[1].state == "locked" and list[1].map.material != null, "Capítulo 2 bloqueado usa a miniatura dessaturada")
	check(list[0].custom_minimum_size == Vector2(ChapterPreview.COMPACT_SIZE) + Vector2.ONE * ChapterPreview.BORDER * 2 and list[0].map.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "prévia mantém proporção e filtro nítido")
	await settle_previews()
	check(ChapterPreview.render_count == 3 and ChapterPreview.cache.has("vila:aberta:compacta") and ChapterPreview.cache.has("clareira:poluida:compacta") and ChapterPreview.cache.has("chuva:temporal:compacta"), "cada prévia renderiza o mundo uma vez e vai para o cache")
	check(menu.overlay.find_children("*", "SubViewport", true, false).is_empty() and menu.overlay.find_children("*", "VillageWorld", true, false).is_empty(), "depois do cache não sobra mundo nem viewport na janela")
	check(list[0].map.texture is ImageTexture and list[1].map.texture is ImageTexture, "prévias exibem a textura cacheada")
	check(not ChapterPreview.has_renderer() and list[1].map.texture.get_image().get_pixel(ChapterPreview.COMPACT_SIZE.x - 30, 10).is_equal_approx(Color("6c6447")), "sem renderer (headless) usa o esboço, sem SubViewport nem leitura de GPU")
	for i in 5:
		await process_frame
	check(ChapterPreview.render_count == 3, "nenhum redesenho do mundo por quadro")
	menu._close_overlay()
	await create_timer(0.3).timeout
	menu._chapters()
	await process_frame
	check(is_instance_valid(menu.overlay) and ChapterPreview.render_count == 3, "reabrir Capítulos reutiliza o cache")
	menu._input(key(KEY_ESCAPE))
	check(not is_instance_valid(menu.overlay), "Esc fecha a janela Capítulos")
	await create_timer(0.3).timeout
	game_state.exploration_completed = true
	game_state.village_progress = {}
	menu._chapters()
	await process_frame
	list = previews(menu)
	check(list[0].state == "done" and list[1].state == "new" and list[1].map.material == null, "Capítulo 1 concluído e Capítulo 2 liberado em cores vivas")
	await settle_previews()
	menu._close_overlay()
	await create_timer(0.3).timeout
	game_state.restoration_completed = true
	menu._chapters()
	await process_frame
	list = previews(menu)
	check(list[0].state == "done" and list[1].state == "done" and list[2].state == "new", "ambos concluídos mostram o selo e liberam o Capítulo 3")
	await settle_previews()
	check(ChapterPreview.cache.has("vila:concluida:compacta") and ChapterPreview.cache.has("clareira:limpa:compacta") and ChapterPreview.render_count == 5, "estado concluído usa o mapa recuperado (vila plantada, córrego limpo)")
	menu._close_overlay()
	menu.queue_free()
	await process_frame
	game_state.exploration_completed = old.e
	game_state.restoration_completed = old.r
	game_state.village_progress = old.v
	game_state.restoration_progress = old.p
