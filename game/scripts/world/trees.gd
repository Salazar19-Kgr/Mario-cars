extends RefCounted
## Árboles ramificados generados por código: tronco, ramas que se dividen y hojas.

static func _leaf_texture(needles: bool, snow: bool) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if needles else 5
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.5, 0.0))
	for n in (520 if needles else 190):
		var c := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 112.0 + Vector2(128, 128)
		var angle := rng.randf() * TAU
		var axis := Vector2.from_angle(angle)
		var half := Vector2(24.0, 2.6) if needles else Vector2(17.0, 9.0)
		var light := rng.randf_range(0.55, 1.0)
		var colour := Color(light, light, light, 1.0)
		if snow and rng.randf() < 0.28:
			colour = Color(2.6, 2.7, 3.0, 1.0)
		for x in range(int(-half.x), int(half.x) + 1):
			for y in range(int(-half.x), int(half.x) + 1):
				var local := Vector2(x, y).rotated(-angle)
				if pow(local.x / half.x, 2) + pow(local.y / half.y, 2) <= 1.0:
					var p := Vector2i(c) + Vector2i(x, y)
					if p.x >= 0 and p.y >= 0 and p.x < 256 and p.y < 256:
						img.set_pixelv(p, colour.darkened(0.22) if absf(local.y) < 1.0 else colour)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _limb(st: SurfaceTool, from: Vector3, to: Vector3, r0: float, r1: float, sides := 7) -> void:
	var axis := (to - from).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var na := u * cos(a) + v * sin(a)
		var nb := u * cos(b) + v * sin(b)
		for part: Array in [[na, from, r0], [nb, from, r0], [nb, to, r1], [na, from, r0], [nb, to, r1], [na, to, r1]]:
			st.set_normal(part[0])
			st.add_vertex(part[1] + part[0] * part[2])

## Manojo de hojas: tres láminas cruzadas; las normales salen de la copa.
static func _clump(st: SurfaceTool, at: Vector3, size: float, crown: Vector3, rng: RandomNumberGenerator, flat := false) -> void:
	for k in 3:
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5) - (PI / 2 if flat and k == 0 else 0.0), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		var shade := rng.randf_range(0.8, 1.15)
		var normal := (at - crown).normalized().lerp(Vector3.UP, 0.45).normalized()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(corner)
			st.set_color(Color(shade, shade, shade))
			st.set_normal(normal)
			st.add_vertex(at + basis * Vector3((corner.x - 0.5) * size, (0.5 - corner.y) * size, 0))

static func _branch(wood: SurfaceTool, leaves: SurfaceTool, from: Vector3, dir: Vector3, length: float, radius: float, depth: int, rng: RandomNumberGenerator, foliage: float, crown: Vector3) -> void:
	var to := from + dir * length
	_limb(wood, from, to, radius, radius * 0.62, 7 if depth > 1 else 5)
	if depth == 0:
		if foliage > 0.0:
			_clump(leaves, to, foliage, crown, rng)
			_clump(leaves, from.lerp(to, 0.5), foliage * 0.8, crown, rng)
		return
	var spin := rng.randf() * TAU
	for i in 3:
		var side := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized().rotated(dir, spin + TAU * i / 3.0)
		var next := (dir + side * rng.randf_range(0.65, 1.05) + Vector3.UP * 0.25).normalized()
		_branch(wood, leaves, from.lerp(to, rng.randf_range(0.7, 1.0)), next, length * rng.randf_range(0.66, 0.8), radius * 0.55, depth - 1, rng, foliage, crown)

## Devuelve una malla con dos superficies: madera y hojas.
static func create(kind: String, leaf_colour: Color, snowy: bool, seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.23, 0.15, 0.09)
	var leaf := leaf_colour
	match kind:
		"pine":
			_limb(wood, Vector3.ZERO, Vector3(0, 10.5, 0), 0.34, 0.04, 9)
			for tier in 11:
				var y := 2.0 + tier * 0.78
				var reach := lerpf(3.3, 0.55, tier / 10.0)
				for i in 7:
					var a := TAU * i / 7.0 + tier * 0.55 + rng.randf() * 0.3
					var tip := Vector3(cos(a) * reach, y - reach * 0.28, sin(a) * reach)
					_limb(wood, Vector3(0, y, 0), tip, 0.07, 0.015, 4)
					_clump(leaves, Vector3(0, y, 0).lerp(tip, 0.82), 0.7 + reach * 0.42, Vector3(0, y - 1.0, 0), rng, true)
					_clump(leaves, Vector3(0, y, 0).lerp(tip, 0.42), 0.6 + reach * 0.3, Vector3(0, y - 1.0, 0), rng, true)
			_clump(leaves, Vector3(0, 10.6, 0), 1.1, Vector3(0, 9, 0), rng)
		"cactus":
			leaf = Color(0.2, 0.4, 0.17)
			bark = leaf
			_limb(wood, Vector3.ZERO, Vector3(0, 4.6, 0), 0.45, 0.4, 10)
			for arm: Array in [[1.0, 2.0, 3.9], [-1.0, 2.7, 4.3]]:
				var elbow := Vector3(arm[0] * 1.25, arm[1], 0)
				_limb(wood, Vector3(0, arm[1] - 0.2, 0), elbow, 0.28, 0.26, 8)
				_limb(wood, elbow, Vector3(elbow.x, arm[2], 0), 0.27, 0.2, 8)
		"dry":
			bark = Color(0.3, 0.2, 0.13)
			_limb(wood, Vector3.ZERO, Vector3(0, 2.2, 0), 0.38, 0.26, 8)
			_branch(wood, leaves, Vector3(0, 2.0, 0), Vector3(0.15, 1, 0).normalized(), 1.9, 0.24, 3, rng, 0.0, Vector3(0, 3, 0))
		_:
			var birch := kind == "birch"
			if birch:
				bark = Color(0.78, 0.76, 0.7)
				leaf = leaf_colour.lerp(Color(0.62, 0.62, 0.12), 0.45)
			var height := 3.4 if birch else 2.6
			var girth := 0.22 if birch else 0.44
			_limb(wood, Vector3.ZERO, Vector3(0, height, 0), girth * 1.25, girth * 0.8, 9)
			var crown := Vector3(0, height + 1.8, 0)
			for i in 3:
				var a := TAU * i / 3.0 + rng.randf()
				var dir := Vector3(cos(a) * (0.4 if birch else 0.75), 1.0, sin(a) * (0.4 if birch else 0.75)).normalized()
				_branch(wood, leaves, Vector3(0, height - 0.2, 0), dir, 2.2 if birch else 2.4, girth * 0.6, 2, rng, 1.6 if birch else 2.3, crown)
			_branch(wood, leaves, Vector3(0, height, 0), Vector3.UP, 2.4, girth * 0.6, 2, rng, 1.6 if birch else 2.2, crown)
	var bark_material := StandardMaterial3D.new()
	bark_material.albedo_color = bark
	bark_material.roughness = 0.95
	var mesh := wood.commit()
	mesh.surface_set_material(0, bark_material)
	if not kind in ["cactus", "dry"]:
		var m := StandardMaterial3D.new()
		m.albedo_color = leaf
		m.albedo_texture = _leaf_texture(kind == "pine", snowy)
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		m.backlight_enabled = true
		m.backlight = leaf * 0.5
		leaves.commit(mesh)
		mesh.surface_set_material(1, m)
	return mesh
