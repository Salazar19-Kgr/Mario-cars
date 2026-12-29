extends SkeletonModifier3D
## Piloto anime: lo sienta al volante, le pone su equipo y lo hace parpadear.

const TINT := preload("res://scripts/world/tint.gdshader")
const SCALE := 1.18
const ORIGIN := Vector3(0.0, -0.36, -0.40)
## Centro del volante en el espacio del modelo.
const WHEEL := Vector3(0.0, 1.03, -0.42)
const GRIP := 0.14

var steer := 0.0
var cheer := 0.0
var face: MeshInstance3D
var blink_shape := -1

## Crea el modelo sentado y devuelve [nodo, postura].
static func create(spec: Dictionary) -> Array:
	var model: Node3D = load("res://assets/anime/%s.glb" % spec["id"]).instantiate()
	model.position = ORIGIN
	model.scale = Vector3.ONE * SCALE
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var pose: SkeletonModifier3D = load("res://scripts/world/driver.gd").new()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_dress(mesh, spec)
		var shape := mesh.find_blend_shape_by_name("Fcl_EYE_Close")
		if shape >= 0:
			pose.face = mesh
			pose.blink_shape = shape
	sk.add_child(pose)
	load("res://scripts/world/gear.gd").dress(sk, spec)
	return [model, pose]

static func _dress(mesh: MeshInstance3D, spec: Dictionary) -> void:
	for s in mesh.mesh.get_surface_count():
		var original := mesh.mesh.surface_get_material(s) as BaseMaterial3D
		if original == null:
			continue
		var label := original.resource_name.to_upper()
		var tint: Array = spec.get("cloth", []) if "CLOTH" in label else (spec.get("hair", []) if "HAIR" in label else [])
		if tint.size() == 2 and original.albedo_texture != null:
			var m := ShaderMaterial.new()
			m.shader = TINT
			m.set_shader_parameter("albedo", original.albedo_texture)
			m.set_shader_parameter("desaturate", tint[0])
			m.set_shader_parameter("tint", tint[1])
			mesh.set_surface_override_material(s, m)
			continue
		var copy := original.duplicate() as BaseMaterial3D
		copy.roughness = 0.9
		copy.metallic = 0.0
		if "SKIN" in label or "FACE" in label or "EYE" in label:
			# Cara y piel planas, como en el anime.
			copy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			copy.albedo_color = copy.albedo_color * Color(0.9, 0.88, 0.87)
		elif copy.albedo_texture != null:
			copy.emission_enabled = true
			copy.emission_texture = copy.albedo_texture
			copy.emission_energy_multiplier = 0.15
		mesh.set_surface_override_material(s, copy)

func blink(closed: bool) -> void:
	if face != null:
		face.set_blend_shape_value(blink_shape, 1.0 if closed else 0.0)

func _process_modification() -> void:
	var sk := get_parent() as Skeleton3D
	_turn(sk, "J_Bip_C_Spine", Basis(Vector3.RIGHT, -0.06))
	for side in ["L", "R"]:
		# Con el modelo mirando a -Z, su izquierda queda en -X.
		var s := -1.0 if side == "L" else 1.0
		var leg: String = "J_Bip_%s_" % side
		_point(sk, leg + "UpperLeg", leg + "LowerLeg", Vector3(s * 0.14, 0.0, -1.0))
		_point(sk, leg + "LowerLeg", leg + "Foot", Vector3(0.0, -0.8, -0.6))
		var turn := steer * 0.9
		var target := WHEEL + Vector3(s * cos(turn) * GRIP, -s * sin(turn) * GRIP, 0.0)
		if cheer > 0.0:
			target = Vector3(s * 0.45, 1.75 + sin(Time.get_ticks_msec() * 0.012 + s) * 0.08, -0.05)
		_reach(sk, sk.find_bone(leg + "UpperArm"), sk.find_bone(leg + "LowerArm"), sk.find_bone(leg + "Hand"), target, Vector3(s, -0.7, 0.2))
	_turn(sk, "J_Bip_C_Head", Basis(Vector3.UP, steer * 0.3))

func _turn(sk: Skeleton3D, bone: String, rotation_: Basis) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var pose := sk.get_bone_global_pose(i)
	pose.basis = rotation_ * pose.basis
	sk.set_bone_global_pose(i, pose)

func _point(sk: Skeleton3D, bone: String, child: String, direction: Vector3) -> void:
	var i := sk.find_bone(bone)
	var j := sk.find_bone(child)
	if i >= 0 and j >= 0:
		_aim(sk, i, j, sk.get_bone_global_pose(i).origin + direction)

## Cinemática inversa de dos huesos; "pole" indica hacia dónde sale el codo.
func _reach(sk: Skeleton3D, upper: int, lower: int, hand: int, target: Vector3, pole: Vector3) -> void:
	if upper < 0 or lower < 0 or hand < 0:
		return
	var shoulder := sk.get_bone_global_pose(upper).origin
	var a := shoulder.distance_to(sk.get_bone_global_pose(lower).origin)
	var b := sk.get_bone_global_pose(lower).origin.distance_to(sk.get_bone_global_pose(hand).origin)
	var to := target - shoulder
	var d := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.001)
	var dir := to.normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var out := (pole - dir * pole.dot(dir)).normalized()
	var elbow := shoulder + dir * along + out * sqrt(maxf(a * a - along * along, 0.0))
	_aim(sk, upper, lower, elbow)
	_aim(sk, lower, hand, shoulder + dir * d)

## Gira "bone" para que su hijo apunte hacia "goal".
func _aim(sk: Skeleton3D, bone: int, child: int, goal: Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	var now := (sk.get_bone_global_pose(child).origin - pose.origin).normalized()
	var want := (goal - pose.origin).normalized()
	pose.basis = Basis(Quaternion(now, want)) * pose.basis
	sk.set_bone_global_pose(bone, pose)
