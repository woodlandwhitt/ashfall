# First-person arms: the player's own body (a Quaternius outfit, sleeves dyed vault-suit blue) seen from inside the
# head, holding the equipped weapon with the Universal Animation Library's motions (pistol aim / shoot / reload for
# guns, sword idle / attack for blades and clubs, punches bare-handed). Only the arms are drawn. The rig is placed
# so the head bone sits at the camera.
class_name Viewmodel
extends Node3D

var rig: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var gun: Node3D
var muzzle: Node3D
var base_pos := Vector3.ZERO
var state := ""
var idle_anim := "Pistol_Aim_Neutral"
var attack_anim := "Pistol_Shoot"
var can_reload := true
static var GRIP := Vector3(0.0, -0.05, 0.07)
static var PULL_Z := -0.3
const OFFSET := Vector3(0.0, 0.0, 0.0)
# turn the arms about the eye: down and to the right, so you look over the gun instead of at the back of your hands
const TILT := Vector3(-0.04, -0.07, 0.0)

# (build 102: a skin less red than it was, 0.9 0.78 0.7: under the valley's low orange sun it came out the colour of
# a traffic cone, next to people whose faces didn't)
const SKIN := Color(0.88, 0.90, 0.93)
func _make_rig() -> void:
	rig = Humanoid.build("Male_Peasant", Color(0.42, 0.55, 0.95), SKIN, true, {"oldhead": true})
	add_child(rig)
	skel = rig.find_child("Skeleton3D", true, false)
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		m.visible = String(m.name).ends_with("_Arms")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.visible and m.mesh:
			# only what actually touches the lens dissolves (the arms themselves stay solid)
			var fade := func(src: Material) -> Material:
				if not src is StandardMaterial3D:
					return src
				# (build 106) your own skin is skin, as everyone else's is
				var at := (src as StandardMaterial3D).albedo_texture
				if at != null and "T_Regular" in at.resource_path:
					var sk := HeadHD.body_mat(false, SKIN).duplicate() as ShaderMaterial
					sk.set_shader_parameter("lens", 1.0)
					return sk
				var mm := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				mm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				mm.distance_fade_min_distance = 0.04
				mm.distance_fade_max_distance = 0.09
				return mm
			if m.material_override:
				m.material_override = fade.call(m.material_override)
			else:
				for i in m.mesh.get_surface_count():
					var src: Material = m.get_surface_override_material(i)
					m.set_surface_override_material(i, fade.call(src if src else m.mesh.surface_get_material(i)))
		m.extra_cull_margin = 2.0
	ap = rig.get_node("AnimationPlayer")
	ap.playback_default_blend_time = 0.12
	# characters face +Z, cameras look down -Z
	rig.rotation.y = PI

# put the head bone (in the current pose) at the camera, then nudge the arms down and right
func _place() -> void:
	skel.force_update_all_bone_transforms()
	var head := skel.find_bone("Head")
	var eye_local: Vector3 = skel.get_bone_global_pose(head).origin + Vector3(0, 0.07, 0.09)
	var eye_in_rig: Vector3 = skel.transform * eye_local
	var n: Node = skel.get_parent()
	while n != rig and n is Node3D:
		eye_in_rig = (n as Node3D).transform * eye_in_rig
		n = n.get_parent()
	base_pos = -(Basis(Vector3.UP, PI) * eye_in_rig) + OFFSET
	rig.position = base_pos
	rotation = TILT
	state = "aim"

# (build 72) A gun is held as tools/hold/solve.py worked out from its own shape (data/holds.json): each hand's bone set
# in the gun's fitted frame (metres, muzzle down -Z, top up +Y), the gun hand round the grip with its index on the
# trigger, the other under the handguard (or round a foregrip, or round the gun hand on a handgun), and every finger
# joint closed until it meets the gun, nothing of either hand inside it. The gun sits on a mount in the camera's space
# and both hand targets are children of the mount, so recoil and a reload carry the hands with the gun. (Builds 22-71
# set both hands at fixed angles for every gun and nudged them about per gun; the support hand ended palm-down with
# its fingers closed on air under some guns and palm-up with straight fingers beside others.)
var mount: Node3D
var kick: Node3D
var k_back := Vector3.BACK
var k_up := Vector3.UP
var k_right := Vector3.RIGHT
var guard_t: Node3D
var hold: Dictionary = {}
var fit_b := Basis()
var gf0: Dictionary = {}
var ikr: ArmIK
var ikl: ArmIK
static var _holds = null

static func holds() -> Dictionary:
	if _holds == null:
		_holds = {}
		var src := "res://data/holds.json"
		for a in OS.get_cmdline_user_args():
			if String(a).begins_with("--holdfile="):
				src = String(a).substr(11)
		if FileAccess.file_exists(src):
			var d = JSON.parse_string(FileAccess.get_file_as_string(src))
			if d is Dictionary:
				_holds = d
	return _holds

static func xf12(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8])), Vector3(a[9], a[10], a[11]))

# the middle of each palm, in its hand bone's frame
const PALM_R := Vector3(-0.035, 0.075, 0.0)
const PALM_L := Vector3(0.035, 0.075, 0.0)
const WHEEL_AT := Vector3(0.012, 0.065, 0.012)     # from the palm's middle to where the fingers hold a speed loader

# (build 102) where the gun sits in the view: as builds 23 to 68 and 74 to 101 held it, low and to the right, pointing
# into the scene (build 72 had it up across the middle, side on, and Ian hated it). Its middle 0.19 m right of the eye,
# its top at the model's "sight" and its back at its "rear", the muzzle tipped a touch down; a long gun then brought
# back to the shoulder as far as keeps the grip in front of you.
func _frame(_muz: Vector3) -> Transform3D:
	var fb: AABB = Transform3D(fit_b, Vector3.ZERO) * gun_bb
	var want := Vector3(0.19, -0.15 + float(gf0.get("sight", 0.07)), -0.47 + float(gf0.get("rear", 0.07)))
	if not l_long:
		want += Vector3(0.01, -0.05, -0.13)
	var o := Vector3(want.x - fb.get_center().x, want.y - fb.end.y, want.z - fb.end.z)
	var tip := Basis(Vector3.RIGHT, -0.06 if l_long else -0.14)
	var t := Transform3D(tip, want - tip * want) * Transform3D(Basis(), o)
	if l_long:
		var g: Vector3 = t * (fit_b * Humanoid.grip_fit(gun_bb, fit_b, gf0))
		t.origin += Vector3(-0.04, 0.0, clampf(PULL_Z - g.z, -0.12, 0.2))
	elif hold.has("r"):
		# (a handgun with a tall grip comes up as far as shows the hands on it, 5 cm at most: they were off the bottom
		# of a phone's wide, low screen)
		var pr: Vector3 = t * (xf12(hold.r) * PALM_R)
		t.origin.y += clampf(-0.44 * -pr.z - pr.y, 0.0, 0.05)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vmoff="):
			var v := a.trim_prefix("--vmoff=").split(",")
			t.origin += Vector3(float(v[0]), float(v[1]), float(v[2]))
	return t

# both hands onto the gun: targets on the mount, the arms reaching them by IK (the shoulders, out of sight, come with
# them), every finger joint as solved
func _hands() -> void:
	var rt := Node3D.new()
	rt.name = "GunHand"
	mount.add_child(rt)
	var lt := Node3D.new()
	lt.name = "SupportHand"
	mount.add_child(lt)
	if hold.has("r"):
		rt.transform = xf12(hold.r)
	else:
		# (a model with no hold worked out: the hand at the back of the gun, as near as can be said)
		rt.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, -0.3, -1).normalized(), Vector3(0, 1, -0.3).normalized()).orthonormalized(), Vector3(0.06, -0.06, 0.1))
	if hold.has("l"):
		lt.transform = xf12(hold.l)
	else:
		lt.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(-0.08, -0.12, -0.15))
	var sk_from_vm: Transform3D = (rig.transform * _skel_xf()).affine_inverse()
	ikr = ArmIK.new()
	skel.add_child(ikr)
	ikr.setup(skel, "r", rt)
	ikr.pin_rotation = true
	ikr.stretch = true
	ikl = ArmIK.new()
	skel.add_child(ikl)
	ikl.setup(skel, "l", lt)
	ikl.pin_rotation = true
	ikl.stretch = true
	# elbows down and out, as you'd hold a rifle; a handgun's arms reach out with the elbows a little down
	ikr.use_pole = true
	ikl.use_pole = true
	if l_long:
		# (a gun hand on a stock's wrist, its elbow further out: the forearm went through a sporter stock's butt)
		var pr := Vector3(0.45, -1.0, 0.25)
		if hold.has("pole_r"):
			pr = Vector3(float(hold.pole_r[0]), float(hold.pole_r[1]), float(hold.pole_r[2]))
		var rp := _arg("rpole", "")
		if rp != "":
			var v := rp.split(",")
			pr = Vector3(float(v[0]), float(v[1]), float(v[2]))
		ikr.pole = sk_from_vm * pr
		ikl.pole = sk_from_vm * Vector3(-0.45, -1.0, 0.1)
	else:
		ikr.pole = sk_from_vm * (Vector3(float(hold.pole_r[0]), float(hold.pole_r[1]), float(hold.pole_r[2])) if hold.has("pole_r") else Vector3(0.35, -1.0, 0.2))
		ikl.pole = sk_from_vm * Vector3(-0.35, -1.0, 0.2)
	# (a support arm's own elbow, where its forearm went into the gun: tools HoldTool.fix)
	if hold.has("pole_l"):
		ikl.pole = sk_from_vm * Vector3(float(hold.pole_l[0]), float(hold.pole_l[1]), float(hold.pole_l[2]))
	r_curl = FingerCurl.new()
	skel.add_child(r_curl)
	r_curl.setup_joints(skel, "r", hold.get("jr", [0.6, 0.8, 0.6, 1.2, 1.4, 1.0, 1.2, 1.4, 1.0, 1.2, 1.4, 1.0, 0.5, 0.5, 0.5, 0.0, 0.0, 0.0]))
	l_curl = FingerCurl.new()
	skel.add_child(l_curl)
	l_curl.setup_joints(skel, "l", hold.get("jl", [1.0, 1.2, 0.8, 1.0, 1.2, 0.8, 1.0, 1.2, 0.8, 1.0, 1.2, 0.8, 0.5, 0.5, 0.5, 0.0, 0.0, 0.0]))
	r_tgt = rt
	r_tgt0 = rt.position
	guard_t = lt
	ik_tgt = lt
	l_tgt0 = lt.position
	l_rest = lt.transform
	vm2l = mount.transform.basis.inverse()
	vm2r = vm2l
	# only what's right by the eye dissolves
	_arm_fade(0.1, 0.16)

func _skel_xf() -> Transform3D:
	var sk := Transform3D.IDENTITY
	var n: Node = skel
	while n != rig and n is Node3D:
		sk = (n as Node3D).transform * sk
		n = n.get_parent()
	return sk

var r_tgt: Node3D
var r_tgt0 := Vector3.ZERO
var l_tgt0 := Vector3.ZERO
var l_curl: FingerCurl
var l_long := false
var vm2l := Basis()
var vm2r := Basis()
static var _grip_fix = null

static func grip_fix() -> Dictionary:
	if _grip_fix == null:
		_grip_fix = {}
		# (build 66) --gripfile=PATH: measure a trial set of fits (several clip audits side by side, each its own file)
		var src := "res://data/grip_fix.json"
		for a in OS.get_cmdline_user_args():
			if String(a).begins_with("--gripfile="):
				src = String(a).substr(11)
		if FileAccess.file_exists(src):
			var d = JSON.parse_string(FileAccess.get_file_as_string(src))
			if d is Dictionary:
				_grip_fix = d
	return _grip_fix

static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and a.size() == 3 else Vector3.ZERO

# move the hands by these (metres, camera space: x right, y up, z back) from where the grip put them; curl >= 0 sets
# how far the support hand's fingers close
# fl / fr: each finger of the left / right hand its own curl (index, middle, ring, pinky, thumb); the right hand's
# fingers otherwise keep the animation's grip
var r_curl: FingerCurl
func nudge(l: Vector3, r: Vector3, curl := -1.0, fl: Array = [], fr: Array = []) -> void:
	if is_instance_valid(guard_t):
		guard_t.position = l_tgt0 + vm2l * l
	if is_instance_valid(r_tgt):
		r_tgt.position = r_tgt0 + vm2r * r
	if curl >= 0.0 and is_instance_valid(l_curl):
		l_curl.setup(skel, "l", curl)
	if fl.size() >= 5 and is_instance_valid(l_curl):
		# (build 33) the support thumb on a pistol lies along the frame, not straight up in the air: where the audit
		# found it clear only nearly straight, it's curled round anyway (a little of it in the slide reads better
		# than a thumbs-up)
		if not l_long and float(fl[4]) < 0.75 and not Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--clipaudit")):
			fl = fl.duplicate()
			fl[4] = 0.75
		l_curl.setup_each(skel, "l", fl)
	if fr.size() >= 5:
		# (and the gun hand's thumb on a pistol round the grip, never stuck up beside the slide)
		if not l_long and not Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--clipaudit")):
			fr = fr.duplicate()
			fr[4] = maxf(float(fr[4]), 0.6)
			if fr.size() > 6:
				fr[5] = 0.0
				fr[6] = 0.0
		if r_curl == null:
			r_curl = FingerCurl.new()
			skel.add_child(r_curl)
		r_curl.setup_each(skel, "r", fr)

# (build 68) every joint of either hand set on its own (FingerCurl.setup_joints: 18 numbers a hand)
func joints(jl: Array, jr: Array) -> void:
	if jl.size() >= 15 and is_instance_valid(l_curl):
		l_curl.setup_joints(skel, "l", jl)
	if jr.size() >= 15:
		if r_curl == null:
			r_curl = FingerCurl.new()
			skel.add_child(r_curl)
		r_curl.setup_joints(skel, "r", jr)

func _arm_fade(near: float, far: float) -> void:
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		if not m.visible or m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_surface_override_material(i)
			if mat is StandardMaterial3D:
				(mat as StandardMaterial3D).distance_fade_min_distance = near
				(mat as StandardMaterial3D).distance_fade_max_distance = far

func _no_shadow(n: Node) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# a gun: fit turns the model so its muzzle points down -Z at real size (from the WebView build's GUNFIT table)
var sight_shift := Vector3.ZERO
var sight_pitch := 0.0
var hip_lift := 0.0
var barrel_reach := 0.0

# Frame the whole assembly once from the fitted mesh, before recoil or reload.
func _framing() -> void:
	var bounds := Transform3D(fit_b, Vector3.ZERO) * gun_bb
	var level := m0.basis.inverse()
	var top := level * m0.origin + Vector3(bounds.get_center().x, bounds.end.y, bounds.end.z)
	sight_pitch = level.get_euler().x
	sight_shift = Vector3(-top.x, -top.y - 0.018, 0.0)
	barrel_reach = maxf(0.2, -(m0 * (gun.transform * muzzle.position)).z)
	var palm := m0 * (ik_tgt.transform * PALM_L if l_long else r_tgt.transform * PALM_R)
	var high := (m0 * bounds).end.y
	hip_lift = clampf(0.37 * palm.z - palm.y, 0.0, clampf(-0.04 - high, 0.0, 0.075))

func cancel_reload() -> void:
	if rl_tw and rl_tw.is_valid():
		rl_tw.kill()
		_rl_end()
	rl_tw = null

func setup(gun_scene: PackedScene, fit: Basis, gf: Dictionary = {}) -> void:
	_make_rig()
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.0, true)
	var id := String(gf.get("id", Game.weapon))
	hold_glb = String(gf.get("glb", ""))
	hold = holds().get(hold_glb, {})
	l_long = not gf.get("pistol", false)
	fit_b = fit
	gf0 = gf
	idle_anim = "Pistol_Aim_Neutral"
	attack_anim = "Pistol_Shoot"
	_place()
	rotation = Vector3.ZERO
	# the aiming pose leaves the shoulders well behind the eye: the body comes forward under it (none of it but the
	# arms is drawn), so the arms reach the gun with their elbows bent
	rig.position += Vector3(0.0, -0.02, -0.17)
	base_pos = rig.position
	kick = Node3D.new()
	kick.name = "Kick"
	add_child(kick)
	mount = Node3D.new()
	mount.name = "Mount"
	kick.add_child(mount)
	gun = gun_scene.instantiate() as Node3D
	mount.add_child(gun)
	gun.transform = Transform3D(fit, Vector3.ZERO)
	GunPaint.apply(gun, gf)
	GunMods.attach(gun, fit, id)
	_no_shadow(gun)
	# the muzzle is the front of the model's bounds along its own forward axis, near the top
	var bb := Humanoid.gun_bounds(gun)
	gun_bb = bb
	muzzle = Node3D.new()
	var fwd := (fit.inverse() * Vector3(0, 0, -1)).normalized()
	var c := bb.get_center()
	var top := bb.end.y - bb.size.y * 0.18
	if absf(fwd.x) > 0.7:
		muzzle.position = Vector3(bb.end.x if fwd.x > 0 else bb.position.x, top, c.z)
	elif absf(fwd.z) > 0.7:
		muzzle.position = Vector3(c.x, top, bb.end.z if fwd.z > 0 else bb.position.z)
	else:
		muzzle.position = c
	muzzle.scale = Vector3.ONE / maxf(0.001, fit.get_scale().x)
	gun.add_child(muzzle)
	mount.transform = _frame(gun.transform * muzzle.position)
	m0 = mount.transform
	_hands()
	_framing()
	_find_parts()
	# (build 106) its edges turned, its grip chequered under the palm (only the look of it: nothing moves)
	GunPaint.dress(gun, hold_glb, r_tgt.global_transform * Vector3(-0.03, 0.075, 0.0) if r_tgt != null and is_inside_tree() else null)
	state = "aim"

# melee: a blade or club (or a bare fist) held out in front, right hand pinned to the handle with IK. The weapon and the
# hand share a pivot at the grip, so a swing (or a jab) moves both together.
var melee_kind := ""
var melee_m0 := Transform3D.IDENTITY
var melee_off := Transform3D.IDENTITY
var melee_holder: Node3D
var melee_hand := -1
var fist_l: Node3D
var fist_r: Node3D
var jab_left := false

func setup_melee(armed: bool, id: String) -> void:
	_make_rig()
	can_reload = false
	idle_anim = "Pistol_Aim_Neutral"
	attack_anim = "Pistol_Aim_Neutral"
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.0, true)
	_place()
	rotation = Vector3.ZERO
	# the aiming pose leaves the shoulders behind the eye; bring the body forward so the arm reaches out in front
	rig.position += Vector3(0.0, 0.02, -0.2)
	base_pos = rig.position
	skel.force_update_all_bone_transforms()
	var sk := Transform3D.IDENTITY
	var n: Node = skel
	while n != rig and n is Node3D:
		sk = (n as Node3D).transform * sk
		n = n.get_parent()
	var vm_from_sk: Transform3D = rig.transform * sk
	var sk_from_vm := vm_from_sk.affine_inverse()
	melee_kind = id if armed and id != "" and id != "fists" else "fist"
	var two: bool = id in ["sledge", "bat"] or bool(Game.item(id).get("two", false))
	# (build 66) a one-handed blade or club held where the fist shows at the bottom of the view (it was held 6 cm lower,
	# out of sight, so a knife or a pipe hung there with no hand on it: Ian, "melee ... grip")
	var grip_vm := Vector3(0.19, -0.185, -0.37) if not two else Vector3(0.16, -0.3, -0.44)
	if melee_kind == "fist":
		grip_vm = Vector3(0.15, -0.19, -0.36)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--curl="):
			var c := a.trim_prefix("--curl=").split(",")
			FingerCurl.AXIS = Vector3(float(c[0]), float(c[1]), float(c[2]))
	kick = Node3D.new()
	skel.add_child(kick)
	mount = Node3D.new()
	kick.add_child(mount)
	mount.transform = sk_from_vm * Transform3D(Basis(), grip_vm)
	melee_m0 = mount.transform
	k_back = sk_from_vm.basis * Vector3(0, 0, 1)
	k_up = sk_from_vm.basis * Vector3(0, 1, 0)
	k_right = sk_from_vm.basis * Vector3(1, 0, 0)
	var to_mount := func(x_vm: Transform3D) -> Transform3D:
		var w: Transform3D = sk_from_vm * x_vm
		return mount.transform.affine_inverse() * Transform3D(w.basis.orthonormalized(), w.origin)
	# the fist round the handle: same hand pose as a pistol grip (fingers along +Y, thumb +Z, palm -X)
	var hy := Vector3(-0.22, 0.1, -1.0).normalized()
	var hx := Vector3(1.0, 0.0, -0.15)
	hx = (hx - hy * hx.dot(hy)).normalized()
	var hand_vm := Basis(hx, hy, hx.cross(hy).normalized())
	# (build 37) a handle is held in a hammer grip: the fingers across it and closed round it, the thumb up along it
	# (they pointed along the pipe before, the index sticking out up it, and never closed)
	var up := Vector3(0.05, 0.78, -0.62).normalized() if not two else Vector3(-0.25, 0.62, -0.75).normalized()
	if melee_kind != "fist":
		var hy2 := (hy - up * hy.dot(up)).normalized()
		hand_vm = Basis(hy2.cross(up).normalized(), hy2, up)
		_m_up = up
		_m_f0 = hy2
	_m_svm = sk_from_vm
	var rt := Node3D.new()
	mount.add_child(rt)
	rt.transform = to_mount.call(Transform3D(hand_vm, grip_vm - hand_vm * Vector3(-0.03, 0.065, 0.0)))
	if melee_kind != "fist":
		var fcr := FingerCurl.new()
		skel.add_child(fcr)
		fcr.setup(skel, "r", float(_arg("mcurl", "1.3")))
		r_curl = fcr
	var ikr := ArmIK.new()
	skel.add_child(ikr)
	ikr.setup(skel, "r", rt)
	ikr.pin_rotation = true
	var lt := Node3D.new()
	var ikl := ArmIK.new()
	if melee_kind == "fist":
		# bare hands: both fists up in a guard, knuckles forward
		mount.add_child(lt)
		var lfy := Vector3(0.22, 0.1, -1.0).normalized()
		var lfx := Vector3(-1.0, 0.0, -0.15)
		lfx = (lfx - lfy * lfx.dot(lfy)).normalized()
		# turned half a turn about the fingers so it mirrors the right fist (it showed its palm before)
		var lhand := Basis(lfy, PI) * Basis(lfx, lfy, lfx.cross(lfy).normalized())
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--lrot="):
				lhand = Basis(lfy, float(a.trim_prefix("--lrot="))) * lhand
		var lgrip := Vector3(-grip_vm.x + 0.02, grip_vm.y + 0.02, grip_vm.z - 0.03)
		lt.transform = to_mount.call(Transform3D(lhand, lgrip - lhand * Vector3(-0.03, 0.065, 0.0)))
		ikl.pin_rotation = true
		fist_l = lt
		fist_r = rt
		for side in ["r", "l"]:
			var fc := FingerCurl.new()
			skel.add_child(fc)
			fc.setup(skel, side)
	elif not two:
		skel.add_child(lt)
		lt.position = sk_from_vm * Vector3(-0.3, -0.75, -0.05)
	skel.add_child(ikl)
	ikl.setup(skel, "l", lt)
	# the weapon, built along +Y (handle at the origin) and turned so it rises up and forward out of the fist
	var w := _melee_mesh(melee_kind)
	var side := Vector3(1, 0, 0)
	side = (side - up * side.dot(up)).normalized()
	var wb := Basis(side, up, side.cross(up).normalized())
	var holder := Node3D.new()
	mount.add_child(holder)
	holder.transform = to_mount.call(Transform3D(wb, grip_vm))
	holder.add_child(w)
	_no_shadow(holder)
	if two and melee_kind != "fist":
		# a long handle takes both hands (build 22): the left a forearm's length up the haft from the right, closed
		# round it in a fist (build 24: it hung open beside the handle), its elbow down
		holder.add_child(lt)
		var lfy := Vector3(0.22, 0.1, -1.0).normalized()
		var lfx := Vector3(-1.0, 0.0, -0.15)
		lfx = (lfx - lfy * lfx.dot(lfy)).normalized()
		var lhand := Basis(lfy, PI) * Basis(lfx, lfy, lfx.cross(lfy).normalized())
		var lb_mount: Basis = to_mount.call(Transform3D(lhand, Vector3.ZERO)).basis
		lt.basis = (holder.transform.basis.orthonormalized().inverse() * lb_mount).orthonormalized()
		lt.position = Vector3(0.0, 0.3, 0.0) - lt.basis * Vector3(-0.03, 0.065, 0.0)
		melee_holder_b = holder.transform.basis
		ikl.pin_rotation = true
		ikl.use_pole = true
		ikl.pole = sk_from_vm * Vector3(-0.3, -0.8, -0.1)
		ikr.use_pole = true
		ikr.pole = sk_from_vm * Vector3(0.45, -0.75, 0.1)
		var fcl := FingerCurl.new()
		skel.add_child(fcl)
		fcl.setup(skel, "l", 1.35)
		l_curl = fcl
		melee_lt = lt
		melee_l0 = lt.position
	# keep the weapon in the fist wherever the arm actually ends up
	melee_off = rt.transform.affine_inverse() * holder.transform
	melee_holder = holder
	melee_hand = skel.find_bone("hand_r")
	skel.skeleton_updated.connect(_follow_hand)
	# (build 68) the fit --gripsolve found for this weapon: the handle's place in the hand and every finger joint
	var mfx: Dictionary = grip_fix().get(MeleeKit.fit(melee_kind), {})
	# (build 106) held in one hand: the handle runs through the hollow of the fist, closed to fit it. The old fits had
	# moved each handle out of the hand until nothing touched: a knife rested on the knuckles
	if MeleeKit.THICK.has(melee_kind):
		mfx = {}
		var H := MeleeKit.hold(skel, "r", float(MeleeKit.THICK[melee_kind]))
		r_curl.setup(skel, "r", H[0])
		melee_off = H[1]
	if mfx.has("m"):
		melee_adj = _v3(mfx.m)
	if mfx.has("mlo") and two:
		melee_lorient(float(mfx.mlo[0]), float(mfx.mlo[1]))
	if mfx.has("ml") and two:
		melee_lnudge(_v3(mfx.ml))
	if mfx.has("jl") or mfx.has("jr"):
		joints(mfx.get("jl", []) if two else [], mfx.get("jr", []))
	gun = holder
	muzzle = Node3D.new()
	holder.add_child(muzzle)
	muzzle.position = Vector3(0, 0.3, 0)
	state = "aim"

func _melee_mesh(k: String) -> Node3D:
	var root := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.72, 0.74, 0.77)
	metal.metallic = 0.8
	metal.roughness = 0.3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.1, 0.09)
	dark.roughness = 0.8
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.5, 0.36, 0.22)
	wood.roughness = 0.75
	var part := func(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		root.add_child(mi)
	var bx := func(x: float, y: float, z: float) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = Vector3(x, y, z)
		return b
	var cy := func(r0: float, r1: float, h: float) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = r0
		c.bottom_radius = r1
		c.height = h
		c.radial_segments = 10
		return c
	var it := Game.item(k)
	if MeleeKit.has(k):
		# (build 106) made for it: scripts/melee_kit.gd
		var mk := MeshInstance3D.new()
		mk.mesh = MeleeKit.mesh(k)
		if k == "piston_fist":
			mk.rotation.y = PI      # (its rams look the way the knuckles do)
		root.add_child(mk)
		return root
	if it.has("mglb"):
		# a modelled tool or blade (built along +Y with the handle at the origin), held a hand's width up the handle
		var w := (load("res://guns/" + String(it.mglb) + ".glb") as PackedScene).instantiate() as Node3D
		var ms := float(it.get("ms", 1.0))
		w.scale = Vector3.ONE * ms
		# held near the end of the haft: nothing reaching back past the fist into your face (build 22: an axe's handle
		# ran back under the camera, a hand's width of it filling the bottom of the screen)
		w.position.y = -0.05 * ms * (0.4 if ms < 1.5 else 0.12)
		# (build 66) worn in the weapon's own space: the world's weathering (laid out by where a thing stands) slid
		# over a blade or haft as you walked, and its chipped spots, meant for a wall seen from metres off, came out as
		# black blotches across a head held at arm's length
		GunPaint.tool(w)
		root.add_child(w)
		return root
	match k:
		"lead_pipe":
			var pm := StandardMaterial3D.new()
			pm.albedo_color = Color(0.36, 0.37, 0.38)
			pm.metallic = 0.25
			pm.roughness = 0.55
			part.call(cy.call(0.016, 0.016, 0.62), pm, Vector3(0, 0.24, 0))
			part.call(cy.call(0.024, 0.024, 0.06), pm, Vector3(0, 0.54, 0))
			part.call(bx.call(0.032, 0.09, 0.032), dark, Vector3(0, 0.0, 0))
		"combat_knife", "knife":
			part.call(bx.call(0.026, 0.12, 0.032), dark, Vector3(0, 0.0, 0))
			part.call(bx.call(0.03, 0.012, 0.075), metal, Vector3(0, 0.066, 0.006))
			part.call(bx.call(0.006, 0.15, 0.03), metal, Vector3(0, 0.147, 0.004))
			var tip := PrismMesh.new()
			tip.size = Vector3(0.03, 0.045, 0.006)
			part.call(tip, metal, Vector3(0, 0.244, 0.004), Vector3(0, PI / 2, 0))
		"machete":
			part.call(bx.call(0.03, 0.13, 0.035), dark, Vector3.ZERO)
			part.call(bx.call(0.005, 0.42, 0.055), metal, Vector3(0, 0.275, 0.01))
			part.call(bx.call(0.005, 0.06, 0.07), metal, Vector3(0, 0.47, 0.018))
		"bat":
			part.call(cy.call(0.045, 0.02, 0.8), wood, Vector3(0, 0.3, 0))
		"sledge":
			part.call(cy.call(0.018, 0.018, 0.78), wood, Vector3(0, 0.3, 0))
			part.call(bx.call(0.09, 0.09, 0.2), dark, Vector3(0, 0.68, 0))
		"piston_fist":
			part.call(bx.call(0.1, 0.08, 0.12), dark, Vector3(0, 0.02, -0.02))
			part.call(cy.call(0.02, 0.02, 0.16), metal, Vector3(0.04, 0.02, 0.0), Vector3(PI / 2, 0, 0))
		_:
			pass
	return root

func _melee_swing() -> void:
	if kick_tw:
		kick_tw.kill()
	mount.transform = melee_m0
	var B0 := melee_m0.basis
	var O0 := melee_m0.origin
	var pose := func(rx: float, rz: float, off: Vector3) -> Transform3D:
		# rotations about camera-space axes, offsets in camera space
		var r := Basis(Vector3(1, 0, 0), rx) * Basis(Vector3(0, 0, 1), rz)
		return Transform3D(B0 * r, O0 + B0 * off)
	kick_tw = create_tween()
	if melee_kind == "fist" and fist_l:
		# jab, alternating hands: the punching fist drives forward and in, then snaps back
		jab_left = not jab_left
		var f: Node3D = fist_l if jab_left else fist_r
		var p0 := f.position
		var fwd := (mount.transform.basis.inverse() * k_back).normalized() * -1.0
		var inward := (mount.transform.basis.inverse() * k_right).normalized() * (0.06 if jab_left else -0.06)
		kick_tw.tween_property(f, "position", p0 + fwd * 0.2 + inward, 0.07).set_ease(Tween.EASE_OUT)
		kick_tw.tween_property(f, "position", p0, 0.16).set_trans(Tween.TRANS_QUAD)
		return
	if melee_kind == "fist" or melee_kind == "piston_fist":
		kick_tw.tween_property(mount, "transform", pose.call(-0.25, 0.0, Vector3(-0.1, 0.06, -0.22)), 0.07).set_ease(Tween.EASE_OUT)
		kick_tw.tween_property(mount, "transform", melee_m0, 0.18).set_trans(Tween.TRANS_QUAD)
		return
	# a backhand slash: wind up high and right, cut down and across to the left, come back
	kick_tw.tween_property(mount, "transform", pose.call(0.5, -0.5, Vector3(0.06, 0.1, 0.04)), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	kick_tw.tween_property(mount, "transform", pose.call(-0.9, 0.9, Vector3(-0.2, -0.06, -0.12)), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	kick_tw.tween_property(mount, "transform", melee_m0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

var kick_tw: Tween

func shoot() -> void:
	if melee_kind != "":
		_melee_swing()
		return
	if kick == null:
		ap.play(attack_anim, 0.03)
		ap.seek(0.0, true)
		state = "shoot"
		return
	# kick back and up, then settle
	if kick_tw:
		kick_tw.kill()
	kick.position = Vector3.ZERO
	kick_tw = create_tween()
	kick_tw.tween_property(kick, "position", k_back * 0.045 + k_up * 0.012, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	kick_tw.tween_property(kick, "position", Vector3.ZERO, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

var grip_g := Vector3.ZERO     # (build 35) the grip, in the gun's own space
var gun_bb := AABB()
var rl_tw: Tween
var rl_m0 := Transform3D()
var m0 := Transform3D()        # (build 72) where the mount sits
var l_rest := Transform3D()    # the support hand's target on the gun
var rl_kind := ""
var rl_prop: MeshInstance3D    # what the support hand brings: a magazine, a shell, a cell
var rl_n := 1
var rl_axis := Vector3(0, 0, -1)
var rl_way: Array = []         # (build 72) [time, the support hand's target (mount space), curl, prop shown, seat]
var rl_q := Vector3.ZERO       # where the round goes in (mount space)
# (build 72) a magazine (or a pump) that is a part of the gun's own model, moved by the hand in a reload: a node of
# its own (the blaster kit's) or a bone of the gun's skeleton (the Quaternius guns')
var mag_node: Node3D
var mag_rest := Transform3D()
var mag_skel: Skeleton3D
var mag_bone := -1
var pump_skel: Skeleton3D
var pump_bone := -1

func _find_parts() -> void:
	for n in gun.find_children("*", "Skeleton3D", true, false):
		var s := n as Skeleton3D
		var b := s.find_bone("Magazine")
		if b >= 0 and mag_bone < 0:
			mag_skel = s
			mag_bone = b
		var pb := s.find_bone("Pump")
		if pb >= 0 and pump_bone < 0:
			pump_skel = s
			pump_bone = pb
	if mag_bone < 0:
		for n in gun.find_children("*", "Node3D", true, false):
			if String(n.name).to_lower() == "magazine" and n != gun:
				mag_node = n as Node3D
				mag_rest = mag_node.transform
				break
	if mag_bone < 0 and mag_node == null:
		_split_mag()

# (build 72) a magazine that is only a part of the gun's one mesh (most of the low-poly kits'): the mesh's connected
# pieces nearest the points holds.json "mp" gives (the gun's fitted frame, tools/hold/mags.py) cut out into a mesh of
# their own, so the reload takes out the gun's own magazine and puts it back instead of bringing a second one up
# beside it. Which triangles are the magazine's is worked out once per model.
static var _mag_cut := {}
var hold_glb := ""
func _split_mag() -> void:
	var mp: Array = hold.get("mp", [])
	if mp.is_empty():
		return
	# the mesh (of the model's own, not a mod's) with the triangle nearest the first point
	var best_d := INF
	var mi: MeshInstance3D
	for n in gun.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or not (m.mesh is ArrayMesh):
			continue
		var xf := _in_mount(m)
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var nt := ix.size() / 3 if ix.size() > 0 else v.size() / 3
			var p0 := Vector3(float(mp[0][0]), float(mp[0][1]), float(mp[0][2]))
			for t in nt:
				var i0 := ix[t * 3] if ix.size() > 0 else t * 3
				var i1 := ix[t * 3 + 1] if ix.size() > 0 else t * 3 + 1
				var i2 := ix[t * 3 + 2] if ix.size() > 0 else t * 3 + 2
				var d := (xf * ((v[i0] + v[i1] + v[i2]) / 3.0)).distance_squared_to(p0)
				if d < best_d:
					best_d = d
					mi = m
	if mi == null or best_d > 0.0001:
		return
	var key := hold_glb + ":" + str(mi.mesh.get_rid())
	var cut: Array = _mag_cut.get(key, [])
	if cut.is_empty():
		cut = _mag_find(mi, mp)
		_mag_cut[key] = cut
	if cut.is_empty():
		return
	# the gun's mesh without the magazine (every surface kept, so its paint stays on the same surfaces), and the
	# magazine's own, painted as the gun is
	var src: ArrayMesh = mi.mesh
	var rest := ArrayMesh.new()
	var mag := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var keep: PackedInt32Array = cut[s][0]
		var take: PackedInt32Array = cut[s][1]
		var ar := a.duplicate()
		ar[Mesh.ARRAY_INDEX] = keep if keep.size() > 0 else PackedInt32Array([0, 0, 0])
		rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		rest.surface_set_material(s, src.surface_get_material(s))
		if take.size() > 0:
			var am := a.duplicate()
			am[Mesh.ARRAY_INDEX] = take
			mag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, am)
			mag.surface_set_material(mag.get_surface_count() - 1, mi.get_active_material(s))
	if mag.get_surface_count() == 0:
		return
	mi.mesh = rest
	var mn := MeshInstance3D.new()
	mn.name = "magazine"
	mn.mesh = mag
	mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.get_parent().add_child(mn)
	mn.transform = mi.transform
	mag_node = mn
	mag_rest = mn.transform

# per surface [the triangles kept, the magazine's] as index lists: the triangles joined (by shared corners, welded by
# place) to those nearest each point
func _mag_find(mi: MeshInstance3D, mp: Array) -> Array:
	var xf := _in_mount(mi)
	var mesh: ArrayMesh = mi.mesh
	var weld := {}
	var parent: Array[int] = []
	var tris := []      # per surface: [corner ids (welded), indices]
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if ix.is_empty():
			ix.resize(v.size())
			for i in v.size():
				ix[i] = i
		var vid := PackedInt32Array()
		vid.resize(v.size())
		for i in v.size():
			var k := Vector3i(roundi(v[i].x * 100000.0), roundi(v[i].y * 100000.0), roundi(v[i].z * 100000.0))
			if not weld.has(k):
				weld[k] = parent.size()
				parent.append(parent.size())
			vid[i] = int(weld[k])
		tris.append([vid, ix, v])
	for st in tris:
		var vid: PackedInt32Array = st[0]
		var ix: PackedInt32Array = st[1]
		for t in ix.size() / 3:
			var r0 := _uf(parent, vid[ix[t * 3]])
			for c in [1, 2]:
				var r1 := _uf(parent, vid[ix[t * 3 + c]])
				if r1 != r0:
					parent[r1] = r0
	# the pieces: the one each point lies nearest
	var pick := {}
	for q in mp:
		var p := Vector3(float(q[0]), float(q[1]), float(q[2]))
		var bd := INF
		var br := -1
		for st in tris:
			var vid: PackedInt32Array = st[0]
			var ix: PackedInt32Array = st[1]
			var v: PackedVector3Array = st[2]
			for t in ix.size() / 3:
				var d := (xf * ((v[ix[t * 3]] + v[ix[t * 3 + 1]] + v[ix[t * 3 + 2]]) / 3.0)).distance_squared_to(p)
				if d < bd:
					bd = d
					br = _uf(parent, vid[ix[t * 3]])
		if br >= 0 and bd < 0.0001:
			pick[br] = true
	if pick.is_empty():
		return []
	var out := []
	for st in tris:
		var vid: PackedInt32Array = st[0]
		var ix: PackedInt32Array = st[1]
		var keep := PackedInt32Array()
		var take := PackedInt32Array()
		for t in ix.size() / 3:
			if pick.has(_uf(parent, vid[ix[t * 3]])):
				take.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
			else:
				keep.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
		out.append([keep, take])
	return out

static func _uf(parent: Array[int], x: int) -> int:
	var r := x
	while parent[r] != r:
		r = parent[r]
	while parent[x] != r:
		var nx := parent[x]
		parent[x] = r
		x = nx
	return r

# a node's (or the gun's) transform in the mount's space
func _in_mount(n: Node) -> Transform3D:
	var x := Transform3D.IDENTITY
	var p: Node = n
	while p != mount and p is Node3D:
		x = (p as Node3D).transform * x
		p = p.get_parent()
	return x

# the gun's own magazine moved by d (mount space), or hidden
func _mag_move(d: Vector3, shown: bool) -> void:
	if mag_node:
		var pm := _in_mount(mag_node.get_parent())
		var r := pm * mag_rest
		mag_node.transform = pm.affine_inverse() * Transform3D(r.basis, r.origin + d)
		mag_node.visible = shown
	elif mag_skel and mag_bone >= 0:
		_bone_move(mag_skel, mag_bone, d)
		mag_skel.set_bone_pose_scale(mag_bone, Vector3.ONE if shown else Vector3.ONE * 0.001)

func _bone_move(s: Skeleton3D, b: int, d: Vector3) -> void:
	var sm := _in_mount(s)
	var rest := s.get_bone_rest(b)
	var par := s.get_bone_parent(b)
	var pg: Transform3D = s.get_bone_global_rest(par) if par >= 0 else Transform3D.IDENTITY
	var dl: Vector3 = (pg.basis.inverse() * (sm.basis.inverse() * d))
	s.set_bone_pose_position(b, rest.origin + dl)

# (build 72) a reload as it's done: the gun canted a little toward the support hand, which leaves the handguard, goes
# down to the belt, comes back with a full magazine (a shell, a cell, a speed loader, a rocket) and seats it from below
# where the gun takes it (data/holds.json "m", read off each model), heels it home and goes back to its place on the
# handguard; a shotgun is fed shell by shell and pumped. The gun hand never leaves the grip: both hands' targets ride
# the mount, and the support hand's way there and back stays clear of the gun (below it and to the left). (Build 35's
# reload moved the support hand's target in straight lines through the gun and the gun hand slid on the grip.)
func reload(dur: float) -> void:
	if not can_reload:
		return
	if kick == null:
		var a := ap.get_animation("Pistol_Reload")
		ap.play("Pistol_Reload", 0.1, a.length / dur)
		state = "reload"
		return
	if kick_tw:
		kick_tw.kill()
		kick.position = Vector3.ZERO
	cancel_reload()
	rl_m0 = m0
	var it := Game.item(Game.weapon)
	var ammo := String(it.get("ammo", ""))
	var mk: Array = hold.get("m", [])
	rl_kind = String(mk[0]) if mk.size() >= 3 else ("shells" if ammo == "shells" else ("cell" if ammo == "cell" else "mag"))
	rl_q = Vector3(float(hold.get("xc", 0.0)), float(mk[2]) / 100.0, -float(mk[1]) / 100.0) if mk.size() >= 3 else (l_rest * PALM_L + Vector3(0, -0.04, 0.12))
	rl_n = clampi(Game.mag_size - Game.mag, 1, 4) if rl_kind == "shells" else 1
	if rl_prop == null:
		rl_prop = MeshInstance3D.new()
		rl_prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rl_prop)
	var pk := rl_kind
	if pk in ["break", "shells"]:
		pk = "shells"
	elif pk in ["drum", "rocket"]:
		pk = "mag"
	rl_prop.material_override = null
	rl_prop.mesh = _rl_mesh(pk, ammo)
	rl_prop.visible = false
	rl_way = _rl_path()
	rl_grab = Vector3.INF
	for wp in rl_way:
		if int(wp[5]) == 1:
			rl_grab = (wp[1] as Transform3D) * PALM_L
			break
	rl_tw = create_tween()
	rl_tw.tween_method(_rl, 0.0, 1.0, dur)
	rl_tw.tween_callback(_rl_end)

# the support hand's target with its palm's middle at q (mount space), turned as b
func _palm_at(q: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, q - b * PALM_L)

# the support hand's way through a reload: [time, target, curl, prop shown, seated, the gun's own magazine: 0 in it,
# 1 in the hand, 2 gone]
func _rl_path() -> Array:
	var rest := l_rest
	var pr: Vector3 = rest * PALM_L
	var q := rl_q
	# palm up under whatever it brings, thumb toward the muzzle: the support hand's own turn on a handguard, a set one
	# for a hand that holds a foregrip or a handle or cups the gun hand (turned as it holds those, the back of the
	# hand came up into the gun under the magazine well)
	var s_kind := String(hold.get("s", "under"))
	var b_up := rest.basis if s_kind in ["under", "pump"] else Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)).rotated(Vector3(0, 0, -1), -0.35)
	# low enough to pass under the magazine and the gun hand
	var low := minf(q.y, pr.y) - 0.13
	# (the palm backs off the gun the way that's clear as the hand opens, and closes on it only as it gets back)
	var lv: Array = hold.get("leave", [])
	var away := Transform3D(rest.basis, rest.origin + (Vector3(float(lv[0]), float(lv[1]), float(lv[2])) * 0.06 if lv.size() >= 3 else -rest.basis.x * 0.035))
	# (per gun, where the way down from the gun went through its magazine or fore-end: holds.json "rl_off", the
	# palm's first move off [x, y, z], and "rl_ddx", how far left it goes down; HoldTool.paths tries them in the game)
	var o3: Array = hold.get("rl_off", [-0.18, 0.06, 0.0] if s_kind == "over" else [-0.05, -0.12, 0.0])
	var ddx := float(hold.get("rl_ddx", -0.17 if s_kind == "over" else -0.05))
	# (a hand over a top handle leaves up and out to the side, not down through the gun)
	var off := _palm_at(pr + Vector3(float(o3[0]), float(o3[1]), float(o3[2])), rest.basis)
	var down := _palm_at(Vector3(pr.x + ddx, low, pr.z), b_up)
	var belt := _palm_at(q + Vector3(-0.2, -0.34, 0.12), b_up)
	var own := (mag_node != null or mag_bone >= 0) and rl_kind in ["mag", "cell", "drum"]
	# (how the hand comes off its hold, holds.json "leave"[4]: 0 opening as it backs off, 1 opening where it is and
	# then backing off, 2 backing off as it holds and then opening; and back on the same way round)
	var lm := int(lv[4]) if lv.size() >= 5 else 0
	var w: Array = []
	w.append([0.0, rest, 1.0, false, 0.0, 0])
	if lm == 1:
		w.append([0.03, rest, 1.0, false, 0.0, 0])
	elif lm == 2:
		w.append([0.04, away, 1.0, false, 0.0, 0])
	w.append([0.06, away, 1.0, false, 0.0, 0])
	w.append([0.11, off, 0.45, false, 0.0, 0])
	w.append([0.16, down, 0.45, false, 0.0, 0])
	match rl_kind:
		"shells":
			var below_q := _palm_at(Vector3(q.x - 0.01, q.y - 0.11, q.z), b_up)
			var at_q := _palm_at(q + Vector3(0.0, -0.045, 0.0), b_up)
			var span := 0.6 / float(rl_n)
			var t := 0.16
			for i in rl_n:
				w.append([t + span * 0.25, belt, 0.6, false, 0.0, 0])
				w.append([t + span * 0.55, below_q, 0.5, true, 0.0, 0])
				w.append([t + span * 0.8, at_q, 0.45, true, 1.0, 0])
				w.append([t + span * 0.95, below_q, 0.45, false, 0.0, 0])
				t += span
			w.append([0.76, down, 0.45, false, 0.0, 0])
			w.append([0.8, off, 0.45, false, 0.0, 0])
			w.append([0.84, away, 1.0, false, 0.0, 0])
			if lm == 2:
				w.append([0.86, away, 1.0, false, 0.0, 0])
			elif lm == 1:
				w.append([0.865, rest, 1.0, false, 0.0, 0])
			w.append([0.89, rest, 1.0, false, 0.0, 0])
			# and pumped: back along the fore-end and forward again (a pump that's a part of its own goes with it); a
			# lever gun's fore-end isn't a pump (build 72: the hand slid back along it into the receiver)
			w.append([0.94, Transform3D(rest.basis, rest.origin + (Vector3(0, 0, 0.045) if s_kind == "pump" else Vector3.ZERO)), 1.0, false, 0.0, 0])
			w.append([1.0, rest, 1.0, false, 0.0, 0])
			return w
		_:
			pass
	# a magazine (a cell, a drum, a rocket, a speed loader) from the belt up into the gun from below, or into the
	# cylinder / breech / tube from the left; a magazine that is a part of the gun's own model is pulled out first and
	# is the one that goes back in. The hand holds it by its foot, fingers half closed, not wrapped up the gun's sides
	var side := rl_kind in ["wheel", "break", "rocket"]
	var app := q + (Vector3(-0.12, -0.02, 0.0) if side else Vector3(0.0, -0.14, 0.0))
	var seat := q + (Vector3(-0.06, 0.0, 0.0) if side else Vector3(0.0, -0.03 if l_long else -0.04, 0.0))
	var b_q := b_up
	if side:
		# palm toward the gun's left side, fingers up
		b_q = Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)).rotated(Vector3(1, 0, 0), -0.4)
	# (build 102: a speed loader is held in the fingers, not on the heel of the hand: the hand comes that much lower)
	if rl_kind == "wheel":
		var dn: Vector3 = b_q * WHEEL_AT + Vector3(0.012, 0.0, 0.0)
		q -= dn
		app -= dn
		seat -= dn
	var near_q := _palm_at(q + (Vector3(-0.1, -0.02, 0) if side else Vector3(0, -0.1, 0)), b_q)
	var hc := (1.15 if rl_kind == "wheel" else 0.4) if side else 0.45
	if own:
		w.append([0.2, near_q, 0.4, false, 0.0, 0])
		w.append([0.24, _palm_at(seat, b_q), 0.4, false, 0.0, 0])
		w.append([0.27, _palm_at(seat, b_q), hc, false, 0.0, 1])
		w.append([0.34, _palm_at(app, b_q), 0.6, false, 0.0, 1])
		w.append([0.43, belt, 0.6, false, 0.0, 1])
		w.append([0.48, belt, 0.6, false, 0.0, 1])
		w.append([0.6, _palm_at(app, b_q), 0.6, false, 0.0, 1])
		w.append([0.69, _palm_at(seat, b_q), hc, false, 1.0, 1])
	else:
		w.append([0.3, belt, 0.6, false, 0.0, 0])
		var cc := 1.15 if rl_kind == "wheel" else 0.6
		w.append([0.34, belt, cc, true, 0.0, 0])
		w.append([0.5, _palm_at(app, b_q), cc, true, 0.0, 0])
		w.append([0.66, _palm_at(seat, b_q), hc, true, 1.0, 0])
	w.append([0.72, _palm_at(seat + (Vector3(0, 0.006, 0) if not side else Vector3.ZERO), b_q), hc, false, 1.0, 0])
	w.append([0.75, _palm_at(seat, b_q), 0.4, false, 0.0, 0])
	w.append([0.8, near_q, 0.4, false, 0.0, 0])
	# (from the gun's side, out further to the left before going down: holds.json "rl_out", where the way down cut
	# through a launcher's tube or a sawn-off's barrels)
	var rl_out := float(hold.get("rl_out", 0.0))
	if side and rl_out > 0.0:
		w.append([0.815, Transform3D(near_q.basis, near_q.origin + Vector3(-rl_out, -0.02, 0.0)), 0.4, false, 0.0, 0])
	w.append([0.83, down, 0.45, false, 0.0, 0])
	w.append([0.88, off, 0.45, false, 0.0, 0])
	w.append([0.93, away, 1.0, false, 0.0, 0])
	if lm == 2:
		w.append([0.95, away, 1.0, false, 0.0, 0])
	elif lm == 1:
		w.append([0.97, rest, 1.0, false, 0.0, 0])
	w.append([1.0, rest, 1.0, false, 0.0, 0])
	return w

static var _rl_cache := {}
static func _rl_mat(col: Color, metal: float, rough: float, glow := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if glow != Color.BLACK:
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = 1.6
	return m

# parts: [PrimitiveMesh, Transform3D, material] each becomes a surface of one mesh
static func _rl_build(parts: Array) -> ArrayMesh:
	var am := ArrayMesh.new()
	for pt in parts:
		var st := SurfaceTool.new()
		st.append_from(pt[0], 0, pt[1])
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, pt[2])
	return am

static func _bx(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b

static func _cy(r: float, h: float, r2 := -1.0, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r if r2 < 0.0 else r2
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

func _rl_mesh(kind: String, ammo: String) -> ArrayMesh:
	var key := kind + ":" + ammo + (":l" if l_long else "")
	if _rl_cache.has(key):
		return _rl_cache[key]
	var steel := _rl_mat(Color(0.11, 0.11, 0.12), 0.65, 0.5)
	var worn := _rl_mat(Color(0.2, 0.19, 0.18), 0.7, 0.42)
	var brass := _rl_mat(Color(0.78, 0.58, 0.3), 0.9, 0.35)
	var parts := []
	match kind:
		"shells":
			if ammo == "shells":
				parts.append([_cy(0.0095, 0.05), Transform3D(Basis(), Vector3(0, 0.008, 0)), _rl_mat(Color(0.55, 0.1, 0.08), 0.1, 0.6)])
				parts.append([_cy(0.0099, 0.016), Transform3D(Basis(), Vector3(0, -0.025, 0)), brass])
			else:
				# a rifle cartridge for the lever gun: case and bullet
				parts.append([_cy(0.0062, 0.04), Transform3D(Basis(), Vector3(0, -0.008, 0)), brass])
				parts.append([_cy(0.003, 0.016, 0.0058), Transform3D(Basis(), Vector3(0, 0.02, 0)), _rl_mat(Color(0.55, 0.35, 0.25), 0.8, 0.4)])
		"cell":
			parts.append([_cy(0.02, 0.09, -1.0, 16), Transform3D(), _rl_mat(Color(0.3, 0.33, 0.36), 0.8, 0.4)])
			parts.append([_cy(0.0205, 0.018, -1.0, 16), Transform3D(Basis(), Vector3(0, 0.015, 0)), _rl_mat(Color(0.1, 0.4, 0.6), 0.2, 0.3, Color(0.15, 0.6, 1.0))])
			parts.append([_cy(0.008, 0.012, -1.0, 10), Transform3D(Basis(), Vector3(0, 0.051, 0)), worn])
		"wheel":
			# a speed-loader: the knob and six rounds standing in it
			parts.append([_cy(0.021, 0.012, -1.0, 12), Transform3D(Basis(), Vector3(0, -0.012, 0)), steel])
			parts.append([_cy(0.008, 0.014, -1.0, 8), Transform3D(Basis(), Vector3(0, -0.025, 0)), worn])
			for i in 6:
				var a := TAU * float(i) / 6.0
				parts.append([_cy(0.0055, 0.03, -1.0, 8), Transform3D(Basis(), Vector3(cos(a) * 0.013, 0.008, sin(a) * 0.013)), brass])
		_:
			if ammo == "ammo_rocket":
				parts.append([_cy(0.03, 0.22, -1.0, 12), Transform3D(), _rl_mat(Color(0.25, 0.28, 0.18), 0.3, 0.6)])
				parts.append([_cy(0.0, 0.09, 0.03, 12), Transform3D(Basis(), Vector3(0, 0.155, 0)), _rl_mat(Color(0.3, 0.3, 0.28), 0.6, 0.5)])
			elif ammo == "ammo_rifle" and l_long:
				# curved: five ribbed segments, each turned a little further forward (-z) as it goes down
				var p := Vector3(0, 0.06, 0)
				var ang := 0.0
				for i in 5:
					var b := Basis(Vector3.RIGHT, ang)
					parts.append([_bx(Vector3(0.026, 0.034, 0.058 + float(i) * 0.002)), Transform3D(b, p), steel if i % 2 == 0 else worn])
					p += b * Vector3(0, -0.031, 0)
					ang += 0.09
				var bb := Basis(Vector3.RIGHT, ang - 0.09)
				parts.append([_bx(Vector3(0.03, 0.012, 0.07)), Transform3D(bb, p + bb * Vector3(0, 0.012, 0)), worn])
				parts.append([_cy(0.0045, 0.012), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.08, -0.008)), brass])
			elif l_long:
				# a straight stick, long, with a ridge down its face
				parts.append([_bx(Vector3(0.022, 0.18, 0.032)), Transform3D(), steel])
				parts.append([_bx(Vector3(0.024, 0.15, 0.006)), Transform3D(Basis(), Vector3(0, -0.005, -0.016)), worn])
				parts.append([_bx(Vector3(0.026, 0.01, 0.036)), Transform3D(Basis(), Vector3(0, -0.093, 0)), worn])
				parts.append([_cy(0.0042, 0.01), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.092, -0.004)), brass])
			else:
				# a pistol's: slim, raked back, with the floorplate wider than the body and a round at the lips
				var rk := Basis(Vector3.RIGHT, -0.18)
				parts.append([_bx(Vector3(0.022, 0.11, 0.032)), Transform3D(rk, Vector3.ZERO), steel])
				parts.append([_bx(Vector3(0.026, 0.012, 0.038)), Transform3D(rk, rk * Vector3(0, -0.058, 0.002)), worn])
				parts.append([_cy(0.0045, 0.012), Transform3D(rk * Basis(Vector3.RIGHT, PI * 0.5), rk * Vector3(0, 0.057, -0.004)), brass])
	var am := _rl_build(parts)
	_rl_cache[key] = am
	return am

# the support hand's target back where it lives, the gun back on its mount
func _rl_end() -> void:
	if ik_tgt and l_rest != Transform3D():
		ik_tgt.transform = l_rest
	elif ik_tgt:
		ik_tgt.position = l_tgt0
	if mount:
		mount.transform = rl_m0 if rl_m0 != Transform3D() else m0
	if rl_prop:
		rl_prop.visible = false
	if l_curl:
		l_curl.scale_k = 1.0
	_rl_hand(0.0)
	rl_open = []
	if mag_node or mag_bone >= 0:
		_mag_move(Vector3.ZERO, true)
	if pump_bone >= 0:
		_bone_move(pump_skel, pump_bone, Vector3.ZERO)
	rl_grab = Vector3.INF

# camera-space offset to the support hand's target space
func _lv(v: Vector3) -> Vector3:
	return vm2l * v

var rl_grab := Vector3.INF    # where the palm took hold of the gun's own magazine (mount space)
var rl_t := 0.0
# (the support hand away from its hold, it takes a hand of its own: fingers half bent, the thumb swung out to the
# side, level with the palm (as set on the handguard, the thumb rose into the gun over a magazine it held from below))
const RL_HAND := [0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.2, 0.2, 0.1, -1.0, 0.8, 0.0]
var rl_cupped := false
var rl_blend := -1.0
var rl_open: Array = []
# the support hand's way of opening off its hold (tools/hold/leave.py: the set whose way off stays clear of the gun)
func _open_set() -> Array:
	var jl: Array = hold.get("jl", RL_HAND)
	var lv: Array = hold.get("leave", [0.0, -1.0, 0.0, 0])
	var o: Array = []
	match int(lv[3]) if lv.size() > 3 else 0:
		1:
			o = RL_HAND.duplicate()
		2:
			for i in 15:
				o.append(float(jl[i]) * 0.3)
			o.append_array([RL_HAND[15], RL_HAND[16], float(jl[17]) if jl.size() > 17 else 0.0])
		3:
			o = jl.duplicate()
		_:
			for i in jl.size():
				o.append(float(jl[i]) * 0.3 if i < 15 else float(jl[i]))
	# (build 102) a thumb laid along the gun's side lifts off it its own way (holds.json "tho", tools/hold/thumbs.py:
	# clear all along the hand's way off): opened like the rest, it swung through the handguard for a frame
	var tho: Array = hold.get("tho", [])
	if tho.size() == 5 and o.size() >= 17:
		for i in 5:
			o[12 + i] = float(tho[i])
	return o

# the support hand's joints through a reload: the hold's, opening (as it backs off the way that's clear) into the
# reload's own hand, and back the same way
func _rl_hand(t: float) -> void:
	if l_curl == null:
		return
	var jl: Array = hold.get("jl", RL_HAND)
	if rl_open.is_empty():
		rl_open = _open_set()
	var t_back := 0.78 if rl_kind == "shells" else 0.86
	var t_home := 0.89 if rl_kind == "shells" else 1.0
	# (build 72) closing on the hold in step with the palm's last move back onto it from "away" (the waypoint at 0.84
	# or 0.93), the leave run backwards as tools/hold/leave.py checked it; closing a little after it, the fingers were
	# still half open with the palm 2 cm off and caught the drum shotgun's fore-end)
	var t_mid := 0.84 if rl_kind == "shells" else 0.93
	var lv: Array = hold.get("leave", [])
	var lm := int(lv[4]) if lv.size() >= 5 else 0
	var t_open := 0.06
	var t_open0 := 0.0
	if lm == 1:
		t_open = 0.03
	elif lm == 2:
		t_open0 = 0.04
	var t_close0 := t_mid
	var t_close1 := t_home
	if lm == 1:
		t_close0 = t_home - 0.025
	elif lm == 2:
		t_close1 = t_mid + 0.02
	var j0: Array
	var j1: Array
	var b := 0.0
	if t <= 0.0 or t >= t_home:
		j0 = jl
		j1 = jl
	elif t < 0.06:
		j0 = jl
		j1 = rl_open
		b = smoothstep(t_open0, t_open, t)
	elif t < 0.14:
		j0 = rl_open
		j1 = RL_HAND
		b = smoothstep(0.06, 0.14, t)
	elif t < t_back:
		j0 = RL_HAND
		j1 = RL_HAND
	elif t < t_mid:
		j0 = RL_HAND
		j1 = rl_open
		b = smoothstep(t_back, t_mid, t)
	else:
		j0 = rl_open
		j1 = jl
		b = smoothstep(t_close0, t_close1, t)
	var key := b + (0.0 if j0 == jl else 1.0) + (0.0 if j1 == jl else 2.0) + (4.0 if j1 == RL_HAND else 0.0)
	# On the plasma carbine the support fingers hook over the cell
	# housing. Uncurl around the lip while the thumb guides the palm.
	var release := 0.0
	if hold_glb == "bl/blaster_p" and (t < 0.04 or t > 0.95):
		var phase := t / 0.04 if t < 0.04 else (1.0 - t) / 0.05
		release = sin(PI * clampf(phase, 0.0, 1.0))
		ik_tgt.position.x += 0.002 * release
		key = 10.0 + release if release > 0.0 else key
	if absf(key - rl_blend) < 0.005:
		return
	rl_blend = key
	rl_cupped = t > 0.1 and t < t_back
	var j: Array = []
	for i in RL_HAND.size():
		j.append(lerpf(float(j0[i]) if i < j0.size() else 0.0, float(j1[i]) if i < j1.size() else 0.0, b))
	if release > 0.0:
		for idx in [1, 2, 4, 5]:
			j[idx] *= 1.0 - 0.90 * release
		# Tuck the ring finger before the wrist passes the lip. The little
		# finger follows the stock grip without opening into the housing.
		var tuck := 1.0 - (1.0 - release) * (1.0 - release)
		j[6] += 0.65 * tuck
		j[7] += 0.25 * tuck
		j[8] += 0.50 * tuck
	l_curl.setup_joints(skel, "l", j)

func _rl(t: float) -> void:
	rl_t = t
	if mount == null or ik_tgt == null or rl_way.is_empty():
		return
	# the gun canted toward the support hand, raised and brought in toward the middle of the view so the hands' work
	# shows, turned about the gun hand's palm (which never leaves the grip); then back
	# (holds.json "rl_tip": less of a turn where the gun hand's wrist went into the gun as it turned)
	var tip := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.84, 1.0, t)) * float(hold.get("rl_tip", 1.0))
	var piv: Vector3 = rl_m0 * (r_tgt.transform * PALM_R) if r_tgt else rl_m0.origin
	var ax_f: Vector3 = (rl_m0.basis * Vector3(0, 0, -1)).normalized()
	# (canted clockwise as you see it, top to the right: the left side and the magazine well turn up toward the eye and
	# down toward the support hand)
	var rot := Basis(Vector3(1, 0, 0), (0.12 if l_long else 0.18) * tip) * Basis(ax_f, 0.42 * tip)
	var tipped := Transform3D(rot, piv - rot * piv) * rl_m0
	var qc: Vector3 = tipped * rl_q
	var kk := tan(deg_to_rad(29.0))
	var dq := -qc.z
	var tgt := Vector3(0.22 * kk * dq, -0.55 * kk * dq, qc.z)
	tipped.origin += (tgt - qc).limit_length(0.09) * tip
	mount.transform = tipped
	# where the support hand is: between the two waypoints either side of t
	var i := 0
	while i < rl_way.size() - 2 and float(rl_way[i + 1][0]) <= t:
		i += 1
	var a: Array = rl_way[i]
	var b: Array = rl_way[mini(i + 1, rl_way.size() - 1)]
	var span := maxf(1e-4, float(b[0]) - float(a[0]))
	var k := smoothstep(0.0, 1.0, clampf((t - float(a[0])) / span, 0.0, 1.0))
	ik_tgt.transform = (a[1] as Transform3D).interpolate_with(b[1] as Transform3D, k)
	if l_curl:
		l_curl.scale_k = lerpf(float(a[2]), float(b[2]), k)
	_rl_hand(t)
	var palm_m: Vector3 = ik_tgt.transform * PALM_L
	# the gun's own magazine: in the gun, in the hand (carried as the palm moves from where it took hold), or gone
	# (build 72: held from where the palm is at the waypoint that takes hold of it, rl_grab, set with the way; it had
	# been caught from the palm in the first frame after, a frame's travel late, which at a phone's frame rate left
	# the magazine centimetres from the hand)
	var ms := int(a[5]) if int(b[5]) == int(a[5]) else 0
	if mag_node or mag_bone >= 0:
		if ms == 1:
			_mag_move(palm_m - rl_grab, true)
		else:
			_mag_move(Vector3.ZERO, true)
	# a pump that's a part of its own rides back with the hand
	if pump_bone >= 0 and rl_kind == "shells":
		var back := clampf((palm_m - l_rest * PALM_L).z, 0.0, 0.05) if t > 0.86 else 0.0
		_bone_move(pump_skel, pump_bone, Vector3(0, 0, back))
	# the heel of the hand slapping a magazine home: a jolt through the gun
	if float(a[4]) < 0.5 and float(b[4]) >= 0.5 and k > 0.85:
		mount.transform.origin += Vector3(0, 0.01, 0) * (k - 0.85) / 0.15
	# what the hand brings (when the gun's own magazine isn't the one) rides in its palm, upright in the gun's frame;
	# it goes into the gun as it's seated
	var on: bool = bool(a[3]) and (bool(b[3]) or k < 0.5)
	rl_prop.visible = on
	if on:
		# (in the viewmodel's own space: the view's squeeze (player.gd) applies to it as to the gun)
		var km: Transform3D = kick.transform * mount.transform
		if rl_kind == "wheel":
			palm_m = ik_tgt.transform * (PALM_L + WHEEL_AT)
		var palm: Vector3 = km * palm_m
		var gb: Basis = km.basis.orthonormalized()
		var lift := 0.05 if rl_kind in ["mag", "cell", "drum"] else 0.02
		rl_prop.transform = Transform3D(gb, palm + gb * Vector3(0, lift, 0))

var dbg_t := 0
var ik_tgt: Node3D
# runs once the skeleton has its final (IK-adjusted) pose for the frame
func _follow_hand() -> void:
	if melee_holder and melee_hand >= 0:
		# hand pose in the mount's space, then the weapon at its fixed offset from it
		var hb: Transform3D = skel.get_bone_global_pose(melee_hand)
		var in_mount: Transform3D = (kick.transform * mount.transform).affine_inverse() * hb
		# (build 68) the handle moved in the hand (grip_fix's "m", found by --gripsolve): into the curl of the fingers
		melee_holder.transform = in_mount * Transform3D(Basis(), melee_adj) * melee_off

var melee_adj := Vector3.ZERO
func melee_nudge(adj: Vector3) -> void:
	melee_adj = adj

# (build 68) the left hand on a two-handed haft moved along and round it (grip_fix's "ml", in the weapon's space)
var melee_lt: Node3D
var melee_l0 := Vector3.ZERO
var melee_lv := Vector3.ZERO
func melee_lnudge(v: Vector3) -> void:
	melee_lv = v
	if is_instance_valid(melee_lt):
		melee_lt.position = melee_l0 + v

# (build 70) the left hand turned to hold the haft as the right does, along the tunnel of its fist: its thumb up the
# haft (s 1) or down it (s -1), its fingers round it at angle a (radians about the haft from where the right's point).
# It was set as the bare-fist guard, turned across the haft, so no place on it let the fingers close round it. (The
# left hand's basis is the right's mirrored and turned half about its fingers: see the fist guard's.)
var _m_svm := Transform3D.IDENTITY
var _m_up := Vector3.UP
var _m_f0 := Vector3.FORWARD
var melee_holder_b := Basis.IDENTITY
func melee_lorient(a: float, s: float) -> void:
	if not is_instance_valid(melee_lt) or not is_instance_valid(mount):
		return
	var M := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	var ul: Vector3 = _m_up * s
	var fl: Vector3 = Basis(_m_up, a) * _m_f0
	var zr: Vector3 = M * ul
	var yr: Vector3 = M * fl
	var xr: Vector3 = yr.cross(zr).normalized()
	var lb_vm := Basis(-(M * xr), fl, ul).orthonormalized()
	var w: Transform3D = _m_svm * Transform3D(lb_vm, Vector3.ZERO)
	var lb_mount: Basis = (mount.transform.affine_inverse() * Transform3D(w.basis.orthonormalized(), w.origin)).basis
	melee_lt.basis = (melee_holder_b.orthonormalized().inverse() * lb_mount).orthonormalized()
	melee_l0 = Vector3(0.0, 0.3, 0.0) - melee_lt.basis * Vector3(-0.03, 0.065, 0.0)
	melee_lt.position = melee_l0 + melee_lv

# (build 35) your sleeves are whatever you're wearing: the jacket's leather, the suit's blue, the plate's grey
var worn := "-"
func _tint_sleeves() -> void:
	worn = Game.armor
	if skel == null:
		return
	var look: Array = ThirdPerson.ARMOR_LOOK.get(Game.armor, ThirdPerson.ARMOR_LOOK[""])
	var col: Color = look[1]
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		if not m.visible or m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var mat := m.get_surface_override_material(s) as StandardMaterial3D
			var src := m.mesh.surface_get_material(s)
			if mat == null or (src and String(src.resource_name).begins_with("MI_Regular")) or mat.albedo_texture and String(mat.albedo_texture.resource_path).contains("T_Regular"):
				continue
			if not mat.has_meta("own"):
				mat = mat.duplicate() as StandardMaterial3D
				mat.set_meta("own", true)
				m.set_surface_override_material(s, mat)
			mat.albedo_color = col

func _process(_d: float) -> void:
	dbg_t += 1
	if worn != Game.armor:
		_tint_sleeves()
	if dbg_t == 15 and melee_holder and OS.get_cmdline_user_args().has("--ikdbg"):
		var hb2 := skel.global_transform * skel.get_bone_global_pose(melee_hand)
		var ua2 := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("upperarm_r"))
		var tg: Node3D = null
		for c in mount.get_children():
			if c != melee_holder:
				tg = c
		print("IKDBG melee tgt ", to_local(tg.global_position), " hand ", to_local(hb2.origin), " shoulder ", to_local(ua2.origin), " reach ", ua2.origin.distance_to(tg.global_position))
	if dbg_t == 15 and ik_tgt and OS.get_cmdline_user_args().has("--ikdbg"):
		var hl := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand_l"))
		var ua := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("upperarm_l"))
		print("IKDBG tgt ", to_local(ik_tgt.global_position), " hand_l ", to_local(hl.origin), " upperarm_l ", to_local(ua.origin), " reach ", ua.origin.distance_to(ik_tgt.global_position))
	if state != "aim" and not ap.is_playing():
		ap.play(idle_anim, 0.15)
		state = "aim"

func muzzle_pos() -> Vector3:
	return muzzle.global_position

static func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.trim_prefix("--" + k + "=")
	return d
