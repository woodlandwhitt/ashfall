# (build 51: "the elevator panel talks to me voiced, remove this and redo context menu for elevator. Make it a
# centered menu.") The Spire's freight lift has its own panel now, in the middle of the screen, instead of a
# conversation with a talking box: a brass plate with one polished button a stop, the stop you're at lit and marked,
# the seventh's button under its cross of black tape until you've the service key for the keyhole beside it. Silent
# but for the clicks. Press a floor and the car goes (Main.lift_to); STAY, the back button or Esc closes it.
class_name LiftMenu
extends Control

const BRASS := Color(0.86, 0.68, 0.36)
const BRASS_DK := Color(0.42, 0.3, 0.14)
const PLATE := Color(0.11, 0.09, 0.07)
const INK := Color(0.13, 0.09, 0.05)
# the stops, top to bottom: point id, the button's number, its line, the lift_at flag for being there
# (build 55) and two, three, eight and twelve
const STOPS := [["spire_lift_r", "R", "The roof", 3], ["spire_lift_12", "12", "The Cistern", 8], ["spire_lift_b", "10", "The Duchess's street", 2],
	["spire_lift_8", "8", "The Grow", 7], ["spire_lift_s", "7", "Service — Meridian Atomics", 4], ["spire_lift_a", "4", "The hall", 1],
	["spire_lift_3", "3", "The Flop", 6], ["spire_lift_2", "2", "The Wash", 5], ["spire_lift_l", "L", "Lobby", 0]]

var panel: PanelContainer
var list: VBoxContainer
var scroll: ScrollContainer
var note: Label
var font: SystemFont

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Screens._fill(self, 0, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Oswald", "Roboto Condensed", "DejaVu Sans Condensed", "sans-serif"])
	font.font_weight = 600
	# the room dims behind the panel
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0, 0, 0, 0.45)
	Screens._fill(shade, 0, 0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.visible = false
	add_child(shade)
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PLATE
	sb.border_color = BRASS_DK
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(440, 0)
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := _label("FREIGHT LIFT  ·  THE SPIRE", 24, BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var card := _label("Guild-kept. Please don't jump.", 15, Color(0.7, 0.62, 0.5))
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(card)
	v.add_child(_rule())
	# (build 74) the stops in a box that scrolls if the screen's too short for them all, and the panel kept inside
	# the screen whatever its size (on some phones the bottom stops and STAY ran off it)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	note = _label("", 15, Color(0.82, 0.74, 0.62))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.visible = false
	v.add_child(note)
	v.add_child(_rule())
	var stay := _button("STAY", "", false, close)
	stay.custom_minimum_size = Vector2(0, 46)
	v.add_child(stay)

func _label(t: String, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	return l

func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = BRASS_DK
	r.custom_minimum_size = Vector2(0, 2)
	return r

func _style(bg: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s

# a button: a round brass number on the left and the stop's name
func _button(num: String, text: String, here: bool, f: Callable, taped := false) -> Button:
	var b := Button.new()
	b.text = ("   " + num + "      " + text) if num != "STAY" else "STAY"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if num != "STAY" else HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 21)
	var face := Color(0.22, 0.17, 0.1)
	if here:
		b.add_theme_stylebox_override("normal", _style(Color(0.5, 0.36, 0.12), Color(1.0, 0.84, 0.45)))
		b.add_theme_stylebox_override("disabled", _style(Color(0.5, 0.36, 0.12), Color(1.0, 0.84, 0.45)))
		b.add_theme_color_override("font_disabled_color", Color(1.0, 0.93, 0.75))
		b.disabled = true
	elif taped:
		b.add_theme_stylebox_override("normal", _style(Color(0.08, 0.07, 0.06), Color(0.3, 0.24, 0.16)))
		b.add_theme_stylebox_override("hover", _style(Color(0.1, 0.09, 0.07), Color(0.4, 0.3, 0.18)))
		b.add_theme_stylebox_override("pressed", _style(Color(0.06, 0.05, 0.04), Color(0.3, 0.24, 0.16)))
		b.add_theme_color_override("font_color", Color(0.45, 0.4, 0.34))
		b.add_theme_color_override("font_hover_color", Color(0.55, 0.48, 0.4))
	else:
		b.add_theme_stylebox_override("normal", _style(face, BRASS_DK))
		b.add_theme_stylebox_override("hover", _style(Color(0.3, 0.23, 0.12), BRASS))
		b.add_theme_stylebox_override("pressed", _style(Color(0.6, 0.45, 0.2), BRASS))
		b.add_theme_color_override("font_color", BRASS)
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.55))
		b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Sfx.play("k_metal_click", -6.0, 1.2)
		f.call())
	return b

func is_open() -> bool:
	return panel.visible

# lift_at: the stop you called it from
func open(at: int) -> void:
	# (build 78) not while the scene is being swapped out under it (going to or from 1923)
	if not is_inside_tree():
		return
	for c in list.get_children():
		c.queue_free()
	note.visible = false
	var key: bool = Game.count("sv_key") > 0 or bool(Game.flags.get("sv_in", false))
	for s in STOPS:
		var here: bool = int(s[3]) == at
		var pid: String = s[0]
		var line: String = s[2]
		if pid == "spire_lift_s" and not key and not here:
			# taped over: pressing it only tells you why it won't go
			var b := _button(s[1], "— taped over —", false, func():
				note.text = "The tape is old and the button under it doesn't give. Beside it, a keyhole stamped SERVICE. Someone has scratched into the brass, small: DON'T."
				note.visible = true
				_fit(), true)
			list.add_child(b)
			continue
		if pid == "spire_lift_s" and key:
			line = "Service key — " + ("seven" if Game.flags.get("sv_in", false) else "turn it")
		var label: String = {"spire_lift_r": "Roof", "spire_lift_12": "Twelfth floor", "spire_lift_b": "Tenth floor", "spire_lift_8": "Eighth floor",
			"spire_lift_s": "Seventh floor", "spire_lift_a": "Fourth floor", "spire_lift_3": "Third floor", "spire_lift_2": "Second floor", "spire_lift_l": "Lobby"}[pid]
		var b2 := _button(s[1], line + ("      · you are here" if here else ""), here, func():
			if pid == "spire_lift_s":
				Game.G.setFlag("sv_in", 1)
			close()
			Game.main.lift_to(pid, label))
		list.add_child(b2)
	_fit()
	panel.visible = true
	(get_node("Shade") as Control).visible = true
	Game.paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.main and Game.main.hud:
		Game.main.hud.touch.visible = false
		Game.main.hud.set_prompt("")
	Sfx.play("k_metal_click", -8.0, 0.8)

# the list as tall as its buttons, or as the screen leaves room for (then it scrolls), and the panel centred
func _fit() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport().get_visible_rect().size
	var n := 0
	for c in list.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	var want := n * 40.0 + maxf(0.0, n - 1) * 3.0
	var room := vp.y - 230.0 - (70.0 if note.visible else 0.0)
	scroll.custom_minimum_size = Vector2(0, clampf(want, 120.0, maxf(120.0, room)))
	panel.reset_size()
	panel.position = (vp - panel.size) * 0.5

func close() -> void:
	if not panel.visible:
		return
	panel.visible = false
	(get_node("Shade") as Control).visible = false
	Game.paused = false
	get_tree().paused = false
	if Game.main and Game.main.hud:
		Game.main.hud.touch.visible = Game.main.hud.touch_on
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Game.main.hud.touch_on else Input.MOUSE_MODE_CAPTURED

func _unhandled_key_input(e: InputEvent) -> void:
	if panel.visible and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or e.keycode == KEY_TAB):
		close()
		get_viewport().set_input_as_handled()
