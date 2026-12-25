# World streaming. The map is a grid of 64 m chunks. Every chunk always has a coarse 8 m ground mesh (cheap, for
# the horizon). Chunks near the player also get a detailed 2 m ground mesh, grass, their buildings and props (one
# GLB each, loaded on a worker thread) and their people (spawned by main). Chunks that fall out of range are freed.
class_name Chunks
extends Node3D

const SIZE := 64.0
var files: Dictionary = {}       # "i_j" -> world GLB path
var loaded: Dictionary = {}      # "i_j" -> Node3D holding that chunk's detail
var pending: Dictionary = {}     # "i_j" -> path (threaded load requested)
var queue: Array = []            # keys waiting to be built, nearest first
var ready_scenes: Dictionary = {}
var load_r := 2
var on_built: Callable    # called with each chunk's node once its models are in (interiors relight them)
var small_range := 70.0
var big_range := 320.0
var grass_range := 38.0
var check_t := 0.0
var nx := 0
var nz := 0
var coarse: Dictionary = {}      # "i_j" -> MeshInstance3D (8 m ground)
var mask_img: Image
var terrain_mat: Material
var grass_mesh: Mesh
var on_enter: Callable           # main spawns people for a chunk
var on_leave: Callable

# how much of a road a place is, 0..1 (the painted roads)
func road_at(x: float, z: float) -> float:
	if mask_img == null or x < Game.x0 or z < Game.z0:
		return 0.0
	return mask_img.get_pixel(clampi(int(x - Game.x0), 0, mask_img.get_width() - 1), clampi(int(z - Game.z0), 0, mask_img.get_height() - 1)).r

func setup(mat: Material, mask: Image, grass: Mesh) -> void:
	terrain_mat = mat
	mask_img = mask
	grass_mesh = grass
	# (build 94) the lookups the grass makes build their own tables the first time; that first time is here, on the
	# main thread, not on a worker
	_no_grass(Game.x0, Game.z0)
	nx = int(ceil((Game.hw - 1) / SIZE))
	nz = int(ceil((Game.hd - 1) / SIZE))
	# the world's chunk files are named on the grid of the map they were exported with; the map has since grown
	# north (build 16), so their row numbers move by however many chunks it grew
	var go: Array = Game.region.get("glb_origin", [Game.x0, Game.z0])
	var di := roundi((float(go[0]) - Game.x0) / SIZE)
	var dj := roundi((float(go[1]) - Game.z0) / SIZE)
	var dir := DirAccess.open(Game.dir() + "world")
	if dir:
		for f in dir.get_files():
			f = f.trim_suffix(".import").trim_suffix(".remap")
			if f.ends_with(".glb") and f.begins_with("c_"):
				var ij := f.trim_prefix("c_").trim_suffix(".glb").split("_")
				files[str(int(ij[0]) + di) + "_" + str(int(ij[1]) + dj)] = Game.dir() + "world/" + f
	# the coarse ground of every chunk: its node now, its mesh (and far trees) a few at a time over the next frames,
	# nearest first (build 24: building them all at once froze the loading screen for seconds)
	for j in nz:
		for i in nx:
			var k := str(i) + "_" + str(j)
			var mi := MeshInstance3D.new()
			if Game.interior():
				mi.visible = false
				add_child(mi)
				coarse[k] = mi
				continue
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			coarse[k] = mi
			coarse_todo.append(k)
	# under the test hooks (no loading screen to wait behind) it's all built now, as before
	if LoadScreen.quiet():
		build_coarse(Vector3.ZERO, 1000000)

# (build 92) --visbake: every area's chunk pieces' triangles, written beside their chunk files
static func vis_bake() -> void:
	var tot := 0
	var tris := 0
	for dir_path in ["res://data/", "res://data/vault/", "res://data/cells/"]:
		var da := DirAccess.open(dir_path + "world")
		if da == null:
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path + "vis"))
		for f in da.get_files():
			f = f.trim_suffix(".import").trim_suffix(".remap")
			if not (f.ends_with(".glb") and f.begins_with("c_")):
				continue
			var ps := load(dir_path + "world/" + f) as PackedScene
			if ps == null:
				continue
			var glb := ps.instantiate()
			var d := {}
			for mi in glb.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if (m.name.begins_with("b_") or m.name.begins_with("s_")) and _shootable(m):
					var fc := m.mesh.get_faces()
					d[String(glb.get_path_to(m))] = [m.get_aabb(), fc]
					tris += fc.size() / 3
			glb.free()
			var out := FileAccess.open_compressed(ProjectSettings.globalize_path(dir_path + "vis/" + f.get_basename() + ".vis"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
			out.store_var(d)
			out.close()
			tot += 1
	print("VISBAKE %d chunk files, %d triangles" % [tot, tris])

var coarse_todo: Array = []
var coarse_total := 0
# build the coarse ground for up to a few milliseconds' worth of chunks, the ones nearest p first
func build_coarse(p: Vector3, budget_ms := 6) -> void:
	if coarse_todo.is_empty():
		return
	if coarse_total == 0:
		coarse_total = coarse_todo.size()
		coarse_todo.sort_custom(func(x, y): return _dist(x, p) < _dist(y, p))
	var t0 := Time.get_ticks_msec()
	while not coarse_todo.is_empty() and Time.get_ticks_msec() - t0 < budget_ms:
		var k: String = coarse_todo.pop_front()
		var ij := k.split("_")
		var mi: MeshInstance3D = coarse[k]
		mi.mesh = _ground(int(ij[0]), int(ij[1]), 8)
		if Game.area == "world":
			Flora.far(mi, int(ij[0]), int(ij[1]), SIZE, mask_img)

func set_material(mat: Material) -> void:
	terrain_mat = mat
	for k in coarse:
		coarse[k].material_override = mat
	for k in loaded:
		var g: MeshInstance3D = loaded[k].get_node_or_null("Ground")
		if g:
			g.material_override = mat

func configure(radius: int, small_r: float, big_r: float, grass_r: float) -> void:
	load_r = radius
	small_range = small_r
	big_range = big_r
	grass_range = grass_r
	for k in loaded:
		_tune(loaded[k])
	check_t = 0.0

# a ground mesh for one chunk at the given grid step (metres), in world coordinates
func _ground(i: int, j: int, step: int) -> ArrayMesh:
	var gd := _ground_data(i, j, step)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gd[0], [], gd[1])
	return mesh

# the ground's arrays and coarser versions: plain arithmetic on the height map, so it can run on a worker thread
func _ground_data(i: int, j: int, step: int) -> Array:
	var x0 := Game.x0 + i * SIZE
	var z0 := Game.z0 + j * SIZE
	var n := int(SIZE / step) + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tans := PackedFloat32Array()
	verts.resize(n * n)
	norms.resize(n * n)
	uvs.resize(n * n)
	tans.resize(n * n * 4)
	# (build 32) the heights read once each, on a grid with a post's border round it: the normals come from the
	# neighbours (each vertex used to read five heights), and the tangents straight from the slope along x (the
	# texture runs with the world), so no SurfaceTool pass. A near chunk is a quarter of the work it was
	var m := n + 2
	var hs := PackedFloat32Array()
	hs.resize(m * m)
	for b in m:
		for a in m:
			hs[b * m + a] = Game.height(x0 + (a - 1) * step, z0 + (b - 1) * step)
	var s2 := 2.0 * step
	for b in n:
		for a in n:
			var x := x0 + a * step
			var z := z0 + b * step
			var k := b * n + a
			var hc := (b + 1) * m + (a + 1)
			var dx := hs[hc + 1] - hs[hc - 1]
			var dz := hs[hc + m] - hs[hc - m]
			verts[k] = Vector3(x, hs[hc], z)
			norms[k] = Vector3(-dx, s2, -dz).normalized()
			uvs[k] = Vector2(x, z)
			var tg := Vector3(s2, dx, 0.0).normalized()
			tans[k * 4] = tg.x
			tans[k * 4 + 1] = tg.y
			tans[k * 4 + 2] = tg.z
			tans[k * 4 + 3] = 1.0
	var idx := PackedInt32Array()
	for b in n - 1:
		for a in n - 1:
			var q := b * n + a
			idx.append_array([q, q + 1, q + n, q + 1, q + n + 1, q + n])
	# (build 84, performance) the near ground is a 1 m grid out to two chunks every way, 8,000 triangles a chunk and
	# over half of everything drawn in Dustwell. It carries coarser versions of itself now (every 2nd, 4th and 8th
	# post, the same vertices), and the engine draws whichever the distance can't tell from the full one
	var lods := {}
	if step == 1 and LOD_ON:
		# how far a coarser version can stray from the real ground: from the sharpest bend in it (the largest second
		# difference of the heights), an error of bend x stride squared / 8. It's the key the engine weighs against the
		# distance: a flat chunk goes coarse close by, a gully keeps its detail
		var bend := 0.0
		for b in range(1, m - 1):
			for a in range(1, m - 1):
				var hc := b * m + a
				bend = maxf(bend, maxf(absf(hs[hc + 1] - 2.0 * hs[hc] + hs[hc - 1]), absf(hs[hc + m] - 2.0 * hs[hc] + hs[hc - m])))
		for st: int in [2, 4, 8]:
			var li := PackedInt32Array()
			for b in range(0, n - 1, st):
				for a in range(0, n - 1, st):
					var q := b * n + a
					li.append_array([q, q + st, q + st * n, q + st, q + st * n + st, q + st * n])
			lods[maxf(bend * st * st / 8.0, 0.002 * st)] = li
	# build 32: a skirt hung down from every edge. Where a near chunk (1 m grid) meets a far one (8 m), the far one's
	# edge runs straight between its posts while the near one follows the ground, and the sky showed through the
	# slit between them: the specks in a dotted line along the hills, and through the ground
	var drop := 1.5 + step * 1.5
	var edges := [[], [], [], []]
	for a in n:
		edges[0].append(a)                 # z0 row
		edges[1].append((n - 1) * n + a)   # far z row
		edges[2].append(a * n)             # x0 column
		edges[3].append(a * n + n - 1)     # far x column
	for e in edges:
		var base: int = verts.size()
		for k in e:
			verts.append(verts[k] - Vector3(0, drop, 0))
			norms.append(norms[k])
			uvs.append(uvs[k])
			tans.append_array([tans[k * 4], tans[k * 4 + 1], tans[k * 4 + 2], 1.0])
		for m2 in e.size() - 1:
			var t0: int = e[m2]
			var t1: int = e[m2 + 1]
			var d0: int = base + m2
			var d1: int = base + m2 + 1
			# both faces (which side is out differs by edge)
			idx.append_array([t0, t1, d0, t1, d1, d0, t0, d0, t1, t1, d0, d1])
			# (and the skirt hangs under every version)
			for lk in lods:
				(lods[lk] as PackedInt32Array).append_array([t0, t1, d0, t1, d1, d0, t0, d0, t1, t1, d0, d1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	return [arr, lods]

static var LOD_ON := not OS.get_cmdline_user_args().has("--nolod")

# rooms that sit in the open map with a floor of their own (the Silver Spur's sunken hall): no grass through the carpet
const NO_GRASS := [[2.6, 21.4, 59.1, 72.9]]
static func _no_grass(x: float, z: float) -> bool:
	for r in NO_GRASS:
		if x > r[0] and x < r[1] and z > r[2] and z < r[3]:
			return true
	return Game.area == "world" and (HavenDoor.paved(x, z) or Frontier.floored(x, z) or Woods.leafy(x, z) or Frontier.tidy(x, z))

func _grass(i: int, j: int) -> MultiMeshInstance3D:
	return _grass_node(_grass_data(i, j))

func _grass_node(gd: Array) -> MultiMeshInstance3D:
	var n: int = gd[1]
	if n == 0:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = grass_mesh
	mm.instance_count = n
	mm.buffer = gd[0]
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi

func _grass_data(i: int, j: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 7919 + j * 104729
	var xf := PackedFloat32Array()
	var n := 0
	for s in 2200:
		var x := Game.x0 + i * SIZE + rng.randf() * SIZE
		var z := Game.z0 + j * SIZE + rng.randf() * SIZE
		var mk := mask_img.get_pixel(clampi(int(x - Game.x0), 0, mask_img.get_width() - 1), clampi(int(z - Game.z0), 0, mask_img.get_height() - 1))
		if mk.r > 0.15 or mk.g > 0.5:
			continue
		if _no_grass(x, z):
			continue
		var clump := sin(x * 0.13) * cos(z * 0.11) + sin(x * 0.041 + z * 0.037)
		if clump < -0.2 + rng.randf() * 0.6:
			continue
		var h := Game.height(x, z)
		if absf(Game.height(x + 1.0, z) - h) > 0.6 or absf(Game.height(x, z + 1.0) - h) > 0.6:
			continue
		var sc := rng.randf_range(0.7, 1.3)
		var bs := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.3), sc))
		xf.append_array([bs.x.x, bs.y.x, bs.z.x, x, bs.x.y, bs.y.y, bs.z.y, h - 0.03, bs.x.z, bs.y.z, bs.z.z, z])
		var c := rng.randf_range(0.75, 1.1)
		xf.append_array([c, c * rng.randf_range(0.92, 1.05), c * 0.9, 1.0])
		n += 1
	return [xf, n]

# (build 94, stutter) a chunk's near ground and its grass were worked out on the main thread as the chunk was built,
# 10 to 13 ms of the frame it came in. Both are worked out on a worker thread now, as soon as the chunk is queued,
# and the frame that builds it only hands the arrays to the engine (--noprep: on the main thread, as before)
static var PREP_ON := not OS.get_cmdline_user_args().has("--noprep")
var _prep_mx := Mutex.new()
var _prep_done := {}    # chunk key -> [ground data, grass data or null]
var _prep_task := {}    # chunk key -> worker task id
var prep_hits := 0
var prep_waits := 0
var prep_miss := 0
func _prep(k: String) -> void:
	if halted or not PREP_ON or Game.interior() or _prep_task.has(k) or loaded.has(k):
		return
	var ij := k.split("_")
	var i := int(ij[0])
	var j := int(ij[1])
	var want_grass := grass_range > 0.0
	var vis_base := _vis_path(String(files[k]).get_file().get_basename()) if files.has(k) else ""
	_prep_task[k] = WorkerThreadPool.add_task(func():
		if vis_base != "":
			_vis_file(vis_base)
		var r := [_ground_data(i, j, 1), _grass_data(i, j) if want_grass else null, Yards.scrub_data(i, j, SIZE, mask_img) if want_grass and Game.area == "world" else null]
		_prep_mx.lock()
		_prep_done[k] = r
		_prep_mx.unlock(), false, "chunk " + k)

func _take_prep(k: String) -> Array:
	if not _prep_task.has(k):
		prep_miss += 1
		return []
	var tid: int = _prep_task[k]
	_prep_task.erase(k)
	if not WorkerThreadPool.is_task_completed(tid):
		prep_waits += 1
	WorkerThreadPool.wait_for_task_completion(tid)
	_prep_mx.lock()
	var r: Array = _prep_done.get(k, [])
	_prep_done.erase(k)
	_prep_mx.unlock()
	if not r.is_empty():
		prep_hits += 1
	return r

# a chunk that's no longer wanted: its worked-out arrays go (waiting for the worker if it's still on it)
func _drop_prep(k: String) -> void:
	if _prep_task.has(k):
		WorkerThreadPool.wait_for_task_completion(_prep_task[k])
		_prep_task.erase(k)
	_prep_mx.lock()
	_prep_done.erase(k)
	_prep_mx.unlock()

func _key_at(p: Vector3) -> Vector2i:
	return Vector2i(int(floor((p.x - Game.x0) / SIZE)), int(floor((p.z - Game.z0) / SIZE)))

func loaded_keys() -> Array:
	return loaded.keys()

func key_of(p: Vector3) -> String:
	var c := _key_at(p)
	return str(c.x) + "_" + str(c.y)

func wanted(p: Vector3) -> Array:
	var c := _key_at(p)
	var out: Array = []
	for j in range(-load_r, load_r + 1):
		for i in range(-load_r, load_r + 1):
			var a := c.x + i
			var b := c.y + j
			if a >= 0 and b >= 0 and a < nx and b < nz:
				out.append(str(a) + "_" + str(b))
	out.sort_custom(func(x, y): return _dist(x, p) < _dist(y, p))
	return out

func _dist(k: String, p: Vector3) -> float:
	var ij := k.split("_")
	return Vector2(Game.x0 + (int(ij[0]) + 0.5) * SIZE - p.x, Game.z0 + (int(ij[1]) + 0.5) * SIZE - p.z).length()

# blocking build of everything around a spot (start and after travel, behind the loading screen)
func load_now(p: Vector3, near_only := false) -> void:
	# (the people on it come at once too: this is behind a loading screen or a test, not walking)
	if Game.main:
		Game.main.people_sync = true
	_load_now(p, near_only)
	# (and the doorways and old boxes cut out of what it built, before anyone stands in them)
	Doors.cut_poll(true)
	# (build 98) a jump across the map with no loading screen (a test): all the ground's collision, as before
	if not near_only and Game.main and Game.main.has_method("hf_finish"):
		Game.main.hf_finish()
	if Game.main:
		Game.main.people_sync = false

func _load_now(p: Vector3, near_only := false) -> void:
	var c0 := _key_at(p)
	for k in wanted(p):
		if loaded.has(k):
			continue
		if near_only:
			# the ground you stand on and round you now; the rest streams in behind the loading screen
			var ij0: PackedStringArray = String(k).split("_")
			if absi(int(ij0[0]) - c0.x) > 1 or absi(int(ij0[1]) - c0.y) > 1:
				if not queue.has(k):
					if files.has(k) and not pending.has(k) and not ready_scenes.has(k):
						pending[k] = files[k]
						ResourceLoader.load_threaded_request(files[k], "PackedScene", true)
					queue.append(k)
					_prep(k)
				continue
		var ps: PackedScene = null
		if pending.has(k):
			# already loading on a worker thread: wait for that load rather than starting a second one
			ps = ResourceLoader.load_threaded_get(pending[k])
			pending.erase(k)
		elif ready_scenes.has(k):
			ps = ready_scenes[k]
			ready_scenes.erase(k)
		elif files.has(k):
			ps = load(files[k])
		queue.erase(k)
		_build(k, ps)

var erased := 0

# ---------------------------------------------------------------- what a bullet hits (build 34)
# The old map's collision is boxes: a box round a sign on two posts, a box round a cone, a box round a table. A round
# that struck one hit the air in front of the thing (a hole left hanging under the sign) or never touched the thing in
# the box at all (a hole in the ground through the cone). Bullets now go through those boxes (they're for walking into)
# and strike the drawn surfaces themselves: each piece of the map gets a shape of its own triangles, on a layer only
# shots look at.
const VIS_LAYER := 1 << 9
# (build 35) what's drawn and has no collision of its own in the old map (the rubble round the quarry shafts, wrecks,
# piles, rocks, boards): only the player meets it (tools/block/blockgen.py)
const BLOCK_LAYER := 1 << 10
var block_tris := 0
# (build 103) in two halves: this one finds the doorways and what's been taken down, and sends a worker thread to read
# the file and leave out what's in them (up to 7,000 triangles gone through one by one, 8 ms in a frame); _block_in puts
# the shape in when it's ready. Gives back the job, [its task, what it makes], or [] when there's nothing to block
var _block_tid := {}
func _block(root: Node3D, k: String) -> Array:
	var path: String = Game.dir() + "block/" + String(files[k]).get_file().get_basename() + ".f32"
	if not FileAccess.file_exists(path):
		return []
	# not in a doorway (the slab there is cut away at runtime) and not where a piece of the old map was taken down
	var away: Array = []
	if Doors.inst:
		for d in Doors.inst.doors:
			for bx in [d.box, d.get("box2")]:
				if bx is AABB:
					away.append((bx as AABB).grow(0.15))
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).is_visible_in_tree() and (mi.name.begins_with("s_") or mi.name.begins_with("b_")):
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if ab.size.length() < 12.0:
				away.append(ab.grow(0.05))
	away.append_array(Game.ERASE.get(Game.area, []))
	if Game.area == "world":
		away.append_array(Game.ERASE_BLD)
	var cx := Vector3(Game.x0 + int(k.split("_")[0]) * SIZE + SIZE * 0.5, 0, Game.z0 + int(k.split("_")[1]) * SIZE + SIZE * 0.5)
	var near: Array = []
	for b in away:
		if absf((b as AABB).get_center().x - cx.x) < SIZE and absf((b as AABB).get_center().z - cx.z) < SIZE:
			near.append(b)
	var out := {}
	var tid := WorkerThreadPool.add_task(func(): out["f"] = _block_faces(path, near), false, "block " + k)
	_block_tid[tid] = true
	return [tid, out]

static func _block_faces(path: String, near: Array) -> PackedVector3Array:
	var raw := FileAccess.get_file_as_bytes(path).to_float32_array()
	var n := raw.size() / 9
	var f := PackedVector3Array()
	f.resize(n * 3)
	var w := 0
	for t in n:
		var o := t * 9
		var a := Vector3(raw[o], raw[o + 1], raw[o + 2])
		var b := Vector3(raw[o + 3], raw[o + 4], raw[o + 5])
		var c := Vector3(raw[o + 6], raw[o + 7], raw[o + 8])
		var skip := false
		if not near.is_empty():
			var ce := (a + b + c) / 3.0
			for bx in near:
				if (bx as AABB).has_point(ce):
					skip = true
					break
		if skip:
			continue
		f[w] = a
		f[w + 1] = b
		f[w + 2] = c
		w += 3
	f.resize(w)
	return f

func _block_in(root: Node3D, f: PackedVector3Array) -> void:
	var w := f.size()
	if w == 0:
		return
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	sh.backface_collision = true
	var sb := StaticBody3D.new()
	sb.name = "Block"
	sb.collision_layer = BLOCK_LAYER
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = sh
	sb.add_child(cs)
	root.add_child(sb)
	# (the shape is in world space; the chunk's root sits at the origin)
	sb.global_transform = Transform3D.IDENTITY
	block_tris += w / 3
var vis_q: Array = []
var kit_q: Array = []
var vis_left: Dictionary = {}
var vis_gen := 0         # (build 103) goes up whenever a chunk's vis_ready() may have changed
var on_vis: Callable     # chunk key -> its pieces still waiting for their shapes
# whether a chunk's drawn pieces all have their shapes yet (until then a round stops at the old boxes, as before)
func vis_ready(k: String) -> bool:
	return loaded.has(k) and int(vis_left.get(k, 0)) <= 0
static func _shootable(m: MeshInstance3D) -> bool:
	if m.mesh == null:
		return false
	for si in m.mesh.get_surface_count():
		var mat: Material = m.get_active_material(si)
		var nm := (String(mat.resource_name) if mat else "").to_lower()
		for w in ["shrub", "branch", "leaf", "flame", "glass", "light_", "basic"]:
			if w in nm:
				return false
	return true

# (a big merged piece of the map is thousands of triangles: its shape goes in in slices, one or two a frame)
# (build 103: 900, from 2,400: handing one of those to the physics was up to 5 ms, and a slice can't be cut short)
const VIS_SLICE := 900
static func vis_shape(m: MeshInstance3D) -> void:
	for old in m.get_children():
		if old.has_meta("vis"):
			old.free()
	m.remove_meta("vis_faces")
	m.remove_meta("vis_slices")
	var ch = Game.main.chunks if Game.main else null
	if ch:
		for e in ch.vis_q:
			if e[0] == m:
				return
		ch.vis_q.append([m, ""])

# one slice of a piece's shape; true when the piece is done
# (build 92, stutter) a piece's triangles, read off the drawn mesh, cost a wait on the graphics chip every time: the
# mesh lives on the GPU and reading it back holds the frame until the GPU has caught up (one read was 167 ms on the
# test machine), and every piece of every chunk did it as you walked. The world's pieces now have their triangles
# baked beside their chunk files (--visbake writes them; data/vis, data/vault/vis, data/cells/vis), looked up by
# where the piece sits in its chunk and checked against its bounds; only a piece changed since (a door cut out
# of it) still reads its mesh.
static var vis_cache := {}
static var vis_order: Array = []
static var _vis_mx := Mutex.new()
static func _vis_path(base: String) -> String:
	return Game.dir() + "vis/" + base + ".vis"

static func _vis_file(base: String) -> Dictionary:
	_vis_mx.lock()
	var got = vis_cache.get(base)
	_vis_mx.unlock()
	if got != null:
		return got
	var d := {}
	var path := base
	if not OS.get_cmdline_user_args().has("--novisbake") and FileAccess.file_exists(path):
		var fa := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if fa:
			var v = fa.get_var()
			if v is Dictionary:
				d = v
	# (build 103) and cut into its slices here, the slivers left out: on the worker thread that gets the chunk ready
	# (_prep), not in the frame it's wanted
	for key in d:
		var e = d[key]
		if e is Array and e.size() == 2 and e[1] is PackedVector3Array:
			d[key] = [e[0], e[1], _slices(e[1])]
	_vis_mx.lock()
	if not vis_cache.has(base):
		vis_cache[base] = d
		vis_order.append(base)
		# (build 103: 24 was fewer than are round you at once, so a file read ahead was let go before its turn and read
		# again, in the frame; a chunk's goes as soon as its shapes are in, see _vis_done)
		while vis_order.size() > 90:
			vis_cache.erase(vis_order.pop_front())
	_vis_mx.unlock()
	return d

static func _vis_done(base: String) -> void:
	_vis_mx.lock()
	vis_cache.erase(base)
	vis_order.erase(base)
	_vis_mx.unlock()

# (build 43) slivers too small for the physics to keep (a wire, a nail head) are left out: a slice of nothing
# but those was an error every time
static func _slices(f: PackedVector3Array) -> Array:
	var out: Array = []
	var at := 0
	while at < f.size():
		var end := mini(f.size(), at + VIS_SLICE * 3)
		var keep := PackedVector3Array()
		var i := at
		while i + 2 < end:
			if (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length_squared() > 1e-6:
				keep.append(f[i])
				keep.append(f[i + 1])
				keep.append(f[i + 2])
			i += 3
		if not keep.is_empty():
			out.append(keep)
		at = end
	return out

var vis_baked_n := 0
var vis_read_n := 0
# where a piece sits in its chunk, noted as it's queued; its triangles are looked up when its turn comes, by then
# the old map's boxes have been cut out of it (a piece cut since has a mesh of its own and is read as before)
func _vis_baked(m: MeshInstance3D, root: Node3D, k: String) -> void:
	if m.mesh == null or m.mesh.resource_path == "" or not root.has_meta("glb"):
		return
	var glb: Node = root.get_meta("glb")
	if not is_instance_valid(glb) or not glb.is_ancestor_of(m):
		return
	m.set_meta("vis_key", [String(files.get(k, "")).get_file().get_basename(), String(glb.get_path_to(m))])

static func _vis_lookup(m: MeshInstance3D) -> bool:
	var vk = m.get_meta("vis_key", null)
	m.remove_meta("vis_key")
	if not vk is Array or m.mesh.resource_path == "" or m.get_meta("door_cut", false):
		return false
	var e = _vis_file(_vis_path(String(vk[0]))).get(String(vk[1]))
	if e is Array and (e[0] as AABB).is_equal_approx(m.get_aabb()):
		if e.size() > 2:
			m.set_meta("vis_slices", e[2])
		m.set_meta("vis_faces", e[1])
		m.set_meta("vis_at", 0)
		if Game.main and Game.main.chunks:
			Game.main.chunks.vis_baked_n += 1
		return true
	return false

# (build 103) a body to a slice: put in the one body, each new slice had the engine put all of them together again
# (4 to 5 ms by the last ones of a big piece)
static func _vis_body(m: MeshInstance3D, tris: PackedVector3Array) -> void:
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(tris)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var sb := StaticBody3D.new()
	sb.name = "Vis"
	sb.collision_layer = VIS_LAYER
	sb.collision_mask = 0
	sb.set_meta("vis", true)
	sb.add_child(cs)
	m.add_child(sb)

static func _vis_step(m: MeshInstance3D) -> bool:
	if m.mesh == null or not m.is_inside_tree():
		return true
	if not m.has_meta("vis_faces") and m.has_meta("vis_key") and _vis_lookup(m):
		pass
	elif not m.has_meta("vis_faces"):
		if Game.main and Game.main.chunks:
			Game.main.chunks.vis_read_n += 1
		var rt0 := Time.get_ticks_usec()
		m.set_meta("vis_faces", m.mesh.get_faces())
		Prof.add("vis_read", Time.get_ticks_usec() - rt0)
		m.set_meta("vis_at", 0)
		return false
	var f: PackedVector3Array = m.get_meta("vis_faces")
	var at: int = m.get_meta("vis_at")
	if m.has_meta("vis_slices"):
		var sl: Array = m.get_meta("vis_slices")
		if at < sl.size():
			_vis_body(m, sl[at])
		if at + 1 >= sl.size():
			for mk in ["vis_slices", "vis_faces", "vis_at"]:
				m.remove_meta(mk)
			return true
		m.set_meta("vis_at", at + 1)
		return false
	var end := mini(f.size(), at + VIS_SLICE * 3)
	if end > at:
		# (build 43) slivers too small for the physics to keep (a wire, a nail head) are left out: a slice of nothing
		# but those was an error every time
		var keep := PackedVector3Array()
		var i := at
		while i + 2 < end:
			if (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length_squared() > 1e-6:
				keep.append(f[i])
				keep.append(f[i + 1])
				keep.append(f[i + 2])
			i += 3
		if keep.is_empty():
			m.set_meta("vis_at", end)
			return end >= f.size()
		_vis_body(m, keep)
	if end >= f.size():
		m.remove_meta("vis_faces")
		m.remove_meta("vis_at")
		return true
	m.set_meta("vis_at", end)
	return false

func _build(k: String, ps: PackedScene) -> void:
	if loaded.has(k):
		return
	var ij := k.split("_")
	var i := int(ij[0])
	var j := int(ij[1])
	var root := Node3D.new()
	root.name = "C" + k
	var bt0 := Time.get_ticks_usec()
	var pre := _take_prep(k) if not Game.interior() else []
	if not Game.interior():
		var g := MeshInstance3D.new()
		g.name = "Ground"
		# the same 1 m grid the heightmap (and so every prop, pickup and footstep) sits on, so nothing floats or sinks
		if pre.is_empty():
			g.mesh = _ground(i, j, 1)
		else:
			var gm := ArrayMesh.new()
			gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pre[0][0], [], pre[0][1])
			g.mesh = gm
		g.material_override = terrain_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(g)
	if grass_range > 0.0 and not Game.interior():
		var gr := _grass(i, j) if pre.is_empty() or pre[1] == null else _grass_node(pre[1])
		if gr:
			root.add_child(gr)
		var sd: Array = pre[2] if pre.size() > 2 and pre[2] != null else (Yards.scrub_data(i, j, SIZE, mask_img) if Game.area == "world" else [null, 0])
		if int(sd[1]) > 0:
			var sm := MultiMesh.new()
			sm.transform_format = MultiMesh.TRANSFORM_3D
			sm.use_colors = true
			sm.use_custom_data = true
			sm.mesh = Yards.scrub_mesh()
			sm.instance_count = int(sd[1])
			sm.buffer = sd[0]
			var smi := MultiMeshInstance3D.new()
			smi.name = "Scrub"
			smi.multimesh = sm
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			smi.visibility_range_end = 150.0
			root.add_child(smi)
	Prof.add("cb_ground_grass", Time.get_ticks_usec() - bt0)
	bt0 = Time.get_ticks_usec()
	if ps:
		var glb := ps.instantiate()
		root.add_child(glb)
		root.set_meta("glb", glb)
		if on_built.is_valid():
			on_built.call(root)
	Prof.add("cb_inst", Time.get_ticks_usec() - bt0)
	bt0 = Time.get_ticks_usec()
	if Game.area == "world":
		Flora.plant(root, i, j, SIZE, mask_img)
	Prof.add("cb_flora", Time.get_ticks_usec() - bt0)
	bt0 = Time.get_ticks_usec()
	add_child(root)
	var st0 := Time.get_ticks_usec()
	if ps and Game.area == "world" and (Game.region.has("cut") or Game.region.has("cuts")):
		_settle_cut(root)
	Prof.add("cs_cut", Time.get_ticks_usec() - st0)
	st0 = Time.get_ticks_usec()
	if ps and Game.area == "world":
		_settle_slabs(root, String(files.get(k, "")).get_file().get_basename())
		Prof.add("cs_slabs", Time.get_ticks_usec() - st0)
		st0 = Time.get_ticks_usec()
		DeadTree.plant(root, String(files.get(k, "")).get_file().get_basename())
		Prof.add("cs_deadtree", Time.get_ticks_usec() - st0)
		st0 = Time.get_ticks_usec()
	loaded[k] = root
	vis_gen += 1
	coarse[k].visible = false
	# build 26: a doorway's old slab is cut out of the room; its door swings in its place
	Doors.cut(root)
	Prof.add("cs_doors", Time.get_ticks_usec() - st0)
	if ps:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if (mi.name.begins_with("b_") or mi.name.begins_with("s_")) and _shootable(mi as MeshInstance3D):
				_vis_baked(mi as MeshInstance3D, root, k)
				vis_q.append([mi, k])
				vis_left[k] = int(vis_left.get(k, 0)) + 1
		vis_gen += 1
		if int(vis_left.get(k, 0)) == 0 and on_vis.is_valid():
			on_vis.call_deferred(k)
		if files.has(k):
			vis_q.append([root, "", "block", k])
	Prof.add("cb_settle_doors", Time.get_ticks_usec() - bt0)
	bt0 = Time.get_ticks_usec()
	if Game.area == "world":
		Game._world_erase()
		Prof.add("ce_world_erase", Time.get_ticks_usec() - bt0)
	elif Game.area == "vault":
		Game._vault_doorways()
	elif Game.area == "cells":
		Game._cells_erase()
	var er: Array = Game.ERASE.get(Game.area, [])
	var eb: Array = Game.ERASE_BLD if Game.area == "world" else []
	if ps and not (er.is_empty() and eb.is_empty()):
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			# (build 47) the ground is never cut by a building's footprint, only by the old boxes
			# (build 104: "floating things above haven 12") nor by those: since build 91 the ground is made from the height
			# map, not the old export's mesh, and the box that takes away the old bunker took the top off the berm that
			# was raised in its place. The vents, the grass and whatever lay up there stood over a hole
			if m.name == "Ground" and Game.area == "world":
				continue
			var boxes: Array = er + eb
			# (build 48) only the boxes this mesh actually reaches go in: every triangle is tested against every box
			# it's given, and the valley has a box for each of its houses now
			if not (m.mesh is ArrayMesh):
				continue
			var mab: AABB = m.global_transform * m.get_aabb()
			var near: Array = boxes.filter(func(b): return mab.intersects(b))
			if not near.is_empty():
				Doors.cut_mesh_later(m, near, true, func(removed: int): erased += removed)
	Prof.add("cb_erase", Time.get_ticks_usec() - bt0)
	bt0 = Time.get_ticks_usec()
	_tune(root)
	if on_enter.is_valid():
		on_enter.call(k)
	Prof.add("cb_tune_enter", Time.get_ticks_usec() - bt0)

# build 15 cut a road through the old east wall: the rocks and scrub that stood on the ground taken away there come
# down with it, and great slabs of the old cliff are hidden (region.cut: how far the ground dropped, 4 m grid, dm)
static func cut_at(x: float, z: float) -> float:
	var lo := _cut_one(Game.region.get("cut", {}), x, z)
	for C in Game.region.get("cuts", []):
		lo = maxf(lo, _cut_one(C, x, z))
	return lo

static func _cut_one(C: Dictionary, x: float, z: float) -> float:
	if C.is_empty():
		return 0.0
	var st := float(C.step)
	var fx := (x - float(C.x0)) / st
	var fz := (z - float(C.z0)) / st
	var w := int(C.w)
	var d := int(C.d)
	if fx < 0.0 or fz < 0.0 or fx > w - 1 or fz > d - 1:
		return 0.0
	var ix := mini(int(fx), w - 2)
	var iz := mini(int(fz), d - 2)
	var tx := fx - ix
	var tz := fz - iz
	var v: Array = C.v
	var a := lerpf(float(v[iz * w + ix]), float(v[iz * w + ix + 1]), tx)
	var b := lerpf(float(v[(iz + 1) * w + ix]), float(v[(iz + 1) * w + ix + 1]), tx)
	return lerpf(a, b, tz) * 0.1

# roof slabs the export left in mid-air come down onto whatever is under them (data/settle.json, from --roofscan:
# per chunk file, per mesh and surface, the vertices of each loose slab and how far it drops)
# (build 51) the vertices are named by their positions now, not their numbers: Godot 4.8 re-imported the valley's
# chunk files with their vertices in a different order, and the old numbers picked out other things: Dustwell's
# fallen roof slab floated again over the brick ruin while the shed down the road had its roof sunk into its walls,
# and bits of the reactor's north wall were folded away. A piece: {"p": [x, y, z, ...] in the mesh's own frame,
# "d": how far down, "hide": fold away instead} or {"all": true, ...} for the whole surface.
static var settle: Dictionary = {}
static var settle_loaded := false
func _settle_slabs(root: Node3D, fname: String) -> void:
	if not settle_loaded:
		settle_loaded = true
		if FileAccess.file_exists("res://data/settle.json"):
			var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/settle.json"))
			if j is Dictionary:
				settle = j
	if not settle.has(fname):
		return
	for key in settle[fname]:
		# (build 53) a vehicle standing across a slope with wheels in the air: laid on the ground under it, tilted to
		# the slope along and across, its lowest wheels just pressed into the dirt
		if String(key).begins_with("^"):
			var vn: Node = null
			for c in root.get_children():
				vn = c.get_node_or_null(NodePath(String(key).substr(1)))
				if vn:
					break
			if vn is MeshInstance3D:
				_seat_on_ground(vn as MeshInstance3D, float(settle[fname][key]))
			continue
		# a whole prop that floats: lowered as one (build 24, --propscan)
		if String(key).begins_with("@"):
			for c in root.get_children():
				var pn := c.get_node_or_null(NodePath(String(key).substr(1)))
				if pn is Node3D:
					# straight down in the world, whatever its parents' frames
					var t := Transform3D.IDENTITY
					var x: Node = (pn as Node3D).get_parent()
					while x != null and x != root and x is Node3D:
						t = (x as Node3D).transform * t
						x = x.get_parent()
					(pn as Node3D).position += t.basis.inverse() * Vector3(0, -float(settle[fname][key]), 0)
					break
			continue
		var parts := String(key).split("#")
		var mi: Node = null
		for c in root.get_children():
			mi = c.get_node_or_null(NodePath(String(parts[0])))
			if mi:
				break
		if mi == null or not (mi is MeshInstance3D):
			continue
		var m: Mesh = (mi as MeshInstance3D).mesh
		var si := int(parts[1])
		# baked explosive drums: the whole little mesh is the drum, so it just goes (live drums replace them)
		var hide := false
		for piece in settle[fname][key]:
			if piece.get("hide", false) and piece.get("all", false) and m.get_surface_count() == 1:
				hide = true
		if hide:
			mi.queue_free()
			continue
		var am := ArrayMesh.new()
		var inv := (mi as MeshInstance3D).global_transform.basis.inverse()
		for s in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(s)
			if s == si:
				var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for piece in settle[fname][key]:
					var idx := PackedInt32Array()
					if piece.get("all", false):
						idx = PackedInt32Array(range(V.size()))
					else:
						# (build 106: looked for inside its own box, with the rounding's hair either side put in the list
						# instead of being asked for seven times a corner)
						var want := {}
						var P: Array = piece.get("p", [])
						var lo := Vector3.INF
						var hi := -Vector3.INF
						for pi in range(0, P.size() - 2, 3):
							var pv := Vector3(float(P[pi]), float(P[pi + 1]), float(P[pi + 2]))
							lo = lo.min(pv)
							hi = hi.max(pv)
							var q := Vector3i(roundi(pv.x * 1000.0), roundi(pv.y * 1000.0), roundi(pv.z * 1000.0))
							want[q] = true
							for dq in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
								want[q + dq] = true
						var bx := AABB(lo, hi - lo).grow(0.003)
						var hit := PackedByteArray()
						hit.resize(V.size())
						for i in V.size():
							var v := V[i]
							if bx.has_point(v) and want.has(Vector3i(roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0))):
								hit[i] = 1
						# only whole triangles of the piece: a neighbour that merely shares a corner with it stays put
						var I = arr[Mesh.ARRAY_INDEX]
						var tri: PackedInt32Array = I if I != null and (I as PackedInt32Array).size() > 0 else PackedInt32Array(range(V.size()))
						var take := {}
						for ti in range(0, tri.size() - 2, 3):
							if hit[tri[ti]] == 1 and hit[tri[ti + 1]] == 1 and hit[tri[ti + 2]] == 1:
								take[tri[ti]] = true
								take[tri[ti + 1]] = true
								take[tri[ti + 2]] = true
						idx = PackedInt32Array(take.keys())
					if idx.is_empty():
						continue
					if piece.get("hide", false):
						var at: Vector3 = V[idx[0]]
						for i in idx:
							V[i] = at
						continue
					var off: Vector3 = inv * Vector3(0, -float(piece.get("d", 0.0)), 0)
					for i in idx:
						V[i] += off
				arr[Mesh.ARRAY_VERTEX] = V
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(s, m.surface_get_material(s))
		(mi as MeshInstance3D).mesh = am

func _settle_cut(root: Node3D) -> void:
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.name == "Ground" or mi.mesh == null:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var cc := ab.get_center()
		if maxf(ab.size.x, ab.size.z) > 12.0:
			var worst := 0.0
			for fx in [0.0, 0.5, 1.0]:
				for fz in [0.0, 0.5, 1.0]:
					worst = maxf(worst, cut_at(ab.position.x + ab.size.x * fx, ab.position.z + ab.size.z * fz))
			if worst > 3.0:
				mi.visible = false
			continue
		var lo := cut_at(cc.x, cc.z)
		if lo > 0.4:
			mi.global_position.y -= lo

func _tune(n: Node) -> void:
	if Game.area == "world":
		Weathering.apply(n)
		FireFX.dress(n)
	elif Game.area == "cells":
		# indoors only the painted props age; floors and walls have their own finish
		Weathering.apply(n, 0.6, true)
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.name == "Ground":
			continue
		# (build 106) the old map's tumbleweeds were drawn as wires there; here they came out as flat brown discs
		if mi.mesh and mi.mesh.get_surface_count() == 1 and mi.mesh.surface_get_material(0) != null and String(mi.mesh.surface_get_material(0).resource_name) in ["MeshBasicMaterial_208", "MeshBasicMaterial_209"]:
			mi.visible = false
			continue
		var small := mi.name.begins_with("s_")
		mi.visibility_range_end = small_range if small else big_range
		mi.visibility_range_end_margin = 6.0 if small else 20.0
		if small:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gr: Node = n.get_node_or_null("Grass")
	if gr:
		gr.visible = grass_range > 0.0
		gr.visibility_range_end = grass_range
	var sc: Node = n.get_node_or_null("Scrub")
	if sc:
		sc.visible = grass_range > 0.0

# (build 34) the pieces of map you've passed through stay loaded in memory (a phone has the room): walking back is
# building them again, not reading them off storage again
var scene_cache: Dictionary = {}
var cache_order: Array = []
const CACHE_N := 48
func _remember(k: String, ps: PackedScene) -> void:
	if ps == null:
		return
	scene_cache[k] = ps
	cache_order.erase(k)
	cache_order.append(k)
	while cache_order.size() > CACHE_N:
		scene_cache.erase(cache_order.pop_front())

func _unload(k: String) -> void:
	vis_left.erase(k)
	if files.has(k):
		_vis_done(_vis_path(String(files[k]).get_file().get_basename()))
	if on_leave.is_valid():
		on_leave.call(k)
	loaded[k].queue_free()
	loaded.erase(k)
	vis_gen += 1
	coarse[k].visible = true

func _process(d: float) -> void:
	if halted:
		return
	var pc0 := Time.get_ticks_usec()
	if not Doors.cut_jobs.is_empty():
		Doors.cut_poll()
		Prof.add("cut_poll", Time.get_ticks_usec() - pc0)
	if not coarse_todo.is_empty():
		var behind := LoadScreen._it != null and is_instance_valid(LoadScreen._it) and LoadScreen._it.visible
		build_coarse(Game.player.global_position if Game.player else Vector3.ZERO, 24 if behind else 5)
	# (build 34) the shapes bullets strike, a few a frame
	var vt0 := Time.get_ticks_usec()
	while not vis_q.is_empty() and Time.get_ticks_usec() - vt0 < 1500:
		var ve: Array = vis_q[0]
		var vm = ve[0]
		if ve.size() > 2:
			vis_q.pop_front()
			if ve.size() > 4:
				var job: Array = ve[4]
				if not WorkerThreadPool.is_task_completed(job[0]):
					vis_q.append(ve)      # (not ready: its turn comes round again)
					if vis_q[0].size() > 4:
						break
					continue
				WorkerThreadPool.wait_for_task_completion(job[0])
				_block_tid.erase(job[0])
				if is_instance_valid(vm) and loaded.has(ve[3]):
					_block_in(vm, job[1].f)
			elif is_instance_valid(vm) and loaded.has(ve[3]):
				var nj := _block(vm, String(ve[3]))
				if not nj.is_empty():
					vis_q.append([vm, "", "block", ve[3], nj])
			continue
		if not is_instance_valid(vm) or _vis_step(vm):
			vis_q.pop_front()
			if String(ve[1]) != "":
				vis_left[ve[1]] = int(vis_left.get(ve[1], 1)) - 1
				vis_gen += 1
				if int(vis_left[ve[1]]) <= 0:
					_vis_done(_vis_path(String(files.get(ve[1], "")).get_file().get_basename()))
				if int(vis_left[ve[1]]) <= 0 and loaded.has(ve[1]) and on_vis.is_valid():
					on_vis.call(String(ve[1]))
	# then the settlements' boards and tin, those near you first (far ones wait till you come)
	if vis_q.is_empty() and not kit_q.is_empty() and Game.player:
		var pp: Vector3 = Game.player.global_position
		var tries := mini(24, kit_q.size())
		while tries > 0 and Time.get_ticks_usec() - vt0 < 1500:
			tries -= 1
			var km = kit_q.pop_front()
			if not is_instance_valid(km) or not km.is_inside_tree():
				continue
			if (km as Node3D).global_position.distance_to(pp) > 140.0:
				kit_q.append(km)
				continue
			if not _vis_step(km):
				kit_q.push_front(km)
	Prof.add("vis_shape", Time.get_ticks_usec() - vt0)
	# one chunk is built per frame, so streaming never costs more than one chunk's work in a frame
	if not queue.is_empty():
		# (build 109, from Ian's Offshoot branch) the nearest that's ready: one still coming off the disk held up all the rest
		var at := 0
		for i in mini(queue.size(), 8):
			var qk: String = queue[i]
			if loaded.has(qk) or not files.has(qk) or ready_scenes.has(qk):
				at = i
				break
		var k: String = queue.pop_at(at)
		if not loaded.has(k):
			if files.has(k) and not ready_scenes.has(k):
				queue.push_front(k)   # its GLB is still loading
				_poll()
				_retire()
				return
			var pt0 := Time.get_ticks_usec()
			_build(k, ready_scenes.get(k))
			_remember(k, ready_scenes.get(k))
			Prof.add("chunk_build", Time.get_ticks_usec() - pt0)
			ready_scenes.erase(k)
		else:
			_drop_prep(k)
	var pp0 := Time.get_ticks_usec()
	_poll()
	Prof.add("chunk_poll", Time.get_ticks_usec() - pp0)
	if queue.is_empty() or Engine.get_process_frames() % 3 == 0:
		_retire()
	Prof.add("chunks", Time.get_ticks_usec() - pc0)
	check_t -= d
	if check_t > 0.0 or Game.player == null:
		return
	check_t = 0.4
	var p: Vector3 = Game.player.global_position
	# (build 109, Offshoot's) what was asked for and is behind you now is let go before it's built, not after
	var want := wanted(p)
	for qk in queue.duplicate():
		if not want.has(qk):
			queue.erase(qk)
			_drop_prep(qk)
	for rk in ready_scenes.keys():
		if not want.has(rk):
			ready_scenes.erase(rk)
	for k in want:
		if loaded.has(k) or queue.has(k):
			continue
		if scene_cache.has(k) and not ready_scenes.has(k):
			ready_scenes[k] = scene_cache[k]
		elif files.has(k) and not pending.has(k) and not ready_scenes.has(k):
			pending[k] = files[k]
			ResourceLoader.load_threaded_request(files[k], "PackedScene", true)
		queue.append(k)
		_prep(k)
	queue.sort_custom(func(x, y): return _dist(x, p) < _dist(y, p))
	for k in loaded.keys():
		if _far(k, p) and not leave_q.has(k):
			leave_q.append(k)

# (build 109, Offshoot's) land left behind goes a piece a frame: a row of five at once, with everybody on it, was a hitch each
# time you crossed a line
var leave_q: Array = []
func _far(k: String, p: Vector3) -> bool:
	var c := _key_at(p)
	var ij: PackedStringArray = k.split("_")
	return absi(int(ij[0]) - c.x) > load_r + 1 or absi(int(ij[1]) - c.y) > load_r + 1

func _retire() -> void:
	if leave_q.is_empty() or Game.player == null:
		return
	var k: String = leave_q.pop_front()
	if loaded.has(k) and _far(k, Game.player.global_position):
		var t0 := Time.get_ticks_usec()
		_unload(k)
		Prof.add("chunk_unload", Time.get_ticks_usec() - t0)

func _poll() -> void:
	for k in pending.keys():
		var st := ResourceLoader.load_threaded_get_status(pending[k])
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			ready_scenes[k] = ResourceLoader.load_threaded_get(pending[k])
			pending.erase(k)
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ready_scenes[k] = null
			pending.erase(k)

func count() -> int:
	return loaded.size()

# finish any GLB still loading on a worker thread before this node goes (scene reload on Load, or quit)
# (build 110) before the map under them is changed for another (a door gone through, a save loaded): whatever's working out a
# piece of land on another thread is waited for, and nothing more is started. They went on reading Game's ground and
# lists while those were being replaced, and once in a while that was a crash as you went indoors.
var halted := false
func halt() -> void:
	halted = true
	queue.clear()
	for k in _prep_task.keys():
		_drop_prep(k)

func _exit_tree() -> void:
	for k in pending.keys():
		ResourceLoader.load_threaded_get(pending[k])
	pending.clear()
	for k in _prep_task.keys():
		_drop_prep(k)
	for tid in _block_tid:
		WorkerThreadPool.wait_for_task_completion(tid)
	_block_tid.clear()
	if OS.get_cmdline_user_args().has("--exitlog"):
		print("EXITLOG chunks: prep tasks done, cut jobs ", Doors.cut_jobs.size())
	Doors.cut_poll(true)
	if OS.get_cmdline_user_args().has("--exitlog"):
		print("EXITLOG chunks: done")

# (build 53: "floating truck") a vehicle sat on the slope: the ground under its four corners fixes a plane; it's turned
# about the middle of its underside to lie in that plane, and let down until its lowest corner is sunk by `sink`
func _seat_on_ground(mi: MeshInstance3D, sink: float) -> void:
	var ab: AABB = mi.global_transform * mi.get_aabb()
	var c := Vector3(ab.get_center().x, ab.position.y, ab.get_center().z)
	var long_x := ab.size.x >= ab.size.z
	var hl := (ab.size.x if long_x else ab.size.z) * 0.4
	var hw := (ab.size.z if long_x else ab.size.x) * 0.4
	var ax := Vector3(1, 0, 0) if long_x else Vector3(0, 0, 1)
	var aw := Vector3(0, 0, 1) if long_x else Vector3(1, 0, 0)
	var g := func(p: Vector3) -> float: return Game.height(p.x, p.z)
	var f: float = g.call(c + ax * hl)
	var b: float = g.call(c - ax * hl)
	var l: float = g.call(c + aw * hw)
	var r: float = g.call(c - aw * hw)
	var pitch := atan2(f - b, 2.0 * hl)
	var roll := atan2(l - r, 2.0 * hw)
	# a little up along the long way and across: rotations about the axis across (pitch) and the long axis (roll)
	var rot := Basis(aw, pitch if long_x else -pitch) * Basis(ax, -roll if long_x else roll)
	var mid := (f + b + l + r) * 0.25
	var t := mi.global_transform
	var pivot := c
	t.origin = pivot + rot * (t.origin - pivot)
	t.basis = rot * t.basis
	t.origin.y += mid - c.y - sink
	mi.global_transform = t
