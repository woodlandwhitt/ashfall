# What a gun's made of. The models come as flat colours named for what they stand for ("walnut", "blued", "polymer");
# (build 106: "better looking weapons") each now is that: scripts/gun.gdshader, with scans of oiled wood and worked steel.
# A gun's finish (rust, nickel, gold, olive...) goes on the parts that were brightly painted, so each still looks
# like itself. NPCs' guns wear the same; the ones in your own hands get turned edges as well (dress).
class_name GunPaint

# finish: [kind, colour as light, rust, shine]
const FINISH := {
	"": [0, Color(0.085, 0.085, 0.088), 0.05, 0.45], "rust": [0, Color(0.17, 0.155, 0.14), 0.62, 0.2], "nickel": [0, Color(0.5, 0.5, 0.49), 0.0, 0.9],
	"gold": [4, Color(0.62, 0.4, 0.13), 0.0, 0.85], "black": [0, Color(0.022, 0.023, 0.026), 0.0, 0.35], "olive": [5, Color(0.062, 0.071, 0.032), 0.15, 0.2],
	"bone": [1, Color(0.21, 0.115, 0.05), 0.0, 0.6], "energy": [5, Color(0.032, 0.044, 0.05), 0.0, 0.4],
}
# a material's name has one of these in it: [kind, colour as light, rust, shine]; kind -1: the gun's finish goes here
const PARTS := [
	["walnut", 1, Color(0.15, 0.064, 0.027), 0.0, 0.7], ["ash", 1, Color(0.27, 0.16, 0.075), 0.0, 0.5], ["darkwood", 1, Color(0.085, 0.036, 0.016), 0.0, 0.6],
	["wood", 1, Color(0.16, 0.072, 0.03), 0.0, 0.6], ["brown", 1, Color(0.13, 0.055, 0.023), 0.0, 0.6],
	["stainless", 0, Color(0.46, 0.455, 0.44), 0.0, 0.7], ["gunmetal", 0, Color(0.1, 0.1, 0.102), 0.12, 0.4], ["blued", 0, Color(0.03, 0.034, 0.044), 0.08, 0.7],
	["graphite", 0, Color(0.045, 0.045, 0.048), 0.06, 0.3], ["slate", 0, Color(0.06, 0.063, 0.068), 0.06, 0.3], ["darkmetal", 0, Color(0.05, 0.05, 0.053), 0.12, 0.45],
	["lightmetal", 0, Color(0.36, 0.355, 0.34), 0.05, 0.6], ["steel", 0, Color(0.23, 0.225, 0.215), 0.14, 0.55], ["metal", 0, Color(0.2, 0.195, 0.19), 0.14, 0.5],
	["polymer", 2, Color(0.018, 0.018, 0.019), 0.0, 0.3], ["rubber", 3, Color(0.013, 0.013, 0.013), 0.0, 0.1], ["brass", 4, Color(0.55, 0.34, 0.12), 0.0, 0.7],
	["lens", 6, Color(0.01, 0.016, 0.022), 0.0, 1.0], ["glass", 6, Color(0.01, 0.016, 0.022), 0.0, 1.0],
	["black_lighter", 0, Color(0.032, 0.034, 0.038), 0.05, 0.4], ["black", 2, Color(0.016, 0.016, 0.017), 0.0, 0.3],
	["grey_dark", 0, Color(0.06, 0.06, 0.064), 0.1, 0.45], ["grey", 0, Color(0.2, 0.197, 0.19), 0.1, 0.5], ["white", 0, Color(0.4, 0.395, 0.38), 0.0, 0.6],
	["maindark", 2, Color(0.02, 0.021, 0.022), 0.0, 0.3], ["mainlight", 0, Color(0.17, 0.168, 0.162), 0.08, 0.5], ["main", -1, Color(0.06, 0.066, 0.05), 0.0, 0.2],
	["olive", 5, Color(0.062, 0.071, 0.032), 0.1, 0.2], ["ranger", 5, Color(0.05, 0.055, 0.036), 0.05, 0.2], ["sand", 5, Color(0.23, 0.17, 0.098), 0.08, 0.2],
	["tan", -1, Color(0.2, 0.145, 0.085), 0.05, 0.2], ["teal", -1, Color(0.03, 0.06, 0.062), 0.0, 0.4], ["signal", -1, Color(0.0, 0.0, 0.0), 0.0, 0.4],
	["red", 5, Color(0.2, 0.024, 0.016), 0.05, 0.3], ["blue", 5, Color(0.02, 0.05, 0.12), 0.0, 0.3],
]
static var _shader: Shader
static var _cache := {}
static var _old := {}

# which of the model's own ways runs along the barrel, for one of its meshes
static func _fwd(root: Node3D, m: Node3D) -> Vector3:
	var bb := AABB()
	var first := true
	var inv := _to(m, root).affine_inverse()
	for o in root.find_children("*", "MeshInstance3D", true, false):
		if (o as MeshInstance3D).mesh == null:
			continue
		var b: AABB = inv * _to(o, root) * (o as MeshInstance3D).mesh.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	var k := bb.get_longest_axis_index()
	return Vector3(1, 0, 0) if k == 0 else (Vector3(0, 1, 0) if k == 1 else Vector3(0, 0, 1))

static func _to(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D()
	var c: Node = n
	while c != null and c != root:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t

static func apply(root: Node, gf: Dictionary) -> void:
	var glb := String(gf.get("glb", ""))
	var fin := String(gf.get("finish", ""))
	var toy := glb.begins_with("bl/")
	if fin == "" and toy:
		fin = "energy"
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var fw := _fwd(root as Node3D, m) if root is Node3D else Vector3(0, 0, 1)
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s)
			if src is StandardMaterial3D:
				m.set_surface_override_material(s, _mat(src as StandardMaterial3D, fin, toy, fw))

static func _mat(src: StandardMaterial3D, fin: String, toy: bool, fw: Vector3) -> ShaderMaterial:
	var key := "%d|%s|%s|%s" % [src.get_instance_id(), fin, toy, fw]
	if _cache.has(key):
		return _cache[key]
	if _shader == null:
		_shader = load("res://scripts/gun.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("t_d", load("res://tex/gun_d.png"))
	m.set_shader_parameter("t_n", load("res://tex/gun_n.png"))
	m.set_shader_parameter("fwd", fw)
	var nm := String(src.resource_name).to_lower().replace("m_pcl_flat_", "").replace("zee_", "")
	var P: Array = []
	for p in PARTS:
		if String(p[0]) in nm:
			P = [p[1], p[2], p[3], p[4]]
			break
	if P.is_empty():
		# (a name that says nothing, or the blaster kit's one picture of flat colours)
		var c := src.albedo_color.srgb_to_linear()
		P = [5, Color(c.r, c.g, c.b) * (0.4 if toy else 0.7), 0.05, 0.35]
	if int(P[0]) < 0:
		var F: Array = FINISH.get(fin, FINISH[""])
		P = [5, P[1], P[2], P[3]] if fin == "" and (P[1] as Color).r > 0.0 else F
	elif toy and src.albedo_texture == null and fin != "energy":
		P = FINISH.get(fin, P)
	m.set_shader_parameter("kind", int(P[0]))
	m.set_shader_parameter("col", Vector3(P[1].r, P[1].g, P[1].b))
	m.set_shader_parameter("rust", float(P[2]) + (0.18 if fin == "rust" and int(P[0]) == 0 and float(P[2]) < 0.5 else 0.0))
	m.set_shader_parameter("shine", float(P[3]))
	m.set_shader_parameter("wear", {"nickel": 0.2, "gold": 0.15, "rust": 0.8, "black": 0.45}.get(fin, 0.55))
	if src.albedo_texture:
		# (the blaster kit: bright toy colours in one picture. The bright ones take the finish, the pale go to steel)
		m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("tex", src.albedo_texture)
		var F: Array = FINISH.get(fin, FINISH["energy"])
		m.set_shader_parameter("col", Vector3(F[1].r, F[1].g, F[1].b))
		m.set_shader_parameter("rust", float(F[2]) * 0.6)
	_cache[key] = m
	return m

# the gun in your hands: its edges turned (GunBevel), its grip chequered round where the hand holds it.
# what: the model's name; grip: where the palm is (in the world), or null
static func dress(root: Node3D, what: String, grip = null) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("bevelled"):
			continue
		var ours := true
		for s in m.mesh.get_surface_count():
			var a := m.get_active_material(s)
			if not (a is ShaderMaterial and (a as ShaderMaterial).shader == _shader):
				ours = false
		if not ours:
			continue
		m.set_meta("bevelled", true)
		var g: Vector3 = m.global_transform.affine_inverse() * (grip as Vector3) if grip != null else Vector3.ZERO
		# (a gun and its magazine go by what they are, not by which copy: they're cut afresh each time it's drawn)
		var key := "%s|%s|%d|%s" % [what, m.name, m.mesh.get_surface_count(), str(m.mesh.get_aabb().size.snapped(Vector3.ONE * 0.0001))]
		# The player can change weapons before this worker finishes.
		var owner_ref: WeakRef = weakref(m)
		GunBevel.get_mesh(m.mesh, key, func(bm: ArrayMesh):
			var dest := owner_ref.get_ref() as MeshInstance3D
			if dest == null or dest.is_queued_for_deletion():
				return
			var mats: Array = []
			for s in bm.get_surface_count():
				mats.append(dest.get_active_material(s))
			dest.mesh = bm
			for s in bm.get_surface_count():
				var o := mats[s] as ShaderMaterial
				var k := "%d|%s" % [o.get_instance_id(), what]
				if not _old.has(k):
					var d := o.duplicate() as ShaderMaterial
					d.set_shader_parameter("bev", true)
					if grip != null:
						d.set_shader_parameter("grip_at", g)
						d.set_shader_parameter("grip_r", 0.05)
					_old[k] = d
				dest.set_surface_override_material(s, _old[k]))

# a tool from the kit (axe, pick, shovel): its one picture of flat colours read for what each part is, the warm ones
# wood and the cold ones steel
static func tool(root: Node3D) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var bm := GunBevel.now(m.mesh)
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s) as StandardMaterial3D
			var o := MeleeKit.mat(MeleeKit.IRON, _fwd(root, m), 0.7).duplicate() as ShaderMaterial
			if src != null and src.albedo_texture:
				o.set_shader_parameter("tex", src.albedo_texture)
				o.set_shader_parameter("sorted", true)
			m.set_surface_override_material(s, o)
		m.mesh = bm
