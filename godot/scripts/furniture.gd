# The photoscanned furniture (Poly Haven, CC0; props/*.glb): one catalogue for furnishing the town's rooms, Haven 12
# and Forge mode. Each piece comes with a collision box from its own bounds and sits on whatever it's placed on.
class_name Furniture

# id: [display name, group, solid]
const CAT := {
	"WoodenTable_01": ["Long table", "Tables", true], "WoodenTable_03": ["Work table", "Tables", true], "WoodenTable_02": ["Side table", "Tables", true],
	"CoffeeTable_01": ["Coffee table", "Tables", true], "modern_desk": ["Desk", "Tables", true], "ClassicConsole_01": ["Console table", "Tables", true],
	"ArmChair_01": ["Armchair", "Seats", true], "GreenChair_01": ["Green chair", "Seats", true], "SchoolChair_01": ["School chair", "Seats", true],
	"Rockingchair_01": ["Rocking chair", "Seats", true], "Sofa_01": ["Sofa", "Seats", true], "Ottoman_01": ["Ottoman", "Seats", true],
	"modern_bar_stool": ["Bar stool", "Seats", true], "BarberShopChair_01": ["Barber's chair", "Seats", true],
	"Shelf_01": ["Shelf", "Storage", true], "modern_bookshelf": ["Bookshelf", "Storage", true], "modern_wardrobe": ["Wardrobe", "Storage", true],
	"modern_sideboard": ["Sideboard", "Storage", true], "ClassicNightstand_01": ["Nightstand", "Storage", true], "treasure_chest": ["Old chest", "Storage", true],
	"Television_01": ["Television", "Clutter", false], "book_encyclopedia_set_01": ["Books", "Clutter", false], "chess_set": ["Chess set", "Clutter", false],
	"metal_jug": ["Metal jug", "Clutter", false], "jug_01": ["Clay jug", "Clutter", false], "brass_pot_01": ["Brass pot", "Clutter", false],
	"brass_pan_01": ["Pan", "Clutter", false], "carved_wooden_plate": ["Plate", "Clutter", false], "wooden_bowl_01": ["Bowl", "Clutter", false],
	"ceramic_pot": ["Planter", "Clutter", false], "ceramic_vase_02": ["Vase", "Clutter", false], "antique_ceramic_vase_01": ["Old vase", "Clutter", false],
	"Drill_01": ["Drill", "Clutter", false], "portable_searchlight": ["Flashlight", "Clutter", false],
	"dartboard": ["Dartboard", "Walls", false], "fancy_picture_frame_01": ["Picture", "Walls", false], "fancy_picture_frame_02": ["Portrait", "Walls", false],
	"wall_clock": ["Wall clock", "Walls", false], "vintage_telephone_wall_clock": ["Wall telephone", "Walls", false], "ornate_mirror_01": ["Mirror", "Walls", false],
	"industrial_wall_lamp": ["Wall lamp", "Lights", false], "caged_hanging_light": ["Caged light", "Lights", false], "hanging_industrial_lamp": ["Hanging lamp", "Lights", false],
	"lantern_chandelier_01": ["Chandelier", "Lights", false], "vintage_oil_lamp": ["Oil lamp", "Lights", false], "wooden_lantern_01": ["Lantern", "Lights", false],
	"Lantern_01": ["Small lantern", "Lights", false],
	# the wasteland kit (Quaternius and Kenney, CC0): junk that piles up in storerooms and workshops
	"k:q_Barrel": ["Barrel", "Junk", true], "k:s_barrel-open": ["Open barrel", "Junk", true], "k:s_box-large": ["Big crate", "Junk", true],
	"k:q_Pallet_Broken": ["Broken pallet", "Junk", false], "k:q_Wheels_Stack": ["Tyre stack", "Junk", true], "k:q_TrashBag_1": ["Rubbish bag", "Junk", false],
	"k:q_TrashBag_2": ["Rubbish bags", "Junk", false], "k:q_CinderBlock": ["Cinder block", "Junk", false], "k:q_Pipes": ["Pipes", "Junk", false],
	"k:g_debris-wood": ["Planks", "Junk", false], "k:g_shovel-dirt": ["Shovel", "Junk", false], "k:g_lantern-candle": ["Candle lantern", "Lights", false],
	"k:q_Couch": ["Old couch", "Seats", true],
}
const LIGHTS := {"industrial_wall_lamp": [Color(1.0, 0.82, 0.6), 1.4, 5.0, Vector3(0, 0, 0.12)], "caged_hanging_light": [Color(1.0, 0.86, 0.65), 1.8, 7.0, Vector3(0, -0.5, 0)],
	"hanging_industrial_lamp": [Color(1.0, 0.85, 0.62), 2.2, 9.0, Vector3(0, -1.2, 0)], "lantern_chandelier_01": [Color(1.0, 0.75, 0.45), 2.0, 9.0, Vector3(0, -0.6, 0)],
	"vintage_oil_lamp": [Color(1.0, 0.68, 0.35), 0.9, 4.0, Vector3(0, 0.45, 0)], "wooden_lantern_01": [Color(1.0, 0.7, 0.4), 0.8, 4.0, Vector3(0, 0.3, 0)],
	"Lantern_01": [Color(1.0, 0.7, 0.4), 0.6, 3.0, Vector3(0, 0.15, 0)]}

# kit piece: [scan, how long (m), how worn, how many one on another, turned]
const SCAN := {"k:q_Barrel": ["barrel_03", 0.9, {"grime": 0.8, "rust": 0.85, "fade": 0.5}, 1, Vector3.ZERO], "k:s_barrel-open": ["barrel_stove", 0.88, {"grime": 0.5, "fade": 0.1}, 1, Vector3.ZERO],
	"k:s_box-large": ["wooden_crate_02", 0.95, {"grime": 0.6, "fade": 0.35}, 1, Vector3.ZERO], "k:q_Wheels_Stack": ["old_tyre", 0.68, {"dust": 0.7, "fade": 0.0}, 4, Vector3(PI * 0.5, 0, 0)],
	"k:q_TrashBag_1": ["trashbag", 0.6, {"dust": 0.45, "fade": 0.0, "grime": 0.2}, 1, Vector3.ZERO], "k:q_TrashBag_2": ["trashbag", 0.75, {"dust": 0.45, "fade": 0.0, "grime": 0.2}, 1, Vector3(0, 1.3, 0)],
	"k:g_trunk": ["dead_tree_trunk_02", 4.0, {"grime": 0.2, "dust": 0.2, "fade": 0.1}, 1, Vector3.ZERO], "k:q_TrafficBarrier_1": ["concrete_road_barrier_02", 1.6, {"grime": 0.6, "dust": 0.4}, 1, Vector3.ZERO]}
static var scenes: Dictionary = {}
static var bounds: Dictionary = {}

static var kit: Node3D
static func scene(id: String) -> PackedScene:
	if id.begins_with("k:"):
		if not scenes.has(id) and SCAN.has(id):
			# (build 106) a scan in its place, to the size of what stood there
			var q: Array = SCAN[id]
			var hold := Node3D.new()
			for n in int(q[3]):
				var sm := MeshInstance3D.new()
				sm.mesh = Scans.stand(q[0], q[2], q[1], q[4])
				sm.position = Vector3(sin(n * 2.4) * 0.03, sm.mesh.get_aabb().size.y * n, cos(n * 2.4) * 0.03)
				sm.rotation.y = n * 0.8
				sm.set_meta("scan", true)
				hold.add_child(sm)
				sm.owner = hold
			var sp := PackedScene.new()
			sp.pack(hold)
			hold.free()
			scenes[id] = sp
		if not scenes.has(id):
			if kit == null:
				var ks := load("res://props/wasteland_kit.glb") as PackedScene
				kit = ks.instantiate() if ks else null
			var src: Node = kit.find_child(id.substr(2), true, false) if kit else null
			if src:
				var copy := src.duplicate()
				(copy as Node3D).transform = Transform3D.IDENTITY
				# the Kenney pieces are modelled small; the Quaternius ones are already life size
				if id.substr(2).begins_with("s_") or id.substr(2).begins_with("g_"):
					(copy as Node3D).scale = Vector3.ONE * 2.6
				var holder := Node3D.new()
				holder.add_child(copy)
				copy.owner = holder
				for c in copy.find_children("*", "", true, false):
					c.owner = holder
				var ps := PackedScene.new()
				ps.pack(holder)
				holder.free()
				scenes[id] = ps
			else:
				scenes[id] = null
		return scenes[id]
	if not scenes.has(id):
		var p := "res://props/%s.glb" % id
		scenes[id] = load(p) if ResourceLoader.exists(p) else null
	return scenes[id]

# the piece's own bounds (local, unscaled)
static func aabb(id: String) -> AABB:
	if bounds.has(id):
		return bounds[id]
	var ab := AABB()
	var ps := scene(id)
	if ps:
		var n := ps.instantiate() as Node3D
		var first := true
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var b: AABB = _local_xf(mi, n) * mi.get_aabb()
			ab = b if first else ab.merge(b)
			first = false
		n.free()
	bounds[id] = ab
	return ab

static func _local_xf(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = n
	while x != root and x is Node3D:
		t = (x as Node3D).transform * t
		x = x.get_parent()
	return t

# a placed piece: model, collision (if it's something you'd bump into), its lamp if it's a light
const BOOK_CODE := """shader_type spatial;
#include "res://scripts/noise.gdshaderinc"
uniform vec4 cover : source_color = vec4(0.4, 0.1, 0.08, 1.0);
uniform bool paper = false;
uniform vec3 lo = vec3(0.0);
uniform vec3 hi = vec3(1.0);
varying vec3 lp;
varying vec3 ln;
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	vec3 t = clamp((lp - lo) / max(hi - lo, vec3(0.001)), 0.0, 1.0);
	if (paper) {
		// page edges: fine lines across the thickness, yellowed toward the outside
		float ln2 = sin(t.x * 260.0) * 0.5 + 0.5;
		vec3 c = mix(vec3(0.86, 0.8, 0.66), vec3(0.72, 0.64, 0.48), ln2 * 0.25 + (1.0 - smoothstep(0.0, 0.2, min(t.y, 1.0 - t.y))) * 0.3);
		ALBEDO = c;
		ROUGHNESS = 0.9;
	} else {
		vec3 c = cover.rgb * (0.8 + gn(lp.yz * 90.0) * 0.2);
		// the spine is the face toward +z (the page edges face -z): gilt bands near head and foot, a title block between
		float spine = smoothstep(0.6, 0.9, ln.z);
		float band = (smoothstep(0.1, 0.11, t.y) - smoothstep(0.125, 0.135, t.y)) + (smoothstep(0.865, 0.875, t.y) - smoothstep(0.89, 0.9, t.y));
		float title = step(0.62, t.y) * step(t.y, 0.78) * step(0.18, t.x) * step(t.x, 0.82);
		vec3 gilt = vec3(0.78, 0.6, 0.26);
		c = mix(c, gilt, clamp(band + title * 0.85, 0.0, 1.0) * spine);
		// worn corners and scuffed edges
		float edge = 1.0 - smoothstep(0.0, 0.06, min(min(t.y, 1.0 - t.y), min(t.z, 1.0 - t.z)));
		c = mix(c, c * 0.65 + vec3(0.08, 0.06, 0.04), edge * 0.6);
		ALBEDO = c;
		ROUGHNESS = 0.7;
		METALLIC = clamp(band + title, 0.0, 1.0) * spine * 0.6;
	}
}"""
static var _book_shader: Shader
const BOOK_COLS := [Color(0.26, 0.06, 0.05), Color(0.07, 0.15, 0.1), Color(0.07, 0.09, 0.2), Color(0.22, 0.13, 0.06), Color(0.1, 0.08, 0.07), Color(0.26, 0.2, 0.09)]
static func _books(m: Node3D) -> void:
	if _book_shader == null:
		_book_shader = Shader.new()
		_book_shader.code = BOOK_CODE
	var i := 0
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var ab := mi.mesh.get_aabb()
		var paper := false
		var src := mi.mesh.surface_get_material(0)
		if src and String(src.resource_name).contains("paper"):
			paper = true
		var sm := ShaderMaterial.new()
		sm.shader = _book_shader
		sm.set_shader_parameter("paper", paper)
		sm.set_shader_parameter("lo", ab.position)
		sm.set_shader_parameter("hi", ab.end)
		# a set: mostly one colour, the odd odd volume out
		var h := absi(hash(String(mi.name).get_slice("_", 0)))
		var col: Color = BOOK_COLS[0 if h % 7 != 0 else h % BOOK_COLS.size()]
		sm.set_shader_parameter("cover", col.lerp(Color(0.5, 0.45, 0.4), float(h % 5) * 0.03))
		mi.material_override = sm
		i += 1

static func make(id: String, lit := true, solid_override := -1) -> Node3D:
	var root := Node3D.new()
	root.name = "f_" + id
	var ps := scene(id)
	if ps == null:
		return root
	var m := ps.instantiate() as Node3D
	root.add_child(m)
	# build 25: the old chests were glossy gold-trimmed things; they've been through a war since
	if id == "treasure_chest":
		Scorch.apply(m, float(randi() % 4), true)
		# (build 53: "some chests you can't open") an old chest set in a room as furnishing opens like any other
		root.tree_entered.connect(func(): Frontier._deco_chest.call_deferred(root), CONNECT_ONE_SHOT)
	# (build 36) books came without their textures (flat coloured blocks): cloth and leather covers in their own
	# colours, gilt bands and a title block on the spine, the pages' edges ruled cream
	if id.begins_with("book_"):
		_books(m)
	# nothing out here is showroom-new: every piece is aged, the painted junk most of all
	Weathering.apply(m, 0.8 if id.begins_with("k:") else 0.45, false, true)
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.visibility_range_end = 32.0
		mi.visibility_range_end_margin = 4.0
		if aabb(id).size.length() < 0.8:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var solid: bool = CAT.get(id, ["", "", false])[2] if solid_override < 0 else solid_override == 1
	if solid:
		var ab := aabb(id)
		var sb := StaticBody3D.new()
		sb.name = "Body"
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = ab.size.max(Vector3(0.05, 0.05, 0.05))
		cs.shape = bs
		cs.position = ab.get_center()
		sb.add_child(cs)
		root.add_child(sb)
	if lit and LIGHTS.has(id):
		var L: Array = LIGHTS[id]
		var l := OmniLight3D.new()
		l.light_color = L[0]
		l.light_energy = L[1]
		l.omni_range = L[2]
		l.position = L[3]
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 28.0
		l.distance_fade_length = 6.0
		root.add_child(l)
	return root

# ---------------------------------------------------------------- a light hung from a ceiling (build 23)
# The node stands on the ceiling's underside (its origin there): the fitting's top is flush with it, on a small
# ceiling plate, and it hangs no lower than `lowest` above the floor below; a fitting too long for the room is
# shortened (scaled) to fit rather than left dangling in mid-air or poking into the roof. Its lamp hangs with it.
static func hang(id: String, ceil_y: float, floor_y: float, lit := true, lowest := 2.15) -> Node3D:
	var root := Node3D.new()
	root.name = "hang_" + id
	var piece := make(id, lit)
	var ab := aabb(id)
	var room := ceil_y - floor_y - lowest
	var s := 1.0
	if ab.size.y > room:
		s = clampf(room / maxf(0.01, ab.size.y), 0.45, 1.0)
	piece.scale = Vector3.ONE * s
	piece.position.y = -ab.end.y * s
	root.add_child(piece)
	var plate := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.11
	cm.height = 0.035
	cm.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.15, 0.14)
	mat.metallic = 0.6
	mat.roughness = 0.5
	cm.material = mat
	plate.mesh = cm
	plate.position.y = -0.017
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plate)
	return root

# ---------------------------------------------------------------- where things can rest on a piece
# Every upward-facing face of the model, rasterised into a 5 cm grid over its footprint: for each cell, the heights
# of the surfaces there (a table top; a bookcase's shelf boards; a chair's seat and arms). Small things placed on a
# piece land on a real surface this way, instead of on the top of its bounding box.
const SEATS := ["SchoolChair_01", "GreenChair_01", "ArmChair_01", "Rockingchair_01", "BarberShopChair_01", "Ottoman_01", "modern_bar_stool", "Sofa_01"]
const GRID := 0.05
static var surf: Dictionary = {}

static func surfaces(id: String) -> Dictionary:
	if surf.has(id):
		return surf[id]
	var ab := aabb(id)
	var nx := maxi(1, ceili(ab.size.x / GRID))
	var nz := maxi(1, ceili(ab.size.z / GRID))
	var cells: Array = []
	cells.resize(nx * nz)
	for i in cells.size():
		cells[i] = PackedFloat32Array()
	var ps := scene(id)
	if ps:
		var n := ps.instantiate() as Node3D
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null:
				continue
			var xf := _local_xf(mi, n)
			var f := mi.mesh.get_faces()
			for t in range(0, f.size(), 3):
				var a: Vector3 = xf * f[t]
				var b: Vector3 = xf * f[t + 1]
				var cc: Vector3 = xf * f[t + 2]
				var nrm := (b - a).cross(cc - a)
				if nrm.length_squared() < 1e-12:
					continue
				nrm = nrm.normalized()
				if absf(nrm.y) < 0.8:
					continue
				var x0 := clampi(floori((minf(a.x, minf(b.x, cc.x)) - ab.position.x) / GRID), 0, nx - 1)
				var x1 := clampi(floori((maxf(a.x, maxf(b.x, cc.x)) - ab.position.x) / GRID), 0, nx - 1)
				var z0 := clampi(floori((minf(a.z, minf(b.z, cc.z)) - ab.position.z) / GRID), 0, nz - 1)
				var z1 := clampi(floori((maxf(a.z, maxf(b.z, cc.z)) - ab.position.z) / GRID), 0, nz - 1)
				var den := (b.z - cc.z) * (a.x - cc.x) + (cc.x - b.x) * (a.z - cc.z)
				if absf(den) < 1e-9:
					continue
				for ix in range(x0, x1 + 1):
					for iz in range(z0, z1 + 1):
						var px := ab.position.x + (ix + 0.5) * GRID
						var pz := ab.position.z + (iz + 0.5) * GRID
						var w0 := ((b.z - cc.z) * (px - cc.x) + (cc.x - b.x) * (pz - cc.z)) / den
						var w1 := ((cc.z - a.z) * (px - cc.x) + (a.x - cc.x) * (pz - cc.z)) / den
						var w2 := 1.0 - w0 - w1
						if w0 < -0.01 or w1 < -0.01 or w2 < -0.01:
							continue
						var y := w0 * a.y + w1 * b.y + w2 * cc.y
						var arr: PackedFloat32Array = cells[ix * nz + iz]
						var dup := false
						for h in arr:
							if absf(h - y) < 0.03:
								dup = true
								break
						if not dup:
							arr.append(y)
							cells[ix * nz + iz] = arr
		n.free()
	var out := {"ab": ab, "nx": nx, "nz": nz, "cells": cells}
	surf[id] = out
	return out

# the highest surface at a point (in the piece's own space) no higher than 'below'; -INF where there's nothing
static func surface_at(id: String, p: Vector2, below: float) -> float:
	var S := surfaces(id)
	var ab: AABB = S.ab
	var ix := floori((p.x - ab.position.x) / GRID)
	var iz := floori((p.y - ab.position.z) / GRID)
	if ix < 0 or iz < 0 or ix >= int(S.nx) or iz >= int(S.nz):
		return -INF
	var best := -INF
	for h in (S.cells[ix * int(S.nz) + iz] as PackedFloat32Array):
		if h <= below + 0.005 and h > best:
			best = h
	return best

# the levels something of height 'need' could stand on, under the middle of the piece: the top, and any shelf with
# that much room above it
static func levels(id: String, need: float) -> Array:
	var S := surfaces(id)
	var ab: AABB = S.ab
	var ix := int(S.nx) / 2
	var iz := int(S.nz) / 2
	var hs: Array = Array(S.cells[ix * int(S.nz) + iz] as PackedFloat32Array)
	hs.sort()
	var out: Array = []
	for i in hs.size():
		var h: float = hs[i]
		if h < ab.position.y + 0.15:
			continue   # the floor of the piece itself, a plinth
		if i == hs.size() - 1 or float(hs[i + 1]) - h > need + 0.04:
			out.append(h)
	return out

static func ids_in(group: String) -> Array:
	var out: Array = []
	for k in CAT:
		if String(CAT[k][1]) == group:
			out.append(k)
	return out
