# build 32: where a frame's time went (the hitch hunt): systems add what they spent, the hitch test reads it each frame
class_name Prof
extends RefCounted

static var on := false
static var acc := {}

static func add(k: String, us: int) -> void:
	if on:
		acc[k] = int(acc.get(k, 0)) + us

static func take() -> Dictionary:
	var a := acc
	acc = {}
	return a
