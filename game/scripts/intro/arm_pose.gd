extends SkeletonModifier3D
## Postura al volante: lleva las manos al aro y gira la cabeza hacia la curva.

## Centro del volante en el espacio del modelo.
const WHEEL := Vector3(0.0, 0.836, -0.02)
const GRIP := 0.18

var steer := 0.0

func _process_modification() -> void:
	var sk := get_parent() as Skeleton3D
	var turn := steer * 0.9
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var target := WHEEL + Vector3(s * cos(turn) * GRIP, -s * sin(turn) * GRIP, 0.0)
		_reach(sk, sk.find_bone("upperarm." + side), sk.find_bone("lowerarm." + side), sk.find_bone("hand." + side), target, Vector3(s, -0.8, -0.3))
	var head := sk.find_bone("head")
	var pose := sk.get_bone_global_pose(head)
	pose.basis = Basis(Vector3.UP, steer * 0.3) * pose.basis
	sk.set_bone_global_pose(head, pose)

## Cinemática inversa de dos huesos; "pole" indica hacia dónde sale el codo.
func _reach(sk: Skeleton3D, upper: int, lower: int, hand: int, target: Vector3, pole: Vector3) -> void:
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
