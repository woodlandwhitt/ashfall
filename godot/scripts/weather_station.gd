# (build 66) What the Overseer Knew's new stages (tools/story/story66.mjs): the old weather station on the ridge east
# of the Haven door, where Tobias Adair, Haven 12's last first walker, lived out his month in sight of the door.
#  - a lattice mast with its anemometer cups and vane, a louvred instrument screen on legs, a gauge tank
#  - Tobias's lean-to of Haven locker panels, his cairn with a tin cup on it
#  - a heap of stones at the mast's foot over his daughter's lunch tin ("Prop_ok_order", gone once it's dug up)
class_name WeatherStation

const MAST := Vector2(155.0, 280.0)

static func place(main: Node) -> void:
	if Game.area != "world":
		return
	var root := Node3D.new()
	root.name = "OK_station"
	main.add_child(root)
	root.position = Vector3(MAST.x, 0, MAST.y)
	_build(root)
	if not Game.flags.has("ok_order"):
		var heap := _heap()
		heap.name = "Prop_ok_order"
		main.add_child(heap)
		heap.position = Vector3(MAST.x + 0.6, Game.height(MAST.x + 0.6, MAST.y - 0.6), MAST.y - 0.6)

static func _g(dx: float, dz: float) -> float:
	return Game.height(MAST.x + dx, MAST.y + dz)

static func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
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

static func _cyl(r: float, h: float, at: Vector3, mat: Material, rot := Vector3.ZERO, sides := 8, r2 := -1.0) -> MeshInstance3D:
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
	return mi

# a strut from a to b (root-local)
static func _strut(a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := _cyl(r, a.distance_to(b), (a + b) * 0.5, mat, Vector3.ZERO, 6)
	var d := (b - a).normalized()
	var ax := Vector3.UP.cross(d)
	if ax.length() > 0.0001:
		mi.basis = Basis(ax.normalized(), Vector3.UP.angle_to(d))
	return mi

static func _build(root: Node3D) -> void:
	var steel := _mat(Color(0.42, 0.36, 0.3), 0.75, 0.4)
	var gy := _g(0, 0)
	# the mast: three legs leaning in, braced every metre and a half, 7 m tall
	var h := 7.0
	var legs: Array = []
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.3
		legs.append([Vector3(cos(a) * 0.55, gy - 0.2, sin(a) * 0.55), Vector3(cos(a) * 0.14, gy + h, sin(a) * 0.14)])
	for lg in legs:
		root.add_child(_strut(lg[0], lg[1], 0.03, steel))
	for k in 5:
		var t := (float(k) + 0.5) / 5.0
		for i in 3:
			var p0: Vector3 = legs[i][0].lerp(legs[i][1], t)
			var p1: Vector3 = legs[(i + 1) % 3][0].lerp(legs[(i + 1) % 3][1], t)
			var p2: Vector3 = legs[(i + 1) % 3][0].lerp(legs[(i + 1) % 3][1], t + 0.2 if t < 0.8 else t)
			root.add_child(_strut(p0, p1, 0.012, steel))
			if t < 0.8:
				root.add_child(_strut(p0, p2, 0.01, steel))
	# the anemometer: three cups on arms, a bit askew; and the vane, stuck pointing east
	var top := Vector3(0, gy + h, 0)
	root.add_child(_cyl(0.025, 0.6, top + Vector3(0, 0.3, 0), steel))
	var cup := _mat(Color(0.75, 0.74, 0.7), 0.6, 0.3)
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.5
		var tip := top + Vector3(cos(a) * 0.38, 0.6, sin(a) * 0.38)
		root.add_child(_strut(top + Vector3(0, 0.6, 0), tip, 0.008, steel))
		root.add_child(_cyl(0.06, 0.09, tip, cup, Vector3(0, a, PI * 0.5), 8, 0.02))
	root.add_child(_strut(top + Vector3(-0.5, 0.35, 0), top + Vector3(0.45, 0.35, 0), 0.01, steel))
	root.add_child(_box(Vector3(0.02, 0.22, 0.28), top + Vector3(-0.48, 0.35, 0), cup, Vector3(0, PI * 0.5, 0)))
	# the instrument screen: a white louvred box on four legs, paint flaking
	var white := _mat(Color(0.82, 0.8, 0.74))
	var sx := -2.6
	var sz := 1.4
	var sy := _g(sx, sz)
	for dx in [-0.3, 0.3]:
		for dz in [-0.25, 0.25]:
			root.add_child(_box(Vector3(0.05, 1.1, 0.05), Vector3(sx + dx, sy + 0.5, sz + dz), white))
	root.add_child(_box(Vector3(0.7, 0.5, 0.6), Vector3(sx, sy + 1.3, sz), white))
	for k in 5:
		root.add_child(_box(Vector3(0.72, 0.015, 0.06), Vector3(sx, sy + 1.1 + k * 0.1, sz + 0.31), white, Vector3(0.6, 0, 0)))
	root.add_child(_box(Vector3(0.85, 0.04, 0.75), Vector3(sx, sy + 1.58, sz), white, Vector3(0, 0, 0.12)))
	# the gauge tank: a rusted drum on a stand
	var rust := _mat(Color(0.45, 0.25, 0.14), 0.85, 0.2)
	var tx := 1.8
	var tz := 2.2
	var ty := _g(tx, tz)
	root.add_child(_cyl(0.45, 0.9, Vector3(tx, ty + 0.75, tz), rust, Vector3.ZERO, 12))
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.78
		root.add_child(_box(Vector3(0.06, 0.4, 0.06), Vector3(tx + cos(a) * 0.35, ty + 0.18, tz + sin(a) * 0.35), steel))
	# Tobias's lean-to: three Haven duty-locker panels (the vault's blue-grey, stencilled 12) against a cross pole
	var panel := _mat(Color(0.32, 0.4, 0.5), 0.7, 0.35)
	var lx := -2.4
	var lz := 2.6
	var ly := _g(lx, lz)
	var pole := _mat(Color(0.36, 0.28, 0.2))
	root.add_child(_box(Vector3(0.08, 1.3, 0.08), Vector3(lx - 1.0, ly + 0.6, lz - 0.5), pole))
	root.add_child(_box(Vector3(0.08, 1.3, 0.08), Vector3(lx + 1.0, ly + 0.6, lz - 0.5), pole))
	root.add_child(_box(Vector3(2.2, 0.07, 0.07), Vector3(lx, ly + 1.25, lz - 0.5), pole))
	for k in 3:
		var px := lx - 0.7 + k * 0.7
		var tilt := 0.85 if k != 2 else 1.25
		root.add_child(_box(Vector3(0.66, 0.02, 1.5), Vector3(px, ly + 0.62 if k != 2 else ly + 0.35, lz + 0.05 if k != 2 else lz + 0.25), panel, Vector3(tilt, 0, 0.05 * float(k - 1))))
	# his stencil, on the middle panel
	root.add_child(_box(Vector3(0.18, 0.004, 0.24), Vector3(lx, ly + 0.66, lz + 0.03), _mat(Color(0.85, 0.7, 0.2)), Vector3(0.85, 0, 0)))
	# the cairn, and a tin cup on it
	var stone := _mat(Color(0.5, 0.47, 0.43))
	var cx := -0.8
	var cz := 3.8
	var cy := _g(cx, cz)
	var n := 0
	for ring in [[6, 0.45, 0.0], [5, 0.32, 0.18], [3, 0.18, 0.34], [1, 0.0, 0.48]]:
		for i in int(ring[0]):
			var a := TAU * float(i) / float(ring[0]) + float(n) * 0.37
			root.add_child(_box(Vector3(0.24, 0.17, 0.2), Vector3(cx + cos(a) * float(ring[1]), cy + 0.08 + float(ring[2]), cz + sin(a) * float(ring[1])), stone, Vector3(0.1, a, 0.08)))
			n += 1
	root.add_child(_cyl(0.045, 0.1, Vector3(cx, cy + 0.66, cz), _mat(Color(0.55, 0.55, 0.52), 0.5, 0.5), Vector3.ZERO, 10))

# the heap of stones over the lunch tin
static func _heap() -> Node3D:
	var root := Node3D.new()
	var stone := _mat(Color(0.46, 0.43, 0.4))
	for i in 7:
		var a := float(i) * 1.7
		var r := 0.1 + float(i % 3) * 0.1
		root.add_child(_box(Vector3(0.22, 0.13, 0.18), Vector3(cos(a) * r, 0.06 + (0.1 if i > 4 else 0.0), sin(a) * r), stone, Vector3(0.1, a, 0.15)))
	return root
