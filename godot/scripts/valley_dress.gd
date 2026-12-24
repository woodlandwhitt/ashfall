# The valley's buildings (build 108). Ian: "Continue building game and improving". Walked through as a critic would, the old
# map was thirty-three boxes: a sheet of rust with one dark pane in it, a slab of grey with a door. 1923 had just been given
# fronts; this gives the valley its own, seventy years after anybody painted one. Windows with dust baked on them, panes out,
# boards nailed over; side doors, shutters, vents and bills; gutters and the pipes down from them, corner flashings, props
# and buttresses; and on the roofs the stoves, tanks, tarpaulins, panels and aerials of people who have to make their own
# of everything. Where each wall, window and doorway is, and what already hangs there, comes from data/walls.json
# (tools/dress/walls.py finds them in the old map).
# The flat pieces are quads for valley_front.gdshader; what sticks out is boxes in Frontier's Kit.
class_name ValleyDress
extends RefCounted

enum {WINDOW, WORKS, DOOR, SHUTTER, VENT, PAPER}
enum {WHOLE, BUST, BOARDED, KEPT, OPEN}
enum {CREAM, GREEN, BROWN, BLUE, OCHRE, WOOD, GREY, RED, BLACK, ZINC}

static var _walls: Array = []
static var _mats := {}

static func walls() -> Array:
	if _walls.is_empty():
		var f := FileAccess.open("res://data/walls.json", FileAccess.READ)
		if f:
			_walls = JSON.parse_string(f.get_as_text())
	return _walls

# Frontier's list of what stands where, with the old houses' dress added to it (they stream with the settlements)
static func pieces() -> Array:
	var out: Array = []
	var W := walls()
	for i in W.size():
		var b: Array = W[i].box
		# (the Calloway house stands where its ruin was; it has a front of its own)
		if not W[i].house and not W[i].has("kind") and Rect2(-96, 113, 12, 11).has_point(Vector2((b[0] + b[1]) * 0.5, (b[2] + b[3]) * 0.5)):
			continue
		out.append({"k": "dress", "x": (float(b[0]) + float(b[1])) * 0.5, "z": (float(b[2]) + float(b[3])) * 0.5, "y": float(b[4]), "r": 0, "i": i})
	for i in CANS.size():
		out.append({"k": "dress", "x": CANS[i][0], "z": CANS[i][2], "y": CANS[i][1], "r": 0, "can": i})
	return out

# the shipping containers, plain boxes in the old map (three of them of concrete): [middle, half turn about, width, length, height]
const CANS := [[142.0, 7.52, -11.0, 0.0, 2.5, 12.0], [142.0, 7.52, 3.0, 0.0, 2.5, 12.0], [142.0, 10.34, 0.0, 0.05, 2.5, 12.0], [117.0, 7.52, -21.0, 1.571, 2.5, 12.0],
	[131.0, 7.52, -21.0, 1.571, 2.5, 12.0], [128.0, 10.34, -21.0, 1.631, 2.5, 12.0], [117.0, 7.52, 11.0, 1.571, 2.5, 12.0], [131.0, 7.52, 11.0, 1.571, 2.5, 12.0],
	[-225.0, -4.72, 53.41, 0.119, 2.0, 6.0], [60.0, -1.32, 106.58, 0.02, 2.0, 6.0], [185.0, 4.61, -124.28, 0.843, 2.0, 6.0]]
static func _can(kit: Frontier.Kit, c: Array, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 97 + 5
	var B := Basis(Vector3.UP, float(c[3]))
	var w: float = float(c[4]) * 0.5 + 0.03
	var l: float = float(c[5]) * 0.5 + 0.03
	var h := 1.35 if float(c[5]) > 8.0 else 1.3
	var k := kit.trim()
	var m: String = ["can_teal", "can_red", "can_grey", "can_blue", "can_ochre"][(sd * 3 + 1) % 5]
	# its skin, folded: every pan of the sheet stands in or out
	var pans := int(l * 2.0 / 0.28)
	for sg: float in [-1.0, 1.0]:
		kit.box(m, B * Vector3(sg * (w - 0.01), 0, 0), Vector3(0.03, h * 2.0 - 0.2, l * 2.0 - 0.2), 0, B)
		for i in pans / 2:
			kit.box(m, B * Vector3(sg * (w + 0.015), 0, -l + 0.24 + i * 0.56), Vector3(0.035, h * 2.0 - 0.3, 0.27), 0, B)
		# the rails and posts, and the castings at its corners
		for yy: float in [-1.0, 1.0]:
			kit.box("rust" if yy < 0.0 else m, B * Vector3(sg * (w - 0.02), yy * (h - 0.05), 0), Vector3(0.12, 0.13, l * 2.0), 0, B)
		for zz: float in [-1.0, 1.0]:
			kit.box(m, B * Vector3(sg * (w - 0.03), 0, zz * (l - 0.05)), Vector3(0.15, h * 2.0, 0.15), 0, B)
			for yy: float in [-1.0, 1.0]:
				k.box("metal_dk", B * Vector3(sg * (w - 0.02), yy * (h - 0.05), zz * (l - 0.05)), Vector3(0.18, 0.14, 0.18), 0, B)
	kit.box(m, B * Vector3(0, h + 0.01, 0), Vector3(w * 2.0 - 0.1, 0.04, l * 2.0 - 0.1), 0, B)
	for i in int(l / 0.75):
		k.box(m, B * Vector3(0, h + 0.035, -l + 0.75 + i * 1.5), Vector3(w * 2.0 - 0.3, 0.02, 0.7), 0, B)
	kit.box(m, B * Vector3(0, 0, -l + 0.005), Vector3(w * 2.0 - 0.2, h * 2.0 - 0.2, 0.03), 0, B)
	# its doors: two leaves, four bars down them, the handles, the plate
	for sg: float in [-1.0, 1.0]:
		kit.box(m, B * Vector3(sg * w * 0.48, 0, l + 0.01), Vector3(w * 0.9, h * 2.0 - 0.24, 0.05), 0, B)
		for q: float in [0.26, 0.72]:
			var x := sg * w * q
			DreamFacade._rod(k, B * Vector3(x, -h + 0.08, l + 0.07), B * Vector3(x, h - 0.08, l + 0.07), 0.022, "metal", 6)
			k.box("rust", B * Vector3(x + 0.12 * sg, -0.25, l + 0.085), Vector3(0.3, 0.05, 0.025), 0, B)
			for yy: float in [-0.8, -0.1, 0.8]:
				k.box("metal_dk", B * Vector3(x, yy * h, l + 0.06), Vector3(0.1, 0.07, 0.06), 0, B)
		for yy: float in [-0.75, -0.25, 0.25, 0.75]:
			k.box("rust", B * Vector3(sg * (w - 0.06), yy * h, l + 0.045), Vector3(0.14, 0.09, 0.04), 0, B)
	k.box("paint_white", B * Vector3(w * 0.5, 0.35, l + 0.042), Vector3(0.3, 0.2, 0.012), 0, B)

# ---------------------------------------------------------------- the flat pieces
class Front:
	var plain := DreamFacade.Buf.new()
	var cut := DreamFacade.Buf.new()
	# its middle, the way it faces, its size, its own number (0..1), its paint, how it's kept
	func add(kind: int, p: Vector3, n: Vector3, w: float, h: float, seed: float, paint := 0, state := 0) -> void:
		var b := cut if kind == PAPER or state == OPEN else plain
		var t := Vector3.UP.cross(n).normalized() * w * 0.5
		var u := Vector3.UP * h * 0.5
		var col := Color(kind / 32.0, clampf(seed, 0.0, 1.0), paint / 16.0, state / 16.0)
		var sz := Vector2(w, h)
		for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			b.put(p + t * q.x + u * q.y, n, col, q * sz * 0.5, sz)
	func commit(root: Node3D) -> void:
		for e in [["VFront", plain, "plain"], ["VFrontCut", cut, "cut"]]:
			var b: DreamFacade.Buf = e[1]
			if b.v.is_empty():
				continue
			var mi := MeshInstance3D.new()
			mi.name = e[0]
			mi.mesh = b.mesh()
			mi.material_override = ValleyDress.material(e[2])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 140.0 if e[2] == "plain" else 48.0
			root.add_child(mi)

static func material(which: String) -> ShaderMaterial:
	if _mats.has(which):
		return _mats[which]
	var m := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/valley_front.gdshader")
	if which == "cut":
		var s := Shader.new()
		s.code = sh.code.replace("//CUT", "#define CUT")
		m.shader = s
	else:
		m.shader = sh
	_mats[which] = m
	return m

# the sky the glass gives back, and how many rooms have a light in them
static var _lit := -1.0
static func light(night: float) -> void:
	if absf(night - _lit) < 0.01:
		return
	_lit = night
	for k in ["plain", "cut"]:
		var m := material(k)
		m.set_shader_parameter("day", lerpf(1.0, 0.05, night))
		m.set_shader_parameter("lamps", smoothstep(0.3, 0.9, night) * 0.62)

# ---------------------------------------------------------------- one old building
static func shape(kit: Frontier.Kit, d: Dictionary) -> void:
	if d.has("can"):
		_can(kit, CANS[int(d.can)], int(d.can))
		return
	var W: Dictionary = walls()[int(d.i)]
	var b: Array = W.box
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d,%d" % [int(b[0]), int(b[2])])
	var O := Vector3(float(d.x), float(b[4]), float(d.z))
	if W.house:
		kit.far = 170.0
		_house(kit, W, O, rng)
	elif String(W.get("kind", "")) == "rampart":
		_rampart(kit, W, O, rng)
	elif String(W.get("kind", "")) == "block":
		W = W.duplicate()
		W["roof"] = [b[5], b[5], b[5], b[5]]
		_house(kit, W, O, rng)
	else:
		for w in W.walls:
			_loose(kit, w, O, rng)

static func _axis(t: Vector3, ws: float, hs: float, ds: float) -> Vector3:
	return Vector3(ws, hs, ds) if absf(t.x) > 0.5 else Vector3(ds, hs, ws)

# a wall as it's worked on: places along it (s, in the map's own x or z), up it, and out from it
class Wall:
	var n: Vector3
	var t: Vector3            # along it, the way x or z grows
	var pl: float
	var s0: float
	var s1: float
	var h: float
	var m: String
	var O: Vector3
	var wins: Array = []
	var used: Array = []       # [s0, s1, y0, y1] taken, up from the foot
	func _init(w: Dictionary, o: Vector3) -> void:
		O = o
		n = Vector3(w.n[0], 0, w.n[1])
		t = Vector3(0, 0, 1) if absf(n.x) > 0.5 else Vector3(1, 0, 0)
		pl = w.p
		s0 = w.s[0]
		s1 = w.s[1]
		h = float(w.y[1]) - float(w.y[0])
		m = w.m
		var base := float(w.y[0])
		for q in w.w:
			wins.append([float(q[0]), float(q[1]) - base, float(q[2]), float(q[3])])
			used.append([float(q[0]) - q[2] * 0.5 - 0.22, float(q[0]) + q[2] * 0.5 + 0.22, float(q[1]) - base - q[3] * 0.5 - 0.15, float(q[1]) - base + q[3] * 0.5 + 0.2])
		for q in w.o:
			var y0 := float(q[2]) - base
			var y1 := float(q[3]) - base
			# (the footing's lip and the eaves run the whole wall: not in the way of anything)
			if y1 < 0.45 or y0 > h - 0.25:
				continue
			used.append([float(q[0]), float(q[1]), y0, y1])
	func at(s: float, y: float, d: float) -> Vector3:
		var p := t * s + n.abs() * pl + n * d
		return Vector3(p.x - O.x, y, p.z - O.z)
	func open(a: float, b: float, y0: float, y1: float) -> bool:
		if a < s0 + 0.02 or b > s1 - 0.02 or y1 > h - 0.02:
			return false
		for u in used:
			if a < u[1] and b > u[0] and y0 < u[3] and y1 > u[2]:
				return false
		return true
	func take(a: float, b: float, y0: float, y1: float) -> void:
		used.append([a, b, y0, y1])
	func length() -> float:
		return s1 - s0

# is there room on the ground here: nothing the map or a settlement has put there, nobody's doorway
static var _local := false          # (a settlement's shack: built before it's stood anywhere, so nothing's put on the ground)
static func _clear(p: Vector3, r: float) -> bool:
	if _local:
		return false
	for s in Game.region.get("solids", []):
		if float(s[4]) > -900.0 and p.x + r > float(s[0]) and p.x - r < float(s[1]) and p.z + r > float(s[2]) and p.z - r < float(s[3]) and float(s[5]) > p.y + 0.3 and float(s[4]) < p.y + 1.5:
			return false
	for q in Game.region.get("points", []):
		if q is Dictionary and q.has("x") and Vector2(float(q.x) - p.x, float(q.z) - p.z).length() < r + 1.2:
			return false
	return absf(Game.height(p.x, p.z) - p.y) < 0.35 and not Frontier.in_building(p.x, p.z, r)

const TRIM := {"tin": "rust", "rust": "rust", "plank": "plank_dk", "plaster": "plank_dk", "concrete": "concrete_dk", "brick": "concrete_dk"}

static func _house(kit: Frontier.Kit, W: Dictionary, O: Vector3, rng: RandomNumberGenerator) -> void:
	var b: Array = W.box
	var L: Array = []
	for w in W.walls:
		L.append(Wall.new(w, O))
	var trim := kit.trim()
	var F := kit.fronts()
	var H := float(b[5]) - float(b[4])
	var mat: String = L[0].m
	var tr: String = TRIM.get(mat, "plank_dk")
	var paint: int = [CREAM, GREEN, BROWN, BLUE, OCHRE, WOOD, RED, GREY][rng.randi() % 8]
	var steel := mat == "concrete" or mat == "rust" or (mat == "tin" and rng.randf() < 0.55)
	var hx := (float(b[1]) - float(b[0])) * 0.5
	var hz := (float(b[3]) - float(b[2])) * 0.5
	# which side the door's in: the front is kept up, the back is where everything's been hung
	var door_n := Vector3.ZERO
	for w: Wall in L:
		if absf(w.length() - (hx if absf(w.n.z) > 0.5 else hz) * 2.0) > 1.0:
			door_n = w.n
	var town := Vector2(O.x + 95, O.z - 95).length() < 60.0 or Vector2(O.x - 330, O.z - 60).length() < 60.0 or Vector2(O.x + 110, O.z - 330).length() < 40.0 or Vector2(O.x - 320, O.z - 300).length() < 40.0
	for w: Wall in L:
		var front := w.n.is_equal_approx(door_n)
		for q in w.wins:
			_window(trim, F, w, q[0], q[1], q[2], q[3], steel, paint, tr, rng, town, false)
		# more of them, where a wall runs on blank
		var wy: float = L.filter(func(e): return not e.wins.is_empty())[0].wins[0][1] if L.any(func(e): return not e.wins.is_empty()) else 1.85
		var step := 3.3 if not steel else 3.9
		var n := int(w.length() / step)
		for i in n:
			var s := w.s0 + (i + 0.5) * w.length() / n
			var ww := 1.1 if not steel else 1.5
			if w.open(s - ww * 0.5 - 0.3, s + ww * 0.5 + 0.3, wy - 0.7, wy + 0.75):
				if rng.randf() < 0.62:
					_window(trim, F, w, s, wy, ww, 0.95, steel, paint, tr, rng, town, true)
		# a tall one has a row under its eaves, long and low
		if H > 4.9:
			var m := int(w.length() / 3.0)
			for i in m:
				var s := w.s0 + (i + 0.5) * w.length() / m
				if w.open(s - 1.15, s + 1.15, H - 1.75, H - 0.55):
					_window(trim, F, w, s, H - 1.15, 1.9, 0.85, true, paint, tr, rng, false, true)
		_edges(kit, trim, w, H, tr, rng)
		if not front:
			_back(kit, trim, F, w, H, mat, rng, O)
		else:
			_front(trim, F, w, H, rng, paint, town)
	_gutters(kit, trim, L, H, W, rng, O)
	_roof(kit, trim, W, O, hx, hz, mat, rng)

# the frame, sill and lintel round a window; now and then a shutter hanging off, or an awning of tin
static func _window(k: Frontier.Kit, F: Front, w: Wall, s: float, y: float, ww: float, hh: float, steel: bool, paint: int, tr: String, rng: RandomNumberGenerator, town: bool, made: bool) -> void:
	var r := rng.randf()
	var st := WHOLE
	if town:
		st = KEPT if r < 0.5 else (WHOLE if r < 0.8 else (BUST if r < 0.88 else BOARDED))
	else:
		st = WHOLE if r < 0.36 else (BUST if r < 0.7 else BOARDED)
	F.add(WORKS if steel else WINDOW, w.at(s, y, 0.062 if not made else 0.03), w.n, ww, hh, rng.randf(), paint, st)
	if made:
		w.take(s - ww * 0.5 - 0.2, s + ww * 0.5 + 0.2, y - hh * 0.5 - 0.15, y + hh * 0.5 + 0.2)
		var fm := "rust" if steel else tr
		var fw := 0.06 if steel else 0.1
		for sg: float in [-1.0, 1.0]:
			k.box(fm, w.at(s + sg * (ww * 0.5 + fw * 0.4), y, 0.03), _axis(w.t, fw, hh + fw, 0.07), 0)
		k.box(fm, w.at(s, y + hh * 0.5 + fw * 0.4, 0.035), _axis(w.t, ww + fw * 2.4, fw, 0.09), 0)
		k.box("concrete_dk" if w.m in ["concrete", "brick", "plaster"] else fm, w.at(s, y - hh * 0.5 - 0.04, 0.06), _axis(w.t, ww + 0.26, 0.08, 0.16), 0)
	if st != BOARDED and not steel and y < 2.4:
		var a := rng.randf()
		if a < 0.3:
			# shutters: both thrown back, or one gone and the other hanging by its bottom hinge
			for sg: float in [-1.0, 1.0]:
				if rng.randf() < 0.22:
					continue
				var tip := rng.randf_range(0.06, 0.2) * sg if rng.randf() < 0.25 else 0.0
				var c := w.at(s + sg * (ww * 0.5 + 0.33), y - absf(tip) * 0.25, 0.045)
				if not w.open(s + sg * (ww * 0.5 + 0.33) - 0.24, s + sg * (ww * 0.5 + 0.33) + 0.24, y - hh * 0.5, y + hh * 0.5) and not made:
					pass
				var bs := Basis(w.n, tip)
				k.box("plank_v", c, _axis(w.t, 0.44, hh + 0.08, 0.035), 0, bs)
				for yy: float in [-0.3, 0.3]:
					k.box("plank_dk", c + bs * Vector3(0, yy * hh, 0) + w.n * 0.025, _axis(w.t, 0.42, 0.08, 0.025), 0, bs)
		elif a < 0.52:
			# a sheet of tin propped out over it
			var tilt := Basis(w.t, 0.42 * (1.0 if w.t.cross(Vector3.UP).dot(w.n) < 0.0 else -1.0))
			k.box("tin" if rng.randf() < 0.6 else "tin_red", w.at(s, y + hh * 0.5 + 0.2, 0.33), _axis(w.t, ww + 0.5, 0.025, 0.72), 0, tilt)
			for sg: float in [-1.0, 1.0]:
				DreamFacade._rod(k, w.at(s + sg * (ww * 0.5 + 0.12), y + hh * 0.5 - 0.28, 0.02), w.at(s + sg * (ww * 0.5 + 0.12), y + hh * 0.5 + 0.08, 0.6), 0.014, "rust", 4)
	elif steel and st == WHOLE and rng.randf() < 0.45 and y < 2.4:
		# bars
		for i in int(ww / 0.17):
			DreamFacade._rod(k, w.at(s - ww * 0.5 + 0.09 + i * 0.17, y - hh * 0.5 - 0.02, 0.1), w.at(s - ww * 0.5 + 0.09 + i * 0.17, y + hh * 0.5 + 0.02, 0.1), 0.011, "rust", 4)

# its corners, and what holds a long wall up
static func _edges(kit: Frontier.Kit, k: Frontier.Kit, w: Wall, H: float, tr: String, rng: RandomNumberGenerator) -> void:
	for e: float in [w.s0, w.s1]:
		if w.used.any(func(u): return u[0] < e + 0.2 and u[1] > e - 0.2 and u[3] > 1.0 and u[2] < 1.6 and u[1] - u[0] < w.length() - 0.5):
			continue
		var sg := 1.0 if e == w.s0 else -1.0
		if w.m == "tin" or w.m == "rust":
			k.box("tin", w.at(e + sg * 0.07, H * 0.5 + 0.15, 0.012), _axis(w.t, 0.17, H - 0.5, 0.03), 0)
		elif w.m == "plank" or (w.m == "plaster" and H < 4.0):
			k.box(tr, w.at(e + sg * 0.07, H * 0.5 + 0.12, 0.02), _axis(w.t, 0.18, H - 0.5, 0.05), 0)
		elif w.m == "concrete" or w.m == "plaster":
			kit.box("concrete_dk", w.at(e + sg * 0.2, H * 0.5, 0.05), _axis(w.t, 0.42, H - 0.2, 0.12), 0)
	if w.length() > 9.0 and (w.m == "concrete" or (w.m == "plaster" and H > 4.4)):
		# buttresses, stepped
		var n := int(w.length() / 4.6)
		for i in range(1, n):
			var s := w.s0 + i * w.length() / n
			if w.open(s - 0.3, s + 0.3, 0.3, H - 0.6):
				kit.box("concrete_dk", w.at(s, H * 0.42, 0.08), _axis(w.t, 0.4, H * 0.84, 0.18), 0)
				kit.box("concrete_dk", w.at(s, H * 0.2, 0.18), _axis(w.t, 0.4, H * 0.4, 0.2), 0)
				w.take(s - 0.25, s + 0.25, 0.0, H - 0.6)
	elif w.length() > 7.0 and w.m == "tin":
		# the rails its sheets are screwed to show through as a line of bolts and a strip; a patch or two of other tin
		for i in rng.randi_range(1, 3):
			var pw := rng.randf_range(0.7, 1.5)
			var ph := rng.randf_range(0.6, 1.3)
			var s := rng.randf_range(w.s0 + 1.0, w.s1 - 1.0)
			var y := rng.randf_range(0.5, maxf(0.6, H - 1.0 - ph)) + ph * 0.5
			if w.open(s - pw * 0.5, s + pw * 0.5, y - ph * 0.5, y + ph * 0.5):
				w.take(s - pw * 0.5, s + pw * 0.5, y - ph * 0.5, y + ph * 0.5)
				k.box(["tin_teal", "tin_red", "tin", "plank_v"][rng.randi() % 4], w.at(s, y, 0.02), _axis(w.t, pw, ph, 0.03), 0, Basis(w.n, rng.randf_range(-0.05, 0.05)))

# by the door: bills, a lamp on a bracket, a bench if there's room
static func _front(k: Frontier.Kit, F: Front, w: Wall, H: float, rng: RandomNumberGenerator, paint: int, town: bool) -> void:
	if rng.randf() < 0.75:
		for i in 5:
			var s := rng.randf_range(w.s0 + 0.7, w.s1 - 0.7)
			if w.open(s - 0.5, s + 0.5, 0.95, 2.05):
				F.add(PAPER, w.at(s, 1.5, 0.022), w.n, 1.0, 1.0, rng.randf())
				w.take(s - 0.5, s + 0.5, 0.95, 2.05)
				break
	if w.open(w.s0 + 0.35, w.s0 + 0.95, 2.1, 2.7) and town:
		var p := w.at(w.s0 + 0.6, 2.45, 0.0)
		DreamFacade._rod(k, p, p + w.n * 0.42 + Vector3(0, 0.1, 0), 0.016, "rust", 5)
		k.cyl("rust", p + w.n * 0.42 + Vector3(0, -0.03, 0), 0.15, 0.03, 0.12, 9, 0)
		k.cyl("warm", p + w.n * 0.42 + Vector3(0, -0.09, 0), 0.03, 0.04, 0.07, 7, 0)

# the sides and the back: doors nobody uses, a vent, the meter, gas bottles, a heat pump, a ladder, wood stacked under the eaves
static func _back(kit: Frontier.Kit, k: Frontier.Kit, F: Front, w: Wall, H: float, mat: String, rng: RandomNumberGenerator, O: Vector3) -> void:
	var jobs := ["door", "vent", "meter", "gas", "wood", "paper", "vent", "pallet", "ladder"]
	if H > 4.9:
		jobs = ["shutter", "shutter", "door", "vent", "meter", "gas", "ladder", "vent", "pallet"]
	var left := clampi(int(w.length() / 2.3), 2, 8)
	for i in jobs.size():
		if left <= 0:
			break
		var j: String = jobs[(i + int(rng.randf() * 3.0)) % jobs.size()]
		var want: Vector2 = {"door": Vector2(1.2, 2.2), "shutter": Vector2(3.2, 3.0), "vent": Vector2(0.6, 0.5), "meter": Vector2(0.5, 0.7), "gas": Vector2(1.0, 1.3), "wood": Vector2(1.7, 1.1), "paper": Vector2(1.0, 1.0), "pallet": Vector2(1.2, 1.2), "ladder": Vector2(0.6, H - 0.1)}[j]
		var y0: float = {"vent": H - 0.95, "meter": 1.1, "paper": 1.0}.get(j, 0.0)
		var s := 0.0
		var ok := false
		for tr in 6:
			s = rng.randf_range(w.s0 + want.x * 0.5 + 0.3, maxf(w.s0 + want.x * 0.5 + 0.31, w.s1 - want.x * 0.5 - 0.3))
			if w.open(s - want.x * 0.5, s + want.x * 0.5, y0, y0 + want.y):
				ok = true
				break
		if not ok:
			continue
		var g := w.at(s, 0.0, 0.5) + O
		var ground := not _local and absf(Game.height(g.x, g.z) - O.y) < 0.4
		if j in ["gas", "wood", "pallet"] and not _clear(g, want.x * 0.5):
			continue
		if j in ["door", "shutter"] and not ground:
			continue
		w.take(s - want.x * 0.5, s + want.x * 0.5, y0, y0 + want.y)
		left -= 1
		var sd := rng.randf()
		match j:
			"door":
				F.add(DOOR, w.at(s, 1.09, 0.05), w.n, 1.04, 2.14, sd, rng.randi() % 9)
				var fm := "rust" if mat in ["tin", "rust"] else "plank_dk"
				for sg: float in [-1.0, 1.0]:
					k.box(fm, w.at(s + sg * 0.55, 1.1, 0.03), _axis(w.t, 0.09, 2.2, 0.08), 0)
				k.box(fm, w.at(s, 2.2, 0.04), _axis(w.t, 1.24, 0.1, 0.1), 0)
				kit.box("concrete", w.at(s, 0.05, 0.34), _axis(w.t, 1.3, 0.16, 0.66), 0)
			"shutter":
				F.add(SHUTTER, w.at(s, 1.45, 0.05), w.n, 2.9, 2.86, sd, [GREEN, BLUE, ZINC, RED, GREY, OCHRE][rng.randi() % 6])
				kit.box("rust", w.at(s, 3.0, 0.16), _axis(w.t, 3.1, 0.34, 0.34), 0)
				for sg: float in [-1.0, 1.0]:
					k.box("rust", w.at(s + sg * 1.5, 1.42, 0.05), _axis(w.t, 0.1, 2.84, 0.12), 0)
			"vent":
				F.add(VENT, w.at(s, y0 + 0.25, 0.045), w.n, 0.52, 0.42, sd)
				k.box("rust", w.at(s, y0 + 0.5, 0.09), _axis(w.t, 0.62, 0.03, 0.2), 0, Basis())
			"meter":
				k.box("metal", w.at(s, 1.5, 0.08), _axis(w.t, 0.32, 0.46, 0.16), 0)
				k.box("rust", w.at(s, 1.52, 0.165), _axis(w.t, 0.24, 0.3, 0.015), 0)
				k.cyl("glass", w.at(s, 1.58, 0.17), 0.065, 0.06, 0.04, 9, 0, Basis(w.t, PI * 0.5 * (1.0 if w.t.cross(Vector3.UP).dot(w.n) > 0.0 else -1.0)))
				DreamFacade._rod(k, w.at(s, 1.73, 0.05), w.at(s, H - 0.05, 0.05), 0.018, "rust", 5)
				DreamFacade._rod(k, w.at(s - 0.08, 1.28, 0.05), w.at(s - 0.08, 0.0, 0.05), 0.014, "rust", 5)
			"gas":
				for sg: float in [-1.0, 1.0]:
					var gm: String = ["tin_teal", "maroon", "metal", "army"][rng.randi() % 4]
					var p := w.at(s + sg * 0.2, 0.0, 0.26)
					kit.cyl(gm, p, 0.17, 0.17, 0.98, 12, 0)
					kit.cyl(gm, p + Vector3(0, 0.98, 0), 0.17, 0.07, 0.12, 12, 0)
					k.cyl("rust", p + Vector3(0, 1.1, 0), 0.035, 0.035, 0.09, 7, 0)
				kit.shape(w.at(s, 0.55, 0.26), _axis(w.t, 0.78, 1.1, 0.4))
				k.box("rust", w.at(s, 0.72, 0.3), _axis(w.t, 0.82, 0.04, 0.38), 0)
			"wood":
				for r in 5:
					for c in 9 - r % 2:
						var rr := rng.randf_range(0.062, 0.085)
						var p := w.at(s - 0.7 + (c + 0.5 * (r % 2)) * 0.165, 0.07 + r * 0.142, 0.05)
						kit.cyl("log", p, rr, rr * 0.95, rng.randf_range(0.42, 0.5), 7, 0, Basis(Quaternion(Vector3.UP, w.n)))
				kit.shape(w.at(s, 0.38, 0.3), _axis(w.t, 1.5, 0.76, 0.5))
				kit.box("tin", w.at(s, 0.84, 0.32), _axis(w.t, 1.75, 0.02, 0.66), 0, Basis(w.t, 0.1 * (1.0 if w.t.cross(Vector3.UP).dot(w.n) < 0.0 else -1.0)))
			"paper":
				F.add(PAPER, w.at(s, 1.5, 0.022), w.n, 1.0, 1.0, sd)
			"pallet":
				var lean := Basis(w.t, 0.2 * (1.0 if w.t.cross(Vector3.UP).dot(w.n) < 0.0 else -1.0))
				var c := w.at(s, 0.56, 0.22)
				for q in 6:
					k.box("plank", c + lean * (Vector3(0, -0.5 + q * 0.2, 0) + w.n * 0.05), _axis(w.t, 1.1, 0.11, 0.02), 0, lean)
				for q in 3:
					k.box("plank_dk", c + lean * (w.t * (q - 1) * 0.48), _axis(w.t, 0.09, 1.1, 0.08), 0, lean)
				kit.shape(w.at(s, 0.55, 0.2), _axis(w.t, 1.1, 1.1, 0.3))
			"ladder":
				for sg: float in [-1.0, 1.0]:
					DreamFacade._rod(kit, w.at(s + sg * 0.2, 0.25, 0.16), w.at(s + sg * 0.2, H + 0.55, 0.16), 0.02, "rust", 5)
				for q in int((H + 0.1) / 0.32):
					DreamFacade._rod(k, w.at(s - 0.2, 0.45 + q * 0.32, 0.16), w.at(s + 0.2, 0.45 + q * 0.32, 0.16), 0.012, "rust", 4)
				for yy: float in [0.6, H * 0.6]:
					for sg: float in [-1.0, 1.0]:
						DreamFacade._rod(k, w.at(s + sg * 0.2, yy, 0.0), w.at(s + sg * 0.2, yy, 0.16), 0.012, "rust", 4)

# gutters along the eaves, a pipe down from each, a butt under one
static func _gutters(kit: Frontier.Kit, k: Frontier.Kit, L: Array, H: float, W: Dictionary, rng: RandomNumberGenerator, O: Vector3) -> void:
	var butt := false
	for w: Wall in L:
		if w.length() < 5.5 or rng.randf() < 0.18:
			continue
		var y := H - 0.27
		if w.used.any(func(u): return u[3] > y - 0.1 and u[2] < y + 0.1):
			continue
		var fall := rng.randf_range(-0.012, 0.012)
		if rng.randf() < 0.2:
			fall *= 4.0
		var dn := -1.0 if fall > 0.0 else 1.0
		var tilt := Basis(w.n, fall * (1.0 if w.t.cross(w.n).y < 0.0 else -1.0))
		var mid := (w.s0 + w.s1) * 0.5
		for q in [[0.0, -0.045, 0.13, 0.014], [-0.06, 0.0, 0.014, 0.1], [0.06, 0.0, 0.014, 0.1]]:
			k.box("rust", w.at(mid, y + q[1], 0.09 + q[0]), _axis(w.t, w.length() - 0.1, q[3], q[2]), 0, tilt)
		var s: float = (w.s1 - 0.32) if dn > 0.0 else (w.s0 + 0.32)
		if not w.open(s - 0.1, s + 0.1, 0.25, y - 0.15):
			continue
		w.take(s - 0.1, s + 0.1, 0.0, y)
		var foot := 0.34
		var g := w.at(s, 0.0, 0.42) + O
		if not butt and _clear(g, 0.42):
			butt = true
			foot = 1.02
			var p := w.at(s, 0.0, 0.42)
			kit.cyl("rust" if rng.randf() < 0.5 else "steel_blue", p, 0.29, 0.29, 0.88, 14, 2)
			for yy: float in [0.28, 0.58]:
				k.cyl("rust", p + Vector3(0, yy, 0), 0.3, 0.3, 0.025, 14, 0)
			k.cyl("dark", p + Vector3(0, 0.86, 0), 0.27, 0.27, 0.025, 14, 0)
		DreamFacade._rod(k, w.at(s, foot + 0.1, 0.08), w.at(s, y - 0.03, 0.08), 0.038, "rust", 7)
		DreamFacade._rod(k, w.at(s, foot + 0.12, 0.08), w.at(s, foot - 0.02, 0.3), 0.038, "rust", 7)
		for yy: float in [0.9, H * 0.68]:
			if yy > foot + 0.2:
				k.box("rust", w.at(s, yy, 0.04), _axis(w.t, 0.13, 0.03, 0.1), 0)

# up top
static func _roof(kit: Frontier.Kit, k: Frontier.Kit, W: Dictionary, O: Vector3, hx: float, hz: float, mat: String, rng: RandomNumberGenerator) -> void:
	var r: Array = W.roof
	if r[0] == null:
		return
	var y := float(r[0]) - O.y
	var gable: bool = r[3] != null and float(r[0]) - float(r[3]) > 0.7
	if gable:
		# a stack through the slope, off the ridge: brick, a course proud at its head, two pots
		var along_x: bool = r[1] != null and absf(float(r[1]) - float(r[0])) < 0.1
		var slope := float(r[2] if along_x else r[1])
		var drop := (float(r[0]) - slope) / ((hz if along_x else hx) * 0.6)
		var off := 1.1
		var p := Vector3(hx * 0.55, 0, off) if along_x else Vector3(off, 0, hz * 0.55)
		var ry := y - drop * off
		kit.box("brick", p + Vector3(0, ry + 0.35, 0), Vector3(0.62, 1.9, 0.62), 0)
		kit.box("brick", p + Vector3(0, ry + 1.22, 0), Vector3(0.74, 0.16, 0.74), 0)
		kit.box("concrete_dk", p + Vector3(0, ry + 1.33, 0), Vector3(0.68, 0.06, 0.68), 0)
		for sg: float in [-0.15, 0.15]:
			k.cyl("rust", p + Vector3(sg, ry + 1.36, 0), 0.1, 0.085, 0.3, 9, 0)
		# the ridge's capping, and an aerial strapped to the stack
		kit.box("tin", Vector3(0, y + 0.03, 0), Vector3(hx * 2.0 + 0.5, 0.04, 0.34) if along_x else Vector3(0.34, 0.04, hz * 2.0 + 0.5), 0)
		if rng.randf() < 0.6:
			_aerial(k, p + Vector3(0.36, ry + 0.3, 0), rng)
		return
	# a flat one: people live on these too
	var taken: Array = []
	var spot := func(rad: float) -> Vector3:
		for t in 14:
			var p := Vector3(rng.randf_range(-hx + rad + 0.3, hx - rad - 0.3), y, rng.randf_range(-hz + rad + 0.3, hz - rad - 0.3))
			if not taken.any(func(e): return Vector2(e[0].x - p.x, e[0].z - p.z).length() < e[1] + rad + 0.2):
				taken.append([p, rad])
				return p
		return Vector3.INF
	# a stove's pipe with its cowl, stayed
	var p: Vector3 = spot.call(0.4)
	if p != Vector3.INF:
		var ph := rng.randf_range(1.0, 1.7)
		kit.cyl("tin", p - Vector3(0, 0.05, 0), 0.22, 0.13, 0.16, 10, 0)
		kit.cyl("rust", p, 0.095, 0.095, ph, 10, 0)
		k.cyl("rust", p + Vector3(0, ph + 0.09, 0), 0.2, 0.02, 0.13, 10, 0)
		for a in 3:
			DreamFacade._rod(k, p + Vector3(0, ph * 0.75, 0), p + Vector3(cos(a * TAU / 3) * 0.75, 0.01, sin(a * TAU / 3) * 0.75), 0.006, "rust", 3)
	var n := clampi(int(hx * hz / 7.0), 2, 9)
	var kinds := ["tarp", "tank", "panel", "box", "dish", "turbine", "aerial", "tarp", "skylight"]
	var from := rng.randi() % kinds.size()
	for i in n:
		var kd: String = kinds[(from + i * 2) % kinds.size()]
		var yaw := rng.randf_range(-0.2, 0.2) + (PI * 0.5 if rng.randf() < 0.5 else 0.0)
		var B := Basis(Vector3.UP, yaw)
		match kd:
			"tarp":
				p = spot.call(1.2)
				if p == Vector3.INF:
					continue
				kit.box(["canvas_green", "canvas", "canvas_red"][rng.randi() % 3], p + Vector3(0, 0.022, 0), Vector3(2.0, 0.03, 1.5), 0, B)
				for c in [Vector2(-0.8, -0.55), Vector2(0.8, -0.5), Vector2(0.75, 0.55), Vector2(-0.75, 0.6), Vector2(0.1, 0)]:
					if rng.randf() < 0.45:
						var q := p + B * Vector3(c.x, 0.03, c.y)
						_tyre(k, q)
					else:
						k.box("brick", p + B * Vector3(c.x, 0.075, c.y), Vector3(0.22, 0.08, 0.11), 0, Basis(Vector3.UP, rng.randf() * TAU))
			"tank":
				p = spot.call(0.8)
				if p == Vector3.INF:
					continue
				for c in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]:
					kit.box("plank_dk", p + Vector3(c.x, 0.3, c.y), Vector3(0.1, 0.6, 0.1), 0)
				kit.box("plank", p + Vector3(0, 0.63, 0), Vector3(1.15, 0.06, 1.15), 0)
				kit.cyl(["tin", "rust", "tin_teal"][rng.randi() % 3], p + Vector3(0, 0.66, 0), 0.52, 0.52, 1.05, 16, 0)
				kit.cyl("tin", p + Vector3(0, 1.71, 0), 0.56, 0.05, 0.2, 16, 0)
				for yy: float in [0.8, 1.2, 1.58]:
					k.cyl("rust", p + Vector3(0, yy, 0), 0.53, 0.53, 0.03, 16, 0)
			"panel":
				p = spot.call(1.0)
				if p == Vector3.INF:
					continue
				# (to the south, whichever way the house stands)
				var T := Basis(Vector3.RIGHT, 0.5)
				var c := p + Vector3(0, 0.5, 0)
				kit.box("navy", c, Vector3(1.7, 0.03, 1.0), 0, T)
				for q in 5:
					k.box("metal", c + T * Vector3(-0.85 + q * 0.425, 0.018, 0), Vector3(0.022, 0.012, 1.0), 0, T)
				for q: float in [-0.5, 0.0, 0.5]:
					k.box("metal", c + T * Vector3(0, 0.018, q), Vector3(1.7, 0.012, 0.022), 0, T)
				for sg: float in [-0.7, 0.7]:
					DreamFacade._rod(k, p + Vector3(sg, 0, -0.42), c + T * Vector3(sg, -0.02, -0.42), 0.02, "rust", 4)
					DreamFacade._rod(k, p + Vector3(sg, 0, 0.42), c + T * Vector3(sg, -0.02, 0.42), 0.02, "rust", 4)
			"box":
				p = spot.call(0.8)
				if p == Vector3.INF:
					continue
				kit.box("metal", p + Vector3(0, 0.36, 0), Vector3(1.0, 0.7, 0.8), 0, B)
				k.box("dark", p + B * Vector3(0, 0.38, 0.405), Vector3(0.8, 0.5, 0.02), 0, B)
				for q in 7:
					k.box("rust", p + B * Vector3(0, 0.17 + q * 0.07, 0.42), Vector3(0.82, 0.03, 0.03), 0, B)
				k.cyl("dark", p + Vector3(0, 0.71, 0), 0.28, 0.28, 0.03, 14, 0)
				k.cyl("rust", p + B * Vector3(0.5, 0.1, 0.1), 0.05, 0.05, 0.9, 7, 0, B * Basis(Vector3.BACK, -PI * 0.5))
			"dish":
				p = spot.call(0.6)
				if p == Vector3.INF:
					continue
				kit.cyl("rust", p, 0.03, 0.03, 0.6, 6, 0)
				var D := B * Basis(Vector3.RIGHT, 0.9)
				kit.lathe(p + Vector3(0, 0.62, 0), D, [[0.0, 0.0, "metal"], [0.22, 0.03, "metal"], [0.4, 0.11, "metal"], [0.5, 0.2, "metal"], [0.49, 0.21, "metal"], [0.39, 0.125, "metal"], [0.2, 0.045, "metal"], [0.0, 0.02, "metal"]], 16)
				DreamFacade._rod(k, p + Vector3(0, 0.62, 0) + D * Vector3(0.4, 0.13, 0), p + Vector3(0, 0.62, 0) + D * Vector3(0, 0.45, 0), 0.012, "rust", 4)
				DreamFacade._rod(k, p + Vector3(0, 0.62, 0) + D * Vector3(-0.4, 0.13, 0), p + Vector3(0, 0.62, 0) + D * Vector3(0, 0.45, 0), 0.012, "rust", 4)
			"turbine":
				p = spot.call(0.35)
				if p == Vector3.INF:
					continue
				kit.cyl("tin", p, 0.17, 0.17, 0.25, 10, 0)
				kit.lathe(p + Vector3(0, 0.25, 0), Basis(), [[0.17, 0.0, "metal"], [0.25, 0.1, "metal_dk"], [0.27, 0.2, "metal"], [0.2, 0.32, "metal_dk"], [0.0, 0.38, "metal"]], 12)
			"aerial":
				p = spot.call(0.4)
				if p != Vector3.INF:
					_aerial(k, p, rng)
			"skylight":
				p = spot.call(1.1)
				if p == Vector3.INF:
					continue
				kit.box("rust", p + Vector3(0, 0.12, 0), Vector3(1.7, 0.26, 1.1), 0, B)
				k.box("glass", p + Vector3(0, 0.27, 0), Vector3(1.58, 0.03, 0.98), 0, B)
				for q in 3:
					k.box("rust", p + B * Vector3(-0.4 + q * 0.4, 0.29, 0), Vector3(0.03, 0.02, 1.0), 0, B)

static func _tyre(k: Frontier.Kit, p: Vector3) -> void:
	k.lathe(p, Basis(), [[0.17, 0.02, "rubber"], [0.27, 0.0, "rubber"], [0.32, 0.05, "rubber"], [0.32, 0.12, "rubber"], [0.27, 0.17, "rubber"], [0.17, 0.15, "rubber"], [0.17, 0.02, "rubber"]], 12)

static func _aerial(k: Frontier.Kit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(1.8, 3.0)
	var yaw := rng.randf() * TAU
	var B := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06))
	DreamFacade._rod(k, p, p + B * Vector3(0, h, 0), 0.018, "rust", 5)
	DreamFacade._rod(k, p + B * Vector3(-0.6, h * 0.94, 0), p + B * Vector3(0.6, h * 0.94, 0), 0.01, "rust", 4)
	for i in 6:
		var l := 0.42 - i * 0.045
		DreamFacade._rod(k, p + B * Vector3(-0.55 + i * 0.22, h * 0.94, -l), p + B * Vector3(-0.55 + i * 0.22, h * 0.94, l), 0.007, "rust", 3)

# a settlement's shack or hall (Frontier._shack): the same, in its own frame, front to +z. `front` is its front wall's openings
static func shack(kit: Frontier.Kit, d: Dictionary, h: float, front: Array) -> void:
	if kit.solids_only:
		return
	_local = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d,%d,s" % [int(d.x), int(d.z)])
	var hw := float(d.get("w", 6)) * 0.5
	var hd := float(d.get("d", 5)) * 0.5
	var m := String(d.get("m", "plank"))
	var mat := "tin" if m.begins_with("tin") else ("plank" if m.begins_with("plank") else ("concrete" if m.begins_with("conc") else "plaster"))
	var kept := String(d.get("role", "")) != "" and not d.has("tree")
	var k := kit.trim()
	var F := kit.fronts()
	var paint: int = [CREAM, GREEN, BROWN, BLUE, OCHRE, WOOD, RED, GREY][rng.randi() % 8]
	var tr := "plank_dk"
	var L: Array = []
	for e in [[0, 1, hd + 0.06, -hw, hw], [0, -1, -hd - 0.06, -hw, hw], [1, 0, hw + 0.06, -hd, hd], [-1, 0, -hw - 0.06, -hd, hd]]:
		var w := Wall.new({"n": [e[0], e[1]], "p": e[2], "s": [e[3], e[4]], "y": [0.0, h], "m": mat, "w": [], "o": []}, Vector3.ZERO)
		L.append(w)
		var ops: Array = front if e[1] == 1 else ([[0.0, 1.0, 1.05, 1.75]] if e[0] != 0 or hw >= 3.5 else [])
		for o in ops:
			w.take(float(o[0]) - float(o[1]) * 0.5 - 0.15, float(o[0]) + float(o[1]) * 0.5 + 0.15, float(o[2]) - 0.15, float(o[3]) + 0.2)
			if float(o[2]) < 0.1:
				# the doorway's own frame
				for sg: float in [-1.0, 1.0]:
					k.box(tr, w.at(float(o[0]) + sg * (float(o[1]) * 0.5 + 0.03), float(o[3]) * 0.5, 0.0), _axis(w.t, 0.1, float(o[3]), 0.17), 0)
				k.box(tr, w.at(float(o[0]), float(o[3]) + 0.04, 0.01), _axis(w.t, float(o[1]) + 0.26, 0.12, 0.2), 0)
				continue
			var y := (float(o[2]) + float(o[3])) * 0.5
			var hh := float(o[3]) - float(o[2])
			var r := rng.randf()
			F.add(WINDOW, w.at(float(o[0]), y, 0.0), w.n, float(o[1]), hh, rng.randf(), paint, OPEN if kept or r < 0.6 else BOARDED)
			for sg: float in [-1.0, 1.0]:
				k.box(tr, w.at(float(o[0]) + sg * (float(o[1]) * 0.5 + 0.04), y, -0.05), _axis(w.t, 0.09, hh + 0.1, 0.18), 0)
			k.box(tr, w.at(float(o[0]), float(o[3]) + 0.04, -0.05), _axis(w.t, float(o[1]) + 0.24, 0.09, 0.2), 0)
			k.box(tr, w.at(float(o[0]), float(o[2]) - 0.03, -0.02), _axis(w.t, float(o[1]) + 0.28, 0.06, 0.26), 0)
			if e[1] != 1 and rng.randf() < 0.4:
				for sg: float in [-1.0, 1.0]:
					k.box("plank_v", w.at(float(o[0]) + sg * (float(o[1]) * 0.5 + 0.33), y, 0.02), _axis(w.t, 0.44, hh + 0.1, 0.035), 0, Basis(w.n, rng.randf_range(-0.05, 0.05)))
		if e[1] == 1:
			w.take(-hw, hw, 2.25, h)      # (its name goes there)
		_edges(kit, k, w, h, tr, rng)
		if e[1] == 1:
			if String(d.k) != "hall":
				_front(k, F, w, h, rng, paint, kept)
		else:
			_back(kit, k, F, w, h, mat, rng, Vector3.ZERO)
	# a stove's pipe up through the back of the roof
	if kept and rng.randf() < 0.8:
		var p := Vector3((hw - 0.8) * (1.0 if rng.randf() < 0.5 else -1.0), h + 0.1, -hd + 0.9)
		kit.cyl("rust", p, 0.09, 0.09, 1.5, 9, 0)
		kit.cyl("tin", p + Vector3(0, 0.4, 0), 0.2, 0.1, 0.16, 9, 0)
		k.cyl("rust", p + Vector3(0, 1.58, 0), 0.19, 0.02, 0.12, 9, 0)
	_local = false

# the reactor hall (Frontier._reactor_hall): its sides and its back, and its roof
static func hall(kit: Frontier.Kit) -> void:
	if kit.solids_only:
		return
	_local = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 215
	var W := {"walls": [], "box": [-8.2, 8.2, -7.0, 7.4, 0.0, 7.0], "roof": [7.3, 7.3, 7.3, 7.3], "house": true}
	W.walls.append({"n": [-1, 0], "p": -8.0, "s": [-7.0, 6.6], "y": [0.0, 7.0], "m": "concrete", "w": [], "o": []})
	W.walls.append({"n": [1, 0], "p": 8.0, "s": [-7.0, 6.6], "y": [0.0, 7.0], "m": "concrete", "w": [], "o": []})
	W.walls.append({"n": [0, -1], "p": -7.0, "s": [-8.0, 8.0], "y": [0.0, 7.0], "m": "concrete", "w": [], "o": []})
	_house(kit, W, Vector3.ZERO, rng)
	_local = false

# a blockhouse: slits, vents, the bars it was poured round, what's bolted to it
static func bunker(kit: Frontier.Kit, d: Dictionary, hx: float, hz: float, h: float) -> void:
	if kit.solids_only:
		return
	_local = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d,%d,b" % [int(d.x), int(d.z)])
	var k := kit.trim()
	var F := kit.fronts()
	for e in [[-1, 0, -hx, -hz, hz], [1, 0, hx, -hz, hz], [0, -1, -hz, -hx, hx], [0, 1, hz, -hx, hx]]:
		var w := Wall.new({"n": [e[0], e[1]], "p": e[2], "s": [e[3], e[4]], "y": [0.0, h], "m": "concrete", "w": [], "o": []}, Vector3.ZERO)
		if e[1] == 1:
			w.take(-1.5, 3.6, 0.0, h)
		# loopholes: a steel lip round a dark slot
		for s: float in [w.s0 + w.length() * 0.22, w.s1 - w.length() * 0.22]:
			if w.open(s - 0.7, s + 0.7, 1.3, 2.0):
				F.add(WORKS, w.at(s, 1.65, 0.03), w.n, 1.0, 0.3, rng.randf(), BLACK, BUST)
				k.box("rust", w.at(s, 1.84, 0.1), _axis(w.t, 1.24, 0.07, 0.22), 0)
				k.box("rust", w.at(s, 1.46, 0.07), _axis(w.t, 1.24, 0.07, 0.15), 0)
				w.take(s - 0.7, s + 0.7, 1.3, 2.0)
		_edges(kit, k, w, h, "concrete_dk", rng)
		_back(kit, k, F, w, h, "concrete", rng, Vector3.ZERO)
	_local = false

# a tower's ground floor: piers between its bays, a course over them, frames in its shop windows, shutters down over the
# bays that never had a window, a tin canopy at the door
static func tower_foot(kit: Frontier.Kit, w: float, dd: float, g: float, front: Array, lobby: bool, sd: int, d: Dictionary) -> void:
	if kit.solids_only:
		return
	_local = true
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 31 + 7
	var k := kit.trim()
	var F := kit.fronts()
	var hw := w * 0.5
	var hd := dd * 0.5
	var sides := [[0, 1, hd + 0.175, -hw, hw, front], [0, -1, -hd - 0.175, -hw, hw, [] if lobby else [[hw * 0.4, 1.6, 0.0, 2.4]]],
		[-1, 0, -hw - 0.175, -hd, hd, [[0.0, 2.4, 0.9, 2.9]]], [1, 0, hw + 0.175, -hd, hd, [] if lobby else [[1.0, 2.4, 0.9, 2.9]]]]
	for e in sides:
		var f := Wall.new({"n": [e[0], e[1]], "p": e[2], "s": [e[3], e[4]], "y": [0.0, g], "m": "concrete", "w": [], "o": []}, Vector3.ZERO)
		if e[1] != 1:
			kit.box("concrete_dk", f.at(0.0, 0.3, 0.05), _axis(f.t, f.length() + 0.5, 0.6, 0.12), 0)
		kit.box("concrete_dk", f.at(0.0, g - 0.02, 0.1), _axis(f.t, f.length() + 0.75, 0.34, 0.38), 0)
		kit.box("concrete", f.at(0.0, g - 0.32, 0.03), _axis(f.t, f.length() + 0.45, 0.24, 0.16), 0)
		for o in e[5]:
			var s := float(o[0])
			var ow := float(o[1])
			f.take(s - ow * 0.5 - 0.1, s + ow * 0.5 + 0.1, float(o[2]), g)
			if float(o[2]) > 0.1:
				var hh := float(o[3]) - float(o[2])
				F.add(WORKS, f.at(s, float(o[2]) + hh * 0.5, -0.12), f.n, ow, hh, rng.randf(), [GREEN, BLACK, BROWN][rng.randi() % 3], OPEN if rng.randf() < 0.7 else BOARDED)
				k.box("concrete_dk", f.at(s, float(o[2]) - 0.05, 0.08), _axis(f.t, ow + 0.3, 0.1, 0.3), 0)
			elif e[1] == 1:
				# over the way in: a slab on two chains
				kit.box("concrete_dk", f.at(s, 3.2, 0.75), _axis(f.t, ow + 1.2, 0.16, 1.5), 0)
				for sg: float in [-1.0, 1.0]:
					DreamFacade._rod(k, f.at(s + sg * (ow * 0.5 + 0.35), 3.28, 1.3), f.at(s + sg * (ow * 0.5 + 0.35), g - 0.1, 0.1), 0.02, "rust", 4)
			else:
				F.add(DOOR, f.at(s, 1.2, -0.1), f.n, ow, 2.4, rng.randf(), GREY)
		# piers, where nothing's in the way
		var n := int(f.length() / 4.0)
		for i in n + 1:
			var s := f.s0 + 0.35 + i * (f.length() - 0.7) / n
			if f.used.any(func(u): return u[0] < s + 0.35 and u[1] > s - 0.35):
				continue
			kit.box("concrete", f.at(s, (g - 0.4) * 0.5, 0.09), _axis(f.t, 0.62, g - 0.4, 0.2), 0)
			f.take(s - 0.4, s + 0.4, 0.0, g)
		for i in n:
			var s := f.s0 + 0.35 + (i + 0.5) * (f.length() - 0.7) / n
			if not f.open(s - 1.45, s + 1.45, 0.05, 3.2):
				continue
			var r := rng.randf()
			if r < 0.5:
				F.add(SHUTTER, f.at(s, 1.55, 0.04), f.n, 2.7, 2.9, rng.randf(), [GREEN, BLUE, ZINC, RED, GREY, OCHRE][rng.randi() % 6])
				k.box("rust", f.at(s, 3.1, 0.13), _axis(f.t, 2.86, 0.3, 0.28), 0)
				for sg: float in [-1.0, 1.0]:
					k.box("rust", f.at(s + sg * 1.38, 1.5, 0.05), _axis(f.t, 0.08, 2.9, 0.1), 0)
			elif r < 0.78:
				F.add(WORKS, f.at(s, 1.95, 0.03), f.n, 2.2, 1.5, rng.randf(), [GREEN, BLACK, BROWN][rng.randi() % 3], [BUST, BOARDED, WHOLE][rng.randi() % 3])
				k.box("concrete_dk", f.at(s, 1.14, 0.08), _axis(f.t, 2.5, 0.1, 0.22), 0)
				k.box("concrete_dk", f.at(s, 2.78, 0.05), _axis(f.t, 2.5, 0.16, 0.12), 0)
			else:
				F.add(PAPER, f.at(s - 0.4, 1.55, 0.02), f.n, 1.2, 1.2, rng.randf())
				F.add(PAPER, f.at(s + 0.7, 1.5, 0.02), f.n, 0.9, 1.0, rng.randf())
	_local = false

# the reactor's own wall: piers down both faces, a coping, and three strands of wire on cranked irons
static func _rampart(kit: Frontier.Kit, W: Dictionary, O: Vector3, rng: RandomNumberGenerator) -> void:
	var b: Array = W.box
	var k := kit.trim()
	k.reach = 120.0
	var H := float(b[5]) - float(b[4])
	var ws: Array = W.walls.map(func(w): return Wall.new(w, O))
	if ws.is_empty():
		return
	var w0: Wall = ws[0]
	var L := w0.length()
	var th: float = minf(float(b[1]) - float(b[0]), float(b[3]) - float(b[2]))
	for w: Wall in ws:
		var n := int(w.length() / 6.0)
		for i in n + 1:
			var s := w.s0 + 0.35 + i * (w.length() - 0.7) / n
			if w.used.any(func(u): return u[0] < s + 0.3 and u[1] > s - 0.3 and u[3] > 1.0):
				continue
			kit.box("concrete_dk", w.at(s, H * 0.46, 0.1), _axis(w.t, 0.6, H * 0.92, 0.22), 0)
			kit.box("concrete_dk", w.at(s, H * 0.16, 0.2), _axis(w.t, 0.6, H * 0.32, 0.34), 0)
	kit.box("concrete_dk", Vector3(0, H + 0.08, 0), _axis(w0.t, L + 0.2, 0.18, th + 0.36), 0)
	var m := int(L / 3.8)
	var sag := []
	for i in m + 1:
		var c := w0.t * (-L * 0.5 + i * L / m) + Vector3(0, H + 0.15, 0)
		var lean := rng.randf_range(-0.08, 0.08)
		var A := c + Vector3(0, 0.55, 0) + w0.t * lean
		var B := A + w0.n * 0.34 + Vector3(0, 0.34, 0)
		DreamFacade._rod(k, c, A, 0.022, "rust", 4)
		DreamFacade._rod(k, A, B, 0.018, "rust", 4)
		sag.append([A, A.lerp(B, 0.5), B])
	for i in m:
		if rng.randf() < 0.12:
			continue      # (cut, once, and never mended)
		for q in 3:
			if rng.randf() < 0.08:
				continue
			var mid: Vector3 = (sag[i][q] as Vector3).lerp(sag[i + 1][q], 0.5) - Vector3(0, rng.randf_range(0.02, 0.12), 0)
			DreamFacade._rod(k, sag[i][q], mid, 0.007, "rust", 3)
			DreamFacade._rod(k, mid, sag[i + 1][q], 0.007, "rust", 3)

# ---------------------------------------------------------------- what's left of a wall that's come down
# its top broken off ragged, the bars in it bent over, and the rest of it lying at its foot (one side does the top)
static func _loose(kit: Frontier.Kit, w: Dictionary, O: Vector3, rng: RandomNumberGenerator) -> void:
	var W := Wall.new(w, O)
	if float(w.n[0]) + float(w.n[1]) < 0.0 or W.length() < 1.8:
		return
	var m: String = {"concrete": "concrete", "tin": "rust", "brick": "brick", "plaster": "plaster_old", "plank": "plank"}.get(W.m, "concrete")
	var n := maxi(4, int(W.length() / 0.42))
	var hs := PackedFloat32Array()
	var up := 1.0
	for i in n + 1:
		# high at one end, gone in the middle, never level
		var u := float(i) / n
		var a := absf(u - (0.62 if rng.seed % 2 == 0 else 0.35)) * 1.5
		up = clampf(up + rng.randf_range(-0.4, 0.4), 0.2, 1.0)
		hs.append(maxf(0.0, a * up * 1.5 + rng.randf_range(-0.12, 0.18)))
	var th := 0.36
	var s = kit._s(m)
	var C := Color.WHITE
	for i in n:
		var a := W.s0 + W.length() * i / n
		var b := W.s0 + W.length() * (i + 1) / n
		var ya := W.h - 0.05 + hs[i]
		var yb := W.h - 0.05 + (hs[i + 1] if rng.randf() < 0.6 else hs[i])
		for sd: Array in [[0.0, W.n], [-th, -W.n]]:
			var p0 := W.at(a, W.h - 0.06, sd[0])
			var p1 := W.at(b, W.h - 0.06, sd[0])
			var p2 := W.at(b, yb, sd[0])
			var p3 := W.at(a, ya, sd[0])
			kit._t(s, p0, p1, p2, sd[1], sd[1], sd[1], C, C, C)
			kit._t(s, p0, p2, p3, sd[1], sd[1], sd[1], C, C, C)
		var t0 := W.at(a, ya, 0.0)
		var t1 := W.at(b, yb, 0.0)
		var t2 := W.at(b, yb, -th)
		var t3 := W.at(a, ya, -th)
		var tn := (Vector3.UP - W.t * ((yb - ya) / (b - a))).normalized()
		kit._t(s, t0, t1, t2, tn, tn, tn, C, C, C)
		kit._t(s, t0, t2, t3, tn, tn, tn, C, C, C)
		# the ends of each step
		for e in [[a, ya, (W.h - 0.06), -W.t], [b, yb, (W.h - 0.06), W.t]]:
			var q0 := W.at(e[0], e[2], 0.0)
			var q1 := W.at(e[0], e[2], -th)
			var q2 := W.at(e[0], e[1], -th)
			var q3 := W.at(e[0], e[1], 0.0)
			kit._t(s, q0, q1, q2, e[3], e[3], e[3], C, C, C)
			kit._t(s, q0, q2, q3, e[3], e[3], e[3], C, C, C)
		if m == "concrete" and rng.randf() < 0.35:
			var r0 := W.at((a + b) * 0.5, minf(ya, yb) - 0.05, -th * 0.5)
			var r1 := r0 + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.25, 0.6), rng.randf_range(-0.1, 0.1))
			DreamFacade._rod(kit, r0, r1, 0.011, "rust", 4)
			DreamFacade._rod(kit, r1, r1 + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.05, 0.2), rng.randf_range(-0.3, 0.3)), 0.011, "rust", 4)
	# the rest of it, at the foot, both sides
	for i in int(W.length() * 5.0):
		var out := rng.randf_range(0.12, 1.3) * (1.0 if rng.randf() < 0.6 else -1.0)
		if out < 0.0:
			out -= th
		var p := W.at(rng.randf_range(W.s0, W.s1), 0.0, out)
		var gy := Game.height(p.x + O.x, p.z + O.z) - O.y
		if absf(gy) > 0.8:
			continue
		var sz := rng.randf_range(0.09, 0.34) * (1.15 - absf(out) * 0.45)
		if sz < 0.05:
			continue
		var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
		kit.box(m, Vector3(p.x, gy + sz * 0.22, p.z), Vector3(sz * rng.randf_range(0.8, 1.7), sz * rng.randf_range(0.5, 0.8), sz), 0, bs)
