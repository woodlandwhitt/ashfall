# What's round a house besides the house (build 110). Walked through as a critic would, the settlements past the valley were
# sheds put down on bare earth like boxes on a table: nothing led to a door, nothing leaned on a wall, nothing grew at the
# foot of one. This gives each home the ground it's worn (a trodden way from its door to the road or the fire, the strip
# under its eaves the rain drips on) and a yard behind: wood stacked and split, wash day, a truck up on blocks, the junk
# that's too good to throw out. And weeds: scrub.gdshader's cards, where nobody walks, thickest along walls.
# `plan` is called at the end of Frontier.layout(), so a yard's solids are in the region's list like everything else's.
class_name Yards
extends RefCounted

static var homes: Array = []         # [x, z, quarter turns, half width, half depth, door's x]: Frontier's homes
static var ways: Array = []          # each a PackedVector2Array: a door, then where it goes
static var on_way := {}              # squares of a metre somebody walks on
static var sol := {}                 # 8 m squares -> the solids standing on the ground there
static var keep := {}                # 4 m squares -> places that have to be got at
static var refused := {}
static var _mat: ShaderMaterial

static func _loc(h: Array, lx: float, lz: float) -> Vector2:
	var v := Basis(Vector3.UP, int(h[2]) * PI * 0.5) * Vector3(lx, 0, lz)
	return Vector2(float(h[0]) + v.x, float(h[1]) + v.z)

# ---------------------------------------------------------------- what's where
static func _index() -> void:
	sol.clear()
	for s in Game.region.get("solids", []):
		if float(s[4]) > -900.0 and float(s[4]) > Game.height((float(s[0]) + float(s[1])) * 0.5, (float(s[2]) + float(s[3])) * 0.5) + 2.2:
			continue
		if float(s[1]) - float(s[0]) > 90.0 or float(s[3]) - float(s[2]) > 90.0:
			continue
		for i in range(floori(float(s[0]) / 8.0), floori(float(s[1]) / 8.0) + 1):
			for j in range(floori(float(s[2]) / 8.0), floori(float(s[3]) / 8.0) + 1):
				sol.get_or_add(Vector2i(i, j), []).append(s)

static func _keepers() -> void:
	keep.clear()
	for l in [Game.region.get("npcs", []), Game.region.get("points", []), Game.W.get("npcs", []), Game.W.get("points", []), Game.W.get("chests", []), Game.W.get("terminals", []), Game.W.get("benches", []), Game.W.get("pickups", [])]:
		for q in l:
			if q is Dictionary and q.has("x") and q.has("z"):
				var p := Vector2(float(q.x), float(q.z))
				keep.get_or_add(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []).append(p)

static func solid(x: float, z: float, m := 0.0) -> bool:
	for i in range(floori((x - m) / 8.0), floori((x + m) / 8.0) + 1):
		for j in range(floori((z - m) / 8.0), floori((z + m) / 8.0) + 1):
			for s in sol.get(Vector2i(i, j), []):
				if x > float(s[0]) - m and x < float(s[1]) + m and z > float(s[2]) - m and z < float(s[3]) + m:
					var g := Game.height(x, z)
					if float(s[5]) > g + 0.2 and (float(s[4]) <= -900.0 or float(s[4]) < g + 1.8):
						return true
	return false

static func kept(x: float, z: float, r: float) -> bool:
	var c := Vector2i(floori(x / 4.0), floori(z / 4.0))
	for i in range(c.x - 1, c.x + 2):
		for j in range(c.y - 1, c.y + 2):
			for p: Vector2 in keep.get(Vector2i(i, j), []):
				if Vector2(x, z).distance_to(p) < r:
					return true
	return false

static var _town := {}               # 12 m squares with somebody's house in or next to them
static func town(x: float, z: float) -> bool:
	return _town.has(Vector2i(floori(x / 12.0), floori(z / 12.0)))

static func walked(x: float, z: float) -> bool:
	return on_way.has(Vector2i(floori(x), floori(z)))

# ---------------------------------------------------------------- the plan
const HOMES := ["shack", "cabin", "hall"]
const HUBS := ["campfire", "well", "handpump", "water_tower", "stall"]
static func plan(L: Array) -> void:
	if Game.area != "world" or Game.region.is_empty() or OS.get_cmdline_user_args().has("--noyards"):
		return
	var t0 := Time.get_ticks_msec()
	homes.clear()
	ways.clear()
	on_way.clear()
	refused.clear()
	_index()
	_keepers()
	var hubs: Array = []
	var stood: Array = []         # [middle, reach] of Frontier's own loose things
	for d in L:
		if d.has("y"):
			continue
		var k := String(d.k)
		if k in HUBS:
			hubs.append(Vector2(float(d.x), float(d.z)))
		if k in HOMES:
			homes.append([float(d.x), float(d.z), int(d.r), float(d.get("w", 6)) * 0.5, float(d.get("d", 5)) * 0.5, float(d.get("door", 0.0))])
		elif not k in ["trod", "yard", "dress", "lights"]:
			stood.append([Vector2(float(d.x), float(d.z)), maxf(Frontier._lr(d), maxf(float(d.get("w", 0.0)), float(d.get("d", 0.0))) * 0.6)])
	var new: Array = []
	# the ways: from the valley's street doors too
	var doors: Array = []
	for i in homes.size():
		var h: Array = homes[i]
		doors.append([_loc(h, h[5], float(h[4]) + 0.1), _loc(h, h[5], float(h[4]) + 1.6), i])
	for q in Game.W.get("points", []) + Game.region.get("points", []):
		if String(q.get("id", "")) == "cellin":
			doors.append([Vector2(float(q.x), float(q.z)), Vector2(float(q.x), float(q.z)), -1])
	for e in doors:
		var w := _way(e[0], e[1], hubs)
		if not w.is_empty():
			ways.append(w)
			for i in w.size() - 1:
				for t in 5:
					var p := w[i].lerp(w[i + 1], t / 5.0)
					for o in [Vector2.ZERO, Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
						on_way[Vector2i(floori(p.x + o.x), floori(p.y + o.y))] = true
		var h: Array = homes[e[2]] if e[2] >= 0 else []
		if w.is_empty() and h.is_empty():
			continue
		new.append({"k": "trod", "x": float(h[0]) if not h.is_empty() else w[0].x, "z": float(h[1]) if not h.is_empty() else w[0].y, "r": 0, "way": w, "of_home": e[2]})
	# the yards: a big thing and a small one to a home, behind it or beside it
	var got := {}
	for i in homes.size():
		var h: Array = homes[i]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("yard%.0f,%.0f" % [h[0], h[1]])
		var big: Array = BIG.keys()
		for q in range(big.size() - 1, 0, -1):
			var o := rng.randi() % (q + 1)
			var t = big[q]
			big[q] = big[o]
			big[o] = t
		var small: Array = SMALL.keys()
		small.append(small.pop_at(rng.randi() % 3))
		small.append(small.pop_at(rng.randi() % 2))
		var sides := [2, 1, 3] if rng.randf() < 0.5 else [2, 3, 1]
		for pass_ in 2:
			var done := false
			for kind: String in (big if pass_ == 0 else small):
				# (the one there's least of so far, among those that fit)
				if done or (pass_ == 0 and int(got.get(kind, 0)) > homes.size() / 5 + 1):
					continue
				var sz: Vector2 = (BIG if pass_ == 0 else SMALL)[kind]
				for side: int in sides:
					var run: float = float(h[3]) if side == 2 else float(h[4])
					var out: float = float(h[4]) if side == 2 else float(h[3])
					var a := (side * PI * 0.5)
					var tries := [0.0, 0.5, -0.5, 1.0, -1.0]
					for t: float in tries:
						var along := t * maxf(0.0, run - sz.x * 0.5)
						var l := Vector3(along, 0, out + 0.32 + sz.y * 0.5).rotated(Vector3.UP, a)
						var c := _loc(h, l.x, l.z)
						var turn := (int(h[2]) + side) % 4
						if not _free(c, turn, sz, h, stood):
							continue
						new.append({"k": "yard", "x": c.x, "z": c.y, "r": turn, "what": kind, "seed": rng.randi() % 100000, "wd": sz.x, "dp": sz.y})
						stood.append([c, maxf(sz.x, sz.y) * 0.5])
						got[kind] = int(got.get(kind, 0)) + 1
						done = true
						break
					if done:
						break
	L.append_array(new)
	if OS.has_environment("YARDS"):
		for d in new:
			if d.k == "yard":
				print("YARD %s %.1f %.1f r%d" % [d.what, d.x, d.z, d.r])
	print("YARDS %d ms: %d homes, %d ways, %s" % [Time.get_ticks_msec() - t0, homes.size(), ways.size(), str(got)])

static func _free(c: Vector2, turn: int, sz: Vector2, h: Array, stood: Array) -> bool:
	var b := Basis(Vector3.UP, turn * PI * 0.5)
	var g0 := Game.height(c.x, c.y)
	for t in stood:
		if c.distance_to(t[0]) < float(t[1]) + maxf(sz.x, sz.y) * 0.5:
			refused["something there"] = int(refused.get("something there", 0)) + 1
			return false
	var nx := maxi(2, ceili(sz.x / 0.6))
	var nz := maxi(2, ceili(sz.y / 0.6))
	for i in nx + 1:
		for j in nz + 1:
			var v := b * Vector3((float(i) / nx - 0.5) * sz.x, 0, (float(j) / nz - 0.5) * sz.y)
			var x := c.x + v.x
			var z := c.y + v.z
			var why := ""
			if Frontier.on_road(x, z):
				why = "road"
			elif absf(Game.height(x, z) - g0) > 0.35:
				why = "slope"
			elif walked(x, z):
				why = "somebody's way"
			elif solid(x, z, 0.15) or Frontier.in_building(x, z, 0.12):
				why = "a wall"
			elif kept(x, z, 1.5):
				why = "a place to get at"
			if why != "":
				refused[why] = int(refused.get(why, 0)) + 1
				return false
	return true

# from a door out to the road, or if there's none near, the fire or the well: the first that can be walked to straight
static func _way(d0: Vector2, d1: Vector2, hubs: Array) -> PackedVector2Array:
	var ends: Array = []
	for i in 32:
		var u := Vector2.from_angle(i * TAU / 32.0)
		for r in range(3, 34):
			var p := d1 + u * r
			if Frontier.on_road(p.x, p.y):
				ends.append([r, p + u * 0.6])
				break
	for h: Vector2 in hubs:
		var r := d1.distance_to(h)
		if r > 4.0 and r < 36.0:
			ends.append([r * 1.35, h + (d1 - h).normalized() * 1.7])
	ends.sort_custom(func(a, b): return a[0] < b[0])
	for e in ends.slice(0, 9):
		var to: Vector2 = e[1]
		var side := (to - d1).orthogonal().normalized()
		for bend: float in [0.09, -0.09, 0.24, -0.24]:
			var pts := PackedVector2Array([d0])
			var n := maxi(3, int(d1.distance_to(to) / 1.1))
			var ok := true
			for i in n + 1:
				var t := float(i) / n
				var p := d1.lerp(to, t) + side * sin(t * PI) * bend * d1.distance_to(to) + side * sin(t * 7.0 + d1.x) * 0.16
				if i > 0 and (solid(p.x, p.y, 0.5) or Frontier.in_building(p.x, p.y, 0.5)):
					ok = false
					break
				pts.append(p)
			if ok:
				return pts
	return PackedVector2Array()

# ---------------------------------------------------------------- the worn ground
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/trodden.gdshader")
		_mat.render_priority = -1
	return _mat

# UV: metres across (0 the wall or the middle of the way) and along; COLOR.r: 1 a way, 0 the strip under the eaves
static func trod(d: Dictionary) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := Vector3(float(d.x), Frontier._ground(d), float(d.z))
	var way: PackedVector2Array = d.way
	if way.size() > 1:
		var run := 0.0
		var rows: Array = []
		for i in way.size():
			var u := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
			if i > 0:
				run += way[i].distance_to(way[i - 1])
			rows.append([way[i], u.orthogonal(), run])
		for i in rows.size() - 1:
			for k in 4:
				_quad(st, o, rows[i], rows[i + 1], -1.2 + k * 0.6, -0.6 + k * 0.6, run)
	if int(d.of_home) >= 0:
		var h: Array = homes[int(d.of_home)]
		var hw: float = h[3]
		var hd: float = h[4]
		var ring := [Vector2(-hw, hd), Vector2(hw, hd), Vector2(hw, -hd), Vector2(-hw, -hd)]
		var along := 0.0
		for s in 4:
			var a: Vector2 = ring[s]
			var b: Vector2 = ring[(s + 1) % 4]
			var L := a.distance_to(b)
			var u := (b - a) / L
			var n := maxi(2, int(L / 0.9))
			var nn: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][s]
			for i in n:
				for k in 3:
					var q: Array = []
					for c in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
						var across := float(c[1]) * 0.55
						# (mitred at the corners)
						var t := lerpf(-across, L + across, float(c[0]) / n)
						var lp := a + u * t + nn * (across - 0.05)
						q.append([_loc(h, lp.x, lp.y), Vector2(across, along + t)])
					for c: int in [0, 1, 2, 0, 2, 3]:
						_v(st, o, q[c][0], q[c][1], Color(0, 0, 0))
			along += L
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Trod"
	mi.mesh = st.commit()
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 95.0
	var n := Node3D.new()
	n.add_child(mi)
	return n

static func _quad(st: SurfaceTool, o: Vector3, A: Array, B: Array, u0: float, u1: float, total: float) -> void:
	var c := [[A, u0], [B, u0], [B, u1], [A, u1]]
	for i: int in [0, 2, 1, 0, 3, 2]:
		var r: Array = c[i][0]
		var u: float = c[i][1]
		_v(st, o, (r[0] as Vector2) + (r[1] as Vector2) * u, Vector2(u, r[2]), Color(1, clampf(float(r[2]) / 1.5, 0.0, 1.0), clampf((total - float(r[2])) / 1.5, 0.0, 1.0)))

static func _v(st: SurfaceTool, o: Vector3, p: Vector2, uv: Vector2, c: Color) -> void:
	st.set_color(c)
	st.set_uv(uv)
	st.add_vertex(Vector3(p.x, Game.height(p.x, p.y) + 0.022, p.y) - o)

# ---------------------------------------------------------------- the yards
# how much ground each wants, along the wall and out from it
const BIG := {"wood": Vector2(3.4, 2.3), "truck": Vector2(5.2, 2.7), "works": Vector2(3.6, 1.9), "hutch": Vector2(3.0, 2.0), "fire": Vector2(2.8, 2.8), "junk": Vector2(3.4, 1.7), "hides": Vector2(3.2, 1.7)}
const SMALL := {"wash": Vector2(2.2, 1.1), "butt": Vector2(1.7, 0.95), "stores": Vector2(1.9, 0.95)}

static func scan(d: Dictionary, id: String, p: Vector3, yaw := 0.0, b := Basis(), sc := 1.0) -> void:
	(d.scans as Array).append([id, Transform3D(Basis(Vector3.UP, yaw) * b * Basis.from_scale(Vector3.ONE * sc), p)])

# (each is built with its back to the wall at -z, so far out as it goes at +z)
static func shape(kit: Frontier.Kit, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.seed)
	d["scans"] = []
	var w := float(d.wd)
	var dp := float(d.dp)
	var back := -dp * 0.5
	var g := func(x: float, z: float) -> float: return Frontier._lifty(d, Vector3(x, 0, z))
	match String(d.what):
		"wood":
			# split wood stacked under a bit of tin, a block with the axe in it, chips all round
			var x0 := -w * 0.5 + 0.2
			var g0: float = g.call(x0 + 1.0, back + 0.4)
			kit.solid_box(AABB(Vector3(x0, -0.3, back + 0.1), Vector3(2.1, 1.5, 0.6)))
			if not kit.solids_only:
				var y := 0.07
				var row := 0
				while y < 1.05:
					var x := x0 + 0.08 + (0.07 if row % 2 else 0.0)
					while x < x0 + 2.0:
						var r := rng.randf_range(0.055, 0.085)
						var m: String = ["log", "plank", "plank_dk"][rng.randi() % 3]
						var z := back + 0.18 + rng.randf_range(-0.03, 0.03)
						kit.cyl(m, Vector3(x, g0 + y, z), r, r * 0.95, 0.44, 5, 0, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, rng.randf() * TAU))
						x += r * 2.0 + 0.012
					y += 0.125
					row += 1
				for sx: float in [x0 - 0.02, x0 + 2.1]:
					for z: float in [back + 0.12, back + 0.68]:
						var gg: float = g.call(sx, z)
						kit.cyl("log", Vector3(sx, gg - 0.2, z), 0.04, 0.035, 1.75 - (0.18 if z > back + 0.3 else 0.0), 6, 0)
				kit.box("tin", Vector3(x0 + 1.04, g0 + 1.47, back + 0.4), Vector3(2.5, 0.025, 0.95), 0, Basis(Vector3.RIGHT, 0.3))
			var bx := w * 0.5 - 0.65
			var bz := dp * 0.5 - 0.75
			var gb: float = g.call(bx, bz)
			kit.solid_box(AABB(Vector3(bx - 0.26, -0.3, bz - 0.26), Vector3(0.52, 0.75, 0.52)))
			if not kit.solids_only:
				kit.lathe(Vector3(bx, gb - 0.05, bz), Basis(), [[0.33, 0.0, "log"], [0.27, 0.12, "log"], [0.25, 0.46, "log"], [0.24, 0.48, "plank"], [0.0, 0.48, "plank"]], 11)
				scan(d, "wooden_axe", Vector3(bx + 0.02, gb + 0.62, bz), 0.7, Basis(Vector3.BACK, PI * 0.5 + 0.55) , 1.0)
				for i in 16:
					var a := rng.randf() * TAU
					var r := rng.randf_range(0.35, 1.15)
					var p := Vector3(bx + cos(a) * r * 0.8, 0, bz + sin(a) * r * 0.7)
					if p.x > w * 0.5 or p.z > dp * 0.5:
						continue
					p.y = float(g.call(p.x, p.z))
					if i % 4 == 0:
						kit.cyl("plank", p + Vector3(0, 0.06, 0), 0.07, 0.06, 0.42, 4, 0, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5))
					else:
						kit.box("plank", p + Vector3(0, 0.012, 0), Vector3(rng.randf_range(0.05, 0.13), 0.016, rng.randf_range(0.03, 0.06)), 0, Basis(Vector3.UP, rng.randf() * TAU))
		"truck":
			# up on blocks, its wheels gone, somebody halfway through the engine
			var gt: float = maxf(maxf(g.call(-1.4, -0.6), g.call(1.4, -0.6)), maxf(g.call(-1.4, 0.7), g.call(1.4, 0.7)))
			kit.solid_box(AABB(Vector3(-2.15, -0.3, -0.85), Vector3(4.3, 2.0, 1.7)))
			if not kit.solids_only:
				d["truck"] = [Vector3(0, gt + 0.42, 0), ["enam_brown", "maroon", "enam_green", "enam_navy"][rng.randi() % 4]]
				for sx: float in [-1.35, 1.35]:
					for sz: float in [-0.55, 0.55]:
						var gg: float = g.call(sx, sz)
						kit.box("concrete_dk", Vector3(sx, (gg + gt + 0.4) * 0.5, sz), Vector3(0.4, gt + 0.4 - gg + 0.06, 0.2), 0, Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)))
				scan(d, "rusted_wheel_rim_01", Vector3(1.9, float(g.call(1.9, 1.05)) + 0.08, 1.05), 0.0, Basis(Vector3.RIGHT, PI * 0.5 - 0.08), 1.1)
				for q in 2:
					scan(d, "old_tyre", Vector3(2.2, float(g.call(2.2, 0.4)) + q * 0.19, 0.4 + q * 0.04), rng.randf() * TAU)
				scan(d, "metal_toolbox", Vector3(-2.3, float(g.call(-2.3, 0.75)), 0.75), 0.5)
				scan(d, "oil_tin", Vector3(-1.85, float(g.call(-1.85, 1.1)), 1.1), 1.0)
		"works":
			var gw: float = g.call(-0.6, back + 0.5)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.15, -0.3, back + 0.1), Vector3(2.1, 1.25, 0.7)))
			if not kit.solids_only:
				var cx := -w * 0.5 + 1.2
				kit.box("plank", Vector3(cx, gw + 0.88, back + 0.45), Vector3(2.1, 0.07, 0.72), 0)
				kit.box("plank_dk", Vector3(cx, gw + 0.3, back + 0.45), Vector3(1.95, 0.04, 0.6), 0)
				for sx: float in [-0.95, 0.95]:
					for sz: float in [0.17, 0.73]:
						kit.box("plank_dk", Vector3(cx + sx, gw + 0.33, back + sz), Vector3(0.09, 1.1, 0.09), 0)
				scan(d, "metal_toolbox", Vector3(cx - 0.6, gw + 0.915, back + 0.45), 0.15)
				scan(d, "small_oil_can_01", Vector3(cx + 0.05, gw + 0.915, back + 0.35), 1.2)
				kit.item("gears", Vector3(cx + 0.4, gw + 0.92, back + 0.5), 0.4)
				kit.item("scrap_metal", Vector3(cx + 0.75, gw + 0.92, back + 0.38), 1.4)
				scan(d, "metal_jerrycan", Vector3(cx + 0.55, gw + 0.32, back + 0.45), 0.2)
				kit.box("canvas", Vector3(cx, gw + 2.05, back + 0.75), Vector3(2.5, 0.02, 1.6), 0, Basis(Vector3.RIGHT, 0.2))
				for sx: float in [-1.18, 1.18]:
					var gg: float = g.call(cx + sx, back + 1.5)
					kit.cyl("log", Vector3(cx + sx, gg - 0.2, back + 1.5), 0.04, 0.035, 2.12 + gw - gg, 6, 0)
			scan(d, "hand_truck", Vector3(w * 0.5 - 0.5, float(g.call(w * 0.5 - 0.5, back + 0.25)), back + 0.25), 0.1)
			scan(d, "small_lpg_tank", Vector3(w * 0.5 - 0.85, float(g.call(w * 0.5 - 0.85, 0.2)), 0.2), 1.0)
		"hutch":
			# hens lived here
			var gh: float = g.call(-0.4, back + 0.5)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.15, -0.3, back + 0.1), Vector3(2.0, 1.6, 0.85)))
			if not kit.solids_only:
				var c := Vector3(-w * 0.5 + 1.15, gh, back + 0.52)
				for sx: float in [-0.92, 0.92]:
					for sz: float in [-0.36, 0.36]:
						kit.box("plank_dk", c + Vector3(sx, 0.45, sz), Vector3(0.07, 1.3, 0.07), 0)
				kit.box("plank", c + Vector3(0, 0.52, 0), Vector3(1.9, 0.04, 0.78), 0)
				kit.box("plank", c + Vector3(0, 0.82, -0.37), Vector3(1.9, 0.6, 0.03), 0)
				for sx: float in [-0.93, 0.1, 0.93]:
					kit.box("plank", c + Vector3(sx, 0.82, 0), Vector3(0.03, 0.6, 0.76), 0)
				kit.box("plank", c + Vector3(-0.42, 0.82, 0.38), Vector3(1.02, 0.6, 0.03), 0)
				kit.box("dark", c + Vector3(-0.42, 0.72, 0.397), Vector3(0.28, 0.36, 0.004), 0)
				for i in 9:
					kit.box("metal", c + Vector3(0.14 + i * 0.095, 0.82, 0.38), Vector3(0.006, 0.6, 0.006), 0)
				for i in 6:
					kit.box("metal", c + Vector3(0.52, 0.57 + i * 0.1, 0.38), Vector3(0.8, 0.006, 0.006), 0)
				kit.box("tin", c + Vector3(0, 1.2, 0.02), Vector3(2.15, 0.02, 1.05), 0, Basis(Vector3.RIGHT, 0.14))
				kit.box("plank_dk", c + Vector3(-0.42, 0.27, 0.72), Vector3(0.26, 0.025, 0.85), 0, Basis(Vector3.RIGHT, 0.66))
				for i in 4:
					kit.box("plank", c + Vector3(-0.42, 0.42 - i * 0.12, 0.54 + i * 0.155), Vector3(0.26, 0.02, 0.025), 0, Basis(Vector3.RIGHT, 0.66))
				for i in 22:
					var p := Vector3(rng.randf_range(-w * 0.45, w * 0.45), 0, rng.randf_range(back + 0.9, dp * 0.5))
					kit.box(["canvas", "plank"][i % 2], Vector3(p.x, float(g.call(p.x, p.z)) + 0.008, p.z), Vector3(rng.randf_range(0.08, 0.22), 0.006, 0.008), 0, Basis(Vector3.UP, rng.randf() * TAU))
			scan(d, "wooden_bucket_02", Vector3(w * 0.5 - 0.5, float(g.call(w * 0.5 - 0.5, 0.1)), 0.1), 0.6)
			scan(d, "wicker_basket_01", Vector3(w * 0.5 - 0.45, float(g.call(w * 0.5 - 0.45, back + 0.35)), back + 0.35), 0.2)
		"fire":
			var gf: float = g.call(0, 0.15)
			scan(d, "stone_fire_pit", Vector3(0, gf + 0.12, 0.15), rng.randf() * TAU, Basis(), 0.8)
			if not kit.solids_only:
				for i in 5:
					var a := i * TAU / 5.0 + 0.3
					kit.cyl("burnt", Vector3(cos(a) * 0.24, gf + 0.12, 0.15 + sin(a) * 0.24), 0.035, 0.03, 0.5, 6, 0, Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, -0.95))
				for i in 3:
					var a := PI * 0.25 + i * PI * 0.62
					var p := Vector3(cos(a) * 1.12, 0, 0.1 + sin(a) * 0.95)
					p.y = float(g.call(p.x, p.z))
					kit.cyl("log", p - Basis(Vector3.UP, -a) * Vector3(0, -0.15, 0.4), 0.16, 0.15, 0.8, 9, 0, Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5))
				scan(d, "metal_jug", Vector3(0.62, float(g.call(0.62, 0.55)), 0.62), 0.7)
				kit.item("stew", Vector3(-0.6, float(g.call(-0.6, 0.75)) + 0.01, 0.75), 0.5)
		"junk":
			var gj: float = g.call(-0.7, back + 0.4)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.2, -0.3, back + 0.1), Vector3(2.1, 1.0, 0.75)))
			scan(d, "case_wood", Vector3(-w * 0.5 + 0.65, gj, back + 0.42), 0.08)
			scan(d, "wooden_crate_02", Vector3(-w * 0.5 + 1.55, gj, back + 0.45), -0.15)
			if rng.randf() < 0.6:
				scan(d, "case_wood", Vector3(-w * 0.5 + 1.0, gj + 0.36, back + 0.42), 0.4, Basis(), 0.85)
			for q in 3:
				var p := Vector3(w * 0.5 - 0.5 - q * 0.33, 0, back + 0.3 + (q % 2) * 0.45)
				p.y = float(g.call(p.x, p.z))
				if q == 0:
					scan(d, "Barrel_02", p, rng.randf() * TAU)
				else:
					scan(d, "trashbag", p, rng.randf() * TAU)
			scan(d, "rusted_wheel_rim_01", Vector3(0.45, float(g.call(0.45, back + 0.16)) + 0.2, back + 0.15), 0.2, Basis(Vector3.RIGHT, -0.22))
			if not kit.solids_only:
				for i in 4:
					kit.box(["tin", "tin_red", "plank", "tin_teal"][i], Vector3(-0.1 + i * 0.16, gj + 0.62, back + 0.1 + i * 0.045), Vector3(0.75, 1.3, 0.02), 0, Basis(Vector3.RIGHT, -0.14 - i * 0.02) * Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06)))
		"hides":
			# skins laced in frames to dry, the tub they were scraped in
			if not kit.solids_only:
				for i in 2:
					var cx := -w * 0.5 + 0.85 + i * 1.35
					var gg: float = g.call(cx, back + 0.6)
					var b := Basis(Vector3.UP, 0.12 - i * 0.2) * Basis(Vector3.RIGHT, -0.2)
					var c := Vector3(cx, gg + 0.88, back + 0.55)
					for s: float in [-1.0, 1.0]:
						kit.cyl("log", c + b * Vector3(s * 0.56, -0.95, 0), 0.032, 0.028, 1.9, 6, 0, b)
						kit.cyl("log", c + b * Vector3(-0.68, s * 0.72, 0.03), 0.028, 0.026, 1.36, 6, 0, b * Basis(Vector3.BACK, -PI * 0.5))
					var rim := [Vector2(-0.12, 0.55), Vector2(0.12, 0.55), Vector2(0.2, 0.42), Vector2(0.39, 0.47), Vector2(0.4, 0.33), Vector2(0.27, 0.2), Vector2(0.29, -0.12), Vector2(0.41, -0.34), Vector2(0.36, -0.47), Vector2(0.19, -0.4), Vector2(0.05, -0.55),
						Vector2(-0.05, -0.55), Vector2(-0.19, -0.4), Vector2(-0.36, -0.47), Vector2(-0.41, -0.34), Vector2(-0.29, -0.12), Vector2(-0.27, 0.2), Vector2(-0.4, 0.33), Vector2(-0.39, 0.47), Vector2(-0.2, 0.42)]
					for q in rim.size():
						var r0: Vector2 = rim[q]
						var r1: Vector2 = rim[(q + 1) % rim.size()]
						kit.tri2(["hide", "canvas"][i], c, c + b * Vector3(r0.x, r0.y, 0.015), c + b * Vector3(r1.x, r1.y, 0.015))
					for e in [[0.39, 0.47, 0.56, 0.6], [0.41, -0.34, 0.56, -0.38], [0.36, -0.47, 0.5, -0.7], [0.12, 0.55, 0.16, 0.71], [0.4, 0.33, 0.56, 0.3], [0.05, -0.55, 0.08, -0.72], [0.29, 0.03, 0.56, 0.02]]:
						for s: float in [-1.0, 1.0]:
							DreamFacade._rod(kit, c + b * Vector3(s * float(e[0]), e[1], 0.015), c + b * Vector3(s * float(e[2]), e[3], 0.015), 0.005, "hide", 4)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.2, -0.3, back + 0.25), Vector3(2.5, 1.6, 0.6)))
			scan(d, "wooden_bucket_02", Vector3(w * 0.5 - 0.42, float(g.call(w * 0.5 - 0.42, 0.35)), 0.35), 0.9)
		"wash":
			var gg: float = g.call(-0.4, back + 0.35)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.1, -0.3, back + 0.1), Vector3(1.4, 0.75, 0.45)))
			if not kit.solids_only:
				var c := Vector3(-w * 0.5 + 0.8, gg, back + 0.32)
				for q in 3:
					kit.box("plank", c + Vector3(0, 0.44, -0.13 + q * 0.13), Vector3(1.35, 0.03, 0.115), 0)
				for s: float in [-0.55, 0.55]:
					kit.box("plank_dk", c + Vector3(s, 0.2, 0), Vector3(0.05, 0.5, 0.36), 0)
				kit.lathe(c + Vector3(-0.28, 0.456, 0), Basis(), [[0.17, 0.0, "tin"], [0.23, 0.2, "tin"], [0.24, 0.21, "metal"], [0.215, 0.2, "tin"], [0.2, 0.15, "canvas"], [0.0, 0.16, "canvas"]], 14)
				kit.box("plank", c + Vector3(-0.2, 0.68, 0.0), Vector3(0.26, 0.42, 0.02), 0, Basis(Vector3.RIGHT, 0.35))
				for q in 7:
					kit.box("metal", c + Vector3(-0.2, 0.6 + q * 0.035, -0.012 + q * 0.0125), Vector3(0.2, 0.01, 0.02), 0, Basis(Vector3.RIGHT, 0.35))
				scan(d, "metal_jug", c + Vector3(0.35, 0.457, 0.02), 0.8)
			scan(d, "wicker_basket_01", Vector3(w * 0.5 - 0.4, float(g.call(w * 0.5 - 0.4, 0.05)), 0.05), 0.3, Basis(), 1.25)
			scan(d, "wooden_broom", Vector3(w * 0.5 - 0.25, float(g.call(w * 0.5 - 0.25, back + 0.12)) + 0.12, back + 0.14), 0.1, Basis(Vector3.RIGHT, -0.09))
		"butt":
			var gg: float = g.call(-0.3, back + 0.45)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.1, -0.3, back + 0.08), Vector3(0.76, 1.2, 0.76)))
			scan(d, "wine_barrel_01", Vector3(-w * 0.5 + 0.48, gg, back + 0.46), rng.randf() * TAU)
			scan(d, "watering_can_metal_01", Vector3(w * 0.5 - 0.62, float(g.call(w * 0.5 - 0.62, 0.15)), 0.15), 0.9, Basis(), 1.2)
			scan(d, "wooden_bucket_01", Vector3(w * 0.5 - 0.35, float(g.call(w * 0.5 - 0.35, back + 0.3)), back + 0.3), 0.2)
		"stores":
			var gg: float = g.call(0, back + 0.4)
			kit.solid_box(AABB(Vector3(-w * 0.5 + 0.05, -0.3, back + 0.1), Vector3(1.0, 0.75, 0.5)))
			scan(d, "planter_box_01", Vector3(-w * 0.5 + 0.55, gg, back + 0.34), 0.0)
			scan(d, "metal_jerrycan_green", Vector3(w * 0.5 - 0.6, float(g.call(w * 0.5 - 0.6, back + 0.25)), back + 0.25), 0.1)
			scan(d, "wooden_ladder" if rng.randf() < 0.4 else "metal_trash_can", Vector3(w * 0.5 - 0.3, float(g.call(w * 0.5 - 0.3, back + 0.35)), back + 0.35), PI * 0.5)

static func after(n: Node3D, d: Dictionary) -> void:
	if d.has("truck"):
		var tr := CellFit.truck(d.truck[1])
		tr.position = d.truck[0]
		tr.rotation.y = PI * 0.5
		n.add_child(tr)
	for e in d.get("scans", []):
		var mi := MeshInstance3D.new()
		mi.mesh = Scans.bake(e[0])
		mi.transform = e[1]
		mi.visibility_range_end = 70.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		n.add_child(mi)

# ---------------------------------------------------------------- weeds and scrub
static var _scrub_mat: ShaderMaterial
static var _scrub_mesh: ArrayMesh
static func scrub_material() -> ShaderMaterial:
	if _scrub_mat == null:
		_scrub_mat = ShaderMaterial.new()
		_scrub_mat.shader = load("res://scripts/scrub.gdshader")
		_scrub_mat.set_shader_parameter("tex", load("res://tex/scrub.png"))
	return _scrub_mat

# four cards standing round a middle, each leaning out a little and set off from it: from no side is it a cross
static func scrub_mesh() -> ArrayMesh:
	if _scrub_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 4:
			var a: float = i * PI * 0.25 + [0.0, 0.12, -0.1, 0.06][i]
			var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, [0.16, -0.12, 0.1, -0.17][i])
			var o := Basis(Vector3.UP, a) * Vector3(0, 0, [0.07, -0.06, -0.08, 0.05][i])
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2(c[0] if i % 2 == 0 else 1 - c[0], 1.0 - c[1]))
				st.add_vertex(b * Vector3(c[0] - 0.5, c[1], 0) + o)
		st.generate_normals()
		_scrub_mesh = st.commit()
		_scrub_mesh.surface_set_material(0, scrub_material())
	return _scrub_mesh

# [picture, least and most height]; the bushes, then the weeds
const BUSH := [[0, 1.1, 2.1], [1, 0.9, 1.8], [2, 0.7, 1.4], [3, 0.5, 1.0], [4, 0.6, 1.1], [5, 0.6, 1.2], [6, 0.5, 1.0], [7, 0.6, 1.2]]
const WEED := [[8, 0.35, 0.75], [9, 0.35, 0.8], [10, 0.3, 0.55], [11, 0.3, 0.65], [12, 0.2, 0.36], [13, 0.16, 0.3], [3, 0.3, 0.5], [7, 0.3, 0.6]]

# everything that grows in a square of the map besides grass: [the MultiMesh's buffer, how many]. (Called on a worker thread:
# it reads what `prepare` left and changes nothing)
static func scrub_data(i: int, j: int, size: float, mask: Image) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 6151 + j * 92821 + 110
	var buf := PackedFloat32Array()
	var n := 0
	var x0 := Game.x0 + i * size
	var z0 := Game.z0 + j * size
	for s in 2400:
		var x := x0 + rng.randf() * size
		var z := z0 + rng.randf() * size
		var r := rng.randf()
		var q := rng.randf()
		var bush := s < 300
		# drifts: a lot of it here, none there
		var drift := sin(x * 0.047 + 1.3) * cos(z * 0.053) + 0.6 * sin(x * 0.019 - z * 0.023)
		if r > (0.16 + 0.42 * drift if bush else 0.4 + 0.42 * drift):
			continue
		if chunks_road(mask, x, z) > 0.1 or walked(x, z) or solid(x, z, 0.75 if bush else 0.2) or Frontier.in_building(x, z, 0.9 if bush else 0.15) or Frontier.floored(x, z) or HavenDoor.paved(x, z) or Frontier.tidy(x, z):
			continue
		if kept(x, z, 2.6 if bush else 0.9) or Woods.leafy(x, z) and rng.randf() < 0.7:
			continue
		var h := Game.height(x, z)
		if absf(Game.height(x + 1.0, z) - h) > 0.75 or absf(Game.height(x, z + 1.0) - h) > 0.75 or _wet(x, z, h):
			continue
		# each stretch of country has two or three sorts of its own
		var land := int(floorf((sin(x * 0.011 + 0.7) + cos(z * 0.013 - 0.4) + 2.0) * 2.0))
		var e: Array
		if bush:
			e = BUSH[(land * 3 + (0 if q < 0.55 else (1 if q < 0.8 else 4))) % BUSH.size()]
		else:
			e = WEED[(land + int(q * 3.4)) % WEED.size()]
		_plant(buf, rng, x, h, z, e, 1.0)
		n += 1
	# along the foot of a wall, where nobody treads and the rain runs off the roof
	for c in _walls_in(x0, z0, size):
		var a: Vector2 = c[0]
		var b: Vector2 = c[1]
		var out: Vector2 = c[2]
		var L := a.distance_to(b)
		var t := rng.randf() * 0.4
		while t < L:
			var p := a.lerp(b, t / L)
			t += rng.randf_range(0.18, 0.55)
			var clump := sin(p.x * 1.1 + p.y * 0.9) + 0.6 * sin(p.x * 0.43 - p.y * 0.51)
			if rng.randf() > 0.72 + clump * 0.4:
				continue
			p += out * rng.randf_range(0.1, 0.42)
			if p.x < x0 or p.x >= x0 + size or p.y < z0 or p.y >= z0 + size:
				continue
			if chunks_road(mask, p.x, p.y) > 0.3 or walked(p.x, p.y) or kept(p.x, p.y, 1.25) or solid(p.x, p.y, 0.02) or Frontier.in_building(p.x, p.y, 0.02) or HavenDoor.paved(p.x, p.y):
				continue
			_plant(buf, rng, p.x, Game.height(p.x, p.y), p.y, WEED[[0, 1, 3, 3, 6, 7, 2, 4, 1][rng.randi() % 9]], rng.randf_range(0.95, 1.6))
			n += 1
	return [buf, n]

static func chunks_road(mask: Image, x: float, z: float) -> float:
	return mask.get_pixel(clampi(int(x - Game.x0), 0, mask.get_width() - 1), clampi(int(z - Game.z0), 0, mask.get_height() - 1)).r

static func _wet(x: float, z: float, h: float) -> bool:
	for p: Vector3 in _pools:
		if Vector2(x - p.x, z - p.y).length() < p.z + 0.5:
			return true
	return h < _shore and Vector2(x - _lake.x, z - _lake.y).length() < 260.0
static var _pools: Array = []        # x, z, how wide (its own copy: this is asked on worker threads)
static var _lake := Vector2(1e6, 1e6)
static var _shore := -1e9
static func _waters() -> void:
	var P: Array = []
	for p in Game.region.get("pools", []):
		if p is Dictionary and p.has("x"):
			P.append(Vector3(float(p.x), float(p.z), float(p.get("r", 4.0))))
	_pools = P
	var L = Game.region.get("lake")
	if L is Dictionary and L.has("y"):
		_lake = Vector2(float(L.get("x", 1e6)), float(L.get("z", 1e6)))
		_shore = float(L.y) + 0.15

static func _plant(buf: PackedFloat32Array, rng: RandomNumberGenerator, x: float, h: float, z: float, e: Array, k: float) -> void:
	var s := rng.randf_range(float(e[1]), float(e[2])) * k
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.9, 1.25), s, s * rng.randf_range(0.9, 1.25)))
	var c := rng.randf_range(0.8, 1.15)
	buf.append_array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, h - 0.03 - s * 0.02, b.x.z, b.y.z, b.z.z, z,
		c * rng.randf_range(0.95, 1.08), c, c * rng.randf_range(0.85, 1.0), 1.0, float(e[0]), clampf(s * 62.0, 24.0, 95.0), rng.randf(), 0.0])

# the walls with a foot in a square, each a run and which way is out
static var _walls := {}
static func _walls_in(x0: float, z0: float, size: float) -> Array:
	return _walls.get(Vector2i(roundi((x0 - Game.x0) / size), roundi((z0 - Game.z0) / size)), [])

static func _wall(a: Vector2, b: Vector2, out: Vector2) -> void:
	var tc := ((a + b) * 0.5 / 12.0).floor()
	for i in range(-1, 2):
		for j in range(-1, 2):
			_town[Vector2i(int(tc.x) + i, int(tc.y) + j)] = true
	var lo := a.min(b) - Vector2.ONE
	var hi := a.max(b) + Vector2.ONE
	for i in range(floori((lo.x - Game.x0) / 64.0), floori((hi.x - Game.x0) / 64.0) + 1):
		for j in range(floori((lo.y - Game.z0) / 64.0), floori((hi.y - Game.z0) / 64.0) + 1):
			_walls.get_or_add(Vector2i(i, j), []).append([a, b, out])

# after everything's in the region's solid list, and before the land's laid
static func prepare() -> void:
	if Game.area != "world":
		return
	var t0 := Time.get_ticks_msec()
	_index()
	_keepers()
	_waters()
	_walls.clear()
	_town.clear()
	Frontier.floored(0, 0)
	for d in Frontier.layout():
		if d.has("y") or not (d.has("w") and String(d.k) in ["shack", "hall", "cabin", "garage", "blockhouse", "highrise", "ruin", "hospital", "pumphouse", "townhouse", "longhouse", "outhouse"]):
			continue
		var h := [float(d.x), float(d.z), int(d.r), float(d.w) * 0.5, float(d.get("d", 5)) * 0.5]
		var c := [_loc(h, -h[3], h[4]), _loc(h, h[3], h[4]), _loc(h, h[3], -h[4]), _loc(h, -h[3], -h[4])]
		for s in 4:
			var a: Vector2 = c[s]
			var b: Vector2 = c[(s + 1) % 4]
			var out := ((a + b) * 0.5 - Vector2(h[0], h[1])).normalized()
			_wall(a, b, out)
	for W in ValleyDress.walls():
		for w in W.get("walls", []):
			var nn := Vector2(float(w.n[0]), float(w.n[1]))
			var y0 := float(w.y[0])
			var a := Vector2(float(w.s[0]), float(w.p)) if absf(nn.y) > 0.5 else Vector2(float(w.p), float(w.s[0]))
			var b := Vector2(float(w.s[1]), float(w.p)) if absf(nn.y) > 0.5 else Vector2(float(w.p), float(w.s[1]))
			if absf(Game.height((a.x + b.x) * 0.5, (a.y + b.y) * 0.5) - y0) < 0.9:
				_wall(a, b, nn)
	if OS.has_environment("YARDS"):
		var img: Image = (load("res://data/mask.png") as Texture2D).get_image()
		for c in [[590.0, 130.0], [-60.0, -740.0], [-95.0, 95.0], [300.0, -100.0], [820.0, -40.0]]:
			var i := floori((c[0] - Game.x0) / 64.0)
			var j := floori((c[1] - Game.z0) / 64.0)
			var t1 := Time.get_ticks_usec()
			var sd := scrub_data(i, j, 64.0, img)
			print("SCRUB %s: %d in %d us, walls %d" % [str(c), sd[1], Time.get_ticks_usec() - t1, _walls_in(Game.x0 + i * 64.0, Game.z0 + j * 64.0, 64.0).size()])
	if OS.has_environment("YARDS"):
		var tally := {}
		for k in _walls:
			for c in _walls[k]:
				for q in 9:
					var p: Vector2 = (c[0] as Vector2).lerp(c[1], (q + 0.5) / 9.0) + (c[2] as Vector2) * 0.26
					var why := "clear"
					if walked(p.x, p.y): why = "walked"
					elif kept(p.x, p.y, 1.25): why = "kept"
					elif solid(p.x, p.y, 0.02): why = "solid"
					elif Frontier.in_building(p.x, p.y, 0.02): why = "in"
					elif HavenDoor.paved(p.x, p.y): why = "paved"
					tally[why] = int(tally.get(why, 0)) + 1
		print("WALLFOOT ", tally)
	print("YARDS ready %d ms, %d squares with walls" % [Time.get_ticks_msec() - t0, _walls.size()])
