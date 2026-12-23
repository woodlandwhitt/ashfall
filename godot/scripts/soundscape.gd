# How the place you're in sounds (build 105: "Lighting and sound. Account for interiors. Ensure sound is stereo").
# Until now every sound went straight to the speaker, a shot in the vault the same as a shot in the desert, and nearly
# every recording was one channel. What's heard now goes through buses that stand for the place:
#   World    everything that makes a noise out there: the room's own reverberation, by how big it is and what of
#   Loud     guns and blasts: out of doors they come back off the hills, once from the left and once from the right
#   Muffled  what's behind a wall: its top taken off
#   AmbL/R   the wind, rain and night, one player for each ear (Sfx._widen); dulled when you're indoors
#   Music    the radio's old one-channel records, opened out
#   Voice    speech (Face listens to it), in the room with you
# The room is measured by looking each way from where you stand, as the light's is (room_light.gd).
class_name Soundscape
extends Node

static var _rv: AudioEffectReverb
static var _ec: AudioEffectDelay
static var _amb_lp: AudioEffectLowPassFilter
static var _made := false

static func _bus(name: String, send: String) -> int:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, send)
	return i

static func buses() -> void:
	if _made:
		return
	_made = true
	# (a bus is mixed into one before it in the list, so the ones sent to come first)
	var w := _bus("World", "Master")
	_rv = AudioEffectReverb.new()
	_rv.dry = 1.0
	_rv.wet = 0.03
	_rv.spread = 1.0
	_rv.hipass = 0.12
	AudioServer.add_bus_effect(w, _rv)
	var l := _bus("Loud", "World")
	_ec = AudioEffectDelay.new()
	_ec.dry = 1.0
	_ec.tap1_active = true
	_ec.tap1_delay_ms = 260.0
	_ec.tap1_level_db = -15.0
	_ec.tap1_pan = -0.75
	_ec.tap2_active = true
	_ec.tap2_delay_ms = 540.0
	_ec.tap2_level_db = -20.0
	_ec.tap2_pan = 0.75
	_ec.feedback_active = true
	_ec.feedback_delay_ms = 610.0
	_ec.feedback_level_db = -19.0
	_ec.feedback_lowpass = 1800.0
	AudioServer.add_bus_effect(l, _ec)
	var m := _bus("Muffled", "World")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 850.0
	AudioServer.add_bus_effect(m, lp)
	var a := _bus("Amb", "Master")
	_amb_lp = AudioEffectLowPassFilter.new()
	_amb_lp.cutoff_hz = 16000.0
	AudioServer.add_bus_effect(a, _amb_lp)
	for s in [["AmbL", -0.85], ["AmbR", 0.85]]:
		var b := _bus(s[0], "Amb")
		var pn := AudioEffectPanner.new()
		pn.pan = s[1]
		AudioServer.add_bus_effect(b, pn)
	var mu := _bus("Music", "Master")
	var se := AudioEffectStereoEnhance.new()
	se.pan_pullout = 1.0
	se.time_pullout_ms = 11.0
	se.surround = 0.0
	AudioServer.add_bus_effect(mu, se)
	var ch := AudioEffectChorus.new()
	ch.voice_count = 2
	ch.dry = 1.0
	ch.wet = 0.16
	for v in 2:
		ch.set_voice_pan(v, -0.9 if v == 0 else 0.9)
		ch.set_voice_delay_ms(v, 17.0 + v * 9.0)
		ch.set_voice_depth_ms(v, 1.2)
		ch.set_voice_rate_hz(v, 0.35 + v * 0.13)
	AudioServer.add_bus_effect(mu, ch)
	Face.voice_bus()
	AudioServer.set_bus_send(AudioServer.get_bus_index("Voice"), "World")

# is there a wall between two points (the last half metre by the sound itself not counted)
static func walled(from: Vector3, to: Vector3) -> bool:
	var m = Game.main
	if m == null or not is_instance_valid(m) or not m.is_inside_tree():
		return false
	var d := to - from
	var ln := d.length()
	if ln < 1.5:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, from + d * ((ln - 0.6) / ln), 1)
	if Game.player:
		q.exclude = [Game.player.get_rid()]
	var h: Dictionary = (m as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
	return not h.is_empty() and not (h.collider is RigidBody3D) and not (h.collider is CharacterBody3D)

var main: Node
var t := 0.0
# how it sounds now, easing toward the place you're in: [room, damping, wet, first echo ms, hills db, weather's top hz]
var cur := [0.3, 0.8, 0.03, 40.0, -15.0, 16000.0]
var want := [0.3, 0.8, 0.03, 40.0, -15.0, 16000.0]
var place := "open"

func setup(m: Node) -> void:
	main = m
	name = "Soundscape"

# the sound of a room this big (metres) of hard stuff (0 a tent, 1 bare concrete and steel)
static func room(size: Vector3, hard: float) -> Array:
	var v := pow(maxf(8.0, size.x * size.y * size.z), 1.0 / 3.0)      # 2 a closet, 5 a shop, 12 a hall
	var big := clampf((v - 2.0) / 14.0, 0.0, 1.0)
	return [clampf(0.22 + big * 0.6 + hard * 0.14, 0.0, 0.95), lerpf(0.85, 0.25, hard), lerpf(0.07, 0.2, big) * lerpf(0.55, 1.35, hard), clampf(v * 2.6, 8.0, 45.0), -60.0, lerpf(1100.0, 700.0, hard)]

func _process(d: float) -> void:
	t -= d
	if t <= 0.0 and Game.player:
		t = 0.6
		var inside: bool = Game.area in ["cells", "vault"] or (main.atmos and main.atmos.enclosed)
		var under: bool = main.atmos and float(main.atmos.get("under")) > 0.5
		if inside or under:
			var b: AABB = main.room_light.measure(Game.player.global_position)
			var hard := 0.35
			place = "room"
			if Game.area == "vault" or under:
				hard = 1.0
				place = "vault"
			elif Game.area == "world" and Vector2(Game.player.global_position.x - 420.0, Game.player.global_position.z + 768.0).length() < 200.0:
				hard = 0.75
				place = "hall"
			want = room(b.size, hard)
		else:
			# open ground: next to nothing comes back, but a shot does, off the hills; among trees even that is soaked up
			var wood: bool = main.atmos and String(main.atmos.reg_name) == "forest"
			place = "forest" if wood else "open"
			want = [0.45, 0.9, 0.045, 60.0, -30.0, 16000.0] if wood else [0.35, 0.8, 0.028, 80.0, -15.0, 16000.0]
	var k := 1.0 - exp(-3.5 * d)
	var far := 0.0
	for i in 6:
		far = maxf(far, absf(float(want[i]) - float(cur[i])) / maxf(0.01, absf(float(want[i]))))
		cur[i] = lerpf(float(cur[i]), float(want[i]), k)
	if far < 0.004:
		return
	_rv.room_size = cur[0]
	_rv.damping = cur[1]
	_rv.wet = cur[2]
	_rv.predelay_msec = cur[3]
	_ec.tap1_level_db = cur[4]
	_ec.tap2_level_db = cur[4] - 5.0
	_ec.feedback_level_db = cur[4] - 5.0
	_amb_lp.cutoff_hz = cur[5]
