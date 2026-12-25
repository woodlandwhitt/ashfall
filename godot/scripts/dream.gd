# (build 52) Meridian, June 1923: the dream Halcyon's sleepers share, built from the oldest clear memory there was
# to build it from, the childhood of the woman whose brain is in the tank (see tools/story/story52.mjs). It's the city
# the Spire's ruins used to be: Union Station at the top of Founders Avenue, the clock tower in the plaza, the Meridian
# Exchange going up in steel on the next block, Market Street's shops, the wharf and a steamer at the bottom of the
# hill; trams, motorcars, people about their Saturday. Past two hundred metres it stops: fog, then white, then pieces
# of the city hanging in nothing. This node builds and runs it. It's an area of its own (data/dream, written by
# tools/dream/gen.py): no fast travel, no way out but the ones the story gives you, and late on, none at all.
class_name Dream
extends Node3D

const C := Vector3(4000.0, 0.0, 0.0)
const AVES := [3880.0, 3920.0, 3960.0, 4000.0, 4040.0, 4080.0, 4120.0]
const STREETS := [-120.0, -80.0, -40.0, 40.0, 80.0, 120.0]
const HALF := 6.0                 # a street's band either side of its middle: 8 m of road, 2 m of pavement each side
const TOWER_TOP := 30.2           # the clock tower's gallery
const EX_TOP := 27.0              # the Exchange's highest deck
const EX := Rect2(4046.0, -74.0, 28.0, 28.0)

var main
var tt := 0.0
var cars: Array = []              # [node, t, speed, path]
var tram: Node3D
var tram2: Node3D                 # (build 57) two trams: one each side of the plaza, so neither runs through it
var tram_t := 0.0
var shopfronts: Array = []        # (build 57) every signed shop: {n, x, w, zf, out}, for the keepers at their doors
var hands: Array = []             # clock hands [node, rate]
var steam: CPUParticles3D
const FOG := 0.0012               # (build 111) how thick the June haze is; quality.gd used to put the wasteland's, four times it, over it
const DOOR_H := 3.4               # (build 57) how high the station's platform doorways are
var heron_door: Node3D
var stuck := false
var wardens: Array = []
var warden_t := 0.0
var grain: ColorRect
var seam: MeshInstance3D
var addie_top: Node3D
var frags: Array = []
static var inst: Dream
static var sky_mat: ShaderMaterial    # (build 59) the clouds over the city, drifting
var sky_drift := 0.0
var sky_t := 0.0

# ---------------------------------------------------------------- the light: a June afternoon, warm, a little faded
static func environment(env: Environment, sun: DirectionalLight3D) -> void:
	var sky := Sky.new()
	# (build 59) Ian: "better sky". The same sky the valley has (scripts/sky.gdshader): a real blue overhead going
	# dusty at the horizon, a sun with its glare, and a deck of fair-weather cumulus with a veil of cirrus, drifting
	# slowly over the city. It was a flat blue-to-cream gradient. Drawn a little at a time (incremental), as out there.
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/sky.gdshader")
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-150.0), 0)
	sm.set_shader_parameter("sun_dir", Basis.from_euler(sun.rotation).z.normalized())
	sm.set_shader_parameter("moon_dir", Vector3(0.3, -0.9, 0.3).normalized())
	sm.set_shader_parameter("cover", 0.46)
	sm.set_shader_parameter("haze", 0.08)
	sm.set_shader_parameter("octaves", 4)
	sky_mat = sm
	sky.sky_material = sm
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.72, 0.79)
	env.fog_density = FOG              # (build 57: was 0.0055; build 107: was 0.0042: a clear June noon)
	env.fog_sky_affect = 0.12
	# (build 107: it kept the valley's 0.65, which laid the bright of the sky over anything past the end of the street)
	env.fog_aerial_perspective = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.94
	env.adjustment_contrast = 1.1
	env.adjustment_brightness = 0.98
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-150.0), 0)
	sun.light_color = Color(1.0, 0.9, 0.73)
	sun.light_energy = 1.75
	# (build 78, performance) the sun's shadows were a third of every frame here: 70 m of them, whatever the graphics
	# setting asked for. Now the setting's own reach, no further than 45 m (the streets are canyons; past that the
	# buildings' own shade covers it)
	sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, Quality.DREAM_SHADOW)

# the clocks stop: the sky goes the colour of a bruise and the street lamps come on in the middle of the afternoon
func dusk() -> void:
	var env: Environment = main.env
	if sky_mat:
		# the sun drops to a red evening and the cloud thickens
		sky_mat.set_shader_parameter("sun_dir", Basis.from_euler(Vector3(deg_to_rad(-14.0), deg_to_rad(-120.0), 0)).z.normalized())
		sky_mat.set_shader_parameter("cover", 0.6)
		sky_mat.set_shader_parameter("haze", 0.35)
	if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		var ps := env.sky.sky_material as ProceduralSkyMaterial
		ps.sky_top_color = Color(0.3, 0.14, 0.26)
		ps.sky_horizon_color = Color(0.9, 0.38, 0.24)
		ps.ground_horizon_color = Color(0.62, 0.26, 0.2)
		ps.ground_bottom_color = Color(0.28, 0.13, 0.12)
	env.fog_light_color = Color(0.5, 0.22, 0.18)
	env.fog_density = 0.009
	env.ambient_light_energy = 0.6
	for n in get_tree().get_nodes_in_group("dream_sunbeam"):
		(n as Node3D).visible = false
	main.sun.light_color = Color(1.0, 0.5, 0.35)
	main.sun.light_energy = 0.85
	main.sun.rotation = Vector3(deg_to_rad(-14.0), deg_to_rad(-120.0), 0)
	for l in get_tree().get_nodes_in_group("dream_lamp"):
		(l as Light3D).light_energy = 1.6
	_glass_light()

# what the glass and the water give back of the sky, by the hour it's stopped at
func _glass_light() -> void:
	var sm := DreamShip.sea_mat()
	sm.set_shader_parameter("sun_dir", (main.sun as DirectionalLight3D).global_transform.basis.z.normalized())
	if stuck:
		DreamFacade.light(0.55, 0.6, Color(0.24, 0.1, 0.2), Color(0.75, 0.3, 0.2))
		sm.set_shader_parameter("sky_hi", Vector3(0.12, 0.05, 0.1))
		sm.set_shader_parameter("sky_lo", Vector3(0.5, 0.2, 0.14))
		sm.set_shader_parameter("sun_col", Vector3(1.0, 0.35, 0.15))
		sm.set_shader_parameter("day", 0.7)
	else:
		DreamFacade.light(1.0, 0.0, Color(0.16, 0.3, 0.52), Color(0.72, 0.73, 0.7))
		sm.set_shader_parameter("sky_hi", Vector3(0.13, 0.27, 0.5))
		sm.set_shader_parameter("sky_lo", Vector3(0.72, 0.74, 0.73))
		sm.set_shader_parameter("sun_col", Vector3(1.0, 0.9, 0.74))
		sm.set_shader_parameter("day", 1.0)

func setup(m) -> void:
	main = m
	inst = self
	var t0 := Time.get_ticks_msec()
	# (build 97) --loadprof: how long each part of the city takes to put up
	var lp := OS.get_cmdline_user_args().has("--loadprof") or OS.get_cmdline_user_args().has("--loadreal")
	var tl := Time.get_ticks_usec()
	for step: Callable in [_ground, _blocks, _station, _plaza, _exchange, _market, _docks, _street_things, _vehicles, _overhead, _edge, _points, _grain]:
		step.call()
		if lp:
			print("LOAD   1923 %-16s %6.1f ms" % [step.get_method(), (Time.get_ticks_usec() - tl) / 1000.0])
			tl = Time.get_ticks_usec()
	# (build 57) the people, the trees, the traffic, the train, what's in the drawers
	var life := DreamLife.new()
	add_child(life)
	life.setup(self)
	if lp:
		print("LOAD   1923 %-16s %6.1f ms" % ["life", (Time.get_ticks_usec() - tl) / 1000.0])
		tl = Time.get_ticks_usec()
	_flora_commit()
	if lp:
		print("LOAD   1923 %-16s %6.1f ms" % ["flora", (Time.get_ticks_usec() - tl) / 1000.0])
	# (build 64) the thoughts that aren't the city's
	var thoughts := DreamThoughts.new()
	add_child(thoughts)
	thoughts.setup(self)
	_glass_light()
	print("DREAM setup ", Time.get_ticks_msec() - t0, " ms, cutting blocks ", Frontier.split_us / 1000, " ms")
	if Game.flags.get("dream_stuck", false) and not Game.flags.get("dream_escaped", false):
		set_stuck.call_deferred()

# (build 64) the flowers (DreamFlora): their own kits, one for each 120 m square of the city (a draw each), committed
# with the rest and drawn only near (55 m): petals are small
# (build 77, performance) 120 m squares were too big to leave out: two of them held 170,000 triangles of petals between
# them, and a square is drawn whole once its middle is near, so nearly all of it was drawn from the plaza wherever you
# looked. 30 m squares now, each drawn only when it's near and in front of you.
const FLORA_CELL := 30.0
var flora := {}
func flora_kit(p: Vector3) -> Frontier.Kit:
	var key := Vector2i(floori(p.x / FLORA_CELL), floori(p.z / FLORA_CELL))
	if not flora.has(key):
		flora[key] = kit()
	return flora[key]

# (build 107) and what's on the shops' shelves, the railings and the like: too small to see from across a street
const GOODS_CELL := 20.0
var goods := {}
func goods_kit(p: Vector3) -> Frontier.Kit:
	var key := Vector2i(floori(p.x / GOODS_CELL), floori(p.z / GOODS_CELL))
	if not goods.has(key):
		goods[key] = kit()
		goods[key].cell = 0.0
	return goods[key]

func _flora_commit() -> void:
	for key: Vector2i in goods:
		var n := _commit(goods[key], "Goods_%d_%d" % [key.x, key.y])
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 27.0
			(g as GeometryInstance3D).visibility_range_end_margin = 2.0
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	goods.clear()
	for key: Vector2i in flora:
		var n := _commit(flora[key], "Flowers_%d_%d" % [key.x, key.y])
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 50.0
			(g as GeometryInstance3D).visibility_range_end_margin = 5.0
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flora.clear()

# (build 107) the same things the valley's made of, but looked after: gloss on the paint, the stone dressed, wood varnished
const KEPT := {"stone": "limestone", "cream": "creamstone", "green_paint": "enam_green", "black": "enam_black", "paint_white": "enam_white", "navy": "enam_navy", "maroon": "enam_red", "plank_dk": "mahogany", "glass_clear": "shopglass"}
static func kit() -> Frontier.Kit:
	var k := Frontier.Kit.new()
	k.wear = 0.12
	k.remap = KEPT
	# (build 78) the city's big pieces cut into 48 m squares (Frontier.split_cells)
	k.cell = 48.0
	return k

func _commit(k: Frontier.Kit, nm: String) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	add_child(n)
	k.commit(n)
	return n

static func label(parent: Node3D, text: String, at: Vector3, size := 64, col := Color(0.95, 0.85, 0.55), yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0.08, 0.06, 0.04)
	l.position = at
	l.rotation.y = yaw
	l.double_sided = false
	# signs are read close to: not drawn from across the city
	l.visibility_range_end = 55.0 if size < 100 else 300.0
	parent.add_child(l)
	return l

# ---------------------------------------------------------------- the ground: asphalt, kerbs and pavements, the plaza
func _ground() -> void:
	var k := kit()
	k.box("setts", Vector3(4000, -0.15, -20), Vector3(260, 0.3, 340), 0)
	# every block stands on its pavement, a kerb's height up
	for bx: Vector2 in _block_cols():
		for bz: Vector2 in _block_rows():
			k.box("flags", Vector3((bx.x + bx.y) * 0.5, 0.07, (bz.x + bz.y) * 0.5), Vector3(bx.y - bx.x + 4.0, 0.15, bz.y - bz.x + 4.0), 0)
	# tram rails down Founders Avenue, and the lane lines (build 57: a line each side of the plaza, not through it)
	for sx in [-0.72, 0.72]:
		for zc in [-83.0, 83.0]:
			k.box("steel", Vector3(4000 + sx, 0.02, zc), Vector3(0.08, 0.04, 78), 0)
	_commit(k, "Ground")

static func _block_cols() -> Array:
	var out := []
	for i in AVES.size() - 1:
		out.append(Vector2(AVES[i] + HALF, AVES[i + 1] - HALF))
	return out

static func _block_rows() -> Array:
	return [Vector2(-114, -86), Vector2(-74, -46), Vector2(-34, 34), Vector2(46, 74), Vector2(86, 114)]

# ---------------------------------------------------------------- the ordinary blocks: shops and walk-ups and offices
func _blocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	var sectors := {}
	var fronts := {}
	for bx: Vector2 in _block_cols():
		for bz: Vector2 in _block_rows():
			var cx: float = (bx.x + bx.y) * 0.5
			var cz: float = (bz.x + bz.y) * 0.5
			# the plaza, the Exchange's lot and Market Street's shops are built on their own
			if absf(cx - 4000.0) < 40.0 and absf(cz) < 40.0:
				continue
			if EX.has_point(Vector2(cx, cz)):
				continue
			var key := "%d_%d" % [int(cx / 80.0), int(cz / 80.0)]
			if not sectors.has(key):
				sectors[key] = kit()
				fronts[key] = DreamFacade.new()
			var k: Frontier.Kit = sectors[key]
			fac = fronts[key]
			for half in [-1, 1]:
				# Market Street's north side of these three blocks is the shops
				if half == -1 and absf(cz - 60.0) < 1.0 and cx > 3930.0 and cx < 4035.0:
					continue
				if half == 1 and absf(cz - 60.0) < 1.0 and cx > 3960.0 and cx < 4000.0:
					continue
				var depth := minf(14.0, (bz.y - bz.x) * 0.5)
				var zf: float = bz.x if half == -1 else bz.y
				var x := bx.x
				while x < bx.y - 3.0:
					var w := minf(rng.randf_range(7.0, 13.0), bx.y - x)
					if bx.y - (x + w) < 5.0:
						w = bx.y - x
					_building(k, rng, x, x + w, zf, depth, half, x == bx.x, x + w >= bx.y - 0.01)
					x += w
	# (build 107) the four deep blocks had nothing in their middles but paving and everybody's bare back walls: row houses
	# along the avenues now, brownstone and brick, each with its stoop
	var hr := RandomNumberGenerator.new()
	hr.seed = 1919
	for bx: Vector2 in _block_cols():
		var cx := (bx.x + bx.y) * 0.5
		if absf(cx - 4000.0) < 40.0:
			continue
		var key := "row_%d" % int(cx)
		sectors[key] = kit()
		fronts[key] = DreamFacade.new()
		DreamFit.row(self, sectors[key], fronts[key], Vector3(bx.x + 1.3, 0.15, -20.0), Vector3.LEFT, 40.0, 10.5, hr)
		DreamFit.row(self, sectors[key], fronts[key], Vector3(bx.y - 1.3, 0.15, 20.0), Vector3.RIGHT, 40.0, 10.5, hr)
	var i := 0
	var tc := Time.get_ticks_usec()
	for key in sectors:
		(fronts[key] as DreamFacade).commit(_commit(sectors[key], "Block_%d" % i), "Fronts")
		i += 1
	if OS.get_cmdline_user_args().has("--loadprof"):
		print("LOAD   1923 blocks: %d sectors committed in %.1f ms" % [i, (Time.get_ticks_usec() - tc) / 1000.0])

var fac: DreamFacade               # (build 107) the windows, doors and stonework of the block being built
const AW_COLS := {"canvas_red": Color(0.36, 0.045, 0.035), "canvas_green": Color(0.04, 0.13, 0.06), "canvas": Color(0.3, 0.17, 0.07)}
const SHOP_PAINT := [[DreamFacade.GREEN, "enam_green"], [DreamFacade.OXBLOOD, "enam_red"], [DreamFacade.NAVY, "enam_navy"], [DreamFacade.BLACK, "enam_black"], [DreamFacade.VARNISH, "enam_brown"]]
const GHOSTS := [["HALCYON FLOUR\nrises every time", "cream", Color(0.3, 0.07, 0.05), 16], ["PELL'S TOYS\nMarket Street", "navy", Color(0.85, 0.76, 0.5), 13], ["CORVO'S COFFEE\nWAKE UP, MERIDIAN", "red", Color(0.88, 0.8, 0.62), 17],
	["STERLING OIL\nthe light that stays", "green", Color(0.88, 0.8, 0.62), 20], ["DR. LUX'S TONIC\nsleep without dreams", "black", Color(0.8, 0.68, 0.36), 21], ["S.S. CONSTANCE\nNOON SAILINGS", "cream", Color(0.08, 0.13, 0.26), 14]]
const FACADES := ["brick", "brick_tan", "brick_dark", "ashlar", "stucco", "brick_tan", "brick"]
const SHOPS := ["BAKERY", "DRY GOODS", "TAILOR", "HARDWARE", "DRUGS & SODA", "CIGARS", "MILLINERY", "SHOES REPAIRED", "GROCER", "LUNCH ROOM",
	"INSURANCE", "TELEGRAPH", "BOOKS", "HABERDASHER", "PHOTOGRAPHS", "FLORIST", "BANK", "BUTCHER", "STATIONER", "WATCHES & CLOCKS"]
const AWNINGS := ["canvas_red", "canvas_green", "canvas", "canvas_red"]

# a building on a lot: front wall on the street side (half -1: the north edge of the block, facing north), windows in
# rows, a cornice, a shopfront with its awning and its sign on the ground floor; solid inside
func _building(k: Frontier.Kit, rng: RandomNumberGenerator, x0: float, x1: float, zf: float, depth: float, half: int, end0 := false, end1 := false) -> void:
	var w := x1 - x0
	var floors := rng.randi_range(2, 5)
	var h := floors * 4.0 + 0.6
	var cx := (x0 + x1) * 0.5
	var zc := zf - half * depth * 0.5
	var mat: String = FACADES[rng.randi() % FACADES.size()]
	if mat == "ashlar":
		mat = ["ashlar", "ashlar_brown", "ashlar_grey"][absi(int(cx * 3.0 + zf)) % 3]
	elif mat == "stucco":
		mat = ["stucco", "stucco_rose", "stucco_grey", "stucco"][absi(int(cx * 5.0 + zf)) % 4]
	var out := float(half)     # the street side: -z for a block's north edge (half -1), +z for its south edge
	var fz := zf + out * 0.06
	door_spots.append(Vector2(cx + w * 0.3, zf))
	# (build 59) the rest of what this building is, drawn in the same order as before so the city doesn't move
	var aw: String = AWNINGS[rng.randi() % AWNINGS.size()]
	var signed := rng.randf() < 0.85
	var sname: String = SHOPS[rng.randi() % SHOPS.size()] if signed else ""
	# (build 59) Ian: "make the shops actually able to go into". A signed shop is a room now: its front a window and a
	# door that swings open as you come to it, a counter, shelves, what it sells; the floors above it solid as before.
	var room := signed and w >= 6.0 and depth >= 7.0
	var ctr := Vector2.ZERO        # the middle of the shop's counter, where its keeper stands behind it
	if room:
		k.box(mat, Vector3(cx, (4.15 + h + 0.15) * 0.5, zc), Vector3(w - 0.1, h - 4.0, depth), 2)
		var din := minf(depth - 0.6, 8.0)
		var zb := zf - out * din
		if depth - din > 0.3:
			k.box(mat, Vector3(cx, 2.15, (zb + zf - out * depth) * 0.5), Vector3(w - 0.1, 4.0, depth - din), 2)
		for sx: float in [x0 + 0.2, x1 - 0.2]:
			k.box(mat, Vector3(sx, 2.15, (zf + zb) * 0.5), Vector3(0.3, 4.0, din), 2)
		ctr = _shop_room(k, sname, x0, x1, zf, zb, out, mat, SHOP_PAINT[int(fposmod(sin(cx * 39.3468 + zf * 11.135) * 24634.6345, 1.0) * 97.0) % SHOP_PAINT.size()][1])
	else:
		k.box(mat, Vector3(cx, h * 0.5 + 0.15, zc), Vector3(w - 0.1, h, depth), 2)
	# (build 62) "more detail all around": on the roofs, a wooden water tank on its iron legs or a pair of chimneys; on
	# the front, an iron fire escape down a tall building's end bay and flower boxes under some first-floor windows. Picked
	# by a hash of where the building stands, not from rng, so the city around them stays as it was.
	var hv := fposmod(sin(cx * 12.9898 + zf * 78.233) * 43758.5453, 1.0)
	var hv2 := fposmod(sin(cx * 39.3468 + zf * 11.135) * 24634.6345, 1.0)
	var roof := h + 0.15
	if floors >= 3 and hv < 0.3:
		var tp := Vector3(x0 + w * (0.3 + hv), roof, zc - out * depth * 0.15)
		for lx: float in [-0.9, 0.9]:
			for lz: float in [-0.9, 0.9]:
				k.box("black", tp + Vector3(lx, 1.1, lz), Vector3(0.12, 2.2, 0.12), 0)
		k.box("black", tp + Vector3(0, 2.24, 0), Vector3(2.2, 0.1, 2.2), 0)
		k.cyl("plank_dk", tp + Vector3(0, 2.29, 0), 1.25, 1.25, 2.4, 12, 0)
		for hy: float in [2.7, 3.5, 4.3]:
			k.cyl("black", tp + Vector3(0, hy, 0), 1.27, 1.27, 0.06, 12, 0)
		k.cyl("plank_dk", tp + Vector3(0, 4.69, 0), 1.35, 0.08, 0.9, 12, 0)
	elif hv < 0.65:
		for ch: float in [0.18, 0.82]:
			var cp := Vector3(x0 + w * ch, roof, zc - out * depth * 0.35)
			k.box(mat, cp + Vector3(0, 0.9, 0), Vector3(0.75, 1.8, 0.6), 0)
			k.box("stone", cp + Vector3(0, 1.85, 0), Vector3(0.9, 0.12, 0.75), 0)
			k.cyl("black", cp + Vector3(0.15, 1.9, 0), 0.1, 0.1, 0.35, 6, 0)
	if floors >= 3 and w >= 8.0 and hv2 < 0.28:
		var ex := x1 - 1.55
		var ez := zf + out * 0.62
		for f in range(1, floors):
			var py := f * 4.0 + 0.85
			k.box("black", Vector3(ex, py, ez), Vector3(2.6, 0.06, 1.1), 0)
			k.box("black", Vector3(ex, py + 0.95, ez + out * 0.54), Vector3(2.6, 0.05, 0.05), 0)
			k.box("black", Vector3(ex, py + 0.5, ez + out * 0.54), Vector3(2.6, 0.03, 0.03), 0)
			for bx2: float in [-1.28, -0.64, 0.0, 0.64, 1.28]:
				k.box("black", Vector3(ex + bx2, py + 0.48, ez + out * 0.54), Vector3(0.03, 0.95, 0.03), 0)
			for sx3: float in [-1.28, 1.28]:
				k.box("black", Vector3(ex + sx3, py + 0.95, ez), Vector3(0.05, 0.05, 1.1), 0)
			# (build 66) two knee braces under each landing, from a plate on the wall up to the landing's outer edge (there
			# was one, set the wrong way round, its top end in the wall and its foot hanging in the air)
			for bxs: float in [-1.0, 1.0]:
				var w0 := Vector3(ex + bxs, py - 0.95, zf + out * 0.03)
				var w1 := Vector3(ex + bxs, py - 0.04, zf + out * 1.08)
				var dv := w1 - w0
				var bb := Basis(Vector3.RIGHT, -atan2(dv.y, dv.z))
				k.box("black", (w0 + w1) * 0.5, Vector3(0.06, 0.06, dv.length()), 0, bb)
				k.box("black", w0 + Vector3(0, 0.05, 0), Vector3(0.16, 0.22, 0.03), 0)
			if f < floors - 1:
				# the stair up to the next landing
				var ang := atan2(4.0, 2.0)
				k.box("black", Vector3(ex + 0.1, py + 2.0, ez - out * 0.25), Vector3(4.45, 0.05, 0.5), 0, Basis(Vector3.BACK, ang))
				for side2: float in [-0.25, 0.25]:
					k.box("black", Vector3(ex + 0.1, py + 2.4, ez - out * 0.25 + side2), Vector3(4.45, 0.04, 0.04), 0, Basis(Vector3.BACK, ang))
		# the drop ladder, hung from the first landing's front rail in its two hooks with its foot a man's reach off the
		# pavement (build 66: it was a flat plate floating half a metre under the landing, Ian: "fire escape fix")
		var lx := ex + 0.9
		var lz := ez + out * 0.5
		var ltop := 4.0 + 0.85
		for rx: float in [-0.22, 0.22]:
			k.box("black", Vector3(lx + rx, ltop - 1.1, lz), Vector3(0.04, 2.2, 0.04), 0)
			k.box("black", Vector3(lx + rx, ltop + 0.12, lz - out * 0.02), Vector3(0.05, 0.26, 0.05), 0)
		for ri in 8:
			k.box("black", Vector3(lx, ltop - 2.1 + ri * 0.28, lz), Vector3(0.44, 0.025, 0.025), 0)
	if floors >= 2 and hv2 > 0.55:
		var nw2 := maxi(1, int(w / 2.6))
		for i2 in nw2:
			if (i2 + int(hv2 * 10.0)) % 2 == 1:
				continue
			var bx3 := x0 + (i2 + 0.5) * w / nw2
			var by := 4.0 + 1.9 - 1.05
			k.box("green_paint", Vector3(bx3, by + 0.2, fz + out * 0.24), Vector3(1.15, 0.24, 0.3), 0)
			k.box("soil", Vector3(bx3, by + 0.33, fz + out * 0.24), Vector3(1.05, 0.02, 0.24), 0)
			# (build 64) geraniums and trailing leaves in it, not coloured blocks
			var fk := flora_kit(Vector3(bx3, 0, fz))
			var fr := RandomNumberGenerator.new()
			fr.seed = int(bx3 * 31.0 + fz * 17.0)
			var wcol: Color = DreamFlora.REDS[[1, 3, 2, 0][(i2 + int(hv * 10.0)) % 4]]
			for fl in 5:
				var root := Vector3(bx3 - 0.42 + fl * 0.21, by + 0.34, fz + out * (0.2 + 0.05 * (fl % 2)))
				DreamFlora.clump(fk, root, 0.14, fr, 4)
				DreamFlora.plant(fk, root, DreamFlora.GERANIUM, wcol, fr.randf_range(0.16, 0.24), fr, 1)
			# leaves trailing over the front edge
			for tl in 3:
				DreamFlora.leaf(fk, Vector3(bx3 - 0.35 + tl * 0.35, by + 0.34, fz + out * 0.32), Vector3(0, -0.6, 0) + Vector3(0, 0, out), 0.3, 0.06, 0.9, DreamFlora.LEAF, 0.0)
	# by some shop doors, against the wall: crates of produce, barrels or a stack of milk churns
	if signed and hv2 > 0.2 and hv2 < 0.5:
		var bx4 := x0 + 0.75
		var bz := zf + out * 0.45
		var kind := int(hv * 30.0) % 3
		if kind == 0:
			for j in 3:
				var c := Vector3(bx4 + j * 0.55, 0.15, bz)
				k.box("plank", c + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.4), 0)
				k.box(["canvas_red", "moss", "cream"][j], c + Vector3(0, 0.42, 0), Vector3(0.44, 0.06, 0.34), 0)
			k.box("plank", Vector3(bx4 + 0.28, 0.75, bz), Vector3(0.5, 0.4, 0.4), 0)
		elif kind == 1:
			for j in 2:
				var c2 := Vector3(bx4 + j * 0.65, 0.15, bz)
				k.cyl("plank_dk", c2, 0.26, 0.29, 0.45, 10, 0)
				k.cyl("plank_dk", c2 + Vector3(0, 0.45, 0), 0.29, 0.26, 0.45, 10, 0)
				k.cyl("black", c2 + Vector3(0, 0.2, 0), 0.285, 0.285, 0.05, 10, 0)
				k.cyl("black", c2 + Vector3(0, 0.7, 0), 0.285, 0.285, 0.05, 10, 0)
		else:
			for j in 3:
				var c3 := Vector3(bx4 + j * 0.42, 0.15, bz)
				k.cyl("metal_dk", c3, 0.17, 0.17, 0.55, 10, 0)
				k.cyl("metal_dk", c3 + Vector3(0, 0.55, 0), 0.17, 0.08, 0.15, 10, 0)
				k.cyl("metal_dk", c3 + Vector3(0, 0.7, 0), 0.09, 0.09, 0.08, 10, 0)
	# (build 107) its front, floor by floor, and at a corner its side too (dream_facade.gd)
	var st := DreamFacade.style_for(mat, hv)
	var n := Vector3(0, 0, out)
	var left := x0 if out > 0.0 else x1
	fac.face(k, Vector3(left, 0.15, zf), n, w, floors, h, st)
	if end0:
		fac.face(k, Vector3(x0 + 0.05, 0.15, zf - out * depth if out > 0.0 else zf), Vector3.LEFT, depth, floors, h, st, {"side": true, "from": 0})
	if end1:
		fac.face(k, Vector3(x1 - 0.05, 0.15, zf if out > 0.0 else zf - out * depth), Vector3.RIGHT, depth, floors, h, st, {"side": true, "from": 0})
	# (build 107) an advertisement painted on a side wall, high up, sun-faded
	if (end0 or end1) and hv2 > 0.42 and floors >= 3:
		var sx := x0 - 0.0 if end0 else x1
		var ad: Array = GHOSTS[int(hv * 89.0) % GHOSTS.size()]
		var sd := -1.0 if end0 else 1.0
		k.box("enam_%s" % ad[1], Vector3(sx + sd * 0.0, floors * 4.0 - 1.9, zc), Vector3(0.12, 3.5, depth - 2.4), 0)
		var gl := label(self, ad[0], Vector3(sx + sd * 0.08, floors * 4.0 - 1.9, zc), 200, ad[2], sd * PI * 0.5)
		gl.outline_size = 0
		gl.pixel_size = minf(0.0062, (depth - 3.2) / (float(ad[3]) * 118.0))
		gl.visibility_range_end = 170.0
	# the shopfront: a wide window, a door, an awning, a sign
	var sp: Array = SHOP_PAINT[int(hv2 * 97.0) % SHOP_PAINT.size()]
	if room:
		fac.fascia(k, Vector3(left, 0.0, zf + out * 0.14), n, w, sp[1])
	else:
		fac.shopfront(k, Vector3(left, 0.0, zf), n, w, w * (0.8 if out > 0.0 else 0.2), st, sp[0], sp[1])
	fac.awning(k, Vector3(cx, 3.3, zf + out * (0.3 if room else 0.2)), n, w - 0.9, 0.62, 1.55, AW_COLS[aw], hv2 < 0.8)
	if signed:
		var sg := label(self, sname, Vector3(cx, 3.62, zf + out * (0.32 if room else 0.18)), 72, Color(0.93, 0.76, 0.4), 0.0 if out > 0.0 else PI)
		sg.pixel_size = minf(0.0052, (w - 1.4) / maxf(1.0, sname.length() * 46.0))
		shopfronts.append({"n": sname, "x": cx, "w": w, "zf": zf, "out": out, "room": room, "ctr": ctr})

# (build 59) a shop you can walk into. The front: a stall riser and a big window to the left of the door, a narrow
# one to the right, the door itself (a ShopDoor, below) with a transom light over it, wall up to the floor above. Inside:
# a plank floor, a counter across with the till on it, shelves up the back and side walls stocked with what the shop
# sells, a rug, a hanging lamp, and whatever else that trade needs: hat stands, a soda fountain and its stools, a
# butcher's block, lunch tables, a teller's grille. All merged into the block's mesh, a few dozen boxes a shop.
var shop_doors: Array = []
var door_spots: Array = []
var hydrants: Array = []         # (build 66) where each hydrant stands (x, z)        # (build 66) every street door (x, front z), to keep hydrants and the like out of them
func _shop_room(k: Frontier.Kit, sname: String, x0: float, x1: float, zf: float, zb: float, out: float, mat: String, wood := "enam_green") -> Vector2:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var fz := zf + out * 0.06
	var din := absf(zf - zb)
	var into := -out                 # from the front toward the back
	var dx := cx + w * 0.3           # the door's middle, where the old painted door was
	var dw := 1.2
	var dl := dx - dw * 0.5
	var dr := dx + dw * 0.5
	# the front wall: pier at each end, riser and big window left of the door, narrow window right, wall over it all
	k.box(mat, Vector3(x0 + 0.3, 1.6, fz), Vector3(0.5, 2.9, 0.25), 2)
	k.box(mat, Vector3(x1 - 0.3, 1.6, fz), Vector3(0.5, 2.9, 0.25), 2)
	k.box(mat, Vector3(cx, 3.6, fz), Vector3(w - 0.1, 1.1, 0.25), 2)
	k.box(wood, Vector3((x0 + 0.55 + dl - 0.1) * 0.5, 0.5, fz), Vector3(dl - 0.1 - x0 - 0.55, 0.7, 0.25), 2)
	k.box("glass_clear", Vector3((x0 + 0.55 + dl - 0.1) * 0.5, 1.95, fz), Vector3(dl - 0.1 - x0 - 0.55, 2.2, 0.04), 2)
	k.box(wood, Vector3(dl - 0.05, 1.6, fz), Vector3(0.1, 2.9, 0.25), 2)
	k.box(wood, Vector3(dr + 0.05, 1.6, fz), Vector3(0.1, 2.9, 0.25), 2)
	if x1 - 0.55 - (dr + 0.1) > 0.3:
		k.box(wood, Vector3((dr + 0.1 + x1 - 0.55) * 0.5, 0.5, fz), Vector3(x1 - 0.55 - dr - 0.1, 0.7, 0.25), 2)
		k.box("glass_clear", Vector3((dr + 0.1 + x1 - 0.55) * 0.5, 1.95, fz), Vector3(x1 - 0.55 - dr - 0.1, 2.2, 0.04), 2)
	k.box(wood, Vector3(dx, 2.62, fz), Vector3(dw + 0.2, 0.12, 0.25), 2)
	k.box("glass_clear", Vector3(dx, 2.86, fz), Vector3(dw, 0.36, 0.04), 2)
	k.box(wood, Vector3(cx, 3.08, fz + out * 0.08), Vector3(w - 0.3, 0.14, 0.1), 0)
	k.box("limestone", Vector3(dx, 0.17, fz + out * 0.2), Vector3(dw + 0.3, 0.06, 0.5), 0)
	# the floor, a rug, the ceiling's lamp, a skirting
	k.box("floor_wood", Vector3(cx, 0.16, (zf + zb) * 0.5), Vector3(w - 0.6, 0.04, din), 0)
	k.box(["maroon", "navy", "green_paint"][absi(hash(sname)) % 3], Vector3(cx, 0.185, zf + into * din * 0.35), Vector3(minf(3.0, w - 2.0), 0.01, 1.8), 0)
	k.box("plank_dk", Vector3(cx, 0.3, zb - into * 0.17), Vector3(w - 0.6, 0.25, 0.04), 0)
	k.cyl("metal_dk", Vector3(cx, 3.6, zf + into * din * 0.45), 0.01, 0.01, 0.55, 4, 0)
	k.cyl("warm", Vector3(cx, 3.42, zf + into * din * 0.45), 0.08, 0.28, 0.22, 10, 0)
	# (build 107) its walls papered and panelled, or tiled where there's food, under a pressed-tin ceiling; the front's
	# glass in slim bronze bars
	var lin: String = "room_tile" if sname in ["BUTCHER", "BAKERY", "LUNCH ROOM", "DRUGS & SODA", "GROCER"] else ["room_red", "room_green", "room_gold", "room_blue"][absi(hash(sname)) % 4]
	for sx: float in [x0 + 0.36, x1 - 0.36]:
		k.box(lin, Vector3(sx, 2.15, (zf - out * 0.1 + zb) * 0.5), Vector3(0.03, 3.94, din - 0.16), 0)
	k.box(lin, Vector3(cx, 2.15, zb + out * 0.03), Vector3(w - 0.7, 3.94, 0.03), 0)
	k.box(lin, Vector3(cx, 3.6, fz - out * 0.14), Vector3(w - 0.7, 1.0, 0.03), 0)
	k.box("tin_ceiling", Vector3(cx, 4.1, (zf + zb) * 0.5), Vector3(w - 0.7, 0.03, din - 0.2), 0)
	var gx := x0 + 0.55
	var gn := maxi(1, int((dl - 0.1 - gx) / 1.7))
	for gi in range(1, gn):
		k.box(wood, Vector3(gx + gi * (dl - 0.1 - gx) / gn, 1.95, fz), Vector3(0.045, 2.2, 0.07), 0)
	k.box(wood, Vector3((gx + dl - 0.1) * 0.5, 2.62, fz), Vector3(dl - 0.1 - gx, 0.05, 0.07), 0)
	k.box(wood, Vector3((gx + dl - 0.1) * 0.5, 0.88, fz + out * 0.05), Vector3(dl - 0.1 - gx, 0.06, 0.32), 0)
	# the counter across the room, with its till; behind it shelves up the back wall
	var cz := zf + into * din * 0.62
	var cw := minf(w - 2.6, 5.0)
	var ccx := cx - (w - 0.6 - cw) * 0.25
	k.box("mahogany", Vector3(ccx, 0.65, cz), Vector3(cw, 1.0, 0.7), 2)
	k.box("oak", Vector3(ccx, 1.17, cz), Vector3(cw + 0.1, 0.05, 0.8), 0)
	k.box("brass", Vector3(ccx + cw * 0.35, 1.38, cz), Vector3(0.4, 0.36, 0.35), 0)
	k.box("metal_dk", Vector3(ccx + cw * 0.35, 1.6, cz + out * 0.05), Vector3(0.36, 0.1, 0.2), 0)
	var wallz := zb - into * 0.35
	k.box("mahogany", Vector3(cx, 1.6, wallz), Vector3(w - 1.0, 2.9, 0.4), 2)
	var r := RandomNumberGenerator.new()
	r.seed = hash(sname) + int(cx)
	var pal: Array = _goods_pal(sname)
	for sy: float in [0.75, 1.35, 1.95, 2.55]:
		k.box("oak", Vector3(cx, sy, wallz - into * 0.21), Vector3(w - 1.0, 0.04, 0.42), 0)
		DreamFit.shelf(goods_kit(Vector3(cx, 0, wallz)), sname, pal, Vector3(cx, sy + 0.02, wallz - into * 0.24), w - 1.3, Vector3(0, 0, out), r)
	# side shelves along one wall, a little stock on them
	var sideX := x0 + 0.55
	for sy: float in [0.9, 1.6, 2.3]:
		k.box("plank_dk", Vector3(sideX, sy, zf + into * din * 0.4), Vector3(0.45, 0.04, din * 0.5), 0)
		DreamFit.shelf(goods_kit(Vector3(cx, 0, wallz)), sname, pal, Vector3(sideX, sy + 0.02, zf + into * din * 0.4), din * 0.5, Vector3(1, 0, 0), r)
	# what the trade itself needs
	var mid := Vector3(cx + w * 0.12, 0.18, zf + into * din * 0.3)
	if sname in ["MILLINERY", "HABERDASHER", "TAILOR"]:
		# hat stands and a dummy in the window, bolts of cloth
		for hi in 3:
			var hp := Vector3(x0 + 1.4 + hi * 0.9, 0.18, zf + into * 0.8)
			k.cyl("plank_dk", hp, 0.03, 0.03, 1.4, 6, 0)
			k.cyl(pal[hi % pal.size()], hp + Vector3(0, 1.4, 0), 0.22, 0.2, 0.06, 10, 0)
			k.cyl(pal[(hi + 1) % pal.size()], hp + Vector3(0, 1.46, 0), 0.12, 0.11, 0.14, 10, 0)
		# a dress form on its stand: skirt, waist, shoulders, a knob for a neck
		k.cyl("plank_dk", mid, 0.18, 0.04, 0.3, 6, 0)
		k.cyl(pal[0], mid + Vector3(0, 0.3, 0), 0.3, 0.15, 0.55, 10, 0)
		k.cyl(pal[0], mid + Vector3(0, 0.85, 0), 0.15, 0.2, 0.4, 10, 0)
		k.cyl("cream", mid + Vector3(0, 1.25, 0), 0.05, 0.05, 0.12, 6, 0)
		for bi in 4:
			k.cyl(pal[bi % pal.size()], Vector3(ccx - cw * 0.4 + bi * 0.3, 1.2, cz), 0.12, 0.12, 0.6, 8, 0, Basis(Vector3.RIGHT, PI * 0.5))
	elif sname == "DRUGS & SODA":
		# the soda fountain: a marble bar with stools before it and the taps behind
		for si in 4:
			var sp := Vector3(ccx - cw * 0.4 + si * cw * 0.27, 0.18, cz + out * 0.75)
			k.cyl("metal_dk", sp, 0.04, 0.04, 0.7, 6, 0)
			k.cyl("maroon", sp + Vector3(0, 0.7, 0), 0.2, 0.2, 0.1, 10, 0)
		k.box("paint_white", Vector3(ccx, 1.21, cz), Vector3(cw + 0.12, 0.03, 0.82), 0)
		for ti in 3:
			k.cyl("brass", Vector3(ccx - 0.4 + ti * 0.4, 1.23, cz - out * 0.25), 0.03, 0.03, 0.35, 6, 0)
	elif sname == "LUNCH ROOM":
		for ti in 2:
			var tp := Vector3(x0 + 1.6 + ti * 2.2, 0.18, zf + into * din * 0.3)
			k.box("cloth_white", tp + Vector3(0, 0.78, 0), Vector3(0.9, 0.04, 0.9), 0)
			k.cyl("plank_dk", tp, 0.05, 0.05, 0.76, 6, 0)
			for ci in 2:
				var cp := tp + Vector3(0, 0, (ci * 2 - 1) * 0.7)
				k.box("plank_dk", cp + Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.42), 2)
				k.box("plank_dk", cp + Vector3(0, 0.75, (ci * 2 - 1) * 0.19), Vector3(0.42, 0.55, 0.04), 0)
	elif sname == "BUTCHER":
		k.box("plank", mid + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), 2)
		for hi in 5:
			k.box("red", Vector3(x0 + 1.2 + hi * 0.5, 2.6, wallz - into * 0.6), Vector3(0.22, 0.5, 0.18), 0)
		k.box("metal_dk", Vector3(cx, 3.0, wallz - into * 0.6), Vector3(w - 1.5, 0.04, 0.04), 0)
	elif sname == "BANK" or sname == "INSURANCE" or sname == "TELEGRAPH":
		# a counter with a brass grille over it, a clock on the wall, a writing desk
		for gi in int(cw / 0.15):
			k.box("brass", Vector3(ccx - cw * 0.5 + gi * 0.15, 1.75, cz), Vector3(0.02, 1.1, 0.02), 0)
		k.box("brass", Vector3(ccx, 2.3, cz), Vector3(cw, 0.05, 0.05), 0)
		k.box("plank_dk", mid + Vector3(0, 0.55, 0), Vector3(1.4, 0.06, 0.7), 2)
		k.cyl("paint_white", Vector3(cx, 3.1, wallz - into * 0.22), 0.3, 0.3, 0.03, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
	elif sname == "GROCER" or sname == "BAKERY" or sname == "FLORIST":
		# crates and baskets on the floor before the counter
		for ci in 4:
			var cp2 := Vector3(x0 + 1.3 + ci * 0.75, 0.18, zf + into * 1.2)
			k.box("plank_v", cp2 + Vector3(0, 0.2, 0), Vector3(0.6, 0.4, 0.5), 0)
			DreamFit.fruit(k, cp2 + Vector3(0, 0.39, 0), 0.6, 0.5, ["enam_red", "ochre", "leaf", "enam_buff"][ci % 4], r)
	elif sname == "WATCHES & CLOCKS" or sname == "PHOTOGRAPHS":
		# a glass case of small things, a tall clock
		k.box("plank_dk", mid + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 0.6), 2)
		k.box("glass_clear", mid + Vector3(0, 1.1, 0), Vector3(1.6, 0.4, 0.6), 0)
		k.box("plank_dk", Vector3(x1 - 1.0, 1.15, wallz - into * 0.9), Vector3(0.5, 1.95, 0.35), 2)
		k.cyl("paint_white", Vector3(x1 - 1.0, 1.75, wallz - into * 1.08), 0.18, 0.18, 0.02, 12, 0, Basis(Vector3.RIGHT, PI * 0.5))
	else:
		# a table of goods in the middle of the floor
		k.box("plank_dk", mid + Vector3(0, 0.4, 0), Vector3(1.4, 0.06, 0.8), 2)
		for gi in 4:
			k.box(pal[gi % pal.size()], mid + Vector3(-0.45 + gi * 0.3, 0.5, 0), Vector3(0.24, 0.16, 0.5), 0)
	# the door: hinged at its left jamb (seen from the street), swinging in as you come to it
	var d := ShopDoor.make(dw, 2.38, wood)
	add_child(d)
	d.position = Vector3(dx, 0.17, fz)
	d.rotation.y = 0.0 if out > 0.0 else PI
	shop_doors.append(d)
	return Vector2(ccx, cz)

# the colours a shop's stock comes in
static func _goods_pal(sname: String) -> Array:
	match sname:
		"BAKERY": return ["ochre", "earth", "cream", "ochre"]
		"GROCER": return ["red", "ochre", "leaf", "plank_v", "earth"]
		"FLORIST": return ["cloth_red", "paint_white", "ochre", "leaf", "maroon"]
		"BOOKS", "STATIONER": return ["maroon", "navy", "green_paint", "cream", "earth"]
		"DRUGS & SODA": return ["glass_green", "brass", "paint_white", "red", "navy"]
		"CIGARS": return ["earth", "plank_dk", "ochre", "maroon"]
		"MILLINERY": return ["maroon", "navy", "cream", "cloth_red", "green_paint"]
		"HABERDASHER", "TAILOR": return ["navy", "black", "plank_dk", "cream", "maroon"]
		"HARDWARE": return ["metal_dk", "steel", "red", "plank_v", "black"]
		"SHOES REPAIRED": return ["plank_dk", "black", "earth", "maroon"]
		"BUTCHER": return ["red", "paint_white", "maroon"]
		"WATCHES & CLOCKS", "PHOTOGRAPHS": return ["brass", "black", "plank_dk", "paint_white"]
		_: return ["cream", "plank_v", "earth", "navy", "paint_white"]

# ---------------------------------------------------------------- Union Station and the train

# a column on its base: foot of it at p; r its half width at the foot, h tall with its capital
static func column(k: Frontier.Kit, p: Vector3, r: float, h: float, mat: String) -> void:
	k.box(mat, p + Vector3(0, 0.14, 0), Vector3(r * 2.7, 0.28, r * 2.7), 0)
	var y1 := h - 1.0
	k.lathe(p, Basis(), [[r * 1.3, 0.28, mat], [r * 1.34, 0.36, mat], [r * 1.2, 0.44, mat], [r * 1.08, 0.5, mat], [r * 1.16, 0.58, mat], [r * 1.0, 0.68, mat], [r * 0.99, y1 * 0.4, mat], [r * 0.86, y1, mat],
		[r * 0.96, y1 + 0.05, mat], [r * 0.88, y1 + 0.12, mat], [r * 0.95, y1 + 0.3, mat], [r * 1.18, y1 + 0.62, mat], [r * 1.38, y1 + 0.78, mat], [r * 0.5, y1 + 0.8, mat]], 14)
	for a in 8:
		var d := Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0))
		k.box(mat, p + d * r * 1.12 + Vector3(0, y1 + 0.42, 0), Vector3(r * 0.42, 0.34, 0.1), 0, Basis(Vector3.UP, -a * TAU / 8.0 + PI * 0.5) * Basis(Vector3.RIGHT, 0.35))
	k.box(mat, p + Vector3(0, h - 0.1, 0), Vector3(r * 2.9, 0.2, r * 2.9), 0)
	var cs := CylinderShape3D.new()
	cs.radius = r
	cs.height = h
	k.cols.append([cs, Transform3D(Basis(), p + Vector3(0, h * 0.5, 0))])

# a stone balustrade from a to b (level), a metre high
static func balustrade(k: Frontier.Kit, a: Vector3, b: Vector3, mat: String) -> void:
	var d := b - a
	var L := d.length()
	var u := d / L
	var sz := func(l: float, h: float, t: float) -> Vector3: return Vector3(l, h, t) if absf(u.x) > 0.5 else Vector3(t, h, l)
	var m := (a + b) * 0.5
	k.box(mat, m + Vector3(0, 0.08, 0), sz.call(L, 0.16, 0.3), 0)
	k.box(mat, m + Vector3(0, 1.0, 0), sz.call(L, 0.14, 0.3), 0)
	k.shape(m + Vector3(0, 0.55, 0), sz.call(L, 1.1, 0.2))
	var n := maxi(1, int(L / 0.36))
	for i in n:
		var p := a + u * (L * (i + 0.5) / n)
		if i % 9 == 0:
			k.box(mat, p + Vector3(0, 0.55, 0), Vector3(0.28, 1.1, 0.28), 0)
			continue
		k.lathe(p, Basis(), [[0.055, 0.16, mat], [0.085, 0.3, mat], [0.07, 0.45, mat], [0.035, 0.62, mat], [0.045, 0.8, mat], [0.07, 0.93, mat]], 6)

func _station() -> void:
	var k := kit()
	var x0 := 3955.0
	var x1 := 4045.0
	var zs := -128.0          # the front, on Station Road
	var zn := -160.0          # the back, on the platform
	var h := 14.0
	fac = DreamFacade.new()
	k.box("marble", Vector3(4000, 0.05, (zs + zn) * 0.5), Vector3(x1 - x0, 0.1, zn - zs).abs(), 0)
	# (build 107) the front: a great round arch between paired columns, five tall windows either side of it between their
	# own, on a stone base, under a carved frieze and a cornice. (It was one flat wall of rock with a hole in it)
	for seg in [[x0, 3993.0], [4007.0, x1]]:
		k.box("ashlar", Vector3((seg[0] + seg[1]) * 0.5, h * 0.5, zs), Vector3(seg[1] - seg[0], h, 1.2), 2)
	var spring := 4.6
	for i in 28:
		var ax := -6.75 + i * 0.5
		var ay := spring + sqrt(maxf(0.0, 36.0 - minf(36.0, pow(maxf(0.0, absf(ax) - 0.25), 2.0))))
		if absf(ax) > 6.0:
			ay = 0.0
		k.box("ashlar", Vector3(4000 + ax, (ay + h) * 0.5, zs), Vector3(0.5, h - ay, 1.2), 2)
	for i in 21:
		var a := PI * (i + 0.5) / 21.0
		var key := i == 10
		k.box("creamstone" if key else "limestone", Vector3(4000 + cos(a) * 6.45, spring + sin(a) * 6.45, zs), Vector3(1.05 if not key else 1.2, 1.25 if not key else 1.7, 1.5 if not key else 1.8), 0, Basis(Vector3.BACK, a - PI * 0.5))
	for sx: float in [-1.0, 1.0]:
		k.box("limestone", Vector3(4000 + sx * 6.45, spring - 0.15, zs), Vector3(1.3, 0.3, 1.6), 0)
		k.box("limestone", Vector3(4000 + sx * 6.45, spring * 0.5 - 0.1, zs), Vector3(1.0, spring - 0.2, 1.4), 0)
		for cxo: float in [8.6, 10.6]:
			column(k, Vector3(4000 + sx * cxo, 0.9, zs + 1.15), 0.52, h - 2.5, "limestone")
		k.box("limestone", Vector3(4000 + sx * 9.6, 0.45, zs + 1.0), Vector3(4.2, 0.9, 1.9), 2)
		for i in 5:
			var wx := 4000.0 + sx * (15.2 + i * 6.6)
			fac.add(DreamFacade.ARCH, Vector3(wx, 6.0, zs + 0.64), Vector3(0, 0, 1), 3.9, 8.6, 0.13 + i * 0.17, DreamFacade.GREEN, 4)
			fac.add(DreamFacade.ARCH, Vector3(wx, 6.0, zs - 0.64), Vector3(0, 0, -1), 3.9, 8.6, 0.23 + i * 0.17, DreamFacade.GREEN, 4)
			k.box("limestone", Vector3(wx, 1.55, zs + 0.75), Vector3(4.3, 0.3, 0.6), 0)
			k.box("creamstone", Vector3(wx, 10.3, zs + 0.72), Vector3(0.55, 0.8, 0.5), 0)
			fac.add(DreamFacade.PANEL, Vector3(wx, 11.35, zs + 0.63), Vector3(0, 0, 1), 3.4, 0.9, 0.4, DreamFacade.STONE)
			var px := wx + sx * 3.3
			if i < 5:
				k.box("limestone", Vector3(px, h * 0.5 - 0.6, zs + 0.75), Vector3(0.9, h - 1.9, 0.4), 0)
				k.box("limestone", Vector3(px, 1.25, zs + 0.85), Vector3(1.15, 0.5, 0.6), 0)
				k.box("limestone", Vector3(px, h - 1.85, zs + 0.85), Vector3(1.15, 0.45, 0.6), 0)
				k.box("limestone", Vector3(px, h - 1.55, zs + 0.9), Vector3(1.3, 0.16, 0.7), 0)
	# its base, its entablature
	for seg in [[x0 - 0.2, 3992.9], [4007.1, x1 + 0.2]]:
		k.box("limestone", Vector3((seg[0] + seg[1]) * 0.5, 0.5, zs + 0.72), Vector3(seg[1] - seg[0], 1.0, 0.35), 0)
	k.box("limestone", Vector3(4000, h - 1.3, zs + 0.9), Vector3(x1 - x0 + 0.6, 0.34, 0.8), 0)
	k.box("limestone", Vector3(4000, h - 0.6, zs + 0.75), Vector3(x1 - x0 + 0.4, 1.1, 0.5), 0)
	for q in 9:
		fac.add(DreamFacade.FRIEZE, Vector3(3960 + q * 10.0, h - 0.62, zs + 1.02), Vector3(0, 0, 1), 9.9, 0.95, q * 0.1, DreamFacade.STONE)
	# the back, onto the platform: three doorways
	var back_gaps := [3985.0, 4000.0, 4015.0]
	var xs := [x0] as Array
	for g in back_gaps:
		xs.append(g - 1.6)
		xs.append(g + 1.6)
	xs.append(x1)
	for i in range(0, xs.size(), 2):
		k.box("ashlar", Vector3((xs[i] + xs[i + 1]) * 0.5, h * 0.5, zn), Vector3(xs[i + 1] - xs[i], h, 1.0), 2)
	# (build 57) the lintel over each doorway starts at 3.4 m: it used to start at 1.5 m, which shut you in on the
	# platform when you woke up there (Ian: "it's the height of the door")
	for g in back_gaps:
		k.box("ashlar", Vector3(g, (DOOR_H + h) * 0.5, zn), Vector3(3.2, h - DOOR_H, 1.0), 2)
		k.box("limestone", Vector3(g, DOOR_H + 0.12, zn - 0.55), Vector3(3.8, 0.24, 0.12), 0)
	for sx in [x0, x1]:
		k.box("ashlar", Vector3(sx, h * 0.5, (zs + zn) * 0.5), Vector3(1.2, h, absf(zn - zs)), 2)
	# the roof, the cornice, and over the doorway the clock and the name
	k.box("limestone", Vector3(4000, h + 0.4, (zs + zn) * 0.5), Vector3(x1 - x0 + 1.4, 0.8, absf(zn - zs) + 1.4), 0)
	k.box("limestone", Vector3(4000, h + 0.2, zs + 1.1), Vector3(x1 - x0 + 1.2, 0.3, 1.2), 0)
	k.box("limestone", Vector3(4000, h + 0.55, zs + 1.3), Vector3(x1 - x0 + 1.8, 0.3, 1.6), 0)
	for i in 60:
		k.box("limestone", Vector3(x0 + 0.7 + i * 1.5, h - 0.05, zs + 1.15), Vector3(0.35, 0.24, 0.6), 0)
	for i in 7:
		k.box("tin_ceiling", Vector3(3961.0 + i * 13.0, h - 0.12, (zs + zn) * 0.5), Vector3(11.0, 0.2, 29.0), 0)
	# the block over the arch, with the clock in it, its scrolls and its own little cornice
	k.box("ashlar", Vector3(4000, h + 3.5, zs), Vector3(16, 5.0, 1.2), 0)
	k.box("limestone", Vector3(4000, h + 6.2, zs + 0.2), Vector3(17.0, 0.4, 2.0), 0)
	k.box("limestone", Vector3(4000, h + 6.5, zs + 0.2), Vector3(17.6, 0.22, 2.4), 0)
	k.prism("limestone", Vector3(4000, h + 6.6, zs + 0.2), 17.0, 2.0, 1.6)
	for sx: float in [-1.0, 1.0]:
		for px: float in [3.4, 7.4]:
			k.box("limestone", Vector3(4000 + sx * px, h + 3.6, zs + 0.7), Vector3(0.7, 4.8, 0.3), 0)
		k.cyl("limestone", Vector3(4000 + sx * 9.2, h + 1.25, zs - 0.5), 1.3, 1.3, 1.0, 16, 0, Basis(Vector3.RIGHT, PI * 0.5))
		k.box("limestone", Vector3(4000 + sx * 8.6, h + 3.0, zs), Vector3(1.2, 3.0, 0.9), 0)
		k.cyl("limestone", Vector3(4000 + sx * 13.0, h + 1.2, zs + 0.2), 0.7, 0.5, 0.5, 12, 0)
		k.cyl("limestone", Vector3(4000 + sx * 13.0, h + 1.7, zs + 0.2), 0.35, 0.8, 1.0, 12, 0)
	k.cyl("limestone", Vector3(4000, h + 4.4, zs + 0.5), 2.15, 2.15, 0.2, 32, 0, Basis(Vector3.RIGHT, PI * 0.5))
	label(self, "UNION STATION", Vector3(4000, h + 1.55, zs + 0.72), 150, Color(0.95, 0.85, 0.55), 0.0)
	_clock(Vector3(4000, h + 4.4, zs + 0.65), 1.8, 0.0)
	# inside: columns, benches, the ticket windows, the departures board
	for i in 6:
		var cx := x0 + 10.0 + i * 14.0
		column(k, Vector3(cx, 0.1, -137.0), 0.55, h - 0.4, "limestone")
		column(k, Vector3(cx, 0.1, -151.0), 0.55, h - 0.4, "limestone")
	DreamFit.hall(self, k, fac, x0, x1, zs, zn, h)
	DreamStation.hall(self, k, x0, x1, zs, zn, h)
	k.box("black", Vector3(4022.0, 6.0, -158.8), Vector3(14.0, 4.6, 0.3), 0)
	var board := Node3D.new()
	board.name = "Board"
	add_child(board)
	board.position = Vector3(4022.0, 6.0, -158.5)
	label(board, "DEPARTURES", Vector3(0, 1.75, 0.0), 70, Color(0.95, 0.9, 0.7), 0.0)
	var rows := ["12:10   HARBOR LINE          ON TIME", "12:45   NEW TROY EXPRESS     ON TIME", "2:30    COAST LIMITED        ON TIME",
		"5:15    MERIDIAN LOCAL        ON TIME", "11:52   ----------          ------"]
	for i in rows.size():
		var l := label(board, rows[i], Vector3(-6.2, 0.9 - i * 0.65, 0.0), 40, Color(0.95, 0.9, 0.7), 0.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.name = "Row%d" % i
	# the hall's lights
	for lx in [3975.0, 4000.0, 4025.0]:
		k.lamps.append([Vector3(lx, 10.0, -144.0), Color(1.0, 0.85, 0.6), 16.0])
	fac.commit(_commit(k, "Station"), "StationFronts")
	# the platform and the train standing at it
	var p := kit()
	p.box("flags", Vector3(4000, 0.05, -169.0), Vector3(120, 0.1, 18), 0)
	p.box("stone", Vector3(4000, 0.2, -176.2), Vector3(120, 0.3, 0.4), 0)
	for i in 7:
		var cx2 := 3946.0 + i * 18.0
		for cz2: float in [-164.0, -174.0]:
			p.shape(Vector3(cx2, 2.5, cz2), Vector3(0.36, 5.0, 0.36))
	DreamStation.platform(self, p)
	# (build 57) the canopy runs right up to the station wall, so its shadow meets the wall at the join (no saw-toothed
	# shadow line across the wall above the doorways)
	p.box("navy", Vector3(4000, 5.1, -167.6), Vector3(120, 0.2, 15.0), 0)
	for sx in [-0.72, 0.72]:
		p.box("steel", Vector3(4000, 0.03, -180.0 + sx), Vector3(130, 0.06, 0.1), 0)
	# (build 57) the engine and its coaches are DreamLife's now (a proper 4-4-0 facing the way it goes)
	var lx2 := 4050.0
	_commit(p, "Platform")
	steam = CPUParticles3D.new()
	steam.amount = 40
	steam.lifetime = 3.0
	steam.direction = Vector3.UP
	steam.spread = 18.0
	steam.initial_velocity_min = 2.0
	steam.initial_velocity_max = 3.5
	steam.gravity = Vector3(0.6, 0.3, 0)
	steam.scale_amount_min = 1.0
	steam.scale_amount_max = 2.6
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	var smm := StandardMaterial3D.new()
	smm.albedo_color = Color(0.92, 0.92, 0.9, 0.35)
	smm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smm
	steam.mesh = sm
	add_child(steam)
	steam.position = Vector3(lx2 + 4.0, 5.7, -180.0)

# a clock face with its two hands, facing +z rotated by yaw
func _clock(at: Vector3, r: float, yaw: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	n.rotation.y = yaw
	var face := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.12
	cm.radial_segments = 32
	face.mesh = cm
	face.rotation.x = PI * 0.5
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.95, 0.92, 0.84)
	fm.emission_enabled = true
	fm.emission = Color(0.4, 0.38, 0.3)
	face.material_override = fm
	n.add_child(face)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.05, 0.05, 0.05)
	for i in 12:
		var tick := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05 * r, 0.16 * r, 0.04)
		tick.mesh = b
		tick.material_override = dm
		var a := i * TAU / 12.0
		tick.position = Vector3(sin(a) * r * 0.85, cos(a) * r * 0.85, 0.07)
		tick.rotation.z = -a
		n.add_child(tick)
	for hs in [[0.55, 0.06, 1.0 / 43200.0 * TAU], [0.8, 0.04, 1.0 / 3600.0 * TAU]]:
		var pivot := Node3D.new()
		pivot.position.z = 0.09
		n.add_child(pivot)
		var hand := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(float(hs[1]) * r, float(hs[0]) * r, 0.03)
		hand.mesh = hb
		hand.material_override = dm
		hand.position.y = float(hs[0]) * r * 0.45
		pivot.add_child(hand)
		# it's twelve minutes to twelve, and it's been twelve minutes to twelve for a hundred years
		pivot.rotation.z = -(11.8 / 12.0 * TAU if float(hs[0]) < 0.7 else 48.0 / 60.0 * TAU)
		hands.append([pivot, float(hs[2])])

# ---------------------------------------------------------------- the plaza and the clock tower
func _plaza() -> void:
	var k := kit()
	k.box("herring", Vector3(4000, 0.1, 0), Vector3(72, 0.2, 72), 0)
	# lawns in the four corners, each in its stone kerb with a low iron rail, a path round, trees
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(4000 + sx * 20.0, 0.0, sz * 20.0)
			k.box("lawn", c + Vector3(0, 0.22, 0), Vector3(22, 0.06, 22), 0)
			for q in 4:
				var d := Vector3(1, 0, 0).rotated(Vector3.UP, q * PI * 0.5)
				var a := Vector3(0, 0, 1).rotated(Vector3.UP, q * PI * 0.5)
				k.box("limestone", c + d * 11.08 + Vector3(0, 0.24, 0), Vector3(0.18, 0.16, 22.34) if absf(d.x) > 0.5 else Vector3(22.34, 0.16, 0.18), 0)
			# (build 57) the trees are DreamLife's: real ones, not three cones on a stick
	# the clock tower: dressed stone up to the clock room, a gallery round it, a copper cap
	var th := 36.0
	var b := 4.0
	for side in [[Vector3(0, 0, -b), Vector3(8.0, 0, 0.6)], [Vector3(-b, 0, 0), Vector3(0.6, 0, 8.0)], [Vector3(b, 0, 0), Vector3(0.6, 0, 8.0)]]:
		var off: Vector3 = side[0]
		var sz2: Vector3 = side[1]
		k.box("ashlar", Vector3(4000 + off.x, th * 0.5, off.z), Vector3(sz2.x if sz2.x > 0.0 else 0.6, th, sz2.z if sz2.z > 0.0 else 0.6), 2)
	# the south face has the door
	k.box("ashlar", Vector3(4000 - 2.6, th * 0.5, b), Vector3(2.8, th, 0.6), 2)
	k.box("ashlar", Vector3(4000 + 2.6, th * 0.5, b), Vector3(2.8, th, 0.6), 2)
	k.box("ashlar", Vector3(4000, (th + 3.0) * 0.5, b), Vector3(2.4, th - 3.0, 0.6), 2)
	# (build 54) its door a real one (PassDoor, below): cracks open on the stair when the clocks have stopped
	k.box("ashlar", Vector3(4000, TOWER_TOP - 0.3, 0), Vector3(12.0, 0.6, 12.0), 2)
	for sx in [-1.0, 1.0]:
		balustrade(k, Vector3(4000 + sx * 5.85, TOWER_TOP, -6.0), Vector3(4000 + sx * 5.85, TOWER_TOP, 6.0), "limestone")
		balustrade(k, Vector3(3994.0, TOWER_TOP, sx * 5.85), Vector3(4006.0, TOWER_TOP, sx * 5.85), "limestone")
	# (build 107) the dressing of it: corner stones up every stage, a course between them, slit windows, the gallery
	# carried on brackets, a cornice over the clocks and a copper roof with its finial
	fac = DreamFacade.new()
	for q in 4:
		var n := Vector3(0, 0, 1).rotated(Vector3.UP, q * PI * 0.5)
		var t := Vector3.UP.cross(n).normalized()
		var o := Vector3(4000, 0, 0) + n * (b + 0.3)
		var sz2 := func(w: float, h: float, d: float) -> Vector3: return Vector3(w, h, d) if absf(t.x) > 0.5 else Vector3(d, h, w)
		for sx: float in [-1.0, 1.0]:
			fac.add(DreamFacade.QUOIN, o + t * sx * 3.95 + n * 0.03 + Vector3(0, 16.2, 0), n, 0.72, 27.0, 0.3, DreamFacade.STONE, 1 if sx > 0.0 else 0)
		for y: float in [3.4, 11.0, 19.0, 27.0]:
			k.box("limestone", o + n * 0.12 + Vector3(0, y, 0), sz2.call(9.0, 0.34, 0.34), 0)
			k.box("limestone", o + n * 0.2 + Vector3(0, y + 0.24, 0), sz2.call(9.2, 0.14, 0.5), 0)
		k.box("limestone", o + n * 0.12 + Vector3(0, 0.6, 0), sz2.call(9.0, 1.2, 0.3) if q != 0 else Vector3.ZERO, 0)
		for y: float in [7.2, 15.2, 23.2]:
			fac.add(DreamFacade.ARCH, o + n * 0.04 + Vector3(0, y, 0), n, 1.7, 4.6, y * 0.03 + q * 0.2, DreamFacade.BRONZE, 2)
			k.box("limestone", o + n * 0.14 + Vector3(0, y - 2.4, 0), sz2.call(2.1, 0.22, 0.4), 0)
		for i in 7:
			var bx := o + t * (i - 3) * 1.35
			k.box("limestone", bx + n * 0.75 + Vector3(0, TOWER_TOP - 0.78, 0), sz2.call(0.32, 0.36, 1.5), 0)
			k.box("limestone", bx + n * 0.4 + Vector3(0, TOWER_TOP - 1.15, 0), sz2.call(0.3, 0.44, 0.8), 0)
		fac.add(DreamFacade.FRIEZE, o + n * 0.03 + Vector3(0, TOWER_TOP - 1.9, 0), n, 8.4, 0.8, 0.5, DreamFacade.STONE)
		k.cyl("limestone", o + n * -0.02 + Vector3(0, 33.2, 0), 2.6, 2.5, 0.12, 28, 0, Basis(t, PI * 0.5))
		k.box("limestone", o + n * 0.1 + Vector3(0, th - 0.1, 0), sz2.call(9.2, 0.3, 0.5), 0)
	k.box("limestone", Vector3(4000, th + 0.2, 0), Vector3(9.8, 0.4, 9.8), 0)
	k.box("limestone", Vector3(4000, th + 0.55, 0), Vector3(10.4, 0.3, 10.4), 0)
	k.cyl("copper", Vector3(4000, th + 0.7, 0), 7.2, 5.2, 1.0, 4, 0, Basis(Vector3.UP, PI * 0.25))
	k.cyl("copper", Vector3(4000, th + 1.7, 0), 5.2, 1.3, 5.2, 4, 0, Basis(Vector3.UP, PI * 0.25))
	k.cyl("copper", Vector3(4000, th + 6.9, 0), 1.3, 1.1, 1.3, 8, 0)
	k.cyl("copper", Vector3(4000, th + 8.2, 0), 1.5, 0.1, 1.9, 8, 0)
	k.cyl("brass", Vector3(4000, th + 10.0, 0), 0.05, 0.03, 2.2, 6, 0)
	k.lathe(Vector3(4000, th + 10.2, 0), Basis(), [[0.0, 0.0, "brass"], [0.22, 0.1, "brass"], [0.28, 0.28, "brass"], [0.2, 0.48, "brass"], [0.0, 0.56, "brass"]], 10)
	fac.commit(_commit(k, "Plaza"), "TowerFronts")
	var td := PassDoor.make(2.3, 2.9, "city")
	td.position = Vector3(4000, 0.2, b + 0.15)
	add_child(td)
	var tu := PassDoor.make(1.2, 2.1, "city")
	tu.position = Vector3(3998, TOWER_TOP, b + 0.32)
	add_child(tu)
	for i in 4:
		var a := i * PI * 0.5
		_clock(Vector3(4000 + sin(a) * (b + 0.35), 33.2, cos(a) * (b + 0.35)), 2.2, a)
	# the bandstand, a ring of benches, the fountain
	var f := kit()
	# (build 107) the bandstand: a stone drum with steps up to it, iron columns with brackets, a boarded ceiling under a
	# ribbed copper roof with a lantern on it, a rail round
	var bc := Vector3(4014, 0.2, 14)
	f.cyl("ashlar", bc, 4.0, 4.0, 0.74, 8, 2, Basis(Vector3.UP, PI / 8.0))
	f.cyl("limestone", bc + Vector3(0, 0.74, 0), 4.12, 4.12, 0.08, 8, 0, Basis(Vector3.UP, PI / 8.0))
	f.cyl("deck", bc + Vector3(0, 0.82, 0), 3.8, 3.8, 0.02, 8, 0, Basis(Vector3.UP, PI / 8.0))
	for i in 3:
		f.box("limestone", bc + Vector3(0, 0.12 + i * 0.12, -4.3 + i * 0.27), Vector3(1.8, 0.24 + i * 0.24, 0.3), 0)
	f.shape(bc + Vector3(0, 0.35, -4.2), Vector3(1.8, 0.1, 1.3), Basis(Vector3.RIGHT, -0.62))
	for i in 8:
		var a2 := i * TAU / 8.0 + PI / 8.0
		var d2 := Vector3(cos(a2), 0, sin(a2))
		var a3 := (i + 1) * TAU / 8.0 + PI / 8.0
		var d3 := Vector3(cos(a3), 0, sin(a3))
		f.lathe(bc + d2 * 3.6 + Vector3(0, 0.82, 0), Basis(), [[0.13, 0.0, "enam_white"], [0.13, 0.1, "enam_white"], [0.08, 0.2, "enam_white"], [0.065, 2.4, "enam_white"], [0.11, 2.5, "enam_white"], [0.07, 2.58, "enam_white"], [0.07, 2.9, "enam_white"]], 8)
		f.shape(bc + d2 * 3.6 + Vector3(0, 2.2, 0), Vector3(0.2, 3.0, 0.2))
		for dd: Vector3 in [(d3 - d2).normalized(), (Vector3(cos(a2 - TAU / 8.0), 0, sin(a2 - TAU / 8.0)) - d2).normalized()]:
			var last := bc + d2 * 3.6 + Vector3(0, 3.0, 0)
			for q in range(1, 6):
				var g := q / 5.0 * PI * 0.5
				var nx := bc + d2 * 3.6 + dd * (0.7 * (1.0 - cos(g))) + Vector3(0, 3.0 + 0.62 * sin(g), 0)
				DreamFacade._rod(f, last, nx, 0.022, "enam_white", 5)
				last = nx
		f.box("enam_white", bc + (d2 + d3) * 1.8 + Vector3(0, 3.7, 0), Vector3(2.85, 0.22, 0.14), 0, Basis(Vector3.UP, PI * 0.5 - (a2 + a3) * 0.5))
		# the rail between them, open at the steps
		if i != 5:
			var A := bc + d2 * 3.6 + Vector3(0, 0.82, 0)
			var B := bc + d3 * 3.6 + Vector3(0, 0.82, 0)
			DreamFacade._rod(f, A + Vector3(0, 0.9, 0), B + Vector3(0, 0.9, 0), 0.03, "enam_green", 6)
			DreamFacade._rod(f, A + Vector3(0, 0.15, 0), B + Vector3(0, 0.15, 0), 0.02, "enam_green", 5)
			for q in range(1, 14):
				var m := A.lerp(B, q / 14.0)
				DreamFacade._rod(f, m + Vector3(0, 0.15, 0), m + Vector3(0, 0.9, 0), 0.01, "enam_green", 4)
			f.shape((A + B) * 0.5 + Vector3(0, 0.5, 0), Vector3(A.distance_to(B), 1.0, 0.1), Basis(Vector3.UP, -atan2(B.z - A.z, B.x - A.x)))
		DreamFacade._rod(f, bc + d2 * 4.45 + Vector3(0, 3.9, 0), bc + d2 * 0.55 + Vector3(0, 5.35, 0), 0.04, "copper", 5)
	f.cyl("copper", bc + Vector3(0, 3.8, 0), 4.5, 0.5, 1.55, 8, 0, Basis(Vector3.UP, PI / 8.0))
	f.cyl("enam_white", bc + Vector3(0, 3.76, 0), 4.55, 4.55, 0.07, 8, 0, Basis(Vector3.UP, PI / 8.0))
	f.cyl("enam_white", bc + Vector3(0, 5.3, 0), 0.5, 0.45, 0.4, 8, 0)
	f.cyl("copper", bc + Vector3(0, 5.7, 0), 0.62, 0.04, 0.7, 8, 0)
	# the fountain: a wide basin, two bowls on a carved stem, water falling from the one to the other
	var fc := Vector3(3986, 0.2, -14)
	f.lathe(fc, Basis(), [[3.05, 0.0, "limestone"], [3.05, 0.14, "limestone"], [2.86, 0.24, "limestone"], [2.86, 0.5, "limestone"], [3.02, 0.58, "limestone"], [3.02, 0.7, "limestone"], [2.6, 0.7, "limestone"], [2.56, 0.1, "limestone"], [0.6, 0.1, "limestone"]], 32)
	f.lathe(fc, Basis(), [[0.62, 0.1, "limestone"], [0.62, 0.5, "limestone"], [0.34, 0.62, "limestone"], [0.24, 0.95, "limestone"], [0.36, 1.2, "limestone"], [0.3, 1.34, "limestone"], [0.9, 1.52, "limestone"], [1.32, 1.72, "limestone"], [1.36, 1.8, "limestone"], [1.22, 1.8, "limestone"], [0.2, 1.62, "limestone"]], 24)
	f.lathe(fc, Basis(), [[0.24, 1.6, "limestone"], [0.15, 1.95, "limestone"], [0.21, 2.2, "limestone"], [0.16, 2.32, "limestone"], [0.5, 2.44, "limestone"], [0.68, 2.6, "limestone"], [0.7, 2.66, "limestone"], [0.6, 2.66, "limestone"], [0.1, 2.52, "limestone"], [0.09, 2.8, "limestone"], [0.13, 2.9, "limestone"], [0.0, 3.02, "limestone"]], 20)
	f.shape(fc + Vector3(0, 1.4, 0), Vector3(1.2, 2.8, 1.2))
	for i in 12:
		var a4 := i * TAU / 12.0
		f.shape(fc + Vector3(cos(a4) * 2.82, 0.35, sin(a4) * 2.82), Vector3(0.36, 0.7, 1.5), Basis(Vector3.UP, -a4))
	_fountain_water(fc)
	_commit(f, "Bandstand")

# the water in the fountain's basin and bowls, and what falls between them
func _fountain_water(c: Vector3) -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
#include "res://scripts/noise.gdshaderinc"
varying vec3 lp;
void vertex(){ lp = VERTEX; }
void fragment(){
	float r = length(lp.xz);
	float t = TIME;
	float w = sin(r * 22.0 - t * 7.0) * 0.5 * exp(-abs(r - 1.3) * 1.4) + (vnz(lp.xz * 5.0 + t * 0.7) - 0.5) + (vnz(lp.xz * 11.0 - t) - 0.5) * 0.7;
	float e = fwidth(r);
	NORMAL = normalize(NORMAL + vec3(dFdx(w), dFdy(w), 0.0) / max(length(fwidth(VERTEX.xz)), 0.001) * 0.05);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float foam = smoothstep(0.62, 0.8, vnz(lp.xz * 9.0 - t * 0.9) + 0.32 * exp(-abs(r - 1.3) * 5.0));
	ALBEDO = mix(vec3(0.03, 0.09, 0.075), vec3(0.6, 0.66, 0.64), foam * 0.8);
	EMISSION = vec3(0.4, 0.47, 0.52) * (0.06 + 0.8 * f) * (1.0 - foam);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}"""
	var wm := ShaderMaterial.new()
	wm.shader = sh
	for q in [[2.58, 0.56], [1.2, 1.775], [0.58, 2.635]]:
		var pm := CylinderMesh.new()
		pm.top_radius = q[0]
		pm.bottom_radius = q[0]
		pm.height = 0.01
		pm.radial_segments = 28
		pm.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = wm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
		add_child(mi)
		mi.position = c + Vector3(0, q[1], 0)
	# the falling sheets: a skirt of water off each bowl's lip, streaked and running
	var fs := Shader.new()
	fs.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded;
#include "res://scripts/noise.gdshaderinc"
void fragment(){
	float a = UV.x * 60.0;
	float n = vnz(vec2(a * 1.6, UV.y * 1.4 - TIME * 1.5)) * 0.6 + vnz(vec2(a * 4.0, UV.y * 4.0 - TIME * 3.2)) * 0.4;
	ALBEDO = vec3(0.72, 0.79, 0.8);
	ALPHA = smoothstep(0.42, 0.7, n) * 0.55 * smoothstep(0.0, 0.06, UV.y);
}"""
	var fm := ShaderMaterial.new()
	fm.shader = fs
	for q in [[0.7, 0.86, 2.65, 1.78], [1.36, 1.62, 1.79, 0.57]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			for j in 5:
				for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var u := (i + int(e[0])) / 28.0
					var v := (j + int(e[1])) / 5.0
					var rr := lerpf(q[0], q[1], sqrt(v))
					st.set_uv(Vector2(u, v))
					st.set_normal(Vector3(cos(u * TAU), 0, sin(u * TAU)))
					st.add_vertex(Vector3(cos(u * TAU) * rr, lerpf(q[2], q[3], v * v * 0.6 + v * 0.4), sin(u * TAU) * rr))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = fm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
		add_child(mi)
		mi.position = c

# ---------------------------------------------------------------- the Meridian Exchange: twenty-eight metres of
# steel, half the floors in, stairs of planks between them; you can climb it, and at the top the sky has a seam in it
func _exchange() -> void:
	var k := kit()
	var x0 := EX.position.x
	var z0 := EX.position.y
	var n := 4
	var step := EX.size.x / n
	for i in n + 1:
		for j in n + 1:
			k.box("girder", Vector3(x0 + i * step, EX_TOP * 0.5 + 0.2, z0 + j * step), Vector3(0.35, EX_TOP + 0.6, 0.35), 2)
	var floors := 6
	for f in range(1, floors + 1):
		var y := f * 4.5
		for i in n + 1:
			k.box("girder", Vector3(x0 + i * step, y, z0 + EX.size.y * 0.5), Vector3(0.25, 0.35, EX.size.y), 0)
			k.box("girder", Vector3(x0 + EX.size.x * 0.5, y, z0 + i * step), Vector3(EX.size.x, 0.35, 0.25), 0)
		# the deck laid so far on this floor: the west half, and planks to the stair
		k.box("plank", Vector3(x0 + step, y + 0.25, z0 + EX.size.y * 0.5), Vector3(step * 2.0, 0.15, EX.size.y - 0.4), 2)
	# a stair of planks from each floor to the next, switching back on the west side
	for f in floors:
		var ya := f * 4.5 + (0.15 if f == 0 else 0.4)
		var yb := (f + 1) * 4.5 + 0.4
		var up := f % 2 == 0
		var za := z0 + (3.0 if up else EX.size.y - 3.0)
		var zb := z0 + (EX.size.y - 7.0 if up else 7.0)
		var L := sqrt(pow(zb - za, 2) + pow(yb - ya, 2))
		var th := atan2(yb - ya, absf(zb - za)) * (1.0 if zb < za else -1.0)
		var sx := x0 + step * 2.0 + 1.2
		k.box("plank_dk", Vector3(sx, (ya + yb) * 0.5, (za + zb) * 0.5), Vector3(1.6, 0.12, L), 2, Basis(Vector3.RIGHT, th))
		k.box("plank", Vector3(sx, yb - 0.05, zb + (-1.6 if up else 1.6)), Vector3(1.6, 0.12, 3.4), 2)
	# the hoarding round the lot and its sign
	for side in [[Vector3(x0 + EX.size.x * 0.5, 1.2, z0 - 0.6), Vector3(EX.size.x + 1.2, 2.4, 0.1)], [Vector3(x0 - 0.6, 1.2, z0 + EX.size.y * 0.5), Vector3(0.1, 2.4, EX.size.y + 1.2)]]:
		k.box("plank_v", side[0], side[1], 2)
	k.box("plank_v", Vector3(x0 + EX.size.x * 0.75, 1.2, z0 + EX.size.y + 0.6), Vector3(EX.size.x * 0.5, 2.4, 0.1), 2)
	_commit(k, "Exchange")
	label(self, "THE MERIDIAN EXCHANGE\nOPENING 1924", Vector3(x0 + EX.size.x * 0.5, 1.6, z0 - 0.7), 64, Color(0.2, 0.15, 0.1), PI)
	# the seam: a tall tear of white light standing over the top deck
	seam = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 7.0)
	seam.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.0, 1.0, 0.98)
	sm.emission_enabled = true
	sm.emission = Color(1, 1, 1)
	sm.emission_energy_multiplier = 3.0
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	seam.material_override = sm
	add_child(seam)
	seam.position = Vector3(x0 + step * 0.8, EX_TOP + 0.6 + 3.6, z0 + 3.0)

# ---------------------------------------------------------------- Market Street's shops, open, with rooms inside
# [name on the sign, x0, x1, floors, facade, awning]; all face north onto Market Street, their fronts at z 46
const MARKET := [["THE MERIDIAN HERALD", 3926.0, 3939.0, 4, "ashlar", "canvas_green"], ["PELL & DAUGHTER · TOYS", 3940.0, 3954.0, 3, "brick_tan", "canvas_red"],
	["SAL'S · BARBER", 3966.0, 3978.5, 3, "stucco", "canvas_red"], ["GOLD'S · LOANS", 3980.0, 3994.0, 3, "brick_dark", "canvas"],
	["HOTEL ROYALE", 4006.0, 4022.0, 6, "brick", "canvas_red"], ["RHODES · PIANOS & RECORDS", 4023.0, 4034.0, 3, "brick_tan", "canvas_green"]]
const SHOP_D := 14.0
func _market() -> void:
	var k := kit()
	fac = DreamFacade.new()
	for s in MARKET:
		_shop(k, String(s[0]), float(s[1]), float(s[2]), int(s[3]), String(s[4]), String(s[5]))
	# the Blue Heron, behind the barber's and the pawnbroker's: no sign, no windows, a door at the back of the barber's
	var hx0 := 3966.0
	var hx1 := 3994.0
	var hz0 := 60.0
	var hz1 := 74.0
	k.box("plank_dk", Vector3((hx0 + hx1) * 0.5, 0.2, (hz0 + hz1) * 0.5), Vector3(hx1 - hx0, 0.1, hz1 - hz0), 0)
	k.box("brick_dark", Vector3(hx0 + 0.2, 2.6, (hz0 + hz1) * 0.5), Vector3(0.4, 5.0, hz1 - hz0), 2)
	k.box("brick_dark", Vector3(hx1 - 0.2, 2.6, (hz0 + hz1) * 0.5), Vector3(0.4, 5.0, hz1 - hz0), 2)
	k.box("brick_dark", Vector3((hx0 + hx1) * 0.5, 2.6, hz1 - 0.2), Vector3(hx1 - hx0, 5.0, 0.4), 2)
	k.box("plank_dk", Vector3((hx0 + hx1) * 0.5, 5.2, (hz0 + hz1) * 0.5), Vector3(hx1 - hx0, 0.3, hz1 - hz0), 2)
	# (build 107) and inside, the reason anybody comes
	DreamFit.heron(k, hx0, hx1, hz0, hz1)
	# (build 107) the Heron's outside wall, on the avenue: no window and no sign, by design; but it had them once. Three
	# openings bricked up under their arches, a coping, a rainwater pipe, last year's bills
	var hn := Vector3.RIGHT
	for q in 4:
		var wz := 62.0 + q * 3.3
		fac.add(DreamFacade.BRICKARCH, Vector3(hx1 + 0.03, 3.55, wz), hn, 1.6, 0.36, q * 0.21, DreamFacade.OXBLOOD)
		k.box("limestone", Vector3(hx1 + 0.06, 1.42, wz), Vector3(0.2, 0.12, 1.5), 0)
		k.box("brick", Vector3(hx1 - 0.015, 2.42, wz), Vector3(0.05, 1.9, 1.2), 0)
	k.box("limestone", Vector3(hx1 - 0.1, 5.4, (hz0 + hz1) * 0.5), Vector3(0.7, 0.16, hz1 - hz0 + 0.1), 0)
	k.box("limestone", Vector3(hx1 + 0.03, 4.7, (hz0 + hz1) * 0.5), Vector3(0.14, 0.14, hz1 - hz0), 0)
	k.cyl("enam_green", Vector3(hx1 + 0.1, 0.15, 73.4), 0.06, 0.06, 5.0, 8, 0)
	for q in [["ORPHEUM\nTHE PILGRIM", 63.65, 0.0], ["KELLERMAN\nFOR MAYOR", 66.95, 0.03], ["KELLERMAN\nFOR MAYOR", 67.0, -0.05], ["DANCE\nTONIGHT", 70.2, 0.02]]:
		k.box("cream", Vector3(hx1 + 0.012 + absf(q[2]) * 0.1, 1.95, q[1]), Vector3(0.012, 1.0, 0.72), 0, Basis(Vector3.RIGHT, q[2]))
		var bl := label(self, q[0], Vector3(hx1 + 0.03, 1.98, q[1]), 40, Color(0.3, 0.12, 0.08), PI * 0.5)
		bl.pixel_size = 0.0024
		bl.outline_size = 0
		bl.visibility_range_end = 26.0
	fac.commit(_commit(k, "Market"), "MarketFronts")
	label(self, "THE BLUE HERON", Vector3(3978.0, 4.1, 73.45), 64, Color(0.4, 0.7, 1.0), PI)
	# the door through from the barber's: bolted until Sal hears the word; then it cracks open into the Heron (a
	# PassDoor, the same from either side)
	var hdr := PassDoor.make(1.2, 2.5, "city", false, false)
	hdr.position = Vector3(3972.0, 0.25, 60.0)
	hdr.rotation.y = PI
	add_child(hdr)
	heron_door = hdr

func _shop(k: Frontier.Kit, sname: String, x0: float, x1: float, floors: int, mat: String, aw: String) -> void:
	var zf := 46.0
	var zb := zf + SHOP_D
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var h := floors * 4.0 + 0.6
	var dx := cx                 # the door's middle
	door_spots.append(Vector2(dx, zf))
	k.box("floor_wood", Vector3(cx, 0.2, (zf + zb) * 0.5), Vector3(w - 0.4, 0.1, SHOP_D - 0.4), 0)
	# the front: a window either side of the door, a solid band above
	var dw := 1.4
	var left := dx - dw * 0.5
	var right := dx + dw * 0.5
	k.box(mat, Vector3((x0 + left) * 0.5, 0.45, zf), Vector3(left - x0, 0.9, 0.3), 2)
	k.box(mat, Vector3((right + x1) * 0.5, 0.45, zf), Vector3(x1 - right, 0.9, 0.3), 2)
	# (build 107) plate glass you see through, in bronze bars; the walls inside papered, a tin ceiling
	var wd: String = {"THE": "enam_green", "PEL": "enam_red", "SAL": "enam_navy", "GOL": "enam_black", "HOT": "enam_brown", "RHO": "enam_brown"}.get(sname.left(3), "enam_green")
	var lin: String = {"THE": "room_green", "PEL": "room_blue", "SAL": "room_tile", "GOL": "room_gold", "HOT": "room_red", "RHO": "room_gold"}.get(sname.left(3), "room_green")
	for seg in [[x0 + 0.3, left], [right, x1 - 0.3]]:
		var gw: float = seg[1] - seg[0]
		var gc: float = (seg[0] + seg[1]) * 0.5
		k.box("glass_clear", Vector3(gc, 2.0, zf), Vector3(gw, 2.2, 0.04), 2)
		var gn := maxi(1, int(gw / 1.8))
		for gi in gn + 1:
			k.box(wd, Vector3(seg[0] + gi * gw / gn, 2.0, zf), Vector3(0.06, 2.2, 0.1), 0)
		k.box(wd, Vector3(gc, 2.6, zf), Vector3(gw, 0.05, 0.08), 0)
		k.box(wd, Vector3(gc, 0.92, zf - 0.06), Vector3(gw + 0.1, 0.07, 0.42), 0)
		k.box(wd, Vector3(gc, 0.5, zf - 0.165), Vector3(gw, 0.7, 0.04), 0)
	for sx: float in [left, right]:
		k.box(wd, Vector3(sx, 1.65, zf), Vector3(0.12, 3.0, 0.36), 0)
	for sx: float in [x0 + 0.32, x1 - 0.32]:
		k.box(lin, Vector3(sx, 2.0, (zf + zb) * 0.5), Vector3(0.03, 3.96, SHOP_D - 0.34), 0)
	if sname.begins_with("SAL"):
		k.box(lin, Vector3((x0 + 3971.35) * 0.5, 2.0, zb - 0.17), Vector3(3971.35 - x0 - 0.3, 3.96, 0.03), 0)
		k.box(lin, Vector3((3972.65 + x1) * 0.5, 2.0, zb - 0.17), Vector3(x1 - 3972.65 - 0.3, 3.96, 0.03), 0)
	else:
		k.box(lin, Vector3(cx, 2.0, zb - 0.17), Vector3(w - 0.6, 3.96, 0.03), 0)
	k.box("tin_ceiling", Vector3(cx, 3.985, (zf + zb) * 0.5), Vector3(w - 0.6, 0.03, SHOP_D - 0.3), 0)
	k.box(mat, Vector3(cx, (3.2 + h) * 0.5, zf), Vector3(w, h - 3.2, 0.3), 2)
	for sx in [x0 + 0.15, x1 - 0.15]:
		k.box(mat, Vector3(sx, 1.6, zf), Vector3(0.3, 3.2, 0.3), 2)
	# the sides, the back (the barber's has its door through to the Heron), a ceiling, the floors above solid
	k.box(mat, Vector3(x0 + 0.15, h * 0.5, (zf + zb) * 0.5), Vector3(0.3, h, SHOP_D), 2)
	k.box(mat, Vector3(x1 - 0.15, h * 0.5, (zf + zb) * 0.5), Vector3(0.3, h, SHOP_D), 2)
	if sname.begins_with("SAL"):
		k.box(mat, Vector3((x0 + 3971.35) * 0.5, 2.0, zb), Vector3(3971.35 - x0, 4.0, 0.3), 2)
		k.box(mat, Vector3((3972.65 + x1) * 0.5, 2.0, zb), Vector3(x1 - 3972.65, 4.0, 0.3), 2)
		k.box(mat, Vector3(3972.0, 3.3, zb), Vector3(1.3, 1.4, 0.3), 2)
	else:
		k.box(mat, Vector3(cx, 2.0, zb), Vector3(w, 4.0, 0.3), 2)
	k.box(mat, Vector3(cx, (4.0 + h) * 0.5, (zf + zb) * 0.5), Vector3(w, h - 4.0, SHOP_D), 2)
	# windows above, a cornice, the awning and the sign
	var st := DreamFacade.style_for(mat, fposmod(cx * 0.137, 1.0))
	fac.face(k, Vector3(x1, 0.0, zf - 0.15), Vector3(0, 0, -1), w, floors, h, st)
	fac.face(k, Vector3(x0, 0.0, zf), Vector3.LEFT, SHOP_D, floors, h, st, {"side": true})
	fac.face(k, Vector3(x1, 0.0, zb), Vector3.RIGHT, SHOP_D, floors, h, st, {"side": true})
	fac.fascia(k, Vector3(x1, 0.0, zf - 0.15), Vector3(0, 0, -1), w, wd)
	fac.awning(k, Vector3(cx, 3.3, zf - 0.32), Vector3(0, 0, -1), w - 0.9, 0.62, 1.55, AW_COLS[aw], not sname.begins_with("GOLD"))
	var sg := label(self, sname, Vector3(cx, 3.62, zf - 0.33), 72, Color(0.95, 0.85, 0.55), PI)
	sg.pixel_size = 0.005
	# inside, fitted out as the business it is (dream_fit.gd, build 107)
	DreamFit.fit(self, k, sname, x0, x1, zf, zb)
	k.box(lin, Vector3(cx, 3.55, zf + 0.17), Vector3(w - 0.6, 0.84, 0.03), 0)
	k.lamps.append([Vector3(cx, 3.4, zf + 6.0), Color(1.0, 0.82, 0.55), 8.0])

# ---------------------------------------------------------------- the wharf and the steamer
var ship: DreamShip
var sea: MeshInstance3D
func _docks() -> void:
	var k := kit()
	k.box("wharf", Vector3(4000, 0.1, 140), Vector3(200, 0.3, 20), 0)
	# (build 107) its face down into the water: piles, walings, tyres of rope to save the ships' sides
	k.box("wharf", Vector3(4000, -1.2, 149.4), Vector3(200, 2.4, 0.5), 0)
	k.box("wharf", Vector3(4000, 0.32, 149.7), Vector3(200, 0.2, 0.36), 2)
	k.box("wharf", Vector3(4000, -0.35, 149.85), Vector3(200, 0.3, 0.3), 0)
	for i in 41:
		var px := 3901.0 + i * 5.0
		if absf(px - 4030.0) > 3.4:
			k.cyl("log", Vector3(px, -3.4, 150.05), 0.24, 0.21, 3.95, 9, 0)
			k.cyl("enam_black", Vector3(px, 0.55, 150.05), 0.23, 0.05, 0.12, 9, 0)
	for i in 18:
		var bp := Vector3(3910.0 + i * 10.0, 0.25, 149.1)
		k.lathe(bp, Basis(), [[0.32, 0.0, "enam_black"], [0.32, 0.05, "enam_black"], [0.2, 0.1, "enam_black"], [0.17, 0.4, "enam_black"], [0.27, 0.5, "enam_black"], [0.29, 0.6, "enam_black"], [0.2, 0.68, "enam_black"], [0.0, 0.7, "enam_black"]], 14)
		k.shape(bp + Vector3(0, 0.35, 0), Vector3(0.5, 0.7, 0.5))
	# the pier, out over the water: decking on bearers on piles, a rail each side of it, a shelter at its end
	k.box("wharf", Vector3(4030, 0.15, 168.0), Vector3(6.0, 0.24, 36.0), 2)
	for sx: float in [-2.6, 2.6]:
		k.box("wharf", Vector3(4030 + sx, -0.1, 168.0), Vector3(0.25, 0.3, 36.0), 0)
		for z in range(152, 188, 6):
			k.cyl("log", Vector3(4030 + sx, -3.5, z), 0.25, 0.22, 4.75, 10, 2)
			k.cyl("enam_white", Vector3(4030 + sx, 1.25, z), 0.24, 0.05, 0.14, 10, 0)
			k.box("wharf", Vector3(4030, -0.3, z), Vector3(6.0, 0.24, 0.24), 0)
		for y: float in [0.75, 1.15]:
			DreamFacade._rod(k, Vector3(4030 + sx, y, 152), Vector3(4030 + sx, y, 186), 0.035, "enam_white", 6)
		k.shape(Vector3(4030 + sx, 0.8, 169.0), Vector3(0.1, 1.3, 34.0))
	DreamFacade._rod(k, Vector3(4027.4, 1.15, 185.8), Vector3(4032.6, 1.15, 185.8), 0.035, "enam_white", 6)
	k.shape(Vector3(4030, 0.8, 185.9), Vector3(5.4, 1.3, 0.1))
	for z: float in [180.5, 184.6]:
		for sx: float in [-1.9, 1.9]:
			k.cyl("enam_white", Vector3(4030 + sx, 0.27, z), 0.08, 0.07, 2.5, 8, 2)
			for e: float in [-1.0, 1.0]:
				DreamFacade._rod(k, Vector3(4030 + sx, 2.3, z), Vector3(4030 + sx + (0.0 if absf(sx) > 9.0 else -signf(sx) * 0.5), 2.75, z), 0.03, "enam_white", 5)
	k.cyl("enam_red", Vector3(4030, 2.75, 182.55), 3.6, 0.5, 1.3, 4, 0, Basis(Vector3.UP, PI * 0.25))
	k.cyl("enam_white", Vector3(4030, 4.05, 182.55), 0.5, 0.05, 0.6, 8, 0)
	# crates and barrels, Dutch's among them
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	for i in 14:
		var p := Vector3(4036.0 + rng.randf_range(-6, 14), 0.25, 132.0 + rng.randf_range(-4, 6))
		var yw := rng.randf() * 0.4
		var tp := k.pile("plank_v", Vector2(p.x, p.z), 0.25, Vector3(1.2, 1.0, 1.2), yw, 0.0, 2)
		# battens round it, so it's a packing case
		var bs := Basis(Vector3.UP, yw)
		var c := Vector3(p.x, tp - 0.5, p.z)
		for a in 4:
			var ba := bs * Basis(Vector3.UP, a * PI * 0.5)
			for y: float in [-0.43, 0.43]:
				k.box("plank", c + ba * Vector3(0, y, 0.61), Vector3(1.24, 0.13, 0.04), 0, ba)
			k.box("plank", c + ba * Vector3(-0.55, 0, 0.61), Vector3(0.13, 0.74, 0.04), 0, ba)
			k.box("plank", c + ba * Vector3(0, 0, 0.605), Vector3(1.2, 0.11, 0.03), 0, ba * Basis(Vector3.BACK, 0.6))
	# trunks and suitcases waiting to go aboard, by the gangway's foot
	for q in [[3986.2, 145.2, 0.95, 0.55, 0.5, "door_rail"], [3986.3, 146.1, 0.8, 0.45, 0.42, "enam_navy"], [3987.3, 145.5, 0.6, 0.6, 0.36, "hide"], [3986.4, 144.2, 1.0, 0.6, 0.55, "enam_green"]]:
		var c := Vector3(q[0], 0.25 + float(q[3]) * 0.5, q[1])
		k.box(q[5], c, Vector3(q[2], q[3], q[4]), 2)
		for e: float in [-0.3, 0.3]:
			k.box("oak", c + Vector3(float(q[2]) * e, 0, 0), Vector3(0.05, float(q[3]) + 0.02, float(q[4]) + 0.02), 0)
		for e: float in [-0.5, 0.5]:
			k.box("brass", c + Vector3(float(q[2]) * e, float(q[3]) * 0.5 - 0.03, 0), Vector3(0.03, 0.07, float(q[4]) + 0.03), 0)
		k.box("brass", c + Vector3(0, float(q[3]) * 0.18, float(q[4]) * 0.5), Vector3(0.1, 0.09, 0.03), 0)
	_commit(k, "Docks")
	ship = DreamShip.new()
	add_child(ship)
	ship.build()
	sea = DreamShip.make_sea()
	add_child(sea)

# ---------------------------------------------------------------- lamps, hydrants, benches, newsstands, posters
func _street_things() -> void:
	var k := kit()
	var n := 0
	for x in AVES:
		for z in range(-114, 120, 22):
			for sx in [-1.0, 1.0]:
				var p := Vector3(x + sx * (HALF - 0.6), 0.15, float(z))
				if absf(p.x - 4000.0) < 36.0 and absf(p.z) < 36.0:
					continue
				# (build 57) not in the middle of a crossing
				if STREETS.any(func(sz2): return absf(float(z) - float(sz2)) < HALF - 0.5):
					continue
				# (build 107) cast iron: a fluted foot, a ladder bar, a lantern of four panes under a cap
				k.lathe(p, Basis(), [[0.2, 0.0, "black"], [0.2, 0.12, "black"], [0.13, 0.2, "black"], [0.12, 0.7, "black"], [0.15, 0.76, "black"], [0.075, 0.86, "black"], [0.055, 3.2, "black"], [0.1, 3.3, "black"], [0.05, 3.38, "black"], [0.05, 3.56, "black"], [0.13, 3.62, "black"]], 10)
				k.shape(p + Vector3(0, 1.8, 0), Vector3(0.2, 3.6, 0.2))
				k.cyl("black", p + Vector3(-0.3, 3.24, 0), 0.018, 0.018, 0.6, 5, 0, Basis(Vector3.BACK, -PI * 0.5))
				k.cyl("warm", p + Vector3(0, 3.64, 0), 0.125, 0.19, 0.42, 4, 0, Basis(Vector3.UP, PI * 0.25))
				for q in 4:
					var qd := Vector3(cos(q * PI * 0.5 + PI * 0.25), 0, sin(q * PI * 0.5 + PI * 0.25))
					DreamFacade._rod(k, p + qd * 0.13 + Vector3(0, 3.62, 0), p + qd * 0.195 + Vector3(0, 4.07, 0), 0.013, "black", 4)
				k.cyl("black", p + Vector3(0, 4.06, 0), 0.25, 0.07, 0.2, 4, 0, Basis(Vector3.UP, PI * 0.25))
				k.lathe(p + Vector3(0, 4.26, 0), Basis(), [[0.07, 0.0, "black"], [0.03, 0.06, "black"], [0.05, 0.11, "black"], [0.0, 0.18, "black"]], 6)
				n += 1
				if n % 5 == 0:
					var l := OmniLight3D.new()
					l.light_color = Color(1.0, 0.8, 0.5)
					l.light_energy = 0.0
					l.omni_range = 9.0
					l.add_to_group("dream_lamp")
					add_child(l)
					l.position = p + Vector3(0, 3.8, 0)
	# (build 66) hydrants out at the kerb, where the fire wagons can reach them, and never in front of a door: they used to
	# stand against the fronts, one of them square in a shop's doorway (Ian: "fire hydrant in front of buildings"). Each
	# has its bonnet, its nut, two hose outlets with chained caps and a cast flange at the foot.
	hydrants.clear()
	for z in STREETS:
		for x0h in [3935.0, 3975.0, 4025.0, 4065.0]:
			var x: float = x0h
			for tries in 6:
				var clash := false
				for dsp: Vector2 in door_spots:
					if absf(dsp.y - (z - HALF)) < 1.0 and absf(dsp.x - x) < 1.6:
						clash = true
				if not clash:
					break
				x += 1.7
			var hp := Vector3(x, 0.15, z - HALF + 1.55)
			hydrants.append(Vector2(hp.x, hp.z))
			k.cyl("red", hp, 0.2, 0.2, 0.06, 12, 0)
			k.cyl("red", hp + Vector3(0, 0.06, 0), 0.14, 0.15, 0.56, 12, 2)
			k.cyl("red", hp + Vector3(0, 0.6, 0), 0.17, 0.17, 0.05, 12, 0)
			k.cyl("red", hp + Vector3(0, 0.65, 0), 0.15, 0.06, 0.15, 12, 0)
			k.cyl("metal_dk", hp + Vector3(0, 0.79, 0), 0.04, 0.04, 0.06, 5, 0)
			for sx in [-1.0, 1.0]:
				k.cyl("red", hp + Vector3(sx * 0.11, 0.42, 0), 0.055, 0.055, 0.12, 8, 0, Basis(Vector3.BACK, -sx * PI / 2))
				k.cyl("metal_dk", hp + Vector3(sx * 0.23, 0.42, 0), 0.062, 0.062, 0.035, 8, 0, Basis(Vector3.BACK, -sx * PI / 2))
				k.box("metal_dk", hp + Vector3(sx * 0.2, 0.33, 0.06), Vector3(0.015, 0.14, 0.015), 0)
	# newsstands, where Tommy's papers turn up (build 57: on the pavements at the plaza's corners and on the wharf,
	# not out in the crossings and the road)
	for p2 in [Vector3(3965.6, 0.15, -34.6), Vector3(4034.4, 0.15, 34.6), Vector3(4008.0, 0.25, 131.5), Vector3(4008.0, 0.15, -114.5)]:
		k.box("green_paint", p2 + Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 0.9), 2)
		k.box("green_paint", p2 + Vector3(0, 2.0, 0), Vector3(1.8, 0.12, 1.1), 0)
		# (build 57) the roof stands on a back board and two posts, instead of floating over the counter
		k.box("green_paint", p2 + Vector3(0, 1.6, -0.42), Vector3(1.6, 0.8, 0.06), 0)
		for sx2: float in [-0.76, 0.76]:
			k.box("green_paint", p2 + Vector3(sx2, 1.6, 0.4), Vector3(0.07, 0.8, 0.07), 0)
		k.box("paint_white", p2 + Vector3(0, 1.25, 0.46), Vector3(1.4, 0.06, 0.02), 0)
		for i in 3:
			k.box("cream", p2 + Vector3(-0.5 + i * 0.5, 1.22, 0.1), Vector3(0.4, 0.04, 0.5), 0, Basis(Vector3.RIGHT, -0.3))
	_commit(k, "StreetThings")
	# bill posters (build 57): pasted on two advertising pillars at the plaza's corners, each poster sized to fit its
	# words; they used to be bare boards standing out on the plaza's walk with the words running off their edges
	var posters := ["CHAPLIN in\nTHE PILGRIM\nat the ORPHEUM", "MERIDIAN ATOMICS?\nNEVER HEARD OF IT", "DANCE TONIGHT\nTHE BLUE HERON\n(ask Sal)",
		"VOTE KELLERMAN\nFOR MAYOR", "SEE THE SEA\nAboard the\nS.S. CONSTANCE", "LOST: A GIRL'S\nMUSIC BOX\nREWARD\nPell & Daughter"]
	var pk := kit()
	var faces := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
	var font: Font = ThemeDB.fallback_font
	for ci in 2:
		var c := Vector3(4033.8, 0.2, -33.8) if ci == 0 else Vector3(3966.2, 0.2, 33.8)
		pk.box("green_paint", c + Vector3(0, 1.7, 0), Vector3(1.6, 3.4, 1.6), 2)
		pk.box("green_paint", c + Vector3(0, 0.12, 0), Vector3(1.8, 0.24, 1.8), 0)
		pk.box("green_paint", c + Vector3(0, 3.48, 0), Vector3(1.85, 0.16, 1.85), 0)
		pk.cyl("green_paint", c + Vector3(0, 3.56, 0), 0.85, 0.1, 0.6, 8, 0)
		for fi in 3:
			var text: String = posters[ci * 3 + fi]
			var fn: Vector3 = faces[(fi + (1 if ci == 0 else 3)) % 4]
			var yaw := atan2(fn.x, fn.z)
			pk.box("paint_white", c + Vector3(0, 1.95, 0) + fn * 0.805, Vector3(1.45 if fn.z != 0.0 else 0.02, 1.75, 0.02 if fn.z != 0.0 else 1.45), 0)
			# the biggest size that fits 1.3 m wide and 1.55 tall, with a little to spare (drawn at half the pixel size and twice the font size: crisper)
			var fs := 48
			while fs > 12:
				var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs) * 0.0065
				if sz.x <= 1.3 and sz.y <= 1.55:
					break
				fs -= 2
			var l2 := label(self, text, c + Vector3(0, 1.95, 0) + fn * 0.83, fs * 2, Color(0.25, 0.18, 0.12), yaw)
			l2.pixel_size = 0.003
			l2.outline_size = 0
			l2.visibility_range_end = 40.0
	_commit(pk, "PosterPillars")

# ---------------------------------------------------------------- motorcars round the plaza, the tram up and down
func _vehicles() -> void:
	var cols := [Color(0.05, 0.05, 0.05), Color(0.12, 0.14, 0.22), Color(0.25, 0.08, 0.08), Color(0.05, 0.05, 0.05), Color(0.16, 0.2, 0.14)]
	# parked along the kerbs
	var spots := [Vector3(3962.8, 0, -60), Vector3(4037.2, 0, -96), Vector3(3957.2, 0, 60), Vector3(4042.8, 0, 98), Vector3(3997.2, 0, 100), Vector3(4042.8, 0, -20)]
	for i in spots.size():
		var c := _car(cols[i % cols.size()])
		c.position = spots[i]
		c.rotation.y = 0.0 if i % 2 == 0 else PI
	# three driving round the plaza
	for i in 3:
		var c2 := _car(cols[(i + 2) % cols.size()])
		cars.append([c2, i / 3.0, 0.012 + i * 0.002])
	tram = _tram("FOUNDERS AVE · STATION")
	tram.position = Vector3(4000, 0, -82)
	tram2 = _tram("FOUNDERS AVE · HARBOR")
	tram2.position = Vector3(4000, 0, 83)

# (build 59) a 1920s motor car, in the shape of the Ford sedans that filled every street: a tall closed body on a
# chassis, sweeping mudguards over spoked wooden wheels, running boards, the brass radiator and headlamps, a spare
# wheel on the back and somebody at the wheel. One merged mesh, its body in its own paint.
func _car(col: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var k := kit()
	# chassis, running boards, bonnet, scuttle
	k.box("rubber", Vector3(0, 0.55, 0), Vector3(1.0, 0.16, 3.6), 0)
	for sx: float in [-1.0, 1.0]:
		k.box("rubber", Vector3(sx * 0.78, 0.42, 0), Vector3(0.34, 0.04, 1.7), 0)
		# the mudguards: a slope down to the running board front and back, a curve over each wheel
		for e: float in [-1.0, 1.0]:
			k.box("black", Vector3(sx * 0.8, 0.9, e * 1.25), Vector3(0.32, 0.04, 0.6), 0)
			k.box("black", Vector3(sx * 0.8, 0.78, e * 1.62), Vector3(0.32, 0.04, 0.35), 0, Basis(Vector3.RIGHT, e * 0.7))
			k.box("black", Vector3(sx * 0.8, 0.68, e * 0.9), Vector3(0.32, 0.04, 0.5), 0, Basis(Vector3.RIGHT, -e * 0.55))
			DreamLife.spoked_wheel(k, "rubber", "rubber", Vector3(sx * 0.8, 0.4, e * 1.25), 0.4, Basis(), 12, 0.1)
	k.box("black", Vector3(0, 0.95, 1.15), Vector3(0.95, 0.5, 1.0), 0)
	k.box("black", Vector3(0, 1.22, 1.15), Vector3(0.7, 0.06, 1.0), 0)
	# the radiator: brass shell, dark core, a cap
	k.box("brass", Vector3(0, 1.0, 1.7), Vector3(0.75, 0.68, 0.1), 0)
	k.box("rubber", Vector3(0, 0.98, 1.76), Vector3(0.6, 0.52, 0.02), 0)
	k.cyl("brass", Vector3(0, 1.34, 1.7), 0.05, 0.05, 0.08, 6, 0)
	for sx: float in [-1.0, 1.0]:
		k.cyl("brass", Vector3(sx * 0.55, 1.02, 1.72), 0.12, 0.12, 0.14, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
		k.cyl("glass", Vector3(sx * 0.55, 1.02, 1.86), 0.09, 0.09, 0.01, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
	# the body: tall, square, windows all round, a flat roof with a little overhang
	k.box("black", Vector3(0, 1.0, -0.45), Vector3(1.4, 0.7, 2.1), 0)
	for sx: float in [-1.0, 1.0]:
		k.box("black", Vector3(sx * 0.68, 1.68, -0.45), Vector3(0.06, 0.66, 2.1), 0)
		for wz: float in [0.15, -0.6, -1.25]:
			k.box("glass", Vector3(sx * 0.71, 1.72, wz), Vector3(0.02, 0.48, 0.55), 0)
		k.box("brass", Vector3(sx * 0.72, 1.15, 0.4), Vector3(0.02, 0.03, 0.12), 0)
	k.box("glass", Vector3(0, 1.72, 0.62), Vector3(1.25, 0.55, 0.03), 0)
	k.box("black", Vector3(0, 1.72, 0.64), Vector3(1.4, 0.06, 0.05), 0)
	k.box("glass", Vector3(0, 1.72, -1.52), Vector3(0.6, 0.35, 0.03), 0)
	k.box("rubber", Vector3(0, 2.05, -0.42), Vector3(1.48, 0.07, 2.3), 0)
	# the spare on the back, the tail lamp
	DreamLife.spoked_wheel(k, "rubber", "rubber", Vector3(0, 1.0, -1.62), 0.38, Basis(Vector3.UP, PI * 0.5), 12, 0.1)
	k.box("brass", Vector3(0.6, 0.75, -1.58), Vector3(0.08, 0.1, 0.06), 0)
	# (build 62) the seat, and the wheel on its column; the cars that drive get a real driver (DreamLife._car_driver),
	# the parked ones stand empty
	k.box("rubber", Vector3(0, 0.88, -0.2), Vector3(1.2, 0.2, 0.5), 0)
	k.box("rubber", Vector3(0, 1.22, -0.48), Vector3(1.2, 0.5, 0.1), 0)
	k.cyl("rubber", Vector3(0.32, 1.32, 0.38), 0.17, 0.17, 0.03, 12, 0, Basis(Vector3.RIGHT, 1.0))
	k.pole("rubber", Vector3(0.32, 1.32, 0.38), Vector3(0.32, 0.8, 0.75), 0.02)
	k.commit(n)
	# its own paint, for the body
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == "M_black":
			var m := StandardMaterial3D.new()
			m.albedo_color = col
			m.roughness = 0.25
			m.metallic = 0.4
			(mi as MeshInstance3D).material_override = m
		# a car is small: nothing of it past the haze
		(mi as MeshInstance3D).visibility_range_end = 85.0
	return n

# (build 59) a real 1920s streetcar, not a green box (Ian: "the tram is a plain green box"): a double-ended car on two
# trucks, panelled green below a cream belt with the company's name and fleet number in gold, a row of drop sash
# windows with posts between, an arched roof with a raised clerestory along the middle and its little windows,
# vestibules at both ends with three-pane fronts, a headlamp, a lifeguard grille and a step, the destination box over
# the front, advertisement cards along the letterboard, the trolley pole up to the wire. All of it one merged mesh
# per paint (a handful of draws), with a few passengers' heads and shoulders in the windows.
func _tram(dest: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var k := kit()
	var L := 9.0          # the saloon between the vestibules
	var W := 2.4
	# the trucks: side frames, springs and four wheels each
	for tz: float in [-3.1, 3.1]:
		for sx: float in [-1.0, 1.0]:
			k.box("black", Vector3(sx * 0.82, 0.42, tz), Vector3(0.12, 0.22, 2.2), 0)
			k.box("metal_dk", Vector3(sx * 0.82, 0.62, tz), Vector3(0.16, 0.12, 1.0), 0)
			for wz: float in [-0.72, 0.72]:
				k.cyl("metal_dk", Vector3(sx * 0.76, 0.36, tz + wz), 0.36, 0.36, 0.1, 14, 0, Basis(Vector3.BACK, PI * 0.5))
				k.cyl("metal_dk", Vector3(sx * 0.66, 0.36, tz + wz), 0.39, 0.39, 0.03, 14, 0, Basis(Vector3.BACK, PI * 0.5))
		k.box("black", Vector3(0, 0.62, tz), Vector3(1.7, 0.14, 0.3), 0)
	# the floor and the underframe, the motor and the air tank between the trucks
	k.box("black", Vector3(0, 0.82, 0), Vector3(W - 0.1, 0.16, L + 2.8), 0)
	k.box("metal_dk", Vector3(0.4, 0.55, 0), Vector3(0.7, 0.4, 1.6), 0)
	k.cyl("metal_dk", Vector3(-0.5, 0.55, -0.8), 0.22, 0.22, 1.6, 10, 0, Basis(Vector3.RIGHT, PI * 0.5))
	# the saloon: panelled dash, cream belt rail, windows with posts, letterboard
	var hl := L * 0.5
	for sx: float in [-1.0, 1.0]:
		var x := sx * W * 0.5
		k.box("green_paint", Vector3(x, 1.3, 0), Vector3(0.08, 0.84, L), 0)
		# beading round the panels
		for pz in range(-4, 5):
			k.box("brass", Vector3(x + sx * 0.045, 1.3, pz * 1.0), Vector3(0.012, 0.7, 0.03), 0)
		k.box("cream", Vector3(x + sx * 0.01, 1.76, 0), Vector3(0.1, 0.1, L + 0.05), 0)
		k.box("cream", Vector3(x, 0.92, 0), Vector3(0.1, 0.06, L + 0.05), 0)
		# eight windows a side, every other one with its lower sash down for the warm day
		for wi in 8:
			var wz := -hl + 0.6 + wi * (L - 1.2) / 7.0
			k.box("green_paint", Vector3(x, 2.25, wz - 0.56), Vector3(0.08, 0.9, 0.1), 0)
			k.box("glass", Vector3(x, 2.48 if wi % 2 == 0 else 2.2, wz), Vector3(0.03, 0.42 if wi % 2 == 0 else 0.84, 1.0), 0)
			k.box("green_paint", Vector3(x + sx * 0.01, 2.27, wz), Vector3(0.05, 0.04, 1.02), 0)
		k.box("green_paint", Vector3(x, 2.25, hl - 0.05), Vector3(0.08, 0.9, 0.1), 0)
		k.box("cream", Vector3(x, 2.82, 0), Vector3(0.1, 0.26, L + 0.05), 0)
	# the arched roof, the clerestory along its middle with its little tilted windows, the trolley plank
	for r in 4:
		var a := (r - 1.5) * 0.32
		k.box("cream", Vector3(sin(a) * 0.95, 3.03 + cos(a) * 0.1 - absf(a) * 0.22, 0), Vector3(0.64, 0.06, L + 2.5), 0, Basis(Vector3.BACK, -a))
	k.box("cream", Vector3(0, 3.27, 0), Vector3(1.1, 0.32, L - 0.6), 0)
	k.box("green_paint", Vector3(0, 3.45, 0), Vector3(1.25, 0.05, L - 0.4), 0)
	for sx: float in [-1.0, 1.0]:
		for ci in 10:
			k.box("glass", Vector3(sx * 0.56, 3.27, -hl + 0.8 + ci * 0.82), Vector3(0.02, 0.18, 0.55), 0)
	k.box("black", Vector3(0, 3.52, 0), Vector3(0.5, 0.06, 3.4), 0)
	# the vestibules at both ends: tapered sides, three-pane front, headlamp, destination box, lifeguard, step
	for e: float in [-1.0, 1.0]:
		var ez := e * (hl + 0.7)
		k.box("green_paint", Vector3(0, 1.3, e * (hl + 1.35)), Vector3(W - 0.5, 0.84, 0.08), 0)
		for sx: float in [-1.0, 1.0]:
			k.box("green_paint", Vector3(sx * (W * 0.5 - 0.1), 1.3, ez), Vector3(0.08, 0.84, 1.3), 0, Basis(Vector3.UP, -sx * e * 0.18))
			k.box("green_paint", Vector3(sx * (W * 0.5 - 0.12), 2.25, ez + e * 0.6), Vector3(0.08, 0.9, 0.08), 0)
			# the doors: folding, half glass
			k.box("green_paint", Vector3(sx * (W * 0.5 - 0.08), 1.6, ez - e * 0.15), Vector3(0.05, 1.5, 0.7), 0)
			k.box("glass", Vector3(sx * (W * 0.5 - 0.03), 2.0, ez - e * 0.15), Vector3(0.02, 0.6, 0.55), 0)
			k.box("black", Vector3(sx * (W * 0.5 - 0.1), 0.62, ez - e * 0.15), Vector3(0.35, 0.05, 0.6), 0)
		for pi in 3:
			var px := (pi - 1) * 0.62
			k.box("glass", Vector3(px, 2.3, e * (hl + 1.36)), Vector3(0.56, 0.8, 0.03), 0, Basis(Vector3.UP, (pi - 1) * -e * 0.2))
			k.box("green_paint", Vector3(px + 0.31, 2.3, e * (hl + 1.36)), Vector3(0.06, 0.9, 0.06), 0)
		k.box("cream", Vector3(0, 1.76, e * (hl + 1.38)), Vector3(W - 0.5, 0.1, 0.08), 0)
		k.box("cream", Vector3(0, 2.82, e * (hl + 1.3)), Vector3(W - 0.4, 0.26, 0.2), 0)
		# headlamp on the dash, a bell gong, a lifeguard of slats, the coupler
		k.cyl("brass", Vector3(0, 1.38, e * (hl + 1.4)), 0.16, 0.16, 0.18, 10, 0, Basis(Vector3.RIGHT, e * PI * 0.5))
		k.cyl("cream", Vector3(0, 1.38, e * (hl + 1.5)), 0.12, 0.12, 0.02, 10, 0, Basis(Vector3.RIGHT, e * PI * 0.5))
		for si in 6:
			k.box("black", Vector3(-0.85 + si * 0.34, 0.38, e * (hl + 1.6)), Vector3(0.05, 0.05, 0.5), 0)
		k.box("black", Vector3(0, 0.38, e * (hl + 1.85)), Vector3(1.9, 0.08, 0.06), 0)
		k.box("metal_dk", Vector3(0, 0.75, e * (hl + 1.6)), Vector3(0.18, 0.14, 0.4), 0)
		# the destination box over the front windows
		k.box("black", Vector3(0, 3.1, e * (hl + 1.25)), Vector3(1.6, 0.36, 0.3), 0)
		# the motorman's controller and brake staff, by the front window
		k.box("metal_dk", Vector3(-0.55, 1.4, e * (hl + 1.05)), Vector3(0.3, 0.9, 0.3), 0)
		k.pole("brass", Vector3(0.5, 0.95, e * (hl + 1.1)), Vector3(0.5, 1.9, e * (hl + 1.1)), 0.025)
	# the trolley pole, sprung on its base, up and back to the wire at six metres
	k.box("metal_dk", Vector3(0, 3.6, -1.2), Vector3(0.4, 0.15, 0.5), 0)
	k.pole("metal_dk", Vector3(0, 3.66, -1.2), Vector3(0, 5.95, 3.6), 0.035)
	k.cyl("brass", Vector3(-0.07, 5.95, 3.6), 0.07, 0.07, 0.14, 8, 0, Basis(Vector3.BACK, PI * 0.5))
	# a few people riding: heads and shoulders against the windows
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(dest)
	for pi in 9:
		var pz := -hl + 0.8 + rr.randi_range(0, 7) * (L - 1.2) / 7.0
		var px := (1.0 if pi % 2 == 0 else -1.0) * 0.75
		k.box("black", Vector3(px, 1.95, pz), Vector3(0.45, 0.45, 0.3), 0)
		k.box("cream", Vector3(px, 2.32, pz), Vector3(0.2, 0.24, 0.2), 0)
		k.box("black", Vector3(px, 2.48, pz), Vector3(0.3, 0.06, 0.3), 0)
	k.commit(n)
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = 150.0
	# the lettering: the line's name in the destination boxes, the company and number on the belt, advertising cards
	var fleet := 100 + (absi(hash(dest)) % 80)
	for e: float in [-1.0, 1.0]:
		var dl := label(n, dest, Vector3(0, 3.1, e * (hl + 1.41)), 30, Color(0.98, 0.95, 0.8), 0.0 if e > 0.0 else PI)
		dl.pixel_size = 0.004
	const ADS := ["MERIDIAN GAZETTE  2 CENTS", "BOLAND'S BREAD  FRESH DAILY", "SEE THE HARBOR BY EXCURSION BOAT", "DR. PALMER'S TONIC FOR NERVES"]
	for sx: float in [-1.0, 1.0]:
		var cl := label(n, "MERIDIAN CITY RAILWAY", Vector3(sx * (W * 0.5 + 0.05), 1.38, 0), 34, Color(0.92, 0.76, 0.36), sx * PI * 0.5)
		cl.pixel_size = 0.0045
		cl.visibility_range_end = 35.0
		var ad := label(n, ADS[(fleet + int(sx + 1.0)) % ADS.size()], Vector3(sx * (W * 0.5 + 0.06), 2.82, 0), 26, Color(0.25, 0.15, 0.1), sx * PI * 0.5)
		ad.pixel_size = 0.0045
		ad.outline_size = 0
		ad.visibility_range_end = 30.0
	# you can't walk through it
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 3.4, 11.8)
	cs.shape = bs
	cs.position.y = 1.7
	sb.add_child(cs)
	n.add_child(sb)
	return n

# (build 59) the overhead: a trolley wire down each tram line at six metres, held on span wires between iron poles
# at the kerbs, so the trolley poles have something to run on
func _overhead() -> void:
	var k := kit()
	for zc: float in [-83.0, 83.0]:
		k.box("metal_dk", Vector3(4000, 6.0, zc), Vector3(0.025, 0.025, 78), 0)
		for i in 5:
			var z := zc - 36.0 + i * 18.0
			# (build 107: at the kerb. They stood a metre inside the buildings: one of them in the Blue Heron)
			for sx: float in [-1.0, 1.0]:
				k.cyl("green_paint", Vector3(4000 + sx * 5.35, 0.0, z), 0.09, 0.07, 7.0, 8, 2)
				k.cyl("green_paint", Vector3(4000 + sx * 5.35, 6.9, z), 0.12, 0.03, 0.4, 8, 0)
			k.box("metal_dk", Vector3(4000, 6.15, z), Vector3(10.7, 0.02, 0.02), 0)
	_commit(k, "Overhead")

# ---------------------------------------------------------------- the edge: walls you can't see, and past them pieces
# of the city hanging in white nothing, turning slowly
func _edge() -> void:
	var sb := StaticBody3D.new()
	add_child(sb)
	for w in [[Vector3(4000, 20, -192), Vector3(360, 60, 2)], [Vector3(4000, 20, 192), Vector3(360, 60, 2)],
			[Vector3(3836, 20, 0), Vector3(2, 60, 390)], [Vector3(4164, 20, 0), Vector3(2, 60, 390)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = w[1]
		cs.shape = bs
		cs.position = w[0]
		sb.add_child(cs)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	# (build 107) the pieces the city frays into: each a real piece of it, a storey or two of somebody's front with its
	# windows still in, hung out past the edge where the fog begins. They turn about the city, slowly; they used to be bare
	# boxes, and turned about the middle of the world, four kilometres off, which threw them out of sight in a minute
	var k := kit()
	k.cell = 0.0
	var ff := DreamFacade.new()
	for i in 22:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(205.0, 270.0)
		var p := Vector3(cos(a) * rr, rng.randf_range(-6.0, 34.0), sin(a) * rr)
		var mat: String = ["brick", "brick_tan", "ashlar", "stucco", "brick_dark", "ashlar_brown"][rng.randi() % 6]
		var fw := rng.randf_range(4.0, 9.0)
		var fl := rng.randi_range(1, 3)
		var h := fl * 4.0 + 0.6
		var t := Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z) + rng.randf_range(-0.7, 0.7)) * Basis(Vector3(rng.randf_range(-1, 1), 0.2, rng.randf_range(-1, 1)).normalized(), rng.randf_range(-0.5, 0.5)), p)
		var was := {}
		for m in k.st:
			was[m] = (k.st[m] as Frontier.KitBuf).v.size()
		var fw0 := [ff.plain.v.size(), ff.cut.v.size()]
		k.box(mat, Vector3(0, h * 0.5, -1.5), Vector3(fw, h, 3.0), 0)
		# (its broken end: courses missing by steps)
		for q in 5:
			k.box(mat, Vector3(fw * 0.5 + 0.3 - q * 0.05, h * (q + 0.5) / 5.0, -1.4 - rng.randf() * 0.4), Vector3(rng.randf_range(0.2, 1.4), h / 5.0, 2.2), 0)
		ff.face(k, Vector3(-fw * 0.5, 0, 0), Vector3(0, 0, 1), fw, fl, h, DreamFacade.style_for(mat, rng.randf()), {"from": 0})
		for m in k.st:
			var kb: Frontier.KitBuf = k.st[m]
			for vi in range(int(was.get(m, 0)), kb.v.size()):
				kb.v[vi] = t * kb.v[vi]
				kb.n[vi] = t.basis * kb.n[vi]
		for e in 2:
			var bf: DreamFacade.Buf = [ff.plain, ff.cut][e]
			for vi in range(fw0[e], bf.v.size()):
				bf.v[vi] = t * bf.v[vi]
				bf.n[vi] = t.basis * bf.n[vi]
	var fr := _commit(k, "Fragments")
	fr.position = Vector3(4000, 0, 0)
	ff.commit(fr, "FragmentFronts")
	for g in fr.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frags.append(fr)
	_edge_rows()

# (build 59) Ian: "borders and boundaries and walls where necessary". Past the outer avenues the cross streets used to
# run out onto bare grey ground and stop at an invisible wall. Now a row of buildings stands along the far side of each
# outer avenue, as the blocks do, so every street ends at a T against shopfronts and tenements, and the walls you can't
# walk through are walls you can see. Their backs are lost in the fog where the city frays into pieces.
func _edge_rows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	var k := kit()
	fac = DreamFacade.new()
	# down the far side of the two outer avenues, fronts facing back into the city
	for side: float in [-1.0, 1.0]:
		_edge_run(k, rng, false, 4000.0 + side * 126.0, -side, -127.0, 127.0, 22.0)
	# across the north ends of the avenues either side of the station, and the south ends either side of the wharf:
	# warehouses and goods sheds, so no avenue runs on out into nothing
	_edge_run(k, rng, true, -126.0, 1.0, 3836.0, 3950.0, 30.0)
	_edge_run(k, rng, true, -126.0, 1.0, 4050.0, 4164.0, 30.0)
	_edge_run(k, rng, true, 126.0, -1.0, 3836.0, 3898.0, 24.0)
	_edge_run(k, rng, true, 126.0, -1.0, 4102.0, 4164.0, 24.0)
	var er := _commit(k, "EdgeRows")
	fac.commit(er, "EdgeFronts")
	# (build 78) the rows out past the avenues throw their shade on streets nobody walks: no sun shadows from them
	for g in er.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# a run of buildings with their fronts on the line f (z = f if along_x, else x = f), facing out (+1 or -1 along the
# other axis), from a0 to a1 along the line
func _edge_run(k: Frontier.Kit, rng: RandomNumberGenerator, along_x: bool, f: float, out: float, a0: float, a1: float, depth: float) -> void:
	var a := a0
	while a < a1:
		var w := minf(rng.randf_range(9.0, 15.0), a1 - a)
		if w < 3.0:
			break
		var floors := rng.randi_range(3, 6)
		var h := floors * 4.0 + 0.6
		var ca := a + w * 0.5
		var mat: String = FACADES[rng.randi() % FACADES.size()]
		# p(d, s, y): a point d out from the front line, s along it, at height y; v(dd, ds, dy): a size the same way
		if mat == "ashlar":
			mat = ["ashlar", "ashlar_brown", "ashlar_grey"][rng.randi() % 3]
		elif mat == "stucco":
			mat = ["stucco", "stucco_rose", "stucco_grey"][rng.randi() % 3]
		var p := func(d: float, s2: float, y: float) -> Vector3: return Vector3(s2, y, f + d) if along_x else Vector3(f + d, y, s2)
		var v := func(dd: float, ds: float, dy: float) -> Vector3: return Vector3(ds, dy, dd) if along_x else Vector3(dd, dy, ds)
		k.box(mat, p.call(-out * depth * 0.5, ca, h * 0.5 + 0.15), v.call(depth, w - 0.1, h), 2)
		# (build 107) dressed as the blocks are
		var n := Vector3(0, 0, out) if along_x else Vector3(out, 0, 0)
		var left := (a if out > 0.0 else a + w) if along_x else (a + w if out > 0.0 else a)
		var O: Vector3 = p.call(0.0, left, 0.15)
		var hv := fposmod(sin(ca * 12.9898 + f * 78.233) * 43758.5453, 1.0)
		var st := DreamFacade.style_for(mat, hv)
		fac.face(k, O, n, w, floors, h, st)
		var sp: Array = SHOP_PAINT[int(hv * 97.0) % SHOP_PAINT.size()]
		fac.shopfront(k, O - Vector3(0, 0.15, 0), n, w, w * 0.78, st, sp[0], sp[1])
		var aw: String = AWNINGS[rng.randi() % AWNINGS.size()]
		# the ends of the run, where you see round them
		if a <= a0 + 0.01 or a + w >= a1 - 0.01:
			for e: float in [-1.0, 1.0]:
				if (e < 0.0 and a > a0 + 0.01) or (e > 0.0 and a + w < a1 - 0.01):
					continue
				var nn := Vector3(e, 0, 0) if along_x else Vector3(0, 0, e)
				var c0: Vector3 = p.call(0.0, a + w - 0.05 if e > 0.0 else a + 0.05, 0.15)
				var c1: Vector3 = p.call(-out * depth, a + w - 0.05 if e > 0.0 else a + 0.05, 0.15)
				var tt_ := Vector3.UP.cross(nn)
				fac.face(k, c0 if (c1 - c0).dot(tt_) > 0.0 else c1, nn, depth, floors, h, st, {"side": true, "from": 0})
		if hv < 0.7:
			fac.awning(k, p.call(out * 0.2, ca, 3.3), n, w - 0.9, 0.62, 1.45, AW_COLS[aw], hv < 0.5)
		a += w

# ---------------------------------------------------------------- the places the story needs
const PTS := [["dr_train", 4006.0, -176.0, 0.1], ["dr_heron", 3972.0, 59.2, 0.2], ["dr_gin", 4040.0, 134.0, 0.25], ["dr_tower", 4000.0, 4.9, 0.2],
	["dr_tower_foot", 4000.0, 6.4, 0.2], ["dr_tower_top", 4000.0, 5.2, TOWER_TOP], ["dr_tower_down", 3998.0, 5.1, TOWER_TOP], ["dr_addie", 4003.0, 5.0, TOWER_TOP],
	["dr_seam", 4050.0, -71.0, EX_TOP + 0.65], ["dr_heron_in", 3972.0, 62.3, 0.2], ["dr_wake", 4000.0, -168.0, 0.1],
	["dr_heron_out", 3972.0, 60.9, 0.2], ["dr_heron_back", 3972.0, 58.4, 0.2]]
func _points() -> void:
	var pts: Array = Game.W.get_or_add("points", [])
	var have := {}
	for p in pts:
		have[String(p.get("id", ""))] = true
	for p2 in PTS:
		if have.has(String(p2[0])):
			continue
		var pt := {"id": p2[0], "x": p2[1], "z": p2[2], "y": p2[3], "r": 1.8}
		if String(p2[0]) in ["dr_tower_top", "dr_tower_foot", "dr_heron_in", "dr_heron_back"]:
			pt["yaw"] = 0.0 if p2[0] == "dr_heron_back" else PI
			pt["r"] = 0.01
		pts.append(pt)
	# Addie, up on the gallery: the girl on the plaza is her too, but up here is where she waits for you at the end
	addie_top = Humanoid.person({"fem": true, "body": "#e8c858", "skin": "#e0b8a0"}, hash("addie"), "")
	addie_top.scale = Vector3.ONE * 0.78
	add_child(addie_top)
	addie_top.position = Vector3(4003.4, TOWER_TOP, 5.0)
	addie_top.rotation.y = PI * 0.85
	var ap := addie_top.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap:
		ap.play("Idle")
	addie_top.visible = Game.flags.get("dream_stuck", false)

# ---------------------------------------------------------------- a faint film over it all: grain and a vignette
func _grain() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	grain = ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float dark = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment(){
	float g = h(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 24.0)) - 0.5;
	vec2 c = UV - 0.5;
	float v = smoothstep(0.35, 0.85, length(c * vec2(1.0, 1.25)));
	COLOR = vec4(mix(vec3(0.35, 0.24, 0.12), vec3(0.2, 0.0, 0.02), dark), 0.0);
	COLOR.a = abs(g) * 0.05 + v * (0.2 + dark * 0.3);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	grain.material = m
	layer.add_child(grain)

# ---------------------------------------------------------------- the day going on
func _process(d: float) -> void:
	tt += d
	_doors_tick(d)
	_board_tick(d)
	_sail_tick(d)
	_harbour_tick(d)
	# the clouds move on, a touch every half second
	sky_drift += d * 0.007
	sky_t += d
	if sky_mat and sky_t > 0.5:
		sky_t = 0.0
		sky_mat.set_shader_parameter("drift", sky_drift)
	if not stuck:
		for c in cars:
			c[1] = fmod(float(c[1]) + d * float(c[2]), 1.0)
			var p := _plaza_loop(float(c[1]))
			var q := _plaza_loop(fmod(float(c[1]) + 0.004, 1.0))
			# they wait for you to cross
			if Game.player and (Game.player.global_position - q).length() < 3.2:
				c[1] = fmod(float(c[1]) - d * float(c[2]), 1.0)
				continue
			(c[0] as Node3D).position = p
			(c[0] as Node3D).rotation.y = atan2(q.x - p.x, q.z - p.z)
		# (build 57) two trams, each on its own line between a crossing by the plaza and the far end, ringing the bell
		# at each end; never through the plaza, or the clock tower
		tram_t += d
		for tr in [[tram, -82.0, 0.0], [tram2, 83.0, 2.2]]:
			var tz: float = float(tr[1]) - 30.0 * cos(tram_t * 0.07 + float(tr[2]))
			var tn: Node3D = tr[0]
			var near_you: bool = Game.player != null and absf(Game.player.global_position.x - 4000.0) < 2.6 and absf(Game.player.global_position.z - tz) < 9.0
			if not near_you:
				tn.position.z = tz
			# at the ends of the line, the bell
			var sp := sin(tram_t * 0.07 + float(tr[2]))
			if signf(sp) != signf(sin((tram_t - d) * 0.07 + float(tr[2]))) and Game.player and Game.player.global_position.distance_to(tn.position) < 60.0:
				Sfx.play_at("d_tram_bell", tn.position + Vector3.UP * 3.0, -6.0)
	if seam:
		seam.scale.x = 1.0 + 0.15 * sin(tt * 2.3)
		(seam.material_override as StandardMaterial3D).emission_energy_multiplier = (2.5 if not stuck else 5.0) + 0.8 * sin(tt * 5.0)
	# the last train on the board, once Nick remembers it
	if int(tt * 2.0) != int((tt - d) * 2.0):
		var r4 := get_node_or_null("Board/Row4") as Label3D
		if r4:
			r4.text = "11:52   NOWHERE              " + ("ON TIME" if Game.flags.get("nick_remembers", false) and not stuck else ("STOPPED" if stuck else "------"))

	for f in frags:
		(f as Node3D).rotation.y = tt * 0.004
	if stuck:
		_stuck_tick(d)

# (build 59) the shop doors open as you come up to them and close behind you, a bell over each
var door_i := 0
func _doors_tick(d: float) -> void:
	if Game.player == null or shop_doors.is_empty():
		return
	var pp: Vector3 = Game.player.global_position
	# look at a few doors a frame; the ones nearby every frame
	for n in 6:
		door_i = (door_i + 1) % shop_doors.size()
		var sd: ShopDoor = shop_doors[door_i]
		sd.near = sd.global_position.distance_squared_to(pp) < 900.0
	for sd: ShopDoor in shop_doors:
		if sd.near:
			sd.tick(d, pp, not stuck)

func _plaza_loop(t: float) -> Vector3:
	# a lane two metres in from the middle of the streets round the plaza, anticlockwise
	var x0 := 3962.0
	var x1 := 4038.0
	var z0 := -38.0
	var z1 := 38.0
	var per := 2.0 * ((x1 - x0) + (z1 - z0))
	var s := t * per
	if s < x1 - x0:
		return Vector3(x0 + s, 0, z0)
	s -= x1 - x0
	if s < z1 - z0:
		return Vector3(x1, 0, z0 + s)
	s -= z1 - z0
	if s < x1 - x0:
		return Vector3(x1 - s, 0, z1)
	s -= x1 - x0
	return Vector3(x0, 0, z1 - s)

# ---------------------------------------------------------------- (build 107) The Noon Boat: the sleepers you've named go
# aboard, and at noon she sails
const BOARD := {"nb_feld": ["dr_folk4", 13.0, -1.6, 0.6], "nb_kowalski": ["dr_folk1", 15.6, 1.2, -2.0], "nb_duchamp": ["dr_folk5", 14.8, -5.0, 3.1], "nb_quint": ["dr_folk22", 18.6, -4.6, 2.6],
	"nb_abbott": ["dr_folk15", 5.0, -5.2, 3.1], "nb_haskins": ["dr_folk16", 8.6, -5.2, 2.9], "nb_lindqvist": ["dr_folk9", -11.0, -5.0, 3.14], "nb_birch": ["dr_folk27", 19.6, 3.6, 0.2],
	"nb_hester": ["hester_gold", 11.4, -5.1, -2.9], "nb_bright": ["bright", 20.2, -1.6, 1.4], "nb_sam": ["sam", 15.2, 4.6, 0.0]}
var aboard := {}
var board_t := 0.0
func npc(id: String) -> Node3D:
	for n in main.npcs:
		if is_instance_valid(n) and String(n.id) == id:
			return n
	return null

# those you've told, once you're not watching them go, are on her deck when you get there. Their place in the city's own
# list of people moves with them (main.relocate_npc): people come and go with the block they live on, and somebody only
# carried to the ship was unloaded with their old street, and turned up back in it.
var moved := {}
func _board_tick(d: float) -> void:
	board_t -= d
	if board_t > 0.0 or Game.player == null or ship == null or going:
		return
	board_t = 0.7
	for f: String in BOARD:
		if Game.flags.get(f, false):
			_board(f, false)

func _board(f: String, now: bool) -> void:
	var b: Array = BOARD[f]
	var n = npc(b[0])
	if String(b[0]) == "bright" and str(Game.flags.get("bright_end", "")) == "faded":
		aboard[f] = null
		if n:
			n.visible = false
		return
	if not moved.has(f):
		if n and n.talking and not now:
			return
		if n and not now:
			var to: Vector3 = n.global_position - Game.player.global_position
			var fwd := Vector3(-sin(Game.player.yaw), 0, -cos(Game.player.yaw))
			if to.length() < 26.0 and (to.length() < 3.0 or to.normalized().dot(fwd) > 0.2):
				# they walk off toward the harbour while you can see them
				n.wander_r = 60.0
				n.target = Vector3(4000.0 + signf(n.global_position.x - 4000.0) * 6.0, n.global_position.y, minf(n.global_position.z + 14.0, 138.0))
				n.wait = 0.0
				return
		moved[f] = true
		main.relocate_npc(b[0], ship.global_position.x + float(b[1]), ship.global_position.z + float(b[2]))
		n = npc(b[0])
	if n == null:
		return
	aboard[f] = n
	var at := ship.global_position + Vector3(b[1], DreamShip.D + 0.06, b[2])
	if n.global_position.distance_to(at) > 1.5:
		_put_aboard(n, b)

func _put_aboard(n: Node3D, b: Array) -> void:
	var at := ship.global_position + Vector3(b[1], DreamShip.D + 0.06, b[2])
	n.global_position = at
	n.home = at
	n.wander_r = 0.0
	n.velocity = Vector3.ZERO
	n.target = at
	n.home_yaw = b[3]
	n.face_yaw = b[3]
	n.life = "home"
	n.life_t = 1.0e9
	if n.model:
		n.model.rotation.y = b[3]
	n.visible = true

var sailing := -1.0
var going := false
var sail_from := Vector3.ZERO
var strokes := 0
var stroke_t := 0.0
var said := 0
var mama: Node3D
func noon_sail(quick := false) -> void:
	if sailing >= 0.0 or going:
		return
	going = true
	if not quick:
		await main._fade(true, Color(1.0, 0.98, 0.92), 1.1)
		main._fade(false, Color(1.0, 0.98, 0.92), 2.2)
	# you ran after her, down all those steps and the length of the avenue: the end of the pier, out of breath
	if Game.player:
		Game.player.global_position = Vector3(4030.3, 0.5, 185.2)
		Game.player.velocity = Vector3.ZERO
		Game.player.holstered = true
		var to := Vector3(3990.0, 0.0, 172.0) - Game.player.global_position
		Game.player.yaw = atan2(-to.x, -to.z)
	main.chunks.load_now(Vector3(4000.0, 0.0, 157.0))
	for f: String in BOARD:
		if Game.flags.get(f, false):
			_board(f, true)
			if npc(BOARD[f][0]) == null:
				main._spawn_people_now(main.chunks.key_of(ship.global_position + Vector3(BOARD[f][1], 0, BOARD[f][2])))
				_board(f, true)
	stuck = false
	for w in wardens:
		if is_instance_valid(w) and not w.dead:
			main.enemies.erase(w)
			w.queue_free()
	wardens.clear()
	# noon: the light of it, and every clock in the city with its hands together
	environment(main.env, main.sun)
	main.sun.rotation = Vector3(deg_to_rad(-68.0), deg_to_rad(-170.0), 0)
	main.sun.light_energy = 1.6
	if sky_mat:
		sky_mat.set_shader_parameter("sun_dir", Basis.from_euler(main.sun.rotation).z.normalized())
		sky_mat.set_shader_parameter("cover", 0.3)
	for l in get_tree().get_nodes_in_group("dream_lamp"):
		(l as Light3D).light_energy = 0.0
	_glass_light()
	if grain:
		(grain.material as ShaderMaterial).set_shader_parameter("dark", 0.0)
	for h in hands:
		(h[0] as Node3D).rotation.z = 0.0
	steam.emitting = true
	# and nothing frayed at the edges
	for fr in frags:
		(fr as Node3D).visible = false
	if addie_top:
		addie_top.visible = false
	# the two of them at her rail, forward, where you can see
	mama = DreamLife.townsfolk({"fem": true, "hat": "", "body": "#e8c858", "skin": "#e0b8a0", "cut": "frock"}, hash("addie"))
	mama.scale = Vector3.ONE * 0.78
	ship.add_child(mama)
	mama.position = Vector3(26.4, DreamShip.D + 2.3, -4.35)
	mama.rotation.y = PI
	var mum := DreamLife.townsfolk({"fem": true, "hat": "sunhat", "body": "#c8d4e0", "skin": "#e0b8a0"}, 1914)
	ship.add_child(mum)
	mum.position = Vector3(27.0, DreamShip.D + 1.78, -4.1)
	mum.rotation.y = PI
	DreamLife.waving(mama, 0.3)
	DreamLife.waving(mum, 1.1)
	# everyone aboard goes with her
	var rail_n := 0
	for f: String in aboard:
		var n = aboard[f]
		if is_instance_valid(n) and n.visible:
			n.set_physics_process(false)
			n.set_process(false)
			var gt: Transform3D = n.global_transform
			n.get_parent().remove_child(n)
			ship.add_child(n)
			n.global_transform = gt
			# to the rail, all of them, and waving (all but one, who's asleep)
			var k := aboard.size() - 1 - rail_n
			rail_n += 1
			if f != "nb_lindqvist":
				n.position = Vector3([14.4, 13.2, 11.9, 10.7, 9.6, 8.3, 7.2, 5.9, 4.7, -4.3, -5.5][k % 11], DreamShip.BOAT + 0.14, -5.45)
			if n.model:
				n.model.visible = true
				n.model.rotation.y = PI
				if f != "nb_lindqvist":
					DreamLife.waving(n.model, rail_n * 0.7)
	# and her master, forward of the rest, where he can see the lines
	var cp = npc("dr_captain")
	if cp:
		cp.set_physics_process(false)
		cp.set_process(false)
		cp.get_parent().remove_child(cp)
		ship.add_child(cp)
		cp.position = Vector3(15.5, DreamShip.BOAT + 0.14, -5.45)
		if cp.model:
			cp.model.visible = true
			cp.model.rotation.y = PI
			DreamLife.waving(cp.model, 1.9)
	ship.cast_off()
	sail_from = ship.position
	sailing = 0.0
	strokes = 0
	stroke_t = 0.6
	said = 0

func _sail_tick(d: float) -> void:
	if sailing < 0.0:
		return
	sailing += d
	var t := sailing
	stroke_t -= d
	if stroke_t <= 0.0 and strokes < 12:
		strokes += 1
		stroke_t = 2.7
		Sfx.play_at("d_noon", Vector3(4000, 33.0, 0), 4.0)
	# off the wharf sideways, slow; then ahead, round the end of the pier, and out
	var off := smoothstep(0.0, 1.0, clampf((t - 5.0) / 19.0, 0.0, 1.0)) * 41.0
	var go := maxf(0.0, t - 20.0)
	var turn := smoothstep(0.0, 1.0, clampf(go / 24.0, 0.0, 1.0)) * 1.02
	var v := clampf(go * 0.42, 0.0, 9.5)
	ship.rotation.y = -turn
	ship.position.z = maxf(ship.position.z, sail_from.z + off)
	ship.position += Vector3(cos(turn), 0, sin(turn)) * v * d
	ship.position.y = sail_from.y + 0.12 * sin(t * 0.7) * clampf(go / 8.0, 0.0, 1.0)
	ship.rotation.z = 0.006 * sin(t * 0.55) * clampf(go / 8.0, 0.0, 1.0)
	var sm := DreamShip.sea_mat()
	sm.set_shader_parameter("ship", Vector4(ship.position.x, ship.position.z, DreamShip.HALF_L, DreamShip.BEAM))
	sm.set_shader_parameter("ship_way", Vector3(cos(turn), sin(turn), clampf(v / 9.0, 0.0, 1.0)))
	for e in [[2.5, 0], [12.0, 1], [27.0, 2], [44.0, 3], [57.0, 4]]:
		if t > float(e[0]) and said == int(e[1]):
			said += 1
			match int(e[1]):
				0: Sfx.play_at("d_ship", ship.global_position + Vector3.UP * 14.0, 8.0)
				1: Game.msg("The Constance comes off the wharf as if she'd never been tied to it. All along the rail, clear in all that light, people are waving.")
				2:
					Sfx.play_at("d_ship", ship.global_position + Vector3.UP * 14.0, 8.0)
					Game.msg("There's a yellow dress up at the bow, on the first rung of the rail, and somebody in a good hat holding on to the back of it.")
				3: Game.msg("Where the sea goes white, and stops, it doesn't stop. It just goes on being blue.")
				4: main.wake_up("addie")
	if t > 80.0:
		sailing = -2.0

# ---------------------------------------------------------------- the harbour to hear, and what happens if you step off it
var lap: AudioStreamPlayer
func _exit_tree() -> void:
	if lap and is_instance_valid(lap):
		lap.queue_free()
var gull_t := 6.0
func _harbour_tick(d: float) -> void:
	if Game.player == null:
		return
	var pp: Vector3 = Game.player.global_position
	if lap == null and Sfx.has("d_lap"):
		lap = Sfx.loop("d_lap", -60.0)
	if lap:
		# loud on the wharf's edge and the pier, gone by Market Street
		var near := 1.0 - clampf((148.0 - pp.z) / 70.0, 0.0, 1.0)
		lap.volume_db = move_toward(lap.volume_db, linear_to_db(maxf(0.001, near * near * 0.5)), d * 40.0)
	gull_t -= d
	if gull_t < 0.0:
		gull_t = randf_range(6.0, 19.0)
		if pp.z > 70.0 and not stuck:
			Sfx.play_at("d_gull1" if randf() < 0.5 else "d_gull2", Vector3(pp.x + randf_range(-40, 40), 16.0, maxf(pp.z, 140.0) + randf_range(0, 40)), -7.0, randf_range(0.9, 1.1))
	if pp.y < -1.6 and Game.area == "dream":
		var x := clampf(pp.x, 3905.0, 4095.0)
		Game.player.global_position = Vector3(x, 0.6, 145.0) if sailing < 0.0 else Vector3(4030.3, 0.5, 185.2)
		Game.player.velocity = Vector3.ZERO
		Sfx.play_at("o_splash" if Sfx.has("o_splash") else "d_lap", pp, 0.0)
		Game.msg("It's cold, and it's wet, and then you're standing on the wharf, dry, with the taste of salt in your mouth. She doesn't let anyone drown.")

# ---------------------------------------------------------------- stuck: the clocks stop, the people turn to look at
# you, the street lamps come on in the afternoon, and the Wardens come out of the doorways
func set_stuck() -> void:
	if stuck:
		return
	stuck = true
	dusk()
	if grain:
		(grain.material as ShaderMaterial).set_shader_parameter("dark", 1.0)
	if addie_top:
		addie_top.visible = true
	for n in main.npcs:
		if is_instance_valid(n) and String(n.id).begins_with("dr_folk"):
			n.wander_r = 0.0
			n.velocity = Vector3.ZERO
	steam.emitting = false
	warden_t = 1.0

func _stuck_tick(d: float) -> void:
	# the crowd stands where it stopped, every face turned to you
	if Game.player == null:
		return
	var pp: Vector3 = Game.player.global_position
	for n in main.npcs:
		if is_instance_valid(n) and String(n.id).begins_with("dr_folk") and n.model:
			var to: Vector3 = pp - n.global_position
			n.face_yaw = atan2(to.x, to.z)
			n.model.rotation.y = n.face_yaw
	if Game.flags.get("dream_escaped", false) or Game.flags.get("addie_let_go", false):
		return
	warden_t -= d
	wardens = wardens.filter(func(w): return is_instance_valid(w) and not w.dead)
	# up on the tower or the steel, they don't follow: the dream doesn't build them there
	if warden_t <= 0.0 and wardens.size() < 5 and pp.y < 3.0:
		warden_t = 9.0
		_warden(pp)

func _warden(pp: Vector3) -> void:
	for i in 10:
		var a := randf() * TAU
		var c := Vector3(pp.x + cos(a) * 18.0, 0.0, pp.z + sin(a) * 18.0)
		if absf(c.x - 4000.0) > 150.0 or absf(c.z) > 170.0:
			continue
		var en = preload("res://scripts/enemy.gd").new()
		main.add_child(en)
		en.setup({"type": "townsfolk", "x": c.x, "z": c.z, "y": 0.0, "hostile": true, "id": "warden_%d" % randi(), "name": "Warden",
			"look": {"body": "#4a4a50", "skin": "#8a8a8a", "hat": "fedora", "coat": "#3a3a40"}, "npc": "warden"},
			{"hp": 70, "name": "Warden", "dmg": 9, "speed": 4.4, "range": 2.0, "xp": 15, "ranged": false, "quad": false, "scale": 1})
		# (build 107) a grey suit, a grey hat, and no face: smooth grey where it should be. (They'd come in the raiders'
		# leathers, and since the new heads, with a stranger's eyes)
		var sk := en.model.find_child("Skeleton3D", true, false) as Skeleton3D
		for mi in en.model.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name)
			if nm == "Eyes" or nm == "Eyebrows" or nm.contains("Hair") or nm.contains("Beard") or nm.contains("Moustache"):
				(mi as MeshInstance3D).visible = false
		if sk:
			for c2 in sk.get_children():
				if c2 is BoneAttachment3D and c2.find_child("Hat", true, false) == null and String(c2.name) != "Hat":
					c2.queue_free()
			DreamDress.put(en.model, "suit", {"coat": Color(0.2, 0.2, 0.215), "legs": Color(0.185, 0.185, 0.2), "shirt": Color(0.62, 0.62, 0.62), "tie": Color(0.05, 0.05, 0.055), "weave": 0, "shoe": Color(0.03, 0.03, 0.03), "brass": 0.0}, Color(0.75, 0.95, 1.15))
			var hh := sk.get_node_or_null("HeadHD") as MeshInstance3D
			if hh:
				HeadHD.faceless(hh)
		en.state = "chase"
		main.enemies.append(en)
		wardens.append(en)
		Sfx.play_at("o_creature1", c, -8.0, 0.5)
		return
