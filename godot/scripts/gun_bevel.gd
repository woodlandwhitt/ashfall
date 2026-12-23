# Rounded edges for the guns in your hands (build 106). The models have perfectly sharp corners, which nothing real has,
# and it's the first thing that says "toy". Cutting true bevels would mean new triangles everywhere; instead every corner
# of every triangle is told how far it stands from each of the triangle's three edges, and each edge what the face on
# its other side looks like, and the shader (gun.gdshader) turns the surface over from one to the other in the last
# millimetre. Worked out on a worker the first time a gun's drawn, and kept.
#   CUSTOM0 xyz: how far from edge 0, 1, 2 (the model's own units; a long way when the edge isn't a real one)
#   CUSTOM1-3: the way edge 0, 1, 2 faces (halfway between its two faces); w 1 an outside edge, -1 an inside corner
class_name GunBevel

static var _done := {}        # key -> ArrayMesh
static var _wait := {}        # key -> [callables]

# the mesh with its edges, handed to cb when it's ready (at once if it's been done). key: what it is, for keeping
static func get_mesh(src: Mesh, key: String, cb: Callable) -> void:
	if _done.has(key):
		cb.call(_done[key])
		return
	if _wait.has(key):
		_wait[key].append(cb)
		return
	_wait[key] = [cb]
	var S: Array = []
	for s in src.get_surface_count():
		S.append([src.surface_get_arrays(s), src.surface_get_material(s), (src as ArrayMesh).surface_get_format(s) if src is ArrayMesh else 0])
	WorkerThreadPool.add_task(func():
		var out: Array = work(S)
		(func(): _finish(key, S, out)).call_deferred())

static func now(src: Mesh) -> ArrayMesh:
	var S: Array = []
	for s in src.get_surface_count():
		S.append([src.surface_get_arrays(s), src.surface_get_material(s), (src as ArrayMesh).surface_get_format(s) if src is ArrayMesh else 0])
	return _build(S, work(S))

static func _finish(key: String, S: Array, out: Array) -> void:
	var m := _build(S, out)
	_done[key] = m
	for cb in _wait.get(key, []):
		if (cb as Callable).is_valid():
			cb.call(m)
	_wait.erase(key)

static func _build(S: Array, out: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in S.size():
		var fl: int = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out[s], [], {}, fl | (int(S[s][2]) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS))
		m.surface_set_material(s, S[s][1])
	return m

static func work(S: Array) -> Array:
	# every triangle of every surface: its corners welded by place, its own flat way of facing
	var size := 0.0
	for st in S:
		for p in st[0][Mesh.ARRAY_VERTEX]:
			size = maxf(size, maxf(absf(p.x), maxf(absf(p.y), absf(p.z))))
	var q := 20000.0 / maxf(size, 1e-6)
	var weld := {}
	var tv := PackedInt32Array()       # three welded corners a triangle
	var tn := PackedVector3Array()
	var tc := PackedVector3Array()
	var src := []                      # per surface: the three corners' places in its arrays
	for st in S:
		var v: PackedVector3Array = st[0][Mesh.ARRAY_VERTEX]
		var ix = st[0][Mesh.ARRAY_INDEX]
		var id := PackedInt32Array()
		if ix != null and (ix as PackedInt32Array).size() > 0:
			id = ix
		else:
			id = PackedInt32Array(range(v.size()))
		src.append(id)
		var wv := PackedInt32Array()
		wv.resize(v.size())
		for i in v.size():
			var k := Vector3i(roundi(v[i].x * q), roundi(v[i].y * q), roundi(v[i].z * q))
			if not weld.has(k):
				weld[k] = weld.size()
			wv[i] = weld[k]
		for t in range(0, id.size() - 2, 3):
			var a := v[id[t]]
			var b := v[id[t + 1]]
			var c := v[id[t + 2]]
			tv.append(wv[id[t]])
			tv.append(wv[id[t + 1]])
			tv.append(wv[id[t + 2]])
			# (Godot winds them clockwise)
			tn.append((c - a).cross(b - a).normalized())
			tc.append((a + b + c) / 3.0)
	var edges := {}      # the two corners -> the triangles on it
	for t in tn.size():
		if tn[t].length_squared() < 0.5:
			continue
		for e in 3:
			var a := tv[t * 3 + (e + 1) % 3]
			var b := tv[t * 3 + (e + 2) % 3]
			var k := (mini(a, b) << 24) | maxi(a, b)
			if edges.has(k):
				edges[k].append(t)
			else:
				edges[k] = [t]
	var out := []
	var t0 := 0
	for si in S.size():
		var arr: Array = S[si][0]
		var id: PackedInt32Array = src[si]
		var n := id.size()
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
			var A = arr[ch]
			if A == null or A.size() == 0:
				continue
			var B = A.duplicate()
			B.resize(n)
			for i in n:
				B[i] = A[id[i]]
			o[ch] = B
		for ch in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			var A = arr[ch]
			if A == null or A.size() == 0:
				continue
			var w: int = A.size() / v.size()
			var B = A.duplicate()
			B.resize(n * w)
			for i in n:
				for j in w:
					B[i * w + j] = A[id[i] * w + j]
			o[ch] = B
		var c0 := PackedFloat32Array()
		c0.resize(n * 3)
		var cs := [PackedByteArray(), PackedByteArray(), PackedByteArray()]
		for j in 3:
			cs[j].resize(n * 4)
		for t in n / 3:
			var T := t0 + t
			var p := [v[id[t * 3]], v[id[t * 3 + 1]], v[id[t * 3 + 2]]]
			for e in 3:
				var a: Vector3 = p[(e + 1) % 3]
				var b: Vector3 = p[(e + 2) % 3]
				var ab := b - a
				var h: float = 0.0 if ab.length_squared() < 1e-16 else (p[e] - a).cross(ab).length() / ab.length()
				var ka := tv[T * 3 + (e + 1) % 3]
				var kb := tv[T * 3 + (e + 2) % 3]
				var on: Array = edges.get((mini(ka, kb) << 24) | maxi(ka, kb), [])
				var en := tn[T]
				var w := 0.0
				var least := 0.92       # (under 23 degrees it's a curve, not an edge)
				for u in on:
					if u == T:
						continue
					var dt: float = tn[T].dot(tn[u])
					if dt < least and dt > -0.98:
						least = dt
						en = (tn[T] + tn[u]).normalized()
						w = 1.0 if tn[T].dot(tc[u] - a) < 0.0 else -1.0
				for c in 3:
					var i := t * 3 + c
					c0[i * 3 + e] = h if c == e else 0.0
					var by: PackedByteArray = cs[e]
					by.encode_s8(i * 4, roundi(en.x * 127.0))
					by.encode_s8(i * 4 + 1, roundi(en.y * 127.0))
					by.encode_s8(i * 4 + 2, roundi(en.z * 127.0))
					by.encode_s8(i * 4 + 3, roundi(w * 127.0))
		t0 += n / 3
		o[Mesh.ARRAY_CUSTOM0] = c0
		o[Mesh.ARRAY_CUSTOM1] = cs[0]
		o[Mesh.ARRAY_CUSTOM2] = cs[1]
		o[Mesh.ARRAY_CUSTOM3] = cs[2]
		out.append(o)
	return out
