extends Control
## Botones táctiles multitoque de un jugador. También sirve de lienzo al editor.

signal changed

const LEFT_SIDE := ["left", "right"]
const BASE := {"left": 58.0, "right": 58.0, "accel": 58.0, "brake": 49.0, "jump": 44.0, "drift": 44.0, "item": 50.0}
const TEXT := {"left": "◀", "right": "▶", "accel": "GAS", "brake": "FRENO", "jump": "SALTO", "drift": "DERRAPE", "item": "PODER"}

var player := 1
var mode := 0
var editing := false
var selected := ""
var dragging := false
var fingers: Dictionary = {}
var buttons: Array = []

func _ready() -> void:
	if mode == 0:
		mode = Settings.players
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP if editing else MOUSE_FILTER_IGNORE
	resized.connect(refresh)
	refresh()

func refresh() -> void:
	buttons = []
	for action: String in BASE:
		var item: Array = Settings.layout(mode, action)
		var r: float = BASE[action] * item[2]
		var x: float = item[0] if action in LEFT_SIDE else size.x - item[0]
		var at := Vector2(clampf(x, r, maxf(r, size.x - r)), clampf(size.y - item[1], r, maxf(r, size.y - r)))
		buttons.append([action, at, r])
	queue_redraw()

## Guarda la posición como distancia a la esquina, válida en cualquier pantalla.
func move_button(action: String, to: Vector2) -> void:
	var item: Array = Settings.layout(mode, action)
	var r: float = BASE[action] * item[2]
	to = to.clamp(Vector2(r, r), size - Vector2(r, r))
	item[0] = to.x if action in LEFT_SIDE else size.x - to.x
	item[1] = size.y - to.y
	refresh()

func button_at(point: Vector2) -> String:
	var found := ""
	for button: Array in buttons:
		if point.distance_to(button[1]) <= button[2] * 1.15:
			found = button[0]
	return found

func _gui_input(event: InputEvent) -> void:
	if not editing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = false
		if event.pressed:
			var hit := button_at(event.position)
			if hit != "":
				selected = hit
				dragging = true
				changed.emit()
				queue_redraw()
	elif event is InputEventMouseMotion and dragging:
		move_button(selected, event.position)

func _input(event: InputEvent) -> void:
	if editing:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var down: bool = event is InputEventScreenDrag or event.pressed
		var local: Vector2 = get_global_transform().affine_inverse() * event.position
		var hit := button_at(local) if down else ""
		_set_finger(event.index, "" if hit == "" else "p%d_%s" % [player, hit])

func _set_finger(finger: int, action: String) -> void:
	var previous: String = fingers.get(finger, "")
	if previous == action:
		return
	if action == "":
		fingers.erase(finger)
	else:
		fingers[finger] = action
		Input.action_press(action)
	if previous != "" and not previous in fingers.values():
		Input.action_release(previous)
	queue_redraw()

func release_all() -> void:
	for finger: int in fingers.keys():
		_set_finger(finger, "")

func _exit_tree() -> void:
	release_all()

func _draw() -> void:
	var font := get_theme_default_font()
	var alpha: float = Settings.touch_alpha
	for button: Array in buttons:
		var held: bool = "p%d_%s" % [player, button[0]] in fingers.values() or (editing and selected == button[0])
		draw_circle(button[1], button[2], Color(0.45, 0.17, 0.14, 0.8 * alpha) if held else Color(0.05, 0.09, 0.14, 0.55 * alpha))
		draw_arc(button[1], button[2], 0, TAU, 40, Color(0.91, 0.93, 0.94, 0.55 * alpha), 2.5, true)
		var text: String = TEXT[button[0]]
		var font_size := int(button[2] * (0.62 if text.length() < 3 else 0.34))
		draw_string(font, button[1] + Vector2(-button[2], font_size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, button[2] * 2, font_size, Color(0.91, 0.93, 0.94, alpha))
