extends Node2D
## Pequena fatia jogável: explorar, conversar, ganhar equipamento e testar uma solução.
const LIA_POSITION := Vector2(540, 510)
const BOARD_POSITION := VillageWorld.BOARD_POSITION
const NURSERY_POSITION := VillageWorld.NURSERY_POSITION
## Portão da Oficina comunitária (VillageWorld.HOUSES[1]) e onde o jogador reaparece ao sair.
const WORKSHOP_DOOR := Vector2(744, 360)
const WORKSHOP_EXIT := Vector2(744, 376)
const PLANT_POSITION := Vector2(1352, 652)
const PACK_POSITIONS := {"praca": Vector2(310, 450), "oficina": Vector2(744, 650), "trilha": Vector2(600, 830), "associacao": Vector2(348, 940), "pomar": Vector2(780, 900), "margem": Vector2(920, 760)}
var task := FirstTask.new()
var persist_progress := true
var player_position := Vector2(440, 500)
var facing := Vector2.DOWN
## Testes e capturas simulam as teclas de movimento (Vector2.INF = teclado real).
var move_override := Vector2.INF
## Soltar uma das teclas da diagonal um instante antes da outra não deve virar o personagem para reto.
const DIAGONAL_GRACE := 0.08
var diagonal_grace := 0.0
var last_move_input := Vector2.ZERO
var walking := false
var walk_time := 0.0
var moved := false
var world: VillageWorld
var actors: Node2D
var camera: Camera2D
var hud: CanvasLayer
var objective_label: Label
var inventory_label: Label
var context_label: Label
var toast_label: Label
var toast_time := 0.0
var game_hud: GameHud
var objective_arrow: ObjectiveArrow
var planner: RoutePlanner
var modal: Control
var modal_kind := ""
var modal_column: VBoxContainer
var modal_body: Label
var pause_menu: PauseMenu
var dialogue: Array[Dictionary] = []
var dialogue_index := 0
var dialogue_callback: Callable
var dialogue_text: Label
var dialogue_portrait: TextureRect
var dialogue_speaker: Label
var dialogue_panel: Control
var dialogue_box: Control
var dialogue_role: Label
var dialogue_tag: PanelContainer
var dialogue_frame: Panel
var dialogue_glow: TextureRect
var dialogue_counter: Label
var dialogue_hint: Label
var dialogue_arrow: Control
var dialogue_key: PanelContainer
var dialogue_tween: Tween
var dialogue_character := ""
const DIALOGUE_CARD := Rect2(112, 506, 1056, 196)
const DIALOGUE_CHARS_PER_SECOND := 50.0
var backpack_button: Button
var player_visual: Node2D
var lia_visual: Node2D
var prop_layer: Node2D
var pack_visuals: Dictionary = {}
var cached_nearby: Dictionary = {}
## Rótulos de mundo desenhados no último quadro (para testes de sobreposição com o balão).
var drawn_markers: Array[String] = []
var last_player_frame := -99
var last_player_facing := Vector2.ZERO
var last_equipped := false
var last_lia_facing := Vector2.ZERO
var marker_signature := 0
var interaction_revision := -1
var interaction_options: Array = []
var field_action := FieldAction.new()
var tutorial_plot := 0
## Minijogo de plantio aberto (janela de madeira em `modal`, kind "planting").
var planting: PlantingMinigame
## Canteiro do tutorial (Missão 1) desenhado por cima do chão da vila.
var plot_layer: Node2D
var action_locked := false
var handoff_active := false
var handoff_time := 0.0
var handoff_start := Vector2.ZERO
var handoff_target := Vector2.ZERO
var handoff_bag: Node2D
var visual_redraws := 0
var notification: AudioStreamPlayer
# Cutscenes: Lia pode se mover, a câmera segue um roteiro e o HUD sai de cena.
var lia_position := LIA_POSITION
var lia_walking := false
var lia_walk_time := 0.0
var lia_facing_override := Vector2.ZERO
var last_lia_step := -2
var cutscene: Cutscene
var cine_cam := Vector2.ZERO
var cine_zoom := 1.5
var cine_shake := 0.0
## Relógio do tremor: o ruído recomeça a cada impacto.
var cine_shake_time := 0.0
var cinema: CanvasLayer
var cinema_bars: Array[ColorRect] = []
var cinema_title: Label
var cinema_sub: Label
var cinema_title_time := 0.0
var cinema_title_duration := 0.0
var cinema_skip: Label
var hud_chrome: Array[CanvasItem] = []
var hud_chrome_state: Array[bool] = []
var weather: RainLayer
var rain_on := false
var rain_alpha := 0.0
var rain_time := 0.0
var tint: CanvasModulate
# Interior da oficina: mesmo nó da cena, fora dos limites do mapa (ver workshop_interior.gd).
var interior: WorkshopInterior
var inside_workshop := false
var door_busy := false
var door_fade: ColorRect
var location_label: Label
var villagers: Villagers

func _ready() -> void:
	AudioManager.follow_environment(self)
	tree_exiting.connect(AudioManager.set_weather.bind("clear"))
	# Sair da cena (menu, reinício) corta o trovão já: nada de voz/pendência no menu.
	tree_exiting.connect(AudioManager.stop_thunder.bind(0.0))
	AudioManager.play_music(_music_id())
	AudioManager.set_calm(false)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world = _create_world()
	world.z_index = -2000
	add_child(world)
	actors = Node2D.new()
	actors.z_index = 1800
	actors.draw.connect(_on_actors_draw)
	add_child(actors)
	camera = Camera2D.new()
	camera.position = player_position - Vector2(0, 100)
	camera.zoom = Vector2(1.5, 1.5)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world.bounds().size.x)
	camera.limit_bottom = int(world.bounds().size.y)
	camera.position_smoothing_enabled = false
	add_child(camera)
	hud = CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	_build_hud()
	for child in hud.get_children():
		if child is CanvasItem: hud_chrome.append(child)
	_build_cinema()
	if persist_progress and not GameState.return_to_village and get_script().resource_path == "res://scripts/exploration/exploration.gd":
		var saved: Dictionary = GameState.village_progress
		if saved.get("task") is Dictionary: task.restore(saved.task)
		if saved.get("plot") is int or saved.get("plot") is float: tutorial_plot = clampi(int(saved.plot), 0, 2)
		world.bridge_built = task.bridge_built
		world.planted = task.stage == FirstTask.Stage.COMPLETE
		world.queue_redraw()
	if GameState.return_to_village and get_script().resource_path == "res://scripts/exploration/exploration.gd":
		GameState.return_to_village = false
		task.has_backpack = true
		task.has_seed_kit = true
		task.bridge_built = true
		task.repaired_tools = true
		task.inspected.assign(["bank", "support"])
		task.planks = 1
		task.route_indices = [0, 1]
		task.collected.assign(FirstTask.PACKS)
		task.stage = FirstTask.Stage.COMPLETE
		world.bridge_built = true
		world.planted = true
		world.queue_redraw()
	_build_visuals()
	villagers = Villagers.new()
	add_child(villagers)
	villagers.setup(self, "clareira" if world is RestorationWorld else "vila")
	_update_hud()
	_sync_visuals()
	if get_script().resource_path == "res://scripts/exploration/exploration.gd" and GameState.show_village_intro:
		GameState.show_village_intro = false
		_opening_scene()

func _opening_scene() -> void:
	var landing := Vector2(452, 510)
	cine_cam = Vector2(1040, 485)
	camera.position = cine_cam
	camera.zoom = Vector2.ONE * 1.42
	play_cutscene([
		{"do": "tint", "color": Color("f5e4ca"), "t": 0.05},
		{"do": "title", "text": "Vila do Ipê", "sub": "A manhã depois da cheia", "t": 2.8},
		{"do": "say", "pages": [
			CharacterArt.page("Lia, aqui é o Carlos. A cheia levou a passagem. O viveiro ficou do outro lado, e sem ele a vila perde as mudas destinadas às margens do rio.", "carlos", "worried"),
			CharacterArt.page("Estou vendo os apoios da ponte daqui. Se a gente medir o que resistiu e recuperar as peças espalhadas pela vila, dá para abrir uma passagem sem derrubar a mata.", "lia", "thinking")
		]},
		{"do": "cam", "to": Vector2(515, 436), "zoom": 1.68, "t": 2.1, "wait": false},
		{"do": "tint", "color": Color.WHITE, "t": 2.1},
		{"do": "walk", "who": "player", "to": landing, "t": 1.2, "wait": false},
		{"do": "sync"},
		{"do": "face", "who": "player", "dir": Vector2.RIGHT},
		{"do": "face", "who": "lia", "dir": Vector2.LEFT},
		{"do": "say", "pages": [
			CharacterArt.page("Que bom que você chegou. Junte as tábuas que os moradores separaram, examine os dois apoios e passe na oficina. No painel do rio podemos traçar um caminho resistente para o carrinho de mudas.", "lia", "happy"),
			CharacterArt.page("Quando chegarmos ao viveiro, você vai encontrar terra, sementes e ferramentas para preparar o canteiro, plantar e regar. O primeiro ipê vai marcar a reabertura da passagem.", "lia", "happy"),
			CharacterArt.page("Uma coisa de cada vez. Venha até mim quando estiver pronto. Separei uma mochila para você levar as tábuas.", "lia", "happy")
		]},
		{"do": "cam", "to": landing - Vector2(0, 100), "zoom": 1.5, "t": 0.6}
	])

func _create_world() -> VillageWorld:
	return VillageWorld.new()

func _hud_text(text: String, rect: Rect2, size: int, color: Color) -> Label:
	var label := EcoTheme.label(text, size, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.12, 0.09, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.09, 0.65))
	label.add_theme_constant_override("outline_size", 4)
	EcoTheme.place(label, rect)
	hud.add_child(label)
	return label

## HUD em componentes (scripts/ui/game_hud.gd e objective_arrow.gd). Os labels e o
## botão da mochila continuam expostos com os mesmos nomes para os capítulos e testes.
func _build_hud() -> void:
	game_hud = GameHud.new()
	hud.add_child(game_hud)
	game_hud.build(self, _chapter_title(), {"hint": _open_hint, "inventory": _inventory, "pause": _pause, "health": _open_health})
	objective_label = game_hud.objective_label
	inventory_label = game_hud.inventory_label
	context_label = game_hud.context_label
	toast_label = game_hud.toast_label
	backpack_button = game_hud.backpack_button
	location_label = game_hud.region_label
	objective_arrow = ObjectiveArrow.new()
	objective_arrow.host = self
	hud.add_child(objective_arrow)

func _process(delta: float) -> void:
	_update_cinema(delta)
	if cutscene != null and cutscene.active:
		walking = false
		lia_walking = false
		cutscene.advance(delta)
		_apply_cine_camera()
		_sync_visuals()
		return
	var had_action := field_action.active
	if had_action:
		field_action.advance(delta)
		if field_action.active and field_action.lead > 0.0 and player_position != field_action.actor_goal():
			# Passos até o alvo antes do gesto; colisões continuam valendo.
			_move(field_action.actor_goal() - player_position)
			field_action.actor = player_position
	if had_action or action_locked:
		_sync_pack_visibility()
		player_visual.queue_redraw()
	action_locked = field_action.active
	toast_time = maxf(0, toast_time - delta)
	toast_label.visible = toast_time > 0 and dialogue.is_empty() and not handoff_active and not field_action.active and not is_instance_valid(modal) and not is_instance_valid(planner)
	walking = false
	if handoff_active:
		_tick_handoff(delta)
	game_hud.interaction_allowed = dialogue.is_empty() and not handoff_active and not field_action.active and not is_instance_valid(modal) and not is_instance_valid(planner)
	if not action_locked and not handoff_active and not door_busy and not GameState.transitioning and not is_instance_valid(planner) and not is_instance_valid(modal) and dialogue.is_empty() and (get_window().has_focus() or move_override != Vector2.INF):
		var direction := move_override if move_override != Vector2.INF else Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if direction != Vector2.ZERO:
			_update_walk_facing(direction, delta)
			if direction != last_move_input:
				# Nova direção começa em pixel inteiro: x e y passam a mudar juntos na diagonal.
				var snapped := player_position.round()
				if can_stand(snapped):
					player_position = snapped
			last_move_input = direction
			var before := player_position
			_move(walk_velocity(direction, Input.is_physical_key_pressed(KEY_SHIFT)) * minf(delta, 0.05))
			var distance := player_position.distance_to(before)
			walking = distance > 0.05
			moved = moved or walking
			walk_time += distance / 148.0
			if inside_workshop and interior.at_exit(player_position): exit_workshop()
		else:
			last_move_input = Vector2.ZERO
	var camera_target := player_position - Vector2(0, 100)
	var cinematic_weight := minf(smoothstep(0.0, 0.6, handoff_time), 1.0 - smoothstep(2.25, 2.85, handoff_time)) if handoff_active else 0.0
	camera.zoom = Vector2.ONE * (1.5 + 0.55 * cinematic_weight)
	camera_target = camera_target.lerp((player_position + lia_position) * 0.5 - Vector2(0, 28), cinematic_weight)
	camera.position = camera_target.round()
	if inside_workshop:
		camera.zoom = Vector2.ONE * WorkshopInterior.ZOOM
		camera.position = interior.camera_center()
	hud.visible = not handoff_active
	var nearby := nearest_interaction()
	cached_nearby = nearby
	if dialogue.is_empty() and not is_instance_valid(planner):
		game_hud.set_interaction(str(nearby.get("label", "")) if not nearby.is_empty() else "")
	game_hud.note_movement(walking, delta)
	_sync_visuals()

## Facing ao andar: diagonal preservada, com tolerância de DIAGONAL_GRACE quando uma tecla é solta antes.
func _update_walk_facing(direction: Vector2, delta: float) -> void:
	var wanted := CharacterArt.facing8(direction)
	if wanted.x != 0 and wanted.y != 0:
		diagonal_grace = DIAGONAL_GRACE
		facing = wanted
	elif diagonal_grace > 0.0 and facing.x != 0 and facing.y != 0 and (wanted.x == facing.x or wanted.y == facing.y):
		diagonal_grace -= delta
	else:
		diagonal_grace = 0.0
		facing = wanted

## Velocidade de caminhada (Shift corre). Normalizada: na diagonal não anda mais rápido.
func walk_velocity(direction: Vector2, running: bool = false) -> Vector2:
	return direction.normalized() * (220.0 if running else 148.0)

func _move(amount: Vector2) -> void:
	var next := player_position + Vector2(amount.x, 0)
	if can_stand(next):
		player_position.x = next.x
	next = player_position + Vector2(0, amount.y)
	if can_stand(next):
		player_position.y = next.y

func can_stand(point: Vector2) -> bool:
	if inside_workshop:
		return interior.can_stand(point)
	return world.can_stand(point) and point.distance_to(lia_position) > 24 and (villagers == null or not villagers.blocks(point))

func _input(event: InputEvent) -> void:
	if cutscene != null and cutscene.active:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				cutscene.skip()
				get_viewport().set_input_as_handled()
			elif not dialogue.is_empty() and event.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
				_press_dialogue()
				get_viewport().set_input_as_handled()
		return
	if field_action.active and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		field_action.cancel()
		_sync_pack_visibility()
		action_locked = false
		player_visual.queue_redraw()
		_toast("Ação cancelada. Nenhum item foi gasto.")
		get_viewport().set_input_as_handled()
		return
	if action_locked or handoff_active or door_busy or GameState.transitioning or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.alt_pressed and event.keycode == KEY_ENTER:
		return
	if is_instance_valid(planner):
		return
	if not dialogue.is_empty():
		if event.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			_press_dialogue()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(modal):
		if modal_kind == "pause" and is_instance_valid(pause_menu):
			if pause_menu.handle_key(event):
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE or (event.keycode == KEY_I and modal_kind == "inventory") or (event.keycode == KEY_M and modal_kind == "map") or (event.keycode == KEY_J and modal_kind == "journal") or (event.keycode == KEY_H and modal_kind == "hint"):
			_close_modal()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB:
			EcoTheme.cycle_focus(modal, event.shift_pressed)
			get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_E:
			interact()
			get_viewport().set_input_as_handled()
		KEY_M:
			_open_map()
			get_viewport().set_input_as_handled()
		KEY_H:
			_open_hint()
			get_viewport().set_input_as_handled()
		KEY_J:
			_open_journal()
			get_viewport().set_input_as_handled()
		KEY_I:
			_inventory()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			_pause()
			get_viewport().set_input_as_handled()
		KEY_V:
			_open_health()
			get_viewport().set_input_as_handled()

func _interaction_candidates() -> Array:
	var options: Array = [{"id": "lia", "position": lia_position, "label": "Conversar com Lia"}, {"id": "board", "position": BOARD_POSITION, "label": "Examinar painel da passagem"}, {"id": "nursery", "position": NURSERY_POSITION, "label": "Abrir armário do viveiro"}, {"id": "plant", "position": PLANT_POSITION, "label": ("Regar muda" if tutorial_plot >= 2 else "Plantar ipê") if task.stage == FirstTask.Stage.PLANT else "Examinar canteiro"}]
	if task.stage == FirstTask.Stage.INSPECT:
		if not task.inspected.has("bank"): options.append({"id": "bank", "position": VillageWorld.HEAD_INSPECT_POINT, "label": "Inspecionar cabeceira da ponte"})
		if not task.inspected.has("support"): options.append({"id": "support", "position": VillageWorld.SUPPORT_INSPECT_POINT, "label": "Inspecionar apoio antigo"})
	if is_instance_valid(interior):
		options.append({"id": "workshop_door", "position": WORKSHOP_DOOR, "label": "Entrar na oficina"})
	for id in PACK_POSITIONS:
		if not task.collected.has(id):
			options.append({"id": id, "position": PACK_POSITIONS[id], "label": "Recolher materiais reaproveitáveis"})
	for prop in world.props:
		if prop.kind == "sign":
			options.append({"id": prop.id, "position": prop.position + Vector2(48, 8), "label": "Ler placa", "message": prop.text})
	return options

func _interaction_revision() -> int:
	return hash([task.stage, task.collected.size(), task.inspected.size(), tutorial_plot])

## Candidatos de interação com cache por revisão (mesmas posições do mapa e dos marcadores).
func _current_candidates() -> Array:
	var revision := hash([_interaction_revision(), inside_workshop, villagers.revision() if villagers != null else 0])
	if revision != interaction_revision:
		interaction_revision = revision
		interaction_options = interior.interaction_options(task.stage) if inside_workshop else _interaction_candidates()
		if not inside_workshop and villagers != null:
			interaction_options = interaction_options + villagers.candidates()
	return interaction_options

func nearest_interaction() -> Dictionary:
	var nearest: Dictionary = {}
	var best := 76.0
	for option in _current_candidates():
		var distance: float = player_position.distance_to(option.position)
		if distance < best:
			nearest = option
			best = distance
	return nearest

# --- Seta de objetivo ------------------------------------------------------------------
# Os alvos saem de _current_candidates() (as mesmas posições de interação usadas pelo
# mapa e pelos marcadores), filtrados pelos ids do estágio atual em _objective_ids().
# restoration.gd sobrescreve _objective_ids() e _objective_style().

## Ids das interações que avançam o estágio atual da Missão 1.
func _objective_ids() -> Array:
	match task.stage:
		FirstTask.Stage.MEET_LIA, FirstTask.Stage.COMPLETE: return ["lia"]
		FirstTask.Stage.COLLECT: return FirstTask.PACKS
		FirstTask.Stage.INSPECT: return ["bank", "support"]
		FirstTask.Stage.REPAIR: return _workshop_objective_ids()
		FirstTask.Stage.PLAN: return ["board"]
		FirstTask.Stage.REACH_NURSERY: return ["nursery"]
		FirstTask.Stage.PLANT: return ["plant"]
	return []

## Etapa REPAIR com o interior da oficina (workshop_interior.gd):
## - fora: aponta para o portão (candidato "workshop_door", em WORKSHOP_DOOR);
## - dentro (inside_workshop): aponta para a bancada (candidato "workbench" do interior);
## - sem interior: cai no candidato "workshop" antigo, se existir.
func _workshop_objective_ids() -> Array:
	if inside_workshop:
		return ["workbench"]
	for option in _current_candidates():
		if option.id == "workshop_door":
			return ["workshop_door"]
	return ["workshop"]

## Ícone do alvo e deslocamento do marcador (o mesmo usado por _marker no mundo).
func _objective_style(id: String) -> Dictionary:
	if FirstTask.PACKS.has(id): return {"icon": "planks"}
	match id:
		"lia": return {"icon": "lia", "anchor": Vector2(0, -33)}
		"bank", "support": return {"icon": "inspect"}
		"workshop", "workshop_door", "workbench": return {"icon": "tools"}
		"workshop_exit": return {"icon": "exit"}
		"board": return {"icon": "bridge", "anchor": Vector2(0, -28)}
		"nursery": return {"icon": "nursery", "anchor": Vector2(0, -16)}
		"plant": return {"icon": "garden", "anchor": Vector2(0, -16)}
	return {"icon": "flag"}

## Todos os alvos pendentes do estágio: [{id, position, anchor, icon}].
func objective_targets() -> Array:
	var wanted := _objective_ids()
	var targets: Array = []
	for option in _current_candidates():
		if wanted.has(option.id):
			var style := _objective_style(option.id)
			targets.append({"id": option.id, "position": option.position, "anchor": option.position + style.get("anchor", Vector2.ZERO), "icon": style.icon, "label": style.get("label", HudIcons.label_for(style.icon))})
	# Dentro da oficina com o próximo objetivo lá fora: aponta para a saída (capacho).
	if targets.is_empty() and not wanted.is_empty() and inside_workshop:
		for option in _current_candidates():
			if option.id == "workshop_exit":
				targets.append({"id": option.id, "position": option.position, "anchor": option.position, "icon": "exit", "label": HudIcons.label_for("exit")})
	return targets

## Alvo pendente mais próximo do jogador ({} quando não há objetivo no mapa).
func objective_target_info() -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	for target in objective_targets():
		var distance := player_position.distance_squared_to(target.position)
		if distance < best_distance:
			best_distance = distance
			best = target
	return best

## Posição do próximo objetivo no mundo, ou Vector2.INF quando não há.
func objective_target() -> Vector2:
	var info := objective_target_info()
	return info.position if not info.is_empty() else Vector2.INF

## Diálogo, cena, modal, painel, entrega ou ação em andamento: a seta e as dicas somem.
func ui_busy() -> bool:
	return cutscene_active() or handoff_active or field_action.active or GameState.transitioning or not dialogue.is_empty() or is_instance_valid(modal) or is_instance_valid(planner)

func interact() -> void:
	if cutscene_active() or field_action.active or handoff_active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var object := nearest_interaction()
	if object.is_empty():
		_toast("Aproxime-se da Lia, de um objeto ou de uma placa e pressione E.")
		return
	var id: String = object.id
	if villagers != null and villagers.owns(id):
		villagers.interact(object)
		return
	if id.begins_with("sign:"):
		_toast(object.message)
	elif id == "lia":
		if task.stage == FirstTask.Stage.COMPLETE:
			_begin_dialogue([CharacterArt.page("Vamos seguir para a clareira? Precisamos recuperar o solo e levar água até as mudas.", "lia", "happy")], _next_chapter)
		elif task.stage == FirstTask.Stage.MEET_LIA:
			_begin_dialogue([
				CharacterArt.page("Aqui é o Carlos, prefeito de VerdeVale, falando pelo rádio da Lia. O viveiro ficou isolado e os moradores precisam dessa passagem para cuidar das mudas.", "carlos", "worried"),
				CharacterArt.page("Eu sou a Lia. A passagem sobre o rio caiu. Um atalho pela mata custaria árvores... mas podemos reaproveitar materiais e encontrar outro caminho.", "lia", "worried"),
				CharacterArt.page("Tome uma mochila de coleta! Recolha os seis conjuntos de tábuas pela vila com E. Depois, examine os dois apoios da passagem e recupere as ferramentas na oficina.", "lia", "happy")
			], _receive_backpack)
		else:
			_begin_dialogue([CharacterArt.page(_lia_hint(), "lia", "thinking" if task.stage in [FirstTask.Stage.COLLECT, FirstTask.Stage.PLAN] else "happy")])
	elif FirstTask.PACKS.has(id):
		if not task.has_backpack:
			_toast("Converse com a Lia para receber uma mochila de coleta.")
		elif task.stage == FirstTask.Stage.COLLECT:
			_start_action("pickup", object.position, _collect_planks.bind(id))
	elif id in ["bank", "support"]:
		_start_action("inspect", object.position, _inspect_support.bind(id))
	elif id == "workshop_door":
		enter_workshop()
	elif id == "workshop_exit":
		exit_workshop()
	elif id == "workshop_shelves":
		_toast(object.message)
	elif id == "workbench":
		_use_workbench(object.position)
	elif id == "board":
		if task.stage == FirstTask.Stage.PLAN:
			_open_planner()
		elif task.bridge_built:
			_begin_dialogue(["O desvio preservou a mata e a passagem está pronta! Atravesse e visite o viveiro para receber seu próximo equipamento."])
		else:
			_toast("Precisamos das tábuas primeiro. " + task.objective())
	elif id == "nursery":
		if task.claim_seed_kit():
			_rebuild_props()
			_equipment_effect(NURSERY_POSITION, "plant")
			_chime(780.0)
			_begin_dialogue(["O armário do viveiro guarda um kit de mudas, uma pá pequena e um regador. Equipamento recebido: Kit de mudas!", "Agora você pode recuperar canteiros. Experimente plantar um ipê no terreno marcado, aqui ao sul do viveiro."])
			_update_hud()
		else:
			_toast("Viveiro comunitário: as mudas daqui ajudam a recuperar a mata.")
	elif id == "plant":
		if task.stage != FirstTask.Stage.PLANT:
			_toast("Pegue o kit de mudas no viveiro primeiro." if not task.has_seed_kit else "O ipê já está plantado.")
		else:
			_open_tutorial_planting()

# --- Plantio: minijogo (scripts/ui/planting_minigame.gd) -------------------------------
## Um E no canteiro do tutorial abre o minijogo no passo em que o canteiro parou
## (cavar, plantar ou regar). Cada passo concluído já fica salvo (tutorial_plot).
func _open_tutorial_planting() -> void:
	if is_instance_valid(modal) or task.stage != FirstTask.Stage.PLANT:
		return
	var game := _open_planting_window("Plantio do ipê", {"species": FieldAction.DEFAULT_SPECIES, "start": ["dig", "plant", "water"][clampi(tutorial_plot, 0, 2)]}, PLANT_POSITION)
	game.dug.connect(_prepare_tutorial_plot)
	game.planted.connect(func(_species: String) -> void: _sow_tutorial_plot())
	game.finished.connect(func() -> void:
		_close_planting()
		_finish_tutorial_plot())
	game.cancelled.connect(func(_step: int) -> void:
		_close_planting()
		_toast(_planting_paused_text()))

## Janela de madeira com o minijogo; o personagem fica ajoelhado, parado, junto ao canteiro.
func _open_planting_window(title: String, config: Dictionary, target: Vector2) -> PlantingMinigame:
	var window := EcoTheme.wood_window(hud, title, 640)
	modal = window.root
	modal_kind = "planting"
	modal_column = window.column
	modal_body = null
	planting = PlantingMinigame.new().setup(config)
	window.column.add_child(planting)
	planting.dug.connect(_chime.bind(520.0))
	planting.planted.connect(func(_species: String) -> void: _chime(660.0))
	planting.watered.connect(_chime.bind(780.0))
	AudioManager.set_calm(true)
	_hold_planting_pose(true, target, str(config.get("species", FieldAction.DEFAULT_SPECIES)))
	return planting

func _planting_paused_text() -> String:
	return "Plantio pausado. O canteiro guarda o que você já fez: use E para continuar."

func _close_planting() -> void:
	planting = null
	_hold_planting_pose(false, Vector2.ZERO)
	if modal_kind == "planting":
		_close_modal()

## Pose do plantio enquanto a janela está aberta: ajoelhado junto ao canteiro, virado
## para ele, sem barra de progresso (field_action.hold) e sem passos.
func _hold_planting_pose(on: bool, target: Vector2, species := "") -> void:
	if not on:
		if field_action.holding:
			field_action.release()
		player_visual.queue_redraw()
		return
	# Chega o mais perto possível do canteiro, na linha entre o jogador e o alvo.
	for i in range(1, 21):
		var spot := target.lerp(player_position, i / 20.0).round()
		if can_stand(spot):
			player_position = spot
			break
	var toward := target - player_position
	facing = Vector2(signf(toward.x), 0) if absf(toward.x) > absf(toward.y) else Vector2(0, signf(toward.y) if toward.y != 0 else 1.0)
	field_action.actor = player_position
	field_action.hold("plant", target)
	if species != "":
		field_action.species = species
	action_locked = true
	_sync_visuals()
	player_visual.queue_redraw()

func _prepare_tutorial_plot() -> void:
	tutorial_plot = 1
	_update_hud()
	_sync_plot()

func _sow_tutorial_plot() -> void:
	tutorial_plot = 2
	_update_hud()
	_sync_plot()

func _sync_plot() -> void:
	if is_instance_valid(plot_layer):
		plot_layer.queue_redraw()

## Canteiro do tutorial por cima do chão da vila: terra fofa com um anel de pedrinhas
## onde cavar, depois a cova aberta, a muda plantada e, ao regar, a terra escura.
func _draw_tutorial_plot() -> void:
	var c := plot_layer
	var bed := Rect2(1318, 614, 68, 60)
	var wet := world.planted
	c.draw_rect(bed, Color("6a5139") if wet else Color("8a6b4d"))
	for row in range(int(bed.position.y) + 7, int(bed.end.y) - 3, 9):
		c.draw_rect(Rect2(bed.position.x + 4, row, bed.size.x - 8, 1), Color("5c4532") if wet else Color("7a5d42"))
		for x in range(int(bed.position.x) + 6 + (row % 7), int(bed.end.x) - 4, 13):
			c.draw_rect(Rect2(x, row - 2, 2, 1), Color("7d6047") if wet else Color("a07f5c"))
	var hole := PLANT_POSITION
	if wet:
		# Terra molhada em volta do pé do ipê, com uma pocinha que brilha.
		c.draw_rect(Rect2(hole + Vector2(-16, -5), Vector2(32, 10)), Color("4e3a29"))
		c.draw_rect(Rect2(hole + Vector2(-11, -7), Vector2(22, 14)), Color("4e3a29"))
		c.draw_rect(Rect2(hole + Vector2(6, 2), Vector2(5, 1)), Color(0.72, 0.88, 0.92, 0.7))
		return
	match tutorial_plot:
		0:
			for k in 6:
				var angle := TAU * k / 6.0
				c.draw_rect(Rect2((hole + Vector2(cos(angle) * 9.0, sin(angle) * 4.0) - Vector2(1, 1)).round(), Vector2(2, 2)), Color("c8b48e"))
		1:
			c.draw_rect(Rect2(hole + Vector2(-7, -3), Vector2(14, 6)), Color("3f2c1d"))
			c.draw_rect(Rect2(hole + Vector2(-5, -1), Vector2(10, 3)), Color("2c1f15"))
			c.draw_rect(Rect2(hole + Vector2(9, -4), Vector2(10, 5)), Color("9a7652"))
			c.draw_rect(Rect2(hole + Vector2(11, -6), Vector2(6, 2)), Color("a88663"))
		_:
			c.draw_rect(Rect2(hole + Vector2(-8, -2), Vector2(16, 5)), Color("9a7652"))
			c.draw_rect(Rect2(hole + Vector2(-6, -3), Vector2(12, 1)), Color("a88663"))
			WorldProps.draw_seedling(c, FieldAction.DEFAULT_SPECIES, "sown", 0.0, 0, hole + Vector2(0, 1))

func _finish_tutorial_plot() -> void:
	if not task.plant(): return
	_sync_plot()
	_chime(880.0)
	world.planted = true
	_rebuild_props()
	world.queue_redraw()
	GameState.exploration_completed = true
	if persist_progress:
		GameState.save_game()
	award_health("primeiro_ipe")
	_update_hud()
	_begin_dialogue([
		CharacterArt.page("Primeira tarefa concluída! Você reaproveitou materiais, reconectou o viveiro e não cortou nenhuma árvore.", "carlos", "happy"),
		CharacterArt.page("Uma nova muda é só o começo. Seu kit vai abrir outras possibilidades nas próximas aventuras de VerdeVale.", "lia", "happy")
	], _finish)

func _start_action(kind: String, point: Vector2, callback: Callable) -> void:
	if field_action.active: return
	var toward := point - player_position
	# As ações existem em 4 direções: usa o eixo dominante até o alvo
	# (a bancada é sempre trabalhada de frente para ela).
	if FieldAction.facing_for(kind) != Vector2.ZERO:
		facing = FieldAction.facing_for(kind)
	elif absf(toward.x) > 4.0 and absf(toward.x) >= absf(toward.y) * 0.5:
		facing = Vector2(signf(toward.x), 0)
	elif kind == "pickup" and absf(toward.y) <= 4.0:
		facing = Vector2.DOWN
	elif not is_zero_approx(toward.y):
		facing = Vector2(0, signf(toward.y))
	else:
		facing = CharacterArt.cardinal(facing)
	field_action.actor = player_position
	field_action.start(kind, point, callback, FieldAction.stand_point(kind, point, facing, callback) - player_position)
	action_locked = true
	player_visual.queue_redraw()

func _collect_planks(id: String) -> void:
	if task.collect_pack(id):
		_sync_pack_visibility()
		_pickup_effect(player_position, "+2 tábuas", Color("fff0b0"))
		_chime(720)
		_toast(task.objective())
		_update_hud()
		if task.collected.size() == FirstTask.PACKS.size():
			award_health("madeira_reaproveitada")

func _inspect_support(id: String) -> void:
	if task.inspect(id):
		_rebuild_props()
		_toast("Apoio inspecionado: o carrinho carregado exige resistência 3. " + task.objective())
		_update_hud()

func _repair_workshop() -> void:
	if task.repair_tools():
		_rebuild_props()
		if is_instance_valid(interior): interior.set_repaired(true)
		_equipment_effect(interior.bench_point() if inside_workshop else WORKSHOP_DOOR, "repair")
		_toast("Ferramentas recuperadas. 2 tábuas usadas. O projeto da passagem foi liberado.")
		_update_hud()

# --- Oficina comunitária: porta, interior e bancada ------------------------------------
## Entra pelo portão (E). `instant` pula o fade (testes e capturas).
func enter_workshop(instant := false) -> void:
	if inside_workshop or door_busy or not is_instance_valid(interior):
		return
	_door_transition(true, instant)

## Sai pelo capacho/porta, de volta à frente do portão, olhando para baixo.
func exit_workshop(instant := false) -> void:
	if not inside_workshop or door_busy:
		return
	_door_transition(false, instant)

func _door_transition(entering: bool, instant: bool) -> void:
	if instant:
		_set_inside(entering)
		return
	door_busy = true
	walking = false
	if door_fade == null:
		var layer := CanvasLayer.new()
		layer.layer = 4
		add_child(layer)
		door_fade = ColorRect.new()
		door_fade.color = Color("0e0b09")
		door_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		door_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(door_fade)
	door_fade.modulate.a = 0.0
	var fade := door_fade.create_tween()
	fade.tween_property(door_fade, "modulate:a", 1.0, 0.16)
	fade.tween_callback(_set_inside.bind(entering))
	fade.tween_property(door_fade, "modulate:a", 0.0, 0.22)
	fade.tween_callback(func() -> void: door_busy = false)

func _set_inside(value: bool) -> void:
	inside_workshop = value
	player_position = interior.entry_point() if value else WORKSHOP_EXIT
	facing = Vector2.UP if value else Vector2.DOWN
	walking = false
	last_player_frame = -99
	interaction_revision = -1
	location_label.text = "Oficina comunitária" if value else "Vila do Ipê"
	# Fora: limites do mapa da vila. Dentro: câmera fixa no cômodo, sem limites.
	camera.limit_left = -100000 if value else 0
	camera.limit_top = -100000 if value else 0
	camera.limit_right = 100000 if value else int(world.bounds().size.x)
	camera.limit_bottom = 100000 if value else int(world.bounds().size.y)
	camera.zoom = Vector2.ONE * (WorkshopInterior.ZOOM if value else 1.5)
	camera.position = interior.camera_center() if value else (player_position - Vector2(0, 100)).round()
	cached_nearby = nearest_interaction()
	_sync_visuals()
	if value and task.stage == FirstTask.Stage.REPAIR:
		_toast("Oficina comunitária. As ferramentas estão na bancada, no fundo.")

## Bancada: na etapa REPAIR usa a mesma ação e a mesma regra de antes (2 tábuas).
func _use_workbench(point: Vector2) -> void:
	if task.stage == FirstTask.Stage.REPAIR:
		if task.planks < 2:
			_toast("Você precisa de 2 tábuas para recuperar as ferramentas.")
			return
		_start_action("repair", point, _repair_workshop)
	elif task.repaired_tools:
		_toast("Martelo, serrote, trena, pá e regador estão no painel, prontos para a obra.")
	elif task.stage == FirstTask.Stage.INSPECT:
		_begin_dialogue(["O martelo está sem cabo e o serrote, torto. Antes de consertar, inspecione os dois apoios da passagem para saber que reparo fazer."])
	else:
		_begin_dialogue(["As ferramentas estão quebradas e espalhadas pela bancada. Para refazer os cabos você vai precisar de tábuas: recolha os materiais pela vila primeiro."])

func _receive_backpack() -> void:
	if task.has_backpack or handoff_active:
		return
	handoff_active = true
	handoff_time = 0
	handoff_start = player_position
	# Aproximação curta; a entrega sempre acontece em uma posição caminhável.
	handoff_target = lia_position + (player_position - lia_position).normalized() * 38
	if not can_stand(handoff_target):
		handoff_target = player_position
	handoff_bag = Node2D.new()
	handoff_bag.z_index = int(maxf(lia_position.y, handoff_target.y)) + 1
	handoff_bag.hide()
	handoff_bag.scale = Vector2(0.62, 0.62)
	handoff_bag.draw.connect(func() -> void: CharacterArt.draw_backpack(handoff_bag, Vector2.ZERO))
	add_child(handoff_bag)
	toast_time = 0

func _tick_handoff(delta: float) -> void:
	handoff_time += delta
	var t := handoff_time
	var toward := (lia_position - handoff_target).normalized()
	var side := 1.0 if toward.x >= 0 else -1.0
	if t < 0.55:
		var before := player_position
		player_position = handoff_start.lerp(handoff_target, smoothstep(0.0, 0.55, t))
		facing = CharacterArt.facing8(toward)
		var distance := player_position.distance_to(before)
		walking = distance > 0.05
		walk_time += distance / 84.0
		return
	player_position = handoff_target
	var offer := lia_position + Vector2(0, -17) - toward * 10
	var hold := player_position + Vector2(0, -16) + toward * 5
	handoff_bag.show()
	if t < 1.42:
		var amount := smoothstep(0.65, 1.33, t)
		handoff_bag.position = offer.lerp(hold, amount) - Vector2(0, sin(PI * amount) * 3)
		handoff_bag.rotation = -side * sin(PI * amount) * 0.18
	elif t < 2.18:
		var put_on := smoothstep(1.42, 2.18, t)
		if put_on > 0.42:
			facing = Vector2.UP
		handoff_bag.position = hold.lerp(player_position + Vector2(0, -18), put_on)
		handoff_bag.position += Vector2(side * sin(PI * put_on) * 9, -sin(PI * put_on) * 7)
		handoff_bag.rotation = side * sin(PI * put_on) * 0.34
		handoff_bag.scale = Vector2.ONE * lerpf(0.62, 0.48, put_on)
	else:
		handoff_bag.hide()
		if not task.has_backpack:
			task.meet_lia()
			_equipment_effect(player_position, "backpack")
			_update_hud()
			_chime(620.0)
		if t >= 2.85:
			handoff_active = false
			facing = Vector2.DOWN
			handoff_bag.queue_free()
			_toast("Mochila equipada. Use I para abrir e E para recolher materiais.")
	player_visual.queue_redraw()

func _open_hint() -> void:
	if cutscene_active() or handoff_active or field_action.active or not dialogue.is_empty() or is_instance_valid(planner) or is_instance_valid(modal):
		return
	_show_modal("Dicas da fase", _phase_hint(), [["Voltar à história", _close_modal]], "hint")

func _phase_hint() -> String:
	match task.stage:
		FirstTask.Stage.MEET_LIA: return "Procure a Lia na praça. Converse até ela entregar a mochila de coleta."
		FirstTask.Stage.COLLECT: return "Abra o mapa com M e recolha as seis pilhas de tábuas. Atenda aos marcadores perto da praça, da oficina, da associação, da trilha, do pomar e da margem."
		FirstTask.Stage.REPAIR: return "A oficina comunitária fica ao norte da praça, com portão duplo cinza. Pressione E no portão para entrar, use E na bancada para recuperar as ferramentas com 2 tábuas e saia pelo capacho da porta."
		FirstTask.Stage.PLAN: return "No painel do rio, ligue a vila ao ponto do alto e esse ponto ao viveiro. São os dois trechos de cima. Selecione, teste o carrinho e escolha Construir passagem."
		FirstTask.Stage.PLANT: return "No canteiro ao sul do viveiro, aperte E. Cave a cova com a pá até a marca, solte a muda quando ela estiver em cima da cova, aperte a terra e regue até a faixa verde."
		FirstTask.Stage.COMPLETE: return "Fale com Lia na praça para seguir à Clareira das Águas."
		_: return _lia_hint()

func _lia_hint() -> String:
	match task.stage:
		FirstTask.Stage.COLLECT: return "Tem material perto da praça, ao sul da oficina e na trilha mais abaixo. A mochila guarda tudo que você recolher."
		FirstTask.Stage.INSPECT: return "Siga a trilha até a ponte caída: inspecione a cabeceira quebrada, junto ao pilar rachado da margem, e o apoio antigo de pedra no rio, logo ao sul dela (olhe da areia). O mapa mostra os dois pontos."
		FirstTask.Stage.REPAIR: return "Entre na oficina comunitária pelo portão e recupere as ferramentas na bancada usando duas tábuas. Depois projetaremos a passagem."
		FirstTask.Stage.PLAN: return "Use o painel perto do rio. Clique nos trechos e teste o carrinho. Compare resistência e custo: uma passagem barata pode ceder com o carrinho carregado."
		FirstTask.Stage.REACH_NURSERY: return "Você conseguiu! Atravesse a passagem até o viveiro. Há um kit de mudas esperando no armário."
		FirstTask.Stage.PLANT: return "Com seu kit, cuide do canteiro ao sul do viveiro. Um pequeno ipê pode começar a recuperação desse lugar."
		_: return "Ficou bonito, não foi? Uma boa solução cuida da comunidade e da floresta ao mesmo tempo."

func _open_planner() -> void:
	if is_instance_valid(planner) or task.stage != FirstTask.Stage.PLAN:
		return
	planner = RoutePlanner.new()
	planner.task = task
	planner.constructed.connect(_construct)
	planner.cancelled.connect(_close_planner)
	hud.add_child(planner)

func _construct(indices: Array) -> void:
	if task.apply_route(indices):
		award_health("ponte_sem_cortes")
		_chime(740.0)
		world.bridge_built = true
		world.queue_redraw()
		_close_planner()
		_update_hud()
		_toast("Passagem construída! 9 tábuas usadas, nenhuma árvore cortada. Atravesse até o viveiro.")

func _close_planner() -> void:
	if is_instance_valid(planner):
		planner.get_parent().remove_child(planner)
		planner.queue_free()
	planner = null

func _begin_dialogue(pages: Array, callback: Callable = Callable()) -> void:
	toast_time = 0
	toast_label.hide()
	dialogue.clear()
	for entry in pages:
		dialogue.append(entry if entry is Dictionary else CharacterArt.page(str(entry)))
	if dialogue.is_empty():
		return
	AudioManager.set_calm(true)
	if is_instance_valid(dialogue_panel):
		dialogue_panel.queue_free()
	dialogue_index = 0
	dialogue_callback = callback
	dialogue_character = ""
	dialogue_panel = Control.new()
	dialogue_panel.name = "Dialogue"
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(dialogue_panel)
	dialogue_box = Control.new()
	dialogue_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(dialogue_box, DIALOGUE_CARD)
	dialogue_panel.add_child(dialogue_box)
	# Papel com sombra + segunda borda interna; o card inteiro avança ao clicar.
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", EcoTheme.dialogue_card())
	EcoTheme.place(card, Rect2(Vector2.ZERO, DIALOGUE_CARD.size))
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(_on_dialogue_card_input)
	dialogue_box.add_child(card)
	var inner := Panel.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", EcoTheme.outline(Color(0.62, 0.55, 0.38, 0.45), 13))
	EcoTheme.place(inner, Rect2(Vector2(7, 7), DIALOGUE_CARD.size - Vector2(14, 14)))
	dialogue_box.add_child(inner)
	# Retrato: quadro na cor do personagem e busto que sobe além da borda superior.
	dialogue_frame = Panel.new()
	dialogue_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(dialogue_frame, Rect2(18, 18, 200, 160))
	dialogue_box.add_child(dialogue_frame)
	dialogue_glow = TextureRect.new()
	dialogue_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.42)
	glow.fill_to = Vector2(1.05, 0.42)
	glow.gradient = Gradient.new()
	dialogue_glow.texture = glow
	EcoTheme.place(dialogue_glow, Rect2(4, 4, 192, 152))
	dialogue_frame.add_child(dialogue_glow)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EcoTheme.place(clip, Rect2(20, -64, 196, 240))
	dialogue_box.add_child(clip)
	dialogue_portrait = CharacterArt.portrait_view()
	EcoTheme.place(dialogue_portrait, Rect2(-16, 12, 228, 228))
	clip.add_child(dialogue_portrait)
	# Plaquinha de nome sobreposta à borda: nome em destaque, cargo secundário.
	dialogue_tag = PanelContainer.new()
	dialogue_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_tag.position = Vector2(236, -21)
	dialogue_box.add_child(dialogue_tag)
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 10)
	dialogue_tag.add_child(tag_row)
	dialogue_speaker = EcoTheme.label("", 22, EcoTheme.PAPER)
	dialogue_speaker.add_theme_font_override("font", EcoTheme.DISPLAY)
	tag_row.add_child(dialogue_speaker)
	dialogue_role = EcoTheme.label("", 15, Color(1, 1, 1, 0.74))
	dialogue_role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag_row.add_child(dialogue_role)
	dialogue_text = EcoTheme.label("", 23)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	dialogue_text.add_theme_constant_override("line_spacing", 2)
	EcoTheme.place(dialogue_text, Rect2(246, 38, 778, 116))
	dialogue_box.add_child(dialogue_text)
	# Rodapé discreto: contador de páginas, ação e seta balançando.
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	EcoTheme.place(footer, Rect2(600, 156, 428, 28))
	dialogue_box.add_child(footer)
	dialogue_counter = EcoTheme.label("", 15, EcoTheme.MUTED)
	footer.add_child(dialogue_counter)
	var gap := Control.new()
	gap.custom_minimum_size.x = 8
	footer.add_child(gap)
	dialogue_hint = EcoTheme.label("", 16, EcoTheme.MUTED)
	footer.add_child(dialogue_hint)
	dialogue_key = PanelContainer.new()
	var key_style := EcoTheme.outline(Color(0.41, 0.47, 0.39, 0.8), 5, 2)
	key_style.content_margin_left = 7
	key_style.content_margin_right = 7
	key_style.content_margin_top = 0
	key_style.content_margin_bottom = 1
	dialogue_key.add_theme_stylebox_override("panel", key_style)
	dialogue_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_key.add_child(EcoTheme.label("E", 14, EcoTheme.MUTED))
	footer.add_child(dialogue_key)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(16, 26)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(holder)
	dialogue_arrow = Control.new()
	dialogue_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_arrow.position = Vector2(1, 7)
	dialogue_arrow.draw.connect(_draw_dialogue_arrow.bind(dialogue_arrow))
	holder.add_child(dialogue_arrow)
	var bob := dialogue_arrow.create_tween().set_loops()
	bob.tween_property(dialogue_arrow, "position:y", 12.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(dialogue_arrow, "position:y", 6.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Entrada: sobe e aparece em cerca de 0,18 s.
	dialogue_panel.modulate.a = 0.0
	dialogue_box.position.y = DIALOGUE_CARD.position.y + 22
	var enter := dialogue_panel.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	enter.tween_property(dialogue_panel, "modulate:a", 1.0, 0.18)
	enter.tween_property(dialogue_box, "position:y", DIALOGUE_CARD.position.y, 0.18)
	_show_dialogue_page()

func _draw_dialogue_arrow(arrow: Control) -> void:
	arrow.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(14, 0), Vector2(7, 9)]), Color.WHITE)

func _show_dialogue_page() -> void:
	var entry: Dictionary = dialogue[dialogue_index]
	var profile := CharacterArt.profile(entry.character)
	dialogue_portrait.texture = CharacterArt.portrait(entry.character, entry.expression)
	dialogue_speaker.text = profile.name
	dialogue_role.text = profile.role
	if entry.character != dialogue_character:
		dialogue_character = entry.character
		dialogue_tag.add_theme_stylebox_override("panel", EcoTheme.name_tag(profile.accent))
		dialogue_frame.add_theme_stylebox_override("panel", EcoTheme.portrait_frame(profile.tint, profile.accent))
		var gradient: Gradient = (dialogue_glow.texture as GradientTexture2D).gradient
		gradient.set_color(0, profile.glow)
		gradient.set_color(1, Color(profile.tint, 0.0))
		dialogue_arrow.modulate = profile.accent
	# Troca de página: o retrato reaparece de leve para marcar a nova fala.
	dialogue_portrait.modulate.a = 0.55
	dialogue_portrait.create_tween().tween_property(dialogue_portrait, "modulate:a", 1.0, 0.14)
	# Máquina de escrever: revela cerca de 50 caracteres por segundo.
	if dialogue_tween != null and dialogue_tween.is_valid():
		dialogue_tween.kill()
	dialogue_text.text = entry.text
	dialogue_text.visible_characters = 0
	var total: int = entry.text.length()
	dialogue_tween = dialogue_text.create_tween()
	dialogue_tween.tween_property(dialogue_text, "visible_characters", total, total / DIALOGUE_CHARS_PER_SECOND)
	dialogue_tween.tween_callback(_finish_typing)
	_refresh_dialogue_footer()

func dialogue_typing() -> bool:
	return not dialogue.is_empty() and is_instance_valid(dialogue_text) and dialogue_text.visible_characters != -1

func _finish_typing() -> void:
	if dialogue_tween != null and dialogue_tween.is_valid():
		dialogue_tween.kill()
	dialogue_tween = null
	if is_instance_valid(dialogue_text) and not dialogue.is_empty():
		dialogue_text.visible_characters = -1
		_refresh_dialogue_footer()

func _refresh_dialogue_footer() -> void:
	var typing := dialogue_typing()
	dialogue_counter.visible = dialogue.size() > 1
	dialogue_counter.text = "%d/%d" % [dialogue_index + 1, dialogue.size()]
	dialogue_hint.text = "Fechar" if dialogue_index >= dialogue.size() - 1 else "Continuar"
	for node in [dialogue_hint, dialogue_key, dialogue_arrow]:
		node.modulate.a = 0.0 if typing else 1.0

func _on_dialogue_card_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_press_dialogue()
		get_viewport().set_input_as_handled()

## Entrada do jogador (E/Enter/Espaço/clique): completa a digitação ou avança.
func _press_dialogue() -> void:
	if dialogue.is_empty():
		return
	if dialogue_typing():
		_finish_typing()
	else:
		_advance_dialogue()

## Avança imediatamente para a próxima página (ou fecha), mesmo durante a digitação.
func _advance_dialogue() -> void:
	if dialogue.is_empty():
		return
	dialogue_index += 1
	if dialogue_index < dialogue.size():
		_show_dialogue_page()
	else:
		dialogue.clear()
		_close_dialogue_panel()
		var callback := dialogue_callback
		dialogue_callback = Callable()
		if callback.is_valid():
			callback.call()

## Saída: desce e some em cerca de 0,15 s; o estado do diálogo já foi limpo antes.
func _close_dialogue_panel() -> void:
	AudioManager.set_calm(is_instance_valid(modal))
	if dialogue_tween != null and dialogue_tween.is_valid():
		dialogue_tween.kill()
	dialogue_tween = null
	if not is_instance_valid(dialogue_panel):
		return
	var closing := dialogue_panel
	var box := dialogue_box
	dialogue_panel = null
	closing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in box.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var leave := closing.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	leave.tween_property(closing, "modulate:a", 0.0, 0.15)
	leave.tween_property(box, "position:y", box.position.y + 18, 0.15)
	leave.chain().tween_callback(closing.queue_free)

func _update_hud() -> void:
	if persist_progress:
		GameState.village_progress = {"task": task.snapshot(), "plot": tutorial_plot}
		GameState.save_game()
	var objective := task.objective()
	if task.stage == FirstTask.Stage.PLANT:
		objective = ["Prepare a terra no canteiro do viveiro.", "Plante o ipê no solo preparado.", "Regue a muda para concluir o plantio."][mini(tutorial_plot, 2)]
	game_hud.set_objective(objective)
	backpack_button.visible = task.has_backpack
	inventory_label.text = "Tábuas: %d" % task.planks if task.has_backpack else ""
	game_hud.set_progress(_hud_progress())

## Linha de progresso do painel de missão: [[ícone, texto], ...].
func _hud_progress() -> Array:
	if not task.has_backpack:
		return []
	match task.stage:
		FirstTask.Stage.COLLECT: return [["planks", "%d/6" % task.collected.size()]]
		FirstTask.Stage.INSPECT: return [["planks", str(task.planks)], ["inspect", "%d/2" % task.inspected.size()]]
		FirstTask.Stage.REPAIR: return [["planks", str(task.planks)], ["tools", "0/1"]]
		FirstTask.Stage.PLANT: return [["planks", str(task.planks)], ["garden", "%d/3" % mini(tutorial_plot, 3)]]
		FirstTask.Stage.COMPLETE: return [["planks", str(task.planks)], ["garden", "1/1"]]
	return [["planks", str(task.planks)]]

func _toast(text: String) -> void:
	toast_label.text = text
	toast_time = 6.0
	toast_label.show()

func _inventory() -> void:
	if field_action.active or handoff_active:
		return
	if not task.has_backpack:
		_toast("Converse com a Lia para receber a mochila.")
		return
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var column := _build_modal_frame("Sua mochila", "inventory", 960)
	column.add_theme_constant_override("separation", 22)
	var items := HBoxContainer.new()
	items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items.add_theme_constant_override("separation", 16)
	column.add_child(items)
	var entries := [
		["Mochila de coleta", "Equipada" if task.has_backpack else "Fale com a Lia", "Recolhe materiais pela vila.", 0, task.has_backpack],
		["Tábuas", str(task.planks) + " disponíveis", "Madeira para a passagem.", 1, task.planks > 0],
		["Kit de mudas", "Na mochila" if task.has_seed_kit else "No viveiro", "Recupera os canteiros.", 2, task.has_seed_kit],
		_tool_inventory_entry()]
	for entry in entries:
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_stylebox_override("panel", EcoTheme.paper_slot())
		items.add_child(slot)
		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation", 10)
		slot.add_child(content)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(112, 72)
		icon.draw.connect(_draw_item_icon.bind(icon, int(entry[3]), bool(entry[4])))
		content.add_child(icon)
		content.add_child(EcoTheme.label(entry[0], 20, EcoTheme.BROWN_INK))
		content.add_child(EcoTheme.label(entry[1], 17, EcoTheme.BROWN_INK))
		var note := EcoTheme.label(entry[2], 16, EcoTheme.BROWN_MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(note)
	var back := EcoTheme.wood_button("Voltar ao jogo  I / Esc", _close_modal, true)
	column.add_child(back)
	back.grab_focus()

func _tool_inventory_entry() -> Array:
	return ["Ferramentas", "Recuperadas" if task.repaired_tools else "Na oficina", "Para o trabalho na vila.", 3, task.repaired_tools]

func _draw_item_icon(canvas: Control, kind: int, available: bool) -> void:
	var ink := Color("354f60") if available else Color("909c91")
	var center := Vector2(canvas.size.x / 2, 36)
	if kind == 3:
		canvas.draw_set_transform(center + Vector2(-6, 6), -0.65, Vector2.ONE * 1.7)
		WorldProps.draw_tool(canvas, "repair" if available else "inspect")
		canvas.draw_set_transform(Vector2.ZERO)
		return
	if kind == 0:
		canvas.draw_rect(Rect2(center + Vector2(-17, -24), Vector2(34, 48)), ink)
		canvas.draw_rect(Rect2(center + Vector2(-11, 1), Vector2(22, 16)), Color("c9a05f"))
		canvas.draw_rect(Rect2(center + Vector2(-8, -31), Vector2(16, 7)), ink, false, 4)
	elif kind == 1:
		for y in [-18, -2, 14]:
			canvas.draw_rect(Rect2(center + Vector2(-28, y), Vector2(56, 11)), Color("a27a4e") if available else ink)
			canvas.draw_line(center + Vector2(-23, y + 5), center + Vector2(19, y + 5), Color("cfb380"), 2)
	else:
		canvas.draw_rect(Rect2(center + Vector2(-17, 4), Vector2(34, 24)), Color("a27a4e") if available else ink)
		canvas.draw_line(center + Vector2(0, 5), center + Vector2(0, -22), ink, 4)
		canvas.draw_rect(Rect2(center + Vector2(-18, -24), Vector2(18, 10)), ink)
		canvas.draw_rect(Rect2(center + Vector2(0, -15), Vector2(18, 10)), ink)

func _pause() -> void:
	if field_action.active or handoff_active or is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var column := _build_modal_frame("Uma pausa na trilha", "pause", 860)
	pause_menu = PauseMenu.new()
	column.add_child(pause_menu)
	pause_menu.setup({
		"chapter": _chapter_title(),
		"objective": objective_label.text,
		"progress": _pause_progress(),
		"tip": "Você pode experimentar projetos sem gastar materiais até construir.",
		"can_restart": task.stage != FirstTask.Stage.COMPLETE,
		"on_continue": _close_modal,
		"on_restart": _restart,
		"on_menu": _menu,
	})

func _chapter_title() -> String:
	return "Clareira das Águas" if world is RestorationWorld else "Vila do Ipê"

## Resumo curto exibido na aba Jogo da pausa.
func _pause_progress() -> Array:
	return [
		"Materiais: %d/6 conjuntos" % task.collected.size(),
		"Apoios inspecionados: %d/2" % task.inspected.size(),
		"Ferramentas: %s" % ("recuperadas" if task.repaired_tools else "precisam de reparo"),
	]

func _finish() -> void:
	_show_modal("Um caminho sem cortes", "Tarefa 1 concluída!\n\n6 conjuntos de madeira recuperados\nPassagem testada e construída\n0 árvores cortadas\n1 ipê plantado\n\nLia vai levar você à Clareira das Águas. A próxima missão é recuperar o solo e irrigar quatro canteiros.\n\n" + _health_line(), [["Seguir para a clareira", _next_chapter], ["Continuar explorando", _close_modal], ["Voltar ao menu", _menu]], "complete")

func _next_chapter() -> void:
	GameState.enter_chapter(2)

## Monta o fundo escurecido, a moldura de madeira e a placa do título.
## Devolve a coluna de conteúdo (também em modal_column).
func _build_modal_frame(title: String, kind: String, width: float = 640) -> VBoxContainer:
	AudioManager.set_calm(true)
	modal_kind = kind
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.09, 0.06, 0.03, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(center)
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)
	var offset := MarginContainer.new()
	offset.add_theme_constant_override("margin_top", 24)
	offset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(offset)
	var frame := EcoTheme.wood_panel(Vector2(width, 0))
	offset.add_child(frame)
	var plaque := EcoTheme.plaque(title)
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plaque.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	holder.add_child(plaque)
	modal_column = VBoxContainer.new()
	modal_column.add_theme_constant_override("separation", 14)
	frame.add_child(modal_column)
	modal_body = null
	pause_menu = null
	# Abertura: leve aumento de escala com fade, cerca de 0,15 s.
	center.pivot_offset = get_viewport().get_visible_rect().size * 0.5
	center.scale = Vector2.ONE * 0.94
	modal.modulate.a = 0.0
	var opening := modal.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	opening.tween_property(center, "scale", Vector2.ONE, 0.15)
	opening.tween_property(modal, "modulate:a", 1.0, 0.12)
	EcoTheme.trap_focus(modal)
	return modal_column

func _show_modal(title: String, body: String, actions: Array, kind: String) -> void:
	var column := _build_modal_frame(title, kind, 680 if kind == "map" else 640)
	modal_body = EcoTheme.label(body, 20, EcoTheme.BROWN_INK)
	modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.visible = body != ""
	column.add_child(modal_body)
	var first: Button
	for action in actions:
		var button := EcoTheme.wood_button(action[0], action[1], first == null)
		column.add_child(button)
		if first == null:
			first = button
			var gap := Control.new()
			gap.custom_minimum_size.y = 4
			column.add_child(gap)
			column.move_child(gap, button.get_index())
	if first != null:
		first.grab_focus()

## Fecha o modal na hora (estado) e deixa a moldura sumir em cerca de 0,15 s.
func _close_modal() -> void:
	# Fechar o plantio por fora equivale a Esc no minijogo (o progresso do canteiro fica).
	if modal_kind == "planting" and is_instance_valid(planting) and not planting.done:
		planting.escape()
		return
	AudioManager.set_calm(not dialogue.is_empty())
	if is_instance_valid(modal):
		var closing := modal
		EcoTheme.release_focus_trap(closing)
		closing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for node in closing.find_children("*", "Control", true, false):
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if node is BaseButton:
				node.disabled = true
				node.focus_mode = Control.FOCUS_NONE
		var center: Control = closing.get_child(1)
		var leaving := closing.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		leaving.tween_property(center, "scale", Vector2.ONE * 0.95, 0.15)
		leaving.tween_property(closing, "modulate:a", 0.0, 0.15)
		leaving.chain().tween_callback(closing.queue_free)
	modal = null
	modal_kind = ""
	modal_column = null
	modal_body = null
	pause_menu = null

func _restart() -> void:
	if task.stage == FirstTask.Stage.COMPLETE:
		return
	GameState.village_progress = {}
	if persist_progress: GameState.save_game()
	get_tree().reload_current_scene()

## Trilha da cena; o AudioManager faz o crossfade com a música da cena anterior.
func _music_id() -> String:
	return "clareira_firefly_night" if get_script().resource_path.ends_with("restoration.gd") else "vila_spring_morning"

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_actors_draw() -> void:
	drawn_markers.clear()
	_draw_actors()

func _draw_actors() -> void:
	for id in PACK_POSITIONS:
		if not task.collected.has(id):
			var pack: Vector2 = PACK_POSITIONS[id]
			if task.stage == FirstTask.Stage.COLLECT:
				_marker(pack, "Tábuas")
	if task.stage == FirstTask.Stage.MEET_LIA:
		_marker(lia_position + Vector2(0, -33), "Lia")
	elif task.stage == FirstTask.Stage.INSPECT:
		if not task.inspected.has("bank"): _marker(VillageWorld.HEAD_INSPECT_POINT, "Inspecionar")
		if not task.inspected.has("support"): _marker(VillageWorld.SUPPORT_INSPECT_POINT, "Inspecionar")
	elif task.stage == FirstTask.Stage.REPAIR:
		_marker(interior.bench_point() + Vector2(0, -4) if inside_workshop else WORKSHOP_DOOR, "Ferramentas" if inside_workshop else "Oficina")
	elif task.stage == FirstTask.Stage.PLAN:
		_marker(BOARD_POSITION + Vector2(0, -28), "Planejar")
	elif task.stage == FirstTask.Stage.REACH_NURSERY:
		_marker(NURSERY_POSITION + Vector2(0, -16), "Kit de mudas")
	elif task.stage == FirstTask.Stage.PLANT:
		_marker(PLANT_POSITION + Vector2(0, -16), "Regar" if tutorial_plot >= 2 else "Plantar")
	# O aviso "E" acima do jogador agora é o balão de interação do HUD (GameHud).

func _marker(point: Vector2, text: String, target_id: String = "") -> void:
	if handoff_active or field_action.active or cutscene_active():
		return
	# O balão "E" do HUD já nomeia o alvo: o rótulo do mundo some para não duplicar o texto.
	# Pelo id quando informado (o ponto de interação pode ficar longe do marcador, como nos
	# canteiros e na cisterna); senão, pela distância (placa, Lia).
	if not target_id.is_empty() and str(cached_nearby.get("id", "")) == target_id:
		return
	if not cached_nearby.is_empty() and point.distance_to(cached_nearby.position) < 40:
		return
	# Seta + rótulo nunca cobrem placas: tentam acima, depois ao lado do alvo.
	var width := EcoTheme.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var area := Rect2(point + Vector2(-maxf(width * 0.5, 8), -68), Vector2(maxf(width, 16), 34))
	point += _clear_of_signs(area, [Vector2(width * 0.5 + 44, 0), Vector2(-width * 0.5 - 44, 0), Vector2(0, -30)])
	_draw_marker_label(point, text)
	drawn_markers.append(text)

## Zoom da câmera aplicado aos rótulos do mundo (1 sem câmera).
func marker_zoom() -> float:
	return camera.zoom.x if is_instance_valid(camera) and camera.zoom.x > 0.0 else 1.0

## Seta + texto do marcador desenhados em pixels de TELA: o texto é rasterizado já no
## tamanho final (16 × zoom, inteiro) com a escala do nó desfeita, e a posição cai num
## pixel inteiro da tela. Assim a câmera não amplia o glifo (que ficaria borrado).
## Tamanho aparente e posição são os mesmos de antes (16 px do mundo, 52 px acima do alvo).
func _draw_marker_label(point: Vector2, text: String) -> void:
	var zoom := marker_zoom()
	var font_size := marker_font_size(zoom)
	var canvas_origin := actors.get_global_transform_with_canvas().origin if actors.is_inside_tree() else Vector2.ZERO
	var anchor := ((canvas_origin + point * zoom).round() - canvas_origin)
	actors.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / zoom)
	var tip := (Vector2(0, -35) * zoom).round()
	var wing := (Vector2(7, -44) * zoom).round()
	actors.draw_colored_polygon(PackedVector2Array([anchor + Vector2(-wing.x, wing.y), anchor + wing, anchor + tip]), Color("fff3b4"))
	var box := roundf(130 * zoom)
	var baseline := anchor + Vector2(-roundf(box * 0.5), roundf(-52 * zoom))
	actors.draw_string_outline(EcoTheme.FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, box, font_size, 2, Color(1.0, 0.97, 0.86, 0.55))
	actors.draw_string(EcoTheme.FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, box, font_size, Color("254e3d"))
	actors.draw_set_transform_matrix(Transform2D.IDENTITY)

static func marker_font_size(zoom: float, world_size: int = 16) -> int:
	return maxi(8, roundi(world_size * zoom))

## Texto do mundo (centrado em `width`) rasterizado no tamanho de tela, como _draw_marker_label.
func draw_world_text(canvas: CanvasItem, at: Vector2, text: String, world_size: int, color: Color, width: float) -> void:
	var zoom := marker_zoom()
	var spot := world_text_spot(canvas, at)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / zoom)
	canvas.draw_string(EcoTheme.DISPLAY, spot, text, HORIZONTAL_ALIGNMENT_CENTER, roundf(width * zoom), marker_font_size(zoom, world_size), color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

## Ponto `at` (local de `canvas`) levado ao pixel inteiro da tela, nas coordenadas já
## escaladas por 1/zoom do desenho. Só vale para o quadro atual: quem se move ou depende
## da câmera precisa redesenhar a cada quadro (ver _pickup_effect).
func world_text_spot(canvas: CanvasItem, at: Vector2) -> Vector2:
	var zoom := marker_zoom()
	var canvas_origin := canvas.get_global_transform_with_canvas().origin if canvas.is_inside_tree() else Vector2.ZERO
	return (canvas_origin + at * zoom).round() - canvas_origin

## Deslocamento que tira `area` de cima das placas do mapa (zero se já estiver livre).
func _clear_of_signs(area: Rect2, alternatives: Array) -> Vector2:
	if inside_workshop:
		return Vector2.ZERO
	for offset in [Vector2.ZERO] + alternatives:
		var moved := Rect2(area.position + offset, area.size)
		var free := true
		for prop in world.props:
			if prop.kind == "sign" and sign_board(prop).intersects(moved):
				free = false
				break
		if free:
			return offset
	return Vector2.ZERO

## Retângulo desenhado de uma placa (tabuleta + postes), em coordenadas do mundo.
static func sign_board(prop: Dictionary) -> Rect2:
	return Rect2(prop.position + Vector2(-6, -14), Vector2(116, 46))

func _chime(frequency: float) -> void:
	if not GameState.sound_enabled or DisplayServer.get_name() == "headless":
		return
	if notification == null:
		notification = AudioStreamPlayer.new()
		add_child(notification)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(6600)
	for i in 3300:
		var sample := int(sin(TAU * frequency * i / 22050.0) * 2200 * (1.0 - float(i) / 3300))
		samples[i * 2] = sample & 255
		samples[i * 2 + 1] = (sample >> 8) & 255
	wave.data = samples
	notification.stream = wave
	notification.play()

func _exit_tree() -> void:
	if is_instance_valid(notification):
		notification.stop()

func _build_visuals() -> void:
	if not world is RestorationWorld:
		plot_layer = Node2D.new()
		plot_layer.name = "TutorialPlot"
		plot_layer.z_index = -1999
		plot_layer.draw.connect(_draw_tutorial_plot)
		add_child(plot_layer)
	prop_layer = Node2D.new()
	add_child(prop_layer)
	_rebuild_props()
	if not world is RestorationWorld:
		for id in PACK_POSITIONS:
			var item := Node2D.new()
			item.position = PACK_POSITIONS[id]
			item.z_index = int(item.position.y)
			item.draw.connect(WorldProps.draw_planks.bind(item, Vector2.ZERO))
			pack_visuals[id] = item
			add_child(item)
		_sync_pack_visibility()
		interior = WorkshopInterior.new()
		interior.repaired = task.repaired_tools
		add_child(interior)
	player_visual = Node2D.new()
	player_visual.draw.connect(_draw_player_visual)
	add_child(player_visual)
	lia_visual = Node2D.new()
	lia_visual.position = lia_position
	lia_visual.z_index = int(lia_position.y)
	lia_visual.draw.connect(_draw_lia_visual)
	add_child(lia_visual)

func _rebuild_props() -> void:
	if not is_instance_valid(prop_layer):
		return
	for child in prop_layer.get_children():
		child.queue_free()
	var props := world.depth_props()
	for prop in props:
		if prop.kind == "chest" and task.has_seed_kit:
			prop = prop.duplicate()
			prop.empty = true
		var item := Node2D.new()
		item.z_index = int(prop.sort_y)
		item.draw.connect(world.draw_prop.bind(item, prop))
		prop_layer.add_child(item)

func _sync_pack_visibility() -> void:
	for id in pack_visuals:
		var lifting: bool = field_action.item_lifted() and field_action.kind == "pickup" and field_action.target == PACK_POSITIONS[id]
		pack_visuals[id].visible = not task.collected.has(id) and not lifting

func _sync_visuals() -> void:
	if not is_instance_valid(player_visual):
		return
	player_visual.position = player_position.round()
	player_visual.z_index = int(player_position.y)
	var frame := -1 if not walking else int(walk_time * 8) % 4
	if frame != last_player_frame or facing != last_player_facing or task.has_backpack != last_equipped:
		player_visual.queue_redraw()
		visual_redraws += 1
		last_player_frame = frame
		last_player_facing = facing
		last_equipped = task.has_backpack
	lia_visual.position = lia_position.round()
	lia_visual.z_index = int(lia_position.y)
	var direction := Vector2.DOWN
	var difference := player_position - lia_position
	if lia_facing_override != Vector2.ZERO:
		direction = lia_facing_override
	elif difference.length() < 160:
		direction = CharacterArt.facing8_sticky(difference, last_lia_facing)
	var lia_step := int(lia_walk_time * 8) % 4 if lia_walking else -1
	if direction != last_lia_facing or lia_step != last_lia_step:
		last_lia_facing = direction
		last_lia_step = lia_step
		lia_visual.queue_redraw()
	var signature := hash([task.stage, task.collected.size(), cached_nearby.get("id", ""), dialogue.is_empty(), is_instance_valid(modal), is_instance_valid(planner), player_position if not cached_nearby.is_empty() else Vector2.ZERO, handoff_active, field_action.active, tutorial_plot, task.inspected.size()])
	if signature != marker_signature:
		marker_signature = signature
		actors.queue_redraw()

func _draw_player_visual() -> void:
	if field_action.active:
		field_action.draw(player_visual, task.has_backpack, facing)
		return
	CharacterArt.draw_player(player_visual, Vector2.ZERO, facing, -1 if not walking else int(walk_time * 8) % 4, task.has_backpack)

func _draw_lia_visual() -> void:
	CharacterArt.draw_lia(lia_visual, Vector2.ZERO, last_lia_facing, last_lia_step)

func _pickup_effect(point: Vector2, text: String, color: Color) -> void:
	var effect := Node2D.new()
	effect.position = (point + Vector2(0, -44)).round()
	effect.z_index = 2000
	effect.draw.connect(func() -> void:
		draw_world_text(effect, Vector2(-110, 0), text, 15, color, 220))
	add_child(effect)
	var tween := effect.create_tween().set_parallel(true)
	# Redesenha a cada passo: o encaixe no pixel da TELA (draw_world_text) depende da
	# posição e da câmera do quadro, que mudam enquanto o texto sobe.
	var start_y := effect.position.y
	tween.tween_method(func(y: float) -> void:
		effect.position.y = y
		effect.queue_redraw(), start_y, start_y - 28, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(effect, "modulate:a", 0.0, 0.35).set_delay(0.5)
	tween.chain().tween_callback(effect.queue_free)

func _equipment_effect(point: Vector2, kind: String) -> void:
	var effect := Node2D.new()
	effect.position = point + Vector2(0, -54)
	effect.z_index = 1790
	effect.draw.connect(func() -> void:
		effect.draw_circle(Vector2.ZERO, 14, Color("314d3c"), true, -1, true)
		effect.draw_arc(Vector2.ZERO, 13, 0, TAU, 25, Color("ecd28a"), 1, true)
		if kind == "backpack":
			effect.draw_set_transform(Vector2(0, -2), 0, Vector2.ONE * 0.65)
			CharacterArt.draw_backpack(effect, Vector2.ZERO)
		else:
			effect.draw_set_transform(Vector2(-4, 1), -0.2, Vector2.ONE * 0.8)
			WorldProps.draw_tool(effect, kind))
	add_child(effect)
	var tween := effect.create_tween().set_parallel(true)
	tween.tween_property(effect, "position:y", effect.position.y - 14, 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(effect, "modulate:a", 0.0, 0.3).set_delay(0.7)
	tween.chain().tween_callback(effect.queue_free)

func _journal_text() -> String:
	return "Objetivo atual
" + objective_label.text + "

Materiais: %d/6 conjuntos
Apoios inspecionados: %d/2
Ferramentas: %s
Resistência necessária da passagem: 3

M abre o mapa. Esc cancela uma ação antes de gastar itens." % [task.collected.size(), task.inspected.size(), "recuperadas" if task.repaired_tools else "precisam de reparo"]

func _open_journal() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty(): return
	_show_modal("Diário de campo", _journal_text(), [["Voltar ao jogo", _close_modal]], "journal")

## Mapa (M): área do desenho, cores e fonte dos rótulos (tamanhos inteiros, sem escala).
const MAP_SIZE := Vector2(598, 375)
const MAP_PAPER := Color("eee5cd")
const MAP_INK := Color("294a40")
const MAP_GOLD := Color("d8a847")
const MAP_LABEL_SIZE := 14
const MAP_LABEL_HEIGHT := 18.0
const MAP_LEGEND_SIZE := 15
const MAP_LEGEND_Y := 394.0

func _open_map() -> void:
	if is_instance_valid(modal) or is_instance_valid(planner) or not dialogue.is_empty():
		return
	var title := "Clareira das Águas" if world is RestorationWorld else "Vila do Ipê"
	_show_modal(title, "", [["Fechar mapa", _close_modal]], "map")
	var drawing := Control.new()
	drawing.name = "MapDrawing"
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawing.custom_minimum_size = Vector2(598, 408)
	drawing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	drawing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modal_column.add_child(drawing)
	modal_column.move_child(drawing, 0)
	drawing.draw.connect(_draw_map.bind(drawing))
	# Redesenha em ritmo baixo só para o pulso do objetivo atual.
	var pulse := Timer.new()
	pulse.wait_time = 0.06
	pulse.autostart = true
	pulse.process_mode = Node.PROCESS_MODE_ALWAYS
	pulse.timeout.connect(drawing.queue_redraw)
	drawing.add_child(pulse)

## Mundo → mapa: escala, origem (pixel inteiro) e retângulo do terreno.
func map_frame() -> Dictionary:
	var area := world.bounds().size
	var scale_map := minf((MAP_SIZE.x - 34) / area.x, (MAP_SIZE.y - 20) / area.y)
	var origin := ((MAP_SIZE - area * scale_map) * 0.5).round()
	return {"scale": scale_map, "origin": origin, "soil": Rect2(origin, (area * scale_map).round())}

static func _map_point(frame: Dictionary, point: Vector2) -> Vector2:
	return (frame.origin + point * frame.scale).round()

static func _map_rect(frame: Dictionary, rect: Rect2) -> Rect2:
	var top_left := _map_point(frame, rect.position)
	return Rect2(top_left, _map_point(frame, rect.end) - top_left)

## Ícone do mapa de um candidato de interação: os mesmos da seta de objetivo (HudIcons).
func map_icon(id: String) -> String:
	if id == "return" or id == "workshop_exit": return "exit"
	if id == "lia": return "lia"
	if id.begins_with("npc:"): return "comunidade"
	if id.begins_with("can:"): return "debris"
	return str(_objective_style(id).get("icon", "flag"))

func _map_locations() -> Array:
	if world is RestorationWorld:
		return [["Abrigo", Vector2(724, 246)], ["Cisterna", Vector2(934, 340)], ["Oficina", Vector2(1950, 241)], ["Brejo", Vector2(2230, 882)], ["Saída", Vector2(435, 664)]]
	return [["Casa da praça", VillageWorld.HOUSES[0].get_center()], ["Oficina", VillageWorld.HOUSES[1].get_center()], ["Associação", VillageWorld.HOUSES[2].get_center()], ["Viveiro", VillageWorld.HOUSES[3].get_center()]]

## Tudo o que o mapa mostra, já em pixels inteiros do mapa:
## {frame, icons: [{id, icon, center, rect, objective, name}], labels: [{text, rect, place}], lia, player}.
## Os rótulos não se sobrepõem: lugares primeiro, depois objetivos, depois demais pontos;
## cada um tenta acima/abaixo/direita/esquerda do ícone e evita ícones quando dá.
func map_layout() -> Dictionary:
	var frame := map_frame()
	var bounds := Rect2(Vector2(4, 4), MAP_SIZE - Vector2(8, 8))
	# Destaque = exatamente os alvos efetivos da seta (objective_targets), com o mesmo
	# ícone: Lia, portão/bancada/saída da oficina e alvos da Clareira inclusive.
	var targets: Array = objective_targets()
	var objective_ids: Array = targets.map(func(target: Dictionary) -> String: return str(target.id))
	var half := HudIcons.SIZE * 0.5
	var icons: Array = []
	var blockers: Array = []
	for candidate in _interaction_candidates():
		var id: String = candidate.id
		if id.begins_with("sign:") or id == "lia" or objective_ids.has(id):
			continue
		var center := _map_point(frame, candidate.position)
		var rect := Rect2(center - Vector2.ONE * half, Vector2.ONE * HudIcons.SIZE)
		icons.append({"id": id, "icon": map_icon(id), "center": center, "rect": rect, "objective": false, "name": _map_name(id)})
		blockers.append(rect)
	var lia_objective := objective_ids.has("lia")
	for target in targets:
		var id: String = target.id
		# Alvos do interior da oficina ficam fora do mapa: aparecem no portão, onde está o jogador.
		var where: Vector2 = lia_position if id == "lia" else (WORKSHOP_DOOR if inside_workshop else target.position)
		var center := _map_point(frame, where)
		var rect := Rect2(center - Vector2.ONE * half, Vector2.ONE * HudIcons.SIZE)
		icons.append({"id": id, "icon": str(target.icon), "center": center, "rect": rect, "objective": true, "name": "" if id == "lia" else _map_name(id)})
		blockers.append(rect)
	var lia_center := _map_point(frame, lia_position)
	var player_center := _map_point(frame, WORKSHOP_DOOR if inside_workshop else player_position)
	blockers.append(Rect2(lia_center - Vector2.ONE * half, Vector2.ONE * HudIcons.SIZE))
	blockers.append(Rect2(player_center - Vector2.ONE * 12, Vector2.ONE * 24))
	var labels: Array = []
	for location in _map_locations():
		_place_map_label(labels, blockers, bounds, location[0], _map_point(frame, location[1]), 0.0, true)
	var ordered: Array = icons.filter(func(icon: Dictionary) -> bool: return icon.objective) + icons.filter(func(icon: Dictionary) -> bool: return not icon.objective)
	for icon in ordered:
		if not str(icon.name).is_empty():
			_place_map_label(labels, blockers, bounds, icon.name, icon.center, half, false)
	return {"frame": frame, "icons": icons, "labels": labels, "lia": lia_center, "lia_objective": lia_objective, "player": player_center}

static func _map_label_size(text: String) -> Vector2:
	return Vector2(ceilf(EcoTheme.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_LABEL_SIZE).x) + 10, MAP_LABEL_HEIGHT)

## Acha um lugar livre para o rótulo; devolve false (e não o mostra) se todos colidem com rótulos.
static func _place_map_label(labels: Array, blockers: Array, bounds: Rect2, text: String, center: Vector2, half: float, place: bool) -> bool:
	var size := _map_label_size(text)
	var gap := half + 3.0
	var spots: Array = [center - size * 0.5, center + Vector2(-size.x * 0.5, -size.y - 6), center + Vector2(-size.x * 0.5, 6)] if place else [
		center + Vector2(-size.x * 0.5, -gap - size.y), center + Vector2(-size.x * 0.5, gap),
		center + Vector2(gap, -size.y * 0.5), center + Vector2(-gap - size.x, -size.y * 0.5)]
	var fallback := Rect2()
	var has_fallback := false
	for spot in spots:
		var at := Vector2(clampf(spot.x, bounds.position.x, bounds.end.x - size.x), clampf(spot.y, bounds.position.y, bounds.end.y - size.y)).round()
		var rect := Rect2(at, size)
		var grown := rect.grow(1)
		if labels.any(func(other: Dictionary) -> bool: return grown.intersects(other.rect)):
			continue
		if blockers.any(func(block: Rect2) -> bool: return rect.intersects(block)):
			if not has_fallback:
				fallback = rect
				has_fallback = true
			continue
		labels.append({"text": text, "rect": rect, "place": place})
		return true
	if has_fallback:
		labels.append({"text": text, "rect": fallback, "place": place})
		return true
	return false

func _draw_map(drawing: Control) -> void:
	var clearing := world is RestorationWorld
	var layout := map_layout()
	var frame: Dictionary = layout.frame
	var soil: Rect2 = frame.soil
	drawing.draw_style_box(EcoTheme.panel(MAP_PAPER, 8), Rect2(Vector2.ZERO, MAP_SIZE))
	drawing.draw_rect(soil, Color("c7d4a8"))
	for prop in world.props:
		if prop.kind == "tree":
			drawing.draw_circle(_map_point(frame, prop.position), 5.0 if clearing else 6.0, Color("91ad83"), true, -1, false)
	var trails: Array = RestorationWorld.CLEARING_TRAILS if clearing else VillageWorld.TRAILS
	for trail in trails:
		drawing.draw_style_box(EcoTheme.panel(Color("e0caa0"), 4), _map_rect(frame, trail))
	var waters: Array = [RestorationWorld.POND, RestorationWorld.WETLAND] + RestorationWorld.STREAMS if clearing else [VillageWorld.RIVER]
	for water in waters:
		var river := _map_rect(frame, water)
		var color := Color("76a8ad")
		if clearing and water != RestorationWorld.POND:
			var clearing_world := world as RestorationWorld
			color = color.lerp(Color("827555"), clearing_world.pollution_at(water.get_center().y))
		drawing.draw_rect(river, color)
		var middle := roundf(river.get_center().x) + 0.5
		drawing.draw_line(Vector2(middle, river.position.y), Vector2(middle, river.end.y), Color("a6c8c2"), 1, false)
	if not clearing:
		var fill := Color("b08759") if task.bridge_built else Color("507681")
		drawing.draw_rect(_map_rect(frame, VillageWorld.BRIDGE), fill, task.bridge_built, -1.0 if task.bridge_built else 2.0)
	var buildings: Array = [RestorationWorld.SHED, RestorationWorld.WORKSHOP] if clearing else VillageWorld.HOUSES
	for house in buildings:
		var roof := _map_rect(frame, house)
		drawing.draw_style_box(EcoTheme.panel(Color("9c6a56"), 4), roof)
		drawing.draw_rect(Rect2(roof.position + Vector2(5, 4), Vector2(maxf(roof.size.x - 10, 0), 2)), Color("b78569"))
	drawing.draw_rect(soil, Color("8fa88a"), false, 1)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	for icon in layout.icons:
		if not icon.objective:
			HudIcons.draw_outlined(drawing, icon.icon, icon.center)
	if not layout.lia_objective:
		HudIcons.draw_outlined(drawing, "lia", layout.lia)
	for label in layout.labels:
		_draw_map_tag(drawing, label.text, label.rect, label.place)
	for icon in layout.icons:
		if icon.objective:
			_draw_map_objective(drawing, icon.icon, icon.center, pulse)
	_draw_map_player(drawing, layout.player, facing)
	_draw_map_legend(drawing, pulse)

## Etiqueta de papel com sombra de 1 px e texto em tamanho inteiro, na linha de base inteira.
static func _draw_map_tag(canvas: CanvasItem, text: String, rect: Rect2, place: bool) -> void:
	canvas.draw_style_box(EcoTheme.panel(Color(0.18, 0.11, 0.05, 0.35), 4), Rect2(rect.position + Vector2(0, 1), rect.size))
	canvas.draw_style_box(EcoTheme.panel(Color("fff4d6") if place else Color("f7edd4"), 4), rect)
	canvas.draw_string(EcoTheme.DISPLAY, Vector2(rect.position.x + 5, map_baseline(rect, MAP_LABEL_SIZE)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_LABEL_SIZE, MAP_INK if place else Color("3b5a4c"))

## Linha de base (pixel inteiro) que centra o texto na altura do retângulo.
static func map_baseline(rect: Rect2, font_size: int) -> float:
	var ascent := EcoTheme.DISPLAY.get_ascent(font_size)
	var descent := EcoTheme.DISPLAY.get_descent(font_size)
	return rect.position.y + roundf((rect.size.y - ascent - descent) * 0.5 + ascent)

## Objetivo atual: disco dourado pulsante, anel e ícone com contorno claro, saltando 2 px.
static func _draw_map_objective(canvas: CanvasItem, icon: String, center: Vector2, pulse: float) -> void:
	var radius := roundf(15.0 + 3.0 * pulse)
	canvas.draw_circle(center, radius + 2, Color(MAP_GOLD, 0.18 + 0.22 * pulse), true, -1, false)
	canvas.draw_arc(center, radius, 0.0, TAU, 40, MAP_GOLD, 2.0, false)
	HudIcons.draw_outlined(canvas, icon, center + Vector2(0, -roundf(2.0 * pulse)), 1.0, Color("fff1b0"))

## Jogador: rosto redondo olhando para `direction`, com seta de direção à frente.
static func _draw_map_player(canvas: CanvasItem, center: Vector2, direction: Vector2) -> void:
	var dir := direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	var side := Vector2(-dir.y, dir.x)
	var tip := center + dir * 15.0
	var base := center + dir * 7.0
	canvas.draw_colored_polygon(PackedVector2Array([(tip + dir * 2.0).round(), (base + side * 7.0 - dir).round(), (base - side * 7.0 - dir).round()]), MAP_INK)
	canvas.draw_colored_polygon(PackedVector2Array([tip.round(), (base + side * 5.0).round(), (base - side * 5.0).round()]), Color("ffdb79"))
	canvas.draw_circle(center, 8, MAP_INK, true, -1, false)
	canvas.draw_circle(center, 6, Color("ffdb79"), true, -1, false)
	for eye in [-1.0, 1.0]:
		canvas.draw_rect(Rect2((center + dir * 2.0 + side * 2.5 * eye - Vector2.ONE).round(), Vector2(2, 2)), MAP_INK)

func _draw_map_legend(canvas: CanvasItem, pulse: float) -> void:
	var font := EcoTheme.FONT
	var baseline := map_baseline(Rect2(0, MAP_LEGEND_Y - 10, 0, 20), MAP_LEGEND_SIZE)
	var x := 14.0
	for entry in [["player", "Você"], ["lia", "Lia"], ["objective", "Objetivo"], ["inspect", "Ponto de interesse"]]:
		var center := Vector2(x + 10, MAP_LEGEND_Y)
		match entry[0]:
			"player": _draw_map_player(canvas, center - Vector2(4, 0), Vector2.RIGHT)
			"objective": _draw_map_objective(canvas, "flag", center, pulse)
			_: HudIcons.draw_outlined(canvas, entry[0], center)
		var text: String = entry[1]
		canvas.draw_string(font, Vector2(x + 26, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_LEGEND_SIZE, MAP_INK)
		x += 26 + ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_LEGEND_SIZE).x) + 20

func _map_name(id: String) -> String:
	if id.begins_with("npc:"):
		return CharacterArt.profile(id.get_slice(":", 1)).name
	if id.begins_with("can:"):
		return "Lata"
	if id.begins_with("garden:"):
		return "Muda " + str(int(id.get_slice(":", 1)) + 1)
	if id == "workshop_door":
		return "Ferramentas" if task.stage == FirstTask.Stage.REPAIR else ""
	return {"board": "Passagem", "plant": "Canteiro", "bank": "Cabeceira", "support": "Apoio", "workbench": "Bancada", "workshop_exit": "Saída da oficina"}.get(id, "")

# --- Cinema: cutscenes, título, chuva e luz do mundo ---------------------------------
func _build_cinema() -> void:
	tint = CanvasModulate.new()
	tint.color = Color.WHITE
	add_child(tint)
	var sky := CanvasLayer.new()
	sky.layer = 1
	add_child(sky)
	weather = RainLayer.new()
	weather.name = "RainLayer"
	weather.setup(self, sky, self, _rain_puddle_rects())
	cinema = CanvasLayer.new()
	cinema.layer = 2
	add_child(cinema)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color("0b1410")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size = Vector2(1280, 0)
		bar.position = Vector2(0, 0 if top else 720)
		cinema.add_child(bar)
		cinema_bars.append(bar)
	cinema_title = EcoTheme.label("", 54, Color("fff5d8"))
	cinema_sub = EcoTheme.label("", 24, Color("f2d38a"))
	for title_label in [cinema_title, cinema_sub]:
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.06, 0.04, 0.9))
		title_label.add_theme_constant_override("shadow_offset_y", 3)
		title_label.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.06, 0.8))
		title_label.add_theme_constant_override("outline_size", 8)
		title_label.modulate.a = 0
		cinema.add_child(title_label)
	EcoTheme.place(cinema_title, Rect2(0, 270, 1280, 70))
	EcoTheme.place(cinema_sub, Rect2(0, 346, 1280, 36))
	cinema_skip = EcoTheme.label("Esc  pular cena", 15, Color("cfd8c2"))
	cinema_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	EcoTheme.place(cinema_skip, Rect2(980, 680, 280, 26))
	cinema_skip.visible = false
	cinema.add_child(cinema_skip)

func play_cutscene(script: Array, done: Callable = Callable()) -> void:
	if cutscene != null and cutscene.active:
		return
	_close_modal()
	field_action.cancel()
	_sync_pack_visibility()
	toast_time = 0
	cine_cam = camera.position
	cine_zoom = camera.zoom.x
	cutscene = Cutscene.new()
	cutscene.start(self, script, done)

func cutscene_active() -> bool:
	return cutscene != null and cutscene.active

func _cinema_enter() -> void:
	hud_chrome_state.clear()
	for node in hud_chrome:
		hud_chrome_state.append(node.visible)
		node.visible = false
	toast_label.visible = false
	cinema_skip.visible = true

func _cinema_exit() -> void:
	for i in hud_chrome.size():
		if is_instance_valid(hud_chrome[i]): hud_chrome[i].visible = hud_chrome_state[i] if i < hud_chrome_state.size() else true
	lia_walking = false
	lia_facing_override = Vector2.ZERO
	walking = false
	cinema_skip.visible = false
	cinema_title_time = cinema_title_duration
	interaction_revision = -1
	_update_hud()

func _cinema_title(text: String, sub: String, duration: float) -> void:
	cinema_title.text = text
	cinema_sub.text = sub
	cinema_title_time = 0
	cinema_title_duration = duration

func _update_cinema(delta: float) -> void:
	var target := 64.0 if cutscene_active() else 0.0
	for i in cinema_bars.size():
		var bar := cinema_bars[i]
		bar.size.y = move_toward(bar.size.y, target, delta * 220)
		bar.position.y = 0 if i == 0 else 720 - bar.size.y
	cinema_title_time = minf(cinema_title_time + delta, cinema_title_duration)
	var fade := 0.0
	if cinema_title_duration > 0:
		fade = minf(smoothstep(0.0, 0.7, cinema_title_time), 1.0 - smoothstep(cinema_title_duration - 0.7, cinema_title_duration, cinema_title_time))
	cinema_title.modulate.a = fade
	cinema_sub.modulate.a = fade
	rain_time += delta
	cine_shake_time += delta
	weather.advance(delta)
	rain_alpha = weather.amount
	if world.has_method("set_rain_intensity") and (rain_on or weather.amount > 0.0 or weather.wetness > 0.0):
		world.set_rain_intensity(weather.density())

func _abort_dialogue() -> void:
	AudioManager.set_calm(is_instance_valid(modal))
	if dialogue_tween != null and dialogue_tween.is_valid():
		dialogue_tween.kill()
	dialogue_tween = null
	dialogue.clear()
	dialogue_callback = Callable()
	if is_instance_valid(dialogue_panel):
		dialogue_panel.queue_free()

func cine_actor(who: String, point: Vector2, direction: Vector2, moving: bool) -> void:
	if who == "lia":
		lia_position = point
		lia_walking = moving
		if moving: lia_walk_time += get_process_delta_time()
		if direction != Vector2.ZERO: lia_facing_override = direction
	else:
		player_position = point
		walking = moving
		if moving: walk_time += get_process_delta_time()
		if direction != Vector2.ZERO: facing = direction

func cine_actor_position(who: String) -> Vector2:
	return lia_position if who == "lia" else player_position

func set_world_tint(color: Color) -> void:
	tint.color = color

func world_tint() -> Color:
	return tint.color

func set_rain(on: bool) -> void:
	rain_on = on
	weather.set_raining(on)
	AudioManager.set_rain(on)

## Relâmpago visual (o trovão vem do passo "sfx" logo em seguida na cena).
func rain_flash(strength := 1.0) -> void:
	weather.strike(strength)

## Esc: chuva, poças, clarão, tremor e som da chuva vão direto ao estado final.
func cinema_settle() -> void:
	cine_shake = 0.0
	weather.settle()
	rain_alpha = weather.amount
	if world.has_method("set_rain_intensity"):
		world.set_rain_intensity(1.0 if rain_on else 0.0)
	if not rain_on:
		AudioManager.set_weather("clear", -1.0, 0.0)

## Respingos que caem na água do mapa viram anéis maiores.
func rain_hits_water(point: Vector2) -> bool:
	var probe := Rect2(point - Vector2.ONE, Vector2(2, 2))
	for key in ["stream_shape", "pond_shape", "river_shape"]:
		var shape = world.get(key)
		if shape is WaterShape and shape.intersects(probe):
			return true
	return false

## Onde as poças podem surgir: trilhas de terra e as bordas dos canteiros.
func _rain_puddle_rects() -> Array:
	var constants: Dictionary = world.get_script().get_script_constant_map()
	var rects: Array = []
	for key in ["CLEARING_TRAILS", "TRAILS"]:
		if constants.has(key):
			for trail: Rect2 in constants[key]:
				rects.append(trail.grow(-6))
			break
	for garden: Vector2 in constants.get("GARDENS", []):
		rects.append(Rect2(garden - Vector2(34, 26), Vector2(68, 12)))
		rects.append(Rect2(garden + Vector2(-34, 14), Vector2(68, 12)))
	return rects

## Câmera da cena: tremor amortecido, limites do mapa e pixel da TELA estável.
func _apply_cine_camera() -> void:
	camera.zoom = Vector2.ONE * cine_zoom
	camera.position = cine_snap(cine_clamp(cine_cam + cine_shake_offset(), cine_zoom), cine_zoom)

## Ruído suave (duas frequências por eixo) com amplitude cine_shake.
func cine_shake_offset() -> Vector2:
	if cine_shake <= 0.0:
		return Vector2.ZERO
	var t := cine_shake_time
	return Vector2(sin(t * 31.0) * 0.6 + sin(t * 17.3 + 1.1) * 0.4, cos(t * 27.0) * 0.6 + sin(t * 13.1 + 2.3) * 0.4) * cine_shake

## Centro de câmera que mostra só o mapa no zoom dado (mesma regra dos limites da
## Camera2D, aplicada antes: o movimento desacelera em vez de bater na borda).
func cine_clamp(point: Vector2, zoom: float) -> Vector2:
	var area := cine_range(zoom)
	return point.clamp(area.position, area.end)

## Faixa de centros válidos da câmera no zoom dado (tamanho 0 se o mapa é menor que a tela).
func cine_range(zoom: float) -> Rect2:
	var area := Rect2(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	var half := Vector2(1280, 720) / maxf(zoom, 0.01) * 0.5
	var low := area.position + half
	var high := area.end - half
	for axis in 2:
		if low[axis] > high[axis]:
			low[axis] = (low[axis] + high[axis]) * 0.5
			high[axis] = low[axis]
	return Rect2(low, high - low)

## Arredonda no pixel da TELA (não no do mundo): com zoom 1,6 não há degraus de 1,6 px.
static func cine_snap(point: Vector2, zoom: float) -> Vector2:
	return (point * zoom).round() / zoom

# --- Saúde de VerdeVale ----------------------------------------------------------------
## Painel com o objetivo maior: indicadores, vista da vila e conquistas (tecla V).
func _open_health() -> void:
	if ui_busy():
		return
	var column := _build_modal_frame("Saúde de VerdeVale", "health", 760)
	column.add_child(HealthView.create(GameState.health_done))
	var close := EcoTheme.wood_button("Voltar ao jogo", _close_modal, true)
	column.add_child(close)
	close.grab_focus()

## Registra uma conquista. A faixa de ganho aparece na HUD quando a tela estiver livre.
func award_health(id: String) -> void:
	GameState.award_health(id, persist_progress)

func _health_line() -> String:
	var value := GameState.health_percent()
	var line := "Saúde de VerdeVale: %d%% · %s" % [value, VillageHealth.rank(value)[1]]
	if value < 100:
		line += "\nOs moradores também precisam de ajuda. Veja o painel com V."
	return line
