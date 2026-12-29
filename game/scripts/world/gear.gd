extends RefCounted
## Equipo de fantasía sujeto a los huesos: capas, armas, alas, cuernos y sombreros.
## Medidas en el espacio del modelo, que mira a -Z (la espalda es +Z).

const B := preload("res://scripts/world/build.gd")

static func dress(sk: Skeleton3D, spec: Dictionary) -> void:
	var gear: Array = spec["gear"]
	var steel := B.material(Color(0.7, 0.74, 0.8), 0.85, 0.3)
	var gold := B.material(Color(0.62, 0.45, 0.18), 0.85, 0.35)
	var wood := B.material(Color(0.26, 0.15, 0.08), 0.0, 0.8)
	var leather := B.material(Color(0.2, 0.12, 0.07), 0.0, 0.75)
	var gem := B.material(spec["gem"], 0.2, 0.15, 0.7)
	var chest := _at(sk, "J_Bip_C_UpperChest")
	var head := _at(sk, "J_Bip_C_Head")
	var hips := _at(sk, "J_Bip_C_Hips")
	if "cape" in gear:
		_cape(chest, B.material((spec["gem"] as Color).darkened(0.65).lerp(Color(0.5, 0.52, 0.58), 0.5), 0.0, 0.9))
	if "sword" in gear:
		var sword := Node3D.new()
		sword.position = Vector3(0, -0.08, 0.14)
		sword.rotation = Vector3(0, 0, -0.65)
		chest.add_child(sword)
		B.box(sword, Vector3(0.065, 0.62, 0.014), steel, Vector3(0, -0.12, 0))
		B.box(sword, Vector3(0.2, 0.035, 0.04), gold, Vector3(0, 0.21, 0))
		B.cylinder(sword, 0.02, 0.02, 0.16, leather, Vector3(0, 0.31, 0))
		B.crystal(sword, 0.035, 0.08, gem, Vector3(0, 0.41, 0))
	if "staff" in gear:
		var staff := Node3D.new()
		staff.position = Vector3(0, 0, 0.15)
		staff.rotation = Vector3(0, 0, 0.5)
		chest.add_child(staff)
		B.cylinder(staff, 0.018, 0.022, 1.0, wood, Vector3(0, -0.02, 0))
		B.torus(staff, 0.06, 0.08, gold, Vector3(0, 0.55, 0), Vector3(PI / 2, 0, 0))
		B.crystal(staff, 0.055, 0.18, gem, Vector3(0, 0.55, 0))
	if "bow" in gear:
		var bow := Node3D.new()
		bow.position = Vector3(0, -0.05, 0.14)
		bow.rotation = Vector3(0, 0, -0.45)
		chest.add_child(bow)
		var points: Array[Vector3] = []
		for i in 11:
			var a := lerpf(-1.15, 1.15, i / 10.0)
			points.append(Vector3(cos(a) * 0.42 - 0.2, sin(a) * 0.55, 0))
		for i in 10:
			var segment := B.box(bow, Vector3(0.028, points[i].distance_to(points[i + 1]) + 0.01, 0.028), wood, (points[i] + points[i + 1]) * 0.5)
			var d := points[i + 1] - points[i]
			segment.rotation.z = atan2(-d.x, d.y)
		B.box(bow, Vector3(0.004, points[10].y - points[0].y, 0.004), steel, Vector3(points[0].x, 0, 0))
		B.cylinder(bow, 0.05, 0.05, 0.42, leather, Vector3(-0.14, -0.1, 0.04))
		for i in 4:
			B.cylinder(bow, 0.0, 0.018, 0.09, gem, Vector3(-0.17 + i * 0.02, 0.15, 0.04), Vector3.ZERO, 4)
	if "wings" in gear:
		var glass := B.material(Color(spec["gem"], 0.75), 0.3, 0.1, 0.9)
		for side in [-1.0, 1.0]:
			for k in 4:
				var angle: float = -side * (0.5 + k * 0.38)
				var long := 0.55 - absf(k - 1.0) * 0.08
				var base := Vector3(side * 0.08, -0.02 - k * 0.04, 0.16 + k * 0.01)
				B.crystal(chest, 0.04, long, glass, base + Basis(Vector3.BACK, angle) * Vector3(0, long * 0.5, 0), Vector3(0, 0, angle))
	if "horns" in gear:
		var bone := B.material(Color(0.05, 0.04, 0.045), 0.3, 0.35)
		for side in [-1.0, 1.0]:
			B.cylinder(head, 0.028, 0.042, 0.11, bone, Vector3(side * 0.095, 0.17, -0.02), Vector3(0, 0, -side * 0.8), 8)
			B.cylinder(head, 0.0, 0.028, 0.14, bone, Vector3(side * 0.14, 0.265, -0.02), Vector3(0, 0, -side * 0.15), 8)
	if "crown" in gear:
		B.torus(head, 0.066, 0.08, steel if "staff" in gear else gold, Vector3(0, 0.19, -0.01))
		for i in 7:
			var a := TAU * i / 7.0
			B.cylinder(head, 0.0, 0.013, 0.06, steel if "staff" in gear else gold, Vector3(cos(a) * 0.074, 0.22, sin(a) * 0.074 - 0.01), Vector3.ZERO, 4)
		B.crystal(head, 0.018, 0.055, gem, Vector3(0, 0.215, -0.09))
	if "hat" in gear:
		var felt := B.material(Color(0.04, 0.24, 0.26), 0.0, 0.9)
		var hat := Node3D.new()
		hat.position = Vector3(0, 0.17, 0.01)
		hat.rotation = Vector3(0.1, 0, 0.06)
		head.add_child(hat)
		B.cylinder(hat, 0.25, 0.26, 0.018, felt, Vector3.ZERO, Vector3.ZERO, 24)
		B.cylinder(hat, 0.07, 0.13, 0.18, felt, Vector3(0, 0.09, 0), Vector3.ZERO, 20)
		B.cylinder(hat, 0.0, 0.07, 0.16, felt, Vector3(0.035, 0.245, 0.01), Vector3(0, 0, -0.45), 20)
		B.torus(hat, 0.12, 0.138, leather, Vector3(0, 0.04, 0))
		B.crystal(hat, 0.022, 0.06, gem, Vector3(0, 0.045, -0.14))
	for side: String in ["L", "R"]:
		var s := -1.0 if side == "L" else 1.0
		if "pauldrons" in gear or ("pauldron" in gear and side == "R"):
			var shoulder := _at(sk, "J_Bip_%s_UpperArm" % side)
			var plate := B.material(Color(0.16, 0.17, 0.2), 0.8, 0.35) if (spec["gem"] as Color).r > 0.8 else steel
			B.sphere(shoulder, 0.082, plate, Vector3(s * 0.035, 0.018, 0), Vector3(1.15, 0.75, 1.1))
			B.sphere(shoulder, 0.07, plate, Vector3(s * 0.1, 0.0, 0), Vector3(0.9, 0.65, 1.0))
		if "bracers" in gear:
			var arm := _at(sk, "J_Bip_%s_LowerArm" % side)
			B.cylinder(arm, 0.038, 0.038, 0.13, leather, Vector3(s * 0.12, 0, 0), Vector3(0, 0, PI / 2), 12)
			for x in [0.07, 0.17]:
				B.torus(arm, 0.034, 0.044, gold, Vector3(s * x, 0, 0), Vector3(0, 0, PI / 2))
	if "brooch" in gear:
		B.torus(chest, 0.03, 0.042, gold, Vector3(0, -0.01, -0.12), Vector3(PI / 2, 0, 0))
		B.crystal(chest, 0.026, 0.075, gem, Vector3(0, -0.015, -0.125))
	if "belt" in gear:
		B.crystal(hips, 0.028, 0.065, gem, Vector3(0, 0.07, -0.125))

static func _at(sk: Skeleton3D, bone: String) -> Node3D:
	var node := BoneAttachment3D.new()
	sk.add_child(node)
	node.bone_name = bone
	return node

static func _cape(chest: Node3D, cloth: StandardMaterial3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8
	var cols := 8
	for r in rows + 1:
		var v := float(r) / rows
		for c in cols + 1:
			var x := (float(c) / cols - 0.5) * lerpf(0.28, 0.52, v)
			st.add_vertex(Vector3(x, 0.07 - v * 0.55, 0.11 + v * 0.3 + sin(c * 1.9) * 0.025 * v))
	for r in rows:
		for c in cols:
			var i := r * (cols + 1) + c
			for k in [i, i + 1, i + cols + 2, i, i + cols + 2, i + cols + 1]:
				st.add_index(k)
	st.generate_normals()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	B.mesh(chest, st.commit(), cloth, Vector3.ZERO)
