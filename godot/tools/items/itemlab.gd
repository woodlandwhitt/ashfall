# Pictures of the item models (item_kit.gd, item_hd.gd, item_models.gd), a few to a sheet, on dirt in low sun.
#   godot --path . res://tools/items/itemlab.tscn -- --out=DIR [--ids=a,b,c] [--cols=6] [--rows=4] [--boxes]
extends Node3D

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.45, 0.38)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.66, 0.75)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.7, 0)
	sun.light_color = Color(1.0, 0.9, 0.74)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load("res://tex/dirt.webp")
	fm.albedo_color = Color(0.75, 0.68, 0.58)
	fm.uv1_scale = Vector3(9, 9, 1)
	fl.material_override = fm
	add_child(fl)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	var ids: Array = Array(String(args.get("ids", "")).split(",", false))
	var boxes := args.has("boxes")
	if boxes:
		ids = ItemHD.BOXES.keys()
	elif ids.is_empty():
		for k in Game.DB.items:
			if not String(Game.DB.items[k].get("t", "")) in ["weapon"] and not String(k).begins_with("d23_"):
				ids.append(k)
	var cols := int(args.get("cols", "6"))
	var rows := int(args.get("rows", "4"))
	var gap := 1.0 if boxes else float(args.get("gap", "0.34"))
	cam.position = Vector3(0, 1.0, 1.35).normalized() * maxf(gap * cols * 1.25 / 0.70, gap * rows * 1.75)
	cam.look_at(Vector3(0, 0.0, gap * 0.35))
	var dir := String(args.get("out", "/tmp/p/items"))
	DirAccess.make_dir_recursive_absolute(dir)
	var page := 0
	var i := 0
	var tris := 0
	while i < ids.size():
		var hold := Node3D.new()
		add_child(hold)
		for q in cols * rows:
			if i >= ids.size():
				break
			var n: Node3D = ItemModels.container(ids[i], q) if boxes else ItemModels.build(ids[i], q)
			n.position = Vector3((q % cols - (cols - 1) * 0.5) * gap * 1.25, 0, (q / cols - (rows - 1) * 0.5) * gap)
			n.rotation.y = 0.35 if not args.has("yaw") else float(args.yaw)
			hold.add_child(n)
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).visibility_range_end = 0.0
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
			var l := Label3D.new()
			l.text = ids[i]
			l.pixel_size = 0.00055 * gap / 0.34
			l.font_size = 36
			l.position = n.position + Vector3(0, 0.002, gap * 0.42)
			l.rotation.x = -PI * 0.5
			hold.add_child(l)
			i += 1
		for f in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [dir, page])
		page += 1
		hold.free()
	print("ITEMLAB %d things on %d sheets, %d triangles each on average" % [ids.size(), page, tris / maxi(1, ids.size())])
	get_tree().quit()
