class_name B111Test
# --b111test: the creatures made again (Monster, Fauna's HD, Things), what they do (the boar's charge, the brute's slam, the rads
# off the glowing ones), the pictures of things (ItemPic), the lettering. With --area=vault: Haven 12's fit-out (HavenFit).
static func _tris(n: Node) -> int:
	var t := 0
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var m := (g as MeshInstance3D).mesh
		if m is ArrayMesh:
			for s in m.get_surface_count():
				t += (m as ArrayMesh).surface_get_array_index_len(s) / 3 if (m as ArrayMesh).surface_get_array_index_len(s) > 0 else (m as ArrayMesh).surface_get_array_len(s) / 3
	return t

static func _spawn(m, type: String, at: Vector3, hostile := true):
	var e = preload("res://scripts/enemy.gd").new()
	m.add_child(e)
	e.setup({"type": type, "x": at.x, "z": at.z, "y": at.y, "hostile": hostile, "id": "b111_%s_%d" % [type, randi()]}, Game.region.etypes[type])
	m.enemies.append(e)
	return e

static func _gone(m, e) -> void:
	if is_instance_valid(e):
		m.enemies.erase(e)
		e.queue_free()

static func run(m) -> void:
	await m._wait(20)
	if Game.area == "vault":
		await _vault(m)
	else:
		await _outside(m)
	m.get_tree().quit()

static func _outside(m) -> void:
	var out: Array = []
	Game.dev["god"] = false
	Game.dev["peace"] = false
	for e in m.enemies:
		e.hostile = false
	await m._tp(-236.0, -128.0)
	var pl: Vector3 = m.player.global_position
	# ---- what each is made of
	var lines := []
	var bad := []
	for type in ["ghoul", "glowhusk", "brute", "rustqueen", "hound", "stalker", "ox", "boar", "tusker", "radscorp", "vulture", "sentry", "scavdrone"]:
		var e = _spawn(m, type, pl + Vector3(9, 0, 9), false)
		await m._wait(6)
		var bb := ItemPic.box_of(e.model)
		var cap: Shape3D = null
		for c in e.get_children():
			if c is CollisionShape3D:
				cap = c.shape
		var tall: float = bb.size.y * e.model.scale.y
		var solid: float = (cap as CapsuleShape3D).height if cap is CapsuleShape3D else ((cap as BoxShape3D).size.y if cap is BoxShape3D else 0.0)
		var tr := _tris(e.model)
		lines.append("%s %dk tris, %.1f m (solid %.1f)" % [type, tr / 1000, tall, solid])
		if tr < 4000 or tr > 34000 or tall < 0.4:
			bad.append(type)
		if type in ["ghoul", "glowhusk", "brute", "rustqueen"]:
			# not stood with its arms out, and its walk moves its legs
			var sk := e.model.find_child("Skeleton3D", true, false) as Skeleton3D
			var hand := sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
			var rest := sk.get_bone_global_rest(sk.find_bone("hand_l")).origin
			if hand.distance_to(rest) < 0.15:
				bad.append(type + " arms out")
			if solid < tall * 0.75 and type != "ghoul" and type != "glowhusk":
				bad.append(type + " solid")
		if type in ["boar", "tusker", "hound", "stalker", "ox"]:
			if e.fap == null or not e.fap.has_animation("Gallop"):
				bad.append(type + " no gallop")
			if e.model.find_child("Fur", true, false) == null:
				bad.append(type + " bald")
		if type == "tusker":
			out.append("Old Tusker's got tusks now: %.2f m across the head%s" % [bb.size.x, "" if bb.size.x > 1.0 else " (fail)"])
		_gone(m, e)
	out.append("made again: %s; wrong: %s%s" % [", ".join(lines), str(bad), "" if bad.is_empty() else " (fail)"])
	# ---- the drones fly, and fall
	for type in ["sentry", "scavdrone"]:
		var e = _spawn(m, type, pl + Vector3(6, 0, 4), false)
		await m._wait(12)
		var h: Hover = e.model.get_node("Hover")
		var y0 := h.position.y
		var a0: float = h.fans[0].transform.basis.x.x
		await m._wait(3)
		var spun: bool = absf(h.fans[0].transform.basis.x.x - a0) > 0.0001
		e.hit(9999.0, e.global_position + Vector3.UP, Vector3.FORWARD)
		for i in 100:
			await m.get_tree().physics_frame
		out.append("%s: up at %.2f m, its %d fans turning %s; shot down it's at %.2f m, dead %s%s" % [type, y0, h.fans.size(), str(spun), h.position.y, str(e.dead), "" if y0 > 1.1 and spun and h.position.y < 0.4 and e.dead else " (fail)"])
		_gone(m, e)
	# ---- the brute goes down as itself, not a rag, and its fire goes out
	var br = _spawn(m, "brute", pl + Vector3(6, 0, 4), false)
	await m._wait(8)
	br.hit(99999.0, br.global_position + Vector3.UP * 2.0, Vector3.FORWARD)
	await m._wait(6)
	out.append("the brute falls: %s, limp %s%s" % [br.ap.current_animation, str(br.model.find_child("Ragdoll", true, false) != null), "" if br.ap.current_animation == "Death01" and br.model.find_child("Ragdoll", true, false) == null else " (fail)"])
	_gone(m, br)
	# ---- a boar's charge: stood in front of it; stepped out of the way
	for dodge in [false, true]:
		var p: CharacterBody3D = m.player
		p.global_position = pl
		p.velocity = Vector3.ZERO
		Game.hp = Game.hp_max
		var e = _spawn(m, "boar", pl + Vector3(0, 0, 13), true)
		e.state = "chase"
		e.sp_cd = 0.0
		var saw := {}
		var fast := 0.0
		var low := Game.hp
		for i in 420:
			await m.get_tree().physics_frame
			if not is_instance_valid(e):
				break
			for x in m.enemies:
				if x != e and is_instance_valid(x):
					x.hostile = false
					x.set_physics_process(false)
			if e.sp != "":
				saw[e.sp] = true
			if e.sp == "charge":
				fast = maxf(fast, Vector2(e.velocity.x, e.velocity.z).length())
				if dodge and not saw.has("moved"):
					saw["moved"] = true
					p.global_position += Vector3(5.5, 0.2, 0)
			low = minf(low, Game.hp)
			if saw.has("spent"):
				break
		var hurt := Game.hp_max - low
		out.append("a boar 13 m off, %s: %s, at %.1f m/s, %d off your health%s" % ["you step aside" if dodge else "you stand there", str(saw.keys()), fast, hurt,
			"" if saw.has("charge") and saw.has("spent") and fast > 8.0 and (hurt < 1.0 if dodge else hurt > 5.0) else " (fail)"])
		_gone(m, e)
		await m._wait(4)
	# ---- the brute's fists: close, and out of it
	for far in [false, true]:
		var p: CharacterBody3D = m.player
		p.global_position = pl
		p.velocity = Vector3.ZERO
		Game.hp = Game.hp_max
		Game.rad = 0.0
		var e = _spawn(m, "brute", pl + Vector3(0, 0, 5.5), true)
		e.state = "chase"
		e.sp_cd = 0.0
		var saw := {}
		var low := Game.hp
		for i in 300:
			await m.get_tree().physics_frame
			for x in m.enemies:
				if x != e and is_instance_valid(x):
					x.hostile = false
					x.set_physics_process(false)
			if e.sp != "":
				saw[e.sp] = true
			if far and e.sp == "raise" and not saw.has("moved"):
				saw["moved"] = true
				p.global_position -= Vector3(0, -0.2, 6.0)
			low = minf(low, Game.hp)
			if saw.has("spent"):
				break
		var hurt := Game.hp_max - low
		out.append("the brute's slam, %s: %s, %d off your health, %.1f rads%s" % ["you get clear" if far else "you stand there", str(saw.keys()), hurt, Game.rad, "" if saw.has("spent") and (hurt < 3.0 if far else (hurt > 8.0 and Game.rad > 0.5)) else " (fail)"])
		_gone(m, e)
		await m._wait(4)
	Game.hp = Game.hp_max
	Game.rad = 0.0
	# ---- pictures
	var none := []
	for id in Game.DB.items:
		if ItemPic.icon(String(id)) == null:
			none.append(id)
	out.append("%d things, no picture of: %s%s" % [Game.DB.items.size(), str(none.slice(0, 12)), "" if none.size() <= 2 and ItemPic.icon("caps") != null else " (fail)"])
	out.append("numbers: %s %s %s %s%s" % [Game.num(7.0), Game.num(0.5), Game.num(1.25), Game.num(60), "" if [Game.num(7.0), Game.num(0.5), Game.num(1.25), Game.num(60)] == ["7", "0.5", "1.25", "60"] else " (fail)"])
	out.append("lettering: %s, titles %s%s" % [ThemeDB.fallback_font.get_font_name(), UIFont.head.get_font_name() if UIFont.head else "-", "" if ThemeDB.fallback_font.get_font_name().begins_with("Ashfall") and UIFont.head != null else " (fail)"])
	var pip = m.hud.pip if "pip" in m.hud else null
	for page in ["STATUS", "WEAPONS", "MAP"]:
		m.hud.toggle_pip()
		await m._wait(3)
		if pip == null:
			for c in m.hud.get_children():
				if c is PanelContainer and c.has_method("show_tab"):
					pip = c
		if pip:
			pip.show_tab(page)
			await m._wait(4)
			var pics: int = pip.find_children("*", "SubViewportContainer", true, false).size()
			var thin := []
			for l in pip.find_children("*", "Label", true, false):
				if (l as Label).is_visible_in_tree() and (l as Label).text.length() > 12 and (l as Label).size.x < 40.0:
					thin.append((l as Label).text.substr(0, 20))
			out.append("%s: %d live pictures, squeezed: %s%s" % [page, pics, str(thin), "" if thin.is_empty() and (pics >= 1 or page == "MAP") else " (fail)"])
		m.hud.toggle_pip()
		await m._wait(2)
	for l in out:
		print("TEST ", l)

static func _vault(m) -> void:
	var out: Array = []
	for i in 40:
		await m.get_tree().process_frame
	var O: Vector3 = m.vault_dress.O
	var fit := 0
	var parts := 0
	for r in m.get_tree().get_nodes_in_group("haven_fit"):
		fit += 1
		parts += r.find_children("*", "GeometryInstance3D", true, false).size()
	out.append("fitted: %d places in %d drawn pieces%s" % [fit, parts, "" if fit == 13 and parts < 900 else " (fail)"])
	# everyone, and everything you've to get at, can be got to from the corridor, by a body your size (a step of 0.4 m at a time)
	var space: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var cut := []
	var stood := []
	var goals := []
	for q in Game.region.get("npcs", []) + Game.W.get("points", []) + Game.W.get("chests", []) + Game.W.get("terminals", []):
		goals.append([String(q.get("id", "?")), Vector2(float(q.x) - O.x, float(q.z) - O.z)])
	for R in Furnish.VAULT_ROOMS:
		for c in [Vector2(lerpf(R[0], R[1], 0.5), lerpf(R[2], R[3], 0.5)), Vector2(lerpf(R[0], R[1], 0.12), lerpf(R[2], R[3], 0.5)), Vector2(lerpf(R[0], R[1], 0.88), lerpf(R[2], R[3], 0.5))]:
			goals.append(["%s %.0f,%.0f" % [R[4], c.x, c.y], c])
	goals.append(["the great door", Vector2(0, 88.5)])
	var me := CapsuleShape3D.new()
	me.radius = 0.3
	me.height = 1.6
	var mq := PhysicsShapeQueryParameters3D.new()
	mq.shape = me
	mq.collision_mask = 1
	var seen := {}
	var todo := [Vector2i(0, 50)]
	seen[todo[0]] = true
	var at := 0
	while at < todo.size():
		var c: Vector2i = todo[at]
		at += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var w: Vector2i = c + dv
			if seen.has(w) or absi(w.x) > 65 or w.y < 1 or w.y > 226:
				continue
			mq.transform = Transform3D(Basis(), O + Vector3(w.x * 0.4, 1.02, w.y * 0.4))
			var free := true
			for h in space.intersect_shape(mq, 4):
				if not h.collider is CharacterBody3D:
					free = false
			seen[w] = free
			if free:
				todo.append(w)
	var n := goals.size()
	for g in goals:
		var best := INF
		for c: Vector2i in todo:
			best = minf(best, (Vector2(c) * 0.4).distance_to(g[1]))
		if best > 1.6:
			cut.append("%s (%.1f m short)" % [g[0], best])
	out.append("floor you can stand on: %d m2" % int(todo.size() * 0.16))
	for q in Game.region.get("npcs", []):
		var sh := CapsuleShape3D.new()
		sh.radius = 0.28
		sh.height = 1.5
		var pq := PhysicsShapeQueryParameters3D.new()
		pq.shape = sh
		pq.transform = Transform3D(Basis(), Vector3(float(q.x), O.y + 0.95, float(q.z)))
		pq.collision_mask = 1
		for h in space.intersect_shape(pq, 4):
			if not h.collider is CharacterBody3D:
				stood.append("%s in %s" % [q.id, (h.collider as Node).get_parent().name])
	out.append("got to on foot: %d of %d; cut off: %s%s" % [n - cut.size(), n, str(cut), "" if cut.is_empty() else " (fail)"])
	out.append("anybody stood in the furniture: %s%s" % [str(stood), "" if stood.is_empty() else " (fail)"])
	# down the middle of the corridor and through the hall there's nothing to walk into
	var hit := []
	for z in range(2, 88):
		var sh := CapsuleShape3D.new()
		sh.radius = 0.55
		sh.height = 1.7
		var pq := PhysicsShapeQueryParameters3D.new()
		pq.shape = sh
		pq.transform = Transform3D(Basis(), O + Vector3(0, 1.02, z))
		pq.collision_mask = 1
		for h in space.intersect_shape(pq, 2):
			if not h.collider is CharacterBody3D:
				hit.append("%d: %s" % [z, (h.collider as Node).get_parent().name])
	out.append("down the middle of the corridor: %s%s" % [str(hit), "" if hit.is_empty() else " (fail)"])
	for l in out:
		print("TEST ", l)
