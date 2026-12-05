# Closes a hand into a fist (first person, bare-handed): every finger joint bends about its own side axis, the thumb
# folds across. Runs after the animation, like ArmIK.
class_name FingerCurl
extends SkeletonModifier3D

var bones: Array = []      # [bone, angle]
var scale_k := 1.0         # (build 35) how far closed, of the set amounts (a hand opening to take a magazine)
static var AXIS := Vector3(1, 0, 0)

func setup(sk: Skeleton3D, side: String, amount := 1.5) -> void:
	bones.clear()
	for f in ["index", "middle", "ring", "pinky"]:
		for j in ["01", "02", "03"]:
			var b := sk.find_bone("%s_%s_%s" % [f, j, side])
			if b >= 0:
				bones.append([b, amount * (0.8 if j == "01" else 1.0)])
	for j in ["01", "02", "03"]:
		var b := sk.find_bone("thumb_%s_%s" % [j, side])
		if b >= 0:
			bones.append([b, amount * 0.45])

# build 30: each finger its own amount (index, middle, ring, pinky, thumb), as found by --clipaudit: each closes until
# it meets the gun and no further
func setup_each(sk: Skeleton3D, side: String, am: Array) -> void:
	bones.clear()
	var fs := ["index", "middle", "ring", "pinky"]
	# (am[7]: the trigger finger swung out sideways at its knuckle, off the frame)
	var isw := Quaternion(Vector3(0, 0, 1), float(am[7])) if am.size() > 7 else Quaternion.IDENTITY
	for fi in 4:
		for j in ["01", "02", "03"]:
			var b := sk.find_bone("%s_%s_%s" % [fs[fi], j, side])
			if b >= 0:
				bones.append([b, float(am[fi]) * (0.8 if j == "01" else 1.0), isw if fi == 0 and j == "01" else Quaternion.IDENTITY])
	# (build 33) the thumb can also be swung out from the palm at its root (am[5] about the bone's z, am[6] about its
	# y): curling alone could only fold it into the grip or straighten it along it
	var sw := Quaternion.IDENTITY
	if am.size() > 6:
		sw = Quaternion(Vector3(0, 0, 1), float(am[5])) * Quaternion(Vector3(0, 1, 0), float(am[6]))
	for j in ["01", "02", "03"]:
		var b := sk.find_bone("thumb_%s_%s" % [j, side])
		if b >= 0:
			bones.append([b, float(am[4]) * 0.45, sw if j == "01" else Quaternion.IDENTITY])

func _process_modification_with_delta(_d: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for e in bones:
		var rest: Quaternion = sk.get_bone_rest(e[0]).basis.get_rotation_quaternion()
		if e.size() > 2:
			sk.set_bone_pose_rotation(e[0], rest * (e[2] as Quaternion) * Quaternion(AXIS, float(e[1]) * scale_k))
		else:
			sk.set_bone_pose_rotation(e[0], rest * Quaternion(AXIS, float(e[1]) * scale_k))
