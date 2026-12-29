extends RefCounted
## Cajas con poderes: recogida, uso y efectos entre corredores.

const Track := preload("res://scripts/race/track.gd")
const NAMES := {"turbo": "TURBO", "shield": "ESCUDO", "rocket": "COHETE", "oil": "ACEITE", "bolt": "RAYO"}
## Puntos del circuito con cajas y carriles de cada fila.
const ROWS := [80, 250, 420, 600, 780]
const LANES := [-2.8, 0.0, 2.8]
const RESPAWN := 4.0

var rng := RandomNumberGenerator.new()
var boxes: Array[Dictionary] = []
var oils: Array[Dictionary] = []
var rockets: Array[Dictionary] = []

func _init(track: Track) -> void:
	for row: int in ROWS:
		var side := track.direction(row).cross(Vector3.UP)
		for lane: float in LANES:
			boxes.append({"position": track.points[row] + side * lane, "wait": 0.0})

## El que va atrás recibe mejores poderes.
func roll(place: int, total: int) -> String:
	var back := float(place) / maxf(total - 1, 1)
	var weights := {"turbo": 2.0 + back * 2.0, "shield": 2.0, "rocket": 1.0 + back * 2.0, "oil": 2.6 - back * 1.6, "bolt": back * 1.2}
	var sum := 0.0
	for w: float in weights.values():
		sum += w
	var pick := rng.randf() * sum
	for name_: String in weights:
		pick -= weights[name_]
		if pick <= 0.0:
			return name_
	return "turbo"

## places: índices de los karts del primero al último.
func update(delta: float, karts: Array, places: Array) -> void:
	for box in boxes:
		box["wait"] = maxf(box["wait"] - delta, 0.0)
		if box["wait"] > 0.0:
			continue
		for i in karts.size():
			var kart = karts[i]
			if _near(kart.position, box["position"], 2.0):
				box["wait"] = RESPAWN
				if kart.item == "" and not kart.finished():
					kart.item = roll(places.find(i), karts.size())
					kart.item_age = 0.0
				break
	for i in range(oils.size() - 1, -1, -1):
		var oil := oils[i]
		oil["age"] += delta
		for kart in karts:
			if oil["age"] > 0.8 and _near(kart.position, oil["position"], 1.8) and kart.grounded():
				kart.hit()
				oils.remove_at(i)
				break
	for i in range(rockets.size() - 1, -1, -1):
		var rocket := rockets[i]
		var target = karts[rocket["target"]]
		rocket["age"] += delta
		var to: Vector3 = target.position + Vector3(0, 0.8, 0) - rocket["position"]
		rocket["position"] += to.normalized() * minf(62.0 * delta, to.length())
		if to.length() < 2.0 or rocket["age"] > 6.0:
			if to.length() < 2.0:
				target.hit()
			rockets.remove_at(i)

## Usa el poder del kart `who`; devuelve cuál fue.
func use(who: int, karts: Array, places: Array) -> String:
	var kart = karts[who]
	var item: String = kart.item
	kart.item = ""
	var ahead: int = places.find(who) - 1
	match item:
		"turbo":
			kart.boost = maxf(kart.boost, 1.8)
		"shield":
			kart.shield = 7.0
		"oil":
			oils.append({"position": kart.position - kart.forward() * 3.2, "age": 0.0})
		"rocket":
			if ahead >= 0:
				rockets.append({"position": kart.position + kart.forward() * 2.0 + Vector3(0, 1.0, 0), "target": places[ahead], "age": 0.0})
			else:
				kart.boost = maxf(kart.boost, 1.2)  # Ya va primero.
		"bolt":
			for k in range(0, places.find(who)):
				karts[places[k]].shock()
	return item

func _near(a: Vector3, b: Vector3, radius: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length_squared() < radius * radius and absf(a.y - b.y) < 2.0
