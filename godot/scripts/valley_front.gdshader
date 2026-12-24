shader_type spatial;
render_mode cull_back;
// The valley's windows, doors, shutters, vents and paper (valley_dress.gd, build 108): each is one flat piece of wall, two
// triangles, and what stands behind it is found by following the eye in, as 1923's are (facade.gdshader). Seventy years on:
// dust baked to the glass, panes gone, boards nailed over, paint lifting, rust run down from every fixing.
// UV: metres from the piece's middle; UV2: its size; COLOR: what it is, its own number, its paint, how it's kept.
#include "res://scripts/noise.gdshaderinc"
//CUT
uniform vec3 sky_hi = vec3(0.2, 0.3, 0.44);
uniform vec3 sky_lo = vec3(0.6, 0.56, 0.48);
uniform float day = 1.0;          // how bright the sky is that the glass gives back
uniform float lamps = 0.0;        // how many of the rooms are lit
varying flat vec4 id;
varying vec3 wv;                  // the way in from the eye: across, up, and out of the wall
const vec3 PAINT[10] = {vec3(0.36, 0.33, 0.27), vec3(0.13, 0.2, 0.17), vec3(0.2, 0.1, 0.07), vec3(0.14, 0.19, 0.24), vec3(0.3, 0.2, 0.075),
	vec3(0.17, 0.125, 0.085), vec3(0.2, 0.2, 0.19), vec3(0.27, 0.075, 0.05), vec3(0.09, 0.085, 0.08), vec3(0.3, 0.31, 0.29)};
void vertex() {
	id = COLOR;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	wv = vec3(dot(v, t), v.y, dot(v, n));
}
float inside(vec2 p, vec2 h, float e) { vec2 d = abs(p) - h; return 1.0 - smoothstep(-e, e, max(d.x, d.y)); }
float rnd(float s, float k) { return fract(sin(s * 91.7 + k * 17.3) * 4375.85); }
float mould(vec2 p, vec2 h, float w, float e) {
	vec2 d = h - abs(p);
	float m = min(d.x, d.y);
	float r = smoothstep(0.0, e, m) * (1.0 - smoothstep(w, w + e, m));
	return r * (d.y < d.x ? sign(p.y) : -0.4 * sign(p.x));
}
const vec3 RUST = vec3(0.17, 0.066, 0.026);
// old boards, nailed up any way that would do: across q, seen at p; how covered, their colour, the line of their edges
float boards(vec2 q, vec2 h, float seed, float e, out vec3 col, out float ht) {
	float on = 0.0;
	col = vec3(0.0);
	ht = 0.0;
	int n = 3 + int(rnd(seed, 30.0) * 3.0);
	for (int i = 0; i < n; i++) {
		float f = float(i);
		float a = (rnd(seed, 31.0 + f) - 0.5) * (i == n - 1 ? 0.9 : 0.16);
		vec2 o = q - vec2((rnd(seed, 41.0 + f) - 0.5) * 0.12, h.y * (2.0 * (f + 0.5) / float(n) - 1.0) + (rnd(seed, 51.0 + f) - 0.5) * 0.06);
		o = vec2(o.x * cos(a) + o.y * sin(a), o.y * cos(a) - o.x * sin(a));
		vec2 hb = vec2(h.x + 0.1 + 0.08 * rnd(seed, 61.0 + f), 0.075 + 0.035 * rnd(seed, 71.0 + f));
		// (split ends)
		hb.x -= 0.09 * step(0.5, vnz(vec2(o.y * 60.0, f + seed * 9.0)));
		float b = inside(o, hb, e);
		// the shade it throws on what's under it
		float sh = inside(o + vec2(0.0, 0.02), hb + 0.02, 0.02);
		col *= mix(1.0, 0.5, sh * (1.0 - b));
		float g = vnz(vec2(o.x * 2.5 + f * 7.0, o.y * 70.0)) * 0.6 + vnz(vec2(o.x * 9.0, o.y * 160.0 + f)) * 0.4;
		vec3 w = mix(vec3(0.15, 0.115, 0.085), vec3(0.3, 0.27, 0.23), rnd(seed, 81.0 + f)) * (0.55 + 0.75 * g);
		w *= 1.0 + 0.5 * mould(o, hb, 0.012, e);
		vec2 nl = vec2(abs(o.x) - (hb.x - 0.07), o.y);
		w = mix(w, RUST * 0.5, (1.0 - smoothstep(0.007, 0.012, length(nl))) + 0.35 * smoothstep(0.012, 0.0, abs(nl.x)) * step(o.y, 0.0));
		col = mix(col, w, b);
		ht = mix(ht, 0.02, b);
		on = max(on, max(b, sh * 0.55));
	}
	return on;
}
// a hole knocked in a pane: 1 where the glass has gone
float hole(vec2 u, float s) {
	vec2 c = vec2(rnd(s, 3.0), rnd(s, 4.0)) * 0.6 + 0.2;
	vec2 d = u - c;
	// (long shards left standing between the cracks that ran out from the blow)
	float k = (atan(d.y, d.x) / TAU + 0.5) * 7.0;
	float i = floor(k);
	float a = rnd(i, s + 6.0);
	float b = rnd(mod(i + 1.0, 7.0), s + 6.0);
	float r = 0.16 + 0.62 * mix(a, b, fract(k));
	r *= 1.0 - 0.45 * smoothstep(0.28, 0.0, abs(fract(k) - 0.5)) * step(0.5, rnd(i, s + 8.0));
	return step(length(d), r);
}
void fragment() {
	vec2 p = UV;
	vec2 half_ = UV2 * 0.5;
	int kind = int(id.r * 32.0 + 0.5);
	float seed = id.g;
	vec3 pa = PAINT[int(id.b * 16.0 + 0.5)];
	int st = int(id.a * 16.0 + 0.5);      // 0 whole, 1 panes gone, 2 boarded, 3 looked after, 4 you can see in (a room's really there)
	vec2 fw = fwidth(p);
	float e = max(max(fw.x, fw.y), 0.0012);
	float far = smoothstep(0.015, 0.05, e);
	vec2 s = wv.xy / max(-wv.z, 0.08 * length(wv));
	float cosv = clamp(-wv.z / length(wv), 0.0, 1.0);
	vec3 rd = normalize(wv);
	vec3 c = pa;
	vec3 em = vec3(0.0);
	float ro = 0.85;
	float sp = 0.3;
	float glass = 0.0;
	float gr = gfbm(p * 0.7 + seed * 11.0, 2);
	float fine = vnz(p * 60.0 + seed * 31.0);
	// paint, chalked and lifting: k how much is left
	float lift = smoothstep(0.38, 0.62, gfbm(p * 2.3 + seed * 5.0, 2) + (fine - 0.5) * 0.25 * (1.0 - far));
	if (kind == 0 || kind == 1) {
		// ---- 0 a wooden window, 1 a workshop's steel one
		bool steel = kind == 1;
		float cas = steel ? 0.03 : 0.06;
		vec2 ho = half_ - cas;
		vec2 q = p + s * 0.07;
		float o0 = inside(p, ho, e);
		float o1 = inside(q, ho, e);
		vec3 wood = steel ? mix(RUST * (0.7 + 0.6 * fine), pa, lift * 0.8) : mix(vec3(0.21, 0.18, 0.15) * (0.6 + 0.6 * vnz(p * vec2(9.0, 80.0))), pa, lift * (st == 3 ? 1.0 : 0.75));
		c = wood * (1.0 + 0.35 * mould(p, half_, 0.02, e));
		c = mix(c, vec3(0.1, 0.085, 0.07) * (q.y > ho.y ? 0.4 : 1.0), o0 * (1.0 - o1));
		vec2 n = steel ? vec2(max(2.0, floor(UV2.x / 0.42 + 0.5)), max(2.0, floor(UV2.y / 0.38 + 0.5))) : vec2(2.0, UV2.y > 0.9 ? 2.0 : 1.0);
		vec2 u = (q + ho) / (2.0 * ho) * n;
		vec2 g = (0.5 - abs(fract(u) - 0.5)) / n * 2.0 * ho;
		vec2 bw = steel ? vec2(0.011) : vec2(0.03, 0.026);
		float pane = min(smoothstep(bw.x, bw.x + e, g.x), smoothstep(bw.y, bw.y + e, g.y));
		float ps = rnd(floor(u.x) + floor(u.y) * 7.0, seed + 1.7);
		float gone = 0.0;
		float bust = st == 1 ? 0.75 : st == 3 ? 0.0 : 0.22;
		if (rnd(ps, 9.0) < bust) { gone = rnd(ps, 10.0) < 0.4 ? 1.0 : hole(fract(u), ps); }
		c = mix(c, wood * 0.85 * (1.0 + 0.3 * mould(q, ho, 0.04, e)), o1);
		// the room: a dim back wall, whatever's left hanging, a light if somebody's in
		vec2 b = p + s * 2.4;
		vec3 room = mix(vec3(0.05, 0.043, 0.036), vec3(0.028), step(0.5, rnd(seed, 3.0))) * (0.7 + 0.5 * step(0.5, fract(b.x * 1.7 + seed)));
		room = mix(room, vec3(0.07, 0.062, 0.052), step(0.9, b.y));
		vec2 a = p + s * 0.2;
		vec3 glow = vec3(0.0);
		bool lit = st != 1 && st != 2 && rnd(seed, 5.0) < lamps;
		if (lit) { glow = vec3(1.0, 0.52, 0.18) * (0.18 + 0.9 * exp(-dot(b - vec2(0.3, 0.4), b - vec2(0.3, 0.4)) * 0.6)); }
		if (!steel && rnd(seed, 6.0) < (st == 3 ? 0.85 : 0.5)) {
			// a sheet or a pair of sacks for curtains
			float w = ho.x * (0.35 + 0.5 * rnd(seed, 7.0)) - 0.05 * sin(a.y * 5.0 + seed * 20.0);
			bool one = rnd(seed, 8.0) < 0.5;
			float cu = one ? step(a.x, w * 0.9) * step(-ho.y * 0.9 + 0.12 * sin(a.x * 4.0 + seed * 9.0), a.y) : step(w, abs(a.x));
			vec3 cc = mix(vec3(0.26, 0.23, 0.18), mix(vec3(0.2, 0.09, 0.07), vec3(0.1, 0.13, 0.14), rnd(seed, 11.0)), step(0.5, rnd(seed, 12.0)));
			cc *= 0.6 + 0.3 * sin(a.x * 50.0 + 2.0 * sin(a.y * 3.0));
			room = mix(room, cc * 0.6, cu);
			glow *= mix(vec3(1.0), cc * 2.0, cu);
		}
		float shd = mix(0.4, 1.0, smoothstep(0.0, 0.14, ho.y - q.y));
		float gl = pane * o1;
#ifdef CUT
		if (st == 4) {
			// a room you can walk into: what's left of the glass, and the hole
			if (gl > 0.5 && (gone > 0.5 || vnz(q * 40.0) > 0.16 + 0.35 * smoothstep(0.05, 0.0, min(g.x, g.y)))) { discard; }
			c = mix(c, vec3(0.3, 0.28, 0.24), gl);
			gl = 0.0;
		}
#endif
		c = mix(c * mix(1.0, shd, o1), room, gl);
		em = glow * gl;
		glass = gl * (1.0 - gone);
		// dust on what's left of the glass: thick in the corners and along the foot, wiped once in the middle
		float cor = 1.0 - smoothstep(0.0, 0.13, min(g.x, g.y));
		float dust = clamp(0.2 + 0.55 * cor + 0.45 * (gr - 0.35) + 0.25 * smoothstep(0.1, -0.4, q.y), 0.0, 0.9) * (st == 3 ? 0.45 : 1.0);
		c = mix(c, vec3(0.27, 0.235, 0.185) * (0.75 + 0.4 * fine), dust * glass);
		em *= 1.0 - dust * 0.4 * glass;
		// the broken edge catches the light
		float edge = clamp(fwidth(gone) , 0.0, 1.0) * gl * (1.0 - far);
		c = mix(c, vec3(0.28, 0.31, 0.29), edge * 0.4);
		glass *= 1.0 - dust * 0.75;
		if (st == 2) {
			vec3 bc;
			float bh;
			float on = boards(p, half_ - 0.03, seed, e, bc, bh);
			c = mix(c, bc, on);
			em *= 1.0 - on;
			glass *= 1.0 - on;
		}
	} else if (kind == 2) {
		// ---- a side door: planks or steel, on strap hinges, shut a long while
		vec2 ho = half_ - 0.06;
		vec2 q = p + s * 0.05;
		float o1 = inside(q + vec2(0.0, 0.06), ho + vec2(0.0, 0.0), e);
		float o0 = inside(p + vec2(0.0, 0.06), ho, e);
		c = mix(vec3(0.2, 0.17, 0.14) * (0.6 + 0.6 * vnz(p * vec2(70.0, 6.0))), pa * 0.8, lift * 0.5) * (1.0 + 0.4 * mould(p, half_, 0.02, e));
		c = mix(c, vec3(0.03), o0 * (1.0 - o1));
		bool iron = rnd(seed, 2.0) < 0.5;
		vec3 d;
		if (iron) {
			vec2 hp = vec2(ho.x - 0.09, ho.y * 0.42);
			vec2 l = vec2(q.x, abs(q.y) - ho.y * 0.48);
			d = mix(RUST * (0.6 + 0.8 * fine), pa, clamp(lift + 0.25, 0.0, 1.0));
			d *= 1.0 + 0.5 * mould(l, hp, 0.02, e);
			// rust up from the foot
			d = mix(d, RUST * (0.6 + 0.7 * fine), smoothstep(0.5, 0.0, q.y + ho.y + (gr - 0.5) * 0.5) * 0.85);
		} else {
			float k = q.x / 0.14;
			float j = (0.5 - abs(fract(k) - 0.5)) * 0.14;
			float gg = vnz(vec2(q.x * 80.0, q.y * 3.0 + floor(k) * 9.0));
			d = mix(vec3(0.17, 0.135, 0.1) * (0.5 + 0.8 * gg), pa * (0.8 + 0.3 * gg), lift * 0.7) * (0.85 + 0.3 * rnd(floor(k), seed));
			d *= mix(0.3, 1.0, smoothstep(0.002, 0.008, j) * (1.0 - far) + far * 0.85);
			float led = inside(vec2(q.x, abs(q.y) - ho.y * 0.62), vec2(ho.x - 0.05, 0.07), e);
			d = mix(d, d * 1.25 + 0.01, led);
			d *= 1.0 - 0.5 * (inside(vec2(q.x, abs(q.y + 0.02) - ho.y * 0.62), vec2(ho.x - 0.05, 0.085), 0.01) - led);
		}
		// straps, a hasp and its padlock
		vec2 sl = vec2(q.x + ho.x * 0.45, abs(q.y) - ho.y * 0.62);
		float stp = inside(sl, vec2(ho.x * 0.55, 0.022), e);
		d = mix(d, RUST * (0.5 + 0.7 * fine), stp);
		vec2 lk = q - vec2(ho.x - 0.1, -0.02);
		d = mix(d, vec3(0.07, 0.065, 0.06), inside(lk, vec2(0.05, 0.016), e));
		d = mix(d, vec3(0.24, 0.17, 0.07), inside(lk + vec2(0.0, 0.05), vec2(0.026, 0.03), e));
		// what's been wiped, kicked and rained on it
		d *= 0.75 + 0.5 * gr;
		c = mix(c, d * mix(0.5, 1.0, smoothstep(0.0, 0.12, ho.y - 0.06 - q.y)), o1);
		ro = 0.75;
	} else if (kind == 3) {
		// ---- a roller shutter, down
		float fr = inside(p, half_ - vec2(0.07, 0.0), e);
		float y = p.y / 0.085;
		float a = fract(y) - 0.5;
		float sl = cos(a * 3.0);
		float dent = gfbm(p * 0.9 + seed * 3.0, 2);
		vec3 d = pa * (0.55 + 0.55 * mix(sl * (a > 0.0 ? 1.0 : 0.72), 0.75, far)) * (0.8 + 0.4 * dent);
		float ru = smoothstep(0.5, 0.75, gfbm(vec2(p.x * 1.3, p.y * 0.5) + seed * 7.0, 2) + 0.25 * smoothstep(0.7, 0.0, p.y + half_.y));
		d = mix(d, RUST * (0.5 + 0.8 * fine) * (0.6 + 0.5 * sl), ru);
		// somebody's mark, sprayed on it
		if (rnd(seed, 21.0) < 0.6) {
			vec2 g = (p - vec2(0.0, -half_.y * 0.1)) / (min(half_.x, half_.y) * 0.62);
			float r = length(g);
			float an = atan(g.y, g.x);
			float m = rnd(seed, 22.0) < 0.5 ? min(abs(r - 0.8), min(abs(g.x + 0.02 * sin(g.y * 9.0)) + step(0.8, r), abs(abs(g.x) + g.y * 0.9 - 0.02) + step(0.0, g.y) + step(0.8, r)))
				: min(abs(g.y - 0.5 * sin(g.x * 4.0 + seed * 9.0)) + step(1.0, abs(g.x)), abs(r - 0.35 - 0.05 * sin(an * 3.0)));
			float spr = smoothstep(0.11, 0.05, m + (fine - 0.5) * 0.04);
			d = mix(d, mix(vec3(0.3, 0.04, 0.03), vec3(0.4, 0.38, 0.33), step(0.5, rnd(seed, 23.0))) * (0.7 + 0.4 * sl), spr * 0.75 * (1.0 - ru * 0.6));
		}
		c = mix(vec3(0.12, 0.1, 0.09) * (0.8 + 0.4 * fine), d, fr);
		c = mix(c, vec3(0.05), inside(p + vec2(0.0, half_.y - 0.05), vec2(half_.x - 0.07, 0.012), e));
		ro = 0.7;
	} else if (kind == 4) {
		// ---- a louvred vent, rust run down from it
		vec2 ho = half_ - 0.035;
		float o = inside(p, ho, e);
		float a = fract(p.y / 0.06);
		vec3 m = mix(vec3(0.24, 0.23, 0.21), RUST * 1.3, 1.0 - lift * 0.7);
		c = m * (1.0 + 0.4 * mould(p, half_, 0.02, e));
		c = mix(c, mix(m * (0.35 + 0.9 * a), m * 0.75, far), o);
		ro = 0.8;
	}
#ifdef CUT
	else if (kind == 5) {
		// ---- paper on a wall: bills pasted one over another, sunned, torn
		float on = 0.0;
		for (int i = 0; i < 4; i++) {
			float f = float(i);
			if (rnd(seed, 90.0 + f) < 0.2) { continue; }
			vec2 o = p - (vec2(rnd(seed, 91.0 + f), rnd(seed, 95.0 + f)) - 0.5) * (UV2 - vec2(0.42, 0.55));
			float a = (rnd(seed, 99.0 + f) - 0.5) * 0.14;
			o = vec2(o.x * cos(a) + o.y * sin(a), o.y * cos(a) - o.x * sin(a));
			vec2 h = vec2(0.17, 0.23) * (0.8 + 0.35 * rnd(seed, 103.0 + f));
			float tear = 0.1 * pow(gfbm(o * 3.0 + f * 5.0 + seed * 17.0, 2), 2.0) + 0.06 * step(0.55, vnz(o * 9.0 + f * 3.0));
			vec2 dd = abs(o) - h;
			float dg = o.x * sign(rnd(seed, 107.0 + f) - 0.5) + o.y - (h.x + h.y) * (0.45 + 0.5 * rnd(seed, 111.0 + f));
			if (max(max(dd.x, dd.y), dg) + tear * 0.35 > 0.0) { continue; }
			vec3 pc = mix(vec3(0.44, 0.38, 0.28), vec3(0.36, 0.33, 0.29), rnd(seed, 115.0 + f)) * (0.72 + 0.4 * vnz(o * 12.0));
			// a head and a line of black under a heading, or rows of type
			vec2 l = o / h;
			float ink = 0.0;
			if (rnd(seed, 119.0 + f) < 0.55) {
				ink = max(step(abs(l.y - 0.76), 0.12) * step(abs(l.x), 0.8) * step(0.25, fract(l.x * 4.6)), 0.0);
				ink = max(ink, 0.75 * step(length((l - vec2(0.0, 0.18)) * vec2(1.25, 1.0)), 0.3));
				ink = max(ink, 0.75 * step(length((l - vec2(0.0, -0.42)) * vec2(0.75, 1.5)), 0.42) * step(-0.45, l.y));
				ink = max(ink, step(abs(l.y + 0.74), 0.1) * step(abs(l.x), 0.7) * step(0.3, fract(l.x * 5.3)));
			} else {
				ink = step(abs(l.y - 0.7), 0.14) * step(abs(l.x), 0.8) * step(0.22, fract(l.x * 3.7));
				ink = max(ink, 0.8 * step(0.5, fract(l.y * 6.0)) * step(l.y, 0.4) * step(-0.8, l.y) * step(abs(l.x), 0.75 - 0.3 * rnd(floor(l.y * 6.0), seed)));
			}
			vec3 ic = mix(vec3(0.07, 0.06, 0.055), vec3(0.24, 0.05, 0.035), step(0.6, rnd(seed, 123.0 + f)));
			pc = mix(pc, ic, ink * 0.75 * (0.6 + 0.4 * vnz(o * 30.0)));
			c = pc;
			on = 1.0;
		}
		if (on < 0.5) { discard; }
		ro = 0.95;
		sp = 0.1;
	}
#endif
	if (glass > 0.005) {
		// what it gives back: a hazy sky over a dark line of hills
		float f = 0.05 + 0.6 * pow(1.0 - cosv, 4.0);
		float up = rd.y / max(length(rd.xz), 0.001) + 0.06 * (vnz(p * 2.0 + seed * 3.0) - 0.5);
		vec3 sk = mix(vec3(0.17, 0.125, 0.085), mix(sky_lo, sky_hi, smoothstep(0.1, 1.1, up)), smoothstep(0.05, 0.12, up)) * day;
		em += sk * f * glass;
		ro = mix(ro, 0.22, glass);
	}
	if (kind != 5) { c *= 0.82 + 0.36 * gr; }
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = ro;
	SPECULAR = sp;
}
