class_name Things
# Build 111: the rad scorpion, the vulture and the two drones, made and painted by tools/people/mkthings.py and kept as pieces
# (chars/things/*.hd), each with the place it turns about. The scorpion walks on the same pivots as before (Rig, LimbFollow)
# and the vulture beats the same wings (Vulture.pose); the drones, which had always sat on the ground like upturned basins
# though the game's own notes said they hover, fly (Hover).
static var _d := {}
static var _mats := {}

static func has(kind: String) -> bool:
	return kind in ["radscorp", "sentry", "scavdrone"]

static func data(n: String) -> Dictionary:
	if not _d.has(n):
		var f := FileAccess.open("res://chars/things/" + n + ".hd", FileAccess.READ)
		var size := f.get_32()
		var d: Dictionary = bytes_to_var(f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_ZSTD))
		for k in d:
			for w in ["skin", "cards"]:
				if d[k].has(w):
					var m := ArrayMesh.new()
					m.set("_surfaces", d[k][w])
					d[k][w] = m
		_d[n] = d
	return _d[n]

static func _mat(key: String, make: Callable) -> Material:
	if not _mats.has(key):
		_mats[key] = make.call()
	return _mats[key]

static func _piece(n: String, k: String, parent: Node3D, mat: Material) -> void:
	var p: Dictionary = data(n)[k]
	if p.has("skin"):
		var mi := MeshInstance3D.new()
		mi.name = "Skin"
		mi.mesh = p.skin
		mi.material_override = mat
		parent.add_child(mi)
	if p.has("cards"):
		var c := MeshInstance3D.new()
		c.name = "Feathers"
		c.mesh = p.cards
		c.material_override = _mat("feather", func():
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/fur.gdshader")
			m.set_shader_parameter("tuft", load("res://tex/feather.png"))
			return m)
		parent.add_child(c)

static func _node(n: String, k: String, parent: Node3D, mat: Material, name := "") -> Node3D:
	var nd := Node3D.new()
	nd.name = name if name != "" else k
	nd.position = data(n)[k].at
	parent.add_child(nd)
	_piece(n, k, nd, mat)
	return nd

static func make(kind: String, seed: int) -> Node3D:
	return _scorpion(seed) if kind == "radscorp" else _drone(kind, seed)

static func _scorpion(seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var v := rng.randi() % 3
	var mat := _mat("scorp%d" % v, func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/hide.gdshader")
		m.set_shader_parameter("tint", [Vector3(1, 1, 1), Vector3(0.62, 0.66, 0.6), Vector3(1.25, 0.82, 0.6)][v])
		m.set_shader_parameter("glow", 1.6)
		return m)
	var root := Node3D.new()
	root.name = "Scorpion"
	_node("scorpion", "body", root, mat, "Body")
	_node("scorpion", "head", root, mat)
	var names := {}
	for li in 4:
		for side in ["L", "R"]:
			var nm := ""
			if li == 0:
				nm = "leg" + side
			elif li == 3:
				nm = "arm" + ("R" if side == "L" else "L")
			var key := "leg%d%s" % [li, side]
			var pv: Node3D
			if nm != "":
				pv = Node3D.new()
				pv.name = nm
			else:
				pv = LimbFollow.new()
				pv.name = "mid%d%s" % [li, side]
				pv.set_meta("follow", ("legR" if side == "L" else "legL") if li % 2 == 1 else ("legL" if side == "L" else "legR"))
			pv.position = data("scorpion")[key].at
			root.add_child(pv)
			names[String(pv.name)] = pv
			_piece("scorpion", key, pv, mat)
	for c in root.get_children():
		if c is LimbFollow:
			(c as LimbFollow).src = names.get(String(c.get_meta("follow")))
	var parent: Node3D = root
	for i in 6:
		var seg := LimbFollow.new()
		seg.mode = "tail"
		seg.i = i
		seg.name = "tail%d" % i
		seg.position = Vector3(0, 0.62, -0.88) if i == 0 else Vector3(0, 0, 0.255)
		seg.rotation.x = -2.15 if i == 0 else 0.42
		parent.add_child(seg)
		_piece("scorpion", "tail%d" % i, seg, mat)
		parent = seg
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 1.0, 0.3)
	glow.light_energy = 0.35
	glow.omni_range = 1.6
	glow.position = Vector3(0, 0.1, 0.2)
	parent.add_child(glow)
	root.scale = Vector3.ONE * rng.randf_range(0.86, 1.0)
	return root

static func vulture() -> Node3D:
	var mat := _mat("vulture", func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/hide.gdshader")
		m.set_shader_parameter("glow", 0.4)
		return m)
	var root := Node3D.new()
	root.name = "Vulture"
	var body := _node("vulture", "body", root, mat, "Body")
	body.position.y = 0.3
	for s in ["L", "R"]:
		var w := _node("vulture", "wing" + s, body, mat, "Wing" + s)
		_node("vulture", "outer" + s, w, mat, "Outer")
	root.scale = Vector3.ONE * 1.25
	return root

static func _drone(kind: String, seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var v := rng.randi() % 3
	var mat := _mat("%s%d" % [kind, v], func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/hull.gdshader")
		m.set_shader_parameter("grunge", load("res://tex/grunge.webp"))
		m.set_shader_parameter("tint", [Vector3(1, 1, 1), Vector3(1.2, 1.02, 0.8), Vector3(0.75, 0.8, 0.9)][v])
		return m)
	var root := Node3D.new()
	root.name = "Drone"
	var h := Hover.new()
	h.name = "Hover"
	root.add_child(h)
	var d := data(kind)
	for k: String in d:
		if k == "muzzle":
			var mz := Node3D.new()
			mz.name = "Muzzle"
			mz.position = d[k].at
			h.add_child(mz)
			continue
		var nd := _node(kind, k, h, mat)
		if k.begins_with("fan"):
			h.fans.append(nd)
	# the lamp it looks at you with
	var sp := SpotLight3D.new()
	sp.name = "Lamp"
	sp.position = Vector3(0, 0.02, 0.45)
	sp.rotation = Vector3(-0.12, PI, 0)
	sp.light_color = Color(1.0, 0.35, 0.25) if kind == "sentry" else Color(1.0, 0.86, 0.6)
	sp.light_energy = 1.6
	sp.spot_range = 11.0
	sp.spot_angle = 24.0
	sp.distance_fade_enabled = true
	sp.distance_fade_begin = 26.0
	h.add_child(sp)
	h.lamp = sp
	h.mat = mat
	h.high = 1.35 if kind == "sentry" else 1.5
	h.phase = rng.randf() * TAU
	h.position.y = h.high
	return root
