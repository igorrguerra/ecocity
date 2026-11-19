extends Node
## Progresso e preferências. Saves inválidos são ignorados sem impedir a abertura.

const SAVE_PATH := "user://save.json"
const TestStorage = preload("res://scripts/autoload/test_storage.gd")
var _save_path := SAVE_PATH
var _isolated_save := false
const LEVEL_COUNT := 5
var current_level := 1
var stars: Dictionary = {}
var sound_enabled := true
var exploration_completed := false
var restoration_completed := false
var return_to_village := false
var show_village_intro := false
var restoration_progress: Dictionary = {}
var village_progress: Dictionary = {}

func _init() -> void:
	_isolated_save = TestStorage.is_test_run()
	if _isolated_save:
		_save_path = TestStorage.unique_path("save", ".json")

func _exit_tree() -> void:
	if _isolated_save:
		for path in [_save_path, _save_path + ".tmp"]:
			if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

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
	var temporary := _save_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("Não foi possível salvar o progresso: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"stars": stars, "sound_enabled": sound_enabled, "exploration_completed": exploration_completed, "restoration_completed": restoration_completed, "restoration_progress": restoration_progress, "village_progress": village_progress}))
	file.close()
	var result := DirAccess.rename_absolute(temporary, _save_path)
	if result != OK:
		push_warning("Não foi possível atualizar o save: " + error_string(result))

func load_game() -> void:
	if FileAccess.file_exists(_save_path):
		_apply_save(JSON.parse_string(FileAccess.get_file_as_string(_save_path)))

func _apply_save(data: Variant) -> void:
	stars.clear()
	sound_enabled = true
	exploration_completed = false
	restoration_completed = false
	restoration_progress = {}
	village_progress = {}
	if not data is Dictionary:
		return
	if data.get("village_progress") is Dictionary: village_progress = data.village_progress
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

	if data.get("restoration_completed") is bool:
		restoration_completed = data.restoration_completed and exploration_completed
	if data.get("restoration_progress") is Dictionary and exploration_completed:
		restoration_progress = data.restoration_progress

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

var transitioning := false

func enter_village() -> void:
	enter_chapter(2 if exploration_completed else 1, false, not exploration_completed and village_progress.is_empty())

func enter_chapter(chapter: int, returning: bool = false, new_game: bool = false) -> void:
	if chapter == 2 and not exploration_completed:
		return
	if transitioning:
		return
	transitioning = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var curtain := ColorRect.new()
	curtain.color = Color(0.04, 0.07, 0.06, 0)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(curtain)
	var fade := create_tween()
	fade.tween_property(curtain, "color:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	await fade.finished
	current_level = chapter
	return_to_village = returning
	show_village_intro = chapter == 1 and new_game
	var scene_path := "res://scenes/restoration.tscn" if chapter == 2 else "res://scenes/exploration.tscn"
	var error := get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	fade = create_tween()
	fade.tween_property(curtain, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	await fade.finished
	layer.queue_free()
	transitioning = false
	if error != OK:
		show_village_intro = false
		push_error("Não foi possível abrir a vila: " + error_string(error))
