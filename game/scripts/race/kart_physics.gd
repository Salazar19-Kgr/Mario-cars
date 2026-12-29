extends RefCounted
## Conducción arcade: aceleración, freno, marcha atrás, derrape, salto, muros y vueltas.

const Track := preload("res://scripts/race/track.gd")
const GRAVITY := 22.0
const LAPS := 2
const RAMPS := [170, 520]

var track: Track
var position := Vector3.ZERO
var velocity := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var vertical := 0.0
var index := 0
var progress := 0
var charge := 0.0
var boost := 0.0
var drifting := false
var finish_time := -1.0
var item := ""
var item_age := 0.0
var shield := 0.0
var spin := 0.0
var slow := 0.0

var max_speed := 25.0
var acceleration := 12.0
var handling := 2.0
var weight := 1.0

func setup(circuit: Track, start_index: int, lane: float, stats: Array) -> void:
	track = circuit
	index = posmod(start_index, Track.SAMPLES)
	# La salida está detrás de la meta: el progreso empieza en negativo.
	progress = index - Track.SAMPLES if index > Track.SAMPLES / 2 else index
	var forward := track.direction(index)
	yaw = atan2(-forward.x, -forward.z)
	position = track.points[index] + forward.cross(Vector3.UP) * lane
	max_speed = stats[0]
	acceleration = stats[1]
	handling = stats[2]
	weight = stats[3]

func forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))

func lap() -> int:
	return clampi(int(floor(float(progress) / Track.SAMPLES)) + 1, 1, LAPS)

func finished() -> bool:
	return progress >= LAPS * Track.SAMPLES

func grounded() -> bool:
	return position.y <= 0.001

## Golpe de un cohete o de aceite; el escudo lo absorbe.
func hit() -> void:
	if shield > 0.0:
		shield = 0.0
		return
	spin = 1.1
	boost = 0.0
	speed *= 0.3

func shock() -> void:
	if shield <= 0.0:
		slow = 2.5

func step(delta: float, throttle: float, brake: float, steer: float, jump: bool, drift: bool) -> void:
	shield = maxf(shield - delta, 0.0)
	slow = maxf(slow - delta, 0.0)
	item_age += delta
	if spin > 0.0:  # Trompo: sin control.
		spin -= delta
		throttle = 0.0
		brake = 0.0
		steer = 0.0
		jump = false
		drift = false
	var on_ground := grounded()
	if on_ground:
		if throttle > 0.0:
			speed += acceleration * throttle * delta * (2.0 if speed < 0.0 else 1.0)
		if brake > 0.0:
			# Frena si avanza; si está parado, entra la marcha atrás.
			speed -= (30.0 if speed > 0.5 else acceleration * 0.8) * brake * delta
		if throttle <= 0.0 and brake <= 0.0:
			speed = move_toward(speed, 0.0, 7.0 * delta)
	drifting = drift and on_ground and speed > 10.0 and absf(steer) > 0.1
	var authority := clampf(absf(speed) / 8.0, 0.0, 1.0) * (1.0 if on_ground else 0.4)
	yaw += steer * handling * authority * signf(speed) * (1.4 if drifting else 1.0) * delta
	if drifting:
		charge += delta
	else:
		if charge > 0.7 and on_ground:
			boost = minf(charge * 0.6, 1.2)
		charge = 0.0
	boost = maxf(boost - delta, 0.0)
	var limit := max_speed * (1.3 if boost > 0.0 else 1.0) * (0.55 if slow > 0.0 else 1.0)
	if boost > 0.0:
		speed = minf(speed + 30.0 * delta, limit)
	speed = clampf(speed, -8.0, maxf(limit, speed - 20.0 * delta))
	if jump and on_ground:
		vertical = 7.0
	# Tracción: la velocidad sigue al morro con más o menos agarre.
	var grip := 2.5 if drifting else (9.0 if on_ground else 0.5)
	velocity = velocity.lerp(forward() * speed, 1.0 - exp(-grip * delta))
	position.x += velocity.x * delta
	position.z += velocity.z * delta
	vertical -= GRAVITY * delta
	position.y = maxf(position.y + vertical * delta, 0.0)
	if grounded():
		vertical = maxf(vertical, 0.0)
	_follow_track()

func _follow_track() -> void:
	var previous := index
	index = track.nearest(position, index)
	var moved := wrapi(index - previous, -Track.SAMPLES / 2, Track.SAMPLES / 2)
	progress += moved
	for ramp: int in RAMPS:
		if moved > 0 and grounded() and speed > 12.0 and wrapi(ramp - previous, 0, Track.SAMPLES) < moved:
			vertical = speed * 0.33
			position.y = 0.01
	# Muro: el kart no puede salir del circuito.
	var centre := track.points[index]
	var side := track.direction(index).cross(Vector3.UP)
	var offset := (position - centre).dot(side)
	if absf(offset) > Track.WALL:
		var push := side * (offset - signf(offset) * Track.WALL)
		position -= push
		velocity -= side * velocity.dot(side)
		speed *= 0.985
	elif absf(offset) > 4.5 and grounded() and speed > max_speed * 0.75:
		speed *= 0.994  # Los bordillos frenan un poco.

## Choque entre karts: el más pesado se desplaza menos.
func collide(other: RefCounted) -> void:
	var apart: Vector3 = other.position - position
	if absf(apart.y) > 1.2:
		return
	apart.y = 0.0
	var distance := apart.length()
	if distance >= 2.3 or distance < 0.001:
		return
	var push := apart / distance * (2.3 - distance)
	var share: float = other.weight / (weight + other.weight)
	position -= push * share
	other.position += push * (1.0 - share)
	var exchange: float = (other.speed - speed) * 0.15
	speed += exchange
	other.speed -= exchange

## Piloto automático para los rivales CPU: devuelve el giro.
func autopilot(lane: float) -> float:
	var ahead := posmod(index + 14, Track.SAMPLES)
	var goal := track.points[ahead] + track.direction(ahead).cross(Vector3.UP) * lane
	var to := goal - position
	return clampf(angle_difference(yaw, atan2(-to.x, -to.z)) * 2.5, -1.0, 1.0)
