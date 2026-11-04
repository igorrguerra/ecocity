extends Node
## Progresso e preferências. Saves inválidos são ignorados sem impedir a abertura.

const SAVE_PATH := "user://save.json"
const LEVEL_COUNT := 5
var current_level := 1
var stars: Dictionary = {}
var sound_enabled := true
var exploration_completed := false

func _ready() -> void:
	load_game()

func is_unlocked(level: int) -> bool:
	return level >= 1 and level <= LEVEL_COUNT and (level == 1 or get_stars(level - 1) >= 1)

func get_stars(level: int) -> int:
	return int(stars.get(str(level), 0))

func record_result(level: int, earned: int) -> void:
	if level < 1 or level > LEVEL_COUNT or earned < 1 or earned > 3:
		return
	if earned > get_stars(level):
		stars[str(level)] = earned
		save_game()

func save_game() -> void:
	var temporary := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("Não foi possível salvar o progresso: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"stars": stars, "sound_enabled": sound_enabled, "exploration_completed": exploration_completed}))
	file.close()
	var result := DirAccess.rename_absolute(temporary, SAVE_PATH)
	if result != OK:
		push_warning("Não foi possível atualizar o save: " + error_string(result))

func load_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		_apply_save(JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)))

func _apply_save(data: Variant) -> void:
	stars.clear()
	sound_enabled = true
	exploration_completed = false
	if not data is Dictionary:
		return
	var raw: Variant = data.get("stars", {})
	if raw is Dictionary:
		for level in range(1, LEVEL_COUNT + 1):
			var value: Variant = raw.get(str(level), 0)
			if (value is int or value is float) and is_finite(float(value)):
				stars[str(level)] = clampi(int(value), 0, 3)
	if data.get("sound_enabled") is bool:
		sound_enabled = data["sound_enabled"]

	if data.get("exploration_completed") is bool:
		exploration_completed = data["exploration_completed"]

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()

func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
