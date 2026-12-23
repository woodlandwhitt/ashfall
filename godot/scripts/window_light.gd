# The sun in at the windows (build 106). The town's rooms had panes that glowed and lit nothing. Now each pane on the side
# the sun's on throws its own shape across the boards and up the far wall (room.gdshader asks of every spot whether it
# can see the sun through a pane: no lamp, and the edges are as sharp as they should be), the floor throws some of it
# back up warm (a lamp), and the dust shows the way it came. It goes round with the hour, longer and redder as the sun
# drops, and there's none at night. Only the room you're in is lit; a pane in the shade costs nothing.
class_name WindowLight
extends Node3D

static var _shader: Shader
static var all: Array = []

var panes: Array = []     # [middle, the way into the room]
var bounce: Array = []
var shaft: MeshInstance3D
var floor_y := -60.0
var power := 0.0

# mi: the mesh whose surface i is a room's panes, each a box of 24 points; C: the room
func setup(mi: MeshInstance3D, i: int, C: Dictionary) -> void:
	name = "WindowLight"
	top_level = true
	global_transform = Transform3D.IDENTITY
	floor_y = float(Game.L.consts.CELLS.y)
	var pt := mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var g := mi.global_transform
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var big := AABB()
	for j in range(0, pt.size() - 23, 24):
		var b := AABB(g * pt[j], Vector3.ZERO)
		for q in 24:
			b = b.expand(g * pt[j + q])
		var c := b.get_center()
		var thin_x := b.size.x < b.size.z
		var inn := Vector3(signf(float(C.ox) - c.x), 0, 0) if thin_x else Vector3(0, 0, signf(float(C.oz) - c.z))
		var side := Vector3(0, 0, b.size.z * 0.46) if thin_x else Vector3(b.size.x * 0.46, 0, 0)
		var up := Vector3(0, b.size.y * 0.46, 0)
		c += inn * 0.05
		panes.append([c, inn])
		for k in 5:
			var o := c + side * lerpf(-0.9, 0.9, k / 4.0)
			_slice(st, o - up, o + up)
		for k in 3:
			var o := c + up * lerpf(-0.8, 0.8, k / 2.0)
			_slice(st, o - side, o + side)
		big = b if j == 0 else big.merge(b)
	if panes.is_empty():
		queue_free()
		return
	shaft = MeshInstance3D.new()
	shaft.mesh = st.commit()
	if _shader == null:
		_shader = load("res://scripts/shaft.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("floor_y", floor_y)
	shaft.material_override = m
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.custom_aabb = big.grow(5.0)
	shaft.visible = false
	add_child(shaft)
	all.append(self)

func _exit_tree() -> void:
	all.erase(self)

# a sheet of lit dust: from a line across the pane to where the sun takes it (shaft.gdshader does the going)
func _slice(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	for q in [[a, 0.0, 0.0], [b, 0.0, 1.0], [b, 1.0, 1.0], [a, 0.0, 0.0], [b, 1.0, 1.0], [a, 1.0, 0.0]]:
		st.set_uv(Vector2(q[1], q[2]))
		st.add_vertex(q[0])

func _lamps() -> void:
	for p in panes:
		# (a wide spot looking up from the lit boards. It's a spot and kept out of LightBudget's seven: the renderer
		# counts spots apart from the lamps, eight of each to a mesh, and there are never more than four panes in the sun)
		var o := SpotLight3D.new()
		o.spot_angle = 78.0
		o.spot_angle_attenuation = 0.9
		o.spot_range = 5.5
		o.spot_attenuation = 0.8
		o.light_specular = 0.0
		o.visible = false
		o.set_meta("keep", true)
		add_child(o)
		bounce.append(o)

func _off() -> void:
	if power > 0.0:
		power = 0.0
		shaft.visible = false
		_room(0, PackedVector3Array(), Vector3.RIGHT, Vector3.DOWN, Vector3.ZERO)
		for n in bounce:
			n.visible = false

# sun: the way to the sun; day: how much daylight there is
func shine(sun: Vector3, day: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_to((panes[0] as Array)[0]) < 45.0
	var k := day * smoothstep(0.02, 0.16, sun.y)
	if not near or k < 0.02 or Quality.detail < 1:
		_off()
		return
	if bounce.is_empty():
		_lamps()
	var h := Vector3(-sun.x, 0, -sun.z)
	h = h.normalized() if h.length() > 0.01 else Vector3(1, 0, 0)
	var e := clampf(asin(clampf(sun.y, 0.0, 1.0)), 0.36, 0.62)
	# redder and weaker as it drops
	var low := 1.0 - smoothstep(0.1, 0.55, sun.y)
	var col := Color(1.0, 0.9, 0.74).lerp(Color(1.0, 0.62, 0.32), low)
	var was := power
	power = 0.0
	var dir := Vector3.DOWN
	var lit := PackedVector3Array()
	var way := Vector3.RIGHT
	for i in panes.size():
		var c: Vector3 = panes[i][0]
		var inn: Vector3 = panes[i][1]
		var f := h.dot(inn)
		var w := k * smoothstep(0.05, 0.4, f)
		(bounce[i] as SpotLight3D).visible = w > 0.02
		if w <= 0.02:
			continue
		# (never so far along the wall that it misses the floor)
		var al := h - inn * f
		var flat := (inn + al * clampf(0.7 / maxf(al.length(), 0.01), 0.0, 1.0 / maxf(f, 0.4))).normalized()
		dir = (flat * cos(e) + Vector3.DOWN * sin(e)).normalized()
		if lit.is_empty():
			way = inn
		if inn == way and lit.size() < 4:
			lit.append(c)
		var o := bounce[i] as SpotLight3D
		o.global_transform = Transform3D(Basis.looking_at((Vector3.UP + inn * 0.35).normalized(), inn), c + dir * ((c.y - floor_y - 0.06) / sin(e)))
		o.light_color = col.lerp(Color(1.0, 0.72, 0.48), 0.5)
		o.light_energy = 1.7 * w
		power = maxf(power, w)
	# (a room's windows are a mesh to each wall: the one in the shade leaves the other's sun alone)
	if power > 0.0 or was > 0.0:
		_room(lit.size(), lit, way, dir, Vector3(col.r, col.g, col.b) * 8.0 * power)
	shaft.visible = power > 0.02 and Quality.detail >= 2
	if shaft.visible:
		var m := shaft.material_override as ShaderMaterial
		m.set_shader_parameter("dir", dir)
		m.set_shader_parameter("col", Vector3(col.r, col.g, col.b) * power)

static func _room(n: int, at: PackedVector3Array, way: Vector3, dir: Vector3, col: Vector3) -> void:
	for m in Game.main._room_mats.values():
		m.set_shader_parameter("sun_n", n)
		if n > 0:
			m.set_shader_parameter("sun_c", at)
			m.set_shader_parameter("sun_in", way)
			m.set_shader_parameter("sun_d", dir)
			m.set_shader_parameter("sun_col", col)

static func tick() -> void:
	if all.is_empty() or Game.area != "cells":
		return
	# (there's no sky built indoors: the sun's place comes from the clock)
	var sun := Heavens.dir_at(Game.time)
	var day := clampf(sun.y * 3.0 + 0.25, 0.0, 1.0)
	for w in all:
		if is_instance_valid(w) and w.is_inside_tree():
			w.shine(sun, day)
