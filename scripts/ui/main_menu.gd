extends Control

func _ready() -> void:
	var background := TextureRect.new()
	background.texture = preload("res://assets/praca-tutorial.png")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.19, 0.12, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EcoTheme.panel())
	EcoTheme.place(panel, Rect2(90, 100, 470, 520))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	box.add_child(EcoTheme.label("ecoCITY", 64))
	box.add_child(EcoTheme.label("Planejar é cuidar.", 30))
	var intro := EcoTheme.label("VerdeVale cresceu. Agora precisa de um novo começo. Com a Lia, organize a coleta e transforme o bairro.", 21, EcoTheme.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(intro)
	var stars := GameState.get_stars(1)
	box.add_child(EcoTheme.label("Fase 1 · Tutorial de coleta" + (" · " + "★".repeat(stars) if stars > 0 else ""), 19))
	var play := EcoTheme.button("Jogar o tutorial", _on_play, true)
	box.add_child(play)
	box.add_child(EcoTheme.button("Sair", get_tree().quit))
	box.add_child(EcoTheme.label("Mouse para planejar · Sem limite de tempo", 16, EcoTheme.MUTED))
	play.grab_focus()

func _on_play() -> void:
	GameState.current_level = 1
	get_tree().change_scene_to_file("res://scenes/level.tscn")
