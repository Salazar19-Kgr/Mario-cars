extends RefCounted
## Muestreo del circuito: posición, sentido y recuperación del punto más cercano.

const World := preload("res://scripts/intro/showcase_world.gd")
const SAMPLES := 480
const WALL := 5.2

var points: Array[Vector3] = []

func _init() -> void:
	for i in SAMPLES:
		points.append(World.point(TAU * i / SAMPLES))

func direction(i: int) -> Vector3:
	return (points[posmod(i + 1, SAMPLES)] - points[posmod(i, SAMPLES)]).normalized()

## Busca cerca del índice anterior, así no se puede saltar a otro tramo.
func nearest(position: Vector3, last: int) -> int:
	var best := last
	var best_distance := INF
	for offset in range(-12, 13):
		var i := posmod(last + offset, SAMPLES)
		var p := points[i]
		var distance := Vector2(position.x - p.x, position.z - p.z).length_squared()
		if distance < best_distance:
			best_distance = distance
			best = i
	return best
