# Everybody's hats, as the game puts them on (build 107): --set=dream|valley|enemy --turn=yaw --out=FILE
extends Node3D
func _ready() -> void:
	var A := {"set": "dream", "turn": "0.5", "out": "/tmp/hats.png"}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--").split("=")
		if s.size() > 1:
			A[s[0]] = s[1]
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.46, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.72)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.7, 0)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	add_child(sun)
	RenderingServer.global_shader_parameter_set("gfx_detail", 3.0)
	var L: Array = []
	match String(A.set):
		"dream":
			var i := 0
			for k in ["fedora", "bowler", "boater", "flatcap", "cap", "flatcap"]:
				L.append([k, DreamLife.townsfolk({"fem": false, "hat": k}, 11 + i * 7)])
				i += 1
			for s in 6:
				L.append(["cloche", DreamLife.townsfolk({"fem": true, "hat": ["cloche", "cloche", "sunhat", "cloche", "sunhat", "cloche"][s]}, 40 + s * 13)])
		"valley":
			var i := 0
			for k in ["wide", "sheriff", "cap", "helmet", "wide", "cap"]:
				for f in 2:
					L.append(["%s %s" % [k, "w" if f else "m"], Humanoid.person({"fem": f == 1, "hat": k, "body": "#6a5a48", "skin": "#c89b78"}, 5 + i * 17)])
					i += 1
		"enemy":
			var E := preload("res://scripts/enemy.gd")
			var n := 0
			for t in ["raider", "jackal", "marauder", "heavy", "sniper", "hunter", "hillfolk", "warlord", "raider", "tollking", "pyro", "hired"]:
				if not E.PEOPLE.has(t):
					continue
				for s in 40:
					var m := Humanoid.enemy_person(t, E.PEOPLE[t], n * 41 + s)
					if m.find_child("Hat", true, false):
						L.append([t, m])
						break
					m.free()
				n += 1
	for i in L.size():
		var m: Node3D = L[i][1]
		add_child(m)
		var ap := m.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if ap:
			ap.play("Idle")
			ap.seek(0.2, true)
		var h := 1.68 * m.scale.y
		m.position = Vector3((i % 6 - 2.5) * 0.62, -(i / 6) * 0.66 - h, 0)
		m.rotation.y = float(A.turn)
		var l := Label3D.new()
		l.text = L[i][0]
		l.pixel_size = 0.0012
		l.position = Vector3((i % 6 - 2.5) * 0.62, -(i / 6) * 0.66 + 0.29, 0.6)
		add_child(l)
		# (the next row's shoulders would be in front of this one's: each only from the chest up)
	var c := Camera3D.new()
	c.fov = 24
	add_child(c)
	c.look_at_from_position(Vector3(0, -0.2, 5.2), Vector3(0, -0.33, 0))
	for i in 10:
		await get_tree().process_frame
	# rows one at a time, so nobody's body hides the row below
	var W := get_viewport().get_visible_rect().size
	var big: Image = null
	for r in 2:
		for i in L.size():
			L[i][1].visible = i / 6 == r
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		if big == null:
			big = im
		else:
			big.blit_rect(im, Rect2i(0, int(W.y * 0.5), int(W.x), int(W.y * 0.5)), Vector2i(0, int(W.y * 0.5)))
	big.save_png(String(A.out))
	get_tree().quit()
