class_name DreamTests
# (build 62) checks and pictures for the dream city (1923 Meridian), run with
#   --b59test --b62 [--b64ground="x,z;..." (what a ray down there hits)] [--b62info] [--b62shots="x,y,z,lx,ly,lz,file;..."] [--b62perf]
# --b62shots puts a camera of its own (a field "think" sets off an intrusive thought just before the next shot) at (x, y, z) looking at (lx, ly, lz); a first field of "hats" or "horses" first
# lines up townsfolk in each hat, or the horses, on the plaza's south lawn for a close look.

static func run(main: Node) -> void:
	var out: Array = []
	var args := OS.get_cmdline_user_args()
	var L: DreamLife = DreamLife.inst
	for a in args:
		if a == "--b62info":
			_info(out)
		if a.begins_with("--b62shots="):
			await _shots(main, a.trim_prefix("--b62shots="))
		if a == "--b62perf":
			await _perf(main, out)
		if a == "--b62check":
			await _check(main, L, out)
		if a.begins_with("--b64ground="):
			await main.get_tree().physics_frame
			var space: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
			for e in a.trim_prefix("--b64ground=").split(";"):
				var f := e.split(",")
				var q := PhysicsRayQueryParameters3D.create(Vector3(float(f[0]), 12.0, float(f[1])), Vector3(float(f[0]), -2.0, float(f[1])))
				var hit := space.intersect_ray(q)
				out.append("ground %s -> %s" % [e, str(hit.get("position", "none")) + " " + str(hit.get("collider", ""))])
	for l in out:
		print("B62TEST ", l)

static func _info(out: Array) -> void:
	var m: Node3D = DreamLife.townsfolk({"fem": false, "hat": "fedora"}, 5)
	DreamLife.inst.add_child(m)
	var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
	for i in sk.get_bone_count():
		var g := sk.get_bone_global_rest(i)
		out.append("bone %d %s p%d %s" % [i, sk.get_bone_name(i), sk.get_bone_parent(i), str(g.origin.snapped(Vector3.ONE * 0.01))])
	for fem in [false, true]:
		for hair in (["Hair_Bob", "Hair_SlickBack", "Hair_Long"] if fem else ["Hair_Buzzed", "Hair_SlickBack", "Hair_Balding"]):
			var p: Node3D = DreamLife.townsfolk({"fem": fem, "hat": ""}, 5)
			DreamLife.inst.add_child(p)
			Humanoid.add_hair(p, hair, Color.BLACK, "")
			var psk := p.find_child("Skeleton3D", true, false) as Skeleton3D
			out.append("%s %s head %s" % ["F" if fem else "M", hair, str(psk.get_bone_global_rest(psk.find_bone("Head")).origin)])
			for g in p.find_children("*", "MeshInstance3D", true, false):
				var mi := g as MeshInstance3D
				var ab := mi.get_aabb()
				if ab.end.y > 1.5:
					# the top of the head: points above 1.55, their extents
					var lo := Vector3(9, 9, 9)
					var hi := Vector3(-9, -9, -9)
					for si in mi.mesh.get_surface_count():
						var arr := mi.mesh.surface_get_arrays(si)
						for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
							if v.y > 1.55:
								lo = lo.min(v)
								hi = hi.max(v)
					out.append("   %s %s..%s" % [mi.name, str(lo.snapped(Vector3.ONE * 0.005)), str(hi.snapped(Vector3.ONE * 0.005))])
			p.queue_free()
	var ap := m.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var sit: Array = []
	for n in ap.get_animation_list():
		if "Sit" in n or "Rid" in n or "Driv" in n:
			sit.append(n)
	out.append("anims %d, sitting %s" % [ap.get_animation_list().size(), str(sit)])
	m.queue_free()

static func _shots(main: Node, spec: String) -> void:
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 50.0
	cam.near = 0.05
	cam.far = 900.0
	for e in spec.split(";"):
		var f: PackedStringArray = e.split(",")
		if f.size() == 1 and f[0] == "hats":
			_hat_lineup()
			continue
		if f.size() == 1 and f[0] == "horses":
			_horse_lineup()
			continue
		# (build 64) "think": the next shot is taken in the middle of one of the dream's intrusive thoughts
		if f.size() == 1 and f[0] == "think":
			for t in main.get_tree().root.find_children("*", "DreamThoughts", true, false):
				t.call("_think")
			continue
		if f.size() < 7:
			continue
		var at := Vector3(float(f[0]), float(f[1]), float(f[2]))
		var look := Vector3(float(f[3]), float(f[4]), float(f[5]))
		main.call("_tp", at.x, at.z)
		await main.get_tree().process_frame
		main.player.visible = false
		cam.global_position = at
		cam.look_at(look)
		cam.make_current()
		await main.call("_wait", 40)
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png(f[f.size() - 1])
	cam.queue_free()

const PERF_VIEWS := [["Founders Ave to the station", 3988.0, -40.0, 0.35], ["the plaza and the clock tower", 4012.0, 24.0, 0.45],
	["Market Street", 3992.0, 42.5, -1.5708], ["on the plaza lawn", 4021.0, -21.0, -1.2],
	["the wharf", 4000.0, 128.0, 3.1416], ["the docks looking back", 4010.0, 140.0, 0.0],
	["station front", 4000.0, -100.0, 0.0], ["station platform", 4000.0, -166.0, 1.5708]]
static func _perf(main: Node, out: Array) -> void:
	var census := OS.get_cmdline_user_args().has("--b62census")
	for v in PERF_VIEWS:
		await main._tp(float(v[1]), float(v[2]))
		main.player.yaw = float(v[3])
		main.player.pitch = 0.0
		for i in 40:
			await main.get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		var dc := 0.0
		var obj := 0.0
		var prim := 0.0
		for i in 40:
			await main.get_tree().process_frame
			dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prim += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			obj += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		out.append("view %s: %.1f ms, %d draws, %d objects, %dk tris" % [String(v[0]), (Time.get_ticks_msec() - t0) / 40.0, int(dc / 40.0), int(obj / 40.0), int(prim / 40000.0)])
		if census:
			main._b59_census(out)
		main.get_viewport().get_texture().get_image().save_png("/mnt/project-files/ashfall-1923/b62/perf_%d.png" % PERF_VIEWS.find(v))

static func _check(main: Node, L: DreamLife, out: Array) -> void:
	pass

# six horses in a row across Second Street (z -40), one of each coat, some walking on the spot, a rider on the third
static func _horse_lineup() -> void:
	var L: DreamLife = DreamLife.inst
	for i in 6:
		var n := Node3D.new()
		L.add_child(n)
		n.position = Vector3(3988.0 + i * 4.5, 0.0, -40.0)
		n.rotation.y = PI * 0.5
		var h := L.horse(n, i, ["", "harness", "saddle"][i % 3])
		if i % 2 == 1:
			h.walk(1.6 if i < 4 else 3.6)
		if i == 2:
			var r := DreamLife.townsfolk({"fem": false, "hat": "fedora"}, 77)
			h.mount(r)
	# a motor car with its driver
	var car: Node3D = L.dream._car(Color(0.12, 0.14, 0.22))
	car.position = Vector3(4008.0, 0.0, -45.0)
	car.rotation.y = PI * 0.5
	L.car_crew.append(L._car_driver(car, 99))
	# and a man on a crate, to see the sitting pose meet a seat
	var c := Dream.kit()
	c.box("plank_v", Vector3(3988.0, 0.25, -44.0), Vector3(0.6, 0.5, 0.5), 0)
	var cn := Node3D.new()
	L.add_child(cn)
	c.commit(cn)
	var m := DreamLife.townsfolk({"fem": false, "hat": "bowler"}, 78)
	var sn := Node3D.new()
	L.add_child(sn)
	sn.position = Vector3(3988.0, 0.0, -44.0)
	sn.rotation.y = PI * 0.5
	sn.add_child(m)
	DreamLife.seat(m, Vector3(0, 0.5, 0))

# a row of townsfolk in each hat on Second Street (z -40), facing south, for close pictures: men in the five men's
# hats, then women in cloches
static func _hat_lineup() -> void:
	var L: DreamLife = DreamLife.inst
	var hats := ["fedora", "bowler", "boater", "flatcap", "cap", "cloche", "cloche", "cloche"]
	for i in hats.size():
		var fem: bool = hats[i] == "cloche"
		var m := DreamLife.townsfolk({"fem": fem, "hat": hats[i]}, 300 + i * 7)
		L.add_child(m)
		m.scale = Vector3.ONE * (0.96 if fem else 1.0)
		m.position = Vector3(3992.0 + i * 0.9, 0.0, -40.0)
		m.rotation.y = -atan2(DreamLife._model_fwd.x, DreamLife._model_fwd.z) + PI
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			ap.play("Idle")
