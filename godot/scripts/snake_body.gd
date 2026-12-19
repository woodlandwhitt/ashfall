# (build 41: "snakes look like trash, make them animated") An ash viper as one body: a single skinned tube over a
# chain of sixteen bones from the head to the rattle, its cross-section flat-bellied and wider at the jaws, patterned
# in dark diamonds down the back with a pale belly. It moves the way a snake does: a wave runs from the neck to the
# tail, faster and wider the faster it goes, the head held steady and looking where it's going; at rest it barely
# breathes; close to you it rears its head back to strike. The tongue flicks.
class_name SnakeBody
extends Node3D

const BONES := 16
const LENGTH := 1.55
const R := 0.056
@export var seed := 0
# (build 73) a coat of its own, [back, diamonds, belly] (Shelby's and Ian's); empty: one of the four ash-viper browns
var palette: Array = []
var sk: Skeleton3D
var tongue: Node3D
var phase := 0.0
var rear := 0.0
var _last := Vector3.INF
var _spd := 0.0
var _t := 0.0
static var _meshes := {}

func _ready() -> void:
	if sk != null:
		return
	_t = float(absi(seed) % 100) * 0.13
	sk = Skeleton3D.new()
	sk.name = "Skeleton3D"
	add_child(sk)
	var seg := LENGTH / float(BONES)
	for i in BONES:
		sk.add_bone("b%d" % i)
		if i > 0:
			sk.set_bone_parent(i, i - 1)
		sk.set_bone_rest(i, Transform3D(Basis(), Vector3(0, R * 0.85, 0.5) if i == 0 else Vector3(0, 0, -seg)))
	sk.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	var key = absi(seed) % 4 if palette.is_empty() else str(palette)
	if not _meshes.has(key):
		_meshes[key] = _build(key if palette.is_empty() else 0, palette)
	mi.mesh = _meshes[key][0]
	mi.skin = _meshes[key][1]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	# the tongue, on the head
	var ba := BoneAttachment3D.new()
	ba.bone_name = "b0"
	sk.add_child(ba)
	tongue = Node3D.new()
	tongue.position = Vector3(0, -0.005, 0.105)
	ba.add_child(tongue)
	var tm := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.008, 0.003, 0.06)
	tm.mesh = bx
	tm.position = Vector3(0, 0, 0.03)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.08, 0.1)
	m.roughness = 0.4
	tm.material_override = m
	tongue.add_child(tm)
	tongue.scale = Vector3(1, 1, 0.01)

# the tube: rings along the body, each vertex weighted between the two bones it lies between
static func _build(variant: int, pal: Array = []) -> Array:
	var backs := [Color(0.42, 0.33, 0.2), Color(0.36, 0.3, 0.2), Color(0.5, 0.38, 0.24), Color(0.33, 0.29, 0.2)]
	var back: Color = backs[variant] if pal.is_empty() else pal[0]
	var dia: Color = Color(back.r * 0.38, back.g * 0.36, back.b * 0.34) if pal.is_empty() else pal[1]
	var belly: Color = Color(0.66, 0.58, 0.44) if pal.is_empty() else pal[2]
	var seg := LENGTH / float(BONES)
	var rings := 72
	var sides := 14
	var head_len := 0.12
	var total := LENGTH + head_len + 0.06
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	var z0 := 0.5 + head_len
	for ri in rings + 1:
		var s := float(ri) / rings            # 0 at the snout, 1 at the tail tip
		var z := z0 - s * total
		var d := (z0 - z)                       # metres from the snout
		# the radius: the snout, the head, a neck, the body, the taper to the rattle
		var r: float
		if d < head_len:
			r = R * (0.35 + 0.95 * sin(clampf(d / head_len, 0.0, 1.0) * PI * 0.62))
		elif d < head_len + 0.05:
			r = R * lerpf(1.1, 0.78, (d - head_len) / 0.05)
		else:
			var b := (d - head_len - 0.05) / (total - head_len - 0.05)
			r = R * (0.78 + 0.5 * sin(clampf(b * 1.6, 0.0, 1.0) * PI * 0.5)) * (1.0 - pow(b, 2.2) * 0.85)
		if ri == rings:
			r = 0.002
		var wide := 1.25 if d < head_len else 1.08
		# which bones: the head's to the head, then by position down the chain
		var bf := clampf((0.5 - z) / seg, 0.0, BONES - 1.001)
		var b0 := int(floor(bf))
		var w1 := bf - b0
		for si in sides:
			var a := float(si) / sides * TAU
			var nx := sin(a)
			var ny := cos(a)
			var p := Vector3(nx * r * wide, R * 0.85 + ny * r * 0.78 - (r * 0.12 if ny < 0 else 0.0), z)
			verts.append(p)
			norms.append(Vector3(nx / wide, ny / 0.78, 0).normalized())
			# the pattern: dark diamonds down the spine, flecks along the sides, the belly pale, the eyes
			var c := back
			var lat := absf(wrapf(a, -PI, PI)) / PI      # 0 on the spine, 1 on the belly
			var u := fmod(d / 0.11, 1.0)
			var dm := absf(u - 0.5) * 2.0 + lat * 3.2
			if d > head_len and dm < 0.9:
				c = dia if dm < 0.75 else back.lerp(dia, 0.5)
			if lat > 0.62:
				c = belly.lerp(back, clampf((0.75 - lat) * 6.0, 0.0, 1.0))
			if d > head_len and lat > 0.38 and lat < 0.5 and fmod(d * 37.0, 1.0) < 0.3:
				c = c.darkened(0.3)
			if d < head_len and absf(d - 0.045) < 0.012 and absf(lat - 0.33) < 0.07:
				c = Color(0.08, 0.06, 0.03)
			if d > total - 0.1 and pal.is_empty():
				c = Color(0.62, 0.55, 0.42).lerp(c, 0.3)
			cols.append(c)
			if d < head_len:
				bones.append_array([0, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
			else:
				bones.append_array([b0, mini(b0 + 1, BONES - 1), 0, 0])
				weights.append_array([1.0 - w1, w1, 0.0, 0.0])
	for ri in rings:
		for si in sides:
			var a0 := ri * sides + si
			var a1 := ri * sides + (si + 1) % sides
			var c0 := a0 + sides
			var c1 := a1 + sides
			idx.append_array([a0, c0, a1, a1, c0, c1])
	# the snout's cap
	var tip := verts.size()
	verts.append(Vector3(0, R * 0.8, z0 + 0.004))
	norms.append(Vector3(0, 0, 1))
	cols.append(back)
	bones.append_array([0, 0, 0, 0])
	weights.append_array([1.0, 0.0, 0.0, 0.0])
	for si in sides:
		idx.append_array([tip, si, (si + 1) % sides])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.78
	m.metallic_specular = 0.3
	am.surface_set_material(0, m)
	# the skin: each bone's bind pose (its rest, from the model's origin)
	var skin := Skin.new()
	var at := Vector3(0, R * 0.85, 0.5)
	for i in BONES:
		if i > 0:
			at += Vector3(0, 0, -seg)
		skin.add_named_bind("b%d" % i, Transform3D(Basis(), at).affine_inverse())
	return [am, skin]

func _process(d: float) -> void:
	if sk == null:
		return
	_t += d
	var host: Node = get_parent()
	while host != null and not ("dead" in host):
		host = host.get_parent()
	if host == null:
		host = get_parent()
	var dead := false
	var chasing := false
	var near := 99.0
	if host is Node3D:
		var gp := (host as Node3D).global_position
		if _last != Vector3.INF and d > 0.0:
			_spd = lerpf(_spd, Vector2(gp.x - _last.x, gp.z - _last.z).length() / d, minf(1.0, d * 6.0))
		_last = gp
		dead = bool(host.get("dead")) if "dead" in host else false
		chasing = String(host.get("state")) == "chase" if "state" in host else false
		if chasing and Game.player:
			near = gp.distance_to(Game.player.global_position)
	if dead:
		# it goes still, slowly: the last waves die down along it
		_spd = 0.0
		rear = move_toward(rear, 0.0, d)
	var amt := clampf(_spd / 2.0, 0.0, 1.0)
	phase += d * (1.2 + _spd * 5.5) * (0.0 if dead else 1.0)
	var amp := lerpf(0.06, 0.36, amt)
	# close to you, it draws its head back into an S and holds it up, ready
	rear = move_toward(rear, 1.0 if (near < 4.0 and not dead) else 0.0, d * 2.5)
	var prev := 0.0
	for i in BONES:
		var env := clampf(float(i) / 3.0, 0.15, 1.0) * (1.0 - float(i) / BONES * 0.3)
		var a := amp * sin(phase - i * 0.78) * env
		if i < 5:
			a += rear * [0.0, 0.5, -0.9, 0.8, -0.4][i] * 0.6
		var pitch := 0.0
		if i == 1:
			pitch = -0.55 * rear
		elif i == 2:
			pitch = 0.25 * rear
		elif i == 0:
			pitch = 0.3 * rear
		var q := Quaternion(Vector3.UP, a - prev) * Quaternion(Vector3.RIGHT, pitch)
		prev = a
		sk.set_bone_pose_rotation(i, q)
	if tongue:
		var fl := fmod(_t, 2.2)
		var out := fl < 0.35 and not dead
		tongue.scale.z = 1.0 if out and fmod(_t * 14.0, 2.0) < 1.4 else 0.01
