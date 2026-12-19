# (build 52: "Add readable notes in game and Vox, a Vox is a sound log that's voiced by characters, dead and alive,
# throughout the game. Some will give quests. ... These can be picked up and added to the pipboy.")
# A Vox is a palm-sized pre-war recorder (Halcyon-Vox Personal Dictation Unit, brass and black bakelite, a little
# green window over its wire spool): pick one up and it plays, in the voices of whoever spoke into it, and it's kept in
# the Pip's VOX list to play again. A note is paper: picked up, it opens to read, and it's kept in NOTES.
# Both come from the story layer (tools/story/story52.mjs: VOX and NOTES): where each lies ("at": [x, z] or [x, z, y];
# or "near": a point's id and "off": [dx, dz, dy]), which area ("area", the world if not said), its title, its lines or
# its text, and a quest it starts if any. This node puts their points into the area's points, stands the little
# objects there (gone once taken), plays a Vox line by line with subtitles, and opens the note reader.
class_name VoxLog
extends Node

var main
var props := {}            # point id -> Node3D
var queue: Array = []      # lines still to play: [who, text]
var cur_id := ""
var player: AudioStreamPlayer
var crackle: AudioStreamPlayer
var line_t := 0.0
var sub: Label
var reader: PanelContainer
var reader_title: Label
var reader_text: RichTextLabel
var reader_foot: Label
var reader_acts: HBoxContainer
var reader_close: Button
static var inst: VoxLog

func setup(m) -> void:
	main = m
	inst = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.bus = Face.voice_bus()
	player.volume_db = -1.0
	add_child(player)
	sub = Label.new()
	sub.add_theme_font_size_override("font_size", 19)
	sub.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sub.add_theme_constant_override("outline_size", 6)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.anchor_left = 0.15
	sub.anchor_right = 0.85
	sub.anchor_top = 0.72
	sub.anchor_bottom = 0.72
	sub.offset_bottom = 90
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.visible = false
	main.hud.root.add_child(sub)
	_build_reader()
	_place.call_deferred()

static func vox() -> Dictionary:
	return Game.STORY.get("vox", {})

static func notes() -> Dictionary:
	return Game.STORY.get("notes", {})

static func taken(kind: String, id: String) -> bool:
	return Game.flags.has(kind + "_" + id)

# where each one lies in this area, as points the USE prompt finds, and the thing itself standing there
func _place() -> void:
	var pts: Array = Game.W.get_or_add("points", [])
	var have := {}
	for p in pts:
		have[String(p.get("id", ""))] = p
	for kind in ["vox", "note"]:
		var src: Dictionary = vox() if kind == "vox" else notes()
		for id in src:
			var e: Dictionary = src[id]
			if String(e.get("area", "world")) != Game.area or not (e.has("at") or e.has("near")):
				continue
			var pos = _pos(e, have)
			if pos == null:
				continue
			var pid: String = String(kind) + "_" + String(id)
			if not have.has(pid):
				var p := {"id": pid, "x": pos.x, "z": pos.z, "y": pos.y, "r": 1.6}
				pts.append(p)
				have[pid] = p
			elif e.has("at"):
				# (build 57) a note moved since this save put its point down: the point goes with it
				var hp: Dictionary = have[pid]
				if absf(float(hp.get("x", 0.0)) - pos.x) + absf(float(hp.get("z", 0.0)) - pos.z) > 0.05:
					var objs = main.objects if main else null
					if objs and hp.has("_k"):
						objs.remove_dynamic(hp)
					hp["x"] = pos.x
					hp["z"] = pos.z
					hp["y"] = pos.y
					if objs and hp.has("_k"):
						objs.add_dynamic(hp)
			if not taken(kind, id):
				_prop(pid, kind, pos, float(e.get("yaw", hash(id) % 628 / 100.0)))
	# (build 62) the Calloway photograph's frame on its nightstand
	Calloway.place(main)
	# (build 65) the Bloodhound's camp and Kess's chalked waymarkers (The Regulator Road, story65)
	RegRoad.place(main)
	# (build 66) the weather station on the east ridge (What the Overseer Knew, story66)
	WeatherStation.place(main)
	# (build 69) the quarry's blower, sand bin and pit pump house (Iron and Fire, story69)
	IronFire.place(main)
	# (build 73) Shelby and Ian's den, and the seep, the ridge and the chair their quest sends you to (story73)
	SnakeDen.place(main)

func _pos(e: Dictionary, have: Dictionary) -> Variant:
	if e.has("near"):
		var p = have.get(String(e.near))
		if p == null:
			return null
		var off: Array = e.get("off", [0.0, 0.0, 0.0])
		var y: float = float(p.get("y", Game.height(float(p.x), float(p.z)))) + (float(off[2]) if off.size() > 2 else 0.0)
		return Vector3(float(p.x) + float(off[0]), y, float(p.z) + float(off[1]))
	var a: Array = e.at
	var x := float(a[0])
	var z := float(a[1])
	var y := float(a[2]) if a.size() > 2 else maxf(Game.height(x, z), Frontier.floor_at(x, z))
	return Vector3(x, y, z)

func _prop(pid: String, kind: String, at: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.name = "Prop_" + pid
	main.add_child(n)
	n.global_position = at + Vector3.UP * 0.02
	n.rotation.y = yaw
	if kind == "vox":
		var body := _box(Vector3(0.16, 0.05, 0.1), Color(0.07, 0.07, 0.07), 0.4, 0.2)
		body.position.y = 0.025
		n.add_child(body)
		var plate := _box(Vector3(0.15, 0.012, 0.03), Color(0.7, 0.55, 0.25), 0.35, 0.8)
		plate.position = Vector3(0, 0.051, -0.03)
		n.add_child(plate)
		var win := _box(Vector3(0.06, 0.01, 0.04), Color(0.2, 0.9, 0.45), 0.3, 0.0, true)
		win.position = Vector3(-0.03, 0.052, 0.02)
		n.add_child(win)
		var knob := _box(Vector3(0.02, 0.02, 0.02), Color(0.7, 0.55, 0.25), 0.35, 0.8)
		knob.position = Vector3(0.05, 0.06, 0.025)
		n.add_child(knob)
	else:
		var paper := _box(Vector3(0.21, 0.004, 0.28), Color(0.86, 0.82, 0.7), 0.95, 0.0)
		paper.position.y = 0.003
		paper.rotation.y = 0.3
		n.add_child(paper)
		var paper2 := _box(Vector3(0.21, 0.004, 0.28), Color(0.8, 0.76, 0.64), 0.95, 0.0)
		paper2.position = Vector3(0.03, 0.007, 0.02)
		paper2.rotation.y = -0.15
		n.add_child(paper2)
		for i in 6:
			var line := _box(Vector3(0.15, 0.001, 0.006), Color(0.25, 0.22, 0.2), 0.9, 0.0)
			line.position = Vector3(0.03, 0.0095, -0.08 + i * 0.03)
			line.rotation.y = -0.15
			n.add_child(line)
	props[pid] = n

static func _box(s: Vector3, c: Color, rough: float, metal: float, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.5
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# ---------------------------------------------------------------- taking them
func label(pid: String) -> Variant:
	var kind := pid.get_slice("_", 0)
	var id := pid.substr(kind.length() + 1)
	if taken(kind, id):
		return null
	var e: Dictionary = (vox() if kind == "vox" else notes()).get(id, {})
	return ("Pick up the Vox: " if kind == "vox" else "Read: ") + String(e.get("t", id))

func take(pid: String) -> void:
	var kind := pid.get_slice("_", 0)
	var id := pid.substr(kind.length() + 1)
	give(kind, id)
	if props.has(pid) and is_instance_valid(props[pid]):
		props[pid].queue_free()
	props.erase(pid)

# taken, kept, and played or read (also for one handed over by the story: a dying man's recorder)
func give(kind: String, id: String) -> void:
	var src: Dictionary = vox() if kind == "vox" else notes()
	if not src.has(id):
		return
	var e: Dictionary = src[id]
	var first := not taken(kind, id)
	Game.flags[kind + "_" + id] = Game.day
	var order: Array = Game.flags.get(kind + "_order", [])
	if not order.has(id):
		order.append(id)
	Game.flags[kind + "_order"] = order
	Sfx.play("k_page" if kind == "note" else "k_metal_click", -6.0)
	if kind == "vox":
		if first:
			Game.msg("Vox added to your Pip: " + String(e.get("t", id)))
		play(id)
	else:
		if first:
			Game.msg("Note added to your Pip: " + String(e.get("t", id)))
			# kept with the rest of your papers in the Pip's NOTES, and (some of them) in your pack, to read again
			var nf: Dictionary = Game.flags.get("notes", {})
			if not nf.has("paper_" + id):
				nf["paper_" + id] = {"h": String(e.get("t", id)), "t": String(e.get("text", "")), "day": int(Game.day), "n": nf.size()}
				Game.flags["notes"] = nf
			if e.has("item") and not Game.has(String(e.item)):
				Game.give(String(e.item), 1)
		read(id)
	if first and e.has("quest") and not Game.quests.has(String(e.quest)):
		Game.start(String(e.quest))
	if first and e.has("flag"):
		Game.flags[String(e.flag)] = 1
	if first:
		Game.add_xp(5)
	Game.check_quests()

# ---------------------------------------------------------------- playing a Vox
func play(id: String) -> void:
	stop()
	var e: Dictionary = vox().get(id, {})
	cur_id = id
	queue = (e.get("lines", []) as Array).duplicate()
	line_t = 0.2

func stop() -> void:
	queue.clear()
	cur_id = ""
	player.stop()
	sub.visible = false

func playing() -> String:
	return cur_id

func _process(d: float) -> void:
	if cur_id == "" or player.playing:
		return
	line_t -= d
	if line_t > 0.0:
		return
	if queue.is_empty():
		stop()
		return
	var ln: Array = queue.pop_front()
	var who := String(ln[0])
	var text := String(ln[1])
	var e: Dictionary = vox().get(cur_id, {})
	var names: Dictionary = e.get("names", {})
	var nm := String(names.get(who, who.capitalize()))
	sub.text = ("[%s] " % String(e.get("t", ""))) + ("" if text.begins_with("[") else nm + ": ") + text
	sub.visible = true
	var path: String = main.voice_path(text, who) if not text.begins_with("[") else ""
	if path != "" and ResourceLoader.exists(path):
		player.stream = load(path)
		player.play()
		line_t = 0.35
	else:
		player.stop()
		line_t = 1.6 + text.length() * 0.055

# ---------------------------------------------------------------- reading a note
func _build_reader() -> void:
	reader = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.88, 0.84, 0.72)
	sb.border_color = Color(0.45, 0.38, 0.28)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 22
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 16
	reader.add_theme_stylebox_override("panel", sb)
	reader.anchor_left = 0.18
	reader.anchor_right = 0.82
	reader.anchor_top = 0.08
	reader.anchor_bottom = 0.92
	reader.visible = false
	reader.process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	reader.add_child(v)
	reader_title = Label.new()
	reader_title.add_theme_font_size_override("font_size", 24)
	reader_title.add_theme_color_override("font_color", Color(0.2, 0.14, 0.08))
	reader_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(reader_title)
	reader_text = RichTextLabel.new()
	reader_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reader_text.add_theme_font_size_override("normal_font_size", 18)
	reader_text.add_theme_color_override("default_color", Color(0.16, 0.12, 0.08))
	reader_text.scroll_active = true
	v.add_child(reader_text)
	# (build 62) what reading it did (into your notes, a quest), small under the words
	reader_foot = Label.new()
	reader_foot.add_theme_font_size_override("font_size", 15)
	reader_foot.add_theme_color_override("font_color", Color(0.36, 0.27, 0.15))
	reader_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reader_foot.visible = false
	v.add_child(reader_foot)
	# the buttons: what the thing lets you do (take it), then put it down
	reader_acts = HBoxContainer.new()
	reader_acts.add_theme_constant_override("separation", 10)
	v.add_child(reader_acts)
	reader_close = Button.new()
	reader_close.text = "PUT IT DOWN"
	reader_close.custom_minimum_size = Vector2(0, 48)
	reader_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reader_close.add_theme_font_size_override("font_size", 18)
	reader_close.pressed.connect(close_reader)
	reader_acts.add_child(reader_close)
	main.hud.root.add_child(reader)

func _clear_acts() -> void:
	for c in reader_acts.get_children():
		if c != reader_close:
			c.queue_free()
	reader_foot.text = ""
	reader_foot.visible = false

# (build 62) a thing in the world read or looked at (a letter, a photograph, a stencil): its words on the card, with
# buttons for what it lets you do ([label, a story function given G]), each closing the card when pressed
func show_card(title: String, text: String, acts: Array = [], foot: Array = []) -> void:
	_clear_acts()
	reader_title.text = title
	reader_text.text = text
	reader_text.scroll_to_line(0)
	var i := 0
	for a in acts:
		var b := Button.new()
		b.text = String(a[0]).to_upper()
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		var f = a[1]
		b.pressed.connect(func():
			close_reader()
			Game.vm.call_value(f, [Game.G])
			Game.check_quests())
		reader_acts.add_child(b)
		reader_acts.move_child(b, i)
		i += 1
	add_foot(foot)
	_open_reader()

func add_foot(lines: Array) -> void:
	for l in lines:
		reader_foot.text += ("\n" if reader_foot.text != "" else "") + String(l)
	reader_foot.visible = reader_foot.text != ""

func read(id: String) -> void:
	var e: Dictionary = notes().get(id, {})
	_clear_acts()
	reader_title.text = String(e.get("t", id))
	reader_text.text = String(e.get("text", ""))
	reader_text.scroll_to_line(0)
	_open_reader()

func _open_reader() -> void:
	reader.visible = true
	Game.paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if main.hud:
		main.hud.touch.visible = false

func reading() -> bool:
	return reader.visible

func close_reader() -> void:
	if not reader.visible:
		return
	reader.visible = false
	# read from the Pip: back to the Pip, still paused
	if main.hud and main.hud.pip and main.hud.pip.visible:
		return
	Game.paused = false
	get_tree().paused = false
	if main.hud:
		main.hud.touch.visible = main.hud.touch_on
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if main.hud.touch_on else Input.MOUSE_MODE_CAPTURED

func _unhandled_key_input(ev: InputEvent) -> void:
	if reader.visible and ev.pressed and not ev.echo and (ev.keycode == KEY_ESCAPE or ev.keycode == KEY_TAB or ev.keycode == KEY_E):
		close_reader()
		get_viewport().set_input_as_handled()
