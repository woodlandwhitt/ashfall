# What lies on the ground near you (build 106: "forest leaves on ground", "better grass"): fallen leaves, needles, twigs
# and dead fern under the trees, loose stones in the open, and low grass filling in between the big tufts. Only within
# twenty metres, where it can be seen; three draws in all. The ground's ruled into squares of three metres, each always
# grown the same (its own seed), and the ring of them round you wraps: as you walk, the squares left behind are the
# ones used again in front, a few a frame.
class_name GroundCover
extends Node3D

const C := 3.0                 # a square
const G := 14                  # squares across
const LEAF := 11               # places for each in a square
const ROCK := 5
const TUFT := 7
const R := G * C * 0.5

var leaves: MultiMesh
var stones: MultiMesh
var tufts: MultiMesh
var mis: Array = []
var chunks
var had := {}                  # slot -> the square it holds
var todo: Array = []
var last := Vector2i(1 << 20, 0)
var count := {}                # slot -> how many leaves and twigs, stones, tufts are in it (for the tests)
var level := -1
static var inst: GroundCover

func setup(ch, grass: Mesh) -> void:
	name = "GroundCover"
	inst = self
	chunks = ch
	leaves = _mm(_card(), LEAF, _mat("res://scripts/litter.gdshader", {"tex": load("res://tex/litter.png"), "tex2": load("res://tex/trash.png")}))
	stones = _mm(_stone(), ROCK, _mat("res://scripts/pebble.gdshader", {}))
	var gm := (grass.surface_get_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	gm.set_shader_parameter("near_r", R - 1.0)
	tufts = _mm(grass, TUFT, gm)
	apply_quality()

func _mat(sh: String, p: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(sh)
	for k in p:
		m.set_shader_parameter(k, p[k])
	m.set_shader_parameter("near_r", R - 1.0)
	return m

func _mm(mesh: Mesh, per: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = G * G * per
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -500, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4000, -200, -4000), Vector3(8000, 600, 8000))
	add_child(mi)
	mis.append(mi)
	return mm

# a square card with its middle a little sunk and its corners lifted, three points a side
static func _card() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 2:
		for x in 2:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := Vector2((x + q[0]) * 0.5, (y + q[1]) * 0.5)
				var p := u - Vector2(0.5, 0.5)
				st.set_uv(u)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, p.length() * 0.03, p.y))
	st.index()
	return st.commit()

# a stone: a ball knocked about, flat below
static func _stone() -> ArrayMesh:
	var s := SphereMesh.new()
	s.radial_segments = 5
	s.rings = 2
	s.radius = 0.5
	s.height = 1.0
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var off := {}
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 0.001)
		if not off.has(k):
			off[k] = rng.randf_range(0.72, 1.16)
		v[i] = v[i] * off[k] * Vector3(1.0, 0.62, 0.8)
		v[i].y = maxf(v[i].y, -0.12)
	a[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.deindex()
	st.generate_normals()
	return st.commit()

func apply_quality() -> void:
	var q := Quality.detail
	if q == level:
		return
	level = q
	mis[0].visible = q >= 1
	mis[1].visible = q >= 2
	mis[2].visible = q >= 2
	set_process(q >= 1)
	if q == 0:
		had.clear()

func _process(_d: float) -> void:
	if Game.player == null or chunks == null:
		return
	var out_: bool = Game.area == "world" and not (Game.main.atmos and Game.main.atmos.enclosed)
	if visible != out_:
		visible = out_
	if not out_:
		return
	var p: Vector3 = Game.player.global_position
	var c := Vector2i(floori(p.x / C), floori(p.z / C))
	if c != last:
		last = c
		todo.clear()
		for j in range(c.y - G / 2, c.y + G - G / 2):
			for i in range(c.x - G / 2, c.x + G - G / 2):
				var sq := Vector2i(i, j)
				var slot := posmod(i, G) + posmod(j, G) * G
				if had.get(slot) != sq:
					todo.append([slot, sq])
		todo.sort_custom(func(a, b): return (a[1] - c).length_squared() < (b[1] - c).length_squared())
	# (a few a frame; all at once only when you've been set down somewhere new)
	var n := 5 if todo.size() < G * G / 2 else 24
	while n > 0 and not todo.is_empty():
		var e: Array = todo.pop_front()
		_grow(e[0], e[1])
		had[e[0]] = e[1]
		n -= 1

# lying on the ground at x, z: the ground's own slope there over so wide a thing
func _lie(x: float, z: float, wide: float, yaw: float, lift: float) -> Transform3D:
	var h := Game.height(x, z)
	var e := maxf(0.25, wide * 0.4)
	var n := Vector3(Game.height(x - e, z) - Game.height(x + e, z), 2.0 * e, Game.height(x, z - e) - Game.height(x, z + e)).normalized()
	var f := Vector3(sin(yaw), 0, cos(yaw))
	f = (f - n * f.dot(n)).normalized()
	return Transform3D(Basis(n.cross(f).normalized() * wide, n * wide, f * wide), Vector3(x, h + lift, z))

const NONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, -500, 0))
func _grow(slot: int, sq: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sq) + 106
	var x0 := sq.x * C
	var z0 := sq.y * C
	var mid := Vector2(x0 + C * 0.5, z0 + C * 0.5)
	var known: bool = mid.x > Game.x0 + 4.0 and mid.y > Game.z0 + 4.0 and chunks.mask_img != null and mid.x < Game.x0 + chunks.mask_img.get_width() - 4.0 and mid.y < Game.z0 + chunks.mask_img.get_height() - 4.0
	var leafy: bool = known and Woods.leafy(mid.x, mid.y)
	var pines := 0.0
	if known and Flora.img != null:
		pines = Flora.at(mid.x, mid.y).r
	var clear: bool = known and (leafy or not chunks._no_grass(mid.x, mid.y))
	var road: float = chunks.road_at(mid.x, mid.y) if known else 1.0
	var wood := 1.0 if leafy else clampf(pines * 2.6, 0.0, 1.0)
	# (build 110) round people's houses it's their rubbish that lies about, not leaves: there are no trees there
	var town: bool = known and not leafy and Yards.town(mid.x, mid.y)
	if town:
		wood = 0.0
	var i0 := slot * LEAF
	var nl := 0
	for k in LEAF:
		var x := x0 + rng.randf() * C
		var z := z0 + rng.randf() * C
		var r := rng.randf()
		var on := clear and (r < wood * 0.95 or r < (0.15 if town else 0.045))
		if on and town and (Yards.solid(x, z, 0.3) or Frontier.in_building(x, z, 0.3)):
			on = false
		if on and road > 0.1 and rng.randf() < road * 0.75:
			on = false
		if not on:
			leaves.set_instance_transform(i0 + k, NONE)
			continue
		# which: [thick leaves, bigger ones, a few, sticks, fern, single leaves, needles, bark]
		var w := rng.randf()
		var t := 0
		if town:
			t = 13 if w < 0.24 else (12 if w < 0.42 else (9 if w < 0.58 else (11 if w < 0.72 else (8 if w < 0.82 else (15 if w < 0.89 else (10 if w < 0.95 else 14))))))
		elif wood < 0.1:
			t = 3 if w < 0.5 else 2
		elif leafy:
			t = 0 if w < 0.07 else (1 if w < 0.4 else (5 if w < 0.62 else (2 if w < 0.86 else (3 if w < 0.95 else 4))))
		else:
			t = 6 if w < 0.4 else (0 if w < 0.43 else (1 if w < 0.58 else (2 if w < 0.74 else (3 if w < 0.8 else (4 if w < 0.87 else (5 if w < 0.94 else 7))))))
		var wide: float = 0.7 * rng.randf_range(0.85, 1.15) if t > 7 else [0.8, 1.0, 1.45, 0.8, 0.75, 0.42, 0.95, 0.6][t] * rng.randf_range(0.75, 1.3)
		var xf := _lie(x, z, wide, rng.randf() * TAU, 0.012 + 0.0025 * k)
		if t == 4:
			# a dead fern leans up off the ground
			xf.basis = xf.basis * Basis(Vector3.RIGHT, -rng.randf_range(0.25, 0.6))
			xf.origin.y += wide * 0.16
		leaves.set_instance_transform(i0 + k, xf)
		nl += 1
		var tn := rng.randf_range(0.7, 1.12)
		leaves.set_instance_color(i0 + k, Color(tn, tn * rng.randf_range(0.9, 1.02), tn * rng.randf_range(0.82, 1.0)))
		leaves.set_instance_custom_data(i0 + k, Color(float(t), 1.0 if t == 4 else 0.0, rng.randf(), 0.0))
	count[slot] = nl
	i0 = slot * ROCK
	for k in ROCK:
		var x := x0 + rng.randf() * C
		var z := z0 + rng.randf() * C
		if not clear or rng.randf() > (0.35 if wood > 0.3 else 0.8) or road > 0.6 and rng.randf() < 0.7:
			stones.set_instance_transform(i0 + k, NONE)
			continue
		var s := 0.025 + 0.11 * pow(rng.randf(), 3.0)
		var xf := _lie(x, z, 1.0, rng.randf() * TAU, 0.0)
		xf.basis = xf.basis.scaled_local(Vector3(s * rng.randf_range(0.8, 1.5), s * rng.randf_range(0.7, 1.1), s))
		stones.set_instance_transform(i0 + k, xf)
		var g := rng.randf_range(0.6, 1.25)
		stones.set_instance_color(i0 + k, Color(g, g, g))
		stones.set_instance_custom_data(i0 + k, Color(rng.randf(), rng.randf(), 0, 0))
	i0 = slot * TUFT
	for k in TUFT:
		var x := x0 + rng.randf() * C
		var z := z0 + rng.randf() * C
		# (the same drifts the big tufts grow in: chunks._grass_data)
		var clump := sin(x * 0.13) * cos(z * 0.11) + sin(x * 0.041 + z * 0.037)
		if not clear or leafy or road > 0.12 or clump < -0.1 + rng.randf() * 0.7 or rng.randf() < wood * 0.8:
			tufts.set_instance_transform(i0 + k, NONE)
			continue
		var s := rng.randf_range(0.28, 0.66)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.15, s * rng.randf_range(0.7, 1.1), s * 1.15))
		tufts.set_instance_transform(i0 + k, Transform3D(b, Vector3(x, Game.height(x, z) - 0.02, z)))
		var c := rng.randf_range(0.78, 1.12)
		tufts.set_instance_color(i0 + k, Color(c, c * rng.randf_range(0.9, 1.0), c * rng.randf_range(0.72, 0.9)))
