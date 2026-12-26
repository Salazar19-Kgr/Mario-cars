extends Control
## Menú principal en tarjetas: jugar, pilotos, ajustes y controles.

const World := preload("res://scripts/intro/showcase_world.gd")
const Ui := preload("res://scripts/ui/ui.gd")
const Card := preload("res://scripts/ui/card.gd")
const TouchEditor := preload("res://scripts/ui/touch_editor.gd")
const Race := preload("res://scripts/race/race.gd")
const ACTION_NAMES := ["Acelerar", "Frenar / atrás", "Izquierda", "Derecha", "Saltar", "Derrapar"]
const DRIVER_COLORS := [Color(0.45, 0.16, 0.13), Color(0.17, 0.34, 0.25), Color(0.17, 0.27, 0.42), Color(0.36, 0.26, 0.17)]

var time := 0.0
var shown := 0
var waiting := ""
var choosing := 0
## 0: solo elegir; 1 o 2: elegir y después correr.
var pending := 0
var pilots_title: Label
var done_button: Button

var world: World
var header: Control
var options: Control
var settings_panel: Control
var pilots_panel: Control
var controls_panel: Control
var settings_button: Button
var replay_button: Button
var quit_button: Button
var back_button: Button
var skip_check: Button
var fullscreen_check: Button
var volume_slider: HSlider
var pilot_buttons: Array[Button] = []
var driver_cards: Array[Button] = []
var play_button: Button
var pilot_card: Button
var controls_card: Button
var quality_card: Button
var fps_card: Button
var volume_card: Button
var key_buttons: Dictionary = {}
var message: Label

@onready var sfx: AudioStreamPlayer = $Sfx

func _ready() -> void:
	theme = Ui.theme()
	Settings.apply_quality(get_viewport())
	world = World.new()
	add_child(world)
	world.sun.shadow_enabled = Settings.quality > 0
	_build_header()
	_build_main()
	_build_pilots()
	_build_settings()
	_build_controls()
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
	Ui.label(titles, "La copa del valle", 20, Ui.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var version := Ui.label(header, "Versión 0.8.0", 15, Ui.SOFT)
	version.position = Vector2(20, 18)

func _build_main() -> void:
	options = Control.new()
	options.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(options)
	options.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var row := _bottom_row(options, 24)
	play_button = _card(row, "one", "1 JUGADOR", "Elige y corre", _choose.bind(1))
	_card(row, "two", "2 JUGADORES", "Sin internet", _choose.bind(2))
	_card(row, "story", "HISTORIA", "Próximamente", Callable()).disabled = true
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

func _card(parent: Control, icon: String, title: String, detail: String, action: Callable, side := Vector2(190, 180)) -> Card:
	var card := Card.new(icon, title, detail, side)
	if action.is_valid():
		card.pressed.connect(action)
	parent.add_child(card)
	return card

func _build_pilots() -> void:
	pilots_panel = Control.new()
	pilots_panel.visible = false
	pilots_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pilots_panel)
	pilots_panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pilots_title = Ui.label(pilots_panel, "", 28)
	pilots_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pilots_title.set_anchors_and_offsets_preset(PRESET_TOP_WIDE, PRESET_MODE_MINSIZE, 24)
	var row := _bottom_row(pilots_panel, 100)
	for i in 4:
		var stats: Array = Race.STATS[i]
		var detail := "Velocidad %s\nAceleración %s\nManejo %s" % [_dots(stats[0], 24.5, 27.0), _dots(stats[1], 10.5, 13.0), _dots(stats[2], 1.7, 2.3)]
		var card := _card(row, "", Race.NAMES[i].to_upper(), detail, _pick.bind(i), Vector2(220, 150))
		card.accent = DRIVER_COLORS[i]
		driver_cards.append(card)
	var bar := _bottom_row(pilots_panel, 24)
	for p in 2:
		pilot_buttons.append(Ui.button(bar, "", func() -> void:
			choosing = p
			shown = Settings.pilots[p]
			_name_pilots()))
	done_button = Ui.button(bar, "LISTO", _confirm_pilots, 220)
	_name_pilots()

func _dots(value: float, low: float, high: float) -> String:
	var n := clampi(roundi(remap(value, low, high, 1, 5)), 1, 5)
	return "●".repeat(n) + "○".repeat(5 - n)

func _pick(index: int) -> void:
	var other := 1 - choosing
	if Settings.pilots[other] == index:
		Settings.pilots[other] = Settings.pilots[choosing]
	Settings.pilots[choosing] = index
	shown = index
	# Con dos jugadores, tras elegir J1 le toca a J2.
	if pending == 2 and choosing == 0:
		choosing = 1
	_name_pilots()

func _name_pilots() -> void:
	if pilot_card != null:
		pilot_card.detail_label.text = "%s y %s" % [Race.NAMES[Settings.pilots[0]], Race.NAMES[Settings.pilots[1]]]
	for p in pilot_buttons.size():
		pilot_buttons[p].text = "%sJ%d: %s" % ["▶ " if p == choosing else "", p + 1, Race.NAMES[Settings.pilots[p]].to_upper()]
	for i in driver_cards.size():
		driver_cards[i].selected = Settings.pilots[choosing] == i
	if pilots_title != null:
		pilot_buttons[1].visible = pending != 1
		pilots_title.text = "Jugador %d, elige tu personaje" % (choosing + 1)
		done_button.text = "LISTO" if pending == 0 else "¡CORRER!"

func _build_settings() -> void:
	var parts := Ui.panel(self, "AJUSTES")
	settings_panel = parts[0]
	var column: VBoxContainer = parts[1]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	var side := Vector2(200, 150)
	quality_card = _card(grid, "graphics", "GRÁFICOS", "", func() -> void:
		Settings.quality = (Settings.quality + 1) % 3
		Settings.apply_quality(get_viewport())
		world.sun.shadow_enabled = Settings.quality > 0
		_store(), side)
	fps_card = _card(grid, "fps", "FPS", "", func() -> void:
		Settings.max_fps = Settings.FPS_OPTIONS[(Settings.FPS_OPTIONS.find(Settings.max_fps) + 1) % Settings.FPS_OPTIONS.size()]
		_store(), side)
	volume_card = _card(grid, "volume", "VOLUMEN", "", func() -> void:
		volume_slider.value = 0.0 if volume_slider.value >= 1.0 else volume_slider.value + 0.2, side)
	_toggle(grid, "sync", "SINCRONÍA V", Settings.vsync, func(on: bool) -> void: Settings.vsync = on)
	skip_check = _toggle(grid, "skip", "OMITIR INTRO", Settings.skip_intro, func(on: bool) -> void: Settings.skip_intro = on)
	fullscreen_check = _toggle(grid, "screen", "PANTALLA COMPLETA", Settings.fullscreen, func(on: bool) -> void: Settings.fullscreen = on)
	fullscreen_check.visible = OS.has_feature("pc")
	volume_slider = HSlider.new()
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = Settings.volume
	volume_slider.value_changed.connect(func(value: float) -> void:
		Settings.volume = value
		_store())
	column.add_child(volume_slider)
	back_button = Ui.button(column, "VOLVER", _show_settings.bind(false))
	_name_settings()

func _toggle(parent: Control, icon: String, title: String, on: bool, change: Callable) -> Card:
	var card := _card(parent, icon, title, "Sí" if on else "No", Callable(), Vector2(200, 150))
	card.toggle_mode = true
	card.set_pressed_no_signal(on)
	card.selected = false
	card.toggled.connect(func(value: bool) -> void:
		card.detail_label.text = "Sí" if value else "No"
		change.call(value)
		_store())
	return card

func _build_controls() -> void:
	var parts := Ui.panel(self, "CONTROLES")
	controls_panel = parts[0]
	var column: VBoxContainer = parts[1]
	message = Ui.label(column, "Toca una tecla para cambiarla. ESC: pausa.", 18, Ui.SOFT)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for text in ["", "Jugador 1", "Jugador 2"]:
		Ui.label(grid, text, 20)
	for i in Settings.ACTIONS.size():
		Ui.label(grid, ACTION_NAMES[i], 20)
		for p in 2:
			var action := "p%d_%s" % [p + 1, Settings.ACTIONS[i]]
			key_buttons[action] = Ui.button(grid, "", _wait_key.bind(action), 230)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	Ui.button(row, "BOTONES TÁCTILES", _open_editor)
	Ui.button(row, "RESTAURAR TECLAS", func() -> void:
		Settings.reset_controls()
		Settings.save_settings()
		_name_keys())
	Ui.button(row, "VOLVER", _show_controls.bind(false), 140)
	_name_keys()

## En el teléfono se abre directamente el editor táctil.
func _open_controls() -> void:
	if OS.has_feature("mobile"):
		_open_editor()
	else:
		_show_controls(true)

func _open_editor() -> void:
	controls_panel.visible = false
	options.visible = false
	header.visible = false
	var editor := TouchEditor.new()
	editor.name = "TouchEditor"
	editor.closed.connect(func() -> void:
		options.visible = true
		header.visible = true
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

func _name_settings() -> void:
	quality_card.detail_label.text = Settings.QUALITY_NAMES[Settings.quality].capitalize()
	fps_card.detail_label.text = "Máximo %d" % Settings.max_fps
	volume_card.detail_label.text = "%d%%" % roundi(Settings.volume * 100)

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
	_name_settings()

func _show_settings(show_panel: bool) -> void:
	settings_panel.visible = show_panel
	options.visible = not show_panel
	header.visible = not show_panel
	(quality_card if show_panel else settings_button).grab_focus()

func _show_pilots(show_panel: bool) -> void:
	pilots_panel.visible = show_panel
	options.visible = not show_panel
	choosing = 0
	pending = 0
	# El título se oculta para dejar ver la cara del piloto.
	header.visible = not show_panel
	shown = Settings.pilots[0]
	_name_pilots()
	(driver_cards[shown] if show_panel else pilot_card).grab_focus()

func _show_controls(show_panel: bool) -> void:
	waiting = ""
	_name_keys()
	controls_panel.visible = show_panel
	options.visible = not show_panel
	header.visible = not show_panel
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

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()

func _process(delta: float) -> void:
	time += delta
	world.showcase(time, shown, true, pilots_panel.visible)
