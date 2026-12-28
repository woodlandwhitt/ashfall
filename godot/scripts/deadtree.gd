class_name DeadTree
# The old map's dead trees, remade (build 24). Their branches were flat boards stood off the trunk, so they read as
# broken. Each one is now a grown tree: a tapering, slightly crooked trunk, limbs that start inside it and taper out
# and up, forks at their ends, a snapped-off top, all in the same mossy bark, wrapped round rather than stretched.
# Where they stand and how tall comes from the old meshes themselves (data/deadtrees.json, tools/trees/scan.gd).

const VARIANTS := 5
static var _meshes: Array = []
static var _stump: Mesh
static var _mat: ShaderMaterial
static var _data: Dictionary = {}
static var _loaded := false
static var moved := 0      # (build 37) trees set back down on the ground as it is now

static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists("res://data/deadtrees.json"):
			var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/deadtrees.json"))
			if j is Dictionary:
				_data = j
	return _data

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/deadwood.gdshader")
	return _mat

# a tree 1 m tall (scaled to the old one's height where it's planted). (Build 111: grown by tools/people/mkdead.py, forking as
# trees fork, to their twigs, with roots; it had been a post with bent sticks in it.) far: the same tree for a quarter of
# the points, past NEAR metres
const NEAR := 85.0
static func mesh(v: int, far := false) -> Mesh:
	var key := (v % VARIANTS) * 2 + int(far)
	while _meshes.size() < VARIANTS * 2:
		_meshes.append(null)
	if _meshes[key] == null:
		var d: Dictionary = Things.data("deadtree")[("f" if far else "n") + str(v % VARIANTS)]
		var m := ArrayMesh.new()
		m.set("_surfaces", (d.skin as ArrayMesh).get("_surfaces") + (d.cards as ArrayMesh).get("_surfaces"))
		m.surface_set_material(0, material())
		m.surface_set_material(1, twig_mat())
		_meshes[key] = m
	return _meshes[key]

static var _twig: ShaderMaterial
static func twig_mat() -> ShaderMaterial:
	if _twig == null:
		_twig = ShaderMaterial.new()
		_twig.shader = load("res://scripts/deadtwig.gdshader")
		_twig.set_shader_parameter("pic", load("res://tex/deadtwig.png"))
	return _twig

static func stump() -> Mesh:
	if _stump == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		_tube(st, [Vector3(0, -0.15, 0), Vector3(0.02, 0.5, 0.01), Vector3(0.03, 1.0, 0.0)], [0.34, 0.27, 0.22], 9, rng, 0.0, true)
		st.generate_normals()
		st.generate_tangents()
		_stump = st.commit()
		_stump.surface_set_material(0, material())
	return _stump

# a tube along points with radii, closed at the far end with a point; bark wraps round it (u) and runs along it (v)
static func _tube(st: SurfaceTool, pts: Array, rs: Array, sides: int, rng: RandomNumberGenerator, _twist: float, cap_top: bool) -> void:
	var rings: Array = []
	var vlen := 0.0
	var vs: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		if i > 0:
			vlen += (pts[i] as Vector3).distance_to(pts[i - 1])
		vs.append(vlen)
		var ref := Vector3.RIGHT if absf(t.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var nx := t.cross(ref).normalized()
		var nz := t.cross(nx).normalized()
		var ring: Array = []
		var r: float = rs[i]
		for s in sides + 1:
			var a := TAU * s / sides
			# bark isn't round: a little knobbly
			var rr := r * (1.0 + 0.08 * sin(a * 3.0 + i * 1.7))
			ring.append(p + (nx * cos(a) + nz * sin(a)) * rr)
		rings.append(ring)
	# the bark's scale: one wrap of the texture round about 0.35 of a unit of girth
	var circ: float = TAU * float(rs[0])
	var u_scale := maxf(0.25, circ / 0.18)
	for i in pts.size() - 1:
		var shade0 := lerpf(0.72, 1.0, clampf(float(i) / maxf(1, pts.size() - 2), 0.0, 1.0))
		var shade1 := lerpf(0.72, 1.0, clampf(float(i + 1) / maxf(1, pts.size() - 2), 0.0, 1.0))
		for s in sides:
			var a: Vector3 = rings[i][s]
			var b: Vector3 = rings[i][s + 1]
			var c: Vector3 = rings[i + 1][s + 1]
			var dd: Vector3 = rings[i + 1][s]
			var u0 := float(s) / sides * u_scale
			var u1 := float(s + 1) / sides * u_scale
			var v0: float = vs[i] * 2.2
			var v1: float = vs[i + 1] * 2.2
			_vx(st, a, Vector2(u0, v0), shade0)
			_vx(st, c, Vector2(u1, v1), shade1)
			_vx(st, b, Vector2(u1, v0), shade0)
			_vx(st, a, Vector2(u0, v0), shade0)
			_vx(st, dd, Vector2(u0, v1), shade1)
			_vx(st, c, Vector2(u1, v1), shade1)
	# the end: drawn to a point (a limb) or a flat broken top (a stump)
	var last: Array = rings[rings.size() - 1]
	var tip: Vector3 = pts[pts.size() - 1]
	if not cap_top:
		var t2: Vector3 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		tip += t2 * float(rs[rs.size() - 1]) * 2.0
	for s in sides:
		_vx(st, last[s], Vector2(float(s) / sides, 0), 1.0)
		_vx(st, last[s + 1], Vector2(float(s + 1) / sides, 0), 1.0)
		_vx(st, tip, Vector2(0.5, 0.15), 0.9)

static func _vx(st: SurfaceTool, p: Vector3, uv: Vector2, shade: float) -> void:
	st.set_color(Color(shade, shade, shade))
	st.set_uv(uv)
	st.add_vertex(p)

# a chunk's dead trees: the old meshes hidden, the new trees planted where they stood
static func plant(root: Node3D, fname: String) -> void:
	var D := data()
	if not D.has(fname):
		return
	var e: Dictionary = D[fname]
	for path in e.get("meshes", []):
		for c in root.get_children():
			var n := c.get_node_or_null(NodePath(String(path)))
			if n is MeshInstance3D:
				(n as MeshInstance3D).visible = false
				break
	var by: Array = []
	for v in VARIANTS + 1:
		by.append([])
	for t in e.get("trees", []):
		var h := float(t[3])
		var x := float(t[0])
		var z := float(t[2])
		# (build 39) none in front of a place built since (Haven 7's door)
		if Game.area == "world" and Frontier.blocked(x, z) and Frontier.near_new(x, z):
			continue
		var hsh := absi(int(x * 7.0) * 31 + int(z * 13.0))
		var yaw := float(hsh % 628) / 100.0
		var b := Basis(Vector3.UP, yaw)
		var pos := Vector3(x, float(t[1]), z)
		# (build 37: "trees floating again".) The ground has been reshaped since the old map (the passes cut, the washes
		# dug), so where it stood is no longer where the ground is: planted on the ground as it is now, at the lowest
		# point round its foot, a little into it
		if Game.area == "world" and Game.has_method("height"):
			var gl := Game.height(x, z)
			for k in 6:
				gl = minf(gl, Game.height(x + cos(k * TAU / 6.0) * 0.35, z + sin(k * TAU / 6.0) * 0.35))
			if absf(pos.y - gl) > 0.1:
				pos.y = gl - 0.06
				moved += 1
		if int(t[4]) == 1:
			# as tall as the old tree, a touch thicker for the taller ones so they don't go spindly
			var sx := h * (1.0 + clampf((h - 8.0) * 0.02, -0.1, 0.15))
			by[hsh % VARIANTS].append(Transform3D(b.scaled(Vector3(sx, h, sx)), pos))
		elif h >= 0.5:
			by[VARIANTS].append(Transform3D(b.scaled(Vector3(1.0, clampf(h, 0.5, 1.8), 1.0)), pos))
	for v in by.size():
		var list: Array = by[v]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = stump() if v == VARIANTS else mesh(v)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "DeadTrees%d" % v
		mmi.multimesh = mm
		mmi.visibility_range_end = 420.0
		root.add_child(mmi)
		if v < VARIANTS:
			# (how far off is measured to the middle of the group, and a group's as wide as its chunk)
			mmi.visibility_range_end = NEAR
			# Build the far group from the same CPU transforms. Duplicating a
			# MultiMesh reads its GPU buffer back while chunks are streaming.
			var fm := MultiMesh.new()
			fm.transform_format = MultiMesh.TRANSFORM_3D
			fm.mesh = mesh(v, true)
			fm.instance_count = list.size()
			for i in list.size():
				fm.set_instance_transform(i, list[i])
			var fi := MultiMeshInstance3D.new()
			fi.name = "DeadTreesFar%d" % v
			fi.multimesh = fm
			fi.visibility_range_begin = NEAR
			fi.visibility_range_end = 420.0
			fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(fi)
