# --b112test in a disposable session. Does not touch player saves or options.
extends RefCounted

static func run(m) -> void:
	Game.booted = true
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await m._wait(20)
	m.hud.screens.close()
	Game.paused = false
	m.get_tree().paused = false
	var p = m.player
	var errors := []
	m.set_radio(true)
	if m.radio_music.bus != &"Radio" or m.radio_voice.bus != &"Radio" or (m.radio_loop and m.radio_loop.bus != &"Radio"):
		errors.append("radio routing")
	m.set_radio(false)
	if m.radio_music.playing or m.radio_voice.playing or m.radio_loop != null:
		errors.append("stale radio players")
	var pad = m.hud.touch
	pad.held[1] = "fire"
	pad.stick_id = 2
	Game.touch_move = Vector2.UP
	p.trigger = true
	pad.cancel_inputs()
	if p.trigger or Game.touch_move != Vector2.ZERO or pad.stick_id != -1:
		errors.append("stuck input")
	var road: RoadEvents = m.events
	var at := Vector2(p.global_position.x + 5.0, p.global_position.z)
	Game.give("circuit", 1)
	for route in ["dustwell", "tinrow", "keep"]:
		Game.flags.erase("cold_choice")
		var headlines: int = m.radio_news().size()
		var cash := Game.caps
		var meds := Game.count("stimpak")
		var boards := Game.count("circuit")
		var fungal := Game.count("super_stim")
		road.start("dispatch", at)
		m.objects.use(road.cur.chests[0])
		if m.hud.screens.mode != "dispatch":
			errors.append("dispatch did not open")
		road._choose(route)
		road._choose(route)
		if road.beacon != Vector3.INF or not road.cur.is_empty() or not Game.flags.get("notes", {}).has("courier_invoice"):
			errors.append("case cleanup")
		if route == "keep":
			if Game.count("stimpak") != meds + 2 or Game.flags.has("cold_route"):
				errors.append("broken seal")
		else:
			var q := "cold_chain" if route == "dustwell" else "cold_chain_row"
			var town: Dictionary = Game.DB.locs[route]
			if Game.stage(q) != 0 or Game.qdef(q).stages[0].at != route:
				errors.append("route " + route)
			var dest := Vector3(town.x, 0, town.z)
			road._deliver(dest)
			road._deliver(dest)
			if not Game.is_done(q) or Game.flags.has("cold_route"):
				errors.append("delivery " + route)
			if route == "dustwell" and Game.caps != cash + 90:
				errors.append("invoice amount")
			if route == "tinrow" and (Game.count("circuit") != boards - 1 or Game.count("super_stim") != fungal + 1):
				errors.append("repair reward")
		if m.radio_news().size() != headlines + 1:
			errors.append("missing dispatch news " + route)
		print("B112TEST ", route, " checked")
	var before := int(Game.stolen.get("stimpak", 0))
	m.hud.screens.open_loot("Test", [["stimpak", 2]], Callable(), Callable(), false, true)
	m.hud.screens._take_all()
	if int(Game.stolen.get("stimpak", 0)) != before + 2:
		errors.append("stolen stack")
	var audited := 0
	var worst := 0.0
	p.tp.set_on(true)
	var guns: Array = m._clip_guns()
	for id in guns:
		Game.give(id)
		Game.weapon = id
		p.weapon_changed()
		await m._wait(8)
		var mods: Array = p.tp.held.get_meta("iks", [])
		if mods.size() != 4:
			errors.append("missing modifiers " + id)
			continue
		var sk: Skeleton3D = p.tp.aim.get_skeleton()
		ClipAudit.watch(sk)
		for frame in 4:
			await m.get_tree().process_frame
		for mod in mods:
			if mod is ArmIK:
				var ik := mod as ArmIK
				var wrist: Transform3D = ClipAudit.poses[ik.hand]
				var chest: Transform3D = ClipAudit.poses[ik.anchor_bone]
				var miss := wrist.origin.distance_to((chest * ik.anchor_offset).origin)
				worst = maxf(worst, miss)
				if miss > 0.012:
					errors.append("%s wrist %.1f mm" % [id, 1000.0 * miss])
				audited += 1
		p.toggle_holster()
		await m._wait(2)
		for mod in mods:
			if mod.active:
				errors.append("holstered grip still active")
		p.toggle_holster()
	print("B112TEST third-person wrists %d, largest error %.2f mm" % [audited, 1000.0 * worst])
	if audited != 2 * guns.size() or guns.is_empty():
		errors.append("incomplete wrist audit")
	p.tp.set_on(false)
	Game.weapon = "hunting_rifle"
	p.weapon_changed()
	p.set_aim(true)
	await m._wait(45)
	if p.sight_k < 0.95 or absf(p.gun.position.x - p.vm.sight_shift.x) > 0.01:
		errors.append("aim did not settle")
	p.vm.reload(1.0)
	await m._wait(15)
	p.toggle_holster()
	if p.vm.ik_tgt.transform != p.vm.l_rest or p.vm.rl_tw != null:
		errors.append("interrupted reload")
	# Check the short wrist travel on either side of a plasma cell change.
	Game.weapon = "plasma_carbine"
	p.weapon_changed()
	await m._wait(8)
	var vm: Viewmodel = p.vm
	var ca := ClipAudit.new()
	ClipAudit.watch(vm.skel)
	ca.build_gun(m, vm.gun)
	vm.reload(1.0)
	vm.rl_tw.kill()
	var peak := 0
	var crossings := 0
	for pass_i in 2:
		for i in range(1, 10):
			var t := i * 0.004 if pass_i == 0 else 0.95 + i * 0.005
			vm._rl(t)
			for frame in 2:
				await m.get_tree().process_frame
			var contacts: int = m._hand_pts(ca.measure(vm.skel))
			if contacts > 0:
				crossings += 1
				print("B112TEST contact ", t, " ", ca.measure(vm.skel).get("by", {}))
			peak = maxi(peak, contacts)
	vm._rl_end()
	print("B112TEST plasma clearance, samples with contact ", crossings, "/18, peak ", peak)
	if peak > 0:
		errors.append("plasma fingertips")
	print("B112TEST ", "PASS" if errors.is_empty() else "FAIL " + str(errors))
	m.get_tree().quit(0 if errors.is_empty() else 1)
