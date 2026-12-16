# (build 59) 1923 Meridian's crowd at a distance. Ian's phone was drawing the city at 15 to 30 frames a second, and
# three draws in four were people: every townsman is seven to ten pieces (shirt, sleeves, trousers, boots, head,
# hair, hat...), each drawn on its own, and with their shadows. Past a couple of dozen metres nobody can tell a
# person's buttons from their buckles, so out there each one is a stand-in instead: a small figure in their own coat
# and hat, legs and arms swinging when they walk, all of them in one draw (one for the men, one for the women).
# Close to, the real person is drawn as before.
class_name DreamCrowd
extends Node3D

const CAP := 160
const NEAR := 24.0        # nearer than this: the real person
const FAR := 78.0         # further than this, in the haze: nobody
static var inst: DreamCrowd
var mm: Array = []        # [men, women]
var free: Array = [[], []]
static var _sh: Shader

func _ready() -> void:
	inst = self
	for fem in [false, true]:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.use_custom_data = true
		m.mesh = _figure(fem)
		m.instance_count = CAP
		var hide := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0))
		for i in CAP:
			m.set_instance_transform(i, hide)
			free[1 if fem else 0].append(CAP - 1 - i)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Women" if fem else "Men"
		mi.multimesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = _mat()
		# the stand-ins are everywhere in the city: never culled as one box
		mi.custom_aabb = AABB(Vector3(3700, -20, -400), Vector3(600, 80, 800))
		add_child(mi)
		mm.append(m)

func _exit_tree() -> void:
	if inst == self:
		inst = null

# a slot for someone: [sex, index], or [] when the crowd is full (they're then simply not drawn far off)
func take(fem: bool) -> Array:
	var f: Array = free[1 if fem else 0]
	if f.is_empty():
		return []
	return [1 if fem else 0, f.pop_back()]

func give_back(slot: Array) -> void:
	if slot.is_empty():
		return
	hide_one(slot)
	free[int(slot[0])].append(int(slot[1]))

func hide_one(slot: Array) -> void:
	if slot.is_empty():
		return
	(mm[int(slot[0])] as MultiMesh).set_instance_transform(int(slot[1]), Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))

# where they stand, what they wear, whether they're walking (stride: how fast the legs go; 0 stood still)
func put(slot: Array, xf: Transform3D, coat: Color, hat: Color, stride: float) -> void:
	if slot.is_empty():
		return
	var m: MultiMesh = mm[int(slot[0])]
	var i := int(slot[1])
	m.set_instance_transform(i, xf)
	m.set_instance_color(i, coat)
	m.set_instance_custom_data(i, Color(hat.r, hat.g, hat.b, stride))

static func _mat() -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = """shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 alb;
void vertex() {
	// UV.x: which part (0 coat, 0.25 trousers or stockings, 0.5 skin, 0.75 hat, 1 shoes); UV2: how it swings
	// (+1 one side, -1 the other) and about what height
	vec3 coat = COLOR.rgb;
	float part = UV.x;
	vec3 c = coat;
	if (part > 0.9) { c = vec3(0.07, 0.06, 0.05); }
	else if (part > 0.65) { c = INSTANCE_CUSTOM.rgb; }
	else if (part > 0.4) { c = vec3(0.86, 0.68, 0.55); }
	else if (part > 0.15) { c = coat * 0.55 + vec3(0.02); }
	alb = c;
	float stride = INSTANCE_CUSTOM.a;
	float w = UV2.x;
	if (stride > 0.01 && abs(w) > 0.01) {
		float a = sin(TIME * stride * 5.4 + float(INSTANCE_ID) * 1.73) * 0.42 * w;
		float dy = VERTEX.y - UV2.y;
		float dz = VERTEX.z;
		VERTEX.y = UV2.y + dy * cos(a) - dz * sin(a);
		VERTEX.z = dy * sin(a) + dz * cos(a);
		NORMAL = vec3(NORMAL.x, NORMAL.y * cos(a) - NORMAL.z * sin(a), NORMAL.y * sin(a) + NORMAL.z * cos(a));
	}
	if (stride > 0.01) {
		VERTEX.y += abs(sin(TIME * stride * 5.4 + float(INSTANCE_ID) * 1.73)) * 0.025;
	}
}
void fragment() {
	ALBEDO = alb;
	ROUGHNESS = 0.9;
}"""
	var m := ShaderMaterial.new()
	m.shader = _sh
	return m

# a person about 1.78 m tall facing +z, built of tapered boxes; a woman in a calf-length skirt and a cloche, a man in
# a jacket to the hips and a hat with a brim
static func _figure(fem: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hip := 0.86
	var sh := 1.42
	if fem:
		# stockinged legs below the hem, shoes
		for sx: float in [-1.0, 1.0]:
			_box(st, Vector3(sx * 0.08, 0.32, 0), Vector3(0.1, 0.56, 0.11), 0.25, sx, hip)
			_box(st, Vector3(sx * 0.08, 0.03, 0.03), Vector3(0.1, 0.06, 0.2), 1.0, sx, hip)
		# the skirt, flaring to the hem, and the bodice
		_box(st, Vector3(0, 0.78, 0), Vector3(0.5, 0.62, 0.36), 0.0, 0.0, 0.0, 0.62)
		_box(st, Vector3(0, 1.2, 0), Vector3(0.34, 0.46, 0.2), 0.0, 0.0, 0.0, 1.1)
	else:
		for sx: float in [-1.0, 1.0]:
			_box(st, Vector3(sx * 0.1, 0.46, 0), Vector3(0.14, 0.82, 0.15), 0.25, sx, hip)
			_box(st, Vector3(sx * 0.1, 0.04, 0.035), Vector3(0.13, 0.08, 0.24), 1.0, sx, hip)
		# the jacket, to below the hips, a little broader at the shoulder
		_box(st, Vector3(0, 1.12, 0), Vector3(0.4, 0.66, 0.23), 0.0, 0.0, 0.0, 1.12)
	# arms in the coat's sleeves, hands
	var aw := 0.09 if fem else 0.1
	var ax := 0.22 if fem else 0.27
	for sx: float in [-1.0, 1.0]:
		_box(st, Vector3(sx * ax, 1.14, 0), Vector3(aw, 0.56, 0.11), 0.0, -sx * 0.8, sh)
		_box(st, Vector3(sx * ax, 0.82, 0), Vector3(aw * 0.85, 0.1, 0.09), 0.5, -sx * 0.8, sh)
	# neck, head, hat
	_box(st, Vector3(0, 1.48, 0), Vector3(0.1, 0.08, 0.1), 0.5)
	_box(st, Vector3(0, 1.6, 0.01), Vector3(0.19, 0.22, 0.21), 0.5)
	if fem:
		_box(st, Vector3(0, 1.72, 0), Vector3(0.24, 0.12, 0.25), 0.75, 0.0, 0.0, 0.8)
	else:
		_box(st, Vector3(0, 1.715, 0), Vector3(0.34, 0.025, 0.34), 0.75)
		_box(st, Vector3(0, 1.77, 0), Vector3(0.21, 0.1, 0.21), 0.75, 0.0, 0.0, 0.92)
	return st.commit()

static func _box(st: SurfaceTool, c: Vector3, s: Vector3, part: float, swing := 0.0, pivot := 0.0, top_scale := 1.0) -> void:
	var h := s * 0.5
	# eight corners, the top four scaled in x and z (a taper)
	var pts: Array = []
	for k in 8:
		var sx := -1.0 if (k & 1) == 0 else 1.0
		var sy := -1.0 if (k & 2) == 0 else 1.0
		var sz := -1.0 if (k & 4) == 0 else 1.0
		var f := top_scale if sy > 0.0 else 1.0
		pts.append(c + Vector3(sx * h.x * f, sy * h.y, sz * h.z * f))
	var faces := [[0, 4, 6, 2], [1, 3, 7, 5], [0, 1, 5, 4], [2, 6, 7, 3], [0, 2, 3, 1], [4, 5, 7, 6]]
	for fc in faces:
		var a: Vector3 = pts[fc[0]]
		var b: Vector3 = pts[fc[1]]
		var cc: Vector3 = pts[fc[2]]
		var n := (b - a).cross(cc - a).normalized()
		# (wound so the outside faces out: flipped if the cross product points in)
		var q: Array = [pts[fc[0]], pts[fc[1]], pts[fc[2]], pts[fc[3]]]
		if n.dot((a + cc) * 0.5 - c) < 0.0:
			q.reverse()
			n = -n
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for t in tri:
				st.set_normal(n)
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(part, 0))
				st.set_uv2(Vector2(swing, pivot))
				st.add_vertex(q[t])
