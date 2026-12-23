# build 31: bodies that fall. A person (a raider, a ghoul, anyone built on the humanoid skeleton) who dies goes limp:
# their skeleton is handed to the physics engine, bone by bone (capsules from each bone to the next, held by joints
# that bend the way a knee, an elbow, a neck bends), and the shot that killed them carries through. They fold over a
# railing, slide down a slope, are thrown by a blast; then they settle and sleep. Only the most recent few stay live:
# an older one is frozen where it lies (its pose kept, the physics let go), so a battlefield costs nothing.
class_name Ragdoll
extends RefCounted

const LAYER := 1 << 11          # their own layer: they lie on the world, not on you or each other's living
# (build 105) and each live one has a layer of its own besides (1 << 20 on), which the others can feel and it can't: the
# dead fall over each other and pile up, but a body's own arm isn't fighting its own ribs
const SLOT0 := 20
const LIVE := 6
static var live: Array = []      # [simulator, skeleton, started]

# bone -> [child bone it reaches to, radius, joint, swing/upper, twist/lower, mass]
const BONES := {
	"pelvis": ["spine_02", 0.13, "cone", 20.0, 10.0, 12.0],
	"spine_02": ["spine_03", 0.13, "cone", 25.0, 15.0, 10.0],
	"spine_03": ["neck_01", 0.14, "cone", 25.0, 15.0, 10.0],
	"Head": ["", 0.1, "cone", 40.0, 35.0, 5.0],
	"upperarm_l": ["lowerarm_l", 0.055, "cone", 70.0, 30.0, 3.0],
	"lowerarm_l": ["hand_l", 0.045, "hinge", 130.0, 0.0, 2.0],
	"upperarm_r": ["lowerarm_r", 0.055, "cone", 70.0, 30.0, 3.0],
	"lowerarm_r": ["hand_r", 0.045, "hinge", 130.0, 0.0, 2.0],
	"thigh_l": ["calf_l", 0.08, "cone", 50.0, 15.0, 8.0],
	"calf_l": ["foot_l", 0.06, "hinge", 0.0, -130.0, 5.0],
	"thigh_r": ["calf_r", 0.08, "cone", 50.0, 15.0, 8.0],
	"calf_r": ["foot_r", 0.06, "hinge", 0.0, -130.0, 5.0],
}

# go limp, pushed along 'dir' (metres per second of shove); false if this body can't
# at: where they were hit, if it's known: that part takes the blow. vel: how they were moving as they died
static func go(model: Node3D, dir: Vector3, push := 3.0, at = null, vel := Vector3.ZERO) -> bool:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("pelvis") < 0 or sk.find_bone("thigh_l") < 0:
		return false
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "Ragdoll"
	sk.add_child(sim)
	var pbs := {}
	var used := {}
	for e in live:
		used[int(e[3]) if e.size() > 3 else 0] = true
	var slot := 0
	while used.has(slot) and slot < LIVE:
		slot += 1
	var others := 0
	for i in LIVE + 1:
		if i != slot:
			others |= 1 << (SLOT0 + i)
	for bn in BONES:
		var b := sk.find_bone(bn)
		if b < 0:
			continue
		var d: Array = BONES[bn]
		var c := sk.find_bone(String(d[0])) if String(d[0]) != "" else -1
		var rel := sk.get_bone_rest(c).origin if c >= 0 else Vector3(0, 0.2, 0)
		# (a bone and its child not in a straight line, the spine's: the child's place in this bone's frame)
		if c >= 0 and sk.get_bone_parent(c) != b:
			rel = (sk.get_bone_global_rest(b).affine_inverse() * sk.get_bone_global_rest(c)).origin
		var half := maxf(rel.length() * 0.5, 0.04)
		var pb := PhysicalBone3D.new()
		pb.name = "PB_" + bn
		pb.bone_name = bn
		pb.collision_layer = LAYER | (1 << (SLOT0 + slot))
		pb.collision_mask = 1 | others
		pb.mass = float(d[5])
		pb.friction = 0.9
		pb.bounce = 0.02
		pb.linear_damp = 0.05
		# (build 105) a body has some life in it for the first moments: the joints are stiff as it starts to fold, so the knees
		# give and it goes down rather than dropping like a sack; then they loosen (see _slacken)
		pb.angular_damp = 7.0 if bn != "Head" else 5.0
		pb.can_sleep = true
		var bt := Transform3D(Basis.looking_at(rel.normalized() if rel.length() > 0.001 else Vector3.UP), Vector3.ZERO)
		bt.origin = bt.basis * Vector3(0, 0, -half)
		pb.body_offset = bt
		pb.joint_offset = Transform3D(Basis(), Vector3(0, 0, half))
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = float(d[1])
		cap.height = maxf(half * 2.0, cap.radius * 2.0 + 0.01)
		cs.shape = cap
		var ct := Transform3D()
		ct.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
		cs.transform = ct
		pb.add_child(cs)
		if bn == "pelvis":
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
		elif String(d[2]) == "hinge":
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			pb.set("joint_constraints/angular_limit_enabled", true)
			pb.set("joint_constraints/angular_limit_upper", float(d[3]))
			pb.set("joint_constraints/angular_limit_lower", float(d[4]))
		else:
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			pb.set("joint_constraints/swing_span", float(d[3]))
			pb.set("joint_constraints/twist_span", float(d[4]))
			pb.set("joint_constraints/softness", 0.8)
			pb.set("joint_constraints/relaxation", 1.0)
		sim.add_child(pb)
		pbs[bn] = pb
	if pbs.size() < 8:
		sim.queue_free()
		return false
	sim.physical_bones_start_simulation()
	# the shot carries through: most into the chest, the rest spread so they don't fall like a plank
	var v := dir.normalized() * push
	var hitb := ""
	if at != null:
		var bd := 1e9
		for bn in pbs:
			var dd := (pbs[bn] as PhysicalBone3D).global_position.distance_to(at)
			if dd < bd:
				bd = dd
				hitb = bn
	for bn in pbs:
		var pb: PhysicalBone3D = pbs[bn]
		var share := 1.0 if bn in ["spine_02", "spine_03"] else (0.7 if bn == "Head" else 0.45)
		if hitb != "":
			share *= 0.6
		pb.linear_velocity = vel + v * share + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25))
	# the part that was hit goes first and takes the rest round with it: a shot shoulder spins them, a shot leg goes from
	# under them
	if hitb != "":
		var hb: PhysicalBone3D = pbs[hitb]
		hb.linear_velocity += v * clampf(9.0 / hb.mass, 0.6, 2.2)
		var off: Vector3 = (at as Vector3) - (pbs["spine_03"] as PhysicalBone3D).global_position if pbs.has("spine_03") else Vector3.ZERO
		var tw := off.cross(v).limit_length(4.0) * 1.6
		for bn in ["pelvis", "spine_02", "spine_03"]:
			if pbs.has(bn):
				(pbs[bn] as PhysicalBone3D).angular_velocity = tw
	_slacken(sim)
	live.append([sim, sk, Time.get_ticks_msec(), slot])
	while live.size() > LIVE:
		freeze(live.pop_front())
	return true

static func _slacken(sim: PhysicalBoneSimulator3D) -> void:
	for step in [[0.3, 3.2], [0.7, 1.1], [1.4, 0.7]]:
		sim.get_tree().create_timer(step[0]).timeout.connect(func():
			if is_instance_valid(sim):
				for c in sim.get_children():
					if c is PhysicalBone3D:
						(c as PhysicalBone3D).angular_damp = step[1])

# leave it lying as it is: its pose kept on the skeleton, the bodies let go
static func freeze(e: Array) -> void:
	# (the dead may have been cleared away already: nothing to keep then)
	if e.size() < 2 or not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
		return
	var sim: PhysicalBoneSimulator3D = e[0]
	var sk: Skeleton3D = e[1]
	var inv := sk.global_transform.affine_inverse()
	var g := {}
	for c in sim.get_children():
		var pb := c as PhysicalBone3D
		if pb == null:
			continue
		var b := sk.find_bone(pb.bone_name)
		if b >= 0:
			g[b] = inv * pb.global_transform * pb.body_offset.affine_inverse()
	# parents before children: each bone's pose relative to where its parent now is
	var order: Array = g.keys()
	order.sort()
	for b in order:
		var p := sk.get_bone_parent(b)
		var pg: Transform3D = g[p] if g.has(p) else (sk.get_bone_global_pose(p) if p >= 0 else Transform3D())
		var lt: Transform3D = pg.affine_inverse() * g[b]
		sk.set_bone_pose_position(b, lt.origin)
		sk.set_bone_pose_rotation(b, lt.basis.get_rotation_quaternion())
	sim.physical_bones_stop_simulation()
	sim.queue_free()

# a blast: every limp body in reach thrown outward and up
static func blast(at: Vector3, r: float, force: float) -> void:
	for e in live:
		if not is_instance_valid(e[0]):
			continue
		var sim: PhysicalBoneSimulator3D = e[0]
		for c in sim.get_children():
			var pb := c as PhysicalBone3D
			if pb == null:
				continue
			var off := pb.global_position - at
			var dd := off.length()
			if dd > r:
				continue
			var k := (1.0 - dd / r) * force
			pb.apply_central_impulse((off.normalized() + Vector3.UP * 0.6).normalized() * minf(k, 1.6) * pb.mass * 3.2)
