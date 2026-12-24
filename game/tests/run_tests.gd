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

	DirAccess.remove_absolute(settings.path)
	print("Fallos: %d" % failures)
	quit(1 if failures > 0 else 0)
