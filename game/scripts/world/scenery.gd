extends Node3D
## Cielo, sol, terreno, pista y decorado del mapa actual.

const B := preload("res://scripts/world/build.gd")
const Maps := preload("res://scripts/world/maps.gd")
const Trees := preload("res://scripts/world/trees.gd")
const HALF := 4.6
const SEGMENTS := 640

var sun: DirectionalLight3D
var map: Dictionary
var rng := RandomNumberGenerator.new()
var line: Array[Vector3] = []
var lake := Vector3.ZERO
var lake_radius := 0.0

func _ready() -> void:
	map = Maps.data()
	rng.seed = 2026 + Maps.current
	for i in 240:
		line.append(Maps.point(TAU * i / 240.0))
	if map["water"]:
		lake_radius = 34.0
	_sky()
	_terrain()
	_road()
	_furniture()
	_forest()
	_rocks()
	if map["houses"]:
		_village()
	_clouds()

func _sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = map["sky"][0]
	sky_mat.sky_horizon_color = map["sky"][1]
	sky_mat.ground_horizon_color = map["sky"][1]
	sky_mat.ground_bottom_color = (map["sky"][1] as Color).darkened(0.4)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_light_color = map["sky"][1]
	env.fog_density = 0.0014
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(map["sun"][2], 0.7, 0.0)
	sun.light_color = map["sun"][0]
	sun.light_energy = map["sun"][1]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.0
	add_child(sun)

## Grano repetible para que las superficies no se vean planas.
static func grain(frequency: float, low: float, high: float, size := 512) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = int(frequency * 1000)
	noise.frequency = frequency
	noise.fractal_octaves = 5
	var img := noise.get_seamless_image(size, size)
	img.convert(Image.FORMAT_RGB8)
	var data := img.get_data()
	for i in data.size():
		data[i] = int(lerpf(low, high, data[i] / 255.0) * 255.0)
	img = Image.create_from_data(size, size, false, Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _textured(colour: Color, texture: Texture2D, scale_: float, rough := 1.0) -> StandardMaterial3D:
	var m := B.material(colour, 0.0, rough)
	m.albedo_texture = texture
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale_
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

## Distancia al centro de la pista.
func road_distance(x: float, z: float) -> float:
	var best := INF
	for p in line:
		best = minf(best, (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z))
	return sqrt(best)

func height(x: float, z: float, noise: FastNoiseLite) -> float:
	var d := road_distance(x, z)
	var out := Vector2(x / float(map["stretch"]), z).length() - float(map["radius"]) - 34.0
	var rise := clampf(out / 70.0, 0.0, 1.0) * clampf((d - 26.0) / 20.0, 0.0, 1.0)
	var n := noise.get_noise_2d(x, z)
	var ridge := 1.0 - absf(noise.get_noise_2d(x * 1.7 + 91.0, z * 1.7))
	var y := rise * rise * (18.0 + 55.0 * maxf(n + 0.35, 0.0) + 24.0 * ridge * ridge * ridge)
	if Maps.current == 1:
		y = rise * (round(y / 9.0) * 9.0 * 0.75 + y * 0.25)  # Mesetas del cañón.
	# Ondulación suave lejos del asfalto.
	y += clampf((d - 14.0) / 16.0, 0.0, 1.0) * (noise.get_noise_2d(x * 3.0, z * 3.0) + 0.25) * 2.6
	var to_lake := Vector2(x, z).distance_to(Vector2(lake.x, lake.z))
	if to_lake < lake_radius + 8.0:
		y = lerpf(-2.5, y, clampf((to_lake - lake_radius * 0.7) / (lake_radius * 0.3 + 8.0), 0.0, 1.0))
	return y - 0.12

func _terrain() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7 + Maps.current * 13
	noise.frequency = 0.011
	noise.fractal_octaves = 5
	var cells := 120
	var span := 620.0
	var step := span / cells
	var heights := PackedFloat32Array()
	for iz in cells + 1:
		for ix in cells + 1:
			heights.append(height(ix * step - span / 2, iz * step - span / 2, noise))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in cells + 1:
		for ix in cells + 1:
			var i := iz * (cells + 1) + ix
			var y := heights[i]
			var x := ix * step - span / 2
			var z := iz * step - span / 2
			var dx := heights[i + (1 if ix < cells else 0)] - heights[i - (1 if ix > 0 else 0)]
			var dz := heights[i + (cells + 1 if iz < cells else 0)] - heights[i - (cells + 1 if iz > 0 else 0)]
			var slope := Vector2(dx, dz).length() / (step * 2.0)
			var colour: Color = (map["ground"] as Color).lerp(map["high"], clampf(y / 16.0, 0.0, 1.0))
			colour = colour.lerp(map["rock"], clampf((slope - 0.45) * 2.2, 0.0, 1.0))
			var snow: float = map["snow"]
			colour = colour.lerp(Color(0.93, 0.95, 0.98), clampf((y - snow + noise.get_noise_2d(x * 6, z * 6) * 12.0) / 6.0, 0.0, 1.0))
			colour = colour * (1.0 + noise.get_noise_2d(x * 5.0, z * 5.0) * 0.3)
			colour.a = 1.0
			st.set_color(colour)
			st.set_smooth_group(0)
			st.add_vertex(Vector3(x, y, z))
	for iz in cells:
		for ix in cells:
			var i := iz * (cells + 1) + ix
			for k in [i, i + 1, i + cells + 2, i, i + cells + 2, i + cells + 1]:
				st.add_index(k)
	st.generate_normals()
	var mat := _textured(Color.WHITE, grain(0.03, 0.66, 1.0), 0.09)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	B.mesh(self, st.commit(), mat, Vector3.ZERO)
	if lake_radius > 0.0:
		var water := B.material(Color(0.08, 0.3, 0.42, 0.86), 0.4, 0.04)
		if Maps.current == 2:
			water = B.material(Color(0.62, 0.8, 0.92), 0.5, 0.08)
		var disc := B.cylinder(self, lake_radius + 6.0, lake_radius + 6.0, 0.1, water, Vector3(lake.x, -0.75, lake.z), Vector3.ZERO, 48)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Cinta a lo largo de la pista entre dos desplazamientos laterales.
func _ribbon(inner: float, outer: float, y: float, material: Material, colours: Array = []) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Maps.frame(0.0)
	for i in SEGMENTS:
		var b := Maps.frame(TAU * (i + 1) / SEGMENTS)
		var v := [a * Vector3(inner, y, 0), a * Vector3(outer, y, 0), b * Vector3(outer, y, 0), b * Vector3(inner, y, 0)]
		for k in [0, 2, 1, 0, 3, 2]:
			if not colours.is_empty():
				st.set_color(colours[(i / 3) % colours.size()])
			st.set_normal(Vector3.UP)
			st.add_vertex(v[k])
		a = b
	var mat := material.duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not colours.is_empty():
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
	var node := B.mesh(self, st.commit(), mat, Vector3.ZERO)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _road() -> void:
	var asphalt := _textured(Color(0.2, 0.205, 0.22), grain(0.11, 0.6, 1.3), 0.16, 0.82)
	_ribbon(-HALF, HALF, 0.0, asphalt)
	var verge := _textured((map["ground"] as Color).lerp(Color(0.5, 0.42, 0.3), 0.6), grain(0.05, 0.6, 1.0), 0.2)
	for side in [-1.0, 1.0]:
		_ribbon(side * (HALF + 0.9), side * (HALF + 3.4), -0.03, verge)
		_ribbon(side * HALF, side * (HALF + 0.9), 0.05, B.material(Color.WHITE, 0.0, 0.7), [Color(0.72, 0.08, 0.06), Color(0.93, 0.93, 0.9)])
		_ribbon(side * (HALF - 0.35), side * (HALF - 0.17), 0.012, B.material(Color(0.88, 0.89, 0.86), 0.0, 0.6))
	var white := B.material(Color(0.85, 0.85, 0.82), 0.0, 0.6)
	for i in 200:
		var f := Maps.frame(TAU * i / 200.0)
		B.box(self, Vector3(0.16, 0.012, 1.7), white, f * Vector3(0, 0.012, 0)).basis = f.basis

## Barreras, arcos, farolas y gradas con público.
func _furniture() -> void:
	var rail := B.material(Color(0.66, 0.69, 0.73), 0.8, 0.35)
	var post := B.material(Color(0.3, 0.32, 0.36), 0.6, 0.5)
	for side in [-1.0, 1.0]:
		_multi(_bar(Vector3(0.14, 0.34, 3.1)), rail, 260, func(i: int) -> Transform3D:
			var f := Maps.frame(TAU * i / 260.0)
			return Transform3D(f.basis, f * Vector3(side * 6.7, 0.72, 0)))
		_multi(_bar(Vector3(0.14, 0.9, 0.14)), post, 260, func(i: int) -> Transform3D:
			var f := Maps.frame(TAU * (i + 0.5) / 260.0)
			return Transform3D(f.basis, f * Vector3(side * 6.75, 0.42, 0)))
	var colours := [Color(0.55, 0.06, 0.05), Color(0.05, 0.3, 0.2), Color(0.06, 0.18, 0.45), Color(0.6, 0.4, 0.08)]
	for i in 4:
		var f := Maps.frame(TAU * i / 4.0 + 0.22)
		var arch := Node3D.new()
		arch.transform = f
		add_child(arch)
		for side in [-1.0, 1.0]:
			B.cylinder(arch, 0.35, 0.5, 7.0, rail, Vector3(side * 7.4, 3.5, 0))
		B.box(arch, Vector3(15.6, 1.5, 0.35), B.material(colours[i], 0.3, 0.4), Vector3(0, 7.2, 0))
		for face in [-1.0, 1.0]:
			var sign_text := Label3D.new()
			sign_text.text = str(map["name"]).to_upper() if i % 2 == 0 else "CUMBRE KART"
			sign_text.font = preload("res://fonts/ChakraPetch-Bold.ttf")
			sign_text.font_size = 130
			sign_text.pixel_size = 0.0075
			sign_text.position = Vector3(0, 7.2, face * 0.2)
			sign_text.rotation.y = 0.0 if face > 0 else PI
			arch.add_child(sign_text)
	var lamp := B.material(Color(1.0, 0.93, 0.7), 0.0, 0.4, 1.6)
	for i in 30:
		var f := Maps.frame(TAU * i / 30.0 + 0.05)
		var side := 1.0 if i % 2 == 0 else -1.0
		B.cylinder(self, 0.09, 0.14, 5.4, post, f * Vector3(side * 8.0, 2.6, 0))
		B.sphere(self, 0.24, lamp, f * Vector3(side * 7.6, 5.3, 0))
	_stands()

func _stands() -> void:
	var concrete := B.material(Color(0.55, 0.57, 0.62), 0.0, 0.9)
	var roof := B.material(Color(0.5, 0.07, 0.06), 0.3, 0.5)
	var crowd: Array[Transform3D] = []
	for at: float in [0.05, 6.2]:
		var f := Maps.frame(at)
		var stand := Node3D.new()
		stand.transform = f.translated_local(Vector3(12.5, 0, 0))
		add_child(stand)
		for step in 4:
			B.box(stand, Vector3(1.5, 0.7 * (step + 1), 14.0), concrete, Vector3(step * 1.5, 0.35 * (step + 1), 0))
			for n in 16:
				crowd.append(stand.transform * Transform3D(Basis.IDENTITY, Vector3(step * 1.5, 0.7 * (step + 1) + 0.45, -6.4 + n * 0.85 + rng.randf_range(-0.2, 0.2))))
		B.box(stand, Vector3(6.6, 0.2, 14.4), roof, Vector3(2.4, 5.6, 0))
		for z in [-7.0, 7.0]:
			B.box(stand, Vector3(0.25, 5.6, 0.25), concrete, Vector3(5.3, 2.8, z))
	var body := CapsuleMesh.new()
	body.radius = 0.24
	body.height = 0.95
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = body
	instances.instance_count = crowd.size()
	var shirts := [Color(0.75, 0.1, 0.08), Color(0.08, 0.3, 0.7), Color(0.9, 0.65, 0.1), Color(0.1, 0.5, 0.3), Color(0.9, 0.9, 0.92)]
	for i in crowd.size():
		instances.set_instance_transform(i, crowd[i])
		instances.set_instance_color(i, shirts[rng.randi() % shirts.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	var cloth := B.material(Color.WHITE, 0.0, 0.9)
	cloth.vertex_color_use_as_albedo = true
	node.material_override = cloth
	add_child(node)

func _bar(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _multi(mesh: Mesh, material: Material, count: int, place: Callable) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = count
	for i in count:
		instances.set_instance_transform(i, place.call(i))
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	node.material_override = material
	add_child(node)

## Reparte objetos fuera de la pista, agrupados por sectores para no dibujar lo que no se ve.
func _scatter(meshes: Array, wanted: int, near: float, far: float, apart: float, low: float, big: float, material: Material = null) -> void:
	var sectors: Dictionary = {}
	var placed: Array[Vector2] = []
	var noise := FastNoiseLite.new()
	noise.seed = 7 + Maps.current * 13
	noise.frequency = 0.011
	noise.fractal_octaves = 5
	var tries := 0
	while placed.size() < wanted and tries < wanted * 14:
		tries += 1
		var u := rng.randf() * TAU
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var f := Maps.frame(u)
		var p := f.origin + f.basis.x * side * lerpf(near, far, pow(rng.randf(), 1.6))
		if road_distance(p.x, p.z) < near - 0.5 or Vector2(p.x, p.z).distance_to(Vector2(lake.x, lake.z)) < lake_radius + 4.0:
			continue
		# Deja libres las gradas.
		if p.distance_to(Maps.point(0.0)) < 24.0:
			continue
		var flat := Vector2(p.x, p.z)
		if placed.any(func(q: Vector2) -> bool: return q.distance_squared_to(flat) < apart * apart):
			continue
		placed.append(flat)
		var variant := rng.randi() % meshes.size()
		var key := Vector2i(variant, int(fposmod(atan2(p.z, p.x), TAU) / TAU * 8.0))
		if not sectors.has(key):
			sectors[key] = []
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(low, big))
		sectors[key].append(Transform3D(basis, Vector3(p.x, height(p.x, p.z, noise) - 0.15, p.z)))
	for key: Vector2i in sectors:
		var list: Array = sectors[key]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = meshes[key.x]
		instances.instance_count = list.size()
		for i in list.size():
			instances.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = instances
		if material != null:
			node.material_override = material
		add_child(node)

func _forest() -> void:
	var meshes: Array = []
	var kinds: Array = map["trees"]
	for i in kinds.size():
		meshes.append(Trees.create(kinds[i], map["leaves"], Maps.current == 2, 31 + i * 17))
	var dense := 0.55 if Maps.current == 1 else 1.0
	_scatter(meshes, int(190 * dense), 11.0, 46.0, 5.5, 0.75, 1.25)
	_scatter(meshes, int(210 * dense), 40.0, 100.0, 7.0, 0.9, 1.6)
	# Matas y hierba alta junto a la pista.
	var bush := Trees.create("oak", (map["leaves"] as Color).lightened(0.15), Maps.current == 2, 99)
	_scatter([bush], int(140 * dense), 8.6, 20.0, 2.5, 0.14, 0.3)

func _rocks() -> void:
	var meshes: Array = []
	for v in 3:
		var noise := FastNoiseLite.new()
		noise.seed = 40 + v
		noise.frequency = 0.9
		var sphere := SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 7
		var arrays := sphere.get_mesh_arrays()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		st.set_smooth_group(-1)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			var p: Vector3 = verts[index]
			p *= 1.0 + noise.get_noise_3dv(p * 2.0) * 0.9
			st.add_vertex(p * Vector3(2.2, 1.4, 1.8))
		st.generate_normals()
		meshes.append(st.commit())
	var stone := _textured(map["rock"], grain(0.04, 0.6, 1.25), 0.35, 0.95)
	_scatter(meshes, 260 if Maps.current == 1 else 110, 9.5, 60.0, 4.0, 0.35, 2.4 if Maps.current == 1 else 1.1, stone)

func _village() -> void:
	var walls := [Color(0.85, 0.78, 0.64), Color(0.75, 0.54, 0.36), Color(0.82, 0.84, 0.86)]
	var tile := B.material(Color(0.45, 0.1, 0.07) if Maps.current == 0 else Color(0.82, 0.86, 0.92), 0.0, 0.8)
	var wood := B.material(Color(0.2, 0.12, 0.07), 0.0, 0.8)
	var glow := B.material(Color(1.0, 0.8, 0.42), 0.0, 0.3, 1.1)
	var roof := PrismMesh.new()
	roof.size = Vector3(6.2, 2.4, 6.8)
	for i in 12:
		var u := PI + (i - 6) * 0.085
		var f := Maps.frame(u)
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := f.origin + f.basis.x * side * rng.randf_range(15.0, 19.0)
		if road_distance(p.x, p.z) < 13.0 or Vector2(p.x, p.z).distance_to(Vector2(lake.x, lake.z)) < lake_radius + 6.0:
			continue
		var house := Node3D.new()
		house.transform = Transform3D(f.basis, p)
		add_child(house)
		B.box(house, Vector3(5.2, 6.0, 6.0), B.material(walls[i % 3], 0.0, 0.9), Vector3(0, 0.6, 0))
		B.mesh(house, roof, tile, Vector3(0, 4.8, 0))
		var front := -side * 2.63
		B.box(house, Vector3(0.1, 2.2, 1.2), wood, Vector3(front, 1.1, 0))
		for z in [-1.9, 1.9]:
			B.box(house, Vector3(0.1, 1.0, 1.0), glow, Vector3(front, 1.9, z))
		B.box(house, Vector3(0.8, 1.8, 0.8), wood, Vector3(1.4, 5.8, 1.5))

func _clouds() -> void:
	var cloud := B.material((map["sky"][1] as Color).lightened(0.35), 0.0, 1.0, 0.25)
	cloud.disable_fog = true
	var puff := SphereMesh.new()
	for i in 18:
		var a := TAU * i / 18.0 + rng.randf()
		var centre := Vector3(cos(a) * 330.0, rng.randf_range(80, 140), sin(a) * 330.0)
		for j in 6:
			var part := B.mesh(self, puff, cloud, centre + Vector3((j - 2.5) * 11.0, rng.randf_range(-3, 3), rng.randf_range(-5, 5)))
			part.scale = Vector3(1.0, 0.55, 1.0) * (26.0 - absf(j - 2.5) * 5.0)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
