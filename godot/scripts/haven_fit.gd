class_name HavenFit
extends CellFit
# Build 111: Haven 12 lived in. It's the first place anyone sees, and it was eleven empty halls with some armchairs round
# the edge: two of them furnished as the wrong thing altogether (the generators' hall as a storeroom, the stores as
# bedrooms). Four hundred people live out of these rooms, so: families' bays with a
# bunk and a curtain, a school, a ward, the overseer's office with the model of the shelter in it, two cells, a mess with the
# tables laid, crops under the lamps, the water plant piped up, the generators with their exhausts and their gauges, stores in
# racks; a corridor broken by its bulkheads, with a sign over each door; and a hall behind the great door where you'd be
# stopped, hosed down and signed in. Each piece asks for its floor first (room()), so nothing stands in anybody's way.
const NAMES := [[-2, 10, "QUARTERS 1"], [-2, 21, "QUARTERS 2"], [-2, 32, "SCHOOL"], [-2, 44, "CLINIC"], [-2, 56, "OVERSEER"], [-2, 68, "SECURITY"],
	[2, 13, "MESS HALL"], [2, 28, "HYDROPONICS"], [2, 42, "WATER PLANT"], [2, 56, "GENERATORS"], [2, 68, "STORES"]]
# the old map's desks, beds, benches and shelves, which were blocks with a crate's picture on them: taken out (Game.ERASE) and
# made again here. [middle x, z in the shelter's own metres, width, depth, height]
const OLD := [[-23.6, 6.0, 1, 2, 0.5], [-23.6, 12.5, 1, 2, 0.5], [-14.0, 4.2, 1.4, 0.6, 0.8], [-10.0, 12.0, 1, 0.5, 0.8], [-24.6, 18.5, 1, 2, 0.4], [-24.6, 23.5, 1, 2, 0.4], [-15, 21, 1.4, 0.6, 0.8], [-8, 24.5, 1, 0.7, 0.8],
	[-22, 29.5, 1.1, 0.6, 0.7], [-18, 29.5, 1.1, 0.6, 0.7], [-14, 29.5, 1.1, 0.6, 0.7], [-10, 29.5, 1.1, 0.6, 0.7], [-22, 32.1, 1.1, 0.6, 0.7], [-18, 32.1, 1.1, 0.6, 0.7], [-14, 32.1, 1.1, 0.6, 0.7], [-10, 32.1, 1.1, 0.6, 0.7],
	[-22, 34.7, 1.1, 0.6, 0.7], [-18, 34.7, 1.1, 0.6, 0.7], [-14, 34.7, 1.1, 0.6, 0.7], [-10, 34.7, 1.1, 0.6, 0.7],
	[-23, 41, 1, 2, 0.5], [-19, 41, 1, 2, 0.5], [-15, 41, 1, 2, 0.5], [-25.4, 47, 0.6, 2.4, 2], [-8, 47.5, 2.4, 0.8, 0.9], [-14, 55, 2.2, 0.8, 0.8], [-25.6, 53, 0.4, 1.8, 2], [-25.6, 58, 0.4, 1.8, 2], [-20, 61.3, 1.6, 0.6, 1.1],
	[-25.5, 64, 0.6, 0.9, 2.1], [-25.5, 65, 0.6, 0.9, 2.1], [-25.5, 66, 0.6, 0.9, 2.1], [-25.5, 67, 0.6, 0.9, 2.1], [-25.5, 68, 0.6, 0.9, 2.1], [-14, 73.5, 3, 0.3, 1.6], [-8.2, 66, 0.1, 0.1, 2.4], [-5.7, 66, 0.1, 0.1, 2.4],
	[7, 6, 2, 2.1, 0.8], [13, 6, 2, 2.1, 0.8], [19, 6, 2, 2.1, 0.8], [7, 11, 2, 2.1, 0.8], [13, 11, 2, 2.1, 0.8], [19, 11, 2, 2.1, 0.8], [14, 17.8, 14, 0.8, 1], [14, 21.2, 14, 0.6, 2.2], [24.6, 19, 1.2, 1.4, 2],
	[6, 63.4, 1.8, 0.4, 2], [10.2, 63.4, 1.8, 0.4, 2], [14.4, 63.4, 1.8, 0.4, 2], [18.6, 63.4, 1.8, 0.4, 2], [8.2, 70.4, 1.4, 1.8, 0.95], [12.2, 70.4, 1.4, 1.8, 0.95], [16.2, 70.4, 1.4, 1.8, 0.95], [20.2, 70.4, 1.4, 1.8, 0.95],
	[-10.5, 80, 1.2, 4, 0.5], [10.5, 80, 1.2, 4, 0.5], [-10.5, 84, 0.9, 0.9, 1], [10.5, 84, 0.9, 0.9, 1]]
# (a piece goes when every corner of it's inside, so these start under the floor; the floor's own slabs are far too big to be)
# (what was drawn is bigger than what was solid, and had stools and rugs by it that weren't solid at all: where a room was full
# of them the whole floor's cleared) [x0, x1, z0, z1, top]
const CLEARED := [[-23.7, -8.3, 28.4, 36.2, 1.4], [5.2, 20.8, 4.0, 12.9, 1.3], [6.4, 21.8, 16.7, 21.72, 2.7], [23.7, 25.4, 18.0, 20.0, 2.4], [-24.2, -13.6, 39.4, 42.6, 1.3], [-17.6, -10.4, 53.2, 58.4, 1.3],
	[4.6, 21.7, 62.9, 64.2, 2.6], [6.6, 21.6, 68.6, 71.8, 1.9], [-11.8, -8.8, 77.4, 85.2, 1.9], [8.8, 11.8, 77.4, 85.2, 1.9]]
static func old_boxes(O: Vector3) -> Array:
	var a := []
	for e in OLD:
		var top := float(e[4]) + 0.55
		a.append(AABB(O + Vector3(float(e[0]) - float(e[2]) * 0.5 - 0.24, -0.06, float(e[1]) - float(e[3]) * 0.5 - 0.24), Vector3(float(e[2]) + 0.48, top, float(e[3]) + 0.48)))
	for e in CLEARED:
		a.append(AABB(O + Vector3(float(e[0]), -0.06, float(e[2])), Vector3(float(e[1]) - float(e[0]), float(e[4]), float(e[3]) - float(e[2]))))
	# what stood in the crop beds, and the green tubes over them
	a.append(AABB(O + Vector3(4.6, 0.3, 23.6), Vector3(18.8, 1.5, 7.8)))
	a.append(AABB(O + Vector3(4.6, 2.2, 23.6), Vector3(18.8, 1.2, 7.8)))
	return a

var lanes: Array = []
var H := 3.5

static func suit(fu: Furnish, i: int, rect: Rect2, door: Vector2, y: float) -> HavenFit:
	var c := HavenFit.new()
	c.f = fu
	c.rng.seed = hash("haven%d" % i)
	c._frame(rect, y)
	var d := door - Vector2(c.o.x, c.o.z)
	c.lanes.append(Rect2(d - Vector2(1.7, 1.25), Vector2(3.4, 2.5)))
	c.lanes.append(Rect2(Vector2(minf(d.x, 0.0), d.y - 0.75), Vector2(absf(d.x), 1.5)))
	match i:
		0: c._quarters()
		1: c._quarters2()
		2: c._school()
		3: c._ward()
		4: c._office()
		5: c._watch()
		6: c._mess()
		7: c._crops()
		8: c._water()
		9: c._power()
		10: c._stores()
	c._done(fu.root)
	return c

func _frame(rect: Rect2, y: float) -> void:
	o = Vector3(rect.get_center().x, y, rect.get_center().y)
	hx = rect.size.x * 0.5 - 0.02
	hz = rect.size.y * 0.5 - 0.02
	P = -1000.0
	k = Frontier.Kit.new()
	t = k.trim()
	t.reach = 24.0
	n = Node3D.new()
	n.name = "Fittings"
	n.add_to_group("haven_fit")
	for s in Game.region.get("solids", []):
		if float(s[4]) <= -900.0 or absf((float(s[0]) + float(s[1])) * 0.5 - o.x) > hx + 0.3 or absf((float(s[2]) + float(s[3])) * 0.5 - o.z) > hz + 0.3 or float(s[5]) < y + 0.2:
			continue
		if maxf(float(s[1]) - float(s[0]), float(s[3]) - float(s[2])) > 8.0 and minf(float(s[1]) - float(s[0]), float(s[3]) - float(s[2])) < 0.5:
			continue
		solids.append(Rect2(float(s[0]) - o.x, float(s[2]) - o.z, float(s[1]) - float(s[0]), float(s[3]) - float(s[2])))
	for q in Game.region.get("npcs", []) + Game.W.get("points", []) + Game.W.get("chests", []) + Game.W.get("terminals", []):
		people.append(Vector2(float(q.x) - o.x, float(q.z) - o.z))

func _done(root: Node3D) -> void:
	_hang()
	_stacked()
	root.add_child(n)
	n.position = o
	k.commit(n)
	if OS.has_environment("CELLFIT"):
		print("HAVENFIT %s: %d in, %d refused\n   %s" % [str(o), fixed.size(), refused.size(), "\n   ".join(refused)])

func room(x: float, z: float, w: float, d: float, top := 1.0, lane := true, near := 0.75) -> bool:
	var r := Rect2(x - w * 0.5, z - d * 0.5, w, d)
	var bad := ""
	if r.position.x < -hx - 0.05 or r.end.x > hx + 0.05 or r.position.y < -hz - 0.05 or r.end.y > hz + 0.05:
		bad = "outside"
	if lane:
		for l: Rect2 in lanes:
			if l.intersects(r):
				bad = "the way through"
	for s: Rect2 in solids:
		if s.grow(-0.03).intersects(r):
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
	if f:
		var wc := Vector2(o.x + x, o.z + z)
		f.taken.append(Rect2(wc - Vector2(w, d) * 0.5, Vector2(w, d)))
		f.obbs.append([wc, Vector2(w, d) * 0.5, 0.0, f.fy, f.fy + top, n, "fitting"])
		if top > 1.15:
			f.tall.append(Rect2(wc - Vector2(w, d) * 0.5, Vector2(w, d)))
		f.fixed.append(Rect2(wc - Vector2(w, d) * 0.5, Vector2(w, d)))
	return true

# ---------------------------------------------------------------- shared
# a pipe with its collars, along one axis, hung from the ceiling every three metres
func _pipe(a: Vector3, b: Vector3, r: float, m: String, hung_ := true) -> void:
	rod(k, a, b, r, m, 10)
	var d := b - a
	var L := d.length()
	var u := d / L
	var q := 1.2
	while q < L - 0.3:
		var c := a + u * q
		rod(t, c - u * 0.05, c + u * 0.05, r * 1.28, "metal_dk", 10)
		if hung_ and absf(u.y) < 0.1:
			rod(t, c, Vector3(c.x, H + 0.04, c.z), 0.009, "metal_dk", 4)
		q += 3.0

func _valve(p: Vector3, nn: Vector3, m := "enam_red") -> void:
	rod(t, p, p + nn * 0.14, 0.014, "metal", 6)
	var b := Basis(Quaternion(Vector3.UP, nn))
	t.lathe(p + nn * 0.14, b, [[0.075, -0.01, m], [0.092, 0.0, m], [0.075, 0.01, m], [0.068, 0.0, m], [0.075, -0.01, m]], 14)
	for i in 3:
		t.box(m, p + nn * 0.14, Vector3(0.15, 0.012, 0.016), 0, b * Basis(Vector3.UP, i * PI / 3.0))

func _gauge(p: Vector3, nn: Vector3, r := 0.07) -> void:
	var b := Basis(Quaternion(Vector3.UP, nn))
	t.cyl("metal_dk", p, r * 1.15, r * 1.15, 0.03, 14, 0, b)
	t.cyl("cream", p + nn * 0.03, r, r, 0.004, 14, 0, b)
	t.box("enam_red", p + nn * 0.037, Vector3(0.008, 0.004, r * 1.3), 0, b * Basis(Vector3.UP, rng.randf_range(-1.2, 1.2)))

func _rug(x: float, z: float, w: float, d: float, m := "maroon", m2 := "ochre", yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box(m, Vector3(x, 0.014, z), Vector3(w, 0.012, d), 0, b)
	for s: float in [-1.0, 1.0]:
		t.box(m2, Vector3(x, 0.0215, z) + b * Vector3(0, 0, s * (d * 0.5 - 0.14)), Vector3(w - 0.16, 0.003, 0.05), 0, b)
		t.box(m2, Vector3(x, 0.0215, z) + b * Vector3(s * (w * 0.5 - 0.14), 0, 0), Vector3(0.05, 0.003, d - 0.24), 0, b)

func _partition(a: Vector3, b: Vector3, h := 2.2) -> void:
	var d := b - a
	var L := d.length()
	var bs := Basis(Vector3.UP, atan2(-d.z, d.x))
	var c := (a + b) * 0.5
	k.box("green_paint", c + Vector3(0, 0.55, 0), Vector3(L, 1.1, 0.07), 0, bs)
	k.box("cream", c + Vector3(0, (h + 1.1) * 0.5, 0), Vector3(L, h - 1.1, 0.055), 0, bs)
	k.box("metal_dk", c + Vector3(0, 1.1, 0), Vector3(L, 0.05, 0.085), 0, bs)
	k.box("metal_dk", c + Vector3(0, h, 0), Vector3(L, 0.05, 0.085), 0, bs)
	for e: Vector3 in [a, b]:
		k.box("metal_dk", e + Vector3(0, h * 0.5, 0), Vector3(0.09, h, 0.09), 0, bs)
	k.shape(c + Vector3(0, h * 0.5, 0), Vector3(L, h, 0.1), bs)

# a lamp on a flex with a tin shade
func _pendant(p: Vector3, m := "enam_green", col := Color(1.0, 0.82, 0.58), r := 5.0, lit := true) -> void:
	rod(t, Vector3(p.x, H + 0.04, p.z), p + Vector3(0, 0.16, 0), 0.007, "dark", 4)
	k.lathe(p, Basis(), [[0.2, 0.0, m], [0.205, 0.012, m], [0.07, 0.13, m], [0.035, 0.18, "metal_dk"], [0.0, 0.18, "metal_dk"]], 16)
	k.lathe(p, Basis(), [[0.0, -0.02, "warm" if lit else "cream"], [0.045, 0.01, "warm" if lit else "cream"], [0.05, 0.05, "warm" if lit else "cream"], [0.0, 0.08, "cream"]], 9)
	if lit:
		glow(p - Vector3(0, 0.2, 0), col, r)

func _dresser(x: float, z: float, yaw: float, w := 0.9) -> bool:
	var side := absf(sin(yaw)) > 0.5
	if not room(x, z, 0.5 if side else w, w if side else 0.5, 1.0):
		return false
	var b := Basis(Vector3.UP, yaw)
	var p := Vector3(x, 0, z)
	k.box("oak", p + Vector3(0, 0.42, 0), Vector3(w, 0.78, 0.44), 0, b)
	k.box(DARK, p + Vector3(0, 0.83, 0), Vector3(w + 0.05, 0.035, 0.48), 0, b)
	for q in 3:
		t.box(DARK, p + b * Vector3(0, 0.2 + q * 0.25, 0.225), Vector3(w - 0.08, 0.215, 0.015), 0, b)
		for s: float in [-0.22, 0.22]:
			t.box("brass", p + b * Vector3(s * w, 0.2 + q * 0.25, 0.24), Vector3(0.07, 0.018, 0.018), 0, b)
	k.shape(p + Vector3(0, 0.42, 0), Vector3(w, 0.85, 0.46), b)
	# what a family keeps on top
	match rng.randi() % 4:
		0: scan("mantel_clock_01", p + b * Vector3(-0.1, 0.848, 0), yaw)
		1: scan("alarm_clock_01", p + b * Vector3(0.12, 0.848, 0.04), yaw + 0.3)
		2: scan("vintage_suitcase", p + b * Vector3(0, 0.848, 0), yaw, 0.8)
		3:
			for q in 5:
				t.box(["maroon", "navy", "enam_brown", "green_paint", "cream"][q], p + b * Vector3(-0.2 + q * 0.045, 0.955, -0.06), Vector3(0.036, 0.2 + 0.02 * (q % 3), 0.14), 0, b * Basis(Vector3.BACK, 0.12 if q == 4 else 0.0))
	return true

func _pictures(x: float, z: float, nn: Vector3, cnt := 3) -> void:
	var u := nn.cross(Vector3.UP)
	for q in cnt:
		var c := Vector3(x, 1.55 + rng.randf_range(-0.12, 0.2), z) + u * ((q - (cnt - 1) * 0.5) * 0.42 + rng.randf_range(-0.05, 0.05))
		var b := Basis(Vector3.UP, atan2(nn.x, nn.z)) * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05))
		var w := rng.randf_range(0.2, 0.3)
		t.box(["oak", "enam_black", "brass"][rng.randi() % 3], c + nn * 0.012, Vector3(w, w * 1.25, 0.022), 0, b)
		paper(c + nn * 0.026, nn, w * 0.84, w * 1.08)

# a family's bay along a wall: x0..x1, side the wall it backs onto
func _bay(x0: float, x1: float, side: float, i: int) -> void:
	var zb := side * (hz - 0.06)
	var zf := side * (hz - 3.0)
	if room(x1, (zb + zf) * 0.5, 0.1, 2.9, 2.2, true, -1.0):
		_partition(Vector3(x1, 0, zf), Vector3(x1, 0, zb))
	var bx := x1 - 0.62 if i % 2 == 0 else x0 + 0.62
	_bunk(bx, side * (hz - 1.12))
	var ox := x0 + 0.6 if i % 2 == 0 else x1 - 0.6
	_dresser(ox, side * (hz - 0.32), 0.0 if side < 0.0 else PI)
	locker_row(ox + (0.05 if i % 2 == 0 else -0.05), side * (hz - 2.45), 1, PI * 0.5 if i % 2 == 0 else -PI * 0.5, ["door_steel", "green_paint", "enam_navy"][i % 3])
	_rug((x0 + x1) * 0.5, side * (hz - 1.75), 1.3, 1.9, ["maroon", "enam_navy", "enam_brown", "enam_green"][i % 4], "ochre", rng.randf_range(-0.12, 0.12))
	_pictures((x0 + x1) * 0.5, zb - side * 0.02, Vector3(0, 0, -side), 2 + i % 2)
	var c0 := x0 + 0.12
	var c1 := lerpf(x0, x1, [0.35, 0.62, 0.3, 0.5][i % 4])
	_curtain(Vector3(c0, 0, zf), Vector3(c1, 0, zf), ["canvas", "cloth_red", "canvas_green", "cloth_white"][i % 4])
	rod(k, Vector3(x0, 2.35, zf), Vector3(x1, 2.35, zf), 0.014, "metal", 6)
	if i % 3 == 0:
		_pendant(Vector3((x0 + x1) * 0.5, 2.3, side * (hz - 1.6)), ["enam_green", "enam_red"][i % 2], Color(1.0, 0.78, 0.5), 4.5)
	else:
		_pendant(Vector3((x0 + x1) * 0.5, 2.3, side * (hz - 1.6)), "enam_green", Color.WHITE, 0.0, false)

# the shelter's own signs: enamelled plates with a line round them and plain lettering (nobody down here nails up planks)
func _number(txt: String, p: Vector3, w: float, yaw := 0.0, plate_ := "enam_cream", ink := Color(0.07, 0.1, 0.09)) -> void:
	var b := Basis(Vector3.UP, yaw)
	var size := clampf(w / (txt.length() * 0.6 + 0.8), 0.07, 0.34)
	var h := size * 1.55
	k.box(plate_, p, Vector3(w, h, 0.018), 0, b)
	for s: float in [-1.0, 1.0]:
		t.box("enam_green", p + b * Vector3(0, s * (h * 0.5 - 0.014), 0.0095), Vector3(w - 0.02, 0.009, 0.002), 0, b)
		t.cyl("metal", p + b * Vector3(s * (w * 0.5 - 0.022), 0, 0.008), 0.008, 0.007, 0.004, 6, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
	var l := Signs._label(txt, "type", Signs.fit(txt, "type", size, w - 0.1, h * 0.86))
	l.modulate = ink
	l.position = p + b * Vector3(0, 0, 0.0125)
	l.rotation.y = yaw
	l.visibility_range_end = 40.0
	n.add_child(l)

# ---------------------------------------------------------------- the rooms
func _quarters() -> void:
	var xs := [-11.6, -8.3, -5.0, -1.7, 1.6, 4.9, 8.2]
	for i in xs.size() - 1:
		_bay(xs[i], xs[i + 1], -1.0, i)
		if xs[i + 1] < 7.0:
			_bay(xs[i], xs[i + 1], 1.0, i + 3)
	# between them, the street: a table where the neighbours sit, washing, a child's things
	table_round(-3.2, 0.2, 0.55, 4, true)
	table_round(-7.6, -0.6, 0.5, 3)
	_rug(2.4, -1.9, 2.6, 1.8, "enam_brown", "cream")
	for e in [[-0.9, "enam_red"], [1.0, "enam_navy"], [1.9, "ochre"]]:
		t.box(e[1], Vector3(2.4 + float(e[0]) * 0.5, 0.075, -1.9 + float(e[0]) * 0.2), Vector3(0.11, 0.11, 0.11), 0, Basis(Vector3.UP, float(e[0])))
	bench(6.2, -3.4, 0.0, 1.7)
	_wash(Vector3(-10.4, 2.35, 1.2), Vector3(-5.2, 2.35, 1.5))

# washing on a line across a room
func _wash(a: Vector3, b: Vector3) -> void:
	rod(t, a, b, 0.006, "cream", 4)
	var d := (b - a)
	var L := d.length()
	var u := d / L
	var q := 0.5
	while q < L - 0.4:
		var w := rng.randf_range(0.34, 0.6)
		var h := rng.randf_range(0.4, 0.75)
		k.box(["cloth_white", "canvas_green", "cloth_red", "cream", "navy"][rng.randi() % 5], a + u * (q + w * 0.5) - Vector3(0, h * 0.5, 0), Vector3(w, h, 0.012), 0, Basis(Vector3.UP, atan2(-u.z, u.x) + rng.randf_range(-0.12, 0.12)))
		q += w + rng.randf_range(0.08, 0.3)

func _quarters2() -> void:
	var xs := [-11.6, -8.3, -5.0, -1.7, 1.6, 4.9, 8.2]
	for i in xs.size() - 1:
		_bay(xs[i], xs[i + 1], -1.0, i + 1)
	# the other side's shared: the table with the sewing on it, the wireless and the good chairs round it, books
	var z := hz - 1.5
	if room(-6.6, z, 2.4, 1.6, 0.9):
		var p := Vector3(-6.6, 0, z)
		k.box("oak", p + Vector3(0, 0.75, 0), Vector3(2.0, 0.045, 0.85), 0)
		for s: float in [-0.92, 0.92]:
			for e: float in [-0.36, 0.36]:
				k.box("oak", p + Vector3(s, 0.37, e), Vector3(0.07, 0.74, 0.07), 0)
		k.shape(p + Vector3(0, 0.39, 0), Vector3(2.0, 0.78, 0.85))
		# the machine: a black arm over its bed, a wheel at the end, somebody's trousers under the needle
		k.box("oak", p + Vector3(0.45, 0.8, 0), Vector3(0.44, 0.05, 0.2), 0)
		k.box("enam_black", p + Vector3(0.6, 0.93, 0), Vector3(0.07, 0.22, 0.07), 0)
		k.box("enam_black", p + Vector3(0.45, 1.02, 0), Vector3(0.36, 0.06, 0.06), 0)
		k.box("enam_black", p + Vector3(0.29, 0.94, 0), Vector3(0.05, 0.16, 0.05), 0)
		t.cyl("metal", p + Vector3(0.64, 0.98, 0), 0.06, 0.06, 0.025, 12, 0, Basis(Vector3.BACK, -PI * 0.5))
		k.box("canvas_green", p + Vector3(0.12, 0.8, 0.1), Vector3(0.7, 0.03, 0.5), 0, Basis(Vector3.UP, 0.3))
		for q in 5:
			t.cyl(["cloth_red", "navy", "cream", "ochre", "enam_green"][q], p + Vector3(-0.75 + q * 0.07, 0.773, -0.25), 0.022, 0.022, 0.05, 8, 0)
		DreamFit.chair(k, p + Vector3(0.4, 0, -0.7), 0.0, "cloth_red")
		DreamFit.chair(k, p + Vector3(-0.5, 0, 0.62), PI, "hide")
	if room(-0.4, z, 3.6, 2.4, 1.0):
		_rug(-0.4, z, 3.2, 2.2, "maroon", "ochre")
		DreamFit.armchair(k, Vector3(-1.6, 0, z + 0.4), PI * 0.62, "hide")
		DreamFit.armchair(k, Vector3(0.8, 0, z + 0.4), -PI * 0.62, "maroon")
		_wireless(Vector3(-0.4, 0, z + 0.95), PI)
	shelves(6.4, hz - 0.25, 2.4, 2.1, "BOOKS", ["maroon", "navy", "enam_brown", "green_paint", "cream"], PI, "oak", 0.36)
	table_round(3.9, 3.2, 0.5, 3)
	_pictures(-6.6, hz - 0.03, Vector3(0, 0, -1), 4)
	_pendant(Vector3(-0.4, 2.35, z), "enam_red", Color(1.0, 0.76, 0.48), 6.0)
	_pendant(Vector3(-6.6, 2.3, z), "enam_green", Color(1.0, 0.82, 0.58), 5.0)

func _wireless(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box(DARK, p + Vector3(0, 0.5, 0), Vector3(0.75, 1.0, 0.36), 0, b)
	k.box("hide", p + b * Vector3(0, 0.38, 0.185), Vector3(0.6, 0.5, 0.01), 0, b)
	for q in 7:
		t.box(DARK, p + b * Vector3(-0.24 + q * 0.08, 0.38, 0.195), Vector3(0.016, 0.5, 0.016), 0, b)
	t.box("warm", p + b * Vector3(0, 0.78, 0.185), Vector3(0.36, 0.1, 0.01), 0, b)
	for s: float in [-0.26, 0.26]:
		t.cyl("brass", p + b * Vector3(s, 0.78, 0.18), 0.03, 0.03, 0.03, 10, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
	k.shape(p + Vector3(0, 0.5, 0), Vector3(0.78, 1.0, 0.4), b)

func _school() -> void:
	# the board across the end the desks face, what was taught on it last; her desk; the alphabet; maps; the library
	var zb := hz - 0.05
	k.box("oak", Vector3(-1.0, 1.65, zb - 0.02), Vector3(5.4, 1.5, 0.05), 0)
	k.box("enam_green", Vector3(-1.0, 1.65, zb - 0.05), Vector3(5.2, 1.3, 0.03), 0)
	k.box("oak", Vector3(-1.0, 0.92, zb - 0.09), Vector3(5.4, 0.04, 0.12), 0)
	for q in 6:
		t.box(["cream", "cream", "ochre"][q % 3], Vector3(-2.6 + q * 0.5, 0.95, zb - 0.09), Vector3(0.08, 0.014, 0.014), 0, Basis(Vector3.UP, q * 0.7))
	var chalk := Label3D.new()
	chalk.text = "WHAT IS A HORIZON?\nHow far is it?   Does it end?"
	chalk.font_size = 64
	chalk.pixel_size = 0.0036
	chalk.modulate = Color(0.86, 0.87, 0.82, 0.85)
	chalk.outline_size = 0
	chalk.shaded = true
	chalk.position = Vector3(-1.0, 1.75, zb - 0.075)
	chalk.rotation.y = PI
	chalk.visibility_range_end = 22.0
	n.add_child(chalk)
	for q in 26:          # the letters, along the top of the wall
		var c := Vector3(5.1 - q * 0.46, 2.72, zb - 0.02)
		t.box(["cream", "enam_red", "cream", "enam_navy", "cream", "ochre"][q % 6], c, Vector3(0.36, 0.36, 0.01), 0)
		var l := Label3D.new()
		l.text = char(65 + q)
		l.font_size = 72
		l.pixel_size = 0.0034
		l.modulate = Color(0.08, 0.07, 0.06) if q % 2 == 0 else Color(0.9, 0.88, 0.8)
		l.outline_size = 0
		l.shaded = true
		l.position = c + Vector3(0, 0, -0.008)
		l.rotation.y = PI
		l.visibility_range_end = 14.0
		n.add_child(l)
	desk(4.4, hz - 1.7, 0.0, 1.5)
	# a globe with a sea on it, of a world none of them have seen
	if room(6.4, hz - 0.7, 0.6, 0.6, 1.2):
		var g := Vector3(6.4, 0, hz - 0.7)
		k.lathe(g, Basis(), [[0.2, 0.0, DARK], [0.18, 0.04, DARK], [0.03, 0.08, DARK], [0.03, 0.7, DARK], [0.07, 0.74, "brass"], [0.0, 0.76, "brass"]], 12)
		var pr := []
		for q in 13:
			var a := PI * q / 12.0
			pr.append([sin(a) * 0.23, -cos(a) * 0.23, "enam_navy" if q % 5 != 2 else "ochre"])
		k.lathe(g + Vector3(0, 1.0, 0), Basis(Vector3.BACK, 0.4), pr, 18)
		k.shape(g + Vector3(0, 0.6, 0), Vector3(0.45, 1.2, 0.45))
	# their desks: a sloped lid on an iron frame, the seat joined on, a book left open on some
	for dz: float in [-2.5, 0.1, 2.7]:
		for dx: float in [-8.0, -4.0, 0.0, 4.0]:
			if not room(dx, dz - 0.25, 1.2, 1.2, 0.8, true, 0.35):
				continue
			var p := Vector3(dx, 0, dz)
			k.box("oak", p + Vector3(0, 0.71, 0.0), Vector3(1.1, 0.035, 0.5), 0, Basis(Vector3.RIGHT, -0.14))
			k.box("oak", p + Vector3(0, 0.755, 0.27), Vector3(1.1, 0.03, 0.12), 0)
			k.box(DARK, p + Vector3(0, 0.63, 0.03), Vector3(1.04, 0.11, 0.42), 0)
			k.box("oak", p + Vector3(0, 0.43, -0.56), Vector3(1.05, 0.035, 0.28), 0)
			for q in 2:
				k.box("oak", p + Vector3(0, 0.62 + q * 0.14, -0.71 - q * 0.02), Vector3(1.05, 0.09, 0.022), 0)
			for s: float in [-0.46, 0.46]:
				k.box("enam_black", p + Vector3(s, 0.32, 0.06), Vector3(0.035, 0.62, 0.05), 0)
				k.box("enam_black", p + Vector3(s, 0.4, -0.66), Vector3(0.035, 0.8, 0.045), 0, Basis(Vector3.RIGHT, -0.06))
				k.box("enam_black", p + Vector3(s, 0.03, -0.28), Vector3(0.04, 0.05, 0.95), 0)
			t.cyl("enam_white", p + Vector3(0.42, 0.765, 0.27), 0.022, 0.02, 0.02, 9, 0)
			k.shape(p + Vector3(0, 0.38, 0.02), Vector3(1.1, 0.76, 0.5))
			k.shape(p + Vector3(0, 0.23, -0.56), Vector3(1.05, 0.46, 0.3))
			if rng.randf() < 0.75:
				t.box("cream", p + Vector3(rng.randf_range(-0.25, 0.1), 0.738, -0.02), Vector3(0.3, 0.012, 0.2), 0, Basis(Vector3.RIGHT, -0.14) * Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
			if rng.randf() < 0.6:
				t.box(["maroon", "navy", "enam_brown"][rng.randi() % 3], p + Vector3(0.3, 0.75, 0.0), Vector3(0.16, 0.035, 0.22), 0, Basis(Vector3.RIGHT, -0.14) * Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)))
	for x: float in [-8.6, -5.6, 2.4, 5.4]:
		shelves(x, -hz + 0.24, 2.4, 1.35, "BOOKS", ["maroon", "navy", "enam_brown", "green_paint", "cream", "ochre"], 0.0, "oak", 0.36)
	for q in 9:          # what they've drawn: the sun, mostly
		paper(Vector3(-10.2 + q * 0.62, 1.75 + 0.08 * (q % 2), -hz + 0.04), Vector3(0, 0, 1), 0.36, 0.28)
	for q in 5:
		var w := -hz + 1.6 + q * 1.5
		paper(Vector3(-hx + 0.04, 1.7, w), Vector3(1, 0, 0), 1.1, 0.8)
	# the planets, on threads
	for e in [[0.3, "ochre", 0.17], [1.0, "enam_brown", 0.05], [1.45, "cream", 0.08], [1.95, "enam_navy", 0.085], [2.4, "enam_red", 0.06], [3.1, "plank", 0.14]]:
		var c := Vector3(-3.0 + float(e[0]), 2.75 - 0.05 * float(e[0]), -1.0 + float(e[0]) * 0.35)
		rod(t, Vector3(c.x, H, c.z), c, 0.003, "cream", 3)
		var pr := []
		for q in 9:
			pr.append([sin(PI * q / 8.0) * float(e[2]), -cos(PI * q / 8.0) * float(e[2]), e[1]])
		t.lathe(c, Basis(), pr, 12)
	_rug(8.6, 3.6, 3.0, 2.2, "enam_navy", "ochre")
	for s: float in [-6.5, 0.0, 6.5]:
		_pendant(Vector3(s, 2.55, 0.4), "enam_green", Color(1.0, 0.88, 0.68), 6.5)

func _ward() -> void:
	# curtains between the beds and two more beds; a drip at each; the table, the lamp and the tray; the drugs behind glass
	for x: float in [-11.0, -7.0, -3.0, 1.0, 4.6]:
		if room(x, -hz + 1.0, 0.1, 2.0, 2.35, true, 0.3):
			_curtain(Vector3(x, 0, -hz + 0.12), Vector3(x, 0, -hz + rng.randf_range(1.7, 2.3)))
	for x: float in [-9.0, -5.0, -1.0, 2.8, 6.4]:
		if room(x, -hz + 1.05, 1.0, 2.0, 1.1):
			_bed(Vector3(x, 0, -hz + 1.05), 0.0)
	for x: float in [-8.2, -4.2, -0.2, 3.6, 7.2]:
		if room(x, -hz + 0.35, 0.45, 0.45, 1.9, true, 0.3):
			_drip(Vector3(x, 0, -hz + 0.35))
	for x: float in [-9.0, -5.0, -1.0, 2.8, 6.4]:          # the chart, and the light over each
		paper(Vector3(x, 1.45, -hz + 0.05), Vector3(0, 0, 1), 0.26, 0.34)
		k.box("enam_white", Vector3(x, 2.1, -hz + 0.1), Vector3(0.6, 0.09, 0.14), 0)
		k.box("lamp_white", Vector3(x, 2.05, -hz + 0.11), Vector3(0.54, 0.015, 0.1), 0)
	var ox := -5.4
	var oz := 1.6
	if room(ox, oz, 1.4, 2.3, 1.1):
		var p := Vector3(ox, 0, oz)
		k.lathe(p, Basis(), [[0.3, 0.0, "enam_white"], [0.28, 0.06, "enam_white"], [0.11, 0.1, "metal"], [0.11, 0.72, "metal"], [0.2, 0.74, "metal"]], 14)
		k.box("metal", p + Vector3(0, 0.78, 0), Vector3(0.62, 0.05, 1.95), 0)
		k.box("hide", p + Vector3(0, 0.84, 0.0), Vector3(0.58, 0.08, 1.3), 0)
		k.box("hide", p + Vector3(0, 0.88, -0.8), Vector3(0.4, 0.08, 0.32), 0, Basis(Vector3.RIGHT, 0.25))
		k.shape(p + Vector3(0, 0.45, 0), Vector3(0.65, 0.9, 1.95))
		rod(k, p + Vector3(0, H + 0.03, 0), p + Vector3(0, 2.35, 0), 0.03, "metal", 8)
		k.lathe(p + Vector3(0, 2.1, 0), Basis(), [[0.4, 0.0, "enam_white"], [0.41, 0.05, "enam_white"], [0.24, 0.2, "enam_white"], [0.06, 0.28, "metal"], [0.0, 0.29, "metal"]], 18)
		for a in 6:
			k.cyl("lamp_white", p + Vector3(cos(a * TAU / 6.0) * 0.24, 2.09, sin(a * TAU / 6.0) * 0.24), 0.06, 0.06, 0.03, 10, 0)
		glow(p + Vector3(0, 1.95, 0), Color(0.95, 1.0, 0.98), 5.5)
		k.box("tiles_white", p + Vector3(0, 0.012, 0), Vector3(3.4, 0.014, 3.2), 0)
	if room(ox + 1.3, oz - 0.2, 0.6, 0.9, 1.0):
		var p := Vector3(ox + 1.3, 0, oz - 0.2)
		for c in [Vector2(-0.2, -0.32), Vector2(0.2, -0.32), Vector2(0.2, 0.32), Vector2(-0.2, 0.32)]:
			rod(t, p + Vector3(c.x, 0.04, c.y), p + Vector3(c.x, 0.86, c.y), 0.011, "metal")
		for y: float in [0.3, 0.86]:
			k.box("metal", p + Vector3(0, y, 0), Vector3(0.46, 0.02, 0.7), 0)
		for q in 7:
			t.box("metal", p + Vector3(rng.randf_range(-0.04, 0.04), 0.88, -0.24 + q * 0.08), Vector3(0.18, 0.008, 0.014), 0)
		k.shape(p + Vector3(0, 0.45, 0), Vector3(0.46, 0.9, 0.7))
	for x: float in [-8.4, -5.0, -1.6]:
		if room(x, hz - 0.28, 1.5, 0.45, 2.0):
			k.box("enam_white", Vector3(x, 1.0, hz - 0.05), Vector3(1.46, 1.96, 0.04), 0)
			for s: float in [-0.72, 0.0, 0.72]:
				k.box("enam_white", Vector3(x + s, 1.0, hz - 0.28), Vector3(0.04, 1.96, 0.42), 0)
			for j in 5:
				k.box("enam_white", Vector3(x, 0.08 + j * 0.46, hz - 0.28), Vector3(1.46, 0.03, 0.42), 0)
				if j < 4:
					DreamFit.shelf(t, "DRUGS & SODA", ["enam_brown", "glass_green", "cream"], Vector3(x, 0.096 + j * 0.46, hz - 0.28), 1.4, Vector3(0, 0, -1), rng)
			k.shape(Vector3(x, 1.0, hz - 0.28), Vector3(1.5, 2.0, 0.44))
	_plain_desk(6.0, 3.4, 2.2)
	t.lathe(Vector3(5.3, 0.79, 3.4), Basis(), [[0.05, 0.0, "enam_white"], [0.1, 0.05, "enam_white"], [0.11, 0.055, "enam_white"], [0.09, 0.03, "metal"], [0.0, 0.03, "metal"]], 12)
	scan("medical_box", Vector3(6.6, 0.79, 3.45), 0.3)
	bench(9.6, -hz + 0.4, 0.0, 2.2)
	bench(9.8, hz - 0.4, PI, 2.2)
	k.box("enam_red", Vector3(1.6, 1.95, hz - 0.05), Vector3(0.62, 0.18, 0.03), 0)
	k.box("enam_red", Vector3(1.6, 1.95, hz - 0.05), Vector3(0.18, 0.62, 0.03), 0)

# a desk with nobody's chair in the way
func _plain_desk(x: float, z: float, w: float, top := "oak") -> void:
	if not room(x, z, w + 0.05, 0.9, 0.8, true, 0.25):
		return
	var p := Vector3(x, 0, z)
	k.box(top, p + Vector3(0, 0.765, 0), Vector3(w, 0.05, 0.85), 0)
	for s: float in [-1.0, 1.0]:
		k.box(DARK, p + Vector3(s * (w * 0.5 - 0.3), 0.37, 0), Vector3(0.5, 0.74, 0.74), 0)
		for q in 3:
			for e: float in [-1.0, 1.0]:
				t.box("oak", p + Vector3(s * (w * 0.5 - 0.3), 0.15 + q * 0.225, e * 0.375), Vector3(0.44, 0.2, 0.015), 0)
				t.box("brass", p + Vector3(s * (w * 0.5 - 0.3), 0.17 + q * 0.225, e * 0.39), Vector3(0.1, 0.02, 0.02), 0)
	k.box(DARK, p + Vector3(0, 0.45, 0.0), Vector3(w - 1.0, 0.56, 0.03), 0)
	k.shape(p + Vector3(0, 0.395, 0), Vector3(w, 0.79, 0.85))
	for q in 5:
		t.box("cream", p + Vector3(rng.randf_range(-w * 0.35, w * 0.35), 0.793 + q * 0.002, rng.randf_range(-0.25, 0.25)), Vector3(0.21, 0.002, 0.29), 0, Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)))

func _office() -> void:
	# the overseer's: a carpet, a flag, the wall of drawers with everybody's file in it, and the shelter in little under glass
	_rug(0.0, -0.4, 5.6, 4.4, "enam_green", "ochre")
	for x: float in [-9.6, -8.2, -4.6, -3.2, -1.8, 1.8, 3.2, 4.6]:
		if room(x, -hz + 0.35, 1.3, 0.6, 1.5):
			for s: float in [-0.32, 0.32]:
				k.box("green_paint", Vector3(x + s, 0.68, -hz + 0.35), Vector3(0.6, 1.36, 0.55), 0)
				for q in 4:
					t.box("enam_green", Vector3(x + s, 0.19 + q * 0.33, -hz + 0.632), Vector3(0.54, 0.3, 0.012), 0)
					t.box("brass", Vector3(x + s, 0.25 + q * 0.33, -hz + 0.645), Vector3(0.14, 0.02, 0.014), 0)
					t.box("cream", Vector3(x + s, 0.16 + q * 0.33, -hz + 0.64), Vector3(0.12, 0.05, 0.004), 0)
			k.shape(Vector3(x, 0.68, -hz + 0.35), Vector3(1.26, 1.36, 0.56))
	_plain_desk(0.0, -1.3, 2.4)
	t.box("enam_green", Vector3(0, 0.793, -1.3), Vector3(0.8, 0.006, 0.5), 0)
	t.lathe(Vector3(0.95, 0.79, -1.25), Basis(), [[0.09, 0.0, "brass"], [0.08, 0.02, "brass"], [0.012, 0.03, "brass"], [0.012, 0.28, "brass"], [0.14, 0.28, "enam_green"], [0.07, 0.4, "enam_green"], [0.0, 0.41, "brass"]], 14)
	t.box("enam_black", Vector3(-0.9, 0.84, -1.3), Vector3(0.2, 0.09, 0.2), 0)
	t.box("enam_black", Vector3(-0.9, 0.91, -1.3), Vector3(0.26, 0.04, 0.05), 0)
	shelves(-hx + 0.24, -3.0, 2.4, 2.3, "BOOKS", ["maroon", "navy", "enam_brown", "green_paint"], PI * 0.5, DARK, 0.36)
	shelves(-hx + 0.24, 2.0, 2.4, 2.3, "BOOKS", ["enam_brown", "maroon", "green_paint", "navy"], PI * 0.5, DARK, 0.36)
	if room(-7.2, 1.0, 3.0, 2.0, 1.4):
		# the model: three rows of little rooms down a corridor, a tiny round door at the end
		var p := Vector3(-7.2, 0, 1.0)
		k.box(DARK, p + Vector3(0, 0.45, 0), Vector3(2.7, 0.9, 1.6), 0)
		k.box("oak", p + Vector3(0, 0.92, 0), Vector3(2.85, 0.05, 1.75), 0)
		for i in 6:
			for s: float in [-1.0, 1.0]:
				k.box("cream", p + Vector3(-1.1 + i * 0.38, 0.98, s * 0.4), Vector3(0.34, 0.07, 0.5), 0)
				for q in 3:
					t.box(["maroon", "navy", "ochre", "green_paint"][(i + q) % 4], p + Vector3(-1.2 + i * 0.38 + q * 0.09, 1.03, s * (0.3 + 0.07 * q)), Vector3(0.05, 0.03, 0.07), 0)
		k.box("metal", p + Vector3(-0.15, 0.96, 0), Vector3(2.3, 0.02, 0.12), 0)
		k.cyl("metal_dk", p + Vector3(1.22, 1.06, 0), 0.13, 0.13, 0.05, 16, 0, Basis(Vector3.BACK, PI * 0.5))
		k.box("shopglass", p + Vector3(0, 1.12, 0), Vector3(2.7, 0.36, 1.6), 0)
		for e in [Vector2(-1.36, -0.81), Vector2(1.36, -0.81), Vector2(1.36, 0.81), Vector2(-1.36, 0.81)]:
			t.box("brass", p + Vector3(e.x, 1.12, e.y), Vector3(0.025, 0.36, 0.025), 0)
		k.shape(p + Vector3(0, 0.65, 0), Vector3(2.85, 1.3, 1.75))
		_pendant(p + Vector3(0, 2.4, 0), "enam_green", Color(1.0, 0.85, 0.6), 4.5)
	for x: float in [2.6, 5.0]:
		shelves(x, hz - 0.24, 2.2, 2.3, "BOOKS", ["maroon", "navy", "enam_brown", "green_paint"], PI, DARK, 0.36)
	desk(5.6, -2.6, PI * 0.5, 1.5)
	bench(9.4, hz - 0.4, PI, 2.4)
	bench(9.4, -hz + 0.4, 0.0, 2.4)
	# those who had the chair before her
	for q in 5:
		var c := Vector3(-3.9 + q * 0.95, 1.85, hz - 0.04)
		k.box("oak", c, Vector3(0.62, 0.78, 0.035), 0)
		paper(c - Vector3(0, 0, 0.022), Vector3(0, 0, -1), 0.5, 0.64)
		t.box("brass", c - Vector3(0, 0.45, 0.01), Vector3(0.3, 0.05, 0.01), 0)
	# the flag
	if room(-1.9, 2.6, 0.5, 0.5, 2.6, true, 0.4):
		var p := Vector3(-1.9, 0, 2.6)
		k.lathe(p, Basis(), [[0.16, 0.0, "brass"], [0.14, 0.05, "brass"], [0.02, 0.08, DARK], [0.018, 2.4, DARK], [0.03, 2.44, "brass"], [0.0, 2.52, "brass"]], 10)
		for q in 5:
			k.box(["enam_navy", "ochre"][int(q == 2)], p + Vector3(0.03 + 0.012 * q, 1.7 - q * 0.03, 0.02 * (1 if q % 2 else -1)), Vector3(0.075, 1.2, 0.02), 0, Basis(Vector3.UP, 0.9 * (1 if q % 2 else -1)))
	for s: float in [-1.0, 1.0]:
		_pendant(Vector3(s * 1.3, 2.5, -1.0), DARK, Color(1.0, 0.8, 0.55), 5.5)
	if room(-10.9, 4.9, 0.8, 0.8, 2.0):
		_palm(Vector3(-10.9, 0, 4.9))

func _palm(p: Vector3) -> void:
	k.lathe(p, Basis(), [[0.2, 0.0, "enam_brown"], [0.27, 0.34, "enam_brown"], [0.3, 0.38, "enam_brown"], [0.26, 0.38, "soil"], [0.0, 0.36, "soil"]], 14)
	k.shape(p + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.5))
	_foliage(p + Vector3(0, 0.36, 0), 1.0, 1.3, 2)
	_foliage(p + Vector3(0.05, 0.36, 0.03), 0.9, 1.1, 0)

func _watch() -> void:
	# two cells down the side, the rack of rifles is locked, the desk with the screens, the briefing chairs
	var x0 := -8.2
	var x1 := -1.2
	var w := (x1 - x0) * 0.5
	var z0 := -hz
	var z1 := -hz + 2.7
	if room((x0 + x1) * 0.5, (z0 + z1) * 0.5, x1 - x0, z1 - z0, 2.6, true, -1.0):
		for i in 3:
			_bars(Vector3(x0 + i * w, 0, z0 + 0.05), Vector3(x0 + i * w, 0, z1))
			k.shape(Vector3(x0 + i * w, 1.3, (z0 + z1) * 0.5), Vector3(0.08, 2.6, z1 - z0))
		for i in 2:
			var dx := x0 + i * w + 0.95
			_bars(Vector3(dx, 0, z1), Vector3(x0 + (i + 1) * w, 0, z1))
			k.box("metal_dk", Vector3(x0 + (i + 0.5) * w, 2.5, z1), Vector3(w, 0.08, 0.06), 0)
			k.shape(Vector3((dx + x0 + (i + 1) * w) * 0.5, 1.3, z1), Vector3(w - 0.95, 2.6, 0.08))
			var open := i == 1
			var hinge := Vector3(x0 + i * w + 0.03, 0, z1)
			var de := Vector3(0.08, 0, 0.88) if open else Vector3(0.88, 0, 0.0)
			_bars(hinge + Vector3(0, 0.02, 0), hinge + de + Vector3(0, 0.02, 0), 2.2)
			k.shape(hinge + de * 0.5 + Vector3(0, 1.1, 0), Vector3(maxf(absf(de.x), 0.08), 2.2, maxf(absf(de.z), 0.08)))
			var bx := x0 + (i + 1) * w - 0.45
			k.box("plank", Vector3(bx, 0.46, z0 + 1.15), Vector3(0.68, 0.05, 1.95), 0)
			k.box("mattress", Vector3(bx, 0.53, z0 + 1.15), Vector3(0.62, 0.1, 1.88), 0)
			k.box("canvas_green", Vector3(bx, 0.6, z0 + 1.5), Vector3(0.64, 0.05, 1.0), 0, Basis(Vector3.UP, 0.05))
			k.shape(Vector3(bx, 0.3, z0 + 1.15), Vector3(0.68, 0.6, 1.95))
			scan("wooden_bucket_01", Vector3(x0 + i * w + 0.35, 0, z0 + 0.45), 0.4)
	if room(1.8, -hz + 1.15, 3.4, 2.0, 1.4):
		_console(Vector3(1.8, 0, -hz + 0.75), PI, 3.0)
		for q in 4:          # the screens over it: the corridor, the door, the door, nothing
			var c := Vector3(0.6 + q * 0.8, 1.95, -hz + 0.2)
			k.box("enam_black", c, Vector3(0.62, 0.48, 0.36), 0)
			k.box("screen_green" if q != 3 else "dark", c + Vector3(0, 0, 0.185), Vector3(0.5, 0.37, 0.01), 0)
			rod(t, c + Vector3(0, 0.24, 0), c + Vector3(0, 0.6, -0.1), 0.015, "metal_dk")
		glow(Vector3(1.8, 1.7, -hz + 1.0), Color(0.5, 1.0, 0.65), 3.2)
	locker_row(-hx + 0.28, -2.6, 9, PI * 0.5, "green_paint")
	_gunwall(-1.6, hz - 0.03, 3.0, -1.0, 2)
	room(-1.6, hz - 0.12, 3.0, 0.25, 2.4)
	# briefing: chairs in rows to a map
	k.box("plank_dk", Vector3(-8.6, 1.7, hz - 0.05), Vector3(2.8, 1.5, 0.04), 0)
	paper(Vector3(-9.3, 1.7, hz - 0.08), Vector3(0, 0, -1), 1.25, 1.35)
	paper(Vector3(-7.95, 1.7, hz - 0.08), Vector3(0, 0, -1), 1.25, 1.35)
	for i in 2:
		for q in 4:
			if room(-10.0 + q * 0.9, 2.6 - i * 1.0, 0.6, 0.6, 1.0):
				DreamFit.chair(k, Vector3(-10.0 + q * 0.9, 0, 2.6 - i * 1.0), rng.randf_range(-0.1, 0.1), "hide")
	table_round(-2.6, 1.9, 0.55, 3, true)
	if room(4.6, hz - 0.5, 1.6, 0.8, 0.7):
		for q in 2:
			crate(Vector3(4.2 + q * 0.8, 0, hz - 0.5), 0.8, 0.1 * q)
	bench(9.6, -hz + 0.4, 0.0, 2.2)
	for s: float in [-6.0, 0.0]:
		_pendant(Vector3(s, 2.5, 1.0), "enam_green", Color(1.0, 0.86, 0.64), 6.0)

func _mess() -> void:
	# tables in rows, laid; the kitchen behind the counter with its hood and its pans
	for x: float in [-7.0, -1.0, 5.0, 9.6]:
		for z: float in [-7.9, -5.2, -0.5, 3.4]:
			if x < 9.0 or z < 3.0:
				_messtable(x, z)
	# the counter itself: panels of green enamel under a steel top
	if room(0.0, 6.3, 14.0, 0.8, 1.0, true, 0.4):
		k.box("metal", Vector3(0, 0.985, 6.3), Vector3(14.0, 0.05, 0.84), 0)
		k.box("metal_dk", Vector3(0, 0.06, 6.32), Vector3(13.8, 0.12, 0.7), 0)
		for q in 10:
			k.box("enam_green", Vector3(-6.3 + q * 1.4, 0.54, 6.3), Vector3(1.36, 0.84, 0.74), 0)
			t.box("metal", Vector3(-6.3 + q * 1.4, 0.54, 5.925), Vector3(1.2, 0.68, 0.008), 0)
			t.box("enam_green", Vector3(-6.3 + q * 1.4, 0.54, 5.922), Vector3(1.16, 0.64, 0.01), 0)
		k.shape(Vector3(0, 0.5, 6.3), Vector3(14.0, 1.0, 0.8))
	# down the back wall: two ranges, the sinks, cupboards of plates
	if room(0.0, 9.75, 14.0, 0.9, 2.0, true, 0.4):
		k.box("metal", Vector3(0, 0.91, 9.75), Vector3(14.0, 0.04, 0.86), 0)
		for q in 10:
			var x := -6.3 + q * 1.4
			var hob := q in [3, 4, 5, 6]
			k.box("enam_black" if hob else "enam_cream", Vector3(x, 0.45, 9.78), Vector3(1.38, 0.88, 0.78), 0)
			if hob:
				t.box("metal_dk", Vector3(x, 0.45, 9.385), Vector3(1.1, 0.5, 0.02), 0)
				rod(t, Vector3(x - 0.45, 0.74, 9.35), Vector3(x + 0.45, 0.74, 9.35), 0.014, "metal")
				for e: float in [-0.33, 0.33]:
					k.cyl("enam_black", Vector3(x + e, 0.93, 9.72), 0.19, 0.19, 0.015, 14, 0)
					t.cyl("led_red" if (q + int(e > 0.0)) % 3 == 0 else "dark", Vector3(x + e, 0.945, 9.72), 0.13, 0.13, 0.004, 14, 0)
					if (q + int(e > 0.0)) % 3 != 1:
						k.lathe(Vector3(x + e, 0.95, 9.72), Basis(), [[0.15, 0.0, "metal"], [0.17, 0.01, "metal"], [0.17, 0.27, "metal"], [0.155, 0.27, "metal"], [0.15, 0.2, "enam_brown"], [0.0, 0.21, "enam_brown"]], 15)
			else:
				for e: float in [-0.35, 0.35]:
					t.box("cream", Vector3(x + e, 0.45, 9.385), Vector3(0.64, 0.74, 0.012), 0)
					t.box("metal", Vector3(x + e * 0.3, 0.62, 9.37), Vector3(0.03, 0.12, 0.02), 0)
				k.box("enam_cream", Vector3(x, 1.95, 9.98), Vector3(1.36, 0.8, 0.4), 0)
				for e: float in [-0.35, 0.35]:
					t.box("cream", Vector3(x + e, 1.95, 9.775), Vector3(0.64, 0.7, 0.012), 0)
			if q == 1:
				for e: float in [-0.32, 0.32]:
					t.box("dark", Vector3(x + e, 0.932, 9.7), Vector3(0.52, 0.006, 0.44), 0)
				rod(t, Vector3(x, 0.93, 10.0), Vector3(x, 1.2, 10.0), 0.016, "metal")
				rod(t, Vector3(x, 1.2, 10.0), Vector3(x, 1.16, 9.78), 0.014, "metal")
			if q in [0, 2, 7, 8]:
				for j in 2 + q % 2:
					for i in 6:
						t.cyl("enam_cream", Vector3(x - 0.35 + j * 0.34, 0.93 + i * 0.016, 9.7), 0.13, 0.09, 0.014, 12, 0)
		k.box("tiles_white", Vector3(0, 1.24, 10.18), Vector3(14.0, 0.62, 0.02), 0)
		k.shape(Vector3(0, 0.48, 9.75), Vector3(14.0, 0.96, 0.86))
	if room(10.6, 7.6, 1.3, 1.5, 2.0):
		k.box("enam_cream", Vector3(10.7, 1.0, 7.6), Vector3(1.1, 2.0, 1.4), 0)
		for e: float in [-0.35, 0.35]:
			k.box("enam_white", Vector3(10.13, 1.0, 7.6 + e), Vector3(0.04, 1.86, 0.66), 0)
			t.box("metal", Vector3(10.09, 1.1, 7.6 + e * 0.25), Vector3(0.04, 0.3, 0.03), 0)
		k.shape(Vector3(10.7, 1.0, 7.6), Vector3(1.15, 2.0, 1.4))
	# the counter: trays in a stack, the pots kept hot, a rail to slide along, glass to breathe on
	var cz := 6.3
	rod(k, Vector3(-6.8, 0.86, cz - 0.62), Vector3(6.8, 0.86, cz - 0.62), 0.018, "metal", 7)
	rod(k, Vector3(-6.8, 0.86, cz - 0.52), Vector3(6.8, 0.86, cz - 0.52), 0.018, "metal", 7)
	for q in 8:
		rod(t, Vector3(-6.6 + q * 1.88, 0.86, cz - 0.4), Vector3(-6.6 + q * 1.88, 0.86, cz - 0.62), 0.014, "metal", 5)
	for q in 5:
		k.box("shopglass", Vector3(-4.4 + q * 2.2, 1.32, cz - 0.2), Vector3(1.9, 0.4, 0.012), 0, Basis(Vector3.RIGHT, -0.35))
		for s: float in [-0.95, 0.95]:
			rod(t, Vector3(-4.4 + q * 2.2 + s, 1.02, cz - 0.1), Vector3(-4.4 + q * 2.2 + s, 1.52, cz - 0.14), 0.012, "metal", 5)
		for e: float in [-0.5, 0.05, 0.6]:
			k.lathe(Vector3(-4.4 + q * 2.2 + e, 1.0, cz + 0.12), Basis(), [[0.2, 0.0, "metal"], [0.21, 0.12, "metal"], [0.22, 0.125, "metal"], [0.19, 0.1, ["enam_brown", "ochre", "enam_green", "maroon"][rng.randi() % 4]], [0.0, 0.11, "enam_brown"]], 14)
	for q in 9:
		t.box("enam_brown", Vector3(-6.4, 1.01 + q * 0.016, cz), Vector3(0.46, 0.012, 0.34), 0, Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)))
	_number("TODAY:  BEAN LOAF    TOMORROW:  BEAN LOAF", Vector3(0, 2.72, cz - 0.35), 5.2, PI)
	k.box("metal_dk", Vector3(0, 2.4, cz - 0.3), Vector3(13.6, 0.08, 0.3), 0)
	for q in 6:
		t.box("lamp_white", Vector3(-5.6 + q * 2.24, 2.35, cz - 0.3), Vector3(1.3, 0.02, 0.14), 0)
	# the hood and the flue; pans on hooks
	k.box("metal", Vector3(0.0, 2.5, 9.45), Vector3(5.6, 0.45, 1.4), 0)
	k.box("metal", Vector3(0.0, 2.95, 9.6), Vector3(1.4, 0.9, 0.9), 0)
	for q in 11:
		var x := -2.3 + q * 0.46
		rod(t, Vector3(x, 2.25, 8.7), Vector3(x, 2.12, 8.7), 0.006, "metal_dk", 4)
		if q % 3 != 2:
			t.lathe(Vector3(x, 1.82, 8.7), Basis(), [[0.0, 0.0, "metal_dk"], [0.1 + 0.02 * (q % 2), 0.01, "metal_dk"], [0.12 + 0.02 * (q % 2), 0.16, "metal"], [0.11 + 0.02 * (q % 2), 0.16, "dark"], [0.0, 0.03, "dark"]], 11)
			rod(t, Vector3(x, 1.96, 8.7), Vector3(x, 2.14, 8.7), 0.008, "metal_dk", 4)
		else:
			t.box("metal", Vector3(x, 1.9, 8.7), Vector3(0.05, 0.36, 0.01), 0)
	for e in [[-9.8, 8.9], [-8.6, 9.2]]:
		if room(e[0], e[1], 0.8, 0.8, 1.0):
			scan("Barrel_02" if e[0] < -9.0 else "wine_barrel_01", Vector3(e[0], 0, e[1]), 0.3)
			k.shape(Vector3(e[0], 0.45, e[1]), Vector3(0.65, 0.9, 0.65))
	# along the walls: posters, bunting for a birthday, and the hatch where the dishes go
	for q in 5:
		paper(Vector3(-9.0 + q * 4.4, 1.85, -hz + 0.04), Vector3(0, 0, 1), 0.9, 1.25)
	for q in 40:
		var u := q / 39.0
		var c := Vector3(lerpf(-11.0, 11.0, u), 3.15 - 0.5 * absf(sin(u * PI * 4.0)), lerpf(-7.6, -2.6, 0.5 + 0.5 * sin(u * PI * 2.0)))
		var m: String = ["enam_red", "ochre", "enam_navy", "cream", "enam_green"][q % 5]
		k.tri3(m, c + Vector3(-0.13, 0, 0), c + Vector3(0.13, 0, 0), c + Vector3(0, -0.3, 0))
	for e in [[-7.0, -3.0], [-1.0, -3.0], [5.0, -3.0], [-4.0, 2.0], [2.0, 2.0], [8.0, 2.0]]:
		_pendant(Vector3(e[0], 2.45, e[1]), "enam_red", Color(1.0, 0.82, 0.58), 5.0, e[0] != 2.0)
	k.lamps.append([Vector3(0, 2.0, 7.6), Color(1.0, 0.9, 0.75), 6.0])

func _laid(c: Vector2, y: float) -> void:
	for s: float in [-0.62, 0.0, 0.62]:
		for e: float in [-1.0, 1.0]:
			if rng.randf() < 0.62:
				var p := Vector3(c.x + s + rng.randf_range(-0.05, 0.05), y, c.y + e * 0.15)
				t.box("enam_brown", p + Vector3(0, 0.008, 0), Vector3(0.42, 0.012, 0.26), 0, Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)))
				t.lathe(p + Vector3(-0.05, 0.014, 0), Basis(), [[0.05, 0.0, "enam_cream"], [0.095, 0.02, "enam_cream"], [0.085, 0.022, "enam_cream"], [0.0, 0.012, "ochre" if rng.randf() < 0.5 else "enam_cream"]], 11)
				t.cyl(["enam_cream", "metal", "enam_navy"][rng.randi() % 3], p + Vector3(0.14, 0.014, -0.04 * e), 0.032, 0.034, 0.08, 9, 0)
				t.box("metal", p + Vector3(0.08, 0.018, 0.03 * e), Vector3(0.012, 0.004, 0.15), 0, Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
	t.cyl("enam_red", Vector3(c.x + 0.32, y, c.y), 0.025, 0.03, 0.15, 8, 0)
	t.cyl("cream", Vector3(c.x + 0.25, y, c.y + 0.02), 0.018, 0.02, 0.07, 8, 0)

func _messtable(x: float, z: float) -> void:
	if not room(x, z, 2.1, 1.95, 0.8, true, 0.3):
		return
	var p := Vector3(x, 0, z)
	k.box("enam_cream", p + Vector3(0, 0.75, 0), Vector3(2.0, 0.045, 0.7), 0)
	k.box("metal", p + Vector3(0, 0.75, 0), Vector3(2.03, 0.028, 0.73), 0)
	for s: float in [-0.75, 0.75]:
		k.box("metal_dk", p + Vector3(s, 0.37, 0), Vector3(0.06, 0.74, 0.5), 0)
		for e: float in [-0.75, 0.75]:
			k.box("metal_dk", p + Vector3(s, 0.21, e), Vector3(0.05, 0.42, 0.26), 0)
	for e: float in [-0.75, 0.75]:
		k.box("cloth_red", p + Vector3(0, 0.45, e), Vector3(1.95, 0.06, 0.32), 0)
		k.shape(p + Vector3(0, 0.24, e), Vector3(1.95, 0.48, 0.32))
	k.shape(p + Vector3(0, 0.39, 0), Vector3(2.0, 0.78, 0.7))
	_laid(Vector2(x, z), 0.775)

# leaves off the photographed weeds' sheet, for a crop: crossed cards standing in the soil
var leaves := []
func _foliage(p: Vector3, w: float, h: float, slot: int) -> void:
	leaves.append([p, w, h, slot])

func _crops() -> void:
	# three beds of them: what's up, what's failing (she'll tell you), a string for the beans; water to each bed off one main; lamps
	for bz: float in [-3.5, -0.5, 2.5]:
		k.box("soil", Vector3(0, 0.735, bz), Vector3(17.7, 0.05, 1.02), 0)
		for e: float in [-1.0, 1.0]:
			k.box("metal", Vector3(0, 0.75, bz + e * 0.56), Vector3(18.0, 0.08, 0.1), 0)
		_pipe(Vector3(-9.0, 0.86, bz + 0.42), Vector3(9.0, 0.86, bz + 0.42), 0.018, "enam_navy", false)
		var x := -8.6
		var kind := int(bz + 4.0) % 3
		while x < 8.7:
			var sick := x > 2.0 and bz > 0.0
			for e: float in [-0.24, 0.2]:
				if rng.randf() < (0.45 if sick else 0.94):
					_crop(Vector3(x + rng.randf_range(-0.05, 0.05), 0.755, bz + e), kind, sick)
			x += 0.42 if kind != 1 else 0.5
		if kind == 1:
			for q in 7:
				var sx := -8.4 + q * 2.8
				rod(k, Vector3(sx, 0.72, bz), Vector3(sx, 2.05, bz), 0.016, "plank", 5)
			for y: float in [1.2, 1.6, 2.0]:
				rod(t, Vector3(-8.4, y, bz), Vector3(8.4, y, bz), 0.004, "cream", 3)
		for q in 4:          # the lamps: long hoods, low, on chains
			var lx := -6.6 + q * 4.4
			k.box("metal", Vector3(lx, 2.42, bz), Vector3(3.6, 0.05, 0.5), 0)
			k.box("metal", Vector3(lx, 2.37, bz - 0.26), Vector3(3.6, 0.1, 0.03), 0, Basis(Vector3.RIGHT, 0.4))
			k.box("metal", Vector3(lx, 2.37, bz + 0.26), Vector3(3.6, 0.1, 0.03), 0, Basis(Vector3.RIGHT, -0.4))
			for e: float in [-0.12, 0.12]:
				k.box("grow_lamp" if not (q == 3 and bz > 0.0) else "dark", Vector3(lx, 2.375, bz + e), Vector3(3.4, 0.03, 0.05), 0)
			for s: float in [-1.5, 1.5]:
				rod(t, Vector3(lx + s, 2.44, bz), Vector3(lx + s, H + 0.03, bz), 0.006, "metal_dk", 4)
	for lx: float in [-6.0, 0.0, 6.0]:
		for lz: float in [-3.0, 1.6]:
			glow(Vector3(lx, 1.95, lz), Color(1.0, 0.62, 0.86) if not (lx > 3.0 and lz > 0.0) else Color(0.9, 0.8, 0.7), 5.6)
	# the tank and the pump at the far end, the main along the wall
	for e in [[10.7, -2.4], [10.7, 1.2]]:
		if room(e[0], e[1], 1.5, 1.5, 2.3):
			var p := Vector3(e[0], 0, e[1])
			k.lathe(p, Basis(), [[0.6, 0.0, "metal_dk"], [0.6, 0.1, "metal_dk"], [0.66, 0.12, "enam_navy"], [0.66, 0.75, "enam_navy"], [0.69, 0.78, "metal"], [0.66, 0.81, "enam_navy"], [0.66, 1.75, "enam_navy"], [0.45, 2.0, "enam_navy"], [0.1, 2.08, "metal"], [0.0, 2.08, "metal"]], 20)
			k.shape(p + Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 1.2))
			_gauge(p + Vector3(-0.67, 1.3, 0), Vector3(-1, 0, 0))
			_valve(p + Vector3(-0.66, 0.5, 0.2), Vector3(-1, 0, 0))
			_pipe(p + Vector3(0, 2.05, 0), p + Vector3(0, 3.1, 0), 0.05, "metal", false)
	_pipe(Vector3(10.7, 3.1, -5.0), Vector3(10.7, 3.1, 4.8), 0.06, "metal")
	_pipe(Vector3(-11.3, 3.0, hz - 0.25), Vector3(11.3, 3.0, hz - 0.25), 0.05, "enam_navy")
	shelves(-3.6, hz - 0.25, 2.4, 1.9, "", ["enam_green", "ochre", "cream"], PI, "metal", 0.4)
	shelves(2.4, hz - 0.25, 2.4, 1.9, "", ["enam_brown", "ochre", "enam_green"], PI, "metal", 0.4)
	for e in [["watering_can_metal_01", 5.4], ["wooden_bucket_02", 6.2], ["rusted_spade_01", 7.0]]:
		if room(e[1], hz - 0.5, 0.5, 0.5, 0.6):
			scan(e[0], Vector3(e[1], 0.0, hz - 0.5), rng.randf() * TAU)
	for q in 6:
		if room(8.0 + (q % 3) * 0.55, hz - 0.45 - (q / 3) * 0.5, 0.5, 0.45, 0.5):
			sack(Vector3(8.0 + (q % 3) * 0.55, 0, hz - 0.45 - (q / 3) * 0.5), rng.randf_range(-0.4, 0.4))

func _crop(p: Vector3, kind: int, sick: bool) -> void:
	match kind:
		0: _foliage(p, 0.5, 0.42 if not sick else 0.24, 13)
		1:
			_foliage(p, 0.62, rng.randf_range(0.85, 1.25) if not sick else 0.4, 11)
			if not sick:
				for q in 3:
					var a := rng.randf() * TAU
					var c := p + Vector3(cos(a) * 0.12, rng.randf_range(0.25, 0.8), sin(a) * 0.12)
					t.lathe(c, Basis(), [[0.0, -0.032, "enam_red"], [0.03, -0.018, "enam_red"], [0.036, 0.004, "enam_red"], [0.022, 0.026, "enam_red"], [0.0, 0.03, "enam_green"]], 8)
		2: _foliage(p, 0.42, 0.52 if not sick else 0.26, 5)

func _leaves() -> void:
	# (the leaf sheet: a grid of plants photographed on nothing, tex/scrub.png; Yards.scrub_material draws them)
	if leaves.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in leaves:
		var p: Vector3 = e[0]
		var slot := int(e[3])
		var uv := Rect2((slot % 4) * 0.25 + 0.004, (slot / 4) * 0.25 + 0.004, 0.242, 0.242)
		var a0 := rng.randf() * TAU
		for c in 2:
			var u := Vector3(cos(a0 + c * PI * 0.5), 0, sin(a0 + c * PI * 0.5)) * float(e[1]) * 0.62
			var up := Vector3(0, float(e[2]) * 1.12, 0)
			var nn := u.cross(Vector3.UP).normalized() * 0.4 + Vector3.UP
			for v in [[-u, Vector2(0, 1)], [u, Vector2(1, 1)], [u + up, Vector2(1, 0)], [-u, Vector2(0, 1)], [u + up, Vector2(1, 0)], [-u + up, Vector2(0, 0)]]:
				st.set_normal(nn.normalized())
				st.set_uv(uv.position + (v[1] as Vector2) * uv.size)
				st.set_color(Color(0.7, 0.92, 0.6))
				st.add_vertex(p + (v[0] as Vector3))
	var mi := MeshInstance3D.new()
	mi.name = "Leaves"
	mi.mesh = st.commit()
	mi.material_override = _leaf_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	n.add_child(mi)

static var _lm: ShaderMaterial
static func _leaf_mat() -> ShaderMaterial:
	if _lm == null:
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
void fragment(){
	vec4 c = texture(tex, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(vec3(l), c.rgb, 0.4) * COLOR.rgb * vec3(0.95, 1.15, 0.75) * 1.05;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.03, 0.05, 0.015);
}"""
		_lm = ShaderMaterial.new()
		_lm.shader = s
		_lm.set_shader_parameter("tex", load("res://tex/scrub.png"))
	return _lm

func _hang() -> void:
	super()
	_leaves()

func _water() -> void:
	# the three tanks were three tanks: now one feeds the next, over your head, through the filters to the main
	var T := [Vector3(-6, 3.2, -4), Vector3(-1, 3.2, -4), Vector3(-6, 3.2, 3)]
	for p: Vector3 in T:
		for s: float in [-0.55, 0.55]:
			rod(k, Vector3(p.x + s, 3.1, p.z), Vector3(p.x + s, 3.36, p.z), 0.09, "metal_dk", 10)
		for y: float in [0.5, 1.6, 2.7]:
			k.lathe(Vector3(p.x, y, p.z), Basis(), [[1.42, -0.05, "metal_dk"], [1.47, -0.04, "metal_dk"], [1.47, 0.04, "metal_dk"], [1.42, 0.05, "metal_dk"]], 28)
		_gauge(Vector3(p.x + 1.44, 1.45, p.z + 0.1), Vector3(1, 0, 0), 0.1)
		_valve(Vector3(p.x + 1.42, 0.8, p.z - 0.2), Vector3(1, 0, 0))
		_number(["RAW", "SETTLED", "CLEAN"][T.find(p)], Vector3(p.x + 1.47, 2.15, p.z), 0.95, PI * 0.5)
	_pipe(Vector3(-5.45, 3.34, -4), Vector3(-1.55, 3.34, -4), 0.09, "enam_navy", false)
	_pipe(Vector3(-6.55, 3.34, -4), Vector3(-6.55, 3.34, 3), 0.09, "enam_green", false)
	_pipe(Vector3(-0.45, 3.34, -4), Vector3(9.0, 3.34, -4), 0.09, "enam_navy")
	_pipe(Vector3(-5.45, 3.34, 3), Vector3(11.4, 3.34, 3), 0.07, "metal")
	# filters: four bottles in a frame
	if room(4.2, -hz + 0.9, 4.2, 1.2, 2.4):
		for q in 4:
			var p := Vector3(2.7 + q * 1.0, 0, -hz + 0.9)
			k.lathe(p, Basis(), [[0.12, 0.12, "metal_dk"], [0.3, 0.32, "enam_cream"], [0.34, 0.42, "enam_cream"], [0.34, 1.5, "enam_cream"], [0.3, 1.62, "enam_cream"], [0.1, 1.78, "metal"], [0.07, 2.2, "metal"], [0.0, 2.2, "metal"]], 16)
			_gauge(p + Vector3(0, 1.1, 0.35), Vector3(0, 0, 1))
			_valve(p + Vector3(0, 0.62, 0.33), Vector3(0, 0, 1), ["enam_red", "enam_navy"][q % 2])
		_pipe(Vector3(2.4, 2.2, -hz + 0.9), Vector3(6.1, 2.2, -hz + 0.9), 0.07, "enam_navy", false)
		_pipe(Vector3(2.4, 0.16, -hz + 0.9), Vector3(6.1, 0.16, -hz + 0.9), 0.06, "metal", false)
		_pipe(Vector3(6.0, 2.2, -hz + 0.9), Vector3(6.0, 3.34, -hz + 0.9), 0.07, "enam_navy", false)
		k.shape(Vector3(4.2, 1.1, -hz + 0.9), Vector3(4.0, 2.2, 0.75))
	# two pumps on their plinths, one of them in bits
	for q in 2:
		var x := 1.6 + q * 2.6
		if room(x, 3.2, 1.6, 1.1, 1.0):
			var p := Vector3(x, 0, 3.2)
			k.box("stone", p + Vector3(0, 0.1, 0), Vector3(1.5, 0.2, 0.9), 0)
			k.lathe(p + Vector3(-0.1, 0.5, 0), Basis(Vector3.BACK, PI * 0.5), [[0.0, -0.45, "metal_dk"], [0.2, -0.44, "metal_dk"], [0.24, -0.38, "enam_green"], [0.24, 0.1, "enam_green"], [0.12, 0.14, "metal"], [0.05, 0.16, "metal"], [0.05, 0.34, "metal"]], 16)
			k.lathe(p + Vector3(0.45, 0.5, 0), Basis(Vector3.RIGHT, PI * 0.5), [[0.0, -0.13, "enam_red"], [0.27, -0.12, "enam_red"], [0.3, 0.0, "enam_red"], [0.27, 0.12, "enam_red"], [0.0, 0.13, "enam_red"]], 18)
			if q == 0:
				_pipe(p + Vector3(0.45, 0.7, 0), p + Vector3(0.45, 3.3, 0), 0.06, "metal", false)
			else:
				scan("metal_toolbox", p + Vector3(-0.1, 0.0, 0.85), 0.3)
			k.shape(p + Vector3(0, 0.4, 0), Vector3(1.5, 0.8, 0.9))
	_toolwall(8.2, -hz + 0.03, 3.0, 1.0)
	if room(8.2, -hz + 0.45, 3.0, 0.8, 1.0):
		k.box("plank_dk", Vector3(8.2, 0.86, -hz + 0.45), Vector3(3.0, 0.07, 0.75), 0)
		for s: float in [-1.4, 0.0, 1.4]:
			k.box("metal_dk", Vector3(8.2 + s, 0.42, -hz + 0.45), Vector3(0.07, 0.84, 0.65), 0)
		_vice(Vector3(9.3, 0.9, -hz + 0.6))
		scan("small_oil_can_01", Vector3(7.4, 0.9, -hz + 0.5), 0.6)
		k.shape(Vector3(8.2, 0.44, -hz + 0.45), Vector3(3.0, 0.9, 0.75))
	for q in 3:
		var bx := 9.2 + (q % 2) * 0.75
		var bz := -0.2 + q * 0.65
		if room(bx, bz, 0.7, 0.7, 1.0):
			scan("Barrel_01", Vector3(bx, 0, bz), q * 1.3)
			k.shape(Vector3(bx, 0.45, bz), Vector3(0.6, 0.9, 0.6))
	for q in 16:
		t.box("ochre" if q % 2 == 0 else "enam_black", Vector3(-4.3, 0.012, -6.5 + q * 0.75), Vector3(0.12, 0.006, 0.75), 0)
	_pendant(Vector3(3.4, 2.5, 0.6), "enam_green", Color(1.0, 0.9, 0.7), 7.0)
	_pendant(Vector3(8.2, 2.3, -hz + 1.0), "enam_green", Color(1.0, 0.85, 0.6), 5.0)

func _power() -> void:
	# the generators' hall: flues up through the roof, gauges, the switchboard, the cells that carry the lights if they stop
	for gx: float in [-5.0, 3.0]:
		for s: float in [-0.8, 0.8]:
			k.lathe(Vector3(gx + s, 2.55, 0), Basis(), [[0.24, 0.0, "metal_dk"], [0.24, 0.12, "metal_dk"], [0.17, 0.16, "rust"], [0.17, 1.0, "rust"]], 14)
		k.box("metal_dk", Vector3(gx, 3.3, 0), Vector3(2.6, 0.34, 0.6), 0)
		_gauge(Vector3(gx - 0.4, 1.5, -1.63), Vector3(0, 0, -1), 0.13)
		_gauge(Vector3(gx, 1.5, -1.63), Vector3(0, 0, -1), 0.13)
		_gauge(Vector3(gx + 0.4, 1.5, -1.63), Vector3(0, 0, -1), 0.13)
		_valve(Vector3(gx + 0.9, 0.9, -1.62), Vector3(0, 0, -1))
		_number("No. 1" if gx < 0.0 else "No. 2", Vector3(gx, 2.05, -1.64), 1.0, PI)
		# a rail round it at a foot off, and the line you don't cross
		for e in [[Vector2(-2.2, -2.2), Vector2(2.2, -2.2)], [Vector2(-2.2, 2.2), Vector2(2.2, 2.2)]]:
			var a := Vector3(gx + e[0].x, 0, e[0].y)
			var b := Vector3(gx + e[1].x, 0, e[1].y)
			for y: float in [0.5, 1.0]:
				rod(k, a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.022, "ochre", 7)
			for q in 4:
				rod(k, a.lerp(b, q / 3.0), a.lerp(b, q / 3.0) + Vector3(0, 1.0, 0), 0.022, "ochre", 7)
			k.shape((a + b) * 0.5 + Vector3(0, 0.5, 0), Vector3(4.4, 1.0, 0.08))
		for q in 12:
			for e: float in [-2.45, 2.45]:
				t.box("ochre" if q % 2 == 0 else "enam_black", Vector3(gx - 2.2 + q * 0.4, 0.012, e), Vector3(0.4, 0.006, 0.12), 0)
	_pipe(Vector3(-11.2, 3.2, 1.9), Vector3(11.2, 3.2, 1.9), 0.08, "enam_red")
	k.box("metal", Vector3(0, 3.12, -2.7), Vector3(22.6, 0.04, 0.4), 0)
	_cables(Vector3(-11.3, 3.18, -2.7), Vector3(11.3, 3.18, -2.7), 7)
	# the switchboard: slabs of slate and brass knives
	for q in 5:
		var x := -4.0 + q * 1.5
		if room(x, -hz + 0.3, 1.45, 0.5, 2.3):
			k.box("enam_black", Vector3(x, 1.2, -hz + 0.25), Vector3(1.4, 2.2, 0.36), 0)
			k.box("metal", Vector3(x, 2.33, -hz + 0.25), Vector3(1.46, 0.06, 0.42), 0)
			for e: float in [-0.35, 0.35]:
				_gauge(Vector3(x + e, 1.95, -hz + 0.44), Vector3(0, 0, 1), 0.11)
				for j in 2:
					var c := Vector3(x + e, 1.45 - j * 0.45, -hz + 0.45)
					var on := rng.randf() < 0.7
					t.box("cream", c, Vector3(0.2, 0.32, 0.02), 0)
					for s: float in [-0.05, 0.05]:
						t.box("brass", c + Vector3(s, 0.03 if on else -0.03, 0.05), Vector3(0.018, 0.22, 0.02), 0, Basis(Vector3.RIGHT, 0.0 if on else 0.7))
					t.box("enam_red", c + Vector3(0, 0.14 if on else 0.02, 0.08 if on else 0.14), Vector3(0.14, 0.03, 0.03), 0)
				t.box("led_green" if rng.randf() < 0.75 else "led_red", Vector3(x + e, 0.55, -hz + 0.44), Vector3(0.04, 0.04, 0.02), 0)
			k.shape(Vector3(x, 1.2, -hz + 0.27), Vector3(1.44, 2.4, 0.46))
	# batteries, in glass
	for x: float in [-7.4, -4.4, -1.4]:
		if room(x, hz - 0.35, 2.6, 0.6, 1.4):
			for y: float in [0.3, 0.95]:
				k.box("plank_dk", Vector3(x, y, hz - 0.35), Vector3(2.6, 0.06, 0.55), 0)
				for q in 8:
					var c := Vector3(x - 1.1 + q * 0.315, y + 0.2, hz - 0.35)
					k.box("glass_green", c, Vector3(0.24, 0.32, 0.36), 0)
					t.box("enam_black", c + Vector3(0, 0.17, 0), Vector3(0.26, 0.03, 0.38), 0)
					for s: float in [-0.08, 0.08]:
						t.cyl("brass", c + Vector3(s, 0.185, 0), 0.016, 0.016, 0.04, 6, 0)
			for s: float in [-1.25, 1.25]:
				k.box("plank_dk", Vector3(x + s, 0.6, hz - 0.35), Vector3(0.07, 1.2, 0.5), 0)
			k.shape(Vector3(x, 0.65, hz - 0.35), Vector3(2.6, 1.3, 0.55))
	if room(4.4, hz - 0.95, 2.6, 1.8, 1.3):
		_console(Vector3(4.4, 0, hz - 0.65), 0.0, 2.4)
	for q in 4:
		var x := 8.4 + (q % 2) * 0.72
		var z := -4.6 + (q / 2) * 0.72
		if room(x, z, 0.7, 0.7, 1.0):
			scan("barrel_03", Vector3(x, 0, z), q * 0.9)
			k.shape(Vector3(x, 0.45, z), Vector3(0.62, 0.9, 0.62))
	_number("DANGER   HIGH VOLTAGE", Vector3(-1.0, 2.75, -hz + 0.06), 2.8, 0.0, "enam_red", Color(0.92, 0.88, 0.78))
	for gx: float in [-9.4, -1.0, 7.4]:
		_pendant(Vector3(gx, 2.5, 0.0), "enam_green", Color(1.0, 0.8, 0.52), 7.0)

func _stores() -> void:
	# racks down the room with a way between them, everything counted; the cage for what's worth stealing
	for x: float in [-7.4, -3.8, -0.2, 3.4]:
		shelves(x, -hz + 0.32, 3.3, 2.5, ["", "HARDWARE", "PRODUCE", ""][int((x + 7.4) / 3.6) % 4], ["enam_brown", "ochre", "cream", "enam_green"], 0.0, "metal", 0.5)
	for e in [[-6.2, 2.0], [-2.0, 2.1], [2.2, 2.0], [6.0, 2.1]]:
		if room(e[0], e[1], 1.7, 1.2, 1.4):
			for q in 3:
				scan(["wooden_crate_02", "case_wood", "old_military_crate"][(q + int(absf(e[0]))) % 3], Vector3(e[0] - 0.42 + (q % 2) * 0.85, 0.0 if q < 2 else 0.56, e[1] + (0.0 if q < 2 else 0.05)), rng.randf_range(-0.2, 0.2))
			k.shape(Vector3(e[0], 0.45, e[1]), Vector3(1.6, 0.9, 0.8))
	for x: float in [-7.4, -3.8, -0.2, 3.4]:
		shelves(x, -1.9, 3.3, 2.5, ["", "PRODUCE", "", "HARDWARE"][int((x + 7.4) / 3.6) % 4], ["enam_green", "enam_brown", "cream", "maroon", "ochre"], 0.0, "metal", 0.6)
	for x: float in [-7.4, -3.8, -0.2, 3.4]:
		shelves(x, hz - 0.32, 3.3, 2.5, ["HARDWARE", "", "PRODUCE", ""][int((x + 7.4) / 3.6) % 4], ["enam_navy", "ochre", "cream", "enam_brown"], PI, "metal", 0.5)
	# the cage
	if room(8.9, -3.6, 5.0, 4.0, 2.4, true, -1.0):
		_bars(Vector3(6.5, 0, -hz + 0.1), Vector3(6.5, 0, -1.65), 2.4)
		_bars(Vector3(6.5, 0, -1.65), Vector3(11.4, 0, -1.65), 2.4)
		k.shape(Vector3(6.5, 1.2, (-hz - 1.65) * 0.5), Vector3(0.08, 2.4, hz - 1.65))
		k.shape(Vector3(8.95, 1.2, -1.65), Vector3(4.9, 2.4, 0.08))
		k.box("metal_dk", Vector3(9.0, 1.1, -1.6), Vector3(0.14, 0.24, 0.1), 0)
		for q in 5:
			scan(["case_army", "old_military_crate", "case_army", "ammo_box", "medical_box"][q], Vector3(7.6 + (q % 3) * 1.4, 0.0 if q < 3 else 0.62, -4.4 + (q % 2) * 0.3), 0.1 * q)
	if room(9.6, 3.4, 1.0, 0.8, 1.2):
		scan("hand_truck", Vector3(9.6, 0, 3.4), 0.5)
	for q in 7:
		var x := 7.4 + (q % 3) * 0.95
		if q < 3 and not room(x, hz - 0.55, 0.9, 0.9, 1.6):
			continue
		if q < 3:
			for j in 1 + (q + 1) % 3:
				scan("cardboard_box_01", Vector3(x, j * 0.36, hz - 0.55), rng.randf_range(-0.3, 0.3))
			k.shape(Vector3(x, 0.4, hz - 0.55), Vector3(0.6, 0.8, 0.6))
	for x: float in [-7.4, -2.0, 3.4]:
		_pendant(Vector3(x, 2.75, -3.2), "enam_green", Color(1.0, 0.84, 0.6), 5.0)
		_pendant(Vector3(x, 2.75, 0.6), "enam_green", Color(1.0, 0.84, 0.6), 5.5, x != -2.0)

# ---------------------------------------------------------------- the corridor and the hall
static func halls(parent: Node3D, O: Vector3) -> void:
	var c := HavenFit.new()
	c.rng.seed = 112
	c._frame(Rect2(O.x - 1.95, O.z + 0.2, 3.9, 74.6), O.y)
	c._corridor()
	c._done(parent)
	var a := HavenFit.new()
	a.rng.seed = 113
	a.H = 7.05
	a._frame(Rect2(O.x - 12.1, O.z + 75.0, 24.2, 16.0), O.y)
	a.lanes.append(Rect2(-2.3, -8.0, 4.6, 16.0))
	a.lanes.append(Rect2(2.0, 4.6, 8.4, 3.4))          # (the great wheel rolls aside here)
	a._hall_()
	a._done(parent)

func _corridor() -> void:
	var z0 := -37.3          # (z here runs from the corridor's middle: 0.2 at the far end, 74.8 at the hall)
	# the bulkheads: a frame you walk through between one section and the next, with what's beyond it written over
	var sec := 0
	for bz: float in [16.0, 26.0, 38.0, 50.0, 62.0]:
		var z := bz - 37.5
		for s: float in [-1.0, 1.0]:
			k.box("green_paint", Vector3(s * 1.74, 1.4, z), Vector3(0.42, 2.8, 0.46), 0)
			k.box("metal_dk", Vector3(s * 1.52, 1.4, z), Vector3(0.05, 2.8, 0.52), 0)
			k.box("ochre", Vector3(s * 1.5, 1.0, z - 0.235), Vector3(0.06, 1.2, 0.02), 0)
			k.box("ochre", Vector3(s * 1.5, 1.0, z + 0.235), Vector3(0.06, 1.2, 0.02), 0)
			k.shape(Vector3(s * 1.74, 1.4, z), Vector3(0.44, 2.8, 0.5))
			for y: float in [0.35, 1.05, 1.75, 2.45]:
				for e: float in [-0.25, 0.25]:
					t.cyl("metal", Vector3(s * 1.72, y, z + e - signf(e) * 0.02), 0.025, 0.02, 0.022, 7, 0, Basis(Vector3.RIGHT, PI * 0.5 * signf(e)))
		k.box("green_paint", Vector3(0, 3.13, z), Vector3(3.9, 0.72, 0.46), 0)
		k.box("metal_dk", Vector3(0, 2.77, z), Vector3(3.1, 0.05, 0.52), 0)
		sec += 1
		_number("SECTION %s" % ["A", "B", "C", "D", "E", "F"][sec], Vector3(0, 3.1, z - 0.245), 1.6, PI, "ochre")
		_number("SECTION %s" % ["A", "B", "C", "D", "E", "F"][sec - 1], Vector3(0, 3.1, z + 0.245), 1.6, 0.0, "ochre")
	# overhead: the mains, the cables
	_pipe(Vector3(-1.62, 3.26, z0), Vector3(-1.62, 3.26, 37.2), 0.07, "enam_red")
	_pipe(Vector3(-1.42, 3.32, z0), Vector3(-1.42, 3.32, 37.2), 0.045, "metal")
	_pipe(Vector3(1.62, 3.22, z0), Vector3(1.62, 3.22, 37.2), 0.085, "enam_navy")
	_pipe(Vector3(1.38, 3.3, z0), Vector3(1.38, 3.3, 37.2), 0.05, "enam_green")
	for z: float in [-30.0, -21.5, -8.0, 3.0, 15.6, 27.6]:
		_valve(Vector3(-1.62, 3.19, z), Vector3(0.3, -0.95, 0).normalized())
	# a sign out over every door, so you can read them all from the end
	for e in NAMES:
		var s := signf(float(e[0]))
		var z := float(e[1]) - 37.5
		k.box("metal_dk", Vector3(s * 1.42, 2.62, z), Vector3(0.96, 0.27, 0.05), 0)
		_number(String(e[2]), Vector3(s * 1.42, 2.62, z - 0.035), 0.9, PI)
		_number(String(e[2]), Vector3(s * 1.42, 2.62, z + 0.035), 0.9)
		rod(t, Vector3(s * 1.05, 2.74, z), Vector3(s * 1.05, 3.5, z), 0.008, "metal_dk", 4)
		rod(t, Vector3(s * 1.8, 2.74, z), Vector3(s * 1.8, 3.5, z), 0.008, "metal_dk", 4)
	# three lines on the floor: red to the clinic, yellow to the mess, blue to the door
	for e in [["enam_red", -1.22, z0, 6.5], ["ochre", -1.1, z0, -24.5], ["enam_navy", -0.98, z0, 37.2]]:
		k.box(e[0], Vector3(e[1], 0.011, (float(e[2]) + float(e[3])) * 0.5), Vector3(0.08, 0.006, float(e[3]) - float(e[2])), 0)
	# along the walls
	for e in [["fire", -1.0, 14.0], ["note", 1.0, 18.6], ["bench", -1.0, 24.0], ["fire", 1.0, 35.0], ["note", -1.0, 36.2], ["bench", 1.0, 47.0], ["trolley", -1.0, 48.4], ["note", 1.0, 52.8], ["fire", -1.0, 60.0],
			["bench", 1.0, 64.4], ["boxes", -1.0, 4.4], ["clock", -1.0, 40.6], ["phone", 1.0, 38.8], ["phone", -1.0, 64.6], ["drum", 1.0, 5.0], ["clock", 1.0, 24.4]]:
		_along(e[0], e[1], float(e[2]) - 37.5)
	for z: float in [-33.0, -26.5, -14.5, -3.4, 8.6, 20.6, 32.0]:
		for s: float in [-1.0, 1.0]:
			_wall_lamp(Vector3(s * 1.93, 2.25, z), Vector3(-s, 0, 0), not (z == -14.5 and s > 0.0) and not (z == 20.6 and s < 0.0))
		glow(Vector3(0, 2.2, z), Color(1.0, 0.84, 0.6), 5.0)

func _wall_lamp(p: Vector3, nn: Vector3, lit := true) -> void:
	var b := Basis(Quaternion(Vector3.UP, nn))
	t.cyl("metal_dk", p, 0.09, 0.08, 0.04, 12, 0, b)
	k.lathe(p + nn * 0.04, b, [[0.06, 0.0, "warm" if lit else "cream"], [0.066, 0.05, "warm" if lit else "cream"], [0.05, 0.11, "warm" if lit else "cream"], [0.0, 0.13, "warm" if lit else "cream"]], 10)
	for q in 4:
		var u := b * Vector3(cos(q * PI * 0.5), 0, sin(q * PI * 0.5)) * 0.08
		rod(t, p + nn * 0.03 + u, p + nn * 0.13 + u * 0.7, 0.005, "metal_dk", 4)
		rod(t, p + nn * 0.13 + u * 0.7, p + nn * 0.18, 0.005, "metal_dk", 4)

func _along(what: String, s: float, z: float) -> void:
	var x := s * 1.93
	var nn := Vector3(-s, 0, 0)
	var yaw := -s * PI * 0.5
	var b := Basis(Vector3.UP, yaw)
	match what:
		"fire":
			k.box("enam_red", Vector3(x - s * 0.09, 1.35, z), Vector3(0.75, 0.75, 0.18), 0, b)
			t.lathe(Vector3(x - s * 0.18, 1.35, z), Basis(Quaternion(Vector3.UP, nn)), [[0.0, 0.0, "metal_dk"], [0.26, 0.0, "metal_dk"], [0.28, 0.02, "cream"], [0.2, 0.05, "cream"], [0.1, 0.03, "metal"], [0.0, 0.06, "metal"]], 18)
			for q in 2:
				t.lathe(Vector3(x - s * 0.16, 0.0, z - 0.2 + q * 0.42), Basis(), [[0.1, 0.0, "enam_red"], [0.14, 0.26, "enam_red"], [0.13, 0.26, "ochre"], [0.0, 0.22, "ochre"]], 11)
			_number("FIRE POINT", Vector3(x - s * 0.02, 1.95, z), 0.8, yaw, "enam_red", Color(0.92, 0.88, 0.78))
		"note":
			k.box("oak", Vector3(x - s * 0.02, 1.55, z), Vector3(1.5, 1.0, 0.04), 0, b)
			for q in 7:
				paper(Vector3(x - s * 0.045, 1.32 + 0.42 * (q % 2) + rng.randf_range(-0.04, 0.04), z - 0.55 + (q / 2) * 0.36), nn, 0.28, 0.36)
		"bench":
			bench(s * 1.66, z, yaw, 1.8)
		"trolley":
			if room(s * 1.55, z, 0.7, 1.3, 1.0):
				var p := Vector3(s * 1.55, 0, z)
				for y: float in [0.28, 0.85]:
					k.box("metal", p + Vector3(0, y, 0), Vector3(0.55, 0.03, 1.1), 0)
				for c in [Vector2(-0.25, -0.52), Vector2(0.25, -0.52), Vector2(0.25, 0.52), Vector2(-0.25, 0.52)]:
					rod(t, p + Vector3(c.x, 0.08, c.y), p + Vector3(c.x, 0.98, c.y), 0.014, "metal")
					t.cyl("enam_black", p + Vector3(c.x - 0.015, 0.05, c.y), 0.05, 0.05, 0.03, 9, 0, Basis(Vector3.BACK, -PI * 0.5))
				for q in 5:
					k.box("cloth_white", p + Vector3(0, 0.9 + q * 0.055, 0.12), Vector3(0.44, 0.05, 0.5), 0, Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)))
				scan("medical_box", p + Vector3(0, 0.3, -0.2), 0.2)
				k.shape(p + Vector3(0, 0.5, 0), Vector3(0.58, 1.0, 1.15))
		"boxes":
			if room(s * 1.5, z, 0.8, 1.5, 1.3):
				crate(Vector3(s * 1.52, 0, z - 0.35), 0.85, 0.1)
				crate(Vector3(s * 1.52, 0, z + 0.4), 0.75, -0.2)
				k.shape(Vector3(s * 1.52, 0.35, z), Vector3(0.65, 0.7, 1.35))
		"drum":
			if room(s * 1.55, z, 0.7, 0.7, 1.0):
				scan("Barrel_01", Vector3(s * 1.55, 0, z), 0.4)
				k.shape(Vector3(s * 1.55, 0.45, z), Vector3(0.6, 0.9, 0.6))
		"clock":
			var q4 := Basis(Quaternion(Vector3.UP, nn))
			k.cyl("metal_dk", Vector3(x, 2.35, z), 0.2, 0.2, 0.06, 20, 0, q4)
			k.cyl("cream", Vector3(x, 2.35, z) + nn * 0.06, 0.18, 0.18, 0.006, 20, 0, q4)
			t.box("enam_black", Vector3(x, 2.39, z) + nn * 0.072, Vector3(0.014, 0.1, 0.004), 0, b)
			t.box("enam_black", Vector3(x, 2.35, z + 0.05) + nn * 0.072, Vector3(0.13, 0.012, 0.004), 0, b)
		"phone":
			k.box("enam_black", Vector3(x - s * 0.06, 1.45, z), Vector3(0.2, 0.3, 0.12), 0, b)
			t.cyl("cream", Vector3(x - s * 0.12, 1.42, z), 0.055, 0.055, 0.012, 14, 0, Basis(Quaternion(Vector3.UP, nn)))
			t.box("enam_black", Vector3(x - s * 0.14, 1.62, z), Vector3(0.24, 0.045, 0.05), 0, b)
			for q in 9:
				t.box("dark", Vector3(x - s * 0.1, 1.28 - q * 0.035, z - 0.09 + 0.02 * sin(q * 1.7)), Vector3(0.02, 0.03, 0.02), 0)
			_number("CALL", Vector3(x - s * 0.02, 1.85, z), 0.34, yaw)

func _hall_() -> void:
	# z here: -8 the corridor's mouth, +8 the great door. A gallery over the mouth, with a rail, plants, and the banner
	var gz := -7.2
	k.box("metal_dk", Vector3(0, 3.62, gz), Vector3(24.0, 0.16, 1.5), 0)
	k.box("ochre", Vector3(0, 3.62, gz + 0.76), Vector3(24.0, 0.18, 0.03), 0)
	k.shape(Vector3(0, 3.62, gz), Vector3(24.0, 0.18, 1.5))
	for y: float in [0.45, 0.8, 1.1]:
		rod(k, Vector3(-12.0, 3.7 + y, gz + 0.68), Vector3(12.0, 3.7 + y, gz + 0.68), 0.022, "metal", 7)
	for q in 13:
		rod(k, Vector3(-12.0 + q * 2.0, 3.7, gz + 0.68), Vector3(-12.0 + q * 2.0, 4.8, gz + 0.68), 0.026, "metal", 7)
	for s: float in [-1.0, 1.0]:
		for x: float in [3.0, 7.4, 11.4]:          # brackets under it
			k.box("metal_dk", Vector3(s * x, 3.25, gz - 0.1), Vector3(0.1, 0.1, 1.25), 0, Basis(Vector3.RIGHT, -0.6))
		_palm(Vector3(s * 5.4, 3.7, gz - 0.1))
		_palm(Vector3(s * 9.8, 3.7, gz - 0.1))
		# the banners
		k.box("enam_navy", Vector3(s * 3.9, 2.75, gz + 0.8), Vector3(1.0, 1.9, 0.02), 0)
		k.box("ochre", Vector3(s * 3.9, 1.86, gz + 0.8), Vector3(1.0, 0.09, 0.024), 0)
		k.box("ochre", Vector3(s * 3.9, 3.55, gz + 0.8), Vector3(1.0, 0.09, 0.024), 0)
		var l := Label3D.new()
		l.text = "12"
		l.font_size = 128
		l.pixel_size = 0.0055
		l.modulate = Color(0.78, 0.55, 0.16)
		l.outline_size = 0
		l.shaded = true
		l.position = Vector3(s * 3.9, 2.75, gz + 0.815)
		n.add_child(l)
	k.box("green_paint", Vector3(0, 5.55, -7.72), Vector3(9.0, 0.95, 0.06), 0)
	_number("HAVEN 12     SAFE BELOW", Vector3(0, 5.55, -7.66), 8.4, 0.0, "enam_cream")
	for q in 4:
		_wall_lamp(Vector3(-9.0 + q * 6.0, 4.9, -7.85), Vector3(0, 0, 1))
	# the hosing-down: an arch of pipe with roses on it, a grating under
	var az := 1.6
	k.box("metal_dk", Vector3(0, 0.02, az), Vector3(4.2, 0.02, 2.6), 0)
	for q in 20:
		t.box("metal", Vector3(-2.0 + q * 0.21, 0.034, az), Vector3(0.03, 0.012, 2.5), 0)
	for e: float in [-1.1, 0.0, 1.1]:
		for s: float in [-1.0, 1.0]:
			rod(k, Vector3(s * 2.35, 0.0, az + e), Vector3(s * 2.35, 2.9, az + e), 0.05, "enam_cream", 9)
			for y: float in [0.6, 1.2, 1.8, 2.4]:
				t.lathe(Vector3(s * 2.3, y, az + e), Basis(Quaternion(Vector3.UP, Vector3(-s, 0, 0))), [[0.012, 0.0, "brass"], [0.014, 0.05, "brass"], [0.05, 0.09, "brass"], [0.0, 0.1, "dark"]], 9)
		rod(k, Vector3(-2.35, 2.9, az + e), Vector3(2.35, 2.9, az + e), 0.05, "enam_cream", 9)
	for s: float in [-1.0, 1.0]:
		k.shape(Vector3(s * 2.38, 1.4, az), Vector3(0.14, 2.8, 2.4))
		k.box("enam_cream", Vector3(s * 2.62, 0.9, az), Vector3(0.36, 1.1, 0.7), 0)
		_gauge(Vector3(s * 2.62, 1.2, az - 0.36), Vector3(0, 0, -1), 0.08)
		_valve(Vector3(s * 2.62, 0.8, az - 0.35), Vector3(0, 0, -1))
		k.shape(Vector3(s * 2.62, 0.75, az), Vector3(0.36, 1.5, 0.7))
	k.box("green_paint", Vector3(0, 3.2, az), Vector3(4.9, 0.5, 0.1), 0)
	_number("DECONTAMINATION", Vector3(0, 3.2, az - 0.06), 3.4, PI)
	_number("DECONTAMINATION", Vector3(0, 3.2, az + 0.06), 3.4)
	glow(Vector3(0, 2.6, az), Color(0.75, 0.95, 1.0), 5.0)
	# the line you queue along either side, and where you're signed in
	for e in [[-11.8, -7.4], [-5.0, -3.0], [3.0, 5.6]]:
		for y: float in [0.5, 1.0]:
			rod(k, Vector3(e[0], y, az), Vector3(e[1], y, az), 0.026, "metal", 8)
		var q := float(e[0])
		while q <= float(e[1]) + 0.01:
			rod(k, Vector3(q, 0, az), Vector3(q, 1.04, az), 0.03, "metal_dk", 8)
			q += (float(e[1]) - float(e[0])) / maxf(1.0, roundf((float(e[1]) - float(e[0])) / 1.6))
		k.shape(Vector3((float(e[0]) + float(e[1])) * 0.5, 0.52, az), Vector3(float(e[1]) - float(e[0]), 1.04, 0.08))
	if room(-7.0, 4.6, 2.9, 2.3, 2.6):
		var p := Vector3(-7.0, 0, 4.6)
		k.box("green_paint", p + Vector3(0, 0.5, -1.0), Vector3(2.6, 1.0, 0.08), 0)
		k.box("green_paint", p + Vector3(-1.3, 0.5, 0), Vector3(0.08, 1.0, 2.0), 0)
		k.box("oak", p + Vector3(0, 1.03, -0.95), Vector3(2.7, 0.05, 0.5), 0)
		k.box("shopglass", p + Vector3(0, 1.7, -1.0), Vector3(2.5, 1.1, 0.012), 0)
		k.box("shopglass", p + Vector3(-1.3, 1.7, 0), Vector3(0.012, 1.1, 1.9), 0)
		for c in [Vector2(-1.3, -1.0), Vector2(1.3, -1.0), Vector2(-1.3, 1.0), Vector2(1.3, 1.0)]:
			k.box("metal_dk", p + Vector3(c.x, 1.25, c.y), Vector3(0.09, 2.5, 0.09), 0)
		k.box("green_paint", p + Vector3(0, 2.5, 0), Vector3(2.9, 0.1, 2.3), 0)
		_number("ENTRY CONTROL", p + Vector3(0, 2.72, -1.1), 2.2, PI)
		t.box("cream", p + Vector3(0.4, 1.065, -0.9), Vector3(0.42, 0.025, 0.3), 0, Basis(Vector3.UP, 0.1))
		scan("alarm_clock_01", p + Vector3(-0.7, 1.055, -0.85), 0.2)
		DreamFit.chair(k, p + Vector3(0.1, 0, -0.25), PI, "hide")
		k.shape(p + Vector3(0, 0.55, -1.0), Vector3(2.7, 1.1, 0.4))
		k.shape(p + Vector3(-1.3, 1.25, 0), Vector3(0.12, 2.5, 2.0))
		glow(p + Vector3(0, 2.2, 0), Color(1.0, 0.85, 0.6), 4.0)
	# what works the door: a pump as big as a car, its rams and hoses, on the side it doesn't roll to
	if room(-6.4, 7.0, 4.2, 1.7, 2.4, true, 0.2):
		var p := Vector3(-6.4, 0, 7.0)
		k.box("metal_dk", p + Vector3(0, 0.15, 0), Vector3(4.0, 0.3, 1.5), 0)
		k.lathe(p + Vector3(-0.3, 0.95, 0), Basis(Vector3.BACK, PI * 0.5), [[0.0, -1.4, "enam_green"], [0.5, -1.36, "enam_green"], [0.6, -1.2, "enam_green"], [0.6, 0.9, "enam_green"], [0.5, 1.06, "enam_green"], [0.2, 1.1, "metal"], [0.0, 1.1, "metal"]], 20)
		for s: float in [-0.9, 0.4]:
			k.lathe(p + Vector3(s, 0.95, 0), Basis(Vector3.BACK, PI * 0.5), [[0.6, -0.05, "metal"], [0.65, -0.05, "metal"], [0.65, 0.05, "metal"], [0.6, 0.05, "metal"]], 20)
		for y: float in [0.7, 1.35]:
			rod(k, p + Vector3(1.1, y, 0.2), p + Vector3(2.0, y, 0.2), 0.14, "enam_red", 12)
			rod(k, p + Vector3(2.0, y, 0.2), p + Vector3(3.2, y + 0.3, 0.5), 0.07, "metal", 10)
		for q in 3:
			var a := p + Vector3(-1.2 + q * 0.6, 1.5, -0.2)
			rod(t, a, a + Vector3(0.1, 0.6, 0.2), 0.03, "enam_black", 7)
			rod(t, a + Vector3(0.1, 0.6, 0.2), p + Vector3(1.5, 1.45, 0.1), 0.03, "enam_black", 7)
		_gauge(p + Vector3(-0.6, 1.2, -0.62), Vector3(0, 0.3, -1).normalized(), 0.12)
		_gauge(p + Vector3(-0.2, 1.2, -0.62), Vector3(0, 0.3, -1).normalized(), 0.12)
		_valve(p + Vector3(0.3, 1.0, -0.62), Vector3(0, 0, -1), "ochre")
		k.shape(p + Vector3(0, 0.8, 0), Vector3(4.0, 1.6, 1.4))
	k.lathe(Vector3(0, 0.008, -3.4), Basis(), [[2.05, 0.0, "enam_navy"], [2.05, 0.004, "enam_navy"], [1.86, 0.0045, "ochre"], [1.8, 0.005, "enam_navy"], [0.0, 0.005, "enam_navy"]], 44)
	var em := Label3D.new()
	em.text = "12"
	em.font = Signs.font("type")
	em.font_size = 256
	em.pixel_size = 0.0085
	em.modulate = Color(0.7, 0.5, 0.16)
	em.outline_size = 0
	em.shaded = true
	em.position = Vector3(0, 0.02, -3.4)
	em.rotation = Vector3(-PI * 0.5, PI, 0)
	n.add_child(em)
	for s: float in [-1.0, 1.0]:
		bench(s * 11.6, -1.4, -s * PI * 0.5, 2.6)
		bench(s * 11.6, 2.8 if s < 0.0 else 3.4, -s * PI * 0.5, 2.6)
	for q in 28:
		t.box("ochre" if q % 2 == 0 else "enam_black", Vector3(-4.2 + q * 0.31, 0.013, 5.2), Vector3(0.31, 0.007, 0.22), 0)
	# waiting to go out, or never unpacked
	for e in [["case_army", -10.9, -5.2, 1.57], ["old_military_crate", -10.8, -4.0, 1.4], ["case_wood", 10.9, -5.4, -1.5], ["vintage_suitcase", 10.6, -4.3, 0.4], ["vintage_suitcase", 10.95, -3.8, 1.2]]:
		if room(e[1], e[2], 0.9, 0.9, 0.8):
			scan(e[0], Vector3(e[1], 0, e[2]), e[3])
			k.shape(Vector3(e[1], 0.25, e[2]), Vector3(0.75, 0.5, 0.75))
	bench(6.6, -6.0, 0.0, 2.2)
	bench(-6.6, -6.0, 0.0, 2.2)
	# a wall of the first ones in: forty years of photographs
	for i in 2:
		for q in 9:
			var c := Vector3(11.98, 1.45 + i * 0.75, -5.6 + q * 0.62)
			t.box("oak", c, Vector3(0.03, 0.62, 0.5), 0)
			paper(c - Vector3(0.02, 0, 0), Vector3(-1, 0, 0), 0.42, 0.52)
	_number("THE FIRST FORTY", Vector3(11.96, 2.75, -3.1), 2.2, -PI * 0.5)
	# big lamps on chains
	for e in [[-5.5, -2.6], [5.5, -2.6], [-5.5, 3.6], [5.5, 3.6]]:
		var p := Vector3(e[0], 4.9, e[1])
		rod(k, p + Vector3(0, 0.45, 0), Vector3(p.x, H, p.z), 0.014, "metal_dk", 5)
		k.lathe(p, Basis(), [[0.62, 0.0, "enam_green"], [0.63, 0.03, "enam_green"], [0.3, 0.32, "enam_green"], [0.12, 0.45, "metal_dk"], [0.0, 0.46, "metal_dk"]], 22)
		k.lathe(p, Basis(), [[0.0, 0.06, "warm"], [0.2, 0.08, "warm"], [0.22, 0.14, "warm"], [0.0, 0.24, "cream"]], 14)
		glow(p - Vector3(0, 0.5, 0), Color(1.0, 0.86, 0.62), 8.5)
	for s: float in [-1.0, 1.0]:
		_pipe(Vector3(s * 11.8, 6.4, -7.8), Vector3(s * 11.8, 6.4, 7.8), 0.13, ["enam_red", "enam_navy"][int(s > 0.0)])
		_pipe(Vector3(s * 11.55, 6.65, -7.8), Vector3(s * 11.55, 6.65, 7.8), 0.07, "metal")
