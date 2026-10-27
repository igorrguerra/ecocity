extends Node
## Estado global (autoload GameState): fase atual, estrelas por fase e save local.

const SAVE_PATH := "user://save.json"
const LEVEL_COUNT := 5

var current_level := 1
var stars: Dictionary = {}  # "1" -> 0..3


func _ready() -> void:
	load_game()


func is_unlocked(level: int) -> bool:
	return level == 1 or get_stars(level - 1) >= 1


func get_stars(level: int) -> int:
	return int(stars.get(str(level), 0))


func record_result(level: int, earned: int) -> void:
	if earned > get_stars(level):
		stars[str(level)] = earned
		save_game()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"stars": stars}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) == TYPE_DICTIONARY:
		stars = data.get("stars", {})
