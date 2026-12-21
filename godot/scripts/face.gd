# build 31: faces that move. The heads came with no jaw bone and no shapes, so the shapes are made here from the head
# mesh itself, the first time each head is used:
#   jaw    the lower lip and chin swing down about a hinge behind the mouth
#   wide   the corners of the mouth drawn out (ee, s, t)
#   round  the corners drawn in and the lips pushed forward (oo, oh, w)
#   blink  the eyes closed to a line
#   brows  the eyebrows raised (a question, surprise); frown: their inner ends drawn down
# and a mouth: a copy of the skin round the lips, a hair proud of it, dark only where the lips have parted, so an open
# jaw shows a mouth and not stretched skin. Lip sync reads the voice as it plays (a spectrum analyser on the voice's
# own bus): how loud it is opens the jaw, how bright it is widens the mouth, how dull rounds it. Whoever is speaking
# (the one you're talking to, a companion's bark) moves their mouth to their own words.
# Face is the per-person node: it blinks, raises and knits the brows, and turns the head (HeadLook) toward whoever
# it's paying attention to: you, when you come close or talk to them.
class_name Face
extends Node

# ---------------------------------------------------------------- the shapes, made once per head mesh
static var _cache := {}

class Geo:
	var mouth_y := 0.0
	var mouth_z := 0.0
	var nose_y := 0.0
	var chin_y := 0.0

static func _geo(v: PackedVector3Array) -> Geo:
	var g := Geo.new()
	var nose := Vector3(0, 0, -1e9)
	for p in v:
		if absf(p.x) < 0.015 and p.y > 1.45 and p.z > nose.z:
			nose = p
	g.nose_y = nose.y
	# the chin: down the middle of the face from the nose, slice by slice, to where the front falls away (build 33:
	# the lowest forward point anywhere took the male head's neck for its chin, and its mouth went on under the jaw)
	var prof := {}
	for p in v:
		if absf(p.x) < 0.012 and p.y < nose.y and p.y > nose.y - 0.2:
			var k := int(floor(p.y / 0.004))
			if not prof.has(k) or p.z > prof[k]:
				prof[k] = p.z
	var chin := nose.y - 0.08
	var k0 := int(floor(nose.y / 0.004))
	var miss := 0
	for k in range(k0, k0 - 50, -1):
		if not prof.has(k):
			miss += 1
			if miss > 3:
				break
			continue
		miss = 0
		if float(prof[k]) < nose.z - 0.07:
			break
		chin = k * 0.004
	g.chin_y = chin
	g.mouth_y = nose.y - 0.42 * (nose.y - chin)
	var mz := -1e9
	for p in v:
		if absf(p.x) < 0.012 and absf(p.y - g.mouth_y) < 0.008 and p.z > mz:
			mz = p.z
	g.mouth_z = mz
	return g

# where a point of the face goes under each shape at full weight
static func _jaw(p: Vector3, g: Geo) -> Vector3:
	if p.y > g.mouth_y or p.z < g.mouth_z - 0.09:
		return p
	var lat := smoothstep(0.075, 0.04, absf(p.x))
	var below := smoothstep(g.chin_y - 0.035, g.chin_y - 0.005, p.y)       # into the neck it fades
	var w := lat * below
	if w <= 0.0:
		return p
	var piv := Vector3(0, g.mouth_y + 0.012, g.mouth_z - 0.075)
	var q := (p - piv).rotated(Vector3.RIGHT, 0.2 * w)
	return piv + q

static func _wide(p: Vector3, g: Geo) -> Vector3:
	var d := Vector2(p.x, (p.y - g.mouth_y) * 1.6).length()
	if d > 0.035 or p.z < g.mouth_z - 0.03:
		return p
	var f := smoothstep(0.035, 0.012, d) * smoothstep(0.0, 0.012, absf(p.x))
	return p + Vector3(signf(p.x) * 0.005 * f, 0.001 * f, -0.0015 * f)

static func _round(p: Vector3, g: Geo) -> Vector3:
	var d := Vector2(p.x, (p.y - g.mouth_y) * 1.4).length()
	if d > 0.035 or p.z < g.mouth_z - 0.03:
		return p
	var f := smoothstep(0.035, 0.008, d)
	return p + Vector3(-signf(p.x) * 0.006 * f * smoothstep(0.0, 0.015, absf(p.x)), 0.0, 0.0045 * f)

const SHAPES := ["jaw", "wide", "round"]

static func _shape(i: int, p: Vector3, g: Geo) -> Vector3:
	match i:
		0: return _jaw(p, g)
		1: return _wide(p, g)
		_: return _round(p, g)

# the head with its mouth shapes, and the mouth that goes with it: [head mesh, mouth mesh]
static func head_meshes(src: ArrayMesh) -> Array:
	if _cache.has(src):
		return _cache[src]
	var res: Array = [src, null]
	_cache[src] = res
	if src.get_surface_count() != 1 or src.get_blend_shape_count() > 0:
		return res
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if v.is_empty() or idx.is_empty():
		return res
	var g := _geo(v)
	if OS.get_cmdline_user_args().has("--facedbg"):
		var prof := {}
		for p in v:
			if absf(p.x) < 0.01 and p.y > 1.45 and p.y < 1.72:
				var k := int(floor(p.y / 0.005))
				if not prof.has(k) or p.z > prof[k]:
					prof[k] = p.z
		var ks := prof.keys()
		ks.sort()
		print("FACEDBG nose %.3f chin %.3f mouth %.3f mz %.3f verts %d" % [g.nose_y, g.chin_y, g.mouth_y, g.mouth_z, v.size()])
		print("FACEDBG prof ", " ".join(ks.map(func(k): return "%.3f:%.3f" % [k * 0.005, prof[k]])))
	if g.mouth_z < 0.0 or g.chin_y > 2.0:
		return res
	var fmt := src.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	# the head again, with three shapes
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for s in SHAPES:
		out.add_blend_shape(s)
	var bl: Array = []
	for si in SHAPES.size():
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		var pv := PackedVector3Array()
		pv.resize(v.size())
		for k in v.size():
			pv[k] = _shape(si, v[k], g)
		b[Mesh.ARRAY_VERTEX] = pv
		b[Mesh.ARRAY_NORMAL] = nr
		if arr[Mesh.ARRAY_TANGENT] != null:
			b[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		bl.append(b)
	for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		arr[c] = null
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, bl, {}, fmt)
	if out.get_surface_count() == 0:
		return res
	out.surface_set_material(0, src.surface_get_material(0))
	res[0] = out
	_geo_of[out] = g
	# the mouth: the skin round the lips, copied a hair outward, with its rest place on the face as UV
	var keep := {}
	var tris := PackedInt32Array()
	for t in idx.size() / 3:
		var ok := true
		for k in 3:
			var p := v[idx[t * 3 + k]]
			if absf(p.x) > 0.036 or absf(p.y - g.mouth_y) > 0.024 or p.z < g.mouth_z - 0.03:
				ok = false
				break
		if ok:
			for k in 3:
				var vi := idx[t * 3 + k]
				if not keep.has(vi):
					keep[vi] = keep.size()
				tris.append(keep[vi])
	if tris.is_empty():
		return res
	var mv := PackedVector3Array()
	var mn := PackedVector3Array()
	var muv := PackedVector2Array()
	mv.resize(keep.size())
	mn.resize(keep.size())
	muv.resize(keep.size())
	var bo = arr[Mesh.ARRAY_BONES]
	var we = arr[Mesh.ARRAY_WEIGHTS]
	var per: int = (bo.size() / v.size()) if bo != null else 0
	var mbo := PackedInt32Array()
	var mwe := PackedFloat32Array()
	mbo.resize(keep.size() * per)
	mwe.resize(keep.size() * per)
	for vi in keep:
		var j: int = keep[vi]
		mv[j] = v[vi] + nr[vi] * 0.0007
		mn[j] = nr[vi]
		muv[j] = Vector2(v[vi].x / 0.03, (v[vi].y - g.mouth_y) / 0.02)
		for k in per:
			mbo[j * per + k] = bo[vi * per + k]
			mwe[j * per + k] = we[vi * per + k]
	var ma := []
	ma.resize(Mesh.ARRAY_MAX)
	ma[Mesh.ARRAY_VERTEX] = mv
	ma[Mesh.ARRAY_NORMAL] = mn
	ma[Mesh.ARRAY_TEX_UV] = muv
	ma[Mesh.ARRAY_INDEX] = tris
	if per > 0:
		ma[Mesh.ARRAY_BONES] = mbo
		ma[Mesh.ARRAY_WEIGHTS] = mwe
	var mbl: Array = []
	for si in SHAPES.size():
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		var pv := PackedVector3Array()
		pv.resize(mv.size())
		for vi in keep:
			pv[keep[vi]] = _shape(si, v[vi], g) + nr[vi] * 0.0007
		b[Mesh.ARRAY_VERTEX] = pv
		b[Mesh.ARRAY_NORMAL] = mn
		mbl.append(b)
	var mo := ArrayMesh.new()
	mo.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for s in SHAPES:
		mo.add_blend_shape(s)
	mo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ma, mbl, {}, fmt)
	if mo.get_surface_count() > 0:
		res[1] = mo
		res.append(g)
		mo.set_meta("band", 1.0 if g.nose_y > 1.64 else 0.0)      # the men's heads: teeth in a band (see the shader)
	return res

# the eyes, with a blink; the brows, raised and knit
static func eyes_mesh(src: ArrayMesh) -> ArrayMesh:
	return _simple(src, ["blink"], func(si: int, p: Vector3, c: Vector3) -> Vector3:
		return Vector3(p.x, lerpf(p.y, c.y - 0.002, 0.88), p.z - 0.001))

static func brows_mesh(src: ArrayMesh) -> ArrayMesh:
	return _simple(src, ["raise", "frown"], func(si: int, p: Vector3, c: Vector3) -> Vector3:
		if si == 0:
			return p + Vector3(0, 0.006 + 0.002 * smoothstep(0.05, 0.01, absf(p.x)), 0.0)
		# frown: the inner ends down and in, the outer a touch up
		var inner := smoothstep(0.045, 0.01, absf(p.x))
		return p + Vector3(-signf(p.x) * 0.002 * inner, -0.005 * inner + 0.0015 * (1.0 - inner), 0.0))

# shapes from a function of each point (and the centre of its own side, for the eyes)
static func _simple(src: ArrayMesh, names: Array, f: Callable) -> ArrayMesh:
	if src == null or src.get_surface_count() == 0:
		return src
	var key := [src, names[0]]
	if _cache.has(key):
		return _cache[key]
	_cache[key] = src
	if src.get_blend_shape_count() > 0:
		return src
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for s in names:
		out.add_blend_shape(s)
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		# each side's centre (the eyes are two balls)
		var cl := Vector3.ZERO
		var cr := Vector3.ZERO
		var nl := 0
		var nr2 := 0
		for p in v:
			if p.x < 0.0:
				cl += p
				nl += 1
			else:
				cr += p
				nr2 += 1
		cl /= maxf(1, nl)
		cr /= maxf(1, nr2)
		var bl: Array = []
		for k in names.size():
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			var pv := PackedVector3Array()
			pv.resize(v.size())
			for i in v.size():
				pv[i] = f.call(k, v[i], cl if v[i].x < 0.0 else cr)
			b[Mesh.ARRAY_VERTEX] = pv
			b[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
			if arr[Mesh.ARRAY_TANGENT] != null:
				b[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
			bl.append(b)
		for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arr[c] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, bl, {}, src.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	if out.get_surface_count() != src.get_surface_count():
		return src
	_cache[key] = out
	return out

static var _mouth_mat: ShaderMaterial
static func mouth_mat() -> ShaderMaterial:
	if _mouth_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;
uniform float open = 0.0;
uniform float wide = 0.0;
uniform float round_ = 0.0;
uniform float band = 0.0;
void fragment() {
	// the gap between the lips: on the mouth line (rest UV v = 0), as wide as the mouth, as tall as the jaw is open
	float hw = 0.78 + wide * 0.22 - round_ * 0.3;
	float u = UV.x / hw;
	float h = (0.07 + open * 0.3) * sqrt(max(1.0 - u * u, 0.0));
	float inside = step(abs(UV.y + 0.03), h) * step(0.08, open);
	if (inside < 0.5) { discard; }
	// teeth along the top, the dark of the mouth below them, a tongue at the bottom
	// the teeth are a band of fixed depth under the upper lip, across the front only (the corners are cheek, dark);
	// the tongue lies low in the middle
	float t = (UV.y + 0.03 + h) / max(2.0 * h, 1e-4);
	float front = 1.0 - smoothstep(0.45, 0.7, abs(u));
	// (build 33) a band at a set height under the lip line, straight across, not the upper half of each column (which
	// on the men's heads, with the upper lip hiding the corners, showed as one fang in the middle)
	float teeth = mix(smoothstep(0.5, 0.56, t), smoothstep(-0.075, -0.06, UV.y), band) * front * smoothstep(0.12, 0.25, open);
	vec3 col = mix(vec3(0.2, 0.045, 0.045), vec3(0.3, 0.08, 0.07), front);
	col = mix(col, vec3(0.5, 0.16, 0.15), smoothstep(0.34, 0.18, t) * front * 0.9);
	col = mix(col, vec3(0.82, 0.78, 0.7) * (0.75 + 0.25 * front), teeth);
	ALBEDO = col;
	EMISSION = col * 0.35;     // (the shade of the face round it is enough; it isn't a hole into the dark)
	ROUGHNESS = 0.6;
}"""
		_mouth_mat = ShaderMaterial.new()
		_mouth_mat.shader = sh
		_mouth_mat.render_priority = 2
	return _mouth_mat

# ---------------------------------------------------------------- the voice, as it plays
static var _an: AudioEffectSpectrumAnalyzerInstance
static var _an_frame := -1
static var _lv := Vector3.ZERO

static func voice_bus() -> String:
	if AudioServer.get_bus_index("Voice") < 0:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "Voice")
		AudioServer.set_bus_send(b, "Master")
		var fx := AudioEffectSpectrumAnalyzer.new()
		fx.buffer_length = 0.1
		fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
		AudioServer.add_bus_effect(b, fx)
	return "Voice"

# (open, wide, round) for the voice playing now, 0..1 each
static var force := Vector3(-1, -1, -1)     # (tests: the mouth held at these, as if speaking)
static func levels() -> Vector3:
	if force.x >= 0.0:
		return force
	var f := Engine.get_process_frames()
	if f == _an_frame:
		return _lv
	_an_frame = f
	if _an == null:
		var b := AudioServer.get_bus_index(voice_bus())
		_an = AudioServer.get_bus_effect_instance(b, 0) as AudioEffectSpectrumAnalyzerInstance
	if _an == null:
		return Vector3.ZERO
	var lo := _an.get_magnitude_for_frequency_range(120, 700).length()
	var mid := _an.get_magnitude_for_frequency_range(700, 2200).length()
	var hi := _an.get_magnitude_for_frequency_range(2600, 7500).length()
	var tot := lo + mid + hi
	var db := linear_to_db(maxf(tot, 1e-6))
	var op := clampf((db + 46.0) / 30.0, 0.0, 1.0)
	var wd := clampf(hi / maxf(tot, 1e-6) * 3.2 - 0.15, 0.0, 1.0) * clampf(op * 3.0, 0.0, 1.0)
	var rd := clampf(lo / maxf(mid + hi, 1e-6) * 0.5 - 0.6, 0.0, 1.0) * clampf(op * 3.0, 0.0, 1.0)
	_lv = Vector3(op, wd, rd)
	return _lv

# (build 79: "mouth movement") the lips read the voice as it plays, but most lines have no recording: the phone's own
# voice reads them (which never passes through the game's sound, so nothing was heard to move the lips), or, with
# that off, they're only shown. Their mouths stayed shut. Now a line with no recording moves the speaker's mouth to
# its words, letter by letter at a speaking pace: open on the vowels, wide on e and i, round on o, u and w, shut on
# m, b and p and between words.
static var _said := {}      # the speaker's instance id -> [text, start ms, seconds]
static func say_text(spk: Node, text: String, secs := -1.0) -> void:
	if spk == null or not is_instance_valid(spk):
		return
	var t := text.strip_edges()
	if t.is_empty():
		return
	_said[spk.get_instance_id()] = [t, Time.get_ticks_msec(), secs if secs > 0.0 else maxf(0.6, t.length() / 13.0)]

static func stop_text(spk: Node = null) -> void:
	if spk == null:
		_said.clear()
	elif is_instance_valid(spk):
		_said.erase(spk.get_instance_id())

# (open, wide, round) for the words being said by spk now, or null when nothing is
static func text_levels(spk: Node):
	if spk == null:
		return null
	var e = _said.get(spk.get_instance_id())
	if e == null:
		return null
	var text: String = e[0]
	var el := (Time.get_ticks_msec() - int(e[1])) / 1000.0
	if el > float(e[2]):
		_said.erase(spk.get_instance_id())
		return null
	var i := clampi(int(el / float(e[2]) * text.length()), 0, text.length() - 1)
	var ch := text[i].to_lower()
	var jig := 0.85 + 0.15 * sin(el * 23.0 + float(i))
	if ch in "aeiouy":
		var op := (0.72 if ch in "ao" else 0.55) * jig
		return Vector3(op, 0.6 if ch in "ei" else (0.35 if ch == "y" else 0.0), 0.65 if ch in "ou" else 0.0)
	if ch in "mbp":
		return Vector3.ZERO
	if ch == "w":
		return Vector3(0.22, 0.0, 0.7)
	if ch in "fv":
		return Vector3(0.12, 0.3, 0.0)
	if ch in "szcjtdlnrkgqhx":
		return Vector3(0.28 * jig, 0.25, 0.0)
	return Vector3.ZERO

# ---------------------------------------------------------------- one person's face
var who: Node3D          # the NPC
var skel: Skeleton3D
var head: MeshInstance3D
var mouth: MeshInstance3D
var eyes: MeshInstance3D
var brows: MeshInstance3D
var look: HeadLook
var mood := 0.0          # -1 cross .. 1 open and friendly: where the brows rest
var raise_t := 0.0       # brows up for a moment (a question)
var _blink := 2.0
var _bl := 0.0
var w_jaw := 0.0
var w_wide := 0.0
var w_rnd := 0.0
var _mmat: ShaderMaterial

var beards: Array = []
static var _geo_of := {}      # the head (with its shapes) -> where its nose, mouth and chin are

# a beard with a "jaw" shape: what hangs below the mouth line turns down about the same hinge as the chin
static func beard_mesh(src: ArrayMesh, g: Geo) -> ArrayMesh:
	var key := [src, "beard"]
	if _cache.has(key):
		return _cache[key]
	_cache[key] = src
	if src.get_blend_shape_count() > 0:
		return src
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	out.add_blend_shape("jaw")
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pv := PackedVector3Array()
		pv.resize(v.size())
		var piv := Vector3(0, g.mouth_y + 0.012, g.mouth_z - 0.075)
		for i in v.size():
			var p := v[i]
			var w := smoothstep(g.mouth_y + 0.004, g.mouth_y - 0.02, p.y) * smoothstep(0.1, 0.055, absf(p.x))
			pv[i] = piv + (p - piv).rotated(Vector3.RIGHT, 0.2 * w) if w > 0.0 else p
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = pv
		b[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_TANGENT] != null:
			b[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arr[c] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [b], {}, src.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	_cache[key] = out
	return out

static func attach(root: Node3D, npc: Node3D) -> Face:
	var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return null
	var f := Face.new()
	f.name = "Face"
	f.who = npc
	f.skel = sk
	for mi in sk.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		var nm := String(m.name)
		if nm.to_lower().begins_with("superhero") and m.mesh is ArrayMesh:
			var hm: Array = head_meshes(m.mesh)
			if hm[1] != null:
				m.mesh = hm[0]
				f.head = m
				var mo := MeshInstance3D.new()
				mo.name = "Mouth"
				mo.mesh = hm[1]
				mo.skin = m.skin
				mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mo.visible = false
				sk.add_child(mo)
				mo.skeleton = NodePath("..")
				f._mmat = mouth_mat().duplicate()
				f._mmat.set_shader_parameter("band", float(mo.mesh.get_meta("band", 0.0)) if mo.mesh else 0.0)
				mo.material_override = f._mmat
				f.mouth = mo
		elif m.has_meta("facial") and m.mesh is ArrayMesh:
			f.beards.append(m)
		elif nm == "Eyes" and m.mesh is ArrayMesh:
			m.mesh = eyes_mesh(m.mesh)
			f.eyes = m
		elif nm == "Eyebrows" and m.mesh is ArrayMesh:
			m.mesh = brows_mesh(m.mesh)
			f.brows = m
	# the beard: the part below the mouth swings down with the chin
	if f.head:
		var g2 = _geo_of.get(f.head.mesh)
		for b in f.beards:
			if g2 != null:
				b.mesh = beard_mesh(b.mesh, g2)
	f.look = HeadLook.new()
	f.look.name = "HeadLook"
	sk.add_child(f.look)
	f.look.setup(sk)
	root.add_child(f)
	return f

func _bs(mi: MeshInstance3D, shape: String, w: float) -> void:
	if mi == null:
		return
	var i := mi.find_blend_shape_by_name(shape)
	# (build 33) only when it changes: a face at rest, set the same every frame, still cost a blend pass a frame
	if i >= 0 and absf(mi.get_blend_shape_value(i) - w) > 0.004:
		mi.set_blend_shape_value(i, w)

func speaking() -> bool:
	var m = Game.main
	if m != null and m.get("chatter") != null and m.chatter.voicing(who):
		return true
	return m != null and m.speaker == who and m.voice_player != null and m.voice_player.playing

var _m_last := Vector3(-1, -1, -1)
func _process(d: float) -> void:
	if who == null or not is_instance_valid(who):
		return
	# only up close: a face across the street isn't worth the work
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_squared_to(who.global_position) < 18.0 * 18.0
	if look:
		look.on = near
	if not near:
		return
	# the mouth: to the voice while they're speaking, shut when they're not
	var tgt := Vector3.ZERO
	if speaking() or force.x >= 0.0:
		tgt = levels()
	else:
		var tl = text_levels(who)
		if tl != null:
			tgt = tl
	var k_open := 1.0 - exp(-(28.0 if tgt.x > w_jaw else 14.0) * d)
	w_jaw = lerpf(w_jaw, tgt.x, k_open)
	w_wide = lerpf(w_wide, tgt.y, 1.0 - exp(-12.0 * d))
	w_rnd = lerpf(w_rnd, tgt.z, 1.0 - exp(-12.0 * d))
	_bs(head, "jaw", w_jaw * 0.85)
	_bs(head, "wide", w_wide * 0.8)
	_bs(head, "round", w_rnd * 0.8)
	_bs(mouth, "jaw", w_jaw * 0.85)
	for b in beards:
		_bs(b, "jaw", w_jaw * 0.85)
	_bs(mouth, "wide", w_wide * 0.8)
	_bs(mouth, "round", w_rnd * 0.8)
	if _mmat and (absf(w_jaw - _m_last.x) > 0.004 or absf(w_wide - _m_last.y) > 0.004 or absf(w_rnd - _m_last.z) > 0.004):
		_m_last = Vector3(w_jaw, w_wide, w_rnd)
		_mmat.set_shader_parameter("open", w_jaw)
		_mmat.set_shader_parameter("wide", w_wide)
		_mmat.set_shader_parameter("round_", w_rnd)
	# (and the mouth's own shell hidden while it's shut: nothing of it shows then)
	if mouth:
		mouth.visible = w_jaw > 0.06
	# blinking: every few seconds, now and then twice
	_blink -= d
	if _blink <= 0.0:
		_bl = 0.14
		_blink = randf_range(1.8, 5.5) if randf() > 0.15 else 0.28
	if _bl > 0.0:
		_bl -= d
	var bw := sin(clampf(1.0 - _bl / 0.14, 0.0, 1.0) * PI) if _bl > 0.0 else 0.0
	_bs(eyes, "blink", bw)
	# brows: up for a question or a surprise, knit when they're cross
	raise_t = maxf(0.0, raise_t - d)
	_bs(brows, "raise", clampf(raise_t * 1.5, 0.0, 1.0) * 0.9 + maxf(0.0, mood) * 0.15)
	_bs(brows, "frown", clampf(-mood, 0.0, 1.0) * 0.85)

# ---------------------------------------------------------------- the head turned toward something
class HeadLook extends SkeletonModifier3D:
	var neck := -1
	var hd := -1
	var fwd_n := Vector3.FORWARD      # the way the face looks, in each bone's own space (from the rest pose)
	var fwd_h := Vector3.FORWARD
	var target := Vector3.ZERO
	var has_target := false
	var w := 0.0
	var on := true
	const YAW := 1.15
	const PITCH := 0.5

	func setup(sk: Skeleton3D) -> void:
		neck = sk.find_bone("neck_01")
		hd = sk.find_bone("Head")
		if hd < 0:
			return
		# the body faces +Z in its rest pose
		var face := Vector3(0, 0, 1)
		if neck >= 0:
			fwd_n = (sk.get_bone_global_rest(neck).basis.inverse() * face).normalized()
		fwd_h = (sk.get_bone_global_rest(hd).basis.inverse() * face).normalized()

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or hd < 0:
			return
		w = move_toward(w, 1.0 if (has_target and on) else 0.0, delta * 2.5)
		if w <= 0.001:
			return
		var t := sk.global_transform.affine_inverse() * target
		_turn(sk, neck, fwd_n, t, 0.4)
		_turn(sk, hd, fwd_h, t, 0.75)

	# turn a bone a share of the way toward the target, within what a neck allows
	func _turn(sk: Skeleton3D, b: int, fwd_b: Vector3, t: Vector3, share: float) -> void:
		if b < 0:
			return
		var g := sk.get_bone_global_pose(b)
		var cur := (g.basis * fwd_b).normalized()
		var want := (t - (g.origin + Vector3.UP * 0.08)).normalized()
		# limits, in the body's frame (yaw about up, then pitch)
		var cy := atan2(cur.x, cur.z)
		var wy := atan2(want.x, want.z)
		var dy := clampf(wrapf(wy - cy, -PI, PI), -YAW, YAW)
		var cp := asin(clampf(cur.y, -1, 1))
		var wp := asin(clampf(want.y, -1, 1))
		var dp := clampf(wp - cp, -PITCH, PITCH)
		var q := Quaternion(Vector3.UP, dy * share * w)
		var side := Vector3.UP.cross(cur).normalized()
		if side.length() > 0.5:
			q = q * Quaternion(side, -dp * share * w)
		var nb := Basis(q) * g.basis
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		sk.set_bone_pose_rotation(b, (pg.basis.inverse() * nb).get_rotation_quaternion())
