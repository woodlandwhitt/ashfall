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
	if (kind == 0 && !flat_) {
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
