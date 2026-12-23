# Sound effects: the same CC0 recordings the WebView build uses. play() is flat (UI, the player's own gun),
# play_at() is positional.
extends Node

var cache: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []

# (build 101) the first script read after a downloaded patch goes on: see shade_globals.gd
func _init() -> void:
	load("res://scripts/shade_globals.gd").ensure()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Soundscape.buses()
	get_tree().node_added.connect(_heard_in)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func stream(name: String) -> AudioStream:
	if cache.has(name):
		return cache[name]
	var s: AudioStream = null
	# (build 105: .ogg first: the new guns are .ogg, and a game updated over an old APK still has the .mp3s they replaced)
	for ext in [".ogg", ".mp3", ".wav"]:
		var path: String = "res://sfx/" + name + ext
		if ResourceLoader.exists(path):
			s = load(path)
			break
	cache[name] = s
	return s

# build 32: the quest cues (new, moved on, done) wait their turn: taking three quests from Ruth at once played three
# stingers over each other. Each starts when the one before has had its say; the same cue twice in a row is played
# once (and a "moved on" right behind a "new" is folded into it)
var _cues: Array = []
var _cue_t := 0.0
const CUE_GAP := {"q_new": 1.5, "q_update": 0.9, "q_done": 2.0}
func cue(name: String) -> void:
	if not _cues.is_empty() and (_cues.back() == name or (name == "q_update" and _cues.back() != "q_update")):
		return
	if _cues.is_empty() and _cue_t > 0.0 and (_last_cue == name or name == "q_update"):
		return
	_cues.append(name)
var _last_cue := ""
var cue_played := 0

func _process(d: float) -> void:
	_pair_tick()
	_cue_t = maxf(0.0, _cue_t - d)
	if _cue_t <= 0.0 and not _cues.is_empty():
		var n: String = _cues.pop_front()
		_last_cue = n
		cue_played += 1
		play(n, -3.0)
		_cue_t = float(CUE_GAP.get(n, 1.2))

# (build 49: "it sounds like an engine is running all the time, certain saves") loop() used to switch looping on in the
# one shared recording, so once the weather had looped the radiation hum (or the radio its static), every one-off play
# of it afterwards looped too and never stopped: the eclipse's and the blood moon's hum, played low and flat for the
# whole world to hear, droned on like an idling engine for the rest of the session, and every load into one started it
# again. Loops now get their own copy of the recording; one-offs always play the recording through once and stop.
func _once(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop or s is AudioStreamMP3 and (s as AudioStreamMP3).loop \
			or s is AudioStreamWAV and (s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
		var c: AudioStream = s.duplicate()
		if c is AudioStreamOggVorbis:
			(c as AudioStreamOggVorbis).loop = false
		elif c is AudioStreamMP3:
			(c as AudioStreamMP3).loop = false
		elif c is AudioStreamWAV:
			(c as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
		return c
	return s

# (build 105) anything in the world that makes a sound of its own (a fire, a radio, a creature) is heard through the
# place it's in
func _heard_in(n: Node) -> void:
	if n is AudioStreamPlayer3D and (n as AudioStreamPlayer3D).bus == &"Master":
		(n as AudioStreamPlayer3D).bus = &"World"

# what's only on the screen (a click, a coin, a quest's cue) is heard plain; the rest rings in the room you're in
const FLAT := ["k_click", "k_page", "k_coins", "k_card", "k_chip", "k_dice", "k_shuffle", "k_switch", "q_", "o_quest", "o_levelup", "o_karma", "o_coin", "o_typing", "o_unlock", "heart", "x_computer", "o_whisper"]
const LOUD := ["pistol", "pistol45", "revolver", "ak", "carbine", "rifle", "sniper", "smg", "smg2", "shotgun", "shotgun2", "x_boom1", "x_boom3", "pistol_far", "rifle_far", "shotgun_far"]
static func bus_of(name: String) -> StringName:
	if name in LOUD:
		return &"Loud"
	for f in FLAT:
		if name.begins_with(f):
			return &"Master"
	return &"World"

func play(name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _once(stream(name)) if stream(name) != null else null
	if s == null:
		return
	for p in pool:
		if not p.playing:
			p.bus = bus_of(name)
			p.stream = s
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return

var hush := false     # (build 40) while the effects are made once at load, out of hearing
func play_at(name: String, pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _once(stream(name)) if stream(name) != null else null
	if s == null or not is_inside_tree() or hush:
		return
	var root := get_tree().current_scene
	if root == null:
		return
	# (build 105) sound takes its time: a shot or a blast a couple of hundred metres off is seen before it's heard
	var cam := get_viewport().get_camera_3d()
	var bus := bus_of(name)
	if bus == &"Master":
		bus = &"World"
	if cam:
		var dist := cam.global_position.distance_to(pos)
		if bus == &"Loud" and dist > 45.0 and not late:
			get_tree().create_timer(dist / 343.0, false, true).timeout.connect(_late.bind(name, pos, vol_db, pitch))
			return
		# with a wall between you and it, it comes dull and lower
		if dist > 3.0 and dist < 120.0 and Game.player and Soundscape.walled(cam.global_position, pos):
			bus = &"Muffled"
			vol_db -= 4.0
	var p: AudioStreamPlayer3D = null
	# players parented to a scene that's since been swapped out (travel, the K-hole) are gone: drop them
	pool3 = pool3.filter(func(q): return is_instance_valid(q))
	for q in pool3:
		if not q.playing:
			p = q
			break
	if p == null:
		if pool3.size() >= 16:
			return
		p = AudioStreamPlayer3D.new()
		p.unit_size = 8.0
		p.max_distance = 120.0
		root.add_child(p)
		pool3.append(p)
	p.stream = s
	p.bus = bus
	p.global_position = pos
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

var late := false
func _late(name: String, pos: Vector3, vol_db: float, pitch: float) -> void:
	late = true
	play_at(name, pos, vol_db, pitch)
	late = false

# (build 105: "ensure sound is stereo") the wind, the rain, the night were one recording played the same in both ears,
# which the ear puts in the middle of the head. Two players of it now, one for each side, half the recording apart and
# a hair different in speed, so the two are never the same and the weather is all round you
const WIDE := ["o_wind", "o_rain", "o_rainroof", "o_night", "o_hum", "o_crowd"]
var _pairs: Array = []      # [left (the one handed out), right]
func _widen(p: AudioStreamPlayer) -> void:
	var q := AudioStreamPlayer.new()
	q.stream = p.stream
	q.volume_db = p.volume_db
	p.bus = &"AmbL"
	q.bus = &"AmbR"
	p.add_child(q)
	q.play(p.stream.get_length() * 0.47)
	_pairs.append([p, q])

func _pair_tick() -> void:
	for i in range(_pairs.size() - 1, -1, -1):
		var e: Array = _pairs[i]
		if not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
			_pairs.remove_at(i)
			continue
		e[1].volume_db = e[0].volume_db
		e[1].pitch_scale = e[0].pitch_scale * 0.983
		if e[0].playing != e[1].playing:
			if e[0].playing:
				e[1].play(fmod(e[0].get_playback_position() + 0.47 * e[0].stream.get_length(), e[0].stream.get_length()))
			else:
				e[1].stop()

func loop(name: String, vol_db: float) -> AudioStreamPlayer:
	var s0 := stream(name)
	if s0 == null:
		return null
	var s: AudioStream = s0.duplicate()
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = w.data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol_db
	add_child(p)
	p.bus = &"World" if not name.begins_with("o_engine") else &"Master"
	p.play()
	if name in WIDE:
		_widen(p)
	return p

func has(name: String) -> bool:
	return stream(name) != null
