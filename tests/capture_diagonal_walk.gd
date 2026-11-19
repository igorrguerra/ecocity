extends SceneTree
## Reproduz a caminhada diagonal em cena real (vila e clareira) simulando teclas seguradas
## e salva tiras de quadros do jogo em docs/previews/animacao/diagonal-fix-<rótulo>-*.png.
## Sessão gráfica:  Godot --path . -s res://tests/capture_diagonal_walk.gd -- depois
## Cada linha: segura a diagonal ~1 s, solta uma das teclas um quadro antes da outra e para.
## Também imprime, quadro a quadro, facing, passo, posição de desenho e direção da Lia.
const OUT := "res://docs/previews/animacao/"
const STEP := 1.0 / 60.0
const CROP := Vector2i(176, 150)
const EVERY := 3
const SEQUENCES := [
	["W+D", Vector2(1, -1), Vector2(1, 0)],
	["S+A", Vector2(-1, 1), Vector2(0, 1)],
	["W+A", Vector2(-1, -1), Vector2(0, -1)],
	["S+D", Vector2(1, 1), Vector2(1, 0)],
]

func _init() -> void: call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var label: String = args[0] if not args.is_empty() else "atual"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for scene_name in ["exploration", "restoration"]:
		var scene = load("res://scenes/%s.tscn" % scene_name).instantiate()
		scene.persist_progress = false
		root.add_child(scene)
		scene.set_process(false)
		await process_frame
		if scene.cutscene != null and scene.cutscene.active:
			scene.cutscene.skip()
		scene._abort_dialogue()
		var start: Vector2 = Vector2(420, 470) if scene_name == "exploration" else Vector2(600, 600)
		var rows := []
		var flips := 0
		var lia_flips := 0
		var fractional := 0
		for sequence in SEQUENCES:
			scene.player_position = start
			scene.lia_position = start + Vector2(-70, -40)
			scene.lia_facing_override = Vector2.ZERO
			scene.walk_time = 0.0
			scene.facing = Vector2.DOWN
			scene._process(0)
			var cells := []
			var last_facing: Vector2 = scene.facing
			var last_lia: Vector2 = scene.last_lia_facing
			var log := []
			for frame in range(84):
				var input: Vector2 = sequence[1] if frame < 60 else sequence[2] if frame == 60 else Vector2.ZERO
				scene.move_override = input
				scene._process(STEP)
				if scene.facing != last_facing:
					flips += 1
					last_facing = scene.facing
				if scene.last_lia_facing != last_lia:
					lia_flips += 1
					last_lia = scene.last_lia_facing
				if scene.player_visual.position != scene.player_visual.position.round() or scene.camera.position != scene.camera.position.round():
					fractional += 1
				log.append("%d:%s f=%s s=%d" % [frame, str(input), str(scene.facing), scene.last_player_frame])
				await process_frame
				await RenderingServer.frame_post_draw
				if frame % EVERY == 0 or frame >= 58 and frame <= 64:
					var image := root.get_texture().get_image()
					var visible := root.get_visible_rect().size
					var screen: Vector2 = scene.player_visual.get_global_transform_with_canvas().origin * (Vector2(image.get_size()) / visible)
					var rect := Rect2i(Vector2i(screen) - Vector2i(CROP.x / 2, CROP.y - 30), CROP)
					rect = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
					cells.append(image.get_region(rect))
			print("%s %s: %s" % [scene_name, sequence[0], ", ".join(log.slice(56, 70))])
			rows.append(cells)
		scene.move_override = Vector2.INF
		print("%s: trocas de facing=%d  trocas da Lia=%d  quadros com posição fracionária=%d" % [scene_name, flips, lia_flips, fractional])
		var columns := 0
		for cells in rows: columns = maxi(columns, cells.size())
		var strip := Image.create(CROP.x * columns, CROP.y * rows.size(), false, Image.FORMAT_RGBA8)
		strip.fill(Color("1d2b25"))
		for r in rows.size():
			for c in rows[r].size():
				var cell: Image = rows[r][c]
				cell.convert(Image.FORMAT_RGBA8)
				strip.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(c * CROP.x, r * CROP.y))
		strip.resize(strip.get_width() * 2, strip.get_height() * 2, Image.INTERPOLATE_NEAREST)
		strip.save_png(ProjectSettings.globalize_path(OUT + "diagonal-fix-%s-%s.png" % [label, "vila" if scene_name == "exploration" else "clareira"]))
		scene.queue_free()
		await process_frame
	quit()
