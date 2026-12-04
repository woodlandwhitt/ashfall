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
		var size := minf(0.5 if li == 0 else 0.32, (w - 0.2) / maxf(1.0, line.length() * 0.6))
		if style == "scrap":
			# letter by letter, each from a different sign
			var adv := size * 0.62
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
			var lb := _label(line, "marker" if style == "neon" or rng.randf() < 0.65 else "salt", size)
			lb.position = Vector3(rng.randf_range(-0.03, 0.03), y, face_z)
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
	return root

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
