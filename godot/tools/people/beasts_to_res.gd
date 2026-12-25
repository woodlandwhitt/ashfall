# Build 111: tools/people/mkbeasts.py's animals, made into meshes with their levels of detail (chars/fauna/*.hd).
#   Godot --headless --path . --script tools/people/beasts_to_res.gd -- DIR name:triangles ...
extends "res://tools/people/monsters_to_res.gd"
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for k in range(1, args.size()):
		var n := args[k].get_slice(":", 0)
		var J: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0] + "/%s.json" % n))
		var f := FileAccess.open(args[0] + "/%s.bin" % n, FileAccess.READ)
		var out := {}
		for part in J:
			var nv := int(part[1])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
			var fl := 0
			if part[0] == "skin":
				a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(nv * 16).to_float32_array()
				fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
				var r := f.get_buffer(nv * 4).to_float32_array()
				var u := PackedVector2Array()
				u.resize(nv)
				for i in nv:
					u[i] = Vector2(r[i], 0.0)
				a[Mesh.ARRAY_TEX_UV] = u
			else:
				a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array()
			a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array()
			a[Mesh.ARRAY_INDEX] = f.get_buffer(int(part[2]) * 4).to_int32_array()
			var im := ImporterMesh.new()
			if part[0] == "skin":
				a = _slim(a, int(args[k].get_slice(":", 1)))
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, part[0], fl)
			if part[0] == "skin":
				im.generate_lods(25.0, 60.0, [])
			var m := im.get_mesh()
			out[part[0]] = m.get("_surfaces")
			print("BEAST ", n, " ", part[0], " triangles ", m.surface_get_array_index_len(0) / 3, " points ", m.surface_get_array_len(0))
		var raw := var_to_bytes(out)
		var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
		var o := FileAccess.open("res://chars/fauna/%s.hd" % n, FileAccess.WRITE)
		o.store_32(raw.size())
		o.store_buffer(z)
		o.close()
		print("BEAST ", n, " ", z.size() / 1024, "k")
	quit()
