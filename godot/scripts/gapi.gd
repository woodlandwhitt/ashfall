# The game API the converted quest and dialogue logic calls: the same names and meanings as the WebView build's G
# object (main.js), backed by the Godot Game autoload and the main scene. install() puts it and the other globals the
# logic refers to (flags, P, msg, sfx, Math, the data tables...) into a JsVM.
class_name GApi
extends RefCounted

var vm: JsVM

static func install(v: JsVM, logic: Dictionary) -> GApi:
	var g := GApi.new()
	g.vm = v
	v.define("G", g)
	v.define("P", PProxy.new())
	v.define("flags", Game.flags)
	v.define("sfx", SfxProxy.new())
	v.define("Math", MathObj.new())
	v.define("Object", ObjectObj.new())
	v.define("KHM", KhmProxy.new())
	v.define("dev", {"god": false, "fastText": false})
	v.define("msg", func(a = "", b = "", c = ""): Game.msg(v.to_str(a) + ("" if b == null or str(b) == "" else " " + v.to_str(b))))
	v.define("checkQuests", func(): Game.check_quests())
	v.define("banner", func(a = "", b = ""): Game.banner(v.to_str(a), v.to_str(b)))
	v.define("speak", func(t = "", voice = null): if Game.main: Game.main.speak(v.to_str(t), "narrator"))
	v.define("syncLostThings", func(): pass)
	v.define("cellTravel", func(i = 0, inward = true): if Game.main: Game.main.cell_travel(int(v.num(i)), bool(inward)))
	v.define("cellName", func(i = 0): return Game.cell_name(int(v.num(i))))
	v.define("spat", func(x = 0, z = 0): return null)
	v.define("pick", func(a = []): return a[randi() % a.size()] if a is Array and a.size() else null)
	v.define("addXp", func(n = 0): Game.add_xp(int(v.num(n))))
	v.define("maxHp", func(): return Game.hp_max)
	v.define("radMul", func(): return 1.0)
	v.define("setTimeout", func(f = null, ms = 0): (func(): v.call_value(f)).call_deferred())
	v.define("karmaTitle", func(k = 0): return Game.karma_title(int(v.num(k))))
	v.define("stageText", func(id = ""): return Game.stage_text(_s(id)))
	v.define("killed", Game.killed)
	for k in logic.get("helpers", {}):
		v.define(k, v.fn_of(logic.helpers[k]))
	for k in logic.get("consts", {}):
		v.define(k, logic.consts[k])
	v.define("QUESTS", logic.quests)
	v.define("DIALOGUE", logic.dialogue)
	v.define("COMPANIONS", logic.get("companions", {}))
	v.define("ITEMS", Game.DB.items)
	v.define("ENEMIES", Game.DB.enemies)
	v.define("LORE", Game.DB.lore)
	v.define("VENDORS", Game.DB.vendors)
	v.define("LOCS", Game.DB.locs)
	return g

static func _s(v) -> String:
	return "" if v == null else str(v)

func js_get(k: String):
	match k:
		"flags": return Game.flags
		"caps": return Game.caps
		"P": return vm.globals.vars.P
		"day": return Game.day
	return null

# ---------------------------------------------------------------- inventory
func count(id = "") -> int: return Game.count(_s(id))
func has(id = "") -> bool: return Game.count(_s(id)) > 0
func stat(s = "") -> int: return int(Game.stats.get(_s(s), 5))
func give(id = "", n = 1) -> void:
	if _s(id) == "caps":
		Game.caps += int(vm.num(n))
		Game.stats_changed.emit()
		return
	Game.give(_s(id), int(vm.num(n)))
	Game.check_quests()
func take(id = "", n = 1) -> void:
	if Game.count(_s(id)) > 0:
		Game.take(_s(id), int(vm.num(n)))
func rep(f = "", n = 0) -> void: Game.rep(_s(f), int(vm.num(n)))
func repOf(f = "") -> int: return Game.rep_of(_s(f))
# the council: name a side
func pledge(f = "") -> void:
	var k := _s(f)
	Game.flags["pledge"] = k
	for x in ["dustwell", "saltreach", "lamplight", "gantry", "haven"]:
		Game.rep(x, 4 if x == k else -1)
	Game.give("council_token", 1)
	Game.complete("council")
func addCaps(n = 0) -> void:
	Game.caps = maxi(0, Game.caps + int(vm.num(n)))
	Game.stats_changed.emit()
func msg(t = "", b = null) -> void: Game.msg(vm.to_str(t))

# ---------------------------------------------------------------- quests and flags
func setFlag(f = "", v = true) -> void:
	_refresh_people.call_deferred()
	Game.flags[_s(f)] = v
	Game.check_quests()
func questKnown(id = "") -> bool: return Game.quests.has(_s(id))
func questActive(id = "") -> bool: return Game.quests.has(_s(id)) and not Game.quests[_s(id)].done
func questDone(id = "") -> bool: return Game.quests.has(_s(id)) and Game.quests[_s(id)].done
func qStage(id = "") -> int: return Game.stage(_s(id))
func start(id = "") -> void: Game.start(_s(id))
func advance(id = "") -> void: Game.advance(_s(id))
func complete(id = "") -> void: Game.complete(_s(id))
func karma(n = 0, why = "") -> void: Game.add_karma(int(vm.num(n)), "" if why == null else _s(why))
func finish(k = "") -> void: Game.finish(_s(k))
func coreChoice(k = "") -> void:
	Game.flags["coreChoice"] = _s(k)
	if Game.main and Game.main.has_method("core_set"):
		Game.main.core_set(_s(k))
	Game.banner("COOLANT RESTORED" if k == "repair" else "CORE SHUT DOWN", "The core settles to a steady blue" if k == "repair" else "The green light dies")
	Sfx.play("o_hatch_open")
	Game.check_quests()

# ---------------------------------------------------------------- the world
func kills(t = "") -> int: return int(Game.flags.get("k_" + _s(t), 0))
func killed(id = "") -> bool: return Game.killed.has(_s(id))
func enemyName(t = "") -> String: return str(Game.DB.enemies.get(_s(t), {}).get("n", _s(t)))
func allDead(pre = "", n = 0) -> bool:
	for i in int(vm.num(n)):
		if not Game.killed.has(_s(pre) + str(i)):
			return false
	return true
func campCleared(ci = 0, n = 0) -> bool:
	for i in int(vm.num(n)):
		if not Game.killed.has("cp" + vm.to_str(ci) + "_" + str(i)):
			return false
	return true
func visited(k = "") -> bool: return Game.discovered.has(_s(k))
func makeHostile(id = "") -> void:
	if Game.main:
		Game.main.make_hostile(_s(id))
# build 26: where someone is now (for a quest's marker), or a story point (the saucer's pod, its tracks)
func npcAt(id = ""):
	var s := _s(id)
	if Game.main:
		for n in Game.main.npcs:
			if is_instance_valid(n) and String(n.get("id")) == s:
				return {"x": n.global_position.x, "z": n.global_position.z}
	for d in Game.region.get("npcs", []):
		if String(d.get("id", "")) == s:
			return {"x": float(d.x), "z": float(d.z)}
	return null
func pointAt(id = ""):
	var s := _s(id)
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == s:
			# (build 52) one under the hills, or up a tower, keeps its height for the marker
			if p.has("y") and absf(float(p.y) - Game.height(float(p.x), float(p.z))) > 2.5:
				return {"x": float(p.x), "z": float(p.z), "y": float(p.y)}
			return {"x": float(p.x), "z": float(p.z)}
	return null
# (build 47) a document you found, kept in the Pip-Boy's NOTES (the heading, its text, the day you found it)
func note(id = "", h = "", t = "") -> void:
	var notes: Dictionary = Game.flags.get("notes", {})
	if notes.has(_s(id)):
		return
	notes[_s(id)] = {"h": _s(h), "t": _s(t), "day": int(Game.day), "n": notes.size()}
	Game.flags["notes"] = notes
	Game.last_note_id = _s(id)
	Game.msg("Added to your notes: " + _s(h))

# (build 46) how far the player is from a spot (x, z), in metres
func distTo(x = 0.0, z = 0.0) -> float:
	if Game.player == null:
		return 99999.0
	return Vector2(Game.player.global_position.x - float(vm.num(x)), Game.player.global_position.z - float(vm.num(z))).length()
func nearestPool():
	return Game.main.nearest_pool() if Game.main else null
func nearestFungus():
	return Game.main.nearest_pickup("glow_fungus", "reactor") if Game.main else null
func nextCellSpot():
	return Game.main.nearest_pickup("fusion_cell", "tower") if Game.main else null

# ---------------------------------------------------------------- screens other systems own
func openTrade(id = "") -> void:
	Game.read_flush()
	if Game.main:
		Game.main.queue_trade(_s(id))
func casino(g = "", m = null) -> void:
	Game.read_flush()
	if Game.main:
		Game.main.queue_casino(_s(g), 0 if m == null else int(vm.num(m)))
func event(k = "") -> void:
	Game.flags["ev_" + _s(k)] = true
	if _s(k) == "helped":
		var r: Array = [["stimpak", 1], ["spur_chip", 2], ["ammo_44", 12], ["medal", 1], ["fuel_can", 1]][randi() % 5]
		if Game.DB.items.has(r[0]):
			Game.give(r[0], r[1])
			Game.msg("Received " + Game.iname(r[0]) + (" x" + str(r[1]) if r[1] > 1 else ""))
func sleep(cost = 0) -> void:
	Game.read_flush()
	Game.caps -= int(vm.num(cost))
	if Game.time > 0.25:
		Game.day += 1
	Game.time = 0.27
	Game.hp = Game.hp_max
	Game.msg("You slept until morning. Health restored.")
	Sfx.play("o_levelup", -10.0, 0.8)
	Game.stats_changed.emit()

# companions (main.gd keeps the party)
func recruit(id = "") -> void:
	if Game.main:
		Game.main.recruit(_s(id))
func dismiss(id = "") -> void:
	if Game.main:
		Game.main.dismiss(_s(id))
# build 15: a conversation that ends in a fight (the person turns on you; it isn't murder to defend yourself)
func fight(id = "") -> void:
	Game.read_flush()
	if Game.main:
		Game.main.story_fight(_s(id))
# open a conversation with something that isn't a person (a console, a terminal) from a world point
func talk(id = "") -> void:
	Game.read_flush()
	if Game.main:
		Game.main.call_deferred("start_dialog", null, _s(id))
func heal() -> void:
	Game.hp = Game.hp_max
	Game.stats_changed.emit()
func addXp(n = 0) -> void: Game.add_xp(int(vm.num(n)))
func approve(id = "", n = 0, why = "") -> void: Game.approve(_s(id), int(vm.num(n)), "" if why == null else _s(why))
func approval(id = "") -> int: return Game.approval(_s(id))
func loyal(id = "") -> bool: return Game.is_loyal(_s(id))
func makeLoyal(id = "") -> void: Game.make_loyal(_s(id))
# ---------------------------------------------------------------- homes (build 25)
func ownsHome(id = "") -> bool: return Homes.owns(_s(id))
func ownsAnyHome() -> bool: return Homes.owns_any()
func homePrice(id = "") -> int: return int(Homes.quote(_s(id)).get("price", 0))
func homeRefused(id = "") -> bool: return bool(Homes.quote(_s(id)).get("refused", false))
func homeQuote(id = "") -> String:
	var q := Homes.quote(_s(id))
	if q.refused:
		return String(q.why)
	var bits: Array = []
	for p in q.parts:
		bits.append("%s %s%d%%" % [String(p[0]), "-" if float(p[1]) > 0 else "+", int(round(absf(float(p[1])) * 100.0))])
	return "%d chits (asking %d%s)" % [int(q.price), int(q.base), ("; " + ", ".join(bits)) if not bits.is_empty() else ""]
func buyHome(id = "") -> bool: return Homes.buy(_s(id))
func homeFurnished() -> int: return Homes.furnished_count()
func homeResidents() -> int: return Homes.residents().size()
func homeUpgrades() -> int:
	var n := 0
	for id in Homes.S().owned:
		n += (Homes.H(String(id)).get("up", {}) as Dictionary).size()
	return n
func inParty(id = "") -> bool:
	return Game.main != null and Game.main.party_state(_s(id)) != null
func partyState(id = ""):
	return Game.main.party_state(_s(id)) if Game.main else null
func partyCmd(id = "", st = "") -> void:
	if Game.main:
		Game.main.party_cmd(_s(id), _s(st))


class PProxy:
	func js_get(k: String):
		match k:
			"karma": return Game.karma
			"caps": return Game.caps
			"stats": return Game.stats
			"level": return Game.level
			"hp": return Game.hp
			"maxHp": return Game.hp_max
			"name": return Game.player_name
			"inv": return Game.inv
			"day": return Game.day
			"rad": return 0
			"perks": return Game.perks
			"x": return Game.player.global_position.x if Game.player else 0.0
			"z": return Game.player.global_position.z if Game.player else 0.0
		return null
	func js_set(k: String, v) -> void:
		match k:
			"karma": Game.karma = clampi(int(v), -100, 100)
			"caps": Game.caps = maxi(0, int(v))
			"hp": Game.hp = clampf(float(v), 0.0, Game.hp_max)
		Game.stats_changed.emit()

# the original's named sounds, mapped onto the recordings this build ships
class SfxProxy:
	const MAP := {"pick": ["k_cloth1", -4.0], "ui": ["k_click", -8.0], "empty": ["k_metal_click", -6.0], "craft": ["k_metal_latch", -2.0],
		"heal": ["o_coin", -10.0], "page": ["k_page", -4.0], "unlock": ["o_unlock", -2.0], "door": ["k_door_open", -2.0],
		"bark": ["o_bark1", -2.0], "drink": ["o_splash", -6.0], "lever": ["k_switch", -4.0], "quest": ["o_quest", 0.0],
		"karmaUp": ["o_karmaup", -4.0], "karmaDown": ["o_karmadown", -4.0], "type": ["x_computer0", -14.0], "termOpen": ["o_typing", -10.0]}
	func js_get(k: String):
		return func(a = null, b = null): js_call(k, [])
	func js_call(name: String, _args: Array):
		var m = MAP.get(name)
		if m:
			Sfx.play(m[0], m[1])
		return null

class MathObj:
	func js_get(k: String):
		match k:
			"PI": return PI
		return null
	func js_call(name: String, a: Array):
		var n := a.map(func(x): return float(x) if x is float or x is int else 0.0)
		match name:
			"min":
				var r := INF
				for x in n: r = minf(r, x)
				return r
			"max":
				var r := -INF
				for x in n: r = maxf(r, x)
				return r
			"floor": return floorf(n[0])
			"ceil": return ceilf(n[0])
			"round": return roundf(n[0])
			"abs": return absf(n[0])
			"random": return randf()
			"hypot": return sqrt(n[0] * n[0] + n[1] * n[1])
			"sqrt": return sqrt(n[0])
		return null

class ObjectObj:
	func js_call(name: String, a: Array):
		var o = a[0] if a.size() else {}
		if not (o is Dictionary):
			return []
		match name:
			"keys": return o.keys()
			"values": return o.values()
			"entries": return o.keys().map(func(k): return [k, o[k]])
			"assign":
				for i in range(1, a.size()):
					if a[i] is Dictionary: o.merge(a[i], true)
				return o
		return null

class KhmProxy:
	func js_get(_k: String):
		return null
	func js_call(name: String, _a: Array):
		if name == "pulse" and Game.main and Game.main.khole:
			Game.main.khole.pulse()
		return null

class Nop:
	func js_get(_k: String):
		return null
	func js_call(_name: String, _a: Array):
		return null

# people who come and go on a flag (build 15's story: a rescued driver moves to town, a gang packs up and leaves)
func _refresh_people() -> void:
	if Game.main and Game.main.has_method("refresh_people"):
		Game.main.refresh_people()

# build 38: up and down the Spire's stairs (to a story point's spot, height and all)
func moveTo(id = "") -> void:
	var s := _s(id)
	if Game.main == null or Game.main.player == null:
		return
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == s:
			var pl = Game.main.player
			pl.global_position = Vector3(float(p.x), float(p.get("y", Game.height(float(p.x), float(p.z)))) + 0.1, float(p.z))
			pl.velocity = Vector3.ZERO
			Sfx.play("k_cloth1", -8.0)
			return
# (build 52) a Vox or a note handed over (a dying man's recorder, a letter given you): kept and played or read
func voxGive(id = "") -> void:
	if VoxLog.inst:
		VoxLog.inst.give("vox", _s(id))
func noteGive(id = "") -> void:
	if VoxLog.inst:
		VoxLog.inst.give("note", _s(id))
func voxHeard(id = "") -> bool: return Game.flags.has("vox_" + _s(id))
func noteRead(id = "") -> bool: return Game.flags.has("note_" + _s(id))
# (build 52) the Visitor, beaten down and begging: let it be (it's a person again, where it knelt), or carry on
func spareVisitor() -> void:
	if Game.main == null:
		return
	for e in Game.main.enemies.duplicate():
		if is_instance_valid(e) and e.get("npc") != null and is_instance_valid(e.npc) and String(e.npc.id) == "visitor" and not e.dead:
			Game.main._calm(e)
	Game.flags.erase("visitor_end")
	Game.flags["visitor_spared"] = 1
	Game.flags["met_visitor"] = 1
	Game.check_quests()
func fightOn(id = "") -> void:
	if Game.main == null:
		return
	for e in Game.main.enemies:
		if is_instance_valid(e) and e.get("npc") != null and is_instance_valid(e.npc) and String(e.npc.id) == _s(id) and not e.dead:
			e.hostile = true
			e.state = "chase"
# (build 51) through a door into another place, the screen dark between (see Main.passage_to)
func passTo(id = "", head = "", label = "") -> void:
	Game.read_flush()
	if Game.main:
		Game.main.call_deferred("passage_to", _s(id), _s(head), _s(label))
# (build 62) a card to read: the title, the words, and buttons under them ([label, function] each, the function given G)
# besides PUT IT DOWN; it opens over the game like a note does
func readCard(title = "", text = "", acts = null) -> void:
	if VoxLog.inst == null:
		Game.read_flush()
		Game.msg(_s(text))
		return
	var list: Array = []
	if acts is Array:
		for a in acts:
			if a is Array and a.size() >= 2:
				list.append([_s(a[0]), a[1]])
	VoxLog.inst.show_card(_s(title), _s(text), list)
# (build 62) a thing standing in the world that you've just taken (a frame off a nightstand): gone from where it stood
func takeProp(id = "") -> void:
	if Game.main:
		var n = Game.main.get_node_or_null("Prop_" + _s(id))
		if n:
			n.queue_free()
# (build 65) Halcyon's dialogue (story52) calls G.checkQuests(); only the bare checkQuests() was defined, so each of
# those choices logged "no method checkQuests"
func checkQuests() -> void:
	Game.check_quests()
# (build 51) the Spire's elevator panel: a centred menu of its stops, called from the stop `at` (lift_at's numbers)
func liftMenu(at = 0) -> void:
	Game.read_flush()
	if Game.main and Game.main.hud:
		Game.flags["lift_at"] = int(at)
		Game.main.hud.lift_menu.call_deferred("open", int(at))
# (build 44) the Spire's elevator: a short dark ride to the door of the same name on another level
func lift(id = "", label = "") -> void:
	Game.read_flush()
	if Game.main:
		Game.main.call_deferred("lift_to", _s(id), "" if label == null else _s(label))
# build 38: a go on one of the Pixel Pit's cabinets: a chit in, and now and then a handful back
func playArcade(cost = 2) -> void:
	var c := int(cost)
	if Game.caps < c:
		Game.msg("You need %d chits for a game." % c)
		return
	Game.caps -= c
	var r := randf()
	if r < 0.12:
		Game.caps += c * 6
		Game.msg("HIGH SCORE! The cabinet rattles and pays out %d chits. Neon claps, slowly." % (c * 6))
	elif r < 0.4:
		Game.caps += c * 2
		Game.msg("Not bad. The machine spits back %d chits." % (c * 2))
	else:
		Game.msg(["GAME OVER. The meteors win again.", "GAME OVER. A pixel ghost eats you.", "GAME OVER. You were so close. You weren't."][randi() % 3])
	Sfx.play("k_click", -6.0)
	Game.stats_changed.emit()

# (build 52) Halcyon: into the dream through pod thirteen, and out of it again
func enterDream() -> void:
	Game.read_flush()
	if Game.main:
		Game.main.call_deferred("enter_dream")
func wakeUp(how = "") -> void:
	Game.read_flush()
	if Game.main:
		Game.main.call_deferred("wake_up", _s(how))
# (build 52) the dream's clocks stop and the city turns on you
func dreamStuck() -> void:
	Game.flags["dream_stuck"] = 1
	if Dream.inst and is_instance_valid(Dream.inst):
		Dream.inst.call_deferred("set_stuck")
	Game.check_quests()
# (build 107) noon, at last, and the Constance goes out on it
func noonSail() -> void:
	Game.read_flush()
	Game.flags["dream_escaped"] = "addie"
	if Dream.inst and is_instance_valid(Dream.inst):
		Dream.inst.call_deferred("noon_sail")
	Game.check_quests()
# (build 52) after dark (the Seekers come at night)
func isNight() -> bool:
	return Game.time < 0.22 or Game.time > 0.8
