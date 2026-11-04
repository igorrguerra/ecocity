extends SceneTree
var failures := 0
func _init() -> void:
	check(CharacterArt.LIA_SHEET.get_size() == Vector2(96, 192), "spritesheet normalizada possui 96×192 pixels")
	for character in ["lia", "carlos"]:
		for expression in ["happy", "worried", "thinking"]:
			var texture := CharacterArt.portrait(character, expression)
			check(texture != null and texture.get_width() == 1024 and texture.get_height() == 1024, "%s / %s: retrato válido" % [character, expression])
	check(CharacterArt.portrait("lia", "worried") != CharacterArt.portrait("lia", "thinking"), "expressões usam imagens diferentes")
	var expected := {Vector2.DOWN: 0, Vector2.LEFT: 48, Vector2.RIGHT: 96, Vector2.UP: 144}
	var image := CharacterArt.LIA_SHEET.get_image()
	for direction in expected:
		var region := CharacterArt.frame_region(direction)
		check(region == Rect2(32, expected[direction], 32, 48), "pose neutra da direção " + str(direction))
		for step in range(4):
			var cell := CharacterArt.frame_region(direction, step)
			check(Rect2(0, 0, 96, 192).encloses(cell) and image.get_region(Rect2i(cell)).get_used_rect().has_area(), "quadro legível dentro da grade: %s / %d" % [direction, step])
	check(CharacterArt.frame_region(Vector2.LEFT, -1).position.y != CharacterArt.frame_region(Vector2.RIGHT, -1).position.y, "esquerda e direita não estão invertidas")
	print("ASSETS DOS PERSONAGENS: %d falha(s)" % failures)
	quit(failures)
func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)
