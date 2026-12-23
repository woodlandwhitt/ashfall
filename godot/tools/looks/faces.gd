# People close up: heads in a row, then one of them making each shape of the mouth and face.
#   tools/looks/faces.tscn --out=FILE [--mode=heads|shapes|sun] [--id=m0]
extends Node3D
func _ready() -> void:
	var out := "/tmp/faces.png"
	var mode := "heads"
	var id := "f0"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--mode="): mode = a.substr(7)
		if a.begins_with("--id="): id = a.substr(5)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.36, 0.42)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.72)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 0.95
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.06
	we.environment = e
	add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.65, 0.75, 0)
	s.light_color = Color(1.0, 0.93, 0.84)
	s.light_energy = 2.3
	s.shadow_enabled = true
	add_child(s)
	RenderingServer.global_shader_parameter_set("gfx_detail", 3.0)
	var L: Array = []
	var skins := {"m0": "#c89b78", "m1": "#c99a7c", "m2": "#5e3d28", "m3": "#c4946a", "m4": "#8a5f42", "m5": "#d0a184", "m6": "#4a2f20", "f0": "#d3a488", "f1": "#c89a7e", "f2": "#5a3a27", "f3": "#cfa27c", "f4": "#8f6246", "f5": "#d5a78a"}
	if mode == "heads":
		for k in skins: L.append([k, {}])
	else:
		for sh in ["", "jaw", "wide", "round", "press", "upper", "lower", "funnel", "smile", "sad", "blink", "squint", "wideeye", "raise", "inner", "frown"]: L.append([id, {sh: 1.0}])
	if mode == "close":
		L = []
		for k in ["m0", "f0", "m2", "f3", "m1", "f1", "m4", "f5"].slice(4 if id == "b" else 0, 8 if id == "b" else 4): L.append([k, {}])
	var cols := 5 if mode == "heads" else 4
	if mode == "shapes": L = L.slice(0, 12)
	var hairs := [Color(0.08, 0.06, 0.05), Color(0.3, 0.18, 0.1), Color(0.45, 0.42, 0.4), Color(0.5, 0.36, 0.2)]
	for i in L.size():
		var fem: bool = L[i][0].begins_with("f")
		var sk := Humanoid.npc_colors({"skin": skins[L[i][0]]})[1] as Color
		var m := Humanoid.build("Female_Peasant" if fem else "Male_Peasant", Color(0.6, 0.55, 0.45), sk, true, {"nohood": true, "acc": ["none"], "face": L[i][0], "grime": 0.35})
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 7 + 3 if mode == "heads" else 5
		Humanoid.face(m, rng, hairs[(i * 3) % 4 if mode != "shapes" else 1], false)
		if mode == "heads" and i % 3 != 1:
			Humanoid.add_hair(m, (["Hair_Bob", "Hair_Long", "Hair_SlickBack"] if fem else ["Hair_Buzzed", "Hair_SlickBack", "Hair_Buzzed"])[i % 3], hairs[(i * 3) % 4])
		if OS.get_cmdline_user_args().has("--hats"):
			var hk: String = ["wide", "cap", "helmet", "sheriff", "fedora", "flatcap", "bowler", "cloche"][(i + (4 if id == "b" else 0)) % 8]
			Humanoid.add_hair(m, "Hair_Bob" if fem else "Hair_SlickBack", hairs[i % 4], hk)
			Humanoid.add_hat(m, hk, [Color(0.42, 0.3, 0.18), Color(0.25, 0.28, 0.42), Color(0.35, 0.37, 0.36), Color(0.3, 0.2, 0.13)][i % 4])
		add_child(m)
		(m.get_node("AnimationPlayer") as AnimationPlayer).play("Idle")
		(m.get_node("AnimationPlayer") as AnimationPlayer).seek(0.2, true)
		(m.get_node("AnimationPlayer") as AnimationPlayer).pause()
		m.position = Vector3((i % cols) * 0.36, -(i / cols) * 0.42 - (0.0 if not fem else -0.045), 0)
		m.rotation.y = [-0.25, 0.35, 0.0, 0.6, -0.5][i % 5] if mode == "heads" else 0.35
		var h := m.find_child("HeadHD", true, false) as MeshInstance3D
		if OS.get_cmdline_user_args().has("--nolod"): h.lod_bias = 128.0
		if mode == "close":
			m.rotation.y = [0.0, 0.0, 0.3, -0.3][i]
			h.set_blend_shape_value(h.find_blend_shape_by_name("press"), 0.3)
		for sh in L[i][1]:
			var bi := h.find_blend_shape_by_name(sh) if sh != "" else -1
			if bi >= 0:
				h.set_blend_shape_value(bi, 1.0 if sh != "jaw" else 0.6)
		# (only the head and shoulders)
		var l := Label3D.new()
		l.text = L[i][0] if mode != "shapes" else String(L[i][1].keys()[0])
		l.pixel_size = 0.0008
		l.position = Vector3((i % cols) * 0.36, 1.505 - (i / cols) * 0.42, 0.3)
		add_child(l)
	var rows := ceilf(L.size() / float(cols))
	# each row stands behind and below the last one's shoulders: a camera a long way off sees them flat
	for c in get_children():
		if c is Node3D and c.has_node("AnimationPlayer"):
			c.position.z = c.position.y * -1.6
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.42 * rows if mode == "heads" else 1.0
	cam.position = Vector3(0.36 * (cols - 1) * 0.5, 1.665 - 0.42 * (rows - 1.0) * 0.5, 12)
	cam.far = 30
	cam.current = true
	if mode == "close":
		cam.size = 0.27
		cam.position = Vector3(0.36, 1.655, 12)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--zoom="):
				var zv := a.substr(7).split(",")
				cam.size = float(zv[0])
				cam.position = Vector3(float(zv[1]), float(zv[2]), 12)
		for c in get_children():
			if c is Node3D and c.has_node("AnimationPlayer"):
				c.position.x *= 0.24 / 0.36
				c.position.z = 0.0
			if c is Label3D: c.visible = false
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
