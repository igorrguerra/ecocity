extends SceneTree
## Tiras ANTES/DEPOIS de cada interação do jogador em docs/previews/animacao/interacoes-*.png
## (ampliadas 4× com nearest; linhas: direita, esquerda, baixo, cima; 10 instantes do gesto)
## e a fonte dos GIFs (24 quadros olhando para a direita) que tests/make_interaction_gifs.py monta.
## "Antes" usa tests/preview_previous_action.gd (cópia do desenho anterior) com o kind antigo.
## Precisa de renderização; rode fora da tela:
##   Godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_interactions.gd
const Previous = preload("res://tests/preview_previous_action.gd")
const OUT := "res://docs/previews/animacao/"
const CELL := Vector2(80, 80)
const FOOT := Vector2(40, 62)
const SCALE := 4
const SAMPLES := 10
const GIF_FRAMES := 24
const GRASS := Color("a9c79b")
const WATER := Color("6f9fa6")
## nome do arquivo: [kind novo, kind usado antes]
const ACTIONS := {
	"pickup": ["pickup", "pickup"],
	"salvage": ["salvage", "salvage"],
	"barrier": ["barrier", "barrier"],
	"inspect": ["inspect", "inspect"],
	"repair-bancada": ["repair", "repair"],
	"valve": ["valve", "repair"],
	"filter": ["filter", "repair"],
	"dig": ["dig", "dig"],
	"plant": ["plant", "plant"],
	"water": ["water", "water"],
	"fill": ["fill", "water"],
	"sample": ["sample", "inspect"],
}
const FACINGS := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]

func _init() -> void: call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://gif-src"))
	for name in ACTIONS:
		var kind: String = ACTIONS[name][0]
		var old_kind: String = ACTIONS[name][1]
		var before := []
		var after := []
		for facing in FACINGS:
			var row_before := []
			var row_after := []
			for i in SAMPLES:
				var g := lerpf(0.02, 0.98, float(i) / (SAMPLES - 1))
				row_before.append(_cell.bind(old_kind, facing, g, true))
				row_after.append(_cell.bind(kind, facing, g, false))
			before.append(row_before)
			after.append(row_after)
		await _save([before[0], before[2]], OUT + "interacoes-%s-antes.png" % name)
		await _save(after, OUT + "interacoes-%s-depois.png" % name)
		await _save([before[0], after[0], before[2], after[2]], OUT + "interacoes-%s-antes-depois.png" % name)
		var gif := []
		for i in GIF_FRAMES:
			gif.append(_cell.bind(kind, Vector2.RIGHT, float(i) / (GIF_FRAMES - 1), false))
		await _save([gif], "user://gif-src/%s.png" % name)
	print("pasta dos quadros dos GIFs: ", ProjectSettings.globalize_path("user://gif-src"))
	quit()

func _save(rows: Array, path: String) -> void:
	var columns: int = rows[0].size()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(int(CELL.x) * columns, int(CELL.y) * rows.size())
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	var back := ColorRect.new()
	back.color = GRASS
	back.size = Vector2(viewport.size)
	viewport.add_child(back)
	for r in rows.size():
		for c in columns:
			var node := Node2D.new()
			node.position = Vector2(c, r) * CELL + FOOT
			node.draw.connect(rows[r][c].bind(node))
			viewport.add_child(node)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.resize(image.get_width() * SCALE, image.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	image.save_png(ProjectSettings.globalize_path(path))
	print("salvo ", path.get_file())
	viewport.queue_free()

static func _target_for(kind: String, facing: Vector2) -> Vector2:
	return -FieldAction.stand_point(kind, Vector2.ZERO, facing)

## Cenário mínimo do alvo: água para barreira/amostra, monte de resíduos, tábuas, bancada.
static func _scenery(canvas: CanvasItem, kind: String, target: Vector2, facing: Vector2, show_item: bool) -> void:
	if kind in ["barrier", "sample"]:
		var water := Rect2(target + Vector2(-4, -6), Vector2(40, 12)) if facing.x > 0 else Rect2(target + Vector2(-36, -6), Vector2(40, 12)) if facing.x < 0 else Rect2(target + Vector2(-20, -3), Vector2(40, 13)) if facing.y > 0 else Rect2(target + Vector2(-20, -34), Vector2(40, 14))
		canvas.draw_rect(water, WATER)
		canvas.draw_rect(Rect2(water.position, Vector2(water.size.x, 1)), Color("d6eef0"))
	elif kind == "repair":
		var bench := Rect2(target + Vector2(-9, -8), Vector2(18, 10))
		canvas.draw_rect(bench.grow(1), Color("3a2414"))
		canvas.draw_rect(bench, Color("94623a"))
		canvas.draw_rect(Rect2(bench.position, Vector2(bench.size.x, 2)), Color("c38f58"))
	if show_item and kind == "pickup":
		WorldProps.draw_planks(canvas, target)
	elif show_item and kind == "salvage":
		canvas.draw_set_transform(target, 0.0, Vector2(0.5, 0.5))
		WorldProps.draw_debris(canvas, "lata")
		canvas.draw_set_transform(Vector2.ZERO)

func _cell(canvas: CanvasItem, kind: String, facing: Vector2, g: float, legacy: bool) -> void:
	var action = Previous.new() if legacy else FieldAction.new()
	action.actor = Vector2.ZERO
	action.start(kind, _target_for(kind, facing), Callable())
	action.elapsed = action.lead + g * action.gesture
	var lifted: bool = action.item_lifted()
	_scenery(canvas, kind, action.target, facing, not lifted)
	action.draw(canvas, true, facing)
