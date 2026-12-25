extends SceneTree
func _init():
	for g in ["Male_Peasant", "Female_Peasant"]:
		var r = load("res://chars/%s.gltf" % g).instantiate()
		var s: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
		var out := {"xf": var_to_str(s.transform), "parent": str(s.get_parent().name), "bones": []}
		for i in s.get_bone_count():
			var t := s.get_bone_global_rest(i)
			out.bones.append([s.get_bone_name(i), s.get_bone_parent(i), [t.origin.x, t.origin.y, t.origin.z], [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z]])
		var f := FileAccess.open("/home/claude/mon/skel_%s.json" % g, FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		print(g, " ", s.get_bone_count(), " ", s.transform, " ", r.find_children("*", "MeshInstance3D", true, false).map(func(m): return [m.name, m.skin.get_bind_count() if m.skin else 0, m.get_aabb()]))
	var lib = load("res://scripts/humanoid.gd").anim_library()
	var an: Animation = lib.get_animation("Idle")
	print(lib.get_animation_list().size(), " ", lib.get_animation_list())
	var ty := {}
	for i in an.get_track_count():
		var k = str(an.track_get_type(i)); ty[k] = ty.get(k, 0) + 1
	print(ty, " ", an.track_get_path(0), " ", an.track_get_path(1), " ", an.track_get_path(2))
	quit()
