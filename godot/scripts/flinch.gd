# A blow moves the part it lands on (build 105). A living person who's hit had one clip or another of being hurt played
# over them, wherever the round went in. Now, over the clip, the part struck is knocked the way the shot was going and
# springs back: a shoulder thrown round, a head snapped, a leg kicked from under for a step.
class_name Flinch
extends SkeletonModifier3D

const PARTS := {"Head": 1.0, "spine_03": 0.6, "spine_02": 0.5, "upperarm_l": 1.3, "upperarm_r": 1.3, "lowerarm_l": 1.3, "lowerarm_r": 1.3, "thigh_l": 0.7, "thigh_r": 0.7, "calf_l": 0.9, "calf_r": 0.9}
var on := {}        # bone -> [turn so far (skeleton space, radians about each axis), how fast it's turning]

static func strike(model: Node3D, at: Vector3, dir: Vector3, hard: float) -> void:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("spine_03") < 0:
		return
	var f := sk.get_node_or_null("Flinch") as Flinch
	if f == null:
		f = Flinch.new()
		f.name = "Flinch"
		sk.add_child(f)
	var inv := sk.global_transform.affine_inverse()
	var p := inv * at
	var d := (inv.basis * dir).normalized()
	var best := -1
	var bn := ""
	var bd := 1e9
	for n in PARTS:
		var b := sk.find_bone(n)
		if b < 0:
			continue
		var g := sk.get_bone_global_pose(b)
		# (to the middle of the limb, not its joint)
		var c := g.origin + g.basis.y.normalized() * 0.12
		var dd := c.distance_to(p)
		if dd < bd:
			bd = dd
			best = b
			bn = n
	if best < 0:
		return
	var o := sk.get_bone_global_pose(best).origin
	var arm := p - o
	if arm.length() < 0.08:
		arm = Vector3.UP * 0.15
	var spin := arm.normalized().cross(d) * hard * float(PARTS[bn]) * 7.0
	f._add(best, spin)
	# and a share of it goes through the trunk
	var s3 := sk.find_bone("spine_02")
	if s3 >= 0 and s3 != best:
		f._add(s3, (p - sk.get_bone_global_pose(s3).origin).normalized().cross(d) * hard * 2.4)
	f.active = true

func _add(b: int, spin: Vector3) -> void:
	var e: Array = on.get(b, [Vector3.ZERO, Vector3.ZERO])
	e[1] = (e[1] + spin).limit_length(13.0)
	on[b] = e

func _process_modification_with_delta(d: float) -> void:
	var sk := get_skeleton()
	if sk == null or on.is_empty():
		return
	var keys: Array = on.keys()
	keys.sort()
	for b in keys:
		var e: Array = on[b]
		var h := minf(d, 0.034) * 0.5
		for i in 2:
			e[1] += (-e[0] * 150.0 - e[1] * 15.0) * h
			e[0] += e[1] * h
		e[0] = (e[0] as Vector3).limit_length(0.75)
		if (e[0] as Vector3).length_squared() < 0.00002 and (e[1] as Vector3).length_squared() < 0.002:
			on.erase(b)
			continue
		var a := (e[0] as Vector3).length()
		if a < 0.0005:
			continue
		var g := sk.get_bone_global_pose(b)
		var nb := Basis(e[0] / a, a) * g.basis
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		sk.set_bone_pose_rotation(b, (pg.basis.orthonormalized().inverse() * nb.orthonormalized()).get_rotation_quaternion())
