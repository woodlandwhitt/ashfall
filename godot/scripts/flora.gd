# The Ashwood's trees (build 15). data/flora.png (written by tools/terrain/expand.py, one pixel per metre like the
# ground mask) holds how thick the living pine forest is (red) and how many dead snags stand about (green). Every
# chunk the player is near gets its trees as two MultiMeshes, a detailed one for close up and a cheap one for
# further off, plus a trunk collider per tree; the coarse horizon chunks get a sparse far forest so the hills read as
# wooded from a distance. Meshes are built once, in code, vertex-coloured for scripts/tree.gdshader.
class_name Flora
extends RefCounted

const STEP := 4.6               # one candidate spot per this many metres, jittered
const NEAR := 120.0             # detailed trees out to here, cheap ones beyond
const VAR_PINE := 4
const VAR_DEAD := 3
static var img: Image
static var mat: ShaderMaterial
static var meshes: Dictionary = {}
static var far_on := true       # Quality turns the horizon forest off on Low

static func _ready_data() -> bool:
	if img == null:
		if not ResourceLoader.exists("res://data/flora.png"):
			return false
		var t := load("res://data/flora.png") as Texture2D
		if t == null:
			return false
		img = t.get_image()
		if img.is_compressed():
			img.decompress()
		mat = ShaderMaterial.new()
		mat.shader = preload("res://scripts/tree.gdshader")
		mat.set_shader_parameter("pine", load("res://tex/pine.png"))
	return true

static func at(x: float, z: float) -> Color:
	return img.get_pixel(clampi(int(x - Game.x0), 0, img.get_width() - 1), clampi(int(z - Game.z0), 0, img.get_height() - 1))

# ---------------------------------------------------------------- where the trees stand in one chunk
# [x, z, kind (0 pine, 1 dead), scale, yaw, tint]
static func spots(i: int, j: int, size: float, keep: float, mask: Image) -> Array:
	var out: Array = []
	if not _ready_data() or Game.area != "world":
		return out
	var x0 := Game.x0 + i * size
	var z0 := Game.z0 + j * size
	# a chunk the forest doesn't reach costs nothing: check a few samples first
	var any := false
	for a in 5:
		for b in 5:
			var c := at(x0 + a * size / 4.0, z0 + b * size / 4.0)
			if c.r > 0.02 or c.g > 0.02:
				any = true
	if not any:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 92821 + j * 68917 + 15
	var n := int(size / STEP)
	for gz in n:
		for gx in n:
			var x := x0 + (gx + rng.randf()) * STEP
			var z := z0 + (gz + rng.randf()) * STEP
			var r := rng.randf()
			var sc := rng.randf_range(0.75, 1.3)
			var yaw := rng.randf() * TAU
			var tint := rng.randf_range(0.82, 1.12)
			var c := at(x, z)
			var kind := -1
			if r < c.r * keep:
				kind = 0
			elif r < (c.r + c.g * 0.35) * keep:
				kind = 1
			if kind < 0:
				continue
			if mask:
				var mk := mask.get_pixel(clampi(int(x - Game.x0), 0, mask.get_width() - 1), clampi(int(z - Game.z0), 0, mask.get_height() - 1))
				if mk.r > 0.05:
					continue
			var h := Game.height(x, z)
			if absf(Game.height(x + 1.5, z) - h) > 1.6 or absf(Game.height(x, z + 1.5) - h) > 1.6:
				continue
			if Frontier.blocked(x, z):
				continue
			# (build 38) which of the shapes of its kind it grows as: four pines, three dead
			var v := rng.randi() % (VAR_PINE if kind == 0 else VAR_DEAD)
			out.append([x, z, kind, sc * (0.8 if kind == 1 else 1.0), yaw, tint, v])
	return out

# ---------------------------------------------------------------- a chunk's trees, its colliders
static func plant(root: Node3D, i: int, j: int, size: float, mask: Image) -> void:
	var sp := spots(i, j, size, 0.85, mask)
	if sp.is_empty():
		return
	var centre := Vector3(Game.x0 + (i + 0.5) * size, 0, Game.z0 + (j + 0.5) * size)
	centre.y = Game.height(centre.x, centre.z)
	var node := Node3D.new()
	node.name = "Trees"
	node.position = centre
	root.add_child(node)
	for lod in 2:
		for kv in VAR_PINE + VAR_DEAD:
			var kind := 0 if kv < VAR_PINE else 1
			var v := kv if kv < VAR_PINE else kv - VAR_PINE
			var list := sp.filter(func(s): return int(s[2]) == kind and int(s[6]) == v)
			if list.is_empty():
				continue
			var mmi := _multimesh(list, _mesh(kind, lod == 1, v), centre)
			mmi.name = "T%d_%d_%d" % [kind, v, lod]
			if lod == 0:
				mmi.visibility_range_end = NEAR
				mmi.visibility_range_end_margin = 10.0
			else:
				mmi.visibility_range_begin = NEAR
				mmi.visibility_range_begin_margin = 10.0
				mmi.visibility_range_end = 900.0
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mmi)
	_deadfall(node, sp, centre, i, j, size, mask)
	var body := StaticBody3D.new()
	body.name = "TreeBody"
	body.collision_layer = 1
	# (build 34) a 4 m post you walk into; a round goes past it and into the trunk as drawn, tapering as it rises,
	# so the hole sits in the bark (it used to hang in the air beside the thinner upper trunk)
	body.set_meta("approx", true)
	node.add_child(body)
	var vis := StaticBody3D.new()
	vis.name = "TreeVis"
	vis.set_meta("surf_wood", true)
	vis.collision_layer = Chunks.VIS_LAYER
	vis.collision_mask = 0
	node.add_child(vis)
	for s in sp:
		var x := float(s[0])
		var z := float(s[1])
		var sc := float(s[3])
		var bs := Basis(Vector3(1, 0, 0), sin(x * 1.7) * (0.06 if int(s[2]) == 1 else 0.02)) * Basis(Vector3.UP, float(s[4])).scaled(Vector3(sc, sc, sc))
		var r0 := 0.3 if int(s[2]) == 0 else 0.24
		var r1 := 0.07 if int(s[2]) == 0 else 0.05
		var th := 8.0 if int(s[2]) == 0 else 6.5
		var pts := PackedVector3Array()
		for k in 7:
			var a := k * TAU / 7.0
			pts.append(bs * Vector3(cos(a) * r0, 0.0, sin(a) * r0))
			pts.append(bs * Vector3(cos(a) * r1, th, sin(a) * r1))
		var cv := ConvexPolygonShape3D.new()
		cv.points = pts
		var vcs := CollisionShape3D.new()
		vcs.shape = cv
		vcs.position = Vector3(x, foot_y(x, z, r0 * sc), z) - centre
		vis.add_child(vcs)
	for s in sp:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = (0.32 if int(s[2]) == 0 else 0.22) * float(s[3])
		cyl.height = 4.0
		cs.shape = cyl
		cs.position = Vector3(float(s[0]), Game.height(float(s[0]), float(s[1])) + 2.0, float(s[1])) - centre
		body.add_child(cs)

# (build 106) what has come down in the wood: trunks, the root mounds of trees long gone, stones with their feet in the
# ground (scans by Poly Haven). A few to a chunk, in the clear between the trees; what's higher than your shin is solid
# [model, how big, how deep its foot is in the ground, solid, how often]
const DOWN := [["dead_tree_trunk_02", 1.0, 0.12, true, 0.24], ["dead_tree_trunk", 1.15, 0.03, false, 0.3], ["tree_stump_01", 1.0, 0.1, true, 0.18], ["tree_stump_02", 1.0, 0.12, true, 0.14],
	["namaqualand_boulder_06", 1.0, 0.16, true, 0.08], ["namaqualand_boulder_04", 0.8, 0.3, true, 0.06]]
static func _deadfall(node: Node3D, sp: Array, centre: Vector3, i: int, j: int, size: float, mask: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 7121 + j * 40503 + 106
	var body: StaticBody3D = null
	for k in int(size * size / 420.0):
		var x := centre.x + (rng.randf() - 0.5) * size
		var z := centre.z + (rng.randf() - 0.5) * size
		var yaw := rng.randf() * TAU
		var w := rng.randf()
		var sc := rng.randf_range(0.8, 1.2)
		if at(x, z).r < 0.3:
			continue
		if mask and mask.get_pixel(clampi(int(x - Game.x0), 0, mask.get_width() - 1), clampi(int(z - Game.z0), 0, mask.get_height() - 1)).r > 0.02:
			continue
		if sp.any(func(s): return absf(float(s[0]) - x) < 1.5 and absf(float(s[1]) - z) < 1.5) or Frontier.blocked(x, z):
			continue
		var n := Vector3(Game.height(x - 1.0, z) - Game.height(x + 1.0, z), 2.0, Game.height(x, z - 1.0) - Game.height(x, z + 1.0)).normalized()
		if n.y < 0.88:
			continue
		var q: Array = DOWN[0]
		for d in DOWN:
			q = d
			w -= float(d[4])
			if w <= 0.0:
				break
		var mi := Scans.whole(q[0], {"grime": 0.25, "dust": 0.12, "fade": 0.12, "tint": Vector3(1.15, 1.08, 1.0)})
		var f := Vector3(sin(yaw), 0, cos(yaw))
		f = (f - n * f.dot(n)).normalized()
		mi.transform = Transform3D(Basis(n.cross(f).normalized(), n, f) * (float(q[1]) * sc), Vector3(x, Game.height(x, z), z) - centre - n * float(q[2]) * sc)
		mi.visibility_range_end = 34.0      # (past that the trunks and the slope hide it)
		mi.visibility_range_end_margin = 4.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # (it lies in the pines' own)
		mi.lod_bias = 0.5
		node.add_child(mi)
		if q[3]:
			if body == null:
				body = StaticBody3D.new()
				body.name = "Deadfall"
				body.collision_layer = 1
				body.set_meta("surf_wood", true)
				node.add_child(body)
			if not _hull.has(q[0]):
				_hull[q[0]] = mi.mesh.create_convex_shape(true, true)
			var cs := CollisionShape3D.new()
			cs.shape = _hull[q[0]]
			cs.transform = mi.transform
			body.add_child(cs)
static var _hull := {}

# the sparse far forest on a coarse chunk (hidden with it when the chunk's detail streams in)
static func far(mi: MeshInstance3D, i: int, j: int, size: float, mask: Image) -> void:
	if not far_on:
		return
	var sp := spots(i, j, size, 0.4, mask)
	if sp.is_empty():
		return
	var centre := Vector3(Game.x0 + (i + 0.5) * size, 0, Game.z0 + (j + 0.5) * size)
	centre.y = Game.height(centre.x, centre.z)
	coarse_step = 8.0
	var mmi := _multimesh(sp, _mesh(0, true), centre)
	coarse_step = 0.0
	mmi.name = "FarTrees"
	mmi.position = centre
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(mmi)

# (build 38: "still floating trees".) Where a trunk stands: the lowest ground round its foot, and a little into it, so
# on a slope its downhill side doesn't hang over the ground (it stood at the height under its middle)
static func foot_y(x: float, z: float, r: float) -> float:
	var lo := Game.height(x, z)
	for k in 6:
		var a := k * TAU / 6.0
		lo = minf(lo, Game.height(x + cos(a) * r * 1.2, z + sin(a) * r * 1.2))
	return lo - 0.18

# the height of the coarse (8 m) ground at x, z as its mesh draws it: the far trees stand on that, not on the true
# ground (on a ridge or in a hollow the two part by a metre or three, and the trees floated or sank; build 33)
static var coarse_step := 0.0
static func coarse_h(x: float, z: float) -> float:
	var st := coarse_step
	var gx := (x - Game.x0) / st
	var gz := (z - Game.z0) / st
	var ix := floorf(gx)
	var iz := floorf(gz)
	var fx := gx - ix
	var fz := gz - iz
	var x0 := Game.x0 + ix * st
	var z0 := Game.z0 + iz * st
	var h00 := Game.height(x0, z0)
	var h10 := Game.height(x0 + st, z0)
	var h01 := Game.height(x0, z0 + st)
	var h11 := Game.height(x0 + st, z0 + st)
	if fx + fz <= 1.0:
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)

static func _multimesh(list: Array, mesh: Mesh, centre: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	var buf := PackedFloat32Array()
	for s in list:
		var x := float(s[0])
		var z := float(s[1])
		var sc := float(s[3])
		var bs := Basis(Vector3.UP, float(s[4])).scaled(Vector3(sc, sc, sc))
		# a little lean, more on dead ones
		bs = Basis(Vector3(1, 0, 0), sin(x * 1.7) * (0.06 if int(s[2]) == 1 else 0.02)) * bs
		var p := Vector3(x, (coarse_h(x, z) - 0.15) if coarse_step > 0.0 else foot_y(x, z, (0.3 if int(s[2]) == 0 else 0.24) * sc), z) - centre
		buf.append_array([bs.x.x, bs.y.x, bs.z.x, p.x, bs.x.y, bs.y.y, bs.z.y, p.y, bs.x.z, bs.y.z, bs.z.z, p.z])
		var t := float(s[5])
		buf.append_array([t, t * (0.95 + sin(z) * 0.05), t * 0.95, 1.0])
	mm.buffer = buf
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi

# ---------------------------------------------------------------- meshes
# (build 38: "make it so that every single one isn't identical".) The shapes a pine or a dead tree grows in:
#   pines  0 the old one, tiered and full; 1 a tall narrow spruce, many drooping tiers, blue-dark; 2 a round, open
#          pine, few broad tiers high on a bare trunk, yellower; 3 windswept and sparse, tiers knocked aside, browning
#   dead   0 the old snag with limbs; 1 broken off short, thick, a few stubs; 2 tall, bare, a crown of many limbs
static func _mesh(kind: int, cheap: bool, v := 0) -> Mesh:
	var key := "%d_%d_%d" % [kind, int(cheap), v]
	if meshes.has(key):
		return meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + kind + v * 31
	var bark := Color(0.27, 0.2, 0.14).lerp(Color(0.33, 0.28, 0.24), float(v) * 0.2)
	if kind == 0:
		# [height, tiers, tier height, radius, first tier, droop, colour low, colour high, trunk share, jitter]
		var P: Array = [[10.0, 5, 0.3, 0.25, 0.2, 0.18, Color(0.11, 0.19, 0.1), Color(0.2, 0.31, 0.15), 0.8, 0.0],
			[13.0, 7, 0.22, 0.17, 0.12, 0.28, Color(0.08, 0.15, 0.11), Color(0.15, 0.25, 0.17), 0.85, 0.0],
			[8.5, 4, 0.26, 0.33, 0.38, 0.08, Color(0.16, 0.22, 0.1), Color(0.29, 0.36, 0.16), 0.9, 0.05],
			[11.0, 4, 0.27, 0.24, 0.26, 0.22, Color(0.17, 0.19, 0.1), Color(0.3, 0.3, 0.16), 0.85, 0.35]][v % 4]
		var H: float = P[0]
		_cone(st, Vector3.ZERO, 0.3, 0.07, H * float(P[8]), 4 if cheap else 8, bark, bark.darkened(0.2), false)
		if not cheap:      # (build 106) the foot of it spreads into the ground
			_cone(st, Vector3(0, -0.12, 0), 0.52, 0.355, 0.42, 8, bark.darkened(0.25), bark, false, 0.0, 0.16)
			_cone(st, Vector3(0, 0.3, 0), 0.355, 0.27, 0.8, 8, bark, bark, false)
		if cards():
			_boughs(st, P, v % 4, cheap, rng)
			st.index()
			var mb := st.commit()
			meshes[key] = mb
			return mb
		var tiers: int = maxi(2, int(P[1]) / 2) if cheap else int(P[1])
		for t in tiers:
			var f := float(t) / tiers
			var y := H * (float(P[4]) + f * (0.82 - float(P[4])))
			var ht := H * float(P[2]) * (1.4 if cheap else 1.0) * (1.0 - f * 0.25)
			var rad := H * float(P[3]) * (1.0 - f * 0.62) * (1.15 if cheap else 1.0) * rng.randf_range(0.88, 1.1)
			var low: Color = (P[6] as Color).lerp((P[6] as Color).lightened(0.25), f)
			var high: Color = (P[7] as Color).lerp((P[7] as Color).lightened(0.15), f)
			# (a windswept tree's tiers knocked off its line, all one way)
			var off := Vector3(0.6, 0, 0.25) * float(P[9]) * rad * f
			_cone(st, Vector3(off.x, y, off.z), rad, 0.0, ht, 5 if cheap else 9, low, high, true, rng.randf() * TAU, 0.0 if cheap else float(P[5]))
	else:
		var grey := Color(0.36, 0.33, 0.3).lerp(Color(0.3, 0.25, 0.2), float(v) * 0.3)
		match v % 3:
			1:
				_cone(st, Vector3.ZERO, 0.32, 0.2, 3.6, 4 if cheap else 7, grey.darkened(0.3), grey, false)
				if not cheap:
					for b in 3:
						var a := rng.randf() * TAU
						_limb(st, Vector3(0, rng.randf_range(1.4, 3.2), 0), Vector3(cos(a), rng.randf_range(0.1, 0.5), sin(a)).normalized(), rng.randf_range(0.3, 0.7), 0.08, grey.darkened(0.1), grey)
			2:
				_cone(st, Vector3.ZERO, 0.26, 0.06, 8.5, 4 if cheap else 6, grey.darkened(0.25), grey, false)
				for b in (3 if cheap else 9):
					var y := rng.randf_range(3.6, 7.6)
					var a := rng.randf() * TAU
					var dir := Vector3(cos(a), rng.randf_range(0.6, 1.3), sin(a)).normalized()
					_limb(st, Vector3(0, y, 0), dir, rng.randf_range(1.2, 2.6) * (1.0 - y / 12.0), 0.07, grey.darkened(0.1), grey)
			_:
				_cone(st, Vector3.ZERO, 0.24, 0.05, 6.5, 4 if cheap else 6, grey.darkened(0.25), grey, false)
				if not cheap:
					for b in 5:
						var y := rng.randf_range(2.2, 5.4)
						var a := rng.randf() * TAU
						var up := rng.randf_range(0.5, 1.0)
						var dir := Vector3(cos(a), up, sin(a)).normalized()
						_limb(st, Vector3(0, y, 0), dir, rng.randf_range(1.0, 2.2) * (1.0 - y / 9.0), 0.07, grey.darkened(0.1), grey)
	st.index()
	var m := st.commit()
	meshes[key] = m
	return m

# (build 105) pines as they grow, in place of a stack of cones: at the heart of it the whole tree drawn from the side on
# two crossed cards (which is all of it, far off), and near to, whorls of boughs standing out of that, each a card of a
# real bough's shape, hanging by its own weight. About as many triangles as the cones. On High and Ultra
static func cards() -> bool:
	return Quality.detail >= 2

static func _quad(st: SurfaceTool, p: Array, n: Vector3, c: Color, r: Rect2) -> void:
	var u := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		# (lit as the tree's own rounded shape, not as flat cards)
		st.set_normal((n + Vector3(p[k].x, 0, p[k].z).normalized() * 0.9).normalized())
		st.set_uv(u[k])
		st.add_vertex(p[k])

static func _boughs(st: SurfaceTool, P: Array, v: int, cheap: bool, rng: RandomNumberGenerator) -> void:
	var H: float = P[0]
	var wide: float = H * float(P[3]) * 1.12
	var whole := Rect2(v * 0.25 + 0.002, 0.502, 0.246, 0.496)
	var low: Color = P[6]
	var high: Color = P[7]
	var mid := low.lerp(high, 0.65)
	var s := 1.0 if cheap else 0.82
	for k in 2:
		var a := k * PI * 0.5 + 0.3
		var d := Vector3(cos(a), 0, sin(a)) * wide * s
		_quad(st, [-d + Vector3(0, H, 0), d + Vector3(0, H, 0), d, -d], Vector3(-sin(a), 0.6, cos(a)), mid if cheap else low.lerp(high, 0.35), whole)
	if cheap:
		return
	var n: int = int(P[1]) + 2
	for t in n:
		var f := float(t) / n
		var y := H * (float(P[4]) + f * (0.93 - float(P[4])))
		var rad := wide * (1.0 - f * 0.86)
		var m := 6 if f < 0.6 else 5
		var turn := rng.randf() * TAU
		for i in m:
			var a := turn + (i + rng.randf_range(-0.2, 0.2)) * TAU / m
			var d := Vector3(cos(a), 0, sin(a))
			var L := rad * rng.randf_range(0.8, 1.15)
			var fall := L * (float(P[5]) + 0.12 + rng.randf_range(-0.08, 0.1)) * (1.0 - f * 0.9) - L * f * 0.25
			var side := Vector3(-d.z, 0, d.x).rotated(d, rng.randf_range(-0.55, 0.55)) * L * 0.36
			var o := Vector3(0, y, 0)
			var tip := o + d * L - Vector3(0, fall, 0)
			_quad(st, [o - side, tip - side, tip + side, o + side], Vector3(0, 1, 0), low.lerp(high, clampf(0.3 + f * 0.7 + rng.randf_range(-0.15, 0.2), 0.0, 1.0)), Rect2((i % 2) * 0.5 + 0.002, 0.1, 0.494, 0.3))

# a cone or tapered cylinder standing on 'base', with an underside skirt for the needle tiers
static func _cone(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, seg: int, c0: Color, c1: Color, skirt: bool, rot := 0.0, droop := 0.0) -> void:
	var top := base + Vector3(0, h, 0)
	for k in seg:
		var a0 := rot + k * TAU / seg
		var a1 := rot + (k + 1) * TAU / seg
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var j0 := 1.0 + sin(a0 * 3.0 + h) * droop
		var j1 := 1.0 + sin(a1 * 3.0 + h) * droop
		var b0 := base + d0 * r0 * j0 - Vector3(0, droop * r0 * 0.4 * j0, 0)
		var b1 := base + d1 * r0 * j1 - Vector3(0, droop * r0 * 0.4 * j1, 0)
		var t0 := top + d0 * r1
		var t1 := top + d1 * r1
		var n0 := (d0 * h + Vector3(0, r0 - r1, 0)).normalized()
		var n1 := (d1 * h + Vector3(0, r0 - r1, 0)).normalized()
		tri(st, [b0, t1, b1], [n0, n1, n1], [c0, c1, c0])
		if r1 > 0.0:
			tri(st, [b0, t0, t1], [n0, n0, n1], [c0, c1, c1])
		if skirt:
			# the underside of the tier, dark, so you can't see into it from below
			var mid := base + Vector3(0, h * 0.25, 0)
			var dk := c0.darkened(0.45)
			tri(st, [b0, b1, mid], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], [dk, dk, c0.darkened(0.55)])

static func _limb(st: SurfaceTool, from: Vector3, dir: Vector3, length: float, r: float, c0: Color, c1: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var up := side.cross(dir).normalized()
	var to := from + dir * length
	for k in 4:
		var a0 := k * TAU / 4.0
		var a1 := (k + 1) * TAU / 4.0
		var o0 := (side * cos(a0) + up * sin(a0))
		var o1 := (side * cos(a1) + up * sin(a1))
		tri(st, [from + o0 * r, to + o1 * r * 0.2, from + o1 * r], [o0, o1, o1], [c0, c1, c0])
		tri(st, [from + o0 * r, to + o0 * r * 0.2, to + o1 * r * 0.2], [o0, o0, o1], [c0, c1, c1])

# one triangle, wound so its front faces the way its normals point (Godot's front faces are clockwise)
static func tri(st, p: Array, n: Array, c: Array) -> void:
	if st is Frontier.KitBuf:
		(st as Frontier.KitBuf).tri(p[0], p[1], p[2], n[0], n[1], n[2], c[0], c[1], c[2])
		return
	var nn: Vector3 = n[0] + n[1] + n[2]
	var order := [0, 1, 2]
	if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(nn) > 0.0:
		order = [0, 2, 1]
	for k in order:
		_v(st, p[k], n[k], c[k])

static func _v(st: SurfaceTool, p: Vector3, n: Vector3, c: Color) -> void:
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(Vector2(-1, -1))
	st.add_vertex(p)
