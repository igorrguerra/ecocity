class_name HudIcons
extends RefCounted
## Ícones 20x20 do HUD: grades de 10x10 células de 2 px, contorno escuro e 2-3 cores.
## Usados no painel de missão (contadores), nos botões e na seta de objetivo.
## Cada linha da grade é uma string; "." é transparente e as letras vêm de COLORS.

const SIZE := 20.0
const COLORS := {
	"O": Color("2f1d12"), "W": Color("8a5a33"), "L": Color("cf9a5c"), "D": Color("6b4426"),
	"B": Color("e0b04a"), "G": Color("2f7a45"), "g": Color("8fd06a"), "A": Color("3f8fc4"),
	"a": Color("a9e0f5"), "R": Color("d2483a"), "r": Color("f08a70"), "P": Color("fbf2d9"),
	"K": Color("7c858a"), "k": Color("c9d0d2"), "Y": Color("f2c14e"), "y": Color("fff1b0"),
	"S": Color("e8b48a"),
}
const GRIDS := {
	# Saúde de VerdeVale: gota (água), árvore (mata), pessoas (comunidade) e folha-coração.
	"agua": ["....OO....", "...OaaO...", "...OaaO...", "..OaaAAO..", ".OaaAAAAO.", ".OaAAAAAO.", "OaAAAAAAAO", "OaAAAAAAAO", ".OAAAAAAO.", "..OOOOOO.."],
	"mata": ["...OOOO...", "..OgggGO..", ".OgggGGGO.", "OggGGGGGGO", "OgGGGGGGGO", ".OGGGGGGO.", "..OOWWOO..", "....OWO...", "....OWO...", "..OOOOOOO."],
	"comunidade": [".OO....OO.", "OSSO..OSSO", "OSSO..OSSO", ".OO....OO.", "OAAO..ORRO", "OAAAOORRRO", "OAAAAOrRRO", "OAAAOORRRO", "OAAO..ORRO", ".OO....OO."],
	"saude": ["..OO..OO..", ".OggOOggO.", "OgggggGGgO", "OggggGGGGO", "OgggGGGGGO", ".OgGGGGGO.", "..OGGGGO..", "...OGGO...", "....OO....", "....OW...."],
	# Resíduos: lixeira verde de reciclagem com o triângulo ♻.
	"debris": ["...OOOO...", "OOOOOOOOOO", "OggggggggO", "OOOOOOOOOO", ".OGGPPGGO.", ".OGPPPPGO.", ".OPPGGPPO.", ".OPPPPPPO.", ".OGGGGGGO.", "..OOOOOO.."],
	# Tábuas: pilha de três tábuas.
	"planks": ["OOOOOOOOOO", "OLLLLLLLLO", "OWWDWWWWWO", "OOOOOOOOOO", "OLLLLLLLLO", "OWWWWWDWWO", "OOOOOOOOOO", "OLLLLLLLLO", "OWWDWWWWWO", "OOOOOOOOOO"],
	# Inspecionar: lupa.
	"inspect": [".OOOO.....", "OaPaaO....", "OPaaaO....", "OaaaaO....", "OaaaaO....", ".OOOOO....", ".....OWO..", "......OWO.", ".......OWO", "........O."],
	# Oficina: martelo e chave cruzados.
	"tools": ["OOOO....OO", "OKKKO..OkO", "OKKKO.OkO.", ".OOWOOkO..", "...OWkO...", "...OkWO...", "..OkOOWO..", ".OkO..OWO.", "OkO....OWO", "OO......OO"],
	# Painel do rio: pontezinha sobre a água.
	"bridge": ["O........O", "OO......OO", "OLOOOOOOLO", "OLLLLLLLLO", "OWWWWWWWWO", "OWWOOOOWWO", "OWOaaaaOWO", "OOaaAaaaOO", "aaaaaaAaaa", "aAaaaaaaaA"],
	# Viveiro: muda em vaso.
	"nursery": [".gg....gg.", "gGGg..gGGg", ".gGGggGGg.", "...gGGg...", "....GG....", ".OOOOOOOO.", ".ORRRRRRO.", "..OrRRRO..", "..ORRRRO..", "...OOOO..."],
	# Canteiro: pá e broto.
	"garden": [".OO...gg..", ".OWO.gGGg.", ".OWO..gG..", ".OWO.gGG..", ".OWO..G...", "OKKKO.G...", "OKKKO.G...", ".OKO.WWWW.", "..O.WWWWWW", "...WWWWWWW"],
	# Regar: regador com gota.
	"can": [".......aA.", "......aAAA", "..OOO..AA.", ".O...O....", "OOOOOOO..O", "OAaAAAAOOO", "OAaAAAAOO.", "OAAAAAAO..", "OAAAAAAO..", ".OOOOOO..."],
	# Ponto de água / encher o regador: gota grande.
	"tap": ["....OO....", "...OAAO...", "...OAAO...", "..OaAAAO..", ".OaAAAAAO.", ".OaAAAAAO.", ".OPaAAAAO.", ".OaaAAAAO.", "..OAAAAO..", "...OOOO..."],
	# Amostra: tubo de ensaio com água.
	"sample": ["..OOOOOO..", "...OPPO.A.", "...OPPOAAA", "...OPPO.A.", "...OaaO...", "...OAAO...", "...OAAO...", "...OAAO...", "....OO....", ".........."],
	# Tiras de teste: cartela com faixas coloridas.
	"strips": ["..........", "OOOOOOOOOO", "OPPPPPPPPO", "ORRPYYPGGO", "ORRPYYPGGO", "OPPPPPPPPO", "OPPPPPPPPO", "OPPPPPPPPO", "OOOOOOOOOO", ".........."],
	# Registro: volante de válvula.
	"valve": ["..OOOOOO..", ".ORROORRO.", "OR.ORRO.RO", "ORO.RR.ORO", "OORRKKRROO", "OORRKKRROO", "ORO.RR.ORO", "OR.ORRO.RO", ".ORROORRO.", "..OOOOOO.."],
	# Barreira: boia sobre a água.
	"barrier": ["..OOOOOO..", ".ORRPPRRO.", "ORO....ORO", "OPO....OPO", "OPO....OPO", "ORO....ORO", ".ORRPPRRO.", "..OOOOOO..", "aaaaaaaaaa", ".aAaaAaaA."],
	# Cisterna / filtro: caixa d'água sobre pés.
	"cistern": ["..OOOOOO..", ".OKKKKKKO.", "OAAAAAAAAO", "OAaAAAAAAO", "OAaAAAAAAO", "OAAAAAAAAO", "OOOOOOOOOO", ".OWO..OWO.", ".OWO..OWO.", ".OOO..OOO."],
	# Lia / conversar: balão de fala com "!".
	"lia": [".OOOOOOOO.", "OPPPPPPPPO", "OPPPGGPPPO", "OPPPGGPPPO", "OPPPGGPPPO", "OPPPPPPPPO", "OPPPGGPPPO", ".OOPOOOOO.", "..OPO.....", "..OO......"],
	# Saída: porta com seta.
	"exit": ["OOOOOO....", "OWWWWO....", "OWLLWO.O..", "OWLLWOOGO.", "OWWWBGGGGO", "OWWWWOOGO.", "OWWWWO.O..", "OWWWWO....", "OWWWWO....", "OOOOOO...."],
	# Contadores e botões.
	"hose": ["..OOOOOO..", ".OGGGGGGO.", "OGgOOOOgGO", "OGO....OGO", "OGO....OGO", "OGgOOOOgGO", ".OGGGGGGOO", "..OOOOOOkO", ".......OkO", "........O."],
	"backpack": ["...OOOO...", "..OO..OO..", ".OWWWWWWO.", "OWLLLLLLWO", "OWWWWWWWWO", "OWOOOOOOWO", "OWOBBBBOWO", "OWOOOOOOWO", "OWWWWWWWWO", ".OOOOOOOO."],
	"hint": ["..OOOOOO..", ".OYyyYYYO.", "OYyYYYYYYO", "OYYYYYYYYO", "OYYYYYYYYO", ".OYYYYYYO.", "..OYYYYO..", "..OkkkkO..", "..OKKKKO..", "...OOOO..."],
	"menu": ["..........", "OOOOOOOOOO", "OPPPPPPPPO", "OOOOOOOOOO", "OPPPPPPPPO", "OOOOOOOOOO", "OPPPPPPPPO", "OOOOOOOOOO", "..........", ".........."],
	"flag": ["OO........", "OOOOOOOO..", "OORRRRRRO.", "OORrRRRRRO", "OORRRRRRO.", "OOOOOOOO..", "OO........", "OO........", "OO........", "OOOO......"],
}
## Rótulo curto exibido abaixo da distância no medalhão da borda.
const LABELS := {
	"debris": "Resíduos", "planks": "Tábuas", "inspect": "Inspecionar", "tools": "Oficina",
	"bridge": "Passagem", "nursery": "Viveiro", "garden": "Canteiro", "can": "Regar",
	"tap": "Água", "sample": "Amostra", "strips": "Tiras", "valve": "Registro",
	"barrier": "Barreira", "cistern": "Cisterna", "lia": "Lia", "exit": "Saída", "flag": "",
}

static func has_icon(id: String) -> bool:
	return GRIDS.has(id)

static func label_for(id: String) -> String:
	return LABELS.get(id, "")

## Desenha o ícone com o canto superior esquerdo em origin; scale multiplica a célula de 2 px.
static func draw(canvas: CanvasItem, id: String, origin: Vector2, scale: float = 1.0) -> void:
	var rows: Array = GRIDS.get(id, GRIDS.flag)
	var unit := 2.0 * scale
	origin = origin.round()
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			var key := row[x]
			if key == ".":
				x += 1
				continue
			# Junta células vizinhas da mesma cor num só retângulo.
			var run := 1
			while x + run < row.length() and row[x + run] == key:
				run += 1
			canvas.draw_rect(Rect2(origin + Vector2(x, y) * unit, Vector2(run, 1) * unit), COLORS[key])
			x += run

## Desenha só a silhueta do ícone (todas as células não transparentes numa cor).
static func draw_silhouette(canvas: CanvasItem, id: String, origin: Vector2, color: Color, scale: float = 1.0) -> void:
	var rows: Array = GRIDS.get(id, GRIDS.flag)
	var unit := 2.0 * scale
	origin = origin.round()
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			if row[x] == ".":
				x += 1
				continue
			var run := 1
			while x + run < row.length() and row[x + run] != ".":
				run += 1
			canvas.draw_rect(Rect2(origin + Vector2(x, y) * unit, Vector2(run, 1) * unit), color)
			x += run

## Ícone centrado em `center`, com contorno claro de `halo` px (legível sobre o mapa).
## Escalas inteiras (1, 2...) ou 1,5 mantêm cada célula num número inteiro de pixels.
static func draw_outlined(canvas: CanvasItem, id: String, center: Vector2, scale: float = 1.0, outline: Color = Color("fbf2d9"), halo: int = 1) -> Vector2:
	var origin := (center - Vector2.ONE * SIZE * scale * 0.5).round()
	for offset in [Vector2(-halo, 0), Vector2(halo, 0), Vector2(0, -halo), Vector2(0, halo)]:
		draw_silhouette(canvas, id, origin + offset, outline, scale)
	draw(canvas, id, origin, scale)
	return origin

## Control de tamanho fixo que mostra um ícone (troque com set_meta("icon", ...) + queue_redraw()).
static func view(id: String, scale: float = 1.0) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2.ONE * SIZE * scale
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.set_meta("icon", id)
	node.draw.connect(func() -> void: draw(node, str(node.get_meta("icon")), Vector2.ZERO, scale))
	return node
