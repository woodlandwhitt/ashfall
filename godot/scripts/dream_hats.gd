class_name DreamHats
# (build 62) hats for 1923 (Ian: "ensure the hats are appropriate with the time and don't clip over their heads or
# eyes"). The old ones were a few plain cylinders off the shelf, the same size for every head: the crown was narrower
# than the skull, so the head came through its sides, and a woman's sat so low its brim was across her eyebrows.
# These are made to the heads: each sits with its band on the forehead a couple of fingers above the brows, its crown
# clear of the skull and the hair under it, and nothing below the brows. The ones of the day: a fedora with its
# pinched front and creased crown, a bowler, a straw boater with its ribbon (it's June), a soft flat cap, a
# policeman's or motorman's peaked cap, and for the women the cloche, a bell close over a bob, its band and bow.
# One mesh for each hat, its band and trim in the same mesh: one draw a head where the old ones took three or four.

const KINDS := ["fedora", "bowler", "boater", "flatcap", "cap", "cloche"]

static var _mat: StandardMaterial3D
static var _meshes := {}

static func add(root: Node3D, kind: String, col: Color) -> MeshInstance3D:
	var skel := root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null or kind == "":
		return null
	var hb := skel.find_bone("Head")
	if hb < 0:
		return null
	var fem := skel.get_bone_global_rest(hb).origin.y < 1.58
	if kind == "cloche" and not fem:
		kind = "fedora"
	if not kind in KINDS:
		kind = "cloche" if fem else "fedora"
	if kind == "boater":
		col = Color(0.86, 0.76, 0.52)
	var key := "%s|%s|%s" % [kind, "f" if fem else "m", col.to_html()]
	if not _meshes.has(key):
		_meshes[key] = _build(kind, fem, col)
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.85
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Head"
	skel.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.name = "Hat"
	mi.mesh = _meshes[key]
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ba.add_child(mi)
	return mi

# ---------------------------------------------------------------- building
# all in the head bone's space: y up from the base of the skull, z forward. The heads, measured: a man's skull is
# 0.21 m wide by 0.23 deep, its top 0.21 over the bone, his brows' top 0.125 over it; a woman's 0.18 by 0.225, top
# 0.215, brows 0.135, her bob 0.2 wide by 0.245 deep and 0.225 high
static var _st: SurfaceTool
static var _c := Color.WHITE

static var _xf := Transform3D.IDENTITY
static func _v(p: Vector3, n: Vector3) -> void:
	_st.set_color(_c)
	_st.set_normal(_xf.basis * n)
	_st.add_vertex(_xf * p)

# a ring: an ellipse rx by rz round (0, y, cz), the height going up at the front by tilt (per metre of z)
static func _ring(y: float, rx: float, rz: float, cz: float, tilt := 0.0, seg := 20) -> Array:
	var r: Array = []
	for i in seg:
		var a := TAU * i / seg
		var x := sin(a) * rx
		var z := cos(a) * rz
		r.append(Vector3(x, y + z * tilt, cz + z))
	return r

static func _band(a: Array, b: Array) -> void:
	var n := a.size()
	for i in n:
		var j := (i + 1) % n
		var p0: Vector3 = a[i]
		var p1: Vector3 = a[j]
		var q0: Vector3 = b[i]
		var q1: Vector3 = b[j]
		var nrm := (p1 - p0).cross(q0 - p0).normalized()
		if nrm.dot(Vector3(p0.x, 0, p0.z)) < 0.0 and absf(nrm.y) < 0.9:
			nrm = -nrm
		_v(p0, nrm); _v(q0, nrm); _v(p1, nrm)
		_v(p1, nrm); _v(q0, nrm); _v(q1, nrm)

static func _cap(r: Array, up := true) -> void:
	var c := Vector3.ZERO
	for p: Vector3 in r:
		c += p
	c /= r.size()
	var n := r.size()
	for i in n:
		var j := (i + 1) % n
		_v(c, Vector3.UP if up else Vector3.DOWN)
		_v(r[i] if up else r[j], Vector3.UP if up else Vector3.DOWN)
		_v(r[j] if up else r[i], Vector3.UP if up else Vector3.DOWN)

# a stack of rings, joined, from the band up; the last one capped
static func _stack(rings: Array, top := true) -> void:
	for i in rings.size() - 1:
		_band(rings[i], rings[i + 1])
	if top:
		_cap(rings[rings.size() - 1])

static func _build(kind: String, fem: bool, col: Color) -> ArrayMesh:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color(0.07, 0.06, 0.05)
	var band := col.darkened(0.55)
	# where the band sits: on the forehead, clear of the brows, round the skull's widest
	# (build 66) Ian: "make the npcs hats fit". Set down onto the head: the band at the widest of the skull, a finger
	# over the brows at the front and lower at the back over the occiput, as a hat is worn (they sat 2 cm higher and
	# level, so they looked perched on the crown with the skull's whole top half showing under them)
	var by := 0.142 if not fem else 0.148
	_xf = Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3.ZERO)
	_xf.origin = Vector3(0, by, 0) - _xf.basis * Vector3(0, by, 0)
	if kind == "cloche":
		_xf = Transform3D.IDENTITY     # (shaped to the bob already: low at the back, its edge over the brows)
	var rx := 0.114 if not fem else 0.112
	var rz := 0.133 if not fem else 0.136
	var cz := 0.014 if not fem else 0.0
	match kind:
		"fedora":
			_c = col
			var rings: Array = []
			for i in 6:
				var u := i / 5.0
				var w := lerpf(1.0, 0.84, u)
				var y := by + u * 0.125
				var r := _ring(y, rx * w + 0.004, rz * w + 0.004, cz - u * 0.006, -0.05)
				# the pinch at the front of the crown, and the crease down its middle
				for k in r.size():
					var p: Vector3 = r[k]
					var fz := (p.z - cz) / rz
					if u > 0.4 and fz > 0.5:
						p.x *= lerpf(1.0, 0.8, (u - 0.4) / 0.6 * (fz - 0.5) * 2.0)
					r[k] = p
				rings.append(r)
			_stack(rings, false)
			# the top, dented along the middle front to back
			var top: Array = rings[5]
			var mid := _ring(by + 0.105, 0.012, rz * 0.7, cz - 0.006, -0.05)
			_band(top, mid)
			_cap(mid)
			# the band, and the brim: snapped down a little at the front, up a little at the back
			_c = band
			_stack([_ring(by - 0.002, rx + 0.006, rz + 0.006, cz, -0.05), _ring(by + 0.032, rx * 0.985 + 0.006, rz * 0.985 + 0.006, cz, -0.05)], false)
			_c = col
			var b0 := _ring(by, rx + 0.004, rz + 0.004, cz, -0.05)
			var b1 := _ring(by - 0.004, rx + 0.06, rz + 0.068, cz, 0.0)
			for k in b1.size():
				var p: Vector3 = b1[k]
				var fz := (p.z - cz) / (rz + 0.068)
				p.y += (-0.018 if fz > 0.3 else 0.01) * absf(fz)
				b1[k] = p
			_band(b0, b1)
		"bowler":
			_c = col
			var rings: Array = []
			for i in 7:
				var a := i / 6.0 * PI * 0.5
				rings.append(_ring(by + sin(a) * 0.125, rx * cos(a) * 0.98 + 0.006, rz * cos(a) * 0.98 + 0.006, cz, -0.03))
			_stack(rings)
			_c = band
			_stack([_ring(by - 0.002, rx + 0.008, rz + 0.008, cz, -0.03), _ring(by + 0.022, rx + 0.007, rz + 0.007, cz, -0.03)], false)
			_c = col
			var b1 := _ring(by - 0.002, rx + 0.038, rz + 0.044, cz, -0.03)
			for k in b1.size():
				var p: Vector3 = b1[k]
				var sx := absf(p.x) / (rx + 0.038)
				p.y += 0.022 * sx * sx
				b1[k] = p
			_band(_ring(by, rx + 0.006, rz + 0.006, cz, -0.03), b1)
		"boater":
			_c = col
			_stack([_ring(by, rx + 0.006, rz + 0.006, cz), _ring(by + 0.092, rx + 0.004, rz + 0.004, cz)])
			_c = Color(0.08, 0.08, 0.14)
			_stack([_ring(by + 0.004, rx + 0.009, rz + 0.009, cz), _ring(by + 0.036, rx + 0.009, rz + 0.009, cz)], false)
			_c = col
			_band(_ring(by, rx + 0.006, rz + 0.006, cz), _ring(by, rx + 0.066, rz + 0.072, cz))
			_band(_ring(by, rx + 0.066, rz + 0.072, cz), _ring(by - 0.006, rx + 0.068, rz + 0.074, cz))
		"flatcap":
			_c = col
			# the soft body: low at the front, full and flat at the back, out over the peak
			var rings: Array = []
			for i in 4:
				var u := i / 3.0
				var r := _ring(by + u * 0.074, rx * lerpf(1.0, 1.05, u) + 0.006, rz * lerpf(1.0, 1.1, u) + 0.006, cz + u * 0.014, lerpf(-0.05, -0.2, u))
				rings.append(r)
			_stack(rings)
			# the peak, short and stiff, over the brows (not down over the eyes)
			_c = col.darkened(0.15)
			var pk0: Array = []
			var pk1: Array = []
			for i in 9:
				var a := lerpf(-1.05, 1.05, i / 8.0)
				pk0.append(Vector3(sin(a) * (rx + 0.006), by - 0.004, cz + cos(a) * (rz + 0.006)))
				pk1.append(Vector3(sin(a) * (rx + 0.01), by - 0.016, cz + cos(a) * (rz + 0.058)))
			for i in 8:
				var n := Vector3.UP
				_v(pk0[i], n); _v(pk1[i], n); _v(pk0[i + 1], n)
				_v(pk0[i + 1], n); _v(pk1[i], n); _v(pk1[i + 1], n)
		"cap":
			# a peaked cap: the band, the wider flat top, the black peak, a badge
			_c = col
			var b := _ring(by, rx + 0.006, rz + 0.006, cz, -0.06)
			var b2 := _ring(by + 0.055, rx + 0.008, rz + 0.008, cz, -0.06)
			var t1 := _ring(by + 0.095, rx + 0.03, rz + 0.034, cz - 0.004, -0.1)
			var t2 := _ring(by + 0.1, rx + 0.028, rz + 0.032, cz - 0.004, -0.1)
			_stack([b, b2, t1, t2])
			_c = dark
			_stack([_ring(by - 0.002, rx + 0.009, rz + 0.009, cz, -0.06), _ring(by + 0.03, rx + 0.009, rz + 0.009, cz, -0.06)], false)
			var pk0: Array = []
			var pk1: Array = []
			for i in 9:
				var a := lerpf(-1.1, 1.1, i / 8.0)
				pk0.append(Vector3(sin(a) * (rx + 0.008), by - 0.004, cz + cos(a) * (rz + 0.008)))
				pk1.append(Vector3(sin(a) * (rx + 0.012), by - 0.028, cz + cos(a) * (rz + 0.062)))
			for i in 8:
				_v(pk0[i], Vector3.UP); _v(pk1[i], Vector3.UP); _v(pk0[i + 1], Vector3.UP)
				_v(pk0[i + 1], Vector3.UP); _v(pk1[i], Vector3.UP); _v(pk1[i + 1], Vector3.UP)
			_c = Color(0.75, 0.6, 0.28)
			var bz := cz + rz + 0.012
			var bc := Vector3(0, by + 0.05 + 0.0, bz)
			for i in 6:
				var a0 := TAU * i / 6.0
				var a1 := TAU * (i + 1) / 6.0
				_v(bc, Vector3.BACK); _v(bc + Vector3(cos(a0), sin(a0), 0) * 0.014, Vector3.BACK); _v(bc + Vector3(cos(a1), sin(a1), 0) * 0.014, Vector3.BACK)
		"cloche":
			# a bell close over the bob: its edge just above the brows at the front, down over the hair at the sides and
			# back; a narrow turned brim, a ribbon band and a bow at the side
			_c = col
			# its edge: 0.16 over the bone at the front (above her brows at 0.135), 0.06 at the back, over the bob
			var yc := 0.11
			var t := 0.34
			var rings: Array = []
			for i in 8:
				var u := i / 7.0
				var a := u * PI * 0.5
				var w := lerpf(cos(a), 1.0, 0.2) if u < 1.0 else 0.0
				var y := lerpf(yc, 0.255, sin(a))
				rings.append(_ring(y, (rx + 0.012) * w + 0.003, (rz + 0.014) * w + 0.003, cz - 0.006, t * (1.0 - sin(a))))
			_stack(rings)
			_c = band
			_stack([_ring(yc + 0.012, rx + 0.016, rz + 0.018, cz - 0.006, t * 0.92), _ring(yc + 0.036, rx + 0.016, rz + 0.018, cz - 0.006, t * 0.85)], false)
			# the bow on the left
			var bw := Vector3(rx + 0.018, yc + 0.028, cz - 0.03)
			for s: float in [-1.0, 1.0]:
				_v(bw, Vector3.RIGHT); _v(bw + Vector3(0.008, 0.022, s * 0.03), Vector3.RIGHT); _v(bw + Vector3(0.008, -0.018, s * 0.03), Vector3.RIGHT)
			# the narrow brim, turned down a touch
			_c = col.darkened(0.1)
			_band(_ring(yc, rx + 0.013, rz + 0.015, cz - 0.006, t), _ring(yc - 0.012, rx + 0.032, rz + 0.036, cz - 0.006, t * 1.02))
	var m := _st.commit()
	_st = null
	return m
