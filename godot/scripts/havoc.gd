# Loose things you can knock about (build 24): tyres, traffic cones, buckets, cans, crates and fuel cans lying round
# the settlements and the road stops, real rigid bodies. A bullet sends them spinning, a blast throws them, you
# kick them out of the way by walking into them, a car shoves them aside. They're scattered from a seed per place
# (the same every visit), made only while you're near, put to sleep until something touches them, and cleared when
# you've gone. Nothing here is saved: a cone you knocked over is upright again next time.
class_name Havoc
extends Node3D

const NEAR := 110.0
const FAR := 170.0
const PER_SITE := 38       # (build 66: "more havok sim physics all around") was 26
static var inst: Havoc
var main
var live := {}            # site -> Array of bodies
var check_t := 0.0
var mats := {}

func setup(m) -> void:
	main = m
	inst = self

func _process(d: float) -> void:
	check_t -= d
	if check_t > 0.0 or Game.player == null or Game.area != "world":
		return
	check_t = 1.0
	var pp: Vector3 = Game.player.global_position
	_wind(pp)
	_unwedge(pp)
	for k in Frontier.SITES:
		var s: Array = Frontier.SITES[k]
		var dist := Vector2(pp.x - float(s[0]), pp.z - float(s[1])).length()
		if dist < NEAR + float(s[2]) and not live.has(k):
			var pt0 := Time.get_ticks_usec()
			live[k] = _scatter(k, s)
			Prof.add("havoc", Time.get_ticks_usec() - pt0)
		elif dist > FAR + float(s[2]) and live.has(k):
			for b in live[k]:
				if is_instance_valid(b):
					b.queue_free()
			live.erase(k)

# (build 105) a storm shifts what's light: cans and cones and buckets bowl along with the gusts
func _wind(pp: Vector3) -> void:
	var w: float = float(main.atmos.cur.wind) if main and main.atmos else 0.0
	if w < 1.3:
		return
	var to := Vector3(0.95, 0.0, 0.32) * (w - 1.0)
	for k in live:
		for b in live[k]:
			if is_instance_valid(b) and (b as RigidBody3D).mass < 3.0 and b.global_position.distance_squared_to(pp) < 900.0 and randf() < 0.45:
				(b as RigidBody3D).sleeping = false
				(b as RigidBody3D).apply_impulse(to * b.mass * randf_range(0.8, 2.4), Vector3(0, 0.1, 0))

# ---------------------------------------------------------------- what's lying about, and where
var _room := BoxShape3D.new()
func _scatter(site: String, s: Array) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(site + "havoc")
	var space := get_world_3d().direct_space_state
	var r: float = minf(float(s[2]) * 0.8, 45.0)
	var kinds := ["tyre", "tyre", "tyre", "cone", "cone", "cone", "bucket", "can", "can", "crate", "fuelcan", "tyre", "cone",
		# (build 66) oil drums that roll, bottles that smash, cinder blocks, loose boards, hubcaps, paint tins
		"drum", "drum", "bottle", "bottle", "bottle", "block", "plank", "plank", "hubcap", "paint"]
	# out in the wilds (a crash site, a tribe's camp, a lookout, a farm) there are no roadworks: no traffic cones,
	# fewer tyres, and less of it all
	# (build 47) nothing at all in the Hollowmouth's clearing; and no roadworks at the tanker wreck or the pump house
	if site in ["hollowmouth", "assize"]:
		return out
	var wild := site in ["starfall", "ashborn", "lookout", "holloway", "havens_door", "glass_camp", "bw_tanker", "bw_pump", "sg_hut", "greenreach"]
	if wild:
		kinds = ["can", "can", "bucket", "crate", "crate", "fuelcan", "tyre", "bottle", "bottle", "plank", "drum", "block"]
	var per := PER_SITE * 3 / 5 if wild else PER_SITE
	var tries := 0
	while out.size() < per and tries < PER_SITE * 6:
		tries += 1
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * r
		var x := float(s[0]) + cos(a) * rr
		var z := float(s[1]) + sin(a) * rr
		var g: float = Game.height(x, z)
		# only on open ground: nothing above it (a roof, a table, a wall), and not inside a building
		if Frontier.indoors(x, z):
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + 25.0, z), Vector3(x, g - 1.0, z), 1))
		if hit.is_empty() or absf(float(hit.position.y) - g) > 0.15:
			continue
		var kind: String = kinds[rng.randi() % kinds.size()]
		# cones come in a little run, a roadworks or a checkpoint; tyres in a heap of two or three
		var n := 1
		if kind == "cone":
			n = rng.randi_range(2, 4)
		elif kind == "tyre" and rng.randf() < 0.4:
			n = rng.randi_range(2, 3)
		elif kind == "bottle":
			n = rng.randi_range(2, 5)
		elif kind == "block" and rng.randf() < 0.5:
			n = 2
		var yaw := rng.randf() * TAU
		for i in n:
			var at := Vector3(x, g, z)
			var rot := Vector3(0, yaw, 0)
			if kind == "cone":
				at += Vector3(cos(yaw), 0, sin(yaw)) * i * 1.4
				at.y = Game.height(at.x, at.z)
			elif kind == "bottle":
				# a little cluster of empties, one or two lying down
				at += Vector3(cos(yaw + i * 2.1), 0, sin(yaw + i * 2.1)) * (0.12 + i * 0.07)
				at.y = Game.height(at.x, at.z)
				if rng.randf() < 0.3:
					rot = Vector3(PI * 0.5, yaw + i, 0)
			elif kind == "drum" and rng.randf() < 0.3:
				rot = Vector3(PI * 0.5, yaw, 0)        # one on its side, ready to roll
			elif kind == "block" and i > 0:
				at.y += 0.2                             # one on the other
			# (build 34: "I shoot it and it doesn't move": a cone set down against one of the old map's invisible
			# boxes was wedged there; each one now needs clear room round it, or it isn't put down)
			_room.size = Vector3(0.9, 0.7, 0.9)
			var rq := PhysicsShapeQueryParameters3D.new()
			rq.shape = _room
			rq.transform = Transform3D(Basis(), at + Vector3.UP * 0.55)
			rq.collision_mask = 1
			if (i == 0 or kind == "cone") and not space.intersect_shape(rq, 1).is_empty():
				continue
			if kind == "cone" and rng.randf() < 0.2:
				rot = Vector3(PI * 0.5, yaw, 0)   # one knocked over already
			elif kind == "tyre":
				if i > 0:
					at.y += 0.24 * i                      # stacked flat
				elif n == 1 and rng.randf() < 0.45:
					rot = Vector3(0, yaw, PI * 0.5)       # standing on its tread
			var b := make(kind, rng)
			add_child(b)
			b.global_position = at + Vector3(0, _lift(kind, rot), 0)
			b.rotation = rot
			# let it settle onto the ground as it really lies (a slope, a stone under it), then it sleeps by itself
			# (build 24: a tyre stood on its tread was set down 12 cm up and slept there, hanging in the air)
			b.sleeping = false
			out.append(b)
	return out

static func _lift(kind: String, rot: Vector3) -> float:
	match kind:
		"tyre": return 0.33 if absf(rot.z) > 0.5 else 0.12
		"cone": return 0.37 if absf(rot.x) < 0.5 else 0.17
		"bucket": return 0.17
		"can": return 0.07
		"crate": return 0.28
		"fuelcan": return 0.2
		"drum": return 0.3 if absf(rot.x) > 0.5 else 0.45
		"bottle": return 0.04 if absf(rot.x) > 0.5 else 0.13
		"block": return 0.1
		"plank": return 0.03
		"hubcap": return 0.03
		"paint": return 0.1
	return 0.2

# ---------------------------------------------------------------- the things themselves
func _mat(key: String, col: Color, rough: float, metal := 0.0, emissive := 0.0) -> Material:
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if emissive > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = emissive
		# (build 35) nothing out here is new: the paint bleached by years of sun, grime and rust streaked down,
		# dust on the top, the edges chipped (the cones were showroom orange)
		mats[key] = Weathering.material_for(m, 0.95, false, true)
	return mats[key]

func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	# (build 76, performance) drawn as far as its size is worth: a bottle or a hubcap is a few pixels well before
	# 90 m (they were all drawn to 90, 120-odd of them at a time round the Spire's square), a drum or a crate further
	var ext := mesh.get_aabb().size.length() if mesh else 1.0
	mi.visibility_range_end = 28.0 if ext < 0.6 else (50.0 if ext < 1.5 else 90.0)
	mi.visibility_range_end_margin = 4.0
	parent.add_child(mi)
	return mi

func make(kind: String, rng: RandomNumberGenerator) -> RigidBody3D:
	var b := HavocBody.new()
	b.kind = kind
	b.name = "Havoc_" + kind
	b.collision_layer = 1
	b.collision_mask = 1
	b.can_sleep = true
	b.sleeping = true
	b.add_to_group("havoc")
	b.set_meta("kind", kind)
	var cs := CollisionShape3D.new()
	var pm := PhysicsMaterial.new()
	match kind:
		"tyre":
			b.mass = 9.0
			pm.bounce = 0.35
			pm.friction = 0.9
			var t := TorusMesh.new()
			t.inner_radius = 0.2
			t.outer_radius = 0.33
			t.rings = 20
			t.ring_segments = 10
			_mi(b, t, _mat("rubber", Color(0.06, 0.06, 0.06), 0.92))
			# the tread: a band of ribs round the outside
			for i in 18:
				var a := i * TAU / 18.0
				_mi(b, _box(Vector3(0.045, 0.2, 0.025)), _mat("rubber2", Color(0.09, 0.09, 0.09), 0.95), Vector3(cos(a) * 0.325, 0, sin(a) * 0.325), Vector3(0, -a, 0))
			if rng.randf() < 0.5:
				# still on its rusty rim
				var rim := CylinderMesh.new()
				rim.top_radius = 0.2
				rim.bottom_radius = 0.2
				rim.height = 0.16
				rim.radial_segments = 14
				_mi(b, rim, _mat("rim", Color(0.4, 0.27, 0.18), 0.6, 0.6))
			var sh := CylinderShape3D.new()
			sh.radius = 0.33
			sh.height = 0.24
			cs.shape = sh
		"cone":
			b.mass = 2.5
			pm.bounce = 0.2
			pm.friction = 0.7
			var orange := _mat("cone", Color(0.95, 0.35, 0.06), 0.55)
			var white := _mat("cone_band", Color(0.92, 0.92, 0.88), 0.3, 0.0, 0.25)
			_mi(b, _box(Vector3(0.38, 0.04, 0.38)), orange, Vector3(0, -0.35, 0))
			var c := CylinderMesh.new()
			c.top_radius = 0.025
			c.bottom_radius = 0.14
			c.height = 0.68
			c.radial_segments = 14
			_mi(b, c, orange, Vector3(0, 0.0, 0))
			for band in [[0.06, 0.098, 0.088], [-0.14, 0.12, 0.112]]:
				var w := CylinderMesh.new()
				w.top_radius = float(band[2]) + 0.003
				w.bottom_radius = float(band[1]) + 0.003
				w.height = 0.09
				w.radial_segments = 14
				_mi(b, w, white, Vector3(0, float(band[0]), 0))
			var sh := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for k in 8:
				var a := k * TAU / 8.0
				pts.append(Vector3(cos(a) * 0.19, -0.37, sin(a) * 0.19))
				pts.append(Vector3(cos(a) * 0.03, 0.33, sin(a) * 0.03))
			sh.points = pts
			cs.shape = sh
		"bucket":
			b.mass = 1.5
			pm.bounce = 0.3
			var c := CylinderMesh.new()
			c.top_radius = 0.16
			c.bottom_radius = 0.12
			c.height = 0.32
			c.radial_segments = 14
			var col: Color = [Color(0.5, 0.52, 0.5), Color(0.6, 0.3, 0.2), Color(0.25, 0.35, 0.5)][rng.randi() % 3]
			_mi(b, c, _mat("bucket" + col.to_html(), col, 0.5, 0.5))
			var hnd := TorusMesh.new()
			hnd.inner_radius = 0.15
			hnd.outer_radius = 0.16
			hnd.rings = 12
			hnd.ring_segments = 4
			_mi(b, hnd, _mat("wire", Color(0.3, 0.3, 0.3), 0.5, 0.7), Vector3(0, 0.16, 0), Vector3(PI * 0.5, 0, 0))
			var sh := CylinderShape3D.new()
			sh.radius = 0.15
			sh.height = 0.32
			cs.shape = sh
		"can":
			b.mass = 0.4
			pm.bounce = 0.45
			var c := CylinderMesh.new()
			c.top_radius = 0.05
			c.bottom_radius = 0.05
			c.height = 0.13
			c.radial_segments = 10
			var col: Color = [Color(0.6, 0.15, 0.12), Color(0.7, 0.62, 0.2), Color(0.3, 0.45, 0.3), Color(0.55, 0.55, 0.55)][rng.randi() % 4]
			_mi(b, c, _mat("can" + col.to_html(), col, 0.4, 0.7))
			var sh := CylinderShape3D.new()
			sh.radius = 0.05
			sh.height = 0.13
			cs.shape = sh
		"crate":
			b.mass = 7.0
			pm.friction = 0.8
			var wood := _mat("crate", Color(0.5, 0.38, 0.24), 0.9)
			var dark := _mat("crate_dk", Color(0.3, 0.22, 0.14), 0.9)
			_mi(b, _box(Vector3(0.55, 0.55, 0.55)), wood)
			for e in [Vector3(0.28, 0, 0.28), Vector3(-0.28, 0, 0.28), Vector3(0.28, 0, -0.28), Vector3(-0.28, 0, -0.28)]:
				_mi(b, _box(Vector3(0.05, 0.57, 0.05)), dark, e)
			for f in [0.28, -0.28]:
				_mi(b, _box(Vector3(0.57, 0.06, 0.02)), dark, Vector3(0, 0, f), Vector3(0, 0, 0.75))
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.56, 0.56, 0.56)
			cs.shape = sh
		"fuelcan":
			b.mass = 3.0
			var red := _mat("fuel", Color(0.55, 0.08, 0.06), 0.45, 0.5)
			_mi(b, _box(Vector3(0.3, 0.38, 0.14)), red)
			_mi(b, _box(Vector3(0.18, 0.04, 0.05)), _mat("wire", Color(0.3, 0.3, 0.3), 0.5, 0.7), Vector3(-0.03, 0.21, 0))
			var sp := CylinderMesh.new()
			sp.top_radius = 0.025
			sp.bottom_radius = 0.03
			sp.height = 0.08
			_mi(b, sp, red, Vector3(0.11, 0.21, 0), Vector3(0, 0, -0.5))
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.3, 0.4, 0.14)
			cs.shape = sh
		"drum":
			# an oil drum, ribbed, rusted, its bung on top: on its side it rolls a long way
			b.mass = 16.0
			pm.bounce = 0.2
			pm.friction = 0.6
			var col2: Color = [Color(0.2, 0.32, 0.5), Color(0.55, 0.12, 0.08), Color(0.25, 0.35, 0.22), Color(0.4, 0.38, 0.32)][rng.randi() % 4]
			var dm := CylinderMesh.new()
			dm.top_radius = 0.29
			dm.bottom_radius = 0.29
			dm.height = 0.88
			dm.radial_segments = 16
			_mi(b, dm, _mat("drum" + col2.to_html(), col2, 0.55, 0.6))
			for ry in [-0.29, 0.0, 0.29]:
				var rib := TorusMesh.new()
				rib.inner_radius = 0.285
				rib.outer_radius = 0.305
				rib.rings = 16
				rib.ring_segments = 4
				_mi(b, rib, _mat("drum_rib", Color(0.3, 0.2, 0.12), 0.8, 0.5), Vector3(0, ry, 0))
			var bung := CylinderMesh.new()
			bung.top_radius = 0.035
			bung.bottom_radius = 0.035
			bung.height = 0.02
			_mi(b, bung, _mat("wire", Color(0.3, 0.3, 0.3), 0.5, 0.7), Vector3(0.15, 0.445, 0))
			var sh2 := CylinderShape3D.new()
			sh2.radius = 0.29
			sh2.height = 0.88
			cs.shape = sh2
		"bottle":
			# an empty: brown, green or clear glass. A round, or a hard enough knock, smashes it
			b.mass = 0.35
			pm.bounce = 0.3
			var gcol: Color = [Color(0.35, 0.2, 0.08, 0.75), Color(0.18, 0.4, 0.2, 0.7), Color(0.75, 0.82, 0.8, 0.45)][rng.randi() % 3]
			var gm := StandardMaterial3D.new()
			gm.albedo_color = gcol
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.roughness = 0.08
			gm.metallic = 0.2
			var bm2 := CylinderMesh.new()
			bm2.top_radius = 0.035
			bm2.bottom_radius = 0.035
			bm2.height = 0.17
			bm2.radial_segments = 10
			_mi(b, bm2, gm, Vector3(0, -0.03, 0))
			var nk := CylinderMesh.new()
			nk.top_radius = 0.012
			nk.bottom_radius = 0.033
			nk.height = 0.09
			nk.radial_segments = 8
			_mi(b, nk, gm, Vector3(0, 0.1, 0))
			b.set_meta("glass", gcol)
			var sh3 := CylinderShape3D.new()
			sh3.radius = 0.036
			sh3.height = 0.26
			cs.shape = sh3
		"block":
			# a cinder block, two holes through it: heavy, it only lurches
			b.mass = 14.0
			pm.friction = 0.95
			var cm := _mat("cinder", Color(0.52, 0.5, 0.47), 0.97)
			_mi(b, _box(Vector3(0.4, 0.2, 0.2)), cm)
			for hx in [-0.1, 0.1]:
				_mi(b, _box(Vector3(0.12, 0.205, 0.1)), _mat("cinder_dk", Color(0.12, 0.12, 0.11), 1.0), Vector3(hx, 0, 0))
			var sh4 := BoxShape3D.new()
			sh4.size = Vector3(0.4, 0.2, 0.2)
			cs.shape = sh4
		"plank":
			# a loose board off something, a nail or two still in it: a round flips it end over end
			b.mass = 2.5
			pm.friction = 0.7
			var pl := rng.randf_range(1.0, 1.9)
			_mi(b, _box(Vector3(pl, 0.03, 0.2)), _mat("plank" + str(rng.randi() % 2), [Color(0.45, 0.33, 0.2), Color(0.32, 0.25, 0.18)][rng.randi() % 2], 0.95))
			_mi(b, _box(Vector3(0.006, 0.05, 0.006)), _mat("wire", Color(0.3, 0.3, 0.3), 0.5, 0.7), Vector3(pl * 0.42, 0.03, 0.04))
			var sh5 := BoxShape3D.new()
			sh5.size = Vector3(pl, 0.035, 0.2)
			cs.shape = sh5
		"hubcap":
			# a chrome hubcap: shot, it spins away like a plate
			b.mass = 0.8
			pm.bounce = 0.4
			var hc := CylinderMesh.new()
			hc.top_radius = 0.12
			hc.bottom_radius = 0.19
			hc.height = 0.05
			hc.radial_segments = 18
			_mi(b, hc, _mat("chrome", Color(0.72, 0.72, 0.74), 0.25, 0.9))
			var sh6 := CylinderShape3D.new()
			sh6.radius = 0.19
			sh6.height = 0.05
			cs.shape = sh6
		"paint":
			# a paint tin, its lid hammered on, a run of the colour down its side
			b.mass = 2.0
			var pc2: Color = [Color(0.85, 0.85, 0.8), Color(0.75, 0.6, 0.15), Color(0.25, 0.4, 0.6)][rng.randi() % 3]
			var pt := CylinderMesh.new()
			pt.top_radius = 0.09
			pt.bottom_radius = 0.09
			pt.height = 0.2
			pt.radial_segments = 12
			_mi(b, pt, _mat("tin_can", Color(0.55, 0.55, 0.55), 0.4, 0.75))
			_mi(b, _box(Vector3(0.03, 0.12, 0.01)), _mat("paint" + pc2.to_html(), pc2, 0.6), Vector3(0, 0.04, 0.088))
			var sh7 := CylinderShape3D.new()
			sh7.radius = 0.09
			sh7.height = 0.2
			cs.shape = sh7
	_scan(b, kind, rng)
	b.physics_material_override = pm
	b.add_child(cs)
	# (build 105) what each is really like: where its weight sits (a cone's in its foot, so it rocks and stands up again;
	# a crate's a little off, by what's in it), how it turns, what a hit does to it
	b.linear_damp = 0.05
	b.angular_damp = 0.18
	var P: Array = STUFF.get(kind, [0.0, 1e9])
	if float(P[0]) != 0.0 or kind == "crate":
		b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		b.center_of_mass = Vector3(rng.randf_range(-0.07, 0.07) if kind == "crate" else 0.0, float(P[0]), rng.randf_range(-0.07, 0.07) if kind == "crate" else 0.0)
	b.tough = float(P[1])
	if kind == "tyre":
		# its weight is all out at the rim: once it's rolling it goes on
		b.inertia = Vector3(0.32, 0.62, 0.32)
	# (a bottle dropped from head height moves its own width in a step, and went through the ground unfelt)
	b.continuous_cd = b.mass < 3.0
	b.contact_monitor = true
	b.max_contacts_reported = 4
	return b

# (build 106) the real thing in place of the cylinders and boxes (scans.gd, Poly Haven), to the measure of its own solid
const LOOK := {
	"tyre": [["old_tyre", Vector3(PI * 0.5, 0, 0), 0.66, 0.0, {"fade": 0.0, "dust": 0.75, "grime": 0.3}]],
	"bucket": [["wooden_bucket_01", Vector3.ZERO, 0.52, -0.16, {"grime": 0.7, "dust": 0.3, "fade": 0.3}]],
	"can": [["russian_food_cans_01", Vector3.ZERO, 0.125, -0.0625, {"grime": 0.9, "rust": 0.95, "fade": 0.5}, "russian_food_cans_01_can_cond"], ["can_rusted", Vector3.ZERO, 0.13, -0.065, {"grime": 0.4, "rust": 0.5}]],
	"crate": [["wooden_crate_01", Vector3.ZERO, 0.0, -0.28, {"grime": 0.7, "fade": 0.35, "dust": 0.6, "tint": Vector3(0.8, 0.76, 0.7)}]],
	"fuelcan": [["metal_jerrycan", Vector3.ZERO, 0.42, -0.2, {"grime": 0.5, "rust": 0.6, "fade": 0.15}], ["metal_jerrycan_green", Vector3.ZERO, 0.42, -0.2, {"grime": 0.5, "rust": 0.55}]],
	"drum": [["Barrel_01", Vector3.ZERO, 0.0, -0.44, {"grime": 0.7, "rust": 0.4, "fade": 0.3}], ["barrel_03", Vector3.ZERO, 0.88, -0.44, {"grime": 0.8, "rust": 0.52, "fade": 0.4}],
		["barrel_03", Vector3.ZERO, 0.88, -0.44, {"grime": 0.8, "rust": 0.75, "fade": 0.6, "tint": Vector3(0.8, 0.95, 0.6)}], ["Barrel_02", Vector3.ZERO, 0.88, -0.44, {"grime": 0.9, "fade": 0.4}]],
	"paint": [["can_rusted", Vector3.ZERO, 0.2, -0.1, {"grime": 0.2, "rust": 0.2}]],
}
static func _scan(b: Node3D, kind: String, rng: RandomNumberGenerator) -> void:
	if not LOOK.has(kind):
		return
	var V: Array = LOOK[kind]
	var q: Array = V[rng.randi() % V.size()]
	var am := Scans.stand(q[0], q[4], q[2], q[1], q[5] if q.size() > 5 else "")
	for c in b.get_children():
		if c is MeshInstance3D:
			b.remove_child(c)
			c.free()
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position.y = q[3]
	var ab := am.get_aabb().size
	if kind == "tyre":
		mi.scale.y = 0.24 / ab.y
		mi.position.y = -0.12
	elif kind == "crate":
		mi.scale = Vector3(0.56 / ab.x, 0.56 / ab.y, 0.56 / ab.z)
	mi.visibility_range_end = 90.0
	b.add_child(mi)

# kind: [how far below its middle its weight sits, the change of speed that breaks it (m/s; 1e9 never)]
const STUFF := {"cone": [-0.27, 1e9], "bucket": [-0.05, 1e9], "bottle": [-0.05, 4.6], "crate": [-0.04, 8.5], "drum": [-0.12, 1e9],
	"block": [0.0, 7.0], "plank": [0.0, 11.0], "paint": [-0.03, 8.0], "fuelcan": [-0.06, 1e9]}

static func _box(s: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = s
	return bm

const RING := {"can": ["x_metall0", 1.7], "bucket": ["x_metall0", 1.15], "fuelcan": ["x_metall0", 0.95], "drum": ["x_metall0", 0.5], "hubcap": ["x_metall0", 1.45], "paint": ["x_metall0", 1.3],
	"crate": ["land_wood3", 0.75], "block": ["x_rock0", 0.8], "plank": ["land_wood1", 1.1], "bottle": ["o_glass", 1.7], "tyre": ["p_thud2", 0.8], "cone": ["p_thud3", 1.2]}

# it struck something, this hard (the change in its speed, m/s)
static func hit(b, dv: float, at: Vector3, up: Vector3) -> void:
	if not is_instance_valid(b) or not (b as Node).is_inside_tree():
		return
	var k: String = b.kind
	if dv > b.tough:
		break_up(b, at, b.linear_velocity)
		return
	var r: Array = RING.get(k, ["p_thud1", 1.0])
	Sfx.play_at(r[0], b.global_position, clampf(-26.0 + 11.0 * log(1.0 + dv) + log(maxf(0.3, b.mass)) * 2.0, -26.0, 1.0) - (7.0 if k == "bottle" else 0.0), float(r[1]) * randf_range(0.92, 1.09))
	if dv > 3.0 and b.mass > 1.0 and up.y > 0.5 and Game.main:
		Game.main._puff(at, Vector3.UP, Color(0.5, 0.42, 0.33, 0.5), int(clampf(dv * b.mass * 0.25, 3.0, 12.0)), 1.0 + dv * 0.15)
	# what it lands on gets the blow too: a drum rolled into a crate stoves it in
	if dv * b.mass > 60.0:
		for o in b.get_colliding_bodies():
			if o is HavocBody and o != b and dv * b.mass / o.mass > o.tough:
				break_up(o, at, b.linear_velocity * 0.5)

static func rattle(b, sp: float) -> void:
	if not is_instance_valid(b) or not (b as Node).is_inside_tree() or b.kind in ["cone", "tyre"]:
		return
	var r: Array = RING.get(b.kind, ["p_thud1", 1.0])
	Sfx.play_at(r[0], b.global_position, clampf(-30.0 + sp * 1.6, -30.0, -17.0), float(r[1]) * randf_range(1.05, 1.25))

# whatever it's made of, broken the way that breaks
static func break_up(b: RigidBody3D, at: Vector3, vel: Vector3) -> void:
	if not is_instance_valid(b) or b.has_meta("broken"):
		return
	match String(b.get_meta("kind", "")):
		"bottle": shatter(b)
		"crate": splinter(b, vel)
		"block":
			b.set_meta("broken", true)
			Fracture.burst(b.get_parent(), b.global_transform, Vector3(0.4, 0.2, 0.2), randi_range(4, 7), at, b.mass, inst._mat("cinder", Color(0.52, 0.5, 0.47), 0.97), vel, 1.6)
			_dust(b.global_position, Color(0.62, 0.6, 0.56, 0.8), 14)
			Sfx.play_at("x_rock1", b.global_position, -3.0, randf_range(0.9, 1.1))
			b.queue_free()
		"plank":
			b.set_meta("broken", true)
			var sz: Vector3 = (b.find_children("*", "CollisionShape3D", true, false)[0].shape as BoxShape3D).size
			var pm: Material = (b.get_child(0) as MeshInstance3D).material_override
			Fracture.burst(b.get_parent(), b.global_transform, Vector3(sz.x, 0.03, sz.z), randi_range(3, 6), at, b.mass, pm, vel, 2.2, Vector3.RIGHT)
			_dust(at, Color(0.55, 0.45, 0.32, 0.7), 8)
			Sfx.play_at("land_wood2", b.global_position, 0.0, randf_range(1.25, 1.5))
			b.queue_free()
		"paint":
			# the lid goes and so does what's in it
			b.set_meta("kind", "bucket")
			b.set("kind", "bucket")
			b.set("tough", 1e9)
			var pc := Color(0.8, 0.8, 0.75)
			for mi in b.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh is BoxMesh and mi.material_override is ShaderMaterial:
					pc = mi.material_override.get_shader_parameter("tint")
			if Game.main:
				Game.main._puff(at, (vel.normalized() + Vector3.UP).normalized(), Color(pc.r, pc.g, pc.b, 0.95), 22, 3.0)
			Sfx.play_at("o_splash", b.global_position, -8.0, 1.5)

static func _dust(at: Vector3, col: Color, n: int) -> void:
	if Game.main:
		Game.main._puff(at, Vector3.UP, col, n, 2.2)

# ---------------------------------------------------------------- pushes from the world
# a bullet: a shove at the point it hit, along the shot
static func shot(c: Object, at: Vector3, dir: Vector3, force := 1.0) -> bool:
	if not (c is RigidBody3D) or not (c as RigidBody3D).is_in_group("havoc"):
		return false
	var b := c as RigidBody3D
	b.sleeping = false
	# (build 105) a round's own momentum, given at the place it struck: what it does from there is the thing's weight and
	# where it was hit. High on a cone tips it; off-centre a can spins away; low on a drum it only rocks. (Twice what a
	# real one carries, which is about what it looks like it ought to be, and kept from burying a thing in the ground)
	var dn := dir.normalized()
	if dn.y < -0.25:
		dn = Vector3(dn.x, -0.25, dn.z).normalized()
	# (and a thing the weight of a tyre is given enough to be seen to jump; past that, weight tells: a drum rocks)
	var j := 8.0 * force * (1.0 + minf(b.mass, 9.0) * 0.36)
	var most := 9.0 * b.mass
	b.apply_impulse(dn * minf(j, most) + Vector3.UP * minf(j * 0.22, b.mass * 2.2), (at - b.global_position).limit_length(0.5))
	# (build 66) a bottle goes to pieces at the first round; a hubcap spins off flat
	if String(b.get_meta("kind", "")) == "bottle":
		shatter(b)
		return true
	if String(b.get_meta("kind", "")) == "hubcap":
		b.angular_velocity = b.global_transform.basis.y * 25.0 * force
	var kn := String(b.get_meta("kind", ""))
	if (kn == "block" and force > 1.4) or (kn == "plank" and randf() < 0.35 * force) or (kn == "paint" and randf() < 0.6):
		break_up(b, at, dn * 2.5 * force)
		return true
	# build 31: a crate takes three or four rounds and comes apart
	if String(b.get_meta("kind", "")) == "crate":
		b.set_meta("hp", float(b.get_meta("hp", 3.5)) - force)
		if float(b.get_meta("hp")) <= 0.0:
			splinter(b, dir * 4.0)
	return true

# (build 37) a round that met something else right at a loose thing (a drawn shape of the old map round it, a
# vis shape, another collider overlapping it) still sends it: the nearest one within a hand's width of where it hit
static func shot_near(at: Vector3, dir: Vector3, force := 1.0) -> bool:
	if inst == null or not inst.is_inside_tree():
		return false
	var sp := inst.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.35
	q.shape = sh
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = 1
	var best: RigidBody3D = null
	var bd := 1e9
	for r in sp.intersect_shape(q, 8):
		var c = r.get("collider")
		if c is RigidBody3D and (c as Node).is_in_group("havoc"):
			var d := (c as Node3D).global_position.distance_to(at)
			if d < bd:
				bd = d
				best = c
	if best == null:
		return false
	return shot(best, at, dir, force)

# build 31: a crate broken: its boards flying, a puff of dust and splinters, gone in a while
static func splinter(b: RigidBody3D, vel: Vector3) -> void:
	if not is_instance_valid(b) or b.has_meta("broken"):
		return
	b.set_meta("broken", true)
	var at := b.global_transform
	var par := b.get_parent()
	var wood := (inst._mat("crate", Color(0.5, 0.38, 0.24), 0.9) if inst else StandardMaterial3D.new())
	var boards := [[Vector3(0, 0.26, 0), Vector3(0.55, 0.04, 0.55)], [Vector3(0, -0.26, 0), Vector3(0.55, 0.04, 0.55)],
		[Vector3(0.26, 0, 0), Vector3(0.04, 0.5, 0.55)], [Vector3(-0.26, 0, 0), Vector3(0.04, 0.5, 0.55)],
		[Vector3(0, 0, 0.26), Vector3(0.5, 0.5, 0.04)], [Vector3(0, 0, -0.26), Vector3(0.5, 0.5, 0.04)]]
	for bd in boards:
		# each side in two or three boards
		var sz: Vector3 = bd[1]
		var n := 2 + randi() % 2
		for k in n:
			var s := sz
			var o: Vector3 = bd[0]
			var long_ax := 0 if s.x > 0.3 else 2
			if long_ax == 0:
				s.z = sz.z / n
				o.z += (k - (n - 1) * 0.5) * s.z
			else:
				s.x = maxf(sz.x / n, 0.04) if sz.x > 0.3 else sz.x
				s.y = sz.y / n
				o.y += (k - (n - 1) * 0.5) * s.y
			var p := RigidBody3D.new()
			p.mass = 0.6
			p.collision_layer = 1
			p.collision_mask = 1
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = s * 0.96
			cs.shape = bs
			p.add_child(cs)
			var mi := MeshInstance3D.new()
			mi.mesh = _box(s * 0.96)
			mi.material_override = wood
			p.add_child(mi)
			par.add_child(p)
			p.global_transform = at * Transform3D(Basis(), o)
			var away := (p.global_position - at.origin).normalized()
			p.linear_velocity = vel * 0.4 + away * randf_range(2.0, 4.5) + Vector3.UP * randf_range(1.0, 3.0)
			p.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
			p.get_tree().create_timer(randf_range(14.0, 22.0)).timeout.connect(func():
				if is_instance_valid(p):
					p.queue_free())
	if Game.main:
		Game.main._puff(at.origin, Vector3.UP, Color(0.55, 0.45, 0.32, 0.8), 14, 2.5)
	Sfx.play_at("land_wood2", at.origin, 1.0, randf_range(1.1, 1.3))
	Sfx.play_at("p_thud1", at.origin, -4.0, 1.3)
	b.queue_free()

# (build 66) a bottle smashed: shards of its glass flung out, a tinkle, gone in a while
static func shatter(b: RigidBody3D) -> void:
	if not is_instance_valid(b) or b.has_meta("broken"):
		return
	b.set_meta("broken", true)
	var at := b.global_position
	var par := b.get_parent()
	var gm := StandardMaterial3D.new()
	gm.albedo_color = b.get_meta("glass", Color(0.35, 0.2, 0.08, 0.75))
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 9:
		var p := RigidBody3D.new()
		p.mass = 0.03
		p.collision_layer = 0
		p.collision_mask = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var sz := Vector3(randf_range(0.015, 0.05), 0.004, randf_range(0.015, 0.05))
		bs.size = sz + Vector3(0, 0.006, 0)
		cs.shape = bs
		p.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = _box(sz)
		mi.material_override = gm
		p.add_child(mi)
		par.add_child(p)
		p.global_position = at + Vector3(randf_range(-0.03, 0.03), randf_range(0.0, 0.15), randf_range(-0.03, 0.03))
		p.linear_velocity = Vector3(randf_range(-2.5, 2.5), randf_range(1.0, 3.5), randf_range(-2.5, 2.5))
		p.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
		p.get_tree().create_timer(randf_range(8.0, 14.0)).timeout.connect(func():
			if is_instance_valid(p):
				p.queue_free())
	Sfx.play_at("o_glass", at, -3.0, randf_range(1.2, 1.5))
	b.queue_free()

# a blast: everything in reach thrown outward and up, harder the closer it was
static func blast(at: Vector3, r: float, force := 1.0) -> void:
	# (build 31: and the dead lying near it)
	Ragdoll.blast(at, r * 1.4, force)
	if inst == null or not is_instance_valid(inst):
		return
	for b in inst.get_tree().get_nodes_in_group("havoc"):
		var rb := b as RigidBody3D
		var dv := rb.global_position - at
		var dd := dv.length()
		if dd > r * 1.4:
			continue
		var k := (1.0 - dd / (r * 1.4)) * force
		# (build 105) what's behind a wall is behind a wall; what isn't is pushed by how much of it faces the blast, not by its
		# weight, so the light and the broad (a cone, a crate) go a long way and a cinder block hardly at all
		if dd > 1.2 and Soundscape.walled(at + Vector3.UP * 0.4, rb.global_position + Vector3.UP * 0.1):
			continue
		var kn := String(rb.get_meta("kind", ""))
		if (kn == "bottle" and dd < r) or (kn in ["crate", "plank", "paint"] and dd < r * 0.6) or (kn == "block" and dd < r * 0.35):
			break_up(rb, at, (dv.normalized() + Vector3.UP * 0.7) * 7.0 * k)
			continue
		rb.sleeping = false
		rb.continuous_cd = true
		var wide: float = {"tyre": 0.16, "cone": 0.14, "bucket": 0.09, "can": 0.013, "crate": 0.3, "fuelcan": 0.11, "drum": 0.5, "block": 0.08, "plank": 0.25, "hubcap": 0.11, "paint": 0.036}.get(kn, 0.1)
		var push := (dv + Vector3.UP * (0.5 + dd * 0.35)).normalized() * minf(wide * 620.0 * k, rb.mass * 17.0)
		rb.apply_impulse(push, Vector3(randf_range(-0.12, 0.12), randf_range(-0.05, 0.15), randf_range(-0.12, 0.12)))

# a body walking (or driving) into one: it's shoved along the way it was going
static func bump(c: Object, push: Vector3) -> void:
	if not (c is RigidBody3D) or not (c as RigidBody3D).is_in_group("havoc"):
		return
	var b := c as RigidBody3D
	b.sleeping = false
	# (build 105) as much as a leg can shove, down where the leg is: a can skitters, a cone goes over, a drum hardly stirs
	b.apply_impulse(push * minf(b.mass, 4.0) * 0.55 + Vector3.UP * minf(b.mass, 2.0) * 0.25, Vector3(0, -0.08, 0))

# (build 37: "weathered props aren't able to move"): a thing put down before the old map's boxes round it had loaded
# could find itself inside one once they did, and never move again however it was shot. Each one near you is looked
# at once its ground is in: one whose middle is inside a box (not the ground, not a floor) is taken away
var wedged := 0
func _unwedge(pp: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.1
	q.shape = sh
	q.collision_mask = 1
	for k in live:
		for b in live[k]:
			if not is_instance_valid(b) or (b as Node).has_meta("ok"):
				continue
			var rb := b as RigidBody3D
			if rb.global_position.distance_to(pp) > 60.0:
				continue
			# (only once the old map's shapes round it are in)
			if Game.main and Game.main.chunks and not Game.main.chunks.vis_ready(Game.main.chunks.key_of(rb.global_position)):
				continue
			rb.set_meta("ok", true)
			q.transform = Transform3D(Basis(), rb.global_position + Vector3.UP * 0.18)
			q.exclude = [rb.get_rid()]
			for r in space.intersect_shape(q, 6):
				var c = r.get("collider")
				if c == null or c is RigidBody3D or c is CharacterBody3D:
					continue
				var t := PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(r.rid, int(r.shape)))
				if t == PhysicsServer3D.SHAPE_BOX or t == PhysicsServer3D.SHAPE_CONVEX_POLYGON or t == PhysicsServer3D.SHAPE_CYLINDER:
					wedged += 1
					rb.queue_free()
					break

