# (build 49: "somehow get its mouth and eyes moving ... more effects") The Hollowmouth, alive. Frontier builds the
# oak and the still parts of its face; this node, a child of that site, adds and moves the rest:
#  - the eyes: an ember deep in each socket that follows you about the clearing, glows and dims as it breathes,
#    flares when it speaks, and a lid of bark over each that narrows as you come close and blinks, slowly, now and then
#  - the jaw: the lower lip and its splinter teeth drop open as it speaks, driven by the voice itself (the same
#    analyser the people's lips use), and between words it breathes, the mouth working a little; a red glow down its
#    throat brightens as it opens
#  - while it talks to you, your view is drawn round to its face
#  - the clearing: ash motes drifting up through the air, dead leaves falling from the crown, sap dripping from the
#    corners of the mouth, a low mist turning slowly over the roots, candles left at its foot guttering, crows on its
#    limbs whose heads turn to watch you; and now and then, when you're near, a groan from deep in the wood
#  - what's happened here: the noose gone once you cut it, the grave open once you dig it; at the end, if it was
#    named and freed, the embers out and the mouth shut; if it was fed, the eyes burning brighter; if it was burnt,
#    a black, smoking husk with its mouth wide open in the scream it died with
class_name Hollowmouth
extends Node3D

var b := Basis.IDENTITY
const FZ := 1.52
var face: Node3D
var jaw: Node3D
var mouth_in: MeshInstance3D
var embers: Array[MeshInstance3D] = []
var lids: Array[MeshInstance3D] = []
var ember_mat: StandardMaterial3D
var throat_mat: ShaderMaterial
var flame_mat: StandardMaterial3D
var eye_light: OmniLight3D
var throat_light: OmniLight3D
var candle_light: OmniLight3D
var crow_heads: Array[Node3D] = []
var mist: Array[MeshInstance3D] = []
var motes: CPUParticles3D
var leaves: CPUParticles3D
var sap: CPUParticles3D
var smoke: CPUParticles3D
var t := 0.0
var open := 0.15
var blink_t := 3.0
var blink := 0.0
var groan_t := 20.0
var state_t := 0.0
var look := Vector2.ZERO
var gape := 0.0
var ending := ""
var talking := false
# (build 51: "the talking tree's mouth doesn't move. Let's make the tree more animated, eerie") on a phone with no
# voice files, or where the voice bus gives the analyser nothing, the jaw had nothing to follow and never moved: now,
# whenever the voice isn't heard, it shapes the words itself, syllable by syllable, for as long as the line would
# take to say; the trunk breathes; forty-one more eyes open in the bark all round it as you come near, wide when it
# speaks, the hanged, looking at you; and the roots whisper
var real_t := 9.0          # since the analyser last heard the voice
var say_left := 0.0        # how long the line it's saying still has to run, when it's shaping the words itself
var syl_t := 0.0
var syl := 0.0
var last_node := ""
var bark_eyes: Array = []  # [lid MeshInstance3D, ember MeshInstance3D, phase]
var bark_ember: StandardMaterial3D
var wake := 0.0            # how far the bark eyes are open
var whisper: AudioStreamPlayer3D

func setup(d: Dictionary) -> void:
	b = Basis(Vector3.UP, float(d.get("yaw", 0.0)))

func _ready() -> void:
	face = Node3D.new()
	face.name = "Face"
	face.basis = b
	add_child(face)
	var bark: Material = Frontier._mat("hbark")
	var bone: Material = Frontier._mat("log")
	# ---- the eyes
	ember_mat = StandardMaterial3D.new()
	ember_mat.albedo_color = Color(0.5, 0.04, 0.01)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.16, 0.04)
	ember_mat.emission_energy_multiplier = 6.0
	for sx in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.065
		sm.height = 0.1
		sm.radial_segments = 10
		sm.rings = 5
		e.mesh = sm
		e.material_override = ember_mat
		e.position = Vector3(sx * 0.43, 3.2, FZ + 0.05)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.add_child(e)
		embers.append(e)
		var lid := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.5, 0.16, 0.2)
		lid.mesh = lb
		lid.material_override = bark
		lid.position = Vector3(sx * 0.45, 3.36, FZ + 0.08)
		lid.rotation.z = sx * 0.26
		face.add_child(lid)
		lids.append(lid)
	eye_light = OmniLight3D.new()
	eye_light.light_color = Color(1.0, 0.2, 0.05)
	eye_light.omni_range = 2.4
	eye_light.position = Vector3(0, 3.2, FZ + 0.6)
	face.add_child(eye_light)
	# ---- the jaw, hinged at the mouth's corners
	jaw = Node3D.new()
	jaw.position = Vector3(0, 2.0, FZ - 0.15)
	face.add_child(jaw)
	var lip := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.13
	lc.bottom_radius = 0.13
	lc.height = 1.2
	lc.radial_segments = 9
	lip.mesh = lc
	lip.material_override = bark
	lip.rotation.z = PI * 0.5
	lip.position = Vector3(0, -0.85, 0.27)
	jaw.add_child(lip)
	var chin := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(1.0, 0.5, 0.3)
	chin.mesh = cb
	chin.material_override = bark
	chin.position = Vector3(0, -1.1, 0.12)
	jaw.add_child(chin)
	for k in 6:
		var tooth := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.004
		tc.bottom_radius = 0.028
		tc.height = 0.14 + fmod(k * 0.37, 0.2)
		tc.radial_segments = 5
		tooth.mesh = tc
		tooth.material_override = bone
		tooth.position = Vector3(-0.27 + k * 0.1 + sin(k * 3.1) * 0.025, -0.72 + tc.height * 0.4, 0.2 - fmod(k * 0.07, 0.06))
		tooth.rotation.z = sin(k * 1.7) * 0.35
		jaw.add_child(tooth)
	# the dark of the mouth, opening as the jaw drops, and the red glow down the throat
	mouth_in = MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.82, 1.0, 0.25)
	mouth_in.mesh = mb
	# black at the lips, a dull red far down in the middle: a throat, not a lit panel
	var tsh := Shader.new()
	tsh.code = THROAT_SH
	throat_mat = ShaderMaterial.new()
	throat_mat.shader = tsh
	mouth_in.material_override = throat_mat
	mouth_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(mouth_in)
	throat_light = OmniLight3D.new()
	throat_light.light_color = Color(1.0, 0.22, 0.08)
	throat_light.omni_range = 2.6
	throat_light.position = Vector3(0, 1.5, FZ + 0.55)
	face.add_child(throat_light)
	_candles()
	_crows()
	_particles()
	_mist()
	_bark_eyes()
	_whisper()
	_states(true)

# (build 51) forty-one eyes in the bark up and down the trunk and its limbs, each a crack that opens on an ember
func _bark_eyes() -> void:
	bark_ember = StandardMaterial3D.new()
	bark_ember.albedo_color = Color(0.4, 0.03, 0.01)
	bark_ember.emission_enabled = true
	bark_ember.emission = Color(1.0, 0.2, 0.05)
	bark_ember.emission_energy_multiplier = 0.0
	var bark: Material = Frontier._mat("hbark")
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 41:
		# round the trunk, at heights from the roots to where the limbs begin; never across the face itself
		var a := rng.randf_range(-PI, PI)
		if absf(a) < 0.75:
			a += 1.5 * signf(a + 0.001)
		var y := rng.randf_range(0.6, 5.4)
		var r := 1.62 - y * 0.06
		var node := Node3D.new()
		node.position = Vector3(sin(a) * r, y, cos(a) * r)
		node.rotation.y = a
		face.add_child(node)
		var s := rng.randf_range(0.55, 1.0)
		var em := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.03 * s
		sm.height = 0.05 * s
		sm.radial_segments = 8
		sm.rings = 4
		em.mesh = sm
		em.material_override = bark_ember
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(em)
		var lid := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.16 * s, 0.07 * s, 0.06)
		lid.mesh = lb
		lid.material_override = bark
		lid.position = Vector3(0, 0, 0.02)
		lid.rotation.z = rng.randf_range(-0.3, 0.3)
		lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(lid)
		bark_eyes.append([lid, em, rng.randf() * TAU, s])

# (build 51) a bed of whispering from the roots, louder the nearer you come, and loudest while it talks
func _whisper() -> void:
	var st: AudioStream = load("res://sfx/o_whisper.ogg") if ResourceLoader.exists("res://sfx/o_whisper.ogg") else null
	if st == null:
		return
	var s2 := st.duplicate()
	if s2 is AudioStreamOggVorbis:
		(s2 as AudioStreamOggVorbis).loop = true
	whisper = AudioStreamPlayer3D.new()
	whisper.stream = s2
	whisper.unit_size = 4.0
	whisper.max_distance = 30.0
	whisper.volume_db = -14.0
	whisper.position = Vector3(0, 1.0, 0)
	add_child(whisper)

func _candles() -> void:
	# the candles Greenreach leaves at its foot, on the face side, in the roots: stubs of tallow, guttering
	flame_mat = StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.75, 0.35)
	flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.85, 0.8, 0.68)
	for k in 9:
		var a := PI * 0.5 - 0.9 + k * 0.22
		var r := 2.25 + fmod(k * 0.37, 0.6)
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.045
		cm.height = 0.08 + fmod(k * 0.11, 0.16)
		cm.radial_segments = 7
		c.mesh = cm
		c.material_override = wax
		c.position = b * Vector3(cos(a) * r, cm.height * 0.5, sin(a) * r)
		add_child(c)
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.05, 0.09)
		f.mesh = q
		f.material_override = flame_mat
		f.position = c.position + Vector3(0, cm.height * 0.5 + 0.05, 0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
	candle_light = OmniLight3D.new()
	candle_light.light_color = Color(1.0, 0.7, 0.4)
	candle_light.omni_range = 3.2
	candle_light.position = b * Vector3(0, 0.5, 2.6)
	add_child(candle_light)

func _crows() -> void:
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.04, 0.04, 0.05)
	black.roughness = 0.5
	var beak := StandardMaterial3D.new()
	beak.albedo_color = Color(0.12, 0.11, 0.1)
	for at in [Vector3(-3.8, 8.75, -1.45), Vector3(5.2, 5.12, 0.02), Vector3(-4.6, 5.38, 3.1), Vector3(2.9, 9.7, 2.75)]:
		var cr := Node3D.new()
		cr.position = b * at
		cr.rotation.y = randf() * TAU
		add_child(cr)
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		sm.radial_segments = 8
		sm.rings = 4
		body.mesh = sm
		body.scale = Vector3(0.8, 0.9, 1.5)
		body.position = Vector3(0, 0.12, 0)
		body.material_override = black
		cr.add_child(body)
		var tail := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.1, 0.02, 0.2)
		tail.mesh = tb
		tail.position = Vector3(0, 0.1, -0.24)
		tail.rotation.x = 0.4
		tail.material_override = black
		cr.add_child(tail)
		var head := Node3D.new()
		head.position = Vector3(0, 0.24, 0.12)
		cr.add_child(head)
		var hm := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.07
		hs.height = 0.13
		hs.radial_segments = 8
		hs.rings = 4
		hm.mesh = hs
		hm.material_override = black
		head.add_child(hm)
		var bk := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.0
		bc.bottom_radius = 0.025
		bc.height = 0.1
		bc.radial_segments = 5
		bk.mesh = bc
		bk.rotation.x = PI * 0.5
		bk.position = Vector3(0, -0.01, 0.1)
		bk.material_override = beak
		head.add_child(bk)
		crow_heads.append(head)

func _quad_mat(c: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

func _particles() -> void:
	# ash and spores hanging in the air of the clearing, drifting up
	motes = CPUParticles3D.new()
	motes.amount = 60
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(9, 1.8, 9)
	motes.position = Vector3(0, 2.0, 0)
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 60.0
	motes.gravity = Vector3(0.05, 0.03, 0.0)
	motes.initial_velocity_min = 0.03
	motes.initial_velocity_max = 0.12
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.2
	var mq := QuadMesh.new()
	mq.size = Vector2(0.04, 0.04)
	motes.mesh = mq
	motes.material_override = _quad_mat(Color(0.85, 0.85, 0.78, 0.55))
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	motes.color_ramp = ramp
	add_child(motes)
	# dead leaves coming down out of the crown, turning over as they fall
	leaves = CPUParticles3D.new()
	leaves.amount = 12
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(4, 1, 4)
	leaves.position = Vector3(0, 8.5, 0)
	leaves.gravity = Vector3(0.25, -0.5, 0.1)
	leaves.initial_velocity_min = 0.0
	leaves.initial_velocity_max = 0.3
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.damping_min = 0.2
	leaves.damping_max = 0.5
	var lq := QuadMesh.new()
	lq.size = Vector2(0.09, 0.06)
	leaves.mesh = lq
	leaves.material_override = _quad_mat(Color(0.24, 0.16, 0.08, 1.0))
	add_child(leaves)
	# sap from the corners of the mouth, dark, dripping
	sap = CPUParticles3D.new()
	sap.amount = 8
	sap.lifetime = 1.3
	sap.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sap.emission_points = PackedVector3Array([b * Vector3(-0.52, 1.75, FZ + 0.2), b * Vector3(0.5, 1.7, FZ + 0.2), b * Vector3(0.1, 1.1, FZ + 0.3)])
	sap.gravity = Vector3(0, -6.0, 0)
	sap.initial_velocity_min = 0.0
	sap.initial_velocity_max = 0.05
	sap.scale_amount_min = 0.6
	sap.scale_amount_max = 1.0
	var sq := QuadMesh.new()
	sq.size = Vector2(0.025, 0.06)
	sap.mesh = sq
	sap.material_override = _quad_mat(Color(0.25, 0.03, 0.02, 0.9))
	add_child(sap)
	# the smoke off it once it's burnt
	smoke = CPUParticles3D.new()
	smoke.amount = 24
	smoke.lifetime = 6.0
	smoke.emitting = false
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 1.4
	smoke.position = Vector3(0, 4.0, 0)
	smoke.gravity = Vector3(0.2, 0.6, 0)
	smoke.initial_velocity_min = 0.2
	smoke.initial_velocity_max = 0.5
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.5
	var kq := QuadMesh.new()
	kq.size = Vector2(1.2, 1.2)
	smoke.mesh = kq
	smoke.material_override = _quad_mat(Color(0.12, 0.11, 0.1, 0.35))
	smoke.color_ramp = ramp
	add_child(smoke)

const THROAT_SH := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float glow = 0.2;
void fragment() {
	vec2 c = UV - vec2(0.5, 0.62);
	float r = length(c * vec2(1.6, 1.0));
	float deep = smoothstep(0.55, 0.0, r);
	float flick = 0.85 + 0.15 * sin(TIME * 7.0 + UV.y * 9.0);
	ALBEDO = mix(vec3(0.0), vec3(0.42, 0.04, 0.02) * flick, deep * deep * glow);
}
"""

const MIST_SH := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.62, 0.68, 0.64, 0.3);
uniform float seed = 0.0;
#include "res://scripts/noise.gdshaderinc"
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float n = gfbm(UV * 3.0 + vec2(TIME * 0.03 + seed, TIME * 0.02), 3);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(1.0, 0.2, r) * smoothstep(0.3, 0.75, n);
}
"""

func _mist() -> void:
	var sh := Shader.new()
	sh.code = MIST_SH
	for k in 6:
		var m := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(8, 8)
		m.mesh = q
		var mm := ShaderMaterial.new()
		mm.shader = sh
		mm.set_shader_parameter("seed", k * 3.7)
		m.material_override = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := k * TAU / 6.0
		m.position = Vector3(cos(a) * 3.5, 0.25 + k * 0.07, sin(a) * 3.5)
		add_child(m)
		mist.append(m)

# the flags read into what you see here; snap: no fading, straight to it (on being built)
func _states(snap := false) -> void:
	var F: Dictionary = Game.flags
	ending = String(F.get("hm_end", "")) if F.get("hm_end", "") is String else ""
	var rope := get_parent().get_node_or_null("Rope") as Node3D
	if rope:
		rope.visible = not (F.get("hm_rope_cut", false) or Game.has("hm_rope") or ending != "")
	var g := get_parent().get_node_or_null("Grave") as Node3D
	var go := get_parent().get_node_or_null("GraveOpen") as Node3D
	var dug: bool = F.get("hm_dug", false) or Game.has("hm_locket") or ending != ""
	if g:
		g.visible = not dug
	if go:
		go.visible = dug
	var bt := get_parent().get_node_or_null("Burnt") as Node3D
	if bt:
		bt.visible = ending == "burn"
	smoke.emitting = ending == "burn"
	sap.emitting = ending == "" or ending == "fed"
	candle_light.visible = ending != "burn"
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override == flame_mat:
			c.visible = ending != "burn"

func _process(d: float) -> void:
	t += d
	var pl: Node3D = Game.player
	if pl == null:
		return
	var dist := pl.global_position.distance_to(global_position)
	if dist > 90.0:
		return
	state_t -= d
	if state_t <= 0.0:
		state_t = 0.5
		_states()
	var main = Game.main
	talking = main != null and main.in_dialog() and main.dialog_id == "hollowmouth"
	var dead := ending == "free" or ending == "burn"
	# ---- the jaw: the voice drives it while it speaks; otherwise it breathes, and gapes when it groans
	var want := 0.12 + 0.05 * sin(t * 0.45) + 0.03 * sin(t * 1.3)
	if talking:
		var lv := Face.levels()
		real_t = 0.0 if lv.x > 0.06 else real_t + d
		# a new line: how long it would take to say, slowly, the way it speaks (narration in [brackets] is not said)
		if String(main.dialog_node) != last_node:
			last_node = String(main.dialog_node)
			var say := String(Game.dlg_say("hollowmouth", last_node))
			say_left = 0.0 if say.begins_with("[") else clampf(say.length() / 11.0, 1.2, 14.0)
		say_left = maxf(0.0, say_left - d)
		var heard: float = lv.x
		if real_t > 0.5 and say_left > 0.0:
			# it shapes the words itself: syllables, the jaw dropping and closing on each, a pause at every few
			syl_t -= d
			if syl_t <= 0.0:
				syl_t = randf_range(0.16, 0.34)
				syl = 0.0 if randf() < 0.18 else randf_range(0.35, 0.95)
			heard = syl * (0.75 + 0.25 * sin(t * 23.0))
		want = 0.12 + heard * 0.95
	else:
		last_node = ""
	gape = maxf(0.0, gape - d * 0.4)
	want = maxf(want, gape)
	if ending == "free":
		want = 0.02
	elif ending == "burn":
		want = 0.95
	open = lerpf(open, want, 1.0 - exp(-d * (14.0 if talking else 3.0)))
	jaw.position = Vector3(0, 2.0 - open * 0.34, FZ - 0.15 + open * 0.06)
	jaw.rotation.x = open * 0.22
	# ---- the trunk breathes (the face's moving parts swell and settle with it, slowly)
	face.basis = b
	var br := 1.0 + (0.0 if dead else 0.008 * sin(t * 0.7) + open * 0.006)
	face.scale = Vector3(br, 1.0 + (br - 1.0) * 0.4, br)
	# ---- the bark's eyes: open as you come near, wide while it speaks, every one on you
	var wake_to := 0.0
	if not dead:
		wake_to = clampf((14.0 - dist) / 10.0, 0.0, 0.6) + (0.4 if talking else 0.0)
		if ending == "fed":
			wake_to = clampf(wake_to + 0.3, 0.0, 1.0)
	wake = lerpf(wake, wake_to, 1.0 - exp(-d * 0.9))
	bark_ember.emission_energy_multiplier = wake * (3.5 + 1.5 * sin(t * 2.3))
	for be in bark_eyes:
		var ph: float = be[2]
		# each opens in its own time, and now and then, one at a time, blinks
		var o := clampf(wake * 1.6 - fmod(ph, 1.0) * 0.6, 0.0, 1.0) * (0.0 if fmod(t * 0.37 + ph * 7.0, 9.0) < 0.12 else 1.0)
		var lid: MeshInstance3D = be[0]
		lid.position.y = o * 0.05 * float(be[3])
		var em: MeshInstance3D = be[1]
		em.visible = o > 0.05
	if whisper:
		var wv := -40.0 if dead or dist > 32.0 else lerpf(-26.0, -9.0, clampf((32.0 - dist) / 28.0, 0.0, 1.0)) + (5.0 if talking else 0.0)
		whisper.volume_db = lerpf(whisper.volume_db, wv, 1.0 - exp(-d * 1.5))
		if wv > -39.0 and not whisper.playing:
			whisper.play(randf() * 5.0)
		elif wv <= -39.0 and whisper.playing and whisper.volume_db < -36.0:
			whisper.stop()
	var bot := 1.28 - open * 0.34
	mouth_in.scale = Vector3(1.0, 2.2 - bot, 1.0)
	mouth_in.position = Vector3(0, (2.2 + bot) * 0.5, FZ - 0.08)
	throat_mat.set_shader_parameter("glow", 0.0 if dead else 0.1 + open * 0.9)
	throat_light.light_energy = 0.0 if dead else 0.12 + open * 1.1 + 0.1 * sin(t * 9.0) * open
	# ---- the eyes: follow you, breathe, flare when it speaks
	var lp := face.to_local(pl.global_position + Vector3.UP * 1.5)
	var dir := (lp - Vector3(0, 3.2, FZ)).normalized()
	look = look.lerp(Vector2(clampf(dir.x * 0.09, -0.06, 0.06), clampf(dir.y * 0.05, -0.035, 0.035)), 1.0 - exp(-d * 2.5))
	for i in 2:
		embers[i].position = Vector3((-1.0 if i == 0 else 1.0) * 0.43 + look.x, 3.2 + look.y, FZ + 0.05)
	var glow := 4.5 + 1.8 * sin(t * 0.9) + 0.6 * sin(t * 4.7)
	if talking:
		glow += Face.levels().x * 9.0
	if ending == "fed":
		glow *= 1.6
	if dead:
		glow = 0.0
	ember_mat.emission_energy_multiplier = glow
	ember_mat.albedo_color = Color(0.05, 0.03, 0.02) if dead else Color(0.5, 0.04, 0.01)
	eye_light.light_energy = glow * 0.09
	# the lids: narrow as you come close, blink now and then (slowly: it is very old)
	blink_t -= d
	if blink_t <= 0.0 and not dead:
		blink = 1.0
		blink_t = randf_range(4.0, 10.0)
	blink = maxf(0.0, blink - d * 2.2)
	var shut := clampf(1.0 - (dist - 2.5) / 6.0, 0.0, 0.55)
	var bl := sin(blink * PI)
	var lid_y := 3.36 - (shut * 0.08 + bl * 0.16)
	if dead:
		lid_y = 3.2
	for i in 2:
		lids[i].position.y = lerpf(lids[i].position.y, lid_y, 1.0 - exp(-d * 12.0))
	# ---- the candles gutter; the mist turns; the crows watch you
	var fl := 0.75 + 0.2 * sin(t * 13.0) + 0.12 * sin(t * 29.0 + 1.3)
	flame_mat.albedo_color = Color(1.0, 0.75, 0.35, clampf(fl, 0.5, 1.0))
	candle_light.light_energy = 0.55 * fl
	for i in mist.size():
		var a := i * TAU / mist.size() + t * 0.025
		mist[i].position.x = cos(a) * 3.5
		mist[i].position.z = sin(a) * 3.5
		mist[i].visible = ending != "free"
	for h in crow_heads:
		var tl := (h.get_parent() as Node3D).to_local(pl.global_position)
		h.rotation.y = lerp_angle(h.rotation.y, atan2(tl.x, tl.z) * 0.8, 1.0 - exp(-d * 3.0))
	# ---- while it talks, your eyes are drawn to its face
	if talking and pl.get("yaw") != null:
		var fc := face.to_global(Vector3(0, 2.6, FZ))
		var to := fc - (pl.global_position + Vector3.UP * 1.6)
		var wy := atan2(-to.x, -to.z)
		pl.yaw = lerp_angle(float(pl.yaw), wy, 1.0 - exp(-d * 2.5))
		var wp := atan2(to.y, Vector2(to.x, to.z).length())
		pl.pitch = lerpf(float(pl.pitch), wp, 1.0 - exp(-d * 2.5))
	# ---- now and then, when you're near and it isn't talking, a groan from deep in the wood
	if not talking and not dead and dist < 30.0:
		groan_t -= d
		if groan_t <= 0.0:
			groan_t = randf_range(22.0, 45.0)
			gape = 0.7
			Sfx.play_at("o_creature%d" % (1 + randi() % 2), face.to_global(Vector3(0, 1.8, FZ)), -6.0, randf_range(0.28, 0.36))
