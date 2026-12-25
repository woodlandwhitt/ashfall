shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Build 106: fallen leaves, needles, sticks and dead fern (scripts/ground_cover.gd), eight pictures in one (tools/tex/plants.py)
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex2 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;   // (build 110) and eight of rubbish (tools/tex/trash.py)
uniform float near_r = 20.0;
varying vec2 at;
varying flat float lift;
varying flat float town;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	// it shrinks away at the edge of the ring instead of popping
	float d = distance(w.xz, CAMERA_POSITION_WORLD.xz);
	VERTEX *= smoothstep(near_r, near_r - 4.0, d + INSTANCE_CUSTOM.b * 2.0);
	town = step(7.5, INSTANCE_CUSTOM.r);
	float t = INSTANCE_CUSTOM.r - 8.0 * town;
	at = (UV + vec2(mod(t, 4.0), floor(t * 0.25 + 0.01))) * vec2(0.25, 0.5);
	lift = INSTANCE_CUSTOM.g;
	// (toward you a hair, so it never fights with the ground it lies on)
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.5));
}
void fragment() {
	vec4 t = town > 0.5 ? texture(tex2, at) : texture(tex, at);
	if (t.a < 0.45) { discard; }
	vec3 c = t.rgb * COLOR.rgb;
	ALBEDO = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.85) * 0.85;
	ROUGHNESS = 0.9;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = c * 0.25 * lift;
}
