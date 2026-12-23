extends Node3D
# --names=a,b --cols=8 --out=F : the scanned props in rows, a metre rule's worth of each scaled to its cell
func _ready() -> void:
	var A := {}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--").split("=")
		A[s[0]] = s[1] if s.size() > 1 else ""
	var N: Array = []
	if String(A.get("names", "")) != "":
		N = Array(String(A.names).split(","))
	else:
		for f in ResourceLoader.list_directory("res://props/ph"):
			if f.ends_with(".glb"):
				N.append(f.get_basename())
	var cols := int(A.get("cols", "9"))
	for i in N.size():
		var n := (load("res://props/ph/%s.glb" % N[i]) as PackedScene).instantiate() as Node3D
		add_child(n)
		var ab := AABB()
		var first := true
		var tr := 0
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			ab = b if first else ab.merge(b)
			first = false
			tr += (m as MeshInstance3D).mesh.get_faces().size() / 3
		print("SCAN %s lo %s size %s tris %d" % [N[i], ab.position.snapped(Vector3.ONE * 0.001), ab.size.snapped(Vector3.ONE * 0.001), tr])
		var k: float = 0.85 / maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
		n.scale = Vector3.ONE * k
		if A.has("rot"):
			n.rotation.y = float(A.rot)
		n.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.05, -(i / cols) * 1.05, 0) - n.basis * ab.get_center()
		var l := Label3D.new()
		l.text = N[i]
		l.pixel_size = 0.0016
		l.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.05, -(i / cols) * 1.05 - 0.49, 0.5)
		add_child(l)
	var rows := ceili(N.size() / float(cols))
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = rows * 1.05
	add_child(c)
	c.look_at_from_position(Vector3(0, -(rows - 1) * 0.525 + 3.0, 8), Vector3(0, -(rows - 1) * 0.525, 0))
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.8, 0.7, 0)
	s.light_energy = 1.6
	add_child(s)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.32, 0.34, 0.37)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.65, 0.7)
	we.environment.ambient_light_energy = 0.7
	we.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(we)
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(String(A.get("out", "/tmp/scans.png")))
	get_tree().quit()
