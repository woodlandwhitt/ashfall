# The Ashwood's settlements and ruins (build 15): the trading town of Cinder Gap, the Ashborn tribe's walled camp,
# the fire lookout and the hermit's cabin, the ruins of Mercy Falls and its hospital, and the old drive-in. Every
# building is put together here from boxes, cylinders and cones (scripts/builds.gdshader paints the boards, tin,
# canvas, logs and concrete from world position), merged into one mesh per material per building.
#
# Buildings turn only in quarter turns, so their walls are axis-aligned boxes: those that stand on the ground go
# into the region's solid list (main builds the colliders from it, and both navigation bakers read it, so people and
# enemies walk round them and in through the doors); anything raised or sloped gets a collider of its own.
class_name Frontier
extends Node3D

# where the places are, and how far round them the forest is kept back
const SITES := {"stillwater": [-60.0, -748.0, 52.0], "old_meridian": [420.0, -768.0, 165.0], "glass_camp": [1150.0, -612.0, 32.0], "silo9": [1150.0, -792.0, 34.0],
	"cinder_gap": [820.0, -40.0, 62.0], "ashborn": [1310.0, -330.0, 40.0], "lookout": [990.0, -232.0, 22.0],
	"mercy_falls": [1120.0, 300.0, 64.0], "drivein": [690.0, 232.0, 38.0],
	"scrapjaw": [710.0, -650.0, 46.0], "greenreach": [1240.0, -90.0, 44.0], "rust_choir": [735.0, -738.0, 16.0],
	"lantern_row": [604.0, 120.0, 54.0], "starfall": [676.0, -418.0, 40.0], "havens_door": [0.0, 205.0, 18.0], "haven7": [-360.0, 405.0, 20.0],
	"wayside": [900.0, -600.0, 30.0], "holloway": [-300.0, -600.0, 32.0], "relay_k": [1000.0, 100.0, 26.0], "bw_tanker": [-138.0, -24.0, 12.0], "bw_pump": [-310.0, -140.0, 14.0], "sg_hut": [240.0, -170.0, 11.0], "km_gate": [75.0, -235.0, 9.0], "km_village": [110.0, -300.0, 28.0], "gd_sub": [-60.0, -30.0, 13.0], "hollowmouth": [1150.0, 130.0, 13.0], "assize": [1108.0, 162.0, 8.5], "cotter": [1128.0, 190.0, 8.0], "halcyon": [-330.0, -860.0, 22.0]}

# build 17: ground levelled under a site before the terrain is built (x, z, inner radius flat, outer radius blended)
const FLAT := [[684.0, -424.0, 17.0, 32.0], [652.0, -397.0, 6.0, 12.0], [604.0, 120.0, 30.0, 46.0],
	[900.0, -600.0, 16.0, 28.0], [-300.0, -600.0, 16.0, 28.0], [1000.0, 100.0, 12.0, 24.0]]

static func level_ground() -> void:
	if Game.area != "world":
		return
	for f in FLAT:
		var cx: float = f[0]
		var cz: float = f[1]
		var r0: float = f[2]
		var r1: float = f[3]
		var h0 := Game.height(cx, cz)
		for z in range(int(cz - r1), int(cz + r1) + 1):
			for x in range(int(cx - r1), int(cx + r1) + 1):
				var dd := Vector2(x - cx, z - cz).length()
				if dd > r1:
					continue
				var ix := x - int(Game.x0)
				var iz := z - int(Game.z0)
				if ix < 0 or iz < 0 or ix >= Game.hw or iz >= Game.hd:
					continue
				var w := 1.0 if dd <= r0 else smoothstep(r1, r0, dd)
				var a := iz * Game.hw + ix
				Game.hm[a] = lerpf(Game.hm[a], h0, w)

static var _list: Array = []
static var _mats: Dictionary = {}
var main
var fires: Array = []

# inside one of the frontier's buildings (a shack, a hall, a cabin, a longhouse)? Their roofs and ceilings have no
# collision for a ray to find, so this goes by their footprints (build 23: indoor light; rain stays outside)
static var _rooms: Array = []
static func indoors(x: float, z: float) -> bool:
	if _rooms.is_empty():
		for d in layout():
			if String(d.k) in ["shack", "hall", "cabin", "longhouse", "townhouse"]:
				_rooms.append([float(d.x), float(d.z), int(d.r), float(d.get("w", 6)) * 0.5 - 0.1, float(d.get("d", 5)) * 0.5 - 0.1])
		if _rooms.is_empty():
			_rooms.append([INF, INF, 0, 0.0, 0.0])
	for r in _rooms:
		var dx: float = x - float(r[0])
		var dz: float = z - float(r[1])
		if absf(dx) > 9.0 or absf(dz) > 9.0:
			continue
		var l := Basis(Vector3.UP, -int(r[2]) * PI * 0.5) * Vector3(dx, 0, dz)
		if absf(l.x) < float(r[3]) and absf(l.z) < float(r[4]):
			return true
	return false

# (build 42: grass came up through floors: the glasshouses' concrete, homes' boards) any building with a floor of
# its own, where no grass grows
const FLOORED := ["shack", "hall", "cabin", "longhouse", "glasshouse", "garage", "blockhouse", "outhouse", "tipi", "silo", "reactor_hall", "stall", "pumphouse", "garden", "substation", "townhouse"]
static var _floors := {}
static var _floors_made := false
static func floored(x: float, z: float) -> bool:
	if not _floors_made:
		_floors_made = true
		for d in layout():
			if (String(d.k) in BUILT or String(d.k) in FLOORED) and d.has("w") and not d.has("y"):
				var eb := [float(d.x), float(d.z), int(d.get("r", 0)), float(d.get("w", 6)) * 0.5, float(d.get("d", 5)) * 0.5]
				var rb := maxf(eb[3], eb[4]) + 2.0
				for gx in range(floori((eb[0] - rb) / 16.0), floori((eb[0] + rb) / 16.0) + 1):
					for gz in range(floori((eb[1] - rb) / 16.0), floori((eb[1] + rb) / 16.0) + 1):
						_bld.get_or_add(Vector2i(gx, gz), []).append(eb)
			if String(d.k) in FLOORED:
				var e := [float(d.x), float(d.z), int(d.get("r", 0)), float(d.get("w", 6)) * 0.5 + 0.2, float(d.get("d", 5)) * 0.5 + 0.2]
				# (build 51) the Calloway house's porch, its steps too
				if String(d.k) == "townhouse":
					var po := Basis(Vector3.UP, int(d.get("r", 0)) * PI * 0.5) * Vector3(0, 0, 1.75)
					e = [float(d.x) + po.x, float(d.z) + po.z, int(d.get("r", 0)), float(d.w) * 0.5 + 0.4, float(d.d) * 0.5 + 1.95]
				var rr := maxf(e[3], e[4]) + 1.0
				for gx in range(floori((e[0] - rr) / 16.0), floori((e[0] + rr) / 16.0) + 1):
					for gz in range(floori((e[1] - rr) / 16.0), floori((e[1] + rr) / 16.0) + 1):
						_floors.get_or_add(Vector2i(gx, gz), []).append(e)
	var cell = _floors.get(Vector2i(floori(x / 16.0), floori(z / 16.0)))
	if cell == null:
		return false
	for r in cell:
		var dx: float = x - float(r[0])
		var dz: float = z - float(r[1])
		if absf(dx) > 16.0 or absf(dz) > 16.0:
			continue
		var l := Basis(Vector3.UP, -int(r[2]) * PI * 0.5) * Vector3(dx, 0, dz)
		if absf(l.x) < float(r[3]) and absf(l.z) < float(r[4]):
			return true
	return false

# (build 39) the places built since the old map's own trees were planted, where its dead trees are left out
# (build 47) inside the walls of a built place (any kind with a footprint), with a margin
static func in_building(x: float, z: float, m := 0.5) -> bool:
	if not _floors_made:
		floored(x, z)
	var cell = _bld.get(Vector2i(floori(x / 16.0), floori(z / 16.0)))
	if cell == null:
		return false
	for r in cell:
		var dx: float = x - float(r[0])
		var dz: float = z - float(r[1])
		var lp := Basis(Vector3.UP, int(r[2]) * PI * 0.5).inverse() * Vector3(dx, 0, dz)
		if absf(lp.x) < float(r[3]) + m and absf(lp.z) < float(r[4]) + m:
			return true
	return false
static var _bld := {}

static func near_new(x: float, z: float) -> bool:
	return Vector2(x - H7.x, z - H7.y).length() < 22.0

static func blocked(x: float, z: float) -> bool:
	for k in SITES:
		var s: Array = SITES[k]
		if Vector2(x - s[0], z - s[1]).length() < s[2]:
			return true
	return Woods.clear(x, z)

# ---------------------------------------------------------------- the layout
static func R(k: String, x: float, z: float, r := 0, extra := {}) -> Dictionary:
	var d := {"k": k, "x": x, "z": z, "r": r}
	d.merge(extra, true)
	return d

# (build 104) the old map's six camp tents, x, z, the ground's height and the way they face: each was two boards with
# their slopes the wrong way round, a V with its open side up. They're cut out of the map (Game._world_erase) and a
# canvas tent like everybody else's stands on the same spot
const OLD_TENTS := [[152.0, 382.0, 14.0, 0.995], [-354.0, 184.0, -12.8, 0.62 + PI], [-352.0, 194.0, -12.8, -0.907], [-338.0, -284.0, -9.8, 0.0],
	[-326.0, -283.0, -9.8, 0.41], [-210.0, 265.0, -5.9, 0.484]]
static func old_tent_box(t: Array) -> AABB:
	return AABB(Vector3(float(t[0]) - 2.25, float(t[2]) - 0.8, float(t[1]) - 2.25), Vector3(4.5, 3.4, 4.5))

static var _unc := false
static func layout() -> Array:
	if not _list.is_empty():
		if not _unc:
			_unclutter(_list)
		return _list
	var L: Array = []
	# (build 104: "fix inverted tents") the old map's camps
	for t in OLD_TENTS:
		L.append(R("tent", t[0], t[1], 0, {"yaw": t[3]}))
	# Cinder Gap: a main street along the east road, the trading post, the Ember Room, the doctor, the town hall,
	# a market, the water tower, and a gate of scrap walls with two watchtowers on the west road in
	L.append(R("shack", 789, -53, 0, {"w": 6, "d": 5, "role": "home", "m": "plank", "roof": "tin"}))
	L.append(R("shack", 802, -54, 0, {"w": 8, "d": 6, "role": "shop", "m": "tin_teal", "roof": "tin", "sign": "PIKE'S GOODS"}))
	L.append(R("hall", 816, -56, 0, {"w": 12, "d": 9, "role": "bar", "m": "plank", "roof": "tin_red", "sign": "THE EMBER ROOM"}))
	L.append(R("shack", 832, -54, 0, {"w": 7, "d": 6, "role": "clinic", "m": "plank", "roof": "tin", "sign": "DOC SORREL"}))
	# build 25: the Tinsmith's Shack, for sale (Homes)
	L.append(R("shack", 846, -53, 0, {"w": 8, "d": 7, "role": "player_home", "home": "cinder", "m": "tin", "roof": "tin_red"}))
	L.append(R("shack", 786, -28, 2, {"w": 6, "d": 5, "role": "home", "m": "tin_red", "roof": "tin"}))
	L.append(R("shack", 799, -27, 2, {"w": 8, "d": 6, "role": "office", "m": "plank", "roof": "tin", "sign": "TOWN HALL"}))
	L.append(R("stall", 825, -32, 2, {"goods": "food"}))
	L.append(R("stall", 831, -32, 2, {"goods": "scrap"}))
	L.append(R("shack", 836, -24, 2, {"w": 6, "d": 5, "role": "home", "m": "plank", "roof": "tin"}))
	L.append(R("shack", 856, -30, 2, {"w": 7, "d": 6, "role": "workshop", "m": "tin", "roof": "tin", "sign": "REPAIRS"}))
	L.append(R("water_tower", 828, -17, 0))
	L.append(R("tower", 777, -51, 0))
	L.append(R("tower", 777, -30, 0))
	L.append(R("fence", 777, -59.5, 1, {"len": 14.0}))
	L.append(R("fence", 777, -21.5, 1, {"len": 14.0}))
	L.append(R("sign", 770, -46, 1, {"text": "CINDER GAP\nTRADERS WELCOME\nRAIDERS ARE NOT"}))
	L.append(R("campfire", 808.0, -48.5, 0, {"s": 0.8}))
	L.append(R("seat", 806.5, -46.5, 1, {"id": "Rockingchair_01"}))
	L.append(R("seat", 810.0, -46.4, 3, {"id": "SchoolChair_01"}))
	L.append(R("seat", 793.0, -49.6, 0, {"id": "Rockingchair_01"}))
	L.append(R("seat", 835.2, -50.2, 0, {"id": "SchoolChair_01"}))
	L.append(R("seat", 802.0, -30.6, 2, {"id": "ArmChair_01"}))
	L.append(R("kit", 858, -63, 0, {"id": "k:q_Vehicle_Truck", "len": 6.0, "yaw": 0.4}))
	L.append(R("kit", 860, -47, 0, {"id": "k:q_Wheels_Stack", "len": 1.4}))
	L.append(R("kit", 852, -33, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", 853, -34.2, 0, {"id": "k:s_barrel-open", "len": 0.9}))
	L.append(R("chest", 798.8, -54.9, 0, {"id": "cg_store", "tier": "uncommon", "owned": true}))
	L.append(R("chest", 831.2, -56.3, 0, {"id": "cg_doc", "tier": "common", "owned": true}))
	L.append(R("bench", 858.2, -28.2, 2))
	L.append(R("sign", 900, -77, 3, {"text": "LOOKOUT  1 KM\nASHBORN LAND  BEYOND"}))
	L.append(R("sign", 870, 10, 2, {"text": "MERCY FALLS  2 KM\nDON'T"}))
	L.append(R("sign", 560, -69, 1, {"text": "KETTLE PASS\nCINDER GAP  3 KM"}))
	# the Ashborn: a palisade ring with its gate to the west, hide tents round a great fire, the elders' longhouse,
	# totems, drying racks and the Ember Mother, a burnt pine hung with charms
	L.append(R("palisade", 1310, -330, 0, {"rad": 27.0, "gate": PI, "gap": 0.17}))
	# (build 38: one tipi stood in front of the longhouse door) round the ring, clear of the longhouse to the north and
	# the gate to the west; each with its family's bundle inside (tools/story/story38.mjs: what's in it, and its story)
	var tip_a := [0.45, 0.95, 1.45, 2.3, 2.75, 3.95, 5.6]
	for i in tip_a.size():
		var a: float = tip_a[i] * 1.0
		var tc := Vector2(1310 + cos(a) * 16.0, -330 + sin(a) * 16.0)
		L.append(R("tipi", tc.x, tc.y, 0, {"rad": 2.3 + (i % 2) * 0.4, "face": a + PI}))
		var inward := Vector2(cos(a), sin(a)) * 0.9
		var lore: String = ["ab_hide_first_fire", "ab_tally", "ab_flute", "ab_ember_song", "ab_child_doll", "ab_map_hide", "ab_tooth_necklace"][i]
		L.append(R("chest", tc.x + inward.x, tc.y + inward.y, 0, {"id": "ab_tipi%d" % i, "tier": "common", "owned": true, "name": "Hide Bundle",
			"fixed": [[lore, 1], [["jerky", "boar_hide", "med_herbs", "vulture_quill"][i % 4], 1 + i % 2]]}))
	L.append(R("longhouse", 1310, -349, 0, {"w": 12, "d": 7}))
	L.append(R("campfire", 1310.0, -330.0, 0, {"s": 1.6, "pit": "stones"}))
	L.append(R("totem", 1280, -334.5, 0, {"h": 4.2}))
	L.append(R("totem", 1280, -325.5, 0, {"h": 4.2}))
	L.append(R("totem", 1310, -339, 0, {"h": 5.5}))
	L.append(R("rack", 1325, -318, 1))
	L.append(R("rack", 1296, -316, 0))
	L.append(R("snag", 1329, -334, 0))
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		L.append(R("log_seat", 1310 + cos(a) * 4.2, -330 + sin(a) * 4.2, 0, {"yaw": a + PI * 0.5}))
	L.append(R("chest", 1315.2, -351.6, 0, {"id": "ab_hoard", "tier": "rare", "owned": true}))
	# the fire lookout on its hill, and the hermit's cabin under it
	L.append(R("lookout", 997, -236, 0))
	L.append(R("cabin", 981, -239, 1, {"w": 6, "d": 5}))
	L.append(R("outhouse", 976, -228, 1))
	L.append(R("kit", 985, -230, 0, {"id": "k:g_trunk", "len": 2.4, "yaw": 0.7}))
	L.append(R("kit", 987, -231, 0, {"id": "k:g_debris-wood", "len": 2.0}))
	L.append(R("seat", 984.5, -236.0, 1, {"id": "Rockingchair_01"}))
	L.append(R("campfire", 986.0, -244.0, 0, {"s": 0.6}))
	# Mercy Falls: what's left of a town on the plateau, and the hospital it was named for
	L.append(R("hospital", 1132, 314, 2, {"w": 26, "d": 16}))
	var ruins := [[1092, 300, 1], [1100, 322, 0], [1148, 285, 3], [1160, 304, 3], [1112, 270, 0], [1086, 280, 1]]
	for i in ruins.size():
		var rr: Array = ruins[i]
		L.append(R("ruin", rr[0], rr[1], rr[2], {"w": 7 + (i % 3) * 2, "d": 6 + (i % 2) * 2, "seed": i}))
	L.append(R("kit", 1108, 295, 0, {"id": "k:q_Vehicle_Sports", "len": 4.6, "yaw": 1.2, "burnt": true}))
	L.append(R("kit", 1140, 296, 0, {"id": "k:q_Vehicle_Pickup", "len": 5.2, "yaw": -0.5, "burnt": true}))
	L.append(R("kit", 1122, 330, 0, {"id": "k:q_TrafficBarrier_1", "len": 2.4, "yaw": 0.2}))
	L.append(R("kit", 1126, 331, 0, {"id": "k:q_PlasticBarrier", "len": 2.2, "yaw": -0.3}))
	L.append(R("chest", 1128.0, 321.2, 0, {"id": "mf_pharm", "tier": "rare"}))
	L.append(R("chest", 1097.0, 323.5, 0, {"id": "mf_house", "tier": "common"}))
	# the Sunset drive-in: the screen, the cars still parked facing it, the speaker posts and the snack bar
	L.append(R("screen", 690, 250, 2))
	L.append(R("shack", 676, 222, 1, {"w": 8, "d": 6, "role": "snack", "m": "tin_red", "roof": "tin", "sign": "SNACK BAR"}))
	var cars := ["k:q_Vehicle_Sports", "k:q_Vehicle_Pickup", "k:q_Vehicle_Truck"]
	for row in 2:
		for c in 5:
			if (row * 5 + c) % 3 == 1:
				continue
			L.append(R("kit", 682 + c * 5.5, 236 - row * 9.0, 0, {"id": cars[(row + c) % 3], "len": 5.0, "yaw": PI + sin(c * 2.1 + row) * 0.15, "burnt": (c + row) % 2 == 0}))
	for row in 2:
		for c in 6:
			L.append(R("post", 679.5 + c * 5.5, 236 - row * 9.0 + 2.6, 0))
	L.append(R("chest", 674.0, 220.0, 0, {"id": "di_safe", "tier": "uncommon"}))
	L.append(R("campfire", 701.0, 226.0, 0, {"s": 0.7}))
	_north(L)
	var d0 := L.size()
	_dress(L)
	for i in range(d0, L.size()):
		L[i]["dress"] = true
	_ruins20(L)
	_scrapjaw(L)
	_greenreach(L)
	_bad_water(L)
	_signal(L)
	_keys(L)
	_meridian_core(L)
	_grid(L)
	_qprops(L)
	# ---------------------------------------------------------------- build 17
	# Lantern Row: a trading street east of Saltreach on the Kettle road, lamps on every post. The Lantern is its bar;
	# behind the bar, the back room nobody admits is there: the Quiet Hands, the valley's thieves' guild
	L.append(R("shack", 578, 107, 0, {"w": 6, "d": 5, "role": "home", "m": "plank", "roof": "tin"}))
	L.append(R("shack", 589, 106, 0, {"w": 8, "d": 6, "role": "shop", "m": "tin_teal", "roof": "tin", "sign": "ROW SUPPLY"}))
	L.append(R("hall", 604, 104, 0, {"w": 12, "d": 9, "role": "bar", "m": "plank", "roof": "tin_red", "sign": "THE LANTERN"}))
	L.append(R("shack", 620, 107, 0, {"w": 7, "d": 6, "role": "shop", "m": "tin", "roof": "tin", "sign": "LOU'S PAWN"}))
	L.append(R("cabin", 604, 89, 2, {"w": 6, "d": 5}))
	L.append(R("shack", 580, 134, 2, {"w": 6, "d": 5, "role": "home", "m": "tin_red", "roof": "tin"}))
	L.append(R("shack", 593, 135, 2, {"w": 8, "d": 6, "role": "office", "m": "plank", "roof": "tin", "sign": "ROW HALL"}))
	L.append(R("stall", 606, 132, 2, {"goods": "food"}))
	L.append(R("stall", 612, 132, 2, {"goods": "scrap"}))
	# build 25: Row House Nine, for sale (Homes)
	L.append(R("shack", 623, 134, 2, {"w": 8, "d": 7, "role": "player_home", "home": "lantern", "m": "plank", "roof": "tin"}))
	L.append(R("shack", 634, 133, 2, {"w": 7, "d": 6, "role": "workshop", "m": "tin", "roof": "tin_red", "sign": "TINKER"}))
	L.append(R("water_tower", 640, 116, 0))
	L.append(R("tower", 566, 112, 0))
	L.append(R("tower", 566, 128, 0))
	L.append(R("fence", 566, 104.5, 1, {"len": 12.0}))
	L.append(R("fence", 566, 135.5, 1, {"len": 12.0}))
	# (build 66) at the foot of the ridge beside the north tower, not up the cliff where nobody could read it
	L.append(R("sign", 563.5, 107.0, 1, {"text": "LANTERN ROW\nLIGHTS ON\nHANDS IN POCKETS"}))
	L.append(R("campfire", 600.0, 120.5, 0, {"s": 0.9}))
	L.append(R("seat", 598.0, 122.5, 1, {"id": "Rockingchair_01"}))
	L.append(R("seat", 602.4, 122.4, 3, {"id": "SchoolChair_01"}))
	L.append(R("seat", 590.0, 110.2, 0, {"id": "ArmChair_01"}))
	L.append(R("bench", 615.0, 125.0, 2))
	L.append(R("bench", 585.0, 125.0, 2))
	for i in 6:
		L.append(R("post", 572 + i * 12.0, 116.5, 0))
	L.append(R("kit", 646, 126, 0, {"id": "k:q_Vehicle_Pickup", "len": 5.0, "yaw": 1.1, "burnt": true}))
	L.append(R("kit", 642, 104, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("chest", 588.8, 103.8, 0, {"id": "lr_store", "tier": "uncommon", "owned": true}))
	L.append(R("chest", 620.5, 104.6, 0, {"id": "lr_pawn", "tier": "rare", "owned": true}))
	L.append(R("chest", 606.0, 87.4, 0, {"id": "qh_vault", "tier": "rare", "owned": true}))
	L.append(R("sign", 564.0, 95.0, 1, {"text": "SALTREACH  250 M  OVER THE RIDGE\nMIND THE SCREE"}))
	# Starfall: what came down over the eastern ridge, a saucer ploughed into the scrub with a long scar behind it, and
	# Orrin Pike's camp on the rise where he watched it fall
	L.append(R("crater", 684, -424, 0, {"rad": 12.5}))
	L.append(R("ufo", 684, -424, 0))
	# (build 26: the saucer's own fires are burning wreckage, not camp fire pits dropped in the debris)
	L.append(R("campfire", 702.0, -420.5, 0, {"s": 0.35, "pit": "wreck"}))
	L.append(R("campfire", 693.0, -431.0, 0, {"s": 0.28, "pit": "wreck"}))
	L.append(R("tent", 650, -398, 0))
	L.append(R("campfire", 654.0, -394.0, 0, {"s": 0.6}))
	L.append(R("seat", 656.0, -392.0, 1, {"id": "Rockingchair_01"}))
	L.append(R("post", 648, -394, 0))
	L.append(R("kit", 645, -400, 0, {"id": "k:g_trunk", "len": 2.0, "yaw": 0.4}))
	L.append(R("chest", 651.0, -401.0, 0, {"id": "orrin_box", "tier": "uncommon", "owned": true}))
	L.append(R("sign", 640, -380, 2, {"text": "PRIVATE OBSERVATORY\nKEEP OUT\n(UNLESS YOU SAW IT TOO)"}))
	# Haven's Door: the camp the vault folk pitched outside their own front door while they wait on the regulator
	for t in [[-8.0, 206.0], [8.0, 206.0], [-4.0, 197.0], [6.0, 196.0]]:
		L.append(R("tent", t[0], t[1], 0))
	L.append(R("campfire", 0.0, 203.0, 0, {"s": 0.8, "pit": "stones"}))
	L.append(R("log_seat", -2.6, 203.6, 0, {"yaw": 1.3}))
	L.append(R("log_seat", 2.6, 202.4, 0, {"yaw": -1.7}))
	L.append(R("kit", -11, 199, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", 11, 199, 0, {"id": "k:g_debris-wood", "len": 1.8}))
	L.append(R("chest", -10.0, 210.0, 0, {"id": "hd_supplies", "tier": "common", "owned": true}))
	L.append(R("sign", 0, 216, 0, {"text": "HAVEN 12\nCAMP OF THE DOOR\nWATER BY RATION"}))
	# the main quest's pieces out in the world: the instrument shop's rig cart at Kestrel, the old furnace at the
	# Cinder Quarry, the salt factor's strongbox under Saltreach's weigh-scales
	L.append(R("rig_cart", 292, -322, 0))
	L.append(R("furnace", 158, 362, 0))
	L.append(R("strongbox", 329, 58, 0))
	# build 17: the Meridian reactor opens through its north wall into a containment hall (Reactor does the rest)
	L.append(R("reactor_hall", 15, -221, 0, {"y": 5.218, "w": 16.0, "d": 14.0}))
	L.append(R("reactor_dress", 15, -207, 0, {"y": 5.218}))
	_unclutter(L)
	_list = L      # (before the yards: what they ask of the list is answered from it)
	Yards.plan(L)
	return L

# build 34 ("sandbags clipping into a table"): the lived-in dressing set down where nothing already stands. Each piece
# is checked against the old map's own furniture and walls, the buildings and the pieces set down before it; one
# that would stand in something is moved to the nearest clear ground within a few metres, or left out
const DRESS_R := {"sandbags": 0.0, "crates": 1.0, "table": 0.95, "scrap": 1.2, "watertank": 1.3, "lamp": 0.3, "tarp": 1.6,
	"generator": 0.85, "board": 0.6, "tripod": 0.6, "log_seat": 0.55, "antenna": 0.35, "garden": 0.0, "kit": 0.0, "washline": 0.3}
static var unclutter_moved := 0
static var unclutter_dropped := 0
static func _foot(d: Dictionary) -> float:
	match String(d.k):
		"sandbags":
			return float(d.get("len", 4.0)) * 0.5 + 0.3
		"garden":
			return maxf(float(d.get("w", 3.0)), float(d.get("d", 2.0))) * 0.5
		"kit":
			return float(d.get("len", 1.0)) * 0.5
	return float(DRESS_R.get(String(d.k), 0.8))

static func _unclutter(L: Array) -> void:
	if Game.area != "world" or Game.region.is_empty():
		return
	_unc = true
	var ut0 := Time.get_ticks_msec()
	var sols: Array = Game.region.get("solids", [])
	var n0: int = mini(Game.solids_orig, sols.size()) if Game.solids_orig > 0 else sols.size()
	var taken: Array = []        # [centre, radius] of what's already down
	for d in L:
		if d.get("dress", false):
			continue
		match String(d.k):
			"shack", "hall", "longhouse":
				taken.append([Vector2(float(d.x), float(d.z)), maxf(float(d.get("w", 6)), float(d.get("d", 5))) * 0.55])
			"campfire", "water_tower", "tower", "stall", "well":
				taken.append([Vector2(float(d.x), float(d.z)), 1.6])
	var near: Array = []
	var clear := func(p: Vector2, r: float) -> bool:
		for t in taken:
			if p.distance_to(t[0]) < r + float(t[1]):
				return false
		var g := Game.height(p.x, p.y)
		for s in near:
			if float(s[4]) <= -900.0 or float(s[5]) < g + 0.25 or float(s[4]) > g + 1.6:
				continue
			# (the old map's solid nearest the point, against the piece's reach)
			var q := Vector2(clampf(p.x, float(s[0]), float(s[1])), clampf(p.y, float(s[2]), float(s[3])))
			if q.distance_to(p) < r:
				return false
		return true
	var out: Array = []
	for d in L:
		if not d.get("dress", false):
			out.append(d)
			continue
		var r := _foot(d)
		var p := Vector2(float(d.x), float(d.z))
		near.clear()
		for si in n0:
			var s: Array = sols[si]
			if float(s[1]) > p.x - 7.0 - r and float(s[0]) < p.x + 7.0 + r and float(s[3]) > p.y - 7.0 - r and float(s[2]) < p.y + 7.0 + r:
				near.append(s)
		var ok: bool = clear.call(p, r)
		if not ok:
			# out in rings, nearest first
			for ring in range(1, 9):
				var rr := ring * 0.5
				for k in 12:
					var a := k * TAU / 12.0 + ring * 0.4
					var c := p + Vector2(cos(a), sin(a)) * rr
					if clear.call(c, r):
						d.x = c.x
						d.z = c.y
						ok = true
						unclutter_moved += 1
						break
				if ok:
					break
		if not ok:
			unclutter_dropped += 1
			continue
		taken.append([Vector2(float(d.x), float(d.z)), r])
		out.append(d)
	L.clear()
	L.append_array(out)
	print("UNCLUTTER %d ms, moved %d, dropped %d" % [Time.get_ticks_msec() - ut0, unclutter_moved, unclutter_dropped])
	_sense(L)

# ---------------------------------------------------------------- build 39: things where they make sense
# ("Fix other settlements that don't make sense with prop logic.") In every settlement: nothing loose stands in a
# doorway, half in a wall, on the road through town, or in another loose thing; no fire burns indoors. A piece that
# does is moved to the nearest ground where it makes sense, a few metres at most (a table and its chairs, a fire and
# its seats, crates under their tarp are meant to be close).
const LOOSE := ["seat", "bench", "table", "chest", "crates", "log_seat", "generator", "watertank", "scrap", "tripod",
	"board", "rack", "cage", "antenna", "barrel", "campfire", "lamp", "kit", "pump", "tarp", "garden", "tent", "washline"]
const ROAD_OK := ["lamp", "post", "sign", "lights", "sandbags", "barricade", "antenna"]
const BUILT := ["shack", "hall", "cabin", "longhouse", "highrise", "garage", "blockhouse"]
const LOOSE_R := {"seat": 0.45, "bench": 0.8, "chest": 0.55, "campfire": 1.1, "barrel": 0.4, "rack": 0.7, "cage": 1.0, "tarp": 1.6, "garden": 1.6, "tent": 1.8, "stall": 1.4, "washline": 0.4,
	"strongbox": 0.5, "pump": 0.6, "handpump": 0.8, "motorpump": 1.0}
static var sense_moved := {}
static var sense_log: Array = []
static var sense_left := 0
static var _mask: Image
static func on_road(x: float, z: float) -> bool:
	if _mask == null:
		var t = load("res://data/mask.png")
		if t == null:
			return false
		_mask = (t as Texture2D).get_image()
	var px := int(x - Game.x0)
	var pz := int(z - Game.z0)
	if px < 0 or pz < 0 or px >= _mask.get_width() or pz >= _mask.get_height():
		return false
	return _mask.get_pixel(px, pz).r > 0.35

static func _lr(d: Dictionary) -> float:
	var k := String(d.k)
	if k == "kit":
		return clampf(float(d.get("len", 1.0)) * 0.5, 0.3, 3.0)
	if DRESS_R.has(k) and float(DRESS_R[k]) > 0.0:
		return float(DRESS_R[k])
	return float(LOOSE_R.get(k, 0.6))

# a point in a building's own frame (x across, z deep, the door at +z)
static func _local(b: Dictionary, p: Vector2) -> Vector2:
	var v := Vector3(p.x - float(b.x), 0, p.y - float(b.z)).rotated(Vector3.UP, -int(b.r) * PI * 0.5)
	return Vector2(v.x, v.z)

static func _sense_why(d: Dictionary, p: Vector2, r: float, blds: Array, placed: Array) -> String:
	var k := String(d.k)
	if not k in ROAD_OK and not (k == "kit" and float(d.get("len", 1.0)) > 2.5):
		# (build 41) the whole of it off the road, not just its middle
		for o in [Vector2.ZERO, Vector2(r * 0.8, 0), Vector2(-r * 0.8, 0), Vector2(0, r * 0.8), Vector2(0, -r * 0.8)]:
			if on_road(p.x + o.x, p.y + o.y):
				return "road"
	for b in blds:
		var hw := float(b.get("w", 6)) * 0.5
		var hd := float(b.get("d", 5)) * 0.5
		if absf(p.x - float(b.x)) > hw + hd + r + 3.0 or absf(p.y - float(b.z)) > hw + hd + r + 3.0:
			continue
		var q := _local(b, p)
		var ins := absf(q.x) < hw and absf(q.y) < hd
		# half in a wall: closer to it than its own reach, from either side
		var dx := hw - absf(q.x)
		var dz := hd - absf(q.y)
		if absf(q.x) < hw + r and absf(q.y) < hd + r and minf(absf(dx), absf(dz)) < r * 0.8 and not (dx < 0.0 and dz < 0.0):
			if not (ins and minf(dx, dz) > r * 0.8):
				return "wall"
		# the doorway, in and out
		if String(b.k) != "highrise" or bool(b.get("lobby", false)):
			var dxo := float(b.get("door", 0.0))
			if absf(q.x - dxo) < 0.8 + r and q.y > hd - 1.2 - r and q.y < hd + 2.0 + r:
				return "door"
		if ins and k in ["campfire", "tripod"] and String(b.k) in ["shack", "hall", "cabin"]:
			return "indoors"
	for o in placed:
		var od: Dictionary = o[2]
		var pair := [k, String(od.k)]
		if ("table" in pair or "campfire" in pair) and (pair.has("seat") or pair.has("bench") or pair.has("log_seat") or pair.has("tripod")):
			continue
		if "tarp" in pair or "washline" in pair:
			continue
		if p.distance_to(o[0]) < (r + float(o[1])) * 0.7:
			return "overlap"
	return ""

static func _sense(L: Array) -> void:
	var t0 := Time.get_ticks_msec()
	sense_moved.clear()
	sense_log.clear()
	sense_left = 0
	var blds: Array = []
	for d in L:
		if String(d.k) in BUILT and not d.has("y"):
			blds.append(d)
	var placed: Array = []
	var shifted: Array = []     # [where a fire or table stood, how far it went]: its seats go with it
	for d in L:
		var k := String(d.k)
		if not k in LOOSE or d.has("y") or d.get("inside", false):
			continue
		if k in ["seat", "bench", "log_seat", "tripod"]:
			for s in shifted:
				if Vector2(float(d.x), float(d.z)).distance_to(s[0]) < 3.6:
					d.x = float(d.x) + s[1].x
					d.z = float(d.z) + s[1].y
					break
		if k == "kit" and float(d.get("len", 1.0)) > 2.5 and not d.get("dress", false):
			placed.append([Vector2(float(d.x), float(d.z)), _lr(d), d])
			continue
		var r := _lr(d)
		var p := Vector2(float(d.x), float(d.z))
		var why := _sense_why(d, p, r, blds, placed)
		if why != "":
			var ok := false
			for ring in range(1, 13):
				var rr := ring * 0.5
				for j in 16:
					var a := j * TAU / 16.0 + ring * 0.37
					var c := p + Vector2(cos(a), sin(a)) * rr
					if absf(Game.height(c.x, c.y) - Game.height(p.x, p.y)) > 1.2:
						continue
					if _sense_why(d, c, r, blds, placed) == "":
						d.x = c.x
						d.z = c.y
						ok = true
						break
				if ok:
					break
			if ok:
				if k in ["campfire", "table"]:
					shifted.append([p, Vector2(float(d.x), float(d.z)) - p])
				sense_moved[why] = int(sense_moved.get(why, 0)) + 1
				if sense_log.size() < 400:
					sense_log.append("%s %s at %.0f,%.0f moved %.1f m" % [why, k, p.x, p.y, p.distance_to(Vector2(float(d.x), float(d.z)))])
			else:
				sense_left += 1
				if sense_log.size() < 400:
					sense_log.append("%s %s at %.0f,%.0f left" % [why, k, p.x, p.y])
		placed.append([Vector2(float(d.x), float(d.z)), r, d])
	print("SENSE %d ms, moved %s, left %d" % [Time.get_ticks_msec() - t0, str(sense_moved), sense_left])
	if "--senselog" in OS.get_cmdline_user_args():
		for l in sense_log:
			print("SENSELOG ", l)

# build 16: the north. Stillwater on its reservoir, the ruins of Old Meridian and the Highrisers' Spire, the Garage
# market, the Children of the Glass on the crater rim, and Silo 9 at the bottom of the Glass Bowl
static func _north(L: Array) -> void:
	var wy := float(Game.region.get("lake", {}).get("y", 2.0))
	# Stillwater: houses facing the water, the co-op, the smokehouse, the harbourmaster, the boathouse and its piers
	L.append(R("hall", -48, -773, 0, {"w": 12, "d": 9, "role": "shop", "m": "plank", "roof": "tin_teal", "sign": "STILLWATER CO-OP"}))
	L.append(R("shack", -80, -770, 3, {"w": 6, "d": 5, "role": "home", "m": "plank", "roof": "tin"}))
	L.append(R("shack", -80, -754, 3, {"w": 6, "d": 5, "role": "home", "m": "tin_teal", "roof": "tin_red"}))
	L.append(R("shack", -62, -727, 2, {"w": 7, "d": 6, "role": "smoke", "m": "plank", "roof": "tin", "sign": "SMOKEHOUSE"}))
	L.append(R("shack", -40, -728, 2, {"w": 8, "d": 6, "role": "office", "m": "plank", "roof": "tin_red", "sign": "HARBOURMASTER"}))
	# build 25: the Lockwood Place, for sale (Homes)
	L.append(R("shack", -24, -752, 1, {"w": 8, "d": 7, "role": "player_home", "home": "stillwater", "m": "tin", "roof": "tin"}))
	# build 27: Abe Corran's plank house on the west side of Dustwell, its door to the town; and what the Jackals left of
	# Abe in the gully west of town
	L.append(R("shack", -126, 86, 1, {"w": 8, "d": 7, "role": "player_home", "home": "dustwell", "m": "plank", "roof": "tin"}))
	# (build 51) the Calloway house, standing again where its brick ruin was, its porch to the square
	_calloway(L)
	_old_towns(L)
	L.append(R("remains", -177.0, 130.0, 0, {"seed": 27}))
	L.append(R("snag", -180.5, 127.0, 0))
	# build 29: the Drowners' camp on the reservoir's north shore (Teo Lind in the cage), and the pilgrims' hollow
	# below the Children's shrine
	L.append(R("cage", -270.0, -886.0, 0))
	L.append(R("campfire", -266.0, -883.5, 0, {"s": 0.8}))
	L.append(R("tent", -275.5, -886.0, 0))
	L.append(R("tent", -262.0, -890.5, 0))
	L.append(R("washline", -272.0, -879.5, 0))
	L.append(R("log_seat", -264.5, -882.0, 0))
	L.append(R("boat", -258.0, -876.0, 0, {"y": Game.height(-258.0, -876.0) + 0.05, "yaw": 1.2}))
	L.append(R("remains", 1099.0, -613.0, 0, {"seed": 291}))
	L.append(R("remains", 1103.5, -609.0, 0, {"seed": 292}))
	L.append(R("remains", 1097.0, -608.5, 0, {"seed": 293}))
	L.append(R("shack", -92, -738, 3, {"w": 8, "d": 7, "role": "boats", "m": "plank", "roof": "tin", "sign": "BOATS"}))
	L.append(R("pier", -112, -748, 0, {"len": 26.0, "y": wy + 0.55}))
	L.append(R("pier", -110, -726, 0, {"len": 20.0, "y": wy + 0.55}))
	L.append(R("boat", -118, -744.5, 0, {"y": wy, "yaw": 0.15}))
	L.append(R("boat", -114, -722.5, 0, {"y": wy, "yaw": -0.2}))
	L.append(R("boat", -126, -751.5, 0, {"y": wy, "yaw": 0.4}))
	L.append(R("windmill", -30, -778, 0))
	L.append(R("rack", -70, -718, 0))
	L.append(R("rack", -54, -716, 0))
	L.append(R("campfire", -56.0, -756.0, 0, {"s": 0.8}))
	L.append(R("log_seat", -56.0, -752.0, 0, {"yaw": 0.0}))
	L.append(R("log_seat", -52.0, -757.5, 0, {"yaw": 1.4}))
	L.append(R("seat", -76.2, -770.0, 3, {"id": "Rockingchair_01"}))
	L.append(R("seat", -37.0, -732.2, 2, {"id": "ArmChair_01"}))
	L.append(R("chest", -52.0, -776.4, 0, {"id": "sw_coop", "tier": "uncommon", "owned": true}))
	L.append(R("chest", -95.5, -741.0, 0, {"id": "sw_boats", "tier": "common", "owned": true}))
	L.append(R("bench", -89.0, -735.5, 3))
	L.append(R("sign", -98, -668, 1, {"text": "STILLWATER\nCLEAN WATER  FAIR TRADE\nNO TROUBLE"}))
	L.append(R("sign", -166, -560, 0, {"text": "NORTHGATE\nSTILLWATER  2 KM"}))
	L.append(R("kit", -215, -856, 0, {"id": "k:q_Pipes", "len": 3.0, "yaw": 0.3}))
	# Old Meridian: tower shells on every block, a few fallen; the Spire; the Garage market at the south-west gate
	var rng := RandomNumberGenerator.new()
	rng.seed = 1616
	for bx in 6:
		for bz in 4:
			var cx := 295.0 + bx * 50.0
			var cz := -702.5 - bz * 45.0
			if bx == 0 and bz == 0:
				continue                    # the Garage
			if bx == 3 and bz == 2:
				continue                    # the Spire
			if (bx == 2 and bz == 2) or (bx == 4 and bz == 2) or (bx == 3 and bz == 1) or (bx == 3 and bz == 3):
				continue                    # (build 35) the Spire's own street: shops round its square
			if bx in [2, 4] and bz in [1, 3]:
				continue                    # (build 37) the market streets: a row of shops, a tenement behind
			if (bx == 1 or bx == 5) and bz == 2:
				continue                    # (build 38) the Tin Chapel to the west, Gearhead Garage to the east
			var roll := rng.randf()
			if roll < 0.18:
				L.append(R("rubble", cx, cz, 0, {"w": 30.0, "d": 26.0, "seed": bx * 7 + bz}))
				continue
			var w := snappedf(rng.randf_range(16, 30), 2.0)
			var dd := snappedf(rng.randf_range(14, 24), 2.0)
			L.append(R("highrise", cx + rng.randf_range(-3, 3), cz + rng.randf_range(-3, 3), rng.randi_range(0, 3), {"w": w, "d": dd,
				"h": snappedf(rng.randf_range(10, 34), 3.4), "seed": bx * 11 + bz * 3, "broken": rng.randf() < 0.45}))
			if rng.randf() < 0.6:
				L.append(R("kit", cx + rng.randf_range(-20, 20), cz + 21.5 + rng.randf_range(-1, 1), 0, {"id": ["k:q_Vehicle_Sports", "k:q_Vehicle_Pickup", "k:q_Vehicle_Truck"][rng.randi() % 3], "len": 5.0, "yaw": PI * 0.5 + rng.randf_range(-0.4, 0.4), "burnt": true}))
	L.append(R("highrise", 445, -792.5, 2, {"w": 24, "d": 20, "h": 44.2, "seed": 99, "broken": false, "lobby": true, "sign": "THE SPIRE",
		"open": spire_open(), "dark": [SPIRE_SEV_Y0, 27.2], "roof_garden": true, "lift": true, "inner": "plaster"}))
	# (build 50: the Spire's other floors) the seventh: Meridian Atomics' valley office, sealed since before the Duchess
	L.append(R("seventh", SPIRE_C.x, SPIRE_C.y, 2, {"y": spire_sev_y()}))
	# (build 55) and two, three, eight and twelve: the Wash, the Flop, the Grow, the Cistern (spire_floors.gd)
	var sg0 := spire_ground()
	for f in SpireFloors.FLOORS:
		L.append(R("spirefloor", SPIRE_C.x, SPIRE_C.y, 2, {"y": sg0 + float(SpireFloors.FLOORS[f][0]) + 0.16, "f": f}))
	for ch in [[2, -10.4, 6.4, "spire_wash", "common", "Lost Property"], [3, 0.6, 9.0, "spire_flop", "uncommon", "Footlocker"],
			[8, 5.2, -6.4, "spire_grow", "uncommon", "Seed Crate"], [12, -7.6, 7.4, "spire_cistern", "rare", "Pump-Man's Locker"]]:
		var ca := spire_at(ch[1], ch[2])
		L.append(R("chest", ca.x, ca.y, 2, {"id": ch[3], "tier": ch[4], "y": sg0 + float(SpireFloors.FLOORS[ch[0]][0]) + 0.16, "name": ch[5]}))
	_spire_town(L)
	_spire_hall(L)
	L.append(R("campfire", 452.0, -790.0, 0, {"s": 0.7}))
	L.append(R("seat", 448.0, -796.6, 0, {"id": "ArmChair_01"}))
	L.append(R("chest", 455.0, -800.0, 0, {"id": "om_spire", "tier": "rare", "owned": true}))
	L.append(R("garage", 295, -702.5, 0, {"w": 30, "d": 26}))
	L.append(R("stall", 288, -703, 0, {"goods": "scrap"}))
	L.append(R("stall", 296, -703, 0, {"goods": "food"}))
	L.append(R("campfire", 302.0, -696.0, 0, {"s": 0.6}))
	L.append(R("chest", 284.0, -712.0, 0, {"id": "om_garage", "tier": "uncommon", "owned": true}))
	L.append(R("bench", 305.0, -711.0, 0))
	L.append(R("sign", 296, -652, 0, {"text": "OLD MERIDIAN\nCITY LIMIT\nPOP. 0"}))
	L.append(R("sign", 300, -560, 0, {"text": "AIRFIELD CUT\nOLD MERIDIAN  2 KM"}))
	# the Children of the Glass, camped on the Bowl's south rim
	for i in 6:
		var a := PI * 0.15 + i * PI * 0.14
		L.append(R("tent", 1150 + cos(a + PI) * 15.0, -612 + sin(a) * 10.0 + 4.0, (i + 1) % 4, {"style": "glass"}))
	L.append(R("shrine", 1150, -628, 0))
	L.append(R("campfire", 1150.0, -612.0, 0, {"s": 1.0}))
	for i in 4:
		L.append(R("banner", 1150 + (i - 1.5) * 9.0, -600.0, 0))
	L.append(R("chest", 1162.0, -606.0, 0, {"id": "gc_tithe", "tier": "uncommon", "owned": true}))
	L.append(R("sign", 1222, -540, 1, {"text": "THE GLASS BOWL\nTURN BACK\nOR BE MADE CLEAN"}))
	# Silo 9: the blockhouse, the silo's cap, glass growing out of the crater floor
	L.append(R("blockhouse", 1146, -802, 0, {"w": 10, "d": 8}))
	L.append(R("silo", 1164, -790, 0))
	# (build 39) and under it, the shaft: the bird still in it, the launch crew's room off its foot
	L.append(R("silo_shaft", 1164, -790, 0, {"y": Game.height(1164, -790) - SILO_DEPTH}))
	# (build 39) Haven 7, the Authority's own vault, in the hills south-west of Tin Row: its door in the slope,
	# its halls under the hill
	L.append(R("haven7", H7.x, H7.y, 2, {"y": Game.height(H7.x, H7.y - 2.0), "w": 10.0, "d": 5.0}))
	L.append(R("haven7_in", H7.x, H7.y, 0, {"y": Game.height(H7.x, H7.y - 2.0) - H7_DEPTH}))
	# (build 52) the Halcyon Institute for Sleep Research, in the hills north of Holloway: what's left above ground,
	# and the laboratory under it, thirty metres down
	L.append(R("halcyon", HL.x, HL.y, 0, {"w": 16.0, "d": 12.0}))
	L.append(R("halcyon_in", HL.x, HL.y, 0, {"y": HL_Y}))
	L.append(R("chest", HL.x + 16.6, HL.y + 13.6, 0, {"id": "hl_office_safe", "tier": "rare", "y": HL_Y + 0.05, "name": "Dr. Arden's Safe"}))
	L.append(R("chest", HL.x - 12.5, HL.y - 2.8, 0, {"id": "hl_stores", "tier": "uncommon", "y": HL_Y + 0.05, "name": "Generator Stores"}))
	L.append(R("sign", HL.x - 6.0, HL.y + 13.0, 0, {"text": "HALCYON INSTITUTE\nFOR SLEEP RESEARCH\nA MERIDIAN ATOMICS COMPANY"}))
	L.append(R("sign", H7.x + 7.0, H7.y - 9.0, 2, {"text": "HAVEN 7\nAUTHORITY PERSONNEL ONLY\nTHE KEEPERS KEEP"}))
	L.append(R("sandbags", H7.x - 4.0, H7.y - 8.0, 0, {"len": 4.0, "yaw": 0.2}))
	L.append(R("kit", H7.x + 3.5, H7.y - 7.0, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("chest", H7.x - 4.4, H7.y - 6.4, 0, {"id": "h7_door_cache", "tier": "uncommon"}))
	L.append(R("chest", H7.x + 17.0, H7.y + 3.0, 0, {"id": "h7_vault", "tier": "rare", "y": Game.height(H7.x, H7.y - 2.0) - H7_DEPTH + 0.1}))
	L.append(R("chest", 1164 + 17.5, -790 + 2.6, 0, {"id": "silo_crew", "tier": "rare", "y": Game.height(1164, -790) - SILO_DEPTH + 0.1}))
	for i in 14:
		var a := i * 2.4
		var r := 30.0 + fmod(i * 13.7, 40.0)
		L.append(R("shards", 1150 + cos(a) * r, -790 + sin(a) * r, 0, {"seed": i}))
	L.append(R("sign", 1150, -668, 0, {"text": "SILO 9\nRESTRICTED AREA\nUSE OF DEADLY FORCE AUTHORIZED"}))

# ---------------------------------------------------------------- setup: solids into the region, the world objects, then the meshes
# (called by main before it builds colliders, so the walls are in the collision and the navigation from the start)
static func prepare() -> void:
	if Game.area != "world" or Game.region.get("frontier", false):
		return
	Game.region["frontier"] = true
	for d in layout():
		for s in _solids_of(d):
			Game.region.solids.append(s)
		if String(d.k) == "glasshouse":
			var gb := Basis(Vector3.UP, int(d.r) * PI * 0.5)
			for i in 2:
				var lp: Vector3 = gb * Vector3((-1.0 if i == 0 else 1.0) * (float(d.get("w", 8.0)) * 0.5 - 1.0), 0, -0.5)
				Game.W.get_or_add("points", []).append({"id": Gardens.bid(d) + "_%d" % i, "x": float(d.x) + lp.x, "z": float(d.z) + lp.z, "y": _ground(d) + 0.66, "r": 3.2})
		if String(d.k) == "garden":
			Game.W.get_or_add("points", []).append({"id": Gardens.bid(d), "x": float(d.x), "z": float(d.z), "y": _ground(d) + garden_top(d), "r": maxf(float(d.get("w", 3.0)), float(d.get("d", 2.0))) * 0.6 + 0.6})
		match String(d.k):
			"chest":
				var c := {"id": String(d.id), "tier": String(d.tier), "x": float(d.x), "z": float(d.z), "y": (float(d.y) if d.has("y") else Game.height(d.x, d.z)) + 0.2}
				# (build 38) what's in it for certain, and its name (an Ashborn family's bundle, with its story in it)
				for k in ["fixed", "name", "plain"]:
					if d.has(k):
						c[k] = d[k]
				if d.get("owned", false):
					c["owned"] = true
				Game.W.get_or_add("chests", []).append(c)
			"bench":
				# (build 53: "some work benches you can't use") one up on a building's floor (the Spire's) was counted at
				# the ground's height, thirty metres under it, and never offered
				Game.W.get_or_add("benches", []).append({"x": float(d.x), "z": float(d.z), "y": float(d.y) if d.has("y") else Game.height(d.x, d.z)})
			"halcyon":
				var hg := _ground(d)
				for pt in [["hl_down", float(d.x) + 10.5, float(d.z) + 0.3, hg + 0.1, 1.5], ["hl_out_at", float(d.x) + 10.5, float(d.z) + 1.9, hg + 0.1, 0.01]]:
					Game.W.get_or_add("points", []).append({"id": pt[0], "x": pt[1], "z": pt[2], "y": pt[3], "r": pt[4], "yaw": PI})
			"halcyon_in":
				var hy2 := float(d.y)
				for pt in [["hl_in_at", -3.6, -3.7, 0.0, PI, 1.5], ["hl_up", -3.6, -4.45, 1.3, 0.0, 1.75], ["hl_power", -8.6, 3.2, 1.5, 0.0], ["hl_brain", 44.6, 0.0, 2.0, 0.0],
						["hl_arden", 18.5, 3.4, 1.4, 0.0], ["hl_pod13", 47.0, 10.4, 1.6, 0.0], ["hl_pod13_at", 47.0, 9.0, 0.01, 0.0], ["hl_board", 29.0, -16.8, 1.5, 0.0],
						["hl_end", 47.0, 2.6, 1.6, 0.0]]:
					Game.W.get_or_add("points", []).append({"id": pt[0], "x": float(d.x) + float(pt[1]), "z": float(d.z) + float(pt[2]), "y": hy2 + 0.1 + (float(pt[5]) if pt.size() > 5 else 0.0), "r": float(pt[3]) if float(pt[3]) > 0.0 else 0.01, "yaw": float(pt[4])})
			"cotter":
				var cb := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
				for pt in [["hm_journal", COTTER_DESK + Vector3(0, 0, 0.5)], ["hm_cellar", COTTER_HATCH + Vector3(0, 0, -0.9)]]:
					var lo: Vector3 = cb * (pt[1] as Vector3)
					Game.W.get_or_add("points", []).append({"id": pt[0], "x": float(d.x) + lo.x, "z": float(d.z) + lo.z, "y": _ground(d) + 0.1, "r": 1.6})
			"townhouse":
				# (build 51) the Calloway house's papers (tools/story/story51.mjs)
				var tg := _ground(d)
				var tb := Basis(Vector3.UP, int(d.r) * PI * 0.5)
				for pt in [["dw_cal_ledger", 2.8, -3.4, 0.16], ["dw_cal_note", 1.5, 4.9, 0.16], ["dw_cal_letters", -2.0, -3.1, TH_F2],
						["dw_cal_photo", 2.6, -3.2, TH_F2], ["dw_cal_board", 0.2, 1.2, TH_F2]]:
					var lo: Vector3 = tb * Vector3(pt[1], 0, pt[2])
					Game.W.get_or_add("points", []).append({"id": pt[0], "x": float(d.x) + lo.x, "z": float(d.z) + lo.z, "y": tg + float(pt[3]) + 0.1, "r": 1.5})
			"silo_shaft":
				var sy := float(d.y)
				var cap := Game.height(float(d.x), float(d.z))
				for pt in [["silo_down", float(d.x), float(d.z) - 5.8, cap + 1.1], ["silo_bottom", float(d.x) + 18.6, float(d.z), sy + 0.1],
						["silo_term", float(d.x) + 13.0, float(d.z) - 2.9, sy + 0.1], ["silo_missile", float(d.x) + 2.3, float(d.z) + 0.42, sy + 0.1]]:
					Game.W.get_or_add("points", []).append({"id": pt[0], "x": pt[1], "z": pt[2], "y": pt[3], "r": 2.0})
			"haven7_in":
				var hy := float(d.y)
				var gy := Game.height(float(d.x), float(d.z) - 2.0)
				# (build 51) the door's crack, in the tunnel (the outside is turned half round: local (x, z) is world
				# (-x, -z)); and inside, the inner face of the door
				var gyd := gy
				var crack := Vector2(float(d.x) - H7_GAP.x, float(d.z) - H7_GAP.y)
				Game.W.get_or_add("points", []).append({"id": "h7_door_at", "x": float(d.x), "z": float(d.z) - 1.4, "y": gyd + 0.1, "r": 1.0, "yaw": 0.0})
				Game.W.get_or_add("points", []).append({"id": "h7_inside_at", "x": float(d.x) - 3.0, "z": float(d.z), "y": hy + 0.1, "r": 1.0, "yaw": -PI * 0.5})
				for pt in [["h7_door", crack.x, crack.y, gyd + 0.1], ["h7_inside", float(d.x) - 3.9, float(d.z), hy + 0.1],
						["h7_console", float(d.x) + 35.0, float(d.z) - 3.4, hy + 0.1], ["h7_proctor", float(d.x) + 39.0, float(d.z) + 2.6, hy + 0.1],
						["h7_mural", float(d.x) + 17.0, float(d.z) - 4.8, hy + 0.1]]:
					Game.W.get_or_add("points", []).append({"id": pt[0], "x": pt[1], "z": pt[2], "y": pt[3], "r": 2.0})
			"highrise":
				# (build 38) the Spire's stairs: lobby to the hall, hall to the roof, and back
				if d.has("open"):
					var sg := spire_ground()
					for pt in [["spire_up", 10.4, 0.6, sg + 0.2], ["spire_down", 10.0, 8.4, sg + SPIRE_HALL_Y0 + 0.2],
							["spire_up2", 7.6, 8.4, sg + SPIRE_HALL_Y0 + 0.2], ["spire_down2", 10.0, 8.4, sg + SPIRE_HALL2_Y0 + 0.2],
							["spire_roof", 7.6, 8.4, sg + SPIRE_HALL2_Y0 + 0.2], ["spire_roof_down", 0.0, 0.0, sg + 44.2 + 0.3]]:
						var at := spire_at(float(pt[1]), float(pt[2]))
						Game.W.get_or_add("points", []).append({"id": pt[0], "x": at.x, "z": at.y, "y": float(pt[3]), "r": 2.2})
					# (build 44) the elevator's doors, one a level: stand at one and call it
					for pt in [["spire_lift_l", sg + 0.2], ["spire_lift_a", sg + SPIRE_HALL_Y0 + 0.2], ["spire_lift_b", sg + SPIRE_HALL2_Y0 + 0.2], ["spire_lift_r", sg + 44.2 + 0.3 + 0.2],
							["spire_lift_s", sg + SPIRE_SEV_Y0 + 0.2]] + SpireFloors.FLOORS.values().map(func(v): return [v[3], sg + float(v[0]) + 0.2]):
						var la := spire_at(LIFT_AT.x, LIFT_AT.y)
						# (build 74: "elevator calls can't see menu at varying floors") the spot was a point on the
						# floor 1.2 m out from the doors, found only by looking down at it from a step back: at the
						# doors, at the call button, or just off the car (where the lift leaves you, on the spot
						# itself) there was no prompt. Now anywhere within 1.6 m of it, whichever way you face.
						Game.W.get_or_add("points", []).append({"id": pt[0], "x": la.x, "z": la.y, "y": float(pt[1]), "r": 2.2, "pr": 1.6})
					# (build 50) the seventh's places, and Pell's key ring by the workshop on ten
					for k in SEV_PTS:
						var sa := spire_at(SEV_PTS[k].x, SEV_PTS[k].y)
						Game.W.get_or_add("points", []).append({"id": k, "x": sa.x, "z": sa.y, "y": sg + SPIRE_SEV_Y0 + 0.26, "r": 1.6})
					Game.W.get_or_add("pickups", []).append_array(SpireFloors.finds(sg))
					var ka := spire_at(-0.6, 4.0)
					Game.W.get_or_add("points", []).append({"id": "sv_keyring", "x": ka.x, "z": ka.y, "y": sg + SPIRE_HALL2_Y0 + 0.26, "r": 1.6})

func setup(m) -> void:
	main = m
	var t0 := Time.get_ticks_usec()
	setup_done.connect(func(): print("FRONTIER setup %.0f ms, %d sites" % [(Time.get_ticks_usec() - t0) / 1000.0, get_child_count()]), CONNECT_ONE_SHOT)
	if Game.region.has("lake"):
		add_child(_lake(Game.region.lake))
	# (build 43, the performance overhaul) the valley's six hundred-odd built places are no longer all built at load:
	# what's near you is, the rest a few at a time as you come within sight of them, nearest first, and what you've
	# left far behind is taken down again (and put back up when you return). The ground-standing walls are the
	# region's own solid list either way, so nothing walks through a place that isn't drawn yet.
	stream = not _all_at_once()
	var sp: Vector3 = m.start_pos if "start_pos" in m else Vector3.ZERO
	for d in layout() + ValleyDress.pieces():
		if stream and Vector2(float(d.x) - sp.x, float(d.z) - sp.z).length() > NEAR_R:
			_todo.append(d)
			continue
		_make(d)
	setup_done.emit()

const NEAR_R := 480.0           # built before you see anything (as far as anything is drawn)
const BUILD_R := 480.0          # built as you come this close (past what's drawn at the furthest setting)
const DROP_R := 720.0           # taken down when you're this far away
const PINNED := ["campfire", "seat", "kit", "chest", "bench"]
static var stream := true
var _todo: Array = []           # layout entries not standing yet
var _built: Array = []          # [node, d] that may be taken down
var _sort_t := 0.0
var _drop_i := 0

# the scripted checks look the whole valley over: everything stands from the start for them (but the b43 check)
static func _all_at_once() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--b43test" or a == "--stream":
			return false
		if a.ends_with("test") or a.begins_with("--celltest") or a == "--perf" or a == "--nostream":
			return true
	return false

func _make(d: Dictionary) -> void:
	var n := build(d)
	if n == null:
		return
	add_child(n)
	n.global_position = Vector3(float(d.x), _ground(d), float(d.z))
	n.rotation.y = int(d.r) * PI * 0.5
	# (build 66: "place on base map on hill floating objects") a loose thing on a slope lies along it
	var tilt := settle_tilt(d)
	if tilt != Basis.IDENTITY:
		n.basis = tilt * n.basis
	n.set_meta("k", String(d.k))
	_after(n, d)
	# (build 42, performance: "keep interiors loaded separately") what's built up on a tower's floors, the
	# Spire's shops and rooms storeys above the street, is drawn only when you're up on that floor or the one
	# next to it, close by; from the street it's hidden behind the walls anyway
	if d.has("y") and float(d.y) - Game.height(float(d.x), float(d.z)) > 3.0 and String(d.k) != "silo_shaft":
		_upper.append([n, Vector3(float(d.x), float(d.y), float(d.z))])
	# (build 77, performance) and what's dug in under the ground, Haven 7's rooms and Halcyon's, 80,000 triangles drawn
	# from 380 m off under a hillside: only once you're close, or down at their depth
	elif d.has("y") and float(d.y) - Game.height(float(d.x), float(d.z)) < -3.0:
		_below.append([n, Vector3(float(d.x), float(d.y), float(d.z))])
	# a place whose seats and hearths the townsfolk have been told about stays up
	if stream and not String(d.k) in PINNED and not n.has_meta("pinned"):
		_built.append([n, d])

func _stream(dt: float) -> void:
	if not stream or Game.player == null or (_todo.is_empty() and _built.is_empty()):
		return
	var pp: Vector3 = Game.player.global_position
	var t0 := Time.get_ticks_usec()
	_sort_t -= dt
	if pp.distance_squared_to(_last_pp) > 900.0:
		_sort_t = 0.0      # (you've been put down somewhere else)
	_last_pp = pp
	if _sort_t <= 0.0 and not _todo.is_empty():
		_sort_t = 0.6
		_todo.sort_custom(func(a, b): return Vector2(float(a.x) - pp.x, float(a.z) - pp.z).length_squared() < Vector2(float(b.x) - pp.x, float(b.z) - pp.z).length_squared())
	var lsv := LoadScreen._it != null and is_instance_valid(LoadScreen._it) and LoadScreen._it.visible
	var budget := 40000 if lsv else 2500
	while not _todo.is_empty() and Time.get_ticks_usec() - t0 < budget:
		var d: Dictionary = _todo[0]
		if Vector2(float(d.x) - pp.x, float(d.z) - pp.z).length() > BUILD_R:
			break
		_todo.pop_front()
		_make(d)
		built_n += 1
	# a few of the standing ones looked at each frame: far enough behind you, down they come
	for i in mini(6, _built.size()):
		_drop_i = (_drop_i + 1) % _built.size()
		var e: Array = _built[_drop_i]
		var d: Dictionary = e[1]
		if Vector2(float(d.x) - pp.x, float(d.z) - pp.z).length() > DROP_R:
			var n = e[0]
			if is_instance_valid(n):
				_upper = _upper.filter(func(u): return u[0] != n)
				_below = _below.filter(func(u): return u[0] != n)
				(n as Node).queue_free()
			_built.remove_at(_drop_i)
			_todo.append(d)
			dropped_n += 1
			if _built.is_empty():
				break
	Prof.add("frontier_stream", Time.get_ticks_usec() - t0)

var _last_pp := Vector3.ZERO
# how much of what stands round you isn't up yet (the loading screen waits for it)
func owing(r := 190.0) -> int:
	if not stream or Game.player == null:
		return 0
	var pp: Vector3 = Game.player.global_position
	var n := 0
	for d in _todo:
		if absf(float(d.x) - pp.x) < r and absf(float(d.z) - pp.z) < r:
			n += 1
	return n

var built_n := 0
var dropped_n := 0

signal setup_done

var _upper: Array = []
var _below: Array = []
var _upper_t := 0.0
var _bed_t := 0.0
func _process(dt: float) -> void:
	_stream(dt)
	_bed_t -= dt
	if _bed_t <= 0.0:
		_bed_t = 2.0
		Gardens.tick()
	_upper_t -= dt
	if _upper_t <= 0.0 and Game.main and Game.main.get("atmos"):
		ValleyDress.light(Game.main.atmos.night_f())
	if _upper_t > 0.0 or (_upper.is_empty() and _below.is_empty()) or Game.player == null:
		return
	_upper_t = 0.3
	var pp: Vector3 = Game.player.global_position
	for u in _below:
		var bn = u[0]          # (untyped: a freed one can be asked about)
		if not is_instance_valid(bn):
			continue
		var bat: Vector3 = u[1]
		var bon: bool = Vector2(pp.x - bat.x, pp.z - bat.z).length() < 110.0 or pp.y < bat.y + 10.0
		if bn.visible != bon:
			bn.visible = bon
	var in_spire: bool = absf(pp.x - SPIRE_C.x) < 11.8 and absf(pp.z - SPIRE_C.y) < 9.8 and pp.y > spire_ground() + 2.5
	for u in _upper:
		var n = u[0]
		if not is_instance_valid(n):
			continue
		var at: Vector3 = u[1]
		var on := Vector2(pp.x - at.x, pp.z - at.z).length() < 45.0 and absf(pp.y - at.y) < 8.5
		# (build 74, performance: 10 to 20 FPS on the Spire's floors on the phone) inside the Spire, only the floor
		# you're standing on: the slabs hide the ones above and below, which were drawn (lights, lettering and all)
		# a floor either side
		if in_spire and Vector2(at.x - SPIRE_C.x, at.z - SPIRE_C.y).length() < 15.0:
			on = absf(pp.y - at.y) < 3.0
		if n.visible != on:
			n.visible = on

# the reservoir: a flat sheet of water at its level, a little wider than the basin it fills (the shore hides the rest)
func _lake(L: Dictionary) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rx := float(L.rx) * 1.08
	var rz := float(L.rz) * 1.08
	var seg := 64
	var rings := 6
	for r in rings:
		var f0 := float(r) / rings
		var f1 := float(r + 1) / rings
		for k in seg:
			var a0 := k * TAU / seg
			var a1 := (k + 1) * TAU / seg
			var ps := [Vector3(cos(a0) * rx * f0, 0, sin(a0) * rz * f0), Vector3(cos(a1) * rx * f0, 0, sin(a1) * rz * f0),
				Vector3(cos(a1) * rx * f1, 0, sin(a1) * rz * f1), Vector3(cos(a0) * rx * f1, 0, sin(a0) * rz * f1)]
			var up := Vector3.UP
			var w := Color.WHITE
			Flora.tri(st, [ps[0], ps[1], ps[2]], [up, up, up], [w, w, w])
			Flora.tri(st, [ps[0], ps[2], ps[3]], [up, up, up], [w, w, w])
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/lake.gdshader")
	mat.set_shader_parameter("radii", Vector2(float(L.rx), float(L.rz)))
	mat.set_shader_parameter("centre", Vector2(float(L.x), float(L.z)))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(float(L.x), float(L.y), float(L.z))
	return mi

# the floor under a spot, if it's inside one of the buildings (people and things placed indoors stand on it)
static func floor_at(x: float, z: float, upper = false) -> float:
	if Game.area != "world":
		return -INF
	# (build 38) someone who lives upstairs (in the Spire's hall) stands on the raised floor, not the lobby under it;
	# (build 39) upper 2: the hall above that
	var lvl := int(upper)
	if lvl >= 2:
		var best := -INF
		for d in layout():
			if d.has("y") and String(d.k) in ["shack", "hall"]:
				var bw := float(d.get("w", 2.0)) * 0.5
				var bd := float(d.get("d", 2.0)) * 0.5
				if int(d.r) % 2 == 1:
					var bt := bw
					bw = bd
					bd = bt
				if absf(x - float(d.x)) < bw and absf(z - float(d.z)) < bd:
					best = maxf(best, float(d.y) + 0.16)
		if best > -INF:
			return best
	if lvl == 1:
		var low := INF
		for d in layout():
			if d.has("y") and String(d.k) in ["shack", "hall"]:
				var uw := float(d.get("w", 2.0)) * 0.5
				var ud := float(d.get("d", 2.0)) * 0.5
				if int(d.r) % 2 == 1:
					var ut := uw
					uw = ud
					ud = ut
				if absf(x - float(d.x)) < uw and absf(z - float(d.z)) < ud:
					low = minf(low, float(d.y) + 0.16)
		if low < INF:
			return low
	for d in layout():
		if not String(d.k) in ["shack", "hall", "cabin", "hospital", "longhouse", "ruin", "outhouse", "highrise", "blockhouse", "garage", "reactor_hall", "townhouse"]:
			continue
		var w := float(d.get("w", 2.0)) * 0.5
		var dd := float(d.get("d", 2.0)) * 0.5
		if int(d.r) % 2 == 1:
			var t := w
			w = dd
			dd = t
		if absf(x - float(d.x)) < w and absf(z - float(d.z)) < dd:
			return _ground(d) + (0.12 if String(d.k) in ["hospital", "ruin", "highrise", "blockhouse", "garage", "reactor_hall"] else 0.16)
	return -INF

# the ground a building stands on: the highest point under its footprint, so no floor is ever buried
# (build 66) loose things set straight down on the ground: chairs, crates, chests, tables, scrap, wrecks and the
# like. Each was set level at the height of the ground under its middle, so on a hillside its downhill side stood
# off the slope (a sofa, a cabinet and a crate stack by a camp on a hill, hanging in the air). Now it lies along the
# slope under it (to 22 degrees; steeper than that it digs its uphill edge in instead).
const SETTLE_TILT := ["seat", "chest", "bench", "crates", "table", "scrap", "kit", "generator", "watertank", "sandbags", "rubble",
	"remains", "log_seat", "campfire", "pump", "barrels", "strongbox", "rack", "cage", "tripod", "furnace", "shards", "post"]
static func settle_r(d: Dictionary) -> float:
	var k := String(d.k)
	if d.has("w") or d.has("d"):
		return clampf(maxf(float(d.get("w", 1.0)), float(d.get("d", 1.0))) * 0.5, 0.4, 3.0)
	if k == "kit":
		return clampf(float(d.get("len", 1.6)) * 0.5, 0.4, 3.0)
	return {"seat": 0.6, "chest": 0.5, "bench": 0.9, "log_seat": 1.0, "campfire": 0.7, "post": 0.2}.get(k, 0.8)

static func settle_tilt(d: Dictionary) -> Basis:
	if not String(d.k) in SETTLE_TILT or d.has("y") or d.get("level", false):
		return Basis.IDENTITY
	# (a wreck long enough to be settled into the slope already, build 19)
	if String(d.k) == "kit" and float(d.get("len", 1.0)) > 2.5:
		return Basis.IDENTITY
	var r := settle_r(d)
	var x := float(d.x)
	var z := float(d.z)
	var gx := (Game.height(x + r, z) - Game.height(x - r, z)) / (2.0 * r)
	var gz := (Game.height(x, z + r) - Game.height(x, z - r)) / (2.0 * r)
	if absf(gx) * r < 0.06 and absf(gz) * r < 0.06:
		return Basis.IDENTITY
	var nrm := Vector3(-gx, 1.0, -gz).normalized()
	var ang := minf(acos(clampf(nrm.y, -1.0, 1.0)), deg_to_rad(22.0))
	var ax := Vector3.UP.cross(nrm)
	if ax.length() < 1e-5:
		return Basis.IDENTITY
	return Basis(ax.normalized(), ang)

static func _ground(d: Dictionary) -> float:
	var w := float(d.get("w", 2.0)) * 0.5
	var dd := float(d.get("d", 2.0)) * 0.5
	if int(d.r) % 2 == 1:
		var t := w
		w = dd
		dd = t
	if d.has("y"):
		return float(d.y)
	var x := float(d.x)
	var z := float(d.z)
	# a tent, a shrine or a parked wreck settles into a slope rather than standing on its highest corner (build 19)
	if String(d.k) in ["tent", "shrine"] or (String(d.k) == "kit" and float(d.get("len", 1.0)) > 2.5):
		var rr := 1.8 if String(d.k) != "kit" else float(d.len) * 0.4
		var lo := Game.height(x, z)
		for i in 8:
			lo = minf(lo, Game.height(x + cos(i * TAU / 8.0) * rr, z + sin(i * TAU / 8.0) * rr))
		return (lo + Game.height(x, z)) * 0.5 if String(d.k) == "kit" else lo + 0.04
	match String(d.k):
		"palisade", "campfire", "kit", "seat", "post", "log_seat", "chest", "bench", "sign", "snag", "totem", "tipi", "banner", "shards", "rubble", "ufo", "crater", "remains", \
				"fence", "pump", "canopy", "sandbags", "washline", "crates", "watertank", "table", "scrap", "lamp", "tripod", "tarp", "generator", "antenna", "board", "lights", "garden":
			return Game.height(x, z)
	var g := -INF
	for p in [Vector2(-w, -dd), Vector2(w, -dd), Vector2(-w, dd), Vector2(w, dd), Vector2.ZERO]:
		g = maxf(g, Game.height(x + p.x, z + p.y))
	# (build 47: "clipping of sand in green house") a hump of ground between the corners came up through the floor:
	# the floor now clears the whole footprint, sampled every metre or so, not just its corners
	var nx := maxi(2, int(ceilf(w * 2.0 / 1.2)))
	var nz := maxi(2, int(ceilf(dd * 2.0 / 1.2)))
	for i in nx + 1:
		for j in nz + 1:
			g = maxf(g, Game.height(x - w + w * 2.0 * i / nx, z - dd + dd * 2.0 * j / nz) - 0.1)
	return g

# how far the ground falls away under a building from the floor it stands on (its footing goes down that far)
static func _sink(d: Dictionary) -> float:
	if d.has("y") or not d.has("w"):
		return 0.0
	var w := float(d.get("w", 2.0)) * 0.5
	var dd := float(d.get("d", 2.0)) * 0.5
	if int(d.r) % 2 == 1:
		var t := w
		w = dd
		dd = t
	var lo := INF
	for p in [Vector2(-w, -dd), Vector2(w, -dd), Vector2(-w, dd), Vector2(w, dd), Vector2(0, -dd), Vector2(0, dd), Vector2(-w, 0), Vector2(w, 0)]:
		lo = minf(lo, Game.height(float(d.x) + p.x, float(d.z) + p.y))
	return maxf(0.0, _ground(d) - lo)

# the walls standing on the ground, as world boxes for the region's solid list [x0, x1, z0, z1, y0, y1]
static func _solids_of(d: Dictionary) -> Array:
	var kit := Kit.new()
	kit.solids_only = true
	_shape(kit, d)
	var out: Array = []
	var g := _ground(d)
	var b := Basis(Vector3.UP, int(d.r) * PI * 0.5)
	for s in kit.solids:
		var ab: AABB = s
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for i in 8:
			var p: Vector3 = b * ab.get_endpoint(i)
			lo = lo.min(p)
			hi = hi.max(p)
		# (build 44: "props and invisible barriers seem to be in the way") a room built up on one of the Spire's floors
		# stood on its own floor, but its walls' solids ran from the bottom of the world up: through the lobby and every
		# floor under it. Raised places' solids start where they stand.
		var bot := -999.0
		if d.has("y") and float(d.y) - Game.height(float(d.x), float(d.z)) > 1.5:
			bot = snappedf(g + lo.y - 0.05, 0.001)
		# (build 47: "silo interior still has invisible barriers") what stands on the ground over something built
		# underneath (the silo's cap over its shaft, Haven 7's door over its halls) stops at the ground
		if String(d.k) in ["silo", "haven7"]:
			bot = snappedf(g + lo.y - 1.5, 0.001)
		out.append([snappedf(d.x + lo.x, 0.001), snappedf(d.x + hi.x, 0.001), snappedf(d.z + lo.z, 0.001), snappedf(d.z + hi.z, 0.001), bot, snappedf(g + hi.y, 0.001)])
	return out

func build(d: Dictionary) -> Node3D:
	var k := String(d.k)
	match k:
		"campfire":
			# build 22: in a pit of stones or bricks, a stove, a drum or a cross of logs, not straight on the dirt
			var pk := String(d.get("pit", FireFX.pit_kind(float(d.x), float(d.z))))
			if float(d.get("s", 1.0)) < 0.4 and not d.has("pit"):
				pk = "logs"
			var cf := FireFX.make_pit(float(d.get("s", 1.0)), pk)
			fires.append([cf, float(d.get("s", 1.0))])
			return cf
		"seat":
			return Furniture.make(String(d.id), true)
		"kit":
			var kn := Furniture.make(String(d.id), false, 0)
			var ab := Furniture.aabb(String(d.id))
			var sc := float(d.get("len", 2.0)) / maxf(0.1, maxf(ab.size.x, ab.size.z))
			for c in kn.get_children():
				(c as Node3D).scale = Vector3.ONE * sc
				for mi in (c as Node).find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).visibility_range_end = 160.0
			kn.rotation.y = float(d.get("yaw", 0.0))
			var kb := StaticBody3D.new()
			kb.collision_layer = 1
			var kcs := CollisionShape3D.new()
			var kbs := BoxShape3D.new()
			kbs.size = (ab.size * sc).max(Vector3(0.1, 0.1, 0.1))
			kcs.shape = kbs
			kcs.position = ab.get_center() * sc
			kb.add_child(kcs)
			kn.add_child(kb)
			if d.get("burnt", false):
				for mi in kn.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).material_override = _mat("burnt")
			var holder := Node3D.new()
			holder.add_child(kn)
			return holder
		"chest":
			return Furniture.make("treasure_chest", false, 1)
		"trod":
			return Yards.trod(d)
		"bench":
			var fg := Forge.new()
			var bn: Node3D = fg.build("bench", -1)
			fg.free()
			return bn
	var kit := Kit.new()
	kit.wear = wear_of(d)
	_shape(kit, d)
	var root := Node3D.new()
	root.name = "FR_" + k
	if k == "tent" and d.has("yaw"):
		var turned := Node3D.new()
		turned.rotation.y = float(d.yaw)
		root.add_child(turned)
		kit.commit(turned)
		return root
	kit.commit(root)
	return root

# (build 35) how weathered a piece is by where it stands: what people live in and look after gets less of it
const KEPT := ["shack", "hall", "stall", "garden", "washline", "lamp", "table", "board", "lights", "canopy_town", "post", "sign", "tent", "longhouse", "tipi", "pier", "boat", "furnace", "bench", "chest"]
const LEFT := ["ruin", "rubble", "remains", "highrise", "garage", "pump", "canopy", "blockhouse", "silo", "shards", "crater", "scrap", "kit", "wreck", "tower", "outhouse"]
static func wear_of(d: Dictionary) -> float:
	if d.has("wear"):
		return float(d.wear)
	var k := String(d.k)
	if k in LEFT:
		return 1.05 if bool(d.get("broken", true)) else 0.9
	if k in KEPT:
		return 0.55 if String(d.get("role", "")) != "" or k in ["stall", "garden", "lamp", "lights", "board"] else 0.7
	return 0.8

# things added once the building stands in the world: its furniture, lights, signs, people's seats
# Loose things down onto the ground (build 24: a truck stood on the high side of a slope with its far wheels in the
# air, a rocking chair hovered over a hilltop): a vehicle (a kit piece longer than 2.5 m) is laid on the slope, its
# wheels on the ground all round; anything smaller standing by itself comes down to the lowest ground under it.
const SETTLE := ["seat", "bench", "table", "chest", "crates", "log_seat", "generator", "watertank", "scrap", "lamp",
	"tripod", "post", "board", "pump", "strongbox", "rack", "cage", "kit", "sign", "antenna"]
func _settle(n: Node3D, d: Dictionary) -> void:
	var k := String(d.k)
	if d.has("y") or not k in SETTLE:
		return
	if k == "kit" and float(d.get("len", 1.0)) > 2.5 and n.get_child_count() > 0:
		var kn := n.get_child(0) as Node3D
		var id := String(d.id)
		var ab := Furniture.aabb(id)
		var sc := float(d.get("len", 2.0)) / maxf(0.1, maxf(ab.size.x, ab.size.z))
		var hx := ab.size.x * sc * 0.42
		var hz := ab.size.z * sc * 0.42
		var cx := ab.get_center().x * sc
		var cz := ab.get_center().z * sc
		var yaw := float(d.get("yaw", 0.0))
		var wb := Basis(Vector3.UP, yaw + int(d.r) * PI * 0.5)
		var o := n.global_position
		var h := func(lx: float, lz: float) -> float:
			var w: Vector3 = wb * Vector3(cx + lx, 0, cz + lz)
			return Game.height(o.x + w.x, o.z + w.z)
		var hxp: float = h.call(hx, 0.0)
		var hxn: float = h.call(-hx, 0.0)
		var hzp: float = h.call(0.0, hz)
		var hzn: float = h.call(0.0, -hz)
		var sx := clampf((hxp - hxn) / (2.0 * hx), -0.3, 0.3)
		var sz := clampf((hzp - hzn) / (2.0 * hz), -0.3, 0.3)
		var mid := (hxp + hxn + hzp + hzn) * 0.25
		kn.basis = Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), atan(sx)) * Basis(Vector3(1, 0, 0), -atan(sz))
		# sunk a hand's breadth, the way a wreck's tyres sit in the dirt
		n.global_position.y = mid - 0.06
		return
	# anything else: its lowest point onto the lowest ground under its footprint
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if g.mesh == null:
			continue
		var b := g.global_transform * g.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.x > 7.0 or box.size.z > 7.0:
		return
	var lo := INF
	for fx in [0.15, 0.5, 0.85]:
		for fz in [0.15, 0.5, 0.85]:
			lo = minf(lo, Game.height(box.position.x + box.size.x * fx, box.position.z + box.size.z * fz))
	var gap := box.position.y - lo
	if gap > 0.03:
		n.global_position.y -= minf(gap - 0.01, 0.8)

func _after(n: Node3D, d: Dictionary) -> void:
	_settle(n, d)
	var k := String(d.k)
	if k == "yard":
		Yards.after(n, d)
	if k == "garden" or k == "glasshouse":
		Gardens.attach(n, d)
	if k == "halcyon_in":
		var hl: Node3D = load("res://scripts/halcyon.gd").new()
		hl.name = "Halcyon"
		n.add_child(hl)
	if k == "halcyon":
		# the stairhead's door: shut, and cracks open when you go down
		var hd := PassDoor.make(2.3, 2.4, "steel")
		hd.position = Vector3(10.5, 0.02, -2.0 + 1.6)
		n.add_child(hd)
	# (build 75) the Spire's own lettering: its floor numbers by the lift, the lobby's directory and rent window
	if k == "highrise" and bool(d.get("lift", false)):
		SpireFloors.tower_labels(n, d)
	if k == "spirefloor":
		var sfl := SpireFloors.new()
		sfl.name = "SpireFloor"
		sfl.f = int(d.get("f", 2))
		n.add_child(sfl)
	if k == "seventh":
		var sv := Seventh.new()
		sv.name = "Seventh"
		n.add_child(sv)
	if k == "hollowmouth":
		var hm := Hollowmouth.new()
		hm.name = "Hollowmouth"
		hm.setup(d)
		n.add_child(hm)
	if k == "campfire":
		n.global_position.y = Game.height(n.global_position.x, n.global_position.z)
		if main and main.town:
			main.town.add_fire(n.global_position, float(d.get("s", 1.0)))
		return
	if k == "ufo":
		_ufo_after(n, d)
		return
	if k == "crater":
		_crater_after(n, d)
		return
	if k == "seat" and main and main.town:
		main.town.add_piece("fr_" + str(roundi(float(d.x))), String(d.id), n)
		return
	if k == "sign":
		# (build 66) each made by whoever put it up, with what the place is known for on top (RoadSign); they were all
		# two logs and a plank
		RoadSign.build(n, d)
		return
	if d.has("sign"):
		_sign_board(n, d)
	if d.has("role"):
		_furnish(n, d)

func _sign_board(n: Node3D, d: Dictionary) -> void:
	# (build 32) fixed to the front wall under the eaves, made by hand: painted planks, scrap letters or neon (Signs);
	# it was a crisp white label hanging in the air over the roof
	var w := float(d.get("w", 6))
	var dd := float(d.get("d", 5))
	var h := float(d.get("h", 3.4 if d.k == "hall" else 2.7))
	var role := String(d.get("role", ""))
	var sd := hash(String(d.sign) + str(roundi(float(d.x))))
	var y := h - (0.62 if d.k == "hall" else 0.42)
	var z := dd * 0.5 + 0.04
	# (build 35) a tower's sign over its street door, not up at the roofline forty metres up
	if d.k == "highrise":
		y = 3.35
		z = dd * 0.5 + 0.22
	# (build 35) a hall's on its false front, over the porch roof (it was under the eaves, where the porch roof cut
	# through it)
	if d.k == "hall":
		y = h + 0.72
		z = dd * 0.5 + 0.11
	# (build 45) a place can say how its sign is made (Greenreach paints its own; nobody there runs neon)
	Signs.board(n, String(d.sign), Vector3(0, y, z), minf(w * 0.8, 4.2), String(d.get("sign_style", Signs.style_for(role, String(d.sign), sd))), sd)
	# and a little neon by the door of the places that keep late hours, on the side wall at the front corner
	var accent := {"bar": "BAR", "snack": "EAT", "shop": "OPEN", "clinic": "+", "casino": "CHITS"}
	if accent.has(role) and absi(sd) % 4 != 0 and not d.has("sign_style"):
		var t: String = accent[role]
		if role == "shop" and absi(sd) % 3 == 0:
			t = "TRADE"
		Signs.board(n, t, Vector3(w * 0.5 + 0.03, 1.95, dd * 0.5 - 0.55), 1.2, "neon", sd + 7, PI * 0.5)

# ---------------------------------------------------------------- the rooms inside
func _put(n: Node3D, id: String, at: Vector3, yaw: float, seat := false) -> Node3D:
	var f := Furniture.make(id, true)
	n.add_child(f)
	f.position = at
	f.rotation.y = yaw
	if seat and main and main.town:
		main.town.add_piece("fr_" + n.name, id, f)
		n.set_meta("pinned", true)
	return f

func _furnish(n: Node3D, d: Dictionary) -> void:
	var w := float(d.get("w", 6))
	var dd := float(d.get("d", 5))
	var hw := w * 0.5 - 0.35
	var hd := dd * 0.5 - 0.35
	var fl := 0.16
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.56)
	l.light_energy = 1.7
	l.omni_range = maxf(w, dd) * 1.05
	l.omni_attenuation = 1.2
	l.position = Vector3(0, float(d.get("h", 3.4 if d.k == "hall" else 2.7)) - 0.5, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 10.0
	n.add_child(l)
	match String(d.role):
		"player_home":
			# a house you can buy: dressed by Homes to what you've done with it (build 25)
			l.light_energy = 0.9
			Homes.adopt(String(d.home), n)
		"home":
			# a proper table to eat at (it was a knee-high side table with a lantern hovering over it: build 23)
			_cot(n, Vector3(-hw + 0.45, fl, -hd + 1.0), 0.0)
			_put(n, "WoodenTable_03", Vector3(hw - 0.85, fl, -hd + 0.4), 0.0)
			_put(n, "SchoolChair_01", Vector3(hw - 0.85, fl, -hd + 1.15), PI, true)
			_put(n, "Shelf_01", Vector3(hw - 0.2, fl, 0.75), -PI * 0.5)
			_put(n, "k:q_Barrel", Vector3(-hw + 0.4, fl, hd - 0.5), 0.0)
			_put(n, "Lantern_01", Vector3(hw - 0.5, fl + _top("WoodenTable_03"), -hd + 0.35), 0.0)
			_put(n, "wooden_bowl_01", Vector3(hw - 1.1, fl + _top("WoodenTable_03"), -hd + 0.45), 0.0)
		"shop":
			_counter(n, Vector3(0, fl, -0.2), w - 2.4)
			_put(n, "Shelf_01", Vector3(-hw + 1.2, fl, -hd + 0.2), 0.0)
			_put(n, "Shelf_01", Vector3(hw - 1.2, fl, -hd + 0.2), 0.0)
			_put(n, "k:s_box-large", Vector3(-hw + 0.5, fl, hd - 0.6), 0.3)
			_put(n, "k:q_Barrel", Vector3(hw - 0.5, fl, hd - 0.5), 0.0)
			_put(n, "metal_jug", Vector3(-0.6, fl + 1.05, -0.2), 0.0)
			_hang(n, "hanging_industrial_lamp", Vector3(0, 0, 0.8), d, l)
		"bar":
			_counter(n, Vector3(-1.5, fl, -hd + 1.6), 5.5)
			for i in 4:
				_put(n, "modern_bar_stool", Vector3(-3.6 + i * 1.3, fl, -hd + 2.5), PI, true)
			_put(n, "Shelf_01", Vector3(-3.0, fl, -hd + 0.2), 0.0)
			_put(n, "Shelf_01", Vector3(-0.6, fl, -hd + 0.2), 0.0)
			_put(n, "jug_01", Vector3(-2.2, fl + 1.02, -hd + 1.6), 0.0)
			_put(n, "WoodenTable_01", Vector3(3.2, fl, 0.6), PI * 0.5)
			_put(n, "SchoolChair_01", Vector3(2.2, fl, 0.6), PI * 0.5, true)
			_put(n, "SchoolChair_01", Vector3(4.2, fl, 0.6), -PI * 0.5, true)
			_put(n, "WoodenTable_02", Vector3(-3.4, fl, hd - 1.2), 0.0)
			_put(n, "GreenChair_01", Vector3(-3.4, fl, hd - 0.5), PI, true)
			_put(n, "dartboard", Vector3(hw + 0.2, 1.7, -1.5), -PI * 0.5)
			_hang(n, "lantern_chandelier_01", Vector3(0.5, 0, 0.5), d, l)
			_put(n, "k:q_Barrel", Vector3(1.6, fl, -hd + 0.6), 0.0)
		"clinic":
			_cot(n, Vector3(-hw + 0.45, fl, -hd + 1.0), 0.0)
			_cot(n, Vector3(-hw + 0.45, fl, hd - 1.2), 0.0)
			_put(n, "WoodenTable_03", Vector3(hw - 0.7, fl, -hd + 0.6), 0.0)
			_put(n, "brass_pot_01", Vector3(hw - 0.9, fl + 0.85, -hd + 0.6), 0.0)
			_put(n, "modern_sideboard", Vector3(hw - 0.3, fl, 0.6), -PI * 0.5)
			# the doctor's chair at her table, not out in the middle of the floor
			_put(n, "SchoolChair_01", Vector3(hw - 0.7, fl, -hd + 1.35), PI, true)
			_put(n, "vintage_oil_lamp", Vector3(hw - 0.25, fl + _top("WoodenTable_03"), -hd + 0.6), 0.0)
		"office":
			_put(n, "modern_desk", Vector3(0, fl, -hd + 0.7), 0.0)
			_put(n, "ArmChair_01", Vector3(0, fl, -hd + 0.2), 0.0, true)
			_put(n, "modern_bookshelf", Vector3(-hw + 0.2, fl, -0.5), PI * 0.5)
			_put(n, "ClassicNightstand_01", Vector3(hw - 0.3, fl, -hd + 0.4), 0.0)
			_put(n, "fancy_picture_frame_02", Vector3(0, 1.75, -hd - 0.15), 0.0)
			_put(n, "wall_clock", Vector3(hw - 1.4, 2.0, -hd - 0.15), 0.0)
			_put(n, "SchoolChair_01", Vector3(-0.8, fl, 0.6), PI, true)
		"workshop":
			_put(n, "WoodenTable_03", Vector3(hw - 0.7, fl, -hd + 0.6), 0.0)
			_put(n, "Drill_01", Vector3(hw - 0.9, fl + 0.85, -hd + 0.6), 0.0)
			_put(n, "k:q_Wheels_Stack", Vector3(hw - 0.7, fl, hd - 0.9), 0.0)
			_put(n, "k:q_Pipes", Vector3(hw - 0.6, fl, 0.6), 0.3)
			_hang(n, "caged_hanging_light", Vector3(0, 0, 0), d, l)
		"smoke":
			for i in 3:
				_put(n, "k:s_barrel-open", Vector3(-hw + 0.6 + i * 1.1, fl, -hd + 0.5), 0.0)
			_put(n, "WoodenTable_03", Vector3(hw - 0.8, fl, 0.0), PI * 0.5)
			var kk := Kit.new()
			for i in 5:
				kk.box("hide", Vector3(-hw + 0.8 + i * 1.2, 2.0, -0.5), Vector3(0.25, 0.6, 0.05), 0)
			kk.box("log", Vector3(0, 2.35, -0.5), Vector3(w - 0.6, 0.06, 0.06), 0)
			var kn := Node3D.new()
			n.add_child(kn)
			kk.commit(kn)
		"boats":
			_put(n, "WoodenTable_03", Vector3(-hw + 0.8, fl, -hd + 0.6), 0.0)
			_put(n, "k:q_Pipes", Vector3(hw - 0.7, fl, -hd + 0.7), 0.0)
			var kb := Kit.new()
			_boat(kb, {"yaw": 0.0}, Vector3(0.6, fl + 0.45, 0.6))
			var bn := Node3D.new()
			bn.rotation.y = PI * 0.5
			n.add_child(bn)
			kb.commit(bn)
		"commons":
			# (build 45) Greenreach's Root Hall: their kitchen and meeting house. Two long tables with benches, the
			# stove and the pots at the back, shelves of jars (one of them, labelled in Juniper's hand, full of
			# scuttler grubs in spirit: look under the floor), a lantern over each table
			for tz in [-0.9, 1.5]:
				_put(n, "WoodenTable_01", Vector3(-1.6, fl, tz), 0.0)
				_put(n, "WoodenTable_01", Vector3(1.6, fl, tz), 0.0)
				var kb := Kit.new()
				for s in [-0.75, 0.75]:
					kb.box("plank_dk", Vector3(0, fl + 0.44, tz + s), Vector3(6.4, 0.06, 0.32), 0)
					for lx in [-2.8, 0.0, 2.8]:
						kb.box("plank_dk", Vector3(lx, fl + 0.21, tz + s), Vector3(0.08, 0.42, 0.26), 0)
				var bn := Node3D.new()
				n.add_child(bn)
				kb.commit(bn)
				_hang(n, "Lantern_01", Vector3(0, 0, tz), d, l)
			_put(n, "Shelf_01", Vector3(-hw + 1.0, fl, -hd + 0.2), 0.0)
			_put(n, "Shelf_01", Vector3(-hw + 2.4, fl, -hd + 0.2), 0.0)
			_put(n, "brass_pot_01", Vector3(hw - 1.4, fl + 0.85, -hd + 0.6), 0.0)
			_put(n, "WoodenTable_03", Vector3(hw - 1.4, fl, -hd + 0.6), 0.0)
			_put(n, "jug_01", Vector3(hw - 0.9, fl + _top("WoodenTable_03"), -hd + 0.5), 0.0)
			_put(n, "wooden_bowl_01", Vector3(-1.6, fl + _top("WoodenTable_01"), -0.9), 0.0)
			_put(n, "k:q_Barrel", Vector3(hw - 0.5, fl, hd - 0.6), 0.0)
			var kj := Kit.new()
			for k in 6:
				kj.cyl("glass_green" if k != 2 else "glass", Vector3(-hw + 0.7 + k * 0.32, fl + 1.42, -hd + 0.35), 0.1, 0.1, 0.24, 8, 0)
			kj.cyl("bone", Vector3(-hw + 1.34, fl + 1.48, -hd + 0.35), 0.07, 0.07, 0.1, 8, 0)
			var jn := Node3D.new()
			n.add_child(jn)
			kj.commit(jn)
		"library":
			# (build 39) the Stacks: shelves round the walls, a reading table under a lamp, the keeper's desk
			for i in 3:
				_put(n, "modern_bookshelf", Vector3(-hw + 0.2, fl, -hd + 1.0 + i * 1.6), PI * 0.5)
				_put(n, "modern_bookshelf", Vector3(hw - 0.2, fl, -hd + 1.0 + i * 1.6), -PI * 0.5)
			_put(n, "modern_desk", Vector3(0, fl, -hd + 0.7), 0.0)
			_put(n, "ArmChair_01", Vector3(0, fl, -hd + 0.2), 0.0, true)
			_put(n, "WoodenTable_03", Vector3(0, fl, 0.6), PI * 0.5)
			_put(n, "SchoolChair_01", Vector3(-0.8, fl, 0.6), PI * 0.5, true)
			_put(n, "SchoolChair_01", Vector3(0.8, fl, 0.6), -PI * 0.5, true)
			_put(n, "vintage_oil_lamp", Vector3(0, fl + _top("WoodenTable_03"), 0.6), 0.0)
		"arcade":
			# (build 38) the Pixel Pit: cabinets down both sides, their screens lit, a change counter at the back
			_counter(n, Vector3(0, fl, -hd + 1.4), 3.6)
			var ka := Kit.new()
			for side in [-1.0, 1.0]:
				for i in 3:
					var cz := -hd + 2.6 + i * 1.3
					var cx: float = side * (hw - 0.45)
					ka.box(["tin_red", "tin_teal", "dark"][(i + int(side)) % 3], Vector3(cx, fl + 0.85, cz), Vector3(0.7, 1.7, 0.8), 1)
					ka.box("glow", Vector3(cx - side * 0.36, fl + 1.25, cz), Vector3(0.02, 0.45, 0.55), 0, Basis(Vector3.BACK, side * 0.25))
					ka.box("dark", Vector3(cx - side * 0.38, fl + 0.95, cz), Vector3(0.12, 0.05, 0.6), 0)
					ka.lamps.append([Vector3(cx - side * 0.9, fl + 1.3, cz), Color(0.4, 0.8, 1.0) if i % 2 == 0 else Color(1.0, 0.4, 0.7), 2.2])
			var kan := Node3D.new()
			n.add_child(kan)
			ka.commit(kan)
		"snack":
			_counter(n, Vector3(0, fl, 0.6), w - 2.0)
			_put(n, "Shelf_01", Vector3(0, fl, -hd + 0.2), 0.0)
			_put(n, "k:q_TrashBag_2", Vector3(hw - 0.6, fl, -hd + 0.6), 0.0)
			_put(n, "Television_01", Vector3(-1.2, fl + 1.0, 0.6), 0.0)

# how high a piece's top is (things set on it go there, not at a guessed height)
func _top(id: String) -> float:
	return Furniture.aabb(id).end.y + 0.002

# a light hung from the shack's ceiling (the underside of the ceiling boards is at the wall height), flush with it;
# the shack's lamp moves to it, and the fitting's own lamp stays off (one light, where the bulb is)
func _hang(n: Node3D, id: String, at: Vector3, d: Dictionary, l: OmniLight3D) -> void:
	var ch := float(d.get("h", 3.4 if d.k == "hall" else 2.7))
	var f := Furniture.hang(id, ch, 0.16, false)
	n.add_child(f)
	f.position = Vector3(at.x, ch, at.z)
	var ab := Furniture.aabb(id)
	var s: float = (f.get_child(0) as Node3D).scale.x
	l.position = Vector3(at.x, ch - ab.size.y * s * 0.85, at.z)
	l.light_energy = 1.4

func _counter(n: Node3D, at: Vector3, length: float) -> void:
	var kit := Kit.new()
	kit.box("plank_dk", at + Vector3(0, 0.5, 0), Vector3(length, 1.0, 0.6), 2)
	kit.box("plank", at + Vector3(0, 1.02, 0), Vector3(length + 0.1, 0.06, 0.7), 0)
	# (build 37: "interior floating objects": its body in the floor's own dark boards vanished against them, and the
	# pale top read as a board hanging at waist height.) A painted tin front and a dark kick plate along the foot
	kit.box("tin", at + Vector3(0, 0.55, 0.31), Vector3(length - 0.04, 0.8, 0.02), 0)
	kit.box("metal_dk", at + Vector3(0, 0.07, 0.31), Vector3(length - 0.04, 0.14, 0.03), 0)
	var c := Node3D.new()
	c.name = "Counter"
	n.add_child(c)
	kit.commit(c)

func _cot(n: Node3D, at: Vector3, yaw: float) -> void:
	var kit := Kit.new()
	var b := Basis(Vector3.UP, yaw)
	kit.box("metal", at + b * Vector3(0, 0.3, 0), Vector3(0.8, 0.06, 1.9), 2)
	for c in [Vector2(-0.36, -0.9), Vector2(0.36, -0.9), Vector2(-0.36, 0.9), Vector2(0.36, 0.9)]:
		kit.box("metal", at + b * Vector3(c.x, 0.15, c.y), Vector3(0.05, 0.3, 0.05), 0)
	kit.box("mattress", at + b * Vector3(0, 0.4, 0), Vector3(0.72, 0.14, 1.8), 0)
	kit.box("mattress", at + b * Vector3(0, 0.5, -0.72), Vector3(0.5, 0.1, 0.3), 0)
	var c2 := Node3D.new()
	c2.name = "Cot"
	n.add_child(c2)
	kit.commit(c2)

# ---------------------------------------------------------------- shapes (local: origin on the ground at the middle, front to +Z)
static func _shape(kit: Kit, d: Dictionary) -> void:
	d["_sink"] = _sink(d)
	match String(d.k):
		"dress": ValleyDress.shape(kit, d)
		"yard": Yards.shape(kit, d)
		"trod": pass
		"shack": _shack(kit, d, 2.7)
		"townhouse": _townhouse(kit, d)
		"hall": _shack(kit, d, 3.4)
		"cabin": _cabin(kit, d)
		"stall": _stall(kit, d)
		"water_tower": _water_tower(kit, d)
		"tower": _watchtower(kit, d)
		"fence": _fence(kit, d)
		"sign": pass
		"palisade": _palisade(kit, d)
		"tipi": _tipi(kit, d)
		"longhouse": _longhouse(kit, d)
		"totem": _totem(kit, d)
		"rack": _rack(kit)
		"snag": _snag(kit)
		"log_seat": _log_seat(kit, d)
		"lookout": _lookout(kit, d)
		"outhouse": _outhouse(kit)
		"hospital": _hospital(kit, d)
		"ruin": _ruin(kit, d)
		"screen": _screen(kit)
		"pier": _pier(kit, d)
		"boat": _boat(kit, d)
		"windmill": _windmill(kit)
		"highrise": _highrise(kit, d)
		"rubble": _rubble(kit, d)
		"shopfit": _shopfit(kit, d)
		"cage": _cage(kit)
		"garage": _garage(kit, d)
		"tent": _tent(kit, d)
		"shrine": _shrine(kit)
		"banner": _banner(kit)
		"blockhouse": _blockhouse(kit, d)
		"tanker": _tanker(kit, d)
		"hollowmouth": _hollowmouth(kit, d)
		"assize": _assize(kit, d)
		"cotter": _cotter(kit, d)
		"seventh": _seventh(kit, d)
		"spirefloor": SpireFloors.shape(kit, d)
		"pumphouse": _pumphouse(kit, d)
		"poleline": _poleline(kit, d)
		"silo": _silo(kit)
		"silo_shaft": _silo_shaft(kit)
		"glasshouse": _glasshouse(kit, d)
		"haven7": _haven7(kit)
		"haven7_in": _haven7_in(kit)
		"halcyon": _halcyon(kit)
		"halcyon_in": _halcyon_in(kit)
		"shards": _shards(kit, d)
		"reactor_hall": _reactor_hall(kit)
		"ufo": _ufo(kit, d)
		"rig_cart":
			kit.box("metal", Vector3(0, 0.45, 0), Vector3(1.4, 0.08, 0.8), 1)
			for w in [Vector3(-0.55, 0.2, 0.42), Vector3(0.55, 0.2, 0.42), Vector3(-0.55, 0.2, -0.42), Vector3(0.55, 0.2, -0.42)]:
				kit.cyl("dark", w, 0.18, 0.18, 0.06, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
			kit.box("tin_teal", Vector3(0, 0.82, 0), Vector3(1.0, 0.66, 0.6), 0)
			for i in 3:
				kit.cyl("paint", Vector3(-0.3 + i * 0.3, 0.95, 0.31), 0.1, 0.1, 0.02, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
			kit.box("ochre", Vector3(0, 1.17, 0), Vector3(0.5, 0.05, 0.12), 0)
		"furnace":
			kit.cyl("concrete_dk", Vector3.ZERO, 1.6, 1.3, 2.6, 14, 1)
			kit.cyl("concrete", Vector3(0, 2.6, 0), 0.5, 0.45, 3.4, 10, 0)
			kit.box("dark", Vector3(0, 0.7, 1.32), Vector3(0.9, 0.8, 0.2), 0)
			kit.box("metal", Vector3(1.9, 0.5, 0), Vector3(0.9, 1.0, 0.9), 1)
			kit.box("burnt", Vector3(0, 0.03, 2.0), Vector3(2.6, 0.04, 1.6), 0)
		"strongbox":
			kit.box("metal", Vector3(0, 0.35, 0), Vector3(0.8, 0.7, 0.6), 1)
			kit.cyl("paint", Vector3(0, 0.42, 0.31), 0.1, 0.1, 0.03, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
			kit.box("dark", Vector3(0.22, 0.42, 0.31), Vector3(0.05, 0.16, 0.03), 0)
		"crater": _crater(kit, d)
		"remains": _remains(kit, d)
		"sandbags": _sandbags(kit, d)
		"washline": _washline(kit, d)
		"crates": _crates(kit, d)
		"watertank": _watertank(kit, d)
		"table": _table(kit, d)
		"scrap": _scrap(kit, d)
		"lamp": _lamp(kit, d)
		"tripod": _tripod(kit, d)
		"pump": _pump(kit, d)
		"handpump": _handpump(kit, d)
		"substation": _substation(kit, d)
		"qprop": _qprop(kit, d)
		"motorpump": _motorpump(kit, d)
		"canopy": _canopy(kit, d)
		"tarp": _tarp(kit, d)
		"generator": _generator(kit, d)
		"antenna": _antenna(kit, d)
		"board": _board(kit, d)
		"lights": _lights(kit, d)
		"garden": _garden(kit, d)
		"reactor_dress": _reactor_dress(kit)
		"post":
			kit.cyl("metal", Vector3.ZERO, 0.05, 0.05, 1.2, 6, 0)
			kit.box("metal", Vector3(0, 1.25, 0), Vector3(0.3, 0.22, 0.14), 0)
	# (build 37: "buildings on the exterior floating".) Every building stands on the highest ground under it; those
	# without a footing of their own (a ruin, a longhouse, an outhouse, a garage, the reactor hall) hung their low
	# side over the slope. A footing goes down under each to the lowest ground beneath it
	# (build 44: "still floating buildings, add wooden scaffolding so it looks supported") a glasshouse or a pump
	# house on a slope stands on timber: posts down to the ground under its edges and its middle, a sill beam, and
	# cross-braces where the drop is more than knee high
	if d.has("w") and not d.has("y") and String(d.k) in SCAFFOLDED:
		_scaffold(kit, d)
	var sk := float(d.get("_sink", 0.0))
	if sk > 0.04 and d.has("w") and String(d.k) in ["ruin", "longhouse", "outhouse", "garage", "reactor_hall", "stall", "lookout", "remains"]:
		var fw := float(d.get("w", 2.0))
		var fd := float(d.get("d", 2.0))
		var ft := sk + 0.35
		kit.box("concrete_dk", Vector3(0, -ft * 0.5 + 0.04, 0), Vector3(fw + 0.06, ft, fd + 0.06), 1)

const SCAFFOLDED := ["glasshouse", "pumphouse"]
static func _scaffold(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 4.0)) + 0.3
	var dd := float(d.get("d", 4.0)) + 0.3
	var hw := w * 0.5 - 0.1
	var hd := dd * 0.5 - 0.1
	var nx := maxi(2, int(ceil(w / 2.2)))
	var nz := maxi(2, int(ceil(dd / 2.2)))
	var drop := func(x: float, z: float) -> float: return -_lifty(d, Vector3(x, 0, z))
	var deepest := 0.0
	for i in nx + 1:
		for j in nz + 1:
			deepest = maxf(deepest, drop.call(-hw + i * 2.0 * hw / nx, -hd + j * 2.0 * hd / nz))
	if deepest < 0.2:
		return
	# the sill under the slab's edge
	for e in [[Vector3(0, -0.1, hd), Vector3(w, 0.2, 0.2)], [Vector3(0, -0.1, -hd), Vector3(w, 0.2, 0.2)],
			[Vector3(hw, -0.1, 0), Vector3(0.2, 0.2, dd)], [Vector3(-hw, -0.1, 0), Vector3(0.2, 0.2, dd)]]:
		kit.box("plank_dk", e[0], e[1], 0)
	# the posts: every edge station, and down the middle where the ground falls away under it
	var posts := {}
	for i in nx + 1:
		for j in nz + 1:
			var edge := i == 0 or j == 0 or i == nx or j == nz
			var x := -hw + i * 2.0 * hw / nx
			var z := -hd + j * 2.0 * hd / nz
			var h: float = drop.call(x, z)
			if h < 0.2 or (not edge and h < 0.5):
				continue
			kit.box("plank_dk", Vector3(x, -h * 0.5 - 0.15, z), Vector3(0.18, h + 0.3, 0.18), 1)
			kit.box("concrete_dk", Vector3(x, -h - 0.02, z), Vector3(0.4, 0.12, 0.4), 0)
			posts[Vector2i(i, j)] = h
	# braces along the edges: an X between neighbouring posts both deeper than knee high, and a rail between them
	for k in posts:
		for nb in [Vector2i(k.x + 1, k.y), Vector2i(k.x, k.y + 1)]:
			if not posts.has(nb):
				continue
			var on_edge: bool = (k.x == nb.x and (k.x == 0 or k.x == nx)) or (k.y == nb.y and (k.y == 0 or k.y == nz))
			if not on_edge:
				continue
			var h0: float = posts[k]
			var h1: float = posts[nb]
			var a := Vector3(-hw + k.x * 2.0 * hw / nx, 0, -hd + k.y * 2.0 * hd / nz)
			var b := Vector3(-hw + nb.x * 2.0 * hw / nx, 0, -hd + nb.y * 2.0 * hd / nz)
			var lo := minf(h0, h1)
			if lo < 0.7:
				continue
			kit.pole("plank", a + Vector3(0, -0.25, 0), b + Vector3(0, -lo + 0.2, 0), 0.05)
			kit.pole("plank", b + Vector3(0, -0.25, 0), a + Vector3(0, -lo + 0.2, 0), 0.05)
			kit.pole("plank_dk", a + Vector3(0, -lo * 0.5, 0), b + Vector3(0, -lo * 0.5, 0), 0.06)

# a wall from a to b (along x or z), with openings [offset from the middle, width, bottom, top]
static func _wall(kit: Kit, m: String, a: Vector3, b: Vector3, h: float, openings: Array, t := 0.12, y0 := 0.0) -> void:
	var len := a.distance_to(b)
	var u := (b - a) / len
	var mid := (a + b) * 0.5
	var cuts: Array = []
	for o in openings:
		cuts.append([float(o[0]) - float(o[1]) * 0.5, float(o[0]) + float(o[1]) * 0.5, float(o[2]), float(o[3])])
	cuts.sort_custom(func(p, q): return p[0] < q[0])
	var s := -len * 0.5
	var size_of := func(l: float, hh: float) -> Vector3:
		return Vector3(absf(u.x) * l + absf(u.z) * t, hh, absf(u.z) * l + absf(u.x) * t)
	for c in cuts:
		if c[0] > s:
			var l: float = c[0] - s
			kit.box(m, mid + u * (s + l * 0.5) + Vector3(0, y0 + h * 0.5, 0), size_of.call(l, h))
		var cl: float = c[1] - c[0]
		var cm: float = (c[0] + c[1]) * 0.5
		if c[2] > 0.0:
			kit.box(m, mid + u * cm + Vector3(0, y0 + c[2] * 0.5, 0), size_of.call(cl, c[2]))
		if c[3] < h:
			kit.box(m, mid + u * cm + Vector3(0, y0 + (c[3] + h) * 0.5, 0), size_of.call(cl, h - c[3]))
		s = c[1]
	if s < len * 0.5:
		var l2 := len * 0.5 - s
		kit.box(m, mid + u * (s + l2 * 0.5) + Vector3(0, y0 + h * 0.5, 0), size_of.call(l2, h))

# (build 74) a block of the tower's wall: the painted shell on the side facing `out`, the inside plaster behind it
static func _skin_box(kit: Kit, skin: String, inner: String, c: Vector3, size: Vector3, out: Vector3) -> void:
	if skin == inner:
		kit.box(skin, c, size, 0)
		return
	var th := absf(size.dot(out))
	var sk := size - out.abs() * (th - 0.05)
	var inn := size - out.abs() * 0.05
	kit.box(skin, c + out * (th * 0.5 - 0.025), sk, 0)
	kit.box(inner, c - out * 0.025, inn, 0)

# (build 74) the windows of a gutted storey: a concrete sill, a steel frame with a mullion and a transom, and what
# the tenants did with each: left open (most), boarded up to the transom, or a tarp nailed over. `wins` as _wall's.
static func _window_frames(kit: Kit, a: Vector3, b: Vector3, out: Vector3, wins: Array, y0: float, rng: RandomNumberGenerator) -> void:
	var len := a.distance_to(b)
	var u := (b - a) / len
	var mid := (a + b) * 0.5
	for o in wins:
		var cw: float = float(o[1])
		var sill: float = float(o[2])
		var top: float = float(o[3])
		if sill < 0.1:
			continue        # a door
		var c: Vector3 = mid + u * float(o[0])
		if top - sill > 4.0:
			# (build 75) a two-storey opening is two windows, one a storey, either side of the band of wall put back
			# between them (2.6 to 4.4 m): each its own sill and frame
			_window_pane(kit, c, u, out, cw, y0, sill, 2.6, rng)
			_window_pane(kit, c, u, out, cw, y0, 4.4, top, rng)
		else:
			_window_pane(kit, c, u, out, cw, y0, sill, top, rng)

static func _window_pane(kit: Kit, c: Vector3, u: Vector3, out: Vector3, cw: float, y0: float, sill: float, top: float, rng: RandomNumberGenerator) -> void:
	var t_in := -out * 0.2
	var cy := y0 + (sill + top) * 0.5
	var hh := top - sill
	var along := func(l: float) -> Vector3:
		return Vector3(absf(u.x) * l, 0, absf(u.z) * l)
	var deep := Vector3(absf(out.x), 0, absf(out.z))
	# the sill, proud of the wall inside
	kit.box("concrete_dk", c + t_in + Vector3(0, y0 + sill - 0.04, 0), along.call(cw + 0.2) + deep * 0.24 + Vector3(0, 0.08, 0), 0)
	# the frame: jambs, head, a mullion up the middle and a transom two-thirds up
	var fr := c + out * 0.06
	for sg in [-1.0, 1.0]:
		kit.box("metal_dk", fr + u * (cw * 0.5 - 0.03) * sg + Vector3(0, cy, 0), along.call(0.06) + deep * 0.08 + Vector3(0, hh, 0), 0)
	kit.box("metal_dk", fr + Vector3(0, y0 + top - 0.03, 0), along.call(cw) + deep * 0.08 + Vector3(0, 0.06, 0), 0)
	kit.box("metal_dk", fr + Vector3(0, cy, 0), along.call(0.04) + deep * 0.06 + Vector3(0, hh, 0), 0)
	var ty := y0 + sill + hh * 0.68
	kit.box("metal_dk", fr + Vector3(0, ty, 0), along.call(cw) + deep * 0.06 + Vector3(0, 0.04, 0), 0)
	var roll := rng.randf()
	if roll < 0.22:
		# boarded to the transom, the planks a little skew
		var n := int((ty - y0 - sill) / 0.24)
		for k in n:
			var py := y0 + sill + 0.12 + k * 0.24
			kit.box("plank" if k % 2 else "plank_dk", c + Vector3(0, py, 0), along.call(cw + 0.25) + deep * 0.03 + Vector3(0, 0.2, 0), 0,
				Basis(out, rng.randf_range(-0.06, 0.06)))
	elif roll < 0.36:
		# a tarp over the lower panes
		kit.box("canvas" if rng.randf() < 0.6 else "canvas_green", c + out * 0.09 + Vector3(0, (y0 + sill + ty) * 0.5, 0), along.call(cw * 0.96) + deep * 0.02 + Vector3(0, ty - y0 - sill, 0), 0)

static func _shack(kit: Kit, d: Dictionary, h: float) -> void:
	var w := float(d.get("w", 6))
	var dd := float(d.get("d", 5))
	var m := String(d.get("m", "plank"))
	var roof := String(d.get("roof", "tin"))
	var hw := w * 0.5
	var hd := dd * 0.5
	var door := float(d.get("door", 0.0))
	# a concrete footing down into the ground and a board floor
	var ft := 0.8 + float(d.get("_sink", 0.0))
	kit.box("concrete_dk", Vector3(0, -ft * 0.5, 0), Vector3(w + 0.1, ft, dd + 0.1), 1)
	kit.box("plank_dk", Vector3(0, 0.08, 0), Vector3(w - 0.1, 0.16, dd - 0.1), 1)
	var win := [0.0, 1.0, 1.05, 1.75]
	_wall(kit, m, Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), h, [win] if w >= 7 else [])
	_wall(kit, m, Vector3(-hw, 0, -hd + 0.06), Vector3(-hw, 0, hd - 0.06), h, [win])
	_wall(kit, m, Vector3(hw, 0, -hd + 0.06), Vector3(hw, 0, hd - 0.06), h, [win])
	var front := [[door, 1.2, 0.0, 2.15]]
	if w >= 7:
		front.append([door + (2.2 if door <= 0.0 else -2.2), 1.1, 1.05, 1.75])
	_wall(kit, m, Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, front)
	# the roof: one slope, high at the front, eaves overhanging; a fascia board under its front edge
	var drop := 0.55
	var ang := atan2(drop, dd + 0.6)
	if d.has("tree"):
		# (build 47: "the roof accommodates for the tree") a dead tree come up through the floor of a house left to
		# rot: the roof and the ceiling boards broken away round it, the trunk on up through the hole, its limbs above
		var tp: Array = d.tree
		_holed(kit, roof, Vector3(0, h + 0.12 + drop * 0.5 - 0.1, 0), w + 0.7, sqrt(pow(dd + 0.9, 2) + drop * drop), 0.08, Basis(Vector3.RIGHT, ang), float(tp[0]), float(tp[1]), 0.95)
		_holed(kit, "plank_dk", Vector3(0, h + 0.05, 0), w, dd, 0.1, Basis(), float(tp[0]), float(tp[1]), 0.95)
		_tree_through(kit, Vector3(float(tp[0]), 0.0, float(tp[1])), h + 4.5)
		# the tin skirt round the trunk at the roof, nailed, so the rain runs off it
		kit.cyl("tin", Vector3(float(tp[0]) + 0.1, h + 0.2, float(tp[1])), 0.36, 0.24, 0.35, 10, 0)
	else:
		kit.box(roof, Vector3(0, h + 0.12 + drop * 0.5 - 0.1, 0), Vector3(w + 0.7, 0.08, sqrt(pow(dd + 0.9, 2) + drop * drop)), 0, Basis(Vector3.RIGHT, ang))
		kit.box("plank_dk", Vector3(0, h + 0.05, 0), Vector3(w, 0.1, dd), 0)
	# the roof is higher at the back: close the gap over the back wall and the triangles over the sides
	kit.box(m, Vector3(0, h + drop * 0.5 + 0.05, -hd), Vector3(w, drop + 0.1, 0.12), 0)
	for sx in [-hw, hw]:
		kit.tri3(m, Vector3(sx, h, -hd), Vector3(sx, h, hd), Vector3(sx, h + drop + 0.1, -hd))
	ValleyDress.shack(kit, d, h, front)
	# the door, standing open
	var dl := Basis(Vector3.UP, -1.9)
	kit.box("plank_v", Vector3(door - 0.6, 0, hd) + dl * Vector3(0.52, 1.05, 0.03), Vector3(1.04, 2.08, 0.05), 0, dl)
	if d.k == "hall":
		# a false front: the board facade that makes a saloon a saloon, and a porch roof on posts
		kit.box(m, Vector3(0, h + 0.75, hd + 0.02), Vector3(w + 0.2, 1.5, 0.14), 0)
		kit.box("plank_dk", Vector3(0, h + 1.55, hd + 0.04), Vector3(w + 0.4, 0.12, 0.3), 0)
		kit.box("plank_dk", Vector3(0, 0.08, hd + 1.1), Vector3(w, 0.16, 2.2), 1)
		_door_ramp(kit, d, door, hd + 2.2, 2.0)
		# (build 35) built like a porch: posts up to a beam across their tops, rafters from the beam back to the wall,
		# and the tin laid on the rafters, falling away from the wall (it was a sheet hung in the air, seen edge on as a
		# stripe across the front, with the posts poking up through it)
		var tilt := 0.12
		var roof_at := func(z: float) -> float: return 2.95 - (z - hd) * tan(tilt)
		var bz := hd + 2.05
		var by: float = roof_at.call(bz) - 0.12
		for px in [-hw + 0.2, -hw * 0.33, hw * 0.33, hw - 0.2]:
			kit.box("log", Vector3(px, by * 0.5, bz), Vector3(0.16, by, 0.16), 0)
		kit.box("plank_dk", Vector3(0, by - 0.09, bz), Vector3(w + 0.1, 0.18, 0.18), 0)
		for i in int(w / 1.5) + 1:
			var rx := -hw + 0.1 + i * (w - 0.2) / maxf(1.0, int(w / 1.5))
			var z0 := hd + 0.05
			var z1 := bz + 0.25
			var y0: float = roof_at.call(z0) - 0.07
			var y1: float = roof_at.call(z1) - 0.07
			kit.box("plank_dk", Vector3(rx, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(0.08, 0.1, z1 - z0), 0, Basis(Vector3.RIGHT, tilt))
		kit.box(roof, Vector3(0, roof_at.call(hd + 1.2) + 0.02, hd + 1.2), Vector3(w + 0.3, 0.05, 2.45), 0, Basis(Vector3.RIGHT, tilt))
	else:
		# a ramp of boards up to the door (build 20: the old decorative step had no collision, and the floor's edge
		# stopped you in the doorway)
		_door_ramp(kit, d, door, hd, 1.4)

# ---------------------------------------------------------------- build 51: the Calloway house, Dustwell
# ("Roof floating in shack in Dustwell, make this building not collapsed anymore and a two story building with stairs
# and lore and a porch with railings and loot and furniture.") The old map's brick ruin by the south road, its roof
# slab hanging over it on a slant, is gone (cut out of the map, game.gd's _bld_erase) and the house it was stands
# again: two storeys of brick on a concrete footing, a board floor, a stair of real treads up the west wall to the
# bedroom floor (the stairwell railed off upstairs), windows on every side, a gable roof of red tin, and a deep porch
# across the front with a rail all round, its posts carrying the porch roof, steps down from the door. Front to +Z.
const TH_H1 := 3.0      # the ground floor's walls; the upper floor stands on the boards at TH_F2
const TH_F2 := 3.2
const TH_H2 := 2.7
static func townhouse_floor2(d: Dictionary) -> float:
	return _ground(d) + TH_F2
const CALLOWAY := Vector2(-89.9, 119.3)
static func _calloway(L: Array) -> void:
	var c := CALLOWAY
	var d0 := {"k": "townhouse", "x": c.x, "z": c.y, "r": 2, "w": 10.0, "d": 8.0}
	L.append(R("townhouse", c.x, c.y, 2, {"w": 10.0, "d": 8.0, "wear": 0.55}))
	var f1 := _ground(d0) + 0.16
	var f2 := townhouse_floor2(d0)
	# (the house is turned half round: its front, local +z, faces north, so local (x, z) is world (-x, -z) from c)
	var at := func(lx: float, lz: float) -> Vector2: return Vector2(c.x - lx, c.y - lz)
	# [kind, local x, z, quarter turns (seats, chests) or yaw (kits), id, floor, extra]
	for q in [["kit", -2.4, 0.6, 0.0, "WoodenTable_01", f1, {"len": 1.7}], ["seat", -2.4, 1.6, 0, "SchoolChair_01", f1, {}],
			["seat", -2.4, -0.4, 2, "SchoolChair_01", f1, {}], ["seat", -1.2, 3.0, 1, "Rockingchair_01", f1, {}],
			["kit", 3.4, 3.3, PI, "Shelf_01", f1, {"len": 1.2}],
			["chest", 4.3, -2.3, 1, "dw_calloway_pantry", f1, {"tier": "common", "name": "Pantry Crate"}],
			["chest", 3.9, 1.95, 3, "dw_calloway_locker", f2, {"tier": "uncommon", "name": "Footlocker"}],
			["kit", -2.0, -3.4, 0.0, "modern_desk", f2, {"len": 1.3}], ["seat", -2.0, -2.7, 0, "SchoolChair_01", f2, {}],
			["kit", 1.3, -3.45, 0.0, "modern_wardrobe", f2, {"len": 1.2}], ["kit", 2.6, -3.5, 0.0, "ClassicNightstand_01", f2, {"len": 0.5}],
			["seat", -3.6, 5.4, 2, "Rockingchair_01", f1 + 0.03, {}], ["seat", -2.3, 5.5, 2, "SchoolChair_01", f1 + 0.03, {}]]:
		var p: Vector2 = at.call(q[1], q[2])
		var e := {"y": q[5]}
		e.merge(q[6])
		if q[0] == "kit":
			e["id"] = q[4]
			e["yaw"] = q[3]
			L.append(R("kit", p.x, p.y, 0, e))
		else:
			e["id"] = q[4]
			L.append(R(q[0], p.x, p.y, int(q[3]), e))

# (build 69: "the old map's towns' props looked over") the Silver Spur and Lakeview Plaza stood as bare boxes in the
# dust, nothing round them. The Spur, a casino in an old motor court: its sign out by the road, sandbags either side of
# the door (the house's guns stand there), lamps and a bench, the high rollers' cars, the bins and empties round the
# side. The Plaza, a dead mall: its sign by the road, a car park of rusting cars under light poles, barriers across the
# entrance, a bench, and round the back a loading yard (a container, barrels, pallets, bags)
static func _old_towns(L: Array) -> void:
	# the Spur: its door on the north face (z 59.4), the building x 3..21, z 59..72
	L.append(R("sign", 12.0, 53.0, 2, {"text": "THE SILVER SPUR\nCARDS  DICE  THE WHEEL\nNO GUNS AT THE TABLES"}))
	L.append(R("sandbags", 9.2, 58.0, 0))
	L.append(R("sandbags", 14.8, 58.0, 0))
	L.append(R("lamp", 5.5, 57.8, 0))
	L.append(R("lamp", 18.5, 57.8, 0))
	L.append(R("bench", 17.0, 57.6, 2))
	L.append(R("kit", 4.0, 52.0, 0, {"id": "k:q_Vehicle_Sports", "len": 4.6, "yaw": 0.15}))
	L.append(R("kit", 20.5, 51.5, 0, {"id": "k:q_Vehicle_Pickup", "len": 5.2, "yaw": -0.2, "burnt": true}))
	L.append(R("kit", 25.5, 64.0, 0, {"id": "k:q_Vehicle_Truck", "len": 6.0, "yaw": 1.5}))
	L.append(R("kit", 22.2, 60.6, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", 22.6, 61.8, 0, {"id": "k:s_barrel-open", "len": 0.9}))
	L.append(R("crates", 22.6, 70.0, 1))
	L.append(R("kit", 24.0, 68.0, 0, {"id": "k:q_Wheels_Stack", "len": 1.4}))
	L.append(R("kit", 1.8, 71.0, 0, {"id": "k:q_TrashBag_2", "len": 0.9}))
	# the Plaza: the building x -347..-313, z -51..-29, its doors on the east face by the road
	L.append(R("sign", -303.0, -24.0, 1, {"text": "LAKEVIEW PLAZA\nSHOPS  CINEMA  FOOD COURT\nOPEN SEVEN DAYS"}))
	for c in [[-341.0, -22.0, 1.57, "k:q_Vehicle_Sports", 4.6, false], [-334.5, -21.4, 1.62, "k:q_Vehicle_Pickup", 5.2, true],
			[-322.0, -17.5, 0.2, "k:q_Vehicle_Truck", 6.0, false], [-346.0, -15.5, 1.5, "k:q_Vehicle_Sports", 4.6, true],
			[-316.0, -20.5, -1.45, "k:q_Vehicle_Pickup", 5.2, false]]:
		L.append(R("kit", c[0], c[1], 0, {"id": c[3], "len": c[4], "yaw": c[2], "burnt": c[5]}))
	for p in [[-337.0, -25.5], [-321.0, -25.5], [-308.5, -40.0]]:
		L.append(R("lamp", p[0], p[1], 0))
	L.append(R("kit", -309.5, -28.5, 0, {"id": "k:q_TrafficBarrier_1", "len": 2.0, "yaw": 1.57}))
	L.append(R("kit", -309.8, -33.5, 0, {"id": "k:q_PlasticBarrier", "len": 1.4, "yaw": 1.4}))
	L.append(R("bench", -310.0, -37.0, 1))
	L.append(R("kit", -352.5, -44.0, 0, {"id": "k:q_Container_Red", "len": 6.0, "yaw": 1.57}))
	L.append(R("kit", -350.5, -36.0, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", -351.3, -35.2, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", -350.8, -31.5, 0, {"id": "k:q_Pallet_Broken", "len": 1.2, "yaw": 0.3}))
	L.append(R("kit", -349.8, -52.6, 0, {"id": "k:q_TrashBag_2", "len": 0.9}))
	L.append(R("scrap", -352.0, -27.0, 0))

static func _townhouse(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 10.0))
	var dd := float(d.get("d", 8.0))
	var hw := w * 0.5
	var hd := dd * 0.5
	var t := 0.24
	var ft := 0.8 + float(d.get("_sink", 0.0))
	kit.box("concrete_dk", Vector3(0, -ft * 0.5, 0), Vector3(w + 0.16, ft, dd + 0.16), 1)
	kit.box("plank_dk", Vector3(0, 0.08, 0), Vector3(w - 0.2, 0.16, dd - 0.2), 1)
	# ground floor: the door and two windows at the front, two at the back, one east (the stair runs up the west wall)
	var door_x := 1.5
	var winb := 1.0
	var wint := 2.1
	_wall(kit, "brick", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), TH_H1, [[door_x, 1.2, 0.0, 2.25], [-2.6, 1.1, winb, wint], [3.7, 1.0, winb, wint]], t)
	_wall(kit, "brick", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), TH_H1, [[-0.4, 1.1, winb, wint], [2.8, 1.1, winb, wint]], t)
	_wall(kit, "brick", Vector3(-hw, 0, -hd + t * 0.5), Vector3(-hw, 0, hd - t * 0.5), TH_H1, [], t)
	_wall(kit, "brick", Vector3(hw, 0, -hd + t * 0.5), Vector3(hw, 0, hd - t * 0.5), TH_H1, [[0.0, 1.1, winb, wint]], t)
	# a course of dark brick and a stone sill band between the floors, round the outside
	kit.box("concrete", Vector3(0, TH_H1 + 0.1, hd + 0.02), Vector3(w + 0.1, 0.2, t + 0.06), 0)
	kit.box("concrete", Vector3(0, TH_H1 + 0.1, -hd - 0.02), Vector3(w + 0.1, 0.2, t + 0.06), 0)
	kit.box("concrete", Vector3(-hw - 0.02, TH_H1 + 0.1, 0), Vector3(t + 0.06, 0.2, dd + 0.1), 0)
	kit.box("concrete", Vector3(hw + 0.02, TH_H1 + 0.1, 0), Vector3(t + 0.06, 0.2, dd + 0.1), 0)
	# the upper floor's boards on joists, with the stairwell left open over the stair (west wall, rising to the back)
	var sx0 := -hw + t * 0.5
	var sx1 := sx0 + 1.15
	var sz_bot := 2.3                  # the stair's foot (toward the front)
	var sz_top := -2.3                 # its head, on the landing at the back
	var hole_z1 := 1.9
	var fy := TH_F2 - 0.1
	kit.box("plank_dk", Vector3((sx1 + hw - t * 0.5) * 0.5, fy, 0), Vector3(hw - t * 0.5 - sx1, 0.2, dd - t), 2)
	kit.box("plank_dk", Vector3((sx0 + sx1) * 0.5, fy, (-hd + t * 0.5 + sz_top) * 0.5), Vector3(sx1 - sx0, 0.2, sz_top + hd - t * 0.5), 2)
	kit.box("plank_dk", Vector3((sx0 + sx1) * 0.5, fy, (hole_z1 + hd - t * 0.5) * 0.5), Vector3(sx1 - sx0, 0.2, hd - t * 0.5 - hole_z1), 2)
	# (build 62) the joists stop at the stairwell: they used to run straight across it, so from upstairs they read
	# as loose boards hanging over the stair (and the top one went through it). A trimmer frames the open side.
	for jz in range(-3, 4):
		var jzf := float(jz) * 1.1
		if jzf > sz_top - 0.1 and jzf < hole_z1 + 0.1:
			kit.box("plank", Vector3((sx1 + hw - t * 0.5) * 0.5, TH_F2 - 0.29, jzf), Vector3(hw - t * 0.5 - sx1, 0.18, 0.12), 0)
		else:
			kit.box("plank", Vector3(0, TH_F2 - 0.29, jzf), Vector3(w - t, 0.18, 0.12), 0)
	kit.box("plank", Vector3(sx1 + 0.07, TH_F2 - 0.29, (sz_top + hole_z1) * 0.5), Vector3(0.14, 0.18, hole_z1 - sz_top + 0.14), 0)
	kit.box("plank", Vector3((sx0 + sx1) * 0.5, TH_F2 - 0.29, hole_z1 + 0.07), Vector3(sx1 - sx0, 0.18, 0.14), 0)
	# the stair: a slope to walk (its own collider), treads and risers on it, a stringer, and a handrail on posts on
	# its open side
	var rise := TH_F2 - 0.16
	var run := sz_bot - sz_top
	var L := sqrt(rise * rise + run * run)
	var th := atan2(rise, run)
	var sxm := (sx0 + sx1) * 0.5
	kit.box("plank_dk", Vector3(sxm, (0.16 + TH_F2) * 0.5 - 0.12, (sz_bot + sz_top) * 0.5), Vector3(sx1 - sx0, 0.08, L), 2, Basis(Vector3.RIGHT, th))
	var steps := 16
	for i in steps:
		var f := (i + 0.5) / steps
		var y := 0.16 + rise * (i + 1.0) / steps
		var z := lerpf(sz_bot, sz_top, f)
		kit.box("plank", Vector3(sxm, y - 0.03, z), Vector3(sx1 - sx0, 0.05, run / steps + 0.04), 0)
		kit.box("plank_dk", Vector3(sxm, y - rise / steps * 0.5 - 0.03, z + run / steps * 0.5), Vector3(sx1 - sx0 - 0.02, rise / steps, 0.03), 0)
	kit.box("plank_dk", Vector3(sx1 + 0.03, (0.16 + TH_F2) * 0.5 - 0.2, (sz_bot + sz_top) * 0.5), Vector3(0.06, 0.3, L), 0, Basis(Vector3.RIGHT, th))
	for i in 5:
		var f2 := (i + 0.5) / 5.0
		var z2 := lerpf(sz_bot - 0.1, sz_top + 0.3, f2)
		var y2 := 0.16 + rise * clampf((sz_bot - z2) / run, 0.0, 1.0)
		kit.box("plank_dk", Vector3(sx1 + 0.05, y2 + 0.45, z2), Vector3(0.06, 0.9, 0.06), 0)
	kit.box("plank", Vector3(sx1 + 0.05, (0.16 + TH_F2) * 0.5 + 0.9, (sz_bot + sz_top) * 0.5 + 0.1), Vector3(0.07, 0.06, L - 0.2), 0, Basis(Vector3.RIGHT, th))
	# upstairs, the stairwell railed: along its open side and across its front end
	var ry := TH_F2
	_rail(kit, Vector3(sx1 + 0.04, ry, sz_top + 0.05), Vector3(sx1 + 0.04, ry, hole_z1), 2)
	_rail(kit, Vector3(sx0 + 0.05, ry, hole_z1 - 0.04), Vector3(sx1 + 0.04, ry, hole_z1 - 0.04), 2)
	# upper floor walls: windows all round, a door out onto the porch roof's ridge, no: a window over the porch
	var y0 := TH_F2
	_wall(kit, "brick", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), TH_H2, [[-2.4, 1.1, 0.85, 1.95], [door_x, 1.1, 0.85, 1.95], [3.9, 0.8, 0.85, 1.95]], t, y0)
	_wall(kit, "brick", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), TH_H2, [[-1.5, 1.1, 0.85, 1.95], [2.4, 1.1, 0.85, 1.95]], t, y0)
	_wall(kit, "brick", Vector3(-hw, 0, -hd + t * 0.5), Vector3(-hw, 0, hd - t * 0.5), TH_H2, [[1.6, 0.9, 0.85, 1.95]], t, y0)
	_wall(kit, "brick", Vector3(hw, 0, -hd + t * 0.5), Vector3(hw, 0, hd - t * 0.5), TH_H2, [[-1.2, 1.0, 0.85, 1.95], [1.8, 1.0, 0.85, 1.95]], t, y0)
	# frames, sills and dusty panes in every window (the ground floor's west wall has none: the stair)
	var wins := [[Vector3(-2.6, 0, hd), 1.1, winb, wint, 0], [Vector3(3.7, 0, hd), 1.0, winb, wint, 0], [Vector3(-0.4, 0, -hd), 1.1, winb, wint, 0],
		[Vector3(2.8, 0, -hd), 1.1, winb, wint, 0], [Vector3(hw, 0, 0.0), 1.1, winb, wint, 1],
		[Vector3(-2.4, 0, hd), 1.1, y0 + 0.85, y0 + 1.95, 0], [Vector3(door_x, 0, hd), 1.1, y0 + 0.85, y0 + 1.95, 0], [Vector3(3.9, 0, hd), 0.8, y0 + 0.85, y0 + 1.95, 0],
		[Vector3(-1.5, 0, -hd), 1.1, y0 + 0.85, y0 + 1.95, 0], [Vector3(2.4, 0, -hd), 1.1, y0 + 0.85, y0 + 1.95, 0],
		[Vector3(-hw, 0, 1.6), 0.9, y0 + 0.85, y0 + 1.95, 1], [Vector3(hw, 0, -1.2), 1.0, y0 + 0.85, y0 + 1.95, 1], [Vector3(hw, 0, 1.8), 1.0, y0 + 0.85, y0 + 1.95, 1]]
	for wv in wins:
		var c: Vector3 = wv[0]
		var ww: float = wv[1]
		var b0: float = wv[2]
		var b1: float = wv[3]
		var side: bool = int(wv[4]) == 1
		var sz := func(a: float, b: float, c2: float) -> Vector3: return Vector3(c2, b, a) if side else Vector3(a, b, c2)
		var cy := (b0 + b1) * 0.5
		var out := (1.0 if (c.x > 0.0 if side else c.z > 0.0) else -1.0)
		var o := Vector3(out * 0.0, 0, 0) if side else Vector3()
		kit.box("concrete", c + Vector3(0, b0 - 0.04, 0) + (Vector3(out * 0.08, 0, 0) if side else Vector3(0, 0, out * 0.08)), sz.call(ww + 0.2, 0.08, t + 0.18), 0)
		kit.box("plank_dk", c + Vector3(0, b1 + 0.05, 0) + o, sz.call(ww + 0.16, 0.1, t + 0.04), 0)
		for s in [-1.0, 1.0]:
			kit.box("plank_dk", c + (Vector3(0, cy, s * (ww * 0.5 + 0.04)) if side else Vector3(s * (ww * 0.5 + 0.04), cy, 0)), sz.call(0.08, b1 - b0, t + 0.04), 0)
		kit.box("plank_dk", c + Vector3(0, cy, 0), sz.call(0.04, b1 - b0, 0.05), 0)
		kit.box("plank_dk", c + Vector3(0, cy, 0), sz.call(ww, 0.04, 0.05), 0)
		kit.box("glass", c + Vector3(0, cy, 0), sz.call(ww, b1 - b0, 0.02), 0)
	# the roof: a gable over the long side, red tin on purlins, a ceiling over the bedroom
	var top := y0 + TH_H2
	var pitch := 1.7
	var over := 0.45
	var sl := sqrt(pow(hd + over, 2) + pitch * pitch)
	var ang := atan2(pitch, hd + over)
	for s2 in [-1.0, 1.0]:
		kit.box("tin_red", Vector3(0, top + pitch * 0.5 + 0.06, s2 * (hd + over) * 0.5), Vector3(w + 0.8, 0.06, sl), 0, Basis(Vector3.RIGHT, s2 * ang))
		kit.box("plank_dk", Vector3(0, top - 0.02, s2 * (hd + over - 0.06)), Vector3(w + 0.8, 0.18, 0.06), 0)
	kit.box("metal_dk", Vector3(0, top + pitch + 0.1, 0), Vector3(w + 0.85, 0.1, 0.22), 0)
	kit.box("plank_dk", Vector3(0, top + 0.05, 0), Vector3(w - t, 0.1, dd - t), 0)
	for sx in [-hw, hw]:
		kit.tri3("brick", Vector3(sx, top, -hd), Vector3(sx, top, hd), Vector3(sx, top + pitch, 0))
		kit.tri3("brick", Vector3(sx, top, hd), Vector3(sx, top, -hd), Vector3(sx, top + pitch, 0))
	# a chimney up the east gable
	kit.box("brick", Vector3(hw - 0.5, top + pitch * 0.5 + 0.6, -1.1), Vector3(0.7, pitch + 1.6, 0.7), 0)
	kit.box("concrete", Vector3(hw - 0.5, top + pitch + 1.45, -1.1), Vector3(0.82, 0.1, 0.82), 0)
	# the front door, standing open into the room (build 53: it used to swing out over the porch)
	var dl := Basis(Vector3.UP, 1.75)
	kit.box("door_wood", Vector3(door_x - 0.62, 0.16, hd - t * 0.5 - 0.04) + dl * Vector3(0.55, 1.05, 0.03), Vector3(1.1, 2.08, 0.05), 0, dl)
	kit.box("plank_dk", Vector3(door_x, 2.3, hd), Vector3(1.4, 0.1, t + 0.06), 0)
	# the porch: a deck across the front, posts, a rail all round but at the steps, and a tin roof on rafters
	var pd := 2.6
	var pz0 := hd
	var pz1 := hd + pd
	kit.box("plank_dk", Vector3(0, -0.1, (pz0 + pz1) * 0.5), Vector3(w + 0.4, 0.52, pd), 1)
	for i in int(w / 0.5) + 1:
		kit.box("plank", Vector3(-hw - 0.1 + i * 0.5, 0.17, (pz0 + pz1) * 0.5), Vector3(0.46, 0.03, pd - 0.04), 0)
	var posts := [-hw - 0.1, -1.6, door_x - 0.85, door_x + 0.85, hw + 0.1]
	var ptop := TH_H1 - 0.15
	for px in posts:
		kit.box("plank_dk", Vector3(px, ptop * 0.5 + 0.1, pz1 - 0.1), Vector3(0.16, ptop, 0.16), 2)
	kit.box("plank_dk", Vector3(0, ptop + 0.1, pz1 - 0.1), Vector3(w + 0.5, 0.18, 0.2), 0)
	for i in 7:
		var rx := -hw + i * w / 6.0
		# (under the tin, at its slope: they used to poke up through it)
		kit.box("plank_dk", Vector3(rx, ptop + 0.26, (pz0 + pz1) * 0.5 + 0.2), Vector3(0.08, 0.12, pd + 0.4), 0, Basis(Vector3.RIGHT, 0.1))
	kit.box("tin", Vector3(0, ptop + 0.38, (pz0 + pz1) * 0.5 + 0.2), Vector3(w + 0.9, 0.05, pd + 0.6), 0, Basis(Vector3.RIGHT, 0.1))
	_rail(kit, Vector3(-hw - 0.1, 0.18, pz1 - 0.1), Vector3(door_x - 0.85, 0.18, pz1 - 0.1), 1)
	_rail(kit, Vector3(door_x + 0.85, 0.18, pz1 - 0.1), Vector3(hw + 0.1, 0.18, pz1 - 0.1), 1)
	_rail(kit, Vector3(-hw - 0.1, 0.18, pz0 + 0.1), Vector3(-hw - 0.1, 0.18, pz1 - 0.1), 1)
	_rail(kit, Vector3(hw + 0.1, 0.18, pz0 + 0.1), Vector3(hw + 0.1, 0.18, pz1 - 0.1), 1)
	# steps down from the porch at the door
	for i in 2:
		kit.box("plank_dk", Vector3(door_x, -0.04 - i * 0.17, pz1 + 0.18 + i * 0.34), Vector3(1.6, 0.17 + (1 - i) * 0.17, 0.36), 1)
	# a lamp under the porch roof and one in each room, hung
	kit.lamps.append([Vector3(door_x, ptop - 0.2, hd + 1.2), Color(1.0, 0.8, 0.55), 6.0])
	kit.lamps.append([Vector3(1.0, TH_F2 - 0.6, 0.0), Color(1.0, 0.84, 0.6), 8.0])
	kit.lamps.append([Vector3(1.5, top - 0.5, 0.0), Color(1.0, 0.84, 0.6), 7.0])
	# --- inside, downstairs: a kitchen along the back, a table, a stove and its pipe, shelves
	kit.box("plank", Vector3(2.0, 0.6, -hd + 0.45), Vector3(4.6, 0.9, 0.6), 1)
	kit.box("plank_dk", Vector3(2.0, 1.07, -hd + 0.45), Vector3(4.7, 0.05, 0.66), 0)
	kit.box("metal", Vector3(1.0, 1.06, -hd + 0.45), Vector3(0.7, 0.06, 0.45), 0)
	kit.box("metal_dk", Vector3(hw - 0.6, 0.56, -1.1), Vector3(0.8, 0.8, 0.7), 1)
	kit.cyl("metal_dk", Vector3(hw - 0.6, 0.96, -1.1), 0.08, 0.08, TH_F2 - 0.96, 8, 0)
	for sy in [1.5, 1.95]:
		kit.box("plank_dk", Vector3(2.0, sy, -hd + t * 0.5 + 0.16), Vector3(3.2, 0.04, 0.3), 0)
	kit.item("cram", Vector3(1.2, 1.55, -hd + 0.3), 0.3)
	kit.item("stew", Vector3(1.45, 1.55, -hd + 0.3), -0.2)
	kit.item("purified_water", Vector3(2.6, 1.56, -hd + 0.3), 0.0)
	kit.item("dirty_water", Vector3(3.0, 1.12, -hd + 0.45), 0.4)
	# --- upstairs: a bed under the east windows, a rag rug, a crate for a table
	var u := TH_F2
	kit.box("plank_dk", Vector3(hw - 1.1, u + 0.2, 0.3), Vector3(1.5, 0.3, 2.1), 1)
	kit.box("mattress", Vector3(hw - 1.1, u + 0.42, 0.3), Vector3(1.4, 0.16, 2.0), 0)
	kit.box("cloth_white", Vector3(hw - 1.1, u + 0.53, -0.5), Vector3(0.9, 0.1, 0.35), 0)
	kit.box("cloth_red", Vector3(hw - 1.1, u + 0.51, 0.65), Vector3(1.42, 0.04, 1.3), 0)
	kit.box("plank_dk", Vector3(hw - 1.1, u + 0.6, -0.8), Vector3(1.5, 0.9, 0.08), 0)
	kit.box("cloth_red", Vector3(0.8, u + 0.012, 0.2), Vector3(2.0, 0.02, 1.4), 0)

# a rail along a run: posts, a top and bottom rail, balusters (base: the floor it stands on); col 1 a collider
static func _rail(kit: Kit, a: Vector3, b: Vector3, col := 1) -> void:
	var v := b - a
	var L := v.length()
	if L < 0.05:
		return
	var u := v / L
	var along_x := absf(u.x) > absf(u.z)
	var size_of := func(l: float, h: float, th: float) -> Vector3: return Vector3(l, h, th) if along_x else Vector3(th, h, l)
	var mid := (a + b) * 0.5
	kit.box("plank_dk", Vector3(mid.x, a.y + 0.95, mid.z), size_of.call(L + 0.08, 0.07, 0.09), 0)
	kit.box("plank_dk", Vector3(mid.x, a.y + 0.2, mid.z), size_of.call(L, 0.05, 0.05), 0)
	var n := maxi(1, int(L / 1.6))
	for i in n + 1:
		var p := a + u * (L * i / n)
		kit.box("plank_dk", Vector3(p.x, a.y + 0.5, p.z), Vector3(0.09, 1.0, 0.09), 0)
	var nb := int(L / 0.14)
	for i in nb:
		var p2 := a + u * (L * (i + 0.5) / nb)
		kit.box("plank", Vector3(p2.x, a.y + 0.57, p2.z), Vector3(0.035, 0.72, 0.035), 0)
	if col > 0:
		kit.shape(Vector3(mid.x, a.y + 0.55, mid.z), size_of.call(L, 1.1, 0.12))

# boards sloping from the ground up to a floor's edge (local z = edge, outward +z), gentle enough to walk up
static func _door_ramp(kit: Kit, d: Dictionary, x: float, edge: float, width: float) -> void:
	var g := _lifty(d, Vector3(x, 0, edge + 0.6))
	var rise := 0.16 - minf(g, 0.0)
	var l := maxf(0.6, rise / 0.42)
	g = _lifty(d, Vector3(x, 0, edge + l))
	rise = 0.16 - minf(g, 0.0)
	l = maxf(0.6, rise / 0.42)
	var ang := atan2(rise, l)
	var len := sqrt(l * l + rise * rise)
	var c := Vector3(x, 0.16 - rise * 0.5 - 0.05, edge + l * 0.5)
	kit.box("plank_dk", c, Vector3(width, 0.1, len), 2, Basis(Vector3.RIGHT, ang))
	# a sill so the ramp meets the floor flush
	kit.box("plank_dk", Vector3(x, 0.13, edge - 0.05), Vector3(width, 0.06, 0.14), 0)

static func _cabin(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 6))
	var dd := float(d.get("d", 5))
	var hw := w * 0.5
	var hd := dd * 0.5
	var h := 2.5
	var ft := 0.7 + float(d.get("_sink", 0.0))
	kit.box("concrete_dk", Vector3(0, -ft * 0.5, 0), Vector3(w + 0.2, ft, dd + 0.2), 1)
	kit.box("plank_dk", Vector3(0, 0.08, 0), Vector3(w - 0.1, 0.16, dd - 0.1), 1)
	_wall(kit, "log", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), h, [[1.2, 0.9, 1.0, 1.7]], 0.26)
	_wall(kit, "log", Vector3(-hw, 0, -hd + 0.13), Vector3(-hw, 0, hd - 0.13), h, [], 0.26)
	_wall(kit, "log", Vector3(hw, 0, -hd + 0.13), Vector3(hw, 0, hd - 0.13), h, [[0.0, 0.9, 1.0, 1.7]], 0.26)
	_wall(kit, "log", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, [[-0.8, 1.1, 0.0, 2.05], [1.4, 0.9, 1.0, 1.7]], 0.26)
	# gable ends and a tin roof in two slopes
	var rise := 1.4
	kit.prism("log", Vector3(0, h, -hd), w, rise, 0.26)
	kit.prism("log", Vector3(0, h, hd), w, rise, 0.26)
	var ang := atan2(rise, hw)
	var sl := sqrt(hw * hw + rise * rise) + 0.5
	kit.box("tin", Vector3(-hw * 0.5 - 0.12, h + rise * 0.5 + 0.12, 0), Vector3(sl, 0.07, dd + 0.8), 0, Basis(Vector3.BACK, ang))
	kit.box("tin", Vector3(hw * 0.5 + 0.12, h + rise * 0.5 + 0.12, 0), Vector3(sl, 0.07, dd + 0.8), 0, Basis(Vector3.BACK, -ang))
	kit.box("plank_dk", Vector3(0, h + 0.05, 0), Vector3(w - 0.3, 0.1, dd - 0.3), 0)
	# a stovepipe, a porch
	kit.cyl("metal", Vector3(hw - 1.0, h + 0.6, -0.8), 0.12, 0.12, 1.6, 8, 0)
	kit.box("plank_dk", Vector3(0, 0.08, hd + 0.9), Vector3(w, 0.16, 1.8), 1)
	_door_ramp(kit, d, -0.8, hd + 1.8, 1.6)
	var dl := Basis(Vector3.UP, -1.7)
	kit.box("plank_v", Vector3(-1.35, 0, hd) + dl * Vector3(0.5, 1.0, 0.03), Vector3(1.0, 2.0, 0.05), 0, dl)

static func _outhouse(kit: Kit) -> void:
	kit.box("plank_dk", Vector3(0, 0.06, 0), Vector3(1.3, 0.12, 1.3), 1)
	_wall(kit, "plank_v", Vector3(-0.65, 0, -0.65), Vector3(0.65, 0, -0.65), 2.2, [], 0.06)
	_wall(kit, "plank_v", Vector3(-0.65, 0, -0.62), Vector3(-0.65, 0, 0.62), 2.2, [], 0.06)
	_wall(kit, "plank_v", Vector3(0.65, 0, -0.62), Vector3(0.65, 0, 0.62), 2.2, [], 0.06)
	kit.box("plank_v", Vector3(0, 1.05, 0.66), Vector3(1.2, 2.0, 0.05), 0)
	kit.box("tin", Vector3(0, 2.3, 0), Vector3(1.6, 0.06, 1.7), 0, Basis(Vector3.RIGHT, 0.15))

static func _stall(kit: Kit, d: Dictionary) -> void:
	kit.box("plank", Vector3(0, 0.45, 0.3), Vector3(2.6, 0.9, 0.7), 1)
	kit.box("plank_dk", Vector3(0, 0.93, 0.3), Vector3(2.75, 0.06, 0.85), 0)
	for p in [Vector2(-1.3, -0.5), Vector2(1.3, -0.5), Vector2(-1.3, 0.75), Vector2(1.3, 0.75)]:
		kit.box("log", Vector3(p.x, 1.2 if p.y < 0 else 1.05, p.y), Vector3(0.1, 2.4 if p.y < 0 else 2.1, 0.1), 0)
	kit.box("canvas_red" if String(d.get("goods", "")) == "food" else "canvas", Vector3(0, 2.25, 0.15), Vector3(3.0, 0.05, 1.9), 0, Basis(Vector3.RIGHT, -0.16))
	for i in 5:
		kit.box("canvas" if i % 2 == 0 else "plank", Vector3(-1.0 + i * 0.5, 1.03, 0.3 + sin(i * 2.0) * 0.12), Vector3(0.3, 0.16, 0.25), 0)

static func _water_tower(kit: Kit, d: Dictionary) -> void:
	# each leg reaches down to the ground under it (build 19: on a slope the low legs hung in the air)
	for p in [Vector2(-1.7, -1.7), Vector2(1.7, -1.7), Vector2(-1.7, 1.7), Vector2(1.7, 1.7)]:
		var lo := minf(0.0, _lifty(d, Vector3(p.x, 0, p.y))) - 0.3
		kit.box("log", Vector3(p.x, (7.0 + lo) * 0.5, p.y), Vector3(0.25, 7.0 - lo, 0.25), 1)
	# (build 42: two braces that reached neither leg hung in the air) on each side, a girt between the legs and an
	# X of braces from leg to leg, in two bays
	for side in 4:
		var ax := Vector3(1, 0, 0) if side < 2 else Vector3(0, 0, 1)
		var nrm := (Vector3(0, 0, 1) if side < 2 else Vector3(1, 0, 0)) * (1.0 if side % 2 == 0 else -1.0)
		var a := nrm * 1.7 - ax * 1.7
		var b := nrm * 1.7 + ax * 1.7
		for y in [3.4, 6.8]:
			_beam(kit, "plank_dk", a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.08, 0)
		for bay in [[0.4, 3.4], [3.4, 6.8]]:
			_beam(kit, "plank_dk", a + Vector3(0, bay[0], 0), b + Vector3(0, bay[1], 0), 0.06, 0)
			_beam(kit, "plank_dk", b + Vector3(0, bay[0], 0), a + Vector3(0, bay[1], 0), 0.06, 0)
	kit.box("plank_dk", Vector3(0, 7.05, 0), Vector3(4.2, 0.14, 4.2), 2)
	kit.cyl("tin", Vector3(0, 7.1, 0), 2.1, 2.1, 3.4, 16, 2)
	kit.cone("tin_red", Vector3(0, 10.5, 0), 2.3, 0.6, 12)
	kit.box("metal", Vector3(2.15, 3.6, 0), Vector3(0.06, 7.2, 0.45), 0)

static func _watchtower(kit: Kit, d: Dictionary) -> void:
	# (build 32, "make the tower realistic") a lookout built the way they are: four legs splayed out at the foot and
	# braced with crossed timbers on every side, joists under the deck, a waist-high wall of planks and tin with
	# corner posts carrying a pitched tin roof, and a proper ladder (two rails, a rung every foot) up to a gap in the
	# wall. Before it was four poles, a box on top, a roof slab at a slant and a board leaning on a leg for a ladder.
	var deck := 4.6
	var top := 1.3
	var foot := 1.65
	var legs := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for p in legs:
		var lo := minf(0.0, _lifty(d, Vector3(p.x * foot, 0, p.y * foot))) - 0.3
		var a := Vector3(p.x * foot, lo, p.y * foot)
		var b := Vector3(p.x * top, deck + 0.1, p.y * top)
		_beam(kit, "log", a, b, 0.22, 1)
	# girts and crossed braces on the four sides, in two bays
	var hs := [0.35, 2.4, deck - 0.15]
	var w_at := func(y: float) -> float: return foot + (top - foot) * clampf(y / deck, 0.0, 1.0)
	for side in 4:
		var ax := Vector3(1, 0, 0) if side < 2 else Vector3(0, 0, 1)
		var nrm := (Vector3(0, 0, 1) if side < 2 else Vector3(1, 0, 0)) * (1.0 if side % 2 == 0 else -1.0)
		for y in hs:
			var w: float = w_at.call(y)
			_beam(kit, "plank_dk", nrm * w + ax * -w + Vector3(0, y, 0), nrm * w + ax * w + Vector3(0, y, 0), 0.1, 0)
		for k in 2:
			var y0: float = hs[k]
			var y1: float = hs[k + 1]
			var w0: float = w_at.call(y0)
			var w1: float = w_at.call(y1)
			_beam(kit, "plank_dk", nrm * w0 + ax * -w0 + Vector3(0, y0, 0), nrm * w1 + ax * w1 + Vector3(0, y1, 0), 0.08, 0)
			_beam(kit, "plank_dk", nrm * w0 + ax * w0 + Vector3(0, y0, 0), nrm * w1 + ax * -w1 + Vector3(0, y1, 0), 0.08, 0)
	# the deck on its joists, overhanging the legs a little
	for i in 4:
		kit.box("log", Vector3(-1.2 + i * 0.8, deck - 0.12, 0), Vector3(0.12, 0.14, 3.2), 0)
	kit.box("plank_dk", Vector3(0, deck + 0.02, 0), Vector3(3.2, 0.1, 3.2), 2)
	# the wall round it: planks and tin sheet, a gap on the ladder side (+z, at x 0.9) to climb through
	var wall_h := 1.05
	var pieces := [[Vector3(0, 0, -1.55), Vector3(3.2, 0, 0.06)], [Vector3(-1.55, 0, 0), Vector3(0.06, 0, 3.2)], [Vector3(1.55, 0, 0), Vector3(0.06, 0, 3.2)],
		[Vector3(-0.45, 0, 1.55), Vector3(2.3, 0, 0.06)]]
	var mats := ["tin", "plank_v", "tin_red", "plank_v"]
	for i in pieces.size():
		var c: Vector3 = pieces[i][0] + Vector3(0, deck + 0.08 + wall_h * 0.5, 0)
		var s: Vector3 = pieces[i][1] + Vector3(0, wall_h, 0)
		kit.box(mats[(i + int(d.x)) % mats.size()], c, s, 2, Basis(Vector3.UP, sin(i * 2.3 + d.z) * 0.01))
		# a rail along the top
		kit.box("plank_dk", c + Vector3(0, wall_h * 0.5 + 0.03, 0), s * Vector3(1, 0, 1) + Vector3(0.06, 0.06, 0.06), 0)
	# corner posts up to the roof, a pitched roof of tin on two rafters, a ridge board
	var roof := deck + 2.25
	for p in legs:
		kit.box("log", Vector3(p.x * 1.5, (deck + roof) * 0.5, p.y * 1.5), Vector3(0.12, roof - deck, 0.12), 0)
	var pitch := 0.38
	var half := 1.9 / cos(pitch)
	for sg in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, -sg * pitch)
		kit.box("tin_red", Vector3(sg * 0.9, roof + 0.35, 0), Vector3(half, 0.05, 3.7), 0, b)
		kit.box("log", Vector3(sg * 0.9, roof + 0.3, -1.5), Vector3(half, 0.1, 0.1), 0, b)
		kit.box("log", Vector3(sg * 0.9, roof + 0.3, 1.5), Vector3(half, 0.1, 0.1), 0, b)
	kit.box("plank_dk", Vector3(0, roof + 0.7, 0), Vector3(0.12, 0.1, 3.8), 0)
	kit.box("log", Vector3(0, roof, -1.5), Vector3(3.1, 0.1, 0.1), 0)
	kit.box("log", Vector3(0, roof, 1.5), Vector3(3.1, 0.1, 0.1), 0)
	# the ladder, outside the +z face, leaning in a little to the gap in the wall
	var lx := 0.95
	var lg := minf(0.0, _lifty(d, Vector3(lx, 0, 2.3))) - 0.1
	var lb := Vector3(lx, lg, 2.35)
	var lt := Vector3(lx, deck + 0.95, 1.62)
	for sx in [-0.22, 0.22]:
		_beam(kit, "plank_dk", lb + Vector3(sx, 0, 0), lt + Vector3(sx, 0, 0), 0.07, 0)
	var n := int((lt.y - lb.y) / 0.3)
	for i in range(1, n):
		var p := lb.lerp(lt, float(i) / n)
		kit.box("plank", p, Vector3(0.44, 0.04, 0.05), 0)

# a timber from a to b, square, thick t
static func _beam(kit: Kit, m: String, a: Vector3, b: Vector3, t: float, col := 0) -> void:
	var dv := b - a
	var L := dv.length()
	if L < 0.01:
		return
	var y := dv / L
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	kit.box(m, (a + b) * 0.5, Vector3(t, L, t), col if col != 1 else 2, Basis(x, y, z))

static func _fence(kit: Kit, d: Dictionary) -> void:
	# a run of scrap sheets nailed to posts, along local x
	var l := float(d.get("len", 10.0))
	var n := int(l / 1.8)
	# each sheet and post follows the ground under it, down into it on the low side (build 20: on a slope the run
	# hung in the air at one end)
	for i in n:
		var x := -l * 0.5 + (i + 0.5) * l / n
		var g := minf(_lifty(d, Vector3(x - l / n * 0.5, 0, 0)), _lifty(d, Vector3(x + l / n * 0.5, 0, 0)))
		var gt := _lifty(d, Vector3(x, 0, 0))
		var hh := 2.2 + sin(i * 1.9 + d.x) * 0.25
		var bot := g - 0.15
		kit.box(["tin", "tin_red", "plank_v", "tin_teal"][(i + int(d.z)) % 4], Vector3(x, (bot + gt + hh) * 0.5, 0), Vector3(l / n + 0.05, gt + hh - bot, 0.06), 1, Basis(Vector3.FORWARD, sin(i * 3.1) * 0.03))
	for i in n + 1:
		var px := -l * 0.5 + i * l / n
		var g := _lifty(d, Vector3(px, 0, -0.1))
		kit.box("log", Vector3(px, g + 1.25 - 0.15, -0.1), Vector3(0.12, 2.8, 0.12), 0)

static func _palisade(kit: Kit, d: Dictionary) -> void:
	var rad := float(d.get("rad", 25.0))
	var gate := float(d.get("gate", PI))
	var gap := float(d.get("gap", 0.15))
	var n := int(TAU * rad / 0.42)
	var seg_start := -1
	for i in n:
		var a := i * TAU / n
		var da := wrapf(a - gate, -PI, PI)
		if absf(da) < gap:
			continue
		var p := Vector3(cos(a) * rad, 0, sin(a) * rad)
		# (build 38: each post stands in the ground under it: the ring was laid flat and floated over the slope)
		p.y = _lift(d, p.x, p.z)
		var hh := 3.3 + sin(i * 2.7) * 0.25 + sin(i * 0.31) * 0.2
		kit.cyl("log", p + Vector3(0, -0.6, 0), 0.21, 0.19, hh + 0.6, 6, 0)
		kit.cone("log", p + Vector3(0, hh, 0), 0.19, 0.5, 6)
	# its solid: short chords round the ring
	var chords := int(TAU * rad / 2.5)
	for i in chords:
		var a0 := i * TAU / chords
		var a1 := (i + 1) * TAU / chords
		if absf(wrapf((a0 + a1) * 0.5 - gate, -PI, PI)) < gap + 0.02:
			continue
		var p0 := Vector3(cos(a0) * rad, 0, sin(a0) * rad)
		var p1 := Vector3(cos(a1) * rad, 0, sin(a1) * rad)
		var gy := minf(_lift(d, p0.x, p0.z), _lift(d, p1.x, p1.z))
		var lo := p0.min(p1) - Vector3(0.2, 0, 0.2)
		lo.y = gy
		var hi := p0.max(p1) + Vector3(0.2, 3.3, 0.2)
		hi.y = maxf(_lift(d, p0.x, p0.z), _lift(d, p1.x, p1.z)) + 3.3
		kit.solid_box(AABB(lo, hi - lo))
	# the gate posts, taller, with skulls
	for s in [-1.0, 1.0]:
		var a: float = gate + s * (gap + 0.01)
		var p := Vector3(cos(a) * rad, 0, sin(a) * rad)
		p.y = _lift(d, p.x, p.z)
		kit.cyl("log", p + Vector3(0, -0.5, 0), 0.3, 0.26, 5.1, 7, 0)
		kit.box("bone", p + Vector3(0, 4.75, 0), Vector3(0.32, 0.3, 0.36), 0)

static func _tipi(kit: Kit, d: Dictionary) -> void:
	var r := float(d.get("rad", 2.4))
	var h := r * 1.7
	var face := float(d.get("face", 0.0))
	# (build 38: "teepees should be enterable") the hide drawn both sides, open at the door flap: the segment facing
	# out has only its top, above head height; the walls are solid but the doorway isn't
	var seg := 12
	var top := Vector3(0, h * 0.92, 0)
	var dh := 0.58
	for k in seg:
		var a0 := face + (k - 0.5) * TAU / seg
		var a1 := face + (k + 0.5) * TAU / seg
		var b0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var b1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		if k == 0:
			var u0 := b0.lerp(top, dh)
			var u1 := b1.lerp(top, dh)
			kit.tri2("hide", u0, top, u1)
			# the flap pulled back to one side
			kit.tri2("hide", b1, b1.lerp(top, dh), b1 + (b1 - b0).normalized() * 0.5 + Vector3(0, 0.2, 0))
			continue
		kit.tri2("hide", b0, top, b1)
	for k in seg:
		if k == 0 or k == seg - 1:
			continue
		var am := face + (k + 0.5) * TAU / seg
		var cp := Vector3(cos(am) * r * 0.92, 0, sin(am) * r * 0.92)
		kit.solid_box(AABB(cp - Vector3(0.3, 0, 0.3), Vector3(0.6, h * 0.5, 0.6)))
	# inside: a ring of hearth stones, sleeping furs round the back, a willow backrest
	for k in 7:
		var a := k * TAU / 7.0
		kit.box("concrete_dk", Vector3(cos(a) * 0.42, 0.06, sin(a) * 0.42), Vector3(0.16, 0.12, 0.14), 0, Basis(Vector3.UP, a))
	kit.box("burnt", Vector3(0, 0.02, 0), Vector3(0.6, 0.03, 0.6), 0)
	for k in 3:
		var a := face + PI + (k - 1) * 0.8
		kit.box("hide", Vector3(cos(a) * r * 0.62, 0.05, sin(a) * r * 0.62), Vector3(1.1, 0.06, 0.7), 0, Basis(Vector3.UP, -a + PI * 0.5))
	for i in 6:
		var a := i * TAU / 6.0 + 0.2
		var foot := Vector3(cos(a) * r * 0.97, 0, sin(a) * r * 0.97)
		var ptop := Vector3(cos(a) * -0.25, h * 1.12, sin(a) * -0.25)
		kit.pole("log", foot, ptop, 0.05)

	# paint: a ring of ochre handprints
	kit.cone("ochre", Vector3(0, h * 0.55, 0), r * 0.47, h * 0.06, 10, face, true)
	# (build 47: "make tents better at ashborn camp") the smoke flaps propped open on their own poles either side of
	# the top, soot blackening the hide round the smoke hole, the hem pegged down all round, a painted band of black
	# ash above the ochre, a bone-and-feather charm at the door
	var fd := Vector3(cos(face), 0, sin(face))
	var side := Vector3(-fd.z, 0, fd.x)
	for sd in [-1.0, 1.0]:
		var f0 := top + side * float(sd) * 0.05 - Vector3(0, 0.05, 0)
		var f1 := top.lerp(Vector3(fd.x * r, 0, fd.z * r) + side * float(sd) * r * 0.5, 0.3)
		var f2 := f1 + side * float(sd) * 0.55 + Vector3(0, 0.5, 0)
		kit.tri2("hide", f0, f1, f2)
		kit.pole("log", f2, Vector3(fd.x * r * 1.4, 0, fd.z * r * 1.4) + side * float(sd) * r * 0.9, 0.03)
	kit.cone("burnt", top - Vector3(0, h * 0.2, 0), r * 0.22, h * 0.2, 10, face, false)
	kit.cone("dark", Vector3(0, h * 0.36, 0), r * 0.64, h * 0.04, 12, face, true)
	for k in 12:
		var a := face + (k + 0.5) * TAU / 12.0
		if k == 0 or k == 11:
			continue
		kit.pole("log", Vector3(cos(a) * (r + 0.12), -0.05, sin(a) * (r + 0.12)), Vector3(cos(a) * (r + 0.05), 0.22, sin(a) * (r + 0.05)), 0.025)
	var dp := Vector3(fd.x * r * 0.96, 0, fd.z * r * 0.96) + side * r * 0.32
	kit.pole("straw", dp + Vector3(0, 1.7, 0), dp + Vector3(0, 1.2, 0), 0.006)
	kit.cyl("bone", dp + Vector3(0, 1.08, 0), 0.05, 0.03, 0.12, 6, 0)
	for k in 3:
		kit.box("ochre" if k != 1 else "cloth_white", dp + Vector3(0.03 * k - 0.03, 0.95, 0), Vector3(0.03, 0.22, 0.01), 0, Basis(Vector3.UP, face) * Basis(Vector3.BACK, (k - 1) * 0.2))

static func _longhouse(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 12))
	var dd := float(d.get("d", 7))
	var hw := w * 0.5
	var hd := dd * 0.5
	var h := 2.4
	kit.box("plank_dk", Vector3(0, 0.08, 0), Vector3(w - 0.2, 0.16, dd - 0.2), 1)
	_wall(kit, "log", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), h, [], 0.3)
	_wall(kit, "log", Vector3(-hw, 0, -hd + 0.15), Vector3(-hw, 0, hd - 0.15), h, [], 0.3)
	_wall(kit, "log", Vector3(hw, 0, -hd + 0.15), Vector3(hw, 0, hd - 0.15), h, [], 0.3)
	_wall(kit, "log", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, [[0.0, 1.6, 0.0, 2.2]], 0.3)
	var rise := 2.2
	kit.prism("log", Vector3(0, h, -hd), w, rise, 0.3, true)
	kit.prism("log", Vector3(0, h, hd), w, rise, 0.3, true)
	# (build 38: "fix the roof": two thin hides that didn't meet the gables or each other.) Rafters from the walls to
	# the ridge pole, the hides laid over them thick and overhanging the walls and the gable ends, meeting at the
	# ridge, and a smoke hole over the hearth with its little hood
	var ang := atan2(rise, hd)
	var sl := sqrt(hd * hd + rise * rise) + 0.9
	for sz in [-1.0, 1.0]:
		var mid := Vector3(0, h + rise * 0.5 + 0.12, sz * (hd * 0.5 + 0.18))
		kit.box("hide", mid, Vector3(w + 1.6, 0.16, sl), 1, Basis(Vector3.RIGHT, sz * ang))
		for i in 7:
			var x := -hw + 0.4 + i * (w - 0.8) / 6.0
			kit.pole("log", Vector3(x, h - 0.05, sz * (hd + 0.45)), Vector3(x, h + rise, 0), 0.07)
	kit.cyl("log", Vector3(-hw - 0.8, h + rise + 0.12, 0), 0.16, 0.16, w + 1.6, 6, 0, Basis(Vector3.BACK, -PI * 0.5))
	kit.box("hide", Vector3(0, h + rise + 0.45, 0), Vector3(1.2, 0.08, 0.9), 0)
	for sx in [-0.5, 0.5]:
		kit.pole("log", Vector3(sx, h + rise + 0.1, 0), Vector3(sx, h + rise + 0.45, 0), 0.04)
	# horns over the door, a hide curtain pulled aside
	kit.box("bone", Vector3(0, h + 0.5, hd + 0.2), Vector3(0.5, 0.35, 0.3), 0)
	kit.box("bone", Vector3(-0.45, h + 0.7, hd + 0.2), Vector3(0.6, 0.08, 0.08), 0, Basis(Vector3.BACK, 0.6))
	kit.box("bone", Vector3(0.45, h + 0.7, hd + 0.2), Vector3(0.6, 0.08, 0.08), 0, Basis(Vector3.BACK, -0.6))
	kit.box("hide", Vector3(-0.65, 1.1, hd + 0.18), Vector3(0.5, 2.1, 0.04), 0)
	# inside: sleeping furs and a hearth stone
	for i in 4:
		kit.box("hide", Vector3(-hw + 1.6 + i * 2.6, 0.2, -hd + 1.0), Vector3(1.8, 0.08, 1.2), 0, Basis(Vector3.UP, sin(i) * 0.2))
	kit.box("concrete_dk", Vector3(0, 0.22, 0.2), Vector3(1.4, 0.14, 1.4), 0)

static func _totem(kit: Kit, d: Dictionary) -> void:
	var h := float(d.get("h", 4.5))
	kit.cyl("log", Vector3(0, -0.3, 0), 0.28, 0.24, h + 0.3, 8, 1)
	var cols := ["red", "ochre", "dark", "bone"]
	for i in int(h / 0.9):
		kit.cyl(cols[i % 4], Vector3(0, 0.5 + i * 0.9, 0), 0.3, 0.29, 0.22, 8, 0)
		kit.box("dark", Vector3(0, 0.85 + i * 0.9, 0.27), Vector3(0.24, 0.1, 0.06), 0)
	kit.box("bone", Vector3(0, h + 0.15, 0.05), Vector3(0.36, 0.32, 0.42), 0)
	kit.box("dark", Vector3(-0.09, h + 0.18, 0.27), Vector3(0.08, 0.08, 0.02), 0)
	kit.box("dark", Vector3(0.09, h + 0.18, 0.27), Vector3(0.08, 0.08, 0.02), 0)
	kit.box("bone", Vector3(-0.42, h + 0.4, 0), Vector3(0.55, 0.07, 0.07), 0, Basis(Vector3.BACK, 0.7))
	kit.box("bone", Vector3(0.42, h + 0.4, 0), Vector3(0.55, 0.07, 0.07), 0, Basis(Vector3.BACK, -0.7))

static func _rack(kit: Kit) -> void:
	for x in [-1.4, 1.4]:
		kit.box("log", Vector3(x, 1.0, 0), Vector3(0.12, 2.0, 0.12), 1)
	kit.cyl("log", Vector3(-1.6, 1.85, 0), 0.06, 0.06, 3.2, 5, 0, Basis(Vector3.BACK, -PI * 0.5))
	for i in 3:
		kit.box("hide", Vector3(-0.9 + i * 0.9, 1.25, 0), Vector3(0.75, 1.1 - (i % 2) * 0.2, 0.04), 0, Basis(Vector3.UP, sin(i * 2.0) * 0.15))

static func _snag(kit: Kit) -> void:
	kit.cyl("burnt", Vector3(0, -0.2, 0), 0.45, 0.12, 9.0, 8, 1)
	for i in 6:
		var a := i * 1.7
		var y := 3.0 + i * 0.85
		var dir := Vector3(cos(a), 0.55, sin(a)).normalized()
		kit.pole("burnt", Vector3(0, y, 0), Vector3(0, y, 0) + dir * (2.2 - i * 0.2), 0.08)
		# charms: bone and red cloth hanging from the branch ends
		var end := Vector3(0, y, 0) + dir * (1.9 - i * 0.2)
		kit.box("bone" if i % 2 == 0 else "red", end + Vector3(0, -0.4, 0), Vector3(0.12, 0.4, 0.04), 0)

static func _log_seat(kit: Kit, d: Dictionary) -> void:
	var yb := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var lo := minf(_lifty(d, Vector3(-0.8, 0, 0)), _lifty(d, Vector3(0.8, 0, 0)))
	kit.cyl("log", yb * Vector3(-0.9, 0.2 + lo * 0.5, 0), 0.22, 0.2, 1.8, 10, 0, yb * Basis(Vector3.BACK, -PI * 0.5))
	# a bark split along the top where people sit, and a stub of branch
	kit.box("plank_dk", yb * Vector3(0, 0.41 + lo * 0.5, 0), Vector3(1.5, 0.03, 0.2), 0, yb)
	kit.cyl("log", yb * Vector3(0.5, 0.25 + lo * 0.5, 0.15), 0.05, 0.03, 0.3, 5, 0, yb * Basis(Vector3.RIGHT, 1.1))

static func _lookout(kit: Kit, d: Dictionary) -> void:
	# build 22: rebuilt so you can climb it. Eight flights switch back and forth inside the frame, each with solid rails
	# on both sides; the cab floor is a U round the stairwell (the old floor sat a metre and a half over the last two
	# flights, and nobody could get their head past it); the legs and the first flight reach the ground on a slope.
	var top := 12.0
	for p in [Vector2(-2.5, -2.5), Vector2(2.5, -2.5), Vector2(-2.5, 2.5), Vector2(2.5, 2.5)]:
		var lo := minf(0.0, _lifty(d, Vector3(p.x, 0, p.y))) - 0.4
		kit.box("metal", Vector3(p.x, (top + lo) * 0.5, p.y), Vector3(0.22, top - lo, 0.22), 1)
		kit.box("concrete", Vector3(p.x, lo + 0.25, p.y), Vector3(0.6, 0.7, 0.6), 0)
	for lv in 3:
		var y := 2.0 + lv * 3.6
		for sd in [-2.5, 2.5]:
			kit.box("metal", Vector3(0, y + 1.8, sd), Vector3(5.4, 0.08, 0.08), 0, Basis(Vector3.FORWARD, 0.6 * (1 if lv % 2 == 0 else -1)))
	var flights := 8
	var rise := top / flights
	var run := 3.4
	var ang := atan2(rise, run)
	var slope := sqrt(run * run + rise * rise)
	for i in flights:
		var y0 := i * rise
		var zs := 0.8 if i % 2 == 0 else -0.8
		var dirx := 1.0 if i % 2 == 0 else -1.0
		var b := Basis(Vector3.BACK, ang * dirx)
		var c := Vector3(0, y0 + rise * 0.5, zs)
		kit.box("plank_dk", c, Vector3(slope, 0.1, 1.4), 2, b)
		# treads, so it reads as a stair and not a ramp
		for k in 9:
			var t := (k + 0.5) / 9.0 - 0.5
			kit.box("plank", c + b * Vector3(t * slope, 0.07, 0), Vector3(0.06, 0.04, 1.4), 0, b)
		# rails on both sides at waist height, solid
		for side in [-0.72, 0.72]:
			kit.box("metal", c + Vector3(0, 0.95, side), Vector3(slope, 0.06, 0.06), 2, b)
			kit.box("metal", c + Vector3(0, 0.5, side), Vector3(slope, 0.04, 0.04), 2, b)
			for k in 3:
				var t2 := (k / 2.0 - 0.5) * 0.92
				kit.box("metal", c + b * Vector3(t2 * slope, 0, 0) + Vector3(0, 0.47, side), Vector3(0.05, 0.95, 0.05), 0)
		if i < flights - 1:
			# the landing at the turn, railed on its open side
			kit.box("plank_dk", Vector3(2.2 * dirx, y0 + rise - 0.05, 0), Vector3(1.0, 0.1, 3.2), 2)
			kit.box("metal", Vector3(2.68 * dirx, y0 + rise + 0.95, 0), Vector3(0.06, 0.06, 3.2), 2)
			kit.box("metal", Vector3(2.68 * dirx, y0 + rise + 0.5, 0), Vector3(0.04, 0.04, 3.2), 2)
	# the foot of the first flight comes down to the ground
	var gfoot := _lifty(d, Vector3(-2.4, 0, 0.8))
	if gfoot < -0.08:
		var l := maxf(1.0, -gfoot / 0.42)
		var fa := atan2(-gfoot, l)
		kit.box("plank_dk", Vector3(-1.7 - l * 0.5, gfoot * 0.5 - 0.04, 0.8), Vector3(sqrt(l * l + gfoot * gfoot), 0.1, 1.4), 2, Basis(Vector3.BACK, -fa))
	# the cab floor: a U round the stairwell, open over the last landing
	kit.box("plank_dk", Vector3(0, top - 0.05, 2.15), Vector3(5.2, 0.1, 0.9), 2)
	kit.box("plank_dk", Vector3(0, top - 0.05, -2.15), Vector3(5.2, 0.1, 0.9), 2)
	kit.box("plank_dk", Vector3(-2.15, top - 0.05, 0), Vector3(0.9, 0.1, 3.4), 2)
	# a rail round the stairwell
	for rl in [[Vector3(0, top + 0.95, 1.68), Vector3(3.4, 0.06, 0.06)], [Vector3(0, top + 0.95, -1.68), Vector3(3.4, 0.06, 0.06)],
			[Vector3(1.68, top + 0.95, 0.9), Vector3(0.06, 0.06, 1.6)]]:
		kit.box("metal", rl[0], rl[1], 2)
		kit.box("metal", rl[0] - Vector3(0, 0.45, 0), rl[1] * Vector3(1, 0.7, 1), 2)
	# half walls, windows all round, corner posts, a pyramid roof
	for sw in [[Vector3(0, top + 0.5, -2.6), Vector3(5.4, 1.0, 0.12)], [Vector3(0, top + 0.5, 2.6), Vector3(5.4, 1.0, 0.12)],
			[Vector3(-2.6, top + 0.5, 0), Vector3(0.12, 1.0, 5.4)], [Vector3(2.6, top + 0.5, 0), Vector3(0.12, 1.0, 5.4)]]:
		kit.box("plank", sw[0], sw[1], 2)
		kit.box("plank_dk", sw[0] + Vector3(0, 0.52, 0), sw[1] * Vector3(1, 0.06, 1) + Vector3(0.06, 0, 0.06), 0)
		kit.box("glass", sw[0] + Vector3(0, 0.95, 0), sw[1] * Vector3(1, 0.9, 1), 0)
	for p in [Vector2(-2.6, -2.6), Vector2(2.6, -2.6), Vector2(-2.6, 2.6), Vector2(2.6, 2.6)]:
		kit.box("metal", Vector3(p.x, top + 1.25, p.y), Vector3(0.12, 2.5, 0.12), 0)
	kit.cone("tin_red", Vector3(0, top + 2.5, 0), 4.3, 1.4, 4, PI * 0.25)
	# the roof seen from inside the cab (build 24: a cone only shows its outside, so from the cab the roof wasn't
	# there and the aerial and the bell hung in the sky): a boarded ceiling with rafters, and the roof's underside
	kit.box("plank_dk", Vector3(0, top + 2.47, 0), Vector3(5.3, 0.05, 5.3), 0)
	for i in 5:
		kit.box("plank", Vector3(-2.2 + i * 1.1, top + 2.41, 0), Vector3(0.1, 0.08, 5.3), 0)
	kit.cone_under("tin_red", Vector3(0, top + 2.5, 0), 4.3, 1.4, 4, PI * 0.25)
	# on the roof, the radio aerial (stood on the roof's peak, stayed) and a lightning rod; in the cab, the
	# fire-finder, a stool, a cot, a water can, and the bell on its bracket under the ceiling
	kit.cyl("metal", Vector3(0, top + 3.86, 0), 0.04, 0.025, 3.0, 6, 0)
	kit.box("metal", Vector3(0, top + 6.2, 0), Vector3(0.9, 0.03, 0.03), 0)
	for gy in [Vector3(0.0, 0.0, 0.0)]:
		for k in 3:
			var a := k * TAU / 3.0
			kit.pole("metal", Vector3(0, top + 5.4, 0), Vector3(cos(a) * 1.6, top + 3.0, sin(a) * 1.6), 0.008)
	kit.pole("metal", Vector3(1.9, top + 2.45, -1.9), Vector3(1.9, top + 2.38, -1.9), 0.02)
	kit.cyl("metal", Vector3(-1.9, top, 2.1), 0.08, 0.08, 1.0, 6, 0)
	kit.cyl("metal", Vector3(-1.9, top + 1.0, 2.1), 0.4, 0.4, 0.08, 12, 0)
	kit.box("plank", Vector3(1.4, top + 0.42, 2.15), Vector3(1.9, 0.12, 0.75), 2)
	kit.box("mattress", Vector3(1.4, top + 0.52, 2.15), Vector3(1.8, 0.1, 0.65), 0)
	kit.cyl("plank_dk", Vector3(-2.0, top, -2.0), 0.2, 0.2, 0.5, 8, 0)
	kit.cyl("tin_teal", Vector3(-1.4, top, -2.15), 0.18, 0.18, 0.45, 10, 0)
	kit.cyl("metal", Vector3(1.9, top + 2.1, -1.9), 0.16, 0.22, 0.28, 10, 0)

static func _hospital(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 26))
	var dd := float(d.get("d", 16))
	var hw := w * 0.5
	var hd := dd * 0.5
	var h := 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var ft := 0.6 + float(d.get("_sink", 0.0))
	kit.box("concrete_dk", Vector3(0, -ft * 0.5, 0), Vector3(w + 0.4, ft, dd + 0.4), 1)
	kit.box("concrete", Vector3(0, 0.06, 0), Vector3(w - 0.2, 0.12, dd - 0.2), 1)
	var win := func(n: int, l: float) -> Array:
		var o: Array = []
		for i in n:
			o.append([-l * 0.5 + (i + 0.5) * l / n, 1.4, 1.1, 2.6])
		return o
	var back: Array = win.call(6, w)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), h, back, 0.3)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd + 0.15), Vector3(-hw, 0, hd - 0.15), h, win.call(3, dd), 0.3)
	_wall(kit, "concrete", Vector3(hw, 0, -hd + 0.15), Vector3(hw, 0, hd - 0.15), h, win.call(3, dd), 0.3)
	var front: Array = win.call(6, w)
	front[2] = [front[2][0] + 1.0, 3.0, 0.0, 3.0]          # the main doors, blown in
	front.remove_at(3)
	_wall(kit, "concrete", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, front, 0.3)
	# inner corridor walls with doorways
	_wall(kit, "concrete", Vector3(-hw + 0.3, 0, -1.5), Vector3(hw - 0.3, 0, -1.5), h, [[-8.0, 1.2, 0, 2.2], [-1.0, 1.2, 0, 2.2], [6.0, 1.2, 0, 2.2]], 0.18)
	_wall(kit, "concrete", Vector3(-4.0, 0, -hd + 0.3), Vector3(-4.0, 0, -1.6), h, [], 0.18)
	_wall(kit, "concrete", Vector3(3.0, 0, -hd + 0.3), Vector3(3.0, 0, -1.6), h, [], 0.18)
	# the upper floor fell in: what's left is a slab over the east wing and jagged stumps of wall above it
	kit.box("concrete", Vector3(hw * 0.5 + 0.5, h + 0.15, 0), Vector3(hw - 1.0, 0.3, dd - 0.6), 2)
	kit.box("concrete", Vector3(-hw + 2.5, h + 0.15, -hd + 2.0), Vector3(4.4, 0.3, 3.4), 2)
	# (build 110) the storey above it as a storey: the same windows in it, higher where the east wing held, gone at the west
	var ups: Array = win.call(6, w).map(func(o): return [o[0], o[1], 1.0, 2.3])
	for s: float in [-1.0, 1.0]:
		var hs: Array = []
		for i in int(w / 1.3) + 1:
			var x := -hw + i * 1.3
			var e := smoothstep(-hw * 0.7, hw * 0.45, x)
			hs.append([x + hw, clampf(lerpf(-0.5, 3.3, e) + rng.randf_range(-0.9, 0.9), 0.0, 3.4)])
		_broken(kit, "concrete", "concrete_dk", Vector3(-hw, 0, s * hd), Vector3(hw, 0, s * hd), 0.3, h, hs, ups, 1337 + int(s), 3.4)
	_broken(kit, "concrete", "concrete_dk", Vector3(hw, 0, -hd), Vector3(hw, 0, hd), 0.3, h, [[0.0, 3.0], [4.0, 3.4], [8.5, 1.4], [12.0, 3.4], [dd, 2.8]], win.call(3, dd).map(func(o): return [o[0], o[1], 1.0, 2.3]), 1340, 3.4)
	_broken(kit, "concrete", "concrete_dk", Vector3(3.0, 0, -hd + 0.3), Vector3(3.0, 0, 3.0), 0.18, h + 0.3, [[0.0, 2.6], [3.0, 1.7], [5.0, 2.4], [9.0, 0.3], [hd + 2.7, 0.0]], [], 1341)
	for i in 9:
		_lumps(kit, rng, Vector3(rng.randf_range(-hw, hw), 0.0, (hd + rng.randf_range(0.5, 1.5)) * (1.0 if i % 2 else -1.0)), 0.9, 9)
	for i in 5:
		_lumps(kit, rng, Vector3(rng.randf_range(1.0, hw - 1.0), h + 0.3, rng.randf_range(-hd + 1.0, hd - 1.0)), 1.1, 9)
	# rebar, rubble, a red cross still on the wall, and the sign fallen across the steps
	for i in 14:
		kit.pole("metal", Vector3(rng.randf_range(-hw, hw), h + 0.3, rng.randf_range(-hd, hd) * 0.2 + (hd if i % 2 == 0 else -hd)), Vector3(rng.randf_range(-hw, hw), h + rng.randf_range(1.0, 2.4), (hd if i % 2 == 0 else -hd)), 0.02)
	for i in 22:
		var p := Vector3(rng.randf_range(-hw + 1, hw - 1), 0.25, rng.randf_range(-1.0, hd - 1.0) if i % 3 else rng.randf_range(-hd + 1, -2.0))
		kit.box("concrete_dk", p, Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.2, 0.6), rng.randf_range(0.4, 1.4)), 0, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)))
	kit.box("red", Vector3(-hw + 4.5, 3.0, hd + 0.17), Vector3(1.2, 0.35, 0.04), 0)
	kit.box("red", Vector3(-hw + 4.5, 3.0, hd + 0.17), Vector3(0.35, 1.2, 0.04), 0)
	kit.box("paint", Vector3(2.0, 0.5, hd + 2.0), Vector3(6.0, 1.0, 0.12), 0, Basis(Vector3.UP, 0.15) * Basis(Vector3.RIGHT, -1.2))
	for i in 3:
		kit.box("metal", Vector3(6.0 + i * 2.4, 0.35, -hd + 1.6), Vector3(0.85, 0.06, 1.9), 0, Basis(Vector3.UP, sin(i) * 0.3) * Basis(Vector3.FORWARD, 0.2 if i == 1 else 0.0))

# (build 110) what's left standing of a wall. It was a row of square posts of different heights, the battlements of a toy
# castle; masonry comes down in slopes and bites, along its joints. From a to b, its foot at y0; hs: [how far along, how
# high] left at places along it, 0 where it's gone; holes: windows, [middle, width, sill, head], along from the middle.
static func _broken(kit: Kit, m: String, core: String, a: Vector3, b: Vector3, t: float, y0: float, hs: Array, holes: Array, sd: int, top := 99.0) -> void:
	if kit.solids_only:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7919 + 110
	var L := a.distance_to(b)
	var u := (b - a) / L
	var n := Vector3(u.z, 0, -u.x)
	var at := func(x: float) -> float:
		var i := 0
		while i < hs.size() - 1 and float(hs[i + 1][0]) < x:
			i += 1
		var p: Array = hs[i]
		var q: Array = hs[mini(i + 1, hs.size() - 1)]
		return lerpf(float(p[1]), float(q[1]), smoothstep(0.15, 0.85, clampf((x - float(p[0])) / maxf(0.01, float(q[0]) - float(p[0])), 0.0, 1.0)))
	var xs: Array = [0.0]
	var x := 0.0
	while x < L - 0.3:
		x += rng.randf_range(0.14, 0.42)
		xs.append(minf(x, L - 0.02))
	xs.append(L)
	for o in holes:
		for e: float in [-0.5, 0.5]:
			var hx := clampf(L * 0.5 + float(o[0]) + float(o[1]) * e, 0.0, L)
			xs.append(hx - 0.001)
			xs.append(hx + 0.001)
	xs.sort()
	var hh: Array = []
	var step := 0.0
	for i in xs.size():
		var h: float = at.call(xs[i])
		if rng.randf() < 0.45:
			step = rng.randf_range(-0.26, 0.2)
		h += step + rng.randf_range(-0.07, 0.07)
		if h >= top - 0.12:
			h = top
		# (now and then a course has dropped out of it)
		hh.append(maxf(0.0, snappedf(h, 0.2) if i % 5 < 2 and h < top else h))
	var fs = kit._s(m)
	var cs = kit._s(core)
	var w := Color.WHITE
	var up := Vector3(0, y0, 0)
	var face := func(x0: float, x1: float, lo0: float, lo1: float, h0: float, h1: float) -> void:
		if h0 - lo0 < 0.02 and h1 - lo1 < 0.02:
			return
		for sg: float in [-1.0, 1.0]:
			var o := n * sg * t * 0.5 + a + up
			var p0: Vector3 = o + u * x0 + Vector3(0, lo0, 0)
			var p1: Vector3 = o + u * x1 + Vector3(0, lo1, 0)
			var q0: Vector3 = o + u * x0 + Vector3(0, maxf(h0, lo0), 0)
			var q1: Vector3 = o + u * x1 + Vector3(0, maxf(h1, lo1), 0)
			kit._t(fs, p0, p1, q1, n * sg, n * sg, n * sg, w, w, w)
			kit._t(fs, p0, q1, q0, n * sg, n * sg, n * sg, w, w, w)
	var cap := func(x0: float, x1: float, y00: float, y11: float, sgn: float) -> void:
		var e := (u * (x1 - x0) + Vector3(0, y11 - y00, 0))
		if e.length() < 0.0005:
			return
		var nn := e.cross(n).normalized()
		if nn.y * sgn < 0.0 or (absf(nn.y) < 0.02 and nn.dot(u) * sgn < 0.0):
			nn = -nn
		var o := a + up
		var p0: Vector3 = o + u * x0 + Vector3(0, y00, 0)
		var p1: Vector3 = o + u * x1 + Vector3(0, y11, 0)
		var z := n * t * 0.5
		kit._t(cs, p0 - z, p1 - z, p1 + z, nn, nn, nn, w, w, w)
		kit._t(cs, p0 - z, p1 + z, p0 + z, nn, nn, nn, w, w, w)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var h0: float = hh[i]
		var h1: float = hh[i + 1]
		var mid := (x0 + x1) * 0.5 - L * 0.5
		var hole: Array = []
		for o in holes:
			if absf(mid - float(o[0])) < float(o[1]) * 0.5 - 0.0005:
				hole = o
		if hole.is_empty():
			face.call(x0, x1, 0.0, 0.0, h0, h1)
			if maxf(h0, h1) > 0.02:
				cap.call(x0, x1, h0, h1, 1.0)
		else:
			var sill := float(hole[2])
			var head := float(hole[3])
			if sill > 0.02:
				face.call(x0, x1, 0.0, 0.0, minf(h0, sill), minf(h1, sill))
				cap.call(x0, x1, minf(h0, sill), minf(h1, sill), 1.0)
			if h0 > head + 0.12 and h1 > head + 0.12:
				face.call(x0, x1, head, head, h0, h1)
				cap.call(x0, x1, h0, h1, 1.0)
				cap.call(x0, x1, head, head, -1.0)
	# the ends of it, and the jambs of the windows
	for e in [[0.0, hh[0], -1.0], [L, hh[-1], 1.0]]:
		if float(e[1]) > 0.02:
			_face_x(kit, cs, a + up + u * float(e[0]), n * t * 0.5, u * float(e[2]), 0.0, float(e[1]))
	for o in holes:
		for e: float in [-0.5, 0.5]:
			var hx := clampf(L * 0.5 + float(o[0]) + float(o[1]) * e, 0.0, L)
			var hy: float = minf(at.call(hx) + 0.05, float(o[3]))
			if hy > float(o[2]) + 0.05:
				_face_x(kit, cs, a + up + u * hx, n * t * 0.5, u * (-signf(e)), float(o[2]), hy)
	# bent bars out of the top of it, and what fell, heaped under where it's lowest
	for i in range(2, xs.size() - 2):
		var h: float = hh[i]
		if h > 0.5 and h < top - 0.05 and rng.randf() < 0.17:
			var p := a + up + u * float(xs[i]) + Vector3(0, h - 0.05, 0) + n * rng.randf_range(-0.08, 0.08)
			var q := p + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.18, 0.5), rng.randf_range(-0.12, 0.12))
			kit.pole("rust", p, q, 0.011)
			kit.pole("rust", q, q + Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(-0.05, 0.16), rng.randf_range(-0.22, 0.22)), 0.009)

static func _face_x(kit: Kit, s, p: Vector3, z: Vector3, n: Vector3, y0: float, y1: float) -> void:
	var w := Color.WHITE
	var a := p + Vector3(0, y0, 0)
	var b := p + Vector3(0, y1, 0)
	kit._t(s, a - z, a + z, b + z, n, n, n, w, w, w)
	kit._t(s, a - z, b + z, b - z, n, n, n, w, w, w)

# broken masonry lying at the foot of a wall: lumps, none of them square to anything
static func _lumps(kit: Kit, rng: RandomNumberGenerator, p: Vector3, r: float, cnt: int, m := "concrete_dk") -> void:
	if kit.solids_only:
		return
	for i in cnt:
		var a := rng.randf() * TAU
		var k := sqrt(rng.randf()) * r
		var s := rng.randf_range(0.07, 0.3) * (1.15 - k / r * 0.6)
		var at := p + Vector3(cos(a) * k, s * 0.22, sin(a) * k)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		kit.lathe(at - b * Vector3(0, s * 0.45, 0), b * Basis.from_scale(Vector3(rng.randf_range(0.8, 1.5), 1, rng.randf_range(0.7, 1.1))), [[0.0, 0.0, m], [s * 0.6, s * 0.08, m], [s * 0.72, s * 0.5, m], [s * 0.45, s * 0.92, m], [0.0, s * 0.95, m]], 4 + i % 2)

static func _ruin(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 8))
	var dd := float(d.get("d", 6))
	var hw := w * 0.5
	var hd := dd * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 0)) * 7 + 3
	kit.box("concrete", Vector3(0, 0.05, 0), Vector3(w, 0.12, dd), 1)
	# walls broken into ragged columns
	var sides := [[Vector3(-hw, 0, -hd), Vector3(1, 0, 0), w], [Vector3(-hw, 0, hd), Vector3(1, 0, 0), w], [Vector3(-hw, 0, -hd), Vector3(0, 0, 1), dd], [Vector3(hw, 0, -hd), Vector3(0, 0, 1), dd]]
	for si in sides.size():
		var sd: Array = sides[si]
		var len: float = sd[2]
		var n := int(len / 0.9)
		var hs: Array = []
		var lev := rng.randf_range(1.9, 3.0)
		for i in n:
			var along := (i + 0.5) * len / n
			# (tallest where two walls hold each other up, falling away between, and never far from what's next to it)
			var c := absf(along / len - 0.5) * 2.0
			lev = clampf(lerpf(lev, lerpf(0.7, 2.7, c * c), 0.45) + rng.randf_range(-0.36, 0.36), 0.15, 3.0)
			var hh := lev * (0.7 if si == 1 else 1.0)
			if si == 1 and absf(along - len * 0.5) < 0.8:
				hs.append([along, 0.0])
				continue
			if hh < 0.35:
				hs.append([along, 0.1])
				continue
			hs.append([along, hh])
			var u: Vector3 = sd[1]
			var p: Vector3 = sd[0] + u * along
			var sz := Vector3(len / n if u.x > 0 else 0.25, hh, len / n if u.z > 0 else 0.25)
			kit.solid_box(AABB(p - Vector3(sz.x * 0.5, 0, sz.z * 0.5), sz))
		var wn: Array = []
		if si != 1 and len > 5.0:
			wn = [[-len * 0.22, 0.95, 0.95, 2.05], [len * 0.24, 0.95, 0.95, 2.05]]
		_broken(kit, "concrete", "concrete_dk", sd[0], (sd[0] as Vector3) + (sd[1] as Vector3) * len, 0.25, 0.05, hs, wn, int(d.get("seed", 0)) * 5 + si)
		var lr := RandomNumberGenerator.new()
		lr.seed = int(d.get("seed", 0)) * 31 + si
		for e in hs:
			if float(e[1]) < 1.1 and not (si == 1 and absf(float(e[0]) - len * 0.5) < 1.6):
				var fp: Vector3 = (sd[0] as Vector3) + (sd[1] as Vector3) * float(e[0])
				_lumps(kit, lr, fp + Vector3(0, 0.08, 0), 0.75, 7)
	for i in 8:
		var p := Vector3(rng.randf_range(-hw + 0.6, hw - 0.6), 0.2, rng.randf_range(-hd + 0.6, hd - 0.6))
		kit.box("concrete_dk", p, Vector3(rng.randf_range(0.3, 1.2), rng.randf_range(0.15, 0.5), rng.randf_range(0.3, 1.0)), 0, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)))
	for i in 3:
		kit.box("burnt", Vector3(rng.randf_range(-hw + 1, hw - 1), 0.3, rng.randf_range(-hd + 1, hd - 1)), Vector3(2.4, 0.12, 0.2), 0, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, 0.25))

static func _screen(kit: Kit) -> void:
	for x in [-9.0, -3.0, 3.0, 9.0]:
		kit.box("metal", Vector3(x, 6.5, -0.6), Vector3(0.35, 13.0, 0.35), 1)
	for y in [4.0, 8.0, 12.0]:
		kit.box("metal", Vector3(0, y, -0.6), Vector3(18.5, 0.15, 0.15), 0)
	kit.box("paint", Vector3(0, 8.2, 0), Vector3(20.0, 9.5, 0.2), 2)
	# a bite out of the top corner where the storm took it
	kit.box("metal", Vector3(7.5, 12.8, 0.05), Vector3(4.0, 0.15, 0.24), 0, Basis(Vector3.FORWARD, 0.25))
	kit.box("concrete_dk", Vector3(0, 0.8, -0.6), Vector3(20.0, 1.6, 1.0), 1)

# ---------------------------------------------------------------- build 16's shapes
static func _pier(kit: Kit, d: Dictionary) -> void:
	# a board walk out over the water along local -x from the shore, on posts down into the lake bed
	var l := float(d.get("len", 20.0))
	kit.box("plank_dk", Vector3(l * 0.5 - l + 6.0, 0, 0), Vector3(l, 0.12, 2.2), 2)
	var n := int(l / 2.5)
	for i in n + 1:
		var x := 6.0 - i * l / n
		for zs in [-1.0, 1.0]:
			kit.box("log", Vector3(x, -1.6, zs), Vector3(0.18, 3.2, 0.18), 0)
	kit.box("log", Vector3(6.0 - l + 0.1, 0.45, -1.0), Vector3(0.12, 0.8, 0.12), 0)
	kit.box("log", Vector3(6.0 - l + 0.1, 0.45, 1.0), Vector3(0.12, 0.8, 0.12), 0)

static func _boat(kit: Kit, d: Dictionary, at := Vector3.ZERO) -> void:
	# a flat-bottomed skiff: bottom, two flared sides, a transom and a pointed bow
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	kit.box("plank_dk", at + b * Vector3(0, -0.05, 0), Vector3(3.2, 0.06, 1.0), 0, b)
	for sd in [-1.0, 1.0]:
		var sb := b * Basis(Vector3.RIGHT, sd * 0.35)
		kit.box("plank", at + b * Vector3(-0.2, 0.18, sd * 0.58), Vector3(2.8, 0.42, 0.05), 0, sb)
		kit.box("plank", at + b * Vector3(1.45, 0.18, sd * 0.32), Vector3(0.75, 0.42, 0.05), 0, b * Basis(Vector3.UP, -sd * 0.55) * Basis(Vector3.RIGHT, sd * 0.35))
	kit.box("plank", at + b * Vector3(-1.6, 0.18, 0), Vector3(0.05, 0.42, 1.25), 0, b)
	kit.box("plank_dk", at + b * Vector3(0.1, 0.25, 0), Vector3(0.3, 0.05, 1.15), 0, b)
	kit.box("log", at + b * Vector3(-0.3, 0.33, 0.3), Vector3(2.2, 0.05, 0.05), 0, b * Basis(Vector3.UP, 0.25))

static func _windmill(kit: Kit) -> void:
	for p in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4), Vector2(1.4, 1.4)]:
		kit.pole("metal", Vector3(p.x, 0, p.y), Vector3(p.x * 0.18, 10.5, p.y * 0.18), 0.07)
		kit.box("metal", Vector3(p.x, 0.15, p.y), Vector3(0.3, 0.3, 0.3), 1)
	for y in [3.0, 6.0, 8.5]:
		var k: float = 1.0 - y / 12.0
		kit.box("metal", Vector3(0, y, -1.4 * k), Vector3(2.8 * k, 0.05, 0.05), 0)
		kit.box("metal", Vector3(0, y, 1.4 * k), Vector3(2.8 * k, 0.05, 0.05), 0)
	kit.box("tin_red", Vector3(0, 10.7, 0.2), Vector3(0.5, 0.5, 1.2), 0)
	kit.box("tin", Vector3(0, 10.9, -1.2), Vector3(0.05, 1.0, 1.6), 0)
	# the wheel: eighteen blades round a hub, standing still in the windless noon
	for i in 18:
		var a := i * TAU / 18.0
		var bb := Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.35)
		kit.box("tin", Vector3(0, 10.7, 0.9) + Basis(Vector3.BACK, a) * Vector3(0, 1.3, 0), Vector3(0.32, 1.9, 0.03), 0, bb)
	kit.cyl("metal", Vector3(0, 10.7, 0.75), 0.2, 0.2, 0.3, 8, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("tin", Vector3(2.4, 0, 0.0), 1.3, 1.3, 1.6, 12, 1)

static func _highrise(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 20))
	var dd := float(d.get("d", 16))
	var H := float(d.get("h", 20))
	var hw := w * 0.5
	var hd := dd * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 1))
	var lobby := bool(d.get("lobby", false))
	var g := 4.0
	var ft := 1.0 + float(d.get("_sink", 0.0))
	kit.box("concrete_dk", Vector3(0, -ft * 0.5, 0), Vector3(w + 0.4, ft, dd + 0.4), 1)
	kit.box("concrete", Vector3(0, 0.06, 0), Vector3(w - 0.3, 0.12, dd - 0.3), 1)
	# the ground floor: real walls with a doorway and shopfront holes, so the lobby can be walked into
	var front := [[0.0, 3.0, 0.0, 2.9]]
	for i in int(hw / 4.0):
		front.append([-hw + 2.5 + i * 4.0, 2.2, 0.9, 2.9])
	_wall(kit, "concrete", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), g, front, 0.35)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), g, [] if lobby else [[hw * 0.4, 1.6, 0.0, 2.4]], 0.35)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd + 0.17), Vector3(-hw, 0, hd - 0.17), g, [[0.0, 2.4, 0.9, 2.9]], 0.35)
	_wall(kit, "concrete", Vector3(hw, 0, -hd + 0.17), Vector3(hw, 0, hd - 0.17), g, [] if lobby else [[1.0, 2.4, 0.9, 2.9]], 0.35)
	ValleyDress.tower_foot(kit, w, dd, g, front, lobby, int(d.get("seed", 1)), d)
	# the storeys above: one shell painted with windows, broken back at the top
	var top := H
	if bool(d.get("broken", false)):
		top = H * rng.randf_range(0.55, 0.8)
	# (build 38: "allow access to other floors") a tower can have a run of its storeys gutted and open, walled with
	# window holes, floored and ceilinged: the shell is in two parts round it
	var openy: Array = d.get("open", [])
	if openy.size() >= 2:
		# (build 39) more than one run of storeys can be open: the solid shell between and above them
		var cuts: Array = [g]
		for v in openy:
			cuts.append(float(v))
		cuts.append(top)
		for ci in range(0, cuts.size(), 2):
			var ya: float = cuts[ci]
			var yb: float = cuts[ci + 1]
			if yb - ya > 0.05:
				kit.box("facade", Vector3(0, ya + (yb - ya) * 0.5, 0), Vector3(w, yb - ya, dd), 2)
	for oi in range(0, openy.size(), 2):
		var y0: float = openy[oi]
		var y1: float = openy[oi + 1]
		kit.box("concrete", Vector3(0, y0 + 0.08, 0), Vector3(w - 0.4, 0.16, dd - 0.4), 2)
		kit.box("concrete_dk", Vector3(0, y1 - 0.1, 0), Vector3(w - 0.4, 0.2, dd - 0.4), 0)
		# (one opening per column, both storeys' windows in it, and the band of wall between the storeys put back)
		# (build 50) a run one storey tall has one row of windows, sill to lintel, and no band
		# (build 74: "make the spire floor look way better") the walls inside were the tower's outside paint, its
		# painted-on black windows a metre and more across all round the room; and a one-storey run's windows were a
		# slit half a metre tall. Now: plaster inside (`inner`), the painted shell a skin on the outside only, and
		# windows sill to lintel, each in a steel frame with a mullion and a transom, some boarded up, some with a
		# sheet of tarp, some open to the wind.
		var inner := String(d.get("inner", "facade"))
		var two := y1 - y0 > 5.0
		var wh := 6.0 if two else minf(2.55, y1 - y0 - 0.55)
		var wsill := 1.0 if two else 0.95
		var wins := []
		for i in int(w / 3.0):
			wins.append([-hw + 1.6 + i * 3.0, 1.6, wsill, wh])
			if two:
				for zs in [-1.0, 1.0]:
					_skin_box(kit, "facade", inner, Vector3(-hw + 1.6 + i * 3.0, y0 + 3.5, zs * hd), Vector3(1.6, 1.8, 0.35), Vector3(0, 0, zs))
		var swins := []
		for i in int(dd / 3.0):
			swins.append([-hd + 1.6 + i * 3.0, 1.6, wsill, wh])
			if two:
				for xs in [-1.0, 1.0]:
					_skin_box(kit, "facade", inner, Vector3(xs * hw, y0 + 3.5, -hd + 1.6 + i * 3.0), Vector3(0.35, 1.8, 1.6), Vector3(xs, 0, 0))
		# (build 40) a door out to the fire escape on the +x side
		var ewins: Array = swins
		if bool(d.get("fire_escape", false)):
			ewins = []
			for wn in swins:
				ewins.append([FIRE_DOOR_Z, 1.4, 0.0, 2.6] if absf(float(wn[0]) - FIRE_DOOR_Z) < 0.5 else wn)
		var sides := [[Vector3(-hw, 0, hd), Vector3(hw, 0, hd), wins, Vector3(0, 0, 1)], [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), wins, Vector3(0, 0, -1)],
			[Vector3(-hw, 0, -hd + 0.17), Vector3(-hw, 0, hd - 0.17), swins, Vector3(-1, 0, 0)], [Vector3(hw, 0, -hd + 0.17), Vector3(hw, 0, hd - 0.17), ewins, Vector3(1, 0, 0)]]
		for sd in sides:
			var on: Vector3 = sd[3]
			if inner == "facade":
				_wall(kit, "facade", sd[0], sd[1], y1 - y0, sd[2], 0.35, y0)
			else:
				# the painted skin, 5 cm, on the outside; the plaster, 30 cm, inside it
				_wall(kit, "facade", sd[0] + on * 0.15, sd[1] + on * 0.15, y1 - y0, sd[2], 0.05, y0)
				_wall(kit, inner, sd[0] - on * 0.025, sd[1] - on * 0.025, y1 - y0, sd[2], 0.3, y0)
				_window_frames(kit, sd[0], sd[1], on, sd[2], y0, rng)
		# the hall lit: bare bulbs on cords from the ceiling, warm (a floor that's been shut up dark has no bulbs: its
		# own lights are its own business)
		for lx in ([] if y0 in (d.get("dark", []) as Array) else [-hw * 0.5, hw * 0.5]):
			for lz in [-hd * 0.45, hd * 0.45]:
				var lp := Vector3(lx, y1 - 1.4, lz)
				kit.lamps.append([lp, Color(1.0, 0.78, 0.5), 9.0])
				kit.pole("metal", lp + Vector3(0, 1.3, 0), lp + Vector3(0, 0.1, 0), 0.008)
				kit.box("warm", lp, Vector3(0.12, 0.12, 0.12), 0)
		# (build 44) the stair flights that went up through the ceilings are gone: the elevator does the climbing
		if bool(d.get("lift", false)):
			_lift_door(kit, hw, hd, y0, y1 - y0)
			if y1 - y0 > 5.0:
				# (build 104) the two tall halls: the same plaster and beams overhead as the other floors
				_hall_ceiling(kit, y1 - 0.2)
			if not SpireFloors.bottoms().has(y0):
				SpireFloors._crown(kit, "maroon", Vector3(hw - 2.71, y0 + 0.16 + 2.55, hd - 2.38), 0.6, -PI * 0.5)
	if openy.size() >= 2:
		top = H
	else:
		kit.box("facade", Vector3(0, g + (top - g) * 0.5, 0), Vector3(w, top - g, dd), 2)
	# (build 38) a roof that's lived on: a garden of planters, water tanks, an antenna mast, a chair at the parapet
	if bool(d.get("roof_garden", false)):
		for i in 6:
			var px := -hw * 0.6 + (i % 3) * hw * 0.6
			var pz := -hd * 0.4 + (i / 3) * hd * 0.8
			kit.box("plank_dk", Vector3(px, top + 0.55, pz), Vector3(3.0, 0.5, 1.2), 0)
			kit.box("dark", Vector3(px, top + 0.82, pz), Vector3(2.8, 0.06, 1.0), 0)
			for k in 6:
				kit.plant("canvas_green", Vector3(px - 1.2 + k * 0.48, top + 0.85, pz + sin(k * 1.7) * 0.3), 0.17, 0.24 + fmod(k * 0.37, 0.16), k * 5 + 1)
		_water_tank_on(kit, Vector3(-hw + 2.5, top + 0.3, -hd + 2.5) if bool(d.get("lift", false)) else Vector3(hw - 2.5, top + 0.3, hd - 2.5))
		kit.cyl("metal", Vector3(-hw + 1.5, top + 0.3, hd - 1.5), 0.06, 0.04, 9.0, 6, 0)
		for k in 3:
			kit.box("metal", Vector3(-hw + 1.5, top + 4.0 + k * 1.8, hd - 1.5), Vector3(1.4 - k * 0.3, 0.05, 0.05), 0)
		kit.box("plank", Vector3(0, top + 0.5, -hd + 0.8), Vector3(1.2, 0.08, 0.6), 0)
	kit.box("concrete_dk", Vector3(0, top + 0.15, 0), Vector3(w + 0.3, 0.3, dd + 0.3), 2 if openy.size() >= 2 else 0)
	if bool(d.get("roof_garden", false)):
		# (build 76) a roof that's lived on has a parapet all round, waist high, capped, with a rail: it had the
		# ruined towers' broken stubs of wall, up to 2.8 m of the outside paint and its black windows, on two sides
		var pt := top + 0.3
		for zs in [-1.0, 1.0]:
			kit.box("concrete", Vector3(0, pt + 0.5, zs * (hd - 0.2)), Vector3(w, 1.0, 0.3), 1)
			kit.box("concrete_dk", Vector3(0, pt + 1.04, zs * (hd - 0.2)), Vector3(w + 0.1, 0.08, 0.42), 0)
			kit.pole("metal", Vector3(-hw + 0.2, pt + 1.45, zs * (hd - 0.2)), Vector3(hw - 0.2, pt + 1.45, zs * (hd - 0.2)), 0.025)
		for xs in [-1.0, 1.0]:
			kit.box("concrete", Vector3(xs * (hw - 0.2), pt + 0.5, 0), Vector3(0.3, 1.0, dd - 0.7), 1)
			kit.box("concrete_dk", Vector3(xs * (hw - 0.2), pt + 1.04, 0), Vector3(0.42, 0.08, dd - 0.6), 0)
			kit.pole("metal", Vector3(xs * (hw - 0.2), pt + 1.45, -hd + 0.2), Vector3(xs * (hw - 0.2), pt + 1.45, hd - 0.2), 0.025)
		for i in int(w / 3.0) + 1:
			for zs in [-1.0, 1.0]:
				kit.pole("metal", Vector3(-hw + 0.2 + i * (w - 0.4) / int(w / 3.0), pt + 1.08, zs * (hd - 0.2)), Vector3(-hw + 0.2 + i * (w - 0.4) / int(w / 3.0), pt + 1.45, zs * (hd - 0.2)), 0.02)
	else:
		for i in int(w / 2.0):
			var x := -hw + 1.0 + i * 2.0
			for zs in [-1.0, 1.0]:
				var hh := rng.randf_range(0.0, 2.8) if rng.randf() < 0.7 else 0.0
				if hh > 0.3:
					kit.box("facade", Vector3(x, top + 0.3 + hh * 0.5, zs * (hd - 0.2)), Vector3(2.0, hh, 0.4), 0)
	if bool(d.get("broken", false)):
		# what came down lies at the foot of the tower
		kit.heap.clear()
		for i in 10:
			var p := Vector2(rng.randf_range(-hw - 4, hw + 4), (hd + rng.randf_range(1.5, 5.0)) * (1.0 if i % 2 == 0 else -1.0))
			kit.pile("concrete_dk", p, 0.0, Vector3(rng.randf_range(0.8, 2.6), rng.randf_range(0.3, 1.1), rng.randf_range(0.6, 2.0)), rng.randf() * TAU, rng.randf_range(-0.12, 0.12), 2)
	if bool(d.get("fire_escape", false)):
		_fire_escape(kit, hw, top, openy)
	# (build 44: "an elevator which is a door that just teleports you") the lift: its doors in the lobby, on each
	# open floor, and in a little head-house on the roof
	if bool(d.get("lift", false)):
		_lift_door(kit, hw, hd, 0.12, g - 0.12)
		SpireFloors._crown(kit, "maroon", Vector3(hw - 2.71, 0.12 + 2.55, hd - 2.38), 0.6, -PI * 0.5)
		var rt := top + 0.3
		kit.box("concrete_dk", Vector3(hw - 1.3, rt + 1.5, hd - 1.8), Vector3(2.8, 3.0, 0.2), 1)
		kit.box("concrete_dk", Vector3(hw - 1.3, rt + 1.5, hd - 5.4), Vector3(2.8, 3.0, 0.2), 1)
		kit.box("concrete_dk", Vector3(hw - 0.15, rt + 1.5, hd - 3.6), Vector3(0.2, 3.0, 3.8), 1)
		kit.box("concrete_dk", Vector3(hw - 1.3, rt + 3.05, hd - 3.6), Vector3(3.0, 0.2, 4.0), 0)
		_lift_door(kit, hw, hd, rt, 3.0, true)
		SpireFloors._crown(kit, "maroon", Vector3(hw - 2.71, rt + 2.6, hd - 2.38), 0.45, -PI * 0.5)
	# the lobby inside: a ceiling, a desk, columns
	kit.box("concrete_dk", Vector3(0, g - 0.1, 0), Vector3(w - 0.6, 0.2, dd - 0.6), 0)
	for p in [Vector2(-hw * 0.5, -hd * 0.4), Vector2(hw * 0.5, -hd * 0.4), Vector2(-hw * 0.5, hd * 0.4), Vector2(hw * 0.5, hd * 0.4)]:
		kit.box("concrete", Vector3(p.x, g * 0.5, p.y), Vector3(0.6, g, 0.6), 1)
	if lobby:
		kit.box("plank_dk", Vector3(0, 0.55, -hd + 3.0), Vector3(6.0, 1.1, 0.8), 1)
		kit.box("tin_red", Vector3(-hw + 0.25, 2.2, 0), Vector3(0.05, 2.0, 6.0), 0)
		if bool(d.get("lift", false)):
			SpireFloors.lobby(kit, hw, hd, g)

# the lift's doors on one level: a shaft in the tower's front +x corner, steel doors facing into the room, a call
# panel and a floor dial over the door. The shaft's sides only where it's in a room (on the roof the head-house is
# its own walls)
static func _lift_door(kit: Kit, hw: float, hd: float, y: float, h: float, roof := false) -> void:
	var fx := hw - 2.6           # the front of the shaft
	var z0 := hd - 5.4
	var z1 := hd - 1.8
	var dz := (z0 + z1) * 0.5
	var dh := minf(2.4, h - 0.2)
	if not roof:
		kit.box("concrete_dk", Vector3((fx + hw) * 0.5, y + h * 0.5, z0), Vector3(hw - fx, h, 0.2), 1)
		kit.box("concrete_dk", Vector3((fx + hw) * 0.5, y + h * 0.5, z1), Vector3(hw - fx, h, 0.2), 1)
	# the front wall, the door gap in it
	kit.box("concrete_dk", Vector3(fx, y + h * 0.5, (z0 + dz - 0.65) * 0.5), Vector3(0.2, h, dz - 0.65 - z0), 1)
	kit.box("concrete_dk", Vector3(fx, y + h * 0.5, (z1 + dz + 0.65) * 0.5), Vector3(0.2, h, z1 - dz - 0.65), 1)
	kit.box("concrete_dk", Vector3(fx, y + dh + (h - dh) * 0.5, dz), Vector3(0.2, h - dh, 1.3), 0)
	# the doors, shut, and their frame
	kit.box("metal", Vector3(fx - 0.02, y + dh * 0.5, dz - 0.31), Vector3(0.06, dh, 0.6), 1)
	kit.box("metal", Vector3(fx - 0.02, y + dh * 0.5, dz + 0.31), Vector3(0.06, dh, 0.6), 0)
	kit.box("dark", Vector3(fx - 0.06, y + dh * 0.5, dz), Vector3(0.02, dh, 0.02), 0)
	for s in [-1.0, 1.0]:
		kit.box("metal_dk", Vector3(fx - 0.08, y + dh * 0.5, dz + s * 0.65), Vector3(0.1, dh + 0.1, 0.08), 0)
	kit.box("metal_dk", Vector3(fx - 0.08, y + dh + 0.05, dz), Vector3(0.1, 0.1, 1.38), 0)
	# the floor dial over the door, its needle, and the call button lit beside it
	kit.cyl("metal_dk", Vector3(fx - 0.11, y + dh + 0.42, dz), 0.22, 0.22, 0.04, 12, 0, Basis(Vector3.FORWARD, PI * 0.5))
	kit.box("warm", Vector3(fx - 0.14, y + dh + 0.46, dz + 0.05), Vector3(0.01, 0.16, 0.02), 0, Basis(Vector3.RIGHT, 0.6))
	kit.box("metal_dk", Vector3(fx - 0.1, y + 1.2, dz - 0.95), Vector3(0.06, 0.3, 0.16), 0)
	kit.box("warm", Vector3(fx - 0.14, y + 1.24, dz - 0.95), Vector3(0.02, 0.06, 0.06), 0)
	kit.lamps.append([Vector3(fx - 0.7, y + dh + 0.2, dz), Color(1.0, 0.82, 0.55), 4.0])

# ---------------------------------------------------------------- build 40: two more towns
# ("Even more settlements, houses, communities.") Scrapjaw, the junkers' town between Starfall and the Glass camp,
# walled with the wrecks they haven't stripped yet; and Greenreach, a commune of glasshouses in the eastern flats,
# growing more than anyone else in the valley and nervous about it.
static func _scrapjaw(L: Array) -> void:
	var cx := 710.0
	var cz := -650.0
	# the wall: a ring of wrecks nose to tail, two gates (west and east) with towers and sandbags
	var cars := ["k:q_Vehicle_Pickup", "k:q_Vehicle_Truck", "k:q_Vehicle_Sports"]
	for i in 38:
		var a := i * TAU / 38.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.2 or absf(wrapf(a, -PI, PI)) < 0.2:
			continue
		var p := Vector2(cx + cos(a) * 40.0, cz + sin(a) * 34.0)
		L.append(R("kit", p.x, p.y, 0, {"id": cars[i % 3], "len": 5.0, "yaw": -a + (0.12 if i % 2 == 0 else -0.1), "burnt": i % 3 == 1, "inside": true}))
		if i % 4 == 2:
			L.append(R("scrap", cx + cos(a + 0.12) * 37.5, cz + sin(a + 0.12) * 31.5, 0, {"inside": true}))
	for gx in [cx - 41.0, cx + 41.0]:
		for s in [-1.0, 1.0]:
			L.append(R("tower", gx, cz + s * 7.0, 0))
		L.append(R("sandbags", gx + (5.0 if gx < cx else -5.0), cz - 3.5, 0, {"len": 3.0, "yaw": PI * 0.5}))
	L.append(R("sign", cx - 47.0, cz + 4.0, 3, {"text": "SCRAPJAW\nYOU BREAK IT, WE BUY IT\nYOU STEAL IT, WE BREAK YOU"}))
	# the north side of the street: the Boss's yard, the parts shop, the Oil Can; the south side: the patch-up, the
	# smelter, houses (one for sale); a house at the east end
	L.append(R("hall", cx - 16.0, cz - 12.0, 0, {"w": 12, "d": 9, "role": "office", "m": "tin_red", "roof": "tin", "sign": "THE BOSS'S YARD", "wear": 0.9}))
	L.append(R("shack", cx, cz - 11.0, 0, {"w": 8, "d": 6, "role": "shop", "m": "tin_teal", "roof": "tin", "sign": "TEETH & TAILPIPES", "wear": 0.9}))
	L.append(R("hall", cx + 16.0, cz - 12.0, 0, {"w": 11, "d": 8, "role": "bar", "m": "tin", "roof": "tin_red", "sign": "THE OIL CAN", "wear": 0.9}))
	L.append(R("shack", cx - 18.0, cz + 12.0, 2, {"w": 7, "d": 6, "role": "clinic", "m": "tin", "roof": "tin", "sign": "PATCH-UP", "wear": 0.8}))
	L.append(R("shack", cx - 5.0, cz + 12.0, 2, {"w": 8, "d": 6, "role": "workshop", "m": "tin_red", "roof": "tin", "sign": "SMELTER", "wear": 1.0}))
	L.append(R("shack", cx + 8.0, cz + 12.5, 2, {"w": 8, "d": 7, "role": "player_home", "home": "scrapjaw", "m": "tin_teal", "roof": "tin"}))
	L.append(R("shack", cx + 20.0, cz + 12.0, 2, {"w": 6, "d": 5, "role": "home", "m": "plank", "roof": "tin", "wear": 0.9}))
	L.append(R("shack", cx + 32.0, cz, 3, {"w": 6, "d": 5, "role": "home", "m": "tin", "roof": "tin_red", "wear": 0.9}))
	L.append(R("water_tower", cx - 32.0, cz - 14.0, 0))
	L.append(R("windmill", cx - 31.0, cz + 15.0, 0))
	# the street between: a fire with seats, lights strung over it, the junk of a working town
	L.append(R("campfire", cx, cz, 0, {"s": 0.8, "pit": "drum"}))
	for k in 3:
		L.append(R("log_seat", cx + cos(k * 2.1 + 0.4) * 2.6, cz + sin(k * 2.1 + 0.4) * 2.6, 0, {"yaw": k * 2.1 + 0.4 + PI * 0.5}))
	L.append(R("lights", cx, cz - 3.0, 0, {"len": 44.0}))
	L.append(R("table", cx - 8.0, cz + 3.0, 0, {"yaw": 0.3}))
	L.append(R("bench", cx - 8.0, cz + 4.6, 0, {"yaw": 0.3}))
	L.append(R("crates", cx + 9.0, cz - 4.5, 0))
	L.append(R("kit", cx + 11.0, cz - 4.0, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", cx - 24.0, cz - 3.0, 0, {"id": "k:q_Wheels_Stack", "len": 1.4}))
	L.append(R("kit", cx + 24.0, cz + 4.0, 0, {"id": "k:q_Pipes", "len": 3.0, "yaw": 0.5}))
	L.append(R("generator", cx - 12.0, cz - 5.0, 0))
	L.append(R("washline", cx + 14.0, cz + 6.0, 0, {"len": 6.0}))
	L.append(R("scrap", cx + 27.0, cz - 8.0, 0))
	L.append(R("scrap", cx - 26.0, cz + 7.0, 0))
	L.append(R("board", cx + 4.0, cz - 5.0, 0, {"yaw": PI}))
	L.append(R("chest", cx - 19.0, cz - 13.5, 0, {"id": "sj_boss", "tier": "rare", "owned": true}))
	L.append(R("chest", cx + 2.5, cz - 12.6, 0, {"id": "sj_shop", "tier": "uncommon", "owned": true}))
	L.append(R("chest", cx + 37.0, cz - 16.0, 0, {"id": "sj_heap", "tier": "common"}))
	# the Rust Choir's camp up the wash to the south, where Magda's trouble comes from
	var rc := Vector2(735.0, -738.0)
	for t in [[-6.0, -3.0], [5.0, -5.0], [1.0, 6.0]]:
		L.append(R("tent", rc.x + t[0], rc.y + t[1], 0))
	L.append(R("campfire", rc.x, rc.y, 0, {"s": 0.6}))
	L.append(R("sandbags", rc.x - 9.0, rc.y + 2.0, 0, {"len": 4.0, "yaw": 1.2}))
	L.append(R("kit", rc.x + 9.0, rc.y + 1.0, 0, {"id": "k:q_Vehicle_Truck", "len": 5.0, "yaw": 2.2, "burnt": true}))
	L.append(R("chest", rc.x + 2.0, rc.y - 3.0, 0, {"id": "rc_loot", "tier": "rare"}))
	L.append(R("banner", rc.x - 3.0, rc.y + 3.5, 0))

static func _greenreach(L: Array) -> void:
	var cx := 1240.0
	var cz := -90.0
	# three glasshouses in a row, the heart of the place; the Root Hall (their kitchen and meeting house) facing them
	for i in 3:
		L.append(R("glasshouse", cx - 18.0 + i * 13.0, cz - 12.0, 0, {"w": 9.0, "d": 14.0, "seed": 40 + i}))
	# (build 45: "more lore accurate... continuity") a growers' commune that paints its own signs, keeps no bar and
	# runs no neon: the Root Hall is the kitchen and the meeting house, as Juniper says
	L.append(R("hall", cx - 4.0, cz + 14.0, 2, {"w": 12, "d": 9, "role": "commons", "m": "plank", "roof": "tin", "sign": "THE ROOT HALL", "sign_style": "painted", "wear": 0.5}))
	L.append(R("shack", cx + 12.0, cz + 13.0, 2, {"w": 8, "d": 6, "role": "shop", "m": "plank", "roof": "tin", "sign": "SEED EXCHANGE", "sign_style": "painted", "wear": 0.5}))
	L.append(R("shack", cx - 20.0, cz + 13.0, 2, {"w": 7, "d": 6, "role": "clinic", "m": "plank", "roof": "tin_teal", "sign": "HERBALIST", "sign_style": "painted", "wear": 0.5}))
	L.append(R("cabin", cx + 26.0, cz + 4.0, 3, {"w": 6, "d": 5}))
	L.append(R("cabin", cx + 26.0, cz - 8.0, 3, {"w": 6, "d": 5}))
	L.append(R("shack", cx - 33.0, cz + 2.0, 1, {"w": 8, "d": 7, "role": "player_home", "home": "greenreach", "m": "plank", "roof": "tin_red"}))
	# the cabin Juniper sells is "the Pump House, by the west pump": so there's a west pump, at its door, with its
	# seed trays the last owner left on a bench outside
	L.append(R("handpump", cx - 27.5, cz + 7.5, 0))
	L.append(R("bench", cx - 28.5, cz - 3.5, 0, {"yaw": PI * 0.5}))
	L.append(R("windmill", cx + 22.0, cz - 26.0, 0))
	L.append(R("water_tower", cx - 30.0, cz - 22.0, 0))
	# the yard between: beds and rows outside the glass too, a pump, a fire, tables under strung lights
	for i in 4:
		L.append(R("garden", cx - 14.0 + i * 8.0, cz + 2.0, 0, {"w": 5.0, "d": 2.2}))
	L.append(R("handpump", cx + 18.0, cz - 2.0, 0))
	L.append(R("campfire", cx + 2.0, cz + 6.0, 0, {"s": 0.6}))
	# (build 47: "check workbench clipping in greenreach") the table and its bench stood half on the Root Hall's porch:
	# out in the yard now, clear of it, the bench on the yard side; the lights strung over them, not over the porch
	L.append(R("table", cx - 10.0, cz + 5.4, 0, {"yaw": 0.1}))
	L.append(R("bench", cx - 10.0, cz + 4.1, 0, {"yaw": 0.1 + PI}))
	L.append(R("lights", cx - 2.0, cz + 5.6, 0, {"len": 30.0}))
	L.append(R("washline", cx + 20.0, cz + 8.0, 1, {"len": 5.0}))
	L.append(R("crates", cx + 15.0, cz + 6.0, 0))
	L.append(R("tarp", cx + 15.0, cz + 6.0, 0))
	for i in 5:
		L.append(R("fence", cx - 40.0 + i * 20.0, cz - 34.0, 0, {"len": 18.0}))
	L.append(R("sign", cx - 44.0, cz + 8.0, 3, {"text": "GREENREACH\nTAKE WHAT YOU NEED\nPLANT WHAT YOU TAKE"}))
	L.append(R("chest", cx - 23.0, cz + 14.4, 0, {"id": "gr_herbs", "tier": "uncommon", "owned": true}))
	L.append(R("chest", cx + 9.5, cz + 14.4, 0, {"id": "gr_seeds", "tier": "uncommon", "owned": true, "fixed": [["seeds", 4]]}))

# (build 45) Meridian Core at length: the reactor yard's two auxiliary pump sheds, west and east
static func _meridian_core(L: Array) -> void:
	for e in [[-12.0, -244.6, "AUX PUMP A"], [44.0, -245.6, "AUX PUMP B"]]:
		L.append(R("shack", e[0], e[1], 0, {"w": 4.6, "d": 3.8, "role": "workshop", "m": "tin", "roof": "tin", "sign": e[2], "sign_style": "painted", "wear": 0.9}))
		L.append(R("motorpump", float(e[0]) + 0.6, float(e[1]) + 0.2, 0))

# a slab (w along x, l along its own z, tilted by b) with a square hole of side s at (hx, hz) in the house's plan
static func _holed(kit: Kit, mat: String, c: Vector3, w: float, l: float, t: float, b: Basis, hx: float, hz: float, s: float) -> void:
	var u := b * Vector3(0, 0, 1)
	var sz := hz / maxf(0.2, u.z)
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var ha := hx - s * 0.5
	var hb := hx + s * 0.5
	if ha > x0:
		kit.box(mat, c + b * Vector3((x0 + ha) * 0.5, 0, 0), Vector3(ha - x0, t, l), 0, b)
	if x1 > hb:
		kit.box(mat, c + b * Vector3((hb + x1) * 0.5, 0, 0), Vector3(x1 - hb, t, l), 0, b)
	var za := sz - s * 0.5
	var zb := sz + s * 0.5
	if za > -l * 0.5:
		kit.box(mat, c + b * Vector3(hx, 0, (-l * 0.5 + za) * 0.5), Vector3(s, t, za + l * 0.5), 0, b)
	if l * 0.5 > zb:
		kit.box(mat, c + b * Vector3(hx, 0, (zb + l * 0.5) * 0.5), Vector3(s, t, l * 0.5 - zb), 0, b)
	# (build 53: "instead of it breaking through make it look cut out") a hole sawn square on purpose and framed: a
	# trim board round all four sides of it, and a skirt of tin wrapped up the trunk where it meets the roof
	var tr := "plank_dk"
	kit.box(tr, c + b * Vector3(hx, t * 0.5 + 0.03, za - 0.04), Vector3(s + 0.16, 0.06, 0.08), 0, b)
	kit.box(tr, c + b * Vector3(hx, t * 0.5 + 0.03, zb + 0.04), Vector3(s + 0.16, 0.06, 0.08), 0, b)
	kit.box(tr, c + b * Vector3(ha - 0.04, t * 0.5 + 0.03, sz), Vector3(0.08, 0.06, s), 0, b)
	kit.box(tr, c + b * Vector3(hb + 0.04, t * 0.5 + 0.03, sz), Vector3(0.08, 0.06, s), 0, b)
	kit.box(tr, c + b * Vector3(hx, -t * 0.5 - 0.03, za - 0.04), Vector3(s + 0.16, 0.06, 0.08), 0, b)
	kit.box(tr, c + b * Vector3(hx, -t * 0.5 - 0.03, zb + 0.04), Vector3(s + 0.16, 0.06, 0.08), 0, b)

# a dead tree, its foot in the floor, its trunk up through a roof to height top, bare limbs forking above
static func _tree_through(kit: Kit, at: Vector3, top: float) -> void:
	var lean := Vector3(0.06, 1.0, 0.04).normalized()
	kit.cyl("bark", at + Vector3(0, -0.3, 0), 0.32, 0.16, top + 0.3, 9, 2, Basis(Vector3.RIGHT, 0.04) * Basis(Vector3.BACK, -0.06))
	# roots up through the boards
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		kit.pole("bark", at + Vector3(cos(a) * 0.25, 0.35, sin(a) * 0.25), at + Vector3(cos(a) * 1.0, -0.1, sin(a) * 1.0), 0.09)
		kit.box("plank_dk", at + Vector3(cos(a) * 0.8, 0.05, sin(a) * 0.8), Vector3(0.5, 0.05, 0.14), 0, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25))
	# limbs below the roof (a couple, cut back where people ducked under them) and the crown above it
	for e in [[1.9, 0.4, 1.2], [2.3, 2.6, 1.0]]:
		var base := at + lean * float(e[0])
		var a := float(e[1])
		kit.pole("bark", base, base + Vector3(cos(a), 0.6, sin(a)) * float(e[2]), 0.07)
	for k in 7:
		var y := top - 2.4 + k * 0.38
		var a := k * 2.1
		var base := at + lean * y
		var l := 1.6 + fmod(k * 0.7, 1.2)
		var e := base + Vector3(cos(a) * l, 0.9 + fmod(k * 0.3, 0.6), sin(a) * l)
		kit.pole("bark", base, e, 0.08 - k * 0.006)
		kit.pole("bark", e, e + Vector3(cos(a + 0.6) * 0.7, 0.7, sin(a + 0.6) * 0.7), 0.03)
		kit.pole("bark", e, e + Vector3(cos(a - 0.7) * 0.6, 0.5, sin(a - 0.7) * 0.6), 0.025)

# (build 47: "for quest markers like these, let's have the safe, not just the marker") the things the quests send you
# to, there to be seen: Hale's wall safe behind his family photo, the gate's shift log on its clipboard, Abbott's
# desk and log, the crates of grid spares, the field telephone on the lineman's line
static func _qprops(L: Array) -> void:
	L.append(R("qprop", 110.0, -284.35, 0, {"what": "wallsafe", "yaw": PI}))
	L.append(R("qprop", 76.25, -235.0, 0, {"what": "clipboard", "yaw": -PI * 0.5}))
	L.append(R("qprop", 19.6, -204.5, 0, {"what": "desk", "yaw": PI * 0.5}))
	L.append(R("qprop", 130.7, -5.7, 0, {"what": "spares", "yaw": 0.3}))
	L.append(R("qprop", 289.8, -319.8, 0, {"what": "spares", "yaw": -0.5}))
	L.append(R("qprop", 238.2, -168.6, 0, {"what": "fieldphone", "yaw": 0.4}))
	# and the older quests' spots that were only ever a glint on the ground
	L.append(R("qprop", 1331.5, -335.5, 0, {"what": "dig", "yaw": 0.0}))
	L.append(R("qprop", -215.0, -852.0, 0, {"what": "outfall", "yaw": 0.6}))
	L.append(R("qprop", -10.5, 211.5, 0, {"what": "supplies", "yaw": 0.9}))
	L.append(R("qprop", -209.0, -846.0, 0, {"what": "sluice", "yaw": 0.6}))
	L.append(R("qprop", -93.0, -740.0, 0, {"what": "boards", "yaw": 1.1}))
	L.append(R("qprop", 300.0, -880.0, 0, {"what": "sacks", "yaw": 0.5}))
	L.append(R("qprop", 704.0, -440.0, 0, {"what": "tracks", "yaw": 0.8}))
	L.append(R("qprop", 497.0, -709.0, 0, {"what": "climb", "yaw": -0.4}))

static func _qprop(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var P := func(v: Vector3) -> Vector3: return b * v
	match String(d.get("what", "")):
		"wallsafe":
			# on the wall (+z is out of it): the safe's steel door with its dial and handle, the family photo swung
			# aside on its hinge, a nail and a shelf under it with a candle stub
			kit.box("metal_dk", P.call(Vector3(0, 1.35, 0.06)), Vector3(0.55, 0.5, 0.14), 0, b)
			kit.box("metal", P.call(Vector3(0, 1.35, 0.14)), Vector3(0.46, 0.41, 0.03), 0, b)
			kit.cyl("dark", P.call(Vector3(-0.08, 1.37, 0.165)), 0.07, 0.07, 0.03, 12, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
			kit.box("metal_dk", P.call(Vector3(0.14, 1.32, 0.17)), Vector3(0.12, 0.03, 0.03), 0, b)
			kit.box("plank_dk", P.call(Vector3(0.52, 1.36, 0.22)), Vector3(0.5, 0.42, 0.03), 0, b * Basis(Vector3.UP, -1.1))
			kit.box("paint_white", P.call(Vector3(0.54, 1.36, 0.245)), Vector3(0.4, 0.32, 0.01), 0, b * Basis(Vector3.UP, -1.1))
			kit.box("paint", P.call(Vector3(0.5, 1.31, 0.255)), Vector3(0.12, 0.18, 0.01), 0, b * Basis(Vector3.UP, -1.1))
			kit.box("plank", P.call(Vector3(0, 0.95, 0.12)), Vector3(0.8, 0.04, 0.24), 0, b)
			kit.cyl("paint_white", P.call(Vector3(-0.25, 0.97, 0.12)), 0.03, 0.03, 0.06, 8, 0)
		"clipboard":
			# on the desk top (y 0.78): the clipboard, its carbon sheets, a pen, a rusted mug
			kit.box("plank", P.call(Vector3(0, 0.79, 0)), Vector3(0.24, 0.015, 0.33), 0, b * Basis(Vector3.UP, 0.2))
			kit.box("paint_white", P.call(Vector3(0, 0.8, 0.01)), Vector3(0.21, 0.01, 0.28), 0, b * Basis(Vector3.UP, 0.2))
			kit.box("metal", P.call(Vector3(-0.02, 0.81, -0.13)), Vector3(0.1, 0.02, 0.04), 0, b * Basis(Vector3.UP, 0.2))
			kit.box("dark", P.call(Vector3(0.12, 0.8, 0.05)), Vector3(0.01, 0.01, 0.14), 0, b * Basis(Vector3.UP, 0.6))
			kit.cyl("rust", P.call(Vector3(0.28, 0.78, -0.12)), 0.05, 0.045, 0.1, 10, 0)
		"desk":
			# Abbott's shift desk: a steel desk, the log open on it under a lamp, a chair pushed back, a mug
			kit.box("metal_dk", P.call(Vector3(0, 0.74, 0)), Vector3(1.4, 0.05, 0.7), 0, b)
			for sx in [-0.62, 0.62]:
				kit.box("metal_dk", P.call(Vector3(sx, 0.37, 0)), Vector3(0.06, 0.74, 0.64), 1, b)
			kit.box("metal_dk", P.call(Vector3(0.42, 0.45, 0)), Vector3(0.4, 0.5, 0.6), 0, b)
			kit.box("dark", P.call(Vector3(-0.1, 0.78, 0.05)), Vector3(0.5, 0.03, 0.36), 0, b)
			kit.box("paint_white", P.call(Vector3(-0.22, 0.795, 0.05)), Vector3(0.23, 0.01, 0.33), 0, b * Basis(Vector3.FORWARD, 0.05))
			kit.box("paint_white", P.call(Vector3(0.02, 0.795, 0.05)), Vector3(0.23, 0.01, 0.33), 0, b * Basis(Vector3.FORWARD, -0.05))
			kit.pole("metal_dk", P.call(Vector3(0.5, 0.77, -0.2)), P.call(Vector3(0.45, 1.15, -0.05)), 0.015)
			kit.cyl("ochre", P.call(Vector3(0.4, 1.1, 0.0)), 0.12, 0.05, 0.14, 10, 0)
			kit.lamps.append([P.call(Vector3(0.3, 1.0, 0.1)), Color(1.0, 0.85, 0.6), 3.0])
			kit.cyl("paint_white", P.call(Vector3(-0.55, 0.77, -0.2)), 0.045, 0.045, 0.1, 10, 0)
			kit.box("metal_dk", P.call(Vector3(0.1, 0.45, 0.85)), Vector3(0.45, 0.06, 0.45), 0, b * Basis(Vector3.UP, 0.5))
			kit.box("metal_dk", P.call(Vector3(0.1, 0.75, 1.05)), Vector3(0.45, 0.5, 0.05), 0, b * Basis(Vector3.UP, 0.5))
		"spares":
			# a crate stencilled MERIDIAN GRID · SPARES half out from under a tarp, its lid off, the coil's drum in it
			kit.box("plank_dk", P.call(Vector3(0, 0.45, 0)), Vector3(1.1, 0.9, 1.1), 1, b)
			kit.box("ochre", P.call(Vector3(0, 0.6, 0.555)), Vector3(0.8, 0.14, 0.01), 0, b)
			kit.box("dark", P.call(Vector3(0, 0.42, 0.555)), Vector3(0.6, 0.08, 0.01), 0, b)
			kit.cyl("rust", P.call(Vector3(0, 0.62, 0)), 0.42, 0.42, 0.5, 16, 0)
			kit.cyl("dark", P.call(Vector3(0, 0.9, 0)), 0.2, 0.2, 0.24, 12, 0)
			kit.box("plank", P.call(Vector3(0.8, 0.06, 0.2)), Vector3(1.1, 0.05, 1.1), 0, b * Basis(Vector3.UP, 0.4))
			kit.box("canvas_green", P.call(Vector3(-0.35, 0.95, -0.25)), Vector3(1.4, 0.04, 1.0), 0, b * Basis(Vector3.BACK, 0.35))
		"dig":
			# the burnt pine the hint names: its black stump, snapped at head height; fresh-turned earth at its roots
			kit.cyl("burnt", P.call(Vector3(0, -0.2, 0)), 0.42, 0.3, 2.1, 9, 2)
			kit.pole("burnt", P.call(Vector3(0, 1.8, 0)), P.call(Vector3(0.5, 2.2, 0.3)), 0.12)
			for k in 4:
				var a := k * 1.6 + 0.4
				kit.pole("burnt", P.call(Vector3(cos(a) * 0.3, 0.2, sin(a) * 0.3)), P.call(Vector3(cos(a) * 1.0, -0.05, sin(a) * 1.0)), 0.1)
			kit.box("soil", P.call(Vector3(0.9, 0.06, 0.4)), Vector3(0.9, 0.16, 0.7), 0, b * Basis(Vector3.UP, 0.4) * Basis(Vector3.FORWARD, 0.08))
			kit.box("soil", P.call(Vector3(1.4, 0.1, 0.1)), Vector3(0.5, 0.2, 0.5), 0, b * Basis(Vector3.UP, 1.1))
			kit.pole("plank_dk", P.call(Vector3(1.6, 0.0, 0.6)), P.call(Vector3(1.75, 1.0, 0.75)), 0.025)
			kit.box("metal_dk", P.call(Vector3(1.58, 0.1, 0.58)), Vector3(0.2, 0.25, 0.03), 0, b * Basis(Vector3.UP, 0.6))
		"outfall":
			# a concrete drain mouth coming out of the bank, a rusted grille hanging off it, black sludge spread below
			kit.cyl("concrete", P.call(Vector3(0, 0.45, -0.9)), 0.6, 0.6, 1.4, 14, 2, b * Basis(Vector3.RIGHT, PI * 0.5))
			kit.cyl("dark", P.call(Vector3(0, 0.45, -0.18)), 0.48, 0.48, 0.03, 14, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
			for k in 5:
				kit.pole("rust", P.call(Vector3(-0.4 + k * 0.2, 0.0, 0.05)), P.call(Vector3(-0.4 + k * 0.2, 0.85, -0.12)), 0.015)
			kit.box("dark", P.call(Vector3(0, 0.02, 0.8)), Vector3(1.6, 0.03, 1.5), 0, b * Basis(Vector3.UP, 0.2))
			kit.box("glass_green", P.call(Vector3(0.2, 0.035, 0.9)), Vector3(0.8, 0.01, 0.6), 0, b * Basis(Vector3.UP, 0.6))
			kit.cyl("rust", P.call(Vector3(1.1, 0.0, 0.3)), 0.28, 0.28, 0.85, 12, 1)
		"supplies":
			# behind the supply tent: crates stacked, one prised open, a fold of tent canvas pegged over the back
			kit.box("plank_dk", P.call(Vector3(0, 0.35, 0)), Vector3(0.7, 0.7, 0.7), 1, b)
			kit.box("plank", P.call(Vector3(0.75, 0.3, 0.1)), Vector3(0.6, 0.6, 0.6), 1, b * Basis(Vector3.UP, 0.3))
			kit.box("plank_dk", P.call(Vector3(0.05, 0.95, 0.05)), Vector3(0.55, 0.5, 0.55), 0, b * Basis(Vector3.UP, -0.2))
			kit.box("plank", P.call(Vector3(-0.6, 0.05, 0.6)), Vector3(0.7, 0.04, 0.5), 0, b * Basis(Vector3.UP, 0.8))
			kit.box("canvas", P.call(Vector3(0.3, 0.8, -0.65)), Vector3(2.2, 0.03, 1.2), 0, b * Basis(Vector3.RIGHT, 1.1))
			kit.box("paint_white", P.call(Vector3(-0.5, 0.06, 0.4)), Vector3(0.18, 0.01, 0.24), 0, b * Basis(Vector3.UP, 0.4))
		"sluice":
			# the old sluice: a concrete frame across the channel, its steel gate, the winding wheel on top
			for sx in [-1.1, 1.1]:
				kit.box("concrete", P.call(Vector3(sx, 0.9, 0)), Vector3(0.4, 1.8, 0.6), 2, b)
			kit.box("concrete", P.call(Vector3(0, 1.9, 0)), Vector3(2.6, 0.3, 0.6), 0, b)
			kit.box("rust", P.call(Vector3(0, 0.75, 0)), Vector3(1.8, 1.2, 0.08), 0, b)
			for k in 4:
				kit.box("metal_dk", P.call(Vector3(0, 0.3 + k * 0.32, 0.05)), Vector3(1.8, 0.05, 0.03), 0, b)
			kit.pole("metal", P.call(Vector3(0, 1.4, 0)), P.call(Vector3(0, 2.6, 0)), 0.04)
			kit.cyl("red", P.call(Vector3(0, 2.55, 0)), 0.42, 0.42, 0.05, 16, 0)
			kit.cyl("dark", P.call(Vector3(0, 2.555, 0)), 0.34, 0.34, 0.052, 16, 0)
			for k in 4:
				var a := k * PI * 0.25
				kit.box("red", P.call(Vector3(0, 2.57, 0)), Vector3(0.8, 0.03, 0.04), 0, b * Basis(Vector3.UP, a))
		"boards":
			# floorboards prised up and laid aside, the dark gap under them, a tin box down in it
			kit.box("dark", P.call(Vector3(0, 0.005, 0)), Vector3(0.9, 0.01, 0.55), 0, b)
			for k in 3:
				kit.box("plank_dk", P.call(Vector3(0.75 + k * 0.05, 0.03 + k * 0.03, -0.1 + k * 0.17)), Vector3(1.0, 0.03, 0.16), 0, b * Basis(Vector3.UP, 0.15 * k))
			kit.box("metal_dk", P.call(Vector3(-0.1, 0.06, 0.02)), Vector3(0.32, 0.12, 0.22), 0, b)
			kit.pole("rust", P.call(Vector3(-0.5, 0.02, 0.4)), P.call(Vector3(-0.1, 0.06, 0.6)), 0.02)
		"sacks":
			# the chapel's flour: sacks stacked on a pallet, one split and spilling white
			kit.box("plank_dk", P.call(Vector3(0, 0.06, 0)), Vector3(1.2, 0.12, 1.0), 1, b)
			for k in 5:
				var sp := Vector3(-0.3 + (k % 2) * 0.6, 0.27 + (k / 2) * 0.28, -0.2 + (k % 3) * 0.12) if k < 4 else Vector3(0, 0.82, 0)
				kit.box("cloth_white", P.call(sp), Vector3(0.55, 0.26, 0.8), 0, b * Basis(Vector3.UP, (k - 2) * 0.12))
			kit.box("cloth_white", P.call(Vector3(0.8, 0.1, 0.4)), Vector3(0.5, 0.18, 0.7), 0, b * Basis(Vector3.UP, 0.9) * Basis(Vector3.FORWARD, 0.2))
			kit.box("paint_white", P.call(Vector3(0.95, 0.01, 0.8)), Vector3(0.7, 0.02, 0.5), 0, b * Basis(Vector3.UP, 0.4))
		"tracks":
			# what came out of the pod and walked: a line of long three-toed prints burnt into the crust, the ground
			# glassed green where it stood
			for k in 8:
				var fp := Vector3((k % 2) * 0.35 - 0.17, 0.012, -2.4 + k * 0.7)
				kit.box("burnt", P.call(fp), Vector3(0.22, 0.01, 0.42), 0, b * Basis(Vector3.UP, 0.12 * ((k % 2) * 2 - 1)))
				kit.box("glass_green", P.call(fp + Vector3(0, 0.004, 0.18)), Vector3(0.08, 0.01, 0.08), 0, b)
			kit.box("glass_green", P.call(Vector3(0, 0.01, -3.2)), Vector3(0.9, 0.01, 0.7), 0, b * Basis(Vector3.UP, 0.5))
		"climb":
			# at the foot of the tower: a coil of rope come down with her, a dropped helmet, a piton bar and the scuffed
			# ground where she dragged herself to the wall
			for k in 6:
				kit.cyl("ochre", P.call(Vector3(0, 0.02 + k * 0.035, 0)), 0.3 - k * 0.012, 0.3 - k * 0.012, 0.03, 14, 0)
			kit.pole("ochre", P.call(Vector3(0.25, 0.1, 0)), P.call(Vector3(0.4, 6.0, -0.8)), 0.015)
			kit.cyl("red", P.call(Vector3(0.7, 0.0, 0.4)), 0.13, 0.15, 0.14, 12, 0, b * Basis(Vector3.FORWARD, 1.3))
			kit.pole("metal", P.call(Vector3(-0.6, 0.03, 0.3)), P.call(Vector3(-0.1, 0.03, 0.8)), 0.02)
			kit.box("soil", P.call(Vector3(-0.2, 0.006, -0.8)), Vector3(0.5, 0.01, 1.6), 0, b * Basis(Vector3.UP, 0.3))
		"fieldphone":
			# an ammunition box for a table, the field telephone on it in its canvas case, its crank, the line clipped
			# in and running off up the wall
			kit.box("canvas_green", P.call(Vector3(0, 0.22, 0)), Vector3(0.6, 0.44, 0.35), 1, b)
			kit.box("canvas_green", P.call(Vector3(0, 0.55, 0)), Vector3(0.3, 0.2, 0.22), 0, b)
			kit.box("dark", P.call(Vector3(0, 0.66, 0)), Vector3(0.22, 0.04, 0.08), 0, b)
			kit.pole("metal", P.call(Vector3(0.16, 0.55, 0)), P.call(Vector3(0.24, 0.52, 0.05)), 0.01)
			kit.pole("dark", P.call(Vector3(-0.14, 0.5, 0)), P.call(Vector3(-0.4, 2.2, 0.5)), 0.008)

# (build 46) after the core, the light has to get somewhere: Meridian Substation 4, between the reactor and Dustwell,
# its transformers burnt out, and its line of poles on to the town
static func _grid(L: Array) -> void:
	L.append(R("substation", -60.0, -30.0, 0, {"w": 16.0, "d": 12.0}))
	L.append(R("sign", -60.0, -37.6, 0, {"text": "MERIDIAN SUBSTATION 4\nDANGER · HIGH VOLTAGE"}))
	L.append(R("poleline", -63.0, -24.0, 0, {"to": [-79.0, 53.0]}))

# a fenced gravel yard: three transformers (the middle one burnt open, its coil gone), an H-frame gantry with its
# insulator strings, a control hut, the fence with its gate on the north side
static func _substation(kit: Kit, d: Dictionary) -> void:
	var hw := 8.0
	var hd := 6.0
	kit.box("gravel", Vector3(0, 0.03, 0), Vector3(hw * 2.0, 0.06, hd * 2.0), 0)
	# the fence: posts every 2 m, rails, the gate gap at the front (-z) middle
	for side in [[Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd)], [Vector3(-hw, 0, hd), Vector3(hw, 0, hd)], [Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd)], [Vector3(hw, 0, -hd), Vector3(hw, 0, hd)]]:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var n := int(a.distance_to(b) / 2.0)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			if absf(p.x) < 1.6 and p.z < 0.0:
				continue
			kit.pole("metal_dk", p + Vector3(0, -0.2, 0), p + Vector3(0, 2.2, 0), 0.04)
		for y in [0.3, 1.2, 2.1]:
			if a.z == b.z and a.z < 0.0:
				kit.pole("metal_dk", a + Vector3(0, y, 0), Vector3(-1.6, y, a.z), 0.02)
				kit.pole("metal_dk", Vector3(1.6, y, a.z), b + Vector3(0, y, 0), 0.02)
			else:
				kit.pole("metal_dk", a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.02)
		kit.shape((a + b) * 0.5 + Vector3(0, 1.1, 0), Vector3(maxf(0.1, absf(b.x - a.x)), 2.2, maxf(0.1, absf(b.z - a.z))) if not (a.z == b.z and a.z < 0.0) else Vector3(0.01, 0.01, 0.01))
	for sx in [-1.0, 1.0]:
		kit.shape(Vector3(sx * (hw + 1.6) * 0.5, 1.1, -hd), Vector3(hw - 1.6, 2.2, 0.1))
	# the transformers
	for i in 3:
		var tx := -4.5 + i * 4.5
		var burnt := i == 1
		kit.box("concrete", Vector3(tx, 0.15, 1.0), Vector3(2.6, 0.3, 2.0), 1)
		kit.box("burnt" if burnt else "steel_blue", Vector3(tx, 1.4, 1.0), Vector3(1.8, 2.2, 1.3), 2)
		for f in 7:
			kit.box("metal_dk" if burnt else "steel_blue", Vector3(tx - 0.9 + f * 0.3, 1.3, 1.72), Vector3(0.04, 1.8, 0.16), 0)
		for b in 3:
			var bx := tx - 0.55 + b * 0.55
			for k in 4:
				kit.cyl("plastic" if not burnt or b != 1 else "burnt", Vector3(bx, 2.5 + k * 0.16, 1.0), 0.12 - k * 0.01, 0.12 - k * 0.01, 0.12, 8, 0)
			kit.pole("metal", Vector3(bx, 3.1, 1.0), Vector3(bx, 4.6, 3.2), 0.015)
		if burnt:
			# its side panel blown off and lying in the gravel, the soot up the case, the empty coil cradle inside
			kit.box("burnt", Vector3(tx + 1.4, 0.12, -0.6), Vector3(1.3, 0.05, 1.9), 0, Basis(Vector3.UP, 0.4))
			kit.box("dark", Vector3(tx, 1.4, 0.34), Vector3(1.4, 1.6, 0.02), 0)
			kit.box("rust", Vector3(tx, 1.0, 0.33), Vector3(0.9, 0.12, 0.02), 0)
	# the H-frame gantry the lines leave from
	for sx in [-5.5, 5.5]:
		kit.pole("metal_dk", Vector3(sx, 0, 3.2), Vector3(sx, 7.0, 3.2), 0.12)
		for k in 6:
			kit.pole("metal_dk", Vector3(sx - 0.0, k * 1.1, 3.2), Vector3(sx, k * 1.1 + 1.1, 3.2), 0.03)
		kit.shape(Vector3(sx, 3.5, 3.2), Vector3(0.3, 7.0, 0.3))
	kit.box("metal_dk", Vector3(0, 6.8, 3.2), Vector3(11.6, 0.3, 0.3), 0)
	for k in 3:
		var ix := -3.5 + k * 3.5
		for s in 5:
			kit.cyl("plastic", Vector3(ix, 6.5 - s * 0.14, 3.2), 0.1, 0.1, 0.1, 8, 0)
	# the control hut in the back corner
	kit.box("concrete", Vector3(-5.8, 1.3, -3.6), Vector3(3.0, 2.6, 2.4), 2)
	kit.box("concrete_dk", Vector3(-5.8, 2.65, -3.6), Vector3(3.3, 0.12, 2.7), 0)
	kit.box("metal_dk", Vector3(-4.28, 1.05, -3.6), Vector3(0.04, 2.0, 0.9), 0)
	kit.box("ochre", Vector3(-4.26, 1.95, -3.6), Vector3(0.02, 0.3, 0.6), 0)
	# the breaker cabinet the coil's fitted at, its handles, a lamp over it
	kit.box("metal_dk", Vector3(2.0, 0.9, -3.4), Vector3(1.6, 1.8, 0.6), 2)
	for k in 3:
		kit.box("red" if k == 1 else "ochre", Vector3(1.5 + k * 0.5, 1.3, -3.72), Vector3(0.08, 0.4, 0.08), 0, Basis(Vector3.RIGHT, 0.5))
	kit.lamps.append([Vector3(2.0, 2.6, -4.2), Color(1.0, 0.85, 0.6), 7.0])

# (build 45) yards people keep: no tall dry grass between the beds and the doors (Greenreach's growers weed)
const TIDY := [Rect2(1200.0, -112.0, 72.0, 48.0)]
static func tidy(x: float, z: float) -> bool:
	for r in TIDY:
		if (r as Rect2).has_point(Vector2(x, z)):
			return true
	return false

# (build 42) Bad Water, told at length: the dead stock in Sickwater Hollow, the Meridian tanker rolled on its side
# and leaking into the rocks, Rook's scavenger camp beside it, and Pump House Three out west
static func _bad_water(L: Array) -> void:
	for i in 3:
		L.append(R("remains", -166.5 + i * 2.2, 27.5 - i * 1.6, 0, {"seed": 70 + i}))
	L.append(R("tanker", -138.0, -24.0, 0, {"yaw": 0.55}))
	L.append(R("hollowmouth", 1150.0, 130.0, 0, {"yaw": 2.75}))
	L.append(R("assize", 1108.0, 162.0, 0, {"yaw": 1.9}))
	# (build 51) and north of it, in the trees, the house the judge who kept the Assize Book lived on in, alone
	L.append(R("cotter", 1128.0, 190.0, 0, {"yaw": 2.3}))
	L.append(R("tent", -122.5, -41.0, 0, {"yaw": 2.6}))
	L.append(R("campfire", -119.0, -40.5, 0, {"s": 0.6}))
	L.append(R("log_seat", -117.4, -42.4, 0, {"yaw": 0.6}))
	L.append(R("crates", -125.0, -46.5, 0))
	L.append(R("scrap", -114.0, -49.0, 0))
	L.append(R("pumphouse", -310.0, -140.0, 0))
	L.append(R("chest", -313.8, -144.0, 0, {"id": "bw_pump_locker", "tier": "uncommon"}))

# (build 43) The Signal, told at length: the Toll King's copper pile under the Underpass (the relay's stolen spool),
# the old exchange racks in the Collapsed Depot, the overpass terminal's handset line cut and strung off south-east
# on its old poles to a lineman's hut, where a Lamplighter scout watching the line never came home
static func _signal(L: Array) -> void:
	L.append(R("scrap", -100.5, -127.0, 0))
	L.append(R("crates", -103.0, -125.0, 0))
	L.append(R("crates", 67.4, 111.9, 0))
	L.append(R("poleline", 200.5, -121.5, 0, {"to": [237.8, -167.6]}))
	L.append(R("shack", 240.0, -170.0, 1, {"w": 4.6, "d": 3.8, "m": "tin", "roof": "tin"}))
	L.append(R("remains", 244.6, -165.4, 0, {"seed": 91}))
	L.append(R("crates", 236.0, -165.2, 0))
	L.append(R("chest", 242.0, -172.8, 0, {"id": "sg_hut_box", "tier": "uncommon"}))

# (build 44) Keys to Meridian, told at length: the gatehouse on the reactor's east fence where the night shift
# logged out, and the staff housing south-east of it, a street of company houses gone to ruin, Supervisor Hale's
# the one still standing
static func _keys(L: Array) -> void:
	L.append(R("shack", 75.0, -235.0, 3, {"w": 5.0, "d": 4.0, "role": "office", "m": "tin", "roof": "tin", "sign": "MERIDIAN GATE 2", "wear": 0.95}))
	L.append(R("fence", 75.0, -224.0, 1, {"len": 16.0}))
	L.append(R("fence", 75.0, -248.0, 1, {"len": 16.0}))
	L.append(R("board", 70.5, -236.5, 0, {"yaw": PI * 0.5}))
	L.append(R("remains", 80.0, -231.0, 0, {"seed": 93}))
	# the staff housing: a street of company houses, most of them shells
	var rs := [[92.0, -286.0, 0, 9, 7], [92.0, -314.0, 2, 8, 7], [128.0, -286.0, 0, 9, 8], [128.0, -314.0, 2, 8, 7], [146.0, -300.0, 3, 9, 7]]
	for i in rs.size():
		var r: Array = rs[i]
		L.append(R("ruin", r[0], r[1], r[2], {"w": r[3], "d": r[4], "seed": 300 + i}))
	L.append(R("shack", 110.0, -287.0, 2, {"w": 8.0, "d": 6.0, "role": "home", "m": "plank", "roof": "tin_red", "wear": 0.95, "tree": [-0.6, 0.4]}))
	L.append(R("sign", 82.0, -300.0, 1, {"text": "MERIDIAN STAFF HOUSING\nEST. 2061\nDRIVE SLOW · CHILDREN"}))
	L.append(R("remains", 112.0, -300.0, 0, {"seed": 94}))
	L.append(R("crates", 104.0, -303.0, 0))
	L.append(R("scrap", 120.0, -305.0, 0))
	L.append(R("garden", 116.0, -281.5, 0, {"w": 3.0, "d": 1.6}))

# a line of old telephone poles across the ground, the wire sagging between them; at the near end it's cut and hangs
# down the post, at the far end it runs in under a shack's eaves
static func _poleline(kit: Kit, d: Dictionary) -> void:
	var to: Array = d.get("to", [d.x, d.z])
	var a := Vector2(float(d.x), float(d.z))
	var b := Vector2(float(to[0]), float(to[1]))
	var gy0 := Game.height(a.x, a.y)
	var n := maxi(2, int(ceil(a.distance_to(b) / 22.0)))
	var dir := (b - a).normalized()
	var side := Vector3(-dir.y, 0, dir.x)
	var tops: Array = []
	for i in n:
		var p := a.lerp(b, float(i) / float(n))
		var gy := Game.height(p.x, p.y) - gy0 - 0.4
		var lean := Vector3(sin(i * 2.1) * 0.15, 7.0, cos(i * 1.7) * 0.15)
		var base := Vector3(p.x - a.x, gy, p.y - a.y)
		kit.pole("log", base, base + lean, 0.13)
		kit.shape(base + lean * 0.5, Vector3(0.3, 7.0, 0.3))
		var top := base + lean - Vector3(0, 0.45, 0)
		kit.box("plank_dk", top, Vector3(absf(side.x) * 1.6 + 0.1, 0.12, absf(side.z) * 1.6 + 0.1), 0, Basis(Vector3.UP, 0.0))
		for s in [-0.6, 0.6]:
			kit.cyl("glass_green", top + side * s + Vector3(0, 0.06, 0), 0.05, 0.04, 0.12, 6, 0)
		tops.append(top + side * 0.6 + Vector3(0, 0.16, 0))
	# the shack's end: under its eaves
	var e := Vector3(b.x - a.x, Game.height(b.x, b.y) - gy0 + 2.3, b.y - a.y)
	tops.append(e)
	for i in tops.size() - 1:
		var p0: Vector3 = tops[i]
		var p1: Vector3 = tops[i + 1]
		var sag := p0.distance_to(p1) * 0.045
		var prev := p0
		for k in range(1, 9):
			var t := k / 8.0
			var q := p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
			kit.pole("metal_dk", prev, q, 0.015)
			prev = q
	# the cut end, hanging down the first post and coiled on the ground
	var t0: Vector3 = tops[0]
	kit.pole("metal_dk", t0, t0 - dir3(dir) * 0.4 - Vector3(0, 2.5, 0), 0.015)
	var g0 := Vector3(0, Game.height(a.x, a.y) - gy0, 0)
	for k in 6:
		var c0 := g0 + Vector3(cos(k * 1.1) * 0.5, 0.05, sin(k * 1.1) * 0.5) - dir3(dir) * 0.8
		var c1 := g0 + Vector3(cos(k * 1.1 + 1.1) * 0.5, 0.05, sin(k * 1.1 + 1.1) * 0.5) - dir3(dir) * 0.8
		kit.pole("metal_dk", c0, c1, 0.015)

static func dir3(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y)

# a Meridian tank truck rolled onto its side: the tank (a long white cylinder, banded and rusted, a hatch burst),
# its trailer frame and wheels in the air, the cab jackknifed and burnt out, drums spilled from the rack, and the
# leak: a glowing green stain down the rocks
# (build 47: "a quest and character that is a tree, the tree has a face ... make this quest eerie and scary as
# possible") the Hollowmouth: a dead oak twice the girth of anything else in the Ashwood, alone in a clearing where
# nothing grows. A face in the bark on the side toward Greenreach (+z): brows knotted down, two sockets with an ember
# deep in each, a long split of a mouth with splinters for teeth, a dull red light down its throat. Its roots heave the
# ground; its limbs reach out like arms. From the long one on its right (+x) a noose still hangs. Nails driven into it
# all round, rags and charms on them; little stick-men bound with wire standing in a ring at the clearing's edge;
# bones in the roots; the soft, sunk earth behind it where something was buried.
static func _hollowmouth(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var P := func(v: Vector3) -> Vector3: return b * v
	# (build 49: "make the tree have more effects, look better ... more detail") the bark is its own deep-furrowed,
	# lichened oak bark now (builds.gdshader mode 7); the eyes, the jaw, the lids, the lights, the candles, the crows
	# and the mist are Hollowmouth's (scripts/hollowmouth.gd), which moves them; the noose and the grave are parts that
	# change when you cut it down and dig it up
	var B := "hbark"
	# the bare ground: dead soil, ash, a few black leaves
	kit.cyl("soil", P.call(Vector3(0, -0.05, 0)), 11.0, 11.0, 0.07, 24, 0)
	for k in 9:
		var a := k * 0.7 + 0.3
		var rr := 3.0 + fmod(k * 2.3, 6.5)
		kit.box("burnt", P.call(Vector3(cos(a) * rr, 0.03, sin(a) * rr)), Vector3(1.4 + fmod(k * 0.7, 1.2), 0.02, 0.9), 0, b * Basis(Vector3.UP, a * 2.0))
	# the trunk: tapering drums, leaning, a little twisted, with more sides than before; then the snapped crown
	var lean := Basis(Vector3.BACK, -0.05) * Basis(Vector3.RIGHT, -0.04)
	var segs := [[0.0, 2.15, 1.75, 1.6], [1.6, 1.6, 1.45, 1.4], [3.0, 1.45, 1.3, 1.3], [4.3, 1.3, 1.12, 2.1], [6.4, 1.12, 0.8, 1.6]]
	for s in segs:
		kit.cyl(B, P.call(lean * Vector3(0, float(s[0]), 0)), float(s[1]), float(s[2]), float(s[3]), 16, 0, b * lean * Basis(Vector3.UP, float(s[0]) * 0.35))
	kit.shape(P.call(Vector3(0, 4.0, 0)), Vector3(2.8, 8.0, 2.8), b)
	for k in 7:
		var a := k * 0.9 + 0.2
		var top := lean * Vector3(0, 8.0, 0)
		kit.pole("burnt", P.call(top + Vector3(cos(a) * 0.6, -0.3, sin(a) * 0.6)), P.call(top + Vector3(cos(a) * 0.8, 0.6 + fmod(k * 0.5, 1.1), sin(a) * 0.8)), 0.14 - k * 0.012)
	# bark ridges running up it, so it isn't a smooth pipe; they part round the face
	for k in 18:
		var a := k * TAU / 18.0 + 0.1
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.42:
			continue
		var r0 := 1.74 if k % 2 == 0 else 1.64
		kit.pole(B, P.call(Vector3(cos(a) * r0, 0.2, sin(a) * r0)), P.call(lean * Vector3(cos(a + 0.5) * 1.07, 6.6 + fmod(k * 0.37, 0.8), sin(a + 0.5) * 1.07)), 0.1 + fmod(k * 0.031, 0.07))
	# burls: swollen knots of wood on the trunk
	for e in [[2.2, 0.8, 0.45], [4.6, 2.9, 0.38], [1.2, 3.8, 0.5], [5.6, 4.9, 0.32], [3.4, -0.6, 0.4]]:
		var a: float = e[1]
		var y: float = e[0]
		var rb: float = e[2]
		var rr := 1.6 - y * 0.07
		kit.cyl(B, P.call(lean * Vector3(cos(a) * (rr - 0.1), y - rb * 0.6, sin(a) * (rr - 0.1))), rb * 0.6, rb, rb * 0.7, 10, 0)
		kit.cyl(B, P.call(lean * Vector3(cos(a) * (rr - 0.1), y + rb * 0.1, sin(a) * (rr - 0.1))), rb, rb * 0.5, rb * 0.6, 10, 0)
	# moss on the north side, in sheets
	for k in 6:
		var a := k * 0.35 + 2.6
		kit.box("moss", P.call(Vector3(cos(a) * 1.7, 0.6 + k * 0.55, sin(a) * 1.7)), Vector3(0.7, 1.0, 0.12), 0, b * Basis(Vector3.UP, -a + PI * 0.5))
	# bracket fungus: pale shelves stepping up the trunk on its shaded side
	for k in 9:
		var a := 3.6 + fmod(k * 0.37, 1.2)
		var y := 0.9 + k * 0.42
		var rr := 1.65 - y * 0.06
		kit.cyl("bone" if k % 3 else "ochre", P.call(Vector3(cos(a) * rr, y, sin(a) * rr)), 0.2 + fmod(k * 0.07, 0.12), 0.05, 0.07, 9, 0)
	# the roots, heaving up out of the ground and diving back in
	for k in 11:
		var a := k * TAU / 11.0 + 0.25
		var r1 := 3.8 + fmod(k * 1.3, 1.8)
		var mid := Vector3(cos(a) * (r1 * 0.55), 0.55 + fmod(k * 0.21, 0.3), sin(a) * (r1 * 0.55))
		kit.pole(B, P.call(Vector3(cos(a) * 1.3, 1.1, sin(a) * 1.3)), P.call(mid), 0.38)
		kit.pole(B, P.call(mid), P.call(Vector3(cos(a + 0.12) * r1, -0.3, sin(a + 0.12) * r1)), 0.27)
		kit.pole(B, P.call(mid * 1.15), P.call(Vector3(cos(a - 0.4) * r1 * 0.85, -0.2, sin(a - 0.4) * r1 * 0.85)), 0.12)
		# and a hair-root loop, coming up and going down again
		kit.pole(B, P.call(Vector3(cos(a + 0.2) * r1 * 0.95, -0.1, sin(a + 0.2) * r1 * 0.95)), P.call(Vector3(cos(a + 0.3) * r1 * 1.1, 0.25, sin(a + 0.3) * r1 * 1.1)), 0.05)
	# the limbs, reaching: up and back, out over the clearing's far side, and the hanging limb (+x)
	for e in [[Vector3(-0.8, 5.2, -0.5), Vector3(-3.2, 7.8, -1.8), Vector3(-4.4, 9.4, -1.2)], [Vector3(0.3, 6.0, -0.9), Vector3(1.2, 8.6, -3.0), Vector3(0.6, 10.2, -4.2)],
			[Vector3(-0.9, 4.4, 0.6), Vector3(-4.0, 5.6, 2.6), Vector3(-5.6, 5.0, 4.0)], [Vector3(0.6, 6.8, 0.7), Vector3(2.2, 9.0, 2.6), Vector3(3.6, 10.4, 2.9)]]:
		var p0: Vector3 = P.call(lean * e[0])
		var p1: Vector3 = P.call(e[1])
		var p2: Vector3 = P.call(e[2])
		var kn := (p0 + p1) * 0.5 + b * Vector3(0.0, -0.45, 0.3)
		kit.pole(B, p0, kn, 0.28)
		kit.pole(B, kn, p1, 0.21)
		kit.pole(B, p1, p2, 0.13)
		kit.pole(B, kn, kn + b * Vector3(0.3, 0.7, -0.2), 0.07)
		kit.pole(B, p1, p1 + b * Vector3(-0.4, -0.6, 0.3), 0.06)
		# claws of twigs at the end
		for t in 5:
			var tw := Vector3(cos(t * 1.3) * 0.9, 0.4 + (t % 2) * 0.5, sin(t * 1.3) * 0.9)
			kit.pole(B, p2, p2 + b * tw, 0.05)
			kit.pole(B, p2 + b * tw, p2 + b * (tw * 1.5 + Vector3(0, 0.3, 0)), 0.025)
		# grey moss hanging off the limb in strands
		for t in 4:
			var hp := kn.lerp(p1, 0.2 + t * 0.22)
			kit.pole("moss", hp, hp + Vector3(0, -0.7 - fmod(t * 0.37, 0.6), 0), 0.03)
	var h0: Vector3 = P.call(lean * Vector3(1.0, 4.7, 0.1))
	var h1: Vector3 = P.call(Vector3(3.0, 5.3, 0.3))
	var h2: Vector3 = P.call(Vector3(5.6, 5.0, 0.0))
	kit.pole(B, h0, h1, 0.3)
	kit.pole(B, h1, h2, 0.19)
	kit.pole(B, h1, h1 + b * Vector3(0.2, 0.9, -0.5), 0.07)
	kit.pole(B, h2, P.call(Vector3(6.6, 5.5, -0.4)), 0.08)
	# the hanging limb's old wounds: the grooves the ropes wore in it, and three frayed stubs of rope cut long ago
	for x in [2.4, 3.3, 3.9]:
		kit.cyl("dark", P.call(Vector3(x, 5.1 + (x - 3.0) * 0.1, 0.25)), 0.25, 0.25, 0.1, 10, 0)
		kit.pole("straw", P.call(Vector3(x, 5.08 + (x - 3.0) * 0.1, 0.25)), P.call(Vector3(x + 0.03, 4.75 + (x - 3.0) * 0.1, 0.27)), 0.025)
	# the noose: its groove, the rope down, the loop (a part of its own: gone once you cut it down)
	var rope := Kit.new()
	rope.cyl("dark", P.call(Vector3(4.6, 4.88, 0.1)), 0.22, 0.22, 0.12, 10, 0)
	rope.pole("straw", P.call(Vector3(4.6, 5.05, 0.1)), P.call(Vector3(4.62, 2.5, 0.12)), 0.03)
	rope.cyl("straw", P.call(Vector3(4.62, 2.38, 0.12)), 0.05, 0.05, 0.22, 8, 0)
	for k in 10:
		var a0 := k * TAU / 10.0
		var a1 := (k + 1) * TAU / 10.0
		rope.pole("straw", P.call(Vector3(4.62 + sin(a0) * 0.2, 2.15 - (1.0 - cos(a0)) * 0.23, 0.12)), P.call(Vector3(4.62 + sin(a1) * 0.2, 2.15 - (1.0 - cos(a1)) * 0.23, 0.12)), 0.028)
	kit.subs.append(["Rope", rope])
	# ---- the face (on +z, the trunk's radius there about 1.5): the still parts; the eyes and the jaw are the script's
	var fz := 1.52
	for sx in [-1.0, 1.0]:
		# brows: two heavy knots angled down to the middle
		kit.box(B, P.call(Vector3(sx * 0.48, 3.55, fz + 0.06)), Vector3(0.72, 0.22, 0.3), 0, b * Basis(Vector3.BACK, sx * 0.38) * Basis(Vector3.RIGHT, -0.3))
		# the socket: deep and dark under the brow, slanted
		kit.box("dark", P.call(Vector3(sx * 0.45, 3.2, fz - 0.04)), Vector3(0.44, 0.24, 0.22), 0, b * Basis(Vector3.BACK, sx * 0.22))
		kit.box(B, P.call(Vector3(sx * 0.47, 3.06, fz + 0.05)), Vector3(0.48, 0.08, 0.16), 0, b * Basis(Vector3.BACK, sx * 0.12))
		# the cheek, a swelling of burl under each eye, and the creases running down from it
		kit.box(B, P.call(Vector3(sx * 0.62, 2.62, fz + 0.04)), Vector3(0.5, 0.4, 0.26), 0, b * Basis(Vector3.BACK, sx * -0.3))
		kit.pole("dark", P.call(Vector3(sx * 0.36, 2.9, fz + 0.12)), P.call(Vector3(sx * 0.62, 2.2, fz + 0.1)), 0.02)
		kit.pole("dark", P.call(Vector3(sx * 0.72, 3.3, fz + 0.02)), P.call(Vector3(sx * 0.95, 3.15, fz - 0.05)), 0.015)
	kit.box("dark", P.call(Vector3(0, 3.62, fz + 0.1)), Vector3(0.06, 0.4, 0.1), 0, b)
	for k in 3:
		kit.pole("dark", P.call(Vector3(-0.3 + k * 0.3, 3.85, fz - 0.02)), P.call(Vector3(-0.25 + k * 0.25, 4.15, fz - 0.06)), 0.015)
	# the nose: a long ridge of bark down from the brows, nostrils split into it
	kit.box(B, P.call(Vector3(0, 2.85, fz + 0.12)), Vector3(0.22, 0.75, 0.24), 0, b * Basis(Vector3.RIGHT, 0.18))
	for sx in [-0.07, 0.07]:
		kit.box("dark", P.call(Vector3(sx, 2.5, fz + 0.2)), Vector3(0.05, 0.1, 0.05), 0, b)
	# the upper lip and its splinter teeth (the lower lip and its teeth are on the jaw, which moves)
	for sx in [-1.0, 1.0]:
		kit.pole(B, P.call(Vector3(sx * 0.42, 2.3, fz + 0.08)), P.call(Vector3(sx * 0.58, 1.6, fz + 0.1)), 0.11)
	kit.pole(B, P.call(Vector3(-0.45, 2.32, fz + 0.1)), P.call(Vector3(0.45, 2.32, fz + 0.1)), 0.1)
	for k in 6:
		var tx := -0.3 + k * 0.12
		kit.pole("log", P.call(Vector3(tx, 2.24, fz + 0.02)), P.call(Vector3(tx + sin(k * 2.1) * 0.06, 2.06 - fmod(k * 0.29, 0.22), fz + 0.05)), 0.028)
	# forty-one notches cut into the bark beside the face, in rows of ten, and one on its own
	for k in 41:
		var row := k / 10
		var col := k % 10
		var a := PI * 0.5 + 0.62 + col * 0.045
		var y := 2.8 - row * 0.22
		kit.box("dark", P.call(Vector3(cos(a) * 1.5, y, sin(a) * 1.5)), Vector3(0.02, 0.15, 0.04), 0, b * Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.BACK, 0.12 if k % 5 == 4 else 0.0))
	# ---- what people did to it ----
	# nails, rags and charms all round the trunk at hand height
	for k in 18:
		var a := k * TAU / 18.0 + 0.15
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.75:
			continue
		var y := 1.3 + fmod(k * 0.53, 1.0)
		var p0 := Vector3(cos(a) * 1.7, y, sin(a) * 1.7)
		kit.pole("rust", P.call(p0), P.call(p0 * 1.1), 0.012)
		kit.box("cloth_white" if k % 3 else "cloth_red", P.call(p0 * 1.1 + Vector3(0, -0.22, 0)), Vector3(0.07, 0.42 + fmod(k * 0.13, 0.25), 0.01), 0, b * Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.BACK, sin(k) * 0.15))
	# a rag doll nailed through to the trunk at a child's height, and a tin cup of something gone dry below it
	var da := PI * 0.5 - 0.95
	var dp := Vector3(cos(da) * 1.72, 1.15, sin(da) * 1.72)
	var db := b * Basis(Vector3.UP, -da + PI * 0.5)
	kit.box("cloth_white", P.call(dp), Vector3(0.14, 0.24, 0.05), 0, db)
	kit.cyl("cloth_white", P.call(dp + Vector3(0, 0.12, 0)), 0.07, 0.07, 0.12, 8, 0)
	kit.box("cloth_red", P.call(dp + Vector3(0, -0.1, 0.01)), Vector3(0.16, 0.1, 0.05), 0, db)
	kit.pole("rust", P.call(dp * 1.04 + Vector3(0, 0.05, 0)), P.call(dp * 0.97 + Vector3(0, 0.05, 0)), 0.01)
	kit.cyl("metal", P.call(Vector3(cos(da) * 2.0, 0.0, sin(da) * 2.0)), 0.06, 0.05, 0.1, 8, 0)
	# the stick-men at the clearing's edge, wire-bound, facing in
	for k in 9:
		var a := k * TAU / 9.0 + 0.4
		var sp := Vector3(cos(a) * 9.0, 0, sin(a) * 9.0)
		var fb := b * Basis(Vector3.UP, -a - PI * 0.5)
		kit.pole("plank_dk", P.call(sp + Vector3(0, -0.2, 0)), P.call(sp + Vector3(0, 1.5, 0)), 0.035)
		kit.pole("plank_dk", P.call(sp) + fb * Vector3(-0.35, 1.2, 0), P.call(sp) + fb * Vector3(0.35, 1.15, 0), 0.025)
		kit.pole("plank_dk", P.call(sp) + fb * Vector3(0.0, 0.3, 0), P.call(sp) + fb * Vector3(-0.2, -0.2, 0), 0.02)
		kit.cyl("bone" if k % 2 == 0 else "plank_dk", P.call(sp + Vector3(0, 1.5, 0)), 0.09, 0.07, 0.18, 8, 0)
		kit.box("cloth_white", P.call(sp) + fb * Vector3(0.0, 1.0, 0.03), Vector3(0.18, 0.35, 0.01), 0, fb)
		kit.pole("straw", P.call(sp + Vector3(0, 1.2, 0)), P.call(sp + Vector3(0, 0.6, 0)) + fb * Vector3(0.4, 0, 0), 0.006)
	# bones among the roots: a skull grown round by a root, long bones, a jaw
	kit.cyl("bone", P.call(Vector3(2.3, 0.0, 1.4)), 0.12, 0.1, 0.18, 10, 0, b * Basis(Vector3.RIGHT, 1.3))
	kit.pole(B, P.call(Vector3(2.0, 0.35, 1.2)), P.call(Vector3(2.5, -0.1, 1.6)), 0.06)
	for k in 8:
		var a := k * 1.1 + 0.6
		var bp := Vector3(cos(a) * (2.4 + k * 0.3), 0.04, sin(a) * (2.4 + k * 0.3))
		kit.pole("bone", P.call(bp), P.call(bp + Vector3(cos(a * 3.0) * 0.4, 0.0, sin(a * 3.0) * 0.4)), 0.025)
	# the grave behind it: the sunk, soft earth before you dig; afterwards, the hole, the spoil heaped beside it, and
	# what was down there, roots grown through it all
	var gc := Vector3(-3.3, 0, -1.2)
	var gb := b * Basis(Vector3.UP, 0.3)
	var shut := Kit.new()
	shut.box("soil", P.call(gc + Vector3(0, 0.03, 0)), Vector3(1.6, 0.08, 1.0), 0, gb)
	shut.box("dark", P.call(gc + Vector3(0, 0.05, 0)), Vector3(1.1, 0.04, 0.6), 0, gb)
	kit.subs.append(["Grave", shut])
	var open := Kit.new()
	open.box("dark", P.call(gc + Vector3(0, 0.01, 0)), Vector3(1.5, 0.02, 0.85), 0, gb)
	for sx in [-1.0, 1.0]:
		open.box("soil", P.call(gc) + gb * Vector3(sx * 0.82, 0.1, 0.0), Vector3(0.18, 0.28, 1.0), 0, gb * Basis(Vector3.FORWARD, sx * 0.4))
	open.box("soil", P.call(gc) + gb * Vector3(0.0, 0.1, 0.52), Vector3(1.6, 0.28, 0.18), 0, gb * Basis(Vector3.RIGHT, 0.4))
	# the spoil, heaped on the far side
	open.cyl("soil", P.call(gc) + gb * Vector3(0.2, 0.0, -1.2), 0.8, 0.25, 0.45, 10, 0)
	open.cyl("soil", P.call(gc) + gb * Vector3(-0.6, 0.0, -1.0), 0.5, 0.15, 0.3, 9, 0)
	# down in it: the bones, the root through the skull's eye, a rag of the shirt he was hanged in
	open.cyl("bone", P.call(gc) + gb * Vector3(0.45, 0.02, 0.05), 0.11, 0.09, 0.17, 10, 0, gb * Basis(Vector3.RIGHT, 1.4))
	open.box("dark", P.call(gc) + gb * Vector3(0.45, 0.08, 0.16), Vector3(0.1, 0.04, 0.03), 0, gb)
	open.pole(B, P.call(gc) + gb * Vector3(0.2, 0.25, 0.4), P.call(gc) + gb * Vector3(0.6, -0.1, -0.2), 0.035)
	for k in 9:
		var bx := -0.55 + k * 0.13
		open.pole("bone", P.call(gc) + gb * Vector3(bx, 0.03, -0.25 + fmod(k * 0.21, 0.4)), P.call(gc) + gb * Vector3(bx + 0.05, 0.03, 0.2 - fmod(k * 0.17, 0.3)), 0.018)
	open.box("cloth_white", P.call(gc) + gb * Vector3(-0.3, 0.03, 0.0), Vector3(0.5, 0.02, 0.35), 0, gb * Basis(Vector3.UP, 0.4))
	open.pole("rust", P.call(gc) + gb * Vector3(-0.9, 0.0, -0.7), P.call(gc) + gb * Vector3(-0.9, 1.0, -0.85), 0.02)
	open.box("rust", P.call(gc) + gb * Vector3(-0.9, 0.1, -0.68), Vector3(0.22, 0.28, 0.02), 0, gb)
	kit.subs.append(["GraveOpen", open])
	# what's left after it burns: soot up the trunk, the face blistered black, the ground scorched round it
	var burnt := Kit.new()
	for s in segs:
		burnt.cyl("burnt", P.call(lean * Vector3(0, float(s[0]), 0)), float(s[1]) + 0.04, float(s[2]) + 0.04, float(s[3]), 16, 0, b * lean)
	burnt.cyl("burnt", P.call(Vector3(0, -0.02, 0)), 6.5, 6.5, 0.05, 20, 0)
	kit.subs.append(["Burnt", burnt])

# (build 49) the hall of the hanging town, Marsh Hollow, west of the oak: what's left of a meeting house of fieldstone
# and timber where they held the assizes. Two walls standing to the eaves, two fallen to knee height, the roof long
# gone but for one rafter across; benches rotted where they stood, the judge's table under the gable, and on it the
# lectern with the Assize Book still open
# (build 51) Josiah Cotter's house in the Ashwood: two rooms of dry-stone, the roof long gone but for a ridge beam and
# a few rafters, the door off its hinges. His desk under the window with the journal on it, his chair knocked over,
# his bed a frame of rotten rope; and in the back room the cellar hatch, its trapdoor flung back, a ladder going down
# into the dark, a noose hung from the ridge beam straight over it. Roots have come up through the floor, white ones,
# all running the same way: south-east, toward the oak.
const COTTER_DESK := Vector3(-1.6, 0, -1.9)
const COTTER_HATCH := Vector3(1.4, 0, 1.6)
static func _cotter(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var P := func(v: Vector3) -> Vector3: return b * v
	var w := 6.0
	var l := 7.0
	kit.box("soil", P.call(Vector3(0, 0.02, 0)), Vector3(w, 0.04, l), 0, b)
	kit.box("plank_dk", P.call(Vector3(0, 0.05, 0)), Vector3(w - 0.6, 0.04, l - 0.6), 0, b)
	# dry-stone walls, waist to head high, broken down at the front corner; the door gap at the front
	var walls := [[Vector3(0, 0, -l * 0.5), Vector3(w, 0, 0), 2.5], [Vector3(-w * 0.5, 0, 0), Vector3(0, 0, l), 2.3], [Vector3(w * 0.5, 0, 0), Vector3(0, 0, l), 1.9], [Vector3(0, 0, l * 0.5), Vector3(w, 0, 0), 1.4]]
	for wl in walls:
		var c: Vector3 = wl[0]
		var span: Vector3 = wl[1]
		var hh: float = wl[2]
		var n := int(span.length() / 0.6)
		for i in n:
			var t := (i + 0.5) / n - 0.5
			var cc := c + span * t
			# the door, in the front wall's middle
			if wl == walls[3] and absf(t * w) < 0.6:
				continue
			var hi := hh * (0.75 + 0.25 * fmod(i * 0.618, 1.0))
			if wl == walls[2] and t > 0.25:
				hi *= 0.45
			kit.box("rock", P.call(cc + Vector3(0, hi * 0.5, 0)), Vector3(absf(span.x) / n + 0.05 if span.x != 0.0 else 0.5, hi, absf(span.z) / n + 0.05 if span.z != 0.0 else 0.5), 1, b)
	# the partition between the two rooms, a doorway in it
	for sx in [-1.0, 1.0]:
		kit.box("rock", P.call(Vector3(sx * 1.85, 1.0, 0.2)), Vector3(2.3, 2.0, 0.4), 1, b)
	# the ridge beam and three rafters left; the noose hangs from the beam over the hatch
	kit.pole("plank_dk", P.call(Vector3(0.0, 2.9, -l * 0.5)), P.call(Vector3(0.1, 2.6, l * 0.5)), 0.12)
	for rz in [-2.2, 0.9, 2.6]:
		kit.pole("plank_dk", P.call(Vector3(-w * 0.5, 2.2, rz)), P.call(Vector3(0.0, 2.85, rz + 0.1)), 0.07)
	var hx := COTTER_HATCH
	kit.pole("straw", P.call(Vector3(0.05, 2.72, hx.z)), P.call(Vector3(0.05, 1.55, hx.z)), 0.02)
	kit.cyl("straw", P.call(Vector3(0.05, 1.38, hx.z)), 0.16, 0.16, 0.04, 10, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
	# the cellar: a black square in the floor, its trapdoor flung back, the ladder's rails showing
	kit.box("dark", P.call(hx + Vector3(0, 0.07, 0)), Vector3(1.1, 0.01, 1.1), 0, b)
	kit.box("plank_dk", P.call(hx + Vector3(0, 0.08, 0)), Vector3(1.3, 0.06, 0.1), 0, b)
	kit.box("plank_dk", P.call(hx + Vector3(0, 0.6, -0.6)), Vector3(1.1, 1.1, 0.06), 0, b * Basis(Vector3.RIGHT, -0.15))
	for sx in [-0.35, 0.35]:
		kit.box("plank_dk", P.call(hx + Vector3(sx, 0.2, 0.25)), Vector3(0.06, 0.5, 0.06), 0, b)
	# the desk under the window, the journal on it, a candle burned to nothing; the chair on its back; the bed
	var dk := COTTER_DESK
	kit.box("plank_dk", P.call(dk + Vector3(0, 0.75, 0)), Vector3(1.2, 0.06, 0.6), 1, b)
	for lx in [-0.55, 0.55]:
		kit.box("plank_dk", P.call(dk + Vector3(lx, 0.37, 0)), Vector3(0.06, 0.74, 0.55), 0, b)
	kit.box("hide", P.call(dk + Vector3(0.1, 0.8, 0.05)), Vector3(0.36, 0.05, 0.26), 0, b * Basis(Vector3.UP, 0.2))
	kit.cyl("cloth_white", P.call(dk + Vector3(-0.4, 0.78, -0.12)), 0.03, 0.03, 0.03, 8, 0)
	kit.box("plank_dk", P.call(dk + Vector3(0.2, 0.22, 0.85)), Vector3(0.45, 0.05, 0.45), 0, b * Basis(Vector3.RIGHT, 1.45))
	kit.box("plank_dk", P.call(Vector3(-1.9, 0.3, 2.0)), Vector3(1.0, 0.08, 2.0), 0, b)
	kit.box("hide", P.call(Vector3(-1.9, 0.36, 2.2)), Vector3(0.9, 0.04, 1.3), 0, b)
	# white roots up through the boards, all running south-east, toward the oak
	for k in 9:
		var rp := Vector3(-2.4 + fmod(k * 1.7, 4.8), 0.05, -3.0 + fmod(k * 2.3, 6.0))
		var to := rp + Vector3(0.9 + fmod(k * 0.3, 0.6), 0.05, 0.4 + fmod(k * 0.7, 0.5))
		kit.pole("bone", P.call(rp), P.call(to), 0.03 + fmod(k * 0.013, 0.03))
	# the one thing still kept here: a lantern by the hatch, lit by nobody
	kit.lamps.append([P.call(hx + Vector3(-0.8, 0.5, 0.4)), Color(1.0, 0.6, 0.3), 3.5])
	kit.box("warm", P.call(hx + Vector3(-0.8, 0.2, 0.4)), Vector3(0.12, 0.2, 0.12), 0, b)

static func _assize(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var P := func(v: Vector3) -> Vector3: return b * v
	var w := 7.0
	var l := 10.0
	kit.box("soil", P.call(Vector3(0, 0.02, 0)), Vector3(w, 0.04, l), 0, b)
	# the walls: rubble courses, the back and one side standing tall, the others broken down
	var walls := [[Vector3(0, 0, -l * 0.5), Vector3(w, 0, 0), 3.4], [Vector3(-w * 0.5, 0, 0), Vector3(0, 0, l), 3.0], [Vector3(w * 0.5, 0, 0), Vector3(0, 0, l), 0.9], [Vector3(0, 0, l * 0.5), Vector3(w, 0, 0), 0.7]]
	for wl in walls:
		var c: Vector3 = wl[0]
		var span: Vector3 = wl[1]
		var hh: float = wl[2]
		var n := int(span.length() / 0.9)
		for i in n:
			var t := (i + 0.5) / n - 0.5
			var hi := hh * (0.7 + 0.3 * fmod(i * 0.618, 1.0)) if hh < 2.0 else hh - (0.0 if i % 4 else 0.8 * fmod(i * 0.37, 1.0))
			var cc := c + span * t
			kit.box("concrete_dk", P.call(cc + Vector3(0, hi * 0.5, 0)), Vector3(absf(span.x) / n + 0.05 if span.x != 0.0 else 0.55, hi, absf(span.z) / n + 0.05 if span.z != 0.0 else 0.55), 1, b)
	# the back gable's peak, and the one rafter still across
	kit.tri2("concrete_dk", P.call(Vector3(-w * 0.5, 3.4, -l * 0.5)), P.call(Vector3(w * 0.5, 3.4, -l * 0.5)), P.call(Vector3(0, 5.2, -l * 0.5)))
	kit.pole("plank_dk", P.call(Vector3(-w * 0.5, 3.1, -1.0)), P.call(Vector3(w * 0.5 - 0.6, 0.8, 0.4)), 0.12)
	kit.pole("plank_dk", P.call(Vector3(0, 5.0, -l * 0.5)), P.call(Vector3(0.3, 0.2, 1.0)), 0.1)
	# the benches, rotted where they stood, some fallen
	for r in 4:
		for sx in [-1.0, 1.0]:
			var bc := Vector3(sx * 1.6, 0, 1.8 - r * 1.3)
			var tip := 0.5 if (r + int(sx)) % 3 == 0 else 0.0
			kit.box("plank_dk", P.call(bc + Vector3(0, 0.42 - tip * 0.3, 0)), Vector3(2.2, 0.06, 0.35), 0, b * Basis(Vector3.BACK, tip * sx))
			if tip == 0.0:
				for lx in [-0.9, 0.9]:
					kit.box("plank_dk", P.call(bc + Vector3(lx, 0.2, 0)), Vector3(0.06, 0.4, 0.3), 0, b)
	# the judge's table on its dais, the high chair, and the lectern with the book
	kit.box("concrete_dk", P.call(Vector3(0, 0.15, -3.9)), Vector3(4.0, 0.3, 1.6), 1, b)
	kit.box("plank_dk", P.call(Vector3(0, 1.05, -4.0)), Vector3(2.4, 0.08, 0.8), 0, b)
	for sx in [-1.1, 1.1]:
		kit.box("plank_dk", P.call(Vector3(sx, 0.67, -4.0)), Vector3(0.08, 0.75, 0.7), 0, b)
	kit.box("plank_dk", P.call(Vector3(0, 1.2, -4.55)), Vector3(0.6, 1.8, 0.08), 0, b)
	kit.box("plank_dk", P.call(Vector3(0, 0.75, -4.4)), Vector3(0.6, 0.06, 0.5), 0, b)
	# the lectern before the table, and the book open on it
	kit.box("plank_dk", P.call(Vector3(0.0, 0.85, -2.7)), Vector3(0.3, 1.1, 0.3), 1, b)
	kit.box("plank_dk", P.call(Vector3(0.0, 1.43, -2.68)), Vector3(0.62, 0.05, 0.45), 0, b * Basis(Vector3.RIGHT, 0.35))
	kit.box("hide", P.call(Vector3(0.0, 1.47, -2.66)), Vector3(0.56, 0.04, 0.4), 0, b * Basis(Vector3.RIGHT, 0.35))
	for sx in [-0.13, 0.13]:
		kit.box("paint_white", P.call(Vector3(sx, 1.5, -2.66)), Vector3(0.24, 0.02, 0.34), 0, b * Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.BACK, -sx * 0.6))
	# a stub of candle on the lectern's corner, recently lit (someone still comes here)
	kit.cyl("cloth_white", P.call(Vector3(0.26, 1.48, -2.5)), 0.025, 0.025, 0.09, 8, 0)
	kit.lamps.append([P.call(Vector3(0.26, 1.7, -2.5)), Color(1.0, 0.7, 0.4), 2.5])
	# a gallows beam fallen across the front: the town didn't only use the oak
	kit.pole("plank_dk", P.call(Vector3(-2.0, 0.15, 3.8)), P.call(Vector3(2.4, 0.4, 4.6)), 0.12)
	kit.pole("plank_dk", P.call(Vector3(2.4, 0.4, 4.6)), P.call(Vector3(2.6, 2.6, 4.9)), 0.11)
	# brambles and dead bracken in the corners
	for k in 8:
		var bp := Vector3(-w * 0.5 + 0.6 + fmod(k * 2.3, w - 1.2), 0, -l * 0.5 + 0.6 + fmod(k * 3.7, l - 1.2))
		for t in 4:
			kit.pole("burnt", P.call(bp), P.call(bp + Vector3(cos(k + t * 1.6) * 0.5, 0.4 + t * 0.1, sin(k + t * 1.6) * 0.5)), 0.02)

# ---------------------------------------------------------------- build 50: the seventh floor
# (the Spire's other floors) The lift has always skipped seven. Before the war it was Meridian Atomics' valley office:
# the reception by the lift under the company's sign, a floor of cubicles, a glass-walled conference room, the
# records vault, the breaker closet. The Duchess's people welded the stair doors and taped over the button after the
# last two climbers went in and didn't come out: scuttlers nest in the conference room now, round something bigger.
# In the tower's frame: the lift's doors at +x +z, the vault in the +x -z corner, the nest in the -x -z corner. The
# lights, the signs, the screens and the nest's glow are Seventh's (scripts/seventh.gd), which turns them on with
# the breaker.
static func _hall_ceiling(kit: Kit, y: float) -> void:
	SpireFloors._floor_cover(kit, "plaster", y - 0.012, 0.024)
	for k in 5:
		kit.box("concrete_dk", Vector3(-1.2 if k == 4 else 0.0, y - 0.16, -7.6 + k * 3.6), Vector3(21.0 if k == 4 else 23.4, 0.32, 0.34), 0)
	for q in [[-3.1, "metal_dk", 0.1], [-2.6, "rust", 0.05], [5.9, "metal", 0.07]]:
		kit.pole(q[1], Vector3(q[0], y - 0.42, -9.7), Vector3(q[0], y - 0.42, 9.7), q[2])

static func _seventh(kit: Kit, d: Dictionary) -> void:
	var fl := 0.0
	# (build 104) the storey is 3.04 clear, and this said 3.2: its ceiling's grid, and the tubes in it, were up inside the
	# floor above, and all you saw was bare black
	var H := 3.0
	SpireFloors._floor_cover(kit, "concrete_dk", 3.03, 0.02)
	# carpet tiles, stained and lifting; the concrete bare where they've gone
	for i in 7:
		for j in 6:
			var cx := -10.5 + i * 3.0
			var cz := -8.4 + j * 3.0
			if (i * 7 + j * 3) % 5 == 0:
				continue
			kit.box("army_dk" if (i + j) % 3 else "army", Vector3(cx, fl + 0.01, cz), Vector3(2.96, 0.02, 2.96), 0)
	# the dropped ceiling's grid, half its tiles fallen
	for i in 12:
		kit.box("paint", Vector3(-11.0 + i * 2.0, H - 0.05, 0 if i < 10 else -2.6), Vector3(0.045, 0.04, 19.0 if i < 10 else 13.8), 0)
	for i in 10:
		kit.box("paint", Vector3(0 if i < 7 else -1.2, H - 0.05, -9.0 + i * 2.0), Vector3(23.0 if i < 7 else 20.6, 0.04, 0.045), 0)
	# the tiles still up in it, stained; one here and there slipped and hanging by a corner
	for i in 11:
		for j in 9:
			var q := (i * 7 + j * 11 + i * j) % 10
			if q < 4 or (i >= 9 and j >= 6):
				continue
			var tc := Vector3(-10.0 + i * 2.0, H - 0.045, -8.0 + j * 2.0)
			if q == 4:
				kit.box("paint", tc + Vector3(0.1, -0.42, 0), Vector3(1.9, 0.03, 0.95), 0, Basis(Vector3.BACK, 0.5))
			else:
				kit.box("paint" if q != 7 else "plaster", tc, Vector3(1.94, 0.025, 1.94), 0)
	for k in 18:
		var tx := -10.0 + fmod(k * 4.7, 20.0)
		var tz := -8.0 + fmod(k * 3.3, 16.0)
		kit.box("paint_white", Vector3(tx, fl + 0.04 + (k % 3) * 0.03, tz), Vector3(1.0, 0.03, 1.0), 0, Basis(Vector3.UP, k * 0.7) * Basis(Vector3.RIGHT, 0.1 * (k % 4)))
	# cables hanging down out of the ceiling
	for k in 9:
		var cp := Vector3(-9.0 + fmod(k * 5.3, 18.0), H - 0.1, -7.0 + fmod(k * 2.9, 14.0))
		kit.pole("dark", cp, cp + Vector3(sin(k) * 0.3, -0.9 - fmod(k * 0.31, 0.9), cos(k) * 0.3), 0.015)
	# ---- reception, by the lift: the desk, the company's sign on the wall behind it (its letters are Seventh's)
	kit.box("plank_dk", Vector3(4.2, fl + 0.55, 2.6), Vector3(3.2, 1.1, 0.7), 1)
	kit.box("plank", Vector3(4.2, fl + 1.12, 2.6), Vector3(3.4, 0.05, 0.9), 0)
	kit.box("brass", Vector3(4.2, fl + 0.36, 2.95), Vector3(3.0, 0.07, 0.04), 0)
	kit.box("dark", Vector3(3.4, fl + 1.35, 2.5), Vector3(0.4, 0.35, 0.4), 0)
	kit.box("metal_dk", Vector3(1.0, fl + 1.9, 9.55), Vector3(5.2, 1.4, 0.08), 0)
	# (the company's atom: three orbits round a red middle. They were discs seen edge on, a spindle over the last letters)
	for k in 3:
		var tb := Basis(Vector3.BACK, k * PI / 3.0)
		for s in 20:
			var a0 := s * TAU / 20.0
			var a1 := (s + 1) * TAU / 20.0
			kit.pole("brass", Vector3(-1.05, fl + 1.92, 9.485) + tb * Vector3(cos(a0) * 0.42, sin(a0) * 0.15, 0), Vector3(-1.05, fl + 1.92, 9.485) + tb * Vector3(cos(a1) * 0.42, sin(a1) * 0.15, 0), 0.012)
	kit.cyl("red", Vector3(-1.05, fl + 1.92, 9.5), 0.07, 0.07, 0.03, 14, 0, Basis(Vector3.RIGHT, -PI * 0.5))
	# a waiting bench, a dead pot plant, a magazine table
	kit.box("cloth_red", Vector3(7.0, fl + 0.25, -1.6), Vector3(2.2, 0.5, 0.6), 1)
	kit.box("cloth_red", Vector3(7.0, fl + 0.6, -1.85), Vector3(2.2, 0.6, 0.12), 0)
	kit.cyl("concrete_dk", Vector3(8.6, fl, -1.4), 0.25, 0.2, 0.5, 10, 0)
	for k in 4:
		kit.pole("burnt", Vector3(8.6, fl + 0.5, -1.4), Vector3(8.6 + cos(k * 1.6) * 0.3, fl + 1.1, -1.4 + sin(k * 1.6) * 0.3), 0.012)
	# ---- the cubicles: three rows of four, partitions at shoulder height, a desk and a terminal in each
	for r in 2:
		for c in 4:
			var cx := -9.6 + c * 2.6
			var cz := 1.6 + r * 3.4
			var wreck := (r * 4 + c) % 5 == 3
			kit.box("canvas", Vector3(cx, fl + 0.7, cz - 1.25), Vector3(2.5, 1.4, 0.06), 1)
			if not wreck:
				kit.box("canvas", Vector3(cx - 1.25, fl + 0.7, cz), Vector3(0.06, 1.4, 2.4), 1)
			else:
				kit.box("canvas", Vector3(cx - 1.1, fl + 0.2, cz + 0.3), Vector3(0.06, 1.4, 2.4), 0, Basis(Vector3.BACK, 1.3))
			kit.box("metal", Vector3(cx, fl + 1.41, cz - 1.25), Vector3(2.5, 0.03, 0.08), 0)
			kit.box("plank", Vector3(cx + 0.2, fl + 0.74, cz - 0.85), Vector3(1.8, 0.04, 0.7), 0)
			kit.box("metal_dk", Vector3(cx + 0.9, fl + 0.37, cz - 0.85), Vector3(0.4, 0.7, 0.65), 0)
			kit.box("paint_white", Vector3(cx + 0.1, fl + 0.96, cz - 0.95), Vector3(0.45, 0.4, 0.4), 0, Basis(Vector3.UP, 0.1 * c))
			kit.box("dark", Vector3(cx + 0.1, fl + 0.98, cz - 0.74), Vector3(0.36, 0.28, 0.01), 0, Basis(Vector3.UP, 0.1 * c))
			if (r + c) % 2 == 0:
				kit.box("paint_white", Vector3(cx - 0.3, fl + 0.77, cz - 0.7), Vector3(0.22, 0.01, 0.3), 0, Basis(Vector3.UP, c))
			# the chair, rolled away or on its side
			var ch := Vector3(cx + 0.1 + sin(c * 2.0) * 0.4, fl, cz + 0.2 + cos(r * 3.0) * 0.3)
			kit.cyl("metal_dk", ch, 0.25, 0.25, 0.04, 8, 0)
			kit.pole("metal_dk", ch, ch + Vector3(0, 0.45, 0), 0.025)
			kit.box("cloth_red", ch + Vector3(0, 0.48, 0), Vector3(0.45, 0.07, 0.45), 0)
			kit.box("cloth_red", ch + Vector3(0, 0.8, 0.22), Vector3(0.45, 0.55, 0.06), 0)
	# filing cabinets along the -x wall, two of them pulled over, drawers spilled
	for k in 6:
		var fz := -1.0 + k * 1.6
		if k == 2 or k == 4:
			kit.box("metal_dk", Vector3(-10.9, fl + 0.25, fz), Vector3(1.3, 0.5, 0.6), 1, Basis(Vector3.UP, 0.2))
			for t in 3:
				kit.box("paint_white", Vector3(-9.8 + t * 0.4, fl + 0.02, fz + sin(t) * 0.5), Vector3(0.3, 0.01, 0.4), 0, Basis(Vector3.UP, t * 1.3))
		else:
			kit.box("metal_dk", Vector3(-11.2, fl + 0.65, fz), Vector3(0.6, 1.3, 0.55), 1)
			for t in 3:
				kit.box("metal", Vector3(-10.89, fl + 0.3 + t * 0.4, fz), Vector3(0.02, 0.05, 0.2), 0)
	# ---- the conference room (the nest): glass walls, most of them broken in, the long table, and what lives there now
	for gx in [-8.5, -5.5]:
		kit.box("glass", Vector3(gx, fl + 1.4, -2.6), Vector3(2.8, 2.6, 0.04), 0)
	kit.box("metal", Vector3(-6.0, fl + 2.75, -2.6), Vector3(10.0, 0.06, 0.08), 0)
	for k in 8:
		kit.box("glass", Vector3(-4.5 + fmod(k * 1.7, 4.0), fl + 0.02, -1.8 - fmod(k * 0.9, 1.2)), Vector3(0.3, 0.01, 0.2), 0, Basis(Vector3.UP, k))
	kit.box("glass", Vector3(-2.6, fl + 1.4, -5.8), Vector3(0.04, 2.6, 2.4), 0)
	# (build 74, from Ian's photo: the panes read as a ghost of a wall) their aluminium frames: posts at each end and
	# between, a sill rail, and the broken panes' frames left empty with a jag of glass in the corner
	for px in [-9.9, -7.1, -4.1, -1.1]:
		kit.box("steel", Vector3(px, fl + 1.375, -2.6), Vector3(0.08, 2.75, 0.1), 0)
	kit.box("steel", Vector3(-5.5, fl + 0.05, -2.6), Vector3(8.8, 0.1, 0.1), 0)
	kit.box("glass", Vector3(-2.8, fl + 2.45, -2.6), Vector3(0.9, 0.5, 0.03), 0, Basis(Vector3.BACK, 0.5))
	for pz in [-7.0, -4.6]:
		kit.box("steel", Vector3(-2.6, fl + 1.375, pz), Vector3(0.1, 2.75, 0.08), 0)
	kit.box("steel", Vector3(-2.6, fl + 2.75, -5.8), Vector3(0.1, 0.06, 2.4), 0)
	kit.box("steel", Vector3(-2.6, fl + 0.05, -5.8), Vector3(0.1, 0.1, 2.4), 0)
	kit.box("plank_dk", Vector3(-7.0, fl + 0.75, -6.0), Vector3(4.6, 0.08, 1.6), 0, Basis(Vector3.UP, 0.08))
	for sx in [-1.8, 1.8]:
		kit.box("plank_dk", Vector3(-7.0 + sx, fl + 0.37, -6.0), Vector3(0.12, 0.74, 1.2), 0)
	# the nest: its walls of resin and the egg sacs are Seventh's (build 104: they were yellow boards), and here the bones
	# of what it ate
	# (build 104: the eggs, whole and hatched, are Seventh's)
	for k in 6:
		kit.pole("bone", Vector3(-8.5 + k * 0.3, fl + 0.03, -4.0), Vector3(-8.0 + k * 0.2, fl + 0.03, -4.6), 0.025)
	kit.cyl("bone", Vector3(-7.4, fl + 0.08, -4.3), 0.1, 0.09, 0.16, 9, 0, Basis(Vector3.RIGHT, 1.3))
	# ---- the climbers who came in last: a rope, a pack, a helmet, and them
	kit.box("hide", Vector3(-1.8, fl + 0.15, -1.6), Vector3(0.45, 0.3, 0.35), 0, Basis(Vector3.UP, 0.6))
	kit.cyl("red", Vector3(-1.2, fl, -1.0), 0.15, 0.17, 0.14, 10, 0, Basis(Vector3.FORWARD, 1.4))
	for k in 6:
		kit.cyl("ochre", Vector3(-2.6, fl + 0.02 + k * 0.03, -2.1), 0.28 - k * 0.01, 0.28 - k * 0.01, 0.03, 12, 0)
	kit.box("army", Vector3(-2.2, fl + 0.05, -1.0), Vector3(0.5, 0.08, 1.4), 0, Basis(Vector3.UP, 0.4))
	for k in 4:
		kit.pole("bone", Vector3(-2.4, fl + 0.07, -0.7 + k * 0.1), Vector3(-2.0, fl + 0.07, -0.6 + k * 0.1), 0.02)
	# ---- the breaker closet, in the middle of the back wall
	kit.box("concrete", Vector3(-1.6, fl + H * 0.5, -8.0), Vector3(0.2, H, 3.0), 1)
	kit.box("concrete", Vector3(1.6, fl + H * 0.5, -8.0), Vector3(0.2, H, 3.0), 1)
	kit.box("metal_dk", Vector3(0.0, fl + 1.4, -9.45), Vector3(1.6, 1.8, 0.2), 0)
	for k in 6:
		kit.box("metal", Vector3(-0.6 + k * 0.24, fl + 1.5, -9.33), Vector3(0.08, 0.2, 0.06), 0)
	kit.box("red", Vector3(0.7, fl + 1.1, -9.3), Vector3(0.12, 0.4, 0.1), 0)
	# ---- the records vault: concrete walls, the steel door hanging open on its hinge, shelves of archive boxes
	kit.box("concrete_dk", Vector3(3.0, fl + H * 0.5, -6.6), Vector3(0.3, H, 6.0), 1)
	kit.box("concrete_dk", Vector3(8.75, fl + H * 0.5, -3.6), Vector3(5.7, H, 0.3), 1)
	kit.box("concrete_dk", Vector3(3.9, fl + H * 0.5, -3.6), Vector3(1.6, H, 0.3), 1)
	kit.cyl("metal_dk", Vector3(4.7, fl, -3.05), 0.06, 0.06, 2.2, 8, 0)
	kit.box("metal_dk", Vector3(5.2, fl + 1.1, -2.35), Vector3(1.1, 2.2, 0.25), 1, Basis(Vector3.UP, -1.1))
	kit.cyl("metal", Vector3(5.3, fl + 1.1, -2.1), 0.22, 0.22, 0.06, 12, 0, Basis(Vector3.UP, -1.1) * Basis(Vector3.RIGHT, PI * 0.5))
	for sx in [5.0, 8.0]:
		for k in 4:
			kit.box("metal", Vector3(sx, fl + 0.25 + k * 0.55, -7.9), Vector3(2.4, 0.04, 0.6), 0)
			for b in 4:
				kit.box("paint_white" if (b + k) % 3 else "ochre", Vector3(sx - 0.9 + b * 0.6, fl + 0.43 + k * 0.55, -7.9), Vector3(0.45, 0.32, 0.45), 0)
		for ux in [-1.15, 1.15]:
			kit.box("metal_dk", Vector3(sx + ux, fl + 1.1, -7.9), Vector3(0.05, 2.2, 0.6), 0)
		kit.solid_box(AABB(Vector3(sx - 1.2, 0, -8.25), Vector3(2.4, 2.2, 0.7)))
	kit.box("metal_dk", Vector3(10.3, fl + 0.5, -8.6), Vector3(1.6, 1.0, 1.0), 1)
	kit.box("dark", Vector3(10.3, fl + 1.02, -8.6), Vector3(1.4, 0.02, 0.8), 0)
	# (build 104) what the lettering's on: the company's poster in its brass frame, the records room's plate beside its
	# door, and the way to the stairs, planked over, with the Duchess's notice nailed to it
	kit.box("navy", Vector3(-11.775, fl + 1.95, -1.0), Vector3(0.05, 1.1, 3.0), 0)
	for e in [-1.0, 1.0]:
		kit.box("brass", Vector3(-11.765, fl + 1.95 + e * 0.56, -1.0), Vector3(0.07, 0.05, 3.1), 0)
		kit.box("brass", Vector3(-11.765, fl + 1.95, -1.0 + e * 1.52), Vector3(0.07, 1.16, 0.05), 0)
	for k in 9:
		kit.box("ochre", Vector3(-11.748, fl + 2.12 + absf(k - 4.0) * -0.012, -1.0 + (k - 4) * 0.1), Vector3(0.006, 0.05, 0.3 - absf(k - 4.0) * 0.05), 0, Basis(Vector3.RIGHT, (k - 4) * 0.39 + PI * 0.5))
	kit.box("metal_dk", Vector3(7.5, fl + 2.2, -3.435), Vector3(2.2, 0.56, 0.03), 0)
	kit.box("metal_dk", Vector3(-11.77, fl + 1.1, 8.6), Vector3(0.08, 2.2, 1.3), 0)
	kit.box("steel", Vector3(-11.74, fl + 1.07, 8.6), Vector3(0.08, 2.1, 1.12), 0)
	for q in [[0.55, 0.12], [1.12, -0.16], [2.02, 0.07]]:
		kit.box("plank", Vector3(-11.69, fl + float(q[0]), 8.6), Vector3(0.035, 0.17, 1.6), 0, Basis(Vector3.RIGHT, float(q[1])))
	kit.box("cream", Vector3(-11.67, fl + 1.62, 8.6), Vector3(0.02, 0.42, 1.0), 0)
	# papers everywhere
	for k in 30:
		kit.box("paint_white", Vector3(-10.0 + fmod(k * 3.7, 20.0), fl + 0.025, -8.5 + fmod(k * 2.3, 17.0)), Vector3(0.22, 0.005, 0.3), 0, Basis(Vector3.UP, k * 0.9))

# a cylinder from a to c (any direction), r0 at a, r1 at c
static func _tube(kit: Kit, m: String, a: Vector3, c: Vector3, r0: float, r1: float, seg: int, col := 0) -> void:
	var dir := c - a
	var l := dir.length()
	var y := dir / l
	var x := y.cross(Vector3.FORWARD if absf(y.y) > 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	kit.cyl(m, a, r0, r1, l, seg, col, Basis(x, y, z))

# (build 47: "Improve this tanker or whatever it is. And everything around it. Don't make it look half-assed.") The
# Bad Water wreck: a Meridian Atomics tanker rig that jackknifed off the road one night and never got picked up. The
# trailer still on its wheels but sunk on its near side, its tank torn open low down, a catwalk and ladder on top,
# placards; the tractor slewed round at the hitch and nose-down in the ditch, burnt out, its door hanging open; skid
# marks back to the road; a wheel come off; the drums it was carrying spilled down the slope; and the leak: an
# uneven, glowing seep running downhill from the gash, the ground stained dark round it, nothing growing.
static func _tanker(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	# (the ground falls away from the site's middle: what lies flat on it follows it down)
	var g0 := Game.height(float(d.x), float(d.z))
	var gnd := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y + Game.height(float(d.x) + v.x, float(d.z) + v.z) - g0, v.z)
	# the trailer's frame: along local x, sunk 9 degrees onto its -z side
	var T := b * Basis(Vector3.RIGHT, -0.16)
	var Tp := func(v: Vector3) -> Vector3: return T * v
	var tr := 1.2
	var ty := 2.4
	# the tank: a long drum with rounded ends, weathered white, rust bands, a red stripe, placards
	_tube(kit, "paint_white", Tp.call(Vector3(-5.0, ty, 0)), Tp.call(Vector3(3.2, ty, 0)), tr, tr, 20)
	_tube(kit, "paint_white", Tp.call(Vector3(3.2, ty, 0)), Tp.call(Vector3(3.6, ty, 0)), tr, tr * 0.72, 20)
	_tube(kit, "paint_white", Tp.call(Vector3(-5.0, ty, 0)), Tp.call(Vector3(-5.4, ty, 0)), tr, tr * 0.72, 20)
	kit.shape(Tp.call(Vector3(-0.9, ty, 0)), Vector3(9.0, 2.4, 2.4), T)
	for x in [-4.2, -1.9, 0.6, 2.8]:
		_tube(kit, "rust", Tp.call(Vector3(x - 0.07, ty, 0)), Tp.call(Vector3(x + 0.07, ty, 0)), tr + 0.03, tr + 0.03, 20)
	for sz in [-1.0, 1.0]:
		kit.box("red", Tp.call(Vector3(-0.9, ty - 0.15, sz * (tr - 0.04))), Vector3(8.0, 0.22, 0.12), 0, T)
		# the diamond placard, and the stencil panel beside it
		kit.box("ochre", Tp.call(Vector3(-3.2, ty + 0.35, sz * (tr - 0.02))), Vector3(0.62, 0.62, 0.1), 0, T * Basis(Vector3.BACK, PI * 0.25))
		kit.box("dark", Tp.call(Vector3(-3.2, ty + 0.35, sz * (tr + 0.01))), Vector3(0.18, 0.18, 0.06), 0, T * Basis(Vector3.BACK, PI * 0.25))
		kit.box("paint_white", Tp.call(Vector3(0.4, ty + 0.45, sz * (tr + 0.0))), Vector3(2.6, 0.5, 0.06), 0, T)
		kit.box("dark", Tp.call(Vector3(0.4, ty + 0.45, sz * (tr + 0.02))), Vector3(2.3, 0.08, 0.04), 0, T)
	# rust running down from the bands and the seams
	for k in 9:
		var rx := -4.6 + k * 0.95
		var rz := 1.0 if k % 2 == 0 else -1.0
		kit.box("rust", Tp.call(Vector3(rx, ty - 0.2, rz * (tr - 0.03))), Vector3(0.07, 0.9 + fmod(k * 0.37, 0.6), 0.06), 0, T * Basis(Vector3.BACK, 0.05 * rz))
	# the catwalk on top, its rails, three hatches, the ladder down the back
	kit.box("metal_dk", Tp.call(Vector3(-0.9, ty + tr + 0.04, 0)), Vector3(7.6, 0.05, 0.56), 0, T)
	for sz in [-0.3, 0.3]:
		for k in 9:
			var px := -4.6 + k * 0.92
			kit.pole("metal", Tp.call(Vector3(px, ty + tr + 0.05, sz)), Tp.call(Vector3(px, ty + tr + 0.85, sz)), 0.02)
		kit.pole("metal", Tp.call(Vector3(-4.6, ty + tr + 0.85, sz)), Tp.call(Vector3(2.76, ty + tr + 0.85, sz)), 0.022)
	for x in [-3.4, -0.9, 1.6]:
		_tube(kit, "metal_dk", Tp.call(Vector3(x, ty + tr - 0.05, 0)), Tp.call(Vector3(x, ty + tr + 0.16, 0)), 0.34, 0.3, 14)
	for sz in [-0.2, 0.2]:
		kit.pole("metal", Tp.call(Vector3(-5.55, 0.5, sz)), Tp.call(Vector3(-5.55, ty + tr + 0.1, sz)), 0.025)
	for k in 9:
		kit.pole("metal", Tp.call(Vector3(-5.55, 0.7 + k * 0.32, -0.2)), Tp.call(Vector3(-5.55, 0.7 + k * 0.32, 0.2)), 0.015)
	# the gash, low on the near (+z) side: a torn, dark mouth with petals of skin peeled out round it
	kit.box("dark", Tp.call(Vector3(-1.2, ty - 0.55, tr - 0.12)), Vector3(1.1, 0.5, 0.3), 0, T * Basis(Vector3.BACK, 0.2))
	for k in 6:
		var a := k * TAU / 6.0
		kit.box("paint_white", Tp.call(Vector3(-1.2 + cos(a) * 0.6, ty - 0.55 + sin(a) * 0.3, tr + 0.08)), Vector3(0.35, 0.18, 0.02), 0, T * Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.5 + fmod(k * 0.4, 0.5)))
	# the chassis under it: two beams, the landing legs, the rear bogie (two axles of dual wheels), mudflaps
	for sz in [-0.45, 0.45]:
		kit.box("metal_dk", Tp.call(Vector3(-0.9, 1.02, sz)), Vector3(9.4, 0.3, 0.14), 0, T)
	for sz in [-0.5, 0.5]:
		kit.pole("metal_dk", Tp.call(Vector3(1.8, 1.0, sz)), Tp.call(Vector3(1.8, 0.1, sz)), 0.06)
		kit.box("metal_dk", Tp.call(Vector3(1.8, 0.06, sz)), Vector3(0.35, 0.08, 0.3), 0, T)
	for ax in [-4.4, -3.25]:
		_tube(kit, "metal_dk", Tp.call(Vector3(ax, 0.52, -1.0)), Tp.call(Vector3(ax, 0.52, 1.0)), 0.07, 0.07, 8)
		for sz in [-1.0, 1.0]:
			# the far rear outer wheel has come off and rolled away
			var gone: bool = ax == -4.4 and sz > 0.0
			for w in ([0.95] if gone else [0.72, 1.02]):
				var wz: float = sz * w
				_tube(kit, "dark", Tp.call(Vector3(ax, 0.52, wz - 0.13)), Tp.call(Vector3(ax, 0.52, wz + 0.13)), 0.52, 0.52, 16)
				_tube(kit, "metal", Tp.call(Vector3(ax, 0.52, wz + sz * 0.13)), Tp.call(Vector3(ax, 0.52, wz + sz * 0.15)), 0.26, 0.2, 12)
	for sz in [-1.0, 1.0]:
		kit.box("dark", Tp.call(Vector3(-5.0, 0.55, sz * 0.88)), Vector3(0.03, 0.6, 0.5), 0, T)
	# the tractor: slewed round 43 degrees at the hitch, its nose down in the ditch, burnt out
	var C := b * Basis(Vector3.UP, -0.75) * Basis(Vector3.BACK, -0.08) * Basis(Vector3.RIGHT, -0.06)
	var hitch: Vector3 = Tp.call(Vector3(3.7, 0, 0))
	var Cp := func(v: Vector3) -> Vector3: return hitch + C * v
	for sz in [-0.45, 0.45]:
		kit.box("metal_dk", Cp.call(Vector3(2.8, 0.95, sz)), Vector3(6.4, 0.28, 0.14), 0, C)
	kit.cyl("metal_dk", Cp.call(Vector3(0.0, 1.05, 0)), 0.55, 0.55, 0.1, 14, 0, C)
	for ax in [0.2, 1.5]:
		for sz in [-1.0, 1.0]:
			for w in [0.72, 1.02]:
				var wz: float = sz * w
				_tube(kit, "dark", Cp.call(Vector3(ax, 0.52, wz - 0.13)), Cp.call(Vector3(ax, 0.52, wz + 0.13)), 0.52, 0.52, 16)
	# the fuel tanks, the exhaust stacks
	for sz in [-1.0, 1.0]:
		_tube(kit, "steel", Cp.call(Vector3(2.4, 0.85, sz * 1.05)), Cp.call(Vector3(3.5, 0.85, sz * 1.05)), 0.32, 0.32, 14)
		kit.pole("metal", Cp.call(Vector3(3.7, 1.0, sz * 1.15)), Cp.call(Vector3(3.7, 4.0, sz * 1.15)), 0.08)
		kit.box("burnt", Cp.call(Vector3(3.7, 3.95, sz * 1.15)), Vector3(0.14, 0.12, 0.14), 0, C)
	# the cab and sleeper: once red, burnt down to bare metal at the back, soot over the rest
	kit.box("burnt", Cp.call(Vector3(3.2, 2.35, 0)), Vector3(1.2, 2.5, 2.3), 2, C)
	kit.box("red", Cp.call(Vector3(4.7, 2.3, 0)), Vector3(1.9, 2.4, 2.35), 2, C)
	kit.box("burnt", Cp.call(Vector3(4.7, 3.53, 0)), Vector3(1.9, 0.08, 2.35), 0, C)
	kit.box("burnt", Cp.call(Vector3(4.2, 2.6, 1.185)), Vector3(0.9, 1.6, 0.02), 0, C)
	# the windscreen (smashed: half of it glass, half a dark hole), the side windows
	kit.box("glass", Cp.call(Vector3(5.66, 2.85, -0.55)), Vector3(0.06, 0.9, 1.05), 0, C * Basis(Vector3.BACK, -0.12))
	kit.box("dark", Cp.call(Vector3(5.66, 2.85, 0.55)), Vector3(0.06, 0.9, 1.05), 0, C * Basis(Vector3.BACK, -0.12))
	kit.box("dark", Cp.call(Vector3(4.95, 2.85, -1.18)), Vector3(0.9, 0.7, 0.02), 0, C)
	# the driver's door (+z), hanging open on one hinge
	kit.box("red", Cp.call(Vector3(5.45, 2.0, 1.55)), Vector3(1.0, 1.8, 0.06), 0, C * Basis(Vector3.UP, -1.15) * Basis(Vector3.BACK, 0.12))
	kit.box("dark", Cp.call(Vector3(4.95, 2.85, 1.19)), Vector3(0.9, 0.7, 0.02), 0, C)
	for k in 2:
		kit.box("metal_dk", Cp.call(Vector3(4.95, 0.7 + k * 0.4, 1.2)), Vector3(0.5, 0.05, 0.25), 0, C)
	# the hood, grille, bumper, lamps, mirrors
	kit.box("red", Cp.call(Vector3(6.6, 1.75, 0)), Vector3(1.9, 1.2, 2.0), 0, C * Basis(Vector3.BACK, -0.04))
	kit.box("burnt", Cp.call(Vector3(6.4, 2.36, 0.2)), Vector3(1.2, 0.04, 1.2), 0, C)
	kit.box("metal", Cp.call(Vector3(7.56, 1.7, 0)), Vector3(0.06, 1.0, 1.4), 0, C)
	for k in 8:
		kit.box("dark", Cp.call(Vector3(7.6, 1.3 + k * 0.11, 0)), Vector3(0.04, 0.04, 1.3), 0, C)
	kit.box("metal", Cp.call(Vector3(7.7, 0.78, 0)), Vector3(0.22, 0.32, 2.5), 0, C * Basis(Vector3.RIGHT, 0.08))
	for sz in [-0.8, 0.8]:
		_tube(kit, "glass", Cp.call(Vector3(7.55, 1.4, sz)), Cp.call(Vector3(7.66, 1.4, sz)), 0.14, 0.13, 10)
		kit.pole("metal_dk", Cp.call(Vector3(5.6, 3.0, sz * 1.5)), Cp.call(Vector3(5.6, 2.2, sz * 1.5)), 0.03)
		kit.box("dark", Cp.call(Vector3(5.6, 2.6, sz * 1.52)), Vector3(0.06, 0.5, 0.25), 0, C)
	for sz in [-1.0, 1.0]:
		_tube(kit, "dark", Cp.call(Vector3(6.6, 0.5, sz * 0.95 - 0.15)), Cp.call(Vector3(6.6, 0.5, sz * 0.95 + 0.15)), 0.52, 0.52, 16)
	# the ditch it went into, and soot on the ground round the cab
	kit.box("soil", Cp.call(Vector3(7.2, 0.02, 0.0)), Vector3(3.2, 0.06, 4.0), 0, C)
	for k in 5:
		var a := k * 1.3
		kit.cyl("burnt", Cp.call(Vector3(4.5 + cos(a) * 1.8, 0.0, sin(a) * 2.2)), 1.3 - k * 0.12, 1.3 - k * 0.12, 0.025, 12, 0)
	# the skid marks back up to the road, and the wheel that came off, lying on its side
	for sz in [-0.85, 0.85]:
		for k in 7:
			var x0 := -6.0 - k * 2.6
			kit.box("dark", gnd.call(b * Vector3(x0, 0.015, sz + k * k * 0.035)), Vector3(2.7, 0.012, 0.34), 0, b * Basis(Vector3.UP, -0.03 - k * 0.012))
	var wp: Vector3 = gnd.call(b * Vector3(-9.0, 0.0, 4.4))
	_tube(kit, "dark", wp, wp + Vector3(0, 0.27, 0), 0.52, 0.52, 16)
	kit.cyl("metal", wp + Vector3(0, 0.27, 0), 0.26, 0.2, 0.03, 12, 0)
	# broken glass and bits of trim
	for k in 10:
		var gp := Vector3(6.0 + fmod(k * 1.7, 3.5), 0.02, 2.0 + fmod(k * 0.9, 2.5))
		kit.box("glass" if k % 3 else "metal", b * gp, Vector3(0.12 + fmod(k * 0.05, 0.1), 0.01, 0.08), 0, b * Basis(Vector3.UP, k * 1.1))
	# the drums it was hauling, spilled down the slope on the far side: some standing, most on their sides, one split
	for i in 11:
		var dp := b * Vector3(-3.4 + (i % 5) * 1.05 + sin(i * 2.3) * 0.35, 0, -3.0 - (i / 5) * 1.15 - cos(i * 1.7) * 0.3)
		if i % 4 == 1:
			kit.cyl("rust" if i % 2 else "ochre", dp, 0.3, 0.3, 0.88, 12, 1)
			kit.cyl("metal_dk", dp + Vector3(0, 0.88, 0), 0.31, 0.31, 0.02, 12, 0)
		else:
			var ry := i * 0.9
			var da := dp + Vector3(cos(ry) * -0.44, 0.3, sin(ry) * 0.44)
			var dc := dp + Vector3(cos(ry) * 0.44, 0.3, sin(ry) * -0.44)
			_tube(kit, "rust" if i % 3 else "ochre", da, dc, 0.3, 0.3, 12)
			kit.box("dark", (da + dc) * 0.5 + Vector3(0, 0.29, 0), Vector3(0.2, 0.02, 0.06), 0, Basis(Vector3.UP, ry))
	# the seep: from the gash down the slope (+z), a chain of uneven pools that glow, the ground darkened and dead round
	# them, flecks and droplets at the edges, the green light coming up off it
	var gash: Vector3 = Tp.call(Vector3(-1.2, 0, tr + 0.2))
	var path := [Vector3(0, 0, 0), Vector3(-0.6, 0, 1.5), Vector3(-1.5, 0, 3.0), Vector3(-1.8, 0, 4.8), Vector3(-2.8, 0, 6.2), Vector3(-3.4, 0, 7.6)]
	for i in path.size():
		var c: Vector3 = gash + b * (path[i] as Vector3)
		c.y = 0.0
		c = gnd.call(c)
		var r := 1.25 - i * 0.12
		kit.cyl("stain", c + Vector3(0, -0.01, 0), r * 1.9, r * 1.9, 0.02, 18, 0)
		for k in 3:
			var o := Vector3(cos(i * 2.1 + k * 2.0), 0, sin(i * 2.1 + k * 2.0)) * r * 0.45
			kit.cyl("ooze", c + o + Vector3(0, 0.005 + k * 0.003, 0), r * (0.95 - k * 0.15), r * (0.95 - k * 0.15), 0.012, 18, 0)
		for k in 4:
			var o2 := Vector3(cos(i * 1.3 + k * 1.6), 0, sin(i * 1.3 + k * 1.6)) * r * 1.25
			kit.cyl("ooze", c + o2 + Vector3(0, 0.006, 0), 0.18 + fmod(k * 0.07, 0.12), 0.18 + fmod(k * 0.07, 0.12), 0.01, 10, 0)
	kit.lamps.append([gash + b * Vector3(-1.4, 0.5, 3.2), Color(0.45, 0.9, 0.3), 1.4])
	# dead scrub round the spill
	for k in 7:
		var a := k * 0.9 + 0.3
		var sp: Vector3 = gash + b * Vector3(-2.0 + cos(a) * 4.5, 0, 3.5 + sin(a) * 3.8)
		sp.y = 0.0
		sp = gnd.call(sp)
		for t in 4:
			kit.pole("burnt", sp, sp + Vector3(cos(a + t * 1.6) * 0.4, 0.5 + t * 0.12, sin(a + t * 1.6) * 0.4), 0.025)

# Pump House Three: a concrete pump station, its roof gone at one end, the main coming up through the floor to the
# pump and its red valve wheel, the recorder still punching cards on the wall, pipes out of the back into the ground
static func _pumphouse(kit: Kit, d: Dictionary) -> void:
	var w := 10.0
	var dd := 8.0
	var hw := w * 0.5
	var hd := dd * 0.5
	var h := 3.6
	kit.box("concrete_dk", Vector3(0, -0.3, 0), Vector3(w + 0.6, 0.6, dd + 0.6), 1)
	kit.box("concrete", Vector3(0, 0.06, 0), Vector3(w - 0.3, 0.12, dd - 0.3), 1)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), h, [], 0.4)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd + 0.2), Vector3(-hw, 0, hd - 0.2), h, [[1.0, 2.6, 0.8, 2.0]], 0.4)
	_wall(kit, "concrete", Vector3(hw, 0, -hd + 0.2), Vector3(hw, 0, hd - 0.2), h, [], 0.4)
	_wall(kit, "concrete", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, [[0.0, 2.0, 0.0, 2.5]], 0.4)
	# the roof, fallen in over the west end
	kit.box("concrete", Vector3(1.6, h + 0.2, 0), Vector3(w - 2.8, 0.4, dd + 0.4), 0)
	kit.box("concrete_dk", Vector3(-3.6, 0.6, 1.2), Vector3(2.4, 0.3, 2.8), 1, Basis(Vector3.FORWARD, 0.35))
	kit.box("paint", Vector3(0, 3.0, hd + 0.22), Vector3(3.4, 0.5, 0.04), 0)
	# the main up through the floor, the pump on it, the valve wheel
	kit.cyl("rust", Vector3(3.6, 0, 1.0), 0.45, 0.45, 1.4, 14, 1)
	kit.cyl("metal_dk", Vector3(3.6, 1.4, 1.0), 0.75, 0.6, 1.1, 14, 1)
	kit.cyl("rust", Vector3(3.6, 1.0, -0.5), 0.35, 0.35, 3.0, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("red", Vector3(3.6, 1.0, -2.0), 0.6, 0.6, 0.06, 18, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 4:
		var a := k * PI * 0.25
		kit.box("red", Vector3(3.6, 1.0, -2.0), Vector3(1.15, 0.06, 0.06), 0, Basis(Vector3.BACK, a))
	kit.cyl("rust", Vector3(3.6, 1.0, -2.2), 0.35, 0.35, 1.9, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
	# the recorder on the back wall, lit
	kit.box("metal", Vector3(0.0, 1.1, -hd + 0.45), Vector3(1.6, 1.6, 0.5), 1)
	kit.box("glow", Vector3(-0.3, 1.5, -hd + 0.71), Vector3(0.5, 0.3, 0.02), 0)
	kit.box("paint_white", Vector3(0.4, 1.0, -hd + 0.71), Vector3(0.3, 0.5, 0.02), 0)
	kit.lamps.append([Vector3(0.0, 2.8, -1.0), Color(0.9, 1.0, 0.75), 6.0])
	# drums, the ghouls' nest of rags, the pipes out of the back into the ground
	for i in 4:
		kit.cyl("rust" if i % 2 == 0 else "ochre", Vector3(-3.6 + i * 0.7, 0.12, -hd + 0.7), 0.3, 0.3, 0.9, 10, 1)
	kit.box("hide", Vector3(-1.5, 0.14, 2.0), Vector3(2.0, 0.06, 1.4), 0, Basis(Vector3.UP, 0.3))
	for z in [-1.8, 1.8]:
		kit.cyl("rust", Vector3(hw + 1.2, 0.6, z), 0.3, 0.3, 2.4, 12, 0, Basis(Vector3.BACK, PI * 0.5))
		kit.cyl("rust", Vector3(hw + 2.4, -0.4, z), 0.3, 0.3, 1.2, 12, 0)

# a glasshouse: a frame of steel, glass in it (a few panes gone, a few patched with canvas), a ridged roof of glass,
# beds down both sides of a walk, the door at +z
static func _glasshouse(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 8.0))
	var dd := float(d.get("d", 12.0))
	var hw := w * 0.5
	var hd := dd * 0.5
	var eave := 2.4
	var ridge := 3.6
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 1))
	kit.box("concrete", Vector3(0, 0.08, 0), Vector3(w + 0.3, 0.16, dd + 0.3), 1)
	# (build 47) the floor now clears every hump of ground under it, so where the ground falls away at the door there's
	# a step up to the sill: a slab block half way, from the dirt
	var gd := Game.height(float(d.x), float(d.z) + hd + 0.5) - _ground(d) if d.has("x") else 0.0
	if gd < -0.14:
		var top := 0.16 + gd * 0.5
		kit.box("concrete_dk", Vector3(0, (top + gd - 0.2) * 0.5, hd + 0.5), Vector3(1.8, top - gd + 0.2, 0.55), 1)
	var nx := int(w / 1.5)
	var nz := int(dd / 1.5)
	# the walls: posts, a sill rail, a top rail, a pane between each pair (the door gap in the +z end)
	for side in [[Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), nx], [Vector3(-hw, 0, hd), Vector3(hw, 0, hd), nx],
			[Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), nz], [Vector3(hw, 0, -hd), Vector3(hw, 0, hd), nz]]:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var n: int = side[2]
		var along := (b - a) / n
		var front: bool = a.z > 0.0 and b.z > 0.0
		for i in n + 1:
			kit.box("metal_dk", a + along * i + Vector3(0, eave * 0.5, 0), Vector3(0.08, eave, 0.08), 1)
		for i in n:
			var c := a + along * (i + 0.5)
			var door := front and absf(c.x) < 0.9
			var sz := Vector3(along.length() if absf(along.x) > 0.01 else 0.04, 0.0, along.length() if absf(along.z) > 0.01 else 0.04)
			kit.box("metal_dk", c + Vector3(0, 0.5, 0), Vector3(maxf(sz.x, 0.06), 0.06, maxf(sz.z, 0.06)), 0)
			if door:
				continue
			var r := rng.randf()
			if r < 0.08:
				continue
			kit.box("canvas" if r < 0.2 else "glass", c + Vector3(0, 1.45, 0), Vector3(maxf(sz.x - 0.06, 0.03), 1.8, maxf(sz.z - 0.06, 0.03)), 1)
			kit.box("plank_dk", c + Vector3(0, 0.27, 0), Vector3(maxf(sz.x, 0.08), 0.5, maxf(sz.z, 0.08)), 1)
	# the gables and the roof: two slopes of glass on rafters to a ridge
	var slope := atan2(ridge - eave, hw)
	var rl := sqrt(hw * hw + (ridge - eave) * (ridge - eave))
	for s in [-1.0, 1.0]:
		kit.box("glass", Vector3(s * hw * 0.5, (eave + ridge) * 0.5, 0), Vector3(rl, 0.03, dd), 0, Basis(Vector3.BACK, -s * slope))
		for i in nz + 1:
			kit.box("metal_dk", Vector3(s * hw * 0.5, (eave + ridge) * 0.5 + 0.03, -hd + i * dd / nz), Vector3(rl, 0.06, 0.06), 0, Basis(Vector3.BACK, -s * slope))
	kit.box("metal_dk", Vector3(0, ridge, 0), Vector3(0.1, 0.1, dd), 0)
	for e in [-1.0, 1.0]:
		for i in 4:
			var gx := -hw + (i + 0.5) * hw * 0.5
			var top := eave + (ridge - eave) * (1.0 - absf(gx) / hw)
			kit.box("glass", Vector3(gx, (eave + top) * 0.5, e * hd), Vector3(hw * 0.5 - 0.06, top - eave, 0.03), 0)
	# inside: beds down both sides, greens and a few taller stalks, a walk of planks, a hanging lamp
	# (build 44) each bed's crop its own part, so it can be picked and sown (Gardens)
	for s in [-1.0, 1.0]:
		kit.box("plank_dk", Vector3(s * (hw - 1.0), 0.4, -0.5), Vector3(1.6, 0.5, dd - 2.6), 1)
		kit.box("soil", Vector3(s * (hw - 1.0), 0.66, -0.5), Vector3(1.45, 0.04, dd - 2.8), 0)
		var crop := Kit.new()
		for k in int((dd - 3.0) / 0.5):
			var pz := -hd + 1.6 + k * 0.5
			crop.plant("leaf", Vector3(s * (hw - 1.0) + sin(k * 1.9) * 0.4, 0.0, pz), 0.2 + fmod(k * 0.37, 0.1), 0.22 + fmod(k * 0.53, 0.3), k * 7 + int(s * 3.0))
			if k % 5 == 2:
				crop.pole("log", Vector3(s * (hw - 1.0), 0.0, pz), Vector3(s * (hw - 1.0), 1.04, pz), 0.012)
				for lv in 3:
					crop.plant("leaf", Vector3(s * (hw - 1.0), 0.29 + lv * 0.28, pz), 0.18, 0.16, k * 13 + lv)
		kit.subs.append(["Crop%d" % (0 if s < 0.0 else 1), crop])
	for k in int(dd / 1.2):
		kit.box("plank", Vector3(0, 0.18, -hd + 0.6 + k * 1.2), Vector3(1.1, 0.04, 1.0), 0)
	kit.lamps.append([Vector3(0, eave + 0.4, 0), Color(1.0, 0.9, 0.7), 6.0])

# ---------------------------------------------------------------- build 40: the Spire's fire escape
# ("Fix the spire access to floors.") The stairs inside were a prompt in the lobby corner; easy to miss, and nothing
# to climb. Now there's a steel fire escape up the tower's +x side you walk up: a landing at every storey, a half
# landing between, two lanes so there's headroom, a rail on the outside, doors in at the fourth and tenth floors and
# the roof at the top. (Local: the +x face at x = hw, the storey landings round z = FIRE_DOOR_Z.)
const FIRE_DOOR_Z := 3.6
static func _fire_escape(kit: Kit, hw: float, top: float, openy: Array) -> void:
	var x_in := hw + 0.75
	var x_out := hw + 1.95
	var z_st := [FIRE_DOOR_Z - 1.2, FIRE_DOOR_Z + 1.0]      # the storey landing
	var z_mid := [FIRE_DOOR_Z - 6.0, FIRE_DOOR_Z - 4.6]     # the half landing
	var run: float = z_st[0] - z_mid[1]
	var n := int(round(top / 3.4))
	var lv: Array = []
	for k in n + 1:
		var y := k * 3.4 + 0.16
		for oi in range(0, openy.size(), 2):
			if absf(k * 3.4 - float(openy[oi])) < 0.2:
				y = float(openy[oi]) + 0.16
		lv.append(top + 0.32 if k == n else y)
	lv[0] = 0.12
	# its feet on the ground: a pad and a block under the first landing
	kit.box("concrete_dk", Vector3(hw + 1.35, -1.0, (z_st[0] + z_st[1]) * 0.5), Vector3(2.6, 2.24, z_st[1] - z_st[0] + 0.4), 2)
	for k in n + 1:
		var y: float = lv[k]
		_fe_slab(kit, Vector3(hw + 1.35, y, (z_st[0] + z_st[1]) * 0.5), Vector3(2.5, 0.1, z_st[1] - z_st[0]))
		# the outer rail, and the end rail
		_fe_rail(kit, Vector3(hw + 2.6, y, z_st[0]), Vector3(hw + 2.6, y, z_st[1]))
		_fe_rail(kit, Vector3(hw + 0.1, y, z_st[1]), Vector3(hw + 2.6, y, z_st[1]))
		if k == n:
			break
		var ym: float = (y + float(lv[k + 1])) * 0.5
		_fe_slab(kit, Vector3(hw + 1.35, ym, (z_mid[0] + z_mid[1]) * 0.5), Vector3(2.5, 0.1, z_mid[1] - z_mid[0]))
		_fe_rail(kit, Vector3(hw + 2.6, ym, z_mid[0]), Vector3(hw + 2.6, ym, z_mid[1]))
		_fe_rail(kit, Vector3(hw + 0.1, ym, z_mid[0]), Vector3(hw + 2.6, ym, z_mid[0]))
		# up from the storey landing to the half landing on the inside lane, and on up to the next on the outside
		_fe_flight(kit, x_in, Vector3(0, y, z_st[0]), Vector3(0, ym, z_mid[1]))
		_fe_flight(kit, x_out, Vector3(0, ym, z_mid[1]), Vector3(0, float(lv[k + 1]), z_st[0]))
		_fe_rail(kit, Vector3(hw + 2.6, ym, z_mid[1]), Vector3(hw + 2.6, float(lv[k + 1]), z_st[0]))
	# the brackets that hold it to the wall
	for k in range(0, n + 1, 2):
		kit.box("metal_dk", Vector3(hw + 0.2, float(lv[k]) - 0.35, (z_st[0] + z_st[1]) * 0.5), Vector3(0.3, 0.6, 0.2), 0)

static func _fe_slab(kit: Kit, c: Vector3, s: Vector3) -> void:
	kit.box("metal_dk", c + Vector3(0, -0.05, 0), s, 2)
	for i in int(s.z / 0.25):
		kit.box("metal", c + Vector3(0, 0.005, -s.z * 0.5 + 0.12 + i * 0.25), Vector3(s.x, 0.012, 0.04), 0)

static func _fe_rail(kit: Kit, a: Vector3, b: Vector3) -> void:
	var up := Vector3(0, 1.0, 0)
	kit.pole("metal", a + up, b + up, 0.025)
	kit.pole("metal", a + up * 0.5, b + up * 0.5, 0.015)
	for t in [0.0, 1.0]:
		kit.pole("metal", a.lerp(b, t), a.lerp(b, t) + up, 0.025)
	# (a collider the height of the rail, so the outside edge can't be walked off)
	var m := (a + b) * 0.5 + up * 0.5
	var dv := b - a
	var hl := Vector2(dv.x, dv.z).length()
	if hl > 0.05:
		var yaw := atan2(dv.x, dv.z)
		var pitch := -atan2(dv.y, hl)
		kit.shape(m, Vector3(0.06, 1.0, dv.length()), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch))

# a flight of open steel steps between two landings along z (on lane x): a sloping collider to walk on, treads on it
static func _fe_flight(kit: Kit, x: float, a: Vector3, b: Vector3) -> void:
	var dz := b.z - a.z
	var dy := b.y - a.y
	var L := sqrt(dz * dz + dy * dy)
	var th := atan2(dy, absf(dz)) * (1.0 if dz < 0.0 else -1.0)
	kit.box("metal_dk", Vector3(x, (a.y + b.y) * 0.5 - 0.06, (a.z + b.z) * 0.5), Vector3(1.1, 0.06, L), 2, Basis(Vector3.RIGHT, th))
	var steps := int(round(dy / 0.18))
	for i in steps:
		var t := (i + 0.5) / steps
		kit.box("metal", Vector3(x, lerpf(a.y, b.y, t) + 0.02, lerpf(a.z, b.z, t)), Vector3(1.1, 0.04, absf(dz) / steps + 0.02), 0)
	for s in [-0.56, 0.56]:
		kit.box("metal_dk", Vector3(x + s, (a.y + b.y) * 0.5 + 0.05, (a.z + b.z) * 0.5), Vector3(0.05, 0.22, L), 0, Basis(Vector3.RIGHT, th))

# ---------------------------------------------------------------- build 35: the Spire, a town
# The Highrisers don't just hold a tower: they live round it. Four towers on its square have their ground floors
# opened up as places of business (a gunsmith, a bar, a clinic, a salvage yard), each lit, stocked and kept, with
# someone behind the counter; the square between has stalls, lights strung over it, a fire, benches and a water tank,
# and people about their day. (The towers' sizes and turns are fixed here: the story layer stands people at the
# counters, tools/story/story35.mjs.)
const SPIRE_SHOPS := [
	[397.0, -792.5, 1, 18.0, 16.0, "arms", "SPIRE ARMS"],
	[493.0, -792.5, 3, 18.0, 16.0, "bar", "THE PENTHOUSE"],
	[445.0, -840.0, 0, 20.0, 14.0, "clinic", "DOC SABLE'S"],
	[445.0, -745.0, 2, 20.0, 14.0, "salvage", "SKYLINE SALVAGE"],
]
static func _spire_town(L: Array) -> void:
	for s in SPIRE_SHOPS:
		L.append(R("highrise", s[0], s[1], s[2], {"w": s[3], "d": s[4], "h": 20.4 + float(s[3]), "seed": hash(s[6]) % 1000, "broken": false, "lobby": true,
			"sign": s[6], "role": "", "wear": 0.6}))
		L.append(R("shopfit", s[0], s[1], s[2], {"w": s[3], "d": s[4], "kind": s[5], "wear": 0.5}))
	# the square: stalls along it, a water tank, benches round a fire, strings of lights across, a notice board
	L.append(R("stall", 425.0, -770.0, 1, {"goods": "food"}))
	L.append(R("stall", 465.0, -770.0, 3, {"goods": "cloth"}))
	L.append(R("stall", 425.0, -815.0, 1, {"goods": "scrap"}))
	L.append(R("watertank", 470.0, -815.0, 0, {"wear": 0.6}))
	L.append(R("campfire", 445.0, -768.0, 0, {"s": 0.8}))
	L.append(R("log_seat", 442.6, -766.2, 0, {"yaw": 0.6}))
	L.append(R("log_seat", 447.6, -766.4, 0, {"yaw": -0.6}))
	L.append(R("log_seat", 445.0, -770.8, 0, {"yaw": 0.0}))
	L.append(R("lights", 445.0, -775.0, 0, {"len": 30.0}))
	L.append(R("lights", 420.0, -792.5, 0, {"len": 18.0, "yaw": PI * 0.5}))
	L.append(R("lights", 470.0, -792.5, 0, {"len": 18.0, "yaw": PI * 0.5}))
	L.append(R("board", 455.0, -772.0, 0, {"yaw": PI}))
	for lp in [Vector2(420, -770), Vector2(470, -770), Vector2(420, -816), Vector2(470, -816)]:
		L.append(R("lamp", lp.x, lp.y, 0))
	L.append(R("table", 432.0, -772.0, 0, {"yaw": 0.4}))
	L.append(R("table", 458.0, -812.0, 0, {"yaw": -0.3}))
	L.append(R("sign", 445, -700, 0, {"text": "THE SPIRE\nRENT DUE ON ARRIVAL\nBY ORDER OF THE DUCHESS"}))
	_spire_streets(L)

# ---------------------------------------------------------------- build 37: the Spire's market streets
# ("Make the spire a much more built out city with so many more shops.") The four blocks on the square's corners are
# the market now: three shops on each, their fronts on the streets onto the square, and a tenement tower behind each
# row where the people who keep them live. Each shop has its trade, its sign, its fittings, and its keeper behind the
# counter (tools/story/story37.mjs stands them there, from this same list: x, z, turn, width, depth, room, sign)
const SPIRE_STREETS := [
	[381.0, -756.5, 2, 11.0, 8.0, "shop", "PATCH & THREAD"], [395.0, -756.5, 2, 11.0, 8.0, "snack", "ROOFTOP NOODLES"],
	[409.0, -756.5, 2, 11.0, 8.0, "clinic", "BETTER LIVING CHEMS"], [481.0, -756.5, 2, 11.0, 8.0, "shop", "LAST CHANCE PAWN"],
	[495.0, -756.5, 2, 11.0, 8.0, "shop", "CLEAR SPRING WATER"], [509.0, -756.5, 2, 11.0, 8.0, "workshop", "IRON & BOLT"],
	[381.0, -828.5, 0, 11.0, 8.0, "workshop", "STATIC & SONS"], [395.0, -828.5, 0, 11.0, 8.0, "shop", "SKY BUTCHER"],
	[409.0, -828.5, 0, 11.0, 8.0, "workshop", "THE BOOM ROOM"], [481.0, -828.5, 0, 11.0, 8.0, "bar", "THE CLOUD ROOM"],
	[495.0, -828.5, 0, 11.0, 8.0, "shop", "BRASS & LEAD"], [509.0, -828.5, 0, 11.0, 8.0, "shop", "SPIRE PROVISIONS"],
]
const STREET_TONES := [["tin_teal", "tin"], ["plank", "tin_red"], ["tin", "tin"], ["plank_dk", "tin_red"], ["tin_red", "tin"], ["plank", "tin"]]
static func _spire_streets(L: Array) -> void:
	for i in SPIRE_STREETS.size():
		var s: Array = SPIRE_STREETS[i]
		var tone: Array = STREET_TONES[i % STREET_TONES.size()]
		L.append(R("hall", s[0], s[1], s[2], {"w": s[3], "d": s[4], "role": s[5], "m": tone[0], "roof": tone[1], "sign": s[6], "wear": 0.55}))
	# a tenement behind each row, the alley between, and the street dressed: lamps, lights strung across, stalls
	for bcv in [Vector2(395, -747.5), Vector2(495, -747.5), Vector2(395, -837.5), Vector2(495, -837.5)]:
		var bc: Vector2 = bcv
		var north := bc.y > -792.5
		var tz := bc.y + (11.0 if north else -11.0)
		L.append(R("highrise", bc.x, tz, 0 if north else 2, {"w": 40.0, "d": 12.0, "h": snappedf(17.0 + absf(bc.x - 445.0) * 0.12, 3.4),
			"seed": int(bc.x + bc.y) % 977, "broken": false, "wear": 0.7}))
		var fz := bc.y + (-14.5 if north else 14.5)
		L.append(R("lights", bc.x, fz, 0, {"len": 40.0}))
		for lx in [-20.0, 0.0, 20.0]:
			L.append(R("lamp", bc.x + lx, fz + (-1.5 if north else 1.5), 0))
		L.append(R("stall", bc.x + (24.0 if bc.x < 445 else -24.0), fz, 1 if bc.x < 445 else 3, {"goods": ["food", "cloth", "scrap", "food"][int(absf(bc.x + bc.y)) % 4]}))
		L.append(R("crates", bc.x - 18.0, bc.y + (5.0 if north else -5.0), 0, {"seed": int(bc.x) % 50}))
	L.append(R("sign", 420.0, -760.0, 0, {"text": "MARKET ROW\nCHITS ONLY\nNO CREDIT"}))
	L.append(R("sign", 470.0, -825.0, 2, {"text": "SOUTH MARKET\nTHE DUCHESS TAKES\nHER TENTH"}))

# ---------------------------------------------------------------- build 38: up the Spire
# ("A player home for the spire and a lore friendly building, like a bar, arcade, mechanic, guild, and allow access
# to other floors. Leave little blank space.") Floors four and five of the Spire are gutted to one tall hall, and the
# tenants have built in it as if it were a street: shacks of plank and tin under the bare bulbs. One is a loft for
# sale (yours, if the Climbers' Guild says so), one is the Guild's own hall, one is the Pixel Pit, where the last
# working arcade cabinets in the valley eat chits. A stair climbs from the lobby's corner; another goes on to the roof,
# where the Duchess's gardeners grow greens in planters. East of the Penthouse is Gearhead Garage, west of Spire Arms
# the Tin Chapel and its soup kitchen.
const LIFT_AT := Vector2(8.6, 6.4)      # where you stand at the lift's door, every level (its middle, 1.2 m out)
const SPIRE_HALL_Y0 := 13.6
const SPIRE_HALL_Y1 := 20.4
# (build 39) and floors ten and eleven: the Duchess's own street, higher and better kept
const SPIRE_HALL2_Y0 := 30.6
const SPIRE_HALL2_Y1 := 37.4
# (build 50) and the seventh floor, one storey, between them
const SPIRE_SEV_Y0 := 23.8
const SPIRE_SEV_Y1 := 27.2
# (build 55) every open run of storeys, bottom to top: two and three, the hall, the seventh, the eighth, ten and
# eleven, twelve
static func spire_open() -> Array:
	var runs := [SPIRE_HALL_Y0, SPIRE_HALL_Y1, SPIRE_SEV_Y0, SPIRE_SEV_Y1, SPIRE_HALL2_Y0, SPIRE_HALL2_Y1]
	runs.append_array(SpireFloors.open_runs())
	var pairs := []
	for i in range(0, runs.size(), 2):
		pairs.append([float(runs[i]), float(runs[i + 1])])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for pr in pairs:
		out.append_array(pr)
	return out
static func spire_sev_y() -> float:
	return spire_ground() + SPIRE_SEV_Y0 + 0.16
# the seventh's places in the tower's own frame: the lift's breaker room, the records vault, a terminal, the climbers
const SEV_PTS := {"sv_breaker": Vector2(0.0, -7.6), "sv_survey": Vector2(9.6, -8.2), "sv_term": Vector2(-4.2, 3.4), "sv_climbers": Vector2(-1.8, -1.6)}
const SPIRE_C := Vector2(445.0, -792.5)
# the Spire's ground under its footprint (its floors are measured from it)
static func spire_ground() -> float:
	return _ground({"k": "highrise", "x": SPIRE_C.x, "z": SPIRE_C.y, "r": 2, "w": 24.0, "d": 20.0})
static func spire_hall_y() -> float:
	return spire_ground() + SPIRE_HALL_Y0 + 0.16
static func spire_hall2_y() -> float:
	return spire_ground() + SPIRE_HALL2_Y0 + 0.16
# a point in the Spire's own frame (x across, z deep; it's turned half round) to the world
static func spire_at(lx: float, lz: float) -> Vector2:
	return SPIRE_C - Vector2(lx, lz)
# [local x, local z, w, d, kind, room, sign, roof] of the shacks in the hall
const SPIRE_ROOMS := [
	[-7.0, -5.5, 8.0, 7.0, "shack", "player_home", "", "tin"],
	[5.5, -5.0, 11.0, 8.0, "hall", "office", "CLIMBERS' GUILD", "tin_red"],
	[-7.5, 5.8, 8.0, 6.0, "hall", "arcade", "THE PIXEL PIT", "tin"],
]
# (build 39) the upper hall: the Updraft (the highest bar in the valley), the Stacks (every book the climbers brought
# down), a bunkroom for the Duchess's guards and a radio shack
const SPIRE_ROOMS2 := [
	[-6.5, -5.0, 9.0, 7.0, "hall", "bar", "THE UPDRAFT", "tin_red"],
	[5.5, -5.0, 10.0, 7.0, "hall", "library", "THE STACKS", "tin"],
	[-7.0, 5.6, 8.0, 6.0, "shack", "home", "", "tin"],
	[1.5, 6.2, 5.0, 4.6, "shack", "workshop", "", "tin"],
]
# the open floor between the shacks, both halls: market tables, crates, a barrel, benches, a notice board, a planter
const SPIRE_FLOOR := [["table", 0.0, 1.0, 0.2], ["bench", 0.0, 2.6, 0.0], ["crates", -2.6, 0.2, 0.0], ["kit", 2.8, 0.4, 0.0],
	["board", -1.2, -1.4, PI], ["scrap", 3.0, 2.2, 0.0], ["seat", -1.05, 1.75, 2.3], ["generator", -10.6, 1.2, 0.0]]
# (build 74, from Ian's photo) the hall's school chair stood a metre from the workbench's middle, its legs in the
# bench; it's drawn up clear of it now. (build 108: which had stood it, since the hall was made into rooms, square in the
# only doorway to the north half of both floors: nobody could get in there. It's at the table)
static func _spire_hall(L: Array) -> void:
	var hy := spire_hall_y()
	_spire_rooms(L, SPIRE_ROOMS, hy)
	_spire_rooms(L, SPIRE_ROOMS2, spire_hall2_y())
	for fy in [hy, spire_hall2_y()]:
		for f in SPIRE_FLOOR:
			var fa := spire_at(float(f[1]), float(f[2]))
			var e := {"y": fy, "yaw": float(f[3]), "seed": int(fy) + int(f[1] * 7.0)}
			if f[0] == "kit":
				e["id"] = "k:q_Barrel"
				e["len"] = 0.9
			elif f[0] == "seat":
				e["id"] = "SchoolChair_01"
			L.append(R(f[0], fa.x, fa.y, 0, e))
	_spire_out(L)

static func _spire_rooms(L: Array, rooms: Array, hy: float) -> void:
	for rm in rooms:
		var at := spire_at(float(rm[0]), float(rm[1]))
		var e := {"w": rm[2], "d": rm[3], "role": rm[5], "m": "plank" if rm[5] != "arcade" else "tin_teal", "roof": rm[7], "y": hy, "wear": 0.5}
		if rm[5] == "player_home":
			e["home"] = "spire"
		if String(rm[6]) != "":
			e["sign"] = rm[6]
		# (doors to the middle of the hall: the rooms at the back of the tower are turned round to face it)
		L.append(R(rm[4], at.x, at.y, 2 if float(rm[1]) < 0.0 else 0, e))

static func _spire_out(L: Array) -> void:
	# Gearhead Garage, east of the Penthouse; the Tin Chapel and its kitchen, west of Spire Arms
	L.append(R("garage", 545.0, -792.5, 3, {"w": 18, "d": 14}))
	L.append(R("sign", 532.0, -782.0, 3, {"text": "GEARHEAD GARAGE\nWE FIX WHAT MOVES\nAND SOME THAT DON'T"}))
	# (build 40: "the truck stood through the posts") parked in the lane between the rows of columns, along it
	L.append(R("kit", 545.0, -790.5, 0, {"id": "k:q_Vehicle_Pickup", "len": 5.0, "yaw": 0.0, "inside": true}))
	L.append(R("kit", 543.0, -798.0, 0, {"id": "k:q_Wheels_Stack", "len": 1.4}))
	L.append(R("bench", 552.0, -796.0, 0))
	L.append(R("hall", 345.0, -786.0, 1, {"w": 12, "d": 9, "role": "bar", "m": "tin", "roof": "tin_red", "sign": "TIN CHAPEL KITCHEN", "wear": 0.6}))
	L.append(R("shack", 345.0, -802.0, 1, {"w": 8, "d": 7, "role": "home", "m": "plank", "roof": "tin", "wear": 0.6}))
	L.append(R("campfire", 357.0, -794.0, 0, {"s": 0.7}))
	for k in 3:
		L.append(R("log_seat", 357.0 + cos(k * 2.1) * 2.6, -794.0 + sin(k * 2.1) * 2.6, 0, {"yaw": k * 2.1 + PI * 0.5}))
	L.append(R("table", 359.0, -789.0, 0, {"yaw": 0.2}))
	L.append(R("sign", 362.0, -780.0, 1, {"text": "TIN CHAPEL\nSOUP AT NOON\nNO GUNS AT TABLE"}))

# the ground floor of a tower fitted out as a place of business (local: origin on the floor at the middle, the
# street door at +z)
static func _shopfit(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 18))
	var dd := float(d.get("d", 16))
	var hw := w * 0.5 - 0.4
	var hd := dd * 0.5 - 0.4
	var kind := String(d.get("kind", "arms"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind + "fit")
	var cz := -hd + 2.6        # the counter, across the back third
	var fl := 0.12
	# a rug of boards on the concrete where people stand, so the place is a room and not a car park
	kit.box("plank_dk", Vector3(0, fl + 0.01, 0.5), Vector3(w - 2.5, 0.02, dd - 4.0), 0)
	# the counter: a run of crates and doors under a plank top
	kit.box("plank_dk", Vector3(0, fl + 0.5, cz), Vector3(5.6, 1.0, 0.7), 2)
	kit.box("plank", Vector3(0, fl + 1.03, cz), Vector3(5.8, 0.06, 0.82), 0)
	kit.box("tin_red" if kind == "bar" else "tin", Vector3(0, fl + 0.5, cz + 0.36), Vector3(5.5, 0.9, 0.03), 0)
	# shelves along the back wall behind the counter
	var shelf_x := [-4.0, 0.0, 4.0]
	for sx in shelf_x:
		for ux in [-0.8, 0.8]:
			kit.box("plank_dk", Vector3(sx + ux, fl + 1.1, -hd + 0.25), Vector3(0.06, 2.2, 0.4), 0)
		for k in 4:
			kit.box("plank", Vector3(sx, fl + 0.3 + k * 0.55, -hd + 0.25), Vector3(1.66, 0.04, 0.4), 0)
		kit.solid_box(AABB(Vector3(sx - 0.85, 0, -hd + 0.05), Vector3(1.7, 2.3, 0.45)))
	# what's on the shelves and the counter, by trade
	var goods: Array = {"arms": ["ammo_9", "ammo_rifle", "shells", "ammo_44", "cell", "frag", "scrap_metal", "gears"],
		"bar": ["rotgut", "moonshine", "sun_pop", "k_fizz", "rotgut", "purified_water", "glowshine", "lucky_sour"],
		"clinic": ["stimpak", "radaway", "rad_tabs", "painkiller", "med_herbs", "purified_water", "super_stim", "rad_tabs"],
		"salvage": ["scrap_metal", "copper_wire", "gears", "circuit", "duct_tape", "fuel_can", "scrap_metal", "bobby_pin"]}[kind]
	for sx in shelf_x:
		for k in 4:
			var n := 2 + rng.randi() % 3
			for i in n:
				kit.item(goods[rng.randi() % goods.size()], Vector3(sx - 0.6 + i * (1.2 / maxf(1, n - 1)) + rng.randf_range(-0.05, 0.05), fl + 0.32 + k * 0.55, -hd + 0.25 + rng.randf_range(-0.06, 0.06)), rng.randf_range(-0.5, 0.5))
	for i in 3:
		kit.item(goods[rng.randi() % goods.size()], Vector3(-2.0 + i * 1.8 + rng.randf_range(-0.2, 0.2), fl + 1.06, cz + rng.randf_range(-0.15, 0.15)), rng.randf() * TAU)
	# lit: two lamps over the floor, one over the counter
	var warm := Color(1.0, 0.76, 0.48)
	for lp in [Vector3(-hw * 0.5, 3.4, 1.0), Vector3(hw * 0.5, 3.4, 1.0), Vector3(0, 3.3, cz)]:
		kit.lamps.append([lp, warm, 7.5])
		kit.pole("metal", lp + Vector3(0, 0.5, 0), lp + Vector3(0, 0.12, 0), 0.008)
		kit.cyl("metal_dk", lp + Vector3(0, -0.02, 0), 0.18, 0.05, 0.14, 10, 0)
		kit.box("warm", lp + Vector3(0, -0.05, 0), Vector3(0.1, 0.08, 0.1), 0)
	match kind:
		"bar":
			# tables with stools round them, a dartboard's worth of nonsense on the wall, a piano made of a crate
			for tp in [Vector2(-hw * 0.5, 2.0), Vector2(hw * 0.5, 2.0), Vector2(0.0, hd - 2.0)]:
				kit.cyl("plank_dk", Vector3(tp.x, fl, tp.y), 0.08, 0.08, 0.72, 8, 0)
				kit.cyl("plank", Vector3(tp.x, fl + 0.72, tp.y), 0.55, 0.55, 0.05, 14, 0)
				kit.solid_box(AABB(Vector3(tp.x - 0.55, 0, tp.y - 0.55), Vector3(1.1, 0.8, 1.1)))
				for a in 3:
					var ang := a * TAU / 3.0 + rng.randf() * 0.5
					var sp: Vector2 = tp + Vector2(cos(ang), sin(ang)) * 0.95
					kit.cyl("metal_dk", Vector3(sp.x, fl, sp.y), 0.03, 0.03, 0.6, 6, 0)
					kit.cyl("plank_dk", Vector3(sp.x, fl + 0.6, sp.y), 0.19, 0.19, 0.06, 10, 0)
				kit.item(["rotgut", "sun_pop", "moonshine"][rng.randi() % 3], Vector3(tp.x + 0.15, fl + 0.745, tp.y - 0.1), rng.randf() * TAU)
			for i in 5:
				var bx := -1.6 + i * 0.8
				kit.cyl("metal_dk", Vector3(bx, fl, cz + 0.85), 0.03, 0.03, 0.75, 6, 0)
				kit.cyl("plank_dk", Vector3(bx, fl + 0.75, cz + 0.85), 0.18, 0.18, 0.06, 10, 0)
			kit.lamps.append([Vector3(0, 2.6, cz - 0.6), Color(1.0, 0.35, 0.25), 4.0])
		"clinic":
			# cots along one wall behind a sheet on a wire, a cabinet, a basin
			for i in 3:
				var bz := -1.0 + i * 2.2
				kit.box("metal", Vector3(-hw + 1.0, fl + 0.3, bz), Vector3(0.8, 0.06, 1.9), 2)
				for c in [Vector2(-0.36, -0.9), Vector2(0.36, -0.9), Vector2(-0.36, 0.9), Vector2(0.36, 0.9)]:
					kit.box("metal", Vector3(-hw + 1.0 + c.x, fl + 0.15, bz + c.y), Vector3(0.05, 0.3, 0.05), 0)
				kit.box("canvas", Vector3(-hw + 1.0, fl + 0.4, bz), Vector3(0.72, 0.14, 1.8), 0)
			kit.pole("metal", Vector3(-hw + 1.9, fl + 2.0, -2.2), Vector3(-hw + 1.9, fl + 2.0, 4.0), 0.008)
			kit.box("canvas", Vector3(-hw + 1.9, fl + 1.2, 0.9), Vector3(0.02, 1.6, 6.0), 0)
			kit.box("paint_white", Vector3(hw - 0.4, fl + 0.9, 0.0), Vector3(0.6, 1.8, 1.2), 1)
			kit.box("cloth_red", Vector3(hw - 0.08, fl + 1.5, 0.0), Vector3(0.02, 0.4, 0.12), 0)
			kit.box("cloth_red", Vector3(hw - 0.08, fl + 1.5, 0.0), Vector3(0.02, 0.12, 0.4), 0)
		"salvage":
			# heaps of it, sorted after a fashion, and a bench to strip it on
			kit.heap.clear()
			for hp in [Vector2(-hw * 0.55, 2.2), Vector2(hw * 0.55, 2.2)]:
				for i in 8:
					var sz := Vector3(rng.randf_range(0.4, 1.2), rng.randf_range(0.03, 0.25), rng.randf_range(0.3, 0.9))
					kit.pile(["tin", "metal", "tin_red", "metal_dk"][i % 4], hp + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9)), fl, sz, rng.randf() * TAU, rng.randf_range(-0.1, 0.1), 0)
				kit.solid_box(AABB(Vector3(hp.x - 1.4, 0, hp.y - 1.4), Vector3(2.8, 0.8, 2.8)))
			kit.box("plank_dk", Vector3(0, fl + 0.85, hd - 2.0), Vector3(2.4, 0.08, 0.9), 2)
			for c in [Vector2(-1.1, -0.38), Vector2(1.1, -0.38), Vector2(-1.1, 0.38), Vector2(1.1, 0.38)]:
				kit.box("metal_dk", Vector3(c.x, fl + 0.42, hd - 2.0 + c.y), Vector3(0.06, 0.84, 0.06), 0)
			for i in 3:
				kit.item(["gears", "circuit", "copper_wire"][i], Vector3(-0.7 + i * 0.7, fl + 0.89, hd - 2.0), rng.randf() * TAU)
		_:
			# a rack of long guns on the side wall, crates of rounds stacked by it
			kit.box("plank_dk", Vector3(-hw + 0.1, fl + 1.3, 0.5), Vector3(0.06, 1.4, 3.0), 0)
			kit.box("plank", Vector3(-hw + 0.25, fl + 0.5, 0.5), Vector3(0.3, 0.08, 3.0), 0)
			kit.box("plank", Vector3(-hw + 0.25, fl + 1.7, 0.5), Vector3(0.3, 0.06, 3.0), 0)
			for i in 3:
				kit.box("army_dk", Vector3(hw - 0.6, fl + 0.25 + i * 0.5, 1.0 + (i % 2) * 0.1), Vector3(0.7, 0.48, 0.5), 1 if i == 0 else 0)

static func _rubble(kit: Kit, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 3)) * 31 + 7
	var w := float(d.get("w", 24))
	var dd := float(d.get("d", 20))
	# (build 35) slabs of floor and wall down in heaps, each lying on the ground or on the slabs under it, and
	# each solid (you climbed into the middle of these): the heaps are walked over, not through
	kit.heap.clear()
	var slabs: Array = []
	for i in 26:
		slabs.append(Vector3(rng.randf_range(1.0, 4.0), rng.randf_range(0.3, 1.2), rng.randf_range(0.8, 3.0)))
	slabs.sort_custom(func(a, b): return a.x * a.z > b.x * b.z)
	for i in slabs.size():
		var p := Vector2(rng.randf_range(-w * 0.42, w * 0.42), rng.randf_range(-dd * 0.42, dd * 0.42))
		kit.pile("concrete" if i % 3 else "concrete_dk", p, _lifty(d, Vector3(p.x, 0, p.y)), slabs[i], rng.randf() * TAU, rng.randf_range(-0.15, 0.15), 2)
	for i in 3:
		var x := rng.randf_range(-w * 0.3, w * 0.3)
		var hh := rng.randf_range(4.0, 9.0)
		kit.box("facade", Vector3(x, hh * 0.5, rng.randf_range(-dd * 0.3, dd * 0.3)), Vector3(rng.randf_range(3.0, 7.0), hh, 0.4), 1)
	for i in 8:
		kit.pole("metal", Vector3(rng.randf_range(-w * 0.4, w * 0.4), 0.4, rng.randf_range(-dd * 0.4, dd * 0.4)), Vector3(rng.randf_range(-w * 0.4, w * 0.4), rng.randf_range(1.5, 3.5), rng.randf_range(-dd * 0.4, dd * 0.4)), 0.025)

# ---------------------------------------------------------------- Starfall (build 17, remade in 19)
# A saucer some 17 m across, come down at a shallow angle out of the east and dug in on its leading (west) edge: a
# berm of earth shoved up in front of it, the upper hull stepped up to a cracked green-lit dome, a band of ports round
# the rim (most dark, three still lit), a landing leg torn off and lying in the scar, and hull plating strewn back
# along the furrow. Every loose piece sits on the ground where it lies (the site's own ground, not one flat level).

# how far the ground at a point of the site (local x, z) is above or below the site's origin
# ---------------------------------------------------------------- build 19: the towns' clutter
# Sandbag walls at the guard posts, washing lines, crate stacks, water tanks, tables, scrap heaps and lamp posts: the
# lived-in detail the settlements were short of. Each piece follows the ground under it, part by part.
static func _dress(L: Array) -> void:
	# Camp of the Door: the vault folk's camp in front of Haven 12
	L.append(R("sandbags", -5.5, 190.5, 0, {"len": 5.0, "yaw": 0.15}))
	L.append(R("sandbags", 5.5, 190.5, 0, {"len": 5.0, "yaw": -0.15}))
	L.append(R("lamp", -2.4, 189.6, 0))
	L.append(R("lamp", 2.4, 189.6, 0))
	L.append(R("washline", 0.0, 210.0, 0))
	L.append(R("crates", -12.5, 206.5, 0, {"seed": 1}))
	L.append(R("crates", 12.5, 203.0, 0, {"seed": 2}))
	L.append(R("watertank", 13.5, 209.5, 0))
	L.append(R("table", -7.0, 201.5, 0, {"yaw": 0.3}))
	L.append(R("scrap", -14.5, 199.5, 0, {"seed": 3}))
	L.append(R("kit", -12.4, 211.8, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("kit", 15.5, 193.5, 0, {"id": "k:g_gravestone-cross", "len": 0.9, "yaw": PI}))
	L.append(R("kit", 17.0, 194.0, 0, {"id": "k:g_gravestone-round", "len": 0.9, "yaw": PI + 0.2}))
	L.append(R("kit", 9.5, 212.0, 0, {"id": "k:s_box-large", "len": 1.0, "yaw": 0.4}))
	# build 20: a cook pot over the fire, a tarp over the stores, the generator and its aerial, the notice board,
	# lights strung over the middle of the camp, a garden plot, more seats round the fire, water drums by the tank
	L.append(R("tripod", 0.0, 203.0, 0))
	L.append(R("log_seat", 0.4, 206.4, 0, {"yaw": 0.1}))
	L.append(R("log_seat", -0.6, 199.8, 0, {"yaw": -0.15}))
	L.append(R("tarp", -15.5, 215.0, 0, {"yaw": 0.3}))
	L.append(R("crates", -15.6, 215.4, 0, {"seed": 20}))
	L.append(R("generator", 15.5, 213.5, 0, {"yaw": -0.4}))
	L.append(R("antenna", 17.5, 211.5, 0))
	L.append(R("board", 5.0, 215.0, 0, {"yaw": 0.0}))
	L.append(R("lights", 0.0, 199.6, 0, {"len": 10.0}))
	L.append(R("garden", -17.5, 207.5, 0, {"w": 3.2, "d": 2.2, "yaw": 0.2}))
	L.append(R("kit", 15.3, 207.6, 0, {"id": "k:q_Barrel", "len": 0.85, "yaw": 0.5}))
	L.append(R("kit", 15.9, 211.0, 0, {"id": "k:s_barrel-open", "len": 0.85}))
	L.append(R("kit", -5.5, 211.5, 0, {"id": "k:q_Pallet_Broken", "len": 1.3, "yaw": 1.0}))
	L.append(R("kit", 11.0, 192.0, 0, {"id": "k:q_TrashBag_2", "len": 1.0}))
	L.append(R("kit", -11.0, 193.0, 0, {"id": "k:q_Wheels_Stack", "len": 1.1}))
	# Dustwell: posts on the north-west and south-east roads, a well-side market table
	L.append(R("sandbags", -99.8, 73.2, 0, {"len": 4.0, "yaw": 0.38}))
	L.append(R("lamp", -105.9, 75.6, 0))
	L.append(R("sandbags", -81.2, 112.4, 0, {"len": 4.0, "yaw": 0.51}))
	L.append(R("crates", -87.0, 101.0, 0, {"seed": 4}))
	L.append(R("table", -103.5, 110.0, 0, {"yaw": 0.6}))
	L.append(R("washline", -111.0, 89.0, 0, {"yaw": 0.2}))
	L.append(R("scrap", -73.0, 98.0, 0, {"seed": 5}))
	# Cinder Gap: the gate's sandbags, crates behind Pike's, a washing line behind the homes, lamps on the street
	L.append(R("sandbags", 774.0, -44.0, 0, {"len": 4.0, "yaw": PI * 0.5}))
	L.append(R("sandbags", 774.0, -37.5, 0, {"len": 3.0, "yaw": PI * 0.5}))
	L.append(R("crates", 806.5, -60.5, 0, {"seed": 6}))
	L.append(R("washline", 789.0, -20.5, 0))
	L.append(R("lamp", 795.0, -49.0, 0))
	L.append(R("lamp", 825.0, -49.0, 0))
	L.append(R("lamp", 845.0, -49.0, 0))
	L.append(R("table", 818.0, -45.0, 0, {"yaw": 0.0}))
	L.append(R("watertank", 845.5, -19.5, 0))
	L.append(R("scrap", 862.0, -40.0, 0, {"seed": 7}))
	# Lantern Row
	L.append(R("crates", 596.5, 98.0, 0, {"seed": 8}))
	L.append(R("washline", 580.0, 142.0, 0))
	L.append(R("table", 609.5, 125.5, 0, {"yaw": 0.2}))
	L.append(R("scrap", 640.0, 135.0, 0, {"seed": 9}))
	# Stillwater: nets and washing by the water, the co-op's stock, lamps along the shore path
	L.append(R("washline", -70.0, -745.0, 0, {"yaw": 1.2}))
	L.append(R("crates", -58.5, -780.5, 0, {"seed": 10}))
	L.append(R("table", -60.0, -751.0, 0, {"yaw": 0.4}))
	L.append(R("lamp", -70.0, -735.0, 0))
	L.append(R("lamp", -50.0, -740.0, 0))
	L.append(R("sandbags", -101.0, -679.0, 0, {"len": 3.0, "yaw": 0.1}))
	L.append(R("watertank", -20.0, -766.0, 0))
	# the Ashborn: meat racks have their tables, the gate its log wall
	L.append(R("table", 1302.0, -321.0, 0, {"yaw": 0.9}))
	L.append(R("crates", 1322.0, -349.0, 0, {"seed": 11}))
	# the Garage market and the Children's camp
	L.append(R("crates", 290.0, -712.0, 0, {"seed": 12}))
	L.append(R("scrap", 283.0, -695.0, 0, {"seed": 13}))
	L.append(R("table", 300.0, -699.0, 0, {"yaw": 0.0}))
	L.append(R("washline", 1140.0, -620.0, 0, {"yaw": 0.3}))
	L.append(R("crates", 1168.0, -612.0, 0, {"seed": 14}))

# the ground under a point of a piece, against the ground at its middle (turning with the piece)
static func _lifty(d: Dictionary, p: Vector3) -> float:
	# (build 40) something standing on a floor (the Spire's halls, under the ground) stands on that floor, all of it:
	# its legs, posts and steps went on down to the street, forty metres, a "plank" across the Spire square
	if d.has("y"):
		return 0.0
	var w: Vector3 = Basis(Vector3.UP, float(d.get("yaw", 0.0)) + int(d.r) * PI * 0.5) * p
	return Game.height(float(d.x) + w.x, float(d.z) + w.z) - _ground(d)

static func _water_tank_on(kit: Kit, at: Vector3) -> void:
	for lx in [-0.8, 0.8]:
		for lz in [-0.8, 0.8]:
			kit.box("metal", at + Vector3(lx, 0.8, lz), Vector3(0.1, 1.6, 0.1), 0)
	kit.cyl("tin", at + Vector3(0, 1.6, 0), 1.1, 1.1, 1.8, 12, 0)
	kit.cone("tin", at + Vector3(0, 3.4, 0), 1.15, 0.5, 12)

static func _sandbags(kit: Kit, d: Dictionary) -> void:
	var l := float(d.get("len", 4.0))
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var n := maxi(2, int(l / 0.6))
	for layer in 3:
		var m := n - (layer % 2)
		for i in m:
			var x := (i - (m - 1) * 0.5) * (l / n)
			var y := _lifty(d, Vector3(x, 0, 0)) + 0.12 + layer * 0.22
			kit.box("canvas" if (i + layer) % 3 else "hide", b * Vector3(x, y, 0), Vector3(l / n * 0.96, 0.24, 0.44 - layer * 0.04), 0, b * Basis(Vector3.UP, sin(i * 3.1 + layer) * 0.08))
	if not kit.solids_only:
		var bs := BoxShape3D.new()
		bs.size = Vector3(l, 0.8, 0.46)
		kit.cols.append([bs, Transform3D(b, Vector3(0, _lifty(d, Vector3.ZERO) + 0.4, 0))])

static func _washline(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var tops: Array = []
	for sx in [-2.6, 2.6]:
		var g := _lifty(d, Vector3(sx, 0, 0))
		kit.cyl("log", b * Vector3(sx, g - 0.2, 0), 0.05, 0.04, 2.3, 5, 0)
		tops.append(b * Vector3(sx, g + 2.0, 0))
	kit.pole("dark", tops[0], tops[1], 0.008)
	var cloth := ["canvas", "canvas_red", "mattress", "canvas_green", "hide"]
	for i in 5:
		var t := 0.12 + i * 0.19
		var at: Vector3 = (tops[0] as Vector3).lerp(tops[1], t)
		var sag := sin(t * PI) * 0.12
		var hh := 0.55 + fmod(i * 0.37, 0.35)
		var ww := 0.45 + fmod(i * 0.29, 0.3)
		# (build 110) it hangs: pegged at its corners, sagging between them, in folds that widen to the hem
		var top := at + Vector3(0, -sag * 0.4 - 0.02, 0)
		var nx := 9
		var m: String = cloth[i % cloth.size()]
		var pt := func(u: float, v: float) -> Vector3:
			var fold := sin(u * 13.0 + i * 2.1) * (0.012 + 0.035 * v) + sin(u * 5.0 + i) * 0.03 * v
			var droop := 0.05 * sin(u * PI) * (1.0 - v * 0.4) + 0.02 * sin(u * 9.0 + i * 1.3) * v
			return top + b * Vector3((u - 0.5) * ww * (1.0 - 0.06 * v), -v * hh - droop, fold + 0.1 * v * v * sin(i * 1.7))
		for q in nx:
			for w in 4:
				var p00: Vector3 = pt.call(float(q) / nx, w / 4.0)
				var p10: Vector3 = pt.call(float(q + 1) / nx, w / 4.0)
				var p01: Vector3 = pt.call(float(q) / nx, (w + 1) / 4.0)
				var p11: Vector3 = pt.call(float(q + 1) / nx, (w + 1) / 4.0)
				kit.tri2(m, p00, p10, p11)
				kit.tri2(m, p00, p11, p01)
		for s: float in [0.02, 0.98]:
			kit.box("plank", pt.call(s, 0.0) + Vector3(0, 0.015, 0), Vector3(0.014, 0.07, 0.02), 0, b)

static func _crates(kit: Kit, d: Dictionary) -> void:
	var sd := int(d.get("seed", 0))
	var g := _lifty(d, Vector3.ZERO)
	var lo := minf(g, minf(_lifty(d, Vector3(0.9, 0, 0)), _lifty(d, Vector3(-0.9, 0, 0))))
	kit.box("plank", Vector3(-0.47, lo + 0.45, 0), Vector3(0.9, 0.9 + (g - lo) * 2.0, 0.9), 1)
	kit.box("plank_dk", Vector3(0.47, lo + 0.4, 0.05), Vector3(0.8, 0.8 + (g - lo) * 2.0, 0.8), 1, Basis(Vector3.UP, 0.12 * (sd % 3 - 1)))
	if sd % 2 == 0:
		kit.box("plank", Vector3(-0.3, lo + 0.9 + (g - lo) + 0.32, 0.0), Vector3(0.64, 0.64, 0.64), 0, Basis(Vector3.UP, 0.4))
	else:
		kit.box("tin_teal", Vector3(0.0, lo + 0.9 + (g - lo) + 0.2, 0.1), Vector3(0.9, 0.4, 0.55), 0, Basis(Vector3.UP, -0.25))
	for i in 2:
		kit.box("dark", Vector3(-0.47 + i * 0.94, lo + 0.45, 0.455), Vector3(0.7, 0.05, 0.01), 0)

static func _watertank(kit: Kit, d: Dictionary) -> void:
	for p in [Vector3(-0.6, 0, -0.6), Vector3(0.6, 0, -0.6), Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, 0.6)]:
		var g := _lifty(d, p)
		kit.box("log", Vector3(p.x, g * 0.5 + 0.6 - 0.05, p.z), Vector3(0.12, 1.3 - g, 0.12), 0)
	kit.box("plank", Vector3(0, 1.22, 0), Vector3(1.5, 0.1, 1.5), 0)
	kit.cyl("tin_teal", Vector3(0, 1.27, 0), 0.72, 0.72, 1.5, 14, 0)
	kit.cyl("tin", Vector3(0, 2.77, 0), 0.74, 0.2, 0.18, 14, 0)
	kit.cyl("metal", Vector3(0.55, 1.45, 0.45), 0.05, 0.05, 0.3, 6, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.box("tin", Vector3(0.6, 0.05 + _lifty(d, Vector3(0.6, 0, 0.9)), 0.9), Vector3(0.36, 0.1, 0.36), 0)
	kit.solid_box(AABB(Vector3(-0.75, 0, -0.75), Vector3(1.5, 2.9, 1.5)))

static func _table(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	for p in [Vector3(-0.72, 0, -0.33), Vector3(0.72, 0, -0.33), Vector3(-0.72, 0, 0.33), Vector3(0.72, 0, 0.33)]:
		var g := _lifty(d, b * p)
		kit.box("plank_dk", b * Vector3(p.x, (g + 0.76) * 0.5, p.z), Vector3(0.07, 0.76 - g, 0.07), 0, b)
	kit.box("plank", b * Vector3(0, 0.78, 0), Vector3(1.7, 0.05, 0.8), 0, b)
	# (build 35) what's left on it: a tin, a bottle, a box of rounds, a roll of tape (they were three bare cubes)
	var tr := RandomNumberGenerator.new()
	tr.seed = hash(str(d.get("x", 0)) + str(d.get("z", 0)) + "table")
	var things := ["cram", "rotgut", "ammo_9", "duct_tape", "stew", "dirty_water", "jerky", "sun_pop", "scrap_metal", "gears"]
	for i in 3:
		kit.item(things[tr.randi() % things.size()], b * Vector3(-0.5 + i * 0.45, 0.805, 0.1 - i * 0.08), float(d.get("yaw", 0.0)) + tr.randf_range(-0.6, 0.6))
	for sx in [-1.0, 1.0]:
		var g := _lifty(d, b * Vector3(0, 0, sx * 0.75))
		kit.box("plank", b * Vector3(0, g + 0.22, sx * 0.75), Vector3(0.45, 0.44, 0.4), 0, b)
	if not kit.solids_only:
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.7, 0.8, 0.8)
		kit.cols.append([bs, Transform3D(b, Vector3(0, 0.4, 0))])

# (build 35: the sheets and boards lay through one another; now each one lies on the ground or on what's under it)
static func _scrap(kit: Kit, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + int(d.get("seed", 0))
	kit.heap.clear()
	# the biggest pieces first, at the bottom, the smaller thrown on top
	var pieces: Array = []
	for i in 9:
		var plank := i % 5 == 4
		pieces.append(Vector3(rng.randf_range(0.6, 1.7), rng.randf_range(0.05, 0.09) if plank else rng.randf_range(0.02, 0.04), rng.randf_range(0.15, 0.3) if plank else rng.randf_range(0.5, 1.1)))
	pieces.sort_custom(func(a, b): return a.x * a.z > b.x * b.z)
	for i in pieces.size():
		# a heap is low and spread: a piece goes where it won't stack higher than knee height
		var best := Vector2.ZERO
		var best_h := 1e9
		for t in 5:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.1, 1.4)
			var p := Vector2(cos(a) * r, sin(a) * r)
			var hh := 0.0
			for o in kit.heap:
				if Furnish.obb_hit([p, Vector2(pieces[i].x, pieces[i].z) * 0.5, 0.0, -1000.0, 1000.0], [o[0], o[1], o[2], -1000.0, 1000.0]):
					hh = maxf(hh, float(o[4]))
			if hh < best_h:
				best_h = hh
				best = p
		var g := _lifty(d, Vector3(best.x, 0, best.y))
		var mat: String = ["tin", "tin_red", "metal", "tin_teal", "plank_dk"][i % 5]
		kit.pile(mat, best, g, pieces[i], rng.randf() * TAU, rng.randf_range(-0.1, 0.1), 0)
	# a tyre lying flat at the edge, on whatever's there
	var tp := Vector2(1.45, 0.5)
	var tg := kit.rest_at(tp, Vector2(0.36, 0.36), 0.0, _lifty(d, Vector3(tp.x, 0, tp.y)))
	kit.cyl("dark", Vector3(tp.x, tg, tp.y), 0.36, 0.36, 0.2, 14, 0)
	kit.cyl("burnt", Vector3(tp.x, tg + 0.005, tp.y), 0.2, 0.2, 0.2, 10, 0)
	# (build 53: "Spire level 10 can't walk over scrap") a knee-high block round it stopped you dead; it's sheets and
	# planks lying flat, so you walk over it: a low step of a collider under your feet, no wall
	kit.shape(Vector3(0, 0.08, 0), Vector3(2.4, 0.16, 2.4))

static func _lamp(kit: Kit, d: Dictionary) -> void:
	kit.cyl("log", Vector3(0, -0.3, 0), 0.07, 0.06, 3.6, 6, 0)
	kit.box("log", Vector3(0.3, 3.15, 0), Vector3(0.7, 0.07, 0.07), 0)
	kit.box("metal", Vector3(0.58, 2.9, 0), Vector3(0.2, 0.3, 0.2), 0)
	kit.box("warm", Vector3(0.58, 2.88, 0), Vector3(0.14, 0.2, 0.21), 0)
	kit.box("warm", Vector3(0.58, 2.88, 0), Vector3(0.21, 0.2, 0.14), 0)

# ---------------------------------------------------------------- build 20: three new places on the empty stretches
static func _ruins20(L: Array) -> void:
	# Wayside 9: a fuel stop on the old north-east highway, the canopy still up, the store gutted, raiders living in it
	L.append(R("canopy", 900, -604, 0, {"w": 12.0, "d": 7.0}))
	for px in [-3.0, 0.0, 3.0]:
		L.append(R("pump", 900 + px, -604, 0))
	L.append(R("ruin", 900, -590, 0, {"w": 12, "d": 8, "seed": 41}))
	L.append(R("shack", 915, -591, 3, {"w": 6, "d": 5, "role": "workshop", "m": "tin", "roof": "tin_red", "sign": "SERVICE"}))
	L.append(R("kit", 893, -612, 0, {"id": "k:q_Vehicle_Pickup", "len": 5.0, "yaw": 0.3, "burnt": true}))
	L.append(R("kit", 908, -613, 0, {"id": "k:q_Vehicle_Sports", "len": 4.6, "yaw": 2.0, "burnt": true}))
	L.append(R("kit", 887, -598, 0, {"id": "k:q_Container_Red", "len": 6.0, "yaw": 1.57}))
	L.append(R("sandbags", 896, -618, 0, {"len": 4.0, "yaw": 0.1}))
	L.append(R("sandbags", 905, -618.5, 0, {"len": 3.0, "yaw": -0.2}))
	L.append(R("campfire", 902.0, -594.0, 0, {"s": 0.6}))
	L.append(R("crates", 896.0, -594.5, 0, {"seed": 30}))
	L.append(R("scrap", 915.0, -604.0, 0, {"seed": 31}))
	L.append(R("kit", 897, -606.5, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("chest", 898.0, -588.0, 0, {"id": "ws_stash", "tier": "uncommon"}))
	L.append(R("sign", 900, -628, 0, {"text": "WAYSIDE 9\nFUEL  FOOD  REPAIRS\nCLOSED"}))
	# Holloway Farm: a burnt farmhouse, the barn still standing, the windmill, the fields fenced and gone to weeds
	L.append(R("ruin", -306, -598, 0, {"w": 10, "d": 8, "seed": 52}))
	L.append(R("cabin", -288, -606, 3, {"w": 8, "d": 6}))
	L.append(R("windmill", -312, -615, 0))
	L.append(R("fence", -300, -582, 0, {"len": 18.0}))
	L.append(R("fence", -291, -590, 1, {"len": 14.0}))
	L.append(R("garden", -296, -588, 0, {"w": 6.0, "d": 4.0, "yaw": 0.0}))
	L.append(R("garden", -306, -587, 0, {"w": 5.0, "d": 3.0, "yaw": 0.1}))
	L.append(R("watertank", -313, -605, 0))
	L.append(R("kit", -296, -612, 0, {"id": "k:q_Vehicle_Truck", "len": 6.0, "yaw": 0.9, "burnt": true}))
	L.append(R("kit", -310, -592, 0, {"id": "k:g_debris-wood", "len": 2.2, "yaw": 0.4}))
	L.append(R("kit", -284, -598, 0, {"id": "k:g_grave", "len": 1.4, "yaw": 1.57}))
	L.append(R("kit", -283, -596, 0, {"id": "k:g_gravestone-broken", "len": 0.9, "yaw": 1.57}))
	L.append(R("chest", -290.0, -607.5, 0, {"id": "hf_cellar", "tier": "common"}))
	L.append(R("sign", -300, -575, 0, {"text": "HOLLOWAY FARM\nEGGS  MILK  HONEY\nNO TRESPASSERS"}))
	# Relay Station K: a signals post on a rise in the Ashwood's south, the mast still up, the sentries still on
	L.append(R("blockhouse", 1000, 96, 0, {"w": 8, "d": 6}))
	L.append(R("antenna", 1006, 104, 0))
	L.append(R("antenna", 994, 105, 0))
	L.append(R("sandbags", 996, 110, 0, {"len": 4.0, "yaw": 0.0}))
	L.append(R("sandbags", 1004.5, 110, 0, {"len": 4.0, "yaw": 0.0}))
	L.append(R("crates", 990.5, 98.0, 0, {"seed": 33}))
	L.append(R("generator", 1009, 96, 0, {"yaw": 1.57}))
	L.append(R("kit", 1012, 101, 0, {"id": "k:q_Container_Green", "len": 6.0, "yaw": 0.0}))
	L.append(R("chest", 1000.0, 94.8, 0, {"id": "rk_locker", "tier": "rare"}))
	L.append(R("sign", 1000, 122, 0, {"text": "RELAY STATION K\nAUTHORIZED PERSONNEL\nSENTRIES ACTIVE"}))
	# build 21: Hob Kettering's camp down the highway from Wayside, his truck dry; Ada Holloway's watch on the ridge road
	L.append(R("kit", 876.0, -690.0, 0, {"id": "k:q_Vehicle_Truck", "len": 6.0, "yaw": 0.5}))
	L.append(R("campfire", 868.5, -683.0, 0, {"s": 0.6, "pit": "drum"}))
	L.append(R("log_seat", 866.0, -681.0, 0, {"yaw": 0.6}))
	L.append(R("tent", 863.0, -688.0, 1, {"w": 2.6, "d": 3.4}))
	L.append(R("crates", 879.5, -685.5, 0, {"seed": 40}))
	L.append(R("kit", 871.0, -692.0, 0, {"id": "k:q_Barrel", "len": 0.9}))
	L.append(R("campfire", -300.0, -565.5, 0, {"s": 0.45}))
	L.append(R("tarp", -304.0, -563.5, 0, {"yaw": 2.9}))
	L.append(R("log_seat", -301.5, -568.5, 0, {"yaw": 0.2}))

static func _pump(kit: Kit, d: Dictionary) -> void:
	kit.box("concrete", Vector3(0, 0.1, 0), Vector3(1.2, 0.2, 0.7), 1)
	kit.box("tin_red", Vector3(0, 0.95, 0), Vector3(0.6, 1.5, 0.45), 1)
	kit.box("paint", Vector3(0, 1.45, 0.23), Vector3(0.45, 0.35, 0.02), 0)
	kit.box("dark", Vector3(0, 1.05, 0.23), Vector3(0.3, 0.2, 0.02), 0)
	kit.pole("dark", Vector3(0.28, 1.1, 0.1), Vector3(0.55, 0.3, 0.4), 0.02)
	kit.box("metal", Vector3(0.55, 0.3, 0.4), Vector3(0.08, 0.2, 0.08), 0)

# (build 45) a water hand pump on its well: Greenreach draws water, not fuel. Cast-iron body, spout, the long handle,
# a bucket under the spout and a puddle round it
static func _handpump(kit: Kit, d: Dictionary) -> void:
	kit.box("concrete", Vector3(0, 0.12, 0), Vector3(1.4, 0.24, 1.4), 1)
	kit.cyl("metal_dk", Vector3(0, 0.24, 0), 0.14, 0.12, 1.1, 10, 1)
	kit.cyl("metal_dk", Vector3(0, 1.3, 0), 0.17, 0.17, 0.22, 10, 0)
	kit.pole("metal_dk", Vector3(0, 1.0, 0.1), Vector3(0, 0.92, 0.42), 0.05)
	kit.pole("metal_dk", Vector3(0, 1.45, -0.05), Vector3(0, 1.75, -0.75), 0.035)
	kit.cyl("plank_dk", Vector3(0, 0.24, 0.5), 0.16, 0.18, 0.3, 10, 0)
	kit.box("dark", Vector3(0.05, 0.245, 0.35), Vector3(0.9, 0.01, 0.6), 0)

# (build 45) an electric coolant pump: the motor, its coupling and the pump casing on a skid, pipes into the floor
static func _motorpump(kit: Kit, d: Dictionary) -> void:
	kit.box("metal_dk", Vector3(0, 0.08, 0), Vector3(1.8, 0.16, 0.8), 1)
	kit.cyl("steel_blue", Vector3(-0.35, 0.5, 0), 0.3, 0.3, 0.8, 14, 0, Basis(Vector3.BACK, PI * 0.5))
	for k in 6:
		kit.box("steel_blue", Vector3(-0.35 - 0.4 + k * 0.16, 0.5, 0), Vector3(0.04, 0.68, 0.68), 0)
	kit.cyl("metal", Vector3(0.25, 0.5, 0), 0.1, 0.1, 0.3, 10, 0, Basis(Vector3.BACK, PI * 0.5))
	kit.cyl("ochre", Vector3(0.6, 0.5, 0), 0.32, 0.32, 0.3, 14, 0, Basis(Vector3.BACK, PI * 0.5))
	kit.pole("metal_dk", Vector3(0.6, 0.85, 0), Vector3(0.6, 1.4, 0), 0.08)
	kit.pole("metal_dk", Vector3(0.6, 1.4, 0), Vector3(0.6, 1.4, -1.2), 0.08)
	kit.pole("metal_dk", Vector3(0.9, 0.5, 0), Vector3(1.2, 0.5, 0), 0.08)
	kit.pole("metal_dk", Vector3(1.2, 0.5, 0), Vector3(1.2, -0.2, 0), 0.08)
	kit.box("dark", Vector3(-0.35, 0.86, 0.2), Vector3(0.2, 0.14, 0.02), 0)

static func _canopy(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 12.0))
	var dd := float(d.get("d", 7.0))
	for p in [Vector3(-w * 0.4, 0, 0), Vector3(w * 0.4, 0, 0)]:
		var g := _lifty(d, p)
		kit.box("concrete", Vector3(p.x, (g - 0.3 + 4.6) * 0.5, 0), Vector3(0.5, 4.6 - g + 0.3, 0.5), 1)
	kit.box("paint", Vector3(0, 4.75, 0), Vector3(w, 0.35, dd), 0)
	kit.box("red", Vector3(0, 4.75, dd * 0.5 + 0.01), Vector3(w, 0.3, 0.03), 0)
	kit.box("red", Vector3(0, 4.75, -dd * 0.5 - 0.01), Vector3(w, 0.3, 0.03), 0)
	# a corner of it has come down
	kit.box("tin", Vector3(w * 0.42, 3.2, dd * 0.4), Vector3(2.4, 0.06, 1.8), 0, Basis(Vector3.BACK, 0.9))

static func _tripod(kit: Kit, d: Dictionary) -> void:
	# three poles over the fire and a blackened pot on a chain
	var top := Vector3(0, 1.55, 0)
	for i in 3:
		var a := i * TAU / 3.0 + 0.3
		var foot := Vector3(cos(a) * 0.85, _lifty(d, Vector3(cos(a) * 0.85, 0, sin(a) * 0.85)) - 0.05, sin(a) * 0.85)
		kit.pole("log", foot, top + Vector3(cos(a) * 0.06, 0.12, sin(a) * 0.06), 0.035)
	kit.pole("dark", top, Vector3(0, 0.85, 0), 0.008)
	kit.cyl("burnt", Vector3(0, 0.55, 0), 0.2, 0.24, 0.3, 10, 0)
	kit.cyl("dark", Vector3(0, 0.84, 0), 0.24, 0.22, 0.03, 10, 0)

static func _tarp(kit: Kit, d: Dictionary) -> void:
	# a lean-to: two tall poles at the front, two short at the back, a canvas sheet sloping between them
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var front := 2.3
	var back := 1.3
	for p in [Vector3(-1.5, 0, 1.2), Vector3(1.5, 0, 1.2), Vector3(-1.5, 0, -1.2), Vector3(1.5, 0, -1.2)]:
		var g := _lifty(d, p)
		var top := front if p.z > 0 else back
		kit.cyl("log", b * Vector3(p.x, g - 0.2, p.z), 0.045, 0.04, top - g + 0.2, 5, 0)
	# (build 47: the poles didn't meet the tarp: it sloped the wrong way, high at the back and low at the front) the
	# sheet now runs down from the tall front poles to the short back ones, on a crossbar lashed across each pair, and
	# sags a little between them
	var ang := atan2(front - back, 2.4)
	for pz in [1.2, -1.2]:
		var py := front if pz > 0.0 else back
		kit.pole("log", b * Vector3(-1.65, py + 0.04, pz), b * Vector3(1.65, py + 0.04, pz), 0.04)
		for sx in [-1.5, 1.5]:
			kit.box("straw", b * Vector3(sx, py + 0.02, pz), Vector3(0.11, 0.1, 0.11), 0, b)
	var sl := sqrt(2.4 * 2.4 + pow(front - back, 2))
	for k in 3:
		# three strips across: the middle one a hand lower, the sag
		var t := (k - 1) / 3.0
		var zc := t * 2.4
		var yc := (front + back) * 0.5 + 0.1 + t * (front - back) - (0.06 if k == 1 else 0.0)
		kit.box("canvas_green", b * Vector3(0, yc, zc), Vector3(3.5, 0.03, sl / 3.0 + 0.12), 0, b * Basis(Vector3.RIGHT, -ang))
	# the front edge rolled, the back edge hanging down a little
	kit.cyl("canvas_green", b * Vector3(-1.75, front + 0.12, 1.32), 0.06, 0.06, 3.5, 6, 0, b * Basis(Vector3.BACK, -PI * 0.5))
	kit.box("canvas_green", b * Vector3(0, back - 0.12, -1.35), Vector3(3.5, 0.35, 0.03), 0, b * Basis(Vector3.RIGHT, 0.15))
	for sx in [-1.5, 1.5]:
		kit.pole("dark", b * Vector3(sx, front, 1.2), b * Vector3(sx * 1.25, _lifty(d, Vector3(sx * 1.25, 0, 2.4)), 2.4), 0.006)

static func _generator(kit: Kit, d: Dictionary) -> void:
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var g := minf(_lifty(d, Vector3(-0.6, 0, 0)), _lifty(d, Vector3(0.6, 0, 0)))
	kit.box("plank_dk", b * Vector3(0, g + 0.06, 0), Vector3(1.5, 0.12 - g * 0.0, 0.9), 0, b)
	kit.box("tin_red", b * Vector3(0.15, g + 0.5, 0), Vector3(1.0, 0.7, 0.7), 0, b)
	kit.cyl("metal", b * Vector3(-0.55, g + 0.12, 0), 0.26, 0.26, 0.62, 12, 0)
	kit.box("dark", b * Vector3(0.15, g + 0.5, 0.36), Vector3(0.7, 0.4, 0.02), 0, b)
	kit.cyl("metal", b * Vector3(0.45, g + 0.85, -0.15), 0.05, 0.05, 0.35, 6, 0)
	kit.cyl("dark", b * Vector3(0.45, g + 1.2, -0.15), 0.07, 0.05, 0.08, 6, 0)
	kit.pole("dark", b * Vector3(0.6, g + 0.5, 0.2), b * Vector3(1.6, _lifty(d, Vector3(1.6, 0, 0.6)) + 0.02, 0.6), 0.015)
	if not kit.solids_only:
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.5, 0.9, 0.9)
		kit.cols.append([bs, Transform3D(b, Vector3(0, g + 0.45, 0))])

static func _antenna(kit: Kit, d: Dictionary) -> void:
	kit.cyl("metal", Vector3(0, -0.3, 0), 0.06, 0.03, 7.0, 6, 0)
	for i in 3:
		var y := 4.6 + i * 0.75
		var w := 1.4 - i * 0.35
		kit.box("metal", Vector3(0, y, 0), Vector3(w, 0.03, 0.03), 0)
	kit.box("red", Vector3(0, 6.75, 0), Vector3(0.1, 0.1, 0.1), 0)
	for i in 3:
		var a := i * TAU / 3.0
		kit.pole("dark", Vector3(0, 5.0, 0), Vector3(cos(a) * 2.6, _lifty(d, Vector3(cos(a) * 2.6, 0, sin(a) * 2.6)), sin(a) * 2.6), 0.006)

static func _board(kit: Kit, d: Dictionary) -> void:
	# the camp's notice board: rosters, ration lists and a hand-drawn map pinned to boards on two posts
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	for sx in [-0.8, 0.8]:
		kit.cyl("log", b * Vector3(sx, _lifty(d, Vector3(sx, 0, 0)) - 0.3, 0), 0.06, 0.05, 2.3 - _lifty(d, Vector3(sx, 0, 0)), 5, 0)
	kit.box("plank", b * Vector3(0, 1.35, 0.05), Vector3(1.8, 1.0, 0.06), 0, b)
	kit.box("tin", b * Vector3(0, 1.95, 0.08), Vector3(2.0, 0.06, 0.3), 0, b * Basis(Vector3.RIGHT, -0.2))
	var paper := ["mattress", "bone", "mattress", "canvas", "bone"]
	for i in 5:
		var px := -0.6 + i * 0.3 + sin(i * 2.3) * 0.05
		var py := 1.35 + sin(i * 1.7) * 0.25
		kit.box(paper[i], b * Vector3(px, py, 0.09), Vector3(0.22, 0.3, 0.01), 0, b * Basis(Vector3.BACK, sin(i * 3.3) * 0.12))

static func _lights(kit: Kit, d: Dictionary) -> void:
	# a string of bulbs on two poles, sagging over the middle of the camp
	var l := float(d.get("len", 10.0))
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var a := Vector3(-l * 0.5, 0, 0)
	var e := Vector3(l * 0.5, 0, 0)
	for p in [a, e]:
		var g := _lifty(d, p)
		kit.cyl("log", b * (p + Vector3(0, g - 0.3, 0)), 0.05, 0.045, 3.3 - g, 5, 0)
	var n := 12
	var prev := Vector3.ZERO
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(e, t) + Vector3(0, 3.0 - sin(t * PI) * 0.55, 0)
		if i > 0:
			kit.pole("dark", b * prev, b * p, 0.006)
			kit.box("warm", b * (p + Vector3(0, -0.08, 0)), Vector3(0.07, 0.1, 0.07), 0)
		prev = p

static func _garden(kit: Kit, d: Dictionary) -> void:
	# (build 44: "stop clipping the gardens") a raised bed, level, built up from the lowest corner of the ground under
	# it so the slope never comes up through the soil or leaves the boards hanging; the crop is its own part, so a bed
	# can be harvested bare and planted again (Gardens)
	var w := float(d.get("w", 3.0))
	var dd := float(d.get("d", 2.0))
	var b := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
	var lo := INF
	var hi := -INF
	for c in [Vector3(-w, 0, -dd), Vector3(w, 0, -dd), Vector3(-w, 0, dd), Vector3(w, 0, dd), Vector3.ZERO]:
		var gy := _lifty(d, c * 0.55)
		lo = minf(lo, gy)
		hi = maxf(hi, gy)
	var top := hi + 0.28
	var base := lo - 0.15
	kit.box("burnt", b * Vector3(0, top - 0.05, 0), Vector3(w - 0.08, 0.1, dd - 0.08), 0, b)
	kit.box("dark", b * Vector3(0, (base + top - 0.1) * 0.5, 0), Vector3(w - 0.1, top - 0.1 - base, dd - 0.1), 0, b)
	var hgt := top + 0.06 - base
	for side in [[Vector3(0, 0, dd * 0.5), Vector3(w + 0.12, hgt, 0.08)], [Vector3(0, 0, -dd * 0.5), Vector3(w + 0.12, hgt, 0.08)],
			[Vector3(w * 0.5, 0, 0), Vector3(0.08, hgt, dd)], [Vector3(-w * 0.5, 0, 0), Vector3(0.08, hgt, dd)]]:
		var p: Vector3 = side[0]
		kit.box("plank_dk", b * (p + Vector3(0, base + hgt * 0.5, 0)), side[1], 0, b)
	for c in [Vector3(-w * 0.5, 0, -dd * 0.5), Vector3(w * 0.5, 0, -dd * 0.5), Vector3(-w * 0.5, 0, dd * 0.5), Vector3(w * 0.5, 0, dd * 0.5)]:
		kit.box("plank", b * (c + Vector3(0, base + hgt * 0.5 + 0.03, 0)), Vector3(0.12, hgt + 0.06, 0.12), 0, b)
	var crop := Kit.new()
	var rows := int(dd / 0.5)
	for r in rows:
		var z := -dd * 0.5 + (r + 0.5) * dd / rows
		for i in int((w - 0.3) / 0.45):
			var x := -w * 0.5 + 0.35 + i * 0.45
			if (r * 7 + i * 3) % 5 == 0:
				continue
			crop.plant("canvas_green", b * Vector3(x, 0.0, z), 0.16, 0.16 + fmod(i * 0.37 + r, 0.14), r * 11 + i)
	kit.subs.append(["Crop", crop])

# the bed's crop sits on its soil (the crop's own node is moved up to it, so it can grow from nothing)
static func garden_top(d: Dictionary) -> float:
	var w := float(d.get("w", 3.0))
	var dd := float(d.get("d", 2.0))
	var hi := -INF
	for c in [Vector3(-w, 0, -dd), Vector3(w, 0, -dd), Vector3(-w, 0, dd), Vector3(w, 0, dd), Vector3.ZERO]:
		hi = maxf(hi, _lifty(d, c * 0.55))
	return hi + 0.28

static func _lift(d: Dictionary, lx: float, lz: float) -> float:
	if d.has("y"):
		return 0.0
	return Game.height(float(d.x) + lx, float(d.z) + lz) - _ground(d)

static func _ufo(kit: Kit, d: Dictionary) -> void:
	# build 24: remade as one smooth hull (a lathe) instead of stacked cylinders; it is solid now (convex colliders:
	# you walk up onto it from the buried west side, and nobody walks through it into the cockpit); the breach is a
	# hole torn in the hull with its plates bent back from the edge; the dome is cracked open on the west, the cockpit
	# under it furnished; the scorched pod lies burst in its own scorch mark; every loose piece rests on something.
	var tilt := UFO_TILT
	var c := UFO_C
	var at := func(p: Vector3) -> Vector3: return c + tilt * p
	var seg := 48
	var hull_lo := [[0.0, -0.95, "alien"], [1.6, -0.92, "alien"], [3.6, -0.78, "alien"], [5.6, -0.52, "alien"], [7.4, -0.12, "alien"],
		[8.5, 0.22, "dark"], [8.78, 0.36, "dark"], [8.86, 0.5, "dark"], [8.76, 0.64, "alien"]]
	var hull_hi := [[8.76, 0.64, "alien"], [8.1, 0.86, "alien"], [7.0, 1.14, "alien"], [5.8, 1.42, "alien"], [4.6, 1.68, "metal"],
		[3.8, 1.86, "metal"], [3.6, 1.95, "dark"], [0.0, 1.97, "dark"]]
	var dome := [[3.6, 1.95, "glass"], [3.45, 2.5, "glass"], [2.95, 3.05, "glass"], [2.05, 3.45, "glass"], [0.95, 3.66, "glass"], [0.0, 3.7, "glass"]]
	# the breach: a hole torn through the rim and the upper hull on the north side, where you can see into it from
	# the ground, and the dark of the inside behind it
	kit.lathe(c, tilt, hull_lo, seg, [UFO_BREACH_A - 0.22, UFO_BREACH_A + 0.22, 5, 7])
	kit.lathe(c, tilt, hull_hi, seg, [UFO_BREACH_A - 0.3, UFO_BREACH_A + 0.3, 0, 2])
	var inner := [[7.9, 0.05, "dark"], [8.3, 0.6, "dark"], [7.6, 0.8, "dark"], [6.6, 1.0, "dark"], [5.6, 1.2, "dark"], [5.4, 0.62, "dark"], [7.9, 0.05, "dark"]]
	kit.lathe(c, tilt, inner, seg, [0.0, UFO_BREACH_A - 0.45, 0, 9])
	kit.lathe(c, tilt, inner, seg, [UFO_BREACH_A + 0.45, TAU, 0, 9])
	# the dome, cracked open on the west where you climb up to it
	kit.lathe(c, tilt, dome, 32, [PI - 0.45, PI + 0.3, 0, 2])
	# colliders: the lower dish, the upper hull and the dome, each convex
	kit.hull(Kit.ring_points(c, tilt, hull_lo, 16))
	kit.hull(Kit.ring_points(c, tilt, hull_hi, 16))
	kit.hull(Kit.ring_points(c, tilt, dome, 12))
	# the hull's seams (radial lines in the upper skin) and the ring of ports in the rim, three still lit
	for i in 16:
		var a := i * TAU / 16.0
		if absf(wrapf(a - UFO_BREACH_A, -PI, PI)) < 0.4:
			continue
		var p0 := _ufo_pt(8.6, 0.69, a)
		var p1 := _ufo_pt(4.7, 1.7, a)
		kit.pole("dark", p0, p1, 0.03)
	for i in 30:
		var a := i * TAU / 30.0
		var p := _ufo_pt(8.9, 0.5, a)
		kit.box("glow" if i in [3, 4, 21] else "glass", p, Vector3(0.12, 0.13, 0.55), 0, tilt * Basis(Vector3.UP, -a))
	# the breach's edge: plating torn and bent back outward, each plate's root on the hull at the hole's rim
	for k in 5:
		var a := UFO_BREACH_A - 0.28 + k * 0.14
		var rr := 6.6 + (k % 2) * 1.1
		var yy := 1.0 + (1 - k % 2) * 0.28
		var root := _ufo_pt(rr, yy, a)
		var out := (tilt * Vector3(cos(a), 0.0, sin(a))).normalized()
		var up := tilt * Vector3.UP
		var bend := Basis(out.cross(up).normalized(), 0.6 + (k % 3) * 0.25)
		var pb := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.25)
		kit.box("alien", root + bend * (out * 0.45 + up * 0.12), Vector3(0.9, 0.05, 0.55), 0, tilt * bend * pb)
	# torn cable and a conduit still glowing inside the hole
	var hc := _ufo_pt(7.2, 1.0, UFO_BREACH_A)
	kit.pole("glow", hc + tilt * Vector3(0, -0.3, -0.5), hc + tilt * Vector3(0.3, 0.2, 0.7), 0.05)
	kit.pole("dark", hc + tilt * Vector3(0, 0.1, 0.2), hc + tilt * Vector3(0.9, -0.5, -0.1), 0.03)
	kit.pole("dark", hc + tilt * Vector3(-0.2, 0.0, -0.3), hc + tilt * Vector3(0.7, -0.6, 0.4), 0.025)
	# the cockpit under the dome: its floor, three seats (two burnt), the console ring and the cell in its cradle
	for i in 3:
		var a := PI * 0.5 + i * TAU / 3.0
		var sp := _ufo_pt(1.6, 1.97, a)
		var sb := tilt * Basis(Vector3.UP, -a + PI * 0.5)
		var sm := "burnt" if i > 0 else "metal"
		kit.box(sm, sp + tilt * Vector3(0, 0.25, 0), Vector3(0.5, 0.1, 0.5), 0, sb)
		kit.box(sm, sp + sb * Vector3(0, 0.55, -0.24), Vector3(0.5, 0.62, 0.08), 0, sb * Basis(Vector3.RIGHT, -0.15))
		kit.box("metal", sp + tilt * Vector3(0, 0.12, 0), Vector3(0.12, 0.25, 0.12), 0, sb)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		var cp := _ufo_pt(2.85, 1.97, a)
		var cb := tilt * Basis(Vector3.UP, -a + PI * 0.5)
		kit.box("dark", cp + tilt * Vector3(0, 0.27, 0), Vector3(1.3, 0.55, 0.3), 0, cb)
		kit.box("glow", cp + cb * Vector3(0, 0.52, 0.12), Vector3(1.0, 0.03, 0.2), 0, cb * Basis(Vector3.RIGHT, 0.5))
	kit.cyl("metal", at.call(Vector3(0, 1.97, 0)), 0.35, 0.28, 0.5, 12, 0, tilt)
	# the dug-in west edge: earth heaped against the hull in a low ridge you can walk up (each piece convex)
	for i in 9:
		var a := PI + (i - 4) * 0.15
		var rin := 8.3
		var rout := 11.4
		var w := 1.35
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP)
		var pts := PackedVector3Array()
		var top: float = 0.65 - absf(i - 4) * 0.07
		for rr in [rin, rin + 1.0, rout]:
			for sw in [-w, w]:
				var p: Vector3 = dir * rr + side * sw
				var g := _lift(d, p.x, p.z)
				var hgt: float = top if rr == rin + 1.0 else (top * 0.7 if rr == rin else -0.05)
				pts.append(Vector3(p.x, g + hgt, p.z))
				pts.append(Vector3(p.x, g - 0.4, p.z))
		# (walked on through these; what you see is a smooth heap of earth laid over them in _ufo_after: build 28,
		# the flat wedges read as a dark sheet floating over the sand)
		kit.hull(pts)
	# landing legs: one still folded under it, one torn off and thrown into the scar
	kit.pole("metal", at.call(Vector3(-2.5, -0.85, 4.6)), at.call(Vector3(-3.0, -1.3, 5.3)), 0.14)
	var lp := Vector3(17.0, 0.0, 3.4)
	lp.y = _lift(d, lp.x, lp.z) + 0.16
	kit.pole("alien", lp, lp + Vector3(2.6, 0.06, 0.8), 0.16)
	kit.cyl("dark", Vector3(lp.x + 2.7, _lift(d, lp.x + 2.7, lp.z + 0.8) + 0.02, lp.z + 0.8), 0.5, 0.42, 0.18, 10, 0)
	# plating strewn back along the furrow, each piece lying on the ground where it landed (flat to the slope)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 18:
		var x := 11.0 + i * 2.2 + rng.randf_range(-1.0, 1.0)
		var z := sin(i * 1.7) * 3.0 + rng.randf_range(-2.0, 2.0)
		var sz := Vector3(rng.randf_range(0.5, 1.6), rng.randf_range(0.05, 0.14), rng.randf_range(0.4, 1.2))
		var y := _lift(d, x, z) + sz.y * 0.5 - 0.03
		var gx := _lift(d, x + 0.5, z) - _lift(d, x - 0.5, z)
		var gz := _lift(d, x, z + 0.5) - _lift(d, x, z - 0.5)
		var lie := Basis(Vector3.BACK, atan(gx)) * Basis(Vector3.RIGHT, -atan(gz))
		kit.box(["alien", "dark", "alien", "metal"][i % 4], Vector3(x, y, z), sz, 0, lie * Basis(Vector3.UP, rng.randf() * TAU))
		if i % 5 == 2:
			kit.box("glow", Vector3(x, y + sz.y * 0.5 + 0.005, z), Vector3(sz.x * 0.6, 0.012, 0.06), 0, lie * Basis(Vector3.UP, rng.randf() * TAU))
	# shards of a strange crystal (the drive's?) grown up out of the scorched ground, glowing faintly
	for i in 7:
		var a := 0.7 + i * 0.55
		var r := 12.5 + (i % 3) * 1.6
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = _lift(d, p.x, p.z) - 0.05
		var hgt := 0.35 + (i % 4) * 0.18
		kit.cone("crystal", p, 0.09 + (i % 2) * 0.05, hgt, 5, i * 0.7)
		kit.cone("crystal", p + Vector3(0.14, 0, 0.06), 0.06, hgt * 0.6, 5, i * 1.3)
	# the pod, flung clear and burst open in its own scorch: its lower shell, the lid thrown off beside it,
	# blue spilled on the rim and the ground
	var pc := UFO_POD
	var pg := _lift(d, pc.x, pc.z)
	# (build 40: "the pod is clipping still") the scorch laid on the ground in patches, each at the ground under it,
	# not one flat disc on a slope
	for i in 26:
		var sa := i * 2.39996
		var sr := sqrt((i + 0.5) / 26.0) * 2.2
		var sp := pc + Vector3(cos(sa) * sr, 0, sin(sa) * sr)
		kit.box("burnt" if sr > 1.2 else "dark", Vector3(sp.x, _lift(d, sp.x, sp.z) + 0.015, sp.z), Vector3(0.75, 0.02, 0.75), 0, Basis(Vector3.UP, sa))
	# the pod: a long egg split along its length, lying on its back with the open half up (a lathe round its long
	# axis with the top half left out), dark inside; its lid, the other half, flung off upside-down beside it
	var egg := []
	for i in 9:
		var t := -1.0 + i * 0.25
		egg.append([0.78 * sqrt(maxf(0.0, 1.0 - t * t)) + 0.001, t * 1.55, "alien" if absf(t) < 0.9 else "metal"])
	var egg_in := []
	for i in 9:
		var t := 1.0 - i * 0.25
		egg_in.append([0.7 * sqrt(maxf(0.0, 1.0 - t * t)) + 0.001, t * 1.45, "dark"])
	# lying along the ground as it slopes: its long axis tipped to the fall of the ground under its ends, rolled to
	# the fall across it, the middle of its shell bedded a hand's depth in
	var ax := Basis(Vector3.UP, 0.6) * Vector3(-1, 0, 0)
	var sd := Basis(Vector3.UP, 0.6) * Vector3(0, 0, 1)
	var ga := _lift(d, pc.x + ax.x * 1.4, pc.z + ax.z * 1.4)
	var gb := _lift(d, pc.x - ax.x * 1.4, pc.z - ax.z * 1.4)
	var gc := _lift(d, pc.x + sd.x * 0.7, pc.z + sd.z * 0.7)
	var gd := _lift(d, pc.x - sd.x * 0.7, pc.z - sd.z * 0.7)
	var gm := (ga + gb + gc + gd + pg) / 5.0
	var tip := Basis(sd, atan2(ga - gb, 2.8)) * Basis(ax, -atan2(gc - gd, 1.4))
	var pod_at := Vector3(pc.x, gm + 0.62, pc.z)
	var lay := tip * Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, PI * 0.5)
	kit.lathe(pod_at, lay, egg, 20, [4.712, 1.571, 0, 9])
	kit.lathe(pod_at, lay, egg_in, 20, [4.712, 1.571, 0, 9])
	for sgn in [-1.0, 1.0]:
		# the rim of the split, scorched
		kit.box("burnt", pod_at + lay * Vector3(0, 0, sgn * 0.74), Vector3(0.05, 2.9, 0.08), 0, lay)
	var lid_at := Vector3(pc.x + 1.5, 0.0, pc.z - 1.6)
	var lax := Basis(Vector3.UP, 2.0) * Vector3(-1, 0, 0)
	var lg1 := _lift(d, lid_at.x + lax.x * 1.3, lid_at.z + lax.z * 1.3)
	var lg2 := _lift(d, lid_at.x - lax.x * 1.3, lid_at.z - lax.z * 1.3)
	lid_at.y = (lg1 + lg2) * 0.5 + 0.06
	var lid_b := Basis(Basis(Vector3.UP, 2.0) * Vector3(0, 0, 1), atan2(lg1 - lg2, 2.6)) * Basis(Vector3.UP, 2.0) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.25)
	kit.lathe(lid_at, lid_b, egg, 20, [1.571, 4.712, 0, 9])
	kit.box("glow", pod_at + Vector3(0, -0.1, 0) + lay * Vector3(0.0, 0.9, 0.3), Vector3(0.04, 0.25, 0.04), 0, lay)
	var lb := BoxShape3D.new()
	lb.size = Vector3(3.1, 0.6, 1.5)
	if not kit.solids_only:
		kit.cols.append([lb, Transform3D(tip * Basis(Vector3.UP, 0.6), Vector3(pc.x, gm + 0.3, pc.z))])
	for i in 6:
		var bp := pc + Vector3(cos(i * 1.1) * (0.9 + i * 0.25), 0, sin(i * 1.1) * (0.9 + i * 0.25))
		kit.box("blue", Vector3(bp.x, _lift(d, bp.x, bp.z) + 0.04, bp.z), Vector3(0.28 - i * 0.03, 0.012, 0.18), 0, Basis(Vector3.UP, i * 0.9))
	kit.box("blue", pod_at + Vector3(0.3, 0.35, 0.4), Vector3(0.25, 0.02, 0.4), 0, Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.3))
	# a probe that came down with it, buried nose first, its fins up and one light still blinking (the light is a node)
	var pr := Vector3(-6.5, 0, 12.5)
	pr.y = _lift(d, pr.x, pr.z)
	kit.cone("alien", pr + Vector3(0, 0.9, 0), 0.32, 0.6, 12)
	kit.cyl("alien", pr + Vector3(0, -0.2, 0), 0.32, 0.32, 1.1, 12, 1)
	for f in 3:
		var fa := f * TAU / 3.0
		kit.box("dark", pr + Vector3(cos(fa) * 0.42, 0.6, sin(fa) * 0.42), Vector3(0.3, 0.55, 0.04), 0, Basis(Vector3.UP, -fa))

# the saucer's frame: where it sits and how it lies (shared with the furniture that's added after it stands)
static var UFO_TILT := Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, -0.06)
const UFO_C := Vector3(0, 0.3, 0)
const UFO_BREACH_A := 4.75       # the breach faces north, side-on to the furrow
const UFO_POD := Vector3(16.0, 0.0, -12.0)
static func _ufo_pt(r: float, y: float, a: float) -> Vector3:
	return UFO_C + UFO_TILT * Vector3(cos(a) * r, y, sin(a) * r)

# once the saucer stands: its lights, the cell in the cockpit (gone once it's taken), the two of the crew who didn't
# walk away, the probe's blinking light, a thread of smoke from the breach, and the quest's places set on the things
# themselves (the pod, the breach, the dome), at their height, easy to find (build 24: the pod was nowhere to be
# seen, its spot an empty patch of ground you had to aim at)
func _ufo_after(n: Node3D, d: Dictionary) -> void:
	var g := _ground(d)
	# the earth it shoved up on its west side as it dug in: one smooth heap over the ridge you climb (build 28)
	_heap(n, d, "Berm", 36, 14, func(u: float, v: float) -> Array:
		var a := PI + (u - 0.5) * 1.7
		var off := absf(a - PI)
		var rr := lerpf(7.9, 12.1, v)
		var top := 0.65 - off / 0.15 * 0.07
		var taper := smoothstep(0.85, 0.55, off)
		var prof := lerpf(0.7, 1.0, smoothstep(7.9, 9.3, rr)) if rr < 9.3 else lerpf(1.0, -0.2, smoothstep(9.3, 11.9, rr))
		var hgt := top * prof * taper - 0.12 * (1.0 - taper) + 0.05 * sin(a * 23.0) * sin(rr * 3.1) * taper
		return [cos(a) * rr, sin(a) * rr, hgt, 0.75 * smoothstep(10.6, 8.2, rr) * (0.8 + 0.2 * sin(a * 11.0))])
	var w := func(p: Vector3) -> Vector3: return Vector3(float(d.x), g, float(d.z)) + p
	var cockpit := OmniLight3D.new()
	cockpit.light_color = Color(0.4, 1.0, 0.6)
	cockpit.light_energy = 1.6
	cockpit.omni_range = 6.0
	n.add_child(cockpit)
	cockpit.position = _ufo_pt(0.0, 2.8, 0.0)
	var breach := OmniLight3D.new()
	breach.light_color = Color(0.35, 0.95, 0.5)
	breach.light_energy = 1.2
	breach.omni_range = 4.0
	n.add_child(breach)
	breach.position = _ufo_pt(7.0, 1.0, UFO_BREACH_A)
	var cell := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = 0.5
	cell.mesh = cm
	cell.material_override = _mat("crystal")
	n.add_child(cell)
	cell.position = _ufo_pt(0.0, 2.72, 0.0)
	cell.rotation = UFO_TILT.get_euler()
	var pod_l := OmniLight3D.new()
	pod_l.light_color = Color(0.3, 0.5, 1.0)
	pod_l.light_energy = 0.7
	pod_l.omni_range = 3.5
	n.add_child(pod_l)
	pod_l.position = UFO_POD + Vector3(0, _lift(d, UFO_POD.x, UFO_POD.z) + 0.5, 0)
	var blink := OmniLight3D.new()
	blink.light_color = Color(1.0, 0.25, 0.2)
	blink.omni_range = 3.0
	n.add_child(blink)
	blink.position = Vector3(-6.5, _lift(d, -6.5, 12.5) + 1.6, 12.5)
	var bt := blink.create_tween().set_loops()
	bt.tween_property(blink, "light_energy", 1.4, 0.08)
	bt.tween_property(blink, "light_energy", 0.0, 0.3)
	bt.tween_interval(1.2)
	# a thread of smoke still rising from the breach
	var smoke := CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 6.0
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.9
	smoke.gravity = Vector3(0.25, 0.12, 0.0)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 2.2))
	smoke.scale_amount_curve = sc
	var sq := QuadMesh.new()
	sq.size = Vector2(1.2, 1.2)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.vertex_color_use_as_albedo = true
	smat.albedo_texture = GunFX._soft()
	sq.material = smat
	smoke.mesh = sq
	var grad := Gradient.new()
	grad.set_color(0, Color(0.25, 0.25, 0.25, 0.35))
	grad.set_color(1, Color(0.4, 0.4, 0.4, 0.0))
	smoke.color_ramp = grad
	n.add_child(smoke)
	smoke.position = _ufo_pt(7.4, 1.0, UFO_BREACH_A)
	# the dead: one fallen half out of the breach, one by the pod with its arm over its face
	# (build 38: "the alien laying in a model beside it, the model clipping through the ground": the first lay half
	# inside the hull at the breach, and both sank into the ground in their death pose.) Both clear of the wreck and
	# the pod now, on open ground, and each set down so its lowest bone rests on the ground under it
	for dc in [[Vector3(13.2, 0, -5.8), 2.3], [UFO_POD + Vector3(-3.4, 0, 2.6), -0.9]]:
		var body := Humanoid.alien(hash(str(dc[0])))
		n.add_child(body)
		var bp: Vector3 = dc[0]
		body.position = Vector3(bp.x, _lift(d, bp.x, bp.z), bp.z)
		body.rotation.y = float(dc[1])
		var ap := body.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if ap and ap.has_animation("Death01"):
			ap.play("Death01")
			ap.seek(ap.current_animation_length - 0.01, true)
			ap.pause()
		_rest_on_ground.call_deferred(body, d)
	# the tracks from the pod: three-toed prints, dragging one foot, spots of blue every few steps, going south-east
	# into the rocks to where the Visitor hides (build 26)
	var vis_at := Vector3(722.0, 0, -458.0) - Vector3(float(d.x), 0, float(d.z))
	var t0 := UFO_POD + Vector3(2.5, 0, -2.0)
	var dirv := (vis_at - t0)
	var steps := int(dirv.length() / 0.75) - 2
	dirv = dirv.normalized()
	var side := dirv.cross(Vector3.UP)
	var print_m := StandardMaterial3D.new()
	print_m.albedo_color = Color(0.16, 0.13, 0.1)
	print_m.roughness = 1.0
	var blue_m := StandardMaterial3D.new()
	blue_m.albedo_color = Color(0.1, 0.35, 0.95)
	blue_m.emission_enabled = true
	blue_m.emission = Color(0.05, 0.2, 0.6)
	blue_m.roughness = 0.3
	var toe := BoxMesh.new()
	toe.size = Vector3(0.05, 0.012, 0.13)
	var drop := CylinderMesh.new()
	drop.top_radius = 0.035
	drop.bottom_radius = 0.04
	drop.height = 0.01
	var trail := Node3D.new()
	trail.name = "VisitorTracks"
	n.add_child(trail)
	for i in steps:
		var c := t0 + dirv * (0.75 * i) + side * (0.13 if i % 2 == 0 else -0.13) + Vector3(sin(i * 1.3) * 0.25, 0, cos(i * 0.9) * 0.25)
		var gy := _lift(d, c.x, c.z) + 0.006
		var yaw := atan2(dirv.x, dirv.z)
		for k in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = toe
			mi.material_override = print_m
			trail.add_child(mi)
			var spread := (k - 1) * 0.45
			mi.position = Vector3(c.x, gy, c.z) + Basis(Vector3.UP, yaw + spread) * Vector3(0, 0, 0.07)
			mi.rotation.y = yaw + spread
		# the dragged foot leaves a smear on every other step
		if i % 2 == 1:
			var sm := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.07, 0.008, 0.5)
			sm.mesh = sb
			sm.material_override = print_m
			trail.add_child(sm)
			sm.position = Vector3(c.x, gy, c.z) - dirv * 0.25
			sm.rotation.y = yaw
		if i % 3 == 0:
			var bd := MeshInstance3D.new()
			bd.mesh = drop
			bd.material_override = blue_m
			trail.add_child(bd)
			bd.position = Vector3(c.x, gy, c.z) + side * 0.2
	# the quest's places: where the things are, at their height, a little generous to point at
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.autostart = true
	n.add_child(tick)
	var st := {"regrid": true}
	var place := func():
		for p in Game.W.get("points", []):
			if st.regrid and String(p.get("id", "")).begins_with("ufo_") and main and main.get("objects"):
				main.objects.remove_dynamic(p)
			match String(p.get("id", "")):
				"ufo_pod":
					var pp: Vector3 = w.call(UFO_POD)
					p["x"] = pp.x
					p["z"] = pp.z
					p["y"] = g + _lift(d, UFO_POD.x, UFO_POD.z) + 0.1
					p["r"] = 3.2
					p["pr"] = 1.0
				"ufo_breach":
					var bp2: Vector3 = w.call(_ufo_pt(8.9, 0.0, UFO_BREACH_A))
					p["x"] = bp2.x
					p["z"] = bp2.z
					p["y"] = g + _lift(d, bp2.x - float(d.x), bp2.z - float(d.z))
					p["r"] = 3.4
					p["pr"] = 1.0
				"ufo_cockpit":
					var cp: Vector3 = w.call(_ufo_pt(3.9, 1.95, PI))
					p["x"] = cp.x
					p["z"] = cp.z
					p["y"] = cp.y
					p["r"] = 3.0
					p["pr"] = 0.8
				"ufo_trail":
					# (build 26: a bare patch of ground you had to aim straight down at, so Not Alone stalled on its
					# first step; it's the start of a line of tracks now, and standing at it facing it is enough)
					var tp: Vector3 = w.call(UFO_POD + Vector3(2.5, 0, -2.0))
					p["x"] = tp.x
					p["z"] = tp.z
					p["y"] = g + _lift(d, UFO_POD.x + 2.5, UFO_POD.z - 2.0)
					p["r"] = 3.2
					p["pr"] = 1.0
			if st.regrid and String(p.get("id", "")).begins_with("ufo_") and main and main.get("objects"):
				main.objects._add("point", p)
		st.regrid = false
		cell.visible = not Game.flags.get("ufo_core_taken", false)
		cockpit.light_energy = 1.6 if cell.visible else 0.0
	place.call()
	tick.timeout.connect(place)

static func _ufo_scale(prof: Array, sr: float, sy: float) -> Array:
	var out: Array = []
	for p in prof:
		out.append([float(p[0]) * sr, float(p[1]) * sy, p[2]])
	return out

# the scorched ground round the impact and the long furrow out to the east, laid on the ground in short pieces
static func _crater(kit: Kit, d: Dictionary) -> void:
	# build 26: the scorch and the furrow are drawn on the ground itself now (_crater_after), not a flat grey disc
	# laid over it; only the earth thrown up along the furrow's lips is built here, in clods, not boxes
	# (build 28: the lips are smooth heaps of earth now, drawn in _crater_after; the rows of little cones read as
	# pyramids. A few stones thrown out of the furrow are all that's built here)
	var r := float(d.get("rad", 14.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	for i in 14:
		var xx := r * 0.6 + rng.randf_range(0.0, 30.0)
		var zz := sin(xx * 0.12) * 0.8 + rng.randf_range(2.2, 4.5) * (1.0 if i % 2 else -1.0)
		kit.cone("rock", Vector3(xx, _lift(d, xx, zz) - 0.06, zz), rng.randf_range(0.12, 0.3), rng.randf_range(0.1, 0.22), 7, rng.randf() * TAU)

# the burn and the furrow, laid on the ground: a mesh that follows the ground, charred black where it hit, scorched
# brown further out, fading into the scrub at its edge with a ragged border; the furrow a dark gouge down the scar
const SCORCH_SH := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
varying vec3 lp;
float h(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
#include "res://scripts/noise.gdshaderinc"
float vn(vec2 p){ return vnz(p); }
float fbm(vec2 p){ return vn(p) * 0.5 + vn(p * 2.3 + 7.0) * 0.3 + vn(p * 5.1 + 3.0) * 0.2; }
void vertex(){ lp = VERTEX; }
void fragment(){
	// COLOR.r: how burnt (1 at the heart); COLOR.a: how much of it shows (0 at the edge)
	float n = fbm(lp.xz * 0.45);
	float fine = fbm(lp.xz * 3.0);
	float burn = clamp(COLOR.r + (n - 0.5) * 0.6, 0.0, 1.0);
	vec3 dirt = vec3(0.36, 0.3, 0.22) * (0.85 + 0.3 * fine);
	vec3 scorch = vec3(0.2, 0.15, 0.1) * (0.8 + 0.4 * fine);
	// (build 38: the char was near black, and the furrow read as black tape laid on the ground) charred, but brown
	// and grey under it, with the fresh-turned earth of the gouge showing through: damp, dark and clodded
	vec3 charc = mix(vec3(0.11, 0.09, 0.07), vec3(0.2, 0.16, 0.12), fine) * (0.8 + 0.4 * n);
	float clod = smoothstep(0.55, 0.75, fbm(lp.xz * 4.5 + 3.0));
	charc = mix(charc, vec3(0.26, 0.2, 0.14) * (0.8 + 0.3 * fine), clod * 0.6);
	vec3 c = mix(dirt, scorch, smoothstep(0.1, 0.5, burn));
	c = mix(c, charc, smoothstep(0.5, 0.85, burn));
	// glassy fused patches near the middle, and ash lying in drifts
	c = mix(c, vec3(0.1, 0.16, 0.14), smoothstep(0.82, 0.95, burn) * step(0.72, fine) * 0.6);
	c = mix(c, vec3(0.42, 0.41, 0.39), smoothstep(0.6, 0.8, fbm(lp.xz * 1.3 + 9.0)) * smoothstep(0.3, 0.7, burn) * 0.35);
	ALBEDO = c;
	ROUGHNESS = 0.97;
	ALPHA = clamp(COLOR.a * smoothstep(0.15, 0.55, COLOR.a + (n - 0.5) * 0.7), 0.0, 1.0);
}
"""
static var _scorch_mat: ShaderMaterial
# a heap of earth drawn as one smooth skin over the ground (build 28): f(u, v) for u, v in 0..1 gives
# [x, z, height above the ground, how scorched 0..1]; its edges go down under the ground so it rises out of it
func _heap(n: Node3D, d: Dictionary, nm: String, nu: int, nv: int, f: Callable) -> void:
	var P := []
	var C := []
	for i in nu + 1:
		for j in nv + 1:
			var q: Array = f.call(float(i) / nu, float(j) / nv)
			var x: float = q[0]
			var z: float = q[1]
			# clods and lumps in it, not a smooth pudding
			var lump := 0.05 * sin(x * 2.9 + z * 1.7) * sin(z * 3.3 - x * 1.1) + 0.025 * sin(x * 8.1) * sin(z * 7.7)
			P.append(Vector3(x, _lift(d, x, z) + float(q[2]) + lump * clampf(float(q[2]) * 4.0 + 0.4, 0.0, 1.0), z))
			var grain := 0.92 + 0.1 * sin(x * 7.3 + z * 3.1) * sin(z * 5.7 - x * 2.3) + 0.06 * sin(x * 17.0 - z * 13.0)
			var cc := Color(0.6, 0.49, 0.35).lerp(Color(0.2, 0.16, 0.12), clampf(float(q[3]), 0.0, 1.0)) * grain
			cc.a = clampf(float(q[3]), 0.0, 1.0)
			C.append(cc)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3: return P[clampi(i, 0, nu) * (nv + 1) + clampi(j, 0, nv)]
	for i in nu + 1:
		for j in nv + 1:
			var nn: Vector3 = (at.call(i + 1, j) - at.call(i - 1, j)).cross(at.call(i, j + 1) - at.call(i, j - 1)).normalized()
			if nn.y < 0.0:
				nn = -nn
			st.set_normal(nn)
			st.set_color(C[i * (nv + 1) + j])
			# (build 38: the ground's material lays a normal map on it, which needs a direction across the surface: with
			# no UVs and no tangents the heaps drew as black bands either side of the furrow)
			var pv: Vector3 = P[i * (nv + 1) + j]
			st.set_uv(Vector2(pv.x, pv.z) * 0.25)
			st.add_vertex(pv)
	for i in nu:
		for j in nv:
			var a := i * (nv + 1) + j
			for k in [a, a + nv + 1, a + 1, a + 1, a + nv + 1, a + nv + 2]:
				st.add_index(k)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	if _heap_mat == null:
		_heap_mat = StandardMaterial3D.new()
		_heap_mat.vertex_color_use_as_albedo = true
		_heap_mat.vertex_color_is_srgb = true
		_heap_mat.roughness = 1.0
		_heap_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = _heap_mat
	# the ground's own skin on it (the terrain is textured by where it is, so the heap takes the sand, the dirt and
	# the rock of the ground it rises from), darkened where it's scorched
	var ch = Game.main.get("chunks") if Game.main else null
	if ch != null and ch.get("terrain_mat") != null:
		mi.material_override = ch.terrain_mat
		if _heap_burn == null:
			_heap_burn = ShaderMaterial.new()
			var sh := Shader.new()
			sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;\nvoid fragment(){ ALBEDO = mix(vec3(1.0), vec3(0.3, 0.27, 0.24), COLOR.a); }"
			_heap_burn.shader = sh
		# (build 38: the scorch, laid over it as a multiplying overlay, drew the heaps solid black: the burn mark on the
		# ground round them is enough)
		pass
	n.add_child(mi)
# (build 38: "make the dirt and such more real") what a thing that size ploughing in throws about: clods of earth
# heaped along the furrow and sprayed out of the crater, turf torn up in slabs with the grass still on, and shards of
# the hull, bent and half buried, strewn back along the path it came down
func _crash_debris(n: Node3D, d: Dictionary, r0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 150:
		var x: float
		var z: float
		if i < 100:
			x = r0 * 0.5 + rng.randf() * 34.0
			z = sin(x * 0.12) * 0.8 + (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(1.6, 4.5 - x * 0.03)
		else:
			var a := rng.randf() * TAU
			var rr := r0 * rng.randf_range(0.7, 1.35)
			x = cos(a) * rr
			z = sin(a) * rr
		var s := rng.randf_range(0.07, 0.3) * (1.0 if i < 100 else 0.8)
		var col := Color(0.42, 0.33, 0.23).lerp(Color(0.22, 0.17, 0.12), rng.randf())
		Beast._blob(st, Vector3(x, _lift(d, x, z) + s * 0.25, z), Vector3(s, s * rng.randf_range(0.5, 0.8), s * rng.randf_range(0.7, 1.2)), col, Basis(Vector3.UP, rng.randf() * TAU), 7, 5, 0.25, i)
	# torn turf: slabs of ground flipped up on their edge, the dry grass side out
	for i in 9:
		var x := r0 * 0.6 + rng.randf() * 22.0
		var z := sin(x * 0.12) * 0.8 + (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(2.2, 3.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.3))
		Beast._blob(st, Vector3(x, _lift(d, x, z) + 0.15, z), Vector3(rng.randf_range(0.4, 0.8), 0.08, rng.randf_range(0.3, 0.6)), Color(0.32, 0.25, 0.17), b, 8, 4, 0.1, i + 300)
		Beast._blob(st, Vector3(x, _lift(d, x, z) + 0.15, z) + b * Vector3(0, 0.07, 0), Vector3(rng.randf_range(0.36, 0.7), 0.03, rng.randf_range(0.26, 0.5)), Color(0.55, 0.47, 0.28), b, 8, 4, 0.15, i + 400)
	var mi := MeshInstance3D.new()
	mi.name = "CrashClods"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mi.material_override = m
	n.add_child(mi)
	var kit := Kit.new()
	for i in 22:
		var x := r0 * 0.7 + rng.randf() * 40.0
		var z := sin(x * 0.12) * 0.8 + rng.randf_range(-2.5, 2.5)
		var sz := Vector3(rng.randf_range(0.2, 0.9), 0.03, rng.randf_range(0.15, 0.5))
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
		kit.box(["alien", "metal", "dark", "alien"][i % 4], Vector3(x, _lift(d, x, z) + 0.05, z), sz, 0, b)
	var kn := Node3D.new()
	kn.name = "CrashShards"
	n.add_child(kn)
	kit.commit(kn)

# a posed body lifted (or lowered) so its lowest bone is a hand's thickness above the ground under that bone
func _rest_on_ground(body: Node3D, d: Dictionary) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return
	var sk := body.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	sk.force_update_all_bone_transforms()
	var worst := INF
	for bi in sk.get_bone_count():
		var gp: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin
		var gy: float = Game.height(gp.x, gp.z)
		worst = minf(worst, gp.y - gy)
	if worst != INF:
		body.global_position.y += 0.06 - worst

static var _heap_mat: StandardMaterial3D
static var _heap_burn: ShaderMaterial

func _crater_after(n: Node3D, d: Dictionary) -> void:
	# the furrow's lips: earth thrown up either side of it, smooth, lower as the furrow narrows (build 28)
	var r0 := float(d.get("rad", 14.0))
	_crash_debris(n, d, r0)
	for sgn: float in [-1.0, 1.0]:
		_heap(n, d, "FurrowLip%d" % int(sgn), 40, 6, func(u: float, v: float) -> Array:
			var x := r0 * 0.55 + u * 35.0
			var w := maxf(0.8, 3.0 - (x - r0) * 0.06)
			var s := (v - 0.5) * 2.2
			var z := sin(x * 0.12) * 0.8 + sgn * (w * 0.5 + 0.5) + s
			var H := 0.34 * clampf(1.0 - (x - r0) / 45.0, 0.0, 1.0) * smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.75, u)
			var hgt := H * (cos(clampf(s / 1.1, -1.0, 1.0) * PI) * 0.5 + 0.5) * (0.85 + 0.3 * sin(x * 1.3 + sgn)) - 0.07
			return [x, z, hgt, 0.55 * smoothstep(0.6, -0.4, s * sgn) * H / 0.34])
	var r := float(d.get("rad", 14.0)) * 1.25
	if _scorch_mat == null:
		var sh := Shader.new()
		sh.code = SCORCH_SH
		_scorch_mat = ShaderMaterial.new()
		_scorch_mat.shader = sh
		_scorch_mat.render_priority = -1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := _ground(d)
	# the burn round where it came down
	var N := 34
	var cell := r * 2.0 / N
	var vtx := func(x: float, z: float, burn: float, a: float) -> void:
		st.set_color(Color(burn, 0, 0, a))
		st.add_vertex(Vector3(x, _lift(d, x, z) + 0.035, z))
	for i in N:
		for j in N:
			var x0 := -r + i * cell
			var z0 := -r + j * cell
			var corners := [[x0, z0], [x0 + cell, z0], [x0 + cell, z0 + cell], [x0, z0 + cell]]
			var vals: Array = []
			var any := false
			for c in corners:
				var dd := Vector2(c[0], c[1]).length() / r
				var a := clampf((1.0 - dd) * 3.0, 0.0, 1.0)
				vals.append([float(c[0]), float(c[1]), clampf(1.15 - dd * 1.1, 0.0, 1.0), a])
				if a > 0.0:
					any = true
			if not any:
				continue
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k in tri:
					vtx.call(vals[k][0], vals[k][1], vals[k][2], vals[k][3])
	# the furrow it ploughed coming in, from the east: a dark gouge, fading as it narrows
	var x := r * 0.45
	var step := 1.0
	while x < r * 0.45 + 36.0:
		var w0 := maxf(0.8, 3.2 - (x - r) * 0.06)
		var w1 := maxf(0.8, 3.2 - (x + step - r) * 0.06)
		var z0 := sin(x * 0.12) * 0.8
		var z1 := sin((x + step) * 0.12) * 0.8
		var f0 := clampf(1.0 - (x - r) / 40.0, 0.0, 1.0)
		var f1 := clampf(1.0 - (x + step - r) / 40.0, 0.0, 1.0)
		for sgn in [[-1.0, 0.0], [0.0, 1.0]]:
			var a0: float = sgn[0]
			var a1: float = sgn[1]
			# the middle of the gouge is darkest, its sides fade out
			var q := [[x, z0 + a0 * w0, 0.55 * f0, 0.0 if a0 != 0.0 else f0], [x + step, z1 + a0 * w1, 0.55 * f1, 0.0 if a0 != 0.0 else f1],
				[x + step, z1 + a1 * w1, 0.55 * f1, 0.0 if a1 != 0.0 else f1], [x, z0 + a1 * w0, 0.55 * f0, 0.0 if a1 != 0.0 else f0]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k in tri:
					vtx.call(q[k][0], q[k][1], q[k][2] + 0.35, q[k][3])
		x += step
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Scorch"
	mi.mesh = st.commit()
	mi.material_override = _scorch_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	mi.position = Vector3.ZERO
	g = g

# what's left of someone the dogs found first: bones scattered from a rag of a coat, the skull a little apart, a hat in
# the brush, a boot (build 27)
static func _remains(kit: Kit, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 1))
	var y := func(x: float, z: float) -> float: return _lift(d, x, z)
	kit.box("hide", Vector3(0.1, y.call(0.1, 0.0) + 0.03, 0.0), Vector3(0.9, 0.05, 0.6), 0, Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.08))
	# the long bones and ribs
	for i in 9:
		var p := Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.7, 0.7))
		var l := rng.randf_range(0.18, 0.45)
		var a := rng.randf() * TAU
		var e := Vector3(cos(a), 0, sin(a)) * l * 0.5
		var gy: float = y.call(p.x, p.z) + 0.025
		kit.pole("bone", Vector3(p.x, gy, p.z) - e, Vector3(p.x, gy, p.z) + e, 0.018)
	for i in 5:
		var rp := Vector3(0.15 + i * 0.07, 0, -0.05)
		kit.pole("bone", rp + Vector3(0, y.call(rp.x, rp.z) + 0.02, -0.12), rp + Vector3(0.02, y.call(rp.x, rp.z) + 0.09, 0.0), 0.012)
		kit.pole("bone", rp + Vector3(0.02, y.call(rp.x, rp.z) + 0.09, 0.0), rp + Vector3(0, y.call(rp.x, rp.z) + 0.02, 0.12), 0.012)
	# the skull, a little apart, and the jaw
	var sk := Vector3(-0.75, 0, 0.45)
	kit.cyl("bone", sk + Vector3(0, y.call(sk.x, sk.z) + 0.02, 0), 0.08, 0.1, 0.14, 10, 0)
	kit.box("dark", sk + Vector3(0.05, y.call(sk.x, sk.z) + 0.1, 0.07), Vector3(0.03, 0.025, 0.02), 0)
	kit.box("dark", sk + Vector3(0.05, y.call(sk.x, sk.z) + 0.1, -0.03), Vector3(0.03, 0.025, 0.02), 0)
	# a hat caught in the brush, and a boot
	var hp := Vector3(1.4, 0, -0.9)
	kit.cyl("hide", hp + Vector3(0, y.call(hp.x, hp.z) + 0.02, 0), 0.2, 0.2, 0.02, 14, 0)
	kit.cyl("hide", hp + Vector3(0, y.call(hp.x, hp.z) + 0.07, 0), 0.1, 0.11, 0.1, 12, 0)
	var bp := Vector3(-0.3, 0, -0.8)
	kit.box("hide", bp + Vector3(0, y.call(bp.x, bp.z) + 0.06, 0), Vector3(0.12, 0.12, 0.26), 0, Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 1.3))

# ---------------------------------------------------------------- the Meridian reactor (build 17)
# The containment hall behind the old reactor room, 16 x 14 m and 7 m high: the pressure vessel under its dome, the
# coolant loop running round the walls to three tanks, the control desks, hazard paint, and the cell where the plant
# kept what came out of the vessel (the cage itself is Reactor's, so its door can open).
static func _reactor_hall(kit: Kit) -> void:
	var h := 7.0
	kit.box("concrete_dk", Vector3(0, 0.06, -0.1), Vector3(15.2, 0.12, 13.4), 1)
	_wall(kit, "concrete", Vector3(-7.8, 0, -6.8), Vector3(-7.8, 0, 6.6), h, [], 0.4)
	_wall(kit, "concrete", Vector3(7.8, 0, -6.8), Vector3(7.8, 0, 6.6), h, [], 0.4)
	_wall(kit, "concrete", Vector3(-8.0, 0, -6.8), Vector3(8.0, 0, -6.8), h, [], 0.4)
	# the old north wall, rebuilt with two doorways and an observation window looking onto the core
	_wall(kit, "concrete", Vector3(-8.0, 0, 7.0), Vector3(8.0, 0, 7.0), h, [[-5.2, 3.0, 0.0, 3.6], [5.2, 3.0, 0.0, 3.6], [0.0, 4.2, 1.4, 3.0]], 0.8)
	kit.box("glass", Vector3(0, 2.2, 7.0), Vector3(4.2, 1.6, 0.06), 0)
	kit.box("ochre", Vector3(-5.2, 3.75, 7.42), Vector3(3.2, 0.3, 0.04), 0)
	kit.box("ochre", Vector3(5.2, 3.75, 7.42), Vector3(3.2, 0.3, 0.04), 0)
	kit.box("concrete", Vector3(0, h + 0.15, 0), Vector3(16.4, 0.3, 14.6), 2)
	ValleyDress.hall(kit)
	# the pressure vessel, banded, with its dome and inspection ports
	var vc := Vector3(1.0, 0, -2.4)
	kit.cyl("concrete_dk", vc, 3.0, 3.0, 4.8, 24, 1)
	kit.cone("concrete", vc + Vector3(0, 4.8, 0), 3.0, 1.3, 24)
	for y in [0.6, 2.4, 4.2]:
		kit.cyl("metal", vc + Vector3(0, y, 0), 3.08, 3.08, 0.22, 24, 0)
	for a in [0.4, 1.9, 3.5, 5.0]:
		var p := vc + Vector3(cos(a) * 3.07, 3.1, sin(a) * 3.07)
		kit.box("glow", p, Vector3(0.5, 0.36, 0.5), 0, Basis(Vector3.UP, -a))
	kit.cyl("ochre", vc + Vector3(0, 0.01, 0), 3.9, 3.9, 0.02, 24, 0)
	kit.cyl("concrete_dk", vc + Vector3(0, 0.02, 0), 3.6, 3.6, 0.02, 24, 0)
	# coolant loop: two fat pipes from the vessel to the tanks on the east wall, and a ring under the ceiling
	for i in 3:
		var tz := -4.6 + i * 3.4
		kit.cyl("tin_teal", Vector3(6.2, 0, tz), 1.0, 1.0, 3.4, 16, 1)
		kit.cyl("metal", Vector3(6.2, 3.4, tz), 1.0, 0.5, 0.4, 16, 0)
		kit.pole("metal", Vector3(6.2, 3.8, tz), Vector3(6.2, 5.6, tz), 0.16)
		kit.box("ochre", Vector3(5.18, 1.7, tz), Vector3(0.04, 0.3, 1.2), 0)
	kit.pole("metal", vc + Vector3(2.6, 3.4, 0.8), Vector3(6.2, 5.6, -1.2), 0.32)
	kit.pole("metal", vc + Vector3(2.6, 1.2, -0.8), Vector3(5.2, 1.2, -4.6), 0.28)
	kit.pole("metal", Vector3(6.2, 5.6, -4.6), Vector3(6.2, 5.6, 2.2), 0.2)
	for x in [-7.2, 7.2]:
		kit.pole("metal", Vector3(x, 5.9, -6.2), Vector3(x, 5.9, 6.2), 0.14)
		kit.pole("metal", Vector3(x, 6.3, -6.2), Vector3(x, 6.3, 6.2), 0.1)
	kit.pole("metal", Vector3(-7.2, 5.9, -6.2), Vector3(7.2, 5.9, -6.2), 0.14)
	kit.pole("metal", vc + Vector3(0, 6.1, 0), vc + Vector3(0, h, 0), 0.5)
	# control desks along the west wall, screens lit
	for i in 3:
		var dz := 0.6 + i * 1.9
		kit.box("metal", Vector3(-6.9, 0.5, dz), Vector3(0.9, 1.0, 1.6), 1)
		kit.box("metal", Vector3(-7.35, 1.35, dz), Vector3(0.2, 0.9, 1.6), 0, Basis(Vector3.FORWARD, 0.0))
		kit.box("glow", Vector3(-7.22, 1.45, dz - 0.35), Vector3(0.04, 0.42, 0.55), 0)
		kit.box("glow", Vector3(-7.22, 1.45, dz + 0.35), Vector3(0.04, 0.42, 0.55), 0)
		kit.box("red", Vector3(-6.6, 1.03, dz - 0.4), Vector3(0.12, 0.04, 0.12), 0)
		kit.box("ochre", Vector3(-6.6, 1.03, dz), Vector3(0.12, 0.04, 0.12), 0)
	# a gantry crane rail across the ceiling, and hazard chevrons on the floor
	kit.box("ochre", Vector3(0, 6.55, 1.8), Vector3(15.2, 0.35, 0.3), 0)
	kit.box("metal", Vector3(1.0, 6.2, 1.8), Vector3(1.2, 0.5, 0.8), 0)
	kit.pole("metal", Vector3(1.0, 5.95, 1.8), Vector3(1.0, 4.3, 1.8), 0.03)
	for i in 8:
		kit.box("ochre" if i % 2 == 0 else "dark", Vector3(-7.0 + i * 0.5, 0.13, -2.35), Vector3(0.5, 0.02, 0.25), 0)
	# drums of spent fuel, crates, a fallen ladder
	for p in [Vector3(-2.6, 0, 4.8), Vector3(-1.8, 0, 5.4), Vector3(3.2, 0, 5.2)]:
		kit.cyl("tin_red", p, 0.34, 0.34, 0.95, 12, 1)
	kit.box("plank_dk", Vector3(-0.4, 0.45, 5.4), Vector3(1.0, 0.9, 1.0), 1)
	kit.box("plank_dk", Vector3(-0.4, 1.2, 5.4), Vector3(0.7, 0.6, 0.7), 0, Basis(Vector3.UP, 0.4))
	kit.pole("metal", Vector3(3.4, 0.05, -6.0), Vector3(4.6, 3.6, -6.4), 0.03)
	kit.pole("metal", Vector3(3.9, 0.05, -6.0), Vector3(5.1, 3.6, -6.4), 0.03)

# the old reactor room dressed: coolant pipes along the walls, gauges, a desk, a bank of lockers, lamps
static func _reactor_dress(kit: Kit) -> void:
	# the room is x -8..8, z -7..7 round the core at (0, -4.5)
	for x in [-7.35, 7.35]:
		kit.pole("metal", Vector3(x, 5.2, -6.4), Vector3(x, 5.2, 6.0), 0.16)
		kit.pole("metal", Vector3(x, 0.6, -6.4), Vector3(x, 0.6, 4.6), 0.1)
		for z in [-5.0, -1.0, 3.0]:
			kit.pole("metal", Vector3(x, 0.6, z), Vector3(x, 5.2, z), 0.08)
			kit.cyl("dark", Vector3(x + (0.12 if x < 0 else -0.12), 1.5, z + 0.5), 0.16, 0.16, 0.06, 12, 0, Basis(Vector3.FORWARD, PI * 0.5))
	# lockers on the east wall by the door
	for i in 4:
		kit.box("tin_teal", Vector3(7.1, 1.0, 4.2 - i * 0.62), Vector3(0.5, 2.0, 0.58), 1)
		kit.box("dark", Vector3(6.84, 1.6, 4.2 - i * 0.62), Vector3(0.02, 0.2, 0.3), 0)
	# the shift desk and its chair, a fallen filing cabinet
	kit.box("metal", Vector3(-5.6, 0.45, 4.6), Vector3(1.8, 0.9, 0.9), 1)
	kit.box("glow", Vector3(-5.6, 1.12, 4.4), Vector3(0.5, 0.36, 0.04), 0, Basis(Vector3.RIGHT, -0.2))
	kit.box("metal", Vector3(-4.6, 0.25, 2.6), Vector3(0.5, 1.3, 0.6), 0, Basis(Vector3.FORWARD, PI * 0.5))
	# a ring of hazard paint round the core, and a lamp cage over each door of the hall
	kit.cyl("ochre", Vector3(0, 0.01, -4.5), 2.4, 2.4, 0.02, 20, 0)
	kit.cyl("concrete_dk", Vector3(0, 0.02, -4.5), 2.15, 2.15, 0.02, 20, 0)
	for x in [-5.2, 5.2]:
		kit.box("red", Vector3(x, 4.1, -6.55), Vector3(0.36, 0.24, 0.16), 0)

static func _cage(kit: Kit) -> void:
	# a cage of rebar and chain-link, door chained shut
	for i in 9:
		var t := i / 8.0
		kit.box("metal", Vector3(-1.4 + t * 2.8, 1.2, -1.2), Vector3(0.04, 2.4, 0.04), 0)
		kit.box("metal", Vector3(-1.4 + t * 2.8, 1.2, 1.2), Vector3(0.04, 2.4, 0.04), 0)
		kit.box("metal", Vector3(-1.4, 1.2, -1.2 + t * 2.4), Vector3(0.04, 2.4, 0.04), 0)
		kit.box("metal", Vector3(1.4, 1.2, -1.2 + t * 2.4), Vector3(0.04, 2.4, 0.04), 0)
	kit.box("metal", Vector3(0, 2.42, 0), Vector3(2.9, 0.06, 2.5), 0)
	kit.box("metal", Vector3(0, 0.03, 0), Vector3(2.9, 0.06, 2.5), 0)
	kit.solid_box(AABB(Vector3(-1.45, 0, -1.25), Vector3(0.1, 2.4, 2.5)))
	kit.solid_box(AABB(Vector3(1.35, 0, -1.25), Vector3(0.1, 2.4, 2.5)))
	kit.solid_box(AABB(Vector3(-1.45, 0, -1.25), Vector3(2.9, 2.4, 0.1)))
	kit.solid_box(AABB(Vector3(-1.45, 0, 1.15), Vector3(2.9, 2.4, 0.1)))
	kit.box("metal", Vector3(0.3, 1.1, 1.25), Vector3(0.3, 0.3, 0.06), 0)

static func _garage(kit: Kit, d: Dictionary) -> void:
	# a two-storey parking deck: the market lives underneath, sandbags and scrap across its open sides
	var w := float(d.get("w", 30))
	var dd := float(d.get("d", 26))
	var hw := w * 0.5
	var hd := dd * 0.5
	kit.box("concrete", Vector3(0, 0.06, 0), Vector3(w, 0.12, dd), 1)
	for ix in 5:
		for iz in 4:
			var x := -hw + 1.0 + ix * (w - 2.0) / 4.0
			var z := -hd + 1.0 + iz * (dd - 2.0) / 3.0
			kit.box("concrete", Vector3(x, 1.75, z), Vector3(0.6, 3.5, 0.6), 1)
			kit.box("concrete", Vector3(x, 5.25, z), Vector3(0.6, 3.5, 0.6), 0)
	kit.box("concrete_dk", Vector3(0, 3.65, 0), Vector3(w, 0.3, dd), 2)
	kit.box("concrete_dk", Vector3(0, 7.1, 0), Vector3(w, 0.3, dd), 2)
	for sd in [-1.0, 1.0]:
		kit.box("concrete", Vector3(0, 4.3, sd * hd), Vector3(w, 1.0, 0.25), 0)
		kit.box("concrete", Vector3(sd * hw, 4.3, 0), Vector3(0.25, 1.0, dd), 0)
	# the barricade: three sides closed, a gate on the south
	for side in [[Vector3(0, 0, -hd), Vector3(1, 0, 0), w], [Vector3(-hw, 0, 0), Vector3(0, 0, 1), dd], [Vector3(hw, 0, 0), Vector3(0, 0, 1), dd]]:
		var c: Vector3 = side[0]
		var u: Vector3 = side[1]
		var l: float = side[2]
		var n := int(l / 2.0)
		for i in n:
			var p: Vector3 = c + u * (-l * 0.5 + (i + 0.5) * l / n)
			kit.box(["tin", "tin_red", "plank_v", "tin_teal"][i % 4], p + Vector3(0, 1.0, 0), Vector3(absf(u.x) * l / n + 0.12, 2.0, absf(u.z) * l / n + 0.12), 1)
	for i in 6:
		var x := -hw + 1.5 + i * 2.2 if i < 3 else hw - 1.5 - (i - 3) * 2.2
		kit.box("canvas", Vector3(x, 0.45, hd), Vector3(2.0, 0.9, 0.7), 1)

# (build 47: "make tents better") a wall tent, not a paper fold: the canvas comes down off the ridge and breaks to
# short, steeper walls, its eaves run past the poles, the A-poles cross above the ridge at each end, guy lines out to
# stakes, patches sewn on, the front flaps pinned back on the sides, and a bedroll and a pack inside
static func _tent(kit: Kit, d := {}) -> void:
	var l := 3.6
	var w := 2.8
	var h := 2.15
	var hw := w * 0.5
	var glass := String(d.get("style", "")) == "glass"
	var cv := "canvas"
	# the break between roof and wall
	var bx := hw * 0.82
	var by := 0.75
	var pan := func(m: String, a: Vector2, c: Vector2, ll: float, zc := 0.0) -> void:
		var dv := c - a
		kit.box(m, Vector3((a.x + c.x) * 0.5, (a.y + c.y) * 0.5, zc), Vector3(dv.length(), 0.035, ll), 0, Basis(Vector3.BACK, atan2(dv.y, dv.x)))
	for sd in [-1.0, 1.0]:
		pan.call(cv, Vector2(0, h), Vector2(sd * bx, by), l + 0.5)
		pan.call(cv, Vector2(sd * bx, by), Vector2(sd * hw, 0.02), l)
		# the hem pegged down along the bottom
		kit.box("log", Vector3(sd * hw, 0.03, 0), Vector3(0.05, 0.05, l), 0)
	# patches: a square of another cloth sewn on here and there
	for k in 3:
		var sd := -1.0 if k % 2 == 0 else 1.0
		var t := 0.35 + k * 0.17
		var pc := Vector2(0, h).lerp(Vector2(sd * bx, by), t)
		var pm: String = "canvas_green" if glass else ["hide", "canvas_red", "cloth_white"][k]
		kit.box(pm, Vector3(pc.x + sd * 0.02, pc.y + 0.02, -l * 0.3 + k * 0.6), Vector3(0.45, 0.04, 0.5 + k * 0.1), 0, Basis(Vector3.BACK, atan2(by - h, sd * bx)))
	# the ridge pole, and the A-poles crossing over it at each end
	kit.cyl("log", Vector3(0, h + 0.02, -l * 0.5 - 0.35), 0.045, 0.045, l + 0.7, 6, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for ez in [-l * 0.5 - 0.15, l * 0.5 + 0.15]:
		for sd in [-1.0, 1.0]:
			kit.pole("log", Vector3(sd * hw * 0.92, -0.1, ez), Vector3(-sd * 0.22, h + 0.3, ez), 0.04)
	# the back, closed; the front gable over the door, and its two flaps pinned back against the walls
	kit.tri2(cv, Vector3(-hw, 0, -l * 0.5), Vector3(hw, 0, -l * 0.5), Vector3(0, h, -l * 0.5))
	kit.tri2(cv, Vector3(-bx, by, -l * 0.5), Vector3(bx, by, -l * 0.5), Vector3(0, h, -l * 0.5))
	kit.tri2(cv, Vector3(-hw * 0.45, h * 0.72, l * 0.5), Vector3(hw * 0.45, h * 0.72, l * 0.5), Vector3(0, h, l * 0.5))
	for sd in [-1.0, 1.0]:
		kit.tri2(cv, Vector3(sd * hw * 0.45, h * 0.72, l * 0.5), Vector3(sd * hw, 0.05, l * 0.5), Vector3(sd * (hw + 0.1), 0.15, l * 0.5 - 0.75))
		kit.pole("log", Vector3(sd * (hw + 0.12), 0.9, l * 0.5 - 0.35), Vector3(sd * (hw + 0.15), 0.95, l * 0.5 - 0.3), 0.02)
	# inside: a groundsheet, a bedroll, a pack against the back
	kit.box("dark", Vector3(0, 0.015, 0), Vector3(w - 0.3, 0.02, l - 0.2), 0)
	kit.cyl("hide" if not glass else "cloth_white", Vector3(-0.85, 0.18, -l * 0.5 + 0.4), 0.17, 0.17, 2.4, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.box("army", Vector3(0.7, 0.3, -l * 0.5 + 0.45), Vector3(0.45, 0.6, 0.3), 0)
	kit.box("army_dk", Vector3(0.7, 0.62, -l * 0.5 + 0.45), Vector3(0.4, 0.08, 0.28), 0)
	# guy lines out to stakes: off the ridge ends and off the eaves
	for e in [[Vector3(0, h + 0.05, -l * 0.5 - 0.3), Vector3(0, 0, -l * 0.5 - 1.6)], [Vector3(0, h + 0.05, l * 0.5 + 0.3), Vector3(0, 0, l * 0.5 + 1.6)],
			[Vector3(-bx, by, -l * 0.3), Vector3(-hw - 1.1, 0, -l * 0.3)], [Vector3(-bx, by, l * 0.3), Vector3(-hw - 1.1, 0, l * 0.3)],
			[Vector3(bx, by, -l * 0.3), Vector3(hw + 1.1, 0, -l * 0.3)], [Vector3(bx, by, l * 0.3), Vector3(hw + 1.1, 0, l * 0.3)]]:
		kit.pole("straw", e[0], e[1] + Vector3(0, 0.25, 0), 0.008)
		kit.pole("log", (e[1] as Vector3) + Vector3(0, -0.1, 0), (e[1] as Vector3) + Vector3(0, 0.28, 0), 0.025)
	if glass:
		# the Children's: green glass hung at the door on wire, a sun daubed on the gable in glowing paint
		for k in 5:
			kit.box("glass_green", Vector3(-0.5 + k * 0.25, h * 0.62 - fmod(k * 0.13, 0.2), l * 0.5 + 0.05), Vector3(0.07, 0.14, 0.01), 0, Basis(Vector3.BACK, k * 0.5))
		kit.cyl("glow", Vector3(0, h * 0.84, l * 0.5 + 0.02), 0.13, 0.13, 0.01, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
	if d.has("yaw"):
		# (build 104: turned any way, its solid can't be a box squared to the map, whose corners stood out in the air) its
		# two slopes and its back stop you, and the door is open
		for sd in [-1.0, 1.0]:
			var dv := Vector2(sd * hw, 0.0) - Vector2(0, h)
			kit.shape(Vector3(sd * hw * 0.5 + sd * 0.12, h * 0.5, 0), Vector3(dv.length(), 0.12, l), Basis(Vector3.BACK, atan2(dv.y, dv.x)))
		kit.shape(Vector3(0, 0.6, -l * 0.5), Vector3(w * 0.8, 1.2, 0.12))
	else:
		kit.solid_box(AABB(Vector3(-hw * 0.9, 0, -l * 0.5), Vector3(w * 0.9, h * 0.8, l)))

static func _shrine(kit: Kit) -> void:
	# a cairn of fused green glass dragged up out of the Bowl, hung with dosimeters like prayer bells
	kit.box("concrete_dk", Vector3(0, 0.3, 0), Vector3(3.0, 0.6, 2.0), 1)
	_shards(kit, {"seed": 77}, Vector3(0, 0.6, 0), 1.6)
	for i in 5:
		kit.box("metal", Vector3(-1.2 + i * 0.6, 1.9 + sin(i) * 0.2, 0.9), Vector3(0.12, 0.18, 0.05), 0)
	kit.box("log", Vector3(-1.5, 1.2, 0.9), Vector3(0.1, 2.4, 0.1), 0)
	kit.box("log", Vector3(1.5, 1.2, 0.9), Vector3(0.1, 2.4, 0.1), 0)
	kit.box("log", Vector3(0, 2.35, 0.9), Vector3(3.1, 0.08, 0.08), 0)

static func _banner(kit: Kit) -> void:
	kit.cyl("log", Vector3.ZERO, 0.06, 0.05, 4.2, 5, 0)
	kit.box("log", Vector3(0, 4.0, 0), Vector3(1.4, 0.05, 0.05), 0)
	kit.box("canvas_green", Vector3(0, 3.0, 0.03), Vector3(1.2, 2.0, 0.03), 0)
	kit.box("glow", Vector3(0, 3.2, 0.06), Vector3(0.35, 0.35, 0.02), 0)

static func _blockhouse(kit: Kit, d: Dictionary) -> void:
	var w := float(d.get("w", 10))
	var dd := float(d.get("d", 8))
	var hw := w * 0.5
	var hd := dd * 0.5
	var h := 3.4
	var ft := 0.8 + float(d.get("_sink", 0.0))
	kit.box("concrete_dk", Vector3(0, -ft * 0.5, 0), Vector3(w + 0.6, ft, dd + 0.6), 1)
	kit.box("concrete", Vector3(0, 0.06, 0), Vector3(w - 0.3, 0.12, dd - 0.3), 1)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), h, [], 0.5)
	_wall(kit, "concrete", Vector3(-hw, 0, -hd + 0.25), Vector3(-hw, 0, hd - 0.25), h, [], 0.5)
	_wall(kit, "concrete", Vector3(hw, 0, -hd + 0.25), Vector3(hw, 0, hd - 0.25), h, [], 0.5)
	_wall(kit, "concrete", Vector3(-hw, 0, hd), Vector3(hw, 0, hd), h, [[0.0, 1.8, 0.0, 2.3]], 0.5)
	kit.box("concrete", Vector3(0, h + 0.25, 0), Vector3(w + 0.4, 0.5, dd + 0.4), 0)
	ValleyDress.bunker(kit, d, hw + 0.25, hd + 0.25, h)
	# the blast door, rolled aside on its track
	kit.cyl("metal", Vector3(2.2, 0.05, hd + 0.4), 1.25, 1.25, 0.35, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.box("metal", Vector3(0.6, 0.06, hd + 0.4), Vector3(4.0, 0.12, 0.3), 0)
	kit.box("paint", Vector3(0, 2.7, hd + 0.27), Vector3(2.6, 0.5, 0.04), 0)
	# inside: the launch console, dead screens, a locker
	kit.box("metal", Vector3(0, 0.55, -hd + 0.9), Vector3(4.2, 1.1, 0.8), 1)
	kit.box("glass", Vector3(0, 1.45, -hd + 0.55), Vector3(4.0, 0.7, 0.06), 0, Basis(Vector3.RIGHT, -0.25))
	kit.box("glow", Vector3(-1.3, 1.12, -hd + 0.75), Vector3(0.18, 0.04, 0.12), 0)
	kit.box("red", Vector3(1.3, 1.12, -hd + 0.75), Vector3(0.18, 0.04, 0.12), 0)
	kit.box("metal", Vector3(-hw + 0.6, 1.0, 0.5), Vector3(0.6, 2.0, 1.4), 1)
	kit.cyl("metal", Vector3(hw - 1.0, h + 0.5, -hd + 1.0), 0.06, 0.06, 4.0, 5, 0)

static func _silo(kit: Kit) -> void:
	# the silo's cap: a concrete ring and the great split hatch, one leaf raised; vents and a stair down that ends in rubble
	kit.cyl("concrete", Vector3(0, -0.4, 0), 6.5, 6.5, 1.2, 24, 0)
	kit.solid_box(AABB(Vector3(-4.6, -0.4, -4.6), Vector3(9.2, 1.2, 9.2)))
	kit.cyl("metal", Vector3(0, 0.8, 0), 4.6, 4.6, 0.15, 24, 0)
	kit.box("metal", Vector3(-2.3, 0.98, 0), Vector3(4.6, 0.2, 9.0), 0)
	kit.box("metal", Vector3(2.0, 3.2, 0), Vector3(0.25, 5.0, 8.6), 0, Basis(Vector3.BACK, 0.28))
	kit.box("dark", Vector3(2.3, 0.97, 0), Vector3(4.2, 0.04, 8.4), 0)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		kit.box("concrete_dk", Vector3(cos(a) * 7.6, 0.6, sin(a) * 7.6), Vector3(1.2, 1.2, 1.2), 1)
		kit.box("metal", Vector3(cos(a) * 7.6, 1.25, sin(a) * 7.6), Vector3(1.0, 0.1, 1.0), 0)
	kit.box("red", Vector3(0, 0.88, -5.2), Vector3(6.0, 0.02, 0.3), 0)
	# (build 47: "make the hatch visible to go down") the crew's access hatch on the cap's rim: a striped coaming, its
	# lid thrown back, the ladder's rails standing up out of the dark with a grab loop, a red lamp on a post
	var hz := -5.8
	for k in 8:
		var a := k * TAU / 8.0
		kit.box("ochre" if k % 2 == 0 else "dark", Vector3(cos(a) * 0.62, 1.0, hz + sin(a) * 0.62), Vector3(0.5, 0.36, 0.12), 0, Basis(Vector3.UP, -a + PI * 0.5))
	kit.cyl("dark", Vector3(0, 0.82, hz), 0.56, 0.56, 0.36, 16, 0)
	kit.cyl("metal", Vector3(0, 1.75, hz + 0.75), 0.6, 0.6, 0.08, 16, 0, Basis(Vector3.RIGHT, -1.35))
	kit.box("metal_dk", Vector3(0, 1.2, hz + 0.66), Vector3(0.3, 0.1, 0.1), 0)
	for sx in [-0.22, 0.22]:
		kit.pole("metal", Vector3(sx, 0.4, hz), Vector3(sx, 2.0, hz), 0.025)
	kit.pole("metal", Vector3(-0.22, 2.0, hz), Vector3(0.22, 2.0, hz), 0.025)
	for k in 3:
		kit.pole("metal", Vector3(-0.22, 1.3 + k * 0.25, hz), Vector3(0.22, 1.3 + k * 0.25, hz), 0.018)
	kit.pole("metal_dk", Vector3(0.9, 0.85, hz - 0.3), Vector3(0.9, 2.3, hz - 0.3), 0.04)
	kit.cyl("red", Vector3(0.9, 2.3, hz - 0.3), 0.09, 0.07, 0.16, 8, 0)
	kit.lamps.append([Vector3(0.9, 2.2, hz - 0.6), Color(1.0, 0.25, 0.15), 5.0])

# ---------------------------------------------------------------- build 39: under the ground
# Interiors dug below a site (Silo 9's shaft, Haven 7's halls): a piece set deep under the place, reached from it by
# a stair or a ladder (the story layer's points take you down and back). Everything down there has a collider of its
# own: none of it goes into the region's solid columns, which stand up from far below to the top of each solid.
const SILO_DEPTH := 30.0
const H7 := Vector2(-360.0, 412.0)
const H7_DEPTH := 24.0

# where the dug-out places are: [x0, x1, z0, z1, floor] (the floor worked out from the ground once it's loaded)
static var _unders: Array = []
static func under_floor(p: Vector3) -> float:
	if Game.area != "world":
		return -INF
	if _unders.is_empty():
		var sf := Game.height(1164, -790) - SILO_DEPTH
		var hf := Game.height(H7.x, H7.y - 2.0) - H7_DEPTH
		_unders = [[1164.0 - 8.0, 1164.0 + 21.0, -790.0 - 8.0, -790.0 + 8.0, sf], [H7.x - 6.0, H7.x + 42.0, H7.y - 7.5, H7.y + 7.5, hf],
			[HL.x - 16.0, HL.x + 56.0, HL.y - 20.0, HL.y + 18.0, HL_Y]]
	for u in _unders:
		if p.x > float(u[0]) and p.x < float(u[1]) and p.z > float(u[2]) and p.z < float(u[3]) and p.y > float(u[4]) - 3.0 and p.y < float(u[4]) + SILO_DEPTH:
			return float(u[4])
	return -INF

# a room: floor, ceiling and four walls round a centre on its floor, with gaps where doors go ([side, along, width])
static func _room(kit: Kit, c: Vector3, w: float, d: float, h: float, m: String, doors := [], floor_m := "concrete_dk") -> void:
	kit.box(floor_m, c + Vector3(0, -0.15, 0), Vector3(w + 0.6, 0.3, d + 0.6), 2)
	kit.box("concrete_dk", c + Vector3(0, h + 0.2, 0), Vector3(w + 0.6, 0.4, d + 0.6), 2)
	for side in ["n", "s", "e", "w"]:
		var along_x: bool = side == "n" or side == "s"
		var ln: float = w if along_x else d
		var off := Vector3.ZERO
		match side:
			"n": off = Vector3(0, 0, -d * 0.5 - 0.15)
			"s": off = Vector3(0, 0, d * 0.5 + 0.15)
			"e": off = Vector3(w * 0.5 + 0.15, 0, 0)
			"w": off = Vector3(-w * 0.5 - 0.15, 0, 0)
		var gaps: Array = []
		for dr in doors:
			if String(dr[0]) == side:
				gaps.append([float(dr[1]) - float(dr[2]) * 0.5, float(dr[1]) + float(dr[2]) * 0.5])
		gaps.sort_custom(func(a, b): return a[0] < b[0])
		var s := -ln * 0.5 - 0.3
		var segs: Array = []
		for gp in gaps:
			if gp[0] > s:
				segs.append([s, gp[0]])
			s = gp[1]
		segs.append([s, ln * 0.5 + 0.3])
		for sg in segs:
			var mid: float = (float(sg[0]) + float(sg[1])) * 0.5
			var sl: float = float(sg[1]) - float(sg[0])
			kit.box(m, c + off + (Vector3(mid, h * 0.5, 0) if along_x else Vector3(0, h * 0.5, mid)), Vector3(sl, h, 0.3) if along_x else Vector3(0.3, h, sl), 2)
		for gp in gaps:
			var mid2: float = (float(gp[0]) + float(gp[1])) * 0.5
			var gl: float = float(gp[1]) - float(gp[0])
			kit.box(m, c + off + (Vector3(mid2, 2.5 + (h - 2.5) * 0.5, 0) if along_x else Vector3(0, 2.5 + (h - 2.5) * 0.5, mid2)), Vector3(gl, h - 2.5, 0.3) if along_x else Vector3(0.3, h - 2.5, gl), 2)

# a corridor along x from a to b (on its floor), w wide, h high
static func _corridor(kit: Kit, a: float, b: float, z: float, w: float, h: float, m: String) -> void:
	var cx := (a + b) * 0.5
	var ln := absf(b - a)
	kit.box("concrete_dk", Vector3(cx, -0.15, z), Vector3(ln, 0.3, w + 0.6), 2)
	kit.box("concrete_dk", Vector3(cx, h + 0.2, z), Vector3(ln, 0.4, w + 0.6), 2)
	for s in [-1.0, 1.0]:
		kit.box(m, Vector3(cx, h * 0.5, z + s * (w * 0.5 + 0.15)), Vector3(ln, h, 0.3), 2)
	for i in int(ln / 4.0):
		kit.lamps.append([Vector3(a + 2.0 + i * 4.0 * signf(b - a), h - 0.3, z), Color(1.0, 0.85, 0.6), 5.0])
		kit.box("warm", Vector3(a + 2.0 + i * 4.0 * signf(b - a), h - 0.05, z), Vector3(0.5, 0.06, 0.18), 0)

# a body long dead, slumped against a wall or lying where it fell
# an old chest stood in a room as furnishing: a container too, unless it's the look of one already counted (a
# placed chest, a home's own store)
static func _deco_chest(n: Node3D) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or Game.main == null or Game.area != "world":
		return
	var p := n.global_position
	for c in Game.W.get_or_add("chests", []):
		if Vector2(float(c.x) - p.x, float(c.z) - p.z).length() < 1.2 and absf(float(c.get("y", p.y)) - p.y) < 1.6:
			return
	for q in Game.W.get("points", []):
		if String(q.get("id", "")).begins_with("home:") and Vector2(float(q.x) - p.x, float(q.z) - p.z).length() < 1.5:
			return
	var id := "deco_%d_%d_%d" % [roundi(p.x * 2.0), roundi(p.y * 2.0), roundi(p.z * 2.0)]
	var c := {"id": id, "tier": "common", "x": p.x, "z": p.z, "y": p.y + 0.2, "name": "Old Chest", "_k": "chest"}
	Game.W.chests.append(c)
	if Game.main.get("objects"):
		Game.main.objects.add_dynamic(c)

# a body's pockets: a container where it lies, named for what it is, its id from where it is (the same every load)
static func _remains_chest(n: Node3D) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or Game.main == null:
		return
	var p := n.global_position
	var id := "rem_%d_%d_%d" % [roundi(p.x * 2.0), roundi(p.y * 2.0), roundi(p.z * 2.0)]
	for c in Game.W.get_or_add("chests", []):
		if String(c.id) == id:
			return
	var c := {"id": id, "tier": "common", "x": p.x, "z": p.z, "y": p.y + 0.2, "name": "Remains", "_k": "chest"}
	Game.W.chests.append(c)
	if Game.main.get("objects"):
		Game.main.objects.add_dynamic(c)

static func _bones(kit: Kit, p: Vector3, yaw: float, sitting := true) -> void:
	# (build 53) a body, not a pile of boxes: one of the long dead, built when the place is (Kit.corpses), and searchable
	kit.corpses.append([p, yaw, sitting])
	return
	var b := Basis(Vector3.UP, yaw)
	var f := b * Vector3(0, 0, 1)
	var r := b * Vector3(1, 0, 0)
	if sitting:
		kit.box("bone", p + Vector3(0, 0.55, 0) - f * 0.1, Vector3(0.28, 0.5, 0.16), 0, b * Basis(Vector3.RIGHT, -0.25))
		kit.box("bone", p + Vector3(0, 0.95, 0) - f * 0.02, Vector3(0.17, 0.2, 0.2), 0, b)
		for s in [-1.0, 1.0]:
			kit.box("bone", p + Vector3(0, 0.12, 0) + f * 0.3 + r * s * 0.12, Vector3(0.08, 0.08, 0.6), 0, b)
			kit.box("bone", p + Vector3(0, 0.45, 0) + r * s * 0.2 + f * 0.1, Vector3(0.06, 0.4, 0.06), 0, b * Basis(Vector3.RIGHT, 0.6))
		kit.box("army_dk", p + Vector3(0, 0.5, 0) - f * 0.08, Vector3(0.34, 0.45, 0.2), 0, b * Basis(Vector3.RIGHT, -0.25))
	else:
		kit.box("bone", p + Vector3(0, 0.08, 0), Vector3(0.3, 0.12, 0.6), 0, b)
		kit.box("bone", p + Vector3(0, 0.1, 0) + f * 0.45, Vector3(0.17, 0.18, 0.2), 0, b)
		kit.box("army_dk", p + Vector3(0, 0.1, 0), Vector3(0.36, 0.1, 0.62), 0, b)
		for s in [-1.0, 1.0]:
			kit.box("bone", p + Vector3(0, 0.05, 0) - f * 0.6 + r * s * 0.12, Vector3(0.07, 0.07, 0.7), 0, b)

# a bank of consoles along a wall: desks, screens lit, switches
static func _consoles(kit: Kit, a: Vector3, n: int, step: Vector3, face: float, lit := true) -> void:
	var b := Basis(Vector3.UP, face)
	for i in n:
		var p := a + step * i
		kit.box("metal_dk", p + Vector3(0, 0.45, 0), (b * Vector3(1.2, 0.9, 0.7)).abs(), 2)
		kit.box("steel_blue", p + Vector3(0, 0.92, 0), (b * Vector3(1.2, 0.06, 0.72)).abs(), 0)
		var back := b * Vector3(0, 0, -0.3)
		kit.box("metal_dk", p + back + Vector3(0, 1.35, 0), (b * Vector3(1.1, 0.8, 0.12)).abs(), 0)
		if lit and i % 3 != 2:
			# a dark screen with a few lines of green text on it
			kit.box("dark", p + back + Vector3(0, 1.38, 0) + b * Vector3(0, 0, 0.065), (b * Vector3(0.8, 0.5, 0.02)).abs(), 0)
			for t in 4:
				kit.box("glow", p + back + Vector3(0, 1.52 - t * 0.09, 0) + b * Vector3(-0.08 * (t % 2), 0, 0.078), (b * Vector3(0.5 - 0.1 * (t % 3), 0.025, 0.01)).abs(), 0)
		for k in 4:
			kit.box("red" if (i + k) % 3 == 0 else "glow", p + Vector3(0, 0.95, 0) + b * Vector3(-0.4 + k * 0.25, 0, 0.15), Vector3(0.05, 0.03, 0.05), 0)

# Silo 9's shaft: thirty metres of concrete round the bird, rings of catwalk, the launch crew's room off its foot
static func _silo_shaft(kit: Kit) -> void:
	var R := 6.6
	var H := SILO_DEPTH - 2.0
	kit.box("concrete_dk", Vector3(0, -0.15, 0), Vector3(R * 2.2, 0.3, R * 2.2), 2)
	kit.box("concrete_dk", Vector3(0, H + 0.3, 0), Vector3(R * 2.2, 0.6, R * 2.2), 2)
	for i in 20:
		var a := i * TAU / 20.0
		if i == 0:
			# the way through to the crew room
			kit.box("concrete", Vector3(cos(a) * (R + 0.3), 2.6 + (H - 2.6) * 0.5, sin(a) * (R + 0.3)), Vector3(0.6, H - 2.6, 2.2), 2, Basis(Vector3.UP, -a))
			continue
		kit.box("concrete", Vector3(cos(a) * (R + 0.3), H * 0.5, sin(a) * (R + 0.3)), Vector3(0.6, H, 2.2), 2, Basis(Vector3.UP, -a))
	# (build 47) the stencil you're sent to read, on the bird's flank at eye height, facing the walk round it
	var sa := atan2(0.42, 2.3)
	var sb := Basis(Vector3.UP, PI * 0.5 - sa)
	kit.box("red", Vector3(cos(sa) * 1.27, 2.1, sin(sa) * 1.27), Vector3(0.9, 0.5, 0.02), 0, sb)
	for k in 3:
		kit.box("dark", Vector3(cos(sa) * 1.285, 1.9 + k * 0.11 - 0.3, sin(sa) * 1.285), Vector3(0.7 - k * 0.15, 0.05, 0.01), 0, sb)
	# the bird: white, banded, its fins on the stand, its nose up in the dark
	kit.cyl("concrete_dk", Vector3(0, 0, 0), 2.4, 2.4, 0.8, 20, 2)
	kit.cyl("paint_white", Vector3(0, 0.8, 0), 1.25, 1.25, 18.0, 20, 2)
	kit.cone("paint_white", Vector3(0, 18.8, 0), 1.25, 4.5, 20)
	for y in [3.0, 9.5, 16.0]:
		kit.cyl("dark", Vector3(0, y, 0), 1.28, 1.28, 0.35, 20, 0)
	kit.box("red", Vector3(0, 12.0, 1.27), Vector3(0.9, 2.4, 0.02), 0)
	for k in 4:
		var fa := k * TAU / 4.0 + PI * 0.25
		kit.box("paint_white", Vector3(cos(fa) * 1.7, 2.2, sin(fa) * 1.7), Vector3(0.12, 2.6, 1.1), 0, Basis(Vector3.UP, -fa + PI * 0.5))
	# catwalk rings with their gantry arms to the bird; red lamps round the foot, white up the walls
	for cy in [9.0, 18.0]:
		for i in 20:
			var a := i * TAU / 20.0
			kit.box("metal", Vector3(cos(a) * (R - 0.8), cy, sin(a) * (R - 0.8)), Vector3(1.4, 0.08, 2.1), 0, Basis(Vector3.UP, -a))
			kit.pole("metal", Vector3(cos(a) * (R - 1.45), cy, sin(a) * (R - 1.45)), Vector3(cos(a) * (R - 1.45), cy + 1.1, sin(a) * (R - 1.45)), 0.025)
		for ga in [0.6, 2.7, 4.6]:
			kit.box("metal_dk", Vector3(cos(ga) * 3.5, cy, sin(ga) * 3.5), Vector3(4.6, 0.25, 0.5), 0, Basis(Vector3.UP, -ga))
		kit.lamps.append([Vector3(-R + 1.0, cy + 2.0, 0), Color(0.85, 0.9, 1.0), 9.0])
		kit.lamps.append([Vector3(R - 1.0, cy + 2.0, 0.5), Color(0.85, 0.9, 1.0), 9.0])
	for i in 4:
		var a := i * TAU / 4.0 + 0.8
		kit.lamps.append([Vector3(cos(a) * (R - 0.6), 3.4, sin(a) * (R - 0.6)), Color(1.0, 0.18, 0.1), 7.0])
		kit.box("red", Vector3(cos(a) * (R - 0.05), 3.4, sin(a) * (R - 0.05)), Vector3(0.3, 0.3, 0.3), 0)
	# the rubble the cap's stair ends in, come down the shaft (build 42: in broken lumps, not grey cubes), in two
	# heaps against the wall out of the way of the walk round the bird
	for i in 14:
		var ha := 2.2 + (i % 2) * 2.4 + sin(i * 2.3) * 0.35
		var rr := 5.0 + fmod(i * 0.61, 0.9)
		var rp := Vector3(cos(ha) * rr, 0.0, sin(ha) * rr)
		var s := 0.3 + fmod(i * 0.37, 0.4)
		for k in 3:
			var bb := Basis.from_euler(Vector3(sin(i * 1.7 + k) * 0.5, i * 0.9 + k * 1.3, cos(i * 2.3 + k) * 0.5))
			kit.box("concrete_dk" if k != 1 else "rock", rp + Vector3(sin(k * 2.1 + i) * s * 0.4, s * (0.25 + k * 0.12), cos(k * 1.7 + i) * s * 0.4), Vector3(s * (1.2 - k * 0.25), s * (0.7 - k * 0.12), s * (0.9 - k * 0.15)), 0, bb)
	# the floor: a yellow-and-black ring painted round the stand, scuffed; cable runs from the stand to the crew
	# passage; a dark stain where the water comes in; pipes and conduit up the walls
	for i in 24:
		var a := i * TAU / 24.0
		kit.box("ochre" if i % 2 == 0 else "dark", Vector3(cos(a) * 2.95, 0.012, sin(a) * 2.95), Vector3(0.18, 0.012, 0.78), 0, Basis(Vector3.UP, -a))
	for k in 3:
		kit.box("dark", Vector3(4.6, 0.04, -0.4 + k * 0.18), Vector3(4.2, 0.06, 0.07), 0)
	kit.box("burnt", Vector3(-3.4, 0.008, -2.6), Vector3(2.6, 0.01, 1.8), 0, Basis(Vector3.UP, 0.6))
	for a in [0.9, 2.4, 3.9, 5.2]:
		var wp := Vector3(cos(a) * (R - 0.15), 0, sin(a) * (R - 0.15))
		kit.cyl("metal_dk", wp, 0.09, 0.09, H - 0.5, 8, 0)
		kit.cyl("rust", wp + Vector3(cos(a + 0.12) * 0.0, 0, 0) + Vector3(-sin(a) * 0.3, 0, cos(a) * 0.3), 0.05, 0.05, H - 0.5, 6, 0)
	# the passage and the crew room: consoles, the status board, lockers, the crew that never left
	_corridor(kit, R + 0.2, 9.6, 0.0, 2.2, 2.6, "concrete")
	_room(kit, Vector3(14.6, 0, 0), 10.0, 7.0, 3.0, "concrete", [["w", 0.0, 2.2]])
	_consoles(kit, Vector3(11.2, 0, -2.9), 4, Vector3(1.4, 0, 0), 0.0)
	kit.box("dark", Vector3(19.55, 1.7, 0), Vector3(0.1, 1.6, 5.2), 0)
	for i in 10:
		kit.box("red" if i in [2, 7] else "glow", Vector3(19.48, 1.3 + (i / 5) * 0.7, -2.0 + (i % 5) * 1.0), Vector3(0.04, 0.1, 0.16), 0)
	kit.lamps.append([Vector3(17.0, 2.5, -2.0), Color(1.0, 0.9, 0.75), 7.0])
	for i in 4:
		kit.box("steel_blue", Vector3(10.4 + i * 0.7, 1.0, 3.2), Vector3(0.65, 2.0, 0.5), 2)
	_bones(kit, Vector3(12.0, 0, -1.8), PI, true)
	_bones(kit, Vector3(16.5, 0, 1.2), 2.4, false)
	# the ladder home: up a tube in the room's east end
	for s in [-0.3, 0.3]:
		kit.box("metal", Vector3(19.3, 1.5, s), Vector3(0.06, 3.0, 0.06), 0)
	for i in 8:
		kit.box("metal", Vector3(19.3, 0.3 + i * 0.36, 0), Vector3(0.05, 0.04, 0.6), 0)
	kit.lamps.append([Vector3(14.6, 2.6, 0), Color(1.0, 0.86, 0.66), 8.0])
	kit.lamps.append([Vector3(11.5, 1.6, -2.3), Color(0.4, 1.0, 0.6), 3.0])

# Haven 7's door: a concrete portal set in the slope, the cog door rolled aside on its track, a decontamination
# arch; the door faces +z here (it's turned to face down the hill)
# (build 51: "Haven 7 I can walk into the vault and clip through. Fix this and the exterior. Make the entrance more
# realistic than clicking the ground.") The old front was a concrete block with no body to it, a round door painted on
# its face and a ring on the ground to click. Now: a headwall of poured concrete set into the hillside (rock and
# earth banked round it and over its top), solid all through, with a real round mouth in it: a ringed collar with
# its hazard band, a short lined tunnel into the hill, and at its end the great cog door on its track, rolled aside
# just far enough to leave a dark crack to squeeze through. You walk into the mouth, up to the crack, and go in there.
# Front to +Z; the ground at the mouth is 0.
# (build 51) the hill cut back for it: a level apron in front of the headwall, and the ground taken down out of the
# tunnel (its sides and back are inside the concrete). The apron's level is the ground's own where the site stands,
# so the door's height doesn't move.
static func h7_carve(g) -> void:
	var hm: PackedFloat32Array = g.hm
	var ix0 := int(H7.x) - int(g.x0)
	var iz0 := int(H7.y) - int(g.z0)
	var g0: float = g.height(H7.x, H7.y - 2.0)
	for dz in range(-10, 7):
		for dxx in range(-12, 13):
			var ix := ix0 + dxx
			var iz := iz0 + dz
			if ix < 0 or iz < 0 or ix >= g.hw or iz >= g.hd:
				continue
			var i: int = iz * g.hw + ix
			var h: float = hm[i]
			var ax := absf(float(dxx))
			# the tunnel, into the hill (world +z is into it: the site is turned half round)
			if dz >= 0 and dz <= 5 and ax <= 3.6:
				hm[i] = minf(h, g0 - 0.1)
				continue
			# the apron: level, feathered out to the hill's own ground at its edges
			if dz < 1:
				var t := (1.0 - smoothstep(8.5, 12.0, ax)) * (1.0 - smoothstep(8.0, 10.0, -float(dz)))
				hm[i] = lerpf(h, g0, t)
	g.hm = hm

const H7_R := 2.6          # the mouth's radius; its middle is H7_R up
const H7_TUN := 3.2        # how deep the tunnel runs into the hill before the door
const H7_GAP := Vector2(-1.55, -3.0)   # where you stand at the crack (local x, z)
static func _haven7(kit: Kit) -> void:
	var R := H7_R
	var cy := R
	var wall_w := 17.0
	var wall_h := 8.6
	var th := H7_TUN + 0.6
	# the headwall: solid blocks round a square hole the collar rounds off
	kit.box("concrete", Vector3(-(wall_w * 0.5 + R) * 0.5, wall_h * 0.5 - 0.3, -th * 0.5), Vector3(wall_w * 0.5 - R, wall_h + 0.6, th), 2)
	kit.box("concrete", Vector3((wall_w * 0.5 + R) * 0.5, wall_h * 0.5 - 0.3, -th * 0.5), Vector3(wall_w * 0.5 - R, wall_h + 0.6, th), 2)
	kit.box("concrete", Vector3(0, (2.0 * R + wall_h) * 0.5, -th * 0.5), Vector3(2.0 * R + 0.02, wall_h - 2.0 * R, th), 2)
	# a cornice along the top, buttresses either side with their hazard bands
	kit.box("concrete_dk", Vector3(0, wall_h + 0.1, 0.15), Vector3(wall_w + 0.4, 0.5, 0.9), 0)
	for sx in [-1.0, 1.0]:
		kit.box("concrete_dk", Vector3(sx * (wall_w * 0.5 - 0.6), wall_h * 0.5 - 0.3, 0.45), Vector3(1.2, wall_h + 0.6, 0.9), 2)
		for i in 4:
			kit.box("ochre" if i % 2 == 0 else "dark", Vector3(sx * (wall_w * 0.5 - 0.6), 0.4 + i * 0.3, 0.91), Vector3(1.22, 0.3, 0.02), 0)
	# the round collar: an annulus of segments filling the hole's corners, a raised lip at the mouth, the hazard ring;
	# and the tunnel lined behind it the same way, the floor left clear
	var segs := 44
	for k in segs:
		var a0 := k * TAU / segs
		var am := a0 + TAU / segs * 0.5
		var dir := Vector2(cos(am), sin(am))
		var arc := TAU / segs * (R + 0.6) + 0.06
		var c := Vector3(dir.x * (R + 0.6), cy + dir.y * (R + 0.6), -0.3)
		if c.y < 0.25:
			continue
		var b := Basis(Vector3.BACK, am - PI * 0.5)
		kit.box("concrete", c, Vector3(arc, 1.2, 0.6), 2, b)
		kit.box("concrete_dk", Vector3(dir.x * (R + 0.1), cy + dir.y * (R + 0.1), 0.12), Vector3(TAU / segs * R + 0.05, 0.3, 0.3), 0, b)
		kit.box("ochre" if k % 2 == 0 else "dark", Vector3(dir.x * (R + 0.45), cy + dir.y * (R + 0.45), 0.02), Vector3(TAU / segs * (R + 0.45) + 0.04, 0.32, 0.04), 0, b)
		# the tunnel's lining, in two rings of panels with a rib between
		var tc := Vector3(dir.x * (R + 0.1), cy + dir.y * (R + 0.1), -H7_TUN * 0.5 - 0.3)
		if tc.y > 0.3:
			kit.box("concrete", tc, Vector3(TAU / segs * R + 0.08, 0.2, H7_TUN - 0.4), 2, b)
	for rz in [-1.2, -2.4]:
		for k in segs:
			var am2 := (k + 0.5) * TAU / segs
			var d2 := Vector2(cos(am2), sin(am2))
			var cc := Vector3(d2.x * (R - 0.02), cy + d2.y * (R - 0.02), rz)
			if cc.y > 0.3:
				kit.box("metal_dk", cc, Vector3(TAU / segs * R + 0.04, 0.12, 0.14), 0, Basis(Vector3.BACK, am2 - PI * 0.5))
	# the tunnel floor, scuffed concrete, a drain down its middle, the door's track across its end
	kit.box("concrete_dk", Vector3(0, 0.03, -H7_TUN * 0.5), Vector3(2.0 * R - 0.3, 0.06, H7_TUN + 0.4), 0)
	kit.box("dark", Vector3(0, 0.065, -H7_TUN * 0.5), Vector3(0.25, 0.01, H7_TUN), 0)
	kit.box("metal", Vector3(0.9, 0.08, -H7_TUN - 0.05), Vector3(7.5, 0.12, 0.3), 0)
	# the cog door at the tunnel's end, rolled right on its track to leave a crack on the left; steel, its teeth round
	# the rim, a great painted 7, and the dark of the hall behind the crack
	var dx := 1.75
	var dz := -H7_TUN - 0.45
	kit.cyl("metal", Vector3(dx, cy, dz), R - 0.05, R - 0.05, 0.8, 32, 2, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("metal_dk", Vector3(dx, cy, dz + 0.41), 1.6, 1.6, 0.04, 28, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("steel_blue", Vector3(dx, cy, dz + 0.43), 0.5, 0.5, 0.06, 20, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 14:
		var ca := k * TAU / 14.0
		kit.box("metal_dk", Vector3(dx + cos(ca) * (R - 0.15), cy + sin(ca) * (R - 0.15), dz), Vector3(0.36, 0.34, 0.86), 0, Basis(Vector3.BACK, ca))
	kit.box("ochre", Vector3(dx, cy + 0.65, dz + 0.45), Vector3(1.1, 0.22, 0.02), 0)
	kit.box("ochre", Vector3(dx + 0.15, cy - 0.15, dz + 0.45), Vector3(0.22, 1.5, 0.02), 0, Basis(Vector3.BACK, -0.35))
	# the dark of the hall behind the crack, wide enough that no daylight shows round it
	kit.box("dark", Vector3(0, cy, dz - 0.6), Vector3(2.0 * R + 1.6, 2.0 * R + 1.6, 0.1), 2)
	kit.box("dark", Vector3(-R - 0.3, cy, dz - 0.2), Vector3(0.1, 2.0 * R + 1.0, 0.9), 0)
	# the crack's edge: bent steel, a scrape down the frame where the door stuck
	kit.box("rust", Vector3(dx - R + 0.1, cy, dz + 0.42), Vector3(0.06, 2.2, 0.02), 0)
	# the hill banked round it and over it: rock, earth heaped on, the headwall's top half buried
	for s3 in [-1.0, 1.0]:
		kit.pile("rock", Vector2(s3 * (wall_w * 0.5 + 1.0), -1.2), 0.0, Vector3(2.6, 2.4, 3.0), s3 * 0.4, 0.15, 2)
		kit.pile("rock", Vector2(s3 * (wall_w * 0.5 + 0.4), 0.6), 0.0, Vector3(2.0, 1.6, 1.8), s3 * 1.1, 0.2, 2)
	kit.box("soil", Vector3(0, wall_h + 0.7, -2.2), Vector3(wall_w + 4.0, 1.8, 5.0), 0, Basis(Vector3.RIGHT, 0.32))
	# (build 53: "make Haven 7's entrance look like an entrance") set into the hill, not stood in front of it: the
	# hill heaped over the headwall and down its sides, wing walls running back into the slope either side, an
	# apron poured in front with its markings, floodlights on poles, and the Authority's number over the mouth
	for s4 in [-1.0, 1.0]:
		for i in 5:
			var wx: float = s4 * (wall_w * 0.5 + 0.9 + i * 1.7)
			var wz := 0.2 - i * 1.25
			var wh := maxf(1.0, wall_h - 0.4 - i * 1.6)
			kit.box("concrete", Vector3(wx, wh * 0.5 - 0.3, wz), Vector3(1.9, wh + 0.6, 0.55), 2, Basis(Vector3.UP, s4 * 0.62))
			kit.box("concrete_dk", Vector3(wx, wh + 0.06, wz), Vector3(1.95, 0.14, 0.65), 0, Basis(Vector3.UP, s4 * 0.62))
			kit.box("earth", Vector3(wx - s4 * 0.2, wh * 0.5, wz - 1.6), Vector3(2.6, wh + 0.4, 3.0), 0, Basis(Vector3.UP, s4 * 0.62) * Basis(Vector3.RIGHT, 0.5))
	kit.box("earth", Vector3(0, wall_h + 1.6, -5.2), Vector3(wall_w + 8.0, 3.2, 6.0), 0, Basis(Vector3.RIGHT, 0.42))
	kit.box("rock", Vector3(-6.5, wall_h + 0.9, -2.0), Vector3(3.0, 1.6, 2.2), 0, Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 0.25))
	kit.box("concrete", Vector3(0, 0.04, 3.6), Vector3(wall_w - 1.0, 0.12, 7.0), 0)
	for i in 6:
		kit.box("ochre", Vector3(-6.0 + i * 2.4, 0.105, 5.4), Vector3(0.12, 0.01, 3.0), 0)
	kit.box("ochre", Vector3(0, 0.105, 1.2), Vector3(2.0 * R + 0.6, 0.01, 0.15), 0)
	kit.box("dark", Vector3(0, 0.105, 6.9), Vector3(wall_w - 1.4, 0.01, 0.3), 0)
	for s5 in [-1.0, 1.0]:
		var fx: float = s5 * 6.8
		kit.pole("metal_dk", Vector3(fx, 0.0, 5.8), Vector3(fx, 5.6, 5.8), 0.1)
		kit.box("metal_dk", Vector3(fx - s5 * 0.3, 5.6, 5.6), Vector3(1.0, 0.3, 0.45), 0, Basis(Vector3.RIGHT, -0.5))
		kit.box("warm", Vector3(fx - s5 * 0.3, 5.47, 5.45), Vector3(0.8, 0.04, 0.26), 0, Basis(Vector3.RIGHT, -0.5))
		kit.lamps.append([Vector3(fx - s5 * 0.6, 5.0, 4.6), Color(1.0, 0.86, 0.66), 12.0])
		kit.shape(Vector3(fx, 2.8, 5.8), Vector3(0.25, 5.6, 0.25))
	# a block seven over the mouth, in the band, the way they painted all of them
	kit.box("concrete_dk", Vector3(0, 2.0 * R + 1.75, 0.03), Vector3(3.4, 1.1, 0.06), 0)
	kit.box("ochre", Vector3(0, 2.0 * R + 2.12, 0.07), Vector3(0.9, 0.2, 0.02), 0)
	kit.box("ochre", Vector3(0.18, 2.0 * R + 1.66, 0.07), Vector3(0.2, 0.85, 0.02), 0, Basis(Vector3.BACK, -0.38))
	kit.box("rock", Vector3(-4.0, wall_h + 0.5, -0.8), Vector3(2.4, 1.0, 1.6), 0, Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.2))
	kit.box("rock", Vector3(5.2, wall_h + 0.4, -1.1), Vector3(1.8, 0.8, 1.4), 0, Basis(Vector3.UP, -0.7))
	# a lamp on a bracket over the mouth, an intercom with its dead red light, a stencilled plate
	kit.box("metal_dk", Vector3(0, 2.0 * R + 0.95, 0.55), Vector3(0.12, 0.12, 0.9), 0)
	kit.box("warm", Vector3(0, 2.0 * R + 0.82, 0.95), Vector3(0.5, 0.12, 0.3), 0)
	kit.lamps.append([Vector3(0, 2.0 * R + 0.5, 1.4), Color(1.0, 0.8, 0.5), 11.0])
	kit.lamps.append([Vector3(-1.2, 1.6, -H7_TUN + 0.4), Color(0.6, 0.9, 0.7), 3.5])
	kit.box("metal_dk", Vector3(-R - 1.0, 1.4, 0.05), Vector3(0.35, 0.5, 0.12), 0)
	kit.box("red", Vector3(-R - 1.0, 1.5, 0.12), Vector3(0.1, 0.1, 0.02), 0)
	kit.box("paint_white", Vector3(R + 1.6, 3.4, 0.02), Vector3(1.6, 0.7, 0.03), 0)
	kit.box("red", Vector3(R + 1.6, 3.62, 0.04), Vector3(1.4, 0.12, 0.01), 0)

# Haven 7 inside: the entrance hall, the atrium where the Keepers lived, and the control room that ran the Havens
# ---------------------------------------------------------------- build 52: the Halcyon Institute
# Above ground: the Institute's front building, a pre-war box of concrete and green glass gone to ruin, its roof down,
# the stairhead kiosk standing on its own with its doors chained open and the stair going down into the dark. Below,
# thirty metres down (scripts/halcyon.gd lights it and runs its machines): the lobby with the generator room off it,
# the long ward of sleep pods, Arden's office, the laboratory, the chamber where the brain is kept, and the room with
# the thirteenth pod, the one that goes somewhere. Local frame = world (r 0); x east, z south.
const HL := Vector2(-330.0, -860.0)
const HL_Y := -26.0
static func halcyon_inside(p: Vector3) -> bool:
	return absf(p.x - (HL.x + 22.0)) < 40.0 and absf(p.z - HL.y) < 26.0 and p.y < HL_Y + 8.0

static func _halcyon(kit: Kit) -> void:
	# the front building's walls, broken off at different heights, its slab roof fallen in across them
	var walls := [[Vector3(-8, 0, -6), Vector3(16, 0, 0), 4.2], [Vector3(-8, 0, -6), Vector3(0, 0, 12), 3.0], [Vector3(8, 0, -6), Vector3(0, 0, 12), 2.2], [Vector3(-8, 0, 6), Vector3(16, 0, 0), 1.6]]
	for wl in walls:
		var a: Vector3 = wl[0]
		var span: Vector3 = wl[1]
		var hh: float = wl[2]
		var n := int(span.length() / 1.2)
		for i in n:
			var t := (i + 0.5) / n
			var hi := hh * (0.55 + 0.45 * absf(sin(i * 1.7 + hh)))
			var c := a + span * t
			kit.box("concrete", c + Vector3(0, hi * 0.5, 0), Vector3(absf(span.x) / n + 0.05 if span.x != 0.0 else 0.35, hi, absf(span.z) / n + 0.05 if span.z != 0.0 else 0.35), 2)
			if hi > 1.6 and i % 2 == 0:
				kit.box("glass_green", c + Vector3(0, 1.6, 0), Vector3(absf(span.x) / n * 0.8 if span.x != 0.0 else 0.04, 0.9, absf(span.z) / n * 0.8 if span.z != 0.0 else 0.04), 0)
	kit.box("concrete_dk", Vector3(-1.0, 1.6, 0.5), Vector3(13.0, 0.35, 9.0), 2, Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, -0.08))
	kit.box("concrete_dk", Vector3(0, 0.05, 0), Vector3(16, 0.1, 12), 0)
	# rubble
	for i in 10:
		kit.pile("concrete", Vector2(-6.0 + fmod(i * 3.7, 12.0), -4.0 + fmod(i * 2.3, 8.0)), 0.0, Vector3(0.8 + fmod(i * 0.37, 0.8), 0.5, 0.7), i * 0.7, 0.15, 2)
	# the stairhead: a kiosk of concrete and steel, its doors chained back, the stair going down
	var kx := 10.5
	var kz := -2.0
	kit.box("concrete", Vector3(kx, 1.4, kz - 1.6), Vector3(3.2, 2.8, 0.25), 2)
	kit.box("concrete", Vector3(kx - 1.5, 1.4, kz), Vector3(0.25, 2.8, 3.2), 2)
	kit.box("concrete", Vector3(kx + 1.5, 1.4, kz), Vector3(0.25, 2.8, 3.2), 2)
	kit.box("concrete_dk", Vector3(kx, 2.95, kz), Vector3(3.6, 0.3, 3.6), 2)
	kit.box("dark", Vector3(kx, 0.03, kz - 0.3), Vector3(2.4, 0.02, 2.0), 0)
	for i in 5:
		kit.box("concrete_dk", Vector3(kx, -0.15 - i * 0.22, kz - 1.2 + i * 0.3), Vector3(2.4, 0.2, 0.3), 0)
	# (build 54) its door shut now (a PassDoor, set in its front by the site: it cracks open when you go down)
	kit.box("metal_dk", Vector3(kx - 1.33, 1.25, kz + 1.6), Vector3(0.36, 2.5, 0.2), 2)
	kit.box("metal_dk", Vector3(kx + 1.33, 1.25, kz + 1.6), Vector3(0.36, 2.5, 0.2), 2)
	kit.box("metal_dk", Vector3(kx, 2.6, kz + 1.6), Vector3(3.0, 0.4, 0.2), 2)
	kit.lamps.append([Vector3(kx, 2.6, kz + 2.2), Color(0.6, 1.0, 0.85), 5.0])
	# the fence round the grounds, down in places
	for i in 18:
		var a2 := i * TAU / 18.0
		if i % 5 == 2:
			continue
		var p := Vector3(cos(a2) * 20.0, 0, sin(a2) * 16.0)
		kit.box("metal_dk", p + Vector3(0, 1.0, 0), Vector3(0.1, 2.0, 0.1), 2)
		var q := Vector3(cos(a2 + TAU / 18.0) * 20.0, 0, sin(a2 + TAU / 18.0) * 16.0)
		kit.pole("metal_dk", p + Vector3(0, 1.8, 0), q + Vector3(0, 1.8, 0), 0.02)
		kit.pole("metal_dk", p + Vector3(0, 0.9, 0), q + Vector3(0, 0.9, 0), 0.02)

static func _halcyon_in(kit: Kit) -> void:
	# the lobby, the generator room off it
	_room(kit, Vector3(0, 0, 0), 12.0, 10.0, 4.0, "lab_white", [["e", 0.0, 3.0], ["w", 0.0, 2.4]], "lab_tile")
	_room(kit, Vector3(-10, 0, 0), 8.0, 8.0, 4.0, "concrete", [["e", 0.0, 2.4]])
	# the stair down from the surface, ending in the lobby's north-west corner
	# (build 54) seven steps up to a landing and the stair door in the north wall (its PassDoor is Halcyon's)
	for i in 7:
		var top := 0.25 * (i + 1)
		kit.box("concrete_dk", Vector3(-3.6, top * 0.5, -2.1 - i * 0.34), Vector3(2.0, top, 0.34), 2)
		kit.box("ochre", Vector3(-3.6, top + 0.005, -1.95 - i * 0.34), Vector3(2.0, 0.01, 0.04), 0)
	kit.box("concrete_dk", Vector3(-3.6, 0.875, -4.62), Vector3(2.0, 1.75, 0.76), 2)
	kit.box("metal_dk", Vector3(-4.65, 1.75, -3.3), Vector3(0.05, 1.0, 3.2), 0, Basis(Vector3.RIGHT, -0.5))
	# the reception: a curved desk, the Institute's mark on the wall behind, chairs, a dead plant
	kit.box("lab_white", Vector3(2.5, 0.55, 2.2), Vector3(4.0, 1.1, 0.8), 2)
	kit.box("navy", Vector3(2.5, 1.13, 2.2), Vector3(4.1, 0.06, 0.9), 0)
	kit.box("navy", Vector3(0, 2.6, 4.82), Vector3(5.0, 1.2, 0.04), 0)
	kit.cyl("brass", Vector3(-1.3, 2.6, 4.79), 0.45, 0.45, 0.04, 20, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 4:
		kit.box("steel_blue", Vector3(-4.6, 0.45, -1.5 + i * 1.1), Vector3(0.6, 0.9, 0.6), 2)
	kit.cyl("ochre", Vector3(4.8, 0, -4.0), 0.3, 0.25, 0.6, 10, 2)
	kit.pole("bark", Vector3(4.8, 0.6, -4.0), Vector3(4.6, 1.5, -3.9), 0.02)
	# the generator: a drum of a thing on its skid, its pipes up through the ceiling, the breaker on the wall
	kit.cyl("army_dk", Vector3(-11.5, 0.3, 0), 1.0, 1.0, 2.6, 16, 2, Basis(Vector3.BACK, PI * 0.5))
	kit.box("metal_dk", Vector3(-11.5, 0.15, 0), Vector3(3.2, 0.3, 2.2), 2)
	kit.cyl("metal_dk", Vector3(-12.8, 1.2, 0.6), 0.15, 0.15, 3.0, 8, 0)
	kit.box("metal_dk", Vector3(-8.3, 1.5, 3.82), Vector3(1.0, 1.4, 0.2), 0)
	kit.box("red", Vector3(-8.3, 1.6, 3.7), Vector3(0.2, 0.5, 0.1), 0)
	# the way through to the ward
	kit.box("lab_tile", Vector3(9.0, -0.15, 0), Vector3(5.8, 0.3, 3.6), 2)
	kit.box("concrete_dk", Vector3(9.0, 3.2, 0), Vector3(5.8, 0.4, 3.6), 2)
	for s in [-1.0, 1.0]:
		kit.box("lab_white", Vector3(9.0, 1.5, s * 1.65), Vector3(5.8, 3.0, 0.3), 2)
	# the ward: twelve pods in two rows, the sleepers in them; the monitors over them, all flat lines but one
	_room(kit, Vector3(26, 0, 0), 28.0, 16.0, 4.5, "lab_white", [["w", 0.0, 3.0], ["e", 0.0, 3.0], ["n", 3.0, 2.4], ["s", -10.0, 1.6]], "lab_tile")
	for row in [-1.0, 1.0]:
		for i in 6:
			var px := 14.5 + i * 4.0
			var pz := float(row) * 5.0
			_pod(kit, Vector3(26 - 14 + (px - 12.0), 0, pz), float(row), i == 1 and row > 0, i % 3 != 2 or row < 0)
	# Arden's office: a desk under a framed photograph, filing cabinets, a cot (he slept here, at the end)
	_room(kit, Vector3(16, 0, 11.5), 8.0, 7.0, 3.6, "lab_white", [["n", 0.0, 1.6]], "plank_dk")
	kit.box("plank_dk", Vector3(16.5, 0.75, 13.2), Vector3(2.4, 0.08, 1.0), 2)
	for sx in [-1.1, 1.1]:
		kit.box("plank_dk", Vector3(16.5 + sx, 0.37, 13.2), Vector3(0.08, 0.74, 0.9), 0)
	kit.box("paint_white", Vector3(16.2, 0.81, 13.1), Vector3(0.4, 0.02, 0.3), 0, Basis(Vector3.UP, 0.3))
	for i in 3:
		kit.box("steel_blue", Vector3(12.6, 0.7, 9.0 + i * 0.7), Vector3(0.6, 1.4, 0.6), 2)
	kit.box("army", Vector3(19.0, 0.35, 10.0), Vector3(0.9, 0.3, 2.0), 2)
	kit.box("cloth_white", Vector3(19.0, 0.52, 9.3), Vector3(0.7, 0.1, 0.4), 0)
	kit.box("brass", Vector3(16.5, 2.0, 14.83), Vector3(0.8, 0.6, 0.04), 0)
	# the laboratory: benches of glassware, a fume cupboard, a blackboard covered in his hand
	_room(kit, Vector3(29, 0, -13), 14.0, 10.0, 4.0, "lab_white", [["s", 0.0, 2.4]], "lab_tile")
	for bz in [-15.5, -12.0]:
		kit.box("lab_white", Vector3(29, 0.45, bz), Vector3(9.0, 0.9, 1.2), 2)
		kit.box("black", Vector3(29, 0.93, bz), Vector3(9.1, 0.06, 1.3), 0)
	kit.box("black", Vector3(29, 2.2, -17.82), Vector3(8.0, 2.0, 0.04), 0)
	kit.box("cloth_white", Vector3(29, 2.2, -17.79), Vector3(7.4, 1.6, 0.01), 0)
	kit.box("metal_dk", Vector3(35.0, 1.2, -16.6), Vector3(1.6, 2.4, 1.2), 2)
	kit.box("glass", Vector3(35.0, 1.4, -16.0), Vector3(1.4, 1.0, 0.04), 0)
	# the brain's chamber: tall and round-cornered, consoles all round, cables gathered to the ceiling over the tank
	_room(kit, Vector3(47, 0, 0), 14.0, 14.0, 7.0, "lab_white", [["w", 0.0, 3.0], ["s", 0.0, 2.4]], "lab_tile")
	_consoles(kit, Vector3(42.0, 0, -5.8), 6, Vector3(2.0, 0, 0), PI)
	_consoles(kit, Vector3(41.2, 0, -3.5), 4, Vector3(0, 0, 2.4), PI * 0.5)
	kit.cyl("metal_dk", Vector3(47, 0, 0), 1.9, 2.1, 0.7, 24, 2)
	kit.cyl("metal_dk", Vector3(47, 6.2, 0), 2.1, 1.9, 0.8, 24, 0)
	for i in 10:
		var a := i * TAU / 10.0
		kit.pole("rubber", Vector3(47 + cos(a) * 1.5, 6.4, sin(a) * 1.5), Vector3(47 + cos(a) * (3.5 + i % 3), 7.0, sin(a) * (3.5 + i % 3)), 0.05)
	# and the room with the thirteenth pod
	_room(kit, Vector3(47, 0, 11.5), 10.0, 8.0, 4.0, "lab_white", [["n", 0.0, 2.4]], "lab_tile")
	kit.box("lab_white", Vector3(47, 0.35, 12.5), Vector3(1.3, 0.7, 2.6), 2)
	kit.box("navy", Vector3(47, 0.75, 12.5), Vector3(1.1, 0.12, 2.4), 0, Basis(Vector3.RIGHT, -0.18))
	kit.box("navy", Vector3(47, 1.15, 11.4), Vector3(1.1, 0.7, 0.12), 0, Basis(Vector3.RIGHT, 0.5))
	kit.box("glass", Vector3(47, 1.5, 12.5), Vector3(1.3, 0.04, 2.6), 0, Basis(Vector3.BACK, 0.0))
	kit.box("brass", Vector3(47, 2.4, 15.3), Vector3(2.0, 0.4, 0.04), 0)
	# bodies where the staff gave up waiting: one at the reception, one by the lab door
	_bones(kit, Vector3(3.4, 0, 3.2), PI, true)
	_bones(kit, Vector3(27.5, 0, -7.0), 0.3, false)

# one sleep pod: a padded bed in a white shell under a glass lid, its monitor on a stalk; a sleeper in it (a body
# long gone, but for the one whose monitor still draws a line), or empty, its lid up
static func _pod(kit: Kit, p: Vector3, row: float, arden: bool, occupied: bool) -> void:
	kit.box("lab_white", p + Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 2.6), 2)
	kit.box("navy", p + Vector3(0, 0.82, 0), Vector3(1.1, 0.1, 2.4), 0)
	if occupied and not arden:
		kit.box("bone", p + Vector3(0, 0.95, -0.85), Vector3(0.24, 0.2, 0.26), 0)
		kit.box("cloth_white", p + Vector3(0, 0.95, 0.15), Vector3(0.75, 0.16, 1.8), 0)
	var lid_open := not occupied
	kit.box("glass", p + Vector3(0, 1.25 + (0.4 if lid_open else 0.0), 0.0 if not lid_open else 0.9 * row), Vector3(1.2, 0.04 if not lid_open else 1.0, 2.5 if not lid_open else 0.04), 0)
	kit.box("metal_dk", p + Vector3(0, 1.0, -row * 1.45), Vector3(0.1, 2.0, 0.1), 0)
	kit.box("metal_dk", p + Vector3(0, 2.0, -row * 1.4), Vector3(0.7, 0.5, 0.12), 0)
	kit.box("glow" if arden else "dark", p + Vector3(0, 2.0, -row * 1.33), Vector3(0.6, 0.4, 0.02), 0)
	kit.pole("rubber", p + Vector3(0.4, 0.8, -row * 1.2), p + Vector3(0.6, 0.0, -row * 1.6), 0.03)

static func _haven7_in(kit: Kit) -> void:
	# entrance: the inner face of the cog door, lockers, a checkpoint desk, the guards at their post
	_room(kit, Vector3(0, 0, 0), 10.0, 8.0, 4.0, "concrete", [["e", 0.0, 2.4]])
	kit.cyl("steel_blue", Vector3(-5.0, 2.0, 0), 2.2, 2.2, 0.3, 24, 0, Basis(Vector3.BACK, PI * 0.5))
	kit.box("dark", Vector3(-4.8, 2.0, 0), Vector3(0.1, 0.6, 3.0), 0)
	for i in 5:
		kit.box("steel_blue", Vector3(-3.0 + i * 0.7, 1.0, -3.7), Vector3(0.65, 2.0, 0.5), 2)
	kit.box("metal_dk", Vector3(2.4, 0.55, 2.4), Vector3(2.4, 1.1, 0.8), 2)
	_bones(kit, Vector3(2.4, 0, 3.4), 0.0, true)
	_bones(kit, Vector3(-1.5, 0, 2.0), 1.1, false)
	kit.lamps.append([Vector3(0, 3.5, 0), Color(1.0, 0.85, 0.6), 9.0])
	_corridor(kit, 5.2, 9.0, 0.0, 2.4, 3.0, "concrete")
	# the atrium: a dead garden under grow lamps, benches, the mural, the corridor to the control room
	_room(kit, Vector3(17.0, 0, 0), 16.0, 12.0, 5.0, "concrete", [["w", 0.0, 2.4], ["e", 0.0, 2.4]], "paint")
	kit.box("plank_dk", Vector3(17.0, 0.35, 1.0), Vector3(6.0, 0.7, 3.0), 2)
	kit.box("dark", Vector3(17.0, 0.71, 1.0), Vector3(5.6, 0.04, 2.6), 0)
	for k in 7:
		kit.pole("log", Vector3(14.6 + k * 0.8, 0.72, 1.0 + sin(k * 1.3) * 0.8), Vector3(14.6 + k * 0.8 + 0.1, 1.5 + fmod(k * 0.31, 0.5), 1.0 + sin(k * 1.3) * 0.8), 0.03)
	for s in [-1.0, 1.0]:
		kit.box("plank", Vector3(17.0 + s * 4.5, 0.25, -3.0), Vector3(2.4, 0.5, 0.6), 2)
	kit.box("paint_white", Vector3(17.0, 2.6, -5.84), Vector3(9.0, 2.6, 0.05), 0)
	kit.box("blue", Vector3(17.0, 3.4, -5.82), Vector3(8.6, 0.5, 0.03), 0)
	for k in 5:
		kit.box("ochre", Vector3(13.6 + k * 1.7, 2.2, -5.82), Vector3(0.9, 0.9, 0.03), 0)
	for lx in [12.0, 22.0]:
		kit.lamps.append([Vector3(lx, 4.4, 0), Color(0.75, 1.0, 0.8), 10.0])
		kit.box("glow", Vector3(lx, 4.85, 0), Vector3(1.6, 0.06, 0.4), 0)
	_bones(kit, Vector3(21.5, 0, 3.6), -2.0, false)
	_corridor(kit, 25.2, 29.0, 0.0, 2.4, 3.0, "concrete")
	# the control room: a wall of screens, one for each Haven, the master console, the Proctor's desk
	_room(kit, Vector3(35.0, 0, 0), 12.0, 9.0, 4.0, "concrete", [["w", 0.0, 2.4]])
	_consoles(kit, Vector3(31.0, 0, -3.6), 6, Vector3(1.4, 0, 0), 0.0)
	kit.box("dark", Vector3(35.0, 2.8, -4.42), Vector3(10.0, 1.6, 0.08), 0)
	for i in 5:
		kit.box("metal_dk", Vector3(31.4 + i * 1.8, 2.8, -4.36), Vector3(1.5, 1.2, 0.03), 0)
		kit.box("dark", Vector3(31.4 + i * 1.8, 2.8, -4.34), Vector3(1.3, 1.0, 0.02), 0)
		for t in 6:
			kit.box("red" if i == 3 and t < 2 else "glow", Vector3(31.4 + i * 1.8 - 0.1 * (t % 2), 3.15 - t * 0.13, -4.325), Vector3(0.9 - 0.15 * (t % 3), 0.035, 0.01), 0)
	kit.box("plank_dk", Vector3(39.0, 0.4, 2.6), Vector3(2.2, 0.8, 1.0), 2)
	kit.box("metal_dk", Vector3(39.0, 0.95, 2.6), Vector3(0.5, 0.3, 0.4), 0)
	_bones(kit, Vector3(39.0, 0, 3.5), PI, true)
	kit.lamps.append([Vector3(35.0, 3.4, 0), Color(0.9, 0.95, 1.0), 9.0])
	kit.lamps.append([Vector3(35.0, 2.0, -3.6), Color(0.4, 1.0, 0.6), 4.0])
	kit.lamps.append([Vector3(36.8, 2.8, -3.8), Color(1.0, 0.2, 0.1), 3.0])

static func _shards(kit: Kit, d: Dictionary, at := Vector3.ZERO, sc := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 1)) * 13 + 5
	# (build 108) clumps, leaning out from where the sand boiled up, each a six-sided blade with its point struck off slantwise,
	# splinters round their feet and a crust they stand in
	for i in rng.randi_range(4, 7):
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.1, 1.3)
		var p := at + Vector3(cos(a) * r, -0.25, sin(a) * r) * sc
		var h := rng.randf_range(0.7, 2.7) * sc * (1.15 - r * 0.35)
		var b := Basis(Vector3(sin(a), 0, -cos(a)), -rng.randf_range(0.05, 0.5) * r) * Basis(Vector3.UP, rng.randf() * TAU)
		var w := rng.randf_range(0.11, 0.26) * sc
		var k := rng.randf_range(0.6, 0.85)
		kit.cyl("trinite", p, w, w * 0.78, h * k, 6, 0, b)
		var tip := b * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))
		kit.cyl("trinite", p + b * Vector3(0, h * k - 0.03 * sc, 0), w * 0.8, w * 0.06, h * (1.0 - k), 6, 0, tip)
		for q in rng.randi_range(1, 3):
			var e := rng.randf() * TAU
			var sb := Basis(Vector3(sin(e), 0, -cos(e)), -rng.randf_range(0.3, 0.9))
			kit.cyl("trinite", p + Vector3(cos(e), 0.35, sin(e)) * w * 1.1, w * 0.4, 0.01, h * rng.randf_range(0.18, 0.4), 5, 0, sb)
	for i in 5:
		var a := rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.2, 1.4) * sc
		kit.cyl("trinite", p - Vector3(0, 0.12, 0), rng.randf_range(0.3, 0.7) * sc, 0.12 * sc, rng.randf_range(0.14, 0.24), 7, 0, Basis(Vector3.UP, rng.randf() * TAU))

# ---------------------------------------------------------------- materials
const ALIEN_SH := """shader_type spatial;
varying vec3 lp;
varying vec3 ln;
float h(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
#include "res://scripts/noise.gdshaderinc"
float vn(vec2 p){ return vnz(p); }
float fbm(vec2 p){ return vn(p) * 0.5 + vn(p * 2.2 + 5.0) * 0.3 + vn(p * 4.9 + 1.0) * 0.2; }
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	float r = length(lp.xz);
	float a = atan(lp.z, lp.x);
	// panels: rings every 0.95 m out from the middle, and 24 radial seams
	float ring = abs(fract(r / 0.95) - 0.5);
	float rad = abs(fract(a / 6.2832 * 24.0) - 0.5);
	float seam = 1.0 - smoothstep(0.0, 0.025, min(ring * 0.95, rad * r * 0.26));
	float pid = h(vec2(floor(r / 0.95), floor(a / 6.2832 * 24.0)));
	// rivets along each ring seam
	float riv = step(abs(fract(a / 6.2832 * 24.0 * 6.0) - 0.5), 0.08) * step(abs(fract(r / 0.95) - 0.08), 0.03);
	// brushed alloy, each panel a slightly different tone, a faint oil-on-water sheen
	float brush = vn(vec2(a * r * 40.0, r * 1.5));
	vec3 base = vec3(0.27, 0.285, 0.31) * (0.82 + 0.2 * pid) * (0.94 + 0.08 * brush);
	vec3 irid = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + r * 0.08 + pid * 0.3));
	base = mix(base, base * irid * 1.25, 0.12);
	// the crash: black streaks swept back from the leading (west) edge, dents, scorch on the underside
	float lead = smoothstep(-2.0, -8.5, lp.x);
	float streak = fbm(vec2(lp.z * 2.5, lp.x * 0.25));
	float burn = clamp(lead * (0.4 + streak) + smoothstep(0.1, -0.6, ln.y) * 0.45, 0.0, 1.0);
	base = mix(base, vec3(0.05, 0.045, 0.04), smoothstep(0.35, 0.95, burn) * 0.85);
	// dust settled on top
	float up = smoothstep(0.55, 0.95, ln.y);
	base = mix(base, vec3(0.5, 0.46, 0.4), up * smoothstep(0.55, 0.85, fbm(lp.xz * 3.1)) * 0.3);
	base *= 1.0 - seam * 0.55;
	base = mix(base, vec3(0.32, 0.33, 0.35), riv * 0.7);
	ALBEDO = base;
	// (build 28: less of a mirror; at 0.62 it showed the sky's clouds sliding over it and looked see-through)
	METALLIC = mix(0.38, 0.1, max(burn, up * 0.5));
	ROUGHNESS = mix(0.5, 0.85, max(burn, up * 0.6)) + brush * 0.08 + seam * 0.2;
}
"""

# (build 35) the material worn to a level (a few levels, shared): the frontier's own surfaces take wear_k, the
# weathered metal and paint their weathering
static func _mat_w(k: String, wear: float) -> Material:
	var base := _mat(k)
	var wq := snappedf(clampf(wear, 0.05 if wear < 0.2 else 0.3, 1.2), 0.1)
	if absf(wq - 0.8) < 0.01 or not (base is ShaderMaterial):
		return base
	var key := k + "@" + str(wq)
	if _mats.has(key):
		return _mats[key]
	var sm := (base as ShaderMaterial).duplicate() as ShaderMaterial
	if sm.shader == preload("res://scripts/builds.gdshader"):
		sm.set_shader_parameter("wear_k", wq)
	elif sm.shader == Weathering.shader:
		sm.set_shader_parameter("wear", 0.85 * clampf(wq * 1.25, 0.3, 1.3))
	_mats[key] = sm
	return sm

static func _mat(k: String) -> Material:
	if _mats.has(k):
		return _mats[k]
	# (build 53: "the tanker spillage, make more realistic looking") what leaked: not a lit green disc but a thick
	# dark liquid, oily and wet-shiny, a sick green deep in it, glowing faintly where it's pooled thickest, its edge
	# ragged where it soaked into the dirt
	if k == "stain":
		# and the dirt it soaked into: darker, damp, its edge ragged
		var stn := ShaderMaterial.new()
		var ssh := Shader.new()
		ssh.code = """shader_type spatial;
varying vec3 wp;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float a = n(wp.xz * 0.9 + 4.0) * 0.55 + n(wp.xz * 3.3) * 0.3 + n(wp.xz * 9.0 + 1.7) * 0.15;
	if (a < 0.3) { discard; }
	ALBEDO = mix(vec3(0.3, 0.24, 0.16), vec3(0.13, 0.12, 0.08), smoothstep(0.3, 0.6, a));
	ROUGHNESS = 0.85;
}"""
		stn.shader = ssh
		_mats[k] = stn
		return stn
	# (build 109) lights on a panel, a tube in a ceiling, a tube of something green, and the glass of a tank with somebody in it
	const LIT := {"led_green": Color(0.1, 0.9, 0.25), "led_red": Color(1.0, 0.12, 0.06), "led_amber": Color(1.0, 0.55, 0.08), "lamp_white": Color(0.95, 0.97, 0.9),
		"grow_lamp": Color(1.0, 0.42, 0.78), "tox": Color(0.16, 0.42, 0.09), "screen_green": Color(0.12, 0.55, 0.22)}
	if LIT.has(k):
		var lm := StandardMaterial3D.new()
		lm.albedo_color = (LIT[k] as Color) * 0.5
		lm.emission_enabled = true
		lm.emission = LIT[k]
		lm.emission_energy_multiplier = 1.6 if k in ["lamp_white", "grow_lamp"] else (0.08 if k == "tox" else 0.9)
		lm.roughness = 0.4
		_mats[k] = lm
		return lm
	if k == "tankglass":
		var tg := ShaderMaterial.new()
		var tsh := Shader.new()
		tsh.code = """shader_type spatial;
render_mode cull_back, depth_draw_never;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float c = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float y = fract(wp.y * 0.5);
	float bub = step(0.986, fract(sin(dot(floor(vec2(atan(NORMAL.x, NORMAL.z) * 9.0, wp.y * 26.0 - TIME * 6.0)), vec2(12.9, 78.2))) * 43758.5));
	ALBEDO = vec3(0.05, 0.12, 0.05);
	EMISSION = vec3(0.1, 0.42, 0.14) * (0.35 + 0.5 * pow(c, 2.0)) + vec3(0.3, 0.6, 0.35) * bub * 0.25;
	ALPHA = mix(0.75, 0.42, c);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
}"""
		tg.shader = tsh
		_mats[k] = tg
		return tg
	if k == "salt":
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.86, 0.84, 0.8)
		sm.roughness = 0.75
		_mats[k] = sm
		return sm
	if k == "trinite":
		var tm := ShaderMaterial.new()
		tm.shader = load("res://scripts/shard.gdshader")
		_mats[k] = tm
		return tm
	if k == "ooze":
		var oz := ShaderMaterial.new()
		var osh := Shader.new()
		osh.code = """shader_type spatial;
render_mode cull_back;
varying vec3 wp;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float a = n(wp.xz * 1.3) * 0.6 + n(wp.xz * 4.1 + 7.3) * 0.3 + n(wp.xz * 11.0 + 3.1) * 0.1;
	if (a < 0.38) { discard; }
	float deep = smoothstep(0.38, 0.75, a);
	ALBEDO = mix(vec3(0.16, 0.2, 0.06), vec3(0.03, 0.07, 0.02), deep);
	ROUGHNESS = mix(0.45, 0.28, deep);
	SPECULAR = 0.6;
	float pulse = 0.85 + 0.15 * sin(TIME * 0.7 + wp.x * 0.3);
	EMISSION = vec3(0.12, 0.42, 0.06) * deep * deep * 0.55 * pulse;
}"""
		oz.shader = osh
		_mats[k] = oz
		return oz
	# (build 107) 1923's own surfaces: a city that's looked after
	if DreamFacade.CITY.has(k):
		_mats[k] = DreamFacade.city_mat(k)
		return _mats[k]
	var sh := preload("res://scripts/builds.gdshader")
	# (build 105) each is a scanned surface (scripts/surf.gdshaderinc): [mode, which surface, metres a picture of it
	# covers, the colour, how far that colour goes over the scan's own, {anything else}]
	var spec := {
		"plank": [0, 0, 2.1, Color(0.5, 0.41, 0.31), 0.45], "plank_v": [0, 1, 1.7, Color(0.45, 0.37, 0.28), 0.4],
		"plank_dk": [0, 0, 2.1, Color(0.33, 0.27, 0.21), 0.75],
		"floor_wood": [0, 11, 2.4, Color(0.4, 0.31, 0.23), 0.5, {"shine": 0.45}],
		# build 26: the doors
		"door_wood": [0, 1, 1.3, Color(0.38, 0.28, 0.2), 0.7], "door_panel": [0, 0, 1.7, Color(0.42, 0.32, 0.23), 0.7],
		"door_rail": [0, 1, 1.1, Color(0.24, 0.18, 0.13), 0.85],
		"door_steel": [0, 9, 1.4, Color(0.4, 0.43, 0.41), 1.0, {"metalk": 0.35, "shine": 0.5}],
		"door_rib": [0, 10, 1.4, Color(0.3, 0.28, 0.26), 0.7, {"metalk": 0.2}],
		"tin": [2, 2, 2.2, Color(0.56, 0.58, 0.58), 1.0, {"rust": 0.6}], "tin_red": [2, 2, 2.2, Color(0.46, 0.2, 0.16), 1.0, {"rust": 0.55}],
		"tin_teal": [2, 2, 2.2, Color(0.27, 0.42, 0.4), 1.0, {"rust": 0.5}],
		"can_blue": [2, 2, 2.6, Color(0.2, 0.28, 0.38), 1.0, {"rust": 0.42, "whole": true}], "can_ochre": [2, 2, 2.6, Color(0.55, 0.38, 0.16), 1.0, {"rust": 0.48, "whole": true}],
		"can_red": [2, 2, 2.6, Color(0.45, 0.17, 0.12), 1.0, {"rust": 0.45, "whole": true}], "can_teal": [2, 2, 2.6, Color(0.22, 0.4, 0.37), 1.0, {"rust": 0.42, "whole": true}],
		"can_grey": [2, 2, 2.6, Color(0.5, 0.51, 0.49), 1.0, {"rust": 0.5, "whole": true}],
		"canvas": [0, 3, 0.5, Color(0.62, 0.57, 0.46), 1.0, {"bump": 0.5, "shine": 0.1}],
		"canvas_red": [0, 3, 0.5, Color(0.52, 0.25, 0.2), 1.0, {"bump": 0.5, "shine": 0.1}],
		"canvas_green": [0, 3, 0.5, Color(0.31, 0.37, 0.24), 1.0, {"bump": 0.5, "shine": 0.1}],
		"hide": [0, 3, 0.35, Color(0.52, 0.42, 0.32), 1.0, {"bump": 0.6, "shine": 0.15}],
		"mattress": [0, 3, 0.4, Color(0.66, 0.62, 0.54), 1.0, {"bump": 0.4, "shine": 0.1}],
		"log": [0, 4, 1.2, Color(0.4, 0.33, 0.25), 0.5, {"bump": 1.4}], "burnt": [0, 4, 1.0, Color(0.13, 0.12, 0.11), 1.0, {"bump": 1.4}],
		# (build 51) brick, in courses, for the Calloway house
		"brick": [0, 8, 1.5, Color(0.5, 0.31, 0.23), 0.35, {"bump": 1.2}],
		# (build 52) Meridian, 1923: tan and dark brick, dressed stone, cream render, the asphalt and the cobbles
		"brick_tan": [0, 8, 1.5, Color(0.6, 0.48, 0.37), 0.8], "brick_dark": [0, 8, 1.5, Color(0.34, 0.24, 0.2), 0.75],
		"stone": [0, 12, 2.3, Color(0.72, 0.68, 0.6), 0.5], "cream": [0, 16, 3.0, Color(0.82, 0.78, 0.68), 0.9],
		"asphalt": [0, 6, 3.2, Color(0.2, 0.2, 0.2), 1.0], "pavement": [0, 6, 3.0, Color(0.56, 0.54, 0.5), 0.9],
		"facade": [6, 5, 3.4, Color(0.47, 0.45, 0.42), 0.5],
		"concrete": [0, 5, 2.8, Color(0.47, 0.45, 0.42), 0.4], "concrete_dk": [0, 5, 2.8, Color(0.33, 0.32, 0.3), 0.7],
		"floor_conc": [0, 6, 3.2, Color(0.43, 0.4, 0.36), 0.35, {"shine": 0.45}],
		# (build 74) the Spire's storeys inside: old plaster, nicotine-warm
		"plaster": [0, 16, 3.4, Color(0.62, 0.57, 0.49), 0.85], "paint": [0, 16, 2.8, Color(0.7, 0.68, 0.63), 0.8],
		"plaster_old": [0, 7, 3.4, Color(0.6, 0.55, 0.48), 0.3, {"bump": 1.2}],
		"tiles_white": [0, 13, 1.2, Color(0.74, 0.74, 0.7), 0.4, {"shine": 0.5}], "tiles_floor": [0, 19, 1.9, Color(0.45, 0.4, 0.35), 0.4, {"shine": 0.5}],
		"wallpaper": [0, 17, 2.6, Color(0.5, 0.45, 0.38), 0.4], "tread": [0, 18, 1.0, Color(0.34, 0.34, 0.33), 0.6, {"metalk": 0.4, "shine": 0.5}],
		"shingle": [0, 14, 1.8, Color(0.34, 0.33, 0.31), 0.5],
		# (build 49) the Hollowmouth's bark
		"hbark": [0, 4, 1.7, Color(0.3, 0.27, 0.23), 0.6, {"bump": 1.8}],
		# painted steel and girders, the lab's tiles
		"green_paint": [0, 16, 2.4, Color(0.22, 0.32, 0.25), 1.0], "maroon": [0, 9, 1.6, Color(0.4, 0.14, 0.13), 1.0],
		"navy": [0, 9, 1.6, Color(0.15, 0.18, 0.27), 1.0], "girder": [0, 10, 1.6, Color(0.4, 0.23, 0.15), 0.4, {"metalk": 0.2}],
		"lab_white": [0, 16, 3.4, Color(0.8, 0.82, 0.8), 1.0], "lab_tile": [0, 13, 1.2, Color(0.64, 0.7, 0.68), 0.7, {"shine": 0.5}],
		"bark": [0, 4, 1.2, Color(0.27, 0.25, 0.22), 0.6, {"bump": 1.4}],
	}
	var m: Material
	if spec.has(k):
		var s: Array = spec[k]
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("mode", s[0])
		sm.set_shader_parameter("lay", s[1])
		sm.set_shader_parameter("size", s[2])
		sm.set_shader_parameter("base", s[3])
		sm.set_shader_parameter("tintk", s[4])
		if s.size() > 5:
			for u in s[5]:
				sm.set_shader_parameter(u, s[5][u])
		m = sm
	elif k == "dflora":
		# (build 64) 1923 Meridian's flowers and leaves (DreamFlora): their own colours, both sides of a petal lit,
		# and stirring in the breeze as far as their colour's alpha lets them (a stem's root not at all)
		var fm := ShaderMaterial.new()
		var fsh := Shader.new()
		fsh.code = """shader_type spatial;
render_mode cull_disabled;
varying vec3 col;
void vertex(){
	col = COLOR.rgb;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = COLOR.a;
	VERTEX.x += sin(TIME * 1.6 + w.x * 0.8 + w.z * 0.5) * 0.02 * s;
	VERTEX.z += cos(TIME * 1.2 + w.z * 0.9 + w.x * 0.3) * 0.016 * s;
}
void fragment(){
	// lit as the ground under it is, whichever way a petal or a leaf faces and from whichever side it's seen, so a bed
	// of them reads as one planting and not a scatter of dark slivers
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 nn = dot(NORMAL, VIEW) < 0.0 ? -NORMAL : NORMAL;
	NORMAL = normalize(mix(nn, up, 0.75));
	ALBEDO = col;
	// and light through them: a leaf in shade still glows a little green, not black
	EMISSION = col * 0.35;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
}"""
		fm.shader = fsh
		m = fm
	else:
		var st := StandardMaterial3D.new()
		var cols := {"metal": Color(0.28, 0.28, 0.3), "bone": Color(0.84, 0.8, 0.7), "red": Color(0.5, 0.11, 0.08), "ochre": Color(0.72, 0.48, 0.16),
			"dark": Color(0.06, 0.05, 0.05), "glass": Color(0.12, 0.15, 0.16), "alien": Color(0.6, 0.64, 0.68),
			# build 25: a home's fittings
			"army": Color(0.3, 0.33, 0.22), "army_dk": Color(0.19, 0.21, 0.14), "brass": Color(0.58, 0.46, 0.24), "steel_blue": Color(0.3, 0.36, 0.4),
			"metal_dk": Color(0.15, 0.15, 0.16), "paint_white": Color(0.82, 0.81, 0.77), "cloth_red": Color(0.5, 0.12, 0.1), "cloth_white": Color(0.84, 0.82, 0.76),
			"glass_green": Color(0.35, 0.6, 0.42), "soil": Color(0.18, 0.13, 0.08), "earth": Color(0.6, 0.4, 0.22), "leaf": Color(0.26, 0.44, 0.2),
			"rock": Color(0.4, 0.36, 0.31), "rust": Color(0.36, 0.19, 0.1),
			# (build 42) Hollow Creek's woods
			"bark": Color(0.25, 0.23, 0.21), "moss": Color(0.19, 0.27, 0.1), "berry": Color(0.62, 0.04, 0.05), "plastic": Color(0.9, 0.89, 0.86),
			"steel": Color(0.5, 0.51, 0.53), "gravel": Color(0.56, 0.53, 0.48), "straw": Color(0.6, 0.5, 0.34),
			# (build 52) the city's paints and the lab's
			"green_paint": Color(0.18, 0.3, 0.22), "maroon": Color(0.4, 0.1, 0.1), "navy": Color(0.12, 0.15, 0.26), "black": Color(0.03, 0.03, 0.035),
			"girder": Color(0.42, 0.2, 0.12), "lab_white": Color(0.85, 0.87, 0.86), "lab_tile": Color(0.66, 0.72, 0.7), "rubber": Color(0.08, 0.09, 0.09)}
		st.albedo_color = cols.get(k, Color(0.5, 0.5, 0.5))
		if k == "alien":
			# build 26 ("the ufo still looks bad"): it was plain white plastic. Now: a skin of brushed, faintly
			# iridescent alloy in curved panels (seams running round and out from the middle, a rivet line along each),
			# dulled by the crash, streaked black back from its leading (west) edge, dust settled on top
			var sm2 := ShaderMaterial.new()
			var sh2 := Shader.new()
			sh2.code = ALIEN_SH
			sm2.shader = sh2
			_mats[k] = sm2
			return sm2
		# (build 59) a shop window you can see into: faintly tinted, mostly clear
		if k == "glass_clear":
			st.albedo_color = Color(0.55, 0.62, 0.6, 0.22)
			st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			st.roughness = 0.1
			st.metallic = 0.4
			st.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mats[k] = st
			return st
		st.roughness = 0.2 if k == "glass" else (0.5 if k == "metal" else 0.85)
		st.metallic = 0.6 if k == "metal" else (0.3 if k == "glass" else 0.0)
		if k in ["brass", "steel_blue", "metal_dk"]:
			st.metallic = 0.45
			st.roughness = 0.55
		if k == "glass":
			# smoked and dusty: you make out the cockpit through it, not every box in it (build 28)
			st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			st.albedo_color = Color(0.17, 0.21, 0.2, 0.68)
			st.roughness = 0.28
			st.metallic = 0.15
			st.rim_enabled = true
			st.rim = 0.4
		if k == "eye":
			# (build 47) the Hollowmouth's eyes: two embers deep in the bark
			st.albedo_color = Color(0.6, 0.05, 0.02)
			st.emission_enabled = true
			st.emission = Color(1.0, 0.16, 0.04)
			st.emission_energy_multiplier = 6.0
		if k == "warm":
			st.albedo_color = Color(1.0, 0.8, 0.5)
			st.emission_enabled = true
			st.emission = Color(1.0, 0.72, 0.38)
			st.emission_energy_multiplier = 2.2
		if k in ["metal", "metal_dk", "army", "army_dk", "brass", "steel_blue", "paint_white", "cloth_red", "cloth_white", "red", "ochre", "rock", "bone", "rust"]:
			# (build 35) these weather like everything else: bleached, grimed, rust run down them, dust on top
			_mats[k] = Weathering.material_for(st, 0.85, false, true)
			# (build 105) rust wears the scan of rust, stone of stone, cloth of cloth
			var wl: Array = {"rust": [10, 1.4, 0.8], "rock": [5, 2.0, 0.9], "cloth_red": [3, 0.4, 0.45], "cloth_white": [3, 0.4, 0.45], "bone": [16, 0.9, 0.35]}.get(k, [])
			if not wl.is_empty() and _mats[k] is ShaderMaterial:
				for wi in 3:
					(_mats[k] as ShaderMaterial).set_shader_parameter(["lay", "size", "over"][wi], wl[wi])
			return _mats[k]
		if k == "crystal":
			st.albedo_color = Color(0.45, 0.95, 0.85, 0.8)
			st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			st.emission_enabled = true
			st.emission = Color(0.3, 0.9, 0.75)
			st.emission_energy_multiplier = 0.9
			st.roughness = 0.1
			st.metallic = 0.2
		if k == "blue":
			st.albedo_color = Color(0.15, 0.45, 1.0)
			st.emission_enabled = true
			st.emission = Color(0.1, 0.4, 1.0)
			st.emission_energy_multiplier = 1.3
			st.roughness = 0.1
		if k == "glow":
			st.albedo_color = Color(0.35, 0.85, 0.3)
			st.emission_enabled = true
			st.emission = Color(0.3, 0.95, 0.25)
			st.emission_energy_multiplier = 1.4
			st.roughness = 0.15
			st.metallic = 0.3
		m = st
	_mats[k] = m
	return m

# ---------------------------------------------------------------- the mesh kit: boxes, cylinders and cones merged per material
# (build 78, performance) a merged mesh cut into squares of the ground, cell metres a side, each triangle going with
# the square its middle stands over. A whole 1923 city block was one mesh per material: drawn whole into the view
# and into the sun's shadows as soon as any corner of it was near, so the street you stood in cost the whole block.
# Cut up, only the squares near you and in front of you are drawn. Small meshes, and anything with bones or custom
# channels, are left whole.
const SPLIT_MIN_TRIS := 1500
static var split_us := 0
# (build 92) works on a surface's arrays (a SurfaceTool's, before they go to the GPU) and gives back arrays: reading
# a finished mesh's arrays back off the GPU held the frame for each of a settlement's materials
static func split_cells(a: Array, cell: float) -> Array:
	var t0 := Time.get_ticks_usec()
	var r := _split_cells(a, cell)
	split_us += Time.get_ticks_usec() - t0
	return r

static func _split_cells(a: Array, cell: float) -> Array:
	for slot in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		if a[slot] != null:
			return [a]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var indexed := idx.size() > 0
	var tn := (idx.size() if indexed else v.size()) / 3
	# a light one (the brass trim, a few signs) costs more as more draws than it saves: left whole
	if tn < SPLIT_MIN_TRIS:
		return [a]
	# one that fits in a cell and a half stays whole
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in v:
		lo.x = minf(lo.x, p.x)
		lo.y = minf(lo.y, p.z)
		hi.x = maxf(hi.x, p.x)
		hi.y = maxf(hi.y, p.z)
	if hi.x - lo.x < cell * 1.5 and hi.y - lo.y < cell * 1.5:
		return [a]
	var groups := {}
	for t in tn:
		var i0: int = idx[t * 3] if indexed else t * 3
		var i1: int = idx[t * 3 + 1] if indexed else t * 3 + 1
		var i2: int = idx[t * 3 + 2] if indexed else t * 3 + 2
		var cx := (v[i0].x + v[i1].x + v[i2].x) / 3.0
		var cz := (v[i0].z + v[i1].z + v[i2].z) / 3.0
		var key := Vector2i(floori(cx / cell), floori(cz / cell))
		var g: Array = groups.get(key, [])
		if g.is_empty():
			groups[key] = g
		g.append(i0)
		g.append(i1)
		g.append(i2)
	if groups.size() < 2:
		return [a]
	var out: Array = []
	for key in groups:
		var ids: Array = groups[key]
		var n := ids.size()
		var na := []
		na.resize(Mesh.ARRAY_MAX)
		var nv := PackedVector3Array()
		nv.resize(n)
		for j in n:
			nv[j] = v[ids[j]]
		na[Mesh.ARRAY_VERTEX] = nv
		if a[Mesh.ARRAY_NORMAL] != null:
			var src: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var d := PackedVector3Array()
			d.resize(n)
			for j in n:
				d[j] = src[ids[j]]
			na[Mesh.ARRAY_NORMAL] = d
		if a[Mesh.ARRAY_TANGENT] != null:
			var src: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			var d := PackedFloat32Array()
			d.resize(n * 4)
			for j in n:
				var o: int = ids[j] * 4
				d[j * 4] = src[o]
				d[j * 4 + 1] = src[o + 1]
				d[j * 4 + 2] = src[o + 2]
				d[j * 4 + 3] = src[o + 3]
			na[Mesh.ARRAY_TANGENT] = d
		if a[Mesh.ARRAY_COLOR] != null:
			var src: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var d := PackedColorArray()
			d.resize(n)
			for j in n:
				d[j] = src[ids[j]]
			na[Mesh.ARRAY_COLOR] = d
		for uvs in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if a[uvs] != null:
				var src: PackedVector2Array = a[uvs]
				var d := PackedVector2Array()
				d.resize(n)
				for j in n:
					d[j] = src[ids[j]]
				na[uvs] = d
		out.append(na)
	return out

# a surface's triangles as a face list (what a mesh's get_faces gives), from its arrays
static func faces_of(a: Array) -> PackedVector3Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_INDEX] == null or (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		return v.slice(0, v.size() - v.size() % 3)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var f := PackedVector3Array()
	f.resize(idx.size() - idx.size() % 3)
	for i in f.size():
		f[i] = v[idx[i]]
	return f

static var KITBUF := not OS.get_cmdline_user_args().has("--kitst")
class KitBuf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	# a triangle, turned to face the way its normals do (as Flora.tri does)
	func tri(p0: Vector3, p1: Vector3, p2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
		if (p1 - p0).cross(p2 - p0).dot(n0 + n1 + n2) > 0.0:
			v.append(p0)
			v.append(p2)
			v.append(p1)
			n.append(n0)
			n.append(n2)
			n.append(n1)
			c.append(c0)
			c.append(c2)
			c.append(c1)
		else:
			v.append(p0)
			v.append(p1)
			v.append(p2)
			n.append(n0)
			n.append(n1)
			n.append(n2)
			c.append(c0)
			c.append(c1)
			c.append(c2)
	func arrays() -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		return a

class Kit:
	var st: Dictionary = {}
	var solids: Array = []        # local AABBs standing on the ground (the region's solid list)
	var cols: Array = []          # [shape, transform] colliders of their own
	var solids_only := false
	var items: Array = []         # (build 35) [item id, local transform]: the real thing (a tin, a bottle, a box of rounds)
	var wear := 0.8               # (build 35) how hard the place has been used (the shader's wear_k)
	var lamps: Array = []         # (build 35) [local position, colour, range]: a light hung there
	var subs: Array = []          # (build 44) [name, Kit]: parts that come and go on their own (a bed's crop)
	var corpses: Array = []       # (build 53) [local position, yaw, sitting]: the long dead (Corpse), each one searchable
	var heap: Array = []          # (build 35) the turned boxes of a pile laid so far: [centre, half size, yaw, bottom, top]
	var reach := 0.0              # (build 108) small stuff: drawn this far and no further, no shadows, no rounds stopped
	var far := 0.0                # (build 108) nothing of it drawn from further off than this
	var front = null              # (build 108) windows and doors, flat pieces for valley_front.gdshader
	func fronts() -> ValleyDress.Front:
		if front == null:
			front = ValleyDress.Front.new()
		return front
	func trim() -> Kit:
		for e in subs:
			if e[0] == "Trim":
				return e[1]
		var k := Kit.new()
		k.reach = 58.0
		k.wear = wear
		k.solids_only = solids_only
		subs.append(["Trim", k])
		return k
	var remap := {}               # (build 107) a material asked for by one name and given as another (1923 is kept up)
	var cell := 0.0               # (build 78) cut what's built into squares this size (1923's city blocks), see split_cells

	# a thing you'd find lying about, its model from ItemModels, standing at p (local), turned by yaw
	func item(id: String, p: Vector3, yaw := 0.0) -> void:
		items.append([id, Transform3D(Basis(Vector3.UP, yaw), p)])

	# (build 35) a piece of a pile set down where it rests: on the ground, or on top of the pieces already laid
	# under it, never through them. Turned about the vertical any way, tipped only a little (and lifted by what the
	# tip takes); col 2 gives it a collider of its own so you walk on the pile, not through it. Returns its top.
	# how high a footprint would rest: the ground, or the top of the pile under it
	func rest_at(p: Vector2, half: Vector2, yaw: float, ground: float) -> float:
		var rest := ground
		for o in heap:
			if Furnish.obb_hit([p, half, yaw, -1000.0, 1000.0], [o[0], o[1], o[2], -1000.0, 1000.0]):
				rest = maxf(rest, float(o[4]))
		return rest

	func pile(m: String, p: Vector2, ground: float, size: Vector3, yaw: float, tip := 0.0, col := 2) -> float:
		var half := Vector2(size.x * 0.5, size.z * 0.5)
		var me := [p, half, yaw, 0.0, 0.0]
		var rest := ground
		for o in heap:
			if Furnish.obb_hit([p, half, yaw, -1000.0, 1000.0], [o[0], o[1], o[2], -1000.0, 1000.0]):
				rest = maxf(rest, float(o[4]))
		var lift := absf(sin(tip)) * maxf(size.x, size.z) * 0.5
		var cy := rest + size.y * 0.5 + lift * 0.9
		heap.append([p, half, yaw, rest, cy + size.y * 0.5 + lift * 0.5])
		box(m, Vector3(p.x, cy, p.y), size, col, Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tip))
		return cy + size.y * 0.5

	# (build 97, loading and stutter) a kit's surfaces are plain arrays now, not SurfaceTools: every triangle went in
	# as nine separate calls (colour, normal, vertex, three times), and building a settlement or a 1923 street was
	# mostly that. The same triangles, the same order, the same arrays at the end (--kitst for the SurfaceTool way).
	func _s(m: String):
		if not remap.is_empty():
			m = remap.get(m, m)
		if not st.has(m):
			if Frontier.KITBUF:
				st[m] = KitBuf.new()
			else:
				var s := SurfaceTool.new()
				s.begin(Mesh.PRIMITIVE_TRIANGLES)
				st[m] = s
		return st[m]

	# one triangle into a surface: straight into the arrays (Frontier.KitBuf), or through Flora.tri for a SurfaceTool
	func _t(s, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color) -> void:
		if s is KitBuf:
			(s as KitBuf).tri(a, b, c, na, nb, nc, ca, cb, cc)
		else:
			Flora.tri(s, [a, b, c], [na, nb, nc], [ca, cb, cc])

	# (build 107) a copy of what another kit has built, moved to t: whole arrays at a time, so a shelf of goods made once
	# can stand in sixty shops for the cost of copying it
	func stamp(o: Kit, t: Transform3D) -> void:
		var r := Transform3D(t.basis.orthonormalized(), Vector3.ZERO)
		for m: String in o.st:
			var a: KitBuf = o.st[m]
			var d: KitBuf = _s(m)
			d.v.append_array(t * a.v)
			d.n.append_array(r * a.n)
			d.c.append_array(a.c)

	func solid_box(ab: AABB) -> void:
		solids.append(ab)

	# col: 0 none, 1 a ground-standing solid (or its own collider if it's off the ground), 2 its own collider
	# (build 40) a collider alone, nothing drawn
	func shape(c: Vector3, size: Vector3, b := Basis()) -> void:
		if solids_only:
			return
		var bs := BoxShape3D.new()
		bs.size = size
		cols.append([bs, Transform3D(b, c)])

	func box(m: String, c: Vector3, size: Vector3, col := 1, b := Basis()) -> void:
		var h := size * 0.5
		if col > 0:
			var axis := b.is_equal_approx(Basis())
			if col == 1 and axis and c.y - h.y < 0.35:
				solids.append(AABB(c - h, size))
			elif not solids_only:
				var bs := BoxShape3D.new()
				bs.size = size
				cols.append([bs, Transform3D(b, c)])
		if solids_only:
			return
		var s = _s(m)
		for ax in 3:
			for sg in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[ax] = sg
				var u := Vector3.ZERO
				var v := Vector3.ZERO
				u[(ax + 1) % 3] = 1.0
				v[(ax + 2) % 3] = 1.0
				var cn := c + b * (n * h)
				var du := b * (u * h)
				var dv := b * (v * h)
				var nw := (b * n).normalized()
				var p0 := cn - du - dv
				var p1 := cn + du - dv
				var p2 := cn + du + dv
				var p3 := cn - du + dv
				if s is KitBuf:
					(s as KitBuf).tri(p0, p1, p2, nw, nw, nw, Color.WHITE, Color.WHITE, Color.WHITE)
					(s as KitBuf).tri(p0, p2, p3, nw, nw, nw, Color.WHITE, Color.WHITE, Color.WHITE)
				else:
					_t(s, p0, p1, p2, nw, nw, nw, Color.WHITE, Color.WHITE, Color.WHITE)
					_t(s, p0, p2, p3, nw, nw, nw, Color.WHITE, Color.WHITE, Color.WHITE)

	func cyl(m: String, base: Vector3, r0: float, r1: float, h: float, seg: int, col := 0, b := Basis()) -> void:
		if col == 1 and b.is_equal_approx(Basis()) and base.y < 0.35:
			solids.append(AABB(base - Vector3(r0, 0, r0) * 0.8, Vector3(r0 * 1.6, h, r0 * 1.6)))
		elif col > 0 and not solids_only:
			var cs := CylinderShape3D.new()
			cs.radius = maxf(r0, r1)
			cs.height = h
			cols.append([cs, Transform3D(b, base + b * Vector3(0, h * 0.5, 0))])
		if solids_only:
			return
		var s = _s(m)
		var w := Color.WHITE
		for k in seg:
			var a0 := k * TAU / seg
			var a1 := (k + 1) * TAU / seg
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n0 := b * (d0 * h + Vector3(0, r0 - r1, 0)).normalized()
			var n1 := b * (d1 * h + Vector3(0, r0 - r1, 0)).normalized()
			var b0 := base + b * (d0 * r0)
			var b1 := base + b * (d1 * r0)
			var t0 := base + b * (d0 * r1 + Vector3(0, h, 0))
			var t1 := base + b * (d1 * r1 + Vector3(0, h, 0))
			_t(s, b0, t1, b1, n0, n1, n1, w, w, w)
			_t(s, b0, t0, t1, n0, n0, n1, w, w, w)
			var up := b * Vector3.UP
			_t(s, t0, t1, base + b * Vector3(0, h, 0), up, up, up, w, w, w)
			# and the bottom end closed too (a log lying on its side showed its hollow end - build 20)
			_t(s, b1, b0, base, -up, -up, -up, w, w, w)

	func cone(m: String, base: Vector3, r: float, h: float, seg: int, rot := 0.0, band := false) -> void:
		if solids_only:
			return
		var s = _s(m)
		var w := Color.WHITE
		for k in seg:
			var a0 := rot + k * TAU / seg
			var a1 := rot + (k + 1) * TAU / seg
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n0 := (d0 * h + Vector3(0, r, 0)).normalized()
			var n1 := (d1 * h + Vector3(0, r, 0)).normalized()
			if band:
				# a painted stripe just proud of a cone's surface (h is its height on the slope)
				var rr := r * 1.03
				var lift := Vector3(0, h, 0)
				var shrink := 0.88
				_t(s, base + d0 * rr, base + d1 * rr * shrink + lift, base + d1 * rr, n0, n1, n1, w, w, w)
				_t(s, base + d0 * rr, base + d0 * rr * shrink + lift, base + d1 * rr * shrink + lift, n0, n0, n1, w, w, w)
				continue
			_t(s, base + d0 * r, base + Vector3(0, h, 0), base + d1 * r, n0, (n0 + n1).normalized(), n1, w, w, w)

	# the inside of a cone (its triangles turned to face in), for a roof seen from under it
	func cone_under(m: String, base: Vector3, r: float, h: float, seg: int, rot := 0.0) -> void:
		if solids_only:
			return
		var s = _s(m)
		var w := Color.WHITE
		for k in seg:
			var a0 := rot + k * TAU / seg
			var a1 := rot + (k + 1) * TAU / seg
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n0 := -(d0 * h + Vector3(0, r, 0)).normalized()
			var n1 := -(d1 * h + Vector3(0, r, 0)).normalized()
			_t(s, base + d0 * r * 0.99 - Vector3(0, 0.02, 0), base + d1 * r * 0.99 - Vector3(0, 0.02, 0), base + Vector3(0, h - 0.02, 0), n0, n1, (n0 + n1).normalized(), w, w, w)

	# a gable end: a triangle of wall 'thick' deep, width w, rising 'rise' above base
	func prism(m: String, base: Vector3, w: float, rise: float, thick: float, solid := false) -> void:
		if solids_only:
			return
		var s = _s(m)
		var c := Color.WHITE
		for sg in [-1.0, 1.0]:
			var z := Vector3(0, 0, sg * thick * 0.5)
			var n := Vector3(0, 0, sg)
			_t(s, base + z + Vector3(-w * 0.5, 0, 0), base + z + Vector3(w * 0.5, 0, 0), base + z + Vector3(0, rise, 0), n, n, n, c, c, c)
		var hw := w * 0.5
		for sg in [-1.0, 1.0]:
			var a := base + Vector3(sg * hw, 0, 0)
			var t := base + Vector3(0, rise, 0)
			var n := Vector3(sg * rise, hw, 0).normalized()
			var dz := Vector3(0, 0, thick * 0.5)
			_t(s, a - dz, t - dz, t + dz, n, n, n, c, c, c)
			_t(s, a - dz, t + dz, a + dz, n, n, n, c, c, c)

	# a surface of revolution (build 24: the saucer): prof is [[r, y, material], ...] from the bottom up, turned
	# round the local Y of basis b at 'base'; normals follow the profile, so it shades smooth. gap = [a0, a1, i0, i1]
	# leaves out the quads between those angles on those profile segments (a hole torn in it)
	func lathe(base: Vector3, b: Basis, prof: Array, seg: int, gap: Array = []) -> void:
		if solids_only:
			return
		var w := Color.WHITE
		var n := prof.size()
		var pn: Array = []
		for i in n:
			var p0: Array = prof[maxi(0, i - 1)]
			var p1: Array = prof[mini(n - 1, i + 1)]
			var t := Vector2(float(p1[0]) - float(p0[0]), float(p1[1]) - float(p0[1])).normalized()
			pn.append(Vector2(t.y, -t.x))
		for i in n - 1:
			var A: Array = prof[i]
			var Bp: Array = prof[i + 1]
			var s = _s(String(A[2]))
			# a hard edge where the material changes
			var na: Vector2 = pn[i]
			var nb: Vector2 = pn[i + 1]
			if String(A[2]) != String(Bp[2]) or (i > 0 and String((prof[i - 1] as Array)[2]) != String(A[2])):
				var t := Vector2(float(Bp[0]) - float(A[0]), float(Bp[1]) - float(A[1])).normalized()
				var sn := Vector2(t.y, -t.x)
				if String(A[2]) != String(Bp[2]):
					nb = sn
				if i > 0 and String((prof[i - 1] as Array)[2]) != String(A[2]):
					na = sn
			for k in seg:
				var a0 := k * TAU / seg
				var a1 := (k + 1) * TAU / seg
				if not gap.is_empty() and i >= int(gap[2]) and i <= int(gap[3]):
					var am := fposmod((a0 + a1) * 0.5, TAU)
					var g0 := float(gap[0])
					var g1 := float(gap[1])
					# a gap may wrap past zero (g0 > g1)
					if (g0 <= g1 and am >= g0 and am <= g1) or (g0 > g1 and (am >= g0 or am <= g1)):
						continue
				var d0 := Vector3(cos(a0), 0, sin(a0))
				var d1 := Vector3(cos(a1), 0, sin(a1))
				var P0 := base + b * (d0 * float(A[0]) + Vector3(0, float(A[1]), 0))
				var P1 := base + b * (d1 * float(A[0]) + Vector3(0, float(A[1]), 0))
				var T0 := base + b * (d0 * float(Bp[0]) + Vector3(0, float(Bp[1]), 0))
				var T1 := base + b * (d1 * float(Bp[0]) + Vector3(0, float(Bp[1]), 0))
				var nP0 := (b * (d0 * na.x + Vector3(0, na.y, 0))).normalized()
				var nP1 := (b * (d1 * na.x + Vector3(0, na.y, 0))).normalized()
				var nT0 := (b * (d0 * nb.x + Vector3(0, nb.y, 0))).normalized()
				var nT1 := (b * (d1 * nb.x + Vector3(0, nb.y, 0))).normalized()
				_t(s, P0, T1, P1, nP0, nT1, nP1, w, w, w)
				_t(s, P0, T0, T1, nP0, nT0, nT1, w, w, w)

	# a convex collider round the given points (local)
	func hull(pts: PackedVector3Array) -> void:
		if solids_only:
			return
		var cs := ConvexPolygonShape3D.new()
		cs.points = pts
		cols.append([cs, Transform3D()])

	# the points of a lathe's profile section turned round (for hull)
	static func ring_points(base: Vector3, b: Basis, prof: Array, seg: int) -> PackedVector3Array:
		var out := PackedVector3Array()
		for p in prof:
			for k in seg:
				var a := k * TAU / seg
				out.append(base + b * (Vector3(cos(a), 0, sin(a)) * float(p[0]) + Vector3(0, float(p[1]), 0)))
		return out

	func pole(m: String, a: Vector3, b: Vector3, r: float) -> void:
		if solids_only:
			return
		var dir := b - a
		var l := dir.length()
		var y := dir / l
		var x := y.cross(Vector3.FORWARD if absf(y.y) > 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		cyl(m, a, r, r * 0.7, l, 5, 0, Basis(x, y, z))

	# (build 42: the greens in beds were green cones) a plant: a clump of leaves, each a folded blade arching out and
	# up from the crown, both faces drawn, a little different every time
	func plant(m: String, base: Vector3, r: float, h: float, sd: int) -> void:
		if solids_only:
			return
		var n := 5 + absi(sd) % 3
		for i in n:
			var a := float(i) / n * TAU + float(absi(sd) % 7) * 0.4 + sin(sd * 1.3 + i * 2.1) * 0.35
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-dir.z, 0, dir.x)
			var rr := r * (0.65 + 0.35 * absf(sin(sd * 0.7 + i * 1.7)))
			var hh := h * (0.6 + 0.4 * absf(cos(sd * 0.9 + i * 1.3)))
			var wid := r * 0.32
			var p0 := base + Vector3(0, 0.01, 0)
			var mid := base + dir * rr * 0.45 + Vector3(0, hh * 0.85, 0)
			var tip := base + dir * rr + Vector3(0, hh * 0.55, 0)
			var ml := mid + side * wid - Vector3(0, wid * 0.25, 0)
			var mr := mid - side * wid - Vector3(0, wid * 0.25, 0)
			for t in [[p0, ml, mid], [p0, mid, mr], [ml, tip, mid], [mid, tip, mr]]:
				tri2(m, t[0], t[1], t[2])

	# (build 42: "see-through tipis") a face drawn from both sides: tri3 twice made the same face twice (the vertex
	# order follows the normal), so from inside a tipi there was nothing there
	func tri2(m: String, a: Vector3, b: Vector3, c: Vector3) -> void:
		if solids_only:
			return
		var n := (b - a).cross(c - a).normalized()
		if n.dot(Vector3(a.x + b.x + c.x, 0, a.z + b.z + c.z)) < 0:
			n = -n
		var w := Color.WHITE
		_t(_s(m), a, b, c, n, n, n, w, w, w)
		_t(_s(m), a, c, b, -n, -n, -n, w, w, w)

	func tri3(m: String, a: Vector3, b: Vector3, c: Vector3) -> void:
		if solids_only:
			return
		var n := (b - a).cross(c - a).normalized()
		if n.dot(Vector3(a.x + b.x + c.x, 0, a.z + b.z + c.z)) < 0:
			n = -n
		var w := Color.WHITE
		_t(_s(m), a, b, c, n, n, n, w, w, w)

	func commit(root: Node3D) -> void:
		if front:
			front.commit(root)
		for cp in corpses:
			# (lying where they fell, all of them: a body sitting on a floor in a chair's pose put its feet through it)
			var cn := Corpse.make(absi(hash(str(cp[0]) + str(cp[1]))), false)
			cn.position = cp[0]
			cn.rotation.y = float(cp[1])
			root.add_child(cn)
			Frontier._remains_chest.call_deferred(cn)
		for sb in subs:
			var c := Node3D.new()
			c.name = String(sb[0])
			root.add_child(c)
			(sb[1] as Kit).commit(c)
		for e in lamps:
			var l := OmniLight3D.new()
			l.position = e[0]
			l.light_color = e[1]
			l.omni_range = float(e[2])
			l.light_energy = 1.3
			l.omni_attenuation = 1.1
			l.shadow_enabled = false
			l.distance_fade_enabled = true
			l.distance_fade_begin = 32.0
			l.distance_fade_length = 10.0
			root.add_child(l)
		# (build 42, the performance pass) the small things on shelves and tables: drawn near, no sun shadows
		for e in items:
			var n := ItemModels.build(String(e[0]))
			n.transform = e[1]
			root.add_child(n)
			for g in n.find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).visibility_range_end = 35.0
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var big: float = 320.0
		if Game.main and Game.main.get("chunks"):
			big = minf(420.0, float(Game.main.chunks.big_range) + 60.0)
		var parts: Array = []
		for m in st:
			var whole: Array = (st[m] as KitBuf).arrays() if st[m] is KitBuf else (st[m] as SurfaceTool).commit_to_arrays()
			if cell > 0.0:
				for pa in Frontier.split_cells(whole, cell):
					parts.append([m, pa])
			else:
				parts.append([m, whole])
		for pe in parts:
			var m: String = pe[0]
			var mi := MeshInstance3D.new()
			mi.name = "M_" + m
			var pm := ArrayMesh.new()
			pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pe[1])
			mi.mesh = pm
			mi.material_override = Frontier._mat_w(m, wear)
			# (build 42) how far each part is drawn goes by its size: a building's walls as far as the land, its
			# trim and fittings less, its small bright bits only close by (and those cast no sun shadows)
			var ext: float = mi.get_aabb().size.length()
			mi.visibility_range_end = big if ext > 10.0 else (big * 0.6 if ext > 4.0 else minf(big * 0.3, 90.0))
			if far > 0.0:
				mi.visibility_range_end = minf(mi.visibility_range_end, far)
			mi.visibility_range_end_margin = 20.0
			if ext < 2.5:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if reach > 0.0:
				mi.visibility_range_end = reach
				mi.visibility_range_end_margin = 6.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(mi)
				continue
			root.add_child(mi)
			# (build 34) what a round strikes and the third-person camera stops at: the boards as built
			if Game.main and Game.main.get("chunks") and not ("glow" in m or "neon" in m or "flame" in m or "glass" in m):
				# (build 92) its triangles from the arrays it was made from, not read back off the GPU
				mi.set_meta("vis_faces", Frontier.faces_of(pe[1]))
				mi.set_meta("vis_at", 0)
				Game.main.chunks.kit_q.append(mi)
		if cols.is_empty():
			return
		var body := StaticBody3D.new()
		body.name = "Body"
		body.collision_layer = 1
		body.add_to_group("nav_props")      # (build 31: walked round, not through)
		root.add_child(body)
		for c in cols:
			var cs := CollisionShape3D.new()
			cs.shape = c[0]
			cs.transform = c[1]
			body.add_child(cs)
