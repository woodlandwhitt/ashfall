# (build 52: "give the alien ... powers if you fight him") What the Visitor does when you make it fight, beyond the
# thin lance of light from its eyes (enemy.gd's psi shot):
#  - it folds: gone in a ring of pale light and standing somewhere else round you, a few metres off, every few seconds
#  - it pushes: up close, a shove from inside your head that throws you back and blurs the world white
#  - it splits: twice in the fight (at two thirds and at a third) three echoes of it step out of the air, real enough to
#    hurt you, gone at a touch
#  - and when it's badly hurt, the sky answers: a ring of light on the ground where you stand, then a column of it
# It's a child, and it is very frightened (see the Thought-Stone).
class_name VisitorPowers
extends Node3D

var e                       # the enemy it belongs to
var blink_cd := 4.0
var shove_cd := 6.0
var beam_cd := 9.0
var split := 0
var echoes: Array = []
var beam_at := Vector3.ZERO
var beam_t := -1.0
var ring: MeshInstance3D

func _ready() -> void:
	e = get_parent()

func _physics_process(d: float) -> void:
	if e == null or not is_instance_valid(e) or e.dead or not e.hostile or Game.player == null:
		_clear_ring()
		return
	var pp: Vector3 = Game.player.global_position
	var ep: Vector3 = e.global_position
	var dist := ep.distance_to(pp)
	blink_cd -= d
	shove_cd -= d
	beam_cd -= d
	# fold
	if blink_cd <= 0.0 and dist < 40.0:
		blink_cd = randf_range(5.0, 8.0)
		_blink(pp)
	# push
	if shove_cd <= 0.0 and dist < 6.5:
		shove_cd = randf_range(7.0, 10.0)
		_shove(pp, ep)
	# split
	var frac: float = e.hp / maxf(1.0, e.hp_max)
	if (split == 0 and frac < 0.67) or (split == 1 and frac < 0.34):
		split += 1
		_echoes(pp)
	# the sky answers
	if frac < 0.45 and beam_cd <= 0.0 and beam_t < 0.0:
		beam_cd = randf_range(9.0, 12.0)
		beam_at = Vector3(pp.x, Game.height(pp.x, pp.z), pp.z)
		beam_t = 1.7
		_show_ring(beam_at)
		Game.msg("The ground under you is lit from above.")
	if beam_t >= 0.0:
		beam_t -= d
		if ring:
			var k := 1.0 - beam_t / 1.7
			(ring.material_override as StandardMaterial3D).emission_energy_multiplier = 1.0 + k * 5.0
		if beam_t < 0.0:
			_beam_strike()

func _blink(pp: Vector3) -> void:
	var from: Vector3 = e.global_position
	var to := from
	for i in 8:
		var a := randf() * TAU
		var r := randf_range(6.0, 11.0)
		var c := Vector3(pp.x + cos(a) * r, 0, pp.z + sin(a) * r)
		c.y = Game.height(c.x, c.z)
		if absf(c.y - pp.y) < 3.0:
			to = c
			break
	_flash(from)
	e.global_position = to + Vector3.UP * 0.05
	e.velocity = Vector3.ZERO
	_flash(to)
	Sfx.play_at("o_glass", to, -4.0, 0.55)

func _shove(pp: Vector3, ep: Vector3) -> void:
	var dir := (pp - ep)
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	Game.player.velocity += dir * 13.0 + Vector3.UP * 3.5
	Game.main.hud.hurt_from(ep + Vector3.UP * 1.2)
	Game.hurt(9.0 * Difficulty.dmg_mul())
	if Game.main.hud:
		Game.main.hud.white_flash(0.35)
	Sfx.play_at("o_creature2", ep, -2.0, 1.9)
	Game.msg("Something shoves you from the inside of your head.")

func _echoes(pp: Vector3) -> void:
	Game.banner("IT SPLITS", "Three of it. Only one is real.")
	for i in 3:
		var a := i * TAU / 3.0 + randf() * 0.8
		var c := Vector3(pp.x + cos(a) * 8.0, 0, pp.z + sin(a) * 8.0)
		c.y = Game.height(c.x, c.z)
		var en = preload("res://scripts/enemy.gd").new()
		Game.main.add_child(en)
		en.setup({"type": "townsfolk", "x": c.x, "z": c.z, "y": c.y, "hostile": true, "id": "visitor_echo_%d_%d" % [split, i], "alien": true, "name": "Echo of the Visitor"},
			{"hp": 1, "name": "Echo of the Visitor", "dmg": 5, "speed": 4.6, "range": 30.0, "xp": 2, "ranged": true, "psi": true, "quad": false, "scale": 1})
		en.state = "chase"
		Game.main.enemies.append(en)
		echoes.append(en)
		_flash(c)
		# a ghost of it: pale and see-through
		for g in en.model.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).transparency = 0.45
	# they go when it does, or after a while
	get_tree().create_timer(25.0).timeout.connect(_clear_echoes)

func _clear_echoes() -> void:
	for en in echoes:
		if is_instance_valid(en) and not en.dead:
			_flash(en.global_position)
			Game.main.enemies.erase(en)
			en.queue_free()
	echoes.clear()

func _exit_tree() -> void:
	_clear_ring()

func _show_ring(at: Vector3) -> void:
	_clear_ring()
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.1
	tm.outer_radius = 2.5
	tm.rings = 24
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.6, 1.0, 0.9)
	m.emission_enabled = true
	m.emission = Color(0.5, 1.0, 0.85)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Game.main.add_child(ring)
	ring.global_position = at + Vector3.UP * 0.08

func _clear_ring() -> void:
	if ring and is_instance_valid(ring):
		ring.queue_free()
	ring = null

func _beam_strike() -> void:
	_clear_ring()
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.2
	cm.bottom_radius = 2.2
	cm.height = 60.0
	col.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 1.0, 0.95, 0.55)
	col.material_override = m
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Game.main.add_child(col)
	col.global_position = beam_at + Vector3.UP * 30.0
	var tw := col.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.9)
	tw.tween_callback(col.queue_free)
	Sfx.play_at("x_boom3", beam_at, -2.0, 1.5)
	var pp: Vector3 = Game.player.global_position
	if Vector2(pp.x - beam_at.x, pp.z - beam_at.z).length() < 2.5:
		Game.hurt(32.0 * Difficulty.dmg_mul())
		Game.player.velocity += Vector3.UP * 6.0
		if Game.main.hud:
			Game.main.hud.white_flash(0.6)

# a ring of pale light where it was or arrives
func _flash(at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 1.0, 0.9)
	l.light_energy = 4.0
	l.omni_range = 6.0
	l.set_meta("keep", true)
	Game.main.add_child(l)
	l.global_position = at + Vector3.UP * 1.0
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	Game.main._puff(at + Vector3.UP * 1.0, Vector3.UP, Color(0.7, 1.0, 0.95, 0.9), 14, 2.5)
