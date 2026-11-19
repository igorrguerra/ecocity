extends SceneTree
## Gera as tiras ANTES/DEPOIS das animações em docs/previews/animacao/ (ampliadas 4× com nearest).
## (bind encadeado: o nó entra como primeiro argumento.)
## Precisa de sessão gráfica:  Godot --path . -s res://tests/capture_animation_strips.gd
## "Antes" usa a cópia do desenho antigo (tests/preview_legacy_action.gd) e a planilha original de 4 direções.
const Legacy = preload("res://tests/preview_legacy_action.gd")
const OUT := "res://docs/previews/animacao/"
const CELL := Vector2(64, 64)
const FOOT := Vector2(32, 52)
const SCALE := 4
const BG := Color("a9c79b")
const ACTIONS := {"pegar-do-chao": "pickup", "cavar": "dig", "regar": "water", "plantar": "plant", "reparar": "repair", "barreira": "barrier", "recolher-residuo": "salvage"}
const SAMPLES := 10
const DIRS8 := [Vector2.DOWN, Vector2(1, 1), Vector2.RIGHT, Vector2(1, -1), Vector2.UP, Vector2(-1, -1), Vector2.LEFT, Vector2(-1, 1)]

func _init() -> void: call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name in ACTIONS:
		var kind: String = ACTIONS[name]
		var before := []
		var after := []
		for facing in [Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
			var row_before := []
			var row_after := []
			for i in SAMPLES:
				var g := lerpf(0.02, 0.98, float(i) / (SAMPLES - 1))
				row_before.append(_legacy_cell.bind(kind, facing, g))
				row_after.append(_action_cell.bind(kind, facing, g))
			before.append(row_before)
			after.append(row_after)
		await _save(before, name + "-antes.png")
		await _save(after, name + "-depois.png")
		await _save(before + after, name + "-antes-depois.png")
	for who in ["jogador", "lia"]:
		var before := []
		var after := []
		for direction in DIRS8:
			var row_before := []
			var row_after := []
			for step in range(-1, 4):
				row_before.append(_legacy_walk.bind(who, direction, step))
				row_after.append(_walk.bind(who, direction, step))
			before.append(row_before)
			after.append(row_after)
		await _save(before, "andar-8-direcoes-%s-antes.png" % who)
		await _save(after, "andar-8-direcoes-%s-depois.png" % who)
	quit()

func _save(rows: Array, file: String) -> void:
	var columns: int = rows[0].size()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(int(CELL.x) * columns, int(CELL.y) * rows.size())
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	var back := ColorRect.new()
	back.color = BG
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
	image.save_png(ProjectSettings.globalize_path(OUT + file))
	print("salvo ", file)
	viewport.queue_free()

static func _target_for(kind: String, facing: Vector2) -> Vector2:
	return -FieldAction.stand_point(kind, Vector2.ZERO, facing)

static func _ground_item(canvas: CanvasItem, kind: String, point: Vector2) -> void:
	if kind == "pickup":
		WorldProps.draw_planks(canvas, point)
	elif kind == "salvage":
		WorldProps.draw_hose(canvas, point)

func _action_cell(canvas: CanvasItem, kind: String, facing: Vector2, g: float) -> void:
	var action := FieldAction.new()
	action.actor = Vector2.ZERO
	action.start(kind, _target_for(kind, facing), Callable())
	action.elapsed = action.lead + g * action.gesture
	if kind in ["pickup", "salvage"] and not action.item_lifted():
		_ground_item(canvas, kind, action.target)
	action.draw(canvas, true, facing)

func _legacy_cell(canvas: CanvasItem, kind: String, facing: Vector2, g: float) -> void:
	var action = Legacy.new()
	action.actor = Vector2.ZERO
	action.start(kind, _target_for(kind, facing), Callable())
	action.elapsed = g * action.duration
	if kind in ["pickup", "salvage"] and action.progress() < 0.28:
		_ground_item(canvas, kind, action.target)
	action.draw(canvas, true, facing)

func _walk(canvas: CanvasItem, who: String, direction: Vector2, step: int) -> void:
	if who == "lia":
		CharacterArt.draw_lia(canvas, Vector2.ZERO, direction, step)
	else:
		CharacterArt.draw_player(canvas, Vector2.ZERO, direction, step, true)

func _legacy_walk(canvas: CanvasItem, who: String, direction: Vector2, step: int) -> void:
	var sheet: Texture2D = CharacterArt.LIA_SHEET if who == "lia" else CharacterArt.PLAYER_SHEET
	var row := 1 if direction.x < 0 else 2 if direction.x > 0 else 3 if direction.y < 0 else 0
	var column: int = 1 if step < 0 else [1, 0, 1, 2][posmod(step, 4)]
	CharacterArt.draw_shadow(canvas, Vector2.ZERO)
	canvas.draw_texture_rect_region(sheet, Rect2(-CharacterArt.FOOT, Vector2(CharacterArt.CELL)), Rect2(column * 32, row * 48, 32, 48))
