// Build 111: what everything in the Hole is lit and coloured by: its sky, as a function, so the ground can hold it too
#include "res://scripts/noise.gdshaderinc"
vec3 hole_pal(float t) {
	return 0.5 + 0.5 * cos(6.2832 * (vec3(0.02, 0.36, 0.62) + t));
}
vec3 hole_sky(vec3 d, float t) {
	float e = abs(d.y);
	vec2 p = d.xz / (e + 0.42);
	float r = length(p);
	// the whole of it turning, faster nearer the middle: a drain
	float a = 1.9 / (0.45 + r) + t * 0.018;
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float n1 = gfbm(p * 1.25 + vec2(t * 0.012, 3.0), 4);
	float n2 = gfbm(p * 2.3 + vec2(n1 * 3.2, t * 0.02), 5);
	vec3 c = hole_pal(n1 * 1.7 + r * 0.16 + t * 0.008);
	c *= c * smoothstep(0.3, 0.74, n2) * 1.35;
	c += hole_pal(n2 * 1.2 + 0.45) * pow(smoothstep(0.52, 0.8, n1), 2.0) * 0.7;
	c += vec3(0.028, 0.012, 0.06);
	// the light at the rim, and the hole in the top of the Hole
	c += vec3(0.62, 0.3, 0.72) * exp(-e * 7.5) * 0.6;
	return c * smoothstep(0.02, 0.24, r + 0.06);
}
float hole_stars(vec3 d, float t) {
	vec2 q = d.xz / (abs(d.y) + 0.42) * 34.0;
	vec2 c = floor(q);
	vec2 o = nz_hash2(c);
	float s = smoothstep(0.16, 0.0, length(fract(q) - 0.5 - o * 0.32));
	return s * step(0.62, nz_hash1(c + 9.0)) * (0.55 + 0.45 * sin(t * 2.2 + o.x * 40.0)) * smoothstep(0.02, 0.2, d.y);
}
// an eye. n: which way this point of the ball faces, its own front along +z
vec3 hole_iris(vec3 n, float t, float wide, vec3 col, out float wet) {
	float r = length(n.xy) / max(0.001, 0.62 + 0.0 * n.z);
	r = n.z > 0.0 ? r : 2.0;
	vec2 u = normalize(n.xy + vec2(0.00001));
	float fib = gn(u * 9.0 + r * 2.0) * 0.6 + gn(u * 23.0 + r * 1.2) * 0.4;
	float edge = 0.92;
	vec3 white = vec3(0.7, 0.6, 0.58);
	float vein = smoothstep(0.045, 0.0, abs(gfbm(n.xy * 5.0 + n.z * 2.0, 4) - 0.5)) * smoothstep(0.9, 1.7, r);
	white = mix(white, vec3(0.42, 0.03, 0.05), vein * 0.7);
	vec3 ir = mix(col * 0.25, col * 1.5, fib * fib * 1.7) + vec3(1.0, 0.75, 0.3) * exp(-pow((r - wide - 0.09) * 13.0, 2.0)) * 0.55;
	ir *= smoothstep(edge + 0.06, edge - 0.16, r);
	vec3 c = mix(ir, white, smoothstep(edge - 0.02, edge + 0.07, r));
	c *= smoothstep(wide - 0.015, wide + 0.025, r);
	wet = 1.0;
	return c;
}
