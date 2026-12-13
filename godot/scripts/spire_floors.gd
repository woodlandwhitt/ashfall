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

static func open_runs() -> Array:
	var out := []
	for k in FLOORS:
		out.append_array([FLOORS[k][0], FLOORS[k][1]])
	return out

# the inside height of a floor (its slab to the ceiling's underside)
static func inner(fl: int) -> float:
	return float(FLOORS[fl][1]) - float(FLOORS[fl][0]) - 0.36

static func shape(kit, d: Dictionary) -> void:
	var fl := int(d.get("f", 2))
	var H := inner(fl)
	match fl:
		2: _wash(kit, H)
		3: _flop(kit, H)
		8: _grow(kit, H)
		12: _cistern(kit, H)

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
		kit.box("glass", Vector3(-6.0 + k * 2.3, 0.012, -6.1 + sin(k * 1.7) * 0.5), Vector3(1.2 + fmod(k * 0.37, 0.6), 0.004, 0.7), 0, Basis(Vector3.UP, k * 0.9))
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
	kit.box("plank", Vector3(1.0, 1.7, 9.55), Vector3(3.2, 1.4, 0.06), 0)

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
	kit.box("plank", Vector3(1.0, 1.75, 9.55), Vector3(3.2, 1.2, 0.06), 0)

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
	kit.box("plank", Vector3(1.0, 1.75, 9.55), Vector3(3.2, 1.2, 0.06), 0)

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
		kit.box("glass", lp + Vector3(0.3, 0.012, 0.2), Vector3(0.9, 0.004, 0.6), 0, Basis(Vector3.UP, k))
	# the readings board, chalk on black (its figures are this node's)
	kit.box("dark", Vector3(3.6, 1.6, -9.5), Vector3(2.6, 1.5, 0.06), 0)
	kit.box("plank", Vector3(3.6, 0.82, -9.44), Vector3(2.6, 0.04, 0.1), 0)
	kit.box("plank", Vector3(1.0, 1.75, 9.55), Vector3(3.2, 1.2, 0.06), 0)

# ---------------------------------------------------------------- the node: lettering, and the grow's light
func _ready() -> void:
	var nm: String = FLOORS[f][2]
	var words := {2: "TWO", 3: "THREE", 8: "EIGHT", 12: "TWELVE"}
	var rules := {2: "ONE TOKEN A LOAD\nNO CLIMBING ROPE IN THE COPPER\nWHAT YOU LEAVE, WE KEEP",
		3: "BEDS BY THE NIGHT · 3 CAPS\nNO BOOTS IN BED\nNO GUNS UNDER THE PILLOW\nCHECKOUT AT THE BELL",
		8: "PROPERTY OF HER GRACE\nTOUCH NOTHING\nTHE LIGHTS STAY ON",
		12: "THE TOWER'S WATER\nNO SWIMMING\n(THIS MEANS YOU, PELL)"}
	_label(nm, Vector3(1.0, 2.15, 9.5), PI, 0.0042, Color(0.9, 0.8, 0.55))
	_label("FLOOR " + String(words[f]), Vector3(1.0, 1.85, 9.5), PI, 0.0022, Color(0.75, 0.7, 0.6))
	_label(String(rules[f]), Vector3(1.0, 1.45, 9.5), PI, 0.0018, Color(0.85, 0.8, 0.7))
	if f == 12:
		_label("DEPTH\n  N 2.1  ·  S 1.9\nDRAWN  412 GAL\nPLUME (B)  ↑\n  wk 1  0.3\n  wk 2  0.4\n  wk 3  0.7\n  wk 4  ???\nTELL HER", Vector3(3.6, 1.62, -9.46), 0.0, 0.0024, Color(0.92, 0.92, 0.88))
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

func _label(txt: String, at: Vector3, yaw: float, px: float, c: Color) -> void:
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
	add_child(l)
