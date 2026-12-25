# What's in 1923's shops, and the houses between them (build 107). The shelves held coloured blocks and Market Street's
# six shops were bare rooms with a slab across them. Goods are tins with labels, bottles, jars, books, hat boxes, loaves;
# and each of the six is fitted out as the business it is.
class_name DreamFit

const DARK := "mahogany"

# four things for sale in a row, 1.68 m of them (or one, 0.42), made once for each trade and copied
static var _rows := {}
static func row_of(trade: String, pal: Array, n: int, v: int) -> Frontier.Kit:
	var key := "%s|%d|%d" % [trade, n, v]
	if not _rows.has(key):
		var q := Dream.kit()
		var r := RandomNumberGenerator.new()
		r.seed = hash(key)
		for i in n:
			if r.randf() < 0.88:
				good(q, trade, pal[r.randi() % pal.size()], Vector3((i - (n - 1) * 0.5) * 0.42, 0, 0), 0.32, r.randf_range(0.22, 0.38), r, Vector3(0, 0, 1))
		_rows[key] = q
	return _rows[key]
# a shelf of L metres of it, its middle at p, facing f
static func shelf(k: Frontier.Kit, trade: String, pal: Array, p: Vector3, L: float, f: Vector3, r: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, atan2(f.x, f.z))
	var n := int(L / 0.42)
	var x := -(n * 0.42) * 0.5
	while n > 0:
		var c := 4 if n >= 4 else 1
		k.stamp(row_of(trade, pal, c, r.randi() % (3 if c == 4 else 4)), Transform3D(b, p + b * Vector3(x + c * 0.21, 0, 0)))
		x += c * 0.42
		n -= c

# a tin: round its side and its lid, no more; a label: one flat piece
static func tin(k: Frontier.Kit, m: String, c: Vector3, rr: float, h: float, lid := true) -> void:
	var s = k._s(m)
	var w := Color.WHITE
	for i in 7:
		var d0 := Vector3(cos(i * TAU / 7.0), 0, sin(i * TAU / 7.0))
		var d1 := Vector3(cos((i + 1) * TAU / 7.0), 0, sin((i + 1) * TAU / 7.0))
		var up := Vector3(0, h, 0)
		k._t(s, c + d0 * rr, c + d1 * rr + up, c + d1 * rr, d0, d1, d1, w, w, w)
		k._t(s, c + d0 * rr, c + d0 * rr + up, c + d1 * rr + up, d0, d0, d1, w, w, w)
		if lid:
			k._t(s, c + d0 * rr + up, c + d1 * rr + up, c + up, Vector3.UP, Vector3.UP, Vector3.UP, w, w, w)
static func lab(k: Frontier.Kit, m: String, c: Vector3, b: Basis, w: float, h: float) -> void:
	var s = k._s(m)
	var x := b * Vector3(w * 0.5, 0, 0)
	var y := Vector3(0, h * 0.5, 0)
	var n := b * Vector3.BACK
	var q := Color.WHITE
	k._t(s, c - x - y, c - x + y, c + x + y, n, n, n, q, q, q)
	k._t(s, c - x - y, c + x + y, c + x - y, n, n, n, q, q, q)

# one thing for sale, standing at p: about w wide, h tall; m its colour
static func good(k: Frontier.Kit, trade: String, m: String, p: Vector3, w: float, h: float, r: RandomNumberGenerator, face: Vector3) -> void:
	var yaw := atan2(face.x, face.z)
	var b := Basis(Vector3.UP, yaw)
	match trade:
		"BOOKS", "STATIONER", "THE MERIDIAN HERALD":
			var x := -w * 0.5
			while x < w * 0.42:
				var t := r.randf_range(0.03, 0.06)
				var hh := minf(h, r.randf_range(0.2, 0.31))
				k.box(["maroon", "navy", "green_paint", "enam_brown", "cream", "enam_buff"][r.randi() % 6], p + b * Vector3(x + t * 0.5, hh * 0.5, 0), Vector3(t * 0.92, hh, 0.2), 0, b)
				if r.randf() < 0.5:
					lab(k, "brass", p + b * Vector3(x + t * 0.5, hh * 0.78, 0.103), b, t * 0.93, 0.012)
				x += t
		"MILLINERY", "HABERDASHER":
			var rr := minf(0.17, w * 0.5)
			k.cyl(m, p, rr, rr, h * 0.6, 14, 0)
			k.cyl("cream" if m != "cream" else "maroon", p + Vector3(0, h * 0.6, 0), rr * 1.05, rr * 1.05, 0.04, 14, 0)
			k.box("cloth_red" if m != "maroon" else "cream", p + b * Vector3(0, h * 0.3, rr), Vector3(0.05, h * 0.6, 0.02), 0, b)
		"BAKERY":
			for i in 2:
				var c := p + b * Vector3((i - 0.5) * w * 0.5, 0.07, 0)
				k.lathe(c + b * Vector3(0, 0, -0.14), b * Basis(Vector3.RIGHT, PI * 0.5), [[0.0, 0.0, "ochre"], [0.055, 0.03, "ochre"], [0.07, 0.14, "earth"], [0.055, 0.25, "ochre"], [0.0, 0.28, "ochre"]], 9)
		"DRUGS & SODA", "WATCHES & CLOCKS", "SAL":
			for i in 3:
				var c := p + b * Vector3((i - 1) * w * 0.33, 0, r.randf_range(-0.03, 0.03))
				var bh := h * r.randf_range(0.6, 0.95)
				var gm: String = [m, "glass_green", "enam_brown", "enam_navy"][r.randi() % 4]
				k.lathe(c, Basis(), [[0.041, 0.0, gm], [0.041, bh * 0.56, gm], [0.016, bh * 0.77, gm], [0.018, bh, gm], [0.0, bh, gm]], 6)
				lab(k, "cream", c + b * Vector3(0, bh * 0.3, 0.044), b, 0.05, bh * 0.28)
		"SHOES REPAIRED", "TAILOR", "DRY GOODS":
			if trade == "SHOES REPAIRED" or r.randf() < 0.4:
				for i in 2 if h > 0.25 else 1:
					k.box(m, p + Vector3(0, h * (0.25 + i * 0.5), 0), Vector3(w, h * 0.46, 0.24), 0, b)
					lab(k, "cream", p + b * Vector3(0, h * (0.25 + i * 0.5), 0.123), b, w * 0.4, h * 0.22)
			else:
				# folded cloth, a pile of it
				for i in 4:
					k.box(["navy", "cream", "maroon", "plank_v", "enam_green", "cloth_white"][r.randi() % 6], p + Vector3(r.randf_range(-0.01, 0.01), h * (i + 0.5) / 4.0, 0), Vector3(w, h / 4.4, 0.25), 0, b)
		_:
			var q := r.randf()
			if q < 0.5:
				# tins, one on another, a label round each
				var rr := minf(0.075, w * 0.26)
				for i in 2:
					for j in 2 if h > 0.26 else 1:
						var c := p + b * Vector3((i - 0.5) * rr * 2.3, j * 0.15, 0)
						tin(k, m, c, rr, 0.145)
						tin(k, "cream", c + Vector3(0, 0.045, 0), rr * 1.03, 0.05, false)
			elif q < 0.72:
				for i in 2:
					var c := p + b * Vector3((i - 0.5) * w * 0.45, 0, 0)
					k.lathe(c, Basis(), [[0.055, 0.0, m], [0.056, h * 0.6, m], [0.035, h * 0.72, m], [0.045, h * 0.76, "brass"], [0.0, h * 0.86, "brass"]], 6)
			else:
				k.box(m, p + Vector3(0, h * 0.5, 0), Vector3(w * 0.9, h, 0.22), 0, b)
				lab(k, "cream", p + b * Vector3(0, h * 0.55, 0.112), b, w * 0.62, h * 0.4)
				lab(k, "cloth_red", p + b * Vector3(0, h * 0.55, 0.115), b, w * 0.5, 0.02)

# fruit in a crate: round, heaped
static func fruit(k: Frontier.Kit, p: Vector3, w: float, d: float, m: String, r: RandomNumberGenerator) -> void:
	for i in 11:
		var q := p + Vector3(r.randf_range(-w, w) * 0.42, r.randf_range(0.0, 0.05), r.randf_range(-d, d) * 0.42)
		var s := 0.052
		k.lathe(q, Basis(), [[0.0, 0.0, m], [s * 0.8, s * 0.35, m], [s, s, m], [s * 0.75, s * 1.65, m], [s * 0.1, s * 1.85, m]], 6)

# a door's leaf, hung from x 0 to w, h high, both faces dressed: stiles and rails, raised panels, glass in its upper half
# if it's a shop's, a brass knob on its plate, a kick plate
static func leaf(k: Frontier.Kit, w: float, h: float, mat: String, glazed: bool, sg := 1.0) -> void:
	var X := func(x: float) -> float: return x * sg
	var cx := w * 0.5
	var th := 0.05
	for sx: float in [0.075, w - 0.075]:
		k.box(mat, Vector3(X.call(sx), h * 0.5, 0), Vector3(0.13, h, th), 0)
	var rails := [0.13, h * 0.42, h - 0.08] if glazed else [0.13, h * 0.42, h * 0.76, h - 0.08]
	for i in rails.size():
		var rh: float = 0.26 if i == 0 else (0.2 if i == 1 else 0.15)
		k.box(mat, Vector3(X.call(cx), rails[i], 0), Vector3(w - 0.27, rh, th), 0)
	for i in rails.size() - 1:
		var y0: float = float(rails[i]) + (0.13 if i == 0 else (0.1 if i == 1 else 0.075))
		var y1: float = float(rails[i + 1]) - (0.1 if i + 1 == 1 else 0.075)
		var pw := w - 0.28
		if glazed and i == 1:
			k.box("glass_clear", Vector3(X.call(cx), (y0 + y1) * 0.5, 0), Vector3(pw, y1 - y0, 0.012), 0)
			for z: float in [-0.022, 0.022]:
				for e in [[0.0, (y1 - y0) * 0.5 - 0.012, pw, 0.024], [0.0, -(y1 - y0) * 0.5 + 0.012, pw, 0.024], [pw * 0.5 - 0.012, 0.0, 0.024, y1 - y0], [-pw * 0.5 + 0.012, 0.0, 0.024, y1 - y0]]:
					k.box(mat, Vector3(X.call(cx + float(e[0])), (y0 + y1) * 0.5 + float(e[1]), z), Vector3(e[2], e[3], 0.02), 0)
			continue
		var n := 2
		for j in n:
			var px := cx + (j - 0.5) * pw * 0.5
			k.box(mat, Vector3(X.call(px), (y0 + y1) * 0.5, 0), Vector3(pw * 0.5, y1 - y0, 0.018), 0)
			k.box(mat, Vector3(X.call(px), (y0 + y1) * 0.5, 0), Vector3(pw * 0.5 - 0.15, y1 - y0 - 0.12, 0.036), 0)
		k.box(mat, Vector3(X.call(cx), (y0 + y1) * 0.5, 0), Vector3(0.09, y1 - y0, th), 0)
	for z: float in [-1.0, 1.0]:
		k.box("brass", Vector3(X.call(w - 0.075), h * 0.44, z * 0.029), Vector3(0.05, 0.2, 0.008), 0)
		k.lathe(Vector3(X.call(w - 0.075), h * 0.45, z * 0.03), Basis(Vector3.RIGHT, z * PI * 0.5), [[0.012, 0.0, "brass"], [0.012, 0.03, "brass"], [0.032, 0.045, "brass"], [0.03, 0.065, "brass"], [0.0, 0.075, "brass"]], 10)
		k.box("brass", Vector3(X.call(cx), 0.12, z * 0.027), Vector3(w - 0.12, 0.17, 0.006), 0)

static func _pane(k: Frontier.Kit, c: Vector3, sz: Vector3, col := 2) -> void:
	k.box(DARK, c, sz, col)

# a counter with a panelled front (toward -z), a brass rail at its foot
static func counter(k: Frontier.Kit, cx: float, z: float, w: float, top: String) -> void:
	k.box(DARK, Vector3(cx, 0.75, z), Vector3(w, 1.1, 0.66), 2)
	k.box(top, Vector3(cx, 1.325, z), Vector3(w + 0.12, 0.05, 0.82), 0)
	k.box(DARK, Vector3(cx, 1.26, z), Vector3(w + 0.06, 0.05, 0.74), 0)
	k.box(DARK, Vector3(cx, 0.3, z), Vector3(w + 0.05, 0.14, 0.74), 0)
	var n := maxi(2, int(w / 1.1))
	for i in n:
		var x := cx - w * 0.5 + (i + 0.5) * w / n
		for e in [[0.0, 0.27, w / n - 0.24, 0.05], [0.0, -0.27, w / n - 0.24, 0.05], [w / n * 0.5 - 0.14, 0.0, 0.05, 0.58], [-(w / n * 0.5 - 0.14), 0.0, 0.05, 0.58]]:
			k.box("oak", Vector3(x + float(e[0]), 0.8 + float(e[1]), z - 0.34), Vector3(e[2], e[3], 0.03), 0)
	DreamFacade._rod(k, Vector3(cx - w * 0.5, 0.42, z - 0.52), Vector3(cx + w * 0.5, 0.42, z - 0.52), 0.025, "brass", 6)

# the wall behind the counter: a tall dresser, shelves of it stocked
static func dresser(k: Frontier.Kit, x0: float, x1: float, z: float, trade: String, pal: Array, r: RandomNumberGenerator) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	k.box(DARK, Vector3(cx, 1.65, z + 0.2), Vector3(w, 2.9, 0.06), 0)
	k.shape(Vector3(cx, 1.6, z), Vector3(w, 2.8, 0.45))
	k.box(DARK, Vector3(cx, 0.55, z), Vector3(w, 0.7, 0.44), 0)
	k.box("oak", Vector3(cx, 0.93, z - 0.02), Vector3(w + 0.06, 0.05, 0.52), 0)
	k.box(DARK, Vector3(cx, 3.1, z - 0.04), Vector3(w + 0.14, 0.12, 0.6), 0)
	k.box(DARK, Vector3(cx, 3.0, z - 0.01), Vector3(w + 0.04, 0.12, 0.5), 0)
	var n := maxi(1, int(roundf(w / 1.3)))
	for i in n + 1:
		k.box(DARK, Vector3(x0 + i * w / n, 1.95, z), Vector3(0.06, 2.1, 0.42), 0)
	for i in n:
		for j in 2:
			k.box("oak", Vector3(x0 + (i + 0.5) * w / n, 0.42 + j * 0.28, z - 0.225), Vector3(w / n - 0.12, 0.23, 0.02), 0)
			k.cyl("brass", Vector3(x0 + (i + 0.5) * w / n, 0.42 + j * 0.28, z - 0.235), 0.02, 0.02, 0.03, 8, 0, Basis(Vector3.RIGHT, -PI * 0.5))
	for sy: float in [1.42, 1.94, 2.46]:
		k.box("oak", Vector3(cx, sy, z), Vector3(w, 0.03, 0.4), 0)
	for sy: float in [0.955, 1.435, 1.955, 2.475]:
		shelf(k, trade, pal, Vector3(cx, sy, z - 0.02), w - 0.3, Vector3(0, 0, -1), r)

static func armchair(k: Frontier.Kit, p: Vector3, yaw: float, m: String) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box(m, p + b * Vector3(0, 0.32, 0), Vector3(0.62, 0.22, 0.62), 0, b)
	k.box(m, p + b * Vector3(0, 0.46, 0.03), Vector3(0.54, 0.12, 0.56), 0, b)
	k.box(m, p + b * Vector3(0, 0.76, -0.3), Vector3(0.72, 0.66, 0.16), 0, b * Basis(Vector3.RIGHT, -0.16))
	for s: float in [-0.37, 0.37]:
		k.box(m, p + b * Vector3(s, 0.42, 0.0), Vector3(0.14, 0.42, 0.66), 0, b)
		k.cyl(m, p + b * Vector3(s, 0.64, -0.33), 0.09, 0.09, 0.68, 10, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
		for e: float in [-0.27, 0.27]:
			k.cyl(DARK, p + b * Vector3(s * 0.85, 0.0, e), 0.02, 0.03, 0.21, 6, 0)
	k.shape(p + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.75), b)

static func piano(k: Frontier.Kit, p: Vector3, yaw: float, m: String) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box(m, p + b * Vector3(0, 0.62, -0.1), Vector3(1.5, 1.22, 0.36), 2, b)
	k.box(m, p + b * Vector3(0, 1.25, -0.09), Vector3(1.58, 0.05, 0.44), 0, b)
	k.box(m, p + b * Vector3(0, 0.68, 0.2), Vector3(1.5, 0.1, 0.34), 0, b)
	k.box("enam_cream", p + b * Vector3(0, 0.745, 0.24), Vector3(1.28, 0.025, 0.15), 0, b)
	for i in 25:
		if i % 7 in [2, 6]:
			continue
		k.box("black", p + b * Vector3(-0.62 + i * 0.0505, 0.765, 0.2), Vector3(0.02, 0.025, 0.09), 0, b)
	for s: float in [-0.7, 0.7]:
		k.box(m, p + b * Vector3(s, 0.32, 0.28), Vector3(0.08, 0.64, 0.1), 0, b)
		k.box(m, p + b * Vector3(s, 0.76, 0.18), Vector3(0.09, 0.14, 0.38), 0, b)
	k.box("cream", p + b * Vector3(0, 0.98, 0.12), Vector3(0.42, 0.28, 0.01), 0, b * Basis(Vector3.RIGHT, -0.2))
	for s: float in [-0.08, 0.08]:
		k.box("brass", p + b * Vector3(s, 0.05, 0.22), Vector3(0.05, 0.02, 0.16), 0, b)
	k.cyl(DARK, p + b * Vector3(0, 0, 0.75), 0.17, 0.05, 0.4, 10, 0)
	k.cyl("cloth_red", p + b * Vector3(0, 0.42, 0.75), 0.2, 0.2, 0.09, 14, 0)

static func gramophone(k: Frontier.Kit, p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box("oak", p + Vector3(0, 0.11, 0), Vector3(0.38, 0.2, 0.38), 0, b)
	k.cyl("black", p + Vector3(0, 0.22, 0), 0.15, 0.15, 0.012, 18, 0)
	k.cyl("cloth_red", p + Vector3(0, 0.232, 0), 0.05, 0.05, 0.003, 12, 0)
	DreamFacade._rod(k, p + b * Vector3(0, 0.2, -0.19), p + b * Vector3(0, 0.5, -0.17), 0.02, "brass", 6)
	k.lathe(p + b * Vector3(0, 0.5, -0.17), b * Basis(Vector3.RIGHT, 0.95), [[0.02, 0.0, "brass"], [0.035, 0.12, "brass"], [0.07, 0.26, "brass"], [0.15, 0.4, "brass"], [0.28, 0.5, "brass"], [0.31, 0.51, "brass"], [0.26, 0.5, "enam_red"], [0.13, 0.4, "enam_red"], [0.05, 0.24, "enam_red"], [0.0, 0.1, "dark"]], 14)

static func palm(k: Frontier.Kit, p: Vector3, fk: Frontier.Kit, r: RandomNumberGenerator) -> void:
	k.lathe(p, Basis(), [[0.16, 0.0, "enam_navy"], [0.24, 0.12, "enam_navy"], [0.26, 0.34, "enam_navy"], [0.2, 0.42, "enam_navy"], [0.24, 0.46, "enam_white"], [0.2, 0.44, "soil"], [0.0, 0.42, "soil"]], 14)
	for i in 22:
		var a := i * 2.4
		var up := 1.7 - i * 0.055
		var o := Vector3(cos(a), 0, sin(a))
		DreamFlora.leaf(fk, p + Vector3(0, 0.42, 0), o * 0.55 + Vector3(0, up, 0), r.randf_range(0.9, 1.35), 0.11, 1.0, DreamFlora.LEAF, 0.2)

static func fit(dream: Dream, k: Frontier.Kit, sname: String, x0: float, x1: float, zf: float, zb: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var r := RandomNumberGenerator.new()
	r.seed = hash(sname)
	var L := x0 + 0.35
	var R := x1 - 0.35
	var y := 0.25
	var cz := zf + 8.0
	# a runner from the door
	k.box("cloth_red" if not sname.begins_with("SAL") else "enam_black", Vector3(cx, y + 0.008, zf + 4.2), Vector3(1.5, 0.012, 6.4), 0)
	var side := func(trade: String, pal: Array, left: bool, z0: float, z1: float) -> void:
		# shelves up a side wall, from z0 to z1, on brackets
		var x: float = L + 0.2 if left else R - 0.2
		var f := Vector3(1 if left else -1, 0, 0)
		for sy: float in [1.0, 1.55, 2.1, 2.65]:
			k.box("oak", Vector3(x, sy, (z0 + z1) * 0.5), Vector3(0.4, 0.035, z1 - z0), 0)
			shelf(k, trade, pal, Vector3(x, sy + 0.018, (z0 + z1) * 0.5), z1 - z0 - 0.1, f, r)
		for z: float in [z0, z1]:
			k.box(DARK, Vector3(x, 1.5, z), Vector3(0.42, 2.6, 0.05), 0)
		k.box(DARK, Vector3(x, 0.55, (z0 + z1) * 0.5), Vector3(0.44, 0.85, z1 - z0), 2)
	match sname.left(3):
		"THE":
			# the Herald: a flat-bed press, a type case, editors' desks, stacks of the late final
			counter(k, cx, cz, w - 2.4, "oak")
			dresser(k, x0 + 0.6, x1 - 0.6, zb - 0.45, "THE MERIDIAN HERALD", ["cream"], r)
			var p := Vector3(L + 1.9, y, zf + 4.4)
			k.box("enam_black", p + Vector3(0, 0.5, 0), Vector3(1.5, 0.9, 2.8), 2)
			k.box("steel", p + Vector3(0, 0.98, 0), Vector3(1.3, 0.06, 2.6), 0)
			for s: float in [-0.82, 0.82]:
				k.box("enam_black", p + Vector3(s, 0.95, 0.1), Vector3(0.12, 1.7, 0.7), 0)
				k.cyl("enam_red", p + Vector3(s * 1.12, 1.25, 0.1), 0.5, 0.5, 0.05, 20, 0, Basis(Vector3.BACK, PI * 0.5))
				k.cyl("enam_black", p + Vector3(s * 1.16, 1.25, 0.1), 0.42, 0.42, 0.07, 20, 0, Basis(Vector3.BACK, PI * 0.5))
			for q in [[1.32, 0.1, 0.33, "steel"], [1.75, 0.34, 0.12, "enam_black"], [1.7, -0.2, 0.1, "brass"]]:
				k.cyl(q[3], p + Vector3(0.75, q[0], q[1]), q[2], q[2], 1.5, 18, 0, Basis(Vector3.BACK, PI * 0.5))
			k.box("cream", p + Vector3(0, 1.03, 1.0), Vector3(0.9, 0.05, 0.6), 0)
			for i in 3:
				var t := Vector3(R - 1.0, y, zf + 1.8 + i * 1.9)
				k.box("oak", t + Vector3(0, 0.74, 0), Vector3(1.3, 0.05, 0.75), 2)
				for s: float in [-0.5, 0.5]:
					k.box("oak", t + Vector3(s, 0.37, 0), Vector3(0.28, 0.72, 0.68), 0)
				# a typewriter, a green-shaded lamp, copy paper
				k.box("black", t + Vector3(-0.1, 0.82, 0), Vector3(0.3, 0.12, 0.3), 0)
				k.cyl("black", t + Vector3(-0.27, 0.92, 0.09), 0.03, 0.03, 0.34, 8, 0, Basis(Vector3.BACK, -PI * 0.5))
				k.box("cream", t + Vector3(-0.1, 1.0, 0.09), Vector3(0.21, 0.2, 0.004), 0)
				k.cyl("brass", t + Vector3(0.45, 0.76, 0.2), 0.07, 0.015, 0.3, 8, 0)
				k.cyl("enam_green", t + Vector3(0.33, 1.05, 0.2), 0.07, 0.07, 0.26, 10, 0, Basis(Vector3.BACK, -PI * 0.5))
				k.box("cream", t + Vector3(0.28, 0.78, -0.18), Vector3(0.24, 0.04, 0.3), 0)
			for i in 4:
				for j in 2 + i % 2:
					k.box("cream", Vector3(L + 0.6 + (i % 2) * 0.75, y + 0.14 + j * 0.28, zf + 0.9 + int(i / 2) * 0.55), Vector3(0.62, 0.26, 0.42), 0)
					k.box("hide", Vector3(L + 0.6 + (i % 2) * 0.75, y + 0.14 + j * 0.28, zf + 0.9 + int(i / 2) * 0.55), Vector3(0.64, 0.268, 0.02), 0)
		"PEL":
			# toys: shelves of them, a rocking horse, a doll's house, a train on its ring of track
			counter(k, cx, cz, w - 2.4, "oak")
			dresser(k, x0 + 0.6, x1 - 0.6, zb - 0.45, "TOYS", ["enam_red", "enam_navy", "ochre", "enam_green"], r)
			side.call("TOYS", ["enam_red", "ochre", "enam_navy", "enam_white"], true, zf + 1.2, zf + 7.2)
			side.call("TOYS", ["enam_green", "enam_red", "ochre"], false, zf + 3.6, zf + 7.2)
			var h := Vector3(R - 1.3, y, zf + 1.9)
			for s: float in [-0.17, 0.17]:
				for i in 8:
					var a := lerpf(-0.75, 0.75, i / 8.0)
					var c := lerpf(-0.75, 0.75, (i + 1) / 8.0)
					DreamFacade._rod(k, h + Vector3(s, 0.75 - cos(a) * 0.72, sin(a) * 0.95), h + Vector3(s, 0.75 - cos(c) * 0.72, sin(c) * 0.95), 0.028, "enam_red", 6)
				for e: float in [-0.28, 0.3]:
					DreamFacade._rod(k, h + Vector3(s, 0.13, e * 1.6), h + Vector3(s * 0.6, 0.55, e), 0.04, "enam_white", 7)
			k.lathe(h + Vector3(0, 0.62, -0.42), Basis(Vector3.RIGHT, PI * 0.5), [[0.0, 0.0, "enam_white"], [0.13, 0.05, "enam_white"], [0.15, 0.3, "enam_white"], [0.13, 0.5, "enam_white"], [0.16, 0.72, "enam_white"], [0.09, 0.84, "enam_white"], [0.0, 0.86, "enam_white"]], 12)
			k.box("enam_white", h + Vector3(0, 0.88, 0.4), Vector3(0.13, 0.5, 0.2), 0, Basis(Vector3.RIGHT, 0.35))
			k.box("enam_white", h + Vector3(0, 1.1, 0.56), Vector3(0.12, 0.15, 0.34), 0, Basis(Vector3.RIGHT, 0.5))
			k.box("enam_red", h + Vector3(0, 0.79, 0.0), Vector3(0.24, 0.06, 0.3), 0)
			k.box("hide", h + Vector3(0, 0.98, 0.32), Vector3(0.05, 0.42, 0.08), 0, Basis(Vector3.RIGHT, 0.35))
			var t := Vector3(cx + 2.2, y, zf + 4.6)
			k.box(DARK, t + Vector3(0, 0.6, 0), Vector3(1.7, 0.05, 1.7), 2)
			for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				k.cyl(DARK, t + Vector3(s[0] * 0.75, 0, s[1] * 0.75), 0.03, 0.04, 0.6, 7, 0)
			for i in 20:
				var a := i * TAU / 20.0
				k.box("oak", t + Vector3(cos(a) * 0.66, 0.632, sin(a) * 0.66), Vector3(0.16, 0.01, 0.03), 0, Basis(Vector3.UP, -a))
			for i in 4:
				var a := i * 0.31
				k.box(["black", "enam_red", "enam_red", "enam_green"][i], t + Vector3(cos(a) * 0.66, 0.7, sin(a) * 0.66), Vector3(0.09, 0.1, 0.17), 0, Basis(Vector3.UP, -a))
			k.cyl("black", t + Vector3(0.66, 0.74, -0.05), 0.02, 0.03, 0.09, 8, 0)
			k.box("enam_buff", t + Vector3(-0.05, 0.84, 0.05), Vector3(0.6, 0.42, 0.4), 0)
			k.prism("enam_red", t + Vector3(-0.05, 1.05, 0.05), 0.7, 0.24, 0.46)
			for i in 2:
				k.box("enam_white", t + Vector3(-0.22 + i * 0.34, 0.86, -0.155), Vector3(0.12, 0.16, 0.01), 0)
			for i in 5:
				var c := Vector3(cx - 2.6 + i * 1.3, 3.1, zf + 2.6 + (i % 2) * 1.2)
				k.box(["enam_red", "ochre", "enam_navy", "enam_white", "enam_green"][i], c, Vector3(0.5, 0.5, 0.01), 0, Basis(Vector3.UP, 0.4 * i) * Basis(Vector3.BACK, PI * 0.25))
				DreamFacade._rod(k, c + Vector3(0, 0.35, 0), Vector3(c.x, 3.96, c.z), 0.004, "hide", 3)
		"SAL":
			# the barber's: two chairs, a long looking-glass over a marble shelf, bottles, a row of waiting chairs, the pole
			counter(k, cx + 2.2, cz, w - 6.8, "limestone")
			k.box(DARK, Vector3(L + 0.25, 1.1, zf + 4.4), Vector3(0.42, 0.06, 5.2), 0)
			k.box("limestone", Vector3(L + 0.25, 1.15, zf + 4.4), Vector3(0.46, 0.05, 5.3), 0)
			k.box(DARK, Vector3(L + 0.06, 2.1, zf + 4.4), Vector3(0.06, 1.6, 5.3), 0)
			for i in 2:
				var z := zf + 3.1 + i * 2.5
				k.box("steel", Vector3(L + 0.1, 2.05, z), Vector3(0.03, 1.3, 1.9), 0)
				k.lathe(Vector3(L + 0.26, 1.17, z), Basis(), [[0.0, 0.0, "enam_white"], [0.17, 0.0, "enam_white"], [0.19, 0.06, "enam_white"], [0.15, 0.03, "enam_white"], [0.0, 0.02, "enam_white"]], 14)
				for j in 4:
					good(k, "SAL", ["enam_white", "brass", "enam_green", "enam_red"][j], Vector3(L + 0.24, 1.175, z - 0.95 + j * 0.2 + (0.95 if j > 1 else 0.0)), 0.18, 0.26, r, Vector3(1, 0, 0))
				# the chair: white iron, red leather, a footrest
				var c := Vector3(L + 1.75, y, z)
				k.lathe(c, Basis(), [[0.36, 0.0, "enam_white"], [0.36, 0.05, "enam_white"], [0.13, 0.1, "enam_white"], [0.1, 0.42, "steel"], [0.28, 0.48, "enam_white"]], 16)
				k.box("cloth_red", c + Vector3(0, 0.56, 0), Vector3(0.6, 0.16, 0.58), 0)
				k.box("cloth_red", c + Vector3(0.33, 0.98, 0), Vector3(0.12, 0.72, 0.54), 0, Basis(Vector3.BACK, -0.24))
				k.box("cloth_red", c + Vector3(0.45, 1.45, 0), Vector3(0.09, 0.18, 0.26), 0, Basis(Vector3.BACK, -0.24))
				for s: float in [-0.35, 0.35]:
					k.box("enam_white", c + Vector3(0.0, 0.72, s), Vector3(0.52, 0.3, 0.05), 0)
					k.box("cloth_red", c + Vector3(0.0, 0.89, s), Vector3(0.52, 0.05, 0.1), 0)
				k.box("enam_white", c + Vector3(-0.52, 0.24, 0), Vector3(0.07, 0.52, 0.34), 0, Basis(Vector3.BACK, 0.6))
				k.box("steel", c + Vector3(-0.64, 0.1, 0), Vector3(0.24, 0.03, 0.38), 0)
				k.shape(c + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.75))
			for i in 4:
				var c := Vector3(R - 0.4, y, zf + 2.0 + i * 0.95)
				k.box("oak", c + Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.42), 2)
				k.box("oak", c + Vector3(0.2, 0.78, 0), Vector3(0.04, 0.5, 0.42), 0)
				for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					k.cyl("oak", c + Vector3(s[0] * 0.17, 0, s[1] * 0.17), 0.018, 0.022, 0.45, 6, 0)
			dresser(k, x0 + 7.2, x1 - 0.6, zb - 0.45, "SAL", ["enam_white", "glass_green", "enam_red"], r)
			# red, white and blue, turning for nobody
			var bp := Vector3(x1 - 0.85, 1.35, zf - 0.55)
			k.cyl("enam_white", bp, 0.09, 0.09, 1.1, 16, 0)
			for i in 26:
				var a := i * 0.5
				for e in 2:
					k.box(["enam_red", "enam_navy"][e], bp + Vector3(cos(a + e * PI) * 0.088, 0.02 + i * 0.041, sin(a + e * PI) * 0.088), Vector3(0.012, 0.075, 0.062), 0, Basis(Vector3.UP, -a - e * PI))
			for yy: float in [-0.12, 1.1]:
				k.lathe(bp + Vector3(0, yy, 0), Basis(), [[0.0, 0.0, "brass"], [0.12, 0.02, "brass"], [0.12, 0.1, "brass"], [0.0, 0.13, "brass"]], 12)
			k.lathe(bp + Vector3(0, 1.22, 0), Basis(), [[0.05, 0.0, "enam_white"], [0.11, 0.08, "enam_white"], [0.09, 0.18, "enam_white"], [0.0, 0.22, "enam_white"]], 12)
			DreamFacade._rod(k, bp + Vector3(0, 1.15, 0), bp + Vector3(0, 1.15, 0.4), 0.02, "brass", 6)
			DreamFacade._rod(k, bp + Vector3(0, -0.05, 0), bp + Vector3(0, -0.05, 0.4), 0.02, "brass", 6)
		"GOL":
			# the pawnbroker's: a brass cage over the counter; clocks, fiddles, lamps, everybody's father's watch
			counter(k, cx, cz, w - 2.4, "oak")
			for i in int((w - 2.6) / 0.14):
				var x := cx - (w - 2.6) * 0.5 + i * 0.14
				if absf(x - cx) < 0.45:
					continue
				k.cyl("brass", Vector3(x, 1.35, cz), 0.01, 0.01, 1.15, 5, 0)
			for yy: float in [1.4, 2.5]:
				k.box("brass", Vector3(cx, yy, cz), Vector3(w - 2.5, 0.04, 0.04) if yy > 2.0 else Vector3(0.01, 0.01, 0.01), 0)
			dresser(k, x0 + 0.6, x1 - 2.0, zb - 0.45, "GOLD", ["brass", "steel", "enam_black", "enam_navy"], r)
			side.call("GOLD", ["brass", "enam_brown", "steel"], true, zf + 1.2, zf + 7.2)
			for i in 6:
				# fiddles and mandolins on the far wall
				var c := Vector3(R - 0.05, 1.9 + (i % 2) * 0.75, zf + 1.7 + i * 0.85)
				for q in [[-0.13, 0.15], [0.09, 0.12]]:
					k.cyl(["oak", "enam_brown", "mahogany"][i % 3], c + Vector3(-0.09, q[0], 0), q[1], q[1], 0.08, 14, 0, Basis(Vector3.BACK, -PI * 0.5))
				k.box("black", c + Vector3(-0.05, 0.36, 0), Vector3(0.03, 0.5, 0.04), 0)
				k.box("oak", c + Vector3(-0.05, 0.62, 0), Vector3(0.05, 0.12, 0.07), 0)
			var cs := Vector3(cx + 3.6, y, zf + 3.4)
			k.box(DARK, cs + Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.7), 2)
			k.box("glass_clear", cs + Vector3(0, 1.05, 0), Vector3(1.76, 0.28, 0.66), 0)
			k.box("cloth_red", cs + Vector3(0, 0.91, 0), Vector3(1.7, 0.02, 0.6), 0)
			for i in 12:
				k.cyl("brass", cs + Vector3(-0.75 + (i % 6) * 0.3, 0.925, -0.13 + int(i / 6) * 0.26), 0.04, 0.04, 0.012, 12, 0)
			for i in 3:
				var g := Vector3(cx + [-0.24, 0.24, 0.0][i], [2.95, 2.95, 2.55][i], zf - 1.1)
				k.lathe(g, Basis(), [[0.0, 0.0, "brass"], [0.12, 0.05, "brass"], [0.17, 0.17, "brass"], [0.12, 0.29, "brass"], [0.0, 0.34, "brass"]], 14)
				DreamFacade._rod(k, g + Vector3(0, 0.33, 0), Vector3(cx, 3.42, zf - 1.1), 0.012, "enam_black", 5)
			DreamFacade._rod(k, Vector3(cx, 3.42, zf - 1.15), Vector3(cx, 3.42, zf - 0.3), 0.025, "enam_black", 6)
		"HOT":
			# the Royale's lobby: the desk and its pigeonholes, a stair with a carpet, armchairs, a palm, a tall clock
			counter(k, cx, cz, w - 5.0, "limestone")
			k.box(DARK, Vector3(cx, 1.9, zb - 0.32), Vector3(5.0, 2.4, 0.1), 0)
			for i in 12:
				for j in 5:
					var c := Vector3(cx - 2.2 + i * 0.4, 1.15 + j * 0.42, zb - 0.42)
					k.box("dark", c, Vector3(0.32, 0.32, 0.03), 0)
					for e in [[0, 0.18, 0.4, 0.03], [0.19, 0, 0.03, 0.4]]:
						k.box("oak", c + Vector3(e[0], e[1], -0.05), Vector3(e[2], e[3], 0.14), 0)
					if r.randf() < 0.6:
						k.box("brass", c + Vector3(0, 0.02, -0.03), Vector3(0.03, 0.12, 0.02), 0)
					if r.randf() < 0.3:
						k.box("cream", c + Vector3(0.06, -0.08, -0.03), Vector3(0.18, 0.12, 0.01), 0, Basis(Vector3.BACK, 0.2))
			k.lathe(Vector3(cx + 1.2, 1.35, cz - 0.1), Basis(), [[0.07, 0.0, "brass"], [0.065, 0.03, "brass"], [0.03, 0.06, "brass"], [0.0, 0.075, "brass"]], 12)
			k.box("cream", Vector3(cx, 1.37, cz - 0.05), Vector3(0.5, 0.03, 0.34), 0)
			for i in 14:
				# up it goes, to the rooms nobody's seen
				var st := Vector3(R - 1.0, y + (i + 1) * 0.1, zf + 7.4 - i * 0.02)
				var zz := zf + 2.2 + i * 0.36
				k.box(DARK, Vector3(R - 0.85, y + (i + 1) * 0.12, zz), Vector3(1.6, (i + 1) * 0.24, 0.37), 0)
				k.box("cloth_red", Vector3(R - 0.85, y + (i + 1) * 0.24 + 0.006, zz), Vector3(1.0, 0.012, 0.37), 0)
				k.cyl("enam_white", Vector3(R - 1.6, y + (i + 1) * 0.24, zz), 0.02, 0.02, 0.85, 6, 0)
			k.shape(Vector3(R - 0.85, 1.6, zf + 4.9), Vector3(1.7, 3.0, 5.4))
			DreamFacade._rod(k, Vector3(R - 1.6, y + 1.1, zf + 2.1), Vector3(R - 1.6, y + 0.24 * 14 + 0.9, zf + 2.2 + 13 * 0.36), 0.035, DARK, 7)
			k.lathe(Vector3(R - 1.6, y, zf + 1.95), Basis(), [[0.11, 0.0, DARK], [0.11, 0.3, DARK], [0.07, 0.4, DARK], [0.07, 1.0, DARK], [0.12, 1.08, DARK], [0.12, 1.2, DARK], [0.0, 1.3, DARK]], 10)
			for q in [[L + 0.9, 1.6, 2.2], [L + 0.9, 3.6, 0.9], [L + 2.5, 2.6, -1.57]]:
				armchair(k, Vector3(q[0], y, zf + q[1]), q[2], "cloth_red")
			k.cyl(DARK, Vector3(L + 1.5, y, zf + 2.6), 0.05, 0.05, 0.55, 8, 0)
			k.cyl(DARK, Vector3(L + 1.5, y + 0.55, zf + 2.6), 0.36, 0.36, 0.04, 18, 0)
			palm(k, Vector3(L + 0.45, y, zf + 5.2), dream.flora_kit(Vector3(cx, 0, zf + 5.0)), r)
			palm(k, Vector3(L + 0.5, y, zf + 0.75), dream.flora_kit(Vector3(cx, 0, zf + 5.0)), r)
			_tall_clock(dream, k, Vector3(L + 0.3, y, zf + 6.6), Vector3(1, 0, 0))
		"RHO":
			# pianos, gramophones, a wall of records in their sleeves, sheet music
			counter(k, cx - 1.0, cz, w - 5.0, "oak")
			dresser(k, x0 + 0.6, x1 - 0.6, zb - 0.45, "BOOKS", ["enam_black"], r)
			piano(k, Vector3(L + 0.5, y, zf + 2.4), PI * 0.5, "enam_black")
			piano(k, Vector3(L + 0.5, y, zf + 5.2), PI * 0.5, "mahogany")
			piano(k, Vector3(R - 0.5, y, zf + 5.4), -PI * 0.5, "oak")
			for i in 2:
				var t := Vector3(R - 0.7, y, zf + 1.4 + i * 1.5)
				k.box(DARK, t + Vector3(0, 0.42, 0), Vector3(0.6, 0.82, 0.6), 2)
				gramophone(k, t + Vector3(0, 0.83, 0), -PI * 0.5)

static func _tall_clock(dream: Dream, k: Frontier.Kit, p: Vector3, f: Vector3) -> void:
	var b := Basis(Vector3.UP, atan2(f.x, f.z))
	k.box(DARK, p + Vector3(0, 0.25, 0), Vector3(0.52, 0.5, 0.34), 0, b)
	k.box(DARK, p + Vector3(0, 1.05, 0), Vector3(0.38, 1.1, 0.26), 2, b)
	k.box("steel", p + b * Vector3(0, 1.05, 0.132), Vector3(0.2, 0.86, 0.01), 0, b)
	k.cyl("brass", p + b * Vector3(0, 0.78, 0.145), 0.075, 0.075, 0.012, 14, 0, b * Basis(Vector3.RIGHT, PI * 0.5))
	DreamFacade._rod(k, p + b * Vector3(0, 0.8, 0.145), p + b * Vector3(0, 1.45, 0.145), 0.008, "brass", 4)
	k.box(DARK, p + Vector3(0, 1.85, 0), Vector3(0.5, 0.52, 0.32), 0, b)
	k.box(DARK, p + Vector3(0, 2.13, 0), Vector3(0.6, 0.06, 0.4), 0, b)
	dream._clock(p + b * Vector3(0, 1.86, 0.17), 0.18, atan2(f.x, f.z))

# ---------------------------------------------------------------- the row houses along the quieter avenues: brick and
# brownstone, a stoop up to each door, an area with its railing, geraniums on somebody's sill
static func row(dream: Dream, k: Frontier.Kit, fac: DreamFacade, O: Vector3, n: Vector3, L: float, depth: float, rng: RandomNumberGenerator) -> void:
	var t := Vector3.UP.cross(n).normalized()
	var N := maxi(1, int(roundf(L / 8.0)))
	var w := L / N
	var nk := k
	for i in N:
		var o := O + t * (i * w)
		nk = dream.goods_kit(o + t * w * 0.5)
		var P := func(s: float, y: float, d: float) -> Vector3: return o + t * s + Vector3.UP * y + n * d
		var S := func(ws: float, hs: float, ds: float) -> Vector3: return DreamFacade._sz(t, ws, hs, ds)
		var hv := rng.randf()
		var mat: String = ["ashlar_brown", "brick", "brick_tan", "brick", "brick_dark", "stucco_rose"][rng.randi() % 6]
		var floors := 3 if rng.randf() < 0.6 else 4
		var h := floors * 4.0 + 0.6
		var st := DreamFacade.style_for(mat, hv)
		st.win = DreamFacade.SASH
		st.top = "bracket"
		k.box(mat, P.call(w * 0.5, h * 0.5, -depth * 0.5), S.call(w - 0.04, h, depth), 2)
		fac.face(k, o, n, w, floors, h, st)
		var trim: String = st.trim
		var left := i % 2 == 0
		var dx := 1.35 if left else w - 1.35
		var wd: String = ["enam_green", "enam_red", "enam_black", "enam_navy"][rng.randi() % 4]
		# the stoop
		for q in 6:
			k.box(trim, P.call(dx, 0.1 * (q + 1), 1.75 - q * 0.26), S.call(1.5, 0.2 * (q + 1), 0.28), 0)
		k.box(trim, P.call(dx, 0.6, 0.12), S.call(1.7, 1.2, 0.5), 2)
		k.shape(P.call(dx, 0.58, 1.02), S.call(1.5, 0.1, 2.0), Basis(t, atan2(1.2, 1.6)))
		for s: float in [-0.84, 0.84]:
			var a: Vector3 = P.call(dx + s, 0.0, 1.85)
			var b: Vector3 = P.call(dx + s, 1.2, 0.36)
			DreamFacade._rod(nk, a + Vector3(0, 0.95, 0), b + Vector3(0, 0.95, 0), 0.028, "enam_black", 6)
			DreamFacade._rod(nk, b + Vector3(0, 0.95, 0), P.call(dx + s, 2.15, 0.03), 0.028, "enam_black", 6)
			for q in 8:
				var c := a.lerp(b, q / 7.0)
				DreamFacade._rod(nk, c, c + Vector3(0, 0.95, 0), 0.011 if q > 0 else 0.035, "enam_black", 5)
			nk.lathe(a + Vector3(0, 0.98, 0), Basis(), [[0.0, 0.0, "brass"], [0.055, 0.03, "brass"], [0.055, 0.08, "brass"], [0.0, 0.11, "brass"]], 8)
		# the door in its surround, under a hood on brackets
		fac.add(DreamFacade.DOOR, P.call(dx, 2.62, 0.05), n, 1.3, 2.84, fposmod(hv * 5.7, 1.0), [DreamFacade.CREAM, DreamFacade.BLACK, DreamFacade.GREEN][rng.randi() % 3], 0)
		for s: float in [-0.8, 0.8]:
			k.box(trim, P.call(dx + s, 2.6, 0.08), S.call(0.28, 2.8, 0.16), 0)
			k.box(trim, P.call(dx + s, 3.86, 0.2), S.call(0.2, 0.34, 0.4), 0)
		k.box(trim, P.call(dx, 4.1, 0.28), S.call(2.1, 0.16, 0.56), 0)
		# the parlour's tall windows, the basement's barred ones below them
		for q in 2:
			var wx := (w * 0.5 + 0.75 + q * 1.9) if left else (w * 0.5 - 0.75 - q * 1.9)
			fac.add(DreamFacade.SASH, P.call(wx, 2.62, 0.04), n, 1.25, 2.3, fposmod(hv * 9.1 + q * 0.4, 1.0), st.paint, st.dv)
			k.box(trim, P.call(wx, 1.42, 0.1), S.call(1.55, 0.12, 0.24), 0)
			k.box(trim, P.call(wx, 3.87, 0.09), S.call(1.55, 0.2, 0.18), 0)
			fac.add(DreamFacade.WORKS, P.call(wx, 0.66, 0.04), n, 1.15, 0.85, fposmod(hv * 3.3 + q, 1.0), DreamFacade.BLACK)
			if hv < 0.45 and q == 0:
				k.box("enam_green", P.call(wx, 1.6, 0.24), S.call(1.15, 0.22, 0.28), 0)
				var fr := RandomNumberGenerator.new()
				fr.seed = int(hv * 9999.0)
				var fk := dream.flora_kit(P.call(wx, 0, 0))
				for e in 6:
					var rt: Vector3 = P.call(wx - 0.46 + e * 0.18, 1.7, 0.24)
					DreamFlora.clump(fk, rt, 0.13, fr, 4)
					DreamFlora.plant(fk, rt, DreamFlora.GERANIUM, DreamFlora.REDS[[0, 2, 3][i % 3]], fr.randf_range(0.16, 0.24), fr, 1)
		k.box(trim, P.call(w * 0.5, 1.22, 0.05), S.call(w - 0.02, 0.16, 0.12), 0)
		# the area's railing along the pavement
		var a0 := (dx + 1.0) if left else 0.2
		var a1 := (w - 0.2) if left else (dx - 1.0)
		for y: float in [0.25, 0.92]:
			DreamFacade._rod(nk, P.call(a0, y, 1.05), P.call(a1, y, 1.05), 0.018, "enam_black", 5)
		var nb := int((a1 - a0) / 0.16)
		for q in nb + 1:
			var c: Vector3 = P.call(a0 + (a1 - a0) * q / nb, 0.0, 1.05)
			nk.cyl("enam_black", c, 0.011, 0.011, 1.02, 4, 0)
			nk.cyl("enam_black", c + Vector3(0, 1.02, 0), 0.022, 0.0, 0.09, 4, 0)
		k.shape(P.call((a0 + a1) * 0.5, 0.5, 1.05), S.call(a1 - a0, 1.0, 0.08))
		dream.door_spots.append(Vector2((P.call(dx, 0, 0) as Vector3).x, (P.call(dx, 0, 0) as Vector3).z))

static func chair(k: Frontier.Kit, p: Vector3, yaw: float, seat := "cloth_red") -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box(DARK, p + Vector3(0, 0.44, 0), Vector3(0.42, 0.045, 0.42), 0, b)
	k.box(seat, p + Vector3(0, 0.48, 0), Vector3(0.38, 0.05, 0.38), 0, b)
	for s in [[-0.18, -0.18], [0.18, -0.18], [0.18, 0.18], [-0.18, 0.18]]:
		k.cyl(DARK, p + b * Vector3(s[0], 0, s[1]), 0.016, 0.022, 0.44, 5, 0)
	for s: float in [-0.18, 0.18]:
		DreamFacade._rod(k, p + b * Vector3(s, 0.44, -0.2), p + b * Vector3(s, 0.94, -0.27), 0.017, DARK, 5)
	k.box(DARK, p + b * Vector3(0, 0.87, -0.26), Vector3(0.4, 0.15, 0.03), 0, b)
	k.box(DARK, p + b * Vector3(0, 0.66, -0.23), Vector3(0.36, 0.06, 0.025), 0, b)

static func cloth_table(k: Frontier.Kit, p: Vector3, r: float) -> void:
	k.lathe(p, Basis(), [[0.24, 0.0, DARK], [0.22, 0.04, DARK], [0.045, 0.09, DARK], [0.045, 0.7, DARK]], 10)
	k.lathe(p, Basis(), [[r * 1.02, 0.42, "cloth_white"], [r * 0.985, 0.6, "cloth_white"], [r, 0.745, "cloth_white"], [r * 0.97, 0.76, "cloth_white"], [0.0, 0.76, "cloth_white"]], 18)
	k.shape(p + Vector3(0, 0.4, 0), Vector3(r * 1.3, 0.8, r * 1.3))
	k.lathe(p + Vector3(0, 0.76, 0), Basis(), [[0.06, 0.0, "brass"], [0.02, 0.03, "brass"], [0.02, 0.17, "brass"], [0.12, 0.17, "warm"], [0.055, 0.31, "warm"], [0.0, 0.31, "warm"]], 10)
	for q in 3:
		var a: float = q * 2.1 + p.x
		k.lathe(p + Vector3(cos(a) * r * 0.62, 0.76, sin(a) * r * 0.62), Basis(), [[0.032, 0.0, "shopglass"], [0.006, 0.012, "shopglass"], [0.006, 0.07, "shopglass"], [0.045, 0.12, "shopglass"]], 7)

# the Blue Heron: a room that isn't there. Plum paper, booths, a bar with its glass, tables round a floor, a stage with
# its curtain, everything lit low and gold
static func heron(k: Frontier.Kit, x0: float, x1: float, z0: float, z1: float) -> void:
	var cx := (x0 + x1) * 0.5
	k.box("floor_wood", Vector3(cx, 0.256, (z0 + z1) * 0.5), Vector3(x1 - x0 - 0.8, 0.02, z1 - z0 - 0.2), 0)
	k.box("room_plum", Vector3(x0 + 0.42, 2.6, (z0 + z1) * 0.5), Vector3(0.03, 4.9, z1 - z0), 0)
	k.box("room_plum", Vector3(x1 - 0.42, 2.6, (z0 + z1) * 0.5), Vector3(0.03, 4.9, z1 - z0), 0)
	k.box("room_plum", Vector3(cx, 2.6, z1 - 0.42), Vector3(x1 - x0 - 0.8, 4.9, 0.03), 0)
	for q in [[x0 + 0.4, 3971.25], [3972.75, x1 - 0.4]]:
		k.box("room_plum", Vector3((q[0] + q[1]) * 0.5, 2.6, z0 + 0.19), Vector3(q[1] - q[0], 4.9, 0.03), 0)
	k.box("room_plum", Vector3(3972.0, 3.95, z0 + 0.19), Vector3(1.5, 2.2, 0.03), 0)
	k.box("tin_dark", Vector3(cx, 5.03, (z0 + z1) * 0.5), Vector3(x1 - x0 - 0.8, 0.03, z1 - z0 - 0.2), 0)
	# the parquet they dance on
	k.box("oak", Vector3(3979.5, 0.268, 66.6), Vector3(7.0, 0.012, 4.4), 0)
	for e in [[0, -2.26, 7.1, 0.12], [0, 2.26, 7.1, 0.12], [-3.55, 0, 0.12, 4.6], [3.55, 0, 0.12, 4.6]]:
		k.box("brass", Vector3(3979.5 + float(e[0]), 0.27, 66.6 + float(e[1])), Vector3(e[2], 0.012, e[3]), 0)
	# ---- the stage: footlights, a velvet curtain in its folds under a gold valance, rays of brass over it
	k.box("mahogany", Vector3(3978.0, 0.4, 71.5), Vector3(7.0, 0.4, 4.0), 2)
	k.box("oak", Vector3(3978.0, 0.605, 71.5), Vector3(7.1, 0.02, 4.1), 0)
	for i in 9:
		k.lathe(Vector3(3974.9 + i * 0.78, 0.61, 69.66), Basis(), [[0.09, 0.0, "brass"], [0.09, 0.05, "brass"], [0.05, 0.05, "warm"], [0.0, 0.1, "warm"]], 7)
	for i in 27:
		k.cyl("cloth_red", Vector3(3974.4 + i * 0.277, 0.6, 73.42 + 0.05 * sin(i * 1.9)), 0.17, 0.13, 2.95, 7, 0)
	k.box("brass", Vector3(3978.0, 3.62, 73.3), Vector3(7.7, 0.16, 0.14), 0)
	for i in 16:
		k.lathe(Vector3(3974.4 + i * 0.48, 3.16, 73.22), Basis(), [[0.03, 0.0, "brass"], [0.16, 0.14, "cloth_red"], [0.24, 0.42, "cloth_red"]], 8)
	for i in 13:
		var a := lerpf(0.12, PI - 0.12, i / 12.0)
		DreamFacade._rod(k, Vector3(3978.0 + cos(a) * 1.9, 3.72 + sin(a) * 0.25, 73.5), Vector3(3978.0 + cos(a) * 3.7, 3.72 + sin(a) * 1.15, 73.5), 0.022, "brass", 5)
	piano(k, Vector3(3977.5, 0.61, 70.95), PI, "enam_black")
	k.lathe(Vector3(3977.95, 1.87, 71.05), Basis(), [[0.07, 0.0, "brass"], [0.015, 0.03, "brass"], [0.015, 0.2, "brass"], [0.1, 0.2, "warm"], [0.05, 0.3, "warm"]], 9)
	# Rosa's microphone hasn't been invented; she has a stool, and a place to put her glass
	k.cyl(DARK, Vector3(3980.6, 0.61, 70.9), 0.03, 0.2, 0.7, 8, 0)
	k.cyl("cloth_red", Vector3(3980.6, 1.31, 70.9), 0.19, 0.19, 0.07, 14, 0)
	# ---- the bar, down the east side
	k.box(DARK, Vector3(3992.4, 0.75, 66.6), Vector3(0.7, 1.1, 10.2), 2)
	k.box("limestone", Vector3(3992.36, 1.325, 66.6), Vector3(0.9, 0.05, 10.4), 0)
	for i in 8:
		var z := 66.6 - 5.1 + (i + 0.5) * 10.2 / 8.0
		for e in [[0.0, 0.3, 1.0, 0.05], [0.0, -0.3, 1.0, 0.05], [0.48, 0.0, 0.05, 0.62], [-0.48, 0.0, 0.05, 0.62]]:
			k.box("brass", Vector3(3992.035, 0.8 + float(e[1]), z + float(e[0])), Vector3(0.02, e[3], e[2]), 0)
	DreamFacade._rod(k, Vector3(3991.8, 0.45, 61.5), Vector3(3991.8, 0.45, 71.7), 0.026, "brass", 6)
	for i in 6:
		var p := Vector3(3991.35, 0.26, 62.6 + i * 1.6)
		k.lathe(p, Basis(), [[0.19, 0.0, "brass"], [0.17, 0.03, "brass"], [0.03, 0.06, "brass"], [0.03, 0.7, "brass"], [0.17, 0.72, "cloth_red"], [0.19, 0.78, "cloth_red"], [0.0, 0.81, "cloth_red"]], 12)
	k.box(DARK, Vector3(3993.42, 1.0, 66.4), Vector3(0.32, 1.5, 9.6), 0)
	k.box("steel", Vector3(3993.53, 2.55, 66.4), Vector3(0.03, 1.5, 9.4), 0)
	k.box("brass", Vector3(3993.5, 3.36, 66.4), Vector3(0.1, 0.1, 9.6), 0)
	var r := RandomNumberGenerator.new()
	r.seed = 1923
	for y: float in [1.77, 2.25, 2.73]:
		if y > 2.0:
			k.box("shopglass", Vector3(3993.36, y - 0.01, 66.4), Vector3(0.24, 0.015, 9.4), 0)
		shelf(k, "SAL", ["glass_green", "brass", "enam_brown", "enam_red"], Vector3(3993.36, y, 66.4), 9.2, Vector3(-1, 0, 0), r)
	for i in 3:
		var p := Vector3(3992.3, 3.1, 63.6 + i * 3.0)
		DreamFacade._rod(k, p, Vector3(p.x, 5.0, p.z), 0.012, "brass", 5)
		k.lathe(p, Basis(), [[0.24, 0.0, "warm"], [0.17, 0.1, "warm"], [0.17, 0.12, "brass"], [0.1, 0.2, "brass"], [0.0, 0.26, "brass"]], 14)
	# ---- booths along the west wall, tables round the floor
	for i in 3:
		var z := 64.6 + i * 2.7
		for s: float in [-1.0, 1.0]:
			k.box(DARK, Vector3(3967.45, 0.85, z + s * 1.02), Vector3(1.9, 1.3, 0.1), 2)
			k.box("cloth_red", Vector3(3967.45, 0.98, z + s * 0.92), Vector3(1.8, 0.85, 0.12), 0)
			k.box("cloth_red", Vector3(3967.45, 0.6, z + s * 0.72), Vector3(1.8, 0.2, 0.46), 0)
			k.box(DARK, Vector3(3967.45, 0.38, z + s * 0.72), Vector3(1.8, 0.26, 0.44), 0)
		k.box(DARK, Vector3(3967.35, 0.98, z), Vector3(1.5, 0.05, 0.75), 2)
		k.cyl(DARK, Vector3(3967.35, 0.26, z), 0.05, 0.05, 0.72, 8, 0)
		k.lathe(Vector3(3966.75, 1.0, z), Basis(), [[0.05, 0.0, "brass"], [0.015, 0.03, "brass"], [0.015, 0.16, "brass"], [0.11, 0.16, "warm"], [0.05, 0.28, "warm"]], 9)
	for t in [Vector2(3984.6, 63.2), Vector2(3988.2, 65.4), Vector2(3984.9, 67.6), Vector2(3988.4, 69.4), Vector2(3975.4, 63.0), Vector2(3979.6, 62.6)]:
		cloth_table(k, Vector3(t.x, 0.25, t.y), 0.5)
		for q in 3:
			var a: float = q * 2.1 + t.x
			var d := Vector3(cos(a), 0, sin(a))
			chair(k, Vector3(t.x, 0.25, t.y) + d * 0.85, atan2(-d.x, -d.z))
	k.lamps.append([Vector3(3978, 3.3, 69.6), Color(1.0, 0.62, 0.36), 9.0])
	k.lamps.append([Vector3(3986, 3.6, 65.4), Color(1.0, 0.68, 0.4), 9.0])
	k.lamps.append([Vector3(3969.4, 2.9, 66.0), Color(1.0, 0.6, 0.34), 7.0])

# the great hall of Union Station: a marble floor, windows down its back wall too, chandeliers, a ticket office with a
# window for each line, high-backed benches
static func hall(dream: Dream, k: Frontier.Kit, fac: DreamFacade, x0: float, x1: float, zs: float, zn: float, h: float) -> void:
	var F := Vector3(0, 0, 1)
	var zb := zn + 0.52
	for x: float in [3961.6, 3970.6, 3979.0, 3992.5, 4007.5, 4035.6]:
		fac.add(DreamFacade.ARCH, Vector3(x, 7.9, zb + 0.03), F, 4.4, 7.4, fposmod(x * 0.137, 1.0), DreamFacade.BRONZE, 4)
		k.box("limestone", Vector3(x, 4.08, zb + 0.12), Vector3(5.0, 0.24, 0.4), 0)
		k.box("creamstone", Vector3(x, 11.6, zb + 0.1), Vector3(0.55, 0.8, 0.3), 0)
	for x: float in [3957.0, 3966.1, 3974.8, 3983.0, 3987.4, 3997.6, 4002.4, 4012.6, 4031.0, 4040.4]:
		k.box("limestone", Vector3(x, h * 0.5 - 0.7, zb + 0.12), Vector3(0.8, h - 1.4, 0.24), 0)
		k.box("limestone", Vector3(x, 0.6, zb + 0.18), Vector3(1.05, 1.0, 0.4), 0)
		k.box("limestone", Vector3(x, h - 1.7, zb + 0.2), Vector3(1.1, 0.5, 0.42), 0)
	for q in 9:
		fac.add(DreamFacade.FRIEZE, Vector3(3960 + q * 10.0, h - 0.95, zb + 0.06), F, 9.9, 0.9, q * 0.1, DreamFacade.STONE)
	k.box("limestone", Vector3(4000, h - 1.42, zb + 0.18), Vector3(x1 - x0 - 1.4, 0.18, 0.4), 0)
	k.box("limestone", Vector3(4000, h - 0.42, zb + 0.3), Vector3(x1 - x0 - 1.4, 0.28, 0.6), 0)
	k.box("limestone", Vector3(4000, 0.22, zb + 0.06), Vector3(0.1, 0.1, 0.1), 0)
	for s: float in [-1.0, 1.0]:
		# the end walls: a map of the line in brass on green, each
		var x := (x0 + 0.62) if s < 0.0 else (x1 - 0.62)
		var n := Vector3(-s, 0, 0)
		k.box("limestone", Vector3(x, 6.6, -144.0), Vector3(0.16, 7.2, 13.0), 0)
		k.box("enam_green", Vector3(x - s * 0.06, 6.6, -144.0), Vector3(0.16, 6.4, 12.2), 0)
		var last := Vector3.ZERO
		for i in 9:
			var p := Vector3(x - s * 0.16, 6.4 + 1.8 * sin(i * 1.15 + s), -149.2 + i * 1.3)
			if i > 0:
				DreamFacade._rod(k, last, p, 0.035, "brass", 6)
			k.cyl("brass", p, 0.13, 0.13, 0.04, 12, 0, Basis(Vector3.BACK, s * PI * 0.5))
			last = p
		var l := Dream.label(dream, "HARBOR LINE" if s < 0.0 else "COAST LIMITED", Vector3(x - s * 0.17, 9.15, -144.0), 110, Color(0.86, 0.68, 0.32), -s * PI * 0.5)
		l.outline_size = 0
		for z: float in [-133.5, -154.5]:
			k.box("limestone", Vector3(x, h * 0.5 - 0.7, z), Vector3(0.24, h - 1.4, 0.8), 0)
		fac.add(DreamFacade.FRIEZE, Vector3(x - s * 0.02, h - 0.95, -144.0), n, 30.0, 0.9, 0.3, DreamFacade.STONE)
	# chandeliers: a ring of globes on chains
	for lx: float in [3975.0, 4000.0, 4025.0]:
		var c := Vector3(lx, 9.2, -144.0)
		DreamFacade._rod(k, c + Vector3(0, 1.3, 0), Vector3(lx, h - 0.2, -144.0), 0.035, "brass", 6)
		k.lathe(c, Basis(), [[0.0, -0.5, "brass"], [0.16, -0.36, "brass"], [0.08, -0.2, "brass"], [0.26, 0.0, "brass"], [0.12, 0.3, "brass"], [0.06, 1.3, "brass"]], 12)
		for i in 12:
			var a := i * TAU / 12.0
			var b := (i + 1) * TAU / 12.0
			var p := c + Vector3(cos(a) * 1.7, 0, sin(a) * 1.7)
			DreamFacade._rod(k, p, c + Vector3(cos(b) * 1.7, 0, sin(b) * 1.7), 0.045, "brass", 6)
			k.lathe(p + Vector3(0, 0.04, 0), Basis(), [[0.05, 0.0, "brass"], [0.07, 0.06, "brass"], [0.13, 0.12, "warm"], [0.15, 0.24, "warm"], [0.1, 0.36, "warm"], [0.0, 0.4, "warm"]], 9)
			if i % 3 == 0:
				DreamFacade._rod(k, p, c + Vector3(0, 1.3, 0), 0.02, "brass", 5)
				DreamFacade._rod(k, p, c, 0.03, "brass", 5)
	# the ticket office
	k.box(DARK, Vector3(3965.0, 1.1, -156.5), Vector3(14, 2.2, 1.0), 2)
	k.box(DARK, Vector3(3965.0, 3.05, -156.45), Vector3(14.3, 0.5, 1.2), 0)
	k.box("brass", Vector3(3965.0, 2.82, -155.83), Vector3(14.3, 0.05, 0.04), 0)
	k.box("limestone", Vector3(3965.0, 1.24, -155.85), Vector3(14.1, 0.06, 0.5), 0)
	var tl := Dream.label(dream, "TICKETS", Vector3(3965.0, 3.06, -155.82), 80, Color(0.9, 0.74, 0.38), 0.0)
	tl.outline_size = 0
	tl.pixel_size = 0.005
	for i in 5:
		var x := 3959.4 + i * 2.8
		k.box("warm", Vector3(x, 1.95, -155.99), Vector3(1.0, 1.15, 0.02), 0)
		for q in 8:
			k.cyl("brass", Vector3(x - 0.46 + q * 0.131, 1.38, -155.95), 0.011, 0.011, 1.14, 4, 0)
		for e in [[0.0, 0.6, 1.16, 0.07], [0.0, -0.6, 1.16, 0.07], [0.55, 0.0, 0.07, 1.24], [-0.55, 0.0, 0.07, 1.24]]:
			k.box("brass", Vector3(x + float(e[0]), 1.95 + float(e[1]), -155.94), Vector3(e[2], e[3], 0.06), 0)
		for e in [[0.0, 0.36, 1.7, 0.05], [0.0, -0.36, 1.7, 0.05], [0.85, 0.0, 0.05, 0.76], [-0.85, 0.0, 0.05, 0.76]]:
			k.box("oak", Vector3(x + float(e[0]), 0.66 + float(e[1]), -155.98), Vector3(e[2], e[3], 0.03), 0)
	# high-backed benches, back to back
	for i in 5:
		var bx := 3970.0 + i * 15.0
		for s: float in [-1.0, 1.0]:
			k.box("oak", Vector3(bx, 0.52, -144.0 + s * 0.36), Vector3(5.0, 0.05, 0.56), 0)
			k.box("oak", Vector3(bx, 1.05, -144.0 + s * 0.09), Vector3(5.0, 0.95, 0.04), 0, Basis(Vector3.RIGHT, s * 0.1))
			for e in 4:
				var ex := bx - 2.5 + e * 5.0 / 3.0
				k.box(DARK, Vector3(ex, 0.36, -144.0 + s * 0.36), Vector3(0.07, 0.52, 0.58), 0)
				k.box(DARK, Vector3(ex, 0.78, -144.0 + s * 0.4), Vector3(0.08, 0.05, 0.6), 0)
		k.box(DARK, Vector3(bx, 1.56, -144.0), Vector3(5.1, 0.07, 0.16), 0)
		k.shape(Vector3(bx, 0.3, -144.0), Vector3(5.0, 0.55, 1.3))
		k.shape(Vector3(bx, 1.0, -144.0), Vector3(5.0, 1.1, 0.2))
	# the hall's own clock, hung in the middle, a face each way
	for s: float in [0.0, PI]:
		dream._clock(Vector3(4000.0, 7.3, -134.5) + Vector3(0, 0, 0.16 if s == 0.0 else -0.16), 0.75, s)
	k.lathe(Vector3(4000.0, 7.3, -134.66), Basis(Vector3.RIGHT, PI * 0.5), [[0.8, 0.0, "brass"], [0.88, 0.04, "brass"], [0.88, 0.28, "brass"], [0.8, 0.32, "brass"]], 26)
	DreamFacade._rod(k, Vector3(4000.0, 8.15, -134.5), Vector3(4000.0, h - 0.2, -134.5), 0.04, "brass", 6)
