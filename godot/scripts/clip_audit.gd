# build 30 ("zero clipping on every gun"): measures how far the first-person hands go into the gun they hold.
# The arms are skinned on the CPU from the skeleton's final pose (after the IK and the finger curl) and every vertex of
# the hands and forearms near the gun is tested against the gun's own triangles: a point is inside when rays from it
# leave through the backs of the gun's faces in most directions. Used by --clipaudit, which finds for each gun the
# smallest nudge of either hand (and the least the support hand's fingers need opening) that leaves nothing inside,
# and writes them to data/grip_fix.json, which the viewmodel reads.
class_name ClipAudit
extends RefCounted

const LAYER := 1 << 19
const DIRS := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK,
	Vector3(1, 1, 1), Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, 1)]

var body: StaticBody3D
var shape: ConcavePolygonShape3D
var space: PhysicsDirectSpaceState3D
var q := PhysicsRayQueryParameters3D.new()
var gun_box := AABB()
# the triangles again, in 2 cm cells: the physics engine turns a back face's normal to face the ray, so which way a
# face really points (in or out of the gun) is looked up from the hit point here
var CELL := 0.02
var tris := PackedVector3Array()
var tnorm := PackedVector3Array()
var grid := {}
var dbg_rays := false
# (build 72) a point counts as in the gun deeper than this (HoldTool.fix looks at 1 mm)
var min_d := 0.0025
var gun_ref: Node3D

# the gun's triangles, in world space, as a collision shape of their own on a layer nothing else uses
func build_gun(host: Node, gun: Node3D) -> void:
	# (in the gun's own space: it sways with your breathing, and the hands are measured against it where it is then)
	gun_ref = gun
	var g_inv := gun.global_transform.affine_inverse()
	tris = PackedVector3Array()
	var first := true
	for mi in gun.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var xf := g_inv * m.global_transform
		for si in m.mesh.get_surface_count():
			# (build 68: a box or cylinder built in code is a PrimitiveMesh, all triangles, without this call)
			if m.mesh is ArrayMesh and (m.mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := m.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if not idx.is_empty() else verts.size()
			for k in n:
				var p: Vector3 = xf * verts[idx[k] if not idx.is_empty() else k]
				tris.append(p)
				if first:
					gun_box = AABB(p, Vector3.ZERO)
					first = false
				else:
					gun_box = gun_box.expand(p)
	if body == null:
		body = StaticBody3D.new()
		body.collision_layer = LAYER
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		shape = ConcavePolygonShape3D.new()
		shape.backface_collision = true
		cs.shape = shape
		body.add_child(cs)
		host.add_child(body)
	shape.set_faces(tris)
	CELL = maxf(gun_box.size.length() / 40.0, 1e-5)
	tnorm = PackedVector3Array()
	grid = {}
	for t in tris.size() / 3:
		var a := tris[t * 3]
		var b := tris[t * 3 + 1]
		var c := tris[t * 3 + 2]
		tnorm.append((c - a).cross(b - a).normalized())     # (Godot winds front faces clockwise)
		var lo := a.min(b).min(c)
		var hi := a.max(b).max(c)
		var i0 := Vector3i((lo / CELL).floor())
		var i1 := Vector3i((hi / CELL).floor())
		if (i1 - i0).x * (i1 - i0).y * (i1 - i0).z > 4000:
			continue
		for x in range(i0.x, i1.x + 1):
			for y in range(i0.y, i1.y + 1):
				for z in range(i0.z, i1.z + 1):
					var k := Vector3i(x, y, z)
					if not grid.has(k):
						grid[k] = PackedInt32Array()
					var arr: PackedInt32Array = grid[k]
					arr.append(t)
					grid[k] = arr
	space = host.get_viewport().world_3d.direct_space_state
	q.collision_mask = LAYER
	q.hit_back_faces = true
	q.hit_from_inside = false

# how deep a point is in the gun (0 if it's outside)
func depth(p: Vector3) -> float:
	var inside := 0
	var near := INF
	var n := 0
	for d0 in DIRS:
		# (most points aren't in it: if none of the first three rays leaves through the gun's inside, it isn't)
		if n == 3 and inside == 0:
			return 0.0
		n += 1
		var d: Vector3 = (d0 as Vector3).normalized()
		q.from = p
		q.to = p + d * gun_box.size.length() * 1.5
		var h := space.intersect_ray(q)
		if h.is_empty():
			continue
		near = minf(near, p.distance_to(h.position))
		if dbg_rays:
			print("CLIPDBG  dir ", d, " hit ", p.distance_to(h.position), " fn ", _face_normal(h.position), " physn ", h.normal)
		if _face_normal(h.position).dot(d) > 0.0:
			inside += 1
	return near if inside >= 7 else 0.0

# the true normal of the gun's face at a point on it (or zero)
func _face_normal(hp: Vector3) -> Vector3:
	var k := Vector3i((hp / CELL).floor())
	if dbg_rays:
		var md := 1e9
		for t in tris.size() / 3:
			md = minf(md, absf((hp - tris[t * 3]).dot(tnorm[t])))
		print("CLIPDBG   cell ", k, " has ", grid.has(k), " n ", (grid[k] as PackedInt32Array).size() if grid.has(k) else 0, " cells ", grid.size(), " min plane dist any ", md)
	if not grid.has(k):
		return Vector3.ZERO
	var best := 1e9
	var nb := Vector3.ZERO
	for t in grid[k]:
		var n := tnorm[t]
		var a := tris[t * 3]
		var dist := absf((hp - a).dot(n))
		if dist > CELL * 0.08 or dist >= best:
			continue
		# inside the triangle (a little slack at the edges)
		var b := tris[t * 3 + 1]
		var c := tris[t * 3 + 2]
		var pp := hp - n * (hp - a).dot(n)
		# (the edges go round the other way from the outward normal)
		if (b - a).cross(pp - a).dot(n) > 1e-7 or (c - b).cross(pp - b).dot(n) > 1e-7 or (a - c).cross(pp - c).dot(n) > 1e-7:
			continue
		best = dist
		nb = n
	return nb

# (build 72) the generalized winding number of the gun round a point (its own space): about 1 inside a closed part,
# 0 outside, whichever way the faces are wound. The rays' test (depth) is checked against it: on some of the blaster
# kit's models faces wound the other way made points outside read as in
func gwn(p: Vector3) -> float:
	var w := 0.0
	for t in tris.size() / 3:
		var a := tris[t * 3] - p
		var b := tris[t * 3 + 1] - p
		var c := tris[t * 3 + 2] - p
		var la := a.length()
		var lb := b.length()
		var lc := c.length()
		var det := a.dot(b.cross(c))
		var den := la * lb * lc + a.dot(b) * lc + b.dot(c) * la + c.dot(a) * lb
		w += 2.0 * atan2(det, den)
	return w / (4.0 * PI)

# the final pose (after the IK and the finger curl), caught as the skeleton finishes it: read later, the modifiers'
# work is gone and only the animation is left
static var poses: Array = []
static var _sk: Skeleton3D
static func watch(skel: Skeleton3D) -> void:
	if _sk == skel:
		return
	_sk = skel
	poses = []
	skel.skeleton_updated.connect(func():
		if not is_instance_valid(skel):
			return
		var a: Array = []
		a.resize(skel.get_bone_count())
		for i in a.size():
			a[i] = skel.get_bone_global_pose(i)
		poses = a)

# the arms' vertices where the skeleton has them now: {"l": [points], "r": [points]} (by the arm their weight is on)
static func skinned(skel: Skeleton3D) -> Dictionary:
	var pl := PackedVector3Array()
	var pr := PackedVector3Array()
	var nl := PackedStringArray()
	var nr := PackedStringArray()
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		if OS.get_cmdline_user_args().has("--clipdbg"):
			print("CLIPDBG mesh ", m.name, " vis ", m.visible, " skin ", m.skin, " surf ", m.mesh.get_surface_count() if m.mesh else -1, " fmt ", m.mesh.surface_get_format(0) if m.mesh else 0)
		if not m.visible or m.mesh == null or m.skin == null:
			continue
		var sk := m.skin
		var mats: Array = []
		var side: Array = []
		var bname: Array = []
		for k in sk.get_bind_count():
			var b := sk.get_bind_bone(k)
			if b < 0:
				b = skel.find_bone(sk.get_bind_name(k))
			var bp: Transform3D = (poses[b] if b < poses.size() and _sk == skel else skel.get_bone_global_pose(b)) if b >= 0 else Transform3D()
			mats.append(skel.global_transform * bp * sk.get_bind_pose(k) if b >= 0 else Transform3D())
			var nm := skel.get_bone_name(b) if b >= 0 else ""
			bname.append(nm)
			side.append("l" if nm.ends_with("_l") else ("r" if nm.ends_with("_r") else ""))
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo = arr[Mesh.ARRAY_BONES]
			var we = arr[Mesh.ARRAY_WEIGHTS]
			if bo == null or we == null:
				continue
			var per: int = bo.size() / maxi(1, v.size())
			if OS.get_cmdline_user_args().has("--clipdbg"):
				print("CLIPDBG surf ", si, " v ", v.size(), " bones ", bo.size(), " w ", we.size(), " per ", per, " sides ", side.slice(0, 8), " binds ", sk.get_bind_count())
			for i in v.size():
				var p := Vector3.ZERO
				var best := -1.0
				var bs := ""
				var bn := ""
				for j in per:
					var w: float = we[i * per + j]
					if w <= 0.0:
						continue
					var bi: int = bo[i * per + j]
					p += (mats[bi] as Transform3D) * v[i] * w
					if w > best:
						best = w
						bs = side[bi]
						bn = bname[bi]
				if bs == "l":
					pl.append(p)
					nl.append(bn)
				elif bs == "r":
					pr.append(p)
					nr.append(bn)
	return {"l": pl, "r": pr, "nl": nl, "nr": nr}

# {"l": points of the left arm inside the gun, "r": the right's, "dl"/"dr": the deepest}
func measure(skel: Skeleton3D) -> Dictionary:
	var pts := skinned(skel)
	var g_inv := gun_ref.global_transform.affine_inverse()
	var gs := gun_ref.global_transform.basis.get_scale().x
	for s in ["l", "r"]:
		var a: PackedVector3Array = pts[s]
		for i in a.size():
			a[i] = g_inv * a[i]
		pts[s] = a
	var res := {"l": 0, "r": 0, "dl": 0.0, "dr": 0.0}
	# (build 72) --clipdump=PATH: the arms' points in the gun's own space and which are counted in, for a look offline
	var dump := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--clipdump="):
			dump = String(a).substr(11)
	var dl: Array = []
	var box := gun_box.grow(0.01 / maxf(gs, 0.0001))
	if OS.get_cmdline_user_args().has("--clipdbg"):
		var nb := {"l": 0, "r": 0}
		for s in ["l", "r"]:
			for p in pts[s]:
				if box.has_point(p):
					nb[s] += 1
		var c := gun_box.get_center()
		q.from = c + Vector3.UP * 2.0
		q.to = c - Vector3.UP * 2.0
		var hh := space.intersect_ray(q)
		var q2 := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 2.0, c - Vector3.UP * 2.0, 0xFFFFFFFF)
		var h2 := space.intersect_ray(q2)
		if not hh.is_empty():
			var ip: Vector3 = hh.position - (hh.normal as Vector3) * 0.003
			q.from = ip
			q.to = ip - Vector3.UP * 1.0
			var h3 := space.intersect_ray(q)
			print("CLIPDBG from just inside, down: ", h3.get("normal"), " at ", h3.get("position"), " depth() says ", depth(ip))
			dbg_rays = true
			depth(ip)
			dbg_rays = false
		print("CLIPDBG ray down through the gun: ", hh, " any layer: ", h2.get("collider"), " body in tree ", body.is_inside_tree(), " layer ", body.collision_layer)
		print("CLIPDBG pts l %d r %d; in box l %d r %d; box %s; centre depth %.3f; faces %d" % [pts.l.size(), pts.r.size(), nb.l, nb.r, str(gun_box), depth(gun_box.get_center()), shape.get_faces().size() / 3])
	var by := {}
	for s in ["l", "r"]:
		var names: PackedStringArray = pts["n" + s]
		var arr: PackedVector3Array = pts[s]
		for i in arr.size():
			var p := arr[i]
			if not box.has_point(p):
				continue
			var d := depth(p) * gs      # (back to metres)
			if d > min_d and absf(gwn(p)) < 0.5:
				d = 0.0
			if dump != "":
				dl.append([s, names[i], p.x, p.y, p.z, d])
			if d > min_d:
				by[names[i]] = int(by.get(names[i], 0)) + 1
				res[s] = int(res[s]) + 1
				res["s" + s] = float(res.get("s" + s, 0.0)) + d
				res["d" + s] = maxf(float(res["d" + s]), d)
	res["by"] = by
	if dump != "" and not dl.is_empty():
		var f := FileAccess.open(dump, FileAccess.WRITE)
		var lt: Transform3D = gun_ref.transform
		var cam3 := gun_ref.get_viewport().get_camera_3d()
		var cl: Vector3 = g_inv * cam3.global_position if cam3 else Vector3.ZERO
		f.store_string(JSON.stringify({"pts": dl, "xf": [gun_ref.global_transform.basis.x, gun_ref.global_transform.basis.y, gun_ref.global_transform.basis.z],
			"cam": [cl.x, cl.y, cl.z], "local": [[lt.basis.x.x, lt.basis.x.y, lt.basis.x.z], [lt.basis.y.x, lt.basis.y.y, lt.basis.y.z], [lt.basis.z.x, lt.basis.z.y, lt.basis.z.z], [lt.origin.x, lt.origin.y, lt.origin.z]]}))
		f.close()
	return res
