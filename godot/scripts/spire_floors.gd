# (build 55: the Spire's other floors) The tower's shut storeys, opened. The lift goes to all of them now:
#   two:    THE WASH — the tower's laundry: a copper boiler, a row of tubs, sheets on lines, the mangle
#   three:  THE FLOP — beds by the night: bunks in rows, curtains, lockers, the night clerk in his cage
#   eight:  THE GROW — the Duchess's farm: racks of trays under violet tubes, mushrooms in the dark, barrels
#   twelve: THE CISTERN — the water the whole tower drinks: two great tanks, the pump, pipes, gauges, a chalkboard
# (There's one storey between the seventh and the tenth, and it's the eighth; the tower has no thirteenth.)
# In the tower's frame (x across, z deep, the lift's shaft in the +x +z corner, its doors facing -x at x 9.4, z 6.4:
# the lane in front of them, x 6 to 9.4 and z 4 to 9, is kept clear). Built by Frontier (kind "spirefloor", "f" the
# floor); this node letters the signs and lights the grow.
class_name SpireFloors
extends Node3D

# floor: [bottom, top] above the Spire's ground, its name, the lift's stop (its point id, lift_at number)
const FLOORS := {2: [4.0, 8.8, "THE WASH", "spire_lift_2", 5], 3: [8.8, 13.6, "THE FLOP", "spire_lift_3", 6],
	8: [27.2, 30.6, "THE GROW", "spire_lift_8", 7], 12: [37.4, 40.8, "THE CISTERN", "spire_lift_12", 8]}

var f := 2

# (build 104) what's to be picked up on them, and on the seventh: floor, place, height over the floor, how many
const FINDS := [[2, 8.5, -5.4, 0.86, "med_herbs", 2], [2, -8.7, 3.6, 0.86, "duct_tape", 1], [2, 5.6, 8.35, 1.12, "bobby_pin", 3], [2, 6.0, -8.7, 0.03, "stitch_gel", 1],
	[3, 7.4, -5.75, 0.8, "rotgut", 1], [3, 7.8, -4.75, 0.8, "spur_chip", 1], [3, 3.45, 4.0, 1.16, "painkiller", 1], [3, -3.3, 8.7, 0.04, "lucky_sour", 1], [3, 10.4, -2.7, 0.04, "ammo_9", 14],
	[7, 4.9, 2.6, 1.16, "coffee_tin", 1], [7, -6.6, 0.8, 0.78, "circuit", 1], [7, -1.5, 4.2, 0.78, "cell", 8], [7, 6.4, -6.3, 0.03, "radaway", 1], [7, 10.3, -8.6, 1.05, "logic_core", 1],
	[8, -2.6, 8.5, 0.8, "gr_tomato", 3], [8, -3.2, 8.9, 0.8, "gr_squash", 2], [8, 8.2, -5.3, 0.03, "purified_water", 2], [8, 3.9, -6.4, 0.03, "glow_fungus", 2],
	[12, -0.5, 9.0, 0.8, "gears", 2], [12, -3.9, 8.7, 0.55, "stew", 1], [12, 4.0, -7.6, 0.03, "purified_water", 3], [12, -5.9, 5.6, 0.03, "copper_wire", 1]]
static func finds(sg: float) -> Array:
	var out := []
	for q in FINDS:
		if Game.DB.items.has(q[4]):
			var at := Frontier.spire_at(float(q[1]), float(q[2]))
			var y0: float = Frontier.SPIRE_SEV_Y0 if q[0] == 7 else float(FLOORS[q[0]][0])
			out.append({"id": "spf_%d_%s" % [q[0], q[4]], "item": q[4], "qty": q[5], "x": at.x, "z": at.y, "y": sg + y0 + 0.16 + float(q[3])})
	return out

static func open_runs() -> Array:
	var out := []
	for k in FLOORS:
		out.append_array([FLOORS[k][0], FLOORS[k][1]])
	return out

# (build 75) where each of these floors starts (the tower dresses its other stops itself)
static func bottoms() -> Array:
	var out := []
	for k in FLOORS:
		out.append(float(FLOORS[k][0]))
	return out

# the inside height of a floor (its slab to the ceiling's underside)
static func inner(fl: int) -> float:
	return float(FLOORS[fl][1]) - float(FLOORS[fl][0]) - 0.36

static func shape(kit, d: Dictionary) -> void:
	var fl := int(d.get("f", 2))
	var H := inner(fl)
	_dress(kit, fl, H)
	match fl:
		2: _wash(kit, H)
		3: _flop(kit, H)
		8: _grow(kit, H)
		12: _cistern(kit, H)

# ---------------------------------------------------------------- (build 74) every floor: what it's walked on, the
# walls to the dado, the Highrisers' crown and the floor's number by the lift, and the board its rules hang on
# (Ian: "make the spire floor look way better and more lore appropriate"). The room: x -11.8 to 11.8, z -9.8 to 9.8,
# the lift's shaft in the +x +z corner (x 9.4 on, z 4.6 to 8.2).
const ROOM_X := 11.8
const ROOM_Z := 9.8

static func _floor_cover(kit, m: String, y: float, th: float) -> void:
	kit.box(m, Vector3((-ROOM_X + 9.3) * 0.5, y, 0), Vector3(ROOM_X + 9.3, th, ROOM_Z * 2.0), 0)
	kit.box(m, Vector3((9.3 + ROOM_X) * 0.5, y, (-ROOM_Z + 4.5) * 0.5), Vector3(ROOM_X - 9.3, th, ROOM_Z + 4.5), 0)
	kit.box(m, Vector3((9.3 + ROOM_X) * 0.5, y, (8.3 + ROOM_Z) * 0.5), Vector3(ROOM_X - 9.3, th, ROOM_Z - 8.3), 0)

# a band round the walls from the floor to `h`, its cap on top (the shaft's corner left out)
static func _dado(kit, m: String, cap: String, h: float) -> void:
	for zs in [-1.0, 1.0]:
		kit.box(m, Vector3(-1.0, h * 0.5, zs * (ROOM_Z - 0.02)), Vector3(ROOM_X * 2.0 - 2.4, h, 0.04), 0)
		kit.box(cap, Vector3(-1.0, h + 0.02, zs * (ROOM_Z - 0.04)), Vector3(ROOM_X * 2.0 - 2.4, 0.05, 0.08), 0)
	for xs in [-1.0, 1.0]:
		var z1 := ROOM_Z if xs < 0 else 4.5
		kit.box(m, Vector3(xs * (ROOM_X - 0.02), h * 0.5, (-ROOM_Z + z1) * 0.5), Vector3(0.04, h, ROOM_Z + z1), 0)
		kit.box(cap, Vector3(xs * (ROOM_X - 0.04), h + 0.02, (-ROOM_Z + z1) * 0.5), Vector3(0.08, 0.05, ROOM_Z + z1), 0)

# the Highrisers' crown, stencilled: a band and five tines, each topped with a diamond, `s` across, on the wall
# facing `n` (yaw: what turns +z to the wall's normal)
static func _crown(kit, m: String, c: Vector3, s: float, yaw: float) -> void:
	_crown_b(kit, m, c, s, Basis(Vector3.UP, yaw))

# the same crown turned any way (laid flat in a floor, say)
static func _crown_b(kit, m: String, c: Vector3, s: float, b: Basis) -> void:
	var bx := func(off: Vector3, sz: Vector3, tilt: float) -> void:
		kit.box(m, c + b * off, sz, 0, b * Basis(Vector3.BACK, tilt))
	bx.call(Vector3(0, 0, 0), Vector3(s, s * 0.16, 0.01), 0.0)
	for k in 5:
		var x := (k - 2) * s * 0.22
		var th := s * (0.34 if k == 2 else (0.27 if k % 2 == 1 else 0.2))
		bx.call(Vector3(x, s * 0.08 + th * 0.5, 0), Vector3(s * 0.07, th, 0.01), 0.0)
		bx.call(Vector3(x, s * 0.08 + th + s * 0.04, 0), Vector3(s * 0.08, s * 0.08, 0.01), PI * 0.25)

# (build 104: "ensure ... things look good in there") overhead there was only the bare black underside of the floor
# above: plaster now, come away in patches, the beams showing through it and the pipes hung under them
static func ceiling(kit, H: float, sd: int, m := "plaster") -> void:
	_floor_cover(kit, m, H - 0.012, 0.024)
	for k in 4:
		var bz := -7.6 + k * 4.2
		if k < 3:
			kit.box("concrete_dk", Vector3(0, H - 0.13, bz), Vector3(ROOM_X * 2.0, 0.26, 0.3), 0)
		else:
			kit.box("concrete_dk", Vector3((-ROOM_X + 9.3) * 0.5, H - 0.13, bz), Vector3(ROOM_X + 9.3, 0.26, 0.3), 0)
	for q in [[-0.6 + sd % 3, "metal_dk", 0.07], [-0.95 + sd % 3, "rust", 0.045], [6.4 - sd % 2, "metal", 0.055]]:
		var px := float(q[0])
		kit.pole(q[1], Vector3(px, H - 0.34, -ROOM_Z), Vector3(px, H - 0.34, ROOM_Z), q[2])
		for k in 4:
			kit.box("metal_dk", Vector3(px, H - 0.24, -8.4 + k * 5.4), Vector3(0.04, 0.24, 0.05), 0)
	for k in 7:
		var c := Vector3(-9.6 + fmod(k * 5.3 + sd * 1.7, 18.0), H - 0.027, -8.2 + fmod(k * 3.9 + sd, 15.6))
		kit.box("concrete" if k % 2 else "concrete_dk", c, Vector3(0.7 + fmod(k * 0.47, 1.2), 0.008, 0.5 + fmod(k * 0.31, 0.9)), 0, Basis(Vector3.UP, k * 0.8))

# standing water: rounds run together, not a square of glass
static func _puddle(kit, c: Vector3, w: float, d: float, sd: float) -> void:
	for k in 4:
		var a := sd * 1.7 + k * 2.1
		var r := 0.3 + 0.12 * sin(sd * 3.0 + k)
		kit.cyl("glass", c + Vector3(cos(a) * w * 0.27 * mini(k, 1), 0.0006 * k, sin(a) * d * 0.27 * mini(k, 1)), 1.0, 1.0, 0.003, 18, 0, Basis(Vector3.UP, a).scaled(Vector3(w * r * (1.35 if k == 0 else 0.85), 1.0, d * r * (1.35 if k == 0 else 0.85))))

static func _table(kit, c: Vector3, w: float, d: float, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.box("plank_dk", c + Vector3(0, 0.76, 0), Vector3(w, 0.05, d), 0, b)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			kit.box("plank_dk", c + b * Vector3(sx * (w - 0.14), 0.37, sz * (d - 0.14)), Vector3(0.07, 0.74, 0.07), 0, b)
	kit.shape(c + Vector3(0, 0.4, 0), Vector3(w, 0.8, d), b)

static func _stool(kit, c: Vector3, m := "plank") -> void:
	kit.cyl(m, c + Vector3(0, 0.42, 0), 0.19, 0.19, 0.045, 12, 0)
	for k in 3:
		var a := k * TAU / 3.0 + c.x
		kit.pole("metal_dk", c + Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), c + Vector3(cos(a) * 0.1, 0.42, sin(a) * 0.1), 0.014)

# open shelves against a wall: `along` the way they run, what's on each shelf by `fill`
static func _shelves(kit, c: Vector3, n: int, yaw: float, fill: Callable) -> void:
	var b := Basis(Vector3.UP, yaw)
	for s in n + 1:
		for e in [-0.2, 0.2]:
			kit.pole("metal_dk", c + b * Vector3((s - n * 0.5) * 1.3, 0, e), c + b * Vector3((s - n * 0.5) * 1.3, 2.0, e), 0.018)
	for t in 4:
		kit.box("plank", c + Vector3(0, 0.22 + t * 0.56, 0), Vector3(n * 1.3 + 0.06, 0.035, 0.46), 0, b)
		for s in n * 3:
			fill.call(c + b * Vector3((s + 0.5 - n * 1.5) * 1.3 / 3.0, 0.24 + t * 0.56, 0), s, t, b)
	kit.shape(c + Vector3(0, 1.0, 0), Vector3(n * 1.3, 2.0, 0.5), b)

# what fills the half of each floor nobody had put anything in
static func _more(kit, fl: int, H: float) -> void:
	match fl:
		2:
			# clean linen on shelves down the east wall, a cart to carry it, irons on their board by a brazier, steam
			# pipes from the copper to the tubs
			var cl := ["cloth_white", "canvas", "cloth_white", "army", "cloth_red", "cloth_white", "canvas_green"]
			_shelves(kit, Vector3(11.4, 0, -4.6), 5, PI * 0.5, func(p: Vector3, s: int, t: int, b: Basis) -> void:
				if (s * 3 + t * 5) % 7 == 0:
					return
				var h := 0.12 + fmod(s * 0.17 + t * 0.11, 0.24)
				kit.box(cl[(s + t * 2) % 7], p + Vector3(0, h * 0.5, 0), Vector3(0.33, h, 0.34), 0, b))
			kit.box("canvas", Vector3(7.4, 0.62, -1.2), Vector3(1.3, 0.75, 0.8), 0, Basis(Vector3.UP, 0.3))
			kit.box("cloth_white", Vector3(7.4, 1.02, -1.2), Vector3(1.1, 0.16, 0.62), 0, Basis(Vector3.UP, 0.42))
			for e in [Vector2(-0.55, -0.32), Vector2(0.55, -0.32), Vector2(-0.55, 0.32), Vector2(0.55, 0.32)]:
				kit.cyl("rubber", Vector3(7.4, 0, -1.2) + Basis(Vector3.UP, 0.3) * Vector3(e.x, 0.09, e.y), 0.09, 0.09, 0.05, 10, 0, Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, PI * 0.5))
			kit.shape(Vector3(7.4, 0.5, -1.2), Vector3(1.4, 1.0, 0.9), Basis(Vector3.UP, 0.3))
			_table(kit, Vector3(7.6, 0, -5.4), 2.2, 0.7)
			kit.box("canvas", Vector3(7.6, 0.81, -5.4), Vector3(2.1, 0.05, 0.62), 0)
			for k in 3:
				kit.box("metal_dk", Vector3(7.0 + k * 0.55, 0.875, -5.4 + k * 0.06), Vector3(0.26, 0.07, 0.13), 0, Basis(Vector3.UP, k * 0.7))
				kit.pole("plank_dk", Vector3(6.92 + k * 0.55, 0.98, -5.4 + k * 0.06), Vector3(7.1 + k * 0.55, 0.98, -5.4 + k * 0.06), 0.016)
			kit.cyl("burnt", Vector3(9.3, 0, -7.6), 0.3, 0.36, 0.6, 12, 1)
			kit.cyl("warm", Vector3(9.3, 0.58, -7.6), 0.28, 0.28, 0.03, 12, 0)
			kit.pole("brass", Vector3(-8.6, 2.2, -9.3), Vector3(3.2, 2.2, -9.3), 0.04)
			for i in 6:
				kit.pole("brass", Vector3(-6.4 + i * 1.7, 2.2, -9.3), Vector3(-6.4 + i * 1.7, 1.42, -8.85), 0.018)
			_stool(kit, Vector3(0.6, 0, 4.5))
			_stool(kit, Vector3(-7.2, 0, 4.7))
			kit.cyl("tin", Vector3(5.4, 0, -8.7), 0.17, 0.13, 0.3, 10, 0)
			kit.pole("plank", Vector3(5.1, 0, -9.2), Vector3(5.0, 1.5, -9.6), 0.015)
		3:
			# where they sit up: a long table with its benches, cards left on it, a rug and two old settees by the stove
			_table(kit, Vector3(7.6, 0, -5.0), 3.2, 1.0, PI * 0.5)
			for e in [-1.0, 1.0]:
				kit.box("plank", Vector3(7.6 + e * 0.9, 0.44, -5.0), Vector3(0.34, 0.05, 3.0), 0)
				for z in [-6.2, -3.8]:
					kit.box("plank_dk", Vector3(7.6 + e * 0.9, 0.21, z), Vector3(0.3, 0.42, 0.06), 0)
			for k in 9:
				kit.box("paint_white" if k % 3 else "cloth_red", Vector3(7.45 + fmod(k * 0.17, 0.36), 0.789, -5.5 + fmod(k * 0.23, 0.9)), Vector3(0.06, 0.003, 0.09), 0, Basis(Vector3.UP, k * 1.1))
			for k in 4:
				kit.cyl("tin", Vector3(7.35 + (k % 2) * 0.5, 0.785, -6.1 + k * 0.62), 0.04, 0.04, 0.1, 9, 0)
			kit.cyl("brass", Vector3(7.6, 0.785, -4.1), 0.07, 0.09, 0.05, 12, 0)
			kit.cyl("glass", Vector3(7.6, 0.83, -4.1), 0.045, 0.06, 0.16, 12, 0)
			kit.lamps.append([Vector3(7.6, 1.5, -4.1), Color(1.0, 0.75, 0.45), 5.5])
			kit.box("maroon", Vector3(-6.0, 0.036, 6.3), Vector3(3.4, 0.012, 2.4), 0)
			kit.box("ochre", Vector3(-6.0, 0.043, 6.3), Vector3(3.0, 0.004, 2.0), 0)
			kit.box("maroon", Vector3(-6.0, 0.046, 6.3), Vector3(2.8, 0.004, 1.8), 0)
			for q in [[-8.0, 6.4, PI * 0.5, "cloth_red"], [-4.0, 6.4, -PI * 0.5, "army"]]:
				var b := Basis(Vector3.UP, q[2])
				var c := Vector3(q[0], 0, q[1])
				kit.box(q[3], c + Vector3(0, 0.26, 0), Vector3(1.8, 0.36, 0.72), 0, b)
				kit.box(q[3], c + b * Vector3(0, 0.62, -0.34), Vector3(1.8, 0.62, 0.18), 0, b)
				for e in [-1.0, 1.0]:
					kit.box(q[3], c + b * Vector3(e * 0.84, 0.42, 0.02), Vector3(0.18, 0.5, 0.74), 0, b)
					kit.box("canvas", c + b * Vector3(e * 0.38, 0.47, 0.04), Vector3(0.7, 0.1, 0.6), 0, b)
				kit.shape(c + Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.8), b)
			for k in 5:
				# somebody's trunks and cases, corded, along the east wall
				var h := 0.42 + fmod(k * 0.13, 0.2)
				kit.box(["hide", "plank_dk", "army_dk", "hide", "tin_teal"][k], Vector3(11.3, h * 0.5, -8.6 + k * 1.15), Vector3(0.6, h, 0.95), 1)
				kit.box("brass", Vector3(10.99, h * 0.62, -8.6 + k * 1.15), Vector3(0.02, 0.08, 0.1), 0)
				for e in [-0.28, 0.28]:
					kit.box("metal_dk", Vector3(11.3, h * 0.5, -8.6 + k * 1.15 + e), Vector3(0.615, h + 0.012, 0.045), 0)
		8:
			# the potting bench and its trays, the picked crop in crates, sacks, and two deep beds under the east windows
			_table(kit, Vector3(-4.2, 0, 8.6), 4.2, 0.95)
			for k in 10:
				var p := Vector3(-6.0 + k * 0.4, 0.785, 8.75 - (k % 2) * 0.3)
				kit.cyl("brick", p, 0.075, 0.1, 0.16, 10, 0)
				kit.cyl("soil", p + Vector3(0, 0.15, 0), 0.09, 0.09, 0.01, 10, 0)
				if k % 3 != 1:
					kit.plant("leaf", p + Vector3(0, 0.15, 0), 0.08, 0.13 + fmod(k * 0.07, 0.1), k * 3)
			for q in [[9.8, -7.2], [9.8, -3.4]]:
				kit.box("plank_dk", Vector3(q[0], 0.3, q[1]), Vector3(2.0, 0.6, 3.0), 1)
				kit.box("soil", Vector3(q[0], 0.61, q[1]), Vector3(1.86, 0.04, 2.86), 0)
				for k in 15:
					kit.plant("leaf" if k % 4 else "canvas_green", Vector3(float(q[0]) - 0.7 + (k % 3) * 0.7, 0.62, float(q[1]) - 1.2 + (k / 3) * 0.6), 0.2, 0.3 + fmod(k * 0.13, 0.26), k * 5 + 2)
			for q in [[5.4, -2.6, 0.2, "cream"], [6.4, -2.2, -0.15, "leaf"], [5.8, -1.3, 0.5, "canvas_red"]]:
				var b := Basis(Vector3.UP, q[2])
				var c := Vector3(q[0], 0, q[1])
				kit.box("plank", c + Vector3(0, 0.03, 0), Vector3(0.8, 0.05, 0.55), 0, b)
				for e in [-1.0, 1.0]:
					for t in 2:
						kit.box("plank", c + b * Vector3(0, 0.12 + t * 0.15, e * 0.27), Vector3(0.82, 0.11, 0.025), 0, b)
						kit.box("plank", c + b * Vector3(e * 0.4, 0.12 + t * 0.15, 0), Vector3(0.025, 0.11, 0.55), 0, b)
				for k in 14:
					kit.cyl(q[3], c + b * Vector3(-0.3 + (k % 5) * 0.15, 0.2 + (k % 3) * 0.03, -0.17 + (k / 5) * 0.17), 0.055, 0.03, 0.09, 8, 0, b * Basis(Vector3.RIGHT, k * 0.5))
				kit.shape(c + Vector3(0, 0.2, 0), Vector3(0.82, 0.4, 0.56), b)
			for k in 6:
				kit.box("canvas" if k % 2 else "straw", Vector3(1.6 + (k % 3) * 0.72, 0.13 + (k / 3) * 0.23, 8.9), Vector3(0.68, 0.24, 0.95), 0, Basis(Vector3.UP, sin(k * 2.0) * 0.14))
			kit.shape(Vector3(2.3, 0.25, 8.9), Vector3(2.2, 0.5, 1.0))
			for k in 4:
				# spade, fork, hoe and rake on the wall
				var x := -9.6 + k * 0.45
				kit.pole("plank", Vector3(x, 0.5, 9.6), Vector3(x, 1.9, 9.6), 0.018)
				kit.box("metal", Vector3(x, 0.42 if k < 2 else 1.92, 9.58), Vector3(0.2 if k != 1 else 0.24, 0.28 if k < 2 else 0.07, 0.03), 0)
		12:
			# the valve wall: a header with its risers, a red wheel and a gauge on each; an open settling vat; the pump-man's
			# bench, his cot and his lamp
			for y in [0.7, 2.3]:
				kit.pole("metal_dk", Vector3(4.6, y, -9.2), Vector3(11.4, y, -9.2), 0.13)
			for k in 5:
				var x := 5.3 + k * 1.35
				kit.pole("metal", Vector3(x, 0.7, -9.2), Vector3(x, 2.3, -9.2), 0.075)
				kit.cyl("metal_dk", Vector3(x, 1.3, -9.2), 0.13, 0.13, 0.3, 12, 0)
				for s in 8:
					var a := s * TAU / 8.0
					var a2 := (s + 1) * TAU / 8.0
					kit.pole("red", Vector3(x + cos(a) * 0.21, 1.45 + sin(a) * 0.21, -8.86), Vector3(x + cos(a2) * 0.21, 1.45 + sin(a2) * 0.21, -8.86), 0.018)
					if s % 2 == 0:
						kit.pole("red", Vector3(x, 1.45, -8.86), Vector3(x + cos(a) * 0.21, 1.45 + sin(a) * 0.21, -8.86), 0.012)
				kit.pole("metal_dk", Vector3(x, 1.45, -9.1), Vector3(x, 1.45, -8.84), 0.025)
				kit.cyl("paint_white", Vector3(x, 1.98, -9.1), 0.1, 0.1, 0.05, 14, 0, Basis(Vector3.RIGHT, PI * 0.5))
				kit.box("red", Vector3(x, 2.0, -9.04), Vector3(0.012, 0.08, 0.006), 0, Basis(Vector3.BACK, -0.9 + k * 0.45))
				for e in [0.72, 2.28]:
					kit.cyl("rust", Vector3(x, e - 0.05, -9.2), 0.17, 0.17, 0.1, 12, 0)
			kit.solid_box(AABB(Vector3(4.5, 0, -9.6), Vector3(7.0, 2.4, 0.7)))
			var v := Vector3(7.4, 0, -3.6)
			kit.cyl("steel_blue", v, 1.7, 1.7, 1.05, 26, 1)
			kit.cyl("rust", v + Vector3(0, 0.98, 0), 1.76, 1.76, 0.09, 26, 0)
			kit.cyl("rust", v + Vector3(0, 0.12, 0), 1.74, 1.74, 0.07, 26, 0)
			kit.cyl("dark", v + Vector3(0, 1.055, 0), 1.6, 1.6, 0.02, 26, 0)
			kit.cyl("glass", v + Vector3(0, 1.08, 0), 1.6, 1.6, 0.01, 26, 0)
			kit.pole("metal_dk", v + Vector3(0, 1.0, -1.4), Vector3(7.4, 2.3, -9.2), 0.06)
			for k in 3:
				kit.box("plank", Vector3(5.45, 0.18 + k * 0.3, -3.6), Vector3(0.36, 0.05, 0.8), 0)
				kit.box("plank_dk", Vector3(5.45, 0.09 + k * 0.3, -3.6), Vector3(0.3, 0.14, 0.06), 0)
			_table(kit, Vector3(-1.4, 0, 9.0), 2.6, 0.8)
			for k in 7:
				kit.box(["metal", "rust", "red", "metal_dk"][k % 4], Vector3(-2.4 + k * 0.32, 0.81, 9.0 + sin(k * 2.0) * 0.18), Vector3(0.24 - (k % 3) * 0.05, 0.04, 0.05), 0, Basis(Vector3.UP, k * 0.9))
			kit.box("plank", Vector3(-1.4, 1.65, 9.6), Vector3(2.4, 0.9, 0.04), 0)
			for k in 6:
				kit.pole("metal", Vector3(-2.3 + k * 0.36, 1.92, 9.55), Vector3(-2.3 + k * 0.36, 1.92 - 0.2 - (k % 3) * 0.12, 9.55), 0.014 + (k % 2) * 0.008)
			kit.box("metal_dk", Vector3(-4.7, 0.34, 8.7), Vector3(2.0, 0.05, 0.9), 0)
			for e in [Vector2(-0.95, -0.4), Vector2(0.95, -0.4), Vector2(-0.95, 0.4), Vector2(0.95, 0.4)]:
				kit.pole("metal_dk", Vector3(-4.7 + e.x, 0, 8.7 + e.y), Vector3(-4.7 + e.x, 0.52, 8.7 + e.y), 0.022)
			kit.box("mattress", Vector3(-4.7, 0.43, 8.7), Vector3(1.92, 0.13, 0.84), 0)
			kit.box("army", Vector3(-4.45, 0.51, 8.7), Vector3(1.35, 0.05, 0.88), 0, Basis(Vector3.BACK, 0.01))
			kit.box("cloth_white", Vector3(-5.45, 0.54, 8.7), Vector3(0.36, 0.1, 0.6), 0)
			kit.shape(Vector3(-4.7, 0.3, 8.7), Vector3(2.0, 0.6, 0.9))
			for k in 6:
				_puddle(kit, Vector3(1.5 + k * 1.3, 0.017, -1.4 + sin(k * 2.2) * 1.6), 0.9 + fmod(k * 0.4, 0.8), 0.6 + fmod(k * 0.3, 0.5), k + 0.5)

static func _dress(kit, fl: int, H: float) -> void:
	ceiling(kit, H, fl)
	_more(kit, fl, H)
	match fl:
		2:
			# the Wash: white tile underfoot, grouted, a drain in the middle the slop runs to; tile up the walls
			_floor_cover(kit, "lab_tile", 0.012, 0.024)
			for i in 47:
				kit.box("concrete", Vector3(-ROOM_X + 0.25 + i * 0.5, 0.026, 0), Vector3(0.012, 0.003, ROOM_Z * 2.0), 0)
			for j in 39:
				kit.box("concrete", Vector3(-1.2, 0.026, -ROOM_Z + 0.25 + j * 0.5), Vector3(ROOM_X * 2.0 - 2.4, 0.003, 0.012), 0)
			kit.cyl("metal_dk", Vector3(-2.0, 0.02, -1.6), 0.28, 0.28, 0.02, 12, 0)
			_dado(kit, "paint_white", "lab_tile", 1.25)
		3:
			# the Flop: boards, scrubbed at the doors and black down the aisles, rag rugs by the bunks
			_floor_cover(kit, "plank", 0.015, 0.03)
			for k in 7:
				kit.box("canvas_red" if k % 3 == 0 else ("army" if k % 3 == 1 else "canvas"), Vector3(-10.0 + (k % 5) * 2.7, 0.034, -6.9 + (k / 5) * 3.6), Vector3(1.4, 0.008, 0.7), 0)
			_dado(kit, "plank_v", "plank_dk", 0.95)
		8:
			# the Grow: the concrete trodden with soil, duckboards down the aisles between the racks
			_floor_cover(kit, "concrete_dk", 0.008, 0.016)
			for k in 9:
				kit.box("soil", Vector3(-9.0 + k * 2.3, 0.018, -4.5 + sin(k * 2.1) * 4.0), Vector3(1.6 + fmod(k * 0.7, 1.1), 0.004, 1.1 + fmod(k * 0.43, 0.8)), 0, Basis(Vector3.UP, k * 0.8))
			for r in 4:
				var az := -6.65 + r * 3.1
				for k in 22:
					kit.box("plank_dk", Vector3(-10.6 + k * 0.62, 0.05, az), Vector3(0.12, 0.04, 0.9), 0)
				for e in [-0.38, 0.38]:
					kit.box("plank", Vector3(-4.1, 0.025, az + e), Vector3(13.2, 0.03, 0.08), 0)
		12:
			# the Cistern: wet concrete, iron drain grates, the walls painted waterworks blue to the dado
			_floor_cover(kit, "concrete_dk", 0.008, 0.016)
			for g in [Vector3(-4.0, 0, 0.2), Vector3(3.0, 0, 3.0), Vector3(-9.0, 0, -0.8)]:
				kit.box("metal_dk", g + Vector3(0, 0.02, 0), Vector3(0.9, 0.012, 0.5), 0)
				for k in 6:
					kit.box("black", g + Vector3(-0.35 + k * 0.14, 0.027, 0), Vector3(0.05, 0.004, 0.42), 0)
			_dado(kit, "steel_blue", "metal_dk", 1.1)
	# the rules board by the lift (lettered by the node): wood, a frame, the crown painted over it
	kit.box("plank_dk", Vector3(1.0, 1.8, 9.76), Vector3(3.5, 1.75, 0.05), 0)
	kit.box("plank", Vector3(1.0, 1.8, 9.72), Vector3(3.3, 1.6, 0.04), 0)
	for s in [-1.0, 1.0]:
		kit.box("metal_dk", Vector3(1.0 + s * 1.5, 1.8, 9.69), Vector3(0.05, 1.5, 0.02), 0)
	_crown(kit, "maroon", Vector3(1.0, 2.86, 9.79), 0.9, PI)
	# the floor's number, stencilled big on the shaft beside the doors, and the crown over it
	_crown(kit, "maroon", Vector3(9.29, 2.55, 7.62), 0.6, -PI * 0.5)
	# the rent notice's paper, pasted by the call button
	kit.box("cream", Vector3(9.295, 1.5, 4.95), Vector3(0.01, 0.44, 0.5), 0)
	kit.box("ochre", Vector3(9.293, 1.71, 4.95), Vector3(0.01, 0.02, 0.5), 0)

# ---------------------------------------------------------------- (build 75) the lobby: where the Highrisers take
# the rent. In the tower's own frame (x -12 to 12, z -10 to 10, the street door in the +z wall, the lift's shaft in the
# +x +z corner, the ceiling at `g`): a stone floor with a red border and the crown laid in it, the rent window over the
# old desk with its banners, the tenants' pigeonholes, benches to wait on, and the directory by the lift (its words
# are tower_labels')
static func lobby(kit, hw: float, hd: float, g: float) -> void:
	var x0 := -hw + 0.2
	var x1 := hw - 2.7
	var z0 := -hd + 0.2
	var z1 := hd - 0.2
	kit.box("stone", Vector3((x0 + x1) * 0.5, 0.135, 0), Vector3(x1 - x0, 0.03, z1 - z0), 0)
	kit.box("stone", Vector3((x1 + hw - 0.2) * 0.5, 0.135, (z0 + hd - 5.5) * 0.5), Vector3(hw - 0.2 - x1, 0.03, hd - 5.5 - z0), 0)
	# the border, a metre in from the walls, and the crown in the middle, brass in the stone
	var bx0 := x0 + 1.0
	var bx1 := x1 - 0.6
	var bz0 := z0 + 1.0
	var bz1 := z1 - 1.0
	for zz in [bz0, bz1]:
		kit.box("maroon", Vector3((bx0 + bx1) * 0.5, 0.152, zz), Vector3(bx1 - bx0, 0.006, 0.35), 0)
	for xx in [bx0, bx1]:
		kit.box("maroon", Vector3(xx, 0.152, (bz0 + bz1) * 0.5), Vector3(0.35, 0.006, bz1 - bz0), 0)
	kit.cyl("maroon", Vector3(0.0, 0.148, 0.5), 2.1, 2.1, 0.006, 28, 0)
	_crown_b(kit, "brass", Vector3(0.0, 0.156, 1.1), 2.4, Basis(Vector3.RIGHT, -PI * 0.5))
	# the rent window: a wire screen on the old desk, a slot, a bell, the token jar, and the board over it
	for k in 13:
		kit.pole("metal", Vector3(-3.0 + k * 0.5, 1.12, -hd + 3.42), Vector3(-3.0 + k * 0.5, 2.5, -hd + 3.42), 0.008)
	for k in 5:
		kit.pole("metal", Vector3(-3.0, 1.3 + k * 0.3, -hd + 3.42), Vector3(3.0, 1.3 + k * 0.3, -hd + 3.42), 0.008)
	kit.box("metal_dk", Vector3(0, 2.52, -hd + 3.42), Vector3(6.1, 0.06, 0.06), 0)
	kit.box("plank", Vector3(0, 1.13, -hd + 3.0), Vector3(6.2, 0.04, 0.95), 0)
	kit.cyl("brass", Vector3(1.2, 1.15, -hd + 3.2), 0.07, 0.08, 0.08, 10, 0)
	kit.cyl("glass_green", Vector3(-1.3, 1.15, -hd + 2.9), 0.12, 0.12, 0.26, 12, 0)
	kit.cyl("brass", Vector3(-1.3, 1.17, -hd + 2.9), 0.1, 0.1, 0.1, 12, 0)
	kit.box("plank_dk", Vector3(0, 2.72, -hd + 0.2), Vector3(3.8, 0.95, 0.05), 0)
	kit.box("plank", Vector3(0, 2.72, -hd + 0.24), Vector3(3.6, 0.82, 0.04), 0)
	_crown(kit, "brass", Vector3(0, 3.3, -hd + 0.22), 0.5, 0.0)
	# her banners either side, the crown on each
	for sx in [-3.2, 3.2]:
		kit.box("cloth_red", Vector3(sx, 2.45, -hd + 0.22), Vector3(1.1, 2.4, 0.02), 0)
		kit.box("brass", Vector3(sx, 3.62, -hd + 0.22), Vector3(1.2, 0.05, 0.05), 0)
		_crown(kit, "brass", Vector3(sx, 2.75, -hd + 0.24), 0.62, 0.0)
	# the tenants' pigeonholes on the west wall, north of the old red panel: eight by four, some with post in
	kit.box("plank_dk", Vector3(-hw + 0.38, 1.6, -hd + 4.0), Vector3(0.4, 1.5, 3.3), 1)
	for r in 4:
		for c in 8:
			var cz := -hd + 2.55 + c * 0.41
			var cy := 1.05 + r * 0.36
			kit.box("dark", Vector3(-hw + 0.59, cy, cz), Vector3(0.01, 0.28, 0.33), 0)
			if (r * 3 + c * 5) % 4 == 0:
				kit.box("paint_white", Vector3(-hw + 0.6, cy - 0.06, cz), Vector3(0.06, 0.14, 0.22), 0, Basis(Vector3.FORWARD, 0.15))
	# benches to wait on, along the east wall south of the lift
	for bz in [-6.2, -2.6]:
		kit.box("plank", Vector3(hw - 0.75, 0.46, bz), Vector3(0.55, 0.06, 2.4), 0)
		kit.box("plank_dk", Vector3(hw - 0.5, 0.75, bz), Vector3(0.06, 0.5, 2.4), 0)
		for e in [-1.0, 1.0]:
			kit.box("metal_dk", Vector3(hw - 0.75, 0.22, bz + e * 1.0), Vector3(0.5, 0.44, 0.06), 0)
		kit.solid_box(AABB(Vector3(hw - 1.05, 0.12, bz - 1.2), Vector3(0.6, 0.6, 2.4)))
	# the directory, on the east wall by the lift
	kit.box("plank_dk", Vector3(hw - 0.21, 1.75, 2.4), Vector3(0.05, 2.05, 1.6), 0)
	kit.box("black", Vector3(hw - 0.24, 1.75, 2.4), Vector3(0.04, 1.85, 1.42), 0)
	_crown(kit, "brass", Vector3(hw - 0.22, 2.92, 2.4), 0.5, -PI * 0.5)

# the tower's own lettering (`n` is its node, in the tower's frame): each lift stop's number on the shaft (two, three,
# eight and twelve letter their own), the rent board and the directory in the lobby
static func tower_labels(n: Node3D, d: Dictionary) -> void:
	var hw := float(d.get("w", 24)) * 0.5
	var hd := float(d.get("d", 20)) * 0.5
	var red := Color(0.55, 0.16, 0.13)
	var stops := [["L", 0.12], ["4", Frontier.SPIRE_HALL_Y0 + 0.16], ["7", Frontier.SPIRE_SEV_Y0 + 0.16], ["10", Frontier.SPIRE_HALL2_Y0 + 0.16], ["R", float(d.get("h", 44.2)) + 0.3]]
	for st in stops:
		var l := _mk_label(String(st[0]), Vector3(hw - 2.715, float(st[1]) + 1.75, hd - 2.38), -PI * 0.5, 0.0075, red)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.add_child(l)
	var gold := Color(0.93, 0.83, 0.55)
	var rb := _mk_label("RENT  ·  TOKENS", Vector3(0, 2.86, -hd + 0.27), 0.0, 0.0026, gold)
	n.add_child(rb)
	n.add_child(_mk_label("ONE TOKEN A ROOM A MONTH  ·  PAID HERE, PAID FIRST", Vector3(0, 2.54, -hd + 0.27), 0.0, 0.0012, Color(0.85, 0.8, 0.7)))
	var dir := "THE SPIRE\n\nR    ROOF GARDEN\n12   THE CISTERN\n10   HER GRACE\n8    THE GROW\n7    ——————\n4    THE HALL · THE GUILD\n3    THE FLOP\n2    THE WASH\nL    LOBBY · RENT"
	var dl := _mk_label(dir, Vector3(hw - 0.265, 1.72, 1.8), -PI * 0.5, 0.0008, Color(0.92, 0.9, 0.82))
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_child(dl)

static func _mk_label(txt: String, at: Vector3, yaw: float, px: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.position = at
	l.rotation.y = yaw
	l.pixel_size = px
	l.font_size = 96
	l.outline_size = 0
	l.modulate = c
	l.shaded = true
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# ---------------------------------------------------------------- two: the Wash
static func _wash(kit, H: float) -> void:
	# the copper: a boiler on a brick hearth in the -x -z corner, its flue up through the ceiling
	kit.box("brick_dark", Vector3(-9.6, 0.25, -7.4), Vector3(2.6, 0.5, 2.6), 1)
	kit.cyl("rust", Vector3(-9.6, 0.5, -7.4), 1.0, 1.05, 1.9, 16, 1)
	kit.cyl("brass", Vector3(-9.6, 2.4, -7.4), 1.02, 1.0, 0.12, 16, 0)
	kit.cyl("metal_dk", Vector3(-9.6, 2.5, -7.4), 0.22, 0.22, H - 2.5, 10, 0)
	kit.box("dark", Vector3(-9.6, 0.9, -6.37), Vector3(0.6, 0.5, 0.04), 0)
	kit.box("warm", Vector3(-9.6, 0.8, -6.36), Vector3(0.5, 0.18, 0.02), 0)
	# the tubs, a row of six along the back wall, a duckboard in front of them
	for i in 6:
		var tx := -6.4 + i * 1.7
		kit.cyl("metal", Vector3(tx, 0, -8.2), 0.62, 0.55, 0.7, 14, 1)
		kit.cyl("steel_blue", Vector3(tx, 0.55, -8.2), 0.56, 0.56, 0.04, 14, 0)
		kit.pole("metal_dk", Vector3(tx, 0.7, -8.85), Vector3(tx, 1.4, -8.85), 0.02)
		kit.pole("metal_dk", Vector3(tx, 1.4, -8.85), Vector3(tx, 1.4, -8.55), 0.02)
	for k in 9:
		kit.box("plank", Vector3(-6.6 + k * 1.15, 0.04, -7.2), Vector3(0.12, 0.05, 1.2), 0)
	kit.box("plank", Vector3(-2.15, 0.07, -7.55), Vector3(10.4, 0.04, 0.12), 0)
	kit.box("plank", Vector3(-2.15, 0.07, -6.85), Vector3(10.4, 0.04, 0.12), 0)
	# water on the floor where the tubs slop over
	for k in 5:
		_puddle(kit, Vector3(-6.0 + k * 2.3, 0.028, -6.1 + sin(k * 1.7) * 0.5), 1.2 + fmod(k * 0.37, 0.6), 0.8, k + 2.0)
	# the lines: three runs of washing across the room at head height and over, sheets and shirts pegged on them
	var cloths := ["cloth_white", "canvas", "cloth_white", "cloth_red", "cloth_white", "army", "canvas", "cloth_white"]
	for r in 3:
		var lz := -4.4 + r * 2.4
		kit.pole("metal_dk", Vector3(-10.9, 0, lz), Vector3(-10.9, 2.7, lz), 0.04)
		kit.pole("metal_dk", Vector3(4.6, 0, lz), Vector3(4.6, 2.7, lz), 0.04)
		kit.pole("hide", Vector3(-10.9, 2.6, lz), Vector3(4.6, 2.6, lz), 0.008)
		for k in 9:
			var cx := -10.0 + k * 1.65 + fmod(r * 0.7, 0.8)
			var big := (k + r) % 3 == 0
			var sz := Vector3(1.3, 1.5, 0.02) if big else Vector3(0.6, 0.75, 0.02)
			kit.box(cloths[(k * 3 + r) % cloths.size()], Vector3(cx, 2.58 - sz.y * 0.5, lz), sz, 0, Basis(Vector3.UP, sin(k + r) * 0.08))
			kit.box("plank", Vector3(cx - sz.x * 0.35, 2.62, lz), Vector3(0.03, 0.08, 0.04), 0)
			kit.box("plank", Vector3(cx + sz.x * 0.35, 2.62, lz), Vector3(0.03, 0.08, 0.04), 0)
	# the mangle: an iron frame, two rollers, the crank
	kit.box("metal_dk", Vector3(-3.0, 0.5, 4.2), Vector3(1.3, 1.0, 0.7), 1)
	for ry in [1.15, 1.42]:
		kit.cyl("plank", Vector3(-3.6, ry, 4.2), 0.13, 0.13, 1.2, 10, 0, Basis(Vector3.FORWARD, PI * 0.5))
	kit.cyl("metal_dk", Vector3(-2.35, 1.3, 4.2), 0.32, 0.32, 0.04, 12, 0, Basis(Vector3.FORWARD, PI * 0.5))
	kit.pole("metal_dk", Vector3(-2.3, 1.3, 4.2), Vector3(-2.3, 1.6, 4.45), 0.02)
	# the folding tables, piles folded and waiting
	for t in [[-7.6, 3.6], [0.8, 3.0]]:
		kit.box("plank_dk", Vector3(t[0], 0.8, t[1]), Vector3(2.8, 0.06, 1.1), 0)
		for sx in [-1.2, 1.2]:
			for sz in [-0.45, 0.45]:
				kit.box("plank_dk", Vector3(t[0] + sx, 0.39, t[1] + sz), Vector3(0.07, 0.78, 0.07), 0)
		kit.solid_box(AABB(Vector3(t[0] - 1.4, 0, t[1] - 0.55), Vector3(2.8, 0.85, 1.1)))
		for k in 4:
			var h := 0.1 + fmod(k * 0.13, 0.18)
			kit.box(cloths[k * 2 % cloths.size()], Vector3(t[0] - 0.9 + k * 0.6, 0.83 + h * 0.5, t[1]), Vector3(0.45, h, 0.5), 0)
	# baskets
	for b in [[-5.2, 5.6], [-4.4, 6.2], [2.7, 4.4], [-10.4, 1.0], [3.6, -5.2]]:
		kit.cyl("straw", Vector3(b[0], 0, b[1]), 0.34, 0.28, 0.5, 10, 1)
		kit.cyl("cloth_white", Vector3(b[0], 0.42, b[1]), 0.3, 0.3, 0.1, 10, 0)
	# by the lift: the token box and the rules
	kit.box("plank_dk", Vector3(5.2, 0.55, 8.4), Vector3(1.4, 1.1, 0.6), 1)
	kit.box("brass", Vector3(5.2, 1.16, 8.4), Vector3(0.3, 0.12, 0.3), 0)

# ---------------------------------------------------------------- three: the Flop
static func _flop(kit, H: float) -> void:
	# four rows of bunks, two high, heads to the walls; a curtain on a wire where somebody paid for one
	for r in 3:
		var bz := -8.0 + r * 3.6
		for c in 5:
			var bx := -10.0 + c * 2.7
			if r == 2 and c >= 4:
				continue
			for py in [0.0]:
				for cx in [-0.95, 0.95]:
					for cz in [-0.45, 0.45]:
						kit.pole("metal_dk", Vector3(bx + cx, 0, bz + cz), Vector3(bx + cx, 2.0, bz + cz), 0.025)
			for ty in [0.45, 1.55]:
				kit.box("metal_dk", Vector3(bx, ty, bz), Vector3(2.0, 0.06, 0.95), 0)
				kit.box("mattress", Vector3(bx, ty + 0.1, bz), Vector3(1.9, 0.14, 0.85), 0)
				kit.box("cloth_white" if (c + r) % 2 else "army", Vector3(bx + 0.2, ty + 0.19, bz), Vector3(1.3, 0.04, 0.88), 0)
				kit.box("cloth_white", Vector3(bx - 0.75, ty + 0.22, bz), Vector3(0.36, 0.1, 0.6), 0)
			kit.solid_box(AABB(Vector3(bx - 1.0, 0, bz - 0.5), Vector3(2.0, 2.0, 1.0)))
			if (c * 2 + r) % 3 == 0:
				kit.pole("metal", Vector3(bx - 1.05, 2.1, bz + 0.55), Vector3(bx + 1.05, 2.1, bz + 0.55), 0.008)
				kit.box("canvas_red" if c % 2 else "canvas", Vector3(bx - 0.3, 1.08, bz + 0.56), Vector3(1.4, 2.0, 0.02), 0)
			# boots under it, a can, a cup
			if (c + r) % 2 == 0:
				kit.box("hide", Vector3(bx + 0.3, 0.08, bz + 0.62), Vector3(0.12, 0.16, 0.28), 0)
				kit.box("hide", Vector3(bx + 0.48, 0.08, bz + 0.64), Vector3(0.12, 0.16, 0.28), 0, Basis(Vector3.UP, 0.3))
			else:
				kit.cyl("tin", Vector3(bx - 0.6, 0, bz + 0.65), 0.05, 0.05, 0.12, 8, 0)
	# lockers along the -x wall
	for k in 8:
		var lz := 2.4 + k * 0.62
		kit.box("steel_blue", Vector3(-11.15, 0.95, lz), Vector3(0.6, 1.9, 0.6), 1)
		kit.box("metal_dk", Vector3(-10.84, 0.95, lz), Vector3(0.02, 1.8, 0.02), 0)
		kit.box("metal", Vector3(-10.84, 1.0, lz + 0.18), Vector3(0.03, 0.12, 0.04), 0)
		for v in 3:
			kit.box("dark", Vector3(-10.84, 1.6 + v * 0.06, lz), Vector3(0.01, 0.02, 0.4), 0)
	# the night clerk's cage, by the lift: a counter, a wire screen, a stool, a ledger and a bell
	kit.box("plank_dk", Vector3(3.6, 0.55, 5.0), Vector3(0.6, 1.1, 3.0), 1)
	kit.box("plank", Vector3(3.6, 1.12, 5.0), Vector3(0.8, 0.05, 3.2), 0)
	for k in 9:
		kit.pole("metal", Vector3(3.75, 1.15, 3.55 + k * 0.36), Vector3(3.75, 2.6, 3.55 + k * 0.36), 0.008)
	for k in 5:
		kit.pole("metal", Vector3(3.75, 1.3 + k * 0.32, 3.5), Vector3(3.75, 1.3 + k * 0.32, 6.5), 0.008)
	kit.box("dark", Vector3(3.7, 2.62, 5.0), Vector3(0.1, 0.06, 3.1), 0)
	kit.box("paint_white", Vector3(3.55, 1.16, 4.6), Vector3(0.35, 0.03, 0.5), 0)
	kit.cyl("brass", Vector3(3.5, 1.15, 5.6), 0.07, 0.08, 0.08, 10, 0)
	kit.cyl("metal_dk", Vector3(2.6, 0, 5.0), 0.2, 0.2, 0.7, 8, 0)
	# a washstand, a stove with its pipe, a line of hooks
	kit.box("plank_dk", Vector3(-1.0, 0.45, 8.9), Vector3(1.4, 0.9, 0.5), 1)
	kit.cyl("paint_white", Vector3(-1.0, 0.9, 8.9), 0.25, 0.18, 0.12, 12, 0)
	kit.box("metal_dk", Vector3(-6.0, 0.45, 8.6), Vector3(0.8, 0.9, 0.7), 1)
	kit.box("warm", Vector3(-6.0, 0.4, 8.24), Vector3(0.3, 0.14, 0.02), 0)
	kit.cyl("metal_dk", Vector3(-6.0, 0.9, 8.7), 0.08, 0.08, H - 0.9, 8, 0)
	for k in 6:
		kit.box("metal", Vector3(-3.4 + k * 0.5, 1.7, 9.5), Vector3(0.03, 0.03, 0.12), 0)
		if k % 2 == 0:
			kit.box("army_dk" if k else "hide", Vector3(-3.4 + k * 0.5, 1.3, 9.42), Vector3(0.4, 0.8, 0.06), 0)

# ---------------------------------------------------------------- eight: the Grow
static func _grow(kit, H: float) -> void:
	# racks of trays three high under the violet tubes (the tubes are this node's), rows across the room
	for r in 4:
		var rz := -8.2 + r * 3.1
		var rw := 13.0 if r < 3 else 8.0
		var rx := -4.2 if r < 3 else -6.7
		for t in 3:
			var ty := 0.35 + t * 0.85
			kit.box("metal", Vector3(rx, ty, rz), Vector3(rw, 0.04, 1.1), 0)
			kit.box("soil", Vector3(rx, ty + 0.06, rz), Vector3(rw - 0.2, 0.08, 1.0), 0)
			# what grows: pale caps in the low dark trays, greens in the upper ones under the light
			var n := int(rw / 0.5)
			for k in n:
				var px := rx - rw * 0.5 + 0.25 + k * 0.5
				var pz := rz - 0.3 + fmod(k * 0.37, 0.6)
				if t == 0:
					kit.cyl("cream", Vector3(px, ty + 0.1, pz), 0.02, 0.025, 0.07, 6, 0)
					kit.cyl("cream", Vector3(px, ty + 0.17, pz), 0.07 + fmod(k * 0.13, 0.04), 0.02, 0.04, 8, 0)
				elif k % 2 == 0:
					kit.plant("canvas_green" if t == 2 else "leaf", Vector3(px, ty + 0.1, pz), 0.12, 0.16 + fmod(k * 0.11, 0.12), k * 7 + t)
		for sx in [-0.5, 0.5]:
			for e in [-1.0, 1.0]:
				kit.pole("metal_dk", Vector3(rx + e * rw * 0.5, 0, rz + sx * 1.0), Vector3(rx + e * rw * 0.5, 2.3, rz + sx * 1.0), 0.02)
		kit.solid_box(AABB(Vector3(rx - rw * 0.5, 0, rz - 0.55), Vector3(rw, 2.3, 1.1)))
	# barrels of water and the hose, a compost heap, sacks
	for b in 4:
		var bp := Vector3(4.2 + (b % 2) * 0.7, 0, -8.6 + (b / 2) * 0.7)
		kit.cyl("steel_blue", bp, 0.32, 0.32, 0.9, 12, 1)
		kit.cyl("dark", bp + Vector3(0, 0.9, 0), 0.3, 0.3, 0.01, 12, 0)
	for k in 8:
		kit.pole("rubber", Vector3(4.4 + k * 0.4, 0.04, -7.4 + sin(k * 0.9) * 0.4), Vector3(4.8 + k * 0.4, 0.04, -7.4 + sin((k + 1) * 0.9) * 0.4), 0.03)
	for k in 5:
		kit.box("soil", Vector3(-9.8 + sin(k) * 0.4, 0.2 + k * 0.05, 5.4 + cos(k) * 0.4), Vector3(1.6 - k * 0.25, 0.45, 1.4 - k * 0.2), 1 if k == 0 else 0, Basis(Vector3.UP, k * 0.7))
	for k in 4:
		kit.box("canvas", Vector3(-6.6 + k * 0.65, 0.3, 8.8), Vector3(0.55, 0.6, 0.4), 1, Basis(Vector3.UP, sin(k) * 0.3))

# ---------------------------------------------------------------- twelve: the Cistern
static func _cistern(kit, H: float) -> void:
	# two great tanks, riveted, banded, sweating
	for tx in [-7.0, -1.0]:
		var p := Vector3(tx, 0, -5.2)
		kit.cyl("steel_blue", p, 2.6, 2.6, H - 0.35, 24, 1)
		for k in 3:
			kit.cyl("rust", p + Vector3(0, 0.4 + k * 0.9, 0), 2.64, 2.64, 0.1, 24, 0)
		kit.cyl("metal_dk", p + Vector3(0, H - 0.35, 0), 2.62, 2.5, 0.12, 24, 0)
		# a gauge and a ladder on its face
		kit.cyl("paint_white", p + Vector3(0.9, 1.5, 2.5), 0.16, 0.16, 0.04, 14, 0, Basis(Vector3.RIGHT, PI * 0.5))
		kit.box("red", p + Vector3(0.9, 1.53, 2.53), Vector3(0.02, 0.12, 0.01), 0, Basis(Vector3.BACK, 0.7))
		for k in 6:
			kit.box("metal", p + Vector3(-0.9, 0.35 + k * 0.42, 2.64), Vector3(0.5, 0.04, 0.04), 0)
		for sx in [-1.15, -0.65]:
			kit.pole("metal", p + Vector3(sx, 0, 2.64), p + Vector3(sx, H - 0.4, 2.64), 0.02)
	# the pipes: a riser out of each tank, a run along the ceiling to the pump, and up through it to the roof's tank
	for tx in [-7.0, -1.0]:
		kit.pole("metal_dk", Vector3(tx + 2.0, 0.0, -3.0), Vector3(tx + 2.0, H - 0.45, -3.0), 0.12)
		kit.cyl("red", Vector3(tx + 2.0, 1.2, -2.86), 0.24, 0.24, 0.04, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
		kit.solid_box(AABB(Vector3(tx + 1.85, 0, -3.15), Vector3(0.3, H - 0.45, 0.3)))
	kit.pole("metal_dk", Vector3(1.0, H - 0.45, -3.0), Vector3(-10.6, H - 0.45, -3.0), 0.12)
	kit.pole("metal_dk", Vector3(-10.6, H - 0.45, -3.0), Vector3(-10.6, H - 0.45, 3.6), 0.12)
	kit.pole("metal_dk", Vector3(-10.6, H - 0.45, 3.6), Vector3(-10.6, 1.1, 3.6), 0.12)
	kit.pole("metal_dk", Vector3(-10.9, H - 0.45, 3.0), Vector3(-10.9, H, 3.0), 0.12)
	# the pump: an engine block, its flywheel, a drive belt, an oil can, the pump-man's chair
	kit.box("metal_dk", Vector3(-9.6, 0.55, 4.2), Vector3(1.8, 1.1, 1.3), 1)
	kit.cyl("metal", Vector3(-8.55, 0.95, 4.2), 0.55, 0.55, 0.12, 18, 0, Basis(Vector3.FORWARD, PI * 0.5))
	kit.box("rubber", Vector3(-8.5, 0.95, 3.6), Vector3(0.1, 0.06, 1.2), 0)
	kit.cyl("red", Vector3(-8.2, 0, 5.2), 0.09, 0.1, 0.22, 8, 0)
	kit.box("plank_dk", Vector3(-7.0, 0.23, 5.6), Vector3(0.45, 0.46, 0.45), 0)
	kit.box("plank_dk", Vector3(-7.0, 0.7, 5.8), Vector3(0.45, 0.5, 0.06), 0)
	# the leaks, and the buckets under them
	for k in 4:
		var lp := Vector3(-8.0 + k * 2.6, 0, -1.9 + sin(k) * 0.4)
		kit.cyl("metal", lp, 0.16, 0.13, 0.3, 10, 0)
		_puddle(kit, lp + Vector3(0.3, 0.017, 0.2), 0.95, 0.65, k + 4.0)
	# the readings board, chalk on black (its figures are this node's)
	kit.box("plank_dk", Vector3(3.6, 1.62, -9.53), Vector3(2.0, 1.86, 0.04), 0)
	kit.box("black", Vector3(3.6, 1.62, -9.5), Vector3(1.84, 1.7, 0.04), 0)
	kit.box("plank", Vector3(3.6, 0.74, -9.44), Vector3(2.0, 0.04, 0.12), 0)
	kit.box("cloth_white", Vector3(3.2, 0.77, -9.42), Vector3(0.1, 0.03, 0.03), 0)

# ---------------------------------------------------------------- the node: lettering, and the grow's light
func _ready() -> void:
	var nm: String = FLOORS[f][2]
	var words := {2: "TWO", 3: "THREE", 8: "EIGHT", 12: "TWELVE"}
	var rules := {2: "ONE TOKEN A LOAD\nNO CLIMBING ROPE IN THE COPPER\nWHAT YOU LEAVE, WE KEEP",
		3: "BEDS BY THE NIGHT · 3 CAPS\nNO BOOTS IN BED\nNO GUNS UNDER THE PILLOW\nCHECKOUT AT THE BELL",
		8: "PROPERTY OF HER GRACE\nTOUCH NOTHING\nTHE LIGHTS STAY ON",
		12: "THE TOWER'S WATER\nNO SWIMMING\n(THIS MEANS YOU, PELL)"}
	# (build 74) the board's lines laid out top to bottom, each its own size, so none runs over another (they were
	# three blocks centred on the board at fixed heights, the rules' four lines over the floor's name)
	var lines := [[nm, 0.003, 0.0, Color(0.93, 0.83, 0.55)], ["FLOOR " + String(words[f]), 0.0017, 0.04, Color(0.8, 0.74, 0.62)]]
	var first := true
	for ln in String(rules[f]).split("\n"):
		lines.append([ln, 0.0013, 0.1 if first else 0.0, Color(0.9, 0.86, 0.76)])
		first = false
	lines.append(["— BY ORDER OF HER GRACE —", 0.0011, 0.07, Color(0.62, 0.22, 0.18)])
	# the whole block's height, shrunk to fit the board's 1.4 m of face if need be, and centred on it
	var tall := 0.0
	for l in lines:
		tall += 96.0 * float(l[1]) * 1.25 + float(l[2])
	var k := minf(1.0, 1.4 / tall)
	var y := 1.8 + tall * k * 0.5
	for l in lines:
		y = _line(String(l[0]), y - float(l[2]) * k, float(l[1]) * k, l[3])
	# the floor's number on the shaft by the lift, stencilled in the crown's red
	var num := _label(str(f), Vector3(9.285, 1.85, 7.62), -PI * 0.5, 0.0075, Color(0.55, 0.16, 0.13))
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# and the rent notice pasted beside the call button (every floor pays)
	_label("RENT IS DUE\nON THE FIRST\n\nONE TOKEN A ROOM\nTHE DUCHESS\nDOES NOT WAIT", Vector3(9.285, 1.5, 4.95), -PI * 0.5, 0.0004, Color(0.15, 0.12, 0.1))
	if f == 12:
		# the pump-man's chalk, sized to the board (it ran a third again past its top and bottom)
		_label("DEPTH\nN 2.1  ·  S 1.9\nDRAWN  412 GAL\nPLUME (B)  ↑\nwk 1  0.3\nwk 2  0.4\nwk 3  0.7\nwk 4  ???\nTELL HER", Vector3(3.6, 1.62, -9.47), 0.0, 0.00125, Color(0.92, 0.92, 0.88))
	if f == 8:
		# the grow tubes: violet, over every tray, and three lamps to throw their colour (the light budget keeps the
		# nearest few)
		var vm := StandardMaterial3D.new()
		vm.albedo_color = Color(0.6, 0.3, 0.9)
		vm.emission_enabled = true
		vm.emission = Color(0.75, 0.3, 1.0)
		vm.emission_energy_multiplier = 3.0
		for r in 4:
			var rz := -8.2 + r * 3.1
			var rw := 13.0 if r < 3 else 8.0
			var rx := -4.2 if r < 3 else -6.7
			for t in 3:
				var m := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(rw - 0.4, 0.03, 0.08)
				m.mesh = b
				m.material_override = vm
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.position = Vector3(rx, 0.35 + t * 0.85 + 0.78, rz)
				add_child(m)
		for p in [Vector3(-6.0, 2.2, -6.6), Vector3(-1.0, 2.2, -0.6), Vector3(-7.0, 2.2, 1.4)]:
			var l := OmniLight3D.new()
			l.light_color = Color(0.72, 0.35, 1.0)
			l.light_energy = 1.4
			l.omni_range = 7.5
			l.position = p
			add_child(l)

func _label(txt: String, at: Vector3, yaw: float, px: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.position = at
	l.rotation.y = yaw
	l.pixel_size = px
	l.font_size = 96
	l.outline_size = 0
	l.modulate = c
	l.shaded = true
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP if at.z > 0 and absf(yaw - PI) < 0.01 else VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return l

# one line of the rules board, its top at `top`; gives back where the next line's top goes
func _line(txt: String, top: float, px: float, c: Color) -> float:
	_label(txt, Vector3(1.0, top, 9.695), PI, px, c)
	return top - 96.0 * px * 1.25
