# (build 106: "check for floating objects") --floaters[=x0,z0,x1,z1]: goes over the map, takes everything drawn apart
# into its separate pieces (triangles joined at their corners), joins the pieces that touch, and lists every lot of
# them that touches neither the ground nor anything that does. A tool, not part of the game.
class_name Floaters

const STEP := 96.0
const TOUCH := 0.035

# --fix=FILE: what's plainly wrong among the old map's pieces, written as corrections in data/settle.json's own form (merged
# into a copy of it): a bush, a stone, a can or a barrier let down onto the ground, a limb of a dead tree left in the sky
# with no tree under it folded away
const LOWER := ["shrub_04_229", "dry_branches_medium_01_231", "MeshStandardMaterial_66", "colormap_228", "MeshStandardMaterial_219", "MeshStandardMaterial_132", "MeshStandardMaterial_133", "MeshStandardMaterial_134"]
const AWAY := ["MeshStandardMaterial_65"]
static var fix := {}
static var fixed := 0

static func run(main: Node, box: String) -> void:
	var to := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fix="):
			to = a.trim_prefix("--fix=")
			var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/settle.json"))
			fix = j if j is Dictionary else {}
	await main._wait(60)
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	if main.hud.screens.is_open():
		main.hud.screens.close()
	main.get_tree().paused = false
	Game.paused = false
	var r := [Game.x0 + 40.0, Game.z0 + 40.0, Game.x0 + 1960.0, Game.z0 + 1470.0]
	if box != "" and box != "true" and "," in box:
		var v := box.split(",")
		r = [float(v[0]), float(v[1]), float(v[2]), float(v[3])]
	var seen := {}
	var n := 0
	var x: float = r[0] + STEP * 0.5
	while x < r[2] + STEP * 0.5:
		var z: float = r[1] + STEP * 0.5
		while z < r[3] + STEP * 0.5:
			await main._tp(x, z)
			await main._wait(14)
			n += _look(main, Rect2(x - STEP * 0.5, z - STEP * 0.5, STEP, STEP), seen)
			z += STEP
		x += STEP
	print("FLOAT total ", n)
	if to != "":
		var f := FileAccess.open(to, FileAccess.WRITE)
		f.store_string(JSON.stringify(fix))
		f.close()
		print("FLOAT fixes written: ", fixed)

static func _uf(p: PackedInt32Array, a: int) -> int:
	while p[a] != a:
		p[a] = p[p[a]]
		a = p[a]
	return a

static func _look(main: Node, R: Rect2, seen: Dictionary) -> int:
	var B: Array = []          # [low, high, name, the lowest gap to the ground under it, sum of points, count]
	for o in main.find_children("*", "GeometryInstance3D", true, false):
		var g := o as GeometryInstance3D
		if not g.is_visible_in_tree() or g is Label3D or g is CPUParticles3D or g is GPUParticles3D:
			continue
		var nm := String(g.name)
		if nm == "Ground" or nm == "Grass" or nm.begins_with("Grass"):
			continue
		var up: Node = g
		var skip := false
		while up != null and up != main:
			if up is CharacterBody3D or up is Skeleton3D or up is Camera3D or up is GroundCover or up == main.get("atmos") or up is Viewmodel or String(up.name) == "Wildlife" or up.is_in_group("havoc") or String(up.name).begins_with("Bird") or String(up.name).begins_with("coarse"):
				skip = true
				break
			up = up.get_parent()
		if skip:
			continue
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var ab: AABB = g.global_transform * g.get_aabb()
			if not R.grow(6.0).intersects(Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)) or ab.size.length() > 900.0:
				continue
			_pieces((g as MeshInstance3D).mesh, g.global_transform, g, R, B)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			var bb: AABB = mm.mesh.get_aabb()
			for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
				var t: Transform3D = g.global_transform * mm.get_instance_transform(i)
				if not R.grow(4.0).has_point(Vector2(t.origin.x, t.origin.z)):
					continue
				var w: AABB = t * bb
				B.append([w.position, w.end, nm + "#%d" % i, _gap(w.position, w.end), w.get_center()])
	# those that touch, together: sorted along x, each against the ones it could reach
	B.sort_custom(func(a, b): return a[0].x < b[0].x)
	var p := PackedInt32Array(range(B.size()))
	var open: Array = []
	for i in B.size():
		var a: Array = B[i]
		var keep: Array = []
		for j in open:
			var b: Array = B[j]
			if b[1].x + TOUCH < a[0].x:
				continue
			keep.append(j)
			if a[0].y <= b[1].y + TOUCH and b[0].y <= a[1].y + TOUCH and a[0].z <= b[1].z + TOUCH and b[0].z <= a[1].z + TOUCH:
				var ra := _uf(p, i)
				var rb := _uf(p, j)
				if ra != rb:
					p[ra] = rb
		keep.append(i)
		open = keep
	var lots := {}
	for i in B.size():
		var k := _uf(p, i)
		if not lots.has(k):
			lots[k] = [INF, B[i][0], B[i][1], {}, []]
		var l: Array = lots[k]
		l[0] = minf(l[0], B[i][3])
		l[1] = (l[1] as Vector3).min(B[i][0])
		l[2] = (l[2] as Vector3).max(B[i][1])
		if B[i].size() > 5:
			l[4].append(B[i])
		if l[3].size() < 4:
			l[3][B[i][2]] = 1
	var n := 0
	for k in lots:
		var l: Array = lots[k]
		if l[0] < 0.07:
			continue
		var c: Vector3 = (l[1] + l[2]) * 0.5
		if not R.has_point(Vector2(c.x, c.z)):
			continue
		var key := c.snapped(Vector3.ONE * 0.2)
		if seen.has(key):
			continue
		seen[key] = 1
		# (something solid under it that isn't drawn as a piece of its own: a floor, the vault's slab)
		var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, l[1].y + 0.05, c.z), Vector3(c.x, l[1].y - 0.12, c.z), 1)
		if not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		n += 1
		if not fix.is_empty():
			for b in l[4]:
				_mend(main, b, l[0], (l[2] - l[1]).length())
		print("FLOAT %.2f m up at (%.1f, %.1f, %.1f) size %.2f x %.2f x %.2f: %s" % [l[0], c.x, c.y, c.z, l[2].x - l[1].x, l[2].y - l[1].y, l[2].z - l[1].z, ", ".join(l[3].keys())])
	return n

static func _mend(main: Node, b: Array, gap: float, size: float) -> void:
	var mi: MeshInstance3D = b[5]
	var src := mi.mesh.surface_get_material(b[6])
	var nm := String(src.resource_name) if src else ""
	var away := nm in AWAY
	if not away and not (nm in LOWER and gap >= 0.1 and gap < 0.9 and size < 2.6):
		return
	var parts := String(mi.get_path()).get_slice("/AuxScene/", 1)
	var ck := ""
	var up: Node = mi
	while up != null and ck == "":
		for k in main.chunks.loaded:
			if main.chunks.loaded[k] == up:
				ck = k
		up = up.get_parent()
	if ck == "" or not main.chunks.files.has(ck):
		return
	var fname := String(main.chunks.files[ck]).get_file().get_basename()
	if not fix.has(fname):
		fix[fname] = {}
	var key := "%s#%d" % [parts, b[6]]
	if not fix[fname].has(key):
		fix[fname][key] = []
	var P: Array = []
	for v in b[7]:
		P.append_array([snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)])
	var e := {"p": P, "d": 0.0 if away else snappedf(gap + 0.015, 0.001)}
	if away:
		e["hide"] = true
	fix[fname][key].append(e)
	fixed += 1

static func _gap(lo: Vector3, hi: Vector3) -> float:
	var g := -INF
	for u in [0.0, 0.5, 1.0]:
		for v in [0.0, 0.5, 1.0]:
			g = maxf(g, Game.height(lerpf(lo.x, hi.x, u), lerpf(lo.z, hi.z, v)))
	return lo.y - g

static var _cut := {}          # mesh -> [[low, high] of each piece, in its own space] or its points
static func _pieces(mesh: Mesh, xf: Transform3D, g: Node, R: Rect2, B: Array) -> void:
	var path := String(g.get_path()).get_slice("Main/", 1)
	if not _cut.has(mesh):
		var out: Array = []
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix = a[Mesh.ARRAY_INDEX]
			var id: PackedInt32Array = ix if ix != null and (ix as PackedInt32Array).size() > 0 else PackedInt32Array(range(v.size()))
			var weld := {}
			var w := PackedInt32Array()
			w.resize(v.size())
			var par := PackedInt32Array()
			for i in v.size():
				var k := v[i].snapped(Vector3.ONE * 0.002)
				if not weld.has(k):
					weld[k] = par.size()
					par.append(par.size())
				w[i] = weld[k]
			for t in range(0, id.size() - 2, 3):
				var r0 := _uf(par, w[id[t]])
				for c in [1, 2]:
					var r1 := _uf(par, w[id[t + c]])
					if r1 != r0:
						par[r1] = r0
			var box := {}
			for i in id:
				var r := _uf(par, w[i])
				if box.has(r):
					box[r][0] = (box[r][0] as Vector3).min(v[i])
					box[r][1] = (box[r][1] as Vector3).max(v[i])
					box[r][3][v[i]] = 1
				else:
					box[r] = [v[i], v[i], s, {v[i]: 1}]
			out.append_array(box.values())
		_cut[mesh] = out
	for b in _cut[mesh]:
		var w: AABB = xf * AABB(b[0], b[1] - b[0])
		if not R.grow(6.0).intersects(Rect2(w.position.x, w.position.z, w.size.x, w.size.z)) or w.size.length() > 300.0:
			continue
		B.append([w.position, w.end, path, _gap(w.position, w.end), w.get_center(), g, b[2], b[3].keys()])
