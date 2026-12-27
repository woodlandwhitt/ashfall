extends Control
# (build 80: "gun wise", "interface") four short ticks round the crosshair that open with how far your next shot may
# stray: wider on the move and as held fire heats the barrel, closing again as it settles, tighter crouched. Gone with
# a blade or bare hands, and with the gun put away.

var gap := 10.0
var reload_k := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(d: float) -> void:
	if Game.paused or (Game.main and Game.main.in_dialog()):
		visible = false
		return
	var p = Game.player
	var want := -1.0
	if p != null and is_instance_valid(p) and p.has_method("cur_spread") and not p.holstered:
		var s: float = p.cur_spread()
		var cam := get_viewport().get_camera_3d()
		if s > 0.0 and cam:
			# the cone a shot may stray in, as it falls on the screen
			var focal := get_viewport().get_visible_rect().size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
			want = clampf(5.0 + tan(s) * focal, 6.0, 70.0)
	# (build 86) reloading: a ring fills round the crosshair as the new magazine goes in
	var rl := 0.0
	if p != null and is_instance_valid(p) and p.reload_t > 0.0:
		rl = clampf(1.0 - p.reload_t / maxf(0.05, p.reload_total), 0.0, 1.0)
	if rl != reload_k:
		reload_k = rl
		queue_redraw()
	visible = want > 0.0 or rl > 0.0
	if want > 0.0:
		var g := lerpf(gap, want, 1.0 - exp(-16.0 * d))
		if absf(g - gap) > 0.05:
			gap = g
			queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	if reload_k > 0.0:
		draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU, 48, Color(0, 0, 0, 0.35), 4.0)
		draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * reload_k, 48, Color(1.0, 0.85, 0.45, 0.9), 3.0)
		return
	var col := Color(1, 1, 1, 0.75)
	var sh := Color(0, 0, 0, 0.5)
	var L := 7.0
	for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var a: Vector2 = c + v * gap
		var b: Vector2 = c + v * (gap + L)
		draw_line(a + Vector2(1, 1), b + Vector2(1, 1), sh, 2.0)
		draw_line(a, b, col, 2.0)
