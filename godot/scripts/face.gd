# Faces that move (build 31; made over in build 105 with HeadHD's heads: "better mouth movements").
# The mouth says the words. A line is broken into its sounds (m, b, p shut the lips; f, v tuck the lower one under the
# teeth; oo and w purse them; ee and s draw them back; sh pushes them out; ah drops the jaw), each held about as long
# as it's spoken and running into the next, as they do in speech. Where the line is recorded, the voice itself (a
# spectrum analyser on its bus) says how loud it is at each moment, so the mouth opens with the stress and shuts in the
# pauses; where it isn't, the words are said at a speaking pace.
# Each sound is a mix of the face's own muscles, the shapes in the head's mesh:
#   jaw wide round press upper lower funnel | smile sad | blink squint wideeye | raise inner frown
# Face is the per-person node. It also blinks (more when they look away), lets the eyes go where a person's do (yours,
# mostly; a glance aside when they think), lifts the brows on a stressed word, and lets their mood show round the mouth
# and eyes; and HeadLook turns the head toward whoever they're paying attention to.
class_name Face
extends Node

# ---------------------------------------------------------------- the voice, as it plays
static var _an: AudioEffectSpectrumAnalyzerInstance
static var _an_frame := -1
static var _lv := Vector3.ZERO

static func voice_bus() -> String:
	if AudioServer.get_bus_index("Voice") < 0:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "Voice")
		AudioServer.set_bus_send(b, "Master")
		var fx := AudioEffectSpectrumAnalyzer.new()
		fx.buffer_length = 0.1
		fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
		AudioServer.add_bus_effect(b, fx)
	return "Voice"

# (open, wide, round) for the voice playing now, 0..1 each
static var force := Vector3(-1, -1, -1)     # (tests: the mouth held at these, as if speaking)
static func levels() -> Vector3:
	if force.x >= 0.0:
		return force
	var f := Engine.get_process_frames()
	if f == _an_frame:
		return _lv
	_an_frame = f
	if _an == null:
		var b := AudioServer.get_bus_index(voice_bus())
		_an = AudioServer.get_bus_effect_instance(b, 0) as AudioEffectSpectrumAnalyzerInstance
	if _an == null:
		return Vector3.ZERO
	var lo := _an.get_magnitude_for_frequency_range(120, 700).length()
	var mid := _an.get_magnitude_for_frequency_range(700, 2200).length()
	var hi := _an.get_magnitude_for_frequency_range(2600, 7500).length()
	var tot := lo + mid + hi
	var db := linear_to_db(maxf(tot, 1e-6))
	var op := clampf((db + 46.0) / 30.0, 0.0, 1.0)
	var wd := clampf(hi / maxf(tot, 1e-6) * 3.2 - 0.15, 0.0, 1.0) * clampf(op * 3.0, 0.0, 1.0)
	var rd := clampf(lo / maxf(mid + hi, 1e-6) * 0.5 - 0.6, 0.0, 1.0) * clampf(op * 3.0, 0.0, 1.0)
	_lv = Vector3(op, wd, rd)
	return _lv

# ---------------------------------------------------------------- the words, as sounds
const JAW := 0
const WIDE := 1
const ROUND := 2
const PRESS := 3
const UPPER := 4
const LOWER := 5
const FUNNEL := 6
const MOUTH := ["jaw", "wide", "round", "press", "upper", "lower", "funnel"]
# sound: [how long beside the others, jaw, wide, round, press, upper, lower, funnel]
const SOUNDS := {
	"a": [1.25, 0.5, 0.12, 0.0, 0.0, 0.1, 0.2, 0.0], "e": [1.05, 0.3, 0.45, 0.0, 0.0, 0.12, 0.22, 0.0],
	"i": [1.0, 0.2, 0.6, 0.0, 0.0, 0.15, 0.2, 0.0], "o": [1.2, 0.4, 0.0, 0.35, 0.0, 0.0, 0.05, 0.4],
	"u": [1.1, 0.16, 0.0, 0.8, 0.0, 0.0, 0.0, 0.25], "ee": [1.3, 0.16, 0.75, 0.0, 0.0, 0.2, 0.25, 0.0],
	"oo": [1.3, 0.13, 0.0, 0.95, 0.0, 0.0, 0.0, 0.2], "ay": [1.5, 0.36, 0.45, 0.0, 0.0, 0.15, 0.25, 0.0],
	"ow": [1.5, 0.45, 0.0, 0.5, 0.0, 0.0, 0.1, 0.25], "y": [0.8, 0.16, 0.55, 0.0, 0.0, 0.1, 0.15, 0.0],
	"w": [0.8, 0.08, 0.0, 0.9, 0.0, 0.0, 0.0, 0.2], "r": [0.8, 0.14, 0.0, 0.4, 0.0, 0.0, 0.1, 0.25],
	"m": [0.95, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0], "b": [0.75, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0],
	"p": [0.8, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0], "f": [0.95, 0.05, 0.12, 0.0, 0.35, 0.4, 0.0, 0.0],
	"s": [0.95, 0.06, 0.45, 0.0, 0.0, 0.2, 0.4, 0.0], "sh": [1.0, 0.1, 0.0, 0.15, 0.0, 0.1, 0.15, 0.75],
	"th": [0.8, 0.17, 0.1, 0.0, 0.0, 0.1, 0.2, 0.0], "t": [0.65, 0.12, 0.25, 0.0, 0.0, 0.08, 0.2, 0.0],
	"l": [0.75, 0.22, 0.2, 0.0, 0.0, 0.1, 0.15, 0.0], "k": [0.7, 0.22, 0.15, 0.0, 0.0, 0.05, 0.1, 0.0],
	" ": [0.28, 0.04, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], ",": [2.4, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], ".": [4.2, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
}
const PAIRS := {"th": "th", "sh": "sh", "ch": "sh", "ph": "f", "oo": "oo", "ee": "ee", "ea": "ee", "ai": "ay", "ay": "ay", "ei": "ay", "ou": "ow",
	"ow": "ow", "qu": "w", "wh": "w", "ck": "k", "ng": "k", "ll": "l", "ss": "s", "tt": "t", "pp": "p", "bb": "b", "mm": "m", "ff": "f", "ew": "oo", "ue": "oo"}
const ONES := {"a": "a", "e": "e", "i": "i", "o": "o", "u": "u", "y": "y", "w": "w", "r": "r", "m": "m", "b": "b", "p": "p", "f": "f", "v": "f",
	"s": "s", "z": "s", "c": "k", "x": "s", "j": "sh", "t": "t", "d": "t", "n": "t", "l": "l", "k": "k", "g": "k", "q": "k", "h": "k",
	",": ",", ";": ",", ":": ",", "-": ",", ".": ".", "!": ".", "?": ".", " ": " "}
# a line as its sounds and when each one ends, 0..1 of the whole
static func sounds(text: String) -> Array:
	var t := text.to_lower()
	var out: Array = []
	var ends := PackedFloat32Array()
	var sum := 0.0
	var i := 0
	while i < t.length():
		var two := t.substr(i, 2)
		var s := ""
		var n := 1
		if two.length() == 2 and PAIRS.has(two):
			s = PAIRS[two]
			n = 2
		elif t.substr(i, 3) == "igh":
			s = "ay"
			n = 3
		else:
			# (an e at the end of a word is only there for show)
			if t[i] == "e" and i > 1 and not (t[i - 1] in " aeiou") and (i + 1 >= t.length() or t[i + 1] in " .,!?;:'") and not (t[i - 2] in " "):
				i += 1
				continue
			s = ONES.get(t[i], "")
		i += n
		if s == "":
			continue
		if not out.is_empty() and s in [" ", ",", "."] and out[-1] in [" ", ",", "."]:
			if float(SOUNDS[s][0]) > float(SOUNDS[out[-1]][0]):
				sum += float(SOUNDS[s][0]) - float(SOUNDS[out[-1]][0])
				out[-1] = s
				ends[-1] = sum
			continue
		sum += float(SOUNDS[s][0])
		out.append(s)
		ends.append(sum)
	# (the voice stops with the last word, not after a full stop's rest)
	while not out.is_empty() and out[-1] in [" ", ",", "."]:
		out.pop_back()
		ends.resize(ends.size() - 1)
	sum = ends[-1] if not ends.is_empty() else 1.0
	for k in ends.size():
		ends[k] /= sum
	return [out, ends]

static var _said := {}      # the speaker's instance id -> [sounds, ends, start ms, seconds, recorded]
static func say_text(spk: Node, text: String, secs := -1.0) -> void:
	_say(spk, text, secs if secs > 0.0 else maxf(0.6, text.strip_edges().length() / 13.0), false)

# the same for a line with a recording of so many seconds playing
static func say_voice(spk: Node, text: String, secs: float) -> void:
	_say(spk, text, secs, true)

static func _say(spk: Node, text: String, secs: float, recorded: bool) -> void:
	if spk == null or not is_instance_valid(spk) or text.strip_edges().is_empty():
		return
	var S := sounds(text.strip_edges())
	if (S[0] as Array).is_empty():
		return
	_said[spk.get_instance_id()] = [S[0], S[1], Time.get_ticks_msec(), secs, recorded]

static func stop_text(spk: Node = null) -> void:
	if spk == null:
		_said.clear()
	elif is_instance_valid(spk):
		_said.erase(spk.get_instance_id())

# the mouth's seven shapes for what spk is saying this moment, or null when it's nothing
static func shape_now(spk: Node):
	if spk == null:
		return null
	var e = _said.get(spk.get_instance_id())
	if e == null:
		return null
	var el := (Time.get_ticks_msec() - int(e[2])) / 1000.0
	if el > float(e[3]) + 0.1:
		_said.erase(spk.get_instance_id())
		return null
	return shape_at(e, el)

# (the mouth is always on its way from one sound to the next: each counts by how near its own middle is)
static func shape_at(e: Array, el: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(7)
	var snd: Array = e[0]
	var ends: PackedFloat32Array = e[1]
	var secs := float(e[3])
	# (a recording has a breath of quiet at each end)
	var pad := 0.06 if e[4] else 0.0
	var u := clampf((el - pad + 0.035) / maxf(0.1, secs - pad * 2.0), 0.0, 1.0)
	var i := ends.bsearch(u)
	var tot := 0.0
	for k in range(maxi(0, i - 2), mini(snd.size(), i + 3)):
		var a := ends[k - 1] if k > 0 else 0.0
		var half := (ends[k] - a) * 0.5 * secs
		var d := (u - (a + ends[k]) * 0.5) * secs / (half + 0.045)
		var w := exp(-1.6 * d * d)
		tot += w
		var s: Array = SOUNDS[snd[k]]
		for j in 7:
			o[j] += float(s[j + 1]) * w
	for j in 7:
		o[j] /= maxf(tot, 0.0001)
	# lips that are shut are shut, whatever comes before or after
	o[JAW] *= 1.0 - smoothstep(0.35, 0.75, o[PRESS])
	return o

# (open, wide, round), as the talking tree and the tests ask for it
static func text_levels(spk: Node):
	var s = shape_now(spk)
	if s == null:
		return null
	return Vector3(clampf(s[JAW] * 1.7, 0.0, 1.0), s[WIDE], maxf(s[ROUND], s[FUNNEL]))

# ---------------------------------------------------------------- one person's face
static var _cache := {}      # beards given their jaw
var who: Node3D          # the NPC
var skel: Skeleton3D
var head: MeshInstance3D
var mat: ShaderMaterial
var look: HeadLook
var beards: Array = []
var mood := 0.0          # -1 cross .. 1 open and friendly
var raise_t := 0.0       # brows up for a moment (a question)
var w_jaw := 0.0
var cur := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var gaze := Vector2.ZERO
var _g_to := Vector2.ZERO
var _g_t := 0.0
var _blink := 2.0
var _bl := 0.0
var _loud := 0.0
var _avg := 0.2
var _stress := 0.0
var _mood := 0.0
var _wander := Vector2.ZERO
var _idx := {}

# a beard with a "jaw" shape: what hangs below the mouth line turns down about the same hinge as the chin
static func beard_mesh(src: ArrayMesh, g: Dictionary) -> ArrayMesh:
	var key := [src, "beard"]
	if _cache.has(key):
		return _cache[key]
	_cache[key] = src
	if src.get_blend_shape_count() > 0:
		return src
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	out.add_blend_shape("jaw")
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pv := PackedVector3Array()
		pv.resize(v.size())
		var piv := Vector3(0, float(g.y) + 0.012, float(g.z) - 0.075)
		for i in v.size():
			var p := v[i]
			var w := smoothstep(float(g.y) + 0.004, float(g.y) - 0.02, p.y) * smoothstep(0.1, 0.055, absf(p.x))
			pv[i] = piv + (p - piv).rotated(Vector3.RIGHT, 0.2 * w) if w > 0.0 else p
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = pv
		b[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_TANGENT] != null:
			b[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arr[c] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [b], {}, src.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	_cache[key] = out
	return out

static func attach(root: Node3D, npc: Node3D) -> Face:
	var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return null
	var f := Face.new()
	f.name = "Face"
	f.who = npc
	f.skel = sk
	for mi in sk.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		if String(m.name) == "HeadHD":
			f.head = m
			f.mat = m.get_surface_override_material(0) as ShaderMaterial
			for i in (m.mesh as ArrayMesh).get_blend_shape_count():
				f._idx[String((m.mesh as ArrayMesh).get_blend_shape_name(i))] = i
		elif m.has_meta("facial") and m.mesh is ArrayMesh:
			f.beards.append(m)
	# the beard: the part below the mouth swings down with the chin
	if f.head and f.head.mesh.has_meta("mouth"):
		var mo: Array = f.head.mesh.get_meta("mouth")
		for b in f.beards:
			b.mesh = beard_mesh(b.mesh, {"y": mo[0], "z": mo[1]})
		if not f.beards.is_empty() and f.mat:
			f.mat.set_shader_parameter("stubble", 0.9)
	f.look = HeadLook.new()
	f.look.name = "HeadLook"
	sk.add_child(f.look)
	f.look.setup(sk)
	# (build 106) where the eyes really are. They were reckoned from the neck joint, a hand's width too low, and so
	# everyone looked up at you from under their lids
	if f.head and f.look.hd >= 0:
		f.look.eye = sk.get_bone_global_rest(f.look.hd).affine_inverse() * Vector3(0, float(f.head.mesh.get_meta("cut")) + 0.158, 0.062)
	root.add_child(f)
	return f

func _sh(shape: String, w: float) -> void:
	var i: int = _idx.get(shape, -1)
	# (build 33) only when it changes: a face at rest, set the same every frame, still cost a blend pass a frame
	if i >= 0 and absf(head.get_blend_shape_value(i) - w) > 0.004:
		head.set_blend_shape_value(i, w)

func speaking() -> bool:
	var m = Game.main
	if m != null and m.get("chatter") != null and m.chatter.voicing(who):
		return true
	return m != null and m.speaker == who and m.voice_player != null and m.voice_player.playing

func _process(d: float) -> void:
	if who == null or head == null or not is_instance_valid(who):
		return
	# only up close: a face across the street isn't worth the work
	var cam := get_viewport().get_camera_3d()
	var dist2 := cam.global_position.distance_squared_to(who.global_position) if cam else INF
	var near := dist2 < 18.0 * 18.0
	if look:
		look.on = near
	if not near:
		return
	# ---- the mouth
	var tgt := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
	var voiced := speaking() or force.x >= 0.0
	var s = shape_now(who)
	if voiced:
		var lv := levels()
		_avg = lerpf(_avg, maxf(lv.x, 0.12), 1.0 - exp(-0.7 * d))
		if s != null and force.x < 0.0:
			# the words' shapes, opened by how loud the voice is just now; shut when it's quiet
			var loud := clampf(lv.x / maxf(_avg, 0.12), 0.0, 1.7)
			var any := smoothstep(0.03, 0.16, lv.x)
			for j in 7:
				tgt[j] = s[j] * (any if j != JAW else any * lerpf(0.55, 1.15, loud / 1.7) * 1.1)
			_stress = maxf(_stress - d * 2.0, clampf((loud - 1.25) * 2.0, 0.0, 1.0))
		else:
			tgt[JAW] = lv.x * 0.62
			tgt[WIDE] = lv.y * 0.7
			tgt[ROUND] = lv.z * 0.75
			tgt[LOWER] = lv.y * 0.25
	elif s != null:
		tgt = s
	else:
		_stress = maxf(_stress - d * 2.0, 0.0)
	if s == null and not voiced:
		tgt[PRESS] = 0.5      # (at rest the lips meet)
	# lips are quick, the jaw is heavier
	for j in 7:
		var k := 34.0 if j == PRESS else (24.0 if j != JAW else (26.0 if tgt[JAW] > cur[JAW] else 17.0))
		cur[j] = lerpf(cur[j], tgt[j], 1.0 - exp(-k * d))
		_sh(MOUTH[j], clampf(cur[j], 0.0, 1.0))
	w_jaw = cur[JAW]
	for b in beards:
		var bi: int = b.find_blend_shape_by_name("jaw")
		if bi >= 0 and absf(b.get_blend_shape_value(bi) - w_jaw) > 0.004:
			b.set_blend_shape_value(bi, w_jaw * 1.5)
	# ---- the eyes: on whoever they're looking at, darting between their eyes and mouth; away for a moment now and then
	_g_t -= d
	if _g_t <= 0.0:
		var talking := voiced or s != null
		if randf() < (0.3 if talking else 0.22) and not (look and look.has_target and randf() < 0.35):
			_wander = Vector2(randf_range(-0.32, 0.32), randf_range(-0.16, 0.12))
			_g_t = randf_range(0.35, 1.3)
			if randf() < 0.45:
				_blink = minf(_blink, 0.02)
		else:
			_wander = Vector2(randf_range(-0.035, 0.035), randf_range(-0.03, 0.02))
			_g_t = randf_range(0.5, 2.4)
	_g_to = _wander
	if look and look.has_target and look.hd >= 0:
		var g := skel.global_transform * (look.posed if look.seen else skel.get_bone_global_pose(look.hd))
		var f := (g.basis * look.fwd_h).normalized()
		var to := (look.target - g * look.eye).normalized()
		# as the head has it: how far round to the side and how far up
		var up := (g.basis * look.up_h).normalized()
		var side := up.cross(f).normalized()
		_g_to += Vector2(clampf(to.dot(side), -0.36, 0.36), clampf(to.dot(up), -0.2, 0.13))
	# (an eye jumps; it doesn't glide)
	gaze = gaze.lerp(_g_to, 1.0 - exp(-(38.0 if gaze.distance_to(_g_to) > 0.05 else 12.0) * d))
	if mat and dist2 < 100.0:
		mat.set_shader_parameter("gaze", gaze)
	# ---- blinking: every few seconds, now and then twice; the lids follow the eyes down
	_blink -= d
	if _blink <= 0.0:
		_bl = 0.16
		_blink = randf_range(1.6, 5.2) if randf() > 0.15 else 0.3
	if _bl > 0.0:
		_bl -= d
	var bt := clampf(1.0 - _bl / 0.16, 0.0, 1.0)
	var bw := (smoothstep(0.0, 0.35, bt) * (1.0 - smoothstep(0.5, 1.0, bt))) if _bl > 0.0 else 0.0
	# (the upper lid rides on the eye: down with it, up with it, and it never bares the white over the iris)
	_sh("blink", clampf(bw + maxf(0.0, -gaze.y) * 1.1 + 0.05, 0.0, 1.0))
	# ---- what they feel, coming and going slowly
	_mood = lerpf(_mood, mood, 1.0 - exp(-3.0 * d))
	raise_t = maxf(0.0, raise_t - d)
	var up := clampf(raise_t * 1.5, 0.0, 1.0)
	_sh("raise", clampf(up * 0.85 + _stress * 0.35 + maxf(0.0, _mood) * 0.12, 0.0, 1.0))
	_sh("inner", up * 0.25 + maxf(0.0, -_mood) * 0.1)
	_sh("wideeye", (up * 0.22 + _stress * 0.08 + maxf(0.0, gaze.y) * 1.2) * (1.0 - bw))
	_sh("frown", clampf(-_mood, 0.0, 1.0) * 0.8)
	_sh("squint", clampf(-_mood, 0.0, 1.0) * 0.3 + maxf(0.0, _mood) * 0.18)
	_sh("smile", clampf(_mood, 0.0, 1.0) * 0.42 * (1.0 - cur[ROUND]))
	_sh("sad", clampf(-_mood, 0.0, 1.0) * 0.3)

# ---------------------------------------------------------------- the head turned toward something
class HeadLook extends SkeletonModifier3D:
	var neck := -1
	var hd := -1
	var fwd_n := Vector3.FORWARD      # the way the face looks, in each bone's own space (from the rest pose)
	var fwd_h := Vector3.FORWARD
	var up_h := Vector3.UP
	var posed := Transform3D()
	var seen := false
	var eye := Vector3(0, 0.12, 0.06)       # in the head bone's own space
	var target := Vector3.ZERO
	var has_target := false
	var w := 0.0
	var on := true
	const YAW := 1.15
	const PITCH := 0.5

	func setup(sk: Skeleton3D) -> void:
		neck = sk.find_bone("neck_01")
		hd = sk.find_bone("Head")
		if hd < 0:
			return
		# the body faces +Z in its rest pose
		var face := Vector3(0, 0, 1)
		if neck >= 0:
			fwd_n = (sk.get_bone_global_rest(neck).basis.inverse() * face).normalized()
		fwd_h = (sk.get_bone_global_rest(hd).basis.inverse() * face).normalized()
		up_h = (sk.get_bone_global_rest(hd).basis.inverse() * Vector3.UP).normalized()

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or hd < 0:
			return
		w = move_toward(w, 1.0 if (has_target and on) else 0.0, delta * 2.5)
		if w > 0.001:
			var t := sk.global_transform.affine_inverse() * target
			_turn(sk, neck, fwd_n, t, 0.4)
			_turn(sk, hd, fwd_h, t, 0.75)
		# (build 106) how the head's really held once it's turned. The skeleton puts its bones back when it's drawn, so
		# whoever asked it got the head as it was before; the eyes then turned as far again as the head just had, past you
		posed = sk.get_bone_global_pose(hd)
		seen = true

	# turn a bone a share of the way toward the target, within what a neck allows
	func _turn(sk: Skeleton3D, b: int, fwd_b: Vector3, t: Vector3, share: float) -> void:
		if b < 0:
			return
		var g := sk.get_bone_global_pose(b)
		var cur := (g.basis * fwd_b).normalized()
		var want := (t - sk.get_bone_global_pose(hd) * eye).normalized()
		# limits, in the body's frame (yaw about up, then pitch)
		var cy := atan2(cur.x, cur.z)
		var wy := atan2(want.x, want.z)
		var dy := clampf(wrapf(wy - cy, -PI, PI), -YAW, YAW)
		var cp := asin(clampf(cur.y, -1, 1))
		var wp := asin(clampf(want.y, -1, 1))
		var dp := clampf(wp - cp, -PITCH, PITCH)
		var q := Quaternion(Vector3.UP, dy * share * w)
		var side := Vector3.UP.cross(cur).normalized()
		if side.length() > 0.5:
			q = q * Quaternion(side, -dp * share * w)
		var nb := Basis(q) * g.basis
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		sk.set_bone_pose_rotation(b, (pg.basis.inverse() * nb).get_rotation_quaternion())
