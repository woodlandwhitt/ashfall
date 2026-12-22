# Steady frame rate (build 96; built again in build 101). An even 30 looks smoother than a rate that wanders between 38
# and 55, where some frames stay on the screen twice as long as others; so the game holds a rate the phone's screen
# divides evenly into (60 and 30; 60, 40 and 30 on a 120 Hz screen) and the phone can keep up, and changes it rarely.
#  - Frames arriving late, for a second and not for one hitch (a chunk coming in doesn't count), are the only reason
#    to give anything up. (Not the graphics chip's time by itself: a phone slows its chip down to fill the time it's
#    given, so an easy frame can measure as a nearly full one.)
#  - What's given up depends on the preset. Ultra keeps its picture: the rate comes down first, to 30 at the least,
#    and only if 30 can't be held does the 3D picture's resolution. Low to High keep their rate: the resolution comes
#    down first, if it's the graphics chip that's behind.
#  - The resolution goes to where it's needed in one step (every change makes the screen's buffers over again, a hitch
#    of its own; build 96 took them 5% a second).
#  - After a while with nothing late it tries one step back up. If that doesn't hold, it goes back and waits twice as
#    long before the next try.
#  - (build 103) Holding 30 with the game's own work the slow part, the world moves in thirty steps a second, not sixty:
#    two steps went into every picture, each with everybody's thinking and walking in it. What you see is drawn between
#    steps (player._smooth_off), so it stays even. Sixty again when there's time to spare, or a higher rate is held.
extends Node

const WINDOW := 0.5       # seconds a judgement is made over
const HOLD := 5.0         # seconds with nothing late before trying a step up, at first
const HOLD_MAX := 240.0
var on := true
var ceiling := 0.78       # the preset's own resolution
var floor_ := 0.5         # the lowest it may go
var keep_look := false    # the rate gives way before the resolution (Ultra)
var scale := 0.78         # what's drawn at now
var rates: Array = [60]   # the rates that may be held, highest first
var ri := 0               # the one held now
var last_gpu := 0.0
var last_cpu := 0.0
var last_late := 0.0
var changes := 0
var steps := 60           # the world's steps a second
var _ease := 0.0          # seconds the work has been light, at thirty steps
var apply_on := true      # (tests judge without touching the screen)
var _t := 0.0
var _n := 0
var _g := 0.0
var _c := 0.0
var _late := 0
var _strikes := 0
var _calm := 0.0
var _hold := HOLD
var _tried := 0.0         # seconds since the last step up (0: none to judge)
var _skip := 0.0          # seconds to leave alone after a change
# this frame's own work: from its first physics step (or its process) to the start of drawing
var _t0 := 0
var _cpu_ms := 0.0

func _ready() -> void:
	process_priority = 200
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_tree().physics_frame.connect(_begin)
	get_tree().process_frame.connect(_begin)
	RenderingServer.frame_pre_draw.connect(_drawing)

func _begin() -> void:
	if _t0 == 0:
		_t0 = Time.get_ticks_usec()

func _drawing() -> void:
	if _t0 > 0:
		_cpu_ms = (Time.get_ticks_usec() - _t0) / 1000.0
	_t0 = 0

# the rates between 30 (or near it) and the cap that a screen shows evenly, the cap itself first
static func even_rates(cap: int, refresh: float) -> Array:
	var hz := refresh if refresh > 20.0 else 60.0
	var top := cap if cap > 0 else roundi(hz)
	var out: Array = [mini(top, roundi(hz))]
	for k in range(1, 9):
		var r := roundi(hz / k)
		if r < int(out.back()) - 2 and r >= 29:
			out.append(r)
	if int(out.back()) > 33:
		out.append(30)
	return out

# Quality.apply: the preset or a setting changed
func configure(enabled: bool, top: float, fps_cap: int, look_first := false, refresh := -1.0) -> void:
	on = enabled
	ceiling = top
	scale = top
	keep_look = look_first
	floor_ = minf(0.6 if look_first else 0.5, top)
	rates = even_rates(fps_cap, refresh if refresh > 0.0 else DisplayServer.screen_get_refresh_rate())
	if not on:
		rates = [fps_cap]
	ri = 0
	_hold = HOLD
	_tried = 0.0
	_reset()
	_skip = 1.0
	_apply()

func rate() -> int:
	return int(rates[ri])

func _reset() -> void:
	_t = 0.0
	_n = 0
	_g = 0.0
	_c = 0.0
	_late = 0
	_strikes = 0
	_calm = 0.0

func _exit_tree() -> void:
	Engine.physics_ticks_per_second = 60

func _process(d: float) -> void:
	if not on:
		return
	# (a loading screen, or the game stopped: nothing to learn from)
	if LoadScreen._it != null and is_instance_valid(LoadScreen._it) and LoadScreen._it.visible:
		_reset()
		_skip = 1.5
		return
	var rid := get_viewport().get_viewport_rid()
	feed(RenderingServer.viewport_get_measured_render_time_gpu(rid), _cpu_ms + RenderingServer.viewport_get_measured_render_time_cpu(rid), d * 1000.0)

# one frame: the graphics chip's time, the game's own work, and how long since the frame before (ms)
func feed(gpu_ms: float, cpu_ms: float, gap_ms: float) -> void:
	var dt := minf(gap_ms, 250.0) / 1000.0
	if _skip > 0.0:
		_skip -= dt
		return
	var budget := 1000.0 / float(rate())
	# (a phone that doesn't measure its chip reads 0: a late frame the game's own work doesn't explain is the chip's)
	if gpu_ms <= 0.0:
		gpu_ms = gap_ms if gap_ms > budget * 1.2 and cpu_ms < gap_ms * 0.6 else 0.0
	_g += gpu_ms
	_c += cpu_ms
	_n += 1
	if gap_ms > budget * 1.3:
		_late += 1
	_t += dt
	if _tried > 0.0:
		_tried += dt
		if _tried > 12.0:
			# the last step up has held
			_tried = 0.0
			_hold = HOLD
	if _t < WINDOW or _n < 4:
		return
	last_gpu = _g / _n
	last_cpu = _c / _n
	last_late = float(_late) / _n
	var span := _t
	_pace(budget, span)
	_t = 0.0
	_n = 0
	_g = 0.0
	_c = 0.0
	_late = 0
	# (more than one frame in eight late, two judgements running)
	if last_late > 0.125:
		_strikes += 1
		_calm = 0.0
		if _strikes >= 2:
			_down(budget)
	else:
		_strikes = 0
		_calm = _calm + span if last_late <= 0.04 else 0.0
		if _calm >= _hold:
			_up()

func _pace(budget: float, span: float) -> void:
	var was := steps
	if rate() > 33:
		steps = 60
	elif steps == 60 and last_cpu > budget * 0.6:
		steps = 30
		_ease = 0.0
	elif steps == 30:
		_ease = _ease + span if last_cpu < budget * 0.28 else 0.0
		if _ease > 15.0:
			steps = 60
	if steps != was and apply_on and is_inside_tree():
		Engine.physics_ticks_per_second = steps

func _down(budget: float) -> void:
	_strikes = 0
	if _tried > 0.0:
		# the step up just tried didn't hold: longer before the next
		_hold = minf(_hold * 2.0, HOLD_MAX)
		_tried = 0.0
	var chip := last_gpu > budget * 0.8 and last_gpu > last_cpu
	var can_res := chip and scale > floor_ + 0.001
	var can_rate := ri < rates.size() - 1
	if can_rate and (keep_look or not can_res):
		ri += 1
	elif can_res:
		# to where the chip has a sixth of the time to spare, the picture's pixels being most of its work
		var want := scale * sqrt(budget * 0.84 / maxf(last_gpu, 0.1))
		scale = clampf(snappedf(minf(want, scale - 0.05), 0.05), floor_, ceiling)
	else:
		return
	_changed()

func _up() -> void:
	_calm = 0.0
	if keep_look and scale < ceiling - 0.001:
		scale = minf(ceiling, scale + 0.1)
	elif ri > 0:
		ri -= 1
	elif scale < ceiling - 0.001:
		scale = minf(ceiling, scale + 0.1)
	else:
		return
	_tried = 0.001
	_changed()

func _changed() -> void:
	changes += 1
	_reset()
	_skip = 0.6
	_apply()

func _apply() -> void:
	if not apply_on or not is_inside_tree():
		return
	if not is_equal_approx(get_viewport().scaling_3d_scale, scale):
		get_viewport().scaling_3d_scale = scale
	if not on or rate() > 33:
		steps = 60
	if Engine.physics_ticks_per_second != steps:
		Engine.physics_ticks_per_second = steps
	if Engine.max_fps != rate():
		Engine.max_fps = rate()
