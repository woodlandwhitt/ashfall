# (build 69) Iron and Fire's new stages (tools/story/story69.mjs) at Cinder Quarry:
#  - the furnace's blower: a fan drum on a stand with its duct into the furnace, a bare pulley, and the chalk on it
#    (BELT DOWN THE PIT PUMP)
#  - the sand bin: three plank walls round a heap of grey foundry sand, a shovel stuck in it, a couple of filled sacks
#  - the pit pump house: a tin shed over the sump (a square of black water in a timber curb), the pump's iron cylinder
#    and its flywheel, a riser pipe out through the roof, and the belt on its hook ("Prop_ic_belt", gone once taken),
#    the last shift's clipboard on a nail
class_name IronFire

const BLOWER := Vector2(160.3, 359.4)
const SAND := Vector2(163.2, 366.2)
const PUMP := Vector2(172.0, 386.0)

static func place(main: Node) -> void:
	if Game.area != "world":
		return
	var root := Node3D.new()
	root.name = "IC_quarry"
	main.add_child(root)
	_blower(root)
	_sand(root)
	_pump(root, main)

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

static func _cyl(p: Node3D, r: float, h: float, at: Vector3, mat: Material, rot := Vector3.ZERO, sides := 12, r2 := -1.0) -> MeshInstance3D:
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

static func _site(root: Node3D, c: Vector2, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = Vector3(c.x, Game.height(c.x, c.y), c.y)
	n.rotation.y = yaw
	return n

# the blower: a fan drum on its side on a steel stand, its outlet duct running west into the furnace's flank
static func _blower(root: Node3D) -> void:
	var n := _site(root, BLOWER)
	var iron := _mat(Color(0.24, 0.22, 0.2), 0.7, 0.5)
	var rust := _mat(Color(0.42, 0.24, 0.14), 0.95, 0.2)
	for sx in [-0.35, 0.35]:
		_box(n, Vector3(0.08, 0.5, 0.7), Vector3(sx, 0.25, 0), iron)
	var drum := _cyl(n, 0.48, 0.5, Vector3(0, 0.95, 0), rust, Vector3(0, 0, PI / 2), 16)
	drum.name = "Drum"
	# the pulley, bare: nothing on it
	_cyl(n, 0.22, 0.08, Vector3(0.32, 0.95, 0), iron, Vector3(0, 0, PI / 2), 16)
	_cyl(n, 0.04, 0.2, Vector3(0.3, 0.95, 0), iron, Vector3(0, 0, PI / 2), 8)
	# the outlet and its duct to the furnace
	_box(n, Vector3(0.36, 0.36, 0.5), Vector3(0, 0.85, 0.55), rust)
	_box(n, Vector3(0.3, 0.3, 0.8), Vector3(-0.35, 0.85, 0.95), rust, Vector3(0, 0.6, 0))
	_solid(n, Vector3(0.9, 1.45, 1.0), Vector3(0, 0.72, 0.1))
	# the chalk, on the drum's face toward the furnace yard
	var lb := Label3D.new()
	lb.text = "BELT DOWN THE\nPIT PUMP\nSUMP FLOODING\nBRING IT BACK UP\n- D."
	lb.font_size = 40
	lb.pixel_size = 0.0022
	lb.modulate = Color(0.92, 0.9, 0.84, 0.85)
	lb.outline_size = 0
	lb.position = Vector3(-0.26, 0.97, -0.02)
	lb.rotation = Vector3(0, -PI / 2, 0)
	lb.double_sided = false
	n.add_child(lb)

# the sand bin: three plank walls, the heap, a shovel standing in it, two filled sacks
static func _sand(root: Node3D) -> void:
	var n := _site(root, SAND, 0.3)
	var plank := _mat(Color(0.4, 0.3, 0.2))
	var sand := _mat(Color(0.56, 0.54, 0.5), 1.0)
	_box(n, Vector3(1.8, 0.7, 0.08), Vector3(0, 0.35, -0.6), plank)
	_box(n, Vector3(0.08, 0.7, 1.2), Vector3(-0.9, 0.35, 0), plank)
	_box(n, Vector3(0.08, 0.7, 1.2), Vector3(0.9, 0.35, 0), plank)
	for x in [-0.9, 0.9]:
		for z in [-0.6, 0.6]:
			_box(n, Vector3(0.1, 0.8, 0.1), Vector3(x, 0.4, z), plank)
	_cyl(n, 0.05, 0.55, Vector3(0, 0.27, -0.05), sand, Vector3.ZERO, 16, 0.85).scale = Vector3(1.0, 1.0, 0.65)
	_solid(n, Vector3(1.9, 0.75, 1.3), Vector3(0, 0.37, 0))
	# the shovel, its blade in the heap
	var sh := Node3D.new()
	n.add_child(sh)
	sh.position = Vector3(0.25, 0.4, 0.1)
	sh.rotation = Vector3(0.3, 0.2, -0.25)
	_cyl(sh, 0.018, 1.0, Vector3(0, 0.45, 0), _mat(Color(0.5, 0.36, 0.22)), Vector3.ZERO, 6)
	_box(sh, Vector3(0.22, 0.26, 0.02), Vector3(0, -0.12, 0), _mat(Color(0.3, 0.3, 0.32), 0.6, 0.6))
	var sack := _mat(Color(0.58, 0.5, 0.36))
	for i in 2:
		var s := _box(n, Vector3(0.42, 0.22, 0.6), Vector3(1.25 + i * 0.05, 0.11 + i * 0.22, 0.2 - i * 0.05), sack, Vector3(0, 0.2 * i, 0))
		s.scale = Vector3(1.0, 1.0, 1.0)

# the pit pump house: a tin shed open on its north side, over the sump
static func _pump(root: Node3D, main: Node) -> void:
	var n := _site(root, PUMP, 0.0)
	var tin := _mat(Color(0.46, 0.44, 0.4), 0.7, 0.4)
	var rust := _mat(Color(0.42, 0.24, 0.14), 0.95, 0.2)
	var iron := _mat(Color(0.2, 0.19, 0.18), 0.6, 0.6)
	var wood := _mat(Color(0.36, 0.27, 0.18))
	var W := 3.4
	var D := 2.8
	var H := 2.5
	# back and side walls (corrugations as raised ribs), the roof pitched back
	_box(n, Vector3(W, H, 0.05), Vector3(0, H * 0.5, D * 0.5), tin)
	_box(n, Vector3(0.05, H, D), Vector3(-W * 0.5, H * 0.5, 0), tin)
	_box(n, Vector3(0.05, H, D), Vector3(W * 0.5, H * 0.5, 0), tin)
	for i in 9:
		_box(n, Vector3(0.04, H, 0.03), Vector3(-W * 0.5 + 0.2 + i * 0.375, H * 0.5, D * 0.5 - 0.04), rust)
	var roof := _box(n, Vector3(W + 0.3, 0.05, D + 0.4), Vector3(0, H + 0.12, 0), tin, Vector3(-0.09, 0, 0))
	roof.name = "Roof"
	for x in [-W * 0.5, W * 0.5]:
		_box(n, Vector3(0.1, H, 0.1), Vector3(x, H * 0.5, -D * 0.5), wood)
	_solid(n, Vector3(W, H, 0.1), Vector3(0, H * 0.5, D * 0.5))
	_solid(n, Vector3(0.1, H, D), Vector3(-W * 0.5, H * 0.5, 0))
	_solid(n, Vector3(0.1, H, D), Vector3(W * 0.5, H * 0.5, 0))
	# the sump: a timber curb round a square of black water
	var water := _mat(Color(0.04, 0.05, 0.05), 0.05, 0.3)
	_box(n, Vector3(1.4, 0.02, 1.4), Vector3(-0.6, 0.05, -0.1), water)
	for s in [Vector3(1.6, 0.16, 0.12), Vector3(0.12, 0.16, 1.6)]:
		for k in [-1.0, 1.0]:
			var at := Vector3(-0.6 + (0.0 if s.x > 1.0 else k * 0.75), 0.08, -0.1 + (k * 0.75 if s.x > 1.0 else 0.0))
			_box(n, s, at, wood)
	# the pump: a fat iron cylinder on a block, its rod up to a crank and the flywheel
	_box(n, Vector3(0.7, 0.3, 0.7), Vector3(0.9, 0.15, 0.6), _mat(Color(0.5, 0.48, 0.45)))
	_cyl(n, 0.24, 0.9, Vector3(0.9, 0.75, 0.6), iron, Vector3.ZERO, 14)
	_cyl(n, 0.03, 0.8, Vector3(0.9, 1.55, 0.6), iron, Vector3.ZERO, 6)
	var fw := Node3D.new()
	n.add_child(fw)
	fw.position = Vector3(1.35, 1.25, 0.6)
	_cyl(fw, 0.62, 0.07, Vector3.ZERO, iron, Vector3(0, 0, PI / 2), 24)
	_cyl(fw, 0.5, 0.09, Vector3.ZERO, _mat(Color(0.1, 0.1, 0.1)), Vector3(0, 0, PI / 2), 24)
	for k in 6:
		var sp := _box(fw, Vector3(0.05, 1.0, 0.05), Vector3.ZERO, iron, Vector3(k * PI / 6.0, 0, 0))
		sp.rotation = Vector3(k * PI / 6.0, 0, 0)
	_cyl(fw, 0.07, 0.4, Vector3(-0.1, 0, 0), iron, Vector3(0, 0, PI / 2), 10)
	_solid(n, Vector3(0.9, 1.9, 1.4), Vector3(1.1, 0.95, 0.6))
	# the riser pipe from the sump up through the roof
	_cyl(n, 0.07, H + 0.6, Vector3(-0.6, (H + 0.6) * 0.5, 0.5), rust, Vector3.ZERO, 10)
	# the hook on the back wall, and the belt on it (taken: gone)
	_box(n, Vector3(0.04, 0.12, 0.1), Vector3(0.05, 1.9, D * 0.5 - 0.08), iron)
	if not Game.flags.has("ic_belt"):
		var belt := Node3D.new()
		belt.name = "Prop_ic_belt"
		main.add_child(belt)
		belt.global_position = n.global_position + Vector3(0.05, 1.42, D * 0.5 - 0.12)
		var bm := _mat(Color(0.08, 0.07, 0.06), 0.55)
		# a loop hanging off the hook: two long runs and a curl at the bottom
		_box(belt, Vector3(0.09, 0.95, 0.012), Vector3(-0.06, 0.0, 0), bm, Vector3(0, 0, 0.06))
		_box(belt, Vector3(0.09, 0.95, 0.012), Vector3(0.06, 0.0, -0.015), bm, Vector3(0, 0, -0.06))
		_cyl(belt, 0.08, 0.09, Vector3(0, -0.48, -0.008), bm, Vector3(PI / 2, 0, 0), 10)
	# the clipboard on its nail by the open side
	_box(n, Vector3(0.24, 0.32, 0.02), Vector3(-W * 0.5 + 0.06, 1.45, -D * 0.5 + 0.35), wood, Vector3(0, PI / 2, 0))
	_box(n, Vector3(0.2, 0.26, 0.005), Vector3(-W * 0.5 + 0.075, 1.43, -D * 0.5 + 0.35), _mat(Color(0.86, 0.84, 0.76)), Vector3(0, PI / 2, 0))
