# Clubs and blades, made properly (build 106: "better looking weapons", "better grips"). Each is built along +Y with the
# middle of its handle at the origin and its edge toward +Z, in the guns' own material (gun.gdshader) with turned edges.
# And the fist that holds one: tunnel() closes the hand in arithmetic until the hollow its fingers make is as wide as
# the handle, and says where that hollow runs, so the handle goes through the hand and not beside it.
class_name MeleeKit

const STEEL := [0, Color(0.3, 0.295, 0.285), 0.06, 0.75]
const DARK := [0, Color(0.075, 0.076, 0.08), 0.1, 0.45]
const IRON := [0, Color(0.12, 0.115, 0.11), 0.5, 0.25]
const LEAD := [0, Color(0.13, 0.133, 0.138), 0.22, 0.2]
const WOOD := [1, Color(0.17, 0.078, 0.033), 0.0, 0.6]
const PALE := [1, Color(0.3, 0.185, 0.09), 0.0, 0.4]
const EBONY := [1, Color(0.045, 0.024, 0.014), 0.0, 0.9]
const GRIP := [3, Color(0.016, 0.016, 0.016), 0.0, 0.1]
const TAPE := [3, Color(0.05, 0.047, 0.042), 0.0, 0.1]
const BRASS := [4, Color(0.55, 0.34, 0.12), 0.0, 0.7]
const SILVER := [0, Color(0.55, 0.545, 0.53), 0.0, 0.9]
const PEARL := [5, Color(0.62, 0.58, 0.52), 0.0, 1.0]
const PAINT := [5, Color(0.19, 0.022, 0.014), 0.3, 0.25]
const RED := [5, Color(0.2, 0.026, 0.018), 0.15, 0.3]

# how thick the handle is where it's held (half its width, metres)
const THICK := {"combat_knife": 0.0135, "knife": 0.0135, "bowie": 0.0145, "cleaver": 0.0135, "machete": 0.0145, "claw_hammer": 0.0145, "lead_pipe": 0.0165, "d23_cane": 0.0125, "d23_hatpin": 0.0095, "d23_razor": 0.0095}

# (build 106) the ones there's a scan of (Poly Haven): each turned, its handle brought to the thickness and the place of
# the one the hands were fitted to. [model, how it's laid along +Y, how worn (scan.gdshader)]
static var SCAN := {
	"machete": ["machete", Transform3D(Basis.from_scale(Vector3(0.8, 0.86, 0.8)), Vector3(0, 0.045, -0.0045)), {"fade": 0.1, "grime": 0.25, "dust": 0.0, "rust": 0.3}],
	"sledge": ["sledgehammer_01", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.834, 0.834, 0.9)), Vector3(0, 0.513, 0)), {"fade": 0.55, "tint": Vector3(0.5, 0.42, 0.34), "grime": 0.95, "dust": 0.0, "rust": 0.85, "rust_y": 0.6}],
	"pickaxe": ["picke_dirty_01", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.62, 0.75, 0.97)), Vector3(0, 0.165, 0.002)), {"fade": 0.0, "tint": Vector3(0.8, 0.7, 0.6), "grime": 0.6, "dust": 0.0, "rust": 0.3}],
	"shovel": ["rusted_spade_01", Transform3D(Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3(1.16, 0.83, 1.16)), Vector3(0, 0.392, 0.0087)), {"fade": 0.0, "grime": 0.35, "dust": 0.0, "rust": 0.7, "rust_y": 0.46}],
	"fire_axe": ["wooden_axe", Transform3D(Basis.from_scale(Vector3(1.75, 1.3, 1.05)), Vector3(0, 0.17, 0.0)), {"fade": 0.1, "tint": Vector3(0.9, 0.8, 0.72), "grime": 0.5, "dust": 0.0, "rust": 0.2, "paint": Color(0.3, 0.02, 0.012, 0.9), "paint_y": 0.585}],
}
static var _kept := {}
static var _mats := {}

class Shape:
	var S := {}          # material key -> [SurfaceTool, spec]
	func st(m: Array) -> SurfaceTool:
		var k := str(m)
		if not S.has(k):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			S[k] = [s, m]
		return S[k][0]
	func quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		for p in [a, c, b, a, d, c]:
			s.set_uv(Vector2.ZERO)
			s.add_vertex(p)
	# rings of points one above the other, closed at both ends. smooth: round things; sharp corners stay sharp (GunBevel)
	func loft(m: Array, R: Array, round_ := true) -> void:
		var s := st(m)
		s.set_smooth_group(0 if round_ else -1)
		for j in R.size() - 1:
			var a: Array = R[j]
			var b: Array = R[j + 1]
			for i in a.size():
				var i2 := (i + 1) % a.size()
				quad(s, a[i], b[i], b[i2], a[i2])
		s.set_smooth_group(-1)
		for e in [0, R.size() - 1]:
			var r: Array = R[e]
			var c := Vector3.ZERO
			for p in r:
				c += p
			c /= r.size()
			for i in r.size():
				var i2 := (i + 1) % r.size()
				for p in ([c, r[i2], r[i]] if e == 0 else [c, r[i], r[i2]]):
					s.set_uv(Vector2.ZERO)
					s.add_vertex(p)
	# a rod: rows of [y, half width across, half depth front to back, forward offset]
	func rod(m: Array, rows: Array, n := 14) -> void:
		var R: Array = []
		for r in rows:
			var ring: Array = []
			for i in n:
				var a := TAU * i / n
				ring.append(Vector3(cos(a) * r[1], r[0], sin(a) * r[2] + (r[3] if r.size() > 3 else 0.0)))
			R.append(ring)
		loft(m, R)
	# the same lying along z: rows of [z, half width, half height, y]
	func bar(m: Array, rows: Array, n := 10, turn := 0.0) -> void:
		var R: Array = []
		for r in rows:
			var ring: Array = []
			for i in n:
				var a := -TAU * i / n + turn
				ring.append(Vector3(cos(a) * r[1], r[3] + sin(a) * r[2], r[0]))
			R.append(ring)
		loft(m, R, n > 8)
	# a box, slab-sided
	func box(m: Array, c: Vector3, h: Vector3) -> void:
		var R: Array = []
		for y in [-1.0, 1.0]:
			R.append([c + Vector3(h.x, h.y * y, h.z), c + Vector3(-h.x, h.y * y, h.z), c + Vector3(-h.x, h.y * y, -h.z), c + Vector3(h.x, h.y * y, -h.z)])
		loft(m, R, false)
	# a blade: rows of [y, back z, edge z, thickness, how far up from the edge it's ground]
	func blade(m: Array, rows: Array) -> void:
		var R: Array = []
		for r in rows:
			var t: float = r[3] * 0.5
			var g := lerpf(r[2], r[1], r[4])
			R.append([Vector3(t, r[0], r[1]), Vector3(t, r[0], g), Vector3(0.0001, r[0], r[2]), Vector3(-0.0001, r[0], r[2]), Vector3(-t, r[0], g), Vector3(-t, r[0], r[1])])
		loft(m, R, false)

static func has(k: String) -> bool:
	return k in ["combat_knife", "knife", "bowie", "cleaver", "machete", "claw_hammer", "lead_pipe", "d23_cane", "d23_hatpin", "d23_razor", "bat", "sledge", "fire_axe", "pickaxe", "shovel", "piston_fist"]

# (build 106) every long tool's on the same haft as the sledge, so both hands hold it as they hold the sledge: the old
# axe, pick and shovel had square posts for handles, as thick as a wrist
const FIT := {"fire_axe": "sledge", "pickaxe": "sledge", "shovel": "sledge"}
static func fit(k: String) -> String:
	return FIT.get(k, k)

static func mat(m: Array, fwd := Vector3(0, 1, 0), wear := 0.6) -> ShaderMaterial:
	var k := str(m) + str(fwd)
	if not _mats.has(k):
		var o := ShaderMaterial.new()
		o.shader = load("res://scripts/gun.gdshader")
		o.set_shader_parameter("t_d", load("res://tex/gun_d.png"))
		o.set_shader_parameter("t_n", load("res://tex/gun_n.png"))
		o.set_shader_parameter("fwd", fwd)
		o.set_shader_parameter("kind", m[0])
		o.set_shader_parameter("col", Vector3(m[1].r, m[1].g, m[1].b))
		o.set_shader_parameter("rust", m[2])
		o.set_shader_parameter("shine", m[3])
		o.set_shader_parameter("wear", wear)
		o.set_shader_parameter("bev", true)
		_mats[k] = o
	return _mats[k]

static func mesh(k: String) -> ArrayMesh:
	if _kept.has(k):
		return _kept[k]
	if SCAN.has(k):
		var q: Array = SCAN[k]
		_kept[k] = Scans.bake(q[0], q[1], q[2])
		return _kept[k]
	var s := Shape.new()
	match k:
		"combat_knife", "knife":
			var rows: Array = [[-0.066, 0.0105, 0.0125], [-0.063, 0.0135, 0.0165], [-0.052, 0.014, 0.017]]
			for i in 7:      # the rings of it
				var y := -0.045 + i * 0.0145
				rows.append_array([[y, 0.0135, 0.0165], [y + 0.0015, 0.0122, 0.0152], [y + 0.0035, 0.0122, 0.0152], [y + 0.005, 0.0135, 0.0165]])
			rows.append([0.058, 0.0135, 0.0165])
			s.rod(GRIP, rows, 16)
			s.rod(DARK, [[-0.074, 0.009, 0.011], [-0.0725, 0.012, 0.0145], [-0.064, 0.012, 0.0145]], 16)
			s.box(DARK, Vector3(0, 0.062, 0.002), Vector3(0.0085, 0.004, 0.032))
			s.blade(STEEL, [[0.064, -0.013, 0.016, 0.0052, 0.5], [0.15, -0.013, 0.0165, 0.005, 0.5], [0.185, -0.0125, 0.0165, 0.0046, 0.5], [0.21, -0.006, 0.0135, 0.0036, 0.5], [0.229, 0.001, 0.008, 0.0022, 0.5], [0.24, 0.0045, 0.005, 0.0006, 0.5]])
		"bowie":
			s.rod(WOOD, [[-0.068, 0.0115, 0.0155, -0.002], [-0.064, 0.0145, 0.0195, -0.002], [-0.045, 0.0145, 0.0175, -0.001], [-0.015, 0.0145, 0.0165, 0.0], [0.02, 0.0145, 0.0175, 0.001], [0.05, 0.0132, 0.0155, 0.0], [0.058, 0.0125, 0.015, 0.0]], 18)
			s.rod(BRASS, [[-0.075, 0.0105, 0.014, -0.002], [-0.073, 0.0135, 0.018, -0.002], [-0.066, 0.0135, 0.018, -0.002]], 18)
			for y in [-0.04, 0.0, 0.036]:
				s.box(BRASS, Vector3(0, y, 0), Vector3(0.0149, 0.0028, 0.0028))
			s.bar(BRASS, [[-0.034, 0.0035, 0.0035, 0.058], [-0.032, 0.0062, 0.0062, 0.0585], [-0.024, 0.006, 0.0045, 0.0605], [0.0, 0.0085, 0.0045, 0.062], [0.026, 0.006, 0.0045, 0.0635], [0.036, 0.0062, 0.0062, 0.066], [0.038, 0.0035, 0.0035, 0.0665]], 10)
			s.blade(STEEL, [[0.066, -0.0165, 0.017, 0.0064, 0.45], [0.09, -0.0165, 0.0195, 0.0064, 0.5], [0.2, -0.0165, 0.0225, 0.006, 0.5], [0.245, -0.0135, 0.0225, 0.0052, 0.5], [0.275, -0.004, 0.0185, 0.004, 0.5], [0.3, 0.004, 0.011, 0.0024, 0.5], [0.313, 0.0075, 0.008, 0.0006, 0.5]])
		"cleaver":
			s.rod(PALE, [[-0.066, 0.011, 0.0165, 0.003], [-0.062, 0.0135, 0.0195, 0.003], [-0.045, 0.0135, 0.0175, 0.001], [0.0, 0.0135, 0.0155, 0.0], [0.04, 0.0135, 0.0165, 0.0], [0.056, 0.0125, 0.016, 0.0]], 18)
			s.box(STEEL, Vector3(0, -0.004, 0.0005), Vector3(0.0022, 0.0665, 0.0172))
			for y in [-0.044, -0.003, 0.038]:
				s.box(BRASS, Vector3(0, y, 0), Vector3(0.0141, 0.0032, 0.0032))
			s.blade(STEEL, [[0.054, -0.012, 0.014, 0.005, 0.3], [0.066, -0.0165, 0.03, 0.005, 0.22], [0.076, -0.018, 0.072, 0.005, 0.16], [0.17, -0.0195, 0.078, 0.0048, 0.16], [0.235, -0.0205, 0.0775, 0.0045, 0.16], [0.243, -0.0195, 0.075, 0.0036, 0.16]])
		"machete":
			var rows: Array = [[-0.074, 0.011, 0.018, 0.006], [-0.069, 0.0145, 0.022, 0.006], [-0.056, 0.0145, 0.0185, 0.002]]
			for i in 6:
				var y := -0.045 + i * 0.017
				rows.append_array([[y, 0.0145, 0.0172, 0.0], [y + 0.0055, 0.0145, 0.0172, 0.0], [y + 0.007, 0.0132, 0.0158, 0.0], [y + 0.0095, 0.0132, 0.0158, 0.0], [y + 0.011, 0.0145, 0.0172, 0.0]])
			rows.append([0.062, 0.0138, 0.017, 0.0])
			s.rod(GRIP, rows, 16)
			s.blade(DARK, [[0.06, -0.015, 0.015, 0.0036, 0.25], [0.1, -0.0155, 0.02, 0.0034, 0.22], [0.25, -0.0175, 0.029, 0.0032, 0.2], [0.4, -0.02, 0.039, 0.003, 0.2], [0.455, -0.018, 0.042, 0.003, 0.2], [0.49, -0.006, 0.037, 0.0026, 0.2], [0.507, 0.012, 0.027, 0.0018, 0.3], [0.512, 0.019, 0.0205, 0.0008, 0.4]])
		"claw_hammer":
			s.rod(PALE, [[-0.078, 0.0125, 0.0165], [-0.073, 0.0148, 0.0195], [-0.05, 0.0145, 0.018], [0.0, 0.0145, 0.0165], [0.05, 0.0138, 0.0165], [0.09, 0.0105, 0.0138], [0.16, 0.0098, 0.0135], [0.2, 0.0105, 0.0148], [0.262, 0.0105, 0.0148]], 18)
			s.bar(DARK, [[0.062, 0.0135, 0.0135, 0.232], [0.0605, 0.0155, 0.0155, 0.232], [0.05, 0.0155, 0.0155, 0.232], [0.046, 0.0125, 0.0125, 0.232], [0.03, 0.0105, 0.0105, 0.232], [0.021, 0.0165, 0.0165, 0.232], [-0.021, 0.0165, 0.0165, 0.232], [-0.026, 0.015, 0.012, 0.233]], 8, PI / 8.0)
			for sx in [-1.0, 1.0]:      # the claw, split and drooping
				var R: Array = []
				for q in [[-0.022, 0.0095, 0.0075, 0.233, 0.0065], [-0.04, 0.0098, 0.0062, 0.2325, 0.0078], [-0.058, 0.009, 0.0048, 0.2275, 0.0088], [-0.074, 0.0075, 0.003, 0.2185, 0.0092], [-0.086, 0.0055, 0.0012, 0.2075, 0.009]]:
					var c := Vector3(sx * q[4], q[3], q[0])
					var w: float = q[1] * 0.62
					R.append([c + Vector3(w, q[2], 0), c + Vector3(w, -q[2], 0), c + Vector3(-w, -q[2], 0), c + Vector3(-w, q[2], 0)])
				s.loft(DARK, R, false)
			s.box(IRON, Vector3(0, 0.262, 0), Vector3(0.0016, 0.0012, 0.011))
		"lead_pipe":
			s.rod(LEAD, [[-0.085, 0.0125, 0.0125], [-0.0835, 0.015, 0.015], [0.2, 0.015, 0.015], [0.5, 0.0152, 0.015, 0.001], [0.512, 0.015, 0.015, 0.001]], 18)
			var tp: Array = [[-0.062, 0.0152, 0.0152]]
			for i in 7:      # tape wound round where it's held
				var y := -0.061 + i * 0.0175
				tp.append_array([[y, 0.0166, 0.0166], [y + 0.0155, 0.0172, 0.0172], [y + 0.0165, 0.0162, 0.0162]])
			tp.append([0.063, 0.0152, 0.0152])
			s.rod(TAPE, tp, 18)
			s.rod(IRON, [[0.478, 0.0165, 0.0165, 0.001], [0.48, 0.021, 0.021, 0.001], [0.488, 0.0215, 0.0215, 0.001], [0.491, 0.0195, 0.0195, 0.001], [0.522, 0.0195, 0.0195, 0.001], [0.525, 0.0215, 0.0215, 0.001], [0.533, 0.021, 0.021, 0.001], [0.535, 0.0165, 0.0165, 0.001]], 8)
		"d23_cane":
			s.rod(EBONY, [[-0.13, 0.0105, 0.0105], [0.1, 0.0125, 0.0125], [0.62, 0.0122, 0.0122]], 16)
			s.rod(SILVER, [[0.585, 0.0135, 0.0135], [0.588, 0.0142, 0.0142], [0.62, 0.0142, 0.0142], [0.626, 0.0118, 0.0118], [0.632, 0.0165, 0.0165], [0.642, 0.0225, 0.0225], [0.654, 0.025, 0.025], [0.666, 0.0225, 0.0225], [0.675, 0.0145, 0.0145], [0.679, 0.004, 0.004]], 18)
		"d23_hatpin":
			s.rod(STEEL, [[-0.05, 0.0017, 0.0017], [0.14, 0.0016, 0.0016], [0.2, 0.0011, 0.0011], [0.218, 0.0002, 0.0002]], 8)
			s.rod(PEARL, [[-0.074, 0.002, 0.002], [-0.0725, 0.0075, 0.0075], [-0.067, 0.0118, 0.0118], [-0.06, 0.0128, 0.0128], [-0.053, 0.0105, 0.0105], [-0.0485, 0.005, 0.005]], 18)
			s.rod(BRASS, [[-0.049, 0.0058, 0.0058], [-0.047, 0.0062, 0.0062], [-0.044, 0.003, 0.003]], 14)
		"d23_razor":
			s.box(EBONY, Vector3(0.0045, -0.004, 0.0), Vector3(0.0022, 0.068, 0.0095))
			s.box(EBONY, Vector3(-0.0045, -0.004, 0.0), Vector3(0.0022, 0.068, 0.0095))
			for y in [-0.062, 0.058]:
				s.box(SILVER, Vector3(0, y, 0), Vector3(0.0074, 0.0024, 0.0024))
			s.blade(SILVER, [[0.052, -0.005, 0.005, 0.0042, 0.2], [0.078, -0.0055, 0.0065, 0.0046, 0.25], [0.086, -0.008, 0.0165, 0.0052, 0.75], [0.15, -0.008, 0.0165, 0.005, 0.75], [0.158, -0.006, 0.0145, 0.0042, 0.75]])
		"bat":
			s.rod(PALE, [[-0.1, 0.021, 0.021], [-0.097, 0.0265, 0.0265], [-0.09, 0.0265, 0.0265], [-0.082, 0.0212, 0.0212], [0.15, 0.0268, 0.0268], [0.36, 0.0345, 0.0345], [0.52, 0.0425, 0.0425], [0.66, 0.045, 0.045], [0.69, 0.041, 0.041], [0.702, 0.029, 0.029]], 20)
			var r := RandomNumberGenerator.new()
			r.seed = 4
			for i in 13:      # the nails, driven any old how
				var y := 0.45 + i * 0.0175
				var a := r.randf() * TAU
				var d := Vector3(cos(a), r.randf_range(-0.2, 0.3), sin(a)).normalized()
				var u := d.cross(Vector3.UP).normalized() * 0.0019
				var v := d.cross(u).normalized() * 0.0019
				var o := Vector3(0, y, 0)
				var R: Array = []
				for q in [[0.036, 1.0], [0.074, 1.0], [0.0742, 2.6], [0.0762, 2.6]]:
					var c: Vector3 = o + d * q[0]
					R.append([c + u * q[1], c + v * q[1], c - u * q[1], c - v * q[1]])
				s.loft(IRON, R, false)
			var tp: Array = [[0.4, 0.036, 0.036]]
			for i in 3:
				tp.append_array([[0.401 + i * 0.016, 0.0385 + i * 0.0008, 0.0385 + i * 0.0008], [0.415 + i * 0.016, 0.0392 + i * 0.0008, 0.0392 + i * 0.0008]])
			s.rod(TAPE, tp, 20)
		"sledge":
			s.rod(WOOD, [[-0.09, 0.016, 0.016], [-0.086, 0.019, 0.019], [0.0, 0.018, 0.018], [0.5, 0.018, 0.018], [0.62, 0.0165, 0.0195], [0.735, 0.0165, 0.0195]], 16)
			s.bar(IRON, [[-0.102, 0.036, 0.036, 0.68], [-0.098, 0.043, 0.043, 0.68], [-0.066, 0.043, 0.043, 0.68], [-0.056, 0.0375, 0.0375, 0.68], [0.056, 0.0375, 0.0375, 0.68], [0.066, 0.043, 0.043, 0.68], [0.098, 0.043, 0.043, 0.68], [0.102, 0.036, 0.036, 0.68]], 8, PI / 8.0)
		"fire_axe":
			s.rod(WOOD, [[-0.115, 0.017, 0.023, -0.008], [-0.108, 0.0195, 0.028, -0.008], [-0.092, 0.018, 0.022, -0.003], [-0.07, 0.018, 0.018], [0.0, 0.018, 0.018], [0.5, 0.018, 0.018], [0.6, 0.0155, 0.021], [0.742, 0.0145, 0.022]], 18)
			# the head: a poll at the back, thin to a long curved edge in front
			var hd: Array = []
			for q in [[-0.082, 0.0175, 0.029, 0.683], [-0.078, 0.021, 0.033, 0.683], [-0.03, 0.0225, 0.031, 0.683], [0.026, 0.0215, 0.031, 0.683], [0.05, 0.0125, 0.034, 0.68], [0.09, 0.0072, 0.046, 0.674], [0.118, 0.0042, 0.058, 0.668]]:
				hd.append([Vector3(q[1], q[3] + q[2], q[0]), Vector3(-q[1], q[3] + q[2], q[0]), Vector3(-q[1], q[3] - q[2], q[0]), Vector3(q[1], q[3] - q[2], q[0])])
			s.loft(PAINT, hd, false)
			s.loft(STEEL, [[Vector3(0.0042, 0.726, 0.118), Vector3(-0.0042, 0.726, 0.118), Vector3(-0.0042, 0.61, 0.118), Vector3(0.0042, 0.61, 0.118)], [Vector3(0.0003, 0.733, 0.137), Vector3(-0.0003, 0.733, 0.137), Vector3(-0.0003, 0.601, 0.137), Vector3(0.0003, 0.601, 0.137)]], false)
		"pickaxe":
			s.rod(WOOD, [[-0.1, 0.016, 0.016], [-0.096, 0.0195, 0.0195], [-0.08, 0.018, 0.018], [0.5, 0.018, 0.018], [0.62, 0.0165, 0.0225], [0.715, 0.018, 0.026], [0.728, 0.017, 0.025]], 18)
			s.bar(IRON, [[-0.036, 0.021, 0.02, 0.69], [-0.03, 0.0255, 0.026, 0.69], [0.03, 0.0255, 0.026, 0.69], [0.036, 0.021, 0.02, 0.69]], 8, PI / 8.0)
			# one arm to a point, the other to a chisel, both bowed down
			var pt: Array = []
			var ch: Array = []
			for i in 9:
				var f := i / 8.0
				pt.append([0.03 + f * 0.225, lerpf(0.0155, 0.0008, pow(f, 1.3)), lerpf(0.0185, 0.0008, pow(f, 1.3)), 0.69 - f * f * 0.062])
				ch.push_front([-0.03 - f * 0.185, lerpf(0.0155, 0.0225, f), lerpf(0.0185, 0.0014, f), 0.69 - f * f * 0.046])
			s.bar(IRON, pt, 8, PI / 8.0)
			s.bar(IRON, ch, 8, PI / 8.0)
		"shovel":
			s.rod(PALE, [[-0.1, 0.016, 0.016], [-0.096, 0.0195, 0.0195], [-0.08, 0.018, 0.018], [0.44, 0.018, 0.018]], 18)
			s.rod(IRON, [[0.4, 0.0195, 0.0195], [0.402, 0.0208, 0.0208], [0.5, 0.0205, 0.0195], [0.54, 0.021, 0.011], [0.575, 0.013, 0.005]], 14)
			for y in [0.42, 0.465]:
				s.bar(STEEL, [[0.019, 0.004, 0.004, y], [0.0225, 0.0036, 0.0036, y], [0.0235, 0.002, 0.002, y]], 10)
			# the blade: dished, a rolled step at its shoulders, round to a point
			var fr: Array = []
			for q in [[0.545, 0.062], [0.55, 0.088], [0.6, 0.094], [0.68, 0.095], [0.735, 0.085], [0.775, 0.063], [0.803, 0.034], [0.815, 0.008]]:
				var ring: Array = []
				for t in 9:
					var u: float = 1.0 - t / 4.0
					ring.append(Vector3(q[1] * u, q[0], 0.024 * u * u - 0.004))
				for t in 9:
					var u: float = -1.0 + t / 4.0
					ring.append(Vector3(q[1] * u, q[0], 0.024 * u * u - 0.0075))
				fr.append(ring)
			s.loft(IRON, fr, false)
			for x in [-1.0, 1.0]:
				s.box(IRON, Vector3(0.056 * x, 0.547, 0.004), Vector3(0.03, 0.0035, 0.011))
		"piston_fist":
			# a gauntlet of plate over the fist, two rams along its back and the block they drive ahead of the knuckles
			s.bar(IRON, [[-0.082, 0.049, 0.043, 0.02], [-0.079, 0.053, 0.047, 0.02], [0.034, 0.056, 0.049, 0.02], [0.038, 0.051, 0.044, 0.02]], 8, PI / 8.0)
			for z in [-0.068, -0.02, 0.024]:
				s.bar(DARK, [[z - 0.006, 0.0555, 0.05, 0.02], [z - 0.0045, 0.0575, 0.052, 0.02], [z + 0.0045, 0.0575, 0.052, 0.02], [z + 0.006, 0.0555, 0.05, 0.02]], 8, PI / 8.0)
			for x in [-0.024, 0.024]:
				var tb := func(m: Array, rows: Array) -> void:
					var R: Array = []
					for q in rows:
						var ring: Array = []
						for i in 14:
							var a := -TAU * i / 14
							ring.append(Vector3(x + cos(a) * q[1], 0.079 + sin(a) * q[1], q[0]))
						R.append(ring)
					s.loft(m, R)
				tb.call(IRON, [[-0.092, 0.012], [-0.089, 0.0165], [-0.078, 0.0165], [-0.076, 0.0145], [0.018, 0.0145], [0.02, 0.0165], [0.03, 0.0165], [0.033, 0.012]])
				tb.call(SILVER, [[0.033, 0.0075], [0.058, 0.0075]])
				tb.call(BRASS, [[-0.099, 0.0045], [-0.097, 0.0065], [-0.092, 0.0065]])
			s.bar(STEEL, [[0.055, 0.052, 0.045, 0.037], [0.059, 0.057, 0.05, 0.037], [0.08, 0.057, 0.05, 0.037], [0.084, 0.052, 0.045, 0.037]], 8, PI / 8.0)
			for x in [-0.03, 0.0, 0.03]:
				for yy in [0.018, 0.05]:
					s.bar(IRON, [[0.084, 0.0085, 0.0085, yy], [0.09, 0.0072, 0.0072, yy], [0.093, 0.0035, 0.0035, yy]], 10)
	var am := ArrayMesh.new()
	for key in s.S:
		var st: SurfaceTool = s.S[key][0]
		st.generate_normals()
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mat(s.S[key][1]))
	var out := GunBevel.now(am)
	_kept[k] = out
	return out

# ---------------------------------------------------------------- the fist
# every finger closed by so much: where its joints come to, in the hand bone's own space
static func _joints(sk: Skeleton3D, side: String, am: float) -> Array:
	var out: Array = []
	var hb := sk.find_bone("hand_" + side)
	for f in ["index", "middle", "ring", "pinky"]:
		var t := Transform3D()
		var P: Array = []
		var b1 := sk.find_bone("%s_01_%s" % [f, side])
		# (whatever lies between the knuckle and the hand)
		var chain: Array = []
		var p := sk.get_bone_parent(b1)
		while p >= 0 and p != hb:
			chain.push_front(p)
			p = sk.get_bone_parent(p)
		for c in chain:
			t = t * sk.get_bone_rest(c)
		for j in 3:
			var b := sk.find_bone("%s_0%d_%s" % [f, j + 1, side])
			var r := sk.get_bone_rest(b)
			t = t * Transform3D(Basis(r.basis.get_rotation_quaternion() * Quaternion(FingerCurl.AXIS, am * (0.8 if j == 0 else 1.0))), r.origin)
			P.append(t.origin)
		# (the fingertip: as far on again as the last joint but a little less)
		var l: float = (P[2] - P[1]).length() * 0.85
		P.append(t * (Vector3(0, 1, 0) * l))
		out.append(P)
	return out

# (measured, --b68test --mdbg: of leans, shifts and a looser fist, what leaves the least of the hand inside a handle)
const LEAN := -0.04
const AWAY := 0.0015
const EASE := 0.002
const FLESH := 0.0085      # half a finger's thickness
const PALM := 0.0135       # and from the knuckle's joint to the skin of the palm

static func _off(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1e-9), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)

# the hollow of the hand closed that far: the widest round thing that lies between the palm and the curled fingers.
# [its middle, which way it runs (little finger to first), half its width, the way the knuckles look]
static func hollow(sk: Skeleton3D, side: String, am: float) -> Array:
	var J := _joints(sk, side, am)
	var cs: Array = []
	for P in J:
		cs.append((P[0] + P[1] + P[2] + P[3]) * 0.25)
	var ax: Vector3 = ((cs[0] - cs[3]) + (cs[1] - cs[2]) * 0.5).normalized()
	var mid: Vector3 = (cs[0] + cs[1] + cs[2] + cs[3]) * 0.25
	# looked at down its length: up is toward the fingers, across is out of the palm
	var up := (Vector3.UP - ax * ax.y).normalized()
	var acr := ax.cross(up).normalized()
	var F: Array = []
	for j in 4:
		var q := Vector2.ZERO
		for P in J:
			var d: Vector3 = (P[j] as Vector3) - mid
			q += Vector2(d.dot(acr), d.dot(up)) * 0.25
		F.append(q)
	var wrist: Vector2 = F[0] - Vector2(0, 0.06)
	var V: Array = [wrist, F[0], F[1], F[2], F[3]]
	var turn := signf((V[2] - V[1]).cross(V[3] - V[2]))      # (which side the fingers close to)
	var best := -1.0
	var at := Vector2.ZERO
	for i in range(-24, 25):
		for k in range(-24, 25):
			var p := Vector2(i, k) * 0.001
			# (not out through the open side, below the fingertips)
			if p.y < (F[3] as Vector2).y - 0.002:
				continue
			# (nor on the back of the hand)
			var in_ := true
			for j in 4:
				if signf((V[j + 1] - V[j]).cross(p - V[j])) != turn:
					in_ = false
			if not in_:
				continue
			var w := minf(_off(p, F[0], wrist) - PALM, minf(_off(p, F[0], F[1]), minf(_off(p, F[1], F[2]), _off(p, F[2], F[3]))) - FLESH)
			if w > best:
				best = w
				at = p
	var c := mid + acr * at.x + up * at.y
	var out_ := Vector3.ZERO
	for P in J:
		out_ += ((P[1] as Vector3) + (P[2] as Vector3)) * 0.5 - c
	out_ = (out_ - ax * out_.dot(ax)).normalized()
	return [c, ax, best, out_]

# how far to close the hand round a handle this thick, and the handle's place in it (the hand bone's space)
static func hold(sk: Skeleton3D, side: String, thick: float) -> Array:
	var am := 0.95
	while am < 1.7 and float(hollow(sk, side, am)[2]) > thick + EASE:
		am += 0.03
	var h := hollow(sk, side, am)
	var y: Vector3 = h[1]
	var z: Vector3 = h[3]
	# (the pad under the little finger stands proud of the palm: the handle leans off it by a few degrees)
	var lean := Basis(z, LEAN * (1.0 if y.cross(z).x > 0.0 else -1.0))
	return [am, Transform3D(lean * Basis(y.cross(z).normalized(), y, z), (h[0] as Vector3) + Vector3(-AWAY, 0, 0))]
