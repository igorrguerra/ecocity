class_name OptionsPanel
extends VBoxContainer
## Opções compartilhadas pela aba Opções da pausa e pela janela Opções do menu principal.
## Seções Áudio e Tela; cada linha tem rótulo à esquerda e controle à direita.

var music_switch: Button
var music_slider: HSlider
var music_percent: Label
var ambience_slider: HSlider
var ambience_percent: Label
var effects_switch: Button
var fullscreen_switch: Button
var save_effects := true
## Lê o estado real da janela; os testes podem trocar por um Callable falso.
var fullscreen_probe: Callable

func _init() -> void:
	add_theme_constant_override("separation", 10)

func _ready() -> void:
	if fullscreen_probe.is_null():
		fullscreen_probe = func() -> bool: return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_build()

func _audio() -> Node:
	return get_node("/root/AudioManager")

func _game() -> Node:
	return get_node("/root/GameState")

func _build() -> void:
	var audio := _audio()
	add_child(EcoTheme.section_header("Áudio"))
	music_switch = EcoTheme.wood_switch(audio.music_enabled)
	music_switch.name = "MusicEnabled"
	music_switch.pressed.connect(_toggle_music)
	add_child(EcoTheme.option_row("Música", music_switch))
	var volume := HBoxContainer.new()
	volume.add_theme_constant_override("separation", 10)
	music_slider = EcoTheme.wood_slider(roundf(audio.music_volume * 100))
	music_slider.name = "MusicVolume"
	music_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	music_slider.value_changed.connect(_on_volume)
	volume.add_child(music_slider)
	music_percent = EcoTheme.label("", 18, EcoTheme.BROWN_INK)
	music_percent.add_theme_font_override("font", EcoTheme.DISPLAY)
	music_percent.custom_minimum_size.x = 52
	music_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume.add_child(music_percent)
	add_child(EcoTheme.option_row("Volume da música", volume, "← → ajustam de 5 em 5"))
	var ambience := HBoxContainer.new()
	ambience.add_theme_constant_override("separation", 10)
	ambience_slider = EcoTheme.wood_slider(roundf(audio.ambience_volume * 100))
	ambience_slider.name = "AmbienceVolume"
	ambience_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ambience_slider.value_changed.connect(_on_ambience_volume)
	ambience.add_child(ambience_slider)
	ambience_percent = EcoTheme.label("", 18, EcoTheme.BROWN_INK)
	ambience_percent.add_theme_font_override("font", EcoTheme.DISPLAY)
	ambience_percent.custom_minimum_size.x = 52
	ambience_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ambience.add_child(ambience_percent)
	add_child(EcoTheme.option_row("Volume do ambiente", ambience, "Chuva e sons do clima"))
	effects_switch = EcoTheme.wood_switch(_game().sound_enabled)
	effects_switch.name = "SoundEffects"
	effects_switch.pressed.connect(_toggle_effects)
	add_child(EcoTheme.option_row("Efeitos sonoros", effects_switch, "Interface, interação e ambiente"))
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	add_child(gap)
	add_child(EcoTheme.section_header("Tela"))
	fullscreen_switch = EcoTheme.wood_switch(false)
	fullscreen_switch.name = "Fullscreen"
	fullscreen_switch.pressed.connect(_toggle_fullscreen)
	add_child(EcoTheme.option_row("Tela cheia", fullscreen_switch, "Atalho: F11 ou Alt+Enter"))
	add_child(ObjectiveArrow.option_row())
	refresh()

## Sincroniza os controles com AudioManager, GameState e a janela.
func refresh() -> void:
	var audio := _audio()
	EcoTheme.set_switch(music_switch, audio.music_enabled)
	music_slider.set_value_no_signal(roundf(audio.music_volume * 100))
	music_percent.text = "%d%%" % roundi(music_slider.value)
	ambience_slider.set_value_no_signal(roundf(audio.ambience_volume * 100))
	ambience_percent.text = "%d%%" % roundi(ambience_slider.value)
	EcoTheme.set_switch(effects_switch, _game().sound_enabled)
	EcoTheme.set_switch(fullscreen_switch, is_fullscreen())

func is_fullscreen() -> bool:
	return bool(fullscreen_probe.call()) if fullscreen_probe.is_valid() else false

func _process(_delta: float) -> void:
	# F11 é tratado pelo GameState; o interruptor acompanha o estado real da janela.
	if is_instance_valid(fullscreen_switch) and EcoTheme.switch_on(fullscreen_switch) != is_fullscreen():
		EcoTheme.set_switch(fullscreen_switch, is_fullscreen())

func _toggle_music() -> void:
	var audio := _audio()
	audio.set_music_enabled(not audio.music_enabled)
	EcoTheme.set_switch(music_switch, audio.music_enabled)

func _on_volume(value: float) -> void:
	_audio().set_music_volume(value / 100.0)
	music_percent.text = "%d%%" % roundi(value)

func _on_ambience_volume(value: float) -> void:
	_audio().set_ambience_volume(value / 100.0)
	ambience_percent.text = "%d%%" % roundi(value)

func _toggle_effects() -> void:
	var game := _game()
	game.sound_enabled = not game.sound_enabled
	if save_effects:
		game.save_game()
	EcoTheme.set_switch(effects_switch, game.sound_enabled)

func _toggle_fullscreen() -> void:
	_game().toggle_fullscreen()
	EcoTheme.set_switch(fullscreen_switch, is_fullscreen())

func first_control() -> Control:
	return music_switch

## ←/→ no slider em foco ajustam de 5 em 5. Devolve true quando a tecla foi usada.
func handle_key(event: InputEventKey) -> bool:
	for slider in [music_slider, ambience_slider]:
		if slider != null and slider.has_focus() and event.keycode in [KEY_LEFT, KEY_RIGHT]:
			slider.value += -slider.step if event.keycode == KEY_LEFT else slider.step
			return true
	return false
