extends SceneTree
var failures := 0
func _init() -> void:
	check(CharacterArt.LIA_SHEET.get_size() == Vector2(96, 192), "spritesheet original da Lia preservada (96×192)")
	check(CharacterArt.PLAYER_SHEET.get_size() == Vector2(96, 192), "spritesheet original do jogador preservada (96×192)")
	for character in ["lia", "carlos"]:
		for expression in ["happy", "worried", "thinking"]:
			var texture := CharacterArt.portrait(character, expression)
			check(texture != null and texture.get_width() == texture.get_height() and texture.get_width() >= 1024 and texture.get_image().get_pixel(0, 0).a == 0.0, "%s / %s: retrato válido" % [character, expression])
	check(CharacterArt.portrait("lia", "worried") != CharacterArt.portrait("lia", "thinking"), "expressões usam imagens diferentes")
	for sheet in [CharacterArt.PLAYER_WALK, CharacterArt.PLAYER_WALK_BARE, CharacterArt.LIA_WALK]:
		check(sheet.get_size() == Vector2(160, 384), "caminhada 5 × 8 quadros de 32×48: " + sheet.resource_path.get_file())
	for sheet in [CharacterArt.PLAYER_ACTIONS, CharacterArt.PLAYER_ACTIONS_BARE]:
		check(sheet.get_size() == Vector2(32 * CharacterArt.ACTION_COLUMNS.size(), 192), "ações %d × 4 quadros: %s" % [CharacterArt.ACTION_COLUMNS.size(), sheet.resource_path.get_file()])
	check(CharacterArt.player_texture(true) == CharacterArt.PLAYER_WALK, "equipar mochila usa a caminhada com mochila")
	check(CharacterArt.player_texture(false) == CharacterArt.PLAYER_WALK_BARE, "sem equipamento usa a caminhada sem mochila")
	check(CharacterArt.player_texture(false).get_image().get_data() != CharacterArt.PLAYER_WALK.get_image().get_data(), "versão sem mochila tem pixels diferentes")
	check(CharacterArt.action_texture(false).get_image().get_data() != CharacterArt.action_texture(true).get_image().get_data(), "ações sem mochila também removem a mochila")
	check(CharacterArt.legacy_player_texture(false).get_image().get_data() != CharacterArt.PLAYER_SHEET.get_image().get_data(), "remoção antiga da mochila continua funcionando")

	# 8 direções: cada uma escolhe sua própria linha, e cada quadro é único.
	var directions := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var rows := {}
	for direction in directions:
		rows[CharacterArt.frame_region(direction).position.y] = true
		check(CharacterArt.facing8(direction.normalized() * 3.0) == direction, "facing8 preserva a direção " + str(direction))
	check(rows.size() == 8, "as 8 direções escolhem linhas distintas")
	check(CharacterArt.facing8(Vector2(1, 0.3)) == Vector2.RIGHT and CharacterArt.facing8(Vector2(1, 0.8)) == Vector2(1, 1), "setores de 45° para direções intermediárias")
	check(CharacterArt.cardinal(Vector2(1, 1)) == Vector2.DOWN or CharacterArt.cardinal(Vector2(1, 1)) == Vector2.RIGHT, "diagonal deriva um eixo dominante")
	check(CharacterArt.cardinal(Vector2(-3, 1)) == Vector2.LEFT and CharacterArt.cardinal(Vector2(1, -3)) == Vector2.UP, "eixo dominante correto")
	for sheet in [CharacterArt.PLAYER_WALK, CharacterArt.LIA_WALK]:
		var image: Image = sheet.get_image()
		var seen := {}
		var aligned := true
		for direction in directions:
			for step in range(-1, 4):
				var region := Rect2i(CharacterArt.frame_region(direction, step))
				var cell := image.get_region(region)
				var bounds := cell.get_used_rect()
				aligned = aligned and bounds.end.y == 47 and bounds.position.x > 0 and bounds.end.x < 32
				seen[cell.get_data()] = true
		check(aligned, "pés na linha 46 e margem livre nos 40 quadros de " + sheet.resource_path.get_file())
		check(seen.size() == 40, "40 quadros distintos (8 direções × parado + 4 passos) em " + sheet.resource_path.get_file())
		for direction in directions:
			var a := image.get_region(Rect2i(CharacterArt.frame_region(direction, 1)))
			var b := image.get_region(Rect2i(CharacterArt.frame_region(direction, 3)))
			check(a.get_used_rect().position.y == b.get_used_rect().position.y and a.get_used_rect().position.y + 1 == image.get_region(Rect2i(CharacterArt.frame_region(direction, 0))).get_used_rect().position.y, "passagens sobem 1 px em relação ao contato: %s / %s" % [sheet.resource_path.get_file(), direction])

	# Diagonais na linha certa: baixo-* mostra o rosto (como baixo), cima-* mostra as costas (como cima).
	for sheet in [CharacterArt.PLAYER_WALK, CharacterArt.PLAYER_WALK_BARE, CharacterArt.LIA_WALK]:
		var image: Image = sheet.get_image()
		var face_down := _face_pixels(image, Vector2.DOWN)
		var face_up := _face_pixels(image, Vector2.UP)
		check(face_down > face_up * 3, "%s: vista de baixo mostra o rosto (%d px de pele) e de cima não (%d)" % [sheet.resource_path.get_file(), face_down, face_up])
		for diagonal in [Vector2(-1, 1), Vector2(1, 1)]:
			check(_face_pixels(image, diagonal) > face_down * 0.6, "%s: %s mostra o rosto" % [sheet.resource_path.get_file(), diagonal])
		for diagonal in [Vector2(-1, -1), Vector2(1, -1)]:
			check(_face_pixels(image, diagonal) < face_down * 0.35, "%s: %s mostra as costas" % [sheet.resource_path.get_file(), diagonal])
	check(CharacterArt.facing8_sticky(Vector2(1, 0.5), Vector2(1, 0)) == Vector2(1, 0) and CharacterArt.facing8_sticky(Vector2(1, 0.5), Vector2(1, 1)) == Vector2(1, 1), "histerese: perto da fronteira mantém o setor atual")
	check(CharacterArt.facing8_sticky(Vector2(0, 1), Vector2(1, 0)) == Vector2.DOWN, "histerese não impede virar de verdade")

	# Ações: quadros desenhados (sem 'mão' extra) e mãos dentro da célula.
	var actions: Image = CharacterArt.PLAYER_ACTIONS.get_image()
	for direction in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		for frame in CharacterArt.ACTION_COLUMNS:
			var cell := actions.get_region(Rect2i(CharacterArt.action_region(direction, frame)))
			var hand := CharacterArt.action_hand(direction, frame) + CharacterArt.FOOT
			check(cell.get_used_rect().end.y == 47 and Rect2(0, 0, 32, 48).has_point(hand), "ação %s / %s com pé no chão e mão na célula" % [frame, direction])
	check(CharacterArt.action_region(Vector2(1, 1), "pickup_1") == CharacterArt.action_region(CharacterArt.cardinal(Vector2(1, 1)), "pickup_1"), "ação na diagonal usa o eixo dominante")
	var crouch := actions.get_region(Rect2i(CharacterArt.action_region(Vector2.RIGHT, "pickup_1"))).get_used_rect()
	var stand := actions.get_region(Rect2i(CharacterArt.action_region(Vector2.RIGHT, "pickup_3"))).get_used_rect()
	check(crouch.position.y >= stand.position.y + 4, "agachar abaixa o corpo de verdade")
	check(CharacterArt.action_hand(Vector2.RIGHT, "pickup_1").y > CharacterArt.action_hand(Vector2.RIGHT, "pickup_3").y + 8, "no agachamento a mão chega ao chão; ao levantar sobe junto ao corpo")
	print("ASSETS DOS PERSONAGENS: %d falha(s)" % failures)
	quit(failures)
## Pixels de pele (rosto/mãos) na cabeça do quadro parado de uma direção.
func _face_pixels(image: Image, direction: Vector2) -> int:
	var region := Rect2i(CharacterArt.frame_region(direction))
	var count := 0
	for y in range(8, 24):
		for x in range(region.size.x):
			var c := image.get_pixel(region.position.x + x, region.position.y + y)
			if c.a > 0.5 and c.r8 > 200 and c.g8 > 120 and c.g8 < 190 and c.b8 > 60 and c.b8 < 130:
				count += 1
	return count

func check(condition: bool, text: String) -> void:
	if condition:
		print("  ✓ " + text)
	else:
		failures += 1
		printerr("  ✗ " + text)
