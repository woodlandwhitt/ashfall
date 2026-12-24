class_name B109Test
# --b109test: the rooms (cell_fit.gd). Every one fitted out for what it is; the way through from the street to the back
# clear; everybody and everything you'd want still to be got at; and what each costs to build and draw. (With --area=cells;
# outdoors it's the land that's tested: across the valley as fast as the buggy goes, then a jump, and nothing's missing or left behind.)
static func run(m) -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await m._wait(20)
	if Game.area != "cells":
		await _land(m)
		return
	var fy := float(Game.L.consts.CELLS.y)
	var ball := SphereShape3D.new()
	ball.radius = 0.36
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	var bare: Array = []
	var blocked: Array = []
	var lost: Array = []
	var worst := [0.0, ""]
	var big := [0, ""]
	var draws := [0, ""]
	var kinds := {}
	for C: Dictionary in Game.CELLS:
		m.furnished = int(C.i)          # not by itself while we look
		m.player.global_position = Vector3(float(C.ox), fy + 0.3, float(C.oz) + float(C.D2) * 0.5 - 1.2)
		m.chunks.load_now(m.player.global_position)
		for w in 6:
			await m.get_tree().physics_frame
		if m.furnish_node and is_instance_valid(m.furnish_node):
			m.furnish_node.free()
		await m.get_tree().physics_frame
		m.furnished = -1
		var t0 := Time.get_ticks_usec()
		m._furnish_tick()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if ms > float(worst[0]):
			worst = [ms, C.sign]
		for w in 4:
			await m.get_tree().physics_frame
		var fit: Node = m.furnish_node.get_node_or_null("Fittings")
		var tris := 0
		var surf := 0
		if fit:
			for mm: MultiMeshInstance3D in fit.find_children("*", "MultiMeshInstance3D", true, false):
				surf += 1
				tris += mm.multimesh.instance_count * mm.multimesh.mesh.get_faces().size() / 3
			for mi: MeshInstance3D in fit.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh:
					for i in mi.mesh.get_surface_count():
						surf += 1
						var a: Array = mi.mesh.surface_get_arrays(i)
						tris += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		if tris > int(big[0]):
			big = [tris, C.sign]
		if surf > int(draws[0]):
			draws = [surf, C.sign]
		kinds[CellFit.STYLE.get(int(C.i), 0)] = true
		if int(C.i) != 14 and tris < 1500:
			bare.append(C.sign)
		var space: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
		var skip: Array[RID] = [m.player.get_rid()]
		for e in m.npcs:
			if e is CollisionObject3D:
				skip.append((e as CollisionObject3D).get_rid())
		q.exclude = skip
		if int(C.i) != 14:
			var z := float(C.D2) * 0.5 - 1.0
			while z > -float(C.D2) * 0.16 - 1.6:
				# (round the fountain and the desk in the mall)
				var ok := false
				if absf(z + float(C.D2) * 0.16) < 0.75:
					ok = true           # (the doors in the wall across: they open)
				for x: float in ([0.0, 0.4, -0.4, 1.35, -1.35] if int(C.i) != 16 else [0.0, 3.2, -3.2]):
					q.transform = Transform3D(Basis(), Vector3(float(C.ox) + x, fy + 0.9, float(C.oz) + z))
					if space.intersect_shape(q, 1).is_empty():
						ok = true
						break
				if not ok:
					blocked.append("%s z %.1f" % [C.sign, z])
				z -= 0.4
		for e in Game.region.get("npcs", []) + Game.W.get("npcs", []) + Game.W.get("points", []) + Game.W.get("chests", []) + Game.W.get("terminals", []) + Game.W.get("benches", []):
			var p := Vector2(float(e.x), float(e.z))
			if absf(p.x - float(C.ox)) > float(C.W2) * 0.5 or absf(p.y - float(C.oz)) > float(C.D2) * 0.5:
				continue
			var near := false
			for k in 16:
				var a := k * TAU / 16.0
				for r: float in [0.9, 1.3]:
					q.transform = Transform3D(Basis(), Vector3(p.x + cos(a) * r, fy + 0.9, p.y + sin(a) * r))
					if space.intersect_shape(q, 1).is_empty():
						near = true
			if not near:
				lost.append("%s/%s" % [C.sign, e.get("id", "?")])
	out.append("rooms with nothing of their own in them: %s%s" % [str(bare), "" if bare.is_empty() else " (fail)"])
	out.append("%d ways of finishing a room%s" % [kinds.size(), "" if kinds.size() >= 7 else " (fail)"])
	out.append("the way through, stood in: %s%s" % [str(blocked), "" if blocked.is_empty() else " (fail)"])
	out.append("people and things you can't get up to: %s%s" % [str(lost), "" if lost.is_empty() else " (fail)"])
	out.append("slowest to fit out %.0f ms (%s); most triangles, all of it near to, %d (%s)%s; most pieces drawn %d (%s)%s" % [worst[0], worst[1], big[0], big[1], "" if int(big[0]) < 240000 else " (fail)", draws[0], draws[1], "" if int(draws[0]) < 260 else " (fail)"])
	for l in out:
		print("TEST ", l)
	m.get_tree().quit()

static func _land(m) -> void:
	var out: Array = []
	var ch = m.chunks
	var tree: SceneTree = m.get_tree()
	var a := Vector3(-420.0, 0, 110.0)
	await m._tp(a.x, a.z)
	var bare := 0
	var steps := 0
	var most := 0
	var held := 0
	var was: Array = ch.loaded.keys()
	for i in 60 * 45:
		await tree.physics_frame
		a.x += 28.0 / 60.0
		m.player.global_position = Vector3(a.x, Game.height(a.x, a.z) + 0.4, a.z)
		var now: Array = ch.loaded.keys()
		most = maxi(most, was.filter(func(k): return not now.has(k)).size())
		held = maxi(held, now.size())
		was = now
		steps += 1
		var c = ch._key_at(m.player.global_position)
		if ch.files.has("%d_%d" % [c.x, c.y]) and not ch.loaded.has("%d_%d" % [c.x, c.y]):
			bare += 1
	out.append("1260 m at 28 m/s: %d of %d steps on land not built yet%s; most let go between two steps %d; most held at once %d" % [bare, steps, "" if bare == 0 else " (fail)", most, held])
	# a jump to the far side while there's still work queued, as fast travel does
	m.player.global_position = Vector3(330.0, Game.height(330.0, 60.0) + 0.4, 60.0)
	await m._wait(5)
	await m._tp(-95.0, 108.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		await tree.process_frame
		if ch.queue.is_empty() and ch.leave_q.is_empty() and Time.get_ticks_msec() - t0 > 4000:
			break
	var p: Vector3 = m.player.global_position
	var missing: Array = ch.wanted(p).filter(func(k): return ch.files.has(k) and not ch.loaded.has(k))
	var left: Array = ch.loaded.keys().filter(func(k): return ch._far(k, p))
	out.append("after a jump: missing %s, left behind %s%s" % [str(missing), str(left), "" if missing.is_empty() and left.is_empty() else " (fail)"])
	for l in out:
		print("TEST ", l)
	tree.quit()
