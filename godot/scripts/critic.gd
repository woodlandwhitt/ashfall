# --critic=DIR: every screen the game has, one after another, each saved as a picture (build 111). For judging the whole of it
# at once at a phone's shape: run at 1280x592.
class_name Critic
extends RefCounted

const LINES := [[1.7, "hound", "stalker", "boar"], [3.4, "tusker", "ox"], [1.9, "radscorp", "scuttler", "vulture"], [1.5, "sentry", "scavdrone"], [1.15, "ghoul", "glowhusk", "ghoul"], [2.0, "brute"], [1.5, "rustqueen"], [1.4, "raider", "heavy", "pyro", "sniper"], [1.4, "tollking", "warlord", "jackal"]]

static func run(m, dir: String, only := "") -> void:
	var hud = m.hud
	var want := only.split(",", false)
	# every item's picture, for tools/tex/icons.py to put on one sheet: --only=icons
	if Array(want).has("icons"):
		m.get_viewport().disable_3d = true
		hud.visible = false
		var pic := ItemPic.new()
		pic.stretch = false
		pic.speed = 0.0
		pic.vp.size = Vector2i(192, 192)
		pic.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		m.add_child(pic)
		await m._wait(10)
		for id in Game.DB.items:
			var nd := ItemModels.build(String(id))
			if nd == null:
				print("ICON none ", id)
				continue
			var s := ItemPic.box_of(nd).size
			# long things across the picture, flat ones seen from higher up
			var yaw := 0.55
			if s.z > maxf(s.x, s.y) * 1.8:
				yaw = PI * 0.5 - 0.35
			elif s.x > maxf(s.z, s.y) * 1.8:
				yaw = 0.35
			pic.show_node(nd, yaw, 0.62 if s.y < maxf(s.x, s.z) * 0.4 else 0.34)
			for i in 3:
				await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			pic.vp.get_texture().get_image().save_png("%s/%s.png" % [dir, id])
		print("CRITIC icons")
		m.get_tree().quit()
		return
	var shoot := func(nm: String, n := 8) -> void:
		for i in n:
			await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nm])
		print("CRITIC ", nm)
	var on := func(nm: String) -> bool:
		return want.is_empty() or Array(want).any(func(w): return nm.begins_with(w))
	await m._wait(20)
	if on.call("a_title"):
		hud.screens.open_title()
		await shoot.call("a_title")
	if on.call("a_create"):
		hud.screens.open_title()
		hud.screens._create()
		await shoot.call("a_create")
	hud.screens.close()
	if on.call("a_home"):
		MainMenu.it().open()
		await shoot.call("a_home", 40)
		for p in ["options", "credits"]:
			MainMenu.it().call("_page_" + p)
			await shoot.call("a_home_" + p, 10)
		MainMenu.it().close()
	Game.booted = true
	Game.flags["leftVault"] = 1
	for it in ["magnum", "hunting_rifle", "combat_knife", "stimpak", "scrap_metal", "gears", "circuit", "leather_jacket", "canned_beans", "rotgut", "ammo_9", "ammo_44", "duct_tape", "frag"]:
		Game.give(it, 3)
	for q in ["daylight", "bad_water", "dry_well", "hounds", "sealed_orders"]:
		Game.start(q)
	Game.caps = maxi(Game.caps, 640)
	if on.call("b_hud"):
		await shoot.call("b_hud", 8)
		for wid in ["pipe_pistol", "hunting_rifle", "plasma_carbine", "scatter_gun"]:
			if not Game.DB.items.has(wid):
				continue
			Game.give(wid, 1)
			Game.weapon = wid
			m.player.weapon_changed()
			hud.refresh()
			m.player.set_aim(false)
			m.player.tp.set_on(true)
			await m._wait(15)
			hud.visible = false
			var detail := Camera3D.new()
			m.add_child(detail)
			var focus: Vector3 = m.player.global_transform * Vector3(0.0, 1.40, -0.39)
			detail.global_position = focus + m.player.global_basis * Vector3(-1.38, 0.14, -0.38)
			detail.look_at(focus)
			detail.fov = 30.0
			detail.make_current()
			await shoot.call("grip_" + wid, 4)
			m.player.cam.make_current()
			detail.queue_free()
			hud.visible = true
			m.player.tp.set_on(false)
	var pp: Vector3 = m.player.global_position
	var pos: Vector3 = pp - m.player.global_basis.z * 2.8
	m.events.start("dispatch", Vector2(pos.x, pos.z))
	m.player.pitch = -0.20
	await shoot.call("beacon", 5)
	m.events.inspect_case()
	await shoot.call("case", 4)
	hud.screens.close()
	m.events.clear()
	m.get_viewport().disable_3d = true          # (the pages, not what's behind them: a software renderer takes seconds over that)
	if on.call("c_") or Array(want).any(func(w): return w.begins_with("c_")):
		hud.toggle_pip()
		for sec: String in hud.pip.SECTIONS:
			for page: String in hud.pip.SECTIONS[sec]:
				if on.call("c_" + page.to_lower()):
					hud.pip.show_tab(page)
					await shoot.call("c_" + page.to_lower().replace(" ", "_").replace(".", ""), 8)
		hud.toggle_pip()
	if on.call("d_loot"):
		hud.screens.open_loot("Footlocker", [["stimpak", 2], ["ammo_9", 24], ["caps", 35], ["scrap_metal", 3], ["magnum", 1]], func(_e): pass)
		await shoot.call("d_loot")
		hud.screens.close()
	if on.call("d_trade"):
		hud.screens.open_trade("cass")
		await shoot.call("d_trade")
		hud.screens.close()
	if on.call("d_lock"):
		Game.give("bobby_pin", 4)
		Game.stats.agility = 7
		hud.screens.open_lock(1, "Footlocker", func(_ok): pass)
		await shoot.call("d_lock")
		hud.screens.close()
	if on.call("d_term"):
		var l: Dictionary = Game.DB.lore.values()[0]
		hud.screens.open_term(String(l.h), String(l.t))
		hud.screens.term_i = String(l.t).length() - 2
		await shoot.call("d_term")
		hud.screens.close()
	if on.call("d_craft"):
		hud.open_craft(true)
		await shoot.call("d_craft")
		hud.toggle_pip()
	if on.call("d_works"):
		hud.screens.open_works()
		await shoot.call("d_works")
		hud.screens.close()
	if on.call("d_home"):
		hud.screens.open_home("cinder")
		await shoot.call("d_home")
		hud.screens.close()
	if on.call("d_banner"):
		Game.banner("QUEST COMPLETE", "Bad Water")
		await shoot.call("d_banner", 30)
	if on.call("d_dialog"):
		for n in m.npcs:
			if is_instance_valid(n) and n.id != "":
				m.start_dialog(n, n.id)
				await shoot.call("d_dialog", 6)
				break
	if want.is_empty() or Array(want).any(func(w): return w.begins_with("f_")):
		var cz = hud.casino
		for g: String in ["blackjack", "roulette", "dice", "slots"]:
			if not on.call("f_" + g):
				continue
			cz.open(g, 0)
			await shoot.call("f_" + g + "_0", 6)
			match g:
				"blackjack":
					cz.fast = true
					await cz.deal()
					cz.fast = false
				"roulette":
					for k in ["17", "RED", "2nd 12", "0"]:
						cz.place_rl(k)
					cz.rl.hist = [3, 26, 0, 17, 32, 8]
					cz.rl.last = 8
				"dice":
					cz.place_dc("pass")
					cz.place_dc("field")
					cz.dc.point = 6
					cz.dc.hist = [8, 4, 6]
					cz._render()
			await shoot.call("f_" + g + "_1", 12)
			cz.close()
	m.get_viewport().disable_3d = false
	# the creatures and the gangs, three or four at a time, in the open at noon
	if Array(want).any(func(w): return w.begins_with("e_")):
		Game.dev["noai"] = true
		Game.dev["god"] = true
		hud.visible = false
		m.player.vm.visible = false
		m.get_viewport().disable_3d = true
		await m._tp(-236.0, -128.0)
		await m._wait(30)
		var pl: Vector3 = m.player.global_position
		var f := Vector3(-sin(m.player.yaw), 0, -cos(m.player.yaw))
		var r := Vector3(-f.z, 0, f.x)
		for g: Array in LINES:
			var nm0 := "e_" + "_".join(g.slice(1))
			if not Array(want).any(func(w): return nm0.begins_with(w)):
				continue
			var L: Array = []
			var w: float = g[0]
			for i in range(1, g.size()):
				var p := pl + f * (w * 1.5 + 1.0) + r * (i - g.size() * 0.5) * w
				var e = m.events._enemy(g[i], p.x, p.z, false)
				if e:
					e.face_yaw = atan2(-f.x, -f.z) + 0.45
					e.model.rotation.y = e.face_yaw
					L.append(e)
			await m._wait(14)
			m.get_viewport().disable_3d = false
			await shoot.call("e_" + "_".join(g.slice(1)), 5)
			m.get_viewport().disable_3d = true
			for e in L:
				if is_instance_valid(e):
					m.enemies.erase(e)
					e.queue_free()
			await m._wait(3)
	m.get_tree().quit()
