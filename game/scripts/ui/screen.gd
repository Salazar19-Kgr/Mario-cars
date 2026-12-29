extends Control
## Pantalla de configuración: negro liso, sin desenfoques ni 3D detrás (nada de tirones).

signal back_pressed

const Ui := preload("res://scripts/ui/ui.gd")
const RED := Color(0.76, 0.07, 0.12)
const FOCUS := Color(0.92, 0.93, 0.95)
const LINE := Color(0.16, 0.17, 0.19)
const FILL := Color(0.055, 0.06, 0.07)

var body: VBoxContainer
var back: Button
var note: Label

static func flat(bg: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	return style

static func flat_theme() -> Theme:
	var t := Ui.theme()
	for state in ["normal", "disabled"]:
		t.set_stylebox(state, "Button", flat(FILL, LINE))
	t.set_stylebox("hover", "Button", flat(Color(0.09, 0.1, 0.12), LINE))
	t.set_stylebox("pressed", "Button", flat(RED, RED))
	t.set_stylebox("hover_pressed", "Button", flat(RED, RED))
	var focus := flat(Color.TRANSPARENT, FOCUS, 2)
	focus.draw_center = false
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	return t

func _init(title := "") -> void:
	visible = false
	theme = flat_theme()
	var black := ColorRect.new()
	black.color = Color.BLACK
	add_child(black)
	black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	column.add_child(head)
	back = Ui.button(head, "‹  VOLVER", func() -> void: back_pressed.emit(), 150)
	var mark := ColorRect.new()
	mark.color = RED
	mark.custom_minimum_size = Vector2(6, 40)
	mark.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(mark)
	Ui.label(head, title, 34)
	note = Ui.label(head, "", 18, Ui.SOFT)
	note.size_flags_horizontal = SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, 2)
	column.add_child(rule)
	body = VBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	column.add_child(body)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

## Fila de ajuste: nombre a la izquierda, controles a la derecha.
func row(title: String) -> HBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", flat(FILL, LINE))
	frame.custom_minimum_size = Vector2(0, 72)
	body.add_child(frame)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	frame.add_child(line)
	var name_label := Ui.label(line, title, 22)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return line

## Opciones excluyentes; devuelve los botones en el mismo orden.
func choices(title: String, names: Array, current: int, change: Callable) -> Array[Button]:
	var line := row(title)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for i in names.size():
		var b := Ui.button(line, str(names[i]), Callable(), 140)
		b.toggle_mode = true
		b.button_group = group
		b.set_pressed_no_signal(i == current)
		b.pressed.connect(change.bind(i))
		buttons.append(b)
	return buttons

## Ficha con imagen para elegir piloto o pista.
static func tile(parent: Control, picture: Texture2D, title: String, side: Vector2) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = side
	parent.add_child(b)
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	var image := TextureRect.new()
	image.texture = picture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.size_flags_vertical = SIZE_EXPAND_FILL
	image.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(image)
	var text := Ui.label(column, title, 21)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b
