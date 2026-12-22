# Guns in hand, away from the game (not part of it): the view from your eye at a phone's shape, and round both hands.
#   godot --path . --resolution 1158x540 res://tools/handlab.tscn -- --out=DIR [--ids=a,b] [--views] [--dump] [--gripfile=..]
# --reload: eight moments of the reload.
# --dump writes DIR/ID.json: the gun's triangles and both hands' bones in the camera's space, for tools/hold/grasp.py
extends Node3D

func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--" + k + "="):
			return String(a).substr(k.length() + 3)
	return d

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.70, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-35), 0)
	sun.light_energy = 1.1
	add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.45, 0.40, 0.30)
	fl.material_override = fm
	add_child(fl)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.62, 0)
	cam.near = 0.03
	var P: Script = load("res://scripts/player.gd")
	var asp := 1158.0 / 540.0
	cam.fov = minf(75.0, rad_to_deg(2.0 * atan(tan(deg_to_rad(P.WIDE_FOV * 0.5)) / asp)))
	add_child(cam)
	cam.current = true
	var gunn := Node3D.new()
	cam.add_child(gunn)
	gunn.scale = Vector3.ONE * (tan(deg_to_rad(37.5)) / tan(deg_to_rad(cam.fov * 0.5)))
	print("LAB fov %.2f vk %.3f" % [cam.fov, gunn.scale.x])
	var sc := Camera3D.new()
	sc.near = 0.01
	sc.fov = 42.0
	add_child(sc)
	var out := arg("out", "/tmp/hl")
	DirAccess.make_dir_recursive_absolute(out)
	var ids: Array = []
	if arg("ids") != "":
		ids = Array(arg("ids").split(","))
	else:
		for k in Game.DB.items:
			var it: Dictionary = Game.DB.items[k]
			if String(it.get("t", "")) == "weapon" and String(it.get("kind", "")) != "melee":
				ids.append(String(k))
		ids.sort()
	for id in ids:
		var mdl: Array = P.model_for(id)
		if mdl.is_empty():
			continue
		Game.weapon = id
		var gf: Dictionary = mdl[2]
		gf["id"] = id
		var vm := Viewmodel.new()
		gunn.add_child(vm)
		vm.setup(load(mdl[0]), mdl[1], gf)
		for i in 5:
			await get_tree().process_frame
		if OS.get_cmdline_user_args().has("--dump"):
			_dump(vm, gunn, out + "/" + id + ".json", id)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "/a_" + id + ".png")
			if OS.get_cmdline_user_args().has("--views"):
				var sk := vm.skel
				var hr: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("middle_01_r")).origin
				var hl: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("middle_01_l")).origin
				var c := (hr + hl) * 0.5
				for v in [["b", Vector3(-1.0, 0.1, 0.1), c, 0.95], ["c", Vector3(0.9, 0.0, 0.25), c, 0.95], ["d", Vector3(-0.35, -1.0, 0.1), c, 0.95], ["e", Vector3(-0.8, 0.5, 0.4), hl, 0.42], ["f", Vector3(-0.8, 0.35, 0.6), hr, 0.42]]:
					sc.global_position = (v[2] as Vector3) + (v[1] as Vector3).normalized() * float(v[3])
					sc.look_at(v[2], Vector3.UP if absf((v[1] as Vector3).normalized().y) < 0.9 else Vector3.FORWARD)
					sc.current = true
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(out + "/%s_%s.png" % [v[0], id])
				cam.current = true
		if OS.get_cmdline_user_args().has("--reload"):
			vm.reload(1.0)
			if vm.rl_tw:
				vm.rl_tw.kill()
			for t in [0.05, 0.16, 0.27, 0.45, 0.62, 0.7, 0.86, 0.95]:
				vm._rl(t)
				await get_tree().process_frame
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out + "/r%02d_%s.png" % [int(t * 100), id])
			vm._rl_end()
		vm.queue_free()
		await get_tree().process_frame
	print("LAB done %d" % ids.size())
	get_tree().quit()

func _m(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, t.origin.x, t.origin.y, t.origin.z]

func _dump(vm: Viewmodel, gunn: Node3D, path: String, id: String) -> void:
	# (everything in the arms' own space: the camera's, before the view's scale)
	var inv: Transform3D = vm.global_transform.affine_inverse()
	var tris: Array = []
	for mi in vm.gun.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var xf := inv * m.global_transform
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := ix.size() if not ix.is_empty() else vs.size()
			for k in n:
				var p := xf * vs[ix[k] if not ix.is_empty() else k]
				tris.append_array([snappedf(p.x, 1e-5), snappedf(p.y, 1e-5), snappedf(p.z, 1e-5)])
	var sk := vm.skel
	var bones := {}
	for i in sk.get_bone_count():
		var nm := String(sk.get_bone_name(i))
		var pi := sk.get_bone_parent(i)
		bones[nm] = {"p": String(sk.get_bone_name(pi)) if pi >= 0 else "", "rest": _m(sk.get_bone_rest(i)), "pose": _m(inv * sk.global_transform * sk.get_bone_global_pose(i))}
	var d := {"id": id, "long": vm.l_long, "tris": tris, "bones": bones,
		"grip": _v(inv * vm.gun.to_global(vm.grip_g)), "muzzle": _v(inv * vm.muzzle.global_position),
		"guard": _v(inv * vm.gun.to_global(Humanoid.guard_fit(vm.gun_bb, _fit(id), _gf(id)))),
		"rt": _m(inv * vm.r_tgt.global_transform), "lt": _m(inv * vm.guard_t.global_transform), "skel": _m(inv * sk.global_transform)}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))

func _fit(id: String) -> Basis:
	return (load("res://scripts/player.gd").model_for(id) as Array)[1]

func _gf(id: String) -> Dictionary:
	return (load("res://scripts/player.gd").model_for(id) as Array)[2]

func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
