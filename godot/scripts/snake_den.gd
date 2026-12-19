# (build 73) Sssweethearts (tools/story/story73.mjs): Shelby and Ian's den, east of Haven 12, and the three places
# their quest sends you.
#  - the den: a low earth mound with boulders round it and a burrow mouth on its west face (toward the vault road), a
#    woven mat at the door, a hand-painted sign (THE DEN / Ian + Shelby / please wipe your belly), Shelby's stack of
#    books and a lantern on a stick; a heart over the two of them. After the quest: the basking stone in front of the
#    door and the mint in a jar by the books.
#  - the seep in the gully east of the den: an old pipe that still weeps, and wild mint in the wet ground round it
#    ("Prop_sn_mint", gone once picked)
#  - the ridge to the north-east: a rock outcrop with a flat pale stone on it that holds the sun ("Prop_sn_stone")
#  - the dead tree on the rise north of the vault: a folding lawn chair facing the sunset, a paperback in the dirt,
#    and a pair of wire spectacles on the armrest ("Prop_sn_specs")
class_name SnakeDen

const DEN := Vector2(57.5, 235.0)
const MINT := Vector2(95.0, 240.0)
const STONE := Vector2(120.0, 316.0)
const CHAIR := Vector2(19.2, 283.4)

static func place(main: Node) -> void:
	if Game.area != "world":
		return
	var root := Node3D.new()
	root.name = "SN_den"
	main.add_child(root)
	_den(root)
	_seep(root, main)
	_ridge(root, main)
	_chair(root, main)

static func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _box(p: Node3D, size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func _cyl(p: Node3D, r: float, h: float, at: Vector3, mat: Material, rot := Vector3.ZERO, sides := 10, r2 := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r if r2 < 0.0 else r2
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func _rock(p: Node3D, r: float, at: Vector3, sc: Vector3, mat: Material, rot := Vector3.ZERO, segs := 7) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = segs
	sm.rings = maxi(3, segs / 2)
	mi.mesh = sm
	mi.material_override = mat
	mi.position = at
	mi.scale = sc
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func _solid(p: Node3D, size: Vector3, at: Vector3, rot := Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = at
	sb.rotation = rot
	p.add_child(sb)

# the ground's height under a point of a site, from the site's own floor
static func _gy(n: Node3D, lx: float, lz: float) -> float:
	var w := n.position + n.basis * Vector3(lx, 0, lz)
	return Game.height(w.x, w.z) - n.position.y

static func _site(root: Node3D, c: Vector2, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = Vector3(c.x, Game.height(c.x, c.y), c.y)
	n.rotation.y = yaw
	return n

static func _label(p: Node3D, text: String, at: Vector3, size: int, col: Color, px := 0.0024, font := "") -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = size
	lb.pixel_size = px
	lb.modulate = col
	lb.outline_size = 0
	lb.position = at
	lb.double_sided = false
	if font != "" and ResourceLoader.exists(font):
		lb.font = load(font)
	p.add_child(lb)
	return lb

# a heart: the classic curve, filled and given a little depth, facing +Z
static func heart_mesh(size: float, depth: float) -> ArrayMesh:
	var poly := PackedVector2Array()
	for i in 40:
		var t := float(i) / 40.0 * TAU
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		poly.append(Vector2(x, y) * size / 32.0)
	var tri := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.0, -1.0]:
		st.set_normal(Vector3(0, 0, side))
		for k in range(0, tri.size(), 3):
			var ids := [tri[k], tri[k + 1], tri[k + 2]] if side > 0 else [tri[k], tri[k + 2], tri[k + 1]]
			for j in ids:
				st.add_vertex(Vector3(poly[j].x, poly[j].y, depth * 0.5 * side))
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var nrm := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		st.set_normal(nrm)
		for v in [Vector3(a.x, a.y, depth * 0.5), Vector3(a.x, a.y, -depth * 0.5), Vector3(b.x, b.y, depth * 0.5),
				Vector3(b.x, b.y, depth * 0.5), Vector3(a.x, a.y, -depth * 0.5), Vector3(b.x, b.y, -depth * 0.5)]:
			st.add_vertex(v)
	return st.commit()

static func heart_mat() -> StandardMaterial3D:
	var m := _mat(Color(0.98, 0.42, 0.58), 0.45)
	m.emission_enabled = true
	m.emission = Color(0.95, 0.3, 0.5)
	m.emission_energy_multiplier = 0.55
	return m

# the den: everything placed from the mound's middle, its +Z out of the burrow's mouth (west, to the vault road)
static func _den(root: Node3D) -> void:
	var n := _site(root, DEN, -PI / 2)
	n.name = "Den"
	# (the ground rises toward the door: the mound sits at the door's height, its back sunk into the slope)
	n.position.y = maxf(n.position.y, Game.height(DEN.x - 2.3, DEN.y))
	var earth := _mat(Color(0.47, 0.35, 0.22), 1.0)
	var rock := _mat(Color(0.5, 0.45, 0.38), 0.95)
	var rock2 := _mat(Color(0.42, 0.37, 0.31), 0.95)
	_rock(n, 1.0, Vector3(0, -0.3, -0.2), Vector3(2.9, 1.55, 2.6), earth, Vector3.ZERO, 14)
	# boulders round the back and sides, and two either side of the door
	var ring := [[2.6, 1.1, 0.7, 0.55], [2.0, 1.6, 0.6, 0.5], [1.15, 1.4, 0.75, 0.6], [0.4, 1.0, 0.55, 0.45], [-0.6, 1.3, 0.7, 0.5],
		[-1.4, 1.0, 0.6, 0.55], [-2.2, 1.5, 0.65, 0.5], [-2.9, 1.2, 0.55, 0.45], [3.3, 0.9, 0.5, 0.4]]
	for i in ring.size():
		var a: float = ring[i][0]
		var rr: float = 2.55 + 0.2 * sin(i * 1.7)
		_rock(n, 0.5, Vector3(sin(a) * rr * 1.05, 0.05, cos(a) * rr * 0.95 - 0.2), Vector3(ring[i][1], ring[i][2], ring[i][3] * 1.6),
			rock if i % 2 == 0 else rock2, Vector3(0.1 * i, a, 0.15 * sin(i)))
	_rock(n, 0.5, Vector3(0.6, 1.05, -0.6), Vector3(1.3, 0.55, 1.0), rock2, Vector3(0.2, 0.7, 0.1))
	# the burrow's mouth: a dark arch in the mound's west face, stones round its top
	var hole := _mat(Color(0.015, 0.012, 0.01), 1.0)
	hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mouth := _cyl(n, 0.62, 0.02, Vector3(0, 0.28, 2.22), hole, Vector3(PI / 2 - 0.42, 0, 0), 20)
	mouth.scale = Vector3(1.0, 1.0, 0.78)
	for i in 9:
		var a := PI * float(i) / 8.0
		_rock(n, 0.16, Vector3(cos(a) * 0.72, 0.28 + sin(a) * 0.56, 2.26 - sin(a) * 0.2), Vector3(1.2, 0.85, 0.9), rock if i % 2 else rock2,
			Vector3(0, 0, a), 6)
	# a woven mat at the door
	var straw := _mat(Color(0.74, 0.62, 0.38), 1.0)
	var my := _gy(n, 0, 2.85)
	_box(n, Vector3(1.1, 0.025, 0.62), Vector3(0, my + 0.012, 2.85), straw, Vector3(0.03, 0.05, 0))
	for i in 5:
		_box(n, Vector3(1.08, 0.028, 0.035), Vector3(0, my + 0.014, 2.62 + i * 0.11), _mat(Color(0.62, 0.5, 0.28), 1.0), Vector3(0.03, 0.05, 0))
	# the sign, on a post by the door, toward the road
	var wood := _mat(Color(0.48, 0.34, 0.2))
	var sg := Node3D.new()
	n.add_child(sg)
	sg.position = Vector3(2.55, _gy(n, 2.55, 3.0) - 0.05, 3.0)
	sg.rotation.y = 0.35
	_cyl(sg, 0.045, 1.25, Vector3(0, 0.62, 0), wood, Vector3.ZERO, 7)
	_box(sg, Vector3(0.95, 0.56, 0.04), Vector3(0, 1.08, 0.04), _mat(Color(0.82, 0.74, 0.58)))
	var paint := Color(0.16, 0.32, 0.26)
	_label(sg, "THE DEN", Vector3(0, 1.22, 0.065), 60, paint, 0.0024, "res://fonts/permanent-marker.woff2")
	_label(sg, "Ian + Shelby", Vector3(-0.08, 1.08, 0.065), 40, paint, 0.0021, "res://fonts/permanent-marker.woff2")
	_label(sg, "please wipe your belly", Vector3(0, 0.93, 0.065), 30, Color(0.3, 0.26, 0.2), 0.0018, "res://fonts/permanent-marker.woff2")
	var sh := MeshInstance3D.new()
	sh.mesh = heart_mesh(0.07, 0.006)
	sh.material_override = heart_mat()
	sh.position = Vector3(0.33, 1.08, 0.066)
	sg.add_child(sh)
	_solid(sg, Vector3(0.12, 1.3, 0.12), Vector3(0, 0.65, 0))
	# Shelby's books, stacked by the door, and a lantern on a stick
	var cols := [Color(0.62, 0.2, 0.18), Color(0.2, 0.45, 0.42), Color(0.78, 0.6, 0.22)]
	var by := _gy(n, -1.85, 2.75)
	for i in 3:
		_box(n, Vector3(0.22 - i * 0.02, 0.05, 0.16 - i * 0.01), Vector3(-1.85, by + 0.025 + i * 0.05, 2.75), _mat(cols[i], 0.8), Vector3(0, 0.3 * i - 0.2, 0))
	_box(n, Vector3(0.2, 0.004, 0.14), Vector3(-1.85, by + 0.152, 2.75), _mat(Color(0.92, 0.9, 0.82)), Vector3(0, 0.25, 0))
	var ly := _gy(n, -2.5, 2.45) - 0.05
	_cyl(n, 0.025, 1.15, Vector3(-2.5, ly + 0.57, 2.45), wood, Vector3(0, 0, 0.06), 6)
	_box(n, Vector3(0.22, 0.02, 0.02), Vector3(-2.42, ly + 1.12, 2.45), wood)
	var lamp := _mat(Color(1.0, 0.78, 0.4), 0.4)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.68, 0.3)
	lamp.emission_energy_multiplier = 1.4
	_box(n, Vector3(0.1, 0.14, 0.1), Vector3(-2.33, ly + 0.98, 2.45), lamp)
	_box(n, Vector3(0.12, 0.02, 0.12), Vector3(-2.33, ly + 1.06, 2.45), _mat(Color(0.2, 0.18, 0.16), 0.6, 0.6))
	# the mound is solid; the door is not a door you fit through
	_solid(n, Vector3(5.2, 2.2, 4.6), Vector3(0, 0.6, -0.25))
	# the heart over the two of them, beating slowly
	var ht := MeshInstance3D.new()
	ht.name = "Heart"
	ht.mesh = heart_mesh(0.3, 0.05)
	var hm := heart_mat()
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ht.material_override = hm
	var hy := _gy(n, 0, 3.7)
	ht.position = Vector3(0, hy + 1.95, 3.7)
	ht.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ht.visibility_range_end = 40.0
	n.add_child(ht)
	var tw := ht.create_tween().set_loops()
	tw.tween_property(ht, "scale", Vector3.ONE * 1.12, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ht, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.1)
	var tw2 := ht.create_tween().set_loops()
	tw2.tween_property(ht, "position:y", hy + 2.05, 1.6).set_trans(Tween.TRANS_SINE)
	tw2.tween_property(ht, "position:y", hy + 1.95, 1.6).set_trans(Tween.TRANS_SINE)
	# after the quest: the basking stone before the door, the mint in a jar by the books
	var after := Node3D.new()
	after.name = "After"
	n.add_child(after)
	_rock(after, 0.5, Vector3(0, _gy(n, 0, 3.75) + 0.03, 3.75), Vector3(1.1, 0.2, 0.8), _mat(Color(0.82, 0.76, 0.64), 0.8), Vector3(0, 0.4, 0), 10)
	var jar := _mat(Color(0.75, 0.88, 0.85, 0.45), 0.1)
	jar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var jy := _gy(n, -1.45, 2.8)
	_cyl(after, 0.07, 0.18, Vector3(-1.45, jy + 0.09, 2.8), jar, Vector3.ZERO, 12)
	_mint_bunch(after, Vector3(-1.45, jy + 0.16, 2.8), 1.1)
	after.visible = Game.flags.has("sn_gifted")
	var tm := Timer.new()
	tm.wait_time = 1.0
	tm.autostart = true
	n.add_child(tm)
	tm.timeout.connect(func(): after.visible = Game.flags.has("sn_gifted"))

# a bunch of mint: stems and pairs of leaves, bright green
static func _mint_bunch(p: Node3D, at: Vector3, s := 1.0) -> Node3D:
	var b := Node3D.new()
	p.add_child(b)
	b.position = at
	b.scale = Vector3.ONE * s
	var leaf := _mat(Color(0.32, 0.68, 0.36), 0.7)
	var stem := _mat(Color(0.3, 0.45, 0.22), 0.9)
	for i in 6:
		var a := float(i) * 2.4
		var r := 0.035 + 0.02 * (i % 2)
		var h := 0.16 + 0.05 * sin(i * 1.3)
		var st := Node3D.new()
		b.add_child(st)
		st.position = Vector3(cos(a) * r, 0, sin(a) * r)
		st.rotation = Vector3(0.18 * sin(a), a, 0.18 * cos(a))
		_cyl(st, 0.004, h, Vector3(0, h * 0.5, 0), stem, Vector3.ZERO, 4)
		for k in 3:
			for sx in [-1.0, 1.0]:
				var lf := _rock(st, 0.02, Vector3(0.018 * sx, h * (0.45 + 0.25 * k), 0), Vector3(1.0, 0.35, 0.6), leaf, Vector3(0, 0, 0.5 * sx), 6)
				lf.rotation.y = k * 1.4
	return b

# the seep: a pipe end out of the gully's bank, still dripping, a dark wet patch, mint all round it
static func _seep(root: Node3D, main: Node) -> void:
	var n := _site(root, MINT, 0.8)
	var rust := _mat(Color(0.42, 0.24, 0.14), 0.95, 0.2)
	_cyl(n, 0.11, 1.2, Vector3(-0.9, 0.1, 0), rust, Vector3(0, 0, PI / 2 - 0.25), 10)
	_cyl(n, 0.08, 0.02, Vector3(-0.3, 0.25, 0), _mat(Color(0.05, 0.04, 0.03), 1.0), Vector3(0, 0, PI / 2 - 0.25), 10)
	var wet := _mat(Color(0.2, 0.15, 0.1), 0.35)
	_cyl(n, 1.3, 0.02, Vector3(0.4, 0.01, 0), wet, Vector3.ZERO, 16).scale = Vector3(1.0, 1.0, 0.7)
	var water := _mat(Color(0.3, 0.38, 0.36, 0.7), 0.05)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cyl(n, 0.45, 0.02, Vector3(0.0, 0.025, 0.1), water, Vector3.ZERO, 14)
	for i in 9:
		var a := float(i) * 0.7 + 0.3
		var r := 0.7 + 0.35 * sin(i * 2.1)
		var mx := 0.4 + cos(a) * r
		var mz := sin(a) * r * 0.7
		_mint_bunch(n, Vector3(mx, _gy(n, mx, mz), mz), 1.9 + 0.4 * sin(i * 1.9))
	if not Game.flags.has("sn_mint_took"):
		var pick := Node3D.new()
		pick.name = "Prop_sn_mint"
		main.add_child(pick)
		pick.global_position = n.global_position + Vector3(0.0, 0.0, 0.6)
		pick.global_position.y = Game.height(pick.global_position.x, pick.global_position.z)
		var b := _mint_bunch(pick, Vector3.ZERO, 2.4)
		b.rotation.y = 0.4
		_mint_bunch(pick, Vector3(0.15, 0, 0.1), 2.0)

# the ridge: an outcrop, and the flat stone on it
static func _ridge(root: Node3D, main: Node) -> void:
	# (its front, the ledge with the stone, toward the den, south-west)
	var n := _site(root, STONE, -2.46)
	var rock := _mat(Color(0.62, 0.55, 0.46), 0.95)
	var rock2 := _mat(Color(0.56, 0.5, 0.42), 0.95)
	_rock(n, 0.8, Vector3(-0.9, 0.2, -0.6), Vector3(1.4, 0.9, 1.1), rock, Vector3(0, 0.4, 0.1), 8)
	_rock(n, 0.6, Vector3(0.8, 0.1, -0.9), Vector3(1.2, 0.8, 1.0), rock2, Vector3(0.1, 1.2, 0), 7)
	# (the middle one a low ledge, in front of the other two, the stone lying on it in the sun)
	_rock(n, 0.7, Vector3(0.1, _gy(n, 0.1, 0.5) - 0.1, 0.5), Vector3(1.5, 0.45, 1.3), rock2, Vector3(0, 0.2, 0), 8)
	_solid(n, Vector3(2.6, 1.0, 2.0), Vector3(-0.3, 0.4, -0.6))
	if not Game.flags.has("sn_stone_took"):
		var s := Node3D.new()
		s.name = "Prop_sn_stone"
		main.add_child(s)
		s.global_position = n.to_global(Vector3(0.1, _gy(n, 0.1, 0.5) + 0.25, 0.5))
		_rock(s, 0.5, Vector3.ZERO, Vector3(0.85, 0.13, 0.65), _mat(Color(0.88, 0.83, 0.72), 0.75), Vector3(0, 0.5, 0.04), 10)

# the chair under the dead tree: aluminium tubes, faded webbing, facing west into the sunset
static func _chair(root: Node3D, main: Node) -> void:
	var n := _site(root, CHAIR, -PI / 2)
	var tube := _mat(Color(0.72, 0.72, 0.7), 0.4, 0.8)
	var webs := [_mat(Color(0.32, 0.56, 0.5), 0.9), _mat(Color(0.86, 0.82, 0.7), 0.9)]
	for sx in [-0.27, 0.27]:
		_cyl(n, 0.012, 0.62, Vector3(sx, 0.2, 0.12), tube, Vector3(0.55, 0, 0), 6)
		_cyl(n, 0.012, 0.62, Vector3(sx, 0.2, -0.12), tube, Vector3(-0.55, 0, 0), 6)
		_cyl(n, 0.012, 0.5, Vector3(sx, 0.55, -0.32), tube, Vector3(-0.35, 0, 0), 6)
		_cyl(n, 0.014, 0.44, Vector3(sx, 0.47, 0.0), tube, Vector3(PI / 2, 0, 0), 6)
	for i in 5:
		_box(n, Vector3(0.54, 0.008, 0.07), Vector3(0, 0.3, -0.16 + i * 0.08), webs[i % 2])
	for i in 4:
		_box(n, Vector3(0.54, 0.07, 0.008), Vector3(0, 0.38 + i * 0.08, -0.25 - i * 0.026), webs[i % 2], Vector3(-0.32, 0, 0))
	_solid(n, Vector3(0.62, 0.7, 0.6), Vector3(0, 0.35, 0))
	# the paperback face down in the dirt where it fell
	_box(n, Vector3(0.11, 0.02, 0.17), Vector3(0.45, 0.01, 0.3), _mat(Color(0.7, 0.3, 0.2)), Vector3(0, 0.6, 0))
	if not Game.flags.has("sn_specs_took"):
		var s := Node3D.new()
		s.name = "Prop_sn_specs"
		main.add_child(s)
		s.global_position = n.to_global(Vector3(0.27, 0.49, 0.06))
		s.rotation.y = n.rotation.y + 0.3
		var g := SnakeFolk.glasses_on(s, Color(0.72, 0.58, 0.3), 0.3, true)
		# (made for a snake's head: their middle brought to the armrest, and a little bigger, for a person's)
		g.scale = Vector3.ONE * 1.6
		g.position = Vector3(0, -0.06, -0.11)
