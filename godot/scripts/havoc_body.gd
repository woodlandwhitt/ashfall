# A loose thing that knows how hard it's been hit (build 105: "drastically overhaul the physics engine"). The physics
# engine works out every contact's push anyway; this reads it as it happens, so what a thing does is the impact's own
# doing: how loud it lands, whether it breaks, the dust it knocks up, the rattle of it rolling. It only runs while the
# thing is moving: asleep, it costs nothing.
class_name HavocBody
extends RigidBody3D

var kind := ""
var held := false          # in somebody's hands: the tug of being carried isn't a blow
var tough := 1e9             # the change of speed (m/s) that breaks it, 1e9 never
var _last := 0.0
var _roll := 0.0
var _v := Vector3.ZERO

# put down or thrown: it starts out at the speed it leaves the hands with
func let_go() -> void:
	held = false
	_v = linear_velocity

func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	var n := s.get_contact_count()
	var v := s.linear_velocity
	if n == 0 or held:
		_v = v
		return
	var j := 0.0
	var at := Vector3.ZERO
	var up := Vector3.UP
	for i in n:
		var k := s.get_contact_impulse(i).length()
		if k > j:
			j = k
			at = s.get_contact_collider_position(i)
			up = s.get_contact_local_normal(i)
	# (its own weight resting on the ground is a push as well, every step: only what's over that counts)
	var dv := maxf(j * s.inverse_mass - 9.8 * s.step * 2.0, (v - _v).length() - 9.8 * s.step * 2.0)
	_v = v
	var now := Time.get_ticks_msec() * 0.001
	if dv > 0.9 and now - _last > 0.09:
		_last = now
		Havoc.hit.call_deferred(self, dv, at, up)
	elif now - _last > 0.1:
		# rolling and scraping: a knock every so far, quieter the slower
		var sp := v.length()
		_roll += (sp + s.angular_velocity.length() * 0.12) * s.step
		if sp > 0.7 and _roll > 0.75:
			_roll = 0.0
			_last = now
			Havoc.rattle.call_deferred(self, sp)
	# a thing that's nearly stopped stops: no endless creeping down a slope a person wouldn't notice
	if v.length_squared() < 0.012 and s.angular_velocity.length_squared() < 0.03 and n >= 2:
		s.linear_velocity = v * 0.8
		s.angular_velocity *= 0.8
