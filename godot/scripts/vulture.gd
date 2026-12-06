# The rad vulture, redone: a big carrion bird built from simple shapes (dark ragged plumage, a pale ruff, a bald red
# head and a hooked beak, long fingered wings) that flies. It wheels high over its patch on thermals, glides and
# flaps, and when it spots you it circles lower and stoops on you, rakes, and climbs away to come round again.
# Shot down, it tumbles out of the sky.
class_name Vulture

static func model() -> Node3D:
	# (build 38: its wings were flat boards and its body a few smooth eggs: "mobs look like html") Built now as the
	# animals are: lumpy shapes in a shader that roughs the feathers up, and wings of layered feathers, the coverts
	# short and close, the secondaries longer, the primaries long splayed fingers at the tip, each a thin tapered vane
	var root := Node3D.new()
	root.name = "Vulture"
	var feather := Color(0.14, 0.12, 0.1)
	var ruff := Color(0.66, 0.6, 0.52)
	var skin := Color(0.66, 0.28, 0.24, 0.0)
	var beak := Color(0.8, 0.74, 0.58, 0.0)
	var body := Node3D.new()
	body.name = "Body"
	body.position.y = 0.3
	root.add_child(body)
	var st := Beast._new_st()
	Beast._blob(st, Vector3(0, 0, 0), Vector3(0.15, 0.13, 0.32), feather, Basis(), 16, 10, 0.08, 3)
	Beast._blob(st, Vector3(0, 0.03, 0.2), Vector3(0.14, 0.12, 0.12), ruff, Basis(), 14, 8, 0.14, 5)
	Beast._tube(st, Vector3(0, 0.07, 0.26), Vector3(0, 0.13, 0.42), 0.045, 0.035, skin, 8)
	Beast._blob(st, Vector3(0, 0.15, 0.46), Vector3(0.055, 0.05, 0.07), skin, Basis(), 10, 8, 0.05, 7)
	Beast._horn(st, Vector3(0, 0.15, 0.52), Vector3(0, -0.1, 1), Vector3(0, -1, 0), 0.08, 0.02, beak)
	for sx in [-1.0, 1.0]:
		Beast._blob(st, Vector3(sx * 0.04, 0.17, 0.49), Vector3(0.008, 0.008, 0.008), Color(0.05, 0.03, 0.02, 0.0), Basis(), 6, 4, 0.0)
	# the tail, fanned
	for i in 7:
		_vane(st, Vector3((i - 3) * 0.025, -0.01, -0.26), Vector3((i - 3) * 0.12, 0, -1).normalized(), 0.26, 0.05, feather.darkened(0.1 * (i % 2)))
	# legs tucked up, the talons
	for sx in [-1.0, 1.0]:
		Beast._tube(st, Vector3(sx * 0.06, -0.08, -0.06), Vector3(sx * 0.06, -0.12, -0.18), 0.022, 0.016, skin, 6)
	var bm := Beast._mesh_of(st)
	body.add_child(bm)
	for side in [-1.0, 1.0]:
		var w := Node3D.new()
		w.name = "WingL" if side < 0 else "WingR"
		w.position = Vector3(side * 0.12, 0.05, 0.08)
		body.add_child(w)
		var ws := Beast._new_st()
		# the arm of the wing, and the coverts over it, then the secondaries hanging back from its trailing edge
		Beast._blob(ws, Vector3(side * 0.3, 0, -0.02), Vector3(0.32, 0.035, 0.13), feather, Basis(), 12, 6, 0.06, 11)
		for f in 7:
			var x: float = side * (0.06 + f * 0.085)
			_vane(ws, Vector3(x, -0.005, -0.08), Vector3(side * 0.06, 0, -1).normalized(), 0.3 - f * 0.008, 0.06, feather.darkened(0.06 * (f % 2)))
		for f in 6:
			_vane(ws, Vector3(side * (0.05 + f * 0.1), 0.02, 0.06), Vector3(side * 0.1, 0, -1).normalized(), 0.14, 0.07, ruff.darkened(0.25))
		w.add_child(Beast._mesh_of(ws))
		var outer := Node3D.new()
		outer.name = "Outer"
		outer.position = Vector3(side * 0.6, 0, 0)
		w.add_child(outer)
		var os := Beast._new_st()
		Beast._blob(os, Vector3(side * 0.18, 0, -0.03), Vector3(0.2, 0.03, 0.1), feather, Basis(), 10, 6, 0.06, 13)
		for f in 5:
			_vane(os, Vector3(side * (0.02 + f * 0.06), -0.005, -0.08), Vector3(side * 0.15, 0, -1).normalized(), 0.26, 0.055, feather)
		# the primaries: long, splayed like fingers, the outermost shortest
		for f in 6:
			var dir: Vector3 = Vector3(side * 1.0, 0, 0.35 - f * 0.2).normalized()
			_vane(os, Vector3(side * 0.32, 0, 0.04 - f * 0.035), dir, 0.36 - absf(f - 2.0) * 0.03, 0.045, feather.darkened(0.08))
		outer.add_child(Beast._mesh_of(os))
	root.scale = Vector3.ONE * 1.25
	return root

# one feather: a thin tapered vane from 'root' along dir, length L, width w at its base, a little curved
static func _vane(st: SurfaceTool, root: Vector3, dir: Vector3, L: float, w: float, col: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var lc := col.srgb_to_linear()
	lc.a = col.a
	var tip := root + dir * L + Vector3(0, -0.02, 0)
	var mid := root + dir * L * 0.5
	var pts := [root - side * w * 0.3, mid - side * w * 0.5, tip, mid + side * w * 0.5, root + side * w * 0.3]
	for tri in [[0, 1, 2], [0, 2, 4], [4, 2, 3]]:
		for up in [Vector3.UP, Vector3.DOWN]:
			var order: Array = tri if up == Vector3.UP else [tri[0], tri[2], tri[1]]
			for k in order:
				st.set_color(lc)
				st.set_normal(up)
				st.add_vertex((pts[k] as Vector3) + up * 0.003)

static func _m(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

static func _ell(p: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 12
	s.rings = 8
	mi.mesh = s
	mi.scale = size
	mi.position = at
	mi.rotation = rot
	mi.material_override = m
	p.add_child(mi)
	return mi

static func _box(p: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.material_override = m
	p.add_child(mi)
	return mi

# wings: a slow glide most of the time, deep beats when climbing; 'bank' rolls the body into a turn
static func pose(model: Node3D, t: float, flap: float, bank: float, pitch: float) -> void:
	var body := model.get_node_or_null("Body") as Node3D
	if body == null:
		return
	body.rotation = Vector3(-pitch, 0, -bank)
	var beat := sin(t * (3.0 + flap * 5.0))
	var a := 0.12 + beat * (0.06 + flap * 0.55)
	for side in [-1.0, 1.0]:
		var w := body.get_node_or_null("WingL" if side < 0 else "WingR") as Node3D
		if w:
			w.rotation.z = side * a
			var o := w.get_node_or_null("Outer") as Node3D
			if o:
				o.rotation.z = side * (a * 0.6 - 0.05 + flap * 0.1 * beat)
