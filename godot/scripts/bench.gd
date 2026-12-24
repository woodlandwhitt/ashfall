# (build 101) Benchmarks for the frame rate, run from the command line only:
#   --gpubench[=DIR] [--spots=x:z:yaw;...] [--reps=n]: stands at each spot at the quality given (--quality=3) and
#     reports the graphics chip's own time for the 3D picture, draws and triangles; with DIR, a picture of each
#   --cpubench [--spots=...]: the same spots, the time of a whole frame with nothing holding it (run with --headless
#     so that only the game's own work is left), and how evenly the camera moves while walking
class_name Bench
extends RefCounted

const SPOTS := [[-140.0, 108.0, -1.57, "dustwell_street"], [-95.0, 108.0, 0.6, "dustwell_square"], [0.0, 160.0, 0.0, "open_ground"], [50.2, 235.0, -1.57, "snake_den"]]

static func spots() -> Array:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--spots="):
			var out: Array = []
			for s in String(a).trim_prefix("--spots=").split(";"):
				var v := s.split(":")
				out.append([float(v[0]), float(v[1]), float(v[2]) if v.size() > 2 else 0.0, "spot_%s_%s" % [v[0], v[1]]])
			return out
	return SPOTS

static func _ready_up(main: Node) -> void:
	# (--noaa: without the anti-aliasing, which the software renderer here can't do at any speed)
	if OS.get_cmdline_user_args().has("--noaa"):
		main.get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	pipes("at start")
	for i in 2:
		await main.get_tree().process_frame
		pipes("frame %d" % i)
	Game.booted = true
	Game.flags["leftVault"] = 1
	Game.dev["god"] = true
	Game.dev["peace"] = true
	await main._wait(20)
	if main.hud.screens.is_open():
		main.hud.screens.close()
	main.get_tree().paused = false
	Game.paused = false

static func gpu(main: Node, dir: String) -> void:
	await _ready_up(main)
	var tree := main.get_tree()
	var rid := main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var tot := 0.0
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--time="):
			Game.time = float(String(a).trim_prefix("--time="))
	var at := spots()
	# (--folk=n: and n people of the place, from arm's length)
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--folk="):
			for n in int(String(a).trim_prefix("--folk=")):
				at.append([0.0, 0.0, 0.0, "folk_%d" % n, n])
	for s in at:
		if (s as Array).size() > 4:
			var who: Node3D = main.npcs[int(s[4]) * 5 % main.npcs.size()]
			var f := who.global_position + Vector3(0, 0, 1.7)
			s = [f.x, f.z, 0.0, s[3]]
		await main._tp(s[0], s[1])
		main.player.yaw = s[2]
		main.player.pitch = 0.0
		await main._wait(25)
		pipes(String(s[3]))
		seed(7)
		var ms: Array = []
		for i in 9:
			await tree.process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		ms.sort()
		var med: float = ms[ms.size() / 2]
		tot += med
		print("GPUBENCH %-18s %.1f ms (least %.1f) draws %d tris %dk" % [s[3], med, ms[0], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)])
		if dir != "":
			await RenderingServer.frame_post_draw
			main.get_viewport().get_texture().get_image().save_png(dir.path_join(String(s[3]) + ".png"))
	print("GPUBENCH total %.1f ms" % tot)

# (the game's own work in a frame: from its first physics step, or its process, to the last _process of all)
class Work extends Node:
	var t0 := 0
	var steps := 0
	var plain: Array = []      # frames with no physics step in them (ms)
	var stepped: Array = []    # frames with one
	func _ready() -> void:
		process_priority = 100000
		get_tree().physics_frame.connect(func():
			steps += 1
			if t0 == 0:
				t0 = Time.get_ticks_usec())
		get_tree().process_frame.connect(func():
			if t0 == 0:
				t0 = Time.get_ticks_usec())
	func _process(_d: float) -> void:
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if steps == 0:
			plain.append(ms)
		elif steps == 1:
			stepped.append(ms)
		t0 = 0
		steps = 0

static func cpu(main: Node) -> void:
	await _ready_up(main)
	Engine.max_fps = 0
	main.dyn_res.on = false
	var mean := func(a: Array) -> float: return a.reduce(func(x, y): return x + y, 0.0) / maxf(1.0, a.size())
	for s in spots():
		await main._tp(s[0], s[1])
		main.player.yaw = s[2]
		await main._wait(240)
		seed(7)
		var w := Work.new()
		main.add_child(w)
		await main._wait(1500)
		var a: float = mean.call(w.plain)
		var b: float = mean.call(w.stepped)
		print("CPUBENCH %-18s drawn frame %.2f ms, a physics step %.2f ms: at 30 fps %.2f ms a frame (%d and %d frames)" % [s[3], a, b - a, a + 2.0 * (b - a), w.plain.size(), w.stepped.size()])
		w.queue_free()

# --gpusplit: at each spot, the frame's graphics time with one thing at a time turned off or down
static func split(main: Node) -> void:
	await _ready_up(main)
	var tree := main.get_tree()
	var vp := main.get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var sun: DirectionalLight3D = main.sun
	var sh := func(nm: String) -> void:
		for i in 4:
			await tree.process_frame
		var ms: Array = []
		for i in 9:
			await tree.process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		ms.sort()
		var P := RenderingServer
		print("GPUSPLIT   %-16s %.0f ms (least %.0f) | drawn %d calls %dk tris, shadows %d calls %dk tris" % [nm, ms[4], ms[0],
			P.viewport_get_render_info(rid, P.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, P.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			P.viewport_get_render_info(rid, P.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, P.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
			P.viewport_get_render_info(rid, P.VIEWPORT_RENDER_INFO_TYPE_SHADOW, P.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			P.viewport_get_render_info(rid, P.VIEWPORT_RENDER_INFO_TYPE_SHADOW, P.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
	for s in spots():
		await main._tp(s[0], s[1])
		main.player.yaw = s[2]
		await main._wait(12)
		print("GPUSPLIT ", s[3])
		# (--cut=Tree,Lawn: only those kept out one at a time, by the names of their nodes, three times round)
		var cuts := ""
		for a in OS.get_cmdline_user_args():
			if String(a).begins_with("--cut="):
				cuts = String(a).trim_prefix("--cut=")
		if cuts != "":
			for lap in 3:
				await sh.call("as it is")
				for c in cuts.split(","):
					var gone: Array = []
					for gn in main.get_tree().root.find_children(c, "Node3D", true, false):
						if (gn as Node3D).visible:
							(gn as Node3D).visible = false
							gone.append(gn)
					await sh.call("no " + c)
					for gn in gone:
						(gn as Node3D).visible = true
			continue
		await sh.call("as it is")
		vp.scaling_3d_scale = 0.5
		await sh.call("half resolution")
		vp.scaling_3d_scale = 1.0
		sun.shadow_enabled = false
		await sh.call("no sun shadow")
		sun.shadow_enabled = true
		var g: bool = main.env.glow_enabled
		main.env.glow_enabled = false
		await sh.call("no glow")
		main.env.glow_enabled = g
		var bm: int = main.env.background_mode
		main.env.background_mode = Environment.BG_COLOR
		await sh.call("no sky")
		main.env.background_mode = bm
		main.chunks.visible = false
		await sh.call("no chunks")
		main.chunks.visible = true
		# (build 107) 1923: what each kind of thing costs, by leaving it out
		if Game.area == "dream":
			for q in [["Tree", "trees"], ["Lawn", "grass"], ["Hedge", "hedges"], ["_plain", "windows"], ["_cut", "stonework"], ["_cloth", "awnings"], ["Sea", "sea"], ["Constance", "ship"], ["Goods", "goods"], ["Flowers", "flowers"], ["Ground", "ground"], ["Block_", "blocks"], ["Plaza", "plaza"]]:
				var hid: Array = []
				for gn in Dream.inst.find_children("*%s*" % q[0], "Node3D", true, false):
					if (gn as Node3D).visible:
						(gn as Node3D).visible = false
						hid.append(gn)
				await sh.call("no " + String(q[1]))
				for gn in hid:
					(gn as Node3D).visible = true
			var hid2: Array = []
			for m in main.npcs + [Dream.inst.find_child("DreamLife", true, false)]:
				if m is Node3D and m.visible:
					m.visible = false
					hid2.append(m)
			await sh.call("no townspeople")
			for m in hid2:
				m.visible = true

# what the renderer holds and has compiled (Vulkan): pipelines by why they were made; draw = a hitch as you play
static func pipes(tag: String) -> void:
	var P := Performance
	print("PIPES %s canvas %d mesh %d surface %d draw %d special %d | textures %d MB buffers %d MB, %d objects, %d nodes, static %d MB, t %d" % [tag,
		P.get_monitor(P.PIPELINE_COMPILATIONS_CANVAS), P.get_monitor(P.PIPELINE_COMPILATIONS_MESH), P.get_monitor(P.PIPELINE_COMPILATIONS_SURFACE),
		P.get_monitor(P.PIPELINE_COMPILATIONS_DRAW), P.get_monitor(P.PIPELINE_COMPILATIONS_SPECIALIZATION),
		P.get_monitor(P.RENDER_TEXTURE_MEM_USED) / 1048576.0, P.get_monitor(P.RENDER_BUFFER_MEM_USED) / 1048576.0, P.get_monitor(P.OBJECT_COUNT), P.get_monitor(P.OBJECT_NODE_COUNT), P.get_monitor(P.MEMORY_STATIC) / 1048576.0, Time.get_ticks_msec()])

# ---------------------------------------------------------------- --b101test
# a phone made of numbers: its screen's refresh, the chip's time for a full-resolution frame, the game's own work (ms);
# it shows a frame at the first refresh after it's done, no sooner than the rate held, and like a real one it slows its
# chip down to fill the time it's given. Runs secs of it; returns [late share in the last 20 s, changes in them]
static func _phone(dr: Node, hz: float, gpu: float, cpu: float, secs: float, hitch := 0.0) -> Array:
	var vs := 1000.0 / hz
	var t := 0.0
	var next := hitch
	var n := 0
	var late := 0
	var ch := 0
	while t < secs * 1000.0:
		var g: float = gpu * dr.scale * dr.scale
		var c := cpu
		if hitch > 0.0 and t > next * 1000.0:
			next += hitch
			c = 120.0
		var want: float = 1000.0 / dr.rate()
		var gap := maxf(want, ceilf((maxf(g, c) - 0.01) / vs) * vs)
		if hz / float(dr.rate()) - roundf(hz / float(dr.rate())) > 0.05:
			gap = ceilf((gap - 0.01) / vs) * vs
		var c0: int = dr.changes
		dr.feed(maxf(g, minf(gap * 0.8, g * 2.0)), c, gap)
		t += gap
		if t > (secs - 20.0) * 1000.0:
			n += 1
			ch += dr.changes - c0
			if gap > 1000.0 / dr.rate() * 1.3 and c < 100.0:
				late += 1
	return [float(late) / maxf(1.0, n), ch]

static func steady_test(main: Node) -> void:
	await main._wait(10)
	var bad := 0
	var dr: Node = preload("res://scripts/dyn_res.gd").new()
	dr.apply_on = false
	# [what, Ultra?, resolution, Hz, chip ms, game ms, hitch every s, rate wanted, resolution at least, at most]
	for c in [["fast phone", true, 1.0, 60.0, 12.0, 8.0, 0.0, 60, 1.0, 1.0],
			["chip 22 ms", true, 1.0, 60.0, 22.0, 9.0, 0.0, 30, 1.0, 1.0],
			["chip 22 ms, 120 Hz", true, 1.0, 120.0, 22.0, 9.0, 0.0, 40, 1.0, 1.0],
			["chip 45 ms", true, 1.0, 60.0, 45.0, 9.0, 0.0, 30, 0.7, 0.85],
			["chip 80 ms", true, 1.0, 60.0, 80.0, 9.0, 0.0, 30, 0.6, 0.65],
			["game 25 ms", true, 1.0, 60.0, 9.0, 25.0, 0.0, 30, 1.0, 1.0],
			["a hitch every 2 s", true, 1.0, 60.0, 12.0, 8.0, 2.0, 60, 1.0, 1.0],
			["Medium, chip 38 ms", false, 0.78, 60.0, 38.0, 8.0, 0.0, 60, 0.55, 0.65]]:
		dr.configure(true, c[2], 60, c[1], c[3])
		var r := _phone(dr, c[3], c[4], c[5], 120.0, c[6])
		var ok: bool = dr.rate() == int(c[7]) and dr.scale >= float(c[8]) - 0.01 and dr.scale <= float(c[9]) + 0.01 and float(r[0]) < 0.08
		bad += 0 if ok else 1
		print("B101TEST %-20s holds %d at %d%%, %.0f%% of frames late, %d changes in the last 20 s%s" % [c[0], dr.rate(), roundi(dr.scale * 100.0), float(r[0]) * 100.0, r[1], "" if ok else " (fail)"])
	# a heavy minute, then an easy one: back up
	dr.configure(true, 1.0, 60, true, 60.0)
	_phone(dr, 60.0, 45.0, 9.0, 60.0)
	var low := "%d at %d%%" % [dr.rate(), roundi(dr.scale * 100.0)]
	_phone(dr, 60.0, 11.0, 8.0, 400.0)
	var back: bool = dr.rate() == 60 and is_equal_approx(dr.scale, 1.0)
	bad += 0 if back else 1
	print("B101TEST heavy %s, then easy: %d at %d%%%s" % [low, dr.rate(), roundi(dr.scale * 100.0), "" if back else " (fail)"])
	dr.free()
	# Ultra has it on, with a cap; off in the menu lets go of the cap's steps
	var q0: int = main.quality
	var cu: Dictionary = Quality.custom.duplicate()
	Quality.custom = {}
	main.set_quality(3)
	var u: bool = main.dyn_res.on and main.dyn_res.keep_look and Engine.max_fps == 60
	Quality.custom = {"dyn": 0, "fps": 0}
	main.set_quality(3)
	var off: bool = not main.dyn_res.on and Engine.max_fps == 0
	Quality.custom = cu
	main.set_quality(q0)
	bad += 0 if u and off else 1
	print("B101TEST Ultra steady from 60 %s, off in the menu %s%s" % [str(u), str(off), "" if u and off else " (fail)"])
	# walking: how evenly the view goes by at rates that don't fit the sixty steps a second
	await _ready_up(main)
	main.dyn_res.on = false
	for sm in [false, true]:
		main.player.smooth_view = sm
		var said: Array = []
		for fps in [45, 40, 60]:
			await main._tp(0.0, 160.0)
			main.player.yaw = 0.0
			Engine.max_fps = fps
			Game.touch_move = Vector2(0, -1)
			await main._wait(50)
			var sp: Array = []
			var at := Vector2.INF
			for i in 150:
				await main.get_tree().process_frame
				# (the steps are done, the view not yet set: where this frame will put it)
				var v3: Vector3 = main.player.global_position + main.player._smooth_off()
				var p := Vector2(v3.x, v3.z)
				if at != Vector2.INF:
					sp.append(p.distance_to(at) / maxf(0.001, main.get_process_delta_time()))
				at = p
			Game.touch_move = Vector2.ZERO
			var mean := 0.0
			for v in sp:
				mean += v / sp.size()
			var dev := 0.0
			for v in sp:
				dev += (v - mean) * (v - mean) / sp.size()
			said.append("%d fps %.0f%%" % [fps, sqrt(dev) / maxf(mean, 0.01) * 100.0])
			if sm and fps < 60 and sqrt(dev) / maxf(mean, 0.01) > 0.2:
				bad += 1
		print("B101TEST the view's speed wobbles by (walking, %s): %s" % ["smoothed" if sm else "as before", ", ".join(said)])
	print("B101TEST %s" % ("all as wanted" if bad == 0 else "%d (fail)" % bad))

# --who [--spots=..] [--fight]: every node's own work by script, timed on every frame: its average a frame, its worst
# frame, and how many ran; main.gd's part by part ("main:..."), from the marks it leaves when Bench.marks is set. With
# --fight, five raiders are put round you at each spot and you're hurt but can't die.
static var marks = null
class Who extends Node:
	var stat := {}         # name -> [sum ms, worst ms, frames, calls]
	var frame := {}
	var frames := 0
	var worst: Array = []  # [ms, {name: ms}]
	var held := {}         # node id -> [node, has _process, has _physics_process]
	var on := false
	func _ready() -> void:
		process_priority = -100000
		process_physics_priority = -100000
	func take() -> void:
		for n in get_tree().root.find_children("*", "", true, false):
			var id := n.get_instance_id()
			if held.has(id) or n == self or n.get_script() == null or n is SkeletonModifier3D:
				continue
			var a := n.is_processing()
			var b := n.is_physics_processing()
			if (a and n.has_method("_process")) or (b and n.has_method("_physics_process")):
				held[id] = [n, a and n.has_method("_process"), b and n.has_method("_physics_process"), String((n.get_script() as Script).resource_path).get_file().get_basename()]
				n.set_process(false)
				n.set_physics_process(false)
	func add(k: String, ms: float) -> void:
		frame[k] = float(frame.get(k, 0.0)) + ms
	func _run(which: int, d: float) -> void:
		for id in held.keys():
			var h: Array = held[id]
			if not is_instance_valid(h[0]) or not (h[0] as Node).is_inside_tree():
				held.erase(id)
				continue
			if not h[which] or not (h[0] as Node).can_process():
				continue
			var t := Time.get_ticks_usec()
			h[0].call("_process" if which == 1 else "_physics_process", d)
			add(String(h[3]) + ("" if which == 1 else " (physics)"), (Time.get_ticks_usec() - t) / 1000.0)
	func _physics_process(d: float) -> void:
		if on:
			_run(2, d)
	func _process(d: float) -> void:
		if not on:
			return
		_run(1, d)
		if Engine.get_process_frames() % 30 == 0:
			take()
		var pf := Prof.take()
		for k in pf:
			add("part:" + String(k), float(pf[k]) / 1000.0)
		if Bench.marks is Dictionary:
			for k in Bench.marks:
				add("main:" + String(k), Bench.marks[k])
			Bench.marks.clear()
		var tot := 0.0
		for k in frame:
			if not String(k).contains(":"):
				tot += float(frame[k])
			var s: Array = stat.get_or_add(k, [0.0, 0.0, 0])
			s[0] += float(frame[k])
			s[1] = maxf(s[1], frame[k])
			s[2] += 1
		worst.append([tot, frame])
		if worst.size() > 60:
			worst.sort_custom(func(a, b): return a[0] > b[0])
			worst.resize(12)
		frame = {}
		frames += 1

static func who(main: Node) -> void:
	await _ready_up(main)
	var fight := OS.get_cmdline_user_args().has("--fight")
	Engine.max_fps = 30
	main.dyn_res.on = false
	if OS.get_cmdline_user_args().has("--slip"):
		Engine.time_scale = 0.93      # (once-a-second work out of step with the once-a-second profiler)
	for s in spots():
		await main._tp(s[0], s[1])
		main.player.yaw = s[2]
		if fight:
			Game.dev["peace"] = false
			for i in 5:
				var a := TAU * i / 5.0
				var e = load("res://scripts/enemy.gd").new()
				main.add_child(e)
				e.setup({"type": "raider", "id": "bench%d" % i, "x": float(s[0]) + cos(a) * 14.0, "z": float(s[1]) + sin(a) * 14.0, "hostile": true}, Game.region.etypes["raider"])
				e.hostile = true
				main.enemies.append(e)
				e.alert()
				e.state = "chase"
		await main._wait(120)
		var w := Who.new()
		main.get_tree().root.add_child(w)
		marks = {}
		Prof.on = true
		Prof.take()
		w.take()
		w.on = true
		var rid: RID = main.get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		var rc := 0.0
		var pr := 0.0
		var ph := 0.0
		var N := 900
		for a in OS.get_cmdline_user_args():
			if String(a).begins_with("--frames="):
				N = int(String(a).trim_prefix("--frames="))
		for i in N:
			await main.get_tree().process_frame
			rc += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
			pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		w.on = false
		var tot := 0.0
		for k in w.stat:
			if not String(k).contains(":"):
				tot += float(w.stat[k][0])
		print("WHO %s: %d frames at 30; scripts %.2f ms a frame; engine says process %.2f, a physics step %.2f; drawing's CPU side %.2f ms; draws %d, objects %d, nodes %d" % [s[3], w.frames, tot / w.frames, pr / N, ph / N, rc / N,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		var ks: Array = w.stat.keys()
		ks.sort_custom(func(a, b): return w.stat[a][0] > w.stat[b][0])
		for k in ks.slice(0, 60):
			print("WHO   %-34s avg %.3f  worst %.2f ms" % [k, w.stat[k][0] / w.frames, w.stat[k][1]])
		w.worst.sort_custom(func(a, b): return a[0] > b[0])
		for x in w.worst.slice(0, 9):
			var f: Dictionary = x[1]
			var kk: Array = f.keys()
			kk.sort_custom(func(a, b): return f[a] > f[b])
			var t := ""
			for k in kk.slice(0, 10):
				t += " %s %.1f;" % [k, f[k]]
			print("WHO   slow frame %.1f ms:%s" % [x[0], t])
		for id in w.held:
			var h: Array = w.held[id]
			if is_instance_valid(h[0]):
				(h[0] as Node).set_process(h[1])
				(h[0] as Node).set_physics_process(h[2])
		w.queue_free()
		marks = null

# --herd [--spots=..]: which enemies and people are awake, how far off, and what each kind costs a step
static func herd(main: Node) -> void:
	await _ready_up(main)
	for s in spots():
		await main._tp(s[0], s[1])
		await main._wait(200)
		var rows: Array = []
		for arr in [main.enemies, main.npcs]:
			for e in arr:
				if not is_instance_valid(e) or not e.is_physics_processing():
					continue
				e.set_physics_process(false)
				var us := 0
				for i in 60:
					var t := Time.get_ticks_usec()
					e._physics_process(1.0 / 60.0)
					us += Time.get_ticks_usec() - t
				e.set_physics_process(true)
				rows.append([us / 60.0, "%s %s %.0f m, %s, dead %s, floor %s, anim %s" % [e.get("type") if e.get("type") else "npc", e.get("eid") if e.get("eid") else e.get("id"), e.global_position.distance_to(main.player.global_position), e.get("state") if e.get("state") else e.get("life"), e.get("dead"), e.is_on_floor(), e.get("near")]])
		rows.sort_custom(func(a, b): return a[0] > b[0])
		var tot := 0.0
		for r in rows:
			tot += r[0]
		print("HERD %s: %d of them, %.2f ms a step" % [s[3], rows.size(), tot / 1000.0])
		for r in rows.slice(0, 24):
			print("HERD   %.0f us  %s" % r)

# --draws [--spots=..]: how many draws and how much CPU time each kind of thing takes, by hiding one kind at a time
static func draws(main: Node) -> void:
	await _ready_up(main)
	main.dyn_res.on = false
	main.get_viewport().scaling_3d_scale = 0.3
	var rid: RID = main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for s in spots():
		await main._tp(s[0], s[1])
		main.player.yaw = s[2]
		await main._wait(90)
		main.get_tree().paused = true
		var m := func() -> Array:
			for i in 4:
				await main.get_tree().process_frame
			var c := 0.0
			for i in 8:
				await main.get_tree().process_frame
				c += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
			return [c / 8.0, RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
		var b: Array = await m.call()
		print("DRAWS %s: cpu %.2f ms; seen %d, shadow %d, screen %d" % [s[3], b[0], b[1], b[2], b[3]])
		var sun: DirectionalLight3D = main.atmos.sun
		print("DRAWS   sun: mode %d, distance %.0f, splits %.2f %.2f %.2f" % [sun.directional_shadow_mode, sun.directional_shadow_max_distance, sun.directional_shadow_split_1, sun.directional_shadow_split_2, sun.directional_shadow_split_3])
		var kinds := {"the hud": [main.hud], "people": main.npcs, "creatures": main.enemies, "loose things": [main.objects], "settlements": [main.frontier]}
		var gr := []
		var gl := []
		var fl := []
		for k in main.chunks.loaded:
			for c in main.chunks.loaded[k].get_children():
				if String(c.name).begins_with("Ground"): gr.append(c)
				elif main.chunks.loaded[k].has_meta("glb") and c == main.chunks.loaded[k].get_meta("glb"): gl.append(c)
				else: fl.append(c)
		kinds["ground"] = gr
		kinds["old map pieces"] = gl
		kinds["grass, trees"] = fl
		kinds["far ground"] = main.chunks.coarse.values().filter(func(x): return x.visible)
		for k in kinds:
			var was := []
			for n in kinds[k]:
				if is_instance_valid(n) and n.get("visible"):
					was.append(n)
					n.visible = false
			var a: Array = await m.call()
			for n in was:
				n.visible = true
			print("DRAWS   without %-16s cpu %+.2f ms; seen %+d, shadow %+d, screen %+d" % [k, a[0] - b[0], a[1] - b[1], a[2] - b[2], a[3] - b[3]])
		sun.shadow_enabled = false
		var a: Array = await m.call()
		sun.shadow_enabled = true
		print("DRAWS   without %-16s cpu %+.2f ms; seen %+d, shadow %+d" % ["sun's shadows", a[0] - b[0], a[1] - b[1], a[2] - b[2]])
		main.get_tree().paused = false

# --b103test: what build 103 does in fewer steps comes out the same as the long way
static func same_test(main: Node) -> void:
	await _ready_up(main)
	var out: Array = []
	var P = main.player
	await main._tp(-95.0, 108.0)
	var tw := Time.get_ticks_msec()
	while (not main.chunks.vis_q.is_empty() or Game.nav_inflight > 0) and Time.get_ticks_msec() - tw < 90000:
		await main.get_tree().process_frame
	await main._wait(90)
	# rays: the list of old boxes kept, against the list made afresh
	seed(3)
	var bad := 0
	var hits := 0
	for i in 400:
		var a: Vector3 = P.global_position + Vector3(randf_range(-40, 40), randf_range(0.5, 6.0), randf_range(-40, 40))
		var b := a + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.2), randf_range(-1, 1)).normalized() * 50.0
		var h: Dictionary = main.shot_ray(a, b, 1)
		main._ray_gen = -1
		var h2: Dictionary = main.shot_ray(a, b, 1)
		if h.is_empty() != h2.is_empty() or (not h.is_empty() and (h.position as Vector3).distance_to(h2.position) > 0.001):
			bad += 1
		if not h.is_empty():
			hits += 1
	out.append("400 shots traced with the kept list and a fresh one: %d hit something, %d differ%s" % [hits, bad, "" if bad == 0 and hits > 100 else " (fail)"])
	# a piece of the map taken out of sight, in more slices than a shot has goes: what's behind it is still struck
	var big: MeshInstance3D = null
	var most := 0
	for k in main.chunks.loaded:
		for m in (main.chunks.loaded[k] as Node).find_children("*", "MeshInstance3D", true, false):
			var c: int = m.get_children().filter(func(o): return o.has_meta("vis")).size()
			if c > most and m.is_visible_in_tree():
				most = c
				big = m
	if big:
		var bb := big.global_transform * big.get_aabb()
		var top := bb.position.y + bb.size.y + 5.0
		var through := 0
		var tried := 0
		var stopped := 0
		big.visible = false
		var mine: Array = big.get_children().filter(func(o): return o.has_meta("vis")).map(func(o): return o.get_rid())
		for i in 200:
			var from := Vector3(bb.position.x + randf() * bb.size.x, top, bb.position.z + randf() * bb.size.z)
			var to := from + Vector3.DOWN * (bb.size.y + 60.0)
			# (what's struck with the piece's bodies left out by name is what ought to be struck)
			var want: Dictionary = main.shot_ray(from, to, 1, mine)
			var got: Dictionary = main.shot_ray(from, to, 1)
			tried += 1
			if want.is_empty() != got.is_empty() or (not want.is_empty() and (want.position as Vector3).distance_to(got.position) > 0.01):
				through += 1
			elif not want.is_empty():
				stopped += 1
		big.visible = true
		out.append("a hidden piece of %d slices, 200 shots down through it: %d strike what's behind, %d go astray%s" % [most, stopped, through, "" if through == 0 and stopped > 50 and most > 5 else " (fail)"])
	# walkable ground: the pieces round a point, against the whole map
	var tl = main.town
	var off := 0
	var yes := 0
	var far := 0.0
	for i in 300:
		var wide := 35.0 if i % 2 == 0 else 220.0
		var p: Vector3 = P.global_position + Vector3(randf_range(-wide, wide), 0, randf_range(-wide, wide))
		p.y = Game.height(p.x, p.z) + randf_range(0.0, 0.5)
		var c := NavigationServer3D.map_get_closest_point(tl.map, p)
		var want: bool = c.distance_to(p) < 1.2
		if tl.ready_at(p) != want:
			off += 1
		if want:
			yes += 1
		far = maxf(far, absf(tl.closest(p).distance_to(p) - c.distance_to(p)))
	out.append("300 places asked whether they can be walked on: %d can, %d answers differ, nearest walkable place off by %.3f m at most%s" % [yes, off, far, "" if off == 0 and yes > 80 and yes < 290 and far < 0.01 else " (fail)"])
	# loose things: the index against going through every solid
	var wrong := 0
	var n := 0
	for k in main.chunks.loaded:
		var ij: PackedStringArray = String(k).split("_")
		var x0: float = Game.x0 + int(ij[0]) * 64.0
		var z0: float = Game.z0 + int(ij[1]) * 64.0
		var slow: Array = []
		for si in mini(Game.solids_orig, Game.region.solids.size()):
			var s: Array = Game.region.solids[si]
			var cx := (float(s[0]) + float(s[1])) * 0.5
			var cz := (float(s[2]) + float(s[3])) * 0.5
			if cx >= x0 and cx < x0 + 64.0 and cz >= z0 and cz < z0 + 64.0:
				slow.append(s)
		n += slow.size()
		if slow != main.objects._solids_in(k):
			wrong += 1
	out.append("solids filed by piece of ground: %d over %d pieces, %d pieces differ%s" % [n, main.chunks.loaded.size(), wrong, "" if wrong == 0 and n > 50 else " (fail)"])
	# the world in thirty steps a second: the same walk, the same jump, the view even
	# (the frame-rate controller left out of it: it sets the steps back to its own choice in the middle of a walk)
	main.dyn_res.on = false
	var held := [true]
	var walk := func(hz: int) -> Array:
		Engine.physics_ticks_per_second = hz
		await main._tp(0.0, 160.0)
		P.yaw = 0.0
		await main._wait(40)
		var p0: Vector3 = P.global_position
		Game.touch_move = Vector2(0, -1)
		var t := 0.0
		while t < 2.0:
			await main.get_tree().physics_frame
			t += 1.0 / hz
		Game.touch_move = Vector2.ZERO
		var d := Vector2(P.global_position.x - p0.x, P.global_position.z - p0.z).length()
		t = 0.0
		while t < 0.7:
			await main.get_tree().physics_frame
			t += 1.0 / hz
		var y0: float = P.global_position.y
		var top := 0.0
		P.jump()
		t = 0.0
		while t < 1.2:
			await main.get_tree().physics_frame
			t += 1.0 / hz
			top = maxf(top, P.global_position.y - y0)
		held[0] = held[0] and Engine.physics_ticks_per_second == hz
		return [d, top]
	var w60: Array = await walk.call(60)
	var w30: Array = await walk.call(30)
	Engine.physics_ticks_per_second = 60
	out.append("two seconds' walk %.2f m at sixty steps, %.2f m at thirty; a jump %.2f m and %.2f m%s" % [w60[0], w30[0], w60[1], w30[1], "" if absf(w60[0] - w30[0]) < 0.4 and absf(w60[1] - w30[1]) < 0.12 and w60[0] > 4.0 and held[0] else " (fail)"])
	# when it changes over
	var dr = load("res://scripts/dyn_res.gd").new()
	dr.apply_on = false
	var run := func(cpu: float, secs: float) -> int:
		var t := 0.0
		while t < secs:
			var gap := maxf(1000.0 / dr.rate(), cpu)
			dr.feed(8.0, cpu * (0.6 if dr.steps == 30 else 1.0), gap)
			t += gap / 1000.0
		return dr.steps
	dr.configure(true, 1.0, 60, true, 60.0)
	var s1: int = run.call(8.0, 20.0)
	var s2: int = run.call(28.0, 20.0)
	var s3: int = run.call(8.0, 60.0)
	out.append("steps a second: %d with time to spare, %d when the game's work takes 28 ms, %d once it's light again%s" % [s1, s2, s3, "" if s1 == 60 and s2 == 30 and s3 == 60 else " (fail)"])
	dr.free()
	# those at rest wake: a far idle creature turned on you moves at once
	var e = null
	for x in main.enemies:
		if is_instance_valid(x) and not x.dead and not x.fly and not x.caged and x.state == "idle" and (e == null or x.global_position.distance_to(P.global_position) < e.global_position.distance_to(P.global_position)):
			e = x
	if e:
		await main._wait(30)
		e._doze = 14
		e.state = "chase"
		await main.get_tree().physics_frame
		await main.get_tree().physics_frame
		out.append("a resting %s set on you is awake in a step: %s%s" % [e.type, str(e._doze == 0), "" if e._doze == 0 else " (fail)"])
	for l in out:
		print("B103TEST ", l)

# --looks=FILE: pictures from a list of places in one run, a line each: name, camera x y z, what it looks at x y z.
# (y as "+2": that far above the ground there). --hour=H: the time of day; --out=DIR; --hold=N: frames before each
static func looks(main: Node, args: Dictionary) -> void:
	await _ready_up(main)
	main.dyn_res.on = false
	main.get_viewport().scaling_3d_scale = 1.0
	Engine.max_fps = 0
	Game.dev["noclip"] = true
	var P = main.player
	var dir := String(args.get("out", "/tmp/p"))
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "70"))
	cam.far = P.cam.far
	main.add_child(cam)
	main.hud.visible = false
	var hold := int(args.get("hold", "14"))
	var last := Vector3(INF, 0, 0)
	for ln in FileAccess.get_file_as_string(String(args.looks)).split("\n"):
		var v := ln.strip_edges().split(" ", false)
		if v.size() < 7 or v[0].begins_with("#"):
			continue
		var pt := func(i: int) -> Vector3:
			var x := float(v[i])
			var z := float(v[i + 2])
			# (a name beginning "S:" is a place in the Spire's own frame, its height above the Spire's ground)
			if v[0].begins_with("S:"):
				var w := Frontier.spire_at(x, z)
				return Vector3(w.x, Frontier.spire_ground() + float(v[i + 1]), w.y)
			return Vector3(x, Game.height(x, z) + float(v[i + 1]) if v[i + 1].begins_with("+") else float(v[i + 1]), z)
		if FileAccess.file_exists("%s/%s.png" % [dir, v[0]]):
			continue
		var a: Vector3 = pt.call(1)
		var b: Vector3 = pt.call(4)
		if Vector2(a.x - last.x, a.z - last.z).length() > 25.0 or last.x == INF:
			main.get_viewport().disable_3d = true   # (nothing drawn while it loads: a minute a place without a GPU)
			await main._tp(a.x, a.z)
			var t0 := Time.get_ticks_msec()
			while (not main.chunks.vis_q.is_empty() or Game.nav_inflight > 0 or (main.frontier != null and main.frontier.owing(260.0) > 0)) and Time.get_ticks_msec() - t0 < 40000:
				await main.get_tree().process_frame
			last = a
			main._furnish_tick()
			main.get_viewport().disable_3d = false
		if args.has("hour"):
			Game.time = float(args.hour) / 24.0
		P.global_position = a - Vector3.UP * 1.6
		P.velocity = Vector3.ZERO
		P.visible = false
		cam.global_position = a
		cam.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.FORWARD)
		cam.current = true
		for i in hold:
			P.global_position = a - Vector3.UP * 1.6
			await main.get_tree().process_frame
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, v[0].replace(":", "_")])
		print("LOOK ", v[0], " ", a)

# --texts: every piece of lettering on the map (each settlement piece built in turn, and what's standing by itself), with
# how far behind its corners and middle the nearest drawn surface is: text more than 4 cm off anything hangs in the air
static func texts(main: Node) -> void:
	await _ready_up(main)
	var n := 0
	var bad := 0
	var hold := Node3D.new()
	main.add_child(hold)
	var seen := {}
	var jobs: Array = Frontier.layout().duplicate()
	# (the Spire's floors and the tower round them are pieces of their own: looked at together, or its floors' numbers
	# have no wall behind them)
	var tower := Node3D.new()
	hold.add_child(tower)
	for d in jobs:
		if String(d.k) in ["seventh", "spirefloor"] or (String(d.k) == "highrise" and Vector2(float(d.x), float(d.z)).distance_to(Frontier.SPIRE_C) < 1.0):
			var t: Node3D = main.frontier.build(d)
			t.position = Vector3(float(d.x), Frontier._ground(d), float(d.z))
			t.rotation.y = int(d.r) * PI * 0.5
			tower.add_child(t)
			main.frontier._after(t, d)
			seen[str(d)] = true
	await main.get_tree().process_frame
	var rt := _text_scan(tower, "the Spire")
	n += rt[0]
	bad += rt[1]
	tower.free()
	for d in jobs:
		var key := str(d)
		if seen.has(key):
			continue
		seen[key] = true
		var node: Node3D = main.frontier.build(d)
		if node == null:
			continue
		node.position = Vector3(float(d.x), Frontier._ground(d), float(d.z))
		node.rotation.y = int(d.r) * PI * 0.5
		hold.add_child(node)
		main.frontier._after(node, d)
		await main.get_tree().process_frame
		var r := _text_scan(node, "%s (%.1f, %.1f) f%s" % [d.k, d.x, d.z, str(d.get("f", ""))])
		n += r[0]
		bad += r[1]
		node.free()
	for c in main.get_children():
		if c is Node3D and c != main.frontier and c != hold and c != main.player:
			var r := _text_scan(c, c.name)
			n += r[0]
			bad += r[1]
	print("TEXTS %d pieces of lettering, %d hang off their surface%s" % [n, bad, "" if bad == 0 and n > 50 else " (fail)"])

static func _text_scan(root: Node, what: String) -> Array:
	var labels: Array = root.find_children("*", "Label3D", true, false)
	if labels.is_empty():
		return [0, 0]
	var meshes: Array = root.find_children("*", "MeshInstance3D", true, false)
	var faces := {}
	var bad := 0
	for l0 in labels:
		var l := l0 as Label3D
		if l.text.strip_edges() == "" or l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			continue
		var bb := l.get_aabb()
		var xf := l.global_transform
		var nrm := xf.basis.z.normalized()
		var box := (xf * bb).grow(1.0)
		var tris: Array = []
		for m in meshes:
			var mi := m as MeshInstance3D
			if mi.mesh == null or not (mi.global_transform * mi.get_aabb()).intersects(box):
				continue
			if not faces.has(mi):
				var f := mi.mesh.get_faces()
				faces[mi] = mi.global_transform * f
			var F: PackedVector3Array = faces[mi]
			for i in range(0, F.size() - 2, 3):
				if AABB(F[i], Vector3.ZERO).expand(F[i + 1]).expand(F[i + 2]).grow(0.001).intersects(box):
					tris.append([F[i], F[i + 1], F[i + 2]])
		var c := bb.get_center()
		var worst := 0.0
		var hang := 0
		for p in [Vector2(0, 0), Vector2(-0.42, -0.4), Vector2(0.42, -0.4), Vector2(-0.42, 0.4), Vector2(0.42, 0.4)]:
			var at: Vector3 = xf * (c + Vector3(bb.size.x * p.x, bb.size.y * p.y, 0))
			var best := 9.0
			for t in tris:
				var h = Geometry3D.ray_intersects_triangle(at + nrm * 0.004, -nrm, t[0], t[1], t[2])
				if h != null:
					best = minf(best, (h as Vector3).distance_to(at))
			worst = maxf(worst, best)
			if best > 0.04:
				hang += 1
		if hang > 2 or (hang > 0 and worst < 5.0):
			bad += 1
			print("TEXT off %.2f m at %d of 5  %s  '%s'  local %s size %s" % [worst, hang, what, l.text.replace("\n", " / ").left(50), str((root as Node3D).to_local(l.global_position).snappedf(0.01)) if root is Node3D else "", str(Vector2(bb.size.x, bb.size.y).snappedf(0.01))])
	return [labels.size(), bad]

# --b104test: Haven 12's hill is whole, the camps' tents stand the right way up, every item has a model that sits on the
# ground in one or two draws, and there's loot over the whole map, in the same places every time
static func b104(main: Node) -> void:
	await _ready_up(main)
	var out: Array = []
	var P = main.player
	await main._tp(0.0, 215.0)
	var t0 := Time.get_ticks_msec()
	while not main.chunks.vis_q.is_empty() and Time.get_ticks_msec() - t0 < 90000:
		await main.get_tree().process_frame
	await main._wait(90)
	# the ground: a triangle under every place on the hill and the apron
	var gaps := 0
	var asked := 0
	var F := PackedVector3Array()
	for k in main.chunks.loaded:
		var g := (main.chunks.loaded[k] as Node).get_node_or_null("Ground") as MeshInstance3D
		if g and (g.global_transform * g.get_aabb()).intersects(AABB(Vector3(-30, -10, 225), Vector3(60, 40, 65))):
			F.append_array(g.global_transform * g.mesh.get_faces())
	var cells := {}
	for i in range(0, F.size() - 2, 3):
		var lo := F[i].min(F[i + 1]).min(F[i + 2])
		var hi := F[i].max(F[i + 1]).max(F[i + 2])
		if hi.x < -30 or lo.x > 30 or hi.z < 225 or lo.z > 290:
			continue
		for x in range(floori(lo.x), floori(hi.x) + 1):
			for z in range(floori(lo.z), floori(hi.z) + 1):
				cells.get_or_add(Vector2i(x, z), []).append(i)
	for x in range(-28, 29):
		for z in range(226, 288):
			asked += 1
			var a := Vector3(x + 0.37, 60, z + 0.41)
			var hit := false
			for i in cells.get(Vector2i(x, z), []):
				if Geometry3D.ray_intersects_triangle(a, Vector3.DOWN, F[i], F[i + 1], F[i + 2]) != null:
					hit = true
					break
			if not hit:
				gaps += 1
	out.append("Haven 12's hill: %d of %d places have no ground drawn%s" % [gaps, asked, "" if gaps == 0 else " (fail)"])
	# the earth stays behind the wing walls: nowhere out in front of them does the ground stand up
	var poke := 0.0
	for x in range(-26, 27):
		for e in [0.0, 0.5]:
			var fx: float = x + float(e)
			poke = maxf(poke, Game.height(fx, HavenDoor.front_z(fx) - 0.7) - HavenDoor.BASE_Y - 1.2)
	out.append("ground standing out in front of its walls: %.2f m%s" % [poke, "" if poke < 0.6 else " (fail)"])
	var on_hill := 0
	for p in Game.region.pools:
		if HavenDoor.berm(float(p.x), float(p.z)) > 0.3:
			on_hill += 1
	out.append("pools on the hill: %d%s" % [on_hill, "" if on_hill == 0 else " (fail)"])
	# the tents
	var stood := 0
	for t in Frontier.OLD_TENTS:
		await main._tp(float(t[0]) + 6.0, float(t[1]) + 6.0)
		await main._wait(20)
		var left := 0
		var box := Frontier.old_tent_box(t).grow(-0.05)
		for k in main.chunks.loaded:
			for m in (main.chunks.loaded[k] as Node).find_children("b_*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				if mi.mesh == null or not mi.is_visible_in_tree() or not (mi.global_transform * mi.get_aabb()).intersects(box):
					continue
				var f := mi.mesh.get_faces()
				for i in range(0, f.size() - 2, 3):
					var c: Vector3 = mi.global_transform * ((f[i] + f[i + 1] + f[i + 2]) / 3.0)
					if box.has_point(c) and c.y > float(t[2]) + 0.5:
						left += 1
		var here := false
		for d in Frontier.layout():
			if String(d.k) == "tent" and Vector2(float(d.x) - float(t[0]), float(d.z) - float(t[1])).length() < 3.0:
				here = true
		if here and left == 0:
			stood += 1
		else:
			out.append("tent at %s: new one there %s, %d of the old one's triangles left" % [str(t), str(here), left])
	out.append("camp tents put right: %d of %d%s" % [stood, Frontier.OLD_TENTS.size(), "" if stood == Frontier.OLD_TENTS.size() else " (fail)"])
	# every item's model
	var bad: Array = []
	var n := 0
	var tris := 0
	var most := 0
	var most_id := ""
	for id in Game.DB.items:
		if String(Game.DB.items[id].get("t", "")) == "weapon" or String(id) == "cal_photo":
			continue
		var m: Node3D = ItemModels.build(String(id))
		var ms := m.find_children("*", "MeshInstance3D", true, false)
		n += 1
		var ok := ms.size() == 1
		if ok:
			var am: Mesh = (ms[0] as MeshInstance3D).mesh
			var bb := am.get_aabb()
			var c := am.get_faces().size() / 3
			tris += c
			if c > most:
				most = c
				most_id = id
			ok = am.get_surface_count() <= (4 if ItemModels.LYING.has(id) else 2) and bb.position.y > -0.03 and bb.position.y < 0.02 and bb.size.length() > 0.02 and bb.size.length() < 1.6 and bb.size.is_finite()
			if not ok:
				bad.append("%s %s" % [id, str(bb)])
		else:
			bad.append("%s %d meshes" % [id, ms.size()])
		m.free()
	out.append("item models: %d, %d triangles each on average, the most %d (%s); %d not right%s %s" % [n, tris / maxi(1, n), most, most_id, bad.size(), "" if bad.is_empty() and most < 9000 else " (fail)", str(bad.slice(0, 12))])
	# the finds: what's named exists, and every piece of the map gives the same ones twice
	var gone: Array = []
	for e in WorldObjects.LOOSE:
		if not Game.DB.items.has(e[0]):
			gone.append(e[0])
	for b in WorldObjects.STASH:
		if not ItemHD.BOXES.has(b):
			gone.append(b)
		for e in WorldObjects.STASH[b]:
			if e[0] != "caps" and not Game.DB.items.has(e[0]):
				gone.append(e[0])
	out.append("finds the game has no item for: %s%s" % [str(gone), "" if gone.is_empty() else " (fail)"])
	var ob = main.objects
	var lists: Array = []
	var cover := {}
	for go in 2:
		var o2 := WorldObjects.new()
		o2.main = main
		main.add_child(o2)
		o2.CH = ob.CH
		for i in 32:
			for j in 24:
				o2._scatter_land("%d_%d" % [i, j])
		var L := {}
		for k in o2.grid:
			for o in o2.grid[k]:
				L[String(o.id)] = "%s %.2f %.2f" % [str(o.get("item", o.get("box"))), float(o.x), float(o.z)]
				cover[k] = true
		if go == 0:
			var shown := 0
			for k in o2.grid:
				for o in o2.grid[k]:
					if o.has("box") and shown < 400:
						shown += 1
						print("B104BOX %s %.1f %.1f %s" % [o.box, float(o.x), float(o.z), o.tier])
		lists.append([L, o2.stash_n, o2.loose_n])
		o2.free()
	out.append("over the whole map: %d boxes to search and %d things dropped, over %d squares; the same again a second time %s%s" % [lists[0][1], lists[0][2], cover.size(), str(lists[0][0] == lists[1][0]), "" if lists[0][0] == lists[1][0] and lists[0][1] > 60 and lists[0][2] > 150 else " (fail)"])
	# and in the game itself: every box and find that ought to be on the squares round you is there to be seen
	await main._tp(15.6, 205.2)
	var tw := Time.get_ticks_msec()
	while not main.chunks.vis_q.is_empty() and Time.get_ticks_msec() - tw < 90000:
		await main.get_tree().process_frame
	await main._wait(60)
	var due := 0
	var miss: Array = []
	for id in lists[0][0]:
		var v: PackedStringArray = String(lists[0][0][id]).split(" ")
		var sq: String = ob.key_of(float(v[1]), float(v[2]))
		if not main.chunks.loaded.has(sq):
			continue
		due += 1
		var node = ob._stash_nodes.get(id) if String(id).begins_with("st_") else ob.pickup_nodes.get(id)
		if node == null or not is_instance_valid(node) or not (node as Node3D).is_visible_in_tree():
			miss.append("%s %s left %s" % [id, lists[0][0][id], str(main.chunks.vis_left.get(sq))])
	out.append("on the %d squares round the camp: %d finds due, %d not there%s %s" % [main.chunks.loaded.size(), due, miss.size(), "" if miss.is_empty() and due > 20 else " (fail)", str(miss.slice(0, 8))])
	# one opened
	var kinds := {}
	for b in WorldObjects.STASH:
		var o := {"_k": "chest", "id": "t104_" + b, "box": b, "name": ItemHD.BOXES[b], "tier": "common", "x": 0.0, "z": 215.0}
		ob._chest(o)
		var got: Array = Game.opened.get(o.id, [])
		kinds[b] = got.size()
		Game.opened.erase(o.id)
		main.hud.screens.close()
	out.append("kinds of find in a box of each sort: %s%s" % [str(kinds), "" if kinds.values().min() >= 2 else " (fail)"])
	for l in out:
		print("B104TEST ", l)

# --itemcost: how long each item's model takes to build the first time
static func itemcost(main: Node) -> void:
	await main._wait(20)
	ItemModels.made.clear()
	if OS.get_cmdline_user_args().has("--cold"):
		ItemModels._kits.clear()
	else:
		await main._wait(240)
	print("ITEMCOST ready beforehand %d" % ItemModels._kits.size())
	var rows: Array = []
	var tot := 0
	var ids: Array = WorldObjects.LOOSE.map(func(e): return e[0])
	for id in ids:
		for v in int(ItemModels.VARIANTS.get(id, 1)):
			var t0 := Time.get_ticks_usec()
			ItemModels.build(id, v).free()
			var t := Time.get_ticks_usec() - t0
			tot += t
			rows.append([t, "%s:%d" % [id, v]])
	for b in ItemHD.BOXES:
		for v in 3:
			var t0 := Time.get_ticks_usec()
			ItemModels.container(b, v).free()
			var t := Time.get_ticks_usec() - t0
			tot += t
			rows.append([t, "%s:%d" % [b, v]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("ITEMCOST %d models %.0f ms in all; dearest %s" % [rows.size(), tot / 1000.0, str(rows.slice(0, 14).map(func(r): return "%s %.1f" % [r[1], r[0] / 1000.0]))])

# --b105test: the scans are in, everyone near has one of the new heads and says their words with it, loose things are
# moved, tipped and broken by what hits them, the dead fall over each other, the buggy has springs, and what's heard is
# in two ears and rings with the place it's in
static func b105(main: Node) -> void:
	await _ready_up(main)
	var out: Array = []
	var P = main.player
	# ---- the scanned surfaces
	var wa = load("res://tex/wall_a.jpg")
	var ga = load("res://tex/ground_a.webp")
	out.append("scans: %d wall surfaces, %d of ground%s" % [wa.get_layers(), ga.get_layers(), "" if wa.get_layers() == 20 and ga.get_layers() == 12 else " (fail)"])
	# ---- the words as sounds
	var S := Face.sounds("Mama bought fish, pop.")
	out.append("'Mama bought fish, pop.' is %s" % " ".join((S[0] as Array).map(func(x): return "_" if x == " " else x)))
	var e := ["m a m a".split(" "), PackedFloat32Array([0.2, 0.5, 0.7, 1.0]), 0, 1.0, false]
	var shut := Face.shape_at([["m", "a", "m", "a"], PackedFloat32Array([0.2, 0.5, 0.7, 1.0]), 0, 1.0, false], 0.565)
	var open := Face.shape_at([["m", "a", "m", "a"], PackedFloat32Array([0.2, 0.5, 0.7, 1.0]), 0, 1.0, false], 0.32)
	out.append("on an m the lips press %.2f and the jaw is %.2f; on an ah %.2f and %.2f%s" % [shut[Face.PRESS], shut[Face.JAW], open[Face.PRESS], open[Face.JAW],
		"" if shut[Face.PRESS] > 0.5 and shut[Face.JAW] < 0.2 and open[Face.JAW] > 0.25 and open[Face.PRESS] < 0.3 else " (fail)"])
	# ---- the people
	await main._tp(-95.0, 108.0)
	await main._wait(200)
	var n_hd := 0
	var n_no := 0
	var kinds := {}
	var near = null
	for n in main.npcs:
		if not is_instance_valid(n) or n.face == null:
			continue
		if n.face.head != null and n.face.head.get_blend_shape_count() == 15 and n.face.mat != null:
			n_hd += 1
			kinds[String(n.face.head.get_meta("head"))] = true
			if near == null or n.global_position.distance_to(P.global_position) < near.global_position.distance_to(P.global_position):
				near = n
		else:
			n_no += 1
	out.append("people with the new heads %d, without %d, %d different faces%s" % [n_hd, n_no, kinds.size(), "" if n_hd > 3 and n_no == 0 and kinds.size() > 3 else " (fail)"])
	if near:
		P.global_position = near.global_position + Vector3(0, 0.2, 2.2)
		await main._wait(10)
		Face.say_text(near, "Mama, papa, come over here. We should move those big boxes before the storm.", 4.0)
		var most := {}
		var g0: Vector2 = near.face.gaze
		var moved := 0.0
		for i in 230:
			await main.get_tree().physics_frame
			for k in near.face.head.get_blend_shape_count():
				var sn := String((near.face.head.mesh as ArrayMesh).get_blend_shape_name(k))
				most[sn] = maxf(most.get(sn, 0.0), near.face.head.get_blend_shape_value(k))
			moved = maxf(moved, near.face.gaze.distance_to(g0))
		# (they blink when they blink: up to eight seconds more for one)
		for i in 480:
			if most.blink > 0.3:
				break
			await main.get_tree().physics_frame
			most.blink = maxf(most.blink, near.face.head.get_blend_shape_value(near.face.head.find_blend_shape_by_name("blink")))
		var ok: bool = most.jaw > 0.25 and most.press > 0.5 and most.round > 0.3 and most.wide > 0.2 and most.blink > 0.3
		out.append("%s says a line: jaw %.2f, lips shut %.2f, pursed %.2f, drawn back %.2f; blinks %.2f, eyes move %.2f%s" % [String(near.id), most.jaw, most.press, most.round, most.wide, most.blink, moved, "" if ok else " (fail)"])
	# ---- loose things
	await main._tp(60.0, -20.0)
	await main._wait(60)
	var H := Havoc.inst
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var put := func(kind: String, x: float, z: float, up := 0.0) -> RigidBody3D:
		var b: RigidBody3D = H.make(kind, rng)
		H.add_child(b)
		b.global_position = Vector3(x, Game.height(x, z) + Havoc._lift(kind, Vector3.ZERO) + 0.02 + up, z)
		b.sleeping = false
		return b
	var cone: RigidBody3D = put.call("cone", 63.0, -24.0)
	await main._wait(60)
	# tipped a little, it rocks back; hit high up, it goes over
	cone.sleeping = false
	cone.angular_velocity = Vector3(1.6, 0, 0)
	await main._wait(90)
	var stood := cone.global_basis.y.y
	Havoc.shot(cone, cone.global_position + Vector3.UP * 0.28, Vector3(1, 0, 0.2), 1.0)
	var over := 1.0
	for i in 80:
		await main.get_tree().physics_frame
		over = minf(over, cone.global_basis.y.y)
	out.append("a cone nudged stands again (%.2f), shot near the top goes over (%.2f)%s" % [stood, over, "" if stood > 0.95 and over < 0.6 else " (fail)"])
	var can: RigidBody3D = put.call("can", 64.0, -26.0)
	var drum: RigidBody3D = put.call("drum", 66.0, -26.0)
	await main._wait(60)
	var c0 := can.global_position
	var d0 := drum.global_position
	Havoc.shot(can, can.global_position + Vector3.UP * 0.03, Vector3(1, 0, -0.3), 1.0)
	Havoc.shot(drum, drum.global_position + Vector3.UP * 0.1, Vector3(1, 0, -0.3), 1.0)
	await main._wait(70)
	var cm := can.global_position.distance_to(c0)
	var dm := drum.global_position.distance_to(d0)
	out.append("the same round sends a can %.1f m and a drum %.2f m%s" % [cm, dm, "" if cm > 1.5 and dm < cm * 0.4 else " (fail)"])
	# dropped: a bottle from head height and a cinder block from a roof break, the same block from a hand's height doesn't
	var held := H.get_child_count()
	var bt: RigidBody3D = put.call("bottle", 68.0, -24.0, 1.9)
	var hi: RigidBody3D = put.call("block", 70.0, -24.0, 4.2)
	var lo: RigidBody3D = put.call("block", 72.0, -24.0, 0.25)
	var fast := 0.0
	for i in 110:
		await main.get_tree().physics_frame
		if is_instance_valid(bt):
			fast = maxf(fast, bt.linear_velocity.length())
	out.append("dropped (at %.1f m/s), a bottle breaks %s, a block off a roof breaks %s, one off a step doesn't %s%s" % [fast, str(not is_instance_valid(bt)), str(not is_instance_valid(hi)), str(is_instance_valid(lo)),
		"" if not is_instance_valid(bt) and not is_instance_valid(hi) and is_instance_valid(lo) else " (fail)"])
	# the pieces add up to the whole
	var ps := Fracture.shatter(Vector3(0.4, 0.2, 0.2), 6, Vector3(0.1, 0.1, 0))
	var vol := 0.0
	for f in ps:
		vol += Fracture.volume(f)
	out.append("a block in %d pieces that make %.0f%% of it%s" % [ps.size(), vol / 0.016 * 100.0, "" if ps.size() == 6 and absf(vol / 0.016 - 1.0) < 0.04 else " (fail)"])
	# ---- the dead: two fall on the same spot, the second lies on the first
	var R: Array = []
	for i in 2:
		var m := Humanoid.build("Male_Peasant", Color(0.5, 0.45, 0.4), Color(0.9, 0.75, 0.65), true, {"nohood": true, "acc": ["none"], "seed": i})
		main.add_child(m)
		m.global_position = Vector3(66.0, Game.height(66.0, -30.0), -30.0)
		(m.get_node("AnimationPlayer") as AnimationPlayer).play("Idle")
		await main._wait(4)
		(m.get_node("AnimationPlayer") as AnimationPlayer).active = false
		Ragdoll.go(m, Vector3(0.1, 0, 1), 1.5, m.global_position + Vector3(0.15, 1.3, 0.1))
		R.append(m)
		await main._wait(150)
	var slots := {}
	for l in Ragdoll.live:
		slots[int(l[3])] = true
	var lies := []
	for m in R:
		var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
		var ch := sk.get_node_or_null("Ragdoll/PB_spine_03") as Node3D
		lies.append(ch.global_position.y - Game.height(ch.global_position.x, ch.global_position.z) if ch else 9.0)
	out.append("two of the dead: %d layers, their chests %.2f and %.2f m up%s" % [slots.size(), lies[0], lies[1], "" if slots.size() == Ragdoll.live.size() and lies[0] < 0.7 and lies[1] < 0.9 else " (fail)"])
	for m in R:
		m.queue_free()
	# ---- a blow moves the part it lands on
	var hm := Humanoid.build("Male_Peasant", Color(0.5, 0.45, 0.4), Color(0.9, 0.75, 0.65), true, {"nohood": true, "acc": ["none"], "seed": 3})
	main.add_child(hm)
	hm.global_position = P.global_position + Vector3(0, 0, -3)
	(hm.get_node("AnimationPlayer") as AnimationPlayer).play("Idle")
	await main._wait(10)
	var hsk := hm.find_child("Skeleton3D", true, false) as Skeleton3D
	var hb := hsk.find_bone("upperarm_l")
	Flinch.strike(hm, hsk.global_transform * (hsk.get_bone_global_pose(hsk.find_bone("lowerarm_l")).origin), Vector3(0, 0, -1), 1.0)
	var turn := 0.0
	for i in 20:
		await main.get_tree().process_frame
		for bn in (hsk.get_node("Flinch") as Flinch).on:
			turn = maxf(turn, ((hsk.get_node("Flinch") as Flinch).on[bn][0] as Vector3).length())
	out.append("shot in the arm, the arm swings %.0f degrees%s" % [rad_to_deg(turn), "" if turn > 0.12 else " (fail)"])
	hm.queue_free()
	# ---- the buggy on its springs
	var B = main.get("buggy")
	if B:
		B.sus = Vector3.ZERO
		B.sus_v = Vector3.ZERO
		for i in 15:
			B._springs(1.0 / 30.0, 12.0, 0.0)
		var squat: float = B.sus.x
		B.sus_v.y = -4.0
		var low := 0.0
		for i in 90:
			B._springs(1.0 / 30.0, 0.0, 0.0)
			low = minf(low, B.sus.y)
		out.append("the buggy squats %.1f degrees under power, sinks %.2f m on a landing and settles %.3f%s" % [rad_to_deg(-squat), -low, absf(B.sus.y), "" if squat < -0.03 and low < -0.05 and absf(B.sus.y) < 0.01 else " (fail)"])
		B.sus = Vector3.ZERO
	# ---- what's heard
	var names := []
	for i in AudioServer.bus_count:
		names.append(AudioServer.get_bus_name(i))
	var cap := AudioEffectCapture.new()
	cap.buffer_length = 2.0
	AudioServer.add_bus_effect(0, cap)
	var ear := func(secs: float) -> Array:
		cap.clear_buffer()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < secs * 1000.0:
			await main.get_tree().process_frame
		var f := cap.get_buffer(cap.get_frames_available())
		var l := 0.0
		var r := 0.0
		var lr := 0.0
		for v in f:
			l += v.x * v.x
			r += v.y * v.y
			lr += v.x * v.y
		return [sqrt(l / maxf(1, f.size())), sqrt(r / maxf(1, f.size())), lr / maxf(1e-12, sqrt(l * r))]
	var cam := main.get_viewport().get_camera_3d()
	Sfx.play("ak", 0.0)
	var gun: Array = await ear.call(0.8)
	var wind := Sfx.loop("o_wind", 0.0)
	await main._wait(30)
	var wd: Array = await ear.call(1.2)
	wind.queue_free()
	await main._wait(30)
	Sfx.play_at("x_metall0", cam.global_position - cam.global_basis.x * 4.0, 6.0)
	var lft: Array = await ear.call(0.5)
	var good: bool = float(gun[0]) > 0.0005 and float(gun[2]) < 0.9 and float(wd[2]) < 0.8 and float(lft[0]) > float(lft[1]) * 1.3
	out.append("stereo: a shot's two sides alike %.2f, the wind's %.2f; a clank on your left is %.1f times louder there%s" % [gun[2], wd[2], float(lft[0]) / maxf(1e-9, float(lft[1])), "" if good else " (fail)"])
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	var small := Soundscape.room(Vector3(4, 2.7, 5), 0.35)
	var vault := Soundscape.room(Vector3(20, 7, 18), 1.0)
	out.append("a shack rings %.2f, the vault %.2f; buses %s%s" % [small[2], vault[2], " ".join(names), "" if vault[2] > small[2] * 2.0 and "World" in names and "AmbL" in names else " (fail)"])
	for l in out:
		print("B105TEST ", l)
	Game.safe_quit()

# ---------------------------------------------------------------- build 106
static func b106(main: Node) -> void:
	await _ready_up(main)
	var out: Array = []
	var P: Node3D = main.player
	# somebody near, looking at you: their eyes meet yours and don't roll up
	var near: Node3D = null
	for n in main.npcs:
		if is_instance_valid(n) and n.face != null and n.face.head != null and n.face.look != null:
			if near == null or n.global_position.distance_to(P.global_position) < near.global_position.distance_to(P.global_position):
				near = n
	if near:
		P.global_position = near.global_position + Vector3(sin(near.face_yaw), 0.05, cos(near.face_yaw)) * 1.8
		await main._wait(90)
		var g := Vector2.ZERO
		for i in 60:
			await main.get_tree().process_frame
			g += (near.face._g_to - near.face._wander) / 60.0
		var sk: Skeleton3D = near.face.skel
		var ey: Vector3 = sk.global_transform * near.face.look.posed * near.face.look.eye
		out.append("%s's eyes are %.2f m up; to look at you they turn %.2f across, %.2f up%s" % [String(near.id), ey.y - near.global_position.y, g.x, g.y, "" if absf(g.y) < 0.12 and absf(g.x) < 0.3 and ey.y - near.global_position.y > 1.3 else " (fail)"])
	else:
		out.append("nobody near with a face (fail)")
	# every hat a shape of its own
	var ht := 0
	for k in ["wide", "sheriff", "cap", "helmet", "fedora", "bowler", "flatcap", "cloche"]:
		if Hats.mesh(k).get_faces().size() / 3 > 300:
			ht += 1
	out.append("hats with a shape: %d of 8%s" % [ht, "" if ht == 8 else " (fail)"])
	# the sounds of a fight, all there
	var miss: Array = []
	for k in Fight.N:
		for i in Fight.N[k]:
			if Sfx.stream(k + str(i + 1)) == null:
				miss.append(k + str(i + 1))
	out.append("fight sounds missing: %s%s" % [str(miss), "" if miss.is_empty() else " (fail)"])
	var was := Fight.played.duplicate()
	Fight.swing("bowie")
	Fight.flesh(P.global_position + Vector3.FORWARD, false)
	Fight.blow_ms = -9999
	Fight.flesh(P.global_position + Vector3.FORWARD, false)
	Fight.surface("metal", P.global_position + Vector3.FORWARD * 3.0)
	var heard: Array = Fight.played.keys().filter(func(k): return int(Fight.played[k]) > int(was.get(k, 0)))
	out.append("a knife swung, landed, a bullet landed, one on steel: %s%s" % [str(heard), "" if "m_swing" in heard and "m_blade" in heard and "b_flesh" in heard and "b_metal" in heard else " (fail)"])
	# a voice in four rooms
	var vr := {"closet": Soundscape.voice_room(Vector3(2, 2.6, 2), 0.2, 1.6), "shop": Soundscape.voice_room(Vector3(10, 3.6, 10), 0.2, 1.6), "vault hall": Soundscape.voice_room(Vector3(20, 3.6, 16), 0.075, 1.6), "vault, across it": Soundscape.voice_room(Vector3(20, 3.6, 16), 0.075, 9.0)}
	var say: Array = []
	for k in vr:
		say.append("%s rings %.2f s, wet %.2f" % [k, vr[k][0], vr[k][1]])
	out.append("a voice: %s%s" % ["; ".join(say), "" if vr["closet"][0] < vr["shop"][0] and vr["shop"][0] < vr["vault hall"][0] and vr["vault, across it"][1] > vr["vault hall"][1] else " (fail)"])
	# every one-handed weapon in the hollow of the fist: room for the handle, and it's in the palm
	var bad: Array = []
	var sks: Skeleton3D = main.player.vm.skel
	for k in MeleeKit.THICK:
		var h := MeleeKit.hold(sks, "r", float(MeleeKit.THICK[k]))
		var w: float = MeleeKit.hollow(sks, "r", h[0])[2]
		if absf(w - float(MeleeKit.THICK[k]) - MeleeKit.EASE) > 0.0025 or (h[1] as Transform3D).origin.x > -0.015:
			bad.append("%s %.4f/%.4f" % [k, w, MeleeKit.THICK[k]])
	out.append("handles that don't fit the fist: %s%s" % [str(bad), "" if bad.is_empty() else " (fail)"])
	# what lies on the ground: leaves in the wood, none on the road
	var gc: GroundCover = GroundCover.inst
	Quality.detail = 3
	gc.apply_quality()
	await main._tp(944.0, 96.0)
	await main._wait(40)
	var lv := 0
	for k in gc.count:
		lv += gc.count[k]
	await main._tp(60.0, -20.0)
	await main._wait(40)
	var op := 0
	for k in gc.count:
		op += gc.count[k]
	out.append("in the wood: %d drifts of leaves, twigs and fern round you; out in the open %d%s" % [lv, op, "" if lv > 300 and op < lv / 4 else " (fail)"])
	# what's come down in the wood (Poly Haven's trunks, stumps and stones), and it lies on the ground
	await main._tp(944.0, 96.0)
	await main._wait(60)
	var dn := 0
	var solid := 0
	var hang := 0.0
	var where := []
	for t in main.chunks.find_children("Trees", "Node3D", true, false):
		for c in t.get_children():
			if c is MeshInstance3D:
				dn += 1
				var gp: Vector3 = (c as Node3D).global_position
				hang = maxf(hang, absf(gp.y - Game.height(gp.x, gp.z)))
				if where.size() < 4:
					where.append(gp.snapped(Vector3.ONE * 0.1))
			elif String(c.name) == "Deadfall":
				solid += c.get_child_count()
	out.append("come down in the wood: %d, %d of them solid, at most %.2f m off the ground, at %s%s" % [dn, solid, hang, str(where), "" if dn > 8 and hang < 0.6 else " (fail)"])
	# every scan there is, and the loose things and loot boxes made of them
	var lost: Array = []
	for f in ResourceLoader.list_directory(Scans.DIR):
		if f.ends_with(".glb") and Scans.stand(f.get_basename()).get_surface_count() == 0:
			lost.append(f)
	var rgx := RandomNumberGenerator.new()
	for k in Havoc.LOOK:
		var hb: Node3D = main.get_node("Havoc").make(k, rgx)
		var ms := hb.find_children("*", "MeshInstance3D", true, false)
		if ms.size() != 1:
			lost.append("%s has %d" % [k, ms.size()])
		hb.free()
	for k in ItemModels.BOX_SCAN:
		var bx := ItemModels.container(k, 1)
		if not ((bx.get_child(0) as MeshInstance3D).mesh.surface_get_material(0) is ShaderMaterial):
			lost.append(k)
		bx.free()
	out.append("scans missing or not used: %s%s" % [str(lost), "" if lost.is_empty() else " (fail)"])
	for l in out:
		print("B106TEST ", l)
	Game.safe_quit()

# --dreamtris (build 107): what 1923 is made of, by the triangle: its heaviest pieces, by kind
static func dream_tris(main: Node) -> void:
	await main._wait(60)
	var by := {}
	var tot := 0
	for g in Dream.inst.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var n := 1
		if g is MeshInstance3D:
			m = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			m = g.multimesh.mesh
			n = maxi(1, g.multimesh.instance_count)
		if m == null:
			continue
		var t := 0
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
		var p: Node = g
		while p.get_parent() != Dream.inst and p.get_parent() != null:
			p = p.get_parent()
		var rx := RegEx.create_from_string("[0-9_@-]+")
		var key := rx.sub(String(p.name), "", true) + "/" + rx.sub(String(g.name), "", true)
		var e: Array = by.get(key, [0, 0])
		by[key] = [int(e[0]) + t * n, int(e[1]) + 1]
		tot += t * n
	var ks := by.keys()
	ks.sort_custom(func(a, b): return by[a][0] > by[b][0])
	print("DREAMTRIS all %dk" % (tot / 1000))
	for k in ks.slice(0, 40):
		print("DREAMTRIS %-44s %6dk in %d" % [k, by[k][0] / 1000, by[k][1]])
