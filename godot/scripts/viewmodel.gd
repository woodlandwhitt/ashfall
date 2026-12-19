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

func _make_rig() -> void:
	rig = Humanoid.build("Male_Peasant", Color(0.42, 0.55, 0.95), Color(0.9, 0.78, 0.7))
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

# turn and move the whole rig (arms and gun together) so the gun points straight at the crosshair and sits where the
# WebView build put it: centred 0.2 m right of the eye, its top at 'sight' over and its back at 'rear' behind the
# hip-fire spot (0.2, -0.17, -0.5) in camera space (entities.js makeGun / GUNFIT). The hands keep their grip.
func _align(fit: Basis, bb: AABB, gf: Dictionary) -> void:
	skel.force_update_all_bone_transforms()
	var hb := skel.get_bone_global_pose(skel.find_bone("hand_r"))
	var sk := Transform3D.IDENTITY
	var n: Node = skel
	while n != rig and n is Node3D:
		sk = (n as Node3D).transform * sk
		n = n.get_parent()
	var g_vm: Transform3D = rig.transform * sk * hb * gun.transform
	var inv := fit.orthonormalized().inverse()
	var fwd_m := (inv * Vector3(0, 0, -1)).normalized()
	var up_m := (inv * Vector3.UP).normalized()
	var f := (g_vm.basis * fwd_m).normalized()
	var u := (g_vm.basis * up_m).normalized()
	u = (u - f * u.dot(f)).normalized()
	var zc := -f
	var xc := u.cross(zc).normalized()
	var R := Basis(xc, u, zc).transposed()
	rig.transform = Transform3D(R, Vector3.ZERO) * rig.transform
	g_vm = Transform3D(R, Vector3.ZERO) * g_vm
	var c := bb.get_center()
	var half_len := absf(fwd_m.dot(bb.size)) * 0.5
	var half_h := absf(up_m.dot(bb.size)) * 0.5
	var rear_top: Vector3 = g_vm * (c - fwd_m * half_len + up_m * half_h)
	var centre: Vector3 = g_vm * c
	var long: bool = not gf.get("pistol", false)
	# long guns sit a little higher and closer than they did, so the hand on the grip stays in view
	var want := Vector3(0.19, -0.15 + float(gf.get("sight", 0.07)), -0.47 + float(gf.get("rear", 0.07)))
	if not long:
		# a handgun is held out at arm's length, a little lower, so you see along the top of the slide
		want += Vector3(0.01, -0.05, -0.13)
	rig.position += Vector3(want.x - centre.x, want.y - rear_top.y, want.z - rear_top.z)
	# tip the muzzle down a touch about the back of the gun: held level, a gun below the eye looks to point up
	var pivot := want
	var tip := Basis(Vector3.RIGHT, -0.06 if long else -0.14)
	rig.transform = Transform3D(tip, pivot - tip * pivot) * rig.transform
	base_pos = rig.position
	rotation = Vector3.ZERO
	_mount(sk, long, bb, fit, gf)

# The gun comes off the hand bone onto a mount fixed in front of the camera, and both hands are pinned to it with IK
# (the right on the grip, the left on the handguard or wrapped round the right), so animations can't pull the hands
# off the gun. Recoil and reloading move the mount; the arms follow.
var mount: Node3D
var kick: Node3D
var k_back := Vector3.BACK
var k_up := Vector3.UP
var k_right := Vector3.RIGHT
var guard_t: Node3D

func _mount(sk: Transform3D, long: bool, bb: AABB, fit: Basis, gf: Dictionary) -> void:
	skel.force_update_all_bone_transforms()
	var hb0 := skel.get_bone_global_pose(skel.find_bone("hand_r"))
	if OS.get_cmdline_user_args().has("--ikdbg"):
		var hr := skel.find_bone("hand_r")
		for i in skel.get_bone_count():
			if skel.get_bone_parent(i) == hr:
				print("IKDBG child ", skel.get_bone_name(i), " local ", hb0.affine_inverse() * skel.get_bone_global_pose(i).origin)
	var hl0 := skel.get_bone_global_pose(skel.find_bone("hand_l"))
	var mg: Transform3D = hb0 * gun.transform
	gun.get_parent().remove_child(gun)
	kick = Node3D.new()
	skel.add_child(kick)
	mount = Node3D.new()
	kick.add_child(mount)
	mount.transform = Transform3D(mg.basis.orthonormalized(), mg.origin)
	mount.add_child(gun)
	gun.transform = mount.transform.affine_inverse() * mg
	# camera-space directions in the skeleton's space
	var sk_from_vm: Transform3D = (rig.transform * sk).affine_inverse()
	var unit := (sk_from_vm.basis * Vector3(0, 0, 1)).length()
	k_back = sk_from_vm.basis * Vector3(0, 0, 1)
	k_up = sk_from_vm.basis * Vector3(0, 1, 0)
	k_right = sk_from_vm.basis * Vector3(1, 0, 0)
	# the right hand closes round the grip: back of the hand to the right, knuckles forward, thumb up (hand bones:
	# fingers along +Y, thumb side +Z, palm towards -X), the palm's centre on the grip point
	var vm_from_sk: Transform3D = rig.transform * sk
	var grip_vm: Vector3 = vm_from_sk * (mg * Humanoid.grip_fit(bb, fit, gf))
	grip_g = Humanoid.grip_fit(bb, fit, gf)
	gun_bb = bb
	var hy := Vector3(-0.22, 0.12 if long else 0.18, -1.0).normalized()
	var hx := Vector3(1.0, 0.0, -0.15)
	hx = (hx - hy * hx.dot(hy)).normalized()
	var hand_vm := Basis(hx, hy, hx.cross(hy).normalized())
	# (build 38) a straight-wristed stock (no pistol grip: a marksman's or hunter's rifle, a lever gun, a double
	# barrel) is held with the hand turned forward and down along the wrist of the stock, the thumb over the top and
	# the fingers curled up under it: grip_fix's "tilt" (radians about the hand's own side) turns it so
	var tilt := float(grip_fix().get(String(gf.get("id", Game.weapon)), {}).get("tilt", 0.0))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rtilt="):
			tilt = float(a.trim_prefix("--rtilt="))
	if tilt != 0.0:
		hand_vm = Basis(hand_vm.x.normalized(), tilt) * hand_vm
	var wrist_vm := grip_vm - hand_vm * Vector3(-0.03, 0.065, 0.0)
	var rt := Node3D.new()
	mount.add_child(rt)
	var want_sk: Transform3D = sk_from_vm * Transform3D(hand_vm, wrist_vm)
	rt.transform = mount.transform.affine_inverse() * Transform3D(want_sk.basis.orthonormalized(), want_sk.origin)
	var ikr := ArmIK.new()
	skel.add_child(ikr)
	ikr.setup(skel, "r", rt)
	ikr.pin_rotation = true
	r_ik = ikr
	var lt := Node3D.new()
	if long:
		# a long gun comes back to the shoulder, the support hand under the handguard
		gun.add_child(lt)
		# (worked out once a gun and kept: it reads the gun's every triangle)
		var fk := "%s|%s|%s|%s" % [str(gf.get("glb", "")), str(fit), String(gf.get("id", Game.weapon)), str(Game.mods.get(String(gf.get("id", Game.weapon)), ""))]
		if not _fits.has(fk):
			_fits[fk] = _support_fit(Humanoid.guard_fit(bb, fit, gf), fit, bb)
		lt.position = _fits[fk]
		lt.rotation = Vector3.ZERO
		if OS.get_cmdline_user_args().has("--gripdbg"):
			var cmx: Transform3D = get_viewport().get_camera_3d().global_transform.affine_inverse()
			print("GRIPDBG2 guard_fit %s support %s grip %s muzzle %s" % [str(cmx * gun.to_global(Humanoid.guard_fit(bb, fit, gf))), str(cmx * gun.to_global(_fits[fk])), str(cmx * gun.to_global(Humanoid.grip_fit(bb, fit, gf))), str(cmx * muzzle.global_position) if muzzle else "-"])
		# (build 32) brought back only as far as leaves the hand on the grip in view: a fixed 0.2 m put the grip of a
		# short gun (a sawed-off, a compact SMG) beside your cheek, and you saw only the support hand
		var pull := clampf(PULL_Z - grip_vm.z, -0.12, 0.2)
		mount.position += sk_from_vm.basis * Vector3(-0.04, 0.0, pull)
		if OS.get_cmdline_user_args().has("--gripdbg"):
			print("GRIPDBG3 grip_vm %s pull %.3f" % [str(grip_vm), pull])
	else:
		# a handgun is held two-handed: the left hand cups the right from below
		mount.add_child(lt)
		var cup: Vector3 = sk_from_vm * (grip_vm + Vector3(-0.05, -0.045, 0.02))
		lt.transform = mount.transform.affine_inverse() * Transform3D(Basis(), cup)
	var ikl := ArmIK.new()
	skel.add_child(ikl)
	ikl.setup(skel, "l", lt)
	ikl.pin_rotation = long
	# (build 26) the support hand's fingers close round the handguard (or the other hand) instead of hanging open
	var fcl := FingerCurl.new()
	skel.add_child(fcl)
	fcl.setup(skel, "l", 1.0 if long else 0.85)
	if long:
		# palm up against the underside of the handguard, fingers wrapping round its far side
		var sgn := -1.0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--lpalm="):
				sgn = float(a.trim_prefix("--lpalm="))
		var fy := Vector3(0.55, 0.45, -0.7).normalized()
		var palm := Vector3(0.45, 0.9, 0.0)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--lfy="):
				var v := a.trim_prefix("--lfy=").split(",")
				fy = Vector3(float(v[0]), float(v[1]), float(v[2])).normalized()
			if a.begins_with("--lpv="):
				var v := a.trim_prefix("--lpv=").split(",")
				palm = Vector3(float(v[0]), float(v[1]), float(v[2]))
		palm = (palm - fy * palm.dot(fy)).normalized()
		var lhx := palm * sgn
		var lb_vm := Basis(lhx, fy, lhx.cross(fy).normalized())
		var lw: Transform3D = sk_from_vm * Transform3D(lb_vm, Vector3.ZERO)
		var gb: Basis = (mount.transform * gun.transform).basis
		lt.basis = (gb.inverse() * lw.basis.orthonormalized()).orthonormalized()
		# the wrist sits back from where the palm meets the gun
		lt.position -= (gb.inverse() * (sk_from_vm.basis * (lb_vm * Vector3(0, 0.07, 0)))) 
	# the support hand reaches the handguard however far forward it is: the shoulder (out of sight) comes with it
	ikl.stretch = long
	ikl.dbg = OS.get_cmdline_user_args().has("--ikdbg2")
	ikr.dbg = ikl.dbg
	# elbows down and out, as you'd hold a rifle (build 24: the support arm came in flat from the left with its
	# elbow up, its sleeve across the bottom of the view); a handgun's arms reach straight out, elbows a little down
	if long:
		ikl.use_pole = true
		ikl.pole = sk_from_vm * Vector3(-0.3, -1.0, 0.25)
		ikr.use_pole = true
		ikr.pole = sk_from_vm * Vector3(0.4, -1.0, 0.3)
		ikl.shoulder = sk_from_vm.basis * Vector3(-0.06, -0.22, 0.08)
		ikr.shoulder = sk_from_vm.basis * Vector3(0.03, -0.14, 0.07)
		# and what's left of the upper arms near the eye dissolves (the long energy guns are held low and close,
		# which brought a dark lump of sleeve into the corner of the view)
		# (build 26: closer than it was, 0.34 to 0.43 m, which speckled the hand on the grip of a rifle brought back to the
		# shoulder: only the sleeve right by the eye goes now)
		_arm_fade(0.2, 0.27)
	guard_t = lt
	ik_tgt = lt
	if unit < 1e-6:
		k_back = Vector3.BACK
	# build 30: where each hand's target sits, and how a nudge in camera space reads in its parent's space, so a gun's
	# entry in data/grip_fix.json (found by --clipaudit) can move a hand out of the gun
	r_tgt = rt
	r_tgt0 = rt.position
	l_tgt0 = lt.position
	l_rest = lt.position
	_rl_ug = {}
	_rl_lg = {}
	l_curl = fcl
	l_long = long
	var lpb: Basis = (mount.transform * gun.transform).basis if long else mount.transform.basis
	vm2l = lpb.inverse() * sk_from_vm.basis
	vm2r = mount.transform.basis.inverse() * sk_from_vm.basis
	var fx: Dictionary = grip_fix().get(String(gf.get("id", Game.weapon)), {})
	rl_par = fx.get("rl", RL_DEF)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rlpar="):
			rl_par = Array(a.trim_prefix("--rlpar=").split(",")).map(func(v): return float(v))
	# (build 36) --rn=x,y,z / --fr=i,m,r,p,t[,tz,ty,isw]: try the gun hand somewhere else, its fingers closed otherwise
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rn="):
			var v := a.trim_prefix("--rn=").split(",")
			fx = fx.duplicate()
			fx["r"] = [float(v[0]), float(v[1]), float(v[2])]
		if a.begins_with("--fr="):
			fx = fx.duplicate()
			fx["fr"] = Array(a.trim_prefix("--fr=").split(",")).map(func(s): return float(s))
	if not fx.is_empty():
		# (build 68) a fit with every joint set ("jl"/"jr", from --gripsolve) is used just as it was measured: the
		# thumbs aren't forced round afterwards (that put them back in the grip on the pistols)
		if fx.has("jl") or fx.has("jr"):
			nudge(_v3(fx.get("l")), _v3(fx.get("r")), float(fx.get("c", -1.0)))
			joints(fx.get("jl", []), fx.get("jr", []))
		else:
			nudge(_v3(fx.get("l")), _v3(fx.get("r")), float(fx.get("c", -1.0)), fx.get("fl", []), fx.get("fr", []))

var r_tgt: Node3D
# (build 74) the gun arm's IK (the gun hand's place is often a little out of the arm's reach, and the hand stops
# short of it, out of the grip: stretching the arm to it puts the fingers in the grip)
var r_ik: ArmIK
var r_tgt0 := Vector3.ZERO
var l_tgt0 := Vector3.ZERO
# (build 74) where the support hand is fitted to sit (l_tgt0 and its grip_fix nudge): build 68's reload brought it
# back to l_tgt0, the place before the fit, and it stayed there in the gun until you changed weapons
var l_rest := Vector3.ZERO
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
		l_rest = guard_t.position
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

# build 26 ("fix all guns with hand clipping"): the support hand went where a fraction of the gun's bounds said, which
# on some guns was inside the handguard (fingers through the stock, the palm buried in it). It's set against the gun's
# actual shape now: the underside of the handguard where the hand closes on it, found from the model's own vertices,
# with the palm a hand's thickness below that surface
static var _fits := {}
func _support_fit(p: Vector3, fit: Basis, bb := AABB()) -> Vector3:
	var s := maxf(0.0001, fit.get_scale().x)
	var inv := fit.orthonormalized().inverse()
	var fwd := (inv * Vector3(0, 0, -1)).normalized()
	var up := (inv * Vector3.UP).normalized()
	var side := fwd.cross(up).normalized()
	# the gun's triangles, in its own space (a blocky model has no vertices in the middle of a long face)
	var tris := PackedVector3Array()
	for mi in gun.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var xf := Transform3D.IDENTITY
		var pn: Node = m
		while pn != gun and pn != null:
			xf = (pn as Node3D).transform * xf
			pn = pn.get_parent()
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if not idx.is_empty() else verts.size()
			for k in n:
				tris.append(xf * verts[idx[k] if not idx.is_empty() else k])
	# only the gun's lower half counts: a scope or a carry handle over the hand is not what it holds
	var mid := bb.get_center().dot(up) if bb.size != Vector3.ZERO else INF
	var cast := func(o: Vector3) -> Array:
		var out: Array = []
		for t in tris.size() / 3:
			var hit = Geometry3D.ray_intersects_triangle(o - up * 2.0, up, tris[t * 3], tris[t * 3 + 1], tris[t * 3 + 2])
			if hit != null and (hit as Vector3).dot(up) <= mid:
				out.append((hit as Vector3).dot(up))
		return out
	# straight up through the hand's spot, and a little either side (a thin barrel can slip between); a little back or
	# forward if nothing's there
	var bottom := INF
	var at := p
	for df in [0.0, -0.03, 0.03, -0.06, 0.06, -0.1]:
		for dl in [0.0, 0.01, -0.01, 0.02, -0.02]:
			var o: Vector3 = p + fwd * (float(df) / s) + side * (float(dl) / s)
			var h: Array = cast.call(o)
			if not h.is_empty() and float(h.min()) < bottom:
				bottom = h.min()
				at = o
		if bottom != INF:
			break
	if bottom == INF:
		return p
	# something narrow hangs below the handguard here (a vertical foregrip, a magazine): the hand closes round its
	# lower part; otherwise the palm up against the handguard's underside, the fingers round its side
	var side_lo := INF
	for sg in [1.0, -1.0]:
		var h2: Array = cast.call(at + side * (0.02 / s) * sg)
		if not h2.is_empty():
			side_lo = minf(side_lo, float(h2.min()))
	var narrow := side_lo != INF and side_lo - bottom > 0.05 / s
	var want := bottom + 0.035 / s if narrow else bottom + 0.012 / s
	if OS.get_cmdline_user_args().has("--gripdbg"):
		print("GRIPDBG s=%.3f p.up=%.3f bottom=%.3f side_lo=%.3f narrow=%s want=%.3f mid=%.3f" % [s, p.dot(up), bottom, side_lo, str(narrow), want, mid])
	return at + up * (want - at.dot(up))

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
func setup(gun_scene: PackedScene, fit: Basis, gf: Dictionary = {}) -> void:
	_make_rig()
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.0, true)
	gun = Humanoid.hold_gun(rig, gun_scene, fit, gf)
	GunMods.attach(gun, fit, String(gf.get("id", Game.weapon)))
	_no_shadow(gun)
	# the muzzle is the front of the model's bounds along its own forward axis, near the top
	var bb := AABB()
	var first := true
	for c in gun.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != gun:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var b: AABB = xf * mi.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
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
	idle_anim = "Pistol_Aim_Neutral"
	attack_anim = "Pistol_Shoot"
	_place()
	_align(fit, bb, gf)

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
	r_ik = ikr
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
	var mfx: Dictionary = grip_fix().get(melee_kind, {})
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
		MeleeWear.apply(w)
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
var rl_kind := ""
var rl_prop: MeshInstance3D    # what the support hand brings: a magazine, a shell, a cell
var rl_n := 1
var rl_axis := Vector3(0, 0, -1)

# (build 35) a reload as it's done: the gun tips over to show its side, the support hand leaves it, strips the empty
# magazine and stows it, comes back with a full one, seats it with the heel of the hand and works the action, and
# goes back to its place; a shotgun is fed shell by shell into the loading port and pumped; a revolver takes a
# speed loader into its cylinder; an energy gun has its cell pulled and a fresh one pushed home. The right hand never
# leaves the grip. (The old reload only dipped the gun with both hands stuck to it.)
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
	if rl_tw:
		rl_tw.kill()
		_rl_end()
	rl_m0 = mount.transform
	_rl_keys = {}
	# the barrel's line in the gun's own space (grip to muzzle)
	rl_axis = (muzzle.position - grip_g).normalized() if muzzle and muzzle.get_parent() == gun else Vector3(0, 0, -1)
	var it := Game.item(Game.weapon)
	var ammo := String(it.get("ammo", ""))
	rl_kind = "shells" if ammo == "shells" else ("cell" if ammo == "cell" else ("wheel" if ammo == "ammo_44" and not l_long else "mag"))
	if ammo == "ammo_44" and l_long:
		rl_kind = "shells"      # a lever gun is fed through its gate like a shotgun
	rl_n = clampi(Game.mag_size - Game.mag, 1, 4) if rl_kind == "shells" else 1
	if rl_prop == null:
		rl_prop = MeshInstance3D.new()
		rl_prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rl_prop)
	# (build 36) what the hand brings is shaped like the real thing: a curved, ribbed rifle magazine with its
	# baseplate, a pistol's slim raked one with a round showing at the lips, a submachine gun's long stick, a
	# shell with its brass head, a cell with its glowing band, a speed-loader's cylinder of rounds, a rocket
	rl_prop.material_override = null
	rl_prop.mesh = _rl_mesh(rl_kind, ammo)
	rl_prop.visible = false
	rl_tw = create_tween()
	rl_tw.tween_method(_rl, 0.0, 1.0, dur)
	rl_tw.tween_callback(_rl_end)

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
	if ik_tgt:
		ik_tgt.position = l_rest
	if mount:
		mount.transform = rl_m0
	if rl_prop:
		rl_prop.visible = false
	if l_curl:
		l_curl.scale_k = 1.0

# camera-space offset to the support hand's target space
func _lv(v: Vector3) -> Vector3:
	return vm2l * v

# (build 74) the reload's way round the gun. Build 68's support hand went in straight lines from the handguard to
# the magazine well, up through the receiver to the charging handle and back, and every gun had the hand through
# it for most of the reload (hundreds of points of it more than 2.5 mm in, --b74test). The same reload, the same
# moments, but the hand opens before it leaves, drops away from the gun first, takes the magazine from below its
# bottom (found from the gun's own vertices, not a fraction of its box), works the action from the gun's left side,
# and comes back from below and the left, closing only once it's there. Each gun's numbers can be set in grip_fix's
# "rl": [away x, y, z, gap under, gap beside, tip, held, rack] (camera space, metres: the gaps between the gun and
# the nearest joint of the hand; tip scales how far the gun tips over; held 1: the hand leaves and comes back
# closed, and opens and closes away from the gun, for a hand that opening on the gun would put into it, a handgun's
# cupping one; rack: how far a pump gun's fore-end hand slides back to rack it; open: how far the hand opens to
# leave (1 stays closed); drop: how far under the magazine's seat it travels; lift: how far the hand first comes
# straight off what its palm rests on, before it goes, and last goes straight on to it when it comes back).
const RL_DEF := [-0.03, -0.09, 0.06, 0.03, 0.03, 1.0, 0.0, 0.05, 0.35, 0.09, 0.0]
var rl_par: Array = RL_DEF

const RL_CELL := 0.015
var _rl_ug := {}       # the gun's underside: (x, z) cell -> lowest y there (camera-aligned target space)
var _rl_lg := {}       # its left side: (y, z) cell -> leftmost x there
static var _rl_grids := {}
var rl_shape_ms := 0

func _rl_shape(gun_at: Transform3D, Ki: Basis) -> void:
	var t0 := Time.get_ticks_msec()
	# (worked out once a gun and tip, as it's held: it reads every face)
	var key := "%s|%s|%s|%s|%s" % [Game.weapon, str(Game.mods.get(Game.weapon, "")), rl_kind, str(gun_at), str(Ki)]
	if _rl_grids.has(key):
		_rl_ug = _rl_grids[key][0]
		_rl_lg = _rl_grids[key][1]
		return
	var inv: Transform3D = skel.global_transform.affine_inverse()
	var to_cam: Basis = Ki
	_rl_ug = {}
	_rl_lg = {}
	for mi in gun.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		# (the mesh's place in the gun, the gun where gun_at puts the mount)
		var x: Transform3D = gun_at * gun.transform * (gun.global_transform.affine_inverse() * m.global_transform)
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var nt := ids.size() / 3 if ids.size() > 0 else vs.size() / 3
			# every face sampled about every cell (a blocky model has no vertices in the middle of a long face)
			for ti in nt:
				var a: Vector3 = to_cam * (x * vs[ids[ti * 3] if ids.size() > 0 else ti * 3])
				var b: Vector3 = to_cam * (x * vs[ids[ti * 3 + 1] if ids.size() > 0 else ti * 3 + 1])
				var c: Vector3 = to_cam * (x * vs[ids[ti * 3 + 2] if ids.size() > 0 else ti * 3 + 2])
				var n := clampi(int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / RL_CELL)), 1, 40)
				for u in n + 1:
					for v in n + 1 - u:
						var p: Vector3 = a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
						var ku := Vector2i(floori(p.x / RL_CELL), floori(p.z / RL_CELL))
						if p.y < float(_rl_ug.get(ku, INF)):
							_rl_ug[ku] = p.y
						var kl := Vector2i(floori(p.y / RL_CELL), floori(p.z / RL_CELL))
						if p.x < float(_rl_lg.get(kl, INF)):
							_rl_lg[kl] = p.x
	_rl_grids[key] = [_rl_ug, _rl_lg]
	rl_shape_ms = Time.get_ticks_msec() - t0

# the gun's lowest point round (x, z), and its leftmost round (y, z), within r cells
func _rl_low_at(x: float, z: float, r := 1) -> float:
	var lo := INF
	var ix := floori(x / RL_CELL)
	var iz := floori(z / RL_CELL)
	for a in range(-r, r + 1):
		for b in range(-r, r + 1):
			lo = minf(lo, float(_rl_ug.get(Vector2i(ix + a, iz + b), INF)))
	return lo
func _rl_left_at(y: float, z: float, r := 1) -> float:
	var lo := INF
	var iy := floori(y / RL_CELL)
	var iz := floori(z / RL_CELL)
	for a in range(-r, r + 1):
		for b in range(-r, r + 1):
			lo = minf(lo, float(_rl_lg.get(Vector2i(iy + a, iz + b), INF)))
	return lo

# the support hand's joints from its target, camera-aligned
func _rl_hand_pts(Ki: Basis) -> PackedVector3Array:
	var out := PackedVector3Array()
	var tg: Vector3 = skel.global_transform.affine_inverse() * ik_tgt.global_position
	for b in skel.get_bone_count():
		var nm := skel.get_bone_name(b)
		if not nm.ends_with("_l") or not (nm.begins_with("hand") or nm.begins_with("index") or nm.begins_with("middle") or nm.begins_with("ring") or nm.begins_with("pinky") or nm.begins_with("thumb")):
			continue
		out.append(Ki * (skel.get_bone_global_pose(b).origin - tg))
	return out

# how high the hand's target can go with every joint of it below the gun at q (the gun's underside over each joint)
func _rl_under(q: Vector3, hp: PackedVector3Array) -> float:
	var best := INF
	for d in hp:
		var lo := _rl_low_at(q.x + d.x, q.z + d.z)
		if lo != INF:
			best = minf(best, lo - d.y)
	if best == INF:
		best = _rl_low_at(q.x, q.z, 4)
	return best if best != INF else q.y

# how far right the hand's target can go with every joint of it left of the gun at q
func _rl_leftof(q: Vector3, hp: PackedVector3Array) -> float:
	var best := INF
	for d in hp:
		var lo := _rl_left_at(q.y + d.y, q.z + d.z)
		if lo != INF:
			best = minf(best, lo - d.x)
	if best == INF:
		best = _rl_left_at(q.y, q.z, 4)
	return best if best != INF else q.x

# a move from a to b that bows out by bow (camera space) in its middle
func _rl_bow(a: Vector3, b: Vector3, k: float, bow := Vector3.ZERO) -> Vector3:
	var s := smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0))
	return a.lerp(b, s) + bow * sin(PI * s)

# the mount tipped over by tip (0 to 1 of the full tip): rolled about the gun's own barrel, through the grip, so its
# underside and the magazine well turn to you; the muzzle up a little; the whole gun lifted toward the middle of the
# view, where you can see your hands work
func _rl_tipped(tip: float) -> Transform3D:
	var roll := 0.6 if rl_kind != "shells" else -0.7
	var pitch := 0.22 if rl_kind != "wheel" else 0.45
	var gx: Transform3D = rl_m0 * gun.transform
	var gp: Vector3 = gx * grip_g
	var ax: Vector3 = (gx.basis * rl_axis).normalized()
	var rot := Basis(k_right.normalized(), pitch * tip) * Basis(ax, roll * tip)
	var tipped := Transform3D(rot, gp - rot * gp) * rl_m0
	tipped.origin += (k_up * 0.045 - k_right * 0.07 - k_back * 0.01) * tip
	return tipped

var _rl_keys := {}
func _rl(t: float) -> void:
	if mount == null or ik_tgt == null:
		return
	var P: Array = rl_par if rl_par.size() >= 6 else RL_DEF
	var held := rl_par.size() > 6 and float(rl_par[6]) > 0.5
	# the gun: tipped over (top toward the left, muzzle up a touch) and brought in, then back
	var tip := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.86, 1.0, t)) * float(P[5])
	mount.transform = _rl_tipped(tip)
	# where the support hand goes: worked out in the camera's terms (x right, y up, z back, metres; the hand keeps
	# its turn to the camera while the gun tips under it) against the gun's shape as it is when tipped right over,
	# and put into its target's space (the gun's, or the mount's) as that is this frame
	var K := Basis(k_right, k_up, k_back)
	var Ki := K.inverse()
	var par_now: Transform3D = kick.transform * mount.transform * (gun.transform if l_long else Transform3D.IDENTITY)
	var gc: Vector3 = Ki * (par_now * l_rest)
	var gap := float(P[3])
	var side := float(P[4])
	# (worked out once a reload: they read the whole gun)
	if _rl_keys.is_empty():
		var full: Transform3D = kick.transform * _rl_tipped(float(P[5]))
		_rl_shape(full, Ki)
		var par_full: Transform3D = full * (gun.transform if l_long else Transform3D.IDENTITY)
		var g_full: Vector3 = Ki * (par_full * l_rest)
		var grip_c: Vector3 = Ki * (full * (gun.transform * grip_g))
		var wc: Vector3
		match rl_kind:
			"shells":
				wc = grip_c.lerp(g_full, 0.3)
			"wheel":
				wc = grip_c + Vector3(-0.03, 0.05, -0.07)
			"cell":
				wc = grip_c.lerp(g_full, 0.45) if l_long else grip_c
			_:
				wc = grip_c.lerp(g_full, 0.3) if l_long else grip_c + Vector3(0.0, 0.0, 0.015)
		# the hand's own shape round its target (its joints, in the camera's terms), as it is at rest: each joint must
		# be below the gun's underside where it is (the magazine), or left of its side (the action), by the gap
		var hp := _rl_hand_pts(Ki)
		# the magazine (the port, the cell) is taken and put in from below the gun's own bottom there; a revolver's
		# cylinder from its left
		var ic := Vector3(wc.x, _rl_under(wc, hp) - gap, wc.z)
		if rl_kind == "wheel":
			ic = Vector3(_rl_leftof(wc, hp) - side, wc.y, wc.z)
		# the action: the charging handle on a rifle, the slide's rear on a pistol, worked from the gun's left side
		var ac := (grip_c.lerp(g_full, 0.12) if l_long else grip_c) + Vector3(0.0, 0.06 if l_long else 0.07, 0.0 if l_long else 0.05)
		ac.x = _rl_leftof(ac, hp) - side
		# (the way out of the palm, at rest: a left palm faces its bone's +X)
		var hb: Basis = skel.get_bone_global_pose(skel.find_bone("hand_l")).basis
		var pn: Vector3 = (Ki * (hb * Vector3.RIGHT)).normalized()
		_rl_keys = {"ins": ic, "act": ac, "g": g_full, "pn": pn}
	var ins_c: Vector3 = _rl_keys.ins
	var drop := float(P[9]) if P.size() > 9 else 0.09
	var below_c := ins_c + (Vector3(-0.05, 0.0, 0.03) if rl_kind == "wheel" else Vector3(0.0, -drop, 0.02))
	var act_c: Vector3 = _rl_keys.act
	var pull_c := act_c + Vector3(0.0, 0.0, 0.06)
	# (a lift of 0 keeps the leave's and the return's first timing, the one most guns were fitted with)
	var lifts := P.size() > 10 and float(P[10]) > 0.0
	var lift_c: Vector3 = gc - (_rl_keys.pn as Vector3) * (float(P[10]) if lifts else 0.0)
	var away := lift_c + Vector3(float(P[0]), float(P[1]), float(P[2]))
	var stow_c := gc + Vector3(-0.18, -0.42, 0.12)
	# the way back: in from below and the left of the hand's place, most of the way it left by
	var back_c := lift_c + Vector3(float(P[0]), float(P[1]), float(P[2])) * 0.75
	var at_c := gc
	var prop_on := false
	var curl := 1.0
	# the fingers open before the hand leaves and close only once it's back
	var open := float(P[8]) if P.size() > 8 else 0.35
	if rl_kind == "shells":
		# shell after shell from the belt into the port, then a pump
		var span := 0.7 / float(rl_n)
		if t < 0.14 and held:
			if not lifts:
				at_c = gc.lerp(away, smoothstep(0.0, 0.1, t))
			else:
				at_c = gc.lerp(lift_c, smoothstep(0.0, 0.04, t)) if t < 0.04 else lift_c.lerp(away, smoothstep(0.04, 0.1, t))
			curl = lerpf(1.0, open, smoothstep(0.1, 0.14, t))
		elif t < 0.04:
			curl = lerpf(1.0, open, t / 0.04)
		elif t < 0.12:
			if not lifts:
				at_c = gc.lerp(away, smoothstep(0.04, 0.12, t))
			else:
				at_c = gc.lerp(lift_c, smoothstep(0.04, 0.07, t)) if t < 0.07 else lift_c.lerp(away, smoothstep(0.07, 0.12, t))
			curl = open
		elif t < 0.14:
			at_c = away
			curl = open
		elif t < 0.14 + span * rl_n:
			var k := fposmod((t - 0.14) / span, 1.0)
			var dn3 := Vector3(below_c.x, stow_c.y, below_c.z)
			var from_c: Vector3 = away if t - 0.14 < span else stow_c
			if k < 0.2:
				at_c = from_c.lerp(dn3, smoothstep(0.0, 0.2, k))
			elif k < 0.4:
				at_c = dn3.lerp(below_c, smoothstep(0.2, 0.4, k))
			elif k < 0.6:
				at_c = below_c.lerp(ins_c, smoothstep(0.4, 0.6, k))
			elif k < 0.8:
				at_c = ins_c.lerp(dn3, smoothstep(0.6, 0.8, k))
			else:
				at_c = dn3.lerp(stow_c, smoothstep(0.8, 1.0, k))
			prop_on = k < 0.58
			curl = 0.7
		else:
			# back to the fore-end and rack it (along the underside, by a hand's width)
			var k2 := (t - (0.14 + span * rl_n)) / maxf(0.01, 1.0 - (0.14 + span * rl_n))
			var rack := gc + Vector3(0.0, 0.0, float(P[7]) if P.size() > 7 else 0.05)
			if k2 < 0.45:
				at_c = _rl_bow(stow_c, back_c, k2 / 0.45)
				curl = open if not held else lerpf(open, 1.0, smoothstep(0.3, 0.45, k2))
			elif k2 < 0.6:
				if not lifts:
					at_c = back_c.lerp(gc, smoothstep(0.45, 0.6, k2))
				else:
					at_c = back_c.lerp(lift_c, smoothstep(0.45, 0.53, k2)) if k2 < 0.53 else lift_c.lerp(gc, smoothstep(0.53, 0.6, k2))
				curl = 1.0 if held else lerpf(open, 1.0, smoothstep(0.5, 0.6, k2))
			elif k2 < 0.8:
				at_c = gc.lerp(rack, smoothstep(0.6, 0.7, k2)) if k2 < 0.7 else rack.lerp(gc, smoothstep(0.7, 0.8, k2))
			else:
				at_c = gc
	else:
		# 0-.04 open the hand; .04-.14 away from the gun; .14-.22 under the old magazine; .22-.3 strip it and stow it;
		# .3-.42 a fresh one from the belt; .42-.6 up under the well; .6-.68 seat it; .68-.86 the action from the
		# left; .86-1 back to its place from below and the left, closing on the handguard at the end
		if t < 0.14 and held:
			if not lifts:
				at_c = gc.lerp(away, smoothstep(0.0, 0.1, t))
			else:
				at_c = gc.lerp(lift_c, smoothstep(0.0, 0.04, t)) if t < 0.04 else lift_c.lerp(away, smoothstep(0.04, 0.1, t))
			curl = lerpf(1.0, open, smoothstep(0.1, 0.14, t))
		elif t < 0.04:
			curl = lerpf(1.0, open, t / 0.04)
		elif t < 0.14:
			if not lifts:
				at_c = gc.lerp(away, smoothstep(0.04, 0.14, t))
			else:
				at_c = gc.lerp(lift_c, smoothstep(0.04, 0.08, t)) if t < 0.08 else lift_c.lerp(away, smoothstep(0.08, 0.14, t))
			curl = open
		elif t < 0.22:
			# (straight down first, to the depth under the magazine, then back under it: a long magazine hangs
			# between the handguard and the well)
			var dn0 := Vector3(away.x, minf(away.y, below_c.y), away.z)
			var k7 := (t - 0.14) / 0.08
			at_c = away.lerp(dn0, smoothstep(0.0, 0.5, k7)) if k7 < 0.5 else dn0.lerp(below_c, smoothstep(0.5, 1.0, k7))
			curl = open
		elif t < 0.3:
			# (straight down from under the gun first, then out to the belt: never across under it)
			var dn := Vector3(below_c.x, stow_c.y, below_c.z)
			var k5 := (t - 0.22) / 0.08
			at_c = below_c.lerp(dn, smoothstep(0.0, 0.5, k5)) if k5 < 0.5 else dn.lerp(stow_c, smoothstep(0.5, 1.0, k5))
			prop_on = rl_kind != "wheel"
			curl = 0.6
		elif t < 0.42:
			at_c = stow_c
			prop_on = true
			curl = 0.6
		elif t < 0.6:
			var dn2 := Vector3(below_c.x, stow_c.y, below_c.z)
			var k6 := (t - 0.42) / 0.18
			at_c = stow_c.lerp(dn2, smoothstep(0.0, 0.5, k6)) if k6 < 0.5 else dn2.lerp(below_c, smoothstep(0.5, 1.0, k6))
			prop_on = true
			curl = 0.6
		elif t < 0.68:
			at_c = below_c.lerp(ins_c, smoothstep(0.6, 0.66, t))
			prop_on = t < 0.66
			curl = 0.6
			# the heel of the hand slapping it home: a jolt through the gun
			if t > 0.64:
				mount.transform.origin += k_up * 0.012 * (1.0 - smoothstep(0.64, 0.68, t))
		elif t < 0.86:
			var k3 := (t - 0.68) / 0.18
			if rl_kind == "mag":
				# straight down off the magazine, out to the left below the gun, up its side to the handle, a pull, and
				# back off it
				var drop_c := ins_c + Vector3(0.0, -0.08, 0.0)
				var low_c := Vector3(minf(drop_c.x, act_c.x), drop_c.y, act_c.z)
				if k3 < 0.15:
					at_c = ins_c.lerp(drop_c, smoothstep(0.0, 0.15, k3))
				elif k3 < 0.3:
					at_c = drop_c.lerp(low_c, smoothstep(0.15, 0.3, k3))
				elif k3 < 0.55:
					at_c = _rl_bow(low_c, act_c, (k3 - 0.3) / 0.25, Vector3(-0.03, 0.0, 0.0))
				elif k3 < 0.75:
					at_c = act_c.lerp(pull_c, smoothstep(0.55, 0.75, k3))
				else:
					at_c = pull_c.lerp(act_c, smoothstep(0.75, 1.0, k3))
				curl = 0.5
			else:
				at_c = _rl_bow(ins_c, back_c, k3, Vector3(-0.03, -0.03, 0.0))
				curl = open
		else:
			var from := act_c if rl_kind == "mag" else back_c
			var k4 := (t - 0.86) / 0.14
			if k4 < 0.6:
				at_c = _rl_bow(from, back_c, k4 / 0.6, Vector3(-0.03, -0.02, 0.0))
				curl = open if not held else lerpf(open, 1.0, smoothstep(0.35, 0.6, k4))
			elif held:
				if not lifts:
					at_c = back_c.lerp(gc, smoothstep(0.6, 0.95, k4))
				else:
					at_c = back_c.lerp(lift_c, smoothstep(0.6, 0.8, k4)) if k4 < 0.8 else lift_c.lerp(gc, smoothstep(0.8, 0.95, k4))
				curl = 1.0
			else:
				if not lifts:
					at_c = back_c.lerp(gc, smoothstep(0.6, 0.85, k4))
				else:
					at_c = back_c.lerp(lift_c, smoothstep(0.6, 0.75, k4)) if k4 < 0.75 else lift_c.lerp(gc, smoothstep(0.75, 0.85, k4))
				curl = lerpf(open, 1.0, smoothstep(0.85, 1.0, k4))
	ik_tgt.position = par_now.affine_inverse() * (K * at_c)
	if l_curl:
		l_curl.scale_k = curl if not (t <= 0.0 or t >= 1.0) else 1.0
	# what the hand holds rides in the palm
	rl_prop.visible = prop_on
	if prop_on:
		# (the hand's target, where the arm's IK puts the wrist this frame: the bone's own pose isn't solved yet here)
		var hb: Transform3D = ik_tgt.global_transform
		var gb: Basis = (skel.global_transform * Transform3D(mount.transform.basis * gun.transform.basis, Vector3.ZERO)).basis.orthonormalized()
		var palm := hb.origin + hb.basis.orthonormalized() * Vector3(0.0, 0.075, 0.0)
		rl_prop.global_transform = Transform3D(gb, palm)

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
