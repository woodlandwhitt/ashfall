# Scanned plants (Poly Haven, CC0) photographed square on from the side, for the cards the scrub is made of (build 110).
extends Node3D
func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.62
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.2, 0.3, 0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.make_current()
	var info := {}
	for a in OS.get_cmdline_user_args():
		var bits := a.split(":")
		var nm := bits[0]
		var view := bits[1] if bits.size() > 1 else "side"
		var d := GLTFDocument.new()
		var s := GLTFState.new()
		if d.append_from_file("/home/claude/ph2/src/%s/%s.gltf" % [nm, nm], s) != OK:
			print("NO ", nm)
			continue
		var root := d.generate_scene(s)
		vp.add_child(root)
		var L := root.find_children("*", "MeshInstance3D", true, false)
		for m: MeshInstance3D in L:
			for i in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
				if mat:
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
					mat.metallic = 0.0
					if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
						mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						mat.alpha_scissor_threshold = 0.4
		var n := 0
		for m: MeshInstance3D in L:
			if n >= 9:
				break
			for q: MeshInstance3D in L:
				q.visible = q == m
			var bb := m.global_transform * m.get_aabb()
			var c := bb.get_center()
			var w: float = maxf(bb.size.x, bb.size.y if view == "side" else bb.size.z) * 1.03
			cam.size = w
			cam.far = 20.0
			if view == "side":
				cam.transform = Transform3D(Basis(), c + Vector3(0, 0, 6))
			else:
				cam.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), c + Vector3(0, 6, 0))
			for f in 3:
				await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			var fn := "%s_%s_%d" % [nm, view, n]
			img.save_png("res://out2/%s.png" % fn)
			info[fn] = [bb.size.x, bb.size.y, bb.size.z, w]
			n += 1
		print("BAKED ", nm, " ", n)
		root.free()
	var fa := FileAccess.open("res://out2/info.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(info))
	get_tree().quit()
