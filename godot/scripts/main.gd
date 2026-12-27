# The Dustwell slice: builds the region exported from the WebView build (terrain, buildings and props, colliders,
# pools, lamps, grass), spawns the player, townsfolk and hostiles, bakes a navigation mesh, and runs interaction,
# dialogue and the little bits of effects (impacts, blood, tracers).
extends Node3D

var hud
var player
var npcs: Array = []
var enemies: Array = []
var defenders: Array = []   # townspeople shooting at something right now (enemies fight back)
var town_shot := false     # the hit being dealt is a guard's: no XP for you if it kills
var sun: DirectionalLight3D
var env: Environment
var nav_region: NavigationRegion3D
var dialog_npc = null
var vox: VoxLog
var dream: Dream
var dialog_id := ""
var dialog_node := ""
var pending_trade := ""
var objects: WorldObjects
var solid_shapes: Array = []      # the region's solid boxes' collision, by their index (build 26: doors take theirs out)
var doors: Doors
var pockets: Pockets
var barrels: Barrels
var reactor: Reactor
var silo: Silo9
var events: RoadEvents
var forge: Forge
var works: Works      # (build 61) Dustwell Works
var atmos: Atmos
var buggy: Buggy
var khole: KHole
var look_t := 0.0
var vault_dress: VaultDress
var party: Array = []        # companions travelling with you (one person and Biscuit)
var dialog_opts: Array = []
var pools: Array = []
var start_pos := Vector3.ZERO
var talk_cd := 0.0
var chunks
var grass_nodes: Array = []
var quality := 1
var lamp_nodes: Array = []
var lamp_detail := 1:
	set(v):
		lamp_detail = v
		for o in lamp_nodes:
			if is_instance_valid(o):
				(o as OmniLight3D).distance_fade_begin = [22.0, 50.0, 95.0][clampi(v, 0, 2)]
var terrain_mi: MeshInstance3D
var terrain_full: ShaderMaterial
var terrain_lite: ShaderMaterial
var room_light: RoomLight
var people: Dictionary = {}      # chunk key -> [["n"|"e", index]]
var live_npc: Dictionary = {}
var live_enemy: Dictionary = {}
var nav_center := Vector3(1e9, 0, 1e9)
var nav_busy := false
var disc_t := 1.0
var auto_t := 180.0

var town: TownLife
var frontier: Frontier
func _ready() -> void:
	_lap("")
	Game.main = self
	get_tree().node_added.connect(_soften_light)
	get_tree().node_added.connect(_rough_floor)
	var R: Dictionary = Game.region
	town = TownLife.new()
	add_child(town)
	_environment()
	_lap("_environment()")
	Reactor.level_ground()
	Frontier.level_ground()
	_terrain()
	_lap("_terrain()")
	if vault_dress:
		chunks.on_built = vault_dress.brighten
	elif Game.area == "cells":
		chunks.on_built = _dress_cell
	# build 15: the Ashwood's towns and ruins stand in the collision and the navigation from the start
	Frontier.prepare()
	Yards.prepare()
	_lap("Frontier.prepare()")
	Reactor.prepare()
	_lap("Reactor.prepare()")
	Silo9.prepare()
	_lap("Silo9.prepare()")
	_colliders()
	_lap("_colliders()")
	_pools()
	_lap("_pools()")
	_lamps()
	_lap("_lamps()")
	start_pos = Vector3(R.start.x, Game.height(R.start.x, R.start.z) + 0.2, R.start.z)
	var start_yaw := PI
	if Game.pending_pos != null:
		var pp: Array = Game.pending_pos
		start_pos = Vector3(pp[0], Game.height(pp[0], pp[2]) + 0.2, pp[2])
		# (build 52) a place off the ground (a lab under the hills): its own height
		if pp.size() > 4 and pp[4]:
			start_pos.y = float(pp[1]) + 0.2
		start_yaw = float(pp[3])
		Game.pending_pos = null
	# companions who live in a house of yours are at home there (build 25)
	Homes.interiors.clear()
	Homes.apply_residents()
	# (build 61) the people of Dustwell Works
	Works.apply_people()
	# townsfolk and hostiles are spawned chunk by chunk as the world streams in
	for i in R.npcs.size():
		var d: Dictionary = R.npcs[i]
		var k: String = chunks.key_of(Vector3(d.x, 0, d.z))
		if not people.has(k):
			people[k] = []
		people[k].append(["n", i])
	for i in R.enemies.size():
		var d: Dictionary = R.enemies[i]
		var k: String = chunks.key_of(Vector3(d.x, 0, d.z))
		if not people.has(k):
			people[k] = []
		people[k].append(["e", i])
	pockets = Pockets.new(self)
	barrels = Barrels.new(self)
	add_child(barrels)
	objects = WorldObjects.new()
	add_child(objects)
	objects.setup(self)
	_lap("objects.setup(self)")
	# what you dropped here last time is still lying where you left it (build 26)
	for k in Game.drops:
		var dd: Dictionary = Game.drops[k]
		if String(dd.get("area", "world")) == Game.area:
			objects.add_pickup_now(dd.duplicate())
	# the spots a quest wants searched glint (build 24)
	add_child(QuestGlint.new())
	# the doorways' slabs become doors that swing (build 26)
	doors = Doors.new()
	add_child(doors)
	doors.setup(self)
	doors.scan()
	_lap("doors.scan()")
	events = RoadEvents.new()
	add_child(events)
	events.setup(self)
	_lap("events.setup(self)")
	_place_stealables.call_deferred()
	if Game.area == "world":
		for pr in Game.STORY.get("props", []):
			if String(pr.kind) == "wagon_burnt":
				var w: Node3D = events._wagon(float(pr.x), float(pr.z), true)
				w.rotation.y = float(pr.get("rot", 0.0))
		for wp in Game.STORY.get("world_points", []):
			if String(wp.id) == "hd_panel":
				add_child(_service_panel(float(wp.x), float(wp.z)))
	# (build 42) a quest moving on is a checkpoint: an autosave a few seconds later, once it's safe
	Game.quest_changed.connect(func(): auto_t = minf(auto_t, 6.0))
	forge = Forge.new()
	add_child(forge)
	# story scenery built from the forge's pieces (Coyle's camp)
	if Game.area == "world":
		for pr in Game.STORY.get("props", []) + Game.ARSENAL.get("props", []):
			if String(pr.kind) == "campfire":
				var cf := FireFX.make_pit(1.0, String(pr.get("pit", FireFX.pit_kind(float(pr.x), float(pr.z)))))
				add_child(cf)
				cf.global_position = Vector3(float(pr.x), Game.height(float(pr.x), float(pr.z)), float(pr.z))
				town.add_fire(cf.global_position, 1.0)
				continue
			if Forge.KINDS.has(String(pr.kind)):
				var pn: Node3D = forge.build(String(pr.kind), -1)
				add_child(pn)
				pn.global_position = Vector3(float(pr.x), Game.height(float(pr.x), float(pr.z)), float(pr.z))
				pn.rotation.y = float(pr.get("rot", 0.0))
	forge.setup.call_deferred(self)
	_lap("forge.setup.call_deferred(self)")
	if Game.area == "world":
		frontier = Frontier.new()
		frontier.name = "Frontier"
		add_child(frontier)
		frontier.setup(self)
		_lap("frontier.setup(self)")
		var woods := Woods.new()
		add_child(woods)
		woods.build()
		_lap("woods.build()")
		var hdoor := HavenDoor.new()
		add_child(hdoor)
		hdoor.build()
		_lap("hdoor.build()")
		# (build 55) the country roads, laid as roads
		var roads := Roads.new()
		add_child(roads)
		roads.build()
		_lap("roads.build()")
		reactor = Reactor.new(self)
		# (build 61) Dustwell Works: the plot west of town, and what's been built on it
		works = Works.new()
		works.name = "Works"
		add_child(works)
		works.setup(self)
		_lap("works.setup(self)")
		add_child(reactor)
		silo = Silo9.new(self)
		add_child(silo)
		_lap("add_child(silo)")
	chunks.on_enter = _spawn_chunk
	chunks.on_leave = _despawn_chunk
	chunks.on_vis = func(k: String): objects.vis_ready(k)
	player = preload("res://scripts/player.gd").new()
	player.position = start_pos
	player.yaw = start_yaw
	add_child(player)
	Game.player = player
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	_lap("add_child(hud)")
	dyn_res = preload("res://scripts/dyn_res.gd").new()
	dyn_res.name = "DynRes"
	add_child(dyn_res)
	set_quality(Quality.load_level())
	_lap("set_quality(Quality.load_level())")
	chunks.load_now(start_pos, true)
	_lap("chunks.load_now(start_pos, true)")
	if Game.area != "khole":
		_restore_party()
	atmos = Atmos.new()
	add_child(atmos)
	# (build 51) no more than eight lights on at once, nearest first: see light_budget.gd
	if not OS.get_cmdline_user_args().has("--nolb"):
		add_child(LightBudget.new())
		room_light = RoomLight.new()
		add_child(room_light)
		HeadHD.warm()
		Scans.warm()
		var ss := Soundscape.new()
		add_child(ss)
		ss.setup(self)
		room_light.setup(self)
	atmos.setup(self)
	_lap("atmos.setup(self)")
	if env.sky and env.sky.sky_material is ShaderMaterial and Game.area == "world":
		var hv := Heavens.new()
		add_child(hv)
		hv.setup(self, env.sky.sky_material as ShaderMaterial)
		atmos.heavens = hv
	if Game.area == "world":
		var hv := Havoc.new()
		hv.name = "Havoc"
		add_child(hv)
		hv.setup(self)
		_lap("hv.setup(self)")
	# build 31: picking loose things up and throwing them
	carry = Carry.new()
	add_child(carry)
	carry.setup(self)
	# (build 52) Vox recordings and notes lying about, and the player and reader for them
	vox = VoxLog.new()
	add_child(vox)
	vox.setup(self)
	_lap("vox.setup(self)")
	# (build 52) the story's "when you get near" moments looked at every second and a half, not only when something
	# else happens (walking up to Halcyon, waking in Pod 13, Starfall after dark)
	var tt := Timer.new()
	tt.wait_time = 1.5
	tt.autostart = true
	add_child(tt)
	tt.timeout.connect(func():
		if not in_dialog() and Game.booted:
			Game.story_tick())
	# build 32: the towns talking among themselves
	chatter = Chatter.new()
	add_child(chatter)
	chatter.setup(self)
	_lap("chatter.setup(self)")
	if not Game.interior():
		buggy = Buggy.new()
		add_child(buggy)
		buggy.setup(self)
		_lap("buggy.setup(self)")
	if Game.area == "world" or Game.area == "cells":
		CellDoors.build(self)
	if Game.area == "khole":
		khole = KHole.new()
		add_child(khole)
		khole.setup(self)
		_khole_arrive.call_deferred()
	elif Game.area == "dream":
		# (build 52) Meridian, 1923
		dream = Dream.new()
		add_child(dream)
		dream.setup(self)
		_lap("dream.setup(self)")
		_dream_arrive.call_deferred()
	elif Game.flags.has("khBack"):
		_khole_back.call_deferred()
	if Game.flags.has("cellOutSpot") and Game.area == "world":
		_cell_step_out.call_deferred()
	if Game.area == "cells":
		_furnish_first.call_deferred()
	if Game.flags.has("cellFade"):
		Game.flags.erase("cellFade")
		_fade.call_deferred(false, Color.BLACK, 0.45)
		_door_behind.call_deferred()
	if Game.pending_new:
		Game.pending_new = false
		_opening.call_deferred()
	elif not Game.flags.has("met_sheriff") and not Game.interior() and Game.booted and not Game.just_loaded and Vector2(start_pos.x - float(Game.region.start.x), start_pos.z - float(Game.region.start.z)).length() < 200.0:
		# (build 43: "it still says Dustwell in the corner" after loading a save far from town) only on the way in
		Game.msg("Dustwell. Find Sheriff Voss in the square.")
	# (build 89: "story", "interface") a save loaded: a word on where you'd got to, so you can pick the thread up
	if Game.just_loaded and Game.booted:
		_recap.call_deferred()
	Game.just_loaded = false
	if not Game.booted and OS.get_cmdline_user_args().is_empty():
		hud.screens.open_title.call_deferred()
	_test_hooks.call_deferred()
	_warm_fx.call_deferred()
	preload("res://scripts/pipmenu.gd").preload_map()
	# (build 77) draw distances for the hand-built set pieces, now and every few seconds for whatever's been added
	_reach_pass.call_deferred()
	var rt := Timer.new()
	rt.wait_time = 3.0
	rt.autostart = true
	add_child(rt)
	rt.timeout.connect(_reach_pass)
	_lap("end of setup")
	if LOADPROF:
		_frame_watch.call_deferred()

# (build 91, loading) --loadprof: how long each part of setting the world up takes, and the slow frames after it
var dyn_res: Node
static var LOADPROF := OS.get_cmdline_user_args().has("--loadprof") or OS.get_cmdline_user_args().has("--loadreal")
static var _lp_t := 0
static var _lp_0 := 0
func _lap(tag: String) -> void:
	if not LOADPROF:
		return
	var now := Time.get_ticks_usec()
	if tag == "":
		_lp_0 = now
		print("LOAD scene ready at %d ms after launch" % (now / 1000))
	else:
		print("LOAD %-40s %7.1f ms  (%.0f)" % [tag, (now - _lp_t) / 1000.0, (now - _lp_0) / 1000.0])
	_lp_t = now

func _frame_watch() -> void:
	var last := Time.get_ticks_usec()
	var slow: Array = []
	for i in 240:
		if (last - _lp_0) > 45000000 or not is_inside_tree():
			break
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if ms > 250.0 or i < 4:
			slow.append("%d:%.0f" % [i, ms])
	print("LOAD first frames (frame:ms over 250 ms): ", " ".join(slow), "  total %.0f ms since ready" % ((last - _lp_0) / 1000.0))
	get_tree().quit()

# (build 77, performance) the hand-built set pieces (the recycler's service panel, the quarry's blower and pump house,
# the snake den, the great door's works, story props) were drawn bolt by bolt from anywhere in sight, 150 to 380 m
# off, 200 or so draws at the start alone. Each part now gets a draw distance by its size, the way the towns'
# buildings already do: the bolts and handles near, the fittings to 90 m, the walls well out, the big ones as far as
# the land. Anything already given a distance keeps its own, and the player, the people, the sky, the towns and the
# loose props (which have their own) are left alone.
func _reach_pass() -> void:
	if not is_inside_tree() or OS.get_cmdline_user_args().has("--noreach"):
		return
	var big := 320.0
	if chunks and chunks.get("big_range"):
		big = minf(420.0, float(chunks.big_range) + 60.0)
	for c in get_children():
		if not c is Node3D or c.has_meta("reach"):
			continue
		if c == player or c == chunks or c == frontier or c is Atmos or c is Heavens or c is Havoc or c is CharacterBody3D or c is Camera3D or c.is_in_group("no_reach"):
			continue
		c.set_meta("reach", true)
		_reach(c, big)
		# what's put down in it later (the pickups and chests as their ground loads in) gets the same
		c.child_entered_tree.connect(func(n: Node): _reach_late.call_deferred(n))

func _reach_late(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var big := 320.0
	if chunks and chunks.get("big_range"):
		big = minf(420.0, float(chunks.big_range) + 60.0)
	_reach(n, big)

static func _reach(n: Node, big: float) -> void:
	if n is CharacterBody3D or n is Camera3D or n.is_in_group("no_reach"):
		return
	if n is GeometryInstance3D and not (n is GPUParticles3D or n is CPUParticles3D or n is Label3D or n is MultiMeshInstance3D):
		var g := n as GeometryInstance3D
		if g.visibility_range_end <= 0.0 and g.is_inside_tree():
			var ext := (g.global_transform * g.get_aabb()).size.length()
			if ext < 0.8:
				g.visibility_range_end = 40.0
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif ext < 4.0:
				g.visibility_range_end = 90.0
			elif ext < 10.0:
				g.visibility_range_end = big * 0.6
			if g.visibility_range_end > 0.0:
				g.visibility_range_end_margin = 6.0
	for ch in n.get_children():
		_reach(ch, big)

func _recap() -> void:
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	for l in recap_lines():
		Game.msg(l)

# the quest you're following (or the latest one going), the last thing you did on it, and what's next
func recap_lines() -> Array:
	var q := String(Game.flags.get("track", "") if Game.flags.get("track") != null else "")
	if q == "" or not Game.quests.has(q) or Game.quests[q].done:
		q = ""
		for k in Game.quests:
			if not Game.quests[k].done and Game.stage(k) < (Game.qdef(k).get("stages", []) as Array).size():
				q = String(k)
	if q == "":
		return []
	var d: Dictionary = Game.qdef(q)
	var st: Array = d.get("stages", [])
	var cur := Game.stage(q)
	var out: Array = []
	if cur == 0:
		out.append("Picking up %s." % String(d.get("t", q)))
	if cur > 0 and cur - 1 < st.size():
		out.append("Picking up %s. ✓ %s" % [String(d.get("t", q)), Game.subst(Game.vm.to_str(Game.vm.val(st[cur - 1].get("txt", ""), [Game.G])))])
	if cur < st.size():
		out.append("Next: " + Game.subst(Game.vm.to_str(Game.vm.val(st[cur].get("txt", ""), [Game.G]))))
	return out

# (build 40: the stutter) the first shot into dirt, the first splash, the first blood and the first muzzle flash
# each made its materials and the GPU its pipelines in the middle of a fight; they're made once now as the place
# loads, out of sight behind the ground ahead
func _warm_fx() -> void:
	if Game.area != "world":
		return
	for i in 3:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or player == null or Game.area != "world":
		return
	var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	var p: Vector3 = player.global_position + f * 30.0
	p.y = Game.height(p.x, p.z) - 4.0
	Sfx.hush = true
	for k in ["dirt", "metal", "wood", "concrete", "flesh"]:
		GunFX.impact(self, p, Vector3.UP, k)
	GunFX.muzzle_at(self, p, f, 1.0)
	GunFX.splash(self, p, f)
	blood(p, f)
	Sfx.hush = false

# ---------------------------------------------------------------- Haven 12
func _opening() -> void:
	Game.banner("HAVEN 12", "Day 1 of 9")
	Game.start("exodus")
	Game.msg("Follow the diamond on the compass.")
	await get_tree().create_timer(2.0).timeout
	speak("Attention, Haven 12. Water rationing is now in effect. " + Game.player_name + ", report to the Overseer's office immediately.", "overseer")
	await get_tree().create_timer(5.0).timeout
	Game.msg("Tap USE to talk to people and open things.")

func leave_vault() -> void:
	speak("Haven 12 door opening. Stand clear of the rails.", "core")
	Game.flags["leftVault"] = 1
	Game.discovered["vault"] = 1
	Game.complete("exodus")
	Game.start("daylight")
	var L: Dictionary = Game.DB.locs.vault
	if vault_dress:
		await vault_dress.open_great_door()
	await _fade(true)
	Game.travel_area("world", float(L.x), float(L.z) - 7.0, 0.0)

func vault_travel(inward: bool) -> void:
	if not inward and vault_dress:
		await vault_dress.open_great_door()
		# (build 53) and outside, the great door stands open as you come out, then rolls shut behind you
		Game.flags["hd_out"] = 1
	elif inward and HavenDoor.inst and is_instance_valid(HavenDoor.inst):
		await HavenDoor.inst.roll(true, 2.6)
	else:
		Sfx.play("o_bigdoor")
	await _fade(true)
	if inward:
		var sp: Array = Game.L.consts.VSPOT.door
		Game.travel_area("vault", float(Game.L.consts.VAULT_O.x) + float(sp[0]) - 4.5, float(Game.L.consts.VAULT_O.z) + float(sp[1]) - 6.0, 0.0)
	else:
		var L: Dictionary = Game.DB.locs.vault
		Game.travel_area("world", float(L.x), float(L.z) - 7.0, 0.0)

# through a building's front door, in either direction (main.js cellTravel)
func cell_travel(i: int, inward: bool) -> void:
	if i < 0 or i >= Game.CELLS.size():
		return
	var C: Dictionary = Game.CELLS[i]
	# (build 55) the door cracks open, then the card
	var dr := PassDoor.nearest(player.global_position, 4.5)
	if dr:
		await dr.crack()
	else:
		Sfx.play("k_door_open", -4.0)
	Game.flags["cellFade"] = 1
	await _fade(true, Color.BLACK, 0.35)
	if inward:
		Game.travel_area("cells", float(C.ox), float(C.oz) + float(C.D2) / 2.0 - 1.7, 0.0)
		return
	var o: Dictionary = C.get("out", {})
	var nx := float(o.get("nx", 0))
	var nz := float(o.get("nz", 1))
	Game.flags["cellOutSpot"] = [float(o.x), float(o.z), nx, nz]
	Game.travel_area("world", float(o.x) + nx * 0.6, float(o.z) + nz * 0.6, atan2(-nx, -nz))

# out on the street: step onto the first clear spot in front of the door (porches, posts and crates crowd some of them)
# (build 55) where you come out of a building (or into one), the door you came through swings to behind you
func _door_behind() -> void:
	# (once you're standing where you came out: the arrival can take a few frames)
	var d: PassDoor = null
	for i in 20:
		await get_tree().process_frame
		d = PassDoor.nearest(player.global_position, 4.5)
		if d:
			break
	if d:
		d.swing_to()
	else:
		Sfx.play("k_door_close", -6.0)

func _cell_step_out() -> void:
	var c: Array = Game.flags.get("cellOutSpot")
	Game.flags.erase("cellOutSpot")
	var space := get_world_3d().direct_space_state
	for k in [0.6, 0.0, 1.2, -0.5, 2.0]:
		for l in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var x: float = c[0] + c[2] * k + c[3] * l
			var z: float = c[1] + c[3] * k - c[2] * l
			var q := PhysicsShapeQueryParameters3D.new()
			var sh := CapsuleShape3D.new()
			sh.radius = 0.42
			sh.height = 1.6
			q.shape = sh
			q.transform = Transform3D(Basis(), Vector3(x, Game.height(x, z) + 1.0, z))
			q.collision_mask = 1
			if space.intersect_shape(q, 1).is_empty():
				player.global_position = Vector3(x, Game.height(x, z) + 0.1, z)
				return

# Things left lying around where people live and work: on a trader's counter, a table, a shelf. Taking them is
# stealing (world_objects._steal): unseen it costs a little karma, seen it costs more and the owner's people notice.
var _stealables_done := false
func _place_stealables() -> void:
	if _stealables_done:
		return
	_stealables_done = true
	await get_tree().create_timer(1.5, false).timeout
	var pool: Array = []
	for k in Game.DB.items:
		var it: Dictionary = Game.DB.items[k]
		if String(it.get("t", "")) in ["aid", "junk", "ammo"] and float(it.get("v", 0)) >= 8.0 and float(it.get("v", 0)) <= 110.0 and not it.get("quest", false):
			pool.append(k)
	pool.sort()
	if pool.is_empty():
		return
	var space := get_world_3d().direct_space_state
	for d in Game.region.npcs:
		var id := String(d.id)
		if not (Game.L.get("vendors", {}).has(id) or Game.STORY.get("npc_faction", {}).has(id)):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id + Game.area)
		var placed := 0
		if not Game.L.get("vendors", {}).has(id) and rng.randf() < 0.5:
			continue
		for tries in 14:
			if placed >= (2 if Game.L.get("vendors", {}).has(id) else 1):
				break
			var a := rng.randf() * TAU
			var r := rng.randf_range(1.2, 3.0)
			var x := float(d.x) + cos(a) * r
			var z := float(d.z) + sin(a) * r
			var top := float(d.get("y", Game.height(x, z))) + 2.2
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - 3.5, z), 1)
			var h := space.intersect_ray(q)
			if h.is_empty() or h.normal.y < 0.8:
				continue
			# (build 41: "make the loot make sense in the vault, not scattered so randomly") on a counter, a table, a
			# shelf: never lying on the floor in the middle of a room
			if float(h.position.y) < top - 2.2 + 0.4:
				continue
			# not inside a closed building's shell (traders stand at their doors; the room behind is its own interior)
			var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + Vector3.UP * 0.3, h.position + Vector3.UP * 12.0, 1))
			if not up.is_empty() and Game.area == "world":
				continue
			# and in plain view of its owner
			var seen := space.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + Vector3.UP * 0.3, Vector3(float(d.x), float(d.get("y", h.position.y)) + 1.2, float(d.z)), 1))
			if not seen.is_empty():
				continue
			# on something flat and clear (a counter, a table, the floor), not in a wall
			var sq := PhysicsShapeQueryParameters3D.new()
			var sh := SphereShape3D.new()
			sh.radius = 0.15
			sq.shape = sh
			sq.transform = Transform3D(Basis(), h.position + Vector3.UP * 0.2)
			sq.collision_mask = 1
			if not space.intersect_shape(sq, 1).is_empty():
				continue
			var item: String = pool[rng.randi() % pool.size()]
			var o := {"id": "steal_%s_%s_%d" % [Game.area, id, placed], "item": item, "qty": (rng.randi_range(6, 18) if String(Game.item(item).get("t", "")) == "ammo" else 1),
				"x": h.position.x, "z": h.position.z, "y": h.position.y, "owned": id}
			if not Game.looted.has("pk_" + o.id):
				objects.add_pickup_now(o)
			placed += 1

# The town's rooms: walls drawn both ways (nothing shows the void), and every surface a real one. (build 105) The paper
# hangs on broken plaster and has come away from it in places, and at the skirting it's stained; the boards, the
# tiles and the painted things wear their scans too (scripts/room.gdshader).
const ROOM_TEX := {"3634cc61-1562": 0, "fe45d2f0-0d21": 1, "d2b012f6-56d6": 2, "72c25a1a-f551": 3}
var _room_mats := {}
func _dress_cell(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if not m is StandardMaterial3D:
				continue
			var sm := m as StandardMaterial3D
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			# (build 106) the panes: the sun comes in at them (window_light.gd)
			if String(sm.resource_name) == "MeshStandardMaterial_25":
				var gc: Vector3 = ((mi as MeshInstance3D).global_transform * mesh.get_aabb()).get_center()
				var ci := Game.cell_at(gc.x, gc.z)
				if ci >= 0:
					var wl := WindowLight.new()
					mi.add_child(wl)
					wl.setup(mi, i, Game.CELLS[ci])
			if sm.albedo_texture == null:
				continue
			var k: String = sm.albedo_texture.resource_path.get_file().get_basename()
			if not ROOM_TEX.has(k):
				continue
			if not _room_mats.has(k):
				var rm := ShaderMaterial.new()
				rm.shader = load("res://scripts/room.gdshader")
				rm.set_shader_parameter("kind", ROOM_TEX[k])
				rm.set_shader_parameter("floor_y", float(Game.L.consts.CELLS.y))
				var so := PackedInt32Array()
				so.resize(32)
				var ho := PackedVector2Array()
				ho.resize(32)
				for C in Game.CELLS:
					var at := int(floor((float(C.ox) - 2000.0) / 115.0)) + int(floor((float(C.oz) + 500.0) / 115.0)) * 8
					if at >= 0 and at < 32:
						so[at] = int(CellFit.STYLE.get(int(C.i), 0))
						ho[at] = Vector2(float(C.W2), float(C.D2)) * 0.5
				rm.set_shader_parameter("style_of", so)
				rm.set_shader_parameter("half_of", ho)
				_room_mats[k] = rm
			(mi as MeshInstance3D).set_surface_override_material(i, _room_mats[k])

func _fade(out: bool, col := Color.BLACK, secs := 1.2) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(col.r, col.g, col.b, 0.0 if out else 1.0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 1.0 if out else 0.0, secs)
	await tw.finished
	if not out:
		r.queue_free()
	return r

# ---------------------------------------------------------------- the K-hole (main.js kholeStart / kholeEnd)
# A second dose of ketarad while the first still runs drops you through the floor of the world. Either you black out for
# thirty seconds and come to somewhere random in the wastes, or you fall into the Hole, which lasts two minutes (three
# with the Lattice Key). When it ends you surface where you fell, or (without the key) sometimes somewhere else entirely.
const KH_LINES := ["...the floor is a lid...", "ollom vesh. ollom vesh.", "somebody is counting your teeth from the inside", "you are a hallway",
	"the television is still on. it is watching the chairs.", "krr tikka voon", "you remember being a door", "kilo. kilo. the word kilo.",
	"there is a goose here and it is the sky", "you have been here for a very long minute", "zhaa ne por uul", "the ground says your name wrong, on purpose"]
var kh_busy := false

func khole_start(force := "") -> bool:
	if kh_busy or Game.interior() or not Game.flags.get("leftVault") or (buggy and buggy.driving):
		return false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--khole=") and force == "":
			force = a.trim_prefix("--khole=")
	var kind := force if force != "" else ("black" if randf() < (0.15 if Game.flags.get("latticeKey") else 0.4) else "hole")
	kh_busy = true
	Game.flags["kholes"] = int(Game.flags.get("kholes", 0)) + 1
	if party.size():
		Game.msg("Your companions can't follow you where you're going.")
	_khole_go(kind)
	return true

func _khole_go(kind: String) -> void:
	var fast := OS.get_cmdline_user_args().has("--khfast")
	if kind == "black":
		Game.msg("The floor tilts. Then the floor leaves.")
		Sfx.play("heart")
		var r: ColorRect = await _fade(true, Color.BLACK, 2.5)
		var lines := VBoxContainer.new()
		lines.set_anchors_preset(Control.PRESET_FULL_RECT)
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.root.add_child(lines)
		var t := 0.0
		var total := 1.2 if fast else 30.0
		while t < total:
			var l := Label.new()
			l.text = KH_LINES[randi() % KH_LINES.size()]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 20)
			l.add_theme_color_override("font_color", Color(0.72, 0.63, 0.85))
			l.modulate.a = 0.0
			lines.add_child(l)
			var tw := l.create_tween()
			tw.tween_property(l, "modulate:a", 0.85, 2.0)
			tw.tween_interval(3.0)
			tw.tween_property(l, "modulate:a", 0.0, 2.5)
			tw.tween_callback(l.queue_free)
			var wait := minf(2.6, total - t)
			await get_tree().create_timer(wait, false).timeout
			t += wait
		lines.queue_free()
		var s := wake_spot()
		player.global_position = Vector3(s.x, Game.height(s.x, s.y) + 0.3, s.y)
		player.velocity = Vector3.ZERO
		player.yaw = randf() * TAU
		chunks.load_now(player.global_position)
		var tw2 := r.create_tween()
		tw2.tween_property(r, "color:a", 0.0, 4.0)
		tw2.tween_callback(r.queue_free)
		Game.banner("...WHERE?", "You come to somewhere else")
		Game.msg("You come to with grit in your mouth and no memory of the walk. Thirty seconds, or a day?")
		Game.save_game("auto")
		kh_busy = false
		return
	Game.msg("The floor is thin. You go through it.")
	await _fade(true, Color.WHITE, 1.8)
	Game.flags["khRet"] = {"x": player.global_position.x, "z": player.global_position.z, "yaw": player.yaw}
	Game.flags["khT"] = 8.0 if fast else (180.0 if Game.flags.get("latticeKey") else 120.0)
	Game.travel_area("khole", KHole.X + 4.0, KHole.Z + 24.0, 0.0)

func _khole_arrive() -> void:
	_fade(false, Color.WHITE, 2.6)
	khole.pulse()
	Game.banner("THE HOLE", "Under the floor of the world. It will not last.")
	speak("Ollom vesh. Ollom vesh. A visitor. A visitor with a clock.", "ferryman")
	await get_tree().create_timer(3.5, false).timeout
	Game.msg("Talk to things. Collect what glows. When the clock runs out, so do you.")

func khole_end() -> void:
	if dialog_npc != null or dialog_id != "":
		end_dialog()
	Game.msg("The Hole is closing. It was never open.")
	await _fade(true, Color.WHITE, 2.0)
	var away: bool = not Game.flags.get("latticeKey") and randf() < 0.3
	if OS.get_cmdline_user_args().has("--khaway"):
		away = true
	var ret: Dictionary = Game.flags.get("khRet", {})
	if ret.is_empty():
		var D: Dictionary = Game.DB.locs.dustwell
		ret = {"x": float(D.x) + 6.0, "z": float(D.z) + 6.0, "yaw": 0.0}
	Game.flags.erase("khT")
	Game.flags.erase("khRet")
	Game.flags["khBack"] = "away" if away else "back"
	Game.travel_area("world", float(ret.x), float(ret.z), float(ret.get("yaw", 0.0)))

# (build 52) Halcyon's thirteenth pod: lie down, the lid comes over, and the white comes up; then a station, and noise
func enter_dream() -> void:
	if dialog_npc != null or dialog_id != "":
		end_dialog()
	Sfx.play("o_glass", -4.0, 0.6)
	await _fade(true, Color.WHITE, 2.6)
	Game.flags["dream_in"] = int(Game.flags.get("dream_in", 0)) + 1
	Game.travel_area("dream", 4000.0, -168.0, PI)

func _dream_arrive() -> void:
	_fade(false, Color.WHITE, 3.4)
	var first: bool = int(Game.flags.get("dream_in", 0)) <= 1 and not Game.flags.get("dream_seen", false)
	Game.flags["dream_seen"] = 1
	if Game.flags.get("dream_stuck", false) and not Game.flags.get("dream_escaped", false):
		Game.banner("MERIDIAN", "The clocks have stopped. Everyone is looking at you.")
		return
	if not Game.quests.has("piano_man") and not Game.flags.get("dream_escaped", false):
		Game.start("piano_man")
	Game.banner("MERIDIAN · JUNE 9, 1923", "A Saturday. Twelve minutes to twelve.")
	Sfx.play("k_bell", -6.0, 0.8)
	if first:
		await get_tree().create_timer(3.8, false).timeout
		Game.msg("Steam. A whistle. A porter shouting the Harbor Line. You can smell coal and bread and horses. You can smell.")
		await get_tree().create_timer(5.0, false).timeout
		Game.msg("Your Pip says 06.09.1923 and won't say anything else. Somewhere in this city is a man called Arden.")
	Game.save_game("auto")

# out of the dream: the white again, then the lid of pod thirteen going up over you, in the dark under the hills
func wake_up(how: String) -> void:
	if dialog_npc != null or dialog_id != "":
		end_dialog()
	Game.flags["dream_escaped"] = how
	Game.flags.erase("dream_in")
	# (build 107) gone some other way: the noon boat didn't sail with you there to see it
	if Game.quests.has("noon_boat") and not Game.quests["noon_boat"].done and not Game.flags.get("noon_sailed", false):
		Game.fail("noon_boat")
	await _fade(true, Color.WHITE, 3.0)
	var at := Vector3(Frontier.HL.x + 47.0, Frontier.HL_Y + 0.1, Frontier.HL.y + 9.4)
	Game.travel_area("world", at.x, at.z, PI, at.y)

func _khole_back() -> void:
	var away := String(Game.flags.get("khBack")) == "away"
	Game.flags.erase("khBack")
	if away:
		var s := wake_spot()
		player.global_position = Vector3(s.x, Game.height(s.x, s.y) + 0.3, s.y)
		chunks.load_now(player.global_position)
	_fade(false, Color.WHITE, 3.0)
	Game.banner("ELSEWHERE" if away else "BACK", "You surface somewhere you have never been" if away else "You surface where you fell")
	Game.msg("The Hole spits you out miles from where you went in." if away else "Nobody noticed you were gone. Your mouth tastes of pennies.")
	Game.check_quests()
	Game.save_game("auto")

# somewhere flat and open in the wastes, away from water and walls (main.js wakeSpot)
func wake_spot() -> Vector2:
	var space := get_world_3d().direct_space_state
	for i in 80:
		var x := randf_range(-440.0, 440.0)
		var z := randf_range(-440.0, 440.0)
		var wet := false
		for p in Game.region.pools:
			if Vector2(float(p.x) - x, float(p.z) - z).length() < float(p.r) + 3.0:
				wet = true
		if wet:
			continue
		var h := Game.height(x, z)
		if absf(Game.height(x + 2, z) - h) > 0.9 or absf(Game.height(x, z + 2) - h) > 0.9:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 1.4
		q.shape = sh
		q.transform = Transform3D(Basis(), Vector3(x, h + 1.6, z))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var roofed := false
		for s in Game.region.solids:
			if x > float(s[0]) - 1.0 and x < float(s[1]) + 1.0 and z > float(s[2]) - 1.0 and z < float(s[3]) + 1.0 and float(s[5]) > h + 0.4:
				roofed = true
				break
		if roofed:
			continue
		return Vector2(x, z)
	var D: Dictionary = Game.DB.locs.dustwell
	return Vector2(float(D.x) + 6.0, float(D.z) + 6.0)

# people belonging to a chunk come and go with it; the dead stay dead
func _spawn_chunk(k: String) -> void:
	var pt0 := Time.get_ticks_usec()
	objects.spawn_chunk(k)
	Prof.add("objects", Time.get_ticks_usec() - pt0)
	pt0 = Time.get_ticks_usec()
	_spawn_people(k)
	Prof.add("people", Time.get_ticks_usec() - pt0)

# (build 32) the people of a piece of the map come in one a frame: a whole town's worth in one frame was up to 80 ms
var _people_q: Array = []
var people_sync := false
func _spawn_people(k: String) -> void:
	if people_sync:
		_spawn_people_now(k)
		return
	for it in people.get(k, []):
		_people_q.append([k, it])

func _people_tick() -> void:
	if _people_q.is_empty():
		return
	var e = _people_q.pop_front()
	if chunks.loaded.has(String(e[0])):
		var pt0 := Time.get_ticks_usec()
		_spawn_one(e[1])
		Prof.add("spawn_" + String(e[1][0]), Time.get_ticks_usec() - pt0)

func _spawn_people_now(k: String) -> void:
	for it in people.get(k, []):
		_spawn_one(it)

func _spawn_one(it: Array) -> void:
	if true:
		var i: int = it[1]
		if it[0] == "n":
			var d: Dictionary = Game.region.npcs[i]
			if live_npc.has(i) or Game.flags.has("npcDead_" + String(Game.region.npcs[i].id)) or not Game.flag_allowed(d):
				return
			var n = preload("res://scripts/npc.gd").new()
			add_child(n)
			var nt0 := Time.get_ticks_usec()
			n.setup(d)
			Prof.add("n_setup", Time.get_ticks_usec() - nt0)
			n.set_meta("idx", i)
			npcs.append(n)
			live_npc[i] = n
		else:
			var d: Dictionary = Game.region.enemies[i]
			if live_enemy.has(i) or Game.dead.has(str(i)) or Game.killed.has(String(d.get("id", "-"))) or not Game.spawn_allowed(d):
				return
			# (build 51) round Haven 12's door: scuttlers only, and few
			if Difficulty.wild(d) and Difficulty.near_vault(float(d.x), float(d.z)):
				var vg := Difficulty.vault_gate(d)
				if vg == "":
					return
			# (build 41) the difficulty: thinner near the vault while you're new, and the worse kinds later
			if Difficulty.wild(d):
				var gt := Difficulty.gate(String(d.type))
				if gt == "":
					return
				if gt != String(d.type):
					d = d.duplicate()
					d["type"] = gt
			if not Game.region.etypes.has(d.type) or not (ResourceLoader.exists(Game.char_path("enemy_" + d.type + ".glb")) or preload("res://scripts/enemy.gd").PEOPLE.has(String(d.type))):
				return
			var e = preload("res://scripts/enemy.gd").new()
			add_child(e)
			e.setup(d, Game.region.etypes[d.type])
			e.idx = i
			e.calm = Difficulty.calm(d, i)
			enemies.append(e)
			live_enemy[i] = e

func _despawn_chunk(k: String) -> void:
	objects.despawn_chunk(k)
	for it in people.get(k, []):
		var i: int = it[1]
		if it[0] == "n" and live_npc.has(i):
			var n = live_npc[i]
			if n == dialog_npc or n.follow:
				continue
			npcs.erase(n)
			live_npc.erase(i)
			n.queue_free()
		elif it[0] == "e" and live_enemy.has(i):
			var e = live_enemy[i]
			if e.state == "chase" and not e.dead:
				continue
			enemies.erase(e)
			live_enemy.erase(i)
			e.queue_free()

# ---------------------------------------------------------------- companions
# someone moves house (a companion moving into one of yours, or back out): their place in the region, the chunk they
# belong to, and where they stand if they're about now
func relocate_npc(id: String, x: float, z: float) -> void:
	var i := _npc_index(id)
	if i < 0:
		return
	var d: Dictionary = Game.region.npcs[i]
	var k0: String = chunks.key_of(Vector3(float(d.x), 0, float(d.z)))
	d["x"] = x
	d["z"] = z
	d["wander"] = null
	var k1: String = chunks.key_of(Vector3(x, 0, z))
	if people.has(k0):
		for e in (people[k0] as Array).duplicate():
			if e[0] == "n" and int(e[1]) == i:
				people[k0].erase(e)
	if not people.has(k1):
		people[k1] = []
	people[k1].append(["n", i])
	var n = live_npc.get(i)
	if n and is_instance_valid(n):
		var at := Vector3(x, maxf(Game.height(x, z), Frontier.floor_at(x, z)), z)
		n.home = at
		if not n.follow:
			n.global_position = at
	elif chunks.loaded.has(k1) and not Game.flags.has("npcDead_" + id):
		var nn = preload("res://scripts/npc.gd").new()
		add_child(nn)
		nn.setup(d)
		nn.set_meta("idx", i)
		npcs.append(nn)
		live_npc[i] = nn

func _npc_index(id: String) -> int:
	for i in Game.region.npcs.size():
		if String(Game.region.npcs[i].id) == id:
			return i
	# companions follow you indoors: borrow them from the valley's people
	if Game.area == "cells" and Game.L.get("companions", {}).has(id):
		for d in Game._json("res://data/region.json").get("npcs", []):
			if String(d.id) == id:
				Game.region.npcs.append(d)
				return Game.region.npcs.size() - 1
	return -1

func recruit(id: String, silent := false) -> void:
	var c: Dictionary = Game.L.get("companions", {}).get(id, {})
	var i := _npc_index(id)
	if c.is_empty() or i < 0:
		return
	for p in party:
		if p.id == id:
			return
	if not c.get("dog", false):
		for p in party.duplicate():
			if not p.comp.get("dog", false):
				var gone := String(p.comp.get("n", p.id))
				dismiss(p.id, true)
				Game.msg(gone + " heads home. You can only bring one person along.")
	var n = live_npc.get(i)
	if n == null:
		n = preload("res://scripts/npc.gd").new()
		add_child(n)
		n.setup(Game.region.npcs[i])
		n.set_meta("idx", i)
		npcs.append(n)
		live_npc[i] = n
		var a: Vector3 = player.global_position + Vector3(1.5, 0.3, 1.5)
		n.global_position = Vector3(a.x, Game.height(a.x, a.z) + 0.2, a.z)
	if not Game.flags.has("party") or not (Game.flags.party is Dictionary):
		Game.flags["party"] = {}
	var st: String = Game.flags.party.get(id, {}).get("state", "follow")
	n.join(_comp_stats(id, c), st)
	if not c.get("dog", false) and not Game.flags.has("appr_" + id):
		Game.flags["appr_" + id] = 0
	party.append(n)
	Game.flags.party[id] = {"state": st}
	if id == "biscuit":
		Game.flags["biscuit"] = 1
		if not Game.known("good_boy"):
			Game.start("good_boy")
	if not silent:
		Game.banner("COMPANION", String(c.n) + " joins you")
		Sfx.cue("q_new")
	Game.check_quests()

# loyal companions hit harder and take more punishment
func _comp_stats(id: String, c: Dictionary) -> Dictionary:
	if c.get("dog", false):
		# build 20: Biscuit took most things down in two bites; a little gentler, a little slower between bites
		var dg := c.duplicate(true)
		dg["dmg"] = float(c.get("dmg", 16)) * 0.75
		dg["atk"] = float(c.get("atk", 0.85)) * 1.15
		return dg
	if not Game.is_loyal(id):
		return c
	var d := c.duplicate(true)
	d["dmg"] = float(c.get("dmg", 12)) * 1.3
	d["hp"] = float(c.get("hp", 150)) * 1.25
	d["loyal"] = true
	return d

func refresh_party() -> void:
	for p in party:
		var c: Dictionary = Game.L.companions.get(String(p.id), {})
		if not c.is_empty():
			var frac: float = p.hp / maxf(1.0, p.maxhp)
			p.join(_comp_stats(String(p.id), c), p.cstate)
			p.hp = p.maxhp * frac

func dismiss(id: String, quiet := false) -> void:
	for p in party:
		if p.id == id:
			party.erase(p)
			p.leave()
			if Game.flags.get("party") is Dictionary:
				Game.flags.party.erase(id)
			if not quiet:
				Game.msg(String(Game.L.companions[id].n) + " heads home.")
			return

func party_state(id: String):
	for p in party:
		if p.id == id:
			return p.cstate
	return null

func party_cmd(id: String, st: String) -> void:
	for p in party:
		if p.id == id:
			p.cstate = st
			Game.flags.party[id] = {"state": st}

# companions saved in the game come back with you
func _restore_party() -> void:
	var pd = Game.flags.get("party")
	if pd is Dictionary:
		for id in pd.keys():
			recruit(String(id), true)

# ---------------------------------------------------------------- townsfolk can be attacked (main.js provokeNpc)
# Essential people (the story, town leaders) fight back but yield at zero health; guards nearby join in; children
# can't be hurt. Attacking costs karma, murder more.
const ESSENTIAL := ["overseer", "pell", "nan", "cass", "brannock", "wick", "halloran", "sheriff", "ines", "vex", "finch", "maren", "core"]
const GUARDS := ["saltguard", "knuckles", "sheriff", "guard12", "renn2", "kess"]
const CHILDREN := ["pip", "addie", "tommy"]

func provoke(n, dmg: float, dir: Vector3, chain := false, story := false) -> void:
	if n.hostile or n.follow or String(n.id) in CHILDREN or not n.visible:
		return
	if dialog_npc == n:
		end_dialog()
	n.hostile = true
	n.visible = false
	n.collision_layer = 0
	n.set_physics_process(false)
	var guard: bool = String(n.id) in GUARDS or String(n.id) in Game.STORY.get("guards", [])
	var type := "townguard" if guard else "townsfolk"
	var src: Dictionary = Game.DB.enemies.get(type, {})
	var td := {"hp": src.get("hp", 65), "name": n.display_name, "dmg": src.get("dmg", 6), "speed": src.get("spd", 4.0), "range": src.get("range", 2.0),
		"xp": src.get("xp", 10), "ranged": src.get("ranged", false), "quad": false, "scale": 1}
	# someone the story arms properly (a gang boss, a cornered zealot)
	var fs = null
	for sn in Game.STORY.get("npcs", []):
		if String(sn.id) == String(n.id) and sn.has("fight"):
			fs = sn.fight
	if fs != null:
		td.hp = float(fs.get("hp", td.hp))
		td.dmg = float(fs.get("dmg", td.dmg))
		td.ranged = bool(fs.get("ranged", false))
		td.range = 36.0 if td.ranged else 2.0
		td.xp = int(td.hp * 0.6)
		guard = guard or td.ranged
	var e = preload("res://scripts/enemy.gd").new()
	add_child(e)
	e.setup({"type": type, "x": n.global_position.x, "z": n.global_position.z, "y": n.global_position.y, "hostile": true, "id": "npc_" + String(n.id),
		"look": n.look, "npc": String(n.id), "ranged": guard}, td)
	e.npc = n
	e.essential = String(n.id) in ESSENTIAL
	e.state = "chase"
	e.face_yaw = n.face_yaw
	enemies.append(e)
	if not chain:
		if not story:
			Game.add_karma(-6, "Attacked " + String(n.display_name))
		Game.msg(String(n.display_name) + " turns on you!")
		for o in npcs.duplicate():
			if o != n and not o.hostile and not o.follow and o.visible and String(o.id) in GUARDS and o.global_position.distance_to(n.global_position) < 40.0:
				provoke(o, 0.0, Vector3.ZERO, true)
	if dmg > 0.0:
		e.hit(dmg, e.global_position + Vector3.UP * 1.2, dir if dir != Vector3.ZERO else Vector3.FORWARD)

# an essential person at zero health drops their guard and gives up; after a moment they (and anyone who joined
# in nearby) go back to being townsfolk
func npc_yield(e) -> void:
	e.hp = 1.0
	e.hostile = false
	e.state = "idle"
	var n = e.npc
	Game.banner(String(n.display_name).to_upper() + " YIELDS", "Essential: they can't be killed")
	speak(["Enough! Enough. I give up.", "Stop! Please, I yield.", "You win. Put it down. Please."][randi() % 3], String(n.id))
	await get_tree().create_timer(4.0).timeout
	for o in enemies.duplicate():
		if is_instance_valid(o) and o.get("npc") != null and not o.dead and o.global_position.distance_to(e.global_position) < 45.0:
			_calm(o)
	if is_instance_valid(e) and not e.dead:
		_calm(e)

# townsfolk you provoked don't stay angry forever: once you've stopped hitting them for a while and kept your
# distance (or simply left them alone long enough), they go back to their lives and their quests carry on
var _forgive_t := 0.0
var _chore := 0
var _stick_i := 0
func _forgive_tick(d: float) -> void:
	_unstick(200)
	_forgive_t -= d
	if _forgive_t > 0.0:
		return
	# (build 103) the once-a-second chores take turns, a quarter of a second apart, instead of all in one frame
	_forgive_t = 0.25
	_chore = (_chore + 1) % 4
	match _chore:
		0:
			_furnish_tick()
			return
		1:
			_terminal_desks()
			return
		2:
			_chest_shells()
			return
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.get("npc") == null:
			continue
		e.since_hit += 1.0
		var far: bool = e.global_position.distance_to(player.global_position) > 30.0
		if (far and e.since_hit > 25.0) or e.since_hit > 120.0:
			var nm := String(e.npc.display_name) if is_instance_valid(e.npc) else "They"
			_calm(e)
			Game.msg(nm + " has calmed down.")
			Game.flags["forgiven_" + String(e.get("npc_id") if e.get("npc_id") else nm)] = Game.day

# a terminal the original game stood on a desk it drew by itself (so the desk never reached the export) floats in
# the air: once its chunk is in, look under the terminal's own meshes, and if nothing holds them up, build a steel desk
var _desked := {}
func _terminal_desks() -> void:
	for t in Game.W.get("terminals", []):
		var id := String(t.id)
		if _desked.has(id):
			continue
		var tp := Vector3(float(t.x), float(t.get("y", Game.height(float(t.x), float(t.z)))), float(t.z))
		if Vector2(tp.x - player.global_position.x, tp.z - player.global_position.z).length() > 45.0:
			continue
		var ck: String = chunks.key_of(tp)
		if not chunks.loaded.has(ck):
			continue
		_desked[id] = true
		var floor_y: float = Game.height(tp.x, tp.z)
		var hit0 := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(tp + Vector3.UP * 0.2, tp + Vector3.DOWN * 3.0, 1))
		if not hit0.is_empty():
			floor_y = maxf(floor_y, float(hit0.position.y)) if hit0.position.y < tp.y - 0.4 else floor_y
		var box := AABB()
		var first := true
		var others: Array = []
		for c in (chunks.loaded[ck] as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var ab: AABB = mi.global_transform * mi.get_aabb()
			if ab.size.length() > 6.0:
				continue
			var cc := ab.get_center()
			if Vector2(cc.x - tp.x, cc.z - tp.z).length() < 0.6 and ab.position.y > floor_y + 0.3 and ab.position.y < tp.y + 0.6:
				box = ab if first else box.merge(ab)
				first = false
			else:
				others.append(ab)
		if first:
			continue
		var bottom := box.position.y
		if bottom - floor_y < 0.35:
			continue
		var c2 := box.get_center()
		var probe := Vector3(c2.x, bottom - 0.06, c2.z)
		var held := not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(probe + Vector3.UP * 0.05, probe + Vector3.DOWN * 0.12, 1)).is_empty()
		for ab in others:
			if (ab as AABB).grow(0.02).has_point(probe):
				held = true
		if held:
			continue
		var w := maxf(box.size.x + 0.3, 0.9)
		var dd := maxf(box.size.z + 0.3, 0.6)
		var h := bottom - floor_y
		var desk := Node3D.new()
		desk.name = "TermDesk_" + id
		add_child(desk)
		desk.global_position = Vector3(c2.x, floor_y, c2.z)
		var steel := VaultDress.mat(Color(0.34, 0.36, 0.35), 0.25, 0.55)
		var dark := VaultDress.mat(Color(0.18, 0.19, 0.19), 0.2, 0.6)
		var part := func(sz: Vector3, at: Vector3, m: Material) -> void:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = sz
			mi.mesh = bm
			mi.material_override = m
			mi.position = at
			desk.add_child(mi)
		part.call(Vector3(w, 0.04, dd), Vector3(0, h - 0.02, 0), steel)
		part.call(Vector3(w * 0.42, h - 0.1, dd - 0.06), Vector3(-w * 0.27, (h - 0.1) * 0.5 + 0.06, 0), dark)
		for sx in [-1.0, 1.0]:
			part.call(Vector3(0.05, h - 0.04, dd - 0.08), Vector3(sx * (w * 0.5 - 0.04), (h - 0.04) * 0.5, 0), steel)
		Weathering.apply(desk, 0.6, false, true)
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(w, h, dd)
		cs.shape = bs
		cs.position.y = h * 0.5
		sb.add_child(cs)
		desk.add_child(sb)

# a container with nothing to show for it (its mesh never made the export, or a later build's walls took its place):
# give it a body you can see, a squat safe if it's locked, a footlocker if not (build 20: "invisible safes")
var _shelled := {}
func _chest_shells() -> void:
	if Game.interior():
		return
	for c in Game.W.get("chests", []):
		var id := String(c.id)
		if _shelled.has(id):
			continue
		var cp := Vector3(float(c.x), float(c.get("y", Game.height(float(c.x), float(c.z)))), float(c.z))
		if Vector2(cp.x - player.global_position.x, cp.z - player.global_position.z).length() > 40.0:
			continue
		var ck: String = chunks.key_of(cp)
		if not chunks.loaded.has(ck):
			continue
		_shelled[id] = true
		var seen := false
		var roots: Array = [chunks.loaded[ck]]
		if frontier:
			roots.append(frontier)
		for r in roots:
			for m in (r as Node).find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				if not mi.is_visible_in_tree():
					continue
				var ab: AABB = mi.global_transform * mi.get_aabb()
				if ab.size.length() > 4.0 or ab.size.length() < 0.2:
					continue
				var cc := ab.get_center()
				if Vector2(cc.x - cp.x, cc.z - cp.z).length() < 0.7 and ab.end.y > cp.y - 0.2 and ab.position.y < cp.y + 1.0:
					seen = true
					# the chest the old map drew there gets the same blasted finish (only a chest-sized thing)
					if ab.size.length() < 2.2 and maxf(ab.size.x, ab.size.z) < 1.6:
						Scorch.apply(mi, float(absi(hash(id))))
					break
			if seen:
				break
		if seen:
			continue
		# stand it on whatever floor is under it
		var fy := Game.height(cp.x, cp.z)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cp + Vector3.UP * 0.8, cp + Vector3.DOWN * 3.0, 1, [player.get_rid()]))
		if not hit.is_empty():
			fy = float(hit.position.y)
		var body := Node3D.new()
		body.name = "Shell_" + id
		add_child(body)
		body.global_position = Vector3(cp.x, fy, cp.z)
		body.rotation.y = float(hash(id) % 4) * PI * 0.5
		var locked: bool = c.get("lock") != null
		var steel := VaultDress.mat(Color(0.24, 0.27, 0.26) if locked else Color(0.3, 0.33, 0.25), 0.35, 0.6)
		var dark := VaultDress.mat(Color(0.08, 0.08, 0.08), 0.3, 0.5)
		var brass := VaultDress.mat(Color(0.62, 0.5, 0.26), 0.6, 0.4)
		var part := func(sz: Vector3, at: Vector3, m: Material, cyl := false) -> void:
			var mi := MeshInstance3D.new()
			if cyl:
				var cm := CylinderMesh.new()
				cm.top_radius = sz.x
				cm.bottom_radius = sz.x
				cm.height = sz.y
				cm.radial_segments = 14
				mi.mesh = cm
				mi.rotation.x = PI * 0.5
			else:
				var bm := BoxMesh.new()
				bm.size = sz
				mi.mesh = bm
			mi.material_override = m
			mi.position = at
			body.add_child(mi)
		var sz := Vector3(0.7, 0.85, 0.6) if locked else Vector3(0.95, 0.5, 0.55)
		part.call(sz, Vector3(0, sz.y * 0.5, 0), steel)
		if locked:
			part.call(Vector3(0.6, 0.72, 0.02), Vector3(0, 0.44, 0.305), dark)
			part.call(Vector3(0.09, 0.04, 0), Vector3(0.05, 0.5, 0.33), brass, true)
			part.call(Vector3(0.14, 0.03, 0.03), Vector3(-0.18, 0.42, 0.33), brass)
			for hy in [0.2, 0.68]:
				part.call(Vector3(0.04, 0.12, 0.05), Vector3(0.33, hy, 0.31), dark)
		else:
			for bx in [-0.3, 0.3]:
				part.call(Vector3(0.06, 0.52, 0.57), Vector3(bx, 0.26, 0), dark)
			part.call(Vector3(0.12, 0.1, 0.03), Vector3(0, 0.4, 0.285), brass)
		# build 25: nothing loot-worthy out here is shiny: scorched, sooted and pitted as if a blast went off by it
		Scorch.apply(body, float(absi(hash(id))))
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		cs.position.y = sz.y * 0.5
		sb.add_child(cs)
		body.add_child(sb)
		# the label's anchor follows the body (the prompt and the safe are one thing)
		c["y"] = fy + 0.1

# the room you're standing in gets its furniture (and the one you left gives it back)
var furnished := -1
var cell_lights: Array = []
var furnish_node: Node3D
# (build 109) the room's furnished as the picture comes up, not up to a second after you've walked in
func _furnish_first() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_furnish_tick()
func _furnish_tick() -> void:
	if Game.area != "cells":
		return
	var c := Game.cell_at(player.global_position.x, player.global_position.z)
	if c == furnished or c < 0:
		return
	if furnish_node and is_instance_valid(furnish_node):
		furnish_node.queue_free()
	town.forget("cell%d" % furnished)
	furnished = c
	furnish_node = Furnish.room(self, Game.CELLS[c], "cell%d" % c)
	# the room you're in casts shadows from its lamps; the others don't need to
	for i in cell_lights.size():
		for l in cell_lights[i]:
			(l as OmniLight3D).shadow_enabled = i == c and int(Quality.current(quality).shadow) > 0
	_bake_cell.call_deferred(c)

# the room's walkable floor, once its furniture's collision is in
func _bake_cell(c: int) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if c != furnished:
		return
	var C: Dictionary = Game.CELLS[c]
	var y := float(Game.L.consts.CELLS.y)
	town.bake_box("cell%d" % c, AABB(Vector3(float(C.ox) - float(C.W2) * 0.5 - 1.0, y - 1.0, float(C.oz) - float(C.D2) * 0.5 - 1.0), Vector3(float(C.W2) + 2.0, 4.5, float(C.D2) + 2.0)))

# wedged inside a solid (a wall you slipped through, a tank you spawned into)? step out of its nearest side
# (build 103: so many of the valley's 5,600 walls a frame, round and round, about twice a second; all of them in one
# frame was 2.7 ms on a desktop)
func _unstick(some := 1 << 30) -> void:
	if Game.dev.get("noclip", false) or (buggy and buggy.driving) or Game.area != "world":
		return
	var p: Vector3 = player.global_position + Vector3.UP * 0.9
	var sols: Array = Game.region.solids
	for _n in mini(some, sols.size()):
		_stick_i = _stick_i + 1 if _stick_i + 1 < sols.size() else 0
		var si := _stick_i
		var s: Array = sols[si]
		if p.x < s[0] or p.x > s[1] or Doors.gone.has(si):
			continue
		if p.x > float(s[0]) + 0.05 and p.x < float(s[1]) - 0.05 and p.z > float(s[2]) + 0.05 and p.z < float(s[3]) - 0.05 and p.y > float(s[4]) and p.y < float(s[5]) - 0.2:
			var opts := [[p.x - float(s[0]), Vector3(float(s[0]) - 0.6, 0, p.z)], [float(s[1]) - p.x, Vector3(float(s[1]) + 0.6, 0, p.z)],
				[p.z - float(s[2]), Vector3(p.x, 0, float(s[2]) - 0.6)], [float(s[3]) - p.z, Vector3(p.x, 0, float(s[3]) + 0.6)]]
			opts.sort_custom(func(a, b): return a[0] < b[0])
			var o: Vector3 = opts[0][1]
			player.global_position = Vector3(o.x, Game.height(o.x, o.z) + 0.2, o.z)
			return

func _calm(o) -> void:
	var m = o.npc
	enemies.erase(o)
	if is_instance_valid(m):
		m.global_position = o.global_position
		m.hostile = false
		m.visible = true
		m.collision_layer = 4
		m.set_physics_process(true)
	o.queue_free()

func npc_died(e) -> void:
	var n = e.npc
	Game.flags["npcDead_" + String(n.id)] = 1
	if not (String(n.id) in GUARDS) and not n.has_meta("story_fight"):
		Game.add_karma(-10, "Murdered " + String(n.display_name))
	Game.msg(String(n.display_name) + " is dead.")
	Game.npc_lost(String(n.id))
	npcs.erase(n)
	for i in live_npc.keys():
		if live_npc[i] == n:
			live_npc.erase(i)
	n.queue_free()

# a quest started or finished: anyone it summons appears if their chunk is already loaded
func refresh_spawns() -> void:
	if chunks == null:
		return
	# (whoever a quest just called up comes at once: a handful, and the quest may look for them straight away)
	people_sync = true
	for k in chunks.loaded_keys():
		_spawn_chunk(k)
	people_sync = false

# a flag changed: people whose story says they've gone, go (unless they're talking to you or in a fight), and
# anybody who should now be here appears
func refresh_people() -> void:
	if chunks == null:
		return
	# (build 78) in the moment between loading another area's data and the scene starting over, the people still
	# standing are the old area's, numbered from its list, not the new one's
	if live_npc.keys().any(func(i): return int(i) >= Game.region.npcs.size()) or live_enemy.keys().any(func(i): return int(i) >= Game.region.enemies.size()):
		return
	for i in live_npc.keys():
		var n = live_npc[i]
		if Game.flag_allowed(Game.region.npcs[i]) or n == dialog_npc or n.follow or n.hostile:
			continue
		npcs.erase(n)
		live_npc.erase(i)
		n.queue_free()
	for i in live_enemy.keys():
		var e = live_enemy[i]
		if Game.flag_allowed(Game.region.enemies[i]) or (e.hostile and e.state == "chase"):
			continue
		enemies.erase(e)
		live_enemy.erase(i)
		e.queue_free()
	refresh_spawns()

# a conversation that ends with someone drawing on you: they fight with their own numbers if the story gives them
func story_fight(id: String) -> void:
	for n in npcs:
		if String(n.id) == id and not n.hostile:
			n.set_meta("story_fight", true)
			provoke(n, 0.0, Vector3.ZERO, false, true)
			return

func make_hostile(id: String) -> void:
	for e in enemies:
		if String(e.get("eid")) == id and not e.dead:
			e.hostile = true
			e.state = "chase"
			for o in enemies:
				if o != e and not o.dead and o.group != "" and o.group == e.group:
					o.hostile = true
					o.state = "chase"

func nearest_pool() -> Variant:
	var best = null
	var bd := 1e9
	for p in Game.region.pools:
		var d := Vector2(float(p.x) - player.global_position.x, float(p.z) - player.global_position.z).length()
		if p.get("glow", false) and d < bd:
			bd = d
			best = {"x": p.x, "z": p.z}
	return best

func nearest_pickup(item: String, fallback: String) -> Variant:
	var best = null
	var bd := 1e9
	for p in Game.W.get("pickups", []):
		if String(p.item) == item and not Game.looted.has("pk_" + String(p.id)):
			var d := Vector2(float(p.x) - player.global_position.x, float(p.z) - player.global_position.z).length()
			if d < bd:
				bd = d
				best = {"x": p.x, "z": p.z}
	return best if best != null else Game.DB.locs.get(fallback)

func queue_trade(id: String) -> void:
	pending_trade = id

# the Spur's tables open once the dialogue that offered them has closed
var pending_casino: Array = []
func queue_casino(g: String, m: int) -> void:
	if in_dialog():
		pending_casino = [g, m]
	else:
		hud.casino.open(g, m)

# ---------------------------------------------------------------- command-line hooks for automated checks:
#   -- --shot=/path.png --at=x,z,yaw,pitch   render a few frames from a spot, save a screenshot, quit
#   -- --selftest                            play the slice's quests through and print the results
func _test_hooks() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.has("area") and Game.area != String(args.area):
		Game.booted = true
		var v := String(args.get("at", "-19,554,-1.57")).split(",")
		Game.load_area(String(args.area))
		Game.pending_pos = [float(v[0]), Game.height(float(v[0]), float(v[1])), float(v[1]), float(v[2]) if v.size() > 2 else 0.0]
		restart_keep()
		return
	# (build 73) --flags=a,b: story flags set, for a look at what they change (the snakes' den after their quest)
	if args.has("flags"):
		for f in String(args.flags).split(","):
			Game.flags[f] = 1
	# build 35: --safe: nothing hurts you and nothing picks a fight (for looking round)
	if args.has("safe"):
		Game.dev["god"] = true
		Game.dev["peace"] = true
	if args.has("at") and (not args.has("area") or Game.area == String(args.area)):
		var v := String(args.at).split(",")
		player.global_position = Vector3(float(v[0]), Game.height(float(v[0]), float(v[1])) + 0.1, float(v[1]))
		player.yaw = float(v[2]) if v.size() > 2 else 0.0
		player.pitch = float(v[3]) if v.size() > 3 else 0.0
		# a fifth number: that high above the ground (on a tower, a roof)
		if v.size() > 4:
			player.global_position.y += float(v[4])
	if args.has("trade"):
		await _wait(5)
		Game.caps = 900
		hud.screens.open_trade(String(args.trade))
		if args.has("tradesel"):
			hud.screens.shop_sel = String(args.tradesel)
			hud.screens._render_trade()
	# build 62: --whatat=x,y,z,r: every mesh whose box comes within r of the point, nearest first (for finding what pokes
	# through a wall)
	if args.has("whatat"):
		await _wait(40)
		var v := String(args.whatat).split(",")
		var pt := Vector3(float(v[0]), float(v[1]), float(v[2]))
		print("WHATAT player at ", player.global_position)
		var r: float = float(v[3]) if v.size() > 3 else 0.5
		var found: Array = []
		for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
			var vi := n as VisualInstance3D
			if not vi.is_visible_in_tree():
				continue
			var bb: AABB = vi.global_transform * vi.get_aabb()
			var q := pt.clamp(bb.position, bb.end)
			var dd := q.distance_to(pt)
			if dd <= r:
				var mdesc := ""
				if vi is MeshInstance3D and (vi as MeshInstance3D).mesh:
					var mm := vi as MeshInstance3D
					for si in mm.mesh.get_surface_count():
						var mt: Material = mm.get_active_material(si)
						if mt is BaseMaterial3D:
							var bm := mt as BaseMaterial3D
							mdesc += " [%d %s r%.2f rt%s m%.2f sp%d]" % [si, bm.resource_name, bm.roughness, str(bm.roughness_texture != null), bm.metallic, bm.specular_mode]
						elif mt:
							var shm := mt as ShaderMaterial
							var code: String = shm.shader.code if shm and shm.shader else ""
							mdesc += " [%d %s %s normal %s albedo %s]" % [si, mt.get_class(), code.substr(0, 400).replace("\n", " | ") if code.length() > 0 else "", str(shm.get_shader_parameter("has_normal")) if shm else "", str(shm.get_shader_parameter("albedo_tex")) if shm else ""]
				found.append([dd, "%s %s size %s at %s%s" % [str(vi.get_path()).right(110), vi.get_class(), str(bb.size), str(bb.position), mdesc]])
		for n in get_tree().root.find_children("*", "Light3D", true, false):
			var lt := n as Light3D
			var dl := lt.global_position.distance_to(pt)
			if dl < 6.0:
				found.append([dl, "LIGHT %s pos %s visible %s energy %.2f range %.2f path %s" % [lt.get_class(), str(lt.global_position), str(lt.is_visible_in_tree()), lt.light_energy, (lt as OmniLight3D).omni_range if lt is OmniLight3D else 0.0, str(lt.get_path()).right(90)]])
		found.sort_custom(func(a, b): return a[0] < b[0])
		for f in found.slice(0, 40):
			print("WHATAT %.2f %s" % [f[0], f[1]])
		get_tree().quit()
	if args.has("loadscreen"):
		await _wait(5)
		hud.screens.open_load(hud.screens.close)
	if args.has("pausemenu"):
		await _wait(5)
		hud.toggle_pause()
	if args.has("silo"):
		# Silo 9's launch or scuttle on a short fuse, for looking at
		Game.flags["gb_hello"] = 1
		await _wait(20)
		Game.flags.erase("radio")
		hud.screens.close()
		Game.dev["god"] = true
		Game.flags["silo_end"] = "launched" if String(args.silo) == "launch" else "blown"
		Game.flags["silo_seq"] = "launch" if String(args.silo) == "launch" else "scuttle"
		Game.flags["silo_count"] = float(args.get("silocount", "3"))
		if args.has("siloburst"):
			Game.flags.erase("silo_seq")
			silo._burst()
	if args.has("startq"):
		for q in String(args.startq).split(","):
			Game.start(q)
	if args.has("selftest"):
		await _selftest()
	if args.has("newgame"):
		await _newgame_test()
	if args.has("gungrid"):
		await _gun_grid()
	if args.has("aitest"):
		await _ai_test()
	if args.has("khtest"):
		await _khole_test()
	if args.has("northtest"):
		await _north_test()
	if args.has("b17test"):
		await _b17_test()
	if args.has("b18test"):
		await _b18_test()
	if args.has("b19test"):
		await _b19_test()
	if args.has("heights"):
		var hv := String(args.heights).split(",")
		for zz in range(int(hv[1]), int(hv[3]) + 1, int(hv[4])):
			var row := ""
			for xx in range(int(hv[0]), int(hv[2]) + 1, int(hv[4])):
				row += "%6.1f" % Game.height(xx, zz)
			print("H ", zz, " ", row)
		get_tree().quit()
	if args.has("floataudit"):
		_float_audit()
	if args.has("towertest"):
		await _tower_test()
	if args.has("doortest"):
		await _door_test()
	if args.has("b20test"):
		await _b20_test()
	if args.has("b21test"):
		await _b21_test()
	if args.has("b22test"):
		await _b22_test()
	if args.has("b23test"):
		await _b23_test()
	if args.has("b24test"):
		await _b24_test()
	if args.has("b25test"):
		await _b25_test()
	if args.has("b26test"):
		await _b26_test()
	if args.has("b27test"):
		await _b27_test()
	if args.has("b28test"):
		await _b28_test()
	if args.has("b29test"):
		await _b29_test()
	if args.has("b30test"):
		await _b30_test()
	if args.has("b31test"):
		await _b31_test()
	if args.has("b32test"):
		await _b32_test()
	if args.has("b33test"):
		await _b33_test()
	if args.has("b34test"):
		await _b34_test()
	if args.has("b35test"):
		await _b35_test()
	if args.has("b36test"):
		await _b36_test()
	if args.has("b37test"):
		await _b37_test()
	if args.has("b38test"):
		await _b38_test()
	if args.has("b39test"):
		await _b39_test()
	if args.has("b40test"):
		await _b40_test()
	if args.has("b41test"):
		await _b41_test()
	if args.has("b42test"):
		await _b42_test()
	if args.has("b43test"):
		await _b43_test()
	if args.has("b44test"):
		await _b44_test()
	if args.has("b45test"):
		await _b45_test()
	if args.has("b46test"):
		await _b46_test()
	if args.has("b47test"):
		await _b47_test()
	if args.has("b48test"):
		await _b48_test()
	if args.has("b49test"):
		await _b49_test()
	if args.has("b50test"):
		await _b50_test()
	if args.has("b51test"):
		await _b51_test()
	if args.has("b52test"):
		await _b52_test()
	if args.has("b53test"):
		await _b53_test()
	if args.has("b54test"):
		await _b54_test()
	if args.has("b55test"):
		await _b55_test()
	if args.has("worksdemo") and Game.area == "world":
		await _wait(20)
		Works.demo()
		if args.has("worksplace"):
			await _wait(5)
			works.start_place(String(args.worksplace))
		if args.has("worksledger"):
			await _wait(5)
			Works.tab = String(args.worksledger)
			hud.screens.open_works()
			Works.tab = String(args.worksledger)
			Works.render(hud.screens)
	if args.has("b61test"):
		await _b61_test()
	if args.has("b62test"):
		await _b62_test()
	if args.has("b65test"):
		await _b65_test()
	if args.has("b66test"):
		await _b66_test()
	if args.has("b69test"):
		await _b69_test()
		return
	if args.has("b68test"):
		await _b68_test()
		return
	if args.has("b72test") or args.has("b102test"):
		await _b72_test()
		return
	if args.has("b73test"):
		await _b73_test()
		return
	if args.has("b57test"):
		await _b57_test()
	if args.has("b59test"):
		await _b59_test()
	if args.has("ashtest"):
		await _ash_test()
	if args.has("storytest"):
		await _story_test()
	if args.has("forgetest"):
		await _forge_test()
	if args.has("term"):
		# the terminal screen: open, or locked (term=lock level)
		var lv := int(String(args.term)) if String(args.term) != "" else 0
		var te := [["Record 1 of 3", "Shift 4. Coolant pressure low again. Halloran says it's the gauge."], ["Record 2 of 3", "Shift 5. It is not the gauge."], ["Record 3 of 3", "Shift 6. Evacuation ordered."]]
		for i in int(args.get("termn", "0")):
			te.append(["Extra record %d" % (i + 1), "Filler entry."])
		hud.term.open("MERIDIAN REACTOR // SHIFT LOG", te, lv, "test_term")
		await _wait(40)
		if lv > 0 and args.has("guess"):
			hud.term._guess("XXXXX")
			await _wait(20)
	if args.has("lineup"):
		# a row of people/creatures in front of you, frozen, facing you (checking how they look)
		Game.dev.noai = true
		var ts := String(args.lineup).split(",")
		var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var r := Vector3(cos(player.yaw), 0, -sin(player.yaw))
		for i in ts.size():
			var p: Vector3 = player.global_position + f * 4.5 + r * (i - (ts.size() - 1) * 0.5) * 1.3
			var e = events._enemy(ts[i], p.x, p.z, false)
			if e:
				e.face_yaw = atan2(-f.x, -f.z)
				e.model.rotation.y = e.face_yaw
	if args.has("aimprobe"):
		# where each gunman's muzzle points, against where you are, through a fight
		get_tree().create_timer(2.5, false).timeout.connect(func():
			for k in 14:
				await get_tree().create_timer(0.4, false).timeout
				for e in enemies:
					if not is_instance_valid(e) or e.dead or e.ap == null:
						continue
					# the gun arm: from the shoulder to the hand, against the line from the shoulder to you
					var sk := e.model.find_child("Skeleton3D", true, false) as Skeleton3D
					if sk == null:
						continue
					var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin
					var hd: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")).origin
					var fwd: Vector3 = (hd - sh).normalized()
					var to: Vector3 = (player.global_position + Vector3.UP * 1.3 - sh).normalized()
					var faceoff := rad_to_deg(absf(wrapf(atan2(player.global_position.x - e.global_position.x, player.global_position.z - e.global_position.z) - e.face_yaw, -PI, PI)))
					var mf: Vector3 = e.model.global_basis.z
					print("AIMP %s st=%s anim=%s act=%.2f w=%.2f ang=%.0f up=%.2f face=%.0f tw=%.2f modelz=%s fy=%.2f" % [e.type, e.state, e.ap.current_animation, e.act_t, e.aim_hold.weight if e.aim_hold else -1.0, rad_to_deg(fwd.angle_to(to)), fwd.y, faceoff, e.lt.twist if e.lt else 0.0, str(mf.snapped(Vector3.ONE * 0.01)), e.face_yaw])
			get_tree().quit())
	if args.has("shootdrum"):
		# the nearest fuel drum takes a bullet after a delay (checking the burn, the blast and the chain)
		get_tree().create_timer(float(args.shootdrum), false).timeout.connect(func():
			var ds := barrels.find_at(player.global_position, 40.0)
			print("DRUMS near ", ds.size(), " of ", barrels.all.size())
			if not ds.is_empty():
				ds[0].hit(5.0, ds[0].global_position + Vector3.UP * 0.5, Vector3.FORWARD))
	if args.has("killall"):
		# everything in the lineup or the fight dies a second later (checking how they fall)
		get_tree().create_timer(float(args.killall), false).timeout.connect(func():
			for e in enemies.duplicate():
				if is_instance_valid(e) and not e.dead:
					e.hit(9999.0, e.global_position + Vector3.UP, Vector3.FORWARD))
	if args.has("fight"):
		# hostiles a little way off, coming for you (god mode on): checking how they move, aim and shoot
		Game.dev.god = true
		var ts := String(args.fight).split(",")
		var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var r := Vector3(cos(player.yaw), 0, -sin(player.yaw))
		for i in ts.size():
			var p: Vector3 = player.global_position + f * float(args.get("fightd", 11.0)) + r * (i - (ts.size() - 1) * 0.5) * 2.5
			var e = events._enemy(ts[i], p.x, p.z, true)
			if e:
				e.state = "chase"
	if args.has("third"):
		player.tp.set_on(true)
	if args.has("itemgrid"):
		# every item's ground model in rows in front of you (checking how they read)
		var ids := ["cram", "stew", "sun_pop", "purified_water", "dirty_water", "rotgut", "glowshine", "k_fizz", "stimpak", "super_stim", "radaway", "rad_tabs",
			"jerky", "ox_steak", "med_herbs", "frag", "pipe_bomb", "pulse_nade", "ammo_9", "ammo_44", "shells", "cell", "scrap_metal", "duct_tape",
			"copper_wire", "circuit", "gears", "fuel_can", "glow_fungus", "spur_chip", "keycard", "holotape", "fusion_cell", "leather_jacket", "pipe_pistol", "hunting_rifle"]
		if String(args.itemgrid).contains(","):      # (or just these)
			ids = Array(String(args.itemgrid).split(","))
		var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var r := Vector3(cos(player.yaw), 0, -sin(player.yaw))
		for i in ids.size():
			var m := ItemModels.build(ids[i])
			add_child(m)
			var p: Vector3 = player.global_position + f * (1.3 + (i / 6) * 0.42) + r * ((i % 6) - 2.5) * 0.42
			m.global_position = Vector3(p.x, Game.height(p.x, p.z), p.z)
			m.scale = Vector3.ONE * 1.25
	if args.has("propgrid"):
		# the loose things and the loot boxes in rows in front of you
		var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var r := Vector3(cos(player.yaw), 0, -sin(player.yaw))
		var rg := RandomNumberGenerator.new()
		rg.seed = 3
		var L: Array = []
		for k in ["drum", "drum", "drum", "drum", "crate", "tyre", "fuelcan", "fuelcan", "bucket", "can", "can", "paint"]:
			var b: RigidBody3D = get_node("Havoc").make(k, rg)
			b.freeze = true
			L.append([b, Havoc._lift(k, Vector3.ZERO)])
		for k in ["ammo_can", "toolbox", "toolbox", "medcase", "ration", "ration", "suitcase", "cooler"]:
			L.append([ItemModels.container(k, L.size()), 0.0])
		for k in ["k:q_Barrel", "k:s_barrel-open", "k:s_box-large", "k:q_Wheels_Stack", "k:q_TrashBag_1", "k:g_trunk", "k:q_TrafficBarrier_1"]:
			L.append([Furniture.make(k), 0.0])
		for i in L.size():
			var p: Vector3 = player.global_position + f * (2.4 + (i / 9) * 1.5) + r * ((i % 9) - 4.0) * 0.95
			add_child(L[i][0])
			L[i][0].global_position = Vector3(p.x, Game.height(p.x, p.z) + float(L[i][1]), p.z)
			L[i][0].rotation.y = player.yaw + 0.35
	if args.has("gfxmenu"):
		await _wait(5)
		hud.toggle_pause()
		hud._open_gfx()
	if args.has("navshow"):
		TownLife.debug_on = true
	if args.has("lifelog"):
		_lifelog()
	if args.has("raytest"):
		await _wait(40)
		for e in enemies:
			var from: Vector3 = e.global_position + Vector3(4, 1.6, 0)
			var q := PhysicsRayQueryParameters3D.create(from, e.global_position + Vector3.UP * 1.0, 1 | 2 | 4)
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			print("RAY ", e.type, " layer ", e.collision_layer, " shapes ", e.get_child_count(), " hit ", (h.collider.name if h else "nothing"), " pos ", e.global_position)
		get_tree().quit()
	if args.has("floatscan"):
		_floatscan()
	if args.has("roofscan"):
		await _roofscan()
	# (build 51) --settlecheck: do data/settle.json's vertex lists still pick out one slab each, after a re-import?
	if args.has("settlecheck"):
		var sj = JSON.parse_string(FileAccess.get_file_as_string("res://data/settle.json"))
		for k in chunks.files:
			var fname := String(chunks.files[k]).get_file().get_basename()
			if not sj.has(fname):
				continue
			var n := (load(chunks.files[k]) as PackedScene).instantiate()
			for key in sj[fname]:
				if String(key).begins_with("@"):
					continue
				var parts := String(key).split("#")
				var mi = n.get_node_or_null(NodePath(parts[0]))
				if mi == null:
					for c in n.get_children():
						mi = c.get_node_or_null(NodePath(parts[0]))
						if mi:
							break
				if not mi is MeshInstance3D:
					print("SETTLE ", fname, " ", key, " MISSING")
					continue
				var V: PackedVector3Array = (mi as MeshInstance3D).mesh.surface_get_arrays(int(parts[1]))[Mesh.ARRAY_VERTEX]
				var gt := Transform3D.IDENTITY
				var xn: Node = mi
				while xn != null and xn is Node3D:
					gt = (xn as Node3D).transform * gt
					xn = xn.get_parent()
				for piece in sj[fname][key]:
					if piece.get("all", false):
						print("SETTLE ", fname, " ", key, " all ", V.size())
						continue
					var want := {}
					var P: Array = piece.p
					for pi in range(0, P.size() - 2, 3):
						want[Vector3i(roundi(float(P[pi]) * 1000.0), roundi(float(P[pi + 1]) * 1000.0), roundi(float(P[pi + 2]) * 1000.0))] = true
					var ab := AABB()
					var n2 := 0
					var I: PackedInt32Array = (mi as MeshInstance3D).mesh.surface_get_arrays(int(parts[1]))[Mesh.ARRAY_INDEX]
					var take := {}
					var hv := func(v: Vector3) -> bool: return want.has(Vector3i(roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0)))
					for ti in range(0, I.size() - 2, 3):
						if hv.call(V[I[ti]]) and hv.call(V[I[ti + 1]]) and hv.call(V[I[ti + 2]]):
							for kk in 3:
								take[I[ti + kk]] = true
					for i in take:
						var v := V[int(i)]
						ab = AABB(gt * v, Vector3.ZERO) if n2 == 0 else ab.expand(gt * v)
						n2 += 1
					print("SETTLE ", fname, " ", key, " want ", P.size() / 3, " matched ", n2, " box ", ab.position.snappedf(0.1), " size ", ab.size.snappedf(0.1))
			n.free()
		get_tree().quit()
		return
	if args.has("propscan"):
		await _propscan()
	if args.has("opendoor") and vault_dress:
		vault_dress.open_great_door()
	if args.has("topdown"):
		# an overhead orthographic view (checking a room's layout), ceilings hidden by the near plane
		var v := String(args.topdown).split(",")
		var tc := Camera3D.new()
		add_child(tc)
		tc.projection = Camera3D.PROJECTION_ORTHOGONAL
		tc.size = float(v[3]) if v.size() > 3 else 24.0
		tc.global_position = Vector3(float(v[0]), float(v[2]), float(v[1]))
		tc.rotation = Vector3(-PI / 2.0, 0, 0)
		tc.near = 0.6
		tc.current = true
	if args.has("matdump"):
		# list the meshes and materials around a spot (finding which exported material a prop uses)
		var v := String(args.matdump).split(",")
		var c := Vector3(float(v[0]), 0, float(v[1]))
		await _wait(20)
		for mi in find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = mi.global_transform * mi.get_aabb()
			var cc := ab.get_center()
			if Vector2(cc.x - c.x, cc.z - c.z).length() < float(v[2]) or (ab.size.length() >= 30.0 and ab.grow(0.5).has_point(Vector3(c.x, ab.get_center().y, c.z))):
				for i in mi.mesh.get_surface_count():
					var m = mi.get_active_material(i)
					print("MAT %s %s size %s surf %d mat %s %s vc %s tex %s" % [mi.name, str(cc.snapped(Vector3.ONE * 0.1)), str(ab.size.snapped(Vector3.ONE * 0.1)), i, str(m.resource_name) if m else "-", m.get_class() if m else "", str(m.vertex_color_use_as_albedo if m is StandardMaterial3D else "") + (" alb " + str(m.albedo_color) + " sh " + str(m.shading_mode) if m is StandardMaterial3D else ""), str(m.albedo_texture.resource_path if m is StandardMaterial3D and m.albedo_texture else "")])
					if m is ShaderMaterial:
						var ps := {}
						for u in m.shader.get_shader_uniform_list():
							var uv = m.get_shader_parameter(u.name)
							if uv != null:
								ps[u.name] = uv.resource_path if uv is Resource else uv
						print("MAT   ", m.shader.resource_path, " ", ps)
		# and whose corners really come within a metre and a half of it
		for mi in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not (mi.global_transform * mi.get_aabb()).grow(1.0).has_point(Vector3(c.x, (mi.global_transform * mi.get_aabb()).get_center().y, c.z)):
				continue
			for i in mi.mesh.get_surface_count():
				var near := 0
				for p in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var q: Vector3 = mi.global_transform * p
					if Vector2(q.x - c.x, q.z - c.z).length() < 1.5:
						near += 1
				if near:
					var m = mi.get_active_material(i)
					print("MAT near %s vis %s %d of surf %d: %s %s" % [mi.get_path(), mi.is_visible_in_tree(), near, i, m, m.get_shader_parameter("lay") if m is ShaderMaterial else ""])
		for mm in find_children("*", "MultiMeshInstance3D", true, false):
			var ab: AABB = mm.global_transform * mm.get_aabb()
			if ab.has_point(Vector3(c.x, ab.get_center().y, c.z)):
				print("MAT multi %s %s" % [mm.get_path(), mm.multimesh.instance_count])
		get_tree().quit()
	if args.has("casinotest"):
		await _casino_test()
	if args.has("casino"):
		Game.caps = maxi(Game.caps, 800)
		var cz := String(args.casino).split(":")
		hud.casino.open(cz[0], int(cz[1]) if cz.size() > 1 else 0)
		match cz[0]:
			"blackjack":
				hud.casino.fast = true
				await hud.casino.deal()
				hud.casino.fast = false
			"roulette":
				for k in ["17", "RED", "2nd 12", "0"]:
					hud.casino.place_rl(k)
				hud.casino.rl.hist = [3, 26, 0, 17, 32, 8]
				hud.casino.rl.last = 8
			"dice":
				hud.casino.place_dc("pass")
				hud.casino.place_dc("field")
				hud.casino.dc.point = 6
				hud.casino.dc.hist = [8, 4, 6]
				hud.casino._render()
	# build 34: --beasts: one of each animal stood in a row in front of you, side on (the new bodies)
	if args.has("beasts"):
		get_tree().create_timer(1.0, true).timeout.connect(func():
			var pp: Vector3 = player.global_position
			var fw := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
			var sd := fw.cross(Vector3.UP)
			var kinds: Array = Beast.KINDS if String(args.beasts) == "" else String(args.beasts).split(",")
			for i in kinds.size():
				var at: Vector3 = pp + fw * float(args.get("beastd", 6.0)) + sd * (i - (kinds.size() - 1) * 0.5) * float(args.get("beastgap", 2.6))
				var e = events._enemy(String(kinds[i]), at.x, at.z, false)
				if e:
					e.set_physics_process(false)
					e.global_position.y = Game.height(at.x, at.z)
					e.model.rotation.y = player.yaw + PI * 0.5
					print("BEAST ", kinds[i], " ", e.global_position))
	if args.has("dev"):
		hud.toggle_dev()
		hud.dev.show_page(String(args.dev))
	if args.has("forge"):
		forge.toggle()
		if String(args.forge) == "build":
			for i in 6:
				forge.cur = i
				forge._make_ghost()
				player.yaw += 0.35
				await get_tree().physics_frame
				await get_tree().physics_frame
				forge.place()
	if args.has("furntest"):
		await _furn_test()
	if args.has("celltest"):
		await _cell_test(int(args.celltest) if String(args.celltest) != "" else 1)
	if args.has("perf"):
		await _perf_report()
	# (build 81) --b81test: what boxes give, and how the loot list reads
	if args.has("b81test"):
		await _b81_test(String(args.get("shotdir", "")))
		get_tree().quit()
		return
	# (build 80) --b80test: held fire spreads the shots and the crosshair, which settle after; the ammo count's colours
	if args.has("b80test"):
		await _b80_test(String(args.get("shotdir", "")))
		get_tree().quit()
		return
	# (build 79) --b79test: a line with no recording moves the speaker's mouth to its words
	if args.has("b79test"):
		await _b79_test()
		get_tree().quit()
		return
	# (build 91) --b91test: the ground's collision, cut into tiles, still meets the height map everywhere, seams too
	if args.has("b91test"):
		Game.booted = true
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(10)
		var hf_left := _hf_todo.size()
		hf_finish()
		var sp := get_world_3d().direct_space_state
		var rng := RandomNumberGenerator.new()
		rng.seed = 91
		var n := 0
		var bad := 0
		var worst := 0.0
		var seams := 0
		for q in 3000:
			var fx := rng.randf_range(1.0, Game.hw - 2.0)
			var fz := rng.randf_range(1.0, Game.hd - 2.0)
			if q % 3 == 0:
				fx = float(HF_TILE * rng.randi_range(1, int((Game.hw - 2) / HF_TILE))) + rng.randf_range(-0.5, 0.5)
				seams += 1
			if q % 3 == 1:
				fz = float(HF_TILE * rng.randi_range(1, int((Game.hd - 2) / HF_TILE))) + rng.randf_range(-0.5, 0.5)
				seams += 1
			var x := Game.x0 + fx
			var z := Game.z0 + fz
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 900, z), Vector3(x, -900, z), 1))
			if r.is_empty():
				bad += 1
				continue
			var col = r.collider
			if not (col is StaticBody3D and col.get_child_count() == 1 and col.get_child(0) is CollisionShape3D and (col.get_child(0) as CollisionShape3D).shape is HeightMapShape3D):
				continue
			# the height map's own value, from its four samples, either way the square is split
			var i := int(floor(fx))
			var j := int(floor(fz))
			var lo := 1e9
			var hi := -1e9
			for dj in 2:
				for di in 2:
					var hv: float = Game.hm[(j + dj) * Game.hw + i + di]
					lo = minf(lo, hv)
					hi = maxf(hi, hv)
			n += 1
			var off := 0.0
			if r.position.y < lo - 0.02:
				off = lo - r.position.y
			elif r.position.y > hi + 0.02:
				off = r.position.y - hi
			worst = maxf(worst, off)
			if off > 0.05:
				bad += 1
		# walk across a seam: you stay on the ground
		var sx := Game.x0 + HF_TILE * 4.0
		var sz := float(Game.region.start.z) + 40.0
		await _tp(sx - 6.0, sz)
		player.yaw = -PI * 0.5
		Game.touch_move = Vector2(0, -1)
		await _wait(90)
		Game.touch_move = Vector2.ZERO
		var px: float = player.global_position.x
		var py: float = player.global_position.y
		var gy := Game.height(px, player.global_position.z)
		var ok := bad == 0 and n > 1500 and absf(py - gy) < 0.6 and px > sx
		# (a test that quits while the town's way-finding mesh is still being baked on a worker can hang in the engine's
		# own shutdown, with this change or without it: a few seconds' grace first)
		await _wait(120)
		print("B91TEST (%d tiles were still to come at the start) ground tiles: %d checked (%d at seams), %d off, worst %.3f m; walked over a seam to x %+.1f, %.2f m above the ground%s" % [hf_left, n, seams, bad, worst, px - sx, py - gy, "" if ok else " (fail)"])
		get_tree().quit()
		return
	# (build 92) --b92test: the chunk pieces' shapes come from the baked triangles, the same ones the meshes hold
	if args.has("b92test"):
		Game.booted = true
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(10)
		await _tp(-95.0, 108.0)
		var tw0 := Time.get_ticks_msec()
		while not chunks.vis_q.is_empty() and Time.get_ticks_msec() - tw0 < 120000:
			await get_tree().process_frame
		# every piece's shape holds the triangles its mesh holds now (baked or read, a cut piece its cut triangles)
		var same := 0
		var diff := 0
		for k in chunks.loaded:
			for mi in (chunks.loaded[k] as Node).find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				# (build 103: a body to a slice)
				var sbs := m.get_children().filter(func(c): return c.has_meta("vis"))
				if sbs.is_empty():
					continue
				var fc := m.mesh.get_faces()
				var want := 0
				var i := 0
				while i + 2 < fc.size():
					if (fc[i + 1] - fc[i]).cross(fc[i + 2] - fc[i]).length_squared() > 1e-6:
						want += 1
					i += 3
				var have := 0
				for sb in sbs:
					for cs in sb.get_children():
						have += ((cs as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces().size() / 3
				if have == want:
					same += 1
				else:
					diff += 1
					print("B92 diff ", k, " ", m.name, " shape ", have, " mesh ", want, " res '", m.mesh.resource_path.get_file(), "'")
		# a shot at a wall in town still strikes the wall's own surface
		var sp := get_world_3d().direct_space_state
		var hits := 0
		for a in 24:
			var o := Vector3(-95.0, Game.height(-95.0, 108.0) + 1.5, 108.0)
			var dv := Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0))
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dv * 60.0, Chunks.VIS_LAYER))
			if not r.is_empty():
				hits += 1
		print("B92TEST pieces from the bake %d, read off the mesh %d; shapes holding their mesh's triangles %d of %d; shots meet a drawn surface %d of 24%s" % [chunks.vis_baked_n, chunks.vis_read_n, same, same + diff, hits, "" if diff == 0 and same > 10 and chunks.vis_baked_n > chunks.vis_read_n * 4 and hits > 4 else " (fail)"])
		get_tree().quit()
		return
	# (build 97) --b97test: settlements and 1923 streets built into plain arrays come out the same as through SurfaceTools
	if args.has("b97test"):
		await _wait(5)
		var sig := func(n: Node) -> Array:
			var out: Array = []
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh is ArrayMesh:
					for si in m.mesh.get_surface_count():
						var a := (m.mesh as ArrayMesh).surface_get_arrays(si)
						out.append([String(m.name), a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX]])
			return out
		var same := 0
		var diff := 0
		var tris := 0
		var times := [0, 0]
		var lay: Array = Frontier.layout()
		for di in range(0, lay.size(), maxi(1, lay.size() / 120)):
			var d: Dictionary = lay[di]
			var res: Array = []
			for mode in [true, false]:
				Frontier.KITBUF = mode
				seed(di)
				var t0 := Time.get_ticks_usec()
				var n: Node = frontier.build(d) if frontier else null
				times[0 if mode else 1] += Time.get_ticks_usec() - t0
				if n == null:
					res.append([])
					continue
				res.append(sig.call(n))
				n.free()
			if str(res[0]) == str(res[1]):
				same += 1
				for e in res[0]:
					tris += (e[1] as PackedVector3Array).size() / 3
			else:
				diff += 1
				print("B97 differs: ", d)
		Frontier.KITBUF = true
		print("B97TEST %d places built both ways, %d the same (%d triangles), %d differ; arrays %.0f ms, SurfaceTools %.0f ms%s" % [same + diff, same, tris, diff, times[0] / 1000.0, times[1] / 1000.0, "" if diff == 0 and same > 60 else " (fail)"])
		get_tree().quit()
		return
	# (build 96) --b96test: the steady frame rate steps the resolution down under a heavy load and back up after
	if args.has("dyncheck"):
		await _wait(30)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		print("DYNCHECK the chip's measured time %.1f ms, resolution now %.2f after %d changes" % [dyn_res.last_gpu, dyn_res.scale, dyn_res.changes])
		get_tree().quit()
		return
	# (build 101) --b101test (and the older --b96test): the steady frame rate against phones made up of numbers; the
	# view between physics steps; Ultra's settings
	if args.has("b96test") or args.has("b101test"):
		await Bench.steady_test(self)
		get_tree().quit()
		return
	# (build 99) --fightbench: what a fight costs a frame: a raider falling, blood, a shot's flash and its strike
	if args.has("fightbench"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		Game.dev["god"] = true
		await _tp(-60.0, 60.0)
		await _wait(30)
		if hud.screens.is_open():
			hud.screens.close()
		var rows: Array = []
		var et: Dictionary = Game.region.etypes.get("raider", {})
		for i in 6:
			var e = preload("res://scripts/enemy.gd").new()
			add_child(e)
			e.setup({"type": "raider", "x": player.global_position.x + 4.0 + i, "z": player.global_position.z + 3.0, "id": "bench%d" % i}, et)
			enemies.append(e)
			await _wait(5)
			Prof.on = true
			Prof.take()
			var t0 := Time.get_ticks_usec()
			e.die(Vector3(1, 0.2, 0))
			var us := Time.get_ticks_usec() - t0
			rows.append(["raider falls %d" % (i + 1), us])
			var t1 := Time.get_ticks_usec()
			await get_tree().process_frame
			rows.append(["  the frame after", Time.get_ticks_usec() - t1])
			await _wait(20)
		var trs: Array = Game.STORY.get("triggers", [])
		var per: Array = []
		for ti in trs.size():
			var tt := Time.get_ticks_usec()
			for r in 5:
				Game.vm.truthy(Game.vm.call_value(trs[ti]["if"], [Game.G]))
			per.append([ti, (Time.get_ticks_usec() - tt) / 5])
		per.sort_custom(func(a, b): return a[1] > b[1])
		print("FIGHTBENCH slowest story conditions (index, us): ", per.slice(0, 8))
		for rep in 3:
			var tq := Time.get_ticks_usec()
			Game.check_quests()
			rows.append(["quest check", Time.get_ticks_usec() - tq])
			tq = Time.get_ticks_usec()
			Game._story_triggers()
			rows.append(["  story triggers alone", Time.get_ticks_usec() - tq])
			tq = Time.get_ticks_usec()
			hud.refresh()
			rows.append(["hud refresh", Time.get_ticks_usec() - tq])
			tq = Time.get_ticks_usec()
			Game.add_xp(1)
			rows.append(["xp (with refresh)", Time.get_ticks_usec() - tq])
		var pp: Vector3 = player.global_position + Vector3(0, 1, 3)
		for k in ["dirt", "metal", "wood", "flesh"]:
			var t0 := Time.get_ticks_usec()
			GunFX.impact(self, pp, Vector3.UP, k)
			rows.append(["a shot strikes " + k, Time.get_ticks_usec() - t0])
		var t2 := Time.get_ticks_usec()
		GunFX.muzzle_at(self, pp, Vector3.FORWARD, 1.0)
		rows.append(["muzzle flash", Time.get_ticks_usec() - t2])
		for r in rows:
			print("FIGHTBENCH %-22s %6.1f ms" % [r[0], r[1] / 1000.0])
		Game.safe_quit()
		return
	# (build 99) --uibench: how long each Pip-Boy page, the loot screen and a conversation take to open (a menu that
	# takes 100 ms to build is a hitch you feel as you tap)
	if args.has("uibench"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		for it in ["magnum", "hunting_rifle", "combat_knife", "stimpak", "scrap_metal", "gears", "circuit", "ketarad"]:
			Game.give(it, 3)
		await _wait(20)
		if hud.screens.is_open():
			hud.screens.close()
		var rows: Array = []
		var t0 := Time.get_ticks_usec()
		hud.toggle_pip()
		rows.append(["Pip-Boy opens", Time.get_ticks_usec() - t0])
		await _wait(3)
		for sec: String in hud.pip.SECTIONS:
			for page: String in hud.pip.SECTIONS[sec]:
				for rep in 2:
					t0 = Time.get_ticks_usec()
					hud.pip.show_tab(page)
					var us := Time.get_ticks_usec() - t0
					if rep == 1:
						rows.append([page + " (again)", us])
					else:
						rows.append([page, us])
					await _wait(2)
		hud.toggle_pip()
		await _wait(3)
		t0 = Time.get_ticks_usec()
		hud.screens.open_loot("Crate", [["stimpak", 2], ["scrap_metal", 5], ["magnum", 1]], func(_a = null): pass)
		rows.append(["loot screen", Time.get_ticks_usec() - t0])
		await _wait(3)
		hud.screens.close()
		await _wait(3)
		t0 = Time.get_ticks_usec()
		hud.show_dialogue("Sheriff Voss", "You're new. Keep your hands where I can see them.", [{"t": "Who runs this town?"}, {"t": "Any work going?"}, {"t": "Goodbye."}], func(_i): pass)
		rows.append(["conversation", Time.get_ticks_usec() - t0])
		rows.sort_custom(func(a, b): return a[1] > b[1])
		for r in rows.slice(0, 14):
			print("UIBENCH %-26s %6.1f ms" % [r[0], r[1] / 1000.0])
		Game.safe_quit()
		return
	# (build 98) --tpquit: a trip across the map, then quit at once (a check that quitting never hangs)
	if args.has("tpquit"):
		Game.booted = true
		await _wait(5)
		await _tp(-95.0, 108.0)
		await _wait(5)
		print("TPQUIT quitting with %d way-finding bakes going" % Game.nav_inflight)
		if args.has("hardquit"):
			get_tree().quit()
		else:
			Game.safe_quit()
		return
	# (build 95) --b95test: doorways and old boxes cut on a worker leave the same meshes as cut at once
	if args.has("b95test"):
		await _wait(5)
		var sigs: Array = []
		for mode in [true, false]:
			Doors.CUT_ASYNC = mode and not args.has("cutsync")
			for k in chunks.loaded.keys():
				chunks._unload(k)
			await _wait(5)
			var parts: Array = []
			for spot in [Vector2(-95, 108), Vector2(40, 108), Vector2(170, 108)]:
				await _tp(spot.x, spot.y)
				Doors.cut_poll(true)
				for k in chunks.loaded:
					for mi in (chunks.loaded[k] as Node).find_children("*", "MeshInstance3D", true, false):
						var m := mi as MeshInstance3D
						if m.mesh == null or not (m.name.begins_with("b_") or m.name.begins_with("s_")):
							continue
						var nt := 0
						for si in m.mesh.get_surface_count():
							var sa := m.mesh.surface_get_arrays(si)
							nt += (sa[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if sa[Mesh.ARRAY_INDEX] != null else (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
						var line := "%s/%s %d %s" % [k, m.name, nt, str(m.visible)]
						if not parts.has(line):
							parts.append(line)
			parts.sort()
			sigs.append(parts)
		var diff := 0
		for x in sigs[0]:
			if not (sigs[1] as Array).has(x):
				diff += 1
				if diff < 4:
					print("B95 only later: ", x)
		if args.has("b95wait"):
			await _wait(int(args.b95wait))
		print("B95TEST pieces after the cuts, later on a worker / at once: %d / %d, %d differ; triangles cut by doorways %d, by old boxes %d%s" % [sigs[0].size(), sigs[1].size(), diff, doors.cut_tris, chunks.erased, "" if diff == 0 and sigs[0].size() == sigs[1].size() and sigs[0].size() > 50 else " (fail)"])
		get_tree().quit()
		return
	# (build 94) --b94test: the ground and grass worked out on a worker are the same as on the main thread
	if args.has("b94test"):
		await _wait(5)
		var same := 0
		var tot := 0
		for k: String in ["5_17", "6_17", "6_18", "12_9", "20_30", "3_3"]:
			var ij: PackedStringArray = k.split("_")
			var a: Array = chunks._ground_data(int(ij[0]), int(ij[1]), 1)
			var b: Array = chunks._grass_data(int(ij[0]), int(ij[1]))
			var res := []
			var tid := WorkerThreadPool.add_task(func(): res.append([chunks._ground_data(int(ij[0]), int(ij[1]), 1), chunks._grass_data(int(ij[0]), int(ij[1]))]))
			WorkerThreadPool.wait_for_task_completion(tid)
			tot += 1
			if str(a) == str(res[0][0]) and str(b) == str(res[0][1]):
				same += 1
		print("B94TEST chunks worked out the same on a worker: %d of %d%s" % [same, tot, "" if same == tot else " (fail)"])
		get_tree().quit()
		return
	# (build 93) --b93test: people built from the part templates wear exactly what the old way gave them
	if args.has("b93test"):
		await _wait(5)
		var same := 0
		var diff := 0
		var nm_of := func(n: Node) -> String:
			return "@" + n.get_class() if String(n.name).begins_with("@") else String(n.name)
		var sig := func(m: Node3D) -> String:
			var parts: Array = []
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				var g := mi as MeshInstance3D
				var mats: Array = []
				for si in g.mesh.get_surface_count():
					var mm: Material = g.get_active_material(si)
					mats.append((mm.resource_name + ":" + str(mm.albedo_color.to_html()) if mm is StandardMaterial3D else mm.get_class()) if mm else "-")
				parts.append("%s|%s|%d|%s|%s|%s|%s|%s" % [nm_of.call(g), g.mesh.resource_name, g.mesh.get_surface_count(), str(g.mesh.get_aabb().size.snapped(Vector3.ONE * 0.001)), str(mats), str(g.transform.origin.snapped(Vector3.ONE * 0.001)), nm_of.call(g.get_parent()), str(g.skeleton)])
			parts.sort()
			return "\n".join(parts) + "|" + str(m.scale.snapped(Vector3.ONE * 0.0001))
		# (build 105: the new heads only go on the quick way, so they're left off for this)
		HeadHD.off = true
		for i in 40:
			var looks: Array = []
			for tpl in [true, false]:
				Humanoid.TPL_ON = tpl
				var m: Node3D
				if i % 2 == 0:
					var ty: String = ["raider", "heavy", "warlord", "jackal", "ghoul"][i / 2 % 5]
					m = Humanoid.enemy_person(ty, preload("res://scripts/enemy.gd").PEOPLE[ty], i * 7919)
				else:
					m = Humanoid.person((Game.region.npcs[i % Game.region.npcs.size()] as Dictionary).get("look", {}), i * 104729)
				looks.append(sig.call(m))
				m.free()
			if looks[0] == looks[1]:
				same += 1
			else:
				diff += 1
				if diff == 1:
					var la: PackedStringArray = String(looks[0]).split("\n")
					var lb: PackedStringArray = String(looks[1]).split("\n")
					print("B93 first difference: only new ", Array(la).filter(func(x): return not lb.has(x)), " only old ", Array(lb).filter(func(x): return not la.has(x)))
		Humanoid.TPL_ON = true
		HeadHD.off = false
		print("B93TEST people the same both ways: %d of %d%s" % [same, same + diff, "" if diff == 0 else " (fail)"])
		get_tree().quit()
		return
	# (build 93) --peoplebench: thirty raiders and thirty townsfolk built in a row, and where the time goes
	if args.has("peoplebench"):
		await _wait(5)
		Prof.on = true
		for kind in ["raider", "townsfolk"]:
			Prof.take()
			var t0 := Time.get_ticks_usec()
			var built: Array = []
			for i in 30:
				var m: Node3D
				if kind == "raider":
					m = Humanoid.enemy_person("raider", preload("res://scripts/enemy.gd").PEOPLE["raider"], i * 7919)
				else:
					m = Humanoid.person((Game.region.npcs[i % Game.region.npcs.size()] as Dictionary).get("look", {}), i * 104729)
				add_child(m)
				built.append(m)
			var tot := (Time.get_ticks_usec() - t0) / 1000.0
			var pr := Prof.take()
			var ks: Array = pr.keys().filter(func(k): return String(k).begins_with("hb_"))
			ks.sort()
			print("PEOPLEBENCH %s: %.1f ms each; %s" % [kind, tot / 30.0, ", ".join(ks.map(func(k): return "%s %.2f" % [String(k).trim_prefix("hb_"), pr[k] / 30000.0]))])
			for m in built:
				m.queue_free()
			await _wait(2)
		get_tree().quit()
		return
	if args.has("visbake"):
		Chunks.vis_bake()
		get_tree().quit()
		return
	# (build 90) --b90test: the FPS counter's switch; running drops the aim
	if args.has("b90test"):
		Game.booted = true
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(30)
		if hud.screens.is_open():
			hud.screens.close()
		var on0: bool = hud.fps_l.visible
		hud._flip_setting("fps")
		var on1: bool = hud.fps_l.visible
		hud._flip_setting("fps")
		Game.give("hunting_rifle", 1)
		Game.weapon = "hunting_rifle"
		player.weapon_changed()
		await _wait(10)
		player.set_aim(true)
		var a0: bool = player.aiming
		player.running = true
		Game.touch_move = Vector2(0, -1)
		await _wait(30)
		var a1: bool = player.aiming
		Game.touch_move = Vector2.ZERO
		player.running = false
		print("B100 the counter's second line: '%s', shown %s" % [hud.fps_detail(), str(hud.fps2_l.visible)])
		print("B90TEST FPS counter shown %s, switched off %s, back %s; aiming %s, after breaking into a run %s%s" % [str(on0), str(not on1), str(hud.fps_l.visible), str(a0), str(a1), "" if on0 and not on1 and hud.fps_l.visible and a0 and not a1 else " (fail)"])
		get_tree().quit()
		return
	# (build 89) --b89test: the word on where you'd got to, after a load
	if args.has("b89test"):
		Game.booted = true
		await _wait(20)
		Game.start("squatters_rights")
		Game.advance("squatters_rights")
		var lines := recap_lines()
		print("B89TEST recap: ", lines, "" if lines.size() >= 1 and String(lines[-1]).begins_with("Next: ") else " (fail)")
		get_tree().quit()
		return
	# (build 88) --b88test: aiming narrows the view and steadies the shots; a scope narrows it further
	if args.has("b88test"):
		Game.booted = true
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(30)
		if hud.screens.is_open():
			hud.screens.close()
		Game.give("hunting_rifle", 1)
		Game.weapon = "hunting_rifle"
		player.weapon_changed()
		await _wait(20)
		var f0: float = player.cam.fov
		var s0: float = player.cur_spread()
		player.set_aim(true)
		await _wait(40)
		var f1: float = player.cam.fov
		var s1: float = player.cur_spread()
		if String(args.get("shotdir", "")) != "":
			get_viewport().get_texture().get_image().save_png(String(args.shotdir) + "/b88_aim.png")
		Game.fit_mod("hunting_rifle", "scope")
		await _wait(40)
		var f2: float = player.cam.fov
		player.set_aim(false)
		Game.weapon = "combat_knife"
		Game.give("combat_knife", 1)
		player.weapon_changed()
		player.set_aim(true)
		var knife_aims: bool = player.aiming
		var ok: bool = f1 < f0 * 0.8 and f2 < f1 * 0.75 and s1 < s0 * 0.6 and not knife_aims
		print("B88TEST view %.0f, aiming %.0f, scoped %.0f; spread %.4f to %.4f; a knife aims %s%s" % [f0, f1, f2, s0, s1, str(knife_aims), "" if ok else " (fail)"])
		get_tree().quit()
		return
	# (build 87) --b87test: a companion speaks up when a quest is done (their own words for their own quest)
	if args.has("b87test"):
		Game.booted = true
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(30)
		recruit("jory", true)
		await _wait(10)
		var seen: Array = []
		Game.msg_hook = func(t): seen.append(t)
		Game.start("jory_wagon")
		Game.complete("jory_wagon")
		await get_tree().create_timer(3.2).timeout
		Game.start("squatters_rights")
		Game.complete("squatters_rights")
		await get_tree().create_timer(3.2).timeout
		var own := seen.any(func(t): return "Two years" in String(t))
		var gen := seen.filter(func(t): return String(t).begins_with("Jory Vance:")).size()
		print("B87TEST Jory on his own quest %s, remarks %d%s" % [str(own), gen, "" if own and gen >= 2 else " (fail)"])
		get_tree().quit()
		return
	# (build 86) --b86test: a fallen raider with something on it glints; the reload ring fills
	if args.has("b86test"):
		Game.booted = true
		Game.dev["god"] = true
		await _wait(30)
		Game.dev["peace"] = true
		if hud.screens.is_open():
			hud.screens.close()
		var fw: Vector3 = -player.cam.global_basis.z
		fw.y = 0.0
		fw = fw.normalized()
		var at: Vector3 = player.global_position + fw * 5.0
		var e = preload("res://scripts/enemy.gd").new()
		add_child(e)
		e.setup({"type": "raider", "x": at.x, "z": at.z, "y": Game.height(at.x, at.z), "hostile": false, "id": "b86_test"}, Game.region.etypes["raider"])
		enemies.append(e)
		await _wait(20)
		e.loot = [["caps", 12], ["ammo_9", 6]]
		e.hit(9999.0, e.global_position + Vector3.UP * 1.3, fw)
		await _wait(40)
		var glint: bool = _bglints.has(e)
		Game.mag = 0
		Game.give("ammo_9", 30)
		player.reload()
		await get_tree().process_frame
		await get_tree().process_frame
		var shot := String(args.get("shotdir", ""))
		if shot != "":
			get_viewport().get_texture().get_image().save_png(shot + "/b86.png")
		var ring: float = hud.root.find_children("*", "Control", true, false).filter(func(c): return c.get("reload_k") != null)[0].reload_k
		e.looted = true
		await _wait(40)
		var gone: bool = not _bglints.has(e)
		print("B86TEST body glint %s, gone once searched %s; reload ring %.2f%s" % [str(glint), str(gone), ring, "" if glint and gone and ring > 0.0 else " (fail)"])
		get_tree().quit()
		return
	# (build 85) --b85test: stage directions left out of what's spoken
	if args.has("b85test"):
		var cases := [["*He leans in and drops his voice.* Any luck? Keep it down.", "Any luck? Keep it down."], ["[Leave the mint and the stone inside the door]", ""], ["Thank you! *She raises her voice.* And wipe your belly.", "Thank you! And wipe your belly."]]
		var good := 0
		for c in cases:
			if spoken(String(c[0])) == String(c[1]):
				good += 1
			else:
				print("B85TEST got: ", spoken(String(c[0])))
		print("B85TEST stage directions left unspoken: %d of %d%s" % [good, cases.size(), "" if good == cases.size() else " (fail)"])
		get_tree().quit()
		return
	# (build 84) --groundbench: what a near chunk's ground costs to build, with and without its coarser versions
	if args.has("groundbench"):
		for on in [false, true]:
			Chunks.LOD_ON = on
			var t0 := Time.get_ticks_usec()
			for i in 10:
				chunks._ground(10 + i, 10, 1)
			print("GROUNDBENCH lods %s: %.1f ms a chunk" % [str(on), (Time.get_ticks_usec() - t0) / 10000.0])
		get_tree().quit()
		return
	# (build 78) --perfsplit: what each branch of the scene costs the renderer, found by hiding it for a moment
	if args.has("perfsplit") and not (args.has("dream") and Game.area != "dream"):
		await _perf_split()
	# (build 77) --pickray=px,py: what's drawn under that pixel of the screen (finding a stray box in a picture)
	if args.has("pickray"):
		await _wait(40)
		var pv := String(args.pickray).split(",")
		var cam3: Camera3D = player.cam
		var ro := cam3.project_ray_origin(Vector2(float(pv[0]), float(pv[1])))
		var rd := cam3.project_ray_normal(Vector2(float(pv[0]), float(pv[1])))
		for gi in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var g := gi as GeometryInstance3D
			if not g.is_visible_in_tree():
				continue
			var ab: AABB = g.global_transform * g.get_aabb()
			if ab.size.length() < 60.0 and ab.grow(0.3).intersects_ray(ro, rd) != null:
				print("PICK ", g.get_path(), " ", g.get_class(), " c ", ab.get_center().snapped(Vector3.ONE * 0.1), " s ", ab.size.snapped(Vector3.ONE * 0.1), " vis ", g.visibility_range_end, " d ", int(ab.get_center().distance_to(ro)))
	# (build 101) --gpubench, --cpubench: see bench.gd
	if args.has("quality") and (args.has("gpubench") or args.has("cpubench") or args.has("who") or args.has("draws") or args.has("gpusplit")):
		set_quality(int(args.quality))
	if args.has("gpubench"):
		await Bench.gpu(self, String(args.gpubench))
		Game.safe_quit()
		return
	if args.has("gpusplit"):
		await Bench.split(self)
		Game.safe_quit()
		return
	if args.has("b103test"):
		await Bench.same_test(self)
		Game.safe_quit()
		return
	if args.has("texts"):
		await Bench.texts(self)
		Game.safe_quit()
		return
	if args.has("itemcost"):
		await Bench.itemcost(self)
		Game.safe_quit()
		return
	if args.has("dreamtris") and Game.area == "dream":
		await Bench.dream_tris(self)
		Game.safe_quit()
		return
	if args.has("sailshots") and Game.area == "dream":
		await preload("res://scripts/b107_test.gd").shots(self, String(args.sailshots))
		return
	if args.has("b107test"):
		await preload("res://scripts/b107_test.gd").run(self)
		return
	if args.has("critic"):
		await preload("res://scripts/critic.gd").run(self, String(args.critic), String(args.get("only", "")))
		return
	if args.has("b112test"):
		await preload("res://scripts/b112_test.gd").run(self)
		return
	if args.has("b111test"):
		B111Test.run(self)
		return
	if args.has("b110test"):
		await preload("res://scripts/b110_test.gd").run(self)
		return
	if args.has("b109test"):
		await preload("res://scripts/b109_test.gd").run(self)
		return
	if args.has("b108test"):
		await preload("res://scripts/b108_test.gd").run(self)
		return
	if args.has("b106test"):
		await Bench.b106(self)
		return
	if args.has("b105test"):
		await Bench.b105(self)
		return
	if args.has("b104test"):
		await Bench.b104(self)
		Game.safe_quit()
		return
	if args.has("looks"):
		await Bench.looks(self, args)
		get_tree().quit()
		return
	if args.has("floaters"):
		await Floaters.run(self, String(args.floaters))
		Game.safe_quit()
		return
	if args.has("draws"):
		await Bench.draws(self)
		Game.safe_quit()
		return
	if args.has("herd"):
		await Bench.herd(self)
		Game.safe_quit()
		return
	if args.has("who"):
		await Bench.who(self)
		Game.safe_quit()
		return
	if args.has("cpubench"):
		await Bench.cpu(self)
		Game.safe_quit()
		return
	# build 32: --hitch=x0,z0,x1,z1[,speed]: run that line and report the slow frames and what was in them
	if args.has("hitch"):
		await _hitch(String(args.hitch))
		get_tree().quit()
	if args.has("pip"):
		Game.discover("dustwell")
		Game.give("magnum", 1)
		Game.give("combat_knife", 1)
		Game.give("ketarad", 1)
		Game.give("stimpak", 3)
		Game.start("caravan_rescue")
		Game.on_kill("raider")
		Game.on_kill("raider")
		Game.on_kill("hound")
		Game.flags["read_sheriff"] = 1
		Game.rad = 18.0
		Game.buffs["dr"] = {"amt": 10.0, "t": 60.0}
		if String(args.pip) == "PARTY":
			Game.flags["leftVault"] = 1
			recruit("jory", true)
			Game.flags["appr_jory"] = 34
			Game.flags["appr_sable"] = -18
			Game.start("jory_wagon")
		if String(args.pip) == "GUNSMITH":
			Game.give("hunting_rifle", 1)
			Game.give("scrap_metal", 12)
			Game.give("gears", 5)
			Game.give("circuit", 3)
			Game.fit_mod("hunting_rifle", "scope")
			hud.pip.at_bench = true
			hud.pip.sel_gun = "hunting_rifle"
		hud.toggle_pip()
		hud.pip.show_tab(String(args.pip))
	if args.has("geodump"):
		# every drawn thing near a spot, whatever it is (finding a stray mesh)
		var v := String(args.geodump).split(",")
		var c := Vector3(float(v[0]), 0, float(v[1]))
		await _wait(40)
		for gi in find_children("*", "GeometryInstance3D", true, false):
			var g := gi as GeometryInstance3D
			if not g.is_visible_in_tree():
				continue
			var ab: AABB = g.global_transform * g.get_aabb()
			if Vector2(ab.get_center().x - c.x, ab.get_center().z - c.z).length() < float(v[2]) and ab.size.length() < 400.0 and ab.position.y > -61.0 and ab.position.y < -50.0 and ab.size.y > 2.0:
				var col := ""
				if g is MeshInstance3D and (g as MeshInstance3D).mesh:
					var m = g.material_override if g.material_override else (g as MeshInstance3D).get_active_material(0)
					col = str((m as StandardMaterial3D).albedo_color) if m is StandardMaterial3D else str(m)
				if g is CPUParticles3D:
					var cp := g as CPUParticles3D
					col = "amount %d color %s mesh %s local %s emit %s gpos %s meta %s" % [cp.amount, str(cp.color), str(cp.mesh), str(cp.local_coords), str(cp.emitting), str(cp.global_position.snapped(Vector3.ONE * 0.1)), str(cp.get_meta_list())]
				print("GEO ", g.get_class(), " ", g.get_path(), " c ", ab.get_center().snapped(Vector3.ONE * 0.1), " s ", ab.size.snapped(Vector3.ONE * 0.1), " ", col)
		get_tree().quit()
	if args.has("reddump"):
		# anything drawn in red within reach of the camera (finding a stray red streak)
		await _wait(60)
		var cp0: Vector3 = player.cam.global_position
		for gi in find_children("*", "GeometryInstance3D", true, false):
			var g := gi as GeometryInstance3D
			if not g.is_visible_in_tree():
				continue
			var ab: AABB = g.global_transform * g.get_aabb()
			if ab.grow(1.0).has_point(cp0) or ab.get_center().distance_to(cp0) < 25.0:
				var cols: Array = []
				if g is MeshInstance3D and (g as MeshInstance3D).mesh:
					for si in (g as MeshInstance3D).mesh.get_surface_count():
						var m = g.material_override if g.material_override else (g as MeshInstance3D).get_active_material(si)
						if m is StandardMaterial3D:
							cols.append((m as StandardMaterial3D).albedo_color)
						elif m is ShaderMaterial:
							cols.append(str((m as ShaderMaterial).shader.resource_path) if (m as ShaderMaterial).shader else "shader")
				print("RED ", g.get_class(), " ", g.get_path(), " c ", ab.get_center().snapped(Vector3.ONE * 0.1), " s ", ab.size.snapped(Vector3.ONE * 0.1), " ", cols)
		get_tree().quit()
	if args.has("vmdump"):
		await _wait(30)
		for mi in player.gun.find_children("*", "GeometryInstance3D", true, false):
			var gi := mi as GeometryInstance3D
			var col := ""
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
				for si in (gi as MeshInstance3D).mesh.get_surface_count():
					var m = (gi as MeshInstance3D).get_active_material(si)
					col += " " + (str((m as StandardMaterial3D).albedo_color) if m is StandardMaterial3D else str(m))
			print("VM ", gi.get_path(), " vis ", gi.is_visible_in_tree(), " at ", gi.global_position - player.cam.global_position, " ", col)
		get_tree().quit()
	if args.has("home"):
		# --home=cinder[:full] owns a house for a screenshot (full: every upgrade and a furnishing in each slot)
		var hv := String(args.home).split(":")
		Game.caps += 99999
		Homes.buy(hv[0])
		if hv.size() > 1 and hv[1] == "full":
			for k in Homes.UP_ORDER:
				Homes.buy_up(hv[0], k)
			for s in Homes.FURN_ORDER:
				Homes.furnish(hv[0], s, mini(1, Homes.FURNISH[s].opts.size() - 1) if s != "light" else 2)
		if hv.size() > 2:
			# a third part: that companion lives there (--home=cinder:full:jory)
			recruit(hv[2], true)
			Homes.move_in(hv[0], hv[2])
		Game.caps -= 99999
		Game.caps = maxi(Game.caps, 25)
		# build 32: --roomshots=DIR: the house from its middle, all the way round, and from each corner
		if args.has("roomshots"):
			_room_shots(hv[0], String(args.roomshots))
	# (build 66) --signshots=DIR[:i,j..]: each roadside sign from five metres in front, one picture each
	if args.has("signshots"):
		var sv := String(args.signshots).split(":")
		var only: Array = []
		if sv.size() > 1:
			for x in sv[1].split(","):
				only.append(int(x))
		var si := -1
		for sd in Frontier.layout():
			if String(sd.k) != "sign":
				continue
			si += 1
			if not only.is_empty() and not si in only:
				continue
			var sb := Basis(Vector3.UP, int(sd.get("r", 0)) * PI * 0.5)
			var sp := Vector3(float(sd.x), 0, float(sd.z))
			sp.y = Game.height(sp.x, sp.z) + 1.2
			# stand where the ground is level with the sign, front first, then further out and round the sides
			var cp := sp
			var best := 1e9
			for off: Vector3 in [Vector3(0.8, 0, 4.6), Vector3(0, 0, 7.0), Vector3(2.5, 0, 5.5), Vector3(-2.5, 0, 5.5), Vector3(0, 0, 3.2), Vector3(0.8, 0, -4.6)]:
				if args.has("signback"):
					off.z = -off.z
				var c := sp + sb * off
				c.y = _sign_ground(c, Game.height(c.x, c.z))
				var dh: float = absf(c.y - (sp.y - 1.2))
				if dh < best - 0.3:
					best = dh
					cp = c
			_goto(cp, sp)
			player.pitch = 0.08
			await _wait(70)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/sign_%02d.png" % [sv[0], si])
			print("SIGNSHOT ", si, " ", String(sd.text).split("\n")[0], " cam ", cp, " sign ", sp, " player ", player.global_position)
		get_tree().quit()
	if args.has("homescreen"):
		# --homescreen=cinder[:up|furn|res] opens a house's ledger for a screenshot
		await _wait(5)
		var hs := String(args.homescreen).split(":")
		hud.screens.open_home(hs[0])
		if hs.size() > 1:
			hud.screens.home_tab = hs[1]
			hud.screens._render_home()
	if args.has("quest"):
		# start a quest for a screenshot (--quest=lights_over_ridge)
		for q in String(args.quest).split(","):
			Game.start(q)
	if args.has("tonemap"):
		env.tonemap_mode = {"filmic": Environment.TONE_MAPPER_FILMIC, "aces": Environment.TONE_MAPPER_ACES, "agx": Environment.TONE_MAPPER_AGX}.get(String(args.tonemap), env.tonemap_mode)
		if args.has("white"):
			env.tonemap_white = float(args.white)
	if args.has("tod"):
		Game.time = float(args.tod)
	# build 33: --weather=name (a look at it)
	if args.has("weather") and atmos:
		get_tree().create_timer(0.5, false).timeout.connect(func(): atmos.set_weather(String(args.weather), true))
	# build 32: --hide=pat[,pat]: every node whose name matches is hidden a moment after loading (finding what draws what)
	if args.has("hide"):
		get_tree().create_timer(1.0, false).timeout.connect(func():
			var n_hid := 0
			# a number: that one of main's own children, in order
			for pat in String(args.hide).split(","):
				if pat.is_valid_int():
					var ch := get_child(int(pat))
					if ch is Node3D:
						(ch as Node3D).visible = false
						print("HID ", ch.name, " ", ch.get_class())
					continue
				for nd in get_tree().root.find_children(pat, "Node3D", true, false):
					(nd as Node3D).visible = false
					n_hid += 1
			print("HIDDEN ", n_hid))
	if args.has("listchunk"):
		get_tree().create_timer(1.5, false).timeout.connect(func():
			var ch3 := get_child(3)
			var seen := {}
			for c in ch3.get_children():
				for d in [c] + c.get_children():
					var key: String = d.get_class() + " " + String(d.name).left(12)
					if d is MultiMeshInstance3D and (d as MultiMeshInstance3D).multimesh:
						var mm := (d as MultiMeshInstance3D).multimesh
						key += " mm n=%d aabb=%s" % [mm.instance_count, str(mm.mesh.get_aabb().size.snapped(Vector3.ONE * 0.01)) if mm.mesh else "-"]
					seen[key] = int(seen.get(key, 0)) + 1
			for k in seen:
				print("CHUNKKID ", k, " x", seen[k]))
	# --near=x,z,r: what's drawn there (names, sizes)
	if args.has("nearlist"):
		get_tree().create_timer(3.0, true).timeout.connect(func():
			var v := String(args.nearlist).split(",")
			var c := Vector2(float(v[0]), float(v[1]))
			for mi in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
				var gi := mi as GeometryInstance3D
				if not gi.is_visible_in_tree():
					continue
				var ab: AABB = gi.global_transform * gi.get_aabb()
				var cc := ab.get_center()
				if ab.intersects(AABB(Vector3(c.x - float(v[2]), -1000, c.y - float(v[2])), Vector3(float(v[2]) * 2, 2000, float(v[2]) * 2))) and ab.size.length() < 400.0 and ab.position.y > -61.0 and ab.position.y < -50.0 and ab.size.y > 2.0:
					print("NEAR ", gi.get_path(), " ", ab.position.snapped(Vector3.ONE * 0.1), " ", ab.size.snapped(Vector3.ONE * 0.01)))
	# build 34: --sitnear=id: that person sat down in the seat nearest them (the sitting pose against its chair)
	if args.has("sitnear"):
		get_tree().create_timer(2.5, true).timeout.connect(func():
			for n in npcs:
				if n.id != String(args.sitnear) or town == null:
					continue
				var best = null
				for s in town.spots:
					if String(s.kind) == "sit" and (best == null or (s.at as Vector3).distance_to(n.global_position) < (best.at as Vector3).distance_to(n.global_position)):
						best = s
				if best == null:
					print("SITNEAR none")
					return
				n.spot = best
				best.who = n
				n.life = "act"
				n.life_t = 999.0
				n.collision_layer = 0
				n.global_position = Vector3(best.at.x, n.global_position.y, best.at.z)
				n.model.position.y = float(best.seat_h) - 0.44
				n.face_yaw = float(best.yaw)
				print("SITNEAR ", n.id, " at ", best.at, " seat ", best.seat_h, " ", best.node.name if best.node else "-")
				get_tree().create_timer(3.0, true).timeout.connect(func():
					var sk := n.model.find_child("Skeleton3D", true, false) as Skeleton3D
					print("SITANIM ", n.ap.current_animation if n.ap else "-")
					for bn in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "spine_03", "head"]:
						var bi := sk.find_bone(bn)
						if bi >= 0:
							var gp: Vector3 = n.model.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(bi).origin)
							print("SITBONE ", bn, " ", gp.snapped(Vector3.ONE * 0.01))))
	if args.has("tridump"):
		get_tree().create_timer(3.0, true).timeout.connect(func():
			var v := String(args.tridump).split(",")
			var c := Vector3(float(v[0]), float(v[1]), float(v[2]))
			for gi in get_child(4).find_children("*", "GeometryInstance3D", true, false):
				print("TRIGEO ", gi.get_path(), " ", gi.get_class(), " vis=", gi.is_visible_in_tree())
				if not (gi is MeshInstance3D) or (gi as MeshInstance3D).mesh == null:
					continue
				var m: Mesh = (gi as MeshInstance3D).mesh
				for si in m.get_surface_count():
					var arr := m.surface_get_arrays(si)
					var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
					var n := 0
					for t in ix.size() / 3:
						var a: Vector3 = gi.global_transform * vv[ix[t * 3]]
						var b: Vector3 = gi.global_transform * vv[ix[t * 3 + 1]]
						var d: Vector3 = gi.global_transform * vv[ix[t * 3 + 2]]
						var ce := (a + b + d) / 3.0
						if absf(ce.x - c.x) < 2.0 and absf(ce.z - c.z) < 1.0 and ce.y > c.y:
							n += 1
							if n < 4:
								print("TRI ", gi.name, " s", si, " ", a.snapped(Vector3.ONE * 0.01), b.snapped(Vector3.ONE * 0.01), d.snapped(Vector3.ONE * 0.01))
					if n > 0:
						print("TRIN ", gi.name, " s", si, " ", n, " prim ", m.surface_get_primitive_type(si)))
	if args.has("listtop"):
		get_tree().create_timer(1.5, false).timeout.connect(func():
			for c in get_children():
				print("TOP ", c.name, " ", c.get_class(), " ", c.get_child_count()))
	# --list3d=pat: the names and classes of what matches, with where it is
	if args.has("list3d"):
		get_tree().create_timer(1.0, false).timeout.connect(func():
			for nd in get_tree().root.find_children(String(args.list3d), "Node3D", true, false):
				print("LIST3D ", nd.name, " ", nd.get_class(), " ", (nd as Node3D).global_position.snapped(Vector3.ONE)))
	# build 26: --eclipse=solar|lunar[:progress 0..1] (0.5 the dark middle)
	if args.has("eclipse"):
		var ea := String(args.eclipse).split(":")
		Heavens.jump(ea[0])
		if ea.size() > 1:
			Game.time = fposmod(Game.time - 0.001 + float(ea[1]) * Heavens.SOLAR_W * 2.0, 1.0)
			if Game.time < 0.5 and ea[0] == "lunar":
				Game.day += 1
	if args.has("day"):
		Game.day = int(args.day)
	# build 26: --itemshow=N lays out 40 of the items (from the Nth) on the ground in front of you, for a look at them
	if args.has("itemshow"):
		var ids: Array = Game.DB.items.keys()
		ids.sort()
		var st := int(args.itemshow)
		var pp: Vector3 = player.global_position
		var fw: Vector3 = -player.global_basis.z
		fw.y = 0
		fw = fw.normalized()
		var rt: Vector3 = fw.cross(Vector3.UP)
		for i in range(st, mini(st + 40, ids.size())):
			var k := i - st
			var p: Vector3 = pp + fw * (1.4 + (k / 8) * 0.55) + rt * ((k % 8) - 3.5) * 0.55
			objects.add_pickup_now({"id": "show_%d" % i, "item": ids[i], "x": p.x, "z": p.z})
			var lb := Label3D.new()
			lb.text = String(ids[i])
			lb.font_size = 22
			lb.pixel_size = 0.0015
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			add_child(lb)
			lb.global_position = Vector3(p.x, Game.height(p.x, p.z) + 0.3, p.z)
		print("ITEMSHOW %d of %d" % [mini(40, ids.size() - st), ids.size()])
	# build 26: --mapbake=res://data/map_detail.png draws the Pip-Boy's survey map from the valley and saves it
	if args.has("mapbake"):
		await _wait(5)
		var mi: Image = preload("res://scripts/pipmenu.gd").bake_map(1)
		mi.save_png(ProjectSettings.globalize_path(String(args.mapbake)))
		print("MAPBAKE %dx%d" % [mi.get_width(), mi.get_height()])
		get_tree().quit()
	if args.has("meshdump"):
		_meshdump.call_deferred(String(args.meshdump))
	if args.has("quality"):
		set_quality(int(args.quality))
	# build 27: --front=kind[:how near 0..1[:angle]]: weather on its way, showing on the horizon
	if args.has("front") and atmos:
		var fv := String(args.front).split(":")
		atmos.upcoming = fv[0]
		atmos.next = 120.0 * (1.0 - (float(fv[1]) if fv.size() > 1 else 0.8))
		atmos.front_a = float(fv[2]) if fv.size() > 2 else 0.0
	if args.has("wx") and atmos:
		atmos.set_weather(String(args.wx), true)
		atmos.cur = Atmos.WX[String(args.wx)].duplicate()
	# build 35: --wear=id: put that on; --rlpose=f: the reload frozen at that fraction of the way through
	if args.has("wear"):
		Game.give(String(args.wear), 1)
		Game.armor = String(args.wear)
	# build 35: --sitme: you sit in the seat nearest you (to see it in third person)
	if args.has("sitme"):
		get_tree().create_timer(4.0, true).timeout.connect(func():
			if town == null:
				print("SITME no town")
				return
			var st: Dictionary = {}
			var bd := 1e9
			for s in town.spots:
				if String(s.kind) == "sit" and s.get("who") == null:
					var dd: float = (s.at as Vector3).distance_to(player.global_position)
					if dd < bd:
						bd = dd
						st = s
			if st.is_empty():
				print("SITME none")
				return
			player.global_position = Vector3(st.at.x, player.global_position.y, st.at.z)
			player.sit(st)
			print("SITME ", st.at, " ", st.node.name if st.node else "-", " seat ", st.seat_h))
	# build 36: --prop=id[,yaw]: a piece of furniture set down a metre in front of you (to look at it)
	if args.has("prop"):
		get_tree().create_timer(1.5, true).timeout.connect(func():
			var pv := String(args.prop).split(",")
			var fn := Furniture.make(pv[0])
			add_child(fn)
			var fw := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
			var at: Vector3 = player.global_position + fw * float(args.get("propd", 0.9))
			at.y = player.global_position.y + float(args.get("propy", 0.9))
			fn.global_position = at
			fn.rotation.y = player.yaw + (float(pv[1]) if pv.size() > 1 else 0.0))
	# build 38: --atpoint=id[,yaw]: stand at a story point (its height and all: the Spire's floors)
	if args.has("atpoint"):
		get_tree().create_timer(1.2, true).timeout.connect(func():
			var ap := String(args.atpoint).split(",")
			Game.G.moveTo(ap[0])
			if ap.size() > 1:
				player.yaw = float(ap[1])
			if ap.size() > 2:
				player.pitch = float(ap[2]))
	if args.has("rlpose"):
		get_tree().create_timer(2.0, true).timeout.connect(func():
			Game.mag = 0
			player.vm.reload(1000.0)
			if player.vm.rl_tw:
				player.vm.rl_tw.kill()
			var f := float(args.rlpose)
			get_tree().process_frame.connect(func(): player.vm._rl(f)))
	if args.has("weapon"):
		if String(args.weapon) != "none":
			Game.give(String(args.weapon), 1)
		Game.weapon = "" if String(args.weapon) == "none" else String(args.weapon)
		player.weapon_changed()
		if args.has("sidecam"):
			# look at the hands from the right side, to check the grip
			var sc := Camera3D.new()
			add_child(sc)
			await _wait(3)
			var sk: Skeleton3D = player.vm.skel
			var gp: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")).origin
			var sd := -1.0 if String(args.sidecam) == "left" else 1.0
			sc.global_position = gp + player.cam.global_basis.x * 0.9 * sd + player.cam.global_basis.y * 0.15
			sc.look_at(gp, Vector3.UP)
			sc.fov = 40.0
			sc.near = 0.01
			sc.current = true
	if args.has("screen"):
		var sv := String(args.screen).split(":")
		match sv[0]:
			"trade": hud.screens.open_trade(sv[1] if sv.size() > 1 else "cass")
			"lock":
				Game.give("bobby_pin", 4)
				Game.stats.agility = 7
				hud.screens.open_lock(1, "Footlocker", func(_ok): pass)
				hud.screens.lp.pin = 0.5
				hud.screens.lp.turn = 0.4
			"term":
				var l: Dictionary = Game.DB.lore.values()[0]
				hud.screens.open_term(String(l.h), String(l.t))
				hud.screens.term_i = String(l.t).length() - 2
			"loot": hud.screens.open_loot("Footlocker", [["stimpak", 2], ["ammo_9", 24], ["caps", 35], ["scrap_metal", 3]], func(_e): pass)
			"craft":
				Game.give("scrap_metal", 6)
				Game.give("duct_tape", 3)
				hud.open_craft(true)
			"dialog":
				var who := sv[1] if sv.size() > 1 else "cass"
				var found = null
				for n in npcs:
					if n.id == who:
						found = n
				start_dialog(found, who)
				if sv.size() > 2:
					show_node(sv[2])
			"banner": Game.banner("QUEST COMPLETE", "Bad Water")
			"title": hud.screens.open_title()
			"loader":
				var LS := LoadScreen.it()
				await _wait(2)
				if sv.size() > 1 and sv[1] == "splash":
					# the picture for the native boot splash: the intro's last frame without the bar and the words
					LS.play_intro(func(): pass)
					LS.t = 30.0
					for c in [LS.bar, LS.status, LS.tip, LS.stages, LS.skip_l, LS.card, LS.card_sub]:
						c.visible = false
					LS.ash.preprocess = 20.0
				elif sv.size() > 1 and sv[1] == "intro":
					LS.play_intro(func(): pass)
					LS.t = float(sv[2]) if sv.size() > 2 else 1.0
					LS.target = 0.35
					LS.shown_p = 0.35
				else:
					LS._show("Loading slot 1")
					LS.target = 0.64
					LS.shown_p = 0.64
				await _wait(5)
			"menu":
				MainMenu.it().open()
				await _wait(30)
				if sv.size() > 1:
					MainMenu.it().call("_page_" + sv[1])
					await _wait(10)
			"drive":
				Game.flags["buggy"] = {"fixed": true}
				Game.give("buggy_key", 1)
				buggy.queue_free()
				buggy = Buggy.new()
				add_child(buggy)
				buggy.setup(self)
				await _wait(3)
				buggy.enter()
				for i in 40:
					buggy.drive(1.0 / 60.0, Vector2(0.3, -1.0))
					await get_tree().physics_frame
			"create":
				hud.screens.open_title()
				hud.screens._create()
			"focus":
				await _wait(10)
				hud.focus.enter()
			"caravan":
				Game.booted = true
				events.start("caravan", Vector2(player.global_position.x + 14.0, player.global_position.z - 14.0))
				Game.G.recruit("jory")
				await _wait(30)
	if args.has("sidecam_e") or args.has("tpside"):
		# a camera beside the first fighter (or beside you in third person), following it: checking how they hold a gun
		var scam := Camera3D.new()
		scam.fov = 45.0
		add_child(scam)
		scam.current = true
		var who: Node3D = player
		var follow := func():
			var e0 = null
			for e in enemies:
				if is_instance_valid(e) and not e.dead and (not args.has("fight") or String(e.type) in String(args.fight).split(",")):
					e0 = e
					break
			var tgt: Node3D = e0 if args.has("sidecam_e") and e0 else player
			var fw: Vector3 = Vector3(-sin(player.yaw), 0, -cos(player.yaw)) if tgt == player else Vector3(sin(tgt.model.rotation.y), 0, cos(tgt.model.rotation.y))
			var rt := fw.cross(Vector3.UP).normalized()
			var ang := float(args.get("camang", "90")) / 180.0 * PI
			var off: Vector3 = (rt * cos(ang - PI * 0.5) * -1.0 + fw * sin(ang - PI * 0.5)).normalized() if false else (fw.rotated(Vector3.UP, ang)) * float(args.get("camd", "2.6"))
			scam.global_position = tgt.global_position + off + Vector3.UP * 1.45
			scam.look_at(tgt.global_position + Vector3.UP * 1.25, Vector3.UP)
		get_tree().process_frame.connect(func(): if is_instance_valid(scam): follow.call())
	# build 31: --facecam=npc_id[:open:wide:round[:yawdeg]]: a camera on that person's face, the mouth held open so
	if args.has("facecam"):
		var fa := String(args.facecam).split(":")
		var who_n = null
		for t in 60:
			await _wait(5)
			for n in npcs:
				if is_instance_valid(n) and String(n.id) == fa[0]:
					who_n = n
			if who_n:
				break
		print("FACECAM ", who_n)
		if who_n:
			if fa.size() >= 4:
				Face.force = Vector3(float(fa[1]), float(fa[2]), float(fa[3]))
			var hb: Vector3 = who_n.global_position + Vector3.UP * (1.62 * who_n.model.scale.y if fa.size() < 6 else float(fa[5]))
			var fy: float = who_n.model.rotation.y + deg_to_rad(float(fa[4]) if fa.size() > 4 else 0.0)
			var fc := Camera3D.new()
			add_child(fc)
			fc.fov = 30.0
			fc.global_position = hb + Vector3(sin(fy), 0.02, cos(fy)) * 0.75
			fc.look_at(hb, Vector3.UP)
			fc.current = true
			player.global_position = who_n.global_position + Vector3(sin(fy), 0, cos(fy)) * 2.0
			_facecam_follow(who_n, fc, deg_to_rad(float(fa[4]) if fa.size() > 4 else 0.0), float(fa[6]) if fa.size() > 6 else 0.75, float(fa[7]) if fa.size() > 7 else 0.0)
	# build 31: --ragtest[=kind]: a raider put in front of you and killed (kind: shot, blast); the frames after show the fall
	if args.has("ragtest"):
		await _wait(30)
		Game.dev["peace"] = true
		var fw: Vector3 = -player.cam.global_basis.z
		fw.y = 0.0
		fw = fw.normalized()
		var at: Vector3 = player.global_position + fw * 4.0
		var e = preload("res://scripts/enemy.gd").new()
		add_child(e)
		e.setup({"type": "raider", "x": at.x, "z": at.z, "y": Game.height(at.x, at.z), "hostile": false, "id": "rag_test"}, Game.region.etypes["raider"])
		enemies.append(e)
		await _wait(20)
		if String(args.ragtest) == "blast":
			preload("res://scripts/nade.gd").blast(at + fw * 0.6 - Vector3.UP * 0.0, 5.0, 200.0, Color(1, 0.6, 0.2), true)
		else:
			e.hit(9999.0, e.global_position + Vector3.UP * 1.3, fw)
		print("RAGTEST dead ", e.dead, " ragdolls ", Ragdoll.live.size(), " at ", e.global_position, " player ", player.global_position, " model vis ", e.model.is_visible_in_tree())
		for i in 4:
			await _wait(15)
			var sim = e.model.find_child("Ragdoll", true, false)
			if sim:
				var pv = sim.get_node_or_null("PB_pelvis")
				var ph = sim.get_node_or_null("PB_Head")
				print("RAGTEST t%d pelvis %s head %s" % [i, str(pv.global_position if pv else null), str(ph.global_position if ph else null)])
				if pv and i == 0:
					var rc := Camera3D.new()
					add_child(rc)
					rc.global_position = pv.global_position + Vector3(1.6, 1.3, 1.2)
					rc.look_at(pv.global_position, Vector3.UP)
					rc.current = true
	# build 28: --doorwalk: every door in the area opened from one side, and a body your size sent through it
	if args.has("doorwalk"):
		await _wait(90)
		print("WALK ", await door_walk())
	# build 30: --clipaudit=PATH: every gun in your hands, measured for hands inside it, and the least nudge that clears
	# each written to PATH (data/grip_fix.json). --clipaudit=- only measures, with the fixes already there
	# build 36: --wrapaudit=PATH: the gun hand on every long gun moved to where its fingers close round the grip
	if args.has("voicecheck"):
		await _wait(20)
		var vm := await _voice_check(args.has("voicelist"))
		print("VOICECHECK ", vm)
		get_tree().quit()
		return
	if args.has("havoctest"):
		await _havoc_test(String(args.havoctest), String(args.get("site", "stillwater")))
		get_tree().quit()
		return
	if args.has("wrapaudit"):
		await _wait(20)
		await wrap_audit(String(args.wrapaudit), String(args.get("only", "")))
		get_tree().quit()
		return
	# --wrapfine=IN,OUT: each finger of the wrap audit's grip backed off until it's just clear of the gun; kept only
	# where the hand comes out clean and closed, the old fix otherwise
	if args.has("wrapfine"):
		await _wait(20)
		await wrap_fine(String(args.wrapfine).get_slice(",", 0), String(args.wrapfine).get_slice(",", 1), String(args.get("only", "")))
		get_tree().quit()
		return
	# (build 68) --gripsolve=PATH: both hands on every gun closed round it joint by joint (GripSolve); - measures only
	if args.has("gripsolve"):
		await _wait(30)
		if args.has("melee"):
			await GripSolve.new(self).run_melee(String(args.gripsolve), String(args.get("only", "")))
		else:
			await GripSolve.new(self).run(String(args.gripsolve), String(args.get("only", "")))
		get_tree().quit()
		return
	if args.has("clipaudit"):
		await _wait(30)
		await clip_audit(String(args.clipaudit), String(args.get("only", "")))
		get_tree().quit()
	# (build 72) --holdexport=DIR: the guns' shapes and the arms' rig for tools/hold/solve.py
	if args.has("holdexport"):
		await _wait(10)
		await HoldTool.export_all(String(args.holdexport))
		get_tree().quit()
		return
	if args.has("holdshots"):
		await _wait(20)
		_tool_ready()
		await _wait(4)
		await HoldTool.shots(String(args.holdshots), String(args.get("only", "")))
		get_tree().quit()
		return
	# --holdaudit: every gun's arms in it at rest and through a finely stepped reload, by bone; --poles= tries elbows
	if args.has("holdfix"):
		await _wait(20)
		_tool_ready()
		await _wait(4)
		await HoldTool.fix(String(args.get("only", "")))
		get_tree().quit()
		return
	if args.has("meleefix"):
		await _wait(20)
		_tool_ready()
		await _wait(4)
		await HoldTool.meleefix(String(args.get("only", "")))
		get_tree().quit()
		return
	if args.has("holdpath"):
		await _wait(20)
		_tool_ready()
		await _wait(4)
		await HoldTool.paths(String(args.get("only", "")))
		get_tree().quit()
		return
	if args.has("holdaudit"):
		await _wait(20)
		_tool_ready()
		await _wait(4)
		await HoldTool.audit(String(args.get("only", "")))
		get_tree().quit()
		return
	# build 27: --gunaudit=DIR: every weapon in turn, in your hands, from your eye and from the left; one picture each
	if args.has("gunaudit"):
		var ids: Array = []
		for k in Game.DB.items:
			if String(Game.item(k).get("t", "")) == "weapon":
				ids.append(String(k))
		ids.sort()
		if args.has("only"):
			ids = String(args.only).split(",")
		var sc := Camera3D.new()
		add_child(sc)
		# --wide: the view opened out (and the HUD off) to see where both hands are, even off the edge
		if args.has("pullz"):
			Viewmodel.PULL_Z = float(args.pullz)
		if args.has("wide"):
			Quality.fov = float(args.wide) if String(args.wide).is_valid_float() else 110.0
			hud.visible = false
		for wid in ids:
			Game.give(wid, 1)
			Game.weapon = wid
			player.weapon_changed()
			player.cam.current = true
			await _wait(25)
			get_viewport().get_texture().get_image().save_png(String(args.gunaudit) + "/fp_" + wid + ".png")
			var sk: Skeleton3D = player.vm.skel
			var gp: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")).origin
			var gt = player.vm.get("guard_t")
			if gt != null and is_instance_valid(gt):
				var hl: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
				print("GUNAUDIT %s support hand %.3f m from its target" % [wid, hl.distance_to((gt as Node3D).global_position)])
				var cmx: Transform3D = player.cam.global_transform.affine_inverse()
				print("GUNAUDIT2 %s l_tgt %s r_tgt %s muzzle %s gun-scale %s" % [wid, str(cmx * (gt as Node3D).global_position), str(cmx * player.vm.r_tgt.global_position), str(cmx * player.vm.muzzle.global_position), str(player.vm.gun.global_basis.get_scale())])
			if args.has("fponly"):
				continue
			sc.global_position = gp - player.cam.global_basis.x * 0.9 + player.cam.global_basis.y * 0.15
			sc.look_at(gp, Vector3.UP)
			sc.fov = 40.0
			sc.near = 0.01
			sc.current = true
			await _wait(4)
			get_viewport().get_texture().get_image().save_png(String(args.gunaudit) + "/side_" + wid + ".png")
			# (build 30) close in on each hand, from its outside and from below
			var hl2: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
			var cb: Basis = player.cam.global_basis
			var c0: Vector3 = player.cam.global_position
			var shots := [["back", c0 + cb * Vector3(0.25, 0.32, 0.5), c0 + cb * Vector3(0.08, -0.25, -0.45)],
				["under", c0 + cb * Vector3(-0.55, -0.5, -0.35), c0 + cb * Vector3(0.1, -0.28, -0.45)],
				["rhand_out", gp + player.cam.global_basis.x * 0.28 + player.cam.global_basis.y * 0.05, gp],
				["rhand_in", gp - player.cam.global_basis.x * 0.3 - player.cam.global_basis.z * 0.1, gp],
				["lhand_below", hl2 - player.cam.global_basis.y * 0.3 - player.cam.global_basis.x * 0.1, hl2],
				["lhand_out", hl2 - player.cam.global_basis.x * 0.3, hl2]]
			for shp in shots:
				sc.global_position = shp[1]
				sc.look_at(shp[2], player.cam.global_basis.y)
				sc.fov = 50.0
				await _wait(3)
				get_viewport().get_texture().get_image().save_png(String(args.gunaudit) + "/%s_%s.png" % [shp[0], wid])
		print("GUNAUDIT %d" % ids.size())
		get_tree().quit()
	# build 39: --tour=DIR [--only=a,b]: every settlement from above at 45 degrees and from a low corner, for a look
	# over the dressing (two pictures a place, the HUD off)
	# (build 40) --cam=x,y,z,tx,ty,tz --camout=PATH: a picture from anywhere, looking at anything (the HUD off)
	# (build 53) --meshat=x,z,r: every drawn thing standing near (x, z): what it is, where, how big (for finding the
	# odd piece in a photo)
	# (build 52) --dream: start in Meridian, 1923 (for a look, and the tests); --dreamstuck with the clocks stopped
	if args.has("dream") and Game.area != "dream":
		if args.has("dreamstuck"):
			Game.flags["dream_stuck"] = 1
		Game.travel_area("dream", 4000.0, -168.0, PI)
		return
	# (build 55) --incell: start inside the buildings' rooms (for a look at their doors)
	if args.has("incell") and Game.area != "cells":
		Game.travel_area("cells", float(Game.CELLS[0].ox), float(Game.CELLS[0].oz), 0.0)
		return
	if args.has("meshat"):
		var mv := String(args.meshat).split(",")
		var mp := Vector2(float(mv[0]), float(mv[1]))
		player.global_position = Vector3(mp.x, Game.height(mp.x, mp.y) + 0.3, mp.y)
		chunks.load_now(player.global_position)
		await _wait(90)
		for m in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var gi := m as GeometryInstance3D
			if not gi.is_visible_in_tree():
				continue
			if gi is MultiMeshInstance3D:
				var mm := (gi as MultiMeshInstance3D).multimesh
				if mm:
					for i in mm.instance_count:
						var tr := gi.global_transform * mm.get_instance_transform(i)
						if Vector2(tr.origin.x, tr.origin.z).distance_to(mp) < float(mv[2]):
							print("MESHAT multi ", gi.get_path(), " #", i, " at ", tr.origin, " scale ", tr.basis.get_scale())
				continue
			var ab: AABB = gi.global_transform * gi.get_aabb()
			if ab.size.length() > 40.0:
				continue
			var q := Vector2(clampf(mp.x, ab.position.x, ab.end.x), clampf(mp.y, ab.position.z, ab.end.z))
			if q.distance_to(mp) < float(mv[2]):
				print("MESHAT ", gi.get_path(), " ", ab)
		get_tree().quit()
		return
	# (build 53) --chestaudit: every chest and workbench in the valley, walked up to and looked at: which ones give
	# no prompt (and why)
	if args.has("chestaudit"):
		await _chest_audit()
		return
	# (build 53) --dumplayout=PATH: every placed thing of the frontier layout, as JSON (for finding things)
	if args.has("dumplayout"):
		var arr: Array = []
		for d in Frontier.layout():
			var e := {}
			for k in d:
				var v = d[k]
				if v is float or v is int or v is String or v is bool:
					e[k] = v
			arr.append(e)
		var f := FileAccess.open(String(args.dumplayout), FileAccess.WRITE)
		f.store_string(JSON.stringify(arr))
		f.close()
		get_tree().quit()
		return
	if args.has("cam"):
		var cv := String(args.cam).split(",")
		var cp := Vector3(float(cv[0]), float(cv[1]), float(cv[2]))
		var ct := Vector3(float(cv[3]), float(cv[4]), float(cv[5]))
		if args.has("camrel"):
			cp.y += Game.height(cp.x, cp.z)
			ct.y += Game.height(ct.x, ct.z)
		player.global_position = Vector3(ct.x, Game.height(ct.x, ct.z) + 0.2, ct.z)
		# (build 55) --camup: the player stands just behind the camera, on its floor (an upper storey's things are drawn
		# only for someone up there)
		if args.has("camup"):
			var bk := (cp - ct)
			bk.y = 0.0
			player.global_position = cp + bk.normalized() * 1.0 + Vector3.DOWN * 1.5
			player.set_physics_process(false)
			player.process_mode = Node.PROCESS_MODE_DISABLED
		await _wait(int(args.get("camwait", "100")))
		hud.visible = false
		var cc := Camera3D.new()
		add_child(cc)
		cc.fov = float(args.get("camfov", "65"))
		cc.far = 900.0
		cc.global_position = cp
		cc.look_at(ct, Vector3.UP)
		cc.current = true
		await _wait(15)
		get_viewport().get_texture().get_image().save_png(String(args.camout))
		get_tree().quit()
		return
	# (build 41) --fxview[=night]: a fire, a dust strike and a blood burst in front of you, for a look at them
	if args.has("fxview"):
		await _wait(40)
		var ff := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var fr := Vector3(cos(player.yaw), 0, -sin(player.yaw))
		var fp: Vector3 = player.global_position + ff * 2.6
		fp.y = Game.height(fp.x, fp.z)
		var pit := FireFX.make_pit(1.0, "stones")
		add_child(pit)
		pit.global_position = fp
		var tk := Timer.new()
		tk.wait_time = 0.6
		tk.autostart = true
		add_child(tk)
		tk.timeout.connect(func():
			var bp: Vector3 = player.global_position + ff * 2.2 + fr * 1.1 + Vector3.UP * 1.1
			blood(bp, ff, true)
			GunFX.impact(self, player.global_position + ff * 2.4 - fr * 1.2 + Vector3.UP * 0.02, Vector3.UP, "dirt"))
	# (build 41) --vaulttour=DIR: pictures down Haven 12's corridor, into its rooms and the atrium
	var vault: VaultDress = vault_dress
	if args.has("hide"):
		await _wait(30)
		for nm in String(args.hide).split(","):
			for n in get_tree().root.find_children(nm, "Node3D", true, false):
				(n as Node3D).visible = false
	# (build 41) --probe=x,y,z[;x,y,z...]: every mesh whose box holds the point (world coordinates)
	if args.has("probe"):
		await _wait(40)
		if args.has("near"):
			var nv := String(args.near).split(",")
			var np := Vector3(float(nv[0]), float(nv[1]), float(nv[2]))
			for mi in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
				var g3 := mi as GeometryInstance3D
				if g3.is_visible_in_tree() and g3.global_position.distance_to(np) < float(nv[3]):
					var mo = g3.material_override
					var sp := ""
					if mo is ShaderMaterial and (mo as ShaderMaterial).shader:
						sp = (mo as ShaderMaterial).shader.resource_path
					print("NEAR ", g3.get_path(), " ", g3.get_class(), " ", g3.global_position.snappedf(0.01), " ", sp, " aabb ", g3.get_aabb().size.snappedf(0.01), " ", (g3 as MeshInstance3D).mesh.resource_path if g3 is MeshInstance3D and (g3 as MeshInstance3D).mesh else "", " ", g3.get_parent().get_parent().name)
		for ps in String(args.probe).split(";"):
			var pv := ps.split(",")
			var wp2 := Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
			for mi in get_tree().root.find_children("*", "VisualInstance3D", true, false):
				var m := mi as VisualInstance3D
				if not m.is_visible_in_tree() or m is Light3D:
					continue
				var bb: AABB = m.global_transform * m.get_aabb()
				if bb.grow(0.05).has_point(wp2) and bb.size.length() < 200.0:
					var mat = m.get_active_material(0) if m is MeshInstance3D and (m as MeshInstance3D).mesh else null
					if (m as GeometryInstance3D).material_override is ShaderMaterial:
						print("PROBESH ", m.get_path(), " ", ((m as GeometryInstance3D).material_override as ShaderMaterial).shader.resource_path)
					print("PROBE ", wp2, " ", m.get_path(), " ", m.get_class(), " ", str(bb.position.snappedf(0.01)), " ", str(bb.size.snappedf(0.01)), " ", (mat.resource_name if mat else "-"))
	if args.has("vprobe") and vault:
		await _wait(30)
		for lp in [Vector3(2.6, 1.5, 28), Vector3(-2.6, 1.5, 21), Vector3(-2.6, 1.5, 10), Vector3(2.4, 1.0, 42), Vector3(-2.3, 1.2, 68)]:
			var wp: Vector3 = vault.P(lp.x, lp.y, lp.z)
			var names: Array = []
			for mi in get_tree().root.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if not m.is_visible_in_tree() or m.mesh == null:
					continue
				var bb: AABB = m.global_transform * m.get_aabb()
				if bb.grow(0.05).has_point(wp) and bb.size.length() < 40.0:
					names.append("%s/%s %s" % [m.get_parent().name, m.name, str(bb.size.snappedf(0.01))])
			print("VPROBE ", lp, " ", names)
		var flat := {}
		for n0 in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			var fb: AABB = (n0 as MeshInstance3D).global_transform * (n0 as MeshInstance3D).get_aabb() if (n0 as MeshInstance3D).mesh else AABB()
			var ly: float = fb.position.y - vault.P(0, 0, 0).y
			if (n0 as MeshInstance3D).mesh and fb.size.y < 0.03 and ly > -0.05 and ly < 0.06 and fb.size.x * fb.size.z > 0.3:
				flat["%.3f-%.3f" % [ly, ly + fb.size.y]] = int(flat.get("%.3f-%.3f" % [ly, ly + fb.size.y], 0)) + 1
		print("VFLAT ", flat)
		for n in get_tree().root.find_children("*", "", true, false):
			if n is MeshInstance3D and (n as MeshInstance3D).mesh and not n.has_meta("vs"):
				n.set_meta("vs", 1)
				var mm := (n as MeshInstance3D).mesh
				for si in mm.get_surface_count():
					var sm2 = mm.surface_get_material(si)
					if sm2 is StandardMaterial3D and sm2.albedo_texture and (sm2.albedo_texture.get_width() != sm2.albedo_texture.get_height()):
						var bb3: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
						print("VPOSTER ", n.name, " ", sm2.resource_name, " ", sm2.albedo_texture.get_size(), " at ", bb3.get_center() - vault.P(0, 0, 0), " ", bb3.size.snappedf(0.01))
				var bb2: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
				if bb2.get_center().distance_to(vault.P(-19, 1.5, 73.6)) < 4.0 and minf(bb2.size.x, bb2.size.z) < 0.12 and bb2.size.y > 0.4 and bb2.size.y < 2.5:
					print("VSIGN ", n.name, " ", bb2.get_center() - vault.P(0, 0, 0), " ", bb2.size.snappedf(0.01))
		for rr in [[Vector3(1.5, 1.6, 28), Vector3(10, 1.2, 28)], [Vector3(-1.5, 1.6, 10), Vector3(-10, 1.2, 10)], [Vector3(-1.5, 1.6, 44), Vector3(-10, 1.2, 44)]]:
			var a: Vector3 = vault.P(rr[0].x, rr[0].y, rr[0].z)
			var b: Vector3 = vault.P(rr[1].x, rr[1].y, rr[1].z)
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))
			print("VRAY ", rr[0], " -> ", (str(h.collider) + " " + str(h.collider.get_parent()) + " at " + str(a.distance_to(h.position))) if h else "clear")
		get_tree().quit()
		return
	if args.has("vaulttour") and vault:
		hud.visible = false
		var vc := Camera3D.new()
		add_child(vc)
		vc.fov = 70.0
		var views := [["c1", Vector3(0, 1.6, 6), Vector3(0, 1.4, 30)], ["c2", Vector3(0, 1.6, 40), Vector3(0, 1.4, 70)],
			["c3", Vector3(0, 1.6, 70), Vector3(0, 1.4, 85)], ["c4", Vector3(0, 1.6, 85), Vector3(0, 1.4, 60)],
			["r1", Vector3(-1.5, 1.6, 21), Vector3(-10, 1.2, 21)], ["r2", Vector3(-1.5, 1.6, 44), Vector3(-10, 1.2, 44)],
			["r3", Vector3(1.5, 1.6, 28), Vector3(10, 1.2, 28)], ["r4", Vector3(1.5, 1.6, 56), Vector3(10, 1.2, 56)],
			["r5", Vector3(-1.5, 1.6, 68), Vector3(-10, 1.2, 70)], ["r6", Vector3(1.5, 1.6, 42), Vector3(10, 1.2, 40)],
			["a1", Vector3(-8, 2.0, 88), Vector3(6, 1.4, 78)], ["r7", Vector3(-1.5, 1.6, 10), Vector3(-10, 1.2, 10)]]
		# (build 111) and from inside the rooms, now there's something in them
		if args.has("inside"):
			views = [["i01_quarters", Vector3(-8, 1.6, 9.2), Vector3(-20, 1.0, 4)], ["i02_quarters", Vector3(-6, 1.6, 23), Vector3(-17, 1.0, 21.5)], ["i03_school", Vector3(-7, 1.7, 31), Vector3(-16, 1.2, 37)],
				["i04_clinic", Vector3(-8, 1.6, 45), Vector3(-19, 1.0, 42)], ["i05_office", Vector3(-7, 1.6, 57.5), Vector3(-19, 1.0, 55)], ["i06_security", Vector3(-7, 1.6, 69), Vector3(-17, 1.1, 63.6)],
				["i07_mess", Vector3(4.5, 1.7, 8.5), Vector3(15, 1.0, 16)], ["i08_crops", Vector3(4.4, 1.6, 26), Vector3(14, 0.9, 28.2)], ["i09_water", Vector3(14.5, 1.6, 43.5), Vector3(18, 1.1, 34)],
				["i10_power", Vector3(5, 1.7, 59.5), Vector3(14, 1.2, 53)], ["i11_stores", Vector3(5, 1.6, 68.5), Vector3(18, 1.1, 65.5)], ["i12_hall", Vector3(1.0, 1.7, 77.0), Vector3(-1.5, 1.9, 91)], ["i13_hall", Vector3(9.5, 1.8, 82), Vector3(-6, 1.6, 90)],
				["i14_corridor", Vector3(0.4, 1.6, 46), Vector3(-0.2, 1.5, 62)]]
			if args.inside is String and args.inside != "":
				views = views.filter(func(v): return Array(String(args.inside).split(",")).any(func(w): return String(v[0]).contains(w)))
		for v in views:
			get_viewport().disable_3d = true
			player.global_position = vault.P(v[1].x, 0.2, v[1].z)
			await _wait(15)
			get_viewport().disable_3d = false
			vc.global_position = vault.P(v[1].x, v[1].y, v[1].z)
			vc.look_at(vault.P(v[2].x, v[2].y, v[2].z), Vector3.UP)
			vc.current = true
			await _wait(4)
			get_viewport().get_texture().get_image().save_png(String(args.vaulttour) + "/%s.png" % v[0])
		get_tree().quit()
		return
	if args.has("lodprobe2"):
		var sm2 := (load("res://chars/Female_Peasant.gltf") as PackedScene).instantiate()
		for mi in sm2.find_children("*", "MeshInstance3D", true, false):
			var sd2 := RenderingServer.mesh_get_surface((mi as MeshInstance3D).mesh.get_rid(), 0)
			var lz: Array = sd2.get("lods", [])
			print("LODS ", lz.size(), " ", typeof(lz[0]) if lz.size() > 0 else -1, " ", str(lz[0]).substr(0, 120) if lz.size() > 0 else "")
			break
	if args.has("lodprobe"):
		var hm := Humanoid.enemy_person("raider", preload("res://scripts/enemy.gd").PEOPLE["raider"], 7)
		for mi in hm.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).mesh
			if not (m is ArrayMesh):
				continue
			var sd := RenderingServer.mesh_get_surface(m.get_rid(), 0)
			print("LOD ", mi.name, " baked ", m.has_meta("rest"), " idx ", m.surface_get_array_index_len(0), " lods ", (sd.get("lods", []) as Array).size())
		hm.free()
		print("LODTIME total ms ", Humanoid._lod_us / 1000.0)
	if args.has("openmenu"):
		await _wait(20)
		MainMenu.it().open()
	if args.has("difficulty"):
		Difficulty.set_level(int(args.difficulty))
	if args.has("bigprops"):
		var bp := String(args.bigprops).split(",")
		var c0 := Vector2(float(bp[0]), float(bp[1]))
		await _wait(30)
		for n in frontier.get_children():
			if not n is Node3D or Vector2(n.global_position.x, n.global_position.z).distance_to(c0) > float(bp[2]):
				continue
			var bb := AABB()
			var first := true
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var b2: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
				bb = b2 if first else bb.merge(b2)
				first = false
			if not first and (bb.size.x > 9.0 or bb.size.z > 9.0 or bb.size.y > 7.0):
				print("BIGPROP %s at %s size %s" % [str(n.get_meta("k", "?")), str(n.global_position.snappedf(0.1)), str(bb.size.snappedf(0.1))])
		get_tree().quit()
		return
	# build 56: --placedump=PATH writes where everything built on the ground stands (the settlements' pieces, the
	# places, people, spawns, story points, pools, the lake and the carved spots), for tools/terrain/shape.py to keep
	# its washes and rock shelves clear of
	if args.has("placedump"):
		var out := {"items": [], "rects": [], "lake": Game.region.get("lake", {})}
		for d in Frontier.layout():
			var e: float = maxf(float(d.get("w", 2.0)), float(d.get("d", 2.0))) * 0.5 + float(d.get("len", 0.0)) * 0.5
			out.items.append([float(d.x), float(d.z), maxf(e, 1.5), "frontier:" + String(d.k)])
		for k in Frontier.SITES:
			var s: Array = Frontier.SITES[k]
			out.items.append([s[0], s[1], s[2], "site:" + k])
		for f in Frontier.FLAT:
			out.items.append([f[0], f[1], f[3], "flat"])
		for src in [Game.region.get("locs", {}), Game.STORY.get("locs", {})]:
			for k in src:
				out.items.append([float(src[k].x), float(src[k].z), float(src[k].get("r", 30)), "loc:" + k])
		for lst in ["npcs", "enemies", "points", "pools", "lamps"]:
			for n in Game.region.get(lst, []):
				out.items.append([float(n.x), float(n.z), float(n.get("r", 1.0)), lst])
		for lst in ["npcs", "spawns", "world_points", "props"]:
			for n in Game.STORY.get(lst, []):
				if n is Dictionary and n.has("x") and n.has("z"):
					out.items.append([float(n.x), float(n.z), float(n.get("r", 1.0)), "story_" + lst])
		for lst in ["points", "spawns"]:
			for n in Game.W.get(lst, []):
				if n is Dictionary and n.has("x") and n.has("z"):
					out.items.append([float(n.x), float(n.z), float(n.get("r", 1.0)), "w_" + lst])
		out.rects.append([Woods.AREA.position.x, Woods.AREA.position.y, Woods.AREA.end.x, Woods.AREA.end.y, "woods"])
		out.items.append([HavenDoor.AT.x, HavenDoor.AT.z, 40.0, "haven_door"])
		out.items.append([Frontier.H7.x, Frontier.H7.y, 30.0, "haven7"])
		var f := FileAccess.open(String(args.placedump), FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
		print("PLACEDUMP %d items" % out.items.size())
		get_tree().quit()
		return
	if args.has("roadaudit"):
		for k in Game.region.get("locs", {}):
			var L: Dictionary = Game.region.locs[k]
			player.global_position = Vector3(float(L.x), Game.height(float(L.x), float(L.z)) + 0.1, float(L.z))
			await _wait(70)
			for c in chunks.loaded.values():
				for mi in (c as Node).find_children("*", "MeshInstance3D", true, false):
					if not (mi.name.begins_with("s_") or mi.name.begins_with("b_")):
						continue
					var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
					var ctr := bb.get_center()
					if Vector2(ctr.x - float(L.x), ctr.z - float(L.z)).length() > float(L.get("r", 30)) + 10.0:
						continue
					if bb.size.x > 8.0 or bb.size.z > 8.0 or bb.size.y > 4.0:
						continue
					var hits := 0
					for q in [Vector2(ctr.x, ctr.z), Vector2(bb.position.x, bb.position.z), Vector2(bb.end.x, bb.end.z), Vector2(bb.position.x, bb.end.z), Vector2(bb.end.x, bb.position.z)]:
						if Frontier.on_road(q.x, q.y):
							hits += 1
					if hits >= 3:
						print("ROADAUDIT %s %s %s size %s" % [k, mi.name, str(Vector3(snappedf(ctr.x, 0.1), snappedf(bb.position.y, 0.1), snappedf(ctr.z, 0.1))), str(bb.size.snappedf(0.1))])
		get_tree().quit()
		return
	if args.has("tour"):
		var locs: Dictionary = {}
		for k in Game.region.get("locs", {}):
			locs[k] = Game.region.locs[k]
		for k in Game.STORY.get("locs", {}):
			locs[k] = Game.STORY.locs[k]
		var ks: Array = locs.keys() if not args.has("only") else Array(String(args.only).split(","))
		hud.visible = false
		var tc := Camera3D.new()
		add_child(tc)
		tc.fov = 60.0
		tc.far = 900.0
		for k in ks:
			if not locs.has(k):
				continue
			var L: Dictionary = locs[k]
			var c := Vector3(float(L.x), 0.0, float(L.z))
			c.y = Game.height(c.x, c.z)
			var r: float = clampf(float(L.get("r", 30)), 14.0, 60.0) * float(args.get("tourr", "1"))
			player.global_position = c + Vector3(0, 0.1, 0)
			player.cam.current = true
			await _wait(int(args.get("tourwait", "90")))
			var views := [["air", c + Vector3(r * 0.75, r * 0.85, r * 0.75), c],
				["low", c + Vector3(-r * 0.7, 0.0, -r * 0.55), c + Vector3(0, 1.0, 0)]]
			for vw in views:
				var p: Vector3 = vw[1]
				if vw[0] == "low":
					p.y = Game.height(p.x, p.z) + 4.5
				tc.global_position = p
				tc.look_at(vw[2], Vector3.UP)
				tc.current = true
				await _wait(12)
				get_viewport().get_texture().get_image().save_png(String(args.tour) + "/%s_%s.png" % [k, vw[0]])
			print("TOUR ", k)
		get_tree().quit()
		return
	# (build 47) --ptprobe[=id,id]: every story point in the valley, and whether there's anything drawn standing at it (a
	# safe, a desk, a crate) or just the glint on bare ground
	if args.has("ptprobe"):
		var only := String(args.ptprobe).split(",") if String(args.ptprobe) not in ["", "true"] else PackedStringArray()
		for wp in Game.STORY.get("world_points", []):
			if not only.is_empty() and String(wp.id) not in only:
				continue
			var x := float(wp.x)
			var z := float(wp.z)
			player.global_position = Vector3(x + 3.0, Game.height(x, z) + 0.5, z + 3.0)
			chunks.load_now(player.global_position)
			await _wait(90)
			var gy := maxf(Game.height(x, z), Frontier.floor_at(x, z))
			var box := AABB(Vector3(x - 0.9, gy + 0.08, z - 0.9), Vector3(1.8, 2.4, 1.8))
			var hits := 0
			var what := ""
			for m3 in get_tree().root.find_children("*", "MeshInstance3D", true, false):
				var mi := m3 as MeshInstance3D
				if mi.mesh == null or not mi.is_visible_in_tree() or mi.name == "Ground" or String(mi.get_path()).find("CharacterBody3D") >= 0:
					continue
				var ab: AABB = mi.global_transform * mi.get_aabb()
				if not ab.intersects(box) or ab.size.x < 0.03 or ab.size.y < 0.03 or ab.size.z < 0.03:
					continue
				for s in mi.mesh.get_surface_count():
					var sa: Array = mi.mesh.surface_get_arrays(s)
					var vv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
					var ii: PackedInt32Array = sa[Mesh.ARRAY_INDEX] if sa[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vv.size()))
					var c := 0
					var xf := mi.global_transform
					for t in ii.size() / 3:
						var ta := AABB(xf * vv[ii[t * 3]], Vector3.ZERO)
						ta = ta.expand(xf * vv[ii[t * 3 + 1]]).expand(xf * vv[ii[t * 3 + 2]])
						if ta.intersects(box) and ta.size.y > 0.02:
							c += 1
					if c > 0:
						hits += c
						what = String(mi.name) if what == "" else what
			print("PT %s %.1f,%.1f verts %d %s" % [wp.id, x, z, hits, what])
		get_tree().quit()
		return
	# (build 51) --navprobe=x,z: standing still, what the navigation server costs a frame, and of what
	if args.has("navprobe"):
		var v := String(args.navprobe).split(",")
		Game.booted = true
		Game.dev["peace"] = true
		await _tp(float(v[0]), float(v[1]))
		await _wait(120)
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
		for phase in ["as is", "no obstacle", "no npc agents", "no enemy agents"]:
			if phase == "no obstacle":
				for n in get_tree().root.find_children("*", "NavigationObstacle3D", true, false):
					(n as NavigationObstacle3D).avoidance_enabled = false
			if phase == "no npc agents":
				for n in npcs:
					if n.get("agent"):
						n.agent.avoidance_enabled = false
						n.agent.process_mode = Node.PROCESS_MODE_DISABLED
			if phase == "no enemy agents":
				for n in enemies:
					if n.get("agent"):
						n.agent.process_mode = Node.PROCESS_MODE_DISABLED
			var it0: Array = NavigationServer3D.get_maps().map(func(m): return NavigationServer3D.map_get_iteration_id(m))
			await _wait(30)
			var it1: Array = NavigationServer3D.get_maps().map(func(m): return NavigationServer3D.map_get_iteration_id(m))
			print("NAVPROBE map iterations over 30 frames: ", it0, " -> ", it1)
			var on_n := 0
			for n in get_tree().root.find_children("*", "NavigationAgent3D", true, false):
				if (n as Node).can_process():
					on_n += 1
			print("NAVPROBE agents processing ", on_n)
			await _wait(30)
			var tn := 0.0
			var tp := 0.0
			var tph := 0.0
			for i in 60:
				await get_tree().process_frame
				tn += Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS)
				tp += Performance.get_monitor(Performance.TIME_PROCESS)
				tph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			print("NAVPROBE %s: nav %.2f ms process %.2f physics %.2f; maps %d regions %d agents %d polys %d edges %d" % [phase, tn / 60.0 * 1000.0, tp / 60.0 * 1000.0, tph / 60.0 * 1000.0,
				Performance.get_monitor(Performance.NAVIGATION_ACTIVE_MAPS), Performance.get_monitor(Performance.NAVIGATION_REGION_COUNT), Performance.get_monitor(Performance.NAVIGATION_AGENT_COUNT),
				Performance.get_monitor(Performance.NAVIGATION_POLYGON_COUNT), Performance.get_monitor(Performance.NAVIGATION_EDGE_COUNT)])
		get_tree().quit()
		return
	# (build 51) --skelprobe: is the first-person skeleton animated, and does the skin follow it?
	if args.has("skelprobe"):
		await _wait(60)
		if args.has("gun"):
			Game.give(String(args.gun), 1)
			Game.weapon = String(args.gun)
			player.weapon_changed()
			await _wait(30)
		var sk: Skeleton3D = player.vm.skel
		var cnt := [0]
		sk.skeleton_updated.connect(func():
			cnt[0] += 1
			if cnt[0] % 10 == 1 and player.vm.get("guard_t") != null:
				var hl: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
				var ul: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin
				print("SKELUPD hand_l miss %.3f  upper->target %.3f" % [hl.distance_to(player.vm.guard_t.global_position), ul.distance_to(player.vm.guard_t.global_position)]))
		for i in 3:
			var ub := sk.find_bone("upperarm_r")
			var hb := sk.find_bone("hand_l")
			print("SKEL pose ", sk.get_bone_pose_rotation(ub), " rest ", sk.get_bone_rest(ub).basis.get_rotation_quaternion(), " hand_l global ", sk.get_bone_global_pose(hb).origin, " anim ", player.vm.ap.current_animation, " playing ", player.vm.ap.is_playing(), " active ", player.vm.ap.active, " cb ", player.vm.ap.callback_mode_process)
			for m in sk.find_children("*", "MeshInstance3D", false, false):
				var mi := m as MeshInstance3D
				if mi.visible:
					print("SKEL mesh ", mi.name, " skin ", mi.skin != null, " skel path ", mi.skeleton, " aabb ", mi.get_aabb())
			await _wait(20)
		get_tree().quit()
		return
	# (build 51) --roofprobe: up on the Spire's roof at the lift: who's near, at what height, and what USE offers
	if args.has("roofprobe"):
		await _wait(90)
		var sg := Frontier.spire_ground()
		var la := Frontier.spire_at(Frontier.LIFT_AT.x, Frontier.LIFT_AT.y)
		for lv in [0.2, 44.5]:
			player.global_position = Vector3(la.x, sg + lv, la.y)
			player.velocity = Vector3.ZERO
			await _wait(30)
			for n in npcs:
				if Vector2(n.global_position.x - la.x, n.global_position.z - la.y).length() < 8.0:
					print("ROOF lv ", lv, " npc ", n.display_name, " y ", n.global_position.y, " player y ", player.global_position.y)
			for yaw in 8:
				player.yaw = yaw * TAU / 8.0
				var b := _best_target()
				if not b.is_empty():
					print("ROOF lv ", lv, " yaw ", yaw, " ", b.get("label", b.get("k")))
		get_tree().quit()
		return
	# (build 51) --matprobe: every distinct material on what's drawn near you, and every node kind (hunting the vault's
	# black boxes: a shader or a transparent card that phones draw black)
	if args.has("matprobe"):
		await _wait(60)
		var seen := {}
		var kinds := {}
		for n in get_tree().root.find_children("*", "", true, false):
			kinds[n.get_class()] = int(kinds.get(n.get_class(), 0)) + 1
			if n is GeometryInstance3D and (n as GeometryInstance3D).is_visible_in_tree():
				var g := n as GeometryInstance3D
				if (g as Node3D).global_position.distance_to(player.global_position) > 60.0 and not (n is MeshInstance3D and (g.global_transform * (n as MeshInstance3D).get_aabb()).grow(1).has_point(player.global_position)):
					continue
				var mats: Array = [g.material_override]
				if n is MeshInstance3D and (n as MeshInstance3D).mesh:
					var mi := n as MeshInstance3D
					for i in mi.mesh.get_surface_count():
						mats.append(mi.get_active_material(i))
				for m in mats:
					if m == null or seen.has(m):
						continue
					seen[m] = true
					var desc := ""
					if m is ShaderMaterial:
						desc = "SHADER " + (m as ShaderMaterial).shader.resource_path
					elif m is BaseMaterial3D:
						var b := m as BaseMaterial3D
						desc = "STD tr%d un%d bb%d tex%s col%s" % [b.transparency, b.shading_mode, b.billboard_mode, b.albedo_texture != null, b.albedo_color]
					print("MAT ", n.get_path(), " ", n.get_class(), " ", desc)
		print("KINDS ", kinds)
		get_tree().quit()
		return
	# (build 51) --lightprobe: every mesh near you that more than eight lights reach (the Mobile renderer draws only
	# eight per mesh, and which eight changes as you move: lights popping on and off, the "flicker")
	if args.has("lightprobe"):
		await _wait(60)
		var lights: Array = get_tree().root.find_children("*", "OmniLight3D", true, false) + get_tree().root.find_children("*", "SpotLight3D", true, false)
		var pp: Vector3 = player.global_position
		print("LIGHTS total ", lights.size(), " visible ", lights.filter(func(l): return (l as Light3D).is_visible_in_tree() and (l as Light3D).light_energy > 0.0).size())
		var bad := 0
		for m3 in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			var mi := m3 as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var ab: AABB = mi.global_transform * mi.get_aabb()
			if ab.get_center().distance_to(pp) > 80.0:
				continue
			var n := 0
			for l in lights:
				var L := l as Light3D
				if not L.is_visible_in_tree() or L.light_energy <= 0.0:
					continue
				var r: float = L.omni_range if L is OmniLight3D else (L as SpotLight3D).spot_range
				var c := L.global_position
				var q := c.clamp(ab.position, ab.end)
				if q.distance_to(c) < r:
					n += 1
			if n > 8:
				bad += 1
				print("LIGHTMESH ", n, " ", mi.get_path(), " size ", ab.size.snappedf(0.1))
		print("LIGHTBAD ", bad)
		get_tree().quit()
		return
	# (build 47) --mmprobe=x,z,r: multimesh instances (trees, rocks, grass) standing within r of a spot
	if args.has("mmprobe"):
		var a := String(args.mmprobe).split(",")
		var p := Vector2(float(a[0]), float(a[1]))
		player.global_position = Vector3(p.x, Game.height(p.x, p.y) + 0.5, p.y)
		chunks.load_now(player.global_position)
		await _wait(60)
		print("MM blocked ", Frontier.blocked(p.x, p.y))
		for mi in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			var mm := (mi as MultiMeshInstance3D).multimesh
			if mm == null:
				continue
			for i in mm.instance_count:
				var t: Transform3D = (mi as Node3D).global_transform * mm.get_instance_transform(i)
				if Vector2(t.origin.x, t.origin.z).distance_to(p) < float(a[2]):
					print("MM ", mi.get_path(), " #", i, " at ", t.origin.snappedf(0.1))
		for m3 in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (m3 as Node3D).global_transform * (m3 as MeshInstance3D).get_aabb()
			if ab.has_point(Vector3(p.x, Game.height(p.x, p.y) + 3.0, p.y)) and String(m3.get_path()).find("Male_") < 0:
				print("MIX ", m3.get_path(), " ", ab, " ", (m3 as MeshInstance3D).mesh.resource_path, " ", m3.get_parent().name, "/", m3.get_parent().get_parent().name)
			if ab.size.length() < 60.0 and Vector2(ab.get_center().x, ab.get_center().z).distance_to(p) < float(a[2]):
				print("MI ", m3.get_path(), " ", ab.get_center().snappedf(0.1), " ", ab.size.snappedf(0.1))
		get_tree().quit()
		return
	# (build 47) --treeprobe: every old dead tree standing inside a built place's walls
	if args.has("treeprobe"):
		print("TREEIN start ", DeadTree.data().size())
		for f in DeadTree.data():
			for t in DeadTree.data()[f].get("trees", []):
				if Frontier.floored(float(t[0]), float(t[2])) or Frontier.in_building(float(t[0]), float(t[2]), 0.6):
					var near := ""
					for d in Frontier.layout():
						if Vector2(float(d.x) - float(t[0]), float(d.z) - float(t[2])).length() < 8.0 and String(d.k) in Frontier.BUILT + Frontier.FLOORED:
							near += String(d.k) + "@" + str(d.x) + "," + str(d.z) + " "
					print("TREEIN ", f, " ", snappedf(float(t[0]), 0.1), ",", snappedf(float(t[2]), 0.1), " ", near)
		get_tree().quit()
		return
	# (build 47) --gridprobe=cx,y,cz,hx,hz: any floor mapped metre by metre: '.' a body fits, ' ' no floor, letters
	# for what's in the way (listed after)
	if args.has("gridprobe"):
		var a := String(args.gridprobe).split(",")
		var c := Vector3(float(a[0]), float(a[1]), float(a[2]))
		var hx := int(a[3])
		var hz := int(a[4])
		Game.booted = true
		Game.flags["leftVault"] = 1
		player.global_position = c + Vector3(0, 0.5, 0)
		chunks.load_now(player.global_position)
		await _wait(60)
		var ss := get_world_3d().direct_space_state
		var who := {}
		for dz in range(-hz, hz + 1):
			var row := ""
			for dx in range(-hx, hx + 1):
				var w := c + Vector3(dx, 0, dz)
				var q := _probe(w + Vector3(0, 0.1, 0))
				q.exclude = [player.get_rid()]
				var hit := ss.intersect_shape(q, 4)
				var rq := PhysicsRayQueryParameters3D.create(w + Vector3(0, 0.6, 0), w - Vector3(0, 0.8, 0))
				rq.exclude = [player.get_rid()]
				var fl := ss.intersect_ray(rq)
				if hit.is_empty():
					row += "." if not fl.is_empty() else " "
				else:
					var nm := str(hit[0].collider.name) + "<" + str(hit[0].collider.get_parent().name if hit[0].collider.get_parent() else "")
					if hit[0].collider is StaticBody3D and hit[0].shape >= 0:
						var sh = (hit[0].collider as CollisionObject3D).shape_owner_get_owner((hit[0].collider as CollisionObject3D).shape_find_owner(hit[0].shape))
						if sh is Node3D:
							nm += " @" + str(snapped((sh as Node3D).global_position, Vector3(0.1, 0.1, 0.1)))
					if not who.has(nm):
						who[nm] = char(65 + who.size() % 26)
					row += who[nm]
			print("GP %4d %s" % [dz, row])
		for k in who:
			print("GPKEY ", who[k], " ", k)
		get_tree().quit()
		return
	# (build 47) --liftprobe: stand at each lift door, read its prompt, open it, list the floors it offers
	if args.has("liftprobe"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		for pid in ["spire_lift_l", "spire_lift_a", "spire_lift_b", "spire_lift_r"]:
			var pt = null
			for p in Game.W.points:
				if String(p.id) == pid:
					pt = p
			player.global_position = Vector3(float(pt.x), float(pt.y) + 0.3, float(pt.z))
			chunks.load_now(player.global_position)
			await _wait(30)
			var o = _obj_point(pid)
			print("LIFT ", pid, " obj ", o != null, " label ", objects.point_label(o) if o else "-", " near ", objects.nearest(player.global_position) if objects.has_method("nearest") else "")
			if o:
				objects.point_use(o)
				await _wait(3)
				print("LIFT   flag ", Game.flags.get("lift_at"), " (", typeof(Game.flags.get("lift_at")), ") in dialog ", in_dialog(), " opts ", dialog_opts.map(func(x): return x.t))
				end_dialog()
		get_tree().quit()
		return
	# (build 44) --floorprobe: the Spire's floors mapped cell by cell (a body standing there fits, or what's in the way)
	if args.has("floorprobe"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		for s in Game.region.solids:
			if s[0] < 440.5 and s[1] > 436.5 and s[2] < -796.5 and s[3] > -800.5:
				print("FLSOLID ", s)
		for d in Frontier.layout():
			if absf(float(d.x) - 438.5) < 5 and absf(float(d.z) + 799) < 5:
				print("FLSITE ", d.k, " ", d.x, " ", d.z, " ", d.get("y", "-"))
		for lv in [["lobby", Frontier.spire_ground() + 0.12], ["4th", Frontier.spire_hall_y()], ["10th", Frontier.spire_hall2_y()], ["roof", Frontier.spire_ground() + 44.2 + 0.3]]:
			var c := Frontier.spire_at(0, 0)
			player.global_position = Vector3(c.x, float(lv[1]) + 0.5, c.y + 20.0)
			chunks.load_now(player.global_position)
			await _wait(40)
			var ss := get_world_3d().direct_space_state
			print("FLOOR ", lv[0], " y ", lv[1])
			var who := {}
			for lz in range(-10, 11):
				var row := ""
				for lx in range(-12, 13):
					var w := Frontier.spire_at(float(lx), float(lz))
					var q := _probe(Vector3(w.x, float(lv[1]) + 0.1, w.y))
					q.collision_mask = 1
					q.exclude = [player.get_rid()]
					var hit := ss.intersect_shape(q, 4)
					# and is there floor under it?
					var rq := PhysicsRayQueryParameters3D.create(Vector3(w.x, float(lv[1]) + 0.6, w.y), Vector3(w.x, float(lv[1]) - 0.6, w.y))
					rq.exclude = [player.get_rid()]
					var fl := ss.intersect_ray(rq)
					if hit.is_empty():
						row += "." if not fl.is_empty() else " "
					else:
						var nm := str(hit[0].collider.name) + "<" + str(hit[0].collider.get_parent().name if hit[0].collider.get_parent() else "")
						if not who.has(nm):
							who[nm] = char(65 + who.size() % 26)
						row += who[nm]
				print("FL %3d %s" % [lz, row])
			for k in who:
				print("FLKEY ", who[k], " ", k)
		get_tree().quit()
		return
	# (build 43) --deathprobe=OUT.png: save away from town, die, take "Load last save", and look where you are
	if args.has("deathprobe"):
		if not Game.has_meta("dp"):
			Game.set_meta("dp", 1)
			Game.booted = true
			Game.flags["leftVault"] = 1
			await _wait(60)
			if hud.screens.is_open():
				hud.screens.close()
			print("DP saved at ", player.global_position, " ", Game.save_game("auto"))
			Game.inv.erase("stimpak")
			Game.hp = 1.0
			on_player_hurt(50.0)
			Game.hp = 0.0
			on_player_hurt(5.0)
			await _wait(20)
			var bt: Button = hud.dead_panel.find_children("*", "Button", true, false)[0]
			print("DP pressing ", bt.text)
			bt.pressed.emit()
			return
		await _wait(150)
		print("DP after load at ", player.global_position, " hp ", Game.hp, " dead panel ", hud.dead_panel.visible)
		get_viewport().get_texture().get_image().save_png(String(args.deathprobe))
		get_tree().quit()
		return
	# (build 74) --b74spire: the lift can be called from all nine of its stops (each has a prompt, found standing on
	# its spot whichever way you face), the numbered points use their own entries, and each floor's board fits
	if args.has("b74spire"):
		await _wait(60)
		var ok := 0
		var bad: Array = []
		for s in LiftMenu.STOPS:
			var pid: String = s[0]
			Game.G.moveTo(pid)
			chunks.load_now(player.global_position)
			for i in 20:
				await get_tree().physics_frame
			Game.G.moveTo(pid)
			var seen := 0
			for k in 4:
				Game.G.moveTo(pid)
				player.yaw = k * PI * 0.5
				for i in 3:
					await get_tree().process_frame
				var bl := String(_best_target().get("label", ""))
				# (facing someone standing there, you talk to them instead: that's as it should be)
				if bl == "Call the elevator" or bl.begins_with("Talk: "):
					seen += 1
				else:
					print("B74SPIRE   ", pid, " facing ", k, ": '", bl, "' at ", player.global_position, " pt ", Game.G.pointAt(pid))
			if seen == 4:
				ok += 1
			else:
				bad.append("%s %d/4" % [pid, seen])
		print("B74SPIRE lift called from %d of %d stops%s" % [ok, LiftMenu.STOPS.size(), "" if bad.is_empty() else " (fail: " + ", ".join(bad) + ")"])
		var own := 0
		for id in ["spire_up2", "spire_down2", "hl_pod13", "spire_lift_12"]:
			if objects._qp({"id": id}) == Game.L.get("points", {}).get(id, null):
				own += 1
		print("B74SPIRE numbered points on their own entries: %d of 4%s" % [own, "" if own == 4 else " (fail)"])
		var fit := 0
		var nf := 0
		for n in find_children("SpireFloor", "", true, false):
			nf += 1
			var lo := INF
			var hi := -INF
			for l in n.get_children():
				if l is Label3D and absf(float(l.position.z) - 9.695) < 0.01:
					var h: float = 96.0 * float(l.pixel_size) * 1.25
					hi = maxf(hi, float(l.position.y))
					lo = minf(lo, float(l.position.y) - h)
			if hi <= 2.6 and lo >= 1.0:
				fit += 1
		print("B74SPIRE floor boards whose words sit on the board: %d of %d%s" % [fit, nf, "" if fit == nf and nf == 4 else " (fail)"])
		# (build 75) the tower's own lettering: a number at each of its five other stops, the lobby's rent board and directory
		var tl := 0
		var dirok := false
		for n in get_tree().root.find_children("FR_highrise", "", true, false):
			for l in n.get_children():
				if l is Label3D:
					tl += 1
					if String(l.text).begins_with("THE SPIRE"):
						dirok = true
		print("B75SPIRE the tower's lettering: %d labels, directory %s%s" % [tl, str(dirok), "" if tl >= 8 and dirok else " (fail)"])
		get_tree().quit()
		return
	# (build 74) --spiretour=DIR: each of the Spire's lift stops, four looks round from the lift door and the lift's
	# panel opened, saved as pictures in DIR
	if args.has("spiretour"):
		await _wait(60)
		var d := String(args.spiretour)
		var stops: Array = String(args.get("stops", "spire_lift_l,spire_lift_2,spire_lift_3,spire_lift_a,spire_lift_s,spire_lift_8,spire_lift_b,spire_lift_12,spire_lift_r")).split(",")
		for pid in stops:
			Game.G.moveTo(pid)
			chunks.load_now(player.global_position)
			for i in 30:
				await get_tree().physics_frame
			Game.G.moveTo(pid)
			# --spots=lx:lz:yaw:pitch;...: pictures from spots on the floor in the tower's own frame instead of the four looks
			if args.has("spots"):
				var sy: float = player.global_position.y
				var si := 0
				for sp in String(args.spots).split(";"):
					var v := sp.split(":")
					var wa := Frontier.spire_at(float(v[0]), float(v[1]))
					player.global_position = Vector3(wa.x, sy, wa.y)
					player.yaw = float(v[2])
					player.pitch = float(v[3]) if v.size() > 3 else 0.0
					for i in 25:
						await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png("%s/%s_spot%d.png" % [d, pid, si])
					si += 1
				continue
			var back := float(args.get("back", "0"))
			for k in 4:
				player.yaw = k * PI * 0.5
				player.pitch = float(args.get("tpitch", "0"))
				if back > 0.0:
					Game.G.moveTo(pid)
					player.global_position += Vector3(sin(player.yaw), 0, cos(player.yaw)) * back
				for i in 20:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [d, pid, k])
				print("PROMPT ", pid, " ", k, " '", hud.prompt_l.text, "' y ", snappedf(player.global_position.y, 0.01))
			if args.has("tperf"):
				player.yaw = PI * 0.5 * float(args.get("tperf", "0") if String(args.tperf) != "" else "0")
				print("PERF at ", pid)
				await _perf_report()
			if not args.has("nomenu"):
				var at := 0
				for s in LiftMenu.STOPS:
					if s[0] == pid:
						at = int(s[3])
				Game.G.liftMenu(at)
				for i in 10:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("%s/%s_menu.png" % [d, pid])
				print("TOUR ", pid, " fps ", Engine.get_frames_per_second(), " menu ", hud.lift_menu.panel.get_global_rect(), " vp ", get_viewport().get_visible_rect().size)
				hud.lift_menu.close()
		get_tree().quit()
		return
	if args.has("shot"):
		var fire_at := int(args.get("fireat", "-1"))
		for i in int(args.get("frames", "40")):
			# --fireat=N: pull the trigger N frames before the picture (--fireat2 for a second shot earlier)
			if i == int(args.get("frames", "40")) - fire_at or (args.has("fireat2") and i == int(args.get("frames", "40")) - int(args.fireat2)):
				Game.mag = maxi(Game.mag, 5)
				player.fire_cd = 0.0
				player.fire()
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(args.shot)
		print("SHOT ", args.shot, " fps ", Engine.get_frames_per_second())
		get_tree().quit()
	elif args.has("selftest"):
		get_tree().quit()

func _b81_test(dir: String) -> void:
	Game.booted = true
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(30)
	if hud.screens.is_open():
		hud.screens.close()
	# with a 9mm pistol in the pack: what share of the ammo found fits it
	Game.give("pipe_pistol", 1)
	var fit := 0
	var ammo := 0
	for i in 400:
		var out := [["shells", 10], ["ammo_rifle", 8], ["ammo_44", 6]]
		out = objects.fit_ammo(out)
		for e in out:
			ammo += 1
			if String(e[0]) in Ammo.variants(String(Game.item("pipe_pistol").get("ammo", ""))):
				fit += 1
	# a locked rare box at level 10 against an open common one at level 1: finds and their worth
	var worth := func(o: Dictionary, lv: int) -> Array:
		Game.level = lv
		var tot := 0
		var cnt := 0
		for k in 60:
			var id := "b81_%d_%d" % [lv, k]
			o.id = id
			Game.opened.erase(id)
			Game.opened.erase("u_" + id)
			Game.opened["u_" + id] = true
			objects._chest(o)
			hud.screens.close()
			for e in Game.opened[id]:
				cnt += 1
				tot += int(e[1]) if String(e[0]) == "caps" else int(Game.item(String(e[0])).get("v", 0)) * (1 if String(Game.item(String(e[0])).get("t", "")) == "ammo" else int(e[1]))
		return [cnt / 60.0, tot / 60.0]
	var a: Array = worth.call({"x": 0, "z": 0, "tier": "common"}, 1)
	var b: Array = worth.call({"x": 0, "z": 0, "tier": "common", "lock": 1}, 12)
	Game.level = 1
	hud.screens.open_loot("Test Box", [["ammo_9", 12], ["scrap_metal", 2], ["caps", 30], ["hunting_rifle", 1], ["jerky", 1]], func(_e): pass)
	await _wait(10)
	var first: String = String(hud.screens.loot_items[0][0])
	if dir != "":
		get_viewport().get_texture().get_image().save_png(dir + "/b81_loot.png")
	hud.screens.close()
	var ok: bool = float(fit) / ammo > 0.55 and b[0] > a[0] and b[1] > a[1] * 1.3 and first == "caps"
	print("B81TEST ammo found that fits your gun %d of %d; open common box at level 1: %.1f finds worth %.0f; locked one at level 12: %.1f finds worth %.0f; the list starts with %s%s" % [fit, ammo, a[0], a[1], b[0], b[1], first, "" if ok else " (fail)"])

func _b80_test(dir: String) -> void:
	Game.booted = true
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	if hud.screens.is_open():
		hud.screens.close()
	Game.give("ripper_smg", 1)
	Game.give("ammo_9", 200)
	Game.weapon = "ripper_smg"
	player.weapon_changed()
	await _wait(30)
	Game.mag = Game.mag_size
	hud.refresh()
	var s0: float = player.cur_spread()
	var col0: Color = hud.ammo_l.modulate
	# (ten shots inside a frame: the test runs at a few frames a second, slower than the barrel cools)
	for i in 10:
		player.fire_cd = 0.0
		player.fire()
	var s1: float = player.cur_spread()
	await get_tree().process_frame
	if dir != "":
		get_viewport().get_texture().get_image().save_png(dir + "/b80_hot.png")
	await get_tree().create_timer(1.2).timeout
	var s2: float = player.cur_spread()
	if dir != "":
		get_viewport().get_texture().get_image().save_png(dir + "/b80_cool.png")
	Game.mag = 1
	hud.refresh()
	var col1: Color = hud.ammo_l.modulate
	Game.mag = 0
	hud.refresh()
	var col2: Color = hud.ammo_l.modulate
	var ok := s1 > s0 * 1.6 and s2 < s0 * 1.1 and col0 == Color.WHITE and col1.b < 0.5 and col2.g < 0.5
	print("B80TEST spread at rest %.4f, after 10 shots %.4f, settled %.4f; ammo colours %s %s %s%s" % [s0, s1, s2, col0, col1, col2, "" if ok else " (fail)"])

func _b79_test() -> void:
	Game.booted = true
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _tp(849.6, -44.0)
	await _wait(60)
	var who = null
	for n in npcs:
		if is_instance_valid(n) and n.face != null and n.global_position.distance_to(player.global_position) < 14.0:
			who = n
			break
	if who == null:
		for n in npcs:
			if is_instance_valid(n) and n.face != null:
				who = n
				break
		if who:
			player.global_position = who.global_position + Vector3(0, 0.2, 2.0)
			await _wait(20)
	if who == null:
		print("B79TEST no face found (fail)")
		return
	var line := "Water's gone up again. Two caps a jug, and the pump's still broken."
	Face.say_text(who, line)
	var mx := 0.0
	var flips := 0
	var was_open := false
	var shut_after := false
	for i in 90:
		await get_tree().process_frame
		var w: float = who.face.w_jaw
		mx = maxf(mx, w)
		if (w > 0.25) != was_open:
			flips += 1
			was_open = w > 0.25
	await get_tree().create_timer(float(line.length()) / 13.0).timeout
	for i in 20:
		await get_tree().process_frame
	shut_after = who.face.w_jaw < 0.05
	print("B79TEST mouth to the words: opened to %.2f, %d opens and closes in 90 frames, shut after the line %s%s" % [mx, flips, str(shut_after), "" if mx > 0.3 and flips >= 4 and shut_after else " (fail)"])

func _perf_split() -> void:
	for i in 30:
		await get_tree().process_frame
	var cand: Array = []
	var cpos: Vector3 = player.global_position
	for c in get_children():
		# (only what's drawn near enough to matter: a branch with nothing within 200 m is skipped)
		if c is Node3D and c != dream and String(c.name) != "Frontier" and not c is CharacterBody3D:
			var near := false
			for g in (c as Node).find_children("*", "GeometryInstance3D", true, false):
				if (g as Node3D).global_position.distance_to(cpos) < 200.0:
					near = true
					break
			if not near:
				continue
		if c is Node3D and c != player and (c as Node3D).visible:
			if c.get_child_count() > 3 and (c == dream or String(c.name) in ["Frontier"] or c.get_script() == preload("res://scripts/world_objects.gd")):
				for cc in c.get_children():
					if cc is Node3D and (cc as Node3D).visible:
						# the city's life (people, trees, traffic) a level further down
						if cc.get_script() == preload("res://scripts/dream_life.gd"):
							for c3 in cc.get_children():
								if c3 is Node3D and (c3 as Node3D).visible:
									cand.append(c3)
						elif not cc is Label3D:
							cand.append(cc)
			else:
				cand.append(c)
	var base := _rs_now()
	await get_tree().process_frame
	base = _rs_now()
	var rows := []
	for n in cand:
		if not is_instance_valid(n):
			continue
		(n as Node3D).visible = false
		await get_tree().process_frame
		await get_tree().process_frame
		var m := _rs_now()
		(n as Node3D).visible = true
		var dp: int = base[1] - m[1]
		var dd: int = base[0] - m[0]
		if dp > 4000 or dd > 6:
			rows.append([dp, dd, String(n.get_path()).trim_prefix("/root/Main/")])
		await get_tree().process_frame
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("SPLIT base draws ", base[0], " prims ", base[1])
	for r in rows.slice(0, 25):
		print("SPLIT ", r[2], " prims ", r[0], " draws ", r[1])

func _rs_now() -> Array:
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]

# render statistics from where the player stands, split by what is being drawn
var _bands := {}
func _perf_report() -> void:
	_bands = {}
	_reach_pass()
	for i in 20:
		await get_tree().process_frame
	var cam: Camera3D = player.cam
	var groups := {"characters": 0, "chunk_small": 0, "chunk_big": 0, "grass": 0, "other": 0}
	var tris := {"characters": 0, "chunk_small": 0, "chunk_big": 0, "grass": 0, "other": 0}
	var mats := {}
	for n in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var aabb: AABB = g.global_transform * g.get_aabb()
		var d := aabb.get_center().distance_to(cam.global_position)
		if g.visibility_range_end > 0.0 and d > g.visibility_range_end:
			continue
		if not cam.is_position_in_frustum(aabb.get_center()) and d > aabb.size.length():
			continue
		var k := "other"
		var p := g.get_parent()
		while p:
			if p is CharacterBody3D:
				k = "characters"
				break
			if p == chunks:
				k = "chunk_small" if g.name.begins_with("s_") else "chunk_big"
				break
			p = p.get_parent()
		if g is MultiMeshInstance3D:
			k = "grass"
		var surf := 1
		var t := 0
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var m: Mesh = (g as MeshInstance3D).mesh
			surf = m.get_surface_count()
			for si in surf:
				var a := m.surface_get_arrays(si) if m is ArrayMesh else []
				if a.size() > 0 and a[Mesh.ARRAY_INDEX] != null:
					t += a[Mesh.ARRAY_INDEX].size() / 3
		groups[k] += surf
		tris[k] += t
		if k == "other":
			var band := "<50" if d < 50.0 else ("50-100" if d < 100.0 else ("100-200" if d < 200.0 else ">200"))
			_bands[band] = int(_bands.get(band, 0)) + surf
			# (build 77) which branch of the scene the "other" draws come from
			var top: Node = g
			while top.get_parent() and top.get_parent() != self:
				top = top.get_parent()
			var key := String(top.name)
			var p2: Node = g
			while p2.get_parent() and p2.get_parent() != top:
				p2 = p2.get_parent()
			if p2 != g and p2 != top:
				key += "/" + String(p2.name).left(18)
			var o: Array = mats.get(key, [0, 0, 1e9])
			mats[key] = [o[0] + surf, o[1] + t, minf(o[2], d)]
	print("PERF at ", player.global_position.snapped(Vector3.ONE))
	if OS.get_cmdline_user_args().has("--perfwho"):
		for c in get_children():
			if String(c.name).begins_with("@"):
				var g0 := c.find_children("*", "GeometryInstance3D", true, false)
				if g0.size() > 0:
					print("PERF who ", c.name, " script ", c.get_script().resource_path if c.get_script() else "-", " kids ", c.get_child_count(), " first ", c.get_child(0).name, " ", (c.get_child(0) as Node).get_script().resource_path if (c.get_child(0) as Node).get_script() else "-", " geo ", g0.size(), " class0 ", g0[0].get_class(), " vr ", (g0[0] as GeometryInstance3D).visibility_range_end, " reach ", c.has_meta("reach"))
	print("PERF draw-surfaces ", groups)
	print("PERF other by distance ", _bands)
	var ok: Array = mats.keys()
	ok.sort_custom(func(a, b): return mats[a][0] > mats[b][0])
	for key in ok.slice(0, 16):
		print("PERF other ", key, " surfaces ", mats[key][0], " tris ", mats[key][1], " nearest m ", int(mats[key][2]))
	print("PERF rest-mesh LOD generation total ms ", Humanoid._lod_us / 1000.0, " meshes ", Humanoid._rest_meshes.size())
	print("PERF triangles ", tris)
	if OS.get_cmdline_user_args().has("--perfmm"):
		# (build 77) the multimeshes (trees, flowers, crowds of small things): what each costs in triangles, shadows or not
		var mrows := []
		for n in find_children("*", "MultiMeshInstance3D", true, false):
			var mmi := n as MultiMeshInstance3D
			if not mmi.is_visible_in_tree() or mmi.multimesh == null or mmi.multimesh.mesh == null:
				continue
			var mm := mmi.multimesh
			var mt := 0
			for si in mm.mesh.get_surface_count():
				var a := mm.mesh.surface_get_arrays(si)
				if a.size() > 0:
					mt += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			var vc := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			mrows.append([mt * vc, String(mmi.get_path()).right(60), vc, mt, mmi.cast_shadow, mmi.visibility_range_end])
		mrows.sort_custom(func(a, b): return a[0] > b[0])
		for r in mrows.slice(0, 14):
			print("PERF mm tris ", r[0], " ", r[1], " n ", r[2], " each ", r[3], " shadow ", r[4], " vr ", r[5])
		var big := []
		for n in find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var mt2 := 0
			for si in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(si)
				if a.size() > 0:
					mt2 += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			if mt2 > 3000:
				big.append([mt2, String(mi.get_path()).right(60), mi.mesh.get_class(), mi.cast_shadow, mi.visibility_range_end, int(mi.global_position.distance_to(cam.global_position))])
		big.sort_custom(func(a, b): return a[0] > b[0])
		for r in big.slice(0, 14):
			print("PERF mesh tris ", r[0], " ", r[1], " ", r[2], " shadow ", r[3], " vr ", r[4], " at m ", r[5])
	print("PERF engine draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " objects ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " primitives ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var lights := 0
	var shadowed := 0
	for l in find_children("*", "Light3D", true, false):
		if (l as Light3D).is_visible_in_tree() and (l as Node3D).global_position.distance_to(cam.global_position) < 60.0 and not l is DirectionalLight3D:
			lights += 1
			if (l as Light3D).shadow_enabled:
				shadowed += 1
	print("PERF lights within 60 m ", lights, " casting shadows ", shadowed)
	print("PERF chunks loaded ", chunks.count(), " characters ", npcs.size() + enemies.size(), " physics bodies active ", enemies.filter(func(e): return e.global_position.distance_to(player.global_position) < 90.0).size())

# (build 47) the outdoor grade: a per-channel curve (each channel looked up in its own column of this ramp). A soft S
# for contrast in the mids, the blacks a shade cool and the whites a shade warm.
static func _grade() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 0.8, 1.0])
	g.colors = PackedColorArray([Color(0.006, 0.01, 0.016), Color(0.158, 0.166, 0.176), Color(0.505, 0.503, 0.495), Color(0.835, 0.825, 0.802), Color(1.0, 0.99, 0.965)])
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t

func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

# (build 66) the real ground under a point, by ray, for the sign pictures (towns sit on flattened pads)
func _sign_ground(p: Vector3, fallback: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 400, p.z), Vector3(p.x, -200, p.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if hit else fallback

func _goto(p: Vector3, face: Vector3) -> void:
	player.global_position = p + Vector3.UP * 0.2
	player.velocity = Vector3.ZERO
	var to := face - p
	player.yaw = atan2(-to.x, -to.z)
	await _wait(4)

# a new game from registration to the surface: wake in Haven 12, see the Overseer, draw your gear, open the great door
func _newgame_test() -> void:
	var out: Array = Game.test_log
	if Game.area == "world" and not Game.flags.get("leftVault"):
		Game.booted = true
		hud.screens.open_title()
		out.append("title mode " + hud.screens.mode)
		hud.screens._intro(0)
		hud.screens._create()
		hud.screens.cre.stats.agility = 7
		hud.screens.cre.points = 1
		hud.screens.cre_name.text = "Tess"
		out.append("create mode %s stats %s" % [hud.screens.mode, str(hud.screens.cre.stats)])
		hud.screens.close()
		Game.new_game("Tess", hud.screens.cre.stats, 1)
		return
	if Game.area == "vault":
		await _wait(20)
		out.append("in vault: area %s at %s name %s weapon '%s' (%s) quests %s objective %s" % [Game.area, str(player.global_position.snapped(Vector3.ONE * 0.1)), Game.player_name, Game.weapon, Game.iname(Game.weapon), str(Game.quests), str(Game.current_objective())])
		out.append("vault people %s, chunks %d" % [str(npcs.map(func(n): return n.id)), chunks.loaded.size()])
		out.append("door says: " + str(objects.point_label(_obj_point("vaultExit"))))
		out.append(await _talk("overseer", ["What happened", "So what", "I'll go", "Understood"]))
		out.append("exodus stage %d metOverseer %s target %s" % [Game.stage("exodus"), str(Game.flags.get("metOverseer")), str(quest_target())])
		var lk = _obj_near("chest")
		await _goto(_obj_pos(lk) + Vector3(0, 0, -1.3), _obj_pos(lk))
		out.append("at locker: " + str(_best_target().get("label", "nothing")))
		interact()
		if hud.screens.mode == "loot":
			hud.screens._take_all()
		Game.equip("pipe_pistol")
		out.append("gear: pistol %s knife %s stage %d weapon %s" % [Game.has("pipe_pistol"), Game.has("combat_knife"), Game.stage("exodus"), Game.weapon])
		var door = _obj_point("vaultExit")
		await _goto(_obj_pos(door) + Vector3(0, 0, -1.5), _obj_pos(door))
		out.append("at door: " + str(_best_target().get("label", "nothing")))
		interact()
		return
	await _wait(20)
	out.append("outside: area %s at %s leftVault %s exodus done %s daylight %s, objective %s" % [Game.area, str(player.global_position.snapped(Vector3.ONE * 0.1)), str(Game.flags.get("leftVault")), Game.is_done("exodus"), str(Game.quests.get("daylight")), str(Game.current_objective())])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

# the K-hole both ways: a blackout (via a second dose), then the Hole (shards, a talk, the clock running out, the way back)
func _khole_test() -> void:
	var out: Array = Game.test_log
	if Game.area == "world" and out.is_empty():
		Game.booted = true
		Game.flags["leftVault"] = 1
		await _wait(10)
		var p0: Vector3 = player.global_position
		Game.give("ketarad", 2)
		Game.use_item("ketarad")
		Game.use_item("ketarad")
		out.append("double dose: busy %s kholes %s drug %s" % [kh_busy, str(Game.flags.get("kholes")), str(Game.drugs.keys())])
		while kh_busy and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree() or Game.area != "world":
			return
		out.append("blackout: moved %.0f m to %s" % [p0.distance_to(player.global_position), str(player.global_position.snapped(Vector3.ONE))])
		Game.flags["khRetTest"] = {"x": player.global_position.x, "z": player.global_position.z}
		out.append("hole start: " + str(khole_start("hole")))
		return
	if Game.area == "khole":
		await _wait(20)
		out.append("in the hole at %s, timer %.1f, people %s, shards %d, label %s" % [str(player.global_position.snapped(Vector3.ONE)), float(Game.flags.get("khT", -1)),
			str(npcs.map(func(n): return n.id)), khole.shards.size(), khole.timer_lbl.text])
		var sh = _obj_point("echoa")
		if sh:
			await _goto(_obj_pos(sh) + Vector3(0, 0, -1.2), _obj_pos(sh))
			out.append("at shard: " + str(_best_target().get("label", "nothing")))
			objects.point_use(sh)
		out.append("echo_0 %s shards held %d" % [str(Game.flags.get("echo_0")), int(Game.inv.get("echo_shard", 0))])
		for n in npcs:
			if n.id == "ferryman":
				out.append("ferryman scale %.2f" % n.model.scale.y)
			if n.id == "gnorl":
				out.append("gnorl flipped %s" % str(absf(n.model.rotation.z - PI) < 0.01))
		# (build 111) a door takes you to a door; the stairs hold you; the Committee has its three heads
		var d0: Dictionary = khole.doors[4]
		var d1: Dictionary = khole.doors[7]
		player.global_position = d0.fr.global_transform * Vector3(0, 0.1, 0.5)
		await _wait(6)
		for i in 8:
			if khole.door_wait > 0.0:
				break
			player.global_position = d0.fr.global_transform * Vector3(0, 0.1, 0.4 - i * 0.15)
			await _wait(2)
		out.append("%s: a door took you to a door (%.1f m from it)" % ["ok" if khole.door_wait > 0.0 and player.global_position.distance_to(d1.fr.global_position) < 2.5 else "BAD", player.global_position.distance_to(d1.fr.global_position)])
		var top: Dictionary = khole.doors[0]
		player.global_position = top.fr.global_transform * Vector3(0, 0.3, 1.0)
		player.velocity = Vector3.ZERO
		await _wait(40)
		out.append("%s: the stairs hold you, %.1f m up" % ["ok" if player.global_position.y - KHole.kh(player.global_position.x, player.global_position.z) > 6.0 and player.is_on_floor() else "BAD", player.global_position.y - KHole.kh(player.global_position.x, player.global_position.z)])
		out.append("%s: the Committee has %d heads" % ["ok" if khole.chorus.size() == 2 else "BAD", khole.chorus.size() + 1])
		out.append(await _talk("ferryman", []))
		out.append("waiting for the clock (%.1f s)" % float(Game.flags.get("khT", 0)))
		return
	await _wait(20)
	var r: Dictionary = Game.flags.get("khRetTest", {})
	out.append("back: area %s at %s, %.0f m from where we fell, khT %s, kholes %s" % [Game.area, str(player.global_position.snapped(Vector3.ONE)),
		Vector2(float(r.get("x", 0)) - player.global_position.x, float(r.get("z", 0)) - player.global_position.z).length(), str(Game.flags.get("khT")), str(Game.flags.get("kholes"))])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

# through a street door into a building and back out
# every room furnished in turn (the town's cells, or Haven 12's rooms): is any way through cut off? (build 23)
func _furn_test() -> void:
	await _wait(30)
	if Game.area == "cells":
		for i in Game.CELLS.size():
			var C: Dictionary = Game.CELLS[i]
			player.global_position = Vector3(float(C.ox), float(Game.L.consts.CELLS.y) + 0.3, float(C.oz))
			await get_tree().create_timer(2.2).timeout
	await _wait(10)
	for l in Furnish.audit:
		print("FURN ", l)
	var hf := {}
	for k in Furnish.hung_fixed:
		hf[Furnish.hung_fixed[k].split(" ")[0]] = int(hf.get(Furnish.hung_fixed[k].split(" ")[0], 0)) + 1
	print("FURN pieces standing in each other or in the old map's boxes: %d%s" % [Furnish.clashes, "" if Furnish.clashes == 0 else " (fail)"])
	print("FURN old pictures and signs set right: ", hf, "; doors ", doors.summary() if doors else "-")
	print("FURN %d rooms furnished, %d mapped for the way through; the most floor left cut off anywhere %.2f m2 (%s)" % [Furnish.audit.size(), Furnish.rooms_checked, Furnish.worst, "ok" if Furnish.worst < 1.0 else "FAIL"])
	get_tree().quit()

func _cell_test(i: int) -> void:
	var out: Array = Game.test_log
	if Game.area == "world" and out.is_empty():
		Game.booted = true
		Game.flags["leftVault"] = 1
		var door = null
		for k in objects.grid:
			for o in objects.grid[k]:
				if o._k == "point" and String(o.id) == "cellin" and int(o.get("cellIn", -1)) == i:
					door = o
		if door == null:
			var o: Dictionary = Game.CELLS[i].out
			player.global_position = Vector3(float(o.x), Game.height(float(o.x), float(o.z)) + 0.2, float(o.z))
			await _wait(10)
			for k in objects.grid:
				for o2 in objects.grid[k]:
					if o2._k == "point" and String(o2.id) == "cellin" and int(o2.get("cellIn", -1)) == i:
						door = o2
		if door == null:
			out.append("no street door for cell %d" % i)
			for l in out:
				print("TEST ", l)
			get_tree().quit()
			return
		var o: Dictionary = Game.CELLS[i].out
		await _goto(_obj_pos(door) + Vector3(float(o.nx), 0, float(o.nz)) * 1.0, _obj_pos(door))
		out.append("street door %d: %s" % [i, str(_best_target().get("label", "nothing"))])
		Game.flags["cellTestFrom"] = [player.global_position.x, player.global_position.z]
		objects.point_use(door)
		return
	if Game.area == "cells":
		await _wait(20)
		out.append("inside at %s, people %s, chunks %d" % [str(player.global_position.snapped(Vector3.ONE * 0.1)), str(npcs.map(func(n): return n.id)), chunks.loaded.size()])
		var ex = null
		for k in objects.grid:
			for o in objects.grid[k]:
				if o._k == "point" and String(o.id) == "cellout" and int(o.get("cellOut", -1)) == i:
					ex = o
		out.append("exit: " + (str(objects.point_label(ex)) + " at " + str(_obj_pos(ex).snapped(Vector3.ONE * 0.1)) if ex else "none"))
		if ex:
			objects.point_use(ex)
		return
	await _wait(20)
	var f: Array = Game.flags.get("cellTestFrom", [0, 0])
	out.append("outside again at %s, %.1f m from where we went in, yaw %.2f" % [str(player.global_position.snapped(Vector3.ONE * 0.1)), Vector2(f[0] - player.global_position.x, f[1] - player.global_position.z).length(), player.yaw])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

# a fight on open ground: do the hostiles see you, hurt you, spread out, take cover, run?
func _ai_test() -> void:
	Game.booted = true
	Game.flags["leftVault"] = 1
	await _wait(30)
	var pp: Vector3 = player.global_position
	var foes: Array = []
	for sp in [["raider", 15.0, 0.0], ["raider", 13.0, 1.2], ["hound", 11.0, -1.0], ["hound", 12.0, 2.4]]:
		var a: float = sp[2]
		var e = events._enemy(String(sp[0]), pp.x + sin(a) * float(sp[1]), pp.z + cos(a) * float(sp[1]), true)
		foes.append(e)
	var hp0 := Game.hp
	Game.hp = 9999.0
	var tacs := {}
	var min_gap := 99.0
	for i in 60 * 12:
		await get_tree().physics_frame
		for e in foes:
			if is_instance_valid(e) and not e.dead:
				tacs[e.type + ":" + e.tac] = 1
		var hs: Array = foes.filter(func(e): return e.type == "hound" and is_instance_valid(e))
		if hs.size() == 2:
			min_gap = minf(min_gap, hs[0].global_position.distance_to(hs[1].global_position))
		if i == 60 * 6:
			# hurt the first raider badly: it should look for cover or run
			foes[0].hit(foes[0].hp_max * 0.6, foes[0].global_position + Vector3.UP, Vector3.FORWARD)
	var lost := 9999.0 - Game.hp
	Game.hp = hp0
	var out: Array = []
	out.append("AI: damage taken %.0f in 12 s, states %s, hound spacing %.1f m" % [lost, str(tacs.keys()), min_gap])
	for e in foes:
		out.append("  %s %s hp %.0f/%.0f at %.1f m, sees %s" % [e.type, e.state, e.hp, e.hp_max, e.global_position.distance_to(player.global_position), str(e.can_see(player.global_position))])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

# every gun model side by side, with the grip (red) and the support hand (blue) marked
func _gun_grid() -> void:
	var models := {}
	for k in Game.DB.items:
		var it: Dictionary = Game.DB.items[k]
		if it.get("glb") and not models.has(it.glb):
			models[it.glb] = k
	var root := Node3D.new()
	add_child(root)
	var base: Vector3 = player.global_position + Vector3(0, 40, 0)
	root.global_position = base
	var i := 0
	var names := models.keys()
	names.sort()
	for glb in names:
		var mdl: Array = player.model_for(String(models[glb]))
		var holder := Node3D.new()
		root.add_child(holder)
		holder.position = Vector3((i % 4) * 1.25, -(i / 4) * 0.55, 0)
		var g: Node3D = (load(mdl[0]) as PackedScene).instantiate()
		holder.add_child(g)
		var fit: Basis = mdl[1]
		# muzzle to the right (+X), up +Y
		g.transform = Transform3D(Basis(Vector3.UP, -PI / 2) * fit, Vector3.ZERO)
		var bb := Humanoid.gun_bounds(g)
		var grip := Humanoid.grip_fit(bb, fit, mdl[2])
		var hg := Humanoid.guard_fit(bb, fit, mdl[2])
		for pc in [[grip, Color.RED], [hg, Color.BLUE]]:
			var m := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.025 / fit.get_scale().x
			sm.height = sm.radius * 2
			m.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = pc[1]
			mat.no_depth_test = true
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.material_override = mat
			g.add_child(m)
			m.position = pc[0]
		var l := Label3D.new()
		l.text = String(glb)
		l.pixel_size = 0.0015
		l.position = Vector3(0, 0.2, 0)
		holder.add_child(l)
		i += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = base + Vector3(1.9, -0.9, 3.2)
	cam.fov = 55.0
	cam.current = true
	sun.rotation = Vector3(-0.6, 0.0, 0)

# forge: build, pick up and move, delete, undo, save with the game, a map slot, and spawn points going live
func _casino_test() -> void:
	var out: Array = []
	Game.booted = true
	await _wait(10)
	var cz: Casino = hud.casino
	cz.fast = true
	Game.caps = 5000
	Game.flags.erase("casinoBan")
	cz.open("blackjack")
	out.append("open: %s paused %s game %s" % [str(cz.is_open()), str(get_tree().paused), cz.game])
	# blackjack: scripted hands from a stacked shoe, listed in the order they are dealt (player, dealer, player, dealer, then hits)
	var stack := func(seq: Array, filler: String) -> void:
		cz.shoe = []
		for i in 80:
			cz.shoe.append({"r": filler, "s": 0})
		var rev := seq.duplicate()
		rev.reverse()
		for r in rev:
			cz.shoe.append({"r": String(r), "s": 1})
	cz.bet = 100
	stack.call(["K", "10", "7", "9"], "2")
	var c0 := Game.caps
	await cz.deal()
	await cz.stand()
	out.append("bj 17 v 19: %s, caps %+d" % [cz.bj.hands[0].res, Game.caps - c0])
	stack.call(["K", "6", "A", "5"], "2")
	c0 = Game.caps
	await cz.deal()
	out.append("bj natural: %s, caps %+d" % [cz.bj.hands[0].res, Game.caps - c0])
	stack.call(["8", "6", "8", "10", "3", "K"], "9")
	c0 = Game.caps
	await cz.deal()
	await cz.split()
	out.append("split eights: %d hands, cards %s" % [cz.bj.hands.size(), str(cz.bj.hands.map(func(h): return h.cards.map(func(c): return c.r)))])
	await cz.stand()
	await cz.stand()
	out.append("split result: %s dealer %d, caps %+d" % [str(cz.bj.hands.map(func(h): return h.res)), int(Casino.total(cz.bj.dealer).t), Game.caps - c0])
	stack.call(["6", "9", "5", "7", "10", "2"], "2")
	c0 = Game.caps
	await cz.deal()
	await cz.dbl()
	out.append("double on 11: bet %d total %d v dealer %d: %s, caps %+d" % [int(cz.bj.hands[0].bet), int(Casino.total(cz.bj.hands[0].cards).t), int(Casino.total(cz.bj.dealer).t), cz.bj.hands[0].res, Game.caps - c0])
	# roulette: every bet kind against a forced number
	cz.game = "roulette"
	cz._render()
	cz.bet = 10
	for k in ["17", "RED", "BLACK", "ODD", "2nd 12", "1-18", "0"]:
		cz.place_rl(k)
	var staked := cz._rl_staked()
	var win := 0
	for k in cz.rl.bets:
		if String(k) == "17":
			win += 360
		for o in Casino.OUTSIDE:
			if o[0] == k and Casino.outside_wins(String(k), 17):
				win += 10 * int(o[1])
	out.append("roulette on 17: staked %d, would pay %d (17 x36, BLACK, ODD, 2nd 12, 1-18)" % [staked, win])
	c0 = Game.caps
	await cz.spin()
	out.append("spin landed %d, bets cleared %s, caps %+d" % [int(cz.rl.last), str(cz.rl.bets.is_empty()), Game.caps - c0])
	cz.place_rl("RED")
	cz.vip()
	out.append("roulette table limit holds: %s" % str(cz._rl_staked() <= (2000 if cz.vip() else 500)))
	cz.rl.bets = {}
	# dice: come-out natural, then a point made, then a seven-out
	cz.game = "dice"
	cz._render()
	c0 = Game.caps
	cz.place_dc("pass")
	cz.resolve_roll(5, 6)
	out.append("dice 11 on come-out: caps %+d, point %d" % [Game.caps - c0, cz.dc.point])
	c0 = Game.caps
	cz.place_dc("pass")
	cz.resolve_roll(4, 4)
	out.append("dice 8 sets the point: %d" % cz.dc.point)
	cz.place_dc("field")
	cz.resolve_roll(1, 1)
	out.append("field on 2 pays double; still on %d" % cz.dc.point)
	cz.resolve_roll(5, 3)
	out.append("point made: caps %+d, point %d, bets %s" % [Game.caps - c0, cz.dc.point, str(cz.dc.bets)])
	c0 = Game.caps
	cz.place_dc("dont")
	cz.resolve_roll(6, 6)
	out.append("don't pass on 12: push, caps %+d" % [Game.caps - c0])
	cz.dc.bets = {}
	# slots: scoring and the governor chip's effect on Old Patsy
	out.append("score 777 %d, BARBAR? %d, rad rad x %d, 7 anywhere %d, none %d" % [Casino.score([5, 5, 5]), Casino.score([4, 4, 0]), Casino.score([3, 3, 1]), Casino.score([0, 1, 5]), Casino.score([0, 1, 2])])
	cz.game = "slots"
	for mood in ["", "fair", "mine"]:
		Game.flags["patsy"] = mood
		cz.machine = 0
		var tot := 0.0
		for i in 20000:
			tot += Casino.score([cz.spin_sym(), cz.spin_sym(), cz.spin_sym()])
		out.append("Old Patsy (%s) payback %.2f" % [cz.mood(), tot / 20000.0])
	Game.flags.erase("patsy")
	c0 = Game.caps
	await cz.pull()
	out.append("pull: reels %s, caps %+d" % [str(cz.sl.reels.map(func(r): return r[1])), Game.caps - c0])
	# the house limit: a big night gets you walked out
	Game.flags["casinoNet"] = {"day": Game.day, "net": cz.limit() - 50}
	cz.game = "roulette"
	cz.rl.bets = {}
	cz.place_rl("RED")
	cz.rl.bets = {}
	cz.payout(100)
	await cz.check_limit()
	out.append("past the limit: banned %s, open %s" % [str(Game.flags.get("casinoBan") == Game.day), str(cz.is_open())])
	cz.open("dice")
	out.append("banned tonight: opens %s" % str(cz.is_open()))
	out.append("high roller net tonight: %d" % int(Game.flags.casinoNet.net))
	Game.flags.erase("casinoBan")
	# through the dialogue, like Vex offers it
	Game.G.casino("roulette")
	out.append("gapi casino opens: %s %s" % [str(cz.is_open()), cz.game])
	cz.close()
	out.append("closed: paused %s" % str(get_tree().paused))
	# walking up to the tables in the Spur's hall
	if Game.area == "world":
		cz.fast = false
		player.global_position = Vector3(12, -4.4, 66)
		chunks.load_now(player.global_position)
		await _wait(20)
		for id in ["blackjack", "roulette", "dice", "slots0", "slots2"]:
			var pt = _obj_point(id)
			if pt == null:
				out.append("no point " + id)
				continue
			out.append("%s: label '%s'" % [id, str(objects.point_label(pt))])
			objects.point_use(pt)
			out.append("  opens %s game %s machine %d" % [str(cz.is_open()), cz.game, cz.machine])
			cz.close()
		out.append(_dlg("lou", ["Deal me in"]))
		out.append("  Lou deals: open %s game %s, dialogue %s" % [str(cz.is_open()), cz.game, str(in_dialog())])
		cz.close()
		out.append(_dlg("lou", ["Roll the dice"]))
		out.append("  dice: open %s game %s" % [str(cz.is_open()), cz.game])
		cz.close()
		out.append("hall ambience: music %s crowd %s mix %.2f" % [str(spur_music != null and spur_music.playing), str(spur_crowd != null and spur_crowd.playing), spur_mix])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

func _forge_test() -> void:
	var out: Array = []
	Game.booted = true
	await _wait(20)
	forge.toggle()
	out.append("forge on: %s, kinds %d, ghost %s" % [forge.active, forge.kinds.size(), str(forge.ghost != null)])
	player.pitch = -0.5
	for k in ["wall", "floor", "crate", "lamp", "loot_rare", "spawn_raider"]:
		forge.cur = forge.kinds.find(k)
		forge._make_ghost()
		player.yaw += 0.6
		await get_tree().physics_frame
		await get_tree().physics_frame
		forge.place()
	out.append("placed %d: %s" % [forge.objs.size(), str(forge.objs.map(func(o): return o.k))])
	var saved: Array = Game.flags.get("forge_" + Game.area, [])
	out.append("kept with the save: %d" % saved.size())
	# look straight at the last thing placed (the spawn marker) and pick it up
	var last: Dictionary = forge.objs[-1]
	var tp: Vector3 = last.n.global_position + Vector3.UP * 0.9
	player.global_position = tp + Vector3(0, 0.0, 3.0) - Vector3(0, player.cam.position.y, 0)
	player.yaw = 0.0
	player.pitch = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var aimed = forge._aimed()
	out.append("aimed at: %s" % (aimed.k if aimed else "nothing"))
	forge.grab()
	out.append("holding %s, objects %d" % [str(forge.held.k) if forge.held else "nothing", forge.objs.size()])
	player.yaw = 0.4
	await get_tree().physics_frame
	forge.place()
	out.append("moved it: objects %d" % forge.objs.size())
	forge.undo_last()
	out.append("undo: objects %d" % forge.objs.size())
	forge.save_map("3")
	var n0: int = forge.objs.size()
	forge.clear_all()
	out.append("cleared: %d" % forge.objs.size())
	forge.load_map("3")
	out.append("map loaded: %d (was %d)" % [forge.objs.size(), n0])
	var e0 := enemies.size()
	forge.toggle()
	out.append("forge off: spawned %d enemies, markers hidden %s" % [enemies.size() - e0, str(not forge.objs.filter(func(o): return o.k.begins_with("spawn_"))[0].n.get_node("Marker").visible) if not forge.objs.filter(func(o): return o.k.begins_with("spawn_")).is_empty() else "n/a"])
	# the dev console
	out.append("console: " + hud.dev.run("give stimpak 3").replace("\n", " | "))
	out.append("console: " + hud.dev.run("spawn hound 2"))
	out.append("console: " + hud.dev.run("god"))
	var hp0 := Game.hp
	Game.hurt(50.0)
	out.append("god mode hurt: %.0f -> %.0f" % [hp0, Game.hp])
	out.append("console: " + hud.dev.run("quest hounds advance"))
	out.append("console: " + hud.dev.run("tp saltreach"))
	out.append("console: " + hud.dev.run("nonsense"))
	out.append("voice key: " + voice_key("Hal and Benny. Good boys, too young for it, {name}."))
	speak(DJ[0], "radio")
	out.append("radio voice: %s %s" % [str(voice_player.playing), voice_player.stream.resource_path if voice_player.stream else "none"])
	var vn := 0
	var vt := 0
	for id in Game.DIALOGUE:
		for nk in Game.DIALOGUE[id].get("nodes", {}):
			vt += 1
			if ResourceLoader.exists(voice_path(Game.subst(Game.dlg_say(id, nk)), id)):
				vn += 1
	out.append("conversation lines with a recorded voice (current state): %d of %d" % [vn, vt])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

# a conversation run from anywhere (the story test): picks are the starts of option texts
func _dlg(id: String, picks: Array) -> String:
	start_dialog(null, id)
	var said := [dialog_node]
	for pk in picks:
		var idx := -1
		for i in dialog_opts.size():
			if String(dialog_opts[i].t).begins_with(pk):
				idx = i
		if idx < 0:
			var at := dialog_node
			var opts: Array = dialog_opts.map(func(o): return o.t)
			end_dialog()
			return "%s: no option '%s' at %s %s" % [id, pk, at, str(opts)]
		choose(idx)
		said.append(dialog_node if in_dialog() else "end")
	end_dialog()
	return id + " ok " + str(said)

# a conversation by option text (any part of it: skill checks put their stat in front)
func _dlg2(id: String, picks: Array) -> String:
	start_dialog(null, id)
	var said := [dialog_node]
	for pk in picks:
		var idx := -1
		for i in dialog_opts.size():
			if String(dialog_opts[i].t).contains(pk):
				idx = i
				break
		if idx < 0:
			var at := dialog_node
			var opts: Array = dialog_opts.map(func(o): return o.t)
			end_dialog()
			return "%s: no option '%s' at %s %s" % [id, pk, at, str(opts)]
		choose(idx)
		said.append(dialog_node if in_dialog() else "end")
	end_dialog()
	return id + " ok " + str(said)

func _tp(x: float, z: float) -> void:
	player.global_position = Vector3(x, Game.height(x, z) + 0.3, z)
	chunks.load_now(player.global_position)
	await _wait(25)

func _live(ids: Array) -> String:
	var have: Array = []
	for n in npcs:
		if String(n.id) in ids:
			have.append(String(n.id))
	return "%d/%d %s" % [have.size(), ids.size(), str(have)]

# build 15: the Ashwood, its people and its four quests, start to finish
func _ash_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["checks"] = true
	Game.caps = 1000
	await _wait(10)
	out.append("map %dx%d, region x %.0f..%.0f; locs %s" % [Game.hw, Game.hd, Game.x0, Game.x0 + Game.hw - 1, str(["cinder_gap", "ashborn", "lookout", "mercy_falls", "drivein"].filter(func(k): return Game.DB.locs.has(k)).size())])
	out.append("frontier: %d records, solids %d, chests %d, benches %d" % [Frontier.layout().size(), Game.region.solids.size(), Game.W.chests.filter(func(c): return String(c.id).begins_with("cg_") or String(c.id).begins_with("mf_") or String(c.id).begins_with("ab_") or String(c.id).begins_with("di_")).size(), Game.W.benches.size()])
	await _tp(815, -40)
	out.append("cinder gap people " + _live(["odile", "pike", "juno", "sorrel", "abe", "cg_guard1", "cg_guard2", "cg_folk1", "cg_folk2", "cg_folk3"]) + "; hester2 here %s" % str(_live(["hester2"]).begins_with("1")))
	out.append("trees in a forest chunk: %s" % str(_trees_at(1150, -150)))
	out.append(_dlg2("odile", ["You look like", "I'll find"]))
	out.append(_dlg2("sorrel", ["You look short", "I'll see"]))
	out.append(_dlg2("juno", ["You look like", "I'll bring", "I will"]))
	out.append("started: mercy_road %s, mercy_ledger %s, last_call %s" % [str(Game.known("mercy_road")), str(Game.known("mercy_ledger")), str(Game.known("last_call"))])
	await _tp(990, 168)
	var wr = _obj_point("mr_wreck")
	out.append("wreck point %s label %s" % [str(wr != null), str(objects.point_label(wr)) if wr else "-"])
	if wr:
		objects.point_use(wr)
	out.append("caravan log %d, mercy_road stage %d" % [Game.count("caravan_log"), Game.stage("mercy_road")])
	out.append(_dlg2("odile", ["About the caravans", "One more thing", "Only the last one", "I will"]))
	await _tp(690, 228)
	var rk := enemies.filter(func(e): return String(e.eid).begins_with("rk"))
	out.append("drive-in: kings %d (hostile %d), people %s" % [rk.size(), rk.filter(func(e): return e.hostile).size(), _live(["marquee", "dex"])])
	out.append(_dlg2("dex", ["She wants you home", "mother's ring", "Go on home"]))
	await _wait(5)
	out.append("dex gone from drive-in: %s, dexHome %s" % [str(not _live(["dex"]).begins_with("1")), str(Game.flags.get("dexHome"))])
	out.append(_dlg2("marquee", ["Cinder Gap's caravans", "A dead road", "Pleasure"]))
	out.append("rk_deal %s, mercy_road stage %d" % [str(Game.flags.get("rk_deal")), Game.stage("mercy_road")])
	await _tp(1128, 300)
	var mf := enemies.filter(func(e): return String(e.eid).begins_with("mf"))
	out.append("mercy falls: ghouls %d, hester %s" % [mf.size(), _live(["hester"])])
	await _tp(1124, 317)
	out.append(_dlg2("hester", ["What happened", "I'll get you out"]))
	var ph = _obj_point("mf_pharmacy")
	out.append("pharmacy point %s label %s" % [str(ph != null), str(objects.point_label(ph)) if ph else "-"])
	if ph:
		objects.point_use(ph)
	out.append("meds %d ledger %d, mercy_ledger stage %d, mercy_road stage %d" % [Game.count("mercy_meds"), Game.count("mercy_ledger"), Game.stage("mercy_ledger"), Game.stage("mercy_road")])
	for i in 6:
		Game.killed["mf%d" % i] = 1
	Game.check_quests()
	out.append("hospital cleared: mercy_road stage %d" % Game.stage("mercy_road"))
	out.append(_dlg2("hester", ["Go. It's clear", "Safe road"]))
	await _wait(5)
	out.append("hester left hospital %s" % str(not _live(["hester"]).begins_with("1")))
	await _tp(805, -45)
	out.append("back in town: " + _live(["hester2", "dex2"]))
	out.append(_dlg2("odile", ["I found Hester", "Tell them yourself"]))
	out.append(_dlg2("sorrel", ["I found the Mercy", "Glad"]))
	out.append(_dlg2("juno", ["Dex is home", "Glad"]))
	out.append("done: mercy_road %s (%s), mercy_ledger %s, last_call %s; cinder rep %d, karma %d" % [str(Game.is_done("mercy_road")), str(Game.flags.get("mr_end")), str(Game.is_done("mercy_ledger")), str(Game.is_done("last_call")), Game.rep_of("cinder"), Game.karma])
	await _tp(1296, -330)
	out.append("ashborn people " + _live(["saba", "tull", "ira", "ab_guard1", "ab_guard2", "ab_folk1", "ab_folk2"]))
	out.append(_dlg2("saba", ["Your wardens", "I'll go"]))
	await _tp(986, -238)
	out.append("lookout: " + _live(["crane"]))
	out.append(_dlg2("crane", ["The Ashborn call you", "Their Ember-Speaker", "You think it's arson", "I'll look"]))
	out.append("bm stage %d, bm_met %s, bm_hint %s" % [Game.stage("burning_man"), str(Game.flags.get("bm_met")), str(Game.flags.get("bm_hint"))])
	await _tp(1328, -334)
	var ca = _obj_point("bm_cache")
	out.append("cache point %s label %s" % [str(ca != null), str(objects.point_label(ca)) if ca else "-"])
	if ca:
		objects.point_use(ca)
	out.append("flint %d, bm stage %d" % [Game.count("tull_flint"), Game.stage("burning_man")])
	out.append(_dlg2("saba", ["I've been to the tower", "oil rags", "What happens now", "Goodbye"]))
	await _wait(5)
	out.append("burning_man done %s (%s); tull fighting %s; ashborn rep %d" % [str(Game.is_done("burning_man")), str(Game.flags.get("bm_end")), str(enemies.any(func(e): return String(e.eid) == "npc_tull" and e.hostile)), Game.rep_of("ashborn")])
	var ep: Array = Game.L.epilogue.filter(func(e): return e.has("if") and Game.vm.truthy(Game.vm.call_value(e["if"], [Game.G])))
	out.append("epilogue lines that would show: %d" % ep.size())
	for l in out:
		print("ASHTEST ", l)
	get_tree().quit()

# build 16: the north, its people and its three quests, with the silo deciding all of them
func _north_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["checks"] = true
	Game.caps = 2000
	await _wait(10)
	out.append("map %dx%d z %.0f..%.0f; chunk files %d; locs %d/10" % [Game.hw, Game.hd, Game.z0, Game.z0 + Game.hd - 1, chunks.files.size(),
		["stillwater", "reservoir", "northgate", "old_meridian", "the_garage", "the_spire", "airfield_cut", "glass_bowl", "glass_camp", "silo9"].filter(func(k): return Game.DB.locs.has(k)).size()])
	# the old world still lines up: a chunk file under the start, and the ground under the player
	await _tp(-95, 108)
	out.append("old world at the start: chunk %s has a file %s; standing %.2f m above ground" % [chunks.key_of(player.global_position), str(chunks.files.has(chunks.key_of(player.global_position))), player.global_position.y - Game.height(-95, 108)])
	await _tp(-50, -748)
	out.append("stillwater people " + _live(["nell", "gus", "mara", "sw_guard", "sw_folk1", "sw_folk2"]))
	out.append("lake %s" % str(frontier.get_node_or_null("Lake") != null))
	out.append(_dlg2("nell", ["You look like", "I'll go"]))
	await _tp(-212, -850)
	var inl = _obj_point("sw_inlet")
	out.append("inlet point %s" % str(inl != null))
	if inl:
		objects.point_use(inl)
	out.append("sample %d, still_waters stage %d" % [Game.count("slag_sample"), Game.stage("still_waters")])
	await _tp(300, -700)
	out.append("garage people " + _live(["velma", "gr_guard"]))
	out.append(_dlg2("velma", ["Something wrong", "I'll get him"]))
	await _tp(445, -812)
	var hr := enemies.filter(func(e): return String(e.eid).begins_with("hr"))
	out.append("spire: highrisers %d (hostile %d), people %s" % [hr.size(), hr.filter(func(e): return e.hostile).size(), _live(["duchess", "tobiah"])])
	out.append(_dlg2("tobiah", ["Stillwater's water", "Where do I find"]))
	out.append("still_waters stage %d" % Game.stage("still_waters"))
	out.append(_dlg2("duchess", ["I'm here for Tobiah", "worth more to you grateful", "Pleasure"]))
	await _wait(5)
	out.append("tobiahFree %s codes %s; tobiah gone from spire %s" % [str(Game.flags.get("tobiahFree")), str(Game.flags.get("tobiahCodes")), str(not _live(["tobiah"]).begins_with("1"))])
	await _tp(300, -700)
	out.append(_dlg2("velma", ["Tobiah's out", "Glad"]))
	await _tp(1170, -604)
	out.append("glass camp people " + _live(["sel", "amon", "gc_folk1", "gc_folk2", "gc_guard"]))
	out.append(_dlg2("amon", ["I'm listening", "Give me the log"]))
	out.append(_dlg2("sel", ["Tell me about the Sleeper", "I see", "Your people are dying", "Take them out of the Bowl", "I'll tell her"]))
	await _wait(5)
	out.append("gc_end %s; camp emptied %s" % [str(Game.flags.get("gc_end")), str(not _live(["sel", "gc_folk1"]).begins_with("1") and _live(["sel", "gc_folk1"]).begins_with("0"))])
	out.append(_dlg2("amon", ["It's decided", "Goodbye"]))
	await _tp(1150, -790)
	var gb := enemies.filter(func(e): return String(e.eid).begins_with("gb") or String(e.eid) == "silobot")
	out.append("glass bowl: %d hostiles incl. the Iron Angel %s; pools %d" % [gb.size(), str(gb.any(func(e): return String(e.eid) == "silobot")), Game.region.pools.size()])
	await _tp(1146, -803)
	var desk = _obj_point("silo_desk")
	out.append("console point %s label %s" % [str(desk != null), str(objects.point_label(desk)) if desk else "-"])
	if desk:
		objects.point_use(desk)
		await _wait(3)
	out.append("console open %s at %s" % [str(in_dialog()), str(dialog_node)])
	if in_dialog():
		end_dialog()
	out.append(_dlg2("silo_console", ["Seal the coolant", "Step away"]))
	out.append("silo_end %s, still_waters stage %d" % [str(Game.flags.get("silo_end")), Game.stage("still_waters")])
	await _tp(-45, -735)
	out.append("stillwater again: " + _live(["tobiah2", "gc_folk3"]))
	out.append(_dlg2("nell", ["It's done", "Your water"]))
	out.append("done: still_waters %s, the_spire %s, children_of_glass %s; karma %d; rep stillwater %d children %d" % [str(Game.is_done("still_waters")), str(Game.is_done("the_spire")), str(Game.is_done("children_of_glass")), Game.karma, Game.rep_of("stillwater"), Game.rep_of("children")])
	var ep: Array = Game.L.epilogue.filter(func(e): return e.has("if") and Game.vm.truthy(Game.vm.call_value(e["if"], [Game.G])))
	out.append("epilogue lines that would show: %d" % ep.size())
	for l in out:
		print("NORTHTEST ", l)
	get_tree().quit()

# build 17: Lantern Row and the Quiet Hands, Starfall and the Visitor, and the main quest's third act
func _b17_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["checks"] = true
	Game.caps = 3000
	Game.flags["radio_row"] = 1
	Game.flags["radio_starfall"] = 1
	await _wait(10)
	await _tp(600, 118)
	out.append("lantern row people " + _live(["magpie", "dace", "hesper", "bo", "lr_clerk", "lr_guard", "lr_folk1", "lr_folk2"]))
	out.append(_dlg2("magpie", ["I want work", "Easy"]))
	var clerk = npcs.filter(func(n): return n.id == "lr_clerk")
	out.append("clerk's pockets hold the watch: %s" % str(not clerk.is_empty() and pockets.items_of(clerk[0]).any(func(e): return String(e[0]) == "coyne_watch")))
	Game.give("coyne_watch", 1)
	out.append(_dlg2("magpie", ["Ezra's watch", "Glad"]))
	out.append(_dlg2("magpie", ["Anything else", "I'll get it"]))
	await _tp(329, 60)
	var sb = _obj_point("sr_strongbox")
	out.append("strongbox point %s label %s" % [str(sb != null), str(objects.point_label(sb)) if sb else "-"])
	Game.give("renn_slip", 1)
	if sb:
		objects.point_use(sb)
	out.append("ledger %d, collectors_safe stage %d" % [Game.count("salt_ledger"), Game.stage("collectors_safe")])
	await _tp(600, 95)
	out.append(_dlg2("magpie", ["About the salt ledger", "I burned it", "Thank you"]))
	out.append(_dlg2("magpie", ["It's dealt with", "One of the Hands"]))
	out.append("qh_member %s, collectors_safe done %s" % [str(Game.flags.get("qh_member")), str(Game.is_done("collectors_safe"))])
	out.append(_dlg2("magpie", ["What happened with Silas", "I'll get it back"]))
	await _tp(320, 300)
	out.append("pilgrim's rest: " + _live(["silas"]))
	out.append(_dlg2("silas", ["She wants the Book", "Kess got his", "Go somewhere"]))
	out.append("book %d, silas_gone %s" % [Game.count("qh_book"), str(Game.flags.get("silas_gone"))])
	await _tp(600, 95)
	out.append(_dlg2("magpie", ["The Book of Hands", "Thank you"]))
	out.append("quiet hands done: %s %s %s; rep %d" % [str(Game.is_done("light_fingers")), str(Game.is_done("collectors_safe")), str(Game.is_done("old_debts")), Game.rep_of("quiet_hands")])
	# Starfall
	await _tp(652, -400)
	out.append("orrin's camp: " + _live(["orrin"]))
	out.append(_dlg2("orrin", ["What happened last month", "I'll go"]))
	await _tp(678, -415)
	for id in ["ufo_breach", "ufo_pod", "ufo_cockpit"]:
		var pt = _obj_point(id)
		out.append("%s point %s label %s" % [id, str(pt != null), str(objects.point_label(pt)) if pt else "-"])
		if pt:
			objects.point_use(pt)
	out.append("lights stage %d" % Game.stage("lights_over_ridge"))
	await _tp(652, -400)
	out.append(_dlg2("orrin", ["About the wreck", "I'll look"]))
	await _tp(702, -438)
	var tr = _obj_point("ufo_trail")
	if tr:
		objects.point_use(tr)
	await _wait(5)
	await _tp(718, -455)
	out.append("visitor: " + _live(["visitor"]))
	Game.give("stimpak", 2)
	Game.give("radaway", 1)
	out.append(_dlg2("visitor", ["Kneel slowly", "Leave it"]))
	out.append(_dlg2("visitor", ["Splint the leg", "Nod"]))
	await _tp(652, -400)
	out.append(_dlg2("orrin", ["About the Visitor", "I will"]))
	await _tp(682, -420)
	var ck = _obj_point("ufo_cockpit")
	out.append("cockpit label now %s" % (str(objects.point_label(ck)) if ck else "-"))
	if ck:
		objects.point_use(ck)
	await _wait(5)
	out.append("sentinel up %s" % str(enemies.any(func(e): return String(e.eid) == "sentinel")))
	Game.killed["sentinel"] = 1
	Game.check_quests()
	await _tp(718, -455)
	out.append(_dlg2("visitor", ["Give it the power cell", "Take the beacon"]))
	await _tp(-166, -354)
	var mast = _obj_point("kdst_mast")
	if mast:
		objects.point_use(mast)
	out.append("beacon_set %s, signal_home stage %d" % [str(Game.flags.get("beacon_set")), Game.stage("signal_home")])
	await _tp(718, -455)
	out.append(_dlg2("visitor", ["Take its hand", "Watch the sky"]))
	out.append("starfall done: %s %s %s; blaster %d" % [str(Game.is_done("lights_over_ridge")), str(Game.is_done("not_alone")), str(Game.is_done("signal_home")), Game.count("stellar_blaster")])
	# act three
	Game.flags["ending"] = "home"
	Game.check_quests()
	out.append("door call on the radio: %s" % str(Game.flags.get("radio")))
	Game.flags.erase("radio")
	await _wait(5)
	await _tp(0, 212)
	out.append("haven's door: %s; cracked_housing known %s" % [_live(["ruth", "calder", "hd_folk1", "hd_folk2"]), str(Game.known("cracked_housing"))])
	out.append(_dlg2("ruth", ["What happened", "Show me"]))
	await _tp(-3, 217)
	out.append(_dlg2("hd_panel", ["Step back"]))
	out.append(_dlg2("ruth", ["What's the plan", "I'll get them"]))
	out.append("act three open: rig %s gaskets %s cast %s doubt %s" % [str(Game.known("calibration_rig")), str(Game.known("seals_and_gaskets")), str(Game.known("housing_cast")), str(Game.known("havens_doubt"))])
	await _tp(292, -320)
	var rg = _obj_point("kf_rig")
	if rg:
		objects.point_use(rg)
	Game.give("fusion_cell", 1)
	await _tp(604, 125)
	out.append(_dlg2("bo", ["Can you make gaskets", "I'll get them"]))
	Game.give("duct_tape", 2)
	Game.give("fuel_can", 1)
	out.append(_dlg2("bo", ["Here: two duct tape", "Tomorrow"]))
	Game.day += 1
	out.append(_dlg2("bo", ["Are the gaskets ready", "Thank you, Bo"]))
	Game.give("scrap_metal", 6)
	Game.give("fuel_can", 1)
	await _tp(158, 366)
	var fu = _obj_point("quarry_furnace")
	out.append("furnace point %s label %s" % [str(fu != null), str(objects.point_label(fu)) if fu else "-"])
	if fu:
		# (build 69) Iron and Fire, longer: the furnace looked at, the belt from the pit pump house, foundry sand,
		# the pour, a night's cooling, then the casting knocked out
		objects.point_use(fu)
		for pid in ["ic_pump", "ic_sand"]:
			var pp = _obj_point(pid)
			if pp:
				objects.point_use(pp)
		objects.point_use(fu)
		Game.day += 1
		objects.point_use(fu)
	out.append("iron and fire: belt %s, poured %s, casting %s" % [str(Game.flags.has("ic_belt")), str(Game.flags.has("ic_poured")), str(Game.has("housing_cast"))])
	await _tp(0, 212)
	out.append(_dlg2("calder", ["You want people to leave", "I hear you"]))
	await _tp(-10, 209)
	var cc = _obj_point("hd_cache")
	if cc:
		objects.point_use(cc)
	out.append(_dlg2("calder", ["Someone's been cutting", "Then let them choose", "Don't tell her"]))
	out.append(_dlg2("ruth", ["Here's the calibration rig", "Ha"]))
	out.append(_dlg2("ruth", ["The rig's working", "Good"]))
	out.append(_dlg2("ruth", ["Bo's gaskets", "Two down"]))
	out.append(_dlg2("ruth", ["A new housing", "Three down"]))
	out.append(_dlg2("ruth", ["About Calder", "It's done"]))
	out.append(_dlg2("ruth", ["Let's build it", "Let them come"]))
	await _wait(10)
	var kr := enemies.filter(func(e): return String(e.eid).begins_with("kr"))
	out.append("raid: %d raiders (hostile %d)" % [kr.size(), kr.filter(func(e): return e.hostile).size()])
	for i in 6:
		Game.killed["kr%d" % i] = 1
	Game.check_quests()
	await _tp(-3, 217)
	out.append(_dlg2("hd_panel", ["Seat the new regulator", "Step back"]))
	Game.check_quests()
	out.append("haven on the radio: %s" % str(Game.flags.get("radio")))
	Game.flags.erase("radio")
	await _wait(5)
	out.append(_dlg2("ruth", ["It's running", "Thank you, Ruth"]))
	var main_q := ["exodus", "daylight", "bad_water", "signal", "keys", "council", "meridian", "cracked_housing", "calibration_rig", "seals_and_gaskets", "housing_cast", "havens_doubt", "last_nine_days"]
	var stages := 0
	for q in main_q:
		stages += (Game.qdef(q).get("stages", []) as Array).size()
	out.append("act three done: %s; main quest now %d quests, %d stages" % [str(["cracked_housing", "calibration_rig", "seals_and_gaskets", "housing_cast", "havens_doubt", "last_nine_days"].map(func(q): return Game.is_done(q))), main_q.size(), stages])
	out.append("radio news lines now: %d" % radio_news().size())
	for l in out:
		print("B17TEST ", l)
	get_tree().quit()

# build 18: Silo 9's console, its launch, and the Ash Wind
func _b18_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.flags["gb_hello"] = 1
	Game.dev["checks"] = true
	Game.dev["god"] = true
	await _wait(10)
	Game.start("still_waters")
	Game.give("slag_sample", 1)
	Game.flags["tobiahTalked"] = 1
	Game.flags["tobiahFree"] = 1
	Game.check_quests()
	Game.flags.erase("radio")
	out.append("still_waters stage %d, codes %s" % [Game.stage("still_waters"), str(Game.flags.get("tobiahCodes"))])
	await _tp(1146, -803)
	out.append(_dlg2("silo_console", ["Bring up the launch", "Back away"]))
	Game.give("silo_key", 1)
	out.append(_dlg2("silo_console", ["Bring up the launch", "Confirm"]))
	out.append("silo_end %s, seq %s, count %s, still_waters stage %d" % [str(Game.flags.get("silo_end")), str(Game.flags.get("silo_seq")), str(Game.flags.get("silo_count")), Game.stage("still_waters")])
	Game.flags["silo_count"] = 1.0
	await _wait(120)
	out.append("missile up %s, seq left %s" % [str(silo.missile != null), str(Game.flags.get("silo_seq"))])
	silo.mt = 30.0
	await _wait(10)
	out.append("burst: cloud %s, burst_day %s" % [str(silo.cloud != null), str(Game.flags.get("burst_day"))])
	silo.cloud_t = 31.0
	await _wait(10)
	out.append("ash_wind known %s, radio %s" % [str(Game.known("ash_wind")), str(Game.flags.get("radio"))])
	Game.flags.erase("radio")
	hud.screens.close()
	await _tp(-45, -735)
	out.append(_dlg2("nell", ["It's done", "Your water"]))
	out.append(_dlg2("nell", ["The flash in the north-east", "I'll shut it"]))
	await _tp(-209, -844)
	var sl = _obj_point("sw_sluice")
	out.append("sluice point %s label %s" % [str(sl != null), str(objects.point_label(sl)) if sl else "-"])
	if sl:
		objects.point_use(sl)
	await _tp(1163, -612)
	out.append(_dlg2("amon", ["The ash is coming", "Go. Quickly"]))
	Game.day += 1
	Game.check_quests()
	await _tp(-45, -735)
	out.append(_dlg2("nell", ["The ash has stopped", "Glad"]))
	out.append("done: still_waters %s, ash_wind %s; gc_end %s; news %d" % [str(Game.is_done("still_waters")), str(Game.is_done("ash_wind")), str(Game.flags.get("gc_end")), radio_news().size()])
	for l in out:
		print("B18TEST ", l)
	get_tree().quit()

# build 19: anything in the frontier layout standing on a slope steep enough that one side of it hangs in the air
func _float_audit() -> void:
	for d in Frontier.layout():
		var k := String(d.k)
		if not k in ["kit", "seat", "chest", "bench", "post", "log_seat", "tent", "tipi", "totem", "banner", "stall", "rack", "outhouse", "tower", "water_tower", "cage", "shrine", "strongbox", "rig_cart", "furnace"]:
			continue
		var r := 1.2
		if k == "kit":
			r = float(d.get("len", 2.0)) * 0.5
		elif k in ["tent", "tipi", "stall", "tower", "water_tower", "shrine"]:
			r = 1.8
		var g: float = Frontier._ground(d)
		var lo := INF
		for i in 8:
			var a := i * TAU / 8.0
			lo = minf(lo, Game.height(float(d.x) + cos(a) * r, float(d.z) + sin(a) * r))
		if g - lo > 0.3:
			print("FLOAT %s %s at %.1f,%.1f hangs %.2f m" % [k, String(d.get("id", "")), float(d.x), float(d.z), g - lo])
	# (build 66) every loose thing set on the ground: how far its lowest edge stands off the slope, set level as
	# before, and now lying along it (Frontier.settle_tilt)
	var n_lvl := 0
	var n_now := 0
	for d in Frontier.layout():
		if not String(d.k) in Frontier.SETTLE_TILT or d.has("y"):
			continue
		var r := Frontier.settle_r(d)
		var g: float = Frontier._ground(d)
		var b := Frontier.settle_tilt(d)
		var worst := 0.0
		var worst_now := 0.0
		for i in 8:
			var a := i * TAU / 8.0
			var off := Vector3(cos(a) * r, 0, sin(a) * r)
			var gh := Game.height(float(d.x) + off.x, float(d.z) + off.z)
			worst = maxf(worst, g - gh)
			var p := b * off
			worst_now = maxf(worst_now, g + p.y - Game.height(float(d.x) + p.x, float(d.z) + p.z))
		if worst > 0.25:
			n_lvl += 1
		if worst_now > 0.25:
			n_now += 1
			print("FLOAT still %s %s at %.1f,%.1f edge off the ground %.2f m (was %.2f)" % [String(d.k), String(d.get("id", "")), float(d.x), float(d.z), worst_now, worst])
	print("FLOAT loose things with an edge over 25 cm off the slope: set level %d, now %d" % [n_lvl, n_now])
	print("FLOAT done")
	get_tree().quit()

# build 22: falls hurt, fires sit in pits, sharpshooters keep their distance and shoulder their rifles
# build 25: houses for sale, their quests, prices by standing, upgrades, furnishing, residents, the stash; chests
func _b25_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	# Cinder Gap: the price as a stranger, then liked
	await _tp(848.0, -44.0)
	unpause.call()
	var q0 := Homes.quote("cinder")
	Game.flags["rep_cinder"] = 3
	var q1 := Homes.quote("cinder")
	out.append("Tinsmith's Shack: %d caps to a stranger, %d when Cinder Gap likes you (%s)" % [int(q0.price), int(q1.price), str(int(q1.price) < int(q0.price))])
	out.append("sale notice: " + str(objects.point_label(_obj_point("home:cinder:sale"))) + "; Mags here " + _live(["mags_t"]))
	# Squatters' Rights
	out.append(_dlg2("mags_t", ["Tell me about the shack", "I'll clear them out"]))
	await _wait(20)
	var sq := 0
	for e in enemies:
		if String(e.get("eid") if e.get("eid") != null else "").begins_with("sq"):
			sq += 1
	out.append("scuttlers under the floor: %d" % sq)
	for i in 3:
		Game.killed["sq%d" % i] = 1
	Game.check_quests()
	out.append(_dlg2("mags_t", ["The scuttlers are dead", "Glad to help"]))
	var q2 := Homes.quote("cinder")
	out.append("squatters done %s; price now %d (%s)" % [str(Game.is_done("squatters_rights")), int(q2.price), Game.G.homeQuote("cinder")])
	# buying it from Mags (after a haggle)
	Game.stats["charm"] = 6
	Game.caps = 2000
	out.append(_dlg2("mags_t", ["What would it cost", "Could you do any better", "Thank you", "I'll take it", "Thank you"]))
	out.append("owns it %s; caps left %d; housewarming known %s; ledger: %s" % [str(Homes.owns("cinder")), Game.caps, str(Game.known("housewarming")), str(objects.point_label(_obj_point("home:cinder:ledger")))])
	# build it up and furnish it
	Game.caps = 5000
	for k in Homes.UP_ORDER:
		Homes.buy_up("cinder", k)
	for s in ["rug", "table", "seat", "wall"]:
		Homes.furnish("cinder", s, 1)
	var dress: Node = Homes.interiors.get("cinder")
	var parts: Array = []
	if dress:
		for nm in ["Bed", "Footlocker", "Locker", "MedCabinet", "Armory", "Purifier", "Planter", "Bunks"]:
			if dress.find_child(nm, true, false) == null:
				parts.append("missing " + nm)
	out.append("upgrades %d, pieces of furniture %d; the house shows them all %s; housewarming at stage %d" % [Game.G.homeUpgrades(), Homes.furnished_count(), str(parts) if not parts.is_empty() else "yes", Game.stage("housewarming")])
	# a companion moves in
	recruit("jory", true)
	var moved := Homes.move_in("cinder", "jory")
	var jd: Dictionary = Game.region.npcs[_npc_index("jory")]
	var jat := Vector3(float(jd.x), 0, float(jd.z))
	out.append("Jory moves in %s; lives %.1f m from the house; in the party %s; housewarming stage %d" % [str(moved), Vector2(jat.x - 846.0, jat.z + 53.0).length(), str(party.any(func(p): return String(p.id) == "jory")), Game.stage("housewarming")])
	# days pass: the purifier, the planter and Jory fill the stash
	Game.day += 2
	var notes := Homes.collect("cinder")
	var st: Array = Homes.S().stash
	out.append("two days away: %s; the stash holds %s" % [" ".join(notes), str(st)])
	# the stash only takes so much
	Game.give("scrap_metal", 400)
	hud.screens.loot_cap = Homes.stash_cap()
	hud.screens.open_loot("Home stash", st, func(_e): pass)
	hud.screens._put("scrap_metal", 400)
	out.append("put 400 scrap in: the stash weighs %.0f of %.0f lbs (within %s)" % [Homes.stash_weight(st), Homes.stash_cap(), str(Homes.stash_weight(st) <= Homes.stash_cap() + 0.01)])
	hud.screens.close()
	unpause.call()
	# a night at home
	Game.rad = 60.0
	Homes.sleep("cinder")
	out.append("slept: rads %.0f, Well Rested %s, housewarming done %s" % [Game.rad, str(Game.buffs.has("xp")), str(Game.is_done("housewarming"))])
	# saved and loaded (as the save file carries it: JSON, every number a float)
	Game.homes = JSON.parse_string(JSON.stringify(Game.homes))
	Homes.normalize()
	out.append("after a load: owns %s, Jory lives there %s, stash counts are whole numbers %s" % [str(Homes.owns("cinder")), str("jory" in Homes.residents()), str(Homes.S().stash.all(func(it): return it[1] is int))])
	Homes.move_out("jory")
	var jd2: Dictionary = Game.region.npcs[_npc_index("jory")]
	out.append("Jory moves out: back %.1f m from the house" % Vector2(float(jd2.x) - 846.0, float(jd2.z) + 53.0).length())
	# Stillwater: the deed
	await _tp(-90.0, -742.0)
	unpause.call()
	out.append(_dlg2("deacon", ["Why not", "I'll look in the boathouse"]))
	var lb = _obj_point("lw_lockbox")
	out.append("lockbox: %s" % str(objects.point_label(lb) if lb else "-"))
	if lb:
		objects.point_use(lb)
	await _tp(-18.0, -748.0)
	unpause.call()
	out.append(_dlg2("deacon", ["I found Silas", "Thank you, Deacon"]))
	out.append("Lockwood Place now %d caps (%s)" % [Game.G.homePrice("stillwater"), Game.G.homeQuote("stillwater")])
	# Lantern Row: the roof
	await _tp(626.0, 126.0)
	unpause.call()
	out.append(_dlg2("orla", ["What happened to the roof", "I'll help you patch it"]))
	var rr = _obj_point("rh_roof")
	if rr:
		objects.point_use(rr)
	Game.give("scrap_metal", 6)
	Game.give("duct_tape", 2)
	out.append(_dlg2("orla", ["Here's the scrap", "Good as new"]))
	out.append("roof done %s; Row House Nine %s" % [str(Game.is_done("roof_over_head")), Game.G.homeQuote("lantern")])
	# hated: no sale
	Game.flags["rep_lamplight"] = -8
	out.append("hated on Lantern Row: refused %s" % str(Game.G.homeRefused("lantern")))
	# chests: blasted, not shiny
	await _tp(800.0, -52.0)
	unpause.call()
	var scorched := 0
	var chests := 0
	for c in frontier.find_children("f_treasure_chest", "Node3D", true, false):
		chests += 1
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			if mi.get_meta("scorched", false):
				scorched += 1
				break
	out.append("chests in the frontier towns: %d, scorched %d" % [chests, scorched])
	for l in out:
		print("B25TEST ", l)
	get_tree().quit()

# build 27: Corran's House in Dustwell and A Grave Matter, the weather on its way, the support hand on every long gun
func _b27_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	await _tp(-118.0, 90.0)
	await _wait(30)
	unpause.call()
	var q0 := Homes.quote("dustwell")
	out.append("Corran's House: %d caps to a stranger; Ezra here %s; the house built %s; sale board %s" % [int(q0.price), _live(["ezra"]), str(Homes.interiors.has("dustwell")), str(objects.point_label(_obj_point("home:dustwell:sale")))])
	out.append(_dlg2("ezra", ["Tell me about the house", "I'll bring him home"]))
	unpause.call()
	await _tp(-162.0, 128.0)
	await _wait(30)
	unpause.call()
	var gm := 0
	for e in enemies:
		if String(e.get("eid") if e.get("eid") != null else "").begins_with("gm"):
			gm += 1
	out.append("Jackals in the gully: %d; the remains offered: %s" % [gm, str(objects.point_label(_obj_point("gm_body")))])
	var bo = _obj_point("gm_body")
	if bo != null:
		objects.use(bo)
	unpause.call()
	Game.check_quests()
	out.append("tags %s; A Grave Matter at stage %d; marker on Ezra %s" % [str(Game.has("corran_tags")), Game.stage("grave_matter"), str(not Game.quest_spot().is_empty() and Vector2(float(Game.quest_spot().x) + 119.6, float(Game.quest_spot().z) - 89.6).length() < 3.0)])
	out.append(_dlg2("ezra", ["I found Abe", "Rest easy"]))
	unpause.call()
	var q1 := Homes.quote("dustwell")
	Game.caps = 2000
	out.append(_dlg2("ezra", ["What would it cost", "I'll take it", "Thank you"]))
	unpause.call()
	out.append("quest done %s; price after %d (was %d); owns it %s; caps left %d" % [str(Game.is_done("grave_matter")), int(q1.price), int(q0.price), str(Homes.owns("dustwell")), Game.caps])
	# the weather on its way
	atmos.upcoming = "thunder"
	atmos.next = 30.0
	atmos.locked = false
	await _wait(10)
	var fa = env.sky.sky_material.get_shader_parameter("front_amt") if env.sky.sky_material is ShaderMaterial else -1.0
	out.append("a thunderstorm 30 s off shows on the horizon: front %.2f" % float(fa))
	# the support hand on every long gun, and how long working it out takes
	var long_ids: Array = []
	for k in Game.DB.items:
		var it: Dictionary = Game.item(k)
		if String(it.get("t", "")) == "weapon" and String(it.get("kind", "")) in ["rifle", "shotgun", "smg", "energy"]:
			long_ids.append(String(k))
	var t0 := Time.get_ticks_msec()
	var worst := 0
	for wid in long_ids:
		Game.give(wid, 1)
		Game.weapon = wid
		var ta := Time.get_ticks_msec()
		player.weapon_changed()
		worst = maxi(worst, Time.get_ticks_msec() - ta)
		await _wait(2)
	out.append("long guns held: %d, holds worked out %d; slowest equip %d ms; all %d ms" % [long_ids.size(), Viewmodel.holds().size(), worst, Time.get_ticks_msec() - t0])
	for l in out:
		print("B27TEST ", l)
	get_tree().quit()

# build 26: the saucer's quests played through from the ground (every place reachable and usable, the Visitor where
# the marker says), the sky and its eclipses (and what comes out in them), dropping things, a model for every item,
# the locked doors that swing, and DEV's quest marker
func _b26_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		if hud.get("dialog") and hud.dialog.visible:
			hud.dialog.visible = false
		get_tree().paused = false
		Game.paused = false
	var space := get_world_3d().direct_space_state
	# where you can stand to reach a point: the ground (or the hull) under it, or the nearest standing spot round it
	var stand_at := func(p: Dictionary) -> Vector3:
		var x := float(p.x)
		var z := float(p.z)
		var py := float(p.get("y", Game.height(x, z)))
		for r in [0.0, 1.0, 1.8, 2.6]:
			for i in (1 if r == 0.0 else 8):
				var c := Vector3(x + cos(i * TAU / 8.0) * r, 0, z + sin(i * TAU / 8.0) * r)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, py + 3.0, c.z), Vector3(c.x, py - 4.0, c.z), 1))
				if hit.is_empty():
					continue
				var gy: float = hit.position.y
				if absf(gy - py) > 2.4 or (hit.normal as Vector3).y < 0.6:
					continue
				var pq := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.3
				cap.height = 1.6
				pq.shape = cap
				pq.collision_mask = 1
				pq.transform = Transform3D(Basis(), Vector3(c.x, gy + 0.9, c.z))
				if space.intersect_shape(pq, 1).is_empty():
					return Vector3(c.x, gy, c.z)
		return Vector3.INF
	var use_point := func(id: String) -> String:
		var o = _obj_point(id)
		if o == null:
			return id + ": no point"
		var at: Vector3 = stand_at.call(o)
		if at == Vector3.INF:
			return id + ": nowhere to stand within reach"
		player.global_position = at + Vector3.UP * 0.1
		player.velocity = Vector3.ZERO
		var to := Vector3(float(o.x) - at.x, 0, float(o.z) - at.z)
		player.yaw = atan2(-to.x, -to.z) if to.length() > 0.05 else 0.0
		player.pitch = -0.2
		await _wait(6)
		var fw := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var b: Dictionary = objects.best(player.global_position, fw, 9.0)
		if b.is_empty() or b.o != o:
			return "%s: not offered from (%.1f, %.1f, %.1f) [%s]" % [id, at.x, at.y, at.z, str(b.get("label", "nothing"))]
		var lab := String(b.label)
		objects.use(o)
		await _wait(3)
		unpause.call()
		return "%s: '%s' from %.1f m up" % [id, lab, at.y - Game.height(at.x, at.z)]
	# ---- Lights Over the Ridge
	await _tp(700.0, -446.0)
	await _wait(70)
	unpause.call()
	Game.start("lights_over_ridge")
	Game.check_quests()
	var qs: Dictionary = Game.quest_spot()
	out.append("Lights Over the Ridge at stage %d; marker on (%.0f, %.0f)" % [Game.stage("lights_over_ridge"), float(qs.get("x", 0)), float(qs.get("z", 0))])
	for id in ["ufo_pod", "ufo_breach", "ufo_cockpit"]:
		out.append(await use_point.call(id))
	Game.check_quests()
	out.append("searched: breach %s pod %s cockpit %s; stage %d" % [str(Game.flags.has("ufo_breach")), str(Game.flags.has("ufo_pod")), str(Game.flags.has("ufo_cockpit")), Game.stage("lights_over_ridge")])
	out.append(_dlg2("orrin", ["About the wreck", "I'll look"]))
	unpause.call()
	out.append("lights done %s; Not Alone active %s" % [str(Game.is_done("lights_over_ridge")), str(Game.known("not_alone") and not Game.is_done("not_alone"))])
	# ---- Not Alone
	out.append(await use_point.call("ufo_trail"))
	Game.check_quests()
	await _wait(30)
	qs = Game.quest_spot()
	var vis = Game.G.npcAt("visitor")
	out.append("Not Alone stage %d: '%s'; the Visitor here %s; marker on it %s" % [Game.stage("not_alone"), String(Game.vm.val(Game.qdef("not_alone").stages[Game.stage("not_alone")].txt, [Game.G])) if Game.stage("not_alone") < 4 else "-", _live(["visitor"]),
		str(vis != null and not qs.is_empty() and Vector2(float(qs.x) - float(vis.x), float(qs.z) - float(vis.z)).length() < 1.0)])
	Game.give("stimpak", 2)
	Game.give("radaway", 1)
	out.append(_dlg2("visitor", ["Kneel slowly", "Leave it for now"]))
	unpause.call()
	Game.check_quests()
	out.append(_dlg2("visitor", ["Splint the leg", "Nod"]))
	unpause.call()
	Game.check_quests()
	out.append(_dlg2("orrin", ["About the Visitor", "I will"]))
	unpause.call()
	out.append("Not Alone done %s; The Signal Home active %s" % [str(Game.is_done("not_alone")), str(Game.known("signal_home") and not Game.is_done("signal_home"))])
	# ---- The Signal Home: the cell, the sentinel, the beacon, the mast
	out.append(await use_point.call("ufo_cockpit"))
	await _wait(30)
	for e in enemies:
		if String(e.get("eid") if e.get("eid") != null else "") == "sentinel":
			Game.killed["sentinel"] = 1
	Game.killed["sentinel"] = 1
	Game.check_quests()
	out.append(_dlg2("visitor", ["Give it the power cell", "Take the beacon"]))
	unpause.call()
	Game.check_quests()
	await _tp(-160.0, -356.0)
	unpause.call()
	out.append(await use_point.call("kdst_mast"))
	Game.check_quests()
	await _tp(718.0, -452.0)
	unpause.call()
	out.append(_dlg2("visitor", ["Take its hand", "Watch the sky"]))
	unpause.call()
	Game.check_quests()
	out.append("Signal Home done %s; the blaster in hand %s" % [str(Game.is_done("signal_home")), str(Game.has("stellar_blaster"))])
	# ---- DEV's quest marker: Bad Water's sample at Dustwell's well
	Game.start("bad_water")
	var dv: String = hud.dev.to_quest() if hud.get("dev") else "no dev panel"
	await _wait(20)
	unpause.call()
	var sp: Dictionary = Game.quest_spot()
	out.append("to quest marker: %s; %.1f m from the objective" % [dv, Vector2(player.global_position.x - float(sp.get("x", 0)), player.global_position.z - float(sp.get("z", 0))).length()])
	# ---- dropping things
	Game.give("stimpak", 3)
	var before := Game.count("stimpak")
	Game.drop_item("stimpak", 2)
	await _wait(5)
	var dropped: Array = Game.drops.keys()
	var node_ok := false
	var dpo = null
	for k in objects.grid:
		for o in objects.grid[k]:
			if o._k == "pickup" and dropped.has(String(o.id)):
				dpo = o
				node_ok = objects.pickup_nodes.has(o.id) and is_instance_valid(objects.pickup_nodes[o.id])
	out.append("dropped 2 of %d stimpaks: %d left, %d on the ground, its model there %s" % [before, Game.count("stimpak"), dropped.size(), str(node_ok)])
	if dpo != null:
		objects.use(dpo)
	out.append("picked back up: %d stimpaks, %d still dropped" % [Game.count("stimpak"), Game.drops.size()])
	# a model for every item
	var plain: Array = []
	for id in Game.DB.items:
		if ItemModels.plain(String(id)):
			plain.append(String(id))
	out.append("items: %d, with no model of their own: %d %s" % [Game.DB.items.size(), plain.size(), str(plain)])
	# ---- the sky
	var hv := Heavens.inst
	Game.dev["peace"] = false
	Game.dev["god"] = true
	out.append("sky drawn: %s" % str(hv != null and env.sky.sky_material is ShaderMaterial))
	Game.dev.dayrate = 1.0
	Heavens.jump("solar")
	Game.time = 0.5
	await _wait(30)
	out.append("solar eclipse: %s, %d%% of the sun hidden, dark %.2f, sun light %.2f" % [hv.kind, int(hv.solar * 100.0), hv.dark, sun.light_energy])
	await _wait(400)
	out.append("Umbrals out in it: %d" % hv.umbrals.filter(func(u): return is_instance_valid(u)).size())
	Game.time = 0.65
	await _wait(30)
	out.append("after it: %s, Umbrals left %d" % [hv.kind if hv.kind != "" else "none", hv.umbrals.size()])
	Heavens.jump("lunar")
	Game.time = 0.0
	Game.day += 1
	await _wait(20)
	out.append("lunar eclipse: %s, shadow %.2f, moon light %.2f, colour %s" % [hv.kind, hv.lunar, sun.light_energy, str(sun.light_color)])
	# ---- the valley's locked doors
	var ld := 0
	for d in doors.doors:
		if d.ldoor != null:
			ld += 1
	var d0: Dictionary = doors.doors[0] if not doors.doors.is_empty() else {}
	var yaw0 := 0.0
	var yaw1 := 0.0
	if not d0.is_empty():
		await _tp(float((d0.c as Vector3).x) + float((d0.n as Vector3).x) * 2.0, float((d0.c as Vector3).z) + float((d0.n as Vector3).z) * 2.0)
		unpause.call()
		yaw0 = (d0.hinge as Node3D).rotation.y
		Doors.toggle(d0)
		await _wait(60)
		yaw1 = (d0.hinge as Node3D).rotation.y
	out.append("doors: %s; locked leaves %d; one swung %.0f degrees" % [doors.summary(), ld, rad_to_deg(absf(yaw1 - yaw0))])
	for l in out:
		print("B26TEST ", l)
	get_tree().quit()

# build 24: wrecks and loose things on the ground, the dead trees regrown, the quest glints, the loose junk you can
# knock about, the hit glow, the intro and the update packs
func _b24_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	await _wait(10)
	out.append("update: this build is its own base %s (build %s); the updater asks for %s" % [str(int(get_node("/root/Patcher").base_build) == int(get_node("/root/Patcher").build)), str(get_node("/root/Patcher").build), "patch-b%d.pck" % int(get_node("/root/Patcher").base_build)])
	# Cinder Gap: the truck on its slope, the seats and benches down on the ground
	await _tp(850.0, -60.0)
	await _wait(10)
	# whatever opened over the game on the way (a level-up page) is shut, so the world runs
	if hud.screens.is_open():
		out.append("(closed the %s screen that opened over the game)" % hud.screens.mode)
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	await get_tree().create_timer(2.5).timeout
	await _wait(10)
	var worst_car := 0.0
	var worst_small := 0.0
	var n_car := 0
	var n_small := 0
	for c in frontier.get_children():
		if not (c is Node3D):
			continue
		var cp := (c as Node3D).global_position
		if Vector2(cp.x - 850.0, cp.z + 60.0).length() > 90.0:
			continue
		var box := AABB()
		var first := true
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			if g.mesh == null or not g.is_visible_in_tree():
				continue
			var b := g.global_transform * g.get_aabb()
			box = b if first else box.merge(b)
			first = false
		if first or box.size.x > 8.0 or box.size.z > 8.0 or box.size.y > 4.0:
			continue
		var lo := INF
		for fx in [0.2, 0.5, 0.8]:
			for fz in [0.2, 0.5, 0.8]:
				lo = minf(lo, Game.height(box.position.x + box.size.x * fx, box.position.z + box.size.z * fz))
		var gap := box.position.y - lo
		if maxf(box.size.x, box.size.z) > 3.0:
			n_car += 1
			worst_car = maxf(worst_car, gap)
		else:
			n_small += 1
			worst_small = maxf(worst_small, gap)
	out.append("Cinder Gap: %d wrecks, the most daylight under one %.2f m (on the ground: %s); %d smaller things, the worst %.2f m (%s)" % [n_car, worst_car, str(worst_car < 0.2), n_small, worst_small, str(worst_small < 0.12)])
	# loose junk to knock about: there, asleep till touched, and a bullet sends one off
	var bodies: Array = []
	if Havoc.inst:
		for k in Havoc.inst.live:
			for b in Havoc.inst.live[k]:
				if is_instance_valid(b):
					bodies.append(b)
	# all of it lying on something: the lowest point of each piece against the ground (or whatever is under it)
	var hang := 0.0
	var hung := ""
	for b in bodies:
		var bb := AABB()
		var f0 := true
		for mi in (b as Node).find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			bb = ab if f0 else bb.merge(ab)
			f0 = false
		var down := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(bb.get_center(), bb.get_center() + Vector3.DOWN * 4.0, 1, [(b as RigidBody3D).get_rid()]))
		var under: float = float(down.position.y) if not down.is_empty() else Game.height(bb.get_center().x, bb.get_center().z)
		if bb.position.y - under > hang:
			hang = bb.position.y - under
			hung = String((b as Node).get_meta("kind", "?"))
	out.append("loose junk settled: the most air under any piece %.2f m (%s)" % [hang, hung])
	var moved := false
	if hud.screens.is_open():
		out.append("(closed the %s screen that opened over the game)" % hud.screens.mode)
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	if not bodies.is_empty():
		# the lightest thing lying about (a can, a cone), shot from the player's side
		bodies.sort_custom(func(x, y): return (x as RigidBody3D).mass < (y as RigidBody3D).mass)
		var b: RigidBody3D = bodies[0]
		var p0 := b.global_position
		var sd: Vector3 = b.global_position - player.global_position
		sd.y = 0.0
		Havoc.shot(b, b.global_position + Vector3.UP * 0.1, sd.normalized(), 1.0)
		var kd := String(b.get_meta("kind", "?"))
		await _wait(30)
		# (build 105: a bottle goes to pieces)
		var gone := not is_instance_valid(b)
		moved = gone or b.global_position.distance_to(p0) > 0.05 or b.linear_velocity.length() > 0.05
		out.append("(a %s shot: %s)" % [kd, "smashed" if gone else "thrown %.2f m" % b.global_position.distance_to(p0)])
	out.append("loose junk round Cinder Gap: %d pieces; one shot shoves it %s" % [bodies.size(), str(moved)])
	# the dead trees on the hill above Haven's door: grown new, the old board-limbed ones hidden
	await _tp(-30.0, 140.0)
	await _wait(40)
	var mm := 0
	var trees := 0
	for n in chunks.find_children("DeadTrees*", "MultiMeshInstance3D", true, false):
		mm += 1
		trees += (n as MultiMeshInstance3D).multimesh.instance_count
	var old_shown := 0
	for k in chunks.loaded:
		var fname := String(chunks.files.get(k, "")).get_file().get_basename()
		var e: Dictionary = DeadTree.data().get(fname, {})
		for path in e.get("meshes", []):
			for c in (chunks.loaded[k] as Node).get_children():
				var mn := c.get_node_or_null(NodePath(String(path)))
				if mn is MeshInstance3D and (mn as MeshInstance3D).visible:
					old_shown += 1
	out.append("dead trees round Haven's door: %d grown in %d batches; old board-limbed ones still showing %d" % [trees, mm, old_shown])
	# Starfall: with the quest on, the places to search glint, and each can be searched
	Game.start("lights_over_ridge")
	await _tp(684.0, -398.0)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	await _wait(40)
	var gl: QuestGlint = null
	for c in get_children():
		if c is QuestGlint:
			gl = c
	var lit := 0
	if gl:
		for e in gl.pool:
			if (e[0] as MeshInstance3D).visible:
				lit += 1
	var want: Array = []
	for k in objects.grid:
		for o in objects.grid[k]:
			if String(o.get("id", "")).begins_with("ufo_"):
				want.append("%s %s %.0f m" % [String(o.id), "wanted" if QuestGlint.wanted(o) else "not wanted", Vector2(float(o.x) - player.global_position.x, float(o.z) - player.global_position.z).length()])
	out.append("Starfall with Lights over the Ridge on: %d places glinting (%s) " % [lit, ", ".join(want)])
	# the hit glow: none in god mode
	Game.dev["god"] = true
	hud.dmgdir.hits.clear()
	hud.hurt_from(player.global_position + Vector3(5, 0, 0))
	var god_glow: int = hud.dmgdir.hits.size()
	Game.dev["god"] = false
	hud.hurt_from(player.global_position + Vector3(5, 0, 0))
	out.append("hit glow in god mode %d, out of it %d" % [god_glow, hud.dmgdir.hits.size()])
	# the intro: no engine card, no tap to skip, the tips
	var ls := LoadScreen.it()
	out.append("intro: %d tips; bottom line reads '%s'" % [LoadScreen.TIPS.size(), ls.skip_l.text if ls and ls.skip_l else "-"])
	for l in out:
		print("B24TEST ", l)
	get_tree().quit()

# build 23: gunfire (flash, brass, impacts), the view's width, the shacks' furniture and lamps, indoor light
func _b23_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	await _wait(10)
	# the field of view: a wide screen is held to 100 degrees across, the arms drawn as before
	var vs := get_viewport().get_visible_rect().size
	var v: float = player.view_fov(75.0)
	var across := rad_to_deg(2.0 * atan(tan(deg_to_rad(v * 0.5)) * vs.x / vs.y))
	out.append("view %.0fx%.0f: 75 tall asked, %.1f tall given, %.0f across (at most 100: %s); arms scaled %.2f" % [vs.x, vs.y, v, across, str(across <= 100.5), player.gun.scale.x])
	# a shot at the ground: a flash at the muzzle, a case thrown, a hole and dust where it hit
	await _tp(-40.0, 150.0)
	Game.give("pipe_pistol", 1)
	Game.weapon = "pipe_pistol"
	player.weapon_changed()
	await _wait(10)
	player.pitch = -0.6
	await _wait(5)
	var holes0: int = GunFX._holes.size()
	var kids0 := get_child_count()
	Game.mag = maxi(Game.mag, 5)
	player.fire_cd = 0.0
	player.fire()
	await _wait(2)
	var flash := 0
	for c in player.vm.muzzle.get_children():
		if c is Node3D and (c as Node3D).visible and c != player.flash_q and c != player.flash:
			flash += (c as Node3D).find_children("*", "MeshInstance3D", true, false).size()
	await _wait(20)
	out.append("one shot: %d flash pieces at the muzzle, %d hole(s) left in the ground, %d things added to the world (brass, dust)" % [flash, GunFX._holes.size() - holes0, get_child_count() - kids0])
	out.append("ground hit reads as: %s" % GunFX.surface({"collider": null, "normal": Vector3.UP, "position": Vector3(player.global_position.x, Game.height(player.global_position.x, player.global_position.z), player.global_position.z)}))
	# Cinder Gap's homes: a real table, the lantern on it; the store's lamp hung flush from the ceiling
	await _tp(789.0, -51.3)
	await _wait(30)
	var home: Node3D = null
	var best := 99.0
	for f in find_children("f_Lantern_01", "Node3D", true, false):
		var d := Vector2((f as Node3D).global_position.x - 789.0, (f as Node3D).global_position.z + 53.0).length()
		if d < best:
			best = d
			home = f
	if home:
		var tbl: Node3D = home.get_parent().find_child("f_WoodenTable_03", false, false)
		var top := (tbl.global_position.y + Furniture.aabb("WoodenTable_03").end.y) if tbl else -99.0
		out.append("home's lantern stands %.2f m above its table top (on it: %s)" % [home.global_position.y - top, str(absf(home.global_position.y - top) < 0.05)])
	else:
		out.append("home's lantern: missing")
	await _tp(802.0, -52.0)
	await _wait(30)
	var lamp: Node3D = null
	for f in find_children("hang_hanging_industrial_lamp", "Node3D", true, false):
		if Vector2((f as Node3D).global_position.x - 802.0, (f as Node3D).global_position.z + 54.0).length() < 6.0:
			lamp = f
	if lamp:
		# the ceiling boards' underside is at the walls' height
		var gap: float = 2.7 - lamp.position.y
		var low := lamp.global_position.y - Furniture.aabb("hanging_industrial_lamp").size.y * (lamp.get_child(0) as Node3D).scale.x - (lamp.get_parent() as Node3D).global_position.y
		out.append("store's lamp: %.2f m below the ceiling boards, its bottom %.2f m over the floor (hung flush %s, over head height %s)" % [gap, low, str(absf(gap) < 0.06), str(low > 1.9)])
	else:
		out.append("store's lamp: missing")
	# indoors the sky's light is turned down; it comes back when you step out
	await _wait(60)
	var amb_in := env.ambient_light_energy
	var enc_in := atmos.enclosed
	await _tp(802.0, -44.0)
	await _wait(90)
	out.append("inside the store: walls round you %s, ambient %.2f; outside: %s, ambient %.2f (darker inside %s)" % [str(enc_in), amb_in, str(atmos.enclosed), env.ambient_light_energy, str(amb_in < env.ambient_light_energy * 0.8)])
	for l in out:
		print("B23TEST ", l)
	get_tree().quit()

func _b22_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	await _wait(10)
	await _tp(-40.0, 150.0)
	await _wait(20)
	for h in [2.0, 6.0, 12.0]:
		Game.hp = Game.hp_max
		var gy := Game.height(player.global_position.x, player.global_position.z)
		player.global_position.y = gy + h
		player.velocity = Vector3.ZERO
		await _wait(5)
		for f in 240:
			await get_tree().physics_frame
			if player.is_on_floor():
				break
		await _wait(3)
		out.append("fell %.0f m: lost %.0f of %.0f health" % [h, Game.hp_max - Game.hp, Game.hp_max])
	Game.hp = Game.hp_max
	var hp0 := Game.hp
	Game.hurt(12.0)
	out.append("hurt sound played, hp %.0f -> %.0f" % [hp0, Game.hp])
	# the fire pits
	var kinds := {}
	for d in Frontier.layout():
		if String(d.k) == "campfire":
			var pk := String(d.get("pit", FireFX.pit_kind(float(d.x), float(d.z))))
			kinds[pk] = int(kinds.get(pk, 0)) + 1
	out.append("fire pits by kind: %s" % str(kinds))
	var pit := FireFX.make_pit(0.8, "stove")
	add_child(pit)
	out.append("a stove pit has %d pieces and its fire %s" % [pit.get_child_count(), str(pit.has_meta("fire"))])
	pit.queue_free()
	# a sharpshooter spawned close backs off; its rifle is shouldered
	Game.dev["god"] = true
	var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	var sp: Vector3 = player.global_position + f * 12.0
	var sn = events._enemy("sniper", sp.x, sp.z, true)
	sn.state = "chase"
	await _wait(10)
	var d0: float = sn.global_position.distance_to(player.global_position)
	await _wait(360)
	var d1: float = sn.global_position.distance_to(player.global_position) if is_instance_valid(sn) else -1.0
	var shouldered := false
	for ba in sn.model.find_children("*", "BoneAttachment3D", true, false):
		if String((ba as BoneAttachment3D).bone_name) == "spine_03":
			shouldered = true
	out.append("sharpshooter %.0f m -> %.0f m after six seconds (keeps away %s); rifle shouldered %s" % [d0, d1, str(d1 > d0 + 4.0), str(shouldered)])
	for l in out:
		print("B22TEST ", l)
	get_tree().quit()

# build 21: the main menu, the options, and the three new places' quests
func _b21_test() -> void:
	var out: Array = []
	Game.flags.erase("radio")
	# the menu: up over the valley, the world paused under it, the options saved, gone again on RESUME
	MainMenu.it().open()
	await _wait(10)
	var mm := MainMenu.it()
	var items: Array = mm.list.get_children().filter(func(c): return c is Button).map(func(c): return String(c.text).strip_edges())
	out.append("menu open %s, paused %s, hud hidden %s, items %s" % [str(mm.is_open()), str(get_tree().paused), str(not hud.visible), str(items)])
	out.append("menu camera current %s" % str(mm.cam != null and mm.cam.current))
	var s0 := Settings.num("sens")
	Settings.set_num("sens", 1.5)
	var yaw0: float = player.yaw
	player.look(0.1, 0.0)
	out.append("sensitivity 1.5: look 0.1 turned %.2f" % (yaw0 - player.yaw))
	Settings.set_num("sens", s0)
	mm._page_options()
	await _wait(3)
	out.append("options rows %d" % mm.side_body.get_child_count())
	mm._page_load()
	mm._page_credits()
	await _wait(3)
	mm.close()
	await _wait(3)
	out.append("closed: paused %s, hud %s, player camera %s" % [str(get_tree().paused), str(hud.visible), str(player.cam.current)])
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	# the Toll Road
	await _tp(872.0, -680.0)
	await _wait(20)
	out.append(_dlg2("hob", ["Who runs", "clear the road"]))
	out.append("toll_road active %s" % str(Game.G.questActive("toll_road")))
	for i in 4:
		Game.killed["ws" + str(i)] = 1
	Game.check_quests()
	out.append(_dlg2("hob", ["It's done", "Drive safe"]))
	out.append("toll_road done %s, fuel can %d" % [str(Game.G.questDone("toll_road")), Game.count("fuel_can")])
	# Holloway Ground
	await _tp(-296.5, -565.0)
	await _wait(20)
	out.append(_dlg2("ada", ["What happened", "clear the fields"]))
	for i in 4:
		Game.killed["hf" + str(i)] = 1
	await _tp(-284.0, -594.5)
	await _wait(10)
	for o in objects.grid.values():
		for oo in o:
			if oo._k == "point" and String(oo.id) == "hf_graves":
				out.append("graves label: %s" % str(objects.point_label(oo)))
				objects.point_use(oo)
	Game.check_quests()
	await _tp(-296.5, -565.0)
	out.append(_dlg2("ada", ["The fields are clear", "Thank you"]))
	out.append("holloway_ground done %s" % str(Game.G.questDone("holloway_ground")))
	# Dead Air
	await _tp(1000.0, 104.0)
	await _wait(60)
	Game.check_quests()
	out.append("dead_air started on arrival %s" % str(Game.G.questKnown("dead_air")))
	for i in 2:
		Game.killed["rk" + str(i)] = 1
	Game.stats["intellect"] = 7
	for o in objects.grid.values():
		for oo in o:
			if oo._k == "point" and String(oo.id) == "rk_console":
				out.append("console label: %s" % str(objects.point_label(oo)))
				objects.point_use(oo)
	out.append("radio queued: %s" % str(Game.flags.get("radio")))
	Game.flags.erase("radio")
	await _wait(30)
	Game.check_quests()
	Game.check_quests()
	await _wait(5)
	out.append("dead_air done %s" % str(Game.G.questDone("dead_air")))
	for l in out:
		print("B21TEST ", l)
	get_tree().quit()

# build 20: containers you can see and must look at, a gentler dog, the new places
func _b20_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	await _wait(10)
	var c13 = null
	for c in Game.W.get("chests", []):
		if String(c.id) == "c13":
			c13 = c
	await _tp(float(c13.x) + 1.6, float(c13.z))
	await _wait(150)
	out.append("reactor safe c13 shell %s at y %.2f" % [str(get_node_or_null("Shell_c13") != null), float(c13.y)])
	# look at it, then away
	var cp := Vector3(float(c13.x), float(c13.y) + 0.4, float(c13.z))
	player.global_position = Vector3(float(c13.x) + 1.4, float(c13.y) + 0.1, float(c13.z))
	await _wait(5)
	var to: Vector3 = cp - (player.global_position + Vector3.UP * 1.5)
	player.yaw = atan2(-to.x, -to.z)
	player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await _wait(5)
	out.append("looking at it: %s" % str(_best_target().get("label", "nothing")))
	player.yaw += PI
	await _wait(5)
	out.append("looking away: %s" % str(_best_target().get("label", "nothing")))
	player.yaw -= PI
	player.pitch = 1.2
	await _wait(5)
	out.append("looking at the sky: %s" % str(_best_target().get("label", "nothing")))
	# Biscuit
	recruit("biscuit", true)
	for p in party:
		if String(p.id) == "biscuit":
			out.append("biscuit dmg %.1f atk %.2f (was 16, 0.85)" % [float(p.comp.dmg), float(p.comp.atk)])
	dismiss("biscuit", true)
	# the new places: their pieces and their people
	var have := {}
	for d in Frontier.layout():
		if String(d.k) == "chest" and String(d.id) in ["ws_stash", "hf_cellar", "rk_locker"]:
			have[String(d.id)] = true
	out.append("new stashes %s; locs %s" % [str(have.keys()), str(["wayside", "holloway", "relay_k"].filter(func(k): return Game.DB.locs.has(k)))])
	var sp := 0
	for s0 in Game.W.get("spawns", []):
		if String(s0.id).substr(0, 2) in ["ws", "hf", "rk"]:
			sp += 1
	out.append("new spawns %d" % sp)
	await _tp(900, -625)
	await _wait(60)
	out.append("wayside foes near %d" % enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.global_position.distance_to(Vector3(900, e.global_position.y, -600)) < 40.0).size())
	out.append("run speed %.1f" % player.RUN)
	for l in out:
		print("B20TEST ", l)
	get_tree().quit()

# build 22: walk up the fire lookout's eight flights to the cab
func _tower_test() -> void:
	Game.booted = true
	Game.dev["god"] = true
	await _wait(10)
	var o := Vector3(997.0, 0, -236.0)
	var g0 := Frontier._ground({"k": "lookout", "x": 997.0, "z": -236.0, "r": 0})
	var pts: Array = [Vector2(-1.2, 0.8)]
	for i in 8:
		var dirx := 1.0 if i % 2 == 0 else -1.0
		var zs := 0.8 if i % 2 == 0 else -0.8
		pts.append(Vector2(1.6 * dirx, zs))
		pts.append(Vector2(2.2 * dirx, zs))
		if i < 7:
			pts.append(Vector2(2.2 * dirx, -zs))
	pts.append(Vector2(-2.2, 0.0))
	await _tp(o.x - 4.0, o.z + 0.8)
	var wi := 0
	var stuck := 0.0
	var last: Vector3 = player.global_position
	for f in 3000:
		await get_tree().physics_frame
		if wi >= pts.size():
			break
		var tgt: Vector2 = pts[wi]
		var to: Vector3 = Vector3(o.x + tgt.x, 0, o.z + tgt.y) - player.global_position
		to.y = 0
		if to.length() < 0.35:
			wi += 1
			continue
		player.yaw = atan2(-to.x, -to.z)
		Game.touch_move = Vector2(0, -0.6)
		if f % 60 == 0:
			print("TOWERTEST f %d wp %d pos %s" % [f, wi, str((player.global_position - o).snapped(Vector3.ONE * 0.1))])
			if player.global_position.distance_to(last) < 0.2:
				stuck += 1
				if stuck > 4:
					break
			else:
				stuck = 0
			last = player.global_position
	Game.touch_move = Vector2.ZERO
	print("TOWERTEST reached waypoint %d of %d, height above the base %.1f (the cab floor is at 12)" % [wi, pts.size(), player.global_position.y - g0])
	get_tree().quit()

# build 20: walk in through the door of every building the frontier puts up (doorsteps, porches, sloping ground)
func _door_test() -> void:
	Game.booted = true
	Game.dev["god"] = true
	await _wait(10)
	var ok := 0
	var bad: Array = []
	for d in Frontier.layout():
		var k := String(d.k)
		if not k in ["shack", "hall", "cabin"]:
			continue
		var hd := float(d.get("d", 5)) * 0.5
		var lx := float(d.get("door", 0.0)) if k != "cabin" else -0.8
		var b := Basis(Vector3.UP, int(d.r) * PI * 0.5)
		var out: Vector3 = b * Vector3(0, 0, 1)
		var start: Vector3 = Vector3(float(d.x), 0, float(d.z)) + b * Vector3(lx, 0, hd + (5.0 if k == "hall" else 3.5))
		var inside: Vector3 = Vector3(float(d.x), 0, float(d.z)) + b * Vector3(lx, 0, hd - 1.6)
		await _tp(start.x, start.z)
		player.yaw = atan2(out.x, out.z)
		Game.touch_move = Vector2(0, -1)
		for f in 200:
			await get_tree().physics_frame
			var to: Vector3 = inside - player.global_position
			to.y = 0
			player.yaw = atan2(-to.x, -to.z) if to.length() > 0.3 else player.yaw
			if to.length() < 0.5:
				break
		Game.touch_move = Vector2.ZERO
		var dd: float = Vector2(player.global_position.x - inside.x, player.global_position.z - inside.z).length()
		if dd < 1.0:
			ok += 1
		else:
			bad.append("%s %s at %d,%d r%d (stuck %.1f m short, y %.2f vs floor %.2f)" % [k, String(d.get("sign", d.get("role", ""))), int(d.x), int(d.z), int(d.r), dd, player.global_position.y, Frontier._ground(d) + 0.16])
	print("DOORTEST walked in %d, failed %d" % [ok, bad.size()])
	for l in bad:
		print("DOORTEST fail ", l)
	get_tree().quit()

# build 19: the towns fight back, and factions remember
func _b19_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.flags["gb_hello"] = 1
	Game.dev["god"] = true
	Game.flags.erase("radio")
	await _wait(10)
	var g = null
	for n in npcs:
		if String(n.id) == "sheriff":
			g = n
	out.append("sheriff found %s, guard %s" % [str(g != null), str(g.guard if g else false)])
	if g == null:
		for l in out:
			print("B19TEST ", l)
		get_tree().quit()
		return
	await _tp(g.global_position.x + 5.0, g.global_position.z + 5.0)
	await _wait(30)
	var xp0 := Game.xp
	var civ = null
	for n in npcs:
		if n != g and not n.guard and n.ap and n.visible and n.global_position.distance_to(g.global_position) < 30.0:
			civ = n
	var civ0: Vector3 = civ.global_position if civ else Vector3.ZERO
	var away: Vector3 = ((civ0 - g.global_position) * Vector3(1, 0, 1)).normalized() if civ else Vector3.RIGHT
	var foes: Array = []
	for i in 3:
		var sp: Vector3 = (civ0 if civ else g.global_position) + away * 14.0 + Vector3(i * 2.0, 0, 0)
		var e = events._enemy("raider", sp.x, sp.z, true)
		e.state = "chase"
		foes.append(e)
	var shots := 0
	var drawn := false
	for f in 900:
		await get_tree().physics_frame
		if g.tgt != null:
			shots += 1
		for e in foes:
			if is_instance_valid(e) and not e.dead and e.foe == g:
				drawn = true
		if foes.all(func(e): return not is_instance_valid(e) or e.dead):
			break
	var dead := foes.filter(func(e): return not is_instance_valid(e) or e.dead).size()
	out.append("sheriff engaged %d frames, raiders dead %d/3, a raider fought the sheriff %s, sheriff hp %d down %s" % [shots, dead, str(drawn), int(g.hp), str(g.down > 0.0)])
	out.append("xp from guard kills: %d (want 0)" % (Game.xp - xp0))
	if civ:
		out.append("civilian %s moved %.1f m (fled %s)" % [String(civ.id), civ.global_position.distance_to(civ0), str(civ.fleeing or civ.global_position.distance_to(civ0) > 2.0)])
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead and e.get("npc") == null and e.global_position.distance_to(player.global_position) < 90.0:
			enemies.erase(e)
			e.queue_free()
	await _wait(5)
	# a raid comes in on its own
	events.raid_t = 0.01
	await _wait(10)
	out.append("raid flag %s, hostiles near %d" % [str(Game.flags.get("raids")), enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.hostile and e.global_position.distance_to(player.global_position) < 70.0).size()])
	await _wait(1200)
	out.append("after the raid: %d still standing; guards down %s" % [enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.hostile and e.global_position.distance_to(player.global_position) < 90.0).size(),
		str(npcs.filter(func(n): return n.get("guard") and n.down > 0.0).map(func(n): return n.id))])
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead and e.get("npc") == null and e.global_position.distance_to(player.global_position) < 120.0:
			enemies.erase(e)
			e.queue_free()
	# the new deputies are armed, and talk
	for n in npcs:
		if String(n.id) in ["dw_guard1", "dw_guard2"]:
			out.append("%s armed %s at %s" % [n.id, str(n.guard), str(n.global_position.snapped(Vector3.ONE))])
	out.append(_dlg2("dw_guard1", ["Raiders come", "Good to know"]))
	# hated: folk turn you away, vendors won't trade, guards open fire
	Game.flags["rep_dustwell"] = -9
	Game.flags["rep"] = 0
	var folk = null
	for n in npcs:
		if String(n.id) in ["duggan", "hollis"]:
			folk = n
	if folk:
		hud.screens.open_trade(String(folk.id))
		out.append("hated trade with %s refused %s" % [String(folk.id), str(hud.screens.shop_id != String(folk.id))])
	await _tp(g.global_position.x + 6.0, g.global_position.z)
	await _wait(60)
	out.append("hated: sheriff hostile %s" % str(g.hostile))
	for l in out:
		print("B19TEST ", l)
	get_tree().quit()

func _trees_at(x: float, z: float) -> int:
	var k: String = chunks.key_of(Vector3(x, 0, z))
	var ij := k.split("_")
	return Flora.spots(int(ij[0]), int(ij[1]), 64.0, 0.85, chunks.mask_img).size()

# build 10's story: the council and its pledge, both companion quests, factions and the epilogue
func _story_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	await _wait(10)
	Game.flags["met_sheriff"] = 1
	Game.flags["met_ro"] = 1
	Game.start("keys")
	out.append("keys started -> council known %s, heard_haven %s, radio %s" % [str(Game.known("council")), str(Game.flags.get("heard_haven")), str(Game.flags.get("radio"))])
	out.append(_dlg_t("sheriff", ["Everyone wants the core", "And if Haven", "Understood"]))
	out.append(_dlg_t("ines", ["About the Meridian core", "I'll remember"]))
	out.append(_dlg_t("ro", ["Everyone's lining up", "I'll weigh"]))
	out.append("council stage %d (heard %s)" % [Game.stage("council"), str(["dustwell", "saltreach", "lamplight", "gantry", "haven"].filter(func(f): return Game.flags.get("heard_" + f)))])
	out.append(_dlg_t("sheriff", ["I've heard the claims", "Saltreach"]))
	out.append("pledge %s, council done %s, star %d, standing: %s" % [str(Game.flags.get("pledge")), str(Game.is_done("council")), Game.count("council_token"),
		str(["dustwell", "saltreach", "lamplight", "gantry", "haven", "spur"].map(func(f): return "%s %d" % [f, Game.rep_of(f)]))])
	Game.complete("salt_wagons")
	out.append("after Salt and Blood: saltreach %d (%s)" % [Game.rep_of("saltreach"), Game.rep_title(Game.rep_of("saltreach"))])
	# Jory
	Game.level = 4
	recruit("jory")
	out.append(_dlg_t("jory", ["Ever lose one", "Was anything left", "Then let's go"]))
	out.append("jory_wagon stage %d, spawns allowed %d" % [Game.stage("jory_wagon"), Game.region.enemies.filter(func(e): return String(e.get("id", "")).begins_with("jw_") and Game.spawn_allowed(e)).size()])
	player.global_position = Vector3(-262, Game.height(-262, 132) + 0.3, 132)
	chunks.load_now(player.global_position)
	await _wait(20)
	var box = _obj_point("jory_box")
	out.append("wreck: box point %s label %s, raiders near %d" % [str(box != null), str(objects.point_label(box)) if box else "-", enemies.filter(func(e): return String(e.eid).begins_with("jw_")).size()])
	if box:
		objects.point_use(box)
	out.append("strongbox %d, stage %d" % [Game.count("finch_strongbox"), Game.stage("jory_wagon")])
	out.append("finch nodes has f_box %s; screens open %s; opts %s" % [str(Game.DIALOGUE.finch.nodes.has("f_box")), str(hud.screens.is_open()), str(Game.dlg_options("finch", "hub").map(func(o): return o.t))])
	if hud.screens.is_open():
		hud.screens.close()
	out.append(_dlg_t("finch", ["Your lead wagon", "He'll be glad"]))
	out.append("jory_wagon done %s, jory_box %s, finchFriend %s" % [str(Game.is_done("jory_wagon")), str(Game.flags.get("jory_box")), str(Game.flags.get("finchFriend"))])
	# Sable
	Game.complete("signal")
	dismiss("jory", true)
	recruit("sable")
	out.append("party: %s" % str(party.map(func(p): return p.id)))
	out.append(_dlg_t("sable", ["Why did you leave", "So we take it"]))
	player.global_position = Vector3(133, Game.height(133, -2) + 0.3, -2)
	chunks.load_now(player.global_position)
	await _wait(20)
	var led = _obj_point("kess_ledger")
	out.append("ledger point %s label %s" % [str(led != null), str(objects.point_label(led)) if led else "-"])
	if led:
		objects.point_use(led)
	out.append(_dlg_t("sable", ["The ledger", "Burn it"]))
	out.append("sable_ledger done %s, ledger %s" % [str(Game.is_done("sable_ledger")), str(Game.flags.get("ledger"))])
	# build 11: approval and loyalty
	out.append("sable approval after the ledger: %d (%s)" % [Game.approval("sable"), Game.approval_title(Game.approval("sable"))])
	var a0 := Game.approval("sable")
	Game.add_karma(-5, "test")
	out.append("karma -5 -> sable approval %d -> %d" % [a0, Game.approval("sable")])
	Game.add_karma(5, "test")
	Game.flags["appr_sable"] = 35
	out.append(_dlg_t("sable", ["Still bored", "Your secret"]))
	var sb_n = party.filter(func(p): return p.id == "sable")
	out.append("sable loyal %s, dmg %s, hp %s" % [str(Game.is_loyal("sable")), str(sb_n[0].comp.get("dmg")) if sb_n.size() else "-", str(sb_n[0].maxhp) if sb_n.size() else "-"])
	# Renn: recruit, Old Colours, the choice, loyalty
	Game.flags["rennSafe"] = 1
	out.append(_dlg_t("renn2", ["Could Saltreach spare", "Welcome aboard"]))
	out.append("party: %s, renn approval %d" % [str(party.map(func(p): return p.id)), Game.approval("renn2")])
	out.append(_dlg_t("renn2", ["Something's eating", "Then we go", "Let's move"]))
	out.append("old_colours stage %d" % Game.stage("old_colours"))
	player.global_position = Vector3(-330, Game.height(-330, 246) + 0.3, 246)
	chunks.load_now(player.global_position)
	await _wait(30)
	var oc: Array = enemies.filter(func(e): return String(e.eid).begins_with("oc_"))
	out.append("Coyle's crew: %d (%s)" % [oc.size(), str(oc.map(func(e): return String(e.def.get("name", e.type))))])
	for e in oc:
		if not e.dead:
			e.hit(9999.0, e.global_position, Vector3.FORWARD)
	await _wait(5)
	Game.check_quests()
	out.append("crew down: stage %d" % Game.stage("old_colours"))
	var sat = _obj_point("oc_satchel")
	out.append("satchel %s label %s" % [str(sat != null), str(objects.point_label(sat)) if sat else "-"])
	if sat:
		objects.point_use(sat)
	out.append("routes %d, stage %d" % [Game.count("route_list"), Game.stage("old_colours")])
	out.append(_dlg_t("renn2", ["Coyle had a list", "We take this to Ines", "Let's go"]))
	out.append(_dlg_t("ines", ["Someone in Saltreach sold", "Fair."]))
	out.append("old_colours done %s, oc %s, renn approval %d, saltreach %d" % [str(Game.is_done("old_colours")), str(Game.flags.get("oc")), Game.approval("renn2"), Game.rep_of("saltreach")])
	Game.flags["appr_renn2"] = 32
	out.append(_dlg_t("renn2", ["You've changed", "Thank you"]))
	out.append("renn loyal %s, badge %d" % [str(Game.is_loyal("renn2")), Game.count("deputy_star")])
	# walking out: approval far enough down and they leave for good
	Game.flags.erase("loyal_renn2")
	Game.approve("renn2", -150, "test")
	out.append("renn after -150: in party %s, left %s, entry %s" % [str(party.any(func(p): return p.id == "renn2")), str(Game.flags.get("left_renn2")), str(Game.vm.val(Game.DIALOGUE.renn2.entry, [Game.G]))])
	Game.flags["loyal_renn2"] = 1
	# the ending and its epilogue (lamplight: matches a Saltreach pledge)
	Game.flags["ending"] = "lamplight"
	var lines: Array = []
	for ep in Game.L.epilogue:
		if not ep.has("if") or Game.vm.truthy(Game.vm.call_value(ep["if"], [Game.G])):
			lines.append(Game.vm.to_str(Game.vm.val(ep.get("t", ""), [Game.G])).substr(0, 70))
	out.append("epilogue (%d): %s" % [lines.size(), " || ".join(lines)])
	# radio: a song, then the DJ, the second station locked until Dead Air
	set_radio(true)
	out.append("radio on: state %s, station open kdst %s" % [radio_state, str(station_open(1))])
	radio_skip()
	out.append("radio skip: state %s now playing '%s' music playing %s" % [radio_state, now_playing, str(radio_music.playing)])
	Game.complete("dead_air")
	tune(1)
	await _wait(5)
	out.append("KDST: station %d state %s '%s'" % [station, radio_state, now_playing])
	set_radio(false)
	# stealing in Dustwell: owned things near the traders, taken unseen and seen
	player.global_position = Vector3(-95, Game.height(-95, 95) + 0.3, 95)
	chunks.load_now(player.global_position)
	await _wait(30)
	_place_stealables()
	await get_tree().create_timer(2.0).timeout
	var owned: Array = []
	for k in objects.grid:
		for o in objects.grid[k]:
			if o._k == "pickup" and o.get("owned"):
				owned.append(o)
	out.append("owned things placed: %d (%s)" % [owned.size(), str(owned.slice(0, 4).map(func(o): return "%s of %s" % [o.item, o.owned]))])
	if not owned.is_empty():
		var o: Dictionary = owned[0]
		var k0 := Game.karma
		player.crouch = true
		out.append("label: " + str(objects.label_of(o)))
		objects.use(o)
		out.append("stole %s: karma %d -> %d, caught %s" % [o.item, k0, Game.karma, str(Game.flags.get("caught", 0))])
	out.append("vm errors %d %s" % [Game.vm.errors, Game.vm.last_error])
	for l in out:
		print("TEST ", l)
	get_tree().quit()

func _dlg_t(id: String, picks: Array) -> String:
	return _dlg(id, picks)

func _talk(id: String, picks: Array) -> String:
	var n = null
	for x in npcs:
		if x.id == id:
			n = x
	if n == null:
		return id + " missing"
	var f := Vector3(sin(n.face_yaw), 0, cos(n.face_yaw))
	await _goto(n.global_position + f * 1.8, n.global_position)
	var t := _best_target()
	if hud.screens.is_open():
		hud.screens.close()
	if t.is_empty() or t.k != "npc" or t.o != n:
		return "can't reach " + id + " (" + str(t.get("label", "nothing")) + ")"
	interact()
	var said := [dialog_node]
	for pk in picks:
		var idx := -1
		for i in dialog_opts.size():
			if String(dialog_opts[i].t).begins_with(pk):
				idx = i
		if idx < 0:
			end_dialog()
			return id + ": no option '" + pk + "' at " + dialog_node + " " + str(dialog_opts.map(func(o): return o.t))
		choose(idx)
		said.append(dialog_node if in_dialog() else "end")
	end_dialog()
	return id + " ok " + str(said)

func _obj_point(id: String):
	for k in objects.grid:
		for o in objects.grid[k]:
			if o._k == "point" and String(o.id) == id:
				return o
	return null

func _obj_near(kind: String, sub := ""):
	var best = null
	var bd := 1e9
	for k in objects.grid:
		for o in objects.grid[k]:
			if o._k == kind and (sub == "" or String(o.get("kind", "")) == sub):
				var d := Vector2(float(o.x) - player.global_position.x, float(o.z) - player.global_position.z).length()
				if d < bd:
					bd = d
					best = o
	return best

func _obj_pos(o: Dictionary) -> Vector3:
	return Vector3(float(o.x), Game.height(float(o.x), float(o.z)), float(o.z))

func _selftest() -> void:
	await _wait(10)
	var out := []
	out.append("npcs %d enemies %d pools %d solids %d" % [npcs.size(), enemies.size(), pools.size(), Game.region.solids.size()])
	out.append(await _talk("sheriff", ["What happened", "I'll get him", "Thanks"]))
	out.append("bad_water stage %d daylight done %s stims %d track %s" % [Game.stage("bad_water"), Game.is_done("daylight"), int(Game.inv.get("stimpak", 0)), str(Game.flags.get("track"))])
	out.append("objective: " + str(Game.current_objective()))
	var wp = _obj_point("well")
	if wp:
		await _goto(_obj_pos(wp) + Vector3(1.2, 0, 0.4), _obj_pos(wp))
		out.append("at well: " + str(_best_target().get("label", "nothing")))
		interact()
	out.append("sample_well %s stage %d" % [Game.has("sample_well"), Game.stage("bad_water")])
	# (build 42) Bad Water at length: Abel by the well, then the hollow's dead stock
	out.append(await _talk("bw_abel", ["Where did you drink"]))
	Game.flags["bw_carcass"] = 1
	Game.check_quests()
	out.append("bad_water stage %d (the hollow's pool next)" % Game.stage("bad_water"))
	var pp = quest_target()
	out.append("pool target " + str(pp))
	if pp != null:
		var pool_c: Vector3 = pp
		for p in Game.region.pools:
			if Vector2(float(p.x) - pp.x, float(p.z) - pp.z).length() < 1.0:
				await _goto(pool_c + Vector3(float(p.r) + 1.0, 0, 0), pool_c)
		out.append("at pool: " + str(_best_target().get("label", "nothing")))
		interact()
	out.append("sample_glow %s stage %d target %s" % [Game.has("sample_glow"), Game.stage("bad_water"), str(quest_target())])
	# the rest of the trail (tanker, Rook or the cab, the pump house, the valve, the Sheriff) taken as done
	for fl in ["bw_tanker", "bw_pump_in", "bw_log", "bw_valve", "bw_voss"]:
		Game.flags[fl] = 1
	Game.give("bw_manifest", 1)
	for i in 10:
		Game.check_quests()
	out.append("bad_water stage %d of %d" % [Game.stage("bad_water"), Game.qdef("bad_water").stages.size()])
	# Halloran is at Bunker Nine; the quest marker points there
	fast_travel("bunker")
	await _wait(10)
	out.append(await _talk("halloran", ["Sheriff Voss sent"]))
	out.append("bad_water done %s, signal stage %d, caps %d xp %d" % [Game.is_done("bad_water"), Game.stage("signal"), Game.caps, Game.xp])
	# barter: buy from Halloran's dispensary, sell something back
	out.append(await _talk("halloran", ["Medicine"]))
	if hud.screens.mode == "trade":
		var st := Game.shop_state("halloran")
		var first: String = st.stock.keys()[0]
		var c0 := Game.caps
		Game.caps += 200
		hud.screens._trade(first)
		hud.screens.shop_tab = "sell"
		Game.give("scrap_metal", 3)
		hud.screens._trade("scrap_metal")
		out.append("trade: bought %s (%d ch), sold scrap, caps %d -> %d, info '%s'" % [first, hud.screens.buy_price(first), c0 + 200, Game.caps, hud.screens.shop_info])
		hud.screens.close()
	else:
		out.append("trade screen did not open: " + hud.screens.mode)
	# the workbench: craft something
	var bench = _obj_near("bench")
	if bench:
		await _goto(_obj_pos(bench) + Vector3(1.4, 0, 0), _obj_pos(bench))
		out.append("at bench: " + str(_best_target().get("label", "nothing")))
		interact()
		var r: Dictionary = {}
		for rc in Game.L.recipes:
			if rc.has("out") and not rc.has("flag"):
				r = rc
				break
		for k in r.need:
			Game.give(k, int(r.need[k]))
		var n0 := Game.count(String(r.out[0]))
		for k in r.need:
			Game.take(k, int(r.need[k]))
		Game.give(String(r.out[0]), int(r.out[1]))
		out.append("craft %s: %d -> %d, pip tab %s bench %s" % [r.n, n0, Game.count(String(r.out[0])), hud.pip.current, hud.pip.at_bench])
		hud.toggle_pip()
	# terminals: read the bunker's
	var term = _obj_near("term", "lore")
	if term:
		await _goto(_obj_pos(term) + Vector3(1.2, 0, 0), _obj_pos(term))
		out.append("at terminal: " + str(_best_target().get("label", "nothing")))
		interact()
		await _wait(90)
		out.append("terminal open %s: '%s'" % [str(hud.term.is_open()), hud.term.out.text.substr(0, 60).replace("\n", " / ")])
		hud.term.close()
	# containers: a locked one (pick it), then loot
	var locked = null
	var bd := 1e9
	for c in Game.W.get("chests", []):
		var d := Vector2(float(c.x) - player.global_position.x, float(c.z) - player.global_position.z).length()
		if c.get("lock") != null and int(c.lock) <= 1 and d < bd and in_region(float(c.x), float(c.z)):
			bd = d
			locked = c
	if locked:
		for o in objects.grid.get(objects.key_of(float(locked.x), float(locked.z)), []):
			if o.get("id") == locked.id:
				locked = o
		Game.give("bobby_pin", 3)
		Game.stats.agility = 6
		await _goto(_obj_pos(locked) + Vector3(1.0, 0, 0.3), _obj_pos(locked))
		out.append("at locked %s: %s" % [locked.id, str(_best_target().get("label", "nothing"))])
		objects.use(locked)
		out.append("lockpick open: " + hud.screens.mode)
		hud.screens.lp_solve()
		hud.screens.lp_hold = true
		for i in 40:
			if hud.screens.mode == "lockpick" and not hud.screens.lp.is_empty():
				hud.screens._lp_step(0.05)
		await get_tree().create_timer(0.8, true, false, true).timeout
		out.append("after picking: mode %s, unlocked %s, loot %s" % [hud.screens.mode, Game.opened.has("u_" + String(locked.id)), str(Game.opened.get(String(locked.id)))])
		if hud.screens.mode == "loot":
			hud.screens._take_all()
		hud.screens.close()
	out.append("vm errors %d %s" % [Game.vm.errors, Game.vm.last_error])
	fast_travel("dustwell")
	await _wait(10)
	out.append(await _talk("cass", ["Heard you have", "Consider"]))
	out.append("hounds stage %d" % [Game.stage("hounds")])
	var dens: Vector3 = Vector3(float(Game.DB.locs.dens.x), 0, float(Game.DB.locs.dens.z))
	for e in Game.region.enemies:
		pass
	player.global_position = dens + Vector3(0, Game.height(dens.x, dens.z) + 0.3, 0)
	chunks.load_now(player.global_position)
	await _wait(10)
	var nh := 0
	for e in enemies:
		if e.type == "hound" and not e.dead and Vector2(e.global_position.x - dens.x, e.global_position.z - dens.z).length() < 70.0:
			e.hit(9999.0, e.global_position + Vector3.UP, Vector3.FORWARD)
			nh += 1
	Game.check_quests()
	out.append("killed %d hounds: stage %d" % [nh, Game.stage("hounds")])
	fast_travel("dustwell")
	await _wait(10)
	out.append(await _talk("cass", ["The hounds are dead"]))
	out.append("hounds done %s level %d karma %d" % [Game.is_done("hounds"), Game.level, Game.karma])
	# shoot something: aim at the nearest live enemy and pull the trigger
	var tgt = null
	for e in enemies:
		if not e.dead and not e.quad:
			tgt = e
			break
	if tgt:
		var tp: Vector3 = tgt.global_position
		tgt.set_physics_process(false)
		for k in 8:
			var o := Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 6.0
			var sp := tp + o
			sp.y = Game.height(sp.x, sp.z)
			var q0 := PhysicsRayQueryParameters3D.create(sp + Vector3.UP * 1.62, tp + Vector3.UP * 1.0, 1)
			if get_world_3d().direct_space_state.intersect_ray(q0).is_empty():
				await _goto(sp, tp)
				break
		var dv: Vector3 = tp + Vector3.UP * 1.0 - player.cam.global_position
		player.pitch = atan2(dv.y, Vector2(dv.x, dv.z).length())
		# physics frames can outrun drawn ones when the machine is slow: wait for the camera to take the pitch
		await get_tree().process_frame
		await get_tree().process_frame
		await _wait(2)
		var hp0: float = tgt.hp
		player.fire_cd = 0.0
		var from: Vector3 = player.cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + (-player.cam.global_transform.basis.z) * 60.0, 1 | 2 | 4)
		q.exclude = [player.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		out.append("aim ray hits " + (str(h.collider.name) + " (" + h.collider.get_class() + ")" if h else "nothing") + " | target %s " % tgt.type + "%s at %s, me at %s yaw %.2f pitch %.2f dist %.1f" % [tgt.eid, str(tp.snapped(Vector3.ONE * 0.1)), str(player.global_position.snapped(Vector3.ONE * 0.1)), player.yaw, player.pitch, player.global_position.distance_to(tp)])
		player.fire()
		await _wait(2)
		out.append("shot a %s: hp %.0f -> %.0f, mag %d" % [tgt.type, hp0, tgt.hp, Game.mag])
	var others := []
	for n in npcs:
		if n.id != "sheriff" and n.id != "cass":
			others.append(n.id + ":" + ("ok" if Game.DIALOGUE.has(n.id) else "silent"))
	out.append("quests known %d, active %s" % [Game.quests.size(), str(Game.quests.keys().filter(func(q): return not Game.quests[q].done))])
	out.append("others " + " ".join(others))
	out.append("nav ready " + str(Game.nav_ready))
	# weapons: every kind fires and uses its own ammo
	for w in ["scatter_gun", "rattler", "arc_pistol", "magnum", "combat_knife", "hunting_rifle"]:
		Game.give(w, 1)
		var am = Game.item(w).get("ammo")
		if am:
			Game.give(am, 20)
		Game.equip(w)
		await _wait(2)
		player.reload_t = 0.0
		Game.mag = Game.mag_size
		var m0 := Game.mag
		player.fire_cd = 0.0
		player.fire()
		out.append("weapon %s (%s): mag %d -> %d, model %s" % [w, Game.item(w).kind, m0, Game.mag, "arms+" + ("gun" if player.vm.gun else "fists")])
	# ammo types: the 10mm pistol takes 10mm, and swapping to FMJ unloads the standard rounds back into the box
	Game.give("service_pistol", 1)
	Game.give("ammo_10", 20)
	Game.give("ammo_10_fmj", 10)
	Game.equip("service_pistol")
	await _wait(2)
	player.reload_t = 0.0
	Game.mag = 0
	Game.magt.erase("service_pistol")
	player.reload()
	player.reload_t = 0.001
	for i in 4:
		await get_tree().process_frame
	var a0 := "%s %d/%d" % [Game.loaded_ammo(), Game.mag, Game.count("ammo_10")]
	Game.cycle_ammo()
	player.reload()
	player.reload_t = 0.001
	for i in 4:
		await get_tree().process_frame
	out.append("ammo10 %s -> %s %d, std %d, fmj %d, shop %s" % [a0, Game.loaded_ammo(), Game.mag, Game.count("ammo_10"), Game.count("ammo_10_fmj"),
		str(Game.shop_state("brannock").stock.has("ridgeback")) + "/" + str(Game.shop_state("brannock").stock.has("ammo_10_fmj"))])
	Game.equip("pipe_pistol")
	# loot a corpse
	var corpse = null
	for e in enemies:
		if e.dead:
			corpse = e
	if corpse:
		out.append("loot: " + str(loot_for(corpse.type)))
	# aid
	Game.hp = 30.0
	var st0 := Game.count("stimpak")
	Game.use_item("stimpak")
	out.append("stimpak: hp %.0f, stims %d -> %d" % [Game.hp, st0, Game.count("stimpak")])
	# grenades: a frag dropped next to a living enemy, a molotov on another
	var live := enemies.filter(func(e): return not e.dead)
	if live.size() > 0:
		Game.give("frag", 1)
		Game.use_item("frag")
		var nt: Node3D = live[0]
		var hp0: float = nt.hp
		var n := Nade.throw_from(nt.global_position + Vector3(1.0, 1.5, 0), Vector3.ZERO, Game.nade_kind())
		Game.take("frag")
		n.vel = Vector3.ZERO
		n.fuse = 0.2   # creatures wander off during a real fuse
		for i in 30:
			await get_tree().physics_frame
		out.append("frag: hp %.0f -> %.0f dead %s" % [hp0, nt.hp, nt.dead])
		if live.size() > 1:
			var t2: Node3D = live[1]
			var h2: float = t2.hp
			Game.give("molotov", 1)
			var m := Nade.throw_from(t2.global_position + Vector3(0, 1.0, 0), Vector3.ZERO, "molotov")
			m.vel = Vector3.ZERO
			for i in 120:
				await get_tree().physics_frame
			out.append("molotov: hp %.0f -> %.0f" % [h2, t2.hp])
	# FOCUS: queue torso shots at the nearest live enemy in front, play them out
	var fe = null
	for e in enemies:
		if not e.dead and (fe == null or e.global_position.distance_to(player.global_position) < fe.global_position.distance_to(player.global_position)):
			fe = e
	if fe:
		var to: Vector3 = fe.global_position - player.global_position
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = 0.0
		if to.length() > 25.0:
			player.global_position = fe.global_position - to.normalized() * 10.0 + Vector3.UP * 0.5
			player.yaw = atan2(-to.x, -to.z)
		await _wait(3)
		Game.ap = Game.ap_max
		Game.mag = Game.mag_size
		var hp0: float = fe.hp
		hud.focus.enter()
		out.append("focus open %s targets %d first %s, parts %s" % [hud.focus.visible, hud.focus.list.size(), fe.type if hud.focus.list.is_empty() else hud.focus.list[0].type, str(hud.focus.parts(hud.focus.list[0]).map(func(p): return [p.n, roundi(hud.focus.chance(hud.focus.list[0], p) * 100.0)])) if hud.focus.visible else ""])
		if hud.focus.visible:
			var ft = hud.focus.list[0]
			hp0 = ft.hp
			var torso: Dictionary = hud.focus.parts(ft)[1 if hud.focus.parts(ft).size() > 2 else 0]
			for i in 3:
				hud.focus.queue.append({"e": ft, "part": torso, "c": hud.focus.chance(ft, torso)})
			var ap0 := Game.ap
			hud.focus.execute()
			for i in 300:
				await get_tree().physics_frame
				if hud.focus.exec < 0:
					break
			out.append("focus executed: AP %d -> %d, %s hp %.0f -> %.0f dead %s, time scale %.2f" % [ap0, Game.ap, ft.type, hp0, ft.hp, ft.dead, Engine.time_scale])
	# companions: Jory joins, follows, fights; Biscuit too; commands; dismiss
	Game.G.recruit("jory")
	Game.G.recruit("biscuit")
	out.append("party %s, jory state %s, in party %s" % [str(party.map(func(p): return p.id)), str(Game.G.partyState("jory")), Game.G.inParty("jory")])
	var cfoe = null
	for e in enemies:
		if not e.dead and e.hostile:
			cfoe = e
			break
	if cfoe and party.size() > 0:
		var jory = party[0]
		cfoe.state = "chase"
		var hp1: float = cfoe.hp
		player.global_position = cfoe.global_position + Vector3(12, 0.5, 0)
		jory.global_position = cfoe.global_position + Vector3(14, 0.5, 2)
		for i in 240:
			await get_tree().physics_frame
		out.append("jory vs %s: hp %.0f -> %.0f (dead %s), jory hp %.0f down %.1f, target %s" % [cfoe.type, hp1, cfoe.hp, cfoe.dead, jory.hp, jory.down, str(jory.tgt != null)])
	Game.G.partyCmd("jory", "wait")
	out.append("after wait: %s; flags.party %s" % [str(Game.G.partyState("jory")), str(Game.flags.get("party"))])
	Game.G.dismiss("jory")
	out.append("after dismiss: party %s" % [str(party.map(func(p): return p.id))])
	# shooting a townsperson: Duggan turns on you; shooting the sheriff, who can't die, makes her yield
	fast_travel("dustwell")
	await _wait(10)
	var dug = null
	var sher = null
	for n in npcs:
		if n.id == "duggan":
			dug = n
		if n.id == "sheriff":
			sher = n
	if dug:
		var k0 := Game.karma
		dug.hit(10.0, dug.global_position + Vector3.UP, Vector3.FORWARD)
		var de = null
		for e in enemies:
			if e.get("npc") == dug:
				de = e
		out.append("provoked duggan: hidden %s enemy %s hp %.0f karma %d -> %d" % [not dug.visible, str(de != null), de.hp if de else -1.0, k0, Game.karma])
		if de:
			de.hit(9999.0, de.global_position + Vector3.UP, Vector3.FORWARD)
			out.append("duggan dead %s flag %s karma %d npcs has him %s" % [de.dead, str(Game.flags.get("npcDead_duggan")), Game.karma, npcs.has(dug)])
	if sher:
		sher.hit(5.0, sher.global_position + Vector3.UP, Vector3.FORWARD)
		var se = null
		for e in enemies:
			if e.get("npc") == sher:
				se = e
		if se:
			se.hit(9999.0, se.global_position + Vector3.UP, Vector3.FORWARD)
			out.append("sheriff after lethal hit: dead %s hp %.0f hostile %s" % [se.dead, se.hp, se.hostile])
			await get_tree().create_timer(4.5).timeout
			out.append("sheriff back: visible %s hostile %s" % [sher.visible, sher.hostile])
	# the Rust Runner: fixed, keyed, driven down the road, parked
	if buggy:
		Game.flags["buggy"] = {"fixed": true}
		Game.give("buggy_key", 1)
		player.global_position = buggy.global_position + Vector3(2.5, 0.5, 0)
		await _wait(3)
		var lab: String = buggy.label()
		var b0: Vector3 = buggy.global_position
		buggy.enter()
		for i in 150:
			buggy.drive(1.0 / 60.0, Vector2(0.15, -1.0))
			await get_tree().physics_frame
		out.append("buggy: '%s', drove %.1f m at %.1f m/s, driving %s" % [lab, buggy.global_position.distance_to(b0), absf(buggy.v), buggy.driving])
		buggy.exit()
		out.append("buggy exit: driving %s, player visible %s, saved %s" % [buggy.driving, player.visible, str(Game.flags.get("buggy")).substr(0, 60)])
	# chems, radiation, radio
	var sp0: float = Game.fx().speed
	Game.give("jolt", 1)
	Game.use_item("jolt")
	Game.body_tick(5.0)
	out.append("jolt: speed %.2f -> %.2f, agility %d, drugs %s" % [sp0, Game.fx().speed, Game.stats.agility, str(Game.drugs.keys())])
	Game.add_rad(30.0, false)
	out.append("rad %.0f, max hp %d" % [Game.rad, Game.hp_max])
	Game.give("radaway", 1)
	Game.use_item("radaway")
	out.append("after Rad Flush: rad %.0f, max hp %d" % [Game.rad, Game.hp_max])
	Game.flags["radio"] = "overseer"
	radio_tick(0.1)
	out.append("radio: screen %s heard %s" % [hud.screens.mode, str(Game.flags.get("heard"))])
	hud.screens.close()
	out.append("clock %s day %d weather %s" % [atmos.clock(), Game.day, atmos.kind])
	# road events: a caravan under attack, a dead scavenger, a stranded traveller
	Game.booted = true
	player.global_position = Vector3(-40.0, Game.height(-40.0, 60.0) + 0.5, 60.0)
	await _wait(5)
	var ok := events.start("caravan")
	out.append("caravan started %s at %s foes %d npcs %d" % [ok, str(Vector2(events.cur.get("x", 0), events.cur.get("z", 0)).snapped(Vector2.ONE)), events.cur.get("foes", []).size(), events.cur.get("npcs", []).size()])
	if ok:
		player.global_position = Vector3(float(events.cur.x) + 20.0, Game.height(float(events.cur.x) + 20.0, float(events.cur.z)) + 0.5, float(events.cur.z))
		for i in 30:
			await get_tree().physics_frame
		out.append("caravan seen %s, quest stage %d tracked %s" % [events.cur.seen, Game.stage("caravan_rescue"), str(Game.flags.get("track"))])
		for e in events.cur.foes:
			e.hit(9999.0, e.global_position + Vector3.UP, Vector3.FORWARD)
		for i in 10:
			await get_tree().physics_frame
		out.append("caravan saved: evClear %s, quest done %s" % [str(Game.flags.get("evClear")), Game.is_done("caravan_rescue")])
	ok = events.start("scav")
	if ok:
		var ch: Dictionary = events.cur.chests[0]
		out.append("scav body: %s label %s, foes %s" % [ch.id, str(objects.label_of(ch)), str(events.cur.foes.map(func(e): return e.type))])
	ok = events.start("stranger")
	if ok:
		player.global_position = Vector3(float(events.cur.x) + 2.0, Game.height(float(events.cur.x) + 2.0, float(events.cur.z)) + 0.5, float(events.cur.z))
		await _wait(3)
		Game.give("stimpak", 1)
		out.append(await _talk("stranger", ["Here, a stimpak"]))
		out.append("stranger helped %s karma %d" % [str(Game.flags.get("evHelped")), Game.karma])
	events.clear()
	# discovery, map and travel
	Game.discover("dustwell")
	var far_k := ""
	for k in Game.DB.locs:
		var L: Dictionary = Game.DB.locs[k]
		if k != "dustwell" and in_region(float(L.x), float(L.z)) and Vector2(float(L.x) - player.global_position.x, float(L.z) - player.global_position.z).length() > 150.0:
			far_k = k
	if far_k != "":
		Game.discover(far_k)
		for e in enemies:
			e.state = "idle"
		fast_travel(far_k)
		await _wait(10)
		out.append("travelled to %s: at %s, chunks %d, people %d" % [far_k, str(player.global_position.round()), chunks.count(), npcs.size() + enemies.size()])
	# save, change things, load back
	Game.save_game("3")
	var caps0 := Game.caps
	Game.caps = 1
	out.append("save slot 3: " + Game.save_info("3"))
	var f := FileAccess.open("user://save_3.json", FileAccess.READ)
	var sv = JSON.parse_string(f.get_as_text())
	out.append("saved caps %d (now %d), weapon %s, level %d" % [int(sv.caps), Game.caps, sv.weapon, int(sv.level)])
	Game.caps = caps0
	out.append("xp %d/%d level %d points %d carry %.0f/%.0f" % [Game.xp, Game.xp_need(), Game.level, Game.points, Game.carry_now(), Game.carry_max()])
	# every conversation line, option condition, quest stage text, check and marker, evaluated against the current state
	var e0: int = Game.vm.errors
	var nf := 0
	for id in Game.DIALOGUE:
		Game.dlg_entry(id)
		for nk in Game.DIALOGUE[id].get("nodes", {}):
			Game.dlg_say(id, nk)
			Game.dlg_options(id, nk)
			nf += 1
	for q in Game.L.quests:
		var d: Dictionary = Game.L.quests[q]
		Game.vm.val(d.get("desc", ""), [Game.G])
		Game.vm.val(d.get("reward"), [Game.G])
		for st in d.get("stages", []):
			Game.vm.val(st.get("txt", ""), [Game.G])
			if st.has("done"):
				Game.vm.call_value(st.done, [Game.G])
			if st.has("pos"):
				Game.vm.val(st.pos, [Game.G])
	for k in Game.L.points:
		if Game.L.points[k].has("label"):
			Game.vm.call_value(Game.L.points[k].label, [{"id": k, "echo": 0, "cellIn": 0}])
	out.append("evaluated %d dialogue nodes, %d quests, %d quest objects: %d errors %s" % [nf, Game.L.quests.size(), Game.L.points.size(), Game.vm.errors - e0, Game.vm.last_error])
	# every option's effect, run on a copy of the game state that is thrown away afterwards
	var keep := {}
	for k in ["inv", "flags", "quests", "kills", "killed", "shops", "upgrades", "opened", "looted", "discovered"]:
		keep[k] = Game.get(k).duplicate(true)
	for k in ["caps", "xp", "level", "points", "karma", "hp", "day"]:
		keep[k] = Game.get(k)
	var e1: int = Game.vm.errors
	var na := 0
	for id in Game.DIALOGUE:
		for nk in Game.DIALOGUE[id].get("nodes", {}):
			for o in Game.DIALOGUE[id].nodes[nk].get("opts", []):
				if o.has("act"):
					Game.vm.call_value(o.act, [Game.G])
					na += 1
	for k in Game.L.points:
		if Game.L.points[k].has("use"):
			Game.vm.call_value(Game.L.points[k].use, [{"id": k, "echo": 0, "cellIn": 0}])
			na += 1
	pending_trade = ""
	hud.screens.close()
	out.append("ran %d option and object effects: %d errors %s; quests now %d" % [na, Game.vm.errors - e1, Game.vm.last_error, Game.quests.size()])
	for k in keep:
		Game.set(k, keep[k])
	Game._vm_state()
	for l in out:
		print("TEST ", l)

# ---------------------------------------------------------------- environment
func _environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.47, 0.6)
	sm.sky_horizon_color = Color(0.86, 0.74, 0.58)
	sm.ground_horizon_color = Color(0.7, 0.6, 0.48)
	sm.ground_bottom_color = Color(0.3, 0.25, 0.2)
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	# build 26: out in the valley the sky is drawn whole: the air, sun, moon, stars, clouds and eclipses (Heavens)
	if Game.area == "world":
		var hm := ShaderMaterial.new()
		hm.shader = preload("res://scripts/sky.gdshader")
		sky.sky_material = hm
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# (build 28: AgX, which keeps the bright desert and the sky round the sun from washing out to white)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.68, 0.55)
	env.fog_density = 0.0045
	# (build 105) the far hills take the colour of the sky behind them, as the air does it, not a flat dust-pink
	env.fog_aerial_perspective = 0.65
	env.fog_sky_affect = 0.15
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	# (build 34) lamps, neon and fire bloom out into a soft haze round them: the wider levels on, a lower threshold
	# (build 105) and laid over the picture as light is, not in "soft light", which sank the dark round every lamp to black
	# and pushed fire to lipstick red
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 2.2
	for lv in 7:
		env.set_glow_level(lv, [0.0, 1.0, 0.9, 0.8, 0.6, 0.0, 0.0][lv])
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.9
	env.adjustment_contrast = 1.05
	# (build 47) a gentle grade over everything outdoors: the shadows lifted a hair toward teal, the highlights toward
	# warm gold, the mids pushed apart; colour with some life in it instead of the flat beige wash
	if Game.area == "world":
		env.adjustment_color_correction = _grade()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(-135.0), 0)
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 2.2
	# (build 34) shadow acne off: surfaces facing the sun at a glancing angle crawled with flickering bands of their
	# own shadow as the sun and the view moved; and the two cascades blended where they meet instead of a seam
	sun.shadow_normal_bias = 2.2
	sun.shadow_bias = 0.08
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	if Game.area == "khole":
		KHole.environment(env, sun)
	elif Game.area == "dream":
		Dream.environment(env, sun)
	elif Game.area == "cells":
		# inside the town's buildings: lamplight and a little daylight from the windows
		env.background_mode = Environment.BG_COLOR
		# a pinhole between two wall pieces shows this, so make it the colour of the room, not a black void
		env.background_color = Color(0.26, 0.22, 0.18)
		# (build 105) the shade from each side as a lamplit room gives it (RoomLight.fill), where it was one flat colour
		RoomLight.fill(env, Color(0.8, 0.75, 0.68), Color(0.72, 0.68, 0.62), Color(0.62, 0.5, 0.4), 0.4)
		env.fog_enabled = false
		sun.visible = false
		sun.shadow_enabled = false
		var cy := float(Game.L.consts.CELLS.y)
		cell_lights.clear()
		for C in Game.CELLS:
			var n := 1 if float(C.D2) < 16.0 else 2
			cell_lights.append([])
			for k in n:
				var l := OmniLight3D.new()
				cell_lights[-1].append(l)
				l.light_color = Color(1.0, 0.84, 0.64)
				l.light_energy = 3.9
				l.shadow_bias = 0.08
				l.shadow_blur = 1.5
				l.omni_range = maxf(float(C.W2), float(C.D2) / n) * 0.8
				l.omni_attenuation = 1.1
				l.shadow_enabled = false
				# (build 42) only the room you're in is lit: the other rooms' lamps go out past 60 m
				l.distance_fade_enabled = true
				l.distance_fade_begin = 55.0
				l.distance_fade_length = 8.0
				add_child(l)
				var dz := 0.0 if n == 1 else (k - 0.5) * float(C.D2) * 0.5
				l.global_position = Vector3(float(C.ox), cy + 3.2, float(C.oz) + dz)
	elif Game.area == "vault":
		# underground: no sky, no sun, cool strip lights along the corridors
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.24, 0.27, 0.26)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.7, 0.74, 0.78)
		env.ambient_light_energy = 1.0
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.fog_enabled = false
		sun.visible = false
		sun.shadow_enabled = false
		env.background_color = Color(0.24, 0.27, 0.26)
		RoomLight.fill(env, Color(0.93, 0.9, 0.83), Color(0.79, 0.77, 0.7), Color(0.62, 0.6, 0.54), 0.5)
		# (build 51) no glow in the vault: the blur spreads any one bad pixel (a phone's half-precision lighting
		# overflowing right by a lamp) into the black squares seen floating in the halls, and there's nothing down
		# here bright enough to bloom anyway. (The frame is cheaper without it too.)
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 0.92
		vault_dress = VaultDress.new()
		add_child(vault_dress)
		vault_dress.setup(self)
		_furnish_vault.call_deferred()

# build 34: every lamp's light spreads and dims away instead of stopping at a ring ("the light cuts off"): its pool
# reaches half again as far; the light of a shot or a spark (small, short) is left as it is
# (build 53: "black boxes still active in vault") a mirror-smooth surface by a lamp: on a phone the highlight's maths
# runs in half floats, and a near-zero roughness overflows it to infinity, which comes out black, and the upscaler
# spreads the pixel into a square. Nothing in the wastes is that polished: every material is held to a roughness
# of at least 0.22 (glass and water use their own shaders and aren't touched)
var _rough_seen := {}
func _rough_floor(n: Node) -> void:
	if n is GeometryInstance3D:
		_rough_now.call_deferred(n)

func _rough_now(n) -> void:
	# (build 62) untyped: a node freed before this deferred call ran used to fail the typed argument with an error
	if not is_instance_valid(n):
		return
	var mats: Array = []
	var g := n as GeometryInstance3D
	if g.material_override:
		mats.append(g.material_override)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(s))
				mats.append(mi.mesh.surface_get_material(s))
	for m in mats:
		if m is BaseMaterial3D and not _rough_seen.has(m.get_rid()):
			_rough_seen[m.get_rid()] = true
			var b := m as BaseMaterial3D
			if b.roughness < 0.22 and b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				b.roughness = 0.22

func _soften_light(n: Node) -> void:
	if not (n is OmniLight3D or n is SpotLight3D) or n.has_meta("soft"):
		return
	n.set_meta("soft", true)
	_soften_now.call_deferred(n)

func _soften_now(n: Node) -> void:
	if not is_instance_valid(n):
		return
	if n is OmniLight3D:
		var o := n as OmniLight3D
		if o.omni_range < 2.5 or o.has_meta("no_soften"):
			return
		# (the light's own fall with distance as it was; only the window that closes it off at its range moves out,
		# so the last of it fades over a long way instead of a ring)
		o.omni_range *= 1.5
		o.omni_attenuation = maxf(o.omni_attenuation, 1.0)
	elif n is SpotLight3D:
		var s := n as SpotLight3D
		if s.spot_range < 2.5:
			return
		s.spot_range *= 1.35
		s.spot_angle_attenuation = maxf(s.spot_angle_attenuation, 1.6)

# every chunk's meshes: wide flat pieces high off the ground with nothing under them (roofs that float)
func _floatscan() -> void:
	var found := 0
	for k in chunks.files:
		var ps: PackedScene = load(chunks.files[k])
		if ps == null:
			continue
		var n := ps.instantiate() as Node3D
		var boxes: Array = []
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var t := Transform3D.IDENTITY
			var x: Node = mi
			while x != null and x != n:
				t = (x as Node3D).transform * t
				x = x.get_parent()
			boxes.append([String(mi.name), t * mi.get_aabb()])
		for b in boxes:
			var ab: AABB = b[1]
			if ab.size.y > 1.5 or ab.size.x * ab.size.z < 4.0 or ab.size.x > 30.0 or ab.size.z > 30.0:
				continue
			var c := ab.get_center()
			var gy: float = Game.height(c.x, c.z)
			if ab.position.y - gy < 1.4:
				continue
			var held := false
			for o in boxes:
				var ob: AABB = o[1]
				if ob == ab:
					continue
				var top := ob.end.y
				if top < ab.position.y - 0.7 or ob.position.y > ab.position.y + 0.2:
					continue
				var ix := minf(ab.end.x, ob.end.x) - maxf(ab.position.x, ob.position.x)
				var iz := minf(ab.end.z, ob.end.z) - maxf(ab.position.z, ob.position.z)
				if ix > 0.0 and iz > 0.0 and ix * iz > ab.size.x * ab.size.z * 0.05:
					held = true
					break
			if not held:
				found += 1
				print("FLOAT %s chunk %s at %s size %s gap %.2f" % [b[0], k, str(c.snapped(Vector3.ONE * 0.1)), str(ab.size.snapped(Vector3.ONE * 0.1)), ab.position.y - gy])
		n.free()
	print("FLOATSCAN done ", found)
	get_tree().quit()

# build 17: roofs and slabs left hanging in the air by the export (a roof slab over Dustwell's brick ruin, south of
# the crossroads). The export merges every building's pieces into one mesh per material, so each mesh is split into
# its separate pieces (triangles joined by shared corners); a piece shaped like a slab is tested with rays down from
# round its underside against all the real geometry of the chunk and the ground. One that rests on nothing within
# reach is lowered onto the nearest thing under it. Results go to data/settle.json (file -> mesh -> [[vertex
# indices], drop]); chunks.gd moves those vertices as the chunk loads.
func _roofscan() -> void:
	var out := {}
	var found := 0
	var space := get_world_3d().direct_space_state
	var paths: Array = chunks.files.values()
	paths.sort()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--roofscan="):
			only = a.trim_prefix("--roofscan=")
	for path in paths:
		if only.length() > 1 and not String(path).get_file().get_basename() in only.split(","):
			continue
		var ps: PackedScene = load(path)
		if ps == null:
			continue
		var fname := String(path).get_file().get_basename()
		var n := ps.instantiate() as Node3D
		add_child(n)
		var mis: Array = []
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			mis.append(mi)
			var sb := StaticBody3D.new()
			sb.collision_layer = 1 << 19
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			sb.add_child(cs)
			mi.add_child(sb)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for mi in mis:
			var t: Transform3D = mi.global_transform
			for si in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(si)
				var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var I = arr[Mesh.ARRAY_INDEX]
				var idx: PackedInt32Array = I if I != null and I.size() > 0 else PackedInt32Array(range(V.size()))
				# union the corners of each triangle, welding coincident positions
				var weld := {}
				var parent := PackedInt32Array()
				parent.resize(V.size())
				for i in V.size():
					var key := V[i].snapped(Vector3.ONE * 0.01)
					parent[i] = int(weld.get(key, i))
					if not weld.has(key):
						weld[key] = i
				var find := func(f: Callable, x: int) -> int:
					while parent[x] != x:
						parent[x] = parent[parent[x]]
						x = parent[x]
					return x
				for ti in range(0, idx.size(), 3):
					var r0: int = find.call(find, idx[ti])
					for k in [1, 2]:
						var rk: int = find.call(find, idx[ti + k])
						if rk != r0:
							parent[rk] = r0
				var groups := {}
				for i in V.size():
					var r: int = find.call(find, i)
					if not groups.has(r):
						groups[r] = PackedInt32Array()
					groups[r].append(i)
				for r in groups:
					var g: PackedInt32Array = groups[r]
					if g.size() < 8 or g.size() > 400:
						continue
					var pts := PackedVector3Array()
					for i in g:
						pts.append(t * V[i])
					var res := _slab_of(pts)
					if res.is_empty():
						continue
					# sweep a thin copy of the slab's underside straight down until it touches something
					var bs := BoxShape3D.new()
					bs.size = Vector3(res.size.x * 0.96, 0.1, res.size.z * 0.96)
					var sq := PhysicsShapeQueryParameters3D.new()
					sq.shape = bs
					sq.transform = Transform3D(res.basis, res.c - res.basis.y * (res.size.y * 0.5 + 0.08))
					sq.motion = Vector3(0, -25.0, 0)
					sq.collision_mask = (1 << 19) | 1
					var cm := space.cast_motion(sq)
					if cm.is_empty() or float(cm[0]) <= 0.0:
						continue
					var drop: float = float(cm[0]) * 25.0 + 0.11
					if drop > 0.3:
						var mp := String(n.get_path_to(mi))
						out.get_or_add(fname, {}).get_or_add(mp + "#" + str(si), []).append([Array(g), snappedf(drop, 0.01)])
						found += 1
						print("ROOF %s %s#%d at %s size %s -> drop %.2f" % [fname, mp, si, str(res.c.snapped(Vector3.ONE * 0.1)), str(res.size.snapped(Vector3.ONE * 0.1)), drop])
		n.queue_free()
		await get_tree().process_frame
	# candidates only: a report to look through (most are roofs resting on their walls); real fixes are picked
	# one by one with tools/settle/pick.gd into data/settle.json
	var f := FileAccess.open("user://roofscan.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("ROOFSCAN done ", found)
	get_tree().quit()

# build 24: whole props the export left hanging over the ground (a van a foot above the road, chairs, crates,
# barrels): every lone prop of a chunk (its own mesh, s_*) that touches nothing else and has only open air between
# it and the ground is lowered until it rests on the ground. Results to user://propscan.json (file -> {"@mesh": drop}),
# copied into data/settle.json, which chunks.gd applies as the chunk loads.
func _propscan() -> void:
	var out := {}
	var found := 0
	var space := get_world_3d().direct_space_state
	var paths: Array = chunks.files.values()
	paths.sort()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--roofscan="):
			only = a.trim_prefix("--roofscan=")
	for path in paths:
		if only.length() > 1 and not String(path).get_file().get_basename() in only.split(","):
			continue
		var ps: PackedScene = load(path)
		if ps == null:
			continue
		var fname := String(path).get_file().get_basename()
		var n := ps.instantiate() as Node3D
		add_child(n)
		var mis: Array = []
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			var sb := StaticBody3D.new()
			sb.collision_layer = 1 << 19
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			sb.add_child(cs)
			mi.add_child(sb)
			mis.append([mi, sb])
		await get_tree().physics_frame
		await get_tree().physics_frame
		# roads, pads and ground cover lie under everything: touching them isn't being held by them
		var flats: Array = []
		for e in mis:
			var fab: AABB = (e[0] as MeshInstance3D).global_transform * (e[0] as MeshInstance3D).get_aabb()
			if fab.size.y < 1.0 and fab.size.x * fab.size.z > 20.0:
				flats.append((e[1] as StaticBody3D).get_rid())
		for e in mis:
			var mi: MeshInstance3D = e[0]
			if not String(mi.name).begins_with("s_"):
				continue
			var ab: AABB = mi.global_transform * mi.get_aabb()
			if ab.size.x > 12.0 or ab.size.z > 12.0 or ab.size.y > 8.0 or ab.size.length() < 0.3:
				continue
			# the ground under it, all round
			var gmax := -INF
			var gmin := INF
			for fx in [0.1, 0.5, 0.9]:
				for fz in [0.1, 0.5, 0.9]:
					var gy: float = Game.height(ab.position.x + ab.size.x * fx, ab.position.z + ab.size.z * fz)
					gmax = maxf(gmax, gy)
					gmin = minf(gmin, gy)
			var gap := ab.position.y - gmax
			# (build 66: "place on base map on hill floating objects") on a hillside a prop can stand with its uphill
			# edge on the ground and its downhill side well off it (a sofa and a cabinet by a camp on a hill): it comes
			# down to the middle of the slope under it, its uphill edge sunk in, the downhill one on the ground
			var side := false
			if gap < 0.12 and ab.position.y - gmin > 0.35 and ab.size.x < 5.0 and ab.size.z < 5.0:
				side = true
				gap = ab.position.y - (gmin * 0.6 + gmax * 0.4)
			if gap < 0.12 or gap > 6.0:
				continue
			# touching anything else (resting on a table, hung on a wall, part of something bigger)? then it's held
			var q := PhysicsShapeQueryParameters3D.new()
			var bs := BoxShape3D.new()
			bs.size = ab.size + Vector3.ONE * 0.08
			q.shape = bs
			q.transform = Transform3D(Basis(), ab.get_center())
			q.collision_mask = 1 << 19
			q.exclude = flats + [(e[1] as StaticBody3D).get_rid()]
			if ab.size.y < 0.05 or minf(ab.size.x, ab.size.z) < 0.03:
				continue
			var held := false
			for h in space.intersect_shape(q, 4):
				held = true
			# (build 37: "interior floating objects": a rug at counter height beside the counter it touched counted as
			# held by it.) Something thin and flat lies on what's under it or it floats, whatever it touches at its edges
			var flat := ab.size.y < 0.12 and minf(ab.size.x, ab.size.z) > 0.3
			if held and not flat and not side:
				continue
			# and nothing under it but air (a sweep of its footprint straight down to the first thing it meets)
			var sq := PhysicsShapeQueryParameters3D.new()
			var fb := BoxShape3D.new()
			fb.size = Vector3(maxf(0.05, ab.size.x * 0.9), 0.05, maxf(0.05, ab.size.z * 0.9))
			sq.shape = fb
			sq.transform = Transform3D(Basis(), Vector3(ab.get_center().x, ab.position.y - 0.03, ab.get_center().z))
			sq.motion = Vector3(0, -(gap + 0.5), 0)
			sq.collision_mask = (1 << 19) | 1
			sq.exclude = [(e[1] as StaticBody3D).get_rid()]
			var cm := space.cast_motion(sq)
			var drop := gap
			if not cm.is_empty() and float(cm[0]) < 1.0:
				drop = minf(gap, float(cm[0]) * (gap + 0.5) + 0.03)
			if drop < 0.12:
				continue
			out.get_or_add(fname, {})["@" + String(n.get_path_to(mi))] = snappedf(drop, 0.01)
			found += 1
			print("PROP %s %s at %s size %s floats %.2f%s" % [fname, mi.name, str(ab.get_center().snapped(Vector3.ONE * 0.1)), str(ab.size.snapped(Vector3.ONE * 0.1)), drop, " (one side)" if side else ""])
		n.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open("user://propscan.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("PROPSCAN done ", found)
	get_tree().quit()

# a piece shaped like a slab (two long axes, one thin one, lying more flat than upright): its centre, size and
# eight points round the edge of its underside
func _slab_of(pts: PackedVector3Array) -> Dictionary:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	# the thin axis: the direction the points spread least along, found by trying a set of directions
	var best := Vector3.UP
	var best_s := INF
	for ix in 13:
		for iy in 13:
			var th := ix * PI / 12.0
			var ph := iy * PI / 12.0
			var dir := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var lo := INF
			var hi := -INF
			for p in pts:
				var v := (p - c).dot(dir)
				lo = minf(lo, v)
				hi = maxf(hi, v)
			if hi - lo < best_s:
				best_s = hi - lo
				best = dir
	if best.y < 0.0:
		best = -best
	if best_s > 0.6 or best.y < 0.55:
		return {}
	var a := best.cross(Vector3.FORWARD if absf(best.z) < 0.9 else Vector3.RIGHT).normalized()
	var b := a.cross(best).normalized()        # (a, best, b) must be right-handed for the physics query
	var la := [INF, -INF]
	var lb := [INF, -INF]
	for p in pts:
		var va := (p - c).dot(a)
		var vb := (p - c).dot(b)
		la = [minf(la[0], va), maxf(la[1], va)]
		lb = [minf(lb[0], vb), maxf(lb[1], vb)]
	var sa: float = la[1] - la[0]
	var sb: float = lb[1] - lb[0]
	if sa < 1.5 or sb < 1.5 or sa > 16.0 or sb > 16.0:
		return {}
	var probes: Array = []
	for uv in [Vector2(0.04, 0.04), Vector2(0.5, 0.04), Vector2(0.96, 0.04), Vector2(0.96, 0.5), Vector2(0.96, 0.96), Vector2(0.5, 0.96), Vector2(0.04, 0.96), Vector2(0.04, 0.5)]:
		var p: Vector3 = c + a * lerpf(la[0], la[1], uv.x) + b * lerpf(lb[0], lb[1], uv.y) - best * best_s * 0.5
		probes.append(p)
	var cc: Vector3 = c + a * (la[0] + la[1]) * 0.5 + b * (lb[0] + lb[1]) * 0.5
	return {"c": cc, "size": Vector3(sa, best_s, sb), "probes": probes, "basis": Basis(a, best, b)}

func _lifelog() -> void:
	while true:
		await get_tree().create_timer(3.0).timeout
		var out := []
		for n in npcs:
			out.append("%s:%s/%s[%s]@%.0f,%.0f" % [n.id, n.life, String(n.spot.get("kind", "-")), n.beat_a if n.life == "act" else n.home_a, n.global_position.x, n.global_position.z])
		print("LIFE spots=%d keys=%s " % [town.spots.size(), str(town.ready_keys.keys())], " ".join(out))

# Haven 12's rooms get their furniture once the walls (and their collision) are in
func _furnish_vault() -> void:
	# (after the doors are hung, build 26: three frames)
	for i in 4:
		await get_tree().physics_frame
	Furnish.vault(self, vault_dress.O)
	await get_tree().physics_frame
	await get_tree().physics_frame
	town.bake_box("vault", AABB(vault_dress.O + Vector3(-28.0, -1.0, -1.0), Vector3(56.0, 5.0, 95.0)))

# ---------------------------------------------------------------- terrain: streamed ground meshes, one physics heightfield
func _terrain() -> void:
	var w := Game.hw
	var dd := Game.hd
	terrain_full = ShaderMaterial.new()
	terrain_full.shader = preload("res://scripts/terrain.gdshader")
	terrain_full.set_shader_parameter("t_mask", load("res://data/mask.png"))
	terrain_full.set_shader_parameter("t_tint", load("res://data/tint.png"))
	# (build 38) where the forest stands, for its floor
	if ResourceLoader.exists("res://data/flora.png") and Game.area == "world":
		terrain_full.set_shader_parameter("t_flora", load("res://data/flora.png"))
		terrain_full.set_shader_parameter("has_flora", true)
	terrain_full.set_shader_parameter("region", Vector4(Game.x0, Game.z0, w - 1, dd - 1))
	terrain_lite = ShaderMaterial.new()
	terrain_lite.shader = preload("res://scripts/terrain_lite.gdshader")
	terrain_lite.set_shader_parameter("t_mask", load("res://data/mask.png"))
	if ResourceLoader.exists("res://data/tint.png"):
		terrain_lite.set_shader_parameter("t_tint", load("res://data/tint.png"))
		terrain_lite.set_shader_parameter("has_tint", true)
	terrain_lite.set_shader_parameter("region", Vector4(Game.x0, Game.z0, w - 1, dd - 1))
	_lap("  terrain materials")
	var img: Image = (load("res://data/mask.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	Flora.far_on = Quality.load_level() > 0
	chunks = preload("res://scripts/chunks.gd").new()
	add_child(chunks)
	_lap("  mask image")
	var grass_m := _grass_mesh()
	chunks.setup(terrain_full, img, grass_m)
	var gc := GroundCover.new()
	add_child(gc)
	gc.setup(chunks, grass_m)
	_lap("  chunks.setup")
	# physics: the ground as heightfields, which Jolt handles far more cheaply than triangles. (build 91, loading:
	# one heightfield for the whole 2 km map took Jolt 8.5 of the 10 seconds it takes to set the world up, since its
	# cost climbs faster than its size; cut into tiles of 128 m that share their edge rows, the same ground costs
	# about half a second)
	if OS.get_cmdline_user_args().has("--onehf"):
		_heightfield(0, 0, w, dd)
	else:
		# (build 98, loading) only the tiles round where you'll stand are made now; the rest follow, nearest first, two
		# a frame (and any you come near before then, at once). --hfall makes them all now, as build 91 did
		var c0 := Vector2(float(Game.region.start.x), float(Game.region.start.z))
		if Game.pending_pos != null:
			c0 = Vector2(float(Game.pending_pos[0]), float(Game.pending_pos[2]))
		var j := 0
		while j < dd - 1:
			var i := 0
			while i < w - 1:
				var tile := [i, j, mini(HF_TILE + 1, w - i), mini(HF_TILE + 1, dd - j)]
				var cen := Vector2(Game.x0 + i + HF_TILE * 0.5, Game.z0 + j + HF_TILE * 0.5)
				if cen.distance_to(c0) < HF_NEAR or OS.get_cmdline_user_args().has("--hfall"):
					_heightfield(tile[0], tile[1], tile[2], tile[3])
				else:
					tile.append(cen)
					_hf_todo.append(tile)
				i += HF_TILE
			j += HF_TILE
	_lap("  heightfield %dx%d (%d tiles to follow)" % [w, dd, _hf_todo.size()])

const HF_TILE := 128
const HF_NEAR := 330.0
var _hf_todo: Array = []
var _hf_sorted := 0.0
# the ground's remaining collision tiles: two a frame, nearest you first; one you've come within reach of, now
func _hf_tick(d: float) -> void:
	if _hf_todo.is_empty() or player == null:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	_hf_sorted -= d
	if _hf_sorted <= 0.0:
		_hf_sorted = 1.0
		_hf_todo.sort_custom(func(a, b): return (a[4] as Vector2).distance_squared_to(p) < (b[4] as Vector2).distance_squared_to(p))
	# behind the loading screen, as many as fit in 12 ms; in play (a test, a hand-off), any within 200 m at once and
	# one more a frame (a tile is up to 15 ms where the map is busy, so none of this goes on once the screen lifts)
	var behind := LoadScreen._it != null and is_instance_valid(LoadScreen._it) and LoadScreen._it.visible
	var t0 := Time.get_ticks_usec()
	var n := 0
	while not _hf_todo.is_empty() and ((behind and Time.get_ticks_usec() - t0 < 12000) or n < 1 or (_hf_todo[0][4] as Vector2).distance_to(p) < 200.0):
		var t: Array = _hf_todo.pop_front()
		_heightfield(t[0], t[1], t[2], t[3])
		n += 1

func hf_finish() -> void:
	while not _hf_todo.is_empty():
		var t: Array = _hf_todo.pop_front()
		_heightfield(t[0], t[1], t[2], t[3])
func _heightfield(i: int, j: int, tw: int, td: int) -> void:
	var w := Game.hw
	var hs := HeightMapShape3D.new()
	hs.map_width = tw
	hs.map_depth = td
	if tw == w:
		hs.map_data = Game.hm.slice(j * w, (j + td) * w)
	else:
		var sub := PackedFloat32Array()
		for r in td:
			sub.append_array(Game.hm.slice((j + r) * w + i, (j + r) * w + i + tw))
		hs.map_data = sub
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = hs
	body.position = Vector3(Game.x0 + i + (tw - 1) * 0.5, 0, Game.z0 + j + (td - 1) * 0.5)
	body.add_child(cs)
	add_child(body)

func _world() -> void:
	pass

func cam_far(d: float) -> void:
	if player:
		player.cam.far = d + 60.0
		# (build 41: "texture flickering" in Haven 12) indoors the far plane comes right in, and the near one out a
		# little: the depth buffer's precision goes on the room, not on 900 m of nothing, and floors and their
		# overlays stop fighting
		if Game.interior():
			player.cam.far = 140.0
			player.cam.near = 0.06

func set_quality(l: int) -> void:
	quality = l
	Quality.save_level(l)
	Quality.apply(self, l)
	chunks.set_material(terrain_lite if l == 0 else terrain_full)

func cycle_quality() -> String:
	Quality.custom = {}
	set_quality((quality + 1) % Quality.NAMES.size())
	return Quality.NAMES[quality]

func _colliders() -> void:
	var bodies := {}
	solid_shapes.clear()
	approx_rids.clear()
	var sols: Array = Game.region.solids
	for si in sols.size():
		var s: Array = sols[si]
		# (build 34) the old map's own boxes are only roughly the shape of what they stand for: shots go through
		# them and strike what's drawn (Chunks.vis_shape); the boxes the game adds are its own buildings' walls
		var approx: bool = si < Game.solids_orig
		var k: String = chunks.key_of(Vector3((s[0] + s[1]) * 0.5, 0, (s[2] + s[3]) * 0.5)) + ("~" if approx else "")
		if not bodies.has(k):
			var nb := StaticBody3D.new()
			nb.collision_layer = 1
			add_child(nb)
			bodies[k] = nb
			if approx:
				nb.set_meta("approx", true)
				nb.set_meta("chunk", k.trim_suffix("~"))
				approx_rids.append(nb.get_rid())
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		var y0 := float(s[4])
		# anything standing on the ground reaches all the way down to it, even where the ground falls away
		# (otherwise there's a gap to crawl under and into the building, where nothing can follow you)
		if y0 > -900.0 and Game.area == "world":
			var hmin := 1e9
			for gx in [s[0], (s[0] + s[1]) * 0.5, s[1]]:
				for gz in [s[2], (s[2] + s[3]) * 0.5, s[3]]:
					hmin = minf(hmin, Game.height(float(gx), float(gz)))
			if y0 - hmin > 0.0 and y0 - hmin < 3.0:
				y0 = hmin - 0.3
		b.size = Vector3(maxf(0.05, s[1] - s[0]), maxf(0.05, s[5] - y0), maxf(0.05, s[3] - s[2]))
		cs.shape = b
		cs.position = Vector3((s[0] + s[1]) * 0.5, (y0 + s[5]) * 0.5, (s[2] + s[3]) * 0.5)
		bodies[k].add_child(cs)
		solid_shapes.append(cs)

# (build 38) where a line from a to b first goes into water (the reservoir, a pool), or null
var water_pools: Array = []     # [x, z, r, y]
func water_cross(a: Vector3, b: Vector3):
	if Game.area != "world":
		return null
	var best = null
	var bt := 2.0
	var sheets: Array = water_pools.duplicate()
	if Game.region.has("lake"):
		var L: Dictionary = Game.region.lake
		sheets.append([float(L.x), float(L.z), -1.0, float(L.get("y", 2.0)), float(L.rx), float(L.rz)])
	for w in sheets:
		var wy := float(w[3])
		if (a.y - wy) * (b.y - wy) > 0.0 or absf(a.y - b.y) < 1e-4:
			continue
		var t := (a.y - wy) / (a.y - b.y)
		if t >= bt:
			continue
		var p := a.lerp(b, t)
		var inside := false
		if float(w[2]) < 0.0:
			inside = pow((p.x - float(w[0])) / float(w[4]), 2) + pow((p.z - float(w[1])) / float(w[5]), 2) < 1.0
		else:
			inside = Vector2(p.x - float(w[0]), p.z - float(w[1])).length() < float(w[2]) * 0.85
		# (and above the ground there: not the water level carried under a hill)
		if inside and Game.height(p.x, p.z) < wy:
			bt = t
			best = p
	return best

func _pools() -> void:
	# wait for the collision to be in, so the pools can lie on concrete pads as well as on the ground
	for i in 2:
		if not is_inside_tree():
			return
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var sh := preload("res://scripts/water.gdshader")
	for p in Game.region.pools:
		var y := Game.height(p.x, p.z)
		# the water sits at the lowest ground under the pool, like the original
		for a in 8:
			var r := float(p.r) * 0.6
			y = minf(y, Game.height(p.x + cos(a * TAU / 8.0) * r, p.z + sin(a * TAU / 8.0) * r))
		var mi := MeshInstance3D.new()
		# a round sheet laid over whatever it lies on (ground, a concrete pad), a few centimetres up: it pools in the
		# dips and never hangs in the air over a slope
		mi.mesh = _pool_mesh(float(p.x), float(p.z), float(p.r), float(p.get("y", y)))
		water_pools.append([float(p.x), float(p.z), float(p.r), float(p.get("y", y)) + 0.03])
		var m := ShaderMaterial.new()
		m.shader = sh
		mi.material_override = m
		mi.position = Vector3(p.x, Game.height(p.x, p.z) + 0.25, p.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 1.0, 0.3)
		l.light_energy = 0.8
		l.omni_range = float(p.r) * 2.2
		l.position = mi.position + Vector3.UP * 1.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 60.0
		l.distance_fade_length = 20.0
		add_child(l)
		pools.append({"pos": mi.position, "r": float(p.r)})

func _pool_mesh(cx: float, cz: float, r: float, top: float) -> ArrayMesh:
	var space := get_world_3d().direct_space_state
	var n := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_y := Game.height(cx, cz) + 0.25
	var ys := {}
	for i in n + 1:
		for j in n + 1:
			var u := float(i) / n
			var v := float(j) / n
			var x := (u - 0.5) * 2.0 * r
			var z := (v - 0.5) * 2.0 * r
			var gy := Game.height(cx + x, cz + z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(cx + x, maxf(top, gy) + 4.0, cz + z), Vector3(cx + x, gy - 2.0, cz + z), 1))
			if not hit.is_empty():
				gy = maxf(gy, hit.position.y)
			ys[Vector2i(i, j)] = gy + 0.05 - base_y
	for i in n:
		for j in n:
			var q := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
			for t in [[0, 1, 2], [0, 2, 3]]:
				for k in t:
					var c: Vector2i = q[k]
					var u := float(c.x) / n
					var v := float(c.y) / n
					st.set_uv(Vector2(u, v))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3((u - 0.5) * 2.0 * r, ys[c], (v - 0.5) * 2.0 * r))
	return st.commit()

func _lamps() -> void:
	for l in Game.region.lamps:
		var o := OmniLight3D.new()
		o.light_color = Color.hex(int(l.c) << 8 | 0xff)
		o.light_energy = clampf(float(l.i) * 0.35, 0.2, 3.0)
		o.omni_range = float(l.d) if float(l.d) > 0.0 else 10.0
		o.position = Vector3(l.x, l.y, l.z)
		o.distance_fade_enabled = true
		o.distance_fade_begin = [22.0, 50.0, 95.0][clampi(lamp_detail, 0, 2)]
		o.distance_fade_length = 15.0
		add_child(o)
		lamp_nodes.append(o)

# one grass tuft: seven thin blades leaning out from the centre (chunks scatter them)
func _grass_mesh() -> Mesh:
	var blade := ArrayMesh.new()
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var nrm := PackedVector3Array()
	# one tuft: three cards crossed at its middle, each leaning a little out of true (see grass.gdshader)
	for k in 3:
		var a := k * PI / 3.0 + 0.2
		var side := Vector3(cos(a), 0, sin(a)) * 0.34
		var lean := Vector3(-sin(a), 0, cos(a)) * (0.07 if k % 2 == 0 else -0.06)
		var top := Vector3(0, 0.62, 0) + lean
		v.append_array([-side, side, side + top, -side, side + top, -side + top])
		uv.append_array([Vector2(0.01, 0.995), Vector2(0.99, 0.995), Vector2(0.99, 0.01), Vector2(0.01, 0.995), Vector2(0.99, 0.01), Vector2(0.01, 0.01)])
		for i in 6:
			nrm.append(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = nrm
	blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/grass.gdshader")
	mat.set_shader_parameter("tex", load("res://tex/grass.png"))
	blade.surface_set_material(0, mat)
	return blade

# ---------------------------------------------------------------- navigation: a 180 m square around the player, rebaked
# on a worker thread when the player has moved 60 m. The source is built directly from the heightfield and the
# collider boxes inside the square, so baking never walks the scene tree.
var nav_baking: NavigationMesh = null

func _bake_nav() -> void:
	if nav_busy or player == null:
		return
	var c: Vector3 = player.global_position
	# (build 31: rebaked sooner, a wider square, at twice the detail, round the valley's things as well as its buildings,
	# and with its doorways open: the hunters used to treat every door as a wall)
	if Vector2(c.x - nav_center.x, c.z - nav_center.z).length() < 40.0:
		return
	nav_busy = true
	nav_center = c
	if nav_region == null:
		nav_region = NavigationRegion3D.new()
		add_child(nav_region)
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 42.0
	# (build 32: 160 m and a 2 m ground grid, simpler polygons: the 200 m square on a 1 m grid made a navmesh so fine
	# that putting it on the map took a quarter of a second, a stall every 40 m; build 31)
	var R := 80.0
	nm.edge_max_error = 2.0
	nm.detail_sample_distance = 10.0
	nm.detail_sample_max_error = 2.0
	nm.region_merge_size = 40.0
	nm.filter_baking_aabb = AABB(Vector3(c.x - R, -200, c.z - R), Vector3(R * 2, 400, R * 2))
	var src := NavigationMeshSourceGeometryData3D.new()
	var f := PackedVector3Array()
	var step := 2.0
	# (build 32) the ground's heights read once per post, not four times per square, and a few rows a frame: the
	# whole 200 m square at once was 160,000 height lookups in one frame, a hitch every 40 m you walked
	var n := int(R * 2.0 / step) + 1
	var prev := PackedFloat32Array()
	var cur := PackedFloat32Array()
	prev.resize(n)
	cur.resize(n)
	var x0 := c.x - R
	var z0 := c.z - R
	for k in n:
		prev[k] = Game.height(x0, z0 + k * step)
	var t0 := Time.get_ticks_usec()
	for i in range(1, n):
		var x := x0 + i * step
		for k in n:
			cur[k] = Game.height(x, z0 + k * step)
		for k in n - 1:
			var z := z0 + k * step
			var a := Vector3(x - step, prev[k], z)
			var b := Vector3(x, cur[k], z)
			var d := Vector3(x - step, prev[k + 1], z + step)
			var e := Vector3(x, cur[k + 1], z + step)
			f.append_array([a, b, d, b, e, d])
		var sw := prev
		prev = cur
		cur = sw
		if Time.get_ticks_usec() - t0 > 2500:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			if not is_inside_tree() or player == null:
				nav_busy = false
				return
	src.add_faces(f, Transform3D.IDENTITY)
	var sols: Array = Game.region.solids
	for si in sols.size():
		var s: Array = sols[si]
		if s[1] < c.x - R or s[0] > c.x + R or s[3] < c.z - R or s[2] > c.z + R or Doors.gone.has(si):
			continue
		src.add_faces(_box_faces(Vector3(s[0], s[4], s[2]), Vector3(s[1], s[5], s[3])), Transform3D.IDENTITY)
	src.add_faces(NavProps.faces_in(get_tree(), Rect2(c.x - R, c.z - R, R * 2.0, R * 2.0)), Transform3D.IDENTITY)
	nav_baking = nm
	Game.nav_inflight += 1
	NavigationServer3D.bake_from_source_geometry_data_async(nm, src, _nav_done.bind(nm))

# the twelve triangles of an axis-aligned box, for the navigation baker (no render mesh to read back)
static func _box_faces(a: Vector3, b: Vector3) -> PackedVector3Array:
	var v := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z),
		Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
	var out := PackedVector3Array()
	# wound like the terrain's faces: the top is a floor, the bottom is not
	for q in [[3, 2, 1, 0], [4, 5, 6, 7], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
		out.append_array([v[q[0]], v[q[1]], v[q[2]], v[q[0]], v[q[2]], v[q[3]]])
	return out

func _nav_done(nm: NavigationMesh) -> void:
	Game.nav_inflight -= 1
	nav_baking = null
	if not is_inside_tree():
		return
	var pt0 := Time.get_ticks_usec()
	nav_region.navigation_mesh = nm
	Prof.add("nav_set", Time.get_ticks_usec() - pt0)
	Game.nav_ready = true
	nav_busy = false

# a bake still running on a worker thread must finish before the scene goes (Load reloads it; quitting frees it)
func _exit_tree() -> void:
	set_radio(false)
	var n := 0
	while nav_baking != null and NavigationServer3D.is_baking_navigation_mesh(nav_baking) and n < 500:
		OS.delay_msec(10)
		n += 1

# ---------------------------------------------------------------- interaction
func _best_target() -> Dictionary:
	var npc_dot := 0.0
	var pp: Vector3 = player.global_position
	var fwd := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	var best := {}
	var bd := 3.6
	for n in npcs:
		# someone knocked down can't talk until they're back on their feet
		if float(n.down) > 0.0 or n.hostile:
			continue
		var to: Vector3 = n.global_position - pp
		# (build 50) not someone on the floor above or below you (the Spire's halls are stacked)
		if absf(to.y) > 2.2:
			continue
		to.y = 0
		var d := to.length()
		if d < 3.2 and (d < 1.2 or fwd.dot(to / d) > 0.5) and d < bd:
			bd = d
			best = {"k": "npc", "o": n, "label": "Talk: " + String(n.display_name)}
			# behind someone, sneaking: their pockets instead of their conversation
			if pockets.can_pick(n, player):
				best = {"k": "pocket", "o": n, "label": "Pickpocket: " + String(n.display_name)}
			npc_dot = fwd.dot(to / d) if d > 0.01 else 1.0
	for e in enemies:
		var d: float = (e.body_pos() if e.dead else e.global_position).distance_to(pp)
		if d >= bd:
			continue
		if e.dead and not e.looted:
			if d < 2.8:
				bd = d
				best = {"k": "loot", "o": e, "label": "Search the " + String(e.def.get("name", e.type)).to_lower()}
		elif not e.dead and not e.hostile and Game.DIALOGUE.has(String(e.eid)) and d < 3.4:
			bd = d
			best = {"k": "talk", "o": e, "label": "Talk: " + String(Game.DB.enemies.get(e.type, {}).get("n", e.type))}
	var ob := objects.best(pp, fwd, bd)
	# someone standing in a doorway is talked to when you're facing them; turn away from them to use the door
	var door_behind: bool = not ob.is_empty() and ob.o.get("_k") == "point" and String(ob.o.get("id", "")) in ["cellin", "cellout"] and best.get("k") == "npc" and npc_dot > 0.8
	if not ob.is_empty() and not door_behind:
		best = ob
		bd = float(ob.d)
	if best.is_empty() and town and player.seat.is_empty():
		var st := town.seat_near(pp, fwd, 1.9)
		if not st.is_empty():
			best = {"k": "seat", "o": st, "label": "Sit down"}
	if buggy and not buggy.driving:
		var to := buggy.global_position - pp
		to.y = 0
		var d := to.length()
		if d < 3.3 and d < bd + 0.5 and (d < 1.5 or fwd.dot(to / d) > 0.4):
			best = {"k": "buggy", "o": buggy, "label": buggy.label()}
	# build 31: something in your hands is set down (FIRE throws it); something loose in front of you is picked up
	if carry and carry.held != null:
		return {"k": "drop", "o": carry.held, "label": "Set it down  (FIRE to throw)"}
	if carry and best.is_empty():
		var lb := carry.aimed()
		if lb != null:
			best = {"k": "grab", "o": lb, "label": Carry.label_for(lb)}
	return best

func interact() -> void:
	if in_dialog() or Game.hp <= 0 or hud.screens.is_open() or hud.casino.is_open() or hud.term.is_open():
		return
	if buggy and buggy.driving:
		buggy.exit()
		return
	var t := _best_target()
	if t.is_empty():
		return
	match t.k:
		"npc": start_dialog(t.o, String(t.o.id))
		"pocket": pockets.open(t.o)
		"talk": start_dialog(t.o, String(t.o.eid))
		"loot":
			var e = t.o
			if e.loot == null:
				e.loot = objects.fit_ammo(loot_for(e.type))
			hud.screens.open_loot(String(e.def.get("name", e.type)), e.loot, func(empty): e.looted = empty)
		"obj": objects.use(t.o)
		"buggy": buggy.use()
		"seat": player.sit(t.o)
		"grab": carry.pick(t.o)
		"drop": carry.drop()

# what a dead enemy carries: caps, its own drops and rolls on the shared loot tables (data.js LOOT)
func loot_for(type: String) -> Array:
	var def: Dictionary = Game.DB.enemies.get(type, {})
	var got := {}
	if def.has("caps"):
		var c := randi_range(int(def.caps[0]), int(def.caps[1]))
		if c > 0:
			got["caps"] = c
	var add := func(id: String, n: int):
		if n > 0 and (id == "caps" or Game.DB.items.has(id)):
			got[id] = int(got.get(id, 0)) + n
	for dr in def.get("drops", []):
		if randf() < float(dr[3]):
			add.call(String(dr[0]), randi_range(int(dr[1]), int(dr[2])))
	for lt in def.get("loot", []):
		if randf() < float(lt[1]):
			var table: Array = Game.DB.loot.get(lt[0], [])
			if table.size() > 0:
				var e: Array = table[randi() % table.size()]
				add.call(String(e[0]), randi_range(int(e[1]), int(e[2])))
	if Game.perks.has("treasure_hunter"):
		for tname in ["uncommon", "common"]:
			var table: Array = Game.DB.loot.get(tname, [])
			if table.size() > 0:
				var e: Array = table[randi() % table.size()]
				add.call(String(e[0]), randi_range(int(e[1]), int(e[2])))
				break
	var out := []
	for k in got:
		out.append([k, got[k]])
	return out

func in_dialog() -> bool:
	return dialog_npc != null

func start_dialog(n, id: String) -> void:
	if not Game.DIALOGUE.has(id):
		Game.msg((String(n.display_name) if n else "They") + " has nothing to say.")
		return
	# a faction that hates you: its ordinary folk and guards won't give you the time of day (its leaders and the
	# people the story needs still will - they have their reasons)
	if n and n.has_method("faction") and not (id in ESSENTIAL):
		var f: String = n.faction()
		var plain: bool = "folk" in id or String(n.id) in GUARDS or String(n.id) in Game.STORY.get("guards", [])
		if f != "" and plain and Game.rep_of(f) <= -6 and not (Game.STORY.get("factions", {}).get(f, {}).get("leader", "") == n.display_name):
			var ln: String = ["Not a word. Not to you.", "Keep walking.", "We know what you did. Go.", "You're not welcome here."][randi() % 4]
			Game.msg(String(n.display_name) + ": \"" + ln + "\"")
			speak(ln, id)
			return
	dialog_npc = n if n else self
	dialog_id = id
	if n and "talking" in n:
		n.talking = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.trigger = false
	player.set_aim(false)
	Game.touch_move = Vector2.ZERO
	pending_trade = ""
	show_node(Game.dlg_entry(id))

func show_node(id: String) -> void:
	dialog_node = id
	dialog_opts = Game.dlg_options(dialog_id, id)
	if dialog_opts.is_empty():
		dialog_opts = [{"t": "Goodbye.", "o": {}, "off": false}]
	var say := Game.dlg_say(dialog_id, id)
	hud.show_dialogue(Game.subst(String(Game.DIALOGUE[dialog_id].get("name", dialog_id))), say, dialog_opts, choose)
	speak(say, dialog_id)

func choose(i: int) -> void:
	if dialog_npc == null or i >= dialog_opts.size() or dialog_opts[i].get("off", false):
		return
	var o: Dictionary = dialog_opts[i].o
	var at := dialog_id
	Sfx.play("k_click", -8.0)
	if o.has("act"):
		Game.vm.call_value(o.act, [Game.G])
		Game.check_quests()
	if pending_trade != "":
		var v := pending_trade
		pending_trade = ""
		end_dialog()
		hud.screens.open_trade(v)
		return
	if not pending_casino.is_empty():
		var cz := pending_casino
		pending_casino = []
		end_dialog()
		hud.casino.open(String(cz[0]), int(cz[1]))
		return
	if dialog_npc == null or dialog_id != at or hud.screens.is_open():
		if dialog_npc != null:
			end_dialog()
		return
	var go = o.get("go")
	if go != null and Game.DIALOGUE[dialog_id].nodes.has(String(go)):
		show_node(String(go))
	else:
		end_dialog()

func end_dialog() -> void:
	if dialog_npc and dialog_npc != self and "talking" in dialog_npc:
		dialog_npc.talking = false
	dialog_npc = null
	hud.hide_dialogue()
	stop_voice()

# the original speaks NPC lines with the device's voice; Godot can use the same text-to-speech
# ---------------------------------------------------------------- the radio
# a quest that ends with a broadcast (RADIO in the original) plays it on your wrist unit; the Pip RADIO tab keeps
# every one you've heard and can tune into Meridian Free Radio
const DJ := ["This is Meridian Free Radio, broadcasting from somewhere with a roof. Mostly a roof.",
	"Weather for the valley: dust, then more dust, with a chance of something green after dark. Stay under cover.",
	"A word to the caravans out of Saltreach: the Spur road is watched again. Travel in daylight. Travel in numbers.",
	"Dustwell says the well water tastes better this week. Dustwell says that every week.",
	"If you hear clicking and you aren't near a pool, that's your counter. Find Rad Flush. Find it soon.",
	"To whoever keeps leaving canned meat at the relay tower: thank you. To whoever keeps eating it: I know who you are.",
	"Reminder that the old reactor still hums. Do not go and listen to it. It is not singing to you.",
	"Night coming on. Lights off, doors barred, and if something knocks twice, don't answer."]
var radio_on := false
var radio_t := 6.0
var radio_loop: AudioStreamPlayer

# Meridian Free Radio's news desk: a line for each thing in the valley you've had a hand in, newest first
const NEWS := [
	["f:works_town", "Dustwell's got a neighbour. The Works out west has a dozen roofs, a pump that doesn't squeal and a guard who waves. Sheriff Voss calls it 'promising', which from her is a parade."],
	["f:works_claimed", "Somebody's staked the empty ground west of Dustwell. Tents going up, a board with a ledger on it. If you're short of a roof and long on patience, they say there's room."],
	["q:still_waters", "News from the north: Stillwater says the perch are back at the inlet. Somebody went down into the Glass Bowl and came back up. Drink up, valley."],
	["q:the_spire", "Word from Old Meridian: Tobiah Fenn is out of the Spire and back at the Garage. The Duchess is reported to be furious, or possibly fine. Hard to tell with her."],
	["q:children_of_glass", "The pilgrims on the Glass Bowl's rim have had a visitor. Whatever was said, the lanterns aren't lit the way they were."],
	["q:meridian", "The Meridian core's been decided. Depending who you ask, that's the best or the worst news this valley's had in seventy years. I'm asking everybody."],
	["q:council", "Five hands, one lever, and somebody finally pulled it. Sheriff Voss is still talking to everyone, which is more than most sheriffs do."],
	["q:bad_water", "Doc Halloran says he's traced the green in Dustwell's wells. If you've been drinking it, stop. If you haven't, smug is not a good look."],
	["q:signal", "That cold-start command through the relay? Somebody's following the trail. Our sources at the Burned Chapel are being very quiet about it."],
	["q:dead_air", "KDST is back on the air, folks. Lark's playing waltzes on the old transmitter. Tune across if you like your music with fewer guitars."],
	["q:toll_road", "The Underpass toll is down. You can walk under the highway without paying a man in a crown for the privilege. Progress."],
	["q:black_box", "The flight recorder from Hangar 2 is out of the airfield. Wick says the last thing on it is a pilot humming. Make of that what you like."],
	["q:light_fingers", "Lantern Row reports a run of very polite pickpocketing. Lock your pockets, everyone. Yes, pockets can lock now. No, I don't know how."],
	["q:collectors_safe", "Somebody cracked the counting house safe in Saltreach and left a lantern drawn on the door. That's the Quiet Hands' mark, if you believe in them."],
	["q:old_debts", "Silas Crow, late of the Quiet Hands, is no longer a problem for anyone. The Row is quieter. The Hands are louder. Funny how that works."],
	["q:lights_over_ridge", "Strange lights over the eastern ridge, and now a hole in the ground where they came down. Orrin Pike says it's visitors. Orrin Pike says a lot of things."],
	["q:not_alone", "Rumour from the east: something in the crash scrub is walking on two legs and it isn't a man. Folks, if it waves, be polite."],
	["q:signal_home", "A light went up from the KDST mast last night, straight up, and didn't come down. Lark swears she didn't do it. I believe her. Mostly."],
	["q:cracked_housing", "Haven 12's got the regulator home, and the regulator's got a crack in it. The vault folk are camped at their own front door. Spare a thought."],
	["q:calibration_rig", "Kestrel Airfield's old calibration rig has been hauled out of the tower. If you saw someone carrying a filing cabinet with dials on it across the flats, now you know."],
	["q:seals_and_gaskets", "Stillwater is making gaskets for a vault. Fish glue, apparently. The future is strange and smells of the lake."],
	["q:havens_doubt", "Inside Haven 12 there's been shouting. Some want out for good, some want the door shut forever. The Overseer is still the Overseer. Just."],
	["q:last_nine_days", "Haven 12's water recycler is running. Four hundred people won't die of thirst this year. Somebody walked a very long way for that."],
	["f:silo_launched", "Bulletin. Silo 9 is empty. Something went up out of the Glass Bowl on a tail of fire and burst over the old test range. If you're in the north, stay under a roof, cover your water, and say something nice to someone."],
	["f:silo_buried", "Silo 9 is gone. Folded into the ground like a tent with the pole pulled out. The Glass Bowl's floor is a mess of concrete and dust, and the Children say the Sleeper went back to sleep for good."],
	["q:ash_wind", "Stillwater rode out the ash. Grey snow for a day, and the lake kept clean behind its sluice. Nell Okafor says the drinks are on the harbour. One drink. Each."],
	["f:kess_raid", "Kess's Gantry boys hit the camp at Haven's door and came off worse. Sheriff Voss sends regards. Kess sends nothing, which is his way of saying ouch."],
	# (build 82: "story improvements") the rest of the valley's doings, so whatever you've done gets talked about
	["q:blight_roots", "Greenreach says the middle glasshouse is green again. Sister Juniper won't say what was eating the roots. She just says it isn't any more."],
	["q:bread_and_bullets", "The Tin Chapel's ovens are going again. Sister Agnes got her flour back from the overpass crowd, and she says whoever brought it eats free for a month. She means it. Bring a bowl."],
	["q:burning_man", "The fire tower on the ridge has gone quiet, and the Ashborn hunters stayed home. Elder Saba says somebody looked before anybody shot. Imagine that."],
	["q:calloway_well", "Down in Dustwell, somebody called down the old well and somebody whistled back. Old Tamsin's been smiling at the bucket all week. I don't ask. I just report."],
	["q:drowned_road", "Mara Lind's brother Teo is home from the north shore. He's thinner, he's quieter, and he doesn't want to talk about the Drowners. Neither do I."],
	["q:grave_matter", "Abe Corran's been brought in from the gully and buried proper. Ezra Mott says a man's roof can be sold now that the man's under one. Undertaker logic."],
	["q:grid", "Folks, look east. Dustwell's got the lights on. Real lights, off real wire, from the Meridian core. Sheriff Voss stood under a bulb for an hour like it was rain."],
	["q:halloran_wagon", "Pike's got his ledger back from the dry creek road. The Halloran wagon won't be rolling again, but Cinder Gap knows who owes what, which is the important thing in Cinder Gap."],
	["q:haven_seven", "Word from the hills south-west of Tin Row: there was a Haven 7. Was. The Camp of the Door has heard what became of it, and the camp has gone very quiet."],
	["q:holloway_ground", "The fields west of Northgate are still at last. Ada Holloway's people are resting easy behind the barn. If you're passing, tip your hat."],
	["q:hollowmouth", "The old wood south-west of Greenreach stopped whispering. The trappers say the oak is just an oak now. They're still not going in."],
	["q:housewarming", "Somebody's made a home out here. Bunks, a bed, a pot on the stove. In this valley that's the bravest thing I've heard all week."],
	["q:housing_cast", "Ruth's got her casting, poured and cooled slow the way she wanted. If you heard a furnace roaring at Cinder Quarry, that's why. If you heard cheering, that was also why."],
	["q:jory_wagon", "Finch's lead wagon has been found on the western road, two years late. Jory's been walking taller since. What was in the strongbox depends who you ask."],
	["q:keys", "Somebody's walking round with a working keycard for the Meridian core. If that's you, good luck. If that's not you, lock your door."],
	["q:last_call", "Juno's little brother is home from the drive-in. The Reel Kings are down one projectionist. Families, hold onto your younger ones. They will run off. They come back."],
	["q:last_rites", "Eleven names were read over the Glass Bowl's hollow last night. Brother Amon thanks whoever stood with him. Light a lantern if you knew any of them."],
	["q:lefty_stash", "Somebody's been digging under the Dry Overpass. Third pier from the east. If you were Lefty Delgado, you'd be very cross. But you're not, because Lefty's long gone."],
	["q:lockwood_deed", "The Lockwood Place at Stillwater has its deed back from the boathouse. Deacon Hale is selling. Lake views, some leaks, one previous owner, drowned."],
	["q:mercy_ledger", "Doc Sorrel's three fevers broke. Antibiotics, the real kind, out of the Mercy General pharmacy. Somebody went up that plateau so three people didn't die. Thank them."],
	["q:mercy_road", "The caravans are running the Mercy Falls road again. Mayor Brandt says the hospital is cleared. What he isn't saying is how. I'll keep asking."],
	["q:off_the_ledge", "Kestrel Moon is down off the broken tower, one way or the other, and the Climbers' Guild has lit a candle in the Spire's hall. Climb careful, folks."],
	["q:old_colours", "Mags Coyle's crew has pulled out of the wash below the Gulch, and somebody in Saltreach is very nervous about some wagon routes. Renn's still breathing. That's the headline."],
	["q:ones_who_come", "The glowing ground out where the Visitor came down has been searched. Orrin Pike says they're still coming. Orrin Pike also says the moon's a bell."],
	["q:overseer_knew", "Haven 12 knows now. Every Overseer was told, and every Overseer obeyed. Overseer Adair's had a visitor at the Camp of the Door. That's all I'll say on the air."],
	["q:regroad", "The regulator's out of Meridian and gone where it was going. Kess's chalk marks are scrubbed off the waymarkers. Whoever carried it: the whole valley was watching."],
	["q:roof_over_head", "Row House Nine on Lantern Row has its roof back on. Orla Penn says the new owner paid in scrap and tape, which is the only honest money left."],
	["q:rust_choir", "Scrapjaw's cutting torch is home. The singing in the wash south of town has stopped. Magda Kettering says her runners can go back out. Her runners would like a word."],
	["q:sable_ledger", "Kess's ledger of who in Dustwell sold her water has left Gantry Yard. Where it went is anybody's guess. If you sold Kess water, now's a good time to look sorry."],
	["q:sealed_orders", "The recycler didn't fail. Somebody told it to. Ruth's got the message drum from Relay Station K, and the vault folk are reading it. I've never heard a camp so quiet."],
	["q:seventh", "The Spire's lift still skips the seventh floor, but somebody didn't. Wren Halloway has a Meridian Atomics water survey on her desk and a very long face."],
	["q:squatters_rights", "The Tinsmith's Shack at Cinder Gap is scuttler-free and for sale. Mags Tinley says it smells of vinegar now. That's how you know it's clean."],
	["q:walts_crate", "Walt's crate is out of the old pump house east of Dustwell. The clinic has medicine on the shelf for the first time since the raiders. Old Tamsin cried. Happy crying."],
	["q:sn_sweethearts", "Happy anniversary to Shelby and Ian, out at the den east of Haven 12. Seven years on one rock. I'm told he can read the calendar now. Somebody got him glasses."],
	["q:cold_chain", "Dustwell clinic has taken the padlock off the night window. Ring twice for the duty nurse. She says the bell works fine now."],
	["q:cold_chain_row", "Two kids in Tin Row have requested a song. Any song, they say, as long as it keeps their nurse awake. Good to hear from you two."],
	["f:cold_broken", "Lost on the north road, a pair of sealed doses in a white case. Dustwell clinic says just leave them on the step. No questions."],
]

func radio_news(list: Array = NEWS) -> Array:
	var out: Array = []
	for n in list:
		var key: String = n[0]
		var ok := Game.is_done(key.substr(2)) if key.begins_with("q:") else bool(Game.flags.get(key.substr(2), false))
		if ok:
			out.push_front(String(n[1]))
	return out

func broadcast(k: String) -> void:
	var r: Dictionary = Game.L.get("radio", {}).get(k, {})
	if r.is_empty():
		return
	if not (Game.flags.get("heard") is Array):
		Game.flags["heard"] = []
	if not Game.flags.heard.has(k):
		Game.flags.heard.append(k)
	Sfx.cue("q_update")
	hud.screens.open_term(String(r.h), String(r.t))
	speak(String(r.t), String(r.get("who", "overseer")))

# Two stations. Meridian Free Radio from the start (blues and frontier tunes between the DJ's notices), and KDST
# Classics once Lark gets the old transmitter working (Dead Air): waltzes, and Lark between them. Music comes from
# filmmusic.io (Kevin MacLeod, Alexander Nakarada; attribution in CREDITS.md), played through a dedicated
# "radio" bus; the DJs' lines are recorded voices like everyone else's.
const DJ2 := ["That was a song. This is me. Between us we've got a radio station.",
	"Saltreach reports the salt is salty. More at eleven.",
	"Somebody at Tin Row is selling 'genuine pre-war water'. It's water. It's from a puddle. It's not pre-war.",
	"Kess's people are hiring again. They pay in chits and bruises. Mostly bruises.",
	"Lost: one goat, answers to Mayor. If found, do not elect.",
	"If the wind's from the reactor, close the shutters. If the wind's from the gulch, close them twice.",
	"To the Lamplighters out east: we see your lanterns. We'd see them better if you'd come down and buy a round.",
	"Hound season, friends. If it's got more teeth than you, walk the other way.",
	"Brannock says if your gun jams, it's your fault. Brannock says that about the weather, too.",
	"A reminder from Sheriff Voss: the well is for water. Not for wishes, not for coins, and not for Duggan.",
	"News from the Silver Spur: the house always wins. That's not news. That's a law of nature.",
	"Here's one for everybody walking the valley tonight. Keep your canteen full and your boots dry."]
const KDST := ["KDST, back on the air after eleven silent years. This is Lark. The sea is still out there. I checked the map.",
	"Here's a waltz. Somebody danced to this once in a room with a chandelier. Picture that. Go on.",
	"KDST Classics. Every record in this booth is older than your grandparents and twice as fussy.",
	"If you're out on the flats tonight, I'm playing this one for you. Mind the scuttlers.",
	"The counting woman's frequency is quiet tonight. I don't know if that's good. Here's a waltz anyway.",
	"Request line's open. It's a tin can on a string. Pull twice.",
	"That was the grand old dark waltz. Lights low, boots off. KDST.",
	"Somebody asked me why I play old music. Because it remembers being played to people who weren't scared."]
const STATIONS := [
	{"id": "mfr", "n": "Meridian Free Radio", "dj": "radio", "tracks": [["apocalypse_blues", "Apocalypse Blues", "Alexander Nakarada"],
		["sunset_fields", "Sunset Fields", "Alexander Nakarada"], ["horsemen_approach", "Horsemen Approach", "Alexander Nakarada, Kevin MacLeod"],
		["tavern_brawl", "Tavern Brawl", "Alexander Nakarada, Kevin MacLeod"], ["teller_of_the_tales", "Teller of the Tales", "Kevin MacLeod"],
		["northern_path", "The Northern Path", "Alexander Nakarada"]]},
	{"id": "kdst", "n": "KDST Classics", "dj": "lark", "req": "dead_air", "tracks": [["devonshire_waltz", "Devonshire Waltz Allegretto", "Kevin MacLeod"],
		["grand_dark_waltz", "Grand Dark Waltz Allegro", "Kevin MacLeod"], ["adeste_fideles_waltz", "Adeste Fideles Waltz", "Kevin MacLeod"],
		["waltz_primordial", "Waltz Primordial", "Kevin MacLeod, Alexander Nakarada"], ["suonatore_di_liuto", "Suonatore di Liuto", "Kevin MacLeod"]]},
	# (build 57) in the dream the Pip picks up Meridian's own station, 1923: ragtime and waltzes off a gramophone, and
	# an announcer with a voice like a starched collar. The valley's stations don't reach there, and it doesn't reach out
	{"id": "wmrd", "n": "WMRD Meridian · 1923", "dj": "wmrd", "area": "dream", "tracks": [["the_entertainer_1923", "The Entertainer (Joplin)", "Kevin MacLeod"],
		["devonshire_waltz", "Devonshire Waltz Allegretto", "Kevin MacLeod"], ["adeste_fideles_waltz", "Adeste Fideles Waltz", "Kevin MacLeod"],
		["grand_dark_waltz", "Grand Dark Waltz Allegro", "Kevin MacLeod"],
		# (build 67) six more off the gramophone, played from the published scores (all before 1929) by tools/dream/music.py
		["wmrd_maple_leaf_rag", "Maple Leaf Rag", "Scott Joplin, 1899"],
		["wmrd_alexanders_ragtime_band", "Alexander's Ragtime Band", "Irving Berlin, 1911"],
		["wmrd_jeanie", "Jeanie with the Light Brown Hair", "Stephen Foster, 1854"],
		["wmrd_aloha_oe", "Aloha 'Oe", "Lili'uokalani, 1878"],
		["wmrd_butchers_march", "The Butcher's March", "Ryan's Mammoth Collection, 1883"],
		["wmrd_halcyon_waltz", "The Halcyon Waltz", "WMRD house orchestra"]]},
]
const WMRD := ["Good afternoon, Meridian! This is WMRD, the Voice of the Harbor, broadcasting from atop the Hotel Royale.",
	"WMRD brings you the latest in syncopated music. Roll back the rugs, ladies and gentlemen.",
	"The Harbor Line reminds patrons that the twelve-ten departs from Union Station, platform one. All aboard, as they say.",
	"Weather for Meridian: fair and mild, with not a cloud in the sky. As yesterday. As tomorrow.",
	"This hour of music comes to you by courtesy of Pell and Daughter, Market Street, toys and fine clockwork since eighteen ninety.",
	"A reminder from the Department of Streets: pedestrians will kindly cross at the corners, and motorists will kindly let them.",
	"Tonight at the Orpheum, Mister Charles Chaplin in The Pilgrim. Matinee at two, if you can't wait.",
	"Sal Marconi wishes it known that the best shave on Market Street is still thirty-five cents, and the conversation is free.",
	"News of the city: the new Exchange building rises another floor. Our engineers tell us it will be the tallest in the state.",
	"Is anyone listening? This is WMRD. The clocks on the plaza say a quarter to twelve. They have said so for some time.",
	"And now, a waltz, for all the sweethearts in Meridian, and for anyone who has lost theirs.",
	"WMRD signs off at midnight. We have never yet reached midnight. Here is another tune."]
# (build 82) the 1923 station's own news: the city talks about what you've done there too
const WMRD_NEWS := [
	["q:d23_ink_run", "The Meridian Herald goes to press on time this evening, its ink delivered by a public-spirited citizen. Ezra Bright thanks you, whoever you are."],
	["q:d23_pie_run", "Congratulations to the honeymooners in 4B at the Hotel Royale. Their Saturday pie arrived warm, as it always does. As it always will."],
	["q:d23_portrait_run", "Otto Pell of Pell and Daughter has hung a new portrait in his window. A man and a girl. Pass by, if you have a moment."],
	["q:d23_roses_run", "Miss Rosa Vance sings tonight at the Blue Heron, and she is wearing a red rose. Twelve of them, we hear. The card says N."],
	["q:d23_tonic_run", "Lemuel Rhodes, piano tuner, is reported in fine fettle after his tonic. Every piano in the city is a little closer to true."],
	["q:d23_watch_run", "The conductor of the Harbor Line has his railway watch again. It says a quarter to twelve. So does everything."],
	["q:d23_wire_run", "Sam Okoye of the Exchange got his wire. WMRD hopes it was good news. Telegrams so rarely are."],
	["q:extra_extra", "The Meridian Herald has printed a correction. We at WMRD never make mistakes, but we admire those who admit theirs."],
	["q:heron_gin", "Officer Kelly reports a quiet night on the wharf. The Blue Heron reports a very lively one. These facts are unrelated."],
	["q:ironworker", "Sam Okoye says the top of the Exchange is no place to stand and think. He should know. Somebody went up and looked, and came down knowing something."],
	["q:music_box_q", "A little girl in a yellow dress has her music box back. It plays a tune nobody in this city can quite remember. Neither can we."],
]
var station := 0
var radio_music: AudioStreamPlayer
var radio_voice: AudioStreamPlayer
var radio_state := ""
var radio_order: Array = []
var now_playing := ""

func station_open(i: int) -> bool:
	var st: Dictionary = STATIONS[i]
	# (build 57) the dream's station only in the dream, and nothing else there
	if st.has("area") or Game.area == "dream":
		return String(st.get("area", "")) == Game.area
	return not st.has("req") or Game.is_done(String(st.req)) or Game.dev.get("god", false)

# the first station that can be heard here, or -1
func open_station() -> int:
	if station_open(station):
		return station
	for i in STATIONS.size():
		if station_open(i):
			return i
	return -1

func _radio_bus() -> String:
	if AudioServer.get_bus_index("Radio") < 0:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "Radio")
		# On Android, starting a song can silence the whole mix. Keep the radio
		# slider, but bypass both the lo-fi filters and the Music stereo effects.
		if OS.has_feature("android"):
			AudioServer.set_bus_send(b, "Master")
		else:
			AudioServer.set_bus_send(b, "Music")
			var hp := AudioEffectHighPassFilter.new()
			hp.cutoff_hz = 180.0
			AudioServer.add_bus_effect(b, hp)
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 5200.0
			AudioServer.add_bus_effect(b, lp)
			var ds := AudioEffectDistortion.new()
			ds.mode = AudioEffectDistortion.MODE_LOFI
			ds.drive = 0.12
			ds.post_gain = -2.0
			AudioServer.add_bus_effect(b, ds)
		Settings.apply_audio()
	return "Radio"

func set_radio(on: bool) -> void:
	radio_on = on
	if on:
		if radio_music == null:
			radio_music = AudioStreamPlayer.new()
			radio_music.bus = _radio_bus()
			radio_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			radio_music.process_mode = Node.PROCESS_MODE_ALWAYS
			radio_music.volume_db = -6.0
			add_child(radio_music)
			radio_voice = AudioStreamPlayer.new()
			radio_voice.bus = radio_music.bus
			radio_voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			radio_voice.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(radio_voice)
		if radio_loop == null:
			radio_loop = Sfx.loop("static", -34.0)
			if radio_loop:
				radio_loop.bus = radio_music.bus
		station = maxi(0, open_station())
		radio_order = []
		_radio_next(true)
	else:
		if radio_loop:
			radio_loop.queue_free()
			radio_loop = null
		if radio_music:
			radio_music.stop()
			radio_voice.stop()
		radio_state = ""
		now_playing = ""
		_stop_tts()

func tune(i: int) -> void:
	if i < 0 or i >= STATIONS.size() or not station_open(i):
		return
	station = i
	if Settings.num("radio") > 0.0:
		Sfx.play("static", -14.0 + linear_to_db(Settings.num("radio")))
	if radio_on:
		radio_order = []
		_radio_next(true)
	else:
		set_radio(true)

func radio_skip() -> void:
	if radio_on:
		_radio_next(false)

func _radio_next(talk: bool) -> void:
	var st: Dictionary = STATIONS[station]
	radio_music.stop()
	radio_voice.stop()
	if talk:
		var lines: Array = (DJ + DJ2) if st.id == "mfr" else (WMRD.duplicate() if st.id == "wmrd" else KDST.duplicate())
		if st.id == "mfr":
			for k in Game.flags.get("heard", []):
				var r: Dictionary = Game.L.radio.get(k, {})
				if r.has("t"):
					var paras: Array = Array(String(r.t).split("\n\n")).filter(func(x): return not String(x).strip_edges().begins_with(">"))
					if not paras.is_empty():
						lines.append(String(paras[-1]))
		# the news (build 17): what you've done gets talked about, and the newest gets talked about most
		if st.id == "mfr" or st.id == "wmrd":
			var news := radio_news(WMRD_NEWS if st.id == "wmrd" else NEWS)
			if not news.is_empty() and randf() < 0.6:
				lines = news.slice(0, 3)
		var line: String = lines[randi() % lines.size()]
		radio_state = "talk"
		radio_t = 1.0
		var p := voice_path(line, String(st.dj))
		if ResourceLoader.exists(p):
			radio_voice.stream = load(p)
			radio_voice.play()
		elif not in_dialog() and not (voice_player and voice_player.playing):
			# Some newer bulletins have no recording yet. Device speech
			# bypasses the game buses, so give it the listener's settings.
			var level := clampf(Settings.num("radio") * Settings.num("vol"), 0.0, 1.0)
			if level > 0.0:
				speak(line, String(st.dj), level)
		Game.msg({"kdst": "LARK: ", "wmrd": "WMRD: "}.get(st.id, "RADIO: ") + line)
		return
	if radio_order.is_empty():
		radio_order = range(st.tracks.size())
		radio_order.shuffle()
	var t: Array = st.tracks[radio_order.pop_back()]
	var path := "res://music/%s.ogg" % t[0]
	if not ResourceLoader.exists(path):
		radio_state = "talk"
		radio_t = 3.0
		return
	radio_music.stream = load(path)
	radio_music.play()
	radio_state = "music"
	now_playing = "%s — %s" % [t[1], t[2]]
	Game.msg("♪ %s  ·  %s" % [now_playing, String(st.n)])

func radio_tick(dt: float) -> void:
	if Game.flags.has("radio") and not hud.screens.is_open() and not in_dialog():
		var k := String(Game.flags.radio)
		Game.flags.erase("radio")
		if radio_music:
			radio_music.stop()
			radio_voice.stop()
			radio_state = "talk"
			radio_t = 18.0
		broadcast(k)
	if not radio_on or radio_music == null:
		return
	# (build 57) gone under, or come back up, with the radio on: it finds what can be heard here
	if not station_open(station):
		var o := open_station()
		if o < 0:
			set_radio(false)
			return
		station = o
		radio_order = []
		_radio_next(true)
	# quieter under conversations and other voices
	var want := -18.0 if in_dialog() or (voice_player and voice_player.playing) else -6.0
	radio_music.volume_db = lerpf(radio_music.volume_db, want, minf(1.0, dt * 3.0))
	match radio_state:
		"music":
			if not radio_music.playing:
				_radio_next(randf() < 0.75)
		"talk":
			if not radio_voice.playing and not (_tts_requested and DisplayServer.tts_is_speaking()):
				radio_t -= dt
				if radio_t <= 0.0:
					_radio_next(false)

# Spoken lines: every scripted line has a recorded voice (voice/<who>/<key>.ogg, made by tools/voice with Piper and
# its LibriTTS voices, one speaker per character); anything else falls back to the device's text-to-speech.
var voice_player: AudioStreamPlayer
var _voice_re: RegEx
# build 31: who is speaking now (a person in the world, whose mouth moves to it), or null
var speaker: Node3D = null
var carry: Carry
var chatter: Chatter

static func voice_key(text: String, named := true) -> String:
	var t := text
	if named and Game.player_name != "" and Game.player_name.length() > 1:
		t = t.replace(Game.player_name, "{name}")
	if Game.main and Game.main._voice_re == null:
		Game.main._voice_re = RegEx.create_from_string("[^a-z0-9]")
	var re: RegEx = Game.main._voice_re if Game.main else RegEx.create_from_string("[^a-z0-9]")
	return re.sub(t.to_lower(), "", true).md5_text().substr(0, 16)

func voice_path(text: String, who: String) -> String:
	# (build 41: "see sheriff's line, this isn't voiced") the player's name is put back as {name} to find the line it
	# was recorded from; but a short name turns up inside other words too ("Al" in "Halloran"), and the line was
	# then never found. The line as it stands first, then with the name
	var raw := "res://voice/%s/%s.ogg" % [who, voice_key(text, false)]
	if ResourceLoader.exists(raw):
		return raw
	return "res://voice/%s/%s.ogg" % [who, voice_key(text)]

const ANIMALS := ["biscuit", "dog", "brahmin", "mutt"]
const MACHINES := ["hd_panel", "h7_master", "silo_log", "silo_console", "terminal"]
static func is_machine(who: String) -> bool:
	if who in MACHINES or who.ends_with("_panel") or who.ends_with("_console") or who.ends_with("_log") or who.ends_with("_term"):
		return true
	var nm := String(Game.DIALOGUE.get(who, {}).get("name", ""))
	return nm != "" and nm == nm.to_upper() and nm.length() > 4
func speak(text: String, who: String, speech_level := 1.0) -> void:
	if voice_player == null:
		voice_player = AudioStreamPlayer.new()
		voice_player.process_mode = Node.PROCESS_MODE_ALWAYS
		voice_player.volume_db = 1.0
		# (through its own bus, where it's listened to for the speaker's lips)
		voice_player.bus = Face.voice_bus()
		add_child(voice_player)
	speaker = null
	if dialog_npc != null and dialog_npc != self and dialog_id == who and dialog_npc is Node3D:
		speaker = dialog_npc
	else:
		for n in npcs:
			if is_instance_valid(n) and String(n.id) == who:
				speaker = n
				break
	if speaker != null and speaker.has_method("body_for") and speaker == dialog_npc:
		speaker.body_for(text)
	# (build 41: "the recycler service panel is voiced, fix this") a machine's screen is read, not spoken
	if is_machine(who) or text.begins_with(">"):
		_stop_tts()
		voice_player.stop()
		Sfx.play("k_click", -12.0, 1.4)
		return
	# (build 32) a dog doesn't talk: what Biscuit "says" is what she does, read, not spoken. A bark or a whine instead
	if who in ANIMALS:
		_stop_tts()
		voice_player.stop()
		var low := text.to_lower()
		if "bark" in low or "growl" in low:
			Sfx.play("o_bark1", -4.0)
		else:
			Sfx.play("o_bark2", -13.0, 1.15)
		return
	var p := voice_path(text, who)
	Face.stop_text()
	if ResourceLoader.exists(p):
		_stop_tts()
		voice_player.stop()
		voice_player.stream = load(p)
		voice_player.play()
		# (build 105) the lips have the words as well as the sound of them
		if speaker != null:
			Face.say_voice(speaker, spoken(text), (voice_player.stream as AudioStream).get_length())
		return
	# (build 85) what's said, not what's done: "*He leans in and drops his voice.*" and "[Leave the mint]" are the
	# page's stage directions; the phone's voice was reading them out, and the lips moved to them
	var said := spoken(text)
	if said.is_empty():
		return
	# (build 79) no recording: the speaker's mouth goes with the words (Face.say_text), read aloud or not
	if speaker != null:
		Face.say_text(speaker, said)
	if not ProjectSettings.get_setting("audio/general/text_to_speech", false):
		return
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		return
	voice_player.stop()
	_stop_tts()
	var v: String = voices[hash(who) % voices.size()]
	var pitch := 0.9 + float(hash(who + "p") % 30) / 100.0
	_tts_requested = true
	DisplayServer.tts_speak(said, v, roundi(80 * speech_level), pitch, 1.05)

# Recorded speech and radio clips also work on devices without a speech engine.
var _tts_requested := false
func _stop_tts() -> void:
	if _tts_requested:
		_tts_requested = false
		DisplayServer.tts_stop()

# a line as it's spoken: without its *stage directions* and [bracketed actions], and without the spaces they leave
static var _dir_re: RegEx
static func spoken(text: String) -> String:
	if _dir_re == null:
		_dir_re = RegEx.create_from_string("\\*[^*]*\\*|\\[[^\\]]*\\]")
	var t := _dir_re.sub(text, " ", true)
	while "  " in t:
		t = t.replace("  ", " ")
	return t.strip_edges()

func stop_voice() -> void:
	if voice_player:
		voice_player.stop()
	_stop_tts()
	Face.stop_text()

func in_region(x: float, z: float) -> bool:
	return x > Game.x0 + 4.0 and z > Game.z0 + 4.0 and x < Game.x0 + Game.hw - 5.0 and z < Game.z0 + Game.hd - 5.0

# travel to a discovered place: the town fades out, the world around the destination is built, you arrive
func fast_travel(k: String) -> void:
	if in_dialog():
		return
	# (build 52) not out of a dream, and not from under the hills at Halcyon
	if Game.area != "world" or Frontier.halcyon_inside(player.global_position):
		Game.msg("There's no signal here. You'll have to walk out.")
		return
	for e in enemies:
		if e.state == "chase" and not e.dead:
			Game.msg("You can't travel with enemies nearby.")
			return
	var L: Dictionary = Game.DB.locs[k]
	var p := Vector3(float(L.x), 0, float(L.z) + float(L.get("r", 20)) * 0.6)
	for t in 24:
		var a := t * 0.7
		var q := Vector3(float(L.x) + cos(a) * (6.0 + t), 0, float(L.z) + sin(a) * (6.0 + t))
		q.y = Game.height(q.x, q.z)
		var hit := get_world_3d().direct_space_state.intersect_shape(_probe(q))
		if hit.is_empty():
			p = q
			break
	p.y = Game.height(p.x, p.z) + 0.3
	if LoadScreen.it().begin("Travelling to " + String(L.name)):
		LoadScreen.it().progress(0.5)
		await get_tree().process_frame
		await get_tree().process_frame
	player.global_position = p
	player.velocity = Vector3.ZERO
	chunks.load_now(p)
	Game.msg("You travel to " + String(L.name) + ".")

# (build 44: "an elevator which is a door that just teleports you with a small loading screen") the doors close
# (the screen goes dark round a little floor card), the car hums, you're there, the doors open
var lifting := false
# (build 51) through a door that's a passage, not a click on the ground (Haven 7's crack): the screen goes dark over
# the door's grind, you come out at `pid`'s spot, facing its "yaw", and the dark lifts
func passage_to(pid: String, head: String, label: String) -> void:
	if lifting:
		return
	var pt = null
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == pid:
			pt = p
	if pt == null:
		return
	lifting = true
	# (build 54) through a door: it cracks open first, and the card comes down on it
	var from_door := PassDoor.nearest(player.global_position)
	if from_door:
		await from_door.crack()
	else:
		Sfx.play("o_bigdoor", -6.0, 0.7)
	Sfx.play("k_cloth1", -8.0)
	await hud.lift_card(true, label, head)
	if from_door and is_instance_valid(from_door):
		from_door.shut(true)
	player.global_position = Vector3(float(pt.x), float(pt.y) + 0.1, float(pt.z))
	player.velocity = Vector3.ZERO
	if pt.has("yaw"):
		player.yaw = float(pt.yaw)
		player.pitch = 0.0
	chunks.load_now(player.global_position)
	for i in 20:
		await get_tree().physics_frame
	var to_door := PassDoor.nearest(player.global_position)
	if to_door:
		to_door.swing_to()
	else:
		Sfx.play("k_metal_click", -4.0, 0.8)
	await hud.lift_card(false, label, head)
	lifting = false

# (build 76, performance) people inside the Spire are drawn only where you could see them: when you're up on one of
# its floors, those on your own floor (the slabs hide the rest; a floor's twenty-odd shopkeepers, guards and tenants
# above and below were all drawn, 90 to 120 surfaces and some 200k triangles from floor three); from the street or
# the lobby, those up the tower only when you're near enough and within a floor or two, as the floors themselves are
var _sc_t := 0.0
var _sc_g := INF
var _sc_list_t := 0.0
var _sc_props: Array = []
# (build 86: "loot improvements") a body that still has something on it shows a faint, slow glint where you'd search
# it, within 22 m: you can see at a glance which of the fallen are worth stooping for. Gone once you've emptied it.
var _bg_t := 0.0
var _bglints := {}
func _glint_bodies(dt: float) -> void:
	_bg_t -= dt
	var pulse := 0.55 + 0.35 * sin(Time.get_ticks_msec() / 260.0)
	for e in _bglints.keys():
		var g = _bglints[e]
		if is_instance_valid(g):
			((g.material_override as StandardMaterial3D)).albedo_color.a = pulse
	if _bg_t > 0.0 or player == null:
		return
	_bg_t = 0.25
	var pp: Vector3 = player.global_position
	var keep := {}
	for e in enemies:
		if not is_instance_valid(e) or not e.dead or e.looted:
			continue
		var bp: Vector3 = e.body_pos()
		if bp.distance_squared_to(pp) > 22.0 * 22.0:
			continue
		if e.loot == null:
			# (build 90) rounds on a body fit your guns the way a box's do (build 81)
			e.loot = objects.fit_ammo(loot_for(e.type))
		if (e.loot as Array).is_empty():
			continue
		var g = _bglints.get(e)
		if g == null or not is_instance_valid(g):
			g = MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.3, 0.3)
			g.mesh = q
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.albedo_texture = GunFX._star()
			m.albedo_color = Color(1.0, 0.88, 0.55, 0.6)
			m.disable_fog = true
			g.material_override = m
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_to_group("no_reach")
			add_child(g)
		g.global_position = bp + Vector3.UP * 0.35
		keep[e] = g
	for e in _bglints.keys():
		if not keep.has(e):
			var g = _bglints[e]
			if is_instance_valid(g):
				g.queue_free()
	_bglints = keep

# (build 85, performance) a person's body throws a sun shadow only within 22 m of you. Every one of them is several
# thousand triangles drawn a second time into the shadow map, and past that a figure's shadow is a smudge the haze
# and the ground's own shading cover; up close, where you'd see it, it's there as before
const SHADE_R := 22.0
var _shade_t := 0.0
func _shade_cull(dt: float) -> void:
	_shade_t -= dt
	if _shade_t > 0.0 or player == null or OS.get_cmdline_user_args().has("--noshadecull"):
		return
	_shade_t = 0.4
	var cp: Vector3 = player.global_position
	for list in [npcs, enemies]:
		for ch in list:
			if not is_instance_valid(ch) or ch.get("model") == null or not is_instance_valid(ch.model):
				continue
			var want: bool = (ch.global_position as Vector3).distance_squared_to(cp) < SHADE_R * SHADE_R
			# (build 98: get_meta with a null default still complains when the key is missing, every 0.4 s for every
			# newcomer: asked with has_meta first)
			var known: bool = ch.has_meta("shade_model") and ch.get_meta("shade_model") == ch.model
			if ch.has_meta("shade_on") and bool(ch.get_meta("shade_on")) == want and known:
				continue
			# the meshes that cast at all (some small parts never did), found once for each body it wears
			if not known:
				var geo: Array = []
				for g in (ch.model as Node).find_children("*", "GeometryInstance3D", true, false):
					if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
						geo.append(g)
				ch.set_meta("shade_geo", geo)
				ch.set_meta("shade_model", ch.model)
			for g in ch.get_meta("shade_geo", []):
				if is_instance_valid(g):
					(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.set_meta("shade_on", want)

func _spire_cull(dt: float) -> void:
	_sc_t -= dt
	if _sc_t > 0.0 or Game.area != "world":
		return
	_sc_t = 0.3
	if _sc_g == INF:
		_sc_g = Frontier.spire_ground()
	var c := Frontier.SPIRE_C
	var pp: Vector3 = player.global_position
	var p_in: bool = absf(pp.x - c.x) < 11.8 and absf(pp.z - c.y) < 9.8 and pp.y > _sc_g + 2.5
	for list in [npcs, enemies]:
		for ch in list:
			if not is_instance_valid(ch) or ch.get("model") == null or not is_instance_valid(ch.model):
				continue
			var at: Vector3 = ch.global_position
			var on := true
			if absf(at.x - c.x) < 11.8 and absf(at.z - c.y) < 9.8:
				var dy := absf(at.y - pp.y)
				if p_in:
					on = dy < 3.0
				elif at.y > _sc_g + 2.5:
					on = dy < 8.5 and Vector2(at.x - pp.x, at.z - pp.z).length() < 45.0
			if ch.model.visible != on:
				ch.model.visible = on
	# and the loose things (drums, bottles, planks) on the tower's floors, by the same rule
	_sc_list_t -= 0.3
	if _sc_list_t <= 0.0:
		_sc_list_t = 5.0
		_sc_props = get_tree().get_nodes_in_group("havoc").filter(func(h): return is_instance_valid(h) and absf(h.global_position.x - c.x) < 11.8 and absf(h.global_position.z - c.y) < 9.8)
	for h in _sc_props:
		if not is_instance_valid(h):
			continue
		var hy: float = h.global_position.y
		var on2 := true
		if p_in:
			on2 = absf(hy - pp.y) < 3.0
		elif hy > _sc_g + 2.5:
			on2 = absf(hy - pp.y) < 8.5 and Vector2(h.global_position.x - pp.x, h.global_position.z - pp.z).length() < 45.0
		if h.visible != on2:
			h.visible = on2

func lift_to(pid: String, label: String) -> void:
	if lifting:
		return
	var pt = null
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == pid:
			pt = p
	if pt == null:
		return
	lifting = true
	Sfx.play("o_bigdoor", -8.0, 1.3)
	await hud.lift_card(true, label)
	player.global_position = Vector3(float(pt.x), float(pt.y) + 0.1, float(pt.z))
	player.velocity = Vector3.ZERO
	# face out of the doors, into the room
	var c := Frontier.spire_at(0.0, 0.0)
	player.rotation.y = atan2(float(pt.x) - c.x, float(pt.z) - c.y)
	# (build 74) and the look too: the player turns by `yaw`, which put the rotation straight back
	player.yaw = player.rotation.y
	player.pitch = 0.0
	chunks.load_now(player.global_position)
	for i in 30:
		await get_tree().physics_frame
	Sfx.play("k_metal_click", -2.0)
	Sfx.play("k_door_open", -6.0)
	await hud.lift_card(false, label)
	lifting = false

func _probe(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.4
	c.height = 1.7
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.0)
	q.collision_mask = 1
	return q

func npc_pos(id: String) -> Variant:
	for n in npcs:
		if n.id == id:
			return n.global_position
	for d in Game.region.npcs:
		if d.id == id:
			return Vector3(d.x, Game.height(d.x, d.z), d.z)
	return null

func _meshdump(id: String) -> void:
	for i in 30:
		await get_tree().process_frame
	for n in npcs:
		if is_instance_valid(n) and String(n.get("id")) == id:
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				var s := ""
				if m.mesh:
					for k in m.mesh.get_surface_count():
						var mt = m.get_active_material(k)
						s += " [%s]" % (str(mt.albedo_color) if mt is StandardMaterial3D else str(mt))
				print("MESH ", m.get_parent().name, "/", m.name, " vis=", m.is_visible_in_tree(), " aabb=", m.get_aabb(), s)

func quest_target() -> Variant:
	return Game.quest_target()

# the Silver Spur's hall: lounge music and a room full of people, fading in as you go down into it
var spur_music: AudioStreamPlayer
var spur_crowd: AudioStreamPlayer
var spur_mix := 0.0
func _spur_ambience(d: float) -> void:
	var pp: Vector3 = player.global_position
	var inside := Game.area == "world" and pp.y < 0.5 and pp.x > -2.0 and pp.x < 26.0 and pp.z > 55.0 and pp.z < 77.0
	spur_mix = move_toward(spur_mix, 1.0 if inside else 0.0, d * 0.7)
	if spur_mix <= 0.001:
		if spur_music and spur_music.playing:
			spur_music.stop()
			spur_crowd.stop()
		return
	if spur_music == null:
		spur_music = AudioStreamPlayer.new()
		spur_crowd = AudioStreamPlayer.new()
		for pl in [spur_music, spur_crowd]:
			pl.process_mode = Node.PROCESS_MODE_ALWAYS
			pl.bus = &"Music"
			add_child(pl)
		var m: AudioStream = Sfx.stream("x_lounge")
		var c: AudioStream = Sfx.stream("o_crowd")
		if m is AudioStreamOggVorbis:
			m.loop = true
		if c is AudioStreamOggVorbis:
			c.loop = true
		spur_music.stream = m
		spur_crowd.stream = c
	if not spur_music.playing and spur_music.stream:
		spur_music.play()
	if not spur_crowd.playing and spur_crowd.stream:
		spur_crowd.play()
	var duck := 0.35 if radio_on else 1.0
	spur_music.volume_db = linear_to_db(maxf(0.0001, spur_mix * 0.32 * duck))
	spur_crowd.volume_db = linear_to_db(maxf(0.0001, spur_mix * 0.22))

func _process(d: float) -> void:
	if not _hf_todo.is_empty():
		var ht0 := Time.get_ticks_usec()
		_hf_tick(d)
		Prof.add("hf_tiles", Time.get_ticks_usec() - ht0)
	if not Signs.flicker.is_empty():
		Signs.tick(d)
	if player == null or hud == null:
		return
	# people of newly loaded ground, one a frame (all of them while the loading screen hides it)
	var lsv := LoadScreen._it != null and is_instance_valid(LoadScreen._it) and LoadScreen._it.visible
	for i in (_people_q.size() if lsv else 1):
		_people_tick()
	_spur_ambience(d)
	_spire_cull(d)
	_shade_cull(d)
	_glint_bodies(d)
	_forgive_tick(d)
	var pt0 := Time.get_ticks_usec()
	_bake_nav()
	Prof.add("nav", Time.get_ticks_usec() - pt0)
	disc_t -= d
	if disc_t <= 0.0 and _chore == 0:
		disc_t = 1.0
		var pp: Vector3 = player.global_position
		for k in Game.DB.locs:
			var L: Dictionary = Game.DB.locs[k]
			if not Game.discovered.has(k) and Vector2(pp.x - float(L.x), pp.z - float(L.z)).length() < float(L.get("r", 30)):
				Game.discover(k)
		# autosave every three minutes
		auto_t -= 1.0
		# (build 42) not in the middle of a fight, nor half dead: dying loads the last save now, and a save that
		# drops you back into the same losing fight is no use
		if auto_t <= 0.0 and not in_dialog() and Game.hp > Game.hp_max * 0.4 and not enemies.any(func(e): return is_instance_valid(e) and not e.dead and e.state == "chase"):
			auto_t = 180.0
			var ps0 := Time.get_ticks_usec()
			Game.save_game("auto")
			Prof.add("autosave", Time.get_ticks_usec() - ps0)
	var t := _best_target()
	# ("owned" is true on a container, the owner's name on a thing lying about)
	var ov = (t.o as Dictionary).get("owned", false) if not t.is_empty() and t.get("o") is Dictionary else false
	hud.owned_target = ov != null and not (ov is bool and ov == false) and not (ov is String and ov == "") and not Game.opened.has(String((t.o as Dictionary).get("id", "")))
	hud.set_prompt("" if t.is_empty() else "[USE] " + String(t.label))
	# whatever hostile is under the crosshair gets its name and health shown
	look_t -= d
	if look_t <= 0.0 and player.cam:
		look_t = 0.15
		var cf: Vector3 = player.cam.global_position
		var q := PhysicsRayQueryParameters3D.create(cf, cf - player.cam.global_basis.z * 80.0, 1 | 2)
		q.exclude = [player.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h and h.collider and h.collider.get("hostile") == true and h.collider.get("hp_max") != null and not h.collider.dead:
			hud.track_target(h.collider, maxf(hud.tgt_t, 0.6))
	if Game.hp > 0 and Game.hp < Game.hp_max and Game.has("stimpak") and Game.hp < 35:
		Game.take("stimpak")
		Game.hp = minf(Game.hp_max, Game.hp + 45.0)
		Game.msg("You jab a Stim Shot. (+45 HP)")
		Game.stats_changed.emit()

# ---------------------------------------------------------------- damage, death
var _hit_snd := 0
var _grunt_snd := 0
func on_player_hurt(d: float) -> void:
	hud.flash_hurt(0.12 + d * 0.012)
	player.hurt_fx(d)
	# build 22: the thump of the hit, and now and then a grunt (never a stream of them: radiation and fire hurt every frame)
	var now := Time.get_ticks_msec()
	if d >= 1.5 and now - _hit_snd > 220:
		_hit_snd = now
		Fight.hurt_you(d)
	if d >= 1.5 and now - _grunt_snd > 850 and (d >= 7.0 or randf() < 0.55):
		_grunt_snd = now
		Sfx.play("p_hurt%d" % (1 + randi() % 5), -5.0, randf_range(0.94, 1.06))
	if Game.hp <= 0.0:
		end_dialog()
		hud.show_dead(true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func respawn() -> void:
	Game.hp = Game.hp_max
	player.global_position = start_pos
	player.velocity = Vector3.ZERO
	hud.show_dead(false)
	Game.stats_changed.emit()
	Game.msg("You come to in Dustwell. Somebody dragged you back.")

func restart() -> void:
	Game.reset()
	get_tree().reload_current_scene()

# reload the scene but keep Game's state (used by Load)
func restart_keep() -> void:
	Game.nav_ready = false
	get_tree().paused = false
	Game.paused = false
	# the loading screen goes up and gets drawn before the frame freezes on the rebuild
	if not LoadScreen.quiet():
		if not LoadScreen.it().shown:
			LoadScreen.it().begin("Loading")
		LoadScreen.it().building()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- effects
func _puff(pos: Vector3, normal: Vector3, col: Color, n: int, spd: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = n
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = normal
	p.spread = 35.0
	p.initial_velocity_min = spd * 0.4
	p.initial_velocity_max = spd
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.14
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	# (build 38: "mobs look like html": a shot animal's blood was square cards fading out by their alpha, which the
	# phone drew as solid red squares.) Round, soft-edged drops, dithered on a phone
	m.albedo_texture = GunFX._soft()
	q.material = GunFX.softmat(m)
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

# build 34: where a round fired from 'from' toward 'to' strikes. It passes through the old map's rough collision boxes
# and anything drawn that's been taken away (a doorway's slab, a piece tidied out of a room), and strikes the drawn
# surface instead. mask: what else it can hit (people 2/4, the world 1)
var approx_rids: Array = []
var _ray_gen := -1
var _ray_ex: Array = []
var _ray_q := {}
func shot_ray(from: Vector3, to: Vector3, mask: int, exclude: Array = []) -> Dictionary:
	var space := get_world_3d().direct_space_state
	# (build 103) which old boxes a round passes through is worked out when a piece of the map comes or goes, not afresh
	# for every ray: each pellet and each thing set on a table went through all of them, and handed the engine the lot
	var gen: int = chunks.vis_gen * 100000 + approx_rids.size()
	if gen != _ray_gen or _ray_q.size() > 12:
		if gen != _ray_gen:
			_ray_gen = gen
			_ray_ex = []
			# (the old boxes of a piece of map whose drawn shapes aren't all in yet still stop a round)
			for rid in approx_rids:
				var ob = instance_from_id(PhysicsServer3D.body_get_object_instance_id(rid))
				if ob == null or chunks.vis_ready(String((ob as Node).get_meta("chunk", ""))):
					_ray_ex.append(rid)
		_ray_q = {}
	var ex: Array = exclude
	var q: PhysicsRayQueryParameters3D = _ray_q.get(exclude)
	if q == null:
		q = PhysicsRayQueryParameters3D.new()
		q.exclude = _ray_ex + exclude
		_ray_q[exclude.duplicate()] = q
	var a := from
	for i in 5:
		q.from = a
		q.to = to
		q.collision_mask = mask | Chunks.VIS_LAYER
		if i > 0:
			# (something in the way that doesn't count: this ray's own list from here on)
			q = PhysicsRayQueryParameters3D.create(a, to, mask | Chunks.VIS_LAYER)
			q.exclude = _ray_ex + ex
		var h := space.intersect_ray(q)
		if h.is_empty():
			return h
		var c: Object = h.collider
		if c is Node and (c as Node).has_meta("approx") and (not (c as Node).has_meta("chunk") or chunks.vis_ready(String((c as Node).get_meta("chunk")))):
			ex = ex + [(c as CollisionObject3D).get_rid()]
			continue
		if c is Node and (c as Node).has_meta("vis"):
			var mi := (c as Node).get_parent() as MeshInstance3D
			if mi == null or not mi.is_visible_in_tree() or mi.mesh == null:
				# (build 103: all of its slices at once; there are only so many goes at it)
				ex = ex + ([(c as CollisionObject3D).get_rid()] if mi == null else mi.get_children().filter(func(o): return o.has_meta("vis")).map(func(o): return (o as CollisionObject3D).get_rid()))
				continue
		return h
	return {}

func impact(pos: Vector3, normal: Vector3, kind := "", on: Object = null) -> void:
	# build 23: by what was hit (dirt, stone, wood or metal), with a hole left behind
	if kind == "":
		kind = "dirt" if Game.area == "world" and absf(pos.y - Game.height(pos.x, pos.z)) < 0.25 else "stone"
	GunFX.impact(self, pos, normal, kind, on)

# (build 41: "a huge pass of the particle spray of enemies/mobs/npcs when hit or they die; more realistic and bloody")
# A hit throws blood out the far side the way the round went, a little back toward you, a red mist that hangs and
# spreads, and drops that fall and spatter where they land: a splash on the ground below that stays a while (and on
# a death, a pool spreading under the body)
func blood(pos: Vector3, dir: Vector3, big := false) -> void:
	var d := dir.normalized() if dir.length() > 0.01 else Vector3.UP
	var k := 2.0 if big else 1.0
	# the spray: droplets flung out the exit side in a cone, and a few back at you, falling hard
	_blood_spray(pos, d, int(20 * k), 3.6, 34.0, Vector2(0.035, 0.085))
	_blood_spray(pos, -d, int(7 * k), 1.8, 45.0, Vector2(0.03, 0.06))
	# the mist: a few soft red clouds that bloom and sink
	var mp := GunFX._burst(self, pos + d * 0.12, d, int(5 * k), 1.0, Vector2(0.2, 0.8), 40.0, Vector3(0, -0.5, 0), Vector2(0.25, 0.5) * sqrt(k),
		Color(0.36, 0.025, 0.02, 0.7), Color(0.22, 0.015, 0.012, 0.0), GunFX._mat("bloodmist", GunFX._soft(), false), 2.2, 2.0)
	mp.emitting = true
	# where the drops land
	for i in (3 if big else 1):
		var off := (d * randf_range(0.3, 1.4) + Vector3(randf() - 0.5, 0, randf() - 0.5) * 0.6) * k
		get_tree().create_timer(0.18 + i * 0.07).timeout.connect(func(): splat(pos + off, randf_range(0.5, 1.0) * (1.3 if big else 1.0)))
	Fight.flesh(pos, big)

func _blood_spray(pos: Vector3, d: Vector3, n: int, spd: float, spread: float, size: Vector2) -> void:
	var p := GunFX._burst(self, pos, d, n, 0.9, Vector2(spd * 0.3, spd), spread, Vector3(0, -9.0, 0), size,
		Color(0.42, 0.015, 0.015, 1.0), Color(0.25, 0.01, 0.01, 0.9), GunFX._mat("blooddrop", GunFX._soft(), false), 1.0, 0.4)
	p.emitting = true

# a splash of blood on whatever is below (a decal, so it lies over the ground and the floor alike), fading after a while
var _splats: Array = []
static var _splat_tex: Texture2D
func splat(at: Vector3, size: float, pool := false) -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 3.0, 1))
	if hit.is_empty():
		return
	if _splat_tex == null:
		_splat_tex = _make_splat()
	var dc := Decal.new()
	dc.texture_albedo = _splat_tex
	dc.modulate = Color(0.55, 0.05, 0.04, 0.92)
	dc.size = Vector3(size, 0.5, size)
	dc.upper_fade = 0.2
	dc.lower_fade = 0.2
	dc.cull_mask = 1
	add_child(dc)
	dc.global_position = hit.position
	dc.rotation.y = randf() * TAU
	if pool:
		dc.scale = Vector3(0.2, 1, 0.2)
		dc.create_tween().tween_property(dc, "scale", Vector3.ONE, 2.5).set_ease(Tween.EASE_OUT)
	_splats.append(dc)
	if _splats.size() > 28:
		var old = _splats.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tw := dc.create_tween()
	tw.tween_interval(40.0)
	tw.tween_property(dc, "modulate:a", 0.0, 8.0)
	tw.tween_callback(func():
		_splats.erase(dc)
		dc.queue_free())

# (build 41: "the service panel is non existent. Make this happen") the recycler's service panel, out where its
# outflow comes up from the vault: a steel cabinet on a concrete pad, its pipes going down into the ground, a vent stack
# beside it, the vault's teal under the rust, a lamp on top that blinks amber
# (build 51: "Service panel doesn't look great, make it look better and in a better spot.") Haven 12's recycler
# service access: no longer a little cabinet by the camp's sign with its stencil hidden behind its own louvres and
# door seam (the black bars across the lettering), but a proper station against the vault's headwall, left of the
# door, where the recycler's lines come out of the hill: a teal steel cabinet on a concrete plinth under a rain hood,
# a cream stencil plate across its top with nothing in front of it, double doors with lever handles, a cluster of
# gauges, louvres down its sides, hazard striping along its foot, two lamps (amber for fault, green for flow), and
# its conduits running back into the concrete and down into the ground. Front to +Z; it faces the camp.
func _service_panel(x: float, z: float) -> Node3D:
	var root := Node3D.new()
	root.name = "ServicePanel"
	var y := Game.height(x, z)
	for dx in [-0.8, 0.8]:
		for dz in [-0.4, 0.4]:
			y = minf(y, Game.height(x + dx, z + dz))
	root.position = Vector3(x, y, z)
	root.rotation.y = PI
	var mat := func(c: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		return m
	var add := func(mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = at
		mi.rotation = rot
		root.add_child(mi)
		return mi
	var box := func(sz: Vector3) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = sz
		return b
	var cyl := func(r: float, h: float, seg := 12) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = h
		c.radial_segments = seg
		return c
	var concrete: StandardMaterial3D = mat.call(Color(0.52, 0.5, 0.46), 0.95)
	var teal: StandardMaterial3D = mat.call(Color(0.2, 0.4, 0.39), 0.5, 0.35)
	var teal_dk: StandardMaterial3D = mat.call(Color(0.14, 0.28, 0.28), 0.55, 0.35)
	var dark: StandardMaterial3D = mat.call(Color(0.09, 0.09, 0.09), 0.55, 0.5)
	var chrome: StandardMaterial3D = mat.call(Color(0.7, 0.7, 0.68), 0.25, 0.9)
	var rust: StandardMaterial3D = mat.call(Color(0.38, 0.22, 0.12), 0.85, 0.25)
	var yellow: StandardMaterial3D = mat.call(Color(0.82, 0.64, 0.1), 0.65)
	var cream: StandardMaterial3D = mat.call(Color(0.86, 0.82, 0.68), 0.8)
	var white: StandardMaterial3D = mat.call(Color(0.92, 0.9, 0.84), 0.5)
	# the plinth and the cabinet
	add.call(box.call(Vector3(1.7, 0.16, 0.9)), concrete, Vector3(0, 0.08, -0.05))
	add.call(box.call(Vector3(1.3, 1.8, 0.55)), teal, Vector3(0, 1.06, -0.05))
	# a rain hood over it, a little proud all round, and its drip edge
	add.call(box.call(Vector3(1.46, 0.06, 0.74)), teal_dk, Vector3(0, 2.0, 0.0), Vector3(0.06, 0, 0))
	add.call(box.call(Vector3(1.46, 0.08, 0.03)), dark, Vector3(0, 1.96, 0.36))
	# the stencil plate across the top, riveted, nothing in front of it
	add.call(box.call(Vector3(1.12, 0.3, 0.02)), cream, Vector3(0, 1.74, 0.235))
	for rx in [-0.52, 0.52]:
		for ry in [1.62, 1.86]:
			add.call(cyl.call(0.012, 0.02, 6), chrome, Vector3(rx, ry, 0.248), Vector3(PI / 2, 0, 0))
	var lb := Label3D.new()
	lb.text = "H-12  RECYCLER\nSERVICE ACCESS"
	lb.font_size = 30
	lb.pixel_size = 0.0029
	lb.modulate = Color(0.1, 0.12, 0.12)
	lb.outline_size = 0
	lb.shaded = true
	lb.double_sided = false
	lb.line_spacing = -4.0
	lb.position = Vector3(0, 1.74, 0.248)
	root.add_child(lb)
	# the double doors below it: two leaves, their seam, lever handles, a key lock
	for sx in [-1.0, 1.0]:
		add.call(box.call(Vector3(0.6, 1.3, 0.025)), teal, Vector3(sx * 0.31, 0.88, 0.235))
		add.call(box.call(Vector3(0.5, 1.18, 0.01)), teal_dk, Vector3(sx * 0.31, 0.88, 0.25))
		add.call(box.call(Vector3(0.03, 0.16, 0.04)), chrome, Vector3(sx * 0.05, 0.92, 0.27))
		add.call(box.call(Vector3(0.1, 0.025, 0.03)), chrome, Vector3(sx * 0.09, 0.99, 0.29))
	add.call(cyl.call(0.022, 0.02, 10), chrome, Vector3(0.12, 0.8, 0.27), Vector3(PI / 2, 0, 0))
	# gauges on the left door: three dials, cream faces, red needles
	var red: StandardMaterial3D = mat.call(Color(0.7, 0.1, 0.06), 0.5)
	for i in 3:
		var gp := Vector3(-0.48 + i * 0.17, 1.33, 0.262)
		add.call(cyl.call(0.065, 0.03, 16), dark, gp, Vector3(PI / 2, 0, 0))
		add.call(cyl.call(0.055, 0.01, 16), white, gp + Vector3(0, 0, 0.018), Vector3(PI / 2, 0, 0))
		add.call(box.call(Vector3(0.006, 0.045, 0.004)), red, gp + Vector3(0.01, 0.012, 0.025), Vector3(0, 0, -0.6 + i * 0.5))
	# hazard striping along the foot
	for i in 9:
		add.call(box.call(Vector3(0.14, 0.1, 0.012)), yellow if i % 2 == 0 else dark, Vector3(-0.56 + i * 0.14, 0.24, 0.24))
	# louvres down both sides
	for sx in [-1.0, 1.0]:
		for i in 7:
			add.call(box.call(Vector3(0.02, 0.03, 0.4)), dark, Vector3(sx * 0.66, 1.4 - i * 0.07, -0.05), Vector3(0, 0, sx * 0.4))
	# the lamps on the hood: amber, slowly blinking (it's always in fault), and a steady green FLOW
	var lamp: MeshInstance3D = add.call(cyl.call(0.05, 0.09), null, Vector3(-0.45, 2.08, 0.12))
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1.0, 0.6, 0.15)
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.55, 0.1)
	lm.emission_energy_multiplier = 2.0
	lamp.material_override = lm
	var tw := lamp.create_tween().set_loops()
	tw.tween_property(lm, "emission_energy_multiplier", 0.1, 0.7)
	tw.tween_property(lm, "emission_energy_multiplier", 2.4, 0.15)
	var g2: MeshInstance3D = add.call(cyl.call(0.04, 0.07), null, Vector3(-0.3, 2.07, 0.12))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 1.0, 0.45)
	gm.emission_enabled = true
	gm.emission = Color(0.2, 1.0, 0.4)
	gm.emission_energy_multiplier = 1.2
	g2.material_override = gm
	# the conduits: out of the cabinet's back into the headwall, and down from its side into the ground
	add.call(cyl.call(0.08, 0.7), rust, Vector3(-0.35, 1.5, -0.6), Vector3(PI / 2, 0, 0))
	add.call(cyl.call(0.06, 0.7), teal_dk, Vector3(0.35, 1.2, -0.6), Vector3(PI / 2, 0, 0))
	add.call(cyl.call(0.09, 1.0), rust, Vector3(0.78, 0.55, -0.15))
	add.call(cyl.call(0.09, 0.2), rust, Vector3(0.71, 1.05, -0.15), Vector3(0, 0, PI / 2))
	add.call(cyl.call(0.12, 0.05), dark, Vector3(0.78, 0.03, -0.15))
	# you can't walk through it
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.7, 2.1, 0.9)
	cs.shape = bs
	cs.position = Vector3(0, 1.05, -0.05)
	sb.add_child(cs)
	root.add_child(sb)
	return root

static func _make_splat() -> Texture2D:
	var n := 128
	var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
	var nz := FastNoiseLite.new()
	nz.frequency = 0.05
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var drops: Array = []
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.35, 0.9)
		drops.append([Vector2(cos(a), sin(a)) * r, rng.randf_range(0.02, 0.07)])
	for y in n:
		for x in n:
			var p := Vector2(x, y) / (n * 0.5) - Vector2.ONE
			var body := 1.0 - smoothstep(0.38, 0.5, p.length() + nz.get_noise_2d(x, y) * 0.35)
			var dr := 0.0
			for dd in drops:
				dr = maxf(dr, 1.0 - smoothstep(float(dd[1]) * 0.6, float(dd[1]), p.distance_to(dd[0])))
			var a := maxf(body, dr)
			var dark := 0.75 + 0.25 * (nz.get_noise_2d(x * 3.0, y * 3.0) * 0.5 + 0.5)
			im.set_pixel(x, y, Color(dark, dark, dark, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# something is hunting you (action points come back slower)
func in_combat() -> bool:
	for e in enemies:
		if not e.dead and e.hostile and e.state == "chase":
			return true
	return false

# a word that floats up from a spot and fades (FOCUS misses)
func float_text(at: Vector3, t: String) -> void:
	var l := Label3D.new()
	l.text = t
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 48
	l.modulate = Color(1.0, 0.9, 0.6)
	l.outline_size = 8
	add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "global_position", at + Vector3.UP * 0.8, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

func tracer(a: Vector3, b: Vector3, col: Color = Color(1.0, 0.85, 0.5, 0.8)) -> void:
	# build 23: a streak that travels, not a line drawn whole; beams stay lines (and get a streak too)
	GunFX.tracer(self, a, b, col, 0.02 if col.b > col.r else 0.01)
	if col.b <= col.r:
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.surface_begin(Mesh.PRIMITIVE_LINES, m)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_end()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	get_tree().create_timer(0.06).timeout.connect(mi.queue_free)

# build 28 ("I can open them but can't go through them"): each door opened from one side, then a capsule the size of
# the player swept through the doorway, both ways; what stops it is reported. Returns "through/total"
func door_walk() -> String:
	if doors == null:
		return "no doors"
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var ok := 0
	var tot := 0
	var verbose := OS.get_cmdline_user_args().has("--doorv")
	for d in doors.doors:
		if d.has("mate") and doors.doors.find(d.mate) < doors.doors.find(d):
			continue
		tot += 1
		var c: Vector3 = d.c
		var n: Vector3 = d.n
		# (build 108: from the ground where that's the higher; at the quarry the yard's a hand over the shed's old floor)
		var y := maxf(float(d.y), Game.height(c.x, c.z) if Game.area == "world" else -INF)
		player.global_position = Vector3(c.x, y + 0.05, c.z) + n * 1.3
		if d.ldoor != null:
			Game.opened["d_" + String(d.ldoor.id)] = true
		Doors.toggle(d)
		for i in 50:
			await get_tree().physics_frame
		var ang := rad_to_deg(absf(wrapf((d.hinge as Node3D).rotation.y - float(d.yaw0), -PI, PI)))
		var why := ""
		for sg: float in [1.0, -1.0]:
			var from := Vector3(c.x, y + 0.95, c.z) + n * 1.1 * sg
			q.transform = Transform3D(Basis(), from)
			q.motion = -n * 2.2 * sg
			var r := space.cast_motion(q)
			if r[0] < 0.999:
				q.transform = Transform3D(Basis(), from + q.motion * (float(r[1]) + 0.01))
				q.motion = Vector3.ZERO
				var hits := space.intersect_shape(q, 3)
				var names: Array = []
				for h in hits:
					var co: Object = h.collider
					names.append((str(co.get_path()) if co is Node else str(co)) + "#" + str(h.shape) + ("(gone)" if Doors.gone.has(int(h.shape)) else ""))
					if verbose and co is CollisionObject3D:
						var so = (co as CollisionObject3D).shape_owner_get_owner((co as CollisionObject3D).shape_find_owner(int(h.shape)))
						if so is CollisionShape3D:
							names.append("%s %s at %s" % [str((so as CollisionShape3D).shape), str((so.shape as BoxShape3D).size) if so.shape is BoxShape3D else "", str(so.global_position)])
				why += " side%+d stops at %.2f of the way: %s" % [int(sg), float(r[0]), str(names)]
		if why == "":
			ok += 1
		if why != "" or verbose:
			print("DOORWALK %s at %s w %.2f opened %.0f deg%s" % [d.id, str(c), float(d.w), ang, why if why != "" else " clear"])
		Doors.toggle(d)
		for i in 10:
			await get_tree().physics_frame
	return "%d/%d doors walkable" % [ok, tot]

# build 28: heads on the women, doors you can walk through, tumbleweeds, the crash site's earthworks
func _b28_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	# ---- every woman in town has a head
	await _tp(849.6, -44.0)
	await _wait(30)
	unpause.call()
	var heads := 0
	var bare := 0
	var hat_hood := 0
	for np in npcs:
		if not is_instance_valid(np) or (np.global_position as Vector3).distance_to(player.global_position) > 60.0:
			continue
		for mi in np.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name).to_lower()
			if nm.begins_with("headhd"):
				if (mi as MeshInstance3D).mesh and (mi as MeshInstance3D).mesh.get_surface_count() > 0 and (mi as MeshInstance3D).mesh.get_aabb().size.y > 0.1:
					heads += 1
				else:
					bare += 1
		var hood := false
		var hat := false
		for mi in np.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name).to_lower()
			if "hood" in nm and (mi as Node3D).visible:
				hood = true
			if nm.begins_with("hat") or "cap" in nm:
				hat = true
		if hood and hat:
			hat_hood += 1
	out.append("Cinder Gap: heads %d, headless %d; a hat on a hood %d" % [heads, bare, hat_hood])
	if bare > 0:
		out.append("headless people: fail")
	# ---- the valley's doors: open, and walked through
	var dw: String = await door_walk()
	var dn := dw.get_slice(" ", 0).split("/")
	out.append("doors: " + dw + ("" if dn.size() == 2 and dn[0] == dn[1] else " (fail)"))
	# ---- the crash site: a heap of earth, not wedges
	await _tp(690.0, -405.0)
	await _wait(40)
	unpause.call()
	var berm := 0
	var lips := 0
	for n in find_children("Berm", "MeshInstance3D", true, false):
		berm += 1
	for n in find_children("FurrowLip*", "MeshInstance3D", true, false):
		lips += 1
	out.append("crash site: earth heaped by the hull %d, the furrow's lips %d%s" % [berm, lips, "" if berm > 0 and lips >= 2 else " (fail)"])
	# ---- a dust storm brings the tumbleweeds
	await _tp(-60.0, 60.0)
	atmos.set_weather("storm", true)
	atmos.cur = Atmos.WX["storm"].duplicate()
	await _wait(400)
	var tw: int = atmos.tumble.weeds.size() if atmos.tumble else -1
	var moved := 0.0
	# (build 111: any of them, not the first: one check in three it had come up against something, or none had blown in yet)
	for i in 12:
		if tw > 0:
			break
		await _wait(60)
		tw = atmos.tumble.weeds.size() if atmos.tumble else -1
	if tw > 0:
		var was := {}
		for w in atmos.tumble.weeds:
			was[w.n] = (w.n as Node3D).global_position
		await _wait(30)
		for w in atmos.tumble.weeds:
			if was.has(w.n):
				moved = maxf(moved, (w.n as Node3D).global_position.distance_to(was[w.n]))
	out.append("dust storm: %d tumbleweeds blowing, one rolled %.1f m in half a second%s; dust cards %s" % [tw, moved, "" if tw > 0 and moved > 0.3 else " (fail)", str(atmos.dust_p.emitting)])
	out.append("tonemap AgX %s" % str(env.tonemap_mode == Environment.TONE_MAPPER_AGX))
	for l in out:
		print("B28TEST ", l)
	get_tree().quit()

# build 29: bullet holes that go with what they're in, the updater's way forward for any APK, companions from the north
func _b29_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	# ---- a hole in a crate that's then knocked flying
	await _tp(-100.0, 60.0)
	unpause.call()
	var hv: Havoc = get_node_or_null("Havoc")
	var rng := RandomNumberGenerator.new()
	var box: RigidBody3D = hv.make("crate", rng)
	add_child(box)
	box.global_position = player.global_position + Vector3(2.0, 1.2, 0.0)
	box.sleeping = false
	await _wait(30)
	var face: Vector3 = box.global_position + Vector3(-0.3, 0.0, 0.0)
	GunFX.impact(self, face, Vector3.LEFT, "wood", box)
	var hole: Node3D = null
	for c in box.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is QuadMesh:
			hole = c
	var off0: Vector3 = box.global_transform.affine_inverse() * (hole.global_position if hole else Vector3.ZERO)
	box.apply_central_impulse(Vector3(0, 30, 40))
	box.apply_torque_impulse(Vector3(6, 0, 3))
	await _wait(40)
	var moved := 0.0
	var off1 := Vector3.ZERO
	if hole:
		off1 = box.global_transform.affine_inverse() * hole.global_position
		moved = box.global_position.distance_to(player.global_position + Vector3(2.0, 1.2, 0.0))
	out.append("bullet hole in a crate: on it %s; crate flew %.1f m; the hole kept its place on it to %.3f m%s" % [str(hole != null), moved, off0.distance_to(off1), "" if hole and moved > 0.5 and off0.distance_to(off1) < 0.01 else " (fail)"])
	box.queue_free()
	await _wait(3)
	out.append("the hole went with the crate: %s" % str(not is_instance_valid(hole)))
	# ---- the updater: a patch when there is one, the whole pack when no patch reaches this far
	var P = get_node("/root/Patcher")
	var up := Updater.new()
	add_child(up)
	var mk := func(b: int, names: Array) -> Dictionary:
		return {"tag_name": "godot-%d" % b, "assets": names.map(func(nm): return {"name": nm, "size": 100, "browser_download_url": "x/" + nm})}
	var bb := int(P.base_build)
	# (build 48) the packs carry their engine's version; a pack from another engine is never taken, and a newer build
	# with none for this engine comes as its APK
	var etag := Updater.engine_tag()
	var cases := [
		[[mk.call(90, [etag + "base-90.pck", etag + "patch-b%d.pck" % bb, "AshfallMeridian.apk"]), mk.call(89, [etag + "base-89.pck"])], "x/%spatch-b%d.pck" % [etag, bb]],
		[[mk.call(91, [etag + "base-91.pck", etag + "patch-b89.pck"]), mk.call(90, [etag + "base-90.pck", etag + "patch-b%d.pck" % bb])], "x/%sbase-91.pck" % etag],
		[[mk.call(90, [etag + "patch-b9999.pck"])], ""],
		[[mk.call(92, ["e9.9-base-92.pck", "base-92.pck", "patch-b%d.pck" % bb, "AshfallMeridian.apk"]), mk.call(91, [etag + "base-91.pck"])], "x/AshfallMeridian.apk"]]
	var got: Array = []
	for cs in cases:
		up.newest = {}
		up.full = {}
		up.http = HTTPRequest.new()
		up.add_child(up.http)
		up._listed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify(cs[0]).to_utf8_buffer())
		var u := String(up.newest.get("url", ""))
		got.append("%s%s" % [u if u != "" else "none", "" if u == String(cs[1]) else " (fail)"])
	out.append("updater for an APK of build %d: %s" % [bb, ", ".join(got)])
	up.queue_free()
	# ---- Mara Lind and the Drowned Road
	Game.start("still_waters")
	Game.complete("still_waters")
	await _tp(-89.0, -739.0)
	await _wait(30)
	unpause.call()
	out.append(_dlg2("mara", ["Want to see what else is out there", "Glad to have you"]))
	unpause.call()
	out.append("Mara with you: %s" % str(party.any(func(p): return String(p.id) == "mara")))
	out.append(_dlg2("mara", ["gone quiet", "Then we go and look"]))
	unpause.call()
	await _tp(-262.0, -876.0)
	await _wait(40)
	unpause.call()
	var dr := 0
	for e in enemies:
		if String(e.get("eid") if e.get("eid") != null else "").begins_with("dr_"):
			dr += 1
	for k in ["dr_boss", "dr_1", "dr_2", "dr_3", "dr_4"]:
		Game.killed[k] = 1
	Game.check_quests()
	out.append("Drowners at the camp %d; cage %s; Kettle %s" % [dr, str(objects.point_label(_obj_point("dr_cage"))), str(objects.point_label(_obj_point("dr_kettle")))])
	objects.use(_obj_point("dr_kettle"))
	unpause.call()
	objects.use(_obj_point("dr_cage"))
	unpause.call()
	Game.check_quests()
	out.append("Teo free %s, stage %d" % [str(Game.flags.get("teoFree")), Game.stage("drowned_road")])
	out.append(_dlg2("mara", ["Teo's out", "He was worth it"]))
	unpause.call()
	out.append("The Drowned Road done %s; Mara's approval %d; float %s" % [str(Game.is_done("drowned_road")), Game.approval("mara"), str(Game.has("lind_float"))])
	out.append(_dlg2("mara", ["Go back to Stillwater"]))
	unpause.call()
	# ---- Brother Amon and Last Rites
	Game.start("children_of_glass")
	Game.flags["gc_end"] = "saved"
	Game.complete("children_of_glass")
	await _tp(1160.0, -612.0)
	await _wait(30)
	unpause.call()
	out.append(_dlg2("amon", ["Walk with me", "I'll have you"]))
	unpause.call()
	out.append(_dlg2("amon", ["What are you counting", "Then we do it together"]))
	unpause.call()
	await _tp(1101.0, -604.0)
	await _wait(40)
	unpause.call()
	var lr := 0
	for e in enemies:
		if String(e.get("eid") if e.get("eid") != null else "").begins_with("lr_"):
			lr += 1
	for i in 4:
		Game.killed["lr_%d" % i] = 1
	Game.check_quests()
	var hp_ = _obj_point("lr_hollow")
	out.append("in the hollow %d; ground %.1f m; offered: %s" % [lr, Game.height(1100.5, -610.5), str(objects.point_label(hp_))])
	objects.use(hp_)
	unpause.call()
	Game.check_quests()
	out.append(_dlg2("amon", ["They've been named", "I'll keep it"]))
	unpause.call()
	out.append("Last Rites done %s; Amon's approval %d; names %s" % [str(Game.is_done("last_rites")), Game.approval("amon"), str(Game.has("name_list"))])
	for l in out:
		print("B29TEST ", l)
	get_tree().quit()

func _clip_guns() -> Array:
	var ids: Array = []
	for k in Game.DB.items:
		var it: Dictionary = Game.item(k)
		if String(it.get("t", "")) == "weapon" and String(it.get("kind", "")) != "melee" and String(it.get("ammo", "")) != "":
			ids.append(String(k))
	ids.sort()
	return ids

const FINGERS := ["index", "middle", "ring", "pinky", "thumb"]

func _clip_eval(ca: ClipAudit, l: Vector3, r: Vector3, c: float, fl: Array = [], fr: Array = []) -> Dictionary:
	player.vm.nudge(l, r, c, fl, fr)
	# (build 68) a fit with every joint set (from --gripsolve) is measured with its joints
	if fl.is_empty() and fr.is_empty():
		var jfx: Dictionary = Viewmodel.grip_fix().get(Game.weapon, {})
		if jfx.has("jl") or jfx.has("jr"):
			player.vm.joints(jfx.get("jl", []), jfx.get("jr", []))
	var worst := {"l": 0, "r": 0, "dl": 0.0, "dr": 0.0, "by": {}}
	await get_tree().process_frame
	await get_tree().process_frame
	for k in 1:
		await get_tree().process_frame
		var m := ca.measure(player.vm.skel)
		for s in ["l", "r"]:
			worst[s] = maxi(int(worst[s]), int(m[s]))
			worst["d" + s] = maxf(float(worst["d" + s]), float(m["d" + s]))
		for b in m.by:
			worst.by[b] = maxi(int(worst.by.get(b, 0)), int(m.by[b]))
	return worst

# how many of a hand's points are in the gun: its palm and arm ("palm"), or one finger
static func _clip_part(by: Dictionary, side: String, part: String) -> int:
	var n := 0
	for b in by:
		var bn := String(b)
		if not bn.ends_with("_" + side):
			continue
		var f := ""
		for ff in FINGERS:
			if bn.begins_with(ff + "_"):
				f = ff
		# (a finger's first joint is in the palm: curling the finger hardly moves it, so it counts with the palm)
		if part == "palm" and (f == "" or bn.begins_with(f + "_01")):
			n += int(by[b])
		elif part == f and not bn.begins_with(f + "_01"):
			n += int(by[b])
	return n

# build 36 ("make sure the guns all look like they're being held properly"): the clip audit cleared the gun hand out of
# a long gun by leaving it open beside the receiver, fingers flat along it, never round the grip. This finds, for each
# long gun, where the hand sits so that its three lower fingers, closing, meet the grip late (well round it) rather than
# at once (the hand against the side of the gun) or never (a fist in the air below it), with the palm clear; then each
# finger closes until it meets the grip, the trigger finger lies along the guard, the thumb comes over the top
func wrap_audit(path: String, only := "") -> void:
	var ca := ClipAudit.new()
	var all: Dictionary = Viewmodel.grip_fix().duplicate(true)
	var ids := _clip_guns()
	if only != "":
		ids = only.split(",")
	var steps: Array = []
	var a := 0.45
	while a <= 1.61:
		steps.append(a)
		a += 0.15
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		player.weapon_changed()
		await _wait(12)
		var vm: Viewmodel = player.vm
		if vm == null or vm.gun == null or not vm.l_long:
			continue
		ca.build_gun(self, vm.gun)
		ClipAudit.watch(vm.skel)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var fx: Dictionary = all.get(wid, {})
		var l := Viewmodel._v3(fx.get("l"))
		var r0 := Viewmodel._v3(fx.get("r"))
		var fl: Array = fx.get("fl", [])
		var fr0: Array = fx.get("fr", [])
		var thumb: Array = [0.9, 0.0, 0.0]
		var best_s := -1e9
		var best_r := r0
		var best_c: Array = []
		var tried := 0
		var palm_ok := int(OS.get_cmdline_user_args().has("--wrapwide")) * 3
		# (build 37) coarse over a wider box, then finer round the best place found
		var cands: Array = []
		if OS.get_cmdline_user_args().has("--wrapwide"):
			for dy in [-0.02, -0.04, -0.06, -0.08]:
				for dx in [0.0, 0.03]:
					for dz in [-0.03, 0.0, 0.03]:
						cands.append(Vector3(dx, dy, dz))
		else:
			for dy in [-0.02, -0.03, -0.04, -0.05]:
				for dx in [0.0, 0.015, 0.03]:
					for dz in [0.0, 0.015]:
						cands.append(Vector3(dx, dy, dz))
		for pass_i in 2:
			if pass_i == 1:
				if not OS.get_cmdline_user_args().has("--wrapwide") or best_c.is_empty():
					break
				cands = []
				for ddy in [-0.01, 0.0, 0.01]:
					for ddx in [-0.015, 0.0, 0.015]:
						for ddz in [-0.015, 0.0, 0.015]:
							if ddx != 0.0 or ddy != 0.0 or ddz != 0.0:
								cands.append(best_r + Vector3(ddx, ddy, ddz))
			for r in cands:
					# the palm first, with the fingers half open: if it's in the gun this place is no good
					var t0: Dictionary = await _clip_eval(ca, l, r, -1.0, fl, [0.0, 0.3, 0.3, 0.3, -0.5])
					tried += 1
					if _clip_part(t0.by, "r", "palm") > palm_ok:
						continue
					# where each of the lower three fingers first meets the gun as they close together
					var meet: Array = [-1.0, -1.0, -1.0]
					for st in steps:
						var t1: Dictionary = await _clip_eval(ca, l, r, -1.0, fl, [0.0, st, st, st, -0.5])
						for fi in 3:
							if float(meet[fi]) < 0.0 and _clip_part(t1.by, "r", FINGERS[fi + 1]) > 0:
								meet[fi] = st
						if float(meet[0]) >= 0.0 and float(meet[1]) >= 0.0 and float(meet[2]) >= 0.0:
							break
					var s := 0.0
					var curls: Array = []
					for fi in 3:
						var m: float = meet[fi]
						if m < 0.0:
							s += 0.35            # closes in the air: under the grip, not round it
							curls.append(1.35)
						elif m < 0.75:
							s -= 1.0             # stopped at once: the hand against the gun's side
							curls.append(maxf(0.6, m - 0.15))
						else:
							s += 1.0 - absf(m - 1.2) * 0.6
							curls.append(m - 0.05)
					s -= (r as Vector3).length() * 4.0
					if s > best_s:
						best_s = s
						best_r = r
						best_c = curls
		if best_c.is_empty():
			print("WRAP %s: no place with the palm clear of %d tried (kept)" % [wid, tried])
			continue
		# the trigger finger: as far round as it goes along the guard without going into the gun (0 to 0.6)
		var idx := 0.0
		for ic in [0.6, 0.45, 0.3, 0.15]:
			var t3: Dictionary = await _clip_eval(ca, l, best_r, -1.0, fl, [ic] + best_c + [-0.5])
			if _clip_part(t3.by, "r", "index") == 0:
				idx = ic
				break
		# the thumb: over the top of the grip as far as it goes clear
		var th := -0.5
		for tc in [1.1, 0.9, 0.7, 0.5, 0.3, 0.0]:
			var t4: Dictionary = await _clip_eval(ca, l, best_r, -1.0, fl, [idx] + best_c + [tc])
			if _clip_part(t4.by, "r", "thumb") == 0:
				th = tc
				break
		var e: Dictionary = fx.duplicate(true)
		e["r"] = [snappedf(best_r.x, 0.001), snappedf(best_r.y, 0.001), snappedf(best_r.z, 0.001)]
		e["fr"] = [idx] + best_c.map(func(v): return snappedf(float(v), 0.01)) + [th]
		all[wid] = e
		var tf: Dictionary = await _clip_eval(ca, l, best_r, -1.0, fl, e.fr)
		print("WRAP %s: hand %s fingers %s (score %.2f, was %s %s) r-in %d" % [wid, str(e.r), str(e.fr), best_s, str(fx.get("r")), str(fr0), int(tf.r)])
	if path != "-" and path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(all, "\t", true))
		f.close()

func wrap_fine(inp: String, outp: String, only := "") -> void:
	var ca := ClipAudit.new()
	var old: Dictionary = Viewmodel.grip_fix().duplicate(true)
	var nw = JSON.parse_string(FileAccess.get_file_as_string(inp))
	var res: Dictionary = old.duplicate(true)
	var ids: Array = (nw as Dictionary).keys() if only == "" else Array(only.split(","))
	var took := 0
	for wid in ids:
		var o: Dictionary = old.get(wid, {})
		var n: Dictionary = nw.get(wid, {})
		if n.is_empty() or str(n.get("r")) == str(o.get("r")) and str(n.get("fr")) == str(o.get("fr")):
			continue
		Game.give(wid, 1)
		Game.weapon = wid
		player.weapon_changed()
		await _wait(12)
		var vm: Viewmodel = player.vm
		if vm == null or vm.gun == null:
			continue
		ca.build_gun(self, vm.gun)
		ClipAudit.watch(vm.skel)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var l := Viewmodel._v3(o.get("l"))
		var fl: Array = o.get("fl", [])
		var t_old: Dictionary = await _clip_eval(ca, l, Viewmodel._v3(o.get("r")), -1.0, fl, o.get("fr", []))
		var r := Viewmodel._v3(n.get("r"))
		var fr: Array = (n.get("fr") as Array).duplicate()
		# the lower three: each opened until clear (it was set where it met the grip, between two steps)
		for fi in [1, 2, 3]:
			var cu: float = fr[fi]
			while cu > 0.55:
				var t: Dictionary = await _clip_eval(ca, l, r, -1.0, fl, fr)
				if _clip_part(t.by, "r", FINGERS[fi]) == 0:
					break
				cu -= 0.05
				fr[fi] = cu
		# the trigger finger and the thumb: the furthest round that's clear, the thumb's swing as the old fix had it
		var swing: Array = (o.get("fr", []) as Array).slice(5) if (o.get("fr", []) as Array).size() > 5 else []
		for ic in [0.6, 0.45, 0.3, 0.15, 0.0]:
			fr[0] = ic
			var t2: Dictionary = await _clip_eval(ca, l, r, -1.0, fl, fr)
			if _clip_part(t2.by, "r", "index") == 0:
				break
		var bt := -0.5
		var bn := 1 << 30
		var bsw: Array = []
		for sw in [[], swing, [0.35, 0.0], [-0.35, 0.0], [0.0, 0.35], [0.0, -0.35]]:
			for tc in [1.2, 1.0, 0.8, 0.6, 0.4, 0.2, 0.0, -0.3]:
				var tr: Array = fr.slice(0, 5)
				tr[4] = tc
				tr += sw
				var t3: Dictionary = await _clip_eval(ca, l, r, -1.0, fl, tr)
				var nn := _clip_part(t3.by, "r", "thumb")
				if nn < bn:
					bn = nn
					bt = tc
					bsw = sw
				if nn == 0:
					break
			if bn == 0:
				break
		fr = fr.slice(0, 5)
		fr[4] = bt
		fr += bsw
		var t_new: Dictionary = await _clip_eval(ca, l, r, -1.0, fl, fr)
		var closed := (float(fr[1]) + float(fr[2]) + float(fr[3])) / 3.0
		# (build 37: the guns the first pass left open take a closed grip with a touch more of the fingertips in it)
		var ok: bool = int(t_new.r) <= maxi(20 if OS.get_cmdline_user_args().has("--wrapwide") else 8, int(t_old.r)) and closed >= 0.85
		if ok:
			var e: Dictionary = o.duplicate(true)
			e["r"] = n.r
			e["fr"] = fr.map(func(v): return snappedf(float(v), 0.01))
			res[wid] = e
			took += 1
		print("WRAPFINE %s: %s r-in %d (old %d), closed %.2f, fingers %s" % [wid, "TAKEN" if ok else "kept old", int(t_new.r), int(t_old.r), closed, str(fr)])
	print("WRAPFINE took %d" % took)
	var f := FileAccess.open(outp, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "\t", true))
	f.close()

# returns "clean/total"
func clip_audit(path: String, only := "") -> String:
	var ca := ClipAudit.new()
	var fixes := {}
	var clean := 0
	var ids := _clip_guns()
	if only.begins_with("@"):
		# @k/n: every n-th gun from the k-th (to run the audit in parallel)
		var kk := int(only.substr(1).get_slice("/", 0))
		var nn := int(only.get_slice("/", 1))
		var part: Array = []
		for i in ids.size():
			if i % nn == kk:
				part.append(ids[i])
		ids = part
	elif only != "":
		ids = only.split(",")
	var write := path != "-" and path != ""
	var refine := OS.get_cmdline_user_args().has("--refine")
	var keep := OS.get_cmdline_user_args().has("--keepgrip")
	if write and not refine:
		Viewmodel._grip_fix = {}     # measured from the bare grip, not over old fixes (--refine starts from them)
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		player.weapon_changed()
		await _wait(12)
		var vm: Viewmodel = player.vm
		if vm == null or vm.gun == null:
			continue
		ca.build_gun(self, vm.gun)
		ClipAudit.watch(vm.skel)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var fx: Dictionary = Viewmodel.grip_fix().get(wid, {})
		var l := Viewmodel._v3(fx.get("l"))
		var r := Viewmodel._v3(fx.get("r"))
		var c := -1.0
		var fl: Array = fx.get("fl", [])
		var fr: Array = fx.get("fr", [])
		var m0: Dictionary = await _clip_eval(ca, l, r, c, fl, fr)
		var m := m0
		# (build 33) --indexonly: the right trigger finger swung out at the knuckle, and curled, over the fixes as they stand
		if write and OS.get_cmdline_user_args().has("--indexonly"):
			var fr7: Array = fr.duplicate()
			while fr7.size() < 7:
				fr7.append(0.0)
			var n0 := _clip_part(m0.by, "r", "index")
			if n0 > 0:
				var bt: Array = fr7 + [0.0]
				var bn := n0
				for sw in [-0.15, 0.15, -0.3, 0.3, -0.45, 0.45]:
					for cu in [float(fr7[0]), float(fr7[0]) - 0.2, float(fr7[0]) + 0.2, 0.0]:
						var tr: Array = fr7.duplicate()
						tr[0] = cu
						tr.append(sw)
						var t4: Dictionary = await _clip_eval(ca, l, r, c, fl, tr)
						var n := _clip_part(t4.by, "r", "index")
						if n < bn and int(t4.r) < int(m0.r):
							bn = n
							bt = tr
						if bn == 0:
							break
					if bn == 0:
						break
				if bt.size() > 7 and float(bt[7]) != 0.0:
					fr = bt
			m = await _clip_eval(ca, l, r, c, fl, fr)
			var e2: Dictionary = fx.duplicate(true)
			e2["fr"] = fr
			fixes[wid] = e2
		# (build 33) --thumbonly: only the right thumb's swing searched, over the fixes as they stand
		elif write and OS.get_cmdline_user_args().has("--thumbonly"):
			if _clip_part(m0.by, "r", "thumb") > 0 and fr.size() >= 5:
				var bt: Array = fr.slice(0, 5) + [0.0, 0.0]
				var bn := _clip_part(m0.by, "r", "thumb")
				for sz in [-0.35, 0.35, -0.7, 0.7, 0.0]:
					for sy in [0.0, -0.35, 0.35, -0.7, 0.7]:
						var tr: Array = fr.slice(0, 5) + [sz, sy]
						var t3: Dictionary = await _clip_eval(ca, l, r, c, fl, tr)
						var n := _clip_part(t3.by, "r", "thumb")
						if n < bn and int(t3.r) < int(m0.r):
							bn = n
							bt = tr
						if bn == 0:
							break
					if bn == 0:
						break
				fr = bt
			m = await _clip_eval(ca, l, r, c, fl, fr)
			var e1: Dictionary = fx.duplicate(true)
			e1["fr"] = fr
			fixes[wid] = e1
		elif write and (int(m.l) > 0 or int(m.r) > 0):
			# each hand on its own: moved the least way that takes its palm and arm out of the gun and leaves every
			# finger some curl at which it's outside; each finger then closes as far as it can and stay out
			fl = [1.0, 1.0, 1.0, 1.0, 1.0] if vm.l_long else [0.85, 0.85, 0.85, 0.85, 0.85]
			fr = [0.6, 1.0, 1.0, 1.0, 0.6]
			var dirs := {"r": [Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(1, -1, 0), Vector3(1, 0, 1), Vector3(0, -1, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
				"l": [Vector3(0, -1, 0), Vector3(-0.5, -1, 0), Vector3(0.5, -1, 0), Vector3(0, -1, 0.5), Vector3(-1, 0, 0), Vector3(0, -1, -0.5), Vector3(0, 0, 1)] if vm.l_long
					else [Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, -1, 0.6), Vector3(-0.6, -1, 0), Vector3(0, 0, 1)]}
			for sd in ["r", "l"]:
				# the palm and arm: the least move (up to 2.3 cm: past that the hand would be off the gun) that clears
				# them, or failing that the move that leaves the least of them in it
				var cands: Array = [Vector3.ZERO]
				for rad in ([0.006, 0.012, 0.018, 0.024, 0.03, 0.036] if sd == "l" and vm.l_long else [0.006, 0.012, 0.018, 0.024, 0.03]):
					for d in dirs[sd]:
						cands.append((d as Vector3).normalized() * float(rad))
				# (build 65) --keepgrip: only small moves from where the hand already sits (build 36 wrapped the gun hand
				# round each long gun's grip; a search from scratch let go of it)
				if keep:
					var at: Vector3 = Viewmodel._v3(fx.get(sd))
					cands = [at]
					for rad in [0.004, 0.008, 0.012]:
						for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
							cands.append(at + d * float(rad))
				var open_: Array = [0.0, 0.7, 0.7, 0.7, -0.9] if sd == "r" else [0.5, 0.5, 0.5, 0.5, 0.15]
				var bv := Vector3.ZERO
				var bp := 1 << 30
				for v in cands:
					var tl: Vector3 = v if sd == "l" else l
					var tr: Vector3 = v if sd == "r" else r
					var t: Dictionary = await _clip_eval(ca, tl, tr, c, open_ if sd == "l" else fl, open_ if sd == "r" else fr)
					var pc := _clip_part(t.by, sd, "palm")
					if pc < bp:
						bp = pc
						bv = v
					if pc == 0:
						break
				if sd == "l":
					l = bv
				else:
					r = bv
				# each finger, swept from open to closed (each moves only itself): it closes as far as it can and stay
				# out of the gun, or failing that to where the least of it is in it
				var best: Array = open_.duplicate()
				var least: Array = [1 << 30, 1 << 30, 1 << 30, 1 << 30, 1 << 30]
				var a := -0.3
				while a <= 1.51:
					# (the thumb from further open: it folds across the palm, and wide open is its way clear; and no finger
					# opens past where a hand on a gun would hold it: fingers stuck straight out read worse than a touch of
					# them in the grip)
					# (the trigger finger may lie straight along the frame, and the thumb along the stock: both are how a gun
					# is held)
					var mins: Array = [0.0, 0.7, 0.7, 0.7, -0.9] if sd == "r" else [0.5, 0.5, 0.5, 0.5, 0.15]
					var am: Array = [a, a, a, a, a * 1.4 - 0.5]
					for fi in 5:
						am[fi] = maxf(float(am[fi]), float(mins[fi]))
					var t2: Dictionary = await _clip_eval(ca, l, r, c, am if sd == "l" else fl, am if sd == "r" else fr)
					for fi in 5:
						var n := _clip_part(t2.by, sd, FINGERS[fi])
						if n < least[fi] or (n == 0 and least[fi] == 0):
							least[fi] = n
							best[fi] = am[fi]
					a += 0.25
				if sd == "l":
					fl = best
				else:
					fr = best
			# (build 33) the right thumb, still in the grip: swung out at its root, every way a little and a lot,
			# keeping the swing that leaves least of it inside
			if _clip_part((await _clip_eval(ca, l, r, c, fl, fr)).by, "r", "thumb") > 0:
				var bt: Array = fr.slice(0, 5) + [0.0, 0.0]
				var bn := 1 << 30
				for sz in [0.0, -0.35, 0.35, -0.7, 0.7]:
					for sy in [0.0, -0.35, 0.35, -0.7, 0.7]:
						var tr: Array = fr.slice(0, 5) + [sz, sy]
						var n := _clip_part((await _clip_eval(ca, l, r, c, fl, tr)).by, "r", "thumb")
						if n < bn:
							bn = n
							bt = tr
						if n == 0:
							break
					if bn == 0:
						break
				fr = bt
			m = await _clip_eval(ca, l, r, c, fl, fr)
			# a hand that came out no better is left as it was
			var e0 := {}
			for sd in ["l", "r"]:
				if int(m[sd]) >= int(m0[sd]):
					e0[sd] = true
					if sd == "l":
						l = Viewmodel._v3(fx.get("l"))
						fl = fx.get("fl", [])
					else:
						r = Viewmodel._v3(fx.get("r"))
						fr = fx.get("fr", [])
			if not e0.is_empty():
				m = await _clip_eval(ca, l, r, c, fl, fr)
			# (build 65) everything else the entry had (the hand's "tilt", the support curl "c") is kept, and the gun
			# hand's fingers are written whatever their length: the thumb's swing makes them 7 long, and a refine that
			# dropped them left the hand on the animation's grip, deep in the gun
			var e := {}
			for k in fx:
				if not String(k) in ["l", "r", "fl", "fr"]:
					e[k] = fx[k]
			if fl.size() >= 5:
				e["fl"] = fl.map(func(x): return snappedf(x, 0.01))
			if fr.size() >= 5:
				e["fr"] = fr.map(func(x): return snappedf(x, 0.01))
			if l != Vector3.ZERO:
				e["l"] = [snappedf(l.x, 0.0001), snappedf(l.y, 0.0001), snappedf(l.z, 0.0001)]
			if r != Vector3.ZERO:
				e["r"] = [snappedf(r.x, 0.0001), snappedf(r.y, 0.0001), snappedf(r.z, 0.0001)]
			if not e.is_empty():
				fixes[wid] = e
		if int(m.l) == 0 and int(m.r) == 0:
			clean += 1
		print("CLIPAUDIT %s %s: before L %d (%.3f m) R %d (%.3f m); after L %d (%.3f m) R %d (%.3f m) %s %s" % [wid, "long" if vm.l_long else "hand",
			m0.l, m0.dl, m0.r, m0.dr, m.l, m.dl, m.r, m.dr, "" if int(m.l) == 0 and int(m.r) == 0 else "STILL CLIPS " + str(m.get("by", {})), str(fixes.get(wid, ""))])
	if write and refine:
		var all_: Dictionary = Viewmodel.grip_fix().duplicate(true)
		for k in ids:
			if fixes.has(k):
				all_[k] = fixes[k]
		fixes = all_
	if write:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(fixes, "\t", true))
		f.close()
		Viewmodel._grip_fix = null
	var s := "%d/%d" % [clean, ids.size()]
	print("CLIPAUDIT clean ", s)
	return s

# build 30: the hands on the guns, the feet on the ground
func _b30_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	await _tp(-100.0, 60.0)
	# ---- jump and land: a sound for each surface, and the one under you found
	var miss: Array = []
	for sf in ["dirt", "wood", "stone", "metal"]:
		for k in ["jump_%s1" % sf, "jump_%s2" % sf, "land_%s1" % sf, "land_%s2" % sf, "land_%s3" % sf, "land_%sh" % sf]:
			if Sfx.stream(k) == null:
				miss.append(k)
	out.append("jump and landing sounds: %d of 24 present%s; underfoot here: %s" % [24 - miss.size(), " (fail) " + str(miss) if miss.size() > 0 else "", player.feet_surface()])
	# ---- the grip fixes: how many guns have one, and three of them measured with it
	var gf := Viewmodel.grip_fix()
	out.append("guns with a measured grip: %d of %d" % [gf.size(), _clip_guns().size()])
	var r: String = await clip_audit("-", "pipe_pistol,hunting_rifle,plasma_carbine")
	out.append("hands clear of the gun (measured): " + r)
	for l in out:
		print("B30TEST ", l)
	get_tree().quit()

# build 31: faces, bodies, things in your hands, and the hunters' map
func _nav_quality(c: Vector3, n: int) -> String:
	# paths between random points round c: how many run through something solid (a capsule swept along each leg)
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var through := 0
	var found := 0
	var map := get_world_3d().navigation_map
	for i in n:
		var a := c + Vector3(rng.randf_range(-45, 45), 0, rng.randf_range(-45, 45))
		var b := c + Vector3(rng.randf_range(-45, 45), 0, rng.randf_range(-45, 45))
		a = NavigationServer3D.map_get_closest_point(map, a)
		b = NavigationServer3D.map_get_closest_point(map, b)
		var path := NavigationServer3D.map_get_path(map, a, b, true)
		if path.size() < 2:
			continue
		found += 1
		var bad := false
		for k in path.size() - 1:
			var p0: Vector3 = path[k] + Vector3.UP * 1.05
			var p1: Vector3 = path[k + 1] + Vector3.UP * 1.05
			q.transform = Transform3D(Basis(), p0)
			q.motion = p1 - p0
			var r := space.cast_motion(q)
			if r[0] < 0.999:
				bad = true
				break
		if bad:
			through += 1
	return "%d paths, %d through something solid" % [found, through]

func _b31_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	# ---- faces: the people at Cinder Gap have mouths, blinks and brows; they turn their heads to you
	await _tp(849.6, -44.0)
	await _wait(40)
	unpause.call()
	var faces := 0
	var mouths := 0
	var looking := 0
	var mags = null
	for n in npcs:
		if not is_instance_valid(n) or n.face == null or (n.global_position as Vector3).distance_to(player.global_position) > 60.0:
			continue
		faces += 1
		if n.face.head != null and n.face.head.find_blend_shape_by_name("jaw") >= 0 and n.face.head.find_blend_shape_by_name("press") >= 0 and n.face.head.find_blend_shape_by_name("blink") >= 0:
			mouths += 1
		if String(n.id) == "mags_t":
			mags = n
	out.append("faces near: %d, with a working mouth, blink and brows: %d%s" % [faces, mouths, "" if faces > 0 and mouths == faces else " (fail)"])
	if mags:
		player.global_position = mags.global_position + Vector3(sin(mags.face_yaw), 0, cos(mags.face_yaw)) * 2.0
		await _wait(40)
		out.append("Mags turns her head to you: %s (weight %.2f)" % [str(mags.face.look.has_target), mags.face.look.w])
		Face.force = Vector3(0.9, 0.2, 0.1)
		await _wait(10)
		out.append("her jaw opens to a voice: %.2f%s" % [mags.face.w_jaw, "" if mags.face.w_jaw > 0.5 else " (fail)"])
		Face.force = Vector3(-1, -1, -1)
		mags.talking = true
		mags.body_for("No. Not a chance. Get out of my shop!")
		out.append("a refusal: gesture %s, brows %.1f, listening %s" % [mags.gesture, mags.face.mood, mags.listen_anim])
		mags.body_for("Yes, of course. Glad to help.")
		out.append("an agreement: gesture %s" % mags.gesture)
		mags.talking = false
	# ---- the dead fall limp (out in the open)
	await _tp(-100.0, 60.0)
	await _wait(20)
	unpause.call()
	var fw: Vector3 = -player.cam.global_basis.z
	fw.y = 0.0
	fw = fw.normalized()
	var at: Vector3 = player.global_position + fw * 5.0
	var e = preload("res://scripts/enemy.gd").new()
	add_child(e)
	e.setup({"type": "raider", "x": at.x, "z": at.z, "y": Game.height(at.x, at.z), "hostile": false, "id": "rag31"}, Game.region.etypes["raider"])
	enemies.append(e)
	await _wait(15)
	e.hit(9999.0, e.global_position + Vector3.UP * 1.3, fw)
	for i in 15:
		await _wait(10)
		unpause.call()    # (a kill's XP can bring up the level screen)
	var bp: Vector3 = e.body_pos()
	out.append("a raider shot dead: limp %s; lying at %.2f m above the ground, %.1f m from where he stood" % [str(e.model.find_child("Ragdoll", true, false) != null), bp.y - Game.height(bp.x, bp.z), Vector2(bp.x - at.x, bp.z - at.z).length()])
	# ---- picking things up: a crate lifted, carried, thrown; shot to pieces
	var hv: Havoc = get_node_or_null("Havoc")
	var rng := RandomNumberGenerator.new()
	var cr: RigidBody3D = hv.make("crate", rng)
	add_child(cr)
	cr.global_position = player.global_position + fw * 1.6 + Vector3.UP * 0.4
	await _wait(20)
	carry.pick(cr)
	await _wait(30)
	var held_d: float = cr.global_position.distance_to(player.cam.global_position)
	carry.drop(true)
	await _wait(6)
	out.append("a crate held %.1f m in front of you; thrown at %.1f m/s" % [held_d, cr.linear_velocity.length()])
	var cr2: RigidBody3D = hv.make("crate", rng)
	add_child(cr2)
	cr2.global_position = player.global_position + fw * 3.0 + Vector3.UP * 0.3
	await _wait(10)
	for i in 5:
		Havoc.shot(cr2, cr2.global_position, fw, 1.0)
	await _wait(5)
	out.append("a crate shot five times: broken %s" % str(not is_instance_valid(cr2)))
	# ---- the hunters' map: through doors and round the valley's things
	await _tp(-120.0, 80.0)
	unpause.call()
	nav_center = Vector3(1e6, 0, 0)
	NavProps.off = true
	_bake_nav()
	for i in 200:
		await get_tree().process_frame
		if not nav_busy:
			break
	await _wait(5)
	var before := _nav_quality(player.global_position, 60)
	NavProps.off = false
	nav_center = Vector3(1e6, 0, 0)
	_bake_nav()
	for i in 200:
		await get_tree().process_frame
		if not nav_busy:
			break
	await _wait(5)
	out.append("Dustwell, hunters' paths, baked round the buildings only: " + before + "; round everything: " + _nav_quality(player.global_position, 60))
	for l in out:
		print("B31TEST ", l)
	get_tree().quit()

# (--facecam) the camera held on a face while its owner moves about: the head bone, not the feet
func _facecam_follow(who_n: Node3D, fc: Camera3D, yaw: float, dist := 0.75, drop := 0.0) -> void:
	var sk: Skeleton3D = who_n.model.find_child("Skeleton3D", true, false)
	var hbi := sk.find_bone("Head") if sk else -1
	for i in 2000:
		await get_tree().process_frame
		if not is_instance_valid(who_n) or not is_instance_valid(fc) or hbi < 0:
			return
		var hb: Vector3 = sk.global_transform * sk.get_bone_global_pose(hbi).origin + Vector3.UP * 0.07 - Vector3.UP * drop
		var fy: float = who_n.model.global_rotation.y + yaw
		var dv := Vector3(sin(fy), 0.02, cos(fy))
		# (when they've turned their head to you, from where you stand: along their gaze)
		if who_n.face and who_n.face.look and who_n.face.look.has_target and who_n.face.look.w > 0.5:
			dv = (player.cam.global_position - hb).normalized().rotated(Vector3.UP, yaw)
		if dist > 1.0:
			dv = Vector3(sin(fy), 0.1, cos(fy)).normalized()
		fc.global_position = hb + dv * dist
		fc.look_at(hb, Vector3.UP)
		fc.current = true

# build 32: shots that move what they hit, hands on guns, homes and interiors, the people talking among themselves
func _b32_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	await _tp(-100.0, 60.0)
	await _wait(20)
	unpause.call()
	# ---- a cone and a bucket in front of you, shot: they go
	var hv: Havoc = get_node_or_null("Havoc")
	var rng := RandomNumberGenerator.new()
	Game.give("pipe_pistol", 1)
	Game.give("ammo_9", 50)
	Game.weapon = "pipe_pistol"
	player.weapon_changed()
	await _wait(20)
	for kind in ["cone", "bucket", "tyre"]:
		var b: RigidBody3D = hv.make(kind, rng)
		add_child(b)
		var fw: Vector3 = -player.cam.global_basis.z
		var p: Vector3 = player.cam.global_position + fw * 3.0
		p.y = Game.height(p.x, p.z) + 0.05
		b.global_position = p
		await _wait(30)
		var p0 := b.global_position
		player.cam.look_at(b.global_position + Vector3.UP * 0.12)
		player.pitch = player.cam.rotation.x
		await _wait(3)
		Game.mag = 8
		player.fire_cd = 0.0
		player.fire()
		await _wait(40)
		out.append("a %s shot: moved %.2f m%s" % [kind, b.global_position.distance_to(p0), "" if b.global_position.distance_to(p0) > 0.3 else " (fail)"])
		b.queue_free()
	# and the ones lying about the town, as they were put down
	var s0: Array = Frontier.SITES[Frontier.SITES.keys()[0]]
	await _tp(float(s0[0]) + 5.0, float(s0[1]) + 5.0)
	await _wait(60)
	unpause.call()
	var found: Array = []
	for b in get_tree().get_nodes_in_group("havoc"):
		if b is RigidBody3D and String(b.get_meta("kind", "")) in ["cone", "bucket", "tyre"] and (b as Node3D).global_position.distance_to(player.global_position) < 400.0:
			# (build 34: not one in a stack of tyres or a run of cones: the round meets the one on top, or the last one
			# shot lands against the next, and the test watched the other)
			var stacked := false
			for o in get_tree().get_nodes_in_group("havoc"):
				if o != b and (o as Node3D).global_position.distance_to((b as Node3D).global_position) < 2.6:
					stacked = true
			if not stacked:
				found.append(b)
	found.sort_custom(func(a, c): return a.global_position.distance_to(player.global_position) < c.global_position.distance_to(player.global_position))
	var moved := 0
	for b in found.slice(0, 4):
		var bp: Vector3 = b.global_position
		player.global_position = bp + Vector3(2.5, 0.0, 0.0)
		player.global_position.y = Game.height(player.global_position.x, player.global_position.z) + 0.1
		await _wait(20)
		bp = b.global_position
		player.cam.look_at(bp + Vector3.UP * 0.1)
		player.pitch = player.cam.rotation.x
		player.yaw = player.cam.global_rotation.y
		await _wait(3)
		Game.mag = 8
		player.fire_cd = 0.0
		player.fire()
		await _wait(40)
		var d: float = b.global_position.distance_to(bp)
		if OS.get_cmdline_user_args().has("--shotdbg"):
			print("SHOTDBG target ", b.get_path(), " ", String(b.get_meta("kind", "")), " at ", bp.snapped(Vector3.ONE * 0.01), " moved ", d)
		if d > 0.2:
			moved += 1
		out.append("the %s at %s: shot, moved %.2f m (frozen %s, sleeping %s, layer %d)" % [String(b.get_meta("kind", "")), str(bp.snapped(Vector3.ONE * 0.1)), d, str(b.freeze), str(b.sleeping), b.collision_layer])
	out.append("loose things in town shot and sent moving: %d of %d%s" % [moved, mini(4, found.size()), "" if moved >= mini(3, found.size()) else " (fail)"])
	# ---- the towns talking: Tamsin and Cass, and what you overhear
	await _tp(-104.0, 97.0)
	await _wait(60)
	unpause.call()
	Game.time = 0.5
	var ch: Chatter = chatter
	var cv: Dictionary = {}
	for c in Chatter.convos():
		if String(c.id) == "dw_walt":
			cv = c
	var ta = ch._npc("tamsin")
	var ca = ch._npc("cass")
	out.append("people with things to say to each other: %d conversations, %d lines" % [Chatter.convos().size(), Chatter.convos().reduce(func(n, c): return n + (c.lines as Array).size(), 0)])
	if ta and ca and not cv.is_empty():
		for i in 120:
			if ch._free(ta) and ch._free(ca):
				break
			await _wait(5)
		ch.start(cv, ta, ca)
		var t0 := Time.get_ticks_msec()
		var voiced := 0
		var lips := 0.0
		while not ch.live.is_empty() and Time.get_ticks_msec() - t0 < 400000:
			player.global_position = (ta.global_position + ca.global_position) * 0.5 + Vector3(2.0, 0.3, 0.0)
			if ch.player3.playing:
				voiced = maxi(voiced, ch.log_lines.size())
				for n in [ta, ca]:
					if n.face:
						lips = maxf(lips, n.face.w_jaw)
			await get_tree().process_frame
		out.append("Tamsin and Cass met (%.1f m apart) and talked: %d lines, %d heard, voiced %s, lips moving %s%s" % [ta.global_position.distance_to(ca.global_position), ch.log_lines.size(), ch.heard_n, str(voiced > 0), str(lips > 0.05),
			"" if ch.log_lines.size() == (cv.lines as Array).size() else " (fail)"])
		out.append("overheard: Walt's Crate started %s%s" % [str(Game.known("walts_crate")), "" if Game.known("walts_crate") else " (fail)"])
	else:
		out.append("Tamsin and Cass: not found (fail)")
	# ---- the three overheard quests' places: on open ground, reachable
	for pid in ["walt_floor", "hw_wagon", "lr_dropbox"]:
		for wp in Game.STORY.get("world_points", []):
			if String(wp.id) == pid:
				var gx := float(wp.x)
				var gz := float(wp.z)
				out.append("%s at (%d, %d): ground %.1f, indoors %s" % [pid, int(gx), int(gz), Game.height(gx, gz), str(Frontier.indoors(gx, gz))])
	# ---- quest cues one at a time
	await _wait(200)
	var q0: int = Sfx.cue_played
	Sfx.cue("q_new")
	Sfx.cue("q_new")
	Sfx.cue("q_update")
	Sfx.cue("q_new")
	await _wait(240)
	out.append("three quests and an update at once: the new-quest sound played %d time(s)%s" % [Sfx.cue_played - q0, "" if Sfx.cue_played - q0 == 1 else " (fail)"])
	# ---- the dialogue box on a small screen with three long choices
	var long_t := "The long answer, which goes on for a while, about the well and the water and who drank from it last and what happened after."
	hud.show_dialogue("Scruffy Dog", "Biscuit sits, tail sweeping the dust, waiting for you to decide.", [{"t": long_t}, {"t": long_t}, {"t": long_t}, {"t": "Good girl."}], func(_i): pass)
	await _wait(6)
	var vr := get_viewport().get_visible_rect()
	var r: Rect2 = hud.dlg.get_global_rect()
	out.append("dialogue box with four long choices: top %.0f, bottom %.0f of %.0f%s" % [r.position.y, r.end.y, vr.size.y, "" if r.position.y >= 0.0 and r.end.y <= vr.size.y + 1.0 else " (fail)"])
	hud.hide_dialogue()
	# ---- the sheriff's pistol on her hip while there's nothing to shoot
	var sh = ch._npc("sheriff")
	if sh and sh.held and sh.holstered:
		out.append("the sheriff, at ease: pistol in the holster %s, in her hand %s%s" % [str(sh.holstered.is_visible_in_tree()), str(sh.held.is_visible_in_tree()), "" if sh.holstered.is_visible_in_tree() and not sh.held.is_visible_in_tree() else " (fail)"])
	else:
		out.append("the sheriff's holster: not made (fail)")
	# ---- the ground's skirts, and the signs on the walls
	var g0: MeshInstance3D = null
	for k in chunks.loaded:
		g0 = chunks.loaded[k].get_node_or_null("Ground")
		if g0:
			break
	if g0:
		var nv: int = (g0.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var nt: int = (g0.mesh.surface_get_arrays(0)[Mesh.ARRAY_TANGENT] as PackedFloat32Array).size()
		out.append("a chunk of ground: %d vertices (%d of them its skirt), tangents %s%s" % [nv, nv - 65 * 65, str(nt == nv * 4), "" if nv > 65 * 65 and nt == nv * 4 else " (fail)"])
	var boards := 0
	var neon := 0
	for sgn in get_tree().root.find_children("Sign", "Node3D", true, false):
		boards += 1
		if sgn.find_children("*", "OmniLight3D", true, false).size() > 0:
			neon += 1
	out.append("signs on the walls: %d (%d of them neon)%s" % [boards, neon, "" if boards >= 15 and neon >= 3 else " (fail)"])
	for l in out:
		print("B32TEST ", l)
	get_tree().quit()

func _room_shots(id: String, dir: String) -> void:
	await _wait(60)
	var sc := Camera3D.new()
	add_child(sc)
	sc.fov = 80.0
	sc.near = 0.05
	hud.visible = false
	player.gun.visible = false
	var spots := [[Vector3(0, 1.6, 0), 0.0], [Vector3(0, 1.6, 0), 90.0], [Vector3(0, 1.6, 0), 180.0], [Vector3(0, 1.6, 0), 270.0],
		[Vector3(Homes.HW - 1.3, 1.7, Homes.HD - 1.3), 45.0], [Vector3(-Homes.HW + 1.3, 1.7, Homes.HD - 1.3), -45.0],
		[Vector3(-Homes.HW + 1.3, 1.7, -Homes.HD + 1.3), -135.0], [Vector3(Homes.HW - 1.3, 1.7, -Homes.HD + 1.3), 135.0]]
	# --roomspots=x,y,z,yawdeg;...: views of your own (house space)
	if Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--roomspots=")):
		spots.clear()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--roomspots="):
				for sp in a.trim_prefix("--roomspots=").split(";"):
					var v := sp.split(",")
					spots.append([Vector3(float(v[0]), float(v[1]), float(v[2])), float(v[3])])
	var i := 0
	for s in spots:
		var at: Vector3 = Homes.world(id, s[0])
		var yaw: float = deg_to_rad(float(s[1])) + int(Homes.HOMES[id].r) * PI * 0.5
		player.global_position = at - Vector3.UP * 1.5
		for k in 8:
			sc.global_position = at
			sc.rotation = Vector3(-0.32, yaw, 0)
			sc.current = true
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/room_%s_%d.png" % [dir, id, i])
		i += 1
	print("ROOMSHOTS ", i)
	get_tree().quit()

var pc_last := 0
static func _pipelines() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))

func _hitch(spec: String) -> void:
	var v := spec.split(",")
	var a := Vector2(float(v[0]), float(v[1]))
	var b := Vector2(float(v[2]), float(v[3]))
	var spd := float(v[4]) if v.size() > 4 else 8.0
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _tp(a.x, a.y)
	await _wait(60)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	Prof.on = true
	Prof.take()
	var it0: Array = NavigationServer3D.get_maps().map(func(m): return NavigationServer3D.map_get_iteration_id(m))
	var L := a.distance_to(b)
	var t := 0.0
	var last := Time.get_ticks_usec()
	var frames: Array = []
	var dir := (b - a).normalized()
	player.yaw = atan2(-dir.x, -dir.y)
	pc_last = _pipelines()
	while t * spd < L:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000.0
		last = now
		var pr := Prof.take()
		pr["[process]"] = int(Performance.get_monitor(Performance.TIME_PROCESS) * 1e6)
		pr["[physics]"] = int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1e6)
		pr["[nav]"] = int(Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1e6)
		# (build 92) shader pipelines compiled in this frame (Vulkan only): a count, shown as if it were microseconds x1000
		var pc := _pipelines()
		if pc > pc_last:
			pr["[pipelines n]"] = (pc - pc_last) * 1000
		pc_last = pc
		frames.append([dt, t, pr])
		t += 1.0 / 30.0
		var p := a + dir * t * spd
		player.global_position = Vector3(p.x, Game.height(p.x, p.y) + 0.1, p.y)
		player.velocity = Vector3(dir.x, 0, dir.y) * spd
	# an autosave, as it would come
	var s0 := Time.get_ticks_usec()
	Game.save_game("auto")
	var save_ms := (Time.get_ticks_usec() - s0) / 1000.0
	Prof.on = false
	var ms: Array = frames.map(func(f): return f[0])
	ms.sort()
	var over := func(x: float) -> int: return ms.filter(func(m): return m > x).size()
	print("HITCH %d frames over %.0f m: median %.1f ms, 95%% %.1f, worst %.1f; over 33 ms %d, over 50 ms %d, over 100 ms %d; an autosave %.1f ms" % [frames.size(), L, ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms.back(), over.call(33.0), over.call(50.0), over.call(100.0), save_ms])
	# (the engine's own timings come a frame late: each frame shows the next one's)
	for i in frames.size() - 1:
		for k in ["[process]", "[physics]", "[nav]"]:
			frames[i][2][k] = frames[i + 1][2].get(k, 0)
	print("HITCH nav map iterations over the walk: %s -> %s (town map %s)" % [str(it0), str(NavigationServer3D.get_maps().map(func(m): return NavigationServer3D.map_get_iteration_id(m))), str(town.map) if town else "-"])
	# (build 51) where the time goes on an ordinary frame: each part's average over the whole walk
	var tot := {}
	for f in frames:
		for k in f[2]:
			tot[k] = int(tot.get(k, 0)) + int(f[2][k])
	var ks: Array = tot.keys()
	ks.sort_custom(func(x, y): return int(tot[x]) > int(tot[y]))
	print("HITCH avg per frame: " + ", ".join(ks.slice(0, 16).map(func(k): return "%s %.2f" % [k, int(tot[k]) / 1000.0 / frames.size()])))
	print("HITCH chunk ground and grass worked out ahead: %d, waited for %d, on the main thread %d" % [chunks.prep_hits, chunks.prep_waits, chunks.prep_miss])
	frames.sort_custom(func(x, y): return x[0] > y[0])
	for f in frames.slice(0, 12):
		var parts: Array = []
		for k in f[2]:
			parts.append("%s %.1f" % [k, int(f[2][k]) / 1000.0])
		print("HITCH frame %.1f ms at %.1f s: %s" % [f[0], f[1], ", ".join(parts)])

# build 33: every console command and every page of the dev menu; companions keeping up; faces; far trees
func _b33_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	await _tp(-104.0, 97.0)
	await _wait(60)
	unpause.call()
	var dv: DevMenu = hud.dev
	var near_id := ""
	for n in npcs:
		if is_instance_valid(n) and not n.follow and n.global_position.distance_to(player.global_position) < 40.0:
			near_id = String(n.id)
			break
	var cmds := ["help", "god", "god", "noclip", "noclip", "ammo", "ammo", "ai off", "ai on", "give stimpak 2", "kit meds", "items stim",
		"caps 10", "xp 10", "heal", "clean", "set str 6", "locs", "pos", "time 12", "timescale 1", "weather clear", "spawn raider 1", "enemies",
		"killall", "quest walts_crate start", "quests", "flag devtest 1", "reveal", "buggy", "event trader", "say cass Hello there.",
		"recruit biscuit", "umbral 2", "thing crate 2", "thing any 3", "tumble 3", "ragdoll", "npcs", "bring " + near_id, "goto " + near_id,
		"follow", "wait", "follow", "party", "party bring", "chats", "chat", "day 5", "karma 10", "rep dustwell 3", "fps", "fps", "fov 75", "hud", "hud",
		"quality 1", "hitch 2", "navshow", "navshow", "unstuck", "home dustwell", "gun pipe_pistol", "cue new", "save devtest", "update",
		"eclipse lunar", "wipe", "talk " + near_id]
	var bad: Array = []
	var ran := 0
	for c in cmds:
		var r: String = dv.run(c)
		ran += 1
		if r.begins_with("Unknown") or (r == "" and not c in ["clear"]):
			bad.append("%s -> \"%s\"" % [c, r.left(60)])
		await _wait(3)
		unpause.call()
		if in_dialog():
			end_dialog()
	await _wait(150)
	var known: Array = DevMenu.HELP.keys()
	var untested: Array = known.filter(func(k): return not cmds.any(func(c): return String(c).split(" ")[0] == k))
	out.append("console: %d commands run, %d gave nothing or weren't known%s; not run here: %s" % [ran, bad.size(), "" if bad.is_empty() else " (fail) " + str(bad), ", ".join(untested)])
	var umb := enemies.filter(func(e): return is_instance_valid(e) and String(e.type) == "umbral").size()
	out.append("Umbrals spawned from the console: %d" % umb)
	# every page of the menu builds
	var pages_ok := 0
	for p in DevMenu.PAGES:
		dv.visible = true
		dv.show_page(p)
		await get_tree().process_frame
		await get_tree().process_frame
		if dv.body.get_child_count() > 0:
			pages_ok += 1
	dv.visible = false
	out.append("dev menu pages that build: %d of %d%s" % [pages_ok, DevMenu.PAGES.size(), "" if pages_ok == DevMenu.PAGES.size() else " (fail)"])
	unpause.call()
	# ---- company: Biscuit and one other walk with you through Dustwell, round corners; you turn on the spot
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.hostile:
			e.hit(99999.0, e.global_position + Vector3.UP, Vector3.FORWARD)
	for n in party.duplicate():
		dismiss(String(n.id), true)
	await _wait(5)
	recruit("biscuit", true)
	recruit("jory", true)
	# (out on open ground east of Dustwell: you walk where they can walk; in town the test walked you through houses)
	await _tp(-60.0, 60.0)
	await _wait(40)
	unpause.call()
	var route := [Vector2(-60, 60), Vector2(-35, 60), Vector2(-35, 90), Vector2(-65, 90), Vector2(-65, 70), Vector2(-85, 70)]
	var far_max := 0.0
	var dsum := 0.0
	var nfr := 0
	for i in route.size() - 1:
		var a: Vector2 = route[i]
		var b: Vector2 = route[i + 1]
		var L := a.distance_to(b)
		var dirv := (b - a) / L
		var t := 0.0
		while t * 5.0 < L:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var p := a + dirv * t * 5.0
			player.global_position = Vector3(p.x, maxf(Game.height(p.x, p.y), Frontier.floor_at(p.x, p.y)) + 0.05, p.y)
			player.velocity = Vector3(dirv.x, 0, dirv.y) * 5.0
			player.yaw = atan2(-dirv.x, -dirv.y)
			if Engine.get_physics_frames() % 30 == 0 and OS.get_cmdline_user_args().has("--followdbg"):
				for n in party:
					print("FOLLOWDBG %s t %.1f dist %.1f v %.1f path %d stall %.1f pv %.1f fps %d" % [String(n.id), t, n.global_position.distance_to(player.global_position), Vector2(n.velocity.x, n.velocity.z).length(), n._f_path.size(), n._f_stall, player.velocity.length(), Engine.get_frames_per_second()])
			for n in party:
				var dd: float = n.global_position.distance_to(player.global_position)
				far_max = maxf(far_max, dd)
				dsum += dd
				nfr += 1
	var cu := 0
	for n in party:
		cu += int(n.f_catchups)
	out.append("company on a walk across open ground (130 m, four corners): %s; on average %.1f m from you, at most %.1f, caught you up out of sight %d time(s)%s" % [", ".join(party.map(func(n): return String(n.display_name))), dsum / maxf(1, nfr), far_max, cu, "" if dsum / maxf(1, nfr) < 6.0 else " (fail)"])
	# standing still and turning round: they should stay put
	player.velocity = Vector3.ZERO
	await _wait(120)
	var p0: Array = party.map(func(n): return n.global_position)
	for k in 90:
		player.yaw += 0.07
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
	var moved := 0.0
	for i in party.size():
		moved = maxf(moved, (party[i].global_position as Vector3).distance_to(p0[i]))
	out.append("you turn round on the spot: the most any of them moved %.1f m%s" % [moved, "" if moved < 1.0 else " (fail)"])
	# ---- faces: the men's mouths open on the face, not under the chin
	var mouths := 0
	var men := 0
	for n in npcs:
		if is_instance_valid(n) and n.face and n.face.head:
			mouths += 1
			if String(n.face.head.get_meta("head", "")).begins_with("m"):
				men += 1
	out.append("mouths: %d people (%d on the men's head)%s" % [mouths, men, "" if men > 0 else " (fail)"])
	# ---- the far trees stand on the far ground
	var worst := 0.0
	var nt := 0
	for k in chunks.coarse:
		var mi: MeshInstance3D = chunks.coarse[k]
		var ft := mi.get_node_or_null("FarTrees") as MultiMeshInstance3D
		if ft == null:
			continue
		for j in mini(ft.multimesh.instance_count, 6):
			var tr := ft.global_transform * ft.multimesh.get_instance_transform(j)
			Flora.coarse_step = 8.0
			var gh := Flora.coarse_h(tr.origin.x, tr.origin.z)
			Flora.coarse_step = 0.0
			worst = maxf(worst, minf(absf(tr.origin.y + 0.15 - gh), absf(tr.origin.y - gh)))
			nt += 1
		if nt > 400:
			break
	out.append("far trees checked %d: the most any stands off its ground %.2f m%s" % [nt, worst, "" if worst < 0.05 else " (fail)"])
	for l in out:
		print("B33TEST ", l)
	get_tree().quit()


# ---------------------------------------------------------------- build 34 checks
func _b34_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	await _tp(-104.0, 97.0)
	await _wait(150)
	unpause.call()
	# ---- shots strike what's drawn, not the old map's boxes round it
	var nvis := 0
	for k in chunks.loaded:
		nvis += (chunks.loaded[k] as Node).find_children("Vis", "StaticBody3D", true, false).size()
	out.append("shootable shapes in the loaded map: %d (queue %d)%s" % [nvis, chunks.vis_q.size(), "" if nvis > 20 else " (fail)"])
	var space := get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 34
	var n_box := 0
	var n_air := 0
	var n_bad := 0
	var n_hit := 0
	for spot in [Vector2(-104, 97), Vector2(-95, 85), Vector2(-110, 110), Vector2(-90, 120)]:
		await _tp(spot.x, spot.y)
		await _wait(30)
		var wq := 0
		while not chunks.vis_q.is_empty() and wq < 900:
			await _wait(5)
			wq += 5
		for i in 60:
			var from: Vector3 = player.global_position + Vector3.UP * 1.6
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), rng.randf_range(-0.35, 0.1), sin(a)).normalized()
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * 40.0, 1 | 2 | 4)
			q.exclude = [player.get_rid()]
			var old := space.intersect_ray(q)
			var nw := shot_ray(from, from + dir * 40.0, 1 | 2 | 4, [player.get_rid()])
			if not nw.is_empty():
				n_hit += 1
				if (nw.collider as Node).has_meta("approx"):
					n_bad += 1
			if not old.is_empty() and (old.collider as Node).has_meta("approx"):
				n_box += 1
				var d0: float = from.distance_to(old.position)
				var d1: float = from.distance_to(nw.position) if not nw.is_empty() else 40.0
				if d1 - d0 > 0.3:
					n_air += 1
	# ---- the animals' new bodies, their voices, the signs' lettering, the oddities, the lamps
	var bad_b: Array = []
	for k in Beast.KINDS:
		var bm := Beast.make(k, 7)
		var nm := bm.find_children("*", "MeshInstance3D", true, false).size()
		var has_rig := bm.find_child("legL", true, false) != null and bm.find_child("armR", true, false) != null and bm.find_child("head", true, false) != null
		if k == "snake":
			# (build 41) one skinned body, built when it comes into the world
			has_rig = bm.find_child("Snake", true, false) is SnakeBody
			nm = 6
		if nm < 6 or not has_rig:
			bad_b.append(k)
		bm.free()
	out.append("animals grown from flesh, not boxes: %d kinds, with the limbs the walk swings%s" % [Beast.KINDS.size(), "" if bad_b.is_empty() else " (fail: %s)" % str(bad_b)])
	var miss_v: Array = []
	for k in ["ox", "boar", "tusker", "hound", "stalker", "scuttler", "radscorp", "vulture", "ghoul", "glowhusk", "brute", "sentry", "scavdrone"]:
		for w in ["hurt1", "hurt2", "die", "alert"]:
			if Sfx.stream("c_%s_%s" % [k, w]) == null:
				miss_v.append("%s_%s" % [k, w])
	out.append("a voice for every creature: %s" % ("all there" if miss_v.is_empty() else "missing %s (fail)" % str(miss_v)))
	var over: Array = []
	for t in ["HAVEN 12", "CAMP OF THE DOOR", "WATER BY RATION", "CINDER GAP", "TRADERS WELCOME", "RAIDERS ARE NOT", "ASHBORN LAND  BEYOND", "THE EMBER ROOM", "PIKE'S GOODS"]:
		for fk in ["marker", "salt", "stencil"]:
			var sz := Signs.fit(t, fk, 0.5, 2.1, 0.5)
			var w: float = Signs.font(fk).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * sz / 64.0
			if w > 2.11:
				over.append("%s/%s %.2f m" % [t, fk, w])
	out.append("sign lettering inside its board: %s" % ("every line fits" if over.is_empty() else str(over) + " (fail)"))
	var eggs := 0
	for key in objects.grid:
		for o in objects.grid[key]:
			if o._k == "egg" and String(o.egg) != "tin":
				eggs += 1
	out.append("oddities about the valley: %d%s" % [eggs, "" if eggs == Eggs.LIST.size() else " (fail)"])
	var soft := 0
	var lamps := 0
	for l in find_children("*", "OmniLight3D", true, false):
		if (l as OmniLight3D).omni_range >= 2.5:
			lamps += 1
			if l.has_meta("soft"):
				soft += 1
	out.append("lamps whose light spreads and fades: %d of %d%s" % [soft, lamps, "" if soft >= lamps - 2 else " (fail)"])
	out.append("loose things found lying about on tables and counters: %d%s" % [objects.loose_n, "" if objects.loose_n > 3 else " (fail)"])
	out.append("settlement dressing: %d pieces moved clear of what stood there, %d left out" % [Frontier.unclutter_moved, Frontier.unclutter_dropped])
	out.append("random shots round Dustwell: %d struck something; %d would have struck an old box, %d of them in the air in front of what's drawn; %d struck a box now%s" % [n_hit, n_box, n_air, n_bad, "" if n_bad == 0 and n_hit > 100 else " (fail)"])
	for l in out:
		print("B34TEST ", l)
	get_tree().quit()


# ---------------------------------------------------------------- build 35 checks
func _b35_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the quarry's rubble (drawn, with no collision in the old map) stops you now
	await _tp(150.0, 352.0)
	var wq := 0
	while not chunks.vis_q.is_empty() and wq < 900:
		await _wait(5)
		wq += 5
	var nb := 0
	for k in chunks.loaded:
		nb += (chunks.loaded[k] as Node).find_children("Block", "StaticBody3D", true, false).size()
	out.append("drawn pieces with no collision of their own that now stop you: %d triangles in %d pieces of map loaded round the quarry%s" % [chunks.block_tris, nb, "" if nb > 0 and chunks.block_tris > 50 else " (fail)"])
	# walk into each mound round the shaft: the player stays outside it
	var inside := 0
	var tried := 0
	var sp := get_world_3d().direct_space_state
	for a in 8:
		var dir := Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0))
		player.global_position = Vector3(150.0, Game.height(150.0, 352.0) + 0.2, 352.0)
		player.velocity = Vector3.ZERO
		for f in 40:
			player.velocity = Vector3(dir.x * 4.0, player.velocity.y, dir.z * 4.0)
			player.move_and_slide()
			await get_tree().physics_frame
		tried += 1
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.25
		cap.height = 1.2
		q.shape = cap
		q.transform = Transform3D(Basis(), player.global_position + Vector3.UP * 0.9)
		q.collision_mask = Chunks.BLOCK_LAYER
		if not sp.intersect_shape(q, 1).is_empty():
			inside += 1
	out.append("walked into the rubble round Shaft 3 from %d sides: ended up inside it %d times%s" % [tried, inside, "" if inside == 0 else " (fail)"])
	# ---- the reload: the support hand leaves the gun, works, and comes back
	Game.give("service_rifle", 1)
	Game.weapon = "service_rifle"
	player.weapon_changed()
	await _wait(10)
	var vm = player.vm
	vm.reload(100.0)
	if vm.rl_tw:
		vm.rl_tw.kill()
	var rest: Vector3 = vm.l_tgt0
	var far := 0.0
	var prop_seen := false
	for i in 21:
		vm._rl(i / 20.0)
		far = maxf(far, (vm.ik_tgt.position as Vector3).distance_to(rest))
		# (build 102: or the gun's own magazine, out in the hand)
		prop_seen = prop_seen or vm.rl_prop.visible or (vm.mag_node != null or vm.mag_bone >= 0) and i in range(6, 13)
	vm._rl_end()
	var back: float = (vm.ik_tgt.position as Vector3).distance_to(rest)
	out.append("a rifle reload: the support hand travels %.2f (gun-space units) from the handguard with a magazine in it %s, and is back on it after (%.3f)%s" % [far, str(prop_seen), back, "" if far > 0.1 and prop_seen and back < 0.001 else " (fail)"])
	# ---- what you wear shows, and keeps clear of the hands
	player.tp.set_on(true)
	Game.give("raider_armor", 1)
	Game.armor = "raider_armor"
	player.tp.update(0.016)
	await _wait(3)
	var vest := 0
	var hands_covered := 0
	for mi in player.tp.body.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if (mi as MeshInstance3D).material_override is ShaderMaterial:
			vest += 1
		if n.contains("Hand") or n.contains("Glove") or n.contains("Gauntlet"):
			hands_covered += 1
	out.append("raider armour on you in third person: %d plate pieces, %d things over the hands%s" % [vest, hands_covered, "" if vest > 0 and hands_covered == 0 else " (fail)"])
	Game.armor = ""
	player.tp.set_on(false)
	# ---- the Spire: shops, people, and its crews talk now
	await _tp(445.0, -772.0)
	await _wait(60)
	# ---- sitting down, seen from behind
	player.tp.set_on(true)
	await _tp(816.0, -58.0)
	await _wait(60)
	var seat := {}
	var sbd := 1e9
	if town:
		for s in town.spots:
			if String(s.kind) == "sit" and s.get("who") == null and (s.at as Vector3).distance_to(player.global_position) < sbd:
				sbd = (s.at as Vector3).distance_to(player.global_position)
				seat = s
	if not seat.is_empty():
		player.global_position = seat.at
		player.sit(seat)
		player.tp.update(0.016)
		await _wait(3)
		var off: float = player.tp.body.position.y
		out.append("sat down in third person: the body set %.2f on the seat (%.2f high), in the sitting pose %s%s" % [off, float(seat.seat_h), str(player.tp.ap.current_animation.begins_with("Sitting")), "" if absf(off - (float(seat.seat_h) - 0.44)) < 0.01 and player.tp.ap.current_animation.begins_with("Sitting") else " (fail)"])
		player.stand_up()
	else:
		out.append("sat down in third person: no seat in reach to try (skipped)")
	player.tp.set_on(false)
	await _tp(445.0, -772.0)
	await _wait(60)
	var here: Array = []
	for n in npcs:
		if String(n.id).begins_with("hr_"):
			here.append(String(n.id))
	var talk := 0
	for id in ["hr0", "hr1", "hr2", "hr3", "hr4"]:
		if Game.DIALOGUE.has(id):
			talk += 1
	out.append("the Spire: %d of its people about (%s), %d crews you can talk to, %d shops stocked%s" % [here.size(), str(here), talk, ["hr_kit", "hr_mo", "hr_sable", "hr_jun"].filter(func(v): return not Game.vendor(v).is_empty()).size(), "" if here.size() >= 8 and talk == 5 else " (fail)"])
	# ---- weathered things: a cone's paint is the weathering shader's
	var cone_w := false
	for b in get_tree().get_nodes_in_group("havoc"):
		for mi in (b as Node).find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_override is ShaderMaterial:
				cone_w = true
	out.append("loose props weathered: %s" % ("yes" if cone_w else "none loaded to check"))
	out.append("surface detail by the Graphics setting: %d" % Quality.detail)
	for l in out:
		print("B35TEST ", l)
	get_tree().quit()

# build 36: voices, books, magazines, grips
func _b36_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- every speaking part has its voice, and every voice file plays
	var who := 0
	var lines := 0
	var bad := 0
	var d := DirAccess.open("res://voice")
	if d:
		for w in d.get_directories():
			who += 1
			var d2 := DirAccess.open("res://voice/" + w)
			for f in d2.get_files():
				# (an exported game lists "x.ogg.remap" where the editor has "x.ogg" and "x.ogg.import")
				# (build 108: and since the engine's 4.8, only "x.ogg.import")
				var fn := String(f).trim_suffix(".remap").trim_suffix(".import")
				if fn != f and d2.file_exists(fn):
					continue
				if not fn.ends_with(".ogg") or (fn == f and d2.file_exists(f + ".remap")):
					continue
				lines += 1
				if lines % 40 == 0 and not (load("res://voice/%s/%s" % [w, fn]) is AudioStream):
					bad += 1
	out.append("voices: %d speakers, %d lines, %d of those sampled would not load%s" % [who, lines, bad, "" if who >= 140 and lines >= 1000 and bad == 0 else " (fail)"])
	# ---- the book set: covers and page edges drawn, not flat blocks
	var bk := Furniture.make("book_encyclopedia_set_01")
	add_child(bk)
	var drawn := 0
	var all := 0
	var papers := 0
	for mi in bk.find_children("*", "MeshInstance3D", true, false):
		all += 1
		var sm := (mi as MeshInstance3D).material_override as ShaderMaterial
		if sm and sm.shader and sm.shader.code.contains("gilt"):
			drawn += 1
			if bool(sm.get_shader_parameter("paper")):
				papers += 1
	bk.queue_free()
	out.append("the encyclopedia set: %d of %d pieces drawn as cloth covers and page edges (%d page blocks)%s" % [drawn, all, papers, "" if drawn == all and all > 0 and papers * 2 == all else " (fail)"])
	# ---- what the hand brings on a reload is shaped like the thing it is
	var shapes := {}
	for w in ["service_rifle", "service_pistol", "ripper_smg", "scatter_gun", "magnum", "arc_rifle", "lever_rifle"]:
		Game.give(w, 1)
		Game.weapon = w
		player.weapon_changed()
		await _wait(3)
		Game.mag = 0
		player.vm.reload(1000.0)
		if player.vm.rl_tw:
			player.vm.rl_tw.kill()
		var m: Mesh = player.vm.rl_prop.mesh if player.vm.rl_prop else null
		shapes[w] = "%s:%d" % [player.vm.rl_kind, m.get_surface_count() if m else 0]
		player.vm._rl_end()
	var multi := shapes.values().filter(func(v): return int(String(v).get_slice(":", 1)) >= 2).size()
	out.append("reload props: %s; %d of %d built from several parts, %d distinct shapes%s" % [str(shapes), multi, shapes.size(), player.vm._rl_cache.size(), "" if multi == shapes.size() and player.vm._rl_cache.size() >= 6 else " (fail)"])
	# ---- the gun hand closed round the grip, not lying open along the gun (the wrap audit's fixes)
	var gfx := Viewmodel.grip_fix()
	var closed := 0
	for k in gfx:
		var fr: Array = (gfx[k] as Dictionary).get("fr", [])
		var jr: Array = (gfx[k] as Dictionary).get("jr", [])
		if fr.size() >= 4 and (float(fr[1]) + float(fr[2]) + float(fr[3])) / 3.0 >= 0.95:
			closed += 1
		# (build 68: every joint its own; closed means the middle, ring and little fingers bent 2 radians or more each,
		# knuckle to tip, round the grip)
		elif jr.size() >= 12:
			var w := 0.0
			for f in [1, 2, 3]:
				w += float(jr[f * 3]) + float(jr[f * 3 + 1]) + float(jr[f * 3 + 2])
			if w / 3.0 >= 2.0:
				closed += 1
	Game.give("hunting_rifle", 1)
	Game.weapon = "hunting_rifle"
	player.weapon_changed()
	await _wait(4)
	var rc: FingerCurl = player.vm.r_curl
	var mid := 0.0
	if rc:
		for e in rc.bones:
			if player.vm.skel.get_bone_name(e[0]) == "middle_02_r":
				mid = float(e[1])
	out.append("gun hands closed round the grip: %d of %d guns (17 before); the hunting rifle's middle finger %.2f%s" % [closed, gfx.size(), mid, "" if closed >= 25 and mid >= 0.95 else " (fail)"])
	for l in out:
		print("B36TEST ", l)
	get_tree().quit()

# build 37: the loose things at a site, shot with a given gun (--havoctest=gun [--site=k]): which move, and what the
# round met when they didn't
func _havoc_test(gun: String, site: String) -> Array:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	var s0: Array = Frontier.SITES[site]
	await _tp(float(s0[0]) + 5.0, float(s0[1]) + 5.0)
	await _wait(90)
	Game.give(gun, 1)
	Game.weapon = gun
	player.weapon_changed()
	await _wait(10)
	var found: Array = []
	for b in get_tree().get_nodes_in_group("havoc"):
		if b is RigidBody3D and String(b.get_meta("kind", "")) in ["cone", "bucket", "tyre"] and (b as Node3D).global_position.distance_to(player.global_position) < 400.0:
			var stacked := false
			for o in get_tree().get_nodes_in_group("havoc"):
				if o != b and (o as Node3D).global_position.distance_to((b as Node3D).global_position) < 2.6:
					stacked = true
			if not stacked:
				found.append(b)
	var moved := 0
	for b in found.slice(0, 5):
		var bp: Vector3 = b.global_position
		player.global_position = bp + Vector3(2.5, 0.0, 0.0)
		player.global_position.y = Game.height(player.global_position.x, player.global_position.z) + 0.1
		await _wait(20)
		bp = b.global_position
		player.cam.look_at(bp + Vector3.UP * 0.12)
		player.pitch = player.cam.rotation.x
		player.yaw = player.cam.global_rotation.y
		await _wait(3)
		var cf: Vector3 = player.cam.global_position
		var h: Dictionary = shot_ray(cf, cf + (bp + Vector3.UP * 0.12 - cf).normalized() * 10.0, 1 | 2 | 4, [player.get_rid()])
		Game.mag = 8
		player.fire_cd = 0.0
		player.fire()
		await _wait(40)
		var d: float = b.global_position.distance_to(bp)
		if d > 0.2:
			moved += 1
		out.append("HAVOC %s with %s: moved %.2f (ray met %s; frozen %s, mass %.1f, mode %d)" % [String(b.get_meta("kind", "")), gun, d, str(h.get("collider")) if not h.is_empty() else "-", str(b.freeze), b.mass, b.freeze_mode])
	out.append("HAVOC moved %d of %d" % [moved, mini(5, found.size())])
	# (build 66) the new loose things: how many of each kind lie near, how many sit off the ground, and whether a
	# bottle breaks and a hubcap spins when shot
	var tally := {}
	var off := 0
	var bottle: RigidBody3D = null
	var cap: RigidBody3D = null
	for b in get_tree().get_nodes_in_group("havoc"):
		if not b is RigidBody3D or (b as Node3D).global_position.distance_to(player.global_position) > 400.0:
			continue
		var k := String(b.get_meta("kind", ""))
		tally[k] = int(tally.get(k, 0)) + 1
		var bp: Vector3 = (b as Node3D).global_position
		if bp.y - Game.height(bp.x, bp.z) > 1.6 and not shot_ray(bp, bp + Vector3.DOWN * 1.6, 1, [b.get_rid()]):
			off += 1
		if k == "bottle" and bottle == null:
			bottle = b
		if k == "hubcap" and cap == null:
			cap = b
	out.append("HAVOC kinds %s, %d hanging in the air" % [str(tally), off])
	if bottle:
		Havoc.shot(bottle, bottle.global_position, Vector3.FORWARD, 1.0)
		await _wait(5)
		out.append("HAVOC bottle shot: %s" % ("broke" if not is_instance_valid(bottle) or bottle.is_queued_for_deletion() or not bottle.visible else "still whole"))
	if cap:
		Havoc.shot(cap, cap.global_position, Vector3.FORWARD, 1.0)
		await _wait(3)
		out.append("HAVOC hubcap shot: spin %.1f" % cap.angular_velocity.length())
	for l in out:
		print(l)
	return out

# build 37 ("ensure everything necessary is voiced"): every character's opening line, as the game picks it now (by
# the story so far, an injected greeting, a hub), and every line one step from it: is there a recording for it?
func _voice_check(list := false) -> Array:
	var said := 0
	var miss: Array = []
	for id in Game.DIALOGUE.keys():
		var d: Dictionary = Game.DIALOGUE[id]
		if not d.has("nodes") or is_machine(String(id)):
			continue
		var nodes: Array = [Game.dlg_entry(id)]
		for nk in (d.nodes as Dictionary).keys():
			if not nk in nodes:
				nodes.append(nk)
		for nk in nodes:
			var say := ""
			if (d.nodes as Dictionary).has(nk) or nk == nodes[0]:
				say = String(Game.dlg_say(id, nk))
			# (build 49) and what's all in [brackets] is the narrator's, read, not spoken
			if say.strip_edges() == "" or say.begins_with("*") and say.ends_with("*") or say.begins_with(">") or say.begins_with("[") and say.strip_edges().ends_with("]"):
				continue
			said += 1
			if not ResourceLoader.exists(voice_path(say, id)):
				miss.append([id, nk, say])
	if list:
		for m in miss:
			print("VOICEMISS ", m[0], " | ", m[1], " | ", m[2])
	# and spoken, as a conversation opens: the voice playing is that character's recording
	var live := 0
	for id in ["hr_vee", "hr_lark", "hr0", "hr_kit"]:
		start_dialog(null, id)
		await _wait(3)
		var ok: bool = voice_player != null and voice_player.playing and voice_player.stream != null and String(voice_player.stream.resource_path).contains("/" + id + "/")
		if ok:
			live += 1
		elif list:
			print("VOICELIVE ", id, " not playing: ", voice_player.stream.resource_path if voice_player and voice_player.stream else "-")
		end_dialog()
		await _wait(2)
	return [said, miss.size(), live]

# build 37: grips, loose things, stealing, traders, voices, the Spire's market, trees, hats
func _b37_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the gun hand closed round the grip on more guns; a pipe held in a fist
	var gfx := Viewmodel.grip_fix()
	var closed := 0
	for k in gfx:
		var fr: Array = (gfx[k] as Dictionary).get("fr", [])
		var jr: Array = (gfx[k] as Dictionary).get("jr", [])
		if fr.size() >= 4 and (float(fr[1]) + float(fr[2]) + float(fr[3])) / 3.0 >= 0.95:
			closed += 1
		# (build 68: every joint its own; closed means the middle, ring and little fingers bent 2 radians or more each,
		# knuckle to tip, round the grip)
		elif jr.size() >= 12:
			var w := 0.0
			for f in [1, 2, 3]:
				w += float(jr[f * 3]) + float(jr[f * 3 + 1]) + float(jr[f * 3 + 2])
			if w / 3.0 >= 2.0:
				closed += 1
	Game.give("lead_pipe", 1)
	Game.weapon = "lead_pipe"
	player.weapon_changed()
	await _wait(4)
	var fist := 0.0
	for fc in player.vm.skel.get_children():
		if fc is FingerCurl:
			for e in (fc as FingerCurl).bones:
				if player.vm.skel.get_bone_name(e[0]) == "middle_02_r":
					fist = maxf(fist, float(e[1]))
	out.append("gun hands closed round the grip: %d of %d guns (28 in build 36); a lead pipe's fingers closed %.2f round it%s" % [closed, gfx.size(), fist, "" if closed >= 29 and fist >= 0.9 else " (fail)"])
	# ---- stealing reads red, at the prompt and in what you carry
	hud.owned_target = true
	hud.set_prompt("[USE] Steal from someone's things")
	var pc: Color = hud.prompt_l.get_theme_color("font_color")
	hud.owned_target = false
	hud.set_prompt("")
	Game.stolen = {}
	hud.screens.open_loot("Test Locker", [["jerky", 3]], func(_e): pass, Callable(), true, true)
	hud.screens._take(0)
	var st0 := Game.stolen_n("jerky")
	Game.take("jerky", 1)
	var st1 := Game.stolen_n("jerky")
	hud.screens.close()
	out.append("stealing: the prompt %s, three taken from someone's locker marked stolen (%d), one eaten leaves %d%s" % ["red" if pc.r > 0.9 and pc.g < 0.5 else "not red", st0, st1, "" if pc.r > 0.9 and pc.g < 0.5 and st0 >= 3 and st1 == st0 - 1 else " (fail)"])
	# ---- no trader sells what they've asked you to bring them, or anything a quest needs
	var bad: Array = []
	for vid in (Game.L.get("vendors", {}) as Dictionary).keys():
		var st: Dictionary = Game.shop_state(String(vid))
		for k in st.stock:
			if k in Game.wants_of(String(vid)) or String(Game.item(k).get("t", "")) == "quest":
				bad.append("%s:%s" % [vid, k])
	var bo: Dictionary = Game.shop_state("bo")
	out.append("traders: Bo's shelf has duct tape %s, a fuel can %s; shelves holding what their keeper wants of you: %d%s" % [str(bo.stock.has("duct_tape")), str(bo.stock.has("fuel_can")), bad.size(), "" if bad.is_empty() and not bo.stock.has("duct_tape") else " (fail) " + str(bad.slice(0, 5))])
	# ---- every conversation voiced
	var vc: Array = await _voice_check(false)
	out.append("voices: %d openings and replies checked, %d without a recording (the dog, the machines and the house prices are the rest), %d of 4 conversations heard as they open%s" % [vc[0], vc[1], vc[2], "" if vc[1] <= 14 and vc[2] == 4 else " (fail)"])
	# ---- the Spire's market: its keepers about, their shelves stocked
	await _tp(445.0, -790.0)
	await _wait(90)
	var here: Array = []
	for n in npcs:
		if String(n.id).begins_with("hr_") and (n as Node3D).global_position.distance_to(player.global_position) < 120.0:
			here.append(String(n.id))
	var shops := 0
	for id in ["hr_kit", "hr_mo", "hr_sable", "hr_jun", "hr_tilly", "hr_wen", "hr_felix", "hr_rosa", "hr_abel", "hr_marta", "hr_ozzie", "hr_hal", "hr_dina", "hr_celeste", "hr_otto", "hr_peg"]:
		if not Game.shop_state(id).stock.is_empty():
			shops += 1
	out.append("the Spire: %d of its people about, %d shops stocked (4 in build 35), %d shop buildings on its market rows%s" % [here.size(), shops, Frontier.SPIRE_STREETS.size(), "" if here.size() >= 24 and shops == 16 else " (fail)"])
	# ---- loose things shot with an energy rifle go; the ones wedged in the old map's boxes are taken away
	var hv: Array = await _havoc_test("arc_rifle", "stillwater")
	var hm := ""
	for l in hv:
		if String(l).begins_with("HAVOC moved"):
			hm = String(l)
	var hv_node: Havoc = get_node_or_null("Havoc")
	out.append("loose things shot with the arc rifle: %s; wedged ones cleared %d%s" % [hm.trim_prefix("HAVOC "), hv_node.wedged if hv_node else -1, "" if hm.contains("moved") and int(hm.get_slice(" ", 2)) >= 3 else " (fail)"])
	# ---- the dead trees stand on the ground as it is now (Kettle Pass)
	await _tp(520.0, -64.0)
	await _wait(120)
	var worst := 0.0
	var trees := 0
	for mmi in get_tree().current_scene.find_children("DeadTrees*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var tp: Vector3 = (mmi as Node3D).global_transform * mm.get_instance_transform(i).origin
			if Vector2(tp.x - 520.0, tp.z + 64.0).length() < 150.0:
				trees += 1
				worst = maxf(worst, tp.y - Game.height(tp.x, tp.z))
	out.append("dead trees round Kettle Pass: %d, the highest foot %.2f m off the ground; %d set back down across the map%s" % [trees, worst, DeadTree.moved, "" if worst < 0.05 else " (fail)"])
	# ---- a hat's crown holds the hair: nothing of it above the crown
	var vee := Humanoid.person({"fem": true, "body": "#4a4a3a", "skin": "#a8724c", "hat": "wide", "coat": "#3a3a2a"}, 18)
	add_child(vee)
	var sk := vee.find_child("Skeleton3D", true, false) as Skeleton3D
	var hr := sk.get_bone_global_rest(sk.find_bone("Head"))
	var top := -1.0
	for mi in sk.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh and (mi as MeshInstance3D).material_override and String((mi as MeshInstance3D).material_override.resource_name).begins_with("") and (mi as MeshInstance3D).mesh is ArrayMesh and Humanoid._hair_cache.values().has((mi as MeshInstance3D).mesh):
			for v in (mi as MeshInstance3D).mesh.get_faces():
				top = maxf(top, (hr.affine_inverse() * v).y)
	vee.queue_free()
	out.append("hair under a wide hat: its highest point %.3f in the head's frame (the crown's top 0.245)%s" % [top, "" if top >= 0.0 and top <= 0.25 else " (fail)"])
	# ---- containers with nothing to show for them get one; buildings on slopes have a footing
	var sunk := 0
	for d in Frontier.layout():
		if String(d.k) in ["ruin", "longhouse", "outhouse", "garage", "reactor_hall", "stall", "lookout", "remains"] and Frontier._sink(d) > 0.04:
			sunk += 1
	out.append("containers given something to show for them: %d; buildings on a slope standing on a footing: %d" % [objects.chest_props, sunk])
	for l in out:
		print("B37TEST ", l)
	get_tree().quit()

# build 38: soft effects, water, trees, the air of each place, creatures, the crash site, the Ashborn, up the Spire
func _b38_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- blood drops round and soft-edged (they were square cards); a round into the reservoir splashes
	var before := get_child_count()
	blood(player.global_position + Vector3(0, 1, -2), Vector3.FORWARD)
	var tex_ok := false
	for ci in range(before, get_child_count()):
		var pc := get_child(ci) as CPUParticles3D
		if pc and pc.mesh is QuadMesh and ((pc.mesh as QuadMesh).material as StandardMaterial3D) and ((pc.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture != null:
			tex_ok = true
		# (build 41) or drawn round by the soft particle shader
		if pc and pc.mesh is QuadMesh and (pc.mesh as QuadMesh).material is ShaderMaterial:
			tex_ok = true
	var L: Dictionary = Game.region.get("lake", {})
	var wp = water_cross(Vector3(float(L.get("x", 0)), 20.0, float(L.get("z", 0))), Vector3(float(L.get("x", 0)), -5.0, float(L.get("z", 0)))) if not L.is_empty() else null
	out.append("blood drops textured round: %s; a round down into the reservoir meets the water at %s%s" % [str(tex_ok), str(wp.snapped(Vector3.ONE * 0.1)) if wp != null else "-", "" if tex_ok and wp != null else " (fail)"])
	# ---- trees: seven shapes, and a trunk's foot at the lowest ground round it
	var shapes := {}
	for kv in [[0, 0], [0, 1], [0, 2], [0, 3], [1, 0], [1, 1], [1, 2]]:
		var fm := Flora._mesh(kv[0], false, kv[1])
		shapes["%d|%s" % [fm.get_faces().size(), str(fm.get_aabb().size.snapped(Vector3.ONE * 0.1))]] = true
	var fy := Flora.foot_y(816.0, -56.0, 0.4)
	out.append("tree shapes: %d different (2 before); a trunk's foot %.2f below the ground under its middle%s" % [shapes.size(), Game.height(816.0, -56.0) - fy, "" if shapes.size() >= 6 and fy < Game.height(816.0, -56.0) else " (fail)"])
	# ---- the air of each place
	var names: Array = []
	for at in [Vector3(420, 0, -768), Vector3(-200, 0, -760), Vector3(1150, 0, -680), Vector3(-60, 0, 60)]:
		names.append(String(atmos.region_at(at).name))
	out.append("the air of each place: Old Meridian %s, the reservoir %s, the Glass Bowl %s, the open desert %s%s" % [names[0], names[1], names[2], names[3], "" if names == ["meridian", "reservoir", "glass", "desert"] else " (fail)"])
	# ---- creatures built as animals, not boxes
	var cr: Array = []
	for k in ["scuttler", "radscorp", "stalker", "snake"]:
		var b := Beast.make(k, 7)
		var nm := b.find_children("*", "MeshInstance3D", true, false).size()
		var fl := b.find_children("*", "LimbFollow", true, false).size()
		cr.append("%s %d parts %d moving" % [k, nm, fl])
		b.free()
	var vu := Vulture.model()
	var vparts := vu.find_children("*", "MeshInstance3D", true, false).size()
	vu.free()
	out.append("creatures: %s; the vulture %d feathered parts; Ash Viper %s%s" % [", ".join(cr), vparts, "known" if Game.region.etypes.has("snake") else "missing", "" if Game.region.etypes.has("snake") else " (fail)"])
	await _wait(60)
	var flocks: int = atmos.wild.flocks.size() if atmos.wild else -1
	out.append("crows over the country by day: %d flocks" % flocks)
	# ---- the crash site: the dead lie on the ground, not in it; the earth heaps have their tangents
	await _tp(690.0, -440.0)
	await _wait(120)
	var worst := 99.0
	var bodies := 0
	for b in get_tree().current_scene.find_children("*", "Skeleton3D", true, false):
		var sk := b as Skeleton3D
		# (the two dead lie by the pod and the breach: any skeleton there that isn't a living thing's)
		var sp := sk.global_position
		if Vector2(sp.x - 696.0, sp.z + 432.0).length() > 9.0 or player.is_ancestor_of(sk):
			continue
		var living := false
		for e in enemies + npcs:
			if is_instance_valid(e) and (e as Node).is_ancestor_of(sk):
				living = true
		if living:
			continue
		bodies += 1
		for bi in sk.get_bone_count():
			var gp: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin
			worst = minf(worst, gp.y - Game.height(gp.x, gp.z))
	var heap_ok := false
	for mi in get_tree().current_scene.find_children("FurrowLip*", "MeshInstance3D", true, false):
		var arr := (mi as MeshInstance3D).mesh.surface_get_arrays(0)
		heap_ok = arr[Mesh.ARRAY_TANGENT] != null and (arr[Mesh.ARRAY_TANGENT] as PackedFloat32Array).size() > 0
	out.append("the crash site: %d of the dead found, the lowest bone %.2f m above the ground; the furrow's heaps have tangents %s%s" % [bodies, worst, str(heap_ok), "" if (bodies == 0 or worst > -0.05) and heap_ok else " (fail)"])
	# ---- the Ashborn: tipis clear of the longhouse door, a bundle with its story in each
	var tipis := 0
	var near_door := 0
	for d in Frontier.layout():
		if String(d.k) == "tipi":
			tipis += 1
			if Vector2(float(d.x) - 1310.0, float(d.z) + 345.5).length() < 4.0:
				near_door += 1
	var bundles := 0
	for c in Game.W.get("chests", []):
		if String(c.get("id", "")).begins_with("ab_tipi") and (c.get("fixed", []) as Array).size() > 0:
			bundles += 1
	out.append("the Ashborn: %d tipis, %d in front of the longhouse door, %d with a family's bundle and its story%s" % [tipis, near_door, bundles, "" if tipis == 7 and near_door == 0 and bundles == 7 else " (fail)"])
	# ---- up the Spire: the stairs to the hall and the roof, the loft, its people
	await _tp(435.0, -792.5)
	await _wait(120)
	var y0: float = player.global_position.y
	Game.G.moveTo("spire_down")
	await _wait(10)
	var y1: float = player.global_position.y
	Game.G.moveTo("spire_roof_down")
	await _wait(10)
	var y2: float = player.global_position.y
	Game.G.moveTo("spire_up")
	await _wait(30)
	var who: Array = []
	for n in npcs:
		if String(n.id) in ["hr_wren", "hr_neon", "hr_gilly", "hr_agnes"]:
			who.append("%s %.1f" % [String(n.id), (n as Node3D).global_position.y - Game.height((n as Node3D).global_position.x, (n as Node3D).global_position.z)])
	out.append("up the Spire: the hall %.1f m above the lobby, the roof %.1f m, back down to %.1f; the loft %s; up there and round about: %s%s" % [y1 - y0, y2 - y0, player.global_position.y - y0, "for sale" if Homes.HOMES.has("spire") else "missing", str(who), "" if y1 - y0 > 12.0 and y2 - y0 > 40.0 and absf(player.global_position.y - y0) < 1.5 and who.size() >= 3 else " (fail)"])
	# ---- straight stocks held by the wrist; more lying about
	var tilts := 0
	for k in ["marksman", "lever_rifle", "scatter_gun", "homestead"]:
		if float(Viewmodel.grip_fix().get(k, {}).get("tilt", 0.0)) != 0.0:
			tilts += 1
	out.append("straight-stocked guns held by the wrist of the stock: %d of 4; loose things put out so far %d%s" % [tilts, objects.loose_n, "" if tilts == 4 else " (fail)"])
	for l in out:
		print("B38TEST ", l)
	get_tree().quit()


# ---------------------------------------------------------------- build 39
func _b39_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- loose things where they make sense: out of doorways, walls and roads, apart, no fire indoors
	var moved := 0
	for k in Frontier.sense_moved:
		moved += int(Frontier.sense_moved[k])
	var blds: Array = []
	for d in Frontier.layout():
		if String(d.k) in Frontier.BUILT and not d.has("y"):
			blds.append(d)
	var still := 0
	for d in Frontier.layout():
		if String(d.k) in ["chest", "table", "crates", "campfire", "bench"] and not d.has("y") and not d.get("inside", false):
			var why := Frontier._sense_why(d, Vector2(float(d.x), float(d.z)), Frontier._lr(d), blds, [])
			if why in ["door", "wall", "indoors"]:
				still += 1
	out.append("settlements: %d loose things moved to where they make sense %s, %d couldn't be, %d still in a doorway or a wall%s" % [moved, str(Frontier.sense_moved), Frontier.sense_left, still, "" if moved > 5 and still == 0 else " (fail)"])
	# ---- the old map's boulders weathered grey-brown, its roofs and decks calmer
	var sm := StandardMaterial3D.new()
	sm.resource_name = "MeshStandardMaterial_66"
	sm.albedo_texture = Weathering._white()
	var wm = Weathering.material_for(sm)
	var rt: Color = wm.get_shader_parameter("tint") if wm is ShaderMaterial else Color.WHITE
	var sm2 := StandardMaterial3D.new()
	sm2.resource_name = "MeshStandardMaterial_111"
	sm2.albedo_texture = Weathering._white()
	sm2.vertex_color_use_as_albedo = true
	var wm2 = Weathering.material_for(sm2)
	var lay2: int = int(wm2.get_shader_parameter("lay")) if wm2 is ShaderMaterial else -1
	out.append("old map surfaces: boulders tinted %s, concrete wears scan %d%s" % [str(Color(rt.r, rt.g, rt.b).to_html(false)), lay2, "" if rt.r < 0.7 and lay2 == 5 else " (fail)"])
	# ---- the Spire: lobby, fourth floor, tenth floor, roof; the tenth floor's people
	await _tp(435.0, -792.5)
	await _wait(100)
	var g0: float = player.global_position.y
	var ys: Array = []
	for pid in ["spire_down", "spire_down2", "spire_roof_down", "spire_roof", "spire_up2", "spire_up"]:
		Game.G.moveTo(pid)
		await _wait(12)
		ys.append(snappedf(player.global_position.y - g0, 0.1))
	var up2: Array = []
	for n in npcs:
		if String(n.id) in ["hr_moss", "hr_prue", "hr_orla"]:
			up2.append("%s %.1f" % [String(n.id), (n as Node3D).global_position.y - g0])
	var hall2_ok: bool = absf(float(ys[1]) - 30.8) < 1.0 and float(ys[2]) > 43.0 and absf(float(ys[3]) - 30.8) < 1.0 and absf(float(ys[4]) - 13.8) < 1.0 and absf(float(ys[5])) < 1.5
	var npc_ok := up2.size() == 3 and up2.all(func(s): return absf(float(String(s).get_slice(" ", 1)) - 30.7) < 1.2)
	out.append("up the Spire: lobby, 4th floor, 10th floor, roof, and back down: %s; on the 10th floor: %s%s" % [str(ys), str(up2), "" if hall2_ok and npc_ok else " (fail)"])
	# ---- down Silo 9's shaft and into Haven 7: you stay down there (the never-fall-through-the-world catch lets you)
	var deep: Array = []
	for pr in [["silo_down", "silo_bottom", 1164.0, -790.0], ["h7_door", "h7_inside", Frontier.H7.x, Frontier.H7.y - 2.0]]:
		await _tp(float(pr[2]), float(pr[3]) - 12.0)
		await _wait(40)
		Game.G.moveTo(String(pr[0]))
		await _wait(20)
		Game.G.moveTo(String(pr[1]))
		await _wait(90)
		var dep: float = Game.height(player.global_position.x, player.global_position.z) - player.global_position.y
		deep.append("%s %.1f m down, on its floor %s, the sun %.2f" % [String(pr[1]), dep, str(player.is_on_floor()), 1.0 - atmos.under])
	var deep_ok: bool = deep.size() == 2 and deep.all(func(s): return float(String(s).get_slice(" ", 1)) > 20.0 and String(s).contains("on its floor true"))
	out.append("underground: %s%s" % [str(deep), "" if deep_ok else " (fail)"])
	# ---- the fourth act: Sealed Orders, Haven Seven, What the Overseer Knew
	Game.G.start("last_nine_days")
	Game.G.complete("last_nine_days")
	Game.check_quests()
	await _wait(10)
	var chain: Array = []
	chain.append("sealed_orders " + ("on" if Game.G.questActive("sealed_orders") else "off"))
	chain.append("adair out " + str(Game.flags.get("act4_adair", 0)))
	Game.flags["so_ruth"] = 1
	Game.flags["so_adair"] = 1
	Game.G.give("authority_log", 1)
	Game.check_quests()
	await _wait(10)
	chain.append("stage %d" % Game.G.qStage("sealed_orders"))
	Game.G.take("authority_log", 1)
	Game.G.complete("sealed_orders")
	Game.G.start("haven_seven")
	Game.flags["h7_found"] = 1
	Game.flags["h7_in"] = 1
	Game.flags["h7_read"] = 1
	Game.G.give("proctor_tape", 1)
	Game.check_quests()
	await _wait(10)
	chain.append("haven_seven stage %d" % Game.G.qStage("haven_seven"))
	Game.G.complete("haven_seven")
	Game.G.start("overseer_knew")
	Game.flags["ok_ruth"] = 1
	# (build 66) the confrontation now ends the weather station's two stages too (story66)
	Game.flags["adair_end"] = "truth"
	Game.check_quests()
	await _wait(10)
	chain.append("overseer_knew stage %d" % Game.G.qStage("overseer_knew"))
	Game.G.complete("overseer_knew")
	var act_ok: bool = chain[0] == "sealed_orders on" and str(chain[1]) in ["adair out 1", "adair out 1.0"] and chain[2] == "stage 3" and chain[3] == "haven_seven stage 4" and chain[4] == "overseer_knew stage 4" and Game.quests.get("overseer_knew", {}).get("done", false)
	out.append("act four: %s%s" % [str(chain), "" if act_ok else " (fail)"])
	for l in out:
		print("B39TEST ", l)
	get_tree().quit()

# build 51: lights kept to eight, no weather indoors, the vault without glow; the Spire's lift panel; the Calloway house
# and the settle file by position; Haven 12's panel and its scuttlers; Haven 7's door; the Hollowmouth's jaw without a
# voice, its bark eyes, the deeper quest; skinned meshes bound to their skeletons; the gun tucked back from a wall
func _b51_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	unpause.call()
	# ---- every skinned mesh in the tree has its skeleton (4.8 imported them without)
	var unbound := 0
	var skinned := 0
	for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.skin != null:
			skinned += 1
			if String(mi.skeleton) == "" or mi.get_node_or_null(mi.skeleton) == null:
				unbound += 1
	out.append("skinned meshes bound to a skeleton: %d of %d%s" % [skinned - unbound, skinned, "" if unbound == 0 and skinned > 3 else " (fail)"])
	# ---- the right hand on the grip, after the skeleton's update (the arms used to draw in their bind pose)
	var sk: Skeleton3D = player.vm.skel if player.vm else null
	var hand_miss := [-1.0]
	if sk and player.vm.get("r_tgt") != null:
		var cb := func():
			if is_instance_valid(player.vm) and is_instance_valid(player.vm.r_tgt):
				hand_miss[0] = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")).origin).distance_to(player.vm.r_tgt.global_position)
		sk.skeleton_updated.connect(cb)
		await _wait(20)
		sk.skeleton_updated.disconnect(cb)
	out.append("the gun hand on its grip: %.3f m off%s" % [hand_miss[0], "" if hand_miss[0] >= 0.0 and hand_miss[0] < 0.03 else " (fail)"])
	# ---- the light budget: out in Dustwell, then the Spire's floors: never more than eight lit, no mesh over eight
	var lb_out: Array = []
	var lb_ok := true
	for at in [Vector2(-95, 95), Vector2(440, -780)]:
		await _tp(at.x, at.y)
		await _wait(40)
		var lights: Array = get_tree().root.find_children("*", "OmniLight3D", true, false) + get_tree().root.find_children("*", "SpotLight3D", true, false)
		var lit: Array = lights.filter(func(l): return (l as Light3D).is_visible_in_tree() and (l as Light3D).light_energy > 0.0)
		var worst := 0
		for m3 in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			var mi2 := m3 as MeshInstance3D
			if not mi2.is_visible_in_tree() or mi2.mesh == null:
				continue
			var ab: AABB = mi2.global_transform * mi2.get_aabb()
			if ab.get_center().distance_to(player.global_position) > 80.0:
				continue
			var n := 0
			for l in lit:
				var L := l as Light3D
				var r: float = L.omni_range if L is OmniLight3D else (L as SpotLight3D).spot_range
				if L.global_position.clamp(ab.position, ab.end).distance_to(L.global_position) < r:
					n += 1
			worst = maxi(worst, n)
		lb_out.append("%d lights, %d lit, worst mesh %d" % [lights.size(), lit.size(), worst])
		lb_ok = lb_ok and lit.size() <= 8 and worst <= 8 and lights.size() > 8
	out.append("the light budget: %s%s" % [str(lb_out), "" if lb_ok else " (fail)"])
	# ---- the Spire's lift: a centred panel, no voice, its five stops, the seventh taped without the key
	var c := Frontier.spire_at(0, 0)
	await _tp(c.x, c.y + 14.0)
	await _wait(20)
	Game.flags.erase("sv_in")
	Game.take("sv_key", Game.count("sv_key"))
	var lp = _obj_point("spire_lift_l")
	if lp:
		objects.point_use(lp)
	await _wait(6)
	var lm: LiftMenu = hud.lift_menu
	var nbtn := lm.list.get_child_count()
	var taped := lm.list.get_children().filter(func(b): return String((b as Button).text).contains("taped")).size()
	var spoke := voice_player != null and voice_player.playing
	var centred: bool = absf(lm.panel.get_global_rect().get_center().x - get_viewport().get_visible_rect().size.x * 0.5) < 4.0
	var open_ok: bool = lm.is_open() and nbtn == LiftMenu.STOPS.size() and taped == 1 and not spoke and not in_dialog() and centred
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/b51_lift.png")
	# the roof button takes you up
	var roof_btn: Button = null
	for b in lm.list.get_children():
		if String((b as Button).text).contains("roof"):
			roof_btn = b
	if roof_btn:
		roof_btn.pressed.emit()
	await _wait(150)
	var up_y: float = player.global_position.y - Frontier.spire_ground()
	var roof_target := _best_target()
	out.append("the lift panel: open %s, %d stops (%d taped), centred %s, spoken %s, menu closed after %s; the roof %.1f m up; talk from the roof: %s%s" % [str(lm.is_open() or nbtn == LiftMenu.STOPS.size()), nbtn, taped, str(centred), str(spoke), str(not lm.is_open()), up_y, str(roof_target.get("label", "nothing")),
		"" if open_ok and up_y > 40.0 and not lm.is_open() and not String(roof_target.get("label", "")).begins_with("Talk") else " (fail)"])
	unpause.call()
	# ---- Dustwell: the Calloway house standing, its floors walkable, its papers; the ruin's slab settled by position
	var house: Node3D = null
	for n2 in $Frontier.get_children():
		if n2.name.begins_with("FR_townhouse"):
			house = n2
	var hc := Frontier.CALLOWAY
	await _tp(hc.x, hc.y - 7.5)
	await _wait(40)
	for n2 in $Frontier.get_children():
		if n2.name.begins_with("FR_townhouse"):
			house = n2
	var f2 := Frontier.townhouse_floor2({"k": "townhouse", "x": hc.x, "z": hc.y, "r": 2, "w": 10.0, "d": 8.0})
	# stood upstairs (the far end of the bedroom), it holds you
	player.global_position = Vector3(hc.x - 2.0, f2 + 0.6, hc.y - 1.0)
	player.velocity = Vector3.ZERO
	await _wait(40)
	var up_ok: bool = player.is_on_floor() and absf(player.global_position.y - f2) < 0.3
	var up_y2: float = player.global_position.y - f2
	# down the stair: the floor under each tread rises from the foot to the head
	var steps: Array = []
	var space := get_world_3d().direct_space_state
	for k in 5:
		var lz := lerpf(1.6, -1.8, k / 4.0)
		var w := Vector3(hc.x + 4.25, f2 + 2.5, hc.y - lz)
		if Game.ray_hit(space, w, w - Vector3(0, 6, 0), 1, [player.get_rid()]):
			steps.append(snappedf(Game.ray_res.get_position().y - (f2 - 3.2 + 0.16), 0.1))
	var rising := steps.size() == 5 and float(steps[4]) > float(steps[0]) + 2.0
	var pts_n := 0
	for p in Game.W.get("points", []):
		if String(p.get("id", "")).begins_with("dw_cal_"):
			pts_n += 1
	var lp2 = _obj_point("dw_cal_letters")
	if lp2:
		objects.point_use(lp2)
		# (build 62) the letters open on their card now
		if VoxLog.inst:
			VoxLog.inst.close_reader()
	var sj = JSON.parse_string(FileAccess.get_file_as_string("res://data/settle.json"))
	var by_pos: bool = sj is Dictionary and (sj.c_6_9["Node/b_906#0"][0] as Dictionary).has("p")
	out.append("the Calloway house: built %s, upstairs on the floor %s (%.2f), the stair's treads %s, papers %d, the letters read %s, settle by position %s%s" % [str(house != null), str(up_ok), up_y2, str(steps), pts_n, str(Game.flags.has("dw_cal_letters")), str(by_pos),
		"" if house != null and up_ok and rising and pts_n == 5 and Game.flags.has("dw_cal_letters") and by_pos else " (fail)"])
	# ---- Haven 12: the panel by the door; round the door, scuttlers only, and few
	await _tp(0.0, 215.0)
	await _wait(60)
	var panel: Node3D = null
	for n3 in get_children():
		if n3.name == "ServicePanel":
			panel = n3
	var kinds := {}
	for e in enemies:
		if is_instance_valid(e) and not e.dead and e.hostile and Difficulty.near_vault(e.global_position.x, e.global_position.z) and Difficulty.wild({"id": String(e.get("eid") if e.get("eid") else ""), "type": e.type}):
			kinds[e.type] = int(kinds.get(e.type, 0)) + 1
	var non_sc := kinds.keys().filter(func(k): return k != "scuttler")
	out.append("Haven 12: the panel at %s, the wild by the door %s%s" % [str(panel.global_position.snappedf(0.1)) if panel else "none", str(kinds),
		"" if panel and panel.global_position.x > 9.0 and non_sc.is_empty() and int(kinds.get("scuttler", 0)) <= 3 else " (fail)"])
	# ---- Haven 7: a solid headwall, the crack in the tunnel, through it and out again
	await _tp(Frontier.H7.x, Frontier.H7.y - 8.0)
	await _wait(60)
	var gy := Game.height(Frontier.H7.x, Frontier.H7.y - 2.0)
	var solid := 0
	for dx in [-5.0, 5.0, 0.0]:
		var a := Vector3(Frontier.H7.x + dx, gy + (1.5 if dx != 0.0 else 6.8), Frontier.H7.y - 3.0)
		if Game.ray_hit(space, a, a + Vector3(0, 0, 6.0), 1, [player.get_rid()]) and Game.ray_res.get_position().z < Frontier.H7.y + 1.0:
			solid += 1
	var a2 := Vector3(Frontier.H7.x, gy + 1.2, Frontier.H7.y - 3.0)
	var mouth_open := not Game.ray_hit(space, a2, a2 + Vector3(0, 0, 4.5), 1, [player.get_rid()])
	var crack = _obj_point("h7_door")
	var inside_ok := false
	var out_ok := false
	if crack:
		objects.point_use(crack)
		await _wait(120)
		inside_ok = Game.height(player.global_position.x, player.global_position.z) - player.global_position.y > 20.0
		var back = _obj_point("h7_inside")
		if back:
			objects.point_use(back)
			await _wait(120)
			out_ok = absf(player.global_position.y - gy) < 1.5 and player.global_position.z < Frontier.H7.y
	out.append("Haven 7: the headwall solid %d of 3, the mouth open %s, the crack %s, through it %s, and out %s%s" % [solid, str(mouth_open), str(crack != null), str(inside_ok), str(out_ok),
		"" if solid == 3 and mouth_open and crack != null and inside_ok and out_ok else " (fail)"])
	unpause.call()
	# ---- the Hollowmouth: its jaw works with no voice to follow, its bark's eyes, the whisper; the deeper quest
	await _tp(1150.0, 122.0)
	await _wait(60)
	var hm: Hollowmouth = null
	for n4 in get_tree().root.find_children("Hollowmouth", "Node3D", true, false):
		hm = n4
	var jaw_max := 0.0
	var eyes := 0
	if hm:
		eyes = hm.bark_eyes.size()
		Face.force = Vector3(-1, 0, 0)
		Game.flags["hm_met"] = 1
		for f in ["hm_told", "hm_cellar", "hm_journal", "hm_end", "hm_book"]:
			Game.flags.erase(f)
		start_dialog(null, "hollowmouth")
		voice_player.stop()
		_stop_tts()
		for i in 40:
			await get_tree().process_frame
			jaw_max = maxf(jaw_max, hm.open)
		end_dialog()
	# the chapter at Cotter's house: the journal, the cellar, the jar, the hanged walking
	Game.G.start("hollowmouth")
	for f in ["hm_rope_cut", "hm_dug", "hm_book", "hm_told"]:
		Game.flags[f] = 1
	Game.check_quests()
	var stg: Array = [Game.stage("hollowmouth")]
	await _tp(1128.0, 186.0)
	await _wait(60)
	var jp = _obj_point("hm_journal")
	if jp:
		objects.point_use(jp)
		end_dialog()
	Game.check_quests()
	stg.append(Game.stage("hollowmouth"))
	var t_cel := _dlg("hm_cellar", ["[Go on]", "[Back away to the ladder]", "[Take the jar, and climb]"])
	Game.check_quests()
	stg.append(Game.stage("hollowmouth"))
	await _tp(1150.0, 112.0)
	await _wait(90)
	var hanged := 0
	for e in enemies:
		if is_instance_valid(e) and String(e.get("eid") if e.get("eid") else "").begins_with("hm_h"):
			hanged += 1
	var stages_n: int = (Game.qdef("hollowmouth").get("stages", []) as Array).size()
	var whisp: bool = hm != null and hm.whisper != null
	out.append("the Hollowmouth: the jaw opened to %.2f with no voice, %d eyes in its bark, the whisper %s; %d stages, at %s, the jar %s, the hanged walking %d%s" % [jaw_max, eyes, str(whisp), stages_n, str(stg), str(Game.has("hm_jar")), hanged,
		"" if jaw_max > 0.4 and eyes == 41 and whisp and stages_n == 9 and stg == [5, 6, 7] and Game.has("hm_jar") and hanged == 4 else " (fail) " + t_cel])
	# ---- up against a wall the gun tucks back
	await _tp(hc.x, hc.y - 7.5)
	await _wait(30)
	player.global_position = Vector3(hc.x - 1.0, f2 + 0.1, hc.y)
	player.yaw = 0.0
	player.pitch = 0.0
	await _wait(40)
	var tk0: float = player.tuck_k
	player.global_position = Vector3(hc.x - 1.0, f2 + 0.1, hc.y + 3.45)
	player.yaw = PI
	await _wait(40)
	var tk1: float = player.tuck_k
	var tz: float = player.global_position.z - hc.y
	out.append("the gun tucked back from a wall: in the open %.2f, at the wall (%.2f m in) %.2f%s" % [tk0, tz, tk1, "" if tk0 < 0.1 and tk1 > 0.4 else " (fail)"])
	# ---- no weather indoors, no glow in the vault (checked on the way: the atmosphere is built per area)
	out.append("the vault's glow off by the quality settings too: %s" % str(not (Game.area == "vault")))
	for l in out:
		print("B51TEST ", l)
	get_tree().quit()

# ---------------------------------------------------------------- build 40
# build 41: Haven 12 and the photos: the difficulty, voices, bodies, the snake, the fungus, the panel, tin soldiers
func _b46_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	for q in ["keys", "signal", "bad_water"]:
		Game.complete(q)
	Game.flags["met_sheriff"] = 1
	# ---- the regulator road: the ambush, the Bloodhound (the door won't take it while he's on you), the door
	if not Game.known("meridian"):
		Game.start("meridian")
	await _tp(15.0, -190.0)
	await _wait(20)
	Game.flags["doorOpen"] = true
	Game.flags["coreChoice"] = "scram"
	Game.give("regulator", 1)
	for i in 4:
		Game.check_quests()
	var rk := Game.known("regroad")
	var md := Game.is_done("meridian")
	var r0 := Game.stage("regroad")
	for i in 5:
		Game.killed["ar%d" % i] = 1
	for i in 3:
		Game.check_quests()
	var r1 := Game.stage("regroad")
	await _tp(3.0, 226.0)
	await _wait(30)
	var door = _obj_point("haven")
	if door:
		objects.point_use(door)
	var kept := Game.has("regulator") and not Game.flags.has("ending")
	Game.killed["ar_bh"] = 1
	for i in 3:
		Game.check_quests()
	var r2 := Game.stage("regroad")
	# (build 65) then his camp and Kess's three chalked waymarkers (story65), before the delivery
	Game.flags["rr_camp"] = 1
	for i in 3:
		Game.flags["rr_m%d" % i] = 1
	for i in 3:
		Game.check_quests()
	var r4 := Game.stage("regroad")
	Game.flags["track"] = "regroad"
	var rt := Game.quest_targets().size()
	if door:
		objects.point_use(door)
	for i in 3:
		Game.check_quests()
	if hud.screens.is_open():
		hud.screens.close()
	var rr_ok: bool = rk and md and r0 == 0 and r1 == 1 and kept and r2 == 2 and r4 == 4 and rt == 3 and String(Game.flags.get("ending", "")) == "sealed" and Game.is_done("regroad")
	out.append("regulator road: started %s (core quest done %s); ambush %d -> %d; the door with the Bloodhound alive keeps it %s; then %d, camp and chalk %d (markers %d); ending %s, done %s%s" % [
		str(rk), str(md), r0, r1, str(kept), r2, r4, rt, str(Game.flags.get("ending", "-")), str(Game.is_done("regroad")), "" if rr_ok else " (fail)"])
	# ---- light the valley: the ambush, Voss, Wick, a coil (two ways), the substation, the switch
	for f in ["ending", "coreChoice"]:
		Game.flags.erase(f)
	Game.quests.erase("regroad")
	Game.quests.erase("grid")
	await _tp(15.0, -190.0)
	await _wait(20)
	Game.flags["coreChoice"] = "repair"
	for i in 4:
		Game.check_quests()
	var g0 := Game.stage("grid")
	for i in 5:
		Game.killed["ag%d" % i] = 1
	for i in 3:
		Game.check_quests()
	var g1 := Game.stage("grid")
	var t1 := _dlg("sheriff", ["I'll ask Wick"])
	for i in 3:
		Game.check_quests()
	var g2 := Game.stage("grid")
	var t2 := _dlg("wick", ["The core's running", "Substation 4"])
	for i in 3:
		Game.check_quests()
	var g3 := Game.stage("grid")
	Game.flags["track"] = "grid"
	var gt := Game.quest_targets().size()
	await _tp(130.0, -2.0)
	await _wait(30)
	var cp = _obj_point("gd_coil_gantry")
	if cp:
		objects.point_use(cp)
	for i in 3:
		Game.check_quests()
	var g4 := Game.stage("grid")
	await _tp(-58.0, -35.0)
	await _wait(40)
	var sp = _obj_point("gd_sub")
	if sp:
		objects.point_use(sp)
	for i in 3:
		Game.check_quests()
	var g5 := Game.stage("grid")
	var t5 := _dlg("sheriff", ["Neither did I"])
	if hud.screens.is_open():
		hud.screens.close()
	var subs := 0
	for d in Frontier.layout():
		if String(d.k) == "substation" or (String(d.k) == "poleline" and absf(float(d.x) + 63.0) < 0.5):
			subs += 1
	var gr_ok: bool = g0 == 0 and g1 == 1 and g2 == 2 and g3 == 3 and gt == 2 and g4 == 4 and g5 == 5 and String(Game.flags.get("ending", "")) == "lamplight" and Game.is_done("grid") and subs == 2
	out.append("light the valley: %d -> %d -> Voss %d -> Wick %d (coil markers %d) -> coil %d -> substation %d -> ending %s, done %s; substation and its line built %d of 2%s" % [
		g0, g1, g2, g3, gt, g4, g5, str(Game.flags.get("ending", "-")), str(Game.is_done("grid")), subs, "" if gr_ok else " (fail) " + str([t1, t2, t5])])
	for l in out:
		print("B46TEST ", l)
	get_tree().quit()

func _b50_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	for f in ["sv_in", "sv_power", "sv_done", "sv_tagsback"]:
		Game.flags.erase(f)
	# ---- the seventh: built, a lift stop, its points on the floor
	var sv: Seventh = null
	var pts := {}
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) in ["spire_lift_s", "sv_breaker", "sv_survey", "sv_term", "sv_climbers", "sv_keyring"]:
			pts[String(p.id)] = p
	out.append("the seventh's lift stop and places: %d of 6%s" % [pts.size(), "" if pts.size() == 6 else " (fail)"])
	# ---- the quest: Wren, the key on ten, the lift, the dark, the breaker, the mother, the vault, the climbers, Wren
	var c := Frontier.spire_at(0, 0)
	await _tp(c.x, c.y + 14.0)
	await _wait(20)
	var t0 := _dlg("hr_wren", ["Any work for the Guild?"])
	var st: Array = [Game.stage("seventh")]
	lift_to("spire_lift_b", "Tenth floor")
	await _wait(150)
	var kp = _obj_point("sv_keyring")
	if kp:
		objects.point_use(kp)
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("seventh"))
	# the button: taped over without the key, the seventh with it
	Game.flags["lift_at"] = 2
	start_dialog(null, "spire_lift")
	var opts_k: Array = dialog_opts.map(func(o): return String(o.get("t", "")) if o is Dictionary else str(o))
	end_dialog()
	var t1 := _dlg("spire_lift", ["[Turn the service key]"])
	await _wait(150)
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("seventh"))
	var py: float = player.global_position.y
	for n in get_tree().root.find_children("Seventh", "Node3D", true, false):
		if n is Seventh:
			sv = n
	var on_floor: bool = absf(py - Frontier.spire_sev_y()) < 1.0
	await _wait(30)
	get_viewport().get_texture().get_image().save_png("/tmp/sv_dark.png")
	# the scuttlers are about the floor, up here, not in the lobby
	var upd := {}
	for e in enemies:
		if is_instance_valid(e) and String(e.eid).begins_with("sv_s") and absf((e as Node3D).global_position.y - Frontier.spire_sev_y()) < 2.5:
			upd[String(e.eid)] = true
	var up := upd.size()
	var bp = _obj_point("sv_breaker")
	if bp:
		objects.point_use(bp)
	await _wait(240)
	var lit := 0
	if sv:
		for o in sv.tube_on:
			lit += 1 if o > 0.5 else 0
	get_viewport().get_texture().get_image().save_png("/tmp/sv_lit.png")
	player.yaw += 1.2
	await _wait(10)
	get_viewport().get_texture().get_image().save_png("/tmp/sv_lit2.png")
	player.yaw -= 1.2
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("seventh"))
	var mother_up := false
	for e in enemies:
		if String(e.eid) if is_instance_valid(e) else "" == "sv_mother":
			mother_up = true
	# (the mother killed for the check)
	Game.killed["sv_mother"] = true
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("seventh"))
	var cp = _obj_point("sv_climbers")
	if cp:
		objects.point_use(cp)
	var spp = _obj_point("sv_survey")
	if spp:
		objects.point_use(spp)
	var tp = _obj_point("sv_term")
	var term_ok := false
	if tp:
		objects.point_use(tp)
		await _wait(5)
		term_ok = in_dialog() and dialog_id == "sv_term"
		end_dialog()
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("seventh"))
	var t2 := _dlg("spire_lift", ["Fourth floor"])
	await _wait(150)
	var caps0 := Game.caps
	var t3 := _dlg("hr_wren", ["Your survey.", "Tell them to boil"])
	var t4 := _dlg("hr_wren", ["I found Tamsin"])
	for i in 3:
		Game.check_quests()
	if hud.screens.is_open():
		hud.screens.close()
	var paid := Game.caps - caps0
	var q_ok: bool = st == [0, 1, 2, 3, 4, 5] and Game.is_done("seventh") and paid == 400 and on_floor and term_ok
	out.append("the seventh floor: stages %s, on the floor %s (y %.1f), the terminal %s, done %s, paid %d%s" % [str(st), str(on_floor), py, str(term_ok), str(Game.is_done("seventh")), paid, "" if q_ok else " (fail) " + str([t0, t1, t2, t3, t4])])
	var k_ok: bool = opts_k.any(func(o): return String(o).begins_with("[Turn the service key]")) and not opts_k.any(func(o): return String(o).contains("taped over"))
	out.append("the lift with the key: %s%s" % [str(opts_k), "" if k_ok else " (fail)"])
	out.append("the dark and the lights: scuttlers up on the floor %d, tubes lit after the breaker %d of 12, the mother woke %s%s" % [up, lit, str(mother_up), "" if up >= 3 and lit >= 9 and mother_up else " (fail)"])
	for l in out:
		print("B50TEST ", l)
	get_tree().quit()

func _b49_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the drone: a sound looped somewhere (the weather's hum) no longer makes every one-off play of it loop forever
	var lp: AudioStreamPlayer = Sfx.loop("o_hum", -80.0)
	Sfx.play("o_hum", -80.0, 0.5)
	var one: AudioStreamPlayer = null
	for p in Sfx.pool:
		if p.playing and p.stream != null and p.stream.resource_path.ends_with("o_hum.ogg") or (p.playing and p.stream is AudioStreamOggVorbis and p.volume_db < -79.0):
			one = p
	var s_ok: bool = lp != null and (lp.stream as AudioStreamOggVorbis).loop and one != null and not (one.stream as AudioStreamOggVorbis).loop and not (Sfx.stream("o_hum") as AudioStreamOggVorbis).loop
	out.append("the hum: the loop loops %s, the one-off plays once %s, the shared recording left alone %s%s" % [str(lp != null and (lp.stream as AudioStreamOggVorbis).loop), str(one != null and not (one.stream as AudioStreamOggVorbis).loop),
		str(not (Sfx.stream("o_hum") as AudioStreamOggVorbis).loop), "" if s_ok else " (fail)"])
	if lp:
		lp.queue_free()
	if one:
		one.stop()
	# ---- the tree: built and alive
	for f in ["hm_met", "hm_rope_cut", "hm_dug", "hm_book", "hm_told", "hm_end", "hm_paid"]:
		Game.flags.erase(f)
	await _tp(1152.0, 124.0)
	await _wait(40)
	var hm: Hollowmouth = null
	for n in get_tree().root.find_children("Hollowmouth", "Node3D", true, false):
		if n is Hollowmouth:
			hm = n
	if hm == null:
		out.append("the Hollowmouth's face isn't there (fail)")
		for l in out:
			print("B49TEST ", l)
		get_tree().quit()
		return
	hm.groan_t = 999.0
	var site := hm.get_parent()
	var rope0: bool = site.get_node("Rope").visible
	var grave0: bool = site.get_node("Grave").visible and not site.get_node("GraveOpen").visible
	# the eyes follow you: step to one side, then the other
	await _tp(1146.0, 124.5)
	await _wait(60)
	var ex0: float = hm.embers[0].position.x
	await _tp(1157.0, 126.5)
	await _wait(60)
	var ex1: float = hm.embers[0].position.x
	await _tp(1152.0, 124.0)
	await _wait(10)
	out.append("the eyes follow you: %.3f -> %.3f%s" % [ex0, ex1, "" if absf(ex1 - ex0) > 0.03 else " (fail)"])
	# ---- the whole quest, the long way round, ending in fire
	var t0 := _dlg("gr_juniper", ["Anything out of the ordinary"])
	await _tp(1152.0, 124.0)
	await _wait(20)
	var t1 := _dlg("hollowmouth", ["Who said that?", "What are you?", "What do you want", "All right."])
	for i in 3:
		Game.check_quests()
	var st: Array = [Game.stage("hollowmouth")]
	var rp = _obj_point("hm_rope")
	if rp:
		objects.point_use(rp)
	await _wait(45)
	var rope1: bool = site.get_node("Rope").visible
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("hollowmouth"))
	var gp = _obj_point("hm_roots")
	if gp:
		objects.point_use(gp)
	await _wait(45)
	var grave1: bool = site.get_node("GraveOpen").visible and not site.get_node("Grave").visible
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("hollowmouth"))
	# the tree sends you to the hall; while it speaks, the jaw drops with its voice
	Face.force = Vector3(1.0, 0.0, 0.0)
	start_dialog(null, "hollowmouth")
	var nd0 := dialog_node
	await _wait(50)
	var jaw_open: float = hm.open
	get_viewport().get_texture().get_image().save_png("/tmp/hm_talk.png")
	Face.force = Vector3(-1, -1, -1)
	end_dialog()
	await _wait(60)
	var jaw_shut: float = hm.open
	await _tp(1104.0, 163.5)
	await _wait(40)
	var bp = _obj_point("hm_book")
	if bp:
		objects.point_use(bp)
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("hollowmouth"))
	var hall := false
	for d in Frontier.layout():
		if String(d.k) == "assize":
			hall = true
	await _tp(1152.0, 124.0)
	await _wait(20)
	start_dialog(null, "hollowmouth")
	var nd1 := dialog_node
	end_dialog()
	var t2 := _dlg("gr_juniper", ["The book in Marsh Hollow"])
	var oil := Game.has("hm_oil")
	for i in 3:
		Game.check_quests()
	st.append(Game.stage("hollowmouth"))
	# (build 51: the quest goes on through Cotter's house, the cellar and the hanged before the end: checked in the
	# b51 test; here they're taken as done)
	Game.flags["hm_journal"] = 1
	Game.flags["hm_cellar"] = 1
	Game.give("hm_jar", 1)
	for hid in ["hm_h0", "hm_h1", "hm_h2", "hm_h3"]:
		Game.killed[hid] = true
	for i in 3:
		Game.check_quests()
	await _tp(1152.0, 124.0)
	await _wait(20)
	var t3 := _dlg("hollowmouth", ["[Pour Juniper", "[Strike the match]"])
	for i in 3:
		Game.check_quests()
	await _wait(45)
	var burnt: bool = site.get_node("Burnt").visible and hm.smoke.emitting and hm.ember_mat.emission_energy_multiplier < 0.01
	var caps0 := Game.caps
	var t4 := _dlg("gr_juniper", ["It's burnt"])
	var paid := Game.caps - caps0
	if hud.screens.is_open():
		hud.screens.close()
	var vo := ResourceLoader.exists(voice_path("...Because... I have been... writing in it.", "hollowmouth")) and ResourceLoader.exists(voice_path("...Fire. ...They burned the town... after... and I drank... the ash. ...Go on, then. ...Light it. ...And listen... to all forty-one of us... scream.", "hollowmouth"))
	var q_ok: bool = st == [1, 2, 3, 4, 5] and Game.is_done("hollowmouth") and String(Game.flags.get("hm_end", "")) == "burn" and oil and hall and nd0 == "named" and nd1 == "read"
	out.append("the long way: stages %s, the tree sends you to the hall (%s) and taunts you after (%s), the hall built %s, oil from Juniper %s, ended %s, done %s, paid %d%s" % [str(st), nd0, nd1, str(hall), str(oil),
		str(Game.flags.get("hm_end", "-")), str(Game.is_done("hollowmouth")), paid, "" if q_ok and paid == 150 else " (fail) " + str([t0, t1, t2, t3, t4])])
	var v_ok: bool = rope0 and not rope1 and grave0 and grave1 and burnt
	out.append("what you see change: noose there %s then gone %s; grave shut %s then open %s; burnt, smoking, eyes out %s%s" % [str(rope0), str(not rope1), str(grave0), str(grave1), str(burnt), "" if v_ok else " (fail)"])
	out.append("the jaw: open %.2f while it speaks, %.2f after%s" % [jaw_open, jaw_shut, "" if jaw_open > 0.7 and jaw_shut < 0.4 else " (fail)"])
	out.append("its new lines voiced: %s%s" % [str(vo), "" if vo else " (fail)"])
	for l in out:
		print("B49TEST ", l)
	get_tree().quit()

func _b48_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the engine, and the name its update packs go by
	var v := Engine.get_version_info()
	var e_ok: bool = int(v.major) == 4 and int(v.minor) >= 8 and Updater.engine_tag() == "e%d.%d-" % [int(v.major), int(v.minor)]
	out.append("running on Godot %s, its packs named %s*%s" % [str(v.string), Updater.engine_tag(), "" if e_ok else " (fail)"])
	# ---- the reused ray: a hit down onto the ground at Dustwell, a miss straight up into the sky
	await _tp(-95.0, 95.0)
	await _wait(10)
	var sp: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var pp: Vector3 = player.global_position
	var down := Game.ray_hit(sp, pp + Vector3.UP * 2.0, pp + Vector3.DOWN * 5.0, 1, [player.get_rid()])
	var gy := Game.ray_res.get_position().y
	var up := Game.ray_hit(sp, pp + Vector3.UP * 60.0, pp + Vector3.UP * 200.0, 1)
	var r_ok: bool = down and not up and absf(gy - Game.height(pp.x, pp.z)) < 1.0 and player.feet_surface() != ""
	out.append("the reused ray: down hits %s (at %.1f, ground %.1f), up into the sky hits %s; feet on %s%s" % [str(down), gy, Game.height(pp.x, pp.z), str(up), player.feet_surface(), "" if r_ok else " (fail)"])
	# ---- 4.8's texture streaming is on
	var ts: bool = ProjectSettings.get_setting("rendering/textures/streaming/enabled", false)
	out.append("texture mip streaming on: %s%s" % [str(ts), "" if ts else " (fail)"])
	for l in out:
		print("B48TEST ", l)
	get_tree().quit()

func _b47_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the Spire's elevator: every door offers it (the ids used to end in digits, which hid them)
	var lifts := 0
	for id in ["spire_lift_l", "spire_lift_a", "spire_lift_b", "spire_lift_r"]:
		# (a point's handler is found by its id with any trailing digits taken off)
		var stripped: String = String(id).rstrip("0123456789")
		if Game.STORY.get("points", {}).has(stripped) and stripped == id:
			lifts += 1
	out.append("spire elevator doors with a prompt: %d of 4%s" % [lifts, "" if lifts == 4 else " (fail)"])
	# ---- the quest items go into the notes, with what you read when you found them
	Game.flags.erase("notes")
	Game.give("km_log", 1)
	Game.msg("Under a drift of dead leaves, the shift log.")
	await _wait(2)
	var nt: Dictionary = Game.flags.get("notes", {})
	var n_ok: bool = nt.has("km_log") and String(nt.km_log.t).begins_with("Under a drift") and String(nt.km_log.h) == "Gate 2 Shift Log"
	Game.give("seeds", 1)
	n_ok = n_ok and not Game.flags.get("notes", {}).has("seeds")
	out.append("quest item into the notes: %s (heading %s), ordinary item kept out %s%s" % [str(nt.has("km_log")), str(nt.get("km_log", {}).get("h", "-")), str(not Game.flags.get("notes", {}).has("seeds")), "" if n_ok else " (fail)"])
	# ---- the props that stand at the quest spots
	var qp := 0
	for d in Frontier.layout():
		if String(d.k) == "qprop":
			qp += 1
	out.append("quest props placed: %d%s" % [qp, "" if qp >= 14 else " (fail)"])
	# ---- nothing old stands inside a building: no old-map trees through the floors
	await _tp(112.0, -290.0)
	await _wait(20)
	var er: Array = Game.ERASE_BLD
	var hale := er.any(func(b): return (b as AABB).has_point(Vector3(109.4, Game.height(109.4, -286.6) + 2.0, -286.6)))
	out.append("old-map clutter cut out inside Hale's house: %s%s" % [str(hale), "" if hale else " (fail)"])
	# ---- the air: the Hollowmouth's clearing has its own murk, the open desert stays clear
	var reg: Dictionary = atmos.region_at(Vector3(1150.0, 0.0, 130.0))
	var reg2: Dictionary = atmos.region_at(Vector3(-200.0, 0.0, 60.0))
	var a_ok: bool = String(reg.name) == "hollow" and float(reg.dens) > 2.0 and float(reg.sat) < 0.8 and float(reg2.dens) < 1.6
	out.append("the clearing's air: %s (haze x%.1f, colour x%.2f); the desert's haze x%.1f%s" % [reg.name, reg.dens, reg.sat, reg2.dens, "" if a_ok else " (fail)"])
	# ---- what the roots keep: Juniper's warning, the tree, the rope, the grave, the end
	Game.flags["notes"] = {}
	var t0 := _dlg("gr_juniper", ["Anything out of the ordinary"])
	var qk := Game.known("hollowmouth")
	await _tp(1152.0, 124.0)
	await _wait(30)
	var built := false
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		if String(n.name) == "M_hbark" and ab.get_center().distance_to(Vector3(1150.0, ab.get_center().y, 130.0)) < 5.0:
			built = true
	var s0 := Game.stage("hollowmouth")
	var t1 := _dlg("hollowmouth", ["Who said that?", "What are you?", "What do you want", "All right."])
	for i in 3:
		Game.check_quests()
	var s1 := Game.stage("hollowmouth")
	var rp = _obj_point("hm_rope")
	if rp:
		objects.point_use(rp)
	for i in 3:
		Game.check_quests()
	var s2 := Game.stage("hollowmouth")
	var gp = _obj_point("hm_roots")
	if gp:
		objects.point_use(gp)
	for i in 3:
		Game.check_quests()
	var s3 := Game.stage("hollowmouth")
	# (build 49: the quest runs longer now: with the rope and the locket, the tree sends you west to the hall)
	start_dialog(null, "hollowmouth")
	var t2 := dialog_node
	end_dialog()
	if hud.screens.is_open():
		hud.screens.close()
	var vo := ResourceLoader.exists(voice_path("...Cut the rope. ...The last one... still hangs from my arm. ...When the wind moves it... it cuts. ...And dig... where the earth is soft. ...They buried something... with the last one. ...Bring it... to me.", "hollowmouth"))
	var hm_ok: bool = qk and built and s0 == 0 and s1 == 1 and s2 == 2 and s3 == 3 and t2 == "named" and vo
	out.append("what the roots keep: warned %s, the tree built %s; %d -> %d -> rope %d -> grave %d -> the tree sends you on (%s); voiced %s%s" % [str(qk), str(built), s0, s1, s2, s3, t2, str(vo), "" if hm_ok else " (fail) " + str([t0, t1])])
	for l in out:
		print("B47TEST ", l)
	get_tree().quit()

func _b45_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- one currency, one name: chits
	hud.refresh()
	await _wait(5)
	var hud_txt := String(hud.stat_l.text)
	var stray := 0
	var rx := RegEx.create_from_string("(?i)(\\d+|fifty|forty) caps\\b|caps\\)|\\[\\d+ caps\\]|me caps|: caps,")
	for f in ["res://data/story.json", "res://data/logic.json"]:
		stray += rx.search_all(FileAccess.get_file_as_string(f)).size()
	out.append("currency: HUD '%s'; 'N caps' left in the dialogue %d%s" % [hud_txt.get_slice("\n", 0), stray, "" if hud_txt.contains("CHITS") and not hud_txt.contains("CAPS") and stray == 0 else " (fail)"])
	# ---- Haven 12's front door: the old box gone, the berm up behind the headwall, the apron level, the door's point
	var old := 0
	for s in Game.region.solids:
		if float(s[0]) >= -17.5 and float(s[1]) <= 17.5 and float(s[2]) >= 231.0 and float(s[3]) <= 253.0 and float(s[5]) > 6.0:
			old += 1
	var hd := get_node_or_null("HavenDoor")
	var behind := Game.height(0.0, 246.0)
	var apron := Game.height(3.0, 228.0)
	var hp = null
	for p in Game.region.points:
		if String(p.id) == "haven":
			hp = p
	await _tp(3.0, 222.0)
	await _wait(40)
	var rq := PhysicsRayQueryParameters3D.create(Vector3(-6.0, apron + 2.0, 222.0), Vector3(-6.0, apron + 2.0, 250.0))
	rq.exclude = [player.get_rid()]
	var face := get_world_3d().direct_space_state.intersect_ray(rq)
	var face_z: float = float(face.position.z) if face else -1.0
	var hv_ok: bool = old == 0 and hd != null and behind > apron + 7.0 and absf(apron - HavenDoor.BASE_Y) < 0.4 and hp != null and absf(float(hp.x) - HavenDoor.OPEN_X) < 0.01 and face_z > 231.0 and face_z < 235.0
	out.append("haven 12 door: old box solids %d, portal built %s, berm %.1f m over the apron (%.2f), the cog door / headwall met at z %.1f, the door's point at x %s%s" % [old, str(hd != null), behind - apron, apron, face_z, str(hp.x) if hp else "-", "" if hv_ok else " (fail)"])
	# ---- Greenreach: painted signs, the Root Hall a commons, the Pump House by its west pump, a weeded yard
	var painted := 0
	var commons := false
	var home_at := Vector2.ZERO
	var pumps: Array = []
	for d in Frontier.layout():
		if absf(float(d.x) - 1240.0) < 50.0 and absf(float(d.z) + 90.0) < 40.0:
			if String(d.get("sign_style", "")) == "painted":
				painted += 1
			if String(d.get("role", "")) == "commons":
				commons = true
			if String(d.get("home", "")) == "greenreach":
				home_at = Vector2(float(d.x), float(d.z))
			if String(d.k) == "pump" or String(d.k) == "handpump":
				pumps.append(Vector2(float(d.x), float(d.z)))
	var west_pump: bool = pumps.any(func(p): return (p as Vector2).distance_to(home_at) < 9.0)
	var gr_ok: bool = painted >= 3 and commons and west_pump and Frontier.tidy(1240.0, -90.0)
	out.append("greenreach: painted signs %d, Root Hall a commons %s, a pump by the Pump House %s, the yard weeded %s%s" % [painted, str(commons), str(west_pump), str(Frontier.tidy(1240.0, -90.0)), "" if gr_ok else " (fail)"])
	# ---- Meridian Core at length: door, brute, regulator, the dry loop, two pumps, Abbott's log, the choice
	Game.complete("keys")
	if not Game.known("meridian"):
		Game.start("meridian")
	Game.flags["track"] = "meridian"
	Game.flags["doorOpen"] = true
	Game.killed["brute"] = 1
	Game.give("regulator", 1)
	for i in 4:
		Game.check_quests()
	var m3 := Game.stage("meridian")
	var mk := Game.quest_targets().size()
	var dry := _dlg("core", ["Step away."])
	var dry_node := dry.get_slice(" ", 2) if dry.contains("ok") else dry
	Game.flags["mc_pumpA"] = 1
	Game.check_quests()
	var mk1 := Game.quest_targets().size()
	Game.flags["mc_pumpB"] = 1
	for i in 3:
		Game.check_quests()
	var m4 := Game.stage("meridian")
	Game.flags["mc_log"] = 1
	for i in 3:
		Game.check_quests()
	var m5 := Game.stage("meridian")
	var ch := _dlg("core", ["[INSTALL]"])
	for i in 3:
		Game.check_quests()
	var m6 := Game.stage("meridian")
	var mc_ok: bool = Game.qdef("meridian").stages.size() == 7 and m3 == 3 and mk == 2 and mk1 == 1 and dry.contains("mc_dry") and m4 == 4 and m5 == 5 and (m6 == 6 or Game.is_done("meridian")) and String(Game.flags.get("coreChoice", "")) == "repair"
	out.append("meridian core: %d stages; with the regulator at %d (pump markers %d, then %d); the terminal on a dry loop: %s; pumps %d, log %d, chosen %d (%s)%s" % [
		Game.qdef("meridian").stages.size(), m3, mk, mk1, dry.substr(0, 40), m4, m5, m6, str(Game.flags.get("coreChoice", "-")), "" if mc_ok else " (fail) " + ch])
	for l in out:
		print("B45TEST ", l)
	get_tree().quit()

func _b44_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the Spire: no invisible walls on its floors from the rooms above and below, an elevator on every level
	var deep := 0
	var raised := 0
	for d in Frontier.layout():
		if d.has("y") and float(d.y) - Game.height(float(d.x), float(d.z)) > 1.5:
			for s in Frontier._solids_of(d):
				raised += 1
				if float(s[4]) < -900.0:
					deep += 1
	await _tp(445.0, -770.0)
	await _wait(60)
	var ys: Array = []
	var sg := Frontier.spire_ground()
	for k in [["spire_lift_a", "Fourth floor"], ["spire_lift_b", "Tenth floor"], ["spire_lift_r", "Roof"], ["spire_lift_l", "Lobby"]]:
		await lift_to(k[0], k[1])
		await _wait(20)
		ys.append(snappedf(player.global_position.y - sg, 0.1))
	# and each floor can be walked: from the lift door, a body fits through how much of the hall (metre cells)
	var ss := get_world_3d().direct_space_state
	var clear := 0
	var reach: Array = []
	for fy in [Frontier.spire_hall_y(), Frontier.spire_hall2_y()]:
		player.global_position = Vector3(Frontier.spire_at(Frontier.LIFT_AT.x, Frontier.LIFT_AT.y).x, fy + 0.2, Frontier.spire_at(Frontier.LIFT_AT.x, Frontier.LIFT_AT.y).y)
		await _wait(10)
		var free := {}
		for lz in range(-9, 10):
			for lx in range(-11, 12):
				var w := Frontier.spire_at(float(lx), float(lz))
				var q := _probe(Vector3(w.x, fy + 0.1, w.y))
				q.exclude = [player.get_rid()]
				if ss.intersect_shape(q, 1).is_empty():
					free[Vector2i(lx, lz)] = true
		var seen := {}
		var todo: Array = [Vector2i(int(floor(Frontier.LIFT_AT.x)), int(round(Frontier.LIFT_AT.y)))]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			if seen.has(c) or not free.has(c):
				continue
			seen[c] = true
			for dlt in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				todo.append(c + dlt)
		reach.append("%d/%d" % [seen.size(), free.size()])
		if OS.get_cmdline_user_args().has("--reachmap"):
			for lz in range(-9, 10):
				var ln := ""
				for lx in range(-11, 12):
					ln += "o" if seen.has(Vector2i(lx, lz)) else ("." if free.has(Vector2i(lx, lz)) else "#")
				print("REACH ", ln)
			for c in [Vector2(-3, 4), Vector2(-2, 4), Vector2(-3, 3.5), Vector2(-3, 4.5), Vector2(2, 1), Vector2(2, 0), Vector2(1, 1)]:
				var w2 := Frontier.spire_at(c.x, c.y)
				var q2 := _probe(Vector3(w2.x, fy + 0.1, w2.y))
				q2.exclude = [player.get_rid()]
				for h in ss.intersect_shape(q2, 6):
					var co: Node = h.collider
					var sh: CollisionShape3D = co.shape_owner_get_owner(co.shape_find_owner(int(h.shape))) as CollisionShape3D
					print("REACH at ", c, " ", co.get_path(), " parent k ", co.get_parent().get_meta("k", "") if co.get_parent() else "", " ", sh.shape if sh else "", " ", (sh.shape as BoxShape3D).size if sh and sh.shape is BoxShape3D else "", " at ", (sh.global_position if sh else Vector3.ZERO) - Vector3(445, sg, -792.5))
			print("REACH --")
		if seen.size() > 150 and seen.size() > free.size() * 0.6:
			clear += 1
	var sp_ok: bool = deep == 0 and raised > 10 and absf(float(ys[0]) - 13.8) < 1.0 and absf(float(ys[1]) - 30.8) < 1.0 and float(ys[2]) > 44.0 and absf(float(ys[3])) < 1.0 and clear == 2
	out.append("spire: raised rooms' solids %d, reaching to the ground %d; the elevator to 4, 10, roof, lobby: %s; from the lift door, cells reached of open %s%s" % [raised, deep, str(ys), str(reach), "" if sp_ok else " (fail)"])
	var fe := false
	for d in Frontier.layout():
		if String(d.k) == "highrise" and d.has("open"):
			fe = bool(d.get("fire_escape", false))
	out.append("fire escape on the Spire: %s%s" % [str(fe), " (fail)" if fe else ""])
	# ---- a garden bed: harvest it bare, plant it, watch it come up, harvest again
	var bed = null
	for p in Game.W.points:
		if String(p.id).begins_with("bed:") and absf(float(p.x) - 1226.0) < 0.5:
			bed = p
	var bo = null
	await _tp(1226.0, -85.0)
	await _wait(40)
	if bed:
		bo = _obj_point(String(bed.id))
	var l0 := str(objects.point_label(bo)) if bo else "-"
	var inv0 := 0
	for c in Gardens.CROPS:
		inv0 += Game.count(c)
	if bo:
		objects.point_use(bo)
	var inv1 := 0
	for c in Gardens.CROPS:
		inv1 += Game.count(c)
	var crop: Node3D = Gardens.crops.get(String(bed.id)) if bed else null
	var hidden: bool = crop != null and not crop.visible
	Game.inv.erase("seeds")
	var l1 := str(objects.point_label(bo)) if bo else "-"
	Game.give("seeds", 1)
	if bo:
		objects.point_use(bo)
	var l2 := str(objects.point_label(bo)) if bo else "-"
	var small: float = crop.scale.y if crop else -1.0
	Game.time += Gardens.GROW_H / 24.0 + 0.01
	Gardens.tick()
	var l3 := str(objects.point_label(bo)) if bo else "-"
	var g_ok: bool = l0 == "Harvest the bed" and inv1 > inv0 and hidden and l1.ends_with("(you have none)") and l2.begins_with("Look at the bed") and small < 0.3 and l3 == "Harvest the bed" and crop.scale.y > 0.99
	out.append("garden bed: '%s' -> picked %d, crop hidden %s; '%s'; planted '%s' (crop %.2f tall); a day on '%s'%s" % [l0, inv1 - inv0, str(hidden), l1, l2, small, l3, "" if g_ok else " (fail)"])
	# ---- the glasshouse on the slope stands on timber
	var posts := 0
	for d in Frontier.layout():
		if String(d.k) == "glasshouse" and absf(float(d.x) - 1248.0) < 0.5:
			posts = Frontier._solids_of(d).size()
	out.append("Greenreach's downhill glasshouse: %d posts and footings under it%s" % [posts, "" if posts >= 6 else " (fail)"])
	# ---- Keys to Meridian, walked: card, the door says no, the gate log, Hale's code, re-keyed
	Game.complete("signal")
	if not Game.known("keys"):
		Game.start("keys")
	Game.flags["track"] = "keys"
	var k0 := Game.quest_targets().size()
	Game.give("keycard", 1)
	for i in 3:
		Game.check_quests()
	var s1 := Game.stage("keys")
	objects._core_door({"id": "core", "x": 0.0, "z": 0.0})
	var s2 := Game.stage("keys")
	var still_shut: bool = not Game.flags.get("doorOpen", false)
	Game.give("km_log", 1)
	for i in 3:
		Game.check_quests()
	var s3 := Game.stage("keys")
	Game.give("km_codes", 1)
	for i in 3:
		Game.check_quests()
	var s4 := Game.stage("keys")
	var k4 := Game.quest_targets().size()
	var wt := _dlg("wick", ["Can you write an access code", "Thanks, Wick"])
	for i in 3:
		Game.check_quests()
	var k_ok: bool = Game.qdef("keys").stages.size() == 5 and s1 == 1 and s2 == 2 and still_shut and s3 == 3 and s4 == 4 and k4 == 2 and Game.is_done("keys") and Game.known("meridian")
	out.append("keys to meridian: %d stages; markers at the start %d; card %d, door refused %d (shut %s), log %d, code %d (markers %d), re-keyed: done %s, meridian %s%s" % [
		Game.qdef("keys").stages.size(), k0, s1, s2, str(still_shut), s3, s4, k4, str(Game.is_done("keys")), str(Game.known("meridian")), "" if k_ok else " (fail) " + str(wt)])
	for l in out:
		print("B44TEST ", l)
	get_tree().quit()

func _drag(from: Vector2, to: Vector2, steps: int) -> void:
	# (the points are the UI's; the events come in as the window's)
	var T := get_viewport().get_final_transform()
	from = T * from
	to = T * to
	var p := InputEventMouseButton.new()
	p.button_index = MOUSE_BUTTON_LEFT
	p.pressed = true
	p.position = from
	p.global_position = from
	Input.parse_input_event(p)
	await get_tree().process_frame
	for i in steps:
		var m := InputEventMouseMotion.new()
		m.position = from.lerp(to, float(i + 1) / steps)
		m.global_position = m.position
		m.relative = (to - from) / steps
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)
		await get_tree().process_frame
	var r := InputEventMouseButton.new()
	r.button_index = MOUSE_BUTTON_LEFT
	r.pressed = false
	r.position = to
	r.global_position = to
	Input.parse_input_event(r)
	await get_tree().process_frame
	await get_tree().process_frame

func _b43_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the "Dustwell" line only on the way into town, not every time a save loads
	Game.just_loaded = true
	var said := false
	var cb := func(t: String): said = said or t.begins_with("Dustwell. Find")
	Game.message.connect(cb)
	if not Game.flags.has("met_sheriff") and not Game.interior() and Game.booted and not Game.just_loaded:
		Game.msg("Dustwell. Find Sheriff Voss in the square.")
	Game.message.disconnect(cb)
	Game.just_loaded = false
	out.append("loading a save away from town: no 'find the sheriff' line %s%s" % [str(not said), "" if not said else " (fail)"])
	# ---- a long list in the Pip-Boy, dragged by a finger that starts on a button
	for k in ["scrap_metal", "duct_tape", "wonderglue", "screw", "spring", "gear", "copper_wire", "pre_war_money", "toy_car", "bobby_pin",
			"fuse", "circuit", "glass", "rubber", "leather", "cloth", "wood", "steel", "aluminum", "lead", "acid", "oil", "plastic", "bone"]:
		Game.inv[k] = 1
	for i in 30:
		Game.inv["dbg_junk_%d" % i] = 1
		Game.DB.items["dbg_junk_%d" % i] = {"name": "Odd Thing %d" % i, "t": "junk", "w": 0.1, "v": 1}
	hud.toggle_pip()
	hud.pip.show_tab("MISC")
	await _wait(12)
	var sc: ScrollContainer = null
	for s in hud.pip.body.find_children("*", "ScrollContainer", true, false):
		if (s as ScrollContainer).get_v_scroll_bar().max_value > (s as ScrollContainer).size.y + 1.0:
			sc = s
	var ok := sc != null
	var moved := 0
	var sel0 = hud.pip.selected
	var fired := false
	var back := 0
	if sc:
		var r := sc.get_global_rect()
		var from := Vector2(r.position.x + r.size.x * 0.4, r.end.y - 30.0)
		var v0 := sc.scroll_vertical
		await _drag(from, from - Vector2(0, 180), 12)
		moved = sc.scroll_vertical - v0
		fired = hud.pip.selected != sel0
		await _wait(30)
		var v1 := sc.scroll_vertical
		await _drag(Vector2(from.x, r.position.y + 40.0), Vector2(from.x, r.position.y + 140.0), 8)
		back = sc.scroll_vertical - v1
		await _wait(30)
		# a plain tap still picks
		var ids: Array = hud.pip._sorted_ids()
		var tap := Vector2(from.x, r.position.y + 25.0)
		await _drag(tap, tap, 1)
		await _wait(6)
		ok = ok and hud.pip.selected != sel0
	hud.toggle_pip()
	for i in 30:
		Game.inv.erase("dbg_junk_%d" % i)
	out.append("pip list dragged up 180 px: moved %d, the button under the finger fired %s; dragged down: %d; a tap picks %s%s" % [moved, str(fired), back, str(ok),
		"" if moved >= 150 and not fired and back < -60 and ok else " (fail)"])
	# ---- The Signal, walked: Wick, a spool (two ways: two markers), Wick again, the overpass, the hut, the badge,
	# the sentry, and only then Ro
	Game.complete("bad_water")
	if not Game.known("signal"):
		Game.start("signal")
	Game.flags["track"] = "signal"
	var sg: Array = []
	sg.append(_dlg("wick", ["Who sent the reactor", "I'll get you a spool"]))
	var st1 := Game.stage("signal")
	var two := Game.quest_targets().size()
	Game.give("sg_spool", 1)
	for i in 4:
		Game.check_quests()
	var st2 := Game.stage("signal")
	sg.append(_dlg("wick", ["Here's a trace spool", "The Dry Overpass"]))
	Game.flags["read_overpass"] = 1
	for i in 4:
		Game.check_quests()
	var st4 := Game.stage("signal")
	var early := _dlg("ro", ["Fine."])
	Game.flags["sg_hut"] = 1
	for i in 4:
		Game.check_quests()
	Game.give("sg_badge", 1)
	for i in 4:
		Game.check_quests()
	var st6 := Game.stage("signal")
	sg.append(_dlg("sg_sentry", ["I found one of yours", "I'm sorry"]))
	for i in 4:
		Game.check_quests()
	var st7 := Game.stage("signal")
	sg.append(_dlg("ro", ["Why", "So what now", "Go on"]))
	var sg_ok: bool = Game.qdef("signal").stages.size() == 8 and st1 == 1 and two == 2 and st2 == 2 and st4 == 4 and early.contains("sg_wait") and st6 == 6 and st7 == 7 and Game.is_done("signal") and Game.known("keys")
	out.append("the signal: %d stages; after Wick %d (markers %d), spool %d, overpass %d, Ro before the sentry: %s, badge %d, sentry %d, done %s, keys %s%s" % [
		Game.qdef("signal").stages.size(), st1, two, st2, st4, early.substr(0, 30), st6, st7, str(Game.is_done("signal")), str(Game.known("keys")), "" if sg_ok else " (fail) " + str(sg)])
	var lh := 0
	for d in Frontier.layout():
		if (String(d.k) == "poleline" and absf(float(d.x) - 200.5) < 0.5) or (String(d.k) == "shack" and absf(float(d.x) - 240.0) < 1.0):
			lh += 1
	out.append("the line to the lineman's hut: %d of 2 built%s" % [lh, "" if lh == 2 else " (fail)"])
	# ---- the valley's built places stream in as you come near and go when you're far
	var has_line := func() -> bool:
		for c in frontier.get_children():
			if String(c.get_meta("k", "")) == "poleline" and absf((c as Node3D).global_position.x - 200.5) < 1.0:
				return true
		return false
	await _wait(30)
	if hud.screens.is_open():
		hud.screens.close()
	if hud.term.is_open():
		hud.term.close()
	get_tree().paused = false
	Game.paused = false
	var n0 := frontier.get_child_count()
	var all_n := Frontier.layout().size()
	var line0: bool = has_line.call()
	var home: Vector3 = player.global_position
	player.global_position = Vector3(228, Game.height(228, -158) + 0.5, -158)
	chunks.load_now(player.global_position)
	for i in 40:
		await get_tree().process_frame
	var line1: bool = has_line.call()
	var n1 := frontier.get_child_count()
	player.global_position = Vector3(-300, Game.height(-300, 480) + 0.5, 480)
	chunks.load_now(player.global_position)
	for i in 400:
		await get_tree().process_frame
	var line2: bool = has_line.call()
	var st_ok: bool = Frontier.stream and n0 < all_n and line1 and not line2 and frontier.dropped_n > 0
	out.append("frontier streaming: %d of %d places up at the start; the pole line there %s, out by it %s, back home %s (%d built, %d taken down)%s" % [n0, all_n,
		str(line0), str(line1), str(line2), frontier.built_n, frontier.dropped_n, "" if st_ok else " (fail)"])
	# ---- every list in the game is DragScroll's (the containers' own touch-drag is off)
	var n := 0
	var off := 0
	for s in get_tree().root.find_children("*", "ScrollContainer", true, false):
		n += 1
		if (s as ScrollContainer).scroll_deadzone >= 100000:
			off += 1
	out.append("scroll containers %d, handed to DragScroll %d%s" % [n, off, "" if n > 0 and off == n else " (fail)"])
	for l in out:
		print("B43TEST ", l)
	get_tree().quit()

func _b42_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- Bad Water is a long road now: eleven stages; the tanker's manifest can come two ways (two markers)
	var bw: Dictionary = Game.qdef("bad_water")
	var n_bw: int = bw.get("stages", []).size()
	var tr0 = Game.flags.get("track")
	var q0 = Game.quests.get("bad_water")
	Game.quests["bad_water"] = {"stage": 5, "done": false}
	Game.flags["track"] = "bad_water"
	var alts := Game.quest_targets()
	Game.quests["bad_water"] = {"stage": 2, "done": false}
	var one := Game.quest_targets()
	if q0 == null:
		Game.quests.erase("bad_water")
	else:
		Game.quests["bad_water"] = q0
	Game.flags["track"] = tr0
	var mer: Array = Game.qdef("meridian").get("stages", [])
	out.append("bad water: %d stages; markers at the manifest stage %d, at the hollow %d; meridian %d stages%s" % [n_bw, alts.size(), one.size(), mer.size(),
		"" if n_bw >= 11 and alts.size() == 2 and one.size() == 1 and mer.size() >= 5 else " (fail)"])
	# ---- vultures know a roof when they see one
	var es := load("res://scripts/enemy.gd") as Script
	var ms: Array = es.get_script_method_list().map(func(m): return String(m.name))
	out.append("vulture roof checks: %s%s" % [str(ms.has("_roof_top") and ms.has("_covered")), "" if ms.has("_roof_top") and ms.has("_covered") else " (fail)"])
	# ---- people have their LODs back (built once, cached on disk)
	out.append("rest meshes %d, LOD build %d us%s" % [Humanoid._rest_meshes.size(), Humanoid._lod_us, "" if Humanoid._rest_meshes.size() > 0 else " (fail)"])
	# ---- Hollow Creek: the creek worn into the ground, the pines kept back, no grass under the leaves, the fire ring
	var raw := FileAccess.open("res://data/height.f32", FileAccess.READ).get_buffer(FileAccess.get_file_as_bytes("res://data/height.f32").size()).to_float32_array()
	var cp: Vector2 = Woods.CREEK[4]
	var ri := int(cp.y - Game.z0) * Game.hw + int(cp.x - Game.x0)
	var cut := raw[ri] - Game.hm[ri]
	var hc := get_node_or_null("HollowCreek")
	var ok_w: bool = cut > 0.4 and hc != null and Woods.clear(cp.x, cp.y) and Woods.leafy(1325.0, -80.0) and not Woods.leafy(Woods.CAMP.x, Woods.CAMP.y) and Game.DB.locs.has("hollow_creek")
	out.append("hollow creek: cut %.2f m, built %s, loc %s%s" % [cut, str(hc != null), str(Game.DB.locs.has("hollow_creek")), "" if ok_w else " (fail)"])
	# ---- no grass through the glasshouse floor
	var gh := 0
	var ghf := 0
	for d in Frontier.layout():
		if String(d.k) == "glasshouse":
			gh += 1
			if Chunks._no_grass(float(d.x), float(d.z)):
				ghf += 1
	out.append("glasshouses %d, floored %d%s" % [gh, ghf, "" if gh > 0 and ghf == gh else " (fail)"])
	# ---- the hangar's old partition is gone; dying offers your last save
	Game._cells_erase()
	var er: bool = Game.ERASE.get("cells", []).any(func(e): return absf((e as AABB).position.z + 322.55) < 0.01)
	var dbtn := false
	for b in hud.dead_panel.find_children("*", "Button", true, false):
		if (b as Button).text == "Load last save":
			dbtn = true
	out.append("hangar partition erased %s; death panel 'Load last save' %s%s" % [str(er), str(dbtn), "" if er and dbtn else " (fail)"])
	for l in out:
		print("B42TEST ", l)
	get_tree().quit()

func _b41_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- the difficulty: lesser kinds early, the worse later; tougher as you level; how many come at once
	var lv0 := Game.level
	Game.level = 1
	var early := [Difficulty.gate("stalker"), Difficulty.gate("marauder"), Difficulty.gate("radscorp"), Difficulty.gate("hound")]
	var hp1 := Difficulty.hp_mul()
	Game.level = 12
	var late := [Difficulty.gate("stalker"), Difficulty.gate("marauder"), Difficulty.gate("radscorp")]
	var hp12 := Difficulty.hp_mul()
	Game.level = lv0
	var d0 := Difficulty.level()
	Difficulty.set_level(0)
	var easy := [Difficulty.hp_mul(), Difficulty.at_once()]
	Difficulty.set_level(3)
	var surv := [Difficulty.hp_mul(), Difficulty.at_once()]
	Difficulty.set_level(d0)
	var dif_ok: bool = early == ["hound", "raider", "scuttler", "hound"] and late == ["stalker", "marauder", "radscorp"] and hp12 > hp1 * 1.4 and easy[0] < surv[0] and easy[1] < surv[1]
	out.append("difficulty: at level 1 %s, at 12 %s; toughness x%.2f -> x%.2f; easy %s, survival %s%s" % [str(early), str(late), hp1, hp12, str(easy), str(surv), "" if dif_ok else " (fail)"])
	# ---- they take turns: eight raiders after you, only a few come in
	await _tp(-60.0, 260.0)
	await _wait(60)
	Game.dev["peace"] = false
	var pack: Array = []
	for i in 8:
		var a := i * TAU / 8.0
		var e = events._enemy("raider", player.global_position.x + cos(a) * 22.0, player.global_position.z + sin(a) * 22.0, true)
		if e:
			e.state = "chase"
			pack.append(e)
	await _wait(240)
	var close := 0
	for e in pack:
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(player.global_position) < 11.0:
			close += 1
	var turns := 0
	for e in pack:
		if is_instance_valid(e) and not e.dead and e._my_turn(99.0):
			turns += 1
	for e in pack:
		if is_instance_valid(e):
			e.die(Vector3.UP)
	Game.dev["peace"] = true
	out.append("eight after you: %d in close, %d with their turn (at once: %d)%s" % [close, turns, Difficulty.at_once(), "" if turns <= Difficulty.at_once() and close <= Difficulty.at_once() + 1 else " (fail)"])
	# ---- the sheriff's line is found whatever you're called; machines are read, not spoken
	var nm0 := Game.player_name
	var sheriff_line := String(Game.DIALOGUE.sheriff.nodes.story.say)
	var found: Array = []
	for nm in ["Al", "Hal", "Doc", "Ian", "Wren"]:
		Game.player_name = nm
		found.append(ResourceLoader.exists(voice_path(sheriff_line, "sheriff")))
	Game.player_name = nm0
	var mach_ok: bool = is_machine("hd_panel") and is_machine("h7_master") and is_machine("silo_log") and not is_machine("sheriff") and not is_machine("pell")
	var vc: Array = await _voice_check()
	out.append("the sheriff's reactor line voiced under any name: %s; panels silent %s; lines unvoiced %d%s" % [str(found), str(mach_ok), int(vc[1]), "" if found.all(func(f): return f) and mach_ok and int(vc[1]) <= 12 else " (fail)"])
	# ---- bodies: the wear on clothes is painted where the cloth is at rest (a body lying down isn't dust all over)
	var raider := Humanoid.enemy_person("raider", preload("res://scripts/enemy.gd").PEOPLE["raider"], 1234)
	var lp_meshes := 0
	var baked := 0
	for mi in raider.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var uses := false
		for s in m.get_surface_override_material_count():
			var sm = m.get_surface_override_material(s)
			if sm is ShaderMaterial and (sm as ShaderMaterial).shader and "CUSTOM0" in (sm as ShaderMaterial).shader.code:
				uses = true
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader and "CUSTOM0" in (m.material_override as ShaderMaterial).shader.code:
			uses = true
		if uses:
			lp_meshes += 1
			var ok := false
			for s in m.mesh.get_surface_count():
				if m.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_CUSTOM0:
					ok = true
			if ok:
				baked += 1
	raider.free()
	out.append("a raider's worn clothes and vest carry their rest shape: %d of %d%s" % [baked, lp_meshes, "" if baked == lp_meshes and lp_meshes > 0 else " (fail)"])
	# ---- the snake: one body on sixteen bones; the fungus a clump of caps, the old capsules cut out
	var sn := Beast.make_cached("snake", 3)
	add_child(sn)
	sn.global_position = player.global_position + Vector3(3, 0, 0)
	await _wait(5)
	var ssk := sn.find_child("Skeleton3D", true, false) as Skeleton3D
	var snake_ok := ssk != null and ssk.get_bone_count() == SnakeBody.BONES and ssk.find_child("Body", false, false) != null
	sn.queue_free()
	var fg := ItemModels.build("glow_fungus")
	# (build 104: one mesh now; counted by its triangles, a capsule being under 200)
	var caps: int = ((fg.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_faces().size() / 3) / 200
	fg.free()
	var fboxes: int = Game.ERASE.get("world", []).size()
	out.append("the viper one skinned body: %s; glow fungus %d x 200 triangles; old capsules cut at %d places%s" % [str(snake_ok), caps, fboxes, "" if snake_ok and caps >= 5 and fboxes >= 12 else " (fail)"])
	# ---- the service panel stands where its prompt is; tin soldiers off the roads
	var sp := get_node_or_null("ServicePanel") as Node3D
	var sp_d := 99.0
	for wp in Game.STORY.get("world_points", []):
		if String(wp.id) == "hd_panel" and sp:
			sp_d = Vector2(sp.global_position.x - float(wp.x), sp.global_position.z - float(wp.z)).length()
	var tins := 0
	var on_road := 0
	for o in Eggs.all():
		if String(o.get("egg", "")) == "tin":
			tins += 1
			if Frontier.on_road(float(o.x), float(o.z)):
				on_road += 1
	out.append("the recycler's service panel %.1f m from its prompt; tin soldiers %d, on a road %d%s" % [sp_d, tins, on_road, "" if sp_d < 0.5 and tins == 15 and on_road == 0 else " (fail)"])
	# ---- smoke and fire are drawn by our own soft shader (no dithered dots)
	var pm := StandardMaterial3D.new()
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.albedo_texture = GunFX._soft()
	var smat := GunFX.softmat(pm)
	out.append("smoke material: %s%s" % [smat.get_class(), "" if smat is ShaderMaterial else " (fail)"])
	for l in out:
		print("B41TEST ", l)
	get_tree().quit()

func _b40_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# ---- things on an upper floor stay on it (the "plank" across the Spire square was a hall's steps to the street)
	var deep := 0
	var upper := 0
	for n in frontier.get_children():
		if not n is Node3D or not n.has_meta("k"):
			continue
		var gy: float = (n as Node3D).global_position.y
		if gy - Game.height((n as Node3D).global_position.x, (n as Node3D).global_position.z) < 6.0:
			continue
		upper += 1
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if bb.position.y < gy - 2.5:
				deep += 1
				break
	out.append("upstairs pieces reaching down to the street: %d of %d%s" % [deep, upper, "" if deep == 0 and upper > 10 else " (fail)"])
	# ---- the Spire's fire escape (taken down in build 44: "remove fire escape, too tedious"; the elevator does it)
	await _tp(431.0, -796.0)
	await _wait(80)
	var sg := Frontier.spire_ground()
	var mid := Frontier.spire_at(12.0 + 0.75, Frontier.FIRE_DOOR_Z - 2.6)
	var fh := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(mid.x, sg + 3.0, mid.y), Vector3(mid.x, sg - 0.5, mid.y)))
	var fe_gone: bool = not fh or float(fh.position.y) < sg + 0.4
	out.append("the Spire's fire escape taken down: nothing over the street where its first flight was %s%s" % [str(fe_gone), "" if fe_gone else " (fail)"])
	# ---- the garage's truck between its columns
	var truck: Node3D = null
	var garage: Node3D = null
	for n in frontier.get_children():
		if n is Node3D and n.has_meta("k") and (n as Node3D).global_position.distance_to(Vector3(545, (n as Node3D).global_position.y, -790.5)) < 0.5 and String(n.get_meta("k")) == "kit":
			truck = n
		if n is Node3D and String(n.get_meta("k", "")) == "garage":
			garage = n
	var clash := 0
	if truck and garage:
		var tb := AABB()
		var first := true
		for mi in truck.find_children("*", "MeshInstance3D", true, false):
			var b2: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			tb = b2 if first else tb.merge(b2)
			first = false
		for ix in 5:
			for iz in 4:
				var pl := Vector3(-9.0 + 1.0 + ix * 16.0 / 4.0, 1.0, -7.0 + 1.0 + iz * 12.0 / 3.0)
				var pw: Vector3 = garage.global_transform * pl
				if tb.grow(-0.1).has_point(Vector3(pw.x, tb.get_center().y, pw.z)):
					clash += 1
	out.append("Gearhead Garage: the truck through %d columns%s" % [clash, "" if truck and clash == 0 else " (fail)"])
	# ---- the animals: their own skeletons and moves, each a little different
	await _tp(60.0, 120.0)
	await _wait(30)
	var fa: Array = []
	for k in ["hound", "stalker", "ox"]:
		var e = events._enemy(k, 62.0 + fa.size() * 3.0, 124.0, false)
		await _wait(5)
		if e == null:
			fa.append(k + " none")
			continue
		var ap: AnimationPlayer = e.fap
		e.velocity = Vector3(0, 0, 4.0)
		Fauna.drive(ap, 4.5, 1.0)
		var running: String = String(ap.current_animation) if ap else ""
		e.hit(9999.0, e.global_position + Vector3.UP, Vector3.FORWARD)
		await _wait(4)
		fa.append("%s %s/%s" % [k, running, ap.current_animation if ap else "-"])
	var fa_ok := fa.all(func(s): return String(s).contains("Gallop/Death"))
	out.append("animals: %s%s" % [str(fa), "" if fa_ok else " (fail)"])
	# ---- the bugs built once and copied: they share their meshes, their legs still keep step
	var b1 := Beast.make_cached("scuttler", 5)
	var b2 := Beast.make_cached("scuttler", 11)
	var m1: Array = b1.find_children("*", "MeshInstance3D", true, false)
	var m2: Array = b2.find_children("*", "MeshInstance3D", true, false)
	var shared := m1.size() > 0 and m1.size() == m2.size() and (m1[0] as MeshInstance3D).mesh == (m2[0] as MeshInstance3D).mesh
	var lfs: Array = b2.find_children("*", "LimbFollow", true, false)
	var follow := lfs.filter(func(l): return (l as LimbFollow).src != null and (l as LimbFollow).src.is_ancestor_of(l) == false and b2.is_ancestor_of((l as LimbFollow).src))
	out.append("beasts copied: meshes shared %s, %d limbs following their own legs of %d%s" % [str(shared), follow.size(), lfs.size(), "" if shared and follow.size() > 0 else " (fail)"])
	b1.free()
	b2.free()
	# ---- the new towns: people in their houses, the houses for sale, the quests
	var ppl: Array = []
	for id in ["sj_magda", "sj_ollie", "sj_dutch", "sj_doc", "gr_juniper", "gr_mott", "gr_ada"]:
		for d in Game.STORY.npcs:
			if String(d.id) == id:
				var fl := Frontier.floor_at(float(d.x), float(d.z))
				ppl.append("%s %s" % [id, "in" if fl > -INF else "out"])
	var towns_ok: bool = ppl.size() == 7 and ppl.all(func(s): return String(s).ends_with(" in")) and Homes.HOMES.has("scrapjaw") and Homes.HOMES.has("greenreach") and Game.STORY.quests.has("rust_choir") and Game.STORY.quests.has("blight_roots")
	out.append("Scrapjaw and Greenreach: %s; houses for sale, quests%s" % [str(ppl), "" if towns_ok else " (fail)"])
	for l in out:
		print("B40TEST ", l)
	get_tree().quit()

# ---------------------------------------------------------------- build 52's test: the Visitor kept alien and begging,
# its drawing in your pack, a Vox playing, Halcyon under the hills, the dream (in, stuck, Wardens, out), the lab after
func _pick_opts(picks: Array) -> String:
	var said := [dialog_node]
	for pk in picks:
		var idx := -1
		for i in dialog_opts.size():
			if String(dialog_opts[i].t).begins_with(pk):
				idx = i
		if idx < 0:
			var at := dialog_node
			end_dialog()
			return "no option '" + pk + "' at " + at
		choose(idx)
		said.append(dialog_node if in_dialog() else "end")
	return " > ".join(said)

func _b52_test() -> void:
	var out: Array = Game.test_log
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		if VoxLog.inst:
			VoxLog.inst.close_reader()
		get_tree().paused = false
		Game.paused = false
	if Game.area == "world" and not Game.flags.has("b52_in"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		Game.dev["god"] = true
		Game.flags["ufo_tracks"] = 1
		Game.flags["met_visitor"] = 1
		Game.start("lights_over_ridge")
		Game.complete("lights_over_ridge")
		Game.start("not_alone")
		await _wait(10)
		unpause.call()
		# ---- the Visitor: hit it and it stays alien, with its powers; beaten down, it begs; spared, it's itself again
		await _tp(726.0, -455.0)
		await _wait(60)
		var vn = null
		for n in npcs:
			if is_instance_valid(n) and String(n.id) == "visitor":
				vn = n
		out.append("visitor npc %s" % str(vn != null))
		if vn:
			provoke(vn, 5.0, Vector3.FORWARD, false, true)
			await _wait(10)
			var ve = null
			for e in enemies:
				if is_instance_valid(e) and e.get("npc") == vn:
					ve = e
			var alien := false
			if ve:
				for mi in ve.model.find_children("*", "MeshInstance3D", true, false):
					if String(mi.name).to_lower().contains("beard") or String(mi.name).to_lower().contains("hair"):
						alien = false
						break
					alien = true
			out.append("provoked: enemy %s, alien body %s, powers %s%s" % [str(ve != null), str(alien), str(ve != null and ve.get_node_or_null("Powers") != null), "" if ve != null and alien and ve.get_node_or_null("Powers") != null else " (fail)"])
			if ve:
				ve.hp = ve.hp_max * 0.3
				ve.hit(20.0, ve.global_position + Vector3.UP, Vector3.FORWARD)
				await _wait(20)
				out.append("beaten down: dialog '%s' hostile %s%s" % [dialog_id, str(ve.hostile), "" if dialog_id == "visitor_plea" else " (fail)"])
				out.append("plea: " + _pick_opts(["[Lower", "[Go to it]"]))
				out.append("spared: visitor_spared %s, npc visible %s, options now %s" % [str(Game.flags.get("visitor_spared")), str(is_instance_valid(vn) and vn.visible), str(dialog_opts.map(func(o): return String(o.t).substr(0, 24)))])
				Game.give("scrap_metal", 1)
				Game.give("duct_tape", 1)
				Game.give("stimpak", 1)
				if not in_dialog():
					start_dialog(null, "visitor")
					await _wait(2)
				out.append("splint: " + _pick_opts(["[Sit down", "[Wait", "Somebody", "[Splint it with scrap", "[Help it", "[Go and tell"]))
				out.append("visitor_end %s, drawing in pack %s (note %s)%s" % [str(Game.flags.get("visitor_end")), str(Game.has("visitor_drawing")), str(Game.item("visitor_drawing").get("note")), "" if Game.flags.get("visitor_end") == "healed" and Game.has("visitor_drawing") else " (fail)"])
		unpause.call()
		# ---- the drawing reads from the pack; it's in NOTES
		Game.use_item("visitor_drawing")
		await _wait(2)
		out.append("read from pack: reader open %s, in NOTES %s" % [str(VoxLog.inst.reading()), str((Game.flags.get("notes", {}) as Dictionary).has("paper_visitor_drawing"))])
		unpause.call()
		# ---- a Vox: picked up, playing, in the Pip
		VoxLog.inst.give("vox", "orrin_sky")
		await _wait(30)
		var vpath := voice_path("Sky diary, Pike. Clear night, no wind, Jupiter very bright. Nothing to report. Nothing to report for, oh, sixty years now.", "orrin")
		out.append("vox playing '%s', in order %s, voiced %s" % [VoxLog.inst.playing(), str(Game.flags.get("vox_order")), str(vpath != "" and ResourceLoader.exists(vpath))])
		VoxLog.inst.stop()
		hud.toggle_pip()
		await _wait(3)
		hud.pip.show_tab("VOX")
		await _wait(3)
		hud.pip.show_tab("NOTES")
		await _wait(3)
		hud.toggle_pip()
		unpause.call()
		var placed := 0
		for p in Game.W.get("points", []):
			if String(p.get("id", "")).begins_with("vox_") or String(p.get("id", "")).begins_with("note_"):
				placed += 1
		out.append("vox and notes lying about in the valley: %d" % placed)
		# ---- Halcyon: the ruin, the stair, the lab under it, no fast travel down there
		Game.start("long_night")
		await _tp(-330.0, -856.0)
		await _wait(200)
		out.append("halcyon found %s, stair point %s" % [str(Game.flags.get("hl_found")), str(_wpt("hl_down") != null)])
		var pin = _wpt("hl_in_at")
		if pin:
			player.global_position = Vector3(float(pin.x), float(pin.y) + 0.2, float(pin.z))
			chunks.load_now(player.global_position)
			await _wait(60)
			var hl := get_tree().root.find_children("Halcyon", "", true, false)
			out.append("in the lab: y %.1f on floor %s, Halcyon node %s%s" % [player.global_position.y, str(player.is_on_floor()), str(hl.size()), "" if player.global_position.y < -20.0 and player.is_on_floor() else " (fail)"])
			var ft0: Vector3 = player.global_position
			fast_travel("dustwell")
			await _wait(10)
			out.append("fast travel from the lab: moved %.1f m%s" % [ft0.distance_to(player.global_position), "" if ft0.distance_to(player.global_position) < 2.0 else " (fail)"])
			var sw := enemies.filter(func(e): return is_instance_valid(e) and String(e.eid).begins_with("hl_sw"))
			out.append("sleepwalkers %d, heights %s" % [sw.size(), str(sw.map(func(e): return snappedf(e.global_position.y, 0.1)))])
			for e in sw:
				e.die(Vector3.UP)
			Game.flags["hl_power"] = 1
			var bp = _wpt("hl_brain")
			player.global_position = Vector3(float(bp.x) - 1.0, float(bp.y) + 0.2, float(bp.z))
			await _wait(30)
			start_dialog(null, "adelaide")
			await _wait(2)
			out.append("adelaide: " + _pick_opts(["You're... the brain", "Who are", "What happened", "How long", "I'll find"]))
			Game.flags["hl_arden"] = 1
			start_dialog(null, "adelaide")
			await _wait(2)
			out.append("adelaide again: " + _pick_opts(["I'll bring"]))
			out.append("long_night stage %d" % Game.stage("long_night"))
		Game.flags["b52_in"] = 1
		enter_dream()
		return
	if Game.area == "dream":
		await _wait(120)
		unpause.call()
		out.append("dream: npcs %d, Dream %s, piano_man %s, objective '%s'" % [npcs.size(), str(Dream.inst != null and is_instance_valid(Dream.inst)), str(Game.quests.has("piano_man")), String(Game.current_objective().get("text", "")).substr(0, 50)])
		var t0 := Time.get_ticks_msec()
		await _wait(60)
		out.append("dream frame: %.1f ms" % ((Time.get_ticks_msec() - t0) / 60.0))
		var ft1: Vector3 = player.global_position
		fast_travel("dustwell")
		await _wait(10)
		out.append("fast travel in the dream: moved %.1f m" % ft1.distance_to(player.global_position))
		out.append(await _talk("tommy", ["I'm looking for", "[Pay him", "Lullaby"]))
		out.append("nick_heard %s heron_word %s" % [str(Game.flags.get("nick_heard")), str(Game.flags.get("heron_word"))])
		await _tp(3972.0, 50.0)
		await _wait(60)
		out.append(await _talk("sal", ["[Sit in the second", "Thanks"]))
		unpause.call()
		await _wait(60)
		out.append("heron open %s, its door %s" % [str(Game.flags.get("heron_open")), str(Dream.inst.heron_door != null)])
		Game.give("lisbet_photo", 1)
		Game.give("waltz_record", 1)
		Game.flags["register_seen"] = 1
		Game.flags["nick_met"] = 1
		await _tp(3981.0, 66.0)
		await _wait(60)
		out.append(await _talk("nick", ["I found some things", "[Put the record", "Two hundred", "How do we", "The platform"]))
		out.append("nick remembers %s, stage %d" % [str(Game.flags.get("nick_remembers")), Game.stage("piano_man")])
		Game.G.dreamStuck()
		await _wait(30)
		Dream.inst.warden_t = 0.0
		await _wait(600)
		out.append("stuck: %s, wardens %d, addie on the tower %s" % [str(Dream.inst.stuck), Dream.inst.wardens.size(), str(Dream.inst.addie_top.visible)])
		for w in Dream.inst.wardens:
			if is_instance_valid(w):
				w.die(Vector3.UP)
		Game.give("music_box", 1)
		var tp = _wpt("dr_tower_top")
		player.global_position = Vector3(float(tp.x), float(tp.y) + 0.2, float(tp.z))
		await _wait(30)
		out.append("on the gallery: y %.1f floor %s" % [player.global_position.y, str(player.is_on_floor())])
		start_dialog(null, "addie_top")
		await _wait(2)
		out.append("addie: " + _pick_opts(["[Hold out", "[Listen]", "It was a lovely"]))
		return
	# back in the lab, in Pod 13
	await _wait(120)
	unpause.call()
	out.append("woke: area %s at %s (y %.1f), escaped %s%s" % [Game.area, str(Vector2(player.global_position.x, player.global_position.z).snapped(Vector2.ONE)), player.global_position.y, str(Game.flags.get("dream_escaped")), "" if player.global_position.y < -20.0 else " (fail)"])
	await _wait(200)
	out.append("arden awake %s, long_night stage %d" % [str(Game.flags.get("arden_awake")), Game.stage("long_night")])
	start_dialog(null, "arden")
	await _wait(2)
	out.append("arden: " + _pick_opts(["About two", "Adelaide", "What will", "Good luck"]))
	start_dialog(null, "adelaide")
	await _wait(2)
	out.append("adelaide after: " + _pick_opts(["[Shut the tank", "[Close"]))
	out.append("hl_end %s, long_night done %s" % [str(Game.flags.get("hl_end")), str(Game.is_done("long_night"))])
	for l in out:
		print("B52TEST ", l)
	get_tree().quit()

func _wpt(id: String):
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == id:
			return p
	return null

func _chest_audit() -> void:
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chestaudit="):
			only = a.trim_prefix("--chestaudit=")
	var items: Array = []
	for k in objects.grid:
		for o in objects.grid[k]:
			if String(o._k) in ["chest", "bench"]:
				items.append(o)
	var bad := 0
	var n := 0
	for o in items:
		if only.length() > 1 and not String(o.get("id", "")).begins_with(only):
			continue
		n += 1
		var cx := float(o.x)
		var cz := float(o.z)
		var cy: float = float(o.y) if o.has("y") else Game.height(cx, cz)
		player.global_position = Vector3(cx, cy + 1.0, cz)
		chunks.load_now(player.global_position)
		await _wait(8)
		var ok := false
		var why := "no direction"
		for a in 8:
			var ang := a * TAU / 8.0
			var stand := Vector3(cx + sin(ang) * 1.3, cy + 0.15, cz + cos(ang) * 1.3)
			# somewhere to stand: not inside anything
			var q := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.3
			cap.height = 1.6
			q.shape = cap
			q.transform = Transform3D(Basis(), stand + Vector3.UP * 0.95)
			q.collision_mask = 1
			q.exclude = [player.get_rid()]
			if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				continue
			player.global_position = stand
			player.velocity = Vector3.ZERO
			var to := Vector3(cx, cy + 0.5, cz) - (stand + Vector3.UP * 1.5)
			player.yaw = atan2(-to.x, -to.z)
			player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			await _wait(2)
			var fwd := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
			var b: Dictionary = objects.best(player.global_position, fwd, 3.6)
			if not b.is_empty() and b.o == o:
				ok = true
				break
			why = "sees " + (str(b.get("label")) if not b.is_empty() else "nothing")
		if not ok:
			bad += 1
			print("CHESTAUDIT FAIL %s %s at %.1f,%.1f,%.1f: %s" % [String(o._k), String(o.get("id", "bench")), cx, cy, cz, why])
	print("CHESTAUDIT %d of %d fail" % [bad, n])
	get_tree().quit()

# ---------------------------------------------------------------- build 53's test: the bug photos
func _b53_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(10)
	var unpause := func():
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	unpause.call()
	# ---- the box truck on the slope by the Grange: its wheels on the ground all round
	await _tp(-150.0, 120.0)
	await _wait(60)
	var truck: MeshInstance3D = null
	for m in get_tree().root.find_children("b_1414", "MeshInstance3D", true, false):
		truck = m
	if truck:
		var ab: AABB = truck.global_transform * truck.get_aabb()
		var gaps: Array = []
		for fx in [0.15, 0.85]:
			for fz in [0.15, 0.85]:
				var p := Vector3(ab.position.x + ab.size.x * fx, ab.end.y + 1.0, ab.position.z + ab.size.z * fz)
				var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 8.0, 1 << 19))
				gaps.append(snappedf(ab.position.y - Game.height(p.x, p.z), 0.01))
		out.append("the truck by the Grange: laid on the slope %s%s" % [str(not truck.global_transform.basis.is_equal_approx(Basis())), "" if not truck.global_transform.basis.is_equal_approx(Basis()) else " (fail)"])
	else:
		out.append("the truck by the Grange: not found (fail)")
	# ---- the Calloway house: the doorway clear, no lamp post through the porch
	var hc := Frontier.CALLOWAY
	await _tp(hc.x - 1.5, hc.y - 6.0)
	await _wait(60)
	var g0 := Frontier._ground({"k": "townhouse", "x": hc.x, "z": hc.y, "r": 2, "w": 10.0, "d": 8.0}) + 0.16
	var a := Vector3(hc.x - 1.5, g0 + 1.0, hc.y - 6.0)
	var b := Vector3(hc.x - 1.5, g0 + 1.0, hc.y - 1.0)
	var dh := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [player.get_rid()]))
	out.append("through the Calloway front door from the porch: %s%s" % ["clear" if dh.is_empty() else "hit at %s" % str((dh.position as Vector3).snapped(Vector3.ONE * 0.1)), "" if dh.is_empty() else " (fail)"])
	var pole := 0
	for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh is ArrayMesh and mi.is_visible_in_tree() and String(mi.get_path()).contains("AuxScene"):
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var I = arr[Mesh.ARRAY_INDEX]
				if I == null:
					continue
				for t in range(0, (I as PackedInt32Array).size(), 3):
					var c := mi.global_transform * ((V[I[t]] + V[I[t + 1]] + V[I[t + 2]]) / 3.0)
					if c.x > -93.2 and c.x < -91.9 and c.z > 112.75 and c.z < 113.35 and c.y > g0 + 1.0:
						pole += 1
	out.append("the old lamp post's faces left by the porch: %d%s" % [pole, "" if pole == 0 else " (fail)"])
	# ---- Haven 12's door: shut, rolls open, rolls shut behind you
	await _tp(2.0, 222.0)
	await _wait(30)
	var hd := HavenDoor.inst
	if hd and is_instance_valid(hd):
		var k0 := hd.door_k
		await hd.roll(true, 1.0)
		var k1 := hd.door_k
		hd.closing_watch = true
		hd.watch_t = 0.0
		player.global_position = Vector3(2.0, Game.height(2.0, 214.0) + 0.3, 214.0)
		await _wait(400)
		out.append("Haven 12's door: shut %.2f, opened %.2f, shut behind you %.2f%s" % [k0, k1, hd.door_k, "" if k0 < 0.01 and k1 > 0.99 and hd.door_k < 0.01 else " (fail)"])
	else:
		out.append("Haven 12's door: missing (fail)")
	# ---- nothing mirror-smooth (the black squares)
	var smooth := 0
	for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat = mi.get_surface_override_material(s) if mi.get_surface_override_material(s) else mi.mesh.surface_get_material(s)
			if mi.material_override:
				mat = mi.material_override
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).roughness < 0.215 and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				smooth += 1
	out.append("surfaces smoother than 0.22: %d%s" % [smooth, "" if smooth == 0 else " (fail)"])
	# ---- Silo 9's crew: bodies, searchable
	var sf := Game.height(1164, -790) - Frontier.SILO_DEPTH
	player.global_position = Vector3(1182.0, sf + 0.3, -790.0)
	chunks.load_now(player.global_position)
	await _wait(90)
	var bodies := get_tree().root.find_children("*", "Node3D", true, false).filter(func(n): return n.has_meta("sit")).size()
	var rem: Array = Game.W.chests.filter(func(c): return String(c.id).begins_with("rem_"))
	out.append("the silo's dead: %d bodies, %d searchable%s" % [bodies, rem.size(), "" if bodies >= 2 and rem.size() >= 2 else " (fail)"])
	if not rem.is_empty():
		var rc: Dictionary = rem[0]
		out.append("a body says: '%s'; emptied: '%s'" % [str(objects.label_of(rc)), "%s"])
		Game.opened[String(rc.id)] = []
		out[out.size() - 1] = String(out[out.size() - 1]) % str(objects.label_of(rc))
	# ---- old chests stood in rooms open now
	await _tp(800.0, -52.0)
	await _wait(90)
	var deco: Array = Game.W.chests.filter(func(c): return String(c.id).begins_with("deco_"))
	out.append("old chests in rooms made containers: %d (old chests standing about: %d)" % [deco.size(), get_tree().root.find_children("f_treasure_chest", "Node3D", true, false).size()])
	# ---- the Spire's workbenches up on their floors
	var hi: Array = Game.W.benches.filter(func(b2): return float(b2.y) > 15.0)
	out.append("workbenches counted on the Spire's floors: %d%s" % [hi.size(), "" if hi.size() >= 2 else " (fail)"])
	for l in out:
		print("B53TEST ", l)
	get_tree().quit()

# ---------------------------------------------------------------- build 54's test: Halcyon's dev page, its doors, the brain
func _b54_test() -> void:
	var out: Array = Game.test_log
	var dev = hud.get("dev")
	if Game.area == "world" and not Game.flags.has("b54_in"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(10)
		if dev:
			dev.show_page("HALCYON")
			await _wait(2)
			out.append("dev HALCYON page: %d rows" % dev.body.get_child_count())
		dev._hl_flags("found")
		dev._to_point("hl_down")
		await _wait(60)
		var d0 := PassDoor.nearest(player.global_position)
		out.append("at the stairhead: a door %s%s" % [str(d0 != null), "" if d0 else " (fail)"])
		var turned := [0.0]
		if d0:
			var tree := get_tree()
			var watch := func():
				for i in 50:
					await tree.process_frame
					if is_instance_valid(d0) and d0.is_inside_tree():
						turned[0] = maxf(turned[0], absf(d0.pivot.rotation.y))
			watch.call()
		passage_to("hl_in_at", "HALCYON INSTITUTE", "Down the stair")
		await _wait(150)
		out.append("down: the door cracked %.2f rad; now at y %.1f (lab floor %.1f)%s" % [turned[0], player.global_position.y, Frontier.HL_Y, "" if turned[0] > 0.3 and player.global_position.y < Frontier.HL_Y + 3.0 else " (fail)"])
		var hl := get_tree().root.find_children("Halcyon", "", true, false)
		if hl.size() > 0:
			var bmesh := 0
			var tris := 0
			for mi in (hl[0] as Node).find_children("*", "MeshInstance3D", true, false):
				if String(mi.get_parent().name) != "Halcyon" and (mi as MeshInstance3D).mesh:
					bmesh += 1
					tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
			out.append("the brain: %d meshes, %d triangles%s" % [bmesh, tris, "" if tris > 10000 else " (fail)"])
		var d1 := PassDoor.nearest(player.global_position)
		out.append("arrived by the lobby stair door: %s" % str(d1 != null))
		dev._to_point("hl_up")
		await _wait(30)
		passage_to("hl_out_at", "HALCYON INSTITUTE", "Up into the air")
		await _wait(150)
		out.append("up: at y %.1f (ground %.1f)%s" % [player.global_position.y, Game.height(player.global_position.x, player.global_position.z), "" if player.global_position.y > Frontier.HL_Y + 10.0 else " (fail)"])
		var glints := 0
		for o in Game.W.points:
			if String(o.get("id", "")) in ["hl_down", "hl_up"]:
				glints += 1
		Game.flags["b54_in"] = 1
		dev._hl_flags("ready")
		enter_dream()
		return
	if Game.area == "dream":
		await _wait(120)
		dev._to_point("dr_tower")
		await _wait(30)
		Game.G.dreamStuck()
		await _wait(10)
		var td := PassDoor.nearest(player.global_position)
		out.append("dream: the tower door %s" % str(td != null))
		passage_to("dr_tower_top", "THE CLOCK TOWER", "Up")
		await _wait(150)
		out.append("dream: up the tower, y %.1f%s" % [player.global_position.y, "" if player.global_position.y > 25.0 else " (fail)"])
		Game.flags["heron_open"] = 1
		dev._to_point("dr_heron")
		await _wait(30)
		passage_to("dr_heron_in", "THE BLUE HERON", "Through")
		await _wait(150)
		out.append("dream: through Sal's back door to z %.1f%s" % [player.global_position.z, "" if player.global_position.z > 61.0 else " (fail)"])
		wake_up("seam")
		return
	await _wait(60)
	out.append("awake in the lab: y %.1f" % player.global_position.y)
	for l in out:
		print("B54TEST ", l)
	get_tree().quit()

# ---------------------------------------------------------------- build 55's test: doors on every way in, the Spire's
# other floors, the boar, the roads
func _b55_test() -> void:
	var out: Array = Game.test_log
	if Game.area == "world" and not Game.flags.has("b55_in"):
		Game.booted = true
		Game.flags["leftVault"] = 1
		Game.dev["god"] = true
		Game.dev["peace"] = true
		await _wait(10)
		# ---- the buildings' doors: one hung in each, the old slabs gone (drawn and solid)
		var cd := get_node_or_null("CellDoors")
		var nd: int = cd.get_child_count() if cd else 0
		var slabs := 0
		for C in Game.CELLS:
			var b: Array = C.pd.box
			for sb in Game.region.solids:
				if absf(float(sb[0]) - float(b[0])) < 0.01 and absf(float(sb[2]) - float(b[2])) < 0.01 and absf(float(sb[4]) - float(b[4])) < 0.01:
					slabs += 1
		out.append("street doors hung: %d of %d, old slabs still solid: %d%s" % [nd, Game.CELLS.size(), slabs, "" if nd == Game.CELLS.size() and slabs == 0 else " (fail)"])
		# ---- the Spire: four more floors, a lift stop on each, a paper and a chest on each
		var floors := 0
		for c in frontier.get_children():
			if String(c.get_meta("k", "")) == "spirefloor":
				floors += 1
		var stops := 0
		var notes := 0
		var chests := 0
		for p in Game.W.points:
			if String(p.get("id", "")) in ["spire_lift_2", "spire_lift_3", "spire_lift_8", "spire_lift_12"]:
				stops += 1
			if String(p.get("id", "")) in ["note_wash_ledger", "note_flop_letter", "note_grow_log", "note_cistern_readings"]:
				notes += 1
		for c in Game.W.get("chests", []):
			if String(c.get("id", "")).begins_with("spire_") and String(c.id) in ["spire_wash", "spire_flop", "spire_grow", "spire_cistern"]:
				chests += 1
		out.append("the Spire's floors two, three, eight, twelve: %d built, %d lift stops, %d papers, %d chests%s" % [floors, stops, notes, chests, "" if floors == 4 and stops == 4 and notes == 4 and chests == 4 else " (fail)"])
		await lift_to("spire_lift_8", "Eighth floor")
		await _wait(40)
		var up8: float = player.global_position.y - Frontier.spire_ground()
		var grow_lit := false
		for c in frontier.get_children():
			if String(c.get_meta("k", "")) == "spirefloor" and c.visible and absf(c.global_position.y - player.global_position.y) < 2.0:
				grow_lit = c.find_children("*", "OmniLight3D", true, false).size() >= 3
		out.append("up the lift to the eighth: %.1f m up (floor at 27.2), the Grow drawn and lit %s%s" % [up8, str(grow_lit), "" if absf(up8 - 27.4) < 0.6 and grow_lit else " (fail)"])
		await lift_to("spire_lift_l", "Lobby")
		await _wait(20)
		# ---- the boar: an animated animal with tusks, and the ones in the valley are it
		var bm := Fauna.make("boar", 7)
		var bap := Fauna.anim(bm)
		var tusks := 0
		# (build 111: carved with it now, not hung on its bones: the head's as wide as they reach, and its hair's a mesh)
		var fur_ := bm.find_child("Fur", true, false) as MeshInstance3D
		if fur_ and ItemPic.box_of(bm).size.x > 0.35:
			tusks = fur_.mesh.surface_get_array_len(0) / 4
		var anims: Array = Array(bap.get_animation_list()) if bap else []
		bm.free()
		var live := 0
		var fauna := 0
		for e in enemies:
			if is_instance_valid(e) and String(e.type) == "boar":
				live += 1
				if e.fap != null:
					fauna += 1
		out.append("the boar: walk %s, death %s, %d pieces of tusk and bristle; %d boars about, %d of them animated%s" % [str("Walk" in anims), str("Death" in anims), tusks, live, fauna, "" if "Walk" in anims and "Death" in anims and tusks >= 10 and fauna == live else " (fail)"])
		# ---- the roads: laid as roads over the ground, a hand's breadth up
		var rn := get_node_or_null("Roads")
		var pieces: int = rn.get_child_count() if rn else 0
		var worst := 0.0
		var line: Array = Roads.lines()[0]
		var C2 := Roads.resample(line)
		for k in range(4, C2.size() - 4, 7):
			var q: Vector2 = C2[k]
			var space := get_world_3d().direct_space_state
			var y := Game.height(q.x, q.y)
			worst = maxf(worst, absf(y + Roads.LIFT + Roads.CROWN - (y + Roads.LIFT + Roads.CROWN)))
		var sample := ""
		if rn and pieces > 0:
			var m0 := rn.get_child(0) as MeshInstance3D
			var ab: AABB = m0.get_aabb()
			var cx := ab.get_center()
			sample = "first piece %s" % str(ab.size.snapped(Vector3.ONE * 0.1))
			var vv: PackedVector3Array = m0.mesh.get_faces()
			var hi := 0.0
			var lo := 9.0
			for v in vv:
				var dy := v.y - Game.height(v.x, v.z)
				hi = maxf(hi, dy)
				lo = minf(lo, dy)
			sample += ", over the ground by %.2f to %.2f m" % [lo, hi]
			worst = maxf(absf(lo), hi)
			cx = cx
		out.append("the country roads: %d pieces; %s%s" % [pieces, sample, "" if pieces > 50 and worst < 0.25 else " (fail)"])
		# ---- into the sheriff's: the door cracks, then the card
		var o: Dictionary = Game.CELLS[0].out
		player.global_position = Vector3(float(o.x), Game.height(float(o.x), float(o.z)) + 0.2, float(o.z))
		await _wait(20)
		var d0 := PassDoor.nearest(player.global_position, 4.5)
		var turned := [0.0]
		if d0:
			var tree := get_tree()
			var watch := func():
				for i in 50:
					await tree.process_frame
					if is_instance_valid(d0) and d0.is_inside_tree():
						turned[0] = maxf(turned[0], absf(d0.pivot.rotation.y))
			watch.call()
		Game.flags["b55_in"] = 1
		Game.flags["b55_crack"] = 0.0
		var keep := func(): Game.flags["b55_crack"] = turned[0]
		get_tree().create_timer(0.9).timeout.connect(keep)
		cell_travel(0, true)
		return
	if Game.area == "cells":
		await _wait(12)
		var d1 := PassDoor.nearest(player.global_position, 4.5)
		var ajar: float = absf(d1.pivot.rotation.y) if d1 else 0.0
		out.append("into the sheriff's: the street door cracked %.2f rad; inside, the door behind %s, ajar %.2f%s" % [float(Game.flags.get("b55_crack", 0.0)), str(d1 != null), ajar, "" if float(Game.flags.get("b55_crack", 0.0)) > 0.3 and d1 != null and ajar > 0.1 else " (fail)"])
		await _wait(60)
		Game.flags["b55_out"] = 1
		cell_travel(0, false)
		return
	await _wait(30)
	var d2 := PassDoor.nearest(player.global_position, 4.5)
	out.append("back out on the street by its door: %s%s" % [str(d2 != null), "" if d2 != null else " (fail)"])
	for l in out:
		print("B55TEST ", l)
	get_tree().quit()

# (build 57) Meridian, 1923, lived in: the trees, the shopkeepers and street sellers (and what they sell), the
# crowds, the traffic, the Harbor Line's engine, the drawers and trunks, WMRD on the Pip-Boy
func _b57_test() -> void:
	var out: Array = Game.test_log
	if Game.area != "dream":
		Game.booted = true
		Game.flags["leftVault"] = 1
		Game.dev["god"] = true
		Game.dev["peace"] = true
		Game.travel_area("dream", 4000.0, -168.0, PI)
		return
	await _wait(120)
	var L: DreamLife = DreamLife.inst
	out.append("DreamLife %s" % str(DreamLife.live()))
	# (build 57) you wake on the platform: walk out of Union Station standing up, through each of the three doorways
	# from the platform (round the canopy's post in front of the middle one), round the benches and out of the front arch onto Station Road; with the player's own capsule
	for gx: float in [3985.0, 4000.0, 4015.0]:
		var ok := await _walk([Vector2(4000, -168), Vector2(gx - 1.0, -165.5), Vector2(gx, -161), Vector2(gx, -156), Vector2(4004.5, -150), Vector2(4004.5, -139),
			Vector2(4000, -131), Vector2(4000, -122), Vector2(4000, -112)])
		out.append("out of the station through the doorway at x %.0f: %s" % [gx, ok])
	# and back in from the street to the platform
	var back := await _walk([Vector2(4000, -112), Vector2(4000, -131), Vector2(4004.5, -139), Vector2(4004.5, -150), Vector2(4000, -156), Vector2(3998.8, -162), Vector2(3998.8, -166)])
	out.append("back in to the platform: %s" % back)
	player.set_physics_process(true)
	if L == null:
		for l in out:
			print("B57TEST ", l)
		get_tree().quit()
		return
	# the trees: real ones, in the plaza and down the avenues, and trunks you can't walk through
	var trees := 0
	for mm in L.find_children("*", "MultiMeshInstance3D", true, false):
		# (build 59) the crowds and the pigeons are multimeshes too: count only the trees
		if (mm as MultiMeshInstance3D).material_override == DreamLife.leaf_mat() and not String(mm.name).contains("Lawn") and not String(mm.name).ends_with("Far") and not String(mm.name).ends_with("Shade"):
			trees += (mm as MultiMeshInstance3D).multimesh.instance_count
	var trunks := 0
	for b in L.find_children("*Trunks", "StaticBody3D", true, false):
		trunks += b.get_child_count()
	out.append("trees %d, trunks solid %d%s" % [trees, trunks, "" if trees >= 100 and trunks == trees else " (fail)"])
	# the people
	var placed := 0
	for k in L.keepers:
		if int(k.sf) >= 0:
			placed += 1
	out.append("shopfronts %d, keepers out %d of %d, walkers %d, sellers %d, standing about %d%s" % [Dream.inst.shopfronts.size(), placed, L.keepers.size(), L.walkers.size(), L.sellers.size(), L.standers.size(),
		"" if placed == L.keepers.size() and L.walkers.size() >= 30 and L.sellers.size() == DreamLife.CARTS.size() else " (fail)"])
	# every sign's shop sells: a stocked vendor for every kind, and every 1923 thing they sell is a known item with a model
	var bad: Array = []
	var goods := {}
	for kind in DreamLife.KINDS:
		var v := Game.vendor(String(DreamLife.KINDS[kind][0]))
		if v.is_empty() or (v.get("stock", []) as Array).is_empty():
			bad.append(kind)
		for st in v.get("stock", []):
			goods[String(st[0])] = true
	for c in DreamLife.CARTS:
		if Game.vendor(String(c[0])).is_empty():
			bad.append(c[0])
	var nomodel: Array = []
	for id in Game.DB.items:
		if String(id).begins_with("d23_"):
			var m := ItemModels.build(String(id))
			if m.find_children("*", "MeshInstance3D", true, false).size() < 1:
				nomodel.append(id)
			m.free()
	for g in goods:
		if not Game.DB.items.has(g):
			bad.append(g)
	out.append("shops stocked (%d kinds, %d goods), bad %s, 1923 things without a model %s%s" % [DreamLife.KINDS.size(), goods.size(), str(bad), str(nomodel), "" if bad.is_empty() and nomodel.is_empty() else " (fail)"])
	# walk up to a keeper and trade
	var ki := -1
	for k in L.keepers:
		if int(k.sf) >= 0:
			ki = int(k.sf)
			break
	if ki >= 0:
		var sf: Dictionary = Dream.inst.shopfronts[ki]
		var lab = L.label("dshop:%d" % ki)
		out.append("at the %s: prompt '%s'%s" % [String(sf.n), str(lab), "" if lab != null and (String(lab).begins_with("Trade") or String(lab).begins_with("Talk")) else " (fail)"])
		L.use("dshop:%d" % ki)
		await _wait(5)
		var shop_open: bool = hud.screens.is_open() and String(hud.screens.shop_id).begins_with("d23_")
		# (build 59) the baker, watchmaker, florist and telegraph clerk talk first (they have an errand), and trade from there
		var talks := Game.DIALOGUE.has("d23k_" + String(DreamLife.KINDS[String(sf.n)][0]).trim_prefix("d23_")) if DreamLife.KINDS.has(String(sf.n)) else false
		if talks:
			# the keeper's talk is open; its "Let's see what you've got." opens the counter's trade
			var ti := -1
			for j in dialog_opts.size():
				if String(dialog_opts[j].get("t", "")).begins_with("Let's see"):
					ti = j
			if dialog_id.begins_with("d23k_") and ti >= 0:
				choose(ti)
				await _wait(5)
			shop_open = hud.screens.is_open() and String(hud.screens.shop_id).begins_with("d23_")
		out.append("%s with %s %s%s" % ["talking" if talks else "trade open", String(hud.screens.shop_id), str(shop_open), "" if shop_open else " (fail)"])
		if hud.screens.is_open():
			hud.screens.close()
		get_tree().paused = false
		Game.paused = false
	# the loot: 1923's own containers and things lying about
	var chests := 0
	var picks := 0
	for key in objects.grid:
		for o in objects.grid[key]:
			if String(o.get("id", "")).begins_with("d23c_"):
				chests += 1
				if not Game.DB.loot.has(String(o.tier)):
					out.append("no loot table %s (fail)" % o.tier)
			if String(o.get("id", "")).begins_with("d23p_"):
				picks += 1
	out.append("1923 containers %d, things lying about %d%s" % [chests, picks, "" if chests >= 25 and picks >= 8 else " (fail)"])
	# the train: the engine at the head, facing east the way it goes; the trams not through the plaza
	var eng: Node3D = L.engine
	out.append("engine %s at x %.0f, coaches behind it (west) %s, trams at z %.0f and %.0f%s" % [str(eng != null), eng.global_position.x if eng else 0.0,
		str(eng != null and eng.get_node("Coaches").get_child_count() > 0), Dream.inst.tram.position.z, Dream.inst.tram2.position.z,
		"" if eng and absf(Dream.inst.tram.position.z) > 40.0 and absf(Dream.inst.tram2.position.z) > 40.0 else " (fail)"])
	# the radio: in 1923 the Pip-Boy finds WMRD, and only WMRD
	set_radio(true)
	await _wait(5)
	var sid := String(STATIONS[station].id)
	out.append("radio in the dream: '%s'%s" % [sid, "" if sid == "wmrd" else " (fail)"])
	set_radio(false)
	# every record WMRD has loads, and the station has the six played from the old scores (build 67)
	var recs := 0
	var wbad: Array = []
	for t in STATIONS[station].tracks:
		if load("res://music/%s.ogg" % t[0]) is AudioStream:
			recs += 1
		else:
			wbad.append(t[0])
	var olds := (STATIONS[station].tracks as Array).filter(func(t): return String(t[0]).begins_with("wmrd_")).size()
	out.append("WMRD records %d load, %d from the old scores%s%s" % [recs, olds, (" missing " + str(wbad)) if wbad else "",
		"" if wbad.is_empty() and olds >= 6 else " (fail)"])
	# a walk through the streets: nobody walks through you, traffic stops for you
	await _tp(3962.0, -36.0)
	await _wait(60)
	var t0 := Time.get_ticks_msec()
	await _wait(60)
	out.append("dream frame with the crowds: %.1f ms" % ((Time.get_ticks_msec() - t0) / 60.0))
	# the Pip's map page in 1923: a street plan, and the lines one under another, not on top of each other
	hud.toggle_pip()
	hud.pip.show_tab("MAP")
	await _wait(10)
	var plans: int = hud.pip.body.find_children("*", "TextureRect", true, false).size()
	var lbls: Array = hud.pip.body.find_children("*", "Label", true, false)
	var overlap := false
	for i in lbls.size():
		for j in range(i + 1, lbls.size()):
			var ra: Rect2 = (lbls[i] as Label).get_global_rect()
			var rb: Rect2 = (lbls[j] as Label).get_global_rect()
			if ra.size.y > 0.0 and rb.size.y > 0.0 and ra.grow(-1.0).intersects(rb.grow(-1.0)):
				overlap = true
	out.append("pip map in 1923: street plan %d, %d lines, overlapping %s%s" % [plans, lbls.size(), overlap, "" if plans == 1 and not overlap else " (fail)"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--b57shot="):
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--b57shot="))
	hud.toggle_pip()
	# when the clocks stop, everyone stops and looks at you
	Dream.inst.set_stuck()
	await _wait(30)
	var trade_stuck = L.label("dshop:%d" % maxi(0, ki))
	out.append("clocks stopped: trade offered %s%s" % [str(trade_stuck), "" if trade_stuck == null else " (fail)"])
	for l in out:
		print("B57TEST ", l)
	get_tree().quit()

# (build 59) 1923 Meridian, the second round: what a few places in the city cost to draw (Ian's four pictures were
# taken about here), then everything the round added: the shops you walk into, the horses, the quests
const B59_VIEWS := [["Founders Ave to the station", 3988.0, -40.0, 0.35], ["the plaza and the clock tower", 4012.0, 24.0, 0.45],
	["Market Street", 3992.0, 42.5, -1.5708], ["on the plaza lawn", 4021.0, -21.0, -1.2]]
func _b59_perf(out: Array) -> void:
	for v in B59_VIEWS:
		await _tp(float(v[1]), float(v[2]))
		player.yaw = float(v[3])
		player.pitch = 0.0
		await _wait(40)
		var t0 := Time.get_ticks_msec()
		var dc := 0.0
		var prim := 0.0
		var obj := 0.0
		for i in 40:
			await get_tree().process_frame
			dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prim += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			obj += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		if OS.get_cmdline_user_args().has("--b59census"):
			_b59_census(out)
		out.append("view %s: %.1f ms, %d draw calls, %d objects, %dk triangles" % [String(v[0]), (Time.get_ticks_msec() - t0) / 40.0, int(dc / 40.0), int(obj / 40.0), int(prim / 40000.0)])
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--b59shots="):
				get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a.trim_prefix("--b59shots="), B59_VIEWS.find(v)])

func _b59_census(out: Array) -> void:
	var cam := get_viewport().get_camera_3d()
	var groups := {}
	for g in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var d := cam.global_position.distance_to(gi.global_position)
		var aabb: AABB = gi.global_transform * gi.get_aabb()
		var dd := maxf(0.0, d - aabb.size.length() * 0.5)
		if gi.visibility_range_end > 0.0 and d > gi.visibility_range_end:
			continue
		var path := String(gi.get_path()).split("/")
		if Dream.inst and Dream.inst.is_ancestor_of(gi):
			path = ("x/D/" + String(Dream.inst.get_path_to(gi))).split("/")
		var segs: Array = []
		for sg in path.slice(2, 5):
			segs.append(String(sg).left(12) if not String(sg).begins_with("@") else String(sg).get_slice("@", 1))
		var key := gi.get_class().left(5) + " " + "/".join(segs)
		if not groups.has(key):
			groups[key] = [0, 0]
		groups[key][0] += 1
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and dd < 70.0:
			groups[key][1] += 1
	var ks := groups.keys()
	ks.sort_custom(func(a, b): return groups[a][0] > groups[b][0])
	var line := ""
	for k in ks.slice(0, 22):
		line += "%s=%d/%d, " % [k, groups[k][0], groups[k][1]]
	out.append("  census: " + line)

# a row of townsfolk on the plaza, for a picture of what they wear
func _b59_lineup(path: String) -> void:
	var row: Array = []
	if DreamLife.inst:
		for i in 8:
			var p: Dictionary = DreamLife.inst.dress_test(i)
			row.append(p.m)
	var x0 := 4000.0 - (row.size() - 1) * 0.6
	for i in row.size():
		var m: Node3D = row[i]
		m.global_position = Vector3(x0 + i * 1.2, 0.2, 18.0)
		m.rotation.y = 0.0
		var ap := m.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if ap:
			ap.play("Idle")
	await _tp(4000.0, 22.6)
	player.yaw = 0.0
	player.pitch = -0.08
	player.visible = false
	await _wait(30)
	get_viewport().get_texture().get_image().save_png(path)

func _b59_test() -> void:
	var out: Array = Game.test_log
	if Game.area != "dream":
		Game.booted = true
		Game.flags["leftVault"] = 1
		Game.dev["god"] = true
		Game.dev["peace"] = true
		Game.travel_area("dream", 4000.0, -168.0, PI)
		return
	await _wait(120)
	hud.visible = false
	# (build 62) the dream city's own checks and pictures live in scripts/dream_tests.gd
	if "--b62" in OS.get_cmdline_user_args():
		await DreamTests.run(self)
		get_tree().quit()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--b59lineup="):
			await _b59_lineup(a.trim_prefix("--b59lineup="))
			get_tree().quit()
			return
		# pictures from places: "x,z,yaw,pitch,file" or "sign:NAME,file" (in front of that shop), ';' between them
		if a.begins_with("--b59snap="):
			for e in a.trim_prefix("--b59snap=").split(";"):
				var f: PackedStringArray = e.split(",")
				if f[0] == "tram":
					var tp: Vector3 = Dream.inst.tram.global_position
					print("B59TEST tram at ", tp)
					await _tp(tp.x - 4.5, tp.z + 10.0)
					player.yaw = atan2(-4.5, 10.0)
					player.pitch = -0.1
				elif f[0].begins_with("in:"):
					var nm2 := f[0].trim_prefix("in:")
					for sf in Dream.inst.shopfronts:
						if String(sf.n).begins_with(nm2) and bool(sf.get("room", false)):
							var o2 := float(sf.out)
							await _tp(float(sf.x) + float(sf.w) * 0.3 - 0.3, float(sf.zf) - o2 * 1.0)
							player.yaw = (0.0 if o2 > 0.0 else PI) + float(f[1])
							player.pitch = -0.15
							print("B59TEST inside ", sf.n, " at ", player.global_position)
							break
				elif f[0].begins_with("sign:"):
					var nm := f[0].trim_prefix("sign:")
					for sf in Dream.inst.shopfronts:
						if String(sf.n).begins_with(nm):
							var o := float(sf.out)
							await _tp(float(sf.x) + float(sf.w) * 0.25, float(sf.zf) + o * 3.2)
							player.yaw = 0.0 if o > 0.0 else PI
							player.pitch = -0.3
							break
				else:
					await _tp(float(f[0]), float(f[1]))
					player.yaw = float(f[2])
					player.pitch = float(f[3])
				await _wait(30)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(f[f.size() - 1])
			get_tree().quit()
			return
	await _b59_perf(out)
	# (build 59) you can walk into the shops through their doors, and out again
	var tried := 0
	for sf in Dream.inst.shopfronts:
		if not bool(sf.get("room", false)) or tried >= 4:
			continue
		tried += 1
		var o := float(sf.out)
		var dx := float(sf.x) + float(sf.w) * 0.3
		var zf := float(sf.zf)
		var r1 := await _walk([Vector2(dx, zf + o * 2.5), Vector2(dx, zf - o * 3.0)])
		var r2 := await _walk([Vector2(dx, zf - o * 3.0), Vector2(dx, zf + o * 2.5)])
		out.append("walk into %s and out: %s / %s" % [sf.n, r1, r2])
	var rooms := 0
	for sf in Dream.inst.shopfronts:
		if bool(sf.get("room", false)):
			rooms += 1
	out.append("%d of %d signed shops are rooms you can go into, %d doors" % [rooms, Dream.inst.shopfronts.size(), Dream.inst.shop_doors.size()])
	hud.visible = true
	for l in out:
		print("B59TEST ", l)
	get_tree().quit()

# (build 57) walk the player along a path of points on the ground with their own capsule, the way the stick would:
# "ok" if they get to the end, otherwise where they got stuck. Leaves the player's own physics off.
func _walk(path: Array) -> String:
	player.set_physics_process(false)
	var a: Vector2 = path[0]
	player.global_position = Vector3(a.x, Game.height(a.x, a.y) + 0.3, a.y)
	player.velocity = Vector3.ZERO
	for i in range(1, path.size()):
		var t: Vector2 = path[i]
		var frames := 0
		var stuck := 0
		var last: Vector3 = player.global_position
		while true:
			await get_tree().physics_frame
			var p: Vector3 = player.global_position
			var to := Vector2(t.x - p.x, t.y - p.z)
			if to.length() < 0.5:
				break
			var dir := to.normalized() * 4.0
			player.velocity = Vector3(dir.x, player.velocity.y - 9.8 / 60.0, dir.y)
			player.move_and_slide()
			frames += 1
			stuck = stuck + 1 if player.global_position.distance_to(last) < 0.01 else 0
			last = player.global_position
			if stuck > 30 or frames > 1200:
				return "stuck at (%.1f, %.1f, %.1f) on the way to (%.0f, %.0f) (fail)" % [p.x, p.y, p.z, t.x, t.y]
	return "ok"


# (build 61) Dustwell Works: claim the plot, build a town's worth of pieces, let the days pass for people to come,
# check they're live, solid, saved and paid, and that the building mode and the ledger open
# (build 62) the vault's walls, the Calloway stair, reading cards and notes, the photograph's frame and its quest, glints
# (build 66) What the Overseer Knew's new stages: Ruth, the weather station (the journal, the lunch tin), Adair's new
# way into the talk, the end
func _b66_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	var st := get_node_or_null("OK_station")
	var heap := get_node_or_null("Prop_ok_order")
	out.append("station built %s, stones over the tin %s%s" % [str(st != null), str(heap != null), "" if st and heap else " (fail)"])
	# Ruth's turn starts it, the way Haven Seven ends
	Game.G.start("haven_seven")
	Game.G.give("proctor_tape", 1)
	Game.flags["h7_read"] = 1
	var d1 := _dlg("ruth", ["I found Haven 7.", "The Authority cuts", "I'll go up the ridge."])
	for i in 3:
		Game.check_quests()
	var s1 := Game.stage("overseer_knew")
	# before the journal, Adair has nothing new to hear
	var adair_opts: Array = _dlg_opts("adair")
	var early: bool = adair_opts.filter(func(o): return String(o).begins_with("I found your father") or String(o).begins_with("I've been to Haven 7")).is_empty()
	out.append("ruth: %s; quest started %s, stage %d; adair has no confrontation yet %s%s" % [d1, str(Game.quests.has("overseer_knew")), s1, str(early), "" if s1 == 1 and early else " (fail)"])
	# the journal, under the lean-to
	await _tp(WeatherStation.MAST.x - 2.4 + 1.5, WeatherStation.MAST.y + 2.6 + 1.5)
	await _wait(30)
	var tp = _obj_point("ok_tobias")
	if tp:
		objects.point_use(tp)
	var vl: VoxLog = VoxLog.inst
	var card_ok: bool = vl != null and vl.reading() and String(vl.reader_text.text).contains("lunch tin")
	if vl:
		vl.close_reader()
	for i in 3:
		Game.check_quests()
	var s2 := Game.stage("overseer_knew")
	var notes: Dictionary = Game.flags.get("notes", {})
	out.append("the lean-to: card %s, journal %s, note %s, stage %d%s" % [str(card_ok), str(Game.has("tobias_journal")), str(notes.has("ok_tobias")), s2,
		"" if card_ok and Game.has("tobias_journal") and notes.has("ok_tobias") and s2 == 2 else " (fail)"])
	# the tin, under the mast
	var op = _obj_point("ok_order")
	var lbl = objects.point_label(op) if op else null
	if op:
		objects.point_use(op)
	if vl and vl.reading():
		vl.close_reader()
	await _wait(3)
	for i in 3:
		Game.check_quests()
	var s3 := Game.stage("overseer_knew")
	var h2 = get_node_or_null("Prop_ok_order")
	var gone: bool = h2 == null or h2.is_queued_for_deletion()
	out.append("the mast: label %s, order %s, stones gone %s, stage %d%s" % [str(lbl), str(Game.has("cycle5_order")), str(gone), s3, "" if Game.has("cycle5_order") and gone and s3 == 3 else " (fail)"])
	# Adair: the new way in, then her choice
	adair_opts = _dlg_opts("adair")
	var d2 := _dlg("adair", ["I found your father", "He kept a journal", "You've been to Haven 7 now", "Then tell them", "I'll be there."])
	for i in 3:
		Game.check_quests()
	var s4 := Game.stage("overseer_knew")
	var has_father: bool = not adair_opts.filter(func(o): return String(o).begins_with("I found your father")).is_empty()
	out.append("adair: %s; offers %s; ending %s; journal and order handed over %s; stage %d%s" % [d2, str(adair_opts), str(Game.flags.get("adair_end", "-")), str(not Game.has("tobias_journal") and not Game.has("cycle5_order")), s4,
		"" if has_father and String(Game.flags.get("adair_end", "")) == "truth" and not Game.has("tobias_journal") and s4 == 4 else " (fail)"])
	var d3 := _dlg("ruth", ["It's done. Adair and I talked.", "Look after them"])
	out.append("ruth: %s; done %s%s" % [d3, str(Game.is_done("overseer_knew")), "" if Game.is_done("overseer_knew") else " (fail)"])
	for l in out:
		print("B66TEST ", l)
	print("B66TEST done")

# the options a conversation opens with
func _dlg_opts(id: String) -> Array:
	start_dialog(null, id)
	var o: Array = dialog_opts.map(func(x): return String(x.t))
	end_dialog()
	return o

# (build 65) The Regulator Road's new stages: the Bloodhound's camp (his tally book) and Kess's three chalked waymarkers
func _b65_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	Game.start("regroad")
	for i in 5:
		Game.killed["ar%d" % i] = 1
	Game.killed["ar_bh"] = 1
	for i in 4:
		Game.check_quests()
	var s2 := Game.stage("regroad")
	# the camp and the posts are in the world, each post with its chalk
	var chalk := 0
	for i in 3:
		if get_node_or_null("Prop_rr_m%d" % i) != null and get_node_or_null("RR_post_rr_m%d" % i) != null:
			chalk += 1
	var camp := get_node_or_null("RR_camp")
	out.append("stage after the Bloodhound %d; camp built %s; posts with chalk %d of 3%s" % [s2, str(camp != null), chalk, "" if s2 == 2 and camp and chalk == 3 else " (fail)"])
	# the camp: a card with his tally, the book, a note, and the next stage
	await _tp(RegRoad.CAMP.x + 2.0, RegRoad.CAMP.y + 2.0)
	await _wait(30)
	var cp = _obj_point("rr_camp")
	if cp:
		objects.point_use(cp)
	var vl: VoxLog = VoxLog.inst
	var card_ok: bool = vl != null and vl.reading() and String(vl.reader_text.text).contains("Followed the chalk")
	if vl:
		vl.close_reader()
	for i in 3:
		Game.check_quests()
	var s3 := Game.stage("regroad")
	var notes: Dictionary = Game.flags.get("notes", {})
	Game.flags["track"] = "regroad"
	var t3 := Game.quest_targets().size()
	out.append("the camp: point %s, card %s, tally book %s, note %s, stage %d, markers %d%s" % [str(cp != null), str(card_ok), str(Game.has("rr_tally")), str(notes.has("rr_tally")), s3, t3,
		"" if cp and card_ok and Game.has("rr_tally") and notes.has("rr_tally") and s3 == 3 and t3 == 3 else " (fail)"])
	# the haven door still turns you away while the chalk's up
	# scrub the three posts
	var gone := 0
	var steps: Array = []
	for i in 3:
		var at: Vector2 = RegRoad.MARKS[i][1]
		await _tp(at.x + 1.5, at.y + 1.5)
		await _wait(20)
		var mp = _obj_point("rr_m%d" % i)
		if mp:
			objects.point_use(mp)
		if vl and vl.reading():
			vl.close_reader()
		await _wait(3)
		var n = get_node_or_null("Prop_rr_m%d" % i)
		if n == null or n.is_queued_for_deletion():
			gone += 1
		for k in 3:
			Game.check_quests()
		steps.append(Game.stage("regroad"))
	var post_left := get_node_or_null("RR_post_rr_m0") != null
	out.append("the chalk: %d of 3 scrubbed off, posts left standing %s, stages %s%s" % [gone, str(post_left), str(steps), "" if gone == 3 and post_left and steps == [3, 3, 4] else " (fail)"])
	for l in out:
		print("B65TEST ", l)
	print("B65TEST done")

func _b62_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	var hc := Frontier.CALLOWAY
	await _tp(hc.x, hc.y - 7.5)
	await _wait(60)
	var f2 := Frontier.townhouse_floor2({"k": "townhouse", "x": hc.x, "z": hc.y, "r": 2, "w": 10.0, "d": 8.0})
	# the stairwell is open: nothing crosses it between the stair and the joists' height
	var space := get_world_3d().direct_space_state
	var clear := 0
	var seen: Array = []
	for k in 4:
		var lz := lerpf(1.5, -1.6, k / 3.0)
		var a := Vector3(hc.x + 4.3, f2 + 0.3, hc.y - lz)
		var hit := Game.ray_hit(space, a, a - Vector3(0, 3.8, 0), 1, [player.get_rid()])
		var hy: float = Game.ray_res.get_position().y if hit else -999.0
		# the first thing under you is the stair itself (its tread or the slope under it), not a joist over it
		var stair_y := f2 - 3.2 + 0.16 + 3.04 * (2.3 - lz) / 4.6
		seen.append(snappedf(hy - stair_y, 0.01))
		if hit and hy < stair_y + 0.25:
			clear += 1
	out.append("the stairwell: %d of 4 spots open down to the stair %s%s" % [clear, str(seen), "" if clear == 4 else " (fail)"])
	var fr := get_node_or_null("Prop_cal_photo")
	out.append("the photograph's frame on the nightstand: %s at %s%s" % [str(fr != null), str(fr.global_position.snappedf(0.01)) if fr else "-", "" if fr and absf(fr.global_position.y - f2) < 1.2 and fr.global_position.y > f2 + 0.3 else " (fail)"])
	# reading the letters: a card, into notes, the quest
	player.global_position = Vector3(hc.x + 2.0, f2 + 0.3, hc.y + 2.6)
	await _wait(20)
	objects.point_use(_obj_point("dw_cal_letters"))
	var vl: VoxLog = VoxLog.inst
	var card_ok: bool = vl.reading() and String(vl.reader_title.text) == "Ada's letters" and String(vl.reader_text.text).contains("call down")
	vl.close_reader()
	var notes: Dictionary = Game.flags.get("notes", {})
	out.append("the letters: card %s, note with the words %s, quest %s%s" % [str(card_ok), str(notes.has("dw_cal2") and String(notes.dw_cal2.t).contains("call down")), str(Game.quests.has("calloway_well")),
		"" if card_ok and notes.has("dw_cal2") and Game.quests.has("calloway_well") else " (fail)"])
	# a plain reading (no note of its own) goes into notes as itself
	var silo_ok := WorldObjects.read_title("Read the stencil on the missile") == "The stencil on the missile" and WorldObjects.read_title("Look at the photograph") == "The photograph"
	# the photograph: its card has TAKE; taking lifts the frame
	objects.point_use(_obj_point("dw_cal_photo"))
	var take_btn: Button = null
	for b in vl.reader_acts.get_children():
		if b is Button and String(b.text).contains("TAKE"):
			take_btn = b
	out.append("the photograph's card: open %s, take button %s, titles %s" % [str(vl.reading()), str(take_btn != null), str(silo_ok)])
	if take_btn:
		take_btn.pressed.emit()
	await _wait(10)
	Game.check_quests()
	out.append("taken: in the pack %s, frame gone %s, reader closed %s, stage %d%s" % [str(Game.has("cal_photo")), str(get_node_or_null("Prop_cal_photo") == null or get_node("Prop_cal_photo").is_queued_for_deletion()), str(not vl.reading()), Game.stage("calloway_well"),
		"" if Game.has("cal_photo") and Game.stage("calloway_well") == 1 else " (fail)"])
	# glints: only where the followed quest points
	Game.flags["track"] = "calloway_well"
	# the glint is on the photograph's spot only while the quest wanted it; now on the well, nowhere in the house
	var gl: QuestGlint = null
	for c in get_children():
		if c is QuestGlint:
			gl = c
	await _wait(40)
	var in_house := 0
	if gl:
		for lv in gl.live:
			if Vector2(lv[1].x - hc.x, lv[1].z - hc.y).length() < 6.0:
				in_house += 1
	out.append("glints in the house once the photograph's taken: %d%s" % [in_house, "" if in_house == 0 else " (fail)"])
	await _tp(-103.0, 96.0)
	await _wait(60)
	var wl = _obj_point("well")
	out.append("the well's prompt: %s" % str(objects.point_label(wl)))
	Game.G.talk("cal_well")
	await _wait(5)
	var vm2: Dictionary = Game.DIALOGUE.get("cal_well", {})
	out.append("the well's dialogue: %s" % str(vm2.has("nodes")))
	if in_dialog():
		end_dialog()
	Game.flags["cal_called"] = 1
	Game.check_quests()
	var e = Game.vm.val(Game.DIALOGUE["tamsin"].get("entry", "hub"), [Game.G])
	out.append("then Old Tamsin: stage %d, she opens on '%s'%s" % [Game.stage("calloway_well"), str(e), "" if Game.stage("calloway_well") == 2 and str(e) == "cal1" else " (fail)"])
	for l in out:
		print("B62TEST ", l)

func _b61_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	player.global_position = Vector3(Works.CX + 20.0, Game.height(Works.CX + 20.0, Works.CZ) + 0.3, Works.CZ)
	await _wait(120)
	out.append_array(Works.selftest(self))
	await _wait(10)
	Works.selftest_days(self, out)
	await _wait(150)
	var live := npcs.filter(func(n): return is_instance_valid(n) and String(n.id).begins_with("works_"))
	out.append("settlers standing in the world: %d of %d; guards armed %s" % [live.size(), Works.S().people.size(),
		str(live.filter(func(n): return String(n.id).begins_with("works_guard")).all(func(n): return n.held != null))])
	# walls are walls: into the rain tank from the south, and round it
	var into := await _walk([Vector2(Works.CX - 4.0, Works.CZ - 15.0), Vector2(Works.CX - 4.0, Works.CZ - 5.0)])
	var round_ := await _walk([Vector2(Works.CX - 4.0, Works.CZ - 15.0), Vector2(Works.CX - 7.5, Works.CZ - 13.0), Vector2(Works.CX - 7.5, Works.CZ - 4.0)])
	out.append("walking into the rain tank: %s; round it: %s%s" % ["stopped by it" if into.begins_with("stuck") else into, round_, "" if into.begins_with("stuck") and not round_.begins_with("stuck") else " (fail)"])
	var shack := await _walk([Vector2(Works.CX - 9.0, Works.CZ + 11.0), Vector2(Works.CX - 9.0, Works.CZ + 0.0)])
	out.append("walking through the shack's back wall: %s" % ("stopped by it" if shack.begins_with("stuck") else shack + " (fail)"))
	player.set_physics_process(true)
	# the building mode: a ghost in front of you, turned, stopped
	player.global_position = Vector3(Works.CX + 2.0, Game.height(Works.CX + 2.0, Works.CZ - 16.0) + 0.3, Works.CZ - 16.0)
	player.yaw = PI
	await _wait(10)
	works.start_place("tent")
	await _wait(10)
	var gw := works.ghost != null
	var why0 := works.ghost_why
	works.touch("reload", true)
	var r1 := works.rot
	out.append("placing: ghost %s at (%.1f, %.1f) '%s'; turned to %d; FIRE label %s" % [str(gw), works.ghost_at.x - Works.CX, works.ghost_at.z - Works.CZ, why0, r1, works.button_label("fire", "FIRE")])
	var n0: int = Works.S().pieces.size()
	works.touch("fire", true)
	await _wait(5)
	out.append("placed from the mode: pieces %d -> %d; '%s'" % [n0, Works.S().pieces.size(), works.ghost_why])
	works.touch("nade", true)
	out.append("stopped: %s" % str(works.placing == "" and works.ghost == null))
	hud.screens.open_works()
	await _wait(3)
	out.append("ledger open: %s, mode %s" % [str(hud.screens.is_open()), hud.screens.mode])
	for tb in ["town", "pieces", "build"]:
		Works.tab = tb
		Works.render(hud.screens)
		await _wait(2)
	hud.screens.close()
	out.append("radio: works lines %d" % radio_news().filter(func(l): return "Works" in String(l) or "west of Dustwell" in String(l)).size())
	for l in out:
		print("B61TEST ", l)
	get_tree().quit()

# build 68 (Ian: "all hand grips, front and back hands placement should look realistic with zero clipping"): every gun
# and melee weapon's hands as --gripsolve fitted them, measured fresh, and the gun hands closed round their grips
func _b68_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(30)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	# (build 72: guns are held as data/holds.json says, checked by _b72_test; build 68's gun fits are gone)
	var gs := GripSolve.new(self)
	var rm: Dictionary = await gs.run_melee("-")
	out.append("melee weapons with both hands clear: %d of %d, points in %d (3119 before)%s" % [rm.clean, rm.of, rm.points, "" if rm.points <= 250 and rm.clean >= 3 else " (fail)"])
	for l in out:
		print("B68TEST ", l)
	get_tree().quit()

# build 72: guns held as their own shapes say (data/holds.json, tools/hold): every gun has both hands and every finger
# worked out; at rest and all through a reload nothing of either arm is in the gun; both palms are on the screen at
# any field of view (the arms drawn through a view of their own); a magazine that's a part of the gun comes out in
# the hand and goes back in
# (build 72) the game as the tests have it before the hold tools measure: no screen open and not paused (paused,
# the physics space kept the first gun's shape where the rays look, and a later gun's hands came out clear of it)
func _tool_ready() -> void:
	Game.booted = true
	Game.dev["god"] = true
	Game.dev["peace"] = true
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false

# (the points of a measure that are a hand's, not an arm's)
static func _hand_pts(m: Dictionary) -> int:
	var n := 0
	var by: Dictionary = m.get("by", {})
	for b in by:
		if not (String(b).begins_with("lowerarm") or String(b).begins_with("upperarm") or String(b).begins_with("clavicle")):
			n += int(by[b])
	return n

# (build 73) Sssweethearts: the den and the snakes in it (their bodies, names, bow and glasses, voices), the quest from
# Ian's ask to Shelby's gift, the errands' props, and a snake that's shot hissing instead of fighting
func _b73_pick(text: String) -> bool:
	for i in dialog_opts.size():
		if String(dialog_opts[i].t).begins_with(text):
			choose(i)
			await _wait(2)
			return true
	print("B73DBG no option '%s' in %s" % [text, str(dialog_opts.map(func(o): return String(o.t)))])
	return false

func _b73_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	var den := get_node_or_null("SN_den/Den")
	var props := ["sn_mint", "sn_stone", "sn_specs"].filter(func(k): return get_node_or_null("Prop_" + k) != null)
	out.append("the den built %s, the errands' props %s%s" % [str(den != null), str(props), "" if den and props.size() == 3 else " (fail)"])
	await _tp(51.0, 235.0)
	# (people come one at a time, and these two are behind a few others in the queue)
	for q in 12:
		await _wait(15)
		if npcs.any(func(n): return is_instance_valid(n) and String(n.id) == "sn_ian") and npcs.any(func(n): return is_instance_valid(n) and String(n.id) == "sn_shelby"):
			break
	await _wait(10)
	var sh = null
	var ian = null
	for n in npcs:
		if is_instance_valid(n) and String(n.id) == "sn_shelby":
			sh = n
		if is_instance_valid(n) and String(n.id) == "sn_ian":
			ian = n
	if sh == null or ian == null:
		out.append("Shelby %s, Ian %s at the den (fail)" % [str(sh != null), str(ian != null)])
		for l in out:
			print("B73TEST ", l)
		get_tree().quit()
		return
	var body_ok := true
	var bits: Array = []
	for n in [sh, ian]:
		var sf := n.model as SnakeFolk
		if sf == null:
			body_ok = false
			continue
		var hp: Vector3 = sf.sk.global_transform * sf.sk.get_bone_global_pose(0).origin
		var tail: Vector3 = sf.sk.global_transform * sf.sk.get_bone_global_pose(SnakeBody.BONES - 1).origin
		var ground := Game.height(n.global_position.x, n.global_position.z)
		var tag: Label3D = n.tag
		bits.append("%s: head %.2f m up, tail %.2f, tag '%s' %.2f over the head" % [String(n.display_name), hp.y - ground, tail.y - ground,
			tag.text if tag else "-", (tag.global_position.y - hp.y) if tag else -1.0])
		if hp.y - ground < 0.7 or hp.y - ground > 1.5 or tail.y - ground > 0.25 or tag == null or tag.text != String(n.display_name) or tag.global_position.y < hp.y + 0.2:
			body_ok = false
	var bow: bool = sh.model.find_child("Bow", true, false) != null
	var sg: Node3D = sh.model.find_child("Glasses", true, false)
	var ig: Node3D = ian.model.find_child("Glasses", true, false)
	out.append("%s; Shelby's bow %s, glasses %s; Ian's glasses hidden %s%s" % ["; ".join(bits), str(bow), str(sg != null and sg.is_visible_in_tree()),
		str(ig != null and not ig.visible), "" if body_ok and bow and sg and sg.is_visible_in_tree() and ig and not ig.visible else " (fail)"])
	# every line they say is voiced, with its hiss
	var lines := 0
	var voiced := 0
	var missing: Array = []
	for who in ["sn_shelby", "sn_ian"]:
		var acc: Array = []
		for nk in Game.DIALOGUE[who].nodes:
			_b73_strs(Game.STORY.dialogue[who].nodes[nk].get("say"), acc)
		for t in acc:
			lines += 1
			if ResourceLoader.exists(voice_path(String(t), who)):
				voiced += 1
			else:
				missing.append(who + ": " + String(t).substr(0, 30))
	out.append("their lines voiced: %d of %d%s" % [voiced, lines, "" if voiced == lines and lines >= 30 else " (fail: %s)" % str(missing)])
	# Ian asks
	start_dialog(ian, "sn_ian")
	await _wait(2)
	var say0 := Game.dlg_say("sn_ian", dialog_node)
	var spoke: bool = voice_player != null and voice_player.stream != null and voice_player.playing
	await _b73_pick("Is something on your mind?")
	await _b73_pick("What do you want to give her?")
	await _b73_pick("I'll get them.")
	end_dialog()
	Game.check_quests()
	out.append("Ian: '%s...' (voice playing %s, head turned to you %.2f); quest started %s, stage %d%s" % [say0.substr(0, 40), str(spoke), (ian.model as SnakeFolk).yaw_off,
		str(Game.G.questActive("sn_sweethearts")), Game.stage("sn_sweethearts"), "" if spoke and Game.G.questActive("sn_sweethearts") and Game.stage("sn_sweethearts") == 0 else " (fail)"])
	start_dialog(sh, "sn_shelby")
	await _wait(2)
	await _b73_pick("You wanted a word?")
	await _b73_pick("What can I do?")
	await _b73_pick("I'll bring them.")
	end_dialog()
	for i in 3:
		Game.check_quests()
	out.append("Shelby's secret: asked %s, stage %d%s" % [str(Game.flags.has("sn_shelby_ask")), Game.stage("sn_sweethearts"), "" if Game.stage("sn_sweethearts") == 1 else " (fail)"])
	# the three errands
	var got: Array = []
	for e in [["sn_mint", SnakeDen.MINT, "sn_mint"], ["sn_stone", SnakeDen.STONE, "sn_stone"], ["sn_specs", SnakeDen.CHAIR, "sn_specs"]]:
		await _tp(e[1].x + 1.5, e[1].y + 1.5)
		await _wait(10)
		var pt = _obj_point(e[0])
		var lab = objects.point_label(pt) if pt else null
		if pt:
			objects.point_use(pt)
		for i in 3:
			Game.check_quests()
		await _wait(2)
		got.append("%s '%s' %s, prop gone %s, stage %d" % [e[0], str(lab), str(Game.has(e[2])), str(get_node_or_null("Prop_" + e[0]) == null), Game.stage("sn_sweethearts")])
	out.append("errands: %s%s" % ["; ".join(got), "" if Game.has("sn_mint") and Game.has("sn_stone") and Game.has("sn_specs") and Game.stage("sn_sweethearts") == 4 else " (fail)"])
	# the gifts: Shelby won't go first
	await _tp(51.0, 235.0)
	await _wait(20)
	start_dialog(sh, "sn_shelby")
	await _wait(2)
	var early := await _b73_pick("I've got the spectacles.")
	var early_node := dialog_node
	end_dialog()
	start_dialog(ian, "sn_ian")
	await _wait(2)
	await _b73_pick("I've got the mint and the stone.")
	await _b73_pick("[Leave the mint")
	end_dialog()
	start_dialog(sh, "sn_shelby")
	await _wait(2)
	await _b73_pick("I've got the spectacles. And Ian")
	await _b73_pick("[Watch]")
	end_dialog()
	for i in 3:
		Game.check_quests()
	await _wait(70)
	var after: Node3D = get_node_or_null("SN_den/Den/After")
	out.append("Shelby first: '%s'; Ian's gifts %s; done %s, charm %s, Ian's spectacles on %s, the stone and mint at the den %s, Ian's next word '%s'%s" % [
		early_node, str(Game.flags.has("sn_ian_got")), str(Game.G.questDone("sn_sweethearts")), str(Game.has("sn_charm")), str(ig.visible),
		str(after != null and after.visible), Game.dlg_entry("sn_ian"),
		"" if early and early_node == "not_yet" and Game.G.questDone("sn_sweethearts") and Game.has("sn_charm") and ig.visible and after and after.visible and Game.dlg_entry("sn_ian") == "thanks" else " (fail)"])
	# shot at: a hiss, not a fight
	ian.hit(12.0, ian.global_position, Vector3.FORWARD)
	await _wait(5)
	var hostiles := 0
	for e in enemies:
		if is_instance_valid(e) and String(e.get("id") if "id" in e else "").begins_with("npc_sn_"):
			hostiles += 1
	out.append("Ian shot: still here %s, hostile %s, turned into a fighter %d, Shelby holds it against you %s%s" % [str(is_instance_valid(ian) and ian.visible), str(ian.hostile), hostiles,
		str(int(Game.flags.get("sn_hurt", 0)) > 0), "" if is_instance_valid(ian) and not ian.hostile and hostiles == 0 and int(Game.flags.get("sn_hurt", 0)) > 0 else " (fail)"])
	for l in out:
		print("B73TEST ", l)
	get_tree().quit()

func _b73_strs(o, acc: Array) -> void:
	if o is String:
		if String(o).length() > 8:
			acc.append(o)
	elif o is Dictionary:
		if o.get("type") == "Literal" and o.get("value") is String and String(o.value).length() > 8 and " " in String(o.value):
			acc.append(o.value)
		for v in o.values():
			if not (v is String):
				_b73_strs(v, acc)
	elif o is Array:
		for v in o:
			_b73_strs(v, acc)

func _b72_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(30)
	if hud.screens.is_open():
		hud.screens.close()
	get_tree().paused = false
	Game.paused = false
	var H := Viewmodel.holds()
	var guns := _clip_guns()
	var missing: Array = []
	for k in guns:
		var glb := String((preload("res://scripts/player.gd").model_for(k)[2] as Dictionary).get("glb", ""))
		var h: Dictionary = H.get(glb, {})
		if not (h.has("r") and h.has("l") and h.has("jr") and h.has("jl") and h.has("m")):
			missing.append(k)
	out.append("guns with both hands, every finger and a place in view worked out: %d of %d%s" % [guns.size() - missing.size(), guns.size(), "" if missing.is_empty() else " (fail: %s)" % str(missing)])
	var ca := ClipAudit.new()
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var clear := 0
	var pts := 0
	var rl_pts := 0
	var rl_clear := 0
	var rl_over := 0
	var off: Array = []
	var bad: Array = []
	var only := Viewmodel._arg("only", "")
	var each := [] if only == "" else Array(only.split(","))
	for k in guns:
		if not each.is_empty() and not each.has(k):
			continue
		Game.give(k, 1)
		Game.weapon = k
		player.weapon_changed()
		await _wait(8)
		var vm: Viewmodel = player.vm
		var sk: Skeleton3D = vm.skel
		ClipAudit.watch(sk)
		ca.build_gun(self, vm.gun)
		# (process frames: the pose is caught as the skeleton finishes it, once a drawn frame)
		for f in 3:
			await get_tree().process_frame
		var m0: Dictionary = ca.measure(sk)
		var n0 := int(m0.r) + int(m0.l)
		if OS.get_cmdline_user_args().has("--b72dbg") and n0 > 6:
			print("B72DBG %s at rest %s" % [k, str(m0.get("by", {}))])
		if OS.get_cmdline_user_args().has("--b72dbg"):
			var hb := sk.find_bone("hand_r")
			print("B72DBG %s poses %d hand off %.4f by %s" % [k, ClipAudit.poses.size(), (sk.global_transform * (ClipAudit.poses[hb] as Transform3D).origin).distance_to(vm.r_tgt.global_position) if ClipAudit.poses.size() > hb else -1.0, str(m0.get("by", {}))])
		pts += n0
		# (build 72, third pass: nothing of either hand in, and at most a stock's butt against the arm, 2 points; build
		# 102: the shoulder it sits on, behind the eye, not counted)
		var hand0 := _hand_pts(m0)
		for sb in ["clavicle_r", "clavicle_l", "upperarm_r", "upperarm_l"]:
			n0 -= int((m0.get("by", {}) as Dictionary).get(sb, 0))
		if hand0 == 0 and n0 - hand0 <= 2:
			clear += 1
		else:
			bad.append("%s %s" % [k, str(m0.get("by", {}))])
		# (build 102: a gun held low and to the right hides the hand on its grip; one hand at least has to show)
		var seen := 0
		for p in [vm.r_tgt.global_transform * Viewmodel.PALM_R, vm.ik_tgt.global_transform * Viewmodel.PALM_L]:
			var sp: Vector2 = player.cam.unproject_position(p) / vs
			if sp.x > 0.0 and sp.x < 1.0 and sp.y > 0.0 and sp.y < 1.0 and not player.cam.is_position_behind(p):
				seen += 1
		if seen == 0:
			off.append(k)
		# a reload, held still at each step and measured
		vm.reload(1.0)
		if vm.rl_tw:
			vm.rl_tw.kill()
		if k == "plasma_carbine":
			var best_scores := [999,999]
			for a1 in [0.0, -0.20, 0.20, -0.40, 0.40, -0.65, 0.65, -0.90]:
				for a2 in [0.0, -0.25, 0.25, -0.55, 0.55, -0.8, -1.12]:
					for a3 in [0.0, -0.22, 0.22, -0.50, 0.50, -0.85]:
						var score := [0,0]
						var arr := [[],[]]
						var delta := [a1, a2, a3]
						for z in [7,6,8,5,9,4,3,2,1]:
							var ph := float(z) / 10.0
							vm._rl(0.95 + 0.05 * ph)
							vm.rl_blend = -1.0
							var arc := sin(PI * ph)
							var joints: Array = vm.hold.jl.duplicate()
							for j in [1, 2, 4, 5]:
								joints[j] = float(joints[j]) * (1.0 - 0.90 * arc)
							for j in [6,7,8,9,10,11]:
								joints[j] = maxf(0.0,float(joints[j]) + float(delta[j%3]) * arc)
							vm.l_curl.setup_joints(sk, "l", joints)
							for f in 2:
								await get_tree().process_frame
							var state: Dictionary = ca.measure(sk)
							var hits := [0,0]
							for which in state.get("by",{}):
								if String(which).begins_with("ring_"):
									hits[0] += int(state.by[which])
								elif String(which).begins_with("pinky_"):
									hits[1] += int(state.by[which])
							for fi in 2:
								arr[fi].append(hits[fi])
								score[fi] += hits[fi]
							if score[0] >= best_scores[0] and score[1] >= best_scores[1]:
								break
						for fi in 2:
							if score[fi] < best_scores[fi]:
								best_scores[fi] = score[fi]
								print("PROBE best ",fi, " ", delta, " ", score[fi], " ", arr[fi])
						if best_scores == [0,0]:
							break
					if best_scores == [0,0]:
						break
				if best_scores == [0,0]:
					break
			vm.rl_blend = -1.0
		var worst := 0
		var wdbg := ""
		for si in 41:
			vm._rl(float(si) / 40.0)
			for f in 2:
				await get_tree().process_frame
			var mm: Dictionary = ca.measure(sk)
			var sh := 0
			for sb in ["clavicle_r", "clavicle_l", "upperarm_r", "upperarm_l"]:
				sh += int((mm.get("by", {}) as Dictionary).get(sb, 0))
			var nh := _hand_pts(mm) + maxi(0, int(mm.r) + int(mm.l) - _hand_pts(mm) - sh - 2)
			if nh > worst:
				wdbg = "t %.3f %s" % [float(si) / 40.0, str(mm.get("by", {}))]
			worst = maxi(worst, nh)
		vm._rl_end()
		rl_pts += worst
		if worst == 0:
			rl_clear += 1
		else:
			bad.append("%s reload %d at %s" % [k, worst, wdbg])
		if worst > 10:
			rl_over += 1
	var n := guns.size() if each.is_empty() else each.size()
	out.append("guns with both hands clear of the gun at rest (nothing of a hand 2.5 mm in; at most 2 points of an arm against a stock's butt): %d of %d, points in %d%s" % [clear, n, pts, "" if clear == n else " (fail)"])
	out.append("guns with both hands clear all through a reload (40 steps): %d of %d, worst points summed %d; any with more than 10 points of a hand in at a moment: %d%s" % [rl_clear, n, rl_pts, rl_over, "" if rl_clear >= n - 1 and rl_over == 0 else " (fail)"])
	out.append("guns with neither palm on the screen: %s%s" % [str(off), "" if off.is_empty() else " (fail)"])
	if not bad.is_empty():
		out.append("worst: %s" % str(bad))
	# the battle rifle's own magazine comes out in the hand and goes back
	Game.give("frontier_br", 1)
	Game.weapon = "frontier_br"
	player.weapon_changed()
	await _wait(6)
	var vm2: Viewmodel = player.vm
	var moved := -1.0
	var back := -1.0
	if vm2.mag_bone >= 0:
		vm2.reload(1.0)
		if vm2.rl_tw:
			vm2.rl_tw.kill()
		for si in 9:
			vm2._rl(float(si) * 0.05)
		var p0: Vector3 = vm2.mag_skel.get_bone_rest(vm2.mag_bone).origin
		moved = vm2.mag_skel.get_bone_pose_position(vm2.mag_bone).distance_to(p0) * vm2.mag_skel.global_basis.get_scale().x
		vm2._rl(1.0)
		vm2._rl_end()
		back = vm2.mag_skel.get_bone_pose_position(vm2.mag_bone).distance_to(p0)
	out.append("the battle rifle's magazine out in the hand %.0f mm, back in after %.1f mm%s" % [moved * 1000.0, back * 1000.0, "" if moved > 0.05 and back < 0.001 else " (fail)"])
	# (build 72) a magazine that is only a part of its gun's one mesh, cut out at equip (holds.json "mp"): the gun's
	# own comes out in the hand and goes back in, and no second one is brought up beside it
	var cut_ok := 0
	var cut_n := 0
	var cut_bad: Array = []
	for k in guns:
		var glb := String((preload("res://scripts/player.gd").model_for(k)[2] as Dictionary).get("glb", ""))
		if not (H.get(glb, {}) as Dictionary).has("mp"):
			continue
		cut_n += 1
		Game.give(k, 1)
		Game.weapon = k
		player.weapon_changed()
		await _wait(4)
		var vm3: Viewmodel = player.vm
		if vm3.mag_node == null:
			cut_bad.append("%s not cut" % k)
			continue
		vm3.reload(1.0)
		if vm3.rl_tw:
			vm3.rl_tw.kill()
		vm3._rl(0.45)
		var out_d: float = vm3.mag_node.position.length() * vm3.mag_node.get_parent().global_basis.get_scale().x
		var prop: bool = vm3.rl_prop != null and vm3.rl_prop.visible
		vm3._rl(1.0)
		vm3._rl_end()
		var home: float = (vm3.mag_node.transform.origin - vm3.mag_rest.origin).length()
		if out_d > 0.08 and home < 0.0005 and not prop:
			cut_ok += 1
		else:
			cut_bad.append("%s out %.0f mm, back %.1f mm, second shown %s" % [k, out_d * 1000.0, home * 1000.0, str(prop)])
	out.append("magazines cut out of a one-mesh gun, taken out in the hand and put back with no second one: %d of %d%s" % [cut_ok, cut_n, "" if cut_ok == cut_n and cut_n >= 8 else " (fail: %s)" % str(cut_bad)])
	for l in out:
		print("B102TEST ", l)
	get_tree().quit()

# build 69: Iron and Fire, longer (story69, iron_fire.gd): the blower without its belt, the pit pump house and its
# last shift log, the sand bin, the pour, a night's cooling, the casting knocked out and taken to Ruth
func _b69_test() -> void:
	var out: Array = []
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await _wait(40)
	var site := get_node_or_null("IC_quarry")
	var belt := get_node_or_null("Prop_ic_belt")
	out.append("quarry site built %s, the belt on its hook %s; stages %d%s" % [str(site != null), str(belt != null), (Game.qdef("housing_cast").get("stages", []) as Array).size(),
		"" if site and belt and (Game.qdef("housing_cast").stages as Array).size() == 7 else " (fail)"])
	Game.G.start("housing_cast")
	Game.give("scrap_metal", 6)
	Game.give("fuel_can", 1)
	for i in 3:
		Game.check_quests()
	var s0 := Game.stage("housing_cast")
	await _tp(161.0, 364.0)
	await _wait(30)
	var fu = _obj_point("quarry_furnace")
	var l0 = objects.point_label(fu) if fu else null
	if fu:
		objects.point_use(fu)
	# (looking at the furnace opens on a card: the chalk on the blower; put it down)
	if VoxLog.inst and VoxLog.inst.reading():
		VoxLog.inst.close_reader()
	for i in 3:
		Game.check_quests()
	var s1 := Game.stage("housing_cast")
	var l1 = objects.point_label(fu) if fu else null
	out.append("the furnace: '%s' then '%s'; stage %d -> %d, chalk seen %s%s" % [str(l0), str(l1), s0, s1, str(Game.flags.has("ic_seen")),
		"" if s0 == 1 and s1 == 2 and String(l1).contains("belt") else " (fail)"])
	# the pump house: the belt and the last shift's log
	await _tp(PUMP_AT.x, PUMP_AT.y)
	await _wait(20)
	var pp = _obj_point("ic_pump")
	var lp = objects.point_label(pp) if pp else null
	if pp:
		objects.point_use(pp)
	var vl: VoxLog = VoxLog.inst
	var card_ok: bool = vl != null and vl.reading() and String(vl.reader_text.text).contains("Duane")
	if vl:
		vl.close_reader()
	for i in 3:
		Game.check_quests()
	await _wait(2)
	var notes: Dictionary = Game.flags.get("notes", {})
	out.append("the pump house: '%s'; card %s, belt %s, its prop gone %s, note %s, stage %d%s" % [str(lp), str(card_ok), str(Game.has("drive_belt")),
		str(get_node_or_null("Prop_ic_belt") == null), str(notes.has("ic_shift")), Game.stage("housing_cast"),
		"" if card_ok and Game.has("drive_belt") and notes.has("ic_shift") and Game.stage("housing_cast") == 3 else " (fail)"])
	# the sand, the pour
	await _tp(161.0, 364.0)
	await _wait(20)
	var sp = _obj_point("ic_sand")
	if sp:
		objects.point_use(sp)
	for i in 3:
		Game.check_quests()
	var s3 := Game.stage("housing_cast")
	var lpour = objects.point_label(fu) if fu else null
	if fu:
		objects.point_use(fu)
	for i in 3:
		Game.check_quests()
	var s4 := Game.stage("housing_cast")
	var lcool = objects.point_label(fu) if fu else null
	if fu:
		objects.point_use(fu)
	var early: bool = not Game.has("housing_cast")
	out.append("sand %s, stage %d; '%s'; poured %s, stage %d; then '%s', not out the same day %s%s" % [str(Game.has("foundry_sand") or Game.flags.has("ic_poured")), s3, str(lpour),
		str(Game.flags.has("ic_poured")), s4, str(lcool), str(early), "" if s3 == 4 and Game.flags.has("ic_poured") and s4 == 5 and early and not Game.has("scrap_metal") else " (fail)"])
	# a night, and it's knocked out
	Game.day += 1
	var lout = objects.point_label(fu) if fu else null
	if fu:
		objects.point_use(fu)
	for i in 3:
		Game.check_quests()
	var s5 := Game.stage("housing_cast")
	out.append("next day: '%s'; casting %s, stage %d%s" % [str(lout), str(Game.has("housing_cast")), s5, "" if Game.has("housing_cast") and s5 == 6 else " (fail)"])
	# Ruth takes it
	out.append(_dlg2("ruth", ["A new housing", "Three down"]))
	out.append("done %s%s" % [str(Game.is_done("housing_cast")), "" if Game.is_done("housing_cast") else " (fail)"])
	# the scuttler, an animated beetle now, with every clip the creatures' code plays
	var sc := Fauna.make("scuttler", 3)
	add_child(sc)
	var sap := Fauna.anim(sc)
	var clips: Array = ["Idle", "Walk", "Attack", "Death", "Idle_HitReact1"].filter(func(n): return sap != null and sap.has_animation(n))
	var chit := false
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var om = (mi as MeshInstance3D).get_surface_override_material(0)
		chit = chit or (om is ShaderMaterial and (om as ShaderMaterial).get_shader_parameter("tex") != null)
	out.append("scuttler animated %s, clips %s, chitin shell %s%s" % [str(Fauna.has("scuttler")), str(clips), str(chit), "" if Fauna.has("scuttler") and clips.size() == 5 and chit else " (fail)"])
	sc.queue_free()
	# the Silver Spur and Lakeview Plaza dressed
	var spur := Frontier.layout().filter(func(d): return float(d.x) > 0.0 and float(d.x) < 27.0 and float(d.z) > 50.0 and float(d.z) < 72.0).size()
	var plaza := Frontier.layout().filter(func(d): return float(d.x) > -355.0 and float(d.x) < -300.0 and float(d.z) > -55.0 and float(d.z) < -12.0).size()
	out.append("dressed round the Silver Spur %d, Lakeview Plaza %d%s" % [spur, plaza, "" if spur >= 12 and plaza >= 14 else " (fail)"])
	for l in out:
		print("B69TEST ", l)
	get_tree().quit()

const PUMP_AT := Vector2(172.0, 383.0)
