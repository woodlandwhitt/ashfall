# Everything on screen: crosshair, FPS, health and ammo, quest tracker, compass, messages, the interaction prompt,
# dialogue, death and pause screens, and the touch controls (stick, look, fire, use, jump, reload, run).
class_name HUD
extends CanvasLayer

var root: Control
var fps_l: Label
var fps2_l: Label     # (build 100) the graphics chip's time and the resolution drawn at, under the frame rate
var quest_l: Label
var hp_bar: ProgressBar
var ammo_l: Label
var stat_l: Label
var prompt_l: Label
var msgs: VBoxContainer
var compass: Control
var radar: Control
var dlg: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_opts: VBoxContainer
var hurt_rect: ColorRect
var dead_panel: PanelContainer
var pause_panel: PanelContainer
var touch: Control
var touch_on := false
var pip
var dev: DevMenu
var screens: Screens
var casino: Casino
var term: Terminal
var lift_menu: LiftMenu
var focus: Focus
var ap_bar: ProgressBar
var clock_t := 0.0
var weapon_l: Label
var font: Font
var fps_acc := 0.0
var fps_n := 0
var fps_min := 999.0
var hitmark: HitMark
var dmgdir: DmgDir
var tgt_box: VBoxContainer
var tgt_name: Label
var tgt_bar: ProgressBar
var tgt = null
var tgt_t := 0.0
var bot_l: Panel
var bot_r: Panel
var sneak_l: Label
var sneak_t := 0.0

const AMBER := Color(0.95, 0.78, 0.45)
const PANEL := Color(0.07, 0.055, 0.04, 0.82)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(DragScroll.new())
	font = ThemeDB.fallback_font
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var th := Theme.new()
	th.default_font_size = 20
	th.set_color("font_color", "Label", AMBER)
	th.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	th.set_constant("outline_size", "Label", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_color = Color(0.55, 0.42, 0.25, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	th.set_stylebox("panel", "PanelContainer", sb)
	var bn := StyleBoxFlat.new()
	bn.bg_color = Color(0.16, 0.12, 0.08, 0.95)
	bn.set_corner_radius_all(5)
	bn.set_content_margin_all(10)
	var bh := bn.duplicate()
	bh.bg_color = Color(0.32, 0.22, 0.12, 0.98)
	th.set_stylebox("normal", "Button", bn)
	th.set_stylebox("hover", "Button", bh)
	th.set_stylebox("pressed", "Button", bh)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", AMBER)
	th.set_color("font_hover_color", "Button", Color(1, 0.92, 0.7))
	th.set_font_size("font_size", "Button", 21)
	root.theme = th

	hurt_rect = ColorRect.new()
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.color = Color(0.6, 0.0, 0.0, 0.0)
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt_rect)

	var cross := Label.new()
	cross.text = "+"
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.add_theme_color_override("font_color", Color(1.0, 0.94, 0.79))
	cross.add_theme_font_size_override("font_size", 26)
	_place(cross, Control.PRESET_CENTER, -16, -16, 32, 32)
	root.add_child(cross)
	# (build 80) the ticks that open with the spread
	var ticks: Control = preload("res://scripts/cross_ticks.gd").new()
	_place(ticks, Control.PRESET_CENTER, -100, -100, 200, 200)
	root.add_child(ticks)

	fps_l = _label(Vector2(0, 8), 18)
	fps_l.visible = Settings.flag("fps")
	_place(fps_l, Control.PRESET_TOP_RIGHT, -330, 14, 180, 24)
	fps_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps2_l = _label(Vector2(0, 8), 14)
	fps2_l.visible = fps_l.visible
	_place(fps2_l, Control.PRESET_TOP_RIGHT, -480, 36, 330, 20)
	fps2_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps2_l.modulate = Color(1, 1, 1, 0.75)

	quest_l = _label(Vector2(18, 14), 18)
	quest_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.68))
	quest_l.add_theme_stylebox_override("normal", _readout(true))
	root.resized.connect(_fit_tracker)

	msgs = VBoxContainer.new()
	msgs.position = Vector2(18, 84)
	msgs.size = Vector2(440, 200)
	_fit_tracker()
	msgs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(msgs)

	compass = Compass.new()
	_place(compass, Control.PRESET_CENTER_TOP, -220, 10, 440, 34)
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(compass)

	# dark backing behind the corner readouts, so text stays legible over bright ground
	for side in [0, 1]:
		var bp := Panel.new()
		var bs := StyleBoxFlat.new()
		bs.bg_color = Color(0.04, 0.03, 0.02, 0.72)
		bs.set_corner_radius_all(8)
		bp.add_theme_stylebox_override("panel", bs)
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if side == 0:
			_place(bp, Control.PRESET_BOTTOM_LEFT, 10, -100, 300, 92)
			bot_l = bp
		else:
			_place(bp, Control.PRESET_BOTTOM_RIGHT, -250, -94, 240, 86)
			bot_r = bp
		root.add_child(bp)
	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	_place(hp_bar, Control.PRESET_BOTTOM_LEFT, 20, -42, 260, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.78, 0.3, 0.18)
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	hp_bar.add_theme_stylebox_override("fill", fill)
	hp_bar.add_theme_stylebox_override("background", bg)
	root.add_child(hp_bar)
	ap_bar = ProgressBar.new()
	ap_bar.show_percentage = false
	_place(ap_bar, Control.PRESET_BOTTOM_LEFT, 20, -20, 260, 8)
	var afill := StyleBoxFlat.new()
	afill.bg_color = Color(0.45, 0.9, 0.55)
	afill.set_corner_radius_all(3)
	ap_bar.add_theme_stylebox_override("fill", afill)
	ap_bar.add_theme_stylebox_override("background", bg)
	root.add_child(ap_bar)
	stat_l = _label(Vector2(20, -94), 16)
	_place(stat_l, Control.PRESET_BOTTOM_LEFT, 20, -94, 280, 48)
	stat_l.autowrap_mode = TextServer.AUTOWRAP_WORD

	ammo_l = _label(Vector2(0, 0), 26)
	_place(ammo_l, Control.PRESET_BOTTOM_RIGHT, -190, -52, 170, 36)
	ammo_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# tap the count to change ammo type (standard / FMJ / explosive)
	ammo_l.mouse_filter = Control.MOUSE_FILTER_STOP
	ammo_l.gui_input.connect(_ammo_tap)

	weapon_l = _label(Vector2.ZERO, 17)
	_place(weapon_l, Control.PRESET_BOTTOM_RIGHT, -244, -86, 226, 26)
	weapon_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hitmark = HitMark.new()
	_place(hitmark, Control.PRESET_CENTER, -40, -40, 80, 80)
	hitmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hitmark)
	dmgdir = DmgDir.new()
	dmgdir.set_anchors_preset(Control.PRESET_FULL_RECT)
	dmgdir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dmgdir)
	tgt_box = VBoxContainer.new()
	_place(tgt_box, Control.PRESET_CENTER_TOP, -150, 52, 300, 40)
	tgt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tgt_box.add_theme_constant_override("separation", 2)
	root.add_child(tgt_box)
	tgt_name = Label.new()
	tgt_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tgt_name.add_theme_font_size_override("font_size", 16)
	tgt_box.add_child(tgt_name)
	tgt_bar = ProgressBar.new()
	tgt_bar.show_percentage = false
	tgt_bar.custom_minimum_size = Vector2(300, 9)
	var tf := StyleBoxFlat.new()
	tf.bg_color = Color(0.85, 0.25, 0.15)
	tf.set_corner_radius_all(2)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0, 0, 0, 0.6)
	tb.set_corner_radius_all(2)
	tgt_bar.add_theme_stylebox_override("fill", tf)
	tgt_bar.add_theme_stylebox_override("background", tb)
	tgt_box.add_child(tgt_bar)
	tgt_box.visible = false
	sneak_l = Label.new()
	sneak_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sneak_l.add_theme_font_size_override("font_size", 18)
	_place(sneak_l, Control.PRESET_CENTER, -150, -70, 300, 28)
	sneak_l.visible = false
	root.add_child(sneak_l)
	prompt_l = _label(Vector2.ZERO, 22)
	_place(prompt_l, Control.PRESET_CENTER, -300, 40, 600, 44)
	prompt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_l.add_theme_stylebox_override("normal", _readout(false))
	prompt_l.visible = false

	touch_on = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")
	touch = TouchPad.new()
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch.visible = touch_on
	root.add_child(touch)

	var pb := Button.new()
	pb.text = "II"
	_place(pb, Control.PRESET_TOP_RIGHT, -66, 8, 52, 44)
	pb.pressed.connect(toggle_pause)
	root.add_child(pb)

	var pip_b := Button.new()
	pip_b.text = "PIP"
	_place(pip_b, Control.PRESET_TOP_RIGHT, -136, 8, 62, 44)
	pip_b.pressed.connect(toggle_pip)
	root.add_child(pip_b)
	pip = preload("res://scripts/pipmenu.gd").new()
	root.add_child(pip)
	dev = DevMenu.new()
	root.add_child(dev)
	focus = Focus.new()
	root.add_child(focus)
	screens = Screens.new()
	root.add_child(screens)
	casino = Casino.new()
	root.add_child(casino)
	term = Terminal.new()
	root.add_child(term)
	lift_menu = LiftMenu.new()
	root.add_child(lift_menu)
	_combat_readouts = [cross, ticks, bot_l, hp_bar, ap_bar, stat_l, weapon_l, ammo_l]
	_build_dialogue()
	# (build 42: "load from last save when dead") the last save first; getting dragged back to town still there
	dead_panel = _center_panel("You died", [["Load last save", func():
			var last := screens.latest_save()
			if last == "":
				Game.main.respawn()
				return
			show_dead(false)
			LoadScreen.it().begin("Picking up where you left off")
			Game.load_game(last)], ["Get up (back in town)", func(): Game.main.respawn()]])
	pause_panel = _center_panel("Paused", [["Resume", toggle_pause], ["Save game", _save_now], ["Load game", func():
			pause_panel.visible = false
			screens.open_load(func():
				screens.close()
				pause_panel.visible = true)], ["Settings", _open_settings],
		["Developer", func(): toggle_pause(); toggle_dev()], ["Forge mode", func(): toggle_pause(); Game.main.forge.toggle()],
		["Main menu", func(): toggle_pause(); screens.open_title()]])
	settings_panel = _center_panel("Settings", [["Graphics", _open_gfx], ["Difficulty", func(): Difficulty.set_level((Difficulty.level() + 1) % Difficulty.NAMES.size()); _settings_labels()], ["Camera: first / third person", func(): Game.player.toggle_view(); _settings_labels()],
		["DEV button on screen", func(): _flip_setting("dev")], ["FORGE button on screen", func(): _flip_setting("forge")], ["FPS counter", func(): _flip_setting("fps")], ["Back", func(): settings_panel.visible = false; pause_panel.visible = true]])
	settings_panel.offset_top = -290
	settings_panel.offset_bottom = 290
	Settings.load_all()
	Settings.apply_audio()
	_gfx_label()

	Game.message.connect(add_msg)
	Game.stats_changed.connect(refresh)
	Game.quest_changed.connect(refresh)
	refresh()

# anchors plus explicit offsets, so placement doesn't depend on the screen size at the moment it is built
func _place(c: Control, preset: int, x: float, y: float, w: float, h: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = x
	c.offset_top = y
	c.offset_right = x + w
	c.offset_bottom = y + h

func _ammo_tap(ev: InputEvent) -> void:
	var down: bool = (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed)
	if not down or Game.player == null:
		return
	var was := Game.loaded_ammo()
	var v := Game.cycle_ammo()
	if v == "" or (v == was and Game.mag >= Game.mag_size):
		Game.msg("No other rounds for this gun")
		return
	Game.msg("Loading " + Game.iname(v))
	Game.player.reload()
	refresh()

func _label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l

func _center_panel(title: String, buttons: Array) -> PanelContainer:
	var p := PanelContainer.new()
	_place(p, Control.PRESET_CENTER, -240, -230, 480, 460)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var l := Label.new()
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 24)
	v.add_child(l)
	for b in buttons:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 54)
		bt.pressed.connect(b[1])
		v.add_child(bt)
	p.visible = false
	root.add_child(p)
	return p

var _combat_readouts: Array = []

func _build_dialogue() -> void:
	dlg = PanelContainer.new()
	dlg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var panel := _readout(true)
	panel.bg_color = Color(0.065, 0.05, 0.035, 0.96)
	panel.set_content_margin_all(14)
	dlg.add_theme_stylebox_override("panel", panel)
	dlg.offset_top = -330
	dlg.offset_left = 60
	dlg.offset_right = -60
	dlg.offset_bottom = -16
	# (build 32) the lines and choices scroll inside the panel, and the panel is sized to what it holds once it's laid
	# out: estimated from the text's length, it ran off the bottom of a phone's screen with three long choices
	dlg_sc = ScrollContainer.new()
	dlg_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dlg.add_child(dlg_sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_sc.add_child(v)
	dlg_v = v
	dlg_name = Label.new()
	dlg_name.add_theme_font_size_override("font_size", 22)
	dlg_name.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	v.add_child(dlg_name)
	dlg_text = Label.new()
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	dlg_text.add_theme_color_override("font_color", Color(0.93, 0.89, 0.8))
	dlg_text.custom_minimum_size = Vector2(0, 44)
	v.add_child(dlg_text)
	dlg_opts = VBoxContainer.new()
	dlg_opts.add_theme_constant_override("separation", 6)
	v.add_child(dlg_opts)
	dlg.visible = false
	root.add_child(dlg)

func show_dialogue(who: String, text: String, opts: Array, cb: Callable) -> void:
	if not is_inside_tree():
		return
	for node in _combat_readouts:
		node.visible = false
	bot_r.visible = false
	dlg.visible = true
	dlg_name.text = who
	dlg_text.text = text
	for c in dlg_opts.get_children():
		c.queue_free()
	for i in opts.size():
		var b := Button.new()
		b.text = "> " + String(opts[i].t)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 46)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = opts[i].get("off", false)
		b.pressed.connect(cb.bind(i))
		dlg_opts.add_child(b)
	# grow upward to fit long lines and many options (a first guess now, the real size once laid out)
	var vh := get_viewport().get_visible_rect().size.y
	var lines := ceilf(text.length() / 95.0)
	dlg.offset_top = -clampf(150.0 + lines * 30.0 + opts.size() * 56.0, 220.0, vh - 24.0)
	_fit_dialogue.call_deferred()
	touch.visible = false
	prompt_l.visible = false
	prompt_l.text = ""

var dlg_sc: ScrollContainer
var dlg_v: VBoxContainer
func _fit_dialogue() -> void:
	await get_tree().process_frame
	if not dlg.visible or dlg_v == null:
		return
	var vh := get_viewport().get_visible_rect().size.y
	var want := dlg_v.get_combined_minimum_size().y + 28.0
	# never higher than the screen less a margin at the top (the objective stays readable over it); scrolls past that
	dlg.offset_top = -clampf(want + 16.0, 160.0, vh - 30.0)
	dlg_sc.scroll_vertical = 0

func hide_dialogue() -> void:
	if not dlg.visible:
		return
	dlg.visible = false
	for node in _combat_readouts:
		node.visible = true
	refresh()
	touch.visible = touch_on

# messages queue up and come in one at a time (a burst of pickups and quest updates no longer piles up on top of
# itself); a repeat of the line just shown counts up instead; at most three at once, always below the objective
var msg_q: Array = []
var msg_gap := 0.0
func add_msg(t: String) -> void:
	if t.begins_with("♪ "):
		_radio_note(t.substr(2))
		return
	for l in msgs.get_children():
		if l.get_meta("base", "") == t and is_instance_valid(l):
			var n: int = l.get_meta("n", 1) + 1
			l.set_meta("n", n)
			(l as Label).text = "%s  x%d" % [t, n]
			(l as Label).modulate.a = 1.0
			return
	if msg_q.size() < 12 and not msg_q.has(t):
		msg_q.append(t)

func _readout(accent: bool) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.046, 0.036, 0.025, 0.73 if accent else 0.60)
	bg.set_corner_radius_all(4)
	if accent:
		bg.border_width_left = 3
		bg.border_color = AMBER
	bg.set_content_margin_all(6.0)
	bg.content_margin_left = 12.0
	return bg

func _fit_tracker() -> void:
	if not msgs:
		return
	var width := clampf(root.size.x * 0.5 - 256.0, 220.0, 500.0)
	quest_l.size = Vector2(width, 0)
	msgs.size.x = width
	for row in msgs.get_children():
		row.custom_minimum_size.x = width

func _msg_tick(d: float) -> void:
	# keep the log under the objective text, however many lines that runs to
	msgs.position.y = quest_l.position.y + maxf(30.0, quest_l.get_minimum_size().y if quest_l.text != "" else 0.0) + 10.0
	msg_gap -= d
	if msg_gap > 0.0 or msg_q.is_empty():
		return
	msg_gap = 0.45
	_show_msg(msg_q.pop_front())

func _show_msg(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.set_meta("base", t)
	l.add_theme_font_size_override("font_size", 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(msgs.size.x, 0)
	l.add_theme_stylebox_override("normal", _readout(false))
	l.add_theme_color_override("font_color", Color(1, 0.94, 0.8))
	msgs.add_child(l)
	while msgs.get_child_count() > 3:
		msgs.get_child(0).free()
	# (build 47: "longer pop-up display in corner") a line stays as long as it takes to read: five seconds for a
	# short one, up to twenty for a long passage
	var words := t.split(" ", false).size()
	var tw := l.create_tween()
	tw.tween_interval(clampf(3.5 + words * 0.3, 5.0, 20.0))
	tw.tween_property(l, "modulate:a", 0.0, 1.5)
	tw.tween_callback(l.queue_free)

# the radio's song title gets its own line under the compass, so it never mixes with quest news
var radio_l: Label
func _radio_note(t: String) -> void:
	if radio_l == null:
		radio_l = Label.new()
		radio_l.add_theme_font_size_override("font_size", 16)
		radio_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		radio_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		radio_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
		radio_l.offset_left = -300
		radio_l.offset_right = 300
		radio_l.offset_top = 64
		radio_l.offset_bottom = 88
		radio_l.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
		radio_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		root.add_child(radio_l)
	radio_l.text = "♪ " + t
	radio_l.modulate.a = 1.0
	var tw := radio_l.create_tween()
	tw.tween_interval(4.5)
	tw.tween_property(radio_l, "modulate:a", 0.0, 1.0)

func refresh() -> void:
	hp_bar.max_value = Game.hp_max
	hp_bar.value = Game.hp
	ap_bar.max_value = Game.ap_max
	ap_bar.value = Game.ap
	var it := Game.item(Game.weapon)
	ammo_l.text = (str(Game.mag) + " / " + str(Game.reserve)) if it.has("mag") else ""
	# (build 80) the count turns amber with a quarter of the magazine left, red when it's empty, and says what to do
	if it.has("mag"):
		var cap := maxi(1, int(it.get("mag", 1)))
		if Game.mag <= 0:
			ammo_l.modulate = Color(1.0, 0.42, 0.36)
			if Game.reserve <= 0:
				ammo_l.text = "NO AMMO"
		elif Game.mag * 4 <= cap:
			ammo_l.modulate = Color(1.0, 0.75, 0.3)
		else:
			ammo_l.modulate = Color.WHITE
	if it.has("mag") and Ammo.CAL.has(String(it.get("ammo", ""))):
		var tag := Ammo.label(Game.loaded_ammo())
		var many := 0
		for v in Ammo.variants(String(it.ammo)):
			if Game.count(v) > 0:
				many += 1
		if tag != "STD" or many > 1:
			ammo_l.text += "  " + tag
	# bare hands and blades need no ammo box: just the name, small, in the corner
	bot_r.visible = it.has("mag") and not dlg.visible
	weapon_l.offset_top = -86.0 if it.has("mag") else -40.0
	weapon_l.offset_bottom = weapon_l.offset_top + 26.0
	weapon_l.text = Game.iname(Game.weapon)
	var stims := int(Game.inv.get("stimpak", 0))
	stat_l.text = "LVL %d   XP %d/%d   CHITS %d" % [Game.level, Game.xp, Game.xp_need(), Game.caps] + ("\nSTIMS " + str(stims) if stims > 0 else "\n") + ("   RAD " + str(int(Game.rad)) if Game.rad >= 1.0 else "")
	var o := Game.current_objective()
	quest_l.visible = not o.is_empty()
	quest_l.text = (String(o.title).to_upper() + "\n" + String(o.text)) if not o.is_empty() else ""
	quest_l.size.y = 0.0

var owned_target := false   # (build 37) what the prompt is on belongs to someone
var _prompt := "\u0001"
var _prompt_owned := false
func set_prompt(t: String) -> void:
	if not dlg.visible:
		# (build 103: only when it's changed; setting the colour afresh had the label laid out again every frame)
		var owned := owned_target and t != ""
		if t == _prompt and owned == _prompt_owned and prompt_l.text == t:
			return
		_prompt = t
		_prompt_owned = owned
		prompt_l.text = t
		prompt_l.visible = not t.is_empty()
		if prompt_l.visible:
			var width := clampf(prompt_l.get_minimum_size().x + 12.0, 100.0, maxf(100.0, root.size.x - 40.0))
			prompt_l.offset_left = -width * 0.5
			prompt_l.offset_right = width * 0.5
		touch.use_label = t
		# taking what isn't yours reads in red, so it's never an accident
		# (build 37: it checked the start of "[USE] Steal..." for "Steal", so it never once turned red)
		var bare := t.trim_prefix("[USE] ")
		var crime := bare.begins_with("Steal") or bare.begins_with("Pickpocket") or bare.begins_with("Pick lock") and owned_target
		touch.set("use_crime", crime)
		touch.queue_redraw()
		prompt_l.add_theme_color_override("font_color", Color(1.0, 0.36, 0.3) if crime else Color(0.95, 0.88, 0.72))

# combat feedback: a cross at the crosshair for every hit (white), critical or head hit (yellow), kill (red)
func hit_marker(kind: String) -> void:
	hitmark.kind = kind
	hitmark.t = 0.32 if kind != "kill" else 0.5
	hitmark.queue_redraw()

# a red wedge at the edge of the screen pointing at whatever just hurt you
# a flashbang going off in front of you: the screen whites out and comes back slowly
var _white: ColorRect
func white_flash(secs: float) -> void:
	if _white == null:
		_white = ColorRect.new()
		_white.color = Color(1, 1, 0.97, 0)
		_white.set_anchors_preset(Control.PRESET_FULL_RECT)
		_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_white)
	_white.color.a = 1.0
	var tw := _white.create_tween()
	tw.tween_interval(secs * 0.35)
	tw.tween_property(_white, "color:a", 0.0, secs * 0.65)
	Sfx.play("heart", -4.0)

func hurt_from(src: Vector3) -> void:
	dmgdir.add(src)

# the name and health of what you're shooting at (the last thing hit, or what's under the crosshair)
func track_target(e, hold := 3.5) -> void:
	tgt = e
	tgt_t = hold

# while sneaking: [ HIDDEN ], [ CAUTION ] (something hostile is close but hasn't seen you) or [ DANGER ]
func _sneak_tick(d: float) -> void:
	var p = Game.player
	sneak_l.visible = p != null and p.crouch and not (pip and pip.visible)
	if not sneak_l.visible:
		return
	sneak_t -= d
	if sneak_t > 0.0:
		return
	sneak_t = 0.25
	var st := "HIDDEN"
	for e in Game.main.enemies:
		if not is_instance_valid(e) or e.dead or not e.hostile:
			continue
		var dd: float = e.global_position.distance_to(p.global_position)
		if e.state == "chase" and dd < 60.0 and e.foe == null:
			st = "DANGER"
			break
		if dd < 30.0:
			st = "CAUTION"
	sneak_l.text = "[ %s ]" % st
	sneak_l.add_theme_color_override("font_color", {"HIDDEN": Color(0.6, 1.0, 0.6), "CAUTION": Color(1.0, 0.85, 0.3), "DANGER": Color(1.0, 0.35, 0.25)}[st])

func _target_tick(d: float) -> void:
	tgt_t -= d
	var show: bool = tgt != null and is_instance_valid(tgt) and tgt_t > 0.0 and not tgt.get("dead") and not (pip and pip.visible)
	tgt_box.visible = show
	if show:
		var nm := String(tgt.def.get("name", tgt.type))
		if nm == nm.to_lower():
			nm = nm.capitalize()
		tgt_name.text = nm + ("  (crippled)" if not tgt.crip.is_empty() else "")
		tgt_bar.max_value = tgt.hp_max
		tgt_bar.value = tgt.hp

func flash_hurt(a: float) -> void:
	hurt_rect.color.a = clampf(hurt_rect.color.a + a, 0.0, 0.55)

# (build 44) the elevator's little loading screen: dark, a floor card in the middle, an arrow running
var lift_l: ColorRect
var lift_t: Label
func lift_card(on: bool, label: String, head := "ELEVATOR") -> void:
	if lift_l == null:
		lift_l = ColorRect.new()
		lift_l.color = Color(0.02, 0.02, 0.02, 1.0)
		lift_l.set_anchors_preset(Control.PRESET_FULL_RECT)
		lift_l.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(lift_l)
		lift_t = Label.new()
		lift_t.set_anchors_preset(Control.PRESET_FULL_RECT)
		lift_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lift_t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lift_t.add_theme_font_size_override("font_size", 30)
		lift_t.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
		lift_l.add_child(lift_t)
	lift_t.text = head + "\n\n" + label.to_upper()
	lift_l.visible = true
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if on:
		lift_l.modulate.a = 0.0
		tw.tween_property(lift_l, "modulate:a", 1.0, 0.3)
		await tw.finished
		# a short ride: the card holds while the floor's brought in
		var dots := 0
		for i in 6:
			dots = (dots + 1) % 4
			lift_t.text = head + "\n" + ".".repeat(dots + 1) + "\n" + label.to_upper()
			await get_tree().create_timer(0.12, true).timeout
	else:
		tw.tween_property(lift_l, "modulate:a", 0.0, 0.35)
		await tw.finished
		lift_l.visible = false

func show_dead(on: bool) -> void:
	dead_panel.visible = on
	touch.visible = touch_on and not on

# ---------------------------------------------------------------- saving from the pause menu, and settings
var settings_panel: PanelContainer
func _save_now() -> void:
	# the manual slot, kept apart from the autosave so travelling never overwrites it
	if Game.save_game("1"):
		Game.msg("Game saved.")
		Sfx.play("k_click", -6.0)
		var b := _panel_button(pause_panel, "Save game")
		if b:
			b.text = "Saved  (" + Time.get_time_string_from_system().substr(0, 5) + ")"
	else:
		Game.msg("Couldn't save here.")

func _panel_button(p: PanelContainer, prefix: String) -> Button:
	for b in p.get_child(0).get_children():
		if b is Button and (String(b.text).begins_with(prefix) or (prefix == "Save game" and String(b.text).begins_with("Saved"))):
			return b
	return null

# ---------------------------------------------------------------- the Graphics menu: a preset, then every setting
var gfx_panel: PanelContainer
func _open_gfx() -> void:
	settings_panel.visible = false
	if gfx_panel == null:
		gfx_panel = PanelContainer.new()
		_place(gfx_panel, Control.PRESET_CENTER, -290, -300, 580, 600)
		root.add_child(gfx_panel)
	gfx_panel.visible = true
	_gfx_rows()

func _gfx_rows() -> void:
	for c in gfx_panel.get_children():
		c.queue_free()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	gfx_panel.add_child(outer)
	var t := Label.new()
	t.text = "Graphics"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	outer.add_child(t)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	outer.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	var add := func(text: String, cb: Callable) -> void:
		var b := Button.new()
		b.text = text
		b.custom_minimum_size = Vector2(0, 50)
		b.pressed.connect(cb)
		v.add_child(b)
	add.call("Preset: " + Quality.label(Game.main.quality) + "  (tap to change)", func():
		Game.main.cycle_quality()
		_gfx_rows())
	var q := Quality.current(Game.main.quality)
	for o in Quality.OPTS:
		var key: String = o[0]
		var vals: Array = o[2]
		var names: Array = o[3]
		var cur = q.get(key)
		var i := 0
		for j in vals.size():
			if typeof(vals[j]) == typeof(cur) and vals[j] == cur or (typeof(cur) in [TYPE_INT, TYPE_FLOAT] and typeof(vals[j]) in [TYPE_INT, TYPE_FLOAT] and is_equal_approx(float(vals[j]), float(cur))):
				i = j
		add.call("%s: %s" % [o[1], names[i]], func():
			var nv = vals[(i + 1) % vals.size()]
			if key == "fov":
				Quality.fov = float(nv)
			else:
				Quality.custom[key] = nv
			Game.main.set_quality(Game.main.quality)
			_gfx_rows())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	outer.add_child(row)
	for b2 in [["Reset to preset", func():
			Quality.custom = {}
			Quality.fov = 75.0
			Game.main.set_quality(Game.main.quality)
			_gfx_rows()], ["Back", func():
			gfx_panel.visible = false
			settings_panel.visible = true
			_settings_labels()]]:
		var bb := Button.new()
		bb.text = b2[0]
		bb.custom_minimum_size = Vector2(0, 50)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.pressed.connect(b2[1])
		row.add_child(bb)

func _open_settings() -> void:
	pause_panel.visible = false
	settings_panel.visible = true
	_settings_labels()

func _flip_setting(k: String) -> void:
	Settings.set_flag(k, not Settings.flag(k))
	_settings_labels()
	touch.queue_redraw()

func _settings_labels() -> void:
	var g := _panel_button(settings_panel, "Graphics")
	if g and Game.main:
		g.text = "Graphics: " + Quality.label(Game.main.quality) + "  (more)"
	var df := _panel_button(settings_panel, "Difficulty")
	if df:
		df.text = "Difficulty: " + Difficulty.name() + "  (tap to change)"
	var c := _panel_button(settings_panel, "Camera")
	if c and Game.player:
		c.text = "Camera: " + ("third person" if Game.player.tp and Game.player.tp.on else "first person")
	var dv := _panel_button(settings_panel, "DEV button")
	if dv:
		dv.text = "DEV button on screen: " + ("ON" if Settings.flag("dev") else "OFF")
	var fg := _panel_button(settings_panel, "FORGE button")
	if fg:
		fg.text = "FORGE button on screen: " + ("ON" if Settings.flag("forge") else "OFF")
	# (build 90) the clock and frame counter in the corner can be put away
	var fc := _panel_button(settings_panel, "FPS counter")
	if fc:
		fc.text = "FPS counter: " + ("ON" if Settings.flag("fps") else "OFF")
	if fps_l:
		fps_l.visible = Settings.flag("fps")
	if fps2_l:
		fps2_l.visible = Settings.flag("fps")

func _gfx_button() -> Button:
	for b in pause_panel.get_child(0).get_children():
		if b is Button and String(b.text).begins_with("Graphics"):
			return b
	return null

func _gfx_label() -> void:
	var b := _gfx_button()
	if b and Game.main:
		b.text = "Graphics: " + Quality.NAMES[Game.main.quality] + "  (tap to change)"
	if settings_panel:
		_settings_labels()

func _cycle_gfx() -> void:
	Game.main.cycle_quality()
	_gfx_label()

func toggle_pip() -> void:
	if Game.main.in_dialog() or Game.hp <= 0 or screens.is_open() or casino.is_open() or term.is_open() or pause_panel.visible:
		return
	pip.at_bench = false
	if pip.visible:
		pip.visible = false
		Game.paused = false
		get_tree().paused = false
		touch.visible = touch_on
	else:
		Game.paused = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		touch.visible = false
		pip.open()

# the workbench opens the Pip menu on its CRAFT tab with the tools to hand
func open_craft(bench: bool) -> void:
	if pip.visible:
		return
	toggle_pip()
	pip.at_bench = bench
	pip.show_tab("CRAFT")

# the developer menu pauses the game like the Pip-Boy does
func toggle_dev() -> void:
	if screens.is_open() or pip.visible or casino.is_open():
		return
	if dev.visible:
		dev.visible = false
		Game.paused = false
		get_tree().paused = false
		touch.visible = touch_on
	else:
		Game.paused = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		touch.visible = false
		dev.open()

func _unhandled_key_input(e: InputEvent) -> void:
	if Game.main.forge and Game.main.forge.active:
		return
	if e.pressed and not e.echo and (e.keycode == KEY_TAB or e.keycode == KEY_I):
		toggle_pip()
	elif e.pressed and not e.echo and e.keycode == KEY_Q and not Game.paused:
		swap_weapon()

# cycle through the weapons you carry
func swap_weapon() -> void:
	var list: Array = Game.inv.keys().filter(func(k): return String(Game.item(k).get("t", "")) == "weapon")
	list.sort()
	if list.size() < 2:
		return
	var i := list.find(Game.weapon)
	Game.equip(list[(i + 1) % list.size()])

# developer: hide the play HUD (not the menus) for clean screenshots
func set_hud_visible(on: bool) -> void:
	for c in root.get_children():
		if c is CanvasItem and not c in [screens, pip, dev, casino, pause_panel, dead_panel]:
			(c as CanvasItem).modulate.a = 1.0 if on else 0.0

func toggle_pause() -> void:
	# pausing puts away whatever else is open, so the pause menu is never on top of (or under) the Pip-Boy
	if not pause_panel.visible:
		if pip.visible:
			pip.visible = false
		if dev.visible:
			dev.visible = false
		if casino.is_open():
			casino.close()
		if term.is_open():
			term.close()
		if screens.is_open() and not screens.mode in ["title", "intro", "create"]:
			screens.close()
		if Game.main.in_dialog():
			Game.main.end_dialog()
		Game.paused = false
	Game.paused = not Game.paused
	get_tree().paused = Game.paused
	pause_panel.visible = Game.paused
	settings_panel.visible = false
	if gfx_panel:
		gfx_panel.visible = false
	var sb := _panel_button(pause_panel, "Save game")
	if sb:
		sb.text = "Save game"
	if Game.paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_gfx_label()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if casino.is_open():
			casino.close()
		elif term.is_open():
			term.close()
		elif screens.is_open():
			screens.close()
		elif pip.visible:
			toggle_pip()
		elif Game.main.in_dialog():
			Game.main.end_dialog()
		elif not Game.paused:
			toggle_pause()

var _compass_t := 0.0
var _pulse_t := 0.0
func _process(d: float) -> void:
	_msg_tick(d)
	_target_tick(d)
	_sneak_tick(d)
	hurt_rect.color.a = maxf(0.0, hurt_rect.color.a - d * 0.8)
	ap_bar.max_value = Game.ap_max
	ap_bar.value = Game.ap
	# (build 83) under a quarter of your health, the bar beats like a pulse, faster the lower it goes
	var hf := Game.hp / maxf(1.0, Game.hp_max)
	if hf < 0.25 and Game.hp > 0.0:
		_pulse_t += d * lerpf(5.0, 9.0, 1.0 - hf / 0.25)
		hp_bar.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 0.55, 0.5), 0.5 + 0.5 * sin(_pulse_t))
	elif hp_bar.modulate != Color.WHITE:
		hp_bar.modulate = Color.WHITE
	clock_t -= d
	if clock_t <= 0.0:
		clock_t = 1.0
		refresh()
	fps_acc += d
	fps_n += 1
	fps_min = minf(fps_min, 1.0 / maxf(d, 0.0001))
	if fps_acc >= 0.5:
		fps_l.text = ("%s   " % Game.main.atmos.clock() if Game.main.atmos else "") + "%d FPS  (low %d)" % [roundi(fps_n / fps_acc), roundi(fps_min)]
		fps2_l.text = fps_detail()
		fps_acc = 0.0
		fps_n = 0
		fps_min = 999.0
	if Game.paused or not touch.visible:
		touch.cancel_inputs()
	if not Game.paused:
		_compass_t -= d
		if _compass_t <= 0.0:
			_compass_t = 0.10
			compass.sample()
		compass.queue_redraw()

# (build 100) the line under the frame rate: how long the graphics chip took over a frame, and the resolution the 3D
# picture is drawn at now (with Steady frame rate on, it moves); so a slow spot on the phone can be told apart:
# a chip time near the frame's budget is the drawing, a low one with a low frame rate is the game's own work
func fps_detail() -> String:
	var dr = Game.main.get("dyn_res") if Game.main else null
	var vp := get_viewport()
	var g := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()) if vp else 0.0
	var parts: Array = []
	if g > 0.0:
		parts.append("GPU %d ms" % roundi(g))
	if dr and dr.on:
		parts.append("CPU %d ms" % roundi(dr.last_cpu))
	parts.append("%d%%" % roundi(vp.scaling_3d_scale * 100.0))
	if dr and dr.on:
		parts.append("holding %d" % dr.rate())
	return "  ·  ".join(parts)

# ---------------------------------------------------------------- compass strip
class HitMark extends Control:
	var t := 0.0
	var kind := "hit"
	func _process(d: float) -> void:
		if t > 0.0:
			t -= d
			queue_redraw()
	func _draw() -> void:
		if t <= 0.0:
			return
		var c := Vector2(40, 40)
		var col := Color(1, 1, 1) if kind == "hit" else (Color(1.0, 0.85, 0.2) if kind == "crit" else Color(1.0, 0.2, 0.15))
		col.a = clampf(t * 4.0, 0.0, 1.0)
		var r0 := 9.0
		var r1 := 18.0 if kind != "kill" else 23.0
		for a in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
			var v := Vector2(cos(a), sin(a))
			draw_line(c + v * r0, c + v * r1, Color(0, 0, 0, col.a * 0.7), 5.0)
			draw_line(c + v * r0, c + v * r1, col, 2.5)

class DmgDir extends Control:
	var hits: Array = []   # [world position, time left]
	func add(src: Vector3) -> void:
		# no hurt, no warning (god mode in DEV left thin red slivers round the sights with nothing taken: build 24)
		if bool(Game.dev.get("god", false)):
			return
		hits.append([src, 1.3])
		if hits.size() > 6:
			hits.pop_front()
	func _process(d: float) -> void:
		if hits.is_empty():
			return
		for h in hits:
			h[1] -= d
		hits = hits.filter(func(h): return h[1] > 0.0)
		queue_redraw()
	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		# build 24: a broad soft glow out towards the edge of the screen on the side the hit came from, fading at its
		# ends and inwards, instead of a hard thin sliver round the sights that read as something stuck in the world
		var c := size * 0.5
		var rx := size.x * 0.44
		var ry := size.y * 0.42
		for h in hits:
			var lp: Vector3 = cam.global_transform.affine_inverse() * (h[0] as Vector3)
			var ang := atan2(lp.x, -lp.z)   # 0 ahead, + to the right
			var a := ang - PI / 2.0
			var k0 := clampf(float(h[1]), 0.0, 1.0)
			# one smooth band: strongest at its outer edge and its middle, gone at its inner edge and its ends
			var n := 24
			var ro := 1.04
			var ri := 0.8
			for s in n:
				var f0 := float(s) / n
				var f1 := float(s + 1) / n
				var a0 := a - 0.45 + 0.9 * f0
				var a1 := a - 0.45 + 0.9 * f1
				var c0 := Color(0.85, 0.05, 0.03, k0 * 0.5 * sin(PI * f0))
				var c1 := Color(0.85, 0.05, 0.03, k0 * 0.5 * sin(PI * f1))
				var clear := Color(0.85, 0.05, 0.03, 0.0)
				var e0 := Vector2(cos(a0) * rx, sin(a0) * ry)
				var e1 := Vector2(cos(a1) * rx, sin(a1) * ry)
				draw_polygon(PackedVector2Array([c + e0 * ro, c + e1 * ro, c + e1 * ri, c + e0 * ri]), PackedColorArray([c0, c1, clear, clear]))

# the hostiles you'd know about: anything already after you, or close enough for your Perception to pick out
static func spotted(range_m := 0.0) -> Array:
	var out := []
	if Game.main == null or Game.player == null:
		return out
	var pp: Vector3 = Game.player.global_position
	var sense := 28.0 + float(Game.stats.get("aim", 5)) * 4.0
	if range_m > 0.0:
		sense = minf(sense, range_m)
	for e in Game.main.enemies:
		if not is_instance_valid(e) or e.dead or not e.hostile or not e.visible:
			continue
		var d: float = e.global_position.distance_to(pp)
		if (e.state == "chase" and d < 90.0) or d < sense:
			out.append(e)
	return out

class Radar extends Control:
	const RANGE := 60.0
	func _draw() -> void:
		if Game.player == null or Game.main == null or not Game.dev.get("hud", true):
			return
		var r := size.x * 0.5
		var c := Vector2(r, r)
		draw_circle(c, r, Color(0.02, 0.05, 0.03, 0.55))
		draw_arc(c, r, 0, TAU, 48, Color(0.45, 1.0, 0.55, 0.5), 1.5, true)
		draw_arc(c, r * 0.5, 0, TAU, 32, Color(0.45, 1.0, 0.55, 0.18), 1.0, true)
		var yaw: float = Game.player.yaw
		var pp: Vector3 = Game.player.global_position
		# forward is up
		var to_screen := func(w: Vector3) -> Vector2:
			var dx := w.x - pp.x
			var dz := w.z - pp.z
			var lx := dx * cos(yaw) - dz * sin(yaw)
			var lz := dx * sin(yaw) + dz * cos(yaw)
			return Vector2(lx, lz) / RANGE * r
		# north marker on the rim
		var nv: Vector2 = to_screen.call(pp + Vector3(0, 0, -RANGE))
		draw_string(ThemeDB.fallback_font, c + nv.limit_length(r - 8) - Vector2(5, -5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.8, 0.5))
		for n in Game.main.npcs:
			if is_instance_valid(n) and n.visible:
				var v: Vector2 = to_screen.call(n.global_position)
				if v.length() < r - 3:
					draw_circle(c + v, 2.2, Color(0.5, 0.9, 0.55, 0.7) if not n.get("follow") else Color(0.4, 0.75, 1.0))
		for tp in Game.quest_targets():
			var v: Vector2 = to_screen.call(tp)
			draw_circle(c + v.limit_length(r - 4), 3.5, Color(1.0, 0.6, 0.2))
		for e in HUD.spotted():
			var v: Vector2 = to_screen.call(e.global_position)
			var col := Color(1.0, 0.18, 0.12) if e.state == "chase" else Color(1.0, 0.45, 0.3, 0.8)
			var df = e.get("def")
			draw_circle(c + v.limit_length(r - 3), 5.0 if df is Dictionary and df.get("boss", false) else 3.4, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(-5, 5), c + Vector2(5, 5)]), Color(0.95, 0.95, 0.85))

class Compass extends Control:
	# A turn updates bearings every frame. Keep quest evaluation and the
	# full population scan off the render path.
	var threats: Array = []
	var targets: Array = []
	func sample() -> void:
		threats = HUD.spotted()
		targets = Game.quest_targets() if Game.player else []

	func _draw() -> void:
		if Game.player == null:
			return
		var w := size.x
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
		var yaw: float = Game.player.yaw
		var heading := fposmod(-yaw, TAU)  # 0 = north (-z), clockwise
		var f := ThemeDB.fallback_font
		var marks := {0.0: "N", PI * 0.5: "E", PI: "S", PI * 1.5: "W"}
		for a in marks:
			var dx := wrapf(a - heading, -PI, PI)
			if absf(dx) < 1.2:
				var x := w * 0.5 + dx / 1.2 * w * 0.5
				draw_string(f, Vector2(x - 6, 24), marks[a], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.8, 0.5))
		for i in 24:
			var a := i * TAU / 24.0
			var dx := wrapf(a - heading, -PI, PI)
			if absf(dx) < 1.2:
				var x := w * 0.5 + dx / 1.2 * w * 0.5
				draw_line(Vector2(x, 28), Vector2(x, 33), Color(0.9, 0.75, 0.5, 0.6), 1.0)
		# hostiles you know about: red ticks under the strip
		for e in threats:
			if not is_instance_valid(e) or e.dead or not e.hostile or not e.visible:
				continue
			var te: Vector3 = e.global_position - Game.player.global_position
			var ae := fposmod(atan2(te.x, -te.z), TAU)
			var de := wrapf(ae - heading, -PI, PI)
			if absf(de) < 1.2:
				var xe := w * 0.5 + de / 1.2 * w * 0.5
				draw_rect(Rect2(Vector2(xe - 2.5, 26), Vector2(5, 8)), Color(1.0, 0.2, 0.12, 0.95 if e.state == "chase" else 0.6))
		var road = Game.main.events if Game.main else null
		if road and road.beacon != Vector3.INF and not Game.interior():
			var v: Vector3 = road.beacon - Game.player.global_position
			var turn := wrapf(atan2(v.x, -v.z) - heading, -PI, PI)
			var px := clampf(w * 0.5 + turn * w / 2.4, 11.0, w - 11.0)
			var mark := Vector2(px, 9.0)
			var teal := Color(0.31, 1.0, 0.87)
			draw_colored_polygon(PackedVector2Array([mark + Vector2.UP * 7, mark + Vector2.RIGHT * 7, mark + Vector2.DOWN * 7, mark + Vector2.LEFT * 7]), teal)
			var meters := "%dm" % roundi(v.length())
			var tx := clampf(px - 22.0, 0, w - 44)
			draw_rect(Rect2(tx, 16, 44, 18), Color(0.02, 0.08, 0.08, 0.94))
			draw_string(f, Vector2(tx, 31), meters, HORIZONTAL_ALIGNMENT_CENTER, 44, 15, teal)
		var tps := targets
		var labels: Array[Rect2] = []
		for ti in tps.size():
			var tp: Vector3 = tps[ti]
			var to: Vector3 = tp - Game.player.global_position
			var a := fposmod(atan2(to.x, -to.z), TAU)
			var dx := wrapf(a - heading, -PI, PI)
			var x := w * 0.5 + clampf(dx / 1.2, -1.0, 1.0) * w * 0.5
			# (build 41: "make it more accurate on the compass") a fine line through the whole strip at the exact bearing,
			# the pointer above it; off the strip, an arrow at the edge the way to turn. Under it how far, and whether
			# it's above you or below (a floor up, a cellar, a ledge)
			var flat := Vector2(to.x, to.z).length()
			var col := Color(1.0, 0.55, 0.2)
			if absf(dx) < 1.2:
				draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1.0, 0.6, 0.25, 0.9), 2.0)
				draw_colored_polygon(PackedVector2Array([Vector2(x, 7), Vector2(x - 7, -3), Vector2(x + 7, -3)]), col)
			else:
				var ex := 8.0 if dx < 0.0 else w - 8.0
				var sg := -1.0 if dx < 0.0 else 1.0
				draw_colored_polygon(PackedVector2Array([Vector2(ex + sg * 6, 17), Vector2(ex - sg * 4, 9), Vector2(ex - sg * 4, 25)]), col)
				x = ex
			var label := "here" if flat < 3.0 else str(roundi(flat)) + "m"
			var dy: float = to.y
			if absf(dy) > 3.0 and flat < 60.0:
				label += ("  ▲" if dy > 0.0 else "  ▼") + str(roundi(absf(dy))) + "m"
			if tps.size() > 1:
				label = ["A ", "B ", "C ", "D "][mini(ti, 3)] + label
			var length := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12.0
			var box := Rect2(clampf(x - length * 0.5, 0, w - length), 35, length, 22)
			for prev in labels:
				if box.intersects(prev):
					box.position.y = prev.end.y + 1.0
			labels.append(box)
			draw_rect(box, Color(0.03, 0.02, 0.01, 0.80))
			draw_string(f, box.position + Vector2(6, 17), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.79, 0.48))

# ---------------------------------------------------------------- touch controls: stick on the left, look anywhere else
class TouchPad extends Control:
	var swap_id := 0
	var swap_held := false
	var swap_down := false
	var stick_id := -1
	var stick_c := Vector2.ZERO
	var stick_p := Vector2.ZERO
	var look_id := -1
	var look_last := Vector2.ZERO
	var held := {}   # touch index -> button name
	var use_label := ""
	var use_crime := false

	# Touch releases can go to the menu that just opened. Never leave FIRE,
	# movement, or a pending hold-to-holster timer behind when it closes.
	func cancel_inputs() -> void:
		if held.is_empty() and stick_id < 0 and look_id < 0 and not swap_down:
			return
		swap_id += 1
		swap_down = false
		swap_held = false
		stick_id = -1
		look_id = -1
		held.clear()
		Game.touch_move = Vector2.ZERO
		Game.touch_fly = 0.0
		if is_instance_valid(Game.player):
			Game.player.trigger = false
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
			cancel_inputs()

	var running := false

	func buttons() -> Dictionary:
		var s := get_viewport_rect().size
		return {
			"fire": [Vector2(s.x - 120, s.y - 170), 70.0, "FIRE"],
			"use": [Vector2(s.x - 255, s.y - 120), 48.0, "USE"],
			"jump": [Vector2(s.x - 110, s.y - 320), 44.0, "JUMP"],
			"reload": [Vector2(s.x - 240, s.y - 250), 40.0, "RLD"],
			"run": [Vector2(370, s.y - 60), 38.0, "RUN"],
			"swap": [Vector2(s.x - 360, s.y - 70), 36.0, "SWAP"],
			"nade": [Vector2(s.x - 255, s.y - 360), 34.0, "NADE"],
			"focus": [Vector2(s.x - 370, s.y - 200), 38.0, "FOCUS"],
			"sneak": [Vector2(470, s.y - 60), 36.0, "SNEAK"],
			"chem": [Vector2(s.x - 470, s.y - 120), 34.0, "CHEM"],
			"aim": [Vector2(s.x - 385, s.y - 320), 36.0, "AIM"],
		}.merged(_extra(s))

	# the DEV and FORGE buttons, when Settings puts them on screen
	func _extra(s: Vector2) -> Dictionary:
		var x := {}
		if Settings.flag("dev"):
			x["dev"] = [Vector2(s.x - 120, 150), 30.0, "DEV"]
		if Settings.flag("forge"):
			x["forge"] = [Vector2(s.x - 210, 150), 30.0, "FORGE"]
		return x

	func _input(e: InputEvent) -> void:
		if not visible or Game.paused:
			return
		var s := get_viewport_rect().size
		if e is InputEventScreenTouch:
			if e.pressed:
				var layout := buttons()
				for k in layout:
					var b: Array = layout[k]
					if e.position.distance_to(b[0]) < b[1] + 10.0:
						held[e.index] = k
						_press(k, true)
						queue_redraw()
						return
				if e.position.y < 70:
					return
				if e.position.x < s.x * 0.4 and stick_id < 0:
					stick_id = e.index
					stick_c = e.position
					stick_p = e.position
				elif look_id < 0:
					look_id = e.index
					look_last = e.position
			else:
				if held.has(e.index):
					var action: String = held[e.index]
					held.erase(e.index)
					if not held.values().has(action):
						_press(action, false)
				if e.index == stick_id:
					stick_id = -1
					Game.touch_move = Vector2.ZERO
				if e.index == look_id:
					look_id = -1
			queue_redraw()
		elif e is InputEventScreenDrag:
			if e.index == stick_id:
				var v: Vector2 = e.position - stick_c
				if v.length() > 70.0:
					v = v.normalized() * 70.0
				stick_p = stick_c + v
				Game.touch_move = v / 70.0
				queue_redraw()
			elif e.index == look_id:
				var dd: Vector2 = e.position - look_last
				look_last = e.position
				if Game.player:
					Game.player.look(dd.x * 0.0058, dd.y * 0.0058)
			elif held.get(e.index, "") == "fire" and Game.player:
				Game.player.look(e.relative.x * 0.0058, e.relative.y * 0.0058)

	func _press(k: String, on: bool) -> void:
		var p = Game.player
		if p == null:
			return
		var forging: bool = Game.main.forge != null and Game.main.forge.active
		if k == "dev" or k == "forge":
			if on:
				if k == "dev":
					Game.main.hud.toggle_dev()
				else:
					Game.main.forge.toggle()
			return
		if forging or Game.dev.noclip:
			if k == "jump":
				Game.touch_fly = 1.0 if on else 0.0
				return
			if k == "run":
				Game.touch_fly = -1.0 if on else 0.0
				return
		if forging:
			Game.main.forge.touch(k, on)
			return
		# (build 61) building at Dustwell Works: FIRE places, RLD turns, NADE stops
		if Game.main.works and Game.main.works.touch(k, on):
			return
		match k:
			"fire": p.trigger = on
			"use": if on: Game.main.interact()
			"jump": if on: p.jump()
			"reload": if on: p.reload()
			"swap":
				# tap to swap weapons, hold to holster (build 19: there's no HOLS button any more)
				if on:
					swap_id += 1
					swap_held = false
					var my := swap_id
					get_tree().create_timer(0.45).timeout.connect(func():
						if my == swap_id and not swap_held and swap_down and is_visible_in_tree() and not Game.paused and is_instance_valid(p):
							swap_held = true
							p.toggle_holster())
					swap_down = true
				else:
					swap_down = false
					if not swap_held:
						Game.main.hud.swap_weapon()
					swap_held = false
			"nade": if on: p.throw_nade()
			# (build 88) a tap to aim, a tap to stop
			"aim": if on: p.set_aim(not p.aiming)
			"chem": if on: Game.use_chem()
			"focus": if on: Game.main.hud.focus.enter()
			"sneak":
				if on:
					p.toggle_crouch()
					running = false
			"run":
				if on:
					running = not running
					p.running = running
					if running:
						p.crouch = false

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		var layout := buttons()
		for k in layout:
			var b: Array = layout[k]
			var on: bool = k in held.values() or (k == "run" and running) or (k == "sneak" and Game.player != null and Game.player.crouch) or (k == "aim" and Game.player != null and Game.player.aiming)
			var danger: bool = k == "use" and use_crime
			draw_circle(b[0], b[1], Color(0.56, 0.08, 0.03, 0.8) if danger else (Color(0.8, 0.45, 0.1, 0.63) if on else Color(0.035, 0.025, 0.015, 0.43)))
			draw_arc(b[0], b[1], 0, TAU, 40, Color(0.95, 0.78, 0.45, 0.55), 2.0)
			var txt: String = b[2]
			if k == "chem" and Game.chem != "" and Game.count(Game.chem) > 0:
				txt = "%s %d" % [Game.iname(Game.chem).substr(0, 5).to_upper(), Game.count(Game.chem)]
			if k == "use" and use_label != "":
				txt = "STEAL" if use_crime else "USE"
				if use_label.begins_with("[USE] Pick lock"):
					txt = "PICK"
				elif use_label.begins_with("[USE] Talk"):
					txt = "TALK"
				elif use_label.begins_with("[USE] Search") or use_label.begins_with("[USE] Open"):
					txt = "OPEN"
			if Game.main and Game.main.forge and Game.main.forge.active:
				txt = Game.main.forge.button_label(k, txt)
			elif Game.main and Game.main.works and Game.main.works.placing != "":
				txt = Game.main.works.button_label(k, txt)
			elif Game.dev.noclip and k in ["jump", "run"]:
				txt = "UP" if k == "jump" else "DOWN"
			draw_string(f, b[0] + Vector2(-b[1], 7), txt, HORIZONTAL_ALIGNMENT_CENTER, b[1] * 2.0, 20, Color(1, 0.9, 0.7, 0.9))
		if stick_id >= 0:
			draw_circle(stick_c, 70.0, Color(0, 0, 0, 0.25))
			draw_arc(stick_c, 70.0, 0, TAU, 40, Color(0.95, 0.78, 0.45, 0.5), 2.0)
			draw_circle(stick_p, 30.0, Color(0.95, 0.78, 0.45, 0.45))
		else:
			var c := Vector2(150, get_viewport_rect().size.y - 190)
			draw_arc(c, 70.0, 0, TAU, 40, Color(0.95, 0.78, 0.45, 0.25), 2.0)
