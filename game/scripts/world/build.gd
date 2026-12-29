extends RefCounted
## Ayudas para crear materiales y mallas sencillas.

static func material(colour: Color, metal := 0.0, rough := 0.7, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.metallic = metal
	m.roughness = rough
	if colour.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = glow
	return m

static func mesh(parent: Node3D, shape: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scale_ := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = pos
	node.rotation = rot
	node.scale = scale_
	parent.add_child(node)
	return node

static func box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, mat, pos, rot)

static func cylinder(parent: Node3D, top: float, bottom: float, height: float, mat: Material, pos: Vector3, rot := Vector3.ZERO, sides := 16) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	return mesh(parent, shape, mat, pos, rot)

static func sphere(parent: Node3D, radius: float, mat: Material, pos: Vector3, scale_ := Vector3.ONE) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 16
	shape.rings = 8
	return mesh(parent, shape, mat, pos, Vector3.ZERO, scale_)

static func torus(parent: Node3D, inner: float, outer: float, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	return mesh(parent, shape, mat, pos, rot)

## Cristal alargado de dos puntas a lo largo de Y.
static func crystal(parent: Node3D, radius: float, length: float, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	cylinder(node, 0.0, radius, length * 0.65, mat, Vector3(0, length * 0.325, 0), Vector3.ZERO, 4)
	cylinder(node, radius, 0.0, length * 0.35, mat, Vector3(0, -length * 0.175, 0), Vector3.ZERO, 4)
	return node
