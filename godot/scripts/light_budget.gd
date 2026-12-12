# (build 51: "Lights flicker in vault, do a pass to check and fix this everywhere.") The Mobile renderer lights any one
# mesh with at most eight lights, and which eight it picks shifts as you move: the vault's floor and ceiling (one
# piece each, reached by two dozen strip lights), the Spire's walls (every bulb on every floor) and the seventh's
# carpet had lights snapping on and off under you. This keeps the lights that are on to the eight that matter: nearest
# you, on your own floor first. Four times a second it ranks every point and spot light in the area; the top eight
# stay on and the rest are switched off (which is also less work for the phone every frame). A light marked "keep"
# (a muzzle flash, an explosion) is never switched off. A lit light keeps its place until another is clearly nearer,
# and the ones that go are the far ones, so nothing pops where you're looking.
class_name LightBudget
extends Node

const MAX_ON := 7          # and one left for your muzzle flash
const MARGIN := 6.0        # metres nearer another light must be before it takes a place in the eight
var lights: Array[Light3D] = []
var on := {}               # light -> in the eight
var t := 0.0
var dirty := true

func _ready() -> void:
	get_tree().node_added.connect(_added)
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		_added(n)

func _added(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		lights.append(n)
		dirty = true

func _process(d: float) -> void:
	t -= d
	if t > 0.0 and not dirty:
		return
	t = 0.5
	dirty = false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_rank(cam.global_position)
	for l in lights:
		var vis: bool = on.has(l) or l.has_meta("keep")
		if l.visible != vis:
			# one someone else switched off (a burnt-out candle) stays theirs to switch back on
			if vis and not l.has_meta("lb_off"):
				continue
			l.visible = vis
			if vis:
				l.remove_meta("lb_off")
			else:
				l.set_meta("lb_off", true)

func _rank(cp: Vector3) -> void:
	var live: Array[Light3D] = []
	for l in lights:
		if is_instance_valid(l) and l.is_inside_tree():
			live.append(l)
	lights = live
	var scored: Array = []
	for l in lights:
		if l.has_meta("keep"):
			continue
		# a light whose parent is hidden (a floor you're not on, a place not standing) or that's dark isn't in it
		var par := l.get_parent() as Node3D
		if (par != null and not par.is_visible_in_tree()) or l.light_energy <= 0.0 or (not l.visible and not l.has_meta("lb_off")):
			continue
		var p := l.global_position
		var dd := p.distance_to(cp)
		# another floor of a building counts as far away
		if absf(p.y - cp.y) > 3.5:
			dd += 25.0
		var r: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		if dd - r > 70.0:
			continue
		scored.append([dd - (MARGIN if on.has(l) else 0.0), l])
	scored.sort_custom(func(a, b): return a[0] < b[0])
	var keep := {}
	for i in mini(MAX_ON, scored.size()):
		keep[scored[i][1]] = true
	on = keep
