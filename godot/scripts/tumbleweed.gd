extends Node3D
class_name Tumbleweeds
# build 28: tumbleweeds. Balls of dead brush, twig by twig, that the wind rolls across open ground: a couple on a
# still day, a stream of them in a dust storm. They come in upwind out of sight, bounce and spin with the ground,
# catch on whatever's in their way and shake loose, and are let go once they're well past you.
# (They replace the blowing-dust cards, which drew as hard brown discs on phones' GPUs.)

const MAX := 7
var main
var atmos
var weeds: Array = []        # [{node, r, vel, ang, axis, ph, stuck}]
var meshes: Array = []
var mat: ShaderMaterial
var t_spawn := 0.0
var q: PhysicsRayQueryParameters3D

func setup(m, a) -> void:
	main = m
	atmos = a
	name = "Tumbleweeds"
	mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/tumbleweed.gdshader")
	for i in 3:
		meshes.append(_ball(1000 + i * 77))
	q = PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1

# a ball of twigs: arcs of thin three-sided stems wound round a hollow core, densest at the outside
static func _arc(st: SurfaceTool, pts: Array, th: float, col: Color) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dv := (b - a).normalized()
		var s1 := dv.cross(Vector3.UP if absf(dv.y) < 0.9 else Vector3.RIGHT).normalized()
		var s2 := dv.cross(s1)
		var ring: Array = []
		for k in 3:
			var an := TAU * k / 3.0
			ring.append((s1 * cos(an) + s2 * sin(an)) * th)
		for k in 3:
			var r0: Vector3 = ring[k]
			var r1: Vector3 = ring[(k + 1) % 3]
			var c2 := col * (0.85 + 0.15 * float(k))
			c2.a = 1.0
			for v in [a + r0, b + r0, b + r1, a + r0, b + r1, a + r1]:
				st.set_color(c2)
				st.set_normal(((v as Vector3) - (a + b) * 0.5).normalized())
				st.add_vertex(v)

func _ball(sd: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 96:
		var rad := pow(rng.randf_range(0.25, 1.0), 0.5)
		var ax := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var start := ax.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		var len := rng.randf_range(0.7, 1.9)
		var pts: Array = []
		var wob := rng.randf_range(-0.25, 0.25)
		for i in 6:
			var f := float(i) / 5.0
			var p := start.rotated(ax, f * len) * rad * (1.0 + sin(f * 6.0 + k) * 0.08)
			p += ax * wob * f * rad
			pts.append(p)
		var tone := rng.randf()
		var col := Color(0.56, 0.44, 0.29).lerp(Color(0.34, 0.26, 0.17), tone)
		# (the ball is drawn a metre across and scaled down: stems of 1-2 cm come out at 3-5 here)
		_arc(st, pts, rng.randf_range(0.016, 0.03) * (1.5 if rad < 0.5 else 1.0), col)
		# little forks off it
		if rng.randf() < 0.5:
			var p0: Vector3 = pts[rng.randi_range(1, 4)]
			var tip := p0 + (p0.normalized() * 0.12 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.08)
			_arc(st, [p0, p0.lerp(tip, 0.5), tip], 0.013, col * 1.08)
	return st.commit()

func _spawn(pp: Vector3, wd: Vector3) -> void:
	# upwind of you, off to one side or the other, out where you won't see it appear
	var side := wd.cross(Vector3.UP)
	var at := pp - wd * randf_range(28.0, 40.0) + side * randf_range(-22.0, 22.0)
	if OS.get_cmdline_user_args().has("--tumblenear"):      # (for a look at one)
		var fw: Vector3 = -(main.player.cam as Camera3D).global_basis.z
		at = pp + Vector3(fw.x, 0, fw.z).normalized() * (3.0 + weeds.size() * 2.5) + side * (weeds.size() % 2 - 0.5) * 2.0
	var gy := Game.height(at.x, at.z)
	if _blocked(Vector3(at.x, gy + 0.6, at.z), Vector3.UP * 30.0):
		return       # under a roof
	var mi := MeshInstance3D.new()
	mi.mesh = meshes[randi() % meshes.size()]
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var r := randf_range(0.28, 0.48)
	mi.scale = Vector3.ONE * r
	add_child(mi)
	mi.global_position = Vector3(at.x, gy + r, at.z)
	weeds.append({"n": mi, "r": r, "vel": wd * 1.5, "ang": randf() * TAU, "axis": side.normalized(),
		"ph": randf() * TAU, "stuck": 0.0, "hop": 0.0, "vy": 0.0, "basis": Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * TAU)})

# (dev) a few rolling past you now, whatever the wind
func spawn_near(n: int) -> int:
	var pp: Vector3 = main.player.global_position
	var wv := Vector2(1.0, 0.35)
	var wd := Vector3(wv.x, 0, wv.y).normalized()
	var k := 0
	for i in n:
		if weeds.size() >= MAX + 4:
			break
		var side := wd.cross(Vector3.UP)
		var at := pp - wd * randf_range(6.0, 12.0) + side * randf_range(-6.0, 6.0)
		var gy := Game.height(at.x, at.z)
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[randi() % meshes.size()]
		mi.material_override = mat
		var r := randf_range(0.28, 0.48)
		mi.scale = Vector3.ONE * r
		add_child(mi)
		mi.global_position = Vector3(at.x, gy + r, at.z)
		weeds.append({"n": mi, "r": r, "vel": wd * 1.5, "ang": randf() * TAU, "axis": side.normalized(),
			"ph": randf() * TAU, "stuck": 0.0, "hop": 0.0, "vy": 0.0, "basis": Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * TAU)})
		k += 1
	return k

# (build 35) the whole ball swept along its way, not one thin ray from its middle (which went over anything lower
# than the middle of the ball and through anything with no collision of its own): against walls and boxes, the
# drawn pieces of the map, people and loose things
var _sq := PhysicsShapeQueryParameters3D.new()
var _sph := SphereShape3D.new()
func _blocked(from: Vector3, mv: Vector3, r := 0.4) -> bool:
	_sph.radius = r * 0.82
	_sq.shape = _sph
	_sq.transform = Transform3D(Basis(), from + Vector3.UP * r * 0.15)
	_sq.motion = mv
	_sq.collision_mask = 1 | 2 | 4 | Chunks.BLOCK_LAYER | Chunks.VIS_LAYER
	var sp: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	# already touching where it stands (it spawned against something): only refuse moves further in
	if not sp.intersect_shape(_sq, 1).is_empty():
		_sq.transform = Transform3D(Basis(), from + Vector3.UP * r * 0.15 + mv)
		return not sp.intersect_shape(_sq, 1).is_empty() and mv.length() > 0.0
	var fr: PackedFloat32Array = sp.cast_motion(_sq)
	return fr.size() > 0 and fr[0] < 1.0

func tick(dt: float, pp: Vector3, wind: float, haze: float, outdoors: bool) -> void:
	# the wind's way: the way the clouds are going
	var wv := Vector2(1.0, 0.35)
	if atmos and atmos.heavens and atmos.heavens.get("mat") != null:
		var w = (atmos.heavens.mat as ShaderMaterial).get_shader_parameter("wind")
		if w is Vector2:
			wv = w
	var wd := Vector3(wv.x, 0, wv.y).normalized()
	var want := 0
	if wind > 0.6:
		want = 1 + int(clampf((wind - 0.6) * 2.0 + haze * 3.0, 0.0, MAX - 1))
	t_spawn -= dt
	if weeds.size() < want and t_spawn <= 0.0 and outdoors:
		_spawn(pp, wd)
		t_spawn = randf_range(2.0, 7.0) / maxf(wind, 0.5)
	var spd := 1.0 + wind * 1.7
	if OS.get_cmdline_user_args().has("--tumblenear"):
		spd = 0.4
	var i := 0
	while i < weeds.size():
		var w: Dictionary = weeds[i]
		var mi: MeshInstance3D = w.n
		var p := mi.global_position
		var r: float = w.r
		# gusts: each weed on its own beat, faster then slower
		w.ph = float(w.ph) + dt * 0.8
		var gust := 0.65 + 0.55 * (sin(float(w.ph)) * 0.5 + 0.5) + 0.25 * sin(float(w.ph) * 2.7)
		var target := wd * spd * gust
		var vel: Vector3 = w.vel
		vel = vel.lerp(target, clampf(dt * 0.9, 0.0, 1.0))
		# caught on something: it stops, rocks, and in a while the wind takes it round
		var step := vel * dt
		if _blocked(p, step.normalized() * 0.25, r):
			w.stuck = float(w.stuck) + dt
			vel = vel * 0.2 + wd.cross(Vector3.UP) * sin(float(w.ph) * 3.0) * 0.6
			if float(w.stuck) > 4.0:
				vel = wd.cross(Vector3.UP) * (1.0 if fmod(float(w.ph), 2.0) > 1.0 else -1.0) * 1.2
			step = vel * dt
			if _blocked(p, step.normalized() * 0.2, r):
				step = Vector3.ZERO
		else:
			w.stuck = maxf(0.0, float(w.stuck) - dt)
		w.vel = vel
		var np := p + step
		var gy := Game.height(np.x, np.z)
		# bounces: a hop now and then off a bump, falling back with gravity
		w.vy = float(w.vy) - 9.8 * dt
		var y := float(w.hop) + float(w.vy) * dt
		if y <= 0.0:
			y = 0.0
			w.vy = randf_range(0.6, 2.2) * minf(vel.length() / 3.0, 1.4) if randf() < dt * 1.3 else 0.0
		w.hop = y
		mi.global_position = Vector3(np.x, gy + r + y, np.z)
		# roll: turning about the axis across its way, by the ground it covers
		var d := Vector2(step.x, step.z).length()
		if d > 0.0001:
			var ax := Vector3(step.x, 0, step.z).normalized().cross(Vector3.DOWN).normalized()
			w.basis = Basis(ax, d / r) * (w.basis as Basis)
		mi.global_basis = (w.basis as Basis).orthonormalized().scaled(Vector3.ONE * r)
		if Vector2(np.x - pp.x, np.z - pp.z).length() > 60.0:
			mi.queue_free()
			weeds.remove_at(i)
			continue
		i += 1

func clear() -> void:
	for w in weeds:
		(w.n as Node).queue_free()
	weeds.clear()
