extends Control
## Menú inicial. Solo muestra opciones que ya funcionan.

const NAMES := ["Bruno", "Vera", "Sombra", "Tronco"]

var pilot := 0
var time := 0.0

@onready var world: Node3D = $World
@onready var pilot_button: Button = %PilotButton
@onready var options: VBoxContainer = %Options
@onready var settings_panel: VBoxContainer = %SettingsPanel
@onready var settings_button: Button = %SettingsButton
@onready var replay_button: Button = %ReplayButton
@onready var quit_button: Button = %QuitButton
@onready var skip_check: CheckButton = %SkipCheck
@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var volume_slider: HSlider = %VolumeSlider
@onready var back_button: Button = %BackButton
@onready var sfx: AudioStreamPlayer = $Sfx

func _ready() -> void:
	skip_check.button_pressed = Settings.skip_intro
	fullscreen_check.button_pressed = Settings.fullscreen
	fullscreen_check.visible = OS.has_feature("pc")
	volume_slider.value = Settings.volume
	pilot_button.pressed.connect(_next_pilot)
	settings_button.pressed.connect(_show_settings.bind(true))
	back_button.pressed.connect(_show_settings.bind(false))
	replay_button.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/intro.tscn"))
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	skip_check.toggled.connect(func(on: bool) -> void:
		Settings.skip_intro = on
		_store())
	fullscreen_check.toggled.connect(func(on: bool) -> void:
		Settings.fullscreen = on
		_store())
	volume_slider.value_changed.connect(func(value: float) -> void:
		Settings.volume = value
		_store())
	for button: Button in [pilot_button, settings_button, replay_button, quit_button, back_button]:
		button.focus_entered.connect(sfx.play)
		button.mouse_entered.connect(button.grab_focus)
	pilot_button.grab_focus()
	world.showcase(0.0, pilot)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)

func _process(delta: float) -> void:
	time += delta
	world.showcase(time, pilot)

func _next_pilot() -> void:
	pilot = (pilot + 1) % NAMES.size()
	pilot_button.text = "PILOTO: %s" % NAMES[pilot].to_upper()

func _store() -> void:
	Settings.apply()
	Settings.save_settings()

func _show_settings(show_panel: bool) -> void:
	settings_panel.visible = show_panel
	options.visible = not show_panel
	(skip_check if show_panel else pilot_button).grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and settings_panel.visible:
		_show_settings(false)
