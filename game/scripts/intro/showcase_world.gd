extends Node3D
## Escenario 3D: el mapa actual y los carros con sus pilotos anime.
## Las posiciones dependen solo de `t`, así que la presentación es repetible.

const Maps := preload("res://scripts/world/maps.gd")
const Roster := preload("res://scripts/world/roster.gd")
const Car := preload("res://scripts/world/car.gd")
const Driver := preload("res://scripts/world/driver.gd")
const Scenery := preload("res://scripts/world/scenery.gd")

const BRAND_END := 3.6
const DRIVER_TIME := 2.2
const COUNT_AT := BRAND_END + DRIVER_TIME * 4
const GO_AT := COUNT_AT + 1.8
const START := 1.45
const LANES := [-2.2, 2.2, -2.2, 2.2]
const ROWS := [0.0, -0.011, -0.05, -0.061]
## Los cuatro que presenta la intro.
const STARS := [0, 2, 4, 8]

var t := 0.0
var camera: Camera3D
var sun: DirectionalLight3D
var scenery: Scenery
## Carros creados, por número de piloto.
var karts: Dictionary = {}
var poses: Dictionary = {}
var motion: Dictionary = {}
var clock := 0.0

func _ready() -> void:
	scenery = Scenery.new()
	add_child(scenery)
	sun = scenery.sun
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.far = 1500.0
	add_child(camera)

## Crea el carro y su piloto la primera vez que hacen falta.
func kart(id: int) -> Node3D:
	if not karts.has(id):
		var spec: Dictionary = Roster.LIST[id]
		var node := Car.create(spec)
		var driver := Driver.create(spec)
		node.add_child(driver[0])
		var dust := CPUParticles3D.new()
		dust.amount = 24
		dust.lifetime = 0.6
		dust.local_coords = false
		dust.direction = Vector3(0, 0.4, 1)
		dust.spread = 25.0
		dust.initial_velocity_min = 2.0
		dust.initial_velocity_max = 4.0
		dust.gravity = Vector3(0, 1.0, 0)
		dust.scale_amount_min = 0.5
		dust.scale_amount_max = 1.4
		var puff := SphereMesh.new()
		puff.radius = 0.18
		puff.height = 0.36
		puff.radial_segments = 8
		puff.rings = 4
		var smoke := StandardMaterial3D.new()
		smoke.albedo_color = Color(0.85, 0.83, 0.8, 0.28)
		smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material = smoke
		dust.mesh = puff
		dust.position = Vector3(0, 0.25, 2.1)
		dust.emitting = false
		node.add_child(dust)
		node.set_meta("dust", dust)
		add_child(node)
		karts[id] = node
		poses[id] = driver[1]
	return karts[id]

## Ruedas que giran y doblan, piloto que gira el volante y parpadea.
func _process(delta: float) -> void:
	clock += delta
	for id: int in karts:
		var node: Node3D = karts[id]
		var yaw := node.transform.basis.get_euler().y
		var forward := -node.transform.basis.z
		var last: Array = motion.get(id, [node.position, yaw, 0.0])
		var moved: float = (node.position - last[0]).dot(forward)
		if absf(moved) > 4.0:  # Cambio de escena: no es movimiento.
			moved = 0.0
		var turn := clampf(angle_difference(last[1], yaw) / maxf(delta, 0.001) * 0.9, -1.0, 1.0)
		var steer := lerpf(last[2], turn, 1.0 - exp(-8.0 * delta))
		motion[id] = [node.position, yaw, steer]
		for wheel: Array in node.get_meta("wheels"):
			(wheel[1] as Node3D).rotate_x(-moved / wheel[2])
			if wheel[3]:
				(wheel[0] as Node3D).rotation.y = steer * 0.35
		var pose: Driver = poses[id]
		pose.steer = steer
		pose.blink(fmod(clock + id * 1.3, 3.4) < 0.13)

func celebrate(id: int, on: bool) -> void:
	(poses[id] as Driver).cheer = 1.0 if on else 0.0

func _place(id: int, u: float, lane: float, height: float, turn: float) -> void:
	var f := Maps.frame(u)
	kart(id).transform = Transform3D(f.basis.rotated(Vector3.UP, turn), f * Vector3(lane, height, 0))

func _show_only(ids: Array) -> void:
	for id: int in karts:
		(karts[id] as Node3D).visible = id in ids

func update_world(time: float) -> void:
	t = time
	var focus := clampi(int((t - BRAND_END) / DRIVER_TIME), 0, 3)
	var local := t - BRAND_END - focus * DRIVER_TIME
	var run := maxf(t - GO_AT, 0.0)
	var travel := 0.16 * (run - 0.8 * (1.0 - exp(-run / 0.8)))  # Arranque progresivo.
	for i in 4:
		var id: int = STARS[i]
		var u: float = START + ROWS[i] + travel
		var lane: float = LANES[i]
		var height := 0.0
		var turn := 0.0
		var cheering := false
		if t < COUNT_AT:
			if i == focus and local > 0.0:
				# Derrapa hasta su sitio y saluda.
				var arrive := 1.0 - clampf(local / 0.55, 0.0, 1.0)
				u -= 0.06 * arrive * arrive
				turn = arrive * 1.1
				cheering = local > 0.9
		elif t < GO_AT:
			height = absf(sin(t * 38.0 + i)) * 0.03  # Motores temblando.
		else:
			lane = LANES[i] + sin(run * 1.7 + i * 2.0) * 0.6 * minf(run, 1.0)
			u += 0.008 * sin(run * 1.2 + i * 1.9) * minf(run, 1.0)
			turn = sin(run * 2.2 + i) * 0.1 * minf(run, 1.0)
		_place(id, u, lane, height, turn)
		celebrate(id, cheering)
	_show_only(STARS)
	var target: Vector3
	var eye: Vector3
	if t < COUNT_AT:  # Plano cercano del piloto presentado.
		var k := kart(STARS[focus])
		target = k.transform * Vector3(0, 1.15, 0)
		var angle := -0.75 + clampf(local / DRIVER_TIME, 0.0, 1.0)
		if LANES[focus] > 0.0:
			angle = -angle
		eye = k.transform * Vector3(sin(angle) * 4.8, 2.1, -cos(angle) * 4.8)
		camera.fov = 55.0
	elif t < GO_AT:  # Parrilla de salida.
		target = Maps.frame(START - 0.025).origin + Vector3(0, 1.0, 0)
		eye = Maps.frame(START + 0.05) * Vector3(0, 3.2 - (t - COUNT_AT) * 0.5, 0)
		camera.fov = 62.0
	else:  # Carrera: la cámara va delante mirando a los pilotos.
		var lead := Maps.frame(START - 0.025 + travel)
		target = lead.origin + Vector3(0, 1.4, 0)
		eye = lead * Vector3(3.0 * sin(run * 0.7), 2.6 + run * 0.08, -10.5)
		camera.fov = 68.0
	camera.look_at_from_position(eye, target, Vector3.UP)
	# Ningún otro kart debe tapar al piloto presentado.
	if t >= BRAND_END and t < COUNT_AT:
		for i in 4:
			kart(STARS[i]).visible = i == focus or kart(STARS[i]).position.distance_to(eye) > 5.0

## Escaparate del menú: un piloto y la cámara girando despacio.
func showcase(time: float, id: int, centred := false, portrait := false) -> void:
	_place(id, START, 0.0, 0.0, 0.0)
	celebrate(id, false)
	_show_only([id])
	var k := kart(id)
	var angle := 0.65 + sin(time * 0.35) * 0.45
	var far := 8.2 if centred else 6.4
	var eye := k.transform * Vector3(sin(angle) * far, 2.5 if centred else 2.3, -cos(angle) * far)
	var side := (k.position - eye).cross(Vector3.UP).normalized()
	camera.fov = 55.0
	var aim := k.transform * Vector3(0, 1.0, 0) - side * 2.0
	if centred:
		# Carro en el centro, por encima de las tarjetas.
		aim = k.transform * Vector3(0, 0.45, 0)
	if portrait:
		# Primer plano del piloto, a la derecha de la lista.
		var around := -0.55 + sin(time * 0.6) * 0.2
		eye = k.transform * Vector3(sin(around) * 4.6, 2.2, -cos(around) * 4.6)
		side = (k.position - eye).cross(Vector3.UP).normalized()
		aim = k.transform * Vector3(0, 0.95, 0) - side * 1.3
	camera.look_at_from_position(eye, aim, Vector3.UP)
