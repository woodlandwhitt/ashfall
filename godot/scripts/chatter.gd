# The towns talking among themselves (build 32). Now and then two people who live near each other walk over and
# have a conversation (data from the story layer's CHATTER): out loud, in their own voices, a line at a time, with
# the words over the speaker's head when you're close enough to make them out. They turn to each other, talk with
# their hands, and go back to what they were doing. Some of it is just talk. Some of it, overheard, is the start of
# something: stand near enough to catch the line that matters and the quest is yours.
class_name Chatter
extends Node

const HEAR := 11.0          # close enough to make out the words
const NEAR := 30.0          # close enough that it's worth doing (they talk whether you listen or not, but only
                            # where you might)
const COOL := 240.0         # a conversation isn't had again for this long
var main
var check_t := 6.0
var live := {}              # the one going on: {c, a, b, i, t, wait, heard}
var cool := {}
var heard_n := 0            # lines you've been close enough to hear (tests)
var log_lines: Array = []   # every line said, for the tests
var player3: AudioStreamPlayer3D
var sub: Label3D

func setup(m) -> void:
	main = m
	player3 = AudioStreamPlayer3D.new()
	player3.bus = Face.voice_bus()
	player3.unit_size = 4.0
	player3.max_distance = 26.0
	player3.volume_db = 2.0
	m.add_child(player3)
	sub = Label3D.new()
	sub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sub.font_size = 40
	sub.pixel_size = 0.0032
	sub.outline_size = 10
	sub.modulate = Color(1.0, 0.95, 0.82)
	sub.outline_modulate = Color(0.05, 0.04, 0.03, 0.9)
	sub.width = 700.0
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.visible = false
	sub.no_depth_test = false
	sub.fixed_size = false
	m.add_child(sub)

static func convos() -> Array:
	return Game.STORY.get("chatter", [])

func _npc(id: String):
	for n in main.npcs:
		if is_instance_valid(n) and String(n.id) == id:
			return n
	return null

func _free(n) -> bool:
	return n != null and is_instance_valid(n) and not n.follow and not n.hostile and not n.talking and n.get("agent") != null and n.life == "home"

# (dev) start one now: that one, or the nearest that can be had; both people within 60 m of you
func force(id: String) -> String:
	if not live.is_empty():
		_end(false)
	var pp: Vector3 = Game.player.global_position
	var best = null
	var bd := 1e9
	for c in convos():
		if id != "" and String(c.id) != id:
			continue
		var a = _npc(String(c.a))
		var b = _npc(String(c.b))
		if a == null or b == null or not _free(a) or not _free(b):
			continue
		var d: float = ((a.global_position + b.global_position) * 0.5).distance_to(pp)
		if d < 60.0 and d < bd:
			bd = d
			best = [c, a, b]
	if best == null:
		return "nobody to have that conversation near you" if id != "" else "no two people free to talk near you"
	cool.erase(String(best[0].id))
	start(best[0], best[1], best[2])
	return "%s and %s are going to talk (%s)" % [String(best[1].display_name), String(best[2].display_name), String(best[0].id)]

func _ok(c: Dictionary) -> bool:
	if c.get("once", false) and Game.flags.get("chat_" + String(c.id), 0):
		return false
	if c.has("quest") and Game.known(String(c.quest)):
		return false
	if float(cool.get(String(c.id), -1e9)) > Time.get_ticks_msec() / 1000.0:
		return false
	return true

func _process(d: float) -> void:
	if main == null or Game.player == null or Game.area != "world":
		return
	if not live.is_empty():
		_run(d)
		return
	check_t -= d
	if check_t > 0.0:
		return
	check_t = randf_range(7.0, 14.0)
	if main.in_dialog() or main.town == null:
		return
	var pp: Vector3 = Game.player.global_position
	var cs := convos().duplicate()
	cs.shuffle()
	# the ones that lead somewhere first, so they aren't lost behind the small talk
	cs.sort_custom(func(x, y): return x.has("quest") and not y.has("quest"))
	for c in cs:
		if not _ok(c):
			continue
		var a = _npc(String(c.a))
		var b = _npc(String(c.b))
		if not _free(a) or not _free(b):
			continue
		var mid: Vector3 = (a.global_position + b.global_position) * 0.5
		if a.global_position.distance_to(b.global_position) > 34.0 or mid.distance_to(pp) > (18.0 if c.has("quest") else NEAR):
			continue
		if not main.town.ready_at(a.global_position) or not main.town.ready_at(b.global_position):
			continue
		start(c, a, b)
		return

# send the two of them to meet, and wait for them to get there
func start(c: Dictionary, a, b) -> void:
	var sp: Array = main.town.chat_spots(a.global_position, b.global_position)
	sp[0].who = a
	sp[1].who = b
	sp[0]["mate"] = b
	sp[1]["mate"] = a
	sp[0]["first"] = true
	sp[0]["convo"] = String(c.id)
	sp[1]["convo"] = String(c.id)
	a.spot = sp[0]
	a.life = "go"
	a.agent.target_position = main.town.closest(sp[0].p)
	a.stuck_t = 0.0
	a.last_p = a.global_position
	b.invite(sp[1])
	live = {"c": c, "a": a, "b": b, "i": -1, "t": 0.0, "wait": 30.0, "heard": false}

func _run(d: float) -> void:
	var a = live.a
	var b = live.b
	if not is_instance_valid(a) or not is_instance_valid(b) or a.talking or b.talking or a.hostile or b.hostile:
		_end(false)
		return
	if int(live.i) < 0:
		# walking over
		live.wait = float(live.wait) - d
		if a.life == "act" and b.life == "act" and a.spot.get("convo") == live.c.id:
			live.i = 0
			live.t = 0.6
		elif float(live.wait) <= 0.0 or (a.life == "home" and b.life == "home"):
			_end(false)
		return
	# keep them talking (the chat would otherwise end on its own clock)
	a.life_t = maxf(a.life_t, 5.0)
	b.life_t = maxf(b.life_t, 5.0)
	live.t = float(live.t) - d
	if sub.visible:
		var sp = live.get("spk")
		if sp and is_instance_valid(sp):
			sub.global_position = sp.global_position + Vector3.UP * (2.15 * float(sp.model.scale.y))
		var pd: float = sub.global_position.distance_to(Game.player.global_position)
		sub.modulate.a = clampf((HEAR + 2.0 - pd) / 3.0, 0.0, 1.0)
	if float(live.t) > 0.0:
		return
	var lines: Array = live.c.lines
	var i: int = live.i
	if i >= lines.size():
		_end(true)
		return
	var who := String(lines[i][0])
	var text := String(lines[i][1])
	var spk = a if String(a.id) == who else b
	var other = b if spk == a else a
	live.spk = spk
	live.i = i + 1
	log_lines.append([who, text])
	# the speaker talks with their hands and their face; the other listens and looks at them
	spk.body_for(text)
	spk.gesture_t = maxf(spk.gesture_t, 0.0)
	spk.look_at_mate = other
	other.look_at_mate = spk
	var dur := 1.3 + text.length() * 0.055
	var p: String = main.voice_path(text, who)
	player3.stop()
	if ResourceLoader.exists(p):
		var st: AudioStream = load(p)
		player3.stream = st
		player3.global_position = spk.global_position + Vector3.UP * 1.6
		player3.play()
		dur = st.get_length() + 0.45
		Face.say_voice(spk, main.spoken(text), st.get_length())
	else:
		# (build 79) no recording: their mouth goes with the words while the line hangs over them
		var said: String = main.spoken(text)
		if not said.is_empty():
			Face.say_text(spk, said, said.length() * 0.055)
	chat_voice_of = spk
	sub.text = text
	sub.visible = true
	sub.global_position = spk.global_position + Vector3.UP * (2.15 * float(spk.model.scale.y))
	live.t = dur
	# close enough to hear it
	var near: bool = spk.global_position.distance_to(Game.player.global_position) < HEAR
	if near:
		heard_n += 1
	if near and live.c.has("quest") and i == int(live.c.get("hook", 0)):
		live.heard = true

var chat_voice_of = null
# is this person the one talking right now (for the lips)
func voicing(n) -> bool:
	return n == chat_voice_of and player3.playing

func _end(done: bool) -> void:
	var c: Dictionary = live.get("c", {})
	for n in [live.get("a"), live.get("b")]:
		if n != null and is_instance_valid(n):
			n.life_t = 0.0
			n.look_at_mate = null
	sub.visible = false
	player3.stop()
	chat_voice_of = null
	if not c.is_empty():
		cool[String(c.id)] = Time.get_ticks_msec() / 1000.0 + (COOL if done else 40.0)
		# (a conversation that puts you on to something isn't spent on an empty street: it's had again until you hear it)
		if done and c.get("once", false) and (live.get("heard", false) or not c.has("quest")):
			Game.flags["chat_" + String(c.id)] = 1
		if done and live.get("heard", false) and c.has("quest") and not Game.known(String(c.quest)):
			Game.msg("You overheard something.")
			Game.start(String(c.quest))
	live = {}
