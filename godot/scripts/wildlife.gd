# (build 38: "add more mobs like snakes and birds") Life about the place that isn't a town or a fight set up in
# advance. Crows in flocks wheeling over the open country by day (they go to roost at dusk), a few to a flock, each
# beating and gliding on its own; and ash vipers in the scrub: one now and then, out of sight to start with, that
# goes for you if you walk up on it. Snakes are enemies like any other (they can be shot, and drop their meat and
# skin); the crows are only to look at.
class_name Wildlife
extends Node3D

var main
var flocks: Array = []        # [{c: centre, r: radius, h: height, w: angular speed, birds: [[node, ph, off]]}]
var snake_t := 8.0
var snakes: Array = []
static var _crow: Array = []  # body mesh, wing mesh

func setup(m) -> void:
	main = m
	name = "Wildlife"

static func crow_meshes() -> Array:
	if not _crow.is_empty():
		return _crow
	var black := Color(0.06, 0.06, 0.07)
	var st := Beast._new_st()
	Beast._blob(st, Vector3.ZERO, Vector3(0.07, 0.065, 0.16), black, Basis(), 10, 6, 0.06, 2)
	Beast._blob(st, Vector3(0, 0.03, 0.15), Vector3(0.05, 0.05, 0.06), black, Basis(), 8, 6, 0.0)
	Beast._horn(st, Vector3(0, 0.03, 0.2), Vector3(0, -0.15, 1), Vector3(0, -1, 0), 0.06, 0.016, Color(0.1, 0.1, 0.1, 0.0))
	for i in 5:
		Vulture._vane(st, Vector3((i - 2) * 0.012, 0, -0.12), Vector3((i - 2) * 0.15, 0, -1).normalized(), 0.13, 0.03, black)
	var ws := Beast._new_st()
	Beast._blob(ws, Vector3(0.12, 0, 0), Vector3(0.13, 0.015, 0.06), black, Basis(), 8, 4, 0.05)
	for f in 5:
		Vulture._vane(ws, Vector3(0.18 + f * 0.012, 0, 0.02 - f * 0.02), Vector3(1, 0, 0.3 - f * 0.18).normalized(), 0.14, 0.03, black)
	_crow = [st.commit(), ws.commit()]
	return _crow

func _bird() -> Node3D:
	var M := crow_meshes()
	var b := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = M[0]
	body.material_override = Beast.material()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(body)
	for side in [-1.0, 1.0]:
		var w := Node3D.new()
		w.name = "WL" if side < 0 else "WR"
		w.position = Vector3(side * 0.05, 0.02, 0.02)
		w.scale = Vector3(side, 1, 1)
		var wm := MeshInstance3D.new()
		wm.mesh = M[1]
		wm.material_override = Beast.material()
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(wm)
		b.add_child(w)
	b.scale = Vector3.ONE * 1.4
	return b

func _process(d: float) -> void:
	if Game.paused or Game.player == null or Game.area != "world":
		return
	var pp: Vector3 = Game.player.global_position
	var day: float = main.atmos.day if main.atmos else 1.0
	# the flocks: two over the country round you by day, none at night
	var want := 2 if day > 0.35 else 0
	for f in flocks.duplicate():
		if (f.c as Vector3).distance_to(Vector3(pp.x, (f.c as Vector3).y, pp.z)) > 260.0 or flocks.size() > want:
			for b in f.birds:
				(b[0] as Node).queue_free()
			flocks.erase(f)
	while flocks.size() < want:
		var a := randf() * TAU
		var c := pp + Vector3(cos(a), 0, sin(a)) * randf_range(60.0, 140.0)
		c.y = Game.height(c.x, c.z) + randf_range(22.0, 42.0)
		var f := {"c": c, "r": randf_range(14.0, 30.0), "w": randf_range(0.12, 0.22) * (1.0 if randf() < 0.5 else -1.0), "t": randf() * 10.0, "birds": [],
			"drift": Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(0.5, 1.6)}
		for i in randi_range(5, 11):
			var b := _bird()
			add_child(b)
			f.birds.append([b, randf() * TAU, Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4)), randf_range(0.85, 1.15)])
		flocks.append(f)
	for f in flocks:
		f.t = float(f.t) + d
		f.c = (f.c as Vector3) + (f.drift as Vector3) * d
		for b in f.birds:
			var n: Node3D = b[0]
			var t: float = float(f.t) * float(f.w) * float(b[3]) + float(b[1])
			var p: Vector3 = (f.c as Vector3) + Vector3(cos(t), sin(t * 2.3) * 0.08, sin(t)) * float(f.r) + (b[2] as Vector3)
			var vel := Vector3(-sin(t), 0, cos(t)) * signf(float(f.w))
			n.global_position = p
			n.look_at(p + vel, Vector3.UP)
			n.rotate_object_local(Vector3.UP, PI)
			n.rotate_object_local(Vector3.FORWARD, signf(float(f.w)) * 0.35)
			# beat a few strokes, then glide
			var beat := sin(float(f.t) * 9.0 + float(b[1]) * 3.0) * (1.0 if fmod(float(f.t) + float(b[1]), 4.0) < 1.6 else 0.15)
			for side in [-1.0, 1.0]:
				var w := n.get_child(1 if side < 0 else 2) as Node3D
				w.rotation.z = side * (0.15 + beat * 0.6)
	# the snakes
	snake_t -= d
	for s in snakes.duplicate():
		if not is_instance_valid(s) or (s as Node3D).global_position.distance_to(pp) > 160.0:
			if is_instance_valid(s) and not s.dead:
				main.enemies.erase(s)
				s.queue_free()
			snakes.erase(s)
	if snake_t <= 0.0:
		snake_t = randf_range(25.0, 50.0)
		if snakes.size() < 3 and not _in_town(pp) and main.get("events") != null:
			for tries in 6:
				var a := randf() * TAU
				var at := pp + Vector3(cos(a), 0, sin(a)) * randf_range(28.0, 45.0)
				if Frontier.blocked(at.x, at.z) or Frontier.indoors(at.x, at.z) or _in_town(at):
					continue
				var e = main.events._enemy("snake", at.x, at.z, true)
				if e:
					snakes.append(e)
				break

func _in_town(p: Vector3) -> bool:
	for k in Frontier.SITES:
		var s: Array = Frontier.SITES[k]
		if Vector2(p.x - float(s[0]), p.z - float(s[1])).length() < float(s[2]) * 0.8:
			return true
	return false
