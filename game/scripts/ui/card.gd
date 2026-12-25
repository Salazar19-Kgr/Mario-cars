extends Button
## Mini tarjeta de cristal: icono, título y detalle.

const Glass := preload("res://scripts/ui/glass.gd")
const Icon := preload("res://scripts/ui/icon.gd")
const Ui := preload("res://scripts/ui/ui.gd")

var glass: ColorRect
var box: VBoxContainer
var title_label: Label
var detail_label: Label
var accent := Color(0.42, 0.17, 0.14)
var selected := false:
	set(value):
		selected = value
		_paint()

func _init(icon := "", title := "", detail := "", side := Vector2(190, 180)) -> void:
	custom_minimum_size = side
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	glass = Glass.new()
	add_child(glass)
	glass.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box = VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	if icon != "":
		box.add_child(Icon.new(icon, minf(side.y * 0.34, 62.0)))
	title_label = Ui.label(box, title, 22 if side.x >= 180 else 19)
	detail_label = Ui.label(box, detail, 17, Ui.SOFT)
	for l: Label in [title_label, detail_label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = MOUSE_FILTER_IGNORE
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
		s.connect(_paint)
	toggled.connect(func(_on: bool) -> void: _paint())
	_paint()

func _paint() -> void:
	if glass == null:
		return
	var tint := Color(0.04, 0.08, 0.13, 0.46)
	var edge := 0.12
	if selected or (toggle_mode and button_pressed):
		tint = Color(accent, 0.62)
		edge = 0.28
	if is_inside_tree() and (is_hovered() or has_focus()) and not disabled:
		tint.a += 0.12
		edge = 0.34
	if disabled:
		tint = Color(0.05, 0.06, 0.08, 0.66)
		edge = 0.05
	glass.look(tint, edge)
	box.modulate.a = 0.5 if disabled else 1.0
