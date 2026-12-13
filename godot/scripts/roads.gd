# (build 55: "real road meshes and terrain shape") The country roads were only painted on the ground: asphalt
# blotched into the sand by a mask, its edges wandering. Now each one is a surface of its own laid along its line
# (data/roads.json, from the terrain tools' road lines): a crowned asphalt carriageway 5.9 m across, a gravel
# shoulder either side whose outer edge is ragged, a dashed yellow line and worn white edge lines, cracks, patches and
# potholes (roads.gdshader). It lies a hand's breadth over the ground it was cut into, in pieces of about 80 m drawn
# only within sight.
class_name Roads
extends Node3D

const HALF := 2.95          # the asphalt's half width
const SHOULDER := 3.75      # out to the shoulder's ragged edge
const LIFT := 0.045         # over the ground (the road bed under it is flat across)
const CROWN := 0.03         # the middle stands this much higher than the edges
const STEP := 2.0           # metres between cross-sections
const PIECE := 40           # cross-sections to a piece

static var _mat: ShaderMaterial

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/roads.gdshader")
		_mat.set_shader_parameter("t_road", load("res://tex/asphalt.webp"))
		_mat.set_shader_parameter("t_dirt", load("res://tex/dirt.webp"))
	return _mat

static func lines() -> Array:
	var f := FileAccess.open("res://data/roads.json", FileAccess.READ)
	if f == null:
		return []
	var j = JSON.parse_string(f.get_as_text())
	return j.get("roads", []) if j is Dictionary else []

func build() -> void:
	name = "Roads"
	for pts in lines():
		_road(pts)

# a smooth line through the road's points, a cross-section every STEP metres
static func resample(pts: Array) -> PackedVector2Array:
	var P := PackedVector2Array()
	for p in pts:
		P.append(Vector2(float(p[0]), float(p[1])))
	var out := PackedVector2Array()
	if P.size() < 2:
		return out
	for i in P.size() - 1:
		var p0 := P[maxi(i - 1, 0)]
		var p1 := P[i]
		var p2 := P[i + 1]
		var p3 := P[mini(i + 2, P.size() - 1)]
		var n := maxi(1, int(ceil(p1.distance_to(p2) / STEP)))
		for k in n:
			var t := float(k) / n
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(P[P.size() - 1])
	return out

func _road(pts: Array) -> void:
	var C := resample(pts)
	if C.size() < 2:
		return
	# across: shoulder edge, asphalt edge, the quarter, the middle, and back out (the shoulder rows twice, once in
	# the asphalt's colour and once in the gravel's, so the change is a line not a blend)
	var xs := [-SHOULDER, -HALF, -HALF, -HALF * 0.5, 0.0, HALF * 0.5, HALF, HALF, SHOULDER]
	var tar := [0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0]
	var along := 0.0
	var i0 := 0
	while i0 < C.size() - 1:
		var i1 := mini(i0 + PIECE, C.size() - 1)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array = []
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for i in range(i0, i1 + 1):
			var a := C[maxi(i - 1, 0)]
			var b := C[mini(i + 1, C.size() - 1)]
			var tg := (b - a).normalized()
			var nx := Vector2(-tg.y, tg.x)
			if i > i0:
				along += C[i].distance_to(C[i - 1])
			var row: Array = []
			for c in xs.size():
				var q: Vector2 = C[i] + nx * float(xs[c])
				var y := Game.height(q.x, q.y) + LIFT
				if float(tar[c]) > 0.5:
					y += CROWN * (1.0 - absf(float(xs[c])) / HALF)
				else:
					y -= 0.01
				var v3 := Vector3(q.x, y, q.y)
				lo = lo.min(v3)
				hi = hi.max(v3)
				row.append([v3, Vector2(float(xs[c]), along), float(tar[c])])
			rows.append(row)
		for r in rows.size() - 1:
			for c in xs.size() - 1:
				if c == 1 or c == 6:
					continue    # the zero-width seams between the shoulder and the asphalt
				var q00: Array = rows[r][c]
				var q01: Array = rows[r][c + 1]
				var q10: Array = rows[r + 1][c]
				var q11: Array = rows[r + 1][c + 1]
				var tc := float(q00[2]) if c != 0 else 0.0
				for v in [q00, q10, q11, q00, q11, q01]:
					st.set_color(Color(tc if c > 0 and c < 7 else 0.0, 0, 0))
					st.set_uv(v[1])
					st.set_normal(Vector3.UP)
					st.add_vertex(v[0])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 320.0
		mi.visibility_range_end_margin = 20.0
		add_child(mi)
		i0 = i1
