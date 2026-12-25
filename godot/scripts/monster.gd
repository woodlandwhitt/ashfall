class_name Monster
# Build 111: the husks, the Glow Brute and Mother Rust as bodies. They were townsfolk painted green, and stacks of boxes.
# Sculpted and painted by tools/people/mkmonsters.py (MakeHuman's anatomical body, CC0), on the same skeleton as everyone
# else, so they walk, claw, flinch and fall with the same animations.
const DIR := "res://chars/monsters/"
const KINDS := {
	"ghoul": ["husk", "Male_Peasant", 1.0],
	"glowhusk": ["husk", "Male_Peasant", 1.03],
	"brute": ["brute", "Male_Peasant", 1.72],
	"rustqueen": ["rustqueen", "Female_Peasant", 1.24],
}
static var _mesh := {}
static var _mats := {}
static var _skins := {}

static func has(type: String) -> bool:
	return KINDS.has(type)

static func mesh(n: String) -> ArrayMesh:
	if not _mesh.has(n):
		var f := FileAccess.open(DIR + n + ".hd", FileAccess.READ)
		var size := f.get_32()
		var d: Dictionary = bytes_to_var(f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_ZSTD))
		var m := ArrayMesh.new()
		m.set("_surfaces", d.s)
		m.set_meta("n", d.n)
		_mesh[n] = m
	return _mesh[n]

static func _mat(key: String, make: Callable) -> Material:
	if not _mats.has(key):
		_mats[key] = make.call()
	return _mats[key]

static func _skin_mat(n: String, look: int, glows: bool) -> Material:
	return _mat("%s%d%s" % [n, look, glows], func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/monster.gdshader")
		m.set_shader_parameter("alb", load(DIR + n + "_a.webp"))
		m.set_shader_parameter("nrm", load(DIR + n + "_n.webp"))
		m.set_shader_parameter("msk", load(DIR + n + "_m.webp"))
		m.set_shader_parameter("tint", [Vector3(1, 1, 1), Vector3(0.82, 0.74, 0.7), Vector3(1.12, 1.0, 0.86), Vector3(0.7, 0.72, 0.72)][look])
		if n == "brute":
			m.set_shader_parameter("glow", 4.5)
			m.set_shader_parameter("pulse", 0.28)
		elif glows:
			m.set_shader_parameter("tint", Vector3(0.78, 0.92, 0.7))
			m.set_shader_parameter("glow", 5.0)
			m.set_shader_parameter("pulse", 0.2)
		return m)

static func _wear(n: String, tag: String, look: int) -> Material:
	return _mat("%s_%s%d" % [n, tag, look], func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "%s_%s.webp" % [n, {"cloth": "c", "plate": "p", "skirt": "s"}[tag]])
		m.albedo_color = [Color(1, 1, 1), Color(0.75, 0.85, 1.1), Color(1.25, 1.0, 0.75), Color(0.8, 0.95, 0.75)][look] if n == "husk" else (Color(1.0, 1.0, 1.0) if n == "brute" else Color(1.7, 1.6, 1.5))
		m.roughness = 0.93
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if tag == "plate":
			m.metallic = 0.55
			m.roughness = 0.58
		elif n != "rustqueen" or tag == "skirt":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
		return m)

static func _eye_mat(kind: String) -> Material:
	return _mat("eye_" + kind, func():
		# (the teeth have no alpha in their colour, so only the eyes shine)
		var s := Shader.new()
		s.code = """shader_type spatial;
uniform vec3 shine = vec3(0.0);
uniform vec3 eye = vec3(1.0);
void fragment(){ ALBEDO = COLOR.rgb * mix(vec3(1.0), eye, COLOR.a); ROUGHNESS = mix(0.55, 0.12, COLOR.a); EMISSION = shine * COLOR.a; }"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.set_shader_parameter("shine", {"ghoul": Vector3(0.1, 0.09, 0.05), "glowhusk": Vector3(0.7, 1.9, 0.5), "brute": Vector3(1.5, 3.2, 0.9), "rustqueen": Vector3.ZERO}[kind])
		m.set_shader_parameter("eye", Vector3(0.55, 0.42, 0.34) if kind == "rustqueen" else Vector3.ONE)
		return m)

static func make(type: String, seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var K: Array = KINDS[type]
	var n: String = K[0]
	var T := Humanoid._template("res://chars/%s.gltf" % K[1])
	var root := (T.bare as Node3D).duplicate(Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Node3D
	var skel := root.find_child("Skeleton3D", true, false) as Skeleton3D
	if not _skins.has(K[1]):
		_skins[K[1]] = skel.create_skin_from_rest_transforms()
	var me := mesh(n)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = me
	mi.skin = _skins[K[1]]
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	var look := rng.randi() % 4 if n == "husk" else 0
	var tags: Array = me.get_meta("n")
	for i in tags.size():
		var t: String = tags[i]
		mi.set_surface_override_material(i, _skin_mat(n, look, type == "glowhusk") if t == "skin" else (_eye_mat(type) if t == "bits" else _wear(n, t, rng.randi() % 4 if n == "husk" else 0)))
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", Humanoid.anim_library())
	ap.playback_default_blend_time = 0.25
	if type in ["glowhusk", "brute"]:
		# they glow from the inside
		var gl := OmniLight3D.new()
		gl.name = "Glow"
		gl.light_color = Color(0.5, 1.0, 0.4)
		gl.light_energy = 0.32 if type == "glowhusk" else 0.55
		gl.omni_range = 4.0 if type == "glowhusk" else 3.6
		gl.position = Vector3(0, 1.25, 0.6)
		root.add_child(gl)
	match type:
		"brute": _abbott(root)
		"rustqueen": _mother(root)
	var k: float = K[2]
	if n == "husk":
		# no two starved alike
		k *= rng.randf_range(0.93, 1.05)
		root.scale = Vector3(k * rng.randf_range(0.94, 1.08), k, k * rng.randf_range(0.94, 1.08))
	else:
		root.scale = Vector3.ONE * k
	return root

# (its fire goes out as it falls)
static func died(model: Node3D) -> void:
	var gl := model.get_node_or_null("Glow") as OmniLight3D
	if gl == null:
		return
	var b := model.find_child("Body", true, false) as MeshInstance3D
	var m := (b.get_surface_override_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	b.set_surface_override_material(0, m)
	var tw := model.create_tween()
	tw.tween_property(gl, "light_energy", 0.0, 2.2)
	tw.parallel().tween_method(func(v: float): m.set_shader_parameter("dark", v), 0.0, 0.86, 2.6)
	tw.tween_callback(gl.queue_free)

static func _metal(col: Color, rough := 0.6) -> StandardMaterial3D:
	return _mat("metal_%s_%.2f" % [col.to_html(), rough], func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "rustqueen_p.webp")
		m.albedo_color = col
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(2.1, 2.1, 2.1)
		m.metallic = 0.5
		m.roughness = rough
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m) as StandardMaterial3D

static func _dome(r: float, h: float, seg := 20, rings := 7) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.is_hemisphere = true
	s.radial_segments = seg
	s.rings = rings
	return s

# Chief Engineer Abbott: his hard hat, grown into the skull, its lamp still on; the pipe wrench on what's left of his belt
static func _abbott(root: Node3D) -> void:
	var skel := root.find_child("Skeleton3D", true, false) as Skeleton3D
	var hb := skel.get_bone_global_rest(skel.find_bone("Head")).origin
	var hp := Humanoid._on_bone(root, "Head", hb + Vector3(0.0, 0.118, 0.012), Basis.from_euler(Vector3(-0.16, 0.12, 0.1)))
	if hp:
		var shell := _mat("abbott_hat", func():
			var m := StandardMaterial3D.new()
			m.albedo_texture = load(DIR + "brute_c.webp")
			m.albedo_color = Color(2.6, 2.9, 1.6)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(1.3, 1.3, 1.3)
			m.roughness = 0.5
			return m)
		Humanoid._piece(hp, _dome(1.0, 1.0), shell, Vector3.ZERO, Vector3.ZERO, Vector3(0.118, 0.118, 0.142))
		Humanoid._piece(hp, Humanoid._cyl(0.122, 0.134, 0.012, 22), shell, Vector3(0, 0.002, 0.012), Vector3(0.05, 0, 0), Vector3(1.0, 1.0, 1.24))
		for x in [-0.035, 0.0, 0.035]:
			Humanoid._piece(hp, _dome(1.0, 1.0, 12, 5), shell, Vector3(x, 0.004, 0), Vector3.ZERO, Vector3(0.011, 0.124 - absf(x) * 0.18, 0.143 - absf(x) * 0.2))
		var dark := Humanoid._flat(Color(0.07, 0.065, 0.06), 0.6, 0.4)
		Humanoid._piece(hp, Humanoid._cyl(0.027, 0.024, 0.035, 14), dark, Vector3(0, 0.058, 0.132), Vector3(PI / 2.0 - 0.15, 0, 0))
		var lamp := _mat("abbott_lamp", func():
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(1.0, 0.95, 0.75)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.92, 0.7)
			m.emission_energy_multiplier = 5.0
			return m)
		Humanoid._piece(hp, Humanoid._cyl(0.02, 0.02, 0.004, 14), lamp, Vector3(0, 0.061, 0.151), Vector3(PI / 2.0 - 0.15, 0, 0))

# Mother Rust: the crown she had made out of rebar and saw blades, her grey hair under it, and her keys
static func _mother(root: Node3D) -> void:
	var skel := root.find_child("Skeleton3D", true, false) as Skeleton3D
	var hb := skel.get_bone_global_rest(skel.find_bone("Head")).origin
	root.set_meta("fem", true)
	Humanoid.add_hair(root, "Hair_Long", Color(0.42, 0.4, 0.38))
	var hp := Humanoid._on_bone(root, "Head", hb + Vector3(0.0, 0.15, 0.006), Basis.from_euler(Vector3(-0.12, 0, 0)))
	if hp:
		var iron := _metal(Color(1.15, 1.05, 1.0), 0.5)
		Humanoid._piece(hp, Humanoid._cyl(0.092, 0.087, 0.03, 20), iron, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.16))
		for i in 11:
			var a := TAU * i / 11.0
			var h := 0.115 if i % 2 == 0 else 0.075
			if i in [3, 8]:
				h *= 0.6
			Humanoid._piece(hp, Humanoid._cyl(0.0015, 0.0095, h, 5), iron, Vector3(sin(a) * 0.094, 0.01 + h * 0.5, cos(a) * 0.108), Vector3(0.16 * cos(a), a * 1.7, -0.16 * sin(a)))
		Humanoid._piece(hp, Humanoid._cyl(0.021, 0.021, 0.004, 12), iron, Vector3(0, 0.012, 0.108), Vector3(PI / 2.0, 0, 0))
	var pv := Humanoid._on_bone(root, "pelvis", Vector3(0.17, 1.0, 0.13))
	if pv:
		var ky := _metal(Color(1.4, 1.2, 0.9), 0.4)
		for i in 5:
			Humanoid._piece(pv, Humanoid._box(Vector3(0.007, 0.055 + 0.006 * (i % 3), 0.003)), ky, Vector3(-0.012 + i * 0.006, -0.03, 0.006 * (i % 2)), Vector3(0, i * 0.7, 0.16 * (i - 2)))
