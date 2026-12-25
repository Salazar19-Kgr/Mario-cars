extends RefCounted
## Carrocerías propias de superdeportivo, generadas por secciones de morro a cola.
## Cada sección: [z, medio ancho, suelo, hombro, borde, medio ancho superior, centro].
## Si "centro" queda por debajo del borde se abre el habitáculo.

const DESIGNS := {
	# Cuña angulosa de aristas vivas.
	"Knight": {"smooth": false, "wing": 1.45, "sections": [
		[-2.25, 0.62, 0.24, 0.30, 0.34, 0.40, 0.35], [-1.70, 0.86, 0.22, 0.40, 0.52, 0.55, 0.55],
		[-0.90, 0.80, 0.22, 0.56, 0.74, 0.52, 0.78], [-0.45, 0.84, 0.22, 0.68, 0.88, 0.58, 0.90],
		[-0.30, 0.94, 0.22, 0.70, 0.90, 0.62, 0.44], [0.75, 0.98, 0.22, 0.74, 0.94, 0.64, 0.44],
		[0.90, 0.96, 0.24, 0.80, 1.06, 0.60, 1.12], [1.75, 0.92, 0.30, 0.70, 0.86, 0.66, 0.88]]},
	# Gran turismo de curvas suaves.
	"Rogue": {"smooth": true, "wing": 1.18, "sections": [
		[-2.20, 0.40, 0.30, 0.38, 0.44, 0.24, 0.46], [-1.75, 0.80, 0.22, 0.48, 0.62, 0.52, 0.66],
		[-1.00, 0.90, 0.22, 0.62, 0.82, 0.55, 0.80], [-0.45, 0.82, 0.22, 0.70, 0.90, 0.56, 0.95],
		[-0.30, 0.86, 0.22, 0.70, 0.90, 0.60, 0.44], [0.70, 0.96, 0.22, 0.76, 0.96, 0.62, 0.44],
		[0.95, 0.99, 0.24, 0.80, 1.04, 0.58, 1.14], [1.60, 0.86, 0.30, 0.68, 0.86, 0.52, 0.92],
		[1.80, 0.60, 0.40, 0.62, 0.72, 0.36, 0.74]]},
	# Flecha muy baja.
	"Rogue_Hooded": {"smooth": false, "wing": 1.3, "sections": [
		[-2.40, 0.22, 0.24, 0.28, 0.30, 0.14, 0.31], [-1.70, 0.70, 0.20, 0.34, 0.44, 0.42, 0.47],
		[-0.90, 0.78, 0.20, 0.48, 0.62, 0.46, 0.66], [-0.45, 0.82, 0.20, 0.60, 0.80, 0.52, 0.82],
		[-0.30, 0.96, 0.20, 0.62, 0.82, 0.60, 0.42], [0.75, 1.02, 0.20, 0.64, 0.86, 0.64, 0.42],
		[0.90, 0.98, 0.22, 0.70, 0.96, 0.54, 1.00], [1.75, 0.96, 0.34, 0.58, 0.72, 0.70, 0.70]]},
	# Deportivo ancho y musculoso.
	"Barbarian": {"smooth": false, "wing": 1.3, "sections": [
		[-2.10, 0.84, 0.28, 0.54, 0.64, 0.66, 0.66], [-1.75, 0.96, 0.24, 0.66, 0.80, 0.70, 0.84],
		[-0.45, 0.90, 0.24, 0.76, 0.96, 0.62, 1.00], [-0.30, 0.98, 0.24, 0.76, 0.96, 0.68, 0.46],
		[0.75, 1.06, 0.24, 0.82, 1.02, 0.72, 0.46], [0.90, 1.04, 0.26, 0.86, 1.10, 0.68, 1.16],
		[1.75, 0.98, 0.32, 0.82, 0.98, 0.72, 1.00]]},
}
const STRIPE := Color(0.72, 0.73, 0.72)

## Sección cruzada de la mitad derecha, de abajo hacia el centro superior.
static func _ring(s: Array) -> Array:
	var z: float = s[0]
	var w: float = s[1]
	var inner: float = minf(0.2, s[5] * 0.5) if s[6] >= s[4] else s[5] * 0.82
	return [Vector3(0, s[2], z), Vector3(w * 0.84, s[2], z), Vector3(w, s[2] + 0.13, z),
		Vector3(w * 0.96, s[3], z), Vector3(s[5], s[4], z), Vector3(inner, maxf(s[6], 0.0), z), Vector3(0, s[6], z)]

static func build(who: String, colour: Color) -> ArrayMesh:
	var design: Dictionary = DESIGNS[who]
	var sections: Array = design["sections"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0 if design["smooth"] else -1)
	for i in sections.size() - 1:
		var a := _ring(sections[i])
		var b := _ring(sections[i + 1])
		var open: bool = sections[i][6] < sections[i][4] - 0.2 and sections[i + 1][6] < sections[i + 1][4] - 0.2
		for k in a.size() - 1:
			var paint := colour
			if k == 5 and not open:
				paint = STRIPE
			if k >= 4 and open:
				paint = Color(0.06, 0.06, 0.07)  # Interior del habitáculo.
			if k == 0:
				paint = Color(0.05, 0.05, 0.06)  # Bajos.
			for side in [1.0, -1.0]:
				var mirror := Vector3(side, 1, 1)
				var quad := [a[k] * mirror, a[k + 1] * mirror, b[k + 1] * mirror, b[k] * mirror]
				var order: Array = [0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2]
				for v: int in order:
					st.set_color(paint)
					st.add_vertex(quad[v])
	# Tapas de morro y cola.
	for end in [0, sections.size() - 1]:
		var ring := _ring(sections[end])
		var outline: Array = ring.duplicate()
		for k in range(ring.size() - 2, 0, -1):
			outline.append(ring[k] * Vector3(-1, 1, 1))
		var centre := Vector3(0, (sections[end][2] + sections[end][4]) * 0.5, sections[end][0])
		for k in outline.size():
			var tri := [centre, outline[k], outline[(k + 1) % outline.size()]]
			if end != 0:
				tri.reverse()
			for v: Vector3 in tri:
				st.set_color(colour.darkened(0.25))
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## Guardabarros en arco sobre una rueda.
static func fender(radius: float, inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var low := radius + 0.07
	var high := radius + 0.22
	for i in 10:
		var a := lerpf(0.12, PI - 0.12, i / 10.0)
		var b := lerpf(0.12, PI - 0.12, (i + 1) / 10.0)
		var p := [Vector3(0, sin(a), cos(a)), Vector3(0, sin(b), cos(b))]
		var faces := [
			[Vector3(inner, 0, 0) + p[0] * high, Vector3(outer, 0, 0) + p[0] * high, Vector3(outer, 0, 0) + p[1] * high, Vector3(inner, 0, 0) + p[1] * high],
			[Vector3(outer, 0, 0) + p[0] * high, Vector3(outer, 0, 0) + p[0] * low, Vector3(outer, 0, 0) + p[1] * low, Vector3(outer, 0, 0) + p[1] * high]]
		for q: Array in faces:
			for v in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[v])
	st.generate_normals()
	return st.commit()
