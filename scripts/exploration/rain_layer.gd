class_name RainLayer
extends Node2D
## Chuva em camada própria (CanvasLayer de tela), sem tocar no cenário estático.
## - Gotas: três planos (longe/meio/perto) com velocidade, comprimento e
##   transparência próprios; traços pixel-art de 1-2 px, presos ao pixel da tela.
## - Vento: inclinação que varia devagar; cada plano acumula o próprio deslocamento,
##   então mudar o vento nunca faz as gotas saltarem.
## - Névoa leve em faixas, escurecimento e relâmpagos (clarão duplo que decai).
## - No mundo (camada 0, recebe a luz/tint): poças que surgem aos poucos nas trilhas
##   e canteiros e respingos que nascem só dentro da área visível da câmera.
## Nada aqui é redesenhado sem chuva: `idle()` diz quando parar.
const SCREEN := Vector2(1280, 720)
## [quantidade, velocidade px/s, comprimento, alfa, largura, paralaxe]
const PLANES := [
	[230, 430.0, 6.0, 0.24, 1.0, 0.25],
	[150, 640.0, 11.0, 0.38, 1.0, 0.55],
	[64, 900.0, 18.0, 0.52, 2.0, 1.0],
]
const DROP_COLOR := Color(0.80, 0.88, 0.96)
const PUDDLE_COLOR := Color(0.36, 0.52, 0.62)
const PUDDLE_RIM := Color(0.70, 0.84, 0.90)
const SPLASH_COLOR := Color(0.86, 0.93, 0.98)
const SPLASH_LIFE := 0.34
const FADE_IN := 0.45
const FADE_OUT := 0.6

var host: Node2D
## Liga/desliga a chuva; `amount` sobe e desce em rampa (fade gradual).
var raining := false
var amount := 0.0
## Umidade do chão: cresce devagar com chuva e seca ainda mais devagar.
var wetness := 0.0
var time := 0.0
var wind := 0.18
var flash := 0.0
var flash_peak := 0.0
var flash_age := 10.0
var next_bolt := 6.0
var planes_y: Array[float] = [0.0, 0.0, 0.0]
var planes_x: Array[float] = [0.0, 0.0, 0.0]
var drops: Array = []
var puddle_spots: Array = []
var puddles: Node2D
var splashes: Node2D
var splash_list: Array = []
var splash_budget := 0.0
var flash_rect: ColorRect
var rng := RandomNumberGenerator.new()
var last_wet_step := -1
var redraws := 0

## `sky`: CanvasLayer de tela. `world_parent`: nó do mundo (camada 0) para poças/respingos.
func setup(owner: Node2D, sky: CanvasLayer, world_parent: Node, puddle_rects: Array) -> void:
	host = owner
	rng.seed = 20251119
	for plane in PLANES:
		var list: Array = []
		for i in int(plane[0]):
			list.append(Vector3(rng.randf() * (SCREEN.x + 160.0), rng.randf() * (SCREEN.y + 40.0), rng.randf_range(0.82, 1.18)))
		drops.append(list)
	sky.add_child(self)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	flash_rect.size = SCREEN
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flash_rect.material = additive
	sky.add_child(flash_rect)
	puddles = Node2D.new()
	puddles.name = "RainPuddles"
	puddles.z_index = -1999
	puddles.draw.connect(_draw_puddles)
	puddles.visible = false
	world_parent.add_child(puddles)
	splashes = Node2D.new()
	splashes.name = "RainSplashes"
	splashes.z_index = -1997
	splashes.draw.connect(_draw_splashes)
	splashes.visible = false
	world_parent.add_child(splashes)
	_build_puddles(puddle_rects)

func set_raining(on: bool) -> void:
	raining = on
	if on and next_bolt > 4.0:
		next_bolt = rng.randf_range(2.5, 4.0)

## Relâmpago: clarão duplo, rápido; `strength` 1 = raio próximo (com trovão).
func strike(strength := 1.0) -> void:
	flash_peak = maxf(flash_peak if flash_age < 0.6 else 0.0, clampf(strength, 0.0, 1.0))
	flash_age = 0.0
	next_bolt = rng.randf_range(6.0, 10.0)

## Pular a cena: chuva, poças, respingos e clarão vão direto ao estado final.
func settle() -> void:
	amount = 1.0 if raining else 0.0
	wetness = 1.0 if raining else 0.0
	flash_age = 10.0
	flash = 0.0
	flash_peak = 0.0
	splash_list.clear()
	_refresh_world_layers(true)
	_apply_flash()
	queue_redraw()

func idle() -> bool:
	# Um clarão recém-disparado (passo "flash" sem chuva) também conta: senão nunca acende.
	return amount <= 0.0 and wetness <= 0.0 and flash <= 0.0 and splash_list.is_empty() and not raining and not (flash_peak > 0.0 and flash_age < 0.75)

func advance(delta: float) -> void:
	if idle() and not visible:
		return
	time += delta
	var target := 1.0 if raining else 0.0
	amount = move_toward(amount, target, delta * (FADE_IN if raining else FADE_OUT))
	wetness = clampf(wetness + delta * (0.11 * amount if raining else -0.07), 0.0, 1.0)
	# Vento: duas senoides lentas, sem saltos.
	wind = 0.20 + sin(time * 0.31) * 0.10 + sin(time * 0.83 + 1.7) * 0.05
	var visible_amount := density()
	for p in PLANES.size():
		var speed: float = PLANES[p][1]
		planes_y[p] += speed * delta
		planes_x[p] += speed * wind * delta
	# Relâmpagos distantes enquanto chove forte.
	if raining and amount > 0.6:
		next_bolt -= delta
		if next_bolt <= 0.0:
			strike(rng.randf_range(0.35, 0.6))
	flash_age += delta
	flash = flash_value(flash_age) * flash_peak
	_apply_flash()
	_advance_splashes(delta, visible_amount)
	_refresh_world_layers(false)
	visible = not idle()
	if visible:
		redraws += 1
		queue_redraw()

## Intensidade visível com curva suave (entra e sai sem degrau).
func density() -> float:
	return smoothstep(0.0, 1.0, amount)

## Clarão duplo: pico, quase apaga, segundo pico menor, decai.
static func flash_value(age: float) -> float:
	if age < 0.0 or age > 0.75:
		return 0.0
	var first := exp(-age * 22.0)
	var second := exp(-maxf(age - 0.16, 0.0) * 9.0) * 0.6 if age >= 0.12 else 0.0
	return clampf(maxf(first, second), 0.0, 1.0)

func _apply_flash() -> void:
	if is_instance_valid(flash_rect):
		flash_rect.color = Color(0.55, 0.60, 0.72, 0.0).lerp(Color(0.55, 0.60, 0.72, 1.0), flash * 0.55)
		flash_rect.visible = flash > 0.002

func _camera() -> Camera2D:
	return host.get_viewport().get_camera_2d() if host != null and host.is_inside_tree() else null

func _view_rect() -> Rect2:
	var camera := _camera()
	if camera == null:
		return Rect2(Vector2.ZERO, SCREEN)
	var size := SCREEN / camera.zoom
	return Rect2(camera.get_screen_center_position() - size * 0.5, size)

func _draw() -> void:
	var a := density()
	if a <= 0.0 and flash <= 0.0:
		return
	var camera := _camera()
	var scroll := Vector2.ZERO
	if camera != null:
		scroll = camera.get_screen_center_position() * camera.zoom.x
	# Escurecimento e névoa: faixas largas e lentas, com paralaxe leve.
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.10, 0.15, 0.22, 0.16 * a))
	for band in 5:
		var y := fposmod(band * 167.0 + time * (5.0 + band * 1.3) - scroll.y * 0.08, SCREEN.y + 160.0) - 120.0
		var x := fposmod(band * 311.0 + time * 9.0 - scroll.x * 0.08, 640.0) - 640.0
		var strength := (0.030 + 0.012 * sin(time * 0.4 + band)) * a
		var thickness := 44.0 + band * 6.0
		while x < SCREEN.x:
			# Faixas finas com alfa em "sino" e pontas recuadas: névoa sem borda dura.
			for row in 8:
				var v := (float(row) + 0.5) / 8.0 * 2.0 - 1.0
				var weight := 1.0 - v * v
				var inset := (1.0 - weight) * 150.0
				var fog := Color(0.78, 0.84, 0.90, strength * weight)
				draw_rect(Rect2(Vector2(x + inset, y + row * thickness / 8.0).round(), Vector2(560.0 - inset * 2.0, ceilf(thickness / 8.0))), fog)
			x += 640.0
	# Gotas: um draw_multiline por plano.
	var width := SCREEN.x + 160.0
	var height := SCREEN.y + 40.0
	for p in PLANES.size():
		var plane: Array = PLANES[p]
		var length: float = plane[2]
		var parallax: float = plane[5]
		var count := int(ceil(float(drops[p].size()) * a))
		if count <= 0:
			continue
		var lean := Vector2(wind, 1.0) * length
		var points := PackedVector2Array()
		points.resize(count * 2)
		for i in count:
			var drop: Vector3 = drops[p][i]
			var x := fposmod(drop.x + planes_x[p] * drop.z - scroll.x * parallax, width) - 80.0
			var y := fposmod(drop.y + planes_y[p] * drop.z - scroll.y * parallax, height) - 20.0
			var head := Vector2(x, y).round()
			points[i * 2] = head
			points[i * 2 + 1] = (head + lean).round()
		var color := DROP_COLOR
		color.a = float(plane[3]) * (0.55 + 0.45 * a)
		draw_multiline(points, color, float(plane[4]))
		if p == PLANES.size() - 1:
			# Cabeça clara nas gotas próximas: leitura de "pingo" em pixel-art.
			var heads := PackedVector2Array()
			for i in range(0, count * 2, 2):
				heads.append(points[i + 1])
				heads.append(points[i + 1] + Vector2(0, 2))
			draw_multiline(heads, Color(0.94, 0.97, 1.0, color.a), 2.0)

# --- Mundo: poças e respingos ----------------------------------------------------------
func _build_puddles(rects: Array) -> void:
	puddle_spots.clear()
	var local := RandomNumberGenerator.new()
	local.seed = 7741
	for rect: Rect2 in rects:
		var along_x := rect.size.x >= rect.size.y
		var length := rect.size.x if along_x else rect.size.y
		var count := maxi(1, int(length / 150.0))
		for i in count:
			var t := (float(i) + local.randf_range(0.25, 0.75)) / float(count)
			var across := local.randf_range(0.3, 0.7)
			var center := rect.position + (Vector2(rect.size.x * t, rect.size.y * across) if along_x else Vector2(rect.size.x * across, rect.size.y * t))
			var size := Vector2(local.randf_range(14, 26), local.randf_range(6, 10))
			if not along_x: size = Vector2(size.x * 0.7, size.y * 1.2)
			# Começa a encher em momentos diferentes: as poças surgem aos poucos.
			puddle_spots.append({"center": center.round(), "size": size, "delay": local.randf_range(0.0, 0.55), "seed": local.randi()})

func puddle_fill(spot: Dictionary) -> float:
	return clampf((wetness - float(spot.delay)) / 0.4, 0.0, 1.0)

func _refresh_world_layers(force: bool) -> void:
	if not is_instance_valid(puddles):
		return
	var step := int(round(wetness * 48.0))
	puddles.visible = wetness > 0.0
	if force or step != last_wet_step:
		last_wet_step = step
		puddles.queue_redraw()
	splashes.visible = not splash_list.is_empty()
	if splashes.visible or force:
		splashes.queue_redraw()

func _draw_puddles() -> void:
	for spot in puddle_spots:
		var fill := puddle_fill(spot)
		if fill <= 0.0:
			continue
		var size: Vector2 = spot.size * (0.35 + 0.65 * fill)
		var center: Vector2 = spot.center
		var rows := maxi(2, int(size.y))
		var water := PUDDLE_COLOR
		water.a = 0.25 + 0.5 * fill
		for r in rows:
			var v := (float(r) + 0.5) / float(rows) * 2.0 - 1.0
			var half := roundf(size.x * 0.5 * sqrt(maxf(0.0, 1.0 - v * v)))
			if half < 1.0:
				continue
			puddles.draw_rect(Rect2(center + Vector2(-half, -size.y * 0.5 + r), Vector2(half * 2.0, 1.0)), water)
		var rim := PUDDLE_RIM
		rim.a = 0.45 * fill
		puddles.draw_rect(Rect2(center + Vector2(-size.x * 0.25, -size.y * 0.5 + 1), Vector2(size.x * 0.3, 1)).abs(), rim)

func _advance_splashes(delta: float, visible_amount: float) -> void:
	for i in range(splash_list.size() - 1, -1, -1):
		splash_list[i].age += delta
		if splash_list[i].age >= SPLASH_LIFE:
			splash_list.remove_at(i)
	if visible_amount <= 0.0 or not raining and amount < 0.05:
		return
	var view := _view_rect().grow(-8)
	splash_budget += delta * 70.0 * visible_amount
	while splash_budget >= 1.0:
		splash_budget -= 1.0
		var point := Vector2(rng.randf_range(view.position.x, view.end.x), rng.randf_range(view.position.y, view.end.y))
		var big := false
		# Parte dos respingos cai nas poças já formadas (anéis maiores).
		if not puddle_spots.is_empty() and rng.randf() < 0.35:
			var spot: Dictionary = puddle_spots[rng.randi() % puddle_spots.size()]
			if puddle_fill(spot) > 0.3 and view.has_point(spot.center):
				point = spot.center + Vector2(rng.randf_range(-0.4, 0.4) * spot.size.x, rng.randf_range(-0.3, 0.3) * spot.size.y)
				big = true
		if host != null and host.has_method("rain_hits_water") and host.rain_hits_water(point):
			big = true
		splash_list.append({"pos": point.round(), "age": 0.0, "big": big})
		if splash_list.size() > 120:
			splash_list.pop_front()

func _draw_splashes() -> void:
	for splash in splash_list:
		var t: float = splash.age / SPLASH_LIFE
		var pos: Vector2 = splash.pos
		var color := SPLASH_COLOR
		color.a = 0.85 * (1.0 - t)
		if t < 0.3:
			# Coroa: dois pingos subindo e abrindo.
			var rise := roundf(1.0 + t * 8.0)
			splashes.draw_rect(Rect2(pos + Vector2(-1 - rise * 0.6, -rise), Vector2(1, 1)), color)
			splashes.draw_rect(Rect2(pos + Vector2(rise * 0.6, -rise), Vector2(1, 1)), color)
			splashes.draw_rect(Rect2(pos, Vector2(1, 1)), color)
		var radius := roundf((2.0 if not splash.big else 3.0) + t * (4.0 if not splash.big else 7.0))
		# Anel achatado em pixels: quatro segmentos.
		var h := maxf(1.0, roundf(radius * 0.45))
		splashes.draw_rect(Rect2(pos + Vector2(-radius + 1, -h), Vector2(radius * 2 - 2, 1)), color)
		splashes.draw_rect(Rect2(pos + Vector2(-radius + 1, h), Vector2(radius * 2 - 2, 1)), color)
		splashes.draw_rect(Rect2(pos + Vector2(-radius, -h + 1), Vector2(1, h * 2 - 1)), color)
		splashes.draw_rect(Rect2(pos + Vector2(radius - 1, -h + 1), Vector2(1, h * 2 - 1)), color)
