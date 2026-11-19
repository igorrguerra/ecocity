class_name ObjectiveArrow
extends Control
## Seta de objetivo. Pergunta ao anfitrião (exploração) qual é o alvo atual via
## objective_target_info() -> {position, anchor, icon} e:
## - alvo FORA da tela: medalhão de madeira/latão na borda, com o ícone do alvo,
##   ponteiro na direção e distância aproximada;
## - alvo NA tela: seta ▼ saltitante acima do marcador do alvo;
## - some perto do alvo (< NEAR_DISTANCE) e durante diálogo, cena, modal ou ação.
## O movimento é suavizado (sem tremer) e evita as áreas do HUD (exclusions).
## Preferência "Seta de objetivo" fica em user://settings.cfg, seção [hud], fora do save.

const NEAR_DISTANCE := 60.0
const EDGE_MARGIN := 40.0
## Altura (no mundo) acima do ponto do marcador: a seta fica sobre o texto do _marker.
const MARKER_LIFT := 70.0
const PIXELS_PER_METER := 20.0
static var settings_path := "user://settings.cfg"
static var _loaded := false
static var _enabled := true

var host: Node
var exclusions: Array[Rect2] = []
var mode := ""
var alpha := 0.0
var shown_point := Vector2.ZERO
var shown_angle := 0.0
var icon := "flag"
var label := ""
var distance := 0.0
var time := 0.0

static func is_enabled() -> bool:
	if not _loaded:
		_loaded = true
		var config := ConfigFile.new()
		if config.load(settings_path) == OK:
			_enabled = bool(config.get_value("hud", "objective_arrow", true))
	return _enabled

static func set_enabled(value: bool) -> void:
	_loaded = true
	_enabled = value
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value("hud", "objective_arrow", value)
	var error := config.save(settings_path)
	if error != OK:
		push_warning("Não foi possível salvar a preferência da seta: %s" % error)

## Linha da aba Opções (pausa e menu): interruptor de madeira "Seta de objetivo".
static func option_row() -> HBoxContainer:
	var toggle := EcoTheme.wood_switch(is_enabled())
	toggle.name = "ObjectiveArrowToggle"
	toggle.pressed.connect(func() -> void:
		set_enabled(not is_enabled())
		EcoTheme.set_switch(toggle, is_enabled()))
	return EcoTheme.option_row("Seta de objetivo", toggle, "Indica o próximo objetivo no mapa")

func _ready() -> void:
	name = "ObjectiveArrow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## true quando a interface está ocupada e a seta deve sumir.
func host_busy() -> bool:
	if host == null:
		return true
	if host.has_method("ui_busy"):
		return host.ui_busy()
	return false

func _process(delta: float) -> void:
	time += delta
	var info: Dictionary = {}
	if host != null and is_enabled() and not host_busy() and host.has_method("objective_target_info"):
		info = host.objective_target_info()
	var want := false
	if not info.is_empty():
		distance = (host.player_position as Vector2).distance_to(info.position)
		want = distance > NEAR_DISTANCE
	if want:
		icon = str(info.get("icon", "flag"))
		label = str(info.get("label", HudIcons.label_for(icon)))
		var view := Rect2(Vector2.ZERO, get_viewport_rect().size)
		var canvas := get_viewport().get_canvas_transform()
		var anchor: Vector2 = canvas * (info.get("anchor", info.position) as Vector2)
		var target: Vector2 = canvas * (info.position as Vector2)
		var inner := view.grow(-(EDGE_MARGIN + (8.0 if mode == "edge" else -8.0)))
		var top: Vector2 = canvas * ((info.get("anchor", info.position) as Vector2) - Vector2(0, MARKER_LIFT))
		var next_mode := "marker" if inner.has_point(target) and inner.has_point(top) else "edge"
		var goal := top if next_mode == "marker" else edge_point(target, view)
		var direction := (target - view.get_center()).angle()
		if next_mode != mode or alpha <= 0.01:
			shown_point = goal
			shown_angle = direction
			if next_mode != mode and alpha > 0.01:
				alpha = 0.25
		else:
			var rate := 28.0 if next_mode == "marker" else 10.0
			shown_point = shown_point.lerp(goal, 1.0 - exp(-rate * delta))
			shown_angle = lerp_angle(shown_angle, direction, 1.0 - exp(-10.0 * delta))
		mode = next_mode
	alpha = move_toward(alpha, 1.0 if want else 0.0, delta * 5.0)
	if alpha <= 0.0:
		mode = ""
	visible = alpha > 0.0
	modulate.a = alpha
	if visible:
		queue_redraw()

## Ponto na borda da tela na direção do alvo, desviando do painel de missão e dos botões.
func edge_point(target: Vector2, view: Rect2) -> Vector2:
	var inner := view.grow(-EDGE_MARGIN)
	var center := view.get_center()
	var direction := target - center
	if direction.length() < 1.0:
		direction = Vector2.DOWN
	var scale_x := INF if is_zero_approx(direction.x) else (inner.size.x * 0.5) / absf(direction.x)
	var scale_y := INF if is_zero_approx(direction.y) else (inner.size.y * 0.5) / absf(direction.y)
	var point := center + direction * minf(scale_x, scale_y)
	for rect in exclusions:
		var blocked := rect.grow(EDGE_MARGIN * 0.6)
		if not blocked.has_point(point):
			continue
		if point.y <= inner.position.y + 1.0:
			point.x = blocked.end.x if blocked.get_center().x < center.x else blocked.position.x
		else:
			point.y = blocked.end.y
	return Vector2(clampf(point.x, inner.position.x, inner.end.x), clampf(point.y, inner.position.y, inner.end.y)).round()

func _draw() -> void:
	if mode == "edge":
		_draw_edge()
	elif mode == "marker":
		_draw_marker()

func _draw_edge() -> void:
	var pulse := 1.0 + 0.05 * sin(time * 4.0)
	var center := shown_point.round()
	var direction := Vector2.from_angle(shown_angle)
	var side := direction.orthogonal()
	var nudge := 2.0 * sin(time * 5.0)
	var tip := center + direction * (38.0 + nudge)
	var base := center + direction * (19.0 + nudge)
	var shade := Color(0.06, 0.03, 0.01, 0.35)
	var ink := EcoTheme.WOOD_OUTLINE
	draw_colored_polygon(PackedVector2Array([tip + Vector2(2, 3), base + side * 12 + Vector2(2, 3), base - side * 12 + Vector2(2, 3)]), shade)
	draw_colored_polygon(PackedVector2Array([tip + direction * 3, base + side * 13 - direction * 2, base - side * 13 - direction * 2]), ink)
	draw_colored_polygon(PackedVector2Array([tip, base + side * 9, base - side * 9]), EcoTheme.BRASS)
	draw_colored_polygon(PackedVector2Array([tip, base + side * 9, base + side * 2]), EcoTheme.BRASS_LIGHT)
	# Medalhão um pouco maior para o ícone de 20 px caber inteiro no pergaminho.
	var radius := 21.0 * pulse
	draw_circle(center + Vector2(2, 3), radius + 2, shade, true, -1, false)
	draw_circle(center, radius + 2, ink, true, -1, false)
	draw_circle(center, radius, EcoTheme.WOOD, true, -1, false)
	draw_arc(center, radius - 1, PI * 1.05, PI * 1.7, 10, EcoTheme.WOOD_HIGHLIGHT, 2, false)
	draw_circle(center, radius - 3, EcoTheme.BRASS, true, -1, false)
	draw_circle(center, radius - 5, EcoTheme.PARCHMENT_PAGE, true, -1, false)
	HudIcons.draw(self, icon, center - Vector2.ONE * HudIcons.SIZE * 0.5)
	# Distância e, embaixo, um rótulo curto do alvo (ex.: "Resíduos").
	var lines: Array[String] = ["%d m" % maxi(1, roundi(distance / PIXELS_PER_METER))]
	if label != "":
		lines.append(label)
	var font: Font = EcoTheme.DISPLAY
	var line_y := radius + 17.0
	var step := 14.0
	if center.y + line_y + step * (lines.size() - 1) > get_viewport_rect().size.y - 6:
		line_y = -radius - 8.0 - step * (lines.size() - 1)
	for i in lines.size():
		var size := 13 if i == 0 else 12
		var text: String = lines[i]
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := (center + Vector2(-width * 0.5, line_y + step * i)).round()
		at.x = clampf(at.x, 4.0, get_viewport_rect().size.x - width - 4.0)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(EcoTheme.WOOD_OUTLINE, 0.9))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, EcoTheme.PARCHMENT_PAGE if i == 0 else EcoTheme.BRASS_LIGHT)

func _draw_marker() -> void:
	var bob := -absf(sin(time * 3.4)) * 7.0
	var tip := (shown_point + Vector2(0, bob)).round()
	var ink := EcoTheme.WOOD_OUTLINE
	var shade := Color(0.06, 0.03, 0.01, 0.3)
	var arrow := PackedVector2Array([tip, tip + Vector2(-13, -13), tip + Vector2(-5, -13), tip + Vector2(-5, -25), tip + Vector2(5, -25), tip + Vector2(5, -13), tip + Vector2(13, -13)])
	var outline := PackedVector2Array([tip + Vector2(0, 3), tip + Vector2(-17, -15), tip + Vector2(-7, -15), tip + Vector2(-7, -28), tip + Vector2(7, -28), tip + Vector2(7, -15), tip + Vector2(17, -15)])
	var shadow := PackedVector2Array()
	for point in outline:
		shadow.append(point + Vector2(2, 3))
	draw_colored_polygon(shadow, shade)
	draw_colored_polygon(outline, ink)
	draw_colored_polygon(arrow, EcoTheme.BRASS)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -3), tip + Vector2(-9, -12), tip + Vector2(-3, -12), tip + Vector2(-3, -23), tip + Vector2(0, -23)]), EcoTheme.BRASS_LIGHT)
