# (build 104) The things themselves, built with an ItemKit: what you find most, each with a shape of its own. put()
# makes one lying as it would lie, its foot on y 0; `v` picks between a few versions of what comes in heaps (scrap).
# Anything not here is item_models.gd's, bevelled, worn and merged by the same kit.
class_name ItemHD

const TINPLATE := Color(0.62, 0.61, 0.57)
const STEEL := Color(0.58, 0.59, 0.6)
const IRON := Color(0.3, 0.29, 0.28)
const BRASS := Color(0.76, 0.56, 0.24)
const COPPER := Color(0.72, 0.4, 0.22)
const PAPER := Color(0.78, 0.7, 0.54)
const CARD := Color(0.58, 0.46, 0.3)
const DARK := Color(0.12, 0.12, 0.125)
const WOOD := Color(0.42, 0.29, 0.17)

static func _t(p: Vector3, r := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(r), p)

const LYING := Vector3(0, 0, PI * 0.5)

# ---------------------------------------------------------------- tins
static func can(k: ItemKit, label: String, h := 0.112, r := 0.04, v := 0, paint := Color(0.5, 0.2, 0.15)) -> void:
	var tin := ItemKit.mt(TINPLATE, 0.85, 0.38, 0.62, 0.7)
	var from := k.mark()
	var x := r + 0.0016
	k.lathe([Vector2(0, 0.003), Vector2(r - 0.004, 0.003), Vector2(r - 0.003, 0), Vector2(x, 0), Vector2(x, 0.0035), Vector2(r, 0.005),
		Vector2(r, h * 0.12), Vector2(r - 0.0008, h * 0.135), Vector2(r, h * 0.15), Vector2(r, h * 0.85), Vector2(r - 0.0008, h * 0.865), Vector2(r, h * 0.88),
		Vector2(r, h - 0.005), Vector2(x, h - 0.0035), Vector2(x, h), Vector2(r - 0.003, h), Vector2(r - 0.004, h - 0.004),
		Vector2(r * 0.8, h - 0.004), Vector2(r * 0.78, h - 0.0052), Vector2(r * 0.55, h - 0.0052), Vector2(r * 0.53, h - 0.004), Vector2(0, h - 0.004)], tin, Transform3D.IDENTITY, 30)
	k.sleeve(r, h * 0.16, h * 0.84, label, ItemKit.mt(paint, 0.3, 0.7, 0.35, 0.5), Transform3D.IDENTITY, 0.97)
	# the ring pull
	k.cyl(0.0035, 0.0025, tin, _t(Vector3(0, h - 0.004, r * 0.5)), -1.0, 10)
	k.ring(0.0085, 0.0012, tin, _t(Vector3(0, h - 0.0018, r * 0.5 - 0.012), Vector3(0.12, 0, 0)), 14)
	if v % 3 != 2:
		k.dent(from, Vector3(cos(v * 1.9 + 0.5) * r, h * (0.35 + 0.2 * (v % 3)), sin(v * 1.9 + 0.5) * r), 0.034, -Vector3(cos(v * 1.9 + 0.5), 0, sin(v * 1.9 + 0.5)) * 0.011)

# ---------------------------------------------------------------- bottles
static func bottle(k: ItemKit, label: String, glass: Color, drink: Color, h := 0.225, r := 0.03, full := 0.62, glow := 0.0, stopper := "crown") -> void:
	var g := ItemKit.mt(glass, 0.0, 0.08, 0.0, 0.1, 0.0, true)
	var sh := h * 0.56
	var nr := r * 0.4
	k.lathe([Vector2(0, 0.004), Vector2(r * 0.8, 0.0), Vector2(r * 0.96, 0.003), Vector2(r, 0.009), Vector2(r, sh), Vector2(r * 0.96, sh + h * 0.05), Vector2(r * 0.78, sh + h * 0.115),
		Vector2(nr * 1.35, sh + h * 0.19), Vector2(nr, sh + h * 0.26), Vector2(nr * 0.94, h * 0.93), Vector2(nr * 1.18, h * 0.935), Vector2(nr * 1.18, h * 0.96), Vector2(nr, h * 0.965)], g, Transform3D.IDENTITY, 24)
	var top := h * full
	var lr := r * 0.93
	var pr: Array = [Vector2(0, 0.007), Vector2(lr * 0.9, 0.006), Vector2(lr, 0.012), Vector2(lr, minf(top, sh))]
	if top > sh:
		pr.append(Vector2(lerpf(lr, nr * 0.85, clampf((top - sh) / (h * 0.24), 0.0, 1.0)), top))
	pr.append(Vector2(0, top))
	k.lathe(pr, ItemKit.mt(drink, 0.0, 0.18, 0.0, 0.0, glow), Transform3D.IDENTITY, 20)
	k.sleeve(r, h * 0.17, h * 0.47, label, ItemKit.mt(PAPER, 0.0, 0.85, 0.1, 0.3), Transform3D.IDENTITY, 0.8)
	if stopper == "crown":
		k.lathe([Vector2(nr * 1.62, h * 0.945), Vector2(nr * 1.5, h * 0.965), Vector2(nr * 1.42, h * 0.99), Vector2(nr * 1.1, h), Vector2(0, h)], ItemKit.mt(Color(0.62, 0.14, 0.1), 0.6, 0.45, 0.7, 0.7), Transform3D.IDENTITY, 21)
	elif stopper == "cork":
		k.lathe([Vector2(nr * 0.86, h * 0.93), Vector2(nr * 1.05, h * 1.02), Vector2(0, h * 1.02)], ItemKit.mt(Color(0.56, 0.4, 0.25), 0, 0.95, 0.0, 0.2), Transform3D.IDENTITY, 12)
	elif stopper == "screw":
		k.cyl(nr * 1.4, h * 0.075, ItemKit.mt(Color(0.24, 0.36, 0.55), 0.1, 0.5, 0.05, 0.4), _t(Vector3(0, h * 0.93, 0)), -1.0, 16)
	elif stopper == "rag":
		var rag := ItemKit.mt(Color(0.62, 0.55, 0.42), 0, 0.95, 0.25, 0.1)
		k.tube([Vector3(0, h * 0.85, 0), Vector3(0, h * 0.98, 0), Vector3(0.004, h * 1.05, 0.002)], nr * 0.95, rag, Transform3D.IDENTITY, 8)
		k.sheet(0.06, 0.03, 0.0015, rag, _t(Vector3(0.024, h * 1.02, 0.0), Vector3(0.2, 0.3, -0.9)), 0.8, 0.004, 0.2, 5)
		k.sheet(0.05, 0.026, 0.0015, rag, _t(Vector3(-0.016, h * 1.03, 0.008), Vector3(0.1, 1.9, -0.7)), 0.7, 0.004, 0.2, 9)

# ---------------------------------------------------------------- cartridges
static func round_(k: ItemKit, xf: Transform3D, cal := 0.0055, len := 0.03, tip := Color(0.66, 0.36, 0.2), neck := false) -> void:
	var br := ItemKit.mt(BRASS, 0.95, 0.25, 0.22, 0.5)
	var c := len * 0.62
	var pr: Array = [Vector2(0, 0), Vector2(cal, 0), Vector2(cal, 0.0012), Vector2(cal * 0.86, 0.0018), Vector2(cal * 0.97, 0.003)]
	if neck:
		pr.append_array([Vector2(cal * 0.95, c * 0.8), Vector2(cal * 0.64, c * 0.9), Vector2(cal * 0.64, c)])
	else:
		pr.append(Vector2(cal * 0.95, c))
	k.lathe(pr, br, xf, 10)
	var t := cal * (0.6 if neck else 0.86)
	k.lathe([Vector2(t, c), Vector2(t * 0.95, c + (len - c) * 0.35), Vector2(t * 0.62, c + (len - c) * 0.78), Vector2(0, len)], ItemKit.mt(tip, 0.9, 0.3, 0.1, 0.4), xf, 10)

static func shell(k: ItemKit, xf: Transform3D, hull := Color(0.62, 0.1, 0.07)) -> void:
	k.lathe([Vector2(0, 0), Vector2(0.0115, 0), Vector2(0.0115, 0.0015), Vector2(0.0103, 0.002), Vector2(0.0103, 0.016)], ItemKit.mt(BRASS, 0.95, 0.28, 0.35, 0.5), xf, 12)
	k.lathe([Vector2(0.0102, 0.0155), Vector2(0.0102, 0.06), Vector2(0.0085, 0.063), Vector2(0.004, 0.0615), Vector2(0, 0.0605)], ItemKit.mt(hull, 0, 0.5, 0.05, 0.5), xf, 12)

# a carton of rounds with its flap torn back, the tops of them showing, and some spilled beside it
static func rounds(k: ItemKit, label: String, col: Color, s := Vector3(0.15, 0.07, 0.085), kind := "pistol", v := 0) -> void:
	var c := ItemKit.mt(col, 0.0, 0.88, 0.22, 0.6)
	var ins := ItemKit.mt(CARD, 0.0, 0.95, 0.15, 0.2)
	var th := 0.003
	var from := k.mark()
	k.box(Vector3(0, th, 0), Vector3(s.x, th * 2.0, s.z), c)
	for e in [-1.0, 1.0]:
		k.box(Vector3(0, s.y * 0.5, e * (s.z - th) * 0.5), Vector3(s.x, s.y, th), c, Transform3D.IDENTITY, 0.001)
		k.box(Vector3(e * (s.x - th) * 0.5, s.y * 0.5, 0), Vector3(th, s.y, s.z), c, Transform3D.IDENTITY, 0.001)
		k.decal(Vector3(0, s.y * 0.5, e * s.z * 0.5), Vector3(e * s.x * 0.48, 0, 0), Vector3(0, s.y * 0.45, 0), label, c)
	# the lid thrown back, printed too
	var lid := _t(Vector3(0, s.y, -s.z * 0.5), Vector3(-1.25 - 0.3 * (v % 2), 0, 0))
	k.sheet(s.x, s.z * 0.94, th * 0.7, c, lid * _t(Vector3(0, 0, s.z * 0.47)), 0.12, 0.002, 0.03, 3 + v)
	k.box(Vector3(0, s.y * 0.62, 0), Vector3(s.x - 0.01, 0.003, s.z - 0.01), ins)
	var g := RandomNumberGenerator.new()
	g.seed = 77 + v
	var nx := 7 if kind != "shell" else 5
	var nz := 4 if kind != "shell" else 3
	for i in nx:
		for j in nz:
			if g.randf() < 0.22:
				continue
			var p := Vector3((i + 0.5 - nx * 0.5) * (s.x - 0.02) / nx, 0, (j + 0.5 - nz * 0.5) * (s.z - 0.014) / nz)
			match kind:
				"shell": k.lathe([Vector2(0.0104, s.y * 0.6), Vector2(0.0104, s.y * 0.86), Vector2(0.0108, s.y * 0.87), Vector2(0.0108, s.y * 0.89), Vector2(0, s.y * 0.89)], ItemKit.mt(BRASS, 0.95, 0.3, 0.35, 0.5), _t(p), 9)
				_: k.lathe([Vector2(0.0056, s.y * 0.6), Vector2(0.0056, s.y * 0.84), Vector2(0.006, s.y * 0.845), Vector2(0.006, s.y * 0.87), Vector2(0.0022, s.y * 0.87), Vector2(0, s.y * 0.862)], ItemKit.mt(BRASS, 0.95, 0.28, 0.25, 0.5), _t(p), 8)
	k.dent(from, Vector3(s.x * 0.5, s.y * 0.8, s.z * 0.4), 0.03, Vector3(-0.007, -0.006, -0.004))
	for i in 4:
		var y := 0.0115 if kind == "shell" else (0.0062 if kind == "rifle" else 0.0056)
		var a := g.randf() * TAU
		var p := Vector3(s.x * 0.5 + 0.022 + g.randf() * 0.04, y, -0.035 + i * 0.026)
		var xf := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5), p)
		match kind:
			"shell": shell(k, xf)
			"rifle": round_(k, xf, 0.006, 0.062, Color(0.7, 0.42, 0.24), true)
			"magnum": round_(k, xf, 0.0056, 0.038, Color(0.42, 0.42, 0.44))
			_: round_(k, xf)

# ---------------------------------------------------------------- medicine
static func injector(k: ItemKit, fluid: Color, label := "", glow := 0.05) -> void:
	k.at = _t(Vector3(0, 0.021, 0), LYING)
	var st := ItemKit.mt(STEEL, 0.9, 0.32, 0.32, 0.7)
	k.lathe([Vector2(0, -0.05), Vector2(0.0125, -0.05), Vector2(0.0125, 0.045), Vector2(0, 0.045)], ItemKit.mt(fluid, 0, 0.2, 0, 0, glow), Transform3D.IDENTITY, 16)
	k.lathe([Vector2(0.015, -0.056), Vector2(0.015, 0.05)], ItemKit.mt(Color(0.8, 0.88, 0.88), 0, 0.06, 0, 0.1, 0, true), Transform3D.IDENTITY, 20)
	# its cage: end caps, two bars, the needle's hub, the plunger and its thumb plate
	k.lathe([Vector2(0, 0.046), Vector2(0.0178, 0.046), Vector2(0.0178, 0.057), Vector2(0.012, 0.064), Vector2(0.006, 0.067), Vector2(0.0045, 0.082), Vector2(0, 0.082)], st, Transform3D.IDENTITY, 18)
	k.lathe([Vector2(0, -0.064), Vector2(0.0178, -0.064), Vector2(0.0178, -0.052), Vector2(0, -0.052)], st, Transform3D.IDENTITY, 18)
	for e in [-1.0, 1.0]:
		k.box(Vector3(0, -0.003, e * 0.0172), Vector3(0.006, 0.108, 0.0025), st)
	k.tube([Vector3(0, 0.08, 0), Vector3(0, 0.118, 0)], 0.0013, st, Transform3D.IDENTITY, 6, 0.0005)
	k.tube([Vector3(0, -0.063, 0), Vector3(0, -0.092, 0)], 0.0045, ItemKit.mt(DARK, 0.1, 0.6, 0, 0.4))
	k.lathe([Vector2(0, -0.1), Vector2(0.015, -0.1), Vector2(0.016, -0.096), Vector2(0.015, -0.092), Vector2(0, -0.092)], ItemKit.mt(DARK, 0.1, 0.6, 0, 0.4), Transform3D.IDENTITY, 16)
	# a dial on its side
	k.lathe([Vector2(0, 0.0), Vector2(0.011, 0.0), Vector2(0.011, 0.006), Vector2(0.0095, 0.007), Vector2(0, 0.006)], st, _t(Vector3(0.0165, 0.022, 0), Vector3(0, 0, -PI * 0.5)), 16)
	k.cyl(0.0088, 0.0008, ItemKit.mt(Color(0.9, 0.88, 0.8), 0, 0.5, 0, 0), _t(Vector3(0.0226, 0.022, 0), Vector3(0, 0, -PI * 0.5)), -1.0, 14)
	if label != "":
		k.sleeve(0.0153, -0.046, -0.012, label, ItemKit.mt(PAPER, 0, 0.8, 0, 0.2), Transform3D.IDENTITY, 0.62)
	k.at = Transform3D.IDENTITY

static func pills(k: ItemKit, label: String, body: Color, pill: Color, v := 0) -> void:
	var h := 0.068
	var r := 0.021
	k.lathe([Vector2(0, 0.003), Vector2(r * 0.8, 0), Vector2(r, 0.004), Vector2(r, h * 0.86), Vector2(r * 0.86, h * 0.93), Vector2(r * 0.86, h)], ItemKit.mt(body, 0, 0.18, 0, 0.3, 0, true), Transform3D.IDENTITY, 22)
	k.lathe([Vector2(0, 0.004), Vector2(r * 0.9, 0.005), Vector2(r * 0.9, h * 0.5), Vector2(r * 0.4, h * 0.56), Vector2(0, h * 0.52)], ItemKit.mt(pill.lerp(body, 0.35), 0, 0.7, 0, 0), Transform3D.IDENTITY, 14)
	k.sleeve(r, h * 0.16, h * 0.76, label, ItemKit.mt(PAPER, 0, 0.85, 0, 0.2), Transform3D.IDENTITY, 0.78)
	# the cap off beside it, ribbed, and a few spilled
	var capm := ItemKit.mt(Color(0.84, 0.82, 0.76), 0, 0.55, 0.0, 0.4)
	var cx := _t(Vector3(0.05, 0.0, 0.012), Vector3(0, 0.5, 0))
	k.lathe([Vector2(0, 0), Vector2(r * 1.02, 0), Vector2(r * 1.05, 0.002), Vector2(r * 1.05, 0.014), Vector2(r * 0.98, 0.016), Vector2(0, 0.016)], capm, cx, 20)
	for i in 18:
		var a := i * TAU / 18.0
		k.box(Vector3(cos(a) * r * 1.06, 0.008, sin(a) * r * 1.06), Vector3(0.0016, 0.011, 0.0016), capm, cx, 0.0004)
	for i in 5:
		var a := i * 1.9 + v
		k.lathe([Vector2(0, 0), Vector2(0.0036, 0.0006), Vector2(0.0042, 0.0018), Vector2(0.0036, 0.003), Vector2(0, 0.0036)], ItemKit.mt(pill, 0, 0.6, 0, 0.1), _t(Vector3(0.028 + cos(a) * 0.012 + i * 0.006, 0, 0.035 + sin(a) * 0.012), Vector3(0, 0, 0)), 10)

static func drip(k: ItemKit, fluid: Color, label: String, glow := 0.05) -> void:
	# the pouch: fat in the middle, welded flat at its ends, a hanging hole at the top
	var m := ItemKit.mt(fluid, 0, 0.22, 0, 0.05, glow)
	var w := 0.115
	var l := 0.165
	k.box(Vector3(0, 0.013, 0), Vector3(w, 0.024, l), m, Transform3D.IDENTITY, 0.0105)
	var film := ItemKit.mt(Color(0.86, 0.86, 0.8), 0, 0.3, 0, 0.1)
	for e in [-1.0, 1.0]:
		k.box(Vector3(0, 0.011, e * (l * 0.5 + 0.008)), Vector3(w * 0.96, 0.003, 0.026), film)
	k.ring(0.007, 0.0014, film, _t(Vector3(0, 0.0125, -l * 0.5 - 0.013)), 12)
	k.decal(Vector3(0, 0.0252, -0.004), Vector3(w * 0.4, 0, 0), Vector3(0, 0, -l * 0.27), label, film)
	var tb := ItemKit.mt(Color(0.85, 0.8, 0.68), 0, 0.3, 0, 0)
	var pts: Array = []
	for i in 15:
		var a := i * 0.62
		pts.append(Vector3(0.02 + sin(a) * (0.024 + i * 0.0012), 0.0035 + (0.0035 if i > 8 else 0.0), l * 0.5 + 0.022 + (1.0 - cos(a)) * 0.022))
	k.tube(pts, 0.0028, tb, Transform3D.IDENTITY, 6)
	k.lathe([Vector2(0, 0), Vector2(0.006, 0), Vector2(0.006, 0.022), Vector2(0.003, 0.028), Vector2(0, 0.028)], tb, _t(Vector3(0, 0.011, l * 0.5 + 0.016), Vector3(PI * 0.5, 0, 0)), 10)

# ---------------------------------------------------------------- junk
static func scrap(k: ItemKit, v: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 411 + v * 17
	var rusty := ItemKit.mt(Color(0.42, 0.38, 0.34), 0.7, 0.6, 1.0, 0.8)
	var paint := ItemKit.mt([Color(0.24, 0.36, 0.34), Color(0.5, 0.18, 0.12), Color(0.52, 0.42, 0.2), Color(0.28, 0.33, 0.38)][v % 4], 0.35, 0.6, 0.85, 0.9)
	for i in 3:
		k.sheet(g.randf_range(0.14, 0.24), g.randf_range(0.08, 0.15), 0.0028, paint if i == 1 else rusty, _t(Vector3(g.randf_range(-0.035, 0.035), 0.012 + i * 0.016, g.randf_range(-0.03, 0.03)), Vector3(g.randf_range(-0.2, 0.2), g.randf() * TAU, g.randf_range(-0.2, 0.2))),
			g.randf_range(-1.1, 1.1), 0.006, 0.12, v * 9 + i)
	match v % 4:
		0:
			# a length of pipe with an elbow on it
			k.tube([Vector3(-0.12, 0.05, 0.03), Vector3(0.05, 0.055, -0.01), Vector3(0.075, 0.058, -0.02), Vector3(0.085, 0.06, -0.045), Vector3(0.085, 0.058, -0.08)], 0.013, rusty, Transform3D.IDENTITY, 12)
			k.lathe([Vector2(0.013, 0), Vector2(0.0175, 0), Vector2(0.0175, 0.02), Vector2(0.013, 0.02)], rusty, _t(Vector3(-0.12, 0.05, 0.03), Vector3(0.0, 0.22, -PI * 0.5 + 0.03)), 8)
		1:
			k.gear(0.045, 14, 0.014, rusty, _t(Vector3(0.02, 0.06, 0.0), Vector3(0.25, 0.4, 0.12)))
			_bolt(k, rusty, _t(Vector3(-0.09, 0.012, 0.07), Vector3(0, 0.5, PI * 0.5)))
		2:
			# a spring and an angle iron
			var pts: Array = []
			for i in 61:
				var a := i * 0.62
				pts.append(Vector3(-0.07 + i * 0.0022, 0.068 + cos(a) * 0.014, 0.03 + sin(a) * 0.014))
			k.tube(pts, 0.0021, rusty, Transform3D.IDENTITY, 6)
			var ax := _t(Vector3(0.02, 0.05, -0.045), Vector3(0.1, 0.35, 0.03))
			k.box(Vector3(0, 0, 0), Vector3(0.22, 0.004, 0.03), rusty, ax)
			k.box(Vector3(0, 0.014, 0.0145), Vector3(0.22, 0.03, 0.004), rusty, ax)
		3:
			# a tap, and a hinge
			k.tube([Vector3(-0.06, 0.05, 0), Vector3(0.0, 0.052, 0), Vector3(0.03, 0.05, 0), Vector3(0.045, 0.03, 0)], 0.011, ItemKit.mt(BRASS, 0.8, 0.4, 0.7, 0.6), Transform3D.IDENTITY, 10)
			k.cyl(0.006, 0.03, rusty, _t(Vector3(-0.005, 0.058, 0)), -1.0, 8)
			k.box(Vector3(-0.005, 0.089, 0), Vector3(0.05, 0.007, 0.011), ItemKit.mt(Color(0.6, 0.12, 0.09), 0.2, 0.6, 0.6, 0.8))
			_bolt(k, rusty, _t(Vector3(0.08, 0.012, 0.06), Vector3(0, 1.2, PI * 0.5)))
	_bolt(k, rusty, _t(Vector3(0.1, 0.0115, -0.06), Vector3(0, 0.9 + v, PI * 0.5)))

static func _bolt(k: ItemKit, m: Dictionary, xf: Transform3D) -> void:
	k.lathe([Vector2(0, 0), Vector2(0.0115, 0), Vector2(0.0115, 0.007), Vector2(0, 0.007)], m, xf, 6)
	var pr: Array = [Vector2(0.0058, 0.007)]
	for i in 11:
		pr.append(Vector2(0.0062 if i % 2 == 0 else 0.005, 0.012 + i * 0.0026))
	pr.append(Vector2(0, 0.041))
	k.lathe(pr, m, xf, 10)

static func tape(k: ItemKit) -> void:
	var m := ItemKit.mt(Color(0.42, 0.44, 0.46), 0.25, 0.42, 0.08, 0.35)
	var h := 0.045
	k.lathe([Vector2(0.028, 0), Vector2(0.049, 0), Vector2(0.0505, 0.0015), Vector2(0.0505, h - 0.0015), Vector2(0.049, h), Vector2(0.028, h)], m, Transform3D.IDENTITY, 34)
	for i in 5:
		k.ring(0.031 + i * 0.004, 0.0004, m, _t(Vector3(0, h, 0)), 30)
	k.lathe([Vector2(0.028, h + 0.0004), Vector2(0.0262, h + 0.0004), Vector2(0.0262, 0), Vector2(0.028, 0)], ItemKit.mt(CARD, 0, 0.95, 0.1, 0.1), Transform3D.IDENTITY, 28)
	# the loose end, peeled off and stuck to the ground
	k.sheet(0.07, h * 0.97, 0.0007, m, _t(Vector3(0.058, h * 0.49, 0.034), Vector3(PI * 0.5, 0.85, 0)), 0.9, 0.0015, 0.05, 4)

static func coil(k: ItemKit) -> void:
	var m := ItemKit.mt(COPPER, 0.95, 0.24, 0.25, 0.3)
	var g := RandomNumberGenerator.new()
	g.seed = 9
	var pts: Array = []
	for i in 210:
		var a := i * 0.3
		var r := 0.05 + 0.0065 * sin(i * 0.93) + g.randf() * 0.001
		pts.append(Vector3(cos(a) * r, 0.0105 + 0.0075 * sin(i * 0.41 + 1.0), sin(a) * r))
	for i in 7:
		pts.append(Vector3(0.05 + i * 0.013, 0.012 - minf(i, 4) * 0.0024, 0.01 + i * 0.012 + sin(i) * 0.004))
	k.tube(pts, 0.0019, m, Transform3D.IDENTITY, 5)
	for a in [0.6, 2.7, 4.8]:
		k.ring(0.0125, 0.0022, ItemKit.mt(DARK, 0, 0.7, 0, 0.1), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(a) * 0.05, 0.0115, sin(a) * 0.05)), 12)

static func board(k: ItemKit, core := false) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 5 if core else 2
	var pcb := ItemKit.mt(Color(0.1, 0.28, 0.17), 0.05, 0.45, 0.12, 0.3)
	k.at = _t(Vector3(0, 0.004, 0), Vector3(0.0, 0, 0.03))
	k.box(Vector3(0, 0.0018, 0), Vector3(0.15, 0.002, 0.1), pcb, Transform3D.IDENTITY, 0.0004)
	k.decal(Vector3(0, 0.0028, 0), Vector3(0.0745, 0, 0), Vector3(0, 0, -0.0495), "pcb", pcb)
	var blk := ItemKit.mt(Color(0.05, 0.05, 0.055), 0, 0.42, 0, 0.35)
	var leg := ItemKit.mt(Color(0.7, 0.7, 0.68), 0.9, 0.3, 0.2, 0.2)
	for c in [[-0.045, -0.022, 0.03, 0.012], [0.0, -0.03, 0.022, 0.01], [0.042, 0.012, 0.018, 0.018], [-0.04, 0.018, 0.022, 0.01]]:
		k.box(Vector3(c[0], 0.0058, c[1]), Vector3(c[2], 0.0045, c[3]), blk, Transform3D.IDENTITY, 0.0007)
		var n := int(float(c[2]) / 0.004)
		for i in n:
			for e in [-1.0, 1.0]:
				k.box(Vector3(float(c[0]) + (i + 0.5 - n * 0.5) * 0.004, 0.0042, float(c[1]) + e * (float(c[3]) * 0.5 + 0.0012)), Vector3(0.0014, 0.0032, 0.0026), leg, Transform3D.IDENTITY, 0.0003)
	for i in 6:
		var p := Vector3(0.02 + (i % 3) * 0.013, 0.003, 0.032 - (i / 3) * 0.012)
		k.lathe([Vector2(0, 0), Vector2(0.0042, 0), Vector2(0.0044, 0.0125), Vector2(0.0036, 0.0135), Vector2(0, 0.0132)], ItemKit.mt([Color(0.1, 0.16, 0.36), Color(0.62, 0.32, 0.1), DARK][i % 3], 0.1, 0.4, 0, 0.2), _t(p), 12)
	for i in 5:
		k.tube([Vector3(-0.065 + i * 0.008, 0.003, 0.0), Vector3(-0.065 + i * 0.008, 0.007, 0.0015), Vector3(-0.065 + i * 0.008, 0.007, 0.0085), Vector3(-0.065 + i * 0.008, 0.003, 0.01)], 0.0013, ItemKit.mt([Color(0.75, 0.6, 0.4), Color(0.4, 0.55, 0.65)][i % 2], 0, 0.5, 0, 0), Transform3D.IDENTITY, 5)
	# a cut ribbon of wires off one end
	for i in 6:
		var z := -0.012 + i * 0.0045
		k.tube([Vector3(0.07, 0.004, z), Vector3(0.09, 0.012, z + sin(i) * 0.003), Vector3(0.108, 0.006 + (i % 3) * 0.003, z * 1.5 + 0.004)], 0.0016, ItemKit.mt([Color(0.65, 0.1, 0.08), Color(0.75, 0.62, 0.1), Color(0.12, 0.35, 0.55), DARK, Color(0.18, 0.45, 0.2), Color(0.75, 0.72, 0.66)][i], 0, 0.5, 0, 0.1), Transform3D.IDENTITY, 5)
	if core:
		k.box(Vector3(0.0, 0.011, 0.0), Vector3(0.036, 0.012, 0.036), ItemKit.mt(STEEL, 0.9, 0.3, 0.1, 0.4))
		k.box(Vector3(0.0, 0.0175, 0.0), Vector3(0.022, 0.002, 0.022), ItemKit.mt(Color(0.25, 0.8, 0.95), 0, 0.2, 0, 0, 0.8))
	k.at = Transform3D.IDENTITY

static func gears(k: ItemKit) -> void:
	k.gear(0.048, 18, 0.011, ItemKit.mt(Color(0.5, 0.49, 0.46), 0.85, 0.42, 0.75, 0.7), _t(Vector3(-0.018, 0.006, 0)))
	k.gear(0.034, 13, 0.01, ItemKit.mt(BRASS, 0.9, 0.35, 0.4, 0.6), _t(Vector3(0.034, 0.02, 0.014), Vector3(0.14, 0.2, -0.2)))
	k.gear(0.02, 10, 0.012, ItemKit.mt(IRON, 0.8, 0.5, 0.8, 0.7), _t(Vector3(0.05, 0.0065, -0.045)))
	_bolt(k, ItemKit.mt(IRON, 0.8, 0.5, 0.8, 0.7), _t(Vector3(-0.05, 0.0118, 0.06), Vector3(0, 0.4, PI * 0.5)))

static func jerry(k: ItemKit, v := 0) -> void:
	var m := ItemKit.mt([Color(0.48, 0.1, 0.07), Color(0.26, 0.29, 0.17), Color(0.52, 0.38, 0.12)][v % 3], 0.3, 0.52, 0.72, 0.9)
	var from := k.mark()
	k.box(Vector3(0, 0.135, 0), Vector3(0.215, 0.27, 0.095), m, Transform3D.IDENTITY, 0.017)
	# the pressed X on either side, a seam round the middle, three grips, the spout and its clamp
	for e in [-1.0, 1.0]:
		for a in [0.62, -0.62]:
			k.box(Vector3.ZERO, Vector3(0.2, 0.014, 0.006), m, _t(Vector3(0, 0.125, e * 0.0478), Vector3(0, 0, a)), 0.0028)
		k.decal(Vector3(0, 0.128, e * 0.0512), Vector3(e * 0.088, 0, 0), Vector3(0, 0.05, 0), "fuel", m)
	k.box(Vector3(0, 0.135, 0), Vector3(0.221, 0.276, 0.005), m, Transform3D.IDENTITY, 0.002)
	for z in [-0.028, 0.0, 0.028]:
		k.tube([Vector3(-0.045, 0.268, z), Vector3(-0.042, 0.293, z), Vector3(-0.03, 0.3, z), Vector3(0.035, 0.3, z), Vector3(0.047, 0.293, z), Vector3(0.05, 0.268, z)], 0.0068, m, Transform3D.IDENTITY, 8)
	k.lathe([Vector2(0.015, 0), Vector2(0.018, 0.0), Vector2(0.018, 0.018), Vector2(0.0205, 0.02), Vector2(0.0205, 0.03), Vector2(0, 0.032)], ItemKit.mt(STEEL, 0.85, 0.4, 0.6, 0.7), _t(Vector3(0.08, 0.258, 0), Vector3(0, 0, -0.5)), 16)
	k.dent(from, Vector3(-0.09, 0.07, 0.05), 0.07, Vector3(0.004, 0, -0.012))

static func ecell(k: ItemKit, col := Color(0.25, 0.75, 0.95)) -> void:
	k.at = _t(Vector3(0, 0.026, 0), LYING)
	var st := ItemKit.mt(STEEL, 0.9, 0.32, 0.3, 0.6)
	var dk := ItemKit.mt(Color(0.17, 0.18, 0.2), 0.4, 0.45, 0.2, 0.7)
	k.lathe([Vector2(0, -0.062), Vector2(0.009, -0.062), Vector2(0.009, -0.056), Vector2(0.021, -0.056), Vector2(0.025, -0.052), Vector2(0.025, -0.036), Vector2(0.022, -0.034), Vector2(0.022, -0.03)], st, Transform3D.IDENTITY, 22)
	k.lathe([Vector2(0.0205, -0.032), Vector2(0.0205, -0.02)], ItemKit.mt(col, 0, 0.2, 0, 0, 0.9), Transform3D.IDENTITY, 20)
	k.lathe([Vector2(0.0205, -0.022), Vector2(0.024, -0.02), Vector2(0.024, 0.022), Vector2(0.0205, 0.024)], dk, Transform3D.IDENTITY, 22)
	k.sleeve(0.024, -0.018, 0.02, "cell", dk, Transform3D.IDENTITY, 0.86)
	k.lathe([Vector2(0.0205, 0.022), Vector2(0.0205, 0.034)], ItemKit.mt(col, 0, 0.2, 0, 0, 0.9), Transform3D.IDENTITY, 20)
	k.lathe([Vector2(0.022, 0.032), Vector2(0.022, 0.036), Vector2(0.025, 0.038), Vector2(0.025, 0.05), Vector2(0.021, 0.054), Vector2(0.006, 0.054), Vector2(0.006, 0.062), Vector2(0, 0.062)], st, Transform3D.IDENTITY, 22)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		k.box(Vector3(cos(a) * 0.0235, 0, sin(a) * 0.0235), Vector3(0.004, 0.094, 0.004), st, Transform3D(Basis(Vector3.UP, 0), Vector3.ZERO), 0.0008)
	k.at = Transform3D.IDENTITY

# ---------------------------------------------------------------- food
static func _paper(k: ItemKit, v := 0) -> void:
	k.sheet(0.21, 0.15, 0.0008, ItemKit.mt(PAPER, 0, 0.95, 0.25, 0.0), _t(Vector3(0, 0.004, 0), Vector3(0, 0.2 + v, 0)), 0.15, 0.004, 0.05, 3 + v)

static func jerky(k: ItemKit) -> void:
	_paper(k)
	for i in 5:
		k.sheet(0.13 - i * 0.008, 0.026, 0.0065, ItemKit.mt([Color(0.3, 0.12, 0.06), Color(0.38, 0.17, 0.08), Color(0.24, 0.09, 0.05)][i % 3], 0, 0.5, 0.12, 0.1), _t(Vector3((i % 2) * 0.012, 0.012 + (i / 3) * 0.009, -0.045 + (i % 3) * 0.032 + (i / 3) * 0.014), Vector3(0.06, 0.12 - i * 0.09, 0.02)), 0.35 - i * 0.12, 0.003, 0.09, 20 + i)

static func steak(k: ItemKit, bone := false) -> void:
	_paper(k, 1)
	var f := k.mark()
	k.box(Vector3(0, 0.021, 0), Vector3(0.14, 0.03, 0.092), ItemKit.mt(Color(0.42, 0.1, 0.08) if not bone else Color(0.55, 0.28, 0.2), 0, 0.42, 0.0, 0.0), Transform3D.IDENTITY, 0.014)
	k.dent(f, Vector3(-0.07, 0.02, 0.046), 0.06, Vector3(0.022, 0, -0.016))
	k.tube([Vector3(-0.055, 0.022, -0.044), Vector3(0.0, 0.022, -0.049), Vector3(0.05, 0.022, -0.043), Vector3(0.068, 0.022, -0.015), Vector3(0.068, 0.022, 0.02)], 0.0125, ItemKit.mt(Color(0.8, 0.7, 0.52), 0, 0.5, 0, 0), Transform3D.IDENTITY, 8)
	for i in 4:
		k.box(Vector3(-0.045 + i * 0.027, 0.0362, 0.002), Vector3(0.006, 0.0018, 0.075), ItemKit.mt(Color(0.09, 0.04, 0.03), 0, 0.8, 0, 0), _t(Vector3.ZERO, Vector3(0, 0.25, 0)), 0.0006)
	if bone:
		k.tube([Vector3(0.05, 0.022, 0.01), Vector3(0.115, 0.022, 0.028)], 0.0075, ItemKit.mt(Color(0.78, 0.72, 0.58), 0, 0.6, 0.0, 0.1), Transform3D.IDENTITY, 8)

static func bundle(k: ItemKit, leaf: Color, stem: Color, sd := 1, bloom := Color.BLACK) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = sd
	for i in 11:
		var a := g.randf_range(-0.28, 0.28)
		var z := g.randf_range(-0.012, 0.012)
		var y := 0.006 + g.randf() * 0.016
		var tip := Vector3(0.1 + g.randf() * 0.03, y + 0.008, z + sin(a) * 0.11)
		k.tube([Vector3(-0.07 - g.randf() * 0.02, y * 0.7, z - sin(a) * 0.04), Vector3(0, y, z), tip], 0.0018, ItemKit.mt(stem, 0, 0.9, 0, 0), Transform3D.IDENTITY, 4, 0.0009)
		for j in 5:
			var p := Vector3(0, y, z).lerp(tip, 0.25 + j * 0.18)
			k.sheet(0.03 - j * 0.002, 0.012, 0.0007, ItemKit.mt(leaf.lerp(stem, g.randf() * 0.4), 0, 0.85, 0.06, 0.0), _t(p, Vector3(g.randf_range(-0.7, 0.7), a + (1.0 if j % 2 else -1.0) * 0.8, 0.35)), 0.7, 0.0015, 0.3, i * 7 + j, 2, 1)
		if bloom != Color.BLACK and i % 3 == 0:
			k.lathe([Vector2(0, -0.004), Vector2(0.006, 0), Vector2(0.004, 0.006), Vector2(0, 0.007)], ItemKit.mt(bloom, 0, 0.7, 0, 0), _t(tip), 8)
	k.ring(0.0145, 0.0022, ItemKit.mt(Color(0.62, 0.5, 0.32), 0, 0.95, 0, 0), _t(Vector3(-0.012, 0.014, 0), LYING), 14)
	k.ring(0.0145, 0.0022, ItemKit.mt(Color(0.62, 0.5, 0.32), 0, 0.95, 0, 0), _t(Vector3(-0.016, 0.014, 0), Vector3(0.2, 0, PI * 0.5 + 0.1)), 14)

static func carton(k: ItemKit, label: String, s := Vector3(0.145, 0.21, 0.05), col := Color(0.8, 0.62, 0.14)) -> void:
	var m := ItemKit.mt(col, 0, 0.9, 0.18, 0.5)
	var f := k.mark()
	k.box(Vector3(0, s.y * 0.5, 0), s, m, Transform3D.IDENTITY, 0.0014)
	for e in [-1.0, 1.0]:
		k.decal(Vector3(0, s.y * 0.6, e * s.z * 0.5), Vector3(e * s.x * 0.5, 0, 0), Vector3(0, s.y * 0.36, 0), label, m)
	k.sheet(s.x * 0.98, s.z * 0.9, 0.0012, m, _t(Vector3(0, s.y + 0.012, -s.z * 0.42), Vector3(-0.9, 0, 0)), 0.1, 0.001, 0.02, 6)
	k.dent(f, Vector3(s.x * 0.5, s.y * 0.9, 0), 0.07, Vector3(-0.014, -0.008, 0.004))

# ---------------------------------------------------------------- thrown
static func pineapple(k: ItemKit) -> void:
	var m := ItemKit.mt(Color(0.23, 0.27, 0.15), 0.35, 0.6, 0.5, 0.9)
	var st := ItemKit.mt(STEEL, 0.85, 0.4, 0.45, 0.7)
	k.at = _t(Vector3(0, 0.031, 0), Vector3(0.0, 0.4, PI * 0.5 - 0.12))
	k.lathe([Vector2(0, -0.043), Vector2(0.018, -0.041), Vector2(0.026, -0.03), Vector2(0.0275, 0), Vector2(0.025, 0.024), Vector2(0.014, 0.036), Vector2(0.011, 0.04)], ItemKit.mt(Color(0.13, 0.15, 0.09), 0.3, 0.8, 0.5, 0.2), Transform3D.IDENTITY, 20)
	for j in 5:
		var y := -0.031 + j * 0.0142
		var r: float = [0.0245, 0.0275, 0.0285, 0.027, 0.023][j]
		for i in 9:
			var a := (i + 0.5) * TAU / 9.0
			k.box(Vector3.ZERO, Vector3(0.007, 0.0112, r * 0.58), m, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r, y, sin(a) * r)), 0.0016)
	k.lathe([Vector2(0.012, 0.036), Vector2(0.012, 0.05), Vector2(0.0085, 0.054), Vector2(0, 0.054)], st, Transform3D.IDENTITY, 14)
	k.sheet(0.075, 0.011, 0.0018, st, _t(Vector3(0.0255, 0.021, 0), Vector3(0, 0, -PI * 0.5 - 0.12)), 0.5, 0.0, 0.0, 1)
	k.tube([Vector3(0, 0.046, -0.014), Vector3(0, 0.046, 0.017)], 0.0014, st, Transform3D.IDENTITY, 6)
	k.ring(0.011, 0.0013, st, _t(Vector3(0, 0.046, 0.028), Vector3(0, 0, PI * 0.5)), 18)
	k.at = Transform3D.IDENTITY

static func pipebomb(k: ItemKit) -> void:
	var p := ItemKit.mt(Color(0.38, 0.37, 0.36), 0.8, 0.5, 0.9, 0.8)
	k.at = _t(Vector3(0, 0.029, 0), LYING)
	k.lathe([Vector2(0.021, -0.07), Vector2(0.021, 0.07)], p, Transform3D.IDENTITY, 18)
	for e in [-1.0, 1.0]:
		k.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.0275, 0.003), Vector2(0.0275, 0.018), Vector2(0.0255, 0.021), Vector2(0.021, 0.021)], p, _t(Vector3(0, e * 0.082, 0), Vector3(PI if e > 0 else 0.0, 0, 0)), 14)
	k.lathe([Vector2(0.0222, -0.03), Vector2(0.0225, -0.028), Vector2(0.0225, 0.012), Vector2(0.0222, 0.014)], ItemKit.mt(Color(0.34, 0.35, 0.36), 0.15, 0.5, 0.05, 0.2), Transform3D.IDENTITY, 18)
	# a timer strapped on, its wires
	k.box(Vector3(0.029, -0.008, 0), Vector3(0.014, 0.034, 0.028), ItemKit.mt(Color(0.62, 0.55, 0.42), 0, 0.6, 0.15, 0.6))
	k.cyl(0.0105, 0.002, ItemKit.mt(Color(0.88, 0.85, 0.75), 0, 0.5, 0, 0.1), _t(Vector3(0.0355, -0.008, 0), Vector3(0, 0, -PI * 0.5)), -1.0, 16)
	k.box(Vector3(0.0382, -0.005, 0), Vector3(0.001, 0.0065, 0.0014), ItemKit.mt(Color(0.6, 0.08, 0.05), 0, 0.5, 0, 0))
	for c in [[Color(0.65, 0.1, 0.07), -0.006], [Color(0.1, 0.12, 0.35), 0.006]]:
		k.tube([Vector3(0.03, 0.009, c[1]), Vector3(0.036, 0.03, float(c[1]) * 2.0), Vector3(0.03, 0.055, float(c[1]) * 1.5), Vector3(0.012, 0.084, float(c[1]))], 0.0015, ItemKit.mt(c[0], 0, 0.5, 0, 0), Transform3D.IDENTITY, 5)
	k.at = Transform3D.IDENTITY

static func sticks(k: ItemKit) -> void:
	for q in [[0.0165, -0.0172], [0.0165, 0.0172], [0.045, 0.0]]:
		var xf := _t(Vector3(0, q[0], q[1]), LYING)
		k.cyl(0.0165, 0.2, ItemKit.mt(Color(0.56, 0.12, 0.08), 0, 0.85, 0.12, 0.3), xf * _t(Vector3(0, -0.1, 0)), -1.0, 16)
		k.sleeve(0.0165, -0.045, 0.045, "dynamite", ItemKit.mt(PAPER, 0, 0.9, 0.1, 0.2), xf * _t(Vector3.ZERO, Vector3(0, -PI * 0.5, 0)), 0.9)
		k.tube([Vector3(0.1, q[0], q[1]), Vector3(0.125, float(q[0]) + 0.012, float(q[1]) * 0.6), Vector3(0.15, 0.04, 0.004), Vector3(0.175, 0.012, 0.02)], 0.0018, ItemKit.mt(Color(0.5, 0.46, 0.36), 0, 0.9, 0, 0), Transform3D.IDENTITY, 5)
	for x in [-0.07, 0.07]:
		k.box(Vector3(x, 0.031, 0), Vector3(0.016, 0.066, 0.073), ItemKit.mt(Color(0.2, 0.2, 0.2), 0, 0.6, 0, 0.1), Transform3D.IDENTITY, 0.016)

# ---------------------------------------------------------------- papers
static func book(k: ItemKit, cover: Color, s := Vector3(0.15, 0.03, 0.21)) -> void:
	var m := ItemKit.mt(cover, 0, 0.8, 0.22, 0.75)
	for y in [0.0016, s.y - 0.0016]:
		k.box(Vector3(0, y, 0), Vector3(s.x, 0.0032, s.z), m, Transform3D.IDENTITY, 0.0012)
	k.box(Vector3(-s.x * 0.5 + 0.002, s.y * 0.5, 0), Vector3(0.0045, s.y, s.z), m, Transform3D.IDENTITY, 0.0018)
	var pg := ItemKit.mt(Color(0.74, 0.66, 0.5), 0, 0.95, 0.12, 0)
	for i in 7:
		k.box(Vector3(0.002 + (i % 3) * 0.0008, 0.0045 + i * (s.y - 0.008) / 7.0 + 0.0008, 0), Vector3(s.x - 0.009, (s.y - 0.008) / 7.0 * 0.86, s.z - 0.01), pg, Transform3D.IDENTITY, 0.0004)
	k.decal(Vector3(0.004, s.y, -0.03), Vector3(s.x * 0.3, 0, 0), Vector3(0, 0, -0.026), "page", m)
	k.box(Vector3(0.03, s.y * 0.6, s.z * 0.5 + 0.008), Vector3(0.007, 0.0008, 0.03), ItemKit.mt(Color(0.5, 0.1, 0.08), 0, 0.8, 0, 0), Transform3D.IDENTITY, 0.0002)

static func papers(k: ItemKit, n := 3) -> void:
	for i in n:
		var xf := _t(Vector3(i * 0.008 - 0.008, 0.0035 + i * 0.0022, i * 0.01 - 0.01), Vector3(0, -0.25 + i * 0.27, 0))
		k.sheet(0.15, 0.21, 0.0006, ItemKit.mt(PAPER, 0, 0.95, 0.16, 0), xf, 0.12, 0.0022, 0.012, 8 + i)
		if i == n - 1:
			k.decal(Vector3(0, 0.0035, 0), Vector3(0.062, 0, 0), Vector3(0, 0, -0.085), "page", ItemKit.mt(PAPER, 0, 0.95, 0.1, 0), xf)

static func cassette(k: ItemKit) -> void:
	var m := ItemKit.mt(Color(0.13, 0.13, 0.14), 0, 0.5, 0.05, 0.7)
	k.box(Vector3(0, 0.0095, 0), Vector3(0.112, 0.019, 0.072), m, Transform3D.IDENTITY, 0.003)
	k.box(Vector3(0, 0.0105, 0.031), Vector3(0.076, 0.0215, 0.014), m, Transform3D.IDENTITY, 0.002)
	k.decal(Vector3(0, 0.0191, -0.006), Vector3(0.052, 0, 0), Vector3(0, 0, -0.026), "tape", m)
	for e in [-1.0, 1.0]:
		k.lathe([Vector2(0.004, 0.0188), Vector2(0.0075, 0.0188), Vector2(0.0072, 0.0205), Vector2(0.0042, 0.0205)], ItemKit.mt(Color(0.75, 0.72, 0.66), 0, 0.5, 0, 0.2), _t(Vector3(e * 0.021, 0, 0.0085)), 10)
		for z in [-0.032, 0.032]:
			k.cyl(0.002, 0.0008, ItemKit.mt(STEEL, 0.9, 0.3, 0.3, 0.3), _t(Vector3(e * 0.0525, 0.0188, z)), -1.0, 8)

# ---------------------------------------------------------------- clothes and armour
# folded once and once again, its collar turned out, a sleeve hanging loose
static func folded(k: ItemKit, col: Color, trim: Color, leather := false) -> void:
	var m := ItemKit.mt(col, 0, 0.55 if leather else 0.95, 0.12 if leather else 0.06, 0.75 if leather else 0.08)
	var t := ItemKit.mt(trim, 0, 0.8, 0.05, 0.3)
	var hs := [0.012, 0.036, 0.059]
	for i in 3:
		k.sheet(0.33 - i * 0.012, 0.26 - i * 0.01, 0.02, m, _t(Vector3(0, hs[i], i * 0.004), Vector3(0, i * 0.035 - 0.03, 0)), 0.12, 0.0035, 0.018, 31 + i)
	# the fold down one side
	for y in [0.024, 0.047]:
		k.tube([Vector3(-0.16, y, -0.115), Vector3(-0.163, y + 0.002, 0.0), Vector3(-0.158, y, 0.12)], 0.0165, m, Transform3D.IDENTITY, 10)
	for e in [-1.0, 1.0]:
		k.sheet(0.085, 0.04, 0.006, m, _t(Vector3(e * 0.038, 0.078, -0.098), Vector3(0.25, e * -0.55, e * -0.12)), 0.25, 0.002, 0.03, 44)
	k.sheet(0.19, 0.075, 0.013, m, _t(Vector3(0.15, 0.052, 0.07), Vector3(0.0, -0.5, -0.42)), 0.5, 0.005, 0.03, 47)
	k.box(Vector3(0.002, 0.0745, 0.02), Vector3(0.006, 0.0025, 0.19), t, Transform3D.IDENTITY, 0.0008)
	for i in 4:
		k.cyl(0.0052, 0.0025, ItemKit.mt(BRASS, 0.8, 0.4, 0.4, 0.4), _t(Vector3(0.014, 0.0735, -0.05 + i * 0.043)), -1.0, 10)

# a breastplate lying on its back, its straps out to the sides, the helmet beside it
static func plate(k: ItemKit, col: Color, metal: float, rust: float, visor := Color.BLACK, spikes := false, soft := false) -> void:
	var m := ItemKit.mt(col, metal, 0.6 if soft else 0.48, rust, 0.95)
	var st := ItemKit.mt(Color(0.2, 0.14, 0.09), 0, 0.85, 0.05, 0.4)
	var f := k.mark()
	k.sheet(0.42, 0.4, 0.016 if soft else 0.009, m, _t(Vector3(0, 0.092, 0)), -1.9, 0.003, 0.05, 3)
	k.sheet(0.3, 0.17, 0.008, m, _t(Vector3(0, 0.104, -0.06)), -1.35, 0.002, 0.03, 5)
	if not soft:
		k.box(Vector3(0, 0.106, 0.045), Vector3(0.018, 0.012, 0.2), m, Transform3D.IDENTITY, 0.005)
		k.dent(f, Vector3(0.09, 0.09, 0.09), 0.08, Vector3(-0.006, -0.018, 0))
	else:
		for x in [-0.075, 0.0, 0.075]:
			k.box(Vector3(x, 0.1 - absf(x) * 0.12, 0.105), Vector3(0.06, 0.028, 0.085), m, _t(Vector3.ZERO, Vector3(0, 0, -x * 1.2)), 0.007)
	for e in [-1.0, 1.0]:
		k.sheet(0.15, 0.13, 0.007, m, _t(Vector3(e * 0.185, 0.062, -0.13), Vector3(0, 0, e * -0.55)), -1.2, 0.002, 0.05, 7)
		k.sheet(0.16, 0.03, 0.004, st, _t(Vector3(e * 0.2, 0.012, 0.07), Vector3(0, e * 0.3, e * -0.1)), 0.3, 0.004, 0.02, 9)
		k.box(Vector3(e * 0.25, 0.014, 0.085), Vector3(0.026, 0.008, 0.036), ItemKit.mt(STEEL, 0.85, 0.4, 0.5, 0.6))
		for i in 4:
			k.lathe([Vector2(0.006, 0), Vector2(0.0045, 0.003), Vector2(0, 0.0042)], ItemKit.mt(STEEL, 0.85, 0.4, 0.5, 0.6), _t(Vector3(e * 0.125, 0.0835, -0.1 + i * 0.07), Vector3(0, 0, -e * 0.62)), 8)
	if spikes:
		for i in 5:
			var a := -0.7 + i * 0.35
			k.lathe([Vector2(0.011, 0), Vector2(0.0, 0.055)], ItemKit.mt(IRON, 0.8, 0.5, 0.8, 0.7), _t(Vector3(-0.19 + i * 0.012, 0.085, -0.17 + i * 0.022), Vector3(0, 0, 0.7 - a * 0.3)), 8)
	helmet(k, _t(Vector3(0.33, 0.0, 0.07), Vector3(0, -0.5, 0)), m, visor)

static func helmet(k: ItemKit, xf: Transform3D, m: Dictionary, visor: Color) -> void:
	k.lathe([Vector2(0.118, 0.028), Vector2(0.124, 0.03), Vector2(0.123, 0.036), Vector2(0.114, 0.042), Vector2(0.112, 0.08), Vector2(0.1, 0.122), Vector2(0.074, 0.152), Vector2(0.036, 0.168), Vector2(0, 0.171)], m, xf, 26)
	k.box(Vector3(0, 0.152, -0.01), Vector3(0.016, 0.03, 0.14), m, xf, 0.006)
	k.lathe([Vector2(0.116, 0.03), Vector2(0.104, 0.028), Vector2(0.1, 0.05), Vector2(0, 0.12)], ItemKit.mt(DARK, 0, 0.9, 0, 0), xf, 18)
	if visor != Color.BLACK:
		var b := ItemKit.mt(visor, 0.2, 0.1, 0.02, 0.5, 0.04)
		for i in 7:
			var a := PI * 0.5 + (i - 3) * 0.22
			k.box(Vector3.ZERO, Vector3(0.028, 0.05, 0.006), b, xf * Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 0.118, 0.068, sin(a) * 0.118)), 0.002)
		k.lathe([Vector2(0.117, 0.095), Vector2(0.122, 0.097), Vector2(0.119, 0.103)], m, xf, 26)
	for e in [-1.0, 1.0]:
		k.lathe([Vector2(0.02, 0), Vector2(0.02, 0.008), Vector2(0.012, 0.012), Vector2(0, 0.012)], m, xf * _t(Vector3(e * 0.11, 0.065, 0), Vector3(0, 0, -e * PI * 0.5)), 14)
	k.tube([Vector3(-0.108, 0.035, 0.01), Vector3(-0.08, 0.006, 0.09), Vector3(0.02, 0.004, 0.13), Vector3(0.1, 0.03, 0.02)], 0.005, ItemKit.mt(Color(0.2, 0.14, 0.09), 0, 0.85, 0, 0.3), xf, 6)

static func gasmask(k: ItemKit, xf: Transform3D) -> void:
	var r := ItemKit.mt(Color(0.13, 0.135, 0.13), 0, 0.55, 0.0, 0.5)
	var st := ItemKit.mt(STEEL, 0.85, 0.35, 0.4, 0.5)
	k.lathe([Vector2(0.075, 0), Vector2(0.078, 0.01), Vector2(0.07, 0.045), Vector2(0.05, 0.07), Vector2(0.02, 0.082), Vector2(0, 0.083)], r, xf, 22)
	for e in [-1.0, 1.0]:
		var at := xf * _t(Vector3(e * 0.032, 0.063, -0.022), Vector3(-0.42, 0, -e * 0.42))
		k.lathe([Vector2(0.021, -0.006), Vector2(0.024, 0.0), Vector2(0.024, 0.006), Vector2(0.02, 0.008)], st, at, 18)
		k.lathe([Vector2(0.0205, 0.005), Vector2(0.012, 0.0075), Vector2(0, 0.0082)], ItemKit.mt(Color(0.32, 0.42, 0.36), 0.3, 0.06, 0, 0.2), at, 16)
	var fx := xf * _t(Vector3(0, 0.062, 0.038), Vector3(0.75, 0, 0))
	k.lathe([Vector2(0.02, 0), Vector2(0.02, 0.014), Vector2(0.031, 0.016), Vector2(0.031, 0.022), Vector2(0.0295, 0.024), Vector2(0.031, 0.026), Vector2(0.031, 0.046), Vector2(0.027, 0.05), Vector2(0, 0.05)], ItemKit.mt(Color(0.36, 0.38, 0.24), 0.4, 0.5, 0.5, 0.7), fx, 20)
	k.tube([Vector3(-0.07, 0.012, 0.0), Vector3(-0.1, 0.006, 0.05), Vector3(-0.05, 0.004, 0.1), Vector3(0.05, 0.004, 0.095), Vector3(0.075, 0.012, 0.01)], 0.005, r, xf, 6)

# ---------------------------------------------------------------- parts, keys and cases
static func part(k: ItemKit, col: Color, glow := Color.BLACK, label := "") -> void:
	k.at = _t(Vector3(0, 0.046, 0), LYING)
	var st := ItemKit.mt(col, 0.85, 0.35, 0.4, 0.75)
	var dk := ItemKit.mt(IRON, 0.8, 0.5, 0.55, 0.7)
	k.lathe([Vector2(0, -0.085), Vector2(0.018, -0.085), Vector2(0.018, -0.07), Vector2(0.042, -0.07), Vector2(0.045, -0.067), Vector2(0.045, -0.056), Vector2(0.034, -0.053), Vector2(0.034, -0.03)], st, Transform3D.IDENTITY, 24)
	for i in 5:
		k.lathe([Vector2(0.03, -0.03 + i * 0.011), Vector2(0.0385, -0.029 + i * 0.011), Vector2(0.0385, -0.0245 + i * 0.011), Vector2(0.03, -0.0235 + i * 0.011)], dk, Transform3D.IDENTITY, 22)
	k.lathe([Vector2(0.031, -0.03), Vector2(0.031, 0.026)], ItemKit.mt(glow if glow != Color.BLACK else col * 0.6, 0.1, 0.25, 0, 0, 0.7 if glow != Color.BLACK else 0.0), Transform3D.IDENTITY, 20)
	k.lathe([Vector2(0.034, 0.026), Vector2(0.034, 0.053), Vector2(0.045, 0.056), Vector2(0.045, 0.067), Vector2(0.042, 0.07), Vector2(0.022, 0.07), Vector2(0.022, 0.084), Vector2(0.012, 0.084), Vector2(0.012, 0.1), Vector2(0, 0.1)], st, Transform3D.IDENTITY, 24)
	if label != "":
		k.sleeve(0.0342, 0.028, 0.052, label, st, Transform3D.IDENTITY, 0.5)
	for e in [-0.0615, 0.0615]:
		for i in 6:
			var a := i * TAU / 6.0
			k.lathe([Vector2(0, -0.0075), Vector2(0.0042, -0.0075), Vector2(0.0042, 0.0075), Vector2(0, 0.0075)], dk, _t(Vector3(cos(a) * 0.0385, float(e), sin(a) * 0.0385)), 6)
	k.tube([Vector3(0.03, -0.06, 0.0), Vector3(0.056, -0.05, 0.0), Vector3(0.056, 0.05, 0.0), Vector3(0.03, 0.06, 0.0)], 0.0045, ItemKit.mt(COPPER, 0.9, 0.3, 0.4, 0.4))
	k.at = Transform3D.IDENTITY

static func key(k: ItemKit, col := BRASS) -> void:
	var m := ItemKit.mt(col, 0.9, 0.34, 0.35, 0.6)
	k.ring(0.0135, 0.0027, m, _t(Vector3(-0.034, 0.003, 0)), 20)
	k.tube([Vector3(-0.021, 0.0032, 0), Vector3(0.036, 0.0032, 0)], 0.0026, m, Transform3D.IDENTITY, 8)
	k.box(Vector3(0.027, 0.0032, 0.0062), Vector3(0.005, 0.0034, 0.01), m)
	k.box(Vector3(0.0345, 0.0032, 0.0074), Vector3(0.004, 0.0034, 0.0125), m)
	# its paper tag on a loop of string
	k.ring(0.011, 0.0007, ItemKit.mt(PAPER, 0, 0.9, 0, 0), _t(Vector3(-0.056, 0.002, 0.004)), 14)
	k.sheet(0.04, 0.022, 0.0008, ItemKit.mt(PAPER, 0, 0.95, 0.2, 0.1), _t(Vector3(-0.083, 0.003, 0.012), Vector3(0, -0.4, 0.05)), 0.3, 0.0006, 0.03, 3)

static func canister(k: ItemKit, body: Color, band: Color, glow := 0.0, h := 0.105) -> void:
	k.at = _t(Vector3(0, 0.031, 0), Vector3(0, 0.3, PI * 0.5 - 0.06))
	var m := ItemKit.mt(body, 0.35, 0.5, 0.5, 0.9)
	var b := ItemKit.mt(band, 0.1, 0.4 if glow > 0.0 else 0.6, 0.15, 0.6, glow)
	var st := ItemKit.mt(STEEL, 0.85, 0.4, 0.45, 0.7)
	var y0 := -h * 0.5
	k.lathe([Vector2(0, y0), Vector2(0.024, y0), Vector2(0.029, y0 + 0.004), Vector2(0.029, y0 + 0.009), Vector2(0.0275, y0 + 0.011), Vector2(0.0275, y0 + h * 0.34)], m, Transform3D.IDENTITY, 22)
	k.lathe([Vector2(0.0275, y0 + h * 0.34), Vector2(0.0284, y0 + h * 0.35), Vector2(0.0284, y0 + h * 0.52), Vector2(0.0275, y0 + h * 0.53)], b, Transform3D.IDENTITY, 22)
	k.lathe([Vector2(0.0275, y0 + h * 0.53), Vector2(0.0275, y0 + h * 0.86), Vector2(0.029, y0 + h * 0.88), Vector2(0.029, y0 + h * 0.93), Vector2(0.022, y0 + h), Vector2(0.012, y0 + h)], m, Transform3D.IDENTITY, 22)
	for i in 6:
		var a := i * TAU / 6.0
		k.cyl(0.0042, 0.0012, ItemKit.mt(DARK, 0, 0.9, 0, 0), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -PI * 0.5), Vector3(cos(a) * 0.0272, y0 + h * 0.72, sin(a) * 0.0272)), -1.0, 8)
	k.lathe([Vector2(0.013, h * 0.5), Vector2(0.013, h * 0.5 + 0.016), Vector2(0.008, h * 0.5 + 0.02), Vector2(0, h * 0.5 + 0.02)], st, Transform3D.IDENTITY, 14)
	k.sheet(0.085, 0.012, 0.0018, st, _t(Vector3(0.0305, h * 0.5 - 0.024, 0), Vector3(0, 0, -PI * 0.5 - 0.06)), 0.35, 0, 0, 1)
	k.tube([Vector3(0, h * 0.5 + 0.011, -0.015), Vector3(0, h * 0.5 + 0.011, 0.018)], 0.0014, st, Transform3D.IDENTITY, 6)
	k.ring(0.011, 0.0013, st, _t(Vector3(0, h * 0.5 + 0.011, 0.029), LYING), 18)
	k.at = Transform3D.IDENTITY

static func toolroll(k: ItemKit) -> void:
	var c := ItemKit.mt(Color(0.36, 0.3, 0.2), 0, 0.95, 0.12, 0.1)
	var x := _t(Vector3(0, 0.038, 0), LYING)
	k.lathe([Vector2(0, -0.1), Vector2(0.034, -0.1), Vector2(0.038, -0.092), Vector2(0.036, 0.0), Vector2(0.038, 0.09), Vector2(0.034, 0.1), Vector2(0, 0.1)], c, x, 20)
	k.sheet(0.06, 0.196, 0.004, c, _t(Vector3(0.0, 0.006, 0.045), Vector3(0, PI * 0.5, 0)), 0.4, 0.003, 0.02, 5)
	for y in [-0.045, 0.045]:
		k.ring(0.0385, 0.0035, ItemKit.mt(Color(0.24, 0.13, 0.07), 0, 0.8, 0, 0.5), x * _t(Vector3(0, y, 0)), 22)
	var st := ItemKit.mt(STEEL, 0.9, 0.32, 0.45, 0.6)
	for i in 5:
		var a := i * TAU / 5.0
		var p := Vector3(0.1, 0.038 + sin(a) * 0.016, cos(a) * 0.016)
		k.tube([p, p + Vector3(0.035 + (i % 3) * 0.012, 0, 0)], 0.0035 + (i % 2) * 0.0015, st if i % 2 == 0 else ItemKit.mt(WOOD, 0, 0.7, 0, 0.5), Transform3D.IDENTITY, 8)
		if i % 2 == 0:
			k.box(p + Vector3(0.042 + (i % 3) * 0.012, 0, 0), Vector3(0.016, 0.006, 0.015), st)

static func hide(k: ItemKit, col: Color, w := 0.38, d := 0.3) -> void:
	k.sheet(w, d, 0.011, ItemKit.mt(col, 0, 0.98, 0.0, 0.0), _t(Vector3(0, 0.014, 0), Vector3(0, 0.3, 0)), 0.14, 0.009, 0.17, 12)
	k.sheet(w * 0.55, d * 0.5, 0.01, ItemKit.mt(col.lerp(Color(0.66, 0.54, 0.4), 0.55), 0, 0.95, 0.0, 0.0), _t(Vector3(w * 0.12, 0.029, -d * 0.1), Vector3(0.05, 0.75, 0)), -0.3, 0.006, 0.16, 19)

static func strongbox(k: ItemKit, s: Vector3, col: Color, label := "") -> void:
	var m := ItemKit.mt(col, 0.45, 0.52, 0.66, 0.9)
	var st := ItemKit.mt(STEEL, 0.85, 0.42, 0.6, 0.7)
	var f := k.mark()
	k.box(Vector3(0, s.y * 0.38, 0), Vector3(s.x, s.y * 0.76, s.z), m, Transform3D.IDENTITY, 0.006)
	k.box(Vector3(0, s.y * 0.88, 0), Vector3(s.x * 1.02, s.y * 0.24, s.z * 1.03), m, Transform3D.IDENTITY, 0.008)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.box(Vector3(x * s.x * 0.485, s.y * 0.14, z * s.z * 0.485), Vector3(s.x * 0.09, s.y * 0.26, s.z * 0.1), st, Transform3D.IDENTITY, 0.004)
	k.box(Vector3(0, s.y * 0.72, s.z * 0.515), Vector3(s.x * 0.13, s.y * 0.34, 0.009), st)
	k.ring(s.y * 0.08, 0.003, st, _t(Vector3(0, s.y * 0.56, s.z * 0.53), Vector3(PI * 0.5, 0, 0)), 14)
	k.tube([Vector3(-s.x * 0.17, s.y, 0), Vector3(-s.x * 0.15, s.y * 1.16, 0), Vector3(s.x * 0.15, s.y * 1.16, 0), Vector3(s.x * 0.17, s.y, 0)], 0.005, st)
	if label != "":
		k.decal(Vector3(0, s.y * 0.38, -s.z * 0.5), Vector3(-s.x * 0.4, 0, 0), Vector3(0, s.y * 0.28, 0), label, m)
	k.dent(f, Vector3(s.x * 0.4, s.y * 0.3, s.z * 0.5), s.x * 0.3, Vector3(0, 0, -s.z * 0.06))

static func veg(k: ItemKit, id: String) -> void:
	match id:
		"gr_tomato":
			for p in [Vector3(0, 0, 0), Vector3(0.058, 0, 0.018), Vector3(0.02, 0, 0.056)]:
				k.lathe([Vector2(0, 0.001), Vector2(0.018, 0.004), Vector2(0.029, 0.02), Vector2(0.028, 0.034), Vector2(0.015, 0.045), Vector2(0, 0.041)], ItemKit.mt(Color(0.62, 0.12, 0.05), 0, 0.28, 0, 0), _t(p), 18)
				for i in 5:
					k.sheet(0.018, 0.005, 0.0008, ItemKit.mt(Color(0.2, 0.32, 0.1), 0, 0.8, 0, 0), Transform3D(Basis(Vector3.UP, i * TAU / 5.0) * Basis(Vector3.BACK, -0.1), p + Vector3(cos(i * TAU / 5.0) * 0.008, 0.0445, -sin(i * TAU / 5.0) * 0.008)), -0.7, 0, 0.1, i)
		"gr_squash":
			var x := _t(Vector3(0, 0.04, 0), LYING)
			k.lathe([Vector2(0, -0.07), Vector2(0.026, -0.066), Vector2(0.041, -0.04), Vector2(0.038, 0.0), Vector2(0.024, 0.04), Vector2(0.018, 0.07), Vector2(0.007, 0.08), Vector2(0.006, 0.095), Vector2(0, 0.096)], ItemKit.mt(Color(0.66, 0.42, 0.1), 0, 0.5, 0.05, 0.2), x, 18)
		"gr_greens":
			for i in 9:
				var a := i * 0.7
				k.sheet(0.13, 0.075, 0.0012, ItemKit.mt(Color(0.18, 0.34 + (i % 3) * 0.05, 0.1), 0, 0.7, 0, 0), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.35 + (i % 3) * 0.25), Vector3(cos(a) * 0.045, 0.028 + (i % 3) * 0.008, -sin(a) * 0.045)), 0.9, 0.006, 0.12, i)
		_:
			for i in 9:
				var a := i * 0.55
				var c := Vector3(sin(i * 2.3) * 0.02, 0.006 + (i / 4) * 0.008, cos(i * 1.7) * 0.022)
				var d := Vector3(cos(a), 0, sin(a)) * 0.055
				k.tube([c - d, c - d * 0.4 + Vector3(0.004, 0.003, 0), c + d * 0.4 + Vector3(0, 0.003, 0.004), c + d], 0.0058, ItemKit.mt(Color(0.34, 0.44, 0.14), 0, 0.5, 0, 0.1), Transform3D.IDENTITY, 7, 0.0035)

# ---------------------------------------------------------------- which is which
# true when it's one of these
static func put(k: ItemKit, id: String, v := 0) -> bool:
	match id:
		"cram": can(k, "meat", 0.112, 0.041, v, Color(0.45, 0.1, 0.08))
		"stew": can(k, "stew", 0.12, 0.048, v, Color(0.18, 0.28, 0.16))
		"canned_beans": can(k, "beans", 0.115, 0.043, v, Color(0.55, 0.32, 0.1))
		"hunter_stew": can(k, "hunter", 0.12, 0.048, v, Color(0.25, 0.18, 0.11))
		"coffee_tin": can(k, "coffee", 0.135, 0.055, 2, Color(0.1, 0.16, 0.28))
		"sun_pop": bottle(k, "sunpop", Color(0.55, 0.72, 0.62), Color(0.8, 0.36, 0.06), 0.225, 0.031, 0.68, 0.03)
		"prewar_cola": bottle(k, "classic", Color(0.45, 0.62, 0.5), Color(0.14, 0.05, 0.02), 0.225, 0.031, 0.7)
		"k_fizz": bottle(k, "kfizz", Color(0.5, 0.62, 0.7), Color(0.42, 0.16, 0.62), 0.225, 0.031, 0.68, 0.03)
		"purified_water": bottle(k, "water", Color(0.62, 0.76, 0.86), Color(0.42, 0.6, 0.72), 0.245, 0.036, 0.74, 0.0, "screw")
		"dirty_water": bottle(k, "dirty", Color(0.5, 0.52, 0.42), Color(0.24, 0.22, 0.1), 0.245, 0.036, 0.6, 0.0, "cork")
		"moonshine", "rotgut": bottle(k, "rotgut", Color(0.45, 0.33, 0.18), Color(0.55, 0.32, 0.08), 0.26, 0.037, 0.55, 0.0, "cork")
		"glowshine": bottle(k, "glowshine", Color(0.45, 0.62, 0.42), Color(0.35, 0.9, 0.2), 0.26, 0.037, 0.6, 0.35, "cork")
		"lucky_sour": bottle(k, "sour", Color(0.6, 0.7, 0.45), Color(0.5, 0.72, 0.14), 0.205, 0.03, 0.66)
		"prickly_pop": bottle(k, "prickly", Color(0.7, 0.62, 0.6), Color(0.78, 0.22, 0.4), 0.205, 0.03, 0.66)
		"cactus_water": bottle(k, "water", Color(0.5, 0.66, 0.5), Color(0.35, 0.58, 0.3), 0.215, 0.034, 0.7, 0.0, "cork")
		"molotov": bottle(k, "rotgut", Color(0.5, 0.52, 0.38), Color(0.55, 0.36, 0.1), 0.24, 0.036, 0.6, 0.0, "rag")
		"stimpak": injector(k, Color(0.78, 0.06, 0.04), "stim")
		"super_stim": injector(k, Color(0.25, 0.85, 0.3), "stim", 0.4)
		"ketarad": injector(k, Color(0.5, 0.2, 0.82))
		"jolt": injector(k, Color(0.88, 0.6, 0.06))
		"stillwater": injector(k, Color(0.2, 0.4, 0.85))
		"brightsight": injector(k, Color(0.85, 0.86, 0.9))
		"hush": injector(k, Color(0.6, 0.66, 0.76))
		"redline": injector(k, Color(0.8, 0.06, 0.1))
		"quickstep": injector(k, Color(0.86, 0.7, 0.06))
		"overclock": injector(k, Color(0.12, 0.78, 0.86), "", 0.35)
		"viper": injector(k, Color(0.24, 0.68, 0.14))
		"bullshot": injector(k, Color(0.58, 0.26, 0.07))
		"radaway": drip(k, Color(0.82, 0.42, 0.08), "flush", 0.02)
		"bloodpack": drip(k, Color(0.42, 0.02, 0.03), "page", 0.0)
		"rad_tabs": pills(k, "tabs", Color(0.75, 0.38, 0.08), Color(0.86, 0.6, 0.2), v)
		"painkiller": pills(k, "numb", Color(0.72, 0.4, 0.12), Color(0.88, 0.86, 0.8), v)
		"bonecrete": pills(k, "page", Color(0.5, 0.5, 0.52), Color(0.7, 0.7, 0.68), v)
		"clean_slate": pills(k, "page", Color(0.3, 0.5, 0.7), Color(0.4, 0.66, 0.85), v)
		"lucid": pills(k, "page", Color(0.42, 0.26, 0.62), Color(0.6, 0.42, 0.8), v)
		"clover": pills(k, "page", Color(0.2, 0.5, 0.24), Color(0.3, 0.7, 0.36), v)
		"grit": pills(k, "page", Color(0.42, 0.3, 0.18), Color(0.52, 0.4, 0.26), v)
		"slowburn": pills(k, "page", Color(0.7, 0.3, 0.08), Color(0.86, 0.42, 0.14), v)
		"purge": pills(k, "page", Color(0.7, 0.7, 0.68), Color(0.88, 0.88, 0.85), v)
		"ammo_9": rounds(k, "r9", Color(0.27, 0.31, 0.17), Vector3(0.15, 0.07, 0.085), "pistol", v)
		"ammo_10": rounds(k, "r10", Color(0.22, 0.23, 0.27), Vector3(0.15, 0.07, 0.085), "pistol", v)
		"ammo_44": rounds(k, "r44", Color(0.39, 0.22, 0.12), Vector3(0.14, 0.078, 0.085), "magnum", v)
		"ammo_rifle": rounds(k, "r308", Color(0.23, 0.28, 0.16), Vector3(0.17, 0.09, 0.095), "rifle", v)
		"shells": rounds(k, "r12", Color(0.5, 0.1, 0.08), Vector3(0.15, 0.085, 0.095), "shell", v)
		"cell": ecell(k)
		"scrap_metal": scrap(k, v)
		"duct_tape": tape(k)
		"copper_wire": coil(k)
		"circuit": board(k)
		"logic_core": board(k, true)
		"gears": gears(k)
		"fuel_can": jerry(k, v)
		"jerky": jerky(k)
		"ox_steak": steak(k)
		"boar_chop": steak(k, true)
		"med_herbs": bundle(k, Color(0.3, 0.42, 0.18), Color(0.36, 0.34, 0.16), 3, Color(0.62, 0.42, 0.66))
		"dustweed": bundle(k, Color(0.46, 0.42, 0.2), Color(0.42, 0.33, 0.17), 8)
		"ghostweed": bundle(k, Color(0.66, 0.7, 0.62), Color(0.56, 0.56, 0.48), 12)
		"dust_pops": carton(k, "dust")
		"frag": pineapple(k)
		"pipe_bomb": pipebomb(k)
		"dynamite": sticks(k)
		"holotape": cassette(k)
		"bobby_pin":
			for i in 3:
				var xf := _t(Vector3(i * 0.012 - 0.012, 0.0014, i * 0.014 - 0.014), Vector3(0, 0.5 + i * 1.1, 0))
				var pts: Array = [Vector3(0.026, 0, 0.0012), Vector3(0.012, 0, 0.0014)]
				for j in 5:
					pts.append(Vector3(0.006 - j * 0.0045, 0, 0.0014 + (0.0011 if j % 2 else -0.0006)))
				for j in 7:
					var a := PI * 0.5 + j * PI / 6.0
					pts.append(Vector3(-0.024 + cos(a) * 0.0026, 0, -0.0008 + sin(a) * 0.0026))
				pts.append(Vector3(0.028, 0, -0.0026))
				k.tube(pts, 0.0008, ItemKit.mt(Color(0.14, 0.13, 0.13), 0.8, 0.4, 0.35, 0.6), xf, 5)
		"vault_suit": folded(k, Color(0.12, 0.2, 0.42), Color(0.72, 0.56, 0.16))
		"leather_jacket": folded(k, Color(0.2, 0.11, 0.06), Color(0.5, 0.48, 0.42), true)
		"road_leathers": folded(k, Color(0.11, 0.1, 0.095), Color(0.45, 0.12, 0.08), true)
		"duster": folded(k, Color(0.36, 0.27, 0.17), Color(0.22, 0.14, 0.08))
		"lamp_robes": folded(k, Color(0.4, 0.31, 0.16), Color(0.66, 0.48, 0.12))
		"prewar_suit": folded(k, Color(0.17, 0.18, 0.22), Color(0.46, 0.1, 0.1))
		"seeker_mantle": folded(k, Color(0.16, 0.24, 0.22), Color(0.3, 0.6, 0.45))
		"hazmat":
			folded(k, Color(0.62, 0.49, 0.1), Color(0.12, 0.12, 0.12))
			gasmask(k, _t(Vector3(0.27, 0.0, 0.04), Vector3(0, -0.4, 0)))
		"scrap_armor": plate(k, Color(0.4, 0.36, 0.31), 0.75, 0.95)
		"raider_armor": plate(k, Color(0.27, 0.17, 0.11), 0.1, 0.4, Color.BLACK, true)
		"warden_armor": plate(k, Color(0.24, 0.27, 0.18), 0.4, 0.5, Color(0.16, 0.22, 0.2))
		"kevlar": plate(k, Color(0.17, 0.19, 0.14), 0.0, 0.12, Color.BLACK, false, true)
		"riot_gear": plate(k, Color(0.1, 0.11, 0.13), 0.15, 0.25, Color(0.3, 0.42, 0.46))
		"sentinel_plate": plate(k, Color(0.5, 0.52, 0.54), 0.9, 0.4, Color(0.55, 0.36, 0.08))
		"power_armor": plate(k, Color(0.28, 0.31, 0.2), 0.7, 0.6, Color(0.66, 0.42, 0.08))
		"fusion_cell": part(k, Color(0.42, 0.45, 0.44), Color(0.3, 0.95, 0.45), "cell")
		"alien_cell": part(k, Color(0.5, 0.55, 0.62), Color(0.35, 0.75, 0.95))
		"visitor_beacon": part(k, Color(0.4, 0.42, 0.5), Color(0.6, 0.4, 0.95))
		"regulator": part(k, Color(0.52, 0.5, 0.46), Color.BLACK, "r308")
		"fuel_injector": part(k, Color(0.5, 0.36, 0.2))
		"gd_coil": part(k, Color(0.6, 0.34, 0.18), Color(0.95, 0.5, 0.15))
		"housing_cast": part(k, Color(0.3, 0.29, 0.28))
		"water_chip", "governor_chip", "synth_core": board(k, true)
		"buggy_key", "house_key", "silo_key", "sv_key", "lattice_key": key(k, BRASS if id != "lattice_key" else Color(0.5, 0.72, 0.78))
		"incendiary": canister(k, Color(0.42, 0.1, 0.06), Color(0.8, 0.46, 0.08))
		"smoke": canister(k, Color(0.38, 0.39, 0.37), Color(0.74, 0.72, 0.66), 0.0, 0.125)
		"flashbang": canister(k, Color(0.2, 0.22, 0.2), Color(0.72, 0.62, 0.16))
		"cryo": canister(k, Color(0.6, 0.66, 0.7), Color(0.25, 0.62, 0.95), 0.5)
		"pulse_nade": canister(k, Color(0.2, 0.22, 0.25), Color(0.2, 0.55, 0.95), 0.8, 0.09)
		"rad_nade": canister(k, Color(0.24, 0.28, 0.17), Color(0.35, 0.9, 0.2), 0.7, 0.09)
		"plasma_nade": canister(k, Color(0.2, 0.2, 0.25), Color(0.6, 0.3, 0.95), 0.8, 0.09)
		"tool_roll", "orrin_kit": toolroll(k)
		"boar_hide": hide(k, Color(0.22, 0.14, 0.09))
		"scar_pelt": hide(k, Color(0.3, 0.24, 0.18), 0.44, 0.34)
		"ab_hide_first_fire", "ab_map_hide": hide(k, Color(0.46, 0.33, 0.2), 0.32, 0.26)
		"snake_skin": hide(k, Color(0.36, 0.38, 0.2), 0.42, 0.13)
		"black_box": strongbox(k, Vector3(0.24, 0.13, 0.14), Color(0.68, 0.27, 0.06), "rounds")
		"finch_strongbox", "drop_box", "calib_rig": strongbox(k, Vector3(0.28, 0.15, 0.19), Color(0.26, 0.29, 0.24))
		"mercy_meds":
			k.at = Transform3D(Basis().scaled(Vector3.ONE * 0.75), Vector3.ZERO)
			container(k, "medcase")
			k.at = Transform3D.IDENTITY
		"powder_crate", "gin_crate":
			k.at = Transform3D(Basis().scaled(Vector3.ONE * 0.62), Vector3.ZERO)
			container(k, "ration")
			k.at = Transform3D.IDENTITY
			if id == "powder_crate":
				k.at = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, 0.218, 0))
				sticks(k)
				k.at = Transform3D.IDENTITY
		"chapel_bell":
			k.lathe([Vector2(0.112, 0.0), Vector2(0.12, 0.004), Vector2(0.104, 0.03), Vector2(0.082, 0.07), Vector2(0.07, 0.115), Vector2(0.052, 0.14), Vector2(0.018, 0.15), Vector2(0.014, 0.162), Vector2(0, 0.162)], ItemKit.mt(Color(0.56, 0.4, 0.17), 0.9, 0.36, 0.55, 0.7), Transform3D.IDENTITY, 30)
			k.ring(0.017, 0.005, ItemKit.mt(IRON, 0.8, 0.5, 0.7, 0.6), _t(Vector3(0, 0.176, 0), Vector3(PI * 0.5, 0, 0)), 16)
			k.at = _t(Vector3(0.16, 0, 0.09), Vector3(0, 0.8, 0))
			sticks(k)
			k.at = Transform3D.IDENTITY
		"iron_crown":
			k.lathe([Vector2(0.078, 0), Vector2(0.083, 0.002), Vector2(0.084, 0.034), Vector2(0.079, 0.036), Vector2(0.078, 0)], ItemKit.mt(IRON, 0.85, 0.5, 0.8, 0.8), Transform3D.IDENTITY, 28)
			for i in 9:
				var a := i * TAU / 9.0
				k.lathe([Vector2(0.0075, 0), Vector2(0.006, 0.02), Vector2(0, 0.05 if i % 2 == 0 else 0.034)], ItemKit.mt(IRON, 0.85, 0.5, 0.8, 0.8), _t(Vector3(cos(a) * 0.081, 0.03, sin(a) * 0.081)), 6)
				k.lathe([Vector2(0.0055, 0), Vector2(0.004, 0.0035), Vector2(0, 0.0045)], ItemKit.mt(BRASS, 0.9, 0.3, 0.2, 0.4), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -PI * 0.5), Vector3(cos(a) * 0.084, 0.017, sin(a) * 0.084)), 8)
		"ab_flute":
			k.tube([Vector3(-0.13, 0.013, 0), Vector3(0.0, 0.0135, 0.001), Vector3(0.13, 0.013, 0)], 0.0125, ItemKit.mt(Color(0.62, 0.54, 0.4), 0, 0.6, 0.05, 0.3), Transform3D.IDENTITY, 14)
			for i in 6:
				k.cyl(0.0038, 0.0012, ItemKit.mt(DARK, 0, 0.95, 0, 0), _t(Vector3(-0.03 + i * 0.022, 0.0252, 0)), -1.0, 10)
			for x in [-0.115, -0.1, 0.115]:
				k.ring(0.0128, 0.0018, ItemKit.mt(Color(0.42, 0.12, 0.07), 0, 0.9, 0, 0), _t(Vector3(x, 0.013, 0), LYING), 14)
		"ab_tooth_necklace":
			k.ring(0.062, 0.0018, ItemKit.mt(Color(0.24, 0.14, 0.08), 0, 0.9, 0, 0), _t(Vector3(0, 0.003, 0)), 30)
			for i in 9:
				var a := (i - 4) * 0.2 + PI * 0.5
				k.lathe([Vector2(0, 0), Vector2(0.0055, 0.002), Vector2(0.0045, 0.014), Vector2(0, 0.032)], ItemKit.mt(Color(0.76, 0.68, 0.5), 0, 0.45, 0.05, 0.2), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -PI * 0.5 + 0.05), Vector3(cos(a) * 0.06, 0.006, sin(a) * 0.06)), 9)
		"ab_child_doll":
			var c := ItemKit.mt(Color(0.5, 0.4, 0.26), 0, 0.95, 0.06, 0)
			var x := _t(Vector3(0, 0.024, 0), Vector3(PI * 0.5, 0, 0))
			k.lathe([Vector2(0, -0.07), Vector2(0.03, -0.062), Vector2(0.026, -0.02), Vector2(0.018, 0.02), Vector2(0.009, 0.03), Vector2(0.02, 0.045), Vector2(0.021, 0.062), Vector2(0.01, 0.078), Vector2(0, 0.08)], c, x, 14)
			for e in [-1.0, 1.0]:
				k.tube([Vector3(e * 0.014, 0.022, -0.012), Vector3(e * 0.05, 0.012, 0.004)], 0.0085, c, Transform3D.IDENTITY, 8)
				k.tube([Vector3(e * 0.012, 0.016, 0.06), Vector3(e * 0.022, 0.01, 0.105)], 0.0095, c, Transform3D.IDENTITY, 8)
				k.cyl(0.0032, 0.002, ItemKit.mt(DARK, 0, 0.4, 0, 0), _t(Vector3(e * 0.007, 0.0435, -0.055)), -1.0, 10)
			k.ring(0.021, 0.003, ItemKit.mt(Color(0.5, 0.12, 0.08), 0, 0.9, 0, 0), _t(Vector3(0, 0.024, 0.012), Vector3(PI * 0.5, 0, 0)), 16)
		"ab_tally", "rr_tally":
			for i in 7:
				var x := _t(Vector3(0, 0.007 + (i / 4) * 0.013, -0.024 + (i % 4) * 0.015 + (i / 4) * 0.007), Vector3(0, 0.05 * sin(i), 0))
				k.tube([Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0)], 0.0068, ItemKit.mt(WOOD, 0, 0.85, 0.05, 0.5), x, 8)
				for j in 5 + i % 3:
					k.box(Vector3(-0.07 + j * 0.016, 0.0065, 0), Vector3(0.003, 0.002, 0.009), ItemKit.mt(Color(0.7, 0.58, 0.4), 0, 0.9, 0, 0), x, 0.0004)
			k.ring(0.024, 0.0025, ItemKit.mt(Color(0.55, 0.45, 0.28), 0, 0.95, 0, 0), _t(Vector3(0.05, 0.016, 0), LYING), 16)
		"gr_beans", "gr_squash", "gr_greens", "gr_tomato": veg(k, id)
		"sealed_parcel", "opened_parcel", "chapel_flour":
			k.box(Vector3(0, 0.045, 0), Vector3(0.18, 0.09, 0.13), ItemKit.mt(CARD, 0, 0.95, 0.12, 0.1), Transform3D.IDENTITY, 0.007)
			var tw := ItemKit.mt(Color(0.7, 0.6, 0.42), 0, 0.95, 0, 0)
			k.box(Vector3(0, 0.045, 0), Vector3(0.004, 0.0925, 0.1325), tw, Transform3D.IDENTITY, 0.0015)
			k.box(Vector3(0, 0.045, 0), Vector3(0.1825, 0.0925, 0.004), tw, Transform3D.IDENTITY, 0.0015)
			for e in [-1.0, 1.0]:
				k.ring(0.012, 0.0014, tw, _t(Vector3(e * 0.012, 0.0945, e * 0.004), Vector3(0.15, 0, 0)), 12)
			k.decal(Vector3(0.048, 0.0902, 0.035), Vector3(0.032, 0, 0), Vector3(0, 0, -0.021), "page", tw)
			if id == "sealed_parcel":
				k.lathe([Vector2(0.0155, 0), Vector2(0.0145, 0.0035), Vector2(0.008, 0.004), Vector2(0.007, 0.003), Vector2(0, 0.003)], ItemKit.mt(Color(0.46, 0.05, 0.04), 0, 0.35, 0, 0.2), _t(Vector3(0, 0.0915, 0)), 13)
		"inn_takings":
			k.lathe([Vector2(0, 0.002), Vector2(0.04, 0), Vector2(0.056, 0.016), Vector2(0.052, 0.045), Vector2(0.026, 0.07), Vector2(0.014, 0.078), Vector2(0.024, 0.092), Vector2(0.03, 0.1), Vector2(0.01, 0.094)], ItemKit.mt(Color(0.36, 0.25, 0.14), 0, 0.92, 0, 0.15), Transform3D.IDENTITY, 18)
			k.ring(0.0155, 0.003, ItemKit.mt(Color(0.6, 0.48, 0.28), 0, 0.95, 0, 0), _t(Vector3(0, 0.078, 0)), 14)
			for i in 4:
				k.cyl(0.013, 0.0025, ItemKit.mt(BRASS, 0.9, 0.3, 0.3, 0.5), _t(Vector3(0.06 + (i % 2) * 0.018, 0.0 + (i / 3) * 0.0026, 0.02 + i * 0.012), Vector3(0, 0, 0.04)), -1.0, 16)
		_:
			var words := func(a: Array) -> bool: return a.any(func(w): return String(w) in id)
			if words.call(["pages", "note", "slip", "deed", "manifest", "order", "codes", "drawing", "name_list", "route_list", "postcard", "ticket", "sv_survey", "dosimeter"]):
				papers(k, 1 if words.call(["slip", "postcard", "ticket", "drawing"]) else 3)
			elif words.call(["ledger", "_log", "logs", "pumplog", "book", "journal", "bk_"]):
				book(k, [Color(0.3, 0.09, 0.07), Color(0.1, 0.15, 0.25), Color(0.14, 0.2, 0.12), Color(0.26, 0.18, 0.1)][absi(hash(id)) % 4], Vector3(0.15, 0.03, 0.21) if absi(hash(id)) % 2 else Vector3(0.125, 0.022, 0.17))
			elif words.call(["_tape", "record", "ember_song", "sg_spool"]):
				cassette(k)
			else:
				return false
	return true

# ---------------------------------------------------------------- what loot's kept in, out in the open (WorldObjects' stashes)
const BOXES := {"ammo_can": "Ammo Can", "cooler": "Cooler", "toolbox": "Toolbox", "duffel": "Duffel Bag", "medcase": "First Aid Tin", "suitcase": "Suitcase", "ration": "Ration Crate"}

static func container(k: ItemKit, kind: String, v := 0) -> void:
	var st := ItemKit.mt(STEEL, 0.85, 0.42, 0.65, 0.8)
	match kind:
		"ammo_can":
			var m := ItemKit.mt(Color(0.25, 0.28, 0.16), 0.3, 0.6, 0.6, 0.9)
			var f := k.mark()
			k.box(Vector3(0, 0.1, 0), Vector3(0.3, 0.2, 0.155), m, Transform3D.IDENTITY, 0.007)
			k.box(Vector3(0, 0.212, 0), Vector3(0.312, 0.026, 0.167), m, Transform3D.IDENTITY, 0.006)
			k.tube([Vector3(-0.055, 0.224, 0), Vector3(-0.055, 0.244, 0), Vector3(-0.045, 0.252, 0), Vector3(0.045, 0.252, 0), Vector3(0.055, 0.244, 0), Vector3(0.055, 0.224, 0)], 0.005, st)
			k.box(Vector3(0.157, 0.17, 0), Vector3(0.012, 0.085, 0.05), m)
			k.tube([Vector3(0.166, 0.13, -0.03), Vector3(0.17, 0.2, -0.03), Vector3(0.17, 0.2, 0.03), Vector3(0.166, 0.13, 0.03)], 0.0032, st)
			for e in [-1.0, 1.0]:
				k.decal(Vector3(0, 0.1, e * 0.0775), Vector3(e * 0.13, 0, 0), Vector3(0, 0.068, 0), "rounds", m)
			k.dent(f, Vector3(-0.15, 0.05, 0.07), 0.07, Vector3(0.012, 0, -0.006))
		"cooler":
			var m := ItemKit.mt([Color(0.5, 0.12, 0.08), Color(0.14, 0.32, 0.36), Color(0.62, 0.42, 0.1)][v % 3], 0.15, 0.5, 0.5, 0.9)
			k.box(Vector3(0, 0.15, 0), Vector3(0.52, 0.3, 0.32), m, Transform3D.IDENTITY, 0.018)
			k.box(Vector3(0, 0.325, 0), Vector3(0.535, 0.055, 0.335), ItemKit.mt(Color(0.74, 0.7, 0.6), 0.1, 0.55, 0.4, 0.7), Transform3D.IDENTITY, 0.016)
			k.box(Vector3(0, 0.055, 0), Vector3(0.526, 0.02, 0.326), st, Transform3D.IDENTITY, 0.004)
			k.decal(Vector3(0, 0.17, 0.16), Vector3(0.15, 0, 0), Vector3(0, 0.075, 0), "classic", m)
			k.box(Vector3(0, 0.285, 0.166), Vector3(0.05, 0.06, 0.014), st)
			for e in [-1.0, 1.0]:
				k.tube([Vector3(e * 0.262, 0.24, -0.06), Vector3(e * 0.292, 0.235, -0.05), Vector3(e * 0.292, 0.235, 0.05), Vector3(e * 0.262, 0.24, 0.06)], 0.0065, st)
		"toolbox":
			var m := ItemKit.mt([Color(0.46, 0.1, 0.07), Color(0.13, 0.22, 0.34)][v % 2], 0.4, 0.5, 0.7, 0.95)
			k.box(Vector3(0, 0.08, 0), Vector3(0.46, 0.16, 0.2), m, Transform3D.IDENTITY, 0.006)
			for e in [-1.0, 1.0]:
				k.box(Vector3(0, 0, 0), Vector3(0.462, 0.006, 0.115), m, _t(Vector3(0, 0.186, e * 0.052), Vector3(e * 0.5, 0, 0)), 0.002)
			for e in [-1.0, 1.0]:
				k.box(Vector3(e * 0.227, 0.185, 0), Vector3(0.006, 0.055, 0.12), m)
				k.box(Vector3(e * 0.13, 0.155, 0.104), Vector3(0.03, 0.05, 0.012), st)
			k.tube([Vector3(-0.09, 0.212, 0), Vector3(-0.08, 0.25, 0), Vector3(0.08, 0.25, 0), Vector3(0.09, 0.212, 0)], 0.008, ItemKit.mt(DARK, 0.2, 0.6, 0.2, 0.6))
		"duffel":
			var m := ItemKit.mt([Color(0.27, 0.28, 0.17), Color(0.2, 0.2, 0.22), Color(0.38, 0.27, 0.16)][v % 3], 0, 0.95, 0.12, 0.1)
			var f := k.mark()
			k.lathe([Vector2(0, -0.29), Vector2(0.09, -0.285), Vector2(0.135, -0.262), Vector2(0.148, -0.2), Vector2(0.142, 0.0), Vector2(0.15, 0.18), Vector2(0.135, 0.262), Vector2(0.09, 0.285), Vector2(0, 0.29)], m, _t(Vector3(0, 0.128, 0), LYING), 22)
			k.dent(f, Vector3(-0.08, 0.27, 0.02), 0.2, Vector3(0, -0.06, 0))
			k.dent(f, Vector3(0.0, -0.02, 0), 0.36, Vector3(0, 0.04, 0))
			var web := ItemKit.mt(Color(0.36, 0.31, 0.2), 0, 0.95, 0.05, 0.1)
			for x in [-0.12, 0.12]:
				k.ring(0.149, 0.006, web, _t(Vector3(x, 0.126, 0), LYING), 26)
			k.tube([Vector3(-0.12, 0.262, 0.05), Vector3(-0.08, 0.31, 0.08), Vector3(0.05, 0.315, 0.09), Vector3(0.12, 0.262, 0.05)], 0.008, web)
			k.tube([Vector3(-0.22, 0.268, 0.0), Vector3(-0.1, 0.236, 0.0), Vector3(0.0, 0.252, 0.0), Vector3(0.22, 0.274, 0.0)], 0.004, st)
		"medcase":
			var m := ItemKit.mt(Color(0.72, 0.68, 0.58), 0.3, 0.5, 0.55, 0.9)
			k.box(Vector3(0, 0.055, 0), Vector3(0.3, 0.11, 0.22), m, Transform3D.IDENTITY, 0.01)
			k.box(Vector3(0, 0.12, 0), Vector3(0.306, 0.024, 0.226), m, Transform3D.IDENTITY, 0.009)
			var red := ItemKit.mt(Color(0.55, 0.06, 0.04), 0, 0.6, 0.35, 0.9)
			k.box(Vector3(0, 0.1325, 0), Vector3(0.1, 0.002, 0.03), red, Transform3D.IDENTITY, 0.0005)
			k.box(Vector3(0, 0.1326, 0), Vector3(0.03, 0.002, 0.1), red, Transform3D.IDENTITY, 0.0005)
			k.decal(Vector3(0, 0.056, 0.11), Vector3(0.1, 0, 0), Vector3(0, 0.042, 0), "stim", m)
			for e in [-1.0, 1.0]:
				k.box(Vector3(e * 0.12, 0.105, 0.116), Vector3(0.028, 0.036, 0.01), st)
		"suitcase":
			var m := ItemKit.mt([Color(0.34, 0.2, 0.11), Color(0.26, 0.28, 0.24)][v % 2], 0, 0.75, 0.18, 0.8)
			k.box(Vector3(0, 0.085, 0), Vector3(0.52, 0.17, 0.36), m, Transform3D.IDENTITY, 0.022)
			k.box(Vector3(0, 0.1, 0), Vector3(0.524, 0.006, 0.364), st, Transform3D.IDENTITY, 0.002)
			var strap := ItemKit.mt(Color(0.24, 0.13, 0.07), 0, 0.8, 0.1, 0.6)
			for x in [-0.15, 0.15]:
				k.box(Vector3(x, 0.086, 0), Vector3(0.034, 0.178, 0.368), strap, Transform3D.IDENTITY, 0.014)
				k.box(Vector3(x, 0.12, 0.186), Vector3(0.042, 0.032, 0.008), ItemKit.mt(BRASS, 0.85, 0.4, 0.5, 0.6))
			k.tube([Vector3(-0.055, 0.085, 0.178), Vector3(-0.045, 0.085, 0.206), Vector3(0.045, 0.085, 0.206), Vector3(0.055, 0.085, 0.178)], 0.009, strap)
			for e in [Vector3(-0.06, 0.1705, -0.06), Vector3(0.05, 0.1705, 0.06)]:
				k.decal(e, Vector3(0.05, 0, 0.012), Vector3(0.006, 0, -0.026), "classic" if e.x < 0.0 else "sunpop", m)
		_:
			# a slatted crate with the Haven's stencil
			var m := ItemKit.mt(Color(0.42, 0.34, 0.24), 0, 0.9, 0.16, 0.5)
			var d := ItemKit.mt(Color(0.3, 0.23, 0.15), 0, 0.9, 0.16, 0.5)
			k.box(Vector3(0, 0.17, 0), Vector3(0.47, 0.32, 0.33), d, Transform3D.IDENTITY, 0.002)
			for j in 3:
				for e in [-1.0, 1.0]:
					k.box(Vector3(0, 0.06 + j * 0.112, e * 0.172), Vector3(0.5, 0.1, 0.016), m)
					k.box(Vector3(e * 0.242, 0.06 + j * 0.112, 0), Vector3(0.016, 0.1, 0.33), m)
			for j in 4:
				k.box(Vector3(0, 0.342, -0.132 + j * 0.088), Vector3(0.51, 0.018, 0.08), m, _t(Vector3.ZERO, Vector3(0, 0.0 if j != 2 else 0.03, 0)))
			for e in [-1.0, 1.0]:
				k.decal(Vector3(0, 0.17, e * 0.1802), Vector3(e * 0.2, 0, 0), Vector3(0, 0.12, 0), "haven", m)
				for x in [-0.225, 0.225]:
					k.box(Vector3(x, 0.17, e * 0.184), Vector3(0.034, 0.33, 0.012), m)
