# The sky over the valley (main.js updSky/weatherTick, gfx.js atmos): a day lasts 1000 seconds; the sun rises,
# crosses and sets, the sky and fog follow it, and at night a lantern-light follows you. Weather drifts between clear,
# cloudy, dust storm, rain and thunderstorm, plus the radstorm a road event can call down. Radiation from glowing
# pools, a hot reactor and radstorms clicks on the counter. The chems' look (colour, saturation, exposure) lives here too.
class_name Atmos
extends Node

const DAY_LEN := 1000.0
const WX := {
	"clear": {"cover": 0.4, "haze": 0.0, "wind": 0.7, "rain": 0.0, "bolt": false, "green": 0.0},
	"cloudy": {"cover": 0.68, "haze": 0.12, "wind": 1.1, "rain": 0.0, "bolt": false, "green": 0.0},
	"storm": {"cover": 0.9, "haze": 1.0, "wind": 2.6, "rain": 0.0, "bolt": false, "green": 0.0},
	"rain": {"cover": 0.85, "haze": 0.12, "wind": 1.4, "rain": 1.0, "bolt": false, "green": 0.0},
	"thunder": {"cover": 0.95, "haze": 0.2, "wind": 2.0, "rain": 1.0, "bolt": true, "green": 0.0},
	"radstorm": {"cover": 0.86, "haze": 0.62, "wind": 1.9, "rain": 0.0, "bolt": true, "green": 1.0},
}
var main
var env: Environment
var sun: DirectionalLight3D
var sm: ProceduralSkyMaterial
var lamp: OmniLight3D
var rain_p: CPUParticles3D
var dust_p: CPUParticles3D
var tumble: Tumbleweeds
var wild: Wildlife     # (build 38) crows and snakes
var tint: ColorRect
var flash: ColorRect
var kind := "clear"
var next := 200.0
var locked := false
var cur := {"cover": 0.4, "haze": 0.0, "wind": 0.7, "rain": 0.0, "green": 0.0}
var bolt_t := 8.0
var thunder: Array = []
var loops := {}
var geiger_t := 0.0
var heart_t := 0.0
var roof_t := 0.0
var roofed := false
var enclosed := false
var indoor_k := 0.0
var day := 1.0
var heavens: Heavens       # build 26: the drawn sky (sun, moon, stars, clouds, eclipses)
# build 27: the weather that's coming, and the side of the sky it comes from: a storm shows on the horizon (a wall of
# cloud, rain hanging under it, a brown wall of dust) for the last two minutes before it arrives
var upcoming := ""
var front_a := 0.0
func front() -> Dictionary:
	if locked or upcoming == "" or upcoming == kind or not upcoming in ["storm", "rain", "thunder", "radstorm"]:
		return {}
	var amt := clampf(1.0 - next / 120.0, 0.0, 1.0)
	if amt <= 0.0:
		return {}
	return {"amt": amt, "dir": Vector2(cos(front_a), sin(front_a)), "rain": 1.0 if upcoming in ["rain", "thunder"] else 0.0,
		"dust": 1.0 if upcoming == "storm" else 0.0, "bolt": upcoming in ["thunder", "radstorm"], "green": 1.0 if upcoming == "radstorm" else 0.0}

func setup(m) -> void:
	main = m
	env = m.env
	sun = m.sun
	if env.sky:
		sm = env.sky.sky_material as ProceduralSkyMaterial
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.62)
	lamp.omni_range = 18.0
	lamp.light_energy = 0.0
	lamp.shadow_enabled = false
	m.add_child(lamp)
	# rain streaks and blowing dust follow the camera
	rain_p = _particles(700, Vector3(22, 10, 22), Vector3(1.5, -26, 0.5), Color(0.82, 0.86, 0.92, 0.4), Vector2(0.018, 0.9), 0.8)
	dust_p = _particles(90, Vector3(36, 6, 36), Vector3(6, 0.2, 2), Color(0.85, 0.72, 0.52, 0.22), Vector2(3.0, 3.0), 4.0)
	# soft round puffs, drawn by their own shader (a textured alpha card showed as a solid tan blob on phones)
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://scripts/dust.gdshader")
	(dust_p.mesh as QuadMesh).material = dm
	# (build 51) indoors there's no weather: both used to sit emitting at the world origin all the same (rain streaks
	# and dust cards across the vault's ceiling, "black boxes" on phones)
	if Game.interior():
		for p in [rain_p, dust_p]:
			p.emitting = false
			p.visible = false
	# build 28: the puffs drew as hard brown discs on phones (and glowed at night): tumbleweeds blow about instead,
	# and the dust is in the haze
	if Game.area == "world":
		tumble = Tumbleweeds.new()
		m.add_child(tumble)
		tumble.setup(m, self)
		wild = Wildlife.new()
		m.add_child(wild)
		wild.setup(m)
	var layer := CanvasLayer.new()
	layer.layer = 0
	m.add_child(layer)
	tint = ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode blend_mul;\nuniform vec4 t : source_color = vec4(1.0);\nvoid fragment(){ COLOR = t; }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	tint.material = mat
	layer.add_child(tint)
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 1, 1, 0)
	layer.add_child(flash)
	if not Game.interior():
		for k in ["o_wind", "o_rain", "o_rainroof", "o_night", "o_hum"]:
			var p: AudioStreamPlayer = Sfx.loop(k, -80.0)
			if p:
				loops[k] = p
	kind = String(Game.flags.get("wx", "clear"))
	if not WX.has(kind):
		kind = "clear"
	cur = WX[kind].duplicate()

func _exit_tree() -> void:
	for k in loops:
		if is_instance_valid(loops[k]):
			loops[k].queue_free()

func _particles(n: int, box: Vector3, vel: Vector3, col: Color, size: Vector2, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = vel.normalized()
	p.spread = 4.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = vel.length() * 0.9
	p.initial_velocity_max = vel.length() * 1.1
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if size.y > size.x else BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_receive_shadows = true
	# streaks right in front of the lens fade out instead of drawing a white bar across the screen
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 2.0
	m.distance_fade_max_distance = 6.0
	GunFX.soften(m)
	q.material = m
	p.mesh = q
	p.local_coords = false
	p.emitting = false
	main.add_child(p)
	return p

func set_weather(k: String, lock := false) -> void:
	if not WX.has(k):
		return
	if k != kind and Game.booted:
		match k:
			"storm": Game.msg("A dust storm is rolling in. Hard to see, hard to be seen.")
			"rain": Game.msg("Rain. Actual rain. The dust turns to mud.")
			"thunder": Game.msg("A thunderstorm rolls in over the wastes.")
			"clear": if kind != "cloudy": Game.msg("The sky is clearing.")
	kind = k
	locked = lock
	next = randf_range(160.0, 360.0)
	Game.flags["wx"] = k

func night_f() -> float:
	return 1.0 - day

func clock() -> String:
	var h := Game.time * 24.0
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]

func _process(dt: float) -> void:
	if Game.paused or Game.player == null:
		return
	main.radio_tick(dt)
	# the clock always runs (also indoors)
	Game.time += dt / DAY_LEN * float(Game.dev.dayrate)
	if Game.time >= 1.0:
		Game.time -= 1.0
		Game.day += 1
	var f: Dictionary = Game.fx()
	var tt: Color = Color(float(f.tr), float(f.tg), float(f.tb)) * clampf(1.0 + float(f.exposure), 0.6, 1.4)
	(tint.material as ShaderMaterial).set_shader_parameter("t", Color(minf(tt.r, 1.0), minf(tt.g, 1.0), minf(tt.b, 1.0), 1.0))
	if float(f.heart) > 0.0:
		heart_t -= dt
		if heart_t <= 0.0:
			heart_t = 60.0 / (60.0 + 40.0 * float(f.heart))
			Sfx.play("heart", -6.0 + float(f.heart) * 2.0)
	if Game.interior():
		return
	var pp: Vector3 = Game.player.global_position
	# weather drifts
	if not locked:
		next -= dt
		if upcoming == "":
			var r := randf()
			upcoming = "clear" if r < 0.46 else ("cloudy" if r < 0.7 else ("storm" if r < 0.82 else ("rain" if r < 0.93 else "thunder")))
			front_a = randf() * TAU
		if next <= 0.0:
			set_weather(upcoming)
			upcoming = ""
	var tgt: Dictionary = WX[kind]
	var k := minf(1.0, dt * 0.08)
	for key in cur:
		cur[key] = lerpf(float(cur[key]), float(tgt[key]), k)
	# the sun: 0.25 sunrise, 0.5 noon, 0.75 sunset
	var t := Game.time
	var elev := sin((t - 0.25) * TAU)
	day = clampf(elev * 3.0 + 0.25, 0.0, 1.0)
	var low := clampf(1.0 - absf(elev) * 4.0, 0.0, 1.0) * (1.0 if elev > -0.15 else 0.0)  # sunrise/sunset glow
	var az := -PI / 2.0 + t * TAU
	var moon := elev < 0.0
	var e := absf(elev) if moon else elev
	sun.rotation = Vector3(-asin(clampf(maxf(e, 0.08), 0.0, 1.0)), az + (PI if moon else 0.0), 0)
	var cover := float(cur.cover)
	var haze := float(cur.haze)
	var green := float(cur.green)
	var sun_col := Color(1.0, 0.88, 0.7).lerp(Color(1.0, 0.55, 0.3), low * 0.7)
	if moon:
		sun_col = Color(0.55, 0.65, 0.9)
	sun_col = sun_col.lerp(Color(0.7, 1.0, 0.6), green * 0.45)
	sun.light_color = sun_col
	sun.light_energy = (1.4 * day * (1.0 - cover * 0.45) * (1.0 - haze * 0.4)) if not moon else 0.12 * (1.0 - cover * 0.6)
	if heavens:
		_heavens_light(dt, cover, haze, green)
	var night := 1.0 - day
	# indoors the sky's light only gets in by the door and the windows (build 23: a shack's insides were lit as
	# brightly as the street, flat and shadowless): eased down while you're under a roof with walls round you,
	# so the lamp inside does the work and the doorway glows with the day outside
	indoor_k = move_toward(indoor_k, 1.0 if enclosed else 0.0, dt * 1.5)
	# a little less fill and a little more sun than before: shadows that read, the light with a direction to it
	# (build 47: "the global lighting seems too bright, not vibrant enough, too plastic and bland ... too hazy and
	# dull") less flat fill from everywhere, so the sun side and the shade side of a thing read apart
	# (build 105) the sun four or five times the shade, as it is out of doors, and the night's own sky enough to walk by
	env.ambient_light_energy = (0.42 + 0.12 * day) * (1.0 - 0.5 * indoor_k)
	# (build 34) after dark the lamps' glow carries further into the night air, and indoors round the lamp
	var gi := 0.32 + 0.4 * maxf(night, indoor_k * 0.6)
	if absf(env.glow_intensity - gi) > 0.01:
		env.glow_intensity = gi
		env.glow_bloom = 0.02 + 0.03 * night
	if sm:
		var top_d := Color(0.36, 0.47, 0.6).lerp(Color(0.5, 0.5, 0.5), cover * 0.5)
		var hor_d := Color(0.86, 0.74, 0.58).lerp(Color(0.95, 0.6, 0.35), low * 0.6)
		var top_n := Color(0.02, 0.03, 0.07)
		var hor_n := Color(0.08, 0.08, 0.12)
		var top := top_d.lerp(top_n, night).lerp(Color(0.62, 0.55, 0.42), haze * 0.6)
		var hor := hor_d.lerp(hor_n, night).lerp(Color(0.7, 0.6, 0.45) * (0.3 + 0.7 * day), haze * 0.7)
		top = top.lerp(Color(0.3, 0.5, 0.28) * (0.3 + 0.7 * day), green * 0.55)
		hor = hor.lerp(Color(0.5, 0.66, 0.36) * (0.3 + 0.7 * day), green * 0.5)
		sm.sky_top_color = top
		sm.sky_horizon_color = hor
		sm.ground_horizon_color = hor.darkened(0.2)
		sm.sun_angle_max = 20.0 if not moon else 6.0
	var fogc := Color(0.72, 0.69, 0.64).lerp(Color(0.1, 0.1, 0.14), night).lerp(Color(0.75, 0.62, 0.45) * (0.35 + 0.65 * day), haze)
	env.fog_light_color = fogc.lerp(Color(0.5, 0.7, 0.38) * (0.3 + 0.7 * day), green * 0.45)
	# (build 47) the clear-day haze thinned by a third: the hills across the valley keep their colour
	env.fog_density = 0.003 * Quality.haze * (1.0 + haze * 6.0 + float(cur.rain) * 1.2) * (1.0 + night * 0.4)
	# (AgX holds the day's highlights but sinks the dark: the night gets more lift than it did under filmic)
	# (build 47) a touch less exposure and more colour and bite: AgX greys the mids out, so the grade puts it back
	env.tonemap_exposure = 0.86 + 0.24 * night + (1.0 * night if float(f.night) > 0.0 else 0.0) * float(f.night)
	# (build 105: the scans have their own colour; the old push turned the wastes orange and firelight red)
	env.adjustment_saturation = 1.06 * float(f.sat)
	env.adjustment_contrast = (1.19 - 0.1 * night) * float(f.con)
	_regional(dt, pp, day, night)
	# your lantern at night
	lamp.light_energy = night * 1.6 + haze * day * 0.3
	lamp.global_position = pp + Vector3.UP * 2.2
	# under a roof? (rain stops, rain drums instead; radstorm can't reach you)
	roof_t -= dt
	if roof_t <= 0.0:
		roof_t = 0.4
		var q := PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 1.7, pp + Vector3.UP * 12.0, 1)
		roofed = not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		enclosed = false
		if Game.area == "world" and Frontier.indoors(pp.x, pp.z) and pp.y - Game.height(pp.x, pp.z) < 2.0:
			roofed = true
			enclosed = true
		elif roofed:
			var walls := 0
			for i in 8:
				var a := i * TAU / 8.0
				var hq := PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 1.3, pp + Vector3(sin(a) * 7.0, 1.3, cos(a) * 7.0), 1)
				hq.exclude = [Game.player.get_rid()]
				if not main.get_world_3d().direct_space_state.intersect_ray(hq).is_empty():
					walls += 1
			enclosed = walls >= 6
	var rn := float(cur.rain)
	rain_p.emitting = rn > 0.1 and not roofed
	rain_p.global_position = pp + Vector3.UP * 8.0
	# rain is only as bright as the sky: grey streaks at night, not neon
	var rm := (rain_p.mesh as QuadMesh).material as StandardMaterial3D
	var lit := lerpf(0.22, 0.85, day)
	rm.albedo_color = Color(lit * 0.95, lit, lit * 1.05, lerpf(0.22, 0.4, day))
	dust_p.emitting = false
	if tumble:
		tumble.tick(dt, pp, float(cur.wind), haze, not roofed)
	_vol("o_wind", -24.0 + float(cur.wind) * 5.0)
	_vol("o_rain", -8.0 if rn > 0.05 and not roofed else -80.0, rn)
	_vol("o_rainroof", -6.0 if rn > 0.05 and roofed else -80.0, rn)
	_vol("o_night", -16.0, clampf(night * 1.4 - 0.2, 0.0, 1.0) * (1.0 - haze * 0.7))
	var core: Dictionary = Game.DB.locs.get("reactor", {"x": 9999, "z": 9999})
	var hot: bool = Game.flags.get("coreChoice") != "scram"
	var rd := Vector2(pp.x - float(core.x), pp.z - float(core.z)).length()
	_vol("o_hum", -12.0, clampf(1.0 - rd / 45.0, 0.0, 1.0) if hot else 0.0)
	# lightning and thunder
	if flash.color.a > 0.0:
		flash.color.a = maxf(0.0, flash.color.a - dt * 2.5)
	if WX[kind].bolt:
		bolt_t -= dt
		if bolt_t <= 0.0:
			bolt_t = randf_range(5.0, 21.0)
			var d := randf_range(120.0, 540.0)
			flash.color = Color(0.85, 1.0, 0.8, 0.0) if green > 0.5 else Color(1, 1, 1, 0.0)
			flash.color.a = 0.5 if d < 250.0 else 0.28
			thunder.append([d / 340.0, d])
	for i in range(thunder.size() - 1, -1, -1):
		thunder[i][0] -= dt
		if thunder[i][0] <= 0.0:
			var dd: float = thunder[i][1]
			Sfx.play("x_boom1" if randf() < 0.5 else "x_boom3", 2.0 - dd / 60.0, 0.55)
			if dd < 200.0:
				Game.player.hurt_shake = maxf(Game.player.hurt_shake, 0.2)
			thunder.remove_at(i)
	# radiation: glowing pools, a hot reactor, a radstorm with no roof over you
	var rate := 0.0
	for p in Game.region.pools:
		if p.get("glow", false) and Vector2(float(p.x) - pp.x, float(p.z) - pp.z).length() < float(p.r):
			rate += float(p.get("rate", 0.6))
	if hot and rd < 60.0:
		rate += 0.28 * (1.0 - rd / 75.0)
	if green > 0.3 and not roofed:
		rate += 0.4 * green
	if rate > 0.0:
		Game.add_rad(rate * dt)
		geiger_t -= dt * rate * 6.0
		if geiger_t <= 0.0:
			geiger_t = randf_range(0.25, 0.85)
			Sfx.play("geiger", -6.0, randf_range(0.9, 1.2))

# the light of the drawn sky (build 26): sunlight the colour of the air it came through, dimmed by the cloud passing
# in front of the sun and by an eclipse; at night the moon's light, as bright as its phase, copper in a lunar eclipse
func _heavens_light(dt: float, cover: float, haze: float, green: float) -> void:
	heavens.tick(dt, cur)
	var sd: Vector3 = heavens.sun_dir
	var md: Vector3 = heavens.moon_dir
	var by_sun := sd.y > -0.04
	var dir := sd if by_sun else md
	if not by_sun and md.y < 0.02:
		dir = Vector3(0.3, 0.9, 0.3).normalized()
	var up := Vector3.RIGHT if absf(dir.y) > 0.98 else Vector3.UP
	sun.global_basis = Basis.looking_at(-dir, up)
	if by_sun:
		var sy := maxf(sd.y, 0.0)
		var am := 1.0 / (sy + 0.15 * exp(-sy * 6.0) + 0.03)
		var c := Color(exp(-0.17 * am * 0.36), exp(-0.38 * am * 0.36), exp(-0.95 * am * 0.36)) * Color(1.0, 0.95, 0.86)
		var mx := maxf(c.r, maxf(c.g, c.b))
		c = Color(c.r / mx, c.g / mx, c.b / mx)
		sun.light_color = c.lerp(Color(0.7, 1.0, 0.6), green * 0.45)
		sun.light_energy = 2.35 * smoothstep(-0.04, 0.12, sd.y) * (1.0 - cover * 0.4) * (1.0 - haze * 0.4) * (1.0 - heavens.sun_cloud * 0.5) * (1.0 - heavens.solar * 0.985)
		sun.shadow_opacity = clampf(1.0 - heavens.sun_cloud * 0.55 - cover * 0.25, 0.3, 1.0)
	else:
		var lit: float = heavens.illum * smoothstep(0.0, 0.15, md.y)
		sun.light_color = Color(0.68, 0.75, 0.92).lerp(Color(0.8, 0.3, 0.15), heavens.lunar)
		sun.light_energy = (0.09 + 0.3 * lit) * (1.0 - heavens.lunar * 0.8) * (1.0 - cover * 0.6)
		sun.shadow_opacity = 0.75
	# an eclipse takes the day away with it
	if heavens.kind == "solar":
		day *= 1.0 - heavens.dark * 0.85
	# the sky lights the ground: some of the blue from above, the rest a warm bounce off the dust
	# (build 47) and the shade a little cooler against the warm sun: the sky's blue in it, not the dust's beige
	env.ambient_light_sky_contribution = 0.78
	env.ambient_light_color = Color(0.58, 0.56, 0.54).lerp(Color(0.13, 0.15, 0.2), 1.0 - day).lerp(Color(0.5, 0.15, 0.08), heavens.lunar * 0.4)

# ---------------------------------------------------------------- build 38: the air of each place
# ("The lighting looks the same everywhere.") The country has its own air, blended in as you cross into it: the open
# desert's hot dusty glare; the Ashwood's cool green shade and mist lying in its hollows; Old Meridian's grey-brown smog
# and washed-out colour; the reservoir's blue, damp air; the Glass Bowl's sick green; the high passes' thin, clear,
# cold light. Each tints the fog, the sky's horizon, the sunlight and the shade, and sets how thick the haze is, how
# much mist lies low, and the colour's saturation and contrast.
#   [name, x, z, radius, fog tint, fog density x, ground mist, sun tint, shade tint, saturation x, contrast x]
const REGIONS := [
	["meridian", 420.0, -768.0, 230.0, Color(0.62, 0.6, 0.56), 1.7, 0.6, Color(0.92, 0.9, 0.86), Color(0.85, 0.86, 0.9), 0.8, 1.04],
	["reservoir", -200.0, -760.0, 220.0, Color(0.62, 0.7, 0.76), 1.35, 0.8, Color(0.95, 0.97, 1.0), Color(0.86, 0.94, 1.05), 0.95, 1.0],
	["glass", 1150.0, -680.0, 210.0, Color(0.55, 0.72, 0.45), 1.6, 0.5, Color(0.88, 1.0, 0.82), Color(0.85, 1.05, 0.85), 0.92, 1.06],
	["pass", 520.0, -64.0, 120.0, Color(0.74, 0.78, 0.84), 0.6, 0.0, Color(1.0, 0.97, 0.94), Color(0.9, 0.95, 1.05), 0.96, 1.08],
	["silo", 1150.0, -800.0, 120.0, Color(0.6, 0.58, 0.55), 1.3, 0.3, Color(0.9, 0.9, 0.88), Color(0.9, 0.9, 0.92), 0.85, 1.05],
	# (build 47) the Hollowmouth's clearing: a cold grey-green murk that thickens as you come in, the sun gone weak and
	# the colour drained out of everything but the red in its eyes (the last number: how hard it outweighs the forest)
	["hollow", 1150.0, 130.0, 75.0, Color(0.42, 0.47, 0.45), 3.2, 1.6, Color(0.7, 0.72, 0.78), Color(0.62, 0.7, 0.78), 0.62, 1.14, 4.0],
]
# the Ashwood comes from the forest itself (data/flora.png): how much of the ground round you is under pines
const FOREST := ["forest", Color(0.55, 0.64, 0.56), 1.45, 1.0, Color(0.96, 0.98, 0.9), Color(0.78, 0.9, 0.82), 0.92, 1.06]
const DESERT := ["desert", Color(1.0, 0.97, 0.92), 1.0, 0.15, Color(1.0, 0.98, 0.94), Color(1.0, 0.99, 0.98), 1.0, 1.0]
var reg := {"fog": Color(1, 1, 1), "dens": 1.0, "mist": 0.0, "sun": Color(1, 1, 1), "shade": Color(1, 1, 1), "sat": 1.0, "con": 1.0}
var reg_name := "desert"
var _reg_t := 0.0
var _reg_want := {}
func region_at(pp: Vector3) -> Dictionary:
	var ws: Array = []
	var total := 0.0
	for R in REGIONS:
		var d := Vector2(pp.x - float(R[1]), pp.z - float(R[2])).length()
		var w := (1.0 - smoothstep(float(R[3]) * 0.55, float(R[3]), d)) * (float(R[11]) if R.size() > 11 else 1.0)
		if w > 0.0:
			ws.append([w, R[4], R[5], R[6], R[7], R[8], R[9], R[10], R[0]])
			total += w
	var fw := 0.0
	if Flora._ready_data():
		for k in 9:
			var a := k * TAU / 9.0
			var c := Flora.at(pp.x + cos(a) * 40.0, pp.z + sin(a) * 40.0)
			fw += c.r
		fw = clampf(fw / 9.0 * 2.2, 0.0, 1.0)
	if fw > 0.0:
		ws.append([fw, FOREST[1], FOREST[2], FOREST[3], FOREST[4], FOREST[5], FOREST[6], FOREST[7], FOREST[0]])
		total += fw
	var dw := maxf(0.0, 1.0 - total)
	ws.append([dw, DESERT[1], DESERT[2], DESERT[3], DESERT[4], DESERT[5], DESERT[6], DESERT[7], DESERT[0]])
	total += dw
	var o := {"fog": Color(0, 0, 0), "dens": 0.0, "mist": 0.0, "sun": Color(0, 0, 0), "shade": Color(0, 0, 0), "sat": 0.0, "con": 0.0, "name": "desert"}
	var top := 0.0
	for e in ws:
		var k: float = float(e[0]) / total
		o.fog += (e[1] as Color) * k
		o.dens += float(e[2]) * k
		o.mist += float(e[3]) * k
		o.sun += (e[4] as Color) * k
		o.shade += (e[5] as Color) * k
		o.sat += float(e[6]) * k
		o.con += float(e[7]) * k
		if k > top:
			top = k
			o.name = e[8]
	return o

var under := 0.0
func _regional(dt: float, pp: Vector3, day: float, night: float) -> void:
	_reg_t -= dt
	if _reg_t <= 0.0 or _reg_want.is_empty():
		_reg_t = 0.5
		_reg_want = region_at(pp)
		reg_name = String(_reg_want.name)
	var k := minf(1.0, dt * 0.6)
	for key in ["fog", "sun", "shade"]:
		reg[key] = (reg[key] as Color).lerp(_reg_want[key], k)
	for key in ["dens", "mist", "sat", "con"]:
		reg[key] = lerpf(float(reg[key]), float(_reg_want[key]), k)
	var fc: Color = reg.fog
	env.fog_light_color = Color(env.fog_light_color.r * fc.r, env.fog_light_color.g * fc.g, env.fog_light_color.b * fc.b)
	env.fog_density *= float(reg.dens)
	# mist lying low: the fog thicker under a height a little above the ground round you, in the cool of the day's ends
	# and the night more than at noon
	var mist: float = float(reg.mist) * (0.45 + 0.55 * maxf(night, 1.0 - day * 0.8))
	env.fog_height = Game.height(pp.x, pp.z) + 6.0
	env.fog_height_density = 0.06 * mist * Quality.haze
	var sc: Color = reg.sun
	# (build 39) under the ground (the silo's shaft, Haven 7): no sun, no sky, no haze; the lamps are all the light
	var dep := Game.height(pp.x, pp.z) - pp.y
	under = lerpf(under, clampf((dep - 4.0) / 4.0, 0.0, 1.0), minf(1.0, dt * 3.0))
	sc = sc * (1.0 - under)
	env.fog_density *= 1.0 - under * 0.85
	env.fog_height_density *= 1.0 - under
	if heavens:
		var ua := 1.0 - under * 0.8
		env.ambient_light_color = Color(env.ambient_light_color.r * ua, env.ambient_light_color.g * ua, env.ambient_light_color.b * ua)
	sun.light_color = Color(sun.light_color.r * sc.r, sun.light_color.g * sc.g, sun.light_color.b * sc.b)
	var shc: Color = reg.shade
	# (the shade is set afresh each frame only where the drawn sky sets it: never multiplied onto itself)
	if heavens:
		env.ambient_light_color = Color(env.ambient_light_color.r * shc.r, env.ambient_light_color.g * shc.g, env.ambient_light_color.b * shc.b)
	env.adjustment_saturation *= float(reg.sat)
	env.adjustment_contrast *= float(reg.con)
	if sm:
		sm.sky_horizon_color = sm.sky_horizon_color.lerp(Color(sm.sky_horizon_color.r * fc.r, sm.sky_horizon_color.g * fc.g, sm.sky_horizon_color.b * fc.b), 0.7)
		sm.ground_horizon_color = sm.sky_horizon_color.darkened(0.2)

func _vol(k: String, db: float, amt := 1.0) -> void:
	if not loops.has(k):
		return
	var p: AudioStreamPlayer = loops[k]
	var target := db if amt > 0.02 else -80.0
	if amt > 0.02 and amt < 1.0:
		target = db + linear_to_db(amt)
	p.volume_db = lerpf(p.volume_db, target, 0.05)
