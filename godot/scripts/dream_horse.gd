class_name DreamHorse
extends Node3D
# (build 62) a horse for 1923 Meridian (Ian: "make the horses look like an actual horse"). The old one was the cartoon
# horse from the animal pack, boxy and shrunk to a quarter. This one is built here: a real horse's proportions (1.6 m
# at the withers, 2.4 m nose to tail), a deep barrel, an arched neck with its mane, a long head with ears and a
# forelock, a long hanging tail, legs with knees, hocks, fetlocks and dark hooves, in the coats of the day (bay,
# chestnut, black, grey, dun). One skinned mesh and one draw for the whole animal; it walks a four-beat walk, trots,
# or stands and shifts its weight, swishes its tail and drops its head, by turning its thirteen bones here.
# Tack goes on the same mesh: a collar and bridle for a horse in the shafts, a saddle and bridle for a riding horse.

const BACK := 1.58            # the top of the back at the saddle, from the ground
const SEAT := Vector3(0, 1.62, -0.05)   # where a rider's seat bone sits, in the horse's space

var sk: Skeleton3D
var mi: MeshInstance3D
var state := "idle"           # "idle", "walk", "trot"
var speed := 1.6              # m/s, for the gait's rate
var t := 0.0
var _idle_t := 0.0
var _graze := 0.0
var _graze_to := 0.0
var _swish := 0.0
var _rest_leg := 0
var _shift := 0.0
var _seed := 0
var _step := 0

enum {ROOT, BODY, NECK, HEAD, TAIL, LF, LFL, RF, RFL, LH, LHL, RH, RHL}
const JOINTS := [
	["root", -1, Vector3(0, 0, 0)], ["body", 0, Vector3(0, 1.24, 0)], ["neck", 1, Vector3(0, 1.42, 0.6)], ["head", 2, Vector3(0, 2.0, 1.02)],
	["tail", 1, Vector3(0, 1.34, -0.9)],
	["lf", 1, Vector3(0.16, 1.12, 0.5)], ["lf_lo", 5, Vector3(0.16, 0.52, 0.5)],
	["rf", 1, Vector3(-0.16, 1.12, 0.5)], ["rf_lo", 7, Vector3(-0.16, 0.52, 0.5)],
	["lh", 1, Vector3(0.155, 1.08, -0.52)], ["lh_lo", 9, Vector3(0.155, 0.6, -0.7)],
	["rh", 1, Vector3(-0.155, 1.08, -0.52)], ["rh_lo", 11, Vector3(-0.155, 0.6, -0.7)]]

# coat, mane and tail, the legs below the knee
const COATS := [
	[Color(0.36, 0.19, 0.09), Color(0.06, 0.05, 0.045), Color(0.07, 0.055, 0.045)],     # bay: black points
	[Color(0.5, 0.25, 0.1), Color(0.42, 0.2, 0.08), Color(0.48, 0.24, 0.1)],            # chestnut
	[Color(0.07, 0.065, 0.06), Color(0.04, 0.04, 0.04), Color(0.06, 0.055, 0.05)],     # black
	[Color(0.62, 0.6, 0.57), Color(0.34, 0.33, 0.32), Color(0.48, 0.47, 0.45)],        # grey
	[Color(0.62, 0.5, 0.32), Color(0.1, 0.08, 0.06), Color(0.12, 0.09, 0.07)],          # dun
	[Color(0.26, 0.13, 0.07), Color(0.05, 0.04, 0.035), Color(0.06, 0.045, 0.04)]]     # dark bay

static var _mat: StandardMaterial3D
static var _meshes := {}      # one mesh per coat and tack, shared

static func make(seed: int, tack := "") -> DreamHorse:
	var h := DreamHorse.new()
	h._seed = seed
	h._build(seed % COATS.size(), tack)
	h.t = float(seed % 97) * 0.37
	h._idle_t = float(seed % 13)
	return h

func _build(coat: int, tack: String) -> void:
	sk = Skeleton3D.new()
	add_child(sk)
	for j in JOINTS:
		var i := sk.add_bone(String(j[0]))
		if int(j[1]) >= 0:
			sk.set_bone_parent(i, int(j[1]))
			sk.set_bone_rest(i, Transform3D(Basis(), (j[2] as Vector3) - (JOINTS[int(j[1])][2] as Vector3)))
		else:
			sk.set_bone_rest(i, Transform3D(Basis(), j[2]))
	sk.reset_bone_poses()
	var key := "%d:%s" % [coat, tack]
	if not _meshes.has(key):
		_meshes[key] = _mesh(COATS[coat], tack)
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.62
		_mat.metallic_specular = 0.35
	mi = MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = _mat
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.visibility_range_end = 110.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- the shape
var _st: SurfaceTool
var _bone := 0
var _col := Color.WHITE

func _v(p: Vector3, n: Vector3) -> void:
	_st.set_color(_col)
	_st.set_normal(n)
	_st.set_bones(PackedInt32Array([_bone, 0, 0, 0]))
	_st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	_st.add_vertex(p)

# a loft through cross-sections: each [centre, rx (to the side), ry (the other way), up], round the path's direction
func _loft(secs: Array, seg := 10) -> void:
	var rings: Array = []
	for i in secs.size():
		var c: Vector3 = secs[i][0]
		var a: Vector3 = secs[max(i - 1, 0)][0]
		var b: Vector3 = secs[min(i + 1, secs.size() - 1)][0]
		var fwd := (b - a).normalized()
		var upr: Vector3 = secs[i][3] if secs[i].size() > 3 else Vector3.UP
		if absf(upr.dot(fwd)) > 0.9:
			upr = Vector3.BACK if absf(fwd.z) < 0.9 else Vector3.UP
		var side := upr.cross(fwd).normalized()
		var up := fwd.cross(side).normalized()
		var rx := float(secs[i][1])
		var ry := float(secs[i][2])
		var ring: Array = []
		for k in seg:
			var th := TAU * k / seg
			var p := c + side * cos(th) * rx + up * sin(th) * ry
			var n := (side * cos(th) / maxf(rx, 0.001) + up * sin(th) / maxf(ry, 0.001)).normalized()
			ring.append([p, n])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in seg:
			var k2 := (k + 1) % seg
			var a0: Array = rings[i][k]
			var a1: Array = rings[i][k2]
			var b0: Array = rings[i + 1][k]
			var b1: Array = rings[i + 1][k2]
			_v(a0[0], a0[1]); _v(b0[0], b0[1]); _v(a1[0], a1[1])
			_v(a1[0], a1[1]); _v(b0[0], b0[1]); _v(b1[0], b1[1])

func _tube(a: Vector3, b: Vector3, ra: float, rb: float, seg := 7, squash := 1.0) -> void:
	var m := (a + b) * 0.5
	var d := (b - a)
	var e := d.normalized() * 0.001
	_loft([[a - e, ra * 0.3, ra * 0.3 * squash], [a, ra, ra * squash], [m, (ra + rb) * 0.5, (ra + rb) * 0.5 * squash], [b, rb, rb * squash], [b + e, rb * 0.3, rb * 0.3 * squash]], seg)

func _ell(c: Vector3, r: Vector3, seg := 8, rings := 6) -> void:
	var secs: Array = []
	for i in rings + 1:
		var u := -1.0 + 2.0 * i / rings
		var s := sqrt(maxf(1.0 - u * u, 0.0))
		secs.append([c + Vector3(0, 0, u * r.z), maxf(s * r.x, 0.002), maxf(s * r.y, 0.002)])
	_loft(secs, seg)

func _mesh(cc: Array, tack: String) -> ArrayMesh:
	_st = SurfaceTool.new()
	# (build 64) the weight count is set before begin(): set after it, Godot refuses it and logs an error for every
	# horse it builds
	_st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coat: Color = cc[0]
	var hair: Color = cc[1]
	var points: Color = cc[2]
	var hoof := Color(0.08, 0.07, 0.065)
	var dark := coat.darkened(0.25)
	# the barrel: rump to chest, deep and round, the back dipping a little behind the withers
	_bone = BODY
	_col = coat
	_loft([
		[Vector3(0, 1.32, -0.95), 0.04, 0.04],
		[Vector3(0, 1.31, -0.9), 0.17, 0.2],
		[Vector3(0, 1.28, -0.78), 0.27, 0.3],
		[Vector3(0, 1.25, -0.58), 0.31, 0.35],
		[Vector3(0, 1.23, -0.32), 0.3, 0.355],
		[Vector3(0, 1.22, -0.05), 0.31, 0.36],
		[Vector3(0, 1.23, 0.22), 0.31, 0.37],
		[Vector3(0, 1.26, 0.45), 0.28, 0.38],
		[Vector3(0, 1.27, 0.64), 0.23, 0.33],
		[Vector3(0, 1.25, 0.78), 0.16, 0.22],
		[Vector3(0, 1.25, 0.84), 0.04, 0.05]], 12)
	# the haunches and the shoulders, over the tops of the legs
	for sx: float in [-1.0, 1.0]:
		_ell(Vector3(sx * 0.17, 1.16, -0.56), Vector3(0.14, 0.27, 0.3))
		_ell(Vector3(sx * 0.15, 1.17, 0.5), Vector3(0.13, 0.25, 0.2))
	# the withers
	_ell(Vector3(0, 1.5, 0.42), Vector3(0.1, 0.1, 0.22))
	# the neck, arched, deep at the base and thin at the throat; the mane along its crest
	_bone = NECK
	var neck: Array = []
	for i in 7:
		var u := i / 6.0
		var p := _bez(Vector3(0, 1.4, 0.56), Vector3(0, 1.88, 0.72), Vector3(0, 2.02, 1.02), u)
		neck.append([p, lerpf(0.17, 0.085, u), lerpf(0.3, 0.12, u)])
	_loft(neck, 10)
	# the mane: a crest of hair along the top of the neck, lying a little to one side, the forelock at its end
	_col = hair
	var mane: Array = []
	for i in 10:
		var u := 0.02 + i / 9.0 * 0.96
		var p := _bez(Vector3(0, 1.4, 0.56), Vector3(0, 1.88, 0.72), Vector3(0, 2.02, 1.02), u)
		var tg := (_bez(Vector3(0, 1.4, 0.56), Vector3(0, 1.88, 0.72), Vector3(0, 2.02, 1.02), minf(u + 0.02, 1.0)) - _bez(Vector3(0, 1.4, 0.56), Vector3(0, 1.88, 0.72), Vector3(0, 2.02, 1.02), maxf(u - 0.02, 0.0))).normalized()
		var nrm := Vector3.RIGHT.cross(tg).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var depth := lerpf(0.3, 0.12, u)
		var h := 0.07 if i > 0 and i < 9 else 0.02
		mane.append([p + nrm * (depth - 0.02) + Vector3(0.025, 0, 0), 0.035 if i > 0 and i < 9 else 0.01, h, nrm])
	_loft(mane, 6)
	# a few locks hanging down the near side
	for i in 6:
		var u := 0.15 + i * 0.13
		var p := _bez(Vector3(0, 1.4, 0.56), Vector3(0, 1.88, 0.72), Vector3(0, 2.02, 1.02), u)
		var top := p + Vector3(0.03, lerpf(0.3, 0.12, u) * 0.9, -0.02)
		_tube(top, top + Vector3(0.09, -0.12, -0.03), 0.03, 0.01, 4)
	# the head: long, the forehead flat, the cheek wide, the muzzle soft and dark
	_bone = HEAD
	_col = coat
	var poll := Vector3(0, 2.04, 1.04)
	var muz := Vector3(0, 1.56, 1.44)
	var hd := (muz - poll).normalized()
	var hup := Vector3.RIGHT.cross(hd).normalized()
	if hup.z < 0.0:
		hup = -hup
	_loft([
		[poll - hd * 0.04, 0.05, 0.05, hup],
		[poll, 0.085, 0.1, hup],
		[poll + hd * 0.14 + hup * 0.0, 0.1, 0.15, hup],
		[poll + hd * 0.3, 0.085, 0.11, hup],
		[poll + hd * 0.45, 0.075, 0.09, hup],
		[poll + hd * 0.56, 0.075, 0.085, hup],
		[poll + hd * 0.62, 0.04, 0.05, hup]], 9)
	_col = dark.darkened(0.35)
	_ell(muz - hd * 0.04 - hup * 0.01, Vector3(0.078, 0.07, 0.07), 7, 4)
	# the ears, the eyes, the forelock
	_col = coat
	for sx: float in [-1.0, 1.0]:
		var eb := poll + Vector3(sx * 0.055, 0.05, -0.04)
		_tube(eb, eb + Vector3(sx * 0.03, 0.15, -0.03), 0.03, 0.006, 5)
	_col = Color(0.03, 0.025, 0.02)
	for sx: float in [-1.0, 1.0]:
		_ell(poll + hd * 0.16 + Vector3(sx * 0.095, 0.02, 0), Vector3(0.018, 0.022, 0.026), 6, 3)
	_col = hair
	_tube(poll + Vector3(0, 0.06, -0.01), poll + hd * 0.1 + hup * 0.09, 0.04, 0.012, 5)
	# the tail: a short dock, then the long hair hanging nearly to the hocks
	_bone = TAIL
	_tube(Vector3(0, 1.36, -0.92), Vector3(0, 1.2, -1.02), 0.06, 0.07, 6)
	_loft([[Vector3(0, 1.24, -1.0), 0.06, 0.07], [Vector3(0, 1.0, -1.06), 0.1, 0.12], [Vector3(0, 0.75, -1.06), 0.1, 0.11], [Vector3(0, 0.55, -1.03), 0.06, 0.07], [Vector3(0, 0.5, -1.02), 0.01, 0.01]], 8)
	# the legs: the front with forearm, knee, cannon, fetlock, pastern and hoof; the hind with gaskin and hock
	for leg in [[LF, LFL, 1.0, true], [RF, RFL, -1.0, true], [LH, LHL, 1.0, false], [RH, RHL, -1.0, false]]:
		var up_b: int = leg[0]
		var lo_b: int = leg[1]
		var sx: float = leg[2]
		var front: bool = leg[3]
		var j: Vector3 = JOINTS[up_b][2]
		var kn: Vector3 = JOINTS[lo_b][2]
		_bone = up_b
		_col = coat
		if front:
			_tube(j + Vector3(0, 0.06, 0.02), kn + Vector3(0, 0.03, 0), 0.1, 0.06, 8)
		else:
			_tube(j + Vector3(0, 0.05, 0.04), kn + Vector3(0, 0.04, 0.0), 0.12, 0.06, 8, 0.85)
		_bone = lo_b
		_col = points
		var fet := Vector3(kn.x, 0.17, kn.z + (0.0 if front else 0.02))
		_ell(kn, Vector3(0.056, 0.07, 0.062), 7, 4)
		_tube(kn, fet, 0.043, 0.038, 7)
		_ell(fet, Vector3(0.05, 0.055, 0.058), 7, 4)
		var cor := Vector3(kn.x, 0.08, fet.z + 0.06)
		_tube(fet, cor, 0.045, 0.05, 7)
		_col = hoof
		_loft([[cor + Vector3(0, 0.02, 0), 0.05, 0.055, Vector3.BACK], [cor + Vector3(0, -0.01, 0.0), 0.058, 0.064, Vector3.BACK], [Vector3(kn.x, 0.0, cor.z + 0.02), 0.07, 0.075, Vector3.BACK], [Vector3(kn.x, -0.002, cor.z + 0.02), 0.01, 0.01, Vector3.BACK]], 8)
	# tack
	var leather := Color(0.16, 0.09, 0.05)
	var brass := Color(0.7, 0.55, 0.25)
	if tack != "":
		# the bridle: a noseband, a browband, the cheek straps
		_bone = HEAD
		_col = leather
		_loft([[poll + hd * 0.43, 0.085, 0.1, hup], [poll + hd * 0.47, 0.085, 0.1, hup]], 9)
		_loft([[poll + hd * 0.02, 0.095, 0.11, hup], [poll + hd * 0.06, 0.095, 0.11, hup]], 9)
		for sx: float in [-1.0, 1.0]:
			_tube(poll + Vector3(sx * 0.09, 0.0, 0.02), poll + hd * 0.45 + Vector3(sx * 0.082, 0, 0), 0.012, 0.012, 4)
	if tack == "harness":
		# the collar round the neck's base, its hames, and the saddle pad and girth that carry the shafts
		_bone = NECK
		_col = Color(0.12, 0.07, 0.04)
		var cpos := Vector3(0, 1.5, 0.66)
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			var pa := cpos + Vector3(cos(a) * 0.25, sin(a) * 0.34, -sin(a) * 0.06)
			var pb := cpos + Vector3(cos(b) * 0.25, sin(b) * 0.34, -sin(b) * 0.06)
			_tube(pa, pb, 0.07, 0.07, 6)
		_col = brass
		for sx: float in [-1.0, 1.0]:
			_tube(cpos + Vector3(sx * 0.29, -0.18, 0.03), cpos + Vector3(sx * 0.24, 0.34, -0.04), 0.02, 0.02, 4)
		_bone = BODY
		_col = leather
		_loft([[Vector3(0, 1.23, 0.06), 0.325, 0.375], [Vector3(0, 1.23, 0.18), 0.325, 0.38]], 12)
		_ell(Vector3(0, 1.6, 0.12), Vector3(0.18, 0.05, 0.15), 8, 4)
		_loft([[Vector3(0, 1.26, -0.86), 0.24, 0.27], [Vector3(0, 1.25, -0.82), 0.27, 0.3]], 12)
	elif tack == "saddle":
		# the saddle: the seat, the pommel and cantle, the flaps, the girth, and the stirrups hanging
		_bone = BODY
		_col = leather
		_ell(Vector3(0, 1.585, -0.02), Vector3(0.2, 0.06, 0.3), 9, 5)
		_ell(Vector3(0, 1.64, 0.24), Vector3(0.1, 0.07, 0.06), 6, 3)
		_ell(Vector3(0, 1.65, -0.28), Vector3(0.13, 0.06, 0.05), 6, 3)
		for sx: float in [-1.0, 1.0]:
			_tube(Vector3(sx * 0.28, 1.5, -0.02), Vector3(sx * 0.33, 1.25, 0.02), 0.11, 0.1, 6, 0.25)
			_tube(Vector3(sx * 0.3, 1.5, 0.02), Vector3(sx * 0.36, 0.95, 0.02), 0.012, 0.012, 4)
			_col = Color(0.5, 0.5, 0.52)
			_tube(Vector3(sx * 0.36, 0.95, -0.03), Vector3(sx * 0.36, 0.95, 0.07), 0.02, 0.02, 4)
			_col = leather
		_loft([[Vector3(0, 1.23, 0.12), 0.325, 0.375], [Vector3(0, 1.23, 0.18), 0.325, 0.38]], 12)
		_col = Color(0.6, 0.55, 0.45)
		_ell(Vector3(0, 1.56, -0.02), Vector3(0.25, 0.04, 0.38), 9, 5)
	var m := _st.commit()
	_st = null
	return m

static func _bez(a: Vector3, b: Vector3, c: Vector3, u: float) -> Vector3:
	return a.lerp(b, u).lerp(b.lerp(c, u), u)

# ---------------------------------------------------------------- the gaits
func walk(spd := 1.6) -> void:
	state = "walk" if spd < 3.2 else "trot"
	speed = spd

func idle() -> void:
	state = "idle"

func tick(d: float, near: bool) -> void:
	var sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mi.cast_shadow != sh:
		mi.cast_shadow = sh
	if not mi.visible or not is_visible_in_tree():
		return
	# away off, only now and then
	_step += 1
	if not near and _step % 4 != 0:
		return
	if not near:
		d *= 4.0
	if state == "idle":
		_tick_idle(d)
	else:
		_tick_gait(d)

func _q(axis: Vector3, a: float) -> Quaternion:
	return Quaternion(axis, a)

func _tick_gait(d: float) -> void:
	var trot := state == "trot"
	# a walk covers about 1.7 m a stride, a trot 2.6 m
	var rate := speed / (2.6 if trot else 1.7)
	t += d * rate
	var A := 0.42 if trot else 0.32
	var phases := [0.25, 0.75, 0.0, 0.5] if not trot else [0.0, 0.5, 0.5, 0.0]
	var legs := [[LF, LFL, true], [RF, RFL, true], [LH, LHL, false], [RH, RHL, false]]
	for i in 4:
		var u := fposmod(t + float(phases[i]), 1.0)
		var stance := 0.6 if not trot else 0.5
		var th: float
		var flex := 0.0
		if u < stance:
			th = -A + 2.0 * A * (u / stance)
		else:
			var s := (u - stance) / (1.0 - stance)
			th = A - 2.0 * A * smoothstep(0.0, 1.0, s)
			flex = sin(PI * s)
		var front: bool = legs[i][2]
		if front:
			sk.set_bone_pose_rotation(legs[i][0], _q(Vector3.RIGHT, th))
			sk.set_bone_pose_rotation(legs[i][1], _q(Vector3.RIGHT, flex * (1.2 if trot else 0.9)))
		else:
			sk.set_bone_pose_rotation(legs[i][0], _q(Vector3.RIGHT, th * 0.8 - flex * 0.25))
			sk.set_bone_pose_rotation(legs[i][1], _q(Vector3.RIGHT, -flex * (0.8 if trot else 0.6)))
	var bob := sin(t * TAU * 2.0)
	sk.set_bone_pose_position(BODY, (JOINTS[BODY][2] as Vector3) + Vector3(0, bob * (0.03 if trot else 0.015), 0))
	sk.set_bone_pose_rotation(BODY, _q(Vector3.FORWARD, sin(t * TAU) * 0.015))
	sk.set_bone_pose_rotation(NECK, _q(Vector3.RIGHT, 0.04 + (0.0 if trot else sin(t * TAU * 2.0 + 0.8) * 0.05)))
	sk.set_bone_pose_rotation(HEAD, _q(Vector3.RIGHT, 0.05))
	sk.set_bone_pose_rotation(TAIL, _q(Vector3.UP, sin(t * TAU) * 0.08) * _q(Vector3.RIGHT, -0.1 if trot else 0.0))

func _tick_idle(d: float) -> void:
	_idle_t += d
	t += d
	# legs square, one hind leg resting on its toe now and then, weight shifting
	for b in [LF, LFL, RF, RFL, LH, LHL, RH, RHL]:
		sk.set_bone_pose_rotation(b, Quaternion())
	var rest := int(_idle_t / 9.0) % 3
	_shift = lerpf(_shift, 1.0 if rest > 0 else 0.0, 1.0 - exp(-1.5 * d))
	var rb := LHL if rest == 1 else RHL
	var ub := LH if rest == 1 else RH
	sk.set_bone_pose_rotation(ub, _q(Vector3.RIGHT, -0.06 * _shift))
	sk.set_bone_pose_rotation(rb, _q(Vector3.RIGHT, -0.32 * _shift))
	sk.set_bone_pose_position(BODY, (JOINTS[BODY][2] as Vector3) + Vector3(0, -0.012 * _shift, 0))
	sk.set_bone_pose_rotation(BODY, _q(Vector3.FORWARD, (0.02 if rest == 1 else -0.02) * _shift))
	# the head: up, looking about; now and then right down, nosing at the ground or a nosebag
	var cyc := fmod(_idle_t + float(_seed % 7) * 3.0, 24.0)
	_graze_to = 1.0 if cyc > 16.0 else 0.0
	_graze = lerpf(_graze, _graze_to, 1.0 - exp(-1.2 * d))
	var look := sin(_idle_t * 0.35 + _seed) * 0.25
	sk.set_bone_pose_rotation(NECK, _q(Vector3.UP, look * (1.0 - _graze)) * _q(Vector3.RIGHT, 0.02 + _graze * 0.95))
	sk.set_bone_pose_rotation(HEAD, _q(Vector3.RIGHT, 0.1 + _graze * 0.35) * _q(Vector3.FORWARD, look * 0.2))
	# the tail swishes at the flies
	_swish = maxf(_swish - d, 0.0)
	if _swish <= 0.0 and fmod(_idle_t, 5.0 + float(_seed % 4)) < d * 1.5:
		_swish = 1.2
	var sw := sin((1.2 - _swish) * TAU * 1.6) * 0.45 if _swish > 0.0 else 0.0
	sk.set_bone_pose_rotation(TAIL, _q(Vector3.UP, sw) * _q(Vector3.RIGHT, -0.04 * absf(sw)))
