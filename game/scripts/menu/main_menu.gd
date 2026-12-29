extends Control
## Menú principal en tarjetas: jugar, pilotos, ajustes y controles.

const World := preload("res://scripts/intro/showcase_world.gd")
const Ui := preload("res://scripts/ui/ui.gd")
const Card := preload("res://scripts/ui/card.gd")
const Screen := preload("res://scripts/ui/screen.gd")
const TouchEditor := preload("res://scripts/ui/touch_editor.gd")
const Maps := preload("res://scripts/world/maps.gd")
const Roster := preload("res://scripts/world/roster.gd")
const ACTION_NAMES := ["Acelerar", "Frenar / atrás", "Izquierda", "Derecha", "Saltar", "Derrapar", "Usar poder"]

var time := 0.0
var shown := 0
var waiting := ""
var choosing := 0
## 0: solo elegir; 1 o 2: elegir y después correr.
var pending := 0
var done_button: Button

var world: World
var header: Control
var options: Control
var settings_panel: Screen
var pilots_panel: Screen
var controls_panel: Screen
var maps_panel: Screen
var settings_button: Button
var replay_button: Button
var quit_button: Button
var back_button: Button
var skip_check: Button
var fullscreen_check: Button
var map_buttons: Array[Button] = []
var volume_label: Label
var volume_slider: HSlider
var pilot_buttons: Array[Button] = []
var driver_cards: Array[Button] = []
var play_button: Button
var pilot_card: Button
var controls_card: Button
var map_card: Card
var quality_buttons: Array[Button] = []
var key_buttons: Dictionary = {}
var message: Label

@onready var sfx: AudioStreamPlayer = $Sfx

func _ready() -> void:
	theme = Ui.theme()
	get_viewport().disable_3d = false
	Settings.apply_quality(get_viewport())
	Maps.current = Settings.map
	world = World.new()
	add_child(world)
	world.sun.shadow_enabled = Settings.quality > 0
	_build_header()
	_build_main()
	_build_pilots()
	_build_settings()
	_build_controls()
	_build_maps()
	shown = Settings.pilots[0]
	play_button.grab_focus.call_deferred()
	world.showcase(0.0, shown, true)

func _build_header() -> void:
	header = Control.new()
	header.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(header)
	header.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var titles := VBoxContainer.new()
	titles.mouse_filter = MOUSE_FILTER_IGNORE
	titles.add_theme_constant_override("separation", -8)
	header.add_child(titles)
	titles.set_anchors_and_offsets_preset(PRESET_TOP_WIDE, PRESET_MODE_MINSIZE, 14)
	Ui.label(titles, "CUMBRE KART", 62).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.label(titles, "La copa del valle · %s" % Maps.data()["name"], 20, Ui.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var version := Ui.label(header, "Versión 0.9.3", 15, Ui.SOFT)
	version.position = Vector2(20, 18)
	var logo := TextureRect.new()
	logo.texture = load("res://textures/icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo.position = Vector2(20, 44)
	logo.size = Vector2(176, 176)
	header.add_child(logo)

func _build_main() -> void:
	options = Control.new()
	options.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(options)
	options.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var row := _bottom_row(options, 24)
	play_button = _card(row, "one", "1 JUGADOR", "Elige y corre", _choose.bind(1))
	_card(row, "two", "2 JUGADORES", "Sin internet", _choose.bind(2))
	map_card = _card(row, "story", "PISTA", Maps.data()["name"], _show_maps.bind(true))
	pilot_card = _card(row, "pilot", "PILOTOS", "", _show_pilots.bind(true))
	settings_button = _card(row, "gear", "AJUSTES", "Imagen y sonido", _show_settings.bind(true))
	controls_card = _card(row, "controls", "CONTROLES", "Botones y teclas", _open_controls)
	_name_pilots()
	var corner := HBoxContainer.new()
	corner.add_theme_constant_override("separation", 10)
	options.add_child(corner)
	replay_button = Ui.button(corner, "VER INTRO", func() -> void: get_tree().change_scene_to_file("res://scenes/intro.tscn"), 140)
	quit_button = Ui.button(corner, "SALIR", func() -> void: get_tree().quit(), 100)
	corner.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 14)

func _bottom_row(parent: Control, margin: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, margin)
	row.grow_vertical = GROW_DIRECTION_BEGIN
	return row

func _card(parent: Control, icon: String, title: String, detail: String, action: Callable, side := Vector2(170, 180)) -> Card:
	var card := Card.new(icon, title, detail, side)
	if action.is_valid():
		card.pressed.connect(action)
	parent.add_child(card)
	return card

## Con una pantalla negra delante no se dibuja ni se actualiza el mundo 3D.
func _quiet(on: bool) -> void:
	world.visible = not on
	get_viewport().disable_3d = on
	options.visible = not on
	header.visible = not on

func _exit_tree() -> void:
	get_viewport().disable_3d = false

func _build_maps() -> void:
	maps_panel = Screen.new("PISTA")
	add_child(maps_panel)
	maps_panel.back_pressed.connect(_show_maps.bind(false))
	maps_panel.note.text = "Toca una pista"
	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 18)
	maps_panel.body.add_child(grid)
	for i in Maps.LIST.size():
		var tile := Screen.tile(grid, load("res://textures/maps/%d.jpg" % i), str(Maps.LIST[i]["name"]).to_upper(), Vector2(380, 270))
		tile.size_flags_vertical = SIZE_SHRINK_CENTER
		tile.set_pressed_no_signal(i == Settings.map)
		tile.pressed.connect(_pick_map.bind(i))
		map_buttons.append(tile)

func _show_maps(show_panel: bool) -> void:
	maps_panel.visible = show_panel
	_quiet(show_panel)
	(map_buttons[Settings.map] if show_panel else map_card as Button).grab_focus()

func _pick_map(index: int) -> void:
	if index == Settings.map:
		map_buttons[index].set_pressed_no_signal(true)
		_show_maps(false)
		return
	Settings.map = index
	Settings.save_settings()
	get_tree().reload_current_scene()

func _build_pilots() -> void:
	pilots_panel = Screen.new("PILOTOS")
	add_child(pilots_panel)
	pilots_panel.back_pressed.connect(_show_pilots.bind(false))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	pilots_panel.body.add_child(grid)
	for i in Roster.LIST.size():
		var picture: Texture2D = load("res://textures/pilots/%s.jpg" % Roster.LIST[i]["id"])
		var tile := Screen.tile(grid, picture, str(Roster.LIST[i]["name"]).to_upper(), Vector2(226, 236))
		tile.pressed.connect(_pick.bind(i))
		driver_cards.append(tile)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 12)
	pilots_panel.body.add_child(bar)
	for p in 2:
		pilot_buttons.append(Ui.button(bar, "", func() -> void:
			choosing = p
			shown = Settings.pilots[p]
			_name_pilots()))
	done_button = Ui.button(bar, "LISTO", _confirm_pilots, 220)
	_name_pilots()

func _pick(index: int) -> void:
	var other := 1 - choosing
	if Settings.pilots[other] == index:
		Settings.pilots[other] = Settings.pilots[choosing]
	Settings.pilots[choosing] = index
	shown = index
	# Con dos jugadores, tras elegir J1 le toca a J2.
	if pending == 2 and choosing == 0:
		choosing = 1
	Settings.save_settings()
	_name_pilots()

func _name_pilots() -> void:
	if pilot_card != null:
		pilot_card.detail_label.text = "%s y %s" % [Roster.LIST[Settings.pilots[0]]["name"], Roster.LIST[Settings.pilots[1]]["name"]]
	for p in pilot_buttons.size():
		pilot_buttons[p].text = "%sJ%d: %s" % ["▶ " if p == choosing else "", p + 1, str(Roster.LIST[Settings.pilots[p]]["name"]).to_upper()]
	for i in driver_cards.size():
		driver_cards[i].set_pressed_no_signal(Settings.pilots[choosing] == i)
	if pilots_panel != null and done_button != null:
		pilot_buttons[1].visible = pending != 1
		var current: Dictionary = Roster.LIST[Settings.pilots[choosing]]
		pilots_panel.note.text = "Jugador %d · %s: %s" % [choosing + 1, current["name"], current["line"]]
		done_button.text = "LISTO" if pending == 0 else "¡CORRER!"

func _build_settings() -> void:
	settings_panel = Screen.new("AJUSTES")
	add_child(settings_panel)
	settings_panel.back_pressed.connect(_show_settings.bind(false))
	back_button = settings_panel.back
	quality_buttons = settings_panel.choices("Gráficos", ["Baja", "Media", "Alta"], Settings.quality, func(i: int) -> void:
		Settings.quality = i
		Settings.apply_quality(get_viewport())
		world.sun.shadow_enabled = i > 0
		_store())
	var fps_names := Settings.FPS_OPTIONS.map(func(v: int) -> String: return "%d" % v)
	settings_panel.choices("FPS máximos", fps_names, Settings.FPS_OPTIONS.find(Settings.max_fps), func(i: int) -> void:
		Settings.max_fps = Settings.FPS_OPTIONS[i]
		_store())
	var line := settings_panel.row("Volumen")
	volume_slider = HSlider.new()
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = Settings.volume
	volume_slider.custom_minimum_size = Vector2(440, 40)
	volume_slider.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(volume_slider)
	volume_label = Ui.label(line, "%d%%" % roundi(Settings.volume * 100), 22)
	volume_label.custom_minimum_size = Vector2(80, 0)
	volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_slider.value_changed.connect(func(value: float) -> void:
		Settings.volume = value
		volume_label.text = "%d%%" % roundi(value * 100)
		_store())
	_toggle("Sincronía vertical", Settings.vsync, func(on: bool) -> void: Settings.vsync = on)
	skip_check = _toggle("Omitir intro", Settings.skip_intro, func(on: bool) -> void: Settings.skip_intro = on)
	if OS.has_feature("pc"):
		fullscreen_check = _toggle("Pantalla completa", Settings.fullscreen, func(on: bool) -> void: Settings.fullscreen = on)
	Ui.label(settings_panel.body, "Carro: \"Car Concept\" de E. Chadwick / DGG (CC BY 4.0), modificado · Personajes VRoid", 14, Ui.SOFT)

func _toggle(title: String, on: bool, change: Callable) -> Button:
	var button := Ui.button(settings_panel.row(title), "Sí" if on else "No", Callable(), 140)
	button.toggle_mode = true
	button.set_pressed_no_signal(on)
	button.toggled.connect(func(value: bool) -> void:
		button.text = "Sí" if value else "No"
		change.call(value)
		_store())
	return button

func _build_controls() -> void:
	controls_panel = Screen.new("CONTROLES")
	add_child(controls_panel)
	controls_panel.back_pressed.connect(_show_controls.bind(false))
	message = controls_panel.note
	message.text = "Toca una tecla para cambiarla. ESC: pausa."
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	controls_panel.body.add_child(grid)
	for text in ["", "Jugador 1", "Jugador 2"]:
		Ui.label(grid, text, 20)
	for i in Settings.ACTIONS.size():
		Ui.label(grid, ACTION_NAMES[i], 20)
		for p in 2:
			var action := "p%d_%s" % [p + 1, Settings.ACTIONS[i]]
			key_buttons[action] = Ui.button(grid, "", _wait_key.bind(action), 280)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	controls_panel.body.add_child(row)
	Ui.button(row, "BOTONES TÁCTILES", _open_editor)
	Ui.button(row, "RESTAURAR TECLAS", func() -> void:
		Settings.reset_controls()
		Settings.save_settings()
		_name_keys())
	_name_keys()

## En el teléfono se abre directamente el editor táctil.
func _open_controls() -> void:
	if OS.has_feature("mobile"):
		_open_editor()
	else:
		_show_controls(true)

func _open_editor() -> void:
	controls_panel.visible = false
	_quiet(true)
	var editor := TouchEditor.new()
	editor.name = "TouchEditor"
	editor.theme = Screen.flat_theme()
	editor.closed.connect(func() -> void:
		_quiet(false)
		controls_card.grab_focus())
	add_child(editor)

func _choose(count: int) -> void:
	_show_pilots(true)
	pending = count
	_name_pilots()

func _confirm_pilots() -> void:
	if pending > 0:
		_race(pending)
	else:
		_show_pilots(false)

func _race(count: int) -> void:
	Settings.players = count
	get_tree().change_scene_to_file("res://scenes/race.tscn")

func _name_keys() -> void:
	for action: String in key_buttons:
		key_buttons[action].text = OS.get_keycode_string(Settings.keys[action])

func _wait_key(action: String) -> void:
	waiting = action
	key_buttons[action].text = "Pulsa una tecla…"

func _input(event: InputEvent) -> void:
	if waiting == "" or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var used := Settings.assign_key(waiting, event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	message.text = "Tecla guardada." if used == "" else "Esa tecla ya está en uso. Elige otra."
	if used == "":
		Settings.save_settings()
	waiting = ""
	_name_keys()

func _store() -> void:
	Settings.apply()
	Settings.save_settings()

func _show_settings(show_panel: bool) -> void:
	settings_panel.visible = show_panel
	_quiet(show_panel)
	(quality_buttons[Settings.quality] if show_panel else settings_button).grab_focus()

func _show_pilots(show_panel: bool) -> void:
	pilots_panel.visible = show_panel
	_quiet(show_panel)
	choosing = 0
	pending = 0
	shown = Settings.pilots[0]
	_name_pilots()
	(driver_cards[shown] if show_panel else pilot_card).grab_focus()

func _show_controls(show_panel: bool) -> void:
	waiting = ""
	_name_keys()
	controls_panel.visible = show_panel
	_quiet(show_panel)
	if not show_panel:
		controls_card.grab_focus()

func _go_back() -> void:
	if has_node("TouchEditor"):
		($TouchEditor as TouchEditor).close()
	elif controls_panel.visible:
		_show_controls(false)
	elif settings_panel.visible:
		_show_settings(false)
	elif pilots_panel.visible:
		_show_pilots(false)
	elif maps_panel.visible:
		_show_maps(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()

func _process(delta: float) -> void:
	if not world.visible:
		return
	time += delta
	world.showcase(time, shown, true)
