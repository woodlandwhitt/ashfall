# People's heads (build 105: "I want hyper realism. Better npcs. Better mouth movements"). The old ones were a simple
# doll's head with a mouth painted on. These are made from MakeHuman's anatomical model (CC0; tools/people/mkheads.py):
# thirteen people, men and women of three ancestries, young and old, with real lids, lips, ears, teeth and a tongue, and
# fifteen shapes made of the face's own muscles, their scalps and necks fitted to the old ones so all the hair, hats and
# collars still fit. The skin is scripts/skin.gdshader over tex/face_*.png (tools/people/mkskin.py).
class_name HeadHD
extends RefCounted

const MEN := ["m0", "m1", "m3", "m4", "m5"]
const MEN_DARK := ["m2", "m6", "m4"]
const WOMEN := ["f0", "f1", "f3", "f5"]
const WOMEN_DARK := ["f2", "f4"]
const EYES := [Color(0.33, 0.2, 0.11), Color(0.36, 0.44, 0.5), Color(0.36, 0.38, 0.25), Color(0.44, 0.46, 0.47), Color(0.45, 0.31, 0.16), Color(0.22, 0.14, 0.09)]
# the old skin picture's colour at the neck, as light: a head's tone is this times the person's skin, as the hands' is
const NECK := {true: Vector3(0.380, 0.174, 0.079), false: Vector3(0.368, 0.161, 0.074)}
static var _sh: Shader
static var _lash: ShaderMaterial

static var _meshes := {}
static var _mx := Mutex.new()

static var off := false      # (a check on the older parts turns the new heads off)
static func has() -> bool:
	if off:
		return false
	return FileAccess.file_exists("res://chars/heads/m0.hd")

static func pick(female: bool, skin: Color, seed: int) -> String:
	var l := skin.srgb_to_linear().get_luminance()
	var L: Array = (WOMEN_DARK if l < 0.42 else WOMEN) if female else (MEN_DARK if l < 0.42 else MEN)
	return L[absi(seed) % L.size()]

static func mesh(id: String) -> ArrayMesh:
	_mx.lock()
	var m: ArrayMesh = _meshes.get(id)
	if m == null:
		m = _read(id)
		_meshes[id] = m
	_mx.unlock()
	return m

static func _read(id: String) -> ArrayMesh:
	var f := FileAccess.open("res://chars/heads/%s.hd" % id, FileAccess.READ)
	if f == null:
		return null
	var n := f.get_32()
	var d: Dictionary = bytes_to_var(f.get_buffer(f.get_length() - 4).decompress(n, FileAccess.COMPRESSION_ZSTD))
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for s in d.b:
		m.add_blend_shape(s)
	m.set("_surfaces", d.s)
	for k in ["cut", "old", "mouth"]:
		m.set_meta(k, d[k])
	m.set_meta("rest", true)
	return m

# all of them read ahead, off the game's own thread, while the world loads
static func warm() -> void:
	if has() and _meshes.is_empty():
		WorkerThreadPool.add_task(func():
			for id in MEN + MEN_DARK + WOMEN + WOMEN_DARK:
				mesh(id))

static func lash_mat() -> ShaderMaterial:
	if _lash == null:
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, depth_draw_never;
void fragment() {
	// hairs across the strip, tapering to their tips; few and faint along the lower lid
	bool low = UV.x > 3.5;
	float u = UV.x * 46.0;
	float n = fract(sin(floor(u) * 12.9898) * 43758.5453);
	float len = (low ? 0.4 : 0.75) + 0.25 * n;
	float wide = (low ? 0.4 : 0.8) * clamp(1.0 - UV.y / len, 0.0, 1.0);
	// (a hair is thinner than a pixel from anywhere but nose to nose: then it's how much of the pixel they shade, so
	// they darken the lid's edge softly and don't break up into black specks)
	float px = fwidth(u);
	float k = abs(fract(u + UV.y * 0.6) - 0.5) * 2.0;
	float one = smoothstep(wide + px, wide - px, k) * step(0.01, wide);
	ALPHA = mix(one, clamp(wide * 1.5, 0.0, 1.0), smoothstep(0.35, 1.0, px)) * (low ? 0.5 : 0.95);
	ALBEDO = vec3(0.012, 0.01, 0.009);
	ROUGHNESS = 0.8;
}"""
		_lash = ShaderMaterial.new()
		_lash.shader = s
	return _lash

static func material(female: bool, skin: Color, ghoul: bool, old: float) -> ShaderMaterial:
	if _sh == null:
		_sh = preload("res://scripts/skin.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("t_m", load("res://tex/face_m.png"))
	m.set_shader_parameter("t_n", load("res://tex/face_n.png"))
	var s := skin.srgb_to_linear()
	var n: Vector3 = NECK[female]
	m.set_shader_parameter("tone", Vector3(s.r * n.x, s.g * n.y, s.b * n.z))
	m.set_shader_parameter("age", clampf(old, 0.05, 1.0))
	m.set_shader_parameter("rot", 1.0 if ghoul else 0.0)
	m.set_shader_parameter("lipc", 0.75 if female else 0.35)
	return m

# put a head on a person: the mesh on their skeleton, its own skin (each person's eyes look where they look)
static func put(skel: Skeleton3D, like: MeshInstance3D, id: String, female: bool, skin: Color, ghoul := false) -> MeshInstance3D:
	var am := mesh(id)
	var mi := MeshInstance3D.new()
	mi.name = "HeadHD"
	# (a shut mouth is flat: the levels of detail take the teeth and tongue first, and then it opens on nothing)
	mi.lod_bias = 4.0
	mi.mesh = am
	mi.skin = like.skin
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.set_surface_override_material(0, material(female, skin, ghoul, float(am.get_meta("old", 0.2))))
	mi.set_surface_override_material(1, lash_mat())
	mi.set_meta("head", id)
	return mi

# this person's own face: brows and beard the colour of their hair, their eyes, how lately they shaved
# the hands, and the skin below the collar, of the old mesh: its own picture (nails, knuckles) under the same light
static var _bodies := {}
static func body_mat(female: bool, skin: Color, inset := 0.0) -> ShaderMaterial:
	var key := [female, skin, inset]
	if not _bodies.has(key):
		var m := material(female, skin, false, 0.2)
		m.set_shader_parameter("t_body", load("res://chars/T_Regular_%s_Dark_BaseColor.png" % ("Female" if female else "Male")))
		m.set_shader_parameter("t_bn", load("res://chars/T_Regular_%s_Normal.png" % ("Female" if female else "Male")))
		var s := skin.srgb_to_linear()
		m.set_shader_parameter("body", Vector3(s.r, s.g, s.b))
		m.set_shader_parameter("inset", inset)
		_bodies[key] = m
	return _bodies[key]

# (build 107) spectacles, made to measure: round wire rims before this face's own eyes, a bridge that sits on its nose,
# arms back over its ears. One mesh for each head
static var _specs := {}
static func spectacles(root: Node3D, head: MeshInstance3D, horn: bool) -> void:
	var skel := head.get_parent() as Skeleton3D
	var bi := skel.find_bone("Head")
	var id := String(head.get_meta("head", ""))
	if bi < 0 or id == "":
		return
	if not _specs.has([id, horn]):
		_specs[[id, horn]] = _make_specs(mesh(id), 0.0021 if horn else 0.0011)
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Head"
	ba.name = "Specs"
	skel.add_child(ba)
	var m := MeshInstance3D.new()
	m.name = "Spectacles"
	m.mesh = _specs[[id, horn]]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 45.0
	m.transform = skel.get_bone_global_rest(bi).affine_inverse()
	m.set_surface_override_material(0, Humanoid._flat(Color(0.1, 0.055, 0.03), 0.3) if horn else Humanoid._flat(Color(0.62, 0.5, 0.28), 0.3, 0.9))
	ba.add_child(m)

static func _make_specs(am: ArrayMesh, w: float) -> ArrayMesh:
	var A := am.surface_get_arrays(0)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var C: PackedColorArray = A[Mesh.ARRAY_COLOR]
	# where the eyes are, how far out the face comes at each of the places the frame passes, and how wide it is at the ears
	var mn := Vector3.INF
	var mx := -Vector3.INF
	for i in V.size():
		if C[i].r > 0.56 and V[i].x > 0.0:
			mn = mn.min(V[i])
			mx = mx.max(V[i])
	var eye := (mn + mx) * 0.5
	var r := 0.0215
	var nose := -1.0
	var brow := -1.0
	var side := 0.0
	var ear := Vector3(0, 0, 0)
	for i in V.size():
		if C[i].r > 0.1:
			continue
		var p := V[i]
		if absf(p.x) < 0.006 and absf(p.y - eye.y - 0.002) < 0.006:
			nose = maxf(nose, p.z)
		var d := Vector2(absf(p.x) - eye.x, p.y - eye.y).length()
		if absf(d - r) < 0.005:
			brow = maxf(brow, p.z)
		if absf(p.y - eye.y) < 0.012 and p.z < eye.z - 0.03 and p.z > eye.z - 0.07:
			side = maxf(side, absf(p.x))
		if p.y > eye.y - 0.01 and p.y < eye.y + 0.02 and absf(p.x) > ear.x and p.z < eye.z - 0.07:
			ear = Vector3(absf(p.x), p.y, p.z)
	# the rims lie in one plane, a finger's breadth before the eyes, touching nothing but the nose
	var z := maxf(brow, eye.z + 0.016) + 0.002
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := eye.x + r + 0.006
	for s: float in [-1.0, 1.0]:
		var c := Vector3(eye.x * s, eye.y - 0.003, z)
		var ring := PackedVector3Array()
		for k in 29:
			var a := TAU * k / 28.0
			ring.append(c + Vector3(cos(a) * r, sin(a) * r * 0.94, -absf(cos(a) * r) * 0.0 - (0.003 if s * cos(a) > 0.0 else 0.0) * absf(cos(a))))
		_wire(st, ring, w)
		# the hinge, and the arm back over the ear and down behind it
		var h := Vector3(s * hx, eye.y + 0.004, z - 0.006)
		_wire(st, PackedVector3Array([c + Vector3(s * r * 0.98, 0.004, -0.003), h, Vector3(s * maxf(side + 0.002, hx), h.y + 0.001, lerpf(z, ear.z, 0.55)),
			Vector3(s * (ear.x * 0.93), h.y + 0.002, ear.z + 0.012), Vector3(s * (ear.x * 0.9), h.y - 0.008, ear.z - 0.004), Vector3(s * (ear.x * 0.88), h.y - 0.026, ear.z - 0.008)]), w * 0.9)
		# the pad on the side of the nose
		_wire(st, PackedVector3Array([c + Vector3(-s * r * 0.93, -0.004, 0.0), Vector3(s * 0.0095, eye.y - 0.007, z - 0.005), Vector3(s * 0.0105, eye.y - 0.013, z - 0.006)]), w * 0.8)
	var br := PackedVector3Array()
	for k in 9:
		var t := k / 8.0 * 2.0 - 1.0
		br.append(Vector3(t * (eye.x - r), eye.y + 0.001 + (1.0 - t * t) * 0.005, lerpf(z, maxf(z, nose + w + 0.0006), 1.0 - t * t)))
	_wire(st, br, w)
	var m := st.commit()
	# the glass: next to nothing but the light it catches
	var gl := SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(eye.x * s, eye.y - 0.003, z)
		for k in 20:
			var a := TAU * k / 20.0
			var b := TAU * (k + 1) / 20.0
			for q: Vector2 in [Vector2.ZERO, Vector2(cos(b), sin(b)), Vector2(cos(a), sin(a))]:
				gl.set_normal(Vector3(q.x * 0.22, q.y * 0.22, 1.0).normalized())
				gl.add_vertex(c + Vector3(q.x * r, q.y * r * 0.94, (1.0 - q.length_squared()) * 0.002))
	gl.commit(m)
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.8, 0.88, 0.9, 0.05)
	gm.roughness = 0.16
	gm.metallic_specular = 0.12
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(1, gm)
	return m

# a bent wire: a six-sided tube along P
static func _wire(st: SurfaceTool, P: PackedVector3Array, w: float) -> void:
	var closed := P[0].distance_to(P[P.size() - 1]) < 0.0001
	var last: Array = []
	for i in P.size():
		var a := P[i - 1] if i > 0 else (P[P.size() - 2] if closed else P[0])
		var b := P[i + 1] if i < P.size() - 1 else (P[1] if closed else P[i])
		var t := (b - a).normalized()
		var u := t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT)
		if closed:
			u = Vector3.BACK
		u = (u - t * u.dot(t)).normalized()
		var v := t.cross(u)
		var row: Array = []
		for k in 6:
			var g := TAU * k / 6.0
			row.append(u * cos(g) + v * sin(g))
		if i > 0:
			for k in 6:
				var k2 := (k + 1) % 6
				for e in [[last, i - 1, k], [last, i - 1, k2], [row, i, k], [row, i, k], [last, i - 1, k2], [row, i, k2]]:
					st.set_normal(e[0][e[2]])
					st.add_vertex(P[e[1]] + e[0][e[2]] * w)
		last = row

static func style(mi: MeshInstance3D, rng: RandomNumberGenerator, hair: Color, bearded: bool) -> void:
	var m := mi.get_surface_override_material(0) as ShaderMaterial
	if m == null:
		return
	var id := String(mi.get_meta("head", "m0"))
	m.set_shader_parameter("hair", hair)
	var dark: bool = id in ["m2", "m6", "f2", "m3", "f3"]
	m.set_shader_parameter("iris", EYES[0 if rng.randf() < 0.6 else 5] if dark else EYES[rng.randi() % EYES.size()])
	var fem := id.begins_with("f")
	m.set_shader_parameter("stubble", 0.0 if fem else (0.9 if bearded else [0.12, 0.35, 0.6, 0.85][rng.randi() % 4]))
	m.set_shader_parameter("brow", rng.randf_range(0.65, 0.85) if fem else rng.randf_range(0.8, 1.0))
	m.set_shader_parameter("dirt", rng.randf_range(0.15, 0.6))
	m.set_shader_parameter("lipc", rng.randf_range(0.55, 1.0) if fem else rng.randf_range(0.2, 0.5))
	m.set_shader_parameter("pupil", rng.randf_range(0.34, 0.46))

# (build 107) a head with no face on it: brow to chin drawn out smooth as an egg, no eyes, no mouth. For 1923's Wardens
static var _blank := {}
static func faceless(head: MeshInstance3D) -> void:
	var id := String(head.get_meta("head", "m0"))
	if not _blank.has(id):
		var A := mesh(id).surface_get_arrays(0)
		var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
		var C: PackedColorArray = A[Mesh.ARRAY_COLOR]
		var mn := Vector3.INF
		var mx := -Vector3.INF
		for i in V.size():
			if C[i].r > 0.56 and V[i].x > 0.0:
				mn = mn.min(V[i])
				mx = mx.max(V[i])
		var eye := (mn + mx) * 0.5
		var c := Vector3(0, eye.y - 0.012, eye.z - 0.078)
		var R := Vector3(0.073, 0.118, 0.098)
		for i in V.size():
			if C[i].r > 0.06:
				V[i] = c
				continue
			var p := V[i] - c
			var f := smoothstep(-0.03, 0.035, p.z) * smoothstep(-0.135, -0.1, p.y) * (1.0 - smoothstep(0.075, 0.11, p.y))
			if f > 0.0:
				var u := (p / R).normalized()
				V[i] = V[i].lerp(c + u * R, f)
				N[i] = N[i].lerp((u / R).normalized(), f).normalized()
		A[Mesh.ARRAY_VERTEX] = V
		A[Mesh.ARRAY_NORMAL] = N
		A[Mesh.ARRAY_TANGENT] = null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.47, 0.46, 0.47)
		g.roughness = 0.42
		m.surface_set_material(0, g)
		_blank[id] = m
	var mi := MeshInstance3D.new()
	mi.name = "NoFace"
	mi.mesh = _blank[id]
	mi.skin = head.skin
	head.get_parent().add_child(mi)
	mi.skeleton = NodePath("..")
	head.visible = false
