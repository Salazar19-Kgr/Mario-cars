extends Node3D
## Escenario 3D original: valle entre montañas y cuatro pilotos propios.
## Personajes KayKit y árboles Kenney, ambos CC0.
## Las posiciones dependen solo de `t`, así que la escena es repetible.

const WIDTH := 9.0
const KART_COLORS := [Color(0.55, 0.13, 0.11), Color(0.16, 0.34, 0.24), Color(0.17, 0.27, 0.42), Color(0.42, 0.29, 0.2)]
const DRIVERS := ["Knight", "Rogue", "Rogue_Hooded", "Barbarian"]
const BRAND_END := 3.6
const DRIVER_TIME := 2.2
const COUNT_AT := BRAND_END + DRIVER_TIME * 4
const GO_AT := COUNT_AT + 1.8

var t := 0.0
var karts: Array[Node3D] = []
var camera: Camera3D
var rng := RandomNumberGenerator.new()
var drivers: Array[Node3D] = []
var sun: DirectionalLight3D
var motion: Dictionary = {}
var details: Array[Dictionary] = []
var clock := 0.0
const DriverDetail := preload("res://scripts/intro/driver_detail.gd")
## radio delantero, radio trasero, anchura
const CarBody := preload("res://scripts/intro/car_body.gd")
const WHEELS := {"Knight": [0.43, 0.49, 0.42], "Rogue": [0.44, 0.48, 0.38], "Rogue_Hooded": [0.4, 0.47, 0.44], "Barbarian": [0.46, 0.54, 0.5]}
var calm_materials: Dictionary = {}

func _ready() -> void:
	rng.seed = 2026
	_environment()
	_track()
	_scenery()
	for i in 4:
		var kart := _kart(KART_COLORS[i], DRIVERS[i])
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
	m.metallic = metal * 0.5
	m.roughness = 0.62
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
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.32, 0.46)
	sky_mat.sky_horizon_color = Color(0.55, 0.62, 0.66)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.66)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.83, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.78
	env.adjustment_contrast = 1.08
	env.adjustment_brightness = 0.97
	env.fog_enabled = true
	env.fog_light_color = Color(0.52, 0.59, 0.64)
	env.fog_density = 0.0015
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, 0.7, 0.0)
	sun.light_color = Color(0.96, 0.94, 0.9)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.2
	# Sin estos márgenes la sombra deja rayas sobre la pista.
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.5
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
	var asphalt := _material(Color(0.24, 0.25, 0.28), 0.0, 0.0)
	asphalt.roughness = 0.95
	_ribbon(-half, half, 0.0, asphalt)
	var white := _material(Color(0.68, 0.69, 0.68))
	var red := Color(0.52, 0.14, 0.11)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 220:
		var a := frame(TAU * i / 220)
		var b := frame(TAU * (i + 1) / 220)
		for side in [-1.0, 1.0]:
			var inner: float = side * half
			var outer: float = side * (half + 0.7)
			var v := [a * Vector3(inner, 0.09, 0), a * Vector3(outer, 0.09, 0), b * Vector3(outer, 0.09, 0), b * Vector3(inner, 0.09, 0)]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_color(red if i % 2 == 0 else white.albedo_color)
				st.set_normal(Vector3.UP)
				st.add_vertex(v[k])
		if i % 3 == 0:
			_box(self, Vector3(0.2, 0.02, 1.6), white, a * Vector3(0, 0.03, 0)).basis = a.basis
	var curb := StandardMaterial3D.new()
	curb.vertex_color_use_as_albedo = true
	curb.vertex_color_is_srgb = true
	curb.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(self, st.commit(), curb, Vector3.ZERO)
	for i in 4:
		var f := frame(TAU * i / 4 + 0.25)
		var arch := Node3D.new()
		arch.transform = f
		add_child(arch)
		for side in [-1.0, 1.0]:
			var post := CylinderMesh.new()
			post.top_radius = 0.35
			post.bottom_radius = 0.45
			post.height = 6.0
			_mesh(arch, post, white, Vector3(side * (half + 1.3), 3.0, 0))
		_box(arch, Vector3(WIDTH + 3.4, 1.4, 0.3), _material(KART_COLORS[i % 4]), Vector3(0, 6.2, 0))
		for face in [-1.0, 1.0]:
			var sign_text := Label3D.new()
			sign_text.text = "CUMBRE"
			sign_text.font_size = 160
			sign_text.pixel_size = 0.006
			sign_text.position = Vector3(0, 6.2, face * 0.17)
			sign_text.rotation.y = 0.0 if face > 0 else PI
			arch.add_child(sign_text)

## Altura del terreno: llano junto a la pista y cordillera alrededor.
func _height(x: float, z: float, noise: FastNoiseLite) -> float:
	var ring := clampf((Vector2(x / 1.4, z).length() - 58.0) / 55.0, 0.0, 1.0)
	var n := 0.5 + noise.get_noise_2d(x, z)
	return ring * ring * maxf(n, 0.08) * 62.0 - 0.15

func _mountains() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.022
	noise.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 5.0
	for ix in range(-44, 44):
		for iz in range(-44, 44):
			var quad: Array[Vector3] = []
			for o in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x: float = (ix + o.x) * cell
				var z: float = (iz + o.y) * cell
				quad.append(Vector3(x, _height(x, z, noise), z))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a := quad[tri[0]]
				var b := quad[tri[1]]
				var c := quad[tri[2]]
				var high := (a.y + b.y + c.y) / 3.0
				var color := Color(0.3, 0.43, 0.24)
				if high > 27.0:
					color = Color(0.74, 0.77, 0.8)
				elif high > 13.0:
					color = Color(0.42, 0.33, 0.26)
				elif high > 4.0:
					color = Color(0.19, 0.33, 0.2)
				st.set_normal((c - a).cross(b - a).normalized())
				for v in [a, b, c]:
					st.set_color(color)
					st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	_mesh(self, st.commit(), mat, Vector3.ZERO)

func _scenery() -> void:
	_mountains()
	var forest: PackedScene = load("res://assets/kenney/decoration-forest.glb")
	var placed: Array[Vector3] = []
	for i in 400:
		var p := Vector3(rng.randf_range(-78, 78), -0.1, rng.randf_range(-55, 55))
		var clear := true
		for s in 120:
			clear = clear and p.distance_to(point(TAU * s / 120)) > 11.5
		for other in placed:
			clear = clear and p.distance_to(other) > 9.0
		if not clear:
			continue
		placed.append(p)
		var prop: Node3D = forest.instantiate()
		prop.position = p
		prop.scale = Vector3.ONE * rng.randf_range(0.7, 0.95)
		prop.rotation.y = rng.randi_range(0, 3) * PI / 2
		add_child(prop)
		_calm(prop)
	var cloud := _material(Color(0.72, 0.76, 0.8))
	cloud.disable_fog = true
	var puff := SphereMesh.new()
	for i in 16:
		var a := TAU * i / 16.0
		var centre := Vector3(cos(a) * 190.0, rng.randf_range(48, 80), sin(a) * 190.0)
		for j in 5:
			var part := _mesh(self, puff, cloud, centre + Vector3((j - 2) * 7.0, rng.randf_range(-2, 2), rng.randf_range(-3, 3)))
			part.scale = Vector3.ONE * (14.0 - absf(j - 2) * 3.0)

## Apaga el turquesa de los árboles: verdes más naturales y mates.
func _calm(node: Node) -> void:
	if node is MeshInstance3D:
		for s in node.mesh.get_surface_count():
			var original: Material = node.mesh.surface_get_material(s)
			if original is StandardMaterial3D:
				if not calm_materials.has(original):
					var m := original.duplicate() as StandardMaterial3D
					m.albedo_color = original.albedo_color * Color(0.8, 0.72, 0.55)
					m.roughness = 1.0
					m.metallic = 0.0
					calm_materials[original] = m
				node.set_surface_override_material(s, calm_materials[original])
	for child in node.get_children():
		_calm(child)

func _capsule(parent: Node3D, radius: float, length: float, material: Material, pos: Vector3, rot: Vector3) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	_mesh(parent, mesh, material, pos, rot)

func _kart(color: Color, driver_name: String) -> Node3D:
	var kart := Node3D.new()
	var black := _material(Color(0.05, 0.05, 0.06))
	var chrome := _material(Color(0.62, 0.65, 0.7), 0.0, 0.9)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.metallic = 0.3
	paint.roughness = 0.28
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var solid := paint.duplicate() as StandardMaterial3D
	solid.vertex_color_use_as_albedo = false
	solid.albedo_color = color
	var design: Dictionary = CarBody.DESIGNS[driver_name]
	_mesh(kart, CarBody.build(driver_name, color), paint, Vector3.ZERO)
	var across := Vector3(0, 0, PI / 2)
	var along := Vector3(PI / 2, 0, 0)
	# Ruedas deportivas con sus guardabarros.
	var size: Array = WHEELS[driver_name]
	var wheels: Array = []
	for x in [-1.08, 1.08]:
		for z in [-1.25, 1.15]:
			var radius: float = size[0] if z < 0 else size[1]
			wheels.append(_wheel(kart, Vector3(x, 0, z), radius, size[2], black, chrome))
			var arch := CarBody.fender(radius, -0.36, 0.25)
			_mesh(kart, arch, solid, Vector3(x * 0.97, radius, z)).scale.x = signf(x)
	kart.set_meta("wheels", wheels)
	var nose: Array = design["sections"][0]
	var second: Array = design["sections"][1]
	var tail: Array = design["sections"][-1]
	# Alerón delantero, difusor y faldones.
	_box(kart, Vector3(second[1] * 2.15, 0.06, 0.45), black, Vector3(0, 0.2, nose[0] + 0.12))
	_box(kart, Vector3(tail[1] * 1.7, 0.14, 0.3), black, Vector3(0, 0.3, tail[0]))
	for x in [-1.0, 1.0]:
		_box(kart, Vector3(0.14, 0.1, 1.5), black, Vector3(x * 0.92, 0.22, -0.05))
		# Toma de aire lateral y espejo.
		_box(kart, Vector3(0.1, 0.3, 0.6), black, Vector3(x * 0.95, 0.52, 0.45), Vector3(0, x * 0.12, 0))
		_box(kart, Vector3(0.3, 0.14, 0.12), solid, Vector3(x * 0.86, 1.02, -0.4))
	# Faros rasgados y pilotos traseros.
	var lamp := _material(Color(0.78, 0.82, 0.86), 0.35)
	var rear := _material(Color(0.55, 0.05, 0.04), 0.7)
	for x in [-1.0, 1.0]:
		_box(kart, Vector3(0.34, 0.05, 0.1), lamp, Vector3(x * second[5] * 0.82, second[4] - 0.02, second[0] - 0.02), Vector3(0.25, x * -0.35, x * 0.1))
		_box(kart, Vector3(0.45, 0.07, 0.05), rear, Vector3(x * tail[1] * 0.55, tail[3] - 0.02, tail[0] + 0.03))
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.11
		pipe.bottom_radius = 0.11
		pipe.height = 0.3
		_mesh(kart, pipe, chrome, Vector3(x * 0.25, 0.48, tail[0] + 0.08), along)
	# Parabrisas, volante, asiento y arco de seguridad.
	var glass := _material(Color(0.12, 0.2, 0.28, 0.55), 0.0, 0.6)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(kart, Vector3(0.95, 0.26, 0.04), glass, Vector3(0, 1.02, -0.47), Vector3(0.6, 0, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.22
	var steering := Node3D.new()
	steering.position = Vector3(0, 1.14, -0.05)
	steering.rotation = Vector3(0.95, 0, 0)
	kart.add_child(steering)
	_mesh(steering, ring, black, Vector3.ZERO)
	_box(steering, Vector3(0.32, 0.03, 0.05), chrome, Vector3.ZERO)
	kart.set_meta("steering", steering)
	# Columna de dirección.
	_box(kart, Vector3(0.07, 0.07, 0.55), black, Vector3(0, 0.96, -0.25), Vector3(0.72, 0, 0))
	_box(kart, Vector3(0.75, 0.8, 0.14), black, Vector3(0, 0.9, 0.62), Vector3(-0.12, 0, 0))
	# Alerón trasero.
	var wing: float = design["wing"]
	_box(kart, Vector3(2.05, 0.07, 0.42), solid, Vector3(0, wing, 1.72), Vector3(-0.08, 0, 0))
	for x in [-1.0, 1.0]:
		_box(kart, Vector3(0.06, 0.28, 0.5), black, Vector3(x * 1.04, wing - 0.04, 1.72))
		_box(kart, Vector3(0.08, wing - 0.75, 0.16), black, Vector3(x * 0.55, (wing + 0.75) * 0.5, 1.65))
	var flames := Node3D.new()
	var fire := _material(Color(0.8, 0.38, 0.12), 1.2)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.13
	cone.height = 0.8
	for x in [-0.25, 0.25]:
		_mesh(flames, cone, fire, Vector3(x, 0.48, tail[0] + 0.6), along)
	flames.visible = false
	kart.add_child(flames)
	kart.set_meta("flames", flames)
	var driver: Node3D = load("res://assets/kaykit/%s.glb" % driver_name).instantiate()
	driver.position = Vector3(0, 0.22, -0.05)
	driver.rotation.y = PI
	driver.scale = Vector3.ONE * 1.1
	kart.add_child(driver)
	# Los pilotos corren sin armas ni escudos.
	for mesh in driver.find_children("*", "MeshInstance3D", true, false):
		for word in ["Sword", "Shield", "Crossbow", "Wand", "Staff", "Spellbook", "Knife", "Throwable", "Mug", "Axe"]:
			if word in str(mesh.name):
				(mesh as MeshInstance3D).visible = false
	var anim: AnimationPlayer = driver.find_child("AnimationPlayer", true, false)
	anim.play("Sit_Chair_Idle")
	drivers.append(driver)
	details.append(DriverDetail.apply(driver, driver_name, preload("res://fonts/ChakraPetch-Bold.ttf")))
	var dust := CPUParticles3D.new()
	dust.amount = 30
	dust.lifetime = 0.55
	dust.local_coords = false
	dust.direction = Vector3(0, 0.4, 1)
	dust.spread = 25.0
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 4.0
	dust.gravity = Vector3(0, 1.0, 0)
	dust.scale_amount_min = 0.2
	dust.scale_amount_max = 0.55
	var puff := SphereMesh.new()
	puff.radius = 0.2
	puff.height = 0.4
	puff.radial_segments = 8
	puff.rings = 4
	puff.material = _material(Color(0.93, 0.9, 0.85), 0.2)
	dust.mesh = puff
	dust.position = Vector3(0, 0.3, 2.1)
	kart.add_child(dust)
	return kart

func _wheel(kart: Node3D, at: Vector3, radius: float, width: float, black: Material, chrome: Material) -> Array:
	var pivot := Node3D.new()
	pivot.position = at + Vector3(0, radius, 0)
	kart.add_child(pivot)
	var spin := Node3D.new()
	pivot.add_child(spin)
	var across := Vector3(0, 0, PI / 2)
	var tyre := _material(Color(0.04, 0.04, 0.045), 0.0, 0.0)
	tyre.roughness = 0.9
	for part in [[radius, width, tyre], [radius * 0.68, width + 0.02, chrome], [radius * 0.56, width + 0.04, black]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = part[0]
		mesh.bottom_radius = part[0]
		mesh.height = part[1]
		mesh.radial_segments = 24
		_mesh(spin, mesh, part[2], Vector3.ZERO, across)
	for k in 5:
		var spoke := Node3D.new()
		spoke.rotation.x = TAU * k / 5
		spin.add_child(spoke)
		_box(spoke, Vector3(width + 0.07, radius * 0.6, 0.07), chrome, Vector3(0, radius * 0.3, 0))
	return [pivot, spin, radius, at.z < 0]

## Ruedas que giran y doblan, y piloto que se inclina, según cómo se mueve el kart.
func _process(delta: float) -> void:
	clock += delta
	for i in karts.size():
		var kart := karts[i]
		var yaw := kart.transform.basis.get_euler().y
		var forward := -kart.transform.basis.z
		var last: Array = motion.get(i, [kart.position, yaw, 0.0])
		var moved: float = (kart.position - last[0]).dot(forward)
		if absf(moved) > 4.0:  # Cambio de escena: no es movimiento.
			moved = 0.0
		var turn := clampf(angle_difference(last[1], yaw) / maxf(delta, 0.001) * 0.45, -1.0, 1.0)
		var steer := lerpf(last[2], turn, 1.0 - exp(-8.0 * delta))
		motion[i] = [kart.position, yaw, steer]
		for wheel: Array in kart.get_meta("wheels"):
			(wheel[1] as Node3D).rotate_x(-moved / wheel[2])
			if wheel[3]:
				(wheel[0] as Node3D).rotation.y = steer * 0.35
		drivers[i].rotation.z = steer * 0.07
		(kart.get_meta("steering") as Node3D).rotation = Vector3(0.95, 0, 0)
		(kart.get_meta("steering") as Node3D).rotate_object_local(Vector3.UP, steer * 0.9)
		var pose: SkeletonModifier3D = details[i]["pose"]
		var anim: AnimationPlayer = drivers[i].find_child("AnimationPlayer", true, false)
		# Las manos solo van al volante cuando está sentado.
		pose.active = anim.current_animation == "Sit_Chair_Idle"
		pose.steer = steer
		# Parpadeo, cada uno a su ritmo.
		var blink := fmod(clock + i * 1.3, 3.4) < 0.13
		for eye: Node3D in details[i]["eyes"]:
			eye.scale.y = 0.12 if blink else 1.0

func _play(i: int, animation: String) -> void:
	var anim: AnimationPlayer = drivers[i].find_child("AnimationPlayer", true, false)
	if anim.current_animation != animation:
		anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
		anim.play(animation, 0.15)

func _place(i: int, u: float, lane: float, height: float, turn: float) -> void:
	var f := frame(u)
	karts[i].transform = Transform3D(f.basis.rotated(Vector3.UP, turn), f * Vector3(lane, height, 0))

const START := 1.45
const LANES := [-2.2, 2.2, -2.2, 2.2]
const ROWS := [0.0, -0.03, -0.14, -0.17]
const CHEERS := ["Cheer", "Jump_Full_Short", "Throw", "Cheer"]

func update_world(time: float) -> void:
	t = time
	var focus := clampi(int((t - BRAND_END) / DRIVER_TIME), 0, 3)
	var local := t - BRAND_END - focus * DRIVER_TIME
	var run := maxf(t - GO_AT, 0.0)
	var travel := 0.42 * (run - 0.8 * (1.0 - exp(-run / 0.8)))  # Arranque progresivo.
	for i in 4:
		var u: float = START + ROWS[i] + travel
		var lane: float = LANES[i]
		var height := 0.0
		var turn := 0.0
		var animation := "Sit_Chair_Idle"
		var hop := 0.0
		if t < COUNT_AT:
			if i == focus and local > 0.0:
				# Derrapa hasta su sitio, salta y saluda.
				var arrive := 1.0 - clampf(local / 0.55, 0.0, 1.0)
				u -= 0.16 * arrive * arrive
				turn = arrive * 1.1
				height = 0.5 * maxf(sin((local - 0.55) * 7.0), 0.0) if local < 1.0 else 0.0
				if local > 0.9:
					animation = CHEERS[i]
					hop = 0.45
		elif t < GO_AT:
			height = absf(sin(t * 38.0 + i)) * 0.04  # Motores temblando.
		else:
			lane = LANES[i] + sin(run * 1.7 + i * 2.0) * 0.6 * minf(run, 1.0)
			u += 0.022 * sin(run * 1.2 + i * 1.9) * minf(run, 1.0)
			turn = sin(run * 2.2 + i) * 0.16 * minf(run, 1.0)
			height = maxf(sin(run * 2.6 + i * 1.6) - 0.75, 0.0) * 3.0 * minf(run, 1.0)
		_place(i, u, lane, height, turn)
		_play(i, animation)
		drivers[i].position.y = 0.22 + hop
		karts[i].visible = true
	var target: Vector3
	var eye: Vector3
	if t < COUNT_AT:  # Plano cercano del piloto presentado.
		var k := karts[focus]
		target = k.transform * Vector3(0, 1.25, 0)
		var angle := -0.75 + clampf(local / DRIVER_TIME, 0.0, 1.0)
		if LANES[focus] > 0.0:
			angle = -angle
		eye = k.transform * Vector3(sin(angle) * 5.6, 2.2, -cos(angle) * 5.6)
		camera.fov = 58.0
	elif t < GO_AT:  # Parrilla de salida.
		target = frame(START - 0.07).origin + Vector3(0, 1.0, 0)
		eye = frame(START + 0.14) * Vector3(0, 3.4 - (t - COUNT_AT) * 0.5, 0)
		camera.fov = 62.0
	else:  # Carrera: la cámara va delante mirando a los pilotos.
		var lead := frame(START - 0.07 + travel)
		target = lead.origin + Vector3(0, 1.4, 0)
		eye = lead * Vector3(3.0 * sin(run * 0.7), 2.6 + run * 0.08, -10.5)
		camera.fov = 68.0
	camera.look_at_from_position(eye, target, Vector3.UP)
	# Ningún otro kart debe tapar al piloto presentado.
	if t >= BRAND_END and t < COUNT_AT:
		for i in 4:
			karts[i].visible = i == focus or karts[i].position.distance_to(eye) > 5.0

## Escaparate del menú: un solo piloto saludando y la cámara girando despacio.
func showcase(time: float, index: int, centred := false, portrait := false) -> void:
	for i in 4:
		karts[i].visible = i == index
		_place(i, START, 0.0, 0.0, 0.0)
		_play(i, "Sit_Chair_Idle")
		drivers[i].position.y = 0.22
	var k := karts[index]
	var angle := 0.65 + sin(time * 0.35) * 0.45
	var far := 8.2 if centred else 6.4
	var eye := k.transform * Vector3(sin(angle) * far, 2.5 if centred else 2.3, -cos(angle) * far)
	# Encuadra el kart a la derecha para dejar sitio a los botones.
	var side := (k.position - eye).cross(Vector3.UP).normalized()
	camera.fov = 55.0
	var aim := k.transform * Vector3(0, 1.0, 0) - side * 2.0
	if centred:
		# Kart en el centro, por encima de las tarjetas.
		aim = k.transform * Vector3(0, 0.45, 0)
	if portrait:
		# Primer plano de la cara del piloto, casi de frente.
		var around := 0.35 + sin(time * 0.6) * 0.25
		eye = k.transform * Vector3(sin(around) * 4.3, 2.35, -cos(around) * 4.3)
		aim = k.transform * Vector3(0, 0.95, 0)
	camera.look_at_from_position(eye, aim, Vector3.UP)
