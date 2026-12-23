# (build 50: the Spire's other floors) The seventh floor, alive: before the breaker's thrown it's dark but for the
# daylight at the windows, a red emergency lamp pulsing over the lift and the nest's green glow; throw it and the
# ceiling tubes stutter on one by one (two never settle), the terminals' screens wake green, and a hum comes up out of
# the walls. The company's sign over reception, the nameplates and a poster are lettered here.
class_name Seventh
extends Node3D

const H := 2.98
var tubes: Array[MeshInstance3D] = []
var tube_on: Array[float] = []
var tube_mat: StandardMaterial3D
var tube_dim: StandardMaterial3D
var screen_mat: StandardMaterial3D
var egg_mat: ShaderMaterial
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
	_eggs()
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
	# (build 104: "ensure the spire has no floating text") two of these hung a third of a metre out from the wall, and the
	# third ran on across the open doorway: each is on a board of its own now (Frontier._seventh), flat to its wall
	_label("WE POWER TOMORROW", Vector3(-11.742, 1.78, -1.0), PI * 0.5, 0.0022, Color(0.9, 0.82, 0.55))
	_label("RECORDS\nAUTHORISED STAFF ONLY", Vector3(7.5, 2.2, -3.415), 0.0, 0.0016, Color(0.85, 0.2, 0.15))
	_label("STAIRS SEALED BY ORDER\nOF HER GRACE\nDO NOT OPEN", Vector3(-11.655, 1.62, 8.6), PI * 0.5, 0.00078, Color(0.15, 0.1, 0.08))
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

# (build 104: "there's spheres that look unrealistic") the nest's eggs were eight plain see-through balls, glowing
# green all over. They're leathery sacs now, pointed, veined, each standing in a collar of resin with its lid creased
# into four, lit dimly from inside with something curled up dark in the middle; and between them husks, already hatched.
const EGG := """shader_type spatial;
uniform sampler2D t_grunge : filter_linear_mipmap, repeat_enable;
uniform float pulse = 0.6;
varying float hy;
void vertex(){ hy = UV2.y; }
void fragment(){
	vec3 a = texture(t_grunge, UV2 * vec2(0.55, 0.4)).rgb;
	vec3 b = texture(t_grunge, UV2 * vec2(1.5, 1.1) + 0.4).rgb;
	float vein = smoothstep(0.075, 0.0, abs(a.r - 0.5)) + 0.6 * smoothstep(0.05, 0.0, abs(b.r - 0.52));
	vec3 skin = mix(vec3(0.105, 0.085, 0.035), vec3(0.21, 0.175, 0.075), b.r);
	skin = mix(skin, vec3(0.1, 0.03, 0.02), clamp(vein, 0.0, 1.0) * 0.75);
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// what's inside, curled up against the light
	float curl = smoothstep(0.55, 0.95, f + (a.r - 0.5) * 0.7);
	ALBEDO = skin;
	ROUGHNESS = mix(0.32, 0.6, b.b);
	SPECULAR = 0.6;
	EMISSION = vec3(0.2, 0.3, 0.05) * pulse * pow(f, 1.5) * (1.0 - curl * 0.8) * (1.0 - clamp(vein, 0.0, 1.0) * 0.8) * 0.55;
}"""

func _eggs() -> void:
	egg_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = EGG
	egg_mat.shader = sh
	egg_mat.set_shader_parameter("t_grunge", load("res://tex/grunge.webp"))
	var g := RandomNumberGenerator.new()
	g.seed = 70
	var eggs := ItemKit.new()
	var rest := ItemKit.new()
	var skin := ItemKit.mt(Color.WHITE)
	var resin := ItemKit.mt(Color(0.2, 0.13, 0.05), 0.0, 0.3, 0.0, 0.1)
	var husk := ItemKit.mt(Color(0.5, 0.42, 0.28), 0.0, 0.8, 0.12, 0.1)
	var put: Array = []
	for k in 60:
		var p := Vector3(-11.0 + g.randf() * 3.6, 0.0, -9.0 + g.randf() * 3.0)
		if put.size() >= 15:
			break
		if put.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < 0.44):
			continue
		put.append(p)
		var s := g.randf_range(0.75, 1.25)
		var x := Transform3D(Basis(Vector3.UP, g.randf() * TAU) * Basis(Vector3.RIGHT, g.randf_range(-0.14, 0.14)), p)
		if put.size() % 3 == 0:
			# hatched: the lower half, its rim torn, dark inside
			var pr := [Vector2(0.05, 0.0), Vector2(0.12, 0.03), Vector2(0.15, 0.1), Vector2(0.142, 0.18), Vector2(0.15, 0.2)]
			rest.lathe(pr.map(func(v): return v * s), husk, x, 18)
			rest.lathe([Vector2(0.146, 0.2), Vector2(0.136, 0.18), Vector2(0.142, 0.1), Vector2(0.1, 0.04), Vector2(0, 0.03)].map(func(v): return v * s), ItemKit.mt(Color(0.13, 0.1, 0.05), 0, 0.35, 0, 0), x, 18)
			for i in 6:
				var a := i * TAU / 6.0 + g.randf() * 0.5
				rest.sheet(0.1 * s, 0.09 * s, 0.006, husk, x * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, g.randf_range(0.15, 1.0)), Vector3(cos(a) * 0.17, 0.215, sin(a) * 0.17) * s), 0.9, 0.004, 0.22, k * 6 + i)
		else:
			var from := eggs.mark()
			eggs.lathe([Vector2(0.07, 0.0), Vector2(0.115, 0.03), Vector2(0.148, 0.09), Vector2(0.155, 0.16), Vector2(0.142, 0.235), Vector2(0.112, 0.31), Vector2(0.07, 0.365), Vector2(0.028, 0.39), Vector2(0, 0.385)].map(func(v): return v * s), skin, x, 26)
			for i in 4:
				# the creases its lid will open along
				var a := i * TAU / 4.0
				eggs.dent(from, x * (Vector3(cos(a) * 0.075, 0.36, sin(a) * 0.075) * s), 0.06 * s, x.basis * (Vector3(-cos(a) * 0.4, -1.0, -sin(a) * 0.4) * 0.026 * s))
			eggs.dent(from, x * (Vector3(0.15, 0.14, 0.03) * s), 0.12 * s, x.basis * Vector3(-0.02, 0, 0))
		# the collar of resin it stands in, and strands off it across the floor
		rest.lathe([Vector2(0.25, 0.0), Vector2(0.21, 0.016), Vector2(0.165, 0.032), Vector2(0.13, 0.07)].map(func(v): return v * s), resin, x, 14)
		for i in 3:
			var a := g.randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			rest.tube([p + d * 0.12 + Vector3.UP * 0.07, p + d * 0.24 + Vector3.UP * 0.022, p + d * 0.38 + Vector3(0.03, 0.012, 0.0), p + d * 0.5 + Vector3(0.0, 0.004, 0.05)], 0.018, resin, Transform3D.IDENTITY, 7, 0.004)
	# the walls of it: chewed paper and spit, set hard, run up from the floor and down from the ceiling in pillars that
	# lean on the real walls, skins of it stretched between them, and strands across
	var wax := ItemKit.mt(Color(0.3, 0.19, 0.08), 0.0, 0.34, 0.0, 0.1)
	var skinm := ItemKit.mt(Color(0.38, 0.27, 0.13), 0.0, 0.5, 0.0, 0.05)
	var cols := [Vector3(-11.35, 0, -3.9), Vector3(-11.4, 0, -5.6), Vector3(-11.3, 0, -7.4), Vector3(-11.2, 0, -9.2), Vector3(-9.3, 0, -9.45), Vector3(-7.5, 0, -9.35), Vector3(-5.6, 0, -9.45), Vector3(-3.8, 0, -9.3)]
	for i in cols.size():
		var r := g.randf_range(0.8, 1.25)
		var pr: Array = []
		for j in 15:
			var t := j / 14.0
			pr.append(Vector2((0.13 + 0.34 * pow(absf(t - 0.48) * 2.0, 2.2) + 0.035 * sin(t * 19.0 + i) + 0.02 * sin(t * 43.0 + i * 2.0)) * r, t * (H + 0.02)))
		var from := rest.mark()
		rest.lathe(pr, wax, Transform3D(Basis(Vector3.UP, i), cols[i]), 16)
		for q in 5:
			var a := g.randf() * TAU
			rest.dent(from, (cols[i] as Vector3) + Vector3(cos(a) * 0.25, g.randf() * H, sin(a) * 0.25), 0.4, Vector3(cos(a), g.randf_range(-0.5, 0.5), sin(a)) * g.randf_range(-0.09, 0.12))
		if i > 0:
			var a0: Vector3 = cols[i - 1]
			var b0: Vector3 = cols[i]
			var mid := (a0 + b0) * 0.5
			var w := a0.distance_to(b0)
			var yaw := atan2(-(b0 - a0).z, (b0 - a0).x)
			var hh := g.randf_range(1.1, 2.1)
			rest.sheet(w, hh, 0.02, skinm, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), mid + Vector3.UP * hh * 0.5), 0.35, 0.07, 0.09, 80 + i, 9, 9)
			for q in 3:
				var y0 := g.randf_range(1.6, 2.9)
				rest.tube([a0 + Vector3.UP * y0, mid + Vector3(g.randf_range(-0.1, 0.1), y0 - g.randf_range(0.15, 0.5), g.randf_range(0.0, 0.25)), b0 + Vector3.UP * g.randf_range(1.6, 2.9)], 0.022, wax, Transform3D.IDENTITY, 6)
	for i in 14:
		# and what hangs from the ceiling over the eggs
		var p := Vector3(g.randf_range(-11.0, -5.0), H, g.randf_range(-9.0, -4.6))
		var l := g.randf_range(0.25, 0.95)
		rest.tube([p, p + Vector3(0.02, -l * 0.4, 0.01), p + Vector3(-0.01, -l, 0.02)], g.randf_range(0.02, 0.05), wax, Transform3D.IDENTITY, 7, 0.004)
	for q in [[eggs, egg_mat], [rest, null]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (q[0] as ItemKit).mesh()
		mi.material_override = q[1]
		mi.visibility_range_end = 40.0
		add_child(mi)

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
	egg_mat.set_shader_parameter("pulse", nb)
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
