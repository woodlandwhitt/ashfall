# Third-person view (a setting): your own body in the vault suit, seen over the right shoulder. It walks, jogs,
# crouches, strafes (hips turning toward where you're going, chest on where you're aiming), raises the gun when you
# have one out and fits both hands to the weapon. The camera swings round with your aim and pulls in rather than
# going through a wall. The crosshair still aims from the centre of the screen, so shooting works as in first person.
class_name ThirdPerson
extends Node3D

const OFFSET := Vector3(0.55, 0.32, 2.7)
var p                       # the player
var on := false
var body: Node3D
var ap: AnimationPlayer
var lt: LegTwist
var held: Node3D
var held_id := ""
var cam_d := 2.7
var aim: AimHold            # build 22: the gun stays up and on your aim whatever the legs do (it pointed at the sky)

static func load_on() -> bool:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		return bool(cf.get_value("view", "third", false))
	return false

static func save_on(v: bool) -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("view", "third", v)
	cf.save("user://settings.cfg")

# (build 35) what you're wearing shows on you: each apparel's outfit, its colour, and the plate, pauldrons, bracers
# or gorget that go with it (on the body and the upper arms only: the hands and the forearms where the gun is held
# stay clear, so nothing comes between the grip and the hand)
const ARMOR_LOOK := {
	"": ["Male_Peasant", Color(0.2, 0.33, 0.62), [], false],
	"vault_suit": ["Male_Peasant", Color(0.2, 0.33, 0.62), [], false],
	"leather_jacket": ["Male_Ranger", Color(0.34, 0.23, 0.15), ["Male_Ranger_Body_Belt_1"], false],
	"road_leathers": ["Male_Ranger", Color(0.27, 0.19, 0.13), ["Male_Ranger_Body_Belt_2", "Male_Ranger_Acc_Pauldron"], false],
	"hazmat": ["Male_Peasant", Color(0.72, 0.62, 0.22), ["Male_Noble_Acc_Gorget"], false],
	"scrap_armor": ["Male_Ranger", Color(0.36, 0.33, 0.29), ["Male_Ranger_Body_Belt_1", "Male_Knight_Acc_Pauldron_Spike"], true],
	"raider_armor": ["Male_Ranger", Color(0.4, 0.29, 0.2), ["Male_Ranger_Body_Belt_2", "Male_Knight_Acc_Pauldron_Spike"], true],
	"warden_armor": ["Male_Ranger", Color(0.3, 0.34, 0.27), ["Male_Ranger_Body_Belt_1", "Male_Noble_Acc_Pauldron", "Male_Noble_Acc_Gorget"], true],
	"duster": ["Male_Noble", Color(0.44, 0.35, 0.25), ["Male_Noble_Body_Belt"], false],
	"kevlar": ["Male_Peasant", Color(0.26, 0.28, 0.23), ["Male_Ranger_Body_Belt_1"], true],
	"riot_gear": ["Male_Knight_Cloth", Color(0.16, 0.16, 0.18), ["Male_Noble_Acc_Pauldron", "Male_Noble_Acc_Gorget"], true],
	"lamp_robes": ["Male_Wizard", Color(0.56, 0.46, 0.3), ["Male_Wizard_Body_Belt"], false],
	"prewar_suit": ["Male_Noble", Color(0.19, 0.19, 0.23), [], false],
	"sentinel_plate": ["Male_Knight_Cloth", Color(0.42, 0.44, 0.47), ["Male_Noble_Acc_Pauldron", "Male_Noble_Acc_Gorget", "Male_Ranger_Body_Belt_1"], true],
}
var worn := "-"

func setup(player) -> void:
	p = player
	_dress()

func _dress() -> void:
	worn = Game.armor
	var look: Array = ARMOR_LOOK.get(Game.armor, ARMOR_LOOK[""])
	var was_visible := body != null and body.visible
	if body:
		# what was in its hands goes with it, and is put back on the new body
		held_id = ""
		if held:
			if held.get_parent() is BoneAttachment3D:
				held.get_parent().queue_free()
			else:
				held.queue_free()
			held = null
		aim = null
		body.queue_free()
	body = Humanoid.build(String(look[0]), look[1], Color(0.95, 0.8, 0.68), true, {"acc": look[2], "nohood": true})
	Humanoid.add_hair(body, Humanoid.HAIR_M[1], Color(0.25, 0.18, 0.12))
	if bool(look[3]):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Game.armor)
		Humanoid.armour_vest(body, rng)
	add_child(body)
	body.rotation.y = PI
	ap = body.get_node("AnimationPlayer")
	var sk := body.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk:
		lt = LegTwist.new()
		sk.add_child(lt)
		lt.setup(sk)
	body.visible = was_visible

func set_on(v: bool) -> void:
	on = v
	body.visible = v
	p.gun.visible = not v
	if not v:
		p.cam.position = Vector3(0, p.eye_h, 0)

func _weapon() -> void:
	if held_id == Game.weapon:
		return
	held_id = Game.weapon
	if held:
		if held.has_meta("iks"):
			for ik in held.get_meta("iks"):
				(ik as Node).queue_free()
		if held.get_parent() is BoneAttachment3D:
			held.get_parent().queue_free()
		else:
			held.queue_free()
		held = null
	var it := Game.item(Game.weapon)
	if Game.weapon != "" and String(it.get("kind", "")) != "melee":
		var mdl: Array = p.world_model(Game.weapon)
		if not mdl.is_empty():
			ap.play("Pistol_Aim_Neutral")
			ap.seek(0.0, true)
			var long_gun: bool = not mdl[2].get("pistol", false)
			if aim == null:
				var sk := body.find_child("Skeleton3D", true, false) as Skeleton3D
				if sk:
					sk.force_update_all_bone_transforms()
					aim = AimHold.new()
					sk.add_child(aim)
					aim.capture(sk)
			var hold: Dictionary = Viewmodel.holds().get(String(mdl[2].glb), {})
			if hold.has("r") and hold.has("l") and hold.has("jl") and hold.has("jr") and aim:
				held = _fit_hands(aim.get_skeleton(), mdl, hold, long_gun)
			elif long_gun:
				held = Humanoid.shoulder_gun(body, load(mdl[0]), mdl[1], mdl[2])
			else:
				held = Humanoid.hold_gun(body, load(mdl[0]), mdl[1], mdl[2])
			GunMods.attach(held, mdl[1], Game.weapon)

# Retain the measured palm contacts when scaling the gun down to world size.
# Both wrists, including a pistol's supporting hand, follow the same mount.
func _fit_hands(sk: Skeleton3D, mdl: Array, hold: Dictionary, long_gun: bool) -> Node3D:
	var spine := sk.find_bone("spine_03")
	var chest := sk.get_bone_global_pose(spine)
	var right := sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin
	var left := sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin
	var forward := Basis(Vector3.UP, PI)
	var fit: Basis = mdl[1]
	var scale_ratio := 1.0 / maxf(0.01, float(mdl[2].get("s", 1.0)))
	var wrists: Array[Transform3D] = []
	for side in ["r", "l"]:
		var hand := Viewmodel.xf12(hold[side])
		var palm := Viewmodel.PALM_R if side == "r" else Viewmodel.PALM_L
		hand.origin += (hand * palm) * (scale_ratio - 1.0)
		wrists.append(Transform3D(forward, Vector3.ZERO) * hand)
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "spine_03"
	sk.add_child(attachment)
	var model := load(mdl[0]).instantiate() as Node3D
	attachment.add_child(model)
	GunPaint.apply(model, mdl[2])
	var center := (left + right) * 0.5
	var origin := center + Vector3(0.0, 0.015, 0.47) - wrists[0].origin
	if long_gun:
		var box := Transform3D(fit, Vector3.ZERO) * Humanoid.gun_bounds(model)
		var butt := box.get_center() + Vector3(0.0, box.size.y * 0.1, box.size.z * 0.46)
		origin = right.lerp(center, 0.34) + Vector3(0.0, 0.02, 0.06) - forward * butt
	# Bring long fore-ends within reach before solving either arm.
	for i in 2:
		var side := "r" if i == 0 else "l"
		var upper := right if i == 0 else left
		var elbow := sk.get_bone_global_pose(sk.find_bone("lowerarm_" + side)).origin
		var wrist := sk.get_bone_global_pose(sk.find_bone("hand_" + side)).origin
		var reach := (upper.distance_to(elbow) + elbow.distance_to(wrist)) * 0.97
		var delta := origin + wrists[i].origin - upper
		var depth := sqrt(maxf(0.0, reach * reach - delta.x * delta.x - delta.y * delta.y))
		origin.z -= maxf(0.0, delta.z - depth)
	var mount := chest.affine_inverse() * Transform3D(Basis.IDENTITY, origin)
	model.transform = mount * Transform3D(forward * fit, Vector3.ZERO)
	var modifiers := []
	for i in 2:
		var side := "r" if i == 0 else "l"
		var ik := ArmIK.new()
		sk.add_child(ik)
		ik.setup(sk, side, model)
		ik.anchor_bone = spine
		ik.anchor_offset = mount * wrists[i]
		ik.pin_rotation = true
		ik.use_pole = true
		ik.pole = center + Vector3(-0.5 if i == 0 else 0.5, -0.8, 0.1)
		var curl := FingerCurl.new()
		sk.add_child(curl)
		curl.setup_joints(sk, side, hold["j" + side])
		modifiers.append(ik)
		modifiers.append(curl)
	model.set_meta("iks", modifiers)
	return model

var _ball: SphereShape3D
func update(d: float) -> void:
	if not on:
		return
	if worn != Game.armor:
		_dress()
	_weapon()
	# the camera, over the right shoulder, pitched with your aim, pulled in where a wall would be in the way
	var pivot := Vector3(0, p.eye_h - 0.05, 0)
	var off: Vector3 = Basis(Vector3.RIGHT, p.pitch) * OFFSET
	var from: Vector3 = p.global_transform * pivot
	var to: Vector3 = p.global_transform * (pivot + off)
	# (build 34) a ball the size of the lens swept out from the head, against the walls and against what's drawn (an
	# old roof has no collision of its own: a thin ray went up through it and the view showed the roof's inside as a
	# black band); the camera stays in the room with you
	if _ball == null:
		_ball = SphereShape3D.new()
		_ball.radius = 0.24
	var pq := PhysicsShapeQueryParameters3D.new()
	pq.shape = _ball
	pq.transform = Transform3D(Basis(), from)
	pq.motion = to - from
	pq.collision_mask = 1 | Chunks.VIS_LAYER
	pq.exclude = [p.get_rid()]
	var fr: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(pq)
	var want := OFFSET.length()
	if fr.size() > 0 and fr[0] < 1.0:
		want = maxf(0.3, OFFSET.length() * fr[0] - 0.04)
	cam_d = lerpf(cam_d, want, 1.0 - exp(-(20.0 if want < cam_d else 4.0) * d))
	p.cam.position = pivot + off.normalized() * cam_d
	# the body: what it's doing
	var v: Vector3 = p.velocity
	var hs := Vector2(v.x, v.z).length()
	var armed: bool = held != null
	var a := "Idle"
	# (build 35) sat down: the sitting pose, on the seat (its hips a third of a metre behind its origin, as for
	# anyone sitting: TownLife's seat point allows for it), the gun away, the legs not twisted
	var seated: bool = not p.seat.is_empty()
	body.position.y = (float(p.seat.seat_h) - 0.44) if seated else 0.0
	if seated:
		armed = false
		if held:
			held.visible = false
		if aim:
			aim.target_w = 0.0
		if held and held.has_meta("iks"):
			for ik in held.get_meta("iks"):
				(ik as SkeletonModifier3D).active = false
		if lt:
			lt.target = 0.0
		var sa := "Sitting_Idle" if ap.has_animation("Sitting_Idle") else ("Sitting_Idle_Loop" if ap.has_animation("Sitting_Idle_Loop") else "Idle")
		Humanoid.play(ap, sa, 1.0)
		return
	if p.crouch:
		a = "Crouch_Fwd" if hs > 0.4 else "Crouch_Idle"
	elif not p.is_on_floor():
		a = "Jump"
	elif hs > 4.5:
		a = "Jog_Fwd"
	elif hs > 0.4:
		a = "Walk"
	elif armed and not p.holstered:
		a = "Pistol_Aim_Neutral"
	if held:
		held.visible = not p.holstered
	if aim:
		aim.target_w = 1.0 if armed and not p.holstered else 0.0
		aim.pitch = p.pitch
	if held and held.has_meta("iks"):
		for ik in held.get_meta("iks"):
			(ik as SkeletonModifier3D).active = armed and not p.holstered
	if not ap.has_animation(a):
		a = a + "_Loop" if ap.has_animation(a + "_Loop") else "Idle"
	# body faces where you aim; moving sideways or back turns the hips (or plays the walk backwards)
	var face: float = p.yaw + PI
	var sgn := LegTwist.drive(lt, face, v if hs > 0.4 else Vector3.ZERO)
	Humanoid.play(ap, a, (clampf(hs / 3.2, 0.8, 1.5) if hs > 0.4 else 1.0) * sgn)
