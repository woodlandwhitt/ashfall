# The Hole (the Lattice): where a second dose of ketarad drops you, for as long as the K-hole lasts (khole.js). Everything
# here is made and moved by this node. (Build 111: remade. It had been balls, cones and boxes on a flat pastel grid.) Black
# glass sand with a film of oil colour running over it and the Lattice shining up through it; a sky going down a drain, with an
# eye in it the size of a house that blinks; great rings turning; stairs you can climb, though there's only a door at the top;
# doors, and through each some other place, though what you come out of is another door; trees in blossom hanging by nothing
# from the sky; stones cut with the Hole's own letters; reeds, and stalks with eyes on, all of them on you; stilt-whales
# that sing, jelly-moths, eye-snakes and clock-deer (tools/people/mkhole.py made them). It also runs the clock: when it
# reaches zero, main.khole_end() brings you back.
class_name KHole
extends Node3D

const X := -2500.0
const Z := 0.0
const R := 250.0
const Y := -30.0
const PULL := 0.42            # you fall slowly here (player.gd)

var main
var ground_mat: ShaderMaterial
var flash := 0.0
var tt := 0.0
var spins: Array = []         # [node, how fast it turns about each axis]
var doors: Array = []         # {fr, hinge, mat, side, open}
var door_wait := 0.0
var eye: Node3D
var lid_up: Node3D
var lid_low: Node3D
var ferry: Node3D
var creatures: Array = []
var shards: Dictionary = {}   # point id -> mesh
var timer_lbl: Label
var dressed: Dictionary = {}
var chorus: Array = []        # the Committee's other two heads
var chorus_of: MeshInstance3D
var petals: CPUParticles3D
var song_t := 6.0
var ending := false
static var _mats := {}

static func kh(x: float, z: float) -> float:
	var lx := x - X
	var lz := z - Z
	var d := sqrt(lx * lx + lz * lz)
	return Y + 2.4 * sin(lx * 0.035) * cos(lz * 0.03) + 1.1 * sin((lx + lz) * 0.08) + 0.5 * sin(lx * 0.21 + cos(lz * 0.13) * 2.0) + pow(maxf(0.0, d - R * 0.78), 2.0) * 0.012

# a material of the Hole's: which shader, and what's different about this one
static func mat(sh: String, p := {}) -> ShaderMaterial:
	var key := sh + str(p)
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/hole_%s.gdshader" % sh)
		for k in p:
			m.set_shader_parameter(k, load(p[k]) if p[k] is String else p[k])
		_mats[key] = m
	return _mats[key]

# the sky and light of the Hole (main._environment calls this in place of the valley's)
static func environment(env: Environment, sun: DirectionalLight3D) -> void:
	var sky := Sky.new()
	sky.sky_material = mat("sky")
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.5, 0.95)
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.2, 0.5)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	sun.light_color = Color(1.0, 0.86, 0.95)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(150.0), 0)

func setup(m) -> void:
	main = m
	_ground()
	_architecture()
	_creatures()
	_growth()
	_shards()
	var au := AudioStreamPlayer.new()
	var st: AudioStream = Sfx.stream("o_hole")
	if st:
		st = st.duplicate()
		st.set("loop", true)
		au.stream = st
		au.volume_db = -11.0
		au.bus = &"Master"
		add_child(au)
		au.play()
	timer_lbl = Label.new()
	timer_lbl.add_theme_font_size_override("font_size", 22)
	timer_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.16))
	timer_lbl.add_theme_constant_override("outline_size", 6)
	timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	timer_lbl.position = Vector2(-120, 64)
	timer_lbl.size = Vector2(240, 30)
	timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.root.add_child(timer_lbl)

func pulse() -> void:
	flash = 0.35

# ---------------------------------------------------------------- ground
func _ground() -> void:
	var E := R + 80.0
	var n := 181
	var step := E * 2.0 / (n - 1)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(n * n)
	norms.resize(n * n)
	for b in n:
		for a in n:
			var x := X - E + a * step
			var z := Z - E + b * step
			verts[b * n + a] = Vector3(x, kh(x, z), z)
			norms[b * n + a] = Vector3(kh(x - 1, z) - kh(x + 1, z), 2.0, kh(x, z - 1) - kh(x, z + 1)).normalized()
	var idx := PackedInt32Array()
	for b in n - 1:
		for a in n - 1:
			var q := b * n + a
			idx.append_array([q, q + 1, q + n, q + 1, q + n + 1, q + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ground_mat = mat("ground")
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 50.0
	add_child(mi)

func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi

static func ball(r: float, seg := 16) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return s

# a piece of one of the models, on its own pivot
func _part(n: String, k: String, parent: Node3D, m: Material, card: Material = null) -> Node3D:
	var p: Dictionary = Things.data(n)[k]
	var nd := Node3D.new()
	nd.name = k
	nd.position = p.at
	parent.add_child(nd)
	if p.has("skin"):
		_mesh(p.skin, m, Vector3.ZERO, nd)
	if p.has("cards"):
		_mesh(p.cards, card, Vector3.ZERO, nd).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return nd

# ---------------------------------------------------------------- impossible architecture
# what's through each door: the sky's top and foot, the land, the sun, and whether it's night there, or sea
const PLACES := [
	{"top": Vector3(0.05, 0.2, 0.55), "low": Vector3(0.75, 0.62, 0.42), "land": Vector3(0.42, 0.26, 0.12), "sun_c": Vector3(1.0, 0.85, 0.55), "sun_d": Vector3(0.25, 0.32, -0.9)},
	{"top": Vector3(0.0, 0.004, 0.02), "low": Vector3(0.02, 0.05, 0.1), "land": Vector3(0.02, 0.05, 0.08), "sun_c": Vector3(0.75, 0.85, 1.0), "sun_d": Vector3(-0.15, 0.28, -0.95), "stars": 0.9, "sea": 1.0},
	{"top": Vector3(0.16, 0.2, 0.4), "low": Vector3(0.75, 0.55, 0.6), "land": Vector3(0.62, 0.68, 0.8), "sun_c": Vector3(1.0, 0.6, 0.45), "sun_d": Vector3(0.4, 0.05, -0.9)},
	{"top": Vector3(0.22, 0.02, 0.01), "low": Vector3(1.0, 0.3, 0.05), "land": Vector3(0.05, 0.02, 0.015), "sun_c": Vector3(1.0, 0.25, 0.05), "sun_d": Vector3(-0.3, 0.1, -0.95)},
	{"top": Vector3(0.12, 0.35, 0.6), "low": Vector3(0.8, 0.85, 0.7), "land": Vector3(0.1, 0.3, 0.05), "sun_c": Vector3(1.0, 0.95, 0.8), "sun_d": Vector3(0.1, 0.55, -0.8)},
	{"top": Vector3(0.1, 0.25, 0.42), "low": Vector3(0.9, 0.7, 0.42), "land": Vector3(0.05, 0.14, 0.17), "sun_c": Vector3(1.0, 0.7, 0.3), "sun_d": Vector3(0.2, 0.09, -0.97), "sea": 1.0},
	{"top": Vector3(0.0, 0.03, 0.03), "low": Vector3(0.02, 0.3, 0.16), "land": Vector3(0.015, 0.03, 0.03), "sun_c": Vector3(0.5, 1.0, 0.7), "sun_d": Vector3(0.0, 0.4, -0.9), "stars": 0.7},
	{"top": Vector3(0.3, 0.3, 0.32), "low": Vector3(0.62, 0.6, 0.58), "land": Vector3(0.16, 0.15, 0.14), "sun_c": Vector3(0.25, 0.25, 0.25), "sun_d": Vector3(-0.35, 0.4, -0.85)}]
const DOOR_AT := [30.0, 48.0, 66.0, 84.0, 57.0]

func _architecture() -> void:
	# the rings: three round the eye, one inside another, and four about the sky on their own
	for i in 7:
		var tm := TorusMesh.new()
		var r := [21.0, 26.0, 32.0, 14.0, 20.0, 11.0, 26.0][i] as float
		var w := 0.55 + r * 0.022
		tm.inner_radius = r - w
		tm.outer_radius = r + w
		tm.rings = 72
		tm.ring_segments = 10
		var at := Vector3(X + 20.0, Y + 58.0, Z - 112.0)
		if i > 2:
			var a := [2.4, 3.9, 0.3, 5.4][i - 3] as float
			at = Vector3(X + cos(a) * 95.0, Y + [30.0, 44.0, 26.0, 52.0][i - 3], Z + sin(a) * 95.0)
		var t := _mesh(tm, mat("ring", {"hue": i * 0.17, "n": r * 5.0}), at)
		t.rotation = Vector3(i * 0.7, i * 1.3, 0.4)
		spins.append([t, Vector3(0.1 + i * 0.02, 0.07, 0.03 * (i % 4))])
	# stairs to nowhere: up they go, coming apart towards the top, and a door there
	var marble := mat("skin", {"film": 0.7, "shine": 1.2, "hue": 0.5})
	for s in 3:
		var a := s * 2.1 + 0.4
		var g := Node3D.new()
		add_child(g)
		g.rotation.y = -a + PI / 2 + s
		var bx := X + cos(a) * 55.0
		var bz := Z + sin(a) * 55.0
		var foot := g.basis * Vector3(3.6, 0, 0)
		g.position = Vector3(bx, kh(bx + foot.x, bz + foot.z) - 0.12, bz)
		_part("stairs", "body", g, marble)
		var F := PackedVector3Array()
		var was := []
		for k in 47:
			var u := k * 0.5 - 0.5
			var h := u * 0.42 + 0.17 + pow(maxf(0.0, u - 19.0), 1.7) * 0.09
			var c := Vector3(cos(u * 0.19), 0, sin(u * 0.19))
			var now := [c * 2.3 + Vector3.UP * h, c * 4.9 + Vector3.UP * h]
			if k:
				F.append_array([was[0], was[1], now[0], now[0], was[1], now[1]])
			was = now
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(F)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		var sb := StaticBody3D.new()
		sb.add_child(cs)
		g.add_child(sb)
		var u := 21.6
		var td := Vector3(sin(u * 0.19), 0, -cos(u * 0.19))
		_door(g, Vector3(cos(u * 0.19) * 3.7, u * 0.42 + 0.55, sin(u * 0.19) * 3.7), atan2(td.x, td.z))
	for d in 5:
		var a := d * 1.27 + 0.35
		var dx := X + cos(a) * float(DOOR_AT[d])
		var dz := Z + sin(a) * float(DOOR_AT[d])
		_door(self, Vector3(dx, kh(dx, dz) + 0.02, dz), atan2(X - dx, Z - dz) + (d % 3 - 1) * 0.5)
	# the eye in the sky watches you
	eye = Node3D.new()
	add_child(eye)
	eye.position = Vector3(X + 20.0, Y + 58.0, Z - 112.0)
	var front := Node3D.new()
	front.rotation.y = PI
	front.scale = Vector3.ONE * 14.0
	eye.add_child(front)
	_mesh(ball(1.0, 48), mat("eye"), Vector3.ZERO, front)
	var lm := mat("skin", {"film": 0.5, "shine": 1.0, "hue": 0.85})
	lid_up = _part("lids", "up", front, lm)
	lid_low = _part("lids", "low", front, lm)
	# trees in blossom, hanging from nothing
	for i in 10:
		var a := i * 0.628 + 0.2
		var r := 46.0 + (i % 3) * 27.0
		var tx := X + cos(a) * r
		var tz := Z + sin(a) * r
		var g := Node3D.new()
		add_child(g)
		g.position = Vector3(tx, kh(tx, tz) + 15.5 + (i % 4) * 3.2, tz)
		g.rotation = Vector3(PI + sin(i * 2.3) * 0.12, i * 1.9, 0)
		g.scale = Vector3.ONE * (1.25 + (i % 3) * 0.28)
		_part("htree", "body", g, mat("skin", {"film": 0.25, "shine": 1.4, "hue": 0.45}), mat("card", {"pic": "res://tex/petals.png", "hue": [0.02, 0.86, 0.14][i % 3], "shine": 0.55}))
	# the standing stones, cut with words
	var sm := mat("skin", {"film": 0.55, "shine": 2.4, "hue": 0.3})
	for i in 8:
		var a := i * 0.79 + 0.3
		var r := 40.0 + (i % 2) * 30.0
		var mx := X + cos(a) * r
		var mz := Z + sin(a) * r
		var g := Node3D.new()
		add_child(g)
		g.position = Vector3(mx, kh(mx, mz) - 0.25, mz)
		g.rotation = Vector3(0, PI / 2 - a + (i % 3 - 1) * 0.4, (i % 3 - 1) * 0.1)
		_part("stones", "s%d" % i, g, sm)
	# the glyph stone (a terminal of sorts): a small one, by the path
	var gs := Node3D.new()
	add_child(gs)
	gs.position = Vector3(X - 8.0, kh(X - 8.0, Z - 6.0) - 0.1, Z - 5.6)
	gs.scale = Vector3(0.52, 0.32, 0.5)
	_part("stones", "s1", gs, sm)
	# the ferry, drawn up beside its Ferryman, on nothing
	ferry = Node3D.new()
	add_child(ferry)
	ferry.position = Vector3(X + 2.6, kh(X + 2.6, Z - 19.5) + 0.5, Z - 19.5)
	ferry.rotation.y = 0.35
	_part("ferry", "body", ferry, mat("skin", {"film": 0.06, "shine": 2.6, "hue": 0.55}))
	var fl := OmniLight3D.new()
	fl.light_color = Color(0.6, 1.0, 0.95)
	fl.light_energy = 1.6
	fl.omni_range = 7.0
	fl.position = Vector3(0, 1.9, 3.8)
	ferry.add_child(fl)

func _door(parent: Node3D, at: Vector3, yaw: float) -> void:
	var i := doors.size()
	var fr := Node3D.new()
	parent.add_child(fr)
	fr.position = at
	fr.rotation.y = yaw
	var wood := mat("skin", {"film": 0.3, "shine": 1.0, "hue": i * 0.13, "tint": [Vector3(1, 1, 1), Vector3(0.5, 0.9, 1.1), Vector3(1.5, 0.5, 0.45), Vector3(0.55, 1.1, 0.6)][i % 4]})
	_part("door", "frame", fr, wood)
	var hinge := _part("door", "leaf", fr, wood)
	var q := QuadMesh.new()
	q.size = Vector2(1.24, 2.62)
	var m := (mat("door", PLACES[i % PLACES.size()]) as ShaderMaterial).duplicate() as ShaderMaterial
	_mesh(q, m, Vector3(0, 1.35, -0.05), fr).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	doors.append({"fr": fr, "hinge": hinge, "mat": m, "side": 0.0, "open": 0.0})

# ---------------------------------------------------------------- what grows
func _growth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var keep: Array = [Vector3(X - 4.0, 5.0, Z + 24.0), Vector3(X + 4.0, 5.0, Z + 24.0), Vector3(X - 8.0, 2.5, Z - 6.0), Vector3(X + 2.6, 4.5, Z - 19.5)]
	for n in Game.region.get("npcs", []):
		keep.append(Vector3(float(n.x), 3.0, float(n.z)))
	for p in Game.W.get("points", []):
		keep.append(Vector3(float(p.x), 1.4, float(p.z)))
	for d in doors:
		var w: Vector3 = d.fr.global_position
		keep.append(Vector3(w.x, 1.8, w.z))
	for i in 34:
		var eyes := i % 3 == 0
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 125.0 + 8.0
		var c := Vector2(X + cos(a) * r, Z + sin(a) * r)
		var xf: Array = []
		for k in (17 if eyes else 110):
			var o := c + Vector2(rng.randfn(0, 1), rng.randfn(0, 1)) * (3.2 if eyes else 5.0)
			var ok := true
			for q in keep:
				if Vector2(q.x - o.x, q.z - o.y).length() < q.y:
					ok = false
					break
			if ok:
				var s := rng.randf_range(0.7, 1.9) if eyes else rng.randf_range(0.6, 1.5)
				xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2) if not eyes else s, s)), Vector3(o.x, kh(o.x, o.y) - 0.04, o.y)))
		if xf.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Things.data("growth")["stalk" if eyes else "reed"].skin
		mm.instance_count = xf.size()
		for k in xf.size():
			mm.set_instance_transform(k, xf[k])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat("grow", {"eyes": eyes})
		mi.visibility_range_end = 95.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# the blossom falls up
	petals = CPUParticles3D.new()
	petals.amount = 70
	petals.lifetime = 9.0
	petals.preprocess = 9.0
	petals.local_coords = false
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(18, 1, 18)
	petals.direction = Vector3.UP
	petals.spread = 30.0
	petals.gravity = Vector3(0, 0.07, 0)
	petals.initial_velocity_min = 0.3
	petals.initial_velocity_max = 0.9
	petals.angle_max = 360.0
	petals.angular_velocity_min = -60.0
	petals.angular_velocity_max = 60.0
	petals.scale_amount_min = 0.5
	petals.scale_amount_max = 1.3
	petals.anim_offset_max = 1.0
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.2, 0.2)
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = load("res://tex/petals.png")
	pm.albedo_color = Color(1.0, 0.62, 0.85)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pm.alpha_scissor_threshold = 0.4
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.particles_anim_h_frames = 3
	pm.particles_anim_v_frames = 1
	pm.emission_enabled = true
	pm.emission = Color(0.5, 0.15, 0.4)
	q2.material = pm
	petals.mesh = q2
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)

# ---------------------------------------------------------------- creatures
func _creatures() -> void:
	# stilt-whales: a whale's body going very slowly by on four impossibly long legs, each foot put down and left there
	for i in 4:
		var g := Node3D.new()
		add_child(g)
		var m := mat("skin", {"film": 0.6, "shine": 2.0, "hue": 0.5 + i * 0.11, "tint": [Vector3(1, 1, 1), Vector3(1.3, 0.8, 1.2), Vector3(0.8, 1.15, 1.1), Vector3(1.4, 1.1, 0.8)][i]})
		var hub := Node3D.new()
		hub.position.y = 16.1
		g.add_child(hub)
		var body := _part("whale", "body", hub, m)
		var legs: Array = []
		for k in 4:
			legs.append(_part("whale", "leg%d" % k, hub, m))
		creatures.append({"k": "whale", "o": g, "body": body, "legs": legs, "a": i * 1.6 + 0.9, "r": 52.0 + i * 24.0, "sp": 0.03 + i * 0.004, "ph": float(i)})
	# jelly-moths: glowing bells drifting a few metres up on a moth's wings, trailing what they trail
	for i in 9:
		var g := Node3D.new()
		add_child(g)
		var hu := 0.8 + i * 0.09
		var m := mat("skin", {"film": 1.1, "shine": 1.5, "hue": hu})
		var w := mat("card", {"pic": "res://tex/mothwing.png", "hue": hu, "shine": 0.9, "wave": 1.0})
		_part("jelly", "body", g, m, w)
		var wings: Array = [_part("jelly", "wingL", g, m, w), _part("jelly", "wingR", g, m, w)]
		creatures.append({"k": "jelly", "o": g, "wings": wings, "s": [0.8, 1.5, 1.1, 2.4][i % 4], "x": X + randf_range(-80, 80), "z": Z + randf_range(-80, 80), "ph": i * 1.3})
	# eye-snakes: rings of scale sliding over the ground after a head with a single eye in it
	for i in 5:
		var m := mat("skin", {"film": 0.8, "shine": 1.5, "hue": 0.1 + i * 0.2})
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Things.data("snake").ring.skin
		mm.instance_count = 30
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(X - 140, Y - 12, Z - 140), Vector3(280, 30, 280))
		add_child(mi)
		var h := Node3D.new()
		add_child(h)
		_part("snake", "head", h, m)
		var e := _mesh(ball(0.27, 24), mat("eye"), Vector3(0, 0.2, 0.3), h)
		e.rotation.x = -0.35
		creatures.append({"k": "snake", "mm": mm, "head": h, "eye": e, "cx": X + randf_range(-60, 60), "cz": Z + randf_range(-60, 60), "ph": i * 2.0, "trail": [], "in": 0.0})
	# clock-deer: their faces are clocks, running backwards; their antlers are hands
	for i in 5:
		var g := Node3D.new()
		add_child(g)
		var m := mat("skin", {"film": 0.35, "shine": 0.9, "hue": 0.12 + i * 0.1, "tint": [Vector3(1, 1, 1), Vector3(1.5, 1.1, 0.8), Vector3(0.8, 1.1, 1.2)][i % 3]})
		_part("deer", "body", g, m)
		var legs: Array = []
		for k in 4:
			legs.append(_part("deer", "leg%d" % k, g, m))
		var head := _part("deer", "head", g, m)
		var hand := _part("deer", "hand", g, m)
		hand.position -= head.position
		hand.reparent(head, false)
		creatures.append({"k": "deer", "o": g, "legs": legs, "head": head, "hand": hand, "x": X + randf_range(-70, 70), "z": Z + randf_range(-70, 70), "h": randf() * TAU, "t": 0.0, "go": 1.0, "ph": 0.0})

# ---------------------------------------------------------------- echo shards (the visible side of the 'echoa..e' points)
func _shards() -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	sm.radial_segments = 4
	sm.rings = 1
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.6, 1.0, 1.0)
	ice.emission_enabled = true
	ice.emission = Color(0.4, 1.0, 0.93)
	ice.emission_energy_multiplier = 1.4
	ice.metallic = 0.3
	ice.roughness = 0.2
	for p in Game.W.get("points", []):
		if p.get("echo") == null:
			continue
		var m := _mesh(sm, ice, Vector3(float(p.x), float(p.y), float(p.z)))
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 1.0, 0.95)
		l.light_energy = 1.2
		l.omni_range = 5.0
		m.add_child(l)
		shards[String(p.id)] = [m, int(p.echo)]

# the Hole's people get their odd looks once they're spawned
func _dress(n) -> void:
	dressed[n] = true
	var lk: Dictionary = n.look if n.look is Dictionary else {}
	var sc := float(lk.get("scale", 1.0))
	n.model.scale *= sc
	if lk.get("glow"):
		var l := OmniLight3D.new()
		l.light_color = Color(String(lk.glow))
		l.light_energy = 1.4
		l.omni_range = 4.0
		l.position = Vector3(0, 1.6 * sc, 0.4)
		n.add_child(l)
	if n.id == "gnorl":
		n.model.rotation.z = PI
		n.model.position.y += 1.85
	var skel := n.model.find_child("Skeleton3D", true, false) as Skeleton3D
	var head := skel.get_node_or_null("HeadHD") as MeshInstance3D if skel else null
	if head == null:
		return
	var cut := float(head.mesh.get_meta("cut"))
	if n.id in ["ferryman", "committee", "mother_hum"]:
		for c in skel.find_children("*", "MeshInstance3D", true, false):
			var nm := String(c.name)
			if nm.begins_with("Hair") or nm.begins_with("Eyebrow") or (n.id != "ferryman" and "Hood" in nm):
				(c as MeshInstance3D).visible = false
	# (their skins, as the old game had them: the Committee green, Mother Hum the grey-violet of a fridge's light)
	var tone := {"committee": Vector3(0.16, 0.36, 0.2), "mother_hum": Vector3(0.5, 0.42, 0.72), "gnorl": Vector3(0.62, 0.28, 0.42)}.get(n.id, Vector3.ZERO) as Vector3
	if tone != Vector3.ZERO:
		(head.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("tone", tone)
	match n.id:
		"ferryman":
			# there's nobody in the hood: only a dead channel
			head.visible = false
			var hp := Humanoid._on_bone(n.model, "Head", Vector3(0, cut + 0.135, 0.015))
			var f := _mesh(ball(1.0, 24), mat("static"), Vector3.ZERO, hp)
			f.scale = Vector3(0.088, 0.128, 0.092)
		"committee":
			# three heads (the quest has always said so): the left, the middle and the right, who say everything together
			chorus_of = head
			var skin: Color = n.look_colors(lk)[1]
			for sd in [-1.0, 1.0]:
				var h := HeadHD.put(skel, head, "m2" if sd < 0.0 else "m5", false, skin)
				var N := Vector3(0, cut - 0.03, -0.01)
				h.transform = Transform3D(Basis(Vector3.UP, sd * 0.3) * Basis(Vector3.BACK, -sd * 0.72), N + Vector3(sd * 0.165, -0.06, -0.01)) * Transform3D(Basis().scaled(Vector3.ONE * 0.94), -N * 0.94)
				(h.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("tone", tone * (0.8 if sd < 0.0 else 1.15))
				chorus.append(h)
		"mother_hum":
			# no face at all: a hum hasn't got one. Rings of it go round her
			HeadHD.faceless(head)
			var hl := OmniLight3D.new()
			hl.light_color = Color(0.92, 0.85, 1.0)
			hl.light_energy = 1.3
			hl.omni_range = 2.6
			hl.position = Vector3(0, cut * n.model.scale.y + 0.35, 1.1)
			n.add_child(hl)
			for k in 3:
				var tm := TorusMesh.new()
				tm.inner_radius = 0.3 + k * 0.1
				tm.outer_radius = 0.325 + k * 0.1
				tm.rings = 40
				tm.ring_segments = 6
				var hp := Humanoid._on_bone(n.model, "Head", Vector3(0, cut + 0.15, 0))
				var t := _mesh(tm, mat("ring", {"hue": 0.8 + k * 0.1, "n": 30.0}), Vector3.ZERO, hp)
				t.rotation = Vector3(k * 0.9, 0, k * 0.5)
				spins.append([t, Vector3(0.5 - k * 0.3, 0.4 + k * 0.2, 0.3)])

# a door from where you stand to where another stands: in at one, out at the next but two, facing out of it
func _through(i: int) -> void:
	var to: Dictionary = doors[(i + 3) % doors.size()]
	var pl = Game.player
	var b: Basis = to.fr.global_basis.orthonormalized()
	pl.global_position = to.fr.global_position + b * Vector3(0, 0.12, 1.25)
	pl.velocity = b.z * 2.0
	pl.yaw = atan2(b.z.x, b.z.z) + PI
	pl.reset_physics_interpolation()
	door_wait = 1.2
	flash = 0.5
	for d in doors:
		d.side = 0.0
	Sfx.play("o_glass", -9.0, 0.7)
	if not Game.flags.get("khDoor", false):
		Game.flags["khDoor"] = true
		Game.msg("You go through the door. You come out of a door.")

func _process(dt: float) -> void:
	tt += dt
	flash = maxf(0.0, flash - dt * 1.5)
	door_wait = maxf(0.0, door_wait - dt)
	ground_mat.set_shader_parameter("flash", flash)
	for n in main.npcs:
		if is_instance_valid(n) and not dressed.has(n) and n.model:
			_dress(n)
	for s in spins:
		s[0].rotation += s[1] * dt
	var pl = Game.player
	var pp: Vector3 = pl.global_position if pl else Vector3(X, Y, Z)
	for i in doors.size():
		var d: Dictionary = doors[i]
		var lp: Vector3 = d.fr.global_transform.affine_inverse() * pp
		# they open to you, and pull to again when you've gone
		var want := 1.95 if lp.length() < 6.5 else 0.18 + 0.14 * sin(tt * 0.6 + i)
		if want > 1.0 and d.open < 0.5 and not d.get("said", false):
			d["said"] = true
			Sfx.play_at("o_creak" if Sfx.has("o_creak") else "door", d.fr.global_position + Vector3.UP, -6.0, randf_range(0.7, 0.9))
		elif want < 1.0:
			d["said"] = false
		d.open = lerpf(d.open, want, 1.0 - exp(-2.2 * dt))
		d.hinge.rotation.y = d.open
		var side := signf(lp.z + 0.05)
		if door_wait <= 0.0 and d.side != 0.0 and side != d.side and absf(lp.x) < 0.62 and lp.y > -0.6 and lp.y < 2.4 and absf(lp.z) < 0.8:
			_through(i)
			break
		d.side = side if door_wait <= 0.0 else 0.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		eye.look_at(cam.global_position)
	# it blinks, slowly; and narrows, looking
	var bl := fmod(tt, 7.3)
	var shut := maxf(smoothstep(0.0, 0.22, bl) * (1.0 - smoothstep(0.3, 0.8, bl)), 0.12 + 0.1 * sin(tt * 0.31))
	lid_up.rotation.x = -lerpf(0.92, 0.0, shut)
	lid_low.rotation.x = lerpf(0.72, 0.0, shut)
	ferry.position.y = kh(X + 2.6, Z - 19.5) + 0.5 + sin(tt * 0.8) * 0.09
	ferry.rotation.z = sin(tt * 0.63) * 0.035
	if petals:
		petals.global_position = Vector3(pp.x, kh(pp.x, pp.z), pp.z)
	# the Committee's heads all say it, one a little after another
	if chorus_of and is_instance_valid(chorus_of) and cam and cam.global_position.distance_squared_to(chorus_of.global_position) < 400.0:
		for h in chorus.size():
			for b in chorus_of.get_blend_shape_count():
				var v := chorus_of.get_blend_shape_value(b)
				var o: float = chorus[h].get_blend_shape_value(b)
				if absf(o - v) > 0.004:
					chorus[h].set_blend_shape_value(b, lerpf(o, v, 1.0 - exp(-(9.0 + h * 8.0) * dt)))
	song_t -= dt
	for c in creatures:
		match c.k:
			"whale":
				c.a += dt * c.sp
				var x: float = X + cos(c.a) * c.r
				var z: float = Z + sin(c.a) * c.r
				c.o.position = Vector3(x, kh(x, z), z)
				c.o.rotation.y = -c.a
				# (how far a leg swings is how far it's walked, so its feet don't slide)
				var A: float = c.r * c.sp / (1.1 * 15.5)
				for i in 4:
					var p := fposmod(tt * 1.1 / TAU + [0.0, 0.5, 0.75, 0.25][i] + c.ph * 0.3, 1.0)
					var down := p < 0.7
					c.legs[i].rotation.x = lerpf(-1.0, 1.0, p / 0.7) * A * PI * 0.7 if down else lerpf(1.0, -1.0, smoothstep(0.7, 1.0, p)) * A * PI * 0.7
					c.legs[i].position.y = Things.data("whale")["leg%d" % i].at.y + (0.0 if down else sin((p - 0.7) / 0.3 * PI) * 0.9)
				c.body.position.y = sin(tt * 2.2 + c.ph) * 0.16
				c.body.rotation = Vector3(sin(tt * 0.5 + c.ph) * 0.03, sin(tt * 0.37 + c.ph) * 0.05, sin(tt * 1.1 + c.ph) * 0.02)
				if song_t <= 0.0 and randf() < 0.4:
					song_t = randf_range(11.0, 22.0)
					Sfx.play_at("o_holewhale%d" % (1 + randi() % 2), c.o.position + Vector3.UP * 16.0, 9.0, randf_range(0.8, 1.1))
			"jelly":
				var vx := sin(tt * 0.1 + c.ph) * 1.2
				var vz := cos(tt * 0.13 + c.ph) * 1.2
				c.x += vx * dt
				c.z += vz * dt
				c.o.position = Vector3(c.x, kh(c.x, c.z) + 3.4 * c.s + 1.6 + sin(tt * 0.9 + c.ph) * 0.8, c.z)
				c.o.rotation = Vector3(vz * 0.12, atan2(vx, vz), -vx * 0.12)
				var sq := 1.0 + sin(tt * 2.4 + c.ph) * 0.1
				c.o.scale = Vector3(sq, 2.0 - sq, sq) * c.s
				var f := sin(tt * 4.6 + c.ph) * 0.55 + 0.12
				c.wings[0].rotation.z = -f
				c.wings[1].rotation.z = f
			"snake":
				var hx: float = c.cx + sin(tt * 0.35 + c.ph) * 16.0 + sin(tt * 0.9 + c.ph) * 3.0
				var hz: float = c.cz + cos(tt * 0.27 + c.ph) * 16.0
				# where it's been, a mark every fifth of a metre, however fast the frames go by
				var H := Vector2(hx, hz)
				if c.trail.is_empty():
					for k in 100:
						c.trail.append(H - Vector2(0, k * 0.2))
				var guard := 0
				while (c.trail[0] as Vector2).distance_to(H) > 0.2 and guard < 60:
					c.trail.push_front((c.trail[0] as Vector2).move_toward(H, 0.2))
					c.trail.pop_back()
					guard += 1
				var over: float = (c.trail[0] as Vector2).distance_to(H)
				for k in 31:
					var u := maxf(0.0, k * 2.1 - over / 0.2)
					var i0 := mini(int(u), 97)
					var p: Vector2 = (c.trail[i0] as Vector2).lerp(c.trail[i0 + 1], u - i0)
					var q: Vector2 = c.trail[maxi(i0 - 2, 0)] if i0 > 1 else H
					var q2: Vector2 = c.trail[mini(i0 + 2, 99)]
					var dirv := (q - q2)
					var fw := Vector3(dirv.x, kh(q.x, q.y) - kh(q2.x, q2.y), dirv.y).normalized() if dirv.length() > 0.01 else Vector3.BACK
					var sc := 1.0 if k < 14 else lerpf(1.0, 0.16, (k - 14) / 16.0)
					var w := maxf(0.0, sin(tt * 3.0 - k * 0.55)) * 0.16
					var bs := Basis.looking_at(-fw, Vector3.UP)
					var at := Vector3(p.x, kh(p.x, p.y) + 0.4 * sc + w, p.y)
					if k == 0:
						c.head.transform = Transform3D(bs, at + Vector3.UP * 0.12)
					else:
						c.mm.set_instance_transform(k - 1, Transform3D(bs.scaled_local(Vector3(sc, sc, 1.25)), at))
			"deer":
				c.t -= dt
				if c.t < 0.0:
					c["go"] = 0.0 if c.go > 0.0 and randf() < 0.5 else 1.0
					c["h2"] = float(c.get("h2", c.h)) + randf_range(-1.0, 1.0)
					c.t = randf_range(2.0, 6.0)
				if Vector2(c.x - X, c.z - Z).length() > R * 0.6:
					c["h2"] = atan2(Z - c.z, X - c.x)
				c["v"] = lerpf(float(c.get("v", 0.0)), c.go * 1.3, 1.0 - exp(-2.0 * dt))
				c.h = lerp_angle(c.h, float(c.get("h2", c.h)), 1.0 - exp(-1.2 * dt))
				c.x += cos(c.h) * dt * c.v
				c.z += sin(c.h) * dt * c.v
				c.o.position = Vector3(c.x, kh(c.x, c.z) - 0.03, c.z)
				c.o.rotation.y = PI / 2 - c.h
				c.ph += dt * c.v * 3.6
				for i in 4:
					c.legs[i].rotation.x = sin(c.ph + [0.0, PI, PI * 1.5, PI * 0.5][i]) * 0.36 * c.v / 1.3
				c.head.rotation = Vector3(sin(tt * 0.7 + c.x) * 0.05, sin(tt * 0.43 + c.z) * 0.3 * (1.0 - c.v * 0.5), 0)
				c.hand.rotation.z = tt * 2.0
	for id in shards:
		var m: MeshInstance3D = shards[id][0]
		m.visible = not Game.flags.get("echo_" + str(shards[id][1]))
		if m.visible:
			m.rotation.y += dt * 1.6
			m.rotation.x = sin(tt + m.position.x) * 0.4
	# the Hole has an edge, and you can't walk past it
	if pl:
		var off := Vector2(pl.global_position.x - X, pl.global_position.z - Z)
		var lim := R * 0.8
		if off.length() > lim:
			off = off.normalized() * lim
			pl.global_position.x = X + off.x
			pl.global_position.z = Z + off.y
	# the clock
	if Game.paused or ending:
		return
	var t := float(Game.flags.get("khT", 120.0)) - dt
	Game.flags["khT"] = t
	var s := maxi(0, ceili(t))
	timer_lbl.text = "K-HOLE  %d:%02d" % [s / 60, s % 60]
	timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.6, 0.85) if s <= 15 else Color(0.78, 1.0, 0.94))
	if t <= 0.0:
		ending = true
		main.khole_end()
