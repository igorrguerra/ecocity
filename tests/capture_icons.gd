extends SceneTree
## Folha de ícones do HUD (antes/depois) ampliada 4x. Rode com janela FORA da tela:
## godot --path . --position -10000,-10000 -s res://tests/capture_icons.gd -- <hud_icons_antigo.gd> <saida.png>
## O ícone antigo vem de uma cópia do hud_icons.gd anterior (git show <commit>:scripts/ui/hud_icons.gd).
const ENTRIES := [
	["Lia / conversar", "lia", "lia"], ["Tábuas", "planks", "planks"], ["Apoios / inspeção", "inspect", "inspect"],
	["Oficina", "tools", "tools"], ["Painel do rio", "plan", "bridge"], ["Viveiro", "nursery", "nursery"],
	["Canteiro / plantar", "garden", "garden"], ["Regar", "can", "can"], ["Encher regador", "water", "tap"],
	["Amostras", "sample", "sample"], ["Tiras de teste", "strips", "strips"], ["Registro", "valve", "valve"],
	["Barreiras", "barrier", "barrier"], ["Cisterna", "tools", "cistern"], ["Resíduos", "debris", "debris"],
	["Saída da oficina", "flag", "exit"],
]
const COLUMNS := 8
const CELL := Vector2(150, 236)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var source := FileAccess.get_file_as_string(args[0]).replace("class_name HudIcons", "")
	var legacy := GDScript.new()
	legacy.source_code = source
	legacy.reload()
	var size := Vector2i(int(CELL.x * COLUMNS) + 20, int(CELL.y * 2) + 60)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = size
	var sheet := Control.new()
	sheet.size = Vector2(size)
	sheet.draw.connect(func() -> void:
		sheet.draw_rect(Rect2(Vector2.ZERO, sheet.size), EcoTheme.PARCHMENT)
		sheet.draw_string(EcoTheme.DISPLAY, Vector2(14, 30), "Ícones do alvo — antes (cima) e depois (baixo), 4x", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, EcoTheme.BROWN_INK)
		for i in ENTRIES.size():
			var entry: Array = ENTRIES[i]
			var cell := Vector2(10 + (i % COLUMNS) * CELL.x, 46 + (i / COLUMNS) * CELL.y)
			sheet.draw_rect(Rect2(cell + Vector2(4, 4), CELL - Vector2(8, 8)), EcoTheme.PARCHMENT_PAGE)
			sheet.draw_string(EcoTheme.DISPLAY, cell + Vector2(10, 24), entry[0], HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 16, 14, EcoTheme.BROWN_INK)
			legacy.draw(sheet, entry[1], cell + Vector2(39, 36), 4.0)
			sheet.draw_rect(Rect2(cell + Vector2(12, 118), Vector2(CELL.x - 24, 1)), EcoTheme.BROWN_MUTED)
			HudIcons.draw(sheet, entry[2], cell + Vector2(35, 126), 4.0)
			sheet.draw_string(EcoTheme.FONT, cell + Vector2(10, CELL.y - 12), HudIcons.label_for(entry[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, EcoTheme.BROWN_MUTED))
	root.add_child(sheet)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1])
	print("folha: ", args[1])
	quit()
