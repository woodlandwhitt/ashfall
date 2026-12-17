# build 40: the animals remastered ("Fix mobs, less stylized more animated, pull models and tweak them if you have
# to. Hounds don't look good at all.") The hounds, the dust stalkers and the wild ox were built from blobs in code
# (Beast) and walked by swinging their legs about; they are now Quaternius's animated animals (Ultimate Animated
# Animals, CC0: chars/fauna/), with their own skeletons and their own walk, gallop, bite, flinch and death, and a
# skin of our own over the flat colours they came in: fur laid along the body, a darker back and paler belly, mange
# where the hair's gone and the skin shows grey-pink, old scars, dirt up the legs, blood round a hound's mouth, and
# on the worst of them sores that glow. Each one is a little different (size, coat, how mangy).
class_name Fauna
extends RefCounted

# kind: [file, scale, coat, coat light, mange, glow sores]
const KINDS := {
	"hound": ["Wolf", 0.36, Color(0.22, 0.19, 0.15), Color(0.38, 0.33, 0.26), 0.55, 0.0],
	"stalker": ["Wolf", 0.5, Color(0.13, 0.12, 0.11), Color(0.27, 0.25, 0.21), 0.35, 0.6],
	"ox": ["Bull", 0.42, Color(0.15, 0.135, 0.12), Color(0.28, 0.25, 0.21), 0.45, 0.0],
	# (build 41: "make them animated as well as oxen") the tusker, the wild ox gone feral and mean: the same beast,
	# leaner, redder, scarred and mangy, with a little of the glow in its sores
	"tusker": ["Bull", 0.38, Color(0.2, 0.11, 0.07), Color(0.34, 0.2, 0.12), 0.75, 0.25],
	# (build 55: "boars as animated models") the boar: Quaternius's farm pig (LowPoly Animated Farm Animals, CC0),
	# gone wild: a coarse black-brown coat, a paler belly, mange, and tusks out of its jaw (see _tusks)
	"boar": ["Pig", 0.15, Color(0.13, 0.1, 0.08), Color(0.3, 0.24, 0.19), 0.4, 0.0],
	# (build 69: "the scuttler as an animated model if one turns up") the scuttler: WaySel's Mire Crawler (Moonlit Moat,
	# MIT), a rigged six-legged beetle with its own idle, walk, attack, hurt and death. It came from a swamp, green and
	# mossy with plants on its back; here its shell is dark dusty chitin and the growth on it dried to lichen (CHITIN)
	"scuttler": ["Crawler", 0.85, Color(0.17, 0.12, 0.085), Color(0.5, 0.45, 0.34), 0.0, 0.0],
}
# the crawler's clips under the names the creatures' code plays
const ALIAS := {"Crawler": [["Idle", "idle"], ["Walk", "walk"], ["Attack", "attack"], ["Death", "dead"], ["Idle_HitReact1", "hurt"], ["Idle_HitReact2", "hurt"]]}

# a beetle's shell over the model's own painting: its light and dark kept, its colour the wasteland's (a dark glossy
# brown-black, a little iridescent at a glancing angle, dust in the creases), and what grew on its back dried out
const CHITIN := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 shell : source_color = vec4(0.17, 0.12, 0.085, 1.0);
uniform vec4 lichen : source_color = vec4(0.5, 0.45, 0.34, 1.0);
uniform float seed = 0.0;
varying vec3 rp;
void vertex() {
	rp = COLOR.rgb;
}
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	float lum = dot(t, vec3(0.3, 0.59, 0.11));
	float green = clamp((t.g - max(t.r, t.b)) * 5.0, 0.0, 1.0);
	float back = smoothstep(0.6, 0.82, rp.y);
	float dry = green * back;
	vec3 c = shell.rgb * (0.45 + lum * 1.35);
	// dust settled in the dark creases and down the legs
	c = mix(c, vec3(0.42, 0.36, 0.28) * (0.6 + lum), smoothstep(0.3, 0.12, lum) * 0.35 + (1.0 - smoothstep(0.1, 0.3, rp.y)) * 0.3);
	c = mix(c, lichen.rgb * (0.65 + lum * 0.7), dry);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c += vec3(0.05, 0.08, 0.06) * fres * (1.0 - dry) * (0.6 + 0.4 * sin(seed + rp.x * 9.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.3, 0.9, dry);
	SPECULAR = mix(0.65, 0.2, dry);
	RIM = 0.2;
	RIM_TINT = 0.5;
}
"""
static var _scenes := {}
static var _meshes := {}
static var _mats := {}

static func has(kind: String) -> bool:
	return KINDS.has(kind) and not "--oldbeasts" in OS.get_cmdline_user_args()

# the shared skin: the model's flat colour as the coat, worked over in its rest-pose space (packed into the vertex
# colour when the mesh is first loaded, so the fur doesn't swim over the body as the legs move)
const SKIN := """
shader_type spatial;
render_mode cull_back;
#include "res://scripts/noise.gdshaderinc"
uniform vec4 coat : source_color = vec4(0.3, 0.25, 0.2, 1.0);
uniform vec4 belly : source_color = vec4(0.45, 0.4, 0.32, 1.0);
uniform float part = 0.0;         // 0 coat, 1 light coat, 2 nose/eyes, 3 horn, 4 hoof
uniform float mange = 0.5;
uniform float sores = 0.0;
uniform float seed = 0.0;
uniform float bloody = 0.0;
varying vec3 rp;
varying vec3 on;
void vertex() {
	rp = COLOR.rgb * 4.0 + vec3(seed);
	on = NORMAL;
}
void fragment() {
	vec3 p = rp;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec3 c = coat.rgb;
	float rough = 0.9;
	float spec = 0.25;
	vec3 em = vec3(0.0);
	if (part < 1.5) {
		vec3 base = part > 0.5 ? belly.rgb : coat.rgb;
		// fur laid along the body: long streaks front to back, broken
		float fur = gn(vec2(p.z * 3.0, p.y * 60.0 + p.x * 50.0) ) * 0.6 + gn(vec2(p.z * 9.0 + p.x * 3.0, p.y * 150.0)) * 0.4;
		fur = mix(fur, 0.5, smoothstep(0.004, 0.02, px));
		c = base * (0.72 + fur * 0.5);
		// the back darker, the belly and inner legs paler (rest pose: high is the back)
		float top = smoothstep(0.55, 0.85, COLOR.g);
		c *= mix(1.0, 0.72, top);
		c = mix(c, belly.rgb * 1.05, smoothstep(0.0, -0.8, on.y) * 0.5 * (1.0 - part));
		// patches of coat colour, so no two are alike
		float patch_ = gfbm(p.xz * 1.6 + p.y, gfx_oct(2));
		c *= 0.85 + patch_ * 0.3;
		// mange: the hair gone in patches, grey-pink skin, a little shiny
		float mg = smoothstep(1.0 - mange * 0.42, 1.06 - mange * 0.42, gfbm(p.xy * 2.3 + p.z * 1.7 + 9.0, gfx_oct(2)));
		c = mix(c, vec3(0.42, 0.31, 0.29) * (0.8 + fur * 0.2), mg);
		rough = mix(0.92, 0.55, mg);
		// old scars across it
		float sc = smoothstep(0.02, 0.0, abs(fract(p.x * 1.3 + p.z * 2.1 + gn(p.yz * 3.0) * 0.4) - 0.5) - 0.47) * step(0.75, gn(p.xz * 0.8 + 4.0));
		c = mix(c, vec3(0.5, 0.36, 0.33), sc * 0.7);
		// dirt up the legs (rest pose: low is the feet)
		float leg = 1.0 - smoothstep(0.08, 0.35, COLOR.g);
		c = mix(c, vec3(0.2, 0.15, 0.1), leg * 0.6);
		// blood round the mouth (rest pose: forward and high-ish is the muzzle)
		float mouth = smoothstep(0.95, 0.985, COLOR.b) * (1.0 - smoothstep(0.62, 0.72, COLOR.g));
		c = mix(c, vec3(0.25, 0.05, 0.035), mouth * bloody * 0.8 * step(0.45, gn(p.xy * 9.0)));
		// sores that glow
		float so = smoothstep(0.86, 0.9, gn(p.xz * 3.1 + p.y * 2.0 + 17.0)) * sores;
		em = vec3(0.35, 0.9, 0.2) * so * 0.8;
		c = mix(c, vec3(0.3, 0.5, 0.15), so);
	} else if (part < 2.5) {
		c = coat.rgb;
		rough = 0.25;
		spec = 0.6;
	} else if (part < 3.5) {
		float ring = gn(vec2(p.y * 30.0, p.x * 2.0));
		c = coat.rgb * (0.75 + ring * 0.4);
		rough = 0.6;
	} else {
		c = coat.rgb * 0.7;
		rough = 0.7;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = em;
	RIM = part < 1.5 ? 0.35 : 0.0;
	RIM_TINT = 0.6;
}
"""

static func _chitin() -> Shader:
	if not _mats.has("_ch"):
		var sh := Shader.new()
		sh.code = CHITIN
		_mats["_ch"] = sh
	return _mats["_ch"]

static func _shader() -> Shader:
	if not _mats.has("_sh"):
		var sh := Shader.new()
		sh.code = SKIN
		_mats["_sh"] = sh
	return _mats["_sh"]

static func _scene(file: String) -> PackedScene:
	if not _scenes.has(file):
		_scenes[file] = load("res://chars/fauna/" + file + ".glb")
		# its cycles loop
		var inst: Node = (_scenes[file] as PackedScene).instantiate()
		var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			for an in ap.get_animation_list():
				if an.begins_with("Idle") and not an.contains("HitReact") or an in ["Walk", "WalkSlow", "Gallop", "Eating"]:
					ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		inst.free()
	return _scenes[file]

# the mesh again with its rest-pose position in the vertex colour (0..1 over its bounds)
static func _rest_mesh(file: String, src: Mesh) -> Mesh:
	if _meshes.has(file):
		return _meshes[file]
	var out := ArrayMesh.new()
	var bb := src.get_aabb()
	# smooth shading: every corner that shares a point shares a normal (the models came faceted, every face flat),
	# so the body reads as a body, not a low-poly toy
	var acc := {}
	for i in src.get_surface_count():
		var a0: Array = src.surface_get_arrays(i)
		var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
		var n0: PackedVector3Array = a0[Mesh.ARRAY_NORMAL]
		for k in v0.size():
			var key := v0[k].snappedf(0.0005)
			acc[key] = acc.get(key, Vector3.ZERO) + n0[k]
	for i in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(i)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for k in vs.size():
			var sn: Vector3 = acc[vs[k].snappedf(0.0005)]
			if sn.length() > 0.001:
				ns[k] = sn.normalized()
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TANGENT] = null
		var cols := PackedColorArray()
		cols.resize(vs.size())
		for k in vs.size():
			var q: Vector3 = (vs[k] - bb.position) / bb.size
			cols[k] = Color(q.x, q.y, q.z, 1.0)
		arr[Mesh.ARRAY_COLOR] = cols
		var fmt: int = (src as ArrayMesh).surface_get_format(i) if src is ArrayMesh else 0
		var flags := 0
		if fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		var sm := src.surface_get_material(i)
		out.surface_set_name(i, sm.resource_name if sm else "")
	_meshes[file] = out
	return out

static func _part(name: String) -> float:
	var n := name.to_lower()
	if n.contains("light") or n == "material.001" or n == "material.003":
		return 1.0
	if n.contains("eye") or n.contains("nose") or n.contains("muzzle") or n == "material.006" or n == "material.002":
		return 2.0
	if n.contains("horn"):
		return 3.0
	if n.contains("hoof") or n.contains("hooves"):
		return 4.0
	return 0.0

static func make(kind: String, sd: int) -> Node3D:
	var k: Array = KINDS[kind]
	var file := String(k[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var root := Node3D.new()
	root.name = "Fauna"
	var inst: Node3D = _scene(file).instantiate()
	root.add_child(inst)
	var sc := float(k[1]) * rng.randf_range(0.9, 1.12)
	inst.scale = Vector3.ONE * sc
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var src: Mesh = m.mesh
		var mats: Array = []
		for i in src.get_surface_count():
			mats.append(src.surface_get_material(i))
		m.mesh = _rest_mesh(file + "/" + m.name, src)
		for i in m.mesh.get_surface_count():
			var pm := ShaderMaterial.new()
			if kind == "scuttler":
				pm.shader = _chitin()
				var om := mats[i] as BaseMaterial3D
				pm.set_shader_parameter("tex", om.albedo_texture if om else null)
				var tn := Color(rng.randf_range(0.85, 1.15), rng.randf_range(0.9, 1.1), rng.randf_range(0.85, 1.1))
				pm.set_shader_parameter("shell", Color(k[2].r * tn.r, k[2].g * tn.g, k[2].b * tn.b))
				pm.set_shader_parameter("lichen", k[3])
				pm.set_shader_parameter("seed", rng.randf() * 20.0)
				m.set_surface_override_material(i, pm)
				continue
			pm.shader = _shader()
			var orig := mats[i] as BaseMaterial3D
			var part := _part(m.mesh.surface_get_name(i))
			var coat: Color = k[2]
			var lite: Color = k[3]
			# each one a little different: lighter or darker, warmer or greyer
			var tint := Color(rng.randf_range(0.8, 1.2), rng.randf_range(0.85, 1.15), rng.randf_range(0.8, 1.15))
			coat = Color(coat.r * tint.r, coat.g * tint.g, coat.b * tint.b)
			lite = Color(lite.r * tint.r, lite.g * tint.g, lite.b * tint.b)
			if part >= 2.0 and orig:
				coat = orig.albedo_color
			pm.set_shader_parameter("coat", coat)
			pm.set_shader_parameter("belly", lite)
			pm.set_shader_parameter("part", part)
			pm.set_shader_parameter("mange", clampf(float(k[4]) + rng.randf_range(-0.25, 0.25), 0.0, 1.0))
			pm.set_shader_parameter("sores", float(k[5]) * rng.randf_range(0.5, 1.2) if float(k[5]) > 0.0 else 0.0)
			pm.set_shader_parameter("seed", rng.randf() * 20.0)
			pm.set_shader_parameter("bloody", 1.0 if kind != "ox" else 0.0)
			m.set_surface_override_material(i, pm)
	if kind == "boar":
		_tusks(inst, rng)
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ALIAS.has(file):
		var lib := ap.get_animation_library("")
		for pr in ALIAS[file]:
			if lib and not lib.has_animation(pr[0]) and lib.has_animation(pr[1]):
				var an: Animation = lib.get_animation(pr[1])
				if pr[0] in ["Idle", "Walk"]:
					an.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation(pr[0], an)
	if ap:
		root.set_meta("ap", ap)
		ap.play("Idle")
		ap.seek(rng.randf() * 2.0, true)
	return root

# (build 55) the boar's tusks and the bristles along its neck, on its head bone: two curved ivory hooks out of the
# lower jaw either side of the snout, and a crest of dark bristle
static func _tusks(inst: Node3D, rng: RandomNumberGenerator) -> void:
	var sk := inst.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return
	var s := sk[0] as Skeleton3D
	var hb := s.find_bone("Head")
	var hp := s.find_bone("Hips")
	if hb < 0 or hp < 0:
		return
	var head: Transform3D = s.get_bone_global_rest(hb)
	var hips: Transform3D = s.get_bone_global_rest(hp)
	var fwd := head.origin - hips.origin
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Head"
	s.add_child(ba)
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color(0.86, 0.8, 0.66)
	ivory.roughness = 0.45
	var bristle := StandardMaterial3D.new()
	bristle.albedo_color = Color(0.06, 0.05, 0.04)
	bristle.roughness = 0.95
	# where, in the skeleton's frame (the model's own units: the pig is ten long and four and a half high before it's
	# scaled down): the snout is ahead of the head bone and below it
	var L := rng.randf_range(0.7, 0.95)
	for sx: float in [-1.0, 1.0]:
		var root: Vector3 = head.origin + fwd * 1.5 + Vector3.DOWN * 0.5 + side * sx * 0.45
		for k in 4:
			var f0 := float(k) / 4.0
			var f1 := float(k + 1) / 4.0
			var a: Vector3 = root + (fwd * 0.3 * f0 + Vector3.UP * 0.9 * f0 * f0 + side * sx * 0.15 * f0) * L
			var b: Vector3 = root + (fwd * 0.3 * f1 + Vector3.UP * 0.9 * f1 * f1 + side * sx * 0.15 * f1) * L
			var m := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.12 * (1.0 - f1 * 0.85)
			cm.bottom_radius = 0.12 * (1.0 - f0 * 0.85)
			cm.height = (b - a).length()
			cm.radial_segments = 6
			cm.rings = 1
			m.mesh = cm
			m.material_override = ivory
			var dir := (b - a).normalized()
			# a cylinder stands along +y: turn its y onto the tusk's line
			var yb := Basis(Quaternion(Vector3.UP, dir))
			m.transform = head.affine_inverse() * Transform3D(yb, (a + b) * 0.5)
			ba.add_child(m)
	# the crest: a ridge of bristle from the crown back along the neck
	for k in 6:
		var p: Vector3 = head.origin - fwd * (0.2 + k * 0.6) + Vector3.UP * (1.3 - k * 0.02)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.55 - k * 0.05, 0.7)
		m.mesh = bm
		m.material_override = bristle
		m.transform = head.affine_inverse() * Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, 0.35), p)
		ba.add_child(m)

static func anim(model: Node3D) -> AnimationPlayer:
	return model.get_meta("ap") as AnimationPlayer if model and model.has_meta("ap") else null

# what it's doing: standing (an idle, now and then the other idle or a sniff), walking, galloping
static func drive(ap: AnimationPlayer, spd: float, t: float) -> void:
	if ap == null:
		return
	var want := "Idle"
	var ss := 1.0
	if spd > 3.2 and ap.has_animation("Gallop"):
		want = "Gallop"
		ss = clampf(spd / 6.5, 0.7, 1.5)
	elif spd > 3.2:
		# (build 55) the boar has no gallop: its walk, quick
		want = "Walk"
		ss = clampf(spd / 2.2, 1.2, 2.6)
	elif spd > 0.35:
		want = "Walk"
		ss = clampf(spd / 1.6, 0.6, 1.8)
	elif fmod(t + float(ap.get_instance_id() % 97), 23.0) > 17.0 and ap.has_animation("Idle_2_HeadLow"):
		want = "Idle_2_HeadLow"
	if ap.current_animation != want:
		ap.play(want, 0.2)
	ap.speed_scale = ss

static func one_shot(ap: AnimationPlayer, names: Array) -> float:
	if ap == null:
		return 0.0
	for n in names:
		if ap.has_animation(n):
			ap.play(n, 0.08)
			ap.speed_scale = 1.0
			return ap.get_animation(n).length
	return 0.0
