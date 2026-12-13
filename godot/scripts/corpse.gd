# (build 53: "the skeleton within an actual skeleton like one of the npcs decayed. Make them lootable") The long dead,
# as people: one of the valley's own bodies, the same build as anyone walking about, gone to leather and bone over
# two hundred years: the skin dried brown-grey and drawn back, the clothes faded to the colour of dust and dark where
# they rotted, slumped against a wall where they sat down to wait, or lying where they fell. Each one is a container:
# whatever they had on them is still in their pockets ("Search the remains").
class_name Corpse

const SKIN := ["#6a5a46", "#5e5242", "#74644e", "#584a3c"]
const CLOTH := ["#4a4438", "#3c3a34", "#55493a", "#3a3f3a", "#4f4334", "#2f2d29"]

static func make(seed: int, sitting: bool) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var look := {"body": CLOTH[rng.randi() % CLOTH.size()], "skin": SKIN[rng.randi() % SKIN.size()], "fem": rng.randf() < 0.35,
		"coat": CLOTH[rng.randi() % CLOTH.size()] if rng.randf() < 0.5 else null, "hat": null, "bulk": 0.78}
	var m := Humanoid.person(look, seed, "")
	_decay(m, rng)
	m.set_meta("sit", sitting)
	m.scale = Vector3.ONE * 0.97
	m.tree_entered.connect(func(): _pose.call_deferred(m), CONNECT_ONE_SHOT)
	return m

# laid down once it's in the scene (its skeleton is bound as it goes in): the fall played to its end, and held
static func _pose(m: Node3D) -> void:
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return
	var sitting: bool = m.get_meta("sit", false)
	var anim := "Sitting_Idle" if sitting and ap.has_animation("Sitting_Idle") else "Death01"
	if not ap.has_animation(anim):
		return
	ap.play(anim)
	ap.seek(0.4 if sitting else ap.current_animation_length - 0.02, true)
	ap.pause()

# dried out: every colour pulled toward dust and darkened, nothing shiny; the hair mostly gone
static func _decay(m: Node3D, rng: RandomNumberGenerator) -> void:
	var dust := Color(0.42, 0.38, 0.32)
	for g in m.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		var nm := String(mi.name).to_lower()
		if nm.contains("hair") or nm.contains("beard") or nm.contains("eyebrow") or nm.contains("moustache"):
			mi.visible = rng.randf() < 0.3
			continue
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src = mi.get_surface_override_material(s)
			if src == null:
				src = mi.mesh.surface_get_material(s)
			if src is BaseMaterial3D:
				var b := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				var c := b.albedo_color
				var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
				b.albedo_color = Color(l, l, l).lerp(c, 0.35).lerp(dust, 0.35) * 0.82
				b.roughness = 1.0
				b.metallic = 0.0
				b.emission_enabled = false
				mi.set_surface_override_material(s, b)
