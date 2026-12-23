# A townsperson: a Quaternius body dressed and coloured from the original game's look for them, idling, wandering
# and talking with the Universal Animation Library. Animals keep their original model. Turns to face you when you talk.
# Recruited companions (Jory, Sable, Biscuit the dog) follow you, pick fights with whatever is hunting you, get
# knocked down instead of dying and get back up, and walk out if your karma crosses their line.
extends CharacterBody3D

const ANIMALS := ["biscuit"]

var id := ""
var display_name := ""
var model: Node3D
var ap: AnimationPlayer
var face: Face
# build 31, body language: a gesture played over the talk (a nod, a shake of the head), and how they stand to listen
var gesture := ""
var gesture_t := 0.0
var listen_anim := "Idle"
var _nod_t := 0.0
var lt: LegTwist
var rig: Rig
var dog_ap: AnimationPlayer
var home := Vector3.ZERO
var wander_r := 0.0
var target := Vector3.ZERO
var wait := 0.0
var face_yaw := 0.0
var talking := false
var t := 0.0
var moving := false
var near := true
# companion state
var comp: Dictionary = {}
var follow := false
var cstate := "follow"   # or "wait"
var hp := 100.0
var maxhp := 100.0
var down := 0.0
var cool := 0.0
var tgt = null
var think := 0.0
var bark_t := 0.0
var los := false
var held: Node3D = null
var holstered: Node3D = null    # (build 32) the same gun on the hip while there's nothing to aim at
var drawn := false
var look_at_mate: Node3D = null
var aim_hold: AimHold
var idle_anim := "Idle"
# a day's routine (TownLife): home -> walking to a spot -> sitting or working there -> back home
var agent: NavigationAgent3D
var safe_v := Vector3.ZERO
var home_yaw := 0.0
var life := "home"
var life_t := 20.0
var spot: Dictionary = {}
var sit_t := 0.0
var stuck_t := 0.0
var stuck_n := 0
# what the body is doing moment to moment, so nobody repeats one motion for half a minute: a working beat, then a
# pause, a different idle, a word, then back to it
var beat_a := ""
var beat_t := 0.0
var home_a := "Idle"
var home_t := 0.0
var recent: Array = []        # the last few places they went, so they don't go back to the same one every time
var last_p := Vector3.ZERO

static func look_colors(look: Dictionary) -> Array:
	var cloth := Color(0.85, 0.8, 0.72)
	if look.get("body"):
		cloth = Color(1, 1, 1).lerp(Color(look.body).lightened(0.3), 0.6)
	var skin := Color(1.0, 0.9, 0.82)
	if look.get("skin"):
		var c := Color(look.skin)
		skin = Color(clampf(c.r / 0.62, 0.45, 1.6), clampf(c.g / 0.45, 0.4, 1.6), clampf(c.b / 0.34, 0.35, 1.6))
	return [cloth, skin]

func setup(d: Dictionary) -> void:
	id = d.id
	display_name = Game.DIALOGUE[id].name if Game.DIALOGUE.has(id) else String(d.name).capitalize()
	position = Vector3(d.x, maxf(Game.height(d.x, d.z), Frontier.floor_at(d.x, d.z, int(d.get("upper", 0)))), d.z)
	home = position
	face_yaw = float(d.rot)
	if d.wander:
		wander_r = float(d.wander.r)
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.88
	add_child(cs)
	look = d.get("look", {})
	if OS.get_cmdline_user_args().has("--lookdbg"):
		print("LOOKDBG ", id, " ", look)
	if String(look.get("kind", "")) == "snake":
		# (build 73) Shelby and Ian, who talk: a snake's body held up to talk, and their names over their heads
		var sf := SnakeFolk.make(look, id)
		sf.npc = self
		model = sf
		cap.radius = 0.5
		cap.height = 1.2
		cs.position.y = 0.6
		snake = true
		tag = _name_tag(display_name, Color(String(look.get("tag", "#f2ead8"))), float(look.get("size", 2.1)) * 0.5 + 0.55)
		sf.tag = tag
	elif id == "biscuit" and ResourceLoader.exists("res://chars/dog/dog.gltf"):
		# build 17: a real dog, rigged and animated (the low-poly fox of the glTF samples, recoated as a scruffy
		# tan mutt), in place of the old block model
		model = Node3D.new()
		var dog: Node3D = (load("res://chars/dog/dog.gltf") as PackedScene).instantiate()
		dog.scale = Vector3.ONE * 0.0092
		model.add_child(dog)
		dog_ap = dog.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if dog_ap:
			for an in ["Survey", "Walk", "Run"]:
				var A := dog_ap.get_animation(an)
				if A:
					A.loop_mode = Animation.LOOP_LINEAR
			dog_ap.play("Survey")
	elif id in ANIMALS:
		model = (load(Game.char_path("npc_" + id + ".glb")) as PackedScene).instantiate()
		rig = Rig.new(model, true)
	else:
		var role := ""
		if id in ["sheriff", "deputy", "guard12", "lamp1"] or id.begins_with("guard") or "_guard" in id:
			role = "guard"
		elif id in ["mayor", "overseer", "brannock", "boss", "cass"]:
			role = "boss"
		elif id in ["preacher", "doc_osei", "halloran", "teacher", "wick"]:
			role = "robe"
		# the Visitor is one of them, not a grey-painted man (build 24)
		var pt0 := Time.get_ticks_usec()
		# (build 59) in 1923 Meridian, dressed for 1923
		if id == "visitor":
			model = Humanoid.alien(hash(id))
		elif Game.area == "dream":
			model = DreamLife.townsfolk(look, hash(id))
		else:
			model = Humanoid.person(look, hash(id), role)
		Prof.add("npc_person", Time.get_ticks_usec() - pt0)
		ap = model.get_node("AnimationPlayer")
		var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk:
			lt = LegTwist.new()
			sk.add_child(lt)
			lt.setup(sk)
		# build 31: a face that moves (lip sync, blinks, brows) and a head that turns to you
		if id != "visitor":
			var pf0 := Time.get_ticks_usec()
			face = Face.attach(model, self)
			Prof.add("npc_face", Time.get_ticks_usec() - pf0)
		idle_anim = Humanoid.IDLES[absi(hash(id + "i")) % Humanoid.IDLES.size()]
	add_child(model)
	# (build 42, performance) a person past a hundred metres is a speck in the haze; their eyes, teeth, brows and
	# trinkets past twenty-five are less than a pixel: not drawn
	for mi in model.find_children("*", "GeometryInstance3D", true, false):
		var g := mi as GeometryInstance3D
		var small: bool = g.get_aabb().size.length() < 0.45 and String(g.name) != "HeadHD"
		g.visibility_range_end = 25.0 if small else 100.0
		if small:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.rotation.y = face_yaw
	if ap:
		ap.play(idle_anim)
		ap.seek(randf() * 2.0, true)
	target = home
	home_yaw = face_yaw
	# town guards carry their gun in hand, not just in their story (build 17)
	if ap and held == null and (id in ["saltguard", "knuckles", "sheriff", "guard12", "kess"] or id in Game.STORY.get("guards", [])):
		held = Humanoid.hold_gun(model, load("res://guns/lp_pistol.glb"), Basis.IDENTITY, {"glb": "lp_pistol", "pistol": 1})
		holstered = Humanoid.holster_gun(model, load("res://guns/lp_pistol.glb"), Basis.IDENTITY, {"glb": "lp_pistol", "pistol": 1})
		guard = true
	# walking round furniture and each other: a navigation agent (TownLife bakes the floor it walks on)
	if ap and not (id in ANIMALS):
		agent = NavigationAgent3D.new()
		agent.path_desired_distance = 0.45
		agent.target_desired_distance = 0.4
		agent.radius = 0.32
		agent.height = 1.75
		agent.avoidance_enabled = true
		agent.max_speed = 1.6
		agent.neighbor_distance = 4.0
		agent.velocity_computed.connect(func(v: Vector3): safe_v = v)
		# (build 51) a townsperson's errands are across a square, not across the valley: the way-finder looks no
		# further than that, so each time the map grows (a new piece of town baked as you walk) the re-planning is cheap
		if "path_search_max_polygons" in agent:
			agent.set("path_search_max_polygons", 900)
		if "path_search_max_distance" in agent:
			agent.set("path_search_max_distance", 60.0)
		add_child(agent)
		if Game.main and Game.main.town:
			Game.main.town.adopt(agent)
		life_t = randf_range(6.0, 30.0)
		if OS.get_cmdline_user_args().has("--lifefast"):
			life_t = randf_range(1.0, 3.0)
		if Game.area == "world" and Game.main and Game.main.town:
			Game.main.town.bake_outdoor(home)
	_unwedge.call_deferred()

# placed inside a desk or a counter (where the original game had them stand): step out to the nearest clear floor
func _unwedge() -> void:
	if not is_inside_tree():
		return
	var tr := get_tree()
	await tr.physics_frame
	await tr.physics_frame
	if not is_inside_tree():
		return
	var c := ClearSpot.near(get_world_3d().direct_space_state, global_position, 0.3, 1.5, [get_rid()], 2.2)
	if c != Vector3.INF and c.distance_to(global_position) > 0.01:
		global_position = c
		home = c
		target = c

# drawn while aiming (a fight, a guard facing trouble), holstered otherwise; the hand that held it hangs free
func _gun_carry() -> void:
	if held == null or holstered == null:
		return
	var want: bool = aim_hold != null and aim_hold.target_w > 0.5
	if want == drawn and held.visible == want:
		return
	drawn = want
	held.visible = want
	holstered.visible = not want
	var hm = holstered.get_meta("holster_mesh") if holstered.has_meta("holster_mesh") else null
	if hm:
		(hm as Node3D).visible = true

# (build 51, the performance pass: "the navigation server" was 13 to 40 ms of every frame in a town, standing still)
# a way-finding agent works, and steps round others, only within 40 m of you; past that it's switched off, and its
# place in the crowd's avoidance with it
var agent_on := true
func _agent_gate(on: bool) -> void:
	if agent == null or on == agent_on:
		return
	agent_on = on
	agent.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	agent.avoidance_enabled = on
	if not on:
		safe_v = Vector3.ZERO

# (build 51, the performance pass) someone you can see but who isn't close (20 m and more) is animated a third as
# often: their animation is stepped by hand every third frame, by the time that's passed, instead of every frame.
# In a town square that's most of the people, and their skeletons were a good share of every frame.
var anim_mid := false
var anim_acc := 0.0
var anim_n := 0
func _anim_lod(a: AnimationPlayer, far_sq: float, d: float) -> void:
	if a == null or not a.active:
		return
	var mid := far_sq > 400.0
	if mid != anim_mid:
		anim_mid = mid
		a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if mid else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		anim_acc = 0.0
		anim_n = 0
	if mid:
		anim_acc += d
		anim_n += 1
		if anim_n >= 3 or anim_acc >= 0.05:
			a.advance(anim_acc)
			anim_acc = 0.0
			anim_n = 0

# (build 103) far off, or standing about past 20 m with nothing going on, they think a few times a second, not sixty
# (see enemy.gd's _doze); talking, walking, fighting, following or hurt, every step
var _doze := 0
var _dd := 0.0
func _physics_process(d: float) -> void:
	if follow:
		_doze = 0
		_dd = 0.0
		t += d
		_gun_carry()
		_companion(d)
		return
	if _doze > 0:
		if not talking and not hostile and tgt == null and down <= 0.0 and life != "go" and life != "back":
			_doze -= 1
			_dd += d
			return
		_doze = 0
	d += _dd
	_dd = 0.0
	t += d
	_gun_carry()
	var pd := 1e9
	if Game.player:
		pd = global_position.distance_squared_to(Game.player.global_position)
	# far away: no physics, no animation
	var is_near := pd < 2025.0
	if is_near != near:
		near = is_near
		if ap:
			ap.active = near
	_anim_lod(ap, pd, d)
	# (on only while they're walking somewhere by it: one standing about re-planned its way every time the map grew)
	_agent_gate(pd < 1600.0 and (life in ["go", "back"] or follow or t - path_used_t < 1.5 or hostile))
	# (and the crowd's stepping round each other only close to you, where you'd see it)
	if agent and agent_on:
		var av := pd < 225.0
		if agent.avoidance_enabled != av:
			agent.avoidance_enabled = av
			if not av:
				safe_v = Vector3.ZERO
	if pd > 8100.0:
		_doze = 12 + get_instance_id() % 5
		return
	if not talking and _defend(d):
		return
	# (build 51) past 40 m the townsfolk keep to where they are: their way-finding was most of every frame in a town
	if agent and pd >= 1600.0 and not talking:
		if tgt == null and is_on_floor():
			_doze = 7
		return
	var spd := 0.0
	if talking and Game.player:
		var to := Game.player.global_position - global_position
		face_yaw = lerp_angle(face_yaw, atan2(to.x, to.z), 1.0 - exp(-6.0 * d))
	elif agent and not hostile:
		spd = _life(d)
	elif wander_r > 0.0:
		wait -= d
		var to := target - global_position
		to.y = 0
		if to.length() < 0.6 or wait < -14.0:
			if wait <= 0.0 and wait > -14.0 and to.length() < 0.6:
				wait = randf_range(2.0, 6.0)
			var a := randf() * TAU
			target = home + Vector3(cos(a), 0, sin(a)) * randf() * wander_r
		elif wait <= 0.0:
			var v := to.normalized() * 1.25
			velocity = Vector3(v.x, velocity.y, v.z)
			spd = 1.25
			face_yaw = lerp_angle(face_yaw, atan2(v.x, v.z), 1.0 - exp(-5.0 * d))
	moving = spd > 0.0
	if life == "act" and String(spot.get("kind", "")) == "sit":
		model.rotation.y = face_yaw
		if near and ap:
			Humanoid.play(ap, "Sitting_Talking" if talking else (beat_a if beat_a.begins_with("Sitting") else ("Sitting_Idle" if sit_t <= 0.0 else "Sitting_Enter")))
		return
	# a standing person doesn't need the physics step at all
	if moving or not is_on_floor():
		if not moving:
			velocity.x = 0
			velocity.z = 0
		velocity.y = -6.0 if not is_on_floor() else -0.5
		move_and_slide()
	model.rotation.y = face_yaw
	if not moving and not talking and pd > 400.0 and is_on_floor():
		_doze = 2
	if not near:
		return
	_attend(d)
	if ap:
		# talking: the gesture the line calls for, then talking hands while their voice runs, and listening when it stops
		var speak_now: bool = face != null and face.speaking()
		gesture_t = maxf(0.0, gesture_t - d)
		var a := ((gesture if gesture_t > 0.0 else ("Idle_Talking" if speak_now or face == null else listen_anim)) if talking
			else ("Walk" if moving else idle_anim))
		if life == "act" and not talking and not moving and beat_a != "":
			a = beat_a
		elif life == "home" and not talking and not moving and agent:
			a = home_a
		Humanoid.play(ap, a)
	elif rig:
		rig.animate(d, spd, t)
	elif dog_ap:
		_dog(spd)

const LIFE_R := 13.0
func _life(d: float) -> float:
	life_t -= d
	var spd := 0.0
	match life:
		"home":
			# standing about at home: shifting between idles, now and then glancing about
			home_t -= d
			if home_t <= 0.0:
				home_t = randf_range(6.0, 15.0)
				var r := randf()
				home_a = "Idle_FoldArms" if r < 0.25 and home_a != "Idle_FoldArms" else ("Idle" if r < 0.85 else idle_anim)
				_glance = randf_range(-0.7, 0.7) if randf() < 0.5 else 0.0
			face_yaw = lerp_angle(face_yaw, home_yaw + _glance, 1.0 - exp(-2.0 * d))
			if life_t <= 0.0:
				# a day has a shape (build 17): at night most stay put at home; evenings are for talk and a seat;
				# working hours for the jobs about the place
				var h := fposmod(Game.time * 24.0, 24.0)
				var night := h >= 22.5 or h < 5.5
				var evening := h >= 18.0 and h < 22.5
				life_t = randf_range(15.0, 40.0) if not night else randf_range(60.0, 120.0)
				if Game.main.town == null or not Game.main.town.ready_at(global_position):
					return 0.0
				if night and not id.begins_with("guard") and randf() < 0.85:
					home_a = "Idle"
					return 0.0
				# vendors and guards don't stray far from their post
				var r := 6.0 if (Game.DB.vendors.has(id) or id.begins_with("guard")) else LIFE_R
				spot = {}
				# now and then, a word with a neighbour who's at home too
				if randf() < (0.6 if evening else 0.3):
					var mate = _neighbour(14.0 if evening else 10.0)
					if mate:
						var cs: Array = Game.main.town.chat_spots(global_position, mate.global_position)
						cs[0].who = self
						cs[1].who = mate
						cs[0]["mate"] = mate
						cs[1]["mate"] = self
						cs[0]["first"] = true
						mate.invite(cs[1])
						spot = cs[0]
				if spot.is_empty():
					var _pnpc_pick := Time.get_ticks_usec()
					spot = Game.main.town.pick(self, home, r, recent)
					Prof.add("npc_pick", Time.get_ticks_usec() - _pnpc_pick)
				if spot.is_empty():
					# nothing to do nearby: stretch the legs somewhere close
					var a := randf() * TAU
					var p: Vector3 = Game.main.town.closest(home + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 5.0))
					spot = {"kind": "stand", "p": p, "at": p, "yaw": randf() * TAU, "anim": ["Idle_FoldArms", "Idle", "Idle"][randi() % 3], "who": self}
				_agent_gate(true)
				var _pnpc_closest := Time.get_ticks_usec()
				agent.target_position = Game.main.town.closest(spot.p)
				Prof.add("npc_closest", Time.get_ticks_usec() - _pnpc_closest)
				life = "go"
				stuck_t = 0.0
				last_p = global_position
		"go", "back":
			# (a fresh target reads as "finished" until its path is worked out: go by the distance too)
			var arrived := global_position.distance_to(agent.target_position) < 0.5 or (agent.is_navigation_finished() and agent.get_current_navigation_path().size() > 0)
			if life == "go" and String(spot.get("kind", "")) == "chat":
				var m = spot.get("mate")
				if m == null or not is_instance_valid(m) or m.spot.get("mate") != self:
					_go_home(false)
					return 0.0
			if arrived:
				# (build 51) arrived: the way-finder's goal put where you stand, so that when the map changes (another
				# piece of the town baked as you walk) it isn't worked out again across the town for nothing
				agent.target_position = global_position
				if life == "go":
					life = "act"
					life_t = randf_range(10.0, 30.0)
					beat_a = ""
					beat_t = 0.0
					if String(spot.kind) == "chat":
						life_t = randf_range(12.0, 22.0)
					recent.append(spot.p)
					if recent.size() > 5:
						recent.pop_front()
					if String(spot.kind) == "sit":
						sit_t = 1.4
						collision_layer = 0
						var tw := create_tween()
						tw.tween_property(self, "global_position", Vector3(spot.at.x, global_position.y, spot.at.z), 0.5)
						model.position.y = float(spot.seat_h) - 0.44
				else:
					life = "home"
					stuck_n = 0
					life_t = randf_range(20.0, 50.0)
				return 0.0
			var _pnpc_next := Time.get_ticks_usec()
			var nxt := agent.get_next_path_position()
			Prof.add("npc_next", Time.get_ticks_usec() - _pnpc_next)
			var to := nxt - global_position
			to.y = 0
			if to.length() > 0.01:
				var want := to.normalized() * 1.2
				# (build 51) you in the way: step round you to the side you're not on
				if Game.player:
					var pv: Vector3 = Game.player.global_position - global_position
					pv.y = 0
					if pv.length() < 1.1 and want.normalized().dot(pv.normalized()) > 0.6 and global_position.distance_to(agent.target_position) > 1.6:
						var side := Vector3(-want.z, 0, want.x).normalized()
						if side.dot(pv) > 0.0:
							side = -side
						want = (want.normalized() * 0.8 + side * 0.6).normalized() * 1.2
				agent.velocity = want
				var v := safe_v if safe_v.length() > 0.05 else want
				velocity = Vector3(v.x, velocity.y, v.z)
				spd = Vector2(v.x, v.z).length()
				face_yaw = lerp_angle(face_yaw, atan2(v.x, v.z), 1.0 - exp(-6.0 * d))
			# stuck (a door shut, someone in the way for good): give up and go home
			stuck_t += d
			if stuck_t > 3.0:
				if global_position.distance_to(last_p) < 0.3:
					_go_home(true)
				stuck_t = 0.0
				last_p = global_position
		"act":
			sit_t -= d
			_beat(d)
			face_yaw = lerp_angle(face_yaw, float(spot.yaw) + _glance, 1.0 - exp(-5.0 * d))
			# a chat partner who wandered off (or was never coming) ends the chat
			if String(spot.get("kind", "")) == "chat":
				var m = spot.get("mate")
				if m == null or not is_instance_valid(m) or m.spot.get("mate") != self:
					life_t = minf(life_t, 0.0)
			if life_t <= 0.0 and not talking:
				_go_home(false)
	return spd

# the way toward a goal round walls and furniture, where the townspeople's map has been baked; straight otherwise
var _repath := 0.0
var path_used_t := -9.0
# (build 103) whether the ground here has been mapped for walking: asked twice a second at most, and one person a step
# (the engine looks through the whole map for it: up to 4 ms, and everyone running from a fight asked on every step)
var _rdy := false
var _rdy_t := -9.0
func _path_dir(goal: Vector3, straight: Vector3) -> Vector3:
	if agent == null or Game.main == null or Game.main.town == null:
		return straight
	if t - _rdy_t > (0.5 if not _rdy else 2.0) and Game.path_turn():
		_rdy_t = t
		var _pnpc_ready := Time.get_ticks_usec()
		_rdy = Game.main.town.ready_at(global_position)
		Prof.add("npc_ready", Time.get_ticks_usec() - _pnpc_ready)
	if not _rdy:
		return straight
	path_used_t = t
	if not agent_on:
		_agent_gate(true)
	_repath -= get_physics_process_delta_time()
	if _repath <= 0.0 and goal.distance_squared_to(agent.target_position) < 0.64 and not agent.is_navigation_finished():
		_repath = 0.35
	elif _repath <= 0.0 and Game.path_turn():
		agent.target_position = goal
		_repath = 0.35
	if agent.is_navigation_finished():
		return straight
	var _pnpc_next := Time.get_ticks_usec()
	var nxt := agent.get_next_path_position() - global_position
	Prof.add("npc_next", Time.get_ticks_usec() - _pnpc_next)
	nxt.y = 0
	return nxt.normalized() if nxt.length() > 0.05 else straight

# another townsperson at home nearby, free to talk
func _neighbour(r: float):
	for n in Game.main.npcs:
		if n == self or not is_instance_valid(n) or n.follow or n.hostile or n.talking or n.get("agent") == null:
			continue
		if n.life != "home" or n.global_position.distance_to(global_position) > r:
			continue
		return n
	return null

# called by a neighbour who wants a word: walk over to the spot they picked
func invite(s: Dictionary) -> void:
	if life != "home":
		return
	spot = s
	life = "go"
	agent.target_position = s.p
	stuck_t = 0.0
	last_p = global_position

var _glance := 0.0
const WORK_IDLES := ["Idle", "Idle_FoldArms", "Idle"]

# the next moment of an activity
func _beat(d: float) -> void:
	beat_t -= d
	if beat_t > 0.0:
		return
	var kind := String(spot.get("kind", ""))
	var work := String(spot.get("anim", "Idle"))
	match kind:
		"sit":
			var near_sitter := false
			for n in Game.main.npcs:
				if n != self and is_instance_valid(n) and n.life == "act" and String(n.spot.get("kind", "")) == "sit" and n.global_position.distance_to(global_position) < 2.6:
					near_sitter = true
			if sit_t > 0.0:
				beat_a = "Sitting_Enter"
				beat_t = sit_t
			elif near_sitter and beat_a != "Sitting_Talking" and randf() < 0.4:
				beat_a = "Sitting_Talking"
				beat_t = randf_range(3.0, 6.0)
			else:
				beat_a = "Sitting_Idle"
				beat_t = randf_range(4.0, 9.0)
		"chat":
			# taking turns: whoever started it sets the rhythm; the other listens while they talk, and answers
			if spot.get("first", false):
				beat_a = "Idle_Talking" if beat_a != "Idle_Talking" else ["Idle", "Idle_FoldArms"][randi() % 2]
				beat_t = randf_range(3.0, 6.5)
			else:
				var m = spot.get("mate")
				var they_talk: bool = m != null and is_instance_valid(m) and m.beat_a == "Idle_Talking"
				var want: String = (["Idle", "Idle_FoldArms"][randi() % 2] if they_talk else "Idle_Talking")
				if (beat_a == "Idle_Talking") != (want == "Idle_Talking"):
					beat_a = want
				beat_t = 0.3
		"stand":
			beat_a = WORK_IDLES[randi() % WORK_IDLES.size()] if beat_a == "" or randf() < 0.6 else work
			beat_t = randf_range(4.0, 9.0)
		_:
			if beat_a == work or (beat_a == "" and randf() < 0.3):
				beat_a = WORK_IDLES[randi() % WORK_IDLES.size()]
				beat_t = randf_range(2.5, 7.0)
				_glance = randf_range(-0.5, 0.5)
			else:
				beat_a = work
				var anim := ap.get_animation(work) if ap and ap.has_animation(work) else null
				beat_t = (anim.length if anim else 3.0) * (1 if randf() < 0.6 else 2) * 0.98
				_glance = 0.0
				if ap and ap.current_animation == work:
					ap.seek(0.0, true)

func _go_home(stuck: bool) -> void:
	if String(spot.get("kind", "")) == "sit":
		model.position.y = 0.0
		collision_layer = 4
		global_position = Vector3(spot.p.x, global_position.y, spot.p.z) if not stuck else global_position
	if Game.main and Game.main.town:
		Game.main.town.release(spot, self)
	spot = {}
	if stuck:
		stuck_n += 1
	# stuck for good: back home, as long as you're not looking (or it's happened a few times)
	if stuck and global_position.distance_to(home) > 1.0 and Game.player:
		var to_me: Vector3 = global_position - Game.player.global_position
		var seen: bool = to_me.length() < 25.0 and (-Game.player.cam.global_basis.z).dot(to_me.normalized()) > 0.3
		if not seen or stuck_n >= 4:
			global_position = home
			stuck_n = 0
	life = "back"
	_agent_gate(true)
	agent.target_position = home
	stuck_t = 0.0
	last_p = global_position


# ---------------------------------------------------------------- towns fight back (build 19)
# Armed guards shoot the raiders, beasts and ghouls that come into town, and those shoot back (enemy.gd draws its
# fight toward a defender closer than you). Everyone else runs from them. Nobody in town dies of it: at zero they go
# down and get up again once it's quiet. A faction that hates you sends its guards for you on sight; one that
# respects you watches your back from further off.
var guard := false
var g_think := 0.0
var g_cool := 0.0
var g_said := 0.0
var fleeing := false
const GUARD_FAC := {"saltguard": "saltreach", "knuckles": "gantry", "lr_guard": "lamplight"}

func faction() -> String:
	var f = Game.STORY.get("npc_faction", {}).get(id, GUARD_FAC.get(id))
	return String(f) if f != null else ""

func _reach() -> float:
	var f := faction()
	return 42.0 if f != "" and Game.rep_of(f) >= 6 else 34.0

func _defend(d: float) -> bool:
	if Game.main == null or hostile or ap == null or Game.hp <= 0.0 and down <= 0.0:
		return false
	if down > 0.0:
		down -= d
		velocity = Vector3(0, -6.0 if not is_on_floor() else -0.5, 0)
		move_and_slide()
		if down <= 0.0:
			hp = maxhp * 0.5
			Humanoid.play(ap, idle_anim)
			if Game.player and global_position.distance_to(Game.player.global_position) < 40.0:
				Game.msg(display_name + " picks themselves up.")
		return true
	g_think -= d
	g_cool -= d
	g_said -= d
	if g_think <= 0.0:
		g_think = 0.4 + randf() * 0.2
		if guard and Game.player:
			_hated_check()
			if hostile:
				return true
		var reach := _reach() if guard else 20.0
		if tgt != null and (not is_instance_valid(tgt) or tgt.dead or not tgt.hostile or tgt.get("npc") != null or tgt.global_position.distance_to(global_position) > reach + 8.0):
			tgt = null
		if tgt == null:
			var best = null
			var bd := reach
			for e in Game.main.enemies:
				if not is_instance_valid(e) or e.dead or not e.hostile or e.get("npc") != null or e.caged or e.fly:
					continue
				# (build 50) not something on another floor of the building (the Spire's seventh, under the tenth)
				if absf(e.global_position.y - global_position.y) > 3.0:
					continue
				var ed: float = e.global_position.distance_to(global_position)
				if ed < bd and (e.state == "chase" or ed < reach * 0.6):
					bd = ed
					best = e
			tgt = best
			if tgt and g_said <= 0.0 and Game.player and global_position.distance_to(Game.player.global_position) < 30.0:
				g_said = 25.0
				var lines := ["Contact! Hold the line!", "They're in the street! Shoot!", "Get inside, all of you!", "Raiders! On me!"] if guard else ["Run! They're coming!", "Help! Somebody help!", "Get away from here!"]
				var ln: String = lines[randi() % lines.size()]
				Game.msg(display_name + ": \"" + ln + "\"")
		if tgt and guard:
			los = not Game.ray_hit(get_world_3d().direct_space_state, global_position + Vector3.UP * 1.45, tgt.global_position + Vector3.UP * 1.0)
		var D: Array = Game.main.defenders
		if tgt and guard:
			if not D.has(self):
				D.append(self)
		else:
			D.erase(self)
	if tgt == null:
		if fleeing:
			fleeing = false
			if agent:
				_go_home(false)
		if aim_hold:
			aim_hold.target_w = 0.0
		return false
	if String(spot.get("kind", "")) == "sit" and life == "act":
		_go_home(false)
	var to: Vector3 = tgt.global_position - global_position
	to.y = 0
	var ad := maxf(0.01, to.length())
	var mv := Vector3.ZERO
	var spd := 0.0
	var a := "Idle"
	if guard:
		face_yaw = lerp_angle(face_yaw, atan2(to.x, to.z), 1.0 - exp(-10.0 * d))
		a = "Pistol_Aim_Neutral"
		if not los and global_position.distance_to(home) < 12.0:
			mv = _path_dir(tgt.global_position, to / ad)
			spd = 3.4
		elif ad < 4.0:
			mv = -to / ad
			spd = 2.0
		if aim_hold == null:
			_arm_aim()
		if g_cool <= 0.0 and los and ad < _reach():
			g_cool = randf_range(0.9, 1.4)
			_guard_shot(ad)
	else:
		# away from it, round the furniture where the town's map allows
		fleeing = true
		var away := -to / ad
		mv = _path_dir(global_position + away * 10.0, away)
		spd = 3.6
		face_yaw = lerp_angle(face_yaw, atan2(mv.x, mv.z), 1.0 - exp(-8.0 * d))
		if ad > 18.0:
			tgt = null
	velocity.x = mv.x * spd
	velocity.z = mv.z * spd
	velocity.y = -6.0 if not is_on_floor() else -0.5
	move_and_slide()
	model.rotation.y = face_yaw
	if near:
		if spd > 3.0:
			a = "Jog_Fwd"
		elif spd > 0.3:
			a = "Walk"
		var sgn := LegTwist.drive(lt, face_yaw, velocity if spd > 0.3 else Vector3.ZERO) if lt else 1.0
		Humanoid.play(ap, a, sgn)
		if aim_hold:
			aim_hold.target_w = 1.0 if guard else 0.0
			var tp: Vector3 = tgt.global_position + Vector3.UP * 1.0
			aim_hold.pitch = atan2(tp.y - global_position.y - 1.4, Vector2(tp.x - global_position.x, tp.z - global_position.z).length())
	return true

func _arm_aim() -> void:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.0, true)
	sk.force_update_all_bone_transforms()
	aim_hold = AimHold.new()
	sk.add_child(aim_hold)
	aim_hold.capture(sk)

func _guard_shot(ad: float) -> void:
	var from := global_position + Vector3.UP * 1.45 + Vector3(sin(face_yaw), 0, cos(face_yaw)) * 0.5
	var at: Vector3 = tgt.global_position + Vector3.UP * 1.0
	var ok := randf() < clampf(0.8 - ad / 40.0 * 0.4, 0.3, 0.8)
	ap.play("Pistol_Shoot", 0.05)
	Sfx.play_at("pistol_far" if global_position.distance_to(Game.player.global_position) > 14.0 else "pistol", from, -4.0, randf_range(0.9, 1.0))
	Fight.passing(from, at)
	Game.main.tracer(from, at + (Vector3.ZERO if ok else Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0), Color(1.0, 0.82, 0.5))
	if ok:
		var f := faction()
		var dmg := randf_range(12.0, 18.0) * (1.25 if f != "" and Game.rep_of(f) >= 6 else 1.0)
		Game.main.town_shot = true
		tgt.hit(dmg, at, (at - from).normalized())
		Game.main.town_shot = false

# a faction that hates you: its guards come for you when they see you
func _hated_check() -> void:
	var f := faction()
	if f == "" or Game.rep_of(f) > -6 or Game.main.in_dialog():
		return
	var pp: Vector3 = Game.player.global_position
	if global_position.distance_to(pp) > 20.0:
		return
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, pp + Vector3.UP * 1.4, 1, [Game.player.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	var nm := String(Game.STORY.factions[f].n) if Game.STORY.get("factions", {}).has(f) else f
	Game.msg(display_name + ": \"You've got some nerve, showing your face here.\"")
	Game.banner("HATED", nm + " guards attack on sight")
	Game.main.provoke(self, 0.0, Vector3.ZERO, false, true)

# ---------------------------------------------------------------- companions (main.js updParty)
# shot, stabbed or blown up: the town turns on you (main.provoke)
var hostile := false
var look: Dictionary = {}
# (build 73) a talking snake (SnakeFolk), and the name floating over it
var snake := false
var tag: Label3D = null
var _hiss_t := -9.0

func _name_tag(text: String, col: Color, y: float) -> Label3D:
	var l := Label3D.new()
	l.name = "NameTag"
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0032
	l.outline_size = 14
	l.outline_modulate = Color(0.06, 0.05, 0.04, 0.85)
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.double_sided = true
	l.no_depth_test = false
	l.position = Vector3(0, y, 0)
	l.visibility_range_end = 32.0
	add_child(l)
	return l

func hit(dmg: float, _at: Vector3, dir: Vector3) -> void:
	if follow or hostile or Game.main == null:
		return
	# (build 73) a snake who talks doesn't fight back or call the town on you: it hisses, and holds it against you
	if snake:
		if t - _hiss_t > 2.0:
			_hiss_t = t
			var ln: String = ["Hssss! Ssstop that!", "Ow! What isss wrong with you?", "Hsss! We have done nothing to you!"][randi() % 3]
			Game.msg(display_name + ": \"" + ln + "\"")
			Sfx.play_at("c_snake_alert", global_position + Vector3.UP * 0.6, -4.0)
		Game.flags["sn_hurt"] = int(Game.flags.get("sn_hurt", 0)) + 1
		return
	Game.main.provoke(self, dmg, dir)

func join(c: Dictionary, st: String) -> void:
	comp = c
	follow = true
	cstate = st
	maxhp = float(c.get("hp", 150))
	hp = maxhp
	down = 0.0
	wander_r = 0.0
	collision_layer = 0
	if ap and c.get("ranged", false) and held == null:
		ap.play("Pistol_Aim_Neutral")
		ap.seek(0.0, true)
		held = Humanoid.hold_gun(model, load("res://guns/lp_revolver.glb"), Basis.IDENTITY, {"glb": "lp_revolver", "pistol": 1})
		holstered = Humanoid.holster_gun(model, load("res://guns/lp_revolver.glb"), Basis.IDENTITY, {"glb": "lp_revolver", "pistol": 1})
		var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk and aim_hold == null:
			sk.force_update_all_bone_transforms()
			aim_hold = AimHold.new()
			sk.add_child(aim_hold)
			aim_hold.capture(sk)

func leave() -> void:
	follow = false
	comp = {}
	tgt = null
	collision_layer = 4
	position = home
	model.rotation = Vector3(0, face_yaw, 0)
	if held:
		held.queue_free()
		held = null
	if holstered:
		holstered.get_parent().queue_free()
		holstered = null
	if aim_hold:
		aim_hold.queue_free()
		aim_hold = null

# (build 87: "story improvements") what a companion says when a job's done: a line of their own for most quests,
# another for the big turns of the main story, and their own words for the quests that are about them
const QUEST_SAY := {
	"jory": {"quest": ["That's one more thing this valley owes you. It won't pay.", "Finch would've charged for that. You didn't. Noted.", "Done and nobody dead who didn't have it coming. Good day's work.", "I'll write that one down. I keep a list. It's short."],
		"main": ["Feels like the whole valley's leaning on you now. Lean back.", "That's the big one moved. Get some water in you before the next.", "Every caravan I ever guarded, I wanted to be the one who got there. Now I know what that's like."],
		"jory_wagon": "Two years. Two years I walked past that road. Thanks for not making me go alone."},
	"sable": {"quest": ["Well, that was almost fun.", "Next time let's do that with more fire.", "You realise you could've charged them triple? No? Saint.", "Fine. That was satisfying. Don't tell anyone I said so."],
		"main": ["Look at you, moving mountains. Kess is going to hate this.", "Big day. I'd steal a bottle to celebrate, but you'd give me the look.", "Somebody's going to write songs about this. Badly."],
		"sable_ledger": "So that's what six years of my life weighed. Lighter than I thought."},
	"renn2": {"quest": ["Clean work. Coyle never once said that to anyone.", "That's it done. On to the next.", "You keep your word. I've not seen much of that."],
		"main": ["That's a lot of people breathing easier tonight.", "We'll want to be careful now. Big moves make enemies.", "Hold on to that. Days like this are rare."],
		"old_colours": "Didn't think I'd ever stop looking over my shoulder. Maybe I can now."},
	"mara": {"quest": ["Well, that's mended. Like a net: one knot at a time.", "Good. Something in this valley got better today.", "My father used to say a job's done when you can walk away whistling. Whistle, then."],
		"main": ["Stillwater will hear about this before we get home. Lake carries news.", "That's the kind of thing that changes the water for everybody.", "Breathe. That was a big one."],
		"drowned_road": "He's home. Teo's home. I don't know how to thank you, so I'll stop trying and just stay."},
	"amon": {"quest": ["It is done, and done kindly. That matters.", "Somewhere, someone sleeps easier. Let that be enough.", "Small mercies are the only kind that last."],
		"main": ["The valley turns on what we did today. Walk gently.", "I will keep this day in my prayers, and you in them.", "Great things are only small things, done when they mattered."],
		"last_rites": "Eleven names, said aloud at last. Thank you for standing in the hollow with me."},
}

func quest_remark(q: String, main_q: bool) -> void:
	var qs: Dictionary = QUEST_SAY.get(String(id), {})
	if qs.is_empty() or down > 0.0:
		return
	var line := ""
	if qs.has(q):
		line = String(qs[q])
	else:
		var pool: Array = qs.get("main" if main_q else "quest", [])
		if pool.is_empty():
			return
		line = String(pool[randi() % pool.size()])
	Game.msg(String(comp.get("n", display_name)) + ": \"" + line + "\"")
	if Game.main:
		Game.main.speak(line, id)

func say(kind: String) -> void:
	bark_t = 0.0
	if comp.get("dog", false):
		Sfx.play_at("o_bark1", global_position + Vector3.UP * 0.5, 0.0)
		return
	var lines = comp.get("barks", {}).get(kind)
	if lines == null:
		return
	var line := String(lines if lines is String else lines[randi() % lines.size()])
	Game.msg(String(comp.n) + ": \"" + line + "\"")
	if Game.main:
		Game.main.speak(line, id)

func hurt(dmg: float) -> void:
	if down > 0.0:
		return
	hp -= dmg * (1.0 if comp.get("dog", false) else 0.8)
	if hp <= 0.0:
		hp = 0.0
		down = 16.0 if follow else 22.0
		tgt = null
		if follow or (Game.player and global_position.distance_to(Game.player.global_position) < 40.0):
			Game.msg(String(comp.get("n", display_name)) + " is down! They'll get back up.")
		say("hurt")
		if ap:
			ap.play("Death01", 0.15)
	elif hp < maxhp * 0.4 and bark_t > 9.0:
		say("hurt")

# ---------------------------------------------------------------- following you (build 33)
# Where they walk: a place at your side and a little behind, taken from the way you're going (not the way you're
# looking: turning the camera used to send them running round you). Standing still, they stay where they are if
# that's within a few metres, and come no closer than arm's length. They find their way on the townspeople's map
# where it's baked, else the hunters' map round you, else straight; if they make no headway they try round the side,
# and if they're stuck out of your sight, or left far behind, they catch you up out of sight.
var _f_path := PackedVector3Array()
var _f_i := 0
var _f_repath := 0.0
var _f_goal := Vector3.INF
var _f_head := Vector3.FORWARD
var _f_best := INF
var _f_stall := 0.0
var _f_side_t := 0.0
var _f_side := Vector3.ZERO
var _f_slot := Vector3.INF
var f_catchups := 0
var _f_prev := Vector3.ZERO
var _f_want := 0.0          # (tests) how many times they've caught you up out of sight

func _follow(d: float, P, pp: Vector3, cspd: float) -> Array:
	var dog: bool = comp.get("dog", false)
	var pv := Vector3(P.velocity.x, 0, P.velocity.z)
	var moving_p := pv.length() > 1.0
	if moving_p:
		_f_head = _f_head.lerp(pv.normalized(), minf(1.0, d * 3.0)).normalized()
	var right := _f_head.cross(Vector3.UP).normalized()
	var me := global_position
	var to_p := pp - me
	to_p.y = 0
	var dist_p := to_p.length()
	# which side: theirs (by who they are), the dog to the left and a touch ahead
	var side := (-1.0 if dog else 1.0) * (1.0 if hash(id) % 2 == 0 or dog else -1.0)
	var slot := Vector3.ZERO
	if moving_p:
		slot = pp - _f_head * (0.6 if dog else 2.2) + right * side * (1.6 if dog else 1.4)
		_f_slot = slot
	else:
		# standing: stay put if near enough, else come to a few metres short of you along the way they're coming
		if dist_p < 4.5 and dist_p > 1.2:
			_f_path = PackedVector3Array()
			_f_stall = 0.0
			_f_want = 0.0
			return [Vector3.ZERO, 0.0]
		if dist_p <= 1.2:
			# too close: a step back
			_f_want = 0.0
			return [-to_p / maxf(0.01, dist_p), 1.2]
		slot = pp - to_p / dist_p * 2.6
	var to := slot - me
	to.y = 0
	var dd := to.length()
	# left well behind, or out of sight and far: catch you up, out of sight, on ground you could walk
	var cam: Camera3D = P.cam
	var seen := false
	if cam:
		var fwd := -cam.global_basis.z
		seen = fwd.dot((me + Vector3.UP - cam.global_position).normalized()) > 0.45 and dist_p < 60.0
	if dist_p > 55.0 or (dist_p > 28.0 and not seen) or (_f_stall > 4.0 and not seen and dist_p > 8.0):
		var behind := pp - _f_head * 4.0 + right * side * 1.5
		var c := _nav_point(behind)
		global_position = Vector3(c.x, maxf(c.y, Game.height(c.x, c.z)) + 0.15, c.z)
		_f_path = PackedVector3Array()
		_f_stall = 0.0
		_f_stall = 0.0
		f_catchups += 1
		_f_want = 0.0
		_f_prev = global_position
		return [Vector3.ZERO, 0.0]
	if dd < 0.5:
		_f_want = 0.0
		return [Vector3.ZERO, 0.0]
	# a path to the slot, renewed every half second or when the slot has moved a fair way
	_f_repath -= d
	if _f_repath <= 0.0 or _f_goal.distance_to(slot) > 1.5:
		_f_repath = 0.5
		_f_goal = slot
		_f_path = _nav_path(me, slot)
		_f_i = 1
	var dirv := to / dd
	if _f_path.size() >= 2:
		while _f_i < _f_path.size() - 1 and Vector2(_f_path[_f_i].x - me.x, _f_path[_f_i].z - me.z).length() < 0.6:
			_f_i += 1
		var nx: Vector3 = _f_path[mini(_f_i, _f_path.size() - 1)] - me
		nx.y = 0
		if nx.length() > 0.05:
			dirv = nx.normalized()
	# headway: by how far they actually got for the pace they were going (the place they're making for moves with
	# you, so 'no nearer to it' says nothing); held up for a second and a half, try round the side for a moment
	var got := Vector2(me.x - _f_prev.x, me.z - _f_prev.z).length()
	if _f_want > 1.0 and got < _f_want * d * 0.3:
		_f_stall += d
	else:
		_f_stall = maxf(0.0, _f_stall - d * 2.0)
	_f_prev = me
	if _f_stall > 1.5 and _f_side_t <= 0.0:
		_f_side_t = 0.8
		_f_side = dirv.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		_f_stall = 0.9
		_f_path = PackedVector3Array()
		_f_repath = 0.0
	if _f_side_t > 0.0:
		_f_side_t -= d
		dirv = (dirv * 0.35 + _f_side).normalized()
	# the pace: matching yours when they're at your side, quicker to catch up, slowing as they arrive
	var ps := pv.length()
	var spd := clampf((dd - 0.4) * 1.6, 0.0, cspd * 1.25)
	if moving_p and dd < 3.0:
		spd = clampf(ps * (0.85 + dd * 0.12), 0.0, cspd * 1.25)
	elif dd > 4.0:
		spd = maxf(spd, minf(ps + 1.5, cspd * 1.35))
	_f_want = spd
	return [dirv, spd]

# a path on whichever map has ground here: the townspeople's (fine, round furniture), else the hunters' round you
func _nav_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var tl = Game.main.town if Game.main else null
	if tl and tl.ready_at(a) and tl.ready_at(b):
		return NavigationServer3D.map_get_path(tl.map, tl.closest(a), tl.closest(b), true)
	var wm := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(wm) > 0:
		var ca := NavigationServer3D.map_get_closest_point(wm, a)
		var cb := NavigationServer3D.map_get_closest_point(wm, b)
		if ca.distance_to(a) < 2.0 and cb.distance_to(b) < 3.0:
			return NavigationServer3D.map_get_path(wm, ca, cb, true)
	return PackedVector3Array()

func _nav_point(p: Vector3) -> Vector3:
	var tl = Game.main.town if Game.main else null
	if tl and tl.ready_at(p):
		return tl.closest(p)
	var wm := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(wm) > 0:
		var c := NavigationServer3D.map_get_closest_point(wm, p)
		if c.distance_to(p) < 4.0:
			return c
	return Vector3(p.x, Game.height(p.x, p.z), p.z)

func _companion(d: float) -> void:
	bark_t += d
	var P = Game.player
	if P == null:
		return
	var pp: Vector3 = P.global_position
	if down > 0.0:
		down -= d
		if rig:
			model.rotation.z = lerpf(model.rotation.z, 1.4, minf(1.0, d * 6.0))
		if down <= 0.0:
			hp = maxhp * 0.4
			model.rotation.z = 0.0
			Game.msg(String(comp.n) + " is back on their feet.")
		return
	# your karma crossed their line
	if not comp.get("dog", false) and not comp.get("loyal", false) and ((comp.has("minKarma") and Game.karma < int(comp.minKarma)) or (comp.has("maxKarma") and Game.karma > int(comp.maxKarma))):
		say("leave")
		Game.main.dismiss(id, true)
		return
	cool -= d
	think -= d
	if think <= 0.0:
		think = 0.6
		if tgt != null and (not is_instance_valid(tgt) or tgt.dead or not tgt.hostile or tgt.global_position.distance_to(global_position) > 38.0):
			tgt = null
		if tgt == null:
			var best = null
			var bd := 32.0
			for e in Game.main.enemies:
				if e.dead or not e.hostile or absf(e.global_position.y - global_position.y) > 3.0:
					continue
				var ed: float = e.global_position.distance_to(global_position)
				if (e.state == "chase" or e.global_position.distance_to(pp) < 22.0) and ed < bd:
					bd = ed
					best = e
			if best and bark_t > 12.0:
				say("combat")
			tgt = best
		if tgt and comp.get("ranged", false):
			los = not Game.ray_hit(get_world_3d().direct_space_state, global_position + Vector3.UP * 1.45, tgt.global_position + Vector3.UP * 1.0)
	var mv := Vector3.ZERO
	var spd := 0.0
	var aiming := false
	var rng := float(comp.get("range", 30))
	var cspd := float(comp.get("spd", 5.5))
	if tgt and (cstate == "follow" or tgt.global_position.distance_to(global_position) < rng + 2.0):
		var to: Vector3 = tgt.global_position - global_position
		to.y = 0
		var ad := maxf(0.01, to.length())
		face_yaw = atan2(to.x, to.z)
		if comp.get("ranged", false):
			aiming = true
			if cstate == "follow" and (not los or ad > rng * 0.65):
				mv = to / ad
				spd = cspd
			elif ad < 5.0:
				mv = -to / ad
				spd = cspd * 0.6
			if cool <= 0.0 and los and ad < rng:
				cool = float(comp.get("atk", 0.8)) * randf_range(0.8, 1.2)
				_shoot(ad)
		else:
			if ad > rng * 0.8:
				mv = to / ad
				spd = cspd
			if ad < rng + 0.6 and cool <= 0.0:
				cool = float(comp.get("atk", 0.85))
				Sfx.play_at("o_bark2", global_position + Vector3.UP * 0.5, 0.0)
				tgt.hit(float(comp.get("dmg", 15)) * randf_range(0.85, 1.15), tgt.global_position + Vector3.UP * 0.6, to / ad)
	elif cstate == "follow":
		var fr := _follow(d, P, pp, cspd)
		mv = fr[0]
		spd = fr[1]
		if spd > 0.3:
			face_yaw = lerp_angle(face_yaw, atan2(mv.x, mv.z), minf(1.0, d * 9.0))
		else:
			var tp := pp - global_position
			if Vector2(tp.x, tp.z).length() < 7.0:
				face_yaw = lerp_angle(face_yaw, atan2(tp.x, tp.z), minf(1.0, d * 2.0))
		if bark_t > 95.0 and randf() < d * 0.01 and not comp.get("dog", false):
			say("idle")
	# (build 33) eased into and out of a pace, not snapped between three
	var want_v := Vector3(mv.x * spd, 0, mv.z * spd)
	var acc_k := minf(1.0, d * (10.0 if want_v.length() > Vector2(velocity.x, velocity.z).length() else 7.0))
	velocity.x = lerpf(velocity.x, want_v.x, acc_k)
	velocity.z = lerpf(velocity.z, want_v.z, acc_k)
	if want_v.length() < 0.05 and Vector2(velocity.x, velocity.z).length() < 0.25:
		velocity.x = 0.0
		velocity.z = 0.0
	spd = Vector2(velocity.x, velocity.z).length()
	velocity.y = -6.0 if not is_on_floor() else -0.5
	move_and_slide()
	model.rotation.y = face_yaw
	if ap:
		var a := "Idle"
		if spd > 3.0:
			a = "Jog_Fwd"
		elif spd > 0.3:
			a = "Walk"
		elif aiming:
			a = "Pistol_Aim_Neutral"
		# keeping pace sideways or backing off while it shoots: hips follow the feet, chest stays on the target
		var sgn := LegTwist.drive(lt, face_yaw, velocity if spd > 0.3 else Vector3.ZERO)
		Humanoid.play(ap, a, sgn)
		if aim_hold:
			aim_hold.target_w = 1.0 if aiming else 0.0
			if aiming and tgt:
				var tp: Vector3 = tgt.global_position + Vector3.UP * 1.0
				aim_hold.pitch = atan2(tp.y - global_position.y - 1.4, Vector2(tp.x - global_position.x, tp.z - global_position.z).length())
	elif rig:
		rig.animate(d, spd, t)
	elif dog_ap:
		_dog(spd)

# trots, lopes and sniffs about (Survey) when standing
func _dog(spd: float) -> void:
	var a := "Survey" if spd < 0.3 else ("Walk" if spd < 4.0 else "Run")
	if dog_ap.current_animation != a:
		dog_ap.play(a, 0.25)
	dog_ap.speed_scale = 1.0 if a == "Survey" else clampf(spd / (1.6 if a == "Walk" else 6.0), 0.6, 1.6)

func _shoot(ad: float) -> void:
	var from := global_position + Vector3.UP * 1.45 + Vector3(sin(face_yaw), 0, cos(face_yaw)) * 0.5
	var at: Vector3 = tgt.global_position + Vector3.UP * 1.0
	var ok := randf() < clampf(0.82 - ad / float(comp.get("range", 30)) * 0.4, 0.25, 0.85)
	if ap:
		ap.play("Pistol_Shoot", 0.05)
	Sfx.play_at("pistol_far" if global_position.distance_to(Game.player.global_position) > 14.0 else "pistol", from, -4.0, randf_range(0.85, 0.95))
	Game.main.tracer(from, at + (Vector3.ZERO if ok else Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0), Color(1.0, 0.82, 0.5))
	if ok:
		tgt.hit(float(comp.get("dmg", 13)) * randf_range(0.85, 1.15), at, (at - from).normalized())

# build 31: who they're paying attention to. Talking to you, they look at you; you come close, they turn their head to
# see who it is (and back to what they were doing when you've gone or turned away); a companion glances at you now and
# then on the road
func _attend(d: float) -> void:
	if face == null or face.look == null or Game.player == null:
		return
	var cam := Game.player.cam as Camera3D if "cam" in Game.player else null
	var eye: Vector3 = cam.global_position if cam else Game.player.global_position + Vector3.UP * 1.6
	var to := eye - global_position
	var dist := Vector2(to.x, to.z).length()
	var want := false
	if talking:
		want = true
	elif dist < 4.5 and not moving:
		# within reach and roughly in front of them (they won't turn their head right round)
		var fwd := Vector3(sin(face_yaw), 0, cos(face_yaw))
		want = fwd.dot(Vector3(to.x, 0, to.z).normalized()) > -0.25
	elif follow and dist < 8.0:
		# a glance back at you every few seconds, held for a moment
		_nod_t -= d
		if _nod_t <= 0.0:
			_nod_t = randf_range(5.0, 11.0)
		want = _nod_t < 1.6
	# (build 32) in a conversation of their own: looking at whoever they're talking to
	if look_at_mate != null and is_instance_valid(look_at_mate) and not talking:
		face.look.has_target = true
		face.look.target = look_at_mate.global_position + Vector3.UP * 1.58 * float(look_at_mate.model.scale.y)
		return
	face.look.has_target = want
	face.look.target = eye

# a line said to you: the body under it (a nod for yes, a shake for no, arms folded to listen if they're cross)
func body_for(line: String) -> void:
	if face == null or ap == null:
		return
	var l := line.strip_edges().to_lower()
	var first := l.get_slice(" ", 0).trim_suffix(",").trim_suffix(".").trim_suffix("!")
	var cross := l.count("!") >= 2 or ["get out", "go away", "leave", "not welcome", "piss off", "back off", "keep walking"].any(func(s): return s in l)
	var agree := first in ["yes", "yeah", "aye", "sure", "right", "good", "fine", "deal", "agreed", "of", "thank", "thanks", "absolutely", "done"]
	var refuse := first in ["no", "nope", "never", "not", "don't", "can't", "won't", "nothing"]
	gesture = ""
	gesture_t = 0.0
	if agree and Humanoid.anim_library().has_animation("Yes"):
		gesture = "Yes"
		gesture_t = 1.4
	elif refuse and Humanoid.anim_library().has_animation("Idle_No"):
		gesture = "Idle_No"
		gesture_t = 1.6
	face.mood = -0.8 if cross else (0.5 if agree else (0.0 if refuse else 0.2))
	if l.ends_with("?") or "?" in l.substr(maxi(0, l.length() - 40)):
		face.raise_t = 1.2
	# the cross ones fold their arms to hear you out; the rest stand easy
	listen_anim = "Idle_FoldArms" if cross or face.mood < -0.3 else "Idle"
