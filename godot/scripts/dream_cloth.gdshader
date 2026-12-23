shader_type spatial;
render_mode cull_disabled;
// 1923's tailoring (dream_dress.gd, build 107). UV: where on the body, across and up (metres, arms out); UV2: front to
// back, and which piece it is. The cut is in the mesh; the lapels' edges, the tie, buttons, pockets, seams, the weave and
// the folds are here.
#include "res://scripts/noise.gdshaderinc"
uniform vec3 coat : source_color = vec3(0.2);
uniform vec3 legs : source_color = vec3(0.15);
uniform vec3 shirt : source_color = vec3(0.85, 0.83, 0.77);
uniform vec3 tie : source_color = vec3(0.3, 0.05, 0.05);
uniform vec3 shoe : source_color = vec3(0.09, 0.055, 0.035);
uniform int weave = 0;       // 0 plain, 1 pinstripe, 2 tweed, 3 check; on a frock: 1 stripes, 2 sprigs, 3 dots
uniform float brass = 0.0;   // a uniform's buttons
varying flat int part;
void vertex() { part = int(UV2.y + 0.5); }
float dot_(vec2 p, vec2 c, float r) { return 1.0 - smoothstep(r * 0.82, r, length(p - c)); }
float line_(float d, float w) { return 1.0 - smoothstep(w * 0.5, w, abs(d)); }
void fragment() {
	vec2 p = UV;
	float z = UV2.x;
	bool front = z > -0.02;
	vec3 c = coat;
	float h = 0.0;          // the cloth's own height, for its folds
	float ro = 0.92;
	float me = 0.0;
	float seam = 0.0;
	float x = abs(p.x);
	bool wool = true;
	// along the cloth: down a leg and a trunk, along a sleeve
	bool sl = part == 10 || (x > 0.24 && (part == 3 || part == 5 || part == 11));
	// (round the body by the angle, so a check or a sprig is as wide at the side as in front)
	vec2 q = sl ? vec2(atan(p.y - 1.43, z + 0.055) * 0.07, x) : part == 1 || part == 8 ? vec2(atan(x - 0.1, z + 0.01) * 0.09 * sign(p.x), p.y) : vec2(atan(p.x * 0.75, z + 0.025) * 0.155, p.y);
	if (part == 1) { c = legs; }
	if (part == 0 || part == 10 || part == 4 || part == 1) {
		float n = gn(q * vec2(900.0, 900.0));
		if (weave == 1) { c = mix(c, c * 1.9 + 0.05, line_(fract(q.x * 42.0) - 0.5, 0.07) * 0.6); }
		else if (weave == 2) {
			float zg = abs(fract(q.y * 90.0 + abs(fract(q.x * 30.0) - 0.5) * 3.0) - 0.5) * 2.0;
			c *= 0.72 + 0.5 * zg + 0.3 * (n - 0.5);
		} else if (weave == 3) {
			c *= 1.0 - 0.3 * (line_(fract(q.x * 18.0) - 0.5, 0.12) + line_(fract(q.y * 18.0) - 0.5, 0.12));
		}
		c *= 0.86 + 0.28 * n;
	}
	if (part == 0) {
		if (front) {
			// the shirt in the V of it, its tie, down to the button
			float v = 0.066 * pow(clamp((p.y - 1.15) / 0.36, 0.0, 1.0), 0.85);
			if (x < v && p.y > 1.15) {
				c = shirt;
				wool = false;
				float t = x - (0.012 + 0.014 * clamp((1.5 - p.y) / 0.3, 0.0, 1.0) + 0.006 * smoothstep(1.5, 1.525, p.y));
				if (t < 0.0) {
					c = tie * (0.8 + 0.35 * step(0.5, fract((p.x + p.y) * 55.0)));
					h += 0.6;
					ro = 0.5;
				}
				c *= 0.75 + 0.25 * smoothstep(0.0, 0.012, v - x);
			}
			seam += line_(p.x - 0.012, 0.0016) * step(p.y, 1.16);
			for (int i = 0; i < 3; i++) {
				float b = dot_(p, vec2(0.024, 1.14 - float(i) * 0.085), 0.009);
				c = mix(c, coat * 0.35 + 0.02, b);
				ro = mix(ro, 0.35, b);
				h += b * 1.5;
			}
			// pockets with their flaps, and a corner of handkerchief
			vec2 k = vec2(x - 0.115, p.y - 0.985);
			seam += (line_(k.y, 0.0018) + line_(k.y + 0.045, 0.0018)) * step(abs(k.x), 0.068) + line_(abs(k.x) - 0.068, 0.0018) * step(-0.045, k.y) * step(k.y, 0.0);
			h += step(abs(k.x), 0.068) * step(-0.045, k.y) * step(k.y, 0.0) * 0.8;
			vec2 bp = vec2(p.x - 0.1, p.y - 1.335);
			seam += line_(bp.y + bp.x * 0.12, 0.0018) * step(abs(bp.x), 0.042);
			float hk = step(abs(bp.x), 0.03) * step(0.0, bp.y + bp.x * 0.12) * step(bp.y, 0.022 - abs(bp.x + 0.008) * 0.6);
			c = mix(c, shirt, hk);
		} else {
			seam += line_(p.x, 0.0018) + line_(p.x, 0.004) * step(p.y, 0.98);
		}
	} else if (part == 9) {
		// a waistcoat: the shirt above it, a row of buttons, the watch chain across, points below
		c = coat * (0.86 + 0.28 * gn(q * 900.0));
		if (front) {
			float v = 0.075 * clamp((p.y - 1.2) / 0.3, 0.0, 1.0);
			if ((x < v && p.y > 1.2) || p.y > 1.505 - x * 0.1) {
				c = shirt;
				wool = false;
				if (x < 0.013 + 0.014 * clamp((1.5 - p.y) / 0.3, 0.0, 1.0)) { c = tie * (0.8 + 0.35 * step(0.5, fract((p.x + p.y) * 55.0))); ro = 0.5; h += 0.6; }
			}
			seam += line_(x - v, 0.002) * step(1.2, p.y) + line_(p.x, 0.0014) * step(p.y, 1.2);
			for (int i = 0; i < 5; i++) {
				float b = dot_(p, vec2(0.011, 1.19 - float(i) * 0.042), 0.0062);
				c = mix(c, coat * 0.3 + 0.03, b);
				h += b;
			}
			float ch = line_(p.y - (1.115 - 0.034 * (1.0 - pow((x - 0.05) / 0.05, 2.0))), 0.003) * step(x, 0.1);
			c = mix(c, vec3(0.6, 0.42, 0.14) * (0.6 + 0.6 * step(0.5, fract(p.x * 260.0))), ch);
			me = ch * 0.7;
			ro = mix(ro, 0.35, ch);
			seam += (line_(p.y - 1.09, 0.002)) * step(abs(x - 0.1), 0.035);
		} else { c = coat * 0.8; ro = 0.55; }
	} else if (part == 11) {
		c = coat * (0.88 + 0.24 * gn(q * 900.0));
		if (front && x < 0.24) {
			seam += line_(p.x - 0.03, 0.002);
			for (int i = 0; i < 6; i++) {
				float b = dot_(p, vec2(0.042, 1.49 - float(i) * 0.09), 0.0105);
				c = mix(c, vec3(0.6, 0.42, 0.14), b);
				me = max(me, b * 0.85);
				ro = mix(ro, 0.28, b);
				h += b * 2.0;
			}
			seam += line_(p.y - 1.335 + abs(x - 0.105) * 0.25, 0.0022) * step(abs(x - 0.105), 0.045);
			float st = step(0.9, brass) * dot_(p, vec2(0.105, 1.39), 0.02 + 0.007 * cos(atan(p.y - 1.39, p.x - 0.105) * 5.0));
			c = mix(c, vec3(0.62, 0.6, 0.55), st * brass);
			me = max(me, st * 0.85 * brass);
			ro = mix(ro, 0.3, st * brass);
		}
		// a belt
		float be = step(abs(p.y - 1.1), 0.022) * step(x, 0.24) * brass;
		c = mix(c, vec3(0.018), be);
		ro = mix(ro, 0.35, be);
		float bu = step(abs(p.y - 1.1), 0.02) * step(x, 0.024) * step(0.0, z) * brass;
		c = mix(c, vec3(0.6, 0.42, 0.14), bu);
		me = max(me, bu * 0.85);
		h += be * 1.2;
	} else if (part == 3 || part == 13) {
		c = shirt * (0.93 + 0.1 * gn(q * 700.0));
		wool = false;
		ro = 0.85;
		if (weave == 1 && part == 3) { c = mix(c, c * vec3(0.55, 0.62, 0.8), line_(fract(q.x * 60.0) - 0.5, 0.22)); }
		if (front && x < 0.2 && part == 3) {
			seam += line_(x - 0.014, 0.0014);
			for (int i = 0; i < 7; i++) { float b = dot_(p, vec2(0.0, 1.5 - float(i) * 0.075), 0.0052); c = mix(c, vec3(0.55, 0.52, 0.45), b); }
		}
		if (part == 13 && front && x < 0.014) { c = tie; ro = 0.5; }
	} else if (part == 4) {
		h += 1.0;
	} else if (part == 12) {
		c = tie * 0.7;
		h += 1.0;
	} else if (part == 1) {
		seam += line_(p.x, 0.002) * step(0.88, p.y) * (front ? 1.0 : 0.6);
	} else if (part == 2) {
		c = shoe;
		wool = false;
		ro = 0.3 + 0.25 * gn(p * 300.0);
		float sole = step(p.y, 0.012);
		c = mix(c, vec3(0.02), sole);
		// a man's laces and toecap; a woman's strap, and stocking above it
		if (brass < 0.0) {
			float top = smoothstep(0.024, 0.03, p.y) * step(-0.03, z) * step(z, 0.075) * (1.0 - step(abs(z - 0.0), 0.012));
			c = mix(c, legs, top);
		} else {
			seam += line_(z - 0.105, 0.003);
			float la = step(abs(x - 0.11), 0.012) * step(0.0, z) * step(z, 0.075) * step(0.05, p.y) * step(0.5, fract(z * 75.0));
			c = mix(c, c * 0.4, la);
		}
	} else if (part == 5 || part == 6 || part == 7) {
		wool = false;
		c = coat;
		vec2 u = part == 6 ? vec2(atan(p.x, z + 0.026) * 0.24, p.y) : q;
		if (part == 7) { c = legs; ro = 0.45; }
		else if (weave == 1) { c = mix(c, tie, line_(fract(u.x * 26.0) - 0.5, 0.2)); }
		else if (weave == 2) {
			vec2 g = u * 20.0;
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5 - 0.22 * vec2(sin(id.x * 7.0 + id.y * 3.0), cos(id.y * 5.0 + id.x));
			float a = atan(f.y, f.x);
			float fl = 1.0 - smoothstep(0.1, 0.13, length(f) - 0.05 * cos(a * 5.0));
			c = mix(c, tie, fl);
			c = mix(c, vec3(0.75, 0.6, 0.2), 1.0 - smoothstep(0.03, 0.045, length(f)));
			vec2 lf = f - vec2(0.17, -0.1);
			c = mix(c, vec3(0.1, 0.19, 0.08), (1.0 - smoothstep(0.05, 0.07, length(lf * vec2(1.0, 2.2)))) * 0.8);
		} else if (weave == 3) {
			vec2 g = u * 24.0;
			g.x += 0.5 * mod(floor(g.y), 2.0);
			c = mix(c, tie, 1.0 - smoothstep(0.17, 0.21, length(fract(g) - 0.5)));
		}
		c *= 0.9 + 0.16 * gn(u * 800.0);
		if (part == 5 && x < 0.2) {
			// a round white collar, a line of small buttons
			float d = length(vec2(p.x, (p.y - 1.5) * 1.1));
			float co = smoothstep(0.118, 0.114, d) * (front ? 1.0 : 0.0) * step(0.003, abs(p.x) + (1.42 - p.y));
			c = mix(c, shirt, co);
			seam += line_(d - 0.117, 0.002) * (front ? 1.0 : 0.0);
			if (front) {
				for (int i = 0; i < 5; i++) { float b = dot_(p, vec2(0.0, 1.35 - float(i) * 0.07), 0.0058); c = mix(c, shirt * 0.9, b); h += b; }
				h += 0.35 * abs(fract(p.x * 34.0) - 0.5) * step(x, 0.07) * step(p.y, 1.38);
			}
		}
		if (part == 5 && x > 0.24 && brass > -1.5) { c = mix(c, shirt, smoothstep(0.004, 0.0, 0.372 - x) * step(x, 0.42)); }
		if (part == 6) {
			c *= 0.8 + 0.4 * smoothstep(-0.2, 0.9, p.y);
			seam += line_(p.y - 0.395, 0.0025) * 0.5;
		}
	} else if (part == 8) {
		wool = false;
		c = mix(vec3(0.55, 0.4, 0.31), vec3(0.72, 0.68, 0.62), step(0.6, fract(tie.r * 7.3 + legs.g * 3.1)));
		ro = 0.5;
		seam += line_(p.x > 0.0 ? p.x - 0.11 : p.x + 0.11, 0.0022) * step(z, -0.06);
	}
	// folds: across the elbows and knees, down the rest
	float f1 = gn(vec2(q.x * 60.0, q.y * 24.0)) - 0.5;
	float f2 = gn(vec2(q.x * 26.0 + q.y * 40.0, q.y * 60.0 - q.x * 20.0) + 9.0) - 0.5;
	float bend = max(smoothstep(0.13, 0.02, abs(x - 0.4)) * step(0.2, x), smoothstep(0.14, 0.02, abs(p.y - 0.52)) * step(p.y, 0.8));
	h += (f1 * 3.2 + f2 * (1.4 + 8.0 * bend)) * (part == 2 || part == 4 || part == 13 ? 0.15 : 1.0);
	c *= 1.0 - 0.6 * clamp(seam, 0.0, 1.0);
	c *= 0.86 + 0.28 * smoothstep(-0.3, 0.3, f1 + f2 * (0.4 + bend));
	// the light on them
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	float hh = h * 0.0011 - clamp(seam, 0.0, 1.0) * 0.0012;
	vec3 g_ = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	float fade = 1.0 - smoothstep(2.5, 9.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - g_ * fade);
	ALBEDO = c;
	ROUGHNESS = ro;
	METALLIC = me;
	SPECULAR = wool ? 0.2 : 0.35;
	if (wool) { RIM = 0.12; RIM_TINT = 0.6; }
}
