# Poly Haven's photoscanned models (props/ph, CC0; build 106, Ian: "utilize polyhaven textures and assets and models").
# tools/scans/polyhaven.py makes them light; scan.gdshader makes them old. bake() gives one mesh, its parts put
# together and turned as asked, so a thing is one draw and can stand in for the shape that was there: the loose drums,
# crates, tins and tyres (havoc.gd), what loot lies in and some of what lies about (item_models.gd), the long tools
# and the machete in your hands (melee_kit.gd), and what stands about the wastes (furniture.gd, flora).
class_name Scans

const DIR := "res://props/ph/"
static var _mats := {}
static var _kept := {}

# all of them read while the loading screen's up, so the first drum you come to isn't a hitch. (Not on another thread:
# a loading thread waits on the main one to hand its pictures to the renderer, and now and then the two waited on each
# other for good)
static var _ps := {}
static var _warm := false
static func warm() -> void:
	if _warm:
		return
	_warm = true
	var t0 := Time.get_ticks_msec()
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".glb"):
			_scene(f.get_basename())
	print("SCANS %d read in %d ms" % [_ps.size(), Time.get_ticks_msec() - t0])

static func _scene(n: String) -> PackedScene:
	if not _ps.has(n):
		_ps[n] = load(DIR + n + ".glb")
	return _ps[n]

# one that's a single piece, as it was brought in (it has its own simpler shapes for far off)
static func whole(n: String, o := {}) -> MeshInstance3D:
	var key := "w" + n
	if not _kept.has(key):
		var r := _scene(n).instantiate()
		_kept[key] = (r.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		r.free()
	var mi := MeshInstance3D.new()
	mi.mesh = _kept[key]
	mi.material_override = mat(mi.mesh.surface_get_material(0), o)
	return mi

static func has(n: String) -> bool:
	return ResourceLoader.exists(DIR + n + ".glb")

# o: tint, fade, grime, dust, rust, paint, paint_y (scan.gdshader)
static func mat(src: Material, o: Dictionary) -> ShaderMaterial:
	var k := str(src.get_instance_id()) + str(o)
	if not _mats.has(k):
		var b := src as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/scan.gdshader")
		m.set_shader_parameter("t_d", b.albedo_texture)
		m.set_shader_parameter("t_n", b.normal_texture)
		m.set_shader_parameter("t_o", b.metallic_texture if b.metallic_texture else b.roughness_texture)
		for q in o:
			m.set_shader_parameter(q, o[q])
		_mats[k] = m
	return _mats[k]

# only: the parts to take, by how their names begin (all if empty); not_: parts to leave out, by a word in the name
static func bake(n: String, xf := Transform3D.IDENTITY, o := {}, only := "", not_: Array = []) -> ArrayMesh:
	var key := n + str(xf) + str(o) + only + str(not_)
	if _kept.has(key):
		return _kept[key]
	var r := _scene(n).instantiate() as Node3D
	var S := {}
	var textured := {}
	for c in r.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var nm := String(mi.name)
		if (only != "" and not nm.begins_with(only)) or not_.any(func(w): return String(w) in nm):
			continue
		var t := Transform3D.IDENTITY
		var x: Node = mi
		while x != null and x is Node3D:
			t = (x as Node3D).transform * t
			x = x.get_parent()
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if not S.has(m):
				S[m] = SurfaceTool.new()
			# Trim and other untextured parts have no UVs to build a tangent
			# space from. Retain their source material when batching.
			if mi.mesh is ArrayMesh:
				var fmt := (mi.mesh as ArrayMesh).surface_get_format(i)
				if not (fmt & Mesh.ARRAY_FORMAT_TEX_UV) or not (fmt & Mesh.ARRAY_FORMAT_NORMAL):
					textured[m] = false
			(S[m] as SurfaceTool).append_from(mi.mesh, i, xf * t)
	r.free()
	var am := ArrayMesh.new()
	for m in S:
		var st: SurfaceTool = S[m]
		var mapped: bool = m is BaseMaterial3D and textured.get(m, true)
		if mapped:
			st.generate_tangents()
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mat(m, o) if mapped else m)
	_kept[key] = am
	return am

# the same, its foot on the ground and its middle over the point; long: this many metres along its longest side
static func stand(n: String, o := {}, long := 0.0, turn := Vector3.ZERO, only := "", not_: Array = []) -> ArrayMesh:
	var key := "s" + n + str(o) + str(long) + str(turn) + only + str(not_)
	if _kept.has(key):
		return _kept[key]
	var b := Transform3D(Basis.from_euler(turn), Vector3.ZERO)
	var ab := bake(n, b, o, only, not_).get_aabb()
	_kept.erase(n + str(b) + str(o) + only + str(not_))
	var k := long / maxf(ab.size.x, maxf(ab.size.y, ab.size.z)) if long > 0.0 else 1.0
	var c := ab.get_center() * k
	var am := bake(n, Transform3D(b.basis * k, Vector3(-c.x, -ab.position.y * k, -c.z)), o, only, not_)
	_kept[key] = am
	return am
