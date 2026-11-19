extends SceneTree
## Folha de sprites das mudas: 4 espécies x (muda + 4 estágios de crescimento) x 6 variantes,
## ampliada 4x. Uso: godot --path . -s res://tests/capture_seedlings.gd -- <saida.png>
func _init() -> void:
	var out := "res://docs/previews/mudas/folha-mudas.png"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): out = args[0]
	var cell := WorldProps.SEEDLING_SIZE
	var columns := 6
	var rows: Array = []
	for species in RestorationTask.SPECIES:
		rows.append([species, "sown", 0.0])
		for step in WorldProps.GROWTH_STEPS:
			rows.append([species, "recovered", float(step) / (WorldProps.GROWTH_STEPS - 1)])
	var sheet := Image.create_empty(cell.x * columns, cell.y * rows.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("967653"))
	for r in rows.size():
		for v in columns:
			var tex := WorldProps.seedling_texture(rows[r][0], rows[r][1], rows[r][2], v)
			var img := tex.get_image()
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(v * cell.x, r * cell.y))
	sheet.resize(sheet.get_width() * 4, sheet.get_height() * 4, Image.INTERPOLATE_NEAREST)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	sheet.save_png(out)
	print("folha salva em ", out)
	quit()
