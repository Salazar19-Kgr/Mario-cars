extends Control
## Carrera local: 1 o 2 jugadores en pantalla dividida contra rivales CPU.

const World := preload("res://scripts/intro/showcase_world.gd")
const Track := preload("res://scripts/race/track.gd")
const Kart := preload("res://scripts/race/kart_physics.gd")
const TouchPad := preload("res://scripts/race/touch_pad.gd")
const Ui := preload("res://scripts/ui/ui.gd")
const Items := preload("res://scripts/race/items.gd")
const Maps := preload("res://scripts/world/maps.gd")
const Roster := preload("res://scripts/world/roster.gd")
const B := preload("res://scripts/world/build.gd")
const RACERS := 6
## Todos corren igual: velocidad, aceleración, manejo, peso.
const STATS := [26.5, 12.0, 2.05, 1.1]

var track: Track
var items: Items
var box_nodes: Array[Node3D] = []
var oil_nodes: Array[Node3D] = []
var rocket_nodes: Array[Node3D] = []
var clock := 0.0
var world: World
var karts: Array[Kart] = []
var order: Array[int] = []
var cameras: Array[Camera3D] = []
var huds: Array[Label] = []
var engines: Array[Dictionary] = []
var countdown := 3.4
var elapsed := 0.0
var banner: Label
var pause_panel: Control
var results_panel: Control
## Segundos que quedan para pasar solo a la siguiente pista.
var next_in := 0.0
var next_label: Label
const NEXT_WAIT := 10.0

func _ready() -> void:
	theme = Ui.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	Maps.current = Settings.map
	track = Track.new()
	items = Items.new(track)
	items.rng.randomize()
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
		camera.far = 1500.0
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
	var wood := B.material(Color(0.95, 0.65, 0.08), 0.4, 0.4, 0.35)
	for ramp: int in Kart.RAMPS:
		var node := _block(Vector3(8.4, 0.2, 2.6), wood, track.points[ramp] + Vector3(0, 0.3, 0), track.direction(ramp))
		node.rotate_object_local(Vector3.RIGHT, 0.24)
	var white := B.material(Color(0.93, 0.93, 0.93))
	var dark := B.material(Color(0.04, 0.04, 0.05))
	for x in 12:
		for z in 2:
			var direction := track.direction(0)
			var at := track.points[0] + direction.cross(Vector3.UP) * (x * 0.75 - 4.12) + direction * z * 0.75
			_block(Vector3(0.75, 0.03, 0.75), white if (x + z) % 2 == 0 else dark, at + Vector3(0, 0.03, 0), direction)
	var gift := B.material(Color(0.1, 0.75, 1.0, 0.82), 0.3, 0.1, 1.5)
	var trim := B.material(Color(1.0, 0.82, 0.25), 0.8, 0.25, 0.6)
	for box in items.boxes:
		var node := Node3D.new()
		node.position = box["position"] + Vector3(0, 1.1, 0)
		node.scale = Vector3.ONE * 1.35
		world.add_child(node)
		B.box(node, Vector3.ONE * 1.1, gift, Vector3.ZERO)
		for axis in [Vector3(1.16, 0.12, 0.12), Vector3(0.12, 1.16, 0.12), Vector3(0.12, 0.12, 1.16)]:
			B.box(node, axis, trim, Vector3.ZERO)
		var mark := Label3D.new()
		mark.text = "?"
		mark.font = Ui.BOLD
		mark.font_size = 110
		mark.pixel_size = 0.008
		mark.outline_size = 28
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = false
		node.add_child(mark)
		box_nodes.append(node)

func _block(dimensions: Vector3, material: Material, at: Vector3, facing: Vector3) -> MeshInstance3D:
	var node := B.box(world, dimensions, material, at)
	node.look_at_from_position(at, at + facing, Vector3.UP)
	return node

func _build_karts() -> void:
	order = [Settings.pilots[0]]
	if Settings.players == 2:
		order.append(Settings.pilots[1])
	var rivals := range(Roster.LIST.size()).filter(func(i: int) -> bool: return not i in order)
	rivals.shuffle()
	order.append_array(rivals.slice(0, RACERS - order.size()))
	for slot in RACERS:
		var kart := Kart.new()
		kart.setup(track, -8 - 9 * (slot / 2), -2.2 if slot % 2 == 0 else 2.2, STATS)
		karts.append(kart)
		var model := world.kart(order[slot])
		if slot < Settings.players:
			# Marca flotante para reconocer a cada jugador.
			var tag := Label3D.new()
			tag.text = "J%d" % (slot + 1)
			tag.font = Ui.BOLD
			tag.font_size = 72
			tag.pixel_size = 0.006
			tag.outline_size = 18
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.position = Vector3(0, 3.0, 0)
			model.add_child(tag)
	for p in Settings.players:
		var engine := {"start": _sound("engine_start", false, -6.0), "idle": _sound("engine_idle", true, -9.0),
			"drive": _sound("engine_drive", true, -60.0), "pitch": 1.0, "mix": 0.0}
		(engine["idle"] as AudioStreamPlayer).volume_db = -60.0
		engines.append(engine)

func _sound(file: String, looping: bool, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://audio/%s.wav" % file).duplicate()
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	player.play()
	return player

## Arranque, ralentí y marcha: el tono sube con cada cambio y cae al pasar de marcha.
func _update_engine(p: int, delta: float) -> void:
	var engine: Dictionary = engines[p]
	var kart := karts[p]
	var ratio := clampf(absf(kart.speed) / kart.max_speed, 0.0, 1.25)
	var gear := mini(int(ratio * 5.0), 4)
	var revs := clampf(ratio * 5.0 - gear, 0.0, 1.0)
	var pitch := 0.55 + gear * 0.11 + revs * 0.45 + (0.18 if kart.boost > 0.0 else 0.0)
	# Durante el arranque suena solo la grabación de encendido.
	var running := clampf((3.4 - countdown - 1.9) / 0.6, 0.0, 1.0) if countdown > 0.0 else 1.0
	engine["pitch"] = lerpf(engine["pitch"], pitch, 1.0 - exp(-12.0 * delta))
	engine["mix"] = lerpf(engine["mix"], smoothstep(0.5, 6.0, absf(kart.speed)), 1.0 - exp(-8.0 * delta))
	var idle: AudioStreamPlayer = engine["idle"]
	var drive: AudioStreamPlayer = engine["drive"]
	idle.volume_db = linear_to_db(maxf(0.35 * running * (1.0 - engine["mix"]), 0.001))
	drive.volume_db = linear_to_db(maxf(0.32 * running * engine["mix"], 0.001))
	idle.pitch_scale = 1.0 + 0.4 * ratio
	drive.pitch_scale = engine["pitch"]

func _build_overlay() -> void:
	banner = Ui.label(self, "", 150)
	banner.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	var pause_button := Ui.button(self, "PAUSA", toggle_pause, 130)
	pause_button.focus_mode = FOCUS_NONE
	pause_button.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 10)
	pause_button.grow_horizontal = GROW_DIRECTION_BEGIN
	pause_panel = _menu_panel("PAUSA", [["CONTINUAR", toggle_pause], ["REINICIAR", restart], ["MENÚ PRINCIPAL", to_menu]])
	results_panel = _menu_panel("RESULTADOS", [["SIGUIENTE PISTA", next_race], ["REPETIR PISTA", restart], ["MENÚ PRINCIPAL", to_menu]])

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
		for key in ["start", "idle", "drive"]:
			(engine[key] as AudioStreamPlayer).stream_paused = pause_panel.visible
	if pause_panel.visible:
		(_column(pause_panel).get_child(1) as Button).grab_focus()

func next_map() -> int:
	return (Maps.current + 1) % Maps.LIST.size()

## Encadena la carrera en la pista siguiente, sin pasar por el menú.
func next_race() -> void:
	next_in = 0.0
	Settings.map = next_map()
	Settings.save_settings()
	get_tree().reload_current_scene()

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
	var places := standings()
	items.update(delta, karts, places)
	for slot in RACERS:
		var kart := karts[slot]
		var was_finished := kart.finished()
		if slot < Settings.players and not was_finished:
			var p := "p%d_" % (slot + 1)
			kart.step(delta, Input.get_action_strength(p + "accel"), Input.get_action_strength(p + "brake"),
				Input.get_axis(p + "right", p + "left"), Input.is_action_pressed(p + "jump"), Input.is_action_pressed(p + "drift"))
			if Input.is_action_just_pressed(p + "item") and kart.item != "" and kart.spin <= 0.0:
				items.use(slot, karts, places)
		else:
			# Rivales CPU, y jugadores que ya cruzaron la meta.
			var steer := kart.autopilot(-2.5 + slot)
			var throttle := 0.9 + slot * 0.015 if kart.speed < kart.max_speed * (0.88 + slot * 0.018) else 0.0
			# Los rivales usan su poder un momento después de recogerlo.
			if kart.item != "" and kart.item_age > 1.0 + slot * 0.4 and not was_finished:
				items.use(slot, karts, places)
			kart.step(delta, 0.0 if was_finished else throttle, 1.0 if was_finished and kart.speed > 6.0 else 0.0, steer, false, false)
		if not was_finished and kart.finished():
			kart.finish_time = elapsed
	for a in RACERS:
		for b in range(a + 1, RACERS):
			karts[a].collide(karts[b])
	if not results_panel.visible and range(Settings.players).all(func(p: int) -> bool: return karts[p].finished()):
		_show_results()

func _process(delta: float) -> void:
	_update_visuals(delta)
	if next_in > 0.0:
		next_in -= delta
		if next_in > 0.0:
			_name_next()
		else:
			next_race()

func standings() -> Array:
	var slots := range(RACERS)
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
	for i in RACERS:
		var slot: int = places[i]
		var who: String = Roster.LIST[order[slot]]["name"] + ("  (J%d)" % (slot + 1) if slot < Settings.players else "  (CPU)")
		var time := "%.2f s" % karts[slot].finish_time if karts[slot].finish_time >= 0.0 else "en pista"
		lines.append("%dº  %s   %s" % [i + 1, who, time])
	var label := Ui.label(column, "\n".join(lines), 30)
	column.move_child(label, 1)
	next_label = Ui.label(column, "", 24, Ui.SOFT)
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.move_child(next_label, 2)
	next_in = NEXT_WAIT
	_name_next()
	results_panel.visible = true
	(column.get_child(3) as Button).grab_focus()

func _name_next() -> void:
	next_label.text = "Siguiente: %s en %d s" % [Maps.LIST[next_map()]["name"], ceili(next_in)]

func _update_visuals(delta: float) -> void:
	var places := standings()
	_update_items(delta)
	for slot in RACERS:
		var kart := karts[slot]
		var model: Node3D = world.karts[order[slot]]
		(model.get_meta("flames") as Node3D).visible = kart.boost > 0.0
		var lean := 0.0
		if kart.drifting:
			lean = 0.3 * signf(angle_difference(atan2(-kart.velocity.x, -kart.velocity.z), kart.yaw))
		var whirl := kart.spin * TAU * 2.0 / 1.1 if kart.spin > 0.0 else 0.0
		model.transform = Transform3D(Basis(Vector3.UP, kart.yaw + lean + whirl), kart.position)
		(model.get_meta("shield") as Node3D).visible = kart.shield > 0.0
		(model.get_meta("dust") as CPUParticles3D).emitting = absf(kart.speed) > 6.0 and kart.grounded()
		world.celebrate(order[slot], kart.finished())
	for p in Settings.players:
		var kart := karts[p]
		var goal := kart.position - kart.forward() * 7.2 + Vector3(0, 4.0, 0)
		var camera := cameras[p]
		camera.position = goal if delta >= 1.0 else camera.position.lerp(goal, 1.0 - exp(-9.0 * delta))
		camera.look_at(kart.position + kart.forward() * 3.0 + Vector3(0, 1.2, 0))
		huds[p].text = "J%d · %s\n%dº de %d   Vuelta %d/%d\n%.2f s   %d km/h%s%s" % [p + 1, Roster.LIST[order[p]]["name"], places.find(p) + 1, RACERS, kart.lap(), Kart.LAPS, elapsed, int(absf(kart.speed) * 3.6), "   TURBO" if kart.boost > 0.0 else "", "\nPODER: %s" % Items.NAMES[kart.item] if kart.item != "" else ""]
		_update_engine(p, delta)
	banner.visible = not pause_panel.visible and not results_panel.visible
	if countdown > 0.4:
		banner.text = str(clampi(int(ceil(countdown - 0.4)), 1, 3))
	elif elapsed < 0.8:
		banner.text = "¡YA!"
	else:
		banner.text = ""

## Gira las cajas y dibuja manchas de aceite y cohetes.
func _update_items(delta: float) -> void:
	clock += delta
	for i in box_nodes.size():
		var node := box_nodes[i]
		node.visible = items.boxes[i]["wait"] <= 0.0
		node.rotation.y = clock * 1.6 + i
		node.position.y = 1.1 + sin(clock * 3.0 + i) * 0.15
	while oil_nodes.size() < items.oils.size():
		var slick := Node3D.new()
		world.add_child(slick)
		B.cylinder(slick, 1.3, 1.3, 0.04, B.material(Color(0.02, 0.015, 0.01, 0.88), 0.8, 0.08), Vector3.ZERO, Vector3.ZERO, 24)
		oil_nodes.append(slick)
	for i in oil_nodes.size():
		oil_nodes[i].visible = i < items.oils.size()
		if i < items.oils.size():
			oil_nodes[i].position = items.oils[i]["position"] + Vector3(0, 0.05, 0)
	while rocket_nodes.size() < items.rockets.size():
		var missile := Node3D.new()
		world.add_child(missile)
		B.sphere(missile, 0.4, B.material(Color(0.85, 0.08, 0.05), 0.5, 0.3, 0.8), Vector3.ZERO)
		B.sphere(missile, 0.55, B.material(Color(1.0, 0.6, 0.1, 0.4), 0.0, 1.0, 2.0), Vector3.ZERO)
		rocket_nodes.append(missile)
	for i in rocket_nodes.size():
		rocket_nodes[i].visible = i < items.rockets.size()
		if i < items.rockets.size():
			rocket_nodes[i].position = items.rockets[i]["position"]
