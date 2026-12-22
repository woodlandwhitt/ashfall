# (build 73) Shelby and Ian: two snakes who talk, and keep a den east of Haven 12 (tools/story/story73.mjs, Sssweethearts).
# A SnakeBody's tube and sixteen bones in a coat of their own, twice the size of an ash viper, held the way a snake
# holds itself to talk to you: the tail in a loose coil on the ground, the neck risen in an S, the head level. It
# breathes and sways, turns its head to you when you're near (to its partner when you're not), nods along while its
# voice plays, and flicks its tongue. Shelby: dark slate with white diamonds, a mint-green bow and tortoiseshell
# glasses. Ian: sand with black diamonds; the wire-rimmed spectacles Shelby gives him at the end of their quest.
# The chain's root is the head (SnakeBody's b0), so the pose is laid out head first: each bone a direction, the
# joints walked down from the head, then the whole moved so the coil stays put on the ground and only the neck moves.
class_name SnakeFolk
extends SnakeBody

const COATS := {
	"shelby": [Color(0.17, 0.2, 0.23), Color(0.95, 0.95, 0.92), Color(0.84, 0.86, 0.8)],
	"ian": [Color(0.62, 0.5, 0.31), Color(0.05, 0.045, 0.04), Color(0.86, 0.78, 0.6)],
}
const MINT := Color(0.56, 0.9, 0.74)
# the neck's pitch down from the head, bone by bone (radians), then the coil's turn per bone on the ground
const NECK := [0.0, 0.9, 1.4, 1.4, 1.05, 0.45]
const COIL0 := 0.66
const COIL1 := 0.36
# the coil's middle, from the head's joint: the pose is moved so this sits on the model's origin
const MID := Vector3(0.12, 0.0, -0.13)
# the head a little big for the body, the way you'd draw a snake who talks (the neck bone given back its own size)
const HEAD := 1.4

var who := ""
var mirror := 1.0
var npc: Node3D = null            # the townsperson this is the body of (whose voice, whose partner)
var partner_id := ""
var tag: Node3D = null            # the name over their head (on the npc, not scaled with the body)
var tag_y := 0.42
var glasses: Node3D = null
var yaw_off := 0.0
var nod := 0.0
var _rest_pin := Vector3.ZERO
var _glance_t := 0.0

static func make(look: Dictionary, id: String) -> SnakeFolk:
	var s := SnakeFolk.new()
	s.who = String(look.get("snake", id))
	s.palette = COATS.get(s.who, COATS.ian)
	s.mirror = -1.0 if s.who == "shelby" else 1.0
	s.partner_id = String(look.get("partner", ""))
	s.seed = hash(id)
	s.scale = Vector3.ONE * float(look.get("size", 2.1))
	return s

func _ready() -> void:
	super._ready()
	tongue.position = Vector3(0, -0.012, 0.11)
	var ba := tongue.get_parent() as Node3D
	_eyes(ba)
	if who == "shelby":
		_bow(ba)
		glasses = glasses_on(ba, Color(0.32, 0.17, 0.08), 0.6, false)
	else:
		glasses = glasses_on(ba, Color(0.72, 0.58, 0.3), 0.3, true)
		glasses.visible = Game.flags.has("sn_ian_specs")
	_t = randf() * 10.0
	# the coil's place with the head at rest: where it stays
	_rest_pin = _layout(0.0, 0.0, 0.0)[6]

static func _mat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _sphere(p: Node3D, r: float, at: Vector3, mat: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = at
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

# eyes you can meet: dark and glossy, a glint in each, where the viper's painted ones are
func _eyes(ba: Node3D) -> void:
	var dark := _mat(Color(0.05, 0.04, 0.03), 0.15, 0.1)
	var glint := _mat(Color(1, 1, 1), 0.3)
	glint.emission_enabled = true
	glint.emission = Color(1, 1, 1)
	glint.emission_energy_multiplier = 0.6
	for sx in [-1.0, 1.0]:
		var e := _sphere(ba, 0.0155, Vector3(0.056 * sx, 0.024, 0.076), dark, Vector3(0.8, 1.0, 1.0))
		_sphere(e, 0.0045, Vector3(0.006 * sx, 0.007, 0.011), glint)

# the bow: two loops and a knot on top of her head behind the eyes, set a little to one side, and two ribbon ends
func _bow(ba: Node3D) -> void:
	var b := Node3D.new()
	b.name = "Bow"
	ba.add_child(b)
	b.position = Vector3(-0.018, 0.058, 0.03)
	b.rotation = Vector3(-0.25, 0.15, 0.22)
	var m := _mat(MINT, 0.55)
	m.rim_enabled = true
	m.rim = 0.25
	var knot := _mat(MINT.darkened(0.12), 0.55)
	for sx in [-1.0, 1.0]:
		var l := _sphere(b, 0.03, Vector3(0.029 * sx, 0.006, 0), m, Vector3(1.0, 0.62, 0.36))
		l.rotation = Vector3(0, 0, 0.42 * sx)
		var tail := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.042, 0.004)
		tail.mesh = bm
		tail.material_override = knot
		tail.position = Vector3(0.012 * sx, -0.018, -0.004)
		tail.rotation = Vector3(0.3, 0, 0.45 * sx)
		b.add_child(tail)
	_sphere(b, 0.0135, Vector3(0, 0.004, 0.002), knot, Vector3(1.0, 0.9, 0.75))

# glasses: a round rim over each eye, tilted forward the way they'd sit on a face that's all snout, a lens in each,
# a bridge over the snout and the arms back along the head (also the spectacles on the chair's armrest, SnakeDen)
static func glasses_on(ba: Node3D, frame: Color, rough: float, wire: bool) -> Node3D:
	var g := Node3D.new()
	g.name = "Glasses"
	ba.add_child(g)
	var fm := _mat(frame, rough, 0.8 if wire else 0.0)
	var lm := _mat(Color(0.8, 0.92, 1.0, 0.22), 0.05, 0.2)
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tube := 0.0028 if wire else 0.0045
	var rr := 0.024 if wire else 0.026
	for sx in [-1.0, 1.0]:
		var c := Node3D.new()
		g.add_child(c)
		c.position = Vector3(0.05 * sx, 0.036, 0.094)
		# the lens faces forward and a little out and up
		c.basis = Basis.looking_at(Vector3(0.5 * sx, 0.3, 1.0).normalized(), Vector3.UP, true)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rr - tube
		tm.outer_radius = rr + tube
		tm.rings = 20
		tm.ring_segments = 6
		rim.mesh = tm
		rim.material_override = fm
		rim.rotation = Vector3(PI / 2, 0, 0)
		c.add_child(rim)
		var lens := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rr - tube * 0.5
		cm.bottom_radius = rr - tube * 0.5
		cm.height = 0.0015
		cm.radial_segments = 20
		cm.rings = 1
		lens.mesh = cm
		lens.material_override = lm
		lens.rotation = Vector3(PI / 2, 0, 0)
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(lens)
		# the arm, from the rim's outer edge back along the side of the head
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(tube * 1.6, tube * 1.6, 0.085)
		arm.mesh = am
		arm.material_override = fm
		arm.position = Vector3(0.071 * sx, 0.03, 0.045)
		arm.rotation = Vector3(0.12, 0.28 * sx, 0)
		g.add_child(arm)
	var br := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, tube * 1.6, tube * 1.6)
	br.mesh = bm
	br.material_override = fm
	br.position = Vector3(0, 0.05, 0.1)
	g.add_child(br)
	return g

# the joints, head first: each bone a direction (pitch down, heading turned), walked from the head down the neck and
# round the coil. yaw turns the head and neck (most at the head, none past the fourth bone), pitch tips the head,
# breath lifts the neck a little
func _layout(yaw: float, pitch: float, breath: float) -> PackedVector3Array:
	var seg := LENGTH / float(BONES)
	var pts := PackedVector3Array()
	var p := Vector3.ZERO
	pts.append(p)
	var th := 0.0
	for i in BONES:
		var ph := 0.0
		if i < NECK.size():
			ph = float(NECK[i]) * (1.0 - breath * (0.04 if i > 0 else 0.0))
			if i >= 3:
				th += mirror * 0.25
		else:
			var k := float(i - NECK.size()) / float(BONES - NECK.size() - 1)
			th += mirror * lerpf(COIL0, COIL1, k)
		var hy: float = th + (yaw * float([1.0, 0.85, 0.55, 0.25][i]) if i < 4 else 0.0)
		if i == 0:
			ph += pitch
		var d := Vector3(sin(hy) * cos(ph), -sin(ph), -cos(hy) * cos(ph))
		p += d * seg * (HEAD if i == 0 else 1.0)
		pts.append(p)
	return pts

func _process(d: float) -> void:
	if sk == null:
		return
	_t += d
	var gp := global_position
	# (build 103) nobody near enough to see: they hold still
	if Game.player and gp.distance_squared_to(Game.player.global_position) > 3600.0:
		return
	# who to look at: you, close; else, now and then, the other one
	var want := 0.0
	var look_at := Vector3.INF
	if Game.player and gp.distance_to(Game.player.global_position) < 7.5:
		look_at = Game.player.global_position
	else:
		_glance_t -= d
		if _glance_t < -6.0:
			_glance_t = randf_range(4.0, 9.0)
		if _glance_t < 0.0 and npc != null and Game.main:
			for n in Game.main.npcs:
				if is_instance_valid(n) and String(n.id) == partner_id:
					look_at = n.global_position
	if look_at != Vector3.INF:
		var l := global_transform.affine_inverse() * look_at
		want = clampf(atan2(l.x, l.z), -0.75, 0.75)
	yaw_off = lerpf(yaw_off, want + 0.07 * sin(_t * 0.7), 1.0 - exp(-2.5 * d))
	# nodding along to its own voice
	var talking := false
	if npc != null and Game.main and Game.main.speaker == npc and Game.main.voice_player != null and Game.main.voice_player.playing:
		talking = true
	var nod_to := (0.09 * sin(_t * 9.0) + 0.05 * sin(_t * 5.3)) if talking else 0.0
	nod = lerpf(nod, nod_to, 1.0 - exp(-10.0 * d))
	var breath := 0.5 + 0.5 * sin(_t * 1.5)
	var pts := _layout(yaw_off, nod, breath)
	var shift := _rest_pin - pts[6]
	# bone bases: each bone's -Z along its own direction, kept upright
	var prev_b := Basis.IDENTITY
	var up_ref := Vector3.UP
	for i in BONES:
		var dir: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var z := -dir
		var y := (up_ref - z * up_ref.dot(z))
		if y.length() < 0.05:
			y = prev_b.y
		y = y.normalized()
		var x := y.cross(z).normalized()
		var b := Basis(x, y, z)
		if i == 0:
			# (the coil's middle on the origin, its joints at the height the tube was built round)
			sk.set_bone_pose_position(0, pts[0] + shift + Vector3(-MID.x * mirror, R * 0.85 - _rest_pin.y, -MID.z))
			sk.set_bone_pose_rotation(0, b.get_rotation_quaternion())
			sk.set_bone_pose_scale(0, Vector3.ONE * HEAD)
		else:
			sk.set_bone_pose_rotation(i, (prev_b.inverse() * b).get_rotation_quaternion())
			if i == 1:
				sk.set_bone_pose_scale(1, Vector3.ONE / HEAD)
		prev_b = b
	if tongue:
		var fl := fmod(_t + seed % 7, 2.6)
		var out := fl < 0.35
		tongue.scale.z = 1.0 if out and fmod(_t * 14.0, 2.0) < 1.4 else 0.01
	# the name floats over the head, wherever the head has got to
	if tag:
		var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
		tag.global_position = hp + Vector3(0, tag_y + 0.035 * sin(_t * 1.7), 0)
	if glasses and who == "ian":
		glasses.visible = Game.flags.has("sn_ian_specs")
