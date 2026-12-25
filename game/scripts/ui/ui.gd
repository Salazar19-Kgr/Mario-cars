extends RefCounted
## Estilo común: tipografía, botones translúcidos y paneles de cristal.

const PAPER := Color(0.91, 0.93, 0.94)
const SOFT := Color(0.66, 0.74, 0.81)
const BOLD := preload("res://fonts/ChakraPetch-Bold.ttf")
const MEDIUM := preload("res://fonts/ChakraPetch-Medium.ttf")

static func box(bg: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(10)
	return style

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = MEDIUM
	var normal := box(Color(0.05, 0.09, 0.14, 0.55), Color(0.8, 0.86, 0.9, 0.2))
	var hover := box(Color(0.09, 0.16, 0.24, 0.72), Color(0.85, 0.9, 0.93, 0.55))
	for state in ["normal", "disabled"]:
		t.set_stylebox(state, "Button", normal)
	for state in ["hover", "focus"]:
		t.set_stylebox(state, "Button", hover)
	t.set_stylebox("pressed", "Button", box(Color(0.42, 0.17, 0.14, 0.8), PAPER))
	t.set_color("font_color", "Button", PAPER)
	return t

static func button(parent: Control, text: String, action := Callable(), width := 220.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 52)
	b.add_theme_font_size_override("font_size", 21)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b

static func label(parent: Control, text: String, size: int, color := PAPER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size >= 26:
		l.add_theme_font_override("font", BOLD)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.07, 0.12, 0.8))
	l.add_theme_constant_override("outline_size", maxi(size / 7, 3))
	parent.add_child(l)
	return l

## Panel centrado de cristal. Devuelve [contenedor exterior, columna interior].
static func panel(parent: Control, title: String) -> Array:
	var centre := CenterContainer.new()
	centre.visible = false
	centre.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	centre.add_child(frame)
	var glass: ColorRect = load("res://scripts/ui/glass.gd").new(28.0)
	glass.look(Color(0.03, 0.06, 0.1, 0.62), 0.14)
	frame.add_child(glass)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	frame.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	label(column, title, 34).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return [centre, column]
