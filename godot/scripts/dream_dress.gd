# 1923's clothes (build 107). The townsfolk wore what the wasteland's people wear with the straps taken off: a laced
# bodice and buckled bracers, a wizard's robe, riding boots. These are cut for the day: a sack suit with its lapels, tie
# and pocket flaps; a waistcoat over shirtsleeves; braces and rolled sleeves for the men who carry things; a uniform
# tunic with brass buttons; and for the women a straight frock with a sash at the hip and a pleated skirt to the calf,
# stockings, shoes with a strap. Each is turned round the skeleton's own bones, so it bends where they do, and is one
# mesh and one draw (dream_cloth.gdshader paints the tailoring), where the old clothes were five.
class_name DreamDress

const CUTS := ["suit", "vest", "work", "uniform", "frock", "frock2"]
enum P {COAT, TROUSERS, SHOE, SHIRT, LAPEL, BODICE, SKIRT, SASH, STOCKING, VEST, SLEEVE, TUNIC, BRACES, COLLAR}
static var _kept := {}
static var _mats := {}
static var _skins := {}

class Maker:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var ix := PackedInt32Array()
	func at(p: Vector3, part: int, W: Dictionary) -> int:
		v.append(p)
		n.append(Vector3.ZERO)
		uv.append(Vector2(p.x, p.y))
		uv2.append(Vector2(p.z, float(part)))
		var ks := W.keys()
		ks.sort_custom(func(x, y): return W[x] > W[y])
		var t := 0.0
		for i in mini(4, ks.size()):
			t += W[ks[i]]
		for i in 4:
			b.append(int(ks[i]) if i < ks.size() else 0)
			w.append(float(W[ks[i]]) / t if i < ks.size() else 0.0)
		return v.size() - 1
	# rows of points, each row as long as the last, joined; closed: round
	func sheet(rows: Array, part, weigh: Callable, closed := true, flip := false) -> void:
		var I: Array = []
		for j in rows.size():
			var r: Array = []
			for p in rows[j]:
				r.append(at(p, int(part[j]) if part is Array else int(part), weigh.call(p)))
			I.append(r)
		for j in rows.size() - 1:
			var m: int = I[j].size()
			for i in (m if closed else m - 1):
				var a: int = I[j][i]
				var c: int = I[j][(i + 1) % m]
				var d: int = I[j + 1][(i + 1) % m]
				var e: int = I[j + 1][i]
				ix.append_array(PackedInt32Array([a, c, d, a, d, e]) if not flip else PackedInt32Array([a, d, c, a, e, d]))
	func done(am: ArrayMesh) -> void:
		for t in range(0, ix.size(), 3):
			var f := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			for q in 3:
				n[ix[t + q]] += f
		for i in n.size():
			n[i] = n[i].normalized() if n[i].length() > 0.0 else Vector3.UP
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_INDEX] = ix
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

# a man's trunk and a woman's: [height, half width, front, back]
const MAN := [[0.8, 0.205, 0.098, -0.168], [0.88, 0.2, 0.1, -0.174], [0.96, 0.19, 0.106, -0.176], [1.05, 0.175, 0.116, -0.16], [1.13, 0.168, 0.121, -0.148], [1.22, 0.175, 0.129, -0.148], [1.32, 0.19, 0.129, -0.158],
	[1.4, 0.197, 0.12, -0.166], [1.45, 0.187, 0.1, -0.162], [1.49, 0.163, 0.079, -0.156], [1.522, 0.129, 0.06, -0.147], [1.55, 0.094, 0.038, -0.135]]
const WOMAN := [[0.875, 0.19, 0.106, -0.158], [0.95, 0.178, 0.103, -0.152], [1.05, 0.16, 0.106, -0.137], [1.15, 0.148, 0.11, -0.117], [1.25, 0.147, 0.119, -0.117], [1.33, 0.153, 0.124, -0.125], [1.39, 0.157, 0.1, -0.126],
	[1.43, 0.15, 0.072, -0.12], [1.458, 0.124, 0.05, -0.11], [1.478, 0.094, 0.034, -0.1]]

static func _prof(T: Array, y: float) -> Array:
	if y <= float(T[0][0]):
		return T[0]
	for i in T.size() - 1:
		if y <= float(T[i + 1][0]):
			var k: float = smoothstep(0.0, 1.0, (y - float(T[i][0])) / (float(T[i + 1][0]) - float(T[i][0]))) * 0.35 + 0.65 * (y - float(T[i][0])) / (float(T[i + 1][0]) - float(T[i][0]))
			return [y, lerpf(T[i][1], T[i + 1][1], k), lerpf(T[i][2], T[i + 1][2], k), lerpf(T[i][3], T[i + 1][3], k)]
	return T[-1]

const SQ := 2.35      # how square the trunk is in section
static func _round(q: Array, seg: int, grow := 0.0) -> Array:
	var r: Array = []
	var zc: float = (float(q[2]) + float(q[3])) * 0.5
	var hz: float = (float(q[2]) - float(q[3])) * 0.5 + grow
	var hx: float = float(q[1]) + grow
	for i in seg:
		var a := TAU * i / seg
		var s := sin(a)
		var c := cos(a)
		var k := pow(pow(absf(s), SQ) + pow(absf(c), SQ), -1.0 / SQ)
		r.append(Vector3(s * k * hx, q[0], zc + c * k * hz))
	return r

# the front of the trunk at x, y
static func _front(T: Array, x: float, y: float, out: float) -> Vector3:
	var q := _prof(T, y)
	var zc: float = (float(q[2]) + float(q[3])) * 0.5
	var hz: float = (float(q[2]) - float(q[3])) * 0.5
	return Vector3(x, y, zc + hz * pow(maxf(0.0, 1.0 - pow(absf(x) / float(q[1]), SQ)), 1.0 / SQ) + out)

static func mesh(cut: String, sk: Skeleton3D) -> ArrayMesh:
	if _kept.has(cut):
		return _kept[cut]
	var fem := cut.begins_with("frock")
	var B := func(nm: String) -> int: return sk.find_bone(nm)
	var R := func(nm: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(nm)).origin
	var M := Maker.new()
	var T: Array = WOMAN if fem else MAN
	var top := 1.478 if fem else 1.548
	var sp: Array = [[0.93, B.call("pelvis")], [1.04, B.call("spine_01")], [1.15, B.call("spine_02")], [1.27, B.call("spine_03")]]
	var sh: Vector3 = R.call("upperarm_l")
	var el: Vector3 = R.call("lowerarm_l")
	var hd: Vector3 = R.call("hand_l")
	var th: Vector3 = R.call("thigh_l")
	var kn: Vector3 = R.call("calf_l")
	var an: Vector3 = R.call("foot_l")
	# which bones carry a piece of the trunk
	var trunk := func(p: Vector3) -> Dictionary:
		var W := {}
		if p.y <= float(sp[0][0]):
			W[sp[0][1]] = 1.0
		elif p.y >= float(sp[3][0]):
			W[sp[3][1]] = 1.0
		else:
			for i in 3:
				if p.y <= float(sp[i + 1][0]):
					var k := smoothstep(0.0, 1.0, (p.y - float(sp[i][0])) / (float(sp[i + 1][0]) - float(sp[i][0])))
					W[sp[i][1]] = 1.0 - k
					W[sp[i + 1][1]] = k
					break
		# a coat's skirts and a frock's go a good part of the way with the legs
		var low := smoothstep(0.93, 0.62, p.y) * (0.82 if fem else 0.7)
		if low > 0.0:
			var l := smoothstep(-0.09, 0.09, p.x)
			W[sp[0][1]] = W.get(sp[0][1], 0.0) * (1.0 - low)
			W[B.call("thigh_l")] = low * l
			W[B.call("thigh_r")] = low * (1.0 - l)
		# the point of the shoulder with the arm
		var s := smoothstep(sh.x * 0.62, sh.x * 1.25, absf(p.x)) * smoothstep(1.28 if not fem else 1.26, 1.4 if not fem else 1.37, p.y) * 0.6
		if s > 0.0:
			for k in W.keys():
				W[k] *= 1.0 - s
			W[B.call("clavicle_l" if p.x > 0.0 else "clavicle_r")] = s
		return W
	var seg := 28
	# ---- the trunk
	var body: int = {"suit": P.COAT, "vest": P.VEST, "work": P.SHIRT, "uniform": P.TUNIC}.get(cut, P.BODICE)
	var rows: Array = []
	var from: float = {"suit": 0.8, "uniform": 0.82, "vest": 1.0, "work": 1.0}.get(cut, 0.875)
	var y := top
	while y > from + 0.001:
		rows.append(_round(_prof(T, y), seg, 0.0 if cut != "work" else -0.004))
		y -= 0.024 if y > 1.38 else 0.05
	rows.append(_round(_prof(T, from), seg, 0.004))
	rows.append(_round([from + 0.002, _prof(T, from)[1], _prof(T, from)[2], _prof(T, from)[3]], seg, -0.008))
	M.sheet(rows, body, trunk)
	if not fem:
		# ---- a shirt collar standing round the neck, and turned down
		var nk := func(_p): return {sp[3][1]: 0.55, B.call("neck_01"): 0.45}
		var cr: Array = []
		for q in [[1.51, 0.1, 0.04, -0.14], [1.54, 0.084, 0.028, -0.129], [1.556, 0.077, 0.02, -0.124], [1.572, 0.073, 0.012, -0.12], [1.578, 0.076, 0.015, -0.124], [1.559, 0.087, 0.038, -0.134], [1.543, 0.099, 0.05, -0.143], [1.531, 0.106, 0.056, -0.148]]:
			cr.append(_round(q, seg))
		M.sheet(cr, P.COLLAR, nk, true, true)
	if cut == "suit":
		# ---- the lapels, laid over the front, and the coat's own collar behind the neck
		for s: float in [-1.0, 1.0]:
			var lr: Array = []
			for i in 12:
				var t := i / 11.0
				var ly := lerpf(1.525, 1.16, t)
				var inn := 0.062 * pow(1.0 - t, 0.85) + 0.004
				var wide := 0.062 * smoothstep(1.05, 0.25, t) * (1.0 if t > 0.27 else 0.72)
				var r: Array = []
				for q in [0.0, 0.04, 0.5, 0.96, 1.0]:
					r.append(_front(T, s * (inn + wide * q), ly - 0.012 * q, (0.0015 if q in [0.0, 1.0] else 0.0085)))
				lr.append(r)
			M.sheet(lr, P.LAPEL, trunk, false, s > 0.0)
		var kr: Array = []
		for q in [[1.558, 0.0], [1.566, 0.006], [1.54, 0.015], [1.52, 0.017]]:
			var r: Array = []
			for i in 15:
				var a := lerpf(-1.9, 1.9, i / 14.0)
				var c := _prof(T, minf(q[0], 1.547))
				r.append(Vector3(sin(a) * (float(c[1]) + q[1]), q[0] - 0.016 * absf(a) / 1.9, (float(c[2]) + float(c[3])) * 0.5 - cos(a) * ((float(c[2]) - float(c[3])) * 0.5 + q[1])))
			kr.append(r)
		M.sheet(kr, P.LAPEL, trunk, false)
	# ---- the arms
	for s: float in [-1.0, 1.0]:
		var sd := "l" if s > 0.0 else "r"
		var bs: int = B.call("clavicle_" + sd)
		var bu: int = B.call("upperarm_" + sd)
		var bl: int = B.call("lowerarm_" + sd)
		var arm := func(p: Vector3) -> Dictionary:
			var x := absf(p.x)
			var k1 := smoothstep(sh.x - 0.045, sh.x + 0.055, x)
			var k2 := smoothstep(el.x - 0.055, el.x + 0.055, x)
			return {bs: (1.0 - k1), bu: k1 * (1.0 - k2), bl: k1 * k2}
		# [how far along: 0 shoulder, 1 elbow, 2 wrist; up and down; front to back]
		var L: Array
		var parts: Array = []
		match cut:
			"suit", "uniform": L = [[-0.3, 0.035, 0.04], [-0.14, 0.052, 0.066], [0.02, 0.064, 0.078], [0.14, 0.07, 0.077], [0.3, 0.07, 0.073], [0.55, 0.066, 0.068], [0.85, 0.062, 0.066], [1.0, 0.061, 0.066], [1.15, 0.058, 0.062], [1.5, 0.053, 0.056], [1.86, 0.047, 0.05], [1.9, 0.0475, 0.0505], [1.9, 0.04, 0.043]]
			"vest": L = [[-0.3, 0.035, 0.04], [-0.14, 0.052, 0.066], [0.02, 0.064, 0.077], [0.14, 0.071, 0.077], [0.3, 0.073, 0.075], [0.5, 0.071, 0.073], [0.8, 0.068, 0.071], [0.98, 0.066, 0.069], [1.15, 0.064, 0.066], [1.45, 0.06, 0.062], [1.72, 0.055, 0.057], [1.82, 0.042, 0.045], [1.94, 0.04, 0.042], [1.94, 0.034, 0.036]]
			"work": L = [[-0.3, 0.035, 0.04], [-0.14, 0.052, 0.066], [0.02, 0.064, 0.077], [0.14, 0.071, 0.077], [0.3, 0.073, 0.075], [0.5, 0.072, 0.074], [0.8, 0.068, 0.071], [0.94, 0.063, 0.066], [0.96, 0.069, 0.072], [1.06, 0.07, 0.073], [1.08, 0.066, 0.069], [1.08, 0.055, 0.058]]
			"frock2": L = [[-0.3, 0.03, 0.035], [-0.12, 0.045, 0.055], [0.03, 0.053, 0.063], [0.15, 0.057, 0.063], [0.3, 0.058, 0.06], [0.7, 0.054, 0.056], [1.0, 0.053, 0.055], [1.3, 0.051, 0.053], [1.6, 0.05, 0.052], [1.74, 0.053, 0.055], [1.76, 0.049, 0.051]]
			_: L = [[-0.3, 0.03, 0.035], [-0.12, 0.045, 0.055], [0.03, 0.053, 0.063], [0.15, 0.058, 0.063], [0.3, 0.061, 0.063], [0.6, 0.062, 0.064], [0.86, 0.068, 0.07], [0.98, 0.074, 0.076], [0.985, 0.068, 0.07]]
		var ar: Array = []
		for q in L:
			var t: float = q[0]
			var c: Vector3 = sh.lerp(el, t) if t < 1.0 else el.lerp(hd, t - 1.0)
			var r: Array = []
			for i in 14:
				var a := TAU * i / 14.0
				# (the elbow's cloth breaks; the armhole's higher at the top)
				var g := 1.0 + 0.045 * sin(t * 23.0 + a * 2.0) * smoothstep(0.5, 1.0, t) * smoothstep(1.7, 1.1, t)
				r.append(Vector3(s * (c.x), c.y + cos(a) * q[1] * g - 0.012 * smoothstep(0.35, 0.0, t), c.z + sin(a) * q[2] * g))
			ar.append(r)
			parts.append((P.TUNIC if cut == "uniform" else P.SLEEVE) if cut in ["suit", "uniform"] else (P.SHIRT if not fem else P.BODICE))
		M.sheet(ar, parts, arm, true, s < 0.0)
		if cut in ["suit"]:
			# an inch of cuff
			var cf: Array = []
			for q in [[1.86, 0.038], [1.95, 0.0375], [1.95, 0.032]]:
				var c: Vector3 = el.lerp(hd, q[0] - 1.0)
				var r: Array = []
				for i in 12:
					var a := TAU * i / 12.0
					r.append(Vector3(s * c.x, c.y + cos(a) * q[1], c.z + sin(a) * q[1] * 1.08))
				cf.append(r)
			M.sheet(cf, P.SHIRT, arm, true, s < 0.0)
		# ---- the legs
		var bt: int = B.call("thigh_" + sd)
		var bc: int = B.call("calf_" + sd)
		var bf: int = B.call("foot_" + sd)
		var ba: int = B.call("ball_" + sd)
		var bp: int = sp[0][1]
		var leg := func(p: Vector3) -> Dictionary:
			var k0 := smoothstep(1.0, 0.84, p.y)
			var k2 := smoothstep(kn.y + 0.075, kn.y - 0.075, p.y)
			var k3 := smoothstep(an.y + 0.05, an.y - 0.02, p.y) * 0.5
			return {bp: 1.0 - k0, bt: k0 * (1.0 - k2), bc: k0 * k2 * (1.0 - k3), bf: k0 * k2 * k3}
		var G: Array
		if fem:
			G = [[0.56, 0.062, 0.066, -0.004], [kn.y, 0.055, 0.06, 0.0], [0.45, 0.05, 0.054, -0.01], [0.38, 0.053, 0.059, -0.022], [0.32, 0.052, 0.058, -0.026], [0.24, 0.043, 0.047, -0.022], [0.16, 0.034, 0.038, -0.014], [0.1, 0.032, 0.038, -0.006], [0.06, 0.033, 0.042, 0.0]]
		else:
			G = [[1.02, 0.09, 0.125, 0.0], [0.94, 0.104, 0.128, -0.004], [0.86, 0.102, 0.118, -0.002], [0.74, 0.093, 0.104, 0.0], [0.62, 0.083, 0.093, 0.004], [kn.y, 0.077, 0.087, 0.006], [0.44, 0.073, 0.084, -0.004], [0.32, 0.07, 0.083, -0.012], [0.2, 0.067, 0.083, -0.008], [0.1, 0.066, 0.086, 0.002], [0.075, 0.068, 0.09, 0.008], [0.078, 0.058, 0.078, 0.008]]
		var gr: Array = []
		for q in G:
			var c: Vector3 = th.lerp(kn, clampf((th.y - q[0]) / (th.y - kn.y), 0.0, 1.0)) if q[0] > kn.y else kn.lerp(an, clampf((kn.y - q[0]) / (kn.y - an.y), 0.0, 1.0))
			var r: Array = []
			for i in 16:
				var a := TAU * i / 16.0
				# (a crease ironed down the front)
				var g := 1.0 + (0.05 * pow(maxf(0.0, cos(a)), 10.0) + 0.03 * sin(q[0] * 34.0 + a * 2.0) * smoothstep(0.3, 0.12, q[0]) if not fem else 0.0)
				var x: float = c.x + sin(a) * q[1]
				# (the two legs meet at the middle, no further)
				if not fem:
					x = maxf(x, 0.003 + 0.02 * smoothstep(0.85, 0.7, q[0]))
				r.append(Vector3(s * x, q[0], c.z + q[3] + cos(a) * q[2] * g))
			gr.append(r)
		M.sheet(gr, P.STOCKING if fem else P.TROUSERS, leg, true, s < 0.0)
		# ---- the shoes: [along, half width, top]
		var F: Array = [[-0.075, 0.012, 0.03], [-0.07, 0.03, 0.06], [-0.045, 0.036, 0.088 if not fem else 0.07], [0.0, 0.039, 0.098 if not fem else 0.066], [0.05, 0.042, 0.082 if not fem else 0.05], [0.1, 0.047, 0.066 if not fem else 0.044], [0.15, 0.048, 0.055 if not fem else 0.04],
			[0.19, 0.043, 0.048 if not fem else 0.036], [0.222, 0.03, 0.039 if not fem else 0.03], [0.238, 0.01, 0.022]]
		var fk := 0.9 if fem else 1.03
		var foot := func(p: Vector3) -> Dictionary:
			var k := smoothstep(0.03, 0.09, p.z)
			return {bf: 1.0 - k, ba: k}
		var fr: Array = []
		for q in F:
			var r: Array = []
			for i in 12:
				var a := TAU * i / 12.0
				var up := cos(a)
				var hw: float = q[1] * fk
				var px: float = sin(a) * hw * (1.12 if up < -0.4 else 1.0)
				var py: float = (float(q[2]) * pow(up, 0.75) if up > 0.0 else 0.0) + 0.012
				if up <= 0.0:
					py = lerpf(0.014, 0.0, minf(1.0, -up * 3.0))
				# (a heel, and the hollow in front of it)
				if up < -0.3 and q[0] > 0.0 and q[0] < 0.1:
					py += 0.012 if fem else 0.007
				r.append(Vector3(s * (an.x + 0.004 * q[0] / 0.2 + px), py - 0.004, an.z + (float(q[0]) + 0.01) * fk))
			fr.append(r)
		M.sheet(fr, P.SHOE, foot, true, s > 0.0)
	if fem:
		# ---- the sash, and the skirt in pleats from it
		var sr: Array = []
		for q in [[0.918, 0.003], [0.914, 0.008], [0.885, 0.0095], [0.858, 0.009], [0.852, 0.004]]:
			sr.append(_round([q[0], _prof(T, q[0])[1], _prof(T, q[0])[2], _prof(T, q[0])[3]], seg, q[1]))
		M.sheet(sr, P.SASH, trunk)
		var kr: Array = []
		var hem := 0.36 if cut == "frock" else 0.31
		for i in 9:
			var t := i / 8.0
			var yy := lerpf(0.875, hem, t)
			var r: Array = []
			var g := lerpf(0.004, 0.062, pow(t, 0.9))
			for k in 56:
				var a := TAU * k / 56.0
				var pl := (0.5 - absf(fposmod(k / 4.0, 1.0) - 0.5) * 2.0) * lerpf(0.0, 0.017, t)
				var c := cos(a)
				var ss := sin(a)
				var kk := pow(pow(absf(ss), 2.1) + pow(absf(c), 2.1), -1.0 / 2.1)
				r.append(Vector3(ss * kk * (0.19 + g + pl), yy + 0.006 * sin(a * 3.0) * t, -0.026 + c * kk * (0.132 + g + pl)))
			kr.append(r)
		var last: Array = kr[-1].map(func(p): return Vector3(p.x * 0.96, p.y + 0.004, -0.026 + (p.z + 0.026) * 0.96))
		kr.append(last)
		M.sheet(kr, P.SKIRT, trunk)
	if cut == "work" or cut == "vest":
		# ---- the trousers' seat, up to the waistband
		var wr: Array = []
		for q in [[1.075, -0.001], [1.07, 0.006], [1.03, 0.007], [0.97, 0.004], [0.9, -0.004], [0.86, -0.03]]:
			wr.append(_round([q[0], _prof(T, q[0])[1], _prof(T, q[0])[2], _prof(T, q[0])[3]], seg, q[1]))
		M.sheet(wr, P.TROUSERS, trunk)
	if cut == "work":
		# braces over the shoulders, crossed behind
		for s: float in [-1.0, 1.0]:
			var br: Array = []
			for i in 22:
				var t := i / 21.0
				var r: Array = []
				for e: float in [-0.016, 0.016]:
					var p: Vector3
					if t < 0.46:
						p = _front(T, s * lerpf(0.082, 0.1, t / 0.46) + e, lerpf(1.06, 1.46, t / 0.46), 0.005)
					elif t < 0.56:
						var u := (t - 0.46) / 0.1
						var q := _prof(T, lerpf(1.46, 1.5, sin(u * PI)))
						p = Vector3(s * 0.1 + e, 1.478 + 0.03 * sin(u * PI) , lerpf(0.092, -0.14, u))
					else:
						var u := (t - 0.56) / 0.44
						var yy := lerpf(1.45, 1.06, u)
						var x := s * lerpf(0.1, -0.06, u) + e
						var q := _prof(T, yy)
						p = Vector3(x, yy, (float(q[2]) + float(q[3])) * 0.5 - (float(q[2]) - float(q[3])) * 0.5 * pow(maxf(0.0, 1.0 - pow(absf(x) / float(q[1]), SQ)), 1.0 / SQ) - 0.005)
					r.append(p)
				br.append(r)
			M.sheet(br, P.BRACES, trunk, false, false)
	var am := ArrayMesh.new()
	M.done(am)
	_hands(am, sk, fem, 1.8 if cut in ["suit", "uniform", "vest"] else (1.5 if cut == "frock2" else 0.8))
	# (with coarser ones of itself for further off, as an imported model has: a street of people is most of its triangles)
	var im := ImporterMesh.new()
	for si in am.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(si))
	var bt: Array = []
	for bi in sk.get_bone_count():
		bt.append(Transform3D())
	im.generate_lods(60.0, 25.0, bt)
	var lm := im.get_mesh()
	if lm != null and lm.get_surface_count() == am.get_surface_count():
		am = lm
	_kept[cut] = am
	return am

# the hands and what shows of the arms: a man's, brought to a woman's bones for her
static func _hands(am: ArrayMesh, sk: Skeleton3D, fem: bool, from: float) -> void:
	var src := (load("res://chars/Male_Peasant.gltf") as PackedScene).instantiate()
	var ssk := src.find_child("Skeleton3D", true, false) as Skeleton3D
	var mi := src.find_child("Male_Peasant_Arms", true, false) as MeshInstance3D
	for si in mi.mesh.get_surface_count():
		var mt := mi.mesh.surface_get_material(si)
		if mt == null or not String(mt.resource_name).begins_with("MI_Regular"):
			continue
		var a := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var per := b.size() / v.size()
		var bone := {}
		var move := {}
		for q in mi.skin.get_bind_count():
			var nm := String(mi.skin.get_bind_name(q))
			var j := sk.find_bone(nm) if nm != "" else sk.find_bone(ssk.get_bone_name(mi.skin.get_bind_bone(q)))
			bone[q] = maxi(j, 0)
			# (from where the bone was to where it is; a woman's hand a tenth finer)
			move[q] = sk.get_bone_global_rest(maxi(j, 0)) * Transform3D(Basis.from_scale(Vector3.ONE * (0.89 if fem else 1.0)), Vector3.ZERO) * mi.skin.get_bind_pose(q)
		var el := sk.get_bone_global_rest(sk.find_bone("lowerarm_l")).origin
		var hd := sk.get_bone_global_rest(sk.find_bone("hand_l")).origin
		var cut_x := lerpf(el.x, hd.x, from - 1.0)
		var nb := PackedInt32Array()
		var nw := PackedFloat32Array()
		for i in v.size():
			var p := Vector3.ZERO
			for q in per:
				var wt := w[i * per + q]
				if wt > 0.0:
					p += (move[b[i * per + q]] as Transform3D) * v[i] * wt
				if q < 4:
					nb.append(bone[b[i * per + q]])
					nw.append(wt)
			v[i] = p
		var keep := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			if absf(v[ix[t]].x) > cut_x or absf(v[ix[t + 1]].x) > cut_x or absf(v[ix[t + 2]].x) > cut_x:
				keep.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		for c in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
			o[c] = a[c]
		o[Mesh.ARRAY_VERTEX] = v
		o[Mesh.ARRAY_BONES] = nb
		o[Mesh.ARRAY_WEIGHTS] = nw
		o[Mesh.ARRAY_INDEX] = keep
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
		break
	src.free()

# C: {coat, legs, shirt, tie, weave, vest}
static func material(C: Dictionary) -> ShaderMaterial:
	var key := str(C)
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/dream_cloth.gdshader")
		for k in C:
			m.set_shader_parameter(k, C[k])
		_mats[key] = m
	return _mats[key]

# m: somebody built by Humanoid.build: what they had on comes off, this goes on
static func put(m: Node3D, cut: String, C: Dictionary, skin: Color) -> MeshInstance3D:
	var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
	for c in sk.get_children():
		if c is MeshInstance3D and (String(c.name).begins_with("Male_") or String(c.name).begins_with("Female_") or String(c.name).to_lower().begins_with("superhero")):
			sk.remove_child(c)
			c.free()
	var fem := cut.begins_with("frock")
	if not _skins.has(fem):
		_skins[fem] = sk.create_skin_from_rest_transforms()
	var mi := MeshInstance3D.new()
	mi.name = "Clothes"
	mi.mesh = mesh(cut, sk)
	mi.skin = _skins[fem]
	mi.set_surface_override_material(0, material(C))
	mi.set_surface_override_material(1, HeadHD.body_mat(false, skin))
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi
