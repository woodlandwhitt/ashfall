shader_type spatial;
render_mode cull_disabled, specular_disabled;
// 1923's leaves (build 107): tex/cityleaf.png's sprays on cards, lit as the round of the crown they stand on, with the day
// coming through them; and the bark they grow from (UV.x below 0). COLOR: a tint, and in alpha how much it stirs
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 lp;
varying float inner;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
	inner = UV2.x;
	float g = smoothstep(0.1, 1.0, sin(TIME * 0.31 + w.x * 0.02 + w.z * 0.015) * 0.5 + 0.5);
	float s = COLOR.a * (0.4 + g);
	VERTEX.x += s * (0.045 * sin(TIME * 1.1 + w.z * 0.5 + w.y * 0.4) + 0.018 * sin(TIME * 3.7 + w.x * 4.0));
	VERTEX.y += s * 0.022 * sin(TIME * 2.9 + w.x * 3.0 + w.z * 2.0);
	VERTEX.z += s * 0.03 * sin(TIME * 0.9 + w.x * 0.6);
}
void fragment() {
	if (UV.x < -2.0) {
		// the dark in the heart of a crown
		float n = gn(lp.xz * 5.0 + lp.y * 3.0) * 0.5 + gn(vec2(lp.y * 9.0, lp.x * 7.0 + lp.z * 6.0)) * 0.5;
		ALBEDO = mix(vec3(0.008, 0.014, 0.005), vec3(0.055, 0.1, 0.026), smoothstep(0.35, 0.7, n)) * COLOR.rgb;
		ROUGHNESS = 1.0;
	} else if (UV.x < 0.0) {
		float a = atan(lp.z, lp.x);
		float r = gn(vec2(a * 4.0, lp.y * 1.6)) * 0.6 + gn(vec2(a * 11.0, lp.y * 5.0)) * 0.4;
		ALBEDO = mix(vec3(0.05, 0.038, 0.028), vec3(0.2, 0.17, 0.135), smoothstep(0.3, 0.68, r)) * COLOR.rgb;
		ROUGHNESS = 0.95;
	} else {
		vec4 t = texture(leaves, UV);
		if (t.a < 0.42) { discard; }
		vec3 c = t.rgb * COLOR.rgb * mix(0.45, 1.15, inner);
		ALBEDO = c;
		NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
		BACKLIGHT = c * vec3(0.75, 0.85, 0.4) * inner;
		ROUGHNESS = 0.7;
	}
}
