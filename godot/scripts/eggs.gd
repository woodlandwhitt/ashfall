# Build 34: oddities. A handful of strange little things left about the valley for whoever looks closely: each
# says something when you examine it, some leave you something, and the Pip-Boy keeps count of how many you've found.
class_name Eggs
extends RefCounted

# id, x, z, what you're looking at, what it says, what it gives ([kind, value]: caps, item, luck)
const LIST := [
	["fridge", 863.0, -60.5, "an old refrigerator",
		"Someone rode out the bombs inside this refrigerator. The skeleton inside is still wearing its hat. It didn't work, but it was a nice try.", ["caps", 75]],
	# (build 41: "move this away from right outside the vault") among Greenreach's beds, where a gnome belongs
	["gnome", 1226.0, -86.6, "a garden gnome",
		"A garden gnome, not a chip on him, grinning at the end of the world from among the cabbages. You give his hat a rub. You feel lucky.", ["luck", 1]],
	["stones", -66.0, 52.0, "three stones in a ring",
		"Three stones set very carefully in a ring, and scratched into the middle one, one number: 42. Under it, someone has left the answer's worth in chits.", ["caps", 42]],
	["radio", 601.0, 101.0, "a battered radio",
		"You turn the dial. A few bars of an old song through the hiss, then a voice, very far off: '...still out here. Still listening. If you can hear this, keep walking.' Then static.", ["item", "circuit"]],
	["boots", -126.0, 64.0, "a pair of boots sticking out of the sand",
		"A pair of good boots sticking straight up out of the dune, toes to the sky, as if their owner dived in head first. You decide not to dig.", ["caps", 20]],
	["shrine", 1288.0, -322.0, "a shrine of bottle caps",
		"A little shrine built of thousands of bottle caps, pressed into clay in the shape of a sun. Someone has left a single coin of the old world in the middle of it.", ["item", "medal"]],
]

# (build 41: "implement something like a collectible around the map") the Tin Soldiers: fifteen hand-painted toy
# soldiers, a whole regiment somebody scattered across the valley, one in or near every town. Each one is worth a
# little; the full regiment is worth more (the collector's reward, and a point of Aim for the eye it took)
const TIN := ["dustwell", "gantry", "bunker", "relay_k", "tinrow", "kettle", "saltreach", "ironside", "pilgrim", "spur",
	"cinder_gap", "lantern_row", "stillwater", "glass_camp", "scrapjaw"]
const TIN_NAMES := ["the Drummer", "the Bugler", "the Colour Sergeant", "the Grenadier", "the Lancer", "the Sapper", "the Piper",
	"the Rifleman", "the Gunner", "the Scout", "the Cook", "the Medic", "the Signaller", "the Officer", "the General"]
static func tin_at(i: int) -> Vector2:
	var key: String = TIN[i]
	var L: Dictionary = Game.region.get("locs", {}).get(key, Game.STORY.get("locs", {}).get(key, {}))
	if L.is_empty():
		return Vector2(INF, INF)
	var a := float(absi(hash(key)) % 628) / 100.0
	var r := clampf(float(L.get("r", 30)) * 0.55, 8.0, 26.0)
	for k in 12:
		var p := Vector2(float(L.x) + cos(a + k * 0.52) * r, float(L.z) + sin(a + k * 0.52) * r)
		if not Frontier.on_road(p.x, p.y) and not Frontier.indoors(p.x, p.y):
			return p
	return Vector2(float(L.x) + cos(a) * r, float(L.z) + sin(a) * r)

static func all() -> Array:
	var out: Array = []
	for e in LIST:
		out.append({"id": "egg_" + String(e[0]), "egg": e[0], "x": e[1], "z": e[2], "what": e[3], "say": e[4], "give": e[5]})
	for i in TIN.size():
		var p := tin_at(i)
		if p.x == INF:
			continue
		out.append({"id": "tin_%02d" % i, "egg": "tin", "n": i, "x": p.x, "z": p.y, "what": "a tin soldier (%s)" % TIN_NAMES[i],
			"say": "A toy soldier, hand-painted tin, %s of a regiment somebody scattered across the valley. On the base, scratched small: %d OF 15." % [TIN_NAMES[i], i + 1],
			"give": ["xp", 25]})
	return out

static func tins() -> int:
	var n := 0
	for i in TIN.size():
		if Game.flags.has("tin_%02d" % i):
			n += 1
	return n

static func found() -> int:
	var n := 0
	for e in LIST:
		if Game.flags.has("egg_" + String(e[0])):
			n += 1
	return n

static func label(o: Dictionary) -> String:
	return "Examine " + String(o.what)

static func use(o: Dictionary) -> void:
	var id := String(o.id)
	Game.msg(String(o.say))
	if Game.flags.has(id):
		return
	Game.flags[id] = 1
	var g: Array = o.give
	if String(o.egg) == "tin":
		Game.add_xp(int(g[1]))
		Sfx.cue("q_update")
		var t := tins()
		Game.msg("Tin soldiers found: %d of %d" % [t, TIN.size()])
		if t == TIN.size() and not Game.flags.has("tin_all"):
			Game.flags["tin_all"] = 1
			Game.caps += 300
			Game.stats["aim"] = mini(10, int(Game.stats.get("aim", 5)) + 1)
			Game.msg("The whole regiment! Fifteen tin soldiers, all present. (+300 chits, +1 Aim)")
		return
	match String(g[0]):
		"caps":
			Game.caps += int(g[1])
			Sfx.play("k_coins", -4.0)
		"item":
			if Game.DB.items.has(String(g[1])):
				Game.give(String(g[1]), 1)
		"luck":
			Game.stats["luck"] = mini(10, int(Game.stats.get("luck", 5)) + int(g[1]))
	Sfx.cue("q_update")
	Game.msg("Oddities found: %d of %d" % [found(), LIST.size()])

# the thing itself, standing on the ground at its spot (origin on the ground)
static func model(o: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Egg_" + String(o.egg)
	var kit := Frontier.Kit.new()
	match String(o.egg):
		"fridge":
			kit.box("paint_white", Vector3(0, 0.85, 0), Vector3(0.75, 1.7, 0.7), 2)
			kit.box("metal_dk", Vector3(0.3, 1.05, 0.36), Vector3(0.04, 0.5, 0.04), 0)
			# the door hanging open and a skull looking out, hat and all
			kit.box("paint_white", Vector3(-0.55, 0.85, 0.55), Vector3(0.05, 1.68, 0.7), 0, Basis(Vector3.UP, 1.1))
			kit.cyl("bone", Vector3(0, 1.1, 0.12), 0.12, 0.1, 0.22, 10, 0)
			kit.cyl("dark", Vector3(0, 1.3, 0.12), 0.22, 0.22, 0.02, 12, 0)
			kit.cyl("dark", Vector3(0, 1.32, 0.12), 0.12, 0.1, 0.12, 12, 0)
		"tin":
			# on a little crate so it can be seen: a toy soldier, red coat, blue trousers, black shako, a musket
			kit.box("plank", Vector3(0, 0.17, 0), Vector3(0.36, 0.34, 0.36), 2)
			var cols := ["cloth_red", "steel_blue", "army", "ochre"]
			var coat: String = cols[int(o.get("n", 0)) % cols.size()]
			kit.box("dark", Vector3(0, 0.355, 0), Vector3(0.1, 0.03, 0.1), 0)
			for s in [-1.0, 1.0]:
				kit.box("steel_blue", Vector3(s * 0.022, 0.4, 0), Vector3(0.03, 0.08, 0.035), 0)
			kit.box(coat, Vector3(0, 0.475, 0), Vector3(0.075, 0.08, 0.045), 0)
			kit.box("bone", Vector3(0, 0.535, 0), Vector3(0.04, 0.04, 0.04), 0)
			kit.box("dark", Vector3(0, 0.575, 0), Vector3(0.045, 0.05, 0.045), 0)
			kit.box("brass", Vector3(0, 0.556, 0.024), Vector3(0.02, 0.012, 0.005), 0)
			kit.box("log", Vector3(0.05, 0.5, 0), Vector3(0.012, 0.16, 0.012), 0)
		"gnome":
			kit.cyl("cloth_red", Vector3(0, 0.0, 0), 0.11, 0.09, 0.2, 10, 0)
			kit.cyl("steel_blue", Vector3(0, 0.2, 0), 0.09, 0.08, 0.12, 10, 0)
			kit.cyl("bone", Vector3(0, 0.3, 0), 0.07, 0.065, 0.08, 10, 0)
			kit.cyl("paint_white", Vector3(0, 0.27, 0.04), 0.06, 0.02, 0.1, 8, 0)
			kit.cone("cloth_red", Vector3(0, 0.37, 0), 0.08, 0.22, 10)
		"stones":
			for i in 3:
				var a := i * TAU / 3.0
				kit.cyl("rock", Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), 0.18, 0.14, 0.22 + i * 0.04, 7, 0)
			kit.cyl("rock", Vector3.ZERO, 0.14, 0.12, 0.12, 7, 0)
		"radio":
			kit.box("plank_dk", Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.5), 2)
			kit.box("metal_dk", Vector3(0, 0.62, 0), Vector3(0.44, 0.24, 0.2), 0)
			kit.box("brass", Vector3(0.1, 0.62, 0.105), Vector3(0.12, 0.12, 0.01), 0)
			kit.box("metal", Vector3(-0.15, 0.95, 0), Vector3(0.01, 0.45, 0.01), 0)
		"boots":
			for sx in [-0.09, 0.09]:
				kit.box("hide", Vector3(sx, 0.18, 0), Vector3(0.1, 0.36, 0.12), 0)
				kit.box("hide", Vector3(sx, 0.38, 0.06), Vector3(0.1, 0.07, 0.26), 0)
		"shrine":
			kit.cyl("rock", Vector3.ZERO, 0.6, 0.5, 0.3, 10, 2)
			kit.cyl("brass", Vector3(0, 0.3, 0), 0.4, 0.4, 0.03, 16, 0)
			for i in 12:
				var a := i * TAU / 12.0
				kit.box("brass", Vector3(cos(a) * 0.5, 0.33, sin(a) * 0.5), Vector3(0.18, 0.02, 0.05), 0, Basis(Vector3.UP, -a))
			kit.cyl("metal", Vector3(0, 0.33, 0), 0.06, 0.06, 0.02, 10, 0)
	kit.commit(root)
	return root
