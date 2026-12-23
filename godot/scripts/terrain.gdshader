// The ground. (build 105) Real ground now: stony earth, cracked mud, sand, gravel, trodden dirt, dry turf, pine litter,
// road, rock and bedded sandstone, each photographed and measured (scripts/ground.gdshaderinc), laid by the same rules
// as before: dirt where the mask's green says so, roads where its red does, a sick tinge near the glowing pools (its
// blue), rock where it's steep, turf where the land's tint turns green, litter where the forest stands. Which of the
// open ground's own kinds lies where is one slow noise. A flat pixel reads about ten pictures where it read twenty.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D t_mask : filter_linear, repeat_disable;
uniform sampler2D t_tint : source_color, filter_linear, repeat_disable;
uniform sampler2D t_flora : filter_linear, repeat_disable;
uniform bool has_flora = false;
uniform vec4 region;

varying vec3 wp;
varying vec3 wn;

#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/ground.gdshaderinc"

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	vec2 mu = (p - region.xy) / region.zw;
	vec4 mk = texture(t_mask, mu);
	vec3 tint = texture(t_tint, mu).rgb * 1.275;
	if (dot(tint, vec3(1.0)) < 0.05) tint = vec3(1.0);
	vec3 n0 = normalize(wn);
	vec3 X = vec3(1.0, 0.0, 0.0);
	vec3 Z = vec3(0.0, 0.0, -1.0);
	vec3 dpx = dFdx(wp);
	vec3 dpy = dFdy(wp);
	float px = max(length(dpx), length(dpy));
	// slow noises: where each kind of ground lies, and how light it is
	float big = gfbm(p * 0.05 + 3.0, 2);
	float mid = gn(p * 0.11);
	const float S1 = 1.0 / 2.7;
	vec2 dx = dpx.xz * S1;
	vec2 dy = dpy.xz * S1;
	vec2 uv = p * S1;
	// the same ground read again, turned and four times the size: far off, that's what shows, not a pattern in rows
	mat2 R = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	vec3 far_ = texture(scan_ga, vec3(R * p / 17.0, 0.0)).rgb / GROUND_MEAN[0];

	float meadow = smoothstep(0.012, 0.05, tint.g - 0.5 * (tint.r + tint.b)) * (0.75 + 0.25 * smoothstep(0.2, 0.6, mid));
	float steep = 1.0 - n0.y;
	float dirt = smoothstep(0.25, 0.7, mk.g + (far_.g - 1.0) * 0.35) * (1.0 - meadow * 0.55);
	float rockw = smoothstep(0.14, 0.34, steep + (far_.g - 1.0) * 0.05 + smoothstep(20.0, 36.0, wp.y) * 0.12);
	float road = 0.0;
	if (mk.r > 0.02) road = smoothstep(0.38, 0.62, mk.r + (mid - 0.5) * 0.25 * (1.0 - mk.r));
	float wood = has_flora ? smoothstep(0.08, 0.5, texture(t_flora, mu).r) * (1.0 - road) : 0.0;
	float open = (1.0 - max(max(meadow, dirt), max(road, wood))) * (1.0 - rockw);

	// (the regions' tint keeps its lean but not its strength: it was what turned every yard of the wastes orange)
	vec3 tone = mix(vec3(dot(tint, vec3(0.333))), tint, 0.45) * 1.32;
	Ground g;
	g.h = 0.5;
	g.lean = vec3(0.0);
	g.ro = 0.85;
	g.col = GROUND_MEAN[0] * tone;
	if (max(road, rockw) < 0.99) {
		ground_lay(g, 0.0, uv, dx, dy, X, Z, 1.0, tone, 1.0);
		// pans of cracked mud in the hollows of the noise, drifts of sand on its rises, gravel strewn between
		ground_lay(g, 1.0, uv, dx, dy, X, Z, smoothstep(0.55, 0.66, big) * (1.0 - smoothstep(0.02, 0.06, steep)) * open, tone, 1.1);
		ground_lay(g, 3.0, uv, dx, dy, X, Z, smoothstep(0.44, 0.34, big) * 0.85 * open, tone * 0.72, 0.8);
		ground_lay(g, 4.0, uv, dx, dy, X, Z, clamp(smoothstep(0.58, 0.74, mid) + smoothstep(0.05, 0.13, steep) * 0.75, 0.0, 1.0) * open, tone * 1.05, 1.2);
		// a meadow: dry turf, greener in the hollows, straw where it's burnt
		vec3 grass = mix(vec3(0.62, 0.86, 0.36), vec3(1.05, 1.0, 0.62), smoothstep(0.35, 0.65, big));
		ground_lay(g, 9.0, uv * 1.4, dx * 1.4, dy * 1.4, X, Z, meadow * (1.0 - wood), grass, 1.4);
		ground_lay(g, 2.0, uv, dx, dy, X, Z, dirt * 0.92, mix(vec3(1.0), tone, 0.5) * 1.35, 1.0);
		// under the trees: needles, and over them drifts of fallen leaves (build 106)
		ground_lay(g, 10.0, uv * 1.5, dx * 1.5, dy * 1.5, X, Z, wood * 0.94, mix(vec3(1.15), vec3(0.8, 1.15, 0.6), smoothstep(0.55, 0.75, mid) * 0.6), 1.2);
		ground_lay(g, 11.0, uv * 1.25, dx * 1.25, dy * 1.25, X, Z, wood * smoothstep(0.36, 0.56, mid * 0.6 + big * 0.4) * 0.9, vec3(0.92, 0.84, 0.74), 1.5);
	}
	// rock where it's steep: broken faces on what still looks up, beds of sandstone on what stands
	if (rockw > 0.0) {
		vec3 tw = pow(abs(n0), vec3(5.0));
		tw /= tw.x + tw.y + tw.z;
		const float S2 = 1.0 / 7.5;
		vec3 rt = mix(vec3(1.0), tone, 0.35) * mix(0.8, 1.15, big);
		Ground r = g;
		r.h = 0.0;
		ground_lay(r, 5.0, p * S2, dpx.xz * S2, dpy.xz * S2, X, Z, 1.0, rt * 1.05, 1.5);
		// (its slope is the face's own when it stands: a picture seen side on, its up the world's)
		float sx = tw.x / max(0.001, tw.x + tw.z);
		float side = smoothstep(0.35, 0.65, 1.0 - tw.y);
		float bend = (mid - 0.5) * 0.12;
		if (side > 0.004) {
			Ground a = r;
			a.h = 0.0;
			if (sx < 0.98) ground_lay(a, 6.0, vec2(wp.x, -wp.y) * S2 + vec2(0.0, bend), vec2(dpx.x, -dpx.y) * S2, vec2(dpy.x, -dpy.y) * S2, X, vec3(0.0, 1.0, 0.0), 1.0, rt * 0.95, 1.5);
			if (sx > 0.02) ground_lay(a, 6.0, vec2(wp.z, -wp.y) * S2 + vec2(0.31, bend), vec2(dpx.z, -dpx.y) * S2, vec2(dpy.z, -dpy.y) * S2, -Z, vec3(0.0, 1.0, 0.0), smoothstep(0.25, 0.75, sx), rt * 0.95, 1.5);
			float ks = clamp(side + (a.h - r.h) * 0.6 * (1.0 - abs(side * 2.0 - 1.0)), 0.0, 1.0);
			r.col = mix(r.col, a.col, ks);
			r.lean = mix(r.lean, a.lean, ks);
			r.h = mix(r.h, a.h, ks);
			r.ro = mix(r.ro, a.ro, ks);
		}
		// far off, the same rock six times the size over it, or a hillside shows the picture's repeats in rows
		vec2 fu = side > 0.5 ? vec2(wp.x + wp.z, -wp.y * 1.3) : R * p;
		vec3 fr = texture(scan_ga, vec3(fu / 46.0 + 0.2, side > 0.5 ? 6.0 : 5.0)).rgb / GROUND_MEAN[side > 0.5 ? 6 : 5];
		float fk = smoothstep(0.02, 0.12, px);
		r.col = mix(r.col, mix(r.col, GROUND_MEAN[5] * rt, 0.75) * fr, 0.25 + 0.65 * fk);
		float k = clamp((rockw * 2.0 - 1.0) * 1.3 + (r.h - g.h) * 0.8 * (1.0 - abs(rockw * 2.0 - 1.0)) + 0.5, 0.0, 1.0);
		g.col = mix(g.col, r.col, k);
		g.lean = mix(g.lean, r.lean, k);
		g.h = mix(g.h, r.h, k);
		g.ro = mix(g.ro, r.ro, k);
	}
	if (road > 0.004) {
		// broken road: its cracks are its own; where it's gone, the gravel it was laid on; a crumbling edge of grit
		const float S3 = 1.0 / 3.6;
		float gone = smoothstep(0.62, 0.74, gn(p * 0.35 + 3.0));
		float rim = 1.0 - smoothstep(0.55, 0.95, road);
		ground_lay(g, 8.0, uv * 1.6, dx * 1.6, dy * 1.6, X, Z, road, vec3(1.15, 1.05, 0.9), 1.2);
		ground_lay(g, 7.0, R * p * S3, R * dpx.xz * S3, R * dpy.xz * S3, X, Z, road * (1.0 - max(gone, rim)), vec3(1.25, 1.18, 1.08) * (0.8 + big * 0.5), 1.2);
		// dust blown over it
		g.col = mix(g.col, GROUND_MEAN[3] * 0.62 * tone, smoothstep(0.5, 0.8, mid) * 0.28 * road);
	}
	// light and dark over tens of metres, and the hollows of the surface itself in shade
	float macro = mix(1.0, dot(far_, vec3(0.333)), 0.55) * (0.8 + big * 0.4);
	vec3 alb = g.col * macro * mix(0.72, 1.12, g.h);
	// close by, on High and Ultra: the ground's grain, read again finer, so there are grits and not a blur underfoot
	float near = clamp(gfx_detail - 1.0, 0.0, 1.0) * (1.0 - smoothstep(0.0025, 0.012, px));
	if (near > 0.0) {
		vec4 f = textureGrad(scan_ga, vec3(R * p * 1.9, 4.0), R * dpx.xz * 1.9, R * dpy.xz * 1.9);
		alb *= mix(1.0, 0.55 + 0.9 * f.a * f.a + 0.1, near * 0.45);
	}
	alb = mix(alb, alb * vec3(0.7, 1.08, 0.5), mk.b * 0.7 * (1.0 - meadow * 0.75));
	ALBEDO = alb;
	ROUGHNESS = clamp(g.ro, 0.6, 1.0);
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n0 + g.lean * 1.15), 0.0)).xyz);
}

// (build 42) the ground lit with a soft wrap, so a crease in the land doesn't go dark along a hard line. (build 105) a
// narrow one: the wide one lit the shaded side of every stone and crack as well, which is why the ground looked flat
void light() {
	float w = 0.16;
	float nl = clamp((dot(NORMAL, LIGHT) + w) / (1.0 + w), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
}
