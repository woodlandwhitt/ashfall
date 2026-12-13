# The developer menu (F1 or ` on a keyboard, DEVELOPER in the pause menu): switches, the player, the world, people
# and monsters, quests, areas, voices and rendering, plus a command console. Ported from the WebView build's dev
# panel (main.js renderDev / CMD) with more besides. The game pauses while it is open.
class_name DevMenu
extends PanelContainer

const AMB := Color(1.0, 0.78, 0.4)
const DIMC := Color(0.75, 0.6, 0.4)
var body: VBoxContainer
var scroll: ScrollContainer
var page := "CHEATS"
var tabs: HBoxContainer
var con_out: RichTextLabel
var con_in: LineEdit
var hist: Array = []
var perf_l: Label

const PAGES := ["CHEATS", "PLAYER", "PEOPLE", "WORLD", "HALCYON", "SPAWN", "QUESTS", "AREAS", "VOICES", "RENDER", "CONSOLE"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 20
	offset_top = 14
	offset_right = -20
	offset_bottom = -14
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.045, 0.03, 0.97)
	sb.border_color = AMB
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var t := Label.new()
	t.text = "DEVELOPER"
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", AMB)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var fb := Button.new()
	fb.text = "FORGE MODE"
	fb.custom_minimum_size = Vector2(170, 44)
	fb.pressed.connect(func():
		Game.main.hud.toggle_dev()
		Game.main.forge.toggle())
	top.add_child(fb)
	var x := Button.new()
	x.text = "X"
	x.custom_minimum_size = Vector2(56, 44)
	x.pressed.connect(func(): Game.main.hud.toggle_dev())
	top.add_child(x)
	tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	v.add_child(tabs)
	for p in PAGES:
		var b := Button.new()
		b.text = p
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(func(): show_page(p))
		tabs.add_child(b)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	visible = false
	perf_l = Label.new()
	perf_l.add_theme_font_size_override("font_size", 14)
	perf_l.position = Vector2(18, 150)
	perf_l.visible = false
	perf_l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func open() -> void:
	visible = true
	show_page(page)

func show_page(p: String) -> void:
	page = p
	for b in tabs.get_children():
		(b as Button).modulate = Color(1, 1, 1) if (b as Button).text == p else Color(0.6, 0.6, 0.6)
	for c in body.get_children():
		c.queue_free()
	match p:
		"CHEATS": _cheats()
		"PLAYER": _player()
		"PEOPLE": _people()
		"WORLD": _world()
		"HALCYON": _halcyon_rows()
		"SPAWN": _spawn()
		"QUESTS": _quests()
		"AREAS": _areas()
		"VOICES": _voices()
		"RENDER": _render()
		"CONSOLE": _console()

func _refresh() -> void:
	var y := scroll.scroll_vertical
	show_page(page)
	await get_tree().process_frame
	scroll.scroll_vertical = y

# a row: a label (with a smaller line under it) and a wrapping group of buttons
func _row(label: String, sub := "") -> HFlowContainer:
	var box := VBoxContainer.new()
	body.add_child(box)
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", AMB)
	box.add_child(l)
	if sub != "":
		var s := Label.new()
		s.text = sub
		s.add_theme_font_size_override("font_size", 14)
		s.add_theme_color_override("font_color", DIMC)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(s)
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)
	return g

func _btn(g: Control, t: String, f: Callable, on := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 16)
	if on:
		b.add_theme_color_override("font_color", Color(0.1, 0.06, 0.02))
		var st := StyleBoxFlat.new()
		st.bg_color = AMB
		st.set_corner_radius_all(4)
		st.set_content_margin_all(8)
		b.add_theme_stylebox_override("normal", st)
	b.pressed.connect(func():
		Sfx.play("k_click", -10.0)
		f.call()
		_refresh())
	g.add_child(b)
	return b

func _toggle(label: String, sub: String, key: String, after := Callable()) -> void:
	var g := _row(label, sub)
	_btn(g, "ON" if Game.dev[key] else "OFF", func():
		Game.dev[key] = not Game.dev[key]
		if after.is_valid():
			after.call(), Game.dev[key])

func _head(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(1, 0.92, 0.75))
	body.add_child(l)

# ---------------------------------------------------------------- pages
func _cheats() -> void:
	_toggle("God mode", "No damage, no radiation", "god")
	_toggle("Free flight", "Through walls, wherever you look. JUMP rises, RUN sinks (Space and C on a keyboard)", "noclip")
	_toggle("Infinite ammo", "Magazines never run down", "ammo")
	_toggle("Infinite action points", "FOCUS as often as you like", "ap")
	_toggle("One-hit kills", "Everything drops to a single hit", "onehit")
	_toggle("Invisible", "Nothing can see you", "invis")
	_toggle("Freeze AI", "Enemies stand where they are", "noai")
	var gv := _row("Camera", "Third person is also in the pause menu (F5 on a keyboard)")
	_btn(gv, "THIRD PERSON" if Game.player and Game.player.tp and Game.player.tp.on else "FIRST PERSON", func(): Game.player.toggle_view())
	_toggle("Unlimited carry weight", "Never over-encumbered", "carry")
	_toggle("Open every lock", "Locks, safes and locked terminals open on their own", "locks")
	_toggle("Pass every check", "Strength, Charisma, Intelligence... checks in conversation always pass", "checks")
	_toggle("Show the HUD", "Turn off for clean screenshots", "hud", func(): Game.main.hud.set_hud_visible(Game.dev.hud))
	var g := _row("Move speed", "x%s" % str(Game.dev.speed))
	for s in [0.5, 1.0, 2.0, 4.0]:
		_btn(g, "x" + str(s), func(): Game.dev.speed = s, is_equal_approx(float(Game.dev.speed), s))

func _player() -> void:
	var g := _row("Player", "Level %d, %d chits, %d stat points, %d perk points" % [Game.level, Game.caps, Game.points, Game.perk_pts])
	_btn(g, "HEAL", func(): run("heal"))
	_btn(g, "+1 LEVEL", func(): run("level %d" % (Game.level + 1)))
	_btn(g, "+5 LEVELS", func(): run("level %d" % (Game.level + 5)))
	_btn(g, "+500 CHITS", func(): run("caps 500"))
	_btn(g, "+1000 XP", func(): run("xp 1000"))
	_btn(g, "ALL PERKS", func(): run("perk all"))
	_btn(g, "MAX STATS", func(): run("set all 10"))
	_btn(g, "CLEAR RADS", func(): Game.rad = 0.0)
	_btn(g, "CLEAN BLOOD", func(): run("clean"))
	g = _row("S.P.E.C.I.A.L.", "  ".join(Game.SPECIAL.map(func(k): return "%s %d" % [String(Game.DB.statinfo[k][0]).substr(0, 3), int(Game.stats.get(k, 5))])))
	for k in Game.SPECIAL:
		_btn(g, String(Game.DB.statinfo[k][0]).substr(0, 3) + " +", func(): Game.stats[k] = mini(10, int(Game.stats.get(k, 5)) + 1); Game.stats_changed.emit())
		_btn(g, String(Game.DB.statinfo[k][0]).substr(0, 3) + " −", func(): Game.stats[k] = maxi(1, int(Game.stats.get(k, 5)) - 1); Game.stats_changed.emit())
	g = _row("Companion approval", "Tap to add 10; long walks not required")
	for k in Game.L.get("companions", {}):
		if not Game.L.companions[k].get("dog", false):
			_btn(g, "%s %+d" % [String(Game.L.companions[k].n).split(" ")[0].to_upper(), Game.approval(k)], func(): Game.approve(k, 10, "console"))
			_btn(g, "LOYAL " + String(Game.L.companions[k].n).split(" ")[0].to_upper(), func(): Game.make_loyal(k))
	g = _row("Karma", "%d — %s" % [Game.karma, Game.karma_title(Game.karma)])
	for k in [-100, -40, 0, 40, 100]:
		_btn(g, str(k), func(): Game.karma = k)
	g = _row("Give a kit", "Straight into your pack")
	for k in ["guns", "ammo", "meds", "chems", "armor", "mats", "nades", "keys"]:
		_btn(g, k.to_upper(), func(): run("kit " + k))
	for cat in [["aid", "Give aid and chems"], ["junk", "Give junk"], ["quest", "Give quest items and keys"], ["armor", "Give armor"]]:
		g = _row(String(cat[1]), "")
		for k in Game.DB.items:
			if String(Game.DB.items[k].get("t", "")) == cat[0]:
				_btn(g, Game.iname(k), func(): run("give " + k))
	g = _row("Give one weapon", "")
	for k in Game.DB.items:
		if String(Game.DB.items[k].get("t", "")) == "weapon":
			_btn(g, Game.iname(k), func(): run("give " + k))
	g = _row("Companions", "Join you on the spot")
	for k in Game.L.get("companions", {}):
		_btn(g, String(Game.L.companions[k].get("n", k)).to_upper(), func(): Game.main.recruit(k))

# build 33: who's about, and the company you keep
func _people() -> void:
	var g := _row("Company", "Everyone with you now: %s" % (", ".join(Game.main.party.map(func(n): return String(n.display_name))) if not Game.main.party.is_empty() else "nobody"))
	_btn(g, "ALL FOLLOW", func(): run("follow"))
	_btn(g, "ALL WAIT", func(): run("wait"))
	_btn(g, "BRING THEM TO ME", func(): run("party bring"))
	g = _row("Recruit", "Join you on the spot")
	for k in Game.L.companions:
		_btn(g, String(Game.L.companions[k].get("n", k)).to_upper(), func(): Game.main.recruit(k); _refresh())
	g = _row("Overheard", "Start one of the towns' conversations, if both people are near (within 60 m of you)")
	_btn(g, "THE NEAREST", func(): Game.msg(run("chat")))
	for c in Chatter.convos():
		_btn(g, String(c.id).to_upper() + (" (QUEST)" if c.has("quest") else ""), func(): Game.msg(run("chat " + String(c.id))))
	g = _row("Nearby people", "Within 40 m: talk to them, bring them to you, or go to them")
	var near: Array = []
	for n in Game.main.npcs:
		if is_instance_valid(n) and n.global_position.distance_to(Game.player.global_position) < 40.0:
			near.append(n)
	near.sort_custom(func(a, b): return a.global_position.distance_to(Game.player.global_position) < b.global_position.distance_to(Game.player.global_position))
	for n in near.slice(0, 12):
		var r := _row(String(n.display_name), "%s · %.0f m%s" % [String(n.id), n.global_position.distance_to(Game.player.global_position), " · with you" if n.follow else ""])
		_btn(r, "TALK", func(): Game.msg(run("talk " + String(n.id))))
		_btn(r, "BRING", func(): Game.msg(run("bring " + String(n.id))))
		_btn(r, "GO TO", func(): Game.msg(run("goto " + String(n.id))))
	if near.is_empty():
		_label("Nobody within 40 m.")

func _world() -> void:
	var g := _row("Time of day", Game.main.hud.pip._clock() + ", day %d" % Game.day)
	for t in [["DAWN", 6.6], ["MORNING", 9.0], ["NOON", 12.0], ["DUSK", 17.6], ["NIGHT", 23.0]]:
		_btn(g, t[0], func(): Game.time = float(t[1]) / 24.0)
	g = _row("Day length", "x%s" % str(Game.dev.dayrate))
	for r in [0.0, 1.0, 10.0, 60.0]:
		_btn(g, "STOP" if r == 0.0 else "x" + str(int(r)), func(): Game.dev.dayrate = r, is_equal_approx(float(Game.dev.dayrate), r))
	g = _row("Townspeople's navmesh", "%d areas baked, %d spots" % [Game.main.town.ready_keys.size(), Game.main.town.spots.size()] if Game.main.town else "")
	_btn(g, "SHOW" if not TownLife.debug_on else "HIDE", func(): Game.main.town.show_debug(not TownLife.debug_on); _refresh(), TownLife.debug_on)
	_btn(g, "BAKE HERE", func(): Game.main.town.bake_outdoor(Game.player.global_position); _refresh())
	g = _row("Game speed", "x%s" % str(Engine.time_scale))
	for r in [0.25, 0.5, 1.0, 2.0, 4.0]:
		_btn(g, "x" + str(r), func(): Engine.time_scale = r; Game.dev.timescale = r, is_equal_approx(Engine.time_scale, r))
	if Game.main.atmos:
		g = _row("Weather", String(Game.flags.get("wx", {}).get("k", "?")) if Game.flags.get("wx") is Dictionary else "")
		for w in ["clear", "cloudy", "storm", "rain", "thunder", "radstorm"]:
			_btn(g, w.to_upper(), func(): Game.main.atmos.set_weather(w, true))
	if Heavens.inst:
		var hv := Heavens.inst
		var mph: String = ["new", "waxing crescent", "first quarter", "waxing gibbous", "full", "waning gibbous", "last quarter", "waning crescent"][int(fposmod(hv.phase + 0.0625, 1.0) * 8.0) % 8]
		g = _row("Sky", "moon %s; %s" % [mph, ("%s eclipse on, %d%% dark" % [hv.kind, int(hv.dark * 100.0)]) if hv.kind != "" else "next solar eclipse day %d, lunar day %d" % [int(Heavens.next_eclipse("solar", Game.day, Game.time)[0]), int(Heavens.next_eclipse("lunar", Game.day, Game.time)[0])]])
		_btn(g, "SOLAR ECLIPSE", func(): Heavens.jump("solar"); _refresh())
		_btn(g, "LUNAR ECLIPSE", func(): Heavens.jump("lunar"); _refresh())
		_btn(g, "TOTALITY", func():
			if hv.kind == "solar": Game.time = 0.5
			elif hv.kind == "lunar": Game.time = 0.0 if Game.time < 0.5 else 0.9999
			_refresh())
	g = _row("Road events", "Start one near you")
	for k in ["caravan", "trader", "stranger", "scav", "radstorm"]:
		_btn(g, k.to_upper(), func():
			if not Game.main.events.start(k):
				Game.msg("No room for that event here."))
	g = _row("World", "")
	# build 26: this did nothing (the marker's spot is a Vector3, it looked for a dictionary); it takes you to the
	# objective itself now, into the building or down into the vault if that's where it is, a step short of it
	_btn(g, "TO QUEST MARKER", func(): Game.msg(to_quest()))
	_btn(g, "THE SILVER SPUR'S TABLES", func(): Game.main.hud.toggle_dev(); run("casino blackjack"))
	_btn(g, "CALM EVERYONE", func():
		for e in Game.main.enemies.duplicate():
			if is_instance_valid(e) and e.get("npc") != null and not e.dead:
				Game.main._calm(e))
	_btn(g, "KILL NEARBY HOSTILES", func(): run("killall"))
	_btn(g, "REVEAL MAP", func(): run("reveal"))
	_btn(g, "RESTOCK SHOPS", func(): Game.shops = {})
	_btn(g, "FIX AND PARK BUGGY", func(): run("buggy"))
	_btn(g, "SAVE NOW", func(): Game.save_game("auto"))
	# build 23: Silo 9's ending on demand, seen from the ridge or from the hatch
	g = _row("Silo 9", "Ending now: %s. The launch and the scuttle start their count where you stand; WATCH takes you to the ridge first" % String(Game.flags.get("silo_end", "none")))
	var silo_go := func(kind: String, watch: bool):
		Game.main.hud.toggle_dev()
		if Game.area != "world":
			Game.msg("Go back to the surface first.")
			return
		if watch:
			var c := Silo9.CAP
			run("tp %s %s" % [str(c.x - 150.0), str(c.z + 95.0)])
			Game.player.yaw = atan2(-(150.0), -(-95.0))
			Game.player.pitch = 0.12
		Game.flags["silo_end"] = "launched" if kind == "launch" else "blown"
		Game.flags["silo_seq"] = kind
		Game.flags["silo_count"] = 20.0
		if kind == "scuttle":
			Game.flags["silo_buried"] = 1
		else:
			Game.flags["silo_launched"] = 1
		Game.msg("Silo 9: %s sequence started. Twenty seconds." % ("launch" if kind == "launch" else "scuttle"))
	_btn(g, "LAUNCH", func(): silo_go.call("launch", false))
	_btn(g, "WATCH THE LAUNCH", func(): silo_go.call("launch", true))
	_btn(g, "SCUTTLE", func(): silo_go.call("scuttle", false))
	_btn(g, "WATCH THE SCUTTLE", func(): silo_go.call("scuttle", true))
	_btn(g, "TO THE SILO", func():
		Game.main.hud.toggle_dev()
		run("tp %s %s" % [str(Silo9.CAP.x - 14.0), str(Silo9.CAP.z + 6.0)]))
	_btn(g, "RESET", func():
		for k in ["silo_end", "silo_seq", "silo_count", "silo_buried", "silo_launched", "burst_day", "silo_burst"]:
			Game.flags.erase(k)
		Game.main.hud.toggle_dev()
		var pp: Vector3 = Game.player.global_position
		Game.travel_area("world", pp.x, pp.z, Game.player.yaw))
	# build 25: houses of your own
	g = _row("Homes", "Owned: %s. GIVE takes the house for nothing; FIT OUT adds every upgrade; GO takes you to its door" % (", ".join(Homes.S().owned.keys()) if Homes.owns_any() else "none"))
	for hid in Homes.HOMES:
		_btn(g, "GIVE " + String(Homes.HOMES[hid].town).to_upper(), func():
			Game.caps += 99999
			Homes.buy(hid)
			Game.caps -= 99999
			Game.caps = maxi(0, Game.caps))
		_btn(g, "FIT OUT " + String(Homes.HOMES[hid].town).to_upper(), func():
			if not Homes.owns(hid):
				Game.msg("You don't own it yet.")
				return
			Game.caps += 99999
			for k in Homes.UP_ORDER:
				Homes.buy_up(hid, k)
			Game.caps -= 99999
			Game.caps = maxi(0, Game.caps))
		_btn(g, "GO " + String(Homes.HOMES[hid].town).to_upper(), func():
			Game.main.hud.toggle_dev()
			var at := Homes.world(hid, Vector3(0, 0, Homes.D * 0.5 + 2.0))
			run("tp %s %s" % [str(at.x), str(at.z)]))
	g = _row("Open a shop", "From anywhere")
	for k in Game.L.get("vendors", {}):
		_btn(g, k.to_upper(), func():
			Game.main.hud.toggle_dev()
			Game.main.hud.screens.open_trade(k))

func _spawn() -> void:
	Heavens.register_umbral()
	var g := _row("Hostile, ahead of you", "Tap to spawn one; the x3 row spawns three")
	var types: Array = Game.region.etypes.keys()
	types.sort()
	for k in types:
		_btn(g, String(Game.region.etypes[k].get("name", k)).to_upper(), func(): run("spawn %s 1" % k))
	g = _row("x3", "")
	for k in ["raider", "hound", "stalker", "heavy", "sniper"]:
		if Game.region.etypes.has(k):
			_btn(g, k.to_upper() + " x3", func(): run("spawn %s 3" % k))
	g = _row("Friendly", "Stand there and don't attack until provoked")
	for k in ["raider", "ox"]:
		if Game.region.etypes.has(k):
			_btn(g, k.to_upper(), func(): run("spawn %s 1 friendly" % k))
	g = _row("Umbrals", "The eclipse things, out of the dark, any time of day")
	_btn(g, "UMBRAL", func(): run("umbral 1"))
	_btn(g, "UMBRAL x3", func(): run("umbral 3"))
	g = _row("Loose things, in front of you", "Shoot them, kick them, pick them up (USE) and throw them (FIRE)")
	for k in ["crate", "cone", "bucket", "tyre", "can", "fuelcan"]:
		_btn(g, k.to_upper(), func(): run("thing %s 1" % k))
	_btn(g, "A PILE (10)", func(): run("thing any 10"))
	g = _row("Weather and the dead", "")
	_btn(g, "TUMBLEWEEDS", func(): run("tumble 4"))
	_btn(g, "A RAIDER, DEAD (RAGDOLL)", func(): run("ragdoll"))
	_btn(g, "CLEAR THE DEAD", func(): run("wipe"))

func _quests() -> void:
	var g := _row("Preview an ending", "Shows the ending screen; doesn't change your save")
	for k in Game.L.get("endings", {}):
		_btn(g, k.to_upper(), func():
			Game.main.hud.toggle_dev()
			var old = Game.flags.get("ending")
			Game.finish(k)
			if old == null:
				Game.flags.erase("ending"))
	var ids: Array = Game.L.quests.keys()
	ids.sort_custom(func(a, b): return String(Game.L.quests[a].t) < String(Game.L.quests[b].t))
	for id in ids:
		var q = Game.quests.get(id)
		var d: Dictionary = Game.L.quests[id]
		var st := "not started" if q == null else ("complete" if q.done else "stage %d of %d" % [int(q.stage) + 1, d.get("stages", []).size()])
		g = _row(("[MAIN] " if d.get("main", false) else "") + String(d.t), st + " · " + id)
		if q == null:
			_btn(g, "START", func(): Game.start(id))
		elif not q.done:
			_btn(g, "ADVANCE", func(): run("quest %s advance" % id))
			_btn(g, "COMPLETE", func(): Game.complete(id))
			_btn(g, "TRACK", func(): Game.flags["track"] = id; Game.quest_changed.emit())

func _areas() -> void:
	var g0 := _row("Map", "Mark every place as found, so the map can travel anywhere")
	_btn(g0, "DISCOVER ALL PLACES", func():
		for k in Game.DB.locs:
			Game.discover(k)
		Game.msg("Every place is on your map."))
	var g := _row("Teleport", "Closes this menu")
	for k in Game.DB.locs:
		_btn(g, String(Game.DB.locs[k].name).to_upper(), func():
			Game.main.hud.toggle_dev()
			run("tp " + k))
	g = _row("Areas", "Haven 12, the Hole, the town's buildings")
	_btn(g, "HAVEN 12", func():
		Game.main.hud.toggle_dev()
		var V: Dictionary = Game.L.consts.VAULT_O
		Game.travel_area("vault", float(V.x) - 19.0, float(V.z) + 10.0, 0.0))
	_btn(g, "THE SURFACE", func():
		Game.main.hud.toggle_dev()
		var D: Dictionary = Game.DB.locs.dustwell
		Game.travel_area("world", float(D.x), float(D.z) + 10.0, 0.0))
	_btn(g, "K-HOLE (THE HOLE)", func():
		Game.main.hud.toggle_dev()
		Game.flags["leftVault"] = 1
		Game.main.khole_start("hole"))
	_btn(g, "K-HOLE (BLACKOUT)", func():
		Game.main.hud.toggle_dev()
		Game.flags["leftVault"] = 1
		Game.main.khole_start("black"))
	g = _row("Inside a building", "")
	for C in Game.CELLS:
		_btn(g, Game.cell_name(int(C.i)).to_upper(), func():
			Game.main.hud.toggle_dev()
			Game.main.cell_travel(int(C.i), true))

func _voices() -> void:
	var g := _row("Hear a voice", "Plays one of the character's recorded lines")
	var who := {}
	var dir := DirAccess.open("res://voice")
	if dir:
		for d in dir.get_directories():
			who[d] = true
	var names: Array = who.keys()
	names.sort()
	for w in names:
		_btn(g, w.to_upper(), func(): _play_any(w))
	if names.is_empty():
		_label("No recorded voices in this build; lines use the device's text-to-speech.")
	g = _row("Device speech for unrecorded lines", "")
	_btn(g, "ON" if ProjectSettings.get_setting("audio/general/text_to_speech", false) else "OFF", func():
		ProjectSettings.set_setting("audio/general/text_to_speech", not ProjectSettings.get_setting("audio/general/text_to_speech", false)))
	g = _row("Volume", "Master %d dB" % int(AudioServer.get_bus_volume_db(0)))
	for db in [-24, -12, -6, 0]:
		_btn(g, str(db) + " dB", func(): AudioServer.set_bus_volume_db(0, db), int(AudioServer.get_bus_volume_db(0)) == db)

func _play_any(w: String) -> void:
	var files: Array = []
	var d := DirAccess.open("res://voice/" + w)
	if d:
		for f in d.get_files():
			f = f.trim_suffix(".import").trim_suffix(".remap")
			if f.ends_with(".ogg") and not f in files:
				files.append(f)
	if files.is_empty():
		return
	Game.main.stop_voice()
	if Game.main.voice_player == null:
		Game.main.speak("", w)
	Game.main.voice_player.stream = load("res://voice/%s/%s" % [w, files[randi() % files.size()]])
	Game.main.voice_player.play()

func _render() -> void:
	var g := _row("Quality", Quality.NAMES[Game.main.quality])
	for i in Quality.NAMES.size():
		_btn(g, Quality.NAMES[i], func():
			while Game.main.quality != i:
				Game.main.cycle_quality(), Game.main.quality == i)
	_toggle("Performance overlay", "Frame rate, frame time, draw calls, objects, memory, position", "perf", func(on): perf_l.visible = on)
	g = _row("HUD", "Hide it for screenshots")
	_btn(g, "SHOWN" if Game.main.hud.root.visible else "HIDDEN", func(): Game.main.hud.root.visible = not Game.main.hud.root.visible)
	g = _row("Field of view", "%d°" % int(Game.player.cam.fov))
	for f in [60, 75, 90, 105]:
		_btn(g, str(f) + "°", func(): Quality.fov = f; Game.player.cam.fov = f)
	g = _row("Debug", "")
	_btn(g, "SHOW COLLISION BOXES" if not get_tree().debug_collisions_hint else "HIDE COLLISION BOXES", func():
		get_tree().debug_collisions_hint = not get_tree().debug_collisions_hint
		Game.msg("Applies to things loaded from now on."))
	_btn(g, "PRINT POSITION", func(): run("pos"))
	g = _row("Stutter", "Times the next 10 seconds of frames and says what the slowest ones were spent on (in the console)")
	_btn(g, "PROFILE 10 S", func(): run("hitch 10"))
	_btn(g, "TOWNSPEOPLE'S NAVMESH " + ("ON" if TownLife.debug_on else "OFF"), func(): run("navshow"); _refresh(), TownLife.debug_on)

func _label(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", DIMC)
	body.add_child(l)

func _console() -> void:
	con_out = RichTextLabel.new()
	con_out.custom_minimum_size = Vector2(0, 300)
	con_out.size_flags_vertical = Control.SIZE_EXPAND_FILL
	con_out.scroll_following = true
	con_out.add_theme_font_size_override("normal_font_size", 15)
	con_out.text = "\n".join(hist.slice(-200)) if not hist.is_empty() else "Type help for the commands."
	body.add_child(con_out)
	var row := HBoxContainer.new()
	body.add_child(row)
	con_in = LineEdit.new()
	con_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	con_in.placeholder_text = "command (help lists them)"
	con_in.custom_minimum_size = Vector2(0, 46)
	con_in.text_submitted.connect(func(t):
		_submit(t))
	row.add_child(con_in)
	var go := Button.new()
	go.text = "RUN"
	go.custom_minimum_size = Vector2(100, 46)
	go.pressed.connect(func(): _submit(con_in.text))
	row.add_child(go)
	con_in.grab_focus.call_deferred()

func _submit(t: String) -> void:
	if t.strip_edges() == "":
		return
	hist.append("> " + t)
	var r := run(t)
	if r != "":
		hist.append(r)
	con_out.text = "\n".join(hist.slice(-200))
	con_in.text = ""
	con_in.grab_focus.call_deferred()

func _process(_d: float) -> void:
	if perf_l.get_parent() == null and Game.main and Game.main.hud:
		Game.main.hud.root.add_child(perf_l)
	perf_l.visible = Game.dev.perf
	if Game.dev.perf and Game.player:
		var p: Vector3 = Game.player.global_position
		perf_l.text = "%d FPS  %.1f ms\n%d draw calls  %d objects  %d nodes\n%.0f MB static  %.0f MB video\n%.1f, %.1f, %.1f  %s\n%d enemies  %d people  %d chunks" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, p.x, p.y, p.z, Game.area,
			Game.main.enemies.size(), Game.main.npcs.size(), Game.main.chunks.loaded.size()]

# ---------------------------------------------------------------- console commands
const HELP := {
	"casino": "casino [blackjack|roulette|dice|slots]: open the Spur's tables", "approve": "approve <companion> <n>: change approval",
	"loyal": "loyal <companion>: make them loyal", "recruit": "recruit <jory|sable|renn2|biscuit>",
	"help": "list the commands", "god": "toggle invulnerability", "noclip": "toggle free flight", "ammo": "toggle infinite ammo",
	"ai": "ai [on|off]: freeze or resume enemies", "give": "give <item> [n]", "kit": "kit <guns|ammo|meds|chems|armor|mats|nades|keys>",
	"items": "items [filter]: list item ids", "caps": "caps <n>", "xp": "xp <n>", "level": "level <n>", "heal": "full health and AP, no rads",
	"set": "set <stat|all> <1-10>", "perk": "perk <id|all>", "tp": "tp <place> or tp <x> <z>", "locs": "list places", "pos": "your position",
	"time": "time <0-24>", "weather": "weather <kind>", "spawn": "spawn <type> [n] [friendly]", "enemies": "list enemy types",
	"killall": "kill hostiles within 150 m", "quest": "quest <id> [start|advance|complete]", "quests": "list quests",
	"flag": "flag <name> [value]: read or set a story flag", "reveal": "discover every place", "buggy": "fix the buggy and park it by you",
	"event": "event <caravan|trader|stranger|scav|radstorm>", "khole": "khole [hole|black]", "area": "area <world|vault|cell N>",
	"forge": "toggle forge mode", "timescale": "timescale <0.1-8>", "say": "say <who> <text>: speak a line in a character's voice",
	"clean": "clear chems, crashes and addictions", "clear": "clear the console",
	"umbral": "umbral [n]: Umbrals out of nowhere, eclipse or not", "thing": "thing <crate|barrel|cone|bucket|tyre|can|drum|any> [n]",
	"tumble": "tumble [n]: tumbleweeds rolling past you", "rep": "rep <faction> <n>", "ragdoll": "a raider ahead, shot dead (to watch him fall)", "wipe": "clear away the dead",
	"npcs": "npcs [radius]: who's near", "talk": "talk <npc>: open their conversation", "bring": "bring <npc>: them, to you", "goto": "goto <npc>: you, to them",
	"follow": "all companions follow", "wait": "all companions wait here", "party": "party [bring]: your company (bring: here, now)",
	"chat": "chat [id]: start a conversation between townspeople near you", "chats": "list the towns' conversations",
	"eclipse": "eclipse <solar|lunar>: the next one, now", "day": "day <n>", "karma": "karma <n>",
	"fps": "toggle the performance overlay", "fov": "fov <degrees>", "hud": "toggle the HUD", "quality": "quality <0-3>",
	"hitch": "hitch [seconds]: time the frames and say what the slow ones were spent on", "navshow": "show or hide the townspeople's navmesh",
	"unstuck": "onto the nearest walkable ground", "home": "home <town>: give that house", "gun": "gun <id>: give it and hold it",
	"cue": "cue <new|update|done>: play a quest sound", "save": "save [slot]", "update": "what the updater found",
}
const KITS := {"meds": [["stimpak", 10], ["super_stim", 5], ["radaway", 6], ["rad_tabs", 4]], "mats": [["scrap_metal", 30], ["duct_tape", 20], ["circuit", 12], ["gears", 12]],
	"keys": [["keycard", 1], ["buggy_key", 1], ["lattice_key", 1], ["vip_marker", 1], ["bobby_pin", 20]]}

func _find(dict: Dictionary, q: String) -> String:
	q = q.to_lower()
	if dict.has(q):
		return q
	for k in dict:
		if String(k).begins_with(q):
			return k
	for k in dict:
		var n := String(dict[k].get("n", dict[k].get("name", k))) if dict[k] is Dictionary else String(k)
		if q in String(k) or q in n.to_lower():
			return k
	return ""

func run(line: String) -> String:
	var a := line.strip_edges().split(" ", false)
	if a.is_empty():
		return ""
	var c := String(a[0]).to_lower()
	var arg := func(i: int, def := "") -> String: return String(a[i]) if a.size() > i else def
	match c:
		"help":
			var ks: Array = HELP.keys()
			ks.sort()
			return "\n".join(ks.map(func(k): return "%-10s %s" % [k, HELP[k]]))
		"casino":
			Game.flags.erase("casinoBan")
			visible = false
			Game.main.hud.casino.open(arg.call(1, "blackjack"))
			return "the Spur's tables" + ("" if Game.main.hud.casino.is_open() else " (could not open)")
		"approve":
			Game.approve(arg.call(1, "jory"), int(arg.call(2, "10")), "console")
			return "%s approval %d" % [arg.call(1, "jory"), Game.approval(arg.call(1, "jory"))]
		"loyal":
			Game.make_loyal(arg.call(1, "jory"))
			return arg.call(1, "jory") + " is loyal"
		"recruit":
			Game.main.recruit(arg.call(1, "jory"))
			return "party: " + str(Game.main.party.map(func(p): return p.id))
		"god", "noclip", "ammo":
			Game.dev[c] = not Game.dev[c]
			return "%s %s" % [c, "ON" if Game.dev[c] else "OFF"]
		"ai":
			Game.dev.noai = arg.call(1) == "off" if arg.call(1) != "" else not Game.dev.noai
			return "enemy AI " + ("OFF" if Game.dev.noai else "ON")
		"give":
			var id := _find(Game.DB.items, arg.call(1))
			if id == "":
				return "unknown item: " + arg.call(1)
			var n := maxi(1, int(arg.call(2, "1")))
			Game.give(id, n)
			return "gave %d x %s" % [n, Game.iname(id)]
		"kit":
			var k: String = arg.call(1)
			var list: Array = []
			match k:
				"guns": list = Game.DB.items.keys().filter(func(x): return String(Game.DB.items[x].get("t", "")) == "weapon").map(func(x): return [x, 1])
				"armor": list = Game.DB.items.keys().filter(func(x): return String(Game.DB.items[x].get("t", "")) == "armor").map(func(x): return [x, 1])
				"ammo": list = Game.DB.items.keys().filter(func(x): return String(Game.DB.items[x].get("t", "")) == "ammo").map(func(x): return [x, 200])
				"chems": list = Game.L.consts.DRUGS.keys().filter(func(x): return Game.DB.items.has(x)).map(func(x): return [x, 3])
				"nades": list = Nade.THROWN.filter(func(x): return Game.DB.items.has(x)).map(func(x): return [x, 5])
				_: list = KITS.get(k, [])
			if list.is_empty():
				return "kits: guns ammo meds chems armor mats nades keys"
			for it in list:
				if Game.DB.items.has(it[0]):
					Game.give(String(it[0]), int(it[1]))
			Game.stats_changed.emit()
			return "added kit " + k
		"items":
			var f: String = arg.call(1)
			return ", ".join(Game.DB.items.keys().filter(func(k): return f == "" or f in k or String(Game.DB.items[k].get("t", "")) == f).map(func(k): return "%s (%s)" % [k, Game.iname(k)]))
		"caps", "chits":
			Game.caps = maxi(0, Game.caps + int(arg.call(1, "0")))
			Game.stats_changed.emit()
			return "%d chits" % Game.caps
		"xp":
			Game.add_xp(int(arg.call(1, "100")))
			return "level %d" % Game.level
		"level":
			var n := clampi(int(arg.call(1, str(Game.level + 1))), 1, 60)
			while Game.level < n:
				Game.level += 1
				Game.points += 1
				if Game.level % 2 == 0:
					Game.perk_pts += 1
			Game.hp = Game.hp_max
			Game.stats_changed.emit()
			return "level %d, %d stat points, %d perk points" % [Game.level, Game.points, Game.perk_pts]
		"heal":
			Game.rad = 0.0
			Game.hp = Game.hp_max
			Game.ap = Game.ap_max
			Game.stats_changed.emit()
			return "healed"
		"clean":
			for k in Game.drugs.keys():
				Game._end_drug(k)
			Game.addict.clear()
			return "clean"
		"set":
			var st: String = arg.call(1)
			var v := clampi(int(arg.call(2, "5")), 1, 10)
			if st == "all":
				for k in Game.stats:
					Game.stats[k] = v
			elif Game.stats.has(st):
				Game.stats[st] = v
			else:
				return "stats: " + " ".join(Game.stats.keys())
			Game.stats_changed.emit()
			return "%s = %d" % [st, v]
		"perk":
			var perks: Dictionary = Game.L.consts.PERKS
			if arg.call(1) == "all":
				for k in perks:
					Game.perks[k] = 1
				return "all perks"
			var id := _find(perks, arg.call(1))
			if id == "":
				return "perks: " + " ".join(perks.keys())
			Game.perks[id] = 1
			return "perk " + String(perks[id].n)
		"tp", "teleport":
			if a.size() >= 3 and arg.call(1).is_valid_float():
				_tp(float(arg.call(1)), float(arg.call(2)))
				return "moved"
			var id := _find(Game.DB.locs, arg.call(1))
			if id == "":
				return "unknown place (see locs)"
			var L: Dictionary = Game.DB.locs[id]
			if Game.area != "world":
				Game.travel_area("world", float(L.x), float(L.z) + float(L.get("r", 30)) * 0.5, 0.0)
				return "travelling to " + String(L.name)
			_tp(float(L.x), float(L.z) + float(L.get("r", 30)) * 0.5)
			Game.discover(id)
			return "at " + String(L.name)
		"locs":
			return "\n".join(Game.DB.locs.keys().map(func(k): return "%s (%s: %d, %d)" % [k, Game.DB.locs[k].name, int(Game.DB.locs[k].x), int(Game.DB.locs[k].z)]))
		"pos":
			var p: Vector3 = Game.player.global_position
			return "x %.1f  y %.1f  z %.1f  yaw %.2f  %s day %d  area %s" % [p.x, p.y, p.z, Game.player.yaw, Game.main.hud.pip._clock(), Game.day, Game.area]
		"time":
			Game.time = fposmod(float(arg.call(1, "12")), 24.0) / 24.0
			return "time " + Game.main.hud.pip._clock()
		"timescale":
			Engine.time_scale = clampf(float(arg.call(1, "1")), 0.1, 8.0)
			return "game speed x%.2f" % Engine.time_scale
		"weather":
			if Game.main.atmos == null:
				return "no weather indoors"
			Game.main.atmos.set_weather(arg.call(1, "clear"), true)
			return "weather " + arg.call(1, "clear")
		"spawn":
			var t := _find(Game.region.etypes, arg.call(1))
			if t == "":
				return "types: " + " ".join(Game.region.etypes.keys())
			var n := clampi(int(arg.call(2, "1")), 1, 20)
			var hostile: bool = arg.call(3) != "friendly"
			var pp: Vector3 = Game.player.global_position
			for i in n:
				var an: float = Game.player.yaw + randf_range(-0.45, 0.45)
				var dd := randf_range(7.0, 11.0)
				var e = Game.main.events._enemy(t, pp.x - sin(an) * dd, pp.z - cos(an) * dd, hostile)
				if e and hostile:
					e.state = "chase"
			return "spawned %d x %s" % [n, t]
		"enemies":
			return ", ".join(Game.region.etypes.keys().map(func(k): return "%s (%d hp)" % [k, int(Game.region.etypes[k].get("hp", 0))]))
		"killall":
			var n := 0
			for e in Game.main.enemies.duplicate():
				if is_instance_valid(e) and not e.dead and e.hostile and e.global_position.distance_to(Game.player.global_position) < 150.0:
					e.hit(99999.0, e.global_position + Vector3.UP, Vector3.FORWARD)
					n += 1
			return "killed %d" % n
		"quest":
			var id := _find(Game.L.quests, arg.call(1))
			if id == "":
				return "unknown quest"
			match arg.call(2, "start"):
				"start": Game.start(id)
				"complete": Game.complete(id)
				"advance":
					if not Game.quests.has(id):
						Game.start(id)
					elif Game.stage(id) < Game.L.quests[id].get("stages", []).size() - 1:
						Game.advance(id)
					else:
						Game.complete(id)
			var q = Game.quests.get(id, {})
			return "%s: %s" % [id, "complete" if q.get("done", false) else "stage %d" % (int(q.get("stage", 0)) + 1)]
		"quests":
			return "\n".join(Game.L.quests.keys().map(func(k): return "%-14s %-12s %s" % [k, ("complete" if Game.quests[k].done else "stage %d" % (int(Game.quests[k].stage) + 1)) if Game.quests.has(k) else "-", String(Game.L.quests[k].t)]))
		"flag":
			if a.size() < 2:
				return JSON.stringify(Game.flags).substr(0, 2000)
			if a.size() < 3:
				return "%s = %s" % [arg.call(1), JSON.stringify(Game.flags.get(arg.call(1)))]
			var raw: String = arg.call(2)
			var val: Variant = true if raw == "true" else (false if raw == "false" else (float(raw) if raw.is_valid_float() else raw))
			if val is bool and val == false:
				Game.flags.erase(arg.call(1))
			else:
				Game.flags[arg.call(1)] = val
			Game.check_quests()
			return "%s = %s" % [arg.call(1), JSON.stringify(Game.flags.get(arg.call(1)))]
		"reveal":
			for k in Game.DB.locs:
				Game.discover(k)
			return "map revealed"
		"buggy":
			if Game.main.buggy == null:
				return "no buggy in this area"
			var pp: Vector3 = Game.player.global_position
			Game.flags["buggy"] = {"fixed": true, "x": pp.x - sin(Game.player.yaw) * 4.0, "z": pp.z - cos(Game.player.yaw) * 4.0, "h": Game.player.yaw + PI}
			if not Game.has("buggy_key"):
				Game.give("buggy_key", 1)
			Game.main.buggy.global_position = Vector3(float(Game.flags.buggy.x), Game.height(float(Game.flags.buggy.x), float(Game.flags.buggy.z)), float(Game.flags.buggy.z))
			Game.main.buggy.h = float(Game.flags.buggy.h)
			Game.main.buggy._sync(0.0, true)
			return "buggy ready"
		"event":
			return ("event " + arg.call(1)) if Game.main.events.start(arg.call(1)) else "no room for that event here"
		"khole":
			Game.flags["leftVault"] = 1
			return "falling" if Game.main.khole_start(arg.call(1, "hole")) else "can't from here"
		"area":
			match arg.call(1):
				"vault":
					var V: Dictionary = Game.L.consts.VAULT_O
					Game.travel_area("vault", float(V.x) - 19.0, float(V.z) + 10.0, 0.0)
				"cell":
					Game.main.cell_travel(int(arg.call(2, "0")), true)
				_:
					var D: Dictionary = Game.DB.locs.dustwell
					Game.travel_area("world", float(D.x), float(D.z) + 10.0, 0.0)
			return "travelling"
		"forge":
			Game.main.forge.toggle()
			return "forge " + ("ON" if Game.main.forge.active else "OFF")
		"say":
			if a.size() < 3:
				return "say <who> <text>"
			Game.main.speak(" ".join(a.slice(2)), arg.call(1))
			return "%s says it" % arg.call(1)
		"clear":
			hist.clear()
			return ""
		"umbral":
			Heavens.register_umbral()
			var n := clampi(int(arg.call(1, "1")), 1, 10)
			var pp: Vector3 = Game.player.global_position
			for i in n:
				var an: float = Game.player.yaw + randf_range(-0.5, 0.5)
				var dd := randf_range(8.0, 12.0)
				var e = Game.main.events._enemy("umbral", pp.x - sin(an) * dd, pp.z - cos(an) * dd, true)
				if e:
					e.state = "chase"
			return "%d Umbral%s" % [n, "" if n == 1 else "s"]
		"thing":
			var kk := String(arg.call(1, "crate"))
			var hv = Game.main.get_node_or_null("Havoc")
			if hv == null:
				return "no loose things in this area"
			var kinds := ["crate", "cone", "bucket", "tyre", "can", "fuelcan"]
			if kk != "any" and not kk in kinds:
				return "things: " + " ".join(kinds)
			var n := clampi(int(arg.call(2, "1")), 1, 30)
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var fw: Vector3 = -Game.player.cam.global_basis.z
			fw.y = 0.0
			fw = fw.normalized()
			var made := 0
			for i in n:
				var k: String = kinds[rng.randi() % kinds.size()] if kk == "any" else kk
				var b = hv.make(k, rng)
				if b == null:
					continue
				Game.main.add_child(b)
				var p: Vector3 = Game.player.global_position + fw * (2.2 + i * 0.35) + fw.cross(Vector3.UP) * rng.randf_range(-0.8, 0.8)
				b.global_position = Vector3(p.x, Game.height(p.x, p.z) + 0.6 + i * 0.25, p.z)
				made += 1
			return "%d thing%s in front of you" % [made, "" if made == 1 else "s"]
		"tumble":
			if Game.main.atmos == null or Game.main.atmos.tumble == null:
				return "no tumbleweeds here (outdoors only)"
			var n := clampi(int(arg.call(1, "3")), 1, 7)
			return "%d tumbleweed%s" % [Game.main.atmos.tumble.spawn_near(n), "" if n == 1 else "s"]
		"ragdoll":
			var pp: Vector3 = Game.player.global_position
			var fw: Vector3 = -Game.player.cam.global_basis.z
			fw.y = 0.0
			fw = fw.normalized()
			var at := pp + fw * 6.0
			var e = Game.main.events._enemy("raider", at.x, at.z, false)
			if e == null:
				return "couldn't place him"
			Game.main.get_tree().create_timer(0.4, false).timeout.connect(func():
				if is_instance_valid(e):
					e.hit(9999.0, e.global_position + Vector3.UP * 1.3, fw))
			return "watch him"
		"wipe":
			var n := 0
			for e in Game.main.enemies.duplicate():
				if is_instance_valid(e) and e.dead:
					Game.main.enemies.erase(e)
					e.queue_free()
					n += 1
			return "%d cleared" % n
		"npcs":
			var r := float(arg.call(1, "40"))
			var out: Array = []
			for n in Game.main.npcs:
				if is_instance_valid(n) and n.global_position.distance_to(Game.player.global_position) < r:
					out.append("%s (%s) %.0f m%s" % [String(n.id), String(n.display_name), n.global_position.distance_to(Game.player.global_position), " [with you]" if n.follow else ""])
			return "\n".join(out) if not out.is_empty() else "nobody within %.0f m" % r
		"talk", "bring", "goto":
			var who := String(arg.call(1))
			var nn = null
			for n in Game.main.npcs:
				if is_instance_valid(n) and (String(n.id) == who or (who != "" and who.to_lower() in String(n.display_name).to_lower())):
					nn = n
					break
			if nn == null:
				return "nobody here by that name (npcs lists them)"
			if c == "talk":
				if visible:
					Game.main.hud.toggle_dev()
				Game.main.start_dialog(nn, String(nn.id))
				return "talking to " + String(nn.display_name)
			if c == "bring":
				var fw: Vector3 = -Game.player.cam.global_basis.z
				fw.y = 0.0
				var p: Vector3 = Game.player.global_position + fw.normalized() * 2.0
				nn.global_position = Vector3(p.x, Game.height(p.x, p.z) + 0.1, p.z)
				nn.face_yaw = atan2(-fw.x, -fw.z)
				return String(nn.display_name) + " is here"
			var q: Vector3 = nn.global_position + Vector3(sin(nn.face_yaw), 0, cos(nn.face_yaw)) * 2.0
			_tp(q.x, q.z)
			return "at " + String(nn.display_name)
		"follow", "wait":
			for n in Game.main.party:
				n.cstate = c
			return "%d told to %s" % [Game.main.party.size(), c]
		"party":
			if arg.call(1) == "bring":
				var i := 0
				for n in Game.main.party:
					var ang: float = Game.player.yaw + PI + (i - 0.5) * 0.8
					var p: Vector3 = Game.player.global_position + Vector3(-sin(ang), 0, -cos(ang)) * 2.5
					n.global_position = Vector3(p.x, Game.height(p.x, p.z) + 0.1, p.z)
					i += 1
				return "%d brought" % i
			return "\n".join(Game.main.party.map(func(n): return "%s: %s, %d/%d hp, %.0f m" % [String(n.display_name), String(n.cstate), int(n.hp), int(n.maxhp), n.global_position.distance_to(Game.player.global_position)])) if not Game.main.party.is_empty() else "nobody with you"
		"chat":
			return Game.main.chatter.force(String(arg.call(1)))
		"chats":
			return "\n".join(Chatter.convos().map(func(cv): return "%s: %s and %s%s" % [String(cv.id), String(cv.a), String(cv.b), " (quest)" if cv.has("quest") else ""]))
		"eclipse":
			Heavens.jump(String(arg.call(1, "solar")))
			return "the next %s eclipse: day %d" % [String(arg.call(1, "solar")), Game.day]
		"day":
			Game.day = maxi(1, int(arg.call(1, str(Game.day))))
			return "day %d" % Game.day
		"karma":
			Game.karma = int(arg.call(1, str(Game.karma)))
			return "karma %d (%s)" % [Game.karma, Game.karma_title(Game.karma)]
		"rep":
			var f := String(arg.call(1))
			if f == "" or not Game.STORY.get("factions", {}).has(f):
				return "factions: " + " ".join(Game.STORY.get("factions", {}).keys())
			Game.rep(f, int(arg.call(2, "0")) - Game.rep_of(f))
			return "%s %d" % [f, Game.rep_of(f)]
		"fps":
			Game.dev["perf"] = not Game.dev.get("perf", false)
			perf_l.visible = Game.dev.perf
			return "performance overlay " + ("on" if Game.dev.perf else "off")
		"fov":
			var f := clampf(float(arg.call(1, "75")), 50.0, 110.0)
			Quality.fov = f
			Game.player.cam.fov = f
			return "fov %d" % int(f)
		"hud":
			Game.dev["hud"] = not Game.dev.get("hud", true)
			Game.main.hud.set_hud_visible(Game.dev.hud)
			return "HUD " + ("shown" if Game.dev.hud else "hidden")
		"quality":
			var qn := clampi(int(arg.call(1, "1")), 0, Quality.NAMES.size() - 1)
			var guard := 0
			while Game.main.quality != qn and guard < 10:
				Game.main.cycle_quality()
				guard += 1
			return "quality " + Quality.NAMES[Game.main.quality]
		"hitch":
			_hitch_run(clampf(float(arg.call(1, "10")), 2.0, 60.0))
			return "timing frames for %d s..." % int(clampf(float(arg.call(1, "10")), 2.0, 60.0))
		"navshow":
			if Game.main.town:
				Game.main.town.show_debug(not TownLife.debug_on)
			return "townspeople's navmesh " + ("shown" if TownLife.debug_on else "hidden")
		"unstuck":
			var p: Vector3 = Game.player.global_position
			var q := p
			if Game.main.town and Game.main.town.ready_at(p):
				q = Game.main.town.closest(p)
			else:
				var wm: RID = Game.main.get_world_3d().navigation_map
				if NavigationServer3D.map_get_iteration_id(wm) > 0:
					q = NavigationServer3D.map_get_closest_point(wm, p)
			_tp(q.x, q.z)
			return "on solid ground at %.0f, %.0f" % [q.x, q.z]
		"home":
			var t := String(arg.call(1)).to_lower()
			for hid in Homes.HOMES:
				if t != "" and (t in String(hid).to_lower() or t in String(Homes.HOMES[hid].town).to_lower()):
					Homes.S().owned[hid] = {"up": {}}
					return "the house in %s is yours" % String(Homes.HOMES[hid].town)
			return "homes: " + " ".join(Homes.HOMES.keys())
		"gun":
			var g := _find(Game.DB.items, String(arg.call(1)))
			if g == "" or String(Game.DB.items[g].get("t", "")) != "weapon":
				return "no gun called that (items gun lists them)"
			Game.give(g, 1)
			Game.weapon = g
			Game.player.weapon_changed()
			return "holding " + Game.iname(g)
		"cue":
			Sfx.cue("q_" + String(arg.call(1, "new")))
			return "q_" + String(arg.call(1, "new"))
		"save":
			Game.save_game(String(arg.call(1, "auto")))
			return "saved (%s)" % String(arg.call(1, "auto"))
		"update":
			return "this is build %s" % str(ProjectSettings.get_setting("application/config/version", "?"))
	return "Unknown command \"%s\". Type help." % c

# the stutter, timed from here: each frame's length and what the game's own parts spent in it (Prof)
func _hitch_run(secs: float) -> void:
	Prof.on = true
	Prof.take()
	var frames: Array = []
	var t0 := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append([(now - last) / 1000.0, Prof.take()])
		last = now
	Prof.on = false
	var ms: Array = frames.map(func(f): return f[0])
	ms.sort()
	var lines: Array = ["%d frames: median %.1f ms, 95%% %.1f, worst %.1f; over 33 ms: %d" % [frames.size(), ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms.back(), ms.filter(func(m): return m > 33.0).size()]]
	frames.sort_custom(func(x, y): return x[0] > y[0])
	for f in frames.slice(0, 5):
		var parts: Array = []
		for k in f[1]:
			parts.append("%s %.1f" % [k, int(f[1][k]) / 1000.0])
		lines.append("  %.1f ms: %s" % [f[0], ", ".join(parts) if not parts.is_empty() else "(drawing, physics or the engine)"])
	hist.append("\n".join(lines))
	if con_out and is_instance_valid(con_out):
		con_out.text = "\n".join(hist.slice(-200))
	Game.msg(lines[0])

func to_quest() -> String:
	var q := Game.quest_spot()
	if q.is_empty():
		return "No quest marker to go to (no objective with a place)."
	var x: float = q.x
	var z: float = q.z
	# a clear spot beside it: the first of a ring of points round it with room to stand and nothing over your head
	var spot := Vector2(x, z + 1.6)
	if Game.area == String(q.area) and Game.main:
		var space: PhysicsDirectSpaceState3D = Game.main.get_world_3d().direct_space_state
		for r in [1.6, 2.4, 3.2]:
			var found := false
			for i in 8:
				var a := i * TAU / 8.0
				var c := Vector2(x + cos(a) * r, z + sin(a) * r)
				var y := maxf(Game.height(c.x, c.y), Frontier.floor_at(c.x, c.y))
				var pq := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.35
				cap.height = 1.7
				pq.shape = cap
				pq.collision_mask = 1
				pq.transform = Transform3D(Basis(), Vector3(c.x, y + 0.95, c.y))
				if space.intersect_shape(pq, 1).is_empty():
					spot = c
					found = true
					break
			if found:
				break
	if visible:
		Game.main.hud.toggle_dev()
	if Game.area != String(q.area):
		Game.travel_area(String(q.area), spot.x, spot.y, 0.0)
		return "Travelling to the objective (%s)." % String(q.q)
	_tp(spot.x, spot.y)
	# facing it
	Game.player.yaw = atan2(-(x - spot.x), -(z - spot.y))
	return "At the objective (%s)." % String(q.q)

func _tp(x: float, z: float) -> void:
	Game.player.global_position = Vector3(x, maxf(Game.height(x, z), Frontier.floor_at(x, z)) + 0.5, z)
	Game.player.velocity = Vector3.ZERO
	Game.main.chunks.load_now(Game.player.global_position)

# ---------------------------------------------------------------- build 54: Halcyon and Meridian, 1923
# the place a point of the story stands (Halcyon's are under the hills, the dream's are in its own map)
func _to_point(pid: String) -> bool:
	for p in Game.W.get("points", []):
		if String(p.get("id", "")) == pid:
			var y: float = float(p.y) if p.has("y") else Game.height(float(p.x), float(p.z))
			Game.player.global_position = Vector3(float(p.x), y + 0.15, float(p.z))
			Game.player.velocity = Vector3.ZERO
			if p.has("yaw"):
				Game.player.yaw = float(p.yaw)
			Game.main.chunks.load_now(Game.player.global_position)
			return true
	Game.msg("No point " + pid + " here (are you in the right place? the dream's are only in the dream).")
	return false

# step by step: each sets what the story would have set by then (so the next step's dialogue and markers are right)
const HL_STEPS := {
	"found": ["hl_found"], "in": ["hl_found", "hl_in"], "power": ["hl_found", "hl_in", "hl_power"],
	"met": ["hl_found", "hl_in", "hl_power", "hl_met"], "arden": ["hl_found", "hl_in", "hl_power", "hl_met", "hl_arden"],
	"ready": ["hl_found", "hl_in", "hl_power", "hl_met", "hl_arden", "hl_ready"]}
func _hl_flags(step: String) -> void:
	if not Game.quests.has("long_night"):
		Game.start("long_night")
	for f in HL_STEPS[step]:
		Game.flags[f] = 1
	if step == "arden" or step == "ready":
		if not Game.has("hl_keycard"):
			Game.give("hl_keycard", 1)
	Game.check_quests()

func _halcyon_rows() -> void:
	var where := "in the dream" if Game.area == "dream" else ("in the lab" if Game.player and Frontier.halcyon_inside(Game.player.global_position) else "elsewhere")
	var g := _row("Halcyon: the lab", "You're %s. Long Night stage %d. Each button sets the story up to that point, then takes you there" % [where, Game.stage("long_night") if Game.quests.has("long_night") else -1])
	var world_only := func() -> bool:
		if Game.area != "world":
			Game.msg("Wake up first (the dream has its own buttons).")
			return false
		return true
	_btn(g, "THE COURIER'S VOX", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			run("tp -318 -724"))
	_btn(g, "TO THE STAIRHEAD", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("found")
			_to_point("hl_down"))
	_btn(g, "INTO THE LOBBY", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("in")
			_to_point("hl_in_at"))
	_btn(g, "TO THE GENERATOR", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("in")
			_to_point("hl_power"))
	_btn(g, "POWER ON", func():
		if world_only.call():
			_hl_flags("power")
			Game.msg("Halcyon: the generator's running."))
	_btn(g, "TO THE BRAIN", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("power")
			_to_point("hl_brain"))
	_btn(g, "TO ARDEN'S POD", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("met")
			_to_point("hl_arden"))
	_btn(g, "TO THE LAB BENCHES", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("power")
			_to_point("hl_board"))
	_btn(g, "POD 13, READY", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("ready")
			_to_point("hl_pod13"))
	_btn(g, "INTO THE DREAM", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("ready")
			Game.main.enter_dream())
	_btn(g, "SPAWN THE SLEEPWALKERS", func():
		if world_only.call():
			_hl_flags("in")
			Game.msg("The sleepwalkers walk once The Long Night has started: they're in the lab now."))
	g = _row("Meridian, 1923", "Dream flags: Nick heard %s, Heron open %s, Nick remembers %s, clocks stopped %s, out %s" % [str(Game.flags.get("nick_heard", "-")), str(Game.flags.get("heron_open", "-")), str(Game.flags.get("nick_remembers", "-")), str(Game.flags.get("dream_stuck", "-")), str(Game.flags.get("dream_escaped", "-"))])
	var dream_only := func() -> bool:
		if Game.area != "dream":
			Game.msg("Go into the dream first (INTO THE DREAM).")
			return false
		return true
	_btn(g, "THE STATION", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			run("tp 4000 -164"))
	_btn(g, "THE PLAZA", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			run("tp 3990 -20"))
	_btn(g, "SAL'S (THE WORD)", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			Game.flags["nick_heard"] = 1
			Game.flags["heron_word"] = 1
			Game.check_quests()
			run("tp 3972 50"))
	_btn(g, "INTO THE HERON", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			Game.flags["nick_heard"] = 1
			Game.flags["heron_open"] = 1
			Game.check_quests()
			_to_point("dr_heron_in"))
	_btn(g, "NICK'S THREE THINGS", func():
		if dream_only.call():
			Game.flags["nick_heard"] = 1
			Game.flags["heron_open"] = 1
			Game.flags["nick_met"] = 1
			Game.flags["register_seen"] = 1
			for it in ["lisbet_photo", "waltz_record"]:
				if not Game.has(it):
					Game.give(it, 1)
			Game.check_quests()
			Game.msg("The photograph, the record, and the register: take them to Nick."))
	_btn(g, "NICK REMEMBERS", func():
		if dream_only.call():
			for f in ["nick_heard", "heron_open", "nick_met", "register_seen", "nick_remembers"]:
				Game.flags[f] = 1
			Game.check_quests()
			Game.msg("Nick remembers. The 11:52 is on time."))
	_btn(g, "TO THE TRAIN", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			_to_point("dr_train"))
	_btn(g, "STOP THE CLOCKS", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			for f in ["nick_heard", "heron_open", "nick_met", "register_seen", "nick_remembers"]:
				Game.flags[f] = 1
			Game.G.dreamStuck())
	_btn(g, "THE MUSIC BOX", func():
		if dream_only.call():
			if not Game.has("music_box"):
				Game.give("music_box", 1)
			Game.msg("Otto's music box is in your pack."))
	_btn(g, "UP THE TOWER", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			if not Game.flags.get("dream_stuck", false):
				Game.G.dreamStuck()
			_to_point("dr_tower_top"))
	_btn(g, "UP THE EXCHANGE", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			_to_point("dr_seam"))
	_btn(g, "WAKE (ADDIE)", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			Game.flags["addie_let_go"] = 1
			Game.flags["addie_box"] = "top"
			Game.main.wake_up("addie"))
	_btn(g, "WAKE (THE SEAM)", func():
		Game.main.hud.toggle_dev()
		if dream_only.call():
			Game.main.wake_up("seam"))
	g = _row("Halcyon: after", "Adelaide: %s. Arden talked %s" % [str(Game.flags.get("hl_end", "undecided")), str(Game.flags.get("arden_talked", "-"))])
	_btn(g, "TO ARDEN, AWAKE", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("ready")
			Game.flags["dream_seen"] = 1
			if not Game.flags.get("dream_escaped", false):
				Game.flags["dream_escaped"] = "addie"
			Game.flags["arden_awake"] = 1
			Game.check_quests()
			_to_point("hl_arden"))
	_btn(g, "TO ADELAIDE'S DECISION", func():
		Game.main.hud.toggle_dev()
		if world_only.call():
			_hl_flags("ready")
			Game.flags["dream_seen"] = 1
			if not Game.flags.get("dream_escaped", false):
				Game.flags["dream_escaped"] = "addie"
			Game.check_quests()
			_to_point("hl_end"))
	_btn(g, "RESET HALCYON", func():
		for f in ["hl_found", "hl_in", "hl_power", "hl_met", "hl_arden", "hl_ready", "hl_end", "dream_seen", "dream_in", "dream_stuck",
				"dream_escaped", "arden_awake", "arden_talked", "nick_heard", "heron_word", "heron_open", "nick_met", "nick_photo",
				"register_seen", "nick_remembers", "addie_box", "addie_let_go", "seam_seen", "addie_name"]:
			Game.flags.erase(f)
		for q in ["long_night", "piano_man", "extra_extra", "heron_gin", "ironworker", "music_box_q"]:
			Game.quests.erase(q)
		Game.msg("Halcyon and the dream reset.")
		_refresh())
