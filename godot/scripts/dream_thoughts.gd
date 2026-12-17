class_name DreamThoughts
extends Node
# (build 64) "add invasive thoughts that the player can hear and distorts the screen throughout playing through the
# dream." Every minute or two in Meridian a thought that isn't the city's comes through: a voice close in the ear,
# your own or the girl's, saying what the dream would rather you didn't think (twelve minutes to twelve, Pod 13, the
# sirens, the train), its words in faint italics low on the screen, and while it lasts the picture slides apart into
# its colours and ripples like heat over a road. Once the dream has gone wrong (the clocks stopped) they come
# faster and harder. Never while someone is talking to you, never with a menu up. The voices are Piper's, made by
# tools/voice/gen.py ("thought" and "thought_g" in its SPECIAL voices) into voice/thought*/.

const LINES := [
	["thought", "Twelve minutes to twelve. It's always twelve minutes to twelve."],
	["thought", "You don't live here. You've never lived here."],
	["thought", "Wake up."],
	["thought", "Pod thirteen. That's you. That's all you are."],
	["thought", "The bread is warm. Why is the bread always warm?"],
	["thought", "Don't look at the sky over the Exchange."],
	["thought", "Remain calm. Remain indoors."],
	["thought", "How long have you been asleep?"],
	["thought", "They can't hear the sirens. Only you can hear the sirens."],
	["thought", "Everyone here is already gone."],
	["thought", "Count the people. Count them again. Twelve."],
	["thought", "Where did you leave your shoes?"],
	["thought", "The train at eleven fifty-two. Be on it."],
	["thought", "Somewhere a machine is breathing for you."],
	["thought", "Half a litre a day. You can still taste it."],
	["thought", "This isn't your memory. It's hers."],
	["thought", "Don't let her see the train leave."],
	["thought", "Nobody's face holds still when you look away."],
	["thought", "The Director is playing piano. He's always playing piano."],
	["thought", "What year is it, really?"],
	["thought_g", "Is it noon yet?"],
	["thought_g", "Please don't go."],
	["thought_g", "I keep their shoes so nobody can walk away."],
	["thought_g", "Mother's birthday is at noon."],
	["thought_g", "You're not supposed to be awake."],
]

var dream
var wait := 45.0
var left := 0.0
var strength := 0.0
var target := 0.0
var recent: Array = []
var player: AudioStreamPlayer
var fx: ColorRect
var sub: Label
var rng := RandomNumberGenerator.new()

func setup(d) -> void:
	dream = d
	rng.randomize()
	wait = rng.randf_range(35.0, 60.0)
	player = AudioStreamPlayer.new()
	player.volume_db = -1.0
	add_child(player)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	fx = ColorRect.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amt = 0.0;
void fragment(){
	vec2 uv = SCREEN_UV;
	// heat over a road: the picture ripples in slow bands, more at the edges
	vec2 c = uv - 0.5;
	float edge = smoothstep(0.1, 0.7, length(c));
	uv.x += sin(uv.y * 24.0 + TIME * 3.1) * 0.006 * amt * (0.4 + edge);
	uv.y += cos(uv.x * 18.0 + TIME * 2.3) * 0.004 * amt * (0.4 + edge);
	// and slides apart into its colours, out from the middle
	vec2 sp = c * 0.022 * amt;
	vec3 col = vec3(texture(screen, uv + sp).r, texture(screen, uv).g, texture(screen, uv - sp).b);
	// now and then a band of it jumps sideways, like a reel slipping
	float band = step(0.985, fract(sin(floor(uv.y * 40.0) * 91.7 + floor(TIME * 9.0)) * 4375.85));
	col = mix(col, texture(screen, uv + vec2(0.03 * amt, 0.0)).rgb, band * amt);
	// the edges close in, dark and a little red
	float v = smoothstep(0.3, 0.8, length(c * vec2(1.0, 1.3)));
	col = mix(col, vec3(0.12, 0.02, 0.03), v * 0.55 * amt);
	COLOR = vec4(col, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	fx.material = m
	fx.visible = false
	layer.add_child(fx)
	sub = Label.new()
	sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_top = -190.0
	sub.offset_bottom = -140.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ls := LabelSettings.new()
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_transform = Transform2D(Vector2(1.0, 0.2), Vector2(0.0, 1.0), Vector2.ZERO)
	ls.font = fv
	ls.font_size = 30
	ls.font_color = Color(0.92, 0.86, 0.86)
	ls.outline_size = 6
	ls.outline_color = Color(0.1, 0.0, 0.02, 0.8)
	sub.label_settings = ls
	sub.modulate.a = 0.0
	layer.add_child(sub)

func _busy() -> bool:
	var m = dream.main if dream else null
	if get_tree().paused:
		return true
	if m and m.has_method("in_dialog") and m.in_dialog():
		return true
	return false

func _process(d: float) -> void:
	if left > 0.0:
		left -= d
		if left <= 0.0 or _busy():
			left = 0.0
			target = 0.0
			player.stop()
	else:
		wait -= d
		if wait <= 0.0:
			if _busy():
				wait = 8.0
			else:
				_think()
	var rate := 1.6 if target > strength else 0.8
	strength = move_toward(strength, target, d * rate)
	fx.visible = strength > 0.01
	if fx.visible:
		(fx.material as ShaderMaterial).set_shader_parameter("amt", strength * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.011)))
	sub.modulate.a = move_toward(sub.modulate.a, 0.9 if left > 0.4 else 0.0, d * 1.5)

func _think() -> void:
	var stuck: bool = dream.stuck if dream and "stuck" in dream else false
	wait = rng.randf_range(30.0, 70.0) if stuck else rng.randf_range(70.0, 150.0)
	var pick: Array = LINES[0]
	for i in 12:
		pick = LINES[rng.randi() % LINES.size()]
		if not recent.has(pick[1]):
			break
	recent.append(pick[1])
	if recent.size() > 10:
		recent.pop_front()
	var who: String = pick[0]
	var text: String = pick[1]
	var path := "res://voice/%s/%s.ogg" % [who, dream.main.voice_key(text, false)] if dream and dream.main else ""
	var length := 1.2 + text.length() * 0.06
	if path != "" and ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		player.stream = st
		player.play()
		length = st.get_length() + 0.5
	sub.text = text
	left = length
	target = 1.0 if stuck else 0.7
