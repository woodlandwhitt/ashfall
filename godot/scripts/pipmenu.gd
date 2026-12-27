# The Pip-Boy. Five sections, each with its own pages, styled like a green phosphor screen with a status header:
#   STAT   status (condition, radiation, chems, party), S.P.E.C.I.A.L. (stats, what they do, spending points),
#          perks (yours and the ones you can take), general (the record of your travels)
#   INV    weapons, apparel, aid, ammo, misc and quest items; sortable, with a full card for the selected item
#          (compared against what you have equipped) and equip / use / drop
#   DATA   quests (log of every stage, rewards, track), map (discovered places, fast travel), notes (terminal
#          entries you've read) and the workbench
#   RADIO  and SYS (saves, graphics)
# The game pauses while it is open.
extends PanelContainer

const GREEN := Color(0.55, 1.0, 0.6)
const BRIGHT := Color(0.85, 1.0, 0.85)
const DIM := Color(0.35, 0.7, 0.42)
const AMBERC := Color(1.0, 0.9, 0.55)
const BAD := Color(1.0, 0.5, 0.4)
const SECTIONS := {"STAT": ["STATUS", "S.P.E.C.I.A.L.", "PERKS", "GENERAL"], "INV": ["WEAPONS", "APPAREL", "AID", "AMMO", "MISC", "QUEST"],
	"DATA": ["QUESTS", "MAP", "FACTIONS", "PARTY", "NOTES", "VOX", "CRAFT", "GUNSMITH"], "RADIO": ["RADIO"], "SYS": ["SYSTEM"]}
const INV_CAT := {"WEAPONS": "weapon", "APPAREL": "armor", "AID": "aid", "AMMO": "ammo", "MISC": "junk", "QUEST": "quest"}
# the old single-word page names still open the right place
const ALIAS := {"STATS": "STATUS", "ITEMS": "WEAPONS", "SPECIAL": "S.P.E.C.I.A.L."}
var section_bar: HBoxContainer
var page_bar: HBoxContainer
var header: Label
var header_bars: HBoxContainer
var footer: Label
var body: Control
var section := "STAT"
var current := "STATUS"
var last_page := {}
var item_cat := "weapon"
var selected := ""
var sel_quest := ""
var sel_note := ""
var sel_perk := ""
var sort_by := "name"
var map_tex: Texture2D
const MAP_PATH := "res://data/map_detail.png"
static func preload_map() -> void:
	if Game.area == "world" and ResourceLoader.exists(MAP_PATH) and ResourceLoader.load_threaded_get_status(MAP_PATH) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(MAP_PATH, "", true)
var at_bench := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 20
	offset_top = 14
	offset_right = -20
	offset_bottom = -14
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.015, 0.05, 0.025, 1.0)
	sb.border_color = Color(0.3, 0.8, 0.4)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)
	var th := Theme.new()
	th.set_color("font_color", "Label", GREEN)
	th.set_color("font_color", "Button", GREEN)
	th.set_color("font_hover_color", "Button", BRIGHT)
	th.set_color("font_pressed_color", "Button", Color(0.02, 0.1, 0.04))
	th.set_color("font_disabled_color", "Button", Color(0.25, 0.45, 0.3))
	var bn := StyleBoxFlat.new()
	bn.bg_color = Color(0.04, 0.14, 0.07)
	bn.border_color = Color(0.2, 0.5, 0.28)
	bn.set_border_width_all(1)
	bn.set_corner_radius_all(4)
	bn.set_content_margin_all(7)
	var bp := bn.duplicate()
	bp.bg_color = Color(0.45, 0.9, 0.5)
	var bd := bn.duplicate()
	bd.bg_color = Color(0.03, 0.08, 0.04)
	th.set_stylebox("normal", "Button", bn)
	th.set_stylebox("hover", "Button", bn)
	th.set_stylebox("pressed", "Button", bp)
	th.set_stylebox("disabled", "Button", bd)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_font_size("font_size", "Button", 19)
	th.set_font_size("font_size", "Label", 18)
	var pf := StyleBoxFlat.new()
	pf.bg_color = GREEN
	pf.set_corner_radius_all(2)
	var pb := StyleBoxFlat.new()
	pb.bg_color = Color(0.05, 0.16, 0.08)
	pb.set_corner_radius_all(2)
	th.set_stylebox("fill", "ProgressBar", pf)
	th.set_stylebox("background", "ProgressBar", pb)
	theme = th
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	# header: who you are and how you're doing
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	v.add_child(hrow)
	header = Label.new()
	header.add_theme_font_size_override("font_size", 17)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(header)
	header_bars = HBoxContainer.new()
	header_bars.add_theme_constant_override("separation", 10)
	hrow.add_child(header_bars)
	var close := Button.new()
	close.text = "X"
	close.custom_minimum_size = Vector2(56, 40)
	close.pressed.connect(func(): Game.main.hud.toggle_pip())
	hrow.add_child(close)
	section_bar = HBoxContainer.new()
	section_bar.add_theme_constant_override("separation", 6)
	v.add_child(section_bar)
	for sname in SECTIONS:
		var b := Button.new()
		b.text = sname
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(func(): _open_section(sname))
		section_bar.add_child(b)
	page_bar = HBoxContainer.new()
	page_bar.add_theme_constant_override("separation", 6)
	v.add_child(page_bar)
	var rule := ColorRect.new()
	rule.color = Color(0.3, 0.8, 0.4, 0.6)
	rule.custom_minimum_size = Vector2(0, 2)
	v.add_child(rule)
	body = MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	footer = Label.new()
	footer.add_theme_font_size_override("font_size", 15)
	footer.add_theme_color_override("font_color", DIM)
	v.add_child(footer)
	# scanlines over everything
	var scan := ColorRect.new()
	scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){float l=step(.5,fract(FRAGCOORD.y*.5));COLOR=vec4(0.,0.,0.,l*.10+.02*sin(TIME*2.+FRAGCOORD.y*.01));}"
	sm.shader = sh
	scan.material = sm
	add_child(scan)
	visible = false

func open() -> void:
	visible = true
	show_tab(current)

func _open_section(sname: String) -> void:
	show_tab(last_page.get(sname, SECTIONS[sname][0]))

func _section_of(page: String) -> String:
	for sname in SECTIONS:
		if page in SECTIONS[sname]:
			return sname
	return "STAT"

func show_tab(t: String) -> void:
	t = ALIAS.get(t, t)
	# re-showing the same page (picking an item, spending a point) keeps every list where you had scrolled it
	var keep: Array = []
	if t == current:
		for sc in body.find_children("*", "ScrollContainer", true, false):
			keep.append((sc as ScrollContainer).scroll_vertical)
	if not keep.is_empty():
		_restore_scroll.call_deferred(keep)
	if _section_of(t) == "STAT" and not t in SECTIONS.STAT:
		t = "STATUS"
	current = t
	section = _section_of(t)
	last_page[section] = t
	if INV_CAT.has(t):
		if item_cat != INV_CAT[t]:
			selected = ""
		item_cat = INV_CAT[t]
	for b in section_bar.get_children():
		(b as Button).modulate = Color(1, 1, 1) if (b as Button).text == section else Color(0.55, 0.55, 0.55)
	for c in page_bar.get_children():
		c.queue_free()
	var pages: Array = SECTIONS[section]
	if pages.size() > 1:
		for pg in pages:
			var b := Button.new()
			var n := ""
			if INV_CAT.has(pg):
				var k: int = Game.inv.keys().filter(func(x): return String(Game.item(x).get("t", "junk")) == INV_CAT[pg]).size()
				n = " (%d)" % k
			b.text = pg + n
			b.flat = pg != t
			b.add_theme_font_size_override("font_size", 16)
			b.custom_minimum_size = Vector2(0, 36)
			b.pressed.connect(func(): show_tab(pg))
			page_bar.add_child(b)
	_refresh_header()
	for c in body.get_children():
		c.queue_free()
	match t:
		"STATUS": _status()
		"S.P.E.C.I.A.L.": _special()
		"PERKS": _perks()
		"GENERAL": _general()
		"WEAPONS", "APPAREL", "AID", "AMMO", "MISC", "QUEST": _items()
		"QUESTS": _quests()
		"MAP": _map()
		"NOTES": _notes()
		"VOX": _vox()
		"FACTIONS": _factions()
		"PARTY": _party()
		"CRAFT": _craft()
		"GUNSMITH": _gunsmith()
		"RADIO": _radio()
		"SYSTEM": _system()

func _refresh_header() -> void:
	header.text = "%s   LVL %d   CHITS %d   DAY %d  %s" % [Game.player_name.to_upper(), Game.level, Game.caps, Game.day, _clock()]
	for c in header_bars.get_children():
		c.queue_free()
	# (build 83) never over the most you can have, even opened before your first step
	Game.hp = minf(Game.hp, Game.hp_max)
	Game.ap = minf(Game.ap, Game.ap_max)
	for b in [["HP", Game.hp, Game.hp_max, GREEN], ["AP", Game.ap, Game.ap_max, Color(0.5, 0.9, 1.0)], ["XP", Game.xp, Game.xp_need(), AMBERC]]:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		header_bars.add_child(box)
		var l := Label.new()
		l.text = "%s %d/%d" % [b[0], int(b[1]), int(b[2])]
		l.add_theme_font_size_override("font_size", 15)
		box.add_child(l)
		box.add_child(_bar(float(b[1]), float(b[2]), b[3], 70))
	var place := _where()
	footer.text = "WEIGHT %.0f / %.0f    %s    %s" % [Game.carry_now(), Game.carry_max(), place, "RADIO ON" if Game.main.radio_on else ""]

func _clock() -> String:
	var tod := float(Game.time) * 24.0
	return "%02d:%02d" % [int(tod) % 24, int(fmod(tod, 1.0) * 60.0)]

func _where() -> String:
	if Game.area == "vault":
		return "HAVEN 12"
	if Game.area == "khole":
		return "???"
	if Game.area == "dream":
		return "MERIDIAN, 1923"
	if Game.area == "cells":
		var i := Game.cell_at(Game.player.global_position.x, Game.player.global_position.z)
		return Game.cell_name(i).to_upper() if i >= 0 else "INDOORS"
	var best := ""
	var bd := 1e9
	var pp: Vector3 = Game.player.global_position
	for k in Game.DB.locs:
		var L: Dictionary = Game.DB.locs[k]
		var d := Vector2(float(L.x) - pp.x, float(L.z) - pp.z).length()
		if d < bd:
			bd = d
			best = String(L.name)
	return ("NEAR " if bd > 60.0 else "") + best.to_upper()

func _bar(v: float, mx: float, col: Color, w := 160.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.max_value = maxf(mx, 0.001)
	pb.value = v
	pb.custom_minimum_size = Vector2(w, 12)
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := StyleBoxFlat.new()
	f.bg_color = col
	f.set_corner_radius_all(2)
	pb.add_theme_stylebox_override("fill", f)
	return pb

func _restore_scroll(keep: Array) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var scs := body.find_children("*", "ScrollContainer", true, false)
	for i in mini(keep.size(), scs.size()):
		(scs[i] as ScrollContainer).scroll_vertical = int(keep[i])

# (build 43) dragging a list is DragScroll's, for every list in the game; a drag never counts as a tap
func _tap_ok() -> bool:
	return DragScroll.tap_ok()

func _scroll(parent: Node = null) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(parent if parent else body).add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	return v

# a list on the left, a detail pane on the right
func _split(ratio := 1.0) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	body.add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = ratio
	h.add_child(left)
	var sep := ColorRect.new()
	sep.color = Color(0.3, 0.8, 0.4, 0.35)
	sep.custom_minimum_size = Vector2(2, 0)
	h.add_child(sep)
	var right := _scroll(h)
	return [left, right]

func _label(parent: Node, t: String, size := 18, col := GREEN) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	# a label sitting in a row must not wrap: in a row it has no width of its own and breaks after every letter
	l.autowrap_mode = TextServer.AUTOWRAP_OFF if parent is HBoxContainer else TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func _title(parent: Node, t: String) -> void:
	var l := _label(parent, t, 20, BRIGHT)
	l.uppercase = true

func _row(parent: Node, k: String, v: String, col := GREEN) -> HBoxContainer:
	var r := HBoxContainer.new()
	parent.add_child(r)
	var a := _label(r, k, 17, DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.autowrap_mode = TextServer.AUTOWRAP_OFF
	var b := _label(r, v, 17, col)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return r

func _button(parent: Node, t: String, f: Callable, w := 0.0, disabled := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(w, 46)
	b.disabled = disabled
	b.pressed.connect(func():
		if _tap_ok():
			f.call())
	parent.add_child(b)
	return b

func _list_button(parent: Node, t: String, on: bool, f: Callable) -> Button:
	var b := Button.new()
	b.text = ("> " if on else "  ") + t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 42)
	b.clip_text = true
	if on:
		b.add_theme_color_override("font_color", AMBERC)
	b.pressed.connect(func():
		if _tap_ok():
			f.call())
	parent.add_child(b)
	return b

# ---------------------------------------------------------------- STAT: STATUS
func _status() -> void:
	var lr := _split(1.0)
	# (build 111) you, as it sees you
	var fig := ItemPic.figure(Game.hp / maxf(1.0, Game.hp_max), clampf(Game.rad / 100.0, 0.0, 1.0))
	fig.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hs := (lr[0] as Control).get_parent()
	hs.add_child(fig)
	hs.move_child(fig, 0)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	_title(L, "Condition")
	var hb := HBoxContainer.new()
	L.add_child(hb)
	_label(hb, "HEALTH  %d / %d" % [Game.hp, Game.hp_max], 18).custom_minimum_size = Vector2(190, 0)
	hb.add_child(_bar(Game.hp, Game.hp_max, GREEN, 200))
	var ab := HBoxContainer.new()
	L.add_child(ab)
	_label(ab, "ACTION  %d / %d" % [Game.ap, Game.ap_max], 18).custom_minimum_size = Vector2(190, 0)
	ab.add_child(_bar(Game.ap, Game.ap_max, Color(0.5, 0.9, 1.0), 200))
	var rb := HBoxContainer.new()
	L.add_child(rb)
	var rlvl := "none" if Game.rad < 1 else ("minor" if Game.rad < 25 else ("advanced" if Game.rad < 60 else "critical"))
	_label(rb, "RADS  %d  (%s)" % [Game.rad, rlvl], 18, GREEN if Game.rad < 25 else (AMBERC if Game.rad < 60 else BAD)).custom_minimum_size = Vector2(190, 0)
	rb.add_child(_bar(Game.rad, 100.0, Color(0.9, 0.85, 0.2), 200))
	if Game.rad >= 1.0:
		_label(L, "Radiation is costing you %d maximum health. Rad Flush clears it; a roof keeps the storms off." % floori(Game.rad * 0.4), 16, DIM)
	_row(L, "Damage resistance", "%d" % int(Game.armor_dr() + float(Game.fx().dr)))
	_row(L, "Carrying", "%.0f / %.0f lbs" % [Game.carry_now(), Game.carry_max()], GREEN if Game.carry_now() <= Game.carry_max() else BAD)
	_title(L, "Equipped")
	var wi := Game.item(Game.weapon)
	_row(L, "Weapon", Game.iname(Game.weapon) if Game.weapon != "" else "Fists")
	if wi.has("dmg"):
		_row(L, "  Damage per hit", "%.0f" % Game.player.weapon_damage())
		if wi.has("mag"):
			_row(L, "  Rounds", "%d in the gun, %d carried" % [Game.mag, Game.reserve])
	_row(L, "Apparel", Game.iname(Game.armor) if Game.armor != "" else "Nothing")
	_title(R, "Effects")
	var any := false
	var bnames := {"dr": "Numb (damage resistance)", "rad": "Lead Tabs (radiation)", "melee": "Rotgut (melee)", "luck": "Lucky Sour (luck)", "ap": "Prickly Pop (action points)"}
	for k in Game.buffs:
		any = true
		_row(R, bnames.get(k, k), "%ds left" % int(Game.buffs[k].t), AMBERC)
	var DR: Dictionary = Game.L.get("consts", {}).get("DRUGS", {})
	for k in Game.drugs:
		any = true
		var d: Dictionary = Game.drugs[k]
		var D: Dictionary = DR.get(k, {})
		var left := (float(D.get("crash", {}).get("dur", 0)) if d.crash else float(D.get("dur", 0))) - float(d.age)
		_row(R, String(D.get("n", k)) + (" (crash)" if d.crash else ""), "%ds" % maxi(0, int(left)), BAD if d.crash else AMBERC)
		if D.has("stats") and not d.crash:
			var parts := []
			for st in D.stats:
				parts.append("%s %+d" % [String(Game.DB.statinfo.get(st, [st])[0]), int(D.stats[st])])
			_label(R, "   " + ", ".join(parts), 15, DIM)
	for k in Game.addict:
		any = true
		_row(R, "Addicted: " + String(DR.get(k, {}).get("n", k)), "slower, shakier" if not Game.drugs.has(k) else "fed", BAD)
	if not any:
		_label(R, "Nothing in your system. Clean as a whistle.", 16, DIM)
	_title(R, "Companions")
	if Game.main.party.is_empty():
		_label(R, "You travel alone.", 16, DIM)
	for pm in Game.main.party:
		var box := VBoxContainer.new()
		R.add_child(box)
		var top := HBoxContainer.new()
		box.add_child(top)
		var nl := _label(top, String(pm.comp.get("n", pm.id)) + ("  — DOWN" if pm.down > 0.0 else ("  — waiting" if pm.cstate == "wait" else "  — following")), 18, BRIGHT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(_bar(pm.hp, float(pm.comp.get("hp", 100)), GREEN, 120))
		var cmds := HBoxContainer.new()
		box.add_child(cmds)
		var pid := String(pm.id)
		_button(cmds, "FOLLOW" if pm.cstate == "wait" else "WAIT HERE", func():
			Game.main.party_cmd(pid, "follow" if pm.cstate == "wait" else "wait")
			show_tab("STATUS"), 150)
		_button(cmds, "PART WAYS", func():
			Game.main.dismiss(pid)
			show_tab("STATUS"), 150)

# ---------------------------------------------------------------- STAT: S.P.E.C.I.A.L.
func _special() -> void:
	var lr := _split(1.15)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	if Game.points > 0:
		_label(L, "%d point%s to spend" % [Game.points, "s" if Game.points > 1 else ""], 19, AMBERC)
	var derived := {
		"might": "Carry %.0f lbs, melee damage %+d%%" % [Game.carry_max(), (int(Game.stats.might) - 5) * 7],
		"agility": "%d action points" % int(Game.ap_max),
		"endurance": "%d maximum health" % int(Game.hp_max),
		"aim": "Firearm damage %+d%%" % ((int(Game.stats.aim) - 5) * 5),
		"luck": "%d%% chance of a critical hit" % maxi(0, 3 + int(Game.stats.luck) - 5),
		"charm": "Better prices from traders; new things to say",
		"intellect": "Experience %+d%%, healing from medicine %+d%%" % [(int(Game.stats.get("intellect", 5)) - 5) * 5, (int(Game.stats.get("intellect", 5)) - 5) * 4],
	}
	for k in Game.SPECIAL:
		var info: Array = Game.DB.statinfo.get(k, [k.to_upper(), ""])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		L.add_child(row)
		var b := Button.new()
		b.text = String(info[0])
		b.custom_minimum_size = Vector2(170, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			sel_perk = k
			show_tab("S.P.E.C.I.A.L."))
		row.add_child(b)
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 3)
		pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pips)
		for i in 10:
			var r := ColorRect.new()
			r.custom_minimum_size = Vector2(14, 20)
			r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.color = GREEN if i < int(Game.stats.get(k, 5)) else Color(0.08, 0.2, 0.1)
			pips.add_child(r)
		_label(row, str(int(Game.stats[k])), 20, BRIGHT).custom_minimum_size = Vector2(28, 0)
		if Game.points > 0 and int(Game.stats[k]) < 10:
			_button(row, "+", func():
				Game.points -= 1
				Game.stats[k] = int(Game.stats[k]) + 1
				Game.stats_changed.emit()
				sel_perk = k
				show_tab("S.P.E.C.I.A.L."), 50)
	var k2: String = sel_perk if sel_perk in derived else "might"
	var inf: Array = Game.DB.statinfo.get(k2, [k2.to_upper(), ""])
	_title(R, String(inf[0]))
	_label(R, String(inf[1]) + ".", 18)
	_label(R, "Right now: " + String(derived[k2]) + ".", 18, AMBERC)
	_label(R, "\nStats rise by one point each level. Chems raise them for a while (and take it back when they wear off).", 16, DIM)

# ---------------------------------------------------------------- STAT: PERKS
func _perks() -> void:
	var lr := _split(1.0)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	var perks: Dictionary = Game.L.get("consts", {}).get("PERKS", Game.DB.get("perks", {}))
	_label(L, ("%d perk%s to choose" % [Game.perk_pts, "s" if Game.perk_pts > 1 else ""]) if Game.perk_pts > 0 else "A new perk every second level.", 17, AMBERC if Game.perk_pts > 0 else DIM)
	_title(L, "Yours")
	var mine := perks.keys().filter(func(p): return Game.perks.has(p))
	if mine.is_empty():
		_label(L, "None yet.", 16, DIM)
	for pk in mine:
		_list_button(L, String(perks[pk].get("n", pk)), pk == sel_perk, func():
			sel_perk = pk
			show_tab("PERKS"))
	_title(L, "Available")
	for pk in perks:
		if Game.perks.has(pk):
			continue
		var lv := int(perks[pk].get("lvl", 0))
		_list_button(L, String(perks[pk].get("n", pk)) + ("  (level %d)" % lv if lv > Game.level else ""), pk == sel_perk, func():
			sel_perk = pk
			show_tab("PERKS"))
	if not perks.has(sel_perk) or Game.perks.has(sel_perk) and not mine.has(sel_perk):
		sel_perk = ""
		for pk in perks:
			if not Game.perks.has(pk):
				sel_perk = String(pk)
				break
	if not perks.has(sel_perk):
		_label(R, "Choose a perk to read about it.", 17, DIM)
		return
	var d: Dictionary = perks[sel_perk]
	_title(R, String(d.get("n", sel_perk)))
	_label(R, String(d.get("d", "")), 18)
	var need := int(d.get("lvl", 0))
	if Game.perks.has(sel_perk):
		_label(R, "\nYou have this perk.", 17, AMBERC)
	elif Game.level < need:
		_label(R, "\nNeeds level %d." % need, 17, DIM)
	else:
		var pid := sel_perk
		_button(R, "TAKE THIS PERK" if Game.perk_pts > 0 else "NO PERK POINTS", func():
			Game.perk_pts -= 1
			Game.perks[pid] = 1
			Sfx.play("o_levelup", -6.0)
			Game.stats_changed.emit()
			show_tab("PERKS"), 0, Game.perk_pts <= 0)

# ---------------------------------------------------------------- STAT: GENERAL
func _general() -> void:
	var lr := _split(1.0)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	_title(L, "Record")
	_row(L, "Days in the wastes", str(Game.day))
	_row(L, "Level", "%d  (%d / %d XP)" % [Game.level, Game.xp, Game.xp_need()])
	_row(L, "Karma", "%d — %s" % [Game.karma, Game.karma_title(Game.karma)], GREEN if Game.karma >= 0 else BAD)
	var qd := 0
	var qa := 0
	for q in Game.quests:
		if Game.quests[q].done:
			qd += 1
		else:
			qa += 1
	_row(L, "Quests completed", str(qd))
	_row(L, "Quests underway", str(qa))
	_row(L, "Places discovered", "%d / %d" % [Game.discovered.size(), Game.DB.locs.size()])
	var reads := 0
	for k in Game.DB.lore:
		if Game.flags.has("read_" + k):
			reads += 1
	_row(L, "Terminal entries read", "%d / %d" % [reads, Game.DB.lore.size()])
	_row(L, "Broadcasts heard", str(Game.flags.get("heard", []).size()))
	_row(L, "Trips through the floor", str(int(Game.flags.get("kholes", 0))))
	_row(L, "Chits", str(Game.caps))
	_title(R, "Kills")
	var total := 0
	var ks: Array = Game.kills.keys()
	ks.sort_custom(func(a, b): return int(Game.kills[a]) > int(Game.kills[b]))
	for k in ks:
		total += int(Game.kills[k])
	_row(R, "Total", str(total), AMBERC)
	for k in ks:
		var nm := String(Game.region.etypes.get(k, {}).get("name", k)).capitalize()
		_row(R, nm, str(int(Game.kills[k])))
	if ks.is_empty():
		_label(R, "Nothing yet.", 16, DIM)

# ---------------------------------------------------------------- INV
func _sorted_ids() -> Array:
	var ids: Array = Game.inv.keys().filter(func(k): return String(Game.item(k).get("t", "junk")) == item_cat)
	match sort_by:
		"weight": ids.sort_custom(func(a, b): return float(Game.item(a).get("w", 0)) > float(Game.item(b).get("w", 0)))
		"value": ids.sort_custom(func(a, b): return float(Game.item(a).get("v", 0)) > float(Game.item(b).get("v", 0)))
		"damage": ids.sort_custom(func(a, b): return float(Game.item(a).get("dmg", Game.item(a).get("dr", Game.item(a).get("heal", 0)))) > float(Game.item(b).get("dmg", Game.item(b).get("dr", Game.item(b).get("heal", 0)))))
		_: ids.sort_custom(func(a, b): return Game.iname(a) < Game.iname(b))
	return ids

func _items() -> void:
	var lr := _split(1.0)
	var L: VBoxContainer = lr[0]
	var R: VBoxContainer = lr[1]
	var top := HBoxContainer.new()
	L.add_child(top)
	var w := 0.0
	for k in Game.inv:
		if String(Game.item(k).get("t", "junk")) == item_cat:
			w += float(Game.item(k).get("w", 0)) * Game.count(k)
	var wl := _label(top, "%.1f lbs here" % w, 16, DIM)
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var order := ["name", "damage", "value", "weight"]
	_button(top, "SORT: " + sort_by.to_upper(), func():
		sort_by = order[(order.find(sort_by) + 1) % order.size()]
		show_tab(current), 170)
	var list := _scroll(L)
	var ids := _sorted_ids()
	if ids.is_empty():
		_label(list, "Nothing here.", 17, DIM)
	if selected == "" and not ids.is_empty():
		selected = ids[0]
	for id in ids:
		var it := Game.item(id)
		var mark := ""
		if id == Game.weapon or id == Game.armor:
			mark = "  [E]"
		var extra := ""
		if it.has("dmg"):
			extra = "   DMG %d" % int(it.dmg)
		elif it.has("dr"):
			extra = "   DR %d" % int(it.dr)
		elif it.has("heal"):
			extra = "   +%d HP" % int(it.heal)
		var b := _list_button(list, Game.iname(id) + (" (" + str(Game.count(id)) + ")" if Game.count(id) > 1 else "") + mark + extra, id == selected, func():
			selected = id
			show_tab(current))
		ItemPic.on(b, id)
		b.custom_minimum_size.y = 50
		if id == Game.weapon or id == Game.armor:
			b.add_theme_color_override("font_color", BRIGHT if id != selected else AMBERC)
		# (build 37) stolen goods read in red, with how many of them are
		var sn := Game.stolen_n(id)
		if sn > 0:
			b.text += "   STOLEN" + (" %d" % sn if Game.count(id) > 1 else "")
			b.add_theme_color_override("font_color", Color(1.0, 0.38, 0.32))
	if selected == "" or not Game.has(selected):
		_label(R, "Carrying %.0f / %.0f lbs" % [Game.carry_now(), Game.carry_max()], 17, DIM)
		return
	_item_card(R, selected)

# compare a number with what's equipped: green if better, red if worse
func _cmp(parent: Node, k: String, v: float, eq, fmt := "%.0f", higher_better := true) -> void:
	var txt := fmt % v
	var col := GREEN
	if eq != null and absf(v - float(eq)) > 0.001:
		var better: bool = (v > float(eq)) == higher_better
		txt += "  (%s%s)" % ["+" if v > float(eq) else "-", fmt % absf(v - float(eq))]
		col = GREEN if better else BAD
	_row(parent, k, txt, col)

func _item_card(R: VBoxContainer, id: String) -> void:
	var it := Game.item(id)
	var t := String(it.get("t", ""))
	# (build 111) the thing itself, turning, with its name and what's said of it alongside
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 14)
	R.add_child(hr)
	hr.add_child(ItemPic.big(id))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(hv)
	_title(hv, Game.iname(id) + ("  +%d" % int(Game.upgrades[id]) if int(Game.upgrades.get(id, 0)) > 0 else ""))
	_label(hv, String(it.get("desc", "")), 17)
	if t == "weapon":
		var eq := Game.item(Game.weapon) if Game.weapon != "" and Game.weapon != id else {}
		var dps := func(x: Dictionary) -> float:
			return float(x.get("dmg", 0)) * float(x.get("pellets", 1)) / maxf(0.05, float(x.get("rof", 0.5)))
		_cmp(R, "Damage", float(it.get("dmg", 0)) * float(it.get("pellets", 1)), (float(eq.get("dmg", 0)) * float(eq.get("pellets", 1))) if not eq.is_empty() else null)
		_cmp(R, "Damage per second", dps.call(it), dps.call(eq) if not eq.is_empty() else null)
		_cmp(R, "Shots per second", 1.0 / maxf(0.05, float(it.get("rof", 0.5))), (1.0 / maxf(0.05, float(eq.get("rof", 0.5)))) if not eq.is_empty() else null, "%.1f")
		if it.has("range"):
			_cmp(R, "Range", float(it.range), eq.get("range") if not eq.is_empty() else null, "%.0f m")
		if it.has("spread"):
			_cmp(R, "Accuracy", 100.0 - float(it.spread) * 600.0, (100.0 - float(eq.spread) * 600.0) if eq.has("spread") else null, "%.0f")
		if it.has("mag"):
			_cmp(R, "Magazine", float(it.mag), eq.get("mag") if not eq.is_empty() else null)
			var am := []
			for v in Ammo.variants(String(it.get("ammo", ""))):
				if Game.count(v) > 0 or v == String(it.get("ammo", "")):
					am.append("%s %d" % [Game.iname(v), Game.count(v)])
			_row(R, "Ammunition", ", ".join(am))
		_row(R, "Type", String(it.get("kind", "")).capitalize())
	elif t == "armor":
		var eqa := Game.item(Game.armor) if Game.armor != "" and Game.armor != id else {}
		_cmp(R, "Damage resistance", float(it.get("dr", 0)), eqa.get("dr", 0) if Game.armor != "" and Game.armor != id else null)
	elif t == "aid":
		if it.has("heal"):
			_row(R, "Heals", "+%d HP" % int(it.heal))
		var D: Dictionary = Game.L.get("consts", {}).get("DRUGS", {}).get(id, {})
		if not D.is_empty():
			_row(R, "Lasts", "%ds" % int(D.get("dur", 0)))
			_row(R, "Addiction risk", "%d%%" % int(float(D.get("addict", 0)) * 100.0), BAD if float(D.get("addict", 0)) > 0.1 else GREEN)
			if D.has("stats"):
				for st in D.stats:
					_row(R, String(Game.DB.statinfo.get(st, [st])[0]), "%+d" % int(D.stats[st]))
	_row(R, "Weight", "%s lbs" % Game.num(it.get("w", 0)))
	_row(R, "Value", "%s chits" % Game.num(it.get("v", 0)))
	if Game.count(id) > 1:
		_row(R, "Carried", str(Game.count(id)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	R.add_child(row)
	var equipped: bool = id == Game.weapon or id == Game.armor
	if it.has("note"):
		_button(row, "READ", func():
			Game.use_item(id), 120)
	if t in ["weapon", "armor", "aid"] and not equipped:
		var u := "EQUIP" if t != "aid" else (("READIED" if Game.nade == id else "READY") if it.get("throw", false) else "USE")
		_button(row, u, func():
			Game.use_item(id)
			show_tab(current), 130)
		if Game.can_ready(id):
			_button(row, "ON CHEM BUTTON" if Game.chem == id else "READY", func():
				Game.chem = "" if Game.chem == id else id
				Game.msg((Game.iname(id) + " is on the CHEM button.") if Game.chem == id else "CHEM button cleared.")
				Game.stats_changed.emit()
				show_tab(current), 180)
	if equipped:
		_label(row, "Equipped", 17, AMBERC)
		_button(row, "UNEQUIP", func():
			Game.unequip(id)
			show_tab(current), 140)
	# (build 26) dropped things land on the ground in front of you, where you can see them and pick them up again
	if t != "quest":
		_button(row, "DROP", func():
			Game.drop_item(id, 1)
			if not Game.has(id):
				selected = ""
			show_tab(current), 110)
		if Game.count(id) > 1:
			_button(row, "DROP ALL", func():
				Game.drop_item(id, Game.count(id))
				selected = ""
				show_tab(current), 140)

# ---------------------------------------------------------------- DATA: QUESTS
var quest_history := false
func _quests() -> void:
	var lr := _split(0.9)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	var active := []
	var done := []
	for q in Game.quests:
		# a quest whose last stage is behind it counts as finished even if nothing marked it so
		var over: bool = Game.quests[q].done or Game.stage(q) >= (Game.qdef(q).get("stages", []) as Array).size()
		(done if over else active).append(q)
	# ACTIVE and HISTORY are separate lists now (build 17): finished quests leave the active list for the history
	var tabs := HBoxContainer.new()
	L.add_child(tabs)
	for k in ["ACTIVE", "HISTORY"]:
		var on: bool = (k == "HISTORY") == quest_history
		var tb := _list_button(tabs, "%s (%d)" % [k, active.size() if k == "ACTIVE" else done.size()], on, func():
			quest_history = k == "HISTORY"
			sel_quest = ""
			show_tab("QUESTS"))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if quest_history:
		active = []
	else:
		done = []
	active.sort_custom(func(a, b): return int(Game.qdef(a).get("main", false)) > int(Game.qdef(b).get("main", false)))
	if sel_quest == "" or not Game.quests.has(sel_quest) or (quest_history and not sel_quest in done) or (not quest_history and not sel_quest in active):
		if quest_history:
			sel_quest = String(done[done.size() - 1]) if not done.is_empty() else ""
		else:
			sel_quest = String(Game.flags.get("track", active[0] if not active.is_empty() else ""))
			if not sel_quest in active:
				sel_quest = String(active[0]) if not active.is_empty() else ""
	if not quest_history:
		_title(L, "Active")
	if active.is_empty() and not quest_history:
		_label(L, "No active quests. Talk to people.", 16, DIM)
	for q in active:
		var tracked: bool = Game.flags.get("track") == q
		var b := _list_button(L, ("◆ " if tracked else "") + String(Game.qdef(q).t) + ("  [MAIN]" if Game.qdef(q).get("main", false) else ""), q == sel_quest, func():
			sel_quest = q
			show_tab("QUESTS"))
		if tracked and q != sel_quest:
			b.add_theme_color_override("font_color", AMBERC)
	if quest_history:
		_title(L, "Quest history")
		if done.is_empty():
			_label(L, "Nothing finished yet.", 16, DIM)
	done.reverse()
	for q in done:
		var failed: bool = Game.quests[q].get("failed", false)
		var b := _list_button(L, ("✗ " if failed else "✓ ") + String(Game.qdef(q).get("t", q)) + ("  [FAILED]" if failed else ""), q == sel_quest, func():
			sel_quest = q
			show_tab("QUESTS"))
		if q != sel_quest:
			b.add_theme_color_override("font_color", DIM)
	if sel_quest == "":
		return
	var d: Dictionary = Game.qdef(sel_quest)
	var finished: bool = Game.quests[sel_quest].done or Game.stage(sel_quest) >= (d.get("stages", []) as Array).size()
	_title(R, String(d.get("t", sel_quest)))
	if d.get("main", false):
		_label(R, "Main quest", 15, AMBERC)
	if d.has("desc"):
		_label(R, Game.subst(Game.vm.to_str(Game.vm.val(d.desc, [Game.G]))), 17)
	_label(R, "LOG", 17, BRIGHT)
	var stages: Array = d.get("stages", [])
	var cur := Game.stage(sel_quest)
	for i in stages.size():
		if i > cur and not finished:
			break
		var txt := Game.subst(Game.vm.to_str(Game.vm.val(stages[i].get("txt", ""), [Game.G])))
		var now: bool = i == cur and not finished
		_label(R, ("► " if now else "✓ ") + txt, 17, BRIGHT if now else DIM)
	if finished and Game.quests[sel_quest].get("failed", false):
		_label(R, "✗ Failed.", 17, Color(0.9, 0.4, 0.3))
	elif finished:
		_label(R, "✓ Done.", 17, AMBERC)
	var rw: Dictionary = d.get("reward", {})
	if not rw.is_empty():
		var parts := []
		if rw.has("xp"):
			parts.append("%s XP" % Game.num(rw.xp))
		if rw.has("caps"):
			parts.append("%s chits" % Game.num(rw.caps))
		for k in rw:
			if not k in ["xp", "caps", "karma"] and Game.DB.items.has(k):
				parts.append(Game.iname(k))
		if not parts.is_empty():
			_label(R, "Reward: " + ", ".join(parts), 16, DIM)
	if not finished:
		if Game.flags.get("track") == sel_quest and Game.player:
			var places := Game.quest_targets()
			var dirs := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
			for i in places.size():
				var delta: Vector3 = places[i] - Game.player.global_position
				var dv := Vector2(delta.x, delta.z)
				var di := posmod(roundi(atan2(dv.x, -dv.y) / (PI / 4.0)), 8)
				var line := ("%.0f m %s" % [dv.length(), dirs[di]]) if dv.length() >= 3.0 else "Here"
				if absf(delta.y) > 3.0 and dv.length() < 60.0:
					line += "   ·   %.0f m %s" % [absf(delta.y), "above" if delta.y > 0 else "below"]
				_label(R, (String.chr(65 + i) + "   " if places.size() > 1 else "") + line, 18, AMBERC)
			if not places.is_empty():
				_button(R, "SHOW ON MAP", func(): show_tab("MAP"))
		if Game.flags.get("track") != sel_quest:
			var qq := sel_quest
			_button(R, "TRACK THIS QUEST", func():
				Game.flags["track"] = qq
				Game.flags["track_manual"] = true
				Game.quest_changed.emit()
				show_tab("QUESTS"))
		else:
			_label(R, "Being tracked.", 16, AMBERC)

# ---------------------------------------------------------------- DATA: FACTIONS
var sel_fac := ""
func _factions() -> void:
	var F: Dictionary = Game.STORY.get("factions", {})
	if F.is_empty():
		_label(body, "No word on the valley's powers yet.", 17, DIM)
		return
	var lr := _split(0.9)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	if not F.has(sel_fac):
		sel_fac = F.keys()[0]
	for f in F:
		var r := Game.rep_of(f)
		var row := HBoxContainer.new()
		L.add_child(row)
		var b := _list_button(row, String(F[f].n), f == sel_fac, func():
			sel_fac = f
			show_tab("FACTIONS"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := _label(row, Game.rep_title(r), 16, BAD if r <= -2 else (AMBERC if r >= 6 else (GREEN if r >= 2 else DIM)))
		t.custom_minimum_size = Vector2(110, 0)
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
	var d: Dictionary = F[sel_fac]
	var rr := Game.rep_of(sel_fac)
	_title(R, String(d.n))
	_row(R, "Led by", String(d.leader))
	var hb := HBoxContainer.new()
	R.add_child(hb)
	_label(hb, "Standing: %s (%+d)" % [Game.rep_title(rr), rr], 17, AMBERC).custom_minimum_size = Vector2(240, 0)
	var bar := _bar(float(rr + 10), 20.0, BAD if rr < 0 else GREEN, 200)
	hb.add_child(bar)
	_label(R, String(d.desc), 17)
	var p = Game.flags.get("pledge")
	if p != null:
		if String(p) == sel_fac:
			_label(R, "You pledged the Meridian core to them.", 17, AMBERC)
		elif String(p) == "none" and sel_fac != "spur":
			_label(R, "You told the council you'd decide at the core.", 16, DIM)
	var effects := []
	if Game.STORY.get("vendor_faction", {}).values().has(sel_fac) and sel_fac != "dustwell":
		effects.append("Their traders' prices move with your standing (up to 15%).")
	if sel_fac == "dustwell":
		effects.append("Dustwell's traders give you better prices as your standing rises.")
	if not effects.is_empty():
		_label(R, "\n".join(effects), 15, DIM)
	_label(R, "Work done for them raises your standing; so do the promises you keep.", 15, DIM)

# ---------------------------------------------------------------- DATA: PARTY (companions and what they think of you)
const COMP_INFO := {
	"jory": ["Likes decency, keeping your word, Finch. Hates cruelty and anyone hurt who wasn't shooting.", "Loyal: hits 30% harder, 25% tougher, stays whatever your karma.", "jory_wagon"],
	"sable": ["Likes trouble, taking what you want, the Spur's tables. Hates sermons and saints.", "Loyal: hits 30% harder, 25% tougher, stays whatever your karma.", "sable_ledger"],
	"renn2": ["Likes a second chance given, Saltreach, honest work. Hates bribes, raiders and the Gulch.", "Loyal: hits 30% harder, 25% tougher, stays whatever your karma.", "old_colours"],
	"biscuit": ["Likes you. Likes everything about you. Also bones.", "A good dog. Already loyal.", "good_boy"],
}
var sel_comp := ""
func _party() -> void:
	var known: Array = []
	for id in COMP_INFO:
		if Game.main and Game.main.party.any(func(p): return p.id == id):
			known.append(id)
		elif Game.flags.has("appr_" + id) or Game.flags.has("left_" + id) or (id == "biscuit" and Game.flags.has("biscuit")):
			known.append(id)
	if known.is_empty():
		_label(body, "Nobody's walking with you yet. Jory Vance hires out at the Dry Overpass; Sable is bored at Gantry Yard; and Saltreach might lend you a deputy once it trusts one.", 17, DIM)
		return
	var lr := _split(0.9)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	if not known.has(sel_comp):
		sel_comp = known[0]
	for id in known:
		var row := HBoxContainer.new()
		L.add_child(row)
		var nm := String(Game.L.companions.get(id, {}).get("n", id))
		var b := _list_button(row, nm, id == sel_comp, func():
			sel_comp = id
			show_tab("PARTY"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var a := Game.approval(id)
		var t := _label(row, "Loyal" if Game.is_loyal(id) or id == "biscuit" else Game.approval_title(a), 16, AMBERC if Game.is_loyal(id) or id == "biscuit" else (BAD if a <= -15 else (GREEN if a >= 15 else DIM)))
		t.custom_minimum_size = Vector2(120, 0)
	var c: Dictionary = Game.L.companions.get(sel_comp, {})
	_title(R, String(c.get("n", sel_comp)))
	var with_me: bool = Game.main != null and Game.main.party.any(func(p): return p.id == sel_comp)
	var st := "Travelling with you" if with_me else ("Left you" if Game.flags.has("left_" + sel_comp) else "Back home")
	if with_me and Game.main.party_state(sel_comp) == "wait":
		st = "Waiting where you left them"
	_row(R, "Status", st)
	if sel_comp != "biscuit":
		var a := Game.approval(sel_comp)
		var hb := HBoxContainer.new()
		R.add_child(hb)
		_label(hb, "Approval: %s (%+d)" % ["Loyal" if Game.is_loyal(sel_comp) else Game.approval_title(a), a], 17, AMBERC).custom_minimum_size = Vector2(250, 0)
		hb.add_child(_bar(float(a + 100), 200.0, BAD if a < 0 else GREEN, 200))
	var info: Array = COMP_INFO[sel_comp]
	_label(R, String(info[0]), 16)
	_label(R, String(info[1]), 16, AMBERC if Game.is_loyal(sel_comp) or sel_comp == "biscuit" else DIM)
	var q := String(info[2])
	if Game.quests.has(q):
		_row(R, "Their quest", String(Game.qdef(q).get("t", q)) + ("  (done)" if Game.quests[q].done else "  (active)"))
	elif sel_comp != "biscuit":
		_label(R, "They have something on their mind. Ask them, out on the road.", 15, DIM)
	if sel_comp != "biscuit" and not Game.is_loyal(sel_comp):
		_label(R, "At 30 approval they'll open up about themselves. Talk to them.", 15, DIM)

# ---------------------------------------------------------------- DATA: NOTES
func _notes() -> void:
	var lr := _split(0.8)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	var read := []
	for k in Game.DB.lore:
		if Game.flags.has("read_" + k):
			read.append(k)
	# (build 47) the papers, logs and letters you've picked up on the way, newest first
	var found: Dictionary = Game.flags.get("notes", {})
	var fk: Array = found.keys()
	fk.sort_custom(func(a, b): return int(found[a].get("n", 0)) > int(found[b].get("n", 0)))
	_title(L, "Found")
	if fk.is_empty():
		_label(L, "Logs, letters and papers you find are kept here.", 16, DIM)
	if sel_note == "" and not fk.is_empty():
		sel_note = "found:" + String(fk[0])
	for k in fk:
		var h := String(found[k].get("h", k))
		_list_button(L, h.substr(0, 40), "found:" + String(k) == sel_note, func():
			sel_note = "found:" + String(k)
			show_tab("NOTES"))
	_title(L, "Terminal entries")
	if read.is_empty():
		_label(L, "Read terminals to keep copies here.", 16, DIM)
	if sel_note == "" and not read.is_empty():
		sel_note = read[0]
	for k in read:
		var h := String(Game.DB.lore[k].get("h", k))
		_list_button(L, h.substr(0, 40), k == sel_note, func():
			sel_note = k
			show_tab("NOTES"))
	if sel_note.begins_with("found:") and found.has(sel_note.substr(6)):
		var f: Dictionary = found[sel_note.substr(6)]
		_title(R, String(f.get("h", "")))
		_label(R, "Found on day %d" % int(f.get("day", 1)), 14, DIM)
		_label(R, String(f.get("t", "")), 16)
	elif sel_note != "" and Game.DB.lore.has(sel_note):
		var l: Dictionary = Game.DB.lore[sel_note]
		_title(R, String(l.get("h", sel_note)))
		_label(R, String(l.get("t", "")), 16)

# ---------------------------------------------------------------- VOX (build 52)
# the recordings you've picked up, newest first: play one again (it plays on while you walk), its words beside it
var sel_vox := ""
func _vox() -> void:
	var lr := _split(0.8)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = _scroll(lr[1])
	var order: Array = (Game.flags.get("vox_order", []) as Array).duplicate()
	order.reverse()
	var V: Dictionary = VoxLog.vox()
	_title(L, "Recordings")
	if order.is_empty():
		_label(L, "Vox recorders you pick up are kept here: brass and black bakelite, a green window over the wire.", 16, DIM)
		return
	if sel_vox == "" or not order.has(sel_vox):
		sel_vox = String(order[0])
	for id in order:
		var e: Dictionary = V.get(id, {})
		var on: bool = VoxLog.inst != null and VoxLog.inst.playing() == String(id)
		_list_button(L, ("> " if on else "") + String(e.get("t", id)).substr(0, 38), String(id) == sel_vox, func():
			sel_vox = String(id)
			show_tab("VOX"))
	var e2: Dictionary = V.get(sel_vox, {})
	_title(R, String(e2.get("t", sel_vox)))
	if e2.has("by"):
		_label(R, String(e2.by), 15, DIM)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	R.add_child(row)
	var on2: bool = VoxLog.inst != null and VoxLog.inst.playing() == sel_vox
	_button(row, "STOP" if on2 else "PLAY", func():
		if VoxLog.inst:
			if VoxLog.inst.playing() == sel_vox:
				VoxLog.inst.stop()
			else:
				VoxLog.inst.play(sel_vox)
		show_tab("VOX"), 130)
	var names: Dictionary = e2.get("names", {})
	for ln in e2.get("lines", []):
		var who := String(ln[0])
		var tx := String(ln[1])
		_label(R, tx if tx.begins_with("[") else String(names.get(who, who.capitalize())) + ": " + tx, 16, DIM if tx.begins_with("[") else GREEN)

# ---------------------------------------------------------------- RADIO
func _radio() -> void:
	var lr := _split(1.0)
	var L: VBoxContainer = _scroll(lr[0])
	var R: VBoxContainer = lr[1]
	_title(L, "Stations")
	for i in Game.main.STATIONS.size():
		var st: Dictionary = Game.main.STATIONS[i]
		var open: bool = Game.main.station_open(i)
		# (build 57) the dream's own station isn't listed outside it
		if st.has("area") and not open:
			continue
		var on: bool = Game.main.radio_on and Game.main.station == i
		var idx: int = i
		var b := _list_button(L, String(st.n) + ("   ON AIR" if on else ("" if open else "   (no signal)")), on, func():
			Game.main.tune(idx)
			show_tab("RADIO"))
		b.disabled = not open
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	L.add_child(row)
	_button(row, "TURN OFF" if Game.main.radio_on else "TURN ON", func():
		Game.main.set_radio(not Game.main.radio_on)
		show_tab("RADIO"), 150)
	if Game.main.radio_on:
		_button(row, "NEXT", func():
			Game.main.radio_skip()
			show_tab("RADIO"), 110)
	if Game.main.radio_on and Game.main.now_playing != "":
		_label(L, "Now playing: " + Game.main.now_playing, 17, AMBERC)
	if not Game.main.station_open(1) and Game.area != "dream":
		_label(L, "Somewhere north a transmitter is waiting for someone to fix it.", 15, DIM)
	_title(R, "Broadcasts received")
	var heard: Array = Game.flags.get("heard", [])
	if heard.is_empty():
		_label(R, "Nothing yet. Broadcasts arrive as you change the valley.", 16, DIM)
	for k in heard:
		var r: Dictionary = Game.L.radio.get(k, {})
		var bb := _list_button(R, String(r.get("h", k)), false, func():
			Game.main.hud.toggle_pip()
			Game.main.broadcast(k))

# ---------------------------------------------------------------- CRAFT
# a recipe's ingredients; the two upgrade recipes cost more each level (main.js recipeNeed)
func recipe_need(r: Dictionary) -> Variant:
	var id := String(r.get("id", ""))
	if id == "up_w":
		if Game.weapon == "":
			return null
		var l := int(Game.upgrades.get(Game.weapon, 0))
		if l >= 3:
			return null
		var n := {"scrap_metal": 2 + 2 * l, "duct_tape": 1 + l}
		if l > 0:
			n["gears"] = l
		if String(Game.item(Game.weapon).get("kind", "")) == "energy":
			n["circuit"] = 1 + l
		return n
	if id == "up_a":
		if Game.armor == "":
			return null
		var l := int(Game.upgrades.get(Game.armor, 0))
		if l >= 3:
			return null
		return {"scrap_metal": 3 + 2 * l, "duct_tape": 1 + l}
	return r.get("need", {})

func _craft() -> void:
	var v := _scroll()
	_label(v, "WORKBENCH", 21, Color(1.0, 0.92, 0.6))
	_label(v, "Tools ready." if at_bench else "You need to be at a workbench to craft. There is one in Dustwell and one in Bunker Nine.", 18, DIM)
	_label(v, "Scrap %d  ·  Tape %d  ·  Circuits %d  ·  Gears %d" % [Game.count("scrap_metal"), Game.count("duct_tape"), Game.count("circuit"), Game.count("gears")], 18)
	for r in Game.L.get("recipes", []):
		if r.has("flag") and not Game.flags.get(String(r.flag)):
			continue
		var need = recipe_need(r)
		var nm := String(r.get("n", r.get("id", "")))
		if r.get("id") == "up_w":
			nm = ("Tune " + Game.iname(Game.weapon) + "  (level %d)" % int(Game.upgrades.get(Game.weapon, 0))) if Game.weapon != "" else "Tune weapon (none equipped)"
		elif r.get("id") == "up_a":
			nm = ("Reinforce " + Game.iname(Game.armor) + "  (level %d)" % int(Game.upgrades.get(Game.armor, 0))) if Game.armor != "" else "Reinforce armor (none worn)"
		var ok: bool = need != null
		var parts := []
		if need != null:
			for k in need:
				var have := Game.count(k)
				parts.append("%s %d/%d" % [Game.iname(k), have, int(need[k])])
				if have < int(need[k]):
					ok = false
		var row := HBoxContainer.new()
		v.add_child(row)
		row.add_theme_constant_override("separation", 12)
		row.add_child(ItemPic.rect(String(r.out[0]) if r.has("out") else (Game.weapon if r.get("id") == "up_w" else Game.armor), 50))
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)
		_label(box, nm, 20, Color(0.85, 1.0, 0.85))
		_label(box, ("  ·  ".join(parts) if need != null else "Fully upgraded") + ("  —  " + String(r.d) if r.has("d") else ""), 16, DIM if ok else Color(0.75, 0.55, 0.4))
		var b := Button.new()
		b.text = "CRAFT" if r.has("out") else "UPGRADE"
		b.custom_minimum_size = Vector2(140, 50)
		b.disabled = not at_bench or not ok
		b.pressed.connect(func():
			for k in need:
				Game.take(k, int(need[k]))
			if r.has("out"):
				Game.give(String(r.out[0]), int(r.out[1]))
				Game.msg("Crafted " + String(r.n))
			else:
				var id: String = Game.weapon if r.id == "up_w" else Game.armor
				Game.upgrades[id] = int(Game.upgrades.get(id, 0)) + 1
				Game.msg(Game.iname(id) + " upgraded")
			Sfx.play("k_metal_latch", -2.0)
			Game.check_quests()
			show_tab("CRAFT"))
		row.add_child(b)

# ---------------------------------------------------------------- GUNSMITH (build 14)
# a gun you own on the left; on the right its numbers, and its six slots with the mods that fit it
var sel_gun := ""
const SLOTS := ["barrel", "receiver", "magazine", "sight", "muzzle", "stock"]
func _gunsmith() -> void:
	var lr := _split(0.8)
	var L: VBoxContainer = lr[0]
	var R: VBoxContainer = lr[1]
	var guns: Array = []
	for id in Game.inv:
		var it: Dictionary = Game.DB.items.get(id, {})
		if String(it.get("t", "")) == "weapon" and String(it.get("kind", "")) != "melee":
			guns.append(id)
	if guns.is_empty():
		_label(L, "No guns to work on.", 18, DIM)
		return
	if not sel_gun in guns:
		sel_gun = Game.weapon if Game.weapon in guns else String(guns[0])
	var sc := _scroll(L)
	for id in guns:
		var gid: String = id
		_list_button(sc, Game.iname(gid) + ("  *" if Game.mods.has(gid) else ""), gid == sel_gun, func():
			sel_gun = gid
			show_tab("GUNSMITH"))
	var base: Dictionary = Game.DB.items.get(sel_gun, {})
	var it: Dictionary = Game.item(sel_gun)
	_title(R, Game.iname(sel_gun))
	if not at_bench:
		_label(R, "Fitting parts needs a workbench (Dustwell, Bunker Nine). You can look.", 16, Color(0.85, 0.65, 0.4))
	_label(R, "Scrap %d  ·  Gears %d  ·  Circuits %d  ·  Tape %d" % [Game.count("scrap_metal"), Game.count("gears"), Game.count("circuit"), Game.count("duct_tape")], 16, DIM)
	var stat := func(nm: String, a: float, b: float, fmt: String, better_low := false) -> void:
		var col := GREEN
		if not is_equal_approx(a, b):
			col = Color(0.5, 1.0, 0.5) if ((b < a) == better_low) else Color(1.0, 0.6, 0.45)
		_row(R, nm, (fmt % b) + ("" if is_equal_approx(a, b) else ("   (was " + fmt % a + ")")), col)
	stat.call("Damage", float(base.get("dmg", 0)), float(it.get("dmg", 0)), "%.0f")
	stat.call("Shots a second", 1.0 / maxf(0.01, float(base.get("rof", 0.3))), 1.0 / maxf(0.01, float(it.get("rof", 0.3))), "%.1f")
	if base.has("mag"):
		stat.call("Magazine", float(base.get("mag", 0)), float(it.get("mag", 0)), "%.0f")
	stat.call("Spread", float(base.get("spread", 0.02)) * 1000.0, float(it.get("spread", 0.02)) * 1000.0, "%.0f", true)
	stat.call("Range", float(base.get("range", 100)), float(it.get("range", 100)), "%.0f m")
	stat.call("Reload time", 1.0, float(it.get("reload_k", 1.0)), "x%.2f", true)
	var kind := String(base.get("kind", ""))
	var M: Dictionary = Game.ARSENAL.get("mods", {})
	var fitted: Dictionary = Game.mods.get(sel_gun, {})
	for slot in SLOTS:
		var opts: Array = []
		for mid in M:
			if String(M[mid].slot) == slot and kind in M[mid].kinds:
				opts.append(mid)
		if opts.is_empty():
			continue
		_label(R, "\n" + slot.to_upper() + ":  " + (String(M[fitted[slot]].n) if fitted.has(slot) else "standard"), 18, AMBERC)
		if fitted.has(slot):
			var s2: String = slot
			_button(R, "REMOVE " + String(M[fitted[slot]].n).to_upper(), func():
				Game.strip_mod(sel_gun, s2)
				_after_mod()
				show_tab("GUNSMITH"), 0.0, not at_bench)
		for mid in opts:
			if fitted.get(slot) == mid:
				continue
			var md: Dictionary = M[mid]
			var cost: Dictionary = md.cost
			var ok := true
			var parts := []
			for k in cost:
				parts.append("%s %d/%d" % [Game.iname(k), Game.count(k), int(cost[k])])
				if Game.count(k) < int(cost[k]):
					ok = false
			_label(R, String(md.n) + "  —  " + String(md.desc), 16)
			_label(R, "  ".join(parts), 15, DIM if ok else Color(0.75, 0.55, 0.4))
			var m2: String = mid
			_button(R, "FIT " + String(md.n).to_upper(), func():
				for k in cost:
					Game.take(k, int(cost[k]))
				Game.fit_mod(sel_gun, m2)
				Sfx.play("k_metal_latch", -2.0)
				Game.msg(String(md.n) + " fitted to the " + Game.iname(sel_gun) + ".")
				_after_mod()
				show_tab("GUNSMITH"), 0.0, not (at_bench and ok))

# the gun in your hands shows its new parts straight away
func _after_mod() -> void:
	if sel_gun == Game.weapon and Game.player:
		Game.player.weapon_changed()

# ---------------------------------------------------------------- MAP
func _map_image() -> Texture2D:
	if map_tex:
		return map_tex
	# build 26 ("improve the map, make it look more detailed"): a survey map drawn once, offline, from the valley
	# itself at a metre a pixel (bake_map), shipped with the game: the hills lit from the north-west, contour lines
	# every 5 m (a heavier one every 25), the woods stippled, the lake and the pools, the roads cased, every building's
	# walls in plan
	if ResourceLoader.exists("res://data/map_detail.png") and Game.area == "world":
		# (build 99, stutter: the map page took 130 ms to open the first time) the shipped map as it's loaded, not read
		# back off the graphics chip into an image and sent up again; and it's loaded on a worker as the world comes
		# up (main._ready), so it's usually waiting already
		var t: Texture2D
		if ResourceLoader.load_threaded_get_status(MAP_PATH) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			t = ResourceLoader.load_threaded_get(MAP_PATH) as Texture2D
		if t == null:
			t = load(MAP_PATH) as Texture2D
		if t:
			map_tex = t
			return map_tex
	var cache := "user://map26_%d_%d.png" % [Game.hw, Game.hd]
	if FileAccess.file_exists(cache):
		var ci := Image.load_from_file(cache)
		if ci:
			map_tex = ImageTexture.create_from_image(ci)
			return map_tex
	var img := bake_map(2)
	img.save_png(cache)
	map_tex = ImageTexture.create_from_image(img)
	return map_tex

# the map, drawn: step is metres a pixel
static func bake_map(step := 1) -> Image:
	var W := int((Game.hw - 1) / step)
	var H := int((Game.hd - 1) / step)
	var hs := PackedFloat32Array()
	hs.resize(W * H)
	var lo := INF
	var hi := -INF
	for j in H:
		for i in W:
			var v := Game.height(Game.x0 + i * step, Game.z0 + j * step)
			hs[j * W + i] = v
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var mask: Image = (load("res://data/mask.png") as Texture2D).get_image()
	if mask.is_compressed():
		mask.decompress()
	var flora: Image = null
	if ResourceLoader.exists("res://data/flora.png"):
		flora = (load("res://data/flora.png") as Texture2D).get_image()
		if flora.is_compressed():
			flora.decompress()
	var mw := mask.get_width() - 1
	var mh := mask.get_height() - 1
	var road := func(i: int, j: int) -> bool:
		return mask.get_pixel(clampi(int(i / float(W) * mw), 0, mw), clampi(int(j / float(H) * mh), 0, mh)).r > 0.4
	var L := Vector3(-1.0, 1.6, -1.0).normalized()
	var lake: Dictionary = Game.region.get("lake", {})
	var pools: Array = Game.region.get("pools", [])
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var lo_c := Color(0.04, 0.13, 0.07)
	var hi_c := Color(0.36, 0.74, 0.42)
	for j in H:
		for i in W:
			var k := j * W + i
			var h := hs[k]
			var hx := hs[k + 1] - hs[k - 1] if i > 0 and i < W - 1 else 0.0
			var hz := hs[k + W] - hs[k - W] if j > 0 and j < H - 1 else 0.0
			var n := Vector3(-hx / (2.0 * step), 1.0, -hz / (2.0 * step)).normalized()
			var shade := clampf(n.dot(L), 0.0, 1.0)
			var t := clampf((h - lo) / maxf(1.0, hi - lo), 0.0, 1.0)
			var c := lo_c.lerp(hi_c, pow(t, 0.8)) * (0.45 + 0.75 * shade)
			# woods: darker, stippled with the crowns of trees
			if flora and flora.get_pixel(clampi(int(i / float(W) * (flora.get_width() - 1)), 0, flora.get_width() - 1), clampi(int(j / float(H) * (flora.get_height() - 1)), 0, flora.get_height() - 1)).r > 0.45:
				c = c.darkened(0.25)
				var hv := sin(i * 12.9898 + j * 78.233) * 43758.5453
				var hh := hv - floorf(hv)
				if hh < 0.12:
					c = c.darkened(0.4)
				elif hh < 0.2:
					c = c.lightened(0.08)
			# contour lines: every 5 m, every 25 m heavier
			if i < W - 1 and j < H - 1:
				var a5 := floorf(h / 5.0)
				if floorf(hs[k + 1] / 5.0) != a5 or floorf(hs[k + W] / 5.0) != a5:
					var big := floorf(h / 25.0) != floorf(hs[k + 1] / 25.0) or floorf(h / 25.0) != floorf(hs[k + W] / 25.0)
					c = c.lerp(Color(0.6, 1.0, 0.65), 0.38 if big else 0.16)
			var wx := Game.x0 + i * step
			var wz := Game.z0 + j * step
			# water: the lake and the pools (glowing ones brighter)
			var wet := 0.0
			if not lake.is_empty():
				var e := pow((wx - float(lake.x)) / float(lake.rx), 2.0) + pow((wz - float(lake.z)) / float(lake.rz), 2.0)
				if e < 1.0:
					wet = 1.0 if e < 0.92 else 2.0
			for p in pools:
				var dp := Vector2(wx - float(p.x), wz - float(p.z)).length()
				if dp < float(p.r):
					wet = (3.0 if p.get("glow", false) else 1.0) if dp < float(p.r) - step * 1.5 else 2.0
			if wet == 1.0:
				c = Color(0.1, 0.32, 0.3).lerp(Color(0.16, 0.42, 0.38), 0.5 + 0.5 * sin(wx * 0.35 + wz * 0.2))
			elif wet == 2.0:
				c = Color(0.55, 0.95, 0.8)
			elif wet == 3.0:
				c = Color(0.45, 0.95, 0.35)
			# roads: a pale band with a dark casing
			if road.call(i, j):
				var edge: bool = not road.call(i + 1, j) or not road.call(i - 1, j) or not road.call(i, j + 1) or not road.call(i, j - 1)
				c = Color(0.08, 0.2, 0.1) if edge else Color(0.68, 0.95, 0.66)
			img.set_pixel(i, j, c)
	# the buildings and walls, in plan: every solid block taller than a man, a pale fill with a dark edge
	for sd in Game.region.get("solids", []):
		var s: Array = sd
		if float(s[5]) - maxf(float(s[4]), -50.0) < 1.4:
			continue
		var x0 := int((float(s[0]) - Game.x0) / step)
		var x1 := int((float(s[1]) - Game.x0) / step)
		var z0 := int((float(s[2]) - Game.z0) / step)
		var z1 := int((float(s[3]) - Game.z0) / step)
		if (x1 - x0) * (z1 - z0) > 900 / (step * step):
			continue
		for zz in range(maxi(z0, 0), mini(z1 + 1, H)):
			for xx in range(maxi(x0, 0), mini(x1 + 1, W)):
				var edge := xx == x0 or xx == x1 or zz == z0 or zz == z1
				img.set_pixel(xx, zz, Color(0.12, 0.28, 0.14) if edge and (x1 - x0) > 1 and (z1 - z0) > 1 else Color(0.8, 1.0, 0.8))
	return img

func _map() -> void:
	if Game.area == "dream":
		# (build 57) the lines one under another (they were all drawn on top of each other), and a street plan off a
		# newsstand, with you on it: the Pip has no satellites to draw a map from in 1923
		var dh := HBoxContainer.new()
		dh.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dh.add_theme_constant_override("separation", 18)
		body.add_child(dh)
		var plan := TextureRect.new()
		plan.texture = ImageTexture.create_from_image(_plan_1923())
		plan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plan.custom_minimum_size = Vector2(300, 300)
		plan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dh.add_child(plan)
		var dv := VBoxContainer.new()
		dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dh.add_child(dv)
		_label(dv, "MERIDIAN — JUNE 1923", 22, Color(1.0, 0.9, 0.6))
		_label(dv, "The Pip shows the date and nothing else. There are no satellites in 1923. The plan is off a newsstand; the red dot is you. There's no way out of here on a map.", 17, DIM)
		_label(dv, "North: Union Station and the platform. Founders Avenue runs down the middle past the plaza and its clock tower to the wharf. Market Street's shops face the plaza's south side; the Exchange is going up east of the avenue.", 16, DIM)
		var o2 := Game.current_objective()
		if not o2.is_empty():
			_label(dv, String(o2.title).to_upper(), 19, BRIGHT)
			_label(dv, String(o2.text), 17)
		return
	if Game.interior():
		var iv := VBoxContainer.new()
		body.add_child(iv)
		_label(iv, "HAVEN 12 — LEVEL ONE", 22, Color(1.0, 0.9, 0.6))
		_label(iv, "No signal underground. The map and fast travel work once you're on the surface.", 19, DIM)
		var o := Game.current_objective()
		if not o.is_empty():
			_label(iv, String(o.title).to_upper(), 19, BRIGHT)
			_label(iv, String(o.text), 19)
		return
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(h)
	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(mv)
	var map := MapView.new()
	map.tex = _map_image()
	map.custom_minimum_size = Vector2(430, 220)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.zoom = map_zoom
	mv.add_child(map)
	var zr := HBoxContainer.new()
	mv.add_child(zr)
	for z in [["−", 1.0 / 1.5], ["+", 1.5]]:
		var zf: float = z[1]
		_button(zr, z[0], func():
			map.set_zoom(map.zoom * zf)
			map_zoom = map.zoom, 60)
	_button(zr, "ME", func():
		map.centre = Vector2(Game.player.global_position.x, Game.player.global_position.z)
		map.set_zoom(maxf(map.zoom, 3.0))
		map_zoom = map.zoom, 70)
	var info := _label(zr, "Tap a place to pick it, again to travel.", 15, DIM)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(280, 0)
	h.add_child(v)
	_label(v, "PLACES", 21)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	# (as wide as its column: with no width of its own, what it said came out one letter to a line)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var go_to := func(k: String):
		Game.main.hud.toggle_pip()
		Game.main.fast_travel(k)
	map.travel.connect(go_to)
	map.picked_changed.connect(func(k: String):
		if k == "":
			info.text = "Tap a place to pick it, again to travel."
			return
		var L: Dictionary = Game.DB.locs[k]
		var dist := Vector2(float(L.x) - Game.player.global_position.x, float(L.z) - Game.player.global_position.z).length()
		info.text = "%s, %.0f m. Tap again to travel." % [String(L.name), dist])
	var any := false
	var keys: Array = Game.DB.locs.keys().filter(func(k): return Game.discovered.has(k))
	keys.sort_custom(func(a, b): return String(Game.DB.locs[a].name) < String(Game.DB.locs[b].name))
	for k in keys:
		any = true
		var L: Dictionary = Game.DB.locs[k]
		var inside: bool = Game.main.in_region(float(L.x), float(L.z))
		var b := Button.new()
		b.text = String(L.name) + ("" if inside else "  (not in this build)")
		b.disabled = not inside
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var kk: String = k
		b.pressed.connect(func(): go_to.call(kk))
		list.add_child(b)
	if not any:
		_label(list, "Explore to discover places. Tap a discovered place to travel there.", 18, DIM)

var map_zoom := 1.0
# the map (build 17): drag to pan, pinch or the +/- buttons to zoom, tap a place you've found to pick it and tap
# it again (or GO) to travel there; a grid every 100 m, the roads, the towns, you, your objective
class MapView extends Control:
	var tex: Texture2D
	var zoom := 1.0
	var centre := Vector2.ZERO          # world x, z at the middle of the view
	var picked := ""
	var drag := false
	var touches := {}
	var pinch0 := 0.0
	var zoom0 := 1.0
	var moved := 0.0
	signal travel(k: String)
	signal picked_changed(k: String)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		if Game.player:
			centre = Vector2(Game.player.global_position.x, Game.player.global_position.z)
		resized.connect(func():
			_clamp()
			queue_redraw())

	func _scale() -> float:
		# pixels per metre at zoom 1: the whole valley fits
		var w := float(Game.hw - 1)
		var dd := float(Game.hd - 1)
		# (build 111) and fills what it's given, side to side: it was a small square in the middle of an empty page
		return maxf(size.x / w, size.y / dd) * zoom

	func to_map(x: float, z: float) -> Vector2:
		return size * 0.5 + (Vector2(x, z) - centre) * _scale()

	func to_world(p: Vector2) -> Vector2:
		return centre + (p - size * 0.5) / _scale()

	func set_zoom(z: float, about := Vector2(-1, -1)) -> void:
		var at := about if about.x >= 0.0 else size * 0.5
		var before := to_world(at)
		zoom = clampf(z, minf(1.0, minf(size.x / float(Game.hw - 1), size.y / float(Game.hd - 1)) / maxf(0.0001, maxf(size.x / float(Game.hw - 1), size.y / float(Game.hd - 1)))), 14.0)
		var after := to_world(at)
		centre += before - after
		_clamp()
		queue_redraw()

	func _clamp() -> void:
		var half := size * 0.5 / _scale()
		var lo := Vector2(Game.x0, Game.z0) + half
		var hi := Vector2(Game.x0 + Game.hw - 1, Game.z0 + Game.hd - 1) - half
		centre.x = clampf(centre.x, minf(lo.x, hi.x), maxf(lo.x, hi.x)) if lo.x < hi.x else Game.x0 + (Game.hw - 1) * 0.5
		centre.y = clampf(centre.y, minf(lo.y, hi.y), maxf(lo.y, hi.y)) if lo.y < hi.y else Game.z0 + (Game.hd - 1) * 0.5

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed:
				touches[e.index] = e.position
				moved = 0.0
				if touches.size() == 2:
					var ps: Array = touches.values()
					pinch0 = (ps[0] as Vector2).distance_to(ps[1])
					zoom0 = zoom
			else:
				touches.erase(e.index)
				if touches.is_empty() and moved < 12.0:
					_tap(e.position)
			accept_event()
		elif e is InputEventScreenDrag:
			touches[e.index] = e.position
			if touches.size() >= 2:
				var ps: Array = touches.values()
				var dnow := (ps[0] as Vector2).distance_to(ps[1])
				if pinch0 > 10.0:
					set_zoom(zoom0 * dnow / pinch0, ((ps[0] as Vector2) + (ps[1] as Vector2)) * 0.5)
				moved += 99.0
			else:
				centre -= e.relative / _scale()
				moved += e.relative.length()
				_clamp()
				queue_redraw()
			accept_event()
		elif e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
				set_zoom(zoom * 1.25, e.position)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
				set_zoom(zoom / 1.25, e.position)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					drag = true
					moved = 0.0
				else:
					drag = false
					if moved < 8.0:
						_tap(e.position)
			accept_event()
		elif e is InputEventMouseMotion and drag:
			centre -= e.relative / _scale()
			moved += e.relative.length()
			_clamp()
			queue_redraw()
		elif e is InputEventMagnifyGesture:
			set_zoom(zoom * e.factor, e.position)

	func _tap(at: Vector2) -> void:
		var best := ""
		var bd := 30.0
		for k in Game.DB.locs:
			if not Game.discovered.has(k):
				continue
			var L: Dictionary = Game.DB.locs[k]
			var d := to_map(float(L.x), float(L.z)).distance_to(at)
			if d < bd:
				bd = d
				best = k
		if best != "" and best == picked:
			travel.emit(best)
			return
		picked = best
		picked_changed.emit(best)
		queue_redraw()

	func _draw() -> void:
		var w := float(Game.hw - 1)
		var dd := float(Game.hd - 1)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.03))
		var a := to_map(Game.x0, Game.z0)
		draw_texture_rect(tex, Rect2(a, Vector2(w, dd) * _scale()), false)
		var f := ThemeDB.fallback_font
		# a grid every 100 m (50 m when close in), with coordinates along the top
		var step := 100.0 if zoom < 3.0 else 50.0
		var b := to_map(Game.x0 + w, Game.z0 + dd)
		var gx := ceilf(Game.x0 / step) * step
		while gx < Game.x0 + w:
			var x := to_map(gx, 0).x
			if x > 0 and x < size.x:
				draw_line(Vector2(x, maxf(a.y, 0)), Vector2(x, minf(b.y, size.y)), Color(0.6, 1.0, 0.65, 0.1), 1.0)
			gx += step
		var gz := ceilf(Game.z0 / step) * step
		while gz < Game.z0 + dd:
			var y := to_map(0, gz).y
			if y > 0 and y < size.y:
				draw_line(Vector2(maxf(a.x, 0), y), Vector2(minf(b.x, size.x), y), Color(0.6, 1.0, 0.65, 0.1), 1.0)
			gz += step
		for k in Game.DB.locs:
			var L: Dictionary = Game.DB.locs[k]
			if not Game.main.in_region(float(L.x), float(L.z)):
				continue
			var p := to_map(float(L.x), float(L.z))
			if p.x < -40 or p.y < -40 or p.x > size.x + 40 or p.y > size.y + 40:
				continue
			var known := Game.discovered.has(k)
			var on: bool = k == picked
			if known and zoom > 1.6:
				draw_arc(p, float(L.get("r", 20)) * _scale(), 0, TAU, 32, Color(0.85, 1.0, 0.85, 0.18), 1.0)
			draw_circle(p, 7.0 if on else 5.0, Color(1.0, 0.85, 0.35) if on else (Color(0.85, 1.0, 0.85) if known else Color(0.3, 0.55, 0.35)))
			if known:
				draw_string(f, p + Vector2(9, 5), String(L.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15 if on else 13, Color(1.0, 0.85, 0.4) if on else Color(0.85, 1.0, 0.85))
		var qts := Game.quest_targets()
		for qi in qts.size():
			var qt: Vector3 = qts[qi]
			var q: Vector2 = to_map(qt.x, qt.z)
			draw_arc(q, 9.0, 0, TAU, 24, Color(1.0, 0.82, 0.3), 2.5)
			draw_circle(q, 3.0, Color(1.0, 0.82, 0.3))
			var o := Game.current_objective()
			if not o.is_empty():
				draw_string(f, q + Vector2(12, -8), (["A: ", "B: ", "C: ", "D: "][mini(qi, 3)] if qts.size() > 1 else "") + String(o.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.85, 0.4))
		var pp: Vector3 = Game.player.global_position
		var c: Vector2 = to_map(pp.x, pp.z)
		var yaw: float = Game.player.yaw
		var fw := Vector2(-sin(yaw), -cos(yaw))
		var rt := Vector2(-fw.y, fw.x)
		draw_colored_polygon(PackedVector2Array([c + fw * 11.0, c - fw * 7.0 + rt * 6.0, c - fw * 7.0 - rt * 6.0]), Color(1.0, 0.85, 0.3))
		# a scale bar
		var m := 100.0 if zoom < 3.0 else 25.0
		var bl := m * _scale()
		draw_line(Vector2(12, size.y - 14), Vector2(12 + bl, size.y - 14), Color(0.85, 1.0, 0.85), 2.0)
		draw_string(f, Vector2(14 + bl, size.y - 9), "%d m" % int(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 1.0, 0.85))

# ---------------------------------------------------------------- SYSTEM
func _system() -> void:
	var v := _scroll()
	for slot in ["1", "2", "3"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var info := Game.save_info(slot)
		var l := _label(row, "Slot " + slot + ":  " + (info if info != "" else "empty"), 19)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sv := Button.new()
		sv.text = "SAVE"
		sv.custom_minimum_size = Vector2(110, 50)
		sv.pressed.connect(func():
			if Game.save_game(slot):
				Game.msg("Saved to slot " + slot + ".")
			show_tab("SYSTEM"))
		row.add_child(sv)
		var ld := Button.new()
		ld.text = "LOAD"
		ld.custom_minimum_size = Vector2(110, 50)
		ld.disabled = info == ""
		ld.pressed.connect(func(): Game.load_game(slot))
		row.add_child(ld)
	var ai := Game.save_info("auto")
	var arow := HBoxContainer.new()
	v.add_child(arow)
	var al := _label(arow, "Autosave:  " + (ai if ai != "" else "none yet"), 19)
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ab := Button.new()
	ab.text = "LOAD"
	ab.custom_minimum_size = Vector2(110, 50)
	ab.disabled = ai == ""
	ab.pressed.connect(func(): Game.load_game("auto"))
	arow.add_child(ab)
	var g := Button.new()
	g.text = "Graphics: " + Quality.label(Game.main.quality) + "  (tap to change)"
	g.custom_minimum_size = Vector2(0, 54)
	g.pressed.connect(func():
		Game.main.cycle_quality()
		show_tab("SYSTEM"))
	v.add_child(g)
	_label(v, "Ashfall: Meridian, Godot build. Autosaves every three minutes.", 16, DIM)

# (build 57) a newsstand street plan of 1923 Meridian: the blocks, the plaza, the station, the Exchange, the wharf,
# north at the top, and a red dot where you stand. One pixel to the metre.
func _plan_1923() -> Image:
	var x0 := 3866.0
	var z0 := -190.0
	var W := 268
	var H := 350
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.06, 0.14, 0.08))
	var road := Color(0.1, 0.24, 0.13)
	var blk := Color(0.45, 0.75, 0.48)
	var pl := func(r: Rect2, c: Color) -> void:
		img.fill_rect(Rect2i(int(r.position.x - x0), int(r.position.y - z0), int(r.size.x), int(r.size.y)), c)
	pl.call(Rect2(3874, -124, 252, 252), road)
	for bx: Vector2 in Dream._block_cols():
		for bz: Vector2 in Dream._block_rows():
			pl.call(Rect2(bx.x, bz.x, bx.y - bx.x, bz.y - bz.x), blk)
	# the plaza: lawns and paths round the clock tower
	pl.call(Rect2(3964, -36, 72, 72), Color(0.2, 0.45, 0.24))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pl.call(Rect2(4000.0 + (9.0 if sx > 0.0 else -31.0), 9.0 if sz > 0.0 else -31.0, 22, 22), Color(0.3, 0.62, 0.34))
	pl.call(Rect2(3997, -3, 6, 6), Color(0.85, 1.0, 0.85))
	# the station and its platform, the Exchange's lot, the wharf
	pl.call(Rect2(3955, -160, 90, 32), Color(0.85, 1.0, 0.85))
	pl.call(Rect2(3940, -178, 120, 18), Color(0.3, 0.55, 0.34))
	pl.call(Rect2(3870, -181, 260, 2), Color(0.55, 0.8, 0.55))
	pl.call(Rect2(Dream.EX.position.x, Dream.EX.position.y, Dream.EX.size.x, Dream.EX.size.y), Color(0.75, 0.85, 0.5))
	pl.call(Rect2(3900, 130, 200, 20), Color(0.4, 0.62, 0.38))
	pl.call(Rect2(3866, 150, 268, 10), Color(0.05, 0.1, 0.16))
	# you
	if Game.player:
		var p: Vector3 = Game.player.global_position
		var px := int(p.x - x0)
		var pz := int(p.z - z0)
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if dx * dx + dz * dz <= 16 and px + dx >= 0 and px + dx < W and pz + dz >= 0 and pz + dz < H:
					img.set_pixel(px + dx, pz + dz, Color(1.0, 0.25, 0.15) if dx * dx + dz * dz <= 9 else Color(1, 1, 1))
	return img

