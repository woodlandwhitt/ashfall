// The irradiated pools (build 108). They were a flat bright green with a pattern crawling on it, lit up like a sign at noon.
// Bad water: black, with an oil on it that takes the sky; a yellow scum driven up against the bank; and down in it, where
// it's deep, something giving off a light you'd not see till evening.
shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/noise.gdshaderinc"
uniform float radius = 5.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float r = length(UV - 0.5) * 2.0;
	vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
	float D = length(wp - CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(12.0, 45.0, D);
	// slow, thick: a swell with hardly a ripple on it
	float e = 0.12;
	vec2 q1 = p * 0.7 + vec2(TIME * 0.05, -TIME * 0.035);
	vec2 q2 = p * 2.3 - vec2(TIME * 0.11, -TIME * 0.08);
	float a = vnz(q1);
	float b = vnz(q2);
	vec2 g = vec2(vnz(q1 + vec2(e, 0.0)) - a, vnz(q1 + vec2(0.0, e)) - a) * 0.55 + vec2(vnz(q2 + vec2(e, 0.0)) - b, vnz(q2 + vec2(0.0, e)) - b) * 0.22 * near;
	// a bubble coming up here and there, and the ring it leaves
	vec2 c = floor(p / 1.7);
	float h = nz_hash1(c + 3.0);
	float t = fract(TIME * (0.12 + 0.1 * h) + h * 7.0);
	vec2 bc = (c + 0.5 + (nz_hash2(c + 9.0) - 0.5) * 0.6) * 1.7;
	float bd = length(p - bc);
	float ring = step(0.55, h) * exp(-pow((bd - t * 0.55) * 22.0, 2.0)) * (1.0 - t) * near;
	g += normalize(p - bc + 0.0001) * ring * 0.35;
	vec3 N = normalize(vec3(-g.x * 2.4, 1.0, -g.y * 2.4));
	float cosv = clamp(dot(N, -V), 0.0, 1.0);
	// how deep: dark in the middle, the mud showing through at the bank
	float deep = 1.0 - smoothstep(0.35, 0.97, r + (gfbm(p * 0.5, 2) - 0.5) * 0.3);
	vec3 col = mix(vec3(0.075, 0.068, 0.03), vec3(0.008, 0.016, 0.006), deep);
	// the oil: bands of colour, strongest at a slant
	float film = gfbm(p * 0.35 + g * 3.0 + TIME * 0.008, 2);
	vec3 oil = 0.5 + 0.5 * cos(TAU * (vec3(0.0, 0.33, 0.67) + film * 5.0 + cosv * 1.4));
	col += oil * vec3(0.03, 0.034, 0.018) * smoothstep(0.4, 0.6, film) * (1.0 - cosv * 0.6);
	// the scum: rafts of it, thick against the bank, torn into lace further out
	float sc = gfbm(p * 0.9 + vec2(TIME * 0.012, 0.0) + g, 3);
	float lace = abs(vnz(p * 3.1 + g * 4.0) - 0.5) * 2.0;
	float raft = smoothstep(0.62, 0.7, sc + smoothstep(0.55, 1.0, r) * 0.3 - (1.0 - lace) * 0.12);
	vec3 scum = mix(vec3(0.12, 0.125, 0.035), vec3(0.27, 0.26, 0.105), vnz(p * 9.0)) * (0.7 + 0.5 * lace);
	col = mix(col, scum, raft * 0.9);
	ALBEDO = col;
	// the light in it
	float ca = 1.0 - abs(vnz(p * 0.8 + vec2(TIME * 0.06, TIME * 0.04)) - 0.5) * 2.0;
	EMISSION = vec3(0.16, 0.42, 0.05) * deep * (0.05 + 0.13 * pow(ca, 3.0)) * (0.75 + 0.25 * sin(TIME * 0.6 + p.x * 0.2)) * (1.0 - raft);
	ROUGHNESS = mix(0.16, 0.85, raft);
	SPECULAR = mix(0.32, 0.2, raft);
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	float edge = r + (gfbm(p * 1.1 + 5.0, 2) - 0.5) * 0.22;
	ALPHA = smoothstep(1.0, 0.86, edge) * smoothstep(1.0, 0.96, r) * mix(0.86, 0.98, max(deep, raft));
}
