# Lists, without writing anything, every mesh of a chunk file with triangles inside a box (world x0 x1 z0 z1, higher
# than y_min), with the picked vertices' bounds:  godot --headless --path . -s tools/settle/find.gd -- c_6_9 -95.5 -84.5 113.5 124.5 -6.3
extends SceneTree
func _init():
	var a := OS.get_cmdline_user_args()
	var n: Node3D = (load("res://data/world/%s.glb" % a[0]) as PackedScene).instantiate()
	var x0 := float(a[1]); var x1 := float(a[2]); var z0 := float(a[3]); var z1 := float(a[4]); var ymin := float(a[5])
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var t := Transform3D.IDENTITY
		var x: Node = mi
		while x != null and x != n:
			t = (x as Node3D).transform * t
			x = x.get_parent()
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var I = arr[Mesh.ARRAY_INDEX]
			var picked := {}
			var ab := AABB()
			for ti in range(0, I.size(), 3):
				var ok := true
				for k in 3:
					var p: Vector3 = t * V[I[ti + k]]
					if p.x < x0 or p.x > x1 or p.z < z0 or p.z > z1 or p.y < ymin:
						ok = false
				if ok:
					for k in 3:
						var p2: Vector3 = t * V[I[ti + k]]
						ab = AABB(p2, Vector3.ZERO) if picked.is_empty() else ab.expand(p2)
						picked[int(I[ti + k])] = true
			if not picked.is_empty():
				print("FIND ", n.get_path_to(mi), "#", si, " verts ", picked.size(), " of ", V.size(), " box ", ab.position.snappedf(0.1), " size ", ab.size.snappedf(0.1), " mat ", mi.mesh.surface_get_material(si).resource_name if mi.mesh.surface_get_material(si) else "")
	quit()
