# What each of the town's rooms is for (build 109). Walked through as a critic would, all twenty-one were one room: the same
# paper, the same plank ceiling, some furniture round the edge and forty square metres of bare boards in the middle. A saloon
# had no bar, a gunsmith no guns, a sheriff nowhere to put anybody. This puts in what the business needs, before Furnish
# sets the loose furniture round it; the walls, floor and ceiling to match are room.gdshader's (`style`).
# Every room's the same shape: (0, 0) its middle, the street door at +z, a wall across at z = P with a doorway in it, a back
# room behind. The way through (|x| < 1.4) is left alone, and so are the people, the points and what the old map stood there.
class_name CellFit
extends RefCounted

const DARK := "mahogany"
# how each is finished: 0 papered, 1 bunker, 2 workshop tin, 3 clinic, 4 saloon, 5 hall, 6 the mall, 7 radio
const STYLE := {0: 5, 1: 4, 2: 0, 3: 3, 4: 2, 5: 7, 6: 1, 7: 5, 8: 4, 9: 0, 10: 2, 11: 3, 12: 1, 13: 2, 14: 2, 15: 7, 16: 6, 17: 5, 18: 2, 19: 4, 20: 3}

var f: Furnish
var k: Frontier.Kit
var t: Frontier.Kit
var n: Node3D
var o: Vector3
var hx: float
var hz: float
var P: float
var rng := RandomNumberGenerator.new()
var solids: Array = []
var people: Array = []
var fixed: Array = []        # [middle, half] in the room's own frame, for the tests
var refused: Array = []

static func fit(fu: Furnish, C: Dictionary) -> CellFit:
	var c := CellFit.new()
	c._go(fu, C)
	return c

func _go(fu: Furnish, C: Dictionary) -> void:
	f = fu
	o = Vector3(float(C.ox), f.fy, float(C.oz))
	hx = float(C.W2) * 0.5 - 0.22
	hz = float(C.D2) * 0.5 - 0.12
	P = -float(C.D2) * 0.16 + 0.05
	rng.seed = hash("fit%d" % int(C.i))
	k = Frontier.Kit.new()
	t = k.trim()
	t.reach = 26.0
	n = Node3D.new()
	n.name = "Fittings"
	for s in Game.region.get("solids", []):
		if float(s[4]) <= -900.0 or absf((float(s[0]) + float(s[1])) * 0.5 - o.x) > hx + 1.0 or absf((float(s[2]) + float(s[3])) * 0.5 - o.z) > hz + 1.0:
			continue
		if float(s[5]) - float(s[4]) > 2.4:
			if absf(float(s[2]) - o.z - P) < 0.8 and float(s[1]) - float(s[0]) > 2.0:
				P = (float(s[2]) + float(s[3])) * 0.5 - o.z
			continue
		solids.append(Rect2(float(s[0]) - o.x, float(s[2]) - o.z, float(s[1]) - float(s[0]), float(s[3]) - float(s[2])))
	for q in Game.region.get("npcs", []) + Game.W.get("npcs", []) + Game.W.get("points", []) + Game.W.get("chests", []) + Game.W.get("terminals", []) + Game.W.get("benches", []):
		people.append(Vector2(float(q.x) - o.x, float(q.z) - o.z))
	match int(C.i):
		0: _sheriff()
		1, 8, 19: _saloon(int(C.i))
		2: _store("", ["maroon", "navy", "green_paint", "cream", "ochre"])
		9: _salt()
		18: _scrap()
		20: _store("DRUGS & SODA", ["glass_green", "enam_brown", "enam_navy", "cream"])
		3, 11: _clinic()
		4: _guns()
		10: _garage()
		5: _relay()
		15: _radio()
		6: _lab()
		7, 17: _hall(int(C.i) == 7)
		12: _armory()
		13: _quarry()
		16: _mall()
	_hang()
	_stacked()
	f.root.add_child(n)
	n.position = o
	k.commit(n)
	if OS.has_environment("CELLFIT"):
		print("CELLFIT %d %s P %.2f hx %.2f hz %.2f: %d in, %d refused\n   %s" % [int(C.i), C.sign, P, hx, hz, fixed.size(), refused.size(), "\n   ".join(refused)])

# ---------------------------------------------------------------- finding room
# a piece w by d about (x, z): is it clear of the way through, of people and of what's standing there? If so it's taken
func room(x: float, z: float, w: float, d: float, top := 1.0, lane := true, near := 0.75) -> bool:
	var r := Rect2(x - w * 0.5, z - d * 0.5, w, d)
	var bad := ""
	if r.position.x < -hx - 0.05 or r.end.x > hx + 0.05 or r.position.y < -hz - 0.05 or r.end.y > hz + 0.05:
		bad = "outside"
	elif lane and r.intersects(Rect2(-1.35, P - 2.2, 2.7, hz - P + 2.3)):
		bad = "the way through"
	elif r.intersects(Rect2(-hx, P - 0.12, hx * 2.0, 0.24)):
		bad = "the wall"
	else:
		for s: Rect2 in solids:
			if s.intersects(r):
				bad = "an old piece"
		for p: Vector2 in people:
			if near >= 0.0 and r.grow(near).has_point(p):
				bad = "somebody"
		for e in fixed:
			if Rect2(e[0] - e[1], e[1] * 2.0).grow(-0.02).intersects(r):
				bad = "another"
	if bad != "":
		refused.append("%.1fx%.1f at %.1f,%.1f: %s" % [w, d, x, z, bad])
		return false
	fixed.append([Vector2(x, z), Vector2(w, d) * 0.5])
	var wc := Vector2(o.x + x, o.z + z)
	f.taken.append(Rect2(wc - Vector2(w, d) * 0.5, Vector2(w, d)))
	f.obbs.append([wc, Vector2(w, d) * 0.5, 0.0, f.fy, f.fy + top, n, "fitting"])
	if top > 1.15:
		f.tall.append(Rect2(wc - Vector2(w, d) * 0.5, Vector2(w, d)))
	f.fixed.append(Rect2(wc - Vector2(w, d) * 0.5, Vector2(w, d)))
	return true

var stacks := {}             # what's been scanned, by which stack of it: [Transform3D]
func scan(id: String, p: Vector3, yaw := 0.0, sc := 1.0) -> void:
	var key := [id, Vector2i(int(floor(p.x / 2.5)), int(floor(p.z / 2.5)))]
	if not stacks.has(key):
		stacks[key] = []
	stacks[key].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * sc), p))

func _stacked() -> void:
	for key in stacks:
		var one := id_single(key[0])
		var g: GeometryInstance3D
		if stacks[key].size() == 1:
			var mi := one
			mi.transform = stacks[key][0]
			g = mi
		else:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = one.mesh
			mm.instance_count = stacks[key].size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, stacks[key][i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = one.material_override
			one.free()
			g = mmi
		g.visibility_range_end = 40.0
		n.add_child(g)

# a single piece keeps the simpler shapes it was brought in with
func id_single(id: String) -> MeshInstance3D:
	if id in ["case_army", "case_wood", "old_tyre", "small_oil_can_01"]:
		return Scans.whole(id, {"grime": 0.45, "dust": 0.45} if id.begins_with("case") else {})
	var mi := MeshInstance3D.new()
	mi.mesh = Scans.bake(id)
	return mi

func put(id: String, p: Vector3, b := Basis()) -> void:
	k.items.append([id, Transform3D(b, p)])

func rod(kit: Frontier.Kit, a: Vector3, b: Vector3, r: float, m: String, seg := 6) -> void:
	DreamFacade._rod(kit, a, b, r, m, seg)

func glow(p: Vector3, c := Color(1.0, 0.78, 0.5), r := 6.0) -> void:
	k.lamps.append([p, c, r])

# ---------------------------------------------------------------- shared pieces
func bottle(p: Vector3, m: String, h := 0.3) -> void:
	t.lathe(p, Basis(), [[0.038, 0.0, m], [0.04, h * 0.55, m], [0.014, h * 0.78, m], [0.016, h, m], [0.0, h, m]], 7)
func glass(p: Vector3) -> void:
	t.lathe(p, Basis(), [[0.0, 0.004, "enam_brown"], [0.028, 0.004, "enam_brown"], [0.034, 0.07, "enam_brown"], [0.036, 0.1, "cream"], [0.0, 0.098, "cream"]], 7)
func plate(p: Vector3) -> void:
	t.lathe(p, Basis(), [[0.05, 0.0, "enam_cream"], [0.12, 0.018, "enam_cream"], [0.11, 0.02, "enam_cream"], [0.0, 0.01, "enam_cream"]], 12)

func table_round(x: float, z: float, r := 0.55, seats := 4, cards := false) -> void:
	if not room(x, z, r * 2.0 + 1.0, r * 2.0 + 1.0, 0.95):
		return
	var p := Vector3(x, 0, z)
	k.lathe(p, Basis(), [[0.3, 0.0, DARK], [0.28, 0.05, DARK], [0.06, 0.1, DARK], [0.05, 0.68, DARK], [0.2, 0.72, DARK], [r, 0.725, "plank_dk"], [r, 0.765, "plank_dk"], [0.0, 0.765, "plank_dk"]], 18)
	k.shape(p + Vector3(0, 0.38, 0), Vector3(r * 1.5, 0.76, r * 1.5))
	if cards:
		k.lathe(p + Vector3(0, 0.766, 0), Basis(), [[r * 0.86, 0.0, "enam_green"], [r * 0.86, 0.004, "enam_green"], [0.0, 0.004, "enam_green"]], 18)
	var a0 := rng.randf() * TAU
	for i in seats:
		var a := a0 + i * TAU / seats + rng.randf_range(-0.15, 0.15)
		var out := r + rng.randf_range(0.16, 0.32)
		DreamFit.chair(k, p + Vector3(sin(a) * out, 0, cos(a) * out), a + PI + rng.randf_range(-0.3, 0.3), ["cloth_red", "hide", "plank_dk"][rng.randi() % 3])
		var g := p + Vector3(sin(a + 0.25) * r * 0.62, 0.77, cos(a + 0.25) * r * 0.62)
		if rng.randf() < 0.75:
			glass(g)
		if cards:
			for c in 3:
				t.box("cream" if c < 2 else "maroon", p + Vector3(sin(a - 0.1 + c * 0.09) * r * 0.55, 0.773 + c * 0.002, cos(a - 0.1 + c * 0.09) * r * 0.55), Vector3(0.06, 0.002, 0.09), 0, Basis(Vector3.UP, a + c * 0.2))
		elif rng.randf() < 0.4:
			plate(p + Vector3(sin(a) * r * 0.55, 0.767, cos(a) * r * 0.55))
	bottle(p + Vector3(0.06, 0.767, -0.03), ["glass_green", "enam_brown"][rng.randi() % 2])
	if cards:
		for i in 9:
			t.cyl(["cloth_red", "cream", "navy"][i % 3], p + Vector3(rng.randf_range(-0.12, 0.12), 0.77, rng.randf_range(-0.12, 0.12)), 0.018, 0.018, 0.004 * (1 + rng.randi() % 5), 8, 0)
	else:
		t.lathe(p + Vector3(-0.12, 0.767, 0.08), Basis(), [[0.045, 0.0, "enam_brown"], [0.05, 0.05, "enam_brown"], [0.04, 0.055, "cream"], [0.0, 0.05, "cream"]], 9)

func stool(x: float, z: float) -> void:
	k.cyl("metal_dk", Vector3(x, 0, z), 0.17, 0.15, 0.025, 12, 0)
	k.cyl("metal", Vector3(x, 0.02, z), 0.026, 0.026, 0.68, 8, 0)
	k.lathe(Vector3(x, 0.7, z), Basis(), [[0.15, 0.0, "metal"], [0.17, 0.02, "cloth_red"], [0.175, 0.055, "cloth_red"], [0.14, 0.08, "cloth_red"], [0.0, 0.085, "cloth_red"]], 14)

# a plain wooden shelf unit against the wall behind (facing +z unless turned), w long, stocked
func shelves(x: float, z: float, w: float, h: float, trade: String, pal: Array, yaw := 0.0, m := "plank_dk", d := 0.42, taken := true) -> bool:
	var sideways := absf(sin(yaw)) > 0.5
	if taken and not room(x, z, d if sideways else w, w if sideways else d, h):
		return false
	var b := Basis(Vector3.UP, yaw)
	var p := Vector3(x, 0, z)
	var lv := maxi(2, int(h / 0.48))
	var cn := maxi(1, int(roundf(w / 1.25)))
	for i in cn + 1:
		for s: float in [-1.0, 1.0]:
			k.box(m, p + b * Vector3(-w * 0.5 + i * w / cn, h * 0.5, s * (d * 0.5 - 0.03)), Vector3(0.05, h, 0.05), 0, b)
	for j in lv:
		var y := 0.16 + j * (h - 0.2) / (lv - 1) * (1.0 if lv > 1 else 0.0)
		k.box(m, p + b * Vector3(0, y, 0), Vector3(w, 0.035, d), 0, b)
		if j < lv - 1 or h < 1.7:
			DreamFit.shelf(t, trade, pal, p + b * Vector3(0, y + 0.018, 0.02), w - 0.12, b * Vector3(0, 0, 1), rng)
	k.box(m, p + b * Vector3(0, h * 0.5, -d * 0.5 + 0.02), Vector3(w, 0.05, 0.02), 0, b)
	k.shape(p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), b)
	return true

func crate(p: Vector3, s: float, yaw := 0.0) -> void:
	scan("case_wood" if rng.randf() < 0.5 else "wooden_crate_02", p, yaw, s)

func desk(x: float, z: float, yaw := 0.0, w := 1.6) -> bool:
	if not room(x, z, w + 0.2, 1.7, 1.1):
		return false
	var b := Basis(Vector3.UP, yaw)
	var p := Vector3(x, 0, z)
	k.box("oak", p + Vector3(0, 0.755, 0), Vector3(w, 0.05, 0.8), 0, b)
	for s: float in [-1.0, 1.0]:
		k.box(DARK, p + b * Vector3(s * (w * 0.5 - 0.22), 0.37, 0), Vector3(0.4, 0.72, 0.7), 0, b)
		for q in 3:
			t.box("oak", p + b * Vector3(s * (w * 0.5 - 0.22), 0.16 + q * 0.21, -0.355), Vector3(0.34, 0.18, 0.02), 0, b)
			t.box("brass", p + b * Vector3(s * (w * 0.5 - 0.22), 0.17 + q * 0.21, -0.37), Vector3(0.09, 0.02, 0.02), 0, b)
	k.box(DARK, p + b * Vector3(0, 0.45, 0.32), Vector3(w - 0.5, 0.5, 0.03), 0, b)
	k.shape(p + Vector3(0, 0.39, 0), Vector3(w, 0.78, 0.8), b)
	t.box("enam_green", p + b * Vector3(0, 0.783, -0.08), Vector3(0.62, 0.006, 0.42), 0, b)
	for i in 6:
		t.box("cream", p + b * Vector3(rng.randf_range(-w * 0.4, w * 0.4), 0.785 + i * 0.002, rng.randf_range(-0.28, 0.25)), Vector3(0.2, 0.002, 0.28), 0, b * Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)))
	# a lamp with a green shade
	var l := p + b * Vector3(w * 0.36, 0.78, 0.18)
	t.cyl("brass", l, 0.08, 0.07, 0.02, 12, 0)
	rod(t, l, l + Vector3(0, 0.3, 0), 0.01, "brass")
	t.box("enam_green", l + b * Vector3(-0.08, 0.33, 0), Vector3(0.28, 0.07, 0.13), 0, b)
	t.box("warm", l + b * Vector3(-0.08, 0.295, 0), Vector3(0.22, 0.012, 0.08), 0, b)
	DreamFit.chair(k, p + b * Vector3(0.05, 0, -0.62), yaw, "hide")
	return true

func bench(x: float, z: float, yaw := 0.0, w := 1.7) -> bool:
	var side := absf(sin(yaw)) > 0.5
	if not room(x, z, 0.5 if side else w, w if side else 0.5, 0.9):
		return false
	var b := Basis(Vector3.UP, yaw)
	var p := Vector3(x, 0, z)
	for q in 3:
		k.box("plank", p + b * Vector3(0, 0.44, -0.14 + q * 0.14), Vector3(w, 0.035, 0.12), 0, b)
	for q in 2:
		k.box("plank", p + b * Vector3(0, 0.62 + q * 0.17, -0.23), Vector3(w, 0.12, 0.03), 0, b)
	for s: float in [-1.0, 1.0]:
		k.box(DARK, p + b * Vector3(s * (w * 0.5 - 0.12), 0.22, 0), Vector3(0.06, 0.44, 0.42), 0, b)
		k.box(DARK, p + b * Vector3(s * (w * 0.5 - 0.12), 0.65, -0.21), Vector3(0.06, 0.44, 0.05), 0, b)
	k.shape(p + Vector3(0, 0.3, 0), Vector3(w, 0.6, 0.46), b)
	return true

func paper(p: Vector3, nn: Vector3, w: float, h: float) -> void:
	k.fronts().add(ValleyDress.PAPER, p, nn, w, h, rng.randf())

# lettering on a board of its own
func board(text: String, p: Vector3, w: float, style: String, yaw := 0.0) -> void:
	Signs.board(n, text, p, w, style, hash(text), yaw)

func locker_row(x: float, z: float, cnt: int, yaw := 0.0, m := "door_steel") -> bool:
	var side := absf(sin(yaw)) > 0.5
	var w := cnt * 0.42
	if not room(x, z, 0.5 if side else w, w if side else 0.5, 1.95):
		return false
	var b := Basis(Vector3.UP, yaw)
	var p := Vector3(x, 0, z)
	k.box(m, p + Vector3(0, 0.97, 0), Vector3(w, 1.86, 0.46), 0, b)
	k.shape(p + Vector3(0, 0.97, 0), Vector3(w, 1.94, 0.48), b)
	for i in cnt:
		var q := -w * 0.5 + (i + 0.5) * 0.42
		var open := rng.randf() < 0.2
		k.box(m, p + b * Vector3(q - (0.18 if open else 0.0), 0.98, 0.24 + (0.17 if open else 0.0)), Vector3(0.39, 1.8, 0.02), 0, b * Basis(Vector3.UP, -1.2 if open else 0.0))
		if open:
			k.box("dark", p + b * Vector3(q, 0.98, 0.232), Vector3(0.36, 1.76, 0.004), 0, b)
			continue
		for s in 4:
			t.box("dark", p + b * Vector3(q, 1.62 + s * 0.045, 0.252), Vector3(0.2, 0.012, 0.004), 0, b)
		t.box("metal", p + b * Vector3(q + 0.13, 1.0, 0.262), Vector3(0.025, 0.12, 0.02), 0, b)
	return true

# ---------------------------------------------------------------- the saloons
func _saloon(i: int) -> void:
	# the bar, across the wall by the way through: bottles and a glass behind it, taps, a rail for your boots, stools
	var x0 := 2.42              # clear of the sign over the doorway
	var x1 := minf(hx - 1.3, 8.6)
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var zb := P + 0.3
	room(cx, P + 0.4, w, 0.5, 3.0, false)
	room(cx, P + 2.0, w, 0.85, 1.2, false)
	k.box(DARK, Vector3(cx, 0.55, P + 2.0), Vector3(w, 1.02, 0.56), 2)
	k.box("oak", Vector3(cx, 1.09, P + 2.04), Vector3(w + 0.14, 0.06, 0.78), 0)
	k.box(DARK, Vector3(cx, 0.09, P + 2.02), Vector3(w + 0.04, 0.18, 0.62), 0)
	var pn := int(w / 0.95)
	for q in pn:
		var x := x0 + (q + 0.5) * w / pn
		for e in [[0.0, 0.29, w / pn - 0.2, 0.045], [0.0, -0.29, w / pn - 0.2, 0.045], [w / pn * 0.5 - 0.12, 0.0, 0.045, 0.62], [-(w / pn * 0.5 - 0.12), 0.0, 0.045, 0.62]]:
			k.box("oak", Vector3(x + float(e[0]), 0.58 + float(e[1]), P + 2.295), Vector3(e[2], e[3], 0.03), 0)
	rod(k, Vector3(x0, 0.2, P + 2.46), Vector3(x1, 0.2, P + 2.46), 0.025, "brass", 8)
	for q in pn + 1:
		rod(t, Vector3(x0 + q * w / pn, 0.2, P + 2.46), Vector3(x0 + q * w / pn, 0.14, P + 2.3), 0.016, "brass")
	var sn := int(w / 0.95)
	for q in sn:
		if rng.randf() < 0.88:
			stool(x0 + (q + 0.5) * w / sn + rng.randf_range(-0.08, 0.08), P + 2.86 + rng.randf_range(-0.05, 0.12))
	room(cx, P + 2.86, w, 0.5, 0.8, false)
	# behind it
	k.box(DARK, Vector3(cx, 0.5, zb), Vector3(w, 0.96, 0.4), 2)
	k.box("oak", Vector3(cx, 1.0, zb + 0.01), Vector3(w + 0.06, 0.05, 0.46), 0)
	k.box(DARK, Vector3(cx, 2.95, zb), Vector3(w + 0.16, 0.16, 0.44), 0)
	k.box(DARK, Vector3(cx, 2.82, zb - 0.02), Vector3(w + 0.04, 0.1, 0.36), 0)
	for q in 4:
		k.box(DARK, Vector3(x0 + 0.06 + q * (w - 0.12) / 3.0, 1.9, zb), Vector3(0.12, 1.8, 0.32), 0)
	for q in 3:
		var bx := x0 + 0.06 + (q + 0.5) * (w - 0.12) / 3.0
		var bw := (w - 0.12) / 3.0 - 0.14
		if q == 1:
			k.box("metal", Vector3(bx, 1.9, zb - 0.13), Vector3(bw, 1.62, 0.02), 0)
			for s in 9:
				bottle(Vector3(bx - bw * 0.42 + s * bw * 0.105, 1.028, zb + 0.06), ["glass_green", "enam_brown", "enam_navy", "enam_red"][rng.randi() % 4], rng.randf_range(0.24, 0.34))
		else:
			k.box(DARK, Vector3(bx, 1.9, zb - 0.15), Vector3(bw, 1.7, 0.02), 0)
			for sy: float in [1.028, 1.45, 1.86, 2.27]:
				if sy > 1.1:
					k.box("oak", Vector3(bx, sy - 0.018, zb), Vector3(bw, 0.028, 0.28), 0)
				var bn := int(bw / 0.13)
				for s in bn:
					if rng.randf() < 0.8:
						bottle(Vector3(bx - bw * 0.5 + (s + 0.5) * bw / bn, sy, zb + rng.randf_range(-0.05, 0.06)), ["glass_green", "enam_brown", "enam_navy", "enam_red", "cream", "enam_brown"][rng.randi() % 6], rng.randf_range(0.22, 0.33))
	# on the bar
	for q in 3:
		var x := cx - 0.25 + q * 0.25
		t.cyl("brass", Vector3(x, 1.12, P + 1.86), 0.03, 0.025, 0.24, 8, 0)
		rod(t, Vector3(x, 1.33, P + 1.86), Vector3(x, 1.31, P + 2.0), 0.013, "brass")
		t.box(["enam_red", "enam_green", "enam_navy"][q], Vector3(x, 1.46, P + 1.86), Vector3(0.05, 0.16, 0.04), 0)
	for q in 7:
		glass(Vector3(rng.randf_range(x0 + 0.3, x1 - 0.3), 1.12, P + rng.randf_range(1.85, 2.2)))
	bottle(Vector3(x0 + 0.5, 1.12, P + 2.05), "enam_brown")
	t.lathe(Vector3(x1 - 0.5, 1.12, P + 2.0), Basis(), [[0.09, 0.0, "enam_cream"], [0.1, 0.16, "enam_cream"], [0.1, 0.2, "brass"], [0.0, 0.2, "brass"]], 10)
	for q in 3:
		var lx := x0 + (q + 0.5) * w / 3.0
		rod(t, Vector3(lx, 3.85, P + 2.0), Vector3(lx, 2.55, P + 2.0), 0.008, "metal_dk")
		k.lathe(Vector3(lx, 2.3, P + 2.0), Basis(), [[0.17, 0.0, "enam_green"], [0.15, 0.07, "enam_green"], [0.05, 0.22, "brass"], [0.0, 0.26, "brass"]], 12)
		k.cyl("warm", Vector3(lx, 2.29, P + 2.0), 0.05, 0.05, 0.06, 9, 0)
	glow(Vector3(cx, 2.2, P + 1.7), Color(1.0, 0.72, 0.42), 6.5)
	# tables
	var cols: Array = [-hx * 0.5, hx * 0.56] if hx < 9.0 else [-hx * 0.72, -hx * 0.4, hx * 0.36, hx * 0.7]
	var card := false
	for x: float in cols:
		var z := P + (3.2 if x < 0.0 else 5.3)
		while z < hz - 1.3:
			table_round(x + rng.randf_range(-0.25, 0.25), z + rng.randf_range(-0.15, 0.15), 0.55, 3 + rng.randi() % 2, not card and x < 0.0)
			card = true
			z += 2.45
	# a piano, its back to the street wall
	if room(-3.3, hz - 0.42, 1.7, 0.8, 1.3):
		DreamFit.piano(k, Vector3(-3.3, 0, hz - 0.45), PI, "plank_dk" if i == 19 else DARK)
		bottle(Vector3(-2.75, 1.28, hz - 0.36), "enam_brown")
	paper(Vector3(3.4, 1.7, hz - 0.02), Vector3(0, 0, -1), 1.4, 1.2)
	# the back: barrels racked on their sides, crates of empties, a long table
	var x := -hx + 1.2
	while x < hx - 1.0:
		if absf(x) > 1.5 and room(x, -hz + 0.62, 1.1, 1.0, 1.8):
			for r in 2:
				k.box("plank_dk", Vector3(x, 0.12 + r * 0.82, -hz + 0.62), Vector3(1.05, 0.1, 0.16), 0)
				var c := Vector3(x, 0.5 + r * 0.82, -hz + 0.18)
				k.lathe(c, Basis(Vector3.RIGHT, PI * 0.5), [[0.0, 0.0, "plank"], [0.29, 0.0, "plank"], [0.36, 0.3, "plank"], [0.37, 0.45, "plank"], [0.36, 0.6, "plank"], [0.29, 0.9, "plank"], [0.27, 0.88, "plank_dk"], [0.0, 0.88, "plank_dk"]], 14)
				for hh: float in [0.12, 0.32, 0.58, 0.78]:
					t.cyl("rust", c + Vector3(0, 0, hh), 0.355 if hh in [0.32, 0.58] else 0.325, 0.355 if hh in [0.32, 0.58] else 0.325, 0.04, 14, 0, Basis(Vector3.RIGHT, PI * 0.5))
				t.cyl("brass", c + Vector3(0, -0.2, 0.88), 0.018, 0.018, 0.1, 6, 0, Basis(Vector3.RIGHT, PI * 0.5))
			k.shape(Vector3(x, 0.85, -hz + 0.6), Vector3(1.0, 1.7, 0.95))
		x += 1.2
	for e in [[-hx + 2.4, (P - hz) * 0.5 + 0.3], [hx - 2.4, (P - hz) * 0.5 + 0.3]]:
		if hx > 8.0:
			table_round(e[0], e[1], 0.75, 5, true)

# ---------------------------------------------------------------- the shops
func _counter(trade: String, pal: Array, shotgun := false) -> void:
	var x0 := 2.42
	var x1 := minf(hx - 1.1, 7.6)
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	room(cx, P + 0.4, w, 0.5, 3.0, false)
	k.box("plank_dk", Vector3(cx, 1.45, P + 0.13), Vector3(w, 2.7, 0.03), 0)
	shelves(cx, P + 0.36, w, 2.7, trade, pal, 0.0, "plank_dk", 0.4, false)
	room(cx, P + 1.95, w, 0.8, 1.2, false)
	k.box("plank_v", Vector3(cx, 0.48, P + 1.95), Vector3(w, 0.92, 0.6), 2)
	k.box("plank", Vector3(cx, 0.965, P + 1.97), Vector3(w + 0.1, 0.05, 0.76), 0)
	for q in int(w / 0.8) + 1:
		k.box("plank_dk", Vector3(x0 + q * w / int(w / 0.8), 0.47, P + 2.26), Vector3(0.07, 0.94, 0.03), 0)
	# the till, a ledger, a bell, a jar of something
	var tp := Vector3(cx + 0.4, 0.99, P + 1.9)
	k.box("metal_dk", tp + Vector3(0, 0.11, 0), Vector3(0.42, 0.22, 0.4), 0)
	k.box("metal", tp + Vector3(0, 0.3, -0.06), Vector3(0.38, 0.22, 0.22), 0, Basis(Vector3.RIGHT, -0.25))
	t.box("cream", tp + Vector3(0, 0.45, -0.1), Vector3(0.22, 0.09, 0.03), 0)
	for q in 12:
		t.cyl("cream", tp + Vector3(-0.13 + (q % 4) * 0.085, 0.24 + (q / 4) * 0.05, 0.13 - (q / 4) * 0.05), 0.016, 0.016, 0.02, 7, 0)
	t.box("maroon", Vector3(x0 + 0.6, 1.01, P + 1.95), Vector3(0.34, 0.03, 0.26), 0, Basis(Vector3.UP, 0.2))
	t.lathe(Vector3(cx - 0.35, 0.99, P + 2.1), Basis(), [[0.05, 0.0, "brass"], [0.045, 0.03, "brass"], [0.0, 0.05, "brass"]], 10)
	t.lathe(Vector3(x1 - 0.4, 0.99, P + 1.95), Basis(), [[0.09, 0.0, "glass_green"], [0.1, 0.2, "glass_green"], [0.07, 0.25, "metal"], [0.0, 0.27, "metal"]], 10)
	if shotgun:
		gun("sawed_off", Vector3(x0 + 0.9, 1.02, P + 1.85), Basis(Vector3.UP, 1.9) * Basis(Vector3.BACK, PI * 0.5))
	glow(Vector3(cx, 2.6, P + 1.6), Color(1.0, 0.8, 0.55), 5.5)

func _store(trade: String, pal: Array) -> void:
	_counter(trade, pal)
	# double-sided shelving down both sides of the floor
	for sx: float in [-1.0, 1.0]:
		var x := sx * hx * 0.52
		var z := P + (2.6 if sx < 0.0 else 4.2)
		while z < hz - 1.7:
			if room(x, z + 0.0, 0.95, 1.9, 1.5):
				shelves(x - 0.22, z, 1.85, 1.5, trade, pal, -PI * 0.5, "plank_dk", 0.4, false)
				shelves(x + 0.22, z, 1.85, 1.5, trade, pal, PI * 0.5, "plank_dk", 0.4, false)
				k.box("plank", Vector3(x, 1.52, z), Vector3(0.92, 0.03, 1.95), 0)
				for q in 3:
					put(["canned_beans", "cram", "purified_water", "jerky", "coffee_tin", "stew"][rng.randi() % 6], Vector3(x + rng.randf_range(-0.25, 0.25), 1.54, z - 0.6 + q * 0.6), rng_b())
			z += 2.7
	_sacks(-hx + 0.7, hz - 0.65)
	_stock()
	paper(Vector3(2.6, 1.6, hz - 0.02), Vector3(0, 0, -1), 1.2, 1.1)

func rng_b() -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU)

# a filled sack lying on its side, its neck tied
func sack(p: Vector3, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1, 0.42, 1)) * Basis(Vector3.BACK, -PI * 0.5)
	k.lathe(p + Vector3(0, 0.075, 0) - Basis(Vector3.UP, yaw) * Vector3(0.31, 0, 0), b, [[0.0, 0.0, "cloth_white"], [0.13, 0.015, "cloth_white"], [0.185, 0.1, "cloth_white"], [0.2, 0.28, "cloth_white"], [0.18, 0.47, "cloth_white"], [0.09, 0.55, "cloth_white"], [0.04, 0.57, "plank_dk"], [0.07, 0.62, "cloth_white"], [0.0, 0.625, "cloth_white"]], 10)

func _sacks(x: float, z: float, cnt := 7) -> void:
	if not room(x, z, 1.2, 1.0, 0.8):
		return
	for q in cnt:
		sack(Vector3(x + rng.randf_range(-0.2, 0.2), 0.02 + (q / 2) * 0.13, z + (0.2 if q % 2 == 0 else -0.2)), rng.randf_range(-0.2, 0.2))
	k.shape(Vector3(x, 0.3, z), Vector3(1.0, 0.6, 0.9))

# a stockroom: racking along the back, crates stacked on the floor
func _stock() -> void:
	var x := -hx + 1.7
	while x < hx - 1.2:
		if room(x, -hz + 0.42, 2.0, 0.72, 2.3):
			for s: float in [-0.97, 0.97]:
				for d: float in [-0.3, 0.3]:
					k.box("girder", Vector3(x + s, 1.15, -hz + 0.42 + d), Vector3(0.06, 2.3, 0.06), 0)
			for j in 3:
				var y := 0.25 + j * 0.85
				k.box("plank", Vector3(x, y, -hz + 0.42), Vector3(1.96, 0.04, 0.66), 0)
				for q in 3:
					var r := rng.randf()
					var p := Vector3(x - 0.62 + q * 0.62, y + 0.02, -hz + 0.42)
					if r < 0.5:
						k.box(["mattress", "hide", "cream"][rng.randi() % 3], p + Vector3(0, 0.18, 0), Vector3(0.46, 0.36, 0.42), 0, Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)))
						t.box("plank_dk", p + Vector3(0, 0.36, 0), Vector3(0.07, 0.006, 0.42), 0)
					elif r < 0.75:
						k.cyl(["tin", "tin_teal", "rust"][rng.randi() % 3], p, 0.18, 0.18, 0.42, 12, 0)
					else:
						DreamFit.good(t, "", ["maroon", "navy", "ochre"][rng.randi() % 3], p, 0.45, 0.36, rng, Vector3(0, 0, 1))
			k.shape(Vector3(x, 1.15, -hz + 0.42), Vector3(2.0, 2.3, 0.68))
		x += 2.25
	for e in [[-hx * 0.5, P - 1.1], [hx * 0.52, P - 1.1]]:
		if room(e[0], e[1], 1.5, 1.2, 1.3):
			crate(Vector3(e[0] - 0.32, 0, e[1]), 1.0, 0.1)
			crate(Vector3(e[0] + 0.42, 0, e[1] + 0.05), 0.9, -0.2)
			k.shape(Vector3(e[0], 0.35, e[1]), Vector3(1.4, 0.7, 0.9))

func _salt() -> void:
	_counter("", ["cream", "enam_white", "navy"])
	# salt in heaps behind boards, sacks of it on pallets, the beam scale it's sold by
	for e in [[-hx * 0.52, 2.1], [-hx * 0.52, 5.0]]:
		var x: float = e[0]
		var z: float = e[1]
		if room(x, z, 2.6, 2.1, 1.0):
			for s: float in [-1.0, 1.0]:
				k.box("plank", Vector3(x, 0.35, z + s * 1.0), Vector3(2.5, 0.7, 0.05), 0)
				k.box("plank", Vector3(x + s * 1.22, 0.35, z), Vector3(0.05, 0.7, 2.0), 0)
				for c: float in [-1.0, 1.0]:
					k.box("plank_dk", Vector3(x + s * 1.24, 0.4, z + c * 1.02), Vector3(0.1, 0.8, 0.1), 0)
			k.lathe(Vector3(x, 0.05, z), Basis(), [[1.18, 0.4, "salt"], [0.95, 0.56, "salt"], [0.6, 0.82, "salt"], [0.25, 1.02, "salt"], [0.0, 1.06, "salt"]], 16)
			k.box("salt", Vector3(x, 0.24, z), Vector3(2.4, 0.44, 1.92), 0)
			k.shape(Vector3(x, 0.45, z), Vector3(2.5, 0.9, 2.05))
	for z: float in [P + 4.3, P + 6.6]:
		var x := hx * 0.55
		if room(x, z, 1.5, 1.3, 1.0):
			for q in 4:
				k.box("plank_dk", Vector3(x, 0.11, z - 0.45 + q * 0.3), Vector3(1.3, 0.03, 0.14), 0)
			for q in 3:
				k.box("plank_dk", Vector3(x - 0.55 + q * 0.55, 0.05, z), Vector3(0.09, 0.09, 1.1), 0)
			for q in 10:
				sack(Vector3(x + (-0.33 if q % 2 == 0 else 0.33), 0.13 + (q / 4) * 0.13, z + (-0.27 if (q / 2) % 2 == 0 else 0.27)), rng.randf_range(-0.08, 0.08))
			k.shape(Vector3(x, 0.35, z), Vector3(1.4, 0.7, 1.2))
	if room(2.4, hz - 1.0, 1.1, 0.9, 1.7):
		var p := Vector3(2.4, 0, hz - 1.0)
		k.box("metal_dk", p + Vector3(0, 0.08, 0), Vector3(0.8, 0.14, 0.6), 2)
		k.box("metal", p + Vector3(0, 0.165, 0.03), Vector3(0.7, 0.02, 0.5), 0)
		k.box("metal_dk", p + Vector3(0, 0.75, -0.24), Vector3(0.12, 1.3, 0.1), 0)
		k.box("brass", p + Vector3(0, 1.36, -0.24), Vector3(0.8, 0.05, 0.03), 0)
		k.cyl("metal_dk", p + Vector3(0.2, 1.24, -0.24), 0.04, 0.04, 0.1, 8, 0)
	_stock()

func _scrap() -> void:
	_counter("", ["rust", "metal_dk", "tin_teal", "maroon"], true)
	# heaps of it: sheets, wheels, pipe, whatever came in; bins of small parts; tyres
	for e in [[-hx * 0.55, 2.3, 2.4, 2.2], [hx * 0.55, 3.6, 2.6, 2.0]]:
		if room(e[0], e[1], e[2], e[3], 1.2):
			var c := Vector2(e[0], e[1])
			var rx := float(e[2]) * 0.46
			var rz := float(e[3]) * 0.46
			k.lathe(Vector3(c.x, 0, c.y), Basis.from_scale(Vector3(rx, 1, rz)), [[1.0, 0.0, "rust"], [0.86, 0.16, "rust"], [0.6, 0.42, "metal_dk"], [0.3, 0.68, "rust"], [0.0, 0.76, "rust"]], 13)
			for q in 58:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * 0.95
				var y := 0.78 * (1.0 - r * r * 0.35 - r * 0.62) + 0.02
				var out := Vector3(cos(a) / rx, 0, sin(a) / rz).normalized()
				var lie := Basis(Vector3.UP.cross(out).normalized(), 0.62 * smoothstep(0.0, 0.35, r)) * Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3))
				var p := Vector3(c.x + cos(a) * r * rx, y, c.y + sin(a) * r * rz)
				var m: String = ["rust", "metal_dk", "tin", "tin_red", "girder", "tin_teal", "metal"][rng.randi() % 7]
				match rng.randi() % 5:
					0, 1:
						k.box(m, p, Vector3(rng.randf_range(0.3, 0.75), rng.randf_range(0.015, 0.04), rng.randf_range(0.2, 0.5)), 0, lie)
					2:
						k.box(m, p, Vector3(rng.randf_range(0.15, 0.34), rng.randf_range(0.1, 0.24), rng.randf_range(0.15, 0.3)), 0, lie)
					3:
						rod(k, p - lie.x * 0.4, p + lie.x * rng.randf_range(0.2, 0.55) + Vector3(0, 0.05, 0), rng.randf_range(0.015, 0.04), m, 7)
					4:
						k.cyl(m, p - lie.y * 0.04, 0.17, 0.17, 0.07, 12, 0, lie)
						k.cyl("dark", p + lie.y * 0.031, 0.07, 0.07, 0.004, 9, 0, lie)
			k.shape(Vector3(c.x, 0.3, c.y), Vector3(float(e[2]) * 0.8, 0.6, float(e[3]) * 0.8))
	_tyres(-hx + 0.75, hz - 0.7)
	_bins(hx * 0.45, hz - 0.45)
	_stock()

func _tyres(x: float, z: float) -> void:
	if not room(x, z, 0.8, 0.8, 1.1):
		return
	for q in 4 + rng.randi() % 2:
		scan("old_tyre", Vector3(x + rng.randf_range(-0.05, 0.05), q * 0.2, z + rng.randf_range(-0.05, 0.05)), rng.randf() * TAU)
	k.shape(Vector3(x, 0.5, z), Vector3(0.7, 1.0, 0.7))

func _bins(x: float, z: float) -> void:
	if not room(x, z, 2.4, 0.5, 1.9):
		return
	k.box("metal_dk", Vector3(x, 0.95, z + 0.2), Vector3(2.4, 1.9, 0.04), 0)
	for j in 5:
		for i in 7:
			var p := Vector3(x - 1.02 + i * 0.34, 0.28 + j * 0.35, z + 0.02)
			k.box(["enam_red", "enam_navy", "ochre", "green_paint"][(i * 3 + j) % 4], p, Vector3(0.3, 0.2, 0.32), 0, Basis(Vector3.RIGHT, 0.12))
			t.box("dark", p + Vector3(0, 0.1, -0.02), Vector3(0.26, 0.012, 0.24), 0, Basis(Vector3.RIGHT, 0.12))
			for q in 3:
				t.box(["metal", "brass", "rust"][q], p + Vector3(rng.randf_range(-0.1, 0.1), 0.12, rng.randf_range(-0.1, 0.06)), Vector3(0.07, 0.05, 0.05), 0, rng_b())
	k.shape(Vector3(x, 0.95, z), Vector3(2.4, 1.9, 0.45))

# ---------------------------------------------------------------- the gunsmith's
const RACK := ["hunting_rifle", "lever_rifle", "carbine", "marksman", "steppe_rifle", "frontier_br", "service_rifle", "homestead", "scatter_gun", "longshot", "bullpup", "marksman_carbine"]
const SIDE := ["service_pistol", "pipe_pistol", "longhorn", "magnum", "snub_pistol", "tokar_pistol", "rattler", "sawed_off"]
func _gunwall(cx: float, z: float, w: float, nn: float, from := 0) -> void:
	# pegboard on battens, long guns across it, pistols under
	k.box("plank_dk", Vector3(cx, 1.55, z), Vector3(w, 1.62, 0.05), 0)
	for s: float in [-1.0, 1.0]:
		k.box("plank", Vector3(cx + s * w * 0.5, 1.55, z + nn * 0.02), Vector3(0.07, 1.69, 0.08), 0)
		k.box("plank", Vector3(cx, 1.55 + s * 0.81, z + nn * 0.02), Vector3(w + 0.07, 0.07, 0.08), 0)
	var cn := maxi(1, int(w / 1.2))
	var g := from
	for i in cn:
		for j in 4:
			var p := Vector3(cx - w * 0.5 + (i + 0.5) * w / cn, 2.14 - j * 0.3, z + nn * 0.09)
			var L := gun(RACK[g % RACK.size()], p, Basis(Vector3.UP, PI * 0.5 * (-1.0 if (i + j) % 2 else 1.0)))
			g += 1
			for s: float in [-0.22, 0.2]:
				t.box("brass", p + Vector3(s * L, -0.035, -nn * 0.03), Vector3(0.014, 0.014, 0.1), 0)
	var sn := cn * 2 if w < 4.0 else cn
	for i in sn:
		gun(SIDE[(i + from) % SIDE.size()], Vector3(cx - w * 0.5 + (i + 0.5) * w / sn, 0.94, z + nn * 0.08), Basis(Vector3.UP, PI * 0.5))

# a gun as it's held (its barrel to -z, its top up), its middle at p, turned by b; gives its length
var hung := {}
func gun(id: String, p: Vector3, b: Basis) -> float:
	var mdl: Array = preload("res://scripts/player.gd").world_model(id)
	if mdl.is_empty():
		put(id, p, b)
		return 0.5
	var g := (load(mdl[0]) as PackedScene).instantiate() as Node3D
	GunPaint.apply(g, mdl[2])
	var parts: Array = []
	var bb := AABB()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var x := Transform3D.IDENTITY
		var q: Node = mi
		while q != g:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		x = Transform3D(mdl[1], Vector3.ZERO) * x
		var ab := x * mi.mesh.get_aabb()
		bb = ab if parts.is_empty() else bb.merge(ab)
		parts.append([mi, x])
	var at := Transform3D(b, p) * Transform3D(Basis(), -bb.get_center())
	for e in parts:
		var mi: MeshInstance3D = e[0]
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m == null:
				continue
			if not hung.has(m):
				hung[m] = SurfaceTool.new()
			(hung[m] as SurfaceTool).append_from(mi.mesh, i, at * (e[1] as Transform3D))
	g.free()
	return bb.size.z

func _hang() -> void:
	for m in hung:
		var mi := MeshInstance3D.new()
		mi.mesh = (hung[m] as SurfaceTool).commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 24.0
		mi.name = "Guns"
		n.add_child(mi)
	hung.clear()

func _guns() -> void:
	var w := hx - 2.0
	var cx := 1.6 + w * 0.5
	room(cx, P + 0.3, w, 0.3, 2.7, false)
	_gunwall(cx, P + 0.14, w, 1.0)
	# across the other half, ammunition by the case and the safe
	shelves(-hx * 0.55, P + 0.34, 2.2, 2.1, "", ["green_paint", "ochre", "metal_dk"], 0.0)
	if room(-hx + 0.75, 3.0, 1.1, 2.4, 1.0):
		# a glass-topped case of pistols
		var p := Vector3(-hx + 0.75, 0, 3.0)
		k.box("plank_v", p + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 2.2), 2)
		k.box("cloth_red", p + Vector3(0, 0.81, 0), Vector3(0.72, 0.02, 2.1), 0)
		for s: float in [-1.0, 1.0]:
			k.box("plank_dk", p + Vector3(s * 0.39, 0.89, 0), Vector3(0.03, 0.18, 2.2), 0)
			k.box("plank_dk", p + Vector3(0, 0.89, s * 1.09), Vector3(0.8, 0.18, 0.03), 0)
		k.box("shopglass", p + Vector3(0, 0.985, 0), Vector3(0.76, 0.01, 2.16), 0)
		for q in 6:
			gun(SIDE[q], p + Vector3(0, 0.845, -0.88 + q * 0.35), Basis(Vector3.UP, PI * 0.5 + 0.2) * Basis(Vector3.BACK, PI * 0.5))
	# the repair bench out on the floor: a vice, a stripped gun, a lamp pulled down over it
	if room(-1.95 - 0.7, hz - 1.5, 1.2, 1.9, 1.1):
		var p := Vector3(-2.65, 0, hz - 1.5)
		k.box("plank", p + Vector3(0, 0.88, 0), Vector3(0.85, 0.07, 1.8), 0)
		for c in [Vector2(-0.36, -0.8), Vector2(0.36, -0.8), Vector2(0.36, 0.8), Vector2(-0.36, 0.8)]:
			k.box("plank_dk", p + Vector3(c.x, 0.43, c.y), Vector3(0.09, 0.86, 0.09), 0)
		k.shape(p + Vector3(0, 0.45, 0), Vector3(0.85, 0.9, 1.8))
		_vice(p + Vector3(0.28, 0.915, -0.65))
		gun("carbine", p + Vector3(0, 0.945, 0.1), Basis(Vector3.UP, 0.1) * Basis(Vector3.BACK, PI * 0.5))
		for q in 9:
			t.box(["metal", "metal_dk", "brass"][q % 3], p + Vector3(rng.randf_range(-0.3, 0.3), 0.925, rng.randf_range(-0.4, 0.8)), Vector3(rng.randf_range(0.02, 0.12), 0.015, 0.02), 0, rng_b())
		rod(t, p + Vector3(0, 3.85, 0), p + Vector3(0, 2.0, 0), 0.008, "metal_dk")
		k.lathe(p + Vector3(0, 1.8, 0), Basis(), [[0.2, 0.0, "enam_green"], [0.17, 0.07, "enam_green"], [0.04, 0.2, "metal_dk"], [0.0, 0.22, "metal_dk"]], 12)
		k.cyl("warm", p + Vector3(0, 1.79, 0), 0.06, 0.06, 0.05, 9, 0)
		glow(p + Vector3(0, 1.7, 0), Color(1.0, 0.8, 0.55), 5.0)
	_toolwall(0.0, -hz + 0.05, 3.4)
	for e in [[-hx * 0.55, -hz + 0.7], [hx * 0.55, -hz + 0.7]]:
		if room(e[0], e[1], 1.5, 0.9, 1.0):
			for q in 4:
				scan("case_army", Vector3(e[0] + (-0.35 if q % 2 == 0 else 0.35), (q / 2) * 0.36, e[1]), rng.randf_range(-0.1, 0.1))
			k.shape(Vector3(e[0], 0.4, e[1]), Vector3(1.4, 0.8, 0.8))

func _vice(p: Vector3) -> void:
	k.box("enam_navy", p + Vector3(0, 0.05, 0), Vector3(0.16, 0.1, 0.12), 0)
	for s: float in [-0.05, 0.05]:
		k.box("metal_dk", p + Vector3(s, 0.14, 0), Vector3(0.04, 0.1, 0.13), 0)
	rod(t, p + Vector3(0.07, 0.1, 0), p + Vector3(0.22, 0.1, 0), 0.014, "metal")
	rod(t, p + Vector3(0.2, 0.1, -0.08), p + Vector3(0.2, 0.1, 0.08), 0.008, "metal")

# tools hung on a painted board, facing +z (nn 1) or -z
func _toolwall(cx: float, z: float, w: float, nn := 1.0) -> void:
	k.box("green_paint", Vector3(cx, 1.75, z), Vector3(w, 1.1, 0.03), 0)
	for i in int(w / 0.21):
		var x := cx - w * 0.5 + 0.14 + i * 0.21
		var y := 1.95 + 0.12 * sin(i * 1.7)
		var zz := z + nn * 0.035
		match i % 5:
			0:
				t.box("plank", Vector3(x, y - 0.16, zz), Vector3(0.03, 0.3, 0.025), 0)
				t.box("metal_dk", Vector3(x, y + 0.02, zz), Vector3(0.13, 0.045, 0.035), 0)
			1:
				t.box("metal", Vector3(x, y - 0.12, zz), Vector3(0.028, 0.3, 0.012), 0)
				t.cyl("metal", Vector3(x, y + 0.05, zz - 0.006), 0.035, 0.035, 0.012, 6, 0, Basis(Vector3.RIGHT, PI * 0.5))
			2:
				t.box("enam_red", Vector3(x, y, zz), Vector3(0.03, 0.1, 0.03), 0)
				t.box("metal", Vector3(x, y - 0.14, zz), Vector3(0.01, 0.2, 0.01), 0)
			3:
				t.box("metal", Vector3(x, y - 0.2, zz), Vector3(0.11, 0.42, 0.006), 0, Basis(Vector3.BACK, 0.1))
				t.box("plank", Vector3(x, y + 0.05, zz), Vector3(0.12, 0.1, 0.025), 0)
			4:
				for s: float in [-1.0, 1.0]:
					t.box("enam_red", Vector3(x + s * 0.02, y - 0.1, zz), Vector3(0.018, 0.16, 0.02), 0, Basis(Vector3.BACK, s * 0.16))
				t.box("metal_dk", Vector3(x, y + 0.02, zz), Vector3(0.04, 0.09, 0.02), 0)

# ---------------------------------------------------------------- the garage
func _garage() -> void:
	# a car under its sheet on one side; on the other a pickup up on two posts with its wheels off
	if room(-hx + 2.35, hz - 3.0, 2.4, 4.9, 1.6):
		scan("covered_car", Vector3(-hx + 2.35, 0, hz - 3.0), 0.0)
		k.shape(Vector3(-hx + 2.35, 0.7, hz - 3.0), Vector3(2.0, 1.4, 4.6))
	var x := hx - 2.45
	var z := P + 4.2
	if room(x, z, 3.2, 4.4, 3.0):
		for s: float in [-1.0, 1.0]:
			k.box("enam_red", Vector3(x + s * 1.45, 1.7, z), Vector3(0.24, 3.4, 0.36), 2)
			k.box("metal_dk", Vector3(x + s * 1.4, 0.03, z), Vector3(0.6, 0.05, 0.8), 0)
			for q: float in [-0.75, 0.75]:
				k.box("metal_dk", Vector3(x + s * 0.95, 1.52, z + q * 0.6), Vector3(1.0, 0.08, 0.1), 0, Basis(Vector3.UP, s * q * 0.5))
			t.box("ochre", Vector3(x + s * 1.45, 1.4, z + 0.185), Vector3(0.22, 0.3, 0.004), 0)
		k.box("enam_red", Vector3(x, 3.42, z), Vector3(3.1, 0.12, 0.2), 0)
		_pickup(Vector3(x, 1.56, z))
		t.lathe(Vector3(x + 0.2, 0, z + 0.7), Basis(), [[0.0, 0.01, "dark"], [0.26, 0.01, "dark"], [0.28, 0.1, "metal_dk"], [0.27, 0.1, "metal_dk"], [0.25, 0.02, "dark"]], 14)
	# an engine on a hoist
	if room(hx - 1.3, hz - 1.5, 1.3, 1.6, 2.1):
		var p := Vector3(hx - 1.3, 0, hz - 1.5)
		for s: float in [-0.42, 0.42]:
			k.box("ochre", p + Vector3(s, 0.1, 0), Vector3(0.08, 0.08, 1.5), 0)
			for e: float in [-0.7, 0.7]:
				t.cyl("rubber", p + Vector3(s - 0.03, 0.05, e), 0.05, 0.05, 0.06, 9, 0, Basis(Vector3.BACK, -PI * 0.5))
		k.box("ochre", p + Vector3(0, 0.9, 0.62), Vector3(0.1, 1.65, 0.1), 0)
		k.box("ochre", p + Vector3(0, 1.78, 0.02), Vector3(0.09, 0.1, 1.35), 0, Basis(Vector3.RIGHT, 0.12))
		rod(t, p + Vector3(0, 1.82, -0.5), p + Vector3(0, 1.3, -0.5), 0.01, "metal")
		_engine(p + Vector3(0, 0.95, -0.5))
		k.shape(p + Vector3(0, 0.8, 0), Vector3(1.0, 1.6, 1.4))
	_toolwall(hx * 0.5, P + 0.12, hx - 2.2)
	if room(hx * 0.5, P + 0.5, 3.4, 0.7, 1.0, false):
		k.box("metal_dk", Vector3(hx * 0.5, 0.9, P + 0.5), Vector3(3.3, 0.06, 0.66), 0)
		for s: float in [-1.55, 0.0, 1.55]:
			k.box("enam_red", Vector3(hx * 0.5 + s, 0.44, P + 0.5), Vector3(0.1 if s == 0.0 else 0.16, 0.86, 0.6), 0)
		k.shape(Vector3(hx * 0.5, 0.45, P + 0.5), Vector3(3.3, 0.9, 0.66))
		scan("metal_toolbox", Vector3(hx * 0.5 - 1.0, 0.93, P + 0.5), 0.2)
		_vice(Vector3(hx * 0.5 + 1.4, 0.93, P + 0.7))
		scan("small_oil_can_01", Vector3(hx * 0.5 + 0.3, 0.93, P + 0.4))
	for q in 2:
		_tyres(-hx + 0.75 + q * 0.95, P + 0.65)
	for e in [[-hx + 1.0, -hz + 0.7], [-hx * 0.3, -hz + 0.7], [hx * 0.4, -hz + 0.7]]:
		_tyres(e[0], e[1])
	_bins(-hx * 0.45, P - 0.5)
	if room(hx * 0.55, (P - hz) * 0.5, 1.4, 1.2, 1.2):
		scan("portable_generator", Vector3(hx * 0.55, 0, (P - hz) * 0.5), 0.3)
		k.shape(Vector3(hx * 0.55, 0.4, (P - hz) * 0.5), Vector3(1.0, 0.8, 0.8))

func _engine(p: Vector3) -> void:
	k.box("metal_dk", p, Vector3(0.42, 0.42, 0.62), 0)
	for s: float in [-1.0, 1.0]:
		k.box("enam_red", p + Vector3(s * 0.2, 0.22, 0), Vector3(0.18, 0.14, 0.56), 0, Basis(Vector3.BACK, s * -0.6))
		for q in 4:
			rod(t, p + Vector3(s * 0.24, 0.08, -0.2 + q * 0.14), p + Vector3(s * 0.32, -0.12, -0.2 + q * 0.14), 0.028, "rust", 7)
	k.cyl("metal", p + Vector3(0, -0.05, -0.31), 0.13, 0.13, 0.05, 14, 0, Basis(Vector3.RIGHT, -PI * 0.5))
	k.cyl("metal_dk", p + Vector3(0, 0.27, 0.0), 0.14, 0.14, 0.08, 14, 0)
	k.box("metal_dk", p + Vector3(0, -0.27, 0.03), Vector3(0.3, 0.14, 0.45), 0)

# an old pickup, its underside at p.y, nose to -z
var paint := "enam_green"
# the same truck for somebody's yard (yards.gd)
static func truck(col: String) -> Node3D:
	var c := CellFit.new()
	c.paint = col
	c.k = Frontier.Kit.new()
	c.t = c.k.trim()
	c.t.reach = 40.0
	var nd := Node3D.new()
	nd.name = "Truck"
	c._pickup(Vector3.ZERO)
	c.k.commit(nd)
	return nd

func _pickup(p: Vector3) -> void:
	var m := paint
	for s: float in [-0.42, 0.42]:
		k.box("rust", p + Vector3(s, 0.08, 0.05), Vector3(0.09, 0.14, 4.2), 0)
	for z: float in [-1.35, 1.35]:
		rod(k, p + Vector3(-0.78, 0.02, z), p + Vector3(0.78, 0.02, z), 0.05, "rust", 8)
		for s: float in [-1.0, 1.0]:
			k.cyl("rust", p + Vector3(s * 0.78 - 0.04, 0.02, z), 0.15, 0.15, 0.08, 14, 0, Basis(Vector3.BACK, -PI * 0.5))
	k.cyl("metal_dk", p + Vector3(0, 0.06, 1.35), 0.14, 0.14, 0.28, 10, 0, Basis(Vector3.RIGHT, -PI * 0.5))
	rod(k, p + Vector3(0, 0.03, -0.9), p + Vector3(0, 0.03, 1.2), 0.035, "rust", 7)
	rod(k, p + Vector3(0.3, 0.0, -0.8), p + Vector3(0.3, 0.0, 2.05), 0.03, "rust", 7)
	# the bonnet and wings, the cab, the bed: sections drawn round
	k.box(m, p + Vector3(0, 0.5, -1.4), Vector3(1.0, 0.5, 1.25), 0)
	k.box(m, p + Vector3(0, 0.78, -1.38), Vector3(0.86, 0.12, 1.2), 0)
	k.box("metal_dk", p + Vector3(0, 0.48, -2.04), Vector3(0.7, 0.42, 0.04), 0)
	for q in 6:
		t.box("metal", p + Vector3(0, 0.32 + q * 0.065, -2.07), Vector3(0.68, 0.02, 0.02), 0)
	k.box("metal", p + Vector3(0, 0.2, -2.16), Vector3(1.6, 0.14, 0.08), 0)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.35, 1.35]:
			for a in 5:
				var g := PI * (a + 0.5) / 5.0
				k.box(m, p + Vector3(s * 0.7, 0.1 + sin(g) * 0.42, z - cos(g) * 0.5), Vector3(0.32, 0.05, 0.36), 0, Basis(Vector3.RIGHT, g - PI * 0.5))
		k.lathe(p + Vector3(s * 0.62, 0.55, -2.0), Basis(Vector3.RIGHT, -PI * 0.5), [[0.0, 0.06, "cream"], [0.1, 0.04, "cream"], [0.12, 0.02, "metal"], [0.12, -0.12, m], [0.0, -0.2, m]], 12)
		k.box(m, p + Vector3(s * 0.7, 0.5, -0.25), Vector3(0.06, 0.62, 1.1), 0)
		t.box("metal", p + Vector3(s * 0.74, 0.6, 0.1), Vector3(0.03, 0.03, 0.12), 0)
		k.box(m, p + Vector3(s * 0.62, 1.1, 0.26), Vector3(0.06, 0.62, 0.08), 0)
		k.box(m, p + Vector3(s * 0.62, 1.1, -0.66), Vector3(0.06, 0.66, 0.06), 0, Basis(Vector3.RIGHT, 0.3))
		k.box(m, p + Vector3(s * 0.72, 0.5, 1.2), Vector3(0.05, 0.46, 1.75), 0)
		k.box("rust", p + Vector3(s * 0.8, 0.18, 0.0), Vector3(0.22, 0.03, 1.5), 0)
	k.box(m, p + Vector3(0, 0.24, -0.2), Vector3(1.4, 0.06, 1.1), 0)
	k.box(m, p + Vector3(0, 1.42, -0.18), Vector3(1.3, 0.07, 1.0), 0)
	k.box(m, p + Vector3(0, 0.75, 0.3), Vector3(1.36, 1.0, 0.05), 0)
	k.box("hide", p + Vector3(0, 0.55, 0.08), Vector3(1.2, 0.3, 0.4), 0)
	k.box("plank_dk", p + Vector3(0, 0.3, 1.2), Vector3(1.4, 0.05, 1.75), 0)
	k.box(m, p + Vector3(0, 0.5, 2.06), Vector3(1.44, 0.42, 0.05), 0)

# ---------------------------------------------------------------- the clinics
func _bed(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for s: float in [-0.42, 0.42]:
		for e: float in [-0.95, 0.95]:
			rod(k, p + b * Vector3(s, 0.05, e), p + b * Vector3(s, 1.02 if e < 0.0 else 0.8, e), 0.018, "enam_cream", 7)
		rod(k, p + b * Vector3(s, 0.46, -0.95), p + b * Vector3(s, 0.46, 0.95), 0.02, "enam_cream", 7)
	for e in [[-0.95, 1.02], [-0.95, 0.75], [0.95, 0.8], [0.95, 0.6]]:
		rod(k, p + b * Vector3(-0.42, e[1], e[0]), p + b * Vector3(0.42, e[1], e[0]), 0.015, "enam_cream", 7)
	k.box("mattress", p + b * Vector3(0, 0.55, 0), Vector3(0.82, 0.16, 1.86), 0, b)
	k.box("cloth_white", p + b * Vector3(0, 0.67, -0.68), Vector3(0.56, 0.1, 0.34), 0, b * Basis(Vector3.RIGHT, 0.12))
	k.box("canvas_green", p + b * Vector3(0, 0.64, 0.32), Vector3(0.86, 0.03, 1.2), 0, b)
	k.box("cloth_white", p + b * Vector3(0, 0.655, -0.27), Vector3(0.86, 0.02, 0.18), 0, b)
	k.shape(p + Vector3(0, 0.4, 0), Vector3(0.88, 0.8, 1.95), b)
func _drip(p: Vector3) -> void:
	for a in 4:
		rod(t, p + Vector3(0, 0.06, 0), p + Vector3(cos(a * PI * 0.5 + 0.7) * 0.24, 0.03, sin(a * PI * 0.5 + 0.7) * 0.24), 0.012, "metal")
	rod(t, p + Vector3(0, 0.05, 0), p + Vector3(0, 1.85, 0), 0.012, "metal")
	rod(t, p + Vector3(-0.12, 1.85, 0), p + Vector3(0.12, 1.85, 0), 0.01, "metal")
	t.box("cream", p + Vector3(0.12, 1.68, 0), Vector3(0.12, 0.22, 0.04), 0)
	rod(t, p + Vector3(0.12, 1.57, 0), p + Vector3(0.18, 0.9, 0.05), 0.005, "cream", 4)
# a curtain on a rail: hung in folds from a to b
func _curtain(a: Vector3, b: Vector3, m := "cloth_white") -> void:
	rod(k, Vector3(a.x, 2.35, a.z), Vector3(b.x, 2.35, b.z), 0.015, "metal")
	var d := b - a
	var L := d.length()
	var u := d / L
	var s := u.cross(Vector3.UP)
	var cn := int(L / 0.13)
	for i in cn:
		var c := a + u * ((i + 0.5) * L / cn)
		k.box(m, Vector3(c.x, 1.38, c.z) + s * (0.03 if i % 2 == 0 else -0.03), Vector3(L / cn * 1.25, 1.88, 0.012), 0, Basis(Vector3.UP, atan2(-u.z, u.x) + (0.5 if i % 2 == 0 else -0.5)))

func _clinic() -> void:
	# beds in the back, curtained off; in front the table and its lamp, a desk to be seen at, the medicine
	for sx: float in [-1.0, 1.0]:
		var x := sx * 2.3
		while absf(x) < hx - 1.0:
			if room(x, -hz + 1.05, 1.0, 2.0, 1.1, false):
				_bed(Vector3(x, 0, -hz + 1.05), 0.0)
				_drip(Vector3(x + 0.62, 0, -hz + 0.5))
				_curtain(Vector3(x + sx * 0.95, 0, -hz + 0.1), Vector3(x + sx * 0.95, 0, -hz + 1.7 + rng.randf_range(-0.5, 0.2)))
			x += sx * 1.9
	var ox := hx * 0.52
	if room(ox, 2.2, 1.3, 2.3, 1.1):
		var p := Vector3(ox, 0, 2.2)
		k.lathe(p, Basis(), [[0.3, 0.0, "enam_white"], [0.28, 0.06, "enam_white"], [0.11, 0.1, "metal"], [0.11, 0.72, "metal"], [0.2, 0.74, "metal"]], 14)
		k.box("metal", p + Vector3(0, 0.78, 0), Vector3(0.62, 0.05, 1.95), 0)
		k.box("hide", p + Vector3(0, 0.84, 0.0), Vector3(0.58, 0.08, 1.3), 0)
		k.box("hide", p + Vector3(0, 0.88, -0.8), Vector3(0.4, 0.08, 0.32), 0, Basis(Vector3.RIGHT, 0.25))
		for z: float in [-0.35, 0.4]:
			t.box("plank_dk", p + Vector3(0, 0.89, z), Vector3(0.62, 0.012, 0.06), 0)
		k.shape(p + Vector3(0, 0.45, 0), Vector3(0.65, 0.9, 1.95))
		rod(k, p + Vector3(0, 3.88, 0), p + Vector3(0, 2.4, 0), 0.03, "metal", 8)
		k.lathe(p + Vector3(0, 2.12, 0), Basis(), [[0.4, 0.0, "enam_white"], [0.41, 0.05, "enam_white"], [0.24, 0.2, "enam_white"], [0.06, 0.28, "metal"], [0.0, 0.29, "metal"]], 18)
		for a in 6:
			k.cyl("lamp_white", p + Vector3(cos(a * TAU / 6.0) * 0.24, 2.11, sin(a * TAU / 6.0) * 0.24), 0.06, 0.06, 0.03, 10, 0)
		glow(p + Vector3(0, 2.0, 0), Color(0.95, 1.0, 0.98), 5.5)
	if room(ox + 1.35, 1.7, 0.6, 0.9, 1.0):
		# the tray of what's used on you
		var p := Vector3(ox + 1.35, 0, 1.7)
		for c in [Vector2(-0.2, -0.32), Vector2(0.2, -0.32), Vector2(0.2, 0.32), Vector2(-0.2, 0.32)]:
			rod(t, p + Vector3(c.x, 0.04, c.y), p + Vector3(c.x, 0.86, c.y), 0.011, "metal")
		for y: float in [0.3, 0.86]:
			k.box("metal", p + Vector3(0, y, 0), Vector3(0.46, 0.02, 0.7), 0)
		t.box("cloth_white", p + Vector3(0, 0.874, 0), Vector3(0.4, 0.006, 0.6), 0)
		for q in 7:
			t.box("metal", p + Vector3(rng.randf_range(-0.04, 0.04), 0.88, -0.24 + q * 0.08), Vector3(0.18, 0.008, 0.014), 0)
		put("stimpak", p + Vector3(0, 0.32, 0.1))
		k.shape(p + Vector3(0, 0.45, 0), Vector3(0.46, 0.9, 0.7))
	desk(-hx * 0.55, 1.5, 0.0)
	bench(-hx + 0.4, 4.0, PI * 0.5, 1.8)
	# glass-fronted cupboards along the street wall
	for x: float in [-3.2, 3.2]:
		if room(x, hz - 0.28, 1.5, 0.45, 2.0):
			k.box("enam_white", Vector3(x, 1.0, hz - 0.08), Vector3(1.46, 1.96, 0.04), 0)
			for s: float in [-0.72, 0.0, 0.72]:
				k.box("enam_white", Vector3(x + s, 1.0, hz - 0.28), Vector3(0.04, 1.96, 0.42), 0)
			for j in 5:
				var y := 0.08 + j * 0.46
				k.box("enam_white", Vector3(x, y, hz - 0.28), Vector3(1.46, 0.03, 0.42), 0)
				if j < 4:
					DreamFit.shelf(t, "DRUGS & SODA", ["enam_brown", "glass_green", "cream"], Vector3(x, y + 0.016, hz - 0.28), 1.4, Vector3(0, 0, -1), rng)
			k.box("shopglass", Vector3(x, 1.0, hz - 0.49), Vector3(1.42, 1.86, 0.01), 0)
			k.box("enam_red", Vector3(x, 2.12, hz - 0.3), Vector3(0.3, 0.09, 0.03), 0)
			k.box("enam_red", Vector3(x, 2.12, hz - 0.3), Vector3(0.09, 0.3, 0.03), 0)
			k.shape(Vector3(x, 1.0, hz - 0.28), Vector3(1.5, 2.0, 0.44))
	# a sink, scrubbed at
	if room(hx * 0.6, P + 0.4, 0.9, 0.5, 1.3):
		var p := Vector3(hx * 0.6, 0, P + 0.32)
		k.box("enam_white", p + Vector3(0, 0.82, 0), Vector3(0.7, 0.2, 0.44), 2)
		t.box("dark", p + Vector3(0, 0.923, 0.02), Vector3(0.54, 0.004, 0.3), 0)
		rod(t, p + Vector3(0, 0.72, 0), p + Vector3(0, 0.0, 0), 0.03, "metal", 8)
		rod(t, p + Vector3(0, 0.92, -0.18), p + Vector3(0, 1.12, -0.18), 0.014, "brass")
		rod(t, p + Vector3(0, 1.12, -0.18), p + Vector3(0, 1.08, -0.02), 0.014, "brass")
		k.box("tiles_white", p + Vector3(0, 1.35, -0.2), Vector3(1.1, 0.9, 0.03), 0)

# ---------------------------------------------------------------- the law
func _bars(a: Vector3, b: Vector3, h := 2.5) -> void:
	var d := b - a
	var L := d.length()
	for y: float in [0.05, 1.25, h]:
		k.box("metal_dk", (a + b) * 0.5 + Vector3(0, y, 0), Vector3(L, 0.06, 0.05), 0, Basis(Vector3.UP, atan2(-d.z, d.x)))
	for i in int(L / 0.13) + 1:
		rod(k, a + d * (i / float(int(L / 0.13))), a + d * (i / float(int(L / 0.13))) + Vector3(0, h, 0), 0.014, "metal_dk", 5)

func _sheriff() -> void:
	# two cells across the wall: bunk, bucket, somebody's tally on the wall. The first one's door stands open
	var x0 := 1.7
	var x1 := minf(hx - 1.2, 7.0)
	var w := (x1 - x0) * 0.5
	var z1 := P + 2.7
	if room((x0 + x1) * 0.5, (P + z1) * 0.5 + 0.1, x1 - x0, z1 - P - 0.1, 2.6, false, -1.0):
		for i in 3:
			_bars(Vector3(x0 + i * w, 0, P + 0.12), Vector3(x0 + i * w, 0, z1))
			k.shape(Vector3(x0 + i * w, 1.3, (P + z1) * 0.5), Vector3(0.08, 2.6, z1 - P))
		for i in 2:
			var cx := x0 + (i + 0.5) * w
			var dx := x0 + i * w + 0.95
			_bars(Vector3(dx, 0, z1), Vector3(x0 + (i + 1) * w, 0, z1))
			k.box("metal_dk", Vector3(x0 + i * w + 0.48, 2.3, z1), Vector3(0.95, 0.06, 0.05), 0)
			k.box("metal_dk", Vector3(cx, 2.5, z1), Vector3(w, 0.08, 0.06), 0)
			k.shape(Vector3((dx + x0 + (i + 1) * w) * 0.5, 1.3, z1), Vector3(w - 0.95, 2.6, 0.08))
			# the door
			var open := i == 0
			var hinge := Vector3(x0 + i * w + 0.03, 0, z1)
			var de := Vector3(0.08, 0, 0.88) if open else Vector3(0.88, 0, 0.0)
			_bars(hinge + Vector3(0, 0.02, 0), hinge + de + Vector3(0, 0.02, 0), 2.2)
			k.box("metal_dk", hinge + de * 0.93 + Vector3(0, 1.1, 0), Vector3(0.12, 0.2, 0.09), 0)
			k.shape(hinge + de * 0.5 + Vector3(0, 1.1, 0), Vector3(maxf(absf(de.x), 0.08), 2.2, maxf(absf(de.z), 0.08)))
			# the bunk, on chains, down its far side
			var bx := x0 + (i + 1) * w - 0.42
			var bz := P + 1.25
			k.box("plank", Vector3(bx, 0.46, bz), Vector3(0.68, 0.05, 1.95), 0)
			k.box("mattress", Vector3(bx, 0.53, bz), Vector3(0.62, 0.1, 1.88), 0)
			k.box("canvas_green", Vector3(bx, 0.6, bz + 0.35), Vector3(0.64, 0.05, 1.0), 0, Basis(Vector3.UP, 0.05))
			for s: float in [-0.9, 0.9]:
				rod(t, Vector3(bx - 0.33, 0.46, bz + s), Vector3(bx + 0.36, 1.4, bz + s), 0.01, "rust")
			k.shape(Vector3(bx, 0.3, bz), Vector3(0.68, 0.6, 1.95))
			scan("wooden_bucket_01", Vector3(x0 + i * w + 0.35, 0, P + 0.45), 0.4)
			for q in 13:
				t.box("cream", Vector3(cx - 0.6 + q * 0.05 + (q / 5) * 0.06, 1.5 - (0.0 if q % 5 != 4 else 0.0), P + 0.115), Vector3(0.008, 0.12, 0.004), 0, Basis(Vector3.BACK, 0.05 if q % 5 != 4 else 1.1))
	# the wall of the wanted, and the guns under lock and key
	k.box("plank_dk", Vector3(-3.9, 1.75, P + 0.13), Vector3(2.7, 1.5, 0.04), 0)
	for i in 2:
		paper(Vector3(-4.55 + i * 1.3, 1.75, P + 0.16), Vector3(0, 0, 1), 1.25, 1.35)
	room(-3.9, P + 0.3, 2.7, 0.3, 2.4, false)
	_gunwall(-3.7, hz - 0.03, 2.6, -1.0, 4)
	room(-3.7, hz - 0.12, 2.6, 0.25, 2.6)
	desk(-hx * 0.52, 2.6, PI)
	table_round(hx * 0.55, 3.6, 0.55, 3, true)
	bench(3.4, hz - 0.4, PI, 2.0)
	# the back: lockers, a cot, evidence
	locker_row(-hx * 0.5, -hz + 0.3, 7)
	if room(hx * 0.55, -hz + 1.0, 1.0, 2.0, 0.9):
		_bed(Vector3(hx * 0.55, 0, -hz + 1.05), 0.0)
	shelves(hx * 0.3 + 0.3, P - 0.36, 1.7, 2.1, "", ["cream", "hide", "maroon"], PI)

# ---------------------------------------------------------------- the town hall, the mayor's
func _hall(big: bool) -> void:
	# a long table where the valley's business is done
	var x := -hx * 0.55
	var L := 4.4 if big else 3.0
	var z := 2.6
	if room(x, z, 2.7, L + 1.2, 1.0):
		k.box("oak", Vector3(x, 0.76, z), Vector3(1.25, 0.06, L), 0)
		k.box(DARK, Vector3(x, 0.7, z), Vector3(1.1, 0.08, L - 0.16), 0)
		for s: float in [-1.0, 1.0]:
			for e: float in [-1.0, 1.0]:
				k.lathe(Vector3(x + s * 0.48, 0, z + e * (L * 0.5 - 0.2)), Basis(), [[0.04, 0.0, DARK], [0.06, 0.12, DARK], [0.045, 0.3, DARK], [0.07, 0.5, DARK], [0.05, 0.68, DARK]], 9)
			for q in int(L / 0.85):
				DreamFit.chair(k, Vector3(x + s * (0.88 + rng.randf_range(0.0, 0.14)), 0, z - L * 0.5 + 0.45 + q * 0.85), -s * PI * 0.5 + rng.randf_range(-0.15, 0.15), "enam_green")
				t.box("cream", Vector3(x + s * 0.38, 0.792, z - L * 0.5 + 0.45 + q * 0.85), Vector3(0.28, 0.003, 0.2), 0, Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
				if rng.randf() < 0.5:
					glass(Vector3(x + s * 0.42, 0.79, z - L * 0.5 + 0.7 + q * 0.85))
		k.shape(Vector3(x, 0.4, z), Vector3(1.25, 0.8, L))
		t.lathe(Vector3(x, 0.79, z), Basis(), [[0.05, 0.0, "enam_navy"], [0.09, 0.1, "enam_navy"], [0.05, 0.26, "enam_navy"], [0.06, 0.28, "enam_navy"], [0.0, 0.26, "dark"]], 10)
	# a map of the valley over the end wall, the flag either side of the way through
	k.box("cream", Vector3(x, 2.0, P + 0.13), Vector3(2.6, 1.5, 0.02), 0)
	k.box(DARK, Vector3(x, 2.78, P + 0.14), Vector3(2.72, 0.07, 0.05), 0)
	k.box(DARK, Vector3(x, 1.22, P + 0.14), Vector3(2.72, 0.07, 0.05), 0)
	for q in 16:
		var a := Vector3(x + rng.randf_range(-1.1, 1.1), rng.randf_range(1.4, 2.6), P + 0.144)
		t.box(["maroon", "navy", "green_paint"][q % 3], a, Vector3(0.04 if q % 2 else 0.4, 0.04 if q % 2 else 0.012, 0.004), 0, Basis(Vector3.BACK, rng.randf() * PI if q % 2 == 0 else 0.0))
	room(x, P + 0.3, 2.8, 0.25, 2.8, false)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * 1.75, 0, P + 0.42)
		if room(p.x, p.z, 0.5, 0.5, 2.6, false):
			k.cyl("brass", p, 0.17, 0.14, 0.08, 12, 0)
			rod(k, p, p + Vector3(0, 2.55, 0), 0.018, "brass")
			for q in 5:
				k.box("navy" if s < 0.0 else "maroon", p + Vector3(s * (0.05 + q * 0.075), 2.0 - q * 0.05, 0.03 * (1 if q % 2 else -1)), Vector3(0.09, 0.95, 0.012), 0, Basis(Vector3.UP, 0.4 if q % 2 else -0.4))
	if big:
		# benches for whoever's come to complain, a lectern to do it from
		if room(hx * 0.5, 0.3, 0.9, 0.7, 1.3):
			var p := Vector3(hx * 0.5, 0, 0.3)
			k.box(DARK, p + Vector3(0, 0.55, 0), Vector3(0.6, 1.1, 0.42), 2)
			k.box("oak", p + Vector3(0, 1.16, 0.02), Vector3(0.7, 0.04, 0.52), 0, Basis(Vector3.RIGHT, 0.28))
			t.box("cream", p + Vector3(0, 1.19, 0.02), Vector3(0.3, 0.004, 0.36), 0, Basis(Vector3.RIGHT, 0.28))
		for j in 4:
			for s: float in [-1.0, 1.0]:
				bench(hx * 0.5 + s * 1.35, 2.4 + j * 1.25, PI, 2.4)
	else:
		desk(hx * 0.55, 0.9, PI, 2.0)
		for s: float in [-1.0, 1.0]:
			if room(hx * 0.55 + s * 1.1, 3.7, 0.95, 0.9, 1.0):
				DreamFit.armchair(k, Vector3(hx * 0.55 + s * 1.1, 0, 3.7), PI, "enam_green")
	# the records
	var rx := -hx + 1.6
	while rx < hx - 1.0:
		shelves(rx, -hz + 0.3, 2.0, 2.6, "BOOKS", ["maroon"], 0.0, DARK)
		rx += 2.3
	desk(-hx * 0.45, (P - hz) * 0.5 + 0.2, 0.0)
	desk(hx * 0.45, (P - hz) * 0.5 + 0.2, 0.0)

func _quarry() -> void:
	# the quarry's site office: a drawing table, cores in their boxes, powder under lock, lamps and helmets
	desk(-hx * 0.52, 3.2, PI)
	if room(hx * 0.52, 3.0, 1.7, 1.5, 1.2):
		var p := Vector3(hx * 0.52, 0, 3.0)
		k.box("plank", p + Vector3(0, 0.98, 0), Vector3(1.6, 0.04, 1.0), 0, Basis(Vector3.RIGHT, 0.3))
		for s: float in [-0.65, 0.65]:
			k.box("plank_dk", p + Vector3(s, 0.45, 0), Vector3(0.07, 0.95, 0.07), 0)
			k.box("plank_dk", p + Vector3(s, 0.05, 0), Vector3(0.07, 0.08, 0.8), 0)
		k.box("cream", p + Vector3(0, 1.004, 0.0), Vector3(1.2, 0.004, 0.8), 0, Basis(Vector3.RIGHT, 0.3))
		for q in 8:
			t.box("navy", p + Basis(Vector3.RIGHT, 0.3) * Vector3(rng.randf_range(-0.5, 0.5), 0.03, rng.randf_range(-0.3, 0.3)) + Vector3(0, 0.98, 0), Vector3(rng.randf_range(0.1, 0.5), 0.002, 0.008), 0, Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.UP, (q % 2) * PI * 0.5))
		k.shape(p + Vector3(0, 0.5, 0), Vector3(1.5, 1.0, 0.9))
	if room(-hx * 0.55, P + 0.4, 2.0, 0.6, 1.6):
		for j in 5:
			var p := Vector3(-hx * 0.55, 0.14 + j * 0.3, P + 0.4)
			k.box("plank", p, Vector3(1.9, 0.03, 0.5), 0)
			for q in 4:
				rod(t, p + Vector3(-0.85, 0.05, -0.18 + q * 0.12), p + Vector3(0.85 - rng.randf() * 0.4, 0.05, -0.18 + q * 0.12), 0.04, ["stone", "concrete_dk", "brick_dark", "stone"][(q + j) % 4], 7)
		for s: float in [-0.93, 0.93]:
			k.box("plank_dk", Vector3(-hx * 0.55 + s, 0.8, P + 0.4), Vector3(0.05, 1.6, 0.52), 0)
		k.shape(Vector3(-hx * 0.55, 0.8, P + 0.4), Vector3(1.95, 1.6, 0.55))
	locker_row(hx * 0.55, P + 0.4, 5)
	for e in [[-hx * 0.5, -hz + 0.8], [hx * 0.5, -hz + 0.8]]:
		if room(e[0], e[1], 1.8, 1.0, 1.2):
			for q in 5:
				scan("case_army", Vector3(e[0] + (-0.42 if q % 2 == 0 else 0.42), (q / 2) * 0.36, e[1]), rng.randf_range(-0.1, 0.1))
			k.shape(Vector3(e[0], 0.45, e[1]), Vector3(1.7, 0.9, 0.85))
	board("DANGER\nEXPLOSIVES", Vector3(hx * 0.5, 2.1, -hz + 0.05), 1.3, "painted")

# ---------------------------------------------------------------- wireless
func _rack(x: float, z: float, yaw := 0.0, h := 2.1) -> void:
	var b := Basis(Vector3.UP, yaw)
	var p := Vector3(x, 0, z)
	k.box("metal_dk", p + Vector3(0, h * 0.5, 0), Vector3(0.68, h, 0.56), 0, b)
	var y := 0.14
	while y < h - 0.2:
		var hh: float = [0.13, 0.2, 0.28][rng.randi() % 3]
		if y + hh > h - 0.05:
			break
		k.box(["enam_black", "metal", "green_paint", "metal_dk"][rng.randi() % 4], p + b * Vector3(0, y + hh * 0.5, 0.285), Vector3(0.6, hh - 0.012, 0.02), 0, b)
		var r := rng.randf()
		if r < 0.4:
			for q in 8:
				t.box(["led_green", "led_red", "led_amber", "dark"][rng.randi() % 4], p + b * Vector3(-0.24 + q * 0.065, y + hh * 0.5, 0.298), Vector3(0.018, 0.018, 0.008), 0, b)
		elif r < 0.7:
			for q in 2:
				t.cyl("cream", p + b * Vector3(-0.15 + q * 0.3, y + hh * 0.5, 0.294), minf(0.07, hh * 0.4), minf(0.07, hh * 0.4), 0.01, 12, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
		else:
			for q in 5:
				t.cyl("dark", p + b * Vector3(-0.22 + q * 0.11, y + hh * 0.5, 0.294), 0.022, 0.018, 0.025, 8, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
		y += hh
	k.shape(p + Vector3(0, h * 0.5, 0), Vector3(0.7, h, 0.58), b)

func _cables(a: Vector3, b: Vector3, cnt := 4) -> void:
	for q in cnt:
		var o2 := Vector3(0, 0, (q - cnt * 0.5) * 0.05)
		rod(t, a + o2, b + o2, 0.013, ["dark", "enam_red", "dark", "enam_navy"][q % 4], 5)

func _relay() -> void:
	var x := 1.75
	while x < hx - 0.9:
		if room(x, P + 0.42, 0.7, 0.6, 2.1, false):
			_rack(x, P + 0.42)
		x += 0.74
	_cables(Vector3(1.4, 2.5, P + 0.35), Vector3(hx - 0.3, 2.5, P + 0.35))
	k.box("metal", Vector3((1.4 + hx) * 0.5, 2.44, P + 0.35), Vector3(hx - 1.7, 0.03, 0.34), 0)
	# the operator's console, turned to the room
	if room(-hx * 0.5, 3.4, 2.3, 1.9, 1.3):
		_console(Vector3(-hx * 0.5, 0, 3.4), PI, 2.1)
	for e in [[hx * 0.55, 3.8], [hx * 0.55, 1.5]]:
		if room(e[0], e[1], 1.2, 1.0, 1.0):
			scan("portable_generator" if e[1] > 2.0 else "case_army", Vector3(e[0], 0, e[1]), 0.4)
			k.shape(Vector3(e[0], 0.35, e[1]), Vector3(0.95, 0.7, 0.75))
	var bx := -hx + 1.0
	while bx < hx - 0.8:
		if absf(bx) > 0.0 and room(bx, -hz + 0.4, 0.7, 0.6, 2.1):
			_rack(bx, -hz + 0.4)
		bx += 0.74

# a sloped desk of switches with a hooded screen or two, the operator's side at -z
func _console(p: Vector3, yaw: float, w: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box("green_paint", p + b * Vector3(0, 0.38, 0.1), Vector3(w, 0.76, 0.6), 0, b)
	k.box("metal", p + b * Vector3(0, 0.8, -0.05), Vector3(w, 0.05, 0.8), 0, b * Basis(Vector3.RIGHT, 0.12))
	k.box("green_paint", p + b * Vector3(0, 1.05, 0.33), Vector3(w, 0.5, 0.22), 0, b * Basis(Vector3.RIGHT, -0.2))
	for q in int(w / 0.09):
		for j in 2:
			t.box(["cream", "enam_red", "metal_dk", "led_amber"][rng.randi() % 4], p + b * Vector3(-w * 0.46 + q * 0.09, 0.845 + j * 0.015, -0.2 + j * 0.12), Vector3(0.03, 0.03, 0.03), 0, b)
	for q in 3:
		var c := p + b * Vector3((q - 1) * w * 0.3, 1.08, 0.22)
		if q == 1:
			t.box("screen_green", c, Vector3(0.36, 0.26, 0.02), 0, b * Basis(Vector3.RIGHT, -0.2))
			t.box("metal_dk", c + b * Vector3(0, 0.15, -0.04), Vector3(0.42, 0.03, 0.12), 0, b)
		else:
			for s: float in [-0.09, 0.09]:
				t.cyl("cream", c + b * Vector3(s, 0.02, 0.0), 0.07, 0.07, 0.015, 14, 0, b * Basis(Vector3.RIGHT, -PI * 0.5 - 0.2))
				t.box("enam_red", c + b * Vector3(s, 0.04, -0.018), Vector3(0.006, 0.06, 0.003), 0, b * Basis(Vector3.BACK, rng.randf_range(-0.8, 0.8)))
	k.shape(p + b * Vector3(0, 0.55, 0.1), Vector3(w, 1.1, 0.75), b)
	DreamFit.chair(k, p + b * Vector3(0.1, 0, -0.72), yaw, "hide")

func _radio() -> void:
	# the station: a studio behind the glass is a luxury; here it's a table with two microphones, the decks, the records
	var x := hx * 0.56
	if room(x, 3.3, 3.0, 2.2, 1.4):
		_console(Vector3(x, 0, 3.7), 0.0, 2.6)
		for s: float in [-0.8, 0.8]:
			var c := Vector3(x + s, 0.86, 3.35)
			t.cyl("metal_dk", c, 0.16, 0.16, 0.03, 18, 0)
			t.cyl("dark", c + Vector3(0, 0.03, 0), 0.15, 0.15, 0.006, 18, 0)
			t.cyl("cloth_red", c + Vector3(0, 0.036, 0), 0.045, 0.045, 0.002, 12, 0)
			rod(t, c + Vector3(0.2, 0.05, -0.08), c + Vector3(0.05, 0.05, 0.05), 0.006, "metal")
		var mc := Vector3(x, 0.84, 3.12)
		rod(t, mc + Vector3(0.5, 0, 0.3), mc + Vector3(0.3, 0.42, 0.1), 0.012, "metal")
		rod(t, mc + Vector3(0.3, 0.42, 0.1), mc + Vector3(0.0, 0.36, -0.12), 0.012, "metal")
		t.lathe(mc + Vector3(0, 0.27, -0.13), Basis(), [[0.0, 0.0, "metal"], [0.035, 0.02, "metal"], [0.04, 0.1, "metal"], [0.03, 0.15, "metal"], [0.0, 0.16, "metal"]], 10)
	# quilts and egg boxes nailed up to deaden it
	for q in 5:
		for j in 3:
			var c := Vector3(2.92 + q * 0.95, 0.95 + j * 0.78, P + 0.14)
			if c.x > hx - 1.0:
				continue
			k.box(["enam_navy", "maroon", "cloth_red", "hide"][(q * 2 + j) % 4], c, Vector3(0.9, 0.73, 0.06), 0)
			for e in 9:
				t.box("dark", c + Vector3(-0.3 + (e % 3) * 0.3, -0.24 + (e / 3) * 0.24, 0.034), Vector3(0.16, 0.13, 0.01), 0, Basis(Vector3.BACK, 0.78))
	k.box("enam_black", Vector3(4.4, 3.25, P + 0.2), Vector3(1.2, 0.34, 0.12), 0)
	board("ON AIR", Vector3(4.4, 3.25, P + 0.27), 1.0, "neon")
	glow(Vector3(4.4, 3.0, P + 0.9), Color(1.0, 0.25, 0.15), 3.5)
	# the library, five hundred sides of it
	for z: float in [1.0, 3.4]:
		if room(-hx + 0.35, z, 0.45, 2.1, 2.1):
			for j in 5:
				k.box("plank_dk", Vector3(-hx + 0.3, 0.1 + j * 0.42, z), Vector3(0.4, 0.03, 2.0), 0)
				var u := z - 0.97
				while u < z + 0.93 and j < 5:
					var tw := rng.randf_range(0.012, 0.03)
					t.box(["cream", "maroon", "navy", "ochre", "enam_green", "enam_black", "enam_red"][rng.randi() % 7], Vector3(-hx + 0.3, 0.1 + j * 0.42 + 0.175, u), Vector3(0.3, 0.31, tw * 0.9), 0)
					u += tw * (1.0 if rng.randf() < 0.96 else 5.0)
			for s: float in [-1.02, 1.02]:
				k.box("plank_dk", Vector3(-hx + 0.3, 1.05, z + s), Vector3(0.42, 2.1, 0.04), 0)
			k.shape(Vector3(-hx + 0.3, 1.05, z), Vector3(0.42, 2.1, 2.05))
	if room(-hx * 0.42, 1.0, 1.6, 0.9, 1.0):
		DreamFit.armchair(k, Vector3(-hx * 0.42 - 0.35, 0, 1.0), 0.6, "hide")
	desk(-hx * 0.42, 5.0, PI)
	var bx := -hx + 1.0
	while bx < hx - 0.8:
		if room(bx, -hz + 0.4, 0.7, 0.6, 2.3):
			_rack(bx, -hz + 0.4, 0.0, 2.3)
		bx += 0.74

# ---------------------------------------------------------------- Bunker Nine
func _labbench(x: float, z: float, w: float) -> void:
	if not room(x, z, w, 1.1, 1.6):
		return
	k.box("enam_white", Vector3(x, 0.44, z), Vector3(w - 0.1, 0.86, 0.9), 2)
	k.box("enam_black", Vector3(x, 0.9, z), Vector3(w, 0.05, 1.04), 0)
	for q in int(w / 0.6):
		for s: float in [-1.0, 1.0]:
			t.box("lab_white", Vector3(x - w * 0.5 + 0.35 + q * 0.6, 0.45, z + s * 0.455), Vector3(0.54, 0.76, 0.012), 0)
			t.box("metal", Vector3(x - w * 0.5 + 0.35 + q * 0.6, 0.72, z + s * 0.47), Vector3(0.12, 0.015, 0.02), 0)
	# a shelf down its middle, flasks and stands on both sides
	for s: float in [-1.0, 0.0, 1.0]:
		k.box("metal", Vector3(x + s * (w * 0.5 - 0.15), 1.2, z), Vector3(0.03, 0.6, 0.03), 0)
	k.box("metal", Vector3(x, 1.5, z), Vector3(w - 0.2, 0.02, 0.26), 0)
	for q in int(w / 0.24):
		var c := Vector3(x - w * 0.5 + 0.3 + q * 0.24, 1.51, z + rng.randf_range(-0.05, 0.05))
		if c.x < x + w * 0.5 - 0.2 and rng.randf() < 0.8:
			bottle(c, ["glass_green", "enam_brown", "cream"][rng.randi() % 3], rng.randf_range(0.12, 0.26))
	for q in int(w / 0.45):
		var c := Vector3(x - w * 0.5 + 0.35 + q * 0.45, 0.925, z + (0.3 if q % 2 else -0.3))
		match rng.randi() % 5:
			0:
				t.lathe(c, Basis(), [[0.08, 0.0, "tox"], [0.09, 0.05, "tox"], [0.03, 0.14, "glass_green"], [0.025, 0.22, "glass_green"], [0.0, 0.22, "glass_green"]], 10)
			1:
				t.box("metal_dk", c + Vector3(0, 0.03, 0), Vector3(0.16, 0.04, 0.12), 0)
				t.box("cream", c + Vector3(0, 0.16, -0.03), Vector3(0.05, 0.24, 0.05), 0)
				t.cyl("metal_dk", c + Vector3(0, 0.18, 0.04), 0.02, 0.025, 0.14, 8, 0, Basis(Vector3.RIGHT, 0.5))
			2:
				t.box("plank", c + Vector3(0, 0.05, 0), Vector3(0.24, 0.08, 0.06), 0)
				for e in 5:
					t.cyl(["tox", "enam_red", "cream"][e % 3], c + Vector3(-0.09 + e * 0.045, 0.04, 0), 0.011, 0.011, 0.14, 6, 0)
			3:
				t.box("cream", c + Vector3(0, 0.004, 0), Vector3(0.2, 0.006, 0.28), 0, rng_b())
			4:
				t.lathe(c, Basis(), [[0.05, 0.0, "cream"], [0.055, 0.12, "cream"], [0.05, 0.12, "cream"], [0.0, 0.05, "enam_brown"]], 10)

func _tank(x: float, z: float) -> void:
	if not room(x, z, 1.2, 1.2, 2.6, false):
		return
	var p := Vector3(x, 0, z)
	k.lathe(p, Basis(), [[0.56, 0.0, "metal_dk"], [0.56, 0.35, "metal_dk"], [0.48, 0.42, "metal"], [0.44, 0.42, "metal"]], 18)
	k.lathe(p + Vector3(0, 2.35, 0), Basis(), [[0.44, 0.0, "metal"], [0.5, 0.0, "metal"], [0.5, 0.2, "metal_dk"], [0.2, 0.34, "metal_dk"], [0.0, 0.34, "metal_dk"]], 18)
	k.cyl("tankglass", p + Vector3(0, 0.42, 0), 0.43, 0.43, 1.95, 18, 0)
	# what's in it
	k.lathe(p + Vector3(0.03, 0.85, 0), Basis(Vector3.BACK, 0.1), [[0.0, 0.0, "enam_brown"], [0.05, 0.05, "enam_brown"], [0.09, 0.3, "enam_brown"], [0.14, 0.55, "enam_brown"], [0.07, 0.72, "enam_brown"], [0.05, 0.76, "enam_brown"], [0.11, 0.86, "enam_brown"], [0.1, 1.0, "enam_brown"], [0.0, 1.06, "enam_brown"]], 9)
	for s: float in [-1.0, 1.0]:
		rod(k, p + Vector3(0.02 + s * 0.12, 1.35, 0), p + Vector3(s * 0.2, 1.02, 0.08), 0.03, "enam_brown", 6)
		rod(k, p + Vector3(s * 0.2, 1.02, 0.08), p + Vector3(s * 0.12, 0.75, 0.14), 0.022, "enam_brown", 6)
		rod(k, p + Vector3(0.05 + s * 0.04, 0.95, 0), p + Vector3(s * 0.1, 0.62, 0.1), 0.035, "enam_brown", 6)
	rod(k, p + Vector3(0.2, 2.6, -0.1), p + Vector3(0.2, 3.85, -0.1), 0.07, "metal", 9)
	rod(k, p + Vector3(-0.2, 2.6, -0.1), p + Vector3(-0.2, 3.85, -0.1), 0.05, "enam_red", 9)
	k.shape(p + Vector3(0, 1.3, 0), Vector3(0.95, 2.6, 0.95))

func _lab() -> void:
	var x := 2.9
	while x < hx - 2.0:
		_tank(x, P + 0.75)
		x += 1.75
	glow(Vector3(5.0, 1.5, P + 1.9), Color(0.45, 1.0, 0.5), 6.5)
	for e in [[-10.4, 1.2, 3.6], [-10.4, 4.4, 3.6], [-5.2, 1.6, 3.4], [10.6, 1.4, 3.6], [10.6, 4.6, 3.6], [4.4, 5.2, 3.4], [-4.6, 7.0, 3.4]]:
		_labbench(e[0], e[1], e[2])
	if room(11.2, hz - 0.9, 3.0, 1.4, 1.3):
		_console(Vector3(11.2, 0, hz - 0.7), 0.0, 2.8)
	# pipes along the ceiling, and a line on the floor you're asked to stand behind
	for q in 4:
		rod(k, Vector3(-hx, 3.55 - (q % 2) * 0.16, P + 0.35 + q * 0.17), Vector3(hx, 3.55 - (q % 2) * 0.16, P + 0.35 + q * 0.17), 0.055, ["metal", "enam_red", "green_paint", "metal"][q], 9)
	for q in 24:
		t.box("ochre" if q % 2 == 0 else "enam_black", Vector3(1.9 + (q + 0.5) * (hx - 2.6) / 24.0, 0.012, P + 1.55), Vector3((hx - 2.6) / 24.0, 0.006, 0.12), 0)
	locker_row(-hx + 0.35, 7.4, 5, PI * 0.5, "lab_white")
	var bx := -hx + 1.7
	while bx < hx - 1.2:
		if absf(bx) > 5.0:
			if room(bx, -hz + 0.4, 0.7, 0.6, 2.1):
				_rack(bx, -hz + 0.4)
			bx += 0.74
		else:
			shelves(bx, -hz + 0.35, 1.9, 2.2, "DRUGS & SODA", ["enam_brown", "cream", "glass_green"], 0.0, "metal")
			bx += 2.1
	for s: float in [-1.0, 1.0]:
		_labbench(s * hx * 0.5, (P - hz) * 0.5, 3.6)

# ---------------------------------------------------------------- Ironside: an armoury and a barracks
func _bunk(x: float, z: float) -> void:
	if not room(x, z, 1.05, 2.1, 1.9):
		return
	var p := Vector3(x, 0, z)
	for s: float in [-0.46, 0.46]:
		for e: float in [-1.0, 1.0]:
			k.box("metal_dk", p + Vector3(s, 0.92, e), Vector3(0.05, 1.84, 0.05), 0)
	for y: float in [0.42, 1.38]:
		for s: float in [-0.46, 0.46]:
			k.box("metal_dk", p + Vector3(s, y, 0), Vector3(0.04, 0.06, 2.0), 0)
		k.box("mattress", p + Vector3(0, y + 0.08, 0), Vector3(0.86, 0.13, 1.92), 0)
		k.box("canvas_green", p + Vector3(0, y + 0.16, 0.3), Vector3(0.88, 0.04, 1.25), 0, Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)))
		k.box("cloth_white", p + Vector3(0, y + 0.18, -0.74), Vector3(0.5, 0.09, 0.3), 0)
	for q in 4:
		rod(t, p + Vector3(-0.46, 0.5 + q * 0.27, 1.02), p + Vector3(-0.1, 0.5 + q * 0.27, 1.02), 0.012, "metal_dk")
	rod(t, p + Vector3(-0.1, 0.0, 1.02), p + Vector3(-0.1, 1.5, 1.02), 0.014, "metal_dk")
	k.shape(p + Vector3(0, 0.9, 0), Vector3(0.98, 1.8, 2.05))

func _armory() -> void:
	var w := 4.4
	for s: float in [-1.0, 1.0]:
		_gunwall(s * 5.2, P + 0.14, w, 1.0, 0 if s < 0.0 else 5)
		room(s * 5.2, P + 0.3, w, 0.3, 2.7, false)
	for x: float in [-13.0, -10.9, -8.8, -6.7]:
		_bunk(x, 5.2)
		if x < -8.0:
			_bunk(x, 1.6)
	for x: float in [4.4, 8.2, 12.2]:
		for z: float in [2.2, 5.2]:
			if room(x, z, 1.9, 1.5, 1.4):
				for q in 4:
					k.box("plank_dk", Vector3(x, 0.11, z - 0.5 + q * 0.33), Vector3(1.6, 0.03, 0.15), 0)
				for q in 5:
					scan("case_army", Vector3(x + (-0.4 if q % 2 == 0 else 0.4), 0.13 + (q / 4) * 0.36, z + (-0.32 if (q / 2) % 2 == 0 else 0.32)), rng.randf_range(-0.07, 0.07) + (PI if q % 3 == 0 else 0.0))
				if rng.randf() < 0.35:
					k.box("canvas_green", Vector3(x, 0.87, z), Vector3(1.75, 0.03, 0.9), 0, Basis(Vector3.UP, 0.1))
				k.shape(Vector3(x, 0.45, z), Vector3(1.7, 0.9, 1.35))
	table_round(-4.0, 8.2, 0.75, 5, true)
	desk(4.6, 8.4, 0.0, 2.0)
	locker_row(-hx * 0.55, -hz + 0.3, 14, 0.0, "door_steel")
	locker_row(hx * 0.55, -hz + 0.3, 14)
	for x: float in [-7.0, 7.0]:
		bench(x, -hz + 1.7, PI, 3.0)
	# sandbags inside the door: they were ready for company
	for s: float in [-1.0, 1.0]:
		if room(s * 3.0, hz - 1.6, 2.2, 0.6, 1.0):
			for j in 5:
				for q in 5 - j % 2:
					k.lathe(Vector3(s * 3.0 - 0.84 + (q + 0.5 * (j % 2)) * 0.42, 0.09 + j * 0.16, hz - 1.6) + Vector3(-0.22, 0, 0), Basis(Vector3.BACK, -PI * 0.5), [[0.0, 0.0, "canvas"], [0.08, 0.02, "canvas"], [0.105, 0.2, "canvas"], [0.08, 0.41, "canvas"], [0.0, 0.43, "canvas"]], 8)
			k.shape(Vector3(s * 3.0, 0.42, hz - 1.6), Vector3(2.2, 0.85, 0.5))

# ---------------------------------------------------------------- Lakeview Plaza: a mall
const SHOPS := [["RADIO BARN", "WATCHES & CLOCKS"], ["Wicks & Co.", "TAILOR"], ["PAGE TURNER", "BOOKS"], ["Sole Mates", "SHOES REPAIRED"], ["SUNNY DRUGS", "DRUGS & SODA"], ["Hats Off", "MILLINERY"], ["KID CITY", ""], ["THE PANTRY", ""]]
func _mall() -> void:
	var depth := 5.4
	var L := 6.6
	var i := 0
	for sx: float in [-1.0, 1.0]:
		var z := P + 4.6
		while z + L * 0.5 < hz - 1.0 and i < SHOPS.size():
			_shop(sx, z, L, depth, SHOPS[i][0], SHOPS[i][1])
			i += 1
			z += L + 0.3
	# the fountain, dry, and the coins still in it; planters, benches, a kiosk
	var fz := 9.0
	if room(0.0, fz, 5.0, 5.0, 1.4, false):
		var p := Vector3(0, 0, fz)
		k.lathe(p, Basis(), [[2.3, 0.0, "stone"], [2.35, 0.42, "stone"], [2.4, 0.5, "stone"], [2.05, 0.5, "stone"], [2.0, 0.42, "stone"], [1.95, 0.12, "tiles_floor"], [0.5, 0.1, "tiles_floor"], [0.45, 0.6, "stone"], [0.9, 0.85, "stone"], [1.0, 0.98, "stone"], [0.85, 0.96, "stone"], [0.3, 0.8, "stone"], [0.2, 1.3, "stone"], [0.42, 1.45, "stone"], [0.46, 1.54, "stone"], [0.1, 1.45, "stone"], [0.0, 1.62, "stone"]], 28)
		for q in 60:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.7, 1.85)
			t.cyl("brass" if q % 3 else "metal", p + Vector3(cos(a) * r, 0.125, sin(a) * r), 0.014, 0.014, 0.003, 6, 0)
		k.cols.append([_cylshape(2.35, 1.0), Transform3D(Basis(), p + Vector3(0, 0.5, 0))])
	for e in [[-4.6, 3.0], [4.6, 3.0], [-4.6, 15.0], [4.6, 15.0], [-4.6, 21.0], [4.6, 21.0]]:
		if room(e[0], e[1], 1.7, 1.7, 1.6):
			_planter(Vector3(e[0], 0, e[1]))
		bench(e[0], e[1] + 1.7, 0.0, 1.9)
	if room(0.0, 18.5, 2.4, 2.4, 2.7, false):
		_kiosk(Vector3(0, 0, 18.5))
	# the food court, back of the wall
	for x: float in [-13.0, -9.6, -6.2, 6.2, 9.6, 13.0]:
		for z: float in [P - 3.6, P - 7.2, P - 10.8]:
			table_round(x, z, 0.5, 4)
	for s: float in [-1.0, 1.0]:
		if room(s * 9.5, -hz + 1.6, 12.0, 0.8, 1.3):
			k.box("enam_cream", Vector3(s * 9.5, 0.5, -hz + 1.6), Vector3(12.0, 1.0, 0.7), 2)
			k.box("metal", Vector3(s * 9.5, 1.03, -hz + 1.6), Vector3(12.1, 0.05, 0.84), 0)
			for q in 20:
				t.box("enam_red" if q % 2 else "enam_cream", Vector3(s * 9.5 - 5.7 + q * 0.6, 0.5, -hz + 1.96), Vector3(0.6, 0.5, 0.012), 0)
			board("BURGER BARON" if s < 0.0 else "MISTER PIZZA", Vector3(s * 9.5, 2.9, -hz + 0.1), 5.0, "neon")
			for q in 4:
				put(["canned_beans", "stew", "prewar_cola", "cram"][q], Vector3(s * 9.5 - 4.0 + q * 2.4, 1.06, -hz + 1.55))

func _cylshape(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c

func _planter(p: Vector3) -> void:
	k.box("stone", p + Vector3(0, 0.3, 0), Vector3(1.5, 0.6, 1.5), 2)
	k.box("stone", p + Vector3(0, 0.6, 0), Vector3(1.62, 0.08, 1.62), 0)
	k.box("soil", p + Vector3(0, 0.645, 0), Vector3(1.34, 0.02, 1.34), 0)
	# a palm that died standing
	rod(k, p + Vector3(0, 0.6, 0), p + Vector3(0.1, 1.9, 0.05), 0.06, "log", 7)
	rod(k, p + Vector3(0.1, 1.9, 0.05), p + Vector3(0.05, 2.7, 0.0), 0.045, "log", 7)
	for q in 9:
		var a := q * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var c := p + Vector3(0.05, 2.7, 0.0)
		var m := c + Vector3(cos(a) * 0.5, 0.12, sin(a) * 0.5)
		var e := m + Vector3(cos(a) * 0.25, -0.75 - rng.randf() * 0.3, sin(a) * 0.25)
		k.tri3("canvas", c, m + Vector3(-sin(a), 0, cos(a)) * 0.07, m - Vector3(-sin(a), 0, cos(a)) * 0.07)
		k.tri3("canvas", m + Vector3(-sin(a), 0, cos(a)) * 0.07, e, m - Vector3(-sin(a), 0, cos(a)) * 0.07)

func _kiosk(p: Vector3) -> void:
	k.box("enam_navy", p + Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 2.0), 2)
	k.box("oak", p + Vector3(0, 1.03, 0), Vector3(2.2, 0.06, 2.2), 0)
	for c in [Vector2(-0.95, -0.95), Vector2(0.95, -0.95), Vector2(0.95, 0.95), Vector2(-0.95, 0.95)]:
		k.box("enam_navy", p + Vector3(c.x, 1.7, c.y), Vector3(0.08, 1.3, 0.08), 0)
	for q in 12:
		for s in 4:
			var b := Basis(Vector3.UP, s * PI * 0.5)
			k.box("cloth_red" if q % 2 else "cream", p + b * Vector3(-1.21 + q * 0.22, 2.42, 1.12), Vector3(0.22, 0.02, 0.62), 0, b * Basis(Vector3.RIGHT, 0.45))
	k.box("enam_navy", p + Vector3(0, 2.62, 0), Vector3(1.9, 0.1, 1.9), 0)
	board("INFORMATION", p + Vector3(0, 2.2, 1.45), 1.7, "painted")
	for q in 5:
		t.box("cream", p + Vector3(-0.7 + q * 0.33, 1.08, 0.8), Vector3(0.22, 0.05, 0.16), 0)

func _shop(sx: float, z: float, L: float, d: float, nm: String, trade: String) -> void:
	var xi := sx * (hx - d)          # its front
	var xm := sx * (hx - d * 0.5)
	# party walls and a fascia, the front half glass, half gone, a shutter stuck part way down
	for s: float in [-1.0, 1.0]:
		if room(xm, z + s * L * 0.5, d, 0.16, 3.6):
			k.box("paint", Vector3(xm, 1.9, z + s * L * 0.5), Vector3(d, 3.8, 0.14), 2)
	k.box(["enam_navy", "maroon", "green_paint", "enam_brown"][absi(hash(nm)) % 4], Vector3(xi, 3.25, z), Vector3(0.3, 1.1, L), 0)
	k.box("brass", Vector3(xi - sx * 0.16, 2.68, z), Vector3(0.04, 0.05, L), 0)
	board(nm, Vector3(xi - sx * 0.17, 3.25, z), L * 0.7, "neon" if absi(hash(nm)) % 2 == 0 else "painted", -sx * PI * 0.5)
	for s: float in [-1.0, 1.0]:
		var gz := z + s * (L * 0.25 + 0.42)
		var gw := L * 0.5 - 1.12
		if room(xi, gz, 0.2, gw, 2.6):
			k.box("metal_dk", Vector3(xi, 0.25, gz), Vector3(0.16, 0.5, gw), 0)
			for e: float in [-1.0, 0.0, 1.0]:
				k.box("metal_dk", Vector3(xi, 1.4, gz + e * gw * 0.5), Vector3(0.08, 2.5, 0.07), 0)
			if rng.randf() < 0.6:
				k.box("shopglass", Vector3(xi, 1.55, gz), Vector3(0.015, 2.1, gw), 0)
			else:
				for q in 5:
					k.tri3("shopglass", Vector3(xi, 0.5, gz - gw * 0.5 + q * gw / 5.0), Vector3(xi, 0.5 + rng.randf_range(0.2, 1.0), gz - gw * 0.5 + (q + rng.randf()) * gw / 5.0), Vector3(xi, 0.5, gz - gw * 0.5 + (q + 1) * gw / 5.0))
			k.shape(Vector3(xi, 1.3, gz), Vector3(0.18, 2.6, gw))
			# somebody in the window
			if trade in ["TAILOR", "MILLINERY", ""] and rng.randf() < 0.8:
				_dummy(Vector3(xi + sx * 0.75, 0, gz), -sx * PI * 0.5 + rng.randf_range(-0.4, 0.4))
	var x := sx * (hx - 0.32)
	if room(x, z, 0.5, L - 0.7, 2.4):
		shelves(x, z, L - 0.8, 2.4, trade, ["maroon", "navy", "cream", "green_paint", "ochre"], -sx * PI * 0.5, "plank_dk", 0.4, false)
	if room(xm + sx * 0.3, z + L * 0.22, 0.7, 1.9, 1.1):
		k.box("enam_cream", Vector3(xm + sx * 0.3, 0.5, z + L * 0.22), Vector3(0.6, 1.0, 1.8), 2)
		k.box("oak", Vector3(xm + sx * 0.3, 1.02, z + L * 0.22), Vector3(0.7, 0.04, 1.9), 0)
		k.box("metal_dk", Vector3(xm + sx * 0.3, 1.15, z + L * 0.3), Vector3(0.36, 0.24, 0.38), 0)
	if room(xm, z - L * 0.24, 1.0, 1.5, 1.4):
		shelves(xm - 0.22, z - L * 0.24, 1.4, 1.35, trade, ["maroon", "navy", "cream"], -PI * 0.5, "metal", 0.4, false)
		shelves(xm + 0.22, z - L * 0.24, 1.4, 1.35, trade, ["maroon", "navy", "cream"], PI * 0.5, "metal", 0.4, false)
	if rng.randf() < 0.5:
		glow(Vector3(xm, 3.0, z), Color(1.0, 0.86, 0.66), 5.5)
		k.box("lamp_white", Vector3(xm, 3.72, z), Vector3(0.24, 0.05, 1.3), 0)

# a shop's dummy, a coat still on it
func _dummy(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.cyl("metal_dk", p, 0.2, 0.18, 0.03, 14, 0)
	rod(k, p, p + Vector3(0, 0.85, 0), 0.016, "metal")
	k.lathe(p + Vector3(0, 0.8, 0), b * Basis.from_scale(Vector3(1.15, 1, 0.75)), [[0.26, 0.0, "navy"], [0.2, 0.25, "navy"], [0.17, 0.36, "navy"], [0.2, 0.58, "navy"], [0.17, 0.72, "navy"], [0.06, 0.78, "enam_cream"], [0.05, 0.84, "enam_cream"], [0.09, 0.92, "enam_cream"], [0.1, 1.02, "enam_cream"], [0.06, 1.12, "enam_cream"], [0.0, 1.14, "enam_cream"]], 14)
	for s: float in [-1.0, 1.0]:
		rod(k, p + b * Vector3(s * 0.21, 1.44, 0), p + b * Vector3(s * 0.28, 1.12, 0.03), 0.045, "navy", 8)
		rod(k, p + b * Vector3(s * 0.28, 1.12, 0.03), p + b * Vector3(s * 0.24, 0.9, 0.14), 0.035, "navy", 8)
