shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;
// Build 110: ground that's walked on (scripts/yards.gd): the way from a door, and the strip under the eaves where the rain
// comes off the roof. UV: metres across and along; COLOR.r 1 a way; g, b how near its two ends.
#include "res://scripts/ground.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// (toward you a hair, so the ground it lies on never comes through)
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(v);
	POSITION = PROJECTION_MATRIX * vec4(v * (1.0 - min(0.05, 0.012 + d * 0.0009) / max(d, 0.3) * 1.0), 1.0);
}
void fragment() {
	float n = gn(wp.xz * 0.9) * 0.6 + gn(wp.xz * 2.7) * 0.4;
	vec3 dirt = texture(scan_ga, vec3(wp.xz / 1.7, 2.0)).rgb;
	vec3 grav = texture(scan_ga, vec3(wp.xz / 1.3, 8.0)).rgb;
	vec3 c;
	float a;
	if (COLOR.r > 0.5) {
		// beaten pale and flat in the middle, a little darker where it's scuffed out to
		float u = abs(UV.x + (gn(vec2(UV.y * 0.5, 3.0)) - 0.5) * 0.5);
		float w = 0.62 + (n - 0.5) * 0.7;
		a = smoothstep(w + 0.28, w - 0.2, u) * smoothstep(0.0, 0.6, COLOR.g + n * 0.3) * smoothstep(0.0, 0.8, COLOR.b);
		c = mix(dirt * 1.28, grav * 1.1, smoothstep(0.62, 0.8, n) * 0.7);
		c *= 1.0 - 0.16 * smoothstep(0.1, 0.5, u);
		a *= 0.85;
	} else {
		float u = UV.x;
		// damp and dark against the boards, washed stones where it drips, then nothing
		float drip = smoothstep(0.22, 0.05, abs(u - 0.62 - (n - 0.5) * 0.25));
		c = mix(dirt * 0.62, grav * 0.92, drip * 0.85);
		a = smoothstep(1.35, 0.55, u + (n - 0.5) * 0.9) * 0.82;
	}
	ALBEDO = c;
	ALPHA = a * smoothstep(92.0, 60.0, length(VERTEX));
	ROUGHNESS = 0.95;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
