# The rad vulture, redone: a big carrion bird built from simple shapes (dark ragged plumage, a pale ruff, a bald red
# head and a hooked beak, long fingered wings) that flies. It wheels high over its patch on thermals, glides and
# flaps, and when it spots you it circles lower and stoops on you, rakes, and climbs away to come round again.
# Shot down, it tumbles out of the sky.
class_name Vulture

# (build 38: its wings were flat boards and its body a few smooth eggs: "mobs look like html"; build 111: and then a black
# blob with a red knob on it) a body under shingled plumage, a pale ruff, a wrinkled red neck and a hooked beak, wings of
# real feathers in their rows: Things
static func model() -> Node3D:
	return Things.vulture()

# (the crows', still: Wildlife) one feather: a thin tapered vane from 'root' along dir, length L, width w at its base, a little curved
static func _vane(st: SurfaceTool, root: Vector3, dir: Vector3, L: float, w: float, col: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var lc := col.srgb_to_linear()
	lc.a = col.a
	var tip := root + dir * L + Vector3(0, -0.02, 0)
	var mid := root + dir * L * 0.5
	var pts := [root - side * w * 0.3, mid - side * w * 0.5, tip, mid + side * w * 0.5, root + side * w * 0.3]
	for tri in [[0, 1, 2], [0, 2, 4], [4, 2, 3]]:
		for up in [Vector3.UP, Vector3.DOWN]:
			var order: Array = tri if up == Vector3.UP else [tri[0], tri[2], tri[1]]
			for k in order:
				st.set_color(lc)
				st.set_normal(up)
				st.add_vertex((pts[k] as Vector3) + up * 0.003)

# wings: a slow glide most of the time, deep beats when climbing; 'bank' rolls the body into a turn
static func pose(model: Node3D, t: float, flap: float, bank: float, pitch: float) -> void:
	var body := model.get_node_or_null("Body") as Node3D
	if body == null:
		return
	body.rotation = Vector3(-pitch, 0, -bank)
	var beat := sin(t * (3.0 + flap * 5.0))
	var a := 0.12 + beat * (0.06 + flap * 0.55)
	for side in [-1.0, 1.0]:
		var w := body.get_node_or_null("WingL" if side < 0 else "WingR") as Node3D
		if w:
			w.rotation.z = side * a
			var o := w.get_node_or_null("Outer") as Node3D
			if o:
				o.rotation.z = side * (a * 0.6 - 0.05 + flap * 0.1 * beat)
