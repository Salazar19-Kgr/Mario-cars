extends Control
## Menú principal: jugar (1 o 2), pilotos, configuración y controles.

const World := preload("res://scripts/intro/showcase_world.gd")
const Ui := preload("res://scripts/ui/ui.gd")
const NAMES := ["Bruno", "Vera", "Sombra", "Tronco"]
const ACTION_NAMES := ["Acelerar", "Frenar / atrás", "Izquierda", "Derecha", "Saltar", "Derrapar"]

var time := 0.0
var shown := 0
var waiting := ""

var world: World
var options: VBoxContainer
var settings_panel: VBoxContainer
var controls_panel: Control
var settings_button: Button
var replay_button: Button
var quit_button: Button
var back_button: Button
var skip_check: CheckButton
var fullscreen_check: CheckButton
var volume_slider: HSlider
var pilot_buttons: Array[Button] = []
var quality_button: Button
var fps_button: Button
var key_buttons: Dictionary = {}
var message: Label

@onready var sfx: AudioStreamPlayer = $Sfx

func _ready() -> void:
	theme = Ui.theme()
	Settings.apply_quality(get_viewport())
	world = World.new()
	add_child(world)
	world.sun.shadow_enabled = Settings.quality > 0
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.07, 0.12, 0.66)
	shade.anchor_bottom = 1.0
	shade.offset_right = 540
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	var column := VBoxContainer.new()
	column.anchor_bottom = 1.0
	column.offset_left = 48
	column.offset_right = 488
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	Ui.label(column, "CUMBRE KART", 54)
	Ui.label(column, "La copa del valle", 22, Ui.SOFT)
	_build_main(column)
	_build_settings(column)
	Ui.label(column, "Versión 0.3.0", 16, Ui.SOFT)
	_build_controls()
	pilot_buttons[0].grab_focus.call_deferred()
	world.showcase(0.0, Settings.pilots[0])

func _build_main(parent: Control) -> void:
	options = VBoxContainer.new()
	options.add_theme_constant_override("separation", 8)
	parent.add_child(options)
	Ui.button(options, "1 JUGADOR", _race.bind(1))
	Ui.button(options, "2 JUGADORES", _race.bind(2))
	Ui.button(options, "MODO HISTORIA · PRÓXIMAMENTE").disabled = true
	for p in 2:
		pilot_buttons.append(Ui.button(options, "", _next_pilot.bind(p)))
	_name_pilots()
	settings_button = Ui.button(options, "CONFIGURACIÓN", _show_settings.bind(true))
	Ui.button(options, "CONTROLES", _show_controls.bind(true))
	replay_button = Ui.button(options, "VER INTRODUCCIÓN", func() -> void: get_tree().change_scene_to_file("res://scenes/intro.tscn"))
	quit_button = Ui.button(options, "SALIR", func() -> void: get_tree().quit())

func _build_settings(parent: Control) -> void:
	settings_panel = VBoxContainer.new()
	settings_panel.visible = false
	settings_panel.add_theme_constant_override("separation", 8)
	parent.add_child(settings_panel)
	quality_button = Ui.button(settings_panel, "", func() -> void:
		Settings.quality = (Settings.quality + 1) % 3
		Settings.apply_quality(get_viewport())
		world.sun.shadow_enabled = Settings.quality > 0
		_store())
	fps_button = Ui.button(settings_panel, "", func() -> void:
		Settings.max_fps = Settings.FPS_OPTIONS[(Settings.FPS_OPTIONS.find(Settings.max_fps) + 1) % Settings.FPS_OPTIONS.size()]
		_store())
	var touch := Ui.button(settings_panel, "BOTONES TÁCTILES: " + Settings.TOUCH_NAMES[Settings.touch_size])
	touch.pressed.connect(func() -> void:
		Settings.touch_size = (Settings.touch_size + 1) % 3
		touch.text = "BOTONES TÁCTILES: " + Settings.TOUCH_NAMES[Settings.touch_size]
		_store())
	skip_check = _toggle("Omitir introducción", Settings.skip_intro, func(on: bool) -> void: Settings.skip_intro = on)
	_toggle("Sincronización vertical", Settings.vsync, func(on: bool) -> void: Settings.vsync = on)
	fullscreen_check = _toggle("Pantalla completa", Settings.fullscreen, func(on: bool) -> void: Settings.fullscreen = on)
	fullscreen_check.visible = OS.has_feature("pc")
	Ui.label(settings_panel, "Volumen", 20)
	volume_slider = HSlider.new()
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = Settings.volume
	volume_slider.custom_minimum_size = Vector2(440, 36)
	volume_slider.value_changed.connect(func(value: float) -> void:
		Settings.volume = value
		_store())
	settings_panel.add_child(volume_slider)
	back_button = Ui.button(settings_panel, "VOLVER", _show_settings.bind(false))
	_name_settings()

func _toggle(text: String, on: bool, change: Callable) -> CheckButton:
	var check := CheckButton.new()
	check.text = text
	check.button_pressed = on
	check.custom_minimum_size = Vector2(440, 50)
	check.add_theme_font_size_override("font_size", 24)
	check.toggled.connect(func(value: bool) -> void:
		change.call(value)
		_store())
	settings_panel.add_child(check)
	return check

func _build_controls() -> void:
	controls_panel = ColorRect.new()
	(controls_panel as ColorRect).color = Color(0.04, 0.07, 0.12, 0.96)
	controls_panel.set_anchors_preset(PRESET_FULL_RECT)
	controls_panel.visible = false
	add_child(controls_panel)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(PRESET_FULL_RECT)
	controls_panel.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	centre.add_child(column)
	Ui.label(column, "CONTROLES DE TECLADO", 36)
	message = Ui.label(column, "Toca una tecla para cambiarla. ESC: pausa.", 20, Ui.SOFT)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for text in ["", "Jugador 1", "Jugador 2"]:
		Ui.label(grid, text, 24)
	for i in Settings.ACTIONS.size():
		Ui.label(grid, ACTION_NAMES[i], 24)
		for p in 2:
			var action := "p%d_%s" % [p + 1, Settings.ACTIONS[i]]
			key_buttons[action] = Ui.button(grid, "", _wait_key.bind(action), 260)
	Ui.button(column, "RESTAURAR TECLAS", func() -> void:
		Settings.reset_controls()
		Settings.save_settings()
		_name_keys())
	Ui.button(column, "VOLVER", _show_controls.bind(false))
	_name_keys()

func _race(count: int) -> void:
	Settings.players = count
	get_tree().change_scene_to_file("res://scenes/race.tscn")

func _next_pilot(player: int) -> void:
	Settings.pilots[player] = (Settings.pilots[player] + 1) % 4
	if Settings.pilots[0] == Settings.pilots[1]:
		Settings.pilots[player] = (Settings.pilots[player] + 1) % 4
	shown = Settings.pilots[player]
	_name_pilots()

func _name_pilots() -> void:
	for p in 2:
		pilot_buttons[p].text = "PILOTO J%d: %s" % [p + 1, NAMES[Settings.pilots[p]].to_upper()]
	shown = Settings.pilots[0] if time == 0.0 else shown

func _name_settings() -> void:
	quality_button.text = "GRÁFICOS: " + Settings.QUALITY_NAMES[Settings.quality]
	fps_button.text = "LÍMITE DE FPS: %d" % Settings.max_fps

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
	(quality_button if show_panel else settings_button).grab_focus()

func _show_controls(show_panel: bool) -> void:
	waiting = ""
	_name_keys()
	controls_panel.visible = show_panel
	if not show_panel:
		settings_button.grab_focus()

func _go_back() -> void:
	if controls_panel.visible:
		_show_controls(false)
	elif settings_panel.visible:
		_show_settings(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()

func _process(delta: float) -> void:
	time += delta
	world.showcase(time, shown)
