# build 31: picking things up. The loose things lying about (a tyre, a can, a crate, a cone, a bucket) can be lifted:
# look at one within reach and USE. It's held out in front of you, swinging a little as you turn, and bumps into
# things rather than through them (held by a spring, not glued to your hands); USE again sets it down, FIRE throws
# it. A thrown thing hurts whatever it hits as hard as it was going; a crate thrown hard enough breaks.
class_name Carry
extends Node

const REACH := 2.6
const HOLD := 1.45
const MAX_MASS := 30.0
var main
var held: RigidBody3D = null
var _flying: Array = []       # thrown, still hurting what they hit: [body, until]

func setup(m) -> void:
	main = m
	name = "Carry"

# a loose thing you're looking at, close enough to pick up
func aimed() -> RigidBody3D:
	if held != null or Game.player == null:
		return null
	var cam: Camera3D = Game.player.cam
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * REACH, 1)
	q.exclude = [Game.player.get_rid()]
	var h: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	var c = h.get("collider")
	if c is RigidBody3D and (c as Node).is_in_group("havoc") and (c as RigidBody3D).mass <= MAX_MASS:
		return c
	return null

static func label_for(b: RigidBody3D) -> String:
	return "Pick up the " + String(b.get_meta("kind", "thing")).replace("fuelcan", "fuel can")

func pick(b: RigidBody3D) -> void:
	if b == null or not is_instance_valid(b):
		return
	held = b
	if b is HavocBody:
		(b as HavocBody).held = true
	b.sleeping = false
	b.gravity_scale = 0.0
	b.angular_damp = 6.0
	b.linear_damp = 4.0
	b.add_collision_exception_with(Game.player)
	Sfx.play("k_cloth1", -12.0, 1.1)

func drop(throw := false) -> void:
	var b := held
	held = null
	if b == null or not is_instance_valid(b):
		return
	b.gravity_scale = 1.0
	b.angular_damp = 0.4
	b.linear_damp = 0.05
	var cam: Camera3D = Game.player.cam
	if throw:
		var fw := -cam.global_basis.z
		# a can goes a long way, a tyre not so far
		var v := clampf(20.0 - b.mass * 0.45, 7.0, 17.0)
		b.linear_velocity = fw * v + Vector3.UP * 1.2 + Game.player.velocity * 0.5
		b.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
		b.contact_monitor = true
		b.max_contacts_reported = 3
		if not b.body_entered.is_connected(_hit.bind(b)):
			b.body_entered.connect(_hit.bind(b))
		_flying.append([b, Time.get_ticks_msec() + 2500])
		Sfx.play(["k_cloth1", "k_cloth2"][randi() % 2], -6.0, 0.8)
	if b is HavocBody:
		(b as HavocBody).let_go()
	# (let it clear you before it can touch you again)
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(b) and Game.player:
			b.remove_collision_exception_with(Game.player))

# something thrown hits something: as hard as it was going
func _hit(other: Node, b: RigidBody3D) -> void:
	if not is_instance_valid(b):
		return
	var still := false
	for f in _flying:
		if f[0] == b and Time.get_ticks_msec() < int(f[1]):
			still = true
	if not still:
		return
	var v := b.linear_velocity.length()
	if v < 4.0:
		return
	if other != null and other.has_method("hit") and "dead" in other and not other.dead:
		var dmg := v * b.mass * 0.12 + 4.0
		other.hit(dmg, b.global_position, b.linear_velocity.normalized())
		if "hostile" in other and not other.hostile and other.has_method("alert"):
			other.alert()
		Sfx.play_at("p_thud2", b.global_position, -4.0, randf_range(0.9, 1.1))
	if String(b.get_meta("kind", "")) == "crate" and v > 9.0:
		Havoc.splinter(b, b.linear_velocity)

func _physics_process(d: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		if not is_instance_valid(_flying[i][0]) or Time.get_ticks_msec() > int(_flying[i][1]):
			_flying.remove_at(i)
	if held == null:
		return
	if not is_instance_valid(held) or Game.player == null or Game.hp <= 0:
		held = null
		return
	var cam: Camera3D = Game.player.cam
	var want := cam.global_position - cam.global_basis.z * HOLD - cam.global_basis.y * 0.25
	var off := want - held.global_position
	# snagged on something, or left behind: it's let go
	if off.length() > 1.6:
		drop()
		return
	held.linear_velocity = (off * 14.0).limit_length(12.0) + Game.player.velocity
	# it turns slowly to sit square to you
	var yaw := Basis(Vector3.UP, cam.global_rotation.y)
	var dq := (yaw * held.global_basis.inverse()).get_rotation_quaternion()
	held.angular_velocity = dq.get_axis() * dq.get_angle() * 4.0 if dq.get_angle() > 0.01 else Vector3.ZERO
