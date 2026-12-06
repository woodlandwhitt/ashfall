# Hat lab (build 37): people in hats, close up, to check nothing pokes through (not part of the game).
extends Node3D
func _ready():
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.5, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.66, 0.6)
	env.ambient_light_energy = 0.9
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40), deg_to_rad(-160), 0)
	add_child(sun)
	var looks := [
		{"fem": true, "body": "#4a4a3a", "skin": "#a8724c", "hat": "wide", "coat": "#3a3a2a"},
		{"fem": true, "body": "#6a4a3a", "skin": "#d8a884", "hat": "cap"},
		{"fem": false, "body": "#3a3a4a", "skin": "#e0ac88", "hat": "cap"},
		{"fem": false, "body": "#5a4a2a", "skin": "#4a2e20", "hat": "wide"},
		{"fem": true, "body": "#5a3a3a", "skin": "#d8a884", "hat": "wide"},
		{"fem": true, "body": "#3a4a5a", "skin": "#d8b08a", "hat": "cap"},
	]
	for i in looks.size():
		var h := Humanoid.person(looks[i], 11 + i * 7)
		h.position = Vector3(-2.0 + (i % 3) * 2.0, 0 if i < 3 else 0, -0.0 if i < 3 else -2.6)
		add_child(h)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.75, 2.2)
	cam.rotation.x = -0.1
	cam.fov = 60
	add_child(cam)
	cam.current = true
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
