# --b107test (build 107): 1923, looked over by a machine. The hats sit on heads and everyone's in clothes of the day; the
# fronts have their windows and doors; the sea's a sea and the ship's a ship you can walk aboard; and The Noon Boat played
# from the captain's first word to the switch on the tank.
extends RefCounted

static func run(main) -> void:
	var out: Array = Game.test_log
	var w := func(n: int) -> void: await main._wait(n)
	var ok := func(b: bool) -> String: return "" if b else " (fail)"
	var clear := func() -> void:
		if main.hud.screens.is_open():
			main.hud.screens.close()
		if VoxLog.inst:
			VoxLog.inst.close_reader()
		main.get_tree().paused = false
	if Game.area != "dream" and not Game.flags.get("noon_sailed", false):
		Game.travel_area("dream", 4000.0, -168.0, PI)
		return
	if Game.area == "dream":
		await w.call(90)
		clear.call()
		var D: Dream = Dream.inst
		# ---- people
		var bare := 0
		var hats := 0
		var dressed := 0
		for n in main.npcs:
			if not is_instance_valid(n) or n.model == null:
				continue
			if n.model.find_child("Clothes", true, false):
				dressed += 1
			else:
				bare += 1
			var h: Node3D = n.model.find_child("Hat", true, false)
			if h:
				hats += 1
		out.append("people %d dressed for 1923, %d not, %d in hats%s" % [dressed, bare, hats, ok.call(dressed >= 12 and bare <= 4 and hats >= 10)])
		# ---- the fronts
		var parts := {}
		for g in D.find_children("*Fronts*", "MeshInstance3D", true, false):
			var e := String(g.name).get_slice("_", String(g.name).get_slice_count("_") - 1).trim_suffix("2")
			for q in ["plain", "cut", "cloth"]:
				if String(g.name).contains(q):
					parts[q] = int(parts.get(q, 0)) + (g.mesh.surface_get_array_len(0))
		out.append("windows, doors and stonework: %s corners%s" % [str(parts), ok.call(int(parts.get("plain", 0)) > 9000 and int(parts.get("cut", 0)) > 3000 and int(parts.get("cloth", 0)) > 3000)])
		var miss := {}
		for k in Frontier._mats:
			var m = Frontier._mats[k]
			if m is StandardMaterial3D and (m as StandardMaterial3D).albedo_color == Color(0.5, 0.5, 0.5):
				miss[k] = 1
		out.append("materials nobody defined: %s%s" % [str(miss.keys()), ok.call(miss.is_empty())])
		var sunk := ""
		for q in [[3990.0, -45.0, 0.145, "pavement"], [4000.0, 60.0, 0.0, "road"], [4008.0, 25.0, 0.2, "plaza"], [4000.0, 140.0, 0.25, "wharf"], [3985.0, 52.0, 0.25, "a shop"], [3900.0, 0.0, 0.145, "the lots"]]:
			if absf(Game.height(q[0], q[1]) - float(q[2])) > 0.02:
				sunk += "%s %.2f " % [q[3], Game.height(q[0], q[1])]
		out.append("the ground's where it looks to be: %s%s" % ["yes" if sunk == "" else sunk, ok.call(sunk == "")])
		# ---- the ship and the sea
		var sp := main.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
		var S: DreamShip = D.ship
		var ray := func(x: float, z: float, top: float) -> float:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, -30.0, z))
			q.collide_with_areas = false
			var h := sp.intersect_ray(q)
			return h.position.y if not h.is_empty() else -99.0
		# up the plank: every half metre from the wharf to her deck, no step higher than a boot
		var worst := 0.0
		var last: float = ray.call(3983.0, 141.0, 1.6)
		var z := 141.5
		while z < 153.2:
			var y: float = ray.call(3983.0, z, last + 1.5)
			worst = maxf(worst, absf(y - last))
			last = y
			z += 0.25
		out.append("the gangway: up to %.2f, steepest quarter-metre %.2f%s" % [last, worst, ok.call(absf(last - 2.85) < 0.15 and worst < 0.3)])
		await main._tp(3983.0, 141.6)
		await w.call(30)
		var p: CharacterBody3D = main.player
		p.global_position = Vector3(3983.0, 0.5, 141.8)
		# walked, not placed: her own legs, up the plank and into the saloon
		for i in 260:
			p.velocity = Vector3(0, p.velocity.y - 0.3, 4.2)
			p.move_and_slide()
			await main.get_tree().physics_frame
			if p.global_position.z > 154.5:
				break
		var on := p.global_position
		for i in 200:
			p.velocity = Vector3(-4.2, p.velocity.y - 0.3, (157.6 - p.global_position.z) * 3.0)
			p.move_and_slide()
			await main.get_tree().physics_frame
			if p.global_position.x < 3976.0:
				break
		out.append("walked aboard: at %s, then into the saloon at %s%s" % [str(on.snapped(Vector3.ONE * 0.1)), str(p.global_position.snapped(Vector3.ONE * 0.1)), ok.call(on.y > 2.6 and p.global_position.x < 3977.0 and p.global_position.y > 2.6)])
		# off the end of the wharf
		p.global_position = Vector3(3915.0, -2.0, 156.0)
		await w.call(12)
		out.append("into the harbour, and out: %s%s" % [str(p.global_position.snapped(Vector3.ONE * 0.1)), ok.call(p.global_position.z < 149.0 and p.global_position.y > -0.5)])
		clear.call()
		# ---- The Noon Boat
		out.append(await main._talk("dr_captain", ["Who are you", "I'll find", "[Take the passenger"]))
		clear.call()
		out.append("quest on %s, list in hand %s, stage %d%s" % [str(Game.quests.has("noon_boat")), str(Game.count("noon_list") > 0), Game.stage("noon_boat"), ok.call(Game.quests.has("noon_boat") and Game.count("noon_list") > 0)])
		# one guess wrong, then every guess right
		main.start_dialog(null, "dr_folk4")
		await w.call(2)
		out.append("Mr. Feld, wrongly: " + main._pick_opts(["You look like", "You drove a tram", "[Leave"]) + ok.call(not Game.flags.get("nb_feld", false)))
		var right := {"dr_folk4": "You were the technician", "dr_folk1": "You were the cook", "dr_folk5": "You were a nurse", "dr_folk22": "You were an orderly", "dr_folk15": "You kept the records", "dr_folk16": "You put them", "dr_folk9": "You were the night", "dr_folk27": "You were security"}
		for id in right:
			main.start_dialog(null, id)
			await w.call(2)
			var r: String = main._pick_opts(["You look like", right[id], "There's a boat"])
			if r.contains("no option"):
				out.append("%s: %s (fail)" % [id, r])
			clear.call()
			if id == "dr_folk15":
				out.append("after five: stage %d%s" % [Game.stage("noon_boat"), ok.call(Game.stage("noon_boat") == 0)])
		for e in [["hester_gold", "There's a boat"], ["bright", "There's a boat"], ["sam", "It's time"]]:
			main.start_dialog(null, e[0])
			await w.call(2)
			var r: String = main._pick_opts([e[1], ["[Hold", "[Hold", "[Walk"][["hester_gold", "bright", "sam"].find(e[0])]])
			if r.contains("no option"):
				out.append("%s: %s (fail)" % [e[0], r])
			clear.call()
		out.append("told %s of eleven, stage %d%s" % [str(Game.flags.get("nb_n", 0)), Game.stage("noon_boat"), ok.call(int(Game.flags.get("nb_n", 0)) == 11 and Game.stage("noon_boat") == 1)])
		p.global_position = Vector3(4000.0, 0.4, -100.0)
		await w.call(160)
		# (right across the city, so their own blocks are let go and loaded again; then down to the wharf)
		p.global_position = Vector3(3885.0, 0.4, -110.0)
		await w.call(120)
		p.global_position = Vector3(3984.0, 0.5, 138.0)
		main.chunks.load_now(p.global_position)
		await w.call(200)
		var up := 0
		for f in D.aboard:
			var n = D.aboard[f]
			if is_instance_valid(n) and n.global_position.distance_to(S.global_position) < 45.0 and n.global_position.y > 2.3:
				up += 1
			else:
				out.append("   %s at %s (fail)" % [f, str(n.global_position.snapped(Vector3.ONE * 0.1)) if is_instance_valid(n) else "nowhere"])
		out.append("aboard and standing on her deck: %d%s" % [up, ok.call(up == 11)])
		main.start_dialog(null, "dr_captain")
		await w.call(2)
		out.append("the captain: " + main._pick_opts(["Can you sail", "Raise steam"]) + ok.call(Game.flags.get("nb_ready", false)))
		clear.call()
		# the clocks stop; the box; the bells; the boat
		Game.G.dreamStuck()
		await w.call(20)
		p.global_position = Vector3(3990.0, 0.3, 100.0)
		D._warden(p.global_position)
		await w.call(3)
		if D.wardens.is_empty():
			out.append("no Warden came (fail)")
		else:
			var wm: Node3D = D.wardens[0].model
			out.append("a Warden: suit %s, no face %s%s" % [str(wm.find_child("Clothes", true, false) != null), str(wm.find_child("NoFace", true, false) != null), ok.call(wm.find_child("Clothes", true, false) != null and wm.find_child("NoFace", true, false) != null)])
		Game.give("music_box", 1)
		p.global_position = Vector3(4000.0, 30.4, 5.2)
		await w.call(20)
		main.start_dialog(null, "addie_top")
		await w.call(2)
		var from := S.global_position
		out.append("Addie: " + main._pick_opts(["[Hold out", "[Listen]", "[Listen. There's", "Then you'd better", "[Run after"]))
		clear.call()
		await w.call(150)
		var from2 := S.global_position
		out.append("noon: sailed %s, clocks stopped %s, hands together %s, lines let go %s%s" % [str(D.sailing >= 0.0), str(D.stuck), str(is_zero_approx((D.hands[0][0] as Node3D).rotation.z)), str(not S.ties.visible), ok.call(D.sailing >= 0.0 and not D.stuck and not S.ties.visible)])
		out.append("the captain sails with her: %s%s" % [str(S.find_children("*", "CharacterBody3D", false, false).size()), ok.call(S.find_children("*", "CharacterBody3D", false, false).size() == 12)])
		var clash := ""
		var with_her := 0
		for i in 48:
			D._sail_tick(1.0)
			# clear of the pier and the wharf all the way
			for q in 9:
				var t := -1.0 + q / 4.0
				for s: float in [-1.0, 1.0]:
					var c := S.to_global(Vector3(t * DreamShip.HALF_L, 0, s * DreamShip.dk(t)))
					if (c.x > 4026.8 and c.x < 4033.2 and c.z < 186.2) or c.z < 150.2:
						clash = "%.0f s, %s" % [D.sailing, str(c.snapped(Vector3.ONE))]
		for f in D.aboard:
			if is_instance_valid(D.aboard[f]) and D.aboard[f].get_parent() == S:
				with_her += 1
		out.append("she clears the pier: %s; %d go with her; by then %.0f m out, turned %.0f degrees%s" % ["yes" if clash == "" else "NO at " + clash, with_her, from.distance_to(S.global_position), rad_to_deg(-S.rotation.y), ok.call(clash == "" and with_her == 11 and from.distance_to(S.global_position) > 120.0)])
		for i in 14:
			if D.sailing > 0.0:
				D._sail_tick(1.0)
		return
	# ---- and in the lab, after
	await w.call(150)
	clear.call()
	out.append("woke in %s, escaped %s, quest done %s%s" % [Game.area, str(Game.flags.get("dream_escaped")), str(Game.questDone("noon_boat") if Game.has_method("questDone") else Game.G.questDone("noon_boat")), ok.call(Game.G.questDone("noon_boat"))])
	main.start_dialog(null, "adelaide")
	await w.call(2)
	var at: String = main.dialog_node
	out.append("Adelaide begins at '%s': %s%s" % [at, main._pick_opts(["Tell me about", "[Shut the tank", "[Close"]), ok.call(at == "after_sail" and String(Game.flags.get("hl_end", "")) == "rest")])
	for l in out:
		print("B107TEST ", l)
	Game.safe_quit()

# --dream --sailshots=DIR: the end of The Noon Boat, looked at (and the deck with everyone on it before)
static func shots(main, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await main._wait(40)
	var D: Dream = Dream.inst
	for f in Dream.BOARD:
		Game.flags[f] = 1
	Game.flags["nb_n"] = 11
	D._board_tick(1.0)
	main.hud.visible = false
	var P: Node3D = main.player
	P.set_physics_process(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.far = 1500.0
	cam.fov = 58
	cam.make_current()
	var snap := func(nm: String, at: Vector3, to: Vector3) -> void:
		P.global_position = at - Vector3(0, 1.6, 0)
		cam.look_at_from_position(at, to)
		cam.make_current()
		for i in 24:
			await main.get_tree().process_frame
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png(dir + "/" + nm + ".png")
		print("SHOT ", nm)
	await snap.call("a_plank", Vector3(3988.0, 1.9, 140.5), Vector3(3981.0, 2.6, 152.0))
	await snap.call("b_deck", Vector3(3990.4, 4.5, 156.4), Vector3(3975.0, 3.6, 155.0))
	if OS.get_cmdline_user_args().has("--stuckfirst"):
		D.set_stuck()
		await main._wait(20)
		var wp := Vector3(3990.0, 0.2, 128.0)
		P.global_position = wp
		D._warden(wp)
		await main._wait(10)
		if not D.wardens.is_empty():
			var wd: Node3D = D.wardens[0]
			wd.set_physics_process(false)
			var f := Vector3(sin(wd.rotation.y), 0, cos(wd.rotation.y))
			wd.model.rotation.y = 0.0
			wd.rotation.y = 0.0
			f = Vector3(0, 0, 1)
			for ap2 in wd.find_children("*", "AnimationPlayer", true, false):
				ap2.play("Idle")
			await snap.call("c_warden", wd.global_position + Vector3(0.5, 1.7, 1.5), wd.global_position + Vector3(0, 1.5, 0))
			await snap.call("c_warden2", wd.global_position + Vector3(-1.2, 1.7, 3.4), wd.global_position + Vector3(0, 0.95, 0))
		await snap.call("c_stuck", Vector3(3996.0, 1.8, 126.0), Vector3(3975.0, 6.0, 157.0))
	D.noon_sail(true)
	for q in [[2.0, "d_sail02"], [16.0, "e_sail16"], [23.0, "f_sail23"], [28.0, "g_sail28"], [44.0, "i_sail44"]]:
		while D.sailing < float(q[0]):
			D._sail_tick(0.25)
		var eye := Vector3(4030.3, 1.95, 185.2)
		var aim: Vector3 = D.ship.to_global(Vector3(17.0, 7.0, -5.0)) if D.sailing < 40.0 else D.ship.global_position + Vector3(0, 5, 0)
		cam.fov = 58
		await snap.call(q[1], eye, aim)
		if String(q[1]) in ["f_sail23", "g_sail28"]:
			cam.fov = 20
			await snap.call(String(q[1]) + "_close", eye, aim if q[1] == "g_sail28" else D.ship.to_global(Vector3(25.0, 6.4, -4.0)))
	print("SHOTS done")
	Game.safe_quit()
