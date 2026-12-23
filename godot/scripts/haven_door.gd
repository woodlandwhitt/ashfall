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

# (build 104: "see photo to fix things at haven 12") the ground is a grid of metre squares, and the earth went from the
# apron to its full height within the square the wing walls stand in: its slope came out through their faces in spikes.
# It starts climbing this far back now, inside the walls, which are as deep as that (the old headwall is already)
const BACK := 1.65

# the painted roads go round the berm, and the pool that lay on its back slope is out behind it (data/mask.png,
# tools/terrain/haven_roads.py)
const POOL_WAS := Vector2(-8.65, 262.88)
const POOL := Vector2(-4.0, 300.0)

# concrete: nothing grows through the apron, the headwall and its wings (tufts stood in the air over the coping)
static func paved(x: float, z: float) -> bool:
	if absf(x) < 11.4 and z > AT.z - 12.4 and z < AT.z + 3.6:
		return true
	return absf(x) < 26.2 and z > front_z(x) - 1.0 and z < front_z(x) + 2.6

static func berm(x: float, z: float) -> float:
	if z < front_z(x) + BACK:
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
			# (and the feet of the wings stand on the level the apron's on, not on whatever rolls up to them)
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
	for p in g.region.get("pools", []):
		if Vector2(float(p.x), float(p.z)).distance_to(POOL_WAS) < 1.0:
			p.x = POOL.x
			p.z = POOL.y
			p.y = g.height(POOL.x, POOL.y)

const OLD_BOX := AABB(Vector3(-17.6, -1.0, 231.0), Vector3(35.2, 17.0, 22.5))

var kit
static var inst: HavenDoor
var cog: Node3D
var cog_body: AnimatableBody3D
var beacons: Array = []
var beacon_t := -1.0
var closing_watch := false
var watch_t := 0.0
const DOOR_Z := -1.1
const OPEN_DX := -9.0       # how far it rolls aside (local x) to clear the opening
const DOOR_R := OR + 0.35
func build() -> void:
	name = "HavenDoor"
	inst = self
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
	# (build 104: on a raised parapet over the opening; on the old band the door's own ring stood in front of it)
	var nl := Label3D.new()
	nl.text = "HAVEN 12"
	nl.font = load("res://fonts/stardos-stencil.woff2")
	nl.font_size = 96
	nl.outline_size = 0
	nl.pixel_size = 0.0125
	nl.modulate = Color(0.86, 0.72, 0.42)
	nl.shaded = true
	nl.double_sided = false
	nl.rotation.y = PI
	nl.position = Vector3(OPEN_X + 0.55, 10.14, -0.178)
	add_child(nl)
	# (build 53: "have the vault door close behind you") the door is its own piece now, and rolls: open while you come
	# out, then shut behind you once you've walked clear; open again when you go back in
	_build_cog()
	_build_beacons()
	var just_out: bool = Game.flags.has("hd_out")
	Game.flags.erase("hd_out")
	_set_door(1.0 if just_out else 0.0)
	closing_watch = just_out

# 0 shut across the opening, 1 rolled aside: the door turns as it goes, the way a wheel does on its rail
var door_k := 0.0
func _set_door(k: float) -> void:
	door_k = k
	var x := OPEN_X + OPEN_DX * k
	cog.position = Vector3(x, OR + 0.1, DOOR_Z)
	cog.rotation.z = (OPEN_DX * k) / DOOR_R

func roll(open: bool, secs := 3.2) -> void:
	var to := 1.0 if open else 0.0
	if absf(door_k - to) < 0.01:
		return
	Sfx.play_at("o_bigdoor", global_position + Vector3(OPEN_X, 2.0, -2.0), 2.0, 0.8)
	beacon_t = secs + 0.6
	var tw := create_tween()
	tw.tween_method(_set_door, door_k, to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	Sfx.play_at("k_metal_click", global_position + Vector3(OPEN_X, 1.0, -2.0), 4.0, 0.5)

func _process(d: float) -> void:
	if beacon_t > 0.0:
		beacon_t -= d
		for b in beacons:
			(b[0] as OmniLight3D).light_energy = 2.2 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012 + float(b[1])))
			(b[2] as Node3D).rotation.y += d * 9.0
		if beacon_t <= 0.0:
			for b in beacons:
				(b[0] as OmniLight3D).light_energy = 0.0
	# shut behind you, once you're clear of it (or after a while, if you stand and watch)
	if closing_watch and Game.player:
		watch_t += d
		var lp: Vector3 = to_local(Game.player.global_position)
		if watch_t > 2.5 and (lp.z < -6.0 or Vector2(lp.x - OPEN_X, lp.z).length() > 7.0 or watch_t > 9.0):
			closing_watch = false
			roll(false)

func _build_cog() -> void:
	var save = kit
	kit = Frontier.Kit.new()
	var R := DOOR_R
	kit.cyl("metal", Vector3(0, 0, 0), R, R, 1.2, 32, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("metal_dk", Vector3(0, 0, -0.62), R - 0.5, R - 0.5, 0.04, 32, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("metal", Vector3(0, 0, -0.66), 0.9, 0.9, 0.06, 20, 0, Basis(Vector3.RIGHT, PI * 0.5))
	# a ring of rivets, a weld seam, a rust bloom low down where the rain sits
	for k in 16:
		var a := k * TAU / 16.0
		kit.box("metal_dk", Vector3(cos(a) * (R + 0.18), sin(a) * (R + 0.18), 0), Vector3(0.6, 0.5, 1.0), 0, Basis(Vector3.BACK, a))
	for k in 24:
		var a := k * TAU / 24.0
		kit.box("dark", Vector3(cos(a) * (R - 0.25), sin(a) * (R - 0.25), -0.63), Vector3(0.12, 0.12, 0.04), 0)
	for k in 5:
		kit.box("rust", Vector3(-1.4 + k * 0.7, -R + 0.9 + fmod(k * 0.37, 0.4), -0.625), Vector3(0.5, 0.7 + fmod(k * 0.5, 0.6), 0.02), 0)
	# 1 2, in ochre, the Authority's way (as read from the apron: the viewer's right is local -x)
	var dz := -0.67
	kit.box("ochre", Vector3(0.75, 0, dz), Vector3(0.28, 2.4, 0.02), 0)
	kit.box("ochre", Vector3(0.95, 0.95, dz), Vector3(0.4, 0.24, 0.02), 0, Basis(Vector3.BACK, -0.6))
	var x2 := -0.55
	kit.box("ochre", Vector3(x2, 1.1, dz), Vector3(1.0, 0.26, 0.02), 0)
	kit.box("ochre", Vector3(x2 - 0.5, 0.55, dz), Vector3(0.26, 1.1, 0.02), 0)
	kit.box("ochre", Vector3(x2, 0, dz), Vector3(1.0, 0.26, 0.02), 0)
	kit.box("ochre", Vector3(x2 + 0.5, -0.55, dz), Vector3(0.26, 1.1, 0.02), 0)
	kit.box("ochre", Vector3(x2, -1.1, dz), Vector3(1.0, 0.26, 0.02), 0)
	cog = Node3D.new()
	cog.name = "CogDoor"
	add_child(cog)
	kit.commit(cog)
	kit = save
	cog_body = AnimatableBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = R
	cyl.height = 1.2
	cs.shape = cyl
	cs.rotation.x = PI * 0.5
	cog_body.add_child(cs)
	cog.add_child(cog_body)

# two caged amber beacons on the headwall either side of the ring: they turn while the door moves
func _build_beacons() -> void:
	for sx in [-1.0, 1.0]:
		var at := Vector3(OPEN_X + sx * (OR + 2.0), OR + 2.6, -0.35)
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.16
		bm.bottom_radius = 0.2
		bm.height = 0.12
		base.mesh = bm
		base.material_override = Frontier._mat("metal_dk")
		add_child(base)
		base.position = at
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		dome.mesh = sm
		var dmm := StandardMaterial3D.new()
		dmm.albedo_color = Color(1.0, 0.6, 0.1)
		dmm.emission_enabled = true
		dmm.emission = Color(1.0, 0.5, 0.05)
		dmm.emission_energy_multiplier = 0.6
		dome.material_override = dmm
		add_child(dome)
		dome.position = at + Vector3(0, 0.14, 0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.15)
		l.light_energy = 0.0
		l.omni_range = 7.0
		l.set_meta("keep", true)
		add_child(l)
		l.position = at + Vector3(0, 0.1, -0.6)
		beacons.append([l, sx * 1.7, dome])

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
	kit.box("concrete", Vector3(ox, 10.05, 1.1), Vector3(9.4, 1.9, 2.4), 2)
	kit.box("concrete_dk", Vector3(ox, 11.08, 1.1), Vector3(9.8, 0.24, 2.8), 0)
	kit.box("concrete_dk", Vector3(ox, 10.14, -0.12), Vector3(8.8, 1.7, 0.1), 0)
	for e in [-1.0, 1.0]:
		kit.box("concrete", Vector3(ox + e * 5.3, 9.65, 1.1), Vector3(1.2, 1.1, 2.0), 0)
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
	kit.cyl("ochre", Vector3(ox - 3.75, 10.14, -0.2), 0.42, 0.48, 0.04, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
	kit.cyl("concrete_dk", Vector3(ox - 3.75, 10.14, -0.23), 0.26, 0.3, 0.04, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 8:
		var a := k * TAU / 8.0
		kit.box("ochre", Vector3(ox - 3.75 + cos(a) * 0.48, 10.14 + sin(a) * 0.48, -0.2), Vector3(0.14, 0.14, 0.04), 0, Basis(Vector3.BACK, a))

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
	# (the door itself is _build_cog's, a piece of its own that rolls)
	var z := DOOR_Z
	# the rail it rolls on, sunk in a channel in the apron, and the chocks at either end of its travel
	kit.box("concrete_dk", Vector3(OPEN_X - 4.0, 0.02, z), Vector3(17.6, 0.06, 0.9), 0)
	kit.box("metal_dk", Vector3(OPEN_X - 4.0, 0.1, z), Vector3(17.2, 0.16, 0.5), 0)
	kit.box("metal", Vector3(OPEN_X - 4.0, 0.2, z), Vector3(17.2, 0.05, 0.18), 0)
	for e in [OPEN_X + 4.4, OPEN_X - 12.6]:
		kit.box("ochre", Vector3(e, 0.35, z), Vector3(0.4, 0.5, 0.8), 0)
		kit.box("dark", Vector3(e, 0.35, z - 0.41), Vector3(0.42, 0.12, 0.02), 0)
	# the drive housing on the wall beside the opening, its gear train behind a grille, and the hydraulic ram that
	# shoves the door off its seat
	var hx := OPEN_X + OR + 3.2
	kit.box("metal_dk", Vector3(hx, 0.9, -0.55), Vector3(1.3, 1.8, 0.9), 2)
	for k in 5:
		kit.box("dark", Vector3(hx, 0.45 + k * 0.28, -1.01), Vector3(1.0, 0.06, 0.02), 0)
	kit.box("ochre", Vector3(hx, 1.86, -0.55), Vector3(1.34, 0.08, 0.94), 0)
	# hazard chevrons down the edges of the travel, on the apron
	for k in 8:
		kit.box("ochre" if k % 2 == 0 else "dark", Vector3(OPEN_X - 12.0 + k * 2.1, 0.125, z - 0.75), Vector3(1.0, 0.01, 0.25), 0, Basis(Vector3.UP, 0.6))

# the retaining wings along the berm's receding front edge, each step as high as the earth behind it
func _wings() -> void:
	var ang := atan(0.6)
	for sd in [-1.0, 1.0]:
		for k in 6:
			var xa := 11.0 + k * 2.4
			var xm := xa + 1.2
			# (build 104) as high as the earth at its inner end, where that's highest, and as deep as the earth takes to
			# climb: the ground's own slope is inside it
			var h := minf(9.3, maxf(0.7, berm(xa - 0.2, front_z(xa) + BACK + 0.5) + 0.3))
			var bz := front_z(xm) - AT.z - 0.3
			var bs := Basis(Vector3.UP, -sd * ang)
			var dp := 3.4
			var c := Vector3(sd * xm, 0, bz) + bs * Vector3(0, 0, dp * 0.5 - 0.3)
			var foot := minf(0.0, minf(Game.height(sd * xa, front_z(xa) - 1.0), Game.height(sd * (xa + 2.4), front_z(xa + 2.4) - 1.0)) - position.y) - 0.5
			kit.box("concrete", Vector3(c.x, (h + foot) * 0.5, c.z), Vector3(2.85, h - foot, dp), 2, bs)
			kit.box("concrete_dk", Vector3(sd * xm, h + 0.08, bz) + bs * Vector3(0, 0, 0.12), Vector3(2.9, 0.16, 0.95), 0, bs)
			# a plinth along the foot and a joint between one pour and the next, rust under the coping
			kit.box("concrete_dk", Vector3(sd * xm, 0.16, bz) + bs * Vector3(0, 0, -0.36), Vector3(2.85, 0.32, 0.14), 0, bs)
			kit.box("concrete_dk", Vector3(sd * xm, h * 0.5, bz) + bs * Vector3(sd * 1.38, 0, -0.32), Vector3(0.07, h, 0.05), 0, bs)
			if h > 2.0:
				kit.box("rust", Vector3(sd * xm, h - 0.75, bz) + bs * Vector3(-0.6 + fmod(k * 0.83, 1.2), 0, -0.312), Vector3(0.14, 1.1 + fmod(k * 0.6, 0.7), 0.02), 0, bs)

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
