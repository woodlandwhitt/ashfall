# What things look like lying on the ground (or a shelf): a dented tin of Mystery Meat with its faded label, a soda
# bottle, a stim syringe, a Rad Flush bag, pill bottles, ammo boxes, scrap, tape, wire, circuit boards, gear, a fuel
# can, folded clothes, the gun itself... built from simple shapes and a shared aged-paint shader (labels, stripes,
# rust, grime), so every item reads at a glance and none of them is a grey box.
class_name ItemModels

# (build 104) what each is made of is kept as numbers now, not a material apiece: the shapes are bevelled, worn and
# merged into a single mesh by ItemKit, one draw an item, and kept, so ten tins share one
static var mats: Dictionary = {}
static var made: Dictionary = {}      # "id:version" -> ArrayMesh
const VARIANTS := {"scrap_metal": 4, "cram": 3, "stew": 3, "canned_beans": 3, "hunter_stew": 3, "fuel_can": 3, "ammo_9": 2, "ammo_rifle": 2, "shells": 2, "rad_tabs": 2, "painkiller": 2}
const SIGHT := 45.0                   # how far off anything this small is drawn

static func _m(key: String, p: Dictionary) -> Dictionary:
	if not mats.has(key):
		mats[key] = p
	return mats[key]

# a piece of the thing being built: only a note of the shape, till _merge
static func _mesh(root: Node3D, shape: Dictionary, at: Vector3, m: Dictionary, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation = rot
	n.set_meta("shape", shape)
	n.set_meta("m", m)
	root.add_child(n)
	return n

static func _cyl(r: float, hgt: float, top := -1.0, seg := 14) -> Dictionary:
	return {"k": "cyl", "r": r, "h": hgt, "t": r if top < 0.0 else top, "s": seg if seg < 14 else maxi(22, seg)}

static func _box(s: Vector3) -> Dictionary:
	return {"k": "box", "s": s}

static func _sph(r: float, hgt := -1.0, half := false) -> Dictionary:
	return {"k": "sph", "r": r, "h": r * 2.0 if hgt < 0.0 else hgt, "half": half}

# every noted shape under `root` into the kit (what isn't one, a gun's own model, is left as it is)
static func _merge(root: Node3D) -> ArrayMesh:
	var kit := ItemKit.new()
	var gone: Array = []
	_gather(root, Transform3D.IDENTITY, kit, gone)
	for n in gone:
		(n as Node).free()
	return kit.mesh() if not (kit.solid.i.is_empty() and kit.clear.i.is_empty()) else null

static func _gather(n: Node, xf: Transform3D, kit: ItemKit, gone: Array) -> void:
	for c in n.get_children():
		if not c is Node3D or c is VisualInstance3D:
			continue
		var x := xf * (c as Node3D).transform
		if c.has_meta("shape"):
			_shape_in(kit, c.get_meta("shape"), c.get_meta("m"), x)
			gone.append(c)
		else:
			_gather(c, x, kit, gone)

static func _shape_in(kit: ItemKit, s: Dictionary, p: Dictionary, x: Transform3D) -> void:
	var base: Color = p.get("base", Color(0.6, 0.6, 0.6))
	var gl: Color = p.get("glow", Color.BLACK)
	var g := maxf(gl.r, maxf(gl.g, gl.b))
	var rust := float(p.get("rust", 0.3))
	var m := ItemKit.mt(base if g < 0.05 else base.lerp(gl / maxf(g, 0.001), 0.2) * 0.7, float(p.get("metal", 0.0)), float(p.get("rough", 0.7)), rust, clampf(0.2 + rust + float(p.get("metal", 0.0)) * 0.3, 0.0, 1.0), g * 0.35, float(p.get("alpha", 1.0)) < 1.0)
	var by: Vector2 = p.get("band_y", Vector2(-1, -1))
	var bm := ItemKit.mt((p.get("band", base) as Color).lerp(Color(0.4, 0.33, 0.24), 0.3), 0.0, 0.8, rust * 0.5, 0.5)
	kit.at = x
	match String(s.k):
		"cyl":
			var h: float = s.h
			var r: float = s.r
			var t: float = s.t
			kit.cyl(r, h, m, ItemKit.put_at(Vector3(0, -h * 0.5, 0)), t, s.s)
			if by.y > by.x and by.y <= h * 0.5 + 0.001:
				var r0 := lerpf(r, t, by.x / h + 0.5)
				kit.sleeve(r0, by.x, by.y, "", bm, Transform3D.IDENTITY, 1.0, lerpf(r, t, by.y / h + 0.5))
		"box":
			var z: Vector3 = s.s
			kit.box(Vector3.ZERO, z, m)
			if by.y > by.x and by.y <= z.y * 0.5 + 0.001:
				kit.box(Vector3(0, (by.x + by.y) * 0.5, 0), Vector3(z.x + 0.0008, by.y - by.x, z.z + 0.0008), bm, Transform3D.IDENTITY, 0.0004)
		"sph":
			var pr: Array = []
			var n := 11
			for i in n + 1:
				var a := lerpf(0.0 if s.half else -PI * 0.5, PI * 0.5, float(i) / n)
				pr.append(Vector2(maxf(cos(a) * float(s.r), 0.0), sin(a) * float(s.h) * (1.0 if s.half else 0.5)))
			kit.lathe(pr, m, Transform3D.IDENTITY, 20)
		"torus":
			kit.ring((float(s.i) + float(s.o)) * 0.5, (float(s.o) - float(s.i)) * 0.5, m, Transform3D.IDENTITY, 26)
	kit.at = Transform3D.IDENTITY

const TIN := {"base": Color(0.62, 0.62, 0.6), "metal": 0.7, "rough": 0.45, "rust": 0.55}

# a tin can with a printed label (the whole can is one cylinder; the label is painted on by height)
static func _can(root: Node3D, label: Color, h := 0.11, r := 0.042, stripe := 0.012) -> void:
	var p := TIN.duplicate()
	p["band"] = label
	p["band_y"] = Vector2(-h * 0.36, h * 0.36)
	p["stripe"] = stripe
	_mesh(root, _cyl(r, h), Vector3(0, h * 0.5, 0), _m("can" + label.to_html(), p))
	_mesh(root, _cyl(r * 0.92, 0.006), Vector3(0, h + 0.002, 0), _m("lid", TIN))

static func _bottle(root: Node3D, glass: Color, liquid: Color, label: Color, h := 0.24) -> void:
	_mesh(root, _cyl(0.034, h * 0.6), Vector3(0, h * 0.3, 0), _m("liq" + liquid.to_html(), {"base": liquid, "band": label, "band_y": Vector2(-h * 0.12, h * 0.12), "rough": 0.2, "rust": 0.0}))
	_mesh(root, _cyl(0.036, h * 0.62), Vector3(0, h * 0.31, 0), _m("glass" + glass.to_html(), {"base": glass, "rough": 0.08, "metal": 0.1, "rust": 0.0, "alpha": 0.72}))
	_mesh(root, _cyl(0.013, h * 0.3, 0.036), Vector3(0, h * 0.62 + h * 0.15, 0), _m("glass" + glass.to_html(), {}))
	_mesh(root, _cyl(0.016, 0.02), Vector3(0, h * 0.93, 0), _m("cap", {"base": Color(0.7, 0.15, 0.1), "metal": 0.6, "rough": 0.4, "rust": 0.6}))

static func _syringe(root: Node3D, fluid: Color) -> void:
	var r := Node3D.new()
	root.add_child(r)
	r.rotation = Vector3(0, 0, PI * 0.5)
	r.position.y = 0.022
	_mesh(r, _cyl(0.016, 0.12), Vector3.ZERO, _m("syr" + fluid.to_html(), {"base": fluid, "rough": 0.15, "rust": 0.0, "glow": fluid * 0.25}))
	_mesh(r, _cyl(0.019, 0.13), Vector3.ZERO, _m("syrglass", {"base": Color(0.85, 0.9, 0.92), "rough": 0.05, "rust": 0.0, "alpha": 0.6}))
	_mesh(r, _cyl(0.004, 0.06), Vector3(0, 0.09, 0), _m("steel", {"base": Color(0.75, 0.76, 0.78), "metal": 0.9, "rough": 0.25, "rust": 0.1}))
	_mesh(r, _cyl(0.024, 0.012), Vector3(0, -0.07, 0), _m("plunger", {"base": Color(0.15, 0.15, 0.16), "rough": 0.6, "rust": 0.0}))
	_mesh(r, _cyl(0.005, 0.05), Vector3(0, -0.095, 0), _m("plunger", {}))

static func _pills(root: Node3D, body: Color) -> void:
	_mesh(root, _cyl(0.022, 0.07), Vector3(0, 0.035, 0), _m("pill" + body.to_html(), {"base": body, "band": Color(0.95, 0.93, 0.85), "band_y": Vector2(-0.02, 0.012), "rough": 0.3, "rust": 0.05}))
	_mesh(root, _cyl(0.024, 0.018), Vector3(0, 0.078, 0), _m("pillcap", {"base": Color(0.92, 0.92, 0.9), "rough": 0.5, "rust": 0.0}))

static func _bag(root: Node3D, col: Color) -> void:
	_mesh(root, _box(Vector3(0.13, 0.03, 0.18)), Vector3(0, 0.015, 0), _m("bag" + col.to_html(), {"base": col, "band": Color(0.95, 0.95, 0.9), "band_y": Vector2(0.005, 0.02), "rough": 0.25, "rust": 0.0}))
	_mesh(root, _cyl(0.005, 0.22), Vector3(0.0, 0.01, 0.15), _m("tube", {"base": Color(0.85, 0.85, 0.8), "rough": 0.3, "rust": 0.0}), Vector3(PI * 0.5, 0, 0.3))

static func _ammo(root: Node3D, col: Color, size := Vector3(0.16, 0.08, 0.1)) -> void:
	_mesh(root, _box(size), Vector3(0, size.y * 0.5, 0), _m("ammo" + col.to_html(), {"base": col, "band": Color(0.85, 0.7, 0.2), "band_y": Vector2(-size.y * 0.15, size.y * 0.15), "rough": 0.8, "rust": 0.35}))
	# a few loose rounds beside it
	for i in 3:
		_mesh(root, _cyl(0.006, 0.035), Vector3(size.x * 0.5 + 0.03 + i * 0.016, 0.006, -0.02 + i * 0.012), _m("brass", {"base": Color(0.78, 0.6, 0.25), "metal": 0.85, "rough": 0.3, "rust": 0.2}), Vector3(PI * 0.5, 0.4 * i, 0))

static func _scrap(root: Node3D, rng: RandomNumberGenerator) -> void:
	var m := _m("scrap", {"base": Color(0.5, 0.48, 0.45), "metal": 0.6, "rough": 0.6, "rust": 0.9})
	for i in 3:
		_mesh(root, _box(Vector3(rng.randf_range(0.12, 0.24), 0.008, rng.randf_range(0.06, 0.14))), Vector3(rng.randf_range(-0.05, 0.05), 0.01 + i * 0.012, rng.randf_range(-0.05, 0.05)), m, Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
	_mesh(root, _cyl(0.012, 0.2), Vector3(0, 0.03, 0), m, Vector3(0, rng.randf() * TAU, PI * 0.5))

static func _torus(root: Node3D, inner: float, outer: float, col: Dictionary, key: String) -> void:
	_mesh(root, _torus_mesh(inner, outer), Vector3(0, (outer - inner) * 0.5, 0), _m(key, col))

# the model for an item id (lying flat, origin on the ground)
# Turning one out takes up to 12 ms, a stutter each the first time you came near it: what the map's strewn with is worked
# out on a worker thread as the game loads (warm), and all that's left for the frame it's wanted in is handing it over
static var _tid := -1
static var _stop := false
static var _mx := Mutex.new()
static var _kits := {}
static func warm(ids: Array) -> void:
	if _tid != -1:
		return
	var jobs: Array = []
	for id in ids:
		for v in int(VARIANTS.get(id, 1)):
			jobs.append(["%s:%d" % [id, v], id, v, false])
	for b in ItemHD.BOXES:
		for v in 3:
			jobs.append(["box_%s:%d" % [b, v], b, v, true])
	jobs = jobs.filter(func(j): return not made.has(j[0]) and not (LYING.has(j[1]) or MeleeKit.has(j[1]) or BOX_SCAN.has(j[1])))
	_stop = false
	_tid = WorkerThreadPool.add_task(func() -> void:
		for j in jobs:
			if _stop:
				return
			var kit := ItemKit.new()
			if j[3]:
				ItemHD.container(kit, j[1], j[2])
			elif not ItemHD.put(kit, j[1], j[2]):
				continue
			_mx.lock()
			_kits[j[0]] = kit
			_mx.unlock(), false, "item models")

static func rest() -> void:
	if _tid != -1:
		_stop = true
		WorkerThreadPool.wait_for_task_completion(_tid)
		_tid = -1

static func _ready_kit(key: String) -> ItemKit:
	_mx.lock()
	var k: ItemKit = _kits.get(key)
	_kits.erase(key)
	_mx.unlock()
	return k

# (build 106) what there's a scan of: [model, how long (m), how worn, how it lies]
const WORN := {"grime": 0.45, "dust": 0.35, "fade": 0.2, "rust": 0.2}
const LYING := {"circuit": ["circuit_board", 0.24], "d23_alarm_clock": ["alarm_clock_01", 0.17, {"grime": 0.1, "dust": 0.0, "fade": 0.0}],
	"d23_apple": ["food_apple_01", 0.095, {"grime": 0.0, "dust": 0.0, "fade": 0.0}], "d23_oil_can": ["small_oil_can_01", 0.25, {"grime": 0.2, "dust": 0.0, "fade": 0.0}],
	"d23_camera": ["Camera_01", 0.26, {"grime": 0.0, "dust": 0.0, "fade": 0.0}], "d23_mantel_clock": ["mantel_clock_01", 0.34, {"grime": 0.1, "dust": 0.0, "fade": 0.0}],
	"d23_pocket_watch": ["vintage_pocket_watch", 0.085, {"grime": 0.0, "dust": 0.0, "fade": 0.0}, Vector3(-PI * 0.5, 0, 0)], "d23q_watch": ["vintage_pocket_watch", 0.085, {"grime": 0.0, "dust": 0.0, "fade": 0.0}, Vector3(-PI * 0.5, 0, 0)],
	"coyne_watch": ["vintage_pocket_watch", 0.085, {"grime": 0.4, "dust": 0.1}, Vector3(-PI * 0.5, 0, 0)], "arden_watch": ["vintage_pocket_watch", 0.085, {"grime": 0.4, "dust": 0.1}, Vector3(-PI * 0.5, 0, 0)],
	"fuel_can": ["metal_jerrycan", 0.46]}
# loot boxes: [model, how long, how worn, turned (y), the parts to take, the parts to leave]
const BOX_SCAN := {
	"ammo_can": [["ammo_box", 0.34, {"grime": 0.5, "dust": 0.5, "rust": 0.45, "fade": 0.1}, PI * 0.5, "", []]],
	"toolbox": [["metal_toolbox", 0.5, {"grime": 0.6, "dust": 0.4, "rust": 0.5, "fade": 0.1, "tint": Vector3(0.95, 0.4, 0.32)}, 0.0, "", []],
		["metal_toolbox", 0.5, {"grime": 0.6, "dust": 0.4, "rust": 0.55, "fade": 0.1}, 0.0, "", []]],
	"medcase": [["medical_box", 0.42, {"grime": 0.45, "dust": 0.35, "rust": 0.3, "fade": 0.15}, 0.0, "", []]],
	"ration": [["old_military_crate", 0.72, {"grime": 0.45, "dust": 0.5, "fade": 0.1}, 0.0, "", ["_a"]], ["wooden_crate_02", 0.62, {"grime": 0.6, "dust": 0.5, "fade": 0.3}, 0.0, "", []]],
}

static func build(id: String, sd := 0) -> Node3D:
	var root := Node3D.new()
	if LYING.has(id):
		var q: Array = LYING[id]
		_show(root, Scans.stand(q[0], q[2] if q.size() > 2 else WORN, q[1], q[3] if q.size() > 3 else Vector3.ZERO))
		return root
	if MeleeKit.has(id):
		# (build 106) the same thing you'll have in your hand, lying flat
		var mk := MeshInstance3D.new()
		mk.mesh = MeleeKit.mesh(id)
		mk.rotation = Vector3(0, 0, -PI * 0.5) if id != "piston_fist" else Vector3.ZERO
		var bb: AABB = mk.transform * mk.mesh.get_aabb()
		mk.position = Vector3(-bb.get_center().x, -bb.position.y + 0.002, -bb.get_center().z)
		mk.visibility_range_end = SIGHT
		mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mk)
		return root
	var ver := absi(sd) % int(VARIANTS.get(id, 1))
	var key := "%s:%d" % [id, ver]
	if made.has(key):
		_show(root, made[key])
		return root
	var kit := _ready_kit(key)
	var done := kit != null
	if not done:
		kit = ItemKit.new()
		done = ItemHD.put(kit, id, ver)
	if done:
		made[key] = kit.mesh()
		_show(root, made[key])
		return root
	_shapes(root, id)
	var am := _merge(root)
	if am != null:
		if root.find_children("*", "VisualInstance3D", true, false).is_empty():
			made[key] = am
		_show(root, am)
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = SIGHT
	return root

# a loot box standing about (ItemHD.BOXES)
static func container(kind: String, sd := 0) -> Node3D:
	var root := Node3D.new()
	var ver := absi(sd) % 3
	var key := "box_%s:%d" % [kind, ver]
	if not made.has(key) and BOX_SCAN.has(kind):
		var q: Array = BOX_SCAN[kind]
		var q2: Array = q[ver % q.size()]
		made[key] = Scans.stand(q2[0], q2[2], q2[1], Vector3(0, q2[3], 0), q2[4], q2[5])
	if not made.has(key):
		var kit := _ready_kit(key)
		if kit == null:
			kit = ItemKit.new()
			ItemHD.container(kit, kind, ver)
		made[key] = kit.mesh()
	_show(root, made[key], 90.0)
	(root.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return root

static func _show(root: Node3D, am: ArrayMesh, sight := SIGHT) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Item"
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = sight
	root.add_child(mi)

static func _shapes(root: Node3D, id: String) -> void:
	var it: Dictionary = Game.item(id)
	var t := String(it.get("t", ""))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	match id:
		"cram": _can(root, Color(0.66, 0.12, 0.1))
		"stew": _can(root, Color(0.25, 0.42, 0.2), 0.12, 0.05)
		"sun_pop": _bottle(root, Color(0.5, 0.75, 0.65), Color(0.85, 0.45, 0.1), Color(0.9, 0.85, 0.2))
		"k_fizz": _bottle(root, Color(0.5, 0.7, 0.8), Color(0.55, 0.25, 0.75), Color(0.2, 0.9, 0.7))
		"purified_water": _bottle(root, Color(0.75, 0.85, 0.95), Color(0.6, 0.75, 0.9), Color(0.2, 0.45, 0.85), 0.26)
		"dirty_water": _bottle(root, Color(0.6, 0.65, 0.55), Color(0.45, 0.5, 0.3), Color(0.5, 0.45, 0.3), 0.26)
		"moonshine", "rotgut": _bottle(root, Color(0.55, 0.45, 0.3), Color(0.75, 0.55, 0.25), Color(0.85, 0.8, 0.65), 0.28)
		"glowshine": _bottle(root, Color(0.5, 0.8, 0.5), Color(0.4, 1.0, 0.3), Color(0.15, 0.2, 0.1), 0.28)
		"lucky_sour", "prickly_pop": _bottle(root, Color(0.75, 0.8, 0.6), Color(0.95, 0.4, 0.6) if id == "prickly_pop" else Color(0.6, 0.9, 0.3), Color(0.9, 0.9, 0.85), 0.2)
		"stimpak": _syringe(root, Color(0.85, 0.08, 0.06))
		"super_stim": _syringe(root, Color(0.3, 0.95, 0.4))
		"ketarad", "jolt", "stillwater", "brightsight": _syringe(root, {"ketarad": Color(0.6, 0.3, 0.9), "jolt": Color(0.95, 0.7, 0.1), "stillwater": Color(0.3, 0.5, 0.95), "brightsight": Color(0.9, 0.9, 0.95)}[id])
		"radaway": _bag(root, Color(0.95, 0.55, 0.15))
		"rad_tabs", "painkiller", "bonecrete", "clean_slate": _pills(root, {"rad_tabs": Color(0.9, 0.5, 0.1), "painkiller": Color(0.85, 0.85, 0.8), "bonecrete": Color(0.6, 0.6, 0.62), "clean_slate": Color(0.4, 0.7, 0.9)}[id])
		"jerky", "ox_steak", "boar_chop":
			var col := Color(0.42, 0.22, 0.12) if id == "jerky" else Color(0.62, 0.25, 0.2)
			_mesh(root, _box(Vector3(0.16, 0.03, 0.09)), Vector3(0, 0.015, 0), _m("meat" + id, {"base": col, "rough": 0.6, "rust": 0.0}))
			_mesh(root, _box(Vector3(0.2, 0.004, 0.13)), Vector3(0, 0.002, 0), _m("paper", {"base": Color(0.78, 0.7, 0.55), "rough": 0.9, "rust": 0.3}))
		"dustweed", "med_herbs":
			for i in 5:
				_mesh(root, _cyl(0.008, 0.14), Vector3(rng.randf_range(-0.03, 0.03), 0.01, rng.randf_range(-0.03, 0.03)), _m("herb" + id, {"base": Color(0.35, 0.45, 0.2) if id == "med_herbs" else Color(0.5, 0.45, 0.25), "rough": 0.8, "rust": 0.0}), Vector3(0, rng.randf() * TAU, PI * 0.5))
			_mesh(root, _cyl(0.02, 0.02), Vector3(0, 0.012, 0), _m("twine", {"base": Color(0.7, 0.6, 0.4), "rough": 0.9, "rust": 0.0}), Vector3(0, 0, PI * 0.5))
		"frag":
			_mesh(root, _sph(0.04, 0.09), Vector3(0, 0.045, 0), _m("frag", {"base": Color(0.3, 0.35, 0.22), "metal": 0.4, "rough": 0.6, "rust": 0.4}))
			_mesh(root, _cyl(0.012, 0.03), Vector3(0, 0.1, 0), _m("steel", {}))
		"pipe_bomb":
			_mesh(root, _cyl(0.025, 0.16), Vector3(0, 0.025, 0), _m("pipe", {"base": Color(0.4, 0.4, 0.42), "metal": 0.7, "rough": 0.5, "rust": 0.8}), Vector3(0, 0, PI * 0.5))
			_mesh(root, _cyl(0.003, 0.06), Vector3(0.1, 0.03, 0), _m("fuse", {"base": Color(0.2, 0.15, 0.1), "rust": 0.0}), Vector3(0, 0, 1.0))
		"molotov":
			_bottle(root, Color(0.55, 0.6, 0.5), Color(0.7, 0.5, 0.2), Color(0.85, 0.8, 0.7), 0.25)
		"pulse_nade":
			_mesh(root, _sph(0.045), Vector3(0, 0.045, 0), _m("pulse", {"base": Color(0.3, 0.32, 0.35), "metal": 0.7, "rough": 0.4, "rust": 0.2, "glow": Color(0.1, 0.4, 0.8)}))
		"ammo_9": _ammo(root, Color(0.32, 0.38, 0.22))
		"ammo_44": _ammo(root, Color(0.45, 0.28, 0.18))
		"ammo_rifle": _ammo(root, Color(0.28, 0.33, 0.2), Vector3(0.22, 0.09, 0.12))
		"shells": _ammo(root, Color(0.6, 0.15, 0.12), Vector3(0.18, 0.08, 0.12))
		"cell":
			_mesh(root, _cyl(0.025, 0.11), Vector3(0, 0.025, 0), _m("cell", {"base": Color(0.45, 0.45, 0.48), "band": Color(0.2, 0.7, 0.95), "band_y": Vector2(-0.02, 0.02), "metal": 0.7, "rough": 0.35, "rust": 0.2, "glow": Color(0.05, 0.25, 0.4)}), Vector3(0, 0, PI * 0.5))
		"scrap_metal": _scrap(root, rng)
		"duct_tape": _torus(root, 0.025, 0.05, {"base": Color(0.55, 0.56, 0.58), "rough": 0.5, "rust": 0.1}, "tape")
		"copper_wire": _torus(root, 0.04, 0.06, {"base": Color(0.72, 0.42, 0.22), "metal": 0.85, "rough": 0.35, "rust": 0.4}, "copper")
		"circuit", "logic_core":
			_mesh(root, _box(Vector3(0.14, 0.008, 0.1)), Vector3(0, 0.004, 0), _m("pcb", {"base": Color(0.12, 0.38, 0.18), "rough": 0.5, "rust": 0.2}))
			for i in 4:
				_mesh(root, _box(Vector3(0.025, 0.008, 0.018)), Vector3(-0.045 + i * 0.03, 0.012, rng.randf_range(-0.03, 0.03)), _m("chip", {"base": Color(0.08, 0.08, 0.09), "rough": 0.4, "rust": 0.0, "glow": Color(0.0, 0.3, 0.5) if id == "logic_core" else Color.BLACK}))
		"gears":
			for i in 2:
				var g := _cyl(0.04 - i * 0.012, 0.012, -1.0, 12)
				_mesh(root, g, Vector3(i * 0.05, 0.006 + i * 0.012, 0), _m("gear", {"base": Color(0.55, 0.55, 0.52), "metal": 0.8, "rough": 0.4, "rust": 0.7}))
				for k in 10:
					var a := k * TAU / 10.0
					_mesh(root, _box(Vector3(0.012, 0.012, 0.012)), Vector3(i * 0.05 + cos(a) * (0.043 - i * 0.012), 0.006 + i * 0.012, sin(a) * (0.043 - i * 0.012)), _m("gear", {}), Vector3(0, -a, 0))
		"fuel_can":
			_mesh(root, _box(Vector3(0.2, 0.26, 0.1)), Vector3(0, 0.13, 0), _m("jerry", {"base": Color(0.55, 0.14, 0.1), "metal": 0.5, "rough": 0.5, "rust": 0.7}))
			_mesh(root, _cyl(0.018, 0.04), Vector3(0.06, 0.28, 0), _m("jerry", {}))
		"glow_fungus":
			# (build 41: "make it look like a fungus, not a cylinder") a clump of glowing caps on pale stalks, the
			# tallest in the middle, out of a pad of dark moss
			_mesh(root, _sph(0.075, 0.03), Vector3(0, 0.008, 0), _m("fungus_moss", {"base": Color(0.16, 0.2, 0.1), "rough": 0.95, "rust": 0.0}))
			for i in 6:
				var a := i * TAU / 6.0 + rng.randf() * 0.6
				var rr := 0.0 if i == 0 else 0.025 + rng.randf() * 0.035
				var hh := (0.09 if i == 0 else 0.035 + rng.randf() * 0.04)
				var cr := (0.032 if i == 0 else 0.016 + rng.randf() * 0.012)
				var at := Vector3(cos(a) * rr, 0, sin(a) * rr)
				var lean := Vector3(sin(a) * rr * 4.0, 0, -cos(a) * rr * 4.0)
				var stalk := _mesh(root, _cyl(cr * 0.22, hh, cr * 0.17, 8), at + Vector3(0, hh * 0.5, 0), _m("fungus_stalk", {"base": Color(0.72, 0.78, 0.62), "rough": 0.7, "rust": 0.0, "glow": Color(0.08, 0.2, 0.06)}), lean)
				var cap := _sph(cr, cr * 0.9, true)
				var top := at + stalk.basis * Vector3(0, hh * 0.5, 0) + Vector3(0, hh * 0.5, 0)
				_mesh(root, cap, top - Vector3(0, cr * 0.05, 0), _m("fungus", {"base": Color(0.45, 0.9, 0.35), "rough": 0.5, "rust": 0.0, "glow": Color(0.25, 0.85, 0.2)}), lean)
				# the gills under the cap, brighter
				_mesh(root, _cyl(cr * 0.95, 0.003, cr * 0.95, 12), top - Vector3(0, cr * 0.04, 0), _m("fungus_gill", {"base": Color(0.7, 1.0, 0.5), "rough": 0.6, "rust": 0.0, "glow": Color(0.5, 1.0, 0.35)}), lean)
		"spur_chip", "medal":
			_mesh(root, _cyl(0.022, 0.006, -1.0, 18), Vector3(0, 0.003, 0), _m("coin" + id, {"base": Color(0.82, 0.82, 0.85) if id == "spur_chip" else Color(0.85, 0.65, 0.25), "metal": 0.95, "rough": 0.25, "rust": 0.15}))
		"bobby_pin":
			_mesh(root, _box(Vector3(0.05, 0.002, 0.004)), Vector3(0, 0.002, 0), _m("pin", {"base": Color(0.2, 0.2, 0.22), "metal": 0.8, "rough": 0.4, "rust": 0.1}))
			_mesh(root, _box(Vector3(0.05, 0.002, 0.004)), Vector3(0, 0.002, 0.008), _m("pin", {}), Vector3(0, 0.08, 0))
		"boar_hide", "vulture_quill":
			if id == "boar_hide":
				_mesh(root, _box(Vector3(0.3, 0.02, 0.22)), Vector3(0, 0.01, 0), _m("hide", {"base": Color(0.42, 0.3, 0.2), "rough": 0.95, "rust": 0.0}), Vector3(0, 0.3, 0.05))
			else:
				_mesh(root, _cyl(0.004, 0.25, 0.0005), Vector3(0, 0.005, 0), _m("quill", {"base": Color(0.25, 0.22, 0.2), "rough": 0.7, "rust": 0.0}), Vector3(0, 0.5, PI * 0.5))
		_:
			if not (id.begins_with("d23_") and _d23(root, id, rng)) and not _more(root, id, t, it, rng) and not _d23b(root, id):
				_generic(root, id, t, it, rng)

# whether build() has its own case for an id (not the fallbacks)
static func build_known(id: String) -> bool:
	return id in KNOWN or ItemHD.put(ItemKit.new(), id)

const KNOWN := ["cram", "stew", "sun_pop", "k_fizz", "purified_water", "dirty_water", "moonshine", "rotgut", "glowshine", "lucky_sour",
	"prickly_pop", "stimpak", "super_stim", "ketarad", "jolt", "stillwater", "brightsight", "radaway", "rad_tabs", "painkiller", "bonecrete",
	"clean_slate", "jerky", "ox_steak", "boar_chop", "dustweed", "med_herbs", "frag", "pipe_bomb", "molotov", "pulse_nade", "ammo_9", "ammo_44",
	"ammo_rifle", "shells", "cell", "scrap_metal", "duct_tape", "copper_wire", "circuit", "logic_core", "gears", "fuel_can", "glow_fungus",
	"spur_chip", "medal", "bobby_pin", "boar_hide", "vulture_quill"]

static func _generic(root: Node3D, id: String, t: String, it: Dictionary, rng: RandomNumberGenerator) -> void:
	match t:
		"weapon":
			var mdl: Array = preload("res://scripts/player.gd").model_for(id)
			if not mdl.is_empty():
				var g := (load(mdl[0]) as PackedScene).instantiate() as Node3D
				var holder := Node3D.new()
				root.add_child(holder)
				holder.add_child(g)
				g.transform = Transform3D(mdl[1], Vector3.ZERO)
				GunPaint.apply(g, mdl[2])
				# on its side, at life size
				holder.rotation = Vector3(0, rng.randf() * TAU, PI * 0.5)
				holder.scale = Vector3.ONE * 0.85
				holder.position.y = 0.03
				for c in g.find_children("*", "GeometryInstance3D", true, false):
					(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				return
			if it.has("mglb"):
				var w := (load("res://guns/" + String(it.mglb) + ".glb") as PackedScene).instantiate() as Node3D
				w.scale = Vector3.ONE * float(it.get("ms", 1.0))
				w.rotation = Vector3(PI * 0.5, rng.randf() * TAU, 0)
				w.position.y = 0.03
				root.add_child(w)
				return
			# a blade or club
			_mesh(root, _box(Vector3(0.42, 0.02, 0.04)), Vector3(0, 0.01, 0), _m("blade", {"base": Color(0.6, 0.6, 0.62), "metal": 0.8, "rough": 0.35, "rust": 0.4}), Vector3(0, rng.randf() * TAU, 0))
		"armor":
			# folded clothes
			var col := Color(0.32, 0.27, 0.2)
			if "vault" in id:
				col = Color(0.2, 0.3, 0.6)
			elif "hazmat" in id:
				col = Color(0.75, 0.65, 0.2)
			elif "robe" in id:
				col = Color(0.45, 0.38, 0.28)
			for i in 3:
				_mesh(root, _box(Vector3(0.36 - i * 0.02, 0.03, 0.28 - i * 0.015)), Vector3(0, 0.015 + i * 0.03, 0), _m("cloth" + id, {"base": col, "rough": 0.95, "rust": 0.25}), Vector3(0, i * 0.05, 0))
		"quest":
			if "key" in id or "card" in id or "badge" in id or "tags" in id:
				_mesh(root, _box(Vector3(0.085, 0.004, 0.055)), Vector3(0, 0.002, 0), _m("card" + id, {"base": Color(0.8, 0.75, 0.55) if "card" in id else Color(0.7, 0.7, 0.72), "band": Color(0.75, 0.15, 0.1), "metal": 0.5, "rough": 0.4, "rust": 0.2}))
			elif id in ["holotape", "black_box", "reactor_logs", "trade_ledger", "toll_ledger", "ledger_pages"]:
				_mesh(root, _box(Vector3(0.1, 0.025, 0.07)), Vector3(0, 0.0125, 0), _m("tape" + id, {"base": Color(0.18, 0.18, 0.2) if id != "black_box" else Color(0.85, 0.35, 0.1), "band": Color(0.85, 0.8, 0.6), "band_y": Vector2(-0.006, 0.006), "rough": 0.5, "rust": 0.2}))
			elif id in ["fusion_cell", "regulator", "water_chip", "fuel_injector"]:
				_mesh(root, _cyl(0.04, 0.16), Vector3(0, 0.04, 0), _m("part" + id, {"base": Color(0.5, 0.52, 0.55), "band": Color(0.95, 0.75, 0.15), "band_y": Vector2(-0.02, 0.02), "metal": 0.8, "rough": 0.35, "rust": 0.3, "glow": Color(0.1, 0.35, 0.1) if id == "fusion_cell" else Color.BLACK}), Vector3(0, 0, PI * 0.5))
			else:
				# a small wrapped parcel tied with string
				_mesh(root, _box(Vector3(0.14, 0.07, 0.1)), Vector3(0, 0.035, 0), _m("parcel", {"base": Color(0.62, 0.5, 0.34), "band": Color(0.85, 0.8, 0.65), "band_y": Vector2(-0.005, 0.005), "rough": 0.95, "rust": 0.2}))
		_:
			_mesh(root, _box(Vector3(0.18, 0.1, 0.14)), Vector3(0, 0.05, 0), _m("crate", {"base": Color(0.5, 0.4, 0.28), "band": Color(0.3, 0.3, 0.28), "band_y": Vector2(-0.01, 0.01), "rough": 0.9, "rust": 0.3}))

# ---------------------------------------------------------------- build 26: a shape for every last thing
# ("ensure each item has a model that can be viewed in the world"): the chems, grenades, food, keepsakes, papers,
# parts and melee weapons that used to come out as a plain crate or a brown parcel each get their own.
static func _p(base: Color, rough := 0.7, metal := 0.0, rust := 0.2, glow := Color.BLACK) -> Dictionary:
	return {"base": base, "rough": rough, "metal": metal, "rust": rust, "glow": glow}

static func _mm(key: String, base: Color, rough := 0.7, metal := 0.0, rust := 0.2, glow := Color.BLACK) -> Dictionary:
	return _m("x_" + key, _p(base, rough, metal, rust, glow))

const STEEL := Color(0.62, 0.63, 0.65)
const DARK := Color(0.16, 0.16, 0.17)
const WOOD := Color(0.42, 0.28, 0.16)
const BRASS := Color(0.78, 0.6, 0.25)
const PAPER := Color(0.82, 0.76, 0.6)

static func _stick(root: Node3D, a: Vector3, b: Vector3, r: float, m: Dictionary) -> void:
	var mi := _mesh(root, _cyl(r, a.distance_to(b)), (a + b) * 0.5, m)
	var d := (b - a).normalized()
	var ax := Vector3.UP.cross(d)
	if ax.length() > 0.001:
		mi.basis = Basis(ax.normalized(), Vector3.UP.angle_to(d))

static func _book(root: Node3D, cover: Color, w := 0.15, d := 0.21, t := 0.03) -> void:
	_mesh(root, _box(Vector3(w, t, d)), Vector3(0, t * 0.5, 0), _mm("book" + cover.to_html(), cover, 0.85, 0.0, 0.35))
	_mesh(root, _box(Vector3(w - 0.008, t - 0.008, d - 0.01)), Vector3(0.005, t * 0.5, 0), _mm("pages", PAPER, 0.95, 0.0, 0.3))

static func _papers(root: Node3D, rng: RandomNumberGenerator, n := 3) -> void:
	for i in n:
		_mesh(root, _box(Vector3(0.15, 0.002, 0.21)), Vector3(rng.randf_range(-0.02, 0.02), 0.001 + i * 0.002, rng.randf_range(-0.02, 0.02)), _mm("paper", PAPER, 0.95, 0.0, 0.4), Vector3(0, rng.randf_range(-0.4, 0.4), 0))

static func _inhaler(root: Node3D, col: Color) -> void:
	var r := Node3D.new()
	root.add_child(r)
	r.rotation.z = PI * 0.5
	_mesh(r, _cyl(0.018, 0.09), Vector3(0, 0, 0), _mm("inh" + col.to_html(), col, 0.35, 0.3, 0.1), Vector3.ZERO)
	_mesh(r, _cyl(0.012, 0.03), Vector3(0, 0.055, 0), _mm("inhcap", Color(0.85, 0.85, 0.82), 0.4))
	r.position.y = 0.018

static func _jar(root: Node3D, body: Color, lid: Color, h := 0.08, r := 0.035) -> void:
	_mesh(root, _cyl(r, h), Vector3(0, h * 0.5, 0), _m("jar" + body.to_html(), {"base": body, "band": PAPER, "band_y": Vector2(-h * 0.2, h * 0.2), "rough": 0.3, "rust": 0.05}))
	_mesh(root, _cyl(r * 1.02, 0.015), Vector3(0, h + 0.007, 0), _mm("jarlid" + lid.to_html(), lid, 0.4, 0.7, 0.4))

static func _grenade_can(root: Node3D, body: Color, band: Color, glow := Color.BLACK, h := 0.12) -> void:
	_mesh(root, _cyl(0.03, h), Vector3(0, h * 0.5, 0), _m("nade" + body.to_html() + band.to_html(), {"base": body, "band": band, "band_y": Vector2(-h * 0.1, h * 0.1), "metal": 0.5, "rough": 0.5, "rust": 0.35, "glow": glow}))
	_mesh(root, _cyl(0.012, 0.02), Vector3(0, h + 0.01, 0), _mm("steel", STEEL, 0.35, 0.85))
	_mesh(root, _box(Vector3(0.012, 0.06, 0.008)), Vector3(0.028, h - 0.02, 0), _mm("steel", STEEL, 0.35, 0.85))

static func _blade(root: Node3D, len: float, wid: float, handle: Color, hlen := 0.11) -> void:
	_mesh(root, _box(Vector3(len, 0.006, wid)), Vector3(hlen * 0.5 + len * 0.5, 0.012, 0), _mm("blade", Color(0.7, 0.71, 0.73), 0.25, 0.9, 0.35))
	_mesh(root, _box(Vector3(0.012, 0.02, wid * 1.6)), Vector3(hlen * 0.5, 0.012, 0), _mm("steel", STEEL, 0.35, 0.85))
	_mesh(root, _cyl(0.014, hlen), Vector3(0, 0.014, 0), _mm("grip" + handle.to_html(), handle, 0.8, 0.0, 0.2), Vector3(0, 0, PI * 0.5))

static func _more(root: Node3D, id: String, t: String, it: Dictionary, rng: RandomNumberGenerator) -> bool:
	# the special loads: the same box as the plain rounds, banded copper (full metal jacket) or red (explosive)
	if (id.begins_with("ammo_") or id.begins_with("shells")) and id != "ammo_rocket":
		var base := id.trim_suffix("_fmj").trim_suffix("_ex")
		var col: Color = {"ammo_9": Color(0.32, 0.38, 0.22), "ammo_10": Color(0.3, 0.3, 0.34), "ammo_44": Color(0.45, 0.28, 0.18), "ammo_rifle": Color(0.28, 0.33, 0.2), "shells": Color(0.6, 0.15, 0.12)}.get(base, Color(0.35, 0.35, 0.3))
		var size := Vector3(0.22, 0.09, 0.12) if base == "ammo_rifle" else (Vector3(0.18, 0.08, 0.12) if base == "shells" else Vector3(0.16, 0.08, 0.1))
		_ammo(root, col, size)
		if id.ends_with("_fmj") or id.ends_with("_ex"):
			_mesh(root, _box(Vector3(size.x * 1.01, size.y * 0.25, size.z * 1.01)), Vector3(0, size.y * 0.7, 0), _mm("load" + id.get_slice("_", id.get_slice_count("_") - 1), Color(0.75, 0.45, 0.2) if id.ends_with("_fmj") else Color(0.8, 0.1, 0.08), 0.5, 0.3, 0.2))
		return true
	if id == "cal_photo":
		# (build 62) the Calloway photograph in its tin frame, standing on its leg
		root.add_child(Calloway.frame())
		return true
	match id:
		"shade_ash":
			_mesh(root, _sph(0.05, 0.05), Vector3(0, 0.025, 0), _mm("ashcloth", Color(0.25, 0.22, 0.2), 0.95))
			_mesh(root, _sph(0.03, 0.03), Vector3(0, 0.05, 0), _mm("shadeash", Color(0.03, 0.02, 0.04), 0.9, 0.0, 0.0, Color(0.12, 0.04, 0.2)))
		"blast_powder":
			_mesh(root, _cyl(0.06, 0.12, 0.055), Vector3(0, 0.06, 0), _m("keg", {"base": Color(0.4, 0.28, 0.16), "band": Color(0.2, 0.2, 0.2), "band_y": Vector2(0.03, 0.045), "rough": 0.85, "rust": 0.3}))
			_mesh(root, _cyl(0.05, 0.01), Vector3(0, 0.125, 0), _mm("kegtop", Color(0.35, 0.25, 0.15), 0.9))
		"holotape":
			_mesh(root, _box(Vector3(0.1, 0.025, 0.07)), Vector3(0, 0.0125, 0), _m("tapeholo", {"base": Color(0.18, 0.18, 0.2), "band": Color(0.85, 0.8, 0.6), "band_y": Vector2(-0.006, 0.006), "rough": 0.5, "rust": 0.2}))
		"sealed_parcel":
			_mesh(root, _box(Vector3(0.18, 0.09, 0.13)), Vector3(0, 0.045, 0), _m("parcel", {"base": Color(0.62, 0.5, 0.34), "band": Color(0.85, 0.8, 0.65), "band_y": Vector2(-0.005, 0.005), "rough": 0.95, "rust": 0.2}))
			_mesh(root, _cyl(0.015, 0.004), Vector3(0, 0.092, 0), _mm("wax", Color(0.6, 0.08, 0.06), 0.4))
		# ---- thrown
		"sticky":
			_mesh(root, _sph(0.045, 0.07), Vector3(0, 0.035, 0), _mm("sticky", Color(0.65, 0.6, 0.4), 0.55, 0.0, 0.1))
			_mesh(root, _cyl(0.025, 0.02), Vector3(0, 0.075, 0), _mm("steel", STEEL, 0.35, 0.85))
		"incendiary": _grenade_can(root, Color(0.55, 0.12, 0.08), Color(0.95, 0.6, 0.1))
		"smoke": _grenade_can(root, Color(0.55, 0.56, 0.55), Color(0.2, 0.2, 0.22), Color.BLACK, 0.14)
		"flashbang":
			_grenade_can(root, Color(0.3, 0.32, 0.3), Color(0.9, 0.85, 0.3))
			for i in 6:
				var a := i * TAU / 6.0
				_mesh(root, _cyl(0.006, 0.004), Vector3(cos(a) * 0.031, 0.06, sin(a) * 0.031), _mm("hole", DARK, 0.9), Vector3(0, -a, PI * 0.5))
		"cryo": _grenade_can(root, Color(0.75, 0.85, 0.92), Color(0.2, 0.55, 0.95), Color(0.05, 0.2, 0.35))
		"rad_nade":
			_mesh(root, _sph(0.045), Vector3(0, 0.045, 0), _mm("radnade", Color(0.3, 0.35, 0.25), 0.5, 0.5, 0.3, Color(0.15, 0.6, 0.1)))
			_mesh(root, _cyl(0.012, 0.025), Vector3(0, 0.095, 0), _mm("steel", STEEL, 0.35, 0.85))
		"plasma_nade":
			_mesh(root, _sph(0.045), Vector3(0, 0.045, 0), _mm("plasnade", Color(0.25, 0.28, 0.32), 0.4, 0.7, 0.2, Color(0.3, 0.1, 0.6)))
			_torus(root, 0.044, 0.05, {"base": Color(0.6, 0.3, 1.0), "glow": Color(0.5, 0.2, 0.9), "rust": 0.0}, "plasring")
		"nail_bomb":
			_can(root, Color(0.45, 0.4, 0.3), 0.12, 0.045)
			for i in 8:
				var a := i * TAU / 8.0
				_mesh(root, _cyl(0.002, 0.05), Vector3(cos(a) * 0.045, 0.03 + (i % 3) * 0.03, sin(a) * 0.045), _mm("steel", STEEL, 0.35, 0.85), Vector3(0, -a, PI * 0.5))
			_mesh(root, _cyl(0.003, 0.08), Vector3(0, 0.15, 0), _mm("fuse", Color(0.2, 0.15, 0.1), 0.9), Vector3(0.4, 0, 0))
		"prox_mine":
			_mesh(root, _cyl(0.09, 0.035, -1.0, 18), Vector3(0, 0.017, 0), _mm("mine", Color(0.3, 0.33, 0.24), 0.6, 0.4, 0.5))
			_mesh(root, _cyl(0.012, 0.012), Vector3(0, 0.04, 0), _mm("minelight", Color(0.9, 0.15, 0.1), 0.3, 0.0, 0.0, Color(0.8, 0.05, 0.02)))
		"dynamite":
			for i in 3:
				_mesh(root, _cyl(0.016, 0.2), Vector3(0, 0.016 + (0.028 if i == 2 else 0.0), -0.017 + (i % 2) * 0.034 if i < 2 else 0.0), _m("dyn", {"base": Color(0.75, 0.12, 0.1), "band": Color(0.9, 0.85, 0.7), "band_y": Vector2(-0.03, 0.03), "rough": 0.8, "rust": 0.1}), Vector3(0, 0, PI * 0.5))
			_mesh(root, _box(Vector3(0.025, 0.07, 0.075)), Vector3(0, 0.025, 0), _mm("tape", Color(0.4, 0.38, 0.33), 0.6))
			_mesh(root, _cyl(0.002, 0.08), Vector3(0.13, 0.03, 0), _mm("fuse", Color(0.2, 0.15, 0.1), 0.9), Vector3(0, 0, 0.9))
		# ---- chems
		"hush", "redline", "quickstep", "overclock", "viper", "bullshot":
			_syringe(root, {"hush": Color(0.7, 0.75, 0.85), "redline": Color(0.9, 0.1, 0.15), "quickstep": Color(0.95, 0.8, 0.1), "overclock": Color(0.2, 0.9, 0.95), "viper": Color(0.3, 0.8, 0.2), "bullshot": Color(0.7, 0.35, 0.1)}[id])
		"lucid", "clover", "grit", "slowburn", "purge":
			_pills(root, {"lucid": Color(0.6, 0.4, 0.85), "clover": Color(0.3, 0.75, 0.35), "grit": Color(0.6, 0.45, 0.3), "slowburn": Color(0.9, 0.45, 0.15), "purge": Color(0.9, 0.9, 0.9)}[id])
		"silver_tongue", "sunburst": _inhaler(root, Color(0.75, 0.76, 0.8) if id == "silver_tongue" else Color(0.95, 0.65, 0.15))
		"nightjar":
			_mesh(root, _cyl(0.014, 0.05), Vector3(0, 0.025, 0), _mm("dropper", Color(0.25, 0.3, 0.55), 0.2, 0.0, 0.0))
			_mesh(root, _cyl(0.006, 0.03, 0.002), Vector3(0, 0.065, 0), _mm("dropcap", Color(0.9, 0.9, 0.88), 0.4))
		"ironhide": _jar(root, Color(0.45, 0.46, 0.48), DARK, 0.06, 0.045)
		"ashsnuff":
			_mesh(root, _cyl(0.035, 0.018, -1.0, 18), Vector3(0, 0.009, 0), _m("snuff", {"base": Color(0.15, 0.14, 0.13), "band": Color(0.75, 0.6, 0.3), "band_y": Vector2(-0.004, 0.004), "metal": 0.6, "rough": 0.4, "rust": 0.5}))
		"stitch_gel":
			_mesh(root, _cyl(0.016, 0.11), Vector3(0, 0.016, 0), _m("gel", {"base": Color(0.9, 0.9, 0.88), "band": Color(0.2, 0.7, 0.6), "band_y": Vector2(-0.02, 0.02), "rough": 0.4, "rust": 0.0}), Vector3(0, 0, PI * 0.5))
			_mesh(root, _cyl(0.008, 0.02), Vector3(0.065, 0.016, 0), _mm("gelcap", Color(0.2, 0.6, 0.55), 0.4), Vector3(0, 0, PI * 0.5))
		"bloodpack": _bag(root, Color(0.6, 0.05, 0.06))
		"ghostweed":
			for i in 6:
				_mesh(root, _cyl(0.006, 0.13), Vector3(rng.randf_range(-0.03, 0.03), 0.008, rng.randf_range(-0.03, 0.03)), _mm("ghostweed", Color(0.78, 0.8, 0.74), 0.8), Vector3(0, rng.randf() * TAU, PI * 0.5))
		"glowcap_tea", "rad_tea": _jar(root, Color(0.55, 0.42, 0.2) if id == "rad_tea" else Color(0.35, 0.55, 0.3), Color(0.5, 0.5, 0.48), 0.1, 0.035)
		# ---- food and drink
		"canned_beans", "hunter_stew", "coffee_tin":
			_can(root, {"canned_beans": Color(0.75, 0.45, 0.15), "hunter_stew": Color(0.35, 0.25, 0.15), "coffee_tin": Color(0.12, 0.22, 0.4)}[id], 0.12 if id != "coffee_tin" else 0.13, 0.045 if id != "coffee_tin" else 0.055)
		"prewar_cola": _bottle(root, Color(0.4, 0.6, 0.5), Color(0.25, 0.1, 0.05), Color(0.85, 0.1, 0.1))
		"cactus_water": _bottle(root, Color(0.6, 0.8, 0.6), Color(0.55, 0.85, 0.5), Color(0.3, 0.6, 0.25), 0.22)
		"dust_pops":
			_mesh(root, _box(Vector3(0.14, 0.2, 0.05)), Vector3(0, 0.1, 0), _m("cereal", {"base": Color(0.9, 0.75, 0.15), "band": Color(0.85, 0.15, 0.1), "band_y": Vector2(-0.03, 0.03), "rough": 0.85, "rust": 0.35}))
		"flatbread", "pinyon_cake":
			_mesh(root, _cyl(0.08 if id == "flatbread" else 0.05, 0.015 if id == "flatbread" else 0.04, -1.0, 16), Vector3(0, 0.01, 0), _mm("bread" + id, Color(0.82, 0.65, 0.38) if id == "flatbread" else Color(0.6, 0.4, 0.22), 0.9))
			_mesh(root, _box(Vector3(0.18, 0.003, 0.18)), Vector3(0, 0.0015, 0), _mm("cloth", Color(0.75, 0.7, 0.6), 0.95, 0.0, 0.3))
		"smoked_fish":
			_mesh(root, _sph(0.03, 0.04), Vector3(0, 0.02, 0), _mm("fish", Color(0.55, 0.38, 0.2), 0.5, 0.2), Vector3(0, 0, 0))
			root.get_child(root.get_child_count() - 1).scale = Vector3(4.0, 1.0, 1.2)
			_mesh(root, _box(Vector3(0.04, 0.035, 0.004)), Vector3(0.14, 0.02, 0), _mm("fish", Color(0.55, 0.38, 0.2), 0.5, 0.2), Vector3(0, PI * 0.5, 0))
		"hollow_shrooms":
			for i in 3:
				var p := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
				_mesh(root, _cyl(0.008, 0.04), p + Vector3(0, 0.02, 0), _mm("stem", Color(0.85, 0.82, 0.75), 0.8))
				_mesh(root, _sph(0.022, 0.022), p + Vector3(0, 0.045, 0), _mm("cap", Color(0.55, 0.4, 0.3), 0.7))
		"roast_molerat", "iguana_stick", "scorp_tail":
			_stick(root, Vector3(-0.12, 0.01, 0), Vector3(0.12, 0.012, 0), 0.004, _mm("skewer", WOOD, 0.8))
			_mesh(root, _sph(0.03, 0.05), Vector3(0, 0.03, 0), _mm("roast" + id, Color(0.5, 0.28, 0.15) if id != "scorp_tail" else Color(0.65, 0.4, 0.15), 0.6, 0.1))
			root.get_child(root.get_child_count() - 1).scale = Vector3(2.2, 1.0, 1.0)
		"boar_ribs":
			for i in 5:
				_mesh(root, _cyl(0.007, 0.13), Vector3(-0.04 + i * 0.02, 0.012, 0), _mm("rib", Color(0.85, 0.8, 0.7), 0.6), Vector3(PI * 0.5, 0, 0))
			_mesh(root, _box(Vector3(0.12, 0.025, 0.09)), Vector3(0, 0.015, 0), _mm("ribmeat", Color(0.5, 0.25, 0.15), 0.6))
		"vulture_omelette":
			_mesh(root, _cyl(0.09, 0.01, -1.0, 20), Vector3(0, 0.005, 0), _mm("plate", Color(0.85, 0.85, 0.8), 0.3, 0.0, 0.3))
			_mesh(root, _cyl(0.06, 0.015, -1.0, 16), Vector3(0, 0.017, 0), _mm("egg", Color(0.95, 0.8, 0.3), 0.6))
		# ---- ammo
		"ammo_rocket":
			_mesh(root, _cyl(0.035, 0.32), Vector3(0, 0.035, 0), _m("rocket", {"base": Color(0.35, 0.38, 0.28), "band": Color(0.9, 0.8, 0.2), "band_y": Vector2(0.05, 0.08), "metal": 0.4, "rough": 0.5, "rust": 0.3}), Vector3(0, 0, PI * 0.5))
			_mesh(root, _cyl(0.0, 0.08, 0.035), Vector3(0.2, 0.035, 0), _mm("warhead", Color(0.35, 0.38, 0.28), 0.5, 0.4, 0.3), Vector3(0, 0, -PI * 0.5))
		# ---- armour with something that says which
		"power_armor", "sentinel_plate", "riot_gear", "kevlar", "warden_armor", "scrap_armor", "raider_armor":
			var col: Color = {"power_armor": Color(0.32, 0.36, 0.24), "sentinel_plate": Color(0.5, 0.52, 0.55), "riot_gear": Color(0.15, 0.16, 0.18), "kevlar": Color(0.25, 0.28, 0.22), "warden_armor": Color(0.3, 0.33, 0.25), "scrap_armor": Color(0.45, 0.4, 0.35), "raider_armor": Color(0.38, 0.28, 0.2)}[id]
			var metal := 0.6 if id in ["power_armor", "sentinel_plate", "scrap_armor", "warden_armor"] else 0.1
			# a breastplate lying on its back, and a helmet beside it
			_mesh(root, _box(Vector3(0.34, 0.06, 0.4)), Vector3(0, 0.03, 0), _mm("chest" + id, col, 0.55, metal, 0.5))
			_mesh(root, _box(Vector3(0.24, 0.03, 0.3)), Vector3(0, 0.07, 0), _mm("chest" + id, col, 0.55, metal, 0.5))
			_mesh(root, _sph(0.12, 0.17), Vector3(0.3, 0.085, 0.05), _mm("helm" + id, col * 0.9, 0.5, metal, 0.4))
			if id in ["riot_gear", "power_armor", "sentinel_plate"]:
				_mesh(root, _box(Vector3(0.02, 0.06, 0.16)), Vector3(0.41, 0.1, 0.05), _mm("visor" + id, Color(0.2, 0.3, 0.32) if id == "riot_gear" else Color(0.7, 0.5, 0.15), 0.1, 0.3, 0.0, Color(0.15, 0.1, 0.0) if id == "power_armor" else Color.BLACK))
		"hazmat":
			_generic(root, "vault_suit", "armor", {}, rng)
			_mesh(root, _sph(0.08, 0.1), Vector3(0.28, 0.06, 0.0), _mm("mask", Color(0.2, 0.2, 0.2), 0.6))
			_mesh(root, _cyl(0.035, 0.05), Vector3(0.36, 0.05, 0.0), _mm("filter", Color(0.75, 0.65, 0.2), 0.5, 0.3), Vector3(0, 0, PI * 0.5))
		# ---- blades, clubs, tools
		"combat_knife", "bowie": _blade(root, 0.17 if id == "combat_knife" else 0.22, 0.03, DARK if id == "combat_knife" else WOOD)
		"machete", "cleaver": _blade(root, 0.38 if id == "machete" else 0.17, 0.05 if id == "machete" else 0.09, DARK if id == "machete" else WOOD)
		"bat":
			_mesh(root, _cyl(0.035, 0.75, 0.018), Vector3(0, 0.035, 0), _mm("bat", Color(0.62, 0.45, 0.28), 0.6, 0.0, 0.3), Vector3(0, 0, PI * 0.5))
			for i in 4:
				_mesh(root, _cyl(0.002, 0.04), Vector3(-0.25 + i * 0.04, 0.06, 0.0), _mm("steel", STEEL, 0.35, 0.85))
		"lead_pipe": _mesh(root, _cyl(0.022, 0.6), Vector3(0, 0.022, 0), _mm("pipe", Color(0.42, 0.42, 0.44), 0.5, 0.7, 0.7), Vector3(0, 0, PI * 0.5))
		"sledge", "claw_hammer", "fire_axe", "pickaxe", "shovel":
			var shaft := 0.8 if id in ["sledge", "fire_axe", "pickaxe", "shovel"] else 0.32
			_mesh(root, _cyl(0.018, shaft), Vector3(0, 0.018, 0), _mm("haft", WOOD, 0.8, 0.0, 0.3), Vector3(0, 0, PI * 0.5))
			var h := Vector3(shaft * 0.5, 0.018, 0)
			match id:
				"sledge": _mesh(root, _box(Vector3(0.1, 0.1, 0.24)), h, _mm("iron", DARK, 0.6, 0.7, 0.5))
				"claw_hammer": _mesh(root, _box(Vector3(0.03, 0.03, 0.12)), h, _mm("iron", DARK, 0.6, 0.7, 0.5))
				"fire_axe": _mesh(root, _box(Vector3(0.03, 0.02, 0.2)), h + Vector3(0, 0, 0.05), _mm("axehead", Color(0.7, 0.12, 0.1), 0.5, 0.4, 0.4))
				"pickaxe": _mesh(root, _box(Vector3(0.03, 0.03, 0.5)), h, _mm("iron", DARK, 0.6, 0.7, 0.5))
				"shovel": _mesh(root, _box(Vector3(0.24, 0.008, 0.2)), h + Vector3(0.12, 0, 0), _mm("spade", Color(0.45, 0.45, 0.47), 0.5, 0.7, 0.6))
		"piston_fist":
			_mesh(root, _box(Vector3(0.12, 0.08, 0.1)), Vector3(0, 0.04, 0), _mm("fist", Color(0.4, 0.4, 0.42), 0.5, 0.8, 0.5))
			for i in 2:
				_mesh(root, _cyl(0.015, 0.14), Vector3(-0.1, 0.04, -0.025 + i * 0.05), _mm("steel", STEEL, 0.35, 0.85), Vector3(0, 0, PI * 0.5))
		"buzzsaw":
			_mesh(root, _cyl(0.14, 0.006, -1.0, 24), Vector3(0, 0.05, 0), _mm("sawblade", Color(0.7, 0.7, 0.72), 0.3, 0.9, 0.4))
			_mesh(root, _box(Vector3(0.3, 0.09, 0.12)), Vector3(-0.15, 0.045, 0), _mm("sawbody", Color(0.75, 0.55, 0.1), 0.5, 0.3, 0.5))
		_:
			return _keepsake(root, id, t, it, rng)
	return true

# the story's keepsakes, papers and parts, by what they are
static func _keepsake(root: Node3D, id: String, t: String, it: Dictionary, rng: RandomNumberGenerator) -> bool:
	if t not in ["quest", "junk", ""]:
		return false
	var n := (id + " " + String(it.get("n", ""))).to_lower()
	var has := func(words: Array) -> bool:
		for w in words:
			if String(w) in n:
				return true
		return false
	if has.call(["ledger", "book", "log", "list", "deed", "logs"]):
		_book(root, [Color(0.35, 0.12, 0.1), Color(0.12, 0.18, 0.3), Color(0.18, 0.25, 0.15), Color(0.3, 0.22, 0.14)][absi(hash(id)) % 4])
	elif has.call(["note", "slip", "pages", "postcard", "ticket", "parcel opened", "map"]):
		_papers(root, rng, 1 if has.call(["ticket", "slip", "postcard"]) else 3)
	elif has.call(["key"]):
		_mesh(root, _torus_mesh(0.012, 0.022), Vector3(-0.04, 0.004, 0), _mm("brass", BRASS, 0.35, 0.85, 0.3), Vector3(PI * 0.5, 0, 0))
		_mesh(root, _box(Vector3(0.07, 0.006, 0.01)), Vector3(0.01, 0.004, 0), _mm("brass", BRASS, 0.35, 0.85, 0.3))
		_mesh(root, _box(Vector3(0.008, 0.006, 0.02)), Vector3(0.038, 0.004, 0.012), _mm("brass", BRASS, 0.35, 0.85, 0.3))
	elif has.call(["card", "marker", "chip"]):
		_mesh(root, _box(Vector3(0.085, 0.004, 0.055)), Vector3(0, 0.002, 0), _m("card" + id, {"base": Color(0.8, 0.78, 0.7), "band": Color(0.75, 0.15, 0.1), "band_y": Vector2(-0.003, 0.003), "rough": 0.4, "rust": 0.1}))
	elif has.call(["tags", "badge", "star", "token", "medal", "coin", "crown", "collar"]):
		if has.call(["tags"]):
			for i in 2:
				_mesh(root, _box(Vector3(0.05, 0.003, 0.028)), Vector3(i * 0.012, 0.002 + i * 0.003, i * 0.01), _mm("tag", STEEL, 0.4, 0.85, 0.2))
			_torus(root, 0.0015, 0.03, _p(STEEL, 0.4, 0.85, 0.1), "chain")
		elif has.call(["collar"]):
			_torus(root, 0.05, 0.065, _p(Color(0.4, 0.2, 0.12), 0.8, 0.0, 0.3), "collar")
		elif has.call(["crown"]):
			_torus(root, 0.06, 0.075, _p(Color(0.45, 0.45, 0.48), 0.5, 0.8, 0.6), "ironcrown")
		else:
			_mesh(root, _cyl(0.028, 0.005, -1.0, 5 if has.call(["star"]) else 16), Vector3(0, 0.003, 0), _mm("tok" + id, BRASS if not has.call(["tin"]) else STEEL, 0.35, 0.9, 0.3))
	elif has.call(["locket", "watch", "charm"]):
		_mesh(root, _cyl(0.022, 0.008, -1.0, 18), Vector3(0, 0.004, 0), _mm("locket", Color(0.8, 0.65, 0.3), 0.3, 0.9, 0.2))
		_torus(root, 0.001, 0.05, _p(Color(0.8, 0.65, 0.3), 0.3, 0.9, 0.2), "chain_g")
	elif has.call(["sample", "vial"]):
		_mesh(root, _cyl(0.012, 0.08), Vector3(0, 0.012, 0), _m("vial" + id, {"base": Color(0.4, 0.9, 0.3) if "glow" in id else Color(0.55, 0.6, 0.4), "rough": 0.1, "rust": 0.0, "glow": Color(0.1, 0.5, 0.05) if "glow" in id else Color.BLACK}), Vector3(0, 0, PI * 0.5))
		_mesh(root, _cyl(0.013, 0.015), Vector3(0.045, 0.012, 0), _mm("cork", Color(0.6, 0.45, 0.3), 0.9), Vector3(0, 0, PI * 0.5))
	elif has.call(["shard", "pebble", "alloy", "core", "crystal"]):
		var c := Color(0.6, 0.45, 0.8) if has.call(["pebble", "shard"]) else (Color(0.75, 0.78, 0.8) if has.call(["alloy"]) else Color(0.6, 0.75, 0.85))
		_mesh(root, _cyl(0.0, 0.09, 0.025, 5), Vector3(0, 0.03, 0), _mm("shard" + id, c, 0.2, 0.4, 0.0, c * 0.25), Vector3(0, 0, 1.2))
	elif has.call(["radio", "rig", "box", "strongbox", "crate", "case"]):
		var big: bool = has.call(["strongbox", "crate", "rig"])
		var s := Vector3(0.3, 0.14, 0.2) if big else Vector3(0.16, 0.1, 0.07)
		_mesh(root, _box(s), Vector3(0, s.y * 0.5, 0), _m("case" + id, {"base": Color(0.35, 0.37, 0.32) if not "powder" in id else Color(0.45, 0.33, 0.2), "band": Color(0.85, 0.75, 0.2), "band_y": Vector2(-0.01, 0.01), "metal": 0.5, "rough": 0.55, "rust": 0.55}))
		if has.call(["radio"]):
			_stick(root, Vector3(0.05, s.y, 0), Vector3(0.05, s.y + 0.2, 0), 0.003, _mm("steel", STEEL, 0.35, 0.85))
		else:
			_mesh(root, _box(Vector3(s.x * 0.4, 0.02, 0.02)), Vector3(0, s.y + 0.01, 0), _mm("handle", DARK, 0.5, 0.6))
	elif has.call(["cell", "regulator", "injector", "beacon", "governor", "housing", "gasket"]):
		if has.call(["gasket"]):
			for i in 3:
				_torus(root, 0.03 + i * 0.012, 0.038 + i * 0.012, _p(Color(0.12, 0.12, 0.12), 0.8), "gasket%d" % i)
		elif has.call(["housing"]):
			_mesh(root, _cyl(0.07, 0.12, 0.06), Vector3(0, 0.06, 0), _mm("cast", Color(0.4, 0.38, 0.36), 0.85, 0.6, 0.7))
		else:
			_mesh(root, _cyl(0.04, 0.16), Vector3(0, 0.04, 0), _m("part" + id, {"base": Color(0.5, 0.52, 0.55), "band": Color(0.95, 0.75, 0.15), "band_y": Vector2(-0.02, 0.02), "metal": 0.8, "rough": 0.35, "rust": 0.3, "glow": Color(0.1, 0.35, 0.1) if has.call(["cell", "beacon"]) else Color.BLACK}), Vector3(0, 0, PI * 0.5))
	elif has.call(["bell"]):
		_mesh(root, _cyl(0.04, 0.1, 0.11), Vector3(0, 0.05, 0), _mm("bell", Color(0.7, 0.5, 0.2), 0.35, 0.9, 0.5))
	elif has.call(["harmonica"]):
		_mesh(root, _box(Vector3(0.1, 0.02, 0.025)), Vector3(0, 0.01, 0), _mm("harp", STEEL, 0.25, 0.9, 0.2))
	elif has.call(["hat"]):
		_mesh(root, _cyl(0.14, 0.01, -1.0, 20), Vector3(0, 0.005, 0), _mm("hat", Color(0.35, 0.27, 0.18), 0.9))
		_mesh(root, _cyl(0.08, 0.09, 0.075), Vector3(0, 0.05, 0), _mm("hat", Color(0.35, 0.27, 0.18), 0.9))
	elif has.call(["pelt", "hide"]):
		_mesh(root, _box(Vector3(0.36, 0.02, 0.26)), Vector3(0, 0.01, 0), _mm("pelt", Color(0.45, 0.38, 0.3), 0.95), Vector3(0, 0.4, 0.04))
	elif has.call(["lantern"]):
		_mesh(root, _cyl(0.035, 0.1), Vector3(0, 0.05, 0), _mm("brass", BRASS, 0.35, 0.85, 0.3))
		_mesh(root, _cyl(0.02, 0.04, 0.035), Vector3(0, 0.12, 0), _mm("brass", BRASS, 0.35, 0.85, 0.3))
	elif has.call(["seed"]):
		_mesh(root, _box(Vector3(0.08, 0.012, 0.11)), Vector3(0, 0.006, 0), _m("seedpk", {"base": Color(0.85, 0.8, 0.6), "band": Color(0.3, 0.6, 0.25), "band_y": Vector2(-0.004, 0.004), "rough": 0.9, "rust": 0.2}))
	elif has.call(["rags", "flint", "tool roll", "tool_roll"]):
		_mesh(root, _box(Vector3(0.22, 0.05, 0.12)), Vector3(0, 0.025, 0), _mm("rag", Color(0.45, 0.4, 0.32), 0.95, 0.0, 0.4), Vector3(0, 0.3, 0))
		_mesh(root, _box(Vector3(0.05, 0.02, 0.03)), Vector3(0.14, 0.01, 0.0), _mm("flint", DARK, 0.6, 0.3))
	elif has.call(["meds"]):
		_mesh(root, _box(Vector3(0.18, 0.09, 0.12)), Vector3(0, 0.045, 0), _m("medkit", {"base": Color(0.85, 0.85, 0.82), "band": Color(0.8, 0.1, 0.1), "band_y": Vector2(-0.012, 0.012), "rough": 0.5, "rust": 0.3}))
	elif has.call(["takings", "pouch", "bag"]):
		_mesh(root, _sph(0.06, 0.08), Vector3(0, 0.04, 0), _mm("pouch", Color(0.45, 0.33, 0.2), 0.9))
	else:
		return false
	return true

static func _torus_mesh(inner: float, outer: float) -> Dictionary:
	return {"k": "torus", "i": inner, "o": outer}

# which items still fall back to a plain shape (for the tests)
static func plain(id: String) -> bool:
	var it: Dictionary = Game.item(id)
	var t := String(it.get("t", ""))
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	var ok := false
	if build_known(id):
		ok = true
	elif _more(root, id, t, it, rng) or not _few(id).is_empty():
		ok = true
	elif t in ["weapon", "armor"] and (t == "armor" or not preload("res://scripts/player.gd").model_for(id).is_empty() or it.has("mglb")):
		ok = true
	root.free()
	return not ok


# (build 57) Meridian, 1923: what's in its shops, tills and pockets
static func _d23(root: Node3D, id: String, rng: RandomNumberGenerator) -> bool:
	var gold := _mm("d23_gold", Color(0.85, 0.66, 0.28), 0.35, 0.8, 0.05)
	var silver := _mm("d23_silver", Color(0.78, 0.78, 0.8), 0.3, 0.85, 0.05)
	var cream := _mm("d23_cream", Color(0.9, 0.86, 0.74), 0.9, 0.0, 0.05)
	var black := _mm("d23_black", Color(0.05, 0.05, 0.06), 0.5, 0.0, 0.05)
	match id:
		"d23_silver_dollar", "d23_pennies":
			var cm := silver if id == "d23_silver_dollar" else _mm("d23_copper", Color(0.7, 0.4, 0.22), 0.4, 0.8, 0.2)
			for i in (1 if id == "d23_silver_dollar" else 5):
				_mesh(root, _cyl(0.019 if id == "d23_silver_dollar" else 0.0095, 0.003), Vector3(rng.randf_range(-0.02, 0.02) * mini(i, 1), 0.0015 + i * 0.003, rng.randf_range(-0.02, 0.02) * mini(i, 1)), cm)
		"d23_banknote":
			_mesh(root, _box(Vector3(0.156, 0.002, 0.066)), Vector3(0, 0.001, 0), _mm("d23_note", Color(0.55, 0.65, 0.48), 0.9, 0.0, 0.1))
		"d23_pocket_watch":
			_mesh(root, _cyl(0.026, 0.012), Vector3(0, 0.006, 0), gold)
			_mesh(root, _cyl(0.022, 0.002), Vector3(0, 0.0125, 0), cream)
			_mesh(root, _cyl(0.004, 0.01), Vector3(0, 0.006, 0.03), gold, Vector3(PI * 0.5, 0, 0))
			_mesh(root, _torus_mesh(0.004, 0.008), Vector3(0, 0.006, 0.04), gold, Vector3(PI * 0.5, 0, 0))
		"d23_wristwatch":
			_mesh(root, _cyl(0.017, 0.01), Vector3(0, 0.008, 0), silver)
			_mesh(root, _cyl(0.014, 0.002), Vector3(0, 0.014, 0), cream)
			_mesh(root, _box(Vector3(0.016, 0.004, 0.12)), Vector3(0, 0.002, 0), _mm("d23_strap", Color(0.3, 0.2, 0.12), 0.8))
		"d23_alarm_clock":
			_mesh(root, _cyl(0.06, 0.035), Vector3(0, 0.075, 0), _mm("d23_nickel", Color(0.75, 0.74, 0.7), 0.3, 0.8, 0.1), Vector3(PI * 0.5, 0, 0))
			_mesh(root, _cyl(0.052, 0.002), Vector3(0, 0.075, 0.018), cream, Vector3(PI * 0.5, 0, 0))
			for sx in [-0.035, 0.035]:
				_mesh(root, _sph(0.022), Vector3(sx, 0.14, 0), _mm("d23_nickel", Color(0.75, 0.74, 0.7), 0.3, 0.8, 0.1))
				_stick(root, Vector3(sx * 1.2, 0.0, 0), Vector3(sx * 0.9, 0.04, 0), 0.004, black)
		"d23_fountain_pen":
			_mesh(root, _cyl(0.006, 0.13), Vector3(0, 0.006, 0), black, Vector3(0, 0, PI * 0.5))
			_mesh(root, _cyl(0.0062, 0.012), Vector3(0.03, 0.006, 0), gold, Vector3(0, 0, PI * 0.5))
		"d23_ink":
			_mesh(root, _box(Vector3(0.05, 0.05, 0.05)), Vector3(0, 0.025, 0), _m("glass" + Color(0.3, 0.32, 0.4).to_html(), {"base": Color(0.12, 0.14, 0.3), "rough": 0.1, "metal": 0.1, "rust": 0.0, "alpha": 0.85}))
			_mesh(root, _cyl(0.012, 0.012), Vector3(0, 0.056, 0), black)
		"d23_postcard", "d23_photograph":
			_mesh(root, _box(Vector3(0.14, 0.002, 0.09)), Vector3(0, 0.001, 0), _mm("d23_card", Color(0.78, 0.7, 0.52) if id == "d23_photograph" else Color(0.6, 0.7, 0.75), 0.9, 0.0, 0.2))
		"d23_cigar_box":
			_mesh(root, _box(Vector3(0.22, 0.05, 0.14)), Vector3(0, 0.025, 0), _mm("d23_cedar", Color(0.55, 0.3, 0.16), 0.7, 0.0, 0.1))
			_mesh(root, _box(Vector3(0.12, 0.002, 0.08)), Vector3(0, 0.051, 0), _mm("d23_label", Color(0.85, 0.7, 0.3), 0.8, 0.0, 0.1))
		"d23_cigarettes":
			_mesh(root, _box(Vector3(0.055, 0.085, 0.022)), Vector3(0, 0.0425, 0), _mm("d23_pack", Color(0.82, 0.72, 0.45), 0.85, 0.0, 0.1))
		"d23_cigarette_case":
			_mesh(root, _box(Vector3(0.09, 0.012, 0.075)), Vector3(0, 0.006, 0), silver)
		"d23_matches":
			_mesh(root, _box(Vector3(0.045, 0.006, 0.035)), Vector3(0, 0.003, 0), _mm("d23_matchbook", Color(0.15, 0.3, 0.5), 0.8))
		"d23_newspaper", "d23_map", "d23_sheet_music":
			_mesh(root, _box(Vector3(0.3, 0.012, 0.21)), Vector3(0, 0.006, 0), cream)
			_mesh(root, _box(Vector3(0.24, 0.0015, 0.05)), Vector3(0, 0.013, -0.06), _mm("d23_headline", Color(0.15, 0.14, 0.13), 0.9))
		"d23_dime_novel":
			_book(root, Color(0.75, 0.3, 0.15), 0.17, 0.25, 0.012)
		"d23_record":
			_mesh(root, _box(Vector3(0.26, 0.006, 0.26)), Vector3(0, 0.003, 0), _mm("d23_sleeve", Color(0.62, 0.48, 0.3), 0.9))
			_mesh(root, _cyl(0.125, 0.002), Vector3(0.02, 0.007, 0), black)
		"d23_camera":
			_mesh(root, _box(Vector3(0.16, 0.1, 0.05)), Vector3(0, 0.05, 0), black)
			_mesh(root, _box(Vector3(0.08, 0.08, 0.07)), Vector3(0, 0.05, 0.055), _mm("d23_bellows", Color(0.12, 0.1, 0.1), 0.9))
			_mesh(root, _cyl(0.022, 0.02), Vector3(0, 0.05, 0.1), silver, Vector3(PI * 0.5, 0, 0))
		"d23_tin_soldier":
			_mesh(root, _cyl(0.012, 0.004), Vector3(0, 0.002, 0), _mm("d23_tin_green", Color(0.3, 0.36, 0.2), 0.5, 0.5))
			_mesh(root, _cyl(0.008, 0.045), Vector3(0, 0.026, 0), _mm("d23_tin_green", Color(0.3, 0.36, 0.2), 0.5, 0.5))
			_mesh(root, _sph(0.008), Vector3(0, 0.055, 0), _mm("d23_tin_face", Color(0.85, 0.65, 0.5), 0.6))
		"d23_spinning_top":
			_mesh(root, _cyl(0.035, 0.04, 0.004), Vector3(0, 0.03, 0), _mm("d23_top", Color(0.75, 0.15, 0.12), 0.5), Vector3(PI, 0, 0))
			_mesh(root, _cyl(0.006, 0.02), Vector3(0, 0.06, 0), _mm("d23_top2", Color(0.9, 0.8, 0.3), 0.5))
		"d23_pearls":
			for i in 14:
				var a := i * TAU / 14.0
				_mesh(root, _sph(0.007), Vector3(cos(a) * 0.04, 0.007, sin(a) * 0.05), _mm("d23_pearl", Color(0.92, 0.9, 0.86), 0.2, 0.1, 0.0))
		"d23_carnation", "d23_bouquet":
			var n := 1 if id == "d23_carnation" else 5
			for i in n:
				var o := Vector3(rng.randf_range(-0.03, 0.03), 0.0, rng.randf_range(-0.03, 0.03)) * mini(i, 1)
				_stick(root, o + Vector3(0, 0.005, -0.12), o + Vector3(0, 0.01, 0.06), 0.003, _mm("d23_stem", Color(0.2, 0.4, 0.15), 0.8))
				_mesh(root, _sph(0.02), o + Vector3(0, 0.02, 0.07), _mm("d23_bloom" + str(i % 3), [Color(0.75, 0.08, 0.1), Color(0.92, 0.85, 0.8), Color(0.9, 0.5, 0.6)][i % 3], 0.8))
			if id == "d23_bouquet":
				_mesh(root, _cyl(0.04, 0.14, 0.015), Vector3(0, 0.03, -0.04), cream, Vector3(-PI * 0.5, 0, 0))
		"d23_hair_tonic", "d23_tonic", "d23_gin", "d23_sarsaparilla", "d23_root_beer", "d23_milk":
			var c: Array = {"d23_hair_tonic": [Color(0.5, 0.75, 0.6), Color(0.6, 0.85, 0.5), Color(0.9, 0.85, 0.7)], "d23_tonic": [Color(0.45, 0.3, 0.2), Color(0.5, 0.2, 0.1), Color(0.85, 0.8, 0.65)],
				"d23_gin": [Color(0.8, 0.85, 0.85), Color(0.85, 0.88, 0.88), Color(0.9, 0.9, 0.85)], "d23_sarsaparilla": [Color(0.35, 0.25, 0.15), Color(0.3, 0.15, 0.08), Color(0.85, 0.2, 0.15)],
				"d23_root_beer": [Color(0.35, 0.25, 0.15), Color(0.25, 0.12, 0.06), Color(0.9, 0.85, 0.7)], "d23_milk": [Color(0.9, 0.9, 0.9), Color(0.95, 0.95, 0.92), Color(0.95, 0.95, 0.95)]}[id]
			_bottle(root, c[0], c[1], c[2], 0.22 if id != "d23_milk" else 0.2)
		"d23_coffee":
			_mesh(root, _cyl(0.04, 0.07, 0.045), Vector3(0, 0.035, 0), _mm("d23_china", Color(0.92, 0.91, 0.88), 0.3))
			_mesh(root, _cyl(0.038, 0.002), Vector3(0, 0.068, 0), _mm("d23_coffee_top", Color(0.2, 0.12, 0.06), 0.2))
			_mesh(root, _cyl(0.075, 0.008), Vector3(0, 0.002, 0), _mm("d23_china", Color(0.92, 0.91, 0.88), 0.3))
		"d23_bread", "d23_pie", "d23_sandwich", "d23_hot_dog", "d23_doughnut", "d23_cheese", "d23_sausages":
			var crust := _mm("d23_crust", Color(0.72, 0.48, 0.24), 0.85, 0.0, 0.05)
			match id:
				"d23_bread":
					var loaf := _mesh(root, _sph(0.08, 0.1), Vector3(0, 0.05, 0), crust)
					loaf.scale = Vector3(1.6, 1.0, 1.0)
				"d23_pie":
					_mesh(root, _cyl(0.11, 0.035, 0.12), Vector3(0, 0.018, 0), _mm("d23_tin", Color(0.6, 0.6, 0.6), 0.4, 0.7))
					_mesh(root, _cyl(0.105, 0.02), Vector3(0, 0.04, 0), crust)
				"d23_sandwich", "d23_hot_dog":
					_mesh(root, _box(Vector3(0.14, 0.045, 0.1) if id == "d23_sandwich" else Vector3(0.16, 0.04, 0.05)), Vector3(0, 0.022, 0), _mm("d23_waxpaper", Color(0.88, 0.86, 0.78), 0.6))
				"d23_doughnut": _mesh(root, _torus_mesh(0.02, 0.05), Vector3(0, 0.02, 0), crust)
				"d23_cheese": _mesh(root, _cyl(0.07, 0.06, 0.07, 3), Vector3(0, 0.03, 0), _mm("d23_cheese", Color(0.9, 0.72, 0.3), 0.7))
				"d23_sausages":
					for i in 4:
						_mesh(root, _cyl(0.018, 0.1), Vector3(-0.06 + i * 0.04, 0.018, 0), _mm("d23_sausage", Color(0.55, 0.22, 0.15), 0.5), Vector3(PI * 0.5, 0, 0))
		"d23_apple", "d23_orange":
			_mesh(root, _sph(0.04), Vector3(0, 0.04, 0), _mm(id, Color(0.75, 0.1, 0.08) if id == "d23_apple" else Color(0.95, 0.55, 0.1), 0.4))
		"d23_peanuts":
			_mesh(root, _cyl(0.045, 0.14, 0.005), Vector3(0, 0.07, 0), cream, Vector3(PI, 0, 0))
		"d23_candy":
			_mesh(root, _box(Vector3(0.12, 0.015, 0.035)), Vector3(0, 0.008, 0), _mm("d23_wrapper", Color(0.85, 0.8, 0.75), 0.6))
			_mesh(root, _box(Vector3(0.05, 0.016, 0.036)), Vector3(0, 0.008, 0), _mm("d23_wrapper2", Color(0.15, 0.25, 0.6), 0.6))
		"d23_peaches":
			_can(root, Color(0.9, 0.55, 0.2))
		"d23_aspirin", "d23_shoe_polish":
			_mesh(root, _cyl(0.035, 0.018), Vector3(0, 0.009, 0), _mm(id + "_tin", Color(0.8, 0.15, 0.1) if id == "d23_aspirin" else Color(0.1, 0.1, 0.1), 0.4, 0.6))
		"d23_bandage":
			_mesh(root, _box(Vector3(0.06, 0.06, 0.06)), Vector3(0, 0.03, 0), _mm("d23_jj", Color(0.2, 0.35, 0.65), 0.8))
		"d23_shave_kit":
			_mesh(root, _box(Vector3(0.16, 0.05, 0.08)), Vector3(0, 0.025, 0), _mm("d23_tin", Color(0.6, 0.6, 0.6), 0.4, 0.7))
		"d23_cloche", "d23_fedora":
			var hm := _mm(id, Color(0.55, 0.2, 0.25) if id == "d23_cloche" else Color(0.32, 0.32, 0.3), 0.9)
			_mesh(root, _cyl(0.17 if id == "d23_fedora" else 0.13, 0.01), Vector3(0, 0.005, 0), hm)
			_mesh(root, _cyl(0.1, 0.12, 0.085), Vector3(0, 0.07, 0), hm)
			_mesh(root, _cyl(0.102, 0.025), Vector3(0, 0.025, 0), black)
		"d23_necktie":
			_mesh(root, _box(Vector3(0.06, 0.006, 0.4)), Vector3(0, 0.003, 0), _mm("d23_silk", Color(0.45, 0.1, 0.15), 0.4))
		"d23_suit":
			_mesh(root, _box(Vector3(0.4, 0.06, 0.5)), Vector3(0, 0.03, 0), _mm("d23_worsted", Color(0.14, 0.16, 0.26), 0.9))
			_mesh(root, _box(Vector3(0.08, 0.062, 0.2)), Vector3(0, 0.032, -0.12), _mm("d23_shirt", Color(0.92, 0.92, 0.9), 0.8))
		"d23_cane":
			_stick(root, Vector3(-0.45, 0.012, 0), Vector3(0.45, 0.012, 0), 0.011, _mm("d23_malacca", Color(0.45, 0.28, 0.14), 0.4))
			_mesh(root, _sph(0.02), Vector3(0.46, 0.015, 0), silver)
		"d23_razor":
			_mesh(root, _box(Vector3(0.13, 0.008, 0.018)), Vector3(0, 0.004, 0), _mm("d23_ivory", Color(0.9, 0.87, 0.78), 0.4))
			_mesh(root, _box(Vector3(0.09, 0.003, 0.016)), Vector3(0.08, 0.004, 0.005), silver)
		_:
			return false
	return true

# (build 111) and the rest of 1923's shops, fifty-odd things that had all been the same brown parcel. Written short: each a few
# shapes, [b, size, where, colour] a box, [c, radius, height, where, colour, top radius, turned] a round, [s, radius, where, colour]
const F_WHITE := Color(0.9, 0.88, 0.82)
const F_TIN := Color(0.7, 0.7, 0.72)
const F_BRASSY := Color(0.8, 0.62, 0.28)
const F_OAK := Color(0.5, 0.33, 0.18)
const F_INKY := Color(0.09, 0.08, 0.08)
const F_LEAF := Color(0.24, 0.42, 0.16)
static func _few(id: String) -> Array:
	var X := Vector3(0, 0, PI * 0.5)
	var Z := Vector3(PI * 0.5, 0, 0)
	match id:
		"d23_soap": return [["b", Vector3(0.09, 0.03, 0.055), Vector3(0, 0.015, 0), Color(0.86, 0.8, 0.55)], ["b", Vector3(0.05, 0.002, 0.025), Vector3(0, 0.031, 0), Color(0.74, 0.67, 0.42)]]
		"d23_talcum": return [["c", 0.03, 0.12, Vector3(0, 0.06, 0), Color(0.75, 0.55, 0.62)], ["c", 0.024, 0.012, Vector3(0, 0.126, 0), F_TIN], ["c", 0.0305, 0.05, Vector3(0, 0.06, 0), F_WHITE]]
		"d23_iodine", "d23_cough_syrup": return [["c", 0.022, 0.07, Vector3(0, 0.035, 0), Color(0.3, 0.12, 0.04)], ["c", 0.009, 0.02, Vector3(0, 0.08, 0), Color(0.3, 0.12, 0.04)], ["c", 0.011, 0.014, Vector3(0, 0.094, 0), F_INKY], ["c", 0.0225, 0.035, Vector3(0, 0.034, 0), F_WHITE if id == "d23_iodine" else Color(0.85, 0.7, 0.3)]]
		"d23_rye": return [["c", 0.038, 0.17, Vector3(0, 0.085, 0), Color(0.36, 0.17, 0.05)], ["c", 0.036, 0.04, Vector3(0, 0.19, 0), Color(0.36, 0.17, 0.05), 0.013], ["c", 0.013, 0.05, Vector3(0, 0.235, 0), Color(0.36, 0.17, 0.05)], ["c", 0.015, 0.02, Vector3(0, 0.265, 0), F_INKY], ["c", 0.0385, 0.07, Vector3(0, 0.08, 0), Color(0.86, 0.8, 0.62)]]
		"d23_coca_cola": return [["c", 0.028, 0.06, Vector3(0, 0.03, 0), Color(0.16, 0.07, 0.03), 0.024], ["c", 0.024, 0.05, Vector3(0, 0.085, 0), Color(0.16, 0.07, 0.03), 0.027], ["c", 0.027, 0.05, Vector3(0, 0.135, 0), Color(0.4, 0.55, 0.45), 0.012], ["c", 0.012, 0.03, Vector3(0, 0.175, 0), Color(0.4, 0.55, 0.45)], ["c", 0.014, 0.008, Vector3(0, 0.193, 0), F_TIN]]
		"d23_ice_cream_soda": return [["c", 0.045, 0.01, Vector3(0, 0.005, 0), Color(0.75, 0.82, 0.85)], ["c", 0.01, 0.04, Vector3(0, 0.03, 0), Color(0.75, 0.82, 0.85)], ["c", 0.022, 0.13, Vector3(0, 0.115, 0), Color(0.55, 0.28, 0.2), 0.042], ["s", 0.038, Vector3(0, 0.195, 0), Color(0.93, 0.87, 0.74)], ["s", 0.011, Vector3(0.008, 0.237, 0), Color(0.75, 0.05, 0.06)], ["c", 0.004, 0.13, Vector3(0.028, 0.23, 0), Color(0.88, 0.82, 0.7), 0.004, Vector3(0, 0, -0.25)]]
		"d23_corn_flakes", "d23_crackers", "d23_cookies", "d23_cracker_jack":
			var c: Color = {"d23_corn_flakes": Color(0.8, 0.68, 0.36), "d23_crackers": Color(0.22, 0.32, 0.5), "d23_cookies": Color(0.62, 0.24, 0.16), "d23_cracker_jack": Color(0.75, 0.16, 0.12)}[id]
			return [["b", Vector3(0.13, 0.19, 0.05), Vector3(0, 0.095, 0), c], ["b", Vector3(0.1, 0.06, 0.002), Vector3(0, 0.135, 0.026), F_WHITE], ["b", Vector3(0.06, 0.05, 0.002), Vector3(0, 0.06, 0.026), Color(0.85, 0.65, 0.2)], ["b", Vector3(0.131, 0.012, 0.051), Vector3(0, 0.012, 0), F_WHITE]]
		"d23_bun": return [["s", 0.05, Vector3(0, 0.02, 0), Color(0.66, 0.4, 0.17), 0.055], ["b", Vector3(0.05, 0.004, 0.008), Vector3(0, 0.047, 0), F_WHITE], ["b", Vector3(0.008, 0.004, 0.05), Vector3(0, 0.047, 0), F_WHITE]]
		"d23_eggs":
			var e := [["b", Vector3(0.16, 0.03, 0.11), Vector3(0, 0.015, 0), Color(0.6, 0.55, 0.45)]]
			for i in 6:
				e.append(["s", 0.021, Vector3((i % 3 - 1) * 0.048, 0.038, (i / 3 - 0.5) * 0.048), Color(0.86, 0.7, 0.55) if i % 2 else F_WHITE, 0.052])
			return e
		"d23_bacon", "d23_steak", "snake_meat":
			var m := Color(0.55, 0.12, 0.1)
			var e := [["b", Vector3(0.2, 0.003, 0.16), Vector3(0, 0.0015, 0), Color(0.78, 0.7, 0.55)]]
			if id == "d23_bacon":
				for i in 5:
					e.append(["b", Vector3(0.16, 0.006, 0.014), Vector3(0.0, 0.007, -0.05 + i * 0.025), m if i % 2 else Color(0.88, 0.72, 0.62)])
					e.append(["b", Vector3(0.16, 0.006, 0.01), Vector3(0.0, 0.0065, -0.037 + i * 0.025), Color(0.86, 0.66, 0.56)])
			else:
				e.append_array([["s", 0.055, Vector3(-0.02, 0.012, 0), m, 0.03], ["s", 0.042, Vector3(0.035, 0.012, 0.012), m, 0.028], ["b", Vector3(0.05, 0.008, 0.01), Vector3(0.0, 0.022, -0.03), F_WHITE]])
			return e
		"d23_chicken", "d23_pot_roast": return [["c", 0.12, 0.012, Vector3(0, 0.006, 0), Color(0.86, 0.85, 0.8), 0.14], ["s", 0.07, Vector3(0, 0.05, 0), Color(0.6, 0.32, 0.12), 0.1], ["s", 0.028, Vector3(0.06, 0.045, 0.035), Color(0.62, 0.33, 0.12)], ["s", 0.028, Vector3(0.06, 0.045, -0.035), Color(0.62, 0.33, 0.12)], ["c", 0.007, 0.05, Vector3(0.098, 0.05, 0.04), F_WHITE, 0.007, X], ["c", 0.007, 0.05, Vector3(0.098, 0.05, -0.04), F_WHITE, 0.007, X]] if id == "d23_chicken" else [["c", 0.12, 0.012, Vector3(0, 0.006, 0), Color(0.86, 0.85, 0.8), 0.14], ["b", Vector3(0.13, 0.06, 0.09), Vector3(0, 0.042, 0), Color(0.33, 0.16, 0.08)], ["s", 0.02, Vector3(-0.09, 0.026, 0.03), Color(0.8, 0.4, 0.1)], ["s", 0.022, Vector3(-0.085, 0.027, -0.03), Color(0.75, 0.6, 0.35)], ["s", 0.02, Vector3(0.09, 0.026, 0.01), Color(0.8, 0.4, 0.1)]]
		"d23_chili": return [["c", 0.05, 0.05, Vector3(0, 0.025, 0), Color(0.85, 0.82, 0.74), 0.075], ["c", 0.07, 0.004, Vector3(0, 0.047, 0), Color(0.45, 0.12, 0.05)], ["s", 0.01, Vector3(0.02, 0.05, 0.01), Color(0.35, 0.08, 0.05)], ["s", 0.01, Vector3(-0.025, 0.05, -0.02), Color(0.35, 0.08, 0.05)], ["c", 0.004, 0.13, Vector3(0.06, 0.075, 0), F_TIN, 0.004, Vector3(0, 0, -0.9)]]
		"d23_pear": return [["s", 0.036, Vector3(0, 0.034, 0), Color(0.66, 0.68, 0.22)], ["s", 0.023, Vector3(0, 0.068, 0), Color(0.68, 0.68, 0.24), 0.056], ["c", 0.002, 0.024, Vector3(0.002, 0.104, 0), F_OAK]]
		"d23_chewing_gum": return [["b", Vector3(0.075, 0.01, 0.022), Vector3(0, 0.005, 0), Color(0.82, 0.76, 0.3)], ["b", Vector3(0.03, 0.0105, 0.0225), Vector3(0, 0.005, 0), Color(0.6, 0.14, 0.1)]]
		"d23_lily", "d23_rose", "d23_violets":
			var c: Color = {"d23_lily": Color(0.95, 0.92, 0.84), "d23_rose": Color(0.66, 0.05, 0.08), "d23_violets": Color(0.35, 0.2, 0.6)}[id]
			var e := [["c", 0.004, 0.24, Vector3(0, 0.012, 0), F_LEAF, 0.003, X], ["s", 0.018, Vector3(-0.03, 0.014, 0.018), F_LEAF, 0.006], ["s", 0.018, Vector3(-0.06, 0.014, -0.016), F_LEAF, 0.006]]
			if id == "d23_lily":
				for i in 6:
					e.append(["s", 0.014, Vector3(0.13 + 0.012 * cos(i * 1.05), 0.02 + 0.02 * sin(i * 1.05), 0.026 * cos(i * 1.05 + 1.0)), c, 0.05])
				e.append(["s", 0.007, Vector3(0.15, 0.02, 0), Color(0.85, 0.6, 0.12)])
			elif id == "d23_rose":
				e.append_array([["s", 0.026, Vector3(0.125, 0.026, 0), c], ["s", 0.018, Vector3(0.14, 0.034, 0.008), Color(0.78, 0.1, 0.12)], ["s", 0.018, Vector3(0.134, 0.022, -0.014), Color(0.5, 0.03, 0.05)]])
			else:
				for i in 11:
					e.append(["s", 0.011, Vector3(0.1 + 0.03 * cos(i * 2.4), 0.02 + 0.006 * (i % 3), 0.034 * sin(i * 2.4)), c if i % 3 else Color(0.5, 0.36, 0.75)])
			return e
		"d23_ostrich_feather":
			var e := [["c", 0.002, 0.3, Vector3(0, 0.01, 0), F_WHITE, 0.002, X]]
			for i in 13:
				e.append(["s", 0.012 + 0.018 * sin(i / 12.0 * PI), Vector3(-0.11 + i * 0.021, 0.013, 0), Color(0.12, 0.3, 0.32) if i % 2 else Color(0.18, 0.42, 0.42), 0.016])
			return e
		"d23_straw_boater": return [["c", 0.15, 0.006, Vector3(0, 0.004, 0), Color(0.86, 0.74, 0.46)], ["c", 0.088, 0.075, Vector3(0, 0.044, 0), Color(0.88, 0.76, 0.48), 0.086], ["c", 0.0895, 0.026, Vector3(0, 0.022, 0), Color(0.12, 0.14, 0.32)]]
		"d23_kid_gloves": return [["b", Vector3(0.07, 0.012, 0.1), Vector3(-0.02, 0.006, 0), F_WHITE], ["b", Vector3(0.07, 0.012, 0.1), Vector3(0.025, 0.017, 0.01), Color(0.85, 0.82, 0.74)]] + range(4).map(func(i): return ["c", 0.008, 0.065, Vector3(-0.046 + i * 0.017, 0.008, 0.08), F_WHITE, 0.007, Z]) + range(4).map(func(i): return ["c", 0.008, 0.065, Vector3(0.0 + i * 0.017, 0.019, 0.09), Color(0.85, 0.82, 0.74), 0.007, Z])
		"d23_suspenders": return [["b", Vector3(0.024, 0.004, 0.24), Vector3(-0.03, 0.002, 0), Color(0.4, 0.1, 0.12)], ["b", Vector3(0.024, 0.004, 0.24), Vector3(0.03, 0.002, 0), Color(0.4, 0.1, 0.12)], ["b", Vector3(0.028, 0.008, 0.022), Vector3(-0.03, 0.005, 0.07), F_BRASSY], ["b", Vector3(0.028, 0.008, 0.022), Vector3(0.03, 0.005, 0.07), F_BRASSY], ["b", Vector3(0.05, 0.005, 0.04), Vector3(0, 0.004, -0.11), Color(0.35, 0.2, 0.1)]]
		"d23_shoelaces": return [["b", Vector3(0.05, 0.002, 0.1), Vector3(0, 0.001, 0), F_WHITE], ["c", 0.012, 0.085, Vector3(-0.008, 0.012, 0), F_INKY, 0.012, Z], ["c", 0.012, 0.085, Vector3(0.012, 0.012, 0), F_INKY, 0.012, Z], ["c", 0.0145, 0.02, Vector3(0.002, 0.013, 0), Color(0.75, 0.2, 0.14), 0.0145, Z]]
		"d23_rubber_heels": return [["c", 0.032, 0.016, Vector3(-0.036, 0.008, 0), F_INKY], ["c", 0.032, 0.016, Vector3(0.036, 0.008, 0), F_INKY], ["c", 0.006, 0.018, Vector3(-0.036, 0.009, 0), F_TIN], ["c", 0.006, 0.018, Vector3(0.036, 0.009, 0), F_TIN]]
		"d23_shoehorn": return [["s", 0.024, Vector3(-0.05, 0.006, 0), F_BRASSY, 0.012], ["b", Vector3(0.12, 0.004, 0.022), Vector3(0.01, 0.005, 0), F_BRASSY], ["c", 0.012, 0.004, Vector3(0.075, 0.005, 0), F_BRASSY]]
		"d23_cufflinks": return [["b", Vector3(0.07, 0.016, 0.05), Vector3(0, 0.008, 0), Color(0.14, 0.1, 0.2)], ["c", 0.009, 0.005, Vector3(-0.015, 0.0185, 0), F_BRASSY], ["c", 0.009, 0.005, Vector3(0.015, 0.0185, 0), F_BRASSY], ["s", 0.004, Vector3(-0.015, 0.022, 0), Color(0.6, 0.08, 0.1)], ["s", 0.004, Vector3(0.015, 0.022, 0), Color(0.6, 0.08, 0.1)]]
		"d23_padlock": return [["b", Vector3(0.05, 0.045, 0.02), Vector3(0, 0.0225, 0), F_BRASSY], ["c", 0.004, 0.035, Vector3(-0.016, 0.06, 0), F_TIN], ["c", 0.004, 0.035, Vector3(0.016, 0.06, 0), F_TIN], ["c", 0.0045, 0.036, Vector3(0, 0.078, 0), F_TIN, 0.0045, X], ["b", Vector3(0.006, 0.014, 0.002), Vector3(0, 0.02, 0.0105), F_INKY]]
		"d23_nails": return [["b", Vector3(0.09, 0.05, 0.06), Vector3(0, 0.025, 0), Color(0.62, 0.5, 0.34)]] + range(9).map(func(i): return ["c", 0.0016, 0.05, Vector3(-0.03 + (i % 5) * 0.015, 0.058 + 0.003 * (i % 3), -0.018 + (i % 4) * 0.012), F_TIN, 0.0016, Vector3(0.5 * (i % 3 - 1), 0, 0.6 * (i % 2) - 0.3)])
		"d23_rope": return range(5).map(func(i): return ["t", 0.052, 0.072, Vector3(0.002 * (i % 2), 0.009 + i * 0.012, 0), Color(0.68, 0.55, 0.34)])
		"d23_kerosene_lamp": return [["c", 0.055, 0.045, Vector3(0, 0.0225, 0), Color(0.5, 0.14, 0.1), 0.045], ["c", 0.024, 0.02, Vector3(0, 0.055, 0), F_BRASSY], ["s", 0.036, Vector3(0, 0.1, 0), Color(0.92, 0.82, 0.55), 0.09], ["c", 0.02, 0.07, Vector3(0, 0.165, 0), Color(0.85, 0.86, 0.84), 0.016]]
		"d23_needles": return [["b", Vector3(0.06, 0.002, 0.09), Vector3(0, 0.001, 0), Color(0.2, 0.25, 0.42)]] + range(7).map(func(i): return ["c", 0.0009, 0.05 + 0.003 * i, Vector3(-0.02 + i * 0.0066, 0.003, 0), F_TIN, 0.0009, Z])
		"d23_sewing_kit": return [["b", Vector3(0.14, 0.05, 0.1), Vector3(0, 0.025, 0), Color(0.45, 0.22, 0.24)]] + range(4).map(func(i): return ["c", 0.012, 0.03, Vector3(-0.045 + i * 0.03, 0.065, 0.0), [Color(0.7, 0.1, 0.12), Color(0.12, 0.2, 0.5), F_WHITE, Color(0.8, 0.6, 0.15)][i]])
		"d23_pipe_tobacco": return [["b", Vector3(0.08, 0.1, 0.03), Vector3(0, 0.05, 0), Color(0.55, 0.08, 0.07)], ["b", Vector3(0.05, 0.045, 0.002), Vector3(0, 0.055, 0.016), F_BRASSY], ["b", Vector3(0.081, 0.012, 0.031), Vector3(0, 0.094, 0), F_BRASSY]]
		"d23_corncob_pipe": return [["c", 0.016, 0.045, Vector3(-0.05, 0.026, 0), Color(0.78, 0.6, 0.3), 0.018], ["c", 0.012, 0.004, Vector3(-0.05, 0.05, 0), F_INKY], ["c", 0.004, 0.12, Vector3(0.015, 0.018, 0), F_OAK, 0.003, X], ["c", 0.005, 0.03, Vector3(0.08, 0.018, 0), F_INKY, 0.004, X]]
		"d23_film": return [["b", Vector3(0.06, 0.03, 0.03), Vector3(-0.02, 0.015, 0), Color(0.85, 0.65, 0.1)], ["b", Vector3(0.061, 0.01, 0.031), Vector3(-0.02, 0.015, 0), Color(0.7, 0.1, 0.08)], ["c", 0.012, 0.055, Vector3(0.035, 0.012, 0.01), F_INKY, 0.012, Z]]
		"d23_stamps": return [["b", Vector3(0.1, 0.001, 0.12), Vector3(0, 0.0005, 0), F_WHITE]] + range(12).map(func(i): return ["b", Vector3(0.026, 0.001, 0.024), Vector3(-0.03 + (i % 3) * 0.03, 0.0014, -0.042 + (i / 3) * 0.028), Color(0.62, 0.12, 0.12)])
		"d23_envelopes", "d23_blotter": return range(3).map(func(i): return ["b", Vector3(0.16, 0.003, 0.09), Vector3(0.004 * i, 0.002 + i * 0.0035, 0.004 * i), F_WHITE if id == "d23_envelopes" else Color(0.72, 0.5, 0.48)]) + [["b", Vector3(0.022, 0.001, 0.026), Vector3(0.062, 0.0112, -0.02), Color(0.2, 0.3, 0.6)], ["b", Vector3(0.07, 0.001, 0.003), Vector3(-0.01, 0.0112, 0.014), F_INKY], ["b", Vector3(0.05, 0.001, 0.003), Vector3(-0.02, 0.0112, 0.022), F_INKY]]
		"d23_telegram_form", "d23_policy", "d23_liberty_bond", "d23_gold_certificate":
			var c: Color = {"d23_telegram_form": Color(0.86, 0.78, 0.5), "d23_policy": F_WHITE, "d23_liberty_bond": Color(0.7, 0.78, 0.68), "d23_gold_certificate": Color(0.85, 0.72, 0.4)}[id]
			return [["b", Vector3(0.2, 0.002, 0.13), Vector3(0, 0.001, 0), c], ["b", Vector3(0.17, 0.001, 0.016), Vector3(0, 0.0024, -0.045), Color(0.2, 0.28, 0.22)]] + range(4).map(func(i): return ["b", Vector3(0.15 - 0.02 * (i % 2), 0.001, 0.003), Vector3(-0.005, 0.0024, -0.018 + i * 0.016), F_INKY]) + [["c", 0.013, 0.0015, Vector3(0.075, 0.0024, 0.045), Color(0.65, 0.1, 0.1)]]
		"d23_studio_portrait": return [["b", Vector3(0.13, 0.17, 0.008), Vector3(0, 0.085, 0), Color(0.35, 0.24, 0.16)], ["b", Vector3(0.1, 0.135, 0.002), Vector3(0, 0.087, 0.005), Color(0.72, 0.62, 0.46)], ["c", 0.018, 0.002, Vector3(0, 0.112, 0.0065), Color(0.42, 0.32, 0.22), 0.018, Z], ["b", Vector3(0.055, 0.045, 0.002), Vector3(0, 0.066, 0.0065), Color(0.2, 0.15, 0.11)]]
		"d23_calendar": return [["b", Vector3(0.16, 0.24, 0.006), Vector3(0, 0.12, 0), F_WHITE], ["b", Vector3(0.14, 0.1, 0.002), Vector3(0, 0.175, 0.004), Color(0.35, 0.5, 0.55)]] + range(20).map(func(i): return ["b", Vector3(0.014, 0.01, 0.001), Vector3(-0.056 + (i % 5) * 0.028, 0.105 - (i / 5) * 0.022, 0.0036), F_INKY if i % 5 else Color(0.7, 0.1, 0.1)])
		"sj_tag", "cal_whistle", "lind_float":
			if id == "sj_tag":
				return [["c", 0.018, 0.002, Vector3(0, 0.001, 0), F_TIN], ["c", 0.003, 0.0024, Vector3(0, 0.0012, -0.013), F_INKY], ["t", 0.004, 0.007, Vector3(0, 0.002, -0.021), F_TIN]]
			if id == "cal_whistle":
				return [["c", 0.013, 0.02, Vector3(0, 0.013, 0), F_BRASSY, 0.013, Z], ["b", Vector3(0.035, 0.01, 0.018), Vector3(0.024, 0.021, 0), F_BRASSY], ["t", 0.005, 0.008, Vector3(-0.018, 0.014, 0), F_TIN]]
			return [["s", 0.03, Vector3(0, 0.03, 0), Color(0.75, 0.14, 0.1)], ["c", 0.0305, 0.012, Vector3(0, 0.03, 0), F_WHITE], ["c", 0.003, 0.03, Vector3(0, 0.07, 0), F_OAK]]
		"d23_diary", "d23_almanac", "d23_babbitt", "d23_etiquette":
			var c: Color = {"d23_diary": Color(0.42, 0.12, 0.2), "d23_almanac": Color(0.78, 0.62, 0.25), "d23_babbitt": Color(0.2, 0.32, 0.52), "d23_etiquette": Color(0.3, 0.42, 0.34)}[id]
			var th := 0.014 if id == "d23_almanac" else 0.03
			return [["b", Vector3(0.12, th, 0.17), Vector3(0, th * 0.5 + 0.002, 0), F_WHITE], ["b", Vector3(0.127, 0.003, 0.178), Vector3(0.002, 0.0015, 0), c], ["b", Vector3(0.127, 0.003, 0.178), Vector3(0.002, th + 0.0035, 0), c], ["b", Vector3(0.004, th + 0.005, 0.178), Vector3(-0.062, th * 0.5 + 0.0025, 0), c], ["b", Vector3(0.07, 0.001, 0.02), Vector3(0.004, th + 0.0055, -0.04), F_BRASSY]] + ([["b", Vector3(0.02, 0.012, 0.018), Vector3(0.064, th * 0.5 + 0.004, 0), F_BRASSY]] if id == "d23_diary" else [])
	return []

static func _d23b(root: Node3D, id: String) -> bool:
	var L := _few(id)
	for e: Array in L:
		var c: Color = e[3] if e[0] in ["b"] else (e[2 + 1] if e[0] == "s" else e[4])
		var metal := 0.8 if c in [F_TIN, F_BRASSY] else 0.0
		var m := _mm("few" + c.to_html(), c, 0.35 if metal > 0.0 else 0.75, metal, 0.05)
		match e[0]:
			"b": _mesh(root, _box(e[1]), e[2], m)
			"c": _mesh(root, _cyl(e[1], e[2], e[5] if e.size() > 5 else -1.0, 18), e[3], m, e[6] if e.size() > 6 else Vector3.ZERO)
			"s": _mesh(root, _sph(e[1], e[4] if e.size() > 4 else -1.0), e[2], m)
			"t": _mesh(root, _torus_mesh(e[1], e[2]), e[3], m)
	return not L.is_empty()
