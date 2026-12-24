shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;
// Build 110: weeds and scrub (scripts/yards.gd), sixteen scanned plants in one picture (tools/tex/scrub.py) on four leaning cards.
// INSTANCE_CUSTOM: which picture, how far off it's gone, a number of its own
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 at;
varying float h;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float d = distance(w, CAMERA_POSITION_WORLD);
	float far = INSTANCE_CUSTOM.g;
	h = 1.0 - UV.y;
	at = (UV * 0.985 + 0.0075 + vec2(mod(INSTANCE_CUSTOM.r + 0.1, 4.0) - fract(INSTANCE_CUSTOM.r + 0.1), floor(INSTANCE_CUSTOM.r * 0.25 + 0.01))) * 0.25;
	float gust = sin(TIME * 0.7 + w.x * 0.05 + w.z * 0.03) * 0.5 + 0.5;
	float sway = sin(TIME * 1.4 + w.x * 0.31 + w.z * 0.27) * (0.02 + 0.05 * gust) + sin(TIME * 3.9 + w.x * 1.7 + VERTEX.x * 3.0) * 0.008;
	VERTEX.xz += vec2(sway, sway * 0.6) * h * h;
	VERTEX *= smoothstep(far, far * 0.8, d + INSTANCE_CUSTOM.b * far * 0.1);
	// lit as a round thing: its cards face the way that side of it does
	NORMAL = normalize(vec3(VERTEX.x * 1.2, 0.75 + h * 0.5, VERTEX.z * 1.2));
	COLOR.rgb *= mix(0.5, 1.08, smoothstep(0.0, 0.75, h));
}
void fragment() {
	vec4 t = texture(tex, at);
	float far_ = clamp(max(fwidth(at.x), fwidth(at.y)) * 110.0, 0.0, 1.0);
	if (t.a < mix(0.4, 0.62, far_)) { discard; }
	vec3 c = t.rgb * COLOR.rgb;
	ALBEDO = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.78) * 0.9;
	ROUGHNESS = 0.95;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;      // (the engine turned it about: both sides of a card are lit as one plant)
	BACKLIGHT = c * 0.3;
}
