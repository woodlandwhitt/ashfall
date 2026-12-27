# Global game state: the world data exported from the three.js build, the player's stats and inventory, flags, and
# the quest system. Quests, dialogue, vendors, recipes and the world's quest objects are data (data/logic.json, made
# by tools/logic.mjs from the original game) run by JsVM through the GApi game interface; data/world.json holds the
# world's containers, terminals, benches, spawns and pickups.
extends Node

signal message(text: String)
signal quest_changed
signal stats_changed

var region: Dictionary = {}
var hm := PackedFloat32Array()
var hw := 0
var hd := 0
var x0 := 0.0
var z0 := 0.0

var inv: Dictionary = {"vault_suit": 1, "pipe_pistol": 1, "ammo_9": 36, "stimpak": 2}
var flags: Dictionary = {}
var quests: Dictionary = {}   # id -> {"stage": int, "done": bool}
var kills: Dictionary = {}    # enemy type -> count
var killed: Dictionary = {}   # enemy id -> true (quests ask for named enemies: the Glow Brute, a camp's raiders)
var shops: Dictionary = {}    # vendor id -> {day, caps, stock, back, deal}
var upgrades: Dictionary = {} # weapon or armor id -> workbench upgrade level (0..3)
var opened: Dictionary = {}   # container id -> remaining items ([] when emptied); unlocked locks
var stolen: Dictionary = {}   # (build 37) item id -> how many of what you carry were taken from someone

# how many of what you carry of this are stolen goods (never more than you have)
func stolen_n(id: String) -> int:
	return mini(int(stolen.get(id, 0)), count(id))
var drops: Dictionary = {}    # build 26: what you dropped, lying where you left it: id -> {area, item, qty, x, y, z}
var homes: Dictionary = {}    # build 25: the houses you own, their upgrades, furnishings and residents, and the stash
var works: Dictionary = {}    # build 61: Dustwell Works, the settlement you build (Works)
var day := 1
var player_name := "Wanderer"
var rad := 0.0               # radiation 0..100: eats into max health; at 100 it eats health
var time := 0.32              # time of day, 0 = midnight, 0.5 = noon (a day is 1000 s)
var buffs: Dictionary = {}    # id -> {amt, t}: Lead Tabs, Numb, Rotgut, Lucky Sour, Prickly Pop
var drugs: Dictionary = {}    # chem -> {age, crash, applied}
var addict: Dictionary = {}   # chems you're hooked on
var area := "world"           # "world" = the valley, "vault" = Haven 12 (an interior with its own data folder)
var pending_new := false      # a new game: main plays the opening in Haven 12
var booted := false           # the title screen has been seen this session
var test_log: Array = []      # --newgame test: results carried across scene reloads
var hp := 100.0
var caps := 25
var xp := 0
var level := 1
var points := 0               # unspent stat points
var perk_pts := 0             # unspent perks (one every second level)
var ap := 100.0               # action points for FOCUS targeting
# S.P.E.C.I.A.L.: Strength (might), Perception (aim), Endurance, Charisma (charm), Intelligence (intellect), Agility, Luck
const SPECIAL := ["might", "aim", "endurance", "charm", "intellect", "agility", "luck"]
var stats := {"might": 5, "aim": 5, "endurance": 5, "charm": 5, "intellect": 5, "agility": 5, "luck": 5}
var perks: Dictionary = {}
var karma := 0
var weapon := "pipe_pistol"
var nade := ""                 # the readied throwable (thrown first)
var chem := ""                 # the readied chem or medicine, on its own quick button
var armor := "vault_suit"
var magd := {"pipe_pistol": 8}  # rounds loaded, per weapon
var magt := {}                     # which round is loaded, per weapon (build 17 ammo types)
var ammo_sel := {}                 # calibre -> the variant you chose to load
var discovered: Dictionary = {}
var dead: Dictionary = {}     # enemy spawn index -> true (they stay dead)
var looted: Dictionary = {}
var player: Node3D
var main: Node3D
var nav_ready := false
var touch_move := Vector2.ZERO
var touch_fly := 0.0          # up (+1) or down (-1) while flying, from the touch buttons
var paused := false
var DB: Dictionary = {}       # items, enemies, loot, perks, stats, places, vendors, gun fits (data/game.json)
var L: Dictionary = {}        # quests, dialogue, quest objects, vendors, recipes, endings (data/logic.json)
var W: Dictionary = {}        # spawns, containers, pickups, terminals, benches, points (data/world.json)
var vm: JsVM
var G: GApi
var _checking := false

# the slice's own quest items, on top of the original game's 134
const EXTRA_ITEMS := {
	"sample_well": {"n": "Well Water Sample", "t": "quest", "w": 0.5, "v": 0, "desc": "A flask of Dustwell's well water. Faintly green."},
	"sample_glow": {"n": "Glowing Water Sample", "t": "quest", "w": 0.5, "v": 0, "desc": "A flask from an irradiated pool. It glows in the dark."},
	# build 26: what an Umbral leaves when it comes apart
	"shade_ash": {"n": "Umbral Ash", "t": "junk", "w": 0.1, "v": 45, "desc": "A pinch of black ash in a twist of cloth, from something that only walks in an eclipse. It is cold, and stays cold. Collectors pay well and ask nothing."},
}

# chems and medicine can be readied onto the CHEM button (stims, chems, Rad Flush): one tap in a fight
func can_ready(id: String) -> bool:
	var it := item(id)
	return String(it.get("t", "")) == "aid" and not it.get("throw", false) and (L.get("consts", {}).get("DRUGS", {}).has(id) or it.has("buff") or float(it.get("heal", 0)) >= 30.0 or id in ["radaway", "rad_tabs", "stimpak", "super_stim"])

func use_chem() -> void:
	if chem != "" and count(chem) <= 0:
		chem = ""
	if chem == "":
		msg("No chem readied. Ready one from the Pip-Boy (INV > AID).")
		return
	var id := chem
	use_item(id)
	if count(id) <= 0:
		msg(iname(id) + ": that was the last one.")
		chem = ""

var hp_max: float:
	get:
		return float(maxi(20, 60 + int(stats.endurance) * 8 + level * 6 - floori(rad * 0.4)))

var ap_max: float:
	get:
		return 60.0 + int(stats.agility) * 6.0 + (30.0 if perks.has("focus_training") else 0.0)

var mag: int:
	get:
		return int(magd.get(weapon, 0))
	set(v):
		magd[weapon] = v

var mag_size: int:
	get:
		return int(item(weapon).get("mag", 0))

var reserve: int:
	get:
		var a = ammo_id()
		return count(a) if a != "" else 0
	set(v):
		var a = ammo_id()
		if a != "":
			if v <= 0:
				inv.erase(a)
			else:
				inv[a] = v

# the round the equipped gun will load next: the type you picked, or whatever of its calibre you still carry
func ammo_id(w = null) -> String:
	if w == null:
		w = weapon
	var b = item(w).get("ammo")
	if b == null or String(b) == "":
		return ""
	var sel := String(ammo_sel.get(String(b), String(b)))
	if count(sel) > 0:
		return sel
	for v in Ammo.variants(String(b)):
		if count(v) > 0:
			return v
	return sel

# the round in the gun now
func loaded_ammo() -> String:
	return String(magt.get(weapon, item(weapon).get("ammo", "")))

# step to the next ammo type you carry for this gun; the player then reloads with it
func cycle_ammo() -> String:
	var b = item(weapon).get("ammo")
	if b == null:
		return ""
	var V := Ammo.variants(String(b))
	var cur := V.find(String(ammo_sel.get(String(b), loaded_ammo())))
	for i in range(1, V.size() + 1):
		var v: String = V[(cur + i) % V.size()]
		if count(v) > 0 or v == loaded_ammo():
			ammo_sel[String(b)] = v
			return v
	return ""

# bare hands when nothing is equipped (a new resident leaves their quarters unarmed)
const FISTS := {"n": "Fists", "t": "weapon", "kind": "melee", "dmg": 5, "range": 2.2, "rof": 0.5, "w": 0, "v": 0}

func item(id) -> Dictionary:
	if id == null or String(id) == "":
		return FISTS
	if mods.has(id):
		return _modded(String(id))
	return DB.items.get(id, {})

# ---------------------------------------------------------------- the gunsmith (build 14)
# mods fitted to each gun: {weapon id: {slot: mod id}}. A modded gun's numbers are its own numbers times each mod's.
var mods: Dictionary = {}
var _mod_cache := {}
func _modded(id: String) -> Dictionary:
	if _mod_cache.has(id):
		return _mod_cache[id]
	var it: Dictionary = DB.items.get(id, {}).duplicate(true)
	var M: Dictionary = ARSENAL.get("mods", {})
	for slot in mods[id]:
		var md: Dictionary = M.get(String(mods[id][slot]), {})
		var fx: Dictionary = md.get("fx", {})
		for k in fx:
			match k:
				"dmg", "rof", "range", "spread":
					it[k] = float(it.get(k, {"dmg": 8, "rof": 0.3, "range": 100, "spread": 0.02}[k])) * float(fx[k])
				"mag":
					if it.has("mag"):
						it.mag = maxi(1, roundi(float(it.mag) * float(fx[k])))
				"reload":
					it["reload_k"] = float(it.get("reload_k", 1.0)) * float(fx[k])
				"quiet":
					it["quiet"] = true
	_mod_cache[id] = it
	return it

func fit_mod(id: String, mod: String) -> void:
	var md: Dictionary = ARSENAL.get("mods", {}).get(mod, {})
	if md.is_empty():
		return
	if not mods.has(id):
		mods[id] = {}
	mods[id][String(md.slot)] = mod
	_mod_cache.erase(id)
	if magd.has(id):
		magd[id] = mini(int(magd[id]), int(item(id).get("mag", 0)))

func strip_mod(id: String, slot: String) -> void:
	if mods.has(id):
		mods[id].erase(slot)
		if mods[id].is_empty():
			mods.erase(id)
		_mod_cache.erase(id)
		if magd.has(id):
			magd[id] = mini(int(magd[id]), int(item(id).get("mag", 0)))

func iname(id) -> String:
	var up := int(upgrades.get(id, 0)) if id != null else 0
	return String(item(id).get("n", str(id))) + (" +" + str(up) if up > 0 else "")

func count(id) -> int:
	return int(inv.get(id, 0))

func xp_need() -> int:
	return 60 + level * 70

func carry_max() -> float:
	return 99999.0 if dev.get("carry", false) else 90.0 + int(stats.might) * 12.0 + (50.0 if perks.has("strong_back") else 0.0) + float(item(armor).get("carry", 0.0))

func carry_now() -> float:
	var w := 0.0
	for k in inv:
		w += float(item(k).get("w", 0.0)) * int(inv[k])
	return w

func equip(id: String) -> void:
	var it := item(id)
	if it.is_empty() or not has(id):
		return
	if it.t == "weapon":
		weapon = id
		if it.has("mag") and not magd.has(id):
			magd[id] = 0
		if player:
			player.weapon_changed()
		msg("Equipped " + iname(id))
	elif it.t == "armor":
		_armor_bonus(armor, -1)
		armor = id
		_armor_bonus(id, 1)
		msg("Wearing " + iname(id))
	stats_changed.emit()

# take off what you're wearing, or put the gun away (bare hands)
func unequip(id: String) -> void:
	if id == weapon:
		weapon = ""
		if player:
			player.weapon_changed()
		msg("Bare hands")
	elif id == armor:
		_armor_bonus(armor, -1)
		armor = ""
		msg("Took off " + iname(id))
	stats_changed.emit()

func _armor_bonus(id, sgn: int) -> void:
	var b: Dictionary = item(id).get("bonus", {})
	for k in b:
		stats[k] = clampi(int(stats[k]) + int(b[k]) * sgn, 1, 12)

# eat, drink, inject: the aid items' effects from the original
func use_item(id: String) -> void:
	var it := item(id)
	if it.is_empty() or not has(id):
		return
	# (build 52) a paper you carry: read it again
	if it.has("note"):
		if VoxLog.inst:
			VoxLog.inst.read(String(it.note))
		return
	match String(it.t):
		"weapon", "armor":
			equip(id)
			return
		"aid":
			if it.get("throw"):
				nade = id
				msg(iname(id) + " readied. Tap NADE (or G) to throw.")
				Sfx.play("k_click", -6.0)
				return
			if id == "clean_slate":
				take(id)
				addict.clear()
				msg("Clean Slate. The cravings let go of you.")
				Sfx.play("o_coin", -12.0, 1.6)
				stats_changed.emit()
				return
			if it.get("drug"):
				take(id)
				take_drug(String(it.drug))
				stats_changed.emit()
				return
			take(id)
			var heal := float(it.get("heal", 0))
			if heal > 0:
				hp = minf(hp_max, hp + heal * (1.25 if perks.has("iron_gut") else 1.0) * (1.2 if perks.has("fast_metabolism") else 1.0) * (1.0 + (int(stats.get("intellect", 5)) - 5) * 0.04))
			if it.get("rad") and not perks.has("iron_gut"):
				add_rad(float(it.rad) * (1.0 - (int(stats.endurance) - 5) * 0.04), false)
			if it.get("radx"):
				rad = maxf(0.0, rad - float(it.radx))
				msg("Radiation flushed (" + str(int(rad)) + " left)")
			if it.get("buff"):
				buffs[String(it.buff.k)] = {"amt": float(it.buff.amt), "t": float(it.buff.t), "n": String(it.get("n", ""))}
			msg("Used " + iname(id) + (" (+" + str(int(heal)) + " HP)" if heal > 0 else ""))
			Sfx.play("o_coin", -12.0, 1.6)
	stats_changed.emit()

# ---------------------------------------------------------------- radiation, buffs, chems (drugs.js)
func rad_mul() -> float:
	var m := (1.0 - (int(stats.endurance) - 5) * 0.05) * (0.5 if perks.has("rad_shield") else 1.0)
	if buffs.has("rad"):
		m *= float(buffs.rad.amt)
	var a := item(armor) if armor != "" else {}
	if a.get("rr"):
		m *= 1.0 - float(a.rr)
	return maxf(0.05, m)

func add_rad(n: float, scaled := true) -> void:
	if dev.god and n > 0.0:
		return
	var before := int(rad / 25.0)
	rad = minf(100.0, rad + n * (rad_mul() if scaled else 1.0))
	if int(rad / 25.0) > before:
		msg(["", "Radiation sickness: mild. Max health reduced.", "Radiation sickness: severe. Find Rad Flush.", "Radiation sickness: critical!", "Lethal radiation!"][int(rad / 25.0)])
	if hp > hp_max:
		hp = hp_max

func buff(k: String, def := 1.0) -> float:
	return float(buffs[k].amt) if buffs.has(k) else def

func take_drug(k: String) -> void:
	var D: Dictionary = L.consts.DRUGS.get(k, {})
	if D.is_empty():
		return
	# a second dose of ketarad while the first still runs drops you through the floor of the world
	if k == "ketarad" and drugs.has("ketarad") and not drugs.ketarad.get("crash", false) and main and main.has_method("khole_start"):
		if main.khole_start():
			return
	if drugs.has(k):
		drugs[k].age = minf(float(drugs[k].age), float(D.onset))
	else:
		drugs[k] = {"age": 0.0, "crash": false, "applied": {}}
		for st in D.get("stats", {}):
			var b := int(stats.get(st, 5))
			stats[st] = clampi(b + int(D.stats[st]), 1, 14)
			drugs[k].applied[st] = int(stats[st]) - b
	msg("You take the " + String(D.n) + ". " + String(D.lines[randi() % D.lines.size()]))
	if randf() < float(D.get("addict", 0.0)) * (0.5 if perks.has("chem_resistant") else 1.0) and not addict.has(k):
		addict[k] = 1
		msg("You're hooked on " + String(D.n) + ".")
	stats_changed.emit()

func _end_drug(k: String) -> void:
	var d: Dictionary = drugs[k]
	for st in d.get("applied", {}):
		stats[st] = int(stats[st]) - int(d.applied[st])
	drugs.erase(k)

# the combined effect of everything in the bloodstream: speed, ap, reload, dr, regen, rad, spread, melee, the look
func fx() -> Dictionary:
	var f := {"speed": 1.0, "ap": 1.0, "reload": 1.0, "dr": 0.0, "regen": 0.0, "rad": 0.0, "spread": 1.0, "melee": 1.0, "fov": 1.0,
		"sat": 1.0, "con": 1.0, "exposure": 0.0, "tr": 1.0, "tg": 1.0, "tb": 1.0, "warp": 0.0, "heart": 0.0, "night": 0.0, "stealth": 0.0}
	const MUL := ["speed", "ap", "reload", "spread", "melee", "fov", "sat", "con", "tr", "tg", "tb"]
	for k in drugs:
		var d: Dictionary = drugs[k]
		var D: Dictionary = L.consts.DRUGS.get(k, {})
		if D.is_empty():
			continue
		var src: Dictionary = D.crash.fx if d.crash else D.fx
		var a := 0.0
		var age := float(d.age)
		if d.crash:
			a = minf(1.0, minf(age / 4.0, (float(D.crash.dur) - age) / 6.0))
		elif age < float(D.onset):
			a = age / float(D.onset)
		elif age > float(D.dur) - float(D.fade):
			a = maxf(0.0, (float(D.dur) - age) / float(D.fade))
		else:
			a = 1.0
		if a <= 0.0:
			continue
		if D.get("stealth") and not d.crash:
			f.stealth = maxf(f.stealth, float(D.stealth) * a)
		for p in src:
			if not f.has(p):
				continue
			var v := float(src[p])
			if p in MUL:
				f[p] *= 1.0 + (v - 1.0) * a
			else:
				f[p] += v * a
	for k in addict:
		if not drugs.has(k):
			f.speed *= 0.94
			f.spread *= 1.15
			f.sat *= 0.92
			f.ap *= 0.85
	if buffs.has("dr"):
		f.dr += float(buffs.dr.amt)
	if buffs.has("melee"):
		f.melee *= float(buffs.melee.amt)
	if buffs.has("ap"):
		f.ap *= 1.0 + float(buffs.ap.amt)
	return f

# time passing for the body: chems rise and fade, buffs run out, radiation bites, slow healing
func body_tick(dt: float) -> void:
	for k in buffs.keys():
		buffs[k].t = float(buffs[k].t) - dt
		if float(buffs[k].t) <= 0.0:
			var nm := String(buffs[k].get("n", ""))
			buffs.erase(k)
			msg((nm if nm != "" else {"dr": "Numb", "rad": "Lead Tabs", "melee": "Rotgut", "luck": "Lucky Sour", "ap": "Prickly Pop"}.get(k, k)) + " wore off.")
	for k in drugs.keys():
		var d: Dictionary = drugs[k]
		var D: Dictionary = L.consts.DRUGS.get(k, {})
		d.age = float(d.age) + dt
		if d.crash:
			if float(d.age) >= float(D.crash.dur):
				drugs.erase(k)
				msg("The " + String(D.n) + " crash passes.")
		elif float(d.age) >= float(D.dur):
			_end_drug(k)
			msg(String(D.n) + " wore off.")
			if D.has("crash"):
				drugs[k] = {"age": 0.0, "crash": true, "applied": {}}
				msg("You crash.")
	var f := fx()
	if perks.has("rad_child") and rad > 10.0 and hp > 0.0:
		hp = minf(hp_max, hp + rad / 60.0 * dt)
	if f.regen > 0.0 and hp > 0.0:
		hp = minf(hp_max, hp + f.regen * dt)
	if f.rad > 0.0:
		add_rad(f.rad * dt)
	elif f.rad < 0.0:
		rad = maxf(0.0, rad + f.rad * dt)
	if rad >= 100.0:
		hurt(7.5 * dt)

func discover(k: String) -> void:
	if discovered.has(k):
		return
	discovered[k] = true
	var L: Dictionary = DB.locs[k]
	msg("Discovered: " + String(L.name) + "  (+20 XP)")
	add_xp(20)

# ---------------------------------------------------------------- save / load (three slots and an autosave)
func save_game(slot: String) -> bool:
	if player == null:
		return false
	var s := {"v": 1, "time": Time.get_datetime_string_from_system(), "pos": [player.global_position.x, player.global_position.y, player.global_position.z, player.yaw],
		"inv": inv, "flags": flags, "quests": quests, "kills": kills, "hp": hp, "caps": caps, "xp": xp, "level": level, "points": points, "perk_pts": perk_pts, "ap": ap, "name": player_name, "area": area, "rad": rad, "tod": time, "buffs": buffs, "drugs": drugs, "addict": addict,
		"stats": stats, "perks": perks, "karma": karma, "weapon": weapon, "nade": nade, "chem": chem, "armor": armor, "magd": magd, "magt": magt, "ammo_sel": ammo_sel, "discovered": discovered,
		"dead": dead, "looted": looted, "killed": killed, "shops": shops, "upgrades": upgrades, "opened": opened, "day": day, "mods": mods, "homes": homes, "drops": drops, "stolen": stolen, "works": works}
	var f := FileAccess.open("user://save_" + slot + ".json", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(s))
	return true

func save_info(slot: String) -> String:
	var f := FileAccess.open("user://save_" + slot + ".json", FileAccess.READ)
	if f == null:
		return ""
	var s = JSON.parse_string(f.get_as_text())
	if s == null:
		return ""
	return "Level %d, %s" % [int(s.level), String(s.time).replace("T", " ")]

func load_game(slot: String) -> bool:
	var f := FileAccess.open("user://save_" + slot + ".json", FileAccess.READ)
	if f == null:
		return false
	var s = JSON.parse_string(f.get_as_text())
	if s == null:
		return false
	for k in ["inv", "flags", "quests", "kills", "stats", "perks", "magd", "discovered", "dead", "looted"]:
		set(k, s[k])
	mods = s.get("mods", {})
	magt = s.get("magt", {})
	ammo_sel = s.get("ammo_sel", {})
	_mod_cache.clear()
	for k in ["killed", "shops", "upgrades", "opened", "homes", "drops", "stolen", "works"]:
		set(k, s.get(k, {}))
	Homes.normalize()
	Works.normalize()
	day = int(s.get("day", 1))
	for st in SPECIAL:
		if not stats.has(st):
			stats[st] = 5
	for q in quests:
		quests[q].stage = int(quests[q].stage)
	_vm_state()
	for k in ["hp", "caps", "xp", "level", "points", "karma", "weapon", "nade", "armor"]:
		set(k, s[k])
	for k in ["caps", "xp", "level", "points", "karma"]:
		set(k, int(get(k)))
	perk_pts = int(s.get("perk_pts", 0))
	chem = String(s.get("chem", ""))
	rad = float(s.get("rad", 0.0))
	time = float(s.get("tod", 0.32))
	buffs = s.get("buffs", {})
	drugs = s.get("drugs", {})
	addict = s.get("addict", {})
	if String(s.get("area", "world")) != area:
		load_area(String(s.get("area", "world")))
	ap = float(s.get("ap", ap_max))
	player_name = String(s.get("name", "Wanderer"))
	pending_pos = s.pos
	just_loaded = true
	main.restart_keep()
	return true

var pending_pos = null
var just_loaded := false        # (build 43) the scene being built is a save being loaded
var CELLS: Array = []
# developer switches (the DEV menu and console)
var dev := {"god": false, "noclip": false, "ammo": false, "ap": false, "onehit": false, "invis": false, "noai": false, "speed": 1.0,
	"dayrate": 1.0, "perf": false, "timescale": 1.0, "carry": false, "locks": false, "checks": false, "nodetect": false, "hud": true}        # building interiors: room origin and size, sign, street door

# a new resident of Haven 12: the name and aptitudes from the registration screen, waking in their quarters
func new_game(nm: String, st: Dictionary, pts: int) -> void:
	reset()
	player_name = nm if nm != "" else "Wanderer"
	stats = st.duplicate()
	points = pts
	inv = {"vault_suit": 1}
	weapon = ""
	magd = {"pipe_pistol": 8}
	hp = hp_max
	ap = ap_max
	load_area("vault")
	var sp: Array = L.consts.VSPOT.start
	var x := float(L.consts.VAULT_O.x) + float(sp[0])
	var z := float(L.consts.VAULT_O.z) + float(sp[1])
	pending_pos = [x, height(x, z), z, -PI / 2]
	pending_new = true
	main.restart_keep()

# through Haven 12's great door, in either direction
func travel_area(a: String, x: float, z: float, yaw: float, y = null) -> void:
	save_game("auto")
	LoadScreen.it().begin({"vault": "Into Haven 12", "world": "Out into the valley", "cells": "Going inside", "khole": "Down the Hole", "dream": "Going under"}.get(a, "Loading"))
	load_area(a)
	pending_pos = [x, height(x, z), z, yaw] if y == null else [x, float(y), z, yaw, true]
	main.restart_keep()

func reset() -> void:
	if area != "world":
		load_area("world")
	player_name = "Wanderer"
	inv = {"vault_suit": 1, "pipe_pistol": 1, "ammo_9": 36, "stimpak": 2}
	for k in ["flags", "quests", "kills", "perks", "discovered", "dead", "looted", "killed", "shops", "upgrades", "opened", "mods", "homes", "drops", "stolen", "works"]:
		set(k, {})
	_mod_cache.clear()
	day = 1
	_vm_state()
	stats = {"might": 5, "aim": 5, "endurance": 5, "charm": 5, "intellect": 5, "agility": 5, "luck": 5}
	caps = 25
	xp = 0
	level = 1
	points = 0
	perk_pts = 0
	rad = 0.0
	time = 0.32
	buffs = {}
	drugs = {}
	addict = {}
	karma = 0
	weapon = "pipe_pistol"
	nade = ""
	chem = ""
	armor = "vault_suit"
	magd = {"pipe_pistol": 8}
	magt = {}
	ammo_sel = {}
	hp = hp_max
	ap = ap_max
	nav_ready = false
	paused = false

# a number as you'd write it: 7, not 7.0 (what's read from the game's files comes back with a point in it)
static func num(v) -> String:
	var f := float(v)
	return str(int(roundf(f))) if absf(f - roundf(f)) < 0.005 else (("%.2f" % f).rstrip("0"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIFont.apply()
	get_tree().node_added.connect(_bind_skin)
	var gf := FileAccess.open("res://data/game.json", FileAccess.READ)
	DB = JSON.parse_string(gf.get_as_text())
	for k in EXTRA_ITEMS:
		if not DB.items.has(k):
			DB.items[k] = EXTRA_ITEMS[k]
	# the seventh letter, and every stat named for its letter
	DB.statinfo = {"might": ["STRENGTH", "Melee damage, carry weight, intimidation"], "aim": ["PERCEPTION", "Firearm damage, FOCUS accuracy, spotting trouble"],
		"endurance": ["ENDURANCE", "Health and radiation resistance"], "charm": ["CHARISMA", "Better prices and new things to say"],
		"intellect": ["INTELLIGENCE", "Experience gained, healing from medicine, and clever things to say"],
		"agility": ["AGILITY", "Move speed, reload speed, Action Points"], "luck": ["LUCK", "Critical hit chance, the tables at the Spur"]}
	L = _json("res://data/logic.json")
	_merge_story()
	# Register both routes before a save can restore its active objective.
	L.quests["cold_chain"] = {"t": "Cold Chain", "desc": "The clinic prepaid for the last two cold packs on the north road. A runner will meet me in Dustwell.",
		"stages": [{"txt": "Bring the sealed case into Dustwell for the clinic runner.", "at": "dustwell"}],
		"nofail": true, "reward": {"caps": 90, "xp": 55}, "karma": 2}
	L.quests["cold_chain_row"] = {"t": "The Long Way Home", "desc": "The children at Tin Row have been waiting three nights. The patched cooler will hold until I reach them.",
		"stages": [{"txt": "Carry the repaired cooler into Tin Row for the night nurse.", "at": "tinrow"}],
		"nofail": true, "reward": {"items": [["super_stim", 1], ["radaway", 2]], "xp": 95}, "karma": 5}
	_merge_arsenal()
	Ammo.merge(self)
	CELLS = _json("res://data/cells.json")
	vm = JsVM.new()
	G = GApi.install(vm, L)
	DIALOGUE = L.get("dialogue", {})
	load_area("world")

func height(x: float, z: float) -> float:
	var fx := clampf(x - x0, 0.0, hw - 1.001)
	var fz := clampf(z - z0, 0.0, hd - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var a := iz * hw + ix
	return lerpf(lerpf(hm[a], hm[a + 1], tx), lerpf(hm[a + hw], hm[a + hw + 1], tx), tz)

# ---------------------------------------------------------------- inventory, quests
# (build 98) quitting while the way-finding mesh of a town is still being worked out on a worker thread hung the
# engine's own shutdown for good (it waits for the work after it has stopped the workers). A quit now waits for any
# such work to finish first, four seconds at most.
static var nav_inflight := 0
# (build 101) as the game closes: the people's, the creatures' and the furniture kit's spare parts, kept outside the scene to copy from,
# were still there when the engine had shut its renderer down, and letting go of them then could bring it down with them
func _exit_tree() -> void:
	for T in Humanoid._tpls.values():
		for mi in (T.parts as Dictionary).values():
			(mi as Node).free()
		(T.bare as Node).free()
	Humanoid._tpls.clear()
	for b in Beast._cache.values():
		if is_instance_valid(b):
			(b as Node).free()
	Beast._cache.clear()
	if is_instance_valid(Furniture.kit):
		Furniture.kit.free()
	Furniture.kit = null
	if OS.get_cmdline_user_args().has("--orphans"):
		Node.print_orphan_nodes()

# (build 103) working out a way across a town takes the engine up to a few milliseconds: one character a physics step
# gets a new one, the rest keep to the way they have until their turn (it used to be everyone at once, when a fight broke)
var _path_step := -1
func path_turn() -> bool:
	var f := Engine.get_physics_frames()
	if f == _path_step:
		return false
	_path_step = f
	return true

func safe_quit() -> void:
	var t0 := Time.get_ticks_msec()
	while nav_inflight > 0 and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
	get_tree().quit()

var msg_hook = null     # (build 87, tests) sees every message as it's posted
func msg(t: String) -> void:
	if msg_hook is Callable:
		(msg_hook as Callable).call(t)
	# (build 47) the words that came with a quest item you just picked up go into your notes with it
	if not _note_pend.is_empty() and int(_note_pend.f) == Engine.get_process_frames() and not t.begins_with("Added to your notes"):
		var notes: Dictionary = flags.get("notes", {})
		if notes.has(_note_pend.id):
			notes[_note_pend.id]["t"] = t + "\n\n" + String(notes[_note_pend.id]["t"])
		_note_pend = {}
	# (build 62) while you read something (WorldObjects.point_use), its words are kept for the reading card
	if read_cap != null:
		(read_cap as Array).append(t)
		return
	message.emit(t)

# (build 62: "let's have a context menu pop up for items like these and still have them added to notes") a point
# you read or look at gathers what it says here instead of in the corner, and it opens on its own card
var read_cap = null
var last_note_id := ""
# something else opened instead (a conversation, a door, a menu): what was said so far goes out as before
func read_flush() -> void:
	if read_cap == null:
		return
	var c: Array = read_cap
	read_cap = null
	for t in c:
		message.emit(String(t))

# (build 47: "for quest markers ... the safe, not just the marker, or whatever item is needed, and add it to notes or
# a quest item") every quest item you're handed is written into the Pip-Boy's notes too, under Found: what it is, and
# what you read or saw when you found it, so the clue's still there after the pop-up has gone
var _note_pend := {}

# (build 48: Godot 4.8's allocation-free ray queries) the line-of-sight checks every enemy and guard makes several
# times a second used to build a query object and get back a fresh dictionary each time: now one query and one result
# are reused, and the answer is a bool. ray_hit() keeps what it hit in ray_res for a caller that wants it.
var _rq := PhysicsRayQueryParameters3D.new()
var ray_res := PhysicsIntersectRayResult3D.new()
func ray_hit(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, mask := 1, exclude: Array[RID] = []) -> bool:
	_rq.from = a
	_rq.to = b
	_rq.collision_mask = mask
	_rq.exclude = exclude
	return space.intersect_ray_into(_rq, ray_res)
func give(item: String, n: int = 1) -> void:
	inv[item] = int(inv.get(item, 0)) + n
	stats_changed.emit()
	var it: Dictionary = DB.get("items", {}).get(item, {})
	if String(it.get("t", "")) == "quest" and String(it.get("desc", "")) != "":
		var notes: Dictionary = flags.get("notes", {})
		if not notes.has(item):
			notes[item] = {"h": String(it.get("n", item)), "t": String(it.desc), "day": int(day), "n": notes.size()}
			flags["notes"] = notes
			_note_pend = {"id": item, "f": Engine.get_process_frames()}
			(func(): message.emit("Added to your notes: " + String(it.get("n", item)))).call_deferred()

func has(item: String, n: int = 1) -> bool:
	return int(inv.get(item, 0)) >= n

func take(item: String, n: int = 1) -> void:
	inv[item] = maxi(0, int(inv.get(item, 0)) - n)
	if inv[item] == 0:
		inv.erase(item)
	# (whatever goes, the stolen ones go first: sold on, used up, dropped)
	if stolen.has(item):
		stolen[item] = int(stolen[item]) - n
		if int(stolen[item]) <= 0 or not inv.has(item):
			stolen.erase(item)
	stats_changed.emit()

func dir() -> String:
	return "res://data/" if area == "world" else "res://data/" + area + "/"

func interior() -> bool:
	return area != "world"

func cell_name(i: int) -> String:
	if i < 0 or i >= CELLS.size():
		return "the building"
	var sg := String(CELLS[i].get("sign", ""))
	if sg == "":
		return "the building"
	var w := []
	for part in sg.to_lower().split(" "):
		w.append(part.substr(0, 1).to_upper() + part.substr(1))
	return " ".join(w)

# build 34: pieces of the old maps taken out, drawn and solid (world-space boxes per area). The vault's security office
# had a run of cell bars standing loose in the middle of the floor, in front of the guard
var ERASE := {
	"vault": [AABB(Vector3(-8.8, -60.02, 610.5), Vector3(3.6, 3.0, 1.0))],
}
# (build 41: "remove the bar in between the doors") the old export left a post standing in the middle of every
# doorway off the vault's corridor, where its two door slabs had met; the sliding doors are ours now, so it goes
var _vault_erased := false
func _vault_doorways() -> void:
	if _vault_erased:
		return
	_vault_erased = true
	var VO: Dictionary = L.consts.VAULT_O
	var O := Vector3(float(VO.x), -60.0, float(VO.z))
	for d in VaultDress.DOORWAYS:
		var sx := signf(float(d[0]))
		ERASE["vault"].append(AABB(O + Vector3(minf(sx * 1.5, sx * 2.5), -0.05, float(d[1]) - 0.45), Vector3(1.0, 3.8, 0.9)))
	# (build 41) in the reclamation hall: a pipe hung in the air at head height between two tanks, touching nothing,
	# with nothing to stop you walking into it; and a bare slab beside the engineer's door, black on one phone, brown
	# on another, part of nothing
	ERASE["vault"].append(AABB(O + Vector3(12.6, 1.25, 40.4), Vector3(0.8, 0.75, 9.2)))
	ERASE["vault"].append(AABB(O + Vector3(19.6, -0.05, 45.1), Vector3(2.8, 2.25, 1.8)))
	# ("signs being covered by lockers": the HAVEN FOR TOMORROW poster in the west hall had a locker stood against
	# its lower half, an open box of four sides with no back, pushed into the corner)
	ERASE["vault"].append(AABB(O + Vector3(-25.92, -0.05, 9.02), Vector3(1.05, 2.15, 0.76)))
	# (build 111) and the blocks that stood for its furniture (haven_fit.gd makes it again)
	ERASE["vault"].append_array(HavenFit.old_boxes(O))
	for e: AABB in HavenFit.old_boxes(O):
		if not SOLID_ERASE.has("vault"):
			SOLID_ERASE["vault"] = []
		if e.position.y < O.y + 0.1:
			SOLID_ERASE["vault"].append(AABB(e.position - Vector3(0, 0.3, 0), e.size + Vector3(0, 0.3, 0)))

# (build 41: "glow fungus still stays after picking it up, make it look like a fungus, not a cylinder") the old map
# drew each patch of glow fungus as a green glowing capsule of its own, which stayed when the fungus was picked; ours
# is the fungus now, so the capsules go
var _world_erased := false
# (build 47) the building footprints: cut out of the old map's things, never out of the ground itself
# (build 51) Godot 4.8 imports the characters' skinned meshes with no skeleton path set (4.5 set it to their parent
# skeleton), and a skinned mesh with no skeleton draws in its bind pose: every body in the T-pose whatever the
# animation, the first-person arms stuck out sideways instead of on the gun (the hands "not holding" the weapons).
# Any skinned mesh that comes into the tree without a skeleton is bound to the one it hangs under.
func _bind_skin(n: Node) -> void:
	if not n is MeshInstance3D:
		return
	var mi := n as MeshInstance3D
	if mi.skin == null or String(mi.skeleton) != "":
		return
	var p := mi.get_parent()
	if p is Skeleton3D:
		mi.skeleton = NodePath("..")
		return
	# (or the nearest one up the tree, or beside it)
	var up := p
	while up != null and not up is Skeleton3D:
		var s := up.find_child("Skeleton3D", false, false) if up != null else null
		if s is Skeleton3D:
			mi.skeleton = mi.get_path_to(s)
			return
		up = up.get_parent()
	if up is Skeleton3D:
		mi.skeleton = mi.get_path_to(up)

var ERASE_BLD: Array = []
var _bld_erased := false
func _world_erase() -> void:
	if not ERASE.has("world"):
		ERASE["world"] = []
	# (build 47: "check trees in buildings so there is no clipping") whatever the old map left standing where a place
	# has been built since (its dead trees, its rocks and posts) is cut out of the map inside the walls. (Once the
	# ground's heights are in: the first chunks can come in before them.)
	if not _bld_erased and not hm.is_empty():
		_bld_erase()
	if _world_erased:
		return
	_world_erased = true
	ERASE["world"].append(HavenDoor.OLD_BOX)
	for t in Frontier.OLD_TENTS:
		ERASE["world"].append(Frontier.old_tent_box(t))
	# (build 55: doors, not dark holes) the old door slab in each building's front wall goes; a door that opens is hung
	# in its place (CellDoors)
	for C in CELLS:
		if C.has("pd"):
			ERASE["world"].append(CellDoors.slab_box(C.pd.box))
	# (build 53: "light pole in Calloway's house") the old map's street lamp stood where the porch is now, through
	# its roof by the front door
	ERASE["world"].append(AABB(Vector3(-93.2, -10.0, 112.75), Vector3(1.3, 8.0, 0.6)))
	# (build 53) and its twin, standing in the middle of Haven 12's apron
	# (build 104: its lamp went, but the pole's own faces run down into the ground, out of the box, and it stayed)
	ERASE["world"].append(AABB(Vector3(-5.6, -3.0, 228.0), Vector3(2.0, 10.0, 1.9)))
	var w0 = _json("res://data/world.json")
	for p in (w0.get("pickups", []) if w0 is Dictionary else []):
		if String(p.get("item", "")) == "glow_fungus" and p.has("y"):
			ERASE["world"].append(AABB(Vector3(float(p.x) - 0.35, float(p.y) - 0.15, float(p.z) - 0.35), Vector3(0.7, 0.75, 0.7)))

func _bld_erase() -> void:
	_bld_erased = true
	for d in Frontier.layout():
		# (houses and halls with a floor of their own, not yards, gardens or the plant's old halls; and only above the
		# floor, so the ground itself is never cut)
		if String(d.k) in ["shack", "hall", "cabin", "longhouse", "garage", "blockhouse", "glasshouse", "outhouse", "pumphouse", "townhouse"] and d.has("w") and not d.has("y"):
			var hw := float(d.w) * 0.5 - 0.15
			var hd := float(d.get("d", 5.0)) * 0.5 - 0.15
			# (build 53: the Calloway house's door was half blocked) the townhouse stands on the old brick ruin, whose
			# walls ran a hand inside its own: their faces showed in the doorway. Cut them out to the outside face
			if String(d.k) == "townhouse":
				hw += 0.3
				hd += 0.3
			if int(d.get("r", 0)) % 2 == 1:
				var t := hw
				hw = hd
				hd = t
			# (build 53: "tree in staff house still exists") a trunk is cut only whole, and the old trees' feet go down
			# a metre or two into the ground: the box reaches down after them (the ground itself is never cut by these)
			var gy := Frontier._ground(d) - 3.0
			ERASE_BLD.append(AABB(Vector3(float(d.x) - hw, gy, float(d.z) - hd), Vector3(hw * 2.0, 16.4, hd * 2.0)))

# (build 42: "make it appear like an actual hangar") Hangar 2 had a wall across its middle, with the plane through
# it; the hangar is one hall now
var _cells_erased := false
func _cells_erase() -> void:
	if _cells_erased:
		return
	_cells_erased = true
	if not ERASE.has("cells"):
		ERASE["cells"] = []
	ERASE["cells"].append(AABB(Vector3(2742.7, -60.05, -322.55), Vector3(34.6, 4.1, 0.5)))
	# (build 55) and each room's own door slab, inside
	for C in CELLS:
		if C.has("pi"):
			ERASE["cells"].append(CellDoors.slab_box(C.pi.box))

# (build 53) old walls whose collision goes but whose ground stays: the Calloway ruin's walls under the townhouse
# (one of them stood across the new front door)
var SOLID_ERASE := {"world": [AABB(Vector3(-94.6, -7.9, 114.9), Vector3(9.2, 4.0, 8.2))]}
var solids_orig := 0     # build 34: how many of region.solids came with the old map (the rest are added by the game)

# the region, heightmap and world objects of an area (the valley or an interior); main rebuilds the scene after
func load_area(a: String) -> void:
	if main != null and is_instance_valid(main) and "chunks" in main and main.chunks != null and is_instance_valid(main.chunks):
		main.chunks.halt()
	area = a
	region = _json(dir() + "region.json")
	if a == "vault":
		_vault_doorways()
	if a == "world":
		_world_erase()
	if a == "cells":
		_cells_erase()
	# (build 34) the old game's posts where each person stood (sky to ground, 0.6 m across) went on standing after
	# they'd walked off: invisible pillars, like the one by Officer Dunn in the vault. People have bodies of their own
	var npc_at: Array = region.get("npcs", []).map(func(n): return Vector2(float(n.x), float(n.z)))
	var keep: Array = []
	for s in region.get("solids", []):
		if float(s[4]) <= -900.0 and float(s[1]) - float(s[0]) < 0.8 and npc_at.any(func(q): return q.distance_to(Vector2((float(s[0]) + float(s[1])) * 0.5, (float(s[2]) + float(s[3])) * 0.5)) < 0.6):
			continue
		var sb := AABB(Vector3(float(s[0]), float(s[4]), float(s[2])), Vector3(float(s[1]) - float(s[0]), float(s[5]) - float(s[4]), float(s[3]) - float(s[2])))
		if ERASE.get(a, []).any(func(e): return (e as AABB).grow(0.05).encloses(sb)):
			continue
		if SOLID_ERASE.get(a, []).any(func(e): return (e as AABB).grow(0.05).encloses(sb)):
			continue
		keep.append(s)
	region["solids"] = keep
	solids_orig = keep.size()
	var hf := FileAccess.open(dir() + "height.f32", FileAccess.READ)
	hm = hf.get_buffer(hf.get_length()).to_float32_array()
	hw = int(region.heightSize[0])
	hd = int(region.heightSize[1])
	x0 = float(region.region.x0)
	z0 = float(region.region.z0)
	if area == "world":
		Woods.carve(self)
		HavenDoor.carve(self)
		HavenDoor.clear_old(self)
		Frontier.h7_carve(self)
	W = _json(dir() + "world.json") if FileAccess.file_exists(dir() + "world.json") else {}
	if area == "world" and not STORY.is_empty():
		if not W.has("points"):
			W["points"] = []
		for p in STORY.get("world_points", []):
			W.points.append(p.duplicate())
		if not W.has("spawns"):
			W["spawns"] = []
		for sp in STORY.get("spawns", []):
			var d: Dictionary = sp.duplicate()
			# (build 50) a story spawn may say how high it stands (up on a building's floor); the rest stand on the ground
			d["y"] = maxf(maxf(height(float(d.x), float(d.z)), Frontier.floor_at(float(d.x), float(d.z))), float(sp.get("y", -INF)) if sp.get("y") != null else -INF)
			# (build 52) or under it: Halcyon's laboratory, thirty metres down
			if sp.get("under", false) and sp.get("y") != null:
				d["y"] = float(sp.y)
			if sp.get("y") != null:
				d["raised"] = true
			W.spawns.append(d)
		# build 15: new people in new places
		var have := {}
		for n in region.npcs:
			have[String(n.id)] = true
		for n in STORY.get("npcs", []):
			if have.has(String(n.id)):
				continue
			var d: Dictionary = n.duplicate(true)
			d["y"] = maxf(height(float(d.x), float(d.z)), Frontier.floor_at(float(d.x), float(d.z)))
			region.npcs.append(d)
	if not interior():
		_merge_spawns()
	if area == "world":
		# (build 38) the ash viper: what it is, what it drops
		region.etypes["snake"] = {"hp": 22, "name": "snake", "dmg": 8, "speed": 4.2, "range": 1.5, "xp": 14, "ranged": false, "quad": true, "scale": 1}
		DB.enemies["snake"] = {"n": "Ash Viper", "hp": 22, "spd": 4.2, "dmg": 8, "range": 1.5, "atk": 1.0, "detect": 9, "xp": 14, "caps": [0, 0],
			"drops": [["snake_meat", 1, 1, 0.8], ["snake_skin", 1, 1, 0.5]]}
		DB.items["snake_meat"] = {"n": "Viper Meat", "t": "aid", "w": 0.3, "v": 10, "heal": 20, "desc": "Restores 20 health. Tastes like chicken that hates you."}
		DB.items["snake_skin"] = {"n": "Viper Skin", "t": "junk", "w": 0.2, "v": 14, "desc": "Patterned, supple, sells well to anyone who makes boots."}
		# build 14's people and machines: their kinds, and where they stand
		for k in ARSENAL.get("enemies", {}):
			var et: Dictionary = ARSENAL.enemies[k][1].duplicate()
			et["name"] = k
			et["quad"] = false
			et["scale"] = 1
			region.etypes[k] = et
		var n := 0
		for sp in ARSENAL.get("spawns", []):
			var d: Dictionary = sp.duplicate()
			d["y"] = height(float(d.x), float(d.z))
			d["id"] = "a14_%s_%d" % [String(d.type), n]
			n += 1
			region.enemies.append(d)
	_extra_dialogue()

# a character model from this area's folder, or the valley's
func char_path(file: String) -> String:
	var p := dir() + "chars/" + file
	return p if ResourceLoader.exists(p) else "res://data/chars/" + file

func _json(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else {}

# the interpreter holds references to the state dictionaries; point it at the current ones after a reset or a load
func _vm_state() -> void:
	if vm:
		vm.define("flags", flags)
		vm.define("killed", killed)

func qdef(q) -> Dictionary:
	return L.get("quests", {}).get(String(q), {})

func known(q: String) -> bool:
	return quests.has(q)

func stage(q: String) -> int:
	return int(quests[q].stage) if quests.has(q) and not quests[q].done else -1

func is_done(q: String) -> bool:
	return quests.has(q) and quests[q].done

func start(q: String) -> void:
	var d := qdef(q)
	if d.is_empty():
		push_warning("no quest " + q)
		return
	if quests.has(q):
		if not (quests[q].done and d.get("repeat", false)):
			return
		quests.erase(q)
	quests[q] = {"stage": 0, "done": false}
	Sfx.cue("q_new")
	# the quest you're following stays followed: a new one only takes over when you aren't following anything, when
	# it carries straight on from the one you just finished, or when it's the main story and you didn't pick the
	# side quest yourself
	var tr = flags.get("track")
	var takes: bool = tr == null or stage(String(tr)) < 0 or flags.get("track_next") == q
	if not takes and d.get("main", false) and not qdef(String(tr)).get("main", false) and not flags.get("track_manual", false):
		takes = true
	flags.erase("track_next")
	if takes:
		flags["track"] = q
		flags["track_manual"] = false
		msg("New quest: " + String(d.t))
	else:
		msg("New quest: " + String(d.t) + "  (in the Pip-Boy)")
	if main:
		main.refresh_spawns()
	quest_changed.emit()
	check_quests()

func advance(q: String) -> void:
	if stage(q) < 0:
		return
	quests[q].stage = int(quests[q].stage) + 1
	msg("Quest updated: " + String(qdef(q).t))
	Sfx.cue("q_update")
	quest_changed.emit()
	check_quests()

func complete(q: String) -> void:
	if not quests.has(q):
		quests[q] = {"stage": 0, "done": false}
	if quests[q].done:
		return
	quests[q].done = true
	var d := qdef(q)
	var r = vm.val(d.get("reward"), [G])
	if not (r is Dictionary):
		r = {}
	banner("QUEST COMPLETE", String(d.get("t", q)))
	Sfx.cue("q_done")
	if r.get("caps"):
		caps += int(r.caps)
		msg("+" + str(int(r.caps)) + " chits")
	for it in r.get("items", []):
		give(String(it[0]), int(it[1]))
		msg("Received " + iname(it[0]) + (" x" + str(int(it[1])) if int(it[1]) > 1 else ""))
	if r.get("xp"):
		add_xp(int(r.xp))
	if d.get("rep"):
		flags["rep"] = int(flags.get("rep", 0)) + int(d.rep)
	for f in STORY.get("quest_rep", {}).get(q, {}):
		rep(f, int(STORY.quest_rep[q][f]))
	if not d.get("main", false):
		party_react("quest")
	# (build 87) and one of them says something about it, a moment after the banner
	if main and not main.party.is_empty():
		var qq := q
		var mq: bool = d.get("main", false)
		main.get_tree().create_timer(2.6).timeout.connect(func():
			if main == null:
				return
			var who: Array = main.party.filter(func(p): return is_instance_valid(p) and p.has_method("quest_remark") and not p.comp.get("dog", false))
			if who.is_empty():
				return
			# the one the quest is about, if they're here; else anyone
			var pick = who[randi() % who.size()]
			for p in who:
				if (preload("res://scripts/npc.gd").QUEST_SAY.get(String(p.id), {}) as Dictionary).has(qq):
					pick = p
			pick.quest_remark(qq, mq))
	if d.get("karma"):
		add_karma(int(d.karma), "")
	if d.get("radio"):
		flags["radio"] = d.radio
	if flags.get("track") == q:
		flags["track"] = null
		flags["track_manual"] = false
		if d.get("then"):
			flags["track_next"] = String(d.then)
		else:
			_track_next()
	if d.get("then"):
		start(String(d.then))
	if main:
		main.refresh_spawns()
	quest_changed.emit()
	stats_changed.emit()

# after the followed quest ends: the main story first, else the most recently started
func _track_next() -> void:
	var pick = null
	for k in quests:
		if quests[k].done:
			continue
		if qdef(k).get("main", false):
			pick = k
			break
		pick = k
	flags["track"] = pick

# ---------------------------------------------------------------- quests that die with the people they're for
# who gives which quest, read once from every conversation's start(...) calls
var _givers := {}
func quest_givers() -> Dictionary:
	if not _givers.is_empty():
		return _givers
	for npc in DIALOGUE:
		_find_starts(DIALOGUE[npc], String(npc))
	return _givers

func _find_starts(o, npc: String) -> void:
	if o is Dictionary:
		if o.get("type") == "CallExpression":
			var c = o.get("callee", {})
			if c is Dictionary and c.get("type") == "MemberExpression" and c.get("property", {}).get("name") == "start":
				for a in o.get("arguments", []):
					if a is Dictionary and a.get("type") == "Literal":
						if not _givers.has(String(a.value)):
							_givers[String(a.value)] = []
						if not npc in _givers[String(a.value)]:
							_givers[String(a.value)].append(npc)
		for v in o.values():
			_find_starts(v, npc)
	elif o is Array:
		for v in o:
			_find_starts(v, npc)

# someone died: the side quests they gave you, still open, can't be finished now (the main story never fails)
func npc_lost(id: String) -> void:
	var G := quest_givers()
	for q in quests.keys():
		if quests[q].done or qdef(q).get("main", false) or qdef(q).get("nofail", false):
			continue
		if id in G.get(q, []):
			fail(q, id)

func fail(q: String, why := "") -> void:
	if not quests.has(q) or quests[q].done:
		return
	quests[q].done = true
	quests[q]["failed"] = true
	var who := String(DIALOGUE[why].name) if why != "" and DIALOGUE.has(why) else ""
	banner("QUEST FAILED", String(qdef(q).get("t", q)) + ("  (" + who + " is dead)" if who != "" else ""))
	Sfx.cue("q_update")
	if flags.get("track") == q:
		flags["track_manual"] = false
		_track_next()
	quest_changed.emit()

# stages that finish themselves when their condition becomes true (the original's checkQuests)
func check_quests() -> void:
	if vm == null or _checking:
		return
	_checking = true
	var changed := false
	for q in quests.keys():
		var s: Dictionary = quests[q]
		var d := qdef(q)
		var stages: Array = d.get("stages", [])
		var guard := 0
		while not s.done and guard < 8:
			guard += 1
			var i := int(s.stage)
			if i >= stages.size():
				break
			var st: Dictionary = stages[i]
			if not st.has("done") or not vm.truthy(vm.call_value(st.done, [G])):
				break
			if st.get("auto", false):
				_checking = false
				complete(q)
				_checking = true
				changed = true
				break
			if i >= stages.size() - 1:
				break
			s.stage = i + 1
			msg("Quest updated: " + String(d.t))
			Sfx.cue("q_update")
			changed = true
	_checking = false
	_story_triggers()
	if changed:
		quest_changed.emit()

func stage_text(q: String) -> String:
	var i := stage(q)
	var stages: Array = qdef(q).get("stages", [])
	if i < 0 or i >= stages.size():
		return ""
	return subst(vm.to_str(vm.val(stages[i].get("txt", ""), [G])))

func current_objective() -> Dictionary:
	var q = flags.get("track")
	if q == null or stage(String(q)) < 0:
		for k in quests:
			if not quests[k].done:
				q = k
				break
	if q == null or stage(String(q)) < 0:
		return {}
	return {"q": q, "title": String(qdef(q).t), "text": stage_text(String(q))}

# the thing a quest wants within reach of the place it names: the nearest to you of the glinting points round it
var _qthing := ["", 0, Vector3.INF]
func _quest_thing(key: String, c: Vector3, r: float) -> Vector3:
	var now := Time.get_ticks_msec()
	if String(_qthing[0]) == key and now - int(_qthing[1]) < 1000:
		return _qthing[2]
	var best := Vector3.INF
	var objs = main.get("objects") if main else null
	if objs != null and player != null:
		var pp: Vector3 = player.global_position
		var bd := INF
		var k0x := floori((c.x - r - x0) / objs.CH)
		var k1x := floori((c.x + r - x0) / objs.CH)
		var k0z := floori((c.z - r - z0) / objs.CH)
		var k1z := floori((c.z + r - z0) / objs.CH)
		for kx in range(k0x, k1x + 1):
			for kz in range(k0z, k1z + 1):
				for ob in objs.grid.get(str(kx) + "_" + str(kz), []):
					if not QuestGlint.wanted(ob):
						continue
					var at := Vector3(float(ob.x), float(ob.y) if ob.has("y") else height(float(ob.x), float(ob.z)), float(ob.z))
					if Vector2(at.x - c.x, at.z - c.z).length() > r:
						continue
					var dd := Vector2(at.x - pp.x, at.z - pp.z).length()
					if dd < bd:
						bd = dd
						best = at
	_qthing = [key, now, best]
	return best

# where the tracked quest points: a stage's own spot (a function of the game) or the place it names
func quest_target() -> Variant:
	var all := quest_targets()
	return null if all.is_empty() else all[0]

# (build 42: "when there are multiple options in a quest, let's allow multiple quest markers") a stage with "alts"
# (a function of the game giving a list of spots) marks every one of them: two ways to the same thing
func quest_targets() -> Array:
	var o := current_objective()
	if o.is_empty():
		return []
	var st: Dictionary = qdef(o.q).stages[stage(o.q)]
	if st.has("alts"):
		var out: Array = []
		var ps = vm.val(st.alts, [G])
		if ps is Array:
			for p in ps:
				var t = _target_of(p, st, o)
				if t != null:
					out.append(t)
		if not out.is_empty():
			return out
	var p = null
	if st.has("pos"):
		p = vm.val(st.pos, [G])
	elif st.has("at"):
		p = DB.locs.get(String(st.at))
	var t1 = _target_of(p, st, o)
	return [] if t1 == null else [t1]

func _target_of(p, st: Dictionary, o: Dictionary) -> Variant:
	if p is Dictionary and p.has("x") and p.has("z"):
		var x := float(p.x)
		var z := float(p.z)
		var ty := INF
		if p.has("y"):
			ty = float(p.y)
		# (build 41: "quest markers do not appear to match where the item is") a stage that names a whole place
		# pointed at the middle of it; when something there is what the quest wants (it glints), point at that
		if not st.has("pos") and area == String(p.get("area", "world")):
			var hit := _quest_thing(String(o.q) + str(stage(o.q)), Vector3(x, 0, z), float(p.get("r", 40.0)) + 30.0)
			if hit != Vector3.INF:
				x = hit.x
				z = hit.z
				ty = hit.y
				return Vector3(x, ty, z)
		# a target inside a building: on the street, point at its front door; inside, at the way out
		var ci := cell_at(x, z)
		if area == "world" and ci >= 0 and CELLS[ci].get("out"):
			x = float(CELLS[ci].out.x)
			z = float(CELLS[ci].out.z)
		elif area == "cells" and player:
			var mine := cell_at(player.global_position.x, player.global_position.z)
			if mine >= 0 and ci != mine:
				x = float(CELLS[mine].ox)
				z = float(CELLS[mine].oz) + float(CELLS[mine].D2) / 2.0 - 1.3
		return Vector3(x, ty if ty != INF and ci < 0 else height(x, z), z)
	return null

# where the current objective really is (build 26, for DEV's "to quest marker"): {area, x, z}, not the door the marker
# points you to from outside
func quest_spot() -> Dictionary:
	var o := current_objective()
	if o.is_empty():
		return {}
	var st: Dictionary = qdef(o.q).stages[stage(o.q)]
	var p = null
	if st.has("pos"):
		p = vm.val(st.pos, [G])
	elif st.has("at"):
		p = DB.locs.get(String(st.at))
	if not (p is Dictionary and p.has("x") and p.has("z")):
		return {}
	var x := float(p.x)
	var z := float(p.z)
	var a := "cells" if cell_at(x, z) >= 0 else ("vault" if area == "vault" and String(p.get("area", "")) == "vault" else "world")
	if p.has("area"):
		a = String(p.area)
	return {"area": a, "x": x, "z": z, "q": String(o.q)}

# build 26: dropping something from the Pip-Boy puts it on the ground in front of you, where you can see it (its own
# model, the same as anywhere else it lies) and pick it up again; it stays there across saves
func drop_item(id: String, n := 1) -> bool:
	n = mini(n, count(id))
	if n <= 0 or player == null or main == null:
		return false
	if id == weapon or id == armor:
		unequip(id)
	var pp: Vector3 = player.global_position
	var fw: Vector3 = -player.global_basis.z
	fw.y = 0.0
	fw = fw.normalized() if fw.length() > 0.01 else Vector3.FORWARD
	var at := pp + fw * 0.85
	# not through a wall: short of whatever's in front, and on whatever's under it
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 0.5, at + Vector3.UP * 0.5, 1)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		at = pp + fw * maxf(0.2, (hit.position - pp - Vector3.UP * 0.5).length() - 0.3)
	at += Vector3(fw.z, 0, -fw.x) * randf_range(-0.15, 0.15)
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 3.0, 1))
	var y := pp.y
	if not down.is_empty():
		y = float(down.position.y)
	take(id, n)
	var did := "drop_%d_%d" % [Time.get_ticks_msec(), randi() % 10000]
	var o := {"id": did, "item": id, "qty": n, "x": at.x, "y": y, "z": at.z, "area": area}
	drops[did] = o
	main.objects.add_pickup_now(o.duplicate())
	Sfx.play("k_cloth1", -6.0, 0.8)
	msg("Dropped " + iname(id) + (" x%d" % n if n > 1 else ""))
	return true

func cell_at(x: float, z: float) -> int:
	if x < 1900.0:
		return -1
	for C in CELLS:
		if absf(x - float(C.ox)) < float(C.W2) / 2.0 + 1.0 and absf(z - float(C.oz)) < float(C.D2) / 2.0 + 1.0:
			return int(C.i)
	return -1

func add_xp(n: int) -> void:
	n = maxi(1, int(round(n * (1.0 + (int(stats.get("intellect", 5)) - 5) * 0.05)))) if n > 0 else n
	# Well Rested (a night in your own proper bed: build 25)
	if n > 0 and buffs.has("xp"):
		n = int(round(n * float(buffs.xp.amt)))
	xp += n
	while xp >= xp_need():
		xp -= xp_need()
		level += 1
		points += 1
		if level % 2 == 0:
			perk_pts += 1
		hp = hp_max
		var what := "A new perk and a stat point are" if level % 2 == 0 else "A stat point is"
		msg("Level up! You are now level " + str(level) + ". " + what + " waiting in the Pip menu.")
		banner("LEVEL " + str(level), what + " waiting in the Pip menu")
		Sfx.play("o_levelup")
	stats_changed.emit()

func on_kill(type: String, id = null) -> void:
	kills[type] = int(kills.get(type, 0)) + 1
	flags["k_" + type] = kills[type]
	if id != null and String(id) != "":
		killed[String(id)] = true
	check_quests()

func karma_title(k: int) -> String:
	for t in DB.get("karma_titles", []):
		if k < int(t[0]):
			return String(t[1])
	return "Lamplight Saint"

func add_karma(n: int, why: String) -> void:
	if n == 0:
		return
	var before := karma_title(karma)
	karma = clampi(karma + n, -100, 100)
	msg(("Karma +" if n > 0 else "Karma ") + str(n) + (" — " + why if why != "" else ""))
	Sfx.play("o_karmaup" if n > 0 else "o_karmadown", -4.0)
	_karma_react(n)
	var after := karma_title(karma)
	if after != before:
		banner("KARMA", "You are now known as " + after)
	stats_changed.emit()

func banner(title: String, sub: String) -> void:
	if main and main.hud and main.hud.screens:
		main.hud.screens.banner(title, sub)

func subst(t: String) -> String:
	return t.replace("{name}", player_name)

# the story's end: the ending's heading and paragraph, then every epilogue line whose condition holds
func finish(k: String) -> void:
	flags["ending"] = k
	complete("meridian")
	var e: Dictionary = L.get("endings", {}).get(k, {})
	var text := String(e.get("t", ""))
	for ep in L.get("epilogue", []):
		if not ep.has("if") or vm.truthy(vm.call_value(ep["if"], [G])):
			text += "\n\n" + vm.to_str(vm.val(ep.get("t", ""), [G]))
	if main and main.hud and main.hud.screens:
		main.hud.screens.open_term(String(e.get("h", "THE END")), text + "\n\n— Your story goes on. Keep exploring the valley. —")

# ---------------------------------------------------------------- dialogue
func dlg(id: String) -> Dictionary:
	return DIALOGUE.get(id, {})

func dlg_entry(id: String) -> String:
	var D := dlg(id)
	var nodes: Dictionary = D.get("nodes", {})
	var e = vm.val(D.get("entry", "hub"), [G]) if D.has("entry") else "hub"
	if e == null or not nodes.has(String(e)):
		e = "hub" if nodes.has("hub") else (nodes.keys()[0] if nodes.size() else "")
	return String(e)

# the visible options at a node: [{t, o, off}] (off = a stat check you don't meet)
func dlg_options(id: String, node: String) -> Array:
	var out := []
	var n: Dictionary = dlg(id).nodes.get(node, {})
	for o in n.get("opts", []):
		if o.has("if") and not vm.truthy(vm.call_value(o["if"], [G])):
			continue
		var t := subst(vm.to_str(vm.val(o.get("t", ""), [G])))
		var off := false
		if o.has("check"):
			var st := String(o.check[0])
			var need := int(o.check[1])
			var have := 10 if dev.get("checks", false) else int(stats.get(st, 5))
			var nm := String(DB.statinfo.get(st, [st.to_upper()])[0])
			t = "[" + nm + " " + str(need) + ("" if have >= need else " — you have " + str(have)) + "] " + t
			off = have < need
		out.append({"t": t, "o": o, "off": off})
	return out

func dlg_say(id: String, node: String) -> String:
	return subst(vm.to_str(vm.val(dlg(id).nodes.get(node, {}).get("say", ""), [G])))

# ---------------------------------------------------------------- vendors
func vendor(id: String) -> Dictionary:
	return L.get("vendors", {}).get(id, {})

# stock and purse reset at sunrise; one item a day is 30% off
func shop_state(id: String) -> Dictionary:
	var v := vendor(id)
	var st = shops.get(id)
	if st == null or int(st.day) != day:
		st = {"day": day, "caps": int(v.get("caps", 200)), "stock": {}, "back": []}
		for s in v.get("stock", []):
			st.stock[s[0]] = int(st.stock.get(s[0], 0)) + int(s[1])
		for ex in v.get("extra", []):
			if not ex.has("if") or vm.truthy(vm.call_value(ex["if"], [G])):
				for s in ex.get("items", []):
					st.stock[s[0]] = int(st.stock.get(s[0], 0)) + int(s[1])
		var ks: Array = st.stock.keys().filter(func(k): return float(item(k).get("v", 0)) >= 10.0 and DB.items.has(k))
		st["deal"] = ks[(day * 7 + id.length() * 3) % ks.size()] if ks.size() else null
		for k in st.stock.keys():
			if not DB.items.has(k):
				st.stock.erase(k)
		# (build 37: "vendors that require quest items shouldn't sell that quest item".) Nothing a trader's own talk asks
		# you to bring them (or checks you have, or takes off you) is on their shelf, and no quest item is on anyone's
		shops[id] = st
	# (a shelf stocked before this, in a save, is cleared of them too)
	for k in st.stock.keys():
		if k in wants_of(id) or String(item(k).get("t", "")) == "quest":
			st.stock.erase(k)
	return st

# the items a character's dialogue checks you have or takes off you (its conditions and actions are code trees; every
# G.has / G.take / G.count / G.remove with a written item id counts)
var _wants := {}
func wants_of(id: String) -> Array:
	if _wants.has(id):
		return _wants[id]
	var acc := {}
	var d = DIALOGUE.get(id)
	if d != null:
		_wants_walk(d, acc)
	_wants[id] = acc.keys()
	return _wants[id]

func _wants_walk(o, acc: Dictionary) -> void:
	if o is Dictionary:
		if String(o.get("type", "")) == "CallExpression":
			var c = o.get("callee", {})
			if c is Dictionary and String(c.get("type", "")) == "MemberExpression" and c.get("property") is Dictionary and String(c.property.get("name", "")) in ["has", "take", "count", "remove"]:
				for a in o.get("arguments", []):
					if a is Dictionary and String(a.get("type", "")) == "Literal" and a.get("value") is String:
						acc[String(a.value)] = true
		for v in (o as Dictionary).values():
			if v is Dictionary or v is Array:
				_wants_walk(v, acc)
	elif o is Array:
		for v in o:
			if v is Dictionary or v is Array:
				_wants_walk(v, acc)

# ---------------------------------------------------------------- the world's spawns
# enemies the export didn't place (a quest summons them, or they appear once a quest is done) join the region list;
# main only spawns them when their quest allows it
func _merge_spawns() -> void:
	var have := {}
	for e in region.enemies:
		if e.get("id") != null:
			have[String(e.id)] = true
	for sp in W.get("spawns", []):
		var id := String(sp.get("id", ""))
		if id == "" or have.has(id):
			if have.has(id):
				for e in region.enemies:
					if String(e.get("id", "")) == id:
						for k in ["req", "onStart", "neutral", "group"]:
							if sp.has(k):
								e[k] = sp[k]
						if sp.get("neutral", false):
							e["hostile"] = false
			continue
		if not (sp.has("req") or sp.has("onStart") or sp.get("always", false)):
			continue
		var t := String(sp.type)
		if not region.etypes.has(t):
			t = "raider"
			if not region.etypes.has(t):
				continue
		region.enemies.append({"type": t, "x": sp.x, "z": sp.z, "y": sp.y, "hostile": not sp.get("neutral", false), "id": id,
			"req": sp.get("req"), "onStart": sp.get("onStart"), "name": sp.get("name"), "group": sp.get("group", ""),
			"flag": sp.get("flag"), "unless": sp.get("unless"), "raised": sp.get("raised", false), "under": sp.get("under", false)})

# a person or a creature that only shows up once something has happened (flag), or goes once it has (unless)
func flag_allowed(d: Dictionary) -> bool:
	if d.get("flag") != null and not flags.has(String(d.flag)):
		return false
	if d.get("unless") != null and flags.has(String(d.unless)):
		return false
	return true

func spawn_allowed(e: Dictionary) -> bool:
	if not flag_allowed(e):
		return false
	if e.get("req") != null and not is_done(String(e.req)):
		return false
	if e.get("onStart") != null and not known(String(e.onStart)):
		return false
	return true

var DIALOGUE: Dictionary = {}

# ---------------------------------------------------------------- build 13's arsenal (data/arsenal.json, from tools/arsenal)
# new guns, melee weapons, grenades and chems, how each model sits in the hand, and which traders and loot carry them
var ARSENAL: Dictionary = {}
func _merge_arsenal() -> void:
	var A: Dictionary = _json("res://data/arsenal.json")
	ARSENAL = A
	for k in A.get("enemies", {}):
		DB.enemies[k] = A.enemies[k][0]
	for k in A.get("locs", {}):
		DB.locs[k] = A.locs[k]
	for k in A.get("gunfit", {}):
		DB.gunfit[k] = A.gunfit[k]
	for k in A.get("grips", {}):
		Humanoid.grips[k] = A.grips[k]
	for k in A.get("items", {}):
		var it: Dictionary = A.items[k]
		if DB.items.has(k):
			DB.items[k].merge(it, true)
		else:
			DB.items[k] = it
	for k in A.get("drugs", {}):
		L.consts.DRUGS[k] = A.drugs[k]
	for k in A.get("perks", {}):
		DB.perks[k] = A.perks[k]
		if L.get("consts", {}).has("PERKS"):
			L.consts.PERKS[k] = A.perks[k]
	# (the shops read L.vendors; before build 17 this went into DB.vendors, which nothing reads, so traders never
	# stocked the build 13 guns)
	for v in A.get("stock", {}):
		var vd: Dictionary = L.get("vendors", {}).get(v, {})
		if not vd.is_empty():
			if not vd.has("stock"):
				vd["stock"] = []
			vd.stock.append_array(A.stock[v])
	for t in A.get("loot", {}):
		if DB.loot.has(t):
			DB.loot[t].append_array(A.loot[t])

# ---------------------------------------------------------------- the build 10 story (data/story.json, from tools/story)
var STORY: Dictionary = {}
func _merge_story() -> void:
	STORY = _json("res://data/story.json")
	if STORY.is_empty():
		return
	for k in STORY.get("quests", {}):
		L.quests[k] = STORY.quests[k]
	for k in STORY.get("locs", {}):
		DB.locs[k] = STORY.locs[k]
	if not L.has("vendors"):
		L["vendors"] = {}
	for k in STORY.get("vendors", {}):
		L.vendors[k] = STORY.vendors[k]
	for npc in STORY.get("dialogue", {}):
		if L.dialogue.has(npc):
			for nk in STORY.dialogue[npc].nodes:
				L.dialogue[npc].nodes[nk] = STORY.dialogue[npc].nodes[nk]
		else:
			L.dialogue[npc] = STORY.dialogue[npc]
	for inj in STORY.get("inject", []):
		var node: Dictionary = L.dialogue.get(inj.npc, {}).get("nodes", {}).get(inj.node, {})
		if node.is_empty():
			continue
		if not node.has("opts"):
			node["opts"] = []
		var at: int = maxi(0, node.opts.size() - 1)
		for o in inj.opts:
			node.opts.insert(at, o)
			at += 1
	var ep: Array = L.get("epilogue", [])
	var last = ep.pop_back() if not ep.is_empty() else null
	ep.append_array(STORY.get("epilogue", []))
	if last != null:
		ep.append(last)
	for k in STORY.get("radio", {}):
		L.radio[k] = STORY.radio[k]
	for k in STORY.get("points", {}):
		L.points[k] = STORY.points[k]
	for k in STORY.get("items", {}):
		DB.items[k] = STORY.items[k]
	if not L.has("companions"):
		L["companions"] = {}
	for k in STORY.get("companions", {}):
		L.companions[k] = STORY.companions[k]
	for npc in STORY.get("entry", {}):
		if L.dialogue.has(npc):
			L.dialogue[npc]["entry"] = STORY.entry[npc]

# (build 52) the few "when you get near" moments that ask to be looked at on a clock (tick: true), not only when
# something else happens
func story_tick() -> void:
	if _trig or STORY.is_empty() or vm == null:
		return
	_trig = true
	for t in STORY.get("triggers", []):
		if t.get("tick", false) and vm.truthy(vm.call_value(t["if"], [G])):
			vm.call_value(t["do"], [G])
	_trig = false

var _trig := false
func _story_triggers() -> void:
	if _trig or STORY.is_empty() or vm == null:
		return
	_trig = true
	for t in STORY.get("triggers", []):
		if vm.truthy(vm.call_value(t["if"], [G])):
			vm.call_value(t["do"], [G])
	_trig = false

# standing with the valley's powers, -10 (hated) to +10 (idolised)
func rep_of(f: String) -> int:
	var r := int(flags.get("rep_" + f, 0))
	if f == "dustwell":
		r += int(flags.get("rep", 0))
	return clampi(r, -10, 10)

func rep(f: String, n: int) -> void:
	if n == 0 or not STORY.get("factions", {}).has(f):
		return
	var before := rep_title(rep_of(f))
	flags["rep_" + f] = int(flags.get("rep_" + f, 0)) + n
	var nm := String(STORY.factions[f].n)
	msg("%s: %s" % [nm, ("standing rises" if n > 0 else "standing falls")])
	var after := rep_title(rep_of(f))
	if after != before:
		msg("%s now see you as %s." % [nm, after.to_lower()])

static func rep_title(r: int) -> String:
	if r <= -6: return "Hated"
	if r <= -2: return "Disliked"
	if r <= 1: return "Neutral"
	if r <= 5: return "Liked"
	if r <= 9: return "Respected"
	return "Idolised"

# ---------------------------------------------------------------- what your companions think of you (build 11)
# -100..100 per companion. Karma moves it by each one's taste (Jory and Renn like decency, Sable likes a bit of
# larceny), so do stealing, the Spur's tables and their own quests. Talk to them past 30 for their personal
# conversation and loyalty (tougher, deadlier, and they won't walk over karma); at -40 they leave and won't come back.
# (build 29: Mara Lind, decent and practical; Brother Amon, who has seen enough cruelty for one life)
const APPROVAL_TASTE := {"jory": 1.5, "sable": -1.2, "renn2": 1.0, "mara": 1.1, "amon": 1.6}
const REACT := {"steal": {"jory": -3, "renn2": -2, "sable": 3, "mara": -2, "amon": -3}, "caught": {"jory": -5, "renn2": -4, "sable": -2, "mara": -3, "amon": -3},
	"casino": {"sable": 2, "jory": -1, "amon": -2, "mara": 1}, "quest": {"jory": 3, "renn2": 3, "sable": 2, "mara": 3, "amon": 3}, "sneak_kill": {"sable": 1},
	"murder": {"jory": -15, "renn2": -15, "sable": -4, "mara": -15, "amon": -20}}
func approval(id: String) -> int:
	return int(flags.get("appr_" + id, 0))

func approval_title(a: int) -> String:
	if a <= -40: return "Done with you"
	if a <= -15: return "Wary"
	if a < 15: return "Neutral"
	if a < 40: return "Friendly"
	return "Loyal"

func approve(id: String, n: int, why := "") -> void:
	if n == 0 or not L.get("companions", {}).has(id) or L.companions[id].get("dog", false):
		return
	var before := approval(id)
	var v := clampi(before + n, -100, 100)
	flags["appr_" + id] = v
	var nm := String(L.companions[id].n).split(" ")[0]
	msg("%s %s%s" % [nm, ("approves" if n > 0 else "disapproves") if absi(n) < 8 else ("really likes that" if n > 0 else "hated that"), (". " + why) if why != "" else "."])
	if v <= -40 and before > -40 and main and main.party.any(func(p): return p.id == id):
		flags["left_" + id] = 1
		for p in main.party:
			if p.id == id:
				p.say("leave")
		main.dismiss(id, true)
		msg(nm + " has had enough of you, and leaves.")

func is_loyal(id: String) -> bool:
	return bool(flags.get("loyal_" + id, false))

func make_loyal(id: String) -> void:
	if is_loyal(id):
		return
	flags["loyal_" + id] = 1
	flags["appr_" + id] = maxi(approval(id), 40)
	banner("LOYALTY", String(L.companions.get(id, {}).get("n", id)) + " is loyal to you")
	Sfx.play("o_levelup", -6.0, 1.2)
	if main:
		main.refresh_party()

# everyone in the party with an opinion reacts (REACT kinds, or karma by taste)
func party_react(kind: String, why := "") -> void:
	if main == null:
		return
	for p in main.party.duplicate():
		var id := String(p.id)
		var n := int(REACT.get(kind, {}).get(id, 0))
		if n != 0:
			approve(id, n, why)

func _karma_react(n: int) -> void:
	if main == null:
		return
	for p in main.party.duplicate():
		var t := float(APPROVAL_TASTE.get(String(p.id), 0.0))
		var a := int(round(n * t))
		if a != 0:
			approve(String(p.id), a)

# everyone with a conversation in the original speaks it (data/logic.json)
func _extra_dialogue() -> void:
	# everyone else (saloon patrons, card players, the lamplighter) gets a line of their own
	var barks := ["Nine days of water. Nine. I counted the tanks myself.", "The Overseer hasn't slept. You can tell by the coffee.",
		"Pell says the regulator's done for. Pell says that about everything.", "They say the surface is just ash. I'd still like to see it."] if interior() else ["Water's gone green again. Don't drink from the trough.", "You're from the Shelter? Huh. Thought you'd be taller.",
		"If you're going north, go armed. The hounds have got bold.", "Cass waters the whiskey. Everybody knows. Nobody says.",
		"Two winters since the reactor woke up. Feels like twenty.", "Got nothing to sell you, friend. Got nothing at all.",
		"Sheriff's fair. Hard, but fair. That's rare out here.", "Heard a caravan got hit on the spur road. Raiders again."]
	for n in region.npcs:
		if not DIALOGUE.has(n.id):
			var nm := String(n.name).capitalize()
			if nm.begins_with("Patron") or nm.begins_with("Gambler") or nm.begins_with("Lamp"):
				nm = {"P": "Saloon Regular", "G": "Card Player", "L": "Lamplighter"}[nm[0]]
			DIALOGUE[n.id] = {"name": nm, "entry": "b", "nodes": {"b": {"say": barks[hash(n.id) % barks.size()], "opts": [{"t": "Take care."}]}}}

# armour soaks a share of every hit: DR / (DR + 40), as in the original
func armor_dr() -> float:
	var dr := 0.0
	if armor != "":
		dr = float(item(armor).get("dr", 0)) + 3.0 * int(upgrades.get(armor, 0))
	return dr + (8.0 if perks.has("toughness") else 0.0)

func hurt(d: float) -> void:
	if hp <= 0 or dev.god:
		return
	var dr := armor_dr() + float(fx().dr) + (30.0 if perks.has("nerd_rage") and hp < hp_max * 0.2 else 0.0)
	d *= 1.0 - dr / (dr + 40.0)
	hp = maxf(0.0, hp - d)
	stats_changed.emit()
	if main:
		main.on_player_hurt(d)

# the throwable that goes first: the readied one, else whatever is carried
func nade_kind() -> String:
	if nade != "" and has(nade):
		return nade
	for k in Nade.THROWN:
		if has(k):
			return k
	return ""
