shader_type spatial;
render_mode cull_disabled;
// Build 111: what grows there: glass reeds (UV.x 0.2 and COLOR.a up the blade), and stalks with an eye on (COLOR.a 1), which
// is always on you, except when it blinks
#include "res://scripts/hole.gdshaderinc"
uniform bool eyes = false;
varying flat float id;
varying vec3 col;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	id = nz_hash1(o.xz * 3.7);
	float b = max(0.0, VERTEX.y);
	float s = sin(TIME * 0.9 + o.x * 0.23 + o.z * 0.17) * 0.12 + sin(TIME * 2.3 + id * 20.0) * 0.03;
	VERTEX.x += s * b * b;
	VERTEX.z += s * b * b * 0.6;
	float f1 = textureLod(gfx_fbm, o.xz * 0.045 / 16.0, 1.0).r;
	col = hole_pal(f1 * 2.3 + id * 0.18 + 0.12 + TIME * 0.018);
	if (!eyes) {
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
}
void fragment() {
	if (eyes) {
		if (COLOR.a > 0.5) {
			// its front is wherever you are, give or take a glance
			vec2 look = vec2(sin(floor(TIME * 0.7 + id * 9.0) * 12.9), cos(floor(TIME * 0.7 + id * 9.0) * 7.7)) * 0.16 * step(0.7, fract(sin(floor(TIME * 0.7 + id * 9.0)) * 437.5));
			vec3 z = normalize(VIEW + vec3(look, 0.0));
			vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
			vec3 n = vec3(dot(NORMAL, x), dot(NORMAL, cross(z, x)), dot(NORMAL, z));
			float wet;
			vec3 c = hole_iris(n, TIME, 0.4 + 0.06 * sin(TIME * 0.8 + id * 6.0), mix(col, vec3(0.9, 0.6, 0.1), 0.3), wet);
			float bl = fract(TIME * (0.13 + id * 0.1) + id * 7.0);
			float lid = mix(0.8, -1.1, smoothstep(0.05, 0.0, abs(bl - 0.5)));
			float shut = step(lid, n.y);
			ALBEDO = mix(c, vec3(0.13, 0.03, 0.12), shut);
			EMISSION = c * 0.35 * (1.0 - shut);
			ROUGHNESS = mix(0.05, 0.5, shut);
		} else {
			ALBEDO = COLOR.rgb * COLOR.rgb * mix(vec3(0.6), col, 0.5);
			EMISSION = col * col * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5) * 0.35;
			ROUGHNESS = 0.35;
		}
	} else {
		float h = COLOR.a;
		vec3 c = mix(vec3(0.02, 0.012, 0.04), col * col, h);
		ALBEDO = c * 0.8;
		EMISSION = c * h * h * 0.75;
		ROUGHNESS = 0.2;
	}
}
