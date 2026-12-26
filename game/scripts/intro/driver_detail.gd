extends RefCounted
## Detalles de cada piloto sobre su modelo: ojos, cejas, boca, equipo de carreras.
## Las posiciones se dan en el espacio del modelo en reposo (mira hacia +Z).

const ArmPose := preload("res://scripts/intro/arm_pose.gd")

const LOOKS := {
	"Knight": {"iris": Color(0.34, 0.2, 0.1), "brow": Color(0.45, 0.3, 0.14), "tilt": 0.16, "gear": Color(0.5, 0.08, 0.06), "number": "1", "smile": 0.5},
	"Rogue": {"iris": Color(0.16, 0.4, 0.22), "brow": Color(0.36, 0.17, 0.09), "tilt": -0.08, "gear": Color(0.1, 0.32, 0.2), "number": "2", "smile": 1.0},
	"Rogue_Hooded": {"iris": Color(0.2, 0.36, 0.55), "brow": Color(0.2, 0.11, 0.07), "tilt": 0.3, "gear": Color(0.1, 0.2, 0.4), "number": "3", "smile": -0.25},
	"Barbarian": {"iris": Color(0.22, 0.14, 0.09), "brow": Color(0.42, 0.4, 0.37), "tilt": 0.22, "gear": Color(0.34, 0.2, 0.11), "number": "4", "smile": 0.7},
}

## Devuelve los ojos (para parpadear) y la pose de brazos.
static func apply(driver: Node3D, who: String, number_font: Font) -> Dictionary:
	var look: Dictionary = LOOKS[who]
	var sk: Skeleton3D = driver.find_child("Skeleton3D", true, false)
	var head_mesh: MeshInstance3D
	var body_mesh: MeshInstance3D
	for mesh: MeshInstance3D in driver.find_children("*", "MeshInstance3D", true, false):
		if "_Head" in str(mesh.name):
			head_mesh = mesh
		elif str(mesh.name).ends_with("_Body"):
			body_mesh = mesh
	var head := _attach(sk, "head")
	var chest := _attach(sk, "chest")
	var face := head_mesh.mesh.get_faces()
	var torso := body_mesh.mesh.get_faces()
	var white := _mat(Color(0.86, 0.87, 0.86), 0.3)
	var iris := _mat(look["iris"], 0.25)
	var black := _mat(Color(0.02, 0.02, 0.025), 0.2)
	var brow := _mat(look["brow"], 0.9)
	var lip := _mat(Color(0.5, 0.2, 0.18), 0.7)
	var gear := _mat(look["gear"], 0.55)
	var metal := _mat(Color(0.6, 0.63, 0.66), 0.3, 0.8)
	var glass := _mat(Color(0.1, 0.22, 0.3), 0.08, 0.6)

	# Ojos: blanco, iris, pupila y reflejo. El nodo se aplasta al parpadear.
	var eyes: Array[Node3D] = []
	for s in [-1.0, 1.0]:
		var z := _front(face, s * 0.2, 1.61, 0.44)
		var eye := _node(sk, head, "head", Vector3(s * 0.2, 1.61, z))
		_ball(eye, Vector3(0.09, 0.105, 0.028), white, Vector3(0, 0, 0.004))
		_ball(eye, Vector3(0.056, 0.066, 0.02), iris, Vector3(-s * 0.008, -0.006, 0.026))
		_ball(eye, Vector3(0.028, 0.034, 0.012), black, Vector3(-s * 0.008, -0.006, 0.042))
		_ball(eye, Vector3(0.012, 0.012, 0.006), _mat(Color.WHITE, 0.2, 0.0, 0.8), Vector3(0.012, 0.018, 0.053))
		# Párpado superior y pestañas.
		_bar(eye, 0.17, 0.014, black, Vector3(0, 0.1, 0.03), 0.0)
		if who == "Rogue":
			_bar(eye, 0.06, 0.012, black, Vector3(s * 0.095, 0.115, 0.02), s * 0.7)
		eyes.append(eye)
		var bz := _front(face, s * 0.2, 1.755, 0.44)
		var eyebrow := _node(sk, head, "head", Vector3(s * 0.2, 1.755, bz + 0.012))
		_bar(eyebrow, 0.17, 0.034 if who == "Barbarian" else 0.023, brow, Vector3.ZERO, s * float(look["tilt"]))

	# Boca: tres trazos; las comisuras suben o bajan según el carácter.
	var lift: float = look["smile"]
	for piece in [[0.0, 0.0, 0.0], [-0.075, 0.018, -0.45], [0.075, 0.018, 0.45]]:
		var x: float = piece[0]
		var mouth := _node(sk, head, "head", Vector3(x, 1.41 + piece[1] * lift, _front(face, x, 1.41, 0.44) + 0.014))
		_bar(mouth, 0.085, 0.016, lip, Vector3.ZERO, piece[2] * lift)

	# Gafas de carreras sobre la frente.
	if who == "Rogue" or who == "Barbarian":
		var y := 1.87
		for s in [-1.0, 1.0]:
			var lens := _node(sk, head, "head", Vector3(s * 0.16, y, _front(face, s * 0.16, y, 0.45) + (0.1 if who == "Barbarian" else 0.03)))
			_ball(lens, Vector3(0.13, 0.09, 0.04), metal, Vector3.ZERO)
			_ball(lens, Vector3(0.1, 0.065, 0.03), glass, Vector3(0, 0, 0.028))

	# Micrófono de radio.
	var mic := _node(sk, head, "head", Vector3(0.24, 1.36, _front(face, 0.24, 1.4, 0.38) + 0.05))
	_bar(mic, 0.22, 0.014, black, Vector3(0.09, 0.03, -0.03), 0.35)
	_ball(mic, Vector3(0.035, 0.028, 0.028), black, Vector3(-0.02, -0.005, 0))

	# Arneses cruzados, placa con dorsal y cuello del traje.
	for s in [-1.0, 1.0]:
		for k in 6:
			var t := k / 5.0
			var x: float = s * lerpf(0.2, 0.04, t)
			var y := lerpf(1.15, 0.72, t)
			var strap := _node(sk, chest, "chest", Vector3(x, y, _front(torso, x, y, 0.3) + 0.012))
			_box(strap, Vector3(0.062, 0.105, 0.022), black if k % 2 == 0 else gear, Vector3.ZERO, s * -0.36)
	var plate_z := _front(torso, 0.0, 0.94, 0.32) + 0.04
	var plate := _node(sk, chest, "chest", Vector3(0, 0.94, plate_z))
	_ball(plate, Vector3(0.105, 0.105, 0.022), white, Vector3.ZERO)
	var digit := Label3D.new()
	digit.text = look["number"]
	digit.font = number_font
	digit.font_size = 64
	digit.pixel_size = 0.0022
	digit.modulate = Color(0.05, 0.06, 0.08)
	digit.outline_size = 0
	digit.position = Vector3(0, 0, 0.028)
	plate.add_child(digit)
	var buckle := _node(sk, chest, "chest", Vector3(0, 0.73, _front(torso, 0.0, 0.73, 0.3) + 0.035))
	_box(buckle, Vector3(0.13, 0.08, 0.03), metal, Vector3.ZERO, 0.0)

	# Guantes con puño y botas.
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var hand := _attach(sk, "hand." + side)
		var palm := _node(sk, hand, "hand." + side, Vector3(s * 0.85, 1.107, 0.0))
		_ball(palm, Vector3(0.1, 0.09, 0.1), gear, Vector3.ZERO)
		_ball(palm, Vector3(0.04, 0.04, 0.05), gear, Vector3(-s * 0.02, -0.02, 0.085))
		var cuff := _node(sk, hand, "hand." + side, Vector3(s * 0.75, 1.107, 0.0))
		_box(cuff, Vector3(0.07, 0.185, 0.185), black, Vector3.ZERO, 0.0)
		var foot := _attach(sk, "foot." + side)
		var boot := _node(sk, foot, "foot." + side, Vector3(s * 0.171, 0.09, 0.05))
		_box(boot, Vector3(0.26, 0.17, 0.36), gear, Vector3.ZERO, 0.0)
		_box(boot, Vector3(0.28, 0.06, 0.38), black, Vector3(0, -0.085, 0), 0.0)

	var pose := ArmPose.new()
	sk.add_child(pose)
	return {"eyes": eyes, "pose": pose}

static func _attach(sk: Skeleton3D, bone: String) -> BoneAttachment3D:
	var node := BoneAttachment3D.new()
	node.bone_name = bone
	sk.add_child(node)
	return node

## Nodo colocado en un punto del modelo en reposo, que sigue a su hueso.
static func _node(sk: Skeleton3D, parent: Node3D, bone: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * Transform3D(Basis(), at)
	parent.add_child(node)
	return node

## Profundidad de la superficie delantera en (x, y).
static func _front(faces: PackedVector3Array, x: float, y: float, fallback: float) -> float:
	var best := -INF
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, y, 3), Vector3(0, 0, -1), faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			best = maxf(best, hit.z)
	return fallback if best == -INF else best

static func _mat(color: Color, roughness: float, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

static func _mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

static func _ball(parent: Node3D, radii: Vector3, material: Material, at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	_mesh(parent, mesh, material, at).scale = radii

static func _bar(parent: Node3D, length: float, radius: float, material: Material, at: Vector3, angle: float) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 3
	_mesh(parent, mesh, material, at).rotation.z = PI / 2 + angle

static func _box(parent: Node3D, dimensions: Vector3, material: Material, at: Vector3, angle: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	_mesh(parent, mesh, material, at).rotation.z = angle
