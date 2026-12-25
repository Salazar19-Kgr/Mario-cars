extends Control
## Carrera local: 1 o 2 jugadores en pantalla dividida contra rivales CPU.

const World := preload("res://scripts/intro/showcase_world.gd")
const Track := preload("res://scripts/race/track.gd")
const Kart := preload("res://scripts/race/kart_physics.gd")
const TouchPad := preload("res://scripts/race/touch_pad.gd")
const Ui := preload("res://scripts/ui/ui.gd")
const NAMES := ["Bruno", "Vera", "Sombra", "Tronco"]
## velocidad, aceleración, manejo, peso
const STATS := [[27.0, 11.0, 1.9, 1.2], [25.5, 13.0, 2.15, 1.0], [25.0, 12.5, 2.3, 0.9], [26.5, 11.5, 1.8, 1.4]]

var track := Track.new()
var world: World
var karts: Array[Kart] = []
var order: Array[int] = []
var cameras: Array[Camera3D] = []
var huds: Array[Label] = []
var engines: Array[AudioStreamPlayer] = []
var countdown := 3.4
var elapsed := 0.0
var banner: Label
var pause_panel: Control
var results_panel: Control

func _ready() -> void:
	theme = Ui.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	_build_views()
	_build_karts()
	_build_overlay()
	_update_visuals(1.0)

func _build_views() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	var first: SubViewport
	for p in Settings.players:
		var container := SubViewportContainer.new()
		container.stretch = true
		container.size_flags_horizontal = SIZE_EXPAND_FILL
		container.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(container)
		var viewport := SubViewport.new()
		Settings.apply_quality(viewport)
		container.add_child(viewport)
		if first == null:
			first = viewport
			world = World.new()
			viewport.add_child(world)
			_build_track_extras()
		else:
			viewport.world_3d = first.find_world_3d()
		var camera := Camera3D.new()
		camera.fov = 72.0
		viewport.add_child(camera)
		camera.make_current()
		cameras.append(camera)
		var hud := Ui.label(container_overlay(container), "", 30)
		hud.position = Vector2(20, 14)
		huds.append(hud)
		if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
			var pad := TouchPad.new()
			pad.player = p + 1
			container_overlay(container).add_child(pad)
	world.sun.shadow_enabled = Settings.quality > 0

## Capa 2D sobre una vista (el contenedor de viewport no admite hijos normales).
func container_overlay(container: SubViewportContainer) -> Control:
	if container.has_meta("overlay"):
		return container.get_meta("overlay")
	var layer := Control.new()
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(layer)
	container.set_meta("overlay", layer)
	var fit := func() -> void:
		layer.global_position = container.global_position
		layer.size = container.size
	container.resized.connect(fit)
	container.item_rect_changed.connect(fit)
	return layer

func _build_track_extras() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.57, 0.6)
	for side in [-1.0, 1.0]:
		for i in range(0, Track.SAMPLES, 4):
			var a: Vector3 = track.points[i] + track.direction(i).cross(Vector3.UP) * side * (Track.WALL + 1.0)
			var j := posmod(i + 4, Track.SAMPLES)
			var b: Vector3 = track.points[j] + track.direction(j).cross(Vector3.UP) * side * (Track.WALL + 1.0)
			_block(Vector3(0.18, 0.22, a.distance_to(b)), material, (a + b) * 0.5 + Vector3(0, 0.55, 0), b - a)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.3, 0.18)
	for ramp: int in Kart.RAMPS:
		var direction := track.direction(ramp)
		var node := _block(Vector3(8.6, 0.2, 2.6), wood, track.points[ramp] + Vector3(0, 0.3, 0), direction)
		node.rotate_object_local(Vector3.RIGHT, 0.24)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.9, 0.9)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.06)
	for x in 12:
		for z in 2:
			var direction := track.direction(0)
			var position_on_line := track.points[0] + direction.cross(Vector3.UP) * (x * 0.75 - 4.12) + direction * z * 0.75
			_block(Vector3(0.75, 0.03, 0.75), white if (x + z) % 2 == 0 else dark, position_on_line + Vector3(0, 0.05, 0), direction)

func _block(dimensions: Vector3, material: Material, at: Vector3, facing: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	world.add_child(node)
	node.look_at_from_position(at, at + facing, Vector3.UP)
	return node

func _build_karts() -> void:
	order = [Settings.pilots[0]]
	if Settings.players == 2:
		order.append(Settings.pilots[1] if Settings.pilots[1] != order[0] else (order[0] + 1) % 4)
	for i in 4:
		if not i in order:
			order.append(i)
	for slot in 4:
		var kart := Kart.new()
		kart.setup(track, -8 - 14 * (slot / 2), -2.2 if slot % 2 == 0 else 2.2, STATS[order[slot]])
		karts.append(kart)
		if slot < Settings.players:
			# Marca flotante para reconocer a cada jugador.
			var tag := Label3D.new()
			tag.text = "J%d" % (slot + 1)
			tag.font = Ui.BOLD
			tag.font_size = 96
			tag.pixel_size = 0.006
			tag.outline_size = 24
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.position = Vector3(0, 3.6, 0)
			world.karts[order[slot]].add_child(tag)
	for p in Settings.players:
		var engine := AudioStreamPlayer.new()
		var stream: AudioStreamWAV = load("res://audio/engine.wav").duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2
		engine.stream = stream
		engine.volume_db = -14.0
		add_child(engine)
		engine.play()
		engines.append(engine)

func _build_overlay() -> void:
	banner = Ui.label(self, "", 150)
	banner.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	var pause_button := Ui.button(self, "PAUSA", toggle_pause, 130)
	pause_button.focus_mode = FOCUS_NONE
	pause_button.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 10)
	pause_panel = _menu_panel("PAUSA", [["CONTINUAR", toggle_pause], ["REINICIAR", restart], ["MENÚ PRINCIPAL", to_menu]])
	results_panel = _menu_panel("RESULTADOS", [["OTRA CARRERA", restart], ["MENÚ PRINCIPAL", to_menu]])

func _menu_panel(title: String, entries: Array) -> Control:
	var parts := Ui.panel(self, title)
	for entry: Array in entries:
		Ui.button(parts[1], entry[0], entry[1], 320)
	return parts[0]

## Columna interior de un panel de cristal.
func _column(panel: Control) -> VBoxContainer:
	return panel.get_child(0).get_child(1).get_child(0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		toggle_pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		toggle_pause()

func toggle_pause() -> void:
	if results_panel.visible:
		return
	pause_panel.visible = not pause_panel.visible
	for engine in engines:
		engine.stream_paused = pause_panel.visible
	if pause_panel.visible:
		(_column(pause_panel).get_child(1) as Button).grab_focus()

func restart() -> void:
	get_tree().reload_current_scene()

func to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _physics_process(delta: float) -> void:
	if pause_panel.visible:
		return
	if countdown > 0.0:
		countdown -= delta
		return
	elapsed += delta
	for slot in 4:
		var kart := karts[slot]
		var was_finished := kart.finished()
		if slot < Settings.players and not was_finished:
			var p := "p%d_" % (slot + 1)
			kart.step(delta, Input.get_action_strength(p + "accel"), Input.get_action_strength(p + "brake"),
				Input.get_axis(p + "right", p + "left"), Input.is_action_pressed(p + "jump"), Input.is_action_pressed(p + "drift"))
		else:
			# Rivales CPU, y jugadores que ya cruzaron la meta.
			var steer := kart.autopilot(-2.0 + slot * 1.3)
			var throttle := 0.86 + slot * 0.02 if kart.speed < kart.max_speed * (0.88 + slot * 0.02) else 0.0
			kart.step(delta, 0.0 if was_finished else throttle, 1.0 if was_finished and kart.speed > 6.0 else 0.0, steer, false, false)
		if not was_finished and kart.finished():
			kart.finish_time = elapsed
	for a in 4:
		for b in range(a + 1, 4):
			karts[a].collide(karts[b])
	if not results_panel.visible and range(Settings.players).all(func(p: int) -> bool: return karts[p].finished()):
		_show_results()

func _process(delta: float) -> void:
	_update_visuals(delta)

func standings() -> Array:
	var slots := [0, 1, 2, 3]
	slots.sort_custom(func(a: int, b: int) -> bool:
		var x := karts[a]
		var y := karts[b]
		if x.finish_time >= 0.0 or y.finish_time >= 0.0:
			return x.finish_time >= 0.0 and (y.finish_time < 0.0 or x.finish_time < y.finish_time)
		return x.progress > y.progress)
	return slots

func _show_results() -> void:
	var column := _column(results_panel)
	var lines := PackedStringArray()
	var places := standings()
	for i in 4:
		var slot: int = places[i]
		var who: String = NAMES[order[slot]] + ("  (J%d)" % (slot + 1) if slot < Settings.players else "  (CPU)")
		var time := "%.2f s" % karts[slot].finish_time if karts[slot].finish_time >= 0.0 else "en pista"
		lines.append("%dº  %s   %s" % [i + 1, who, time])
	var label := Ui.label(column, "\n".join(lines), 30)
	column.move_child(label, 1)
	results_panel.visible = true
	(column.get_child(2) as Button).grab_focus()

func _update_visuals(delta: float) -> void:
	var places := standings()
	for slot in 4:
		var kart := karts[slot]
		var model: Node3D = world.karts[order[slot]]
		(model.get_meta("flames") as Node3D).visible = kart.boost > 0.0
		var lean := 0.0
		if kart.drifting:
			lean = 0.3 * signf(angle_difference(atan2(-kart.velocity.x, -kart.velocity.z), kart.yaw))
		model.transform = Transform3D(Basis(Vector3.UP, kart.yaw + lean), kart.position)
		for child in model.get_children():
			if child is CPUParticles3D:
				child.emitting = absf(kart.speed) > 6.0 and kart.grounded()
		world._play(order[slot], "Cheer" if kart.finished() else "Sit_Chair_Idle")
	for p in Settings.players:
		var kart := karts[p]
		var goal := kart.position - kart.forward() * 7.5 + Vector3(0, 3.4, 0)
		var camera := cameras[p]
		camera.position = goal if delta >= 1.0 else camera.position.lerp(goal, 1.0 - exp(-9.0 * delta))
		camera.look_at(kart.position + kart.forward() * 3.0 + Vector3(0, 1.2, 0))
		huds[p].text = "J%d · %s\n%dº de 4   Vuelta %d/%d\n%.2f s   %d km/h%s" % [p + 1, NAMES[order[p]], places.find(p) + 1, kart.lap(), Kart.LAPS, elapsed, int(absf(kart.speed) * 3.6), "   TURBO" if kart.boost > 0.0 else ""]
		engines[p].pitch_scale = 0.7 + absf(kart.speed) / 20.0
	banner.visible = not pause_panel.visible and not results_panel.visible
	if countdown > 0.4:
		banner.text = str(clampi(int(ceil(countdown - 0.4)), 1, 3))
	elif elapsed < 0.8:
		banner.text = "¡YA!"
	else:
		banner.text = ""
