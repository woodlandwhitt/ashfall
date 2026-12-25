shader_type spatial;
// Build 111: the compass in Union Station's floor: eight points of black and rust marble, each half in the light, in a ring
// of green with the hours of the day about it, let into the squares
#include "res://scripts/noise.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float point_(vec2 p, float a, float len, float wd, out float side) {
	float c = cos(a);
	float s = sin(a);
	vec2 q = vec2(p.x * c + p.y * s, -p.x * s + p.y * c);
	side = step(0.0, q.x);
	float hw = q.y < wd ? wd * q.y / wd : wd * (len - q.y) / (len - wd);
	float e = fwidth(q.x) + fwidth(q.y);
	return smoothstep(-e, e, hw - abs(q.x)) * step(0.0, q.y);
}
void fragment() {
	vec2 p = (UV - 0.5) * 9.6;
	float r = length(p);
	if (r > 4.72) { discard; }
	float e = fwidth(r);
	float v = abs(gn(wp.xz * 1.9 + 0.9 * gn(wp.xz * 4.3)) - 0.5);
	float vein = 1.0 - smoothstep(0.0, 0.03, v);
	vec3 cream = vec3(0.5, 0.43, 0.32);
	vec3 black = vec3(0.022, 0.024, 0.026);
	vec3 rust = vec3(0.24, 0.07, 0.04);
	vec3 green = vec3(0.035, 0.085, 0.06);
	vec3 brass = vec3(0.45, 0.3, 0.1);
	vec3 c = cream;
	float me = 0.0;
	for (int i = 0; i < 8; i++) {
		int k = i < 4 ? i * 2 + 1 : (i - 4) * 2;
		bool big = i > 3;
		float sd;
		float m = point_(p, float(k) * 0.785398, big ? 3.5 : 3.0, big ? 0.95 : 0.8, sd);
		c = mix(c, big ? mix(black, rust, sd) : mix(green, cream * 0.62, sd), m);
	}
	float ring = smoothstep(e, -e, abs(r - 4.02) - 0.42);
	c = mix(c, green, ring);
	// the ring's studs, twenty-four, and three brass lines
	float a = atan(p.y, p.x) / 6.2832 * 24.0;
	vec2 st = vec2((fract(a) - 0.5) * 6.2832 / 24.0 * r, r - 4.02);
	c = mix(c, cream, smoothstep(0.16 + e, 0.16 - e, abs(st.x) + abs(st.y)));
	float bl = max(smoothstep(0.02 + e, 0.02, abs(r - 3.6)), max(smoothstep(0.02 + e, 0.02, abs(r - 4.44)), smoothstep(0.035 + e, 0.03, abs(r - 4.68))));
	c = mix(c, mix(c * 1.9 + 0.03, c * 0.6, step(0.3, c.r)), vein * 0.5);
	c = mix(c, brass, bl);
	me = bl;
	c *= 0.88 + 0.2 * gn(wp.xz * 7.0);
	ALBEDO = c;
	METALLIC = me * 0.8;
	ROUGHNESS = mix(0.2, 0.35, bl);
	SPECULAR = 0.5;
}
