extends RefCounted
## Los diez pilotos y sus carros. Modelos VRoid (CC0; "aiko" es AvatarSample_A de VRoid).
## tint: [saturación que se quita, color] para ropa y pelo. gear: equipo de fantasía.
## car: carrocería, pintura, franja, alerón y adornos.

const LIST := [
	{"id": "ren", "name": "Ren", "line": "Espada azul y capa de viajero.",
		"cloth": [1.0, Color(0.2, 0.34, 0.66)], "gear": ["pauldrons", "sword", "cape", "belt"], "gem": Color(0.15, 0.4, 0.95),
		"car": {"body": "Rogue", "paint": Color(0.04, 0.09, 0.4), "stripe": Color(0.92, 0.93, 0.95), "mode": "twin", "spoiler": "wing", "extras": []}},
	{"id": "luna", "name": "Luna", "line": "Oídos de gato, magia del bosque.",
		"cloth": [1.0, Color(0.14, 0.5, 0.33)], "gear": ["staff", "brooch"], "gem": Color(0.1, 0.85, 0.4),
		"car": {"body": "Rogue", "paint": Color(0.02, 0.2, 0.12), "stripe": Color(0.72, 0.52, 0.16), "mode": "side", "spoiler": "low", "extras": []}},
	{"id": "vita", "name": "Vita", "line": "Alas de cristal helado.",
		"gear": ["wings"], "gem": Color(0.2, 0.85, 1.0),
		"car": {"body": "Rogue_Hooded", "paint": Color(0.88, 0.9, 0.93), "stripe": Color(0.04, 0.45, 0.55), "mode": "nose", "spoiler": "fins", "extras": ["glow"], "glow": Color(0.3, 0.95, 1.0)}},
	{"id": "shino", "name": "Shino", "line": "Hoja roja, golpe certero.",
		"cloth": [1.0, Color(0.6, 0.07, 0.08)], "gear": ["sword", "bracers", "pauldron"], "gem": Color(0.95, 0.12, 0.1),
		"car": {"body": "Knight", "paint": Color(0.5, 0.02, 0.03), "stripe": Color(0.03, 0.03, 0.04), "mode": "nose", "spoiler": "wing", "extras": []}},
	{"id": "kael", "name": "Kaela", "line": "Cuernos negros, alas carmesí.",
		"hair": [1.0, Color(0.95, 0.12, 0.06)], "cloth": [1.0, Color(0.2, 0.05, 0.06)], "gear": ["horns", "wings", "brooch"], "gem": Color(0.9, 0.05, 0.08),
		"car": {"body": "Rogue_Hooded", "paint": Color(0.025, 0.025, 0.03), "stripe": Color(0.45, 0.02, 0.03), "mode": "none", "spoiler": "shark", "extras": ["spikes", "glow"], "glow": Color(1.0, 0.1, 0.05)}},
	{"id": "shibu", "name": "Shibu", "line": "Arquera del valle.",
		"cloth": [1.0, Color(0.36, 0.45, 0.2)], "gear": ["bow", "bracers"], "gem": Color(0.3, 0.8, 0.3),
		"car": {"body": "Barbarian", "paint": Color(0.1, 0.14, 0.07), "stripe": Color(0.04, 0.05, 0.03), "mode": "none", "spoiler": "none", "extras": ["rollbar", "lamps", "pipes", "bumper"]}},
	{"id": "fumi", "name": "Fumi", "line": "El príncipe sin reino.",
		"cloth": [1.0, Color(0.36, 0.42, 0.52)], "hair": [1.0, Color(1.0, 0.86, 0.52)], "gear": ["crown", "pauldrons", "sword", "cape", "bracers", "belt"], "gem": Color(0.15, 0.4, 0.95),
		"car": {"body": "Rogue", "paint": Color(0.86, 0.87, 0.9), "stripe": Color(0.05, 0.12, 0.55), "mode": "twin", "spoiler": "wingfins", "extras": []}},
	{"id": "victoria", "name": "Victoria", "line": "Hechicera de plata.",
		"cloth": [1.0, Color(0.14, 0.24, 0.6)], "hair": [1.0, Color(0.9, 0.93, 1.0)], "gear": ["crown", "staff", "brooch"], "gem": Color(0.3, 0.8, 1.0),
		"car": {"body": "Knight", "paint": Color(0.02, 0.022, 0.035), "stripe": Color(0.92, 0.93, 0.95), "mode": "twin", "spoiler": "fins", "extras": ["glow"], "glow": Color(0.95, 0.97, 1.0)}},
	{"id": "vivi", "name": "Vivi", "line": "Bruja aprendiz, turbo maestro.",
		"cloth": [1.0, Color(0.1, 0.52, 0.52)], "gear": ["hat", "staff", "belt"], "gem": Color(0.35, 0.9, 1.0),
		"car": {"body": "Barbarian", "paint": Color(0.02, 0.2, 0.22), "stripe": Color(0.75, 0.5, 0.14), "mode": "twin", "spoiler": "low", "extras": ["hoop"]}},
	{"id": "aiko", "name": "Aiko", "line": "Aventurera de chaqueta roja.",
		"cloth": [0.85, Color(0.62, 0.08, 0.12)], "gear": ["pauldrons", "sword", "cape", "brooch"], "gem": Color(0.95, 0.1, 0.1),
		"car": {"body": "Knight", "paint": Color(0.55, 0.19, 0.01), "stripe": Color(0.04, 0.03, 0.02), "mode": "none", "spoiler": "wing", "extras": ["pipes", "bumper"]}},
]
