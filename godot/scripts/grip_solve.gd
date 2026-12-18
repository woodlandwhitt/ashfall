# build 68 (Ian: "not just pistol grips, but all hand grips, front and back hands placement should look realistic
# with zero clipping"). --gripsolve=PATH fits both hands on every gun the way a hand really closes on a grip:
#  1. from the grip as it stood (the hand closed round the gun), the palm and the fingers' roots are moved the least
#     way that takes them out of the gun, so the hand still sits against it with the gun in the curl of its fingers;
#  2. a finger that's in the gun opens, its joints in proportion, just until it's out; then every finger closes, all
#     its joints together (knuckle, middle, tip), and when one of its segments meets the gun the joints behind that
#     segment stop there while the ones beyond it keep closing, so the finger wraps round the grip and rests on it
#     rather than going into it (the "autograsp" of grasp planners), in coarse then fine steps (each segment ends
#     within a couple of millimetres of the surface);
#  3. anything still in, the closed hand moves the least way that takes it all out, and closes again there.
# What it finds is written as "jl"/"jr" (18 numbers a hand: FingerCurl.setup_joints) with the hands' moves "l"/"r";
# the viewmodel uses exactly that, so what's measured is what's seen. --gripsolve=- measures only.
class_name GripSolve
extends RefCounted

const FS := ["index", "middle", "ring", "pinky", "thumb"]
# how fast each joint closes against the knuckle (a hand closing on a grip leads with the knuckles)
const RATIO := [1.0, 1.0, 0.8]
const T_RATIO := [0.7, 0.8, 0.8]
# how far each joint can bend (radians): knuckle, middle, tip; the thumb's
const MAXJ := [1.55, 1.75, 1.3]
const T_MAXJ := [0.9, 1.1, 1.1]
const MINJ := [-0.3, 0.0, 0.0]

var m: Node
var ca: ClipAudit
var evals := 0
# (melee, --mkeep) how far a finger may open from its fist (radians a joint): further and a finger stood out pointing
var max_open := 99.0
# (build 70) the fingers whose wrap scores a hand's place: on a gun's grip the middle, ring and little finger (the
# index is on the trigger); on a melee handle all four (a hammer grip: scored without the index, the handle settled
# where the index had to point out straight)
var wrap_fingers: Array = [1, 2, 3]
# (build 70) a thumb in the handle swings out of it (a gun's grip: it lies along the frame) or stays tucked over the
# fingers (a melee hammer grip: swung clear it stood straight out sideways)
var thumb_escape := true
var upward_ok := true

func _init(main: Node) -> void:
	m = main
	ca = ClipAudit.new()

# a fit's joints as they stood (a curl a finger, the old way) turned into 18 numbers
static func from_curls(f: Array, side: String) -> Array:
	var j: Array = []
	j.resize(18)
	j.fill(0.0)
	if f.size() < 5:
		return j
	for fi in 4:
		j[fi * 3] = float(f[fi]) * 0.8
		j[fi * 3 + 1] = float(f[fi])
		j[fi * 3 + 2] = float(f[fi])
	for k in 3:
		j[12 + k] = float(f[4]) * 0.45
	if f.size() > 6:
		j[15] = float(f[5])
		j[16] = float(f[6])
	if f.size() > 7:
		j[17] = float(f[7])
	return j

func ev(l: Vector3, r: Vector3, jl: Array, jr: Array) -> Dictionary:
	var vm: Viewmodel = m.player.vm
	evals += 1
	vm.nudge(l, r)
	vm.joints(jl, jr)
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	return ca.measure(vm.skel)

# points of one hand in the gun: its palm and arm (no finger), or one finger from a segment on (1 knuckle .. 3 tip)
static func palm(by: Dictionary, sd: String) -> int:
	var n := 0
	for b in by:
		var s := String(b)
		if not s.ends_with("_" + sd):
			continue
		var fin := false
		for f in FS:
			if s.begins_with(f + "_"):
				fin = true
		if not fin:
			n += int(by[b])
	return n

# the palm and the knuckle segments of the four fingers (their roots are in the palm: bending doesn't move them out)
static func palm1(by: Dictionary, sd: String) -> int:
	var n := palm(by, sd)
	for fi in 4:
		n += seg(by, sd, fi, 1) - seg(by, sd, fi, 2)
	return n

static func seg(by: Dictionary, sd: String, fi: int, from: int) -> int:
	var n := 0
	for b in by:
		var s := String(b)
		if not s.ends_with("_" + sd) or not s.begins_with(FS[fi] + "_"):
			continue
		# (a fingertip's "_04_leaf" bone is the tip's own)
		var k := mini(int(s.get_slice("_", 1)), 3)
		if k >= from:
			n += int(by[b])
	return n

# the lowest segment of a finger that's in the gun (1..3), 0 if none
static func first_hit(by: Dictionary, sd: String, fi: int) -> int:
	for s in [1, 2, 3]:
		if seg(by, sd, fi, s) - seg(by, sd, fi, s + 1) > 0:
			return s
	return 0

func solve_hand(sd: String, l: Vector3, r: Vector3, jl: Array, jr: Array, long: bool) -> Dictionary:
	# G: the grip as it stood (the hand closed round the gun, as build 36 wrapped it): the fit starts from there, so the
	# gun stays in the curl of the fingers. (Started from an open hand, straight fingers go through a grip held
	# properly, and clearing them pushed the hand off the grip, its fingers flat against the side.)
	var G: Array = (jl if sd == "l" else jr).duplicate()
	var pos: Vector3 = l if sd == "l" else r
	var other: Array = jr if sd == "l" else jl
	var call := func(p: Vector3, jj: Array) -> Dictionary:
		if sd == "l":
			return await ev(p, r, jj, other)
		return await ev(l, p, other, jj)
	# (--lwrap, --lsupport: the support hand searched for its wrap too, all four fingers round the handguard)
	if sd == "l" and (OS.get_cmdline_user_args().has("--lwrap") or OS.get_cmdline_user_args().has("--lsupport")):
		wrap_fingers = [0, 1, 2, 3]
		var res: Dictionary = await fit(call, sd, pos, G, true, false, true)
		wrap_fingers = [1, 2, 3]
		return res
	return await fit(call, sd, pos, G, sd == "r", true, true)

# the fit itself, for any hand and anything that moves it (call(p, joints) -> a measure): wrap searches for where the
# hand goes on the grip, hi prefers it high on the grip, move lets the hand move at all
func fit(call: Callable, sd: String, pos: Vector3, G: Array, wrap: bool, hi: bool, move: bool) -> Dictionary:
	# 0. (the gun hand) where the hand goes: the place near where it was whose middle, ring and little fingers, closing
	# from half open, each close a long way round something before they meet it: the grip in the curl of the fingers
	# (a hand against the side of the gun meets it at once, its fingers flat; one below the grip closes on air)
	if wrap:
		pos = await _wrap_search(call, pos, sd, hi)
		G = _half_open(G)
	# 1. the whole hand, closed as it was, moved the least way that takes all of it out of the gun (or the least of it
	# left in): it keeps its grip's shape, and only then do the fingers come back onto the gun (a hand left deep in the
	# grip could only clear by straightening its fingers: a flat hand, a trigger finger pointing at the sky)
	# (only the palm and the fingers' roots: moving the whole closed hand clear slid it off the side of the grip, out of
	# the curl of its own fingers)
	var crit := func(by: Dictionary) -> int:
		return palm1(by, sd)
	var pr: Array = await _place(call, pos, G, crit, (0.05 if OS.get_cmdline_user_args().has("--wide") and sd == "l" else 0.03)) if move else [pos, 0]
	pos = pr[0]
	var pal0: int = pr[1]
	# 2. each finger opened (all its joints in proportion) just until it's out, then closed joint by joint till it rests
	var res: Dictionary = await _close(call, pos, G.duplicate(), sd, pal0)
	# 3. anything still in: the closed hand moves the least way that takes all of it out, and closes again there
	if int(res.n) > 0 and move:
		var critall := func(by: Dictionary) -> int:
			var n := palm(by, sd)
			for fi in 5:
				n += seg(by, sd, fi, 1)
			return n
		var pr2: Array = await _place(call, pos, res.j, critall, 0.02)
		if pr2[0] != pos:
			var res3: Dictionary = await _close(call, pr2[0], G.duplicate(), sd, pal0)
			if int(res3.n) < int(res.n):
				pos = pr2[0]
				res = res3
	return res

const O_POSE := [0.3, 0.2, 0.2]

func _half_open(base: Array) -> Array:
	var a: Array = base.duplicate()
	for fi in 4:
		for j in 3:
			a[fi * 3 + j] = O_POSE[j]
	return a

# how well a hand at pos holds: its palm and finger roots must be clear; then its fingers close from half open (coarse
# steps) and each of the middle, ring and little fingers scores how far it closed if it met the gun, less 3 if it closed
# on air
func _wrap_score(call: Callable, pos: Vector3, sd: String, base: Array) -> float:
	var ang := _half_open(base)
	var t0: Dictionary = await call.call(pos, ang)
	if palm(t0.by, sd) > 0:
		return -100.0 - palm(t0.by, sd)
	var touched := [false, false, false, false]
	var blocked := [false, false, false, false]
	for fi in wrap_fingers:
		if seg(t0.by, sd, fi, 1) > 0:
			blocked[fi] = true
	var step := 0.16
	for it in 12:
		var prev: Array = ang.duplicate()
		for fi in wrap_fingers:
			if touched[fi] or blocked[fi]:
				continue
			for j in 3:
				ang[fi * 3 + j] = minf(MAXJ[j], float(ang[fi * 3 + j]) + step * RATIO[j])
		var t: Dictionary = await call.call(pos, ang)
		var any := false
		for fi in wrap_fingers:
			if touched[fi] or blocked[fi]:
				continue
			if seg(t.by, sd, fi, 1) > 0:
				touched[fi] = true
				for j in 3:
					ang[fi * 3 + j] = prev[fi * 3 + j]
			else:
				any = true
		if not any:
			break
	var sc := 0.0
	for fi in wrap_fingers:
		var w := float(ang[fi * 3]) + float(ang[fi * 3 + 1]) + float(ang[fi * 3 + 2])
		if blocked[fi]:
			sc -= 2.0
		elif touched[fi]:
			sc += w
		else:
			# (closing on air: for a support hand, which must rest on the gun, a worse thing than any touch)
			sc += w - (5.0 if sd == "l" and OS.get_cmdline_user_args().has("--lsupport") else 3.0)
	return sc

# hill-climb the hand's place on that score: 1 cm steps, then 5 mm, then 2.5 mm (at most 4 cm from where it was)
func _wrap_search(call: Callable, pos: Vector3, sd: String, use_hi := true) -> Vector3:
	var J: Array = []
	J.resize(18)
	J.fill(0.0)
	# (from where it was and from a few places lower down the grip, the best of them: a hand stuck high on a wide frame
	# had nowhere better near it)
	# (and as high on the grip as it will go, as a shooter holds it: every centimetre lower costs 0.4, or the hand slid
	# down to wrap round the magazine's base)
	var hi := func(p: Vector3) -> float:
		return -0.4 * maxf(0.0, (pos.y - p.y) * 100.0) if use_hi else 0.0
	var best := pos
	var bs: float = await _wrap_score(call, pos, sd, J)
	var s0 := bs
	var seeds: Array = [Vector3(0, -0.02, 0), Vector3(0, -0.04, 0), Vector3(0.01, -0.02, 0.015), Vector3(0.01, -0.03, -0.01)]
	# (a support hand searched for its wrap: from well below too, where a handguard's underside is)
	if sd == "l" and OS.get_cmdline_user_args().has("--lsupport"):
		seeds = [Vector3(0, 0.01, 0), Vector3(0, 0.02, 0) - Vector3(0, pos.y, 0), Vector3(0.015, 0.01, 0), Vector3(-0.015, 0.01, 0),
			Vector3(0, -0.015, 0), Vector3(0, 0.01, 0.03), Vector3(0, 0.01, -0.03)]
	if sd == "l" and OS.get_cmdline_user_args().has("--lwrap"):
		seeds += [Vector3(0, -0.07, 0), Vector3(0, -0.1, 0), Vector3(0.02, -0.1, 0), Vector3(-0.02, -0.12, 0), Vector3(0, -0.12, -0.03)]
	for seed in seeds:
		if sd == "l" and OS.get_cmdline_user_args().has("--lsupport") and (pos + seed).y > 0.02:
			continue
		var s: float = await _wrap_score(call, pos + seed, sd, J) + hi.call(pos + seed)
		if s > bs:
			bs = s
			best = pos + seed
	# (--wrapgrid: every place on a 1 cm grid round it first, for a hand the climb left on a poor grip)
	if OS.get_cmdline_user_args().has("--wrapgrid"):
		for gx in [-0.01, 0.0, 0.01, 0.02, 0.03, 0.04]:
			for gy in [0.0, -0.01, -0.02, -0.03, -0.04, -0.05, -0.06]:
				for gz in [-0.03, -0.015, 0.0, 0.015, 0.03]:
					var p: Vector3 = pos + Vector3(gx, gy, gz)
					var s: float = await _wrap_score(call, p, sd, J) + hi.call(p)
					if s > bs:
						bs = s
						best = p
	for step in [0.01, 0.005, 0.0025]:
		for it in 8:
			var improved := false
			for d in [Vector3.DOWN, Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var p: Vector3 = best + d * step
				# (build 71, --lsupport) a support hand comes up to the underside of the handguard, never more than
				# 2 cm over where the gun's fit put it: further up it closed over the top of the gun
				if sd == "l" and OS.get_cmdline_user_args().has("--lsupport") and p.y > 0.02:
					continue
				if p.distance_to(pos) > (0.15 if sd == "l" and OS.get_cmdline_user_args().has("--lwrap") else 0.08):
					continue
				var s: float = await _wrap_score(call, p, sd, J) + hi.call(p)
				if s > bs + 0.05:
					bs = s
					best = p
					improved = true
			if not improved:
				break
	print("GRIPWRAP %s %.2f -> %.2f at %s (moved %.3f m)" % [sd, s0, bs, str(best), best.distance_to(pos)])
	return best

# the least move of the hand (coarse rings outward, the first that clears it, then halved back toward where it was,
# so it still touches) that leaves crit at 0, or the move that leaves least: [pos, what's left]
func _place(call: Callable, pos: Vector3, open_: Array, crit: Callable, maxr: float) -> Array:
	var t0: Dictionary = await call.call(pos, open_)
	var best := pos
	var bp: int = crit.call(t0.by)
	if bp == 0:
		return [pos, 0]
	var dirs: Array = []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					dirs.append(Vector3(x, y, z).normalized())
	var lo := 0.0
	var bd := Vector3.ZERO
	# (build 70, --nolup) a support hand never moves up to get clear: moved up it came off the top of the handguard
	# and closed on air over the gun
	var lift_cap := 99.0
	if OS.get_cmdline_user_args().has("--nolup") and not upward_ok:
		lift_cap = 0.015
	for rad in [0.004, 0.008, 0.013, 0.019, 0.026, 0.034, 0.042, 0.05]:
		if rad > maxr + 1e-4:
			break
		var hit := false
		for d in dirs:
			# (no more than a centimetre and a half up)
			if d.y * rad > lift_cap:
				continue
			var t: Dictionary = await call.call(pos + d * rad, open_)
			var pc: int = crit.call(t.by)
			if pc < bp:
				bp = pc
				best = pos + d * rad
				bd = d
			if pc == 0:
				hit = true
				break
		if hit:
			var hi: float = rad
			for b in 3:
				var mid := (lo + hi) * 0.5
				var t: Dictionary = await call.call(pos + bd * mid, open_)
				if int(crit.call(t.by)) == 0:
					hi = mid
					best = pos + bd * mid
				else:
					lo = mid
			return [best, 0]
		lo = rad
	return [best, bp]

# the thumb swung out from the palm at its root, the least way that takes it out of the gun (straight)
func _thumb_out(call: Callable, pos: Vector3, open_: Array, sd: String) -> Array:
	var t0: Dictionary = await call.call(pos, open_)
	var bs: Array = [float(open_[15]), float(open_[16])]
	var bn := seg(t0.by, sd, 4, 1)
	var cands: Array = []
	for a in [-1.05, -0.7, -0.35, 0.0, 0.35, 0.7, 1.05]:
		for b in [-1.05, -0.7, -0.35, 0.0, 0.35, 0.7, 1.05]:
			cands.append([a, b])
	var o15 := float(open_[15])
	var o16 := float(open_[16])
	cands.sort_custom(func(x, y): return absf(x[0] - o15) + absf(x[1] - o16) < absf(y[0] - o15) + absf(y[1] - o16))
	for c in cands:
		var tj: Array = open_.duplicate()
		tj[15] = c[0]
		tj[16] = c[1]
		var t: Dictionary = await call.call(pos, tj)
		var n := seg(t.by, sd, 4, 1)
		if n < bn:
			bn = n
			bs = c
		if n == 0:
			break
	var out: Array = open_.duplicate()
	out[15] = bs[0]
	out[16] = bs[1]
	return out

# every finger first opens (its joints in proportion) until it's out of the gun; then all close together, and a segment
# that meets the gun stops the joints behind it while those beyond it go on closing, so the finger wraps and rests
func _close(call: Callable, pos: Vector3, ang: Array, sd: String, pal0: int) -> Dictionary:
	# a finger in the gun opens at the joint behind the first of its segments that's in (the tip's joint for the tip,
	# the middle's for the middle): a hand on a thick grip keeps its knuckles bent round the front of it and opens
	# its outer joints, rather than straightening the whole finger off the grip
	var inn: Array = []
	var g0: Array = ang.duplicate()
	for it in 40:
		var t: Dictionary = await call.call(pos, ang)
		inn = []
		var moved := false
		for fi in 5:
			var s := first_hit(t.by, sd, fi)
			if s == 0:
				continue
			inn.append(fi)
			var j := s - 1
			var lo := func(jj: int) -> float:
				return maxf(MINJ[jj] if fi < 4 else 0.0, float(g0[fi * 3 + jj]) - max_open)
			while j >= 0 and float(ang[fi * 3 + j]) <= lo.call(j) + 1e-3:
				j -= 1
			if j >= 0:
				ang[fi * 3 + j] = maxf(float(ang[fi * 3 + j]) - 0.1, lo.call(j))
				moved = true
		if not moved:
			break
	# straight and still in: a thumb swings out (not on a melee fist, which keeps its shape, nor a melee thumb)
	for fi in (inn if max_open > 10.0 else []):
		if fi == 4 and not thumb_escape:
			continue
		if fi < 4:
			ang[fi * 3] = MINJ[0]
		else:
			for j in 3:
				ang[12 + j] = 0.0
			ang = await _thumb_out(call, pos, ang, sd)
	var locked: Array = []
	locked.resize(15)
	var stopped_at: Array = [0, 0, 0, 0, 0]
	for step in [0.1, 0.035]:
		locked.fill(false)
		for it in 60:
			var prev: Array = ang.duplicate()
			var moved := false
			for fi in 5:
				for j in 3:
					var kk: int = fi * 3 + j
					if locked[kk]:
						continue
					var mx: float = (T_MAXJ if fi == 4 else MAXJ)[j]
					var rt: float = (T_RATIO if fi == 4 else RATIO)[j]
					if float(ang[kk]) < mx:
						ang[kk] = minf(mx, float(ang[kk]) + step * rt)
						moved = true
					else:
						locked[kk] = true
			if not moved:
				break
			var t: Dictionary = await call.call(pos, ang)
			for fi in 5:
				var s := first_hit(t.by, sd, fi)
				if s == 0:
					continue
				# the segment s touched: back to before this step, and the joints that carry it stop
				for j in 3:
					ang[fi * 3 + j] = prev[fi * 3 + j]
				for j in s:
					locked[fi * 3 + j] = true
				stopped_at[fi] = s
	# a little air under each finger that came to rest on the gun (one fine step back), so the gun's sway as you
	# breathe never takes a fingertip into it
	for fi in 5:
		if int(stopped_at[fi]) > 0:
			for j in 3:
				ang[fi * 3 + j] = maxf(float(ang[fi * 3 + j]) - 0.035 * (T_RATIO if fi == 4 else RATIO)[j], -0.3)
	var fin: Dictionary = await call.call(pos, ang)
	return {"pos": pos, "j": ang.map(func(x): return snappedf(x, 0.01)), "n": int(fin[sd]), "d": float(fin["d" + sd]),
		"by": fin.by, "touch": stopped_at, "palm_left": pal0}

func run(path: String, only := "") -> Dictionary:
	var ids: Array = m._clip_guns()
	if only.begins_with("@"):
		var kk := int(only.substr(1).get_slice("/", 0))
		var nn := int(only.get_slice("/", 1))
		var part: Array = []
		for i in ids.size():
			if i % nn == kk:
				part.append(ids[i])
		ids = part
	elif only != "":
		ids = Array(only.split(","))
	var write := path != "-" and path != ""
	var out := {}
	var clean := 0
	var total := 0
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		m.player.weapon_changed()
		await m._wait(12)
		var vm: Viewmodel = m.player.vm
		if vm == null or vm.gun == null:
			continue
		ca.build_gun(m, vm.gun)
		ClipAudit.watch(vm.skel)
		await m.get_tree().physics_frame
		await m.get_tree().physics_frame
		var fx: Dictionary = Viewmodel.grip_fix().get(wid, {})
		var l := Viewmodel._v3(fx.get("l"))
		var r := Viewmodel._v3(fx.get("r"))
		# (no support curls: the hand as the viewmodel closes it by default)
		var dfl: Array = [1.0, 1.0, 1.0, 1.0, 1.0] if vm.l_long else [0.85, 0.85, 0.85, 0.85, 0.85]
		var jl: Array = fx.get("jl", from_curls(fx.get("fl", dfl), "l"))
		var jr: Array = fx.get("jr", from_curls(fx.get("fr", []), "r"))
		var m0: Dictionary = await ev(l, r, jl, jr)
		# (--ldebug) how far the support hand is from the gun: raised 1 cm at a time (and moved right, toward the gun's
		# axis), where its palm or fingers first meet it
		if OS.get_cmdline_user_args().has("--ldebug"):
			var found := ""
			for dx in [0.0, 0.02, 0.04]:
				for k in 16:
					var pp := l + Vector3(dx, 0.01 * k, 0)
					var t: Dictionary = await ev(pp, r, jl, jr)
					if int(t.l) > 0:
						found += " right %.2f: up %.2f (%d points)" % [dx, 0.01 * k, int(t.l)]
						break
			print("GRIPLDBG %s l %s:%s" % [wid, str(l), found])
			continue
		var e: Dictionary = fx.duplicate(true)
		var note := ""
		var t_0 := Time.get_ticks_msec()
		evals = 0
		# (--touchup: a fit already made, eased off the gun by a hair where it still touches: the palm a few millimetres
		# out, the touching joint opened a little; measured as the game draws it, with the gun's sway)
		if write and OS.get_cmdline_user_args().has("--touchup") and (int(m0.l) > 0 or int(m0.r) > 0):
			for sd in ["r", "l"]:
				if int(m0[sd]) == 0:
					continue
				var callt := func(p: Vector3, jj: Array) -> Dictionary:
					if sd == "l":
						return await ev(p, r, jj, jr)
					return await ev(l, p, jl, jj)
				var J: Array = (jl if sd == "l" else jr).duplicate()
				var p0: Vector3 = l if sd == "l" else r
				var critp := func(by: Dictionary) -> int:
					return palm1(by, sd)
				var pr: Array = await _place(callt, p0, J, critp, 0.008)
				var p1: Vector3 = pr[0]
				if p1 != p0:
					p1 = p0 + (p1 - p0).normalized() * ((p1 - p0).length() + 0.0015)
				for it in 6:
					var t: Dictionary = await callt.call(p1, J)
					var any := false
					for fi in 5:
						var sg := first_hit(t.by, sd, fi)
						if sg >= 2:
							J[fi * 3 + sg - 1] = maxf(float(J[fi * 3 + sg - 1]) - 0.08, 0.0)
							any = true
						elif sg == 1 and fi == 4:
							J[12] = maxf(float(J[12]) - 0.08, 0.0)
							any = true
					if not any:
						break
				var tn: Dictionary = await callt.call(p1, J)
				if int(tn[sd]) < int(m0[sd]):
					if sd == "l":
						l = p1
						jl = J.map(func(x): return snappedf(x, 0.01))
					else:
						r = p1
						jr = J.map(func(x): return snappedf(x, 0.01))
			e["jl"] = jl
			e["jr"] = jr
			e["l"] = [snappedf(l.x, 0.0001), snappedf(l.y, 0.0001), snappedf(l.z, 0.0001)]
			e["r"] = [snappedf(r.x, 0.0001), snappedf(r.y, 0.0001), snappedf(r.z, 0.0001)]
		elif write and OS.get_cmdline_user_args().has("--touchup"):
			pass
		elif write:
			# the gun hand first (the support hand finds its place round it); a hand that comes out no better keeps its
			# old fit (as joints: the same pose)
			# (--onlyl: the support hand alone, the gun hand as it was)
			var hr: Dictionary = {"n": 999, "touch": [], "palm_left": 0, "pos": r, "j": jr} if OS.get_cmdline_user_args().has("--onlyl") else await solve_hand("r", l, r, jl, jr, vm.l_long)
			if int(hr.n) < int(m0.r) or (int(hr.n) == 0):
				r = hr.pos
				jr = hr.j
			upward_ok = false
			var hl: Dictionary = await solve_hand("l", l, r, jl, jr, vm.l_long)
			upward_ok = true
			var ml: Dictionary = await ev(l, r, jl, jr)
			# (--lsupport: a support hand whose fingers rest on the gun is kept over one closed on air, if it's no more than
			# a few points into it)
			var tl := 0
			for fi in 4:
				if hl.has("touch") and int(hl.touch[fi]) > 0:
					tl += 1
			if OS.get_cmdline_user_args().has("--lsupport"):
				print("GRIPSUPPORT %s fingers on the gun %d, points %d (was %d)" % [wid, tl, hl.n, ml.l])
			if int(hl.n) < int(ml.l) or int(hl.n) == 0 and not OS.get_cmdline_user_args().has("--lsupport") or (OS.get_cmdline_user_args().has("--lsupport") and tl >= 2 and int(hl.n) <= 8):
				l = hl.pos
				jl = hl.j
			note = "touch r %s l %s%s%s; palm left r %d l %d; %d tries, %.0f s" % [str(hr.touch), str(hl.touch), " seated r " + str(hr.seated) if hr.has("seated") else "", " seated l " + str(hl.seated) if hl.has("seated") else "", hr.palm_left, hl.palm_left, evals, (Time.get_ticks_msec() - t_0) / 1000.0]
			e["jl"] = jl
			e["jr"] = jr
			e["l"] = [snappedf(l.x, 0.0001), snappedf(l.y, 0.0001), snappedf(l.z, 0.0001)]
			e["r"] = [snappedf(r.x, 0.0001), snappedf(r.y, 0.0001), snappedf(r.z, 0.0001)]
			e.erase("fl")
			e.erase("fr")
		var m1: Dictionary = await ev(l, r, jl, jr)
		out[wid] = e
		var n := int(m1.l) + int(m1.r)
		total += n
		if n == 0:
			clean += 1
		print("GRIPSOLVE %s %s: before L %d R %d; after L %d (%.3f m) R %d (%.3f m) %s %s" % [wid, "long" if vm.l_long else "hand",
			m0.l, m0.r, m1.l, m1.dl, m1.r, m1.dr, note, "" if n == 0 else "STILL " + str(m1.by)])
	if write:
		var all_: Dictionary = Viewmodel.grip_fix().duplicate(true)
		for k in out:
			all_[k] = out[k]
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(all_, "\t", true))
		f.close()
		Viewmodel._grip_fix = null
	print("GRIPSOLVE clean %d/%d, points in %d" % [clean, ids.size(), total])
	return {"clean": clean, "of": ids.size(), "points": total}

# (build 68) melee: every blade, club and tool in your hand (--gripsolve=PATH --melee). What moves is the handle in the
# hand (grip_fix's "m", in the hand's own space), searched the same way for where the fingers close round it; then each
# finger of the right hand (and the left, on a two-handed haft) closes joint by joint till it rests on the handle
func melee_ids() -> Array:
	var ids: Array = []
	for k in Game.DB.items:
		var it: Dictionary = Game.item(k)
		# (the piston fist is a gauntlet worn over the hand: the hand is meant to be in it)
		if String(it.get("t", "")) == "weapon" and String(it.get("kind", "")) == "melee" and not String(k) in ["fists", "piston_fist"]:
			ids.append(String(k))
	ids.sort()
	return ids

func run_melee(path: String, only := "") -> Dictionary:
	var ids := melee_ids()
	if only.begins_with("@"):
		var kk := int(only.substr(1).get_slice("/", 0))
		var nn := int(only.get_slice("/", 1))
		var part: Array = []
		for i in ids.size():
			if i % nn == kk:
				part.append(ids[i])
		ids = part
	elif only != "":
		ids = Array(only.split(","))
	var write := path != "-" and path != ""
	var out := {}
	var clean := 0
	var total := 0
	for wid in ids:
		Game.give(wid, 1)
		Game.weapon = wid
		m.player.weapon_changed()
		await m._wait(12)
		var vm: Viewmodel = m.player.vm
		if vm == null or vm.gun == null or vm.melee_kind == "":
			continue
		var two: bool = is_instance_valid(vm.l_curl) and vm.l_curl.bones.size() > 0 and (wid in ["sledge", "bat"] or bool(Game.item(wid).get("two", false)))
		ca.build_gun(m, vm.gun)
		ClipAudit.watch(vm.skel)
		await m.get_tree().physics_frame
		await m.get_tree().physics_frame
		var fx: Dictionary = Viewmodel.grip_fix().get(wid, {})
		var adj := Viewmodel._v3(fx.get("m"))
		var ladj := Viewmodel._v3(fx.get("ml"))
		var jr: Array = fx.get("jr", from_curls([1.3, 1.3, 1.3, 1.3, 1.3], "r"))
		var jl: Array = fx.get("jl", from_curls([1.35, 1.35, 1.35, 1.35, 1.35], "l")) if two else []
		var mev := func(a: Vector3, l_: Array, r_: Array, la := Vector3.INF) -> Dictionary:
			evals += 1
			vm.melee_nudge(a)
			vm.melee_lnudge(ladj if la == Vector3.INF else la)
			vm.joints(l_, r_)
			await m.get_tree().process_frame
			await m.get_tree().process_frame
			await m.get_tree().process_frame
			return ca.measure(vm.skel)
		var m0: Dictionary = await mev.call(adj, jl, jr)
		if OS.get_cmdline_user_args().has("--mdbg") and two:
			for dy in [0.0, -0.1, 0.1]:
				await mev.call(adj, jl, jr, Vector3(0, dy, 0))
				var hb: int = vm.skel.find_bone("hand_l")
				print("MDBG %s dy %.2f hand_l %s lt %s valid %s" % [wid, dy, str(ClipAudit.poses[hb].origin if hb < ClipAudit.poses.size() else "-"), str(vm.melee_lt.position if is_instance_valid(vm.melee_lt) else "none"), is_instance_valid(vm.melee_lt)])
		var t_0 := Time.get_ticks_msec()
		evals = 0
		var e: Dictionary = fx.duplicate(true)
		# (build 70, --mthumb) the thumbs only, on a fit already made: a thumb whose root presses into the handle swung a
		# little (at most a fifth of a radian each way, so it stays tucked over the fingers) and opened a little, the
		# least change that clears it
		if write and OS.get_cmdline_user_args().has("--mthumb"):
			for sd in (["r", "l"] if two else ["r"]):
				var J: Array = (jr if sd == "r" else jl).duplicate()
				var mt: Dictionary = await mev.call(adj, jl, jr, ladj)
				var n0 := seg(mt.by, sd, 4, 1)
				if n0 == 0:
					continue
				var best: Array = J.duplicate()
				var bn := n0
				var bcost := 0.0
				for dz in [0.0, -0.1, 0.1, -0.2, 0.2]:
					for dyw in [0.0, -0.1, 0.1, -0.2, 0.2]:
						for op in [0.0, 0.15, 0.3]:
							var T: Array = J.duplicate()
							T[15] = float(J[15]) + dz
							T[16] = float(J[16]) + dyw
							for k in 3:
								T[12 + k] = maxf(0.0, float(J[12 + k]) - op)
							var t: Dictionary
							if sd == "r":
								t = await mev.call(adj, jl, T, ladj)
							else:
								t = await mev.call(adj, T, jr, ladj)
							var n := seg(t.by, sd, 4, 1)
							var cost: float = absf(dz) + absf(dyw) + op
							if n < bn or (n == bn and cost < bcost):
								bn = n
								best = T
								bcost = cost
				if bn < n0:
					if sd == "r":
						jr = best.map(func(x): return snappedf(x, 0.01))
					else:
						jl = best.map(func(x): return snappedf(x, 0.01))
			e["jr"] = jr
			if two:
				e["jl"] = jl
		elif write:
			var callr := func(p: Vector3, jj: Array) -> Dictionary:
				return await mev.call(p, jl, jj)
			# (--mkeep: the handle and the hands stay where they were, only each finger opens and closes onto the handle;
			# moving them let the hand go off the haft and the trigger finger point)
			var keep := OS.get_cmdline_user_args().has("--mkeep")
			wrap_fingers = [0, 1, 2, 3]
			thumb_escape = false
			if keep:
				max_open = 0.35
			var hr: Dictionary = await fit(callr, "r", adj, jr, not keep, false, not keep)
			if int(hr.n) <= int(m0.r):
				adj = hr.pos
				jr = hr.j
			if two:
				var calll := func(p: Vector3, jj: Array) -> Dictionary:
					return await mev.call(adj, jj, jr, p)
				# (the left hand 30 cm up the haft was past where the arm reaches, so it stayed in the haft wherever it was
				# sent: tried nearer the right hand, as a bat or an axe is held, and the best place kept)
				var J0: Array = []
				J0.resize(18)
				J0.fill(0.0)
				var bsc := -1e9
				var start := ladj
				# (build 70) first which way the hand is turned on the haft: its thumb up or down it, its fingers at
				# eight angles round it, each tried at a few places, the best wrap kept
				var best_o: Array = []
				if not keep:
					var bo := -1e9
					for sgn in [1.0, -1.0]:
						for ai in 8:
							var a: float = ai * TAU / 8.0
							vm.melee_lorient(a, sgn)
							for dy in [0.0, -0.1]:
								for ox in [0.0, -0.04, 0.04]:
									for oz in [0.0, -0.04, 0.04]:
										var c := ladj + Vector3(ox, dy, oz)
										var sc0: float = await _wrap_score(calll, c, "l", J0)
										if sc0 > bo:
											bo = sc0
											best_o = [a, sgn]
											start = c
					print("GRIPMELEE %s left turned %s on the haft, wrap %.2f" % [wid, str(best_o), bo])
					vm.melee_lorient(best_o[0], best_o[1])
					bsc = bo
				# (and off the haft's axis: the hand was set with the haft through the middle of its palm)
				for dy in ([] if keep or not best_o.is_empty() else [0.0, -0.05, -0.1, -0.15, -0.2]):
					for ox in [0.0, -0.04, 0.04]:
						for oz in [0.0, -0.04, 0.04]:
							var c := ladj + Vector3(ox, dy, oz)
							var sc: float = await _wrap_score(calll, c, "l", J0)
							if sc > bsc:
								bsc = sc
								start = c
				var hl: Dictionary = await fit(calll, "l", start, jl, not keep, false, not keep)
				var ml: Dictionary = await mev.call(adj, jl, jr, ladj)
				print("GRIPMELEE %s left: as it was %d, fit %d (palm left %d) at %s from %s, score %.2f" % [wid, ml.l, hl.n, hl.palm_left, str(hl.pos), str(start), bsc])
				if int(hl.n) <= int(ml.l) or not best_o.is_empty():
					jl = hl.j
					ladj = hl.pos
					if not best_o.is_empty():
						e["mlo"] = [snappedf(best_o[0], 0.0001), best_o[1]]
			e["m"] = [snappedf(adj.x, 0.0001), snappedf(adj.y, 0.0001), snappedf(adj.z, 0.0001)]
			e["jr"] = jr
			if two:
				e["jl"] = jl
				e["ml"] = [snappedf(ladj.x, 0.0001), snappedf(ladj.y, 0.0001), snappedf(ladj.z, 0.0001)]
		# (ladj passed in: a lambda keeps the value a variable had when it was made)
		var m1: Dictionary = await mev.call(adj, jl, jr, ladj)
		out[wid] = e
		var n := int(m1.l) + int(m1.r)
		total += n
		if n == 0:
			clean += 1
		print("GRIPSOLVE %s %s: before L %d R %d; after L %d (%.3f m) R %d (%.3f m) touch r [] l []; %d tries, %.0f s %s" % [wid, "two" if two else "melee",
			m0.l, m0.r, m1.l, m1.dl, m1.r, m1.dr, evals, (Time.get_ticks_msec() - t_0) / 1000.0, "" if n == 0 else "STILL " + str(m1.by)])
	if write:
		var all_: Dictionary = Viewmodel.grip_fix().duplicate(true)
		for k in out:
			all_[k] = out[k]
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(all_, "\t", true))
		f.close()
		Viewmodel._grip_fix = null
	print("GRIPSOLVE melee clean %d/%d, points in %d" % [clean, ids.size(), total])
	return {"clean": clean, "of": ids.size(), "points": total}
