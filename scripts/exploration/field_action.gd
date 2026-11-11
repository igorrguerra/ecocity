class_name FieldAction
extends RefCounted
## A ação só altera inventário e mundo no fim do gesto, nunca no primeiro clique.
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
	duration = {"pickup": 1.1, "dig": 1.8, "plant": 1.7, "water": 1.6, "repair": 2.2, "inspect": 1.2}.get(type, 1.2)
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

func draw(canvas: CanvasItem, equipped: bool) -> void:
	canvas.draw_rect(Rect2(-11, 0, 24, 6), Color(0.11, 0.25, 0.18, 0.2))
	var t := progress()
	var working := sin(t * PI)
	var image := CharacterArt.player_texture(equipped)
	var frame := CharacterArt.frame_region(Vector2.RIGHT)
	# Pernas apoiadas; tronco e braços se movem separadamente, sem esmagar o sprite.
	canvas.draw_texture_rect_region(image, Rect2(-16, -18, 32, 18), Rect2(frame.position + Vector2(0, 30), Vector2(32, 18)))
	canvas.draw_set_transform(Vector2(0, -17 + working * 5), working * 0.35)
	canvas.draw_texture_rect_region(image, Rect2(-16, -30, 32, 30), Rect2(frame.position, Vector2(32, 30)))
	canvas.draw_set_transform(Vector2.ZERO)
	var work_point := (target - actor).limit_length(30)
	if work_point.length() < 5: work_point = Vector2(26, -2)
	var hand := Vector2(13 + working * 5, -23 + working * 9)
	canvas.draw_line(Vector2(5, -27 + working * 3), hand, Color("486f87"), 5)
	canvas.draw_line(hand, hand + Vector2(6, 4), Color("d3a074"), 4)
	match kind:
		"pickup":
			var point := Vector2(22 - 10 * smoothstep(0.45, 1, t), -2 - 30 * smoothstep(0.3, 0.85, t))
			canvas.draw_rect(Rect2(point - Vector2(15, 3), Vector2(30, 5)), Color("c49b61"))
		"dig", "plant":
			var swing := sin(t * PI * 4) * 6
			canvas.draw_line(hand, work_point + Vector2(0, swing), Color("a18051"), 3)
			canvas.draw_colored_polygon(PackedVector2Array([work_point + Vector2(-5, -5 + swing), work_point + Vector2(5, -5 + swing), work_point + Vector2(2, 2 + swing), work_point + Vector2(-2, 2 + swing)]), Color("adb8ad"))
			for i in range(4):
				canvas.draw_rect(Rect2(work_point + Vector2(-5 + i * 4, -3 - absf(sin(t * PI * 4 + i)) * 8), Vector2(3, 2)), Color("9a7651"))
			if kind == "plant" and t > 0.45:
				canvas.draw_line(work_point, work_point + Vector2(0, -12 * working), Color("47744b"), 2)
				canvas.draw_rect(Rect2(work_point + Vector2(-6, -12 * working), Vector2(12, 4)), Color("8eb862"))
		"water":
			var can := work_point + Vector2(14, -12)
			canvas.draw_line(hand, can + Vector2(5, 8), Color("d3a074"), 3)
			canvas.draw_rect(Rect2(can, Vector2(13, 12)), Color("668d95"))
			canvas.draw_line(can + Vector2(0, 4), can + Vector2(-9, 8), Color("9cbfc2"), 3)
			for i in range(6):
				var fall := fmod(t * 4 + i / 6.0, 1.0)
				canvas.draw_rect(Rect2((can + Vector2(-9, 8)).lerp(work_point, fall), Vector2(2, 3)), Color("b0e4e5"))
		"repair":
			canvas.draw_line(hand, work_point + Vector2(sin(t * PI * 6) * 4, 0), Color("c8c8ad"), 3)
			canvas.draw_rect(Rect2(work_point + Vector2(-4, -3), Vector2(9, 4)), Color("899993"))
		"inspect":
			canvas.draw_rect(Rect2(hand + Vector2(0, -3), Vector2(12, 16)), Color("e8dcad"))
			for y in range(0, 9, 3): canvas.draw_line(hand + Vector2(3, y), hand + Vector2(9, y), Color("71846a"), 1)
	canvas.draw_rect(Rect2(-18, 8, 36, 3), Color("3c5849"))
	canvas.draw_rect(Rect2(-18, 8, 36 * t, 3), Color("e2c477"))
