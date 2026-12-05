# Signs (build 32): what a shop or a hall has over its door, made the way people out here would make one. Three kinds:
#   painted  a board of mismatched planks screwed to the wall, the name brushed on by hand (a marker or a rough
#            script), the paint a little crooked
#   scrap    sheets of tin bolted on, the letters cut from other signs: each a different colour and size, set a
#            little askew, in stencil and typewriter faces
#   neon     tubes bent into the letters on a dark frame, glowing (and lighting the wall) after dark, one or two of
#            them flickering
# Every one is fixed to the wall it names, under the eaves: before, a perfect white label floated over the roof.
class_name Signs
extends RefCounted

const FONTS := {"marker": "res://fonts/permanent-marker.woff2", "salt": "res://fonts/rock-salt.woff2",
	"type": "res://fonts/special-elite.woff2", "stencil": "res://fonts/stardos-stencil.woff2"}
static var _fonts := {}
static var flicker: Array = []      # [light, label, phase] for the neon that sputters

static func font(k: String) -> Font:
	if not _fonts.has(k):
		var f: Font = null
		if ResourceLoader.exists(FONTS.get(k, "")):
			f = load(FONTS[k])
		_fonts[k] = f
	return _fonts[k]

const PAINT := [Color(0.92, 0.88, 0.78), Color(0.78, 0.2, 0.14), Color(0.95, 0.78, 0.3), Color(0.2, 0.17, 0.14), Color(0.86, 0.86, 0.82)]
const SCRAP_INK := [Color(0.9, 0.22, 0.14), Color(0.95, 0.93, 0.85), Color(0.98, 0.8, 0.22), Color(0.35, 0.65, 0.85), Color(0.96, 0.55, 0.2), Color(0.5, 0.8, 0.45)]
const NEON := [Color(3.2, 0.55, 1.6), Color(0.5, 2.6, 3.2), Color(3.2, 1.6, 0.4), Color(0.7, 3.0, 0.9), Color(3.2, 0.5, 0.4)]

# which kind suits a place
static func style_for(role: String, text: String, seed: int) -> String:
	if role in ["bar", "snack", "casino", "saloon", "diner"]:
		return "neon"
	if role in ["workshop", "boats", "smoke"]:
		return "scrap"
	if role in ["office", "clinic"]:
		return "painted"
	return ["painted", "scrap", "neon"][absi(seed) % 3]

# a sign on a wall: 'at' the middle of the board on the wall's face, facing +Z of 'n' turned by yaw
static func board(n: Node3D, text: String, at: Vector3, max_w: float, style: String, seed: int, yaw := 0.0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var root := Node3D.new()
	root.name = "Sign"
	n.add_child(root)
	root.position = at
	root.rotation.y = yaw
	var lines := text.split("\n")
	var longest := 1
	for l in lines:
		longest = maxi(longest, l.length())
	var w := clampf(longest * 0.36 + 0.5, 0.9, max_w)
	var h := clampf(0.6 + (lines.size() - 1) * 0.34, 0.6, 1.4)
	var kit := Frontier.Kit.new()
	match style:
		"painted":
			# two or three planks of different woods, ends ragged, screwed on
			var nb := 2 if h < 0.55 else 3
			for i in nb:
				var ph := h / nb
				var y := -h * 0.5 + ph * (i + 0.5)
				var ext := rng.randf_range(-0.06, 0.1)
				kit.box(["plank", "plank_dk", "plank_v"][rng.randi() % 3], Vector3(rng.randf_range(-0.05, 0.05), y, 0.02),
					Vector3(w + ext, ph - 0.015, 0.035), 0, Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02)))
			for sx in [-1.0, 1.0]:
				kit.box("metal_dk", Vector3(sx * (w * 0.5 - 0.1), 0, 0.045), Vector3(0.05, h * 0.9, 0.01), 0)
		"scrap":
			# overlapping sheets of whatever tin was going, bolted at the corners
			var ns := 2 + rng.randi() % 2
			var x := -w * 0.5
			for i in ns:
				var sw := w / ns + rng.randf_range(0.05, 0.2)
				kit.box(["tin", "tin_red", "tin_teal"][rng.randi() % 3], Vector3(x + sw * 0.5, rng.randf_range(-0.04, 0.04), 0.015 + i * 0.006),
					Vector3(sw, h + rng.randf_range(-0.04, 0.08), 0.02), 0, Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)))
				x += sw - 0.08
		"neon":
			# a dark frame the tubes are fixed to, on two brackets standing off the wall
			kit.box("metal_dk", Vector3(0, 0, 0.06), Vector3(w + 0.1, h + 0.12, 0.04), 0)
			for sx in [-1.0, 1.0]:
				kit.box("metal", Vector3(sx * w * 0.35, 0, 0.03), Vector3(0.04, 0.04, 0.06), 0)
	var kn := Node3D.new()
	root.add_child(kn)
	kit.commit(kn)
	# the lettering
	var face_z := 0.05 if style != "neon" else 0.095
	for li in lines.size():
		var y := (float(lines.size() - 1) * 0.5 - li) * (h / maxf(1.0, lines.size())) * 0.9
		var line: String = lines[li]
		# (build 34) sized by the line as the hand that wrote it would set it out (the rough script runs half again as
		# wide as the guess it used to be sized by, and ran off the board), and no taller than its share of the board
		var fk := "marker" if style == "neon" or rng.randf() < 0.65 else "salt"
		var size := fit(line, "stencil" if style == "scrap" else fk, 0.5 if li == 0 else 0.32, w - 0.22, h / maxf(1.0, lines.size()) * 0.8)
		# (build 35) the neon's glow outline is drawn round the letters too: it has to fit on the frame as well
		if style == "neon":
			size = fit(line, fk, size, (w - 0.22) / (1.0 + 18.0 / 64.0 * 2.0 * size / maxf(0.01, w - 0.22) * 2.0), h / maxf(1.0, lines.size()) * 0.7)
			size = minf(size, (w - 0.3) / maxf(1.0, (font(fk).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x + 36.0) / 64.0))
		if style == "scrap":
			# letter by letter, each from a different sign
			var adv := size * 0.66
			var x0 := -adv * (line.length() - 1) * 0.5
			for ci in line.length():
				var ch := line[ci]
				if ch == " ":
					continue
				var lb := _label(ch, ["stencil", "type", "stencil", "marker"][rng.randi() % 4], size * rng.randf_range(0.85, 1.15))
				lb.modulate = SCRAP_INK[rng.randi() % SCRAP_INK.size()]
				lb.position = Vector3(x0 + ci * adv + rng.randf_range(-0.015, 0.015), y + rng.randf_range(-0.025, 0.025), face_z)
				lb.rotation.z = rng.randf_range(-0.16, 0.16)
				root.add_child(lb)
		else:
			var lb := _label(line, fk, size)
			# (on its baseline, the capitals centred on the line: the rough script's deep tails used to drag it low)
			var fo := font(fk)
			lb.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			var yb := y - size * ((fo.get_ascent(64) * 0.37 + fo.get_descent(64)) / 64.0 if fo else 0.5)
			lb.position = Vector3(rng.randf_range(-0.03, 0.03), yb, face_z)
			lb.rotation.z = rng.randf_range(-0.035, 0.035)
			if style == "neon":
				var c: Color = NEON[rng.randi() % NEON.size()]
				lb.modulate = c
				lb.outline_modulate = Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, 0.9)
				lb.outline_size = 18
				lb.shaded = false
				lb.render_priority = 1
				var l := OmniLight3D.new()
				l.light_color = Color(c.r / 3.2, c.g / 3.2, c.b / 3.2)
				l.light_energy = 0.9
				l.omni_range = 3.5
				l.shadow_enabled = false
				l.distance_fade_enabled = true
				l.distance_fade_begin = 35.0
				l.distance_fade_length = 10.0
				l.position = Vector3(0, y, 0.6)
				root.add_child(l)
				if rng.randf() < 0.35:
					flicker.append([l, lb, rng.randf() * 10.0, c])
			else:
				lb.modulate = PAINT[rng.randi() % PAINT.size()]
				# a darker board takes the light paint, a light one the dark
			root.add_child(lb)
	# a few have seen trouble: blood thrown across the board and run down it
	if style != "neon" and rng.randf() < 0.3:
		splatter(root, Vector3(rng.randf_range(-w * 0.3, w * 0.3), rng.randf_range(-h * 0.2, h * 0.15), face_z + 0.004), rng.randf_range(0.45, 0.8), rng)
	return root

# the largest letter height (up to 'want') at which a line of 'fk' lettering fits w by h metres
static func fit(line: String, fk: String, want: float, w: float, h: float) -> float:
	var f := font(fk)
	if f == null or line.strip_edges() == "":
		return minf(want, w / maxf(1.0, line.length() * 0.75))
	var px := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64)
	# a Label3D's letters stand pixel_size (size / 64) a pixel: the line's width is px.x * size / 64
	var by_w := w * 64.0 / maxf(1.0, px.x)
	var by_h := h * 64.0 / maxf(1.0, px.y)
	return minf(want, minf(by_w, by_h))

static var _blood: StandardMaterial3D
static func splatter(parent: Node3D, at: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	if _blood == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var r := RandomNumberGenerator.new()
		r.seed = 1312
		var blob := func(cx: float, cy: float, rad: float, a: float):
			for y in range(maxi(0, int(cy - rad - 1)), mini(128, int(cy + rad + 2))):
				for x in range(maxi(0, int(cx - rad - 1)), mini(128, int(cx + rad + 2))):
					var d := Vector2(x - cx, y - cy).length() / maxf(0.5, rad)
					if d < 1.0:
						var o := img.get_pixel(x, y)
						var na := maxf(o.a, a * clampf((1.0 - d) * 3.0, 0.0, 1.0))
						img.set_pixel(x, y, Color(0.32, 0.03, 0.02, na))
		blob.call(64.0, 58.0, 17.0, 0.92)
		for i in 22:
			var ang := r.randf() * TAU
			var dist := r.randf_range(14.0, 56.0)
			blob.call(64.0 + cos(ang) * dist, 58.0 + sin(ang) * dist * 0.8, r.randf_range(1.0, 5.0) * (1.0 - dist / 80.0), 0.9)
		# runs down from the middle
		for i in 4:
			var x := 52.0 + r.randf() * 24.0
			var len2 := r.randf_range(20.0, 55.0)
			var yy := 62.0
			while yy < 62.0 + len2 and yy < 126.0:
				blob.call(x, yy, 1.6 * (1.0 - (yy - 62.0) / (len2 + 8.0)) + 0.6, 0.85)
				yy += 1.0
			blob.call(x, yy, 2.2, 0.85)
		img.generate_mipmaps()
		_blood = StandardMaterial3D.new()
		_blood.albedo_texture = ImageTexture.create_from_image(img)
		_blood.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blood.roughness = 0.35
		_blood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(s, s)
	q.mesh = qm
	q.material_override = _blood
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = at
	q.rotation.z = rng.randf_range(-0.4, 0.4)
	q.visibility_range_end = 60.0
	parent.add_child(q)

static func _label(t: String, fk: String, size: float) -> Label3D:
	var lb := Label3D.new()
	lb.text = t
	lb.font = font(fk)
	lb.font_size = 64
	lb.pixel_size = size / 64.0
	lb.outline_size = 0
	lb.double_sided = false
	lb.visibility_range_end = 70.0
	lb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lb.shaded = true          # paint is lit by the day (and dark at night); the neon turns this off
	return lb

# the sputtering neon: called once a frame by the town (a cheap step through a short list)
static var _ft := 0.0
static func tick(d: float) -> void:
	_ft += d
	for i in range(flicker.size() - 1, -1, -1):
		var e: Array = flicker[i]
		if not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
			flicker.remove_at(i)
			continue
		var ph: float = e[2]
		var s := sin((_ft + ph) * 1.7) + sin((_ft + ph) * 13.1) * 0.5
		var on := s > -0.9 or fmod(_ft + ph, 0.2) < 0.1
		var c: Color = e[3]
		(e[1] as Label3D).modulate = c if on else Color(c.r * 0.15, c.g * 0.15, c.b * 0.15)
		(e[0] as OmniLight3D).light_energy = 0.9 if on else 0.08
