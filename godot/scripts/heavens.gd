class_name Heavens
extends Node
# The sun, the moon and the stars (build 26), and their eclipses. The sky itself is drawn by sky.gdshader; this
# works out where everything is and how it lights the valley.
#
# The sun crosses once a day (a day is 1000 s). The moon goes round once in five days, lagging the sun a little more
# each day, so its phase runs new, crescent, half, gibbous, full and back: it's new at noon on days 0, 5, 10 ... and
# full at midnight three days later. Most months it passes a little above or below the sun and the Earth's shadow, but
# every other new moon it crosses the sun's face (a solar eclipse, around noon on days 5, 15, 25 ...) and every other
# full moon it passes through the Earth's shadow (a lunar eclipse, around midnight on days 8, 18, 28 ...). An eclipse
# takes about four minutes, the dark middle of it about one.
#
# While an eclipse is dark, the Umbrals come out: things that are only ever seen then, thin and black as the shadow,
# with eyes like coals, that come at you from the dark and are gone, unravelled into smoke, when the light comes back.

const CYCLE := 5.0                  # days, new moon to new moon
const SOLAR_W := 0.12               # half the solar eclipse's length (a day's fraction): 240 s in all
const LUNAR_W := 0.12
const SUN_R := 0.024
const MOON_R := 0.027

static var inst: Heavens
var main
var mat: ShaderMaterial
var sun_dir := Vector3.UP
var moon_dir := Vector3.DOWN
var phase := 0.0          # 0 new, 0.5 full
var illum := 0.0          # how much of the moon's face is lit
var solar := 0.0          # how much of the sun is hidden
var lunar := 0.0          # how deep the moon is in the shadow
var kind := ""            # "solar", "lunar" or "" (an eclipse on now)
var dark := 0.0           # how dark the eclipse has made it (0..1), for the light and the Umbrals
var drift := 0.0
var _sc_ms := -1000
var _sc_dir := Vector3.ZERO
var _sc_cover := -1.0
var sun_cloud := 0.0
var umbrals: Array = []
var front_flash := 0.0
var spawn_t := 0.0
var told := ""

func setup(m, sky_mat: ShaderMaterial) -> void:
	main = m
	mat = sky_mat
	inst = self
	name = "Heavens"
	if mat:
		mat.set_shader_parameter("sun_r", SUN_R)
		mat.set_shader_parameter("moon_r", MOON_R)
		mat.set_shader_parameter("octaves", 5 if int(Quality.current(main.quality).get("shadow", 1)) > 0 else 4)

# the way to something on the sky's daily round: t is its time of day (0.25 rise, 0.5 overhead, 0.75 set); tilt
# lifts it off the sun's path (radians)
static func dir_at(t: float, tilt := 0.0) -> Vector3:
	var el := asin(clampf(sin((t - 0.25) * TAU), -1.0, 1.0))
	var az := -PI / 2.0 + t * TAU
	var b := Basis.from_euler(Vector3(-el, az, 0))
	var d: Vector3 = b.z
	if tilt != 0.0:
		var side: Vector3 = b.x
		d = d.rotated(side, tilt)
	return d.normalized()

# eclipse days and times
static func solar_progress(day: int, t: float) -> float:
	# -1 when there's none on; otherwise 0..1 through it
	if posmod(day, 10) != 5 or absf(t - 0.5) > SOLAR_W:
		return -1.0
	return (t - (0.5 - SOLAR_W)) / (SOLAR_W * 2.0)

static func lunar_progress(day: int, t: float) -> float:
	if posmod(day, 10) == 8 and t < LUNAR_W:
		return (t + LUNAR_W) / (LUNAR_W * 2.0)
	if posmod(day, 10) == 7 and t > 1.0 - LUNAR_W:
		return (t - (1.0 - LUNAR_W)) / (LUNAR_W * 2.0)
	return -1.0

# the next eclipse of a kind from now: [day, time it starts]
static func next_eclipse(k: String, day: int, t: float) -> Array:
	for dd in range(day, day + 12):
		if k == "solar" and posmod(dd, 10) == 5 and (dd > day or t < 0.5 - SOLAR_W):
			return [dd, 0.5 - SOLAR_W + 0.001]
		if k == "lunar" and posmod(dd, 10) == 7 and (dd > day or t < 1.0 - LUNAR_W):
			return [dd, 1.0 - LUNAR_W + 0.001]
	return [day, t]

# area of overlap of two discs (radii r1, r2, centres d apart) over the first one's
static func overlap(r1: float, r2: float, d: float) -> float:
	if d >= r1 + r2:
		return 0.0
	if d <= absf(r2 - r1):
		return 1.0 if r2 >= r1 else (r2 * r2) / (r1 * r1)
	var a1 := acos(clampf((d * d + r1 * r1 - r2 * r2) / (2.0 * d * r1), -1.0, 1.0))
	var a2 := acos(clampf((d * d + r2 * r2 - r1 * r1) / (2.0 * d * r2), -1.0, 1.0))
	var area := r1 * r1 * (a1 - sin(2.0 * a1) * 0.5) + r2 * r2 * (a2 - sin(2.0 * a2) * 0.5)
	return clampf(area / (PI * r1 * r1), 0.0, 1.0)

# the same clouds the sky draws, worked out here for the one spot in front of the sun (so the light dims as one passes)
static func _h12(p: Vector2) -> float:
	var p3 := Vector3(p.x, p.y, p.x) * 0.1031
	p3 = Vector3(p3.x - floorf(p3.x), p3.y - floorf(p3.y), p3.z - floorf(p3.z))
	var dd := p3.dot(Vector3(p3.y, p3.z, p3.x) + Vector3.ONE * 33.33)
	p3 += Vector3.ONE * dd
	var v := (p3.x + p3.y) * p3.z
	return v - floorf(v)

static func _vn(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	return lerpf(lerpf(_h12(i), _h12(i + Vector2(1, 0)), f.x), lerpf(_h12(i + Vector2(0, 1)), _h12(i + Vector2(1, 1)), f.x), f.y)

static func _fbm(p: Vector2, n: int) -> float:
	var a := 0.5
	var s := 0.0
	var w := 0.0
	for i in n:
		s += a * _vn(p)
		w += a
		p = Vector2(0.8 * p.x - 0.6 * p.y, 0.6 * p.x + 0.8 * p.y) * 2.03 + Vector2(11.7, 11.7)
		a *= 0.5
	return s / w

func tick(dt: float, cur: Dictionary) -> void:
	var t: float = Game.time
	var day: int = Game.day
	var cover := float(cur.get("cover", 0.4))
	drift += dt * (0.004 + float(cur.get("wind", 0.7)) * 0.006)
	sun_dir = dir_at(t)
	# the moon: lagging the sun by its phase, a little off its path except when an eclipse is due
	phase = fposmod((float(day) + t - 0.5) / CYCLE, 1.0)
	illum = (1.0 - cos(phase * TAU)) * 0.5
	var off := 0.11 * (1.0 if posmod(int(floor((float(day) + t - 0.5) / CYCLE)), 2) == 0 else -1.0)
	moon_dir = dir_at(t - phase, off)
	solar = 0.0
	lunar = 0.0
	kind = ""
	var sp := solar_progress(day, t)
	if sp >= 0.0:
		# the moon slides across the sun's face, slowing in the middle so the dark lasts
		var x := sp * 2.0 - 1.0
		var sep := 0.06 * signf(x) * pow(absf(x), 2.0)
		var side := Basis.from_euler(Vector3(0, -PI / 2.0 + t * TAU, 0)).x
		moon_dir = (sun_dir + side * sep).normalized()
		solar = overlap(SUN_R, MOON_R, acos(clampf(sun_dir.dot(moon_dir), -1.0, 1.0)))
		kind = "solar"
	var lp := lunar_progress(day, t)
	if lp >= 0.0:
		moon_dir = dir_at(t - 0.5)
		lunar = clampf(1.15 - absf(lp * 2.0 - 1.0) * 1.6, 0.0, 1.0)
		lunar = lunar * lunar * (3.0 - 2.0 * lunar)
		kind = "lunar"
	# how dark it's got: the sun nearly gone, or the full moon gone red at night
	dark = 0.0
	if kind == "solar":
		dark = smoothstep(0.55, 0.97, solar)
	elif kind == "lunar":
		dark = lunar
	# the cloud in front of the sun
	# (build 109, from Ian's Offshoot branch: five times a second, not every frame; they drift slowly. At once if the sun or the
	# weather has jumped)
	if sun_dir.y <= 0.0:
		sun_cloud = 0.0
	elif Time.get_ticks_msec() - _sc_ms > 200 or sun_dir.distance_squared_to(_sc_dir) > 0.0001 or absf(cover - _sc_cover) > 0.004:
		_sc_ms = Time.get_ticks_msec()
		_sc_dir = sun_dir
		_sc_cover = cover
		var uv := Vector2(sun_dir.x, sun_dir.z) / (sun_dir.y + 0.09) * 0.85 + Vector2(1.0, 0.35) * drift
		var lo := 1.0 - cover
		var wq := Vector2(_fbm(uv * 0.5 + Vector2(3, 3), 3), _fbm(uv * 0.5 + Vector2(8, 8), 3)) - Vector2(0.5, 0.5)
		var n := _fbm(uv * 0.35 + wq * 0.6, 3) * 0.62 + _fbm(uv * 1.3 + wq * 1.2, 4) * 0.48 - 0.05
		sun_cloud = smoothstep(lo - 0.06, lo + 0.16, n)
	if mat:
		mat.set_shader_parameter("sun_dir", sun_dir)
		mat.set_shader_parameter("moon_dir", moon_dir)
		mat.set_shader_parameter("cover", cover)
		mat.set_shader_parameter("haze", float(cur.get("haze", 0.0)))
		mat.set_shader_parameter("green", float(cur.get("green", 0.0)))
		mat.set_shader_parameter("drift", drift)
		mat.set_shader_parameter("star_rot", (float(day) + t) * TAU * 0.98)
		mat.set_shader_parameter("solar", solar)
		mat.set_shader_parameter("lunar", lunar)
		mat.set_shader_parameter("sun_cloud", sun_cloud)
		# (build 27) the weather on its way, on the horizon it's coming from
		var fr: Dictionary = main.atmos.front() if main and main.atmos else {}
		mat.set_shader_parameter("front_amt", float(fr.get("amt", 0.0)))
		if not fr.is_empty():
			mat.set_shader_parameter("front_dir", fr.dir)
			mat.set_shader_parameter("front_rain", float(fr.rain))
			mat.set_shader_parameter("front_dust", float(fr.dust))
			mat.set_shader_parameter("front_green", float(fr.green))
			# far-off lightning in the wall now and then, no thunder yet (or a low grumble)
			if fr.bolt and randf() < dt * 0.25 * float(fr.amt):
				front_flash = 1.0
				if randf() < 0.5:
					Sfx.play("x_boom3", -24.0 + 10.0 * float(fr.amt), 0.5)
		front_flash = maxf(0.0, front_flash - dt * 4.0)
		mat.set_shader_parameter("front_flash", front_flash)
		mat.set_shader_parameter("clock", fmod(Time.get_ticks_msec() / 1000.0, 1000.0))
	_eclipse_news()
	_umbrals(dt)

func _eclipse_news() -> void:
	var k := kind + ("_dark" if dark > 0.6 else "")
	if k == told:
		return
	if Game.booted and Game.player:
		match k:
			"solar":
				if told == "":
					Game.msg("The light is going strange. Something is eating the sun.")
			"solar_dark":
				Game.msg("ECLIPSE. The sun is gone. Something moves out in the dark.")
				Sfx.play("o_hum", -10.0, 0.5)
			"lunar":
				if told == "":
					Game.msg("The moon is going dark. A red shadow is crossing it.")
			"lunar_dark":
				Game.msg("BLOOD MOON. The night has teeth tonight.")
				Sfx.play("o_hum", -10.0, 0.5)
			"":
				if told.ends_with("_dark") or told != "":
					Game.msg("The light comes back. Whatever was out there is gone.")
	told = k

# ---------------------------------------------------------------- the Umbrals
# the Umbral's kind on the books (for the dev menu and the console, eclipse or not)
static func register_umbral() -> void:
	if not Game.region.etypes.has("umbral"):
		Game.region.etypes["umbral"] = umbral_type()
	if not Game.DB.enemies.has("umbral"):
		Game.DB.enemies["umbral"] = {"drops": [["shade_ash", 1, 2, 0.85]]}

static func umbral_type() -> Dictionary:
	return {"hp": 95, "name": "Umbral", "dmg": 15, "speed": 5.4, "range": 2.2, "xp": 75, "ranged": false, "quad": false, "scale": 1}

func _umbrals(dt: float) -> void:
	if Game.area != "world" or Game.player == null or main == null:
		_clear_umbrals(false)
		return
	for u in umbrals.duplicate():
		if not is_instance_valid(u):
			umbrals.erase(u)
	if dark < 0.45:
		if not umbrals.is_empty():
			_clear_umbrals(true)
		return
	register_umbral()
	spawn_t -= dt
	var alive := umbrals.filter(func(u): return is_instance_valid(u) and not u.dead)
	var want := 3 + int(Game.level / 4.0)
	want = mini(want, 7)
	if spawn_t > 0.0 or alive.size() >= want or Game.dev.get("peace", false):
		return
	spawn_t = randf_range(4.0, 9.0)
	var pp: Vector3 = Game.player.global_position
	# out of the dark, a way off, somewhere it can stand
	for tries in 8:
		var a := randf() * TAU
		var r := randf_range(24.0, 38.0)
		# (for the pictures: one right in front of you)
		if OS.get_cmdline_user_args().has("--umbralnear") and umbrals.is_empty():
			var fw: Vector3 = -Game.player.global_basis.z
			a = atan2(fw.z, fw.x)
			r = 4.5
		var x := pp.x + cos(a) * r
		var z := pp.z + sin(a) * r
		if Frontier.indoors(x, z) or x < Game.x0 + 20.0 or z < Game.z0 + 20.0 or x > Game.x0 + Game.hw - 20.0 or z > Game.z0 + Game.hd - 20.0:
			continue
		var y := Game.height(x, z)
		if absf(y - pp.y) > 8.0:
			continue
		var e = preload("res://scripts/enemy.gd").new()
		main.add_child(e)
		e.setup({"type": "umbral", "x": x, "z": z, "y": y, "hostile": true, "id": "umbral_%d" % randi()}, Game.region.etypes["umbral"])
		main.enemies.append(e)
		umbrals.append(e)
		e.alert()
		Sfx.play_at("o_hum", Vector3(x, y + 1.0, z), -6.0, 0.4)
		break

# when the light comes back they come apart into smoke
func _clear_umbrals(fade: bool) -> void:
	for u in umbrals:
		if not is_instance_valid(u):
			continue
		# the dead ones stay down until the light comes back, then go the same way
		if fade:
			var p: Vector3 = u.global_position
			Humanoid.umbral_smoke(main, p)
		if main and main.enemies.has(u):
			main.enemies.erase(u)
		u.queue_free()
	umbrals.clear()

# DEV: straight to the next eclipse of a kind
static func jump(k: String) -> void:
	var nx := next_eclipse(k, Game.day, Game.time)
	Game.day = int(nx[0])
	Game.time = float(nx[1])
