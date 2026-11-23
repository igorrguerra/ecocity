class_name HealthBadge
extends Control
## Selo da Saúde de VerdeVale na HUD (abaixo dos botões) e faixa de ganho.
## Ganhos chegam por state.health_gained; ficam na fila enquanto houver cutscene,
## diálogo ou modal e são mostrados um de cada vez.
const BANNER_TIME := 3.6
var host: Node
var state: Node
var button: Button
var caption: Label
var meter: Control
var banner: PanelContainer
var banner_title: Label
var banner_detail: Label
var shown := 0.0
var target := 0
var queue: Array = []
var banner_time := 0.0

func setup(owner_node: Node, on_open: Callable) -> void:
	host = owner_node
	# Busca o autoload pela árvore: a HUD também é carregada por testes antes do registro.
	state = owner_node.get_node("/root/GameState")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button = GameHud.hud_button("Vila 0%", "V", "saude", on_open)
	button.name = "Saude"
	add_child(button)
	caption = button.find_children("*", "Label", true, false)[0]
	meter = Control.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.draw.connect(_draw_meter)
	button.add_child(meter)
	_build_banner()
	target = state.health_percent()
	shown = target
	_refresh()
	state.health_gained.connect(_on_gain)

func _build_banner() -> void:
	banner = PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = EcoTheme.PARCHMENT_PAGE
	style.border_color = EcoTheme.WOOD_OUTLINE
	style.set_border_width_all(2)
	style.border_width_bottom = 4
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.anti_aliasing = false
	banner.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	banner.add_child(column)
	banner_title = EcoTheme.label("", 17, EcoTheme.LEAF_DARK)
	banner_title.add_theme_font_override("font", EcoTheme.DISPLAY)
	column.add_child(banner_title)
	banner_detail = EcoTheme.label("", 14, EcoTheme.BROWN_INK)
	column.add_child(banner_detail)
	banner.visible = false
	add_child(banner)

func _on_gain(id: String, before: int, after: int) -> void:
	queue.append({"id": id, "before": before, "after": after})

func busy() -> bool:
	return host != null and (host.cutscene_active() or not host.dialogue.is_empty() or is_instance_valid(host.modal) or is_instance_valid(host.planner))

func _process(delta: float) -> void:
	if banner_time > 0:
		banner_time -= delta
		banner.modulate.a = minf(1.0, minf(banner_time / 0.4, (BANNER_TIME - banner_time) / 0.25))
		banner.visible = banner_time > 0
	elif not queue.is_empty() and not busy() and visible:
		_show_gain(queue.pop_front())
	if shown < target:
		shown = minf(target, shown + delta * 12.0)
		_refresh()

func _show_gain(gain: Dictionary) -> void:
	target = int(gain.after)
	var data: Dictionary = VillageHealth.ACHIEVEMENTS[gain.id]
	var old_rank := VillageHealth.rank(int(gain.before))
	var new_rank := VillageHealth.rank(int(gain.after))
	banner_title.text = "Saúde de VerdeVale  +%d%%" % (int(gain.after) - int(gain.before))
	var detail := "%s\n%s" % [data.title, VillageHealth.gain_text(gain.id)]
	if new_rank[0] != old_rank[0]:
		detail += "\nNova faixa: " + str(new_rank[1]) + "!"
		banner_title.add_theme_color_override("font_color", EcoTheme.BRASS)
	else:
		banner_title.add_theme_color_override("font_color", EcoTheme.LEAF_DARK)
	banner_detail.text = detail
	banner.size = Vector2.ZERO
	banner_time = BANNER_TIME
	banner.visible = true
	if host != null and host.has_method("_chime"):
		host._chime(990.0)
	if int(gain.after) >= 100 and host != null and host.has_method("_cinema_title"):
		host._cinema_title("VerdeVale modelo", "Selo de vila sustentável conquistado!", 4.5)

func _refresh() -> void:
	caption.text = "Vila %d%%" % roundi(shown)
	meter.queue_redraw()

func _draw_meter() -> void:
	var width := button.size.x - 20
	var rect := Rect2(10, button.size.y - 7, width, 3)
	meter.draw_rect(rect, EcoTheme.WOOD_OUTLINE)
	meter.draw_rect(Rect2(rect.position, Vector2(width * shown / 100.0, 3)), EcoTheme.LEAF)

func layout(view: Vector2, below: Rect2) -> void:
	button.size = button.get_combined_minimum_size()
	button.position = Vector2(below.end.x - button.size.x, below.end.y + 8)
	banner.size = banner.get_combined_minimum_size()
	banner.position = Vector2(below.end.x - banner.size.x, button.position.y + button.size.y + 8)

func rect() -> Rect2:
	return Rect2(button.position, button.size)
