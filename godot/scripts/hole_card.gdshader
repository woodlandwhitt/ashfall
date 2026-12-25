shader_type spatial;
render_mode cull_disabled;
// Build 111: petals, a jelly-moth's wings and what trails under it
#include "res://scripts/hole.gdshaderinc"
uniform sampler2D pic : filter_linear_mipmap, repeat_disable;
uniform float hue = 0.0;
uniform float shine = 0.6;
uniform float wave = 0.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	float d = max(0.0, -VERTEX.y);
	VERTEX.xz += vec2(sin(TIME * 1.7 + d * 2.3 + VERTEX.x * 3.0 + hue * 30.0), cos(TIME * 1.4 + d * 2.0 + VERTEX.z * 3.0)) * wave * d * 0.16;
}
void fragment() {
	vec4 t = texture(pic, UV);
	vec3 f = hole_pal(hue + t.r * 0.45 + COLOR.a * 0.2);
	vec3 c = COLOR.rgb * COLOR.rgb * mix(vec3(1.0), f * 1.5, 0.6) * (0.25 + t.r * 1.0);
	ALBEDO = c;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.6;
	BACKLIGHT = c * 0.6;
	EMISSION = c * shine;
}
