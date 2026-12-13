# (build 55: "make the entrances and exits doors that crack open, then the loading screen occurs, not a marker") The
# twenty-one buildings you can go into had a dark hole in their front wall, and a plank slab for a door inside: each
# now has a real door hung in it on both sides (PassDoor), which cracks open when you go through and swings to behind
# you where you come out. The old slabs are cut out of the map (Game._world_erase, _cells_erase); the places are in
# data/cells.json ("pd" the street side, "pi" the room side, each with the slab it replaces).
class_name CellDoors
extends Node3D

static func slab_box(b: Array) -> AABB:
	return AABB(Vector3(float(b[0]) - 0.08, float(b[4]) - 0.02, float(b[2]) - 0.08),
		Vector3(float(b[1]) - float(b[0]) + 0.16, float(b[5]) - float(b[4]) + 0.08, float(b[3]) - float(b[2]) + 0.16))

static func build(parent: Node) -> CellDoors:
	var n := CellDoors.new()
	n.name = "CellDoors"
	parent.add_child(n)
	var key := "pd" if Game.area == "world" else ("pi" if Game.area == "cells" else "")
	if key == "":
		return n
	var styles := {"office": "wood", "saloon": "wood", "store": "wood", "clinic": "steel", "workshop": "steel",
		"tech": "steel", "lab": "steel", "storage": "steel"}
	for C in Game.CELLS:
		if not C.has(key):
			continue
		var p: Dictionary = C[key]
		var d := PassDoor.make(float(p.w), float(p.h), String(styles.get(String(C.get("kind", "")), "wood")))
		d.position = Vector3(float(p.x), float(p.y), float(p.z))
		d.rotation.y = float(p.yaw)
		n.add_child(d)
		# (they're everywhere in the valley: drawn only near)
		for mi in d.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).visibility_range_end = 90.0
	return n
