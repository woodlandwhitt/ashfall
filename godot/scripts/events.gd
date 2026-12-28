# Things that happen on the road between places (main.js evTick/startEvent): raiders hitting a caravan (save it for a
# reward), a wandering trader with her ox, a stranded traveller who needs help (or can be robbed), a dead scavenger
# with something still in his pack and the hounds that killed him. Plus karma's company (huntTick): bounty hunters
# track down the wicked, and Kess sends hired guns after the good.
class_name RoadEvents
extends Node

const KINDS := ["caravan", "trader", "stranger", "scav", "radstorm", "caravan", "stranger", "scav"]
var main
var t := 150.0
var cur: Dictionary = {}
var amb_n := 0
var signal_t := 70.0
var delivery_t := 0.0
var beacon := Vector3.INF
const DISPATCH := "A bell rings twice. A strip of paper feeds out. “Dustwell paid in full. Two doses. Keep cold.” Someone has written on the back, “Tin Row called again. Both kids are still breathing. Please.”"


func setup(m) -> void:
	main = m

func _physics_process(dt: float) -> void:
	if Game.interior() or Game.paused or Game.player == null or not Game.booted and not OS.get_cmdline_user_args().has("--events"):
		return
	_hunt(dt)
	_raid(dt)
	var pp: Vector3 = Game.player.global_position
	if Game.flags.has("cold_route"):
		delivery_t -= dt
		if delivery_t <= 0.0:
			delivery_t = 0.5
			_deliver(pp)
	if not cur.is_empty():
		cur.t += dt
		var d := Vector2(float(cur.x) - pp.x, float(cur.z) - pp.z).length()
		if cur.kind == "dispatch" and beacon != Vector3.INF:
			var glow: StandardMaterial3D = cur.glow
			glow.emission_energy_multiplier = 1.5 + 3.0 * pow(maxf(0.0, cos(cur.t * 4.0)), 4)
			cur.chirp -= dt
			if cur.chirp <= 0.0 and d < 40.0:
				Sfx.play_at("k_metal_click", beacon, -3.0, 1.4)
				cur.chirp = 2.4
		if not cur.seen and d < 55.0:
			cur.seen = true
			match String(cur.kind):
				"caravan":
					Game.msg("Gunfire ahead: raiders are hitting a caravan!")
					Game.start("caravan_rescue")
					if not Game.flags.get("track_manual", false):
						Game.flags["track"] = "caravan_rescue"
				"trader": Game.msg("A trader's cart sits by the road, ox dozing in the traces.")
				"stranger": Game.msg("Someone is waving at you from beside a burnt-out cart.")
				"scav": Game.msg("Vultures circle over something ahead.")
		if cur.kind == "caravan" and not Game.flags.get("evClear") and not cur.foes.is_empty():
			var all_dead := true
			for e in cur.foes:
				if is_instance_valid(e) and not e.dead:
					all_dead = false
			if all_dead:
				Game.flags["evClear"] = true
				Game.check_quests()
				main.speak("You saved our wagons. Here, take this, and our thanks.", "trader")
		if cur.kind == "radstorm":
			if cur.t > cur.dur:
				main.atmos.set_weather("cloudy")
				Game.msg("The green light fades. The radstorm has passed.")
				clear()
				t = randf_range(150.0, 280.0)
			return
		if d > 190.0 or (cur.t > 600.0 and d > 70.0):
			clear()
			t = randf_range(120.0, 240.0)
		return
	# A first discovery on the open road. A failed search near town or a
	# skipped signal never replaces the regular event schedule.
	if not Game.flags.has("cold_choice"):
		signal_t -= dt
		if signal_t <= 0.0:
			signal_t = 25.0
			if not main.in_combat() and start("dispatch"):
				signal_t = 320.0
				return
	t -= dt
	if t <= 0.0:
		t = randf_range(150.0, 280.0)
		start(KINDS[randi() % KINDS.size()])

# a flat, open spot 45-75 m from you, away from every settlement
func spot() -> Variant:
	var pp: Vector3 = Game.player.global_position
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for i in 30:
		var a := randf() * TAU
		var dd := randf_range(45.0, 75.0)
		var x := pp.x + sin(a) * dd
		var z := pp.z + cos(a) * dd
		if x < Game.x0 + 40.0 or z < Game.z0 + 40.0 or x > Game.x0 + Game.hw - 41.0 or z > Game.z0 + Game.hd - 41.0:
			continue
		var near_town := false
		for k in Game.DB.locs:
			var L: Dictionary = Game.DB.locs[k]
			if Vector2(float(L.x) - x, float(L.z) - z).length() < float(L.get("r", 30)) + 25.0:
				near_town = true
				break
		if near_town or Difficulty.near_vault(x, z):
			continue
		var h := Game.height(x, z)
		# (build 66) flatter than before (1.4 m over 3 m let a wagon come down on a hillside with one side in the air)
		var flat := true
		for o: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
			if absf(Game.height(x + o.x, z + o.y) - h) > 0.7:
				flat = false
		if not flat:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 2.5
		q.shape = sh
		q.transform = Transform3D(Basis(), Vector3(x, h + 3.0, z))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		return Vector2(x, z)
	return null

func start(kind: String, at = null) -> bool:
	clear()
	var sp = at if at != null else spot()
	if sp == null:
		return false
	cur = {"kind": kind, "x": sp.x, "z": sp.y, "npcs": [], "props": [], "foes": [], "chests": [], "t": 0.0, "seen": false, "dur": 0.0}
	var x: float = sp.x
	var z: float = sp.y
	match kind:
		"dispatch":
			_dispatch(x, z)
		"radstorm":
			if main.atmos == null:
				return false
			main.atmos.set_weather("radstorm", true)
			cur.seen = true
			cur.dur = randf_range(80.0, 130.0)
			Game.msg("Radstorm! The sky is turning green. Get under a roof.")
			Game.banner("RADSTORM", "Find shelter")
			Sfx.play("o_drone", -4.0)
		"caravan":
			cur.props.append(_wagon(x, z, false))
			cur.npcs.append(_npc("trader", x + 2.2, z + 1.2))
			Game.flags.erase("evClear")
			Game.flags["evPos"] = {"x": x, "z": z}
			for i in 3 + (1 if Game.level > 4 else 0):
				var a := i / 4.0 * TAU
				var e = _enemy("heavy" if Game.level > 6 and i == 0 else "raider", x + sin(a) * 9.0, z + cos(a) * 9.0, true)
				if e:
					cur.foes.append(e)
		"trader":
			cur.npcs.append(_npc("trader", x, z))
			var ox = _enemy("ox", x + 2.5, z + 1.0, false)
			if ox:
				cur.foes.append(ox)
		"stranger":
			Game.flags.erase("evHelped")
			cur.npcs.append(_npc("stranger", x, z))
			cur.props.append(_wagon(x + 3.0, z - 1.0, true))
		"scav":
			var body := _body(x, z)
			cur.props.append(body)
			var ch := {"_k": "chest", "id": "ev_body" + str(Time.get_ticks_msec() % 1000000), "x": x, "z": z, "y": Game.height(x, z),
				"tier": "rare" if randf() < 0.3 else "common", "name": "Dead Scavenger", "fixed": [["caps", 15 + randi() % 40]]}
			main.objects.add_dynamic(ch)
			cur.chests.append(ch)
			var tp := "stalker" if Game.level > 5 and Game.region.etypes.has("stalker") else "hound"
			for i in 2 + (1 if randf() < 0.5 else 0):
				var e = _enemy(tp, x + 6.0 + i * 2.0, z - 5.0, true)
				if e:
					cur.foes.append(e)
	return true

# A portable clinic cooler. No light or per-frame scene search is needed.
func _dispatch(x: float, z: float) -> void:
	var base := Vector3(x, Game.height(x, z), z)
	cur.props.append(_wagon(x + 3.0, z + 0.5, true))
	var box := Node3D.new()
	main.add_child(box)
	box.global_position = base
	cur.props.append(box)
	var steel := Color(0.12, 0.17, 0.17)
	var enamel := Color(0.80, 0.78, 0.60)
	var orange := Color(1.0, 0.38, 0.08)
	_piece(box, Vector3(0.98, 0.60, 0.62), Vector3(0, 0.24, 0), steel)
	_piece(box, Vector3(1.02, 0.12, 0.66), Vector3(0, 0.60, 0), enamel)
	for side in [-1, 1]:
		_piece(box, Vector3(0.06, 0.50, 0.66), Vector3(0.34 * side, 0.38, 0), enamel)
		_piece(box, Vector3(0.31, 0.08, 0.02), Vector3(0, 0.29, 0.315 * side), orange)
		_piece(box, Vector3(0.08, 0.30, 0.02), Vector3(0, 0.29, 0.315 * side), orange)
		_piece(box, Vector3(0.10, 0.14, 0.04), Vector3(0.34 * side, 0.55, 0.35), steel)
		_piece(box, Vector3(0.04, 0.09, 0.06), Vector3(0.14 * side, 0.70, 0.0), steel)
	_piece(box, Vector3(0.32, 0.05, 0.06), Vector3(0, 0.75, 0), steel)
	_piece(box, Vector3(0.04, 1.1, 0.04), Vector3(-0.4, 1.2, 0.0), steel)
	cur.glow = _piece(box, Vector3(0.14, 0.19, 0.14), Vector3(-0.4, 1.8, 0.0), Color(0.23, 1.0, 0.9))
	cur.glow.emission_enabled = true
	cur.glow.emission = Color(0.15, 0.95, 0.76)
	cur.chirp = 0.0
	beacon = base + Vector3.UP * 1.8
	var latch := {"_k": "dispatch", "id": "road_cooler", "x": x, "y": base.y, "z": z}
	main.objects.add_dynamic(latch)
	cur.chests.append(latch)
	Game.msg("A courier beacon is tapping out an SOS. Follow the teal diamond on the compass.")

func _piece(parent: Node3D, dims: Vector3, pos: Vector3, tint: Color) -> StandardMaterial3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	parent.add_child(part)
	return mat

func inspect_case() -> void:
	if cur.get("kind") != "dispatch" or Game.flags.has("cold_choice"):
		return
	var ui: Screens = main.hud.screens
	ui._open("dispatch")
	ui._clear()
	var list := ui._scroll()
	ui._label(list, "NORTH ROAD    /    MEDICAL DISPATCH", 25, ui.GREEN)
	ui._label(list, DISPATCH, 21, Color(0.93, 0.95, 0.80))
	ui._label(list, "The cooler has enough power to reach Dustwell. Tin Row is farther.", 18, ui.DIM)
	ui._button(list, "Honor the invoice    ·    Deliver to Dustwell for 90 chits", _choose.bind("dustwell"))
	ui._button(list, "Rewire the cooler    ·    Deliver to Tin Row    ·    Requires 1 Circuit Board", _choose.bind("tinrow"), 0, Game.has("circuit"))
	ui._button(list, "Break the seal    ·    Keep 2 Stim Shots    ·    Lose karma", _choose.bind("keep"))
	ui._button(list, "Leave it for now", ui.close)

func _choose(route: String) -> void:
	if Game.flags.has("cold_choice") or cur.get("kind") != "dispatch" or main.hud.screens.mode != "dispatch":
		return
	if route == "tinrow" and not Game.has("circuit"):
		return
	Game.flags["cold_choice"] = route
	main.hud.screens.close()
	var notes: Dictionary = Game.flags.get("notes", {})
	notes["courier_invoice"] = {"h": "North Road invoice", "t": DISPATCH, "day": Game.day, "n": notes.size()}
	Game.flags["notes"] = notes
	clear()
	t = randf_range(100.0, 180.0)
	if route == "keep":
		Game.flags["cold_broken"] = true
		Game.give("stimpak", 2)
		Game.add_karma(-3, "You broke the clinic seal")
		Game.msg("You pocket both Stim Shots. The cooler goes quiet.")
		notes.courier_invoice.t += "\n\nI took both doses. I can still hear that bell."
		return
	if route == "tinrow":
		Game.take("circuit")
	Game.flags["cold_route"] = route
	var q := "cold_chain_row" if route == "tinrow" else "cold_chain"
	Game.start(q)
	if not Game.flags.get("track_manual", false):
		Game.flags["track"] = q
		Game.quest_changed.emit()

func _deliver(pp: Vector3) -> void:
	var route := String(Game.flags.get("cold_route", ""))
	if route == "" or not Game.DB.locs.has(route) or Game.hp <= 0.0 or main.in_dialog() or main.in_combat():
		return
	var town: Dictionary = Game.DB.locs[route]
	if Vector2(pp.x - float(town.x), pp.z - float(town.z)).length() > float(town.r) * 0.72:
		return
	Game.flags.erase("cold_route")
	var row := route == "tinrow"
	Game.complete("cold_chain_row" if row else "cold_chain")
	var ending := ("The nurse takes the case without a word. By the time you reach the door, two small voices are arguing over a blanket." if row else "The runner checks the seal twice. “First cold delivery in a month.” He presses the chits into your palm.")
	Game.msg(ending)
	if Game.flags.get("notes", {}).has("courier_invoice"):
		Game.flags.notes.courier_invoice.t += "\n\n" + ending

func clear() -> void:
	beacon = Vector3.INF
	if cur.is_empty():
		return
	for n in cur.npcs:
		if is_instance_valid(n) and n != main.dialog_npc:
			main.npcs.erase(n)
			n.queue_free()
	for p in cur.props:
		if is_instance_valid(p):
			p.queue_free()
	for e in cur.foes:
		if is_instance_valid(e) and not e.dead:
			main.enemies.erase(e)
			e.queue_free()
	for ch in cur.chests:
		main.objects.remove_dynamic(ch)
	cur = {}

func _npc(id: String, x: float, z: float):
	var n = preload("res://scripts/npc.gd").new()
	main.add_child(n)
	var look := {}
	for d in Game.region.npcs:
		if String(d.id) == id:
			look = d.get("look", {})
	n.setup({"id": id, "name": id, "x": x, "z": z, "rot": randf() * TAU, "wander": null, "look": look})
	main.npcs.append(n)
	return n

func _enemy(type: String, x: float, z: float, hostile: bool):
	if not Game.region.etypes.has(type):
		type = "raider"
	# (build 41) the wild sends what suits your level
	if hostile and not " ".join(OS.get_cmdline_user_args()).contains("lineup"):
		var gt := Difficulty.gate(type)
		if gt != "":
			type = gt
	var e = preload("res://scripts/enemy.gd").new()
	main.add_child(e)
	amb_n += 1
	e.setup({"type": type, "x": x, "z": z, "y": Game.height(x, z), "hostile": hostile, "id": "ev_" + type + str(amb_n)}, Game.region.etypes[type])
	main.enemies.append(e)
	return e

# a covered wagon (or a burnt-out one)
func _wagon(x: float, z: float, burnt: bool) -> Node3D:
	var g := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.23, 0.16, 0.1) if burnt else Color(0.54, 0.42, 0.28)
	wood.roughness = 0.85
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.29, 0.27, 0.23) if burnt else Color(0.85, 0.8, 0.69)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bed := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.5, 3.2)
	bed.mesh = bm
	bed.material_override = wood
	bed.position.y = 0.9
	g.add_child(bed)
	if not burnt:
		var arc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.95
		cm.bottom_radius = 0.95
		cm.height = 3.0
		arc.mesh = cm
		arc.material_override = cloth
		arc.rotation = Vector3(PI / 2, 0, 0)
		arc.position.y = 1.15
		arc.scale = Vector3(1, 1, 0.75)
		g.add_child(arc)
	for w in [[-0.95, 1.0], [0.95, 1.0], [-0.95, -1.0], [0.95, -1.0]]:
		var wh := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.55
		wm.bottom_radius = 0.55
		wm.height = 0.12
		wh.mesh = wm
		wh.material_override = wood
		wh.rotation.z = PI / 2
		wh.position = Vector3(w[0], 0.55, w[1])
		g.add_child(wh)
	main.add_child(g)
	# (build 66) stood on its four wheels: tilted to the ground under them along and across, at the height the
	# wheels meet it, instead of level at the height under its middle with the downhill wheels in the air
	var yaw := randf() * TAU
	var b := Basis(Vector3.UP, yaw)
	var hw: Array = []
	for w in [[-0.95, 1.0], [0.95, 1.0], [-0.95, -1.0], [0.95, -1.0]]:
		var wp: Vector3 = Vector3(x, 0, z) + b * Vector3(w[0], 0, w[1])
		hw.append(Game.height(wp.x, wp.z))
	var front: float = (hw[0] + hw[1]) * 0.5
	var back: float = (hw[2] + hw[3]) * 0.5
	var left: float = (hw[0] + hw[2]) * 0.5
	var right: float = (hw[1] + hw[3]) * 0.5
	var pitch := atan2(front - back, 2.0)
	var roll := atan2(right - left, 1.9)
	g.global_position = Vector3(x, (front + back) * 0.5 - 0.04, z)
	g.basis = b * Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll + (0.25 if burnt else 0.0))
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.9, 1.6, 3.2)
	cs.shape = bx
	cs.position.y = 0.8
	sb.add_child(cs)
	g.add_child(sb)
	return g

# what's left of a scavenger
func _body(x: float, z: float) -> Node3D:
	var m := Humanoid.build("Male_Peasant", Color(0.55, 0.48, 0.4), Color(0.8, 0.7, 0.6))
	main.add_child(m)
	m.global_position = Vector3(x, Game.height(x, z) + 0.15, z)
	m.rotation = Vector3(0, randf() * TAU, PI / 2)
	var ap: AnimationPlayer = m.get_node_or_null("AnimationPlayer")
	if ap:
		ap.play("Idle")
		ap.pause()
	return m

# karma brings company
func _hunt(dt: float) -> void:
	var bad := Game.karma <= -40
	var good: bool = Game.karma >= 40 and not Game.flags.get("kessFriend")
	if not bad and not good:
		return
	var pp: Vector3 = Game.player.global_position
	for k in Game.DB.locs:
		var L: Dictionary = Game.DB.locs[k]
		if Vector2(pp.x - float(L.x), pp.z - float(L.z)).length() < float(L.get("r", 30)) * 1.3:
			return
	# (build 51) nobody hunts you by Haven 12's door
	if Difficulty.near_vault(pp.x, pp.z):
		return
	Game.flags["huntT"] = float(Game.flags.get("huntT", 240.0)) - dt
	if float(Game.flags.huntT) > 0.0:
		return
	Game.flags["huntT"] = randf_range(420.0, 780.0)
	var type := "sniper" if bad else "raider"
	var n := 2 + (1 if randf() < 0.4 else 0)
	var a: float = Game.player.yaw + PI + randf_range(-0.5, 0.5)
	for i in n:
		var x := clampf(pp.x - sin(a) * 48.0 + randf_range(-5, 5), -460, 460)
		var z := clampf(pp.z - cos(a) * 48.0 + randf_range(-5, 5), -460, 460)
		var e = _enemy(type, x, z, true)
		e.state = "chase"
	Game.banner("HUNTED" if bad else "AMBUSH", "Bounty hunters have tracked you down" if bad else "Kess has sent hired guns to stop you")
	Sfx.play("o_creature1", -2.0)

# ---------------------------------------------------------------- raids on the towns (build 19)
# Now and then, while you're in a guarded settlement, raiders, a hound pack or a knot of ghouls come in from the
# edge of it. The guards meet them (npc.gd _defend), the townsfolk run, and you can join in or keep your head down.
var raid_t := -1.0
var _raid_acc := 0.0
func _raid(dt: float) -> void:
	# (build 103: who's about is counted four times a second, not sixty)
	_raid_acc += dt
	if _raid_acc < 0.25:
		return
	dt = _raid_acc
	_raid_acc = 0.0
	var force := OS.get_cmdline_user_args().has("--raid") or OS.get_cmdline_user_args().has("--b19test")
	# the other test runs walk through towns on a script: a raid would only get in their way
	if not force and " ".join(OS.get_cmdline_user_args()).contains("test"):
		return
	if raid_t < 0.0:
		raid_t = 3.0 if force else randf_range(260.0, 480.0)
	var pp: Vector3 = Game.player.global_position
	var guards: Array = []
	for n in main.npcs:
		if is_instance_valid(n) and n.visible and n.get("guard") and not n.hostile and not n.follow and n.global_position.distance_to(pp) < 45.0:
			guards.append(n)
	if guards.is_empty() or main.in_dialog():
		return
	raid_t -= dt
	if raid_t > 0.0:
		return
	raid_t = randf_range(620.0, 1100.0) if not force else 99999.0
	for e in main.enemies:
		if is_instance_valid(e) and not e.dead and e.hostile and e.global_position.distance_to(pp) < 70.0:
			return
	var c := Vector3.ZERO
	for g in guards:
		c += g.global_position
	c /= guards.size()
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var kinds: Array = []
	for k in ["raider", "raider", "hound", "ghoul", "marauder"]:
		if Game.region.etypes.has(k):
			kinds.append(k)
	if kinds.is_empty():
		return
	var kind: String = kinds[randi() % kinds.size()]
	var n := (2 if kind == "raider" or kind == "marauder" else 3) + (1 if Game.level > 6 else 0)
	# (build 51) at the Camp of the Door, only ever a couple of scuttlers
	if Difficulty.near_vault(c.x, c.z) and Game.region.etypes.has("scuttler"):
		kind = "scuttler"
		n = 2
	for tries in 24:
		var a := randf() * TAU
		var x := c.x + sin(a) * randf_range(44.0, 52.0)
		var z := c.z + cos(a) * randf_range(44.0, 52.0)
		if x < Game.x0 + 30.0 or z < Game.z0 + 30.0 or x > Game.x0 + Game.hw - 31.0 or z > Game.z0 + Game.hd - 31.0:
			continue
		var h := Game.height(x, z)
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 2.0
		q.shape = sh
		q.transform = Transform3D(Basis(), Vector3(x, h + 2.4, z))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		for i in n:
			var e = _enemy(kind, x + randf_range(-3, 3), z + randf_range(-3, 3), true)
			e.state = "chase"
			e.home = c
		var what: String = {"raider": "Raiders", "marauder": "Marauders", "hound": "A hound pack", "ghoul": "Ghouls", "scuttler": "Scuttlers"}.get(kind, "Raiders")
		Game.banner("RAID", what + " are coming into town")
		Game.msg(what + " are coming in! The guards are moving to meet them.")
		Sfx.play("o_creature1", -2.0)
		Game.flags["raids"] = int(Game.flags.get("raids", 0)) + 1
		return
