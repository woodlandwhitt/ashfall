# (build 52) The Halcyon Institute's laboratory, under the hills north of Holloway: what runs in it. Until the
# generator's brought back, emergency lamps, red, on a battery that's lasted a century by giving almost nothing; after,
# the white tubes, one room at a time. In the chamber at the far end, a brain in a tank of green fluid, lit from below,
# its light going slow and bright and slow again (it's dreaming); a line on one pod's monitor in the ward; and in the
# last room the thirteenth pod, lit from inside when it's ready for you. Local frame: the lobby's middle at the origin.
extends Node3D

const ROOMS := [Vector3(0, 3.4, 0), Vector3(-10, 3.4, 0), Vector3(19, 4.0, 0), Vector3(33, 4.0, 0), Vector3(16, 3.1, 11.5),
	Vector3(29, 3.4, -13), Vector3(47, 6.0, 0), Vector3(47, 3.4, 11.5)]
var red: Array = []
var white: Array = []
var brain: Node3D
var brain_m: StandardMaterial3D
var tank_l: OmniLight3D
var beat: MeshInstance3D
var beat_m: StandardMaterial3D
var pod_l: OmniLight3D
var tt := 0.0
var powered := false

func _ready() -> void:
	# (build 54) the stair door up to the surface, at the top of the lobby stair: it cracks open when you go
	var sd := PassDoor.make(1.5, 2.15, "green")
	sd.position = Vector3(-3.6, 1.75, -4.78)
	add_child(sd)
	for r in ROOMS:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.12, 0.08)
		l.light_energy = 0.9
		l.omni_range = 9.0
		l.position = r
		add_child(l)
		red.append(l)
		var w := OmniLight3D.new()
		w.light_color = Color(0.86, 0.94, 1.0)
		w.light_energy = 0.0
		w.omni_range = 13.0
		w.position = r
		add_child(w)
		white.append(w)
	# the tank: glass round green fluid, and in it the brain, wired at the stem
	var tank := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.6
	cm.height = 5.5
	tank.mesh = cm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.35, 0.95, 0.7, 0.28)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.emission_enabled = true
	tm.emission = Color(0.1, 0.5, 0.35)
	tm.roughness = 0.05
	tank.material_override = tm
	tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tank)
	tank.position = Vector3(47, 3.45, 0)
	# (build 54) her brain: a real cortex surface (props/brain.glb, from github.com/lorifranke/shader, MIT; the right
	# hemisphere scanned, the left its mirror), every fold of it, hung in the fluid by its stem and the wires
	brain = Node3D.new()
	var bscene := load("res://props/brain.glb") as PackedScene
	var bm := bscene.instantiate() as Node3D
	brain.add_child(bm)
	bm.scale = Vector3.ONE * 1.7
	bm.position = Vector3(0, -0.61, 0)
	brain_m = StandardMaterial3D.new()
	brain_m.albedo_color = Color(0.8, 0.56, 0.54)
	brain_m.roughness = 0.5
	brain_m.rim_enabled = true
	brain_m.rim = 0.25
	brain_m.rim_tint = 0.6
	brain_m.emission_enabled = true
	brain_m.emission = Color(0.9, 0.5, 0.55)
	brain_m.emission_energy_multiplier = 0.3
	for g in bm.find_children("*", "MeshInstance3D", true, false):
		(g as MeshInstance3D).material_override = brain_m
	add_child(brain)
	brain.position = Vector3(47, 3.4, 0)
	brain.rotation.y = 0.6
	# the stem, and the bundle of cable it hangs from, down to the tank's floor
	var stem := MeshInstance3D.new()
	var scm := CylinderMesh.new()
	scm.top_radius = 0.12
	scm.bottom_radius = 0.08
	scm.height = 0.7
	stem.mesh = scm
	stem.material_override = brain_m
	brain.add_child(stem)
	stem.position = Vector3(0, -0.72, 0.18)
	stem.rotation.x = 0.35
	for i in 6:
		var wire := MeshInstance3D.new()
		var wc := CylinderMesh.new()
		wc.top_radius = 0.015
		wc.bottom_radius = 0.015
		wc.height = 2.6
		wire.mesh = wc
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.7, 0.6, 0.3)
		wire.material_override = wm
		add_child(wire)
		var a := i * TAU / 6.0
		wire.position = Vector3(47 + cos(a) * 0.12, 5.25, sin(a) * 0.12)
		wire.rotation = Vector3(cos(a) * 0.08, 0, sin(a) * 0.08)
	tank_l = OmniLight3D.new()
	tank_l.light_color = Color(0.4, 1.0, 0.75)
	tank_l.omni_range = 11.0
	add_child(tank_l)
	tank_l.position = Vector3(47, 1.2, 0)
	# Arden's monitor: his heart, still going
	beat = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.56, 0.36)
	beat.mesh = q
	beat_m = StandardMaterial3D.new()
	beat_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beat_m.albedo_color = Color(0.2, 1.0, 0.5)
	beat.material_override = beat_m
	add_child(beat)
	beat.position = Vector3(18.5, 2.0, 5.0 - 1.31)
	beat.rotation.y = PI
	# the thirteenth pod
	pod_l = OmniLight3D.new()
	pod_l.light_color = Color(0.7, 0.85, 1.0)
	pod_l.omni_range = 4.0
	pod_l.light_energy = 0.0
	add_child(pod_l)
	pod_l.position = Vector3(47, 1.5, 12.5)

func _process(d: float) -> void:
	tt += d
	var on := bool(Game.flags.get("hl_power", false))
	if on != powered:
		powered = on
		for l in red:
			(l as OmniLight3D).light_energy = 0.0 if on else 0.9
	# the tubes come on room by room, flickering, then hold
	for i in white.size():
		var target := 0.0
		if on:
			var since := tt - float(i) * 0.35
			target = 1.4 if since > 1.2 or fmod(since * 7.0, 1.0) > 0.5 else 0.0
		(white[i] as OmniLight3D).light_energy = target if not Game.flags.get("hl_flick", false) else target * (0.6 + 0.4 * absf(sin(tt * 23.0)))
	for i in red.size():
		if not on:
			(red[i] as OmniLight3D).light_energy = 0.55 + 0.35 * absf(sin(tt * 1.6 + i))
	# the brain: dreaming, unless she's been let go
	var gone := String(Game.flags.get("hl_end", "")) == "rest"
	var dreaming := 0.5 + 0.5 * sin(tt * (1.8 if Game.flags.get("dream_stuck", false) and not Game.flags.get("dream_escaped", false) else 0.7))
	brain_m.emission_energy_multiplier = 0.0 if gone else 0.06 + dreaming * 0.45
	tank_l.light_energy = 0.25 if gone else 0.6 + dreaming * 1.2
	brain.position.y = 3.4 + 0.04 * sin(tt * 0.5)
	# a heartbeat, every one point one seconds, as long as Arden's still under
	var awake := bool(Game.flags.get("arden_awake", false))
	var ph := fmod(tt, 1.1)
	beat_m.albedo_color = Color(0.1, 0.25, 0.15) if awake else (Color(0.5, 1.0, 0.7) if ph < 0.12 else Color(0.1, 0.6, 0.3))
	pod_l.light_energy = 1.2 + 0.4 * sin(tt * 2.0) if on and Game.flags.get("hl_ready", false) else 0.0
