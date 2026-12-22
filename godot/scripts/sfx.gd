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
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func stream(name: String) -> AudioStream:
	if cache.has(name):
		return cache[name]
	var s: AudioStream = null
	for ext in [".mp3", ".ogg", ".wav"]:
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

func play(name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _once(stream(name)) if stream(name) != null else null
	if s == null:
		return
	for p in pool:
		if not p.playing:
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
	p.global_position = pos
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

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
	p.play()
	return p

func has(name: String) -> bool:
	return stream(name) != null
