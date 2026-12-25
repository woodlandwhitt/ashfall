shader_type spatial;
// Build 111: the floor of the Hole: black glass sand in long ripples, a film of oil colour running over it in currents, the
// Lattice shining up through it with something going along its lines, and still water in the low places
#include "res://scripts/hole.gdshaderinc"
uniform float flash = 0.0;
varying vec3 wp;
void vertex() {
	wp = VERTEX;
}
float edge3(vec2 p, float w, float soft, out float glow) {
	vec3 k = vec3(p.x * 1.1547, p.x * 0.57735 + p.y, p.x * 0.57735 - p.y);
	vec3 d = abs(fract(k) - 0.5);
	d = 0.5 - d;
	float m = min(d.x, min(d.y, d.z));
	glow = exp(-m * soft);
	float f = fwidth(p.x) + fwidth(p.y);
	return smoothstep(w + f, w * 0.4, m) * min(1.0, w * 2.0 / max(f, 0.0001) + 0.25);
}
void fragment() {
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	float dist = distance(CAMERA_POSITION_WORLD, wp);
	vec2 p = wp.xz;
	float f1 = gfbm(p * 0.045 + vec2(TIME * 0.006, 0.0), 4);
	float f2 = gfbm(p * 0.16 - vec2(0.0, TIME * 0.012) + f1 * 1.5, 4);
	float pool = smoothstep(-31.55, -32.0, wp.y + (f2 - 0.5) * 0.9);
	float near = smoothstep(60.0, 8.0, dist);
	// ripples, blown one way and then another
	float ph = (p.x * 0.55 + p.y * 1.1) * 2.6 + (f1 - 0.5) * 34.0 + (f2 - 0.5) * 9.0;
	float rip = pow(0.5 + 0.5 * sin(ph), 1.6);
	float grit = gn(p * 21.0) * 0.6 + gn(p * 53.0) * 0.4;
	float h = mix(rip * 0.075 + grit * 0.011, (gn(p * 1.3 + TIME * 0.24) + gn(p * 2.1 - TIME * 0.19)) * 0.012, pool) * near;
	vec3 vn = NORMAL;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, vn);
	vec3 r2 = cross(vn, dx);
	float det = dot(dx, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 N = normalize(abs(det) * vn - gr);
	NORMAL = N;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz);
	float nv = clamp(dot(wn, V), 0.0, 1.0);
	float fr = pow(1.0 - nv, 4.0);
	vec3 film = hole_pal(f1 * 2.3 + f2 * 0.7 + nv * 0.5 + rip * 0.12 * near + TIME * 0.018);
	film *= film;
	vec3 sand = mix(vec3(0.035, 0.025, 0.06), film * 0.62, 0.32 + 0.68 * smoothstep(0.32, 0.7, f2));
	sand *= 0.55 + 0.6 * grit + 0.35 * rip * near;
	ALBEDO = mix(sand, vec3(0.004, 0.004, 0.01), pool);
	ROUGHNESS = mix(0.42 - grit * 0.12, 0.06, pool);
	SPECULAR = 0.6;
	// the Lattice: buried, so the sand's thickness hides and shows it
	float soft;
	float ln = edge3((p + (vec2(f1, f2) - 0.5) * 5.0) / 7.0, 0.006, 26.0, soft);
	float run = pow(0.5 + 0.5 * sin(length(p - vec2(-2500.0, 0.0)) * 0.21 - TIME * 1.7 + f1 * 9.0), 5.0);
	float up = smoothstep(0.62, 0.36, f2) * (1.0 - pool * 0.7);
	vec3 lc = mix(vec3(0.2, 0.95, 0.85), hole_pal(f1 * 1.4 + 0.7), 0.35);
	vec3 em = lc * (ln * (0.5 + run * 3.2) + soft * (0.05 + run * 0.4)) * (0.14 + up);
	// specks of glass
	em += vec3(0.8, 0.9, 1.0) * step(0.93, gn(p * 31.0 + V.xz * 3.0)) * near * (1.0 - pool) * 0.35;
	vec3 rd = reflect(-V, wn);
	rd.y = abs(rd.y);
	em += (hole_sky(rd, TIME) + hole_stars(rd, TIME) * 0.8) * mix(fr * 0.4, 0.3 + fr * 0.7, pool);
	EMISSION = em + film * 0.05 + flash;
}
