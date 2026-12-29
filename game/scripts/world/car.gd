extends RefCounted
## Carro de un piloto: el superdeportivo descapotado, su pintura, accesorios y efectos.

const B := preload("res://scripts/world/build.gd")
const PAINT := preload("res://scripts/world/paint.gdshader")
const MODEL := "res://assets/car/concept.glb"
## Piezas que se quitan para dejarlo descapotable y sin marcas.
const HIDDEN := ["BodyWindshield", "BodyWindshieldGasket", "BodyWindshieldWipers", "BodyWindshieldWipersBase",
	"BodyRoofPanel", "BodyRearwindow", "BodyWindowsRearSides", "BodyDoorRWindow", "BodyDoorLWindow",
	"BodyDoorRWindowGasket", "BodyDoorLWindowGasket", "BodyPillars", "InteriorPillar", "InteriorCage",
	"License Plate", "InteriorSteeringEmblem"]
const MODES := {"none": 0, "twin": 1, "side": 2, "nose": 3}
const WHEEL_NAMES := ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]
const RADIUS := 0.54
const LIFT := 0.16

static func create(spec: Dictionary) -> Node3D:
	var car: Dictionary = spec["car"]
	var extras: Array = car["extras"]
	var kart := Node3D.new()
	var model: Node3D = load(MODEL).instantiate()
	# El modelo mira a +Z y el juego avanza hacia -Z.
	model.rotation.y = PI
	model.position.y = LIFT
	kart.add_child(model)
	var colour: Color = car["paint"]
	var accent: Color = car["stripe"]
	for name_: String in HIDDEN:
		var piece: Node = model.find_child(name_, true, false)
		if piece is MeshInstance3D:
			(piece as MeshInstance3D).mesh = null
	var materials := _materials(colour, accent, car["mode"])
	var lower := colour.darkened(0.6) if car["mode"] != "nose" else accent
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for s in mesh.mesh.get_surface_count():
			var original := mesh.mesh.surface_get_material(s)
			var label: String = original.resource_name if original != null else ""
			if label.begins_with("Paint"):
				var paint := ShaderMaterial.new()
				paint.shader = PAINT
				var second := label.begins_with("Paint 2")
				paint.set_shader_parameter("base", lower if second else colour)
				paint.set_shader_parameter("stripe", accent)
				paint.set_shader_parameter("mode", 0 if second else MODES[car["mode"]])
				paint.set_shader_parameter("to_car", _relative(mesh, kart))
				mesh.set_surface_override_material(s, paint)
			elif materials.has(label):
				mesh.set_surface_override_material(s, materials[label])
	kart.set_meta("wheels", _wheels(kart, model))
	_rings(kart.get_meta("wheels"), accent)
	_extras(kart, car, extras)
	return kart

static func _materials(_colour: Color, accent: Color, mode: String) -> Dictionary:
	var glass := B.material(Color(0.25, 0.4, 0.55, 0.28), 0.7, 0.04)
	var tyre := B.material(Color(0.025, 0.025, 0.028), 0.0, 0.9)
	var rim := B.material(accent.darkened(0.1) if mode == "side" else Color(0.09, 0.09, 0.1), 0.9, 0.25)
	return {
		"Glass": glass, "Tireside": tyre, "Rim2": rim,
		"Headlight": B.material(Color(0.95, 0.97, 1.0), 0.0, 0.2, 2.0),
		"Brakelight": B.material(Color(0.8, 0.03, 0.02), 0.0, 0.3, 1.6),
		"Signallight": B.material(Color(0.95, 0.55, 0.05), 0.0, 0.3, 0.8),
		"License": tyre,
		"Dashboard": B.material(Color(0.04, 0.05, 0.07), 0.3, 0.3),
	}

## Transformación de una pieza respecto al carro, sin necesidad de estar en escena.
static func _relative(node: Node3D, root: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent()
	while parent != root:
		result = (parent as Node3D).transform * result
		parent = parent.get_parent()
	return result

## Aro de color en la cara exterior de cada llanta.
static func _rings(wheels: Array, colour: Color) -> void:
	var paint := B.material(colour, 0.7, 0.25, 0.35)
	for wheel: Array in wheels:
		var side := signf((wheel[0] as Node3D).position.x)
		B.torus(wheel[1], 0.31, 0.345, paint, Vector3(side * 0.15, 0, 0), Vector3(0, 0, PI / 2))

## Cada rueda pasa a un eje propio para girar y doblar.
static func _wheels(kart: Node3D, model: Node3D) -> Array:
	var wheels: Array = []
	for name_: String in WHEEL_NAMES:
		var wheel: Node3D = model.find_child(name_, true, false)
		var place := _relative(wheel, kart)
		var pivot := Node3D.new()
		pivot.position = place.origin
		kart.add_child(pivot)
		var spin := Node3D.new()
		pivot.add_child(spin)
		for node: Node in [wheel] + wheel.find_children("*", "", true, false):
			node.owner = null
		wheel.get_parent().remove_child(wheel)
		# El modelo trae las ruedas delanteras giradas: se enderezan sobre su eje.
		var axle := (place.basis * Vector3.RIGHT).normalized()
		var straight := Basis(Quaternion(axle, Vector3(signf(axle.x), 0, 0)))
		wheel.transform = Transform3D(straight * place.basis, Vector3.ZERO)
		spin.add_child(wheel)
		wheels.append([pivot, spin, RADIUS, place.origin.z < 0])
	return wheels

static func _extras(kart: Node3D, car: Dictionary, extras: Array) -> void:
	var black := B.material(Color(0.035, 0.035, 0.042), 0.4, 0.4)
	var chrome := B.material(Color(0.72, 0.75, 0.8), 0.95, 0.2)
	var solid := B.material(car["paint"], 0.55, 0.2)
	var accent := B.material(car["stripe"], 0.6, 0.3)
	var kind: String = car["spoiler"]
	if kind in ["wing", "wingfins"]:
		B.box(kart, Vector3(2.1, 0.05, 0.4), solid, Vector3(0, 1.56, 1.78), Vector3(-0.07, 0, 0))
		B.box(kart, Vector3(2.1, 0.02, 0.07), accent, Vector3(0, 1.6, 1.95), Vector3(-0.07, 0, 0))
		for x in [-1.0, 1.0]:
			B.box(kart, Vector3(0.04, 0.24, 0.48), black, Vector3(x * 1.06, 1.52, 1.78))
			B.box(kart, Vector3(0.06, 0.5, 0.18), black, Vector3(x * 0.55, 1.32, 1.72), Vector3(0.3, 0, 0))
	if kind == "low":
		B.box(kart, Vector3(1.85, 0.05, 0.36), solid, Vector3(0, 1.25, 1.82), Vector3(0.2, 0, 0))
	if kind in ["fins", "wingfins", "shark"]:
		var blade := PrismMesh.new()
		blade.size = Vector3(0.8, 0.55, 0.045)
		blade.left_to_right = 1.0
		for x in ([0.0] if kind == "shark" else [-0.78, 0.78]):
			var fin := B.mesh(kart, blade, solid if kind != "shark" else black, Vector3(x, 1.38, 1.4), Vector3(0, -PI / 2, 0))
			fin.scale = Vector3.ONE * (1.35 if kind == "shark" else 1.0)
	if "rollbar" in extras or "hoop" in extras:
		var arch := B.torus(kart, 0.66, 0.74, chrome, Vector3(0, 1.08, 0.3), Vector3(PI / 2, 0, 0))
		arch.scale = Vector3(1.0, 1.0, 1.15)
	var lamp := B.material(Color(0.95, 0.97, 1.0), 0.0, 0.2, 2.2)
	if "lamps" in extras:
		for i in 4:
			B.sphere(kart, 0.09, lamp, Vector3(-0.36 + i * 0.24, 1.93, 0.3))
	if "pipes" in extras:
		for x in [-1.0, 1.0]:
			for y in [0.24, 0.38]:
				B.cylinder(kart, 0.06, 0.06, 1.7, chrome, Vector3(x * 1.17, y, 0.05), Vector3(PI / 2, 0, 0))
	if "bumper" in extras:
		B.cylinder(kart, 0.055, 0.055, 1.6, chrome, Vector3(0, 0.34, -2.22), Vector3(0, 0, PI / 2))
		for x in [-0.6, 0.6]:
			B.cylinder(kart, 0.04, 0.04, 0.34, chrome, Vector3(x, 0.34, -2.08), Vector3(PI / 2, 0, 0))
	if "spikes" in extras:
		var red := B.material(Color(0.55, 0.02, 0.03), 0.7, 0.25, 0.3)
		for x in [-1.0, 1.0]:
			for i in 4:
				B.cylinder(kart, 0.0, 0.07, 0.36, red, Vector3(x * 0.86, 1.28 - i * 0.04, 0.8 + i * 0.27), Vector3(0.7, 0, -x * 0.3), 8)
	if "glow" in extras:
		var neon := B.material(car["glow"], 0.0, 0.5, 2.4)
		for x in [-1.0, 1.0]:
			B.box(kart, Vector3(0.05, 0.04, 1.75), neon, Vector3(x * 1.1, 0.09, -0.08))
	var flames := Node3D.new()
	var fire := B.material(Color(0.95, 0.5, 0.1), 0.0, 1.0, 2.5)
	for x in [-0.4, 0.4]:
		B.cylinder(flames, 0.0, 0.13, 0.9, fire, Vector3(x, 0.5, 2.4), Vector3(PI / 2, 0, 0))
	flames.visible = false
	kart.add_child(flames)
	kart.set_meta("flames", flames)
	var bubble := B.sphere(kart, 2.0, B.material(Color(0.4, 0.85, 1.0, 0.2), 0.0, 0.1, 0.6), Vector3(0, 0.8, 0), Vector3(0.9, 0.75, 1.25))
	bubble.visible = false
	kart.set_meta("shield", bubble)
