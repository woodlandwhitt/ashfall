# Furnishes the town's rooms (the cells: saloons, stores, offices, clinics, workshops, radio rooms, the lab, the
# storerooms) with the photoscanned furniture, by what kind of room it is. Big pieces go against the walls with their
# backs to them, tables stand out in the room with chairs round them, the small things go on top of the furniture,
# pictures, clocks and lamps on the walls, lights from the ceiling. Every spot is checked against the walls, the
# counters already there and everything placed so far, and the way in from the door is kept clear. The layout is
# seeded by the room, so it's the same every visit. Only the room you're in is furnished.
class_name Furnish

const ROOM_H := 3.9
# per kind: wall pieces, table sets (table, chair), clutter, wall decor, ceiling lights, how many table sets
const KIND := {
	"saloon": {"wall": ["Shelf_01", "modern_sideboard", "Sofa_01", "ClassicConsole_01", "Rockingchair_01", "modern_bookshelf"], "table": ["WoodenTable_01", "WoodenTable_03", "CoffeeTable_01"],
		"chair": ["SchoolChair_01", "GreenChair_01", "modern_bar_stool"], "clutter": ["metal_jug", "jug_01", "carved_wooden_plate", "wooden_bowl_01", "chess_set", "vintage_oil_lamp", "brass_pot_01"],
		"decor": ["dartboard", "fancy_picture_frame_02", "wall_clock", "ornate_mirror_01", "fancy_picture_frame_01", "industrial_wall_lamp"], "ceil": ["lantern_chandelier_01", "caged_hanging_light"], "sets": 4},
	"store": {"wall": ["Shelf_01", "modern_bookshelf", "Shelf_01", "modern_sideboard", "treasure_chest", "ClassicConsole_01", "k:q_Barrel", "k:s_box-large"], "table": ["WoodenTable_03"], "chair": ["Ottoman_01"],
		"clutter": ["metal_jug", "jug_01", "brass_pot_01", "brass_pan_01", "ceramic_pot", "book_encyclopedia_set_01", "portable_searchlight", "Drill_01", "Lantern_01"],
		"decor": ["wall_clock", "industrial_wall_lamp", "fancy_picture_frame_01"], "ceil": ["hanging_industrial_lamp"], "sets": 2},
	"office": {"wall": ["modern_bookshelf", "modern_wardrobe", "ClassicNightstand_01", "Shelf_01", "ClassicConsole_01", "ArmChair_01"], "table": ["modern_desk", "WoodenTable_03"],
		"chair": ["GreenChair_01", "ArmChair_01"], "clutter": ["book_encyclopedia_set_01", "Television_01", "vintage_oil_lamp", "ceramic_vase_02", "antique_ceramic_vase_01", "chess_set"],
		"decor": ["fancy_picture_frame_02", "vintage_telephone_wall_clock", "wall_clock", "fancy_picture_frame_01", "ornate_mirror_01"], "ceil": ["caged_hanging_light"], "sets": 2},
	"clinic": {"wall": ["modern_wardrobe", "Shelf_01", "ClassicNightstand_01", "modern_sideboard", "BarberShopChair_01"], "table": ["WoodenTable_03"], "chair": ["SchoolChair_01"],
		"clutter": ["metal_jug", "ceramic_vase_02", "jug_01", "book_encyclopedia_set_01", "vintage_oil_lamp", "wooden_bowl_01"],
		"decor": ["ornate_mirror_01", "wall_clock", "industrial_wall_lamp"], "ceil": ["caged_hanging_light"], "sets": 1},
	"workshop": {"wall": ["Shelf_01", "WoodenTable_03", "treasure_chest", "Shelf_01", "modern_sideboard", "k:q_Barrel", "k:q_Wheels_Stack", "k:s_box-large", "k:q_Pipes"], "table": ["WoodenTable_03", "WoodenTable_01"], "chair": ["Ottoman_01", "SchoolChair_01"],
		"clutter": ["Drill_01", "portable_searchlight", "brass_pan_01", "metal_jug", "Lantern_01", "brass_pot_01"],
		"decor": ["industrial_wall_lamp", "wall_clock"], "ceil": ["hanging_industrial_lamp"], "sets": 2},
	"tech": {"wall": ["modern_bookshelf", "ClassicConsole_01", "Shelf_01", "modern_sideboard", "k:s_box-large"], "table": ["modern_desk"], "chair": ["GreenChair_01", "SchoolChair_01"],
		"clutter": ["Television_01", "portable_searchlight", "book_encyclopedia_set_01", "Drill_01", "metal_jug"],
		"decor": ["vintage_telephone_wall_clock", "industrial_wall_lamp", "wall_clock"], "ceil": ["caged_hanging_light"], "sets": 2},
	"lab": {"wall": ["modern_bookshelf", "modern_wardrobe", "Shelf_01", "modern_sideboard", "ClassicConsole_01"], "table": ["modern_desk", "WoodenTable_03"], "chair": ["SchoolChair_01", "GreenChair_01"],
		"clutter": ["Television_01", "book_encyclopedia_set_01", "portable_searchlight", "ceramic_vase_02", "metal_jug"],
		"decor": ["wall_clock", "industrial_wall_lamp", "vintage_telephone_wall_clock"], "ceil": ["caged_hanging_light", "hanging_industrial_lamp"], "sets": 3},
	# Haven 12's rooms
	"quarters": {"wall": ["modern_wardrobe", "ClassicNightstand_01", "Shelf_01", "ArmChair_01", "Sofa_01", "modern_bookshelf"], "table": ["CoffeeTable_01", "WoodenTable_02"],
		"chair": ["GreenChair_01"], "clutter": ["book_encyclopedia_set_01", "Television_01", "ceramic_vase_02", "vintage_oil_lamp", "chess_set", "jug_01"],
		"decor": ["fancy_picture_frame_01", "fancy_picture_frame_02", "ornate_mirror_01", "wall_clock"], "ceil": [], "sets": 1},
	"classroom": {"wall": ["modern_bookshelf", "Shelf_01", "modern_sideboard", "ClassicConsole_01", "ClassicNightstand_01", "ArmChair_01"], "table": ["WoodenTable_03", "WoodenTable_03"], "chair": ["SchoolChair_01"],
		"clutter": ["book_encyclopedia_set_01", "book_encyclopedia_set_01", "ceramic_vase_02", "chess_set"], "decor": ["wall_clock", "fancy_picture_frame_01"], "ceil": [], "sets": 4},
	"security": {"wall": ["modern_wardrobe", "Shelf_01", "k:s_box-large", "modern_wardrobe", "k:q_Barrel"], "table": ["modern_desk"], "chair": ["GreenChair_01"],
		"clutter": ["Television_01", "portable_searchlight", "book_encyclopedia_set_01", "metal_jug"], "decor": ["wall_clock", "vintage_telephone_wall_clock"], "ceil": [], "sets": 1},
	"hydroponics": {"wall": ["ceramic_pot", "k:q_Barrel", "Shelf_01", "ceramic_pot", "k:s_barrel-open"], "table": ["WoodenTable_03", "WoodenTable_01"], "chair": ["Ottoman_01"],
		"clutter": ["ceramic_pot", "brass_pot_01", "jug_01", "metal_jug", "wooden_bowl_01"], "decor": ["wall_clock"], "ceil": [], "sets": 3},
	"cafeteria": {"wall": ["modern_sideboard", "Shelf_01", "ClassicConsole_01", "k:q_Barrel"], "table": ["WoodenTable_01"], "chair": ["SchoolChair_01"],
		"clutter": ["carved_wooden_plate", "wooden_bowl_01", "jug_01", "brass_pot_01", "brass_pan_01", "metal_jug"], "decor": ["wall_clock", "fancy_picture_frame_01"], "ceil": [], "sets": 2},
	"storage": {"wall": ["Shelf_01", "Shelf_01", "k:s_box-large", "k:q_Barrel", "k:s_barrel-open", "modern_wardrobe", "k:q_Wheels_Stack", "k:q_Pallet_Broken"], "table": ["WoodenTable_03"], "chair": ["Ottoman_01"],
		"clutter": ["metal_jug", "brass_pot_01", "ceramic_pot", "Lantern_01", "Drill_01", "portable_searchlight"],
		"decor": ["industrial_wall_lamp"], "ceil": ["hanging_industrial_lamp"], "sets": 1},
}

var root: Node3D
var space: PhysicsDirectSpaceState3D
var rng := RandomNumberGenerator.new()
var taken: Array = []        # Rect2 footprints already used (x, z)
var tall: Array = []         # the ones of those that stand higher than a sideboard
var keep_clear: Array = []   # Rect2 areas that must stay walkable
var fy := -60.0
var lights := 0
var rect: Rect2

var nav_key := ""            # TownLife area the seats and work spots belong to
var kind_now := ""
var stolen_n := 0
# what's lying about in someone's room that you could pocket (build 17: there was too little to steal)
const STEALABLE := {"store": ["ammo_9", "jerky", "purified_water", "canned_beans", "duct_tape", "bobby_pin", "shells"],
	"saloon": ["prewar_cola", "jerky", "flatbread", "coffee_tin", "bobby_pin"], "clinic": ["stimpak", "radaway", "rad_tea", "purified_water"],
	"office": ["bobby_pin", "circuit", "coffee_tin", "ammo_9"], "workshop": ["gears", "circuit", "duct_tape", "scrap_metal", "cell"],
	"tech": ["circuit", "cell", "gears"], "lab": ["circuit", "radaway", "cell", "stimpak"], "storage": ["scrap_metal", "duct_tape", "canned_beans", "ammo_rifle"]}
static func room(parent: Node3D, C: Dictionary, key := "") -> Node3D:
	var f := Furnish.new()
	f.nav_key = key
	return f._build(parent, C)

# Haven 12: its rooms (found from the walls; x, z ranges relative to the vault's origin), what each one is, and the
# doorway it opens from
const VAULT_ROOMS := [[-25.75, -2.25, 1.25, 15.75, "quarters", [-3.0, 10]], [-25.75, -2.25, 16.25, 25.75, "quarters", [-3.0, 21]],
	[-25.75, -2.25, 26.25, 37.75, "classroom", [-3.0, 32]], [-25.75, -2.25, 38.25, 49.75, "clinic", [-3.0, 44]],
	[-25.75, -2.25, 50.25, 61.75, "office", [-3.0, 56]], [-25.75, -2.25, 62.25, 73.75, "security", [-3.0, 68]],
	[2.25, 25.75, 1.25, 21.75, "cafeteria", [3.0, 13]], [2.25, 25.75, 22.25, 33.75, "hydroponics", [3.0, 28]],
	[2.25, 25.75, 34.25, 49.75, "workshop", [3.0, 42]], [2.25, 25.75, 50.25, 61.75, "workshop", [3.0, 56]], [2.25, 25.75, 62.25, 73.75, "storage", [3.0, 68]]]

static func vault(parent: Node3D, origin: Vector3) -> Node3D:
	var all := Node3D.new()
	all.name = "VaultFurniture"
	parent.add_child(all)
	for i in VAULT_ROOMS.size():
		var R: Array = VAULT_ROOMS[i]
		var f := Furnish.new()
		f.no_lights = true
		f.nav_key = "vault"
		var rr := Rect2(origin.x + float(R[0]), origin.z + float(R[2]), float(R[1]) - float(R[0]), float(R[3]) - float(R[2]))
		var dp := Vector2(origin.x + float(R[5][0]), origin.z + float(R[5][1]))
		f.haven = i
		f._area(all, rr, String(R[4]), origin.y, [dp], "vault%d" % i)
	if not "--oldhaven" in OS.get_cmdline_user_args():
		HavenFit.halls(all, origin)
	return all

var no_lights := false
var cell := {}               # (build 109) the town room this is, for its fittings
var fitted: CellFit = null
var haven := -1
var fixed: Array = []        # floor the fittings stand on (Rect2)

func _build(parent: Node3D, C: Dictionary) -> Node3D:
	var w := float(C.W2)
	var dd := float(C.D2)
	var doors: Array = []
	var r0 := Rect2(float(C.ox) - w * 0.5 + 0.2, float(C.oz) - dd * 0.5 + 0.2, w - 0.4, dd - 0.4)
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == "cellout" and r0.grow(1.5).has_point(Vector2(float(p.x), float(p.z))):
			doors.append(Vector2(float(p.x), float(p.z)))
	if String(C.get("sign", "")) == "HANGAR 2":
		hangar = true
	cell = C
	return _area(parent, r0, String(C.get("kind", "office")), float(Game.L.consts.CELLS.y), doors, "room" + str(C.i))

# ---------------------------------------------------------------- Hangar 2 (build 17)
# The last relief plane out of Kestrel: it came down short and they dragged what was left inside. The fuselage lies on
# its belly with a wing sheared off, and the tail section broke away at the far end; the flight recorder lies by the
# tail, orange and blinking (until you take it). Before this the hangar was just a storeroom of shelves and the
# recorder an invisible spot on the floor.
var hangar := false
# (build 42: "redo the hangar's interior, and the airplane: make it look like an actual plane, and don't have it
# segmenting through the walls; make it appear like an actual hangar") the partition across the middle is gone (see
# Game._cells_erase), so the hangar is one hall; in it, the last relief plane out of Kestrel, a twin-prop high-wing
# freighter, standing on its gear and chocked, nose to the far wall, one engine's cowling off and its propeller on
# the floor, a ladder at the cargo door; round it a hangar's things: tool carts, a tug, drums on a pallet, a parts
# rack, hanging lamps and the painted lines of a parking bay. Clear of every wall by a metre and more.
func _hangar() -> void:
	var y := fy
	var kit := Frontier.Kit.new()
	var fx := 2761.0
	var nz := -334.0                 # the nose
	var L := 13.0                     # fuselage length (to the tail cone's tip)
	var cy := 1.55                    # the fuselage's axis above the floor
	var along := Basis(Vector3.RIGHT, PI * 0.5)       # the lathe's axis laid along +z
	# the fuselage turned on a lathe: nose cone, the cabin, the tail cone sweeping up
	var prof := [[0.04, 0.0, "paint_white"], [0.45, 0.35, "paint_white"], [0.78, 1.0, "paint_white"], [0.95, 2.0, "paint_white"],
		[1.0, 3.0, "paint_white"], [1.0, 3.4, "red"], [1.0, 3.6, "paint_white"], [1.0, 8.6, "paint_white"], [0.86, 10.0, "paint_white"],
		[0.55, 11.6, "paint_white"], [0.22, 13.0, "paint_white"], [0.02, 13.05, "paint_white"]]
	kit.lathe(Vector3(fx, cy, nz), along, prof, 20)
	# a stripe down each side, the cabin windows in it, the windscreen
	for sx in [-1.0, 1.0]:
		kit.box("red", Vector3(fx + sx * 0.985, cy - 0.15, nz + 6.0), Vector3(0.03, 0.18, 6.0), 0)
		for i in 7:
			kit.box("glass", Vector3(fx + sx * 0.99, cy + 0.18, nz + 3.8 + i * 0.75), Vector3(0.03, 0.32, 0.42), 0)
		kit.box("glass", Vector3(fx + sx * 0.55, cy + 0.42, nz + 1.25), Vector3(0.6, 0.4, 0.05), 0, Basis(Vector3.UP, sx * 0.55) * Basis(Vector3.RIGHT, -0.5))
	kit.box("glass", Vector3(fx, cy + 0.5, nz + 1.15), Vector3(0.7, 0.38, 0.05), 0, Basis(Vector3.RIGHT, -0.55))
	# the cargo door, open, on the left side aft
	kit.box("dark", Vector3(fx - 0.99, cy - 0.05, nz + 8.0), Vector3(0.04, 1.3, 1.2), 0)
	# the wing across the top: a long tapered slab on a short pylon, struts down to the belly
	var wz := nz + 4.2
	var wy := cy + 1.02
	kit.box("paint_white", Vector3(fx, wy, wz), Vector3(16.0, 0.2, 1.9), 2)
	kit.box("paint_white", Vector3(fx, wy - 0.02, wz + 1.05), Vector3(15.6, 0.1, 0.3), 0)
	for sx in [-1.0, 1.0]:
		kit.box("red", Vector3(fx + sx * 7.85, wy, wz), Vector3(0.32, 0.22, 1.92), 0)
		kit.pole("metal", Vector3(fx + sx * 0.85, cy - 0.65, wz + 0.2), Vector3(fx + sx * 4.2, wy - 0.1, wz + 0.2), 0.05)
	# the engines under the wing: nacelles with their spinners and three-bladed props; the right one's cowling is
	# off and laid on a trestle, its propeller on the floor beside it
	for sx in [-1.0, 1.0]:
		var ex: float = fx + sx * 2.7
		kit.lathe(Vector3(ex, wy - 0.45, wz - 1.6), along, [[0.05, 0.0, "metal_dk"], [0.28, 0.25, "metal_dk"], [0.42, 0.7, "paint_white"], [0.42, 2.4, "paint_white"], [0.2, 3.6, "paint_white"], [0.02, 3.7, "paint_white"]], 12)
		if sx < 0.0:
			kit.cyl("metal_dk", Vector3(ex, wy - 0.45, wz - 1.75), 0.04, 0.04, 0.2, 8, 0, along)
			for k in 3:
				var a := k * TAU / 3.0 + 0.3
				kit.box("dark", Vector3(ex, wy - 0.45, wz - 1.72) + Vector3(cos(a), sin(a), 0) * 0.62, Vector3(0.11, 1.2, 0.04), 0, Basis(Vector3.BACK, a - PI * 0.5))
		else:
			kit.box("metal", Vector3(ex, wy - 0.45, wz - 1.2), Vector3(0.5, 0.5, 0.9), 0)
			kit.box("metal_dk", Vector3(ex + 3.6, 0.55, wz - 3.0), Vector3(0.9, 0.08, 1.6), 0)
			for c in [Vector2(-0.35, -0.6), Vector2(0.35, -0.6), Vector2(-0.35, 0.6), Vector2(0.35, 0.6)]:
				kit.box("metal_dk", Vector3(ex + 3.6 + c.x, 0.26, wz - 3.0 + c.y), Vector3(0.05, 0.52, 0.05), 0)
			kit.lathe(Vector3(ex + 3.6, 0.6, wz - 3.7), along, [[0.42, 0.0, "paint_white"], [0.42, 1.4, "paint_white"], [0.2, 2.0, "paint_white"]], 12)
			for k in 3:
				var a := k * TAU / 3.0
				kit.box("dark", Vector3(ex + 3.4 + cos(a) * 0.6, 0.06, wz - 6.0 + sin(a) * 0.6), Vector3(0.11, 0.04, 1.2), 0, Basis(Vector3.UP, a))
	# the tail: the fin and rudder, the tailplane across it
	var tz := nz + L - 1.6
	kit.box("paint_white", Vector3(fx, cy + 1.25, tz), Vector3(0.14, 1.7, 1.5), 0, Basis(Vector3.RIGHT, 0.35))
	kit.box("red", Vector3(fx, cy + 1.85, tz + 0.35), Vector3(0.15, 0.55, 0.9), 0, Basis(Vector3.RIGHT, 0.35))
	kit.box("paint_white", Vector3(fx, cy + 0.42, tz + 0.2), Vector3(5.8, 0.1, 1.1), 0)
	# the gear: a nose wheel, the mains on their legs, chocks
	kit.pole("metal", Vector3(fx, cy - 0.7, nz + 1.4), Vector3(fx, 0.32, nz + 1.4), 0.05)
	kit.cyl("dark", Vector3(fx - 0.09, 0.3, nz + 1.4), 0.3, 0.3, 0.18, 12, 0, Basis(Vector3.FORWARD, PI * 0.5))
	for sx in [-1.0, 1.0]:
		kit.pole("metal", Vector3(fx + sx * 0.7, cy - 0.6, nz + 5.4), Vector3(fx + sx * 1.6, 0.42, nz + 5.4), 0.07)
		kit.cyl("dark", Vector3(fx + sx * 1.6 - 0.12, 0.42, nz + 5.4), 0.42, 0.42, 0.24, 14, 0, Basis(Vector3.FORWARD, PI * 0.5))
		kit.box("ochre", Vector3(fx + sx * 1.6, 0.1, nz + 4.85), Vector3(0.3, 0.2, 0.2), 0)
		kit.box("ochre", Vector3(fx + sx * 1.6, 0.1, nz + 5.95), Vector3(0.3, 0.2, 0.2), 0)
	kit.solid_box(AABB(Vector3(fx - 1.0, 0.6, nz + 0.3), Vector3(2.0, 1.9, L - 1.0)))
	kit.solid_box(AABB(Vector3(fx - 3.2, wy - 0.9, wz - 1.8), Vector3(1.0, 0.9, 2.5)))
	kit.solid_box(AABB(Vector3(fx + 2.2, wy - 0.9, wz - 1.8), Vector3(1.0, 0.9, 2.5)))
	# a ladder up to the cargo door
	for s2 in [-0.25, 0.25]:
		kit.pole("metal", Vector3(fx - 1.9, 0.0, nz + 8.0 + s2), Vector3(fx - 1.05, cy - 0.6, nz + 8.0 + s2), 0.025)
	for k in 4:
		var t := (k + 0.5) / 4.0
		kit.box("metal", Vector3(fx - 1.9 + 0.85 * t, (cy - 0.6) * t, nz + 8.0), Vector3(0.04, 0.03, 0.5), 0)
	# the parking bay painted round it, and lines out to the doors
	for e in [[Vector3(fx - 8.6, 0.012, nz + 6.0), Vector3(0.14, 0.01, 15.0)], [Vector3(fx + 8.6, 0.012, nz + 6.0), Vector3(0.14, 0.01, 15.0)],
			[Vector3(fx, 0.012, nz - 1.3), Vector3(17.3, 0.01, 0.14)], [Vector3(fx, 0.012, nz + 13.5), Vector3(17.3, 0.01, 0.14)]]:
		kit.box("ochre", e[0], e[1], 0)
	# round the hall: a tug, tool carts, drums on a pallet, a parts rack along the east wall, a workbench
	kit.box("ochre", Vector3(2749.5, 0.55, -318.0), Vector3(1.4, 0.9, 2.4), 2)
	kit.box("dark", Vector3(2749.5, 1.2, -318.6), Vector3(1.2, 0.5, 0.9), 0)
	for c in [Vector2(-0.7, -0.8), Vector2(0.7, -0.8), Vector2(-0.7, 0.8), Vector2(0.7, 0.8)]:
		kit.cyl("dark", Vector3(2749.5 + c.x - 0.08, 0.3, -318.0 + c.y), 0.3, 0.3, 0.16, 10, 0, Basis(Vector3.FORWARD, PI * 0.5))
	for i in 2:
		var cp := Vector3(2753.0 + i * 1.6, 0, -300.0)
		kit.box("red", cp + Vector3(0, 0.55, 0), Vector3(0.6, 0.9, 1.0), 2)
		for k in 3:
			kit.box("metal_dk", cp + Vector3(0.301, 0.3 + k * 0.28, 0), Vector3(0.01, 0.02, 0.6), 0)
	kit.box("plank_dk", Vector3(2768.5, 0.08, -299.5), Vector3(1.3, 0.16, 1.3), 1)
	for k in 4:
		kit.cyl("rust" if k % 2 == 0 else "steel_blue", Vector3(2768.2 + (k % 2) * 0.6, 0.16, -299.8 + (k / 2) * 0.6), 0.28, 0.28, 0.88, 10, 1)
	for k in 4:
		var rz := -332.0 + k * 3.2
		kit.box("metal_dk", Vector3(2775.6, 1.0, rz), Vector3(0.6, 2.0, 2.8), 2)
		for sh in 3:
			kit.box("metal", Vector3(2775.4, 0.35 + sh * 0.65, rz), Vector3(0.5, 0.04, 2.7), 0)
			kit.box("tin" if (k + sh) % 2 == 0 else "army", Vector3(2775.35, 0.5 + sh * 0.65, rz + sin(k * 3.0 + sh) * 0.6), Vector3(0.35, 0.25, 0.6), 0)
	kit.box("plank_dk", Vector3(2745.0, 0.88, -330.0), Vector3(0.8, 0.07, 2.4), 2)
	for c in [Vector2(-0.35, -1.1), Vector2(0.35, -1.1), Vector2(-0.35, 1.1), Vector2(0.35, 1.1)]:
		kit.box("plank_dk", Vector3(2745.0 + c.x, 0.44, -330.0 + c.y), Vector3(0.06, 0.88, 0.06), 0)
	# (build 42: "make it appear like an actual hangar") the old cell's papered walls lined in corrugated tin on
	# steel posts, steel trusses under the roof, and the south wall one great sliding door with its hazard stripe
	var hx0 := 2743.2
	var hx1 := 2776.8
	var hz0 := -337.55
	var hz1 := -292.45
	var H := 3.88
	# a poured floor over the old boards, oil-stained where the plane stands
	kit.box("concrete", Vector3((hx0 + hx1) * 0.5, 0.004, (hz0 + hz1) * 0.5), Vector3(hx1 - hx0, 0.004, hz1 - hz0), 0)
	kit.box("burnt", Vector3(fx + 2.7, 0.0075, nz + 2.4), Vector3(1.6, 0.002, 1.1), 0, Basis(Vector3.UP, 0.5))
	kit.box("burnt", Vector3(fx - 2.2, 0.0075, nz + 3.0), Vector3(0.9, 0.002, 0.7), 0, Basis(Vector3.UP, -0.3))
	for sx in [hx0, hx1]:
		var inn := 0.03 if sx == hx0 else -0.03
		kit.box("tin", Vector3(sx + inn, H * 0.5, (hz0 + hz1) * 0.5), Vector3(0.03, H, hz1 - hz0), 0)
		var zz := hz0 + 0.8
		while zz < hz1:
			kit.box("metal_dk", Vector3(sx + inn * 4.0, H * 0.5, zz), Vector3(0.14, H, 0.16), 0)
			zz += 4.5
		for k in 3:
			kit.box("metal_dk", Vector3(sx + inn * 2.0, 0.9 + k * 1.2, (hz0 + hz1) * 0.5), Vector3(0.05, 0.06, hz1 - hz0), 0)
	for seg in [[hx0, 2758.85], [2761.15, hx1]]:
		kit.box("tin", Vector3((seg[0] + seg[1]) * 0.5, H * 0.5, hz1 - 0.03), Vector3(seg[1] - seg[0], H, 0.03), 0)
	kit.box("tin", Vector3(2760.0, 3.2, hz1 - 0.03), Vector3(2.3, H - 2.5, 0.03), 0)
	# the hangar door: four leaves on a track, ribbed, a stripe along the foot
	for k in 4:
		var dx := hx0 + (k + 0.5) * (hx1 - hx0) / 4.0
		var dw := (hx1 - hx0) / 4.0 - 0.06
		kit.box("door_steel", Vector3(dx, H * 0.47, hz0 + 0.04 + (k % 2) * 0.1), Vector3(dw, H * 0.94, 0.06), 0)
		for r in 6:
			kit.box("door_rib", Vector3(dx - dw * 0.5 + (r + 0.5) * dw / 6.0, H * 0.47, hz0 + 0.09 + (k % 2) * 0.1), Vector3(0.08, H * 0.92, 0.04), 0)
		for s in 8:
			kit.box("dark" if s % 2 == 0 else "ochre", Vector3(dx - dw * 0.5 + (s + 0.5) * dw / 8.0, 0.2, hz0 + 0.12 + (k % 2) * 0.1), Vector3(dw / 8.0, 0.32, 0.02), 0)
	kit.box("metal_dk", Vector3((hx0 + hx1) * 0.5, H - 0.12, hz0 + 0.25), Vector3(hx1 - hx0, 0.2, 0.25), 0)
	# the roof trusses and purlins
	var tzz := hz0 + 2.0
	while tzz < hz1:
		kit.box("metal_dk", Vector3((hx0 + hx1) * 0.5, H - 0.2, tzz), Vector3(hx1 - hx0, 0.32, 0.16), 0)
		tzz += 4.5
	for k in 5:
		kit.box("metal_dk", Vector3(hx0 + (k + 1) * (hx1 - hx0) / 6.0, H - 0.42, (hz0 + hz1) * 0.5), Vector3(0.12, 0.14, hz1 - hz0), 0)
	# working light along the walls
	for e in [[2746.0, -330.0], [2746.0, -305.0], [2774.0, -330.0], [2774.0, -305.0]]:
		kit.lamps.append([Vector3(e[0], 3.3, e[1]), Color(1.0, 0.88, 0.7), 10.0])
		kit.box("metal_dk", Vector3(e[0], 3.55, e[1]), Vector3(0.5, 0.1, 0.3), 0)
	# the hanging lamps over the bay
	for k in 3:
		kit.lamps.append([Vector3(fx, 3.5, nz + 1.0 + k * 5.5), Color(1.0, 0.92, 0.78), 11.0])
		kit.box("metal_dk", Vector3(fx, 3.75, nz + 1.0 + k * 5.5), Vector3(0.7, 0.12, 0.4), 0)
	var n := Node3D.new()
	n.name = "Hangar2"
	kit.commit(n)
	root.add_child(n)
	n.position = Vector3(0, y, 0)
	taken.append(Rect2(Vector2(fx - 9.0, nz - 1.5), Vector2(18.0, 15.5)))
	taken.append(Rect2(Vector2(2747.5, -320.0), Vector2(4.0, 4.0)))
	taken.append(Rect2(Vector2(2752.0, -301.0), Vector2(4.0, 2.0)))
	taken.append(Rect2(Vector2(2767.0, -301.0), Vector2(2.5, 2.5)))
	taken.append(Rect2(Vector2(2774.5, -334.0), Vector2(2.5, 13.0)))
	taken.append(Rect2(Vector2(2744.0, -331.5), Vector2(2.0, 3.0)))
	# the recorder: an orange box by the tail with a blinking beacon, gone once it's in your pack
	if not Game.has("black_box") and not Game.quests.get("black_box", {}).get("done", false):
		var bp := Vector3(2762.23, y, -306.07)
		for p in Game.W.get("points", []):
			if String(p.get("id", "")) == "blackbox":
				bp = Vector3(float(p.x), y, float(p.z))
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.45, 0.32, 0.6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.4, 0.05)
		mat.roughness = 0.6
		bm.material = mat
		box.mesh = bm
		box.name = "FlightRecorder"
		root.add_child(box)
		box.position = bp + Vector3(0, 0.16, 0)
		box.rotation.y = 0.4
		var beacon := OmniLight3D.new()
		beacon.light_color = Color(1.0, 0.5, 0.15)
		beacon.light_energy = 0.8
		beacon.omni_range = 3.0
		box.add_child(beacon)
		beacon.position = Vector3(0, 0.4, 0)
		var tw := beacon.create_tween().set_loops()
		tw.tween_property(beacon, "light_energy", 0.0, 0.5)
		tw.tween_property(beacon, "light_energy", 1.2, 0.5)
		taken.append(Rect2(Vector2(bp.x, bp.z) - Vector2(1.2, 1.2), Vector2(2.4, 2.4)))
		var tm := Timer.new()
		tm.wait_time = 0.4
		tm.autostart = true
		box.add_child(tm)
		tm.timeout.connect(func():
			if Game.has("black_box"):
				box.queue_free())

func _area(parent: Node3D, r0: Rect2, kind: String, floor_y: float, doors: Array, key: String) -> Node3D:
	root = Node3D.new()
	root.name = "Furnish_" + key
	parent.add_child(root)
	space = parent.get_world_3d().direct_space_state
	rng.seed = hash(key)
	fy = floor_y
	rect = r0
	var C := {"kind": kind}
	kind_now = kind
	var K: Dictionary = KIND.get(kind, KIND.office)
	if haven >= 0:
		# (its walls have lamps of their own, and what's on them is fitted: HavenFit)
		K = K.duplicate()
		K["decor"] = ["wall_clock"] if haven % 3 == 0 else []
	# the way in: around the door, and a lane from it into the room
	for dp0 in doors:
		if true:
			var dp: Vector2 = dp0
			keep_clear.append(Rect2(dp - Vector2(2.2, 2.2), Vector2(4.4, 4.4)))
			var into := (rect.get_center() - dp).normalized()
			for k in 5:
				var c := dp + into * (1.5 + k * 1.3)
				keep_clear.append(Rect2(c - Vector2(1.0, 1.0), Vector2(2.0, 2.0)))
	# people stand where they stand: keep a little room around them
	for n in Game.region.get("npcs", []) + Game.W.get("npcs", []):
		if rect.has_point(Vector2(float(n.x), float(n.z))):
			keep_clear.append(Rect2(Vector2(float(n.x), float(n.z)) - Vector2(1.1, 1.1), Vector2(2.2, 2.2)))
	# the old map's own pictures, posters and signs: flat on a wall, under the ceiling, off the corners (build 26)
	_old_hung(parent.get_tree().current_scene if parent.get_tree() else parent)
	# signs and posters on the walls stay readable: nothing stands in front of them
	_find_signs(parent.get_tree().current_scene if parent.get_tree() else parent, floor_y)
	if hangar:
		_hangar()
	# (build 109) what the room's for: its bar, its cells, its benches (cell_fit.gd), before the loose furniture
	elif not cell.is_empty():
		fitted = CellFit.fit(self, cell)
	# (build 111) and Haven 12's (haven_fit.gd)
	elif haven >= 0 and not "--oldhaven" in OS.get_cmdline_user_args():
		fitted = HavenFit.suit(self, haven, rect, doors[0], floor_y)
	# where you can walk in the bare room (build 23): checked again once it's furnished, so nothing cuts off a doorway
	# (build 32) the old map's own loose pieces standing in each other (a stack of crates through a bookcase, two
	# shelves in one spot): the smaller of the two is taken away, its solid with it
	var u0 := untangled.size()
	_untangle(parent.get_tree().current_scene if parent.get_tree() else parent)
	# (build 35) the old map's boxes standing in this room (not its walls: a piece goes against those)
	room_solids.clear()
	for s in Game.region.get("solids", []):
		if float(s[4]) <= -900.0 or float(s[5]) < floor_y + 0.2 or float(s[4]) > floor_y + 2.5:
			continue
		var sr := Rect2(float(s[0]), float(s[2]), float(s[1]) - float(s[0]), float(s[3]) - float(s[2]))
		if not sr.intersects(rect.grow(0.5)):
			continue
		# a wall: long and thin, or reaching the ceiling
		if (maxf(sr.size.x, sr.size.y) > 3.0 and minf(sr.size.x, sr.size.y) < 0.5) or float(s[5]) > floor_y + 2.6:
			continue
		room_solids.append([sr.get_center(), sr.size * 0.5, 0.0, float(s[4]), float(s[5]), null, ""])
	if untangled.size() > u0:
		audit.append("%s: %d of the old pieces standing in others taken away (%s)" % [key, untangled.size() - u0, str(untangled.slice(u0))])
	var t0 := Time.get_ticks_usec()
	_walk0(doors)
	var t_grid := Time.get_ticks_usec() - t0
	_walls(K)
	if String(C.get("kind", "")) in ["storage", "workshop", "store"] and not hangar and fitted == null:
		_aisles(K, String(C.get("kind", "")))
	if fitted == null:
		_tables(K)
	if not no_lights or kind in ["storage", "workshop"]:
		_junk(String(C.get("kind", "")))
	var lost0 := _lost(_furnished()) if wg.has("r0") else -1.0
	_unblock()
	var lost1 := _lost(_furnished()) if wg.has("r0") else -1.0
	audit.append("%s %s @%s: grid %s, %.1f ms; %d pieces; cut off %.2f m2 -> %.2f m2; took out %s; doorway cells %d; %s" % [key, kind, str(rect.get_center().round()),
		("%dx%d" % [wg.nx, wg.nz]) if wg.has("nx") else "none", t_grid / 1000.0, pieces.size(), lost0, lost1, str(removed), int(wg.get("throats", 0)), String(wg.get("stat", "")) + " " + str(dropped)])
	worst = maxf(worst, lost1)
	# (build 35) anything standing in anything else (the old boxes included)
	var clash: Array = []
	var live: Array = obbs.filter(func(o): return is_instance_valid(o[5]))
	for i in live.size():
		for j in range(i + 1, live.size()):
			var a: Array = live[i]
			var b: Array = live[j]
			if obb_hit(_shrunk(a), _shrunk(b)) and not ((String(a[6]) in TUCK and String(b[6]) in TABLES) or (String(b[6]) in TUCK and String(a[6]) in TABLES)):
				clash.append("%s/%s" % [a[6], b[6]])
		for s in room_solids:
			if obb_hit(_shrunk(live[i]), s):
				clash.append("%s/old box" % live[i][6])
	clashes += clash.size()
	if not clash.is_empty():
		audit.append("%s: standing in each other: %s" % [key, str(clash)])
	if wg.has("r0"):
		rooms_checked += 1
	_decor(K)
	if OS.get_cmdline_user_args().has("--hungdbg"):
		print("DECOR ", key, " ", why)
	if haven < 0:
		_ceiling(K)
	why = {}
	return root

# (build 26) a picture, poster or sign of the old map's, hung half off a corner, over a doorway or up through the ceiling:
# slid along its wall to the nearest place it hangs whole (or down, under the ceiling), or taken down if there's none
static var hung_fixed := {}
func _old_hung(top: Node) -> void:
	if top == null or space == null:
		return
	for c in top.find_children("s_*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.is_inside_tree() or not mi.visible or mi.get_meta("hung_ok", false):
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var thin := minf(ab.size.x, ab.size.z)
		var wide := maxf(ab.size.x, ab.size.z)
		if OS.get_cmdline_user_args().has("--hungdbg") and rect.grow(0.4).has_point(Vector2(ab.get_center().x, ab.get_center().z)) and ab.position.y > fy + 0.5:
			print("HUNG? ", mi.name, " ", ab)
		if thin > 0.09 or wide < 0.2 or wide > 6.5 or ab.size.y < 0.15 or ab.size.y > 1.5 or ab.position.y < fy + 0.5 or ab.end.y > fy + 4.5:
			continue
		var r := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)
		if not rect.grow(0.4).intersects(r):
			continue
		mi.set_meta("hung_ok", true)
		var ax := Vector3(1, 0, 0) if ab.size.x < ab.size.z else Vector3(0, 0, 1)
		var t3 := Vector3(0, 0, 1) if ab.size.x < ab.size.z else Vector3(1, 0, 0)
		var cc := ab.get_center()
		# which way is the wall: the nearer hit behind it
		var back := Vector3.ZERO
		var bd := 9.0
		for sg in [-1.0, 1.0]:
			var hh := space.intersect_ray(PhysicsRayQueryParameters3D.create(cc, cc + ax * sg * 0.4, 1))
			if not hh.is_empty() and (hh.position - cc).length() < bd:
				bd = (hh.position - cc).length()
				back = ax * sg
		if back == Vector3.ZERO:
			continue
		var front := -back
		var hw := wide * 0.5
		var hh2 := ab.size.y * 0.5
		var best = null
		var moves: Array = [0.0]
		for k in range(1, 13):
			moves.append(k * 0.1)
			moves.append(-k * 0.1)
		# under the ceiling first
		var dy := 0.0
		var ceil_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cc + front * 0.12 + Vector3.DOWN * hh2, cc + front * 0.12 + Vector3.UP * 4.0, 1))
		if not ceil_hit.is_empty() and float(ceil_hit.position.y) < ab.end.y + 0.04:
			dy = float(ceil_hit.position.y) - 0.06 - ab.end.y
		if ab.position.y + dy < fy + 0.6:
			dy = fy + 0.6 - ab.position.y
		for mv in moves:
			var c2: Vector3 = cc + t3 * float(mv) + Vector3.UP * dy
			if _flat_behind(c2, front, t3, hw, hh2, thin):
				best = c2
				break
		if best == null:
			mi.visible = false
			hung_fixed[str(mi.get_instance_id())] = "taken down"
		elif (best as Vector3).distance_to(cc) > 0.01:
			mi.global_position += (best as Vector3) - cc
			hung_fixed[str(mi.get_instance_id())] = "moved %.2f m" % (best as Vector3).distance_to(cc)

func _flat_behind(c: Vector3, front: Vector3, t3: Vector3, hw: float, hh: float, thin: float) -> bool:
	var depth := -1.0
	for u in [-hw, 0.0, hw]:
		for v in [-hh, 0.0, hh]:
			var o := c + t3 * float(u) * 0.97 + Vector3.UP * float(v) * 0.95 + front * 0.4
			var hk := space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - front * 0.9, 1))
			if hk.is_empty() or (hk.normal as Vector3).dot(front) < 0.95:
				return false
			var d := (o - (hk.position as Vector3)).dot(front)
			if depth < 0.0:
				depth = d
			elif absf(d - depth) > 0.03:
				return false
	# and its back not far off the wall either (0.4 out, its thickness, a few cm)
	return depth < 0.4 + thin + 0.08

var signs: Array = []   # Rect2 on the floor in front of each sign
func _find_signs(top: Node, floor_y: float) -> void:
	if top == null:
		return
	for c in top.find_children("s_*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.is_inside_tree():
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var thin := minf(ab.size.x, ab.size.z)
		var wide := maxf(ab.size.x, ab.size.z)
		if thin > 0.08 or wide < 0.3 or ab.size.y < 0.15 or ab.position.y > floor_y + 2.8 or ab.end.y < floor_y + 0.5:
			continue
		var r := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z).grow(0.15)
		if not rect.grow(0.6).intersects(r):
			continue
		var g := r.grow_individual(1.1 if ab.size.x <= ab.size.z else 0.0, 1.1 if ab.size.x > ab.size.z else 0.0, 1.1 if ab.size.x <= ab.size.z else 0.0, 1.1 if ab.size.x > ab.size.z else 0.0)
		keep_clear.append(g)
		signs.append(g)
		# (build 41: "signs being covered by lockers") an old piece standing in front of it, taller than a table, is
		# taken away
		for c2 in top.find_children("*", "MeshInstance3D", true, false):
			var o2 := c2 as MeshInstance3D
			var nm2 := String(o2.name)
			if o2 == mi or not (nm2.begins_with("s_") or nm2.begins_with("b_")) or not o2.visible or not o2.is_inside_tree():
				continue
			var ob: AABB = o2.global_transform * o2.get_aabb()
			if ob.size.y < 0.9 or ob.size.y > 2.6 or ob.size.x > 2.6 or ob.size.z > 2.6 or absf(ob.position.y - floor_y) > 0.4:
				continue
			if not g.intersects(Rect2(ob.position.x, ob.position.z, ob.size.x, ob.size.z).grow(-0.05)) or ob.end.y < ab.position.y + 0.1:
				continue
			_drop_old(o2, ob)
			untangled.append(nm2 + " (before a sign)")

# ---------------------------------------------------------------- placement checks
func _footprint(id: String, pos: Vector2, yaw: float, pad := 0.05) -> Rect2:
	# (build 35) the box round the piece as it really stands: turned however it's turned, and where its model
	# actually is about its origin (a bookcase whose origin is its back edge stood half a metre out of its footprint,
	# so a table could be put through it)
	var o := _obb(id, pos, yaw, pad)
	var c: Vector2 = o[0]
	var ex := absf((o[1] as Vector2).x * cos(yaw)) + absf((o[1] as Vector2).y * sin(yaw))
	var ez := absf((o[1] as Vector2).x * sin(yaw)) + absf((o[1] as Vector2).y * cos(yaw))
	return Rect2(c - Vector2(ex, ez), Vector2(ex, ez) * 2.0)

# [centre, half size, yaw, bottom, top] of a piece's own turned box on the floor plan
func _obb(id: String, pos: Vector2, yaw: float, pad := 0.0, y := 0.0) -> Array:
	var ab := Furniture.aabb(id)
	var lc := Vector2(ab.get_center().x, ab.get_center().z)
	return [pos + lc.rotated(-yaw), Vector2(ab.size.x * 0.5 + pad, ab.size.z * 0.5 + pad), yaw, y + ab.position.y, y + ab.end.y]

# whether two turned boxes overlap on the floor plan (and in height)
static func obb_hit(a: Array, b: Array) -> bool:
	if float(a[4]) <= float(b[3]) + 0.02 or float(b[4]) <= float(a[3]) + 0.02:
		return false
	var axes := [Vector2(1, 0).rotated(-float(a[2])), Vector2(0, 1).rotated(-float(a[2])), Vector2(1, 0).rotated(-float(b[2])), Vector2(0, 1).rotated(-float(b[2]))]
	var d: Vector2 = (b[0] as Vector2) - (a[0] as Vector2)
	for ax in axes:
		var ra := absf((a[1] as Vector2).x * axes[0].dot(ax)) + absf((a[1] as Vector2).y * axes[1].dot(ax))
		var rb := absf((b[1] as Vector2).x * axes[2].dot(ax)) + absf((b[1] as Vector2).y * axes[3].dot(ax))
		if absf(d.dot(ax)) >= ra + rb:
			return false
	return true

var obbs: Array = []        # the turned boxes of everything placed, with the node they belong to last
var room_solids: Array = [] # the old map's boxes in this room, as turned boxes (turned by nothing)
const TUCK := ["SchoolChair_01", "GreenChair_01", "modern_bar_stool"]
const TABLES := ["WoodenTable_01", "WoodenTable_02", "CoffeeTable_01", "modern_desk"]   # chairs whose seat goes in under a table
var overlaps_refused := 0
static var clashes := 0
func _shrunk(o: Array) -> Array:
	return [o[0], (o[1] as Vector2) - Vector2(0.05, 0.05), o[2], float(o[3]) + 0.05, o[4], o[5], o[6]]

static var why := {}
func _no(k: String) -> bool:
	why[k] = int(why.get(k, 0)) + 1
	return false

func _free(id: String, pos: Vector2, yaw: float, y: float, clear := true) -> bool:
	var fp := _footprint(id, pos, yaw)
	if not rect.encloses(fp):
		return _no("outside")
	# (build 35) against every piece already standing, as each really stands: a chair's seat may go in under a
	# table, but an ottoman or an armchair doesn't go into a dresser
	var me := _obb(id, pos, yaw, 0.03, y)
	for o in ([] if OS.get_cmdline_user_args().has("--oldfurn") else obbs):
		if obb_hit(me, o):
			if clear == false and id in TUCK and float(o[4]) > y + 0.6 and float(o[4]) < y + 0.95 and String(o[6]) in Furnish.TABLES:
				continue
			overlaps_refused += 1
			return _no("taken")
	# and against the old map's own boxes: a table of the old map's, a counter, a stack of crates
	var mine := _obb(id, pos, yaw, -0.04, y + 0.08)
	for s in ([] if OS.get_cmdline_user_args().has("--oldfurn") else room_solids):
		if obb_hit(mine, s):
			overlaps_refused += 1
			return _no("solid")
	if clear:
		for r in keep_clear:
			if (r as Rect2).intersects(fp):
				return _no("clear")
	for r in throats:
		if (r as Rect2).intersects(fp):
			return _no("doorway")
	# the walls, counters and bits of old furniture already standing in the room
	var ab := Furniture.aabb(id)
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(fp.size.x - 0.12, maxf(0.1, ab.size.y - 0.15), fp.size.y - 0.12)
	q.shape = bs
	q.transform = Transform3D(Basis(), Vector3(pos.x, y + 0.1 + bs.size.y * 0.5, pos.y))
	q.collision_mask = 1
	var hit := space.intersect_shape(q, 1)
	if not hit.is_empty():
		return _no("solid")
	return true

func _put(id: String, pos: Vector2, yaw: float, y: float, lit := false) -> Node3D:
	var n := Furniture.make(id, lit and lights < 3 and not no_lights)
	if lit and Furniture.LIGHTS.has(id) and lights < 3:
		lights += 1
	root.add_child(n)
	n.global_position = Vector3(pos.x, y, pos.y)
	n.rotation.y = yaw
	taken.append(_footprint(id, pos, yaw, 0.0))
	obbs.append(_obb(id, pos, yaw, 0.0, y) + [n, id])
	# what's tall enough to hide a picture behind it (build 26)
	if y + Furniture.aabb(id).end.y > fy + 1.15:
		tall.append(_footprint(id, pos, yaw, 0.0))
	# a solid piece standing on the floor is something you'd have to walk round
	if y < fy + 0.3 and bool(Furniture.CAT.get(id, ["", "", false])[2]):
		var sq := absf(sin(yaw * 2.0)) > 0.2
		pieces.append([n, _footprint(id, pos, yaw, 0.12 if sq else 0.0), id])
	if nav_key != "" and TownLife.inst:
		TownLife.inst.add_piece(nav_key, id, n)
	return n

# small things on a piece of furniture: on its top, or (shelving) on its shelves, each one set down on a real
# surface of the model (Furniture.surfaces) and only where it's supported all the way under it
func _on_top(host: String, at: Vector2, yaw: float, y: float, K: Dictionary, n: int, shelves := false) -> void:
	if host in Furniture.SEATS:
		return
	var ab := Furniture.aabb(host)
	var placed: Array = []
	for i in n:
		var id: String = K.clutter[rng.randi() % K.clutter.size()]
		var cab := Furniture.aabb(id)
		if cab.size.x > ab.size.x * 0.7 or cab.size.z > ab.size.z * 0.9:
			continue
		var lv := Furniture.levels(host, cab.size.y)
		if not shelves:
			lv = lv.slice(lv.size() - 1) if not lv.is_empty() else lv
		elif not lv.is_empty() and float(lv[lv.size() - 1]) > 1.9:
			lv.pop_back()   # nothing up on top of a tall bookcase where nobody can reach it
		if lv.is_empty():
			continue
		var level: float = lv[rng.randi() % lv.size()]
		for attempt in 6:
			var lp := Vector2(rng.randf_range(ab.position.x + cab.size.x * 0.6, ab.end.x - cab.size.x * 0.6),
				rng.randf_range(ab.position.z + cab.size.z * 0.6, ab.end.z - cab.size.z * 0.6))
			var r := maxf(cab.size.x, cab.size.z) * 0.42
			var ok := true
			for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
				if absf(Furniture.surface_at(host, lp + o, level + 0.01) - level) > 0.025:
					ok = false
					break
			for q in placed:
				if (q as Vector2).distance_to(lp) < r + 0.08:
					ok = false
			if not ok:
				continue
			placed.append(lp)
			var w := lp.rotated(-yaw)
			# now and then it's not an ornament but something worth taking, and it belongs to somebody
			if Game.area == "cells" and STEALABLE.has(kind_now) and stolen_n < 4 and rng.randf() < 0.3 and Game.main and Game.main.objects:
				var pool: Array = STEALABLE[kind_now].filter(func(x): return Game.DB.items.has(x))
				if not pool.is_empty():
					var item: String = pool[rng.randi() % pool.size()]
					var qty := 1
					if item.begins_with("ammo") or item == "shells":
						qty = rng.randi_range(6, 14)
					var pid := "fs_%s_%d" % [root.name, stolen_n]
					stolen_n += 1
					Game.main.objects.add_pickup_now({"id": pid, "item": item, "qty": qty, "x": at.x + w.x, "z": at.y + w.y, "y": y + level, "owned": "town"})
					break
			var c := Furniture.make(id, false)
			root.add_child(c)
			c.global_position = Vector3(at.x + w.x, y + level - cab.position.y + 0.002, at.y + w.y)
			c.rotation.y = rng.randf() * TAU
			break

# ---------------------------------------------------------------- big pieces against the walls
func _walls(K: Dictionary) -> void:
	var sides := [[Vector2(rect.position.x, rect.position.y), Vector2(rect.end.x, rect.position.y), Vector2(0, 1)],
		[Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.end.y), Vector2(-1, 0)],
		[Vector2(rect.end.x, rect.end.y), Vector2(rect.position.x, rect.end.y), Vector2(0, -1)],
		[Vector2(rect.position.x, rect.end.y), Vector2(rect.position.x, rect.position.y), Vector2(1, 0)]]
	for s in sides:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var nrm: Vector2 = s[2]
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var t := rng.randf_range(0.6, 2.0)
		var last := ""
		# a real room has a few pieces along a wall, not a showroom's worth
		var cap := maxi(1, int(L / (4.5 if no_lights else 3.2)))
		while t < L - 0.5 and cap > 0:
			var id: String = K.wall[rng.randi() % K.wall.size()]
			if id == last:
				id = K.wall[rng.randi() % K.wall.size()]
			var ab := Furniture.aabb(id)
			# the piece's front (+Z) faces into the room
			var yaw := atan2(nrm.x, nrm.y)
			var along := ab.size.x
			var pos := a + dir * (t + along * 0.5) + nrm * (ab.size.z * 0.5 + 0.09)
			if _free(id, pos, yaw, fy) and _backed(pos, nrm, dir, ab):
				_put(id, pos, yaw, fy)
				if ab.end.y < 1.3 and ab.size.x > 0.5:
					_on_top(id, pos, yaw, fy, K, rng.randi_range(0, 2))
				elif id in ["Shelf_01", "modern_bookshelf", "modern_sideboard", "ClassicConsole_01"]:
					_on_top(id, pos, yaw, fy, K, rng.randi_range(1, 2), true)
				last = id
				cap -= 1
				t += along + (rng.randf_range(1.2, 3.2) if no_lights else rng.randf_range(0.5, 1.8))
			else:
				t += 0.5

# (build 27) a piece set along a wall really stands against one (both its back corners find the wall right behind
# them, not an alcove or a doorway's gap), and anything taller than a sideboard keeps out of the windows
func _backed(pos: Vector2, nrm: Vector2, dir: Vector2, ab: AABB) -> bool:
	if space == null:
		return true
	var n3 := Vector3(nrm.x, 0, nrm.y)
	for u in [-0.42, 0.42]:
		var c := pos + dir * ab.size.x * float(u)
		var from := Vector3(c.x, fy + 0.9, c.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - n3 * (ab.size.z * 0.5 + 0.45), 1))
		if hit.is_empty() or Vector2(hit.normal.x, hit.normal.z).dot(nrm) < 0.8:
			why["wall: not backed"] = int(why.get("wall: not backed", 0)) + 1
			return false
	if ab.end.y > 1.05:
		_find_wall_meshes()
		var back := pos - nrm * (ab.size.z * 0.5 + 0.1)
		var half := Vector3(absf(dir.x), 0, absf(dir.y)) * ab.size.x * 0.5 + Vector3(absf(nrm.x), 0, absf(nrm.y)) * 0.25
		var me := AABB(Vector3(back.x, fy + 0.5, back.y) - half, half * 2.0 + Vector3(0, ab.end.y - 0.5, 0))
		for wm in wall_meshes:
			var w := wm as AABB
			# a window: thin, up off the floor, across part of the wall
			if w.size != Vector3.ZERO and w.position.y > fy + 0.5 and minf(w.size.x, w.size.z) < 0.25 and w.intersects(me):
				why["wall: window"] = int(why.get("wall: window", 0)) + 1
				return false
	return true

func _find_wall_meshes() -> void:
	if not wall_meshes.is_empty() or root == null or root.get_tree() == null:
		return
	wall_meshes.append(AABB())
	for mc in root.get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
		var mm := mc as MeshInstance3D
		if not mm.is_inside_tree() or not mm.visible or root.is_ancestor_of(mm) or mm.mesh == null:
			continue
		var mab: AABB = mm.global_transform * mm.get_aabb()
		if (mab.size.x > 1.0 and mab.size.z > 1.0 and (mab.size.x > 4.0 or mab.size.z > 4.0)) or mab.size.y > 3.0 or mab.end.y < fy + 0.8 or mab.position.y > fy + 3.0:
			continue
		if not rect.grow(0.6).intersects(Rect2(mab.position.x, mab.position.z, mab.size.x, mab.size.z)):
			continue
		wall_meshes.append(mab)
	# (build 37: "pictures are being hidden": a painting hung half behind a window, the window being one piece of a
	# long merged wall the box test above leaves out.) The triangles of everything standing out from the walls round
	# the room, for the picture's own footprint to be tested against
	for mc in root.get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
		var mm := mc as MeshInstance3D
		if not mm.is_inside_tree() or not mm.visible or root.is_ancestor_of(mm) or mm.mesh == null:
			continue
		var mab: AABB = mm.global_transform * mm.get_aabb()
		if mab.end.y < fy + 0.5 or mab.position.y > fy + 3.4 or not rect.grow(0.6).intersects(Rect2(mab.position.x, mab.position.z, mab.size.x, mab.size.z)):
			continue
		var fc := mm.mesh.get_faces()
		var xf := mm.global_transform
		var inner := rect.grow(-0.7)
		var outer := rect.grow(0.4)
		for i in range(0, fc.size(), 3):
			var a: Vector3 = xf * fc[i]
			var b: Vector3 = xf * fc[i + 1]
			var c: Vector3 = xf * fc[i + 2]
			var lo := a.min(b).min(c)
			var hi := a.max(b).max(c)
			if hi.y < fy + 0.5 or lo.y > fy + 3.4:
				continue
			var tr := Rect2(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z).grow(0.001)
			# near a wall: inside the room's outline grown a little, not wholly in its middle
			if not outer.intersects(tr) or inner.encloses(tr):
				continue
			wall_tris.append(a)
			wall_tris.append(b)
			wall_tris.append(c)

# ---------------------------------------------------------------- storerooms: rows of shelving with crates between
func _aisles(K: Dictionary, kind: String) -> void:
	var rows := 2 if rect.size.x > 14.0 else 1
	for r in rows:
		var x := rect.position.x + rect.size.x * (r + 1) / (rows + 1)
		var z := rect.position.y + 2.2
		while z < rect.end.y - 2.2:
			var id: String = ["Shelf_01", "k:s_box-large", "Shelf_01", "k:q_Barrel"][rng.randi() % 4] if kind == "storage" else ["Shelf_01", "modern_sideboard", "k:s_box-large"][rng.randi() % 3]
			var yaw := PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5
			var p := Vector2(x + rng.randf_range(-0.2, 0.2), z)
			if _free(id, p, yaw, fy):
				_put(id, p, yaw, fy)
				if id == "Shelf_01":
					_on_top(id, p, yaw, fy, K, 3, true)
			z += Furniture.aabb(id).size.x + rng.randf_range(0.1, 0.6)

# ---------------------------------------------------------------- the bits on the floor that tell you nobody sweeps
func _junk(kind: String) -> void:
	var pool := ["k:q_TrashBag_1", "k:q_CinderBlock", "k:g_debris-wood", "k:q_TrashBag_2"]
	if kind in ["storage", "workshop"]:
		pool += ["k:q_Pipes", "k:g_shovel-dirt", "k:q_Pallet_Broken", "k:s_barrel-open"]
	var n := 2 + rng.randi() % 3
	var tries := 0
	while n > 0 and tries < 40:
		tries += 1
		var id: String = pool[rng.randi() % pool.size()]
		# mostly in corners and along the walls
		var cx: float = [rect.position.x + 0.6, rect.end.x - 0.6][rng.randi() % 2] if rng.randf() < 0.7 else rng.randf_range(rect.position.x + 1, rect.end.x - 1)
		var cz: float = rng.randf_range(rect.position.y + 0.6, rect.end.y - 0.6)
		var yaw := rng.randf() * TAU
		if _free(id, Vector2(cx, cz), yaw, fy):
			_put(id, Vector2(cx, cz), yaw, fy)
			n -= 1

# ---------------------------------------------------------------- the way through (build 23)
# A chair pulled out into a doorway, a sideboard across the gap to the next room: the bare room is mapped on a grid of
# spots a body fits (the walls and anything already standing there, from the physics), and once the furniture is in,
# every spot you could reach from the door before must still be reachable, round the furniture. Whatever cuts a
# stretch of floor off is taken out again, with what was standing on it.
const GC := 0.2
var pieces: Array = []    # [node, footprint Rect2, id] of every solid piece on the floor
var wg := {}              # the walk grid: origin, nx, nz, free (bare room), seeds
func _walk0(doors: Array) -> void:
	wg = {}
	if space == null:
		return
	var g := rect.grow(1.0)
	var nx := int(ceil(g.size.x / GC))
	var nz := int(ceil(g.size.y / GC))
	if nx * nz > 60000:
		return
	var free := PackedByteArray()     # nothing in the way
	free.resize(nx * nz)
	var free_w := PackedByteArray()   # no wall in the way (the old map's own chairs and crates don't count)
	free_w.resize(nx * nz)
	var props := {}                   # the old map's loose pieces (chair-sized solids) met on the way
	var by_prop := {}                 # cell -> the loose pieces that are all that's in it
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.64, 1.15, 0.64)
	q.shape = bs
	q.collision_mask = 1
	for i in nx:
		for j in nz:
			var c := g.position + Vector2(i + 0.5, j + 0.5) * GC
			q.transform = Transform3D(Basis(), Vector3(c.x, fy + 0.4 + 0.575, c.y))
			# walls and fixtures only: people standing about (in a doorway, say) aren't part of the room
			var wall := false
			var mine: Array = []
			for h in space.intersect_shape(q, 6):
				# nor are its doors (build 26), which swing out of the way
				if h.collider is CharacterBody3D or h.collider is RigidBody3D or h.collider is AnimatableBody3D:
					continue
				var pk := _prop_key(h)
				if pk == "":
					wall = true
					break
				if not props.has(pk):
					props[pk] = h
				mine.append(pk)
			var k := i * nz + j
			free_w[k] = 0 if wall else 1
			free[k] = 1 if (not wall and mine.is_empty()) else 0
			if not wall and not mine.is_empty():
				by_prop[k] = mine
	# (build 109) the fittings are in no physics yet (they went in this frame): marked by hand
	for fr: Rect2 in fixed:
		var gr := fr.grow(0.3)
		for i in range(maxi(0, int((gr.position.x - g.position.x) / GC)), mini(nx, int(ceil((gr.end.x - g.position.x) / GC)))):
			for j in range(maxi(0, int((gr.position.y - g.position.y) / GC)), mini(nz, int(ceil((gr.end.y - g.position.y) / GC)))):
				if gr.has_point(g.position + Vector2(i + 0.5, j + 0.5) * GC):
					free_w[i * nz + j] = 0
	wg = {"o": g.position, "nx": nx, "nz": nz, "free": free_w}
	wg["seeds"] = _seeds(free_w, doors)
	# the doorways, found from the walls alone; any of the old map's loose pieces standing in one is taken away
	# (build 23: the clinic's armchair stood square in the door to its back room)
	var rw := _reach(free_w, wg.seeds)
	_throats(free_w, rw)
	var gone := {}
	for pk in props:
		var fp := _prop_rect(props[pk])
		for tr in throats:
			if (tr as Rect2).intersects(fp):
				if _drop_prop(props[pk]):
					gone[pk] = true
				break
	for k in by_prop:
		var all_gone := true
		for pk in by_prop[k]:
			if not gone.has(pk):
				all_gone = false
		if all_gone:
			free[k] = 1
	wg.free = free
	wg.seeds = _seeds(free, doors)
	wg["props_gone"] = gone.size()
	var r0 := _reach(free, wg.seeds)
	# a room you can't get into from its edges (sealed, or a cell whose door is a teleport): from its biggest open patch
	var inside := 0
	for k in r0.size():
		if r0[k] == 1 and _in_room(k):
			inside += 1
	if inside < 6:
		var best: Array = []
		var seen := PackedByteArray()
		seen.resize(nx * nz)
		for k in nx * nz:
			if free[k] == 1 and seen[k] == 0 and _in_room(k):
				var comp := _reach(free, [k])
				var cs: Array = []
				for m in comp.size():
					if comp[m] == 1:
						seen[m] = 1
						cs.append(m)
				if cs.size() > best.size():
					best = cs
		if best.is_empty():
			wg = {}
			return
		wg.seeds = [best[0]]
		r0 = _reach(free, wg.seeds)
	wg["r0"] = r0
	var nf := 0
	var nr := 0
	for k in r0.size():
		nf += free[k]
		nr += 1 if r0[k] == 1 and _in_room(k) else 0
	wg["stat"] = "free %d reach-in %d seeds %d, old pieces out of doorways %d" % [nf, nr, wg.seeds.size(), int(wg.props_gone)]

func _seeds(free: PackedByteArray, doors: Array) -> Array:
	var nx: int = wg.nx
	var nz: int = wg.nz
	var seeds: Array = []
	for i in nx:
		for j in nz:
			var c: Vector2 = wg.o + Vector2(i + 0.5, j + 0.5) * GC
			if free[i * nz + j] == 1 and not rect.grow(-0.05).has_point(c):
				seeds.append(i * nz + j)
	for dp in doors:
		var i := int(((dp as Vector2).x - wg.o.x) / GC)
		var j := int(((dp as Vector2).y - wg.o.y) / GC)
		if i >= 0 and j >= 0 and i < nx and j < nz and free[i * nz + j] == 1:
			seeds.append(i * nz + j)
	return seeds

# one of the old map's loose pieces (a chair, a crate, a barrel: a solid no bigger than furniture, standing on the
# floor, one of many boxes in the map's collision): "" for a wall or anything else
var untangled: Array = []
func _untangle(top: Node) -> void:
	if top == null:
		return
	var box: Array = []
	for c in top.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var nm := String(mi.name)
		if not (nm.begins_with("s_") or nm.begins_with("b_")) or not mi.visible or not mi.is_inside_tree():
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var cc := ab.get_center()
		# loose furniture-sized pieces standing on this floor, in this room
		if not rect.has_point(Vector2(cc.x, cc.z)) or absf(ab.position.y - fy) > 0.5 or ab.size.y > 2.6 or ab.size.x > 2.6 or ab.size.z > 2.6:
			continue
		if ab.size.x * ab.size.z < 0.04:
			continue
		box.append([mi, ab])
	box.sort_custom(func(a, b): return (a[1] as AABB).get_volume() > (b[1] as AABB).get_volume())
	var kept: Array = []
	for e in box:
		var ab: AABB = e[1]
		var hit := false
		for k in kept:
			var kb: AABB = k[1]
			var ix := minf(ab.end.x, kb.end.x) - maxf(ab.position.x, kb.position.x)
			var iz := minf(ab.end.z, kb.end.z) - maxf(ab.position.z, kb.position.z)
			var iy := minf(ab.end.y, kb.end.y) - maxf(ab.position.y, kb.position.y)
			if ix > 0.08 and iz > 0.08 and iy > 0.2 and ix * iz > 0.3 * minf(ab.size.x * ab.size.z, kb.size.x * kb.size.z):
				hit = true
				break
		if not hit:
			kept.append(e)
			continue
		var mi: MeshInstance3D = e[0]
		_drop_old(mi, ab)

# (a piece of the old map's taken away: hidden, and its solid with it)
func _drop_old(mi: MeshInstance3D, ab: AABB) -> void:
	mi.visible = false
	untangled.append(String(mi.name))
	# its solid: a box shape standing where it stood
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = ab.size * 0.6
	q.shape = bs
	q.transform = Transform3D(Basis(), ab.get_center())
	q.collision_mask = 1
	for h in space.intersect_shape(q, 8):
		var co := h.collider as CollisionObject3D
		if co == null or not (co is StaticBody3D):
			continue
		var ow := co.shape_owner_get_owner(co.shape_find_owner(int(h.shape))) as CollisionShape3D
		if ow == null or not (ow.shape is BoxShape3D):
			continue
		var sz: Vector3 = (ow.shape as BoxShape3D).size
		if ab.grow(0.1).has_point(ow.global_position) and sz.x < ab.size.x + 0.3 and sz.z < ab.size.z + 0.3 and sz.y < ab.size.y + 0.3:
			ow.set_deferred("disabled", true)

func _prop_key(h: Dictionary) -> String:
	var co := h.collider as CollisionObject3D
	if co == null or not (co is StaticBody3D) or co.get_shape_owners().size() < 4:
		return ""
	var ow := co.shape_owner_get_owner(co.shape_find_owner(int(h.shape))) as CollisionShape3D
	if ow == null or not (ow.shape is BoxShape3D) or ow.disabled:
		return ""
	var sz: Vector3 = (ow.shape as BoxShape3D).size
	var bot := ow.global_position.y - sz.y * 0.5
	if sz.x > 1.7 or sz.z > 1.7 or sz.y > 1.9 or sz.x * sz.z > 1.6 or absf(bot - fy) > 0.4:
		return ""
	# a locked door's leaf is a solid in its doorway too, and it stays
	var p := ow.global_position
	for d in Game.W.get("doors", []):
		if Vector2(float(d.x) - p.x, float(d.z) - p.z).length() < 1.3:
			return ""
	# nor is a terminal's stand
	for t in Game.W.get("terminals", []):
		if Vector2(float(t.x) - p.x, float(t.z) - p.z).length() < 0.8:
			return ""
	return str(ow.get_instance_id())

func _prop_rect(h: Dictionary) -> Rect2:
	var co := h.collider as CollisionObject3D
	var ow := co.shape_owner_get_owner(co.shape_find_owner(int(h.shape))) as CollisionShape3D
	var sz: Vector3 = (ow.shape as BoxShape3D).size
	var p := ow.global_position
	return Rect2(Vector2(p.x, p.z) - Vector2(sz.x, sz.z) * 0.5, Vector2(sz.x, sz.z))

var dropped: Array = []
func _drop_prop(h: Dictionary) -> bool:
	var co := h.collider as CollisionObject3D
	var ow := co.shape_owner_get_owner(co.shape_find_owner(int(h.shape))) as CollisionShape3D
	var sz: Vector3 = (ow.shape as BoxShape3D).size
	var p := ow.global_position
	# the piece you can see there
	var seen: Array = []
	var top := root.get_tree().current_scene if root.get_tree() else null
	if top:
		for c in top.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var nm := String(mi.name)
			if not (nm.begins_with("s_") or nm.begins_with("b_")) or not mi.visible or not mi.is_inside_tree():
				continue
			var ab: AABB = mi.global_transform * mi.get_aabb()
			var cc := ab.get_center()
			if Vector2(cc.x - p.x, cc.z - p.z).length() < 0.45 and absf(cc.y - p.y) < 0.6 and ab.size.x < sz.x + 0.6 and ab.size.z < sz.z + 0.6 \
					and ab.size.x > minf(sz.x, sz.z) * 0.5 and ab.size.y < sz.y + 0.6:
				seen.append(mi)
	# (build 26: a shut door that is part of the room's own model is a door that swings now, see Doors; the
	# step-through "door made usable" is gone)
	if seen.is_empty():
		# no piece of its own to take away (it's part of the room's model): it stays as it is
		return false
	for mi in seen:
		(mi as MeshInstance3D).visible = false
		dropped.append(String(mi.name))
	ow.set_deferred("disabled", true)
	PhysicsServer3D.body_set_shape_disabled(co.get_rid(), int(h.shape), true)
	dropped.append("solid@" + str(p.snapped(Vector3.ONE * 0.1)) + " size " + str(sz.snapped(Vector3.ONE * 0.01)))
	return true

# doorways and passages: floor squeezed between two walls (a gap no wider than THROAT across) that runs on the
# other way. Nothing goes in one, or just either side of it, chairs included: you walk through a doorway, not round
# the chair parked in it.
const THROAT := 1.7
var throats: Array = []
func _throats(free: PackedByteArray, r0: PackedByteArray) -> void:
	var nx: int = wg.nx
	var nz: int = wg.nz
	var lim := int(THROAT / GC)
	# run lengths across x (for each cell, the free run it's in along x) and along z
	var run_x := PackedInt32Array()
	run_x.resize(nx * nz)
	var walled_x := PackedByteArray()
	walled_x.resize(nx * nz)
	for j in nz:
		var i := 0
		while i < nx:
			if free[i * nz + j] == 0:
				i += 1
				continue
			var s := i
			while i < nx and free[i * nz + j] == 1:
				i += 1
			var closed := 1 if s > 0 and i < nx else 0
			for k in range(s, i):
				run_x[k * nz + j] = i - s
				walled_x[k * nz + j] = closed
	var run_z := PackedInt32Array()
	run_z.resize(nx * nz)
	var walled_z := PackedByteArray()
	walled_z.resize(nx * nz)
	for i in nx:
		var j := 0
		while j < nz:
			if free[i * nz + j] == 0:
				j += 1
				continue
			var s := j
			while j < nz and free[i * nz + j] == 1:
				j += 1
			var closed := 1 if s > 0 and j < nz else 0
			for k in range(s, j):
				run_z[i * nz + k] = j - s
				walled_z[i * nz + k] = closed
	var n := 0
	for i in nx:
		for j in nz:
			var k := i * nz + j
			if r0[k] == 0:
				continue
			var c: Vector2 = wg.o + Vector2(i + 0.5, j + 0.5) * GC
			if not rect.grow(0.4).has_point(c):
				continue
			# only every other cell: the rects overlap anyway
			if (i + j) % 2 == 1:
				continue
			if walled_x[k] == 1 and run_x[k] <= lim and run_z[k] * GC >= 2.4:
				throats.append(Rect2(c - Vector2(GC * 0.5 + 0.25, 1.2), Vector2(GC + 0.5, 2.4)))
				n += 1
			elif walled_z[k] == 1 and run_z[k] <= lim and run_x[k] * GC >= 2.4:
				throats.append(Rect2(c - Vector2(1.2, GC * 0.5 + 0.25), Vector2(2.4, GC + 0.5)))
				n += 1
	# (build 26) a door's swing, both ways, is kept clear: nothing stands where it opens
	if Doors.inst:
		for d in Doors.inst.doors:
			var dc: Vector3 = d.c
			if absf(dc.y - fy) > 1.5 or not rect.grow(1.5).has_point(Vector2(dc.x, dc.z)):
				continue
			var w: float = float(d.w) + 0.2
			var a: Vector3 = d.a
			var nn: Vector3 = d.n
			var ext := Vector2(absf(a.x) * w + absf(nn.x) * (w * 2.0 + 0.2), absf(a.z) * w + absf(nn.z) * (w * 2.0 + 0.2))
			throats.append(Rect2(Vector2(dc.x, dc.z) - ext * 0.5, ext))
			n += 1
	wg["throats"] = n

func _in_room(k: int) -> bool:
	var c: Vector2 = wg.o + Vector2(k / int(wg.nz) + 0.5, k % int(wg.nz) + 0.5) * GC
	return rect.has_point(c)

func _reach(free: PackedByteArray, seeds: Array) -> PackedByteArray:
	var nz: int = wg.get("nz", 1)
	var n := free.size()
	var seen := PackedByteArray()
	seen.resize(n)
	var stack: Array = []
	for s in seeds:
		if free[s] == 1 and seen[s] == 0:
			seen[s] = 1
			stack.append(s)
	while not stack.is_empty():
		var k: int = stack.pop_back()
		var j := k % nz
		for nb in [k - nz, k + nz, k - 1 if j > 0 else -1, k + 1 if j < nz - 1 else -1]:
			if nb >= 0 and nb < n and free[nb] == 1 and seen[nb] == 0:
				seen[nb] = 1
				stack.append(nb)
	return seen

# the grid with the furniture in it (all but the piece `skip`)
func _furnished(skip := -1) -> PackedByteArray:
	var f: PackedByteArray = (wg.free as PackedByteArray).duplicate()
	var nz: int = wg.nz
	var nx: int = wg.nx
	for pi in pieces.size():
		if pi == skip or pieces[pi][0] == null or not is_instance_valid(pieces[pi][0]):
			continue
		var r: Rect2 = (pieces[pi][1] as Rect2).grow(0.34)
		var i0 := maxi(0, int(floor((r.position.x - wg.o.x) / GC - 0.5)))
		var i1 := mini(nx - 1, int(ceil((r.end.x - wg.o.x) / GC - 0.5)))
		var j0 := maxi(0, int(floor((r.position.y - wg.o.y) / GC - 0.5)))
		var j1 := mini(nz - 1, int(ceil((r.end.y - wg.o.y) / GC - 0.5)))
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				var c: Vector2 = wg.o + Vector2(i + 0.5, j + 0.5) * GC
				if r.has_point(c):
					f[i * nz + j] = 0
	return f

# floor that could be walked to before and now can't (not counting what's under the furniture itself), in m²
var lost_at: Array = []   # where, the last time it was counted
func _lost(f: PackedByteArray) -> float:
	var r1 := _reach(f, wg.seeds)
	var r0: PackedByteArray = wg.r0
	lost_at = []
	for k in r0.size():
		if r0[k] == 1 and f[k] == 1 and r1[k] == 0:
			lost_at.append(wg.o + Vector2(k / int(wg.nz) + 0.5, k % int(wg.nz) + 0.5) * GC)
	return lost_at.size() * GC * GC

var removed: Array = []   # ids taken out again, for the tests
static var audit: Array = []
static var worst := 0.0       # the most floor any room was left cut off from its door, m²
static var rooms_checked := 0
func _unblock() -> void:
	if wg.is_empty() or not wg.has("r0"):
		return
	for round_i in 6:
		var lost := _lost(_furnished())
		if lost < 1.0:
			return
		# only what stands next to the cut-off floor can be what cuts it off
		var near: Array = lost_at.duplicate()
		var best := -1
		var best_l := lost
		for pi in pieces.size():
			if pieces[pi][0] == null or not is_instance_valid(pieces[pi][0]):
				continue
			var g: Rect2 = (pieces[pi][1] as Rect2).grow(0.7)
			var by := false
			for c in near:
				if g.has_point(c):
					by = true
					break
			if not by:
				continue
			var l := _lost(_furnished(pi))
			if l < best_l - 0.05:
				best_l = l
				best = pi
		if best < 0:
			return
		_take_out(best)

func _take_out(pi: int) -> void:
	var n: Node3D = pieces[pi][0]
	var fp: Rect2 = pieces[pi][1]
	removed.append(String(pieces[pi][2]))
	# what was standing on it goes too
	for c in root.get_children():
		if c is Node3D and c != n and (c as Node3D).global_position.y > fy + 0.25 and fp.grow(0.05).has_point(Vector2((c as Node3D).global_position.x, (c as Node3D).global_position.z)):
			c.queue_free()
	if TownLife.inst:
		TownLife.inst.spots = TownLife.inst.spots.filter(func(s): return s.node != n)
	taken.erase(_footprint(String(pieces[pi][2]), Vector2(n.global_position.x, n.global_position.z), n.rotation.y, 0.0))
	obbs = obbs.filter(func(o): return o[5] != n)
	# gone from the physics now, not at the end of the frame
	for b in n.find_children("*", "CollisionObject3D", true, false):
		(b as CollisionObject3D).process_mode = Node.PROCESS_MODE_DISABLED
		(b as CollisionObject3D).collision_layer = 0
	n.queue_free()
	pieces[pi][0] = null

# ---------------------------------------------------------------- tables out in the room, chairs round them
func _tables(K: Dictionary) -> void:
	var want: int = K.sets
	if no_lights:
		want = maxi(1, want / 2)
	var tries := 0
	while want > 0 and tries < 60:
		tries += 1
		var tid: String = K.table[rng.randi() % K.table.size()]
		var p := Vector2(rng.randf_range(rect.position.x + 1.6, rect.end.x - 1.6), rng.randf_range(rect.position.y + 1.6, rect.end.y - 1.6))
		var yaw: float = [0.0, PI * 0.5][rng.randi() % 2] + rng.randf_range(-0.12, 0.12)
		# room to pull the chairs out
		var ab := Furniture.aabb(tid)
		if not _free(tid, p, yaw, fy):
			continue
		var grow := _footprint(tid, p, yaw).grow(0.75)
		var ok := true
		for r in taken:
			if (r as Rect2).intersects(grow):
				ok = false
		if not ok:
			continue
		_put(tid, p, yaw, fy)
		_on_top(tid, p, yaw, fy, K, rng.randi_range(0, 2))
		want -= 1
		# chairs on the long sides (and the ends of a long table), facing in, pushed in a little askew
		var cid: String = K.chair[rng.randi() % K.chair.size()]
		var spots := [Vector2(0, ab.size.z * 0.5 + 0.38), Vector2(0, -ab.size.z * 0.5 - 0.38)]
		if ab.size.x > 1.2:
			spots = [Vector2(-ab.size.x * 0.25, ab.size.z * 0.5 + 0.38), Vector2(ab.size.x * 0.25, ab.size.z * 0.5 + 0.38),
				Vector2(-ab.size.x * 0.25, -ab.size.z * 0.5 - 0.38), Vector2(ab.size.x * 0.25, -ab.size.z * 0.5 - 0.38)]
		for sp in spots:
			if rng.randf() < 0.25:
				continue
			var off: Vector2 = (sp as Vector2).rotated(-yaw)
			var cp := p + off
			var cy := atan2(-off.x, -off.y) + rng.randf_range(-0.35, 0.35)
			if _free(cid, cp, cy, fy, false):
				_put(cid, cp, cy, fy)

# ---------------------------------------------------------------- on the walls: pictures, clocks, a dartboard, lamps
# (build 26: "see pictures clipping on walls ... make sure signs, paintings, pictures etc are not blocked or in the
# wrong spot". A picture went up wherever one ray met a wall, so a frame could hang half off a corner, half over a
# doorway or a door, or sink into the plaster. Now the whole of it is tried against the wall first: every corner of it
# must find the same flat face at the same depth, nothing may stand in front of it, it keeps clear of doors, doorways,
# signs, windows and the other things already hung, and it hangs with its back on the wall, at eye height.)
var hung: Array = []      # [centre, tangent, half width] of what's on the walls already
var wall_meshes: Array = []   # the old map's pieces near the walls (windows, shelves), found once a room
var wall_tris := PackedVector3Array()
func _decor(K: Dictionary) -> void:
	if K.decor.is_empty():
		return
	var n := 2 + rng.randi() % 2
	var tries := 0
	while n > 0 and tries < 60:
		tries += 1
		var side := rng.randi() % 4
		var p := Vector2.ZERO
		var nrm := Vector2.ZERO
		match side:
			0: p = Vector2(rng.randf_range(rect.position.x + 1, rect.end.x - 1), rect.position.y); nrm = Vector2(0, 1)
			1: p = Vector2(rect.end.x, rng.randf_range(rect.position.y + 1, rect.end.y - 1)); nrm = Vector2(-1, 0)
			2: p = Vector2(rng.randf_range(rect.position.x + 1, rect.end.x - 1), rect.end.y); nrm = Vector2(0, -1)
			_: p = Vector2(rect.position.x, rng.randf_range(rect.position.y + 1, rect.end.y - 1)); nrm = Vector2(1, 0)
		var id: String = K.decor[rng.randi() % K.decor.size()]
		var ab := Furniture.aabb(id)
		var lamp := id == "industrial_wall_lamp"
		var yc := fy + (1.95 if lamp else rng.randf_range(1.5, 1.7))
		var spot := wall_spot(p, nrm, ab, yc)
		if spot.is_empty():
			continue
		var c := Furniture.make(id, lamp and lights < 3 and not no_lights)
		if lamp:
			lights += 1
		root.add_child(c)
		c.global_position = spot.pos
		c.rotation.y = atan2(nrm.x, nrm.y)
		if OS.get_cmdline_user_args().has("--hungdbg"):
			print("HUNG ", id, " at ", c.global_position, " ab ", ab, " wall ", spot.hp)
		n -= 1

# where on the wall near p (facing nrm) a thing of this size hangs well, centred at height yc: {} if nowhere
func wall_spot(p: Vector2, nrm: Vector2, ab: AABB, yc: float) -> Dictionary:
	var hw := maxf(ab.size.x * 0.5, 0.12)
	var hh := maxf(ab.size.y * 0.5, 0.12)
	var tg := Vector2(-nrm.y, nrm.x)
	var n3 := Vector3(nrm.x, 0, nrm.y)
	var t3 := Vector3(tg.x, 0, tg.y)
	var from := Vector3(p.x + nrm.x * 1.0, yc, p.y + nrm.y * 1.0)
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - n3 * 1.6, 1))
	if h.is_empty():
		return _nod("no wall")
	var hp: Vector3 = h.position
	if Vector2(hp.x, hp.z).distance_to(p) > 0.5 or Vector2(h.normal.x, h.normal.z).dot(nrm) < 0.95:
		return _nod("no wall")
	var depth := (from - hp).dot(n3)
	# every corner and edge of it on the same flat face (not off a corner, over a doorway, a door or a window)
	for u in [-hw - 0.06, 0.0, hw + 0.06]:
		for v in [-hh - 0.05, 0.0, hh + 0.05]:
			var o := from + t3 * float(u) + Vector3.UP * float(v)
			var hk := space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - n3 * 1.6, 1))
			if hk.is_empty() or Vector2(hk.normal.x, hk.normal.z).dot(nrm) < 0.95 or absf((o - (hk.position as Vector3)).dot(n3) - depth) > 0.025:
				return _nod("edge")
	var g2 := Vector2(hp.x, hp.z)
	var mine := Rect2(g2 - Vector2(hw, hw), Vector2(hw, hw) * 2.0)
	for sg in signs:
		if (sg as Rect2).grow(0.3).intersects(mine):
			return _nod("sign")
	for tr in throats:
		if (tr as Rect2).grow(0.35).intersects(mine):
			return _nod("doorway")
	if Doors.inst:
		for d in Doors.inst.doors:
			var dc: Vector3 = d.c
			if Vector2(dc.x, dc.z).distance_to(g2) < float(d.w) * 0.5 + hw + 0.35 and absf(dc.y - fy) < 1.5:
				return _nod("door")
	if Game.main and Game.main.get("objects"):
		for k in Game.main.objects.grid:
			for o in Game.main.objects.grid[k]:
				if String(o.get("_k", "")) in ["ldoor", "door"] or String(o.get("id", "")) == "cellout":
					if Vector2(float(o.x), float(o.z)).distance_to(g2) < hw + 1.4:
						return _nod("door")
	for hg in hung:
		if (hg[0] as Vector3).distance_to(hp) < float(hg[2]) + hw + 0.35:
			return _nod("crowded")
	# nor in front of it any of the furniture just set out (a bookcase, a wardrobe: not all of it is solid)
	var band := Rect2(g2, Vector2.ZERO).expand(g2 + tg * hw + nrm * 0.7).expand(g2 - tg * hw).expand(g2 - tg * hw + nrm * 0.7).expand(g2 + tg * hw)
	# nor over anything of the old map's on that wall: a window, a shelf, a picture of its own
	# (the room's shell is left out; a long strip of windows down one wall is not)
	_find_wall_meshes()
	var me := AABB(hp - t3.abs() * (hw + 0.05) + Vector3(0, -hh - 0.05, 0) - n3.abs() * 0.0, Vector3.ZERO)
	me = me.expand(hp + t3.abs() * (hw + 0.05) + Vector3(0, hh + 0.05, 0)).expand(hp + n3 * 0.12)
	for wm in wall_meshes:
		if (wm as AABB).size != Vector3.ZERO and (wm as AABB).intersects(me):
			return _nod("over something")
	# and nothing of the old map standing out from the wall where it would hang: a box from 3 cm to 15 cm in front of the
	# wall over the whole of the picture (the wall's own face is behind it; a window's slab or frame is in it)
	var bc := hp + n3 * 0.09
	var bh := t3.abs() * (hw + 0.04) + Vector3(0, hh + 0.04, 0) + n3.abs() * 0.06
	for i in range(0, wall_tris.size(), 3):
		if _tri_box(wall_tris[i] - bc, wall_tris[i + 1] - bc, wall_tris[i + 2] - bc, bh):
			return _nod("over a window")
	# (low pieces, a bench or a table, may stand under it)
	for r in tall:
		if (r as Rect2).intersects(band.grow(-0.02)):
			return _nod("furniture")
	# nothing standing in front of it (a cabinet, a shelf, a lamp)
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(hw * 2.0, hh * 2.0, 0.3)
	q.shape = bs
	q.collision_mask = 1
	q.transform = Transform3D(Basis(Vector3.UP, atan2(nrm.x, nrm.y)), hp + n3 * 0.2)
	for hit in space.intersect_shape(q, 4):
		if hit.collider is CharacterBody3D or hit.collider is RigidBody3D:
			continue
		return _nod("blocked")
	# under the ceiling
	var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(hp + n3 * 0.1, hp + n3 * 0.1 + Vector3.UP * (hh + 0.15), 1))
	if not up.is_empty():
		return _nod("ceiling")
	hung.append([hp, t3, hw])
	# its back on the plaster, 1 cm off; its middle at yc
	var pos := hp + n3 * (0.01 - ab.position.z)
	pos.y = yc - ab.get_center().y
	return {"pos": pos, "hp": hp}

func _nod(k: String) -> Dictionary:
	why["wall " + k] = int(why.get("wall " + k, 0)) + 1
	return {}

# ---------------------------------------------------------------- hanging from the ceiling
func _ceiling(K: Dictionary) -> void:
	if K.ceil.is_empty():
		return
	var cols := 1 if rect.size.x < 10.0 else 2
	var rows := 1 if rect.size.y < 10.0 else 2
	for i in cols:
		for j in rows:
			var p := Vector2(rect.position.x + rect.size.x * (i + 0.5) / cols, rect.position.y + rect.size.y * (j + 0.5) / rows)
			var id: String = K.ceil[rng.randi() % K.ceil.size()]
			# hung from the ceiling that's really there (build 23: they were hung at a guessed height, some in mid-air)
			var cy := fy + (3.58 if no_lights else ROOM_H)
			if space:
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, fy + 1.9, p.y), Vector3(p.x, fy + 9.0, p.y), 1))
				if not h.is_empty():
					cy = float(h.position.y)
			var c := Furniture.hang(id, cy, fy, lights < 4 and not no_lights)
			lights += 1
			root.add_child(c)
			c.global_position = Vector3(p.x, cy, p.y)
			c.rotation.y = rng.randf() * TAU

# a triangle (relative to a box's centre) against an axis-aligned box of half-size h: the separating axis test
static func _tri_box(v0: Vector3, v1: Vector3, v2: Vector3, h: Vector3) -> bool:
	if minf(v0.x, minf(v1.x, v2.x)) > h.x or maxf(v0.x, maxf(v1.x, v2.x)) < -h.x:
		return false
	if minf(v0.y, minf(v1.y, v2.y)) > h.y or maxf(v0.y, maxf(v1.y, v2.y)) < -h.y:
		return false
	if minf(v0.z, minf(v1.z, v2.z)) > h.z or maxf(v0.z, maxf(v1.z, v2.z)) < -h.z:
		return false
	var e := [v1 - v0, v2 - v1, v0 - v2]
	var n: Vector3 = (e[0] as Vector3).cross(e[1])
	var rn := h.x * absf(n.x) + h.y * absf(n.y) + h.z * absf(n.z)
	if absf(n.dot(v0)) > rn:
		return false
	for ed in e:
		for ax in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
			var a: Vector3 = (ax as Vector3).cross(ed)
			if a.length_squared() < 1e-12:
				continue
			var p0 := a.dot(v0)
			var p1 := a.dot(v1)
			var p2 := a.dot(v2)
			var r := h.x * absf(a.x) + h.y * absf(a.y) + h.z * absf(a.z)
			if minf(p0, minf(p1, p2)) > r or maxf(p0, maxf(p1, p2)) < -r:
				return false
	return true

