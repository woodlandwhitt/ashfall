class_name Doors
extends Node3D
# Doors that are doors (build 26: "make them doors that swing like an actual door ... remove this half baked door
# concept where I can see into another room"). The old map stood a slab in its doorways: a leaf narrower and
# shorter than the opening, that you could see past into the next room, and that you could only "go through" (a
# jump to the other side, the slab staying shut). Every such doorway now has a real door: a panelled leaf on hinges,
# as wide and as tall as its opening, that swings open away from whoever opens it, stops short of whatever stands in
# its way, and swings shut again. The old slab is cut out of the room's model and its block taken out of the
# collision; the leaf is solid in its place. Townsfolk and companions open doors for themselves as they come to them
# and pull them to behind them. A locked door (the valley's four) is picked first, then opens like the rest.
#
# Which slabs are doors: the old map's solid boxes shaped like a door leaf (0.7 to 1.9 m wide, under 0.6 m deep,
# 1.6 to 2.4 m tall) that stand in a gap in a wall: rays along the wall from the slab meet a jamb on each side not far
# past its ends, and the way through is open on both sides. Two slabs side by side are a pair of doors, hinged on
# the outer jambs. The locked doors are the boxes the world's door list names.

static var inst: Doors
static var gone := {}            # the region's solids that were door slabs (their boxes are open doorways now)
var main
var doors: Array = []
var t := 0.0
var cut_tris := 0
var _q: PhysicsShapeQueryParameters3D
const OPEN := 100.0
const LAYER := 1

func setup(m) -> void:
	main = m
	inst = self
	name = "Doors"

# ---------------------------------------------------------------- finding the doorways
func scan() -> void:
	if main == null or not is_inside_tree():
		return
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var shapes: Array = main.solid_shapes
	var sol: Array = Game.region.get("solids", [])
	# the locked doors, by their boxes
	var locked := {}
	for ld in Game.W.get("doors", []):
		var col = ld.get("col")
		if col is Dictionary:
			locked[ld] = Rect2(float(col.x0), float(col.z0), float(col.x1) - float(col.x0), float(col.z1) - float(col.z0))
	var found: Array = []
	for i in sol.size():
		var s: Array = sol[i]
		var dx: float = float(s[1]) - float(s[0])
		var dz: float = float(s[3]) - float(s[2])
		var hh: float = float(s[5]) - float(s[4])
		var wide := maxf(dx, dz)
		var thin := minf(dx, dz)
		var ldoor = null
		var r := Rect2(float(s[0]), float(s[2]), dx, dz)
		for ld in locked:
			if (locked[ld] as Rect2).grow(0.05).encloses(r) and r.get_area() > (locked[ld] as Rect2).get_area() * 0.6:
				ldoor = ld
		if ldoor == null and (hh < 1.6 or hh > 2.4 or wide < 0.7 or wide > 1.9 or thin > 0.6):
			continue
		var y0 := float(s[4])
		var dbg: bool = OS.get_cmdline_user_args().has("--doordbg")
		var c := Vector3(r.get_center().x, y0, r.get_center().y)
		var a := Vector3(1, 0, 0) if dx >= dz else Vector3(0, 0, 1)
		var n := Vector3(0, 0, 1) if dx >= dz else Vector3(1, 0, 0)
		var mid := c + Vector3.UP * 1.0
		var slab: CollisionShape3D = shapes[i] if i < shapes.size() else null
		# (the floor under it stays: the box starts just above it)
		var box := AABB(Vector3(float(s[0]) - 0.04, y0 - 0.03, float(s[2]) - 0.04), Vector3(dx + 0.08, hh + 0.08, dz + 0.08))
		var cc := c
		var w := wide
		var wall := thin
		if ldoor == null:
			# the gap in the wall it stands in, or stands just in front of: walk across it, looking for the jambs
			var hits: Array = []
			for k in 53:
				var off := (k - 26) * 0.05
				var p := mid + n * off
				if _inside(space, p, slab):
					continue
				var d0 := _ray(space, p, -a, 1.45, slab)
				var d1 := _ray(space, p, a, 1.45, slab)
				if d0 < 0.0 or d1 < 0.0:
					continue
				var gw := d0 + d1
				var gc := p + a * (d1 - d0) * 0.5
				if gw < 0.7 or gw > 2.2 or absf((gc - mid).dot(a)) > 0.65:
					continue
				hits.append([off, gw, gc])
			if hits.is_empty():
				if dbg and OS.get_cmdline_user_args().has("--doorall"):
					print("DOOR? %d %s no gap" % [i, str(c)])
				continue
			# the wall: the run of steps through the gap nearest the slab, all finding the same width
			hits.sort_custom(func(x, y): return absf(float(x[0])) < absf(float(y[0])))
			var h0: Array = hits[0]
			var lo := float(h0[0])
			var hi := float(h0[0])
			var grew := true
			while grew:
				grew = false
				for hx in hits:
					if absf(float(hx[1]) - float(h0[1])) < 0.12:
						if absf(float(hx[0]) - (lo - 0.05)) < 0.01:
							lo -= 0.05
							grew = true
						elif absf(float(hx[0]) - (hi + 0.05)) < 0.01:
							hi += 0.05
							grew = true
			var mo := (lo + hi) * 0.5
			wall = clampf(hi - lo + 0.05, 0.06, 0.6)
			w = float(h0[1])
			cc = (h0[2] as Vector3) + n * (mo - float(h0[0]))
			# a doorway is a way through: open both sides of the wall
			var open := true
			for sg in [-1.0, 1.0]:
				var from: Vector3 = cc + n * float(sg) * (wall * 0.5 + 0.03)
				if _ray(space, from, n * sg, 0.7, slab) >= 0.0:
					open = false
			if not open:
				if dbg:
					print("DOOR? %d %s gap %.2f wide but shut off" % [i, str(cc), w])
				continue
			# and the wall stands taller than the slab: a lintel over it, or the jambs going on up past its top (a
			# run of ruined wall panels, each as tall as the next, is a wall, not a row of doors)
			var top := Vector3(cc.x, y0 + hh + 0.3, cc.z)
			var lintel := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(cc.x, y0 + 1.2, cc.z), top + Vector3.UP * 0.5, 1))
			var jl := _ray(space, top, -a, w * 0.5 + 0.35, slab)
			var jr := _ray(space, top, a, w * 0.5 + 0.35, slab)
			if lintel.is_empty() and (jl < 0.0 or jr < 0.0):
				if dbg:
					print("DOOR? %d %s no wall above it" % [i, str(cc)])
				continue
			cc.y = y0
		# (no lintel in the collision: the old map's doorways stand about 2.4 m)
		var h := clampf(hh + 0.5, 2.1, 2.45)
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(cc + Vector3.UP * 1.2, cc + Vector3.UP * 3.2, 1))
		if not up.is_empty():
			h = clampf(float(up.position.y) - y0, 1.9, 2.8)
		if dbg:
			print("DOOR %d %s %.2f x %.2f (wall %.2f) slab %s" % [i, str(cc), w, h, wall, str(Vector3(dx, hh, dz))])
		found.append({"c": cc, "a": a, "n": n, "w": w, "h": h, "y": y0, "solid": i, "want": 0.0, "by_npc": false,
			"t_auto": 0.0, "box": box, "id": "door:%d" % i, "hs": -1.0, "thin": wall, "ldoor": ldoor})
	# one opening found from two slabs (a locked door's, and a slab stood in front of it): one door
	var uniq: Array = []
	for d in found:
		var dup := false
		for e in uniq:
			var off: Vector3 = (e.c as Vector3) - (d.c as Vector3)
			if (d.a as Vector3).is_equal_approx(e.a) and absf(off.dot(d.n)) < 0.4 and absf(off.dot(d.a)) < 0.45 and absf(off.y) < 0.5:
				dup = true
				# the locked one keeps it; the other's slab goes too
				if d.ldoor != null and e.ldoor == null:
					d["also"] = e.solid
					d["box2"] = e.box
					uniq[uniq.find(e)] = d
				else:
					e["also"] = d.solid
					e["box2"] = d.box
				break
		if not dup:
			uniq.append(d)
	found = uniq
	# pairs: two leaves in one opening hang from its two outer jambs
	for d in found:
		for e in found:
			if d == e:
				continue
			var off: Vector3 = (e.c as Vector3) - (d.c as Vector3)
			if (d.a as Vector3).is_equal_approx(e.a) and absf(off.dot(d.n)) < 0.3 and absf(off.y) < 0.3 \
					and absf(off.dot(d.a)) < float(d.w) * 0.5 + float(e.w) * 0.5 + 0.2:
				# the one further along the wall hangs from its far side
				d.hs = 1.0 if off.dot(d.a) < 0.0 else -1.0
				d["pair"] = true
	# one wide locked door: a pair of leaves
	var more: Array = []
	for d in found:
		if float(d.w) > 1.45 and not d.has("pair"):
			var e: Dictionary = d.duplicate()
			var a: Vector3 = d.a
			var half: float = float(d.w) * 0.5
			d.c = (d.c as Vector3) - a * half * 0.5
			e.c = (e.c as Vector3) + a * half * 0.5
			d.w = half
			e.w = half
			d.hs = -1.0
			e.hs = 1.0
			e.id = String(d.id) + "b"
			d["mate"] = e
			e["mate"] = d
			more.append(e)
	found.append_array(more)
	gone.clear()
	for d in found:
		doors.append(d)
		var si: int = d.solid
		for sj in [si, int(d.get("also", -1))]:
			if sj < 0:
				continue
			gone[sj] = true
			if sj < shapes.size() and shapes[sj] != null:
				(shapes[sj] as CollisionShape3D).set_deferred("disabled", true)
		_build(d)
	# the slabs already loaded go now; chunks loaded later lose theirs as they come in
	for k in main.chunks.loaded:
		cut(main.chunks.loaded[k])
	print("DOORS ", summary())
	# for the pictures: the doors near you opened
	if OS.get_cmdline_user_args().has("--dooropen") and Game.player:
		await get_tree().create_timer(1.2).timeout
		for d in doors:
			if d.has("mate") and doors.find(d.mate) < doors.find(d):
				continue
			if (d.c as Vector3).distance_to(Game.player.global_position) < 7.0:
				toggle(d)

# whether a point is inside something solid (not the slab)
func _inside(space: PhysicsDirectSpaceState3D, p: Vector3, skip: CollisionShape3D) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	for hit in space.intersect_point(q, 4):
		var co := hit.collider as CollisionObject3D
		if co == null:
			continue
		var sn := co.shape_owner_get_owner(co.shape_find_owner(int(hit.shape)))
		if sn != skip:
			return true
	return false

# how far a ray goes before it meets something solid (not the slab itself): -1 if nothing within len
func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, len: float, skip: CollisionShape3D) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * len, 1)
	var o := from
	for tries in 3:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return -1.0
		var co := hit.collider as CollisionObject3D
		var sn: Node = null
		if co and int(hit.shape) >= 0:
			sn = co.shape_owner_get_owner(co.shape_find_owner(int(hit.shape)))
		if skip == null or sn != skip:
			return (hit.position as Vector3 - from).dot(dir)
		# through the slab and on
		o = hit.position + dir * 0.02
		q = PhysicsRayQueryParameters3D.create(o, from + dir * len, 1)
		q.hit_from_inside = false
	return -1.0

# ---------------------------------------------------------------- the old slab, cut out of the room's model
static func cut(root: Node) -> void:
	if inst == null or inst.doors.is_empty() or root == null:
		return
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not (m.mesh is ArrayMesh) or m.get_meta("door_cut", false) or inst.is_ancestor_of(m):
			continue
		var gab: AABB = m.global_transform * m.get_aabb()
		var boxes: Array = []
		for d in inst.doors:
			for bx in [d.box, d.get("box2")]:
				if bx is AABB and gab.intersects(bx):
					boxes.append(bx)
		if boxes.is_empty():
			continue
		m.set_meta("door_cut", true)
		# a piece of its own that is just the slab: hidden
		var inside := false
		for b in boxes:
			if (b as AABB).grow(0.08).encloses(gab):
				inside = true
		if inside:
			m.visible = false
			inst.cut_tris += 1
			continue
		cut_mesh_later(m, boxes, true, func(removed: int):
			if inst:
				inst.cut_tris += removed)

# build 34: the triangles of one mesh that lie wholly inside any of the boxes (world space) taken out of it; the floor
# under a box stays when keep_floor. How many went.
static func cut_mesh(m: MeshInstance3D, boxes: Array, keep_floor := false) -> int:
	var job := _cut_job(m, boxes, keep_floor)
	job["res"] = _cut_keeps(job.surfs, job.xf, boxes, keep_floor)
	return _cut_apply(job)

# (build 95, stutter) the same, with the triangle-by-triangle work done on a worker thread: a chunk coming in with a
# doorway or an old box in it spent 10 to 16 ms of its frame here. The mesh is read now; what to keep is worked out
# on a worker; the cut mesh goes in a frame or two later (Chunks polls cut_poll). done(removed) is called then.
static var cut_jobs: Array = []
static var CUT_ASYNC := not OS.get_cmdline_user_args().has("--cutsync")
static func cut_mesh_later(m: MeshInstance3D, boxes: Array, keep_floor: bool, done: Callable) -> void:
	if not CUT_ASYNC:
		done.call(cut_mesh(m, boxes, keep_floor))
		return
	var job := _cut_job(m, boxes, keep_floor)
	job["done"] = done
	var surfs: Array = job.surfs
	var xf: Transform3D = job.xf
	var out := {}
	job["out"] = out
	job["tid"] = WorkerThreadPool.add_task(func(): out["res"] = _cut_keeps(surfs, xf, boxes, keep_floor), false, "cut")
	cut_jobs.append(job)

# the finished jobs put in, a few at a time; all of them when asked (a test, or the scene going)
static func cut_poll(all := false) -> void:
	var i := 0
	var n := 0
	while i < cut_jobs.size():
		var job: Dictionary = cut_jobs[i]
		if all or WorkerThreadPool.is_task_completed(job.tid):
			WorkerThreadPool.wait_for_task_completion(job.tid)
			cut_jobs.remove_at(i)
			job["res"] = (job.out as Dictionary).get("res", [])
			var removed := _cut_apply(job)
			if (job.done as Callable).is_valid():
				(job.done as Callable).call(removed)
			n += 1
			if n >= 4 and not all:
				return
		else:
			i += 1

static func _cut_job(m: MeshInstance3D, boxes: Array, keep_floor: bool) -> Dictionary:
	var src := m.mesh as ArrayMesh
	var surfs: Array = []
	for si in src.get_surface_count():
		surfs.append([src.surface_get_primitive_type(si), src.surface_get_arrays(si), src.surface_get_material(si)])
	return {"m": m, "src": src, "surfs": surfs, "xf": m.global_transform}

# per surface: the indices to keep (null where a surface isn't triangles), and how many triangles went in all
static func _cut_keeps(surfs: Array, xf: Transform3D, boxes: Array, keep_floor: bool) -> Array:
	var keeps: Array = []
	var removed := 0
	for sf in surfs:
		if int(sf[0]) != Mesh.PRIMITIVE_TRIANGLES:
			keeps.append(null)
			continue
		var arr: Array = sf[1]
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			idx.resize(verts.size())
			for v in verts.size():
				idx[v] = v
		var gv := PackedVector3Array()
		gv.resize(verts.size())
		for v in verts.size():
			gv[v] = xf * verts[v]
		var keep := PackedInt32Array()
		for tt in idx.size() / 3:
			var i0 := idx[tt * 3]
			var i1 := idx[tt * 3 + 1]
			var i2 := idx[tt * 3 + 2]
			var gone := false
			# (the floor under it stays)
			var floor_tri := false
			for b in (boxes if keep_floor else []):
				var fb := b as AABB
				var fy: float = fb.position.y + 0.05
				# (build 41: the floor under that box, not every triangle in the world lower than some box anywhere)
				var cx := (gv[i0].x + gv[i1].x + gv[i2].x) / 3.0
				var cz := (gv[i0].z + gv[i1].z + gv[i2].z) / 3.0
				if cx < fb.position.x - 0.1 or cz < fb.position.z - 0.1 or cx > fb.end.x + 0.1 or cz > fb.end.z + 0.1:
					continue
				if gv[i0].y < fy and gv[i1].y < fy and gv[i2].y < fy:
					floor_tri = true
			for b in boxes:
				if floor_tri:
					break
				var bb := b as AABB
				if bb.has_point(gv[i0]) and bb.has_point(gv[i1]) and bb.has_point(gv[i2]):
					gone = true
					break
			if gone:
				removed += 1
			else:
				keep.append(i0)
				keep.append(i1)
				keep.append(i2)
		keeps.append(keep)
	return [keeps, removed]

static func _cut_apply(job: Dictionary) -> int:
	var res: Array = job.get("res", [])
	if res.is_empty():
		return 0
	var removed: int = res[1]
	# (gone meanwhile, or given another mesh since: nothing to put in)
	# (build 101: asked before it's put in a typed variable, which is an error in itself for a piece already freed: one
	# went to the log, stack and all, for every cut still in hand as its chunk was let go)
	if removed == 0 or not is_instance_valid(job.m) or (job.m as MeshInstance3D).mesh != job.src:
		return 0
	var m: MeshInstance3D = job.m
	var out := ArrayMesh.new()
	var keeps: Array = res[0]
	for si in (job.surfs as Array).size():
		var sf: Array = job.surfs[si]
		var arr: Array = sf[1]
		if keeps[si] == null:
			out.add_surface_from_arrays(int(sf[0]), arr)
			out.surface_set_material(out.get_surface_count() - 1, sf[2])
			continue
		var keep: PackedInt32Array = keeps[si]
		arr[Mesh.ARRAY_INDEX] = keep
		if keep.size() > 0:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(out.get_surface_count() - 1, sf[2])
	m.mesh = out
	if m.has_node("Vis"):
		Chunks.vis_shape(m)
	return removed

# ---------------------------------------------------------------- the door itself
static func _yaw_of(e: Vector3) -> float:
	return atan2(-e.z, e.x)

func _build(d: Dictionary) -> void:
	var a: Vector3 = d.a
	var hs: float = d.hs
	var w: float = d.w
	var h: float = float(d.h) - 0.015
	# (a pair meets in the middle with a hair between them)
	var lw := w - (0.012 if d.has("mate") or d.has("pair") else 0.025)
	var e := -a * hs                      # from the hinge, along the leaf
	var hinge := Node3D.new()
	hinge.name = "DoorHinge"
	add_child(hinge)
	hinge.global_position = (d.c as Vector3) + a * hs * (w * 0.5 - 0.008) + Vector3.UP * 0.01
	d["yaw0"] = _yaw_of(e)
	hinge.rotation = Vector3(0, float(d.yaw0), 0)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	hinge.add_child(leaf)
	leaf.position = Vector3(lw * 0.5, 0, 0)
	var kit := Frontier.Kit.new()
	var th := 0.045
	var locked: bool = d.ldoor != null
	kit.box("door_steel" if locked else "door_wood", Vector3(0, h * 0.5, 0), Vector3(lw, h, th), 0)
	# raised panels both faces: two tall below the lock rail, two short above; a heavier steel door gets ribs
	var px := lw * 0.5 - 0.11
	for fz in [-1.0, 1.0]:
		var z: float = fz * (th * 0.5 + 0.005)
		if locked:
			for ry in [0.35, 1.05, 1.75]:
				kit.box("door_rib", Vector3(0, ry * h / 2.1, z), Vector3(lw - 0.08, 0.06, 0.012), 0)
		else:
			var cols := 2 if lw > 0.78 else 1
			var pw := (lw - 0.22 - 0.08 * (cols - 1)) / cols
			for ci in cols:
				var cx := 0.0 if cols == 1 else (-1.0 if ci == 0 else 1.0) * (pw * 0.5 + 0.04)
				for pr in [[0.29, 0.4], [0.73, 0.32]]:
					var py: float = h * float(pr[0])
					var ph: float = h * float(pr[1])
					# the panel, and the moulding round it
					kit.box("door_panel", Vector3(cx, py, z), Vector3(pw - 0.05, ph - 0.05, 0.008), 0)
					for mv in [[0, ph * 0.5], [0, -ph * 0.5]]:
						kit.box("door_rail", Vector3(cx, py + float(mv[1]), z + fz * 0.004), Vector3(pw, 0.03, 0.016), 0)
					for mx in [-pw * 0.5, pw * 0.5]:
						kit.box("door_rail", Vector3(cx + mx, py, z + fz * 0.004), Vector3(0.03, ph, 0.016), 0)
		# the knob and its plate, on the side away from the hinge
		kit.box("brass", Vector3(px, 0.98, fz * (th * 0.5 + 0.006)), Vector3(0.05, 0.17, 0.008), 0)
		kit.box("brass", Vector3(px, 0.96, fz * (th * 0.5 + 0.038)), Vector3(0.055, 0.055, 0.05), 0)
	# the hinges themselves, on the hinge edge
	for hy in [0.25, h - 0.3]:
		kit.box("metal_dk", Vector3(-lw * 0.5 - 0.004, hy, 0), Vector3(0.02, 0.1, th + 0.012), 0)
	var vis := Node3D.new()
	leaf.add_child(vis)
	kit.commit(vis)
	var body := AnimatableBody3D.new()
	body.name = "DoorLeaf"
	body.collision_layer = LAYER
	body.sync_to_physics = true
	body.set_meta("door", String(d.id))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(lw - 0.02, h - 0.04, 0.07)
	cs.shape = bs
	cs.position = Vector3(0, h * 0.5 + 0.02, 0)
	body.add_child(cs)
	# (build 28: its own transform, set from the leaf as it swings. A physics body hung under the turning hinge kept
	# its collision where the door was shut, so an open doorway was still a wall you couldn't walk through)
	body.top_level = true
	leaf.add_child(body)
	body.global_transform = leaf.global_transform
	d["hinge"] = hinge
	d["leaf"] = leaf
	d["body"] = body
	d["lw"] = lw
	d["hh"] = h
	# the prompt: a locked door keeps its lock (the world's door list); the rest are points of their own
	if d.ldoor == null and main and main.get("objects"):
		var cpos: Vector3 = d.c
		main.objects.add_dynamic({"_k": "point", "id": String(d.id), "x": cpos.x, "z": cpos.z, "y": float(d.y), "r": 2.3, "pr": 0.9})

static func find(id: String) -> Dictionary:
	if inst == null:
		return {}
	for d in inst.doors:
		if String(d.id) == id:
			return d
	return {}

# the door a locked door of the world's list became
static func of_ldoor(o: Dictionary) -> Dictionary:
	if inst == null:
		return {}
	for d in inst.doors:
		if d.ldoor != null and String(d.ldoor.get("id", "")) == String(o.get("id", "-")):
			return d
	return {}

static func is_open(d: Dictionary) -> bool:
	return float(d.want) != 0.0

static func label(o: Dictionary) -> Variant:
	var d := find(String(o.id))
	if d.is_empty():
		return null
	return "Close the door" if is_open(d) else "Open the door"

static func use(o: Dictionary) -> void:
	var d := find(String(o.id))
	if not d.is_empty():
		toggle(d)

static func toggle(d: Dictionary) -> void:
	if Game.player == null or inst == null:
		return
	var open := not is_open(d)
	var ds: Array = [d]
	if d.has("mate"):
		ds.append(d.mate)
	for x in ds:
		if open:
			inst._swing(x, inst._away(x, Game.player.global_position))
		else:
			inst._swing(x, 0.0)
		x.by_npc = false

# which way opens it away from someone standing at it: +1 or -1
func _away(d: Dictionary, from: Vector3) -> float:
	var side := signf((from - (d.c as Vector3)).dot(d.n))
	if side == 0.0:
		side = 1.0
	var e := -(d.a as Vector3) * float(d.hs)
	# turning the hinge by a positive angle about up carries the leaf's free end towards up x e
	var toward := signf(Vector3.UP.cross(e).dot(d.n))
	return -side * toward

# how far it can open that way before it meets something (a cabinet, a wall that comes round): at least 35 degrees
func _room(d: Dictionary, dir: float) -> float:
	if dir == 0.0 or not is_inside_tree():
		return 0.0
	var space := get_world_3d().direct_space_state
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		_q.collision_mask = 1
	var bs := BoxShape3D.new()
	var lw: float = d.lw
	# (from a third of the way out: the hinge end sits in the jamb's thickness, and testing it there found the wall
	# the door opens against every time, holding narrow doors at 73 degrees, half across their own doorway)
	bs.size = Vector3(lw * 0.6, float(d.hh) - 0.5, 0.05)
	_q.shape = bs
	var ex: Array = [(d.body as AnimatableBody3D).get_rid()]
	if d.has("mate"):
		ex.append((d.mate.body as AnimatableBody3D).get_rid())
	_q.exclude = ex
	var hp: Vector3 = (d.hinge as Node3D).global_position
	var best := OPEN
	var ang := 25.0
	while ang <= OPEN + 0.1:
		var b := Basis(Vector3.UP, float(d.yaw0) + dir * deg_to_rad(ang))
		var p := hp + b.x * (lw * 0.66) + Vector3.UP * (float(d.hh) * 0.5 + 0.1)
		_q.transform = Transform3D(b, p)
		var blocked := false
		for hit in space.intersect_shape(_q, 4):
			if hit.collider is CharacterBody3D or hit.collider is RigidBody3D:
				continue
			blocked = true
			break
		if blocked:
			best = ang - 12.0
			break
		ang += 7.5
	return maxf(best, 35.0)

func _swing(d: Dictionary, dir: float) -> void:
	d.want = dir
	var target := 0.0
	if dir != 0.0:
		target = dir * deg_to_rad(_room(d, dir))
	var hinge: Node3D = d.hinge
	if d.has("tw") and d.tw != null and (d.tw as Tween).is_valid():
		(d.tw as Tween).kill()
	var tw := hinge.create_tween()
	d["tw"] = tw
	var dur := 0.7 if dir != 0.0 else 0.55
	var leaf: Node3D = d.leaf
	var body: AnimatableBody3D = d.body
	# an open door is no wall: its leaf stops being solid as it swings open, and is solid again once it's shut
	var shape: CollisionShape3D = body.get_child(0)
	if dir != 0.0:
		shape.set_deferred("disabled", true)
	tw.tween_method(func(v: float):
		if is_instance_valid(hinge) and is_instance_valid(body):
			hinge.rotation.y = v
			body.global_transform = leaf.global_transform,
		hinge.rotation.y, float(d.yaw0) + target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if dir != 0.0 else Tween.EASE_IN)
	var at: Vector3 = (d.c as Vector3) + Vector3.UP
	if d.ldoor != null:
		Sfx.play_at("k_door_open" if dir != 0.0 else "k_metal_click", at, -3.0, randf_range(0.8, 0.9))
	else:
		Sfx.play_at("k_door_open" if dir != 0.0 else "k_door_close", at, -4.0, randf_range(0.92, 1.06))
	if dir == 0.0:
		# the latch, as it shuts
		tw.tween_callback(func():
			Sfx.play_at("k_click", at, -10.0, 1.0)
			if is_instance_valid(shape):
				shape.set_deferred("disabled", false))

# the navigation bakes the rooms with every door open: the leaves are left out of it
static func nav_hide(hide: bool) -> void:
	if inst == null:
		return
	for d in inst.doors:
		if d.has("body") and is_instance_valid(d.body):
			(d.body as AnimatableBody3D).collision_layer = 0 if hide else LAYER

# townsfolk and companions let themselves through, and pull the door to behind them
func _process(dt: float) -> void:
	if doors.is_empty() or Game.player == null or main == null:
		return
	t += dt
	if t < 0.2:
		return
	t = 0.0
	var pp: Vector3 = Game.player.global_position
	var near_doors: Array = []
	for d in doors:
		if (d.c as Vector3).distance_to(pp) < 45.0:
			near_doors.append(d)
	if near_doors.is_empty():
		return
	var folk: Array = []
	for np in main.npcs:
		if is_instance_valid(np) and np.visible and (np.global_position as Vector3).distance_to(pp) < 50.0:
			folk.append(np)
	var en = main.get("enemies")
	if en is Array:
		for np in en:
			if is_instance_valid(np) and np.visible and (np.global_position as Vector3).distance_to(pp) < 30.0:
				folk.append(np)
	for d in near_doors:
		# a locked door keeps everyone out until it's picked
		if d.ldoor != null and not Game.opened.has("d_" + String(d.ldoor.get("id", ""))):
			continue
		var c: Vector3 = d.c
		var near = null
		for np in folk:
			var v: Vector3 = (np.global_position as Vector3) - c
			if absf(v.y) < 1.5 and Vector2(v.x, v.z).length() < 1.6:
				near = np
				break
		if near != null and not is_open(d):
			_swing(d, _away(d, near.global_position))
			d.by_npc = true
			d.t_auto = 0.0
		elif d.by_npc and is_open(d):
			var pv: Vector3 = pp - c
			if near == null and Vector2(pv.x, pv.z).length() > 1.8:
				d.t_auto = float(d.t_auto) + 0.2
				if float(d.t_auto) > 2.2:
					_swing(d, 0.0)
					d.by_npc = false
			else:
				d.t_auto = 0.0

# for the tests
func summary() -> String:
	var n_lock := 0
	var n_pair := 0
	for d in doors:
		if d.ldoor != null:
			n_lock += 1
		if d.has("pair"):
			n_pair += 1
	return "%d doors (%d locked leaves, %d paired), %d slab pieces cut" % [doors.size(), n_lock, n_pair, cut_tris]
