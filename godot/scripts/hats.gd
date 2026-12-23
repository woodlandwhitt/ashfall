# Hats (build 106). They were a disc with a tin can on it and a ball with a box for a peak; these are turned and bent as
# the real ones are: a brim curled at the sides, a crown creased along the top and pinched in front, a cap cut in six
# panels with a curved peak, a steel helmet with its lip rolled. One mesh and one draw each, kept and shared.
# Built where the old ones were (the head bone's own space, the band at about y .15), so the hair still tucks in
# (Humanoid._hair_under).
class_name Hats

static var _meshes := {}
static var _mats := {}
static var _sh: Shader
const N := 40

static func mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"wide": _brimmed(st, 0.205, 0.05, 0.016, 0.0)
		"sheriff": _brimmed(st, 0.178, 0.034, 0.012, 0.0)
		"fedora": _brimmed(st, 0.158, 0.01, 0.02, 0.012)
		"bowler": _bowler(st)
		"flatcap": _flatcap(st)
		"cloche": _cloche(st)
		"helmet": _helmet(st)
		_: _cap(st)
	st.generate_normals()
	st.index()
	var m := st.commit()
	_meshes[kind] = m
	return m

# rows of points joined up: rows[j][i], each row N+1 long (or any length); col: COLOR for a row (r band, g edge)
static func _sheet(st: SurfaceTool, rows: Array, cols: Array, flip := false) -> void:
	for j in rows.size() - 1:
		var a: Array = rows[j]
		var b: Array = rows[j + 1]
		for i in a.size() - 1:
			var q := [[a, i, j], [a, i + 1, j], [b, i + 1, j + 1], [a, i, j], [b, i + 1, j + 1], [b, i, j + 1]]
			if flip:
				q.reverse()
			for v in q:
				var c: Color = cols[v[2]]
				st.set_color(c)
				st.set_uv(Vector2(float(v[1]) / (a.size() - 1), float(v[2]) / (rows.size() - 1)))
				st.add_vertex(v[0][v[1]])

static func _ring(f: Callable) -> Array:
	var r: Array = []
	for i in N + 1:
		r.append(f.call(TAU * i / N - PI))      # 0 is the front (+z); the row starts and ends at the back, where the seam is
	return r

static func _g(x: float, w: float) -> float:
	return exp(-(x * x) / (w * w))

static func _brimmed(st: SurfaceTool, R: float, curl: float, dip: float, snap: float) -> void:
	var brim := func(a: float, t: float, th: float) -> Vector3:
		var r := Vector2(lerpf(0.1, R, t), lerpf(0.115, R * 1.1, t))
		var side := absf(sin(a))
		var y := 0.15 + curl * pow(side, 2.2) * pow(t, 1.8) - dip * pow(absf(cos(a)), 2.0) * t * t - snap * t * maxf(0.0, cos(a))
		# (a brim that's been sat on: never quite the same twice round)
		y += 0.003 * t * sin(a * 3.0 + 1.0)
		return Vector3(sin(a) * r.x, y + th, 0.012 + cos(a) * r.y)
	var top: Array = []
	var c0: Array = []
	for t in [0.0, 0.25, 0.5, 0.75, 0.93]:
		top.append(_ring(func(a): return brim.call(a, t, 0.004)))
		c0.append(Color(0, 0.0, 0))
	top.append(_ring(func(a): return brim.call(a, 1.0, 0.003)))
	top.append(_ring(func(a): return brim.call(a, 1.012, 0.0)))
	top.append(_ring(func(a): return brim.call(a, 1.0, -0.003)))
	c0.append_array([Color(0, 1, 0), Color(0, 1, 0), Color(0, 1, 0)])
	for t in [0.75, 0.4, 0.0]:
		top.append(_ring(func(a): return brim.call(a, t, -0.003)))
		c0.append(Color(0, 0, 0))
	_sheet(st, top, c0, true)
	# the crown: band, sides drawn in, pinched either side of the front, creased along the top
	var side_r := func(a: float, h: float) -> Vector2:
		var k := lerpf(1.0, 0.84, h)
		var pinch := (_g(wrapf(a - 0.55, -PI, PI), 0.34) + _g(wrapf(a + 0.55, -PI, PI), 0.34)) * smoothstep(0.35, 1.0, h) * 0.2
		return Vector2(0.101, 0.116) * (k - pinch)
	var cr: Array = []
	var c1: Array = []
	for h in [-0.02, 0.0, 0.2, 0.21, 0.45, 0.7, 0.9, 0.98]:
		cr.append(_ring(func(a):
			var r: Vector2 = side_r.call(a, h)
			var bulge := 0.0022 if h > -0.01 and h < 0.205 else 0.0
			return Vector3(sin(a) * (r.x + bulge), 0.152 + 0.116 * h + 0.006 * h * cos(a), 0.012 + cos(a) * (r.y + bulge))))
		c1.append(Color(1.0 if h < 0.205 else 0.0, 1.0 if h > 0.95 else 0.0, 0))
	for s in [0.86, 0.6, 0.3, 0.02]:
		cr.append(_ring(func(a):
			var r: Vector2 = side_r.call(a, 1.0)
			var x: float = sin(a) * r.x * s
			var z: float = cos(a) * r.y * s
			return Vector3(x, 0.152 + 0.116 + 0.006 * cos(a) * s + 0.004 - 0.022 * _g(x, 0.022) * smoothstep(1.0, 0.75, s), 0.012 + z)))
		c1.append(Color(0, 0.6 if s > 0.8 else 0.0, 0))
	_sheet(st, cr, c1, true)

static func _dome(st: SurfaceTool, c: Vector3, r: Vector3, from := 0.0, band := 0.0) -> void:
	var rows: Array = []
	var cols: Array = []
	for j in 11:
		var e := lerpf(from, PI * 0.5 - 0.01, j / 10.0)
		rows.append(_ring(func(a): return c + Vector3(sin(a) * cos(e) * r.x, sin(e) * r.y, cos(a) * cos(e) * r.z)))
		cols.append(Color(1.0 if e < band else 0.0, 0, 0))
	_sheet(st, rows, cols, true)

static func _cap(st: SurfaceTool) -> void:
	# six panels: each a little fuller in its middle, the seams drawn in; COLOR.b marks them for the stitching
	var rows: Array = []
	var cols: Array = []
	for j in 12:
		var e := lerpf(-0.12, PI * 0.5 - 0.01, j / 11.0)
		rows.append(_ring(func(a):
			var full := 1.0 + 0.012 * absf(sin(a * 3.0)) * cos(e)
			return Vector3(sin(a) * cos(e) * 0.108 * full, 0.148 + sin(e) * 0.108 * (1.0 - 0.06 * maxf(0.0, -cos(a)) * cos(e)), -0.004 + cos(a) * cos(e) * 0.12 * full)))
		cols.append(Color(0, 0, 1))
	_sheet(st, rows, cols, true)
	_dome(st, Vector3(0, 0.2535, -0.004), Vector3(0.007, 0.005, 0.007))
	# the peak: bent over the brow, its corners down
	var peak := func(u: float, v: float, th: float) -> Vector3:
		var a := u * 1.02
		var base := Vector3(sin(a) * 0.106, 0.157, -0.004 + cos(a) * 0.118)
		var l := 0.075 * sqrt(maxf(0.0, 1.0 - pow(absf(u), 2.6)))
		var w := 1.0 - 0.1 * v
		return Vector3(base.x * w, base.y - 0.022 * u * u - 0.1 * l * v + 0.006 * v * (1.0 - u * u) + th, base.z + l * v)
	var pr: Array = []
	var pc: Array = []
	for q in [[0.0, 0.002, 0], [0.35, 0.002, 0], [0.7, 0.002, 0], [0.96, 0.0018, 1], [1.0, 0.0, 1], [0.96, -0.0018, 1], [0.5, -0.002, 0], [0.0, -0.002, 0]]:
		var r: Array = []
		for i in 25:
			r.append(peak.call(lerpf(-1.0, 1.0, i / 24.0), q[0], q[1]))
		pr.append(r)
		pc.append(Color(0, q[2], 0))
	_sheet(st, pr, pc, true)

static func _bowler(st: SurfaceTool) -> void:
	_dome(st, Vector3(0, 0.155, 0.01), Vector3(0.102, 0.105, 0.115), 0.0, 0.2)
	var rows: Array = []
	var cols: Array = []
	for q in [[0.0, 0.0], [0.4, 0.002], [0.8, 0.01], [1.0, 0.02], [0.99, 0.024], [0.93, 0.02], [0.8, 0.005], [0.0, -0.005]]:
		rows.append(_ring(func(a): return Vector3(sin(a) * lerpf(0.1, 0.142, q[0]), 0.155 + q[1] * (0.35 + pow(sin(a), 2.0)), 0.01 + cos(a) * lerpf(0.113, 0.158, q[0]))))
		cols.append(Color(0, 1.0 if q[0] > 0.9 else 0.0, 0))
	_sheet(st, rows, cols, true)

static func _flatcap(st: SurfaceTool) -> void:
	var rows: Array = []
	var cols: Array = []
	for q in [[0.15, 0.96], [0.157, 1.02], [0.172, 1.11], [0.195, 1.12], [0.219, 1.02], [0.239, 0.82], [0.253, 0.48], [0.257, 0.02]]:
		rows.append(_ring(func(a):
			var fr := maxf(0.0, cos(a))
			return Vector3(sin(a) * 0.106 * q[1], q[0] - 0.04 * fr * smoothstep(0.16, 0.24, q[0]) * q[1], 0.012 + cos(a) * (0.12 + 0.02 * fr) * q[1])))
		cols.append(Color(0, 0, 1))
	_sheet(st, rows, cols, true)
	var pr: Array = []
	for q in [[0.0, 0.002], [0.6, 0.002], [1.0, 0.0], [0.6, -0.002], [0.0, -0.002]]:
		var r: Array = []
		for i in 17:
			var u := lerpf(-1.0, 1.0, i / 16.0)
			r.append(Vector3(sin(u) * 0.108, 0.161 - 0.016 * u * u - 0.012 * q[0] + q[1], 0.012 + cos(u) * 0.13 + 0.042 * (1.0 - u * u) * q[0]))
		pr.append(r)
	_sheet(st, pr, [Color(0, 0, 0), Color(0, 0, 0), Color(0, 1, 0), Color(0, 0, 0), Color(0, 0, 0)], true)

static func _cloche(st: SurfaceTool) -> void:
	var rows: Array = []
	var cols: Array = []
	for q in [[0.106, 1.2, 0], [0.108, 1.21, 0], [0.12, 1.09, 0], [0.13, 1.045, 1], [0.15, 1.04, 1], [0.153, 1.02, 0], [0.18, 0.98, 0], [0.205, 0.88, 0], [0.225, 0.7, 0], [0.238, 0.45, 0], [0.243, 0.02, 0]]:
		rows.append(_ring(func(a): return Vector3(sin(a) * 0.112 * q[1], q[0] + 0.012 - 0.012 * cos(a) * smoothstep(0.13, 0.106, q[0]), cos(a) * 0.123 * q[1])))
		cols.append(Color(q[2], 0, 0))
	_sheet(st, rows, cols, true)

static func _helmet(st: SurfaceTool) -> void:
	var rows: Array = []
	var cols: Array = []
	for q in [[0.094, 0.99, 1], [0.0885, 1.085, 1], [0.0905, 1.105, 1], [0.0945, 1.1, 1], [0.102, 1.045, 0], [0.12, 1.02, 0], [0.145, 0.99, 0], [0.17, 0.92, 0], [0.193, 0.79, 0], [0.21, 0.62, 0], [0.222, 0.4, 0], [0.228, 0.2, 0], [0.2295, 0.01, 0]]:
		rows.append(_ring(func(a):
			var fr := maxf(0.0, cos(a))
			var low := smoothstep(0.12, 0.09, q[0])
			return Vector3(sin(a) * 0.126 * q[1], q[0] + 0.016 + 0.008 * low * fr * fr - 0.006 * low * maxf(0.0, -cos(a)), cos(a) * (0.137 + 0.012 * low * fr) * q[1])))
		cols.append(Color(0, q[2], 0))
	_sheet(st, rows, cols, true)

static func material(kind: String, col: Color) -> ShaderMaterial:
	var key := kind + col.to_html()
	if _mats.has(key):
		return _mats[key]
	if _sh == null:
		_sh = load("res://scripts/hat.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("col", col)
	# [scan, how many metres of it the hat shows, how much of the scan's slope, leather 1]
	var w: Array = {"wide": [9, 0.42, 0.5, 1.0], "sheriff": [9, 0.42, 0.45, 1.0], "helmet": [9, 0.5, 0.6, 0.0], "cap": [3, 0.16, 0.7, 0.0]}.get(kind, [3, 0.12, 0.5, 0.0])
	m.set_shader_parameter("lay", w[0])
	m.set_shader_parameter("size", w[1])
	m.set_shader_parameter("slope", w[2])
	m.set_shader_parameter("leather", w[3])
	m.set_shader_parameter("steel", 1.0 if kind == "helmet" else 0.0)
	_mats[key] = m
	return m

# the space inside each, for the hair to be pressed into: [centre, radii] of an egg
const INSIDE := {"cap": [Vector3(0, 0.148, -0.004), Vector3(0.107, 0.1045, 0.1176)], "helmet": [Vector3(0, 0.11, 0), Vector3(0.122, 0.13, 0.133)],
	"bowler": [Vector3(0, 0.155, 0.01), Vector3(0.102, 0.105, 0.115)], "cloche": [Vector3(0, 0.135, 0), Vector3(0.11, 0.118, 0.121)], "flatcap": [Vector3(0, 0.146, 0.008), Vector3(0.108, 0.105, 0.122)]}
