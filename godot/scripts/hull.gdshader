shader_type spatial;
render_mode cull_disabled;
// the S.S. Constance's plating (build 107). UV: metres along her and up from the waterline; UV2.x: 0 her side, 1 the
// bulwark's inside, 2 rail and mouldings (teak), 3 her sheer strake
#include "res://scripts/noise.gdshaderinc"
varying flat int part;
void vertex() { part = int(UV2.x + 0.5); }
float line_(float d, float w, float e) { return 1.0 - smoothstep(w, w + e, abs(d)); }
void fragment() {
	vec2 p = UV;
	float e = max(fwidth(p.x), fwidth(p.y));
	float far = smoothstep(0.02, 0.09, e);
	vec3 c;
	float h = 0.0;
	float ro = 0.42;
	float sp = 0.45;
	float me = 0.0;
	if (part == 2) {
		c = vec3(0.24, 0.12, 0.055) * (0.75 + 0.5 * gn(vec2(p.x * 3.0, p.y * 40.0)));
		ro = 0.35;
	} else if (part == 1) {
		c = vec3(0.66, 0.64, 0.58) * (0.94 + 0.1 * gn(p * 3.0));
		float st = line_(fract(p.x / 1.5) * 1.5 - 0.75, 0.03, e);
		c *= 1.0 - 0.25 * st;
		h = st * 0.03;
		c = mix(c, vec3(0.4, 0.2, 0.09), 0.5 * smoothstep(0.62, 0.8, gn(vec2(p.x * 2.6, p.y * 0.5))));
	} else {
		float strake = 1.05;
		float r = floor(p.y / strake);
		float bx = fract(p.x / 5.2 + 0.5 * mod(r, 2.0)) * 5.2;
		float lap = fract(p.y / strake) * strake;
		// each plate a little dished between its frames, lapped over the one below it, riveted along its edges
		h = 0.012 * smoothstep(0.0, 0.02, lap) + 0.004 * gn(p * vec2(1.1, 1.7)) + 0.0025 * sin(p.x * TAU / 0.65);
		h += 0.006 * line_(bx - 0.03, 0.012, e);
		vec2 rv = vec2((fract(p.x / 0.1) - 0.5) * 0.1, min(abs(lap - 0.05), abs(lap - 0.1)));
		float rn = (1.0 - smoothstep(0.012, 0.018, length(rv))) * (1.0 - far);
		h += rn * 0.005;
		float seam = max(line_(lap, 0.008, e), line_(bx, 0.006, e)) * (1.0 - far * 0.5);
		if (part == 3) {
			c = vec3(0.7, 0.68, 0.61);
			ro = 0.36;
		} else {
			c = vec3(0.017, 0.018, 0.021);
			c = mix(c, vec3(0.3, 0.035, 0.022), 1.0 - smoothstep(0.42, 0.42 + e, p.y));
			c = mix(c, vec3(0.68, 0.66, 0.6), step(0.42, p.y) * step(p.y, 0.56));
		}
		c *= 1.0 - 0.45 * seam;
		// salt, and rust weeping from the scuppers
		float w = smoothstep(0.5, 0.82, gn(vec2(p.x * 1.7, p.y * 0.16) + 3.0));
		c = mix(c, vec3(0.1, 0.1, 0.095), w * 0.28);
		float sc = fract(p.x / 6.5 + 0.2);
		float ru = smoothstep(0.03, 0.0, abs(sc - 0.5) - 0.012 * gn(vec2(p.x * 9.0, p.y * 1.5))) * smoothstep(0.2, 2.6, p.y) * smoothstep(3.7, 3.0, p.y);
		c = mix(c, vec3(0.2, 0.075, 0.028), ru * 0.6 * gn(vec2(p.x * 24.0, p.y * 0.7)));
		// weed and slime where the water comes and goes
		c = mix(c, vec3(0.03, 0.05, 0.022), (1.0 - smoothstep(0.05, 0.3, p.y + 0.12 * gn(vec2(p.x * 4.0, 0.0)))) * 0.75);
		ro = mix(ro, 0.8, max(w * 0.6, ru));
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(mix(normalize(abs(det) * NORMAL - g), NORMAL, far));
	ALBEDO = c;
	ROUGHNESS = ro;
	SPECULAR = sp;
	METALLIC = me;
}
