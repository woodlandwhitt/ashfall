# (build 50: the Spire's other floors) The seventh floor, alive: before the breaker's thrown it's dark but for the
# daylight at the windows, a red emergency lamp pulsing over the lift and the nest's green glow; throw it and the
# ceiling tubes stutter on one by one (two never settle), the terminals' screens wake green, and a hum comes up out of
# the walls. The company's sign over reception, the nameplates and a poster are lettered here.
class_name Seventh
extends Node3D

const H := 3.2
var tubes: Array[MeshInstance3D] = []
var tube_on: Array[float] = []
var tube_mat: StandardMaterial3D
var tube_dim: StandardMaterial3D
var screen_mat: StandardMaterial3D
var egg_mat: StandardMaterial3D
var lights: Array[OmniLight3D] = []
var red: OmniLight3D
var nest: OmniLight3D
var hum: AudioStreamPlayer3D
var powered := false
var t := 0.0
var since := 0.0
var check_t := 0.0

func _ready() -> void:
	tube_mat = StandardMaterial3D.new()
	tube_mat.albedo_color = Color(0.9, 0.95, 1.0)
	tube_mat.emission_enabled = true
	tube_mat.emission = Color(0.85, 0.95, 1.0)
	tube_mat.emission_energy_multiplier = 2.5
	tube_dim = StandardMaterial3D.new()
	tube_dim.albedo_color = Color(0.45, 0.47, 0.5)
	for i in 4:
		for j in 3:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(1.4, 0.05, 0.16)
			m.mesh = b
			m.position = Vector3(-8.4 + i * 5.2, H - 0.1, -6.0 + j * 5.6)
			m.material_override = tube_dim
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			tubes.append(m)
			tube_on.append(0.0)
	# four lights for the dozen tubes (the floor's one room; four is plenty and cheap)
	for p in [Vector3(-6.0, H - 0.4, -4.0), Vector3(-6.0, H - 0.4, 4.0), Vector3(5.0, H - 0.4, -5.5), Vector3(4.0, H - 0.4, 4.5)]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.85, 0.93, 1.0)
		l.omni_range = 10.0
		l.light_energy = 0.0
		l.position = p
		add_child(l)
		lights.append(l)
	red = OmniLight3D.new()
	red.light_color = Color(1.0, 0.1, 0.05)
	red.omni_range = 6.0
	red.position = Vector3(8.0, H - 0.3, 6.4)
	add_child(red)
	var rb := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(0.25, 0.12, 0.12)
	rb.mesh = rbm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.6, 0.05, 0.02)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.1, 0.05)
	rm.emission_energy_multiplier = 3.0
	rb.material_override = rm
	rb.position = Vector3(9.2, H - 0.25, 6.4)
	add_child(rb)
	# the nest's glow, and the egg sacs' light inside them
	nest = OmniLight3D.new()
	nest.light_color = Color(0.55, 1.0, 0.3)
	nest.omni_range = 6.5
	nest.position = Vector3(-9.0, 0.8, -7.6)
	add_child(nest)
	egg_mat = StandardMaterial3D.new()
	egg_mat.albedo_color = Color(0.3, 0.45, 0.15, 0.85)
	egg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	egg_mat.emission_enabled = true
	egg_mat.emission = Color(0.5, 1.0, 0.3)
	for k in 8:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.42
		sm.radial_segments = 8
		sm.rings = 5
		e.mesh = sm
		e.material_override = egg_mat
		e.position = Vector3(-10.2 + fmod(k * 1.37, 2.6), 0.22, -8.5 + fmod(k * 0.91, 2.2))
		add_child(e)
	# the terminals' screens (one in each cubicle), dark until the power's back
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.02, 0.03, 0.02)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.3, 1.0, 0.45)
	screen_mat.emission_energy_multiplier = 0.0
	for r in 2:
		for c in 4:
			var s := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.34, 0.26)
			s.mesh = q
			s.material_override = screen_mat
			s.position = Vector3(-9.6 + c * 2.6 + 0.1, 0.98, 1.6 + r * 3.4 - 0.735)
			s.rotation.y = 0.1 * c
			add_child(s)
	# lettering: the company's sign, the reception's plate, a poster, the vault's stencil, the stair doors' notice
	_label("MERIDIAN ATOMICS", Vector3(1.4, 2.15, 9.5), PI, 0.0042, Color(0.85, 0.72, 0.4))
	_label("VALLEY OPERATIONS  ·  FLOOR SEVEN", Vector3(1.4, 1.75, 9.5), PI, 0.0022, Color(0.75, 0.7, 0.6))
	_label("RECEPTION\nPLEASE SIGN IN", Vector3(4.2, 0.75, 2.99), 0.0, 0.0016, Color(0.8, 0.7, 0.45))
	_label("WE POWER TOMORROW", Vector3(-11.45, 1.9, -1.0), PI * 0.5, 0.0024, Color(0.9, 0.82, 0.55))
	_label("RECORDS\nAUTHORISED STAFF ONLY", Vector3(5.6, 2.2, -3.44), 0.0, 0.0022, Color(0.85, 0.2, 0.15))
	_label("STAIRS SEALED BY ORDER\nOF HER GRACE\nDO NOT OPEN", Vector3(-11.45, 1.5, 7.5), PI * 0.5, 0.002, Color(0.9, 0.85, 0.75))
	hum = AudioStreamPlayer3D.new()
	var hs: AudioStream = Sfx.stream("o_hum")
	if hs is AudioStreamOggVorbis:
		var c := (hs as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		c.loop = true
		hum.stream = c
	hum.pitch_scale = 2.4
	hum.volume_db = -22.0
	hum.unit_size = 6.0
	hum.max_distance = 16.0
	hum.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(hum)
	powered = bool(Game.flags.get("sv_power", false))
	since = 99.0 if powered else 0.0

func _label(txt: String, at: Vector3, yaw: float, px: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = txt
	l.position = at
	l.rotation.y = yaw
	l.pixel_size = px
	l.font_size = 96
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	add_child(l)

func _process(d: float) -> void:
	var pl: Node3D = Game.player
	if pl == null or absf(pl.global_position.y - global_position.y) > 6.0 or pl.global_position.distance_to(global_position) > 30.0:
		if hum.playing:
			hum.stop()
		return
	t += d
	check_t -= d
	if check_t <= 0.0:
		check_t = 0.5
		var p := bool(Game.flags.get("sv_power", false))
		if p and not powered:
			since = 0.0
		powered = p
	since += d
	# the emergency lamp over the lift pulses until the power's back, then goes out
	red.light_energy = 0.0 if powered and since > 2.0 else 0.6 + 0.5 * sin(t * 2.2)
	# the nest breathes green
	var nb := 0.6 + 0.35 * sin(t * 0.8) + 0.1 * sin(t * 3.3)
	nest.light_energy = nb * 0.9
	egg_mat.emission_energy_multiplier = nb * 1.6
	# the tubes: each comes on a little after the last, stuttering; two of them never quite settle
	var lit := 0.0
	for i in tubes.size():
		var on := 0.0
		if powered:
			var start := 0.4 + i * 0.22
			if since > start:
				var k := since - start
				on = 1.0 if k > 0.6 else (1.0 if fmod(k * 13.0 + i, 1.0) > 0.5 else 0.0)
				if i == 4 or i == 9:
					on = 1.0 if fmod(t * (7.0 + i) + sin(t * 1.3 + i) * 3.0, 1.0) > 0.18 else 0.0
		if on != tube_on[i]:
			tube_on[i] = on
			tubes[i].material_override = tube_mat if on > 0.5 else tube_dim
		lit += on
	var f := lit / tubes.size()
	for l in lights:
		l.light_energy = f * 2.6
	screen_mat.emission_energy_multiplier = 1.4 if powered and since > 3.5 else 0.0
	if powered and not hum.playing and hum.stream != null:
		hum.play()
	elif not powered and hum.playing:
		hum.stop()
