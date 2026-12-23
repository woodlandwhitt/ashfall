# The faces of 1923's buildings (build 107). Ian: "Buildings look too bland, add real doors and windows ... fix plain
# shapes and awnings". Every window was a grey pane stuck on the wall, a door a black slab, an awning a tilted board, and
# a building's side a blank sheet of brick. A face is dressed now the way its builder would have: sashes in their
# reveals with blinds and curtains behind them, brick arches or stone hoods over them, sunk panels under, quoins or
# pilasters up the corners, a cornice on brackets, a shopfront with a panelled riser and goods in it, a fanlit door.
# The flat pieces are quads for facade.gdshader (which finds the depth in them); what sticks out is boxes in the Kit.
class_name DreamFacade
extends RefCounted

enum {SASH, SHOP, DOOR, PORTHOLE, ARCH, WORKS, SHIPWIN, INWIN, OFFICE, SHIPDOOR, QUOIN, BRICKARCH, FRIEZE, PANEL}
enum {CREAM, GREEN, BLACK, OXBLOOD, NAVY, VARNISH, STONE, BRONZE, GREY, OCHRE, TERRA, BRICK}
# what 1923's made of: [city.gdshader's mode, its colour, a second one]
const CITY := {"ashlar": [0, Color(0.71, 0.66, 0.56)], "ashlar_brown": [0, Color(0.45, 0.31, 0.24)], "ashlar_grey": [0, Color(0.6, 0.6, 0.58)],
	"limestone": [1, Color(0.74, 0.7, 0.61)], "brownstone": [1, Color(0.46, 0.32, 0.25)], "creamstone": [1, Color(0.83, 0.79, 0.68)],
	"stucco": [5, Color(0.8, 0.74, 0.61)], "stucco_rose": [5, Color(0.72, 0.52, 0.42)], "stucco_grey": [5, Color(0.66, 0.68, 0.64)],
	"enam_green": [2, Color(0.12, 0.25, 0.17)], "enam_red": [2, Color(0.38, 0.09, 0.075)], "enam_navy": [2, Color(0.11, 0.16, 0.28)], "enam_black": [2, Color(0.075, 0.075, 0.08)],
	"enam_brown": [2, Color(0.33, 0.2, 0.12)], "enam_cream": [2, Color(0.84, 0.8, 0.68)], "enam_white": [2, Color(0.88, 0.87, 0.83)], "enam_buff": [2, Color(0.76, 0.6, 0.36)],
	"lawn": [13, Color(0.17, 0.25, 0.085)], "hedge": [13, Color(0.05, 0.09, 0.03)],
	"shopglass": [99, Color(0.6, 0.7, 0.72)],
	"copper": [2, Color(0.35, 0.55, 0.46)],
	"room_red": [3, Color(0.5, 0.17, 0.14), Color(0.3, 0.17, 0.1)], "room_green": [3, Color(0.35, 0.44, 0.33), Color(0.28, 0.17, 0.1)], "room_gold": [3, Color(0.7, 0.56, 0.33), Color(0.33, 0.2, 0.12)],
	"room_blue": [3, Color(0.36, 0.44, 0.52), Color(0.74, 0.7, 0.6)], "room_tile": [4, Color(0.86, 0.85, 0.79), Color(0.14, 0.3, 0.22)],
	"setts": [6, Color(0.4, 0.38, 0.35)], "flags": [7, Color(0.56, 0.54, 0.49)], "herring": [8, Color(0.41, 0.29, 0.235)],
	"deck": [9, Color(0.7, 0.58, 0.42)], "wharf": [10, Color(0.46, 0.38, 0.29)], "mahogany": [11, Color(0.33, 0.175, 0.105)], "oak": [11, Color(0.52, 0.35, 0.19)], "room_plum": [3, Color(0.2, 0.075, 0.13), Color(0.16, 0.085, 0.05)], "tin_dark": [12, Color(0.3, 0.19, 0.12)], "marble": [14, Color(0.72, 0.68, 0.6), Color(0.15, 0.17, 0.15)], "tin_ceiling": [12, Color(0.8, 0.77, 0.67)]}
static func city_mat(k: String) -> ShaderMaterial:
	var s: Array = CITY[k]
	var m := ShaderMaterial.new()
	if s[0] == 99:
		# plate glass: clear looking straight in, the street and the sky in it from the side
		var g := Shader.new()
		g.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_never;
varying vec3 wd;
void vertex(){ wd = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; }
void fragment(){
	float c = abs(dot(normalize(NORMAL), VIEW));
	float f = 0.05 + 0.75 * pow(1.0 - c, 3.5);
	vec3 r = normalize(wd);
	float up = r.y + 0.1;
	ALBEDO = vec3(0.02, 0.03, 0.03);
	EMISSION = mix(vec3(0.2, 0.16, 0.13), vec3(0.55, 0.62, 0.68), smoothstep(0.05, 0.3, up + 0.08 * step(0.5, fract(atan(r.x, r.z) * 2.3)))) * 0.75;
	ALPHA = f;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}"""
		m.shader = g
		return m
	m.shader = load("res://scripts/city.gdshader")
	m.set_shader_parameter("mode", s[0])
	m.set_shader_parameter("base", s[1])
	if s.size() > 2:
		m.set_shader_parameter("alt", s[2])
	return m

const CUT := [PORTHOLE, ARCH, QUOIN, BRICKARCH]
static var _m := {}

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m
	func put(p: Vector3, nn: Vector3, cc: Color, u: Vector2, u2: Vector2) -> void:
		v.append(p)
		n.append(nn)
		c.append(cc)
		uv.append(u)
		uv2.append(u2)

var plain := Buf.new()
var cut := Buf.new()
var cloth := Buf.new()
var count := 0
# the small stuff (brackets, caps, sills, mouldings, irons): its own kit, drawn from across the street and no further,
# and no sun shadows of it
var fine: Frontier.Kit = null
func _fine() -> Frontier.Kit:
	if fine == null:
		fine = Dream.kit()
	return fine

# one flat piece: its middle, the way it faces, its size, its own number (0..1), its paint, how it's divided
func add(kind: int, p: Vector3, n: Vector3, w: float, h: float, seed: float, paint := 0, dv := 0) -> void:
	var b := cut if kind in CUT else plain
	var t := Vector3.UP.cross(n).normalized() * w * 0.5
	var u := Vector3.UP * h * 0.5
	var col := Color(kind / 32.0, clampf(seed, 0.0, 1.0), paint / 16.0, dv / 16.0)
	var sz := Vector2(w, h)
	for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		b.put(p + t * q.x + u * q.y, n, col, q * sz * 0.5, sz)
	count += 1

# an awning: top is the middle of its rail on the wall. Its cloth sags between the wall and the front bar, its valance
# is cut in scallops, and two iron arms hold the bar off (into k)
func awning(k, top: Vector3, n: Vector3, w: float, drop: float, out: float, col: Color, striped := true) -> void:
	var t := Vector3.UP.cross(n).normalized()
	var cc := Color(col.r, col.g, col.b, 1.0 if striped else 0.0)
	var cols := maxi(4, int(w / 0.7))
	var pt := func(i: int, j: int) -> Vector3:
		var s := (float(i) / cols - 0.5) * w
		var v := j / 5.0
		var rib := absf(sin(float(i) / cols * PI * maxf(2.0, roundf(w / 1.6))))
		return top + t * s + n * (out * v) + Vector3.UP * (-drop * v - 0.07 * sin(v * PI) * (0.5 + 0.7 * rib) - 0.012 * rib * v)
	for i in cols:
		for j in 5:
			var P := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			var nn: Vector3 = (P[3] - P[0]).cross(P[1] - P[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			for q: int in [0, 1, 2, 0, 2, 3]:
				var ii := i + (1 if q in [1, 2] else 0)
				var jj := j + (1 if q in [2, 3] else 0)
				cloth.put(P[q], nn, cc, Vector2(float(ii) / cols * w, jj / 5.0 * out), Vector2(jj / 5.0, jj / 5.0))
	# the valance
	var sc := maxi(4, int(w / 0.2))
	for i in sc:
		for q in 3:
			var a := (i + q / 3.0) / sc
			var b := (i + (q + 1) / 3.0) / sc
			var ya := 0.15 + 0.075 * sqrt(maxf(0.0, 1.0 - pow(q / 1.5 - 1.0, 2.0)))
			var yb := 0.15 + 0.075 * sqrt(maxf(0.0, 1.0 - pow((q + 1) / 1.5 - 1.0, 2.0)))
			var e := top + n * out - Vector3.UP * drop
			var A := e + t * (a - 0.5) * w
			var B := e + t * (b - 0.5) * w
			for r in [[B, b, 0.0], [A, a, 0.0], [A - Vector3.UP * ya, a, ya], [B, b, 0.0], [A - Vector3.UP * ya, a, ya], [B - Vector3.UP * yb, b, yb]]:
				cloth.put(r[0], n, cc, Vector2(float(r[1]) * w, out + float(r[2])), Vector2(1.0 + float(r[2]) * 3.0, 1.0))
	# its frame
	for sd: float in [-1.0, 1.0]:
		var a := top + t * sd * (w * 0.5 - 0.06) + n * 0.02 - Vector3.UP * (drop + 0.42)
		var b := top + t * sd * (w * 0.5 - 0.06) + n * (out - 0.02) - Vector3.UP * (drop + 0.02)
		_rod(_fine(), a, b, 0.014)
	_rod(_fine(), top + n * (out - 0.01) - t * w * 0.5 - Vector3.UP * (drop + 0.01), top + n * (out - 0.01) + t * w * 0.5 - Vector3.UP * (drop + 0.01), 0.016)

static func _rod(k, a: Vector3, b: Vector3, r: float, mat := "black", seg := 5) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.001:
		return
	k.cyl(mat, a, r, r, L, seg, 0, Basis(Quaternion(Vector3.UP, d / L)) if absf(d.y / L) < 0.9999 else (Basis() if d.y > 0.0 else Basis(Vector3.RIGHT, PI)))

static func material(which: String) -> ShaderMaterial:
	if _m.has(which):
		return _m[which]
	var m := ShaderMaterial.new()
	if which == "cloth":
		m.shader = load("res://scripts/awning.gdshader")
	elif which == "cut":
		var s := Shader.new()
		s.code = (load("res://scripts/facade.gdshader") as Shader).code.replace("//CUT", "#define CUT")
		m.shader = s
	else:
		m.shader = load("res://scripts/facade.gdshader")
	_m[which] = m
	return m

# the sky in the glass, and how many rooms are lit (dusk)
static func light(day: float, lamps: float, hi: Color, lo: Color) -> void:
	for w in ["plain", "cut"]:
		var m := material(w)
		m.set_shader_parameter("day", day)
		m.set_shader_parameter("lamps", lamps)
		m.set_shader_parameter("sky_hi", Vector3(hi.r, hi.g, hi.b))
		m.set_shader_parameter("sky_lo", Vector3(lo.r, lo.g, lo.b))

func commit(parent: Node3D, nm: String) -> void:
	if fine:
		var n := Node3D.new()
		n.name = nm + "Trim"
		parent.add_child(n)
		fine.commit(n)
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 62.0
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in [["plain", plain], ["cut", cut], ["cloth", cloth]]:
		var b: Buf = e[1]
		if b.v.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.name = "%s_%s" % [nm, e[0]]
		mi.mesh = b.mesh()
		mi.material_override = material(e[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[0] == "cloth" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

# ---------------------------------------------------------------- a whole face of a building
# how a building is dressed, from its own number: its walling, its sashes, what's over them and under, its corners, its top
static func style_for(mat: String, r: float) -> Dictionary:
	var a := fposmod(r * 7.13, 1.0)
	var b := fposmod(r * 13.7, 1.0)
	var c := fposmod(r * 29.3, 1.0)
	var brick := mat.begins_with("brick")
	var st := {"mat": mat, "r": r}
	st.win = OFFICE if a < 0.14 else SASH
	st.dv = [0, 1, 2, 3][int(b * 4.0) % 4]
	st.paint = [CREAM, GREEN, BLACK, CREAM, OXBLOOD, VARNISH, CREAM, NAVY][int(c * 8.0) % 8]
	st.over = ("arch" if a < 0.55 else ("hood" if a < 0.8 else "lintel")) if brick else ("hood" if a < 0.6 else "pediment")
	st.under = "panel" if fposmod(r * 41.1, 1.0) < 0.4 else ""
	st.corner = ("quoin" if b < 0.45 else ("pilaster" if b < 0.75 else "")) if brick else ("pilaster" if b < 0.7 else "quoin")
	st.top = ["bracket", "frieze", "bracket", "plain"][int(fposmod(r * 53.9, 1.0) * 4.0) % 4]
	st.trim = "brownstone" if mat == "ashlar_brown" else ("limestone" if fposmod(r * 17.9, 1.0) < 0.6 or mat.begins_with("stucco") else "creamstone")
	st.tp = CREAM if st.trim == "creamstone" else STONE
	return st

# O: the foot of the face's left corner as you look at it; n: the way it faces; w across, floors of 4 m up to h
# o: {front: it's the street side, skip: how much of the foot's left to a shopfront, dim: a side or a back, plainer}
func face(k, O: Vector3, n: Vector3, w: float, floors: int, h: float, st: Dictionary, o := {}) -> void:
	var t := Vector3.UP.cross(n).normalized()
	var f2 := _fine()
	var P := func(s: float, y: float, d: float) -> Vector3: return O + t * s + Vector3.UP * y + n * d
	var S := func(ws: float, hs: float, ds: float) -> Vector3: return Vector3(ws, hs, ds) if absf(t.x) > 0.5 else Vector3(ds, hs, ws)
	var side: bool = o.get("side", false)
	var trim: String = st.trim
	var r: float = st.r
	var nwin := maxi(1, int(w / 2.6)) if not side else maxi(1, int(w / 3.4))
	var from: int = o.get("from", 1)
	var ww := 1.18
	var kind: int = st.win
	if kind == OFFICE and not side:
		nwin = maxi(1, int(w / 3.6))
		ww = minf(2.7, w / nwin - 0.7)
	elif kind == OFFICE:
		kind = SASH
	for f in range(from, floors):
		var y := f * 4.0 + 1.9
		for i in nwin:
			var wx := (i + 0.5) * w / nwin
			var sd := fposmod(r * 91.0 + f * 0.377 + i * 0.619, 1.0)
			# (a side has fewer, and here and there one bricked up)
			if side and sd < 0.18:
				continue
			add(kind, P.call(wx, y, 0.035), n, ww, 1.98, sd, st.paint, st.dv)
			f2.box(trim, P.call(wx, y - 1.05, 0.08), S.call(ww + 0.24, 0.12, 0.2), 0)
			if side:
				if st.mat.begins_with("brick"):
					add(BRICKARCH, P.call(wx, y + 1.15, 0.03), n, ww + 0.34, 0.32, sd, BRICK if st.mat == "brick" else (TERRA if st.mat == "brick_tan" else OXBLOOD))
				continue
			match String(st.over):
				"arch": add(BRICKARCH, P.call(wx, y + 1.16, 0.045), n, ww + 0.36, 0.36, sd, BRICK if st.mat == "brick" else (OCHRE if st.mat == "brick_tan" else OXBLOOD))
				"hood":
					f2.box(trim, P.call(wx, y + 1.09, 0.07), S.call(ww + 0.2, 0.18, 0.14), 0)
					f2.box(trim, P.call(wx, y + 1.22, 0.13), S.call(ww + 0.36, 0.08, 0.27), 0)
				"pediment":
					f2.box(trim, P.call(wx, y + 1.09, 0.07), S.call(ww + 0.2, 0.16, 0.14), 0)
					if f == 1 and absf(t.x) > 0.5:
						f2.prism(trim, P.call(wx, y + 1.17, 0.12), ww + 0.4, 0.34, 0.24)
					else:
						f2.box(trim, P.call(wx, y + 1.21, 0.13), S.call(ww + 0.36, 0.08, 0.27), 0)
				_: f2.box(trim, P.call(wx, y + 1.1, 0.05), S.call(ww + 0.3, 0.22, 0.1), 0)
			if st.under == "panel" and f > 1:
				add(PANEL, P.call(wx, y - 1.42, 0.03), n, ww, 0.55, sd, TERRA if trim == "creamstone" else STONE)
		# a string course between floors
		if not side:
			k.box(trim, P.call(w * 0.5, f * 4.0 + 0.15, 0.07), S.call(w - 0.06, 0.16, 0.14), 0)
			f2.box(trim, P.call(w * 0.5, f * 4.0 + 0.27, 0.1), S.call(w - 0.02, 0.07, 0.2), 0)
	var y0 := from * 4.0 + 0.3
	var hh := h - y0
	if st.corner == "quoin":
		add(QUOIN, P.call(0.3, y0 + hh * 0.5, 0.03), n, 0.6, hh, r, st.tp, 0)
		add(QUOIN, P.call(w - 0.3, y0 + hh * 0.5, 0.03), n, 0.6, hh, r, st.tp, 1)
	elif st.corner == "pilaster" and not side:
		for sx: float in [0.24, w - 0.24]:
			k.box(st.mat, P.call(sx, y0 + hh * 0.5, 0.06), S.call(0.44, hh, 0.12), 0)
			f2.box(trim, P.call(sx, y0 + 0.16, 0.09), S.call(0.54, 0.32, 0.18), 0)
			f2.box(trim, P.call(sx, h - 0.35, 0.09), S.call(0.54, 0.24, 0.18), 0)
			f2.box(trim, P.call(sx, h - 0.2, 0.11), S.call(0.62, 0.08, 0.22), 0)
	# the top of it
	if side:
		k.box(trim, P.call(w * 0.5, h + 0.93, 0.0), S.call(w, 0.1, 0.34), 0)
		k.box(st.mat, P.call(w * 0.5, h + 0.5, -0.06), S.call(w, 0.8, 0.2), 0)
		return
	f2.box(trim, P.call(w * 0.5, h + 0.2, 0.2), S.call(w + 0.1, 0.14, 0.4), 0)
	k.box(trim, P.call(w * 0.5, h + 0.34, 0.32), S.call(w + 0.24, 0.16, 0.64), 0)
	f2.box(trim, P.call(w * 0.5, h + 0.45, 0.36), S.call(w + 0.32, 0.07, 0.74), 0)
	if st.top == "bracket":
		var nb := maxi(3, int(w / 1.05))
		for i in nb + 1:
			var bx := clampf(i * w / nb, 0.12, w - 0.12)
			f2.box(trim, P.call(bx, h + 0.02, 0.17), S.call(0.14, 0.26, 0.34), 0)
			f2.box(trim, P.call(bx, h - 0.2, 0.09), S.call(0.12, 0.24, 0.18), 0)
		f2.box(trim, P.call(w * 0.5, h - 0.38, 0.06), S.call(w, 0.09, 0.12), 0)
	elif st.top == "frieze":
		add(FRIEZE, P.call(w * 0.5, h - 0.17, 0.05), n, w - 0.1, 0.6, r, st.tp)
		f2.box(trim, P.call(w * 0.5, h - 0.5, 0.07), S.call(w, 0.08, 0.14), 0)
	# the parapet, its coping, and on some a name stone or a little gable
	k.box(st.mat, P.call(w * 0.5, h + 0.78, 0.0), S.call(w - 0.1, 0.6, 0.24), 0)
	k.box(trim, P.call(w * 0.5, h + 1.12, 0.0), S.call(w, 0.1, 0.36), 0)
	if fposmod(r * 67.7, 1.0) < 0.45 and w > 7.0:
		k.box(trim, P.call(w * 0.5, h + 1.25, 0.02), S.call(2.4, 1.0, 0.3), 0)
		f2.box(trim, P.call(w * 0.5, h + 1.8, 0.02), S.call(2.7, 0.12, 0.44), 0)
		add(PANEL, P.call(w * 0.5, h + 1.27, 0.185), n, 2.1, 0.8, r, st.tp)
	for sx: float in [0.2, w - 0.2]:
		f2.box(trim, P.call(sx, h + 1.0, 0.0), S.call(0.4, 1.0, 0.4), 0)
		f2.box(trim, P.call(sx, h + 1.55, 0.0), S.call(0.5, 0.1, 0.5), 0)

# the front of a shut shop: its window and its door between two posts, under a fascia for the name
# door: where its door's middle is, along the face
func shopfront(k, O: Vector3, n: Vector3, w: float, door: float, st: Dictionary, paint: int, wood: String) -> void:
	var t := Vector3.UP.cross(n).normalized()
	var P := func(s: float, y: float, d: float) -> Vector3: return O + t * s + Vector3.UP * y + n * d
	var r: float = st.r
	add(DOOR, P.call(door, 1.6, 0.05), n, 1.25, 2.9, fposmod(r * 3.7, 1.0), paint, 0)
	k.box("limestone", P.call(door, 0.19, 0.2), _sz(t, 1.35, 0.1, 0.4), 0)
	for seg in [[0.55, door - 0.72], [door + 0.72, w - 0.55]]:
		var a: float = seg[0]
		var b: float = seg[1]
		if b - a > 0.6:
			add(SHOP, P.call((a + b) * 0.5, 1.6, 0.05), n, b - a, 2.9, fposmod(r * 5.3 + a, 1.0), paint)
			k.box(wood, P.call((a + b) * 0.5, 0.74, 0.11), _sz(t, b - a, 0.06, 0.18), 0)
	fascia(k, O, n, w, wood)

static func _sz(t: Vector3, ws: float, hs: float, ds: float) -> Vector3:
	return Vector3(ws, hs, ds) if absf(t.x) > 0.5 else Vector3(ds, hs, ws)

func fascia(k, O: Vector3, n: Vector3, w: float, wood: String) -> void:
	var t := Vector3.UP.cross(n).normalized()
	var f2 := _fine()
	var P := func(s: float, y: float, d: float) -> Vector3: return O + t * s + Vector3.UP * y + n * d
	for sx: float in [0.27, w - 0.27]:
		k.box(wood, P.call(sx, 1.75, 0.09), _sz(t, 0.42, 3.2, 0.18), 0)
		f2.box(wood, P.call(sx, 0.4, 0.12), _sz(t, 0.5, 0.5, 0.24), 0)
		f2.box(wood, P.call(sx, 1.8, 0.19), _sz(t, 0.22, 1.9, 0.03), 0)
		f2.box(wood, P.call(sx, 3.62, 0.15), _sz(t, 0.34, 0.6, 0.3), 0)
	k.box(wood, P.call(w * 0.5, 3.62, 0.08), _sz(t, w - 0.5, 0.56, 0.16), 0)
	f2.box(wood, P.call(w * 0.5, 3.33, 0.12), _sz(t, w - 0.1, 0.07, 0.24), 0)
	k.box(wood, P.call(w * 0.5, 3.94, 0.17), _sz(t, w - 0.04, 0.1, 0.36), 0)
	f2.box(wood, P.call(w * 0.5, 4.02, 0.22), _sz(t, w + 0.04, 0.06, 0.46), 0)
