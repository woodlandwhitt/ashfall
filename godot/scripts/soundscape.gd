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
static var _v_eq: AudioEffectEQ6
static var _v_pan: AudioEffectPanner
static var _v_ec: AudioEffectDelay
static var _v_rv: AudioEffectReverb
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
	# (build 106: "realistic interior voice reverb") a voice has a chain of its own (Face's analyser stays first): the
	# room's own tone on it, which side of you it comes from, the first bounce off the wall to your left and to your
	# right, then the room ringing. All worked out from the room you're both in (_voice)
	var v := AudioServer.get_bus_index("Voice")
	AudioServer.set_bus_send(v, "Master")
	_v_eq = AudioEffectEQ6.new()
	AudioServer.add_bus_effect(v, _v_eq)
	_v_pan = AudioEffectPanner.new()
	AudioServer.add_bus_effect(v, _v_pan)
	_v_ec = AudioEffectDelay.new()
	_v_ec.dry = 1.0
	_v_ec.tap1_active = true
	_v_ec.tap2_active = true
	_v_ec.tap1_level_db = -60.0
	_v_ec.tap2_level_db = -60.0
	_v_ec.tap1_pan = -0.9
	_v_ec.tap2_pan = 0.9
	_v_ec.feedback_active = false
	AudioServer.add_bus_effect(v, _v_ec)
	_v_rv = AudioEffectReverb.new()
	_v_rv.dry = 1.0
	_v_rv.wet = 0.01
	_v_rv.spread = 1.0
	_v_rv.hipass = 0.2
	AudioServer.add_bus_effect(v, _v_rv)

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

# what a voice does in a room of this size (metres), r metres from you. soak: how much of the sound its surfaces take
# (0.05 bare concrete and steel, 0.2 boards and paper, 0.6 canvas). [seconds it rings, wet share, ms before it starts]
# (Sabine: the bigger the room and the harder it is the longer; and past the "critical distance" you hear more of the
# room than of the person)
static func voice_room(size: Vector3, soak: float, r: float) -> Array:
	var V := maxf(6.0, size.x * size.y * size.z)
	var S := 2.0 * (size.x * size.y + size.y * size.z + size.x * size.z)
	var rt := clampf(0.161 * V / (S * soak + 0.004 * V), 0.12, 3.2)
	var rc := 0.057 * sqrt(V / rt)
	return [rt, clampf(0.13 * r / maxf(rc, 0.3), 0.02, 0.42), clampf(pow(V, 1.0 / 3.0) * 2.2, 3.0, 40.0)]

var box := AABB()
var soak := 0.2
var v_now := [0.2, 0.01, 10.0, -60.0, -60.0, 8.0, 8.0, 0.0]      # rings, wet, before, left bounce db, right db, left ms, right ms, side
func _voice(d: float) -> void:
	var cam := Game.player.cam as Camera3D
	if cam == null:
		return
	var r := 1.6
	var side := 0.0
	var spk = main.get("speaker")
	if is_instance_valid(spk) and spk is Node3D and (spk as Node3D).is_inside_tree():
		var to: Vector3 = (spk as Node3D).global_position + Vector3.UP * 1.55 - cam.global_position
		r = clampf(to.length(), 0.6, 25.0)
		side = clampf(cam.global_basis.x.dot(to / maxf(r, 0.01)), -1.0, 1.0) * 0.55
	var w := [0.2, 0.012, 20.0, -60.0, -60.0, 8.0, 8.0, side]
	if box.size.x > 0.0:
		var vr := voice_room(box.size, soak, r)
		w[0] = vr[0]
		w[1] = vr[1]
		w[2] = vr[2]
		# the walls to your left and right: how much further the sound goes by way of each, and what's left of it
		var p := cam.global_position
		var rt3 := cam.global_basis.x
		for k in 2:
			var dr := rt3 * (1.0 if k == 1 else -1.0)
			var wall := 30.0
			for ax in 3:
				if absf(dr[ax]) > 0.05:
					wall = minf(wall, absf(((box.end[ax] if dr[ax] > 0.0 else box.position[ax]) - p[ax]) / dr[ax]))
			var way := sqrt(r * r + 4.0 * wall * wall)
			w[5 + k] = clampf((way - r) / 0.343, 3.0, 90.0)
			w[3 + k] = clampf(20.0 * log(r / way) / log(10.0) + 10.0 * log(1.0 - minf(soak, 0.9)) / log(10.0) - 3.0, -40.0, -5.0)
	var e := 1.0 - exp(-5.0 * d)
	var far := 0.0
	for i in 8:
		far = maxf(far, absf(float(w[i]) - float(v_now[i])))
		v_now[i] = lerpf(float(v_now[i]), float(w[i]), e)
	if far < 0.003:
		return
	# (how hard its echoes feed back for that many seconds: about 32 ms round)
	_v_rv.room_size = clampf((pow(10.0, -3.0 * 0.032 / float(v_now[0])) - 0.7) / 0.28, 0.0, 1.0)
	_v_rv.damping = clampf(0.25 + soak * 1.6, 0.2, 0.95)
	_v_rv.wet = v_now[1]
	_v_rv.predelay_msec = v_now[2]
	_v_ec.tap1_level_db = v_now[3]
	_v_ec.tap2_level_db = v_now[4]
	_v_ec.tap1_delay_ms = v_now[5]
	_v_ec.tap2_delay_ms = v_now[6]
	_v_pan.pan = v_now[7]
	# close walls thicken the low of a voice; distance thins its top
	var small := clampf(1.0 - pow(maxf(8.0, box.size.x * box.size.y * box.size.z), 1.0 / 3.0) / 9.0, 0.0, 1.0) if box.size.x > 0.0 else 0.0
	_v_eq.set_band_gain_db(1, small * 2.0)
	_v_eq.set_band_gain_db(2, small * 1.2)
	_v_eq.set_band_gain_db(5, -clampf((r - 2.0) * 0.5, 0.0, 9.0))

func _process(d: float) -> void:
	if Game.player and _v_rv:
		_voice(d)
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
			box = b
			soak = 0.075 if place == "vault" else (0.13 if place == "hall" else 0.2)
		else:
			# open ground: next to nothing comes back, but a shot does, off the hills; among trees even that is soaked up
			var wood: bool = main.atmos and String(main.atmos.reg_name) == "forest"
			place = "forest" if wood else "open"
			box = AABB()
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
