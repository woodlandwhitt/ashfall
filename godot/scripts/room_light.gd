# Light that has been round the room (build 105). Indoors the shade was one flat colour, the same on the ceiling as
# under the table, which is the surest sign of a game. Two things stand in for the light a real room passes about:
#  - fill() : indoors (the vault, the town's rooms) the shade comes from every side as those sides would give it: cool
#    from the ceiling the lamps wash, warm up off the boards, so a face, a box, a table has a light side and a dark one
#    even where no lamp reaches it. It costs nothing: it's the sky's own light, with a room's colours for a sky.
#  - a probe : the room you're in is looked at once, from where you stand (six small pictures, taken over six frames),
#    and what's polished in it (tiles, lino, glass, metal) shines with the room and not with nothing. One probe, taken
#    again when you go into another room or the light changes, on High and Ultra.
# (The probe could light the shade too, but what it sees is only what the lamps left, and rooms went black in the corners.)
class_name RoomLight
extends Node3D

const EVERY := 0.4
const REACH := 26.0
var main: Node
var probe: ReflectionProbe
var t := 0.0
var box := AABB()
var on := false
var lit_day := -1.0
var taken := 0          # how many times it has been looked at (the test's)

static func fill(env: Environment, up: Color, side: Color, down: Color, energy: float) -> void:
	var sh := Shader.new()
	sh.code = """shader_type sky;
uniform vec3 up_c : source_color;
uniform vec3 side_c : source_color;
uniform vec3 down_c : source_color;
void sky() {
	float y = EYEDIR.y;
	COLOR = y > 0.0 ? mix(side_c, up_c, smoothstep(0.0, 0.75, y)) : mix(side_c, down_c, smoothstep(0.0, 0.75, -y));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("up_c", up)
	m.set_shader_parameter("side_c", side)
	m.set_shader_parameter("down_c", down)
	var sky := Sky.new()
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

func setup(m: Node) -> void:
	main = m
	name = "RoomLight"
	probe = ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.interior = false
	probe.box_projection = true
	probe.enable_shadows = false
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.max_distance = 40.0
	probe.blend_distance = 0.4
	probe.visible = false
	add_child(probe)

# how far the room goes from a point each way: two looks a side, over the furniture's heads, the nearer counting
func measure(p: Vector3) -> AABB:
	var sp := get_world_3d().direct_space_state
	var o := p + Vector3(0, 1.95, 0)
	var ex: Array = [Game.player.get_rid()] if Game.player else []
	var far := func(d: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(o, o + d * REACH, 1)
		q.exclude = ex
		var h := sp.intersect_ray(q)
		return o.distance_to(h.position) if h else REACH
	var up: float = minf(far.call(Vector3.UP), 9.0)
	var a := Vector3(far.call(Vector3.LEFT), 1.95, far.call(Vector3.FORWARD))
	var b := Vector3(far.call(Vector3.RIGHT), up, far.call(Vector3.BACK))
	return AABB(o - a, a + b)

# (build 106) the corners' shade (surf.gdshaderinc room_ao) eases to the room you walk into
var _lo := Vector3.ZERO
var _hi := Vector3.ZERO
var _set := false
func _corners(d: float) -> void:
	if not on:
		if _set:
			_set = false
			RenderingServer.global_shader_parameter_set("room_lo", Vector3.ZERO)
			RenderingServer.global_shader_parameter_set("room_hi", Vector3.ZERO)
		return
	var k := 1.0 if not _set or _lo.distance_to(box.position) > 30.0 else 1.0 - exp(-5.0 * d)
	if _set and _lo.distance_to(box.position) + _hi.distance_to(box.end) < 0.02:
		return
	_set = true
	_lo = _lo.lerp(box.position, k)
	_hi = _hi.lerp(box.end, k)
	RenderingServer.global_shader_parameter_set("room_lo", _lo)
	RenderingServer.global_shader_parameter_set("room_hi", _hi)

func _process(d: float) -> void:
	_corners(d)
	t -= d
	if t > 0.0 or main == null or Game.player == null:
		return
	t = EVERY
	WindowLight.tick()
	# High and Ultra (it's read at every pixel of the room), and only with walls round you
	var want: bool = Quality.detail >= 2 and (Game.area == "cells" or Game.area == "vault" or (main.atmos and main.atmos.enclosed))
	if not want:
		if on:
			on = false
			probe.visible = false
			box = AABB()
		return
	var p: Vector3 = Game.player.global_position
	var day: float = main.atmos.day if main.atmos else 1.0
	# (in a hall or a corridor it moves with you, a stretch at a time)
	if on and box.grow(-0.3).has_point(p + Vector3.UP) and p.distance_to(probe.global_position) < 9.0 and absf(day - lit_day) < 0.25:
		return
	var b := measure(p)
	if b.size.x < 1.2 or b.size.z < 1.2:
		return
	box = b
	lit_day = day
	on = true
	taken += 1
	# as wide as the room and a hand's breadth into its walls, so they're lit by it as well
	probe.size = b.size + Vector3(0.7, 0.7, 0.7)
	var c := b.get_center()
	probe.global_position = c
	# seen from about where your eyes are, not from inside whatever stands in the middle
	var e := p + Vector3(0, 1.7, 0) - c
	probe.origin_offset = Vector3(clampf(e.x, -b.size.x * 0.3, b.size.x * 0.3), clampf(e.y, -b.size.y * 0.3, b.size.y * 0.3), clampf(e.z, -b.size.z * 0.3, b.size.z * 0.3))
	probe.visible = true
	# (UPDATE_ONCE takes it again whenever it's touched)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
