extends SceneTree
## Pruebas: godot --headless --path game -s res://tests/run_tests.gd

var failures := 0

func check(condition: bool, name: String) -> void:
	print(("OK    " if condition else "FALLO ") + name)
	if not condition:
		failures += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var settings: Node = root.get_node("Settings")
	settings.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(settings.path)
	settings.intro_seen = false
	settings.skip_intro = true
	check(not settings.should_skip_intro(), "la primera vez la intro no se omite")
	settings.intro_seen = true
	check(settings.should_skip_intro(), "se omite despues si el ajuste esta activo")
	settings.volume = 0.35
	check(settings.save_settings() == OK, "guardar ajustes")
	settings.volume = 1.0
	settings.skip_intro = false
	settings.load_settings()
	check(is_equal_approx(settings.volume, 0.35) and settings.skip_intro, "recargar ajustes")

	settings.intro_seen = false
	var intro: Control = load("res://scenes/intro.tscn").instantiate()
	root.add_child(intro)
	await process_frame
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	intro._unhandled_input(enter)
	check(not intro.leaving, "Enter no corta la intro antes del aviso")
	intro.t = intro.PROMPT_AT + 0.1
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	intro._unhandled_input(touch)
	check(intro.leaving and settings.intro_seen, "un toque continua y marca la intro como vista")
	intro.queue_free()
	await process_frame

	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.settings_button.pressed.emit()
	check(menu.settings_panel.visible and not menu.options.visible, "abrir configuracion")
	menu.skip_check.button_pressed = false
	menu.skip_check.button_pressed = true
	check(settings.skip_intro, "el interruptor cambia el ajuste")
	menu.back_button.pressed.emit()
	check(menu.options.visible, "volver al menu")

	menu._choose(2)
	menu._pick(2)
	check(menu.choosing == 1 and settings.pilots[0] == 2, "despues de J1 elige J2")
	menu._pick(2)
	check(settings.pilots[0] != settings.pilots[1], "dos jugadores con personajes distintos")
	menu._show_pilots(false)
	menu._open_editor()
	await process_frame
	var pad = menu.get_node("TouchEditor").pad
	pad.move_button("accel", Vector2(600, 300))
	var moved: Array = settings.layout(1, "accel").duplicate()
	check(pad.button_at(Vector2(600, 300)) == "accel", "se puede mover un boton tactil")
	menu.get_node("TouchEditor")._resize(0.2)
	menu.get_node("TouchEditor").close()
	settings.layouts.clear()
	settings.load_settings()
	check(is_equal_approx(settings.layout(1, "accel")[0], moved[0]), "la posicion tactil se guarda")
	settings.reset_layout(1)
	check(settings.layout(1, "accel")[0] == 74.0, "restaurar botones tactiles")

	menu.queue_free()
	await process_frame
	_test_controls(settings)
	_test_driving()
	await _test_race(settings)
	check(race_done, "la prueba de carrera llega hasta el final")

	DirAccess.remove_absolute(settings.path)
	print("Fallos: %d" % failures)
	quit(1 if failures > 0 else 0)

func _test_controls(settings: Node) -> void:
	settings.reset_controls()
	check(InputMap.has_action("p1_accel") and InputMap.has_action("p2_drift"), "acciones de dos jugadores")
	check(settings.assign_key("p2_accel", KEY_W) == "p1_accel", "no permite teclas repetidas")
	check(settings.assign_key("p1_accel", KEY_I) == "" and settings.keys["p1_accel"] == KEY_I, "reasignar tecla")
	settings.save_settings()
	settings.keys["p1_accel"] = KEY_W
	settings.load_settings()
	check(settings.keys["p1_accel"] == KEY_I, "las teclas se guardan")
	settings.reset_controls()
	check(settings.keys["p1_accel"] == KEY_W, "restaurar teclas")

func _drive(kart, seconds: float, throttle: float, brake := 0.0, steer := 0.0, jump := false) -> void:
	for i in int(seconds * 60):
		kart.step(1.0 / 60.0, throttle, brake, steer, jump, false)

func _test_driving() -> void:
	var Track = load("res://scripts/race/track.gd")
	var Kart = load("res://scripts/race/kart_physics.gd")
	var track = Track.new()
	var kart = Kart.new()
	kart.setup(track, 0, 0.0, [25.0, 12.0, 2.0, 1.0])
	_drive(kart, 1.0, 1.0)
	check(kart.speed > 8.0, "acelera")
	_drive(kart, 1.0, 0.0, 1.0)
	check(kart.speed < 0.0, "frena y da marcha atras")
	kart.speed = 0.0
	kart.velocity = Vector3.ZERO
	_drive(kart, 0.1, 0.0, 0.0, 0.0, true)
	check(kart.position.y > 0.3, "salta")
	_drive(kart, 2.0, 0.0)
	check(kart.grounded(), "vuelve al suelo")
	_drive(kart, 4.0, 1.0, 0.0, 1.0)
	var offset: Vector3 = kart.position - track.points[kart.index]
	check(Vector2(offset.x, offset.z).length() < Track.WALL + 0.8, "el muro lo mantiene en pista")

var race_done := false

func _test_items(race: Node) -> void:
	var kart = race.karts[0]
	kart.item = "turbo"
	race.items.use(0, race.karts, race.standings())
	check(kart.boost > 1.0 and kart.item == "", "el turbo se usa una vez")
	kart.item = "shield"
	race.items.use(0, race.karts, race.standings())
	kart.hit()
	check(kart.spin <= 0.0, "el escudo absorbe un golpe")
	kart.hit()
	check(kart.spin > 0.0, "sin escudo hay trompo")
	kart.spin = 0.0
	race.items.boxes[0]["wait"] = 0.0
	kart.position = race.items.boxes[0]["position"]
	race.items.update(0.1, race.karts, race.standings())
	check(kart.item != "", "la caja entrega un poder")
	var places: Array = race.standings()
	var last: int = places[-1]
	race.karts[last].item = "rocket"
	race.items.use(last, race.karts, places)
	var target = race.karts[places[-2]]
	for i in 400:
		race.items.update(1.0 / 60.0, race.karts, places)
	check(race.items.rockets.is_empty() and target.spin > 0.0, "el cohete alcanza al de delante")
	for k in race.karts:
		k.spin = 0.0
		k.item = ""
		k.boost = 0.0

func _test_race(settings: Node) -> void:
	settings.players = 2
	var race = load("res://scenes/race.tscn").instantiate()
	root.add_child(race)
	await process_frame
	check(race.cameras.size() == 2, "pantalla dividida para dos")
	race.countdown = 0.0
	Input.action_press("p2_accel")
	for i in 60:
		race._physics_process(1.0 / 60.0)
	check(race.karts[1].speed > 5.0 and race.karts[0].speed < 1.0, "cada jugador mueve solo su kart")
	Input.action_release("p2_accel")
	_test_items(race)
	# El piloto automático da las vueltas a todos.
	for i in 60 * 240:
		for kart in race.karts:
			if not kart.finished():
				kart.step(1.0 / 60.0, 1.0 if kart.speed < 20.0 else 0.0, 0.0, kart.autopilot(0.0), false, false)
		if race.karts.all(func(k) -> bool: return k.finished()):
			break
	check(race.karts.all(func(k) -> bool: return k.finished()), "se completan las vueltas")
	race._physics_process(1.0 / 60.0)
	check(race.results_panel.visible, "aparecen los resultados")
	check(race.next_in > 0.0 and race.next_map() != race.Maps.current, "se anuncia la siguiente pista")
	race.next_in = 0.0
	race.queue_free()
	await process_frame
	race_done = true
