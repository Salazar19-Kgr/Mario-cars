extends Control
## Editor de botones táctiles: arrastrar para mover, − y + para el tamaño.

signal closed

const Ui := preload("res://scripts/ui/ui.gd")
const TouchPad := preload("res://scripts/race/touch_pad.gd")
const NAMES := {"left": "Izquierda", "right": "Derecha", "accel": "Gas", "brake": "Freno", "jump": "Salto", "drift": "Derrape", "item": "Poder"}

var mode := 1
var pad: TouchPad
var view: Control
var info: Label
var mode_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.08, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view = Control.new()
	add_child(view)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 18)
	info = Ui.label(column, "", 24)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var first := _row(column)
	mode_button = Ui.button(first, "", func() -> void: _show_mode(3 - mode))
	Ui.button(first, "TAMAÑO  −", func() -> void: _resize(-0.1), 170)
	Ui.button(first, "TAMAÑO  +", func() -> void: _resize(0.1), 170)
	var second := _row(column)
	Ui.button(second, "MÁS TRANSPARENTE", func() -> void: _fade(-0.15), 240)
	Ui.button(second, "MENOS TRANSPARENTE", func() -> void: _fade(0.15), 260)
	Ui.button(second, "RESTAURAR", func() -> void:
		Settings.reset_layout(mode)
		_show_mode(mode), 170)
	Ui.button(second, "LISTO", close, 140)
	_show_mode(mode)

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row

func _show_mode(value: int) -> void:
	mode = value
	mode_button.text = "EDITANDO: %d JUGADOR%s" % [mode, "ES" if mode == 2 else ""]
	if pad != null:
		pad.queue_free()
	# Con dos jugadores se edita media pantalla; la otra mitad es igual.
	view.position = Vector2.ZERO
	view.size = Vector2((size.x - 6.0) / 2.0 if mode == 2 else size.x, size.y)
	pad = TouchPad.new()
	pad.editing = true
	pad.mode = mode
	pad.changed.connect(_name_selected)
	view.add_child(pad)
	_name_selected()

func _name_selected() -> void:
	info.text = "Arrastra un botón para moverlo" if pad.selected == "" else "%s · tamaño %d%%" % [NAMES[pad.selected], roundi(Settings.layout(mode, pad.selected)[2] * 100)]

func _resize(step: float) -> void:
	if pad.selected == "":
		info.text = "Primero toca un botón"
		return
	var item: Array = Settings.layout(mode, pad.selected)
	item[2] = clampf(item[2] + step, 0.5, 1.8)
	pad.refresh()
	_name_selected()

func _fade(step: float) -> void:
	Settings.touch_alpha = clampf(Settings.touch_alpha + step, 0.25, 1.0)
	pad.queue_redraw()

func close() -> void:
	Settings.save_settings()
	closed.emit()
	queue_free()
