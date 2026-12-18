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
