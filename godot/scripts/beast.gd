# Build 34: the wasteland's animals as animals. The ox, the boars and the hounds came over from the WebView build as
# stacks of boxes (a box body, box legs, a box head); here they're grown from rounded flesh instead: a barrel of a
# body that swells at the shoulders, a neck running into a head with a muzzle, ears, horns or tusks, legs that taper
# to hooves or paws, a tail, and a hide shader that mottles, darkens along the back and pales underneath, with mange.
# The limbs are the same named pivots the old models had (armL/armR, legL/legR, head), so Rig walks them as before.
class_name Beast
extends RefCounted

const KINDS := ["ox", "boar", "tusker", "hound"]

static func has(kind: String) -> bool:
	return kind in KINDS

static var _mat: ShaderMaterial
static func material() -> ShaderMaterial:
	if _mat:
		return _mat
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode specular_disabled;
varying vec3 lp;
varying vec3 ln;
float h3(vec3 p){ p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p){ vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	// COLOR.rgb the hide, COLOR.a how much it's hide at all (horn, hoof and teeth are 0: kept as painted)
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float fine = 1.0 - smoothstep(0.004, 0.015, px);
	float big = n3(lp * 2.3);
	float hair = mix(0.5, n3(lp * vec3(60.0, 18.0, 60.0)), fine);
	vec3 c = COLOR.rgb;
	float hide = COLOR.a;
	// darker along the spine, paler under the belly, patches of a second shade
	float up = clamp(ln.y, -1.0, 1.0);
	c *= mix(1.0, mix(1.08, 0.88, up * 0.5 + 0.5), hide);
	c = mix(c, c * vec3(0.72, 0.66, 0.6), smoothstep(0.55, 0.75, big) * hide * 0.8);
	// mange: raw pink-grey skin showing through in blotches
	float mange = smoothstep(0.82, 0.92, n3(lp * 5.3 + 7.0)) * hide;
	c = mix(c, vec3(0.32, 0.22, 0.2), mange * 0.6);
	c *= 0.86 + hair * 0.26 * hide + (1.0 - hide) * 0.14;
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.92, hide);
	BACKLIGHT = vec3(0.05, 0.03, 0.02) * hide;
}"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	return _mat

# ---------------------------------------------------------------- shapes
# an ellipsoid, a little lumpy, rotated by b
static func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, b := Basis(), seg := 14, ring := 10, lump := 0.04, seed := 0) -> void:
	var rows: Array = []
	for i in ring + 1:
		var v := float(i) / ring
		var th := v * PI
		var row: Array = []
		for j in seg + 1:
			var ph := float(j) / seg * TAU
			var n := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var k := 1.0 + lump * sin(ph * 3.0 + seed) * sin(th * 2.0 + seed * 0.7)
			var p := c + b * Vector3(n.x * r.x, n.y * r.y, n.z * r.z) * k
			var nn := (b * Vector3(n.x / r.x, n.y / r.y, n.z / r.z)).normalized()
			row.append([p, nn])
		rows.append(row)
	var lc := col.srgb_to_linear()
	lc.a = col.a
	col = lc
	for i in ring:
		for j in seg:
			var a: Array = rows[i][j]
			var bb: Array = rows[i][j + 1]
			var cc: Array = rows[i + 1][j + 1]
			var d: Array = rows[i + 1][j]
			for e in [a, cc, bb, a, d, cc]:
				st.set_color(col)
				st.set_normal(e[1])
				st.add_vertex(e[0])

# a tapered tube from a to b (radius ra at a, rb at b), its ends rounded
static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg := 10) -> void:
	var ax := b - a
	var L := ax.length()
	if L < 0.001:
		return
	var z := ax / L
	var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	var steps := 4
	var rings: Array = []
	var lc := col.srgb_to_linear()
	lc.a = col.a
	for i in steps + 1:
		var t := float(i) / steps
		var r := lerpf(ra, rb, t)
		var ring: Array = []
		for j in seg + 1:
			var ph := float(j) / seg * TAU
			var n := x * cos(ph) + y * sin(ph)
			ring.append([a + ax * t + n * r, (n + z * (ra - rb) / L).normalized()])
		rings.append(ring)
	for i in steps:
		for j in seg:
			var p0: Array = rings[i][j]
			var p1: Array = rings[i][j + 1]
			var p2: Array = rings[i + 1][j + 1]
			var p3: Array = rings[i + 1][j]
			for e in [p0, p1, p2, p0, p2, p3]:
				st.set_color(lc)
				st.set_normal(e[1])
				st.add_vertex(e[0])
	_blob(st, a, Vector3.ONE * ra, col, Basis(), 8, 6, 0.0)
	_blob(st, b, Vector3.ONE * rb, col, Basis(), 8, 6, 0.0)

# a horn or a tusk: a curved taper from root along dir, bending by bend (radians) toward 'curl'
static func _horn(st: SurfaceTool, root: Vector3, dir: Vector3, curl: Vector3, L: float, r: float, col: Color) -> void:
	var n := 5
	var p := root
	var d := dir.normalized()
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var q := p + d * (L / n)
		_tube(st, p, q, r * (1.0 - t0 * 0.85), r * (1.0 - t1 * 0.85), col, 7)
		p = q
		d = (d + curl.normalized() * 0.45).normalized()

static func _mesh_of(st: SurfaceTool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material()
	return mi

static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

# ---------------------------------------------------------------- the animals
static func make(kind: String, seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var root := Node3D.new()
	root.name = "Beast_" + kind
	var P: Dictionary
	match kind:
		"ox":
			P = {"hip": 1.12, "len": 0.95, "half": 0.22, "body": Vector3(0.4, 0.45, 0.95), "neck": 0.34, "head": Vector3(0.2, 0.24, 0.38),
				"hide": [Color(0.48, 0.36, 0.24), Color(0.58, 0.47, 0.34), Color(0.36, 0.27, 0.2)][rng.randi() % 3], "leg": 0.11, "hoof": true}
		"boar":
			P = {"hip": 0.42, "len": 0.36, "half": 0.15, "body": Vector3(0.3, 0.3, 0.6), "neck": 0.12, "head": Vector3(0.15, 0.17, 0.26),
				"hide": [Color(0.3, 0.24, 0.2), Color(0.38, 0.3, 0.24)][rng.randi() % 2], "leg": 0.055, "hoof": true}
		"tusker":
			P = {"hip": 0.48, "len": 0.4, "half": 0.17, "body": Vector3(0.36, 0.36, 0.7), "neck": 0.14, "head": Vector3(0.18, 0.2, 0.3),
				"hide": Color(0.42, 0.24, 0.18), "leg": 0.065, "hoof": true}
		_:
			P = {"hip": 0.7, "len": 0.44, "half": 0.16, "body": Vector3(0.22, 0.25, 0.62), "neck": 0.2, "head": Vector3(0.12, 0.13, 0.2),
				"hide": [Color(0.34, 0.3, 0.26), Color(0.24, 0.22, 0.2), Color(0.46, 0.38, 0.28)][rng.randi() % 3], "leg": 0.045, "hoof": false}
	var hide: Color = P.hide
	hide.a = 1.0
	var horn := Color(0.86, 0.8, 0.68, 0.0)
	var dark := Color(0.12, 0.1, 0.09, 0.0)
	# (painted shades, a little greyed by the dust)
	hide = Color(hide.r, hide.g, hide.b).lerp(Color(0.45, 0.42, 0.38), 0.25)
	hide.a = 1.0
	var hip: float = P.hip
	var B: Vector3 = P.body
	var st := _new_st()
	# the body: chest swelling forward and up (a hump on the ox), the haunches behind, the belly hanging
	var by := hip + B.y * 0.35
	_blob(st, Vector3(0, by, 0), B, hide, Basis(), 18, 12, 0.05, seed)
	_blob(st, Vector3(0, by + B.y * 0.1, B.z * 0.42), Vector3(B.x * 1.04, B.y * 1.0, B.z * 0.5), hide, Basis(), 16, 10, 0.04, seed + 1)
	_blob(st, Vector3(0, by - B.y * 0.02, -B.z * 0.5), Vector3(B.x * 0.97, B.y * 0.94, B.z * 0.48), hide, Basis(), 16, 10, 0.04, seed + 2)
	if kind == "ox":
		_blob(st, Vector3(0, by + B.y * 0.62, B.z * 0.42), Vector3(B.x * 0.55, B.y * 0.42, B.z * 0.3), hide, Basis(), 12, 8, 0.08, seed + 3)
		# the dewlap
		_blob(st, Vector3(0, by - B.y * 0.45, B.z * 0.78), Vector3(B.x * 0.3, B.y * 0.45, B.z * 0.2), hide, Basis(), 10, 8, 0.05, seed + 4)
	if kind == "hound":
		# a starved dog: the ribs standing out down its sides
		for i in 5:
			var z := B.z * (0.35 - i * 0.14)
			for sx in [-1.0, 1.0]:
				_tube(st, Vector3(sx * B.x * 0.86, by + B.y * 0.4, z), Vector3(sx * B.x * 0.98, by - B.y * 0.35, z + 0.02), 0.022, 0.018, hide * Color(0.85, 0.82, 0.8, 1.0), 6)
	if kind in ["boar", "tusker"]:
		# the bristle ridge down the back
		for i in 9:
			var z := B.z * (0.7 - i * 0.16)
			_horn(st, Vector3(0, by + B.y * 0.85, z), Vector3(0, 1, -0.3), Vector3(0, 0, -1), B.y * 0.35, 0.03, Color(hide.r * 0.5, hide.g * 0.45, hide.b * 0.4, 0.6))
	# the tail
	var tail_a := Vector3(0, by + B.y * 0.4, -B.z * 0.95)
	var tail_len: float = {"ox": 0.75, "boar": 0.18, "tusker": 0.2}.get(kind, 0.45)
	var tail_b := tail_a + Vector3(0, -tail_len * (0.9 if kind == "ox" else 0.4), -tail_len * (0.25 if kind == "ox" else 0.8))
	_tube(st, tail_a, tail_b, 0.035 * (2.0 if kind == "ox" else 1.0), 0.015, hide, 6)
	if kind == "ox":
		_blob(st, tail_b, Vector3(0.05, 0.1, 0.05), dark, Basis(), 8, 6, 0.1)
	var body := _mesh_of(st)
	body.name = "Body"
	root.add_child(body)
	# the neck and head on their pivot
	var head := Node3D.new()
	head.name = "head"
	var H: Vector3 = P.head
	var neck_base := Vector3(0, by + B.y * 0.35, B.z * 0.85)
	var hp := neck_base + Vector3(0, float(P.neck) * (0.3 if kind == "ox" else 0.55), float(P.neck) + H.z * 0.4)
	if kind in ["boar", "tusker"]:
		hp = neck_base + Vector3(0, -0.02, float(P.neck) + H.z * 0.3)
	head.position = hp
	root.add_child(head)
	var hs := _new_st()
	var nb := neck_base - hp
	_tube(hs, nb, Vector3(0, 0, -H.z * 0.2), B.x * 0.62, H.x * 0.95, hide, 12)
	_blob(hs, Vector3.ZERO, H, hide, Basis(), 14, 10, 0.04, seed + 9)
	# the muzzle running forward and a little down, a dark wet nose at its end
	var mz := Vector3(0, -H.y * 0.25, H.z * 0.85)
	var mr := Vector3(H.x * 0.62, H.y * 0.55, H.z * (0.7 if kind == "hound" else 0.45))
	_blob(hs, mz, mr, hide, Basis(), 12, 8, 0.03, seed + 10)
	_blob(hs, mz + Vector3(0, mr.y * 0.15, mr.z * 0.85), Vector3(mr.x * 0.8, mr.y * 0.65, 0.04 + mr.z * 0.12), dark, Basis(), 10, 6, 0.0)
	# eyes
	for sx in [-1.0, 1.0]:
		_blob(hs, Vector3(sx * H.x * 0.78, H.y * 0.25, H.z * 0.45), Vector3.ONE * H.y * 0.12, Color(0.05, 0.04, 0.03, 0.0), Basis(), 8, 6, 0.0)
	match kind:
		"ox":
			for sx in [-1.0, 1.0]:
				_horn(hs, Vector3(sx * H.x * 0.75, H.y * 0.6, -H.z * 0.15), Vector3(sx, 0.1, 0.1), Vector3(-sx * 0.15, 1.0, 0.7), 0.75, 0.075, horn)
				# ears below the horns
				_blob(hs, Vector3(sx * H.x * 1.15, H.y * 0.35, -H.z * 0.25), Vector3(0.12, 0.04, 0.07), hide, Basis(Vector3.FORWARD, sx * 0.4), 8, 6, 0.0)
		"boar", "tusker":
			for sx in [-1.0, 1.0]:
				_horn(hs, mz + Vector3(sx * mr.x * 0.8, -mr.y * 0.3, mr.z * 0.5), Vector3(sx * 0.4, 0.6, 0.4), Vector3(-sx * 0.3, 1.0, -0.4), 0.16 if kind == "boar" else 0.26, 0.025 if kind == "boar" else 0.036, horn)
				_blob(hs, Vector3(sx * H.x * 0.7, H.y * 0.85, -H.z * 0.25), Vector3(0.05, 0.08, 0.035), hide, Basis(Vector3.FORWARD, sx * 0.3), 8, 6, 0.0)
		_:
			for sx in [-1.0, 1.0]:
				# tall ragged ears, one torn
				_horn(hs, Vector3(sx * H.x * 0.6, H.y * 0.7, -H.z * 0.25), Vector3(sx * 0.3, 1.0, -0.15), Vector3(0, 0, -1), 0.12 if sx > 0.0 or rng.randf() < 0.5 else 0.07, 0.045, hide)
			# bared teeth along the jaw
			for i in 4:
				for sx in [-1.0, 1.0]:
					var tp := mz + Vector3(sx * mr.x * 0.7, -mr.y * 0.55, mr.z * (0.6 - i * 0.25))
					_horn(hs, tp, Vector3(0, -1, 0.1), Vector3(0, 0, 1), 0.035, 0.008, horn)
	var hm := _mesh_of(hs)
	hm.name = "HeadMesh"
	head.add_child(hm)
	# the legs: a pivot at each hip and shoulder; the leg hangs from it to the ground, bending back at the knee
	# (the old models' names: armL/armR behind, legL/legR in front, on opposite sides)
	var L: float = P.len
	var half: float = float(P.half) * 0.85
	var lr: float = P.leg
	for e in [["armL", Vector3(half, hip, -L)], ["armR", Vector3(-half, hip, -L)], ["legL", Vector3(-half, hip, L)], ["legR", Vector3(half, hip, L)]]:
		var pv := Node3D.new()
		pv.name = e[0]
		pv.position = e[1]
		root.add_child(pv)
		var ls := _new_st()
		var front: bool = (e[1] as Vector3).z > 0.0
		var knee := Vector3(0, -hip * 0.5, (-0.06 if front else 0.08) * hip)
		var foot := Vector3(0, -hip + lr * 0.6, (0.02 if front else -0.03) * hip)
		# the thigh or shoulder: thick at the top, blending into the body
		_tube(ls, Vector3(0, lr * 2.2, signf(-(e[1] as Vector3).x) * 0.0), knee, lr * 1.35, lr * 0.9, hide, 10)
		_tube(ls, knee, foot, lr * 1.0, lr * 0.7, hide, 9)
		if P.hoof:
			_tube(ls, foot, foot + Vector3(0, -lr * 0.55, lr * 0.25), lr * 0.85, lr * 0.95, dark, 8)
		else:
			_blob(ls, foot + Vector3(0, -lr * 0.35, lr * 0.6), Vector3(lr * 1.2, lr * 0.55, lr * 1.6), hide, Basis(), 8, 6, 0.05)
		var lm := _mesh_of(ls)
		lm.name = "LegMesh"
		pv.add_child(lm)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return root
