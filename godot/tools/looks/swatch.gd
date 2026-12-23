# Every building material on a block, in sunlight, with a strip of ground: a quick look at a shader, and whether it
# compiles, without loading the world. Run tools/looks/swatch.tscn with --out=FILE [--keys=a,b,c]
extends Node3D
func _ready() -> void:
	var out := "/tmp/swatch.png"
	var keys: Array = ["plank", "plank_v", "plank_dk", "floor_wood", "door_wood", "door_panel", "door_steel", "door_rib", "tin", "tin_red", "tin_teal", "canvas", "hide", "log", "burnt", "brick", "brick_tan", "brick_dark", "stone", "cream", "asphalt", "pavement", "facade", "concrete", "concrete_dk", "floor_conc", "plaster", "plaster_old", "paint", "tiles_white", "tiles_floor", "wallpaper", "tread", "shingle", "hbark", "metal", "army", "red", "rust", "steel_blue"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--keys="): keys = Array(a.substr(7).split(","))
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.6, 0.72)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.72)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.7, 0.6, 0)
	s.light_energy = 2.2
	s.shadow_enabled = true
	add_child(s)
	RenderingServer.global_shader_parameter_set("gfx_detail", 3.0)
	var cols := 8
	for i in keys.size():
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(2.4, 2.4, 1.0)
		mi.mesh = b
		mi.material_override = Frontier._mat(keys[i])
		mi.position = Vector3((i % cols) * 2.7, -(i / cols) * 2.9, 0)
		add_child(mi)
		var l := Label3D.new()
		l.text = keys[i]
		l.pixel_size = 0.008
		l.font_size = 40
		l.position = mi.position + Vector3(0, -1.32, 0.7)
		add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.9 * ceilf(keys.size() / float(cols)) + 0.4
	cam.position = Vector3(2.7 * (cols - 1) * 0.5, -2.9 * (ceilf(keys.size() / float(cols)) - 1.0) * 0.5 + 0.0, 12)
	cam.current = true
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
