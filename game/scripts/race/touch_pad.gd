extends Control
## Botones táctiles multitoque de un jugador, dentro de su mitad de pantalla.

var player := 1
var fingers: Dictionary = {}
var buttons: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var r: float = [48.0, 58.0, 70.0][Settings.touch_size]
	if Settings.players == 2:
		r *= 0.82
	var w := size.x
	var h := size.y
	buttons = [
		["left", Vector2(r + 16, h - r - 24), r, "◀"],
		["right", Vector2(r * 3.2 + 16, h - r - 24), r, "▶"],
		["accel", Vector2(w - r - 16, h - r - 24), r, "GAS"],
		["brake", Vector2(w - r * 3.2 - 16, h - r - 24), r * 0.85, "FRENO"],
		["jump", Vector2(w - r - 16, h - r * 3.2 - 24), r * 0.75, "SALTO"],
		["drift", Vector2(w - r * 3.2 - 16, h - r * 3.0 - 24), r * 0.75, "DERRAPE"],
	]
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var down: bool = event is InputEventScreenDrag or event.pressed
		var local: Vector2 = get_global_transform().affine_inverse() * event.position
		var action := ""
		if down:
			for button: Array in buttons:
				if local.distance_to(button[1]) <= button[2] * 1.15:
					action = "p%d_%s" % [player, button[0]]
		_set_finger(event.index, action)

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
	for button: Array in buttons:
		var held: bool = "p%d_%s" % [player, button[0]] in fingers.values()
		draw_circle(button[1], button[2], Color(0.55, 0.16, 0.13, 0.85) if held else Color(0.07, 0.12, 0.2, 0.5))
		draw_arc(button[1], button[2], 0, TAU, 32, Color(0.93, 0.94, 0.94, 0.6), 3.0, true)
		var font_size := int(button[2] * (0.62 if str(button[3]).length() < 3 else 0.34))
		draw_string(font, button[1] + Vector2(-button[2], font_size * 0.36), button[3], HORIZONTAL_ALIGNMENT_CENTER, button[2] * 2, font_size, Color(0.93, 0.94, 0.94, 0.95))
