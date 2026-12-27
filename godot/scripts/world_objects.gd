# The world's interactive objects from data/world.json: containers (loot tables, fixed loot, locks, owners),
# items lying about, terminals (lore, the relay tower, the core), workbenches, locked doors, the Meridian core door and
# the quest points (wells, pools, the bounty board, holotapes, wreckage...). Quest points run the original game's
# label/use logic from data/logic.json. Objects are bucketed by chunk so finding the one in front of you is cheap;
# pickups get a small glowing model while their chunk is loaded.
class_name WorldObjects
extends Node3D

const LOCK_NAMES := ["Easy", "Average", "Hard", "Very Hard"]
var main
var grid: Dictionary = {}       # chunk key -> [obj]
var pickup_nodes: Dictionary = {}
var CH := 64.0

func setup(m) -> void:
	main = m
	CH = float(Game.region.get("chunk", 64))
	var W: Dictionary = Game.W
	for c in W.get("chests", []):
		_add("chest", c)
	for p in W.get("pickups", []):
		_add("pickup", p)
	for t in W.get("terminals", []):
		_add("term", t)
	for b in W.get("benches", []):
		_add("bench", b)
	for d in W.get("doors", []):
		_add("ldoor", d)
	for p in W.get("points", []):
		_add("point", p)
	if W.get("door") != null:
		_add("door", W.door)
	# build 34: the oddities
	if Game.area == "world":
		for e in Eggs.all():
			_add("egg", e)
	_solids_in("")
	# (build 104) the models of what's lying about, made ready off the main thread
	var ids := {}
	for e in LOOSE:
		ids[e[0]] = true
	for p in W.get("pickups", []):
		ids[String(p.get("item", ""))] = true
	ItemModels.warm(ids.keys())

func _exit_tree() -> void:
	ItemModels.rest()

# objects that come and go (a road event's dead scavenger)
func add_dynamic(o: Dictionary) -> void:
	_add(String(o._k), o)

func remove_dynamic(o: Dictionary) -> void:
	var key := key_of(float(o.x), float(o.z))
	if grid.has(key):
		grid[key].erase(o)

func key_of(x: float, z: float) -> String:
	return str(floori((x - Game.x0) / CH)) + "_" + str(floori((z - Game.z0) / CH))

func _add(k: String, o: Dictionary) -> void:
	o["_k"] = k
	var key := key_of(float(o.x), float(o.z))
	if not grid.has(key):
		grid[key] = []
	grid[key].append(o)

# (build 81) ammo found as loot: two times in three it's for a gun you carry (one you don't own yet stays as found).
# Counts carry over, so a box of 12 shells for someone with a 9mm pistol is 12 rounds of 9mm.
static func fit_ammo(items: Array) -> Array:
	var mine: Array = []
	for k in Game.inv:
		var it := Game.item(String(k))
		if String(it.get("t", "")) == "weapon" and String(it.get("ammo", "")) != "" and Game.count(String(k)) > 0:
			var a := String(it.ammo)
			if not a in mine and Game.DB.items.has(a):
				mine.append(a)
	if mine.is_empty():
		return items
	for e in items:
		var id := String(e[0])
		if id == "caps" or String(Game.item(id).get("t", "")) != "ammo" or id in mine:
			continue
		var fits := false
		for m in mine:
			if id in Ammo.variants(String(m)):
				fits = true
		if fits:
			continue
		if randf() < 0.67:
			e[0] = mine[randi() % mine.size()]
	return items

# ---------------------------------------------------------------- pickups shown while their chunk is loaded
func spawn_chunk(key: String) -> void:
	for o in grid.get(key, []):
		if o._k == "egg" and not egg_nodes.has(o.id):
			var en := Eggs.model(o)
			add_child(en)
			var ey := Game.height(float(o.x), float(o.z))
			en.global_position = Vector3(float(o.x), ey - (0.12 if String(o.egg) == "boots" else 0.0), float(o.z))
			en.rotation.y = float(absi(hash(o.id)) % 628) / 100.0
			o["y"] = ey
			egg_nodes[o.id] = en
			continue
		if o._k != "pickup" or Game.looted.has("pk_" + String(o.id)) or pickup_nodes.has(o.id):
			continue
		# the thing itself: a tin, a bottle, a syringe, the gun...
		var mi := ItemModels.build(String(o.item), hash(String(o.id)))
		mi.scale = Vector3.ONE * (1.25 if int(o.get("qty", 1)) == 1 else 1.4) * (1.6 if String(o.item) == "glow_fungus" else 1.0)
		if o.has("glow"):
			var gl := OmniLight3D.new()
			gl.light_color = Color.hex(int(o.glow) << 8 | 0xff)
			gl.light_energy = 0.6
			gl.omni_range = 1.6
			gl.position.y = 0.15
			mi.add_child(gl)
		add_child(mi)
		# resting on whatever is under it (the table or shelf it was left on, or the floor): never floating
		var gy := Game.height(float(o.x), float(o.z))
		var y := float(o.y) if o.has("y") and float(o.y) > gy - 0.3 else gy
		# (build 34: onto the drawn top of the table, not the old map's box round it, once that piece's shapes are in)
		var hit: Dictionary = main.shot_ray(Vector3(float(o.x), y + 0.6, float(o.z)), Vector3(float(o.x), y - 1.5, float(o.z)), 1)
		if not hit.is_empty():
			y = maxf(hit.position.y, gy) if not Game.interior() else hit.position.y
		mi.global_position = Vector3(float(o.x), y + 0.005, float(o.z))
		mi.rotation.y = hash(o.id) % 628 / 100.0
		pickup_nodes[o.id] = mi

# build 34: once a piece of the map's drawn shapes are in, what's lying in it is set down on them again (it was put
# down on the old boxes, which can stand proud of the table they stand for), and a little more is found lying about:
# a tin on a counter, a roll of tape on a crate, a box of rounds on a shelf. The same things in the same places every
# time; taken, they stay taken
const LOOSE := [["scrap_metal", 7], ["duct_tape", 3], ["copper_wire", 3], ["gears", 3], ["circuit", 2], ["cram", 4],
	["stew", 2], ["sun_pop", 3], ["dirty_water", 4], ["purified_water", 2], ["jerky", 3], ["ammo_9", 3], ["shells", 2],
	["ammo_rifle", 1], ["stimpak", 1], ["rad_tabs", 1], ["painkiller", 1], ["bobby_pin", 3], ["fuel_can", 1],
	["med_herbs", 2], ["k_fizz", 2], ["rotgut", 2], ["ammo_44", 1], ["frag", 1], ["molotov", 1],
	# (build 104: "more loot") and more kinds of it
	["canned_beans", 3], ["coffee_tin", 1], ["dust_pops", 2], ["prewar_cola", 2], ["hunter_stew", 1], ["lucky_sour", 1], ["prickly_pop", 1], ["cell", 2],
	["ammo_10", 1], ["radaway", 1], ["dynamite", 1], ["pipe_bomb", 1], ["claw_hammer", 1], ["lead_pipe", 1], ["dustweed", 1], ["jolt", 1], ["stitch_gel", 1]]

# (build 104) what's kept in the boxes that stand about the valley (ItemHD.BOXES): each its own sort of thing, two to
# four finds of it, and one from the ordinary tables on top
const STASH := {
	"ammo_can": [["ammo_9", 10, 26], ["ammo_rifle", 8, 18], ["shells", 5, 12], ["ammo_44", 5, 12], ["cell", 6, 16], ["frag", 1, 2], ["pipe_bomb", 1, 1]],
	"cooler": [["sun_pop", 1, 3], ["k_fizz", 1, 2], ["purified_water", 1, 3], ["prewar_cola", 1, 2], ["lucky_sour", 1, 1], ["prickly_pop", 1, 1], ["jerky", 1, 3], ["ox_steak", 1, 2]],
	"toolbox": [["scrap_metal", 2, 5], ["duct_tape", 1, 3], ["gears", 1, 3], ["copper_wire", 1, 3], ["circuit", 1, 2], ["bobby_pin", 2, 5], ["claw_hammer", 1, 1], ["fuel_can", 1, 1]],
	"duffel": [["caps", 15, 45], ["stimpak", 1, 2], ["ammo_9", 6, 18], ["shells", 3, 8], ["leather_jacket", 1, 1], ["snub_pistol", 1, 1], ["dynamite", 1, 2], ["molotov", 1, 2], ["rotgut", 1, 2]],
	"medcase": [["stimpak", 1, 3], ["radaway", 1, 2], ["rad_tabs", 1, 2], ["painkiller", 1, 2], ["stitch_gel", 1, 2], ["bloodpack", 1, 1], ["med_herbs", 1, 3]],
	"suitcase": [["caps", 10, 50], ["prewar_suit", 1, 1], ["rotgut", 1, 1], ["coffee_tin", 1, 1], ["silver_tongue", 1, 1], ["medal", 1, 1], ["bobby_pin", 1, 4], ["spur_chip", 1, 2]],
	"ration": [["cram", 1, 3], ["canned_beans", 1, 3], ["stew", 1, 2], ["dust_pops", 1, 2], ["purified_water", 1, 3], ["dirty_water", 1, 3], ["coffee_tin", 1, 1]]}
var _scattered := {}
var loose_n := 0
func vis_ready(k: String) -> void:
	var vr0 := Time.get_ticks_usec()
	for o in grid.get(k, []):
		if o._k == "pickup" and pickup_nodes.has(o.id) and is_instance_valid(pickup_nodes[o.id]):
			var mi: Node3D = pickup_nodes[o.id]
			var p := mi.global_position
			var hit: Dictionary = main.shot_ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 1.2, 1)
			if not hit.is_empty() and absf(float(hit.position.y) - p.y) < 0.8:
				mi.global_position.y = float(hit.position.y) + 0.005
		if o._k == "chest":
			if o.has("box"):
				_stash_prop(o, k)
			else:
				_chest_prop(o)
	Prof.add("vr_settle", Time.get_ticks_usec() - vr0)
	var _pvr_scatter := Time.get_ticks_usec()
	_scatter(k)
	Prof.add("vr_scatter", Time.get_ticks_usec() - _pvr_scatter)
	_pvr_scatter = Time.get_ticks_usec()
	_scatter_land(k)
	Prof.add("vr_land", Time.get_ticks_usec() - _pvr_scatter)

# (build 37: "I'm looking at nothing and it prompts me to steal".) A container is a point in the map's data; the piece
# drawn there could be tidied away or moved since, which left the prompt over bare floor. Once the shapes round it are
# in, a container with nothing at all where it stands gets one: a footlocker, or a crate out in the open
var chest_props := 0
func _chest_prop(o: Dictionary) -> void:
	if o.has("_prop"):
		return
	o["_prop"] = true
	var x := float(o.x)
	var z := float(o.z)
	var y := float(o.y) if o.has("y") else Game.height(x, z)
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	# (small, so the wall it stands against isn't taken for it)
	sh.radius = 0.22
	q.shape = sh
	q.transform = Transform3D(Basis(), Vector3(x, y + 0.42, z))
	q.collision_mask = 1 | Chunks.VIS_LAYER
	q.collide_with_areas = false
	for r in space.intersect_shape(q, 8):
		var c = r.get("collider")
		if c is CharacterBody3D:
			continue
		return
	# the floor under it, as it is
	var hit: Dictionary = main.shot_ray(Vector3(x, y + 0.8, z), Vector3(x, y - 1.5, z), 1)
	if not hit.is_empty():
		y = float(hit.position.y)
	var id := "treasure_chest" if o.get("owned", false) or o.has("y") else "k:s_box-large"
	var f := Furniture.make(id)
	add_child(f)
	f.global_position = Vector3(x, y, z)
	f.rotation.y = float(absi(hash(String(o.id))) % 4) * PI * 0.5
	f.set_meta("chest", String(o.id))
	chest_props += 1

# (build 103) the old map's solids by the piece of ground they stand on, in their old order: every piece that came in
# looked through all 5,600 of them, twice, with the ground's height under each (8 ms in one frame, as you walked)
var _sol_at := {}
var _sol_for := ""
func _solids_in(k: String) -> Array:
	var who := "%s%d" % [Game.area, Game.solids_orig]
	if _sol_for != who:
		_sol_for = who
		_sol_at = {}
		var sols: Array = Game.region.get("solids", [])
		for si in mini(Game.solids_orig, sols.size()):
			var s: Array = sols[si]
			var kk := "%d_%d" % [floori(((float(s[0]) + float(s[1])) * 0.5 - Game.x0) / CH), floori(((float(s[2]) + float(s[3])) * 0.5 - Game.z0) / CH)]
			if not _sol_at.has(kk):
				_sol_at[kk] = []
			_sol_at[kk].append(s)
	return _sol_at.get(k, [])

func _scatter(k: String) -> void:
	if _scattered.has(k) or Game.region.is_empty():
		return
	_scattered[k] = true
	var ij := k.split("_")
	if ij.size() < 2:
		return
	var x0 := Game.x0 + int(ij[0]) * CH
	var z0 := Game.z0 + int(ij[1]) * CH
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Game.area + k + "loose")
	var tops: Array = []
	var sols := _solids_in(k)
	for s: Array in sols:
		var cx := (float(s[0]) + float(s[1])) * 0.5
		var cz := (float(s[2]) + float(s[3])) * 0.5
		if cx < x0 or cx >= x0 + CH or cz < z0 or cz >= z0 + CH or float(s[4]) <= -900.0:
			continue
		var area := (float(s[1]) - float(s[0])) * (float(s[3]) - float(s[2]))
		var g := float(s[4]) if Game.interior() else Game.height(cx, cz)
		var up := float(s[5]) - g
		# a table, a counter, a crate, a low shelf: waist high and not much bigger than a bed
		if up < 0.5 or up > 1.3 or area < 0.2 or area > 6.0:
			continue
		tops.append(s)
	var total := 0
	for e in LOOSE:
		total += int(e[1])
	var n := 0
	# (build 38: "more loot all over") more of the tops have something on them
	for s in tops:
		# (build 104: and more again, now each thing's a single draw)
		if rng.randf() > 0.8 or n >= 16:
			continue
		var p := Vector3(rng.randf_range(float(s[0]) + 0.15, maxf(float(s[0]) + 0.16, float(s[1]) - 0.15)), float(s[5]),
			rng.randf_range(float(s[2]) + 0.15, maxf(float(s[2]) + 0.16, float(s[3]) - 0.15)))
		var hit: Dictionary = main.shot_ray(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.5, 1)
		# only on a real flat top where the box says one is
		if hit.is_empty() or absf(float(hit.position.y) - p.y) > 0.25 or Vector3(hit.normal).y < 0.8:
			continue
		var r := rng.randi() % total
		var item := "scrap_metal"
		for e in LOOSE:
			r -= int(e[1])
			if r < 0:
				item = e[0]
				break
		if not Game.DB.items.has(item):
			continue
		var qty := rng.randi_range(6, 14) if item.begins_with("ammo") or item == "shells" else 1
		var id := "lx_%s_%s_%d" % [Game.area, k, n]
		n += 1
		if Game.looted.has("pk_" + id):
			continue
		add_pickup_now({"id": id, "item": item, "qty": qty, "x": p.x, "z": p.z, "y": float(hit.position.y)})
		loose_n += 1
	# and out of doors: in the lee of a wreck, a crate, a low wall, something dropped or stashed on the ground beside it
	if Game.interior():
		return
	var outs: Array = []
	for s: Array in sols:
		var cx := (float(s[0]) + float(s[1])) * 0.5
		var cz := (float(s[2]) + float(s[3])) * 0.5
		if cx < x0 or cx >= x0 + CH or cz < z0 or cz >= z0 + CH or float(s[4]) <= -900.0:
			continue
		var up := float(s[5]) - Game.height(cx, cz)
		var big := maxf(float(s[1]) - float(s[0]), float(s[3]) - float(s[2]))
		if up > 0.5 and up < 2.6 and big > 0.8 and big < 8.0:
			outs.append(s)
	var m := 0
	for s in outs:
		if rng.randf() > 0.45 or m >= 7:
			continue
		var side := rng.randi() % 4
		var px := float(s[0]) - 0.55 if side == 0 else (float(s[1]) + 0.55 if side == 1 else rng.randf_range(float(s[0]), float(s[1])))
		var pz := float(s[2]) - 0.55 if side == 2 else (float(s[3]) + 0.55 if side == 3 else rng.randf_range(float(s[2]), float(s[3])))
		if side < 2:
			pz = rng.randf_range(float(s[2]), float(s[3]))
		var gy := Game.height(px, pz)
		var hit2: Dictionary = main.shot_ray(Vector3(px, gy + 1.5, pz), Vector3(px, gy - 0.5, pz), 1)
		if hit2.is_empty() or absf(float(hit2.position.y) - gy) > 0.3 or Frontier.indoors(px, pz):
			continue
		var r2 := rng.randi() % total
		var item2 := "scrap_metal"
		for e in LOOSE:
			r2 -= int(e[1])
			if r2 < 0:
				item2 = e[0]
				break
		if not Game.DB.items.has(item2):
			continue
		var id2 := "lo_%s_%s_%d" % [Game.area, k, m]
		m += 1
		if Game.looted.has("pk_" + id2):
			continue
		add_pickup_now({"id": id2, "item": item2, "qty": rng.randi_range(6, 14) if item2.begins_with("ammo") or item2 == "shells" else 1, "x": px, "z": pz, "y": float(hit2.position.y)})
		loose_n += 1

# (build 104: "more loot ... around the entire map") all of that goes by the old map's boxes, so nothing lay about
# anywhere Frontier built (half the valley's towns and camps), along the roads or by the wrecks out in the open. Beside
# those now: a few things dropped, and here and there a box somebody left (STASH). Where they are goes by the place
# itself, never by what happened to be loaded round it, so they're in the same spots every time and stay taken.
const BESIDE := {"kit": 1.0, "crates": 1.2, "campfire": 1.5, "tent": 2.4, "scrap": 1.4, "snag": 0.9, "log_seat": 0.9, "table": 1.3, "stall": 2.2, "rubble": 1.8, "tower": 2.4,
	"water_tower": 2.6, "sandbags": 1.6, "remains": 1.1, "tarp": 2.0, "generator": 1.2, "pump": 1.1, "barrels": 1.2, "watertank": 1.6, "bench": 1.4, "outhouse": 1.4, "canopy": 3.0,
	"shack": 0.0, "hall": 0.0, "cabin": 0.0, "garage": 0.0, "blockhouse": 0.0, "pumphouse": 0.0, "longhouse": 0.0}
static var _by_chunk := {}
static var _road_at := {}
var _stash_nodes := {}
var stash_n := 0

func _pieces_in(k: String) -> Array:
	if _by_chunk.is_empty():
		for d in Frontier.layout():
			if not d.has("y"):
				_by_chunk.get_or_add(key_of(float(d.x), float(d.z)), []).append(d)
		_by_chunk.get_or_add("", [])
		for line in Roads.lines():
			for i in line.size() - 1:
				var a := Vector2(float(line[i][0]), float(line[i][1]))
				var b := Vector2(float(line[i + 1][0]), float(line[i + 1][1]))
				var n := maxi(1, int(a.distance_to(b) / 12.0))
				for q in n:
					var p := a.lerp(b, float(q) / n)
					_road_at.get_or_add(key_of(p.x, p.y), []).append([p, (b - a).normalized()])
	return _by_chunk.get(k, [])

static func _half(d: Dictionary) -> Vector2:
	if not d.has("w"):
		if String(d.k) == "kit":
			return Vector2.ONE * float(d.get("len", 1.0)) * 0.5
		return Vector2.ONE * 0.4
	var h := Vector2(float(d.w), float(d.get("d", d.w))) * 0.5
	return Vector2(h.y, h.x) if int(d.get("r", 0)) % 2 == 1 else h

# somewhere a thing could be put down: level, dry, open ground, nothing standing there
func _open_spot(p: Vector2, near: Array, r := 0.35) -> bool:
	var g := Game.height(p.x, p.y)
	for e in [Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
		if absf(Game.height(p.x + e.x, p.y + e.y) - g) > 0.35:
			return false
	var L: Dictionary = Game.region.get("lake", {})
	if not L.is_empty() and g < float(L.y) + 0.15 and Vector2((p.x - float(L.x)) / float(L.rx), (p.y - float(L.z)) / float(L.rz)).length() < 1.1:
		return false
	for q in Game.region.get("pools", []):
		if Vector2(float(q.x), float(q.z)).distance_to(p) < float(q.r) + 1.0:
			return false
	if Frontier.floored(p.x, p.y) or Frontier.indoors(p.x, p.y) or Frontier.tidy(p.x, p.y) or HavenDoor.paved(p.x, p.y):
		return false
	for d in near:
		var h := _half(d)
		if absf(p.x - float(d.x)) < h.x + r and absf(p.y - float(d.z)) < h.y + r:
			return false
	for s: Array in _solids_in(key_of(p.x, p.y)):
		if p.x > float(s[0]) - r and p.x < float(s[1]) + r and p.y > float(s[2]) - r and p.y < float(s[3]) + r and float(s[5]) > g + 0.1:
			return false
	return true

func _scatter_land(k: String) -> void:
	if Game.area != "world" or _scattered.has("land" + k):
		return
	_scattered["land" + k] = true
	var pcs := _pieces_in(k)
	var near := pcs.duplicate()
	var ij := k.split("_")
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if dx != 0 or dz != 0:
				near.append_array(_by_chunk.get("%d_%d" % [int(ij[0]) + dx, int(ij[1]) + dz], []))
	var total := 0
	for e in LOOSE:
		total += int(e[1])
	# every place in it that something might lie by, in the layout's own order: [where, which way, how far, its number]
	var spots: Array = []
	for i in pcs.size():
		var d: Dictionary = pcs[i]
		if BESIDE.has(String(d.k)):
			spots.append([Vector2(float(d.x), float(d.z)), _half(d), float(BESIDE[String(d.k)]), i])
	var road: Array = _road_at.get(k, [])
	for i in road.size():
		spots.append([road[i][0], Vector2.ZERO, 0.0, 1000 + i, road[i][1]])
	# and one or two out in the open country, where somebody stopped, or fell
	for i in 2:
		var rw := RandomNumberGenerator.new()
		rw.seed = hash("wild%s_%d" % [k, i])
		spots.append([Vector2(Game.x0 + (int(ij[0]) + rw.randf()) * CH, Game.z0 + (int(ij[1]) + rw.randf()) * CH), Vector2.ZERO, 6.0, 5000 + i])
	var dropped := 0
	var boxes := 0
	for s in spots:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("land%s_%d" % [k, int(s[3])])
		var by_road: bool = s.size() > 4
		var roll := rng.randf()
		if roll > (0.24 if by_road else 0.55):
			continue
		var p: Vector2 = s[0]
		var ok := false
		for go in 5:
			var a := rng.randf() * TAU
			if by_road:
				var sd: Vector2 = Vector2(-(s[4] as Vector2).y, (s[4] as Vector2).x)
				p = (s[0] as Vector2) + sd * (rng.randf_range(4.6, 9.0) * (1.0 if rng.randf() < 0.5 else -1.0)) + (s[4] as Vector2) * rng.randf_range(-4.0, 4.0)
			else:
				# out from its side by an arm's length
				var h: Vector2 = s[1]
				var dir := Vector2(cos(a), sin(a))
				var out := minf(h.x / maxf(absf(dir.x), 0.001), h.y / maxf(absf(dir.y), 0.001))
				p = (s[0] as Vector2) + dir * (out + float(s[2]) * 0.5 + rng.randf_range(0.5, 1.1))
			if key_of(p.x, p.y) == k and _open_spot(p, near):
				ok = true
				break
		# (drawn whether it's used or not, so one refused doesn't change the rest)
		var pick := rng.randi() % total
		var qty := rng.randi_range(6, 14)
		var bx := rng.randf()
		var kind: String = STASH.keys()[rng.randi() % STASH.size()]
		var rare := rng.randf()
		var lock := rng.randf()
		if not ok:
			continue
		var gy := Game.height(p.x, p.y)
		if bx < (0.5 if by_road else (0.4 if int(s[3]) >= 5000 else 0.24)) and boxes < 2:
			boxes += 1
			var o := {"id": "st_%s_%d" % [k, int(s[3])], "box": kind, "name": String(ItemHD.BOXES[kind]), "tier": "rare" if rare < 0.05 else ("uncommon" if rare < 0.34 else "common"), "x": p.x, "z": p.y, "y": gy}
			if lock < 0.14 and kind in ["ammo_can", "toolbox", "suitcase", "medcase"]:
				o["lock"] = 0 if lock < 0.09 else 1
			_add("chest", o)
			_stash_prop(o, k)
			stash_n += 1
		elif dropped < 7:
			dropped += 1
			var item := "scrap_metal"
			for e in LOOSE:
				pick -= int(e[1])
				if pick < 0:
					item = e[0]
					break
			var id := "ll_%s_%d" % [k, int(s[3])]
			if Game.DB.items.has(item) and not Game.looted.has("pk_" + id):
				add_pickup_now({"id": id, "item": item, "qty": qty if item.begins_with("ammo") or item in ["shells", "cell"] else 1, "x": p.x, "z": p.y, "y": gy})
				loose_n += 1

# the box itself, while its piece of the map is in
func _stash_prop(o: Dictionary, k: String) -> void:
	if _stash_nodes.has(o.id) and is_instance_valid(_stash_nodes[o.id]):
		return
	var h := absi(hash(String(o.id)))
	var n := ItemModels.container(String(o.box), h)
	n.set_meta("chest", String(o.id))
	add_child(n)
	var x := float(o.x)
	var z := float(o.z)
	# lying with the ground
	var up := Vector3(Game.height(x - 0.4, z) - Game.height(x + 0.4, z), 0.8, Game.height(x, z - 0.4) - Game.height(x, z + 0.4)).normalized()
	var b := Basis(Vector3.UP, float(h % 628) / 100.0)
	n.basis = Basis(Quaternion(Vector3.UP, up)) * b
	n.global_position = Vector3(x, float(o.y) - 0.015, z)
	if String(o.box) in ["cooler", "ration", "suitcase"]:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = {"cooler": Vector3(0.53, 0.35, 0.33), "ration": Vector3(0.5, 0.35, 0.35), "suitcase": Vector3(0.52, 0.17, 0.36)}[String(o.box)]
		cs.shape = bs
		cs.position.y = bs.size.y * 0.5
		sb.add_child(cs)
		n.add_child(sb)
	_stash_nodes[o.id] = n
	n.set_meta("in", k)

# a pickup added after its chunk was built gets its model straight away
var _added := {}
func add_pickup_now(o: Dictionary) -> void:
	if _added.has(String(o.id)):
		spawn_chunk(key_of(float(o.x), float(o.z)))
		return
	_added[String(o.id)] = true
	_add("pickup", o)
	spawn_chunk(key_of(float(o.x), float(o.z)))

var egg_nodes := {}
func despawn_chunk(key: String) -> void:
	for o in grid.get(key, []):
		if o._k == "egg" and egg_nodes.has(o.id):
			egg_nodes[o.id].queue_free()
			egg_nodes.erase(o.id)
		if o._k == "chest" and _stash_nodes.has(o.id):
			if is_instance_valid(_stash_nodes[o.id]):
				_stash_nodes[o.id].queue_free()
			_stash_nodes.erase(o.id)
		if o._k == "pickup" and pickup_nodes.has(o.id):
			pickup_nodes[o.id].queue_free()
			pickup_nodes.erase(o.id)

# ---------------------------------------------------------------- what's in front of you
func label_of(o: Dictionary) -> Variant:
	match String(o._k):
		"dispatch": return "Inspect courier beacon"
		"chest":
			# (build 53: "specify if a chest is empty") said so before you open it
			if _chest_empty(o):
				return (String(o.name) if o.has("name") else "Container") + " (empty)"
			if o.get("lock") != null and not Game.opened.has("u_" + String(o.id)):
				return "Pick lock (" + LOCK_NAMES[clampi(int(o.lock), 0, 3)] + ")"
			if o.get("owned", false) and not Game.opened.has(String(o.id)):
				return "Steal from " + String(o.get("name", "someone's things"))
			return "Open " + String(o.name) if o.has("name") else "Search container"
		"pickup":
			if Game.looted.has("pk_" + String(o.id)):
				return null
			return ("Steal " if o.get("owned") else "Take ") + Game.iname(o.item) + (" (" + str(int(o.qty)) + ")" if int(o.get("qty", 1)) > 1 else "")
		"term":
			if String(o.kind) == "lore":
				var lk := term_lock(o)
				if lk > 0 and not Game.opened.has("t_" + String(o.id)):
					return "Hack terminal (" + ["", "Easy", "Average", "Hard"][lk] + ")"
				return "Read terminal"
			return "Use terminal"
		"bench":
			return "Use workbench"
		"ldoor":
			if Game.opened.has("d_" + String(o.id)):
				var dd := Doors.of_ldoor(o)
				if not dd.is_empty():
					return "Close the door" if Doors.is_open(dd) else "Open the door"
				return "Go through the door"
			return "Pick lock (" + LOCK_NAMES[clampi(int(o.get("lock", 0)), 0, 3)] + ")"
		"door":
			return "Enter the core chamber" if Game.flags.get("doorOpen") else "Open core chamber"
		"point":
			return point_label(o)
		"egg":
			return Eggs.label(o)
	return null

func best(pp: Vector3, fwd: Vector3, bd: float) -> Dictionary:
	var found := {}
	# what the crosshair points at, not what's merely nearby: the prompt is for the thing you're looking at, and
	# looking away from a safe takes its prompt (and its USE) with it (build 20)
	var eye := pp + Vector3.UP * 1.5
	var aim := fwd
	if Game.player and Game.player.get("cam"):
		# from the look itself (the camera's transform can lag a frame behind it)
		var yw := float(Game.player.yaw)
		var pt := float(Game.player.pitch)
		aim = Vector3(-sin(yw) * cos(pt), sin(pt), -cos(yw) * cos(pt))
	var best_s := INF
	var kx := floori((pp.x - Game.x0) / CH)
	var kz := floori((pp.z - Game.z0) / CH)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for o in grid.get(str(kx + dx) + "_" + str(kz + dz), []):
				var r := 3.4
				match String(o._k):
					"chest", "bench": r = 3.0
					"ldoor": r = 2.6
					"door": r = 4.0
					"pickup": r = 2.4
					"point": r = float(o.get("r", 3.4))
				if o.has("y") and o._k != "door" and absf(pp.y - float(o.y)) > 2.6:
					continue
				var x := float(o.x)
				var z := float(o.z)
				if o._k == "point" and o.has("pr"):
					var d0 := maxf(0.001, Vector2(pp.x - x, pp.z - z).length())
					var k := minf(1.0, float(o.pr) / d0)
					x += (pp.x - x) * k
					z += (pp.z - z) * k
				var to := Vector3(x - pp.x, 0, z - pp.z)
				var d := to.length()
				var prio := 0.9 if o.has("prio") else 0.0
				# street doors give way to anyone standing near them (a bartender by the saloon door)
				# (unless you're looking straight at the door)
				if o._k == "point" and String(o.id) in ["cellin", "cellout"]:
					r = minf(r, 2.4)
					prio = 0.0
				if d > r or d - prio >= bd:
					continue
				var oy: float = float(o.y) if o.has("y") else Game.height(x, z)
				var mid := Vector3(x, oy + (0.15 if o._k == "pickup" else 0.5), z)
				var dot := 1.0
				if o._k in ["ldoor", "door"] or o.has("pr"):
					# doors and big quest points: facing them is enough
					if d > 1.2 and fwd.dot(to / d) < 0.45:
						continue
				else:
					var v := mid - eye
					dot = aim.dot(v.normalized()) if v.length() > 0.05 else 1.0
					var need := 0.82 if d > 1.6 else (0.6 if d > 0.8 else 0.3)
					if dot < need:
						continue
				var l = label_of(o)
				if l == null:
					continue
				var sc := d - prio + (1.0 - dot) * 6.0
				if sc >= best_s:
					continue
				best_s = sc
				found = {"k": "obj", "o": o, "label": String(l), "d": d - prio, "at": Vector3(x, oy, z)}
	# nothing through walls: the eye must see the object (doors and wall-mounted things are allowed their own wall)
	if not found.is_empty() and found.o._k not in ["ldoor", "door"] and not found.o.has("pr"):
		var small: bool = found.o._k == "pickup"
		var at: Vector3 = found.at + Vector3.UP * (0.25 if small else 0.9)
		var q := PhysicsRayQueryParameters3D.create(eye, at, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		# things on the ground must be in plain sight; furniture-sized things may sit against their own wall
		# (a chest's own wall must be behind it, not between you: the ray stops within half a metre of the chest)
		if not hit.is_empty() and (hit.position.distance_to(at) > 0.45 if small else Vector2(hit.position.x - at.x, hit.position.z - at.z).length() > 0.6):
			return {}
	return found

# ---------------------------------------------------------------- using things
func use(o: Dictionary) -> void:
	match String(o._k):
		"dispatch": main.events.inspect_case()
		"chest": _chest(o)
		"pickup": _pickup(o)
		"term": _terminal(o)
		"bench": main.hud.open_craft(true)
		"ldoor": _ldoor(o)
		"door": _core_door(o)
		"point": point_use(o)
		"egg": Eggs.use(o)

func _chest_empty(o: Dictionary) -> bool:
	var st = Game.opened.get(String(o.id))
	return st is Array and st.is_empty()

func _chest(o: Dictionary) -> void:
	var id := String(o.id)
	if o.get("lock") != null and not Game.opened.has("u_" + id):
		main.hud.screens.open_lock(int(o.lock), String(o.get("name", "Container")), func(ok):
			if ok:
				Game.opened["u_" + id] = true
				Game.add_xp(10 + int(o.lock) * 10)
				if o.get("owned", false):
					_steal(String(o.get("name", "a container")))
				_chest(o))
		return
	if o.get("owned", false) and o.get("lock") == null and not Game.opened.has(id):
		_steal("from " + String(o.get("name", "someone's things")))
	if not Game.opened.has(id):
		var out: Array = []
		for f in o.get("fixed", []):
			out.append([String(f[0]), int(f[1])])
		var n := 0 if o.get("plain", false) else (1 if o.has("fixed") else 2 + (1 if randf() < 0.4 else 0))
		var tier := String(o.get("tier", "common"))
		# (build 81: "loot improvements") a lock is worth picking: one more find, and that one from the next tier up
		var lk := int(o.get("lock", -1)) if o.get("lock") != null else -1
		if lk >= 0 and not o.get("plain", false):
			n += 1
		# (build 104) a stash box holds its own sort of thing, and one find besides
		if o.has("box"):
			var pool: Array = STASH.get(String(o.box), [])
			for i in randi_range(2, 3) + (1 if tier != "common" else 0):
				var pe: Array = pool[randi() % pool.size()]
				out.append([String(pe[0]), randi_range(int(pe[1]), int(pe[2]))])
			n = 1 + (1 if lk >= 0 else 0)
		for i in n:
			var tt := tier
			# and further out in the game the finds get better: from level 4 a chance each roll comes from the tier
			# above, rising to a third by level 16 (a locked box's extra find always does)
			if (lk >= 0 and i == n - 1) or randf() < clampf((Game.level - 3) * 0.025, 0.0, 0.33):
				tt = {"common": "uncommon", "uncommon": "rare"}.get(tier, tier)
			var table: Array = Game.DB.loot.get(tt, [])
			if table.is_empty():
				break
			var e: Array = table[randi() % table.size()]
			out.append([String(e[0]), randi_range(int(e[1]), int(e[2]))])
		# rounds that fit the guns you carry, mostly: a box of shells is no use to someone with a laser
		out = fit_ammo(out)
		if Game.perks.has("scrounger") and not o.get("plain", false):
			out.append([["ammo_9", "ammo_rifle", "shells", "ammo_44"][randi() % 4], 6 + randi() % 8])
		var merged := {}
		for it in out:
			if it[0] == "caps" or Game.DB.items.has(it[0]):
				merged[it[0]] = int(merged.get(it[0], 0)) + int(it[1])
		var items := []
		for k in merged:
			var c: int = merged[k]
			if k == "caps" and Game.perks.has("lucky_find"):
				c = ceili(c * 1.5)
			items.append([k, c])
		Game.opened[id] = items
	Sfx.play("k_creak", -6.0)
	main.hud.screens.open_loot(String(o.get("name", "Container")), Game.opened[id], func(_empty): pass, Callable(), true, not [false, "", null].has(o.get("owned", false)))

# breaking into someone's property costs karma, and a guard who sees it comes for you
# Taking what isn't yours. Unseen, it costs a little karma. Seen (anyone nearby with a clear look at you, and how
# far they notice depends on how well you're sneaking) it costs more, and their people think less of you; get
# caught a third time and the owner stops warning you.
const CAUGHT := ["Hey! Put that back!", "Thief! I saw that.", "That's not yours, friend.", "Drop it. Now.", "I'm watching you."]
func _steal(what := "", owner := "") -> bool:
	var pp: Vector3 = main.player.global_position
	var vis: float = main.player.visibility()
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var seen = null
	for n in main.npcs:
		if not is_instance_valid(n) or not n.visible or n.get("hostile") == true or n.get("follow") == true:
			continue
		var dd: float = n.global_position.distance_to(pp)
		if dd > 13.0 * vis + 2.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.6, pp + Vector3.UP * 1.0, 1)
		q.exclude = [main.player.get_rid(), n.get_rid()]
		if space.intersect_ray(q).is_empty():
			seen = n
			if String(n.id) == owner:
				break
	if seen == null:
		Game.add_karma(-2, "Stole " + what if what != "" else "Stole")
		Game.msg("Nobody saw.")
		return false
	Game.add_karma(-6, "Caught stealing")
	var line: String = CAUGHT[randi() % CAUGHT.size()]
	Game.msg(String(seen.display_name) + ": \"" + line + "\"")
	main.speak(line, String(seen.id))
	var f = Game.STORY.get("npc_faction", {}).get(String(seen.id))
	if f != null:
		Game.rep(String(f), -2)
	Game.flags["caught"] = int(Game.flags.get("caught", 0)) + 1
	if int(Game.flags.caught) >= 3 and not String(seen.id) in main.ESSENTIAL and not String(seen.id) in main.CHILDREN:
		main.provoke(seen, 0.0, Vector3.FORWARD)
	return true

func _pickup(o: Dictionary) -> void:
	if o.get("owned"):
		_steal(Game.iname(o.item), String(o.owned))
	Game.looted["pk_" + String(o.id)] = true
	# (build 26) something you dropped is yours again, and gone from the ground for good
	if Game.drops.has(String(o.id)):
		Game.drops.erase(String(o.id))
		Game.looted.erase("pk_" + String(o.id))
	Game.give(String(o.item), int(o.get("qty", 1)))
	if o.get("owned"):
		Game.stolen[String(o.item)] = int(Game.stolen.get(String(o.item), 0)) + int(o.get("qty", 1))
	Sfx.play("k_cloth1", -4.0)
	Game.msg(("Stole " if o.get("owned") else "Picked up ") + Game.iname(o.item) + (" x" + str(int(o.qty)) if int(o.get("qty", 1)) > 1 else ""))
	if pickup_nodes.has(o.id):
		pickup_nodes[o.id].queue_free()
		pickup_nodes.erase(o.id)
	Game.check_quests()

func _terminal(o: Dictionary) -> void:
	Sfx.play("k_click", -8.0)
	var G := Game.G
	match String(o.kind):
		"lore":
			var l: Dictionary = Game.DB.lore.get(String(o.lore), {})
			var lk := term_lock(o)
			var lore := String(o.lore)
			var txt := String(l.get("t", ""))
			# long entries split at their blank lines into a menu of records
			var parts := txt.split("\n\n", false)
			var items: Array = []
			if parts.size() >= 3:
				for i in parts.size():
					items.append(["Record %d of %d" % [i + 1, parts.size()], parts[i]])
			else:
				items.append([String(l.get("h", "Entry")), txt])
			main.hud.term.open(String(l.get("h", "TERMINAL")), items, lk, String(o.id), func():
				if (lk == 0 or Game.opened.has("t_" + String(o.id))) and not Game.flags.has("read_" + lore):
					Game.flags["read_" + lore] = 1
					Game.add_xp(20)
					Game.check_quests())
		"tower":
			if G.questDone("static"):
				main.hud.screens.open_term("RELAY 4 // STATUS", "> CARRIER: ONLINE\n> POWER: 3/3 CELLS\n> LISTENERS: 3 SETTLEMENTS\n\nBroadcasting on all bands. Somebody out there is answering.")
			elif G.questActive("static") and Game.count("fusion_cell") >= 3:
				Game.take("fusion_cell", 3)
				Game.complete("static")
				Game.msg("The relay hums to life.")
			else:
				Game.msg("NO POWER. Insert 3 fusion cells. (" + str(Game.count("fusion_cell")) + "/3)")
		_:
			if not Game.killed.has("brute"):
				Game.msg("Something is in the way of that.")
			else:
				if not G.questKnown("meridian"):
					Game.start("meridian")
				main.start_dialog(null, "core")

# about a third of the valley's terminals are password-locked (never the ones in Haven 12, the relay or the core)
func term_lock(o: Dictionary) -> int:
	if Game.area == "vault" or String(o.get("kind", "")) != "lore" or o.has("lock"):
		return int(o.get("lock", 0))
	var h := absi(hash(String(o.id) + "lock"))
	if h % 100 < 62:
		return 0
	return 1 + h % 3

func _cross(o: Dictionary, col) -> void:
	# a door you have opened: step through it to the other side (the door model itself stays shut)
	var pp: Vector3 = main.player.global_position
	var n := Vector3(0, 0, 1)
	if col is Dictionary:
		n = Vector3(1, 0, 0) if float(col.x1) - float(col.x0) < float(col.z1) - float(col.z0) else Vector3(0, 0, 1)
	var c := Vector3(float(o.x), 0, float(o.z))
	var side := signf((pp - c).dot(n))
	if side == 0.0:
		side = 1.0
	var to := c - n * side * 1.3
	to.y = Game.height(to.x, to.z) + 0.2
	if o.has("y"):
		to.y = maxf(to.y, float(o.y) + 0.2)
	main.player.global_position = to
	main.player.velocity = Vector3.ZERO
	Sfx.play("k_door_open", -2.0)

func _ldoor(o: Dictionary) -> void:
	var id := String(o.id)
	# build 26: a locked door is a door that swings, once it's picked
	var dd := Doors.of_ldoor(o)
	if Game.opened.has("d_" + id):
		if not dd.is_empty():
			Doors.toggle(dd)
		else:
			_cross(o, o.get("col"))
		return
	main.hud.screens.open_lock(int(o.get("lock", 0)), "Door", func(ok):
		if ok:
			Game.opened["d_" + id] = true
			Game.add_xp(10 + int(o.get("lock", 0)) * 10)
			if o.get("owned", false):
				_steal()
			if not dd.is_empty():
				Doors.toggle(dd)
			else:
				_cross(o, o.get("col")))

func _core_door(o: Dictionary) -> void:
	if Game.flags.get("doorOpen"):
		_cross(o, o.get("collider"))
		return
	if not Game.has("keycard"):
		Game.msg("Sealed. Requires a Meridian Keycard.")
		Sfx.play("k_metal_click", -6.0)
		return
	# (build 44) Keys to Meridian at length: the card on its own is two winters out of date
	if Game.quests.has("keys") and not Game.quests.keys.done and not Game.flags.get("km_keyed"):
		Game.flags["km_tried"] = 1
		Game.msg("The reader takes the card, thinks about it, and spits it back. A red line crawls across the little screen: ACCESS CODE EXPIRED · SEE SHIFT SUPERVISOR.")
		Sfx.play("k_metal_click", -4.0)
		Game.check_quests()
		return
	Game.flags["doorOpen"] = true
	Sfx.play("o_hatch_open")
	Game.msg("The core chamber grinds open.")
	_cross(o, o.get("collider"))
	Game.check_quests()

# ---------------------------------------------------------------- quest points (pointLabel / pointUse in main.js)
func _qp(o: Dictionary) -> Dictionary:
	var id := String(o.id)
	# (build 74: "elevator calls can't see menu at varying floors") the point's own entry first: build 65 let numbered
	# points (rr_m0, rr_m1, rr_m2) share their base's entry by dropping the trailing digits, which also turned the
	# lift's buttons on floors two, three, eight and twelve (spire_lift_2 ... spire_lift_12) into "spire_lift_", a
	# point nobody wrote: no prompt there, and no way to call the lift from those floors
	var pts: Dictionary = Game.L.get("points", {})
	if pts.has(id):
		return pts[id]
	var base := id
	while base.length() > 0 and base[base.length() - 1] >= "0" and base[base.length() - 1] <= "9":
		base = base.substr(0, base.length() - 1)
	return Game.L.get("points", {}).get(base, {})

func point_label(o: Dictionary) -> Variant:
	var id := String(o.id)
	if id.begins_with("home:"):
		return Homes.label(o)
	if id.begins_with("works:"):
		return Works.label(o)
	if id.begins_with("door:"):
		return Doors.label(o)
	if id.begins_with("bed:"):
		return Gardens.label(o)
	# (build 52) a Vox or a note lying about
	if (id.begins_with("vox_") or id.begins_with("note_")) and VoxLog.inst:
		return VoxLog.inst.label(id)
	# (build 57) 1923's shopkeepers and street sellers
	if id.begins_with("dshop:") or id.begins_with("dcart:"):
		return DreamLife.inst.label(id) if DreamLife.live() else null
	var G := Game.G
	match id:
		"vaultExit":
			return "Go up to the surface" if Game.flags.get("leftVault") else "Open the great door"
		"recycler":
			return "Inspect the water recycler"
		"well":
			# (build 62) Ada Calloway's letter: "come by the square and call down"
			if G.questActive("calloway_well") and G.qStage("calloway_well") == 1:
				return "Call down the well"
			return "Draw a water sample" if not G.questDone("bad_water") and not G.has("sample_well") else "Drink from the well"
		"pool":
			return "Take a glowing water sample" if not G.questDone("bad_water") and not G.has("sample_glow") else null
		"board":
			return "Collect bounty" if G.qStage("bounty") == 1 else "Read bounty board"
	var qp := _qp(o)
	if qp.has("label"):
		var l = Game.vm.call_value(qp.label, [_pt(o)])
		return null if l == null else Game.vm.to_str(l)
	match id:
		"blackjack": return "Play blackjack"
		"roulette": return "Play roulette"
		"dice": return "Play dice"
		"patsyPanel": return "Open Old Patsy's service panel" if G.qStage("patsy") == 0 else null
		"buggy": return null
		"haven":
			if G.has("regulator") and Game.flags.get("coreChoice") == "scram":
				return "Deliver the regulator to Haven 12"
			return "Enter Haven 12" if Game.flags.get("leftVault") and not Game.flags.get("ending") else null
	if id.begins_with("slots"):
		return "Play Old Patsy" if id == "slots0" else "Play the slots"
	return null

# the object the original's label/use functions see
func _pt(o: Dictionary) -> Dictionary:
	var p := {}
	for k in o:
		if not String(k).begins_with("_"):
			p[k] = o[k]
	return p

# (build 62) the card's title from the prompt: "Read the letters on the desk" is The letters on the desk
static func read_title(l: String) -> String:
	for pre in ["Read the ", "Look at the "]:
		if l.begins_with(pre):
			return "The " + l.substr(pre.length())
	for pre in ["Read ", "Look at "]:
		if l.begins_with(pre):
			var r := l.substr(pre.length())
			return r.substr(0, 1).to_upper() + r.substr(1)
	return ""

const _SYS := ["Added to your notes", "Note added", "Vox added", "New quest", "Quest updated", "Quest complete", "Received ", "Level up",
	"Discovered", "+", "Took ", "Dropped "]
static func _is_sys(t: String) -> bool:
	for pre in _SYS:
		if t.begins_with(pre):
			return true
	return false

func _read_card(id: String, title: String, cap: Array) -> void:
	var body: Array = []
	var foot: Array = []
	for t in cap:
		if _is_sys(String(t)):
			foot.append(String(t))
		else:
			body.append(String(t))
	var text := "\n\n".join(body)
	var vl: VoxLog = VoxLog.inst
	# the story opened its own card (a photograph with something to do): what else it said goes under it
	if vl.reading():
		vl.add_foot(body + foot)
		return
	if text.length() < 24:
		for t in cap:
			Game.message.emit(String(t))
		return
	# kept in the Pip's NOTES: the story's own note gets the words read with it; otherwise the reading itself
	var notes: Dictionary = Game.flags.get("notes", {})
	if Game.last_note_id != "" and notes.has(Game.last_note_id):
		var nt := String(notes[Game.last_note_id].get("t", ""))
		if not nt.contains(text):
			notes[Game.last_note_id]["t"] = nt + "\n\n" + text
	elif not notes.has("read_" + id):
		notes["read_" + id] = {"h": title, "t": text, "day": int(Game.day), "n": notes.size()}
		Game.flags["notes"] = notes
		foot.append("Added to your notes: " + title)
	elif String(notes["read_" + id].get("t", "")) != text:
		notes["read_" + id]["t"] = text
	Sfx.play("k_page", -8.0)
	vl.show_card(title, text, [], foot)

func point_use(o: Dictionary) -> void:
	var id := String(o.id)
	if id.begins_with("home:"):
		Homes.use(o)
		return
	if id.begins_with("works:"):
		Works.use(o)
		return
	if id.begins_with("door:"):
		Doors.use(o)
		return
	if id.begins_with("bed:"):
		Gardens.use(o)
		return
	if (id.begins_with("vox_") or id.begins_with("note_")) and VoxLog.inst:
		VoxLog.inst.take(id)
		return
	if id.begins_with("dshop:") or id.begins_with("dcart:"):
		if DreamLife.live():
			DreamLife.inst.use(id)
		return
	var G := Game.G
	match id:
		"recycler":
			Game.msg("The regulator housing is split end to end. Pell has wrapped it in tape nine times.")
			Sfx.play("k_click", -8.0)
			return
		"vaultExit":
			if Game.flags.get("leftVault"):
				main.vault_travel(false)
			elif not Game.flags.get("metOverseer"):
				Game.msg("The Overseer wants to see you first. Her office is down the corridor.")
				Sfx.play("k_metal_click", -6.0)
			elif not Game.has("pipe_pistol"):
				Game.msg("Draw your gear from the Security locker before you go.")
				Sfx.play("k_metal_click", -6.0)
			else:
				main.leave_vault()
			return
		"well":
			if point_label(o) == "Call down the well":
				G.talk("cal_well")
				return
			if point_label(o) == "Drink from the well":
				Game.hp = minf(Game.hp_max, Game.hp + 6.0)
				Sfx.play("o_splash", -6.0)
				Game.msg("You haul up the bucket and drink. Gritty, slightly green.")
			else:
				Sfx.play("k_switch", -4.0)
				Game.give("sample_well", 1)
				Sfx.play("k_cloth1", -4.0)
				Game.msg("You crank the bucket up and fill a flask. The water is faintly green.")
				Game.check_quests()
			Game.stats_changed.emit()
			return
		"pool":
			Game.give("sample_glow", 1)
			Sfx.play("o_splash")
			Game.msg("You fill a flask at arm's length. It glows.")
			Game.check_quests()
			return
		"board":
			_board()
			return
		"haven":
			# (build 46) not with Kess's Bloodhound still on your trail: you'd lead him to the door
			if G.has("regulator") and Game.flags.get("coreChoice") == "scram" and Game.quests.has("regroad") and not Game.quests.regroad.done and Game.stage("regroad") < 4:
				# (build 65) two more stages before the delivery: the Bloodhound's camp and Kess's chalked waymarkers
				if Game.stage("regroad") < 2:
					Game.msg("Not yet. Kess's people are on your trail, and you'd be leading them straight to four hundred people behind a door.")
				else:
					Game.msg("Not yet. Kess's chalk is still on the waymarkers below Meridian, pointing whoever she sends next the way you went.")
				return
			if G.has("regulator") and Game.flags.get("coreChoice") == "scram":
				Game.take("regulator", 1)
				Sfx.play("o_bigdoor")
				Game.finish("sealed")
			else:
				main.vault_travel(true)
			return
	var qp := _qp(o)
	var lbl = Game.vm.call_value(qp.label, [_pt(o)]) if qp.has("label") and qp.has("use") else null
	if lbl != null and Game.vm.truthy(lbl):
		var p := _pt(o)
		# (build 62) something you read or look at opens on a card, and goes into your notes
		var title := String(qp.card) if qp.has("card") else read_title(str(lbl))
		if title != "" and VoxLog.inst != null:
			Game.read_cap = []
			Game.last_note_id = ""
		Game.vm.call_value(qp.use, [p])
		for k in p:
			o[k] = p[k]
		if Game.read_cap != null:
			var cap: Array = Game.read_cap
			Game.read_cap = null
			_read_card(id, title, cap)
		Game.check_quests()
		return
	if id in ["blackjack", "roulette", "dice"]:
		main.hud.casino.open(id)
		return
	if id.begins_with("slots"):
		main.hud.casino.open("slots", int(id.substr(5)))
		return
	if id == "patsyPanel":
		if int(Game.stats.agility) < 5 and not G.has("gears"):
			Game.msg("The panel screws are seized. You need a steadier hand (Agility 5) or a spare gear to lever it.")
			Sfx.play("k_metal_click", -6.0)
			return
		Game.give("governor_chip", 1)
		Sfx.play("k_metal_latch", -2.0)
		Game.msg("Behind the panel, soldered across the payout line: a little board labelled GOVERNOR. You pocket it.")
		Game.check_quests()
	elif id == "buggy":
		Game.msg("A dune buggy with no engine, two flat tyres and a family of lizards in the seat. Brannock might know more.")

# the bounty board by the sheriff's office: one posted job at a time, paid on return
func _board() -> void:
	var G := Game.G
	Sfx.play("k_page", -4.0)
	if G.qStage("bounty") == 1:
		Game.complete("bounty")
		Game.flags.erase("bounty")
		return
	if G.questActive("bounty"):
		Game.msg(Game.stage_text("bounty"))
		return
	var list: Array = Game.L.get("bounties", [])
	if list.is_empty():
		return
	# (build 41) only bounties on what's out there at your level
	var fit: Array = list.filter(func(x): return Difficulty.gate(String(x[0])) == String(x[0]))
	if not fit.is_empty():
		list = fit
	var b: Array = list[randi() % list.size()]
	var type := String(b[0])
	var pay := roundi(float(b[2]) * (1.0 + Game.level * 0.06))
	Game.flags["bounty"] = {"type": type, "n": int(b[1]), "base": int(Game.kills.get(type, 0)), "pay": pay}
	Game.start("bounty")
	Game.msg("Bounty: %d %ss for %d chits." % [int(b[1]), String(Game.DB.enemies.get(type, {}).get("n", type)), pay])
