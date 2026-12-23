# The S.S. Constance, and the water she lies in (build 107). Ian: "make the water actual water and the boat look like a
# ship not blocky". She was seven boxes in a grey sheet. She's a small coastal steamer now, eighty-four metres of her:
# a plated hull with sheer and flare, a raking stem and a counter stern; a well deck and hatches each side of the house,
# a promenade under the boat deck, a bridge with its wings, one tall funnel, two masts and their derricks, boats in their
# davits, cowl ventilators, and bunting from stem to stern. There's a gangway down to the wharf and you can walk aboard.
class_name DreamShip
extends Node3D

const AT := Vector3(3966.0, -0.7, 157.6)      # amidships, at the waterline; her bow to the east, her port side... to the sea
const HALF_L := 42.0
const BEAM := 6.1
const D := 3.5                 # her main deck over the water
const BOAT := 6.1              # the boat deck
const GATE := 17.0             # where the gangway comes aboard
var smoke: CPUParticles3D
var sea: MeshInstance3D
var k: Frontier.Kit
var fac: DreamFacade

# half her width: at the deck, at the waterline. t: -1 stern .. 1 stem
static func dk(t: float) -> float:
	var b := 1.0
	if t > 0.25:
		b = 1.0 - pow((t - 0.25) / 0.75, 2.5)
	elif t < -0.5:
		var u := (-t - 0.5) / 0.5
		b = 1.0 - 0.36 * pow(u, 2.0)
		if u > 0.72:
			b *= sqrt(maxf(0.0, 1.0 - pow((u - 0.72) / 0.28, 2.0)))
	return BEAM * maxf(b, 0.0)
static func wl(t: float) -> float:
	var b := 1.0
	if t > 0.05:
		b = 1.0 - pow((t - 0.05) / 0.91, 1.75)
	elif t < -0.28:
		b = 1.0 - pow((-t - 0.28) / 0.6, 2.2)
	return BEAM * 0.985 * maxf(b, 0.0)
# her rail, and the foot of the plating (it lifts clear of the water under the counter)
static func rail_y(t: float) -> float:
	return D + 1.1 + 1.5 * pow(maxf(t, 0.0), 2.2) + 0.5 * pow(maxf(-t, 0.0), 2.0) + 1.25 * smoothstep(0.605, 0.625, t) + 1.0 * smoothstep(0.705, 0.725, -t)
static func foot_y(t: float) -> float:
	return lerpf(-1.0, 2.3, smoothstep(0.86, 1.0, -t))
static func hull_pt(t: float, h: float, s: float) -> Vector3:
	var f := foot_y(t)
	var v := clampf((h - f) / (D - f), 0.0, 1.0)
	return Vector3(t * HALF_L, h, s * lerpf(wl(t), dk(t), pow(v, 1.25)))

class Sheet:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	# rows of points, joined, smooth; skip(i, j): leave that piece out
	func grid(rows: Array, part: int, flip: bool, skip := Callable()) -> void:
		var o := v.size()
		var W: int = rows[0].size()
		for r in rows:
			for p: Vector3 in r:
				v.append(p)
				n.append(Vector3.ZERO)
				uv.append(Vector2(p.x, p.y))
				u2.append(Vector2(part, 0))
		for j in rows.size() - 1:
			for i in W - 1:
				if skip.is_valid() and skip.call(i, j):
					continue
				var a := o + j * W + i
				var q := [a, a + 1, a + W + 1, a, a + W + 1, a + W] if flip else [a, a + W + 1, a + 1, a, a + W, a + W + 1]
				for t in 2:
					var f := (v[q[t * 3 + 2]] - v[q[t * 3]]).cross(v[q[t * 3 + 1]] - v[q[t * 3]])
					for e in 3:
						n[q[t * 3 + e]] += f
				ix.append_array(PackedInt32Array(q))
	func mesh() -> ArrayMesh:
		for i in n.size():
			n[i] = n[i].normalized() if n[i].length_squared() > 0.0 else Vector3.UP
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

func _add(m: Mesh, mat: Material, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = m
	mi.material_override = mat
	add_child(mi)
	return mi

static func rail(k: Frontier.Kit, a: Vector3, b: Vector3, solid := true) -> void:
	var d := b - a
	var L := d.length()
	for y: float in [0.35, 0.68]:
		DreamFacade._rod(k, a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.013, "enam_white", 5)
	DreamFacade._rod(k, a + Vector3(0, 1.02, 0), b + Vector3(0, 1.02, 0), 0.032, "mahogany", 6)
	var n := maxi(1, int(roundf(L / 1.5)))
	for i in n + 1:
		k.cyl("enam_white", a + d * (float(i) / n), 0.022, 0.018, 1.0, 6, 0)
	if solid:
		k.shape((a + b) * 0.5 + Vector3(0, 0.55, 0), Vector3(L, 1.1, 0.12), Basis(Vector3.UP, -atan2(d.z, d.x)))

# what holds her to the wharf, let go: the lines, and the plank drawn in
var ties: Node3D
func cast_off() -> void:
	if ties:
		ties.visible = false
		for c in ties.find_children("*", "CollisionShape3D", true, false):
			(c as CollisionShape3D).disabled = true

func build() -> void:
	position = AT
	name = "Constance"
	k = Dream.kit()
	k.cell = 0.0
	fac = DreamFacade.new()
	_hull()
	_house()
	_top()
	_rig()
	_saloon()
	k.commit(self)
	fac.commit(self, "ShipFronts")
	ties = Node3D.new()
	ties.name = "Ties"
	add_child(ties)
	k = Dream.kit()
	k.cell = 0.0
	_gangway()
	k.commit(ties)
	_names()
	_smoke()

func _hull() -> void:
	var T: Array = []
	var g0 := (GATE - 0.8) / HALF_L
	var g1 := (GATE + 0.8) / HALF_L
	for i in 73:
		var t := -1.0 + i / 36.0
		if absf(t - g0) > 0.012 and absf(t - g1) > 0.012:
			T.append(clampf(t, -1.0, 1.0))
	T.append_array([g0, g1, 0.605, 0.625, -0.705, -0.725, -0.985, -0.993, 0.99])
	T.sort()
	var hull := Sheet.new()
	for s: float in [-1.0, 1.0]:
		var gate := func(i: int, _j: int) -> bool: return s < 0.0 and T[i] >= g0 - 0.001 and T[i + 1] <= g1 + 0.001
		# the plating up to her deck, a white line along it, and the bulwark over that
		var A: Array = []
		for q: float in [0.0, 0.1, 0.22, 0.36, 0.5, 0.64, 0.78, 0.9, 0.97]:
			A.append(T.map(func(t): return hull_pt(t, lerpf(foot_y(t), D, q), s)))
		hull.grid(A, 0, s > 0.0)
		hull.grid([A[-1], T.map(func(t): return hull_pt(t, D + 0.02, s) + Vector3(0, 0, s * 0.012))], 3, s > 0.0)
		var B: Array = []
		for q: float in [0.0, 0.5, 1.0]:
			B.append(T.map(func(t): return hull_pt(t, lerpf(D + 0.02, rail_y(t), q), s)))
		hull.grid(B, 0, s > 0.0, gate)
		# inside it, and the teak rail along its top
		var inn := func(t: float, h: float, o: float) -> Vector3:
			var p := hull_pt(t, h, s)
			p.z = s * maxf(0.0, absf(p.z) - o)
			p.x -= signf(t) * o * smoothstep(0.9, 1.0, absf(t))
			return p
		hull.grid([T.map(func(t): return inn.call(t, D, 0.1)), T.map(func(t): return inn.call(t, rail_y(t), 0.1))], 1, s < 0.0, gate)
		hull.grid([T.map(func(t): return inn.call(t, rail_y(t) - 0.03, -0.06)), T.map(func(t): return inn.call(t, rail_y(t) + 0.05, -0.06))], 2, s > 0.0, gate)
		hull.grid([T.map(func(t): return inn.call(t, rail_y(t) + 0.05, -0.06)), T.map(func(t): return inn.call(t, rail_y(t) + 0.05, 0.16))], 2, s > 0.0, gate)
		hull.grid([T.map(func(t): return inn.call(t, rail_y(t) + 0.05, 0.16)), T.map(func(t): return inn.call(t, rail_y(t) - 0.03, 0.16))], 2, s > 0.0, gate)
		# what stops you at her side, inside and out
		var step := 0.05
		var t := -1.0
		while t < 0.999:
			var a := hull_pt(t, D, s)
			var b := hull_pt(minf(1.0, t + step), D, s)
			var m := (a + b) * 0.5
			var dd := b - a
			var top := rail_y(t + step * 0.5)
			var mid := (t + step * 0.5) * HALF_L
			if s < 0.0 and absf(mid - GATE) < 1.3:
				top = D - 0.05
			k.shape(Vector3(m.x, (top - 2.0) * 0.5, m.z), Vector3(dd.length() + 0.05, top + 2.0, 0.2), Basis(Vector3.UP, -atan2(dd.z, dd.x)))
			t += step
	var hm := ShaderMaterial.new()
	hm.shader = load("res://scripts/hull.gdshader")
	_add(hull.mesh(), hm, "Hull")
	# her decks: the main one, the forecastle's and the poop's
	var dm := DreamFacade.city_mat("deck")
	var decks := Sheet.new()
	for q in [[-0.725, 0.625, D + 0.02], [0.605, 0.99, D + 1.75], [-0.99, -0.705, D + 1.45]]:
		var ts: Array = []
		for i in 25:
			ts.append(lerpf(q[0], q[1], i / 24.0))
		var y: float = q[2]
		decks.grid([ts.map(func(t): return Vector3(t * HALF_L, y, -dk(t) + 0.05)), ts.map(func(t): return Vector3(t * HALF_L, y, 0.0)), ts.map(func(t): return Vector3(t * HALF_L, y, dk(t) - 0.05))], 0, true)
	_add(decks.mesh(), dm, "Decks")
	k.shape(Vector3(-2.0, D - 0.08, 0), Vector3(58.0, 0.2, BEAM * 2.0 - 0.2))
	k.shape(Vector3(33.4, D + 1.65, 0), Vector3(16.0, 0.2, 9.0))
	k.shape(Vector3(-35.6, D + 1.35, 0), Vector3(12.0, 0.2, 10.0))
	# the bulkheads at the break of each, a door in them, a ladder up
	for e in [[0.615 * HALF_L, D + 1.75, 1.0], [-0.715 * HALF_L, D + 1.45, -1.0]]:
		var x: float = e[0]
		var y: float = e[1]
		var s: float = e[2]
		var w := dk(x / HALF_L)
		k.box("enam_white", Vector3(x, (D + y) * 0.5, 0), Vector3(0.12, y - D, w * 2.0 - 0.2), 2)
		k.box("mahogany", Vector3(x - s * 0.05, y + 0.03, 0), Vector3(0.3, 0.08, w * 2.0 - 0.2), 0)
		fac.add(DreamFacade.SHIPDOOR, Vector3(x - s * 0.07, D + 0.86, 2.6), Vector3(-s, 0, 0), 0.8, 1.62, 0.3, DreamFacade.VARNISH, 1)
		for pz: float in [-3.6, 3.7]:
			fac.add(DreamFacade.PORTHOLE, Vector3(x - s * 0.08, D + 1.0, pz), Vector3(-s, 0, 0), 0.44, 0.44, 0.7, 0)
		ladder(Vector3(x - s * 2.3, D, -1.6), Vector3(x + s * 0.05, y, -1.6), 0.9)
		rail(k, Vector3(x + s * 0.1, y, -1.0), Vector3(x + s * 0.1, y, w - 0.3))
		rail(k, Vector3(x + s * 0.1, y, -w + 0.3), Vector3(x + s * 0.1, y, -2.2))
	# portholes down her side
	for s: float in [-1.0, 1.0]:
		for i in 27:
			var x := -33.8 + i * 2.6
			var t := x / HALF_L
			var a := hull_pt(t - 0.004, 1.85, s)
			var b := hull_pt(t + 0.004, 1.85, s)
			var up := hull_pt(t, 2.1, s) - hull_pt(t, 1.6, s)
			var nn := (b - a).cross(up).normalized() * (1.0 if s > 0.0 else -1.0)
			if nn.z * s < 0.0:
				nn = -nn
			# (stood on the plate, turned as it turns)
			var flat := Vector3(nn.x, 0, nn.z).normalized()
			fac.add(DreamFacade.PORTHOLE, hull_pt(t, 1.85, s) + flat * (0.05 + 0.25 * absf(nn.y)), flat, 0.5, 0.5, fposmod(i * 0.37 + s, 1.0), 0)
	# hatches fore and aft, tarpaulined, with their wedges; winches, bollards, coils of rope
	for hx: float in [21.0, -23.5]:
		k.box("enam_buff", Vector3(hx, D + 0.4, 0.6), Vector3(4.2, 0.8, 4.2), 2)
		k.box("canvas_green", Vector3(hx, D + 0.84, 0.6), Vector3(4.34, 0.08, 4.34), 0)
		for i in 3:
			k.box("plank", Vector3(hx - 1.4 + i * 1.4, D + 0.9, 0.6), Vector3(0.12, 0.05, 4.4), 0)
	for hx: float in [24.2, -20.2]:
		k.box("enam_black", Vector3(hx, D + 0.25, 1.4), Vector3(0.9, 0.5, 1.7), 2)
		k.cyl("metal_dk", Vector3(hx, D + 0.65, 0.5), 0.26, 0.26, 1.8, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
		k.cyl("red", Vector3(hx, D + 0.65, 0.35), 0.4, 0.4, 0.12, 14, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for q in [[12.6, D, -5.3], [-19.0, D, -5.2], [30.0, D + 1.75, -2.5], [30.0, D + 1.75, 2.5], [-34.0, D + 1.45, -4.0], [-34.0, D + 1.45, 4.0]]:
		for e: float in [-0.3, 0.3]:
			k.cyl("enam_black", Vector3(float(q[0]) + e, q[1], q[2]), 0.13, 0.12, 0.42, 10, 0)
			k.cyl("enam_black", Vector3(float(q[0]) + e, float(q[1]) + 0.42, q[2]), 0.17, 0.15, 0.08, 10, 0)
	for q in [Vector3(28.5, D + 1.76, 0.4), Vector3(-37.0, D + 1.46, 1.6), Vector3(13.0, D + 0.03, 4.3)]:
		for i in 4:
			k.lathe(q + Vector3(0, i * 0.07, 0), Basis(), [[0.2, 0.0, "hide"], [0.42, 0.0, "hide"], [0.46, 0.035, "hide"], [0.42, 0.07, "hide"], [0.2, 0.07, "hide"]], 14)
	# the windlass and her anchors in their hawse
	k.cyl("enam_black", Vector3(33.5, D + 2.15, -1.2), 0.34, 0.34, 2.4, 14, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		k.box("enam_black", Vector3(33.5, D + 2.0, s * 1.3), Vector3(0.8, 0.6, 0.16), 2)
		var h := hull_pt(0.875, D + 0.3, s)
		k.cyl("metal_dk", h + Vector3(0, 0, -s * 0.1), 0.24, 0.3, 0.24, 12, 0, Basis(Vector3.RIGHT, s * PI * 0.5))
		k.cyl("metal_dk", h + Vector3(0.05, -1.35, s * 0.14), 0.07, 0.08, 1.4, 8, 0)
		k.cyl("metal_dk", h + Vector3(-0.42, -1.32, s * 0.16), 0.05, 0.05, 0.94, 6, 0, Basis(Vector3.BACK, -PI * 0.5))
		for e: float in [-1.0, 1.0]:
			k.box("metal_dk", h + Vector3(0.05 + e * 0.42, -1.12, s * 0.17), Vector3(0.16, 0.46, 0.07), 0, Basis(Vector3.BACK, -e * 0.35))

# steps from a up to b, with their rails, and a slope under your feet
func ladder(a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var n := maxi(3, int(absf(d.y) / 0.21))
	var yaw := atan2(d.x, d.z)
	var bs := Basis(Vector3.UP, yaw)
	for i in n:
		var p := a + d * ((i + 0.5) / n)
		k.box("oak", Vector3(p.x, a.y + d.y * (i + 1.0) / n - 0.02, p.z), Vector3(w, 0.04, 0.24), 0, bs)
	for s: float in [-1.0, 1.0]:
		var o := bs * Vector3(s * w * 0.5, 0, 0)
		DreamFacade._rod(k, a + o + Vector3(0, 0.05, 0), b + o, 0.045, "enam_white", 6)
		DreamFacade._rod(k, a + o + Vector3(0, 0.95, 0), b + o + Vector3(0, 0.95, 0), 0.024, "mahogany", 6)
		for e: float in [0.0, 0.5, 1.0]:
			k.cyl("enam_white", a + o + d * e, 0.02, 0.02, 0.95, 6, 0)
	var L := d.length()
	var pitch := asin(d.y / L)
	k.shape((a + b) * 0.5 - Vector3(0, 0.06, 0), Vector3(w, 0.1, L + 0.1), bs * Basis(Vector3.RIGHT, -pitch))

func _wall(x0: float, x1: float, z: float, y0: float, y1: float, gaps := []) -> void:
	# a wall along her length at z, with doorways left in it
	var xs := [x0]
	for g in gaps:
		xs.append(float(g) - 0.55)
		xs.append(float(g) + 0.55)
	xs.append(x1)
	for i in range(0, xs.size(), 2):
		k.box("enam_white", Vector3((xs[i] + xs[i + 1]) * 0.5, (y0 + y1) * 0.5, z), Vector3(xs[i + 1] - xs[i], y1 - y0, 0.12), 2)
	for g in gaps:
		k.box("enam_white", Vector3(g, (y0 + 2.12 + y1) * 0.5, z), Vector3(1.1, y1 - y0 - 2.12, 0.12), 2)

func _house() -> void:
	# on the main deck: the saloon forward, cabins and the galley aft of it, a promenade down each side
	var x0 := -15.0
	var x1 := 14.0
	for s: float in [-1.0, 1.0]:
		var z := s * 4.2
		_wall(x0, x1, z, D, BOAT, [])
		k.box("mahogany", Vector3((x0 + x1) * 0.5, D + 0.09, z + s * 0.08), Vector3(x1 - x0, 0.18, 0.05), 0)
		k.box("enam_buff", Vector3((x0 + x1) * 0.5, D + 0.72, z + s * 0.075), Vector3(x1 - x0, 0.05, 0.04), 0)
		for i in 11:
			var x := -13.6 + i * 2.6
			var sd := fposmod(i * 0.41 + s * 0.13, 1.0)
			if i in [2, 5]:
				fac.add(DreamFacade.SHIPDOOR, Vector3(x, D + 1.08, z + s * 0.08), Vector3(0, 0, s), 0.9, 2.08, sd, DreamFacade.VARNISH, 0)
			else:
				fac.add(DreamFacade.SHIPWIN, Vector3(x, D + 1.5, z + s * 0.08), Vector3(0, 0, s), 1.0, 1.0, sd, DreamFacade.VARNISH)
		# the posts that carry the boat deck, on the rail
		for i in 10:
			var px := -15.4 + i * 3.35
			if s < 0.0 and absf(px - GATE) < 1.2:
				continue
			k.cyl("enam_white", Vector3(px, rail_y(px / HALF_L), s * (dk(px / HALF_L) - 0.05)), 0.05, 0.045, BOAT - rail_y(px / HALF_L), 8, 0)
	k.box("enam_white", Vector3(x0, (D + BOAT) * 0.5, 0), Vector3(0.12, BOAT - D, 8.4), 2)
	fac.add(DreamFacade.SHIPDOOR, Vector3(x0 - 0.08, D + 1.08, -1.6), Vector3(-1, 0, 0), 0.9, 2.08, 0.2, DreamFacade.VARNISH, 0)
	# her forward face, with the saloon's double door standing open
	for q in [[-2.45, 3.5], [2.45, 3.5]]:
		k.box("enam_white", Vector3(x1, (D + BOAT) * 0.5, q[0]), Vector3(0.12, BOAT - D, q[1]), 2)
		for e: float in [-0.85, 0.85]:
			fac.add(DreamFacade.SHIPWIN, Vector3(x1 + 0.08, D + 1.5, float(q[0]) + e), Vector3(1, 0, 0), 1.0, 1.0, 0.4 + e * 0.2, DreamFacade.VARNISH)
	k.box("enam_white", Vector3(x1, D + 2.38, 0), Vector3(0.12, BOAT - D - 2.16, 1.4), 2)
	for s: float in [-1.0, 1.0]:
		var bs := Basis(Vector3.UP, -s * 1.9)
		k.box("mahogany", Vector3(x1 + 0.05, D + 1.06, s * 0.7) + bs * Vector3(0, 0, -s * 0.34), Vector3(0.06, 2.1, 0.68), 0, bs)
	# the boat deck over it all
	k.box("deck", Vector3(-0.5, BOAT + 0.06, 0), Vector3(33.0, 0.12, 11.9), 2)
	k.box("enam_white", Vector3(-0.5, BOAT - 0.04, 0), Vector3(33.0, 0.1, 11.7), 0)
	for s: float in [-1.0, 1.0]:
		k.box("enam_white", Vector3(-0.5, BOAT, s * 5.97), Vector3(33.1, 0.26, 0.06), 0)
		rail(k, Vector3(-17.0, BOAT + 0.12, s * 5.9), Vector3(16.0, BOAT + 0.12, s * 5.9))
	rail(k, Vector3(16.0, BOAT + 0.12, -5.9), Vector3(16.0, BOAT + 0.12, 5.9))
	rail(k, Vector3(-17.0, BOAT + 0.12, -5.9), Vector3(-17.0, BOAT + 0.12, 1.5))
	rail(k, Vector3(-17.0, BOAT + 0.12, 2.7), Vector3(-17.0, BOAT + 0.12, 5.9))
	ladder(Vector3(-20.3, D, 2.1), Vector3(-17.0, BOAT + 0.12, 2.1), 1.0)
	# deck chairs along the promenade and up by the boats
	for q in [[-11.0, D, -5.2, 0.0], [-9.6, D, -5.2, 0.0], [-3.0, D, -5.2, 0.0], [2.2, D, 5.2, PI], [3.6, D, 5.2, PI], [-13.5, BOAT + 0.12, 4.1, PI], [12.5, BOAT + 0.12, -4.9, 0.0]]:
		_deckchair(Vector3(q[0], q[1], q[2]), q[3])

func _deckchair(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for s: float in [-0.27, 0.27]:
		DreamFacade._rod(k, p + b * Vector3(s, 0.02, -0.5), p + b * Vector3(s, 1.0, 0.55), 0.018, "oak", 5)
		DreamFacade._rod(k, p + b * Vector3(s, 0.02, 0.5), p + b * Vector3(s, 0.45, -0.55), 0.018, "oak", 5)
	var top := p + b * Vector3(0, 0.98, 0.53)
	var fr := p + b * Vector3(0, 0.44, -0.53)
	for i in 6:
		var a0 := top.lerp(fr, i / 6.0) - Vector3(0, 0.3 * sin(i / 6.0 * PI), 0)
		var a1 := top.lerp(fr, (i + 1) / 6.0) - Vector3(0, 0.3 * sin((i + 1) / 6.0 * PI), 0)
		var x := b * Vector3(0.25, 0, 0)
		var nn := (a1 - a0).cross(x).normalized()
		if nn.y < 0.0:
			nn = -nn
		for q in [[a0 - x, 0.0], [a0 + x, 0.5], [a1 + x, 0.5], [a0 - x, 0.0], [a1 + x, 0.5], [a1 - x, 0.0]]:
			fac.cloth.put(q[0], nn, Color(0.3, 0.05, 0.04, 1.0), Vector2(float(q[1]), 0.0), Vector2.ZERO)

func _top() -> void:
	var y := BOAT + 0.12
	# the officers' house, the wheelhouse before it with its wings
	for s: float in [-1.0, 1.0]:
		k.box("enam_white", Vector3(-4.0, y + 1.15, s * 2.6), Vector3(14.0, 2.3, 0.12), 0)
		for i in 6:
			var x := -10.0 + i * 2.35
			if i == 3:
				fac.add(DreamFacade.SHIPDOOR, Vector3(x, y + 1.02, s * 2.68), Vector3(0, 0, s), 0.85, 2.0, 0.6, DreamFacade.VARNISH, 0)
			else:
				fac.add(DreamFacade.PORTHOLE, Vector3(x, y + 1.4, s * 2.69), Vector3(0, 0, s), 0.52, 0.52, fposmod(i * 0.29, 1.0), 0)
	k.box("enam_white", Vector3(-11.0, y + 1.15, 0), Vector3(0.12, 2.3, 5.2), 0)
	k.shape(Vector3(-4.0, y + 1.15, 0), Vector3(14.0, 2.3, 5.3))
	k.box("enam_white", Vector3(-4.0, y + 2.36, 0), Vector3(14.6, 0.12, 5.8), 0)
	k.box("enam_white", Vector3(6.0, y + 0.55, 0), Vector3(5.6, 1.1, 6.4), 2)
	k.box("mahogany", Vector3(6.0, y + 1.8, 0), Vector3(5.5, 1.4, 6.3), 2)
	for i in 6:
		fac.add(DreamFacade.SHIPWIN, Vector3(8.78, y + 1.75, -2.62 + i * 1.05), Vector3(1, 0, 0), 0.94, 1.15, i * 0.16, DreamFacade.VARNISH)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			fac.add(DreamFacade.SHIPWIN, Vector3(7.9 - i * 1.3, y + 1.75, s * 3.18), Vector3(0, 0, s), 1.1, 1.15, 0.3 + i * 0.2, DreamFacade.VARNISH)
		fac.add(DreamFacade.SHIPDOOR, Vector3(4.1, y + 1.1, s * 3.24), Vector3(0, 0, s), 0.8, 2.05, 0.4, DreamFacade.VARNISH, 0)
		# her lamps: red to port, green to starboard
		k.box("enam_black", Vector3(8.5, y + 2.75, s * 3.3), Vector3(0.6, 0.4, 0.06), 0)
		k.cyl("red" if s < 0.0 else "glass_green", Vector3(8.6, y + 2.6, s * 3.45), 0.09, 0.09, 0.28, 8, 0)
	k.box("enam_white", Vector3(6.2, y + 2.56, 0), Vector3(6.6, 0.12, 7.2), 2)
	k.box("mahogany", Vector3(6.2, y + 2.63, 0), Vector3(6.7, 0.04, 7.3), 0)
	rail(k, Vector3(9.3, y + 2.62, -3.5), Vector3(9.3, y + 2.62, 3.5), false)
	for s: float in [-1.0, 1.0]:
		rail(k, Vector3(3.2, y + 2.62, s * 3.5), Vector3(9.3, y + 2.62, s * 3.5), false)
	k.cyl("brass", Vector3(7.6, y + 2.62, 0), 0.2, 0.17, 0.9, 10, 0)
	k.lathe(Vector3(7.6, y + 3.52, 0), Basis(), [[0.24, 0.0, "brass"], [0.25, 0.1, "brass"], [0.17, 0.26, "brass"], [0.0, 0.32, "brass"]], 12)
	# the funnel: raked, red with a white band and a black top; its casing, the steam pipe up its fore side, its stays
	var rk := Basis(Vector3.BACK, 0.07)
	var el := rk * Basis.from_scale(Vector3(1.22, 1.0, 1.0))
	var fb := Vector3(-3.4, y + 2.4, 0)
	k.box("enam_white", fb + Vector3(0, 0.35, 0), Vector3(4.6, 0.7, 3.8), 0)
	k.cyl("enam_red", fb + Vector3(0, 0.6, 0), 1.32, 1.3, 4.4, 28, 0, el)
	k.cyl("enam_white", fb + rk * Vector3(0, 5.0, 0), 1.315, 1.31, 0.9, 28, 0, el)
	k.cyl("enam_red", fb + rk * Vector3(0, 5.9, 0), 1.3, 1.29, 0.5, 28, 0, el)
	k.cyl("enam_black", fb + rk * Vector3(0, 6.4, 0), 1.3, 1.28, 1.7, 28, 0, el)
	k.lathe(fb + rk * Vector3(0, 8.1, 0), el, [[1.28, 0.0, "enam_black"], [1.38, 0.02, "enam_black"], [1.38, 0.12, "enam_black"], [1.15, 0.14, "enam_black"], [1.12, -0.6, "burnt"], [0.0, -0.7, "burnt"]], 28)
	for yy: float in [1.9, 3.4, 4.95]:
		k.cyl("enam_red", fb + rk * Vector3(0, yy, 0), 1.35, 1.35, 0.07, 28, 0, el)
	DreamFacade._rod(k, fb + Vector3(1.75, 0.6, 0), fb + rk * Vector3(1.72, 7.6, 0), 0.07, "brass", 8)
	k.cyl("brass", fb + rk * Vector3(1.72, 7.6, 0), 0.13, 0.11, 0.5, 10, 0)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			DreamFacade._rod(k, fb + rk * Vector3(e * 0.9, 7.2, s * 1.0), Vector3(-3.4 + e * 5.2, y, s * 5.7), 0.012, "enam_black", 4)
	# ventilators, their mouths turned to the wind
	for q in [[1.6, 1.9, 1.1], [1.6, -1.9, 1.1], [-7.6, 1.7, 1.0], [-7.6, -1.7, 1.0], [-9.6, 0.0, 0.8]]:
		_vent(Vector3(q[0], y + 2.42, q[1]), q[2])
	for q in [[18.0, D, 3.4, 1.7], [18.0, D, -2.6, 1.7], [-18.6, D, -3.4, 1.7], [27.8, D + 1.75, 2.4, 1.2]]:
		_vent(Vector3(q[0], q[1], q[2]), q[3])
	# the boats
	for s: float in [-1.0, 1.0]:
		for x: float in [-9.5, 0.6]:
			_boat(Vector3(x, y + 1.0, s * 4.7), s)
	# lifebuoys on the rails
	for q in [[-14.0, -5.98], [-5.0, -5.98], [6.0, -5.98], [14.0, -5.98], [-5.0, 5.98], [6.0, 5.98]]:
		k.lathe(Vector3(q[0], y + 0.62, float(q[1])), Basis(Vector3.RIGHT, PI * 0.5), [[0.2, 0.0, "enam_white"], [0.24, -0.06, "enam_white"], [0.33, -0.06, "enam_white"], [0.38, 0.0, "enam_white"], [0.33, 0.06, "enam_white"], [0.24, 0.06, "enam_white"], [0.2, 0.0, "enam_white"]], 18)
		for a in 4:
			var ba := Basis(Vector3.BACK, a * PI * 0.5 + PI * 0.25)
			k.box("enam_red", Vector3(q[0], y + 0.62, q[1]) + ba * Vector3(0.29, 0, 0), Vector3(0.21, 0.1, 0.145), 0, ba)

func _vent(p: Vector3, s: float) -> void:
	k.cyl("enam_white", p, 0.2 * s, 0.18 * s, 1.1 * s, 12, 0)
	k.cyl("enam_white", p, 0.27 * s, 0.24 * s, 0.1 * s, 12, 0)
	# the elbow, and the bell mouth facing forward
	var c := p + Vector3(0.2 * s, 1.1 * s, 0)
	for i in 5:
		var a := i / 5.0 * PI * 0.5
		var o := c + Vector3(-cos(a), sin(a), 0) * 0.2 * s
		k.cyl("enam_white", o, 0.185 * s + 0.02 * s * i, 0.205 * s + 0.02 * s * i, 0.12 * s, 12, 0, Basis(Vector3.BACK, -a))
	k.lathe(c + Vector3(-0.02 * s, 0.2 * s, 0), Basis(Vector3.BACK, -PI * 0.5), [[0.27 * s, 0.0, "enam_white"], [0.31 * s, 0.16 * s, "enam_white"], [0.42 * s, 0.32 * s, "enam_white"], [0.43 * s, 0.34 * s, "enam_red"], [0.3 * s, 0.2 * s, "enam_red"], [0.2 * s, 0.02 * s, "enam_red"], [0.0, 0.0, "dark"]], 16)

func _boat(p: Vector3, s: float) -> void:
	# clinker-built, eight metres, under a canvas cover, hung on two davits
	var b := Sheet.new()
	var ribs: Array = []
	for i in 13:
		var t := i / 6.0 - 1.0
		var w := 0.95 * (1.0 - pow(absf(t), 2.4))
		var y0 := -0.75 + 0.35 * pow(absf(t), 3.0)
		var y1 := 0.12 * t * t
		var r: Array = []
		for j in 11:
			var a := lerpf(-PI * 0.5, PI * 0.5, j / 10.0)
			r.append(Vector3(t * 3.1, lerpf(y1, y0, pow(cos(a), 0.65)), sin(a) * w))
		ribs.append(r)
	b.grid(ribs, 1, true)
	var hm := ShaderMaterial.new()
	hm.shader = load("res://scripts/hull.gdshader")
	var mi := _add(b.mesh(), hm, "Boat")
	mi.position = p
	var cov: Array = []
	for i in 13:
		var t := i / 6.0 - 1.0
		var w := 0.97 * (1.0 - pow(absf(t), 2.4))
		var r: Array = []
		for j in 7:
			var q := j / 3.0 - 1.0
			r.append(Vector3(t * 3.12, 0.12 * t * t + 0.05 + 0.3 * (1.0 - absf(q)) * (1.0 - 0.4 * absf(t)), q * w))
		cov.append(r)
	var cs := Sheet.new()
	cs.grid(cov, 0, true)
	var cm := _add(cs.mesh(), Frontier._mat("canvas"), "BoatCover")
	cm.position = p
	for x: float in [-2.2, 2.2]:
		k.box("oak", p + Vector3(x, -0.83, 0), Vector3(0.14, 0.3, 1.3), 0)
		var f := Vector3(p.x + x, BOAT + 0.12, s * 5.75)
		var last := f
		for i in range(1, 9):
			var a := i / 8.0
			var q := f + Vector3(0, 2.5 * minf(1.0, a * 1.5) + 0.35 * sin(clampf((a - 0.66) * 3.0, 0.0, 1.0) * PI * 0.5), -s * 1.05 * pow(clampf((a - 0.55) / 0.45, 0.0, 1.0), 1.6))
			DreamFacade._rod(k, last, q, 0.05, "enam_white", 7)
			last = q
		DreamFacade._rod(k, last, p + Vector3(x, 0.15, 0), 0.016, "hide", 4)
		k.box("oak", last - Vector3(0, 0.25, 0), Vector3(0.12, 0.2, 0.12), 0)

func _rig() -> void:
	var masts := [[21.0 + 2.6, 0.0, 19.5], [-20.9, 0.0, 17.5]]
	var tops: Array = []
	for m in masts:
		var f := Vector3(m[0], D, 0)
		var h: float = m[2]
		var bs := Basis(Vector3.BACK, 0.035)
		k.cyl("oak", f, 0.24, 0.19, h * 0.62, 12, 2, bs)
		k.cyl("oak", f + bs * Vector3(0, h * 0.62, 0), 0.15, 0.07, h * 0.38, 10, 0, bs)
		k.cyl("enam_white", f + bs * Vector3(0, h * 0.6, 0), 0.28, 0.28, 0.3, 12, 0, bs)
		k.lathe(f + bs * Vector3(0, h, 0), bs, [[0.0, 0.0, "brass"], [0.13, 0.03, "brass"], [0.13, 0.1, "brass"], [0.0, 0.14, "brass"]], 8)
		tops.append(f + bs * Vector3(0, h - 0.2, 0))
		# derricks, lashed down along the hatches
		var hs := 1.0 if m[0] > 0.0 else -1.0
		for s: float in [-1.0, 1.0]:
			var a := f + Vector3(-hs * 0.4, 1.0, s * 0.4)
			var b := f + Vector3(-hs * 5.6, 4.6 if s > 0.0 else 3.4, s * 1.8)
			DreamFacade._rod(k, a, b, 0.075, "enam_buff", 8)
			DreamFacade._rod(k, b, f + bs * Vector3(0, h * 0.58, 0), 0.012, "hide", 4)
			DreamFacade._rod(k, b, b - Vector3(0, 1.4, 0), 0.01, "hide", 4)
			k.box("metal_dk", b - Vector3(0, 1.5, 0), Vector3(0.12, 0.24, 0.12), 0)
		# shrouds, with ratlines across them
		for s: float in [-1.0, 1.0]:
			var ft: Array = []
			for e: float in [-1.1, 0.0, 1.1]:
				var x: float = float(m[0]) + e
				var c := Vector3(x, rail_y(x / HALF_L), s * (dk(x / HALF_L) - 0.05))
				ft.append(c)
				DreamFacade._rod(k, c, f + bs * Vector3(0, h * 0.62, 0), 0.013, "enam_black", 4)
			var hd := f + bs * Vector3(0, h * 0.62, 0)
			for r in 16:
				var v := (r + 1) / 20.0
				DreamFacade._rod(k, (ft[0] as Vector3).lerp(hd, v), (ft[2] as Vector3).lerp(hd, v), 0.008, "hide", 3)
	# the crow's nest
	var cn := Vector3(23.6, D + 10.4, 0)
	k.lathe(cn, Basis(), [[0.3, 0.0, "enam_white"], [0.6, 0.02, "enam_white"], [0.66, 1.05, "enam_white"], [0.6, 1.05, "enam_white"], [0.55, 0.1, "enam_white"], [0.0, 0.1, "enam_white"]], 14)
	# stays, and dressed overall: a flag every yard from her stem to her stern
	var bow := Vector3(41.4, rail_y(0.985), 0)
	var ast := Vector3(-41.0, rail_y(-0.98) + 2.6, 0)
	k.cyl("oak", Vector3(-41.0, rail_y(-0.98) - 0.4, 0), 0.05, 0.03, 3.1, 8, 0, Basis(Vector3.BACK, 0.12))
	var cols := [Color(0.4, 0.03, 0.03), Color(0.7, 0.68, 0.6), Color(0.02, 0.05, 0.22), Color(0.62, 0.4, 0.04), Color(0.03, 0.17, 0.07)]
	var ci := 0
	for q in [[bow, tops[0]], [tops[0], tops[1]], [tops[1], ast]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var L := a.distance_to(b)
		var n := int(L / 0.85)
		var pt := func(v: float) -> Vector3: return a.lerp(b, v) - Vector3(0, sin(v * PI) * L * 0.03, 0)
		var u := (b - a).normalized()
		for i in n:
			var p0: Vector3 = pt.call(float(i) / n)
			var p1: Vector3 = pt.call(float(i + 1) / n)
			DreamFacade._rod(k, p0, p1, 0.01, "hide", 3)
			if i == 0 or i == n - 1:
				continue
			var c: Color = cols[ci % cols.size()]
			ci += 1
			var m := p0.lerp(p1, 0.12)
			var e := p0.lerp(p1, 0.88)
			var nn := Vector3(0, 0, 1)
			var dn := Vector3(0, -0.62, 0)
			var pen := ci % 3 == 0
			var P := [m, e, (m + e) * 0.5 + dn * 1.2] if pen else [m, e, e + dn, m, e + dn, m + dn]
			for w in P.size():
				var low := 1.0 if (P[w] as Vector3).y < minf(m.y, e.y) - 0.2 else 0.0
				fac.cloth.put(P[w], nn, Color(c.r, c.g, c.b, 0.0), Vector2(0, 0), Vector2(low * 5.0, 0))
	# her ensign over the stern: the city's, a white wave and a star on blue
	var fp := ast + Vector3(0.1, 0.0, 0)
	for i in 6:
		for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var x := (i + int(e[0])) / 6.0
			fac.cloth.put(fp + Vector3(-x * 2.0, -float(e[1]) * 1.2 - 0.1 * x, 0.12 * sin(x * 5.0)), Vector3(0, 0, 1), Color(0.02, 0.05, 0.2, 0.0) if e[1] == 0 or i > 1 else Color(0.02, 0.05, 0.2, 0.0), Vector2.ZERO, Vector2(x * 4.0, 0))

func _gangway() -> void:
	var a := Vector3(GATE, 0.95, -14.6)        # on the wharf (its top is 0.95 over the water)
	var b := Vector3(GATE, D + 0.05, -BEAM + 0.35)
	var d := b - a
	var L := d.length()
	var bs := Basis(Vector3.RIGHT, -asin(d.y / L))
	k.box("oak", (a + b) * 0.5 - Vector3(0, 0.05, 0), Vector3(1.25, 0.08, L), 2, bs)
	for s: float in [-0.62, 0.62]:
		k.box("oak", (a + b) * 0.5 + Vector3(s, 0.02, 0), Vector3(0.07, 0.2, L), 0, bs)
		var last := Vector3.ZERO
		for i in 7:
			var p := a + d * (i / 6.0) + Vector3(s, 0, 0)
			k.cyl("brass", p, 0.022, 0.018, 1.0, 6, 0)
			if i > 0:
				var m := (last + p) * 0.5 + Vector3(0, 0.88, 0)
				DreamFacade._rod(k, last + Vector3(0, 0.98, 0), m, 0.02, "cloth_white", 5)
				DreamFacade._rod(k, m, p + Vector3(0, 0.98, 0), 0.02, "cloth_white", 5)
			last = p
		k.shape((a + b) * 0.5 + Vector3(s * 1.05, 0.6, 0), Vector3(0.06, 1.1, L), bs)
	for i in int(L / 0.45):
		k.box("mahogany", a + d * ((i + 0.5) / int(L / 0.45)) + Vector3(0, 0.0, 0), Vector3(1.1, 0.035, 0.05), 0, bs)
	k.box("oak", b + Vector3(0, -0.04, 0.55), Vector3(1.4, 0.06, 1.2), 2)
	# her lines to the wharf's bollards
	for q in [[Vector3(30.0, D + 2.1, -2.5), Vector3(24.0, 1.5, -8.3)], [Vector3(12.6, D + 0.5, -5.4), Vector3(4.0, 1.5, -8.3)], [Vector3(-19.0, D + 0.5, -5.3), Vector3(-26.0, 1.5, -8.3)], [Vector3(-34.0, D + 1.9, -4.0), Vector3(-36.0, 1.5, -8.3)]]:
		var last: Vector3 = q[0]
		for i in range(1, 9):
			var v := i / 8.0
			var p: Vector3 = (q[0] as Vector3).lerp(q[1], v) - Vector3(0, sin(v * PI) * 0.7, 0)
			DreamFacade._rod(k, last, p, 0.035, "hide", 5)
			last = p

func _saloon() -> void:
	# where the passengers sit: panelled, carpeted, lamps on the tables, the windows full of light. x 3 to 14
	k.box("mahogany", Vector3(3.0, (D + BOAT) * 0.5, 0), Vector3(0.1, BOAT - D, 8.3), 2)
	k.box("floor_wood", Vector3(8.5, D + 0.03, 0), Vector3(10.9, 0.04, 8.3), 0)
	k.box("cloth_red", Vector3(8.5, D + 0.055, 0), Vector3(10.0, 0.015, 3.0), 0)
	k.box("tin_ceiling", Vector3(8.5, BOAT - 0.12, 0), Vector3(10.9, 0.04, 8.3), 0)
	for s: float in [-1.0, 1.0]:
		var z := s * 4.12
		k.box("mahogany", Vector3(8.5, D + 0.5, z), Vector3(10.9, 0.96, 0.05), 0)
		k.box("enam_cream", Vector3(8.5, D + 1.74, z + s * 0.01), Vector3(10.9, 1.5, 0.03), 0)
		for i in 4:
			fac.add(DreamFacade.INWIN, Vector3(4.6 + i * 2.6, D + 1.5, z - s * 0.03), Vector3(0, 0, -s), 1.1, 1.1, i * 0.23, DreamFacade.VARNISH, 0)
		# a settee along the wall, buttoned plush
		k.box("mahogany", Vector3(8.5, D + 0.22, s * 3.72), Vector3(9.4, 0.36, 0.62), 2)
		k.box("cloth_red", Vector3(8.5, D + 0.44, s * 3.7), Vector3(9.3, 0.12, 0.6), 0)
		k.box("cloth_red", Vector3(8.5, D + 0.78, s * 4.0), Vector3(9.3, 0.56, 0.12), 0)
		for i in 3:
			var t := Vector3(5.3 + i * 3.1, D + 0.05, s * 2.75)
			k.cyl("brass", t, 0.2, 0.05, 0.06, 12, 0)
			k.cyl("brass", t, 0.035, 0.035, 0.7, 8, 0)
			k.cyl("mahogany", t + Vector3(0, 0.7, 0), 0.5, 0.5, 0.04, 20, 2)
			k.cyl("cloth_white", t + Vector3(0, 0.74, 0), 0.44, 0.44, 0.008, 20, 0)
			k.cyl("brass", t + Vector3(0.12, 0.75, 0), 0.05, 0.03, 0.22, 8, 0)
			k.cyl("warm", t + Vector3(0.12, 0.95, 0), 0.12, 0.06, 0.13, 10, 0)
			for e: float in [-0.75, 0.75]:
				_chair(t + Vector3(e, 0, -s * 0.1), -e)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.4, 1.4]:
			fac.add(DreamFacade.INWIN, Vector3(13.92, D + 1.5, s * 2.45 + e * 0.6), Vector3(-1, 0, 0), 1.0, 1.1, 0.5, DreamFacade.VARNISH, 0)
	# the end wall: a sideboard, a looking-glass, the clock
	k.box("mahogany", Vector3(3.45, D + 0.5, 0), Vector3(0.7, 0.95, 3.4), 2)
	k.box("limestone", Vector3(3.45, D + 0.99, 0), Vector3(0.76, 0.04, 3.5), 0)
	k.box("brass", Vector3(3.08, D + 1.65, 0), Vector3(0.04, 1.0, 2.0), 0)
	k.box("steel", Vector3(3.11, D + 1.65, 0), Vector3(0.03, 0.88, 1.88), 0)
	for i in 6:
		k.cyl("glass_green", Vector3(3.4, D + 1.01, -1.3 + i * 0.14), 0.04, 0.04, 0.2, 8, 0)
		k.cyl("glass_green", Vector3(3.4, D + 1.21, -1.3 + i * 0.14), 0.04, 0.014, 0.1, 8, 0)
	k.cyl("brass", Vector3(3.4, D + 1.01, 0.9), 0.18, 0.13, 0.3, 14, 0)
	k.lamps.append([Vector3(8.5, BOAT - 0.5, 0), Color(1.0, 0.8, 0.52), 8.0])

func _chair(p: Vector3, face: float) -> void:
	var s := signf(face)
	k.box("oak", p + Vector3(0, 0.44, 0), Vector3(0.42, 0.05, 0.42), 0)
	k.box("cloth_red", p + Vector3(0, 0.48, 0), Vector3(0.38, 0.05, 0.38), 0)
	for a: float in [-0.17, 0.17]:
		for b: float in [-0.17, 0.17]:
			k.cyl("oak", p + Vector3(a, 0, b), 0.018, 0.022, 0.44, 6, 0)
	for b: float in [-0.18, 0.18]:
		DreamFacade._rod(k, p + Vector3(-s * 0.19, 0.44, b), p + Vector3(-s * 0.25, 0.95, b), 0.018, "oak", 6)
	k.box("oak", p + Vector3(-s * 0.24, 0.88, 0), Vector3(0.03, 0.16, 0.4), 0)
	k.box("oak", p + Vector3(-s * 0.215, 0.66, 0), Vector3(0.025, 0.08, 0.36), 0)

func _names() -> void:
	for s: float in [-1.0, 1.0]:
		var a := hull_pt(0.7, D + 0.75, s)
		var b := hull_pt(0.84, D + 0.75, s)
		var d := b - a
		var yaw := -atan2(d.z, d.x) + (PI if s < 0.0 else 0.0)
		var out := Vector3(-d.z, 0, d.x).normalized() * (1.0 if -d.z * 0.0 + d.x * s > 0.0 else -1.0)
		var l := Dream.label(self, "CONSTANCE", hull_pt(0.77, D + 0.95, s) + out * 0.1, 110, Color(0.93, 0.86, 0.66), yaw)
		l.outline_size = 0
	var st := Dream.label(self, "CONSTANCE\nMERIDIAN", Vector3(-HALF_L - 0.1, D + 0.6, 0), 100, Color(0.93, 0.86, 0.66), -PI * 0.5)
	st.pixel_size = 0.0045
	st.outline_size = 0

func _smoke() -> void:
	smoke = CPUParticles3D.new()
	smoke.amount = 26
	smoke.lifetime = 9.0
	smoke.preprocess = 9.0
	smoke.direction = Vector3(-0.5, 1, 0.25)
	smoke.spread = 9.0
	smoke.initial_velocity_min = 1.3
	smoke.initial_velocity_max = 2.0
	smoke.gravity = Vector3(-0.32, 0.06, 0.16)
	smoke.scale_amount_min = 1.6
	smoke.scale_amount_max = 2.4
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.9))
	cv.max_value = 2.0
	smoke.scale_amount_curve = cv
	var gr := Gradient.new()
	gr.set_color(0, Color(0.16, 0.15, 0.15, 0.5))
	gr.set_color(1, Color(0.55, 0.54, 0.53, 0.0))
	smoke.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 0.75))
	g2.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g2
	m.albedo_texture = gt
	q.material = m
	smoke.mesh = q
	add_child(smoke)
	smoke.position = Vector3(-3.9, BOAT + 10.8, 0)

# ---------------------------------------------------------------- the sea: fine where you stand by it, coarser out
static var _sm: ShaderMaterial
static func sea_mat() -> ShaderMaterial:
	if _sm == null:
		_sm = ShaderMaterial.new()
		_sm.shader = load("res://scripts/sea.gdshader")
	return _sm

static func make_sea() -> MeshInstance3D:
	var X: Array = []
	var x := 0.0
	while x < 620.0:
		X.append(x)
		x += 1.6 if x < 70.0 else lerpf(1.6, 60.0, clampf((x - 70.0) / 400.0, 0.0, 1.0))
	var xs: Array = []
	for i in range(X.size() - 1, 0, -1):
		xs.append(-float(X[i]))
	xs.append_array(X)
	var zs: Array = []
	var z := 131.0
	while z < 720.0:
		zs.append(z)
		z += 1.4 if z > 148.0 and z < 200.0 else (6.0 if z < 148.0 else lerpf(1.4, 60.0, clampf((z - 200.0) / 380.0, 0.0, 1.0)))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	for zz: float in zs:
		for xx: float in xs:
			v.append(Vector3(xx, 0, zz))
			n.append(Vector3.UP)
	var W := xs.size()
	for j in zs.size() - 1:
		for i in W - 1:
			var a := j * W + i
			ix.append_array(PackedInt32Array([a, a + 1, a + W + 1, a, a + W + 1, a + W]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	mi.mesh = m
	mi.material_override = sea_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(4000, -0.7, 0)
	mi.extra_cull_margin = 4.0
	return mi
