# Build 34: oddities. A handful of strange little things left about the valley for whoever looks closely: each
# says something when you examine it, some leave you something, and the Pip-Boy keeps count of how many you've found.
class_name Eggs
extends RefCounted

# id, x, z, what you're looking at, what it says, what it gives ([kind, value]: caps, item, luck)
const LIST := [
	["fridge", 863.0, -60.5, "an old refrigerator",
		"Someone rode out the bombs inside this refrigerator. The skeleton inside is still wearing its hat. It didn't work, but it was a nice try.", ["caps", 75]],
	["gnome", -19.2, 208.8, "a garden gnome",
		"A garden gnome, not a chip on him, grinning at the end of the world from among the cabbages. You give his hat a rub. You feel lucky.", ["luck", 1]],
	["stones", -66.0, 52.0, "three stones in a ring",
		"Three stones set very carefully in a ring, and scratched into the middle one, one number: 42. Under it, someone has left the answer's worth in caps.", ["caps", 42]],
	["radio", 601.0, 101.0, "a battered radio",
		"You turn the dial. A few bars of an old song through the hiss, then a voice, very far off: '...still out here. Still listening. If you can hear this, keep walking.' Then static.", ["item", "circuit"]],
	["boots", -126.0, 64.0, "a pair of boots sticking out of the sand",
		"A pair of good boots sticking straight up out of the dune, toes to the sky, as if their owner dived in head first. You decide not to dig.", ["caps", 20]],
	["shrine", 1288.0, -322.0, "a shrine of bottle caps",
		"A little shrine built of thousands of bottle caps, pressed into clay in the shape of a sun. Someone has left a single coin of the old world in the middle of it.", ["item", "medal"]],
]

static func all() -> Array:
	var out: Array = []
	for e in LIST:
		out.append({"id": "egg_" + String(e[0]), "egg": e[0], "x": e[1], "z": e[2], "what": e[3], "say": e[4], "give": e[5]})
	return out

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
