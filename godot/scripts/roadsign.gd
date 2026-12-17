# (build 66: "review all signs and posts, give them more detail, more authenticity, make some signs out of 3d objects,
# all unique and lore appropriate") The roadside signs. Every one of them used to be the same kit: two logs and a
# plank, the words brushed on. Now each is made by whoever put it up:
#   enamel   the Authority's and Meridian Atomics' signs from before: a pressed-steel panel on square steel posts, a
#            rolled border, bolts weeping rust, the lettering printed, shot at since
#   board    a town's welcome: planks of different woods on two posts, a little drip roof on some, the words painted
#   finger   a fingerpost: one post, a board for each place, pointed the way to go; anything said under a distance is
#            a scrap of board nailed on crooked
#   warning  a sheet of tin on one leaning post, the words in red, something dead on top
#   hanging  a board hung on two chains from a post and arm, the way a farm or a market hangs its name
# and on top of most, the thing the place is known for, made in the round: Meridian's atom, a kettle for Kettle Pass, a
# lantern that burns for Lantern Row, Scrapjaw's name welded from scrap, a skull for the Glass Bowl...
class_name RoadSign
extends RefCounted

# the place a sign names (its first line, or a word in it) to how it was made and what stands on it
const PLACES := {
	"CINDER GAP": ["board", "raider_helmet"], "LOOKOUT": ["finger", "skull"], "MERCY FALLS": ["finger", "crows"],
	"KETTLE PASS": ["finger", "kettle"], "LANTERN ROW": ["board", "lantern"], "PRIVATE OBSERVATORY": ["warning", "telescope"],
	"HAVEN 12": ["board", "door12"], "STILLWATER": ["board", "drop"], "NORTHGATE": ["finger", ""],
	"OLD MERIDIAN": ["enamel", "atom"], "AIRFIELD CUT": ["finger", "prop"], "THE GLASS BOWL": ["warning", "glass"],
	"HALCYON": ["enamel", "moon"], "HAVEN 7": ["enamel", "door7"], "SILO 9": ["enamel", "trefoil"],
	"SCRAPJAW": ["board", "welded"], "GREENREACH": ["board", "sprig"], "MERIDIAN SUBSTATION": ["enamel", "bolt"],
	"MERIDIAN STAFF": ["enamel", "atom"], "THE SPIRE": ["hanging", "crown"], "MARKET ROW": ["hanging", "chits"],
	"SOUTH MARKET": ["hanging", "scales"], "GEARHEAD": ["board", "gear"], "TIN CHAPEL": ["board", "cross"],
	"WAYSIDE": ["enamel", "pump"], "HOLLOWAY FARM": ["hanging", "churn"], "RELAY STATION": ["enamel", "dish"],
}
# the enamel's colours: [panel, lettering, border]
const ENAMEL := {
	"OLD MERIDIAN": [Color(0.12, 0.33, 0.2), Color(0.93, 0.93, 0.88), Color(0.93, 0.93, 0.88)],
	"HALCYON": [Color(0.86, 0.88, 0.86), Color(0.12, 0.17, 0.32), Color(0.12, 0.17, 0.32)],
	"HAVEN 7": [Color(0.12, 0.2, 0.42), Color(0.95, 0.8, 0.25), Color(0.95, 0.8, 0.25)],
	"SILO 9": [Color(0.92, 0.74, 0.12), Color(0.06, 0.06, 0.06), Color(0.06, 0.06, 0.06)],
	"MERIDIAN SUBSTATION": [Color(0.9, 0.9, 0.87), Color(0.7, 0.1, 0.08), Color(0.7, 0.1, 0.08)],
	"MERIDIAN STAFF": [Color(0.12, 0.17, 0.32), Color(0.93, 0.9, 0.8), Color(0.75, 0.6, 0.3)],
	"WAYSIDE": [Color(0.75, 0.12, 0.1), Color(0.95, 0.93, 0.86), Color(0.95, 0.93, 0.86)],
	"RELAY STATION": [Color(0.92, 0.74, 0.12), Color(0.06, 0.06, 0.06), Color(0.06, 0.06, 0.06)],
}
static var _m := {}

static func place(text: String) -> String:
	var first := text.split("\n")[0]
	for k in PLACES:
		if first.begins_with(k) or (k.length() > 6 and k in first):
			return k
	return ""

static func build(n: Node3D, d: Dictionary) -> void:
	var text := String(d.get("text", ""))
	var lines := Array(text.split("\n"))
	var pk := place(text)
	var how: Array = PLACES.get(pk, ["finger" if _has_dist(text) else "board", ""]).duplicate()
	# a sign that gives distances is a fingerpost, whoever put it up
	if _has_dist(text) and how[0] == "board":
		how[0] = "finger"
	# a place that's shut has CLOSED on a plank nailed across its sign, not printed on it
	var closed := lines.has("CLOSED")
	if closed:
		lines.remove_at(lines.find("CLOSED"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text + str(d.get("x", 0)))
	var root := Node3D.new()
	root.name = "RoadSign"
	n.add_child(root)
	var top := 0.0
	match String(how[0]):
		"enamel": top = _enamel(root, lines, pk, rng)
		"finger": top = _finger(root, lines, rng)
		"warning": top = _warning(root, lines, rng)
		"hanging": top = _hanging(root, lines, rng)
		_: top = _board(root, lines, rng, pk)
	_emblem(root, String(how[1]), top, rng, lines)
	if closed:
		var fc := float(root.get_meta("face_cy", 1.8))
		var fw := float(root.get_meta("face_w", 2.0))
		var plank := Node3D.new()
		# across the posts under the panel, so the name still reads
		plank.position = Vector3(0, fc - float(root.get_meta("face_h", 1.0)) * 0.5 - 0.22, 0.045)
		plank.rotation.z = 0.1
		root.add_child(plank)
		_box(plank, _mat("plank_dk"), Vector3.ZERO, Vector3(fw * 0.95, 0.24, 0.03))
		for sx: float in [-1.0, 1.0]:
			_cyl(plank, _mat("", Color(0.2, 0.18, 0.16), 0.6, 0.6), Vector3(sx * fw * 0.4, 0, 0.016), 0.01, 0.006, Basis(Vector3.RIGHT, PI * 0.5), 5)
		_words(plank, ["CLOSED"], fw * 0.6, 0.2, 0.0, 0.016, [Signs.font("marker")], Color(0.92, 0.88, 0.78), 0.02, rng, [0.0])
	for c in root.get_children():
		if c is GeometryInstance3D and not (c is Label3D):
			(c as GeometryInstance3D).visibility_range_end = 140.0

static func _has_dist(t: String) -> bool:
	return RegEx.create_from_string("\\d+ +K?M\\b").search(t) != null

# ---------------------------------------------------------------- pieces
static func _mat(k: String, c := Color.WHITE, metal := 0.0, rough := 0.8, emit := 0.0) -> Material:
	if k != "":
		return Frontier._mat(k)
	var key := "%s|%.2f|%.2f|%.2f" % [c.to_html(), metal, rough, emit]
	if not _m.has(key):
		var s := StandardMaterial3D.new()
		s.albedo_color = c
		s.metallic = metal
		s.roughness = rough
		if emit > 0.0:
			s.emission_enabled = true
			s.emission = c
			s.emission_energy_multiplier = emit
		_m[key] = s
	return _m[key]

static func _put(root: Node3D, mesh: Mesh, m: Material, at: Vector3, b := Basis()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.transform = Transform3D(b, at)
	root.add_child(mi)
	return mi

static func _box(root: Node3D, m: Material, at: Vector3, size: Vector3, b := Basis()) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _put(root, bm, m, at, b)

static func _cyl(root: Node3D, m: Material, at: Vector3, r: float, h: float, b := Basis(), seg := 10, r_top := -1.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	return _put(root, cm, m, at, b)

static func _ball(root: Node3D, m: Material, at: Vector3, r: float, squash := Vector3.ONE) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	return _put(root, sm, m, at, Basis.from_scale(squash))

static func _ring(root: Node3D, m: Material, at: Vector3, r: float, t: float, b := Basis()) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = r - t
	tm.outer_radius = r + t
	tm.rings = 20
	tm.ring_segments = 6
	return _put(root, tm, m, at, b)

static func _chain(root: Node3D, a: Vector3, b: Vector3) -> void:
	# a chain: links turned alternately, link to link from a to b
	var d := b - a
	var n := maxi(2, int(d.length() / 0.055))
	var dir := d.normalized()
	var side := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
	for i in n:
		var p := a + d * ((i + 0.5) / n)
		var y := dir
		var x := side.rotated(dir, PI * 0.5 * (i % 2))
		_ring(root, _mat("", Color(0.22, 0.2, 0.18), 0.7, 0.5), p, 0.02, 0.006, Basis(x, y, x.cross(y)).orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, 1, 1.6)))

# words on a face, both sides, each line sized to fit the board; the first line largest. Sized by each font's own
# line height (the rough script stands half again as tall as the marker, the old guess let lines run into each other)
static func _words(root: Node3D, lines: Array, w: float, h: float, cy: float, face: float, fonts: Array, ink: Color, wobble: float, rng: RandomNumberGenerator, sides := [0.0, PI], first_k := 1.35) -> void:
	var hs: Array = []
	var total := 0.0
	var share := h / maxf(1.0, lines.size() + (first_k - 1.0 if lines.size() > 1 else 0.0))
	for i in lines.size():
		var f: Font = _f(fonts[mini(i, fonts.size() - 1)])
		var want := share * (first_k if i == 0 and lines.size() > 1 else 1.0)
		var lh := minf(want, _line_h_for(String(lines[i]), f, w))
		hs.append(lh)
		total += lh
	var k := minf(1.0, h / maxf(0.01, total))
	for side in sides:
		var y := cy + total * k * 0.5
		for i in lines.size():
			var f: Font = _f(fonts[mini(i, fonts.size() - 1)])
			var lh: float = hs[i] * k
			var lb := Label3D.new()
			lb.text = String(lines[i])
			lb.font = f
			lb.font_size = 64
			lb.pixel_size = lh / maxf(1.0, f.get_height(64))
			lb.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			lb.modulate = ink
			lb.outline_size = 0
			lb.shaded = true
			lb.double_sided = false
			lb.visibility_range_end = 50.0
			lb.rotation.y = side
			lb.rotation.z = rng.randf_range(-wobble, wobble)
			lb.position = Basis(Vector3.UP, side) * Vector3(rng.randf_range(-wobble, wobble) * 0.5, y, face)
			root.add_child(lb)
			y -= lh

static func _f(f) -> Font:
	return f if f != null else ThemeDB.fallback_font

# the tallest line box at which t in f fits w metres
static func _line_h_for(t: String, f: Font, w: float) -> float:
	var px := maxf(1.0, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	return w * f.get_height(64) / px

# how wide the longest line runs with lines lh metres high
static func _width(lines: Array, f: Font, lh: float) -> float:
	f = _f(f)
	var w := 0.0
	for l in lines:
		w = maxf(w, f.get_string_size(String(l), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * lh / maxf(1.0, f.get_height(64)))
	return w

# ---------------------------------------------------------------- the kinds
static func _enamel(root: Node3D, lines: Array, pk: String, rng: RandomNumberGenerator) -> float:
	var pal: Array = ENAMEL.get(pk, [Color(0.9, 0.9, 0.87), Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1)])
	var f: Font = Signs.font("stencil") if pk in ["SILO 9", "RELAY STATION", "HAVEN 7"] else ThemeDB.fallback_font
	var w := clampf(_width(lines, f, 0.28) + 0.4, 1.8, 3.0)
	var h := 0.42 + lines.size() * 0.3
	var cy := 1.55 + h * 0.5
	var steel := _mat("", Color(0.42, 0.43, 0.44), 0.6, 0.55)
	for sx: float in [-1.0, 1.0]:
		# square-section steel posts, punched with holes all the way up, set in the ground
		_box(root, steel, Vector3(sx * w * 0.36, (cy + h * 0.5 - 0.05 - 0.8) * 0.5, -0.05), Vector3(0.07, cy + h * 0.5 - 0.05 + 0.8, 0.07))
		for i in 8:
			_box(root, _mat("", Color(0.05, 0.05, 0.05)), Vector3(sx * w * 0.36, 0.25 + i * 0.25, -0.05), Vector3(0.072, 0.025, 0.025))
	# the panel, its rolled border a little proud, both faces printed
	_box(root, _mat("", pal[0], 0.15, 0.35), Vector3(0, cy, 0), Vector3(w, h, 0.025))
	for side: float in [1.0, -1.0]:
		var bz := side * 0.0145
		var bm := _mat("", pal[2], 0.15, 0.35)
		_box(root, bm, Vector3(0, cy + h * 0.5 - 0.06, bz), Vector3(w - 0.08, 0.025, 0.004))
		_box(root, bm, Vector3(0, cy - h * 0.5 + 0.06, bz), Vector3(w - 0.08, 0.025, 0.004))
		_box(root, bm, Vector3(-w * 0.5 + 0.06, cy, bz), Vector3(0.025, h - 0.1, 0.004))
		_box(root, bm, Vector3(w * 0.5 - 0.06, cy, bz), Vector3(0.025, h - 0.1, 0.004))
	if pk in ["SILO 9", "RELAY STATION"]:
		# a band of hazard stripes along the foot
		for i in int(w / 0.16):
			_box(root, _mat("", Color(0.06, 0.06, 0.06)), Vector3(-w * 0.5 + 0.12 + i * 0.16, cy - h * 0.5 - 0.1, 0.0), Vector3(0.07, 0.2, 0.026), Basis(Vector3.BACK, 0.6))
		_box(root, _mat("", pal[0], 0.15, 0.35), Vector3(0, cy - h * 0.5 - 0.1, -0.002), Vector3(w, 0.2, 0.024))
	# bolts, and the rust that's wept from them down the enamel; and the bullet holes, chipped round, a few on each
	var rust := _mat("", Color(0.42, 0.2, 0.08), 0.0, 0.95)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var bp := Vector3(sx * w * 0.36, cy + sy * (h * 0.5 - 0.13), 0.0)
			for side: float in [1.0, -1.0]:
				_cyl(root, steel, bp + Vector3(0, 0, side * 0.016), 0.018, 0.01, Basis(Vector3.RIGHT, PI * 0.5), 6)
			var run := rng.randf_range(0.08, 0.3)
			_box(root, rust, bp + Vector3(rng.randf_range(-0.01, 0.01), -run * 0.5 - 0.02, 0.0135), Vector3(0.018, run, 0.002))
	for i in rng.randi_range(2, 7):
		var hp := Vector3(rng.randf_range(-w * 0.45, w * 0.45), cy + rng.randf_range(-h * 0.42, h * 0.42), 0)
		var chip := _mat("", Color(0.2, 0.18, 0.17), 0.3, 0.9)
		for side: float in [1.0, -1.0]:
			_cyl(root, chip, hp + Vector3(0, 0, side * 0.0135), 0.03, 0.002, Basis(Vector3.RIGHT, PI * 0.5), 8)
			_cyl(root, _mat("", Color(0.02, 0.02, 0.02)), hp + Vector3(0, 0, side * 0.014), 0.011, 0.002, Basis(Vector3.RIGHT, PI * 0.5), 6)
	_words(root, lines, w - 0.25, h - 0.16, cy, 0.0145, [f], pal[1], 0.004, rng)
	root.set_meta("face_cy", cy)
	root.set_meta("face_w", w)
	root.set_meta("face_h", h)
	return cy + h * 0.5

static func _board(root: Node3D, lines: Array, rng: RandomNumberGenerator, pk: String) -> float:
	var f0 := Signs.font("marker")
	var f1 := Signs.font("salt")
	var w := clampf(_width(lines, f1, 0.26) + 0.35, 1.9, 3.0)
	var h := 0.36 + lines.size() * 0.27
	var cy := 1.45 + h * 0.5
	var woods := ["plank", "plank_dk", "plank_v"]
	# posts: whole poles, the bark on, a little out of true, sunk well in
	for sx: float in [-1.0, 1.0]:
		var lean := rng.randf_range(-0.04, 0.04)
		_cyl(root, _mat("log"), Vector3(sx * (w * 0.5 - 0.15), (cy + h * 0.5 + 0.25 - 0.8) * 0.5, -0.09), 0.065, cy + h * 0.5 + 0.25 + 0.8, Basis(Vector3.BACK, lean), 7, 0.055)
	# the boards, one under another with a gap of daylight, ends sawn ragged, nailed to the posts
	var nb := maxi(2, lines.size())
	var ph := h / nb
	for i in nb:
		var y := cy + h * 0.5 - ph * (i + 0.5)
		var ext := rng.randf_range(-0.05, 0.12)
		_box(root, _mat(woods[rng.randi() % 3]), Vector3(rng.randf_range(-0.04, 0.04), y, 0.0), Vector3(w + ext, ph - 0.025, 0.035), Basis(Vector3.BACK, rng.randf_range(-0.015, 0.015)))
		for sx: float in [-1.0, 1.0]:
			for side: float in [1.0, -1.0]:
				_cyl(root, _mat("", Color(0.2, 0.18, 0.16), 0.6, 0.6), Vector3(sx * (w * 0.5 - 0.15), y, side * 0.02), 0.008, 0.006, Basis(Vector3.RIGHT, PI * 0.5), 5)
	# most towns put a little roof over their name so the paint lasts
	var roofed := pk != "SCRAPJAW" and rng.randf() < 0.7
	var top := cy + h * 0.5
	if roofed:
		for s in [-1.0, 1.0]:
			_box(root, _mat("tin" if rng.randf() < 0.5 else "plank_dk"), Vector3(0, top + 0.16, s * 0.12), Vector3(w + 0.3, 0.03, 0.34), Basis(Vector3.RIGHT, s * 0.55))
		top += 0.3
	var paint: Color = [Color(0.92, 0.88, 0.78), Color(0.95, 0.78, 0.3), Color(0.9, 0.9, 0.86)][rng.randi() % 3]
	if pk == "GREENREACH":
		paint = Color(0.45, 0.72, 0.3)
	_words(root, lines, w - 0.3, h - 0.08, cy, 0.019, [f0, f1], paint, 0.03, rng)
	root.set_meta("face_cy", cy)
	root.set_meta("face_w", w)
	root.set_meta("face_h", h)
	root.set_meta("post_x", w * 0.5 - 0.15)
	if rng.randf() < 0.3:
		Signs.splatter(root, Vector3(rng.randf_range(-0.6, 0.6), cy + rng.randf_range(-0.2, 0.2), 0.0185), rng.randf_range(0.45, 0.8), rng)
	return top

static func _finger(root: Node3D, lines: Array, rng: RandomNumberGenerator) -> float:
	# one stout post; a pointed board for each place, the way to it; what isn't a place is nailed on crooked below
	var f := Signs.font("type")
	var dist := RegEx.create_from_string("\\d+ +K?M\\b")
	var places: Array = []
	var notes: Array = []
	for i in lines.size():
		if dist.search(String(lines[i])) != null or (i == 0 and lines.size() > 1 and dist.search(String(lines[1])) != null):
			places.append(String(lines[i]))
		else:
			notes.append(String(lines[i]))
	var top := 1.6 + places.size() * 0.42 + 0.2
	_cyl(root, _mat("log"), Vector3(0, (top - 0.8) * 0.5, 0), 0.08, top + 0.8, Basis(), 8, 0.07)
	_cyl(root, _mat("plank_dk"), Vector3(0, top + 0.04, 0), 0.1, 0.08, Basis(), 8, 0.02)
	for i in places.size():
		var t: String = places[i]
		var y := top - 0.3 - i * 0.42
		var dir := 1.0 if (i % 2 == 0) == (rng.randf() < 0.5) else -1.0
		if "WEST" in t:
			dir = -1.0
		var bw := clampf(_width([t], f, 0.24) + 0.35, 1.1, 2.6)
		var yaw := rng.randf_range(-0.5, 0.5) if i > 0 else 0.0
		var arm := Node3D.new()
		arm.rotation.y = yaw
		root.add_child(arm)
		var cx := dir * (bw * 0.5 + 0.02)
		_box(arm, _mat(["plank", "plank_v", "plank_dk"][i % 3]), Vector3(cx, y, 0.1), Vector3(bw, 0.34, 0.035))
		# the point: a square turned on its corner, half of it hidden in the board
		_box(arm, _mat(["plank", "plank_v", "plank_dk"][i % 3]), Vector3(cx + dir * bw * 0.5, y, 0.1), Vector3(0.24, 0.24, 0.034), Basis(Vector3.BACK, PI * 0.25))
		var face := Node3D.new()
		face.position = Vector3(cx, 0, 0.1)
		arm.add_child(face)
		_words(face, [t], bw - 0.3, 0.28, y, 0.0195, [f], Color(0.93, 0.89, 0.78), 0.0, rng)
		for k in 2:
			_cyl(arm, _mat("", Color(0.2, 0.18, 0.16), 0.6, 0.6), Vector3(dir * 0.06, y + (k - 0.5) * 0.12, 0.12), 0.009, 0.006, Basis(Vector3.RIGHT, PI * 0.5), 5)
	var ny := top - 0.3 - places.size() * 0.42 - 0.05
	for t: String in notes:
		var bw := clampf(_width([t], Signs.font("marker"), 0.26) + 0.25, 0.6, 1.8)
		var tilt := rng.randf_range(-0.22, 0.22)
		_box(root, _mat("tin" if rng.randf() < 0.5 else "plank_dk"), Vector3(0, ny, 0.1), Vector3(bw, 0.34, 0.02), Basis(Vector3.BACK, tilt))
		var nl := Node3D.new()
		nl.rotation.z = tilt
		nl.position = Vector3(0, ny, 0.1)
		root.add_child(nl)
		_words(nl, [t], bw - 0.15, 0.28, 0.0, 0.012, [Signs.font("marker")], Color(0.72, 0.1, 0.08), 0.04, rng)
		ny -= 0.42
	return top + 0.08

static func _warning(root: Node3D, lines: Array, rng: RandomNumberGenerator) -> float:
	# a sheet of tin (or a car's bonnet) on one post driven in at a lean, the words slapped on in red
	var f := Signs.font("marker")
	var w := clampf(_width(lines, f, 0.3) + 0.3, 1.4, 2.6)
	var h := 0.3 + lines.size() * 0.3
	var lean := rng.randf_range(0.05, 0.12) * (1.0 if rng.randf() < 0.5 else -1.0)
	var root2 := Node3D.new()
	root2.rotation.z = lean
	root.add_child(root2)
	var cy := 1.5 + h * 0.5
	_cyl(root2, _mat("log"), Vector3(0, (cy + h * 0.5 + 0.55 - 0.8) * 0.5, -0.06), 0.06, cy + h * 0.5 + 0.55 + 0.8, Basis(), 6, 0.04)
	_box(root2, _mat(["tin", "tin_red", "rust"][rng.randi() % 3]), Vector3(0, cy, 0), Vector3(w, h, 0.02), Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)))
	# its edges bent and torn
	_box(root2, _mat("rust"), Vector3(-w * 0.5 + 0.06, cy - h * 0.5 + 0.06, 0.02), Vector3(0.18, 0.14, 0.02), Basis(Vector3.BACK, 0.7) * Basis(Vector3.UP, 0.5))
	_words(root2, lines, w - 0.2, h - 0.06, cy, 0.0125, [f], Color(0.72, 0.08, 0.06), 0.05, rng)
	return cy + h * 0.5 + 0.55

static func _hanging(root: Node3D, lines: Array, rng: RandomNumberGenerator) -> float:
	# a post and an arm; the board hangs from it on two chains, clear of the post
	var f0 := Signs.font("marker")
	var f1 := Signs.font("salt")
	var w := clampf(_width(lines, f1, 0.24) + 0.3, 1.5, 2.4)
	var h := 0.3 + lines.size() * 0.26
	var arm_y := 3.1
	var px := -w * 0.5 - 0.3
	_box(root, _mat("plank_dk"), Vector3(px, (arm_y + 0.15 - 0.8) * 0.5, 0), Vector3(0.14, arm_y + 0.15 + 0.8, 0.14))
	_box(root, _mat("plank_dk"), Vector3(px + (w + 0.6) * 0.5 + 0.05, arm_y, 0), Vector3(w + 0.7, 0.12, 0.12))
	# a brace from the post up under the arm
	_box(root, _mat("plank"), Vector3(px + 0.3, arm_y - 0.32, 0), Vector3(0.08, 0.85, 0.08), Basis(Vector3.BACK, -PI * 0.25))
	var cy := arm_y - 0.45 - h * 0.5
	for sx: float in [-1.0, 1.0]:
		_chain(root, Vector3(sx * w * 0.38, arm_y - 0.06, 0), Vector3(sx * w * 0.38, cy + h * 0.5, 0))
	_box(root, _mat(["plank", "plank_v"][rng.randi() % 2]), Vector3(0, cy, 0), Vector3(w, h, 0.045))
	# a painted border round the face
	var trim := _mat("", Color(0.55, 0.12, 0.1) if rng.randf() < 0.5 else Color(0.15, 0.3, 0.2), 0.0, 0.85)
	for side: float in [1.0, -1.0]:
		_box(root, trim, Vector3(0, cy + h * 0.5 - 0.04, side * 0.024), Vector3(w - 0.04, 0.04, 0.004))
		_box(root, trim, Vector3(0, cy - h * 0.5 + 0.04, side * 0.024), Vector3(w - 0.04, 0.04, 0.004))
	_words(root, lines, w - 0.25, h - 0.12, cy, 0.0245, [f0, f1], Color(0.93, 0.88, 0.75), 0.015, rng)
	root.set_meta("hang_bottom", cy - h * 0.5)
	root.set_meta("face_cy", cy)
	root.set_meta("face_w", w)
	root.set_meta("face_h", h)
	root.set_meta("hang_w", w)
	return arm_y + 0.06

# ---------------------------------------------------------------- what stands on it
static func _emblem(root: Node3D, k: String, top: float, rng: RandomNumberGenerator, lines: Array) -> void:
	var brass := _mat("", Color(0.7, 0.55, 0.25), 0.8, 0.35)
	var bone := _mat("", Color(0.84, 0.8, 0.7), 0.0, 0.7)
	var iron := _mat("", Color(0.2, 0.2, 0.21), 0.7, 0.5)
	match k:
		"atom":
			# Meridian Atomics' mark: three orbits round a nucleus, cast in brass, on a stalk
			_cyl(root, iron, Vector3(0, top + 0.12, 0), 0.02, 0.24)
			var c := Vector3(0, top + 0.5, 0)
			_ball(root, _mat("", Color(0.75, 0.15, 0.1), 0.3, 0.4), c, 0.06)
			for i in 3:
				_ring(root, brass, c, 0.26, 0.014, Basis(Vector3.BACK, i * PI / 3.0) * Basis.from_scale(Vector3(1, 1, 0.42)) * Basis(Vector3.RIGHT, PI * 0.5))
		"moon":
			# the Institute's: a sleeping crescent, a star by it
			_cyl(root, iron, Vector3(0, top + 0.12, 0), 0.02, 0.24)
			var c2 := Vector3(0, top + 0.5, 0)
			var moon := _mat("", Color(0.86, 0.84, 0.7), 0.4, 0.3)
			for i in 9:
				var a := -2.2 + i * 0.55
				_ball(root, moon, c2 + Vector3(cos(a) * 0.2, sin(a) * 0.2, 0), 0.07 - absf(a) * 0.022)
			_ball(root, _mat("", Color(0.95, 0.9, 0.6), 0.0, 0.4, 0.6), c2 + Vector3(0.18, 0.12, 0), 0.03)
		"door7", "door12":
			# a Haven's door in steel: the cog's teeth round a disc, its number raised on it
			var c3 := Vector3(0, top + 0.42, 0)
			_cyl(root, iron, Vector3(0, top + 0.1, 0), 0.03, 0.2)
			var disc := _mat("", Color(0.45, 0.47, 0.5), 0.75, 0.45)
			_cyl(root, disc, c3, 0.3, 0.06, Basis(Vector3.RIGHT, PI * 0.5), 20)
			for i in 12:
				var a := i * TAU / 12.0
				_box(root, disc, c3 + Vector3(cos(a), sin(a), 0) * 0.33, Vector3(0.08, 0.08, 0.06), Basis(Vector3.BACK, a))
			_text3d(root, "7" if k == "door7" else "12", c3 + Vector3(0, 0, 0.035), 0.26, _mat("", Color(0.95, 0.8, 0.25), 0.5, 0.4), Signs.font("stencil"), 0.03)
			_text3d(root, "7" if k == "door7" else "12", c3 + Vector3(0, 0, -0.035), 0.26, _mat("", Color(0.95, 0.8, 0.25), 0.5, 0.4), Signs.font("stencil"), 0.03, PI)
		"trefoil":
			# the radiation mark, in the round: three blades round a hub, black on a yellow disc
			var c4 := Vector3(0, top + 0.42, 0)
			_cyl(root, iron, Vector3(0, top + 0.1, 0), 0.03, 0.2)
			_cyl(root, _mat("", Color(0.92, 0.74, 0.12), 0.1, 0.4), c4, 0.32, 0.03, Basis(Vector3.RIGHT, PI * 0.5), 24)
			var blk := _mat("", Color(0.05, 0.05, 0.05))
			for side: float in [1.0, -1.0]:
				_cyl(root, blk, c4 + Vector3(0, 0, side * 0.02), 0.06, 0.012, Basis(Vector3.RIGHT, PI * 0.5), 12)
				for i in 3:
					var a2 := PI * 0.5 + i * TAU / 3.0
					for j in 3:
						var aa := a2 + (j - 1) * 0.32
						_box(root, blk, c4 + Vector3(cos(aa), sin(aa), 0) * 0.18 + Vector3(0, 0, side * 0.02), Vector3(0.15, 0.09, 0.012), Basis(Vector3.BACK, aa))
		"bolt":
			# a lightning bolt cut from sheet, red, on a stalk
			var c5 := Vector3(0, top + 0.45, 0)
			_cyl(root, iron, Vector3(0, top + 0.1, 0), 0.02, 0.2)
			var red := _mat("", Color(0.75, 0.1, 0.08), 0.3, 0.4)
			_box(root, red, c5 + Vector3(0.04, 0.12, 0), Vector3(0.07, 0.3, 0.03), Basis(Vector3.BACK, -0.45))
			_box(root, red, c5 + Vector3(0, 0.0, 0), Vector3(0.2, 0.06, 0.03), Basis(Vector3.BACK, 0.15))
			_box(root, red, c5 + Vector3(-0.04, -0.13, 0), Vector3(0.06, 0.3, 0.03), Basis(Vector3.BACK, -0.45))
		"pump":
			# a fuel pump's globe, cracked, on the post top; and CLOSED nailed across the sign
			var c6 := Vector3(0, top + 0.3, 0)
			_cyl(root, _mat("", Color(0.75, 0.12, 0.1), 0.2, 0.5), c6 - Vector3(0, 0.15, 0), 0.1, 0.12)
			_ball(root, _mat("", Color(0.95, 0.92, 0.85), 0.0, 0.3, 0.4), c6 + Vector3(0, 0.08, 0), 0.2, Vector3(1, 0.85, 0.55))
			_text3d(root, "9", c6 + Vector3(0, 0.05, 0.12), 0.2, _mat("", Color(0.75, 0.12, 0.1)), Signs.font("marker"), 0.02)
		"dish":
			# a relay's dish on the post top, aimed at the sky
			var c7 := Vector3(0, top + 0.3, 0)
			_cyl(root, iron, Vector3(0, top + 0.12, 0), 0.025, 0.25)
			var dm := _mat("", Color(0.75, 0.76, 0.74), 0.5, 0.4)
			_cyl(root, dm, c7, 0.03, 0.12, Basis(Vector3.RIGHT, -0.6), 12, 0.32)
			_cyl(root, iron, c7 + Basis(Vector3.RIGHT, -0.6) * Vector3(0, 0.25, 0), 0.008, 0.3, Basis(Vector3.RIGHT, -0.6))
		"skull":
			_skull(root, Vector3(0, top + 0.35, 0), bone, rng, true)
		"crows":
			# Mercy Falls: crows on the post top, black, one with its head turned at you
			for i in 2:
				var cp := Vector3((i - 0.5) * 0.1, top + 0.06, (i - 0.5) * 0.06)
				var crow := _mat("", Color(0.05, 0.05, 0.06), 0.1, 0.5)
				_ball(root, crow, cp + Vector3(0, 0.08, 0), 0.07, Vector3(0.7, 0.9, 1.4))
				_ball(root, crow, cp + Vector3(0, 0.17, 0.07), 0.04)
				_cyl(root, _mat("", Color(0.3, 0.28, 0.2)), cp + Vector3(0, 0.17, 0.11), 0.012, 0.05, Basis(Vector3.RIGHT, PI * 0.5), 5, 0.0)
				_box(root, crow, cp + Vector3(0, 0.06, -0.12), Vector3(0.08, 0.02, 0.1), Basis(Vector3.RIGHT, -0.4))
		"kettle":
			# a copper kettle hung off the post on a wire, dented
			var kp := Vector3(0.12, top - 0.1, 0.2)
			_cyl(root, iron, Vector3(0.06, top - 0.04, 0.1), 0.006, 0.22, Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.6))
			var cu := _mat("", Color(0.6, 0.32, 0.18), 0.75, 0.4)
			_ball(root, cu, kp + Vector3(0, -0.22, 0), 0.13, Vector3(1, 0.85, 1))
			_cyl(root, cu, kp + Vector3(0, -0.13, 0), 0.07, 0.05)
			_cyl(root, cu, kp + Vector3(0.12, -0.22, 0), 0.02, 0.16, Basis(Vector3.BACK, -0.9), 6, 0.01)
			_ring(root, iron, kp + Vector3(0, -0.04, 0), 0.07, 0.008, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.2))
		"lantern":
			# a lantern on a bracket off the post, burning, every night since the Row got its name
			var lp := Vector3(float(root.get_meta("post_x", 0.0)), top - 0.1, 0.32)
			_box(root, iron, lp + Vector3(0, 0.25, -0.12), Vector3(0.03, 0.03, 0.3))
			_ring(root, iron, lp + Vector3(0, 0.22, 0), 0.04, 0.006)
			_cyl(root, iron, lp + Vector3(0, 0.1, 0), 0.07, 0.03, Basis(), 8, 0.02)
			_cyl(root, _mat("", Color(1.0, 0.75, 0.35), 0.0, 0.2, 2.5), lp + Vector3(0, -0.05, 0), 0.055, 0.15, Basis(), 8)
			_cyl(root, iron, lp + Vector3(0, -0.15, 0), 0.07, 0.02, Basis(), 8)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.72, 0.4)
			l.light_energy = 1.2
			l.omni_range = 5.0
			l.distance_fade_enabled = true
			l.distance_fade_begin = 40.0
			l.distance_fade_length = 10.0
			l.position = lp
			root.add_child(l)
		"telescope":
			# a telescope on a tripod of pipe, still aimed at where it came from
			var tp := Vector3(0, top + 0.25, 0)
			for i in 3:
				var a3 := i * TAU / 3.0
				_cyl(root, iron, tp + Vector3(cos(a3) * 0.1, -0.15, sin(a3) * 0.1), 0.012, 0.32, Basis(Vector3(sin(a3), 0, -cos(a3)), 0.35), 5)
			_cyl(root, brass, tp + Vector3(0, 0.02, 0), 0.055, 0.55, Basis(Vector3.RIGHT, -1.0), 12, 0.045)
			_cyl(root, _mat("", Color(0.3, 0.5, 0.6), 0.2, 0.1), tp + Basis(Vector3.RIGHT, -1.0) * Vector3(0, 0.55, 0), 0.046, 0.005, Basis(Vector3.RIGHT, -1.0), 12)
		"glass":
			# the Bowl's: a skull of fused green glass, and shards of it stuck round the foot of the post
			_skull(root, Vector3(0, top + 0.3, 0), _mat("", Color(0.4, 0.7, 0.45), 0.4, 0.08, 0.15), rng, false)
			for i in 9:
				var a4 := rng.randf() * TAU
				var gp := Vector3(cos(a4), 0, sin(a4)) * rng.randf_range(0.3, 0.7)
				_cyl(root, _mat("glass_green"), gp + Vector3(0, -0.1, 0), 0.05, rng.randf_range(0.2, 0.45), Basis(Vector3(sin(a4), 0, -cos(a4)), rng.randf_range(-0.3, 0.3)), 4, 0.0)
		"prop":
			# a propeller off something that flew, three blades on the post top
			var pc := Vector3(0, top + 0.05, 0.05)
			var wood := _mat("plank_dk")
			_cyl(root, iron, pc, 0.06, 0.12, Basis(Vector3.RIGHT, PI * 0.5), 8)
			for i in 3:
				var a5 := 0.3 + i * TAU / 3.0
				_box(root, wood, pc + Vector3(cos(a5), sin(a5), 0) * 0.32 + Vector3(0, 0, 0.02), Vector3(0.6, 0.08, 0.02), Basis(Vector3.BACK, a5) * Basis(Vector3.RIGHT, 0.3))
		"raider_helmet":
			# a raider's helmet on a spike, the spikes still on it: what happened to the last ones
			var hp := Vector3(0.6, top + 0.05, 0)
			_cyl(root, iron, hp + Vector3(0, -0.1, 0), 0.012, 0.5, Basis(), 5, 0.0)
			var hm := _mat("", Color(0.22, 0.2, 0.18), 0.6, 0.6)
			_ball(root, hm, hp + Vector3(0, 0.1, 0), 0.16, Vector3(1, 0.85, 1.1))
			_box(root, _mat("", Color(0.05, 0.05, 0.05)), hp + Vector3(0, 0.08, 0.16), Vector3(0.2, 0.04, 0.03))
			for i in 4:
				_cyl(root, _mat("rust"), hp + Vector3((i - 1.5) * 0.08, 0.2, 0), 0.02, 0.15, Basis(Vector3.BACK, (i - 1.5) * 0.3), 5, 0.0)
			_skull(root, hp + Vector3(0, -0.02, 0), bone, rng, false, 0.75)
		"drop":
			# a drop of water in blue-glazed tin
			var dp := Vector3(0, top + 0.3, 0)
			var blue := _mat("", Color(0.25, 0.5, 0.75), 0.4, 0.15)
			_ball(root, blue, dp, 0.15, Vector3(1, 1, 0.5))
			_cyl(root, blue, dp + Vector3(0, 0.1, 0), 0.13, 0.22, Basis(Vector3.FORWARD, 0.0) * Basis.from_scale(Vector3(1, 1, 0.5)), 12, 0.0)
		"welded":
			# the name again over the board, each letter cut from scrap and welded to a rebar rail
			var t: String = lines[0]
			var rail := Vector3(0, top + 0.05, 0)
			_box(root, _mat("rust"), rail, Vector3(t.length() * 0.24 + 0.2, 0.04, 0.04))
			var mats := [_mat("rust"), _mat("tin"), _mat("tin_red"), _mat("tin_teal"), _mat("metal")]
			for i in t.length():
				var lt := Vector3((i - (t.length() - 1) * 0.5) * 0.24, top + 0.25 + rng.randf_range(-0.02, 0.03), 0)
				_text3d(root, t[i], lt, 0.34, mats[rng.randi() % mats.size()], Signs.font("stencil"), 0.04, 0.0, rng.randf_range(-0.12, 0.12))
			_cyl(root, _mat("metal"), Vector3(-1.4, top - 0.4, 0.03), 0.18, 0.03, Basis(Vector3.RIGHT, PI * 0.5), 16)
		"sprig":
			# Greenreach's: a sheaf of grain bound with twine, and a seedling in a can on the post top
			var sp := Vector3(0, top + 0.02, 0)
			var straw := _mat("straw")
			for i in 7:
				var a6 := (i - 3) * 0.12
				_cyl(root, straw, sp, 0.01, 0.55, Basis(Vector3.BACK, a6), 4, 0.007)
				_ball(root, _mat("", Color(0.75, 0.62, 0.3), 0.0, 0.8), sp + Basis(Vector3.BACK, a6) * Vector3(0, 0.6, 0), 0.03, Vector3(0.6, 1.6, 0.6))
			_ring(root, _mat("", Color(0.55, 0.45, 0.3)), sp + Vector3(0, 0.18, 0), 0.04, 0.008)
		"gear":
			# a cog the size of a wheel, a spanner across it
			var gc := Vector3(0, top + 0.45, 0)
			_cyl(root, iron, Vector3(0, top + 0.1, 0), 0.03, 0.2)
			_cyl(root, _mat("metal"), gc, 0.28, 0.06, Basis(Vector3.RIGHT, PI * 0.5), 16)
			for i in 10:
				var a7 := i * TAU / 10.0
				_box(root, _mat("metal"), gc + Vector3(cos(a7), sin(a7), 0) * 0.31, Vector3(0.09, 0.08, 0.06), Basis(Vector3.BACK, a7))
			_cyl(root, _mat("", Color(0.08, 0.08, 0.08)), gc, 0.08, 0.07, Basis(Vector3.RIGHT, PI * 0.5), 10)
			_box(root, _mat("", Color(0.75, 0.12, 0.1), 0.5, 0.4), gc + Vector3(0, 0, 0.05), Vector3(0.7, 0.06, 0.02), Basis(Vector3.BACK, 0.7))
		"cross":
			# two lengths of pipe lashed into a cross, a tin bell under the arm
			var cc := Vector3(0, top, 0)
			var pipe := _mat("", Color(0.45, 0.42, 0.38), 0.7, 0.5)
			_cyl(root, pipe, cc, 0.03, 0.75)
			_cyl(root, pipe, cc + Vector3(-0.25, 0.5, 0), 0.03, 0.5, Basis(Vector3.BACK, PI * 0.5))
			_cyl(root, _mat("tin"), cc + Vector3(0.18, 0.3, 0), 0.07, 0.12, Basis(), 8, 0.03)
			_cyl(root, iron, cc + Vector3(0.18, 0.42, 0), 0.004, 0.08)
		"crown":
			# the Duchess's crown in gilt tin over her sign
			var cr := Vector3(0, top + 0.12, 0)
			var gold := _mat("", Color(0.85, 0.66, 0.2), 0.85, 0.3)
			_cyl(root, gold, cr, 0.2, 0.12, Basis(), 14)
			for i in 7:
				var a8 := i * TAU / 7.0
				_cyl(root, gold, cr + Vector3(cos(a8), 0, sin(a8)) * 0.19 + Vector3(0, 0.12, 0), 0.04, 0.16, Basis(), 4, 0.0)
				_ball(root, _mat("", Color(0.6, 0.08, 0.12), 0.3, 0.2), cr + Vector3(cos(a8), 0, sin(a8)) * 0.2 + Vector3(0, 0.06, 0), 0.02)
		"chits":
			# chits strung along the board's foot on wire, the market's money, turning
			var hb := float(root.get_meta("hang_bottom", top - 1.0))
			var hw := float(root.get_meta("hang_w", 1.8))
			for i in 7:
				var cx := -hw * 0.4 + i * hw * 0.8 / 6.0
				_cyl(root, iron, Vector3(cx, hb - 0.06, 0), 0.003, 0.12)
				_cyl(root, brass, Vector3(cx, hb - 0.14, 0), 0.04, 0.008, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, rng.randf_range(-0.6, 0.6)), 10)
		"scales":
			# a balance on the arm's end, one pan heavier: the Duchess's tenth
			var hw2 := float(root.get_meta("hang_w", 1.8))
			var sc := Vector3(hw2 * 0.5 + 0.05, top - 0.25, 0)
			_cyl(root, iron, sc + Vector3(0, 0.1, 0), 0.006, 0.2)
			_box(root, brass, sc, Vector3(0.5, 0.02, 0.02), Basis(Vector3.BACK, 0.12))
			for sx: float in [-1.0, 1.0]:
				var pp := sc + Vector3(sx * 0.24, -0.2 - sx * 0.03, 0)
				_cyl(root, iron, pp + Vector3(0, 0.1, 0), 0.003, 0.2)
				_cyl(root, brass, pp, 0.09, 0.015, Basis(), 12, 0.07)
		"churn":
			# a milk churn on the post top, and a horseshoe nailed under the arm, open end up for the luck
			var cp2 := Vector3(-float(root.get_meta("hang_w", 1.8)) * 0.5 - 0.3, top + 0.08, 0)
			var tin := _mat("", Color(0.7, 0.72, 0.7), 0.7, 0.4)
			_cyl(root, tin, cp2, 0.14, 0.32, Basis(), 12, 0.15)
			_cyl(root, tin, cp2 + Vector3(0, 0.32, 0), 0.15, 0.1, Basis(), 12, 0.07)
			_cyl(root, tin, cp2 + Vector3(0, 0.42, 0), 0.08, 0.05, Basis(), 12)
			_ring(root, iron, cp2 + Vector3(0.18, -0.28, 0.08), 0.06, 0.012, Basis(Vector3.RIGHT, PI * 0.5))

static func _skull(root: Node3D, at: Vector3, m: Material, rng: RandomNumberGenerator, stake: bool, s := 1.0) -> void:
	if stake:
		_cyl(root, _mat("log"), at + Vector3(0, -0.4, 0), 0.03, 0.4, Basis(), 5, 0.015)
	_ball(root, m, at + Vector3(0, 0.06, -0.01) * s, 0.11 * s, Vector3(0.9, 0.9, 1.05))
	_box(root, m, at + Vector3(0, -0.05, 0.03) * s, Vector3(0.12, 0.08, 0.13) * s)
	var dark := _mat("", Color(0.04, 0.03, 0.03))
	for sx: float in [-1.0, 1.0]:
		_ball(root, dark, at + Vector3(sx * 0.04, 0.04, 0.085) * s, 0.028 * s)
	_box(root, dark, at + Vector3(0, -0.01, 0.1) * s, Vector3(0.02, 0.035, 0.01) * s, Basis(Vector3.BACK, PI * 0.25))
	for i in 4:
		_box(root, m, at + Vector3((i - 1.5) * 0.022, -0.1, 0.085) * s, Vector3(0.016, 0.025, 0.012) * s)

static func _text3d(root: Node3D, t: String, at: Vector3, size: float, m: Material, f: Font, depth: float, yaw := 0.0, roll := 0.0) -> void:
	var tm := TextMesh.new()
	tm.text = t
	if f != null:
		tm.font = f
	tm.font_size = 64
	tm.depth = depth
	# the mesh's em is pixel_size * font_size; a capital about 0.72 of it
	tm.pixel_size = size / 64.0 / 0.72
	tm.curve_step = 2.0
	_put(root, tm, m, at, Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll))
