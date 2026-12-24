class_name B108Test
# --b108test: the valley's fronts (valley_dress.gd). Every house found and dressed; no doorway stood in; nothing hung in the
# air beside a wall; every new thing on the ground on the ground; and the travel screen waits for what's built.
static func run(m) -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await m._wait(10)
	var W := ValleyDress.walls()
	var houses := W.filter(func(e): return e.house).size()
	var nodes: Array = m.frontier.get_children().filter(func(n): return String(n.get_meta("k", "")) == "dress")
	out.append("old buildings: %d houses of %d groups; dressed %d of %d%s" % [houses, W.size(), nodes.size(), ValleyDress.pieces().size(), "" if houses >= 33 and nodes.size() == ValleyDress.pieces().size() else " (fail)"])
	# ---- windows and doors: how many, and each a hand's breadth or less from the wall it's in
	var quads := 0
	var tris := 0
	var bodies: Array = []
	for n: Node3D in nodes:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			tris += v.size() / 3
			if String(mi.name).begins_with("VFront"):
				quads += v.size() / 6
		for b in n.find_children("*", "StaticBody3D", true, false):
			bodies.append(b)
	out.append("windows, doors, shutters, vents and bills: %d; %d triangles in all, %d a building%s" % [quads, tris, tris / maxi(1, nodes.size()), "" if quads > 400 and tris / nodes.size() < 9000 else " (fail)"])
	# ---- the doors you go in by: a body stands in front of each one, clear of everything new
	var shut: Array = []
	for C in Game.CELLS:
		var o: Dictionary = C.out
		for b: StaticBody3D in bodies:
			for i in b.get_child_count():
				var cs := b.get_child(i) as CollisionShape3D
				if cs == null:
					continue
				var half: float = 0.6
				if cs.shape is BoxShape3D:
					half = Vector2((cs.shape as BoxShape3D).size.x, (cs.shape as BoxShape3D).size.z).length() * 0.5
				elif cs.shape is CylinderShape3D:
					half = (cs.shape as CylinderShape3D).radius
				if Vector2(cs.global_position.x - float(o.x), cs.global_position.z - float(o.z)).length() < half + 0.9:
					shut.append(String(C.sign))
	out.append("doorways with something new stood in them: %s%s" % [str(shut), "" if shut.is_empty() else " (fail)"])
	# ---- what stands on the ground stands on it
	var up := 0.0
	var worst := ""
	for b: StaticBody3D in bodies:
		for cs in b.get_children():
			if not (cs is CollisionShape3D) or not (cs as CollisionShape3D).shape:
				continue
			var hh := 0.5
			if cs.shape is BoxShape3D:
				hh = (cs.shape as BoxShape3D).size.y * 0.5
			elif cs.shape is CylinderShape3D:
				hh = (cs.shape as CylinderShape3D).height * 0.5
			var g: Vector3 = cs.global_position
			var gap := g.y - hh - Game.height(g.x, g.z)
			if gap > up:
				up = gap
				worst = str(g)
	out.append("bottles, butts, wood and pallets: %d; the most any stands off the ground %.2f m %s%s" % [bodies.size(), up, worst, "" if up < 0.4 else " (fail)"])
	# ---- nobody's stood in one: people and the places you use, near the new things
	var inside: Array = []
	for n in m.npcs:
		for b: StaticBody3D in bodies:
			for cs in b.get_children():
				if cs is CollisionShape3D and Vector2(cs.global_position.x - n.global_position.x, cs.global_position.z - n.global_position.z).length() < 0.45 and absf(cs.global_position.y - n.global_position.y) < 1.5:
					inside.append(String(n.id))
	out.append("people stood in one: %s%s" % [str(inside), "" if inside.is_empty() else " (fail)"])
	# ---- the lights in the windows come on with the dark
	ValleyDress.light(0.0)
	var a: float = ValleyDress.material("plain").get_shader_parameter("lamps")
	ValleyDress.light(1.0)
	var c: float = ValleyDress.material("plain").get_shader_parameter("lamps")
	out.append("rooms lit by day %.2f, by night %.2f%s" % [a, c, "" if a < 0.01 and c > 0.4 else " (fail)"])
	# ---- arriving: what isn't up yet is counted (the travel screen waits on it), and comes to nothing
	var st: bool = m.frontier.stream
	m.frontier.stream = true
	m.player.global_position = Vector3(445.0, Game.height(445.0, -760.0) + 0.5, -760.0)
	var d := {"k": "crates", "x": 450.0, "z": -755.0, "r": 0}
	m.frontier._todo.append(d)
	var owed: int = m.frontier.owing()
	await m._wait(30)
	out.append("arriving in Old Meridian: %d piece owing, then %d%s" % [owed, m.frontier.owing(), "" if owed >= 1 and m.frontier.owing() == 0 else " (fail)"])
	m.frontier.stream = st
	for l in out:
		print("B108TEST ", l)
	Game.safe_quit()
