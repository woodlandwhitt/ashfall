# Build 111: tools/people/mkmonsters.py's bodies, made into meshes with their levels of detail (chars/monsters/*.hd).
#   Godot --headless --path . --script tools/people/monsters_to_res.gd -- DIR name:triangles ...
extends SceneTree
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for k in range(1, args.size()):
		var n := args[k].get_slice(":", 0)
		var most := int(args[k].get_slice(":", 1))
		var J: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0] + "/%s.json" % n))
		var f := FileAccess.open(args[0] + "/%s.bin" % n, FileAccess.READ)
		var im := ImporterMesh.new()
		var bits := []          # (eyes and teeth in one)
		var names := []
		for part in J:
			var nv := int(part[1])
			var ni := int(part[2])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array()
			a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array()
			var ao := f.get_buffer(nv * 4).to_float32_array()
			a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
			if part[0] in ["eyes", "teeth"]:
				var c := PackedColorArray()
				c.resize(nv)
				for i in nv:
					var s: float = 0.45 + 0.55 * ao[i]
					c[i] = Color(0.62, 0.62, 0.56, 1.0) if part[0] == "eyes" else Color(0.34 * s, 0.26 * s, 0.15 * s, 0.0)
				a[Mesh.ARRAY_COLOR] = c
				if bits.is_empty():
					bits = a
				else:
					var b0: int = bits[Mesh.ARRAY_VERTEX].size()
					for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_COLOR]:
						bits[q].append_array(a[q])
					for i in a[Mesh.ARRAY_INDEX]:
						bits[Mesh.ARRAY_INDEX].append(i + b0)
				continue
			if part[0] == "skin":
				# the bumps need to know which way the picture runs
				var st := SurfaceTool.new()
				st.create_from_arrays(a)
				st.generate_tangents()
				a = st.commit_to_arrays()
				a = _slim(a, most)
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, part[0], 0)
			names.append(part[0])
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, bits, [], {}, null, "bits", 0)
		names.append("bits")
		im.generate_lods(25.0, 60.0, [])
		var m := im.get_mesh()
		var raw := var_to_bytes({"s": m.get("_surfaces"), "n": names})
		var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
		var o := FileAccess.open("res://chars/monsters/%s.hd" % n, FileAccess.WRITE)
		o.store_32(raw.size())
		o.store_buffer(z)
		o.close()
		var t := 0
		for s in m.get_surface_count():
			t += m.surface_get_array_index_len(s) / 3
		print("MONSTER ", n, " ", names, " triangles ", t, " lods ", im.get_surface_lod_count(0), " ", z.size() / 1024, "k")
	quit()

# a body's points brought down to what a phone should draw up close: most of them are in the fingers, toes and ears
func _slim(a: Array, most: int) -> Array:
	if a[Mesh.ARRAY_INDEX].size() / 3 <= most:
		return a
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", 0)
	im.generate_lods(25.0, 60.0, [])
	var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		var ix := im.get_surface_lod_indices(0, l)
		print("   lod ", l, " ", ix.size() / 3, " off by ", im.get_surface_lod_size(0, l))
		best = ix
		if ix.size() / 3 <= most:
			break
	# (the points nothing uses any more are left out)
	var map := {}
	var keep := PackedInt32Array()
	var ni := PackedInt32Array()
	for i in best:
		if not map.has(i):
			map[i] = keep.size()
			keep.append(i)
		ni.append(map[i])
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	var nv: int = a[Mesh.ARRAY_VERTEX].size()
	for q in Mesh.ARRAY_MAX:
		if a[q] == null or q == Mesh.ARRAY_INDEX:
			continue
		var w: int = a[q].size() / nv
		var d = a[q].duplicate()
		d.resize(keep.size() * w)
		for i in keep.size():
			for j in w:
				d[i * w + j] = a[q][keep[i] * w + j]
		o[q] = d
	o[Mesh.ARRAY_INDEX] = ni
	return o
