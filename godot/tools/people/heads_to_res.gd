# Build 105: tools/people/mkheads.py's heads, made into meshes with their levels of detail (chars/heads/*.hd).
#   Godot --headless --path . --script tools/people/heads_to_res.gd -- DIR
extends SceneTree
func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/heads.json"))
	var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	for n in J.heads:
		var f := FileAccess.open(dir + "/%s.bin" % n, FileAccess.READ)
		var nv := f.get_32()
		var ni := f.get_32()
		var ns := f.get_32()
		var v3 := func() -> PackedVector3Array:
			return f.get_buffer(nv * 12).to_vector3_array()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v3.call()
		a[Mesh.ARRAY_NORMAL] = v3.call()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
		var part := f.get_buffer(nv * 4).to_float32_array()
		var ao := f.get_buffer(nv * 4).to_float32_array()
		var c := PackedColorArray()
		c.resize(nv)
		for i in nv:
			c[i] = Color(part[i], ao[i], 0, 1)
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array()
		var idx := f.get_buffer(ni * 4).to_int32_array()
		var bl: Array[Array] = []
		for s in ns:
			var dv: PackedVector3Array = v3.call()
			var dn: PackedVector3Array = v3.call()
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			for i in nv:
				dv[i] += a[Mesh.ARRAY_VERTEX][i]
				dn[i] = (dn[i] + a[Mesh.ARRAY_NORMAL][i]).normalized()
			b[Mesh.ARRAY_VERTEX] = dv
			b[Mesh.ARRAY_NORMAL] = dn
			bl.append(b)
		var im := ImporterMesh.new()
		for s in J.shapes:
			im.add_blend_shape(s)
		im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
		# the lashes apart: they're cut out hair by hair, and nothing else on the head needs cutting
		var head := PackedInt32Array()
		var lash := PackedInt32Array()
		for t in range(0, ni, 3):
			var l := absf(part[idx[t]] * 8.0 - 4.0) < 0.1
			for k in 3:
				(lash if l else head).append(idx[t + k])
		for ix in [head, lash]:
			var aa := a.duplicate()
			aa[Mesh.ARRAY_INDEX] = ix
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, aa, bl, {}, null, "head" if ix == head else "lash", 0)
		im.generate_lods(25.0, 60.0, [])
		var m := im.get_mesh()
		# (kept whole and pressed in one piece: most points don't move in most shapes, which a resource, pressed a page at
		# a time, never notices. 3.3 MB a head came to a fifth of that)
		var d := {"s": m.get("_surfaces"), "b": Array(J.shapes), "cut": J.heads[n].cut, "old": J.heads[n].old, "mouth": J.heads[n].mouth}
		var raw := var_to_bytes(d)
		var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
		var o := FileAccess.open("res://chars/heads/%s.hd" % n, FileAccess.WRITE)
		o.store_32(raw.size())
		o.store_buffer(z)
		o.close()
		print(n, " shapes ", m.get_blend_shape_count(), " surfaces ", m.get_surface_count(), " lods ", im.get_surface_lod_count(0), " ", raw.size() / 1024, "k -> ", z.size() / 1024, "k")
	quit()
