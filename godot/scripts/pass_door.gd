# (build 54: "make the entrances and exits doors that crack open, then the loading screen occurs, not a marker") A
# real door where a passage is: a frame and a leaf on its hinges. Used, it cracks open toward the dark with a creak
# and a breath of air, and then the card comes down; where you come out, the door you came through swings to behind
# you. Built in place by whatever owns the passage (Halcyon's stairhead and its lobby stair, the Blue Heron's back
# door, the clock tower's foot and its top); the passage itself is the story's passTo, found by being nearest.
class_name PassDoor
extends Node3D

static var all: Array = []
var pivot: Node3D
var side := 1.0
var open_to := 0.62

# w x h, its face toward +z (the side you stand on); style: steel, wood or green (a lab door, painted)
# (build 55) dark: a short black recess behind it for the leaf to swing into (leave it off where the far side is a real
# room you can see, like the Heron behind Sal's)
static func make(w: float, h: float, style := "steel", hinge_left := true, dark := true) -> PassDoor:
	var d := PassDoor.new()
	d._build(w, h, style, hinge_left, dark)
	return d

func _build(w: float, h: float, style: String, hinge_left: bool, dark := true) -> void:
	name = "PassDoor"
	side = 1.0 if hinge_left else -1.0
	var leaf_mat: String = {"steel": "door_steel", "wood": "door_wood", "city": "oak", "green": "green_paint"}.get(style, "door_steel")
	var frame_mat := "limestone" if style == "city" else ("metal_dk" if style != "wood" else "plank_dk")
	var k := Frontier.Kit.new()
	k.box(frame_mat, Vector3(-w * 0.5 - 0.07, h * 0.5, 0), Vector3(0.14, h + 0.1, 0.24), 2)
	k.box(frame_mat, Vector3(w * 0.5 + 0.07, h * 0.5, 0), Vector3(0.14, h + 0.1, 0.24), 2)
	k.box(frame_mat, Vector3(0, h + 0.07, 0), Vector3(w + 0.28, 0.14, 0.24), 2)
	k.box(frame_mat, Vector3(0, 0.02, 0.06), Vector3(w + 0.1, 0.04, 0.3), 0)
	# the dark beyond it, for when it opens: (build 55) a recess deep enough for the leaf, which swings away from you
	if dark:
		var dp := w * sin(open_to) + 0.2
		k.box("dark", Vector3(0, h * 0.5, -dp), Vector3(w + 0.2, h + 0.1, 0.04), 0)
		k.box("dark", Vector3(-w * 0.5 - 0.03, h * 0.5, -dp * 0.5), Vector3(0.04, h + 0.1, dp), 0)
		k.box("dark", Vector3(w * 0.5 + 0.03, h * 0.5, -dp * 0.5), Vector3(0.04, h + 0.1, dp), 0)
		k.box("dark", Vector3(0, h + 0.03, -dp * 0.5), Vector3(w + 0.1, 0.04, dp), 0)
	var fr := Node3D.new()
	add_child(fr)
	k.commit(fr)
	pivot = Node3D.new()
	pivot.position = Vector3(-side * w * 0.5, 0, 0)
	add_child(pivot)
	var lk := Frontier.Kit.new()
	var cx := side * w * 0.5
	if style == "city":
		# (build 107) 1923's own: panelled oak
		lk = Dream.kit()
		lk.cell = 0.0
		DreamFit.leaf(lk, w - 0.02, h - 0.02, "oak", false, side)
	else:
		lk.box(leaf_mat, Vector3(cx, h * 0.5, 0), Vector3(w - 0.02, h - 0.02, 0.06), 0)
		if style == "steel" or style == "green":
			lk.box("metal_dk", Vector3(cx, h * 0.5, 0.035), Vector3(w * 0.8, h * 0.82, 0.01), 0)
			lk.box("glass", Vector3(cx, h * 0.72, 0.04), Vector3(w * 0.34, h * 0.18, 0.01), 0)
		else:
			for i in 3:
				lk.box("door_rail", Vector3(cx, h * (0.2 + i * 0.3), 0.035), Vector3(w - 0.12, 0.1, 0.02), 0)
		# the handle, on the side away from the hinges
		lk.box("brass" if style == "wood" else "metal", Vector3(cx + side * (w * 0.5 - 0.12), h * 0.47, 0.08), Vector3(0.04, 0.16, 0.05), 0)
		lk.box("brass" if style == "wood" else "metal", Vector3(cx + side * (w * 0.5 - 0.12), h * 0.47, 0.11), Vector3(0.14, 0.035, 0.035), 0)
	var lf := Node3D.new()
	pivot.add_child(lf)
	lk.commit(lf)
	# the leaf blocks the doorway (you go through it by the card, not on foot)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 0.12)
	cs.shape = bs
	cs.position = Vector3(cx, h * 0.5, 0)
	sb.add_child(cs)
	pivot.add_child(sb)

func _enter_tree() -> void:
	if not all.has(self):
		all.append(self)

func _exit_tree() -> void:
	all.erase(self)

static func nearest(p: Vector3, within := 3.6) -> PassDoor:
	var best: PassDoor = null
	var bd := within
	for d in all:
		if is_instance_valid(d) and d.is_inside_tree():
			var dist: float = (d as PassDoor).global_position.distance_to(p)
			if dist < bd:
				bd = dist
				best = d
	return best

# the crack: the latch, then the leaf swung in a hand's breadth and on to a third of the way, a creak, air
func crack() -> void:
	Sfx.play_at("k_metal_click", global_position + Vector3.UP, 0.0, 0.9)
	Sfx.play_at("o_bigdoor", global_position + Vector3.UP, -6.0, 1.5)
	var tw := create_tween()
	tw.tween_property(pivot, "rotation:y", side * 0.08, 0.16)
	tw.tween_property(pivot, "rotation:y", side * open_to, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished

func shut(instant := false) -> void:
	if instant:
		pivot.rotation.y = 0.0
		return
	var tw := create_tween()
	tw.tween_property(pivot, "rotation:y", 0.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play_at("k_metal_click", global_position + Vector3.UP, 2.0, 0.6))

# where you come out: it's standing ajar as you step through, and swings to behind you
func swing_to() -> void:
	pivot.rotation.y = side * open_to * 0.7
	await get_tree().create_timer(0.35).timeout
	shut()
