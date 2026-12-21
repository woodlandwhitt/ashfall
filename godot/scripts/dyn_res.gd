# (build 96, frame rate) Steady frame rate: when the phone's graphics chip can't finish a frame in time (a busy
# street, a sunset, a crowd), the 3D picture is drawn at a slightly lower resolution until it can, then brought back
# up. It only acts on the graphics chip's own measured time, so a frame held up by something else (a chunk coming
# in, a save) doesn't blur the picture. Between the preset's resolution and 50%, in steps of 5%, at most once a second.
extends Node

const FLOOR := 0.5
const STEP := 0.05
var on := true
var ceiling := 0.78       # the preset's own resolution
var scale := 0.78         # what's drawn at now
var target_ms := 16.7
var _sum := 0.0
var _n := 0
var _t := 0.0
var _calm := 0            # windows in a row with time to spare
var last_gpu := 0.0
var changes := 0

func _ready() -> void:
	process_priority = 200
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

# Quality.apply: the preset or a setting changed
func configure(enabled: bool, top: float, fps_cap: int) -> void:
	on = enabled
	ceiling = top
	scale = top
	target_ms = 1000.0 / float(fps_cap if fps_cap > 0 else 60)
	_sum = 0.0
	_n = 0
	_calm = 0
	_apply()

func _process(d: float) -> void:
	if not on:
		return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if g <= 0.0:
		return
	feed(g, d)

# one frame's graphics time (ms); a decision once a second
func feed(gpu_ms: float, d: float) -> void:
	_sum += gpu_ms
	_n += 1
	_t += d
	if _t < 1.0:
		return
	_t = 0.0
	last_gpu = _sum / maxf(1.0, float(_n))
	_sum = 0.0
	_n = 0
	var lo := minf(FLOOR, ceiling)
	if last_gpu > target_ms * 0.92 and scale > lo + 0.001:
		scale = maxf(lo, scale - STEP)
		_calm = 0
		changes += 1
		_apply()
	elif last_gpu < target_ms * 0.68 and scale < ceiling - 0.001:
		# (up only after two easy seconds in a row, so it doesn't see-saw)
		_calm += 1
		if _calm >= 2:
			scale = minf(ceiling, scale + STEP)
			_calm = 0
			changes += 1
			_apply()
	else:
		_calm = 0

func _apply() -> void:
	if is_inside_tree():
		get_viewport().scaling_3d_scale = scale
