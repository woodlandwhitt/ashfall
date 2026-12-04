# build 31: what the navigation meshes are baked round. Besides the buildings' solid boxes, the valley is full of
# things built by Frontier (a camp's tents and crates, a wreck, a well, a fence, the earthworks at the crash site),
# each with its own colliders; the people and the hunters used to walk straight through them, because the bakes only
# knew the boxes. Every such body joins the "nav_props" group, and here its shapes become triangles for the baker:
# worked out once per shape (and kept on it), then only gathered for the square being baked.
class_name NavProps
extends RefCounted

static var off := false      # (tests: bake as before, to compare)
static func faces_in(tree: SceneTree, r: Rect2) -> PackedVector3Array:
	var out := PackedVector3Array()
	if off:
		return out
	for b in tree.get_nodes_in_group("nav_props"):
		var body := b as CollisionObject3D
		if body == null or not body.is_inside_tree() or body.collision_layer & 1 == 0:
			continue
		for c in body.get_children():
			var cs := c as CollisionShape3D
			if cs == null or cs.shape == null or cs.disabled:
				continue
			if not cs.has_meta("navf"):
				cs.set_meta("navf", _faces(cs))
				var bb := AABB()
				var f: PackedVector3Array = cs.get_meta("navf")
				if not f.is_empty():
					bb = AABB(f[0], Vector3.ZERO)
					for p in f:
						bb = bb.expand(p)
				cs.set_meta("navb", Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z))
			if not r.intersects(cs.get_meta("navb")):
				continue
			out.append_array(cs.get_meta("navf"))
	return out

static func _faces(cs: CollisionShape3D) -> PackedVector3Array:
	var xf := cs.global_transform
	var raw := PackedVector3Array()
	var s := cs.shape
	var MAIN = preload("res://scripts/main.gd")
	# (rounded and hull shapes go in as the box round them: the baker only needs to know where not to walk)
	var h := Vector3.ZERO
	if s is BoxShape3D:
		h = (s as BoxShape3D).size * 0.5
	elif s is ConcavePolygonShape3D:
		raw = (s as ConcavePolygonShape3D).get_faces()
	elif s is CylinderShape3D:
		h = Vector3((s as CylinderShape3D).radius, (s as CylinderShape3D).height * 0.5, (s as CylinderShape3D).radius)
	elif s is CapsuleShape3D:
		h = Vector3((s as CapsuleShape3D).radius, (s as CapsuleShape3D).height * 0.5, (s as CapsuleShape3D).radius)
	elif s is SphereShape3D:
		h = Vector3.ONE * (s as SphereShape3D).radius
	elif s is ConvexPolygonShape3D:
		var pts := (s as ConvexPolygonShape3D).points
		if not pts.is_empty():
			var bb := AABB(pts[0], Vector3.ZERO)
			for p in pts:
				bb = bb.expand(p)
			raw = MAIN._box_faces(bb.position, bb.end)
	if h != Vector3.ZERO:
		raw = MAIN._box_faces(-h, h)
	var out := PackedVector3Array()
	out.resize(raw.size())
	for i in raw.size():
		out[i] = xf * raw[i]
	return out
