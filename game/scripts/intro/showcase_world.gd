extends Node3D
## Escenario 3D cinematográfico original: circuito neón y tres karts KRYTON.
## Las posiciones dependen solo de `t`, así que la escena es repetible.

const WIDTH := 9.0
const KART_COLORS := [Color(0.1, 0.85, 1.0), Color(0.65, 0.3, 1.0), Color(1.0, 0.55, 0.1)]

var t := 0.0
var karts: Array[Node3D] = []
var camera: Camera3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 2026
	_environment()
	_track()
	_scenery()
	for i in 3:
		var kart := _kart(KART_COLORS[i])
		add_child(kart)
		karts.append(kart)
	camera = Camera3D.new()
	camera.fov = 68.0
	add_child(camera)
	update_world(0.0)

static func point(u: float) -> Vector3:
	return Vector3(52.0 * cos(u) + 9.0 * cos(3.0 * u), 0.0, 34.0 * sin(u))

static func frame(u: float) -> Transform3D:
	var p := point(u)
	var forward := (point(u + 0.01) - p).normalized()
	return Transform3D(Basis.looking_at(forward, Vector3.UP), p)

func _material(color: Color, glow := 0.0, metal := 0.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.35
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node

func _box(parent: Node3D, size: Vector3, material: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, material, pos, rot)

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.75)
	env.ambient_light_energy = 0.7
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.05, 0.25)
	env.fog_density = 0.006
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0.0)
	sun.light_color = Color(0.8, 0.85, 1.0)
	add_child(sun)

func _ribbon(inner: float, outer: float, height: float, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 240
	for i in steps:
		var a := frame(TAU * i / steps)
		var b := frame(TAU * (i + 1) / steps)
		var v := [a * Vector3(inner, height, 0), a * Vector3(outer, height, 0), b * Vector3(outer, height, 0), b * Vector3(inner, height, 0)]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v[k])
	var mat := material.duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(self, st.commit(), mat, Vector3.ZERO)

func _track() -> void:
	var half := WIDTH * 0.5
	_ribbon(-half, half, 0.0, _material(Color(0.06, 0.07, 0.13), 0.0, 0.5))
	_ribbon(-half - 0.45, -half, 0.04, _material(KART_COLORS[0], 2.2))
	_ribbon(half, half + 0.45, 0.04, _material(KART_COLORS[1], 2.2))
	var dash := _material(Color(0.8, 0.9, 1.0), 0.8)
	for i in 110:
		var f := frame(TAU * i / 110)
		_box(self, Vector3(0.18, 0.02, 1.3), dash, f * Vector3(0, 0.04, 0)).basis = f.basis
	for i in 8:
		var f := frame(TAU * i / 8 + 0.25)
		var arch := Node3D.new()
		arch.transform = f
		add_child(arch)
		var mat := _material(KART_COLORS[i % 3], 2.5)
		for side in [-1.0, 1.0]:
			_box(arch, Vector3(0.4, 6.0, 0.4), mat, Vector3(side * (half + 1.0), 3.0, 0))
		_box(arch, Vector3(WIDTH + 2.4, 0.4, 0.4), mat, Vector3(0, 6.0, 0))

func _scenery() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(400, 400)
	_mesh(self, ground, _material(Color(0.015, 0.015, 0.04)), Vector3(0, -0.12, 0))
	var grid := _material(Color(0.16, 0.1, 0.55), 1.2)
	for i in range(-20, 21):
		_box(self, Vector3(400, 0.02, 0.08), grid, Vector3(0, -0.09, i * 9.0))
		_box(self, Vector3(0.08, 0.02, 400), grid, Vector3(i * 9.0, -0.09, 0))
	var dark := _material(Color(0.04, 0.04, 0.1), 0.0, 0.6)
	var lights: Array[StandardMaterial3D] = []
	for c in KART_COLORS:
		lights.append(_material(c, 1.6))
	for i in 150:
		var u := rng.randf() * TAU
		var side := 1.0 if rng.randf() > 0.3 else -1.0
		var p := frame(u) * Vector3(side * rng.randf_range(13.0, 46.0), 0, 0)
		var clear := true
		for s in 90:
			clear = clear and p.distance_to(point(TAU * s / 90)) > 12.0
		if not clear:
			continue
		var h := rng.randf_range(4.0, 26.0)
		var w := rng.randf_range(2.5, 6.0)
		_box(self, Vector3(w, h, w), dark, p + Vector3(0, h * 0.5, 0))
		for level in rng.randi_range(1, 4):
			_box(self, Vector3(w + 0.1, 0.18, w + 0.1), lights[i % 3], p + Vector3(0, h * (level + 0.4) / 5.0, 0))
	var star := _material(Color(0.8, 0.85, 1.0), 2.0)
	star.disable_fog = true
	for i in 260:
		var a := rng.randf() * TAU
		_box(self, Vector3.ONE * rng.randf_range(0.2, 0.55), star, Vector3(cos(a) * 170.0, rng.randf_range(12.0, 110.0), sin(a) * 170.0))

func _kart(color: Color) -> Node3D:
	var kart := Node3D.new()
	var paint := _material(color, 0.35, 0.7)
	var black := _material(Color(0.02, 0.02, 0.03))
	var light := _material(color, 3.0)
	_box(kart, Vector3(1.7, 0.35, 2.7), paint, Vector3(0, 0.55, 0))
	_box(kart, Vector3(1.0, 0.25, 0.9), paint, Vector3(0, 0.62, -1.6), Vector3(0.18, 0, 0))
	_box(kart, Vector3(2.3, 0.12, 0.5), light, Vector3(0, 1.45, 1.35))
	for x in [-0.8, 0.8]:
		_box(kart, Vector3(0.12, 0.8, 0.2), black, Vector3(x, 1.05, 1.3))
		_box(kart, Vector3(0.35, 0.3, 1.4), black, Vector3(x * 1.2, 0.55, 0.1))
		_box(kart, Vector3(0.25, 0.14, 0.08), light, Vector3(x * 0.6, 0.62, -2.06))
	for x in [-1.15, 1.15]:
		for z in [-1.05, 1.05]:
			var tire := CylinderMesh.new()
			tire.top_radius = 0.52 if z > 0 else 0.44
			tire.bottom_radius = tire.top_radius
			tire.height = 0.5
			_mesh(kart, tire, black, Vector3(x, tire.top_radius, z), Vector3(0, 0, PI / 2))
			var rim := TorusMesh.new()
			rim.inner_radius = 0.2
			rim.outer_radius = 0.3
			_mesh(kart, rim, light, Vector3(x * 1.23, tire.top_radius, z), Vector3(0, 0, PI / 2))
	var body := CapsuleMesh.new()
	body.radius = 0.38
	body.height = 1.1
	_mesh(kart, body, black, Vector3(0, 1.15, 0.35))
	var head := SphereMesh.new()
	head.radius = 0.43
	head.height = 0.86
	_mesh(kart, head, paint, Vector3(0, 1.95, 0.3))
	_box(kart, Vector3(0.6, 0.18, 0.12), light, Vector3(0, 1.98, -0.1))
	var fire := CPUParticles3D.new()
	fire.amount = 46
	fire.lifetime = 0.45
	fire.local_coords = false
	fire.direction = Vector3(0, 0.1, 1)
	fire.spread = 14.0
	fire.initial_velocity_min = 5.0
	fire.initial_velocity_max = 9.0
	fire.gravity = Vector3.ZERO
	fire.scale_amount_min = 0.4
	var spark := BoxMesh.new()
	spark.size = Vector3.ONE * 0.2
	spark.material = light
	fire.mesh = spark
	fire.position = Vector3(0, 0.55, 1.6)
	kart.add_child(fire)
	return kart

func update_world(time: float) -> void:
	t = time
	for i in karts.size():
		var u := t * 0.42 - i * 0.075 + 0.025 * sin(t * 1.3 + i * 2.1)
		var lane := (i - 1) * 2.3 + sin(t * 1.7 + i) * 0.7
		var f := frame(u)
		karts[i].transform = Transform3D(f.basis.rotated(Vector3.UP, sin(t * 2.2 + i) * 0.14), f * Vector3(lane, 0, 0))
	var lead := frame(t * 0.42 - 0.075)
	var eye: Vector3
	var target := lead.origin + Vector3(0, 1.2, 0)
	if t < 4.8:  # Vuelo sobre el circuito.
		eye = lead * Vector3(14.0 - t * 2.0, 17.0 - t * 2.4, 24.0 - t * 2.6)
	elif t < 7.8:  # Persecución lateral a ras de pista.
		eye = lead * Vector3(-6.5, 1.3, 4.0 - (t - 4.8) * 2.4)
	else:  # Plano frontal: los karts vienen hacia la cámara.
		eye = lead * Vector3(2.2 * sin((t - 7.8) * 0.6), 2.3, -9.0 - (t - 7.8) * 0.15)
		target += Vector3(0, 0.3, 0)
	camera.look_at_from_position(eye, target, Vector3.UP)
