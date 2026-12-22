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
