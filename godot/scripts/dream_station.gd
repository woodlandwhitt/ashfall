# Union Station, lived in (build 111). The great hall was fine stone round eighty metres of bare floor with five benches on
# it. It has a compass laid in the marble, an information booth under the clock, a newsstand and a flower seller, a lunch
# counter along the east wall, bootblack's chairs, telephone booths, brass rails for the queue, palms, a weighing machine,
# people's luggage and the porters' barrows, banners for the Fair, and the noon sun coming down through the platform
# windows. The platform has its lamps, benches, barrows and clock.
class_name DreamStation

const DARK := "mahogany"
const LUG := ["enam_brown", "hide", "enam_green", "enam_navy", "enam_red", "door_rail"]

# a trunk (big) or a suitcase, its corners and catches brass
static func case_(k: Frontier.Kit, p: Vector3, sz: Vector3, yaw: float, m: String, big := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	var c := p + Vector3(0, sz.y * 0.5, 0)
	k.box(m, c, sz, 0, b)
	k.box(DARK, c + Vector3(0, sz.y * 0.18, 0), Vector3(sz.x + 0.008, 0.014, sz.z + 0.008), 0, b)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			k.box("brass", c + b * Vector3(sx * (sz.x * 0.5 - 0.03), sy * (sz.y * 0.5 - 0.03), 0), Vector3(0.07, 0.07, sz.z + 0.014), 0, b)
		if big:
			k.box("oak", c + b * Vector3(sx * sz.x * 0.24, 0, 0), Vector3(0.05, sz.y + 0.016, sz.z + 0.016), 0, b)
		else:
			k.box("brass", c + b * Vector3(sx * sz.x * 0.28, sz.y * 0.18, sz.z * 0.5), Vector3(0.04, 0.06, 0.02), 0, b)
	if big:
		k.box("brass", c + b * Vector3(0, sz.y * 0.18, sz.z * 0.5), Vector3(0.1, 0.12, 0.025), 0, b)
	else:
		for sx: float in [-0.07, 0.07]:
			k.box(DARK, c + b * Vector3(sx, sz.y * 0.5 + 0.02, 0), Vector3(0.02, 0.05, 0.025), 0, b)
		k.box(DARK, c + b * Vector3(0, sz.y * 0.5 + 0.045, 0), Vector3(0.16, 0.022, 0.03), 0, b)

static func heap(k: Frontier.Kit, p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	case_(k, p, Vector3(0.95, 0.55, 0.52), yaw, LUG[r.randi() % LUG.size()], true)
	case_(k, p + b * Vector3(0.05, 0.55, 0), Vector3(0.62, 0.2, 0.42), yaw + r.randf_range(-0.2, 0.2), LUG[r.randi() % LUG.size()])
	case_(k, p + b * Vector3(0.78, 0, 0.08), Vector3(0.56, 0.4, 0.19), yaw + r.randf_range(0.7, 1.5), LUG[r.randi() % LUG.size()])
	# a hat box on top of it, tied with ribbon
	k.cyl(["enam_cream", "enam_red", "enam_navy"][r.randi() % 3], p + b * Vector3(-0.1, 0.75, 0), 0.17, 0.17, 0.17, 16, 0)
	k.cyl("cloth_white", p + b * Vector3(-0.1, 0.88, 0), 0.178, 0.178, 0.045, 16, 0)
	k.shape(p + b * Vector3(0.1, 0.4, 0), Vector3(1.3, 0.8, 0.6), b)

# a porter's barrow: four wheels, a slatted bed, a bow of iron at each end
static func barrow(k: Frontier.Kit, p: Vector3, yaw: float, r: RandomNumberGenerator, load := true) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in 7:
		k.box("oak", p + b * Vector3(-0.96 + i * 0.32, 0.56, 0), Vector3(0.27, 0.045, 0.98), 0, b)
	for s: float in [-0.44, 0.44]:
		k.box("enam_green", p + b * Vector3(0, 0.5, s), Vector3(2.2, 0.1, 0.07), 0, b)
	for x: float in [-0.75, 0.75]:
		DreamFacade._rod(k, p + b * Vector3(x, 0.26, -0.5), p + b * Vector3(x, 0.26, 0.5), 0.022, "black", 6)
		for s: float in [-0.5, 0.5]:
			DreamLife.spoked_wheel(k, "black", "enam_red", p + b * Vector3(x, 0.26, s), 0.26, b, 8, 0.05)
			DreamFacade._rod(k, p + b * Vector3(x, 0.26, s * 0.88), p + b * Vector3(x, 0.5, s * 0.88), 0.025, "black", 5)
	for x: float in [-1.08, 1.08]:
		for s: float in [-0.4, 0.4]:
			DreamFacade._rod(k, p + b * Vector3(x, 0.5, s), p + b * Vector3(x, 1.25, s * 0.9), 0.018, "black", 6)
		DreamFacade._rod(k, p + b * Vector3(x, 1.25, -0.36), p + b * Vector3(x, 1.25, 0.36), 0.018, "black", 6)
		DreamFacade._rod(k, p + b * Vector3(x, 0.9, -0.38), p + b * Vector3(x, 0.9, 0.38), 0.012, "black", 5)
	if load:
		case_(k, p + b * Vector3(-0.5, 0.585, 0.05), Vector3(0.95, 0.56, 0.55), yaw, LUG[r.randi() % 6], true)
		case_(k, p + b * Vector3(0.42, 0.585, 0.12), Vector3(0.72, 0.44, 0.24), yaw + 0.1, LUG[r.randi() % 6])
		case_(k, p + b * Vector3(0.45, 0.585, -0.22), Vector3(0.6, 0.38, 0.2), yaw - 0.08, LUG[r.randi() % 6])
		case_(k, p + b * Vector3(-0.45, 1.145, 0.0), Vector3(0.66, 0.2, 0.44), yaw + 0.25, LUG[r.randi() % 6])
	k.shape(p + Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.05), b)

static func post(k: Frontier.Kit, p: Vector3) -> void:
	k.lathe(p, Basis(), [[0.16, 0.0, "brass"], [0.17, 0.02, "brass"], [0.05, 0.06, "brass"], [0.024, 0.12, "brass"], [0.024, 0.86, "brass"], [0.04, 0.89, "brass"], [0.05, 0.94, "brass"], [0.03, 0.985, "brass"], [0.0, 0.995, "brass"]], 12)
static func rope(k: Frontier.Kit, a: Vector3, b: Vector3, m := "cloth_red") -> void:
	var was := a
	for i in range(1, 9):
		var t := i / 8.0
		var q := a.lerp(b, t) - Vector3(0, 0.2 * 4.0 * t * (1.0 - t), 0)
		DreamFacade._rod(k, was, q, 0.02, m, 6)
		was = q

static func hall(dream: Dream, k: Frontier.Kit, x0: float, x1: float, zs: float, zn: float, h: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1923
	var Y := 0.1
	# ---- the compass in the floor, where the ways through the hall cross
	var q := QuadMesh.new()
	q.size = Vector2(9.6, 9.6)
	q.orientation = PlaneMesh.FACE_Y
	var rose := MeshInstance3D.new()
	rose.name = "Compass"
	rose.mesh = q
	var rm := ShaderMaterial.new()
	rm.shader = load("res://scripts/compass.gdshader")
	rose.material_override = rm
	rose.position = Vector3(4000, Y + 0.004, -136.4)
	rose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rose.visibility_range_end = 60.0
	dream.add_child(rose)
	# ---- the information booth on it: a round counter of oak, brass on top, a lamp to each side
	var c := Vector3(4000, Y, -136.4)
	k.lathe(c, Basis(), [[1.62, 0.0, DARK], [1.62, 0.14, DARK], [1.52, 0.16, "oak"], [1.52, 0.9, "oak"], [1.6, 0.94, DARK], [1.72, 1.02, DARK], [1.74, 1.07, "limestone"], [1.2, 1.075, "limestone"], [1.18, 1.0, DARK], [1.18, 0.0, DARK]], 32)
	for i in 16:
		var a := i * TAU / 16.0
		k.box(DARK, c + Vector3(cos(a) * 1.53, 0.53, sin(a) * 1.53), Vector3(0.05, 0.72, 0.07), 0, Basis(Vector3.UP, -a + PI * 0.5))
	for i in 4:
		var a := i * TAU / 4.0 + PI * 0.25
		var p := c + Vector3(cos(a) * 1.44, 1.07, sin(a) * 1.44)
		k.lathe(p, Basis(), [[0.09, 0.0, "brass"], [0.03, 0.03, "brass"], [0.022, 0.3, "brass"], [0.05, 0.32, "brass"]], 10)
		k.lathe(p + Vector3(0, 0.3, 0), Basis(), [[0.2, 0.0, "enam_green"], [0.16, 0.09, "enam_green"], [0.05, 0.14, "enam_green"], [0.0, 0.15, "brass"]], 14)
		k.lathe(p + Vector3(0, 0.3, 0), Basis(), [[0.0, 0.02, "warm"], [0.15, 0.03, "warm"], [0.0, 0.06, "warm"]], 10)
		# timetables in their racks
		var a2 := a + PI * 0.25
		for j in 4:
			k.box(["enam_red", "enam_cream", "enam_navy", "enam_green"][j], c + Vector3(cos(a2 + (j - 1.5) * 0.09) * 1.42, 1.17, sin(a2 + (j - 1.5) * 0.09) * 1.42), Vector3(0.1, 0.2, 0.025), 0, Basis(Vector3.UP, -a2 + PI * 0.5) * Basis(Vector3.RIGHT, 0.2))
	for s: float in [0.0, PI]:
		Dream.label(dream, "INFORMATION", c + Vector3(0, 0.55, 1.6 if s == 0.0 else -1.6), 40, Color(0.92, 0.78, 0.42), s).outline_size = 0
	k.shape(c + Vector3(0, 0.55, 0), Vector3(3.2, 1.1, 2.2))
	k.shape(c + Vector3(0, 0.55, 0), Vector3(2.2, 1.1, 3.2))
	# ---- the newsstand, against the front wall: a striped roof, papers on its front, tins and sweets behind
	var n := Vector3(3984.0, Y, -131.4)
	k.box(DARK, n + Vector3(0, 0.5, -0.9), Vector3(3.6, 1.0, 0.6), 2)
	k.box("oak", n + Vector3(0, 1.03, -0.95), Vector3(3.8, 0.06, 0.8), 0)
	for sx: float in [-1.78, 1.78]:
		k.box(DARK, n + Vector3(sx, 1.3, 0.1), Vector3(0.1, 2.6, 2.5), 2)
	k.box(DARK, n + Vector3(0, 1.3, 1.3), Vector3(3.6, 2.6, 0.08), 2)
	k.box(DARK, n + Vector3(0, 2.66, 0.1), Vector3(3.9, 0.14, 2.7), 0)
	for i in 12:
		k.box("enam_red" if i % 2 == 0 else "enam_cream", n + Vector3(-1.8 + (i + 0.5) * 0.3, 2.62, -1.62), Vector3(0.3, 0.02, 0.78), 0, Basis(Vector3.RIGHT, -0.38))
		k.box("enam_red" if i % 2 == 0 else "enam_cream", n + Vector3(-1.8 + (i + 0.5) * 0.3, 2.39, -1.98), Vector3(0.3, 0.17, 0.015), 0)
	k.box("enam_navy", n + Vector3(0, 2.95, -1.18), Vector3(3.4, 0.42, 0.08), 0)
	var nl := Dream.label(dream, "NEWS · CIGARS · SWEETS", n + Vector3(0, 2.95, -1.23), 58, Color(0.95, 0.82, 0.45), PI)
	nl.outline_size = 0
	for sy: float in [1.35, 1.75, 2.15]:
		k.box("oak", n + Vector3(0, sy - 0.02, 1.08), Vector3(3.4, 0.03, 0.36), 0)
		DreamFit.shelf(k, "GROCER" if sy > 1.4 else "BOOKS", ["enam_red", "enam_cream", "enam_green", "ochre", "enam_navy"], n + Vector3(0, sy, 1.06), 3.2, Vector3(0, 0, -1), r)
	for i in 6:
		# the papers, folded, in stacks and hung over the front
		var px := -1.45 + i * 0.58
		for j in 3 + i % 3:
			k.box("cream", n + Vector3(px + r.randf_range(-0.01, 0.01), 1.075 + j * 0.03, -1.05), Vector3(0.42, 0.028, 0.3), 0, Basis(Vector3.UP, r.randf_range(-0.05, 0.05)))
		k.box("cream", n + Vector3(px, 0.72, -1.225), Vector3(0.44, 0.5, 0.012), 0)
		for j in 5:
			k.box("black", n + Vector3(px + (0.0 if j == 0 else (-0.1 if j % 2 else 0.1)), 0.92 - (j + 1) / 2 * 0.13, -1.233), Vector3(0.36 if j == 0 else 0.15, 0.035 if j == 0 else 0.09, 0.003), 0)
	k.lamps.append([n + Vector3(0, 2.4, -0.2), Color(1.0, 0.8, 0.52), 3.6])
	# ---- the flower seller's stand, the other side of the arch
	var f := Vector3(4014.5, Y, -131.2)
	for t in 3:
		k.box("enam_green", f + Vector3(0, 0.22 + t * 0.24, 0.5 - (2 - t) * 0.42 - 0.2), Vector3(3.2, 0.44 + t * 0.48, 0.42), 2)
		for i in 7:
			var p := f + Vector3(-1.35 + i * 0.45, 0.46 + t * 0.48, 0.5 - (2 - t) * 0.42 - 0.2)
			k.lathe(p, Basis(), [[0.09, 0.0, "metal"], [0.13, 0.24, "metal"], [0.12, 0.25, "metal"], [0.0, 0.2, "black"]], 10)
			var fk := dream.flora_kit(p)
			var col: Color = DreamFlora.REDS[(i * 3 + t * 5) % DreamFlora.REDS.size()]
			for g in 6:
				DreamFlora.plant(fk, p + Vector3(r.randf_range(-0.06, 0.06), 0.16, r.randf_range(-0.06, 0.06)), (i + t) % 4, col, r.randf_range(0.26, 0.4), r, 1)
	var fl := Dream.label(dream, "FLOWERS  10¢", f + Vector3(0, 0.24, -0.76), 46, Color(0.95, 0.9, 0.72), PI)
	fl.outline_size = 0
	# ---- the lunch counter down the east wall
	var lx := x1 - 3.3
	k.box(DARK, Vector3(lx, Y + 0.5, -144.0), Vector3(0.6, 1.0, 10.0), 2)
	k.box("limestone", Vector3(lx - 0.05, Y + 1.03, -144.0), Vector3(0.95, 0.07, 10.3), 0)
	k.box("brass", Vector3(lx - 0.54, Y + 1.03, -144.0), Vector3(0.02, 0.05, 10.3), 0)
	DreamFacade._rod(k, Vector3(lx - 0.5, Y + 0.2, -149.0), Vector3(lx - 0.5, Y + 0.2, -139.0), 0.028, "brass", 6)
	for i in 9:
		var p := Vector3(lx - 1.0, Y, -148.0 + i * 1.0)
		k.lathe(p, Basis(), [[0.19, 0.0, "brass"], [0.18, 0.03, "brass"], [0.035, 0.07, "brass"], [0.035, 0.66, "brass"], [0.17, 0.68, "brass"], [0.19, 0.7, "cloth_red"], [0.19, 0.76, "cloth_red"], [0.14, 0.79, "cloth_red"], [0.0, 0.79, "cloth_red"]], 14)
		if i % 2 == 0:
			var t := Vector3(lx - 0.15, Y + 1.065, p.z + 0.1)
			k.lathe(t, Basis(), [[0.06, 0.0, "enam_white"], [0.12, 0.015, "enam_white"], [0.0, 0.01, "enam_white"]], 14)
			k.lathe(t + Vector3(0, 0.012, 0), Basis(), [[0.025, 0.0, "enam_white"], [0.045, 0.05, "enam_white"], [0.04, 0.052, "enam_white"], [0.0, 0.04, "earth"]], 12)
		else:
			k.lathe(Vector3(lx + 0.1, Y + 1.065, p.z), Basis(), [[0.13, 0.0, "enam_white"], [0.03, 0.02, "enam_white"], [0.03, 0.12, "enam_white"], [0.17, 0.14, "enam_white"], [0.17, 0.15, "enam_white"]], 16)
			for g in 5:
				var a := g * TAU / 5.0
				k.lathe(Vector3(lx + 0.1 + cos(a) * 0.09, Y + 1.215, p.z + sin(a) * 0.09), Basis(), [[0.04, 0.0, "ochre"], [0.05, 0.025, "ochre"], [0.03, 0.05, "enam_cream"], [0.0, 0.055, "enam_cream"]], 8)
	k.box(DARK, Vector3(x1 - 0.95, Y + 0.45, -144.0), Vector3(0.6, 0.9, 10.0), 2)
	k.box("oak", Vector3(x1 - 0.95, Y + 0.92, -144.0), Vector3(0.66, 0.05, 10.1), 0)
	k.box("enam_cream", Vector3(x1 - 0.66, Y + 1.9, -144.0), Vector3(0.05, 1.9, 10.0), 0)
	for sy: float in [1.75, 2.25]:
		k.box("oak", Vector3(x1 - 0.83, Y + sy, -144.0), Vector3(0.3, 0.04, 9.8), 0)
		DreamFit.shelf(k, "SODA" if sy > 2.0 else "GROCER", ["enam_green", "ochre", "enam_cream", "enam_red", "enam_brown"], Vector3(x1 - 0.85, Y + sy + 0.02, -144.0), 9.4, Vector3(-1, 0, 0), r)
	for z: float in [-147.4, -141.4]:
		# the coffee urns, copper, with their taps
		var u := Vector3(x1 - 0.98, Y + 0.945, z)
		k.lathe(u, Basis(), [[0.2, 0.0, "brass"], [0.18, 0.05, "brass"], [0.21, 0.09, "brass"], [0.21, 0.5, "brass"], [0.15, 0.6, "brass"], [0.05, 0.66, "brass"], [0.03, 0.72, "black"], [0.0, 0.73, "black"]], 18)
		DreamFacade._rod(k, u + Vector3(-0.2, 0.16, 0), u + Vector3(-0.29, 0.14, 0), 0.015, "brass", 6)
		k.box("black", u + Vector3(-0.28, 0.18, 0), Vector3(0.02, 0.06, 0.02), 0)
	var ll := Dream.label(dream, "LUNCH · COFFEE 5¢ · PIE", Vector3(x1 - 0.62, Y + 3.02, -144.0), 72, Color(0.9, 0.74, 0.38), -PI * 0.5)
	ll.outline_size = 0
	for z: float in [-147.5, -144.0, -140.5]:
		if z == -144.0:
			k.lamps.append([Vector3(lx + 0.4, 3.2, z), Color(1.0, 0.8, 0.55), 7.0])
		DreamFacade._rod(k, Vector3(lx, 2.75, z), Vector3(lx, h - 0.3, z), 0.012, "brass", 5)
		k.lathe(Vector3(lx, 2.45, z), Basis(), [[0.0, 0.0, "warm"], [0.12, 0.03, "warm"], [0.16, 0.12, "warm"], [0.1, 0.24, "warm"], [0.05, 0.27, "brass"], [0.04, 0.32, "brass"]], 14)
	# ---- the bootblack's: two chairs up on a step, against the west columns
	var s0 := Vector3(x0 + 2.0, Y, -138.6)
	k.box(DARK, s0 + Vector3(0, 0.22, 0), Vector3(1.5, 0.44, 2.9), 2)
	k.box("oak", s0 + Vector3(0, 0.45, 0), Vector3(1.56, 0.04, 2.96), 0)
	for z: float in [-0.7, 0.7]:
		DreamFit.armchair(k, s0 + Vector3(-0.1, 0.46, z), PI * 0.5, "cloth_red" if z < 0.0 else "hide")
		for e: float in [-0.12, 0.12]:
			k.lathe(s0 + Vector3(0.62, 0.47, z + e), Basis(), [[0.05, 0.0, "brass"], [0.02, 0.03, "brass"], [0.02, 0.2, "brass"], [0.04, 0.22, "brass"]], 8)
			k.box("brass", s0 + Vector3(0.62, 0.7, z + e), Vector3(0.24, 0.02, 0.08), 0, Basis(Vector3.BACK, 0.25))
	k.box("enam_green", s0 + Vector3(-0.72, 2.0, 0), Vector3(0.05, 0.4, 2.4), 0)
	Dream.label(dream, "SHOE SHINE  5¢", s0 + Vector3(-0.68, 2.0, 0), 58, Color(0.95, 0.85, 0.55), PI * 0.5).outline_size = 0
	# ---- telephone booths, three, oak and glass, by the east door to the trains
	for i in 3:
		var b := Vector3(4033.6 + i * 1.25, Y, zn + 1.2)
		k.box(DARK, b + Vector3(0, 0.05, 0), Vector3(1.2, 0.1, 1.1), 0)
		k.box(DARK, b + Vector3(0, 2.35, 0), Vector3(1.24, 0.3, 1.16), 0)
		k.box(DARK, b + Vector3(0, 1.2, -0.5), Vector3(1.2, 2.3, 0.06), 2)
		for sx: float in [-0.57, 0.57]:
			k.box(DARK, b + Vector3(sx, 1.2, 0), Vector3(0.06, 2.3, 1.1), 2)
		k.box("oak", b + Vector3(0, 0.55, 0.52), Vector3(1.08, 0.9, 0.04), 0)
		k.box("oak", b + Vector3(0, 0.55, 0.545), Vector3(0.7, 0.6, 0.02), 0)
		k.box("shopglass", b + Vector3(0, 1.6, 0.52), Vector3(1.0, 1.1, 0.015), 0)
		for sx: float in [-0.5, 0.0, 0.5]:
			k.box("oak", b + Vector3(sx, 1.6, 0.52), Vector3(0.05, 1.15, 0.045), 0)
		k.box("warm", b + Vector3(0, 2.35, 0.585), Vector3(0.8, 0.16, 0.01), 0)
		var tl := Dream.label(dream, "TELEPHONE", b + Vector3(0, 2.35, 0.595), 26, Color(0.12, 0.08, 0.05), 0.0)
		tl.outline_size = 0
		# the telephone on its back wall
		k.box("oak", b + Vector3(0, 1.45, -0.42), Vector3(0.24, 0.42, 0.12), 0)
		k.lathe(b + Vector3(0, 1.48, -0.36), Basis(Vector3.RIGHT, PI * 0.5), [[0.02, 0.0, "black"], [0.02, 0.1, "black"], [0.045, 0.14, "black"], [0.0, 0.12, "black"]], 10)
		k.shape(b + Vector3(0, 1.2, 0), Vector3(1.24, 2.4, 1.15))
	# ---- the queue for tickets, between brass posts
	for i in 6:
		post(k, Vector3(3958.0 + i * 2.8, Y, -153.4))
		if i:
			rope(k, Vector3(3958.0 + (i - 1) * 2.8, Y + 0.88, -153.4), Vector3(3958.0 + i * 2.8, Y + 0.88, -153.4))
	# ---- palms at the feet of the columns, spittoons, a weighing machine, a drinking fountain
	for i in 6:
		var cx := x0 + 10.0 + i * 14.0
		for z: float in [-137.0, -151.0]:
			if (i + int(z)) % 2 == 0:
				DreamFit.palm(k, Vector3(cx + 1.05, Y, z + 0.2), dream.flora_kit(Vector3(cx, 0, z)), r)
			else:
				k.lathe(Vector3(cx + 0.95, Y, z + 0.25), Basis(), [[0.13, 0.0, "brass"], [0.17, 0.08, "brass"], [0.13, 0.17, "brass"], [0.08, 0.2, "brass"], [0.17, 0.27, "brass"], [0.07, 0.22, "black"], [0.0, 0.2, "black"]], 16)
	var w := Vector3(3994.9, Y, zn + 1.1)
	k.box("enam_red", w + Vector3(0, 0.08, 0.1), Vector3(0.5, 0.16, 0.7), 0)
	k.box("metal", w + Vector3(0, 0.17, 0.2), Vector3(0.38, 0.02, 0.4), 0)
	k.box("enam_red", w + Vector3(0, 0.85, -0.14), Vector3(0.24, 1.4, 0.2), 2)
	k.cyl("enam_red", w + Vector3(0, 1.72, -0.24), 0.3, 0.3, 0.2, 26, 0, Basis(Vector3.RIGHT, PI * 0.5))
	k.cyl("enam_white", w + Vector3(0, 1.72, -0.03), 0.25, 0.25, 0.012, 26, 0, Basis(Vector3.RIGHT, PI * 0.5))
	k.box("black", w + Vector3(0.05, 1.78, -0.012), Vector3(0.012, 0.2, 0.006), 0, Basis(Vector3.BACK, -0.7))
	Dream.label(dream, "YOUR WEIGHT\nAND FATE  1¢", w + Vector3(0, 1.62, -0.014), 13, Color(0.4, 0.05, 0.05), 0.0).outline_size = 0
	var d := Vector3(4005.0, Y, zn + 1.0)
	k.lathe(d, Basis(), [[0.24, 0.0, "limestone"], [0.22, 0.08, "limestone"], [0.11, 0.16, "limestone"], [0.1, 0.62, "limestone"], [0.16, 0.7, "limestone"], [0.31, 0.82, "limestone"], [0.32, 0.88, "limestone"], [0.27, 0.86, "limestone"], [0.0, 0.8, "limestone"]], 20)
	DreamFacade._rod(k, d + Vector3(0, 0.8, 0), d + Vector3(0, 0.97, 0), 0.02, "brass", 8)
	k.shape(d + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5))
	# ---- people's things, and the porters'
	# (clear of the three ways through from the trains to the arch: b57test walks them)
	for e in [[3976.2, -141.7, 0.2], [3994.4, -141.6, -0.4], [4019.2, -152.8, 0.9], [3989.5, -158.6, 0.05], [4027.0, -133.6, 0.1], [3966.4, -146.6, 1.2]]:
		heap(k, Vector3(e[0], Y, e[1]), e[2], r)
	barrow(k, Vector3(3979.6, Y, -156.6), 0.15, r)
	barrow(k, Vector3(4010.6, Y, -156.9), -0.1, r, false)
	# ---- brass strips either side of the way through
	for s: float in [-1.0, 1.0]:
		k.box("brass", Vector3(4000 + s * 5.6, Y + 0.002, -144.0), Vector3(0.05, 0.01, 30.0), 0)
	# ---- banners for the Fair, hung between the columns
	for i in 5:
		var bx := x0 + 17.0 + i * 14.0
		for z: float in [-137.0, -151.0]:
			var m: String = ["enam_navy", "enam_red", "enam_green", "enam_red", "enam_navy"][i]
			DreamFacade._rod(k, Vector3(bx - 1.0, h - 3.2, z), Vector3(bx + 1.0, h - 3.2, z), 0.03, "brass", 6)
			for sx: float in [-0.9, 0.9]:
				DreamFacade._rod(k, Vector3(bx + sx, h - 3.2, z), Vector3(bx + sx * 0.6, h - 0.3, z), 0.012, "brass", 4)
			k.box(m, Vector3(bx, h - 5.0, z), Vector3(1.7, 3.5, 0.02), 0)
			for t in 3:
				k.box(m, Vector3(bx - 0.566 + t * 0.566, h - 6.95, z), Vector3(0.4, 0.4, 0.019), 0, Basis(Vector3.BACK, PI * 0.25))
			k.box("ochre", Vector3(bx, h - 3.6, z), Vector3(1.72, 0.09, 0.026), 0)
			k.box("ochre", Vector3(bx, h - 6.4, z), Vector3(1.72, 0.09, 0.026), 0)
			for yaw: float in [0.0, PI]:
				Dream.label(dream, "HARBOR\nFAIR\n1923", Vector3(bx, h - 5.0, z + (0.03 if yaw == 0.0 else -0.03)), 74, Color(0.93, 0.8, 0.48), yaw).outline_size = 0
	# ---- the noon sun, down through the windows over the platform
	var sun := Basis.from_euler(Vector3(deg_to_rad(-48.0), deg_to_rad(-150.0), 0)).z.normalized()
	var way := -sun
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := SurfaceTool.new()
	lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [3961.6, 3970.6, 3979.0, 3992.5, 4007.5, 4035.6]:
		var o := Vector3(x, 7.9, zn + 0.75)
		for j in 3:
			var q0 := o + Vector3(lerpf(-1.4, 1.4, j / 2.0), 0, 0)
			var top := 3.2 - 0.7 * pow(absf(lerpf(-1.0, 1.0, j / 2.0)), 2.0)
			_slice(st, q0 - Vector3(0, 3.3, 0), q0 + Vector3(0, top, 0))
		for j in 2:
			var q0 := o + Vector3(0, -1.6 + j * 3.2, 0)
			_slice(st, q0 - Vector3(1.8, 0, 0), q0 + Vector3(1.8, 0, 0))
		# where it lands: the window's own shape, panes and all
		var P: Array = []
		for e: Vector2 in [Vector2(-2, -3.6), Vector2(2, -3.6), Vector2(2, 3.6), Vector2(-2, 3.6)]:
			var p := o + Vector3(e.x, e.y, 0)
			p += way * ((p.y - Y - 0.012) / -way.y)
			P.append([p, Vector2(e.x / 4.0 + 0.5, e.y / 7.2 + 0.5)])
		for j: int in [0, 1, 2, 0, 2, 3]:
			lit.set_uv(P[j][1])
			lit.add_vertex(P[j][0])
	var sh := MeshInstance3D.new()
	sh.name = "Sunbeams"
	sh.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/shaft.gdshader")
	sm.set_shader_parameter("floor_y", Y)
	sm.set_shader_parameter("dir", way)
	sm.set_shader_parameter("col", Vector3(6.0, 5.2, 3.9))
	sh.material_override = sm
	sh.custom_aabb = AABB(Vector3(x0, 0, zn), Vector3(x1 - x0, h, 20.0))
	var lm := MeshInstance3D.new()
	lm.name = "Sunlit"
	lm.mesh = lit.commit()
	var m2 := ShaderMaterial.new()
	m2.shader = load("res://scripts/sunpatch.gdshader")
	lm.material_override = m2
	for e: MeshInstance3D in [sh, lm]:
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.add_to_group("dream_sunbeam")
		e.visibility_range_end = 70.0
		dream.add_child(e)

static func _slice(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	for q in [[a, 0.0, 0.0], [b, 0.0, 1.0], [b, 1.0, 1.0], [a, 0.0, 0.0], [b, 1.0, 1.0], [a, 1.0, 0.0]]:
		st.set_uv(Vector2(q[1], q[2]))
		st.add_vertex(q[0])

static func platform(dream: Dream, k: Frontier.Kit) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var Y := 0.1
	# under the canopy: iron brackets springing from each post, purlins, boards, a globe between each pair
	for i in 13:
		k.box("enam_cream", Vector3(4000, 4.98, -161.0 - i * 1.1), Vector3(120, 0.04, 1.06), 0)
	for i in 7:
		var x := 3946.0 + i * 18.0
		for z: float in [-164.0, -174.0]:
			k.lathe(Vector3(x, 0.1, z), Basis(), [[0.24, 0.0, "enam_green"], [0.24, 0.3, "enam_green"], [0.17, 0.36, "enam_green"], [0.15, 0.4, "enam_green"], [0.13, 3.6, "enam_green"], [0.2, 3.7, "enam_green"], [0.24, 3.86, "enam_green"], [0.18, 3.9, "enam_green"], [0.18, 4.95, "enam_green"]], 14)
			for s: float in [-1.0, 1.0]:
				var was := Vector3(x + s * 0.16, 3.4, z)
				for t in range(1, 8):
					var a := t / 7.0 * PI * 0.5
					var q := Vector3(x + s * (0.16 + (1.0 - cos(a)) * 1.7), 3.4 + sin(a) * 1.5, z)
					DreamFacade._rod(k, was, q, 0.04, "enam_green", 6)
					was = q
				k.cyl("enam_green", Vector3(x + s * 0.62, 4.42, z - 0.02), 0.26, 0.26, 0.04, 14, 0, Basis(Vector3.RIGHT, PI * 0.5))
		k.box("enam_green", Vector3(x, 4.84, -168.5), Vector3(0.16, 0.24, 15.0), 0)
		if i < 6:          # (they aren't lit, at noon: globes only)
			var lx := x + 9.0
			for z: float in [-165.6, -172.6]:
				DreamFacade._rod(k, Vector3(lx, 4.95, z), Vector3(lx, 4.15, z), 0.02, "black", 6)
				k.lathe(Vector3(lx, 3.72, z), Basis(), [[0.0, 0.0, "warm"], [0.13, 0.04, "warm"], [0.19, 0.17, "warm"], [0.15, 0.32, "warm"], [0.08, 0.38, "enam_green"], [0.1, 0.42, "enam_green"], [0.03, 0.46, "enam_green"]], 14)
	for z: float in [-160.9, -164.0, -174.0, -175.0]:
		k.box("enam_green", Vector3(4000, 4.9, z), Vector3(120, 0.14, 0.12), 0)
	# the edge of it: a valance of boards, each cut to a point
	for i in 300:
		k.box("enam_cream" if i % 2 else "enam_green", Vector3(3940.2 + i * 0.4, 4.82 - (0.05 if i % 2 else 0.0), -175.16), Vector3(0.38, 0.42, 0.03), 0)
	# the white line at the edge, and a sign over each door
	k.box("enam_white", Vector3(4000, 0.104, -175.2), Vector3(120, 0.008, 0.12), 0)
	for e in [[3985.0, "WAITING ROOM"], [4000.0, "TICKETS · TRAINS"], [4015.0, "TELEPHONES · LUNCH"]]:
		k.box("enam_navy", Vector3(e[0], 4.2, -160.62), Vector3(3.4, 0.42, 0.06), 0)
		Dream.label(dream, e[1], Vector3(e[0], 4.2, -160.67), 50, Color(0.95, 0.9, 0.75), PI).outline_size = 0
	# benches along the wall, barrows, trunks, milk churns, mail
	for x: float in [3954.0, 3962.5, 3977.0, 3992.5, 4007.5, 4024.0, 4040.0]:
		for i in 4:
			k.box("oak", Vector3(x, Y + 0.44, -161.35 - i * 0.12), Vector3(2.2, 0.03, 0.1), 0)
		for i in 3:
			k.box("oak", Vector3(x, Y + 0.6 + i * 0.13, -161.18 + i * 0.02), Vector3(2.2, 0.1, 0.03), 0)
		for sx: float in [-0.95, 0.95]:
			k.box("black", Vector3(x + sx, Y + 0.22, -161.55), Vector3(0.05, 0.44, 0.44), 0)
			k.box("black", Vector3(x + sx, Y + 0.66, -161.2), Vector3(0.05, 0.5, 0.05), 0)
		k.shape(Vector3(x, Y + 0.3, -161.5), Vector3(2.2, 0.6, 0.5))
	for e in [[3968.0, -165.2, 0.08], [4031.5, -164.9, -0.1], [4049.5, -166.2, 1.5]]:
		barrow(k, Vector3(e[0], Y, e[1]), e[2], r)
	for e in [[3981.0, -172.6, 0.4], [4019.6, -164.9, 1.1], [3951.4, -172.2, -0.3]]:
		heap(k, Vector3(e[0], Y, e[1]), e[2], r)
	for i in 7:
		var p := Vector3(4036.6 + (i % 4) * 0.42, Y, -171.8 - (i / 4) * 0.42)
		k.lathe(p, Basis(), [[0.17, 0.0, "metal"], [0.18, 0.05, "metal"], [0.18, 0.42, "metal"], [0.1, 0.56, "metal"], [0.11, 0.62, "metal"], [0.13, 0.64, "metal"], [0.0, 0.67, "metal"]], 14)
	k.shape(Vector3(4037.2, Y + 0.35, -172.0), Vector3(1.8, 0.7, 0.9))
	# the platform's clock, a face each way along it, on an iron arm
	var c := Vector3(4000.0, 3.9, -168.4)
	k.cyl("enam_green", c + Vector3(-0.14, 0, 0), 0.55, 0.55, 0.28, 28, 0, Basis(Vector3.BACK, -PI * 0.5))
	DreamFacade._rod(k, c + Vector3(0, 0.5, 0), Vector3(4000.0, 4.95, -168.4), 0.04, "enam_green", 8)
	for s: float in [-1.0, 1.0]:
		dream._clock(c + Vector3(s * 0.16, 0, 0), 0.46, s * PI * 0.5)
