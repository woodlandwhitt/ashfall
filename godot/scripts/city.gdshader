shader_type spatial;
// The surfaces of a city in its prime (build 107): 1923 Meridian is nobody's ruin, and the wasteland's walls, chipped and
// stained, made it look like one. All worked out from where a point stands in the world.
// mode 0: dressed stone in courses   1: plain dressed stone (sills, hoods, columns)   2: gloss paint on wood or iron
// 3: a room's wall: panelling to the waist, paper above it, a rail, plaster   4: tiled wall   5: stucco
// 6: streets: granite setts, a gutter by the kerb   7: pavement flags and their kerb   8: the plaza's brick, laid herringbone
// 9: scrubbed deck planking   10: the wharf's heavy timbers   11: polished wood   12: a pressed-tin ceiling   13: grass
#include "res://scripts/noise.gdshaderinc"
uniform int mode = 0;
uniform vec3 base : source_color = vec3(0.7, 0.66, 0.57);
uniform vec3 alt : source_color = vec3(0.4, 0.3, 0.2);
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
float rnd(vec2 p) { return nz_hash1(p); }
// a block in running courses: distance to its joint, and which block it is
float courses(vec2 p, vec2 sz, out vec2 idb) {
	float r = floor(p.y / sz.y);
	float x = p.x / sz.x + 0.5 * mod(r, 2.0);
	idb = vec2(floor(x), r);
	vec2 f = vec2(fract(x), fract(p.y / sz.y));
	vec2 d = (0.5 - abs(f - 0.5)) * sz;
	return min(d.x, d.y);
}
void fragment() {
	vec3 an = abs(wn);
	// the face's own across and up
	vec2 p = an.y > 0.7 ? wp.xz : (an.x > an.z ? vec2(wp.z, wp.y) : vec2(wp.x, wp.y));
	bool flat_ = an.y > 0.7;
	float e = max(length(dFdx(p)), length(dFdy(p)));
	float far = smoothstep(0.012, 0.05, e);
	vec3 c = base;
	float h = 0.0;
	float ro = 0.85;
	float sp = 0.25;
	float me = 0.0;
	float big = (mode == 2 || mode == 5 || mode == 6) ? gn(p * 0.35 + 3.0) : 0.5;
	float mid = (mode == 9 || mode == 10 || mode == 11 || mode == 2 || mode == 13) ? 0.5 : gn(p * 2.3);
	if (mode == 0) {
		vec2 b;
		float d = courses(p + vec2(0.0, -0.15), vec2(1.1, 0.48), b);
		float j = smoothstep(0.004, 0.016 + e, d);
		c *= 0.86 + 0.22 * rnd(b) + 0.12 * (mid - 0.5);
		c = mix(c, c * vec3(1.03, 0.97, 0.88), rnd(b + 7.0));
		c *= mix(0.55, 1.0, max(j, far * 0.75));
		h = j * 0.012 + gn(p * 30.0) * 0.0015;
		// rain down the face from every ledge
		c *= 1.0 - 0.2 * smoothstep(0.5, 0.8, gn(vec2(p.x * 3.1, p.y * 0.22)));
	} else if (mode == 1) {
		c *= 0.9 + 0.2 * (mid - 0.5) + 0.12 * (gn(p * 17.0) - 0.5);
		c *= wn.y < -0.5 ? 0.75 : 1.0;
		h = gn(p * 34.0) * 0.0012;
		c *= 1.0 - 0.16 * smoothstep(0.5, 0.8, gn(vec2(p.x * 4.0, p.y * 0.5) + 5.0));
	} else if (mode == 2) {
		c *= 0.92 + 0.16 * (gn(p * vec2(2.0, 14.0)) - 0.5) + 0.12 * (big - 0.5);
		ro = 0.36 + 0.16 * gn(p * 11.0);
		sp = 0.5;
		h = gn(p * vec2(9.0, 60.0)) * 0.0006;
	} else if (mode == 3) {
		float y = wp.y - 0.18;
		if (y < 1.05) {
			// raised panels under a dado rail
			vec2 l = vec2(abs(fract(p.x / 0.62) - 0.5) * 0.62, abs(y - 0.55));
			float m = max(l.x - 0.2, l.y - 0.3);
			c = alt * (0.8 + 0.35 * gn(vec2(p.x * 34.0, p.y * 3.0)));
			h = smoothstep(0.03, 0.0, abs(m)) * 0.012 + smoothstep(0.0, -0.05, m) * 0.006;
			c *= mix(1.0, 0.6, smoothstep(0.012, 0.0, abs(m - 0.012)));
			c *= y > 1.0 ? 1.35 : (y < 0.12 ? 0.8 : 1.0);
			ro = 0.4;
			sp = 0.45;
		} else if (y < 3.0) {
			// a paper: stripes with a sprig between them
			float s = fract(p.x / 0.24);
			float st = smoothstep(0.03, 0.05, abs(s - 0.5)) ;
			c = base * (0.94 + 0.12 * step(0.25, abs(s - 0.5)));
			vec2 q = vec2((s - 0.5) * 0.24, (fract(p.y / 0.3 + 0.5 * mod(floor(p.x / 0.24), 2.0)) - 0.5) * 0.3);
			float a = atan(q.y, q.x);
			float fl = smoothstep(0.05, 0.042, length(q) + 0.012 * sin(a * 6.0));
			fl -= smoothstep(0.017, 0.012, length(q));
			c = mix(c, mix(base * 0.45, vec3(0.6, 0.45, 0.2), 0.5), clamp(fl, 0.0, 1.0) * 0.55 * (1.0 - far));
			c = mix(c * 0.7, c, st);
		} else {
			c = dot(base, vec3(0.333)) < 0.03 ? base * 0.8 : vec3(0.6, 0.56, 0.47);
			h = y < 3.08 ? 0.03 : 0.0;
			c *= y < 3.08 ? 0.7 : 1.0;
		}
		c *= 0.93 + 0.14 * (mid - 0.5);
	} else if (mode == 4) {
		vec2 b;
		float y = wp.y - 0.18;
		float d = courses(p, vec2(0.2, 0.1), b);
		float j = smoothstep(0.001, 0.004 + e, d);
		c = base * (0.95 + 0.08 * rnd(b));
		c = mix(c, alt, step(1.3, y) * step(y, 1.5));
		c = y > 2.9 ? vec3(0.62, 0.58, 0.49) : c * mix(0.62, 1.0, max(j, far));
		h = y > 2.9 ? 0.0 : j * 0.003;
		ro = y > 2.9 ? 0.9 : 0.16;
		sp = 0.5;
	} else if (mode == 5) {
		c *= 0.92 + 0.12 * (mid - 0.5) + 0.1 * (big - 0.5);
		h = gn(p * 42.0) * 0.0022;
		c *= 1.0 - 0.2 * smoothstep(0.52, 0.8, gn(vec2(p.x * 2.6, p.y * 0.18)));
		c *= mix(0.78, 1.0, smoothstep(0.1, 1.2, wp.y));
	} else if (mode == 6) {
		// which way the traffic goes here, and how far from the middle of the road
		float ax = abs(mod(wp.x - 3860.0, 40.0) - 20.0);
		float zz = min(min(abs(abs(wp.z) - 40.0), abs(abs(wp.z) - 80.0)), abs(abs(wp.z) - 120.0));
		bool ave = ax < 4.0;
		vec2 q = ave ? wp.xz : wp.zx;
		float off = ave ? ax : zz;
		// the rows bow a little; no mason's line is dead straight
		q.y += 0.03 * sin(q.x * 1.3) + 0.02 * (gn(q * 0.9) - 0.5);
		vec2 b;
		float r1 = 0.5;
		float j = 0.8;
		vec3 near_ = vec3(0.128, 0.12, 0.108);
		// (past where a sett's smaller than a pixel, none of it: the street's plain colour and its dust)
		if (far < 1.0) {
		float d = courses(q, vec2(0.23, 0.125), b);
		r1 = rnd(b);
		j = smoothstep(0.003, 0.03, d);
		vec3 st = mix(vec3(0.115, 0.112, 0.108), vec3(0.2, 0.185, 0.165), r1);
		st = mix(st, vec3(0.16, 0.12, 0.1), step(0.86, rnd(b + 3.0)));
		vec3 jt = vec3(0.075, 0.065, 0.05);
		near_ = mix(jt, st * (0.85 + 0.35 * gn(q * 38.0)), j);
		}
		c = mix(near_, vec3(0.128, 0.12, 0.108), far);
		h = (sqrt(j) * 0.014 + r1 * 0.004) * (1.0 - far);
		// where the wheels run they're polished; straw, dust and dung between
		float tr = smoothstep(0.5, 0.0, abs(abs(off - 1.9) - 0.75));
		ro = mix(0.78, 0.5, j * (0.35 + 0.5 * tr) * (1.0 - 0.5 * far));
		sp = 0.35;
		c = mix(c, vec3(0.2, 0.165, 0.11), 0.4 * smoothstep(0.52, 0.8, gn(wp.xz * 0.45) * 0.7 + mid * 0.3) * (1.0 - tr * 0.6));
		c *= 0.88 + 0.24 * big;
		// the gutter
		float g = smoothstep(3.62, 3.72, off) * step(off, 4.2);
		c = mix(c, vec3(0.1, 0.095, 0.085) * (0.8 + 0.4 * mid), g * 0.8);
	} else if (mode == 7) {
		if (flat_) {
			vec2 b;
			float d = courses(wp.zx + 0.37, vec2(1.15, 0.8), b);
			float j = smoothstep(0.003, 0.012 + e, d);
			c = base * (0.82 + 0.3 * rnd(b)) * (0.92 + 0.16 * mid);
			c = mix(c, c * vec3(0.95, 0.98, 1.04), rnd(b + 5.0));
			c *= mix(0.5, 1.0, max(j, far * 0.8));
			h = j * 0.006 + rnd(b + 2.0) * 0.002 + gn(p * 21.0) * 0.0016;
			c *= 1.0 - 0.25 * smoothstep(0.5, 0.85, gn(wp.xz * 0.8 + 11.0));
			ro = 0.72;
		} else {
			float d = (0.5 - abs(fract(p.x / 1.3) - 0.5)) * 1.3;
			c = base * 0.8 * mix(0.5, 1.0, smoothstep(0.003, 0.012 + e, d)) * (0.85 + 0.3 * mid);
		}
	} else if (mode == 8) {
		// bricks two by one, each pair turned across the last
		c = base * 0.9;
		if (far < 1.0) {
		vec2 q = wp.xz / 0.115;
		vec2 f = floor(q);
		float m = mod(f.x + f.y * 3.0, 4.0);
		m = mod(f.x - f.y, 4.0);
		vec2 l = fract(q);
		vec2 o = m < 0.5 ? vec2(0.0) : m < 1.5 ? vec2(1.0, 0.0) : m < 2.5 ? vec2(0.0) : vec2(0.0, 1.0);
		bool hz = m < 1.5;
		vec2 b = f - o;
		vec2 u = (l + o) / (hz ? vec2(2.0, 1.0) : vec2(1.0, 2.0));
		vec2 dd = (0.5 - abs(u - 0.5)) * (hz ? vec2(2.0, 1.0) : vec2(1.0, 2.0)) * 0.115;
		float j = smoothstep(0.002, 0.009, min(dd.x, dd.y));
		c = base * (0.7 + 0.55 * rnd(b));
		c = mix(mix(vec3(0.2, 0.17, 0.13), c, j), base * 0.9, far);
		h = j * 0.005 * (1.0 - far);
		}
		c *= 0.86 + 0.28 * mid;
	} else if (mode == 9 || mode == 10) {
		float wd = mode == 9 ? 0.13 : 0.3;
		vec2 q = mode == 9 ? wp.zx : wp.xz;
		if (!flat_) { q = p.yx; }
		float k = floor(q.x / wd);
		float ln = mode == 9 ? 4.2 : 5.5;
		float en = fract(q.y / ln + rnd(vec2(k, 3.0)));
		vec2 dd = vec2((0.5 - abs(fract(q.x / wd) - 0.5)) * wd, (0.5 - abs(en - 0.5)) * ln);
		float j = smoothstep(0.0025, mode == 9 ? 0.006 + e : 0.016 + e, min(dd.x, dd.y));
		float gr = gn(vec2(q.x * 60.0, q.y * 2.6) + k * 7.0);
		c = base * (0.8 + 0.3 * rnd(vec2(k, floor(q.y / ln + rnd(vec2(k, 3.0)))))) * (0.8 + 0.4 * gr);
		c *= mix(mode == 9 ? 0.3 : 0.22, 1.0, max(j, far * 0.75));
		h = j * (mode == 9 ? 0.003 : 0.012) + gr * 0.002;
		// the heads of the spikes
		if (mode == 10) {
			vec2 s = vec2(fract(q.x / wd) - 0.5, (fract(q.y / 1.6) - 0.5)) * vec2(wd, 1.6);
			float n = smoothstep(0.02, 0.014, length(vec2(abs(s.x) - 0.07, s.y)));
			c = mix(c, vec3(0.05, 0.04, 0.035), n);
			c *= 1.0 - 0.35 * smoothstep(0.45, 0.75, gn(wp.xz * 0.7));
		}
		ro = mode == 9 ? 0.62 : 0.8;
	} else if (mode == 11) {
		float gr = gn(vec2(p.x * 3.0, p.y * 34.0) + 2.0 * gn(p * 2.0));
		c *= 0.72 + 0.5 * gr;
		ro = 0.3 + 0.12 * gr;
		sp = 0.5;
	} else if (mode == 12) {
		vec2 q = (fract(wp.xz / 0.6) - 0.5) * 0.6;
		float r = length(q);
		float ed = 0.3 - max(abs(q.x), abs(q.y));
		h = 0.008 * smoothstep(0.0, 0.03, ed) + 0.01 * smoothstep(0.13, 0.1, r + 0.02 * cos(atan(q.y, q.x) * 8.0));
		c *= 0.82 + 12.0 * h;
		ro = 0.55;
	}
	else if (mode == 13) {
		// mown grass (the blades stand on it, near you), or the dark inside a hedge
		float g = gn(wp.xz * 38.0) * 0.5 + gn(wp.xz * 9.0) * 0.5;
		float stripe = step(0.5, fract(wp.x / 2.4)) * 0.14;
		c *= 0.62 + 0.75 * g + stripe;
		c = mix(c, c * vec3(1.35, 1.1, 0.8), smoothstep(0.45, 0.8, gn(wp.xz * 0.4)) * 0.5);
		ro = 0.95;
		sp = 0.1;
	}
	else if (mode == 14) {
		// marble in squares, light and dark, a small dark one at each corner, polished by a hundred years of nobody
		vec2 q = wp.xz / 1.2;
		vec2 f = fract(q) - 0.5;
		float dk_ = mod(floor(q.x) + floor(q.y), 2.0);
		float cor = step(1.0 - 0.17, abs(f.x) + abs(f.y));
		float v = abs(gn(wp.xz * 1.7 + dk_ * 9.0 + 0.8 * gn(wp.xz * 4.1)) - 0.5);
		c = mix(base, alt, dk_ * 0.72);
		c = mix(c, alt * 0.8, cor);
		c = mix(c, mix(base, vec3(0.42, 0.4, 0.36), 1.0 - dk_), (1.0 - smoothstep(0.0, 0.035, v)) * 0.45 * (1.0 - far));
		vec2 dd = 0.5 - abs(f);
		c *= mix(0.6, 1.0, max(smoothstep(0.002, 0.006 + e, min(dd.x, dd.y)), far));
		ro = 0.24;
		sp = 0.5;
	}
	if (h != 0.0 && gfx_detail > 0.5 && far < 1.0) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		NORMAL = normalize(mix(normalize(abs(det) * NORMAL - g * 0.8), NORMAL, far));
	}
	ALBEDO = c;
	ROUGHNESS = ro;
	SPECULAR = sp;
	METALLIC = me;
}
