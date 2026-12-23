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
