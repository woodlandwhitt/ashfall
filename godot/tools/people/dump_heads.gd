extends SceneTree
func _init():
	for g in ["male", "female"]:
		var r = load("res://chars/head_%s.glb" % g).instantiate()
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			var a = mi.mesh.surface_get_arrays(0)
			var tag = "eyes" if mi.name == "Eyes" else ("brows" if mi.name == "Eyebrows" or mi.name == "Face" else "body")
			var f = FileAccess.open("/home/claude/heads/q/%s_%s.bin" % [g, tag], FileAccess.WRITE)
			var v = a[0]; var n = a[1]; var uv = a[4]; var b = a[10]; var w = a[11]; var i = a[12]
			f.store_32(v.size()); f.store_32(i.size()); f.store_32(b.size() / v.size())
			f.store_buffer(v.to_byte_array()); f.store_buffer(n.to_byte_array()); f.store_buffer(uv.to_byte_array())
			f.store_buffer(PackedInt32Array(b).to_byte_array()); f.store_buffer(PackedFloat32Array(w).to_byte_array()); f.store_buffer(i.to_byte_array())
			print(g, " ", mi.name, " ", v.size(), " bones/v ", b.size() / v.size(), " skin ", mi.skin.get_bind_count(), " ", mi.skin.get_bind_name(0), " ", mi.skin.get_bind_name(1), " ", mi.transform)
	quit()
