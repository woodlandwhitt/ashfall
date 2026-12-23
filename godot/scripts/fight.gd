# The sound of a fight (build 106: "combat noises realistic, fighting sounds better"). One place that knows which
# recording goes with what: what you swung, what it hit, what it did. The recordings: tools/sfx/combat.py.
class_name Fight

const BLADES := ["combat_knife", "bowie", "cleaver", "machete", "fire_axe", "pickaxe", "ripper", "knife", "razor", "sword", "scythe"]
const N := {"m_swing": 4, "m_swingh": 4, "m_punch": 6, "m_blunt": 5, "m_blade": 5, "m_kill": 3, "m_clang": 4, "b_flesh": 5, "b_head": 2, "b_dirt": 4, "b_stone": 4,
	"b_wood": 4, "b_metal": 4, "b_rico": 5, "b_whiz": 5, "body_fall": 4, "shell_hard": 4, "shell_dirt": 3, "v_effort": 8}
static var _last := {}
static var blow := ""            # what the blow being struck now is struck with: punch, blunt, blade ("" a bullet)
static var blow_ms := -9999
static var by := ""              # the same, for what's hitting you
static var by_ms := -9999
static var played := {}          # (tests: how often each has been heard)

# one of a kind, never the same one twice running
static func pick(k: String) -> String:
	var n := int(N.get(k, 1))
	var i := randi() % n
	if n > 1 and _last.get(k, -1) == i:
		i = (i + 1) % n
	_last[k] = i
	played[k] = int(played.get(k, 0)) + 1
	return k + str(i + 1)

static func kind_of(weapon: String) -> String:
	if weapon == "" or weapon == "fists":
		return "punch"
	for b in BLADES:
		if b in weapon:
			return "blade"
	return "blunt"

static func swing(weapon: String) -> void:
	var k := kind_of(weapon)
	var heavy: bool = weapon in ["sledge", "bat"] or bool(Game.item(weapon).get("two", false)) if k != "punch" else false
	Sfx.play(pick("m_swingh" if heavy else "m_swing"), -5.0 if heavy else (-10.0 if k == "punch" else -7.0), randf_range(0.92, 1.08))
	if heavy and randf() < 0.55 or randf() < 0.22:
		Sfx.play(pick("v_effort"), -13.0, randf_range(0.92, 1.04))
	blow = k
	blow_ms = Time.get_ticks_msec()

# something living is hit: big when it's a bad one (the head, the last)
static func flesh(pos: Vector3, big: bool) -> void:
	var melee := blow != "" and Time.get_ticks_msec() - blow_ms < 350
	if melee:
		Sfx.play_at(pick("m_kill" if big else "m_" + blow), pos, 2.0, randf_range(0.93, 1.07))
	else:
		Sfx.play_at(pick("b_head" if big else "b_flesh"), pos, 0.0, randf_range(0.93, 1.08))

# a round (or a club) meets something that isn't
static func surface(kind: String, pos: Vector3) -> void:
	var melee := blow != "" and Time.get_ticks_msec() - blow_ms < 350
	if melee and kind != "dirt" and blow != "punch":
		Sfx.play_at(pick("m_clang" if kind != "wood" else "b_wood"), pos, -4.0, randf_range(0.9, 1.1))
		return
	var k: String = {"dirt": "b_dirt", "metal": "b_metal", "wood": "b_wood"}.get(kind, "b_stone")
	Sfx.play_at(pick(k), pos, -5.0 if k != "b_metal" else -7.0, randf_range(0.9, 1.12))
	if not melee and randf() < (0.24 if kind == "metal" else (0.14 if k == "b_stone" else 0.03)):
		Sfx.play_at(pick("b_rico"), pos + Vector3.UP * 0.4, -7.0, randf_range(0.88, 1.12))

# a shot went from a to b past your head
static func passing(a: Vector3, b: Vector3) -> void:
	var cam := Game.player.cam as Camera3D if Game.player else null
	if cam == null:
		return
	var c := cam.global_position
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
	var p := a + ab * t
	var d := p.distance_to(c)
	if t < 0.05 or d > 3.0 or a.distance_to(c) < 4.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get("whiz_ms", -999)) < 70:
		return
	_last["whiz_ms"] = now
	# (put where it went by, a little further out so each ear has its own)
	Sfx.play_at(pick("b_whiz"), c + (p - c).normalized() * maxf(d, 0.8), 1.0 - d * 2.5, randf_range(0.9, 1.12))

static func hurt_you(d: float) -> void:
	var melee := by != "" and Time.get_ticks_msec() - by_ms < 250
	var v := -7.0 + minf(d, 25.0) * 0.22
	if melee:
		Sfx.play(pick("m_" + by), v, randf_range(0.9, 1.05))
	else:
		Sfx.play(pick("b_flesh"), v, randf_range(0.82, 0.95))

static func falls(who: Node3D, at: Callable) -> void:
	if who == null or not who.is_inside_tree():
		return
	who.get_tree().create_timer(randf_range(0.5, 0.62), false).timeout.connect(func():
		if is_instance_valid(who):
			var p = at.call() if at.is_valid() else who.global_position
			Sfx.play_at(pick("body_fall"), p, -3.0, randf_range(0.9, 1.08)))

static func shell(world: Node, at: Vector3, shotgun := false) -> void:
	var hard: bool = Game.interior() or (Game.main and Game.main.chunks and Game.area == "world" and Game.main.chunks.road_at(at.x, at.z) > 0.4)
	world.get_tree().create_timer(randf_range(0.42, 0.55), false).timeout.connect(func():
		Sfx.play_at(pick("shell_hard" if hard else "shell_dirt"), at + Vector3.DOWN * 1.2, -13.0 if hard else -16.0, (0.62 if shotgun else 1.0) * randf_range(0.92, 1.1)))
