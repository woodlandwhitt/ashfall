# (build 45: "fix Haven... exterior is fubar, redo perfectly and lore accurate") Haven 12's front door, built the way
# the Authority built all its Havens (Haven 7's door in the south-west hills is its sister): the shelter is sixty
# metres down, and all that shows on top is a concrete portal set into an earth berm. A headwall with retaining wings,
# the round opening in a hazard-striped steel ring, the tunnel's ribs running back into the dark, and the great cog
# door itself (steel, toothed, a painted 12) rolled aside on its rail, the way it rolled the morning you came out.
# Ventilation stacks stand up out of the grass on top. The old flat brown box the map was exported with is gone, and
# the roads that ran into the back of it now come round the berm.
#
# Inside is its own place (Game.area "vault"): the door's "Enter Haven 12" loads it.
class_name HavenDoor
extends Node3D

const AT := Vector3(0.0, 0.0, 234.0)     # the headwall's face, middle, at the foot (y is the ground's)
const MOUND := Vector2(0.0, 253.0)        # the berm's middle
const MR := Vector2(27.0, 21.0)           # and its half-widths
const PEAK := 9.6
const BASE_Y := 1.5                       # the apron's level (the ground the camp stands on)
const OPEN_X := 3.0                       # the opening's middle, along the headwall
const OR := 3.2                           # the opening's radius

# the berm: level with the headwall's coping right behind it, falling away to the sides and the back; its front edge
# is the headwall, then recedes along the wings
static func front_z(x: float) -> float:
	return AT.z + 0.5 + maxf(0.0, absf(x) - 11.0) * 0.6

static func berm(x: float, z: float) -> float:
	if z < front_z(x):
		return 0.0
	var fx := 1.0 - smoothstep(13.0, 27.0, absf(x))
	var fz := 1.0 - smoothstep(256.0, 284.0, z)
	return PEAK * fx * fz

# the berm raised over the shelter's head and the apron levelled in front of it, before anything is built
static func carve(g) -> void:
	var hm: PackedFloat32Array = g.hm
	for z in range(int(AT.z - 16.0), 288):
		for x in range(-31, 32):
			var ix := x - int(g.x0)
			var iz := z - int(g.z0)
			if ix < 0 or iz < 0 or ix >= g.hw or iz >= g.hd:
				continue
			var i: int = iz * g.hw + ix
			var h: float = hm[i]
			if float(z) < AT.z + 0.5 and float(z) >= AT.z - 14.0 and absf(float(x)) < 16.0:
				var t := (1.0 - smoothstep(11.0, 16.0, absf(float(x)))) * smoothstep(AT.z - 14.0, AT.z - 10.0, float(z))
				h = lerpf(h, BASE_Y, t)
			var add := berm(float(x), float(z))
			hm[i] = maxf(h, BASE_Y + add) if add > 0.05 else h
	g.hm = hm

# the old export's box and its door frame: their solids taken out of the region (their places kept, far below), and
# their faces cut out of the map's meshes
static func clear_old(g) -> void:
	var sols: Array = g.region.solids
	for i in sols.size():
		var s: Array = sols[i]
		if float(s[0]) >= -17.5 and float(s[1]) <= 17.5 and float(s[2]) >= 231.0 and float(s[3]) <= 253.0 and float(s[5]) > 6.0:
			sols[i] = [s[0], s[1], s[2], s[3], -500.0, -499.0]
	# the door's point stands in front of the opening
	for p in g.region.get("points", []):
		if String(p.get("id", "")) == "haven":
			p.x = OPEN_X

const OLD_BOX := AABB(Vector3(-17.6, -1.0, 231.0), Vector3(35.2, 17.0, 22.5))

var kit
func build() -> void:
	name = "HavenDoor"
	var y0 := Game.height(AT.x, AT.z - 2.0)
	position = Vector3(AT.x, y0, AT.z)
	kit = Frontier.Kit.new()
	_headwall()
	_ring()
	_tunnel()
	_cog_door()
	_wings()
	_apron()
	_stacks()
	var n := Node3D.new()
	n.name = "Portal"
	add_child(n)
	kit.commit(n)
	# the name over the door, stencilled on the band the way the Authority lettered all of them
	Signs.board(self, "HAVEN 12", Vector3(OPEN_X, 8.05, -0.2), 6.0, "painted", 12, PI)

# local: x along the headwall, y up from the apron, z into the berm (the face at z 0, the camp out at -z)
func _headwall() -> void:
	var H := 9.0
	var hw := 11.0
	var ox := OPEN_X
	var half := OR + 0.1
	# either side of the opening, and over it; a deeper plinth and a coping along the top
	kit.box("concrete", Vector3((-hw + ox - half) * 0.5, H * 0.5, 1.6), Vector3(ox - half + hw, H, 3.2), 2)
	kit.box("concrete", Vector3((hw + ox + half) * 0.5, H * 0.5, 1.6), Vector3(hw - ox - half, H, 3.2), 2)
	kit.box("concrete", Vector3(ox, (2.0 * half + H) * 0.5, 1.6), Vector3(2.0 * half, H - 2.0 * half, 3.2), 2)
	kit.box("concrete_dk", Vector3(0, H + 0.2, 1.4), Vector3(hw * 2.0 + 0.6, 0.4, 3.6), 0)
	kit.box("concrete_dk", Vector3(0, 0.35, -0.12), Vector3(hw * 2.0 + 0.2, 0.7, 0.3), 0)
	# the lettering band, and the pilasters that frame the bays
	kit.box("concrete_dk", Vector3(ox, 8.05, -0.08), Vector3(7.6, 1.1, 0.2), 0)
	for px in [-hw + 0.5, ox - 5.4, ox + 5.4, hw - 0.5]:
		kit.box("concrete_dk", Vector3(px, H * 0.5, -0.15), Vector3(0.8, H, 0.4), 0)
	# weathering: rust runs from the coping, a stain where the water comes down
	for k in 7:
		var sx := -hw + 1.5 + k * 3.1
		kit.box("rust", Vector3(sx, H - 1.2 - fmod(k * 0.7, 1.2), -0.02), Vector3(0.18, 2.0 + fmod(k * 0.9, 1.4), 0.02), 0)
	# the intercom and the keypad by the opening, a lamp over it, the Authority's gear stamped beside the name
	kit.box("metal_dk", Vector3(ox + OR + 1.6, 1.5, -0.12), Vector3(0.5, 0.75, 0.15), 0)
	kit.box("red", Vector3(ox + OR + 1.6, 1.68, -0.21), Vector3(0.14, 0.14, 0.02), 0)
	for k in 3:
		kit.box("dark", Vector3(ox + OR + 1.6, 1.4 - k * 0.12, -0.21), Vector3(0.3, 0.06, 0.02), 0)
	kit.box("metal_dk", Vector3(ox, OR + 1.45, -0.5), Vector3(0.9, 0.18, 0.7), 0)
	kit.box("warm", Vector3(ox, OR + 1.34, -0.6), Vector3(0.6, 0.04, 0.4), 0)
	kit.lamps.append([Vector3(ox, OR + 1.1, -1.4), Color(1.0, 0.82, 0.55), 12.0])
	kit.cyl("ochre", Vector3(ox - 4.6, 8.05, -0.2), 0.48, 0.48, 0.04, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("concrete_dk", Vector3(ox - 4.6, 8.05, -0.23), 0.3, 0.3, 0.04, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 8:
		var a := k * TAU / 8.0
		kit.box("ochre", Vector3(ox - 4.6 + cos(a) * 0.55, 8.05 + sin(a) * 0.55, -0.2), Vector3(0.16, 0.16, 0.04), 0, Basis(Vector3.BACK, a))

# the steel ring round the opening, striped in hazard paint, covering the headwall's square cut
func _ring() -> void:
	var n := 36
	for k in n:
		var a := (k + 0.5) * TAU / n
		var r := OR + 0.75
		var c := Vector3(OPEN_X + cos(a) * r, OR + 0.1 + sin(a) * r, -0.3)
		kit.box("ochre" if (k / 2) % 2 == 0 else "dark", c, Vector3(2.0 * PI * r / n + 0.04, 1.55, 0.6), 0, Basis(Vector3.BACK, a + PI * 0.5))
	# a thin bright lip on the inner edge, where the door seats
	for k in n:
		var a := (k + 0.5) * TAU / n
		var c := Vector3(OPEN_X + cos(a) * (OR + 0.02), OR + 0.1 + sin(a) * (OR + 0.02), 0.05)
		kit.box("metal", c, Vector3(2.0 * PI * OR / n + 0.03, 0.12, 0.5), 0, Basis(Vector3.BACK, a + PI * 0.5))

# the tunnel back into the berm: ribbed steel, a floor grating, a light or two, and the dark at the end of it
func _tunnel() -> void:
	var L := 9.0
	var n := 20
	for k in n:
		var a := (k + 0.5) * TAU / n
		var c := Vector3(OPEN_X + cos(a) * (OR + 0.05), OR + 0.1 + sin(a) * (OR + 0.05), L * 0.5 + 0.3)
		kit.box("metal_dk", c, Vector3(2.0 * PI * OR / n + 0.06, 0.1, L), 0, Basis(Vector3.BACK, a + PI * 0.5))
	for rz in [1.4, 3.6, 5.8, 8.0]:
		for k in n:
			var a := (k + 0.5) * TAU / n
			var c := Vector3(OPEN_X + cos(a) * (OR - 0.12), OR + 0.1 + sin(a) * (OR - 0.12), rz)
			kit.box("metal", c, Vector3(2.0 * PI * OR / n + 0.06, 0.22, 0.25), 0, Basis(Vector3.BACK, a + PI * 0.5))
	kit.box("metal_dk", Vector3(OPEN_X, 0.32, L * 0.5 + 0.3), Vector3(4.6, 0.1, L), 0)
	for k in 10:
		kit.box("dark", Vector3(OPEN_X, 0.38, 0.8 + k * 0.85), Vector3(4.4, 0.02, 0.06), 0)
	# the inner door at the far end: shut, with its own wheel
	kit.cyl("steel_blue", Vector3(OPEN_X, OR + 0.1, L + 0.1), OR, OR, 0.3, 24, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("metal_dk", Vector3(OPEN_X, OR + 0.1, L - 0.08), 0.9, 0.9, 0.08, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 4:
		kit.box("metal_dk", Vector3(OPEN_X, OR + 0.1, L - 0.14), Vector3(2.6, 0.12, 0.06), 0, Basis(Vector3.BACK, k * PI * 0.25))
	kit.lamps.append([Vector3(OPEN_X, OR + 2.4, 4.0), Color(0.75, 0.95, 0.85), 7.0])
	kit.box("glow", Vector3(OPEN_X, OR + 2.95, 4.0), Vector3(0.9, 0.05, 0.2), 0)
	# nobody walks in: the door's own point takes you down (and the tunnel's mouth is shut to the body)
	kit.shape(Vector3(OPEN_X, OR, 1.2), Vector3(2.0 * OR, 2.0 * OR, 0.4))

# the great door, rolled aside on its rail: steel, toothed, its number painted on it
func _cog_door() -> void:
	var cx := OPEN_X - 9.0     # rolled to the left as you face it (local -x is the viewer's right)
	var cy := OR + 0.1
	var R := OR + 0.35
	var z := -1.1
	kit.cyl("metal", Vector3(cx, cy, z), R, R, 1.2, 32, 2, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("metal_dk", Vector3(cx, cy, z - 0.62), R - 0.5, R - 0.5, 0.04, 32, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("metal", Vector3(cx, cy, z - 0.66), 0.9, 0.9, 0.06, 20, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 16:
		var a := k * TAU / 16.0
		kit.box("metal_dk", Vector3(cx + cos(a) * (R + 0.18), cy + sin(a) * (R + 0.18), z), Vector3(0.6, 0.5, 1.0), 0, Basis(Vector3.BACK, a))
	# the bolts round its face
	for k in 24:
		var a := k * TAU / 24.0
		kit.box("dark", Vector3(cx + cos(a) * (R - 0.25), cy + sin(a) * (R - 0.25), z - 0.63), Vector3(0.12, 0.12, 0.04), 0)
	# 1 2, in ochre, the Authority's way: a block one, a seven-segment two (as read from the apron: the viewer's
	# right is local -x)
	var dz := z - 0.67
	kit.box("ochre", Vector3(cx + 0.75, cy, dz), Vector3(0.28, 2.4, 0.02), 0)
	kit.box("ochre", Vector3(cx + 0.95, cy + 0.95, dz), Vector3(0.4, 0.24, 0.02), 0, Basis(Vector3.BACK, -0.6))
	var x2 := cx - 0.55
	kit.box("ochre", Vector3(x2, cy + 1.1, dz), Vector3(1.0, 0.26, 0.02), 0)
	kit.box("ochre", Vector3(x2 - 0.5, cy + 0.55, dz), Vector3(0.26, 1.1, 0.02), 0)
	kit.box("ochre", Vector3(x2, cy, dz), Vector3(1.0, 0.26, 0.02), 0)
	kit.box("ochre", Vector3(x2 + 0.5, cy - 0.55, dz), Vector3(0.26, 1.1, 0.02), 0)
	kit.box("ochre", Vector3(x2, cy - 1.1, dz), Vector3(1.0, 0.26, 0.02), 0)
	# the rail it rolls on, and the chocks
	kit.box("metal_dk", Vector3(OPEN_X - 4.5, 0.14, z), Vector3(14.0, 0.28, 0.5), 0)
	kit.box("metal", Vector3(OPEN_X - 4.5, 0.3, z), Vector3(14.0, 0.06, 0.18), 0)
	for e in [OPEN_X + 2.6, OPEN_X - 11.4]:
		kit.box("ochre", Vector3(e, 0.4, z), Vector3(0.4, 0.5, 0.7), 0)

# the retaining wings along the berm's receding front edge, each step as high as the earth behind it
func _wings() -> void:
	var ang := atan(0.6)
	for sd in [-1.0, 1.0]:
		for k in 6:
			var xa := 11.0 + k * 2.4
			var xm := xa + 1.2
			var h := maxf(0.7, berm(xm, front_z(xm) + 0.6) + 0.35)
			var bz := front_z(xm) - AT.z - 0.3
			kit.box("concrete", Vector3(sd * xm, h * 0.5, bz), Vector3(2.8, h, 0.6), 2, Basis(Vector3.UP, -sd * ang))
			kit.box("concrete_dk", Vector3(sd * xm, h + 0.08, bz), Vector3(2.85, 0.16, 0.7), 0, Basis(Vector3.UP, -sd * ang))

# the apron: poured concrete with its parking lines and a drain, a pair of floodlights on poles, a guard rail
func _apron() -> void:
	kit.box("concrete", Vector3(0, 0.06, -6.0), Vector3(22.0, 0.12, 12.0), 0)
	for k in 9:
		kit.box("ochre", Vector3(-10.0 + k * 2.5, 0.125, -9.0), Vector3(0.12, 0.01, 4.0), 0)
	kit.box("ochre", Vector3(OPEN_X, 0.125, -3.2), Vector3(7.0, 0.01, 0.15), 0)
	kit.box("ochre", Vector3(OPEN_X, 0.125, -0.9), Vector3(7.0, 0.01, 0.15), 0)
	kit.box("dark", Vector3(0, 0.13, -11.6), Vector3(20.0, 0.01, 0.35), 0)
	for sd in [-1.0, 1.0]:
		var px: float = 12.5 * sd
		kit.pole("metal_dk", Vector3(px, 0.0, -9.5), Vector3(px, 7.0, -9.5), 0.12)
		kit.box("metal_dk", Vector3(px - sd * 0.5, 7.0, -9.3), Vector3(1.4, 0.35, 0.5), 0, Basis(Vector3.RIGHT, 0.5))
		kit.box("warm", Vector3(px - sd * 0.5, 6.85, -9.15), Vector3(1.1, 0.05, 0.3), 0, Basis(Vector3.RIGHT, 0.5))
		kit.lamps.append([Vector3(px - sd * 0.8, 6.4, -8.0), Color(1.0, 0.88, 0.7), 16.0])
		kit.shape(Vector3(px, 3.5, -9.5), Vector3(0.3, 7.0, 0.3))

# the shelter breathes through stacks on top of the berm
func _stacks() -> void:
	for e in [[-9.0, 246.0, 0.55], [8.5, 251.0, 0.7], [-2.0, 262.0, 0.45]]:
		var wx := float(e[0])
		var wz := float(e[1])
		var gy := Game.height(wx, wz) - position.y
		var lp := Vector3(wx, gy, wz - AT.z)
		var r := float(e[2])
		kit.cyl("metal_dk", lp + Vector3(0, -0.3, 0), r, r, 2.6, 16, 2)
		kit.cyl("metal", lp + Vector3(0, 2.3, 0), r + 0.35, r + 0.35, 0.12, 16, 0)
		kit.cyl("metal_dk", lp + Vector3(0, 2.05, 0), r + 0.1, r + 0.1, 0.25, 16, 0)
		kit.box("concrete_dk", lp + Vector3(0, 0.05, 0), Vector3(r * 2.8, 0.3, r * 2.8), 0)
