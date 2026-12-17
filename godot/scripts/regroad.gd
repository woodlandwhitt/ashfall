# (build 65) The Regulator Road's two new stages (tools/story/story65.mjs) need things in the world to find:
#  - the Bloodhound's camp in the scrub west of the road, where he chained his dogs: a bedroll, a fire ring gone
#    cold, a stake with a dog chain, his saddlebag
#  - three waymarker posts on the roads below Meridian, each with Kess's chalk mark on it (a cog with a line through
#    it, and an arrow). Scrubbing one sets its flag and G.takeProp frees the chalk ("Prop_rr_mN"); the post stays.
class_name RegRoad

const CAMP := Vector2(-75.0, -5.0)
const MARKS := [["rr_m0", Vector2(-33.4, -22.0), 0.6], ["rr_m1", Vector2(-63.4, 50.0), 2.1], ["rr_m2", Vector2(-19.4, 64.0), -1.2]]

static func place(main: Node) -> void:
	if Game.area != "world":
		return
	main.add_child(camp())
	for m in MARKS:
		var at: Vector2 = m[1]
		var post := waymarker()
		post.name = "RR_post_" + String(m[0])
		main.add_child(post)
		post.global_position = Vector3(at.x, Game.height(at.x, at.y), at.y)
		post.rotation.y = float(m[2])
		if Game.flags.has(String(m[0])):
			continue
		var ch := chalk()
		ch.name = "Prop_" + String(m[0])
		main.add_child(ch)
		ch.global_transform = post.global_transform
		ch.position = post.position

static func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

static func _box(size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	return mi

static func _cyl(r: float, h: float, at: Vector3, mat: Material, rot := Vector3.ZERO, sides := 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	return mi

# a weathered post with a board nailed across it at chest height, the way the old county road markers stood; the
# board faces local +z
static func waymarker() -> Node3D:
	var root := Node3D.new()
	var wood := _mat(Color(0.42, 0.33, 0.24))
	var board := _mat(Color(0.5, 0.41, 0.3))
	root.add_child(_box(Vector3(0.14, 1.7, 0.14), Vector3(0, 0.85, 0), wood))
	root.add_child(_box(Vector3(0.18, 0.06, 0.18), Vector3(0, 1.72, 0), wood))
	root.add_child(_box(Vector3(0.7, 0.26, 0.04), Vector3(0.12, 1.3, 0.09), board, Vector3(0, 0, -0.04)))
	# the board's arrow end, cut to a point
	root.add_child(_box(Vector3(0.19, 0.19, 0.04), Vector3(0.47, 1.284, 0.09), board, Vector3(0, 0, PI * 0.25)))
	# a cairn of stones at its foot
	var stone := _mat(Color(0.5, 0.47, 0.43))
	for i in 5:
		var a := float(i) * 1.3
		root.add_child(_box(Vector3(0.22, 0.14, 0.18), Vector3(cos(a) * 0.2, 0.07 + (0.12 if i == 4 else 0.0), sin(a) * 0.2), stone, Vector3(0, a, 0.1)))
	return root

# Kess's mark in white chalk on the board: a cog (a ring with eight teeth), a line struck through it, and an arrow
static func chalk() -> Node3D:
	var root := Node3D.new()
	var m := _mat(Color(0.93, 0.92, 0.87), 1.0)
	var z := 0.112
	var c := Vector3(-0.08, 1.3, z)
	for i in 12:
		var a := TAU * float(i) / 12.0
		root.add_child(_box(Vector3(0.026, 0.008, 0.004), c + Vector3(cos(a), sin(a), 0) * 0.07, m, Vector3(0, 0, a + PI * 0.5)))
	for i in 8:
		var a := TAU * float(i) / 8.0
		root.add_child(_box(Vector3(0.018, 0.016, 0.004), c + Vector3(cos(a), sin(a), 0) * 0.088, m, Vector3(0, 0, a)))
	root.add_child(_box(Vector3(0.24, 0.01, 0.004), c, m, Vector3(0, 0, 0.6)))
	# the arrow, along the board toward its pointed end
	root.add_child(_box(Vector3(0.2, 0.01, 0.004), Vector3(0.2, 1.3, z), m))
	root.add_child(_box(Vector3(0.07, 0.01, 0.004), Vector3(0.28, 1.318, z), m, Vector3(0, 0, -0.6)))
	root.add_child(_box(Vector3(0.07, 0.01, 0.004), Vector3(0.28, 1.282, z), m, Vector3(0, 0, 0.6)))
	return root

# the Bloodhound's camp: everything sits on the ground where it's built
static func camp() -> Node3D:
	var root := Node3D.new()
	root.name = "RR_camp"
	var p := CAMP
	var gy := func(dx: float, dz: float) -> float: return Game.height(p.x + dx, p.y + dz)
	root.position = Vector3(p.x, 0, p.y)
	# the fire ring, cold: a circle of stones round ash and two charred ends
	var stone := _mat(Color(0.46, 0.43, 0.4))
	var ash := _mat(Color(0.22, 0.21, 0.2), 1.0)
	var char_m := _mat(Color(0.1, 0.08, 0.07), 1.0)
	var fx := 1.2
	var fz := 0.6
	var fy: float = gy.call(fx, fz)
	for i in 9:
		var a := TAU * float(i) / 9.0
		root.add_child(_box(Vector3(0.2, 0.13, 0.16), Vector3(fx + cos(a) * 0.45, fy + 0.05, fz + sin(a) * 0.45), stone, Vector3(0, a, 0.08)))
	root.add_child(_cyl(0.36, 0.03, Vector3(fx, fy + 0.01, fz), ash))
	root.add_child(_cyl(0.035, 0.5, Vector3(fx, fy + 0.05, fz), char_m, Vector3(0, 0.4, PI * 0.5), 6))
	root.add_child(_cyl(0.03, 0.45, Vector3(fx + 0.05, fy + 0.07, fz), char_m, Vector3(0, -0.7, PI * 0.5), 6))
	# the bedroll, unrolled on a groundsheet, the blanket thrown back
	var sheet := _mat(Color(0.34, 0.32, 0.24))
	var blanket := _mat(Color(0.45, 0.2, 0.15))
	var by: float = gy.call(-0.4, -0.3)
	root.add_child(_box(Vector3(0.85, 0.02, 2.0), Vector3(-0.4, by + 0.01, -0.3), sheet, Vector3(0, 0.25, 0)))
	root.add_child(_box(Vector3(0.75, 0.08, 1.2), Vector3(-0.45, by + 0.06, -0.6), blanket, Vector3(0, 0.25, 0)))
	root.add_child(_cyl(0.13, 0.7, Vector3(-0.15, by + 0.13, 0.55), blanket, Vector3(0, 0.25 + PI * 0.5, PI * 0.5), 8))
	# the saddlebag at the bedroll's head
	var leather := _mat(Color(0.3, 0.19, 0.1), 0.7)
	root.add_child(_box(Vector3(0.42, 0.28, 0.18), Vector3(0.2, by + 0.14, 0.9), leather, Vector3(0, 0.25, 0)))
	root.add_child(_box(Vector3(0.44, 0.03, 0.2), Vector3(0.2, by + 0.29, 0.9), leather, Vector3(0.15, 0.25, 0)))
	# the stake the dogs were chained to, and the chain lying slack
	var iron := _mat(Color(0.3, 0.3, 0.32), 0.5)
	iron.metallic = 0.6
	var sx := -1.8
	var sz := 1.4
	var sy: float = gy.call(sx, sz)
	root.add_child(_cyl(0.035, 0.6, Vector3(sx, sy + 0.25, sz), _mat(Color(0.36, 0.28, 0.2))))
	for i in 10:
		var t := float(i) / 9.0
		var cx := sx + 0.2 + t * 1.3
		var cz := sz - t * 0.5 + sin(t * 6.0) * 0.12
		root.add_child(_cyl(0.025, 0.015, Vector3(cx, gy.call(cx, cz) + 0.02, cz), iron, Vector3(PI * 0.5 * float(i % 2), 0, 0), 6))
	# bones the dogs left
	var bone := _mat(Color(0.85, 0.82, 0.72), 0.8)
	for b in [[-1.3, 2.0, 0.3], [-0.9, 1.7, 1.9], [-1.6, 0.7, 2.6]]:
		root.add_child(_cyl(0.02, 0.22, Vector3(b[0], gy.call(b[0], b[1]) + 0.02, b[1]), bone, Vector3(0, b[2], PI * 0.5), 6))
	return root
