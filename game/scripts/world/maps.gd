extends RefCounted
## Las pistas: trazado cerrado en coordenadas polares y ambiente de cada una.

## radius: radio medio; waves: [frecuencia, amplitud, fase].
const LIST := [
	{"name": "Valle Verde", "detail": "Bosque, lago y aldea", "radius": 108.0, "waves": [[2, 17.0, 0.0], [3, 9.0, 1.3]], "stretch": 1.2,
		"sky": [Color(0.14, 0.34, 0.66), Color(0.66, 0.79, 0.9)], "sun": [Color(1.0, 0.94, 0.82), 1.35, -0.7],
		"ground": Color(0.2, 0.4, 0.12), "high": Color(0.13, 0.27, 0.11), "rock": Color(0.36, 0.3, 0.25), "snow": 46.0,
		"leaves": Color(0.17, 0.42, 0.1), "trees": ["oak", "oak", "pine", "birch"], "water": true, "houses": true},
	{"name": "Cañón Rojo", "detail": "Rocas, arena y atardecer", "radius": 104.0, "waves": [[2, 12.0, 1.6], [3, 13.0, 0.4]], "stretch": 1.25,
		"sky": [Color(0.1, 0.42, 0.62), Color(0.99, 0.8, 0.46)], "sun": [Color(1.0, 0.83, 0.52), 1.4, -0.42],
		"ground": Color(0.66, 0.45, 0.25), "high": Color(0.6, 0.29, 0.15), "rock": Color(0.5, 0.22, 0.12), "snow": 999.0,
		"leaves": Color(0.36, 0.42, 0.14), "trees": ["dry", "cactus", "dry", "cactus"], "water": false, "houses": false},
	{"name": "Cumbre Nevada", "detail": "Pinos, nieve y hielo", "radius": 112.0, "waves": [[3, 15.0, 0.7], [4, 6.0, 2.2]], "stretch": 1.15,
		"sky": [Color(0.2, 0.34, 0.6), Color(0.82, 0.88, 0.96)], "sun": [Color(0.92, 0.95, 1.0), 1.1, -0.55],
		"ground": Color(0.83, 0.87, 0.93), "high": Color(0.7, 0.76, 0.86), "rock": Color(0.34, 0.36, 0.42), "snow": 24.0,
		"leaves": Color(0.11, 0.27, 0.2), "trees": ["pine", "pine", "pine", "dry"], "water": true, "houses": true},
]

static var current := 0

static func data() -> Dictionary:
	return LIST[current]

static func point(u: float) -> Vector3:
	var map: Dictionary = LIST[current]
	var r: float = map["radius"]
	for wave: Array in map["waves"]:
		r += wave[1] * cos(wave[0] * u + wave[2])
	return Vector3(r * cos(u) * map["stretch"], 0.0, r * sin(u))

static func frame(u: float) -> Transform3D:
	var p := point(u)
	var forward := (point(u + 0.002) - p).normalized()
	return Transform3D(Basis.looking_at(forward, Vector3.UP), p)
