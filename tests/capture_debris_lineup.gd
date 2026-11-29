extends SceneTree
## Folha com os seis depósitos de resíduos lado a lado, ampliados 4x (não roda nos testes).
## Ordem: lata, bobina, tubos (em cima); deposito, encosta, trilha (embaixo).
## Monta só imagens na CPU, então funciona com --headless.
## Uso: godot --headless --path . -s res://tests/capture_debris_lineup.gd -- <nome.png> [script_alternativo.gd]
## Salva em docs/previews/residuos/<nome.png>. O script alternativo (uma cópia antiga de
## world_props.gd sem class_name) serve para gerar a folha "antes".
const IDS := ["lata", "bobina", "tubos", "deposito", "encosta", "trilha"]
const GRASS := Color("6f9a4e")
const SCALE := 4
const CELL := Vector2i(104, 72)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var file_name: String = args[0] if args.size() > 0 else "variedade-lado-a-lado.png"
	var source = WorldProps
	if args.size() > 1: source = load(args[1])
	var sheet := Image.create_empty(CELL.x * 3 * SCALE, CELL.y * 2 * SCALE, false, Image.FORMAT_RGBA8)
	for i in IDS.size():
		var image: Image = source.debris_texture(IDS[i]).get_image()
		var tile := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
		tile.fill(GRASS)
		for y in CELL.y:
			for x in CELL.x:
				var d := Vector2((x - 52) / 42.0, (y - 48) / 9.0).length()
				if d < 1.0: tile.set_pixel(x, y, GRASS.darkened(0.28 * (1.0 - d)))
		tile.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(2, 2))
		tile.resize(CELL.x * SCALE, CELL.y * SCALE, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i((i % 3) * CELL.x, (i / 3) * CELL.y) * SCALE)
	var out := ProjectSettings.globalize_path("res://docs/previews/residuos")
	DirAccess.make_dir_recursive_absolute(out)
	sheet.save_png(out.path_join(file_name))
	quit()

