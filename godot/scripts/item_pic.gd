class_name ItemPic
extends SubViewportContainer
# Build 111: a thing shown as itself. Every list in the game (the pack, a shop's shelf, what's in a locker) was words; now
# each has the thing's picture by it, photographed from its own model (icons: tex/icons.webp, taken by Critic's --bakeicons),
# and the one you've picked out turns in front of you in the round.
const CELL := 96
const COLS := 20
static var _sheet: Texture2D
static var _at := {}
static var _tex := {}

static func icon(id: String) -> Texture2D:
	if _at.is_empty():
		var f := FileAccess.open("res://data/icons.json", FileAccess.READ)
		if f:
			_at = JSON.parse_string(f.get_as_text())
		_at["-"] = -1
		if ResourceLoader.exists("res://tex/icons.webp"):
			_sheet = load("res://tex/icons.webp")
	var k := id
	if not _at.has(k) and Ammo.base(id) != id:
		k = Ammo.base(id)
	if not _at.has(k) or int(_at[k]) < 0 or _sheet == null:
		return null
	if not _tex.has(k):
		var a := AtlasTexture.new()
		a.atlas = _sheet
		var i := int(_at[k])
		a.region = Rect2((i % COLS) * CELL, (i / COLS) * CELL, CELL, CELL)
		_tex[k] = a
	return _tex[k]

# the picture on a button, at a row's height
static func on(b: Button, id: String, px := 40) -> void:
	var t := icon(id)
	if t == null:
		return
	b.icon = t
	b.add_theme_constant_override("icon_max_width", px)
	b.add_theme_constant_override("h_separation", 10)

static func rect(id: String, px := 44) -> Control:
	var r := TextureRect.new()
	r.texture = icon(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# ---------------------------------------------------------------- in the round
var vp: SubViewport
var turn: Node3D
var speed := 0.7
var _t := 0.0

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.85)
	e.ambient_light_energy = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	vp.add_child(we)
	for l in [[Vector3(-0.7, 0.6, 0.0), Color(1.0, 0.95, 0.86), 1.9], [Vector3(-0.25, -2.3, 0.0), Color(0.6, 0.78, 1.0), 0.9], [Vector3(-0.35, 2.7, 0.0), Color(1.0, 0.8, 0.55), 0.7]]:
		var d := DirectionalLight3D.new()
		d.rotation = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = false
		vp.add_child(d)

static func box_of(n: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	for g in n.find_children("*", "VisualInstance3D", true, false) + ([n] if n is VisualInstance3D else []):
		if g is Light3D or g is GPUParticles3D or g is CPUParticles3D:
			continue
		var t := Transform3D.IDENTITY
		var x: Node = g
		while x != null and x != n:
			if x is Node3D:
				t = (x as Node3D).transform * t
			x = x.get_parent()
		var b: AABB = t * (g as VisualInstance3D).get_aabb()
		if b.size.length() < 0.001:
			continue
		bb = b if first else bb.merge(b)
		first = false
	return bb

# stood on a turntable, long things laid across it, the camera as far off as it takes
func show_node(n: Node3D, yaw := 0.6, up := 0.32) -> void:
	for c in vp.get_children():
		if c.name == "Turn" or c is Camera3D:
			vp.remove_child(c)
			c.queue_free()
	turn = Node3D.new()
	turn.name = "Turn"
	vp.add_child(turn)
	for g in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
		(g as GeometryInstance3D).visibility_range_end = 0.0
		(g as GeometryInstance3D).visibility_range_begin = 0.0
	var bb := box_of(n)
	var hold := Node3D.new()
	turn.add_child(hold)
	hold.add_child(n)
	var c0 := bb.get_center()
	hold.position = -c0
	turn.rotation.y = yaw
	var r := maxf(bb.size.length() * 0.5, 0.02)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.near = r * 0.2
	cam.far = r * 20.0
	var dist := r / sin(deg_to_rad(13.0)) * 0.93
	cam.position = Vector3(0, sin(up), cos(up)) * dist
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)
	cam.current = true

func show_item(id: String) -> void:
	var n := ItemModels.build(id)
	if n:
		show_node(n)

func _process(d: float) -> void:
	if turn and is_visible_in_tree() and speed != 0.0:
		_t += d
		turn.rotation.y += d * speed

static func big(id: String, sz := Vector2(230, 150)) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.1, 0.05, 0.9)
	sb.border_color = Color(0.2, 0.5, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := ItemPic.new()
	p.add_child(s)
	s.show_item(id)
	return p

# you, as the thing on your wrist sees you: a figure drawn in its own light, going amber and then red as you're hurt
const SCAN := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_always, cull_back, shadows_disabled;
uniform vec3 col = vec3(0.35, 1.0, 0.45);
uniform float rad = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6);
	float line = 0.72 + 0.28 * step(0.5, fract(wp.y * 46.0));
	float sweep = smoothstep(0.06, 0.0, abs(fract(TIME * 0.22) * 2.3 - 0.2 - wp.y - 0.9));
	float hiss = fract(sin(dot(floor(wp.xy * 90.0) + floor(TIME * 9.0), vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = col * (0.1 + f * 0.95) * line + col * sweep * 0.55 + vec3(0.8, 0.9, 0.2) * step(1.0 - rad * 0.12, hiss) * 0.7;
	ALPHA = clamp(0.35 + f, 0.0, 1.0);
}"""

static func figure(hp: float, rad: float, sz := Vector2(190, 300)) -> ItemPic:
	var s := ItemPic.new()
	s.custom_minimum_size = sz
	var m := Humanoid.build("Male_Ranger", Color.WHITE, Color.WHITE, true, {"nohood": true, "acc": []})
	var sh := Shader.new()
	sh.code = SCAN
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("col", Vector3(0.35, 1.0, 0.45) if hp > 0.6 else (Vector3(1.0, 0.75, 0.25) if hp > 0.3 else Vector3(1.0, 0.25, 0.18)))
	mat.set_shader_parameter("rad", rad)
	for g in m.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, mat)
		mi.material_override = mat
	s.show_node(m, 0.5, 0.06)
	# (its box, standing with its arms out, is a man's height across: closer than that)
	for c in s.vp.get_children():
		if c is Camera3D:
			(c as Camera3D).position = Vector3(0, 0.12, 4.4)
			(c as Camera3D).look_at_from_position((c as Camera3D).position, Vector3(0, 0.0, 0), Vector3.UP)
	s.speed = 0.35
	var ap := m.get_node("AnimationPlayer") as AnimationPlayer
	ap.process_mode = Node.PROCESS_MODE_ALWAYS
	ap.play("Idle")
	return s
