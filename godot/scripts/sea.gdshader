shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The harbour (build 107). Ian: "make the water actual water". Swell that lifts the surface, sheltered by the wharf and
// rising outside; on it chop and ripples; the sky and its clouds in it, the sun broken up in it, the steamer, the wharf
// and the pier standing in it upside down; the green of it where you look down into it, weed-dark by the piles; foam where
// it slaps the hull and the timbers. It ends as the story says it does: goes white, and stops.
#include "res://scripts/noise.gdshaderinc"
uniform vec3 sun_dir = vec3(0.3, 0.7, 0.4);
uniform vec3 sun_col = vec3(1.0, 0.9, 0.74);
uniform vec3 sky_hi = vec3(0.13, 0.27, 0.5);
uniform vec3 sky_lo = vec3(0.72, 0.74, 0.73);
uniform vec3 deep = vec3(0.008, 0.045, 0.05);
uniform vec3 shal = vec3(0.045, 0.13, 0.105);
uniform float day = 1.0;
uniform vec4 ship = vec4(3966.0, 157.6, 42.0, 6.1);      // its middle, half its length and its beam
uniform vec3 ship_way = vec3(1.0, 0.0, 0.0);              // which way she points, and how fast she's going (0..1)
varying vec3 wp;
varying float amp;
const int NW = 5;
const vec4 WV[5] = {vec4(0.35, -0.94, 0.13, 17.0), vec4(-0.5, -0.87, 0.09, 9.7), vec4(0.92, -0.4, 0.05, 5.3), vec4(-0.85, -0.53, 0.032, 3.1), vec4(0.1, -1.0, 0.022, 1.9)};
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	amp = mix(0.32, 1.6, smoothstep(180.0, 260.0, w.z)) * mix(1.0, 0.3, smoothstep(154.0, 150.0, w.z));
	float y = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = TAU / WV[i].w;
		y += WV[i].z * sin(dot(WV[i].xy, w.xz) * k - TIME * sqrt(9.81 * k));
	}
	VERTEX.y += y * amp;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
// a point or a way, as she sees it: x ahead, z to her right
vec3 to_ship(vec3 p, float at) { vec2 q = p.xz - ship.xy * at; return vec3(dot(q, ship_way.xy), p.y, dot(q, vec2(-ship_way.y, ship_way.x))); }
// where a ray from p along d meets a box, or -1
float box(vec3 p, vec3 d, vec3 c, vec3 h) {
	vec3 m = 1.0 / d;
	vec3 n = m * (p - c);
	vec3 k = abs(m) * h;
	vec3 a = -n - k;
	vec3 b = -n + k;
	float n_ = max(max(a.x, a.y), a.z);
	float f_ = min(min(b.x, b.y), b.z);
	return (n_ > f_ || f_ < 0.0) ? -1.0 : n_;
}
vec3 sky(vec3 r) {
	float u = max(r.y, 0.0);
	vec3 c = mix(sky_lo, sky_hi, pow(smoothstep(0.0, 0.85, u), 0.7));
	vec2 q = r.xz / (u + 0.16);
	float cl = texture(gfx_fbm, q * 0.045 + TIME * 0.0004).r;
	c = mix(c, vec3(0.9, 0.89, 0.86), smoothstep(0.5, 0.72, cl) * 0.7 * smoothstep(0.02, 0.2, u));
	return c;
}
void fragment() {
	vec3 V = wp - CAMERA_POSITION_WORLD;
	float D = length(V);
	V /= D;
	// the lean of the surface: the swell's own, then chop, then ripples, each let go as it gets finer than a pixel
	vec2 g = vec2(0.0);
	for (int i = 0; i < NW; i++) {
		float k = TAU / WV[i].w;
		g += WV[i].xy * WV[i].z * k * cos(dot(WV[i].xy, wp.xz) * k - TIME * sqrt(9.81 * k)) * amp;
	}
	vec2 p1 = wp.xz * 1.15 + vec2(TIME * 0.22, -TIME * 0.31);
	vec2 p2 = wp.xz.yx * 2.9 + vec2(-TIME * 0.5, TIME * 0.36);
	float e = 0.35;
	float a0 = vnz(p1);
	float b0 = vnz(p2);
	vec2 r1 = vec2(vnz(p1 + vec2(e, 0.0)) - a0, vnz(p1 + vec2(0.0, e)) - a0);
	vec2 r2 = D < 90.0 ? vec2(vnz(p2 + vec2(0.0, e)) - b0, vnz(p2 + vec2(e, 0.0)) - b0) : vec2(0.0);
	float calm = 0.55 + 0.45 * smoothstep(0.35, 0.65, vnz(wp.xz * 0.045 + TIME * 0.01));
	g += (r1 * 0.34 * (1.0 - smoothstep(60.0, 260.0, D)) + r2 * 0.26 * (1.0 - smoothstep(18.0, 90.0, D))) * calm * (0.6 + 0.5 * amp);
	vec3 N = normalize(vec3(-g.x, 1.0, -g.y));
	// far out the wave faces that lean at you are the ones you see
	float cosv = max(dot(N, -V), 0.03);
	float F = 0.02 + 0.98 * pow(1.0 - cosv, 5.0);
	F = mix(F, min(F, 0.62), smoothstep(40.0, 200.0, D));
	vec3 R = reflect(V, N);
	R.y = abs(R.y) + 0.015;
	R = normalize(R);
	vec3 sk = sky(R);
	// what stands over the water, in it
	vec3 o = wp + vec3(0.0, 0.05, 0.0);
	float best = 400.0;
	vec3 so = to_ship(o, 1.0);
	vec3 sR = to_ship(R, 0.0);
	vec3 sS = to_ship(sun_dir, 0.0);
	// (one box round the whole of her first: most of the water doesn't see her)
	bool her = box(so, sR, vec3(0.0, 7.0, 0.0), vec3(ship.z, 9.8, ship.w)) > -0.5;
	float t = her ? box(so, sR, vec3(0.0, 1.2, 0.0), vec3(ship.z - 3.0, 2.8, ship.w * 0.92)) : -1.0;
	if (t > 0.0) {
		best = t;
		vec3 h = so + sR * t;
		float ph = length(vec2((fract(h.x / 2.6) - 0.5) * 2.6, h.y - 1.15));
		sk = h.y > 3.55 ? vec3(0.62, 0.6, 0.54) : mix(vec3(0.014, 0.014, 0.016), vec3(0.3, 0.2, 0.07), 1.0 - smoothstep(0.2, 0.32, ph));
	}
	t = her ? box(so, sR, vec3(1.0, 6.4, 0.0), vec3(15.0, 2.6, 4.6)) : -1.0;
	if (t > 0.0 && t < best) {
		best = t;
		vec3 h = so + sR * t;
		sk = vec3(0.66, 0.64, 0.58) * (fract(h.x / 2.4) > 0.6 && fract(h.y / 2.5 - 0.35) > 0.55 ? 0.35 : 0.95);
	}
	t = her ? box(so, sR, vec3(-3.4, 12.0, 0.0), vec3(1.6, 4.5, 1.3)) : -1.0;
	if (t > 0.0 && t < best) { best = t; sk = (so + sR * t).y > 14.4 ? vec3(0.02) : vec3(0.3, 0.05, 0.03); }
	t = R.z < 0.0 && wp.z < 175.0 ? box(o, R, vec3(4000.0, -1.0, 140.0), vec3(100.0, 1.35, 10.6)) : -1.0;
	if (t > 0.0 && t < best) { best = t; sk = vec3(0.075, 0.06, 0.045) * (0.6 + 0.8 * step(0.5, fract((o + R * t).x / 0.7))); }
	t = abs(wp.x - 4030.0) < 24.0 && wp.z < 215.0 ? box(o, R, vec3(4030.0, 0.1, 168.0), vec3(3.1, 0.25, 18.0)) : -1.0;
	if (t > 0.0 && t < best) { best = t; sk = vec3(0.09, 0.072, 0.052); }
	sk *= day;
	// the water itself: how far down the eye gets before it's dark, brighter where the sun goes in at it
	float up = clamp(dot(N, sun_dir), 0.0, 1.0);
	float near_ = 1.0 - smoothstep(0.0, 26.0, min(wp.z - 149.0, abs(wp.x - 4030.0) + max(0.0, wp.z - 186.0)));
	vec3 body = mix(deep, shal, 0.22 + 0.5 * clamp(g.y * 2.2 + 0.3, 0.0, 1.0) + 0.22 * near_) * (0.45 + 0.75 * up) * day;
	body += shal * 0.35 * pow(clamp(dot(V, normalize(vec3(sun_dir.x, -0.25, sun_dir.z))), 0.0, 1.0), 4.0) * clamp(g.x * g.x + g.y * g.y, 0.0, 0.3) * 6.0 * day;
	// in the ship's own shade it's darker and you see further into it
	float sh = abs(so.x) > ship.z + 14.0 || abs(so.z) > 24.0 ? 1.0 : box(so, sS, vec3(0.0, 1.2, 0.0), vec3(ship.z - 1.0, 3.0, ship.w)) > 0.0 || box(so, sS, vec3(1.0, 6.4, 0.0), vec3(15.0, 2.6, 4.6)) > 0.0 ? 0.0 : 1.0;
	body *= mix(0.5, 1.0, sh);
	vec3 c = mix(body, sk, F);
	// the sun, in a thousand pieces
	float s = max(dot(R, sun_dir), 0.0);
	float w_ = mix(900.0, 160.0, smoothstep(10.0, 160.0, D));
	c += sun_col * (pow(s, w_) * mix(5.0, 1.2, smoothstep(10.0, 160.0, D)) + pow(s, 24.0) * 0.05) * sh * day;
	// foam: against the hull, the piles and the wharf, and the odd white horse outside
	float x = so.x / ship.z;
	float hb = ship.w * (1.0 - pow(max(0.0, (abs(x) - 0.25) / 0.75), 2.2)) * 0.97;
	float d = abs(x) < 1.0 ? abs(so.z) - hb : 9.0;
	d = min(d, wp.z - 150.4);
	vec2 pl = vec2(abs(wp.x - 4030.0) - 2.6, (fract((wp.z - 149.0) / 6.0) - 0.5) * 6.0);
	if (wp.z < 188.0) { d = min(d, length(pl) - 0.3); }
	float f = 0.0;
	float sho = smoothstep(200.0, 260.0, wp.z) * (1.0 - smoothstep(150.0, 260.0, D));
	if (d < 1.4 || sho > 0.0 || ship_way.z > 0.01) {
	float fo = vnz(wp.xz * 5.0 + vec2(TIME * 0.4, 0.0)) * 0.55 + vnz(wp.xz * 13.0 - TIME * 0.6) * 0.45;
	float lap = 0.28 + 0.22 * sin(TIME * 1.3 + wp.x * 0.35);
	f = smoothstep(0.42, 0.62, fo + (1.0 - smoothstep(0.0, lap + 0.25, d)) * 0.42 - 0.16) * (1.0 - smoothstep(lap, lap + 0.6, d)) * 0.75;
	f += smoothstep(0.74, 0.86, vnz(wp.xz * 0.21 + TIME * vec2(0.03, -0.09)) * 0.6 + clamp(g.y + 0.35, 0.0, 1.0) * 0.45) * sho * smoothstep(0.35, 0.6, fo) * 0.7;
	// under way: the wave she throws from her bow, and the long white road behind her
	if (ship_way.z > 0.01) {
		float back_ = ship.z - so.x;
		float arm = abs(abs(so.z) - (hb * step(abs(x), 1.0) + max(0.0, back_) * 0.17 + 0.3));
		f += (1.0 - smoothstep(0.0, 1.2 + back_ * 0.03, arm)) * step(0.0, back_) * exp(-back_ * 0.016) * smoothstep(0.3, 0.6, fo) * ship_way.z;
		float st = -ship.z - so.x;
		f += step(0.0, st) * (1.0 - smoothstep(3.0, 5.5 + st * 0.05, abs(so.z))) * exp(-st * 0.009) * smoothstep(0.32, 0.62, fo) * ship_way.z * 0.9;
	}
	}
	c = mix(c, vec3(0.62, 0.66, 0.64) * day * (0.7 + 0.3 * sh), clamp(f, 0.0, 1.0));
	// and at last it goes white
	float end = smoothstep(210.0, 520.0, length(wp.xz - vec2(4000.0, 60.0)));
	c = mix(c, sky_lo * day * 1.12, end);
	ALBEDO = c;
}
