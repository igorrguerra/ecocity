extends RefCounted
## Cópia do desenho ANTIGO de field_action.gd (master 764864e), só para as prévias antes/depois.
var kind := ""
var elapsed := 0.0
var duration := 1.0
var target := Vector2.ZERO
var actor := Vector2.ZERO
var completed: Callable
var active := false

func start(type: String, point: Vector2, callback: Callable) -> void:
	kind = type
	target = point
	completed = callback
	elapsed = 0
	duration = {"pickup": 1.1, "salvage": 1.1, "barrier": 1.2, "dig": 1.8, "plant": 1.7, "water": 1.6, "repair": 2.2, "inspect": 1.2}.get(type, 1.2)
	active = true

func advance(delta: float) -> bool:
	if not active: return false
	elapsed = minf(elapsed + delta, duration)
	if elapsed < duration: return false
	active = false
	var callback := completed
	completed = Callable()
	if callback.is_valid(): callback.call()
	return true

func progress() -> float:
	return clampf(elapsed / duration, 0, 1)

func cancel() -> void:
	active = false
	completed = Callable()

func draw(canvas: CanvasItem, equipped: bool, facing: Vector2) -> void:
	var t := progress()
	var effort := sin(PI * t)
	var side := -1.0 if facing.x < 0 else 1.0
	var pulse := sin(TAU * t * 2.0) * effort
	var bend := effort * (2.0 if kind in ["pickup", "salvage", "barrier", "plant"] else 0.8)
	CharacterArt.draw_shadow(canvas, Vector2.ZERO)
	canvas.draw_set_transform(Vector2(0, bend), side * effort * 0.065)
	var row := 1 if facing.x < 0 else 2 if facing.x > 0 else 3 if facing.y < 0 else 0
	canvas.draw_texture_rect_region(CharacterArt.legacy_player_texture(equipped), Rect2(-CharacterArt.FOOT, Vector2(CharacterArt.CELL)), Rect2(32, row * 48, 32, 48))
	canvas.draw_set_transform(Vector2.ZERO)

	var grip := Vector2(side * (9.0 + effort), -14.0 + bend + pulse * 2.0)
	var ground := (target - actor).limit_length(29)
	if ground.length() < 10:
		ground = Vector2(side * 19, 4)
	match kind:
		"pickup", "salvage":
			if t >= 0.28:
				var lift := smoothstep(0.28, 0.78, t)
				var carry := Vector2(side * 9, -5 + bend)
				var item := (target - actor).lerp(carry, lift)
				item.y -= sin(lift * PI) * 4.0
				canvas.draw_set_transform(item, side * lift * -0.18, Vector2.ONE.lerp(Vector2(0.58, 0.48), lift))
				var fade := 1.0 - smoothstep(0.87, 1.0, t)
				if kind == "pickup":
					WorldProps.draw_planks(canvas, Vector2.ZERO, fade)
				elif kind == "salvage":
					WorldProps.draw_hose(canvas, Vector2.ZERO, fade)
				canvas.draw_set_transform(Vector2.ZERO)
		"barrier":
			var place := smoothstep(0.25, 0.88, t)
			var point := grip.lerp(target - actor, place)
			canvas.draw_set_transform(point, side * (1.0 - place) * 0.45)
			WorldProps.draw_tool(canvas, "barrier")
			canvas.draw_set_transform(Vector2.ZERO)
		"plant":
			var settle := smoothstep(0.24, 0.84, t)
			var seedling := grip.lerp(ground + Vector2(0, -6), settle)
			canvas.draw_set_transform(seedling, side * (1.0 - settle) * -0.22)
			WorldProps.draw_tool(canvas, kind)
			canvas.draw_set_transform(Vector2.ZERO)
		"dig", "repair", "water", "inspect":
			var angle := side * (0.42 + pulse * 0.36)
			if kind == "water":
				angle = -side * (0.35 + effort * 0.46)
			canvas.draw_set_transform(grip, angle, Vector2(side, 1))
			WorldProps.draw_tool(canvas, kind)
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_rect(Rect2(grip.round() - Vector2(2, 2), Vector2(4, 5)), Color("453126"))
			canvas.draw_rect(Rect2(grip.round() - Vector2(1, 1), Vector2(2, 3)), Color("e1ac79"))
			if kind == "water":
				for i in range(6):
					var drop := fposmod(t * 3.0 + i / 6.0, 1.0)
					var spout := grip + Vector2(side * 21, 0).rotated(angle)
					var point := spout.lerp(ground + Vector2(float(i - 2) * 2, 0), drop)
					point.y -= sin(drop * PI) * 5.0
					canvas.draw_rect(Rect2(point.round(), Vector2(2, 3)), Color("b7e3ed") * Color(1, 1, 1, effort))
				# Respingos: cada gota que toca o chão espirra dois pingos para os lados
				# e a terra molhada escurece aos poucos.
				var soak := smoothstep(0.2, 0.9, t) * effort
				canvas.draw_rect(Rect2((ground + Vector2(-7, -1)).round(), Vector2(14, 3)), Color(0.27, 0.36, 0.38, 0.35 * soak))
				for i in range(3):
					var splash := fposmod(t * 3.0 + i / 3.0, 1.0)
					if splash > 0.55:
						continue
					var arc := splash / 0.55
					var lift := Vector2(0, -sin(arc * PI) * 4.0)
					var tint := Color("d9f3f5") * Color(1, 1, 1, effort * (1.0 - arc))
					canvas.draw_rect(Rect2((ground + Vector2(-2 - arc * 6, 0) + lift).round(), Vector2(2, 2)), tint)
					canvas.draw_rect(Rect2((ground + Vector2(1 + arc * 6, 0) + lift).round(), Vector2(2, 2)), tint)
			elif kind == "dig" and t > 0.2 and t < 0.8:
				for i in range(4):
					var phase := fposmod(t * 3.0 + i * 0.21, 1.0)
					var point := ground + Vector2((i - 1.5) * 5 * phase, -sin(phase * PI) * 9)
					canvas.draw_rect(Rect2(point.round(), Vector2(2, 2)), Color("a47c55"))
	canvas.draw_style_box(EcoTheme.panel(Color("2b483a"), 2), Rect2(-15, 8, 30, 4))
	if t > 0:
		canvas.draw_style_box(EcoTheme.panel(Color("eed18a"), 2), Rect2(-14, 9, 28 * t, 2))
