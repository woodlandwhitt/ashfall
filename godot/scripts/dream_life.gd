# (build 57) Meridian, 1923, lived in. The city scripts/dream.gd builds was a set with thirty people wandering it. This
# fills it: real trees in the plaza and down the avenues (Quaternius' CC0 park trees, made over into the vertex-
# coloured meshes the Ashwood's shader sways); a shopkeeper at the door of every shop you're near, who'll trade
# (their shelves are tools/story/story57.mjs), with their wares out under the window; people walking the pavements
# round every block, the plaza's paths, the station hall, the platform and the wharf, some in pairs, and people
# standing about at the tram stops and on the platform and sitting on the benches; carts selling peanuts and flowers
# and hot dogs and fruit, and the newsies at the newsstands; motorcars and horse-drawn wagons going round the
# blocks, waiting for you to cross, and a hubbub that grows with the crowd; the Harbor Line's engine, a proper
# American 4-4-0 facing the way it goes, breathing steam and whistling; and the things 1923 keeps in its drawers,
# tills, trunks and crates.
#
# The people are pooled: a few dozen, moved (out of sight) to wherever you are, so the streets round you are always
# busy without the whole city being drawn. When the clocks stop it all stops, and every face turns to you.
class_name DreamLife
extends Node3D

static var inst: DreamLife
var dream: Dream
var crowd_far: DreamCrowd
var main
var tt := 0.0
var rng := RandomNumberGenerator.new()

const BODIES := ["#3a3a44", "#4a4038", "#2a2e44", "#5a4a3a", "#6a5a40", "#3a2a2a", "#2a2a30", "#4a5a6a", "#3a4a3a", "#5a3a2a", "#444444", "#2e3a4a"]
const BODIES_F := ["#6a1a2a", "#2a4a5a", "#5a4a6a", "#7a5a3a", "#3a5a4a", "#8a6a5a", "#4a2a3a", "#6a6a7a"]

# ---------------------------------------------------------------- the shops: what each sign sells, who keeps it,
# what's out under its window, and what they call out to you
const KINDS := {"BAKERY": ["d23_bakery", "baker", "bread"], "DRY GOODS": ["d23_dry_goods", "shopkeeper", "crates"], "TAILOR": ["d23_tailor", "tailor", "sign"],
	"HARDWARE": ["d23_hardware", "ironmonger", "barrels"], "DRUGS & SODA": ["d23_drugs", "druggist", "bottles"], "CIGARS": ["d23_cigars", "tobacconist", "sign"],
	"MILLINERY": ["d23_millinery", "milliner", "sign"], "SHOES REPAIRED": ["d23_shoes", "cobbler", "sign"], "GROCER": ["d23_grocer", "grocer", "fruit"],
	"LUNCH ROOM": ["d23_lunch", "counterman", "sign"], "INSURANCE": ["d23_insurance", "clerk", "none"], "TELEGRAPH": ["d23_telegraph", "telegraph clerk", "none"],
	"BOOKS": ["d23_books", "bookseller", "books"], "HABERDASHER": ["d23_haberdasher", "haberdasher", "sign"], "PHOTOGRAPHS": ["d23_photographs", "photographer", "sign"],
	"FLORIST": ["d23_florist", "florist", "flowers"], "BANK": ["d23_bank", "teller", "none"], "BUTCHER": ["d23_butcher", "butcher", "sign"],
	"STATIONER": ["d23_stationer", "stationer", "books"], "WATCHES & CLOCKS": ["d23_watches", "watchmaker", "sign"]}
const BARK := {"BAKERY": "Fresh bread, still warm!", "GROCER": "Apples, two cents! Oranges from California!", "FLORIST": "A flower for your sweetheart?",
	"CIGARS": "Cigars, cigarettes, the evening paper!", "LUNCH ROOM": "Hot coffee and a ham sandwich, fifteen cents!", "BUTCHER": "Sausages, fresh this morning!",
	"WATCHES & CLOCKS": "Lost track of the time? We've plenty of it.", "BANK": "Three percent on savings. Safe as houses.", "DRUGS & SODA": "Ice cream sodas! Coldest in the city!",
	"SHOES REPAIRED": "Heels while you wait!", "HABERDASHER": "Hats, ties, collars, the latest from New York!", "MILLINERY": "The new cloches are in, madam!",
	"BOOKS": "Everything worth reading, and some that isn't!", "TELEGRAPH": "Wire home, it's only a dime a word."}
const BARKS := ["Good afternoon!", "Come in, come in, we're open.", "Best prices on the street, friend.", "Fine day for it, isn't it?", "Mind the step.",
	"Afternoon. Lovely weather we're having. We're always having it."]

# carts and the newsies: [vendor, who, cart at, yaw (the way the seller faces), kind]
const CARTS := [["d23_cart_peanuts", "peanut man", Vector3(3994.0, 0.2, -35.0), 0.0, "peanuts"], ["d23_cart_flowers", "flower seller", Vector3(4006.0, 0.2, 35.0), PI, "flowers"],
	["d23_cart_hot_dogs", "hot dog man", Vector3(4035.2, 0.2, -6.0), -PI * 0.5, "hot_dogs"], ["d23_cart_fruit", "fruit seller", Vector3(3985.0, 0.25, 136.0), 0.0, "fruit"],
	["d23_cart_shine", "shoeshine boy", Vector3(4032.0, 0.1, -129.8), 0.0, "shine"],
	["d23_cart_news", "newsie", Vector3(3967.4, 0.2, -34.9), 0.0, "news"], ["d23_cart_news", "newsie", Vector3(4032.6, 0.2, 34.3), 0.0, "news"],
	["d23_cart_news", "newsie", Vector3(4009.7, 0.25, 131.0), PI, "news"], ["d23_cart_news", "newsie", Vector3(4009.7, 0.15, -115.0), PI, "news"]]
const NEWSIES := ["Extra! Extra! Read all about it!", "Herald, two cents! Herald!", "Mayor opens the Harbor Line! Read all about it!", "Get your paper here, mister!"]

func setup(d: Dream) -> void:
	dream = d
	main = d.main
	inst = self
	rng.seed = 1923
	crowd_far = DreamCrowd.new()
	crowd_far.name = "Crowd"
	add_child(crowd_far)
	var lp := OS.get_cmdline_user_args().has("--loadprof")
	var tl := Time.get_ticks_usec()
	for step: Callable in [_loot_tables, _trees, _plaza_things, _train, _shops, _carts, _routes, _walkers, _standers, _vehicles, _horses, _street_life, _containers, _pickups]:
		step.call()
		if lp:
			print("LOAD   1923 life %-14s %6.1f ms" % [step.get_method(), (Time.get_ticks_usec() - tl) / 1000.0])
			tl = Time.get_ticks_usec()
	crowd = Sfx.loop("o_crowd", -60.0)

func _exit_tree() -> void:
	if crowd and is_instance_valid(crowd):
		crowd.queue_free()
	if inst == self:
		inst = null

static func _play(ap: AnimationPlayer, anim: String, speed := 1.0) -> void:
	if ap and ap.has_animation(anim):
		Humanoid.play(ap, anim, speed)

static func live() -> bool:
	return inst != null and is_instance_valid(inst) and inst.is_inside_tree()

func _pp() -> Vector3:
	return Game.player.global_position if Game.player else Vector3(4000, 0, -168)

# ---------------------------------------------------------------- people
func _person(seed: int, fem := -1, hat = "?") -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var f: bool = r.randf() < 0.42 if fem < 0 else fem == 1
	var look := {"fem": f}
	# everyone in a hat, as everyone was (and no wasteland hoods or packs: they're dressed for town)
	var h = hat
	if h == null or (typeof(h) == TYPE_STRING and h == "?"):
		h = ("sunhat" if r.randf() < 0.3 else "cloche") if f else ["fedora", "fedora", "bowler", "flatcap", "boater", "boater", "fedora"][r.randi() % 7]
	look["hat"] = h
	var m := townsfolk(look, seed)
	add_child(m)
	var ap := m.get_node_or_null("AnimationPlayer") as AnimationPlayer
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		var small: bool = gi.get_aabb().size.length() < 0.45
		gi.visibility_range_end = 22.0 if small else 78.0
		if small:
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ap:
		ap.play("Idle")
		ap.seek(r.randf() * 2.0, true)
	var p := {"m": m, "ap": ap, "mid": false, "acc": 0.0, "n": 0, "shadow": true}
	if crowd_far:
		p["imp"] = crowd_far.take(f)
	return p

# (build 59) the townsfolk dressed for June 1923, not for the wasteland or a fairy tale: men in jackets (or shirtsleeves
# and a waistcoat colour, for the working ones), dark trousers and shoes, a fedora or a bowler or a cap; women in a
# frock to below the knee and a cloche. Plain cloth in the colours of the day, no belts, pauldrons, bracers, capes or
# hoods. (Used for the story's own people in the dream too.)
const COATS := [Color(0.2, 0.2, 0.22), Color(0.13, 0.15, 0.26), Color(0.32, 0.23, 0.16), Color(0.4, 0.4, 0.4), Color(0.47, 0.4, 0.3),
	Color(0.09, 0.09, 0.1), Color(0.27, 0.28, 0.21), Color(0.36, 0.3, 0.24), Color(0.24, 0.24, 0.3)]
const SHIRTS := [Color(0.84, 0.81, 0.73), Color(0.74, 0.76, 0.8), Color(0.8, 0.74, 0.62)]
const FROCKS := [Color(0.38, 0.16, 0.26), Color(0.15, 0.18, 0.32), Color(0.16, 0.32, 0.34), Color(0.62, 0.5, 0.22), Color(0.64, 0.38, 0.4),
	Color(0.8, 0.74, 0.62), Color(0.26, 0.36, 0.23), Color(0.52, 0.47, 0.62), Color(0.5, 0.22, 0.18)]
const HATS := [Color(0.12, 0.11, 0.1), Color(0.3, 0.24, 0.18), Color(0.38, 0.36, 0.33), Color(0.2, 0.2, 0.24), Color(0.62, 0.56, 0.42)]
const TIES := [Color(0.35, 0.06, 0.06), Color(0.07, 0.1, 0.24), Color(0.05, 0.2, 0.13), Color(0.32, 0.22, 0.06), Color(0.16, 0.05, 0.16), Color(0.05, 0.05, 0.05)]
const TRIMS := [Color(0.82, 0.78, 0.68), Color(0.66, 0.5, 0.2), Color(0.7, 0.4, 0.38), Color(0.55, 0.62, 0.6)]
static func townsfolk(look: Dictionary, seed: int) -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var fem: bool = look.get("fem", false)
	# (build 107) cut for 1923 (dream_dress.gd): by what they do and by the draw
	var coat: Color
	var C := {}
	var cut := ""
	var hat0 := String(look.get("hat", "")) if look.get("hat") != null else ""
	if fem:
		cut = "frock" if r.randf() < 0.65 else "frock2"
		coat = FROCKS[r.randi() % FROCKS.size()]
	elif look.has("coat") or hat0 == "cap":
		cut = "uniform"
		coat = COATS[1]
	else:
		cut = ["suit", "suit", "suit", "suit", "vest", "vest", "work"][r.randi() % 7]
		if hat0 == "flatcap":
			cut = ["work", "vest", "work"][r.randi() % 3]
		coat = COATS[r.randi() % COATS.size()]
	if look.has("cut"):
		cut = String(look.cut)
	if look.has("coat"):
		coat = look.coat
	# a story person's own colour, where they have one, shows through
	if look.get("body"):
		coat = coat.lerp(Color(String(look.body)), 0.6 if fem else 0.45)
	var lower: Color = coat if cut == "suit" or cut == "uniform" else COATS[r.randi() % COATS.size()].darkened(0.1)
	if fem:
		lower = coat.darkened(0.55) if coat.get_luminance() > 0.2 else TRIMS[r.randi() % TRIMS.size()]
	C = {"coat": coat, "legs": lower, "shirt": SHIRTS[r.randi() % SHIRTS.size()], "tie": TIES[r.randi() % TIES.size()], "weave": r.randi() % 4,
		"shoe": [Color(0.05, 0.035, 0.03), Color(0.16, 0.08, 0.04), Color(0.03, 0.03, 0.03)][r.randi() % 3], "brass": 1.0 if cut == "uniform" else ((-2.0 if cut == "frock2" else -1.0) if fem else 0.0)}
	if fem:
		C["tie"] = TRIMS[r.randi() % TRIMS.size()] if coat.get_luminance() < 0.3 else coat.darkened(0.6)
	if cut == "uniform":
		C["weave"] = 0
		if look.has("brass"):
			C["brass"] = float(look.brass)
	var skin := Color(1.0, 0.9, 0.82)
	if look.get("skin"):
		var c := Color(String(look.skin))
		skin = Color(clampf(c.r / 0.62, 0.45, 1.6), clampf(c.g / 0.45, 0.4, 1.6), clampf(c.b / 0.34, 0.35, 1.6))
	else:
		skin = [Color(1.0, 0.9, 0.82), Color(0.95, 0.8, 0.68), Color(0.78, 0.6, 0.48), Color(0.58, 0.42, 0.32), Color(1.0, 0.86, 0.76)][r.randi() % 5]
	var m := Humanoid.build("Female_Peasant" if fem else "Male_Peasant", coat, skin, true, {"acc": ["none"], "nohood": true, "horns": false, "grime": 0.0})
	DreamDress.put(m, cut, C, skin)
	_at_ease(m)
	var hc: Color = Humanoid.HAIR_COLS[r.randi() % Humanoid.HAIR_COLS.size()]
	if look.get("hair"):
		hc = Color(String(look.hair))
	Humanoid.face(m, r, hc, true)
	if look.get("beard"):
		Humanoid.add_hair(m, "Hair_Beard", hc)
		var hh := m.find_child("HeadHD", true, false) as MeshInstance3D
		if hh:
			var fm := hh.get_surface_override_material(0) as ShaderMaterial
			fm.set_shader_parameter("stubble", 1.6)
			fm.set_shader_parameter("hair", hc)
			fm.set_shader_parameter("age", 1.0)
	var hat = look.get("hat", "cloche" if fem else "fedora")
	if hat == null or String(hat) in ["", "hood", "helmet", "wide", "sheriff"]:
		hat = "cloche" if fem else "fedora"
	# (build 62) hair that goes under a hat: the women's bobbed (the man's slicked-back hair they sometimes had stood
	# above their heads), the men's cut short
	Humanoid.add_hair(m, (["Hair_Bob", "Hair_Bob", "Hair_Bob"] if fem else ["", "Hair_Buzzed", "Hair_Buzzed", "Hair_Balding", "Hair_Buzzed"])[r.randi() % (3 if fem else 5)], hc, DreamHats.kind_of(String(hat), fem))
	if not fem and r.randf() < 0.35:
		Humanoid.add_hair(m, "Hair_Moustache", hc)
	var hatc: Color = HATS[r.randi() % HATS.size()]
	if fem:
		hatc = coat.darkened(0.3) if r.randf() < 0.5 else HATS[r.randi() % HATS.size()]
	if String(hat) == "cap":
		hatc = Color(0.09, 0.1, 0.19)
	DreamHats.add(m, String(hat), hatc)
	var hgt := r.randf_range(0.95, 1.05) * (0.96 if fem else 1.0)
	m.scale = Vector3.ONE * hgt
	m.set_meta("dress", [coat, hatc, fem])
	return m

# (build 59) near: the real person, played every frame; further: their stand-in in the far crowd (DreamCrowd), one
# draw for everybody; further still, in the haze: nobody. (Someone sitting keeps their real self out to the middle
# distance, stepped by hand every fourth frame: a stand-in can't sit.)
func _lod(p: Dictionary, dist: float, d: float) -> bool:
	var m: Node3D = p.m
	var sit := bool(p.get("noimp", false)) or not p.has("imp") or (p.imp as Array).is_empty()
	var st := 0 if dist < DreamCrowd.NEAR else (1 if dist < (62.0 if sit else DreamCrowd.FAR) else 2)
	var ap: AnimationPlayer = p.ap
	if st != int(p.get("st", -1)):
		var was := int(p.get("st", -1))
		p["st"] = st
		m.visible = st == 0 or (st == 1 and sit)
		if ap:
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE if st == 0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			ap.active = m.visible
		p.acc = 0.0
		p.n = 0
		if was == -1 or (st == 0) != (was == 0):
			for g in m.find_children("*", "GeometryInstance3D", true, false):
				var gi := g as GeometryInstance3D
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if st == 0 and gi.get_aabb().size.length() >= 0.45 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not sit and st != 1:
			crowd_far.hide_one(p.imp)
	if st == 2:
		return false
	if st == 1:
		if sit:
			if ap:
				p.acc = float(p.acc) + d
				p.n = int(p.n) + 1
				if int(p.n) >= 4:
					ap.advance(float(p.acc))
					p.acc = 0.0
					p.n = 0
		else:
			_stand_in(p)
		# (nobody far off needs their animation or their turning-to-face worked out)
		return sit
	return true

# a stand-in where the person is, in their clothes, walking if they are
func _stand_in(p: Dictionary) -> void:
	var m: Node3D = p.m
	var dr: Array = m.get_meta("dress", [Color.GRAY, Color.DIM_GRAY, false])
	var stride := 0.0
	if bool(p.get("moving", false)) and not dream.stuck:
		stride = float(p.get("spd", 1.3))
	crowd_far.put(p.imp, m.global_transform, dr[0], dr[1], stride)

func _face_you(p: Dictionary, d: float) -> void:
	var m: Node3D = p.m
	var to := _pp() - m.global_position
	m.rotation.y = lerp_angle(m.rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * d))

# ---------------------------------------------------------------- trees
static var _tmesh := {}
# (build 107) made over: limbs that fork, and on them sprays of real leaves (tex/cityleaf.png), each lit as the part of
# the crown it stands on. They were green lumps on a stick. i: 1..5, five shapes; about 9 m high, stood on their foot
# lod: 0 near, 1 from across the street (a third of the leaves, bigger), 2 only for its shadow
static func tree_mesh(i: int, lod := 0) -> ArrayMesh:
	if _tmesh.has(i * 10 + lod):
		return _tmesh[i * 10 + lod]
	var r := RandomNumberGenerator.new()
	r.seed = 1900 + i * 7
	var L := Leaves.new()
	var tall := [8.8, 9.4, 8.2, 9.0, 8.6][(i - 1) % 5] as float
	var fork := 3.3 + 0.2 * i
	var top := Vector3(r.randf_range(-0.15, 0.15), fork, r.randf_range(-0.15, 0.15))
	var tk := [8, 6, 4][lod] as int
	L.limb(Vector3(0, -0.1, 0), top * Vector3(0.6, 0.5, 0.6), 0.26, 0.19, tk)
	L.limb(top * Vector3(0.6, 0.5, 0.6), top, 0.19, 0.16, tk)
	var C := Vector3(top.x, lerpf(fork, tall, 0.5) - 0.1, top.z)
	var R := Vector3(2.9 + 0.15 * (i % 3), (tall - fork) * 0.56, 2.9 + 0.1 * (i % 2))
	var tips: Array = []
	for b in 7:
		var a := b * TAU / 7.0 + r.randf_range(-0.3, 0.3)
		var up := r.randf_range(0.35, 1.1) if b < 6 else 1.5
		var d := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
		var m := top + d * r.randf_range(1.2, 1.7)
		if lod < 2:
			L.limb(top - Vector3(0, 0.12, 0), m, 0.11, 0.07, 6 - lod * 2)
		for e in 2:
			var q := m + (d + Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.0, 0.6), r.randf_range(-0.7, 0.7))).normalized() * r.randf_range(1.0, 1.6)
			if lod == 0:
				L.limb(m, q, 0.065, 0.02, 5)
			tips.append(q)
	# the heart of it: a dark lump of leaf, solid, so what's behind isn't drawn through what's in front (a crown was five
	# hundred cards deep, and a third of the plaza's frame)
	if lod < 2:
		L.lump(C + Vector3(0, 0.1, 0), R * 0.66, r)
	# the leaves in clumps round the ends of the limbs, filled out to the crown's own round
	var clumps := [30, 22, 16][lod] as int
	for c in clumps:
		if c >= tips.size():
			var v := Vector3(r.randfn(), r.randfn() * 0.8 + 0.1, r.randfn()).normalized()
			tips.append(C + v * R * r.randf_range(0.78, 0.95))
	for q: Vector3 in tips:
		for n in [7, 3, 2][lod]:
			var p := q + Vector3(r.randfn(), r.randfn() * 0.75, r.randfn()) * 0.55
			var o := (p - C) / R
			if o.length() > 1.12 or o.length() < 0.62:
				p = C + o.normalized() * R * r.randf_range(0.72, 1.08)
				o = (p - C) / R
			if p.y < fork - 0.5:
				continue
			L.spray(p, (o * Vector3(1, 1.15, 1) + Vector3(0, 0.12, 0)).normalized(), r.randf_range(1.05, 1.5) * [1.0, 1.45, 1.8][lod], r.randi() % 2, r, clampf(o.length() * 1.05 - 0.05, 0.25, 1.0), 1.0)
	var am := L.mesh()
	_tmesh[i * 10 + lod] = am
	return am

# cards of leaves, and the wood they're on
class Leaves:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	func pt(p: Vector3, nn: Vector3, cc: Color, t: Vector2, inn: float) -> void:
		v.append(p)
		n.append(nn)
		c.append(cc)
		uv.append(t)
		u2.append(Vector2(inn, 0))
	# cell: which of the four pictures; out: how near the outside of it (1) or its heart (0)
	func spray(p: Vector3, nn: Vector3, s: float, cell: int, r: RandomNumberGenerator, out: float, sway: float) -> void:
		var t := Basis(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf() * TAU)
		# (turned any way, but leaning to face out, so the crown reads as leaves and not as edges)
		var f := (t.z * 0.8 + nn).normalized()
		var x := f.cross(t.y).normalized() * s * 0.5
		var y := x.normalized().cross(f) * s * 0.5
		var c0 := Vector2(cell % 2, cell / 2) * 0.5
		var k := r.randf_range(0.82, 1.12)
		var cc := Color(k * r.randf_range(0.92, 1.08), k, k * 0.95, sway)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pt(p + x * q.x - y * q.y, (nn + (x * q.x - y * q.y) * 0.5 / s).normalized(), cc, c0 + Vector2(q.x * 0.24 + 0.25, q.y * 0.24 + 0.25), out)
	# a rough ball of dark leaf (the shader's own mottle on it: UV.x below -2)
	func lump(c0: Vector3, R: Vector3, r: RandomNumberGenerator) -> void:
		var bump := func(d: Vector3) -> float: return 0.92 + 0.13 * sin(d.x * 5.0 + 1.0) * sin(d.y * 6.0) + 0.1 * sin(d.z * 7.0 + 2.0)
		for j in 6:
			for i in 10:
				var P: Array = []
				for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var a := e.x * TAU / 10.0
					var b := (e.y / 6.0 - 0.5) * PI
					var d := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
					P.append([c0 + d * R * bump.call(d), d])
				for q: int in [0, 2, 1, 0, 3, 2]:
					pt(P[q][0], P[q][1], Color(1, 1, 1, 0.5), Vector2(-3, 0), 0.4)
	func limb(a: Vector3, b: Vector3, ra: float, rb: float, seg: int) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK).normalized()
		var z := d.cross(x)
		for k in seg:
			var P := []
			for e: int in [k, k + 1]:
				var g := e * TAU / seg
				P.append(x * cos(g) + z * sin(g))
			for q in [[a, ra, 0], [b, rb, 0], [b, rb, 1], [a, ra, 0], [b, rb, 1], [a, ra, 1]]:
				var m: Vector3 = P[q[2]]
				pt((q[0] as Vector3) + m * float(q[1]), m, Color(1, 1, 1, 0), Vector2(-1, -1), 1.0)
	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = u2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

static var _lmat: ShaderMaterial
static func leaf_mat() -> ShaderMaterial:
	if _lmat == null:
		_lmat = ShaderMaterial.new()
		_lmat.shader = preload("res://scripts/leaf.gdshader")
		_lmat.set_shader_parameter("leaves", load("res://tex/cityleaf.png"))
	return _lmat

# the plaza's lawns: mown grass standing out of them, near you; and the hedges' leaves
func _lawns() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 64
	var tuft := Leaves.new()
	# (build 111: a square of turf, five rows of fine blades, mown short, close enough to its neighbours to be a lawn. It was
	# two broad cards a hand apart, bright as lettuce on dark earth)
	for q in 5:
		var yaw := q * 1.26
		var o := Vector3(cos(yaw * 2.0) * 0.07, 0, sin(yaw * 2.0) * 0.07)
		var ax := Vector3(cos(yaw), 0, sin(yaw)) * 0.15
		var ln := Vector3(-sin(yaw), 0, cos(yaw)) * 0.022
		var u0 := 0.02 + (q % 3) * 0.06
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tuft.pt(o + ax * (e.x * 2.0 - 1.0) + ln * e.y + Vector3(0, e.y * 0.078, 0), Vector3.UP, Color(1, 1, 1, e.y * 0.06), Vector2(u0 + e.x * 0.32, 0.995 - e.y * 0.42), 0.5 + 0.38 * e.y)
	var tm := tuft.mesh()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			# in four pieces a lawn, so only the near ones are drawn
			for part in 4:
				var o := Vector3(4000.0 + sx * 20.0 + (part % 2 - 0.5) * 11.0, 0.25, sz * 20.0 + (part / 2 - 0.5) * 11.0)
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = tm
				var T: Array = []
				for a in 50:
					for b in 50:
						var p := Vector3((a + r.randf()) / 50.0 - 0.5, 0, (b + r.randf()) / 50.0 - 0.5) * 11.0
						var w := o + p
						# not through the memorial's steps, the beds, the bandstand or the fountain
						if Vector2(w.x - 4015.0, w.z + 15.0).length() < 2.5 or Vector2(w.x - 4014.0, w.z - 14.0).length() < 4.2 or Vector2(w.x - 3986.0, w.z + 14.0).length() < 3.2 or Vector2(w.x - 3985.0, w.z - 15.0).length() < 0.7:
							continue
						if sx * sz < 0.0 and (absf(absf(w.z) - 10.4) < 0.85 or absf(absf(w.x - 4000.0) - 10.4) < 0.85):
							continue
						if absf(w.x - 4000.0) > 30.2 or absf(w.z) > 30.2:
							continue
						T.append(p)
				mm.instance_count = T.size()
				for i in T.size():
					mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.0, r.randf_range(0.6, 1.0), 1.0)), T[i]))
					var g := r.randf_range(0.72, 0.92) * (1.0 + 0.12 * signf(sin((T[i].x + o.x) * TAU / 2.4)))
					mm.set_instance_color(i, Color(g * r.randf_range(0.95, 1.2), g, g * 0.85, 1.0))
				var mi := MultiMeshInstance3D.new()
				mi.name = "Lawn_%d_%d" % [int(o.x), int(o.z)]
				mi.multimesh = mm
				mi.material_override = leaf_mat()
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 17.0
				mi.visibility_range_end_margin = 4.0
				add_child(mi)
				mi.position = o
			# the hedges: box, clipped, leaf over leaf
			var H := Leaves.new()
			for seg in [[9.5, 18.0], [22.0, 30.6]]:
				for ax in 2:
					var n := int((float(seg[1]) - float(seg[0])) * 58.0)
					for i in n:
						var t := lerpf(float(seg[0]), float(seg[1]), r.randf())
						var a := r.randf_range(-0.35, PI + 0.35)
						var off := Vector2(cos(a) * 0.33, 0.0)
						var y := 0.66 + sin(a) * 0.36 if a > 0.0 and a < PI else r.randf_range(0.28, 0.66)
						off.x = signf(cos(a)) * 0.33 if y < 0.66 else cos(a) * 0.33
						var nn := Vector3(off.x * 3.0, maxf(0.15, sin(a)), 0.0).normalized()
						var p := Vector3(off.x, y, 0)
						if ax == 0:
							H.spray(Vector3(sx * t, p.y, sz * 30.6 + p.x), Vector3(0, nn.y, nn.x), r.randf_range(0.36, 0.5), 3, r, 0.55 + 0.45 * clampf((y - 0.2) / 0.7, 0.0, 1.0), 0.1)
						else:
							H.spray(Vector3(sx * 30.6 + p.x, p.y, sz * t), nn, r.randf_range(0.36, 0.5), 3, r, 0.55 + 0.45 * clampf((y - 0.2) / 0.7, 0.0, 1.0), 0.1)
			var hm := MeshInstance3D.new()
			hm.name = "Hedge_%d_%d" % [int(sx), int(sz)]
			hm.mesh = H.mesh()
			hm.material_override = leaf_mat()
			hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hm.visibility_range_end = 70.0
			add_child(hm)
			hm.position = Vector3(4000, 0, 0)

# trees: [type, position, scale, yaw, tint], drawn as one batch per type, in groups so a group out of sight costs nothing
func _plant(trees: Array, nm: String, far: float) -> void:
	var by := {}
	for t in trees:
		if not by.has(t[0]):
			by[t[0]] = []
		by[t[0]].append(t)
	var body := StaticBody3D.new()
	body.name = nm + "Trunks"
	add_child(body)
	# where they are, for what's drawn near and what's drawn from across the street
	var mid := Vector3.ZERO
	for t in trees:
		mid += (t[1] as Vector3) / trees.size()
	var groups: Array = []
	if nm.begins_with("Plaza"):
		# the plaza's, a tree at a time: each is near or far by itself
		for t in trees:
			groups.append([t])
	else:
		for ty in by:
			groups.append(by[ty])
	for g: Array in groups:
		for lod in 3:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = tree_mesh(int(g[0][0]), lod)
			mm.instance_count = g.size()
			var o := Vector3.ZERO
			for t in g:
				o += (t[1] as Vector3) / g.size()
			for i in g.size():
				var t: Array = g[i]
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(t[3])).scaled(Vector3.ONE * float(t[2])), (t[1] as Vector3) - o))
				mm.set_instance_color(i, t[4])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s%d_%d%s" % [nm, int(g[0][0]), groups.find(g), ["", "Far", "Shade"][lod]]
			mmi.multimesh = mm
			mmi.material_override = leaf_mat()
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if lod == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var turn := 19.0 if g.size() == 1 else 26.0
			mmi.visibility_range_begin = turn if lod == 1 else 0.0
			mmi.visibility_range_end = turn if lod == 0 else (far if lod == 1 else 60.0)
			mmi.visibility_range_end_margin = 0.0
			add_child(mmi)
			mmi.position = o
	for t in trees:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.32 * float(t[2])
		cy.height = 3.0
		cs.shape = cy
		cs.position = t[1] + Vector3(0, 1.5, 0)
		body.add_child(cs)

func _tint() -> Color:
	return Color(1.0, 1.0, 1.0).lerp(Color(rng.randf_range(0.8, 1.1), rng.randf_range(0.9, 1.1), rng.randf_range(0.75, 1.0)), 0.6)

func _trees() -> void:
	# the plaza: four to a lawn, big and full, kept clear of the bandstand, the fountain and the clock tower
	var plaza: Array = []
	var spots := [[27.0, 27.0], [28.0, 16.5], [11.0, 28.0], [21.0, 21.0]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i in spots.size():
				var o: Array = spots[i]
				plaza.append([[1, 2, 5, 1][(i + int(sx + 1.0) + int(sz + 1.0) * 2) % 4] if i < 3 else 3, Vector3(4000.0 + sx * float(o[0]), 0.25, sz * float(o[1])),
					rng.randf_range(0.85, 1.05), rng.randf() * TAU, _tint()])
	_plant(plaza, "PlazaTree", 320.0)
	# down the avenues, in iron grates at the kerb, block by block (not out in the crossings, not on the plaza, not
	# where a lamp stands)
	var groups := {}
	for ax in range(1, Dream.AVES.size() - 1):
		var x0: float = Dream.AVES[ax]
		for side: float in [-1.0, 1.0]:
			var x := x0 + side * 4.22
			for row: Vector2 in Dream._block_rows():
				var n := int((row.y - row.x - 6.0) / 14.0) + 1
				for j in n:
					var z := row.x + 3.0 + (j * (row.y - row.x - 6.0) / float(n - 1) if n > 1 else (row.y - row.x - 6.0) * 0.5)
					if absf(x - 4000.0) < 37.0 and absf(z) < 37.0:
						continue
					for lz in range(-114, 120, 22):
						if absf(z - float(lz)) < 1.6:
							z += 2.2
					var key := "%d_%d" % [ax, int(row.x)]
					if not groups.has(key):
						groups[key] = []
					groups[key].append([[3, 4][rng.randi() % 2], Vector3(x, 0.15, z), rng.randf_range(0.5, 0.62), rng.randf() * TAU, _tint()])
	var k := Dream.kit()
	for key in groups:
		_plant(groups[key], "AveTree" + String(key), 120.0)
		for t in groups[key]:
			var p: Vector3 = t[1]
			k.box("metal_dk", p + Vector3(0, 0.01, 0), Vector3(1.3, 0.03, 1.3), 0)
			k.box("soil", p + Vector3(0, 0.02, 0), Vector3(1.1, 0.03, 1.1), 0)
	dream._commit(k, "TreeGrates")

# ---------------------------------------------------------------- the plaza's hedges, flower beds, benches
func _plaza_things() -> void:
	var k := Dream.kit()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			# a hedge along the lawn's two outer edges, with a gap in the middle of each
			# (build 64) its top rounded over, and sprigs of leaf standing out of it (DreamFlora.hedge_fuzz)
			var hr := RandomNumberGenerator.new()
			hr.seed = int(sx * 3 + sz * 5 + 50)
			for seg in [[9.5, 18.0], [22.0, 30.6]]:
				var c := (float(seg[0]) + float(seg[1])) * 0.5
				var l := float(seg[1]) - float(seg[0])
				k.box("hedge", Vector3(4000.0 + sx * c, 0.5, sz * 30.6), Vector3(l, 0.6, 0.56), 2)
				k.box("hedge", Vector3(4000.0 + sx * 30.6, 0.5, sz * c), Vector3(0.6, 0.6, l), 2)
				k.cyl("hedge", Vector3(4000.0 + sx * (c - l * 0.5), 0.8, sz * 30.6), 0.27, 0.27, l, 8, 0, Basis(Vector3.BACK, -sx * PI * 0.5))
				k.cyl("hedge", Vector3(4000.0 + sx * 30.6, 0.8, sz * (c - l * 0.5)), 0.27, 0.27, l, 8, 0, Basis(Vector3.RIGHT, sz * PI * 0.5))
			# (build 59) flower beds along the inner edges, on the two lawns with nothing else in them: a stone kerb, dark
			# earth, and planted. (build 64: "make the flowers actually look like flowers") real plants now, DreamFlora's:
			# clumps of leaves, and through them drifts of tulips, geraniums, roses, daisies and blue spikes
			if sx * sz < 0.0:
				var fr2 := RandomNumberGenerator.new()
				fr2.seed = int(sx * 7 + sz * 13 + 100)
				var scheme := [DreamFlora.REDS[0], DreamFlora.REDS[3], DreamFlora.REDS[5], DreamFlora.REDS[2], DreamFlora.REDS[9], DreamFlora.REDS[1], DreamFlora.REDS[7]]
				var kinds := [DreamFlora.TULIP, DreamFlora.GERANIUM, DreamFlora.DAISY, DreamFlora.ROSE, DreamFlora.SPIKE, DreamFlora.GERANIUM, DreamFlora.TULIP]
				for along in [true, false]:
					var mid := 4000.0 + sx * 20.4
					var c3 := Vector3(mid, 0, sz * 10.4) if along else Vector3(4000.0 + sx * 10.4, 0, sz * 20.4)
					var len3 := Vector3(19.6, 0, 1.2) if along else Vector3(1.2, 0, 19.6)
					k.box("stone", c3 + Vector3(0, 0.3, 0), len3 + Vector3(0.3, 0.16, 0.3), 2)
					k.box("soil", c3 + Vector3(0, 0.39, 0), len3 + Vector3(0, 0.02, 0), 0)
					var fk := dream.flora_kit(c3)
					DreamFlora.bed(fk, c3 - len3 * 0.47, c3 + len3 * 0.47, 0.4, 280, fr2, scheme, kinds)
	# benches facing the inner path
	for b in [[3980.0, -10.7, 0.0], [4020.0, 10.7, PI]]:
		_bench(k, Vector3(float(b[0]), 0.25, float(b[1])), float(b[2]))
	_town_detail(k)
	_lawns()
	dream._commit(k, "PlazaGarden")

# ---------------------------------------------------------------- (build 62) Ian: "more detail in the town center,
# more detail all around". All of it merged into one mesh per material and kept off the walking paths: a war memorial
# on the north-east lawn, a five-globe lamp standard on the south-west one, stone urns at the ends of the hedges,
# bunting strung round the plaza on striped poles, street-name signs at the plaza's corners, mail boxes and red fire
# alarm posts on the corners. All in the plaza garden's own mesh, in the materials it already has, so it adds
# next to nothing to draw.
func _town_detail(k: Frontier.Kit) -> void:
	# the memorial: three stone steps, a plinth with a bronze plaque, a tapering shaft, a bronze wreath on it
	var mp := Vector3(4015.0, 0.25, -15.0)
	for i in 3:
		var sw := 3.6 - i * 0.7
		k.box("stone", mp + Vector3(0, 0.12 + i * 0.24, 0), Vector3(sw, 0.24, sw), 2)
	k.box("stone", mp + Vector3(0, 1.32, 0), Vector3(1.4, 1.3, 1.4), 2)
	k.box("stone", mp + Vector3(0, 2.02, 0), Vector3(1.6, 0.14, 1.6), 0)
	k.box("ochre", mp + Vector3(0, 1.35, 0.71), Vector3(0.9, 0.6, 0.03), 0)
	k.box("ochre", mp + Vector3(0, 1.35, -0.71), Vector3(0.9, 0.6, 0.03), 0)
	k.cyl("stone", mp + Vector3(0, 2.09, 0), 0.6, 0.38, 4.6, 4, 0, Basis(Vector3.UP, PI * 0.25))
	k.cyl("stone", mp + Vector3(0, 6.69, 0), 0.38, 0.02, 0.6, 4, 0, Basis(Vector3.UP, PI * 0.25))
	for i in 12:
		var a := i * TAU / 12.0
		k.box("moss", mp + Vector3(cos(a) * 0.34, 3.2 + sin(a) * 0.34, 0.47), Vector3(0.16, 0.16, 0.08), 0, Basis(Vector3.BACK, a))
	var ml := Dream.label(dream, "TO THE MEN OF MERIDIAN\nWHO SERVED\n1917 \u00b7 1918", mp + Vector3(0, 1.36, 0.735), 22, Color(0.25, 0.2, 0.08), 0.0)
	ml.visibility_range_end = 14.0
	ml.outline_size = 0
	# a five-globe lamp standard: fluted iron column on a square base, four arms and a crown
	var lp := Vector3(3985.0, 0.25, 15.0)
	k.box("black", lp + Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.9), 2)
	k.cyl("black", lp + Vector3(0, 0.7, 0), 0.22, 0.12, 4.0, 8, 0)
	k.cyl("black", lp + Vector3(0, 4.7, 0), 0.16, 0.16, 0.2, 8, 0)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		k.pole("black", lp + Vector3(0, 4.45, 0), lp + d * 0.9 + Vector3(0, 4.65, 0), 0.035)
		k.cyl("paint_white", lp + d * 0.9 + Vector3(0, 4.62, 0), 0.17, 0.17, 0.36, 8, 0)
		k.cyl("black", lp + d * 0.9 + Vector3(0, 4.98, 0), 0.19, 0.04, 0.1, 8, 0)
	k.cyl("paint_white", lp + Vector3(0, 4.9, 0), 0.2, 0.2, 0.42, 8, 0)
	k.cyl("black", lp + Vector3(0, 5.32, 0), 0.22, 0.03, 0.14, 8, 0)
	# urns on pedestals where the hedges end at the gaps in them
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for e: float in [17.6, 22.4]:
				for p: Vector3 in [Vector3(4000.0 + sx * e, 0.25, sz * 30.6), Vector3(4000.0 + sx * 30.6, 0.25, sz * e)]:
					k.box("stone", p + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5), 2)
					k.cyl("stone", p + Vector3(0, 0.9, 0), 0.12, 0.34, 0.42, 10, 0)
					k.cyl("soil", p + Vector3(0, 1.3, 0), 0.3, 0.3, 0.04, 10, 0)
					k.cyl("moss", p + Vector3(0, 1.3, 0), 0.32, 0.12, 0.34, 8, 0)
					k.box("cloth_red", p + Vector3(0.08, 1.52, 0.05), Vector3(0.12, 0.06, 0.12), 0)
					k.box("cloth_red", p + Vector3(-0.1, 1.48, -0.06), Vector3(0.1, 0.05, 0.1), 0)
	# bunting round the plaza: a striped pole at each corner and halfway along each side, the line sagging between them
	# with red, white and blue pennants on it
	var posts: Array = []
	for c in [[-32.0, -32.0], [-9.0, -33.0], [9.0, -33.0], [32.0, -32.0], [33.0, -9.0], [33.0, 9.0], [32.0, 32.0], [9.0, 33.0],
			[-9.0, 33.0], [-32.0, 32.0], [-33.0, 9.0], [-33.0, -9.0]]:
		posts.append(Vector3(4000.0 + float(c[0]), 0.15, float(c[1])))
	var pcol := ["cloth_red", "paint_white", "navy"]
	for i in posts.size():
		var a: Vector3 = posts[i]
		k.cyl("paint_white", a, 0.07, 0.06, 5.4, 8, 2)
		k.cyl("cloth_red", a + Vector3(0, 1.2, 0), 0.075, 0.075, 0.5, 8, 0)
		k.cyl("cloth_red", a + Vector3(0, 3.0, 0), 0.075, 0.075, 0.5, 8, 0)
		k.cyl("ochre", a + Vector3(0, 5.4, 0), 0.1, 0.02, 0.2, 6, 0)
		var b: Vector3 = posts[(i + 1) % posts.size()]
		var top_a := a + Vector3(0, 5.2, 0)
		var top_b := b + Vector3(0, 5.2, 0)
		var n := int(a.distance_to(b) / 0.55)
		var prev := top_a
		for j in range(1, n + 1):
			var t := float(j) / n
			var q := top_a.lerp(top_b, t) - Vector3(0, sin(t * PI) * 1.1, 0)
			k.pole("black", prev, q, 0.008)
			if j < n:
				var dir := (q - prev).normalized()
				var bs := Basis.looking_at(dir.cross(Vector3.UP).normalized(), Vector3.UP)
				k.box(pcol[j % 3], q - Vector3(0, 0.17, 0), Vector3(0.26, 0.26, 0.015), 0, bs * Basis(Vector3.BACK, PI * 0.25))
			prev = q
	# street-name signs at the plaza's corners: a post, two blades, the names
	var names := {-40.0: "SECOND ST", 40.0: "MARKET ST", 3960.0: "HARBOR AVE", 4040.0: "UNION AVE"}
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			# along the avenue's kerb from the corner, which has its newsstand or its poster pillar
			var p := Vector3(4000.0 + sx * 34.6, 0.15, sz * 30.0)
			k.cyl("black", p, 0.05, 0.05, 3.2, 8, 2)
			k.box("paint_white", p + Vector3(0, 3.0, 0), Vector3(1.5, 0.24, 0.04), 0)
			k.box("paint_white", p + Vector3(0, 3.28, 0), Vector3(0.04, 0.24, 1.5), 0)
			k.cyl("black", p + Vector3(0, 3.42, 0), 0.07, 0.01, 0.12, 8, 0)
			var sn: String = names[sz * 40.0]
			var an: String = names[4000.0 + sx * 40.0]
			for side: float in [1.0, -1.0]:
				var l1 := Dream.label(dream, sn, p + Vector3(0, 3.0, 0.025 * side), 26, Color(0.08, 0.1, 0.25), 0.0 if side > 0.0 else PI)
				l1.visibility_range_end = 24.0
				l1.outline_size = 0
				var l2 := Dream.label(dream, an, p + Vector3(0.025 * side, 3.28, 0), 26, Color(0.08, 0.1, 0.25), PI * 0.5 * side)
				l2.visibility_range_end = 24.0
				l2.outline_size = 0
			# a fire alarm post beside it, and a mail box on legs
			var fa := p + Vector3(0, 0, -sz * 2.6)
			k.cyl("cloth_red", fa, 0.09, 0.09, 1.2, 8, 2)
			k.box("cloth_red", fa + Vector3(0, 1.45, 0), Vector3(0.32, 0.5, 0.22), 0)
			k.cyl("cloth_red", fa + Vector3(0, 1.7, 0), 0.16, 0.02, 0.2, 8, 0)
			k.box("paint_white", fa + Vector3(sx * 0.165, 1.5, 0), Vector3(0.01, 0.1, 0.18), 0)
			var mb := p + Vector3(0, 0, -sz * 4.4)
			for lx: float in [-0.22, 0.22]:
				for lz: float in [-0.17, 0.17]:
					k.box("black", mb + Vector3(lx, 0.25, lz), Vector3(0.04, 0.5, 0.04), 0)
			k.box("green_paint", mb + Vector3(0, 0.85, 0), Vector3(0.52, 0.7, 0.42), 2)
			k.cyl("green_paint", mb + Vector3(0, 1.2, -0.21), 0.26, 0.26, 0.42, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
			k.box("black", mb + Vector3(sx * 0.265, 1.05, 0), Vector3(0.01, 0.04, 0.24), 0)

func _bench(k: Frontier.Kit, at: Vector3, yaw: float) -> void:
	# (build 107) slats on cast ends with scrolled arms
	var bs := Basis(Vector3.UP, yaw)
	for i in 5:
		k.box("oak", at + bs * Vector3(0, 0.45 + 0.012 * absf(i - 2.0), 0.22 - i * 0.11), Vector3(2.2, 0.032, 0.085), 0, bs)
	for i in 4:
		k.box("oak", at + bs * Vector3(0, 0.6 + i * 0.105, -0.285 - i * 0.022), Vector3(2.2, 0.085, 0.03), 0, bs * Basis(Vector3.RIGHT, -0.2))
	k.shape(at + bs * Vector3(0, 0.3, 0), Vector3(2.2, 0.36, 0.55), bs)
	for sx: float in [-0.98, 0.0, 0.98]:
		var P := [Vector3(sx, 0.0, 0.3), Vector3(sx, 0.22, 0.22), Vector3(sx, 0.42, 0.26), Vector3(sx, 0.43, -0.24), Vector3(sx, 0.98, -0.37)]
		var Q := [Vector3(sx, 0.42, -0.2), Vector3(sx, 0.2, -0.2), Vector3(sx, 0.0, -0.34)]
		var A := [Vector3(sx, 0.43, 0.24), Vector3(sx, 0.62, 0.27), Vector3(sx, 0.69, 0.19), Vector3(sx, 0.67, -0.04), Vector3(sx, 0.7, -0.3)]
		for L in ([P, Q, A] if sx != 0.0 else [P, Q]):
			for i in L.size() - 1:
				DreamFacade._rod(k, at + bs * L[i], at + bs * L[i + 1], 0.024, "black", 6)

# ---------------------------------------------------------------- the Harbor Line: an American 4-4-0 at the head of the
# train, facing the way it goes (east, out of the station), its tender behind it and four coaches behind that
var engine: Node3D
var chuff: AudioStreamPlayer3D
var whistle_t := 25.0
var cocks: CPUParticles3D
var stack_smoke: CPUParticles3D
var puff := 0.0
const ENGINE_X := 4050.0
func _train() -> void:
	var k := Dream.kit()
	var X := Basis(Vector3.BACK, -PI * 0.5)        # a cylinder's length along +x
	var Z := Basis(Vector3.RIGHT, PI * 0.5)        # along +z: wheels and axles
	# frame and running gear
	k.box("black", Vector3(0.6, 1.05, 0), Vector3(9.6, 0.36, 1.0), 2)
	k.box("red", Vector3(5.35, 1.05, 0), Vector3(0.3, 0.55, 2.7), 0)
	k.box("black", Vector3(5.35, 1.05, 0), Vector3(0.32, 0.12, 2.72), 0)
	for sz: float in [-0.85, 0.85]:
		k.cyl("brass", Vector3(5.5, 1.05, sz), 0.1, 0.1, 0.35, 8, 0, X)
	# the cowcatcher: slats raked back from the rail to the beam
	for i in 9:
		var z := -1.0 + i * 0.25
		k.box("red", Vector3(5.95, 0.55, z), Vector3(1.2, 0.07, 0.07), 0, Basis(Vector3.BACK, -0.62))
	k.box("red", Vector3(6.4, 0.12, 0), Vector3(0.12, 0.1, 2.2), 0)
	# smokebox, its door, the headlamp on top of it, the diamond stack
	k.cyl("black", Vector3(3.1, 2.35, 0), 0.98, 0.98, 1.75, 18, 2, X)
	k.cyl("metal_dk", Vector3(4.85, 2.35, 0), 0.84, 0.84, 0.06, 18, 0, X)
	k.cyl("brass", Vector3(4.9, 2.35, 0), 0.08, 0.08, 0.1, 8, 0, X)
	k.box("black", Vector3(4.35, 3.65, 0), Vector3(0.75, 0.7, 0.7), 0)
	k.box("brass", Vector3(4.35, 4.03, 0), Vector3(0.8, 0.06, 0.75), 0)
	k.box("warm", Vector3(4.74, 3.65, 0), Vector3(0.04, 0.42, 0.42), 0)
	k.cyl("black", Vector3(4.0, 3.2, 0), 0.26, 0.3, 0.7, 12, 0)
	k.cyl("black", Vector3(4.0, 3.9, 0), 0.3, 0.72, 1.0, 14, 0)
	k.cyl("black", Vector3(4.0, 4.9, 0), 0.72, 0.5, 0.45, 14, 0)
	k.cyl("metal_dk", Vector3(4.0, 5.35, 0), 0.5, 0.5, 0.08, 14, 0)
	# the boiler, with its brass bands; sand dome, bell, steam dome, whistle
	k.cyl("black", Vector3(-2.65, 2.35, 0), 0.88, 0.88, 5.8, 18, 2, X)
	for bx: float in [-2.0, -0.5, 1.0, 2.5]:
		k.cyl("brass", Vector3(bx, 2.35, 0), 0.9, 0.9, 0.09, 18, 0, X)
	k.cyl("black", Vector3(1.6, 3.05, 0), 0.4, 0.34, 0.55, 12, 0)
	k.cyl("brass", Vector3(1.6, 3.6, 0), 0.34, 0.12, 0.22, 12, 0)
	k.box("black", Vector3(0.45, 3.35, 0), Vector3(0.08, 0.5, 0.5), 0)
	k.cyl("brass", Vector3(0.45, 3.25, 0), 0.24, 0.16, 0.32, 12, 0)
	k.cyl("brass", Vector3(-0.9, 3.05, 0), 0.42, 0.36, 0.62, 12, 0)
	k.cyl("brass", Vector3(-0.9, 3.67, 0), 0.36, 0.12, 0.22, 12, 0)
	k.cyl("brass", Vector3(-2.25, 3.2, 0.3), 0.05, 0.08, 0.5, 8, 0)
	# running boards and handrails
	for sz: float in [-1.0, 1.0]:
		k.box("black", Vector3(0.0, 1.55, sz * 1.2), Vector3(6.4, 0.06, 0.4), 0)
		k.pole("brass", Vector3(3.0, 2.95, sz * 0.78), Vector3(-2.4, 2.95, sz * 0.78), 0.025)
		# cylinder and steam chest
		k.cyl("black", Vector3(3.1, 1.35, sz * 1.08), 0.38, 0.38, 1.3, 14, 0, X)
		k.box("black", Vector3(3.75, 1.95, sz * 1.0), Vector3(1.1, 0.5, 0.5), 0)
		k.cyl("brass", Vector3(3.05, 1.35, sz * 1.08), 0.4, 0.4, 0.06, 14, 0, X)
	# the wheels: a lead truck of four small ones, four great drivers, rods coupling the drivers to each other and the
	# cylinders
	for wx: float in [3.55, 4.6]:
		for sz: float in [-1.0, 1.0]:
			_wheel(k, Vector3(wx, 0.42, sz * 0.72), 0.42, sz, 8, Z)
	for wx: float in [1.15, -1.15]:
		for sz: float in [-1.0, 1.0]:
			_wheel(k, Vector3(wx, 0.86, sz * 0.72), 0.86, sz, 14, Z)
	for sz: float in [-1.0, 1.0]:
		k.box("steel", Vector3(0.0, 0.62, sz * 0.98), Vector3(2.5, 0.1, 0.06), 0)
		k.box("steel", Vector3(2.3, 0.98, sz * 1.04), Vector3(2.4, 0.11, 0.06), 0, Basis(Vector3.BACK, 0.29))
		k.box("steel", Vector3(3.6, 1.35, sz * 1.04), Vector3(0.5, 0.14, 0.08), 0)
	# the cab: maroon, windows front and side, a black roof curving over, the engineer's number in gold
	k.box("plank_dk", Vector3(-3.6, 1.45, 0), Vector3(2.3, 0.12, 2.9), 2)
	k.box("maroon", Vector3(-2.55, 2.9, -0.85), Vector3(0.12, 2.8, 1.0), 2)
	k.box("maroon", Vector3(-2.55, 2.9, 0.85), Vector3(0.12, 2.8, 1.0), 2)
	k.box("maroon", Vector3(-2.55, 4.0, 0), Vector3(0.12, 0.6, 0.8), 0)
	for sz: float in [-1.0, 1.0]:
		k.box("glass", Vector3(-2.5, 3.35, sz * 0.85), Vector3(0.04, 0.7, 0.6), 0)
		k.box("maroon", Vector3(-3.6, 2.05, sz * 1.42), Vector3(2.2, 1.2, 0.1), 2)
		k.box("maroon", Vector3(-2.75, 3.2, sz * 1.42), Vector3(0.5, 1.1, 0.1), 0)
		k.box("maroon", Vector3(-4.6, 3.2, sz * 1.42), Vector3(0.3, 1.1, 0.1), 0)
		k.box("glass", Vector3(-3.55, 3.25, sz * 1.42), Vector3(1.3, 0.8, 0.04), 0)
		k.box("brass", Vector3(-3.6, 2.68, sz * 1.48), Vector3(2.2, 0.05, 0.03), 0)
		k.box("black", Vector3(-3.6, 4.32, sz * 1.05), Vector3(2.7, 0.1, 1.2), 0, Basis(Vector3.RIGHT, sz * 0.22))
	k.box("black", Vector3(-3.6, 4.42, 0), Vector3(2.7, 0.1, 1.2), 0)
	k.box("black", Vector3(-3.6, 4.52, 0), Vector3(1.6, 0.12, 0.7), 0)
	# the tender: coal heaped in it, its own two trucks, the line's name along the side
	k.box("maroon", Vector3(-7.9, 1.95, 0), Vector3(5.4, 1.6, 2.7), 2)
	k.box("black", Vector3(-7.9, 2.8, 0), Vector3(5.5, 0.12, 2.8), 0)
	k.box("black", Vector3(-7.9, 1.12, 0), Vector3(5.6, 0.12, 2.8), 0)
	k.box("dark", Vector3(-7.6, 2.95, 0), Vector3(4.4, 0.4, 2.4), 0)
	for i in 9:
		k.box("black", Vector3(-9.4 + i * 0.4, 3.15 + (i % 3) * 0.06, -0.8 + (i * 7 % 5) * 0.4), Vector3(0.5, 0.35, 0.45), 0, Basis(Vector3(0.3, 1, 0.2).normalized(), i * 0.7))
	for sz: float in [-1.0, 1.0]:
		k.box("brass", Vector3(-7.9, 2.55, sz * 1.36), Vector3(5.3, 0.04, 0.02), 0)
		k.box("brass", Vector3(-7.9, 1.35, sz * 1.36), Vector3(5.3, 0.04, 0.02), 0)
	for tx: float in [-9.6, -6.2]:
		k.box("black", Vector3(tx, 0.75, 0), Vector3(2.0, 0.25, 2.0), 0)
		for wx: float in [-0.55, 0.55]:
			for sz: float in [-1.0, 1.0]:
				_wheel(k, Vector3(tx + wx, 0.45, sz * 0.72), 0.45, sz, 8, Z)
	_engine_details(k, X, Z)
	engine = Node3D.new()
	engine.name = "Engine"
	add_child(engine)
	engine.position = Vector3(ENGINE_X, 0.0, -180.0)
	k.commit(engine)
	for sz: float in [-1.0, 1.0]:
		var yaw := 0.0 if sz > 0.0 else PI
		Dream.label(engine, "MERIDIAN & HARBOR", Vector3(-7.9, 1.95, sz * 1.38), 74, Color(0.95, 0.82, 0.45), yaw).visibility_range_end = 70.0
		Dream.label(engine, "47", Vector3(-3.6, 2.15, sz * 1.48), 90, Color(0.95, 0.82, 0.45), yaw).visibility_range_end = 70.0
	Dream.label(engine, "47", Vector3(4.89, 2.35, 0), 64, Color(0.95, 0.82, 0.45), PI * 0.5).visibility_range_end = 50.0
	# the coaches: maroon with gold lines, a clerestory roof, a platform at each end, on two four-wheeled trucks
	var c := Dream.kit()
	for i in 4:
		var cx := -18.5 - i * 15.0
		c.box("maroon", Vector3(cx, 2.5, 0), Vector3(13.6, 2.4, 2.8), 2)
		c.box("black", Vector3(cx, 1.2, 0), Vector3(13.6, 0.3, 2.6), 0)
		c.box("black", Vector3(cx, 3.8, 0), Vector3(14.6, 0.18, 3.1), 0)
		c.box("black", Vector3(cx, 4.12, 0), Vector3(12.0, 0.5, 1.5), 0)
		c.box("black", Vector3(cx, 4.42, 0), Vector3(12.4, 0.1, 1.7), 0)
		for sz: float in [-1.0, 1.0]:
			c.box("glass", Vector3(cx, 4.12, sz * 0.76), Vector3(11.0, 0.25, 0.03), 0)
			c.box("brass", Vector3(cx, 3.42, sz * 1.41), Vector3(13.4, 0.05, 0.03), 0)
			c.box("brass", Vector3(cx, 2.05, sz * 1.41), Vector3(13.4, 0.05, 0.03), 0)
			for wi in 8:
				# (build 59) every third window open, its lower sash down, so you can see in
				if (wi + i + int(sz)) % 3 == 0:
					c.box("glass", Vector3(cx - 5.2 + wi * 1.48, 3.0, sz * 1.41), Vector3(0.95, 0.3, 0.03), 0)
					c.box("plank_dk", Vector3(cx - 5.2 + wi * 1.48, 2.4, sz * 1.38), Vector3(0.95, 0.06, 0.06), 0)
				else:
					c.box("glass", Vector3(cx - 5.2 + wi * 1.48, 2.75, sz * 1.41), Vector3(0.95, 0.8, 0.03), 0)
				c.box("cream", Vector3(cx - 5.2 + wi * 1.48, 2.32, sz * 1.42), Vector3(1.05, 0.06, 0.03), 0)
		for ex: float in [-7.35, 7.35]:
			c.box("plank_dk", Vector3(cx + ex, 1.3, 0), Vector3(1.0, 0.1, 2.6), 0)
			for sz: float in [-1.0, 1.0]:
				c.pole("brass", Vector3(cx + ex + signf(ex) * 0.45, 1.35, sz * 1.25), Vector3(cx + ex + signf(ex) * 0.45, 2.4, sz * 1.25), 0.025)
			c.box("plank_dk", Vector3(cx + ex * 0.93, 2.2, 0), Vector3(0.08, 2.0, 0.9), 0)
		for tx: float in [-4.8, 4.8]:
			c.box("black", Vector3(cx + tx, 0.75, 0), Vector3(2.2, 0.25, 2.0), 0)
			for wx: float in [-0.6, 0.6]:
				for sz: float in [-1.0, 1.0]:
					_wheel(c, Vector3(cx + tx + wx, 0.45, sz * 0.72), 0.45, sz, 8, Z)
	_coach_details(c)
	var coaches := Node3D.new()
	coaches.name = "Coaches"
	engine.add_child(coaches)
	c.commit(coaches)
	for i in 4:
		for sz: float in [-1.0, 1.0]:
			var l := Dream.label(coaches, "MERIDIAN & HARBOR", Vector3(-18.5 - i * 15.0, 3.62, sz * 1.43), 60, Color(0.95, 0.82, 0.45), 0.0 if sz > 0.0 else PI)
			l.visibility_range_end = 60.0
	# its breath: the chuff of the air pump and the safety valve, and steam from the cylinder cocks now and then
	chuff = AudioStreamPlayer3D.new()
	var cs = load("res://sfx/d_chuff.ogg")
	if cs:
		cs = cs.duplicate()
		(cs as AudioStreamOggVorbis).loop = true
		chuff.stream = cs
	chuff.unit_size = 6.0
	chuff.max_distance = 60.0
	chuff.volume_db = -6.0
	engine.add_child(chuff)
	chuff.position = Vector3(3.0, 2.0, 0)
	cocks = CPUParticles3D.new()
	cocks.amount = 18
	cocks.lifetime = 0.9
	cocks.emitting = false
	cocks.one_shot = false
	cocks.direction = Vector3(0.3, -0.1, 1)
	cocks.spread = 20.0
	cocks.initial_velocity_min = 2.0
	cocks.initial_velocity_max = 3.5
	cocks.gravity = Vector3(0, 0.8, 0)
	cocks.scale_amount_min = 0.2
	cocks.scale_amount_max = 0.45
	cocks.mesh = dream.steam.mesh if dream.steam else null
	engine.add_child(cocks)
	cocks.position = Vector3(3.1, 0.8, 1.15)
	# (build 59) a lazy drift of smoke from the stack while she stands, and the safety valve feathering
	stack_smoke = CPUParticles3D.new()
	stack_smoke.amount = 14
	stack_smoke.lifetime = 4.0
	stack_smoke.direction = Vector3(-0.4, 1, 0.1)
	stack_smoke.spread = 12.0
	stack_smoke.initial_velocity_min = 0.6
	stack_smoke.initial_velocity_max = 1.1
	stack_smoke.gravity = Vector3(-0.25, 0.15, 0)
	stack_smoke.scale_amount_min = 0.25
	stack_smoke.scale_amount_max = 0.6
	stack_smoke.color = Color(0.42, 0.4, 0.4, 0.7)
	stack_smoke.mesh = dream.steam.mesh if dream.steam else null
	engine.add_child(stack_smoke)
	stack_smoke.position = Vector3(4.0, 5.45, 0)
	stack_smoke.visibility_range_end = 120.0

# (build 59) Ian: "improve the train so it looks so much more realistic, finer details". The engine's plumbing and
# fittings: the air pump on the boiler's flank with its pipes, the injectors under the cab, sand pipes down to the
# rails, the generator and the marker lamps, the valve gear between the cylinders and the drivers, steps and grab
# irons, the bell's yoke, the tender's ladder, toolbox and lamp. All of it in the engine's one merged mesh.
func _engine_details(k: Frontier.Kit, X: Basis, Z: Basis) -> void:
	for sz: float in [-1.0, 1.0]:
		# the air pump on the right flank, the injector on the left, their pipes running forward
		if sz > 0.0:
			k.cyl("black", Vector3(0.9, 1.95, 1.22), 0.2, 0.2, 1.1, 10, 0)
			k.cyl("brass", Vector3(0.9, 3.05, 1.22), 0.22, 0.22, 0.06, 10, 0)
			k.cyl("metal_dk", Vector3(0.9, 1.65, 1.22), 0.17, 0.17, 0.08, 10, 0)
			k.pole("metal_dk", Vector3(0.9, 2.6, 1.1), Vector3(3.3, 2.6, 0.95), 0.035)
			k.pole("metal_dk", Vector3(-2.2, 1.7, 1.1), Vector3(0.7, 1.7, 1.15), 0.04)
		else:
			k.cyl("brass", Vector3(-2.2, 1.45, -1.25), 0.1, 0.1, 0.4, 8, 0, X)
			k.pole("brass", Vector3(-2.0, 1.45, -1.25), Vector3(3.2, 1.85, -0.95), 0.04)
		# a pipe along the boiler top to the whistle, a handrail stanchion line along each side
		k.pole("brass", Vector3(-2.3, 3.05, sz * 0.35), Vector3(1.55, 3.05, sz * 0.35), 0.02)
		for hx: float in [-1.8, 0.0, 1.8]:
			k.pole("brass", Vector3(hx, 2.95, sz * 0.78), Vector3(hx, 2.7, sz * 0.87), 0.015)
		# sand pipes from the dome down in front of each driver
		for wx: float in [1.15, -1.15]:
			k.pole("metal_dk", Vector3(1.6, 2.95, sz * 0.4), Vector3(wx + 0.75, 1.0, sz * 0.75), 0.022)
		# the valve gear: the eccentric crank on the rear driver, the link, the radius rod forward to the crosshead
		k.box("steel", Vector3(-1.15, 0.86, sz * 1.1), Vector3(0.1, 0.36, 0.06), 0, Basis(Vector3.BACK, 0.5))
		k.box("metal_dk", Vector3(-0.2, 1.4, sz * 1.12), Vector3(0.14, 0.55, 0.06), 0, Basis(Vector3.BACK, 0.15))
		k.box("steel", Vector3(0.9, 1.55, sz * 1.12), Vector3(2.2, 0.07, 0.05), 0, Basis(Vector3.BACK, -0.05))
		k.box("steel", Vector3(2.35, 1.35, sz * 1.1), Vector3(0.5, 0.06, 0.25), 0)
		# the crosshead guides behind the cylinders
		k.box("steel", Vector3(2.0, 1.48, sz * 1.08), Vector3(1.2, 0.05, 0.12), 0)
		k.box("steel", Vector3(2.0, 1.22, sz * 1.08), Vector3(1.2, 0.05, 0.12), 0)
		# steps up to the running board and the cab, with grab irons
		k.box("black", Vector3(4.6, 0.85, sz * 1.25), Vector3(0.35, 0.05, 0.3), 0)
		k.box("black", Vector3(-2.9, 0.75, sz * 1.35), Vector3(0.45, 0.05, 0.3), 0)
		k.box("black", Vector3(-2.9, 1.15, sz * 1.35), Vector3(0.45, 0.05, 0.3), 0)
		k.pole("brass", Vector3(-2.6, 1.6, sz * 1.5), Vector3(-2.6, 3.4, sz * 1.5), 0.02)
		# marker lamps on the smokebox shoulders, green for an extra
		k.box("black", Vector3(4.2, 3.2, sz * 0.75), Vector3(0.2, 0.25, 0.2), 0)
		k.box("glass_green", Vector3(4.31, 3.2, sz * 0.75), Vector3(0.02, 0.14, 0.14), 0)
		# the tender: ladder, the toolbox, the back-up lamp
		for ry in 5:
			k.box("metal_dk", Vector3(-10.62, 1.4 + ry * 0.3, sz * 0.9), Vector3(0.04, 0.03, 0.4), 0)
		k.box("black", Vector3(-6.0, 3.05, sz * 1.05), Vector3(1.2, 0.35, 0.4), 0)
	k.pole("metal_dk", Vector3(-10.62, 1.4, -0.7), Vector3(-10.62, 2.8, -0.7), 0.02)
	k.pole("metal_dk", Vector3(-10.62, 1.4, 0.7), Vector3(-10.62, 2.8, 0.7), 0.02)
	k.box("black", Vector3(-10.4, 3.2, 0), Vector3(0.3, 0.3, 0.3), 0)
	k.box("warm", Vector3(-10.56, 3.2, 0), Vector3(0.02, 0.18, 0.18), 0)
	# the generator behind the stack, the bell's yoke, the whistle and the safety valves on the steam dome
	k.cyl("metal_dk", Vector3(3.2, 3.4, 0), 0.16, 0.16, 0.5, 10, 0, X)
	k.box("black", Vector3(0.45, 3.4, 0), Vector3(0.12, 0.08, 0.65), 0)
	k.cyl("brass", Vector3(-0.9, 3.85, 0.18), 0.05, 0.05, 0.25, 6, 0)
	k.cyl("brass", Vector3(-0.9, 3.85, -0.18), 0.05, 0.05, 0.25, 6, 0)
	# number plate frame and the hinges on the smokebox door, the coupler on the pilot beam
	k.cyl("brass", Vector3(4.92, 2.35, 0), 0.32, 0.32, 0.03, 16, 0, X)
	for hy: float in [-0.4, 0.4]:
		k.box("metal_dk", Vector3(4.92, 2.35 + hy, 0.4), Vector3(0.04, 0.08, 0.6), 0)
	k.box("metal_dk", Vector3(5.7, 1.05, 0), Vector3(0.6, 0.18, 0.2), 0)
	# the brake shoes against the drivers, the equalising beams
	for wx: float in [1.15, -1.15]:
		for sz: float in [-1.0, 1.0]:
			k.box("metal_dk", Vector3(wx - 0.85, 0.75, sz * 0.72), Vector3(0.1, 0.5, 0.14), 0, Basis(Vector3.BACK, 0.15))
	for sz: float in [-1.0, 1.0]:
		k.box("black", Vector3(0.0, 0.95, sz * 0.6), Vector3(3.2, 0.12, 0.1), 0)

# (build 59) the coaches' finer parts: framed windows with a few people at them, roof vents along the clerestory,
# the diaphragms between cars, steps down from the platforms, truss rods and the battery box under the floor, the
# car number at each end, the couplers
func _coach_details(c: Frontier.Kit) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1923
	for i in 4:
		var cx := -18.5 - i * 15.0
		for sz: float in [-1.0, 1.0]:
			for wi in 9:
				c.box("black", Vector3(cx - 5.94 + wi * 1.48, 2.75, sz * 1.415), Vector3(0.08, 0.86, 0.02), 0)
			c.box("black", Vector3(cx, 3.17, sz * 1.415), Vector3(11.9, 0.05, 0.02), 0)
			# passengers: heads and shoulders against about half the windows
			# the open windows: the dark of the inside, and somebody sitting at most of them
			for wi in 8:
				if (wi + i + int(sz)) % 3 == 0:
					var px := cx - 5.2 + wi * 1.48
					c.box("dark", Vector3(px, 2.62, sz * 1.412), Vector3(0.95, 0.5, 0.02), 0)
					if r.randf() < 0.75:
						px += r.randf_range(-0.18, 0.18)
						c.box(["navy", "black", "maroon", "plank_dk", "cream"][r.randi() % 5], Vector3(px, 2.5, sz * 1.418), Vector3(0.42, 0.26, 0.02), 0)
						c.box("bone", Vector3(px, 2.72, sz * 1.42), Vector3(0.17, 0.2, 0.02), 0)
						if r.randf() < 0.7:
							c.box(["black", "plank_dk", "maroon"][r.randi() % 3], Vector3(px, 2.84, sz * 1.422), Vector3(0.26, 0.06, 0.02), 0)
			# the truss rods with their queen posts, under the floor
			c.pole("metal_dk", Vector3(cx - 3.6, 1.05, sz * 0.9), Vector3(cx - 1.5, 0.65, sz * 0.9), 0.025)
			c.pole("metal_dk", Vector3(cx - 1.5, 0.65, sz * 0.9), Vector3(cx + 1.5, 0.65, sz * 0.9), 0.025)
			c.pole("metal_dk", Vector3(cx + 1.5, 0.65, sz * 0.9), Vector3(cx + 3.6, 1.05, sz * 0.9), 0.025)
			for qx: float in [-1.5, 1.5]:
				c.box("metal_dk", Vector3(cx + qx, 0.85, sz * 0.9), Vector3(0.08, 0.4, 0.08), 0)
			# steps down from each end platform
			for ex: float in [-7.0, 7.0]:
				c.box("black", Vector3(cx + ex, 1.0, sz * 1.25), Vector3(0.5, 0.04, 0.3), 0)
				c.box("black", Vector3(cx + ex, 0.7, sz * 1.25), Vector3(0.5, 0.04, 0.3), 0)
		c.box("black", Vector3(cx + 0.5, 0.85, 0), Vector3(1.4, 0.5, 0.8), 0)
		# vents along the clerestory roof
		for vx in 6:
			c.cyl("black", Vector3(cx - 5.0 + vx * 2.0, 4.47, 0.45), 0.1, 0.1, 0.18, 8, 0)
			c.cyl("black", Vector3(cx - 5.0 + vx * 2.0, 4.47, -0.45), 0.1, 0.1, 0.18, 8, 0)
		# the diaphragm to the next car, and the couplers
		c.box("rubber", Vector3(cx - 7.6, 2.4, 0), Vector3(0.4, 2.2, 1.2), 0)
		c.box("metal_dk", Vector3(cx + 7.7, 1.1, 0), Vector3(0.5, 0.18, 0.2), 0)

# (build 59) a cart's or a cab's wheel: an iron tyre on a wooden rim, spokes and a hub, its axle along bs's X. (They
# were flat dark discs.)
static func spoked_wheel(k: Frontier.Kit, tyre: String, wood: String, c: Vector3, r: float, bs: Basis, spokes := 10, w := 0.07) -> void:
	var segs := 14
	var seg_l := TAU * r / segs * 1.08
	for i in segs:
		var a := i * TAU / segs
		var rb := bs * Basis(Vector3.RIGHT, a)
		k.box(tyre, c + rb * Vector3(0, r - 0.025, 0), Vector3(w, 0.05, seg_l), 0, rb)
		k.box(wood, c + rb * Vector3(0, r - 0.07, 0), Vector3(w * 0.8, 0.05, seg_l * 0.9), 0, rb)
	for i in spokes:
		var a := (i + 0.5) * TAU / spokes
		var rb := bs * Basis(Vector3.RIGHT, a)
		k.box(wood, c + rb * Vector3(0, r * 0.5, 0), Vector3(0.03, r * 0.9, 0.035), 0, rb)
	k.cyl(wood, c - bs.x * 0.07, r * 0.16, r * 0.16, 0.14, 8, 0, bs * Basis(Vector3.BACK, PI * 0.5))
	k.cyl(tyre, c - bs.x * 0.1, r * 0.07, r * 0.07, 0.2, 6, 0, bs * Basis(Vector3.BACK, PI * 0.5))

func _wheel(k: Frontier.Kit, c: Vector3, r: float, side: float, spokes: int, Z: Basis) -> void:
	var w := 0.12
	k.cyl("black", c - Vector3(0, 0, w * 0.5), r, r, w, 18, 0, Z)
	k.cyl("red", c - Vector3(0, 0, w * 0.5 - side * 0.01), r * 0.84, r * 0.84, w, 18, 0, Z)
	k.cyl("brass", c - Vector3(0, 0, 0.09 - side * 0.04), r * 0.16, r * 0.16, 0.18, 8, 0, Z)
	if spokes > 8:
		for i in spokes:
			var a := i * TAU / spokes
			k.box("red", c + Vector3(cos(a), sin(a), 0) * r * 0.42 + Vector3(0, 0, side * 0.075), Vector3(r * 0.8, 0.06, 0.04), 0, Basis(Vector3.BACK, a))
		# the counterweight
		k.box("black", c + Vector3(0, -r * 0.45, side * 0.08), Vector3(r * 0.8, r * 0.35, 0.05), 0)

# ---------------------------------------------------------------- the shops: a keeper at the door of every one near
# you, with what they sell out under the window
var keepers: Array = []
var sf_keeper := {}            # shopfront index -> keeper slot
var keep_t := 0.0
var bark_t := 8.0
const KEEPERS := 14
func _shops() -> void:
	var k := Dream.kit()
	var sfs: Array = dream.shopfronts
	for i in sfs.size():
		var sf: Dictionary = sfs[i]
		var kind: Array = KINDS.get(String(sf.n), ["d23_dry_goods", "shopkeeper", "none"])
		var out := float(sf.out)
		var zf := float(sf.zf)
		var door := float(sf.x) + float(sf.w) * 0.3
		# (build 59) a shop you can walk into is traded with at its counter, the keeper behind it; the rest at the door
		if bool(sf.get("room", false)):
			var ctr: Vector2 = sf.ctr
			main.objects.add_dynamic({"_k": "point", "id": "dshop:%d" % i, "x": ctr.x, "z": ctr.y + out * 0.9, "y": 0.9, "r": 2.0})
		else:
			main.objects.add_dynamic({"_k": "point", "id": "dshop:%d" % i, "x": door - 0.5, "z": zf + out * 0.9, "y": 0.75, "r": 2.6})
		_display(k, String(kind[2]), Vector3(float(sf.x) - float(sf.w) * 0.15, 0.15, zf + out * 0.42), minf(float(sf.w) * 0.42, 3.2), out, String(sf.n))
	dream._commit(k, "Shopfronts")
	for i in KEEPERS:
		var p := _person(5100 + i * 37)
		p["sf"] = -1
		(p.m as Node3D).visible = false
		keepers.append(p)

func _display(k: Frontier.Kit, kind: String, at: Vector3, w: float, out: float, sname: String) -> void:
	var y := at.y
	match kind:
		"bread", "fruit", "books", "bottles", "crates":
			# a trestle table under the window
			k.box("plank_dk", at + Vector3(0, 0.75, 0), Vector3(w, 0.06, 0.55), 2)
			for sx: float in [-0.5, 0.5]:
				k.box("plank_dk", at + Vector3(sx * (w - 0.2), 0.37, 0), Vector3(0.06, 0.74, 0.5), 0)
			var n := int(w / 0.5)
			for i in n:
				var p := at + Vector3(-w * 0.5 + 0.25 + i * (w - 0.5) / maxf(1.0, n - 1), 0.78, 0)
				match kind:
					"bread":
						var frr := RandomNumberGenerator.new()
						DreamFit.good(k, "BAKERY", "ochre", p, 0.34, 0.2, frr, Vector3(1, 0, 0))
						k.lathe(p + Vector3(0, 0, 0.14), Basis(), [[0.0, 0.0, "earth"], [0.09, 0.01, "earth"], [0.1, 0.05, "ochre"], [0.0, 0.11, "ochre"]], 10)
					"fruit":
						k.box("plank_v", p + Vector3(0, 0.08, 0), Vector3(0.42, 0.16, 0.45), 0)
						var frr := RandomNumberGenerator.new()
						frr.seed = i + int(at.x)
						DreamFit.fruit(k, p + Vector3(0, 0.14, 0), 0.42, 0.45, ["enam_red", "ochre", "leaf", "enam_buff"][i % 4], frr)
					"books":
						for j in 3:
							k.box(["maroon", "navy", "green_paint", "cream"][(i + j) % 4], p + Vector3(-0.12 + j * 0.12, 0.12, 0), Vector3(0.1, 0.24, 0.3), 0)
					"bottles":
						var frr := RandomNumberGenerator.new()
						frr.seed = i
						DreamFit.good(k, "SAL", ["glass_green", "enam_brown", "enam_red"][i % 3], p, 0.36, 0.3, frr, Vector3(0, 0, out))
					"crates":
						k.box("plank_v", p + Vector3(0, 0.13, 0), Vector3(0.44, 0.26, 0.42), 0)
		"barrels":
			for i in 3:
				k.cyl("log", at + Vector3(-0.6 + i * 0.6, 0.0, 0.05), 0.26, 0.26, 0.8, 10, 2)
				k.cyl("metal_dk", at + Vector3(-0.6 + i * 0.6, 0.62, 0.05), 0.27, 0.27, 0.05, 10, 0)
		"flowers":
			# (build 64) zinc buckets of cut flowers, a different kind in each, the stems standing in water
			var fr3 := RandomNumberGenerator.new()
			fr3.seed = int(at.x * 13.0 + at.z * 7.0)
			var fk2 := dream.flora_kit(at)
			for i in 4:
				var p2 := at + Vector3(-0.75 + i * 0.5, 0.0, 0.05)
				k.cyl("metal_dk", p2, 0.18, 0.2, 0.45, 8, 0)
				var kind2: int = [DreamFlora.ROSE, DreamFlora.TULIP, DreamFlora.DAISY, DreamFlora.SPIKE][i]
				var col2: Color = [DreamFlora.REDS[0], DreamFlora.REDS[5], DreamFlora.REDS[3], DreamFlora.REDS[9]][i]
				for j in 9:
					var a2 := fr3.randf() * TAU
					var rr2 := fr3.randf_range(0.0, 0.12)
					var root := p2 + Vector3(cos(a2) * rr2, 0.4, sin(a2) * rr2)
					DreamFlora.plant(fk2, root, kind2, col2.lerp(Color.WHITE, fr3.randf_range(0.0, 0.15)), fr3.randf_range(0.32, 0.5), fr3, 1)
		"sign":
			# a sandwich board on the pavement
			var bp := at + Vector3(w * 0.25, 0, out * 0.35)
			for s: float in [-1.0, 1.0]:
				k.box("black", bp + Vector3(0, 0.5, s * 0.16), Vector3(0.6, 0.9, 0.04), 0, Basis(Vector3.RIGHT, -s * 0.2))
			# (build 59) the lettering sized to the board, so a long word like MILLINERY isn't wider than it, and tilted
			# the way the board leans on either side of the street
			var word := sname.split(" ")[0]
			var fnt := ThemeDB.fallback_font
			var wpx := maxf(fnt.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x, fnt.get_string_size("OPEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x)
			var l := Dream.label(dream, "OPEN\n" + word, bp + Vector3(0, 0.52, out * 0.205), 38, Color(0.95, 0.92, 0.8), 0.0 if out > 0.0 else PI)
			l.pixel_size = minf(0.0055, 0.48 / maxf(1.0, wpx))
			l.outline_size = 4
			l.visibility_range_end = 25.0
			l.rotation.x = -0.2
		_:
			pass

func label(id: String) -> Variant:
	if dream.stuck:
		return null
	if id.begins_with("dshop:"):
		var i := int(id.substr(6))
		if not sf_keeper.has(i):
			return null
		var kind: Array = KINDS.get(String(dream.shopfronts[i].n), ["", "shopkeeper"])
		# (build 62) every keeper talks first now, and trades from there
		return ("Talk to the " if Game.DIALOGUE.has("d23k_" + String(kind[0]).trim_prefix("d23_")) else "Trade with the ") + String(kind[1])
	if id.begins_with("dcart:"):
		var c: Array = CARTS[int(id.substr(6))]
		return "Buy from the " + String(c[1])
	return null

func use(id: String) -> void:
	if label(id) == null:
		return
	var v := ""
	var who := ""
	var line := ""
	if id.begins_with("dshop:"):
		var sf: Dictionary = dream.shopfronts[int(id.substr(6))]
		var kind: Array = KINDS.get(String(sf.n), ["d23_dry_goods", "shopkeeper"])
		v = String(kind[0])
		who = String(kind[1]).capitalize()
		line = String(BARK.get(String(sf.n), BARKS[rng.randi() % BARKS.size()]))
		# (build 59) four of the trades have an errand for you: their keeper talks first, and trades from there
		var dk := "d23k_" + v.trim_prefix("d23_")
		if Game.DIALOGUE.has(dk):
			main.start_dialog(null, dk)
			return
	else:
		var c: Array = CARTS[int(id.substr(6))]
		v = String(c[0])
		who = String(c[1]).capitalize()
		line = NEWSIES[rng.randi() % NEWSIES.size()] if String(c[4]) == "news" else "What'll it be?"
	Game.msg("%s: \"%s\"" % [who, line])
	main.hud.screens.open_trade(v)

func _keepers_tick(d: float, pp: Vector3) -> void:
	keep_t -= d
	if keep_t <= 0.0:
		keep_t = 0.7
		var sfs: Array = dream.shopfronts
		var order: Array = range(sfs.size())
		var dist := func(i: int) -> float: return Vector2(float(sfs[i].x) - pp.x, float(sfs[i].zf) - pp.z).length()
		order.sort_custom(func(a, b): return dist.call(a) < dist.call(b))
		var want: Array = order.slice(0, KEEPERS)
		var cam := get_viewport().get_camera_3d()
		for ki in keepers.size():
			var kp: Dictionary = keepers[ki]
			var cur := int(kp.sf)
			if cur >= 0 and cur in want:
				continue
			if force <= 0.0 and cur >= 0 and dist.call(cur) < 45.0 and _seen(cam, (kp.m as Node3D).global_position):
				continue
			for t in want:
				if sf_keeper.has(t):
					continue
				var at := _keeper_at(sfs[t])
				if force <= 0.0 and at.distance_to(pp) < 24.0 and _seen(cam, at):
					continue
				if cur >= 0:
					sf_keeper.erase(cur)
				sf_keeper[t] = ki
				kp.sf = t
				var m: Node3D = kp.m
				m.position = at
				m.rotation.y = 0.0 if float(sfs[t].out) > 0.0 else PI
				kp["st"] = -1
				break
	for kp in keepers:
		if int(kp.sf) < 0:
			continue
		var m: Node3D = kp.m
		var dd := m.global_position.distance_to(pp)
		if not _lod(kp, dd, d):
			continue
		var sf: Dictionary = dream.shopfronts[int(kp.sf)]
		if dream.stuck:
			_face_you(kp, d)
			_play(kp.ap, "Idle")
		elif dd < 4.5:
			_face_you(kp, d)
			_play(kp.ap, "Idle_Talking")
			bark_t -= d
			if bark_t <= 0.0:
				bark_t = 14.0
				var kind: Array = KINDS.get(String(sf.n), ["", "shopkeeper"])
				Game.msg("%s: \"%s\"" % [String(kind[1]).capitalize(), String(BARK.get(String(sf.n), BARKS[rng.randi() % BARKS.size()]))])
		else:
			m.rotation.y = lerp_angle(m.rotation.y, 0.0 if float(sf.out) > 0.0 else PI, 1.0 - exp(-3.0 * d))
			_play(kp.ap, "Idle_Talking" if int(kp.sf) % 3 == 0 else "Idle")

func _keeper_at(sf: Dictionary) -> Vector3:
	if bool(sf.get("room", false)):
		var ctr: Vector2 = sf.ctr
		return Vector3(ctr.x, 0.17, ctr.y - float(sf.out) * 0.75)
	var door := float(sf.x) + float(sf.w) * 0.3
	var x := door - 1.0
	# (not on top of one of the street's hydrants, out at the kerb since build 66)
	var kz := float(sf.zf) + float(sf.out) * 0.6
	var hs: Array = Dream.inst.hydrants if Dream.inst != null else []
	for hy: Vector2 in hs:
		if absf(x - hy.x) < 0.9 and absf(kz - hy.y) < 1.3:
			x = door + 1.0
	return Vector3(x, 0.15, kz)

# is a point in view (in front of the camera, close enough to matter)
func _seen(cam: Camera3D, p: Vector3) -> bool:
	if cam == null:
		return false
	return cam.global_transform.basis.z.dot(p - cam.global_position) < 2.0

# ---------------------------------------------------------------- the carts and the newsies
var sellers: Array = []
func _carts() -> void:
	var k := Dream.kit()
	for i in CARTS.size():
		var c: Array = CARTS[i]
		var at: Vector3 = c[2]
		var yaw := float(c[3])
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var kind := String(c[4])
		var cart := at + fwd * 1.15
		var bs := Basis(Vector3.UP, yaw)
		match kind:
			"news":
				pass
			"shine":
				# a high chair on a box, a footrest, the brushes and tins
				k.box("plank_dk", cart + Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 0.8), 2, bs)
				k.box("maroon", cart + bs * Vector3(0, 0.9, 0.15), Vector3(0.7, 0.12, 0.55), 0, bs)
				k.box("maroon", cart + bs * Vector3(0, 1.25, 0.38), Vector3(0.7, 0.6, 0.1), 0, bs)
				k.box("brass", cart + bs * Vector3(0, 0.66, -0.42), Vector3(0.4, 0.06, 0.2), 0, bs)
			_:
				# a handcart: a box on two big wheels and a leg, a striped umbrella over it
				k.box("cream" if kind != "hot_dogs" else "paint_white", cart + Vector3(0, 0.9, 0), Vector3(1.5, 0.6, 0.8), 2, bs)
				k.box("green_paint" if kind != "hot_dogs" else "red", cart + Vector3(0, 1.22, 0), Vector3(1.55, 0.06, 0.85), 0, bs)
				for sx: float in [-1.0, 1.0]:
					var wc := cart + bs * Vector3(sx * 0.82, 0.45, 0.3)
					spoked_wheel(k, "metal_dk", "plank_dk", wc, 0.45, bs, 10)
					k.box("plank_dk", cart + bs * Vector3(sx * 0.6, 0.3, -0.35), Vector3(0.06, 0.6, 0.06), 0, bs)
				k.pole("plank_dk", cart + Vector3(0, 1.2, 0), cart + Vector3(0, 2.5, 0), 0.03)
				k.cyl("canvas_red" if i % 2 == 0 else "canvas_green", cart + Vector3(0, 2.25, 0), 1.25, 0.05, 0.45, 8, 0)
				if kind == "flowers":
					# (build 64) bunches of real flowers on the cart, heads up out of their paper
					var fr4 := RandomNumberGenerator.new()
					fr4.seed = 4242
					var fk3 := dream.flora_kit(cart)
					for j in 4:
						var bp := cart + bs * Vector3(-0.5 + j * 0.33, 1.25, 0)
						k.cyl("cream", bp, 0.1, 0.16, 0.12, 6, 0)
						var col3: Color = DreamFlora.REDS[[0, 3, 2, 5][j]]
						for f in 7:
							var ro := bp + Vector3(fr4.randf_range(-0.07, 0.07), 0.05, fr4.randf_range(-0.07, 0.07))
							DreamFlora.plant(fk3, ro, [DreamFlora.ROSE, DreamFlora.DAISY, DreamFlora.ROSE, DreamFlora.TULIP][j], col3, fr4.randf_range(0.22, 0.32), fr4, 0)
				else:
					var frr := RandomNumberGenerator.new()
					frr.seed = i
					for j in 4 if kind == "fruit" else 0:
						DreamFit.fruit(k, cart + bs * Vector3(-0.54 + j * 0.36, 1.25, 0), 0.34, 0.55, ["enam_red", "ochre", "leaf", "enam_buff"][j], frr)
					for j in 4 if kind != "fruit" else 0:
						var col: String = {"peanuts": ["ochre", "earth"], "hot_dogs": ["metal_dk", "red"], "fruit": ["red", "ochre"]}.get(kind, ["ochre", "red"])[j % 2]
						k.box(col, cart + bs * Vector3(-0.5 + j * 0.33, 1.32, 0), Vector3(0.24, 0.14, 0.4), 0, bs)
				if kind == "peanuts":
					k.cyl("brass", cart + bs * Vector3(0.5, 1.25, 0), 0.04, 0.04, 0.7, 8, 0)
		main.objects.add_dynamic({"_k": "point", "id": "dcart:%d" % i, "x": cart.x if kind != "news" else at.x, "z": cart.z if kind != "news" else at.z, "y": at.y + 0.6, "r": 2.6})
		var p := _person(7300 + i * 53, 0 if kind in ["news", "shine"] else -1, "flatcap" if kind in ["news", "shine"] else "?")
		var m: Node3D = p.m
		m.position = at
		m.rotation.y = yaw
		if kind in ["news", "shine"]:
			m.scale *= 0.84
		p["yaw"] = yaw
		p["kind"] = kind
		p["call_t"] = rng.randf_range(4.0, 20.0)
		sellers.append(p)
	dream._commit(k, "Carts")

func _sellers_tick(d: float, pp: Vector3) -> void:
	for p in sellers:
		var m: Node3D = p.m
		var dd := m.global_position.distance_to(pp)
		if not _lod(p, dd, d):
			continue
		if dream.stuck or dd < 4.0:
			_face_you(p, d)
			_play(p.ap, "Idle" if dream.stuck else "Idle_Talking")
		else:
			m.rotation.y = lerp_angle(m.rotation.y, float(p.yaw), 1.0 - exp(-3.0 * d))
			_play(p.ap, "Idle")
		# the newsies shout the headlines
		if String(p.kind) == "news" and not dream.stuck and dd < 14.0:
			p.call_t = float(p.call_t) - d
			if float(p.call_t) <= 0.0:
				p.call_t = rng.randf_range(16.0, 28.0)
				Game.msg("Newsie: \"%s\"" % NEWSIES[rng.randi() % NEWSIES.size()])

# ---------------------------------------------------------------- the walkers: round the blocks, the plaza, the
# station hall, the platform, the wharf
var routes: Array = []
var walkers: Array = []
var relo_i := 0
var fr := 0
const WALKERS := 32
func _route(pts: Array, y: float) -> void:
	var p: Array = pts.duplicate()
	p.append(pts[0])
	var cum: Array = [0.0]
	var c := Vector3.ZERO
	for i in range(1, p.size()):
		cum.append(float(cum[i - 1]) + (p[i] as Vector3).distance_to(p[i - 1]))
	for q in pts:
		c += q
	c /= pts.size()
	var rad := 0.0
	for q in pts:
		rad = maxf(rad, (q as Vector3).distance_to(c))
	routes.append({"p": p, "cum": cum, "len": float(cum[cum.size() - 1]), "c": c, "rad": rad, "y": y})

func _routes() -> void:
	for bx: Vector2 in Dream._block_cols():
		for bz: Vector2 in Dream._block_rows():
			var cx := (bx.x + bx.y) * 0.5
			var cz := (bz.x + bz.y) * 0.5
			if absf(cx - 4000.0) < 36.0 and absf(cz) < 36.0:
				continue
			var x0 := bx.x - 0.8
			var x1 := bx.y + 0.8
			var z0 := bz.x - 1.3
			var z1 := bz.y + 1.3
			_route([Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)], 0.15)
	for h: float in [32.2, 9.6]:
		_route([Vector3(4000 - h, 0, -h), Vector3(4000 + h, 0, -h), Vector3(4000 + h, 0, h), Vector3(4000 - h, 0, h)], 0.2)
	_route([Vector3(3962, 0, -140), Vector3(4038, 0, -140), Vector3(4038, 0, -148), Vector3(3962, 0, -148)], 0.1)
	_route([Vector3(3944, 0, -166), Vector3(4056, 0, -166), Vector3(4056, 0, -172.2), Vector3(3944, 0, -172.2)], 0.1)
	_route([Vector3(3915, 0, 141), Vector3(4085, 0, 141), Vector3(4085, 0, 144.5), Vector3(3915, 0, 144.5)], 0.25)

func _rpos(r: Dictionary, s: float) -> Array:
	var L := float(r.len)
	s = fposmod(s, L)
	var pts: Array = r.p
	var cum: Array = r.cum
	var i := 0
	while i < pts.size() - 2 and s > float(cum[i + 1]):
		i += 1
	var a: Vector3 = pts[i]
	var b: Vector3 = pts[i + 1]
	var f := (s - float(cum[i])) / maxf(0.001, float(cum[i + 1]) - float(cum[i]))
	return [a.lerp(b, clampf(f, 0.0, 1.0)), (b - a).normalized()]

func _walkers() -> void:
	for i in WALKERS:
		var p := _person(9100 + i * 71)
		p["r"] = 0
		p["s"] = 0.0
		p["dir"] = 1.0 if i % 2 == 0 else -1.0
		p["spd"] = rng.randf_range(1.15, 1.5)
		p["side"] = 0.32
		p["lead"] = -1
		p["moving"] = true
		walkers.append(p)
		# every fifth one has company, arm in arm
		if i % 5 == 0:
			var q := _person(9100 + i * 71 + 1)
			q["lead"] = walkers.size() - 1
			q["side"] = 0.32 - 0.62
			q["dir"] = p.dir
			q["spd"] = p.spd
			q["moving"] = true
			walkers.append(q)
	_scatter.call_deferred()

# at the start: everyone somewhere near you
func _scatter() -> void:
	for w in walkers:
		if int(w.lead) < 0:
			_relocate(w, true)

func _relocate(w: Dictionary, now := false) -> void:
	var pp := _pp()
	var cam := get_viewport().get_camera_3d()
	var cands: Array = []
	for i in routes.size():
		if (routes[i].c as Vector3).distance_to(pp) < float(routes[i].rad) + 62.0:
			cands.append(i)
	if cands.is_empty():
		return
	for t in 12:
		var ri: int = cands[rng.randi() % cands.size()]
		var s := rng.randf() * float(routes[ri].len)
		var p: Vector3 = _rpos(routes[ri], s)[0]
		var dd := p.distance_to(pp)
		if dd > 74.0 or (not now and dd < 34.0 and _seen(cam, p)) or (not now and dd < 3.0):
			continue
		w.r = ri
		w.s = s
		return

func _walkers_tick(d: float, pp: Vector3) -> void:
	# one or two of those you've left behind come round to where you are (out of sight)
	for t in 2:
		relo_i = (relo_i + 1) % walkers.size()
		var w0: Dictionary = walkers[relo_i]
		if int(w0.lead) < 0 and (w0.m as Node3D).global_position.distance_to(pp) > 82.0:
			_relocate(w0)
	var near := 0
	fr += 1
	for wi in walkers.size():
		var w: Dictionary = walkers[wi]
		var m: Node3D = w.m
		var lead := int(w.lead)
		var far := int(w.get("st", 0)) == 2
		var dt := d
		# far off and out of sight: moved along now and then, not every frame
		if far:
			w["fa"] = float(w.get("fa", 0.0)) + d
			if (fr + (lead if lead >= 0 else wi)) % 8 != 0:
				continue
			dt = float(w.fa)
			w.fa = 0.0
		var moving: bool
		if lead >= 0:
			var L: Dictionary = walkers[lead]
			w.r = L.r
			w.s = L.s
			w.dir = L.dir
			moving = bool(L.moving)
		else:
			moving = not dream.stuck
			if moving and not far:
				var r0: Array = _rpos(routes[int(w.r)], float(w.s) + float(w.dir) * 0.9)
				if (r0[0] as Vector3).distance_to(Vector3(pp.x, 0, pp.z)) < 1.1 and absf(pp.y - float(routes[int(w.r)].y)) < 1.5:
					moving = false
			w.moving = moving
			if moving:
				w.s = float(w.s) + float(w.dir) * float(w.spd) * dt
		var res := _rpos(routes[int(w.r)], float(w.s))
		var dv: Vector3 = (res[1] as Vector3) * float(w.dir)
		var pos: Vector3 = res[0] + Vector3(-dv.z, 0, dv.x) * float(w.side)
		pos.y = float(routes[int(w.r)].y)
		m.position = pos
		var dd := pos.distance_to(pp)
		if dd < 22.0:
			near += 1
		if int(w.get("st", 0)) != 0 and not dream.stuck:
			m.rotation.y = atan2(dv.x, dv.z)
		if not _lod(w, dd, dt):
			continue
		if dream.stuck:
			_face_you(w, d)
			_play(w.ap, "Idle")
			continue
		var want := atan2(dv.x, dv.z)
		m.rotation.y = lerp_angle(m.rotation.y, want, 1.0 - exp(-9.0 * d))
		_play(w.ap, "Walk" if moving else "Idle", float(w.spd) / 1.35 if moving else 1.0)
	# the hubbub: louder with more people round you
	if crowd:
		var v := -60.0 if dream.stuck else -38.0 + minf(near, 14) * 1.3
		crowd.volume_db = lerpf(crowd.volume_db, v, minf(1.0, d * 1.5))

# ---------------------------------------------------------------- people standing about: waiting for the tram,
# for the train, talking, sitting on the benches
var standers: Array = []
var crowd: AudioStreamPlayer
const STAND := [[3995.7, 0.15, -62.0, PI * 0.5, "Idle"], [3995.7, 0.15, -63.4, PI * 0.5, "Idle"], [4004.3, 0.15, 62.0, -PI * 0.5, "Idle"],
	[4004.3, 0.15, 63.5, -PI * 0.5, "Idle"], [3978.0, 0.25, -27.0, 2.07, "Idle_Talking"], [3979.1, 0.25, -27.6, -1.07, "Idle_Talking"],
	[4019.0, 0.25, 24.0, -2.36, "Idle_Talking"], [4018.2, 0.25, 25.0, 0.78, "Idle"], [3992.0, 0.1, -132.5, 2.07, "Idle_Talking"], [3993.1, 0.1, -133.1, -1.07, "Idle_Talking"],
	[4012.0, 0.1, -155.0, PI, "Idle"], [3962.0, 0.1, -170.4, PI, "Idle"], [3989.0, 0.1, -170.6, PI, "Idle"], [4026.0, 0.1, -170.3, PI, "Idle"],
	[4044.0, 0.25, 139.2, -0.4, "Idle"], [3950.0, 0.25, 137.0, PI, "Idle"], [3990.0, 0.25, 148.3, 0.0, "Idle"],
	[3970.0, 0.06, -143.52, 0.0, "Sitting_Idle"], [4000.0, 0.06, -143.52, 0.0, "Sitting_Idle"], [4030.0, 0.06, -143.52, 0.0, "Sitting_Idle"],
	# (build 111) and more in the station: at the ticket windows, at the lunch counter, waiting on the benches
	[3962.2, 0.1, -154.6, PI, "Idle"], [3965.1, 0.1, -154.7, PI, "Idle_Talking"], [3970.7, 0.1, -154.6, PI, "Idle"], [3983.4, 0.1, -133.6, 0.0, "Idle"],
	[4014.0, 0.1, -133.2, 0.2, "Idle_Talking"], [4001.6, 0.1, -139.6, 0.1, "Idle_Talking"], [3986.2, 0.06, -143.52, 0.0, "Sitting_Idle"], [4015.8, 0.06, -144.48, PI, "Sitting_Idle"],
	[4040.0, 0.1, -139.9, 1.2, "Idle_Talking"], [4034.3, 0.1, -157.3, PI, "Idle"],
	[3980.0, 0.31, -10.5, 0.0, "Sitting_Idle"], [4020.0, 0.31, 10.5, PI, "Sitting_Idle"]]
func _standers() -> void:
	for i in STAND.size():
		var s: Array = STAND[i]
		var p := _person(11300 + i * 29)
		var m: Node3D = p.m
		m.position = Vector3(float(s[0]), float(s[1]), float(s[2]))
		m.rotation.y = float(s[3])
		p["yaw"] = float(s[3])
		p["anim"] = String(s[4])
		p["noimp"] = String(s[4]).begins_with("Sitting")
		standers.append(p)
		# luggage beside the ones waiting for the train
		if float(s[2]) < -165.0 and String(s[4]) != "Sitting_Idle":
			var k := Dream.kit()
			k.box("maroon" if i % 2 == 0 else "earth", Vector3(0.55, 0.22, 0.1), Vector3(0.6, 0.42, 0.22), 0)
			k.box("brass", Vector3(0.55, 0.45, 0.1), Vector3(0.18, 0.04, 0.04), 0)
			var n := Node3D.new()
			add_child(n)
			n.position = m.position
			n.rotation.y = m.rotation.y
			k.commit(n)

func _standers_tick(d: float, pp: Vector3) -> void:
	for p in standers:
		var m: Node3D = p.m
		var dd := m.global_position.distance_to(pp)
		if not _lod(p, dd, d):
			continue
		if dream.stuck and String(p.anim) != "Sitting_Idle":
			_face_you(p, d)
			_play(p.ap, "Idle")
		else:
			_play(p.ap, String(p.anim))

# ---------------------------------------------------------------- traffic: motorcars round the middle blocks, horses
# and wagons round the outer ones; each line waits while you're in its way (and the cars for the tram)
var vehicles: Array = []
var loops: Array = []
var horn_t := 0.0
func _vehicles() -> void:
	loops = [
		{"p": [Vector3(3922, 0, -78), Vector3(4078, 0, -78), Vector3(4078, 0, 78), Vector3(3922, 0, 78)], "spd": 5.0, "tram": true},
		{"p": [Vector3(4082, 0, 118), Vector3(4082, 0, -118), Vector3(4118, 0, -118), Vector3(4118, 0, 118)], "spd": 2.1, "tram": false},
		{"p": [Vector3(3882, 0, -118), Vector3(3882, 0, 118), Vector3(3918, 0, 118), Vector3(3918, 0, -118)], "spd": 2.1, "tram": false}]
	for L in loops:
		var p: Array = (L.p as Array).duplicate()
		p.append(L.p[0])
		var cum: Array = [0.0]
		for i in range(1, p.size()):
			cum.append(float(cum[i - 1]) + (p[i] as Vector3).distance_to(p[i - 1]))
		L["p"] = p
		L["cum"] = cum
		L["len"] = float(cum[cum.size() - 1])
		L["wait"] = false
	var cols := [Color(0.05, 0.05, 0.05), Color(0.12, 0.14, 0.22), Color(0.25, 0.08, 0.08), Color(0.05, 0.05, 0.05), Color(0.16, 0.2, 0.14)]
	# (build 59) "better traffic": five motor cars round the ring instead of three, and a hansom cab on each outer loop
	for i in 5:
		var c: Node3D = dream._car(cols[i])
		vehicles.append({"n": c, "loop": 0, "s": i / 5.0, "yaw": 0.0, "driver": _car_driver(c, 15100 + i * 23)})
	# (build 62) "people in the cars driving": the three round the plaza too, and a motorman and a conductor on each tram
	for c in dream.cars:
		car_crew.append(_car_driver(c[0], 15300 + car_crew.size() * 29))
	for tn in [dream.tram, dream.tram2]:
		if tn:
			for e: float in [-1.0, 1.0]:
				var mm := _person(15500 + car_crew.size() * 31, 0, "cap")
				mm["noimp"] = true
				var mn: Node3D = mm.m
				remove_child(mn)
				(tn as Node3D).add_child(mn)
				mn.position = Vector3(-0.15 if e > 0.0 else 0.15, 0.9, e * 5.45)
				mn.rotation.y = -atan2(_model_fwd.x, _model_fwd.z) + (0.0 if e > 0.0 else PI)
				car_crew.append(mm)
	for li: float in [1, 2]:
		for i in 3:
			var wg := _wagon(li * 10 + i, i == 1) if i < 2 else _cab(li * 10 + i)
			vehicles.append({"n": wg.n, "loop": li, "s": i / 3.0 + 0.1, "yaw": 0.0, "horse": wg.horse, "driver": wg.driver, "clop": wg.clop})

# a driver at the wheel of a motor car: on the left, as in America, both hands on the wheel, a hat on
var car_crew: Array = []
func _car_driver(c: Node3D, seed: int) -> Dictionary:
	var dr := _person(seed, 0 if seed % 5 != 2 else 1, "?")
	dr["noimp"] = true
	var dm: Node3D = dr.m
	remove_child(dm)
	c.add_child(dm)
	seat(dm, Vector3(0.32, 0.98, -0.12), "drive")
	return dr

func _wagon(seed: int, covered: bool) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var k := Dream.kit()
	var X := Basis(Vector3.BACK, PI * 0.5)
	k.box("plank", Vector3(0, 1.0, -1.7), Vector3(1.5, 0.12, 2.7), 2)
	for sx: float in [-0.72, 0.72]:
		k.box("plank_dk", Vector3(sx, 1.25, -1.7), Vector3(0.08, 0.45, 2.7), 0)
	k.box("plank_dk", Vector3(0, 1.25, -3.02), Vector3(1.5, 0.45, 0.08), 0)
	# (build 62) the driver's box: a bench up at the front, its back, and the footboard he braces his boots on
	k.box("plank_dk", Vector3(0, 1.43, -0.25), Vector3(1.3, 0.14, 0.45), 0)
	k.box("plank_dk", Vector3(0, 1.73, -0.49), Vector3(1.3, 0.46, 0.06), 0)
	for sx: float in [-0.6, 0.6]:
		k.box("plank_dk", Vector3(sx, 1.22, -0.25), Vector3(0.08, 0.32, 0.4), 0)
	k.box("plank_dk", Vector3(0, 1.08, 0.2), Vector3(1.3, 0.05, 0.5), 0, Basis(Vector3.RIGHT, -0.25))
	for w in [[-0.2, 0.5], [-2.7, 0.6]]:
		for sx: float in [-1.0, 1.0]:
			var r := float(w[1])
			k.cyl("plank_dk", Vector3(sx * 0.8 - 0.04, r, float(w[0])), r, r, 0.08, 14, 0, X)
			for j in 6:
				var a := j * PI / 6.0
				k.box("plank_dk", Vector3(sx * 0.8, r, float(w[0])), Vector3(0.04, r * 1.9, 0.05), 0, Basis(Vector3.RIGHT, a))
	for sx: float in [-0.45, 0.45]:
		k.pole("plank_dk", Vector3(sx, 1.0, 0.0), Vector3(sx * 0.85, 1.0, 2.6), 0.035)
	if covered:
		for i in 4:
			k.box("canvas", Vector3(0, 2.1, -0.6 - i * 0.75), Vector3(1.55, 0.06, 0.78), 0)
		for sx: float in [-1.0, 1.0]:
			k.box("canvas", Vector3(sx * 0.76, 1.65, -1.75), Vector3(0.04, 0.9, 2.9), 0)
	else:
		for i in 5:
			k.box(["plank_v", "earth", "plank_v", "straw", "plank_v"][i], Vector3(-0.35 + (i % 2) * 0.7, 1.35, -1.0 - i * 0.45), Vector3(0.6, 0.5, 0.42), 0)
	k.commit(n)
	if covered:
		for sx: float in [-1.0, 1.0]:
			Dream.label(n, "MERIDIAN DAIRY", Vector3(sx * 0.8, 1.7, -1.75), 48, Color(0.25, 0.2, 0.15), PI * 0.5 * sx).visibility_range_end = 30.0
	# (build 62) a real-sized horse in the shafts, in its collar and bridle
	var horse := horse(n, seed * 7 + 3, "harness")
	horse.position = Vector3(0, 0, 1.85)
	horse.walk(2.1)
	var dr := _person(13100 + seed * 17, 0, "flatcap" if seed % 2 == 0 else "bowler")
	dr["noimp"] = true
	var dm: Node3D = dr.m
	remove_child(dm)
	n.add_child(dm)
	seat(dm, Vector3(0, 1.5, -0.22))
	var clop := AudioStreamPlayer3D.new()
	var cs = load("res://sfx/d_clop.ogg")
	if cs:
		cs = cs.duplicate()
		(cs as AudioStreamOggVorbis).loop = true
		clop.stream = cs
	clop.unit_size = 4.0
	clop.max_distance = 45.0
	clop.volume_db = -4.0
	n.add_child(clop)
	clop.position = Vector3(0, 0.3, 1.7)
	return {"n": n, "horse": horse, "driver": dr, "clop": clop}

# (build 62) a horse for whoever needs one: DreamHorse, a horse of a horse's size and shape, its own walk and idle;
# every one is ticked from here, close ones each frame and far ones now and then
var all_horses: Array = []
func horse(at: Node3D, seed: int, tack := "") -> DreamHorse:
	var h := DreamHorse.make(seed, tack)
	at.add_child(h)
	all_horses.append(h)
	return h

func _crew_tick(d: float, pp: Vector3) -> void:
	for c in car_crew:
		_lod(c, (c.m as Node3D).global_position.distance_to(pp), d)

func _horses_tick(d: float, pp: Vector3) -> void:
	for h: DreamHorse in all_horses:
		if not h.is_visible_in_tree():
			continue
		var dd := h.global_position.distance_to(pp)
		if dd > 100.0:
			continue
		h.tick(d, dd < 40.0)

# (build 59) a hansom cab: two tall wheels, the closed cab with its doors and window, the driver's perch up behind
# it, shafts forward to the horse. Ian asked for horses: they pull these round the outer streets with the wagons.
func _cab(seed: int) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var k := Dream.kit()
	var body: String = ["black", "maroon", "navy"][seed % 3]
	k.box(body, Vector3(0, 1.55, -0.5), Vector3(1.4, 1.3, 1.3), 2)
	k.box("black", Vector3(0, 2.25, -0.55), Vector3(1.5, 0.1, 1.5), 0)
	k.box(body, Vector3(0, 1.0, 0.25), Vector3(1.3, 0.25, 0.4), 0)
	k.box("glass", Vector3(0, 1.85, 0.16), Vector3(1.1, 0.5, 0.03), 0)
	for sx: float in [-1.0, 1.0]:
		k.box("glass", Vector3(sx * 0.71, 1.8, -0.5), Vector3(0.02, 0.45, 0.6), 0)
		k.box("brass", Vector3(sx * 0.6, 1.95, 0.2), Vector3(0.12, 0.18, 0.12), 0)
		DreamLife.spoked_wheel(k, "metal_dk", "black", Vector3(sx * 0.82, 0.75, -0.55), 0.75, Basis(), 12, 0.06)
		k.pole("plank_dk", Vector3(sx * 0.45, 1.0, 0.3), Vector3(sx * 0.42, 1.05, 2.6), 0.03)
	k.pole("metal_dk", Vector3(-0.82, 0.75, -0.55), Vector3(0.82, 0.75, -0.55), 0.04)
	# the driver's seat high at the back, and the reins
	k.box("plank_dk", Vector3(0, 2.45, -1.35), Vector3(0.6, 0.08, 0.45), 0)
	k.box("plank_dk", Vector3(0, 2.1, -1.4), Vector3(0.12, 0.7, 0.12), 0)
	k.commit(n)
	var hh := horse(n, seed * 5 + 1, "harness")
	hh.position = Vector3(0, 0, 1.85)
	hh.walk(2.1)
	var dr := _person(14100 + seed * 19, 0, "bowler")
	dr["noimp"] = true
	var dm: Node3D = dr.m
	remove_child(dm)
	n.add_child(dm)
	seat(dm, Vector3(0, 2.49, -1.35))
	var clop := AudioStreamPlayer3D.new()
	var cs = load("res://sfx/d_clop.ogg")
	if cs:
		cs = cs.duplicate()
		(cs as AudioStreamOggVorbis).loop = true
		clop.stream = cs
	clop.unit_size = 4.0
	clop.max_distance = 45.0
	clop.volume_db = -4.0
	n.add_child(clop)
	clop.position = Vector3(0, 0.3, 1.7)
	return {"n": n, "horse": hh, "driver": dr, "clop": clop}

# (build 59) horses about the city, standing: a mounted policeman by the clock tower, a cab and its horse at the
# station's rank, a saddle horse tied at a rail on Market Street. They shift and stamp and swish (the idle), and the
# policeman's horse walks a slow round of the plaza's edge now and then.
# (build 62) sitting properly: Ian's picture had the wagon's driver down in the cart bed and the riders perched on
# their horses' backs with their legs out in front, as on a chair. Two poses, worked out once from the sitting clip:
# "sit" as it is, and "ride", the same with the thighs turned down and out round a horse's barrel and the lower legs
# hanging to the stirrups. seat() then puts a person's seat bones on a seat's top, facing the way of what they sit on.
static var _pose_lib: AnimationLibrary
static var _sit_pelvis := Vector3(0, 0.5, 0)
static var _ride_pelvis := Vector3(0, 0.5, 0)
static var _drive_pelvis := Vector3(0, 0.5, 0)
static var _model_fwd := Vector3.BACK

# every bone's place in the model at a clip's first frame
static func _anim_globals(skel: Skeleton3D, M: Transform3D, a: Animation) -> Dictionary:
	var rot := {}
	var pos := {}
	for i in a.get_track_count():
		var nm := String(a.track_get_path(i).get_concatenated_subnames())
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			rot[nm] = a.rotation_track_interpolate(i, 0.0)
		elif a.track_get_type(i) == Animation.TYPE_POSITION_3D:
			pos[nm] = a.position_track_interpolate(i, 0.0)
	var G := {}
	for b in skel.get_bone_count():
		var nm := skel.get_bone_name(b)
		var rest := skel.get_bone_rest(b)
		var q: Quaternion = rot.get(nm, rest.basis.get_rotation_quaternion())
		var t := Transform3D(Basis(q) * Basis.from_scale(rest.basis.get_scale()), pos.get(nm, rest.origin))
		var pb := skel.get_bone_parent(b)
		G[b] = (G[pb] if pb >= 0 and G.has(pb) else M) * t
	return G

# (build 107) how townspeople stand. The idle everyone shares is a fighter's: feet a yard apart, elbows out, fists shut.
# Theirs is that one with its legs brought under them, its arms let down and its hands open; it breathes and shifts as
# before. Made once, by turning the same bones a set amount through the whole clip, and shared by everybody.
static var _ease_lib: AnimationLibrary
static func _at_ease(m: Node3D) -> void:
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := m.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap == null or skel == null or not ap.has_animation_library("") or not ap.has_animation("Idle"):
		return
	if _ease_lib == null:
		var old := ap.get_animation_library("")
		_ease_lib = AnimationLibrary.new()
		for k in old.get_animation_list():
			_ease_lib.add_animation(k, _eased(old.get_animation(k), skel, m, k == "Idle") if k in ["Idle", "Idle_Talking"] else old.get_animation(k))
	ap.remove_animation_library("")
	ap.add_animation_library("", _ease_lib)

static func _eased(src: Animation, skel: Skeleton3D, m: Node3D, arms: bool) -> Animation:
	var a := src.duplicate(true) as Animation
	var M := Transform3D()
	var nd: Node = skel
	while nd != null and nd != m:
		if nd is Node3D:
			M = (nd as Node3D).transform * M
		nd = nd.get_parent()
	M = M.orthonormalized()
	var trk := {}
	var ptrk := {}
	for i in a.get_track_count():
		var nm := String(a.track_get_path(i).get_concatenated_subnames())
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			trk[nm] = i
		elif a.track_get_type(i) == Animation.TYPE_POSITION_3D:
			ptrk[nm] = i
	var fwd := Vector3.BACK
	# turn bone b, through the whole clip, by what brings its first moment to point along dir
	var aim := func(b: String, child: String, dir: Vector3) -> void:
		var G := _anim_globals(skel, M, a)
		var bi := skel.find_bone(b)
		var ci := skel.find_bone(child)
		if bi < 0 or ci < 0 or not trk.has(b):
			return
		var now := ((G[ci] as Transform3D).origin - (G[bi] as Transform3D).origin).normalized()
		var R := Quaternion(now, dir.normalized())
		var Pq := (G[skel.get_bone_parent(bi)] as Transform3D).basis.get_rotation_quaternion()
		var L := Pq.inverse() * R * Pq
		for k in a.track_get_key_count(trk[b]):
			a.track_set_key_value(trk[b], k, (L * (a.track_get_key_value(trk[b], k) as Quaternion)).normalized())
	for s: float in [-1.0, 1.0]:
		var sd := "l" if s > 0.0 else "r"
		aim.call("thigh_" + sd, "calf_" + sd, Vector3(s * -0.012, -1.0, 0.07 if s > 0.0 else 0.02))
		aim.call("calf_" + sd, "foot_" + sd, Vector3(s * 0.012, -1.0, -0.07))
		# the foot flat, turned a little out
		var G := _anim_globals(skel, M, a)
		var f := skel.find_bone("foot_" + sd)
		if trk.has("foot_" + sd):
			var want := Quaternion(Vector3.UP, s * 0.22) * (M * skel.get_bone_global_rest(f)).basis.get_rotation_quaternion()
			var Pq := (G[skel.get_bone_parent(f)] as Transform3D).basis.get_rotation_quaternion()
			var i: int = trk["foot_" + sd]
			var q := Pq.inverse() * want
			for k in a.track_get_key_count(i):
				a.track_set_key_value(i, k, q)
		if arms:
			aim.call("upperarm_" + sd, "lowerarm_" + sd, Vector3(s * 0.23, -1.0, -0.05))
			aim.call("lowerarm_" + sd, "hand_" + sd, Vector3(s * -0.02, -1.0, 0.2))
			aim.call("hand_" + sd, "middle_01_" + sd, Vector3(s * -0.03, -1.0, 0.1))
			for fg in ["index", "middle", "ring", "pinky", "thumb"]:
				for j in ["01", "02", "03"]:
					var nm := "%s_%s_%s" % [fg, j, sd]
					var bi := skel.find_bone(nm)
					if bi >= 0 and trk.has(nm):
						var rq := skel.get_bone_rest(bi).basis.get_rotation_quaternion()
						for k in a.track_get_key_count(trk[nm]):
							a.track_set_key_value(trk[nm], k, rq.slerp(a.track_get_key_value(trk[nm], k), 0.3))
	# straighter legs reach further: the hips come up to match
	var G2 := _anim_globals(skel, M, a)
	var fl := skel.find_bone("foot_l")
	var dy := (M * skel.get_bone_global_rest(fl)).origin.y - minf((G2[fl] as Transform3D).origin.y, (G2[skel.find_bone("foot_r")] as Transform3D).origin.y)
	if ptrk.has("pelvis"):
		var pb := skel.get_bone_parent(skel.find_bone("pelvis"))
		var up := ((G2[pb] as Transform3D) if pb >= 0 else M).basis.orthonormalized().inverse() * Vector3(0, dy, 0)
		for k in a.track_get_key_count(ptrk["pelvis"]):
			a.track_set_key_value(ptrk["pelvis"], k, (a.track_get_key_value(ptrk["pelvis"], k) as Vector3) + up)
	return a

# (build 107) waving from a ship's rail: an arm up, the forearm going over and back
static var _wave_lib: AnimationLibrary
static func waving(m: Node3D, at := 0.0) -> void:
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := m.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap == null or skel == null or _ease_lib == null:
		return
	if _wave_lib == null:
		_wave_lib = AnimationLibrary.new()
		var a := _ease_lib.get_animation("Idle").duplicate(true) as Animation
		var M := Transform3D()
		var nd: Node = skel
		while nd != null and nd != m:
			if nd is Node3D:
				M = (nd as Node3D).transform * M
			nd = nd.get_parent()
		M = M.orthonormalized()
		var trk := {}
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				trk[String(a.track_get_path(i).get_concatenated_subnames())] = i
		var set_to := func(b: String, child: String, dir: Vector3) -> Quaternion:
			var G := _anim_globals(skel, M, a)
			var bi := skel.find_bone(b)
			var ci := skel.find_bone(child)
			var R := Quaternion(((G[ci] as Transform3D).origin - (G[bi] as Transform3D).origin).normalized(), dir.normalized())
			var Pq := (G[skel.get_bone_parent(bi)] as Transform3D).basis.get_rotation_quaternion()
			var q := (Pq.inverse() * R * Pq * (a.rotation_track_interpolate(trk[b], 0.0))).normalized()
			while a.track_get_key_count(trk[b]) > 0:
				a.track_remove_key(trk[b], 0)
			a.rotation_track_insert_key(trk[b], 0.0, q)
			return q
		if trk.has("upperarm_r") and trk.has("lowerarm_r"):
			set_to.call("upperarm_r", "lowerarm_r", Vector3(-0.7, 0.6, 0.3))
			var qa: Quaternion = set_to.call("lowerarm_r", "hand_r", Vector3(-0.5, 0.9, 0.2))
			var qb: Quaternion = set_to.call("lowerarm_r", "hand_r", Vector3(0.45, 0.95, 0.2))
			var n := maxi(2, int(a.length / 0.42) / 2 * 2)
			for i in n + 1:
				a.rotation_track_insert_key(trk["lowerarm_r"], a.length * i / n, qa if i % 2 == 0 else qb)
		a.loop_mode = Animation.LOOP_LINEAR
		_wave_lib.add_animation("wave", a)
	if not ap.has_animation_library("rail"):
		ap.add_animation_library("rail", _wave_lib)
	ap.play("rail/wave")
	ap.seek(at, true)
	ap.speed_scale = 0.85 + fposmod(at * 0.37, 0.3)

static func _make_poses(rider: Node3D) -> void:
	var ap := rider.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := rider.find_child("Skeleton3D", true, false) as Skeleton3D
	_pose_lib = AnimationLibrary.new()
	if ap == null or skel == null or not ap.has_animation("Sitting_Idle"):
		return
	var src := ap.get_animation("Sitting_Idle")
	_pose_lib.add_animation("sit", src)
	var a := src.duplicate(true) as Animation
	# the skeleton's place in the model
	var M := Transform3D()
	var nd: Node = skel
	while nd != null and nd != rider:
		if nd is Node3D:
			M = (nd as Node3D).transform * M
		nd = nd.get_parent()
	var trk := {}
	var prefix := ""
	for i in a.get_track_count():
		var np := a.track_get_path(i)
		prefix = String(np.get_concatenated_names())
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			trk[String(np.get_concatenated_subnames())] = i
	var G := _anim_globals(skel, M, a)
	var pel := skel.find_bone("pelvis")
	if pel < 0:
		return
	_sit_pelvis = (G[pel] as Transform3D).origin
	# at the wheel: the clip for it, its own seat height
	if ap.has_animation("Driving"):
		var dv := ap.get_animation("Driving")
		_pose_lib.add_animation("drive", dv)
		_drive_pelvis = (_anim_globals(skel, M, dv)[pel] as Transform3D).origin
	# which way the model faces: the way its sitting thighs point
	var fwd := Vector3.ZERO
	for sd in ["l", "r"]:
		var th := skel.find_bone("thigh_" + sd)
		var ca := skel.find_bone("calf_" + sd)
		fwd += (G[ca] as Transform3D).origin - (G[th] as Transform3D).origin
	fwd.y = 0.0
	_model_fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
	var up := Vector3.UP
	for sd in ["l", "r"]:
		var th := skel.find_bone("thigh_" + sd)
		var ca := skel.find_bone("calf_" + sd)
		var ft := skel.find_bone("foot_" + sd)
		var Gt: Transform3D = G[th]
		var Gc: Transform3D = G[ca]
		var Gf: Transform3D = G[ft]
		var lat := Gt.origin - _sit_pelvis
		lat -= _model_fwd * lat.dot(_model_fwd)
		lat.y = 0.0
		lat = lat.normalized()
		var t1 := (lat * 0.25 - up * 0.33 + _model_fwd * 0.17).normalized()
		var t2 := (lat * 0.04 - up * 0.96 - _model_fwd * 0.16).normalized()
		var R1 := Quaternion((Gc.origin - Gt.origin).normalized(), t1)
		var nGt := Transform3D(Basis(R1) * Gt.basis, Gt.origin)
		var Gc2 := nGt * (Gt.affine_inverse() * Gc)
		var Gf2 := nGt * (Gt.affine_inverse() * Gf)
		var R2 := Quaternion((Gf2.origin - Gc2.origin).normalized(), t2)
		var nGc := Transform3D(Basis(R2) * Gc2.basis, Gc2.origin)
		var Gp: Transform3D = G[skel.get_bone_parent(th)]
		var lt := (Gp.affine_inverse() * nGt).basis.get_rotation_quaternion()
		var lc := (nGt.affine_inverse() * nGc).basis.get_rotation_quaternion()
		for e in [["thigh_" + sd, lt], ["calf_" + sd, lc]]:
			var i: int = trk.get(e[0], -1)
			if i < 0:
				i = a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(i, NodePath(prefix + ":" + String(e[0])))
			while a.track_get_key_count(i) > 0:
				a.track_remove_key(i, 0)
			a.rotation_track_insert_key(i, 0.0, e[1])
			a.rotation_track_insert_key(i, a.length, e[1])
	# (build 66) the hands on the reins: low over the withers, a hand apart and a forearm in front of the belly, elbows
	# down at the sides (they used to stay on the thighs as on a bench, floating over the saddle with nothing in them)
	for sd in ["l", "r"]:
		var ua := skel.find_bone("upperarm_" + sd)
		var la := skel.find_bone("lowerarm_" + sd)
		var hb := skel.find_bone("hand_" + sd)
		if ua < 0 or la < 0 or hb < 0:
			continue
		var Gu: Transform3D = G[ua]
		var Gl: Transform3D = G[la]
		var Gh: Transform3D = G[hb]
		var lat := Gu.origin - _sit_pelvis
		lat -= _model_fwd * lat.dot(_model_fwd)
		lat.y = 0.0
		lat = lat.normalized()
		var T := _sit_pelvis + _model_fwd * 0.3 + up * 0.17 + lat * 0.08
		var la_len := (Gl.origin - Gu.origin).length()
		var lb_len := (Gh.origin - Gl.origin).length()
		var to := T - Gu.origin
		var dd := clampf(to.length(), 0.05, (la_len + lb_len) * 0.985)
		var dir := to.normalized()
		var pole := lat * 0.5 - up - _model_fwd * 0.2
		var perp := (pole - dir * pole.dot(dir)).normalized()
		var ca := clampf((la_len * la_len + dd * dd - lb_len * lb_len) / (2.0 * la_len * dd), -1.0, 1.0)
		var E := Gu.origin + dir * la_len * ca + perp * la_len * sqrt(1.0 - ca * ca)
		var Tc := Gu.origin + dir * dd
		var R1 := Quaternion((Gl.origin - Gu.origin).normalized(), (E - Gu.origin).normalized())
		var nGu := Transform3D(Basis(R1) * Gu.basis, Gu.origin)
		var Gl2 := nGu * (Gu.affine_inverse() * Gl)
		var Gh2 := nGu * (Gu.affine_inverse() * Gh)
		var R2 := Quaternion((Gh2.origin - Gl2.origin).normalized(), (Tc - Gl2.origin).normalized())
		var nGl := Transform3D(Basis(R2) * Gl2.basis, Gl2.origin)
		var Gpa: Transform3D = G[skel.get_bone_parent(ua)]
		var lu := (Gpa.affine_inverse() * nGu).basis.get_rotation_quaternion()
		var ll := (nGu.affine_inverse() * nGl).basis.get_rotation_quaternion()
		for e in [["upperarm_" + sd, lu], ["lowerarm_" + sd, ll]]:
			var i: int = trk.get(e[0], -1)
			if i < 0:
				i = a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(i, NodePath(prefix + ":" + String(e[0])))
			while a.track_get_key_count(i) > 0:
				a.track_remove_key(i, 0)
			a.rotation_track_insert_key(i, 0.0, e[1])
			a.rotation_track_insert_key(i, a.length, e[1])
	_ride_pelvis = _sit_pelvis
	_pose_lib.add_animation("ride", a)

# sit m (a person) with their seat on top (in m's parent's space), facing along the parent's +z; pose "sit" or "ride"
static func seat(m: Node3D, top: Vector3, pose := "sit") -> void:
	if _pose_lib == null:
		_make_poses(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and not ap.has_animation_library("dream"):
		ap.add_animation_library("dream", _pose_lib)
	var yaw := -atan2(_model_fwd.x, _model_fwd.z)
	var b := Basis(Vector3.UP, yaw)
	var pel: Vector3 = _ride_pelvis if pose == "ride" else (_drive_pelvis if pose == "drive" else _sit_pelvis)
	# the hip joints sit about 11 cm over the seat they rest on
	m.position = top + Vector3(0, 0.11, 0) - b * pel
	m.rotation = Vector3(0, yaw, 0)
	if ap and ap.has_animation("dream/" + pose):
		ap.play("dream/" + pose)
		ap.speed_scale = 1.0

var mounted: Dictionary = {}
func _horses() -> void:
	# the mounted policeman: a navy coat, a cap, astride (sitting, as near as we have)
	var mp := Node3D.new()
	add_child(mp)
	var hh := horse(mp, 2, "ridden")
	var rider := townsfolk({"fem": false, "hat": "cap", "coat": Color(0.1, 0.12, 0.22)}, 4711)
	# (build 62) astride, in the saddle, riding with the horse's back as it walks
	add_child(rider)
	hh.mount(rider)
	for g in rider.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = 70.0
	mounted = {"n": mp, "horse": hh, "rider": rider, "t": 0.0, "walk": false}
	mp.position = Vector3(4037.2, 0.0, 33.0)
	mp.rotation.y = PI
	hh.idle()
	# the cab rank at the station: a cab, its horse eating from a nosebag, the cabbie up on his perch
	var cab := _cab(77)
	var cn: Node3D = cab.n
	cn.position = Vector3(4014.0, 0.0, -122.6)
	cn.rotation.y = PI * 0.5
	(cab.horse as DreamHorse).idle()
	(cab.clop as AudioStreamPlayer3D).queue_free()
	# a saddle horse at a hitching rail outside the Heron's street, the rail and a water trough
	var k := Dream.kit()
	var hr := Vector3(3975.0, 0.15, 44.4)
	k.box("plank_dk", hr + Vector3(0, 1.0, 0), Vector3(2.6, 0.1, 0.1), 2)
	for sx: float in [-1.2, 1.2]:
		k.box("plank_dk", hr + Vector3(sx, 0.5, 0), Vector3(0.12, 1.0, 0.12), 2)
	k.box("plank_v", hr + Vector3(2.2, 0.35, 0.3), Vector3(1.6, 0.6, 0.6), 2)
	k.box("glass", hr + Vector3(2.2, 0.62, 0.3), Vector3(1.45, 0.02, 0.45), 0)
	dream._commit(k, "HitchingRail")
	var sh := Node3D.new()
	add_child(sh)
	# (build 62) saddled and bridled, its head to the rail
	var h2 := horse(sh, 5, "saddle")
	h2.idle()
	sh.position = hr + Vector3(0, -0.15, -1.75)
	sh.rotation.y = 0.0

# the policeman's slow round: every couple of minutes a walk along the plaza's east side and back
func _mounted_tick(d: float, pp: Vector3) -> void:
	if mounted.is_empty():
		return
	var mp: Node3D = mounted.n
	var far := mp.global_position.distance_to(pp) > 110.0
	mp.visible = not far
	if far or dream.stuck:
		return
	mounted.t = float(mounted.t) + d
	var cyc := fmod(float(mounted.t), 150.0)
	var hz: DreamHorse = mounted.horse
	# out along the edge of the plaza (z from 33 to -33) and back
	var walking := cyc > 90.0
	if walking:
		var u := (cyc - 90.0) / 60.0
		var z := 33.0 - 66.0 * (u * 2.0 if u < 0.5 else 2.0 - u * 2.0)
		var going := u < 0.5
		var target := Vector3(4037.2, 0.0, z)
		# not into you
		if Vector2(target.x - pp.x, target.z - pp.z).length() > 2.6:
			mp.position = target
		mp.rotation.y = lerp_angle(mp.rotation.y, PI if going else 0.0, 1.0 - exp(-3.0 * d))
	elif mp.position.z > 32.0:
		mp.rotation.y = lerp_angle(mp.rotation.y, PI, 1.0 - exp(-2.0 * d))
	if walking != bool(mounted.walk):
		mounted.walk = walking
		if walking:
			hz.walk(2.2)
		else:
			hz.idle()

# (build 59) "more dynamism": pigeons on the plaza that clatter up when you walk at them and settle again; flags on
# the tall buildings and the clock tower stirring in the wind; a little smoke from chimneys; a traffic policeman on
# his box at the plaza's north-west corner, turning and waving the cars on.
var pigeons: MultiMesh
var pig: Array = []
var cop: Dictionary = {}
func _street_life() -> void:
	# pigeons: one draw for all of them
	pigeons = MultiMesh.new()
	pigeons.transform_format = MultiMesh.TRANSFORM_3D
	pigeons.use_colors = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	DreamCrowd._box(st, Vector3(0, 0.1, 0), Vector3(0.12, 0.11, 0.24), 0.0)
	DreamCrowd._box(st, Vector3(0, 0.19, 0.12), Vector3(0.08, 0.08, 0.08), 0.0)
	DreamCrowd._box(st, Vector3(0, 0.09, -0.16), Vector3(0.1, 0.03, 0.12), 0.0)
	DreamCrowd._box(st, Vector3(0.1, 0.12, 0), Vector3(0.08, 0.02, 0.18), 0.0)
	DreamCrowd._box(st, Vector3(-0.1, 0.12, 0), Vector3(0.08, 0.02, 0.18), 0.0)
	st.generate_normals()
	pigeons.mesh = st.commit()
	pigeons.instance_count = 40
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.roughness = 0.9
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = pigeons
	mi.material_override = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	add_child(mi)
	for i in 40:
		var home := Vector3(4000.0 + rng.randf_range(-14.0, 14.0), 0.2, rng.randf_range(-14.0, 14.0))
		if absf(home.x - 4000.0) < 5.0 and absf(home.z) < 5.0:
			home.x += 7.0
		pig.append({"home": home, "p": home, "y": rng.randf() * TAU, "fly": 0.0, "peck": rng.randf() * 3.0})
		pigeons.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(pig[i].y)), home))
		pigeons.set_instance_color(i, [Color(0.42, 0.43, 0.48), Color(0.35, 0.35, 0.38), Color(0.55, 0.55, 0.58), Color(0.3, 0.28, 0.27)][i % 4])
	# the traffic policeman on his box at the corner
	var k := Dream.kit()
	var cp := Vector3(3960.0, 0.0, -40.0)
	k.cyl("paint_white", cp, 0.55, 0.6, 0.35, 12, 2)
	k.cyl("red", cp + Vector3(0, 0.35, 0), 0.56, 0.56, 0.05, 12, 0)
	k.pole("black", cp + Vector3(0.45, 0.35, 0.0), cp + Vector3(0.45, 2.6, 0.0), 0.04)
	k.box("paint_white", cp + Vector3(0.45, 2.75, 0), Vector3(0.6, 0.3, 0.04), 0)
	dream._commit(k, "TrafficBox")
	Dream.label(dream, "STOP", cp + Vector3(0.45, 2.75, 0.03), 40, Color(0.6, 0.08, 0.06), 0.0).visibility_range_end = 40.0
	Dream.label(dream, "GO", cp + Vector3(0.45, 2.75, -0.03), 40, Color(0.1, 0.4, 0.12), PI).visibility_range_end = 40.0
	var pc := _person(4242, 0, "cap")
	var pcm: Node3D = pc.m
	pcm.position = cp + Vector3(0, 0.4, 0)
	pc["noimp"] = false
	pc["turn"] = 0.0
	cop = pc
	# flags: on the clock tower's gallery, on the Exchange, on the station, stirring
	var fsh := Shader.new()
	fsh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 col : source_color = vec3(0.6, 0.1, 0.1);
uniform vec3 col2 : source_color = vec3(0.9, 0.9, 0.86);
void vertex() {
	float u = UV.x;
	VERTEX.z += sin(TIME * 3.1 + u * 6.0 + NODE_POSITION_WORLD.x) * 0.18 * u;
	VERTEX.y += sin(TIME * 2.3 + u * 4.0) * 0.05 * u;
}
void fragment() {
	float band = step(0.5, fract(UV.y * 3.5));
	ALBEDO = mix(col, col2, band * step(0.3, UV.x));
	if (UV.x < 0.3 && UV.y > 0.5) { ALBEDO = vec3(0.1, 0.14, 0.35); }
	ROUGHNESS = 0.9;
}"""
	var fm := ShaderMaterial.new()
	fm.shader = fsh
	var fmesh := PlaneMesh.new()
	fmesh.size = Vector2(1.8, 1.1)
	fmesh.subdivide_width = 8
	fmesh.orientation = PlaneMesh.FACE_Z
	fmesh.center_offset = Vector3(0.9, 0, 0)
	# (build 62) the station's flag stood on nothing, 19 m up behind the platform (Ian's train picture): it stands on the
	# pediment over the front doorway now, the top of the stone at 20 m
	for fp in [Vector3(4000.0, Dream.TOWER_TOP + 7.2, 0.0), Vector3(4060.0, Dream.EX_TOP + 3.0, -60.0), Vector3(4000.0, 25.4, -128.0)]:
		var pk := Dream.kit()
		pk.pole("metal_dk", fp - Vector3(0, 5.4 if fp.z < -100.0 else 4.0, 0), fp + Vector3(0, 0.6, 0), 0.05)
		pk.cyl("brass", fp + Vector3(0, 0.6, 0), 0.09, 0.09, 0.14, 8, 0)
		if fp.z < -100.0:
			pk.box("stone", fp - Vector3(0, 5.25, 0), Vector3(0.5, 0.3, 0.5), 0)
		dream._commit(pk, "Flagpole")
		var f := MeshInstance3D.new()
		f.mesh = fmesh
		f.material_override = fm
		f.position = fp
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
	# a breath of smoke from a few chimneys, drifting off with the flags
	var crng := RandomNumberGenerator.new()
	crng.seed = 59
	for i in 4:
		var sm := CPUParticles3D.new()
		sm.amount = 8
		sm.lifetime = 5.0
		sm.direction = Vector3(-0.3, 1, 0.1)
		sm.spread = 10.0
		sm.initial_velocity_min = 0.5
		sm.initial_velocity_max = 0.9
		sm.gravity = Vector3(-0.3, 0.1, 0)
		sm.scale_amount_min = 0.4
		sm.scale_amount_max = 0.9
		sm.mesh = dream.steam.mesh if dream.steam else null
		sm.visibility_range_end = 150.0
		add_child(sm)
		sm.position = [Vector3(3935.0, 17.5, -100.0), Vector3(4068.0, 21.5, 60.0), Vector3(3925.0, 13.5, 95.0), Vector3(4105.0, 17.5, -55.0)][i]

func _life_tick(d: float, pp: Vector3) -> void:
	# pigeons: pecking about their spot, up and away from you, back down after
	var near_plaza := Vector2(pp.x - 4000.0, pp.z).length() < 70.0
	if near_plaza and not dream.stuck:
		for i in pig.size():
			var g: Dictionary = pig[i]
			var p: Vector3 = g.p
			var dv := Vector2(p.x - pp.x, p.z - pp.z)
			if float(g.fly) <= 0.0 and dv.length() < 3.0:
				g.fly = 4.0 + randf() * 2.0
				g.y = atan2(dv.x, dv.y)
			if float(g.fly) > 0.0:
				g.fly = float(g.fly) - d
				var up := float(g.fly) > 2.5
				var dir := Vector3(sin(float(g.y)), 0, cos(float(g.y)))
				if up:
					p += dir * d * 6.0 + Vector3.UP * d * 3.0
				else:
					# circling back to settle
					var home: Vector3 = g.home
					p = p.move_toward(home + Vector3(0, 0.0, 0), d * 7.0)
					g.y = atan2(home.x - p.x, home.z - p.z)
				if float(g.fly) <= 0.0:
					p = g.home
				g.p = p
				var flap := Basis(Vector3.UP, float(g.y)).scaled(Vector3(1.0 + 0.6 * sin(tt * 30.0 + i), 1.0, 1.0))
				pigeons.set_instance_transform(i, Transform3D(flap, p))
			else:
				g.peck = float(g.peck) - d
				if float(g.peck) <= 0.0:
					g.peck = randf_range(0.8, 3.0)
					g.y = float(g.y) + randf_range(-1.2, 1.2)
					var step := Vector3(sin(float(g.y)), 0, cos(float(g.y))) * 0.15
					var home2: Vector3 = g.home
					p = (p + step) if (p + step).distance_to(home2) < 1.5 else p
					g.p = p
				var bob := 0.03 * absf(sin(tt * 6.0 + i)) if fmod(tt + i, 3.0) < 0.6 else 0.0
				pigeons.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(g.y)).rotated(Vector3(cos(float(g.y)), 0, -sin(float(g.y))), bob * 8.0), p))
	# the traffic policeman turns to each way in turn and waves
	if not cop.is_empty() and not dream.stuck:
		cop.turn = float(cop.turn) + d
		var m: Node3D = cop.m
		var dd := m.global_position.distance_to(pp)
		var face := floorf(float(cop.turn) / 7.0) * PI * 0.5
		m.rotation.y = lerp_angle(m.rotation.y, face, 1.0 - exp(-3.0 * d))
		if _lod(cop, dd, d) and cop.ap:
			_play(cop.ap, "Idle_Talking" if fmod(float(cop.turn), 7.0) < 3.0 else "Idle")
	_mounted_tick(d, pp)

func _lpos(L: Dictionary, s: float) -> Array:
	var pts: Array = L.p
	var cum: Array = L.cum
	var d := fposmod(s, 1.0) * float(L.len)
	var i := 0
	while i < pts.size() - 2 and d > float(cum[i + 1]):
		i += 1
	var a: Vector3 = pts[i]
	var b: Vector3 = pts[i + 1]
	var f := (d - float(cum[i])) / maxf(0.001, float(cum[i + 1]) - float(cum[i]))
	return [a.lerp(b, clampf(f, 0.0, 1.0)), (b - a).normalized()]

func _vehicles_tick(d: float, pp: Vector3) -> void:
	horn_t -= d
	# does anything stand in a line's way?
	for L in loops:
		L.wait = dream.stuck
	if not dream.stuck:
		for v in vehicles:
			var L: Dictionary = loops[int(v.loop)]
			var r := _lpos(L, float(v.s))
			var ahead: Vector3 = r[0] + (r[1] as Vector3) * 3.4
			if Vector2(ahead.x - pp.x, ahead.z - pp.z).length() < 3.0 and pp.y < 2.0:
				L.wait = true
				if horn_t <= 0.0 and int(v.loop) == 0:
					horn_t = 6.0
					Sfx.play_at("d_horn", r[0], -6.0)
			if bool(L.tram) and absf(ahead.x - 4000.0) < 2.5:
				for tn in [dream.tram, dream.tram2]:
					if tn and absf((tn as Node3D).position.z - ahead.z) < 8.5:
						L.wait = true
	for v in vehicles:
		var L: Dictionary = loops[int(v.loop)]
		if not bool(L.wait):
			v.s = fposmod(float(v.s) + d * float(L.spd) / float(L.len), 1.0)
		var r := _lpos(L, float(v.s))
		var n: Node3D = v.n
		n.position = r[0]
		var dv: Vector3 = r[1]
		v.yaw = lerp_angle(float(v.yaw), atan2(dv.x, dv.z), 1.0 - exp(-4.0 * d))
		n.rotation.y = float(v.yaw)
		if v.has("horse") and v.horse:
			var dd := n.global_position.distance_to(pp)
			var far := dd > 90.0
			n.visible = not far
			var hz: DreamHorse = v.horse
			if bool(L.wait):
				hz.idle()
			else:
				hz.walk(float(L.spd))
			var clop: AudioStreamPlayer3D = v.clop
			var want := not bool(L.wait) and dd < 42.0
			if clop.playing != want:
				if want:
					clop.play(randf() * 1.5)
				else:
					clop.stop()
			if v.driver:
				_lod(v.driver, dd, d)
		elif v.has("driver"):
			_lod(v.driver, n.global_position.distance_to(pp), d)

# ---------------------------------------------------------------- what 1923 keeps in its drawers, tills, trunks, crates
func _loot_tables() -> void:
	var L: Dictionary = Game.DB.loot
	# (build 64) more of 1923 in the drawers and bins, and a little more of what's under it
	L["d23_trash"] = [["d23_newspaper", 1, 1], ["d23_matches", 1, 2], ["d23_apple", 1, 1], ["d23_pennies", 1, 1], ["d23_postcard", 1, 1], ["d23_cigarettes", 1, 1], ["d23_candy", 1, 1],
		["d23_chewing_gum", 1, 2], ["d23_cracker_jack", 1, 1], ["d23_telegram_form", 1, 1], ["d23_blotter", 1, 1]]
	L["d23_till"] = [["caps", 8, 40], ["d23_silver_dollar", 1, 3], ["d23_banknote", 1, 1], ["d23_pennies", 1, 3], ["d23_fountain_pen", 1, 1], ["d23_matches", 1, 1], ["d23_gold_certificate", 1, 1], ["d23_stamps", 1, 1]]
	L["d23_luggage"] = [["d23_suit", 1, 1], ["d23_necktie", 1, 2], ["d23_pocket_watch", 1, 1], ["d23_shave_kit", 1, 1], ["d23_dime_novel", 1, 1], ["d23_cigarette_case", 1, 1],
		["d23_aspirin", 1, 2], ["d23_photograph", 1, 1], ["caps", 5, 25], ["d23_fedora", 1, 1], ["d23_cloche", 1, 1], ["d23_postcard", 1, 2], ["d23_tonic", 1, 1]]
	L["d23_crate"] = [["d23_peaches", 1, 4], ["d23_orange", 2, 6], ["d23_cigar_box", 1, 1], ["d23_gin", 1, 2], ["d23_record", 1, 2], ["scrap_metal", 1, 2], ["d23_sarsaparilla", 1, 4],
		["d23_root_beer", 1, 4], ["d23_milk", 1, 2]]
	L["d23_safe"] = [["caps", 60, 150], ["d23_banknote", 2, 5], ["d23_pearls", 1, 1], ["d23_silver_dollar", 3, 8], ["d23_pocket_watch", 1, 1], ["d23_liberty_bond", 1, 2], ["d23_passbook", 1, 1]]
	L["d23_desk"] = [["d23_fountain_pen", 1, 1], ["d23_ink", 1, 1], ["d23_postcard", 1, 2], ["d23_cigarettes", 1, 1], ["caps", 3, 15], ["d23_map", 1, 1], ["d23_alarm_clock", 1, 1], ["d23_pencils", 1, 1], ["d23_diary", 1, 1], ["d23_calendar", 1, 1], ["d23_envelopes", 1, 1]]

# [id, name, tier, position, yaw, kind of prop, owned, lock]
func _containers() -> void:
	var list := [
		["wharf1", "Shipping Crate", "d23_crate", Vector3(4022.0, 0.25, 132.5), 0.2, "crate", false, null],
		["wharf2", "Sea Chest", "d23_luggage", Vector3(4057.0, 0.25, 136.5), -0.3, "trunk", false, null],
		["wharf3", "Fruit Crates", "d23_crate", Vector3(3940.0, 0.25, 133.0), 0.0, "crate", false, null],
		["wharf4", "Dock Locker", "d23_crate", Vector3(3960.0, 0.25, 147.6), PI, "locker", true, 1],
		["wharf5", "Coil of Rope and a Tool Box", "d23_desk", Vector3(4070.0, 0.25, 147.4), PI, "toolbox", false, null],
		["plat1", "Steamer Trunk", "d23_luggage", Vector3(3970.5, 0.1, -168.6), 0.0, "trunk", false, null],
		["plat2", "Valise", "d23_luggage", Vector3(4022.0, 0.1, -171.4), 0.4, "valise", false, null],
		["plat3", "Mail Sacks", "d23_desk", Vector3(4047.0, 0.1, -168.0), 0.0, "sacks", false, null],
		["hall1", "Ticket Office Drawer", "d23_till", Vector3(3962.5, 2.2, -156.7), 0.0, "till", true, 1],
		["hall2", "Lost Property Cupboard", "d23_luggage", Vector3(4041.5, 0.1, -158.6), 0.0, "cupboard", true, 2],
		["hall3", "Litter Bin", "d23_trash", Vector3(3958.5, 0.1, -133.0), 0.0, "bin", false, null],
		["heron", "Liquor Cabinet", "d23_crate", Vector3(3993.2, 0.2, 73.0), 0.0, "cabinet", true, 2],
		["hotel", "Guest's Valise", "d23_luggage", Vector3(4010.2, 0.2, 50.0), 0.0, "valise", false, null],
		["exch1", "Riveter's Toolbox", "d23_desk", Vector3(4050.0, 0.15, -50.0), 0.0, "toolbox", false, null],
		["exch2", "Lunch Pail", "d23_trash", Vector3(4066.0, 0.15, -70.0), 0.0, "pail", false, null],
	]
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		list.append(["bin%d" % i, "Litter Bin", "d23_trash", Vector3(4000.0 + cos(a) * 34.0, 0.2, sin(a) * 34.0), 0.0, "bin", false, null])
	# the Market Street tills, on the counters behind the keepers (the pawnbroker's is a safe)
	for mk in Dream.MARKET:
		var x1 := float(mk[2])
		var gold := String(mk[0]).contains("GOLD")
		list.append(["till_" + String(mk[0]).substr(0, 6).to_lower().replace(" ", "_"), ("Pawnshop Safe" if gold else String(mk[0]).capitalize() + " Till"), "d23_safe" if gold else "d23_till",
			Vector3(x1 - 2.0, 1.3 if not gold else 0.2, 54.0 if not gold else 58.5), 0.0, "safe" if gold else "till", true, 3 if gold else null])
	# and the newsstands' cash tins
	for p in [Vector3(3965.6, 1.35, -34.75), Vector3(4034.4, 1.35, 34.45), Vector3(4008.0, 1.45, 131.35), Vector3(4008.0, 1.35, -114.65)]:
		list.append(["news_%d" % int(p.x * 10.0 + p.z), "Newsie's Cash Tin", "d23_till", p + Vector3(0.55, 0, 0), 0.0, "tin", true, null])
	var k := Dream.kit()
	for e in list:
		var at: Vector3 = e[3]
		_prop(k, String(e[5]), at, float(e[4]))
		var o := {"_k": "chest", "id": "d23c_" + String(e[0]), "name": String(e[1]), "tier": String(e[2]), "x": at.x, "z": at.z, "y": at.y + 0.2, "_prop": true}
		if bool(e[6]):
			o["owned"] = true
		if e[7] != null:
			o["lock"] = int(e[7])
		main.objects.add_dynamic(o)
	dream._commit(k, "Containers")

func _prop(k: Frontier.Kit, kind: String, at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	match kind:
		"crate":
			k.box("plank_v", at + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 0.8), 2, b)
			k.box("plank_dk", at + Vector3(0, 0.81, 0), Vector3(1.02, 0.04, 0.82), 0, b)
		"trunk":
			k.box("earth", at + Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 0.55), 2, b)
			k.box("maroon", at + Vector3(0, 0.62, 0), Vector3(0.97, 0.08, 0.57), 0, b)
			for sx: float in [-0.3, 0.3]:
				k.box("brass", at + b * Vector3(sx, 0.3, 0), Vector3(0.06, 0.62, 0.58), 0, b)
		"valise":
			k.box("earth", at + Vector3(0, 0.22, 0), Vector3(0.6, 0.42, 0.22), 2, b)
			k.box("brass", at + Vector3(0, 0.45, 0), Vector3(0.2, 0.04, 0.05), 0, b)
		"locker", "cupboard", "cabinet":
			var h := 1.8 if kind != "cabinet" else 1.5
			k.box("green_paint" if kind == "locker" else "plank_dk", at + Vector3(0, h * 0.5, 0), Vector3(0.9, h, 0.5), 2, b)
			k.box("brass", at + b * Vector3(0.3, h * 0.55, -0.26), Vector3(0.04, 0.12, 0.03), 0, b)
		"toolbox":
			k.box("red", at + Vector3(0, 0.15, 0), Vector3(0.6, 0.3, 0.28), 2, b)
			k.box("metal_dk", at + Vector3(0, 0.34, 0), Vector3(0.3, 0.06, 0.04), 0, b)
			k.cyl("plank_dk", at + b * Vector3(0.8, 0.0, 0.2), 0.4, 0.4, 0.3, 12, 0)
		"sacks":
			for i in 3:
				k.box("canvas", at + b * Vector3(-0.4 + i * 0.4, 0.3, 0), Vector3(0.45, 0.6, 0.45), 2 if i == 1 else 0, b)
		"till":
			k.box("brass", at + Vector3(0, 0.17, 0), Vector3(0.45, 0.34, 0.4), 0, b)
			k.box("brass", at + Vector3(0, 0.38, -0.1), Vector3(0.4, 0.14, 0.12), 0, b)
			k.box("plank_dk", at + Vector3(0, 0.05, 0.1), Vector3(0.44, 0.1, 0.22), 0, b)
		"safe":
			k.box("black", at + Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.8), 2, b)
			k.box("brass", at + b * Vector3(0, 0.6, -0.41), Vector3(0.12, 0.12, 0.03), 0, b)
			k.box("ochre", at + b * Vector3(0, 0.95, -0.405), Vector3(0.6, 0.06, 0.01), 0, b)
		"bin":
			k.cyl("metal_dk", at, 0.28, 0.3, 0.85, 10, 2)
			k.cyl("black", at + Vector3(0, 0.85, 0), 0.31, 0.31, 0.05, 10, 0)
		"pail":
			k.cyl("metal_dk", at, 0.16, 0.18, 0.28, 10, 0)
			k.box("metal_dk", at + Vector3(0, 0.34, 0), Vector3(0.3, 0.02, 0.02), 0)
		"tin":
			k.box("red", at + Vector3(0, 0.05, 0), Vector3(0.22, 0.1, 0.16), 0, b)

# things lying about: [id, item, qty, position]
func _pickups() -> void:
	var list := [["fount", "d23_pennies", 1, Vector3(3986.0, 0.9, -11.2)], ["hbench1", "d23_sarsaparilla", 1, Vector3(3985.0, 0.56, -143.6)],
		["hbench2", "d23_newspaper", 1, Vector3(4015.0, 0.56, -143.6)], ["band", "d23_carnation", 1, Vector3(4014.0, 0.28, 19.2)],
		["counter", "d23_map", 1, Vector3(3967.0, 2.2, -156.5)], ["plat", "d23_dime_novel", 1, Vector3(3999.0, 0.1, -167.5)],
		["bollard", "d23_cigarettes", 1, Vector3(3990.0, 0.95, 149.3)], ["pbench", "d23_apple", 1, Vector3(3980.85, 0.75, -10.7)],
		["wharf", "d23_coffee", 1, Vector3(4022.0, 1.25, 132.5)]]
	if not dream.shopfronts.is_empty():
		var sf: Dictionary = dream.shopfronts[0]
		list.append(["step", "d23_milk", 2, Vector3(float(sf.x) + float(sf.w) * 0.3 + 0.7, 0.15, float(sf.zf) + float(sf.out) * 0.3)])
	var keys := {}
	for e in list:
		var at: Vector3 = e[3]
		var o := {"_k": "pickup", "id": "d23p_" + String(e[0]), "item": String(e[1]), "qty": int(e[2]), "x": at.x, "z": at.z, "y": at.y}
		main.objects.add_dynamic(o)
		keys[main.objects.key_of(at.x, at.z)] = true
	for key in keys:
		main.objects.spawn_chunk.call_deferred(key)

# ---------------------------------------------------------------- every frame
var last_pp := Vector3.INF
var force := 2.0                 # for a moment after you arrive (or jump across the city), everyone is put out at once
var pf := 0                       # which half of the standing-still people gets looked after this frame
var pd := 0.0                     # the frame before's time
func _process(d: float) -> void:
	tt += d
	if Game.player == null:
		return
	var pp := _pp()
	if last_pp == Vector3.INF or last_pp.distance_to(pp) > 30.0:
		force = 2.0
		keep_t = 0.0
		_scatter()
	last_pp = pp
	force -= d
	_walkers_tick(d, pp)
	# (build 57) the ones who mostly stand still are looked after every other frame, half each time
	pf = (pf + 1) % 2
	if pf == 0:
		_keepers_tick(pd + d, pp)
		_sellers_tick(pd + d, pp)
	else:
		_standers_tick(pd + d, pp)
	pd = d
	_vehicles_tick(d, pp)
	_horses_tick(d, pp)
	_crew_tick(d, pp)
	_train_tick(d, pp)
	_life_tick(d, pp)
	if pf == 1 and (fr & 2) == 0:
		_story_people_tick(pp)

# (build 59) the story's own people in the dream (Mr. Feld, Sal, the Royale's desk clerk...) are drawn as stand-ins in
# the far crowd too when they're not close, not talking and not with you
var npc_slots := {}
func _story_people_tick(pp: Vector3) -> void:
	# anyone gone (killed, sent home, the story moved them on) gives their stand-in back
	for key in npc_slots.keys():
		if not is_instance_valid(instance_from_id(key)):
			crowd_far.give_back(npc_slots[key])
			npc_slots.erase(key)
	for n in main.npcs:
		if not is_instance_valid(n) or n.model == null:
			continue
		var m: Node3D = n.model
		var dd: float = (n as Node3D).global_position.distance_to(pp)
		var key: int = (n as Object).get_instance_id()
		var real: bool = dd < DreamCrowd.NEAR or (n as Node).get_parent() == dream.ship or bool(n.talking) or n.follow or not m.has_meta("dress")
		if not npc_slots.has(key):
			npc_slots[key] = crowd_far.take(bool((m.get_meta("dress", [0, 0, false]) as Array)[2]))
		var slot: Array = npc_slots[key]
		if real or slot.is_empty():
			if not m.visible:
				m.visible = true
			crowd_far.hide_one(slot)
			continue
		m.visible = false
		if dd > DreamCrowd.FAR or not (n as Node3D).is_visible_in_tree():
			crowd_far.hide_one(slot)
			continue
		var dr: Array = m.get_meta("dress", [Color(0.3, 0.3, 0.32), Color(0.15, 0.15, 0.15), false])
		var v: Vector3 = (n as CharacterBody3D).velocity
		crowd_far.put(slot, m.global_transform, dr[0], dr[1], 1.2 if Vector2(v.x, v.z).length() > 0.4 else 0.0)

func _train_tick(d: float, pp: Vector3) -> void:
	if engine == null:
		return
	var stack := engine.global_position + Vector3(4.0, 5.4, 0)
	var dd := stack.distance_to(pp)
	var want := not dream.stuck and dd < 55.0
	if chuff and chuff.stream and chuff.playing != want:
		if want:
			chuff.play()
		else:
			chuff.stop()
	if dream.stuck:
		cocks.emitting = false
		if stack_smoke:
			stack_smoke.emitting = false
		return
	if stack_smoke:
		stack_smoke.emitting = dd < 120.0
	whistle_t -= d
	if whistle_t <= 0.0:
		whistle_t = rng.randf_range(38.0, 70.0)
		if dd < 95.0:
			Sfx.play_at("d_whistle", stack, -2.0)
			puff = 2.5
	# the cylinder cocks let go a breath of steam every so often, and with the whistle
	puff -= d
	cocks.emitting = fmod(tt, 9.0) < 1.2 or puff > 0.0

# (build 59) for a picture of what the townsfolk can wear
# (build 59 test) a line of townsfolk to look at the 1923 clothes
func dress_test(i: int) -> Dictionary:
	var m := townsfolk({"fem": i % 2 == 1}, 7919 * (i + 3))
	add_child(m)
	return {"m": m}
