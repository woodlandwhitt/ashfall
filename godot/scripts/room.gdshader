shader_type spatial;
render_mode cull_disabled;
// Build 105: what the town's rooms are made of (main.gd _dress_cell). kind 0 the papered walls, 1 boards, 2 tiles, 3 paint
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/surf.gdshaderinc"
uniform int kind = 0;
uniform float floor_y = -60.0;
// (build 106) the sun through the panes (window_light.gd): their middles, the way in, the way the sun goes, its colour
uniform int sun_n = 0;
uniform vec3 sun_c[4];
uniform vec3 sun_in = vec3(1.0, 0.0, 0.0);
uniform vec3 sun_d = vec3(0.0, -1.0, 0.0);
uniform vec3 sun_col = vec3(0.0);
// (build 109) how each building's room is finished (CellFit.STYLE), by its place in the row of them: 0 papered, 1 bunker,
// 2 workshop, 3 clinic, 4 saloon, 5 hall, 6 the mall, 7 radio
uniform int style_of[32];
uniform vec2 half_of[32];     // and how big it is
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float h1(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
void fragment() {
	// each building its own paper and its own boards
	vec2 room = floor((wp.xz - vec2(2000.0, -500.0)) / 115.0);
	float r = h1(room);
	int ri = clamp(int(room.x) + int(room.y) * 8, 0, 31);
	int st = style_of[ri];
	// the boards round the foot of a wall are the wall's; a mat on a garage floor is the floor
	vec2 in_ = abs(wp.xz - vec2(2070.0, -430.0) - room * 115.0);
	bool wall_ = kind == 0 || (kind == 1 && max(in_.x - half_of[ri].x, in_.y - half_of[ri].y) > -0.32);
	vec3 q = vec3(wp.x - floor(wp.x / 64.0) * 64.0, wp.y - floor_y, wp.z - floor(wp.z / 64.0) * 64.0);
	bool flat_ = abs(wn.y) > 0.6;
	vec2 uv;
	vec3 ax;
	vec3 bx;
	surf_axes(q, wn, uv, ax, bx);
	vec3 nw;
	float ro;
	vec3 c;
	float g = gfbm(uv * 0.7 + room * 7.0, 2);
	float hy = q.y;
	bool ceil_ = flat_ && hy > 3.72;
	bool floor_ = flat_ && hy < 0.25;
	bool done = false;
	bool mat_ = kind == 0 && flat_ && hy < 0.12;
	if ((st > 0 && kind != 3) || mat_) {
		if (!flat_ && wall_ && (kind == 0 || hy < 1.6)) {
			if (st == 1) {
				// poured, painted to the shoulder, long ago
				c = surf(5, uv / 2.8, wn, ax, bx, 0.9, nw, ro) * 0.85;
				vec2 j = abs(fract(uv / vec2(2.4, 1.95)) - 0.5) * vec2(2.4, 1.95);
				c *= 1.0 - 0.5 * smoothstep(0.012, 0.0, min(1.2 - j.x, 0.975 - j.y));
				float pt = smoothstep(0.62, 0.55, g + 0.05 * dot(c, vec3(1.0))) * step(hy, 1.45);
				vec3 gp = vec3(0.13, 0.19, 0.155) * (0.8 + 0.5 * dot(c, vec3(1.2)));
				c = mix(c, gp, pt * 0.9);
				c = mix(c, vec3(0.32, 0.22, 0.05), smoothstep(0.04, 0.03, abs(hy - 1.5)) * pt * 0.0 + smoothstep(0.045, 0.035, abs(hy - 1.5)) * step(g, 0.62) * 0.85);
				ro = mix(ro, 0.55, pt);
				done = true;
			} else if (st == 2) {
				// sheet on a frame, block to the waist
				if (hy < 1.15) {
					c = surf(5, uv / 2.2, wn, ax, bx, 0.9, nw, ro) * 0.8;
					vec2 b = vec2(uv.x / 0.4 + 0.5 * mod(floor(uv.y / 0.2), 2.0), uv.y / 0.2);
					vec2 jj = abs(fract(b) - 0.5);
					c *= 0.88 + 0.2 * h1(floor(b)) - 0.35 * smoothstep(0.455, 0.49, max(jj.x * 1.03, jj.y));
				} else {
					c = surf(2, uv / 2.2, wn, ax, bx, 0.8, nw, ro);
					float l = dot(c, vec3(0.3, 0.55, 0.15));
					float sh = h1(vec2(floor(uv.x / 0.92), 4.0) + room);
					c = mix(c, vec3(l) * vec3(1.02, 1.0, 0.95), 0.6) * (0.72 + 0.4 * sh);
					c *= 1.0 - 0.5 * smoothstep(0.02, 0.0, fract(uv.x / 0.92) * 0.92);
				}
				c *= 1.0 - 0.4 * smoothstep(0.05, 0.0, abs(hy - 1.15));
				done = true;
			} else if (st == 3) {
				// tiled to the shoulder, painted over
				if (hy < 1.62) {
					vec2 tl = uv / 0.15;
					vec2 e = abs(fract(tl) - 0.5);
					float gt = smoothstep(0.455, 0.485, max(e.x, e.y));
					float hh = h1(floor(tl) + room);
					c = (hy > 1.46 ? vec3(0.06, 0.16, 0.13) : vec3(0.48, 0.49, 0.45)) * (0.86 + 0.2 * hh);
					c = mix(c, vec3(0.16, 0.14, 0.11), gt);
					// some gone
					float lost = step(0.965, hh);
					c = mix(c, vec3(0.2, 0.18, 0.15) * (0.7 + g * 0.6), lost);
					nw = wn;
					ro = mix(0.25, 0.9, max(gt, lost));
				} else {
					c = surf(16, uv / 3.2, wn, ax, bx, 0.7, nw, ro);
					c = surf_tint(c, 16, vec3(0.34, 0.4, 0.35), 0.75);
				}
				done = true;
			} else if (st == 5 || st == 4) {
				// panelled to the waist (the boards of kind 1 are lower), a rail, paper over it
				if (hy < 1.22) {
					c = surf(1, uv / 1.7, wn, ax, bx, 0.6, nw, ro);
					c = surf_tint(c, 1, st == 4 ? vec3(0.13, 0.062, 0.036) : vec3(0.16, 0.085, 0.045), 0.8);
					vec2 pn = vec2(abs(fract(uv.x / 0.72) - 0.5) * 0.72, abs(hy - 0.62));
					float dd = max(pn.x - 0.27, pn.y - 0.4);
					c *= 1.0 + 0.7 * smoothstep(0.018, 0.0, abs(dd)) * (hy > 0.62 ? -0.6 : 0.9);
					c *= dd > 0.0 ? 1.12 : 1.0;
					c *= 1.0 + 0.5 * smoothstep(1.15, 1.17, hy);
					ro = 0.5;
				} else if (st == 5) {
					c = surf(16, uv / 3.0, wn, ax, bx, 0.6, nw, ro);
					c = surf_tint(c, 16, r > 0.5 ? vec3(0.21, 0.27, 0.235) : vec3(0.34, 0.27, 0.17), 0.8);
					c = mix(c, c * vec3(0.55, 0.47, 0.38), smoothstep(0.5, 0.75, g) * 0.6);
				} else {
					// a damask, red or bottle green
					c = surf(17, uv / 1.25, wn, ax, bx, 0.35, nw, ro);
					vec3 dm = r > 0.5 ? vec3(0.2, 0.045, 0.04) : vec3(0.05, 0.12, 0.085);
					c = surf_tint(c, 17, dm, 0.85);
					vec2 m = uv / vec2(0.44, 0.62);
					m.x += 0.5 * mod(floor(m.y), 2.0);
					vec2 f = fract(m) - 0.5;
					float an = atan(f.x, f.y);
					float mo = smoothstep(0.03, 0.0, length(f * vec2(1.25, 1.0)) - 0.23 - 0.09 * cos(an * 5.0) - 0.05 * cos(an * 2.0));
					mo -= smoothstep(0.03, 0.0, length(f) - 0.09);
					c = mix(c, c * 1.8 + vec3(0.015, 0.01, 0.0), clamp(mo, 0.0, 1.0) * 0.6);
					c *= 1.0 - 0.5 * smoothstep(2.4, 3.9, hy + g * 0.6);
				}
				c *= 1.0 - 0.5 * smoothstep(0.03, 0.0, abs(hy - 1.22));
				done = true;
			} else if (st == 6) {
				c = surf(16, uv / 3.4, wn, ax, bx, 0.7, nw, ro);
				c = surf_tint(c, 16, vec3(0.46, 0.4, 0.32), 0.7);
				// the two stripes that ran right round the place
				c = mix(c, vec3(0.33, 0.13, 0.05), step(abs(hy - 1.3), 0.11) * 0.8);
				c = mix(c, vec3(0.08, 0.2, 0.2), step(abs(hy - 1.06), 0.07) * 0.8);
				c *= mix(1.0, 0.55, smoothstep(0.55, 0.8, g));
				done = true;
			} else if (st == 7) {
				// pegboard over the studs
				c = surf(16, uv / 3.0, wn, ax, bx, 0.4, nw, ro);
				c = surf_tint(c, 16, vec3(0.27, 0.19, 0.11), 0.85);
				vec2 h2 = abs(fract(uv / 0.05) - 0.5) * 0.05;
				float fr = smoothstep(0.004, 0.012, length(fwidth(uv)));
				c *= 1.0 - 0.8 * smoothstep(0.0065, 0.005, length(vec2(0.025) - h2)) * (1.0 - fr) - 0.06 * fr;
				vec2 sb = abs(fract(uv / vec2(1.22, 2.44)) - 0.5) * vec2(1.22, 2.44);
				c *= 1.0 - 0.5 * smoothstep(0.01, 0.0, min(0.61 - sb.x, 1.22 - sb.y));
				done = true;
			}
		} else if (mat_ && st != 1 && st != 2 && st != 3 && st != 6) {
			// woven: a lattice of diamonds in three wools, trodden down the middle
			c = surf(17, uv / 0.9, wn, ax, bx, 0.5, nw, ro);
			vec3 w1 = r > 0.66 ? vec3(0.17, 0.035, 0.03) : (r > 0.33 ? vec3(0.04, 0.075, 0.12) : vec3(0.13, 0.05, 0.02));
			vec2 dq = wp.xz / vec2(0.46, 0.62);
			vec2 df = abs(fract(dq) - 0.5);
			float dm = df.x + df.y;
			vec3 wl = mix(w1, vec3(0.34, 0.26, 0.15), step(abs(dm - 0.42), 0.045));
			wl = mix(wl, vec3(0.05, 0.03, 0.025), step(abs(dm - 0.27), 0.035));
			wl = mix(wl, vec3(0.3, 0.2, 0.08), step(dm, 0.1));
			c = surf_tint(c, 17, wl, 0.92) * (0.75 + 0.5 * g);
			ro = 0.95;
			done = true;
		} else if (ceil_ && st != 4) {
			if (st == 1) {
				c = surf(5, uv / 2.8, wn, ax, bx, 0.9, nw, ro) * 0.6;
			} else if (st == 2) {
				c = surf(2, uv / 2.2, wn, ax, bx, 0.8, nw, ro);
				c = mix(c, vec3(dot(c, vec3(0.33))), 0.6) * 0.55;
			} else if (st == 5 || st == 7) {
				// pressed tin
				vec2 e = abs(fract(uv / 0.6) - 0.5);
				float d1 = max(e.x, e.y);
				float ro2 = length(fract(uv / 0.6) - 0.5);
				c = vec3(0.35, 0.32, 0.26) * (0.8 + 0.4 * g);
				c *= 1.0 - 0.4 * smoothstep(0.012, 0.0, abs(d1 - 0.46)) - 0.3 * smoothstep(0.015, 0.0, abs(d1 - 0.38)) + 0.25 * smoothstep(0.02, 0.0, abs(ro2 - 0.2)) - 0.2 * smoothstep(0.02, 0.0, abs(ro2 - 0.12));
				nw = wn;
				ro = 0.7;
			} else {
				// tiles laid in a grid, some fallen and the dark over them
				vec2 tl = uv / 0.6;
				vec2 e = abs(fract(tl) - 0.5);
				float hh = h1(floor(tl) + room * 3.0);
				c = vec3(0.4, 0.38, 0.33) * (0.75 + 0.3 * vnz(uv * 46.0)) * (0.85 + 0.2 * hh);
				c = mix(c, c * vec3(0.55, 0.4, 0.25), smoothstep(0.55, 0.75, gfbm(uv * 0.9, 2)));
				c = mix(c, vec3(0.012), step(0.93, hh));
				c = mix(c, vec3(0.3, 0.3, 0.28), step(0.476, max(e.x, e.y)));
				nw = wn;
				ro = 0.9;
			}
			done = true;
		} else if (floor_ && (kind != 0 || mat_)) {
			if (st == 1 || st == 2) {
				c = surf(6, uv / 3.0, wn, ax, bx, 0.9, nw, ro) * 0.7;
				vec2 b = abs(fract(uv / 3.4) - 0.5) * 3.4;
				c *= 1.0 - 0.5 * smoothstep(1.685, 1.697, max(b.x, b.y));
				// oil
				float oi = smoothstep(0.6, 0.72, gfbm(uv * 0.55 + room * 5.0, 3)) * (st == 2 ? 1.0 : 0.35);
				c = mix(c, vec3(0.02, 0.017, 0.014), oi * 0.8);
				ro = mix(ro, 0.35, oi);
				done = true;
			} else if (st == 3 || st == 6) {
				float sz = st == 3 ? 0.3 : 0.9;
				vec2 tl = uv / sz;
				vec2 e = abs(fract(tl) - 0.5) * sz;
				float ck = mod(floor(tl.x) + floor(tl.y), 2.0);
				vec3 s2 = surf(13, uv / 1.9, wn, ax, bx, 0.3, nw, ro);
				c = st == 3 ? mix(vec3(0.36, 0.36, 0.32), vec3(0.055, 0.075, 0.07), ck) : mix(vec3(0.33, 0.28, 0.22), vec3(0.25, 0.2, 0.15), ck);
				if (st == 6) { c *= 0.8 + 0.5 * step(0.62, vnz(uv * 55.0)) - 0.25 * step(0.7, vnz(uv * 38.0 + 9.0)); }
				c *= 0.75 + 0.35 * h1(floor(tl) + room);
				c = mix(c, vec3(0.08, 0.07, 0.055), smoothstep(sz * 0.5 - 0.006, sz * 0.5 - 0.002, max(e.x, e.y)));
				c = mix(c, vec3(0.13, 0.105, 0.075), smoothstep(0.42, 0.75, g) * 0.6);
				nw = wn;
				ro = mix(0.35, 0.85, smoothstep(0.4, 0.7, g));
				done = true;
			}
		}
	}
	if (done) {
		c *= 0.8 + g * 0.4;
	} else if (kind == 0 && !flat_) {
		vec3 pal[6] = vec3[6](vec3(0.19, 0.235, 0.165), vec3(0.27, 0.155, 0.14), vec3(0.3, 0.235, 0.125), vec3(0.135, 0.18, 0.225), vec3(0.29, 0.25, 0.18), vec3(0.19, 0.145, 0.185));
		vec3 pn;
		float pr;
		vec3 pl = surf(7, uv / 2.6, wn, ax, bx, 0.9, pn, pr);
		c = surf(17, uv / 1.25, wn, ax, bx, 0.35, nw, ro);
		c = surf_tint(c, 17, pal[int(r * 5.99)], 0.8);
		// come away from the wall in patches, a pale torn edge round each
		float t = g + 0.1 * (dot(pl, vec3(0.333)) / 0.3 - 1.0) + 0.1 * smoothstep(1.9, 3.4, q.y);
		float off = smoothstep(0.665, 0.675, t);
		float edge = smoothstep(0.645, 0.665, t) * (1.0 - off);
		c = mix(c, vec3(0.42, 0.37, 0.29), edge * 0.7);
		c = mix(c, pl * 0.72, off);
		nw = normalize(mix(nw, pn, off));
		ro = mix(ro, pr, off);
		// damp from the floor up and smoke from the ceiling down
		float st = smoothstep(1.0, 0.0, q.y - g * 0.7) * 0.5 + smoothstep(2.5, 3.9, q.y + g * 0.4) * 0.45;
		c *= mix(vec3(1.0), vec3(0.45, 0.36, 0.26), st);
		c *= 0.78 + g * 0.44;
	} else if (kind == 1) {
		if (flat_) {
			c = surf(wn.y > 0.0 ? 11 : 0, uv / 2.0, wn, ax, bx, 0.85, nw, ro);
			c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.9) * (wn.y > 0.0 ? 0.68 : 0.8);
			// walked grey down the middle, dust in the rest
			c = mix(c, vec3(0.12, 0.1, 0.08), smoothstep(0.45, 0.75, g) * 0.35);
		} else {
			c = surf(1, uv / 1.7, wn, ax, bx, 0.85, nw, ro);
			c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.8);
		}
		c *= 0.8 + g * 0.4;
	} else if (kind == 2) {
		c = surf(flat_ ? 19 : 13, uv / (flat_ ? 2.2 : 1.6), wn, ax, bx, 0.8, nw, ro) * (0.75 + g * 0.5);
		c = mix(c, vec3(0.13, 0.105, 0.08), smoothstep(0.55, 0.85, g) * 0.5);
	} else if (kind == 0) {
		// the rugs and table tops that shared the plaster
		c = surf(3, uv / 0.7, wn, ax, bx, 0.8, nw, ro);
		c = surf_tint(c, 3, vec3(0.24, 0.2, 0.15), 0.6) * (0.75 + g * 0.5);
	} else {
		c = surf(9, uv / 1.4, wn, ax, bx, 0.7, nw, ro);
		c = surf_tint(c, 9, COLOR.rgb * 0.42 + 0.03, 0.8);
		c = mix(c, vec3(0.15, 0.065, 0.028), smoothstep(0.6, 0.8, g) * 0.6);
	}
	ALBEDO = c;
	if (sun_n > 0) {
		float lit = 0.0;
		vec3 along = vec3(-sun_in.z, 0.0, sun_in.x);
		for (int i = 0; i < sun_n; i++) {
			// back up the way the sun came, to the wall the pane's in: is it the pane it meets there?
			vec3 o = wp - sun_c[i];
			float s = dot(o, sun_in) / max(dot(sun_d, sun_in), 0.05);
			vec3 at = o - sun_d * s;
			vec2 e = vec2(abs(dot(at, along)), abs(at.y));
			float so = 0.012 + max(s, 0.0) * 0.012;      // (the sun's as wide as it is: softer the further it's come)
			float k = (1.0 - smoothstep(0.6 - so, 0.6 + so, e.x)) * (1.0 - smoothstep(0.5 - so, 0.5 + so, e.y));
			k *= smoothstep(0.03 - so * 0.5, 0.03 + so, e.x) * step(0.02, s);
			// old glass, never quite even
			lit += k * (0.72 + 0.5 * texture(gfx_noise, at.zy * 0.11 + at.xy * 0.07 + float(i) * 0.3).r);
		}
		EMISSION = c * sun_col * lit * max(dot(nw, -sun_d), 0.0);
	}
	AO = room_ao(wp, wn);
	AO_LIGHT_AFFECT = 0.45;
	vec3 vn_ = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = FRONT_FACING ? vn_ : -vn_;
	ROUGHNESS = clamp(ro, 0.35, 1.0);
	SPECULAR = 0.35;
}
