class_name LevelLoader
extends RefCounted
## Lê as fases de data/levels/faseN.json (formato em data/levels/README.md).

const LEVELS_DIR := "res://data/levels/"


static func load_level(number: int) -> Dictionary:
	var path := LEVELS_DIR + "fase%d.json" % number
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Fase não encontrada: " + path)
		return {}
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("JSON inválido: " + path)
		return {}
	return data
