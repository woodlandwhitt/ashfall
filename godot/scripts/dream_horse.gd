class_name DreamHorse
extends Node3D
# (build 62) a horse for 1923 Meridian (Ian: "make the horses look like an actual horse").
# (build 64: "make things less box looking and more realistic ... pull resources from github if needed. Including
# horses") the horse built here in code was all straight tubes and joins. Now it's a modelled one: the horse from
# Quaternius' "Ultimate Animated Animals" (CC0, see CREDITS.md), a properly shaped animal with its own walk, gallop,
# idles and grazing, packed into chars/fauna/HorseD.glb (tools/fauna/pack_horse.py: one surface, its eight parts'
# colours looked up by UV in a little palette, so a horse is one draw whatever its coat). Scaled to a real horse,
# 1.6 m at the withers, and coloured in the coats of the day (bay, chestnut, black, grey, dun, dark bay). Its tack
# (a collar, hames and blinkers for a horse in the shafts; a saddle on its blanket, girth and stirrups for a riding
# horse; a bridle and reins for both) is built here and joined to the same skinned mesh, bound to the bones it
# rides on, so it moves with the horse and costs nothing extra.

const S := 0.45                # the model is 3.6 units at the withers: a real horse is 1.6 m
const BACK := 1.58             # the top of the saddle, from the ground (the back is at 3.42 units, 1.54 m)
const SEAT_Z := -0.1           # where a rider's seat bone sits along the horse, from its middle
const SCENE := "res://chars/fauna/HorseD.glb"

var sk: Skeleton3D
var mi: MeshInstance3D
var ap: AnimationPlayer
var saddle: Node3D             # rides on the horse's back: a rider sits on this
var state := "idle"            # "idle", "walk", "trot"
var speed := 1.6               # m/s, for the gait's rate
var _seed := 0
var _step := 0
var _idle_left := 0.0
var _torso := -1
var _torso_rest := Vector3.ZERO

# the palette: the model's eight parts (body, face, inner ears, hooves, mane and tail, muzzle, eye white, eye), then
# the tack's leathers, brass, the saddle blanket and the collar
const PARTS := 8
const PAL := 16
# per coat: body, face, light, hooves, mane and tail, muzzle
const COATS := [
	[Color(0.4, 0.21, 0.1), Color(0.3, 0.15, 0.07), Color(0.46, 0.27, 0.15), Color(0.16, 0.14, 0.12), Color(0.06, 0.05, 0.045), Color(0.1, 0.07, 0.05)],   # bay
	[Color(0.54, 0.28, 0.11), Color(0.44, 0.21, 0.08), Color(0.62, 0.37, 0.18), Color(0.24, 0.2, 0.16), Color(0.47, 0.23, 0.09), Color(0.2, 0.12, 0.08)],  # chestnut
	[Color(0.09, 0.085, 0.08), Color(0.07, 0.065, 0.06), Color(0.16, 0.15, 0.14), Color(0.12, 0.11, 0.1), Color(0.04, 0.04, 0.04), Color(0.08, 0.07, 0.06)],  # black
	[Color(0.64, 0.62, 0.59), Color(0.5, 0.49, 0.47), Color(0.74, 0.73, 0.7), Color(0.26, 0.25, 0.24), Color(0.4, 0.39, 0.38), Color(0.24, 0.23, 0.22)],  # grey
	[Color(0.66, 0.53, 0.33), Color(0.5, 0.39, 0.24), Color(0.74, 0.63, 0.45), Color(0.18, 0.15, 0.12), Color(0.1, 0.08, 0.06), Color(0.14, 0.11, 0.08)],   # dun
	[Color(0.27, 0.14, 0.07), Color(0.21, 0.11, 0.05), Color(0.33, 0.19, 0.1), Color(0.14, 0.12, 0.1), Color(0.05, 0.04, 0.035), Color(0.08, 0.06, 0.045)]]  # dark bay
const TACK := [Color(0.1, 0.07, 0.05), Color(0.34, 0.2, 0.1), Color(0.72, 0.56, 0.24), Color(0.16, 0.2, 0.36), Color(0.05, 0.045, 0.04)]
enum {T_DARK = 8, T_BROWN, T_BRASS, T_BLANKET, T_COLLAR}

static var _scene: PackedScene
static var _mats := {}         # one material per coat
static var _meshes := {}       # one mesh per tack
static var _looped := false

static func make(seed: int, tack := "") -> DreamHorse:
	var h := DreamHorse.new()
	h._seed = seed
	h._build(seed % COATS.size(), tack)
	return h

func _build(coat: int, tack: String) -> void:
	if _scene == null:
		_scene = load(SCENE)
	var m := _scene.instantiate() as Node3D
	m.scale = Vector3.ONE * S
	add_child(m)
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	mi = m.find_children("*", "MeshInstance3D", true, false)[0]
	ap = m.find_children("*", "AnimationPlayer", true, false)[0]
	if not _looped:
		_looped = true
		for a in ap.get_animation_list():
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if not _meshes.has(tack):
		_meshes[tack] = _with_tack(mi.mesh as ArrayMesh, mi.skin, tack)
	mi.mesh = _meshes[tack]
	mi.material_override = _mat(coat)
	mi.visibility_range_end = 110.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	saddle = Node3D.new()
	saddle.name = "Saddle"
	add_child(saddle)
	idle()
	_idle_left = float(_seed % 5)
	_play("Idle", 1.0)
	ap.seek(0.0, true)
	# the back where it is standing (the clips don't stand it in its rest pose): a saddle moves from there
	_torso = sk.find_bone("Torso2")
	_torso_rest = sk.get_bone_global_pose(_torso).origin
	ap.advance(float(_seed % 23) * 0.13)

static func _mat(coat: int) -> StandardMaterial3D:
	if _mats.has(coat):
		return _mats[coat]
	var img := Image.create(PAL, 1, false, Image.FORMAT_RGB8)
	var c: Array = COATS[coat]
	var cols := [c[0], c[1], c[2], c[3], c[4], c[5], Color(0.8, 0.78, 0.74), Color(0.02, 0.02, 0.02)]
	cols.append_array(TACK)
	for i in PAL:
		img.set_pixel(i, 0, cols[i] if i < cols.size() else Color.MAGENTA)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.66
	m.metallic_specular = 0.3
	# (the tack's straps are thin: seen from inside too)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[coat] = m
	return m

# ---------------------------------------------------------------- the tack, joined to the horse's own mesh
# the mesh being added to (packed arrays held in members: in a dictionary they'd be appended to as copies)
var _v: PackedVector3Array
var _n: PackedVector3Array
var _uv: PackedVector2Array
var _b: PackedInt32Array
var _w: PackedFloat32Array
var _i: PackedInt32Array
var _wc := 4
static func _bind(skin: Skin, sk_names: PackedStringArray, bone: String) -> int:
	for i in skin.get_bind_count():
		var nm := String(skin.get_bind_name(i))
		var bb := skin.get_bind_bone(i)
		if nm == "" and bb >= 0 and bb < sk_names.size():
			nm = sk_names[bb]
		if nm == bone:
			return i
	return 0

func _with_tack(src: ArrayMesh, skin: Skin, tack: String) -> ArrayMesh:
	var arr := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv := verts.size()
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var wc: int = (bones.size() / nv) if nv > 0 else 4
	# the palette was eight wide in the pack: it's sixteen here
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		uv[i].x *= float(PARTS) / float(PAL)
	_v = verts
	_n = arr[Mesh.ARRAY_NORMAL]
	_uv = uv
	_b = bones
	_w = arr[Mesh.ARRAY_WEIGHTS]
	_i = arr[Mesh.ARRAY_INDEX]
	_wc = wc
	var names := PackedStringArray()
	for i in sk.get_bone_count():
		names.append(sk.get_bone_name(i))
	var B := {}
	for bn in ["Torso", "Torso2", "Torso3", "Neck1", "Neck2", "Head", "Back"]:
		B[bn] = _bind(skin, names, bn)
	if tack != "":
		_bridle(B, tack == "harness")
	if tack == "saddle" or tack == "ridden":
		_saddle(B, tack == "ridden")
	elif tack == "harness":
		_harness(B)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_BONES] = _b
	arr[Mesh.ARRAY_WEIGHTS] = _w
	arr[Mesh.ARRAY_INDEX] = _i
	arr[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	var fl := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if wc == 8 else 0
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
	# (a surface with no material of its own logs an error a frame on the compatibility renderer, override or not)
	m.surface_set_material(0, _mat(0))
	return m

# one vertex: its palette colour, and up to two bones it hangs from
func _pv(p: Vector3, n: Vector3, col: int, b0: int, b1 := -1, w1 := 0.0) -> int:
	_v.append(p)
	_n.append(n.normalized())
	_uv.append(Vector2((col + 0.5) / float(PAL), 0.5))
	for k in _wc:
		_b.append(b0 if k == 0 else (b1 if k == 1 and b1 >= 0 else 0))
		_w.append((1.0 - w1) if k == 0 else (w1 if k == 1 and b1 >= 0 else 0.0))
	return _v.size() - 1

func _tri(a: int, b: int, c: int) -> void:
	_i.append_array([a, b, c])

# a ring round an axis (an ellipse rx by ry), swept as a strap w wide and th thick
func _ring(c: Vector3, ax: Vector3, rx: float, ry: float, w: float, th: float, col: int, b: int, seg := 14, arc := TAU, a0 := 0.0) -> void:
	var z := ax.normalized()
	var x := Vector3.RIGHT if absf(z.dot(Vector3.RIGHT)) < 0.9 else Vector3.UP
	var y := z.cross(x).normalized()
	x = y.cross(z).normalized()
	var ring := []
	var closed := is_equal_approx(arc, TAU)
	var npts := seg if closed else seg + 1
	for i in npts:
		var a := a0 + arc * float(i) / float(seg)
		var dir := x * cos(a) * rx + y * sin(a) * ry
		var out := (x * cos(a) / maxf(rx, 0.01) + y * sin(a) / maxf(ry, 0.01)).normalized()
		var p := c + dir
		ring.append([_pv(p + out * th - z * w, out, col, b), _pv(p + out * th + z * w, out, col, b),
			_pv(p - out * th + z * w, z, col, b), _pv(p - out * th - z * w, -z, col, b)])
	for i in seg:
		var r0: Array = ring[i]
		var r1: Array = ring[(i + 1) % ring.size()]
		for k in 4:
			var k2 := (k + 1) % 4
			_tri(r0[k], r1[k], r1[k2])
			_tri(r0[k], r1[k2], r0[k2])

# a tube from a to b, each end on its own bone
func _tube(a: Vector3, b: Vector3, ra: float, rb: float, col: int, ba: int, bb: int, seg := 6) -> void:
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z)
	if x.length() < 0.1:
		x = Vector3.RIGHT
	x = x.normalized()
	var y := z.cross(x).normalized()
	var r0 := []
	var r1 := []
	for i in seg:
		var an := TAU * float(i) / float(seg)
		var d := x * cos(an) + y * sin(an)
		r0.append(_pv(a + d * ra, d, col, ba))
		r1.append(_pv(b + d * rb, d, col, bb))
	for i in seg:
		var j := (i + 1) % seg
		_tri(r0[i], r1[i], r1[j])
		_tri(r0[i], r1[j], r0[j])

# a smooth cap: the top of an ellipsoid (from its equator up), for a saddle, a pad, a blanket; its skirts hang down
# at the sides by drop
func _cap(c: Vector3, r: Vector3, col: int, b: int, seg := 12, rings := 4, drop := 0.0) -> void:
	var rows := []
	for j in rings + 1:
		var ph := PI * 0.5 * float(j) / float(rings)
		var row := []
		for i in seg:
			var th := TAU * float(i) / float(seg)
			var d := Vector3(cos(th) * cos(ph), sin(ph), sin(th) * cos(ph))
			var hang := drop * absf(cos(th)) * (1.0 - sin(ph))
			row.append(_pv(c + Vector3(d.x * r.x, d.y * r.y - hang, d.z * r.z), Vector3(d.x / r.x, d.y / r.y, d.z / r.z), col, b))
		rows.append(row)
	for j in rings:
		for i in seg:
			var i2 := (i + 1) % seg
			_tri(rows[j][i], rows[j + 1][i2], rows[j + 1][i])
			_tri(rows[j][i], rows[j][i2], rows[j + 1][i2])

func _bridle(B: Dictionary, blinkers: bool) -> void:
	var hd: int = B.Head
	var ax := Vector3(0, -0.61, 0.79)
	# noseband, browband, cheek pieces, the bit's rings, throatlatch
	_ring(Vector3(0, 3.72, 3.08), ax, 0.27, 0.3, 0.035, 0.03, T_DARK, hd)
	_ring(Vector3(0, 4.18, 2.68), Vector3(0, -0.2, 1.0), 0.32, 0.12, 0.03, 0.025, T_DARK, hd, 10, PI, 0.0)
	for sx: float in [-1.0, 1.0]:
		_tube(Vector3(sx * 0.3, 4.2, 2.66), Vector3(sx * 0.27, 3.74, 3.08), 0.025, 0.025, T_DARK, hd, hd, 4)
		_ring(Vector3(sx * 0.21, 3.56, 3.3), Vector3(1, 0, 0), 0.05, 0.05, 0.012, 0.012, T_BRASS, hd, 8)
		if blinkers:
			# blinkers, so the street doesn't frighten it
			var bp := Vector3(sx * 0.37, 4.05, 2.86)
			var nrm := Vector3(sx, 0, 0.2)
			var ids := []
			for p in [bp + Vector3(0, 0.1, -0.11), bp + Vector3(0, 0.1, 0.11), bp + Vector3(0, -0.1, 0.11), bp + Vector3(0, -0.1, -0.11)]:
				ids.append(_pv(p, nrm, T_COLLAR, hd))
			_tri(ids[0], ids[1], ids[2])
			_tri(ids[0], ids[2], ids[3])
			_tri(ids[0], ids[2], ids[1])
			_tri(ids[0], ids[3], ids[2])
	_ring(Vector3(0, 3.95, 2.62), Vector3(0, 0.5, 0.9), 0.3, 0.33, 0.025, 0.025, T_DARK, hd, 10, PI, PI)

func _saddle(B: Dictionary, ridden := false) -> void:
	var t2: int = B.Torso2
	var t1: int = B.Torso
	# the blanket under it, the saddle's seat, a raised pommel and cantle
	_cap(Vector3(0, 3.3, 0.12), Vector3(0.66, 0.2, 0.6), T_BLANKET, t2, 14, 4, 0.18)
	_cap(Vector3(0, 3.36, 0.1), Vector3(0.52, 0.2, 0.46), T_BROWN, t2, 14, 4, 0.12)
	_cap(Vector3(0, 3.5, 0.52), Vector3(0.2, 0.1, 0.1), T_BROWN, t2, 8, 3)
	_cap(Vector3(0, 3.5, -0.3), Vector3(0.24, 0.1, 0.08), T_BROWN, t1, 8, 3)
	# the girth round the barrel
	_ring(Vector3(0, 2.74, 0.42), Vector3(0, 0, 1), 0.6, 0.74, 0.07, 0.03, T_DARK, t2, 16)
	for sx: float in [-1.0, 1.0]:
		# stirrup leathers and the irons
		_tube(Vector3(sx * 0.48, 3.4, 0.14), Vector3(sx * 0.66, 2.3, 0.14), 0.035, 0.03, T_DARK, t2, t2, 4)
		_ring(Vector3(sx * 0.67, 2.2, 0.14), Vector3(0, 0, 1), 0.11, 0.1, 0.03, 0.02, T_BRASS, t2, 8)
		if ridden:
			# (build 66) ridden: the reins come up off the neck into the rider's hands, held low over the withers a hand
			# apart (DreamLife's riding pose puts the hands there; Ian: "actually holding reins")
			var hand := Vector3(sx * 0.17, 4.02, 0.5)
			var mid := Vector3(sx * 0.19, 3.66, 1.9)
			_tube(Vector3(sx * 0.21, 3.56, 3.3), mid, 0.02, 0.02, T_DARK, B.Head, B.Neck1, 4)
			_tube(mid, hand, 0.02, 0.02, T_DARK, B.Neck1, t2, 4)
			# and the bight of the reins hanging below the hands
			_tube(Vector3(sx * 0.17, 4.0, 0.5), Vector3(sx * 0.4, 3.55, 0.32), 0.018, 0.018, T_DARK, t2, t2, 4)
		else:
			# reins from the bit to the pommel
			_tube(Vector3(sx * 0.21, 3.56, 3.3), Vector3(sx * 0.14, 3.6, 0.6), 0.02, 0.02, T_DARK, B.Head, t2, 4)

func _harness(B: Dictionary) -> void:
	var n1: int = B.Neck1
	var t2: int = B.Torso2
	# the collar, padded, round the base of the neck, the brass hames on it and their knobs
	_ring(Vector3(0, 3.06, 1.44), Vector3(0, 0.76, 0.65), 0.56, 0.5, 0.15, 0.13, T_COLLAR, n1, 16)
	for sx: float in [-1.0, 1.0]:
		_tube(Vector3(sx * 0.54, 2.66, 1.4), Vector3(sx * 0.4, 3.5, 1.62), 0.035, 0.035, T_BRASS, n1, n1, 5)
		_cap(Vector3(sx * 0.4, 3.52, 1.63), Vector3(0.05, 0.06, 0.05), T_BRASS, n1, 6, 2)
	# the back pad, the belly band, the rings the reins run through, the traces back to the shafts, the breeching
	_cap(Vector3(0, 3.36, 0.55), Vector3(0.36, 0.16, 0.26), T_COLLAR, t2, 10, 3, 0.1)
	_ring(Vector3(0, 2.74, 0.55), Vector3(0, 0, 1), 0.6, 0.74, 0.08, 0.03, T_DARK, t2, 16)
	for sx: float in [-1.0, 1.0]:
		_ring(Vector3(sx * 0.16, 3.56, 0.55), Vector3(0, 0, 1), 0.06, 0.06, 0.015, 0.015, T_BRASS, t2, 8)
		_tube(Vector3(sx * 0.56, 2.68, 1.36), Vector3(sx * 0.62, 2.58, -1.6), 0.035, 0.035, T_DARK, n1, B.Torso, 4)
		_tube(Vector3(sx * 0.62, 2.58, -0.4), Vector3(sx * 0.5, 2.9, -1.5), 0.03, 0.03, T_DARK, B.Torso, B.Back, 4)
		# the reins: from the bit, through the pad's ring, back to the driver
		_tube(Vector3(sx * 0.21, 3.56, 3.3), Vector3(sx * 0.16, 3.58, 0.55), 0.018, 0.018, T_DARK, B.Head, t2, 4)
		_tube(Vector3(sx * 0.16, 3.58, 0.55), Vector3(sx * 0.2, 3.5, -2.6), 0.018, 0.018, T_DARK, t2, B.Back, 4)

# ---------------------------------------------------------------- a rider
func mount(rider: Node3D) -> void:
	if rider.get_parent():
		rider.get_parent().remove_child(rider)
	saddle.add_child(rider)
	DreamLife.seat(rider, Vector3(0, BACK - 0.03, SEAT_Z), "ride")

# ---------------------------------------------------------------- the gaits
func walk(spd := 1.6) -> void:
	speed = spd
	var trot := spd >= 3.2
	state = "trot" if trot else "walk"
	# its walk covers about 1.6 m a stride (1.17 s); the gallop about 3.4 m (0.6 s), slowed for a trot
	_play("Gallop" if trot else "Walk", spd / (5.6 if trot else 1.37))

func idle() -> void:
	state = "idle"
	_idle_left = 0.0

func _play(a: String, sc := 1.0) -> void:
	if ap.current_animation != a:
		ap.play(a, 0.35)
	ap.speed_scale = clampf(sc, 0.4, 2.2)

func tick(d: float, near: bool) -> void:
	var sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mi.cast_shadow != sh:
		mi.cast_shadow = sh
	if not mi.visible or not is_visible_in_tree():
		return
	# away off, only now and then
	_step += 1
	if not near and _step % 4 != 0:
		return
	if not near:
		d *= 4.0
	if state == "idle":
		_idle_left -= d
		if _idle_left <= 0.0:
			# stands, shifts, looks about, drops its head to graze or to a nosebag
			var r := (_seed * 7 + _step) % 10
			var a := "Idle" if r < 4 else ("Idle_2" if r < 6 else ("Idle_Headlow" if r < 8 else "Eating"))
			_play(a, 0.9 + float(_seed % 5) * 0.05)
			_idle_left = ap.get_animation(a).length * (2.0 if a == "Eating" else 3.0) / ap.speed_scale
	ap.advance(d)
	# the saddle goes with the back
	if saddle.get_child_count() > 0:
		saddle.position = (sk.get_bone_global_pose(_torso).origin - _torso_rest) * S
