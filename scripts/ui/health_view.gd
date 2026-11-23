class_name HealthView
extends VBoxContainer
## Conteúdo do painel "Saúde de VerdeVale": total, faixa da vila, vista da vila que
## esverdeia com o progresso, quatro indicadores e a lista de conquistas.
## Usado no jogo (moldura de madeira dos modais) e no menu principal.
const WIDTH := 700.0
var done: Array = []
var shown_percent := 0.0
var target_percent := 0
var vista: Control

static func create(achievements: Array, animate_from: int = -1) -> HealthView:
	var view := HealthView.new()
	view.done = achievements.duplicate()
	view.target_percent = VillageHealth.percent(view.done)
	view.shown_percent = float(view.target_percent if animate_from < 0 else animate_from)
	view._build()
	return view

func _build() -> void:
	add_theme_constant_override("separation", 10)
	custom_minimum_size.x = WIDTH
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	add_child(head)
	var big := EcoTheme.label("%d%%" % target_percent, 46, EcoTheme.BROWN_INK)
	big.add_theme_font_override("font", EcoTheme.DISPLAY)
	head.add_child(big)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var current := VillageHealth.rank(target_percent)
	var rank_label := EcoTheme.label(str(current[1]), 24, EcoTheme.LEAF_DARK)
	rank_label.add_theme_font_override("font", EcoTheme.DISPLAY)
	titles.add_child(rank_label)
	var next := VillageHealth.next_rank(target_percent)
	var subtitle := str(current[2]) if next.is_empty() else "%s  Próxima faixa: %s, em %d%%." % [current[2], next[1], next[0]]
	var note := EcoTheme.label(subtitle, 15, EcoTheme.BROWN_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(note)
	vista = Control.new()
	vista.custom_minimum_size = Vector2(WIDTH, 96)
	vista.draw.connect(_draw_vista)
	add_child(vista)
	var bars := GridContainer.new()
	bars.columns = 2
	bars.add_theme_constant_override("h_separation", 22)
	bars.add_theme_constant_override("v_separation", 8)
	add_child(bars)
	var totals := VillageHealth.points(done)
	for indicator in VillageHealth.INDICATORS:
		bars.add_child(_indicator_row(indicator, int(totals[indicator])))
	add_child(EcoTheme.section_header("Conquistas"))
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 18)
	list.add_theme_constant_override("v_separation", 4)
	add_child(list)
	for id in VillageHealth.ACHIEVEMENTS:
		list.add_child(_achievement_row(id))

func _indicator_row(indicator: String, value: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size.x = WIDTH * 0.5 - 12
	row.add_child(HudIcons.view(indicator if HudIcons.has_icon(indicator) else "debris"))
	var name_label := EcoTheme.label(VillageHealth.NAMES[indicator], 17, EcoTheme.BROWN_INK)
	name_label.custom_minimum_size.x = 100
	row.add_child(name_label)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(150, 18)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(_draw_bar.bind(bar, indicator, value))
	row.add_child(bar)
	row.add_child(EcoTheme.label("%d/%d" % [value, VillageHealth.INDICATOR_MAX], 15, EcoTheme.BROWN_MUTED))
	return row

## Barra em cinco segmentos de 5%, no estilo dos contadores da HUD.
func _draw_bar(bar: Control, indicator: String, value: int) -> void:
	var segments := 5
	var width := (bar.size.x - (segments - 1) * 3) / segments
	var color: Color = VillageHealth.COLORS[indicator]
	for i in segments:
		var rect := Rect2(i * (width + 3), 0, width, bar.size.y)
		bar.draw_rect(rect, EcoTheme.WOOD_OUTLINE)
		var inner := rect.grow(-2)
		bar.draw_rect(inner, EcoTheme.PARCHMENT_DEEP)
		var fill := clampf((value - i * 5) / 5.0, 0.0, 1.0)
		if fill > 0:
			bar.draw_rect(Rect2(inner.position, Vector2(inner.size.x * fill, inner.size.y)), color)
			bar.draw_rect(Rect2(inner.position, Vector2(inner.size.x * fill, 3)), color.lightened(0.35))

func _achievement_row(id: String) -> Control:
	var data: Dictionary = VillageHealth.ACHIEVEMENTS[id]
	var got := done.has(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size.x = WIDTH * 0.5 - 10
	var mark := EcoTheme.label("✓" if got else "·", 16, EcoTheme.SUCCESS_GREEN if got else EcoTheme.BROWN_MUTED)
	mark.custom_minimum_size.x = 14
	row.add_child(mark)
	var text := str(data.title)
	if not got and data.has("side"):
		text = {"tiago": "Um menino na praça junta latas...", "cida": "Uma horta perto da trilha precisa de ajuda", "bento": "O pescador do rio espera notícias do córrego"}[data.side]
	elif not got:
		text = "Capítulo %d: %s" % [data.chapter, data.title]
	var caption := EcoTheme.label(text, 14, EcoTheme.BROWN_INK if got else EcoTheme.BROWN_MUTED)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	if got:
		row.add_child(EcoTheme.label(VillageHealth.gain_text(id).replace("  ", " "), 12, EcoTheme.LEAF_DARK))
	return row

func _process(delta: float) -> void:
	if shown_percent < target_percent:
		shown_percent = minf(target_percent, shown_percent + delta * 30.0)
		vista.queue_redraw()

## Vista da vila: o mesmo rio, casas e árvores do jogo; a cor volta conforme a saúde.
func _draw_vista() -> void:
	var size := vista.size
	var health := shown_percent / 100.0
	var dry := Color("a8a07a")
	var lush := Color("7fb85e")
	vista.draw_rect(Rect2(Vector2.ZERO, size), EcoTheme.WOOD_OUTLINE)
	var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	vista.draw_rect(inner, dry.lerp(lush, health))
	# Céu: do cinza da cheia ao azul limpo.
	vista.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 26)), Color("9aa3a8").lerp(Color("9fd0e8"), health))
	# Rio: de turvo a azul.
	var river_x := inner.position.x + inner.size.x * 0.62
	vista.draw_rect(Rect2(river_x, 26, 34, inner.size.y - 24), Color("6c6447").lerp(Color("4f9fc0"), health))
	for y in range(34, int(inner.size.y), 12):
		vista.draw_line(Vector2(river_x + 6 + (y % 3) * 4, y), Vector2(river_x + 16 + (y % 3) * 4, y), Color(1, 1, 1, 0.35 * health), 2)
	# Ponte (aparece com a primeira conquista do capítulo 1).
	if done.has("ponte_sem_cortes"):
		vista.draw_rect(Rect2(river_x - 4, 58, 42, 8), EcoTheme.WOOD)
		vista.draw_rect(Rect2(river_x - 4, 58, 42, 2), EcoTheme.WOOD_HIGHLIGHT)
	# Casas da vila.
	for i in 4:
		var x := 40.0 + i * 70.0
		vista.draw_rect(Rect2(x, 48, 40, 30), Color("ecdcb0"))
		vista.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 50), Vector2(x + 20, 34), Vector2(x + 44, 50)]), [Color("c26b4f"), Color("5d7f91"), Color("a88a5a"), Color("4f8a5c")][i])
		vista.draw_rect(Rect2(x + 15, 62, 10, 16), Color("6b4a33"))
	# Árvores: cada 10% acende mais uma, e os ipês florescem no fim.
	for i in 10:
		var x := 340.0 + (i % 5) * 52.0 + (i / 5) * 24.0
		if x > river_x - 12 and x < river_x + 46: x += 60
		var y := 46.0 + (i / 5) * 26.0
		var alive := health * 10.0 > i
		var crown := Color("4f8a43") if alive else Color("8c8468")
		if alive and i % 4 == 0 and health >= 0.75: crown = Color("f2c84b")
		vista.draw_rect(Rect2(x - 2, y + 8, 5, 12), Color("6b4a33"))
		vista.draw_circle(Vector2(x, y + 4), 10 if alive else 7, crown)
	# Moldura de leitura: percentual atual.
	var tag := "%d%%" % roundi(shown_percent)
	vista.draw_string(EcoTheme.DISPLAY, Vector2(inner.end.x - 64, 20), tag, HORIZONTAL_ALIGNMENT_RIGHT, 56, 18, EcoTheme.BROWN_INK)
