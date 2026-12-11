# (build 44: "allow them to be harvested and seeds planted") every raised bed in the valley can be picked bare and
# sown again. A bed starts grown. Harvest it for a few vegetables (and, as often as not, a twist of seed back); a bare
# bed takes a twist of seed and comes up over most of a day, the crop rising out of the soil as it grows.
class_name Gardens
extends RefCounted

const GROW_H := 18.0            # game hours from seed to picking (a day is 24)
const CROPS := ["gr_beans", "gr_squash", "gr_greens", "gr_tomato"]
static var crops := {}          # bed id -> its Crop node

static func bid(d: Dictionary) -> String:
	return "bed:%d_%d" % [int(round(float(d.x) * 2.0)), int(round(float(d.z) * 2.0))]

static func now_h() -> float:
	return (float(Game.day) + float(Game.time)) * 24.0

static func state(id: String) -> Dictionary:
	var beds: Dictionary = Game.flags.get("beds", {})
	return beds.get(id, {"s": "grown"})

static func _put_state(id: String, st: Dictionary) -> void:
	var beds: Dictionary = Game.flags.get("beds", {})
	beds[id] = st
	Game.flags["beds"] = beds
	refresh(id)

static func growth(id: String) -> float:
	var st := state(id)
	match String(st.s):
		"grown":
			return 1.0
		"planted":
			return clampf((now_h() - float(st.get("t", 0.0))) / GROW_H, 0.0, 1.0)
	return 0.0

static func label(o: Dictionary) -> Variant:
	var id := String(o.id)
	var st := state(id)
	if String(st.s) == "empty":
		return "Plant seeds in the bed" if Game.count("seeds") > 0 else "Plant seeds in the bed (you have none)"
	var g := growth(id)
	if g >= 1.0:
		return "Harvest the bed"
	return "Look at the bed (%d%% grown)" % int(g * 100.0)

static func use(o: Dictionary) -> void:
	var id := String(o.id)
	var st := state(id)
	if String(st.s) == "empty":
		if Game.count("seeds") <= 0:
			Game.msg("You need seeds. The Seed Exchange in Greenreach has them, and a harvest often gives a twist back.")
			return
		Game.take("seeds", 1)
		_put_state(id, {"s": "planted", "t": now_h()})
		Sfx.play("k_cloth1", -6.0)
		Game.msg("You work the soil over and press the seed in, a finger deep, and water it. Most of a day, and it'll be up.")
		return
	var g := growth(id)
	if g < 1.0:
		Game.msg("Shoots, coming on. About %d%% of the way to picking." % int(g * 100.0))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + int(now_h())
	var got: Array = []
	for i in rng.randi_range(2, 3):
		var c: String = CROPS[rng.randi() % CROPS.size()]
		var n := rng.randi_range(1, 2)
		Game.give(c, n)
		got.append("%s x%d" % [String(Game.DB.items.get(c, {}).get("n", c)), n])
	if rng.randf() < 0.6:
		var s := rng.randi_range(1, 2)
		Game.give("seeds", s)
		got.append("Seed Twist x%d" % s)
	_put_state(id, {"s": "empty"})
	Game.add_xp(5)
	Sfx.play("k_cloth1", -6.0)
	Game.msg("You pick the bed clean: " + ", ".join(got) + ".")

static func attach(n: Node3D, d: Dictionary) -> void:
	if String(d.k) == "glasshouse":
		for i in 2:
			var gc := n.get_node_or_null("Crop%d" % i) as Node3D
			if gc:
				gc.position.y = 0.66
				crops[bid(d) + "_%d" % i] = gc
				refresh(bid(d) + "_%d" % i)
		return
	var c := n.get_node_or_null("Crop") as Node3D
	if c == null:
		return
	c.position.y = Frontier.garden_top(d)
	crops[bid(d)] = c
	refresh(bid(d))

static func refresh(id: String) -> void:
	var c = crops.get(id)
	if c == null or not is_instance_valid(c):
		return
	var st := state(id)
	if String(st.s) == "empty":
		(c as Node3D).visible = false
		return
	(c as Node3D).visible = true
	var g := growth(id)
	(c as Node3D).scale = Vector3(1.0, lerpf(0.12, 1.0, g), 1.0)

# the planted beds grow as you watch (called now and then)
static func tick() -> void:
	var beds: Dictionary = Game.flags.get("beds", {})
	for id in beds:
		if String(beds[id].get("s", "")) == "planted":
			refresh(id)
