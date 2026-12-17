class_name DreamFlora
# (build 64) flowers that look like flowers (Ian: "make the flowers actually look like flowers"). The beds in the
# plaza, the window boxes, the florist's buckets and the flower cart had little coloured blocks dotted on green
# blocks. These are plants: a stem with its leaves, and a head of petals in one of five shapes (a daisy's flat ring,
# a tulip's cup, a rose's layered whorl, a geranium's ball of florets, a sprig of lavender-blue spikes), in the
# colours of a 1923 bedding scheme, among clumps of arching leaves. All of it goes in one vertex-coloured material
# ("dflora", Frontier.mat: two-sided, the petals stirring in the breeze), merged into the kit it's planted in.

const M := "dflora"
enum {DAISY, TULIP, ROSE, GERANIUM, SPIKE}

# petal colours of the day (sRGB): red, scarlet, pink, white, cream, yellow, orange, mauve, purple, blue
const REDS := [Color(0.72, 0.08, 0.1), Color(0.86, 0.16, 0.1), Color(0.9, 0.5, 0.6), Color(0.95, 0.94, 0.9), Color(0.96, 0.9, 0.7),
	Color(0.95, 0.78, 0.15), Color(0.95, 0.5, 0.12), Color(0.72, 0.48, 0.74), Color(0.42, 0.18, 0.5), Color(0.38, 0.45, 0.82)]
const STEM := Color(0.4, 0.58, 0.24)
const LEAF := Color(0.2, 0.38, 0.13)
const LEAF_LT := Color(0.36, 0.52, 0.2)

static func _lin(c: Color, sway: float) -> Color:
	var l := c.srgb_to_linear()
	l.a = sway
	return l

# a triangle, seen from both sides (the material draws its back face lit as its front): what stirs in the wind carries sway in its colour's alpha (0 rooted, 1 free)
static func _tri2(k: Frontier.Kit, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var s := k._s(M)
	var n := (b - a).cross(c - a).normalized()
	Flora.tri(s, [a, b, c], [n, n, n], [ca, cb, cc])

# a leaf: a long pointed blade from base, out along dir, arching over, folded along its midrib
static func leaf(k: Frontier.Kit, base: Vector3, dir: Vector3, length: float, width: float, droop: float, col: Color, sway0 := 0.0) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var side := Vector3.UP.cross(d).normalized()
	var up := clampf(dir.y, -0.5, 1.0)
	var pts := []
	for i in 4:
		var u := float(i) / 3.0
		var p := base + d * length * u + Vector3.UP * length * (up * u - droop * u * u)
		var w := width * sin(PI * clampf(u * 1.15, 0.0, 1.0)) * 0.5
		pts.append([p, w])
	var cb := _lin(col, sway0)
	var ct := _lin(col.lightened(0.12), minf(sway0 + 0.6, 1.0))
	for i in 3:
		var p0: Vector3 = pts[i][0]
		var p1: Vector3 = pts[i + 1][0]
		var w0: float = pts[i][1]
		var w1: float = pts[i + 1][1]
		var c0 := cb.lerp(ct, float(i) / 3.0)
		var c1 := cb.lerp(ct, float(i + 1) / 3.0)
		var fold := Vector3(0, 0.25, 0)
		_tri2(k, p0, p1, p0 + (side + fold) * w0, c0, c1, c0)
		_tri2(k, p1, p1 + (side + fold) * w1, p0 + (side + fold) * w0, c1, c1, c0)
		_tri2(k, p0, p0 + (-side + fold) * w0, p1, c0, c0, c1)
		_tri2(k, p1, p0 + (-side + fold) * w0, p1 + (-side + fold) * w1, c1, c0, c1)

# a stem: two narrow crossed strips, a little bent
static func stem(k: Frontier.Kit, a: Vector3, b: Vector3, r: float) -> void:
	var mid := (a + b) * 0.5 + Vector3(r * 2.0, 0, -r * 1.5)
	for sd in [Vector3(r, 0, 0), Vector3(0, 0, r)]:
		var c0 := _lin(STEM.darkened(0.15), 0.0)
		var c1 := _lin(STEM, 0.5)
		var c2 := _lin(STEM, 1.0)
		_tri2(k, a - sd, a + sd, mid + sd, c0, c0, c1)
		_tri2(k, a - sd, mid + sd, mid - sd, c0, c1, c1)
		_tri2(k, mid - sd, mid + sd, b + sd * 0.7, c1, c1, c2)
		_tri2(k, mid - sd, b + sd * 0.7, b - sd * 0.7, c1, c2, c2)

# a flower's head at top, facing up (tilted by tilt), of a kind, a colour, a size (the head's radius)
static func head(k: Frontier.Kit, top: Vector3, kind: int, col: Color, size: float, yaw: float, tilt := Vector3.UP) -> void:
	var up := tilt.normalized()
	var x := Vector3(cos(yaw), 0, sin(yaw))
	x = (x - up * x.dot(up)).normalized()
	var z := up.cross(x).normalized()
	var pc := _lin(col, 1.0)
	var pd := _lin(col.darkened(0.3), 1.0)
	var pl := _lin(col.lightened(0.15), 1.0)
	match kind:
		DAISY:
			# a ring of narrow petals, flat and a touch cupped, round a raised yellow (or dark) eye
			var n := 10
			for i in n:
				var a := TAU * float(i) / float(n)
				var dv := x * cos(a) + z * sin(a)
				var sv := x * cos(a + PI * 0.5) + z * sin(a + PI * 0.5)
				var tip := top + dv * size + up * size * 0.12
				var mid := top + dv * size * 0.55 + up * size * 0.05
				_tri2(k, top, mid + sv * size * 0.13, tip, pd, pc, pl)
				_tri2(k, top, tip, mid - sv * size * 0.13, pd, pl, pc)
			var eye := _lin(Color(0.85, 0.6, 0.1) if col.get_luminance() > 0.5 else Color(0.2, 0.12, 0.05), 1.0)
			_dome(k, top + up * size * 0.03, up, x, z, size * 0.28, size * 0.15, eye, 6)
		TULIP:
			# six long petals standing up round each other in a cup, their tips turned in a little
			for i in 6:
				var a := TAU * float(i) / 6.0
				var dv := x * cos(a) + z * sin(a)
				var sv := x * cos(a + PI * 0.5) + z * sin(a + PI * 0.5)
				var r0 := size * (0.35 if i % 2 == 0 else 0.3)
				var b0 := top + dv * size * 0.15
				var bm := top + dv * (r0 + size * 0.12) + up * size * 0.8
				var bt := top + dv * r0 * 0.7 + up * size * 1.5
				_tri2(k, b0 - sv * size * 0.18, b0 + sv * size * 0.18, bm + sv * size * 0.3, pd, pd, pc)
				_tri2(k, b0 - sv * size * 0.18, bm + sv * size * 0.3, bm - sv * size * 0.3, pd, pc, pc)
				_tri2(k, bm - sv * size * 0.3, bm + sv * size * 0.3, bt, pc, pc, pl)
		ROSE:
			# three whorls of rounded, cupped petals, smaller and tighter towards the middle
			for ring in 3:
				var n := 5
				var rr := size * (1.0 - ring * 0.3)
				var hgt := size * (0.15 + ring * 0.22)
				for i in n:
					var a := TAU * float(i) / float(n) + ring * 0.6
					var dv := x * cos(a) + z * sin(a)
					var sv := x * cos(a + PI * 0.5) + z * sin(a + PI * 0.5)
					var c := pd.lerp(pc, float(ring) / 2.0)
					var b0 := top + dv * rr * 0.2 + up * size * 0.1 * ring
					var o := top + dv * rr + up * hgt
					_tri2(k, b0 - sv * rr * 0.35, b0 + sv * rr * 0.35, o + sv * rr * 0.45, pd, pd, c)
					_tri2(k, b0 - sv * rr * 0.35, o + sv * rr * 0.45, o - sv * rr * 0.45, pd, c, c)
					_tri2(k, o - sv * rr * 0.45, o + sv * rr * 0.45, o + up * rr * 0.3 - dv * rr * 0.15, c, c, pl)
		GERANIUM:
			# a round head of little five-petalled florets on short stalks
			for i in 9:
				var a := TAU * float(i) / 7.0 + (0.5 if i >= 7 else 0.0)
				var rr := size * (0.6 if i < 7 else 0.15)
				var dv := x * cos(a) + z * sin(a)
				var fp := top + dv * rr + up * (size * 0.35 + (size * 0.25 if i >= 7 else 0.0))
				var fu := (up + dv * 0.7).normalized() if i < 7 else up
				_floret(k, fp, fu, size * 0.32, pc, pl)
		SPIKE:
			# a tapering spike of small florets, lavender or delphinium
			for i in 7:
				var u := float(i) / 6.0
				var fp := top + up * size * 2.4 * u
				var rr := size * 0.3 * (1.0 - u * 0.7)
				for j in 3:
					var a := TAU * float(j) / 3.0 + u * 2.0
					var dv := x * cos(a) + z * sin(a)
					_floret(k, fp + dv * rr, (dv + up * 0.6).normalized(), size * 0.18 * (1.0 - u * 0.4), pc, pl)

static func _floret(k: Frontier.Kit, c: Vector3, up: Vector3, r: float, pc: Color, pl: Color) -> void:
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	var z := up.cross(x).normalized()
	for i in 5:
		var a := TAU * float(i) / 5.0
		var a2 := TAU * float(i + 1) / 5.0
		_tri2(k, c, c + (x * cos(a) + z * sin(a)) * r, c + (x * cos(a2) + z * sin(a2)) * r + up * r * 0.2, pc, pl, pc)

static func _dome(k: Frontier.Kit, c: Vector3, up: Vector3, x: Vector3, z: Vector3, r: float, h: float, col: Color, seg: int) -> void:
	for i in seg:
		var a := TAU * float(i) / float(seg)
		var a2 := TAU * float(i + 1) / float(seg)
		_tri2(k, c + up * h, c + (x * cos(a) + z * sin(a)) * r, c + (x * cos(a2) + z * sin(a2)) * r, col, col, col)

# one whole plant standing at p (its root), h to the flower, its leaves at the bottom
static func plant(k: Frontier.Kit, p: Vector3, kind: int, col: Color, h: float, r: RandomNumberGenerator, leaves := 3) -> void:
	var lean := Vector3(r.randf_range(-0.12, 0.12), 1.0, r.randf_range(-0.12, 0.12)).normalized()
	var top := p + lean * h
	stem(k, p, top, 0.006 + h * 0.008)
	for i in leaves:
		var a := r.randf() * TAU
		var lp := p + lean * h * r.randf_range(0.02, 0.4)
		leaf(k, lp, Vector3(cos(a), r.randf_range(0.3, 0.8), sin(a)), h * r.randf_range(0.35, 0.6), h * 0.16, r.randf_range(0.3, 0.6), LEAF if i % 2 == 0 else LEAF_LT, 0.0)
	var base_size: float = [0.055, 0.04, 0.045, 0.06, 0.03][kind]
	var size := base_size * 1.7 * r.randf_range(0.85, 1.2) * clampf(h / 0.4, 0.6, 1.4)
	head(k, top, kind, col, size, r.randf() * TAU, (lean + Vector3(r.randf_range(-0.2, 0.2), 0.6, r.randf_range(-0.2, 0.2))).normalized())

# a clump of leaves: blades arching out from one root, the bed's green body between the flowers
static func clump(k: Frontier.Kit, p: Vector3, radius: float, r: RandomNumberGenerator, n := 7) -> void:
	for i in n:
		var a := TAU * float(i) / float(n) + r.randf_range(-0.3, 0.3)
		var c := LEAF.lerp(LEAF_LT, r.randf()).darkened(r.randf_range(0.0, 0.2))
		leaf(k, p + Vector3(r.randf_range(-0.03, 0.03), 0, r.randf_range(-0.03, 0.03)), Vector3(cos(a), r.randf_range(0.6, 1.4), sin(a)), radius * r.randf_range(0.8, 1.25), radius * 0.32, r.randf_range(0.5, 0.9), c, 0.0)

# a bed between a (one corner) and b (the other), on ground at y: clumps of leaves and flowers through them, in
# drifts of a colour each as a park's beds are planted
static func bed(k: Frontier.Kit, a: Vector3, b: Vector3, y: float, flowers: int, r: RandomNumberGenerator, scheme: Array, kinds: Array) -> void:
	var lo := Vector3(minf(a.x, b.x), y, minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), y, maxf(a.z, b.z))
	var area := (hi.x - lo.x) * (hi.z - lo.z)
	var long_x := hi.x - lo.x > hi.z - lo.z
	var length := maxf(hi.x - lo.x, hi.z - lo.z)
	for i in int(area * 5.0):
		clump(k, Vector3(r.randf_range(lo.x, hi.x), y, r.randf_range(lo.z, hi.z)), r.randf_range(0.2, 0.32), r, 6)
	for i in flowers:
		var p := Vector3(r.randf_range(lo.x, hi.x), y, r.randf_range(lo.z, hi.z))
		var along := (p.x - lo.x) if long_x else (p.z - lo.z)
		# a drift of one colour and kind every 2.4 m or so, its edges blending into the next
		var drift := int((along + r.randf_range(-0.5, 0.5)) / 2.4)
		var col: Color = scheme[(drift + (1 if r.randf() < 0.12 else 0)) % scheme.size()]
		var kind: int = kinds[drift % kinds.size()]
		var h := r.randf_range(0.2, 0.32) * (1.25 if kind == SPIKE or kind == TULIP else 1.0)
		plant(k, p, kind, col.lerp(Color.WHITE, r.randf_range(0.0, 0.08)), h, r, 2)

# (build 64: "make things less box looking") a clipped hedge's leaves: sprigs standing out of its top and its two long
# sides between a and b (the ends of its centre line on the ground), so the box under them reads as clipped privet and
# not a green brick
const HEDGE := Color(0.22, 0.38, 0.15)
static func hedge_fuzz(k: Frontier.Kit, a: Vector3, b: Vector3, h: float, w: float, r: RandomNumberGenerator, per_m := 12.0) -> void:
	# h: the height of its straight sides over a and b; over them its top is rounded, a half-cylinder w across
	var along := b - a
	var length := along.length()
	var d := along / length
	var side := Vector3.UP.cross(d).normalized()
	var rr := w * 0.5
	for i in int(length * per_m):
		var c := HEDGE.lerp(LEAF_LT, r.randf_range(0.0, 0.45))
		var p := a + along * r.randf()
		var ang := r.randf_range(-PI * 0.5, PI * 0.5) if r.randf() < 0.45 else 0.0
		var out: Vector3
		if ang != 0.0:
			# on the rounded top, standing a little out of it
			var nrm := side * sin(ang) + Vector3.UP * cos(ang)
			p += Vector3.UP * h + nrm * (rr + 0.015)
			out = nrm * 1.4 + Vector3(r.randf_range(-0.6, 0.6), 0.3, r.randf_range(-0.6, 0.6))
		else:
			var sg := 1.0 if r.randf() < 0.5 else -1.0
			p += side * sg * (rr + 0.015) + Vector3.UP * r.randf_range(0.08, h)
			out = side * sg * 1.5 + Vector3(r.randf_range(-0.6, 0.6), r.randf_range(-0.3, 0.7), r.randf_range(-0.6, 0.6))
		leaf(k, p, out, r.randf_range(0.09, 0.15), 0.07, 0.15, c, 0.0)
