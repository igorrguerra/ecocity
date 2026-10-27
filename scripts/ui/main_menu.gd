extends Control
## Menu principal provisório (Jogar / Sair). Telas finais: tarefa do Vinni, arte do Pedro.


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "EcoCity"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color("2e7d4f"))
	box.add_child(title)

	var play := Button.new()
	play.text = "Jogar"
	play.pressed.connect(_on_play)
	box.add_child(play)

	var quit := Button.new()
	quit.text = "Sair"
	quit.pressed.connect(get_tree().quit)
	box.add_child(quit)

	play.grab_focus()


func _on_play() -> void:
	GameState.current_level = 1
	get_tree().change_scene_to_file("res://scenes/level.tscn")
