# Things that break where and how they're hit (build 105). A solid is cut by planes, again and again, each through the
# biggest piece left, more of them near the blow, so no two break alike and the pieces still fit the thing they were:
# each is a body of its own, with its own weight and shape, and faces that weren't there before.
class_name Fracture
extends RefCounted

const LIVE := 70             # pieces at once: past that, the oldest go
static var _pieces: Array = []

# a solid is its faces, each a ring of points
static func box_faces(sz: Vector3) -> Array:
	var h := sz * 0.5
	var p := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	var out: Array = []
	for f in [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]:
		out.append(PackedVector3Array([p[f[0]], p[f[1]], p[f[2]], p[f[3]]]))
	return out

# the part of it on one side of a plane, closed over where it was cut
static func cut(faces: Array, pl: Plane) -> Array:
	var out: Array = []
	var rim: Array = []
	for f in faces:
		var q := PackedVector3Array()
		var n: int = f.size()
		for i in n:
			var a: Vector3 = f[i]
			var b: Vector3 = f[(i + 1) % n]
			var da := pl.distance_to(a)
			var db := pl.distance_to(b)
			if da <= 0.0:
				q.append(a)
			if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
				var m := a.lerp(b, da / (da - db))
				q.append(m)
				rim.append(m)
		if q.size() >= 3:
			out.append(q)
	if rim.size() >= 3:
		var c := Vector3.ZERO
		for r in rim:
			c += r
		c /= rim.size()
		var u := pl.normal.cross(Vector3.UP if absf(pl.normal.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := pl.normal.cross(u)
		rim.sort_custom(func(a, b): return atan2((a - c).dot(w), (a - c).dot(u)) < atan2((b - c).dot(w), (b - c).dot(u)))
		var lid := PackedVector3Array()
		for r in rim:
			if lid.is_empty() or (lid[-1] as Vector3).distance_to(r) > 0.0005:
				lid.append(r)
		if lid.size() >= 3:
			out.append(lid)
	return out

static func middle(faces: Array) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for f in faces:
		for p in f:
			c += p
			n += 1
	return c / maxf(1.0, n)

static func volume(faces: Array) -> float:
	var v := 0.0
	var c := middle(faces)
	for f in faces:
		for i in range(1, f.size() - 1):
			v += absf((f[0] - c).dot((f[i] - c).cross(f[i + 1] - c))) / 6.0
	return v

# a block this size in about n pieces, broken from 'at' (its own space). grain: along which axis it would rather split (a board)
static func shatter(sz: Vector3, n: int, at: Vector3, grain := Vector3.ZERO) -> Array:
	var ps: Array = [box_faces(sz)]
	var guard := 0
	while ps.size() < n and guard < n * 4:
		guard += 1
		# the biggest, or the one nearest the blow
		var bi := 0
		var bs := -1.0
		for i in ps.size():
			var s := volume(ps[i]) / (0.02 + middle(ps[i]).distance_squared_to(at)) if guard % 2 == 0 else volume(ps[i])
			if s > bs:
				bs = s
				bi = i
		var c := middle(ps[bi]).lerp(at, 0.25)
		var nn := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		if grain != Vector3.ZERO:
			# across the board mostly, on a slant, so it goes in long splinters
			nn = nn * 0.55 + (grain if guard % 2 == 1 else grain.cross(Vector3.UP if absf(grain.y) < 0.9 else Vector3.RIGHT) * 1.6)
		var pl := Plane(nn.normalized(), c)
		var a := cut(ps[bi], pl)
		var b := cut(ps[bi], Plane(-pl.normal, -pl.d))
		if a.size() < 4 or b.size() < 4:
			continue
		ps[bi] = a
		ps.append(b)
	return ps

static func mesh_of(faces: Array, c: Vector3) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	for f in faces:
		var o: Vector3 = f[0] - c
		var n := Vector3.ZERO
		for i in range(1, f.size() - 1):
			n += (f[i] - f[0]).cross(f[i + 1] - f[0])
		n = n.normalized()
		# (outward, whichever way round the ring was made)
		var out := n.dot(middle([f]) - c) >= 0.0
		if not out:
			n = -n
		for i in range(1, f.size() - 1):
			v.append_array([o, f[i + 1] - c, f[i] - c] if out else [o, f[i] - c, f[i + 1] - c])
			nr.append_array([n, n, n])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# break a body of this size and weight into pieces that fly from the blow
static func burst(par: Node, xf: Transform3D, sz: Vector3, n: int, at: Vector3, mass: float, mat: Material, vel: Vector3, spread: float, grain := Vector3.ZERO, life := 16.0) -> Array:
	var made: Array = []
	var tot := maxf(0.00001, sz.x * sz.y * sz.z)
	for f in shatter(sz, n, xf.affine_inverse() * at, grain):
		var c := middle(f)
		var vol := volume(f)
		if vol < tot * 0.006:
			continue
		var b := RigidBody3D.new()
		b.mass = maxf(0.03, mass * vol / tot)
		b.collision_layer = 1 if vol > 0.0006 else 0
		b.collision_mask = 1
		b.continuous_cd = true
		var pm := PhysicsMaterial.new()
		pm.friction = 0.85
		pm.bounce = 0.12
		b.physics_material_override = pm
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for r in f:
			for p in r:
				pts.append((p - c) * 0.97)
		sh.points = pts
		cs.shape = sh
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh_of(f, c)
		mi.material_override = mat
		mi.visibility_range_end = 40.0
		b.add_child(mi)
		par.add_child(b)
		b.global_transform = xf * Transform3D(Basis(), c)
		var away := b.global_position - at
		var near := 1.0 / (1.0 + away.length() * 5.0)
		b.linear_velocity = vel * (0.35 + near * 0.6) + (away.normalized() + Vector3.UP * 0.35) * spread * randf_range(0.5, 1.2) * (0.4 + near)
		b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * spread * 3.0
		_pieces.append(b)
		made.append(b)
		b.get_tree().create_timer(life * randf_range(0.8, 1.3)).timeout.connect(func():
			if is_instance_valid(b):
				# (it sinks and is gone, not blinked out)
				b.freeze = true
				var tw := b.create_tween()
				tw.tween_property(b, "global_position", b.global_position + Vector3.DOWN * 0.3, 1.5)
				tw.tween_callback(b.queue_free))
	_pieces = _pieces.filter(func(p): return is_instance_valid(p))
	while _pieces.size() > LIVE:
		var o = _pieces.pop_front()
		if is_instance_valid(o):
			o.queue_free()
	return made
