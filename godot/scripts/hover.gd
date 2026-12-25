class_name Hover
extends Node3D
# Build 111: what keeps a drone up: its fans turn, it bobs, it leans into the way it's going, and shot down it drops, sparking
var fans: Array[Node3D] = []
var lamp: SpotLight3D
var mat: ShaderMaterial
var high := 1.35
var phase := 0.0
var _t := 0.0
var _was := Vector3.INF
var _vel := Vector3.ZERO
var _fall := -1.0
var _vy := 0.0

func _process(d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var far := cam == null or cam.global_position.distance_squared_to(global_position) > 3600.0
	_t += d
	if _fall >= 0.0:
		_down(d)
		return
	if far:
		return
	for i in fans.size():
		fans[i].rotate_object_local(Vector3.UP, d * (31.0 if i % 2 == 0 else -29.0))
	var p := get_parent() as Node3D
	var at := p.global_position
	if _was != Vector3.INF and d > 0.0:
		var v := (at - _was) / d
		if v.length() < 14.0:
			_vel = _vel.lerp(v, minf(1.0, d * 4.0))
	_was = at
	position.y = high + sin(_t * 1.7 + phase) * 0.055 + sin(_t * 0.73 + phase) * 0.04
	var l := p.global_transform.basis.orthonormalized().inverse() * _vel
	rotation.x = lerpf(rotation.x, clampf(l.z * 0.055, -0.32, 0.32) + sin(_t * 1.1 + phase) * 0.02, minf(1.0, d * 5.0))
	rotation.z = lerpf(rotation.z, clampf(-l.x * 0.055, -0.32, 0.32) + sin(_t * 0.9) * 0.02, minf(1.0, d * 5.0))

func down() -> void:
	if _fall >= 0.0:
		return
	_fall = 0.0
	_vy = 1.4
	if lamp:
		lamp.queue_free()
		lamp = null
	# (its own copy of the paint, with the lamps out)
	mat = mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("lit", 0.0)
	for mi in find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat

func _down(d: float) -> void:
	_fall += d
	if _fall > 4.0:
		set_process(false)
		return
	var ground := 0.24
	for i in fans.size():
		fans[i].rotate_object_local(Vector3.UP, d * 30.0 * maxf(0.0, 1.0 - _fall * (0.7 + 0.3 * i)))
	if position.y > ground or _vy > 0.0:
		_vy -= 9.8 * d
		position.y = maxf(ground, position.y + _vy * d)
		rotation.x += d * 1.1
		rotation.z += d * (2.6 if phase > PI else -2.6)
		if position.y <= ground and _vy < -1.2:
			_vy *= -0.28
			Sfx.play_at("b_metal1", global_position, 0.0, randf_range(0.7, 0.85))
			if Game.main:
				Game.main._puff(global_position, Vector3.UP, Color(1.0, 0.8, 0.35, 0.95), 14, 3.5)
	else:
		rotation.x = lerpf(rotation.x, 0.14, minf(1.0, d * 6.0))
		rotation.z = lerpf(rotation.z, 0.42 if phase > PI else -0.42, minf(1.0, d * 6.0))
