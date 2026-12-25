# Build 111: tools/people/mkthings.py's scorpion, vulture and drones, piece by piece (chars/things/*.hd).
#   Godot --headless --path . --script tools/people/things_to_res.gd -- DIR name ...
extends SceneTree
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for k in range(1, args.size()):
		var n := args[k]
		var J: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0] + "/%s.json" % n))
		var f := FileAccess.open(args[0] + "/%s.bin" % n, FileAccess.READ)
		var out := {}
		for p in J:
			var d := {"at": Vector3(p[1][0], p[1][1], p[1][2])}
			for w in 2:
				var nv := int(p[2 + w * 2])
				if nv == 0:
					continue
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
				a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
				a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
				var fl := 0
				if w == 0:
					a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(nv * 16).to_float32_array()
					fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
					if p.size() > 6:          # (wood: the bark's own place on it, in place of how rough)
						a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
					else:
						var r := f.get_buffer(nv * 4).to_float32_array()
						var u := PackedVector2Array()
						u.resize(nv)
						for i in nv:
							u[i] = Vector2(r[i], 0.0)
						a[Mesh.ARRAY_TEX_UV] = u
				else:
					a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
				a[Mesh.ARRAY_INDEX] = f.get_buffer(int(p[3 + w * 2]) * 4).to_int32_array()
				var im := ImporterMesh.new()
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", fl)
				if w == 0:
					im.generate_lods(25.0, 60.0, [])
				d["skin" if w == 0 else "cards"] = im.get_mesh().get("_surfaces")
			out[p[0]] = d
		var raw := var_to_bytes(out)
		var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
		DirAccess.make_dir_recursive_absolute("res://chars/things")
		var o := FileAccess.open("res://chars/things/%s.hd" % n, FileAccess.WRITE)
		o.store_32(raw.size())
		o.store_buffer(z)
		o.close()
		print("THING ", n, " ", out.keys(), " ", z.size() / 1024, "k")
	quit()
