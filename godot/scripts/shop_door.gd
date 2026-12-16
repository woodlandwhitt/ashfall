# (build 59) Ian: "working doors". A shop's front door in 1923 Meridian: a panelled leaf with a glass upper half and a
# brass knob, on hinges at its left jamb. It swings in as you walk up to it (the shop bell rings), stays open while
# you're in the doorway, and swings shut behind you. No loading, no card: the room is right there behind it. It has
# no collision of its own, so it can never shut you in or out; it's always open when you're close enough to touch it.
class_name ShopDoor
extends Node3D

var pivot: Node3D
var ang := 0.0
var near := false
var was_open := false

static func make(w: float, h: float) -> ShopDoor:
	var d := ShopDoor.new()
	d.name = "ShopDoor"
	d.pivot = Node3D.new()
	d.pivot.position = Vector3(-w * 0.5, 0, 0)
	d.add_child(d.pivot)
	var k := Frontier.Kit.new()
	var cx := w * 0.5
	k.box("door_wood", Vector3(cx, h * 0.25, 0), Vector3(w - 0.04, h * 0.5, 0.05), 0)
	k.box("door_wood", Vector3(cx, h - 0.06, 0), Vector3(w - 0.04, 0.12, 0.05), 0)
	for sx: float in [0.06, w - 0.06]:
		k.box("door_wood", Vector3(sx, h * 0.75, 0), Vector3(0.12, h * 0.5, 0.05), 0)
	k.box("glass_clear", Vector3(cx, h * 0.74, 0), Vector3(w - 0.2, h * 0.46, 0.02), 0)
	k.box("door_wood", Vector3(cx, h * 0.25, 0.03), Vector3(w - 0.3, h * 0.3, 0.02), 0)
	k.box("door_wood", Vector3(w - 0.12, h * 0.42, 0.06), Vector3(0.06, 0.06, 0.08), 0)
	k.box("door_wood", Vector3(w - 0.12, h * 0.42, -0.06), Vector3(0.06, 0.06, 0.08), 0)
	var lf := Node3D.new()
	d.pivot.add_child(lf)
	k.commit(lf)
	for mi in lf.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).visibility_range_end = 28.0
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return d

# open when you're within a couple of metres of the doorway (and the town isn't stopped), shut otherwise
func tick(d: float, pp: Vector3, live: bool) -> void:
	var dd := global_position.distance_to(Vector3(pp.x, global_position.y, pp.z))
	var want := live and dd < 2.4
	var target := 1.5 if want else 0.0
	if want != was_open:
		was_open = want
		Sfx.play_at("k_door_open" if want else "k_door_close", global_position + Vector3.UP * 1.2, -8.0, 1.1)
	ang = move_toward(ang, target, d * (2.6 if want else 1.6))
	# it swings away from the street: in
	pivot.rotation.y = ang
