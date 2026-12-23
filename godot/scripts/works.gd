# Dustwell Works (build 61): settlement building, the last of the plan's "new mechanics after parity". A plot of open
# ground on the west side of Dustwell, past Corran's House, with a claim notice on a board. Stake the claim (the town
# has to think well enough of you, and it costs chits) and the board becomes the Works ledger: build tents and shacks,
# garden beds, a hand pump and rain tanks, fire pits, tables, lamps and strings of lights, market stalls, sandbags,
# scrap fences and a watchtower, each for chits and the scrap you've gathered (scrap metal, duct tape, gears, copper wire).
#
# Building is done standing on the plot, in the world: pick a piece on the ledger and its outline stands in front of
# you, green where it fits and red where it doesn't (off the plot, too steep, in the way of something). Walk it to the
# spot, turn it, place it. Touch: FIRE places, RLD turns, NADE stops. Keyboard: click or F places, R turns, X stops.
#
# People come once there's room: a settler a day while there are beds, food and water enough for one more. Every
# third one stands guard (armed, and they meet raiders like the town's deputies do); the rest farm, haul scrap, or keep
# a stall. What the Works makes (food, water and scrap past what its people need, and the stalls' takings) goes into
# the ledger's crate, a day at a time, a week at most. Dustwell thinks better of you as the Works grows, and Meridian
# Free Radio has something to say about it. Everything is kept in Game.works and saved with the game.
class_name Works
extends Node3D

const CX := -165.0
const CZ := 88.0
const PLOT_R := 24.0
const CLAIM := 250
const CLAIM_REP := 0          # Dustwell must see you as neutral or better
const MAX_PEOPLE := 12
const MATS := {"scrap_metal": "scrap metal", "duct_tape": "duct tape", "gears": "gears", "copper_wire": "copper wire"}

# what you can build: the piece it is (Frontier's kind and its settings), what it costs, its footprint (half widths
# before turning), and what it gives the town
const CAT := {
	"tent": {"n": "Bedroll tent", "k": "tent", "cost": 40, "mat": {"scrap_metal": 1}, "fp": [1.5, 1.9], "beds": 1,
		"desc": "Canvas over a frame and a bedroll. A bed for one settler."},
	"shack": {"n": "Settler shack", "k": "shack", "x": {"w": 5.0, "d": 4.0, "door": 0.0}, "cost": 220, "mat": {"scrap_metal": 6, "duct_tape": 2}, "fp": [2.6, 2.1], "beds": 3, "flat": 1.0,
		"desc": "Plank walls, a tin roof, three bunks. Beds for three."},
	"garden": {"n": "Garden bed", "k": "garden", "x": {"w": 3.0, "d": 2.0}, "cost": 60, "mat": {"scrap_metal": 1}, "fp": [1.6, 1.1], "food": 2,
		"desc": "A raised bed of prickly pear and beans. Feeds two."},
	"handpump": {"n": "Hand pump", "k": "handpump", "cost": 120, "mat": {"scrap_metal": 3, "gears": 1}, "fp": [0.8, 0.8], "water": 3,
		"desc": "A pump down to the water table. Water for three."},
	"watertank": {"n": "Rain tank", "k": "watertank", "cost": 150, "mat": {"scrap_metal": 4, "duct_tape": 1}, "fp": [0.9, 0.9], "water": 2,
		"desc": "A tin tank on legs, fed from the roofs. Water for two."},
	"campfire": {"n": "Fire pit", "k": "campfire", "x": {"pit": "stones"}, "cost": 20, "mat": {}, "fp": [0.9, 0.9], "comfort": 2,
		"desc": "A ring of stones. Somewhere to sit of an evening."},
	"table": {"n": "Table", "k": "table", "cost": 30, "mat": {"scrap_metal": 1}, "fp": [1.0, 0.6], "comfort": 1,
		"desc": "Planks on legs, and whatever's left on it."},
	"washline": {"n": "Washing line", "k": "washline", "cost": 20, "mat": {}, "fp": [2.0, 0.5], "comfort": 1,
		"desc": "Two poles and a line. Clean shirts, for a change."},
	"lamp": {"n": "Lamp post", "k": "lamp", "cost": 45, "mat": {"copper_wire": 1}, "fp": [0.7, 0.5], "comfort": 1, "light": Vector3(0.58, 2.7, 0),
		"desc": "A lantern on a pole, lit at dusk."},
	"lights": {"n": "String of lights", "k": "lights", "x": {"len": 8.0}, "cost": 60, "mat": {"copper_wire": 2}, "fp": [4.2, 0.4], "comfort": 2, "light": Vector3(0, 3.0, 0),
		"desc": "Bulbs on a wire between two poles, over the middle of things."},
	"stall": {"n": "Market stall", "k": "stall", "cost": 180, "mat": {"scrap_metal": 4, "duct_tape": 2}, "fp": [1.5, 1.1], "trade": 1,
		"desc": "A counter under an awning. A settler keeps it, and the takings go in the crate."},
	"sandbags": {"n": "Sandbag wall", "k": "sandbags", "x": {"len": 4.0}, "cost": 35, "mat": {}, "fp": [2.1, 0.5], "defense": 1,
		"desc": "Waist-high cover, four metres of it."},
	"fence": {"n": "Scrap fence", "k": "fence", "x": {"len": 8.0}, "cost": 50, "mat": {"scrap_metal": 2}, "fp": [4.1, 0.3], "defense": 1,
		"desc": "Tin and planks on posts, eight metres of it."},
	"tower": {"n": "Watchtower", "k": "tower", "cost": 280, "mat": {"scrap_metal": 8, "gears": 1}, "fp": [1.9, 1.9], "defense": 4, "flat": 1.6,
		"desc": "A lookout on four legs. A guard posts by it."},
}
const LOOSE_H := {"tent": 2.0, "garden": 0.45, "stall": 1.0, "handpump": 1.2, "table": 0.8, "sandbags": 0.9, "fence": 2.0, "watertank": 2.9}
const ORDER := ["tent", "shack", "garden", "handpump", "watertank", "campfire", "table", "washline", "lamp", "lights", "stall", "sandbags", "fence", "tower"]

const FIRST_F := ["Ada", "Bea", "Clem", "Dora", "Etta", "Faye", "Greta", "Hattie", "Ida", "June", "Lottie", "Mae", "Nell", "Opal", "Ruth", "Tess"]
const FIRST_M := ["Abe", "Bram", "Cy", "Dell", "Ezra", "Floyd", "Gus", "Hank", "Ike", "Jem", "Lyle", "Moss", "Ned", "Otis", "Rufus", "Wade"]
const LAST := ["Ashby", "Barlow", "Crane", "Dunmore", "Ellis", "Fenwick", "Garrow", "Hollis", "Kettle", "Lusk", "Marsh", "Pruitt", "Rook", "Slade", "Tull", "Vance"]
const ROLE_N := {"militia": "guard", "farmer": "farmer", "hand": "scrap hand", "trader": "stall keeper"}

static var inst: Works

var main
var nodes := {}            # piece id -> its node
var board: Node3D
var placing := ""          # the catalog key being placed ("" when not)
var rot := 0
var ghost: Node3D
var ghost_ok: StandardMaterial3D
var ghost_bad: StandardMaterial3D
var ghost_at := Vector3.ZERO
var ghost_why := ""
var panel: PanelContainer
var info: Label
var lamps: Array = []
var tick_t := 0.0

# ================================================================ state
static func S() -> Dictionary:
	if not (Game.works is Dictionary):
		Game.works = {}
	var w: Dictionary = Game.works
	if not w.has("owned"):
		w["owned"] = false
	for k in ["pieces", "people", "crate"]:
		if not (w.get(k) is Array):
			w[k] = []
	return w

# after a load: JSON brings every number back as a float
static func normalize() -> void:
	var w := S()
	w["next"] = int(w.get("next", 0))
	w["last"] = int(w.get("last", 0))
	w["arrived"] = int(w.get("arrived", 0))
	w["chits"] = int(w.get("chits", 0))
	for p in w.pieces:
		p["r"] = int(p.get("r", 0))
	for it in w.crate:
		it[1] = int(it[1])
	for s in w.people:
		s["day"] = int(s.get("day", 1))

static func owned() -> bool:
	return bool(S().get("owned", false))

static func stats() -> Dictionary:
	var t := {"beds": 0, "food": 0, "water": 0, "comfort": 0, "trade": 0, "defense": 0}
	for p in S().pieces:
		var c: Dictionary = CAT.get(String(p.t), {})
		for k in t:
			t[k] += int(c.get(k, 0))
	t["people"] = S().people.size()
	t["guards"] = S().people.filter(func(s): return String(s.role) == "militia").size()
	return t

static func can_claim() -> String:
	if owned():
		return "yours"
	if Game.rep_of("dustwell") < CLAIM_REP:
		return "Dustwell won't sell you land while they see you as %s." % Game.rep_title(Game.rep_of("dustwell")).to_lower()
	if Game.caps < CLAIM:
		return "The claim costs %d chits." % CLAIM
	return ""

static func claim() -> bool:
	if can_claim() != "":
		return false
	Game.caps -= CLAIM
	var w := S()
	w["owned"] = true
	w["last"] = Game.day
	Game.flags["works_claimed"] = 1
	Game.msg("The plot west of Dustwell is yours: Dustwell Works. Build from the ledger on the board.")
	Game.banner("DUSTWELL WORKS", "The claim is staked")
	Sfx.cue("q_update")
	if is_instance_valid(inst):
		inst._dress_board()
	return true

static func mat_text(c: Dictionary) -> String:
	var parts: Array = ["%d chits" % int(c.cost)]
	for m in c.get("mat", {}):
		parts.append("%d %s" % [int(c.mat[m]), "gear" if m == "gears" and int(c.mat[m]) == 1 else MATS.get(m, m)])
	return ", ".join(parts)

static func afford(key: String) -> String:
	var c: Dictionary = CAT[key]
	if Game.caps < int(c.cost):
		return "not enough chits"
	for m in c.get("mat", {}):
		if Game.count(m) < int(c.mat[m]):
			return "short of %s (%d of %d)" % [MATS.get(m, m), Game.count(m), int(c.mat[m])]
	return ""

static func _pay(key: String, sign := 1.0) -> void:
	var c: Dictionary = CAT[key]
	if sign > 0.0:
		Game.caps -= int(c.cost)
		for m in c.get("mat", {}):
			Game.take(m, int(c.mat[m]))
	else:
		# taking a piece down gives back half
		Game.caps += int(c.cost) / 2
		for m in c.get("mat", {}):
			var n := int(c.mat[m]) / 2
			if n > 0:
				Game.give(m, n)

# the record Frontier builds a piece from
static func rec(p: Dictionary) -> Dictionary:
	var c: Dictionary = CAT[String(p.t)]
	var d := Frontier.R(String(c.k), float(p.x), float(p.z), int(p.r), c.get("x", {}))
	d["wear"] = 0.55
	return d

# the ground a piece covers, turned: [x0, x1, z0, z1]
static func footprint(key: String, x: float, z: float, r: int) -> Array:
	var fp: Array = CAT[key].fp
	var hw := float(fp[0])
	var hd := float(fp[1])
	if r % 2 == 1:
		var t := hw
		hw = hd
		hd = t
	return [x - hw, x + hw, z - hd, z + hd]

const BOARD_FP := [CX - 1.3, CX + 1.3, CZ - 0.9, CZ + 1.9]

# whether a piece fits there: "" if it does, otherwise why not
static func fits(key: String, x: float, z: float, r: int, skip := "") -> String:
	var f := footprint(key, x, z, r)
	for c in [Vector2(f[0], f[2]), Vector2(f[1], f[2]), Vector2(f[0], f[3]), Vector2(f[1], f[3])]:
		if c.distance_to(Vector2(CX, CZ)) > PLOT_R:
			return "off the plot"
	var lo := INF
	var hi := -INF
	for i in 3:
		for j in 3:
			var h := Game.height(lerpf(f[0], f[1], i * 0.5), lerpf(f[2], f[3], j * 0.5))
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if hi - lo > float(CAT[key].get("flat", 1.3)):
		return "the ground's too steep"
	var others: Array = [BOARD_FP]
	for p in S().pieces:
		if String(p.id) != skip:
			others.append(footprint(String(p.t), float(p.x), float(p.z), int(p.r)))
	for o in others:
		if f[0] < float(o[1]) + 0.3 and f[1] > float(o[0]) - 0.3 and f[2] < float(o[3]) + 0.3 and f[3] > float(o[2]) - 0.3:
			return "in the way of something built"
	if Game.player:
		var pp: Vector3 = Game.player.global_position
		if pp.x > f[0] - 0.35 and pp.x < f[1] + 0.35 and pp.z > f[2] - 0.35 and pp.z < f[3] + 0.35:
			return "you're standing there"
	return ""

# ================================================================ the world
func setup(m) -> void:
	main = m
	inst = self
	ghost_ok = _ghost_mat(Color(0.35, 1.0, 0.5, 0.4))
	ghost_bad = _ghost_mat(Color(1.0, 0.3, 0.25, 0.4))
	board = main.frontier.build(Frontier.R("board", CX, CZ, 0))
	add_child(board)
	board.global_position = Vector3(CX, Game.height(CX, CZ), CZ)
	_body_from(board, Frontier.R("board", CX, CZ, 0), [AABB(Vector3(-1.0, 0, -0.15), Vector3(2.0, 2.2, 0.3))])
	_dress_board()
	for p in S().pieces:
		_spawn(p)
	_points()
	_refresh_people_talk()

func _exit_tree() -> void:
	if inst == self:
		inst = null

static func _ghost_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _dress_board() -> void:
	var l: Label3D = board.get_node_or_null("Title")
	if l == null:
		l = Label3D.new()
		l.name = "Title"
		l.font_size = 64
		l.pixel_size = 0.0034    # (build 104: at 0.0055 it ran a hand past the board either side)
		l.outline_size = 0
		l.double_sided = false
		l.modulate = Color(0.12, 0.08, 0.05)
		l.position = Vector3(0, 1.62, 0.1)
		board.add_child(l)
	l.text = "DUSTWELL WORKS" if owned() else "LAND FOR CLAIM\nsee notice"

func _points() -> void:
	var objs = main.objects
	var at := Vector3(CX, 0, CZ + 1.3)
	for kk in objs.grid:
		for o in (objs.grid[kk] as Array).duplicate():
			if String(o.get("id", "")).begins_with("works:"):
				objs.grid[kk].erase(o)
	objs.add_dynamic({"_k": "point", "id": "works:board", "x": at.x, "z": at.z, "y": Game.height(at.x, at.z), "r": 2.4})

static func label(o: Dictionary) -> Variant:
	if String(o.id) != "works:board":
		return null
	return "Open the Works ledger" if owned() else "Read the claim notice"

static func use(o: Dictionary) -> void:
	if String(o.id) != "works:board":
		return
	Game.main.hud.screens.open_works()

# a piece in the world, with its own colliders (walked round, and baked round by the navigation)
func _spawn(p: Dictionary) -> void:
	var d := rec(p)
	var n: Node3D = main.frontier.build(d)
	if n == null:
		return
	add_child(n)
	var g := Frontier._ground(d)
	n.global_position = Vector3(float(d.x), g, float(d.z))
	n.rotation.y = int(d.r) * PI * 0.5
	if String(d.k) == "campfire":
		main.town.add_fire(n.global_position, 1.0)
	var extra: Array = []
	if String(d.k) == "shack":
		# the floor stands on its footing: something to stand on, however the ground falls away under it
		extra.append(AABB(Vector3(-float(d.w) * 0.5, -0.3, -float(d.d) * 0.5), Vector3(float(d.w), 0.3, float(d.d))))
	if String(d.k) == "tower":
		# the four legs (Frontier counts the tower among what's left standing, with no walls of its own)
		for sx in [-1.45, 1.45]:
			for sz in [-1.45, 1.45]:
				extra.append(AABB(Vector3(sx - 0.18, -0.3, sz - 0.18), Vector3(0.36, 4.9, 0.36)))
	_body_from(n, d, extra)
	var c: Dictionary = CAT[String(p.t)]
	# a piece Frontier builds without walls of its own (a tent, a bed of soil, a stall) still stands in the way:
	# a block the size of its footprint, as high as it is
	var body: StaticBody3D = n.get_node("WorksBody")
	if body.get_child_count() == 0 and LOOSE_H.has(String(p.t)):
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var fp: Array = c.fp
		bs.size = Vector3(float(fp[0]) * 1.7, float(LOOSE_H[String(p.t)]), float(fp[1]) * 1.7)
		cs.shape = bs
		cs.position = Vector3(0, bs.size.y * 0.5, 0)
		body.add_child(cs)
	if c.has("light"):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.55)
		l.omni_range = 9.0 if String(p.t) == "lamp" else 12.0
		l.light_energy = 0.0
		l.position = c.light
		l.shadow_enabled = false
		n.add_child(l)
		lamps.append(l)
	nodes[String(p.id)] = n

func _body_from(n: Node3D, d: Dictionary, extra: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "WorksBody"
	body.collision_layer = 1
	body.add_to_group("nav_props")
	n.add_child(body)
	var g := n.global_position.y
	var inv := n.global_transform.affine_inverse()
	for s in Frontier._solids_of(d):
		var lo := Vector3(float(s[0]), maxf(float(s[4]), g - 1.0), float(s[2]))
		var hi := Vector3(float(s[1]), float(s[5]), float(s[3]))
		if hi.x - lo.x < 0.02 or hi.z - lo.z < 0.02 or hi.y - lo.y < 0.05:
			continue
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var c := inv * ((lo + hi) * 0.5)
		var sz := hi - lo
		if int(d.get("r", 0)) % 2 == 1:
			sz = Vector3(sz.z, sz.y, sz.x)
		bs.size = sz
		cs.shape = bs
		cs.position = c
		body.add_child(cs)
	for ab: AABB in extra:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = ab.size
		cs.shape = bs
		cs.position = ab.get_center()
		body.add_child(cs)

func _rebake() -> void:
	if main.has_method("_bake_nav"):
		main.nav_center = Vector3(1e9, 0, 1e9)
		main._bake_nav()

# ================================================================ building
static func place_at(key: String, x: float, z: float, r: int) -> String:
	if not owned():
		return "not claimed"
	var why := afford(key)
	if why == "":
		why = fits(key, x, z, r)
	if why != "":
		return why
	_pay(key)
	var w := S()
	w["next"] = int(w.get("next", 0)) + 1
	var p := {"id": "w%d" % int(w.next), "t": key, "x": snappedf(x, 0.01), "z": snappedf(z, 0.01), "r": posmod(r, 4)}
	w.pieces.append(p)
	if is_instance_valid(inst):
		inst._spawn(p)
		inst._rebake()
		inst._refresh_people_talk()
	return ""

static func remove(id: String) -> bool:
	var w := S()
	for p in w.pieces:
		if String(p.id) == id:
			w.pieces.erase(p)
			_pay(String(p.t), -1.0)
			if is_instance_valid(inst) and inst.nodes.has(id):
				var n: Node3D = inst.nodes[id]
				for l in n.find_children("*", "OmniLight3D", true, false):
					inst.lamps.erase(l)
				n.queue_free()
				inst.nodes.erase(id)
				inst._rebake()
			if is_instance_valid(inst):
				inst._refresh_people_talk()
			return true
	return false

# ---------------------------------------------------------------- placing in the world
func start_place(key: String) -> void:
	if main.hud.screens.is_open():
		main.hud.screens.close()
	placing = key
	_make_ghost()
	_make_panel()
	main.hud.touch.queue_redraw()
	Game.msg("%s: walk it to the spot. FIRE places, RLD turns, NADE stops." % String(CAT[key].n))

func stop_place() -> void:
	placing = ""
	if ghost:
		ghost.queue_free()
		ghost = null
	if panel:
		panel.queue_free()
		panel = null
	main.hud.touch.queue_redraw()

func _make_ghost() -> void:
	if ghost:
		ghost.queue_free()
	ghost = main.frontier.build(rec({"t": placing, "x": CX, "z": CZ, "r": 0}))
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		main.chunks.kit_q.erase(mi)
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l in ghost.find_children("*", "Light3D", true, false):
		l.queue_free()
	for b in ghost.find_children("*", "CollisionObject3D", true, false):
		b.queue_free()
	for gp in ghost.find_children("*", "GPUParticles3D", true, false):
		gp.queue_free()
	add_child(ghost)

func _ghost_paint(ok: bool) -> void:
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = ghost_ok if ok else ghost_bad

func button_label(k: String, def: String) -> String:
	return {"fire": "PLACE", "reload": "TURN", "nade": "STOP"}.get(k, def)

func touch(k: String, on: bool) -> bool:
	if placing == "" or not (k in ["fire", "reload", "nade"]):
		return false
	if on:
		match k:
			"fire": place()
			"reload": turn()
			"nade": stop_place()
	return true

func turn() -> void:
	rot = (rot + 1) % 4

func place() -> void:
	if placing == "":
		return
	var key := placing
	var why := place_at(key, ghost_at.x, ghost_at.z, rot)
	if why != "":
		Game.msg("Can't build there: %s." % why)
		Sfx.play("k_click", -4.0)
		return
	Sfx.play("k_metal_click", -4.0)
	Game.msg("%s built." % String(CAT[key].n))
	if afford(key) != "":
		stop_place()
		Game.msg("That's all you can afford of those for now.")

func _unhandled_input(e: InputEvent) -> void:
	if placing == "" or Game.paused:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		place()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_F: place()
			KEY_R: turn()
			KEY_X: stop_place()
			_: return
		get_viewport().set_input_as_handled()

func _physics_process(dt: float) -> void:
	if placing != "" and ghost and Game.player:
		var pp: Vector3 = Game.player.global_position
		if Vector2(pp.x - CX, pp.z - CZ).length() > PLOT_R + 40.0:
			stop_place()
			Game.msg("You left the Works; building stopped.")
			return
		var fp: Array = CAT[placing].fp
		var dist := maxf(float(fp[0]), float(fp[1])) + 2.2
		var fw := -Game.player.global_basis.z
		fw.y = 0.0
		fw = fw.normalized() if fw.length() > 0.01 else Vector3.FORWARD
		var at := pp + fw * dist
		at.x = snappedf(at.x, 0.5)
		at.z = snappedf(at.z, 0.5)
		ghost_at = at
		var d := rec({"t": placing, "x": at.x, "z": at.z, "r": rot})
		ghost.global_position = Vector3(at.x, Frontier._ground(d), at.z)
		ghost.rotation.y = rot * PI * 0.5
		ghost_why = afford(placing)
		if ghost_why == "":
			ghost_why = fits(placing, at.x, at.z, rot)
		_ghost_paint(ghost_why == "")
		if info:
			info.text = "BUILDING  %s   %s   turned %d°   %s" % [String(CAT[placing].n).to_upper(), mat_text(CAT[placing]), rot * 90,
				"fits here" if ghost_why == "" else "can't: " + ghost_why]
	tick_t -= dt
	if tick_t <= 0.0:
		tick_t = 2.0
		var night := Game.time < 0.26 or Game.time > 0.77
		for l in lamps:
			if is_instance_valid(l):
				(l as OmniLight3D).light_energy = 1.6 if night else 0.0
		if owned() and not Game.paused:
			daily()

func _make_panel() -> void:
	if panel:
		panel.queue_free()
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.03, 0.8)
	sb.border_color = Color(0.95, 0.78, 0.45, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_top = 48
	panel.offset_left = 200
	panel.offset_right = -200
	main.hud.root.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 16)
	info.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	for b in [["PLACE", place], ["TURN", turn], ["STOP", stop_place]]:
		var x := Button.new()
		x.text = b[0]
		x.custom_minimum_size = Vector2(110, 40)
		x.add_theme_font_size_override("font_size", 16)
		x.pressed.connect(b[1])
		row.add_child(x)

# ================================================================ the days
static func _put(item: String, n: int) -> void:
	if n <= 0:
		return
	var c: Array = S().crate
	for it in c:
		if String(it[0]) == item:
			it[1] = int(it[1]) + n
			return
	c.append([item, n])

# what happened since the last look: arrivals, then what each day made (a week at most)
static func daily() -> Array:
	var w := S()
	var notes: Array = []
	if not owned():
		return notes
	var last := int(w.get("last", Game.day))
	var days := clampi(Game.day - last, 0, 7)
	w["last"] = Game.day
	for d in days:
		var t := stats()
		var pop := int(t.people)
		var fed := int(t.food) >= pop and int(t.water) >= pop
		var share := 1.0 if fed else 0.5
		var food_left := int(t.food) - pop
		for i in maxi(0, food_left):
			_put(["prickly_pop", "jerky", "prickly_pop", "stew"][(Game.day + d + i) % 4], 1)
		_put("purified_water", maxi(0, int(t.water) - pop))
		var takings := 0
		for s in w.people:
			match String(s.role):
				"farmer":
					if (Game.day + d) % 2 == 0:
						_put("med_herbs", 1)
				"hand":
					_put("scrap_metal", 1)
					if (Game.day + d + hash(String(s.id))) % 3 == 0:
						_put(["duct_tape", "gears", "copper_wire"][(Game.day + d) % 3], 1)
				"trader":
					takings += int(round(14.0 * share * (1.0 + float(t.comfort) / 8.0)))
		w["chits"] = int(w.get("chits", 0)) + takings
	if days > 0 and not w.crate.is_empty():
		notes.append("There's something in the Works crate.")
	# a settler a day, while there's a bed, food and water for one more
	var t2 := stats()
	var pop2 := int(t2.people)
	if pop2 < mini(int(t2.beds), MAX_PEOPLE) and int(t2.food) >= pop2 + 1 and int(t2.water) >= pop2 + 1 and int(w.get("arrived", 0)) < Game.day:
		var s := _arrive()
		notes.append("%s has come to live at the Works (a %s)." % [String(s.n), String(ROLE_N[s.role])])
	for n in notes:
		Game.msg(String(n))
	return notes

static func _arrive() -> Dictionary:
	var w := S()
	w["arrived"] = Game.day
	var i: int = w.people.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("works%d" % i) + int(w.get("next", 0))
	var fem := rng.randf() < 0.5
	var role := "militia" if i % 3 == 2 else "hand"
	if role != "militia":
		var t := stats()
		var traders: int = w.people.filter(func(s): return String(s.role) == "trader").size()
		var farmers: int = w.people.filter(func(s): return String(s.role) == "farmer").size()
		if int(t.trade) > traders:
			role = "trader"
		elif int(t.food) > farmers * 3 and farmers < 3:
			role = "farmer"
	var nm := "%s %s" % [(FIRST_F if fem else FIRST_M)[rng.randi() % 16], LAST[rng.randi() % 16]]
	var skins := ["#e0ac88", "#d2a07a", "#b88a62", "#a8724c", "#8a5636", "#6a4028"]
	var bodies := ["#6a5a48", "#5a5a4a", "#8a7a5a", "#4a4a50", "#7a4a3a", "#5a6a5a"]
	var s := {"id": ("works_guard%d" % i) if role == "militia" else ("works_s%d" % i), "n": nm, "role": role, "day": Game.day,
		"look": {"fem": fem, "body": bodies[rng.randi() % bodies.size()], "skin": skins[rng.randi() % skins.size()],
			"hat": ["cap", "wide", null, null][rng.randi() % 4] if role != "militia" else "cap", "coat": null, "bulk": 1.0 + rng.randf() * 0.12}}
	w.people.append(s)
	var n: int = w.people.size()
	if n in [3, 6, 9]:
		Game.rep("dustwell", 1)
	if n >= 6:
		Game.flags["works_town"] = 1
	_settle(s, is_instance_valid(inst))
	_talk_all()
	return s

# where a settler lives: by a bed of theirs, a guard by the tower (or at the plot's edge facing out)
static func _home_of(s: Dictionary) -> Vector2:
	var w := S()
	var idx: int = w.people.find(s)
	if String(s.role) == "militia":
		for p in w.pieces:
			if String(p.t) == "tower":
				return Vector2(float(p.x) + 2.6, float(p.z) + 2.6)
		var a: float = idx * 1.7
		return Vector2(CX + cos(a) * (PLOT_R - 4.0), CZ + sin(a) * (PLOT_R - 4.0))
	if String(s.role) == "trader":
		for p in w.pieces:
			if String(p.t) == "stall":
				return Vector2(float(p.x), float(p.z) - 1.8)
	var beds: Array = []
	for p in w.pieces:
		for b in int(CAT.get(String(p.t), {}).get("beds", 0)):
			beds.append(p)
	if beds.is_empty():
		return Vector2(CX + 3.0, CZ + 3.0)
	var bp: Dictionary = beds[idx % beds.size()]
	var f := footprint(String(bp.t), float(bp.x), float(bp.z), int(bp.r))
	return Vector2(float(bp.x), float(f[3]) + 1.4)

# a settler joins the region's people (spawned with their chunk, like anyone else in the valley)
static func _settle(s: Dictionary, now: bool) -> void:
	var id := String(s.id)
	var at := _home_of(s)
	var d := {"id": id, "name": String(s.n), "x": at.x, "z": at.y, "rot": 0.0, "wander": {"x": at.x, "z": at.y, "r": 3.0 if String(s.role) == "militia" else 7.0},
		"scale": 1.0, "look": s.look}
	var have := false
	for n in Game.region.npcs:
		if String(n.id) == id:
			have = true
	if not have:
		Game.region.npcs.append(d)
	if not (Game.STORY.get("npc_faction") is Dictionary):
		Game.STORY["npc_faction"] = {}
	Game.STORY.npc_faction[id] = "dustwell"
	if String(s.role) == "militia":
		if not (Game.STORY.get("guards") is Array):
			Game.STORY["guards"] = []
		if not (id in Game.STORY.guards):
			Game.STORY.guards.append(id)
	if now and Game.main and Game.main.has_method("relocate_npc"):
		Game.main.relocate_npc(id, at.x, at.y)

# (from main.gd, before the valley's people are put in their chunks) the Works' people join them
static func apply_people() -> void:
	if Game.area != "world":
		return
	for s in S().people:
		_settle(s, false)
	_talk_all()

func _refresh_people_talk() -> void:
	_talk_all()

static func _talk_all() -> void:
	var t := stats()
	var short: Array = []
	if int(t.food) < int(t.people):
		short.append("food")
	if int(t.water) < int(t.people):
		short.append("water")
	var town := "There's %d of us now, %d beds, food for %d and water for %d." % [int(t.people), int(t.beds), int(t.food), int(t.water)]
	if not short.is_empty():
		town += " We're short of %s, and it shows." % " and ".join(short)
	elif int(t.people) >= int(t.beds):
		town += " Every bed's taken. Folk ask after room."
	else:
		town += " Room for more, if they come."
	if int(t.defense) < int(t.people) / 2:
		town += " And if raiders come, there's not much between them and us."
	for s in S().people:
		var lines := {
			"militia": ["I keep watch. Quiet so far. Quiet's how I like it.", "Sheriff Voss lent me the pistol. Said bring it back clean."],
			"farmer": ["Pear's coming up thick. Beans are sulking.", "Dirt's better here than it looks. Just needs water."],
			"hand": ["I go out for scrap most days. What's worth having ends up in the crate.", "Found half a generator yesterday. The wrong half."],
			"trader": ["Takings go in the crate, every chit. I keep the ledger honest.", "Folk off the road stop for water and stay to haggle."],
		}
		var ls: Array = lines.get(String(s.role), ["Glad of a roof."])
		Game.DIALOGUE[String(s.id)] = {"name": String(s.n), "entry": "hub", "nodes": {
			"hub": {"say": String(ls[hash(String(s.id)) % ls.size()]), "opts": [{"t": "How's the Works doing?", "go": "town"}, {"t": "Take care."}]},
			"town": {"say": town, "opts": [{"t": "I'll see what I can do.", "go": "hub"}, {"t": "Take care."}]}}}

static func take_crate() -> String:
	var w := S()
	var got: Array = []
	for it in w.crate:
		if int(it[1]) > 0:
			Game.give(String(it[0]), int(it[1]))
			got.append("%d %s" % [int(it[1]), Game.iname(String(it[0]))])
	w.crate.clear()
	var ch := int(w.get("chits", 0))
	if ch > 0:
		Game.caps += ch
		got.append("%d chits" % ch)
	w["chits"] = 0
	return ", ".join(got)

# ================================================================ the ledger (drawn on the shared screens panel)
static var tab := "build"
static func render(sc) -> void:
	sc._clear()
	var top: HBoxContainer = sc._row()
	var t: Label = sc._label(top, "DUSTWELL WORKS", 24)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc._label(top, "%d chits" % Game.caps, 20, Screens.DIM)
	sc._button(top, "X", sc.close, 60)
	if not owned():
		sc._label(sc.body, "NOTICE. This ground west of Dustwell is open for claim by anyone the town will stand. Stake it, build on it, and folk looking for a place will come. By order of Sheriff Voss.", 19)
		var why := can_claim()
		sc._label(sc.body, "Dustwell see you as %s. The claim costs %d chits." % [Game.rep_title(Game.rep_of("dustwell")).to_lower(), CLAIM], 18, Screens.DIM)
		if why != "":
			sc._label(sc.body, why, 18, Screens.RED)
		var r: HBoxContainer = sc._row()
		sc._button(r, "STAKE THE CLAIM (%d chits)" % CLAIM, func(): claim(); render(sc), 0, why == "")
		return
	var have: Array = []
	for m in MATS:
		have.append("%s %d" % [String(MATS[m]), Game.count(m)])
	sc._label(sc.body, "You carry: " + ", ".join(have), 17, Screens.DIM)
	var tabs: HBoxContainer = sc._row()
	for k in [["build", "BUILD"], ["town", "TOWN"], ["pieces", "WHAT'S BUILT"]]:
		var b: Button = sc._button(tabs, k[1], func(): tab = k[0]; render(sc), 0, tab != k[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list: VBoxContainer = sc._scroll()
	match tab:
		"build":
			for key in ORDER:
				var c: Dictionary = CAT[key]
				var row: HBoxContainer = sc._row_in(list)
				var col := VBoxContainer.new()
				col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(col)
				sc._label(col, String(c.n), 21)
				var gives: Array = []
				for g in [["beds", "bed"], ["food", "food"], ["water", "water"], ["comfort", "comfort"], ["trade", "stall"], ["defense", "defence"]]:
					if int(c.get(g[0], 0)) > 0:
						gives.append("+%d %s" % [int(c[g[0]]), g[1]])
				sc._label(col, "%s  %s.  Costs %s." % [String(c.desc), " ".join(gives), mat_text(c)], 16, Screens.DIM).custom_minimum_size.x = 520
				var why := afford(key)
				sc._button(row, "BUILD" if why == "" else why.to_upper(), func(): inst.start_place(key), 170, why == "" and is_instance_valid(inst))
		"town":
			var st := stats()
			sc._label(list, "People %d of %d beds (at most %d).  Food %d.  Water %d.  Comfort %d.  Stalls %d.  Defence %d, guards %d." % [int(st.people), int(st.beds), MAX_PEOPLE,
				int(st.food), int(st.water), int(st.comfort), int(st.trade), int(st.defense), int(st.guards)], 18)
			var need: Array = []
			if int(st.people) >= mini(int(st.beds), MAX_PEOPLE):
				need.append("a bed")
			if int(st.food) <= int(st.people):
				need.append("food")
			if int(st.water) <= int(st.people):
				need.append("water")
			var need_t := " and ".join(need) if need.size() < 3 else "a bed, food and water"
			sc._label(list, ("Nobody new will come until there's %s for one more." % need_t) if not need.is_empty() else
				("Someone new should turn up today." if int(S().get("arrived", 0)) < Game.day else "Someone new should turn up tomorrow."), 17, Screens.DIM)
			sc._label(list, "THE CRATE", 20)
			var inside: Array = []
			for it in S().crate:
				inside.append("%d %s" % [int(it[1]), Game.iname(String(it[0]))])
			if int(S().get("chits", 0)) > 0:
				inside.append("%d chits" % int(S().chits))
			sc._label(list, ", ".join(inside) if not inside.is_empty() else "Empty. What the Works makes past its own needs goes in here, a day at a time.", 17, Screens.DIM)
			if not inside.is_empty():
				var r2: HBoxContainer = sc._row_in(list)
				sc._button(r2, "TAKE IT ALL", func():
					var g := take_crate()
					Game.msg("From the crate: " + g)
					Sfx.play("k_pickup", -6.0)
					render(sc), 200)
			sc._label(list, "WHO LIVES HERE", 20)
			if S().people.is_empty():
				sc._label(list, "Nobody yet. A bed, food and water for one, and someone will come.", 17, Screens.DIM)
			for s in S().people:
				sc._label(list, "%s, %s (since day %d)" % [String(s.n), String(ROLE_N.get(String(s.role), s.role)), int(s.day)], 18)
		"pieces":
			if S().pieces.is_empty():
				sc._label(list, "Nothing built yet.", 18, Screens.DIM)
			for p in S().pieces:
				var c2: Dictionary = CAT.get(String(p.t), {})
				var row2: HBoxContainer = sc._row_in(list)
				var l2: Label = sc._label(row2, "%s  (%.0f m from the board)" % [String(c2.get("n", p.t)), Vector2(float(p.x) - CX, float(p.z) - CZ).length()], 19)
				l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sc._button(row2, "TAKE DOWN (half back)", func(): remove(String(p.id)); render(sc), 230)

# ================================================================ the test (-- --b61test) and a town to look at (-- --worksdemo)
const DEMO := [["tent", 8.0, 6.0, 0], ["shack", -9.0, 5.0, 0], ["garden", 6.0, -6.0, 0], ["garden", 10.0, -6.0, 1], ["handpump", 0.0, -8.0, 0],
	["watertank", -4.0, -9.0, 0], ["campfire", 3.0, 6.0, 0], ["stall", -12.0, -4.0, 1], ["lamp", 5.0, 2.0, 0], ["tower", 14.0, 4.0, 0],
	["sandbags", 0.0, 16.0, 0], ["fence", -10.0, 15.0, 0], ["lights", -1.0, 10.0, 0], ["table", 13.0, -12.0, 0], ["washline", -15.0, -12.0, 0]]

static func demo() -> void:
	Game.caps += 5000
	for k in MATS:
		Game.give(k, 60)
	Game.flags["rep"] = 0
	claim()
	for pl in DEMO:
		place_at(String(pl[0]), CX + float(pl[1]), CZ + float(pl[2]), int(pl[3]))
	for i in 4:
		daily()
		Game.day += 1
	daily()

static func selftest(m) -> Array:
	var out: Array = []
	var w := S()
	Game.caps = 5000
	for k in MATS:
		Game.give(k, 60)
	Game.flags["rep"] = 0
	out.append("claim open: %s; claimed %s; owned %s; caps %d" % [can_claim() == "", str(claim()), str(owned()), Game.caps])
	out.append("board point label: %s" % str(m.objects.point_label({"id": "works:board"})))
	# off the plot, on the board, a fit
	out.append("tent off the plot: '%s'; on the board: '%s'; a fit: '%s'" % [fits("tent", CX + 40, CZ, 0), fits("tent", CX, CZ, 0), fits("tent", CX + 8, CZ + 6, 0)])
	var built: Array = []
	for pl in DEMO:
		var why := place_at(String(pl[0]), CX + float(pl[1]), CZ + float(pl[2]), int(pl[3]))
		built.append("%s %s" % [pl[0], "ok" if why == "" else why])
	out.append("built: " + "; ".join(built))
	out.append("overlap refused: '%s'" % fits("tent", CX + 8.5, CZ + 6.0, 0))
	var bodies := 0
	var shapes := 0
	for id in inst.nodes:
		var b = (inst.nodes[id] as Node3D).get_node_or_null("WorksBody")
		if b:
			bodies += 1
			shapes += b.get_child_count()
	out.append("pieces %d, nodes %d, bodies %d with %d shapes" % [w.pieces.size(), inst.nodes.size(), bodies, shapes])
	var per: Array = []
	for p in w.pieces:
		per.append("%s %d" % [String(p.t), (inst.nodes[String(p.id)] as Node3D).get_node("WorksBody").get_child_count()])
	out.append("shapes each: " + ", ".join(per))
	var st := stats()
	out.append("stats: " + str(st))
	return out

static func selftest_days(m, out: Array) -> void:
	var w := S()
	var t0 := daily()
	out.append("day %d: %s; people %d" % [Game.day, str(t0), w.people.size()])
	for i in 5:
		Game.day += 1
		daily()
	var roles: Array = w.people.map(func(s): return "%s (%s)" % [String(s.n), String(s.role)])
	out.append("after 5 more days (day %d): people %d: %s" % [Game.day, w.people.size(), ", ".join(roles)])
	var guards: Array = w.people.filter(func(s): return String(s.role) == "militia").map(func(s): return String(s.id))
	out.append("guards %s all in STORY.guards %s; npc_faction %s" % [str(guards), str(guards.all(func(g): return g in Game.STORY.get("guards", []))),
		str(w.people.all(func(s): return String(Game.STORY.npc_faction.get(String(s.id), "")) == "dustwell"))])
	out.append("in region.npcs %s; dialogue %s" % [str(w.people.all(func(s): return Game.region.npcs.any(func(n): return String(n.id) == String(s.id)))),
		str(w.people.all(func(s): return Game.DIALOGUE.has(String(s.id))))])
	out.append("crate %s, chits %d; rep dustwell %d; works_town %s" % [str(w.crate), int(w.chits), Game.rep_of("dustwell"), str(Game.flags.get("works_town", 0))])
	var c0 := Game.caps
	var g := take_crate()
	out.append("took: %s; caps +%d; crate now %d" % [g, Game.caps - c0, w.crate.size()])
	# a save's round trip through JSON
	var j = JSON.parse_string(JSON.stringify(Game.works))
	Game.works = j
	normalize()
	out.append("after JSON: pieces %d people %d last %d (int %s)" % [S().pieces.size(), S().people.size(), int(S().last), str(typeof(S().last) == TYPE_INT)])
	var n0: int = S().pieces.size()
	var c1 := Game.caps
	var id := String(S().pieces[0].id)
	out.append("take down %s: %s, pieces %d -> %d, caps +%d" % [id, str(remove(id)), n0, S().pieces.size(), Game.caps - c1])
