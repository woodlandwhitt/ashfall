# (build 72) --holdexport=DIR: what tools/hold/solve.py needs to work out how each gun is held: every gun model's
# triangles in its fitted first-person frame (metres, muzzle down -Z, top up +Y), and the first-person arms' rig
# (bones, rest and aiming pose, skin, the arm mesh with its bone weights). Nothing here runs in the game.
class_name HoldTool
extends RefCounted

static func _xf(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, t.origin.x, t.origin.y, t.origin.z]

static func export_all(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	# the guns: one file each, keyed by model
	var done := {}
	var ids: Array = []
	for k in Game.DB.items:
		if String(Game.item(k).get("t", "")) == "weapon":
			ids.append(String(k))
	ids.sort()
	var index := {}
	for wid in ids:
		var mdl: Array = preload("res://scripts/player.gd").model_for(wid)
		if mdl.is_empty():
			continue
		var gf: Dictionary = mdl[2]
		var glb := String(gf.glb)
		var it := Game.item(wid)
		index[wid] = {"glb": glb, "pistol": bool(gf.get("pistol", false)), "ammo": String(it.get("ammo", "")), "kind": String(it.get("kind", "")),
			"name": String(it.get("name", wid))}
		if done.has(glb):
			continue
		done[glb] = true
		var fit: Basis = mdl[1]
		var g := (load(mdl[0]) as PackedScene).instantiate() as Node3D
		var tris := PackedFloat32Array()
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null or not m.visible:
				continue
			var xf := Transform3D.IDENTITY
			var n: Node = m
			while n != g and n is Node3D:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			xf = Transform3D(fit, Vector3.ZERO) * xf
			for si in m.mesh.get_surface_count():
				if m.mesh is ArrayMesh and (m.mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var arr := m.mesh.surface_get_arrays(si)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var cnt := idx.size() if not idx.is_empty() else verts.size()
				for k in cnt:
					var p: Vector3 = xf * verts[idx[k] if not idx.is_empty() else k]
					tris.append(p.x)
					tris.append(p.y)
					tris.append(p.z)
		g.free()
		var f := FileAccess.open(dir + "/" + glb.replace("/", "__") + ".tri", FileAccess.WRITE)
		f.store_buffer(tris.to_byte_array())
		f.close()
		index[wid]["file"] = glb.replace("/", "__") + ".tri"
		index[wid]["gf"] = gf
	var fi := FileAccess.open(dir + "/guns.json", FileAccess.WRITE)
	fi.store_string(JSON.stringify(index, " "))
	fi.close()
	# the arms
	var rig := Humanoid.build("Male_Peasant", Color(0.42, 0.55, 0.95), Color(0.9, 0.78, 0.7))
	Game.main.add_child(rig)
	var skel := rig.find_child("Skeleton3D", true, false) as Skeleton3D
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		(mi as MeshInstance3D).visible = String(mi.name).ends_with("_Arms")
	var ap := rig.get_node("AnimationPlayer") as AnimationPlayer
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.0, true)
	ap.advance(0.0)
	skel.force_update_all_bone_transforms()
	var bones: Array = []
	for i in skel.get_bone_count():
		bones.append({"name": skel.get_bone_name(i), "parent": skel.get_bone_parent(i), "rest": _xf(skel.get_bone_rest(i)),
			"pose": _xf(skel.get_bone_pose(i)), "gpose": _xf(skel.get_bone_global_pose(i))})
	var meshes: Array = []
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		if not String(m.name).ends_with("_Arms") or m.mesh == null or m.skin == null:
			continue
		var binds: Array = []
		for k in m.skin.get_bind_count():
			var b := m.skin.get_bind_bone(k)
			if b < 0:
				b = skel.find_bone(m.skin.get_bind_name(k))
			binds.append({"bone": b, "pose": _xf(m.skin.get_bind_pose(k))})
		var surfs: Array = []
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var vv := PackedFloat32Array()
			for p in v:
				vv.append(p.x)
				vv.append(p.y)
				vv.append(p.z)
			var bo = arr[Mesh.ARRAY_BONES]
			var we = arr[Mesh.ARRAY_WEIGHTS]
			var ix = arr[Mesh.ARRAY_INDEX]
			surfs.append({"v": Array(vv), "b": Array(bo) if bo != null else [], "w": Array(we) if we != null else [], "i": Array(ix) if ix != null else []})
		meshes.append({"name": String(m.name), "binds": binds, "surfs": surfs})
	var out := {"bones": bones, "meshes": meshes, "skel_xf": _xf(skel.transform)}
	var fr := FileAccess.open(dir + "/rig.json", FileAccess.WRITE)
	fr.store_string(JSON.stringify(out))
	fr.close()
	# a check on the skinning: the right hand's index finger bent, the left's thumb, and every arm vertex where Godot
	# has it then (tools/hold/solve.py must put them in the same places)
	var fc := FingerCurl.new()
	skel.add_child(fc)
	fc.setup_joints(skel, "r", [0.4, 0.5, 0.6, 0.1, 0.2, 0.3, 0.0, 0.0, 0.0, 0.7, 0.7, 0.7, 0.3, 0.2, 0.1, 0.25, -0.3, 0.15])
	await Game.main.get_tree().process_frame
	await Game.main.get_tree().process_frame
	ClipAudit.watch(skel)
	await Game.main.get_tree().process_frame
	await Game.main.get_tree().process_frame
	var bp: Array = []
	for i in skel.get_bone_count():
		bp.append(_xf(ClipAudit.poses[i] if ClipAudit.poses.size() > i else skel.get_bone_global_pose(i)))
	var sk := ClipAudit.skinned(skel)
	var chk := {"gpose": bp, "skel_global": _xf(skel.global_transform), "r": [], "l": []}
	for s in ["l", "r"]:
		var a: Array = []
		for p in sk[s]:
			a.append([p.x, p.y, p.z])
		chk[s] = a
	var fcx := FileAccess.open(dir + "/check.json", FileAccess.WRITE)
	fcx.store_string(JSON.stringify(chk))
	fcx.close()
	print("HOLDEXPORT %d guns, %d models, %d bones" % [index.size(), done.size(), bones.size()])

# (build 72) --holdshots=DIR [--only=a,b]: every gun in your hands at the screen's own size: from your eye, the gun
# hand from outside, the support hand from below and outside, and four moments of a reload from your eye; how far
# each hand is in the gun at rest and through the reload (ClipAudit), and where each palm is on the screen
static func shots(dir: String, only: String) -> void:
	var main: Node = Game.main
	var player = main.player
	DirAccess.make_dir_recursive_absolute(dir)
	var ids: Array = []
	for k in Game.DB.items:
		if String(Game.item(k).get("t", "")) == "weapon" and not preload("res://scripts/player.gd").model_for(String(k)).is_empty():
			ids.append(String(k))
	ids.sort()
	if only != "":
		ids = Array(only.split(","))
	var sc := Camera3D.new()
	main.add_child(sc)
	sc.near = 0.01
	var ca := ClipAudit.new()
	var tree: SceneTree = main.get_tree()
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	var worst := {"rest": 0, "reload": 0}
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		Game.mag = 0
		player.weapon_changed()
		player.cam.current = true
		player.vm_squeeze = true
		for i in 20:
			await tree.process_frame
		main.get_viewport().get_texture().get_image().save_png(dir + "/fp_" + wid + ".png")
		var vm: Viewmodel = player.vm
		var sk: Skeleton3D = vm.skel
		ClipAudit.watch(sk)
		ca.build_gun(main, vm.gun)
		# (the new shape only counts in the physics space after a physics step: measured before one, the
		# last gun's shape was what the rays met, and the first measure of each gun came out clear)
		for i in 3:
			await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		var m0: Dictionary = ca.measure(sk)
		var pr: Vector3 = vm.r_tgt.global_transform * Viewmodel.PALM_R
		var pl: Vector3 = vm.ik_tgt.global_transform * Viewmodel.PALM_L
		# (the final pose, as the skeleton finished it: read afterwards, the IK's work is gone)
		var hr: Vector3 = sk.global_transform * (ClipAudit.poses[sk.find_bone("hand_r")] as Transform3D).origin
		var hl: Vector3 = sk.global_transform * (ClipAudit.poses[sk.find_bone("hand_l")] as Transform3D).origin
		var rr: Basis = (sk.global_transform.basis * (ClipAudit.poses[sk.find_bone("hand_r")] as Transform3D).basis).orthonormalized()
		var tr: Basis = vm.r_tgt.global_transform.basis.orthonormalized()
		var sr: Vector2 = player.cam.unproject_position(pr) / vs
		var sl: Vector2 = player.cam.unproject_position(pl) / vs
		var line := "HOLDSHOT %s rest in-gun r %d (%.1f mm) l %d (%.1f mm); hands off target r %.1f mm (%.1f deg) l %.1f mm; palms on screen r (%.2f, %.2f) l (%.2f, %.2f)" % [wid,
			int(m0.r), float(m0.dr) * 1000.0, int(m0.l), float(m0.dl) * 1000.0, hr.distance_to(vm.r_tgt.global_position) * 1000.0, rad_to_deg((rr.inverse() * tr).get_rotation_quaternion().get_angle()), hl.distance_to(vm.ik_tgt.global_position) * 1000.0, sr.x, sr.y, sl.x, sl.y]
		worst.rest = maxi(int(worst.rest), int(m0.r) + int(m0.l))
		# from outside (drawn unsqueezed)
		player.vm_squeeze = false
		await tree.process_frame
		await tree.process_frame
		var cb: Basis = player.cam.global_basis
		var gp: Vector3 = vm.r_tgt.global_transform * Viewmodel.PALM_R
		var lp: Vector3 = vm.ik_tgt.global_transform * Viewmodel.PALM_L
		var views := [["rout", gp + cb.x * 0.3 + cb.y * 0.05 + cb.z * 0.05, gp, cb.y], ["rin", gp - cb.x * 0.32 - cb.z * 0.12 + cb.y * 0.02, gp, cb.y],
			["lbelow", lp - cb.y * 0.32 - cb.x * 0.08 + cb.z * 0.05, lp, -cb.z], ["lout", lp - cb.x * 0.32 + cb.y * 0.04, lp, cb.y],
			["whole", (gp + lp) * 0.5 + cb.x * 0.55 + cb.y * 0.15 + cb.z * 0.1, (gp + lp) * 0.5, cb.y]]
		for v in views:
			sc.global_position = v[1]
			sc.look_at(v[2], v[3])
			sc.fov = 50.0 if v[0] != "whole" else 55.0
			sc.current = true
			await tree.process_frame
			await tree.process_frame
			main.get_viewport().get_texture().get_image().save_png(dir + "/%s_%s.png" % [v[0], wid])
		player.cam.current = true
		player.vm_squeeze = true
		await tree.process_frame
		if OS.get_cmdline_user_args().has("--norl"):
			print(line)
			continue
		# a reload, stepped through (each moment held still and measured: a moving gun measured a frame late reads as
		# deep in the hand), caught at four moments from the eye and from outside
		Game.mag = 0
		vm.reload(1.6)
		if vm.rl_tw:
			vm.rl_tw.kill()
		var marks := [0.25, 0.45, 0.65, 0.8]
		var rworst := {"r": 0, "l": 0, "dr": 0.0, "dl": 0.0, "by": {}, "t": 0.0}
		var steps := 30
		for si in steps + 1:
			var tt := float(si) / float(steps)
			vm._rl(tt)
			await tree.process_frame
			await tree.process_frame
			var mm: Dictionary = ca.measure(sk)
			if int(mm.r) + int(mm.l) > int(rworst.r) + int(rworst.l):
				rworst.by = mm.get("by", {})
				rworst.t = tt
			for s in ["r", "l"]:
				rworst[s] = maxi(int(rworst[s]), int(mm[s]))
				rworst["d" + s] = maxf(float(rworst["d" + s]), float(mm["d" + s]))
		for mi in marks.size():
			vm._rl(float(marks[mi]))
			await tree.process_frame
			await tree.process_frame
			main.get_viewport().get_texture().get_image().save_png(dir + "/rl%d_%s.png" % [mi, wid])
			player.vm_squeeze = false
			var cb2: Basis = player.cam.global_basis
			var mid2: Vector3 = (vm.r_tgt.global_position + vm.ik_tgt.global_position) * 0.5
			sc.global_position = mid2 + cb2.x * 0.5 + cb2.y * 0.12 + cb2.z * 0.15
			sc.look_at(mid2, cb2.y)
			sc.fov = 55.0
			sc.current = true
			await tree.process_frame
			await tree.process_frame
			main.get_viewport().get_texture().get_image().save_png(dir + "/rlx%d_%s.png" % [mi, wid])
			sc.global_position = mid2 - cb2.x * 0.5 - cb2.y * 0.2 + cb2.z * 0.1
			sc.look_at(mid2, cb2.y)
			await tree.process_frame
			await tree.process_frame
			main.get_viewport().get_texture().get_image().save_png(dir + "/rly%d_%s.png" % [mi, wid])
			player.cam.current = true
			player.vm_squeeze = true
		vm._rl_end()
		line += "; reload in-gun at worst r %d (%.1f mm) l %d (%.1f mm) at %.2f %s; at rest %s" % [int(rworst.r), float(rworst.dr) * 1000.0, int(rworst.l), float(rworst.dl) * 1000.0, float(rworst.t), str(rworst.by), str(m0.get("by", {}))]
		worst.reload = maxi(int(worst.reload), int(rworst.r) + int(rworst.l))
		print(line)
	print("HOLDSHOTS %d guns, worst in-gun at rest %d, in a reload %d" % [ids.size(), int(worst.rest), int(worst.reload)])

# (build 72) --holdaudit [--only=ids]: each gun's arms against it at rest and all through a reload stepped finely
# (--auditsteps=, 60 by default), which bones are in and how deep: one HOLDAUDIT line a gun. --poles=x,y,z;x,y,z;...
# tries each elbow pole (the viewmodel's own space; --poleside=l for the support arm) and reports a line for each.
static func audit(only: String) -> void:
	var main: Node = Game.main
	var player = main.player
	var ids: Array = []
	for k in Game.DB.items:
		if String(Game.item(k).get("t", "")) == "weapon" and not preload("res://scripts/player.gd").model_for(String(k)).is_empty():
			ids.append(String(k))
	ids.sort()
	if only != "":
		ids = Array(only.split(","))
	var steps := int(Viewmodel._arg("auditsteps", "60"))
	var side := Viewmodel._arg("poleside", "r")
	var poles: Array = [null]
	var ps := Viewmodel._arg("poles", "")
	if ps != "":
		for q in ps.split(";"):
			var v := q.split(",")
			poles.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
	var ca := ClipAudit.new()
	var tree: SceneTree = main.get_tree()
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		Game.mag = 0
		player.weapon_changed()
		player.cam.current = true
		player.vm_squeeze = not OS.get_cmdline_user_args().has("--nosqueeze")
		for i in 8:
			await tree.process_frame
		var vm: Viewmodel = player.vm
		var sk: Skeleton3D = vm.skel
		if vm.ikr == null:
			print("HOLDAUDIT %s no arms' IK (melee?)" % wid)
			continue
		ClipAudit.watch(sk)
		ca.build_gun(main, vm.gun)
		# (the new shape only counts in the physics space after a physics step: measured before one, the
		# last gun's shape was what the rays met, and the first measure of each gun came out clear)
		for i in 3:
			await tree.physics_frame
		var skv: Transform3D = (vm.rig.transform * vm._skel_xf()).affine_inverse()
		var ik: ArmIK = vm.ikr if side == "r" else vm.ikl
		var p0: Vector3 = ik.pole
		for pole in poles:
			ik.pole = p0 if pole == null else skv * (pole as Vector3)
			await tree.process_frame
			await tree.process_frame
			var m0: Dictionary = ca.measure(sk)
			if OS.get_cmdline_user_args().has("--handdbg"):
				var hb := sk.find_bone("hand_r")
				var hp: Transform3D = vm.mount.global_transform.affine_inverse() * sk.global_transform * (ClipAudit.poses[hb] as Transform3D)
				print("HANDDBG ", wid, " bone ", hp, " scale ", hp.basis.get_scale(), " target ", vm.r_tgt.transform)
				var hgp: Transform3D = ClipAudit.poses[hb]
				var rels := {}
				for bi in sk.get_bone_count():
					var nm := sk.get_bone_name(bi)
					if nm.ends_with("_r") and (nm.begins_with("index") or nm.begins_with("middle") or nm.begins_with("ring") or nm.begins_with("pinky") or nm.begins_with("thumb")):
						var rl: Transform3D = hgp.affine_inverse() * (ClipAudit.poses[bi] as Transform3D)
						rels[nm] = [rl.origin.x, rl.origin.y, rl.origin.z, rl.basis.x.x, rl.basis.x.y, rl.basis.x.z, rl.basis.y.x, rl.basis.y.y, rl.basis.y.z, rl.basis.z.x, rl.basis.z.y, rl.basis.z.z]
				var f := FileAccess.open("/tmp/trg/handrel_%s.json" % wid, FileAccess.WRITE)
				f.store_string(JSON.stringify(rels))
				f.close()
			Game.mag = 0
			vm.reload(1.6)
			if vm.rl_tw:
				vm.rl_tw.kill()
			var w := {"n": 0, "dr": 0.0, "dl": 0.0, "t": 0.0, "by": {}}
			var dmax := 0.0
			for si in steps + 1:
				var t := float(si) / float(steps)
				vm._rl(t)
				await tree.process_frame
				await tree.process_frame
				var m: Dictionary = ca.measure(sk)
				var n := int(m.r) + int(m.l)
				dmax = maxf(dmax, maxf(float(m.dr), float(m.dl)))
				if n > int(w.n):
					w = {"n": n, "dr": float(m.dr), "dl": float(m.dl), "t": t, "by": m.get("by", {})}
			vm._rl_end()
			await tree.process_frame
			await tree.process_frame
			print("HOLDAUDIT %s pole %s rest r %d (%.1f mm) l %d (%.1f mm) %s; reload worst %d at %.3f (r %.1f l %.1f mm, deepest %.1f) %s" % [wid,
				"default" if pole == null else "%.2f,%.2f,%.2f" % [pole.x, pole.y, pole.z], int(m0.r), float(m0.dr) * 1000.0, int(m0.l), float(m0.dl) * 1000.0,
				JSON.stringify(m0.get("by", {})), int(w.n), float(w.t), float(w.dr) * 1000.0, float(w.dl) * 1000.0, dmax * 1000.0, JSON.stringify(w.by)])
		ik.pole = p0

# (build 72) --holdfix [--only=ids]: each gun's arms got out of it in the game itself, where the forearm's own pose
# (the IK's, which tools/hold doesn't model) moves the wrist's skin and the thumb's root too. For each arm with
# anything more than 1 mm in at rest: first its elbow (a set of poles), then the hand slid and turned by millimetres
# and degrees and its fingers opened or closed a little, a pattern search on the depth of everything in, kept near
# where it was (and the index near its trigger). One HOLDFIX line per arm changed: its target in the mount's frame
# (12 numbers, as holds.json), its joints, its pole; tools/hold/fixmerge.py folds them into holds.json.
const POLES_LONG_R := [Vector3(0.45, -1.0, 0.25), Vector3(0.8, -1.0, 0.25), Vector3(1.3, -1.0, 0.25), Vector3(0.45, -1.0, -0.3),
	Vector3(0.8, -1.0, -0.3), Vector3(0.8, -1.0, 0.8), Vector3(0.45, -1.6, 0.25), Vector3(1.0, -0.5, 0.25), Vector3(0.2, -1.0, 0.25),
	Vector3(1.3, -0.4, -0.2), Vector3(0.8, -1.6, -0.3), Vector3(1.6, -1.0, 0.6)]
const POLES_LONG_L := [Vector3(-0.45, -1.0, 0.1), Vector3(-0.8, -1.0, 0.1), Vector3(-1.3, -1.0, 0.1), Vector3(-0.45, -1.0, -0.4),
	Vector3(-0.45, -1.0, 0.6), Vector3(-0.8, -0.5, 0.1), Vector3(-0.2, -1.0, 0.1), Vector3(-0.45, -1.6, 0.1)]

static func _cost(ca: ClipAudit, sk: Skeleton3D, side: String) -> Dictionary:
	var m: Dictionary = ca.measure(sk)
	return {"n": int(m[side]), "s": float(m.get("s" + side, 0.0)), "d": float(m["d" + side]), "by": m.get("by", {})}

static func _pad(vm: Viewmodel, sk: Skeleton3D) -> Vector3:
	var a := sk.find_bone("index_03_r")
	var b := sk.find_bone("index_04_leaf_r")
	var p: Vector3 = ((ClipAudit.poses[a] as Transform3D).origin + (ClipAudit.poses[b] as Transform3D).origin) * 0.5
	return vm.mount.global_transform.affine_inverse() * (sk.global_transform * p)

static func fix(only: String) -> void:
	var main: Node = Game.main
	var player = main.player
	var ids: Array = Array(only.split(",")) if only != "" else []
	var ca := ClipAudit.new()
	ca.min_d = 0.001
	var tree: SceneTree = main.get_tree()
	var H := Viewmodel.holds()
	# (how far a hand may slide, mm, and turn, degrees: --fixlim=t,r)
	var fl := Viewmodel._arg("fixlim", "6,8").split(",")
	var lim_t := float(fl[0])
	var lim_r := float(fl[1])
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		Game.mag = 0
		player.weapon_changed()
		player.cam.current = true
		player.vm_squeeze = true
		for i in 8:
			await tree.process_frame
		var vm: Viewmodel = player.vm
		var sk: Skeleton3D = vm.skel
		ClipAudit.watch(sk)
		ca.build_gun(main, vm.gun)
		# (the new shape only counts in the physics space after a physics step: measured before one, the
		# last gun's shape was what the rays met, and the first measure of each gun came out clear)
		for i in 3:
			await tree.physics_frame
		var glb := vm.hold_glb
		var h: Dictionary = H.get(glb, {})
		var skv: Transform3D = (vm.rig.transform * vm._skel_xf()).affine_inverse()
		for side in ["r", "l"]:
			var tgt: Node3D = vm.r_tgt if side == "r" else vm.ik_tgt
			var ik: ArmIK = vm.ikr if side == "r" else vm.ikl
			var J0: Array = (h.get("j" + side, []) as Array).duplicate()
			if J0.size() < 18:
				continue
			var base: Transform3D = tgt.transform
			await tree.process_frame
			await tree.process_frame
			var c0 := _cost(ca, sk, side)
			if c0.n == 0:
				print("HOLDFIX %s %s clear" % [wid, side])
				continue
			# the elbow first, if the arm itself is in
			var pole_v: Variant = null
			var arm_in := false
			for k in (c0.by as Dictionary):
				if (String(k).begins_with("lowerarm") or String(k).begins_with("upperarm")) and String(k).ends_with("_" + side):
					arm_in = true
			var pole0: Vector3 = ik.pole
			if arm_in and vm.l_long:
				var best := c0
				var cands: Array = (POLES_LONG_R if side == "r" else POLES_LONG_L).duplicate()
				# (round the pole it has, too: a gun can have its own, like the sniper's)
				var own: Vector3 = skv.affine_inverse() * pole0
				for dv in [Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0.4, 0), Vector3(0, -0.4, 0), Vector3(0, 0, 0.4), Vector3(0, 0, -0.4)]:
					cands.append(own + dv)
				for pv in cands:
					ik.pole = skv * (pv as Vector3)
					await tree.process_frame
					await tree.process_frame
					var c := _cost(ca, sk, side)
					if c.s < best.s - 0.0002:
						best = c
						pole_v = pv
				if pole_v != null:
					ik.pole = skv * (pole_v as Vector3)
				else:
					ik.pole = pole0
				c0 = best
			# then the hand and its fingers: [dx, dy, dz] mm, [rx, ry, rz] degrees, five fingers' closing (radians)
			var p := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			var step := [1.5, 1.5, 1.5, 2.0, 2.0, 2.0, 0.06, 0.06, 0.06, 0.06, 0.06]
			var pad0 := _pad(vm, sk) if side == "r" else Vector3.ZERO
			var apply := func(q: Array) -> Array:
				var b := Basis.from_euler(Vector3(deg_to_rad(q[3]), deg_to_rad(q[4]), deg_to_rad(q[5])))
				var o: Vector3 = base.origin + Vector3(q[0], q[1], q[2]) * 0.001
				tgt.transform = Transform3D(b * base.basis, o)
				var J := J0.duplicate()
				for f in 5:
					for j in 3:
						J[f * 3 + j] = float(J0[f * 3 + j]) + float(q[6 + f])
				if side == "r":
					vm.joints([], J)
				else:
					vm.joints(J, [])
				return J
			var score := func(c: Dictionary, q: Array, pad: Vector3) -> float:
				var mv := Vector3(q[0], q[1], q[2]).length() * 0.15 + Vector3(q[3], q[4], q[5]).length() * 0.08
				var fj := 0.0
				for f in 5:
					fj += absf(q[6 + f]) * 4.0
				var tp := maxf(0.0, (pad.distance_to(pad0) - 0.002) * 1000.0) * 0.4 if side == "r" else 0.0
				return float(c.s) * 1000.0 * 4.0 + mv + fj + tp
			var cur: float = score.call(c0, p, pad0)
			var cur_c := c0
			var evals := 0
			while evals < 160:
				var moved := false
				for i in p.size():
					for sg in [1.0, -1.0]:
						var q := p.duplicate()
						q[i] = float(q[i]) + sg * float(step[i])
						if i < 3 and absf(q[i]) > lim_t or (i >= 3 and i < 6 and absf(q[i]) > lim_r) or (i >= 6 and absf(q[i]) > 0.35):
							continue
						apply.call(q)
						await tree.process_frame
						await tree.process_frame
						evals += 1
						var c := _cost(ca, sk, side)
						var sc: float = score.call(c, q, _pad(vm, sk) if side == "r" else Vector3.ZERO)
						if sc < cur - 0.01:
							cur = sc
							cur_c = c
							p = q
							moved = true
							break
					if moved:
						break
				if not moved:
					var small := true
					for i in step.size():
						step[i] = float(step[i]) * 0.5
						if i < 6 and float(step[i]) > 0.3:
							small = false
					if small or int(cur_c.n) == 0 and float(step[0]) < 0.8:
						break
			var J: Array = apply.call(p)
			await tree.process_frame
			await tree.process_frame
			var cf := _cost(ca, sk, side)
			var t: Transform3D = tgt.transform
			var a12 := [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
			print("HOLDFIX %s %s %s" % [wid, side, JSON.stringify({"glb": glb, "before": [c0.n, snappedf(float(c0.d) * 1000.0, 0.1)], "after": [cf.n, snappedf(float(cf.d) * 1000.0, 0.1)], "by": cf.by,
				"p": p, "xf": a12, "j": J, "pole": [pole_v.x, pole_v.y, pole_v.z] if pole_v != null else null, "evals": evals})])

# (build 72) --holdpath [--only=ids]: each gun's reload got clear of it in the game: the support hand's way off the
# gun and back (its first move off and how far left it goes down, holds.json "rl_off"/"rl_ddx"; from a gun's side,
# "rl_out") tried from a set, then its way off the hold ("leave": direction, and which fingers open), each measured
# only over the part of the reload it changes, finely. One HOLDPATH line a gun: what was chosen, before and after.
static func _rl_scan(vm: Viewmodel, ca: ClipAudit, sk: Skeleton3D, ranges: Array, dt: float) -> Dictionary:
	var tree: SceneTree = Game.main.get_tree()
	Game.mag = 0
	vm.reload(1.6)
	if vm.rl_tw:
		vm.rl_tw.kill()
	var out := {"sum": 0, "n": 0, "t": 0.0, "by": {}, "d": 0.0}
	for rg in ranges:
		var t: float = rg[0]
		while t <= float(rg[1]) + 0.0001:
			vm._rl(t)
			await tree.process_frame
			await tree.process_frame
			var m: Dictionary = ca.measure(sk)
			var n := int(m.r) + int(m.l)
			out.sum = int(out.sum) + n
			out.d = maxf(float(out.d), maxf(float(m.dr), float(m.dl)))
			if n > int(out.n):
				out.n = n
				out.t = t
				out.by = m.get("by", {})
			t += dt
	vm._rl_end()
	await tree.process_frame
	await tree.process_frame
	return out

static func paths(only: String) -> void:
	var main: Node = Game.main
	var player = main.player
	var ids: Array = Array(only.split(","))
	var ca := ClipAudit.new()
	ca.min_d = 0.001
	var tree: SceneTree = main.get_tree()
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		Game.mag = 0
		player.weapon_changed()
		player.cam.current = true
		player.vm_squeeze = true
		for i in 8:
			await tree.process_frame
		var vm: Viewmodel = player.vm
		var sk: Skeleton3D = vm.skel
		ClipAudit.watch(sk)
		ca.build_gun(main, vm.gun)
		# (the new shape only counts in the physics space after a physics step: measured before one, the
		# last gun's shape was what the rays met, and the first measure of each gun came out clear)
		for i in 3:
			await tree.physics_frame
		var h: Dictionary = vm.hold
		var kind := String(h.get("m", ["mag"])[0])
		var side_kind := kind in ["wheel", "break", "rocket"]
		var shells := kind == "shells"
		var keys := ["rl_off", "rl_ddx", "rl_out", "leave"]
		var orig := {}
		for k in keys:
			if h.has(k):
				orig[k] = h[k]
		var whole: Dictionary = await _rl_scan(vm, ca, sk, [[0.0, 1.0]], 1.0 / 80.0)
		if int(whole.sum) == 0:
			print("HOLDPATH %s %s" % [wid, JSON.stringify({"glb": vm.hold_glb, "before": [0, 0.0, 0.0, 0, {}], "after": [0, 0.0, 0.0, 0, {}], "chosen": {}})])
			continue
		# the way off and down, and back up and on
		var r_off := [[0.04, 0.32], [0.7, 0.96]] if not shells else [[0.04, 0.3], [0.7, 0.9]]
		var offs := [{}, {"rl_off": [-0.10, -0.08, 0.0], "rl_ddx": -0.10}, {"rl_off": [-0.12, -0.04, -0.04], "rl_ddx": -0.12},
			{"rl_off": [-0.05, -0.12, -0.06], "rl_ddx": -0.05}, {"rl_off": [-0.16, 0.0, 0.0], "rl_ddx": -0.16},
			{"rl_off": [-0.08, -0.10, 0.05], "rl_ddx": -0.08}, {"rl_off": [-0.03, -0.14, -0.03], "rl_ddx": -0.03}]
		var best_v := {}
		var best: Dictionary = {}
		for v in offs:
			for k in ["rl_off", "rl_ddx"]:
				if (v as Dictionary).has(k):
					h[k] = v[k]
				elif orig.has(k):
					h[k] = orig[k]
				else:
					h.erase(k)
			var r: Dictionary = await _rl_scan(vm, ca, sk, r_off, 0.008)
			if best.is_empty() or int(r.sum) < int(best.sum):
				best = r
				best_v = v
			if int(r.sum) == 0:
				break
		for k in ["rl_off", "rl_ddx"]:
			if best_v.has(k):
				h[k] = best_v[k]
			elif orig.has(k):
				h[k] = orig[k]
			else:
				h.erase(k)
		if side_kind and int(best.sum) > 0:
			for o in [0.06, 0.12, 0.18]:
				h["rl_out"] = o
				var rb: Dictionary = await _rl_scan(vm, ca, sk, r_off, 0.008)
				if int(rb.sum) < int(best.sum):
					best = rb
					best_v = best_v.duplicate()
					best_v["rl_out"] = o
				if int(rb.sum) == 0:
					break
			if best_v.has("rl_out"):
				h["rl_out"] = best_v["rl_out"]
			else:
				h.erase("rl_out")
		# the way off the hold
		var r_lv := [[0.0, 0.1], [0.84, 1.0]] if not shells else [[0.0, 0.1], [0.8, 0.9]]
		var lb: Dictionary = await _rl_scan(vm, ca, sk, r_lv, 0.006)
		var lv0: Array = (h.get("leave", []) as Array).duplicate()
		var best_lv: Array = lv0
		if int(lb.sum) > 0 and lv0.size() >= 4:
			# (first the same way off, opening before or after it moves)
			for lm in [1, 2]:
				h["leave"] = [lv0[0], lv0[1], lv0[2], lv0[3], lm]
				vm.rl_open = []
				var r: Dictionary = await _rl_scan(vm, ca, sk, r_lv, 0.006)
				if int(r.sum) < int(lb.sum):
					lb = r
					best_lv = h["leave"]
			h["leave"] = best_lv
		if int(lb.sum) > 0:
			var lmb := int(best_lv[4]) if best_lv.size() >= 5 else 0
			var X: Vector3 = vm.l_rest.basis.x.normalized()
			var Y: Vector3 = vm.l_rest.basis.y.normalized()
			var dirs := [-X, (-X + Vector3.DOWN).normalized(), Vector3.DOWN, Vector3(-1, -1, 0).normalized(), -Y, (Vector3.DOWN + Vector3(0, 0, -1)).normalized()]
			for ost in [2, 0]:
				for d in dirs:
					h["leave"] = [d.x, d.y, d.z, ost, lmb]
					vm.rl_open = []
					var r: Dictionary = await _rl_scan(vm, ca, sk, r_lv, 0.006)
					if int(r.sum) < int(lb.sum):
						lb = r
						best_lv = h["leave"]
					if int(lb.sum) == 0:
						break
				if int(lb.sum) == 0:
					break
			h["leave"] = best_lv
			vm.rl_open = []
		var after: Dictionary = await _rl_scan(vm, ca, sk, [[0.0, 1.0]], 1.0 / 80.0)
		var chosen := {}
		for k in keys:
			if h.has(k):
				chosen[k] = h[k]
		print("HOLDPATH %s %s" % [wid, JSON.stringify({"glb": vm.hold_glb, "before": [whole.n, snappedf(float(whole.t), 0.001), snappedf(float(whole.d) * 1000.0, 0.1), whole.sum, whole.by],
			"after": [after.n, snappedf(float(after.t), 0.001), snappedf(float(after.d) * 1000.0, 0.1), after.sum, after.by], "chosen": chosen})])
		# (back as it was, for the next gun on the same model)
		for k in keys:
			if orig.has(k):
				h[k] = orig[k]
			else:
				h.erase(k)

# (build 72) --meleefix [--only=ids]: a melee weapon's hands got out of its handle in the game the way --holdfix does
# for guns: where anything of a hand is more than 1 mm in, a pattern search on the handle's place in the hand (grip_fix
# "m", mm), the thumb's swing and closing and each finger's opening, and on a two-handed haft the left hand's place
# along it ("ml") and its thumb. One HOLDMFIX line a weapon changed: its new "m", "jr", and "ml", "jl".
static func meleefix(only: String) -> void:
	var main: Node = Game.main
	var player = main.player
	var ids: Array = Array(only.split(","))
	var ca := ClipAudit.new()
	ca.min_d = 0.001
	var tree: SceneTree = main.get_tree()
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		player.weapon_changed()
		player.cam.current = true
		player.vm_squeeze = true
		for i in 12:
			await tree.process_frame
		var vm: Viewmodel = player.vm
		if vm == null or vm.gun == null or vm.melee_kind == "":
			continue
		var sk: Skeleton3D = vm.skel
		ClipAudit.watch(sk)
		ca.build_gun(main, vm.gun)
		# (the new shape only counts in the physics space after a physics step: measured before one, the
		# last gun's shape was what the rays met, and the first measure of each gun came out clear)
		for i in 3:
			await tree.physics_frame
		var fx: Dictionary = (Viewmodel.grip_fix().get(wid, {}) as Dictionary).duplicate(true)
		var two: bool = fx.has("jl")
		var m0 := Viewmodel._v3(fx.get("m"))
		var ml0 := Viewmodel._v3(fx.get("ml"))
		var jr0: Array = fx.get("jr", [])
		var jl0: Array = fx.get("jl", [])
		if jr0.size() < 18:
			print("HOLDMFIX %s no fit to start from" % wid)
			continue
		# [m dx, dy, dz (mm), thumb swing z, y, thumb closing, fingers' opening r (4), ml dx, dy, dz (mm), left thumb swing z, y, closing, left fingers' opening]
		var p := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var step := [1.5, 1.5, 1.5, 0.1, 0.1, 0.1, 0.06, 0.06, 0.06, 0.06, 1.5, 1.5, 1.5, 0.1, 0.1, 0.1, 0.06]
		var n_use := 17 if two else 10
		var apply := func(q: Array) -> Array:
			vm.melee_nudge(m0 + Vector3(q[0], q[1], q[2]) * 0.001)
			var JR := jr0.duplicate()
			JR[15] = float(jr0[15]) + float(q[3])
			JR[16] = float(jr0[16]) + float(q[4])
			for j in 3:
				JR[12 + j] = maxf(0.0, float(jr0[12 + j]) + float(q[5]))
			for f in 4:
				for j in 3:
					JR[f * 3 + j] = maxf(0.0, float(jr0[f * 3 + j]) - float(q[6 + f]))
			var JL := jl0.duplicate()
			if two:
				vm.melee_lnudge(ml0 + Vector3(q[10], q[11], q[12]) * 0.001)
				JL[15] = float(jl0[15]) + float(q[13])
				JL[16] = float(jl0[16]) + float(q[14])
				for j in 3:
					JL[12 + j] = maxf(0.0, float(jl0[12 + j]) + float(q[15]))
				for f in 4:
					for j in 3:
						JL[f * 3 + j] = maxf(0.0, float(jl0[f * 3 + j]) - float(q[16]))
			vm.joints(JL if two else [], JR)
			return [JR, JL]
		var cost := func() -> Dictionary:
			var m: Dictionary = ca.measure(sk)
			var hs := 0.0
			var hn := 0
			var by: Dictionary = m.get("by", {})
			return {"s": float(m.get("sr", 0.0)) + float(m.get("sl", 0.0)), "n": int(m.r) + int(m.l), "by": by, "d": maxf(float(m.dr), float(m.dl))}
		var score := func(c: Dictionary, q: Array) -> float:
			var mv := Vector3(q[0], q[1], q[2]).length() * 0.25 + Vector3(q[10], q[11], q[12]).length() * 0.25
			var jv := 0.0
			for i in [3, 4, 5, 13, 14, 15]:
				jv += absf(q[i]) * 3.0
			for i in [6, 7, 8, 9, 16]:
				jv += absf(q[i]) * 6.0
			return float(c.s) * 4000.0 + mv + jv
		apply.call(p)
		for i in 3:
			await tree.process_frame
		var c0: Dictionary = cost.call()
		if int(c0.n) == 0:
			print("HOLDMFIX %s clear" % wid)
			continue
		var cur: float = score.call(c0, p)
		var cur_c := c0
		var evals := 0
		while evals < 220:
			var moved := false
			for i in n_use:
				for sg in [1.0, -1.0]:
					var q := p.duplicate()
					q[i] = float(q[i]) + sg * float(step[i])
					if (i in [0, 1, 2, 10, 11, 12] and absf(q[i]) > 10.0) or (i in [3, 4, 13, 14] and absf(q[i]) > 0.5) or (i in [5, 15] and absf(q[i]) > 0.5) or (i in [6, 7, 8, 9, 16] and (q[i] < 0.0 or q[i] > 0.4)):
						continue
					apply.call(q)
					await tree.process_frame
					await tree.process_frame
					evals += 1
					var c: Dictionary = cost.call()
					var sc: float = score.call(c, q)
					if sc < cur - 0.01:
						cur = sc
						cur_c = c
						p = q
						moved = true
						break
				if moved:
					break
			if not moved:
				var small := true
				for i in step.size():
					step[i] = float(step[i]) * 0.5
					if i in [0, 1, 2] and float(step[i]) > 0.3:
						small = false
				if small or int(cur_c.n) == 0:
					break
		var J: Array = apply.call(p)
		for i in 3:
			await tree.process_frame
		var cf: Dictionary = cost.call()
		var out := {"before": [c0.n, snappedf(float(c0.d) * 1000.0, 0.1)], "after": [cf.n, snappedf(float(cf.d) * 1000.0, 0.1)], "by": cf.by, "evals": evals,
			"m": [vm.melee_adj.x, vm.melee_adj.y, vm.melee_adj.z], "jr": J[0]}
		if two:
			out["ml"] = [vm.melee_lv.x, vm.melee_lv.y, vm.melee_lv.z]
			out["jl"] = J[1]
		print("HOLDMFIX %s %s" % [wid, JSON.stringify(out)])
