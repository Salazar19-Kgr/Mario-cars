extends RefCounted
## Estilo común de botones y textos.

const PAPER := Color(0.93, 0.94, 0.94)
const SOFT := Color(0.68, 0.76, 0.84)

static func box(bg: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.border_width_left = 8
	style.content_margin_left = 24
	style.content_margin_right = 20
	style.corner_radius_top_right = 16
	return style

static func theme() -> Theme:
	var t := Theme.new()
	var normal := box(Color(0.07, 0.12, 0.2, 0.9), Color(0.45, 0.55, 0.65))
	var hover := box(Color(0.13, 0.22, 0.33, 0.97), PAPER)
	var pressed := box(Color(0.4, 0.12, 0.1), PAPER)
	var disabled := box(Color(0.07, 0.1, 0.15, 0.7), Color(0.3, 0.34, 0.38))
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("focus", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.6, 0.66))
	return t

static func button(parent: Control, text: String, action := Callable(), width := 440.0) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(width, 54)
	b.add_theme_font_size_override("font_size", 24)
	if action.is_valid():
		b.pressed.connect(action)
		b.mouse_entered.connect(func() -> void:
			if not b.disabled:
				b.grab_focus())
	parent.add_child(b)
	return b

static func label(parent: Control, text: String, size: int, color := PAPER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.09, 0.16))
	l.add_theme_constant_override("outline_size", maxi(size / 6, 4))
	parent.add_child(l)
	return l
