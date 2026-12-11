# (build 43: "redo the scrolling in context menus and item lists so I can drag down or up no problem; inventories
# too") one finger-drag for every list in the game. Put a finger anywhere on a list (on a button, on a label, on the
# gaps between) and drag: the list follows the finger exactly, and carries on a little when you let go. A drag is
# never a tap: the button you started on doesn't fire. Sideways drags are left alone (sliders, the map).
# Each ScrollContainer's own touch-drag is switched off, so the two never fight.
class_name DragScroll
extends Node

const SLOP := 10.0              # px (at 540 high) a finger moves before it's a drag, not a tap
const FRICTION := 4.5           # how fast a fling slows (per second)

static var last_end := 0        # msec a drag ended: taps that land just after it are ignored
static var it: DragScroll

var sc: ScrollContainer = null
var start := Vector2.ZERO
var start_v := 0.0
var dragging := false
var gave_up := false
var held: Array = []            # the buttons under the finger, held off while it drags
var vel := 0.0
var last_y := 0.0
var last_t := 0
var fling: ScrollContainer = null
var pos_f := 0.0

func _ready() -> void:
	it = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_added)
	for n in get_tree().root.find_children("*", "ScrollContainer", true, false):
		_added(n)

func _added(n: Node) -> void:
	if n is ScrollContainer:
		var s := n as ScrollContainer
		s.add_to_group("dscroll")
		s.scroll_deadzone = 100000

static func tap_ok() -> bool:
	return Time.get_ticks_msec() - last_end > 180 and (it == null or not it.dragging)

func _slop() -> float:
	return SLOP * maxf(1.0, get_viewport().get_visible_rect().size.y / 540.0)

func _pick(p: Vector2) -> ScrollContainer:
	var best: ScrollContainer = null
	var bl := -100000
	var bd := -1
	for n in get_tree().get_nodes_in_group("dscroll"):
		var s := n as ScrollContainer
		if s == null or not s.is_visible_in_tree() or not s.get_global_rect().has_point(p):
			continue
		if s.get_v_scroll_bar().max_value <= s.size.y + 1.0:
			continue
		var cl := s.get_canvas_layer_node()
		var layer := cl.layer if cl else 0
		var depth := 0
		var q: Node = s
		while q:
			depth += 1
			q = q.get_parent()
		if layer > bl or (layer == bl and depth > bd):
			best = s
			bl = layer
			bd = depth
	return best

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			fling = null
			vel = 0.0
			sc = _pick(e.position)
			start = e.position
			dragging = false
			gave_up = false
			if sc:
				start_v = float(sc.scroll_vertical)
				pos_f = start_v
				last_y = e.position.y
				last_t = Time.get_ticks_usec()
		else:
			if dragging:
				last_end = Time.get_ticks_msec()
				if absf(vel) > 120.0:
					fling = sc
					pos_f = float(sc.scroll_vertical)
				_release.call_deferred()
			sc = null
			dragging = false
	elif e is InputEventMouseMotion and sc and not gave_up and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var d: Vector2 = e.position - start
		if not dragging:
			if d.length() < _slop():
				return
			if absf(d.x) > absf(d.y) * 1.3:
				gave_up = true          # sideways: a slider's, not ours
				return
			dragging = true
			_hold()
			start = e.position
			start_v = float(sc.scroll_vertical)
			d = Vector2.ZERO
		var now := Time.get_ticks_usec()
		var dt := maxf(0.001, (now - last_t) / 1e6)
		var v: float = -(e.position.y - last_y) / dt
		vel = lerpf(vel, v, 0.35)
		last_y = e.position.y
		last_t = now
		pos_f = start_v - d.y
		sc.scroll_vertical = int(round(pos_f))
		get_viewport().set_input_as_handled()

# the buttons under the finger stop being pressed (they'd fire on release): disabled for the drag, back after it
func _hold() -> void:
	held.clear()
	for b in sc.find_children("*", "BaseButton", true, false):
		var bb := b as BaseButton
		if not bb.disabled and bb.is_visible_in_tree() and bb.get_global_rect().has_point(start):
			bb.disabled = true
			held.append(bb)

func _release() -> void:
	for b in held:
		if is_instance_valid(b):
			(b as BaseButton).disabled = false
	held.clear()

func _process(dt: float) -> void:
	if fling == null:
		return
	if not is_instance_valid(fling) or not fling.is_visible_in_tree():
		fling = null
		return
	pos_f += vel * dt
	vel *= exp(-FRICTION * dt)
	var mx := fling.get_v_scroll_bar().max_value - fling.size.y
	if pos_f < 0.0 or pos_f > mx:
		pos_f = clampf(pos_f, 0.0, mx)
		vel = 0.0
	fling.scroll_vertical = int(round(pos_f))
	if absf(vel) < 15.0:
		fling = null
