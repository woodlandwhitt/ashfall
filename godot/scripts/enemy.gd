# A hostile: wanders near its spawn, notices you by sight or by gunfire, paths to you over Godot's navigation mesh
# (straight-line steering until the mesh has baked), then bites or shoots. Dead ones can be searched.
extends CharacterBody3D

var type := ""
var def: Dictionary = {}
var hp := 40.0
var hp_max := 40.0
var model: Node3D
var rig: Rig
var calm := 1.0             # (build 41) how far off it notices you, of its kind's usual (dozing ones near the vault)
var fap: AnimationPlayer     # (build 40) an animated animal's own animations (Fauna)
var agent: NavigationAgent3D
var home := Vector3.ZERO
var state := "idle"
var target := Vector3.ZERO
var wait := 0.0
var face_yaw := 0.0
var atk_cd := 0.0
var repath := 0.0
var dead := false
var looted := false
var t := 0.0
var flash := 0.0
var quad := false
var ranged := false
var speed := 3.0
var dmg := 8.0
var hostile := true
var bark_cd := 0.0
var ap: AnimationPlayer   # people use Quaternius bodies; creatures keep their original models
var act_t := 0.0          # a one-shot animation (shoot, hit, punch) is playing
var near := true
var idx := -1
var eid := ""          # the spawn's id: quests ask whether a named enemy is dead
var group := ""        # neutral groups (Kess's crew, the herd) turn on you together
var loot = null          # what the body holds once searched
var npc = null           # a townsperson you provoked
var essential := false   # they yield instead of dying
var since_hit := 0.0
var lt: LegTwist          # hips follow the feet when it strafes or backs off
var aiming := false       # last frame it was aiming: it keeps facing you while it moves     # a provoked townsperson cools off when you stop hitting them and walk away
var town_hit := false
var you_hit := false     # only what you had a hand in killing pays XP (guards kill raiders too)
var foe = null           # the companion it is fighting, or null for you
var fly := false         # a vulture: airborne
var fly_c := Vector3.ZERO     # the point it wheels round
var fly_a := 0.0
var fly_mode := "wheel"   # wheel, stoop (diving on you), climb
var fly_t := 0.0
var stun := 0.0         # a flashbang: blind and staggering
var caged := false      # held in a cage until something opens it (the Meridian brute)
var slow := 0.0         # a cryo grenade: frozen to a crawl
var bleed: Array = []   # [damage per second, seconds left]: nails, burning, a glowing wound
var crip := {}           # FOCUS hits: crippled legs slow it, crippled arms spoil its aim
# tactics: what it is doing inside a fight
var tac := "advance"     # advance, strafe, cover, peek, flee, circle
var tac_t := 0.0
var cover_retry := 0.0
var flank_t := 0.0
var flank_side := 0.0
var strafe := 1.0
var cover := Vector3.ZERO
var burst := 0           # shots left in this burst
var windup := 0.0        # a melee blow on its way (you can step out of it)
var slot := 0.0          # the side it comes at you from, so a pack spreads out instead of stacking
var fled := false
var seen_t := 0.0        # how long you've been in its sight
var big := 1.0           # how much larger than a man (its stride, its reach, the weight of its blows)
var lost_t := 0.0        # how long since it last saw you while hunting
var look_t := 0.0
var saw := true
var last_seen := Vector3.ZERO

# outfit, cloth tint, skin tint for the human hostiles
const PEOPLE := {
	"raider": ["Male_Ranger", Color(0.62, 0.5, 0.44), Color(1.0, 0.85, 0.75)],
	"jackal": ["Male_Peasant", Color(0.7, 0.58, 0.4), Color(0.85, 0.7, 0.6)],
	"heavy": ["Male_Ranger", Color(0.38, 0.38, 0.42), Color(0.8, 0.66, 0.56)],
	"marauder": ["Female_Ranger", Color(0.6, 0.32, 0.28), Color(1.0, 0.86, 0.78)],
	"pyro": ["Male_Peasant", Color(0.4, 0.37, 0.34), Color(0.75, 0.6, 0.5)],
	"ghoul": ["Male_Peasant", Color(0.48, 0.48, 0.4), Color(0.8, 0.75, 0.6)],
	"glowhusk": ["Male_Peasant", Color(0.4, 0.44, 0.36), Color(0.62, 0.9, 0.5)],
	"tollking": ["Male_Ranger", Color(0.75, 0.62, 0.3), Color(0.9, 0.75, 0.65)],
	# build 14: the hill families, synths, guard robots and the Iron Wardens in power armour
	"hillfolk": ["Male_Peasant", Color(0.32, 0.38, 0.55), Color(1.0, 0.85, 0.75)],
	"hill_ma": ["Female_Peasant", Color(0.45, 0.3, 0.3), Color(1.0, 0.85, 0.75)],
	"synth": ["Male_Ranger", Color(0.8, 0.8, 0.82), Color(0.9, 0.9, 0.92)],
	"guardbot": ["Male_Knight_Cloth", Color(0.35, 0.37, 0.4), Color(0.4, 0.42, 0.45)],
	"warden": ["Male_Knight_Cloth", Color(0.3, 0.33, 0.25), Color(0.85, 0.7, 0.6)],
	# build 22: the last gunmen still on the old stick rig (the sharpshooter held his rifle straight up at the sky)
	"sniper": ["Male_Ranger", Color(0.36, 0.38, 0.3), Color(0.85, 0.7, 0.6)],
	"hunter": ["Male_Ranger", Color(0.5, 0.4, 0.28), Color(0.9, 0.75, 0.62)],
	"hired": ["Male_Peasant", Color(0.42, 0.42, 0.45), Color(0.95, 0.8, 0.68)],
	"warlord": ["Male_Ranger", Color(0.45, 0.2, 0.18), Color(0.9, 0.75, 0.62)],
	# build 26: what comes out in an eclipse
	"umbral": ["Male_Peasant", Color(0.03, 0.03, 0.035), Color(0.03, 0.03, 0.035)],
}
const MACHINES := ["synth", "guardbot", "warden"]

func setup(d: Dictionary, td: Dictionary) -> void:
	_unwedge.call_deferred()
	type = d.type
	# (build 111) two things the map's own copy of the creatures' numbers leaves out, which is why nothing ever charged and
	# nothing that glows ever left you glowing
	for k in ["charge", "radHit"]:
		if not td.has(k) and Game.DB.enemies.get(type, {}).has(k):
			td[k] = Game.DB.enemies[type][k]
	def = td
	if d.get("name") != null:
		def = td.duplicate()
		def["name"] = String(d.name)
	quad = bool(td.get("quad", false))
	fly = bool(Game.DB.enemies.get(type, {}).get("fly", false)) or type == "vulture"
	ranged = (bool(td.get("ranged", false)) or bool(d.get("ranged", false))) and not quad
	hp_max = float(td.get("hp", 40)) if td.get("hp") != null else 40.0
	hp = hp_max
	speed = (float(td.speed) if td.get("speed") != null else 3.2) * (1.0 if quad else 0.85)
	speed = clampf(speed, 2.2, 6.5)
	dmg = float(td.dmg) if td.get("dmg") != null else 8.0
	# (build 41) the difficulty, and your level: how much it takes, how hard it hits
	hp_max *= Difficulty.hp_mul()
	hp = hp_max
	dmg *= Difficulty.dmg_mul()
	hostile = bool(d.get("hostile", true))
	eid = String(d.get("id", "")) if d.get("id") != null else ""
	group = String(d.get("group", "")) if d.get("group") != null else ""
	position = Vector3(d.x, maxf(Game.height(d.x, d.z), Frontier.floor_at(d.x, d.z)), d.z)
	# (build 50) a spawn placed up on a floor of a building (the Spire's seventh) stands there, not in the lobby
	if d.get("raised", false) and d.get("y") != null and float(d.y) > position.y + 3.0:
		position.y = float(d.y)
	# (build 52) or down under it (Halcyon's laboratory)
	if d.get("under", false) and d.get("y") != null:
		position.y = float(d.y)
	home = position
	face_yaw = randf() * TAU
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	if quad:
		var b := BoxShape3D.new()
		b.size = Vector3(0.7, 0.9, 1.3)
		cs.shape = b
		cs.position.y = 0.45
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = 1.75
		cs.shape = cap
		cs.position.y = 0.88
	add_child(cs)
	var et0 := Time.get_ticks_usec()
	if d.has("look") or d.get("alien", false):
		# a townsperson who turned on you keeps their own face and clothes
		# (build 51: "the visitor becomes a normal npc after hitting it") and the Visitor stays what it is, as do its
		# echoes and the ones who come looking for it
		if String(d.get("npc", "")) == "visitor" or d.get("alien", false):
			model = Humanoid.alien(hash(String(d.get("id", "visitor"))), bool(d.get("armoured", false)))
		else:
			model = Humanoid.person(d.look, hash(String(d.get("npc", ""))), "guard" if type == "townguard" else "")
		add_child(model)
		ap = model.get_node("AnimationPlayer")
		_twist_setup()
		if ranged and not (String(d.get("npc", "")) == "visitor" or d.get("alien", false)):
			ap.play("Pistol_Aim_Neutral")
			ap.seek(0.0, true)
			_arm(d)
		ap.play("Idle")
		if String(d.get("npc", "")) == "visitor":
			var vp := VisitorPowers.new()
			vp.name = "Powers"
			add_child(vp)
	elif (PEOPLE.has(type) or Monster.has(type)) and not quad:
		# every raider his own: cut, dye, skin, hair, beard, headgear (Humanoid.enemy_person)
		# the wreck's sentinel is the saucer's last crewman, in his pressure suit (build 24)
		if String(d.get("id", "")) == "sentinel" or String(d.get("id", "")).begins_with("seeker"):
			# (build 52) and the ones who come looking for the Visitor, in the same suits
			model = Humanoid.alien(hash(String(d.get("id", ""))), true)
		elif type == "umbral":
			model = Humanoid.umbral(hash(String(d.get("id", ""))))
		elif Monster.has(type):
			# (build 111) the husks, Abbott and Mother Rust: bodies of their own, on the same bones
			model = Monster.make(type, hash(String(d.get("id", "")) + type + str(d.x)))
		else:
			model = Humanoid.enemy_person(type, PEOPLE[type], hash(String(d.get("id", "")) + type + str(d.x)))
		add_child(model)
		ap = model.get_node("AnimationPlayer")
		_twist_setup()
		if ranged:
			ap.play("Pistol_Aim_Neutral")
			ap.seek(0.0, true)
			if not String(d.get("id", "")).begins_with("seeker"):
				_arm(d)
		ap.play("Idle")
		ap.seek(randf() * 2.0, true)
		big = maxf(1.0, model.scale.y)
		if big > 1.15 and Monster.has(type):
			var cap2 := CapsuleShape3D.new()
			cap2.radius = 0.36 * big
			cap2.height = 1.78 * big
			cs.shape = cap2
			cs.position.y = cap2.height * 0.5
		# the eldest of them folds and pushes and calls the sky down, the way the child did, but it means it
		if String(d.get("id", "")) == "seeker_3":
			var sp := VisitorPowers.new()
			sp.name = "Powers"
			add_child(sp)
	else:
		if fly:
			model = Vulture.model()
			add_child(model)
		else:
			# (build 34) the ox, the boars and the hounds as animals, not the old build's stacks of boxes
			if Fauna.has(type):
				model = Fauna.make(type, hash(eid + str(d.x)))
				fap = Fauna.anim(model)
			elif Things.has(type):
				# (build 111) the scorpion in its plates, the drones in the air
				model = Things.make(type, hash(eid + str(d.x)))
			elif Beast.has(type):
				model = Beast.make_cached(type, hash(eid + str(d.x)))
			else:
				var ps: PackedScene = load(Game.char_path("enemy_" + type + ".glb"))
				model = ps.instantiate()
			add_child(model)
			if fap == null:
				rig = Rig.new(model, quad)
			_fit_shape(cs)
			if model.has_node("Hover"):
				var cy := CapsuleShape3D.new()
				cy.radius = 0.52
				cy.height = 1.95
				cs.shape = cy
				cs.position.y = 0.98
	Prof.add("e_model_" + type, Time.get_ticks_usec() - et0)
	for mi in model.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).visibility_range_end = float(mi.get_meta("near", 150.0))
	slot = float(absi(hash(eid + str(d.x) + str(d.z))) % 6283) / 1000.0
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 1.0
	agent.target_desired_distance = 1.2
	agent.radius = 0.5
	if "path_search_max_polygons" in agent:
		agent.set("path_search_max_polygons", 1500)
	add_child(agent)
	target = home

# the big ones (the Glow Brute stands near 3.5 m) used to keep a man-sized capsule, so shots at the chest and head
# went straight past them (build 17 report: "cannot shoot brute"); the shape now fits the model
func _fit_shape(cs: CollisionShape3D) -> void:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf: Transform3D = global_transform.affine_inverse() * m.global_transform if is_inside_tree() else _rel(m)
		var b: AABB = xf * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	if quad:
		if box.size.y > 1.2 or maxf(box.size.x, box.size.z) > 1.6:
			var bs := BoxShape3D.new()
			bs.size = Vector3(clampf(box.size.x * 0.8, 0.5, 3.0), clampf(box.size.y * 0.9, 0.6, 3.0), clampf(box.size.z * 0.8, 0.6, 4.0))
			cs.shape = bs
			cs.position = Vector3(0, bs.size.y * 0.5, 0)
		return
	if box.size.y < 2.1:
		return
	var cap := CapsuleShape3D.new()
	cap.radius = clampf(minf(box.size.x, box.size.z) * 0.38, 0.34, 1.1)
	cap.height = maxf(box.size.y * 0.97, cap.radius * 2.0)
	cs.shape = cap
	cs.position = Vector3(0, cap.height * 0.5, 0)
	if OS.get_cmdline_user_args().has("--fitlog"):
		print("FIT ", type, " h ", cap.height, " r ", cap.radius)

func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = n
	while x != null and x != self:
		if x is Node3D:
			t = (x as Node3D).transform * t
		x = x.get_parent()
	return t

# a gun of their own (a handgun: the aiming pose is one-handed), and the arms held on it in a fight
const SIDEARMS := {"raider": ["Pistol_4", "lp_pistol", "lp_machine_pistol", "Revolver_3", "lp_derringer"], "warlord": ["lp_revolver"],
	"hired": ["lp_pistol", "Pistol_4"], "townguard": ["lp_revolver", "Revolver_3"], "townsfolk": ["lp_pistol", "Pistol_4"],
	"marauder": ["lp_machine_pistol", "Pistol_4"], "tollking": ["lp_revolver"], "sniper": ["Sniper_Rifle_West", "SniperRifle_4"], "hunter": ["Revolver_3"]}
var aim_hold: AimHold
func _arm(d: Dictionary) -> void:
	var list: Array = SIDEARMS.get(type, ["Pistol_4"])
	var glb: String = list[absi(hash(String(d.get("id", "")) + str(d.x))) % list.size()]
	var f: Dictionary = Game.DB.gunfit.get(glb, {})
	var fit := Basis(Vector3.UP, float(f.get("ry", 0.0))).scaled(preload("res://scripts/player.gd")._kv(f) if f.has("k") else Vector3.ONE)
	var gf := f.duplicate()
	gf["glb"] = glb
	if type == "warlord" or type == "tollking":
		gf["finish"] = "gold"
	if not glb.begins_with("lp_") and not glb.begins_with("Pistol") and not glb.begins_with("Revolver"):
		gf["pistol"] = false
	else:
		gf["pistol"] = true
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk:
		sk.force_update_all_bone_transforms()
		aim_hold = AimHold.new()
		sk.add_child(aim_hold)
		aim_hold.capture(sk)
	# a rifle to the shoulder in both hands (build 22: the sharpshooter used to carry a pistol)
	if gf.pistol:
		Humanoid.hold_gun(model, load("res://guns/" + glb + ".glb"), fit, gf)
	else:
		Humanoid.shoulder_gun(model, load("res://guns/" + glb + ".glb"), fit, gf)

# spawned inside a boulder or a wreck: step out to clear ground first
func _unwedge() -> void:
	if not is_inside_tree():
		return
	var tr := get_tree()
	await tr.physics_frame
	await tr.physics_frame
	if not is_inside_tree() or dead:
		return
	var c := ClearSpot.near(get_world_3d().direct_space_state, global_position, 0.32, 1.4, [get_rid()], 4.0)
	if c != Vector3.INF and c.distance_to(global_position) > 0.01:
		global_position = c + Vector3.UP * 0.1

# ---------------------------------------------------------------- flying (vultures)
var _roof_c := {}
# the highest solid thing under a spot (a roof, the reactor's dome), or the ground: looked up from high above,
# remembered on a 4 m grid
func _roof_top(p: Vector3) -> float:
	var k := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	if _roof_c.has(k):
		return _roof_c[k]
	var gy: float = Game.height(p.x, p.z)
	var from := Vector3(p.x, gy + 60.0, p.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(p.x, gy - 1.0, p.z), 1, [get_rid()]))
	var top: float = gy if hit.is_empty() else maxf(gy, float(hit.position.y))
	if _roof_c.size() > 400:
		_roof_c.clear()
	_roof_c[k] = top
	return top

# someone with something solid over their head (indoors, under a porch, in the reactor) can't be stooped on
func _covered(pp: Vector3) -> bool:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 1.9, pp + Vector3.UP * 14.0, 1, [get_rid()]))
	return not hit.is_empty() or Frontier.indoors(pp.x, pp.z)

func _fly(d: float) -> void:
	var P := Game.player
	var pp: Vector3 = P.global_position
	var dist := Vector2(pp.x - global_position.x, pp.z - global_position.z).length()
	if dist > 140.0 and state != "chase" and fly_c != Vector3.ZERO:
		return
	fly_t -= d
	atk_cd -= d
	if fly_c == Vector3.ZERO:
		fly_c = home
		fly_a = randf() * TAU
		global_position = home + Vector3.UP * randf_range(9.0, 14.0)
		collision_mask = 0
	if hostile and state != "chase" and dist < float(Game.DB.enemies.get(type, {}).get("detect", 42)) * calm and stun <= 0.0:
		state = "chase"
		voice("alert", 2.0)
	var want := Vector3.ZERO
	var flap := 0.1
	var spd := 7.5 * (0.4 if slow > 0.0 else 1.0)
	var centre := fly_c
	var alt := 12.0
	var rad := 12.0
	if state == "chase" and not Game.dev.invis:
		centre = pp
		alt = 7.0
		rad = 9.0
	match fly_mode:
		"wheel":
			fly_a += d * spd / rad
			var gy: float = Game.height(centre.x + cos(fly_a) * rad, centre.z + sin(fly_a) * rad)
			want = Vector3(centre.x + cos(fly_a) * rad, maxf(gy, centre.y) + alt + sin(t * 0.4) * 1.2, centre.z + sin(fly_a) * rad)
			# (build 42: "vultures can fly through roofs, for example, the Meridian reactor") wheel above whatever is
			# under the circle, not just the ground; and no stooping at someone with a roof over their head
			want.y = maxf(want.y, _roof_top(want) + 4.0)
			if state == "chase" and fly_t <= 0.0 and atk_cd <= 0.0 and stun <= 0.0 and not _covered(pp):
				fly_mode = "stoop"
				fly_t = 4.0
		"stoop":
			want = pp + Vector3.UP * 1.2
			spd = 13.0 * (0.4 if slow > 0.0 else 1.0)
			flap = 0.0
			if global_position.distance_to(want) < 1.6:
				if not Game.dev.invis:
					Game.main.hud.hurt_from(global_position)
					Game.hurt(dmg * randf_range(0.8, 1.2))
					_cry("bite", 0.0)
				atk_cd = float(Game.DB.enemies.get(type, {}).get("atk", 1.4)) + randf_range(2.0, 4.0)
				fly_mode = "climb"
				fly_t = 2.2
			elif fly_t <= 0.0:
				fly_mode = "climb"
				fly_t = 2.0
		"climb":
			var away := (global_position - pp)
			away.y = 0
			away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
			want = global_position + away * 6.0 + Vector3.UP * 5.0
			flap = 1.0
			if fly_t <= 0.0:
				fly_mode = "wheel"
				fly_a = atan2(global_position.z - centre.z, global_position.x - centre.x)
				fly_t = randf_range(3.0, 7.0)
	var to := want - global_position
	var v := to.normalized() * minf(spd, to.length() * 2.0) if to.length() > 0.05 else Vector3.ZERO
	var prev := velocity
	velocity = velocity.lerp(v, 1.0 - exp(-2.5 * d))
	# nothing solid in the way of the next step: a wall or a roof turns it up and away instead of through
	if velocity.length() > 0.1:
		var ahead: Vector3 = global_position + velocity.normalized() * maxf(1.2, velocity.length() * d * 3.0)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, ahead, 1, [get_rid(), Game.player.get_rid()]))
		if not hit.is_empty() and not (hit.collider is CharacterBody3D):
			var nrm: Vector3 = hit.normal
			velocity = (velocity.slide(nrm) + nrm * 2.0 + Vector3.UP * 4.0).limit_length(spd)
			if fly_mode == "stoop":
				fly_mode = "climb"
				fly_t = 1.6
	global_position += velocity * d
	var hv := Vector2(velocity.x, velocity.z)
	if hv.length() > 0.3:
		face_yaw = lerp_angle(face_yaw, atan2(velocity.x, velocity.z), 1.0 - exp(-4.0 * d))
	var turn := wrapf(atan2(velocity.x, velocity.z) - atan2(prev.x, prev.z), -PI, PI) / maxf(d, 0.001)
	model.rotation.y = face_yaw
	Vulture.pose(model, t, flap if velocity.y < 1.0 else 1.0, clampf(turn * 0.25, -0.6, 0.6), clampf(atan2(velocity.y, hv.length() + 0.01), -0.9, 0.6))

func _fall_from_sky() -> void:
	var g: float = Game.height(global_position.x, global_position.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 60.0, 1))
	if not hit.is_empty():
		g = maxf(g, float(hit.position.y))
	var tw := create_tween()
	var tt := sqrt(maxf(0.1, global_position.y - g) / 6.0)
	tw.tween_property(self, "global_position:y", g + 0.15, tt).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(model, "rotation:z", PI * 0.9, tt)
	Vulture.pose(model, 0.0, 0.0, 0.0, 0.0)

func _twist_setup() -> void:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk:
		lt = LegTwist.new()
		sk.add_child(lt)
		lt.setup(sk)

var _hit_at := Vector3.ZERO
var _hit_ms := -9999
func hit(amount: float, at: Vector3, dir: Vector3) -> void:
	if dead:
		return
	# (build 105) where it landed: the part it struck is knocked by it, and if it's the last one, goes first
	_hit_at = at
	_hit_ms = Time.get_ticks_msec()
	if model and ap and not def.get("robot", false):
		Flinch.strike(model, at, dir, clampf(amount / 22.0, 0.35, 1.8))
	calm = 1.0
	if Game.dev.onehit:
		amount = maxf(amount, hp + 1.0)
	hp -= amount
	since_hit = 0.0
	flash = 0.12
	if fap and hp > 0.0 and act_t <= 0.0 and windup <= 0.0:
		act_t = minf(Fauna.one_shot(fap, ["Idle_HitReact1", "Idle_HitReact2"] if randf() < 0.5 else ["Idle_HitReact2", "Idle_HitReact1"]), 0.45)
	if Game.main and Game.main.town_shot:
		town_hit = true
	else:
		you_hit = true
	if ap and hp > 0.0:
		_one_shot(["Hit_Chest", "Hit_Head"][randi() % 2], 0.45)
	if def.get("robot", false) or type in MACHINES:
		# machines spark and ring instead of bleeding
		Game.main._puff(at, -dir, Color(1.0, 0.8, 0.35, 0.95), 10, 3.0)
		Sfx.play_at("k_metal_click", at, -2.0, randf_range(1.2, 1.6))
	else:
		Game.main.blood(at, dir)
	voice("hurt", 0.0, at)
	if hp <= 0.0 and essential:
		if hostile:
			Game.main.npc_yield(self)
		hp = 1.0
		return
	# (build 52) the Visitor, beaten down, asks you to stop: once
	if npc != null and String(npc.id) == "visitor" and hp < hp_max * 0.25 and not Game.flags.has("visitor_plea") and hp > -amount * 0.5 and Game.main:
		Game.flags["visitor_plea"] = 1
		hp = maxf(hp, 1.0)
		hostile = false
		state = "idle"
		velocity = Vector3.ZERO
		Game.main.call_deferred("start_dialog", null, "visitor_plea")
		return
	if hp <= 0.0:
		die(dir)
	else:
		if state != "chase":
			alert()
		state = "chase"
		if not hostile and eid != "" and Game.main:
			hostile = true
			Game.main.make_hostile(eid)
		hostile = true
		velocity += dir * 2.0

func _give_up() -> void:
	state = "idle"
	tac = "advance"
	lost_t = 0.0
	last_seen = Vector3.ZERO
	aiming = false
	target = home
	wait = randf_range(6.0, 10.0)
	if bark_cd <= 0.0 and not quad:
		bark_cd = 6.0
		Sfx.play_at("o_creature1", global_position + Vector3.UP, -6.0, 1.2)

# a gang that watches its own fall loses heart: the ones near a death may break and run for a few seconds (the
# mindless don't: ghouls, glow-husks, machines; nor bosses)
func _morale_hit(at: Vector3) -> void:
	if dead or not hostile or state != "chase" or def.get("boss", false) or def.get("robot", false) or type in ["ghoul", "glowhusk", "brute", "umbral"]:
		return
	if global_position.distance_to(at) > 22.0:
		return
	var fallen := 0
	var standing := 0
	for e in Game.main.enemies:
		if is_instance_valid(e) and e.global_position.distance_to(at) < 25.0 and e.type == type:
			if e.dead:
				fallen += 1
			else:
				standing += 1
	var p := 0.12 + 0.18 * fallen - 0.06 * standing + (0.25 if hp / hp_max < 0.5 else 0.0)
	if randf() < p:
		tac = "flee"
		tac_t = randf_range(3.0, 6.0)

func die(dir: Vector3) -> void:
	dead = true
	# (build 52) the Visitor's echoes don't leave bodies: they go out like a breath on glass
	if eid.begins_with("visitor_echo"):
		collision_layer = 0
		Game.main._puff(global_position + Vector3.UP, Vector3.UP, Color(0.7, 1.0, 0.95, 0.9), 12, 2.0)
		Game.main.enemies.erase(self)
		queue_free()
		return
	if Game.main:
		Fight.falls(self, func(): return body_pos())
		for e in Game.main.enemies:
			if e != self and is_instance_valid(e):
				e._morale_hit(global_position)
	# (build 41) a body bleeds out where it falls
	if Game.main and not def.get("robot", false) and not type in MACHINES:
		Game.main.blood(global_position + Vector3.UP * 0.9, dir if dir.length() > 0.1 else Vector3.UP, true)
		var gp := global_position
		get_tree().create_timer(0.8).timeout.connect(func(): if Game.main: Game.main.splat(gp + Vector3.UP * 0.3, 1.6, true))
	if Game.perks.has("bloody_mess") and Game.main and not def.get("robot", false):
		for i in 4:
			Game.main.blood(global_position + Vector3(randf() - 0.5, 0.6 + randf(), randf() - 0.5), Vector3(randf() - 0.5, 0.8, randf() - 0.5).normalized())
	if npc != null and Game.main:
		Game.main.npc_died(self)
	if idx >= 0:
		Game.dead[str(idx)] = true
	state = "dead"
	if fly:
		collision_layer = 0
		voice("die")
		_fall_from_sky()
		Game.on_kill(type, eid)
		if you_hit or not town_hit:
			Game.add_xp(int(def.get("xp", 24)) if def.get("xp") != null else 24)
		return
	collision_layer = 0
	voice("die")
	# the pose helpers stop holding the body up: the aim on the arms, the twist through the hips and legs
	# (left running, they kept some of the dead standing - build 17 report)
	if aim_hold:
		aim_hold.active = false
	if lt:
		lt.active = false
	velocity = Vector3.ZERO
	# build 31: a person goes limp and falls the way the shot or the blast sent them (a robot, a beast, keeps its fall)
	if Monster.has(type):
		Monster.died(model)
	if ap and not def.get("robot", false) and not quad and big < 1.2 and _limp(dir):
		Game.on_kill(type, eid)
		if you_hit or not town_hit:
			Game.add_xp(int(def.get("xp", 40)) if def.get("xp") != null else 40)
		return
	if ap:
		ap.active = true
		ap.speed_scale = 1.0 / (1.0 + (big - 1.0) * 0.5)
		ap.play("Death01", 0.1)
		ap.seek(0.0, true)
		Game.on_kill(type, eid)
		if you_hit or not town_hit:
			Game.add_xp(int(def.get("xp", 40)) if def.get("xp") != null else 40)
		return
	if fap:
		# (build 40) an animal falls the way it falls: its own death, held at the end
		fap.active = true
		var dl := Fauna.one_shot(fap, ["Death"])
		get_tree().create_timer(maxf(0.1, dl - 0.05)).timeout.connect(func(): if is_instance_valid(fap): fap.pause())
		Game.on_kill(type, eid)
		if you_hit or not town_hit:
			Game.add_xp(int(def.get("xp", 25)) if def.get("xp") != null else 25)
		return
	if model.has_node("Hover"):
		(model.get_node("Hover") as Hover).down()
		Game.on_kill(type, eid)
		if you_hit or not town_hit:
			Game.add_xp(int(def.get("xp", 40)) if def.get("xp") != null else 40)
		return
	var tw := create_tween()
	var side := 1.0 if randf() < 0.5 else -1.0
	tw.tween_property(model, "rotation:z", side * PI / 2.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(model, "position:y", 0.25 if quad else 0.3, 0.45)
	Game.on_kill(type, eid)
	if you_hit or not town_hit:
		Game.add_xp(int(def.get("xp", 25 if quad else 40)) if def.get("xp") != null else (25 if quad else 40))

func hear(at: Vector3) -> void:
	if not dead and hostile and global_position.distance_to(at) < 60.0:
		state = "chase"

# line of sight through the world (not through you or itself: both sit on the world's collision layer)
func can_see(p: Vector3, from := Vector3.INF) -> bool:
	if Game.dev.invis:
		return false
	var a := (global_position if from == Vector3.INF else from) + Vector3.UP * 1.2
	if Nade.Cloud.blocks(a, p + Vector3.UP * 1.3):
		return false
	return not Game.ray_hit(get_world_3d().direct_space_state, a, p + Vector3.UP * 1.3, 1, [get_rid(), Game.player.get_rid()])

# a shout brings the rest of its group (or anything hostile close by) into the fight
# the shout carries, but not everyone drops what they're doing at once: the nearest come first, the rest a beat
# later, and anything far off only if it can actually hear
func alert() -> void:
	for e in Game.main.enemies:
		if e != self and is_instance_valid(e) and not e.dead and e.hostile and e.state != "chase":
			var dd: float = e.global_position.distance_to(global_position)
			if dd < 18.0:
				e._join_later(0.2 + dd * 0.12 + randf() * 1.2)

var joining := false
func _join_later(delay: float) -> void:
	if joining:
		return
	joining = true
	await get_tree().create_timer(delay, false).timeout
	joining = false
	if is_instance_valid(self) and not dead and state != "chase":
		state = "chase"
		tac = "advance"

# only a few can be on you at once: the others hang back in a loose ring, waiting for a gap, as a real pack or gang
# would (and the gunmen take turns rather than all firing together)
static func _closers(pp: Vector3, me) -> int:
	var n := 0
	for e in Game.main.enemies:
		if e != me and is_instance_valid(e) and not e.dead and e.hostile and e.state == "chase" and not e.ranged and e.global_position.distance_to(pp) < 4.5:
			n += 1
	return n

static var shots: Array = []   # recent shot times, all gunmen together
static func _may_fire() -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	while not shots.is_empty() and now - float(shots[0]) > 1.2:
		shots.pop_front()
	return shots.size() < 4

func _fired() -> void:
	shots.append(Time.get_ticks_msec() / 1000.0)

# (build 51, the performance pass) someone you can see but who isn't close (20 m and more) is animated a third as
# often: their animation is stepped by hand every third frame, by the time that's passed, instead of every frame.
# In a town square that's most of the people, and their skeletons were a good share of every frame.
var agent_on := true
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

# (build 103) one far off, or only standing about, doesn't think sixty times a second: _doze steps go by without it, and
# the time they took is made up in the next one. Nothing that's after you, reeling, hit or bleeding ever dozes.
var _doze := 0
var _dd := 0.0
func _physics_process(d: float) -> void:
	if dead and flash <= 0.0:
		return
	if _doze > 0:
		if state != "chase" and stun <= 0.0 and flash <= 0.0 and bleed.is_empty() and not dead:
			_doze -= 1
			_dd += d
			return
		_doze = 0
	d += _dd
	_dd = 0.0
	if Game.dev.noai and not dead:
		velocity = Vector3.ZERO
		return
	t += d
	if flash > 0.0:
		flash -= d
	if dead:
		return
	if not bleed.is_empty():
		bleed[1] = float(bleed[1]) - d
		hp -= float(bleed[0]) * d
		if hp <= 0.0:
			die(Vector3.UP)
			return
		if float(bleed[1]) <= 0.0:
			bleed = []
	slow = maxf(0.0, slow - d)
	if fly:
		_fly(d)
		return
	if caged:
		# pacing the cage, watching you
		velocity = Vector3(0, -0.5 if is_on_floor() else -6.0, 0)
		move_and_slide()
		var to := Game.player.global_position - global_position
		face_yaw = lerp_angle(face_yaw, atan2(to.x, to.z), 1.0 - exp(-3.0 * d))
		if model:
			model.rotation.y = face_yaw
		if rig:
			rig.animate(d, 0.4 + 0.4 * sin(t * 1.7), t, false)
		elif fap:
			Fauna.drive(fap, 0.6, t)
		return
	if stun > 0.0:
		# reeling: no shooting, no chasing, a stagger on the spot
		stun -= d
		velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-6.0 * d))
		velocity.z = lerpf(velocity.z, 0.0, 1.0 - exp(-6.0 * d))
		velocity.y = -6.0 if not is_on_floor() else -0.5
		move_and_slide()
		if ap:
			Humanoid.play(ap, "Hit_Head" if ap.has_animation("Hit_Head") else "Idle", 0.6)
		if aim_hold:
			aim_hold.target_w = 0.0
		return
	var P := Game.player
	var pp := P.global_position
	var dist := global_position.distance_to(pp)
	# a companion closer than you draws the fight
	foe = null
	if state == "chase" and hostile:
		for c in Game.main.party:
			if c.down <= 0.0:
				var cd: float = global_position.distance_to(c.global_position)
				if cd < dist * 0.8 and cd < 30.0:
					foe = c
					pp = c.global_position
					dist = cd
		# and so does a town guard who's shooting at it (build 19)
		for c in Game.main.defenders:
			if is_instance_valid(c) and c.visible and c.down <= 0.0 and not c.hostile:
				var cd: float = global_position.distance_to(c.global_position)
				if cd < dist * 0.8 and cd < 34.0:
					foe = c
					pp = c.global_position
					dist = cd
	var is_near := dist < 55.0
	if ap and is_near != near:
		near = is_near
		ap.active = near
	elif fap and is_near != near:
		near = is_near
		fap.active = near
	# (build 51) way-finding only near you, or on your trail (see npc.gd)
	var ag_on: bool = dist < 60.0 or state == "chase"
	if agent and ag_on != agent_on:
		agent_on = ag_on
		agent.process_mode = Node.PROCESS_MODE_INHERIT if ag_on else Node.PROCESS_MODE_DISABLED
	# (build 51) the ones not in your face animated a third as often (see npc.gd), unless they're after you
	if state != "chase" or dist > 25.0:
		_anim_lod(ap if ap else fap, dist * dist, d)
	elif anim_mid:
		_anim_lod(ap if ap else fap, 0.0, d)
	if dist > 90.0 and state != "chase":
		_doze = 12 + absi(idx) % 5
		return
	act_t -= d
	atk_cd -= d
	bark_cd -= d
	var spd := 0.0
	var aim := false
	if Game.hp <= 0.0 and state == "chase":
		state = "idle"
	match state:
		"idle":
			aiming = false
			wait -= d
			if wait <= 0.0:
				var a := randf() * TAU
				target = home + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 10.0)
				wait = randf_range(4.0, 9.0)
			if global_position.distance_to(target) > 1.0:
				spd = _move_to(target, speed * 0.35, d)
			# what it notices depends on you: sneaking, standing still and being behind it all help
			var vis: float = Game.player.visibility() if Game.player and foe == null else 1.0
			var facev := Vector3(sin(face_yaw), 0, cos(face_yaw))
			var tov := pp - global_position
			tov.y = 0.0
			if tov.length() > 0.1 and facev.dot(tov.normalized()) < -0.2:
				vis *= 0.55
			if hostile and Game.hp > 0.0 and dist < (24.0 if quad else 30.0) * vis and int(t * 4.0) % 2 == 0 and can_see(pp):
				state = "chase"
				tac = "advance"
				alert()
				if bark_cd <= 0.0:
					bark_cd = 4.0
					voice("alert", -2.0)
		"chase":
			if dist > 70.0:
				state = "idle"
			# it hunts what it last saw, not you through the walls; lose it long enough, far enough from home,
			# and it gives up and goes back (build 17: "mobs swarm you relentlessly")
			look_t -= d
			if look_t <= 0.0:
				look_t = 0.25
				saw = dist < 4.0 or foe != null or can_see(pp)
			if saw:
				lost_t = 0.0
				last_seen = pp
			else:
				lost_t += d
			if lost_t > 2.5 and last_seen != Vector3.ZERO:
				pp = last_seen
				dist = global_position.distance_to(pp)
				if dist < 2.0 and lost_t > 6.0 or lost_t > 16.0 or global_position.distance_to(home) > 110.0 and lost_t > 4.0:
					_give_up()
			var r := _tactics(d, pp, dist)
			spd = r[0]
			aim = r[1]
	if spd == 0.0:
		velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-8.0 * d))
		velocity.z = lerpf(velocity.z, 0.0, 1.0 - exp(-8.0 * d))
	# a hostile standing still on the ground skips the physics step
	if spd > 0.0 or not is_on_floor() or Vector2(velocity.x, velocity.z).length() > 0.05:
		velocity.y = -6.0 if not is_on_floor() else -0.5
		# (build 103) strolling, not after anyone: every other step past 18 m, every third past 40, that many steps' worth
		var many := clampf(d * Engine.physics_ticks_per_second, 1.0, 4.0)
		if many > 1.5:
			var v0 := velocity
			velocity *= many
			move_and_slide()
			velocity = v0
		else:
			move_and_slide()
		if state == "idle" and dist > 18.0 and is_on_floor():
			_doze = 1 if dist < 40.0 else 2
	elif state == "idle" and dist > 30.0:
		_doze = 3 if dist < 55.0 else 7
	model.rotation.y = face_yaw
	if dist < 55.0:
		if ap:
			if act_t <= 0.0:
				var a := "Idle"
				var zed: bool = type in ["ghoul", "glowhusk", "umbral"]
				if spd > 2.0:
					a = "Jog_Fwd" if not zed or spd > 3.8 else "Zombie_Walk_Fwd"
				elif spd > 0.3:
					a = "Walk" if not zed else "Zombie_Walk_Fwd"
				elif zed:
					a = "Zombie_Idle"
				elif aim:
					a = "Crouch_Idle_Loop" if (def.get("sniper", false) or type == "sniper") and ap.has_animation("Crouch_Idle_Loop") else "Pistol_Aim_Neutral"
				var sgn := LegTwist.drive(lt, face_yaw, velocity) if spd > 0.3 else LegTwist.drive(lt, face_yaw, Vector3.ZERO)
				Humanoid.play(ap, a, (clampf(spd / 3.2, 0.8, 1.4) if spd > 2.0 else 1.0) * sgn / (1.0 + (big - 1.0) * 0.6))
			if aim_hold:
				# in a fight the gun stays up and on you, whatever the legs are doing
				# (only while it's actually facing you to shoot: held up while it walked somewhere else, the gun pointed
				# wherever its feet were going - build 17 report)
				var off := absf(wrapf(atan2(Game.player.global_position.x - global_position.x, Game.player.global_position.z - global_position.z) - face_yaw, -PI, PI))
				var fighting: bool = hostile and state == "chase" and aiming and off < 0.6
				aim_hold.target_w = 1.0 if fighting and act_t <= 0.0 else 0.0
				var tp: Vector3 = (foe.global_position if foe else Game.player.global_position) + Vector3.UP * 1.2
				var fp := global_position + Vector3.UP * 1.4
				aim_hold.pitch = atan2(tp.y - fp.y, Vector2(tp.x - fp.x, tp.z - fp.z).length()) if fighting else 0.0
		elif rig:
			rig.animate(d, spd, t, aim)
		elif fap and act_t <= 0.0:
			Fauna.drive(fap, spd, t)

# ---------------------------------------------------------------- fighting
# Animals and brawlers come at you from different sides, circle out of reach between bites and wind up each blow
# (step back and it misses). Gunmen keep a working distance, strafe while they shoot in bursts, back off when you
# close in, duck behind cover to recover when hurt, and break and run when nearly dead.
# (build 41: "they don't swarm you all at once") only so many come at you at a time, the nearest; the rest keep
# off at fifteen metres or so, edging round, and come in as a place opens up
static var _turns := {}
static var _turns_f := -1
func _my_turn(dist: float) -> bool:
	var f := Engine.get_physics_frames()
	if f - _turns_f > 15:
		_turns_f = f
		_turns.clear()
		var near: Array = []
		for e in Game.main.enemies:
			if is_instance_valid(e) and not e.dead and e.hostile and e.state == "chase" and e.foe == null:
				near.append([e.global_position.distance_to(Game.player.global_position), e])
		near.sort_custom(func(a, b): return a[0] < b[0])
		for i in near.size():
			_turns[near[i][1].get_instance_id()] = i < Difficulty.at_once()
	return bool(_turns.get(get_instance_id(), true)) or dist < 6.0

# (build 111) what the boars, Old Tusker and the Glow Brute were always down as doing in the game's own notes and never did.
# A boar lowers its head, paws, and comes: dead straight and twice as fast as it runs, so you step aside; into a wall and it's
# stunned. The brute puts both fists into the ground, and it goes through the floor in a ring: be off, or be off your feet
var sp := ""
var sp_t := 0.0
var sp_cd := randf_range(1.5, 4.0)
var sp_dir := Vector3.ZERO
var sp_hit := false
func _special(d: float, pp: Vector3, dist: float) -> Array:
	sp_cd -= d
	if sp == "":
		if sp_cd > 0.0 or windup > 0.0 or foe != null or crip.has("legs") or absf(pp.y - global_position.y) > 1.8:
			return []
		if quad and def.get("charge", false) and dist > 5.5 and dist < 20.0 and can_see(pp):
			sp = "paw"
			sp_t = 0.8
			_cry("attack", 2.0)
			if fap:
				act_t = 0.8
				Fauna.one_shot(fap, ["Attack_Headbutt", "Idle_Headlow", "Idle_2_HeadLow"])
				fap.speed_scale = 0.6
		elif type == "brute" and dist < 7.5 and can_see(pp):
			sp = "raise"
			sp_t = 1.05
			_one_shot("TreeChopping" if ap and ap.has_animation("TreeChopping") else "OverhandThrow", 1.5)
			if ap:
				ap.speed_scale = 0.62
			_cry("attack", 3.0)
		else:
			return []
	sp_t -= d
	match sp:
		"paw":
			_face(pp, d)
			if sp_t <= 0.0:
				sp = "charge"
				sp_t = 1.7
				sp_hit = false
				# (at where you are now, and no turning)
				sp_dir = Vector3(pp.x - global_position.x, 0, pp.z - global_position.z).normalized()
				face_yaw = atan2(sp_dir.x, sp_dir.z)
			return [0.0, false]
		"charge":
			var v := sp_dir * speed * 2.0
			velocity.x = lerpf(velocity.x, v.x, 1.0 - exp(-9.0 * d))
			velocity.z = lerpf(velocity.z, v.z, 1.0 - exp(-9.0 * d))
			var wide := 2.4 if type == "tusker" else 1.7
			if not sp_hit and dist < wide:
				sp_hit = true
				_deal(dmg * randf_range(1.3, 1.6))
				Game.player.velocity += sp_dir * (9.0 if type == "tusker" else 5.5) + Vector3.UP * 3.2
				sp_t = minf(sp_t, 0.45)
			if sp_t < 1.5 and is_on_wall():
				# into something that didn't move
				sp = "spent"
				sp_t = 2.4
				velocity = Vector3.ZERO
				Game.main._puff(global_position + sp_dir * 1.2 + Vector3.UP * 0.6, -sp_dir, Color(0.55, 0.47, 0.36, 0.8), 18, 3.0)
				Sfx.play_at(Fight.pick("m_blunt"), global_position + Vector3.UP, 2.0, 0.7)
				if fap:
					act_t = Fauna.one_shot(fap, ["Idle_HitReact1"])
			elif sp_t <= 0.0:
				sp = "spent"
				sp_t = 0.9
			return [speed * 2.0, false]
		"raise":
			_face(pp, d)
			if sp_t <= 0.0:
				_slam(dist)
				sp = "spent"
				sp_t = 1.1
			return [0.0, false]
		"spent":
			if sp_t <= 0.0:
				sp = ""
				sp_cd = randf_range(4.5, 8.0)
			return [0.0, false]
	return []

func _slam(dist: float) -> void:
	var f := global_position
	for i in 14:
		var a := i * TAU / 14.0
		var u := Vector3(cos(a), 0, sin(a))
		Game.main._puff(f + u * 1.6 + Vector3.UP * 0.15, (u + Vector3.UP * 0.5).normalized(), Color(0.5, 0.52, 0.36, 0.75), 5, 7.5)
	Sfx.play_at(Fight.pick("m_blunt"), f, 6.0, 0.5)
	var near := clampf(1.0 - dist / 16.0, 0.0, 1.0)
	Game.player.hurt_shake = maxf(Game.player.hurt_shake, near * 1.2)
	# (it runs along the ground: jump it, or be seven metres off)
	if dist < 7.0 and Game.player.is_on_floor():
		var k := 1.15 * (1.0 - dist / 10.0)
		_deal(dmg * k)
		var u2 := (Game.player.global_position - f) * Vector3(1, 0, 1)
		Game.player.velocity += u2.normalized() * 6.0 * k + Vector3.UP * 3.5

func _tactics(d: float, pp: Vector3, dist: float) -> Array:
	var spd := 0.0
	var aim := false
	if def.get("charge", false) or type == "brute":
		var s_ := _special(d, pp, dist)
		if not s_.is_empty():
			return s_
	if foe == null and hostile and Game.main and not _my_turn(dist):
		# waiting for a gap: hold off, circle, watch
		var away := (global_position - pp)
		away.y = 0.0
		var hold := pp + away.normalized() * 15.0 + Vector3(-away.z, 0, away.x).normalized() * sin(t * 0.4 + slot) * 4.0
		_face(pp, d)
		return [_move_to(hold, speed * 0.45, d), false]
	tac_t -= d
	var sees := can_see(pp)
	seen_t = seen_t + d if sees else 0.0
	var leg := (0.55 if crip.has("legs") else 1.0) * (0.35 if slow > 0.0 else 1.0)
	var to := pp - global_position
	to.y = 0.0
	var dirv := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	var side := Vector3(-dirv.z, 0, dirv.x)
	var hurt := hp / hp_max
	# nearly dead: run (bosses and the essential never do)
	if not fled and hurt < 0.22 and not def.get("boss", false) and not essential and randf() < 0.6:
		fled = true
		tac = "flee"
		tac_t = randf_range(4.0, 7.0)
	if tac == "flee":
		aiming = false
		if tac_t <= 0.0:
			tac = "advance"
		else:
			return [_move_to(global_position - dirv * 8.0 + side * strafe * 3.0, speed * leg, d), false]
	if windup > 0.0:
		windup -= d
		_face(pp, d)
		if windup <= 0.0:
			var reach := ((1.9 if quad else 2.0) + 0.4) * (1.0 + (big - 1.0) * 0.6)
			if dist <= reach:
				_deal(dmg * randf_range(0.7, 1.2))
			atk_cd = 1.0 if quad else 1.1
			if quad or randf() < 0.5:
				tac = "circle"
				tac_t = randf_range(0.8, 1.6)
				strafe = 1.0 if randf() < 0.5 else -1.0
		return [0.0, false]
	if not ranged:
		aiming = false
		var reach := 1.9 if quad else 2.0 * (1.0 + (big - 1.0) * 0.6)
		if tac == "circle" and tac_t > 0.0:
			# back off a little and circle, then come again
			var ring := pp - dirv * 3.2 + side * strafe * 2.5
			return [_move_to(ring, speed * 0.8 * leg, d), false]
		tac = "advance"
		var crowd := _closers(pp, self)
		if dist > reach and dist < 7.5 and crowd >= (3 if quad else 2):
			# too many already on you: hold a loose ring, edge round, wait for a gap
			var ring2 := pp - dirv * randf_range(5.0, 6.0) + side * sin(t * 0.7 + slot) * 2.5
			_face(pp, d)
			return [_move_to(ring2, speed * 0.45 * leg, d), false]
		if dist > reach:
			# from far away, straight in; close up, come round to its own side of you
			var goal := pp
			if dist < 7.0:
				var off := Vector3(cos(slot), 0, sin(slot))
				goal = pp + off * reach * 0.8
				if goal.distance_to(global_position) < 0.6:
					goal = pp
			# zig-zag when you're pointing a gun at it
			var aimed := (-Game.player.global_transform.basis.z).dot(-dirv) > 0.96
			if aimed and dist > 4.0:
				goal += side * sin(t * 3.0 + slot) * 2.5
			spd = _move_to(goal, speed * leg * (1.15 if dist < 6.0 else 1.0), d)
		else:
			_face(pp, d)
		if atk_cd <= 0.0 and dist <= reach and sees:
			windup = 0.32 if quad else 0.4
			if fap:
				act_t = minf(Fauna.one_shot(fap, ["Attack", "Attack_Headbutt", "Jump"]), 0.9)
			if not quad:
				_one_shot("Zombie_Scratch" if type in ["ghoul", "glowhusk", "umbral"] and ap.has_animation("Zombie_Scratch") else ["Punch_Jab", "Punch_Cross"][randi() % 2], 0.6)
			if quad:
				# (build 66) its own cry as it goes for you (every animal used to bark like the hound)
				_cry("attack", -3.0)
			else:
				Sfx.play_at("k_cloth1", global_position + Vector3.UP, -3.0, randf_range(0.9, 1.1))
		return [spd, false]
	# ---- gunmen
	var want_lo := 7.0
	var want_hi := 20.0
	var reach_aim := 28.0
	var sniper: bool = def.get("sniper", false) or type == "sniper"
	if sniper:
		# a sharpshooter keeps far off and works from where it is (build 22: it used to run up on you like the rest)
		want_lo = 26.0
		want_hi = 58.0
		reach_aim = minf(float(def.get("range", 75.0)) - 5.0, 70.0)
	# A failed cover search is ten rays. Stagger retries in the open desert.
	cover_retry -= d
	if hurt < 0.5 and tac != "cover" and tac != "peek" and tac_t <= 0.0 and cover_retry <= 0.0:
		cover_retry = randf_range(0.8, 1.4)
		var _pen_cover := Time.get_ticks_usec()
		var c = _find_cover(pp)
		Prof.add("en_cover", Time.get_ticks_usec() - _pen_cover)
		if c != null:
			cover = c
			tac = "cover"
			tac_t = randf_range(5.0, 8.0)
	match tac:
		"cover":
			if global_position.distance_to(cover) > 0.8:
				spd = _move_to(cover, speed * 1.1 * leg, d)
				# shoot back on the way if it can
				aim = sees and dist < 26.0
			else:
				_face(pp, d)
				hp = minf(hp_max, hp + hp_max * 0.03 * d)   # catching its breath behind the wall
				if tac_t <= 2.5 or (tac_t <= 4.0 and randf() < d):
					tac = "peek"
					tac_t = randf_range(2.0, 3.5)
					burst = 3
			if tac_t <= 0.0:
				tac = "strafe"
		"peek":
			# step out sideways until it can see you, empty a burst, then back
			if not sees:
				spd = _move_to(cover + side * strafe * 2.0, speed * leg, d)
			else:
				_face(pp, d)
				aim = true
			if tac_t <= 0.0 or burst <= 0:
				tac = "cover" if hurt < 0.5 else "strafe"
				tac_t = randf_range(2.5, 4.0)
		_:
			if sniper and dist < want_lo:
				# a sharpshooter caught close breaks off and runs for distance, then turns to shoot again
				spd = _move_to(global_position - dirv * 6.0 + side * strafe * 2.0, speed * 1.1 * leg, d)
				aim = dist > 14.0 and sees
			elif sniper and sees and dist <= want_hi:
				# in its spot: still, low, the rifle on you
				_face(pp, d)
				aim = true
			elif not sees or dist > want_hi:
				tac = "advance"
				# a sharpshooter only edges round for a line on you, never closer than its range
				var goal := pp if not sniper else global_position + side * strafe * 4.0 + dirv * (2.0 if dist > want_hi else 0.0)
				# Break up a straight queue at cover. Probe one side, then
				# the other, holding the chosen approach until the next path.
				if not sniper and not sees and dist > 5.0 and dist < 23.0 and Game.nav_ready:
					flank_t -= d
					if flank_t <= 0.0:
						flank_t = 1.1 + slot * 0.1
						flank_side = 0.0
						var first := -1.0 if slot < PI else 1.0
						for sign_k: float in [first, -first]:
							var candidate := global_position + side * sign_k * 3.2 + dirv * 1.8
							if can_see(pp, candidate) and not Game.ray_hit(get_world_3d().direct_space_state, global_position + Vector3.UP, candidate + Vector3.UP, 1, [get_rid()]):
								flank_side = sign_k
								break
					if flank_side != 0.0:
						goal = global_position + side * flank_side * 3.2 + dirv * 1.8
				else:
					flank_t = 0.0
				spd = _move_to(goal, speed * (0.6 if sniper else 1.0) * leg, d)
				aim = sees and dist < reach_aim
			elif dist < want_lo:
				# too close for comfort: give ground while shooting
				spd = _move_to(global_position - dirv * 3.0 + side * strafe, speed * 0.85 * leg, d)
				aim = true
			else:
				if tac != "strafe" or tac_t <= 0.0:
					tac = "strafe"
					tac_t = randf_range(1.2, 2.8)
					strafe = -strafe if randf() < 0.7 else strafe
				var sgoal := global_position + side * strafe * 2.0
				if can_see(pp, sgoal):
					spd = _move_to(sgoal, speed * 0.55 * leg, d)
				else:
					strafe = -strafe
				aim = true
			if spd < 0.5:
				_face(pp, d)
	aiming = aim and sees and dist < reach_aim
	if aiming:
		face_yaw = lerp_angle(face_yaw, atan2(to.x, to.z), 1.0 - exp(-12.0 * d))
		# it takes a moment to find you, then fires in bursts, and only down the barrel: never over its shoulder
		var off := absf(wrapf(atan2(to.x, to.z) - face_yaw, -PI, PI))
		if atk_cd <= 0.0 and seen_t > 0.35 and off < 0.35 and (burst > 0 or _may_fire()):
			if burst <= 0:
				burst = 2 + randi() % 2
			burst -= 1
			atk_cd = 0.35 if burst > 0 else randf_range(1.5, 2.3)
			_fired()
			_attack(dist, spd)
	return [spd, aim]

# somewhere 4-12 m away that a wall or a rock hides from you
func _find_cover(pp: Vector3) -> Variant:
	var best = null
	var bd := 1e9
	for i in 10:
		var a := randf() * TAU
		var r := randf_range(4.0, 12.0)
		var c := global_position + Vector3(cos(a), 0, sin(a)) * r
		c.y = Game.height(c.x, c.z)
		if c.distance_to(pp) < 6.0 or absf(c.y - global_position.y) > 2.0:
			continue
		if not Game.ray_hit(get_world_3d().direct_space_state, pp + Vector3.UP * 1.5, c + Vector3.UP * 1.0, 1, [get_rid(), Game.player.get_rid()]):
			continue
		var sc := c.distance_to(global_position) - c.distance_to(pp) * 0.3
		if sc < bd:
			bd = sc
			best = c
	return best

func _deal(amount: float) -> void:
	Fight.by = ("blunt" if randf() < 0.5 else "punch") if not ranged and not quad else ""
	Fight.by_ms = Time.get_ticks_msec()
	if foe and is_instance_valid(foe):
		foe.hurt(amount)
	else:
		if Game.main and Game.main.hud:
			Game.main.hud.hurt_from(global_position + Vector3.UP * 1.2)
		Game.hurt(amount)
		# (build 111) and what comes off the ones that glow: it was in the game's notes for each of them, and never given
		if not ranged and def.get("radHit") != null:
			Game.add_rad(float(def.radHit) * 0.6)
	if not ranged:
		if quad:
			_cry("bite", 0.0)
		else:
			if foe:
				Sfx.play_at(Fight.pick("m_blunt"), global_position + Vector3.UP, -2.0, randf_range(0.9, 1.1))
			if randf() < 0.4 and not def.get("robot", false):
				Sfx.play_at(Fight.pick("v_effort"), global_position + Vector3.UP * 1.5, -8.0, randf_range(0.85, 1.05))

func _one_shot(anim: String, dur: float) -> void:
	if ap == null:
		return
	ap.play(anim, 0.06)
	ap.seek(0.0, true)
	act_t = dur

func _face(p: Vector3, d: float) -> void:
	var to := p - global_position
	face_yaw = lerp_angle(face_yaw, atan2(to.x, to.z), 1.0 - exp(-8.0 * d))

var _stuck_t := 0.0
var _stuck_p := Vector3.ZERO
var _side_t := 0.0
var _side_v := Vector3.ZERO
var _pack: Array = []
var _pack_t := randf() * 0.25
func _move_to(p: Vector3, spd: float, d: float) -> float:
	var next := p
	if Game.nav_ready:
		repath -= d
		# (build 103: and not at all while where it's going has hardly moved)
		if repath <= 0.0 and p.distance_squared_to(agent.target_position) < 0.64 and _side_t <= 0.0 and not agent.is_navigation_finished():
			repath = 0.4
		elif repath <= 0.0 and Game.path_turn():
			agent.target_position = p
			repath = 0.4
		if not agent.is_navigation_finished():
			var _pen_next := Time.get_ticks_usec()
			next = agent.get_next_path_position()
			Prof.add("en_next", Time.get_ticks_usec() - _pen_next)
	var to := next - global_position
	to.y = 0
	if to.length() < 0.05:
		return 0.0
	var v := to.normalized() * spd
	# build 31: stuck (on a corner, a rock, another of them): a step to the side and a fresh path
	_stuck_t += d
	if _stuck_t > 1.0:
		var moved := Vector2(global_position.x - _stuck_p.x, global_position.z - _stuck_p.z).length()
		if moved < 0.3 * spd and spd > 0.8:
			_side_t = 0.7
			_side_v = Vector3(-to.z, 0, to.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
			repath = 0.0
		_stuck_t = 0.0
		_stuck_p = global_position
	if _side_t > 0.0:
		_side_t -= d
		v = (_side_v * 0.8 + to.normalized() * 0.3).normalized() * spd
	# keep a little room between pack members
	# (build 103: who's near is looked up four times a second; every one of the hundred-odd creatures about was
	# measured against on every step by each one walking, which was most of what a herd of cattle cost)
	_pack_t -= d
	if _pack_t <= 0.0:
		_pack_t = 0.25
		_pack.clear()
		for e in Game.main.enemies:
			if e != self and is_instance_valid(e) and not e.dead and global_position.distance_squared_to(e.global_position) < 25.0:
				_pack.append(e)
	for e in _pack:
		if is_instance_valid(e) and not e.dead:
			var aw: Vector3 = global_position - e.global_position
			aw.y = 0.0
			var l := aw.length()
			if l < 1.7 and l > 0.01:
				v += aw / l * (1.7 - l) * spd * 1.6
	velocity.x = lerpf(velocity.x, v.x, 1.0 - exp(-8.0 * d))
	velocity.z = lerpf(velocity.z, v.z, 1.0 - exp(-8.0 * d))
	if not aiming:
		face_yaw = lerp_angle(face_yaw, atan2(v.x, v.z), 1.0 - exp(-8.0 * d))
	return Vector2(velocity.x, velocity.z).length()

# (build 52) what fights with its mind, not a gun: the Visitor, its echoes, the ones who come for it
func _psi() -> bool:
	return (npc != null and String(npc.id) == "visitor") or bool(def.get("psi", false)) or eid.begins_with("seeker") or eid.begins_with("visitor_echo")

func _attack(dist: float, moving := 0.0) -> void:
	_one_shot("Pistol_Shoot", 0.3)
	if not _psi():
		Sfx.play_at("pistol_far" if dist > 14.0 else "pistol", global_position + Vector3.UP * 1.4, -2.0, randf_range(0.9, 1.05))
	var tp: Vector3 = (foe.global_position if foe else Game.player.global_position) + Vector3.UP * 1.3
	var miss := 1.5
	# harder to hit you when you're moving fast, and it shoots worse on the move
	var pv: Vector3 = Game.player.velocity if not foe else Vector3.ZERO
	var you_move := clampf(Vector2(pv.x, pv.z).length() / 6.0, 0.0, 1.0)
	var chance := clampf(0.78 - dist * 0.02, 0.22, 0.78) * (0.6 if crip.has("arms") else 1.0) * (1.0 - you_move * 0.35) * (0.8 if moving > 0.5 else 1.0)
	var hit_it := randf() < chance
	var from := global_position + Vector3.UP * 1.4 + Vector3(sin(face_yaw), 0, cos(face_yaw)) * 0.5
	if model and model.has_node("Hover/Muzzle"):
		from = (model.get_node("Hover/Muzzle") as Node3D).global_position
	var to := tp + (Vector3.ZERO if hit_it else Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * miss * 2.0)
	var psi: bool = _psi()
	if psi:
		# (build 52) not a gun: a thin line of pale light from its eyes, and a sound like a wet finger on glass
		Game.main.tracer(from + Vector3.UP * 0.25, to, Color(0.55, 1.0, 0.85))
		Sfx.play_at("o_glass", from, -6.0, randf_range(1.6, 1.9))
	else:
		Game.main.tracer(from, to)
	# build 23: its muzzle flashes and smokes, and a miss kicks up whatever it lands in behind you
	if not psi:
		GunFX.muzzle_at(Game.main, from, to - from, 1.0)
	if not hit_it:
		Fight.passing(from, from + (to - from).normalized() * 60.0)
		var mh: Dictionary = Game.main.shot_ray(from, from + (to - from).normalized() * 60.0, 1, [get_rid(), Game.player.get_rid()])
		if mh:
			GunFX.impact(Game.main, mh.position, mh.normal, GunFX.surface(mh), mh.collider)
			if not Havoc.shot(mh.collider, mh.position, to - from, 0.8):
				Havoc.shot_near(mh.position, to - from, 0.8)
	if hit_it:
		_deal(dmg * randf_range(0.7, 1.1))

func _limp(dir: Vector3) -> bool:
	# the body as it stood the moment they were hit; then the physics has it
	ap.active = false
	var push := 2.2 + randf() * 1.6
	var d := dir
	if d.length() < 0.1 or absf(d.normalized().y) > 0.9:
		# (a blast below them, or no direction: away from you, and up)
		d = (global_position - Game.player.global_position) if Game.player else Vector3.BACK
		d.y = 0.0
		push = 4.5
	var at = _hit_at if Time.get_ticks_msec() - _hit_ms < 250 else null
	return Ragdoll.go(model, d.normalized() + Vector3.UP * 0.15, push, at, Vector3(velocity.x, 0.0, velocity.z) * 0.8)

# where the body is: a limp one may have rolled or been thrown from where they fell
func body_pos() -> Vector3:
	if model == null:
		return global_position
	var sim := model.find_child("Ragdoll", true, false)
	if sim:
		var pv := sim.get_node_or_null("PB_pelvis") as Node3D
		if pv:
			return pv.global_position
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk and dead and ap and not ap.active and sk.find_bone("pelvis") >= 0:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
	return global_position


# (build 66) an animal's attack cry or the sound of its bite: its own (sfx/c_<type>_attack, _bite, from
# tools/sfx/creaturegen.py) or, for one without, the hound's bark only for a dog and a plain hit for anything else
func _cry(what: String, vol: float) -> void:
	var key := "c_%s_%s" % [type, what]
	var p := global_position + Vector3.UP * (0.4 if quad else 1.0)
	if Sfx.stream(key):
		Sfx.play_at(key, p, vol, randf_range(0.92, 1.08) * (_vp if _vp > 0.0 else 1.0))
	elif type in ["hound", "dog", "mongrel", "jackal"]:
		Sfx.play_at("o_bark1" if what == "attack" else "o_bark2", p, vol, randf_range(0.9, 1.1))
	elif what == "attack" and Sfx.stream("c_%s_alert" % type):
		Sfx.play_at("c_%s_alert" % type, p, vol - 2.0, randf_range(1.0, 1.12))
	elif type in ["sentry", "scavdrone"]:
		Sfx.play_at("land_metal1" if what == "bite" else "k_metal_click", p, vol - 2.0, randf_range(0.9, 1.1))
	else:
		Sfx.play_at("x_flesh1" if what == "bite" else "c_snake_hurt2", p, vol - 3.0, randf_range(0.9, 1.1))

# ---------------------------------------------------------------- build 34: a voice of its own
# Each kind of creature has its own cries (tools/sfx/creaturegen.py: the ox bellows, a boar squeals, a hound yelps,
# a scorpion chitters, a ghoul rasps); people grunt and gasp when they're hit, the way you do, each at the pitch of
# their own voice, and a woman higher. what: hurt, die or alert
var _vp := 0.0
func voice(what: String, vol := 0.0, at = null) -> void:
	var p: Vector3 = at if at is Vector3 else global_position + Vector3.UP
	if _vp == 0.0:
		_vp = 0.86 + float(absi(hash(eid + type + str(home))) % 100) / 100.0 * 0.3
		if model and model.has_meta("fem"):
			_vp *= 1.3
	var key := "c_%s_%s" % [type, what]
	if what == "hurt":
		key += str(1 + randi() % 2)
	if Sfx.stream(key):
		Sfx.play_at(key, p, vol, _vp * randf_range(0.95, 1.05))
		return
	if def.get("robot", false) or type in MACHINES:
		Sfx.play_at("c_sentry_" + ("hurt1" if what == "hurt" else what), p, vol, _vp)
		return
	match what:
		"hurt":
			# a grunt like yours, or a cry
			var pool := ["p_hurt1", "p_hurt2", "p_hurt3", "p_hurt4", "p_hurt5", "o_mhurt1", "o_mhurt2"]
			Sfx.play_at(pool[randi() % pool.size()], p, vol, _vp * randf_range(0.94, 1.06))
		"die":
			Sfx.play_at(["o_mdie1", "o_mdie2"][randi() % 2], p, vol, _vp)
		_:
			# (a creature with no cry of its own: a hiss, never the hound's bark)
			Sfx.play_at("o_creature1" if not quad else "c_snake_hurt2", p, vol - 4.0, _vp)
