# (build 42: "add areas somewhere in the forest that match my actual photos") Hollow Creek, in the woods just east
# of Greenreach: hardwoods, bare for the season, over a deep carpet of fallen oak leaves; a creek in a cut it has
# worn for itself, running in still brown pools between stony riffles, moss on the banks, a fallen limb across it,
# winterberry red in the brush; and up on the flat above it, somebody's fire ring: a circle of grey pavers half lost in
# dead grass, burnt-out logs in the ash, a patch of gravel, and white folding chairs pulled up round it, waiting.
class_name Woods
extends Node3D

const C := Vector2(1320.0, -92.0)
const CREEK := [Vector2(1314.0, -127.0), Vector2(1317.0, -118.0), Vector2(1322.0, -110.0), Vector2(1328.0, -102.0),
	Vector2(1333.0, -94.0), Vector2(1336.5, -85.0), Vector2(1339.0, -76.0), Vector2(1341.0, -67.0), Vector2(1343.0, -57.0)]
const CAMP := Vector2(1303.0, -84.0)
const AREA := Rect2(1282.0, -132.0, 72.0, 82.0)

# the creek's cut, worn into the heightmap before anything is built on it: deepest in the middle, deeper still in
# the pools, the banks steep for half a metre then easing out into the wood
static func carve(g) -> void:
	var hm: PackedFloat32Array = g.hm
	var r := 3.4
	for z in range(int(AREA.position.y), int(AREA.end.y) + 1):
		for x in range(int(AREA.position.x), int(AREA.end.x) + 1):
			var p := Vector2(x, z)
			var hit := _near(p)
			var d: float = hit[0]
			if d > r:
				continue
			var t: float = hit[1]
			var depth := 0.55 * (1.0 - smoothstep(0.6, r, d)) + 0.25 * (1.0 - smoothstep(0.0, 1.4, d))
			# the pools: three wide still places along it
			for pt in [0.18, 0.47, 0.74]:
				depth += 0.22 * (1.0 - smoothstep(0.0, 0.07, absf(t - pt))) * (1.0 - smoothstep(0.5, 2.2, d))
			var ix := x - int(g.x0)
			var iz := z - int(g.z0)
			if ix < 0 or iz < 0 or ix >= g.hw or iz >= g.hd:
				continue
			hm[iz * g.hw + ix] -= depth
	g.hm = hm

# no pines in the water or in the fire ring (the old forest's trees grow round them)
static func clear(x: float, z: float) -> bool:
	if not AREA.grow(4.0).has_point(Vector2(x, z)):
		return false
	# (the hardwoods are their own; the pines stand back round the edge)
	var rr := minf(AREA.size.x, AREA.size.y) * 0.5
	return Vector2(x, z).distance_to(AREA.get_center()) < rr * 0.85 or float(_near(Vector2(x, z))[0]) < 4.0

# under the leaves no grass grows (round the fire ring it does, dry and tall)
static func leafy(x: float, z: float) -> bool:
	if not AREA.has_point(Vector2(x, z)):
		return false
	var cen := AREA.get_center()
	var rr := minf(AREA.size.x, AREA.size.y) * 0.5
	return Vector2(x, z).distance_to(cen) < rr * 0.8 and Vector2(x, z).distance_to(CAMP) > 4.5

# the distance from a point to the creek's line, and how far along it (0..1) the nearest point is
static func _near(p: Vector2) -> Array:
	var best := INF
	var bt := 0.0
	var total := 0.0
	var lens: Array = []
	for i in CREEK.size() - 1:
		var l: float = (CREEK[i + 1] - CREEK[i]).length()
		lens.append(l)
		total += l
	var acc := 0.0
	for i in CREEK.size() - 1:
		var a: Vector2 = CREEK[i]
		var b: Vector2 = CREEK[i + 1]
		var ab := b - a
		var u := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := (a + ab * u).distance_to(p)
		if d < best:
			best = d
			bt = (acc + u * float(lens[i])) / total
		acc += float(lens[i])
	return [best, bt]

var kit
func build() -> void:
	name = "HollowCreek"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	add_child(_litter())
	_water()
	kit = Frontier.Kit.new()
	_trees(rng)
	_creek_bed(rng)
	_brush(rng)
	_camp(rng)
	var n := Node3D.new()
	n.name = "Woods"
	add_child(n)
	kit.commit(n)

func _h(x: float, z: float) -> float:
	return Game.height(x, z)

# ---------------------------------------------------------------- the leaf carpet
const LITTER := """
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
varying vec3 wp;
varying float edge;
varying float wet;
vec2 h2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }
// one layer of fallen leaves: a lobed oak-leaf shape in each cell, turned its own way, its own colour
vec4 leaves(vec2 p, float s) {
	p *= s;
	vec2 ip = floor(p);
	vec4 best = vec4(0.0);
	float bz = -1.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 c = ip + vec2(float(i), float(j));
		vec2 rnd = h2(c);
		vec2 o = c + 0.5 + (rnd - 0.5) * 0.8;
		float a = rnd.x * 6.2832;
		vec2 q = p - o;
		q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
		q.x *= 1.75;
		float ang = atan(q.y, q.x);
		float r = length(q);
		// an oak leaf: long, its edge in rounded lobes, narrowing to the stalk
		float lobe = 0.34 + 0.045 * sin(ang * 9.0 + rnd.y * 3.0) - 0.08 * smoothstep(0.2, 1.0, -q.x / 0.4);
		float inside = smoothstep(lobe + 0.02, lobe - 0.02, r);
		if (inside > 0.01 && rnd.y > bz) {
			bz = rnd.y;
			vec3 tan_c = mix(vec3(0.5, 0.36, 0.25), vec3(0.42, 0.28, 0.18), h2(c + 7.0).x);
			tan_c = mix(tan_c, vec3(0.36, 0.2, 0.12), step(0.78, h2(c + 3.0).y));
			tan_c = mix(tan_c, vec3(0.58, 0.46, 0.34), step(0.88, h2(c + 5.0).x));
			tan_c = mix(tan_c, vec3(0.28, 0.22, 0.16), step(0.93, h2(c + 9.0).y));
			// the midrib and a little shading toward the edge
			float rib = smoothstep(0.03, 0.0, abs(q.y)) * 0.25;
			tan_c *= 0.82 + 0.25 * (1.0 - r / max(lobe, 0.01)) - rib;
			best = vec4(tan_c, inside);
		}
	}
	return best;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	edge = COLOR.a;
	wet = COLOR.r;
}
void fragment() {
	vec3 soil = vec3(0.12, 0.085, 0.06);
	vec4 a = leaves(wp.xz, 5.2);
	vec4 b = leaves(wp.xz + vec2(13.7, 5.1), 6.9);
	vec4 c = leaves(wp.xz + vec2(3.3, 21.0), 4.1);
	vec3 col = soil;
	col = mix(col, c.rgb * 0.8, c.a);
	col = mix(col, b.rgb * 0.92, b.a);
	col = mix(col, a.rgb, a.a);
	// damp and dark near the water and in the hollows
	col *= 0.82 + 0.25 * smoothstep(0.0, 1.0, fract(sin(dot(floor(wp.xz * 0.2), vec2(12.9898, 78.233))) * 43758.5453));
	// by the water: dark and wet, then moss on the cut of the bank
	float n = fract(sin(dot(floor(wp.xz * 1.3), vec2(41.3, 17.9))) * 9631.7);
	float n2 = fract(sin(dot(floor(wp.xz * 0.45), vec2(7.7, 93.1))) * 3171.3);
	float moss = (1.0 - smoothstep(0.12, 0.4, wet + n * 0.12)) * step(0.05, wet) * step(0.35, n2) * (1.0 - a.a * 0.6);
	col = mix(col * mix(0.6, 1.0, smoothstep(0.0, 0.35, wet)), vec3(0.11, 0.15, 0.06) * (0.75 + 0.4 * n), moss * 0.7);
	ALBEDO = col;
	ROUGHNESS = mix(0.45, 0.85, smoothstep(0.0, 0.4, wet));
	ALPHA = edge;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""

func _litter() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := AREA.position.x
	var z0 := AREA.position.y
	var nx := int(AREA.size.x)
	var nz := int(AREA.size.y)
	var cen := AREA.get_center()
	var rr := minf(AREA.size.x, AREA.size.y) * 0.5
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.08
	var vid := {}
	var idx := 0
	for j in nz + 1:
		for i in nx + 1:
			var x := x0 + i
			var z := z0 + j
			var dn := Vector2(x, z).distance_to(cen) / rr + noise.get_noise_2d(x, z) * 0.25
			var a := 1.0 - smoothstep(0.75, 1.0, dn)
			# the leaves thin out at the water's edge (under water there's the bed)
			var wd: float = _near(Vector2(x, z))[0]
			st.set_color(Color(clampf((wd - 0.8) / 3.5, 0.0, 1.0), 1, 1, a))
			var y := _h(x, z) + 0.035
			var n := Vector3(_h(x - 1, z) - _h(x + 1, z), 2.0, _h(x, z - 1) - _h(x, z + 1)).normalized()
			st.set_normal(n)
			st.add_vertex(Vector3(x, y, z))
			vid[Vector2i(i, j)] = idx
			idx += 1
	for j in nz:
		for i in nx:
			var a: int = vid[Vector2i(i, j)]
			var b: int = vid[Vector2i(i + 1, j)]
			var c: int = vid[Vector2i(i, j + 1)]
			var d: int = vid[Vector2i(i + 1, j + 1)]
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	var mi := MeshInstance3D.new()
	mi.name = "Leaves"
	mi.mesh = st.commit()
	var sh := Shader.new()
	sh.code = LITTER
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 160.0
	return mi

# ---------------------------------------------------------------- the creek: still brown pools, stepping down
const WATER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
varying vec3 wp;
varying float edge;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; edge = COLOR.a; }
void fragment() {
	vec2 p = wp.xz * 1.3 + vec2(TIME * 0.05, TIME * 0.11);
	float e = 0.08;
	float a = n2(p);
	vec3 nm = normalize(vec3(a - n2(p + vec2(e, 0.0)), 1.6, a - n2(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(vec3(0.07, 0.055, 0.035), vec3(0.32, 0.34, 0.36), fres * 0.6);
	ROUGHNESS = 0.03;
	METALLIC = 0.0;
	SPECULAR = 0.65;
	ALPHA = clamp(0.62 + fres * 0.35, 0.0, 0.96) * edge;
}
"""

func _water() -> void:
	var sh := Shader.new()
	sh.code = WATER
	var m := ShaderMaterial.new()
	m.shader = sh
	# a sheet over each stretch, level within it, a step down to the next
	var n := 14
	for k in n:
		var t0 := float(k) / n
		var t1 := float(k + 1) / n
		var pts: Array = []
		var lo := INF
		for s in 9:
			var p := _at(lerpf(t0, t1, s / 8.0))
			pts.append(p)
			lo = minf(lo, _h(p.x, p.y))
		var wy := lo + 0.32
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts: Array = []
		for s in 9:
			var p: Vector2 = pts[s]
			var dir: Vector2 = (pts[mini(8, s + 1)] - pts[maxi(0, s - 1)]).normalized()
			var side := Vector2(-dir.y, dir.x)
			for w in [-2.4, -1.2, 0.0, 1.2, 2.4]:
				var q: Vector2 = p + side * w
				# the sheet stops where the bank rises above it
				var a := clampf((wy - _h(q.x, q.y)) / 0.12, 0.0, 1.0)
				verts.append([Vector3(q.x, wy, q.y), a])
		var vi := 0
		for v in verts:
			st.set_color(Color(1, 1, 1, float(v[1])))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
			vi += 1
		for s in 8:
			for w in 4:
				var a := s * 5 + w
				st.add_index(a)
				st.add_index(a + 5)
				st.add_index(a + 1)
				st.add_index(a + 1)
				st.add_index(a + 5)
				st.add_index(a + 6)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 140.0
		add_child(mi)
		if Game.main and "water_pools" in Game.main:
			var mid := _at((t0 + t1) * 0.5)
			Game.main.water_pools.append([mid.x, mid.y, 2.4, wy])

func _at(t: float) -> Vector2:
	var total := 0.0
	for i in CREEK.size() - 1:
		total += (CREEK[i + 1] - CREEK[i]).length()
	var want := t * total
	for i in CREEK.size() - 1:
		var l: float = (CREEK[i + 1] - CREEK[i]).length()
		if want <= l or i == CREEK.size() - 2:
			return CREEK[i].lerp(CREEK[i + 1], clampf(want / l, 0.0, 1.0))
		want -= l
	return CREEK[-1]

# ---------------------------------------------------------------- the bed and banks: stones in the water, moss on the
# cut, a fallen limb across
func _creek_bed(rng: RandomNumberGenerator) -> void:
	for i in 70:
		var t := rng.randf()
		var p := _at(t)
		var dir := (_at(minf(1.0, t + 0.01)) - _at(maxf(0.0, t - 0.01))).normalized()
		var side := Vector2(-dir.y, dir.x)
		var off := rng.randf_range(-1.6, 1.6)
		var q := p + side * off
		var s := rng.randf_range(0.08, 0.28) * (1.4 if i % 9 == 0 else 1.0)
		var y := _h(q.x, q.y)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
		kit.box("rock" if i % 3 else "concrete_dk", Vector3(q.x, y + s * 0.3, q.y), Vector3(s * 1.5, s, s * 1.2), 0, b)
	# (the moss is in the leaves' shader, on the cut of the bank)
	for i in 0:
		var t := rng.randf()
		var p := _at(t)
		var dir := (_at(minf(1.0, t + 0.01)) - _at(maxf(0.0, t - 0.01))).normalized()
		var side := Vector2(-dir.y, dir.x) * (1.0 if i % 2 == 0 else -1.0)
		var q := p + side * rng.randf_range(2.2, 3.0)
		kit.box("moss", Vector3(q.x, _h(q.x, q.y) + 0.04, q.y), Vector3(rng.randf_range(0.5, 1.2), 0.12, rng.randf_range(0.4, 0.9)), 0, Basis(Vector3.UP, rng.randf() * TAU))
	# a fallen limb lying across the water, and a rotting log along the bank
	for e in [[0.33, 0.0, 6.0, 0.16], [0.62, 1.2, 4.5, 0.22]]:
		var p := _at(float(e[0]))
		var dir := (_at(float(e[0]) + 0.01) - _at(float(e[0]) - 0.01)).normalized()
		var side := Vector2(-dir.y, dir.x)
		var a := p - side * float(e[2]) * 0.5 + dir * float(e[1])
		var b := p + side * float(e[2]) * 0.5 + dir * float(e[1])
		kit.pole("log", Vector3(a.x, _h(a.x, a.y) + float(e[3]), a.y), Vector3(b.x, _h(b.x, b.y) + float(e[3]), b.y), float(e[3]))

# ---------------------------------------------------------------- the hardwoods, bare
func _trees(rng: RandomNumberGenerator) -> void:
	var placed: Array = []
	var tries := 0
	while placed.size() < 48 and tries < 800:
		tries += 1
		var p := Vector2(rng.randf_range(AREA.position.x + 3, AREA.end.x - 3), rng.randf_range(AREA.position.y + 3, AREA.end.y - 3))
		if p.distance_to(AREA.get_center()) > AREA.size.x * 0.56:
			continue
		if float(_near(p)[0]) < 3.2 or p.distance_to(CAMP) < 7.0:
			continue
		if placed.any(func(q): return (q as Vector2).distance_to(p) < 4.2):
			continue
		placed.append(p)
		var y := _h(p.x, p.y) - 0.2
		var hgt := rng.randf_range(10.0, 15.0)
		var r := rng.randf_range(0.18, 0.4)
		var lean := Vector3(rng.randf_range(-0.06, 0.06), 1.0, rng.randf_range(-0.06, 0.06)).normalized()
		var base := Vector3(p.x, y, p.y)
		var top := base + lean * hgt
		kit.cyl("bark", base, r * 1.15, r * 0.45, hgt, 8, 2, _basis_to(lean))
		# the crown: limbs out and up from the upper trunk, each with its twigs
		var nb := rng.randi_range(5, 8)
		for k in nb:
			var at := base + lean * hgt * rng.randf_range(0.45, 0.9)
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), rng.randf_range(0.5, 1.1), sin(a)).normalized()
			var l := rng.randf_range(2.5, 4.5)
			var e := at + dir * l
			kit.pole("bark", at, e, r * 0.35)
			for tw in 3:
				var a2 := a + rng.randf_range(-0.9, 0.9)
				var d2 := Vector3(cos(a2), rng.randf_range(0.6, 1.4), sin(a2)).normalized()
				var s := at.lerp(e, rng.randf_range(0.4, 1.0))
				kit.pole("bark", s, s + d2 * rng.randf_range(1.0, 2.0), r * 0.12)
		kit.pole("bark", top - lean * 1.5, top + Vector3(0, 0.8, 0), r * 0.15)

static func _basis_to(up: Vector3) -> Basis:
	var x := up.cross(Vector3.FORWARD).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	var z := x.cross(up).normalized()
	return Basis(x, up, z)

# ---------------------------------------------------------------- the brush: thin bare stems, red berries
func _brush(rng: RandomNumberGenerator) -> void:
	for i in 14:
		var p := Vector2(rng.randf_range(AREA.position.x + 4, AREA.end.x - 4), rng.randf_range(AREA.position.y + 4, AREA.end.y - 4))
		if float(_near(p)[0]) < 2.6 or p.distance_to(CAMP) < 5.0:
			continue
		var y := _h(p.x, p.y)
		var berries := i % 2 == 0
		for k in 14:
			var a := rng.randf() * TAU
			var d := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized()
			var l := rng.randf_range(0.8, 1.9)
			var s := Vector3(p.x, y, p.y) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.3)
			kit.pole("bark", s, s + d * l, 0.012)
			if berries:
				for b in 4:
					var bp := s + d * l * rng.randf_range(0.5, 1.0) + Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1))
					kit.box("berry", bp, Vector3(0.05, 0.05, 0.05), 0)

# ---------------------------------------------------------------- the fire ring and the chairs
func _camp(rng: RandomNumberGenerator) -> void:
	var c := CAMP
	var y := _h(c.x, c.y)
	# grey pavers in a ring, some tipped, some sunk; the dead grass grown in over them
	for k in 13:
		var a := k * TAU / 13.0
		if k == 9:
			continue
		var p := c + Vector2(cos(a), sin(a)) * 1.55
		kit.box("concrete", Vector3(p.x, _h(p.x, p.y) + 0.07, p.y), Vector3(0.42, 0.14, 0.26), 0, Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)))
	kit.box("burnt", Vector3(c.x, y + 0.01, c.y), Vector3(2.4, 0.02, 2.4), 0, Basis(Vector3.UP, 0.4))
	# burnt-out logs, black and cracked, one still half its length
	for e in [[Vector2(-0.5, 0.2), Vector2(0.6, -0.3), 0.16], [Vector2(-0.3, -0.6), Vector2(0.4, 0.5), 0.13], [Vector2(-0.9, 0.5), Vector2(-0.1, 0.9), 0.11], [Vector2(0.2, 0.7), Vector2(0.9, 0.2), 0.1]]:
		var a: Vector2 = c + e[0]
		var b: Vector2 = c + e[1]
		kit.pole("burnt", Vector3(a.x, y + 0.12, a.y), Vector3(b.x, y + 0.08, b.y), float(e[2]))
	kit.pole("log", Vector3(c.x - 2.4, y + 0.15, c.y + 0.8), Vector3(c.x - 3.6, y + 0.15, c.y + 1.4), 0.15)
	# the gravel where the path comes in
	for i in 90:
		var g := c + Vector2(rng.randf_range(1.6, 3.6), rng.randf_range(2.0, 4.6))
		kit.box("gravel", Vector3(g.x, _h(g.x, g.y) + 0.02, g.y), Vector3(0.06, 0.04, 0.05), 0, Basis(Vector3.UP, rng.randf() * TAU))
	# the dead grass, tall and fallen over, all round the ring
	for i in 150:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(1.8, 4.4)
		var p := c + Vector2(cos(a), sin(a)) * rr
		var gy := _h(p.x, p.y)
		for b in 5:
			var ba := rng.randf() * TAU
			var tip := Vector3(p.x + cos(ba) * 0.35, gy + rng.randf_range(0.3, 0.6), p.y + sin(ba) * 0.35)
			var s := Vector3(p.x + cos(ba + 1.6) * 0.03, gy, p.y + sin(ba + 1.6) * 0.03)
			var s2 := Vector3(p.x - cos(ba + 1.6) * 0.03, gy, p.y - sin(ba + 1.6) * 0.03)
			kit.tri2("straw", s, s2, tip)
	# white folding chairs pulled up round it, on the far side, one pushed back
	for k in 4:
		var a := 3.6 + k * 0.42
		var p := c + Vector2(cos(a), sin(a)) * (2.9 + (0.5 if k == 2 else 0.0))
		_chair(Vector3(p.x, _h(p.x, p.y), p.y), atan2(c.x - p.x, c.y - p.y) + (0.4 if k == 3 else 0.0))

# a white plastic folding chair: a moulded seat and back (the handle slot cut in the back), on grey steel legs
func _chair(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var P := func(v: Vector3) -> Vector3: return at + b * v
	kit.box("plastic", P.call(Vector3(0, 0.46, 0.02)), Vector3(0.44, 0.04, 0.42), 0, b)
	kit.shape(P.call(Vector3(0, 0.5, 0.0)), Vector3(0.48, 1.0, 0.5), b)
	kit.box("plastic", P.call(Vector3(0, 0.8, -0.2)), Vector3(0.44, 0.4, 0.035), 0, b * Basis(Vector3.RIGHT, -0.12))
	kit.box("dark", P.call(Vector3(0, 0.93, -0.215)), Vector3(0.16, 0.04, 0.04), 0, b * Basis(Vector3.RIGHT, -0.12))
	for sx in [-0.21, 0.21]:
		kit.pole("steel", P.call(Vector3(sx, 0.0, -0.22)), P.call(Vector3(sx, 1.0, -0.23)), 0.012)
		kit.pole("steel", P.call(Vector3(sx, 0.0, 0.24)), P.call(Vector3(sx, 0.44, -0.05)), 0.012)
		kit.pole("steel", P.call(Vector3(sx, 0.44, 0.24)), P.call(Vector3(sx, 0.44, -0.2)), 0.01)
