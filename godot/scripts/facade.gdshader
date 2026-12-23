shader_type spatial;
render_mode cull_back;
// 1923's windows, doors and stonework (dream_facade.gd, build 107). Each is one flat piece of wall, two triangles; what
// stands behind it is worked out by following the eye in: the reveal of the brickwork, the sashes one behind the other,
// their bars, a blind or a pair of curtains, the room. Nothing there costs a corner more than the painted grey panes did.
// UV: metres from the piece's middle; UV2: its size; COLOR: what it is, its own number, its paint, how it's divided.
#include "res://scripts/noise.gdshaderinc"
//CUT
uniform vec3 sky_hi = vec3(0.16, 0.3, 0.52);
uniform vec3 sky_lo = vec3(0.72, 0.73, 0.7);
uniform float day = 1.0;          // how bright the sky is that the glass gives back
uniform float lamps = 0.0;        // how many of the rooms are lit

varying flat vec4 id;
varying vec3 wv;                  // the way in from the eye: across, up, and out of the wall
varying vec3 wn;
const vec3 PAINT[12] = {vec3(0.62, 0.59, 0.5), vec3(0.03, 0.085, 0.05), vec3(0.018, 0.018, 0.02), vec3(0.16, 0.025, 0.02), vec3(0.025, 0.04, 0.085),
	vec3(0.13, 0.055, 0.022), vec3(0.42, 0.385, 0.315), vec3(0.09, 0.075, 0.045), vec3(0.2, 0.21, 0.2), vec3(0.36, 0.2, 0.05), vec3(0.42, 0.16, 0.08), vec3(0.3, 0.09, 0.055)};
void vertex() {
	id = COLOR;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	wv = vec3(dot(v, t), v.y, dot(v, n));
	wn = n;
}
float inside(vec2 p, vec2 h, float e) { vec2 d = abs(p) - h; return 1.0 - smoothstep(-e, e, max(d.x, d.y)); }
float rnd(float s, float k) { return fract(sin(s * 91.7 + k * 17.3) * 4375.85); }
// what the glass gives back: the sky, and the roofs across the way with their own rows of windows
vec3 back(vec3 d, float cosv, vec2 at) {
	// (old glass isn't flat: each pane bends it its own way)
	float w = gn(at * 2.1) - 0.5;
	float up = d.y / max(length(d.xz), 0.001) + w * 0.12;
	float az = atan(d.x, -d.z) * 3.0 + w * 0.4 + at.x * 0.05;
	vec3 s = mix(sky_lo, sky_hi, smoothstep(0.0, 1.1, up));
	s = mix(s, vec3(0.9, 0.88, 0.84), smoothstep(0.5, 0.72, vnz(vec2(az * 2.0, up * 5.0) + 7.0)) * 0.6);
	float roof = 0.34 + 0.22 * floor(vnz(vec2(floor(az * 1.4), 3.0)) * 4.0) * 0.25;
	vec3 b = mix(vec3(0.16, 0.1, 0.075), vec3(0.25, 0.2, 0.15), rnd(floor(az * 1.4), 2.0));
	b *= 1.0 - 0.5 * step(0.5, fract(az * 5.0)) * step(0.45, fract(up * 9.0));
	return mix(b * 0.8, s, smoothstep(roof - 0.02, roof + 0.02, up)) * day;
}
// a raised or a sunk panel's edge: lit from above
float mould(vec2 p, vec2 h, float w, float e) {
	vec2 d = h - abs(p);
	float m = min(d.x, d.y);
	float r = smoothstep(0.0, e, m) * (1.0 - smoothstep(w, w + e, m));
	float dir = d.y < d.x ? sign(p.y) : -0.4 * sign(p.x);
	return r * dir;
}
float grid(vec2 u, vec2 n, vec2 size, float w, float e) {
	vec2 g = (0.5 - abs(fract(u * n) - 0.5)) / n * size;
	float a = n.x > 1.5 ? 1.0 - smoothstep(w, w + e, g.x) : 0.0;
	float b = n.y > 1.5 ? 1.0 - smoothstep(w, w + e, g.y) : 0.0;
	return max(a, b);
}
// behind the glass: 0 a home, 1 an office or a workshop, 2 a shop's window with its goods in it
vec3 room(vec2 p, vec2 s, vec2 h, float seed, int what, out vec3 glow) {
	glow = vec3(0.0);
	vec2 a = p + s * 0.2;
	float r = rnd(seed, 1.0);
	vec3 c;
	// the far wall and the ceiling, dim
	float dep = what == 2 ? 1.1 : 2.6;
	vec2 b = p + s * dep;
	vec3 wall = mix(vec3(0.12, 0.09, 0.06), vec3(0.07, 0.085, 0.07), step(0.5, rnd(seed, 3.0)));
	c = wall * (0.55 + 0.3 * step(0.5, fract(b.x * 4.0)));
	c = mix(c, vec3(0.17, 0.15, 0.12), smoothstep(h.y + 0.35, h.y + 0.45, b.y));
	c *= 0.5;
	bool lit = rnd(seed, 5.0) < lamps;
	if (lit) { glow = vec3(0.9, 0.55, 0.22) * (0.3 + 0.7 * exp(-dot(b - vec2(0.2, 0.3), b - vec2(0.2, 0.3)) * 0.5)); }
	if (what == 0) {
		if (r < 0.5) {
			// a pair of curtains, tied back at the sides, over a half-net
			float tie = h.x * (0.42 + 0.3 * pow(clamp((h.y * 0.15 - a.y) / h.y, -1.0, 1.0), 2.0) - 0.35 * smoothstep(-0.1, 1.0, a.y / h.y));
			float cu = smoothstep(tie - 0.01, tie + 0.01, abs(a.x));
			vec3 cc = mix(vec3(0.5, 0.46, 0.36), mix(vec3(0.3, 0.06, 0.05), vec3(0.09, 0.15, 0.13), rnd(seed, 7.0)), step(0.45, rnd(seed, 6.0)));
			float f = 0.72 + 0.28 * sin(a.x * 95.0 + sin(a.y * 7.0) * 0.8);
			c = mix(c, cc * f * 0.62, cu);
			glow *= mix(vec3(1.0), cc * 1.4, cu);
			float net = step(a.y, -h.y * 0.05) * (1.0 - cu);
			c = mix(c, vec3(0.42, 0.41, 0.37) * (0.7 + 0.3 * sin(a.x * 60.0)), net * 0.6);
		} else if (r < 0.82) {
			// a roller blind, down as far as whoever it was left it
			float y = h.y * (0.75 - 1.3 * rnd(seed, 8.0));
			float bl = step(y, a.y);
			vec3 bc = mix(vec3(0.46, 0.4, 0.27), vec3(0.1, 0.17, 0.1), step(0.6, rnd(seed, 9.0)));
			c = mix(c, bc * (0.62 - 0.2 * step(a.y, y + 0.035)), bl);
			glow *= mix(vec3(1.0), bc * 1.6, bl);
		}
	} else if (what == 1) {
		float y = h.y * (0.9 - 0.9 * rnd(seed, 8.0));
		c = mix(c, vec3(0.38, 0.34, 0.24) * 0.6, step(y, a.y));
	} else {
		// the goods on their steps, on cloth, before a curtain
		vec3 cl = mix(vec3(0.2, 0.03, 0.03), vec3(0.04, 0.09, 0.06), step(0.5, rnd(seed, 4.0)));
		c = cl * (0.5 + 0.3 * sin(b.x * 40.0));
		for (int i = 0; i < 2; i++) {
			vec2 g = p + s * (0.75 - float(i) * 0.4);
			float base = -h.y + 0.3 - float(i) * 0.26;
			float k = floor(g.x / 0.34);
			float o = rnd(k + seed * 40.0, 11.0 + float(i));
			vec2 l = vec2(g.x - (k + 0.5) * 0.34, g.y - base);
			float hh = 0.14 + 0.34 * rnd(k + seed * 40.0, 12.0 + float(i));
			float ww = 0.06 + 0.075 * rnd(k, 13.0);
			// a box, a bottle, a round tin or a hat
			float wd = o < 0.35 ? ww : o < 0.6 ? ww * mix(1.0, 0.35, smoothstep(hh * 0.55, hh * 0.72, l.y)) : o < 0.8 ? ww * sqrt(max(0.0, 1.0 - pow(l.y / hh, 4.0))) : ww * mix(1.5, 0.75, step(0.03, l.y));
			float on = step(abs(l.x), wd) * step(0.0, l.y) * step(l.y, hh) * step(0.14, o);
			vec3 gc = 0.12 + 0.4 * vec3(rnd(k, 21.0), rnd(k, 22.0) * 0.8, rnd(k, 23.0) * 0.6);
			gc *= 0.55 + 0.45 * sqrt(max(0.0, 1.0 - pow(l.x / max(wd, 0.001), 2.0)));
			gc = mix(gc, vec3(0.55, 0.5, 0.38), step(abs(l.y - hh * 0.4), 0.03) * step(o, 0.7));
			c = mix(c, gc, on);
			c = mix(c, cl * 1.3, step(g.y, base) * step(base - 0.24, g.y));
		}
		glow = c * 0.5 * (0.35 + lamps);
	}
	return c;
}
void fragment() {
	vec2 p = UV;
	vec2 half_ = UV2 * 0.5;
	int kind = int(id.r * 32.0 + 0.5);
	float seed = id.g;
	vec3 pa = PAINT[int(id.b * 16.0 + 0.5)];
	int dv = int(id.a * 16.0 + 0.5);
	vec2 fw = fwidth(p);
	float e = max(max(fw.x, fw.y), 0.0012);
	float far = smoothstep(0.02, 0.06, e);
	vec2 s = wv.xy / max(-wv.z, 0.05 * length(wv));
	float cosv = clamp(-wv.z / length(wv), 0.0, 1.0);
	vec3 rd = normalize(wv);
	rd.z = -rd.z;
	vec3 c = pa;
	vec3 em = vec3(0.0);
	float ro = 0.6;
	float sp = 0.4;
	float h = 0.0;                 // how far it stands out, for the light to find
	float glass = 0.0;
	vec3 glow = vec3(0.0);
	vec2 at = p;
	int what = kind == 1 ? 2 : (kind == 5 || kind == 8 ? 1 : 0);
	// from down the street: a frame, a dark pane, the sky in it, and no more worked out than that
	bool cheap = e > 0.042;
	if (cheap && (kind == 0 || kind == 5 || kind == 6 || kind == 8)) {
		float o0 = inside(p, half_ - 0.1, e);
		float bar = 1.0 - smoothstep(0.03, 0.03 + e, abs(p.y));
		float r1 = rnd(seed, 1.0);
		vec3 in_ = r1 < 0.5 ? vec3(0.16, 0.14, 0.11) : mix(vec3(0.05), vec3(0.22, 0.19, 0.13), step(0.75 - 1.3 * rnd(seed, 8.0), p.y / half_.y));
		c = mix(pa, in_ * 0.8, o0 * (1.0 - bar * 0.7));
		glass = o0 * (1.0 - bar * 0.7);
		glow = rnd(seed, 5.0) < lamps ? vec3(0.6, 0.38, 0.16) * 0.7 : vec3(0.0);
	} else if (kind == 0 || kind == 5 || kind == 6 || kind == 7 || kind == 8) {
		// ---- a window in its opening: 0 sashes, 5 a workshop's iron panes, 6 a ship's, 7 from inside, 8 an office's three
		float cas = kind == 5 ? 0.03 : 0.065;
		vec2 ho = half_ - cas;
		float d1 = kind == 6 ? 0.04 : kind == 5 ? 0.16 : 0.1;
		vec2 q1 = p + s * d1;
		float o0 = inside(p, ho, e);
		float o1 = inside(q1, ho, e);
		h = (1.0 - o0) * 0.02;
		c = pa * (1.0 + 0.35 * mould(p, half_, 0.022, e));
		// the reveal: brick or plaster, dark at the top where the light doesn't fall
		vec3 rv = vec3(0.24, 0.2, 0.165) * (q1.y > ho.y ? 0.3 : q1.y < -ho.y ? 1.25 : 0.6);
		c = mix(c, rv, o0 * (1.0 - o1));
		float un = kind == 8 ? 3.0 : float(max(dv / 4, 1));
		bool up = q1.y > 0.0 || kind == 5 || kind == 6;
		vec2 q = up ? q1 : p + s * (d1 + 0.045);
		float uw = 2.0 * ho.x / un;
		float ux = kind == 8 ? (abs(q.x) < ho.x * 0.5 ? q.x : abs(q.x) - ho.x * 0.75) : (fract((q.x + ho.x) / uw) - 0.5) * uw;
		float uh = kind == 8 ? (abs(q.x) < ho.x * 0.5 ? ho.x * 0.5 : ho.x * 0.25) : uw * 0.5;
		bool two = !(kind == 5 || kind == 6 || (kind == 8 && abs(q.x) < ho.x * 0.5));
		vec2 cc = vec2(ux, two ? (up ? q.y - ho.y * 0.5 : q.y + ho.y * 0.5) : q.y);
		vec2 hs = vec2(uh, two ? ho.y * 0.5 : ho.y);
		float st = kind == 5 ? 0.02 : 0.042;
		vec2 hp = hs - st;
		float pane = inside(cc, hp, e);
		int sty = dv - (dv / 4) * 4;
		vec2 n = kind == 5 ? vec2(4.0, 5.0) : kind == 6 ? vec2(1.0) : sty == 0 ? vec2(1.0) : sty == 1 ? vec2(2.0, 1.0) : sty == 2 ? (up ? vec2(3.0, 2.0) : vec2(1.0)) : vec2(2.0, 2.0);
		float bar = grid(cc / (2.0 * hp) + 0.5, n, 2.0 * hp, 0.009, e) * (1.0 - far * 0.7);
		vec3 sash = pa * (0.95 + 0.3 * mould(cc, hs, st, e)) * (up ? 1.0 : 0.85);
		float g = pane * (1.0 - bar) * o1;
		c = mix(c, sash, o1);
		// the lintel's and the wall's own shade on the sashes
		float shd = mix(0.45, 1.0, smoothstep(0.0, 0.16, ho.y - q1.y)) * mix(0.75, 1.0, smoothstep(0.0, 0.05, ho.x - abs(q1.x)));
		c *= mix(1.0, shd, o1);
		if (kind == 7) {
			// from inside: the day comes in through nets
			vec2 a = p + s * -0.1;
			vec3 out_ = mix(sky_lo * 0.9, sky_hi + 0.25, clamp((p.y + s.y * 6.0) / 6.0 + 0.2, 0.0, 1.0));
			out_ = mix(vec3(0.3, 0.27, 0.22), out_, smoothstep(-0.3, 0.6, p.y + s.y * 3.0));
			float cu = smoothstep(half_.x * 0.55, half_.x * 0.58, abs(a.x) + 0.12 * a.y);
			vec3 cc2 = vec3(0.7, 0.62, 0.46) * (0.75 + 0.25 * sin(a.x * 90.0));
			em = out_ * g * 0.9 * day * (1.0 - cu);
			c = mix(c, cc2 * 0.6, cu * o0);
			em += cc2 * cu * o0 * 0.25 * day;
			g = 0.0;
		}
		glass = g;
		at = cc + seed * 9.0 + (up ? 0.0 : 3.0);
		if (g > 0.01 && kind != 7) {
			vec3 r_ = room(q, s, ho, seed, what, glow);
			c = mix(c, r_ * mix(0.6, 1.0, shd), g);
		}
	} else if (kind == 1) {
		// ---- a shop's front: a panelled riser, plate glass in its frame, small panes over it
		float ri = -half_.y + 0.55;
		float tr = half_.y - 0.5;
		float n = max(1.0, floor(UV2.x / 1.9 + 0.5));
		float pw = UV2.x / n;
		float ux = (fract((p.x + half_.x) / pw) - 0.5) * pw;
		c = pa;
		if (p.y < ri) {
			vec2 l = vec2(ux, p.y - (ri - half_.y) * 0.5 - 0.02);
			vec2 hp = vec2(pw * 0.5 - 0.1, 0.17);
			c *= 1.0 + 0.6 * mould(l, hp, 0.02, e) + 0.35 * mould(l, hp - 0.035, 0.012, e);
			h = -0.012 * inside(l, hp, e) + 0.014 * inside(l, hp - 0.05, e);
			c = mix(c, vec3(0.2, 0.19, 0.17), step(p.y, -half_.y + 0.09) * 0.8);
		} else {
			bool hi = p.y > tr;
			vec2 q = p + s * 0.06;
			float uq = (fract((q.x + half_.x) / pw) - 0.5) * pw;
			vec2 lc = hi ? vec2(uq, q.y - (tr + half_.y) * 0.5) : vec2(uq, q.y - (ri + tr) * 0.5);
			vec2 hh = hi ? vec2(pw * 0.5 - 0.04, 0.2) : vec2(pw * 0.5 - 0.035, (tr - ri) * 0.5 - 0.03);
			float g = inside(lc, hh, e);
			c = pa * (1.0 + 0.4 * mould(vec2(ux, 0.0), vec2(pw * 0.5, 9.0), 0.035, e));
			c *= mix(1.0, 0.6, smoothstep(0.0, 0.02, g) * (1.0 - g));
			if (hi) {
				float b = grid(lc / (2.0 * hh) + 0.5, vec2(floor(pw / 0.16), 2.0), 2.0 * hh, 0.006, e) * (1.0 - far * 0.6);
				vec3 pg = mix(vec3(0.2, 0.28, 0.24), vec3(0.32, 0.27, 0.14), rnd(floor((lc.x + 9.0) / 0.16) + floor(lc.y / 0.2), seed)) * 0.5;
				c = mix(c, mix(pg, vec3(0.03), b), g);
				glass = g * (1.0 - b) * 0.7;
				glow = pg * 0.3 * lamps;
			} else {
				vec3 r_ = room(vec2(q.x, q.y - (ri + tr) * 0.5), s, vec2(half_.x, (tr - ri) * 0.5), seed, 2, glow);
				c = mix(c, r_, g);
				glass = g;
			}
			at = p * 0.4 + seed * 9.0;
		}
	} else if (kind == 2 || kind == 9) {
		// ---- a front door: a fanlight over it, glass in its upper half (or all panels: dv 1), brass on it. 9: a ship's
		float fan = kind == 9 ? 0.0 : 0.42;
		vec2 ho = half_ - vec2(0.075, 0.04);
		vec2 q = p + s * (kind == 9 ? 0.03 : 0.12);
		float o0 = inside(p - vec2(0.0, -0.04), ho, e);
		float o1 = inside(q - vec2(0.0, -0.04), ho, e);
		c = pa * (1.0 + 0.4 * mould(p, half_, 0.03, e));
		h = (1.0 - o0) * 0.02;
		c = mix(c, vec3(0.13, 0.11, 0.09) * (q.y > ho.y ? 0.4 : 1.0), o0 * (1.0 - o1));
		float bar = half_.y - fan - 0.08;
		vec3 leaf = PAINT[int(mod(id.b * 16.0 + 0.5 + floor(seed * 5.0) + 1.0, 6.0))];
		if (kind == 9) { leaf = pa; }
		float shd = mix(0.5, 1.0, smoothstep(0.0, 0.2, ho.y - q.y));
		if (fan > 0.0 && q.y > bar) {
			vec2 l = vec2(q.x, q.y - (bar + ho.y) * 0.5);
			float g = inside(l, vec2(ho.x - 0.05, (ho.y - bar) * 0.5 - 0.05), e) * o1;
			c = mix(c, pa * 0.8, o1);
			c = mix(c, vec3(0.05), g);
			glass = g;
			glow = vec3(0.7, 0.45, 0.2) * step(rnd(seed, 5.0), 0.2 + lamps) * 0.5;
		} else {
			float lo = -half_.y;
			float hl = bar - lo;
			vec2 l = vec2(q.x, q.y - lo);
			vec3 d = leaf;
			bool glz = dv != 1;
			// lower panels, a lock rail, and glass or two more panels over it
			vec2 a = vec2(abs(l.x) - ho.x * 0.5, l.y - hl * 0.24);
			vec2 ha = vec2(ho.x * 0.5 - 0.075, hl * 0.24 - 0.13);
			float m = mould(vec2(a.x * sign(l.x), a.y), ha, 0.018, e) + 0.6 * mould(vec2(a.x * sign(l.x), a.y), ha - 0.03, 0.012, e);
			h += -0.012 * inside(a, ha, e) + 0.012 * inside(a, ha - 0.045, e);
			vec2 b = glz ? vec2(l.x, l.y - hl * 0.71) : vec2(abs(l.x) - ho.x * 0.5, l.y - hl * 0.71);
			vec2 hb = glz ? vec2(ho.x - 0.11, hl * 0.29 - 0.1) : vec2(ho.x * 0.5 - 0.075, hl * 0.29 - 0.1);
			m += mould(b, hb, 0.018, e);
			d *= 1.0 + 0.7 * m;
			c = mix(c, d * shd, o1);
			if (glz) {
				float g = inside(b, hb - 0.018, e) * o1;
				c = mix(c, vec3(0.4, 0.38, 0.32) * (0.35 + 0.12 * sin(l.x * 80.0)), g);
				glass = g;
				at = l + seed * 5.0;
			}
			// the knob and its plate, the letterbox, a brass kick plate
			vec2 k = l - vec2(ho.x - 0.055, hl * 0.47);
			float br = inside(k, vec2(0.02, 0.085), e) + inside(l - vec2(0.0, 0.07), vec2(ho.x - 0.06, 0.045), e) * step(0.4, rnd(seed, 2.0)) + (glz ? 0.0 : inside(l - vec2(0.0, hl * 0.47), vec2(0.11, 0.026), e));
			float kn = 1.0 - smoothstep(0.024, 0.027, length(k - vec2(0.0, 0.02)));
			c = mix(c, vec3(0.42, 0.27, 0.08) * (0.7 + 0.5 * gn(l * vec2(40.0, 7.0))), clamp(br, 0.0, 1.0) * o1);
			c = mix(c, vec3(0.6, 0.4, 0.13) * (1.0 - 0.5 * smoothstep(-0.02, 0.03, -(k.y - 0.02))), kn * o1);
			ro = mix(ro, 0.3, max(kn, clamp(br, 0.0, 1.0)) * o1);
		}
	}
#ifdef CUT
	else if (kind == 3) {
		// ---- a porthole: brass, dogged shut, the cabin's dark behind it
		float r = length(p);
		float R = half_.x;
		if (r > R) { discard; }
		float g = 1.0 - smoothstep(R * 0.68 - e, R * 0.68 + e, r);
		float t = (r / R - 0.84) / 0.16;
		c = vec3(0.4, 0.26, 0.085) * (0.75 + 0.35 * (p.y / R) * -t);
		float a = atan(p.y, p.x);
		float bolt = 1.0 - smoothstep(0.03, 0.045, length(vec2((fract(a / TAU * 8.0) - 0.5) * TAU / 8.0 * R * 0.87, r - R * 0.87)) / R * 0.7);
		c *= 1.0 - 0.45 * bolt;
		h = sqrt(max(0.0, 1.0 - t * t)) * 0.02;
		ro = 0.34;
		vec2 q = p + s * 0.12;
		c = mix(c, mix(vec3(0.16, 0.12, 0.07), vec3(0.02, 0.018, 0.015), smoothstep(R * 0.55, R * 0.7, length(q))), g);
		glass = g;
		if (rnd(seed, 5.0) < 0.25 + lamps) { glow = vec3(0.8, 0.5, 0.2) * (1.0 - smoothstep(R * 0.3, R * 0.72, length(p + s * 0.3))); }
		at = p + seed * 9.0;
	} else if (kind == 4) {
		// ---- a great arched window: iron bars, a fan of them in its head
		float R = half_.x;
		vec2 hc = vec2(0.0, half_.y - R);
		vec2 u = p - hc;
		float d = u.y > 0.0 ? R - length(u) : min(R - abs(u.x), u.y + 2.0 * half_.y - R);
		if (d < 0.0) { discard; }
		vec2 q = p + s * 0.3;
		vec2 v = q - hc;
		float dq = v.y > 0.0 ? R - length(v) : min(R - abs(v.x), v.y + 2.0 * half_.y - R);
		float o0 = smoothstep(0.16 - e, 0.16 + e, d);
		float o1 = smoothstep(0.16 - e, 0.16 + e, dq);
		vec3 stn = vec3(0.44, 0.4, 0.33);
		c = stn * (0.85 + 0.3 * smoothstep(0.0, 0.03, d) - 0.25 * smoothstep(0.11, 0.16, d));
		c = mix(c, stn * (q.y > p.y ? 0.35 : 0.6), o0 * (1.0 - o1));
		float w = 0.035;
		float n = float(max(dv, 2));
		float b = 1.0 - smoothstep(0.24, 0.24 + e, dq);
		if (v.y > 0.0) {
			float r = length(v);
			float a = atan(v.y, abs(v.x)) / PI * 2.0 * floor(n * 0.75);
			b = max(b, (1.0 - smoothstep(w, w + e, abs(r - R * 0.45))));
			b = max(b, (1.0 - smoothstep(w * 0.7, w * 0.7 + e, (0.5 - abs(fract(a) - 0.5)) / floor(n * 0.75) * PI * 0.5 * r)) * step(R * 0.45, r));
		} else {
			float cw = 2.0 * (R - 0.2) / n;
			float gx = (0.5 - abs(fract((v.x + R - 0.2) / cw) - 0.5)) * cw;
			float gy = (0.5 - abs(fract(-v.y / 1.15) - 0.5)) * 1.15;
			b = max(b, 1.0 - smoothstep(w * 0.6, w * 0.6 + e, min(gx, gy)));
		}
		b = max(b, 1.0 - smoothstep(0.09, 0.09 + e, abs(v.y)));
		c = mix(c, pa * 0.9, o1);
		glass = o1 * (1.0 - b);
		vec3 hall = vec3(0.09, 0.075, 0.055) * (0.7 + 0.6 * step(0.5, fract((p.x + s.x * 7.0) * 0.14)));
		c = mix(c, hall, glass);
		glow = vec3(0.6, 0.4, 0.18) * 0.12 * (1.0 + lamps * 4.0);
		at = floor(v / vec2(0.7, 1.15)) * 3.1 + v * 0.5;
	} else if (kind == 10) {
		// ---- quoins: dressed stones up a corner, long and short (dv 1: the corner's on the right)
		float x = dv == 1 ? half_.x - p.x : p.x + half_.x;
		float cy = (p.y + half_.y) / 0.38;
		float k = floor(cy);
		float len = mod(k, 2.0) < 0.5 ? UV2.x : UV2.x * 0.6;
		if (x > len) { discard; }
		vec2 l = vec2(min(x, len - x), (0.5 - abs(fract(cy) - 0.5)) * 0.38);
		float m = min(l.x, l.y);
		c = pa * (0.85 + 0.25 * rnd(k, seed)) * (0.9 + 0.2 * gn(p * 9.0));
		c *= mix(0.45, 1.0, smoothstep(0.004, 0.02, m));
		h = smoothstep(0.004, 0.03, m) * 0.02;
		ro = 0.9;
		sp = 0.2;
	} else if (kind == 11) {
		// ---- a flat arch of bricks stood on end, with its keystone
		float t = (p.y + half_.y) / UV2.y;
		float w = mix(half_.x - 0.13, half_.x, t);
		if (abs(p.x) > w) { discard; }
		float u = p.x / w * floor(UV2.x / 0.15) * 0.5;
		float key = step(abs(p.x), 0.085 + 0.04 * t);
		float j = (0.5 - abs(fract(u) - 0.5));
		c = pa * (0.75 + 0.4 * rnd(floor(u), seed)) * (0.88 + 0.24 * gn(p * 14.0));
		c = mix(c * vec3(0.5), c, smoothstep(0.03, 0.1, j) * (1.0 - far) + far * 0.8);
		h = smoothstep(0.03, 0.12, j) * 0.012;
		c = mix(c, vec3(0.42, 0.385, 0.315) * (0.9 + 0.2 * gn(p * 11.0)), key);
		h = mix(h, 0.035, key);
		ro = 0.92;
		sp = 0.2;
	}
#endif
	else if (kind == 12) {
		// ---- a carved frieze: dentils over rosettes and swags
		float u = p.x / 0.62;
		vec2 l = vec2(fract(u) - 0.5, p.y / UV2.y);
		float dn = step(0.28, l.y) * step(l.y, 0.46) * smoothstep(0.5, 0.42, abs(fract(p.x / 0.17) - 0.5) * 1.6);
		vec2 q = vec2(l.x * 0.62, p.y + 0.05 * UV2.y);
		float r = length(q);
		float a = atan(q.y, q.x);
		float R = min(0.12, UV2.y * 0.25);
		float ros = smoothstep(R, R * 0.8, r + 0.25 * R * abs(sin(a * 4.0))) * (0.6 + 0.4 * cos(r / R * 6.0));
		vec2 z = vec2((abs(fract(u) - 0.5) - 0.5) * 0.62, q.y);
		float sw = abs(z.y + 0.09 - 3.4 * z.x * z.x) - 0.018 * (1.0 + 0.4 * sin(z.x * 90.0));
		h = 0.03 * dn + 0.022 * ros + 0.02 * smoothstep(0.012, 0.0, sw) * step(R * 1.05, r);
		h += 0.012 * (1.0 - smoothstep(0.44, 0.47, abs(l.y)));
		c = pa * (0.72 + 9.0 * h) * (0.9 + 0.2 * gn(p * 8.0));
		ro = 0.9;
		sp = 0.2;
	} else if (kind == 13) {
		// ---- a sunk panel under a window, a flower cut in it
		vec2 hp = half_ - 0.05;
		float r = length(p * vec2(0.75, 1.0));
		float a = atan(p.y, p.x * 0.75);
		float R = hp.y * 0.8;
		float fl = smoothstep(R, R * 0.7, r + R * 0.3 * abs(sin(a * 3.0)));
		h = -0.02 * inside(p, hp, 0.012) + 0.022 * fl * (0.7 + 0.3 * cos(r / R * 9.0));
		vec2 lf = vec2(abs(p.x) - hp.x * 0.55, p.y + 0.02 * sin(p.x * 30.0));
		h += 0.014 * smoothstep(0.035, 0.0, abs(lf.y) - 0.04 * (1.0 - abs(lf.x) / (hp.x * 0.3)));
		c = pa * (0.95 + 7.0 * h) * (0.9 + 0.2 * gn(p * 8.0));
		ro = 0.9;
		sp = 0.2;
	}
	// what the pane gives back, over what's behind it
	if (glass > 0.0) {
		float f = 0.1 + 0.9 * pow(1.0 - cosv, 4.0);
		em += back(vec3(rd.x, rd.y, -rd.z), cosv, at) * f * glass;
		em += glow * glass;
		c *= 1.0 - f * glass;
		ro = mix(ro, 0.12, glass);
		sp = mix(sp, 0.6, glass);
		if (!cheap) c = mix(c, c * 0.8 + vec3(0.02, 0.018, 0.014), glass * smoothstep(0.55, 0.8, gn(p * 3.0 + seed * 7.0)) * 0.5);
	}
	// the weather on the paint and the stone
	if (!cheap) { c *= 1.0 - (1.0 - glass) * 0.22 * smoothstep(0.45, 0.8, gn(vec2(p.x * 9.0, p.y * 1.6) + seed * 31.0)); }
	if (h != 0.0 && far < 1.0) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		NORMAL = normalize(mix(normalize(abs(det) * NORMAL - g * 0.7), NORMAL, far));
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = ro;
	SPECULAR = sp;
}
