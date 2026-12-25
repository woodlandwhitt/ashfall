class_name B110Test
# --b110test: the yards (yards.gd). Nothing of them in a doorway, on the road, in a wall or in each other; the ways lead from
# doors and go through nobody's house; what grows keeps off roads, floors and the places you've to get at; the plan's made
# once and quickly; and a yard's things stand on the ground.
static func _step(p: Vector2) -> bool:
	for q in Yards.sol.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if p.x > float(q[0]) - 0.3 and p.x < float(q[1]) + 0.3 and p.y > float(q[2]) - 0.3 and p.y < float(q[3]) + 0.3 and float(q[5]) > Game.height(p.x, p.y) + 0.85:
			return false
	return true

static func run(m) -> void:
	var out: Array = []
	await m._wait(20)
	if Game.area != "world":
		print("TEST the yards are outdoors: run without --area (fail)")
		m.get_tree().quit()
		return
	var L: Array = Frontier.layout()
	var yards: Array = L.filter(func(d): return String(d.k) == "yard")
	var kinds := {}
	var bad: Array = []
	for d in yards:
		kinds[d.what] = int(kinds.get(d.what, 0)) + 1
		var b := Basis(Vector3.UP, int(d.r) * PI * 0.5)
		for i in 7:
			for j in 5:
				var v := b * Vector3((i / 6.0 - 0.5) * float(d.wd), 0, (j / 4.0 - 0.5) * float(d.dp))
				var x: float = float(d.x) + v.x
				var z: float = float(d.z) + v.z
				if Frontier.on_road(x, z) or Frontier.in_building(x, z, 0.0) or Yards.walked(x, z):
					bad.append("%s %.0f,%.0f" % [d.what, d.x, d.z])
		for e in yards:
			if e != d and Vector2(float(d.x) - float(e.x), float(d.z) - float(e.z)).length() < 0.8:
				bad.append("two at %.0f,%.0f" % [d.x, d.z])
	out.append("%d yards, %s; in the way: %s%s" % [yards.size(), str(kinds), str(bad), "" if bad.is_empty() and yards.size() > 80 and kinds.size() == 10 else " (fail)"])
	var doors := 0
	var through: Array = []
	for h in Yards.homes:
		var p := Yards._loc(h, h[5], float(h[4]) + 0.9)
		if Yards.solid(p.x, p.y, 0.3) and not _step(p):       # (a porch is a step up, not in the way)
			var by := ""
			for q in Yards.sol.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
				if p.x > float(q[0]) - 0.3 and p.x < float(q[1]) + 0.3 and p.y > float(q[2]) - 0.3 and p.y < float(q[3]) + 0.3:
					by += " %.1fx%.1f y %.1f..%.1f (ground %.1f)" % [q[1] - q[0], q[3] - q[2], q[4], q[5], Game.height(p.x, p.y)]
			through.append("door at %.0f,%.0f:%s" % [p.x, p.y, by])
		doors += 1
	for w: PackedVector2Array in Yards.ways:
		for i in range(2, w.size()):
			if Frontier.in_building(w[i].x, w[i].y, 0.2):
				through.append("way at %.0f,%.0f" % [w[i].x, w[i].y])
				break
	out.append("%d doors, %d ways; shut in or through a house: %s%s" % [doors, Yards.ways.size(), str(through), "" if through.is_empty() and Yards.ways.size() > 60 else " (fail)"])
	var img: Image = m.chunks.mask_img
	var n := 0
	var wrong := {}
	var most := 0
	var slow := 0
	for c in [[590, 130], [-60, -740], [-95, 95], [300, -100], [820, -40], [1110, 320], [-350, 180], [450, -760], [1230, -90], [0, 200], [-420, -300], [700, 220]]:
		var t := Time.get_ticks_usec()
		var sd := Yards.scrub_data(floori((float(c[0]) - Game.x0) / 64.0), floori((float(c[1]) - Game.z0) / 64.0), 64.0, img)
		slow = maxi(slow, Time.get_ticks_usec() - t)
		n += int(sd[1])
		most = maxi(most, int(sd[1]))
		var b: PackedFloat32Array = sd[0]
		if b.size() != int(sd[1]) * 20:
			wrong["buffer"] = b.size()
		for i in int(sd[1]):
			var x := b[i * 20 + 3]
			var z := b[i * 20 + 11]
			var why := ""
			if Frontier.on_road(x, z) and Yards.chunks_road(img, x, z) > 0.35:
				why = "road"
			elif Frontier.in_building(x, z, 0.0):
				why = "indoors"
			elif absf(b[i * 20 + 7] - Game.height(x, z)) > 0.12:
				why = "off the ground"
			elif Yards.kept(x, z, 0.85):
				why = "on something"
			if why != "":
				wrong[why] = int(wrong.get(why, 0)) + 1
	out.append("%d plants in 12 squares (most %d), slowest square %d us; out of place: %s%s" % [n, most, slow, str(wrong), "" if wrong.is_empty() and n > 4000 and most < 2600 else " (fail)"])
	# stood up: their things on the ground, their solids there
	var lifted: Array = []
	var stood := 0
	for d in yards.slice(0, 40):
		var nd: Node3D = m.frontier.build(d)
		m.add_child(nd)
		nd.global_position = Vector3(float(d.x), Frontier._ground(d), float(d.z))
		nd.rotation.y = int(d.r) * PI * 0.5
		Yards.after(nd, d)
		for mi: MeshInstance3D in nd.find_children("*", "MeshInstance3D", true, false):
			stood += 1
			if mi.get_parent() == nd and mi.mesh and d.scans.size() > 0:
				var ab := mi.global_transform * mi.get_aabb()
				var c := ab.get_center()
				if ab.size.length() < 2.5 and ab.position.y > Game.height(c.x, c.z) + 1.3:
					lifted.append("%s %s" % [d.what, mi.name])
		nd.queue_free()
	out.append("%d pieces of 40 yards stood up; in the air: %s%s" % [stood, str(lifted), "" if lifted.is_empty() and stood > 200 else " (fail)"])
	for l in out:
		print("TEST ", l)
	m.get_tree().quit()
