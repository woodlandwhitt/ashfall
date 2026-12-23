# (build 104: "make models of items better and more HD and wasteland like") What item_models.gd builds its things out of.
# Everything lying about used to be four or five plain cylinders and boxes, each a mesh and a draw of its own, in a flat
# colour. A kit turns shapes on a lathe (rims, beads, shoulders, crimped caps), bevels every box, bends sheet, runs tube
# along a line, cuts gears, loads cartridges, prints labels (tex/labels.webp) and knocks dents in; then the whole thing
# is one mesh: one draw for all that's solid, and one more if there's glass. Rust, rubbed edges, scratches and dust are
# the one material's, driven by what each corner carries (COLOR: the paint and how rusty; CUSTOM0: metal, roughness,
# wear, glow).
class_name ItemKit

const LABELS := ["meat", "stew", "beans", "hunter", "coffee", "sunpop", "kfizz", "classic", "water", "dirty", "rotgut", "glowshine", "prickly",
	"sour", "r9", "r10", "r44", "r308", "r12", "flush", "tabs", "numb", "stim", "cell", "dust", "fuel", "haven", "rounds", "dynamite", "pcb", "tape", "page"]

const CODE := """shader_type spatial;
RENDER
uniform sampler2D t_label : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_grunge : filter_linear_mipmap, repeat_enable;
varying vec4 k;
void vertex(){ k = CUSTOM0; }
vec3 lin(vec3 c){ return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
void fragment(){
	vec3 g = texture(t_grunge, UV2).rgb;
	vec3 b = texture(t_grunge, UV2 * 0.27 + 0.31).rgb;
	vec3 c = lin(COLOR.rgb);
	float metal = k.x;
	float rough = k.y;
	float lab = 0.0;
	if (UV.x >= 0.0) {
		vec4 l = texture(t_label, UV);
		c = mix(c, l.rgb, l.a);
		lab = l.a;
		metal *= 1.0 - lab;
		rough = mix(rough, 0.85, lab);
	}
	// paint rubbed through to bright metal along the scratches, then rust where it's sat longest
	float sc = smoothstep(0.35, 0.95, g.g) * k.z * (1.0 - lab * 0.6);
	c = mix(c, c * 1.7 + 0.035, sc);
	rough = mix(rough, rough * 0.75, sc);
	float rs = smoothstep(0.98 - COLOR.a * 0.66, 1.08 - COLOR.a * 0.52, b.r * 0.66 + g.r * 0.4) * step(0.01, COLOR.a);
	rs *= 1.0 - lab * 0.55;
	c = mix(c, mix(vec3(0.07, 0.022, 0.008), vec3(0.26, 0.085, 0.022), g.b), rs * 0.92);
	metal *= 1.0 - rs;
	rough = mix(rough, 0.95, rs);
	// grime in the hollows, and the valley's dust settled on whatever faces up
	c *= mix(0.42, 1.02, smoothstep(0.12, 0.66, b.r * 0.62 + g.b * 0.38));
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	c = mix(c, vec3(0.19, 0.125, 0.066), (up * up * 0.75 + 0.25) * (0.1 + 0.42 * smoothstep(0.35, 0.75, b.r)));
	// pits and scratches in the surface itself
	float h = g.b * 0.35 + rs * 0.5 - sc * 0.35;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - gr * 0.0011);
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (g.r - 0.5) * 0.18, 0.05, 1.0);
	EMISSION = lin(COLOR.rgb) * k.w * 1.3 * (1.0 - rs);
	GLASS
}"""

static var _solid: ShaderMaterial
static var _glass: ShaderMaterial

static func material(glass := false) -> ShaderMaterial:
	if _solid == null:
		for gl in 2:
			var sh := Shader.new()
			sh.code = CODE.replace("RENDER", "render_mode blend_mix, depth_draw_opaque, cull_back;" if gl else "").replace("GLASS",
				"ALPHA = clamp(0.3 + 0.5 * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0) + 0.42 * smoothstep(0.42, 0.78, b.r), 0.0, 0.9);" if gl else "")
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("t_label", load("res://tex/labels.webp"))
			m.set_shader_parameter("t_grunge", load("res://tex/grunge.webp"))
			if gl:
				_glass = m
			else:
				_solid = m
	return _glass if glass else _solid

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var k := PackedByteArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var i := PackedInt32Array()

var solid := Buf.new()
var clear := Buf.new()
var at := Transform3D.IDENTITY      # everything's put through this (a syringe built upright, laid on its side)

# what a thing's made of: colour, metal, roughness, rust, wear (scratches), glow; "glass" for see-through
static func mt(col: Color, metal := 0.0, rough := 0.7, rust := 0.2, wear := 0.4, glow := 0.0, glass := false) -> Dictionary:
	return {"c": Color(col.r, col.g, col.b, clampf(rust, 0.0, 1.0)), "k": [int(clampf(metal, 0, 1) * 255), int(clampf(rough, 0, 1) * 255), int(clampf(wear, 0, 1) * 255), int(clampf(glow, 0, 1) * 255)], "glass": glass}

func _buf(m: Dictionary) -> Buf:
	return clear if m.glass else solid

func _vert(b: Buf, p: Vector3, nn: Vector3, m: Dictionary, uv: Vector2, uv2: Vector2) -> int:
	b.v.append(at * p)
	b.n.append((at.basis * nn).normalized())
	b.c.append(m.c)
	for q in m.k:
		b.k.append(q)
	b.u.append(uv)
	b.w.append(uv2 * 4.0)
	return b.v.size() - 1

func _tri(b: Buf, x: int, y: int, z: int) -> void:
	var f := (b.v[y] - b.v[x]).cross(b.v[z] - b.v[x])
	if f.length_squared() < 1e-16:
		return
	# (the engine's front is clockwise)
	if f.dot(b.n[x] + b.n[y] + b.n[z]) > 0.0:
		b.i.append_array([x, z, y])
	else:
		b.i.append_array([x, y, z])

func _quad(b: Buf, x: int, y: int, z: int, w: int) -> void:
	_tri(b, x, y, z)
	_tri(b, x, z, w)

static func cell(name: String, u: float, v: float) -> Vector2:
	var q := LABELS.find(name)
	return Vector2(((q % 4) + clampf(u, 0.004, 0.996)) / 4.0, ((q / 4) + clampf(v, 0.008, 0.992)) / 8.0)

# turned on a lathe round y: the outline from the bottom up, as (radius, height)
func lathe(pr: Array, m: Dictionary, xf := Transform3D.IDENTITY, seg := 24) -> void:
	var b := _buf(m)
	var ns: Array[Vector2] = []
	for j in pr.size() - 1:
		var d: Vector2 = pr[j + 1] - pr[j]
		ns.append(Vector2(d.y, -d.x).normalized() if d.length_squared() > 0.0 else Vector2(1, 0))
	var run := 0.0
	for j in pr.size() - 1:
		var p0: Vector2 = pr[j]
		var p1: Vector2 = pr[j + 1]
		var n0 := ns[j]
		var n1 := ns[j]
		if j > 0 and ns[j].dot(ns[j - 1]) > 0.72:
			n0 = (ns[j] + ns[j - 1]).normalized()
		if j < pr.size() - 2 and ns[j].dot(ns[j + 1]) > 0.72:
			n1 = (ns[j] + ns[j + 1]).normalized()
		var ln := p0.distance_to(p1)
		var first := b.v.size()
		var rr := maxf(p0.x, p1.x)
		for s in seg + 1:
			var a := s * TAU / seg
			var ca := cos(a)
			var sa := sin(a)
			_vert(b, xf * Vector3(ca * p0.x, p0.y, sa * p0.x), xf.basis * Vector3(ca * n0.x, n0.y, sa * n0.x), m, Vector2(-1, -1), Vector2(a * rr, run))
			_vert(b, xf * Vector3(ca * p1.x, p1.y, sa * p1.x), xf.basis * Vector3(ca * n1.x, n1.y, sa * n1.x), m, Vector2(-1, -1), Vector2(a * rr, run + ln))
		for s in seg:
			var o := first + s * 2
			_quad(b, o, o + 1, o + 3, o + 2)
		run += ln

# a plain cylinder or cone standing on y0, its edges eased
func cyl(r: float, h: float, m: Dictionary, xf := Transform3D.IDENTITY, top := -1.0, seg := 24) -> void:
	var t := r if top < 0.0 else top
	var e := minf(0.0025, 0.16 * minf(maxf(r, t), h))
	var pr: Array = [Vector2(0, 0)]
	if r > e:
		pr.append_array([Vector2(r - e, 0), Vector2(r, e)])
	if t > e:
		pr.append_array([Vector2(t, h - e), Vector2(t - e, h)])
	pr.append(Vector2(0, h))
	lathe(pr, m, xf, seg)

# a printed label round it: from y0 to y1, `arc` of the way round, its middle facing +z
func sleeve(r: float, y0: float, y1: float, label: String, m: Dictionary, xf := Transform3D.IDENTITY, arc := 0.96, r1 := -1.0) -> void:
	var rt := r if r1 < 0.0 else r1
	var b := solid
	var n := 26
	var first := b.v.size()
	for s in n + 1:
		var t := float(s) / n
		var a := PI * 0.5 - (t - 0.5) * TAU * arc
		var d := Vector3(cos(a), 0, sin(a))
		for e in 2:
			var rr := (r if e == 0 else rt) + 0.0005
			_vert(b, xf * (d * rr + Vector3.UP * (y0 if e == 0 else y1)), xf.basis * d, m, cell(label, t, 1.0 - e) if label != "" else Vector2(-1, -1), Vector2(t * TAU * arc * r, e * (y1 - y0)))
	for s in n:
		var o := first + s * 2
		_quad(b, o, o + 1, o + 3, o + 2)

# a flat label: its middle, and the half-widths across and up (its face is u x v)
func decal(c: Vector3, u: Vector3, v: Vector3, label: String, m: Dictionary, xf := Transform3D.IDENTITY) -> void:
	var nn := u.cross(v).normalized()
	var o := []
	for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		o.append(_vert(solid, xf * (c + u * e.x + v * e.y + nn * 0.0005), xf.basis * nn, m, cell(label, e.x * 0.5 + 0.5, 0.5 - e.y * 0.5), Vector2(e.x * u.length(), e.y * v.length())))
	_quad(solid, o[0], o[1], o[2], o[3])

# a box, middle at c, with bevelled edges that catch the light
func box(c: Vector3, s: Vector3, m: Dictionary, xf := Transform3D.IDENTITY, bev := -1.0) -> void:
	var b := _buf(m)
	var h := s * 0.5
	var e := bev if bev >= 0.0 else minf(0.004, 0.2 * minf(s.x, minf(s.y, s.z)))
	var id := {}
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				for ax in 3:
					var sg := Vector3(x, y, z)
					var p := sg * h - sg * e
					p[ax] = sg[ax] * h[ax]
					var nn := Vector3.ZERO
					nn[ax] = sg[ax]
					var w := p + c
					id[Vector4i(x, y, z, ax)] = _vert(b, xf * w, xf.basis * nn, m, Vector2(-1, -1), Vector2(w[(ax + 1) % 3], w[(ax + 2) % 3]))
	for ax in 3:
		var a1 := (ax + 1) % 3
		var a2 := (ax + 2) % 3
		for sg in [-1, 1]:
			var q := []
			for e2 in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var k := Vector4i(0, 0, 0, ax)
				k[ax] = sg
				k[a1] = e2[0]
				k[a2] = e2[1]
				q.append(id[k])
			_quad(b, q[0], q[1], q[2], q[3])
		# the four edges that run along this axis
		for s1 in [-1, 1]:
			for s2 in [-1, 1]:
				var lo := Vector4i(0, 0, 0, a1)
				lo[ax] = -1
				lo[a1] = s1
				lo[a2] = s2
				var hi := lo
				hi[ax] = 1
				var lo2 := lo
				lo2.w = a2
				var hi2 := hi
				hi2.w = a2
				_quad(b, id[lo], id[hi], id[hi2], id[lo2])
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				_tri(b, id[Vector4i(x, y, z, 0)], id[Vector4i(x, y, z, 1)], id[Vector4i(x, y, z, 2)])

# round stock along a line of points: wire, a handle, a strap, a stem
func tube(pts: Array, r: float, m: Dictionary, xf := Transform3D.IDENTITY, seg := 8, r1 := -1.0) -> void:
	var b := _buf(m)
	var n := pts.size()
	var first := b.v.size()
	var side := Vector3.ZERO
	var run := 0.0
	for i in n:
		var p: Vector3 = pts[i]
		var tg: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if side == Vector3.ZERO:
			side = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		side = (side - tg * side.dot(tg)).normalized()
		var up := tg.cross(side)
		if i > 0:
			run += p.distance_to(pts[i - 1])
		var rr := r if r1 < 0.0 else lerpf(r, r1, float(i) / (n - 1))
		for s in seg + 1:
			var a := s * TAU / seg
			var d := side * cos(a) + up * sin(a)
			_vert(b, xf * (p + d * rr), xf.basis * d, m, Vector2(-1, -1), Vector2(a * r, run))
	for i in n - 1:
		for s in seg:
			var o := first + i * (seg + 1) + s
			_quad(b, o, o + 1, o + seg + 2, o + seg + 1)
	for e in 2:
		var i := 0 if e == 0 else n - 1
		var o := first + i * (seg + 1)
		var tg2: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized() * -1.0 if e == 0 else ((pts[n - 1] as Vector3) - (pts[n - 2] as Vector3)).normalized()
		var c := _vert(b, xf * (pts[i] as Vector3), xf.basis * tg2, m, Vector2(-1, -1), Vector2.ZERO)
		for s in seg:
			_tri(b, c, o + s, o + s + 1)

func ring(big: float, r: float, m: Dictionary, xf := Transform3D.IDENTITY, seg := 24) -> void:
	var pr: Array = []
	for j in 9:
		var a := -PI * 0.5 + j * TAU / 8.0
		pr.append(Vector2(big + cos(a) * r, sin(a) * r))
	lathe(pr, m, xf, seg)

# sheet: w by d and th thick, bent (`bend`, radians end to end), buckled, its edge torn if `rag`
func sheet(w: float, d: float, th: float, m: Dictionary, xf := Transform3D.IDENTITY, bend := 0.0, buckle := 0.0, rag := 0.0, sd := 1) -> void:
	var b := _buf(m)
	var g := RandomNumberGenerator.new()
	g.seed = sd
	var nx := 6
	var nz := 4
	var P: Array = []
	var ph := g.randf() * TAU
	for i in nx + 1:
		for j in nz + 1:
			var x := (float(i) / nx - 0.5) * w
			var z := (float(j) / nz - 0.5) * d
			if rag > 0.0 and (i == 0 or j == 0 or i == nx or j == nz):
				x -= signf(x) * g.randf() * rag * w
				z -= signf(z) * g.randf() * rag * d
			var y := buckle * (sin(x / w * 5.0 + ph) * cos(z / d * 4.0 + ph * 1.7) + 0.5 * sin(z / d * 9.0 + ph))
			if absf(bend) > 0.001:
				var R := w / bend
				var a := x / R
				y += R * (1.0 - cos(a))
				x = R * sin(a)
			P.append(Vector3(x, y, z))
	var idx := func(i: int, j: int) -> int: return i * (nz + 1) + j
	var N: Array = []
	for i in nx + 1:
		for j in nz + 1:
			var dx: Vector3 = P[idx.call(mini(i + 1, nx), j)] - P[idx.call(maxi(i - 1, 0), j)]
			var dz: Vector3 = P[idx.call(i, mini(j + 1, nz))] - P[idx.call(i, maxi(j - 1, 0))]
			N.append(dz.cross(dx).normalized())
	for sg in [1.0, -1.0]:
		var f := b.v.size()
		for q in P.size():
			_vert(b, xf * (P[q] + N[q] * th * 0.5 * sg), xf.basis * (N[q] * sg), m, Vector2(-1, -1), Vector2(P[q].x, P[q].z + sg))
		for i in nx:
			for j in nz:
				_quad(b, f + idx.call(i, j), f + idx.call(i + 1, j), f + idx.call(i + 1, j + 1), f + idx.call(i, j + 1))
	var rim: Array = []
	for i in nx:
		rim.append(idx.call(i, 0))
	for j in nz:
		rim.append(idx.call(nx, j))
	for i in nx:
		rim.append(idx.call(nx - i, nz))
	for j in nz:
		rim.append(idx.call(0, nz - j))
	var mid := Vector3.ZERO
	for q in P:
		mid += q / P.size()
	for q in rim.size():
		var p0: int = rim[q]
		var p1: int = rim[(q + 1) % rim.size()]
		var out: Vector3 = ((P[p0] + P[p1]) * 0.5 - mid)
		out = (out - N[p0] * out.dot(N[p0])).normalized()
		var vv := []
		for e in [[p0, 1.0], [p1, 1.0], [p1, -1.0], [p0, -1.0]]:
			vv.append(_vert(b, xf * (P[e[0]] + N[e[0]] * th * 0.5 * e[1]), xf.basis * out, m, Vector2(-1, -1), Vector2(q * 0.01, e[1] * th)))
		_quad(b, vv[0], vv[1], vv[2], vv[3])

# a cut gear lying flat: teeth, a hub, a hole through it
func gear(r: float, teeth: int, th: float, m: Dictionary, xf := Transform3D.IDENTITY) -> void:
	var b := _buf(m)
	var ed: Array = []
	var r0 := r * 0.84
	for t in teeth:
		for e in [[0.0, r0], [0.18, r], [0.46, r], [0.64, r0]]:
			var a: float = (t + float(e[0])) * TAU / teeth
			ed.append(Vector3(cos(a) * float(e[1]), 0, sin(a) * float(e[1])))
	var hole := r * 0.24
	var n := ed.size()
	for sg in [1.0, -1.0]:
		var f := b.v.size()
		for q in n:
			var p: Vector3 = ed[q]
			_vert(b, xf * (p + Vector3.UP * th * 0.5 * sg), xf.basis * (Vector3.UP * sg), m, Vector2(-1, -1), Vector2(p.x, p.z))
			var h := p.normalized() * hole
			_vert(b, xf * (h + Vector3.UP * th * 0.5 * sg), xf.basis * (Vector3.UP * sg), m, Vector2(-1, -1), Vector2(h.x, h.z))
		for q in n:
			var o := f + q * 2
			var o2 := f + ((q + 1) % n) * 2
			_quad(b, o, o2, o2 + 1, o + 1)
	for q in n:
		for inner in 2:
			var p0: Vector3 = ed[q] if inner == 0 else (ed[q] as Vector3).normalized() * hole
			var p1: Vector3 = ed[(q + 1) % n] if inner == 0 else (ed[(q + 1) % n] as Vector3).normalized() * hole
			var nn := (p1 - p0).cross(Vector3.UP).normalized()
			if (nn.dot(p0) < 0.0) != (inner == 1):
				nn = -nn
			var v := []
			for e in [[p0, 1.0], [p1, 1.0], [p1, -1.0], [p0, -1.0]]:
				v.append(_vert(b, xf * ((e[0] as Vector3) + Vector3.UP * th * 0.5 * float(e[1])), xf.basis * nn, m, Vector2(-1, -1), Vector2(q * 0.004, float(e[1]) * th)))
			_quad(b, v[0], v[1], v[2], v[3])
	lathe([Vector2(hole, th * 0.5), Vector2(hole * 1.9, th * 0.5), Vector2(hole * 1.8, th * 0.95), Vector2(hole, th * 0.95)], m, xf, 16)

# knock a dent in what's been made since vertex `from`: everything within `rad` of p pushed by `push`
func dent(from: int, p: Vector3, rad: float, push: Vector3) -> void:
	var q := at * p
	var ps := at.basis * push
	for i in range(from, solid.v.size()):
		var d := solid.v[i].distance_to(q) / rad
		if d < 1.0:
			var w := (1.0 - d * d) * (1.0 - d * d)
			solid.v[i] += ps * w
			solid.n[i] = (solid.n[i] + ps.normalized() * w * d * 0.9).normalized()

func mark() -> int:
	return solid.v.size()

func mesh() -> ArrayMesh:
	var am := ArrayMesh.new()
	for g in 2:
		var b := clear if g else solid
		if b.i.is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.v
		a[Mesh.ARRAY_NORMAL] = b.n
		a[Mesh.ARRAY_COLOR] = b.c
		a[Mesh.ARRAY_TEX_UV] = b.u
		a[Mesh.ARRAY_TEX_UV2] = b.w
		a[Mesh.ARRAY_CUSTOM0] = b.k
		a[Mesh.ARRAY_INDEX] = b.i
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		am.surface_set_material(am.get_surface_count() - 1, material(g == 1))
	return am

static func put_at(p: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot), p)
