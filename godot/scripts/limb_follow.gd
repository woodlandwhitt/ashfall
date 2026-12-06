# (build 38) A limb that moves with another: an insect's middle legs keep step with the front leg on the other side
# (the tripod gait), a scorpion's tail sways and coils on its own, a snake's body runs in waves. The rig swings only
# the four named legs; these follow them or the clock.
class_name LimbFollow
extends Node3D

var src: Node3D            # copy this one's swing (times k)
var k := 1.0
var mode := ""             # "", "tail" (sway and coil), "slither" (a wave down the body, index i)
var i := 0
var base := Vector3.ZERO
var _t := 0.0

func _ready() -> void:
	base = rotation
	_t = randf() * 10.0

func _process(d: float) -> void:
	_t += d
	match mode:
		"tail":
			rotation = base + Vector3(sin(_t * 1.7 + i * 0.6) * 0.08, sin(_t * 0.9 + i * 0.5) * 0.12, 0.0)
		"slither":
			rotation = base + Vector3(0.0, sin(_t * 4.2 - i * 0.9) * 0.42, 0.0)
		_:
			if src:
				rotation = base + Vector3(src.rotation.x - _src_base(), 0.0, 0.0) * k

var _sb := INF
func _src_base() -> float:
	if _sb == INF:
		_sb = 0.0
	return _sb
