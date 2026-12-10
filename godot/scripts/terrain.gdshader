// Ground shader: the same recipe as the WebView build's terrain. Sand everywhere, worn dirt where the mask's green
// says so, rock on slopes and high ground, asphalt on roads (mask red), sick green near the glowing pools (mask blue).
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D t_sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_sand_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_rock_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_mask : filter_linear, repeat_disable;
uniform sampler2D t_tint : source_color, filter_linear, repeat_disable;
uniform sampler2D t_flora : filter_linear, repeat_disable;
uniform bool has_flora = false;
uniform vec4 region;

varying vec3 wp;
varying vec3 wn;

// (build 30: no sin() in the hash: on phones' GPUs sin of a big number loses its digits and the noise turns to blocks)
float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
#include "res://scripts/noise.gdshaderinc"
// (build 35: gradient noise: the value noise's grid showed in every crack, wash and patch of gravel)
float vnoise(vec2 p) { return gn(p); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	// Medium keeps the terrain's material identity without the full High/Ultra
	// noise stack. The old two-tone shortcut made whole landscapes read as flat grey.
	if (gfx_detail <= 1.0) {
		vec2 uv0 = wp.xz;
		vec2 mu0 = (uv0 - region.xy) / region.zw;
		vec4 mk0 = texture(t_mask, mu0);
		vec3 tint0 = texture(t_tint, mu0).rgb * 1.12;
		if (dot(tint0, vec3(1.0)) < 0.05) tint0 = vec3(1.0);
		float macro0 = vnoise(uv0 * 0.035);
		vec3 sand0 = mix(texture(t_sand, uv0 / 6.3).rgb,
			texture(t_sand, mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * uv0 / 7.1 + 0.37).rgb,
			smoothstep(0.25, 0.75, macro0)) * tint0;
		vec3 dirt0 = texture(t_dirt, uv0 / 5.1).rgb * vec3(0.82, 0.72, 0.58);
		vec3 road0 = texture(t_road, uv0 / 5.7).rgb * 0.58;
		vec3 n0 = normalize(wn);
		vec2 side0 = abs(n0.x) > abs(n0.z) ? wp.zy : wp.xy;
		vec3 rock0 = mix(texture(t_rock, uv0 / 8.3).rgb,
			texture(t_rock, side0 / 8.3).rgb, clamp((0.72 - n0.y) * 2.2, 0.0, 1.0));
		float rock_w0 = smoothstep(0.18, 0.62, (1.0 - n0.y) * 2.8);
		vec3 alb0 = mix(sand0, rock0 * vec3(0.78, 0.67, 0.56), rock_w0);
		alb0 = mix(alb0, dirt0, smoothstep(0.28, 0.68, mk0.g) * 0.82);
		alb0 = mix(alb0, road0, smoothstep(0.38, 0.62, mk0.r));
		alb0 = mix(alb0, alb0 * vec3(0.7, 1.08, 0.5), mk0.b * 0.7);
		alb0 *= 0.88 + macro0 * 0.24;
		ALBEDO = alb0;
		ROUGHNESS = 0.96;
		METALLIC = 0.0;
		return;
	}
	vec2 uvw = wp.xz;
	vec2 mu = (uvw - region.xy) / region.zw;
	vec4 mk = texture(t_mask, mu);
	vec3 tint = texture(t_tint, mu).rgb * 1.275;
	if (dot(tint, vec3(1.0)) < 0.05) tint = vec3(1.0);
	float mac = vnoise(uvw * 0.035) * 0.6 + vnoise(uvw * 0.11) * 0.4;
	// build 30: the sand two ways at once, turned and shifted against each other and blended by a slow noise, so its
	// pattern doesn't march off in rows to the horizon
	float tb = smoothstep(0.3, 0.7, vnoise(uvw * 0.06 + 17.0));
	vec2 ru = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * uvw;
	vec3 sA = mix(texture(t_sand, uvw / 6.3).rgb, texture(t_sand, ru / 7.1 + 0.37).rgb, tb);
	vec3 sB = texture(t_sand, uvw / 41.0).rgb;
	float mac2 = sB.g * 1.6 - 0.75;
	vec3 alb = sA * (0.37 + sB * 0.47) * tint;
	vec3 dC = texture(t_dirt, uvw / 5.1).rgb;
	float gW = smoothstep(0.25, 0.7, mk.g + (mac2 - 0.5) * 0.5);
	alb = mix(alb, dC * vec3(0.82, 0.7, 0.5) * (0.75 + mac * 0.5), gW * 0.85);
	vec3 n0 = normalize(wn);
	// rock on the steep ground, and seen side on, sampled across the slope (wp.xz squashes it into streaks on a cliff
	// face): laid down in bands, buff and rust and grey, a little different at every height
	// (build 37: "the cliff's texture stretched": the coordinates were blended between the top-down and a side-on
	// projection, which smears the image across the slope, and the side-on switched hard between its two axes, which
	// cut it into chevrons. Now each projection is sampled on its own and their colours blended by how the slope faces)
	vec3 tw = pow(abs(n0), vec3(4.0));
	tw /= (tw.x + tw.y + tw.z);
	vec3 rC;
	vec3 nR;
	if (tw.y > 0.97) {
		rC = texture(t_rock, uvw / 8.3).rgb;
		nR = texture(t_rock_n, uvw / 8.3).rgb;
	} else {
		rC = texture(t_rock, wp.zy / 8.3).rgb * tw.x + texture(t_rock, uvw / 8.3).rgb * tw.y + texture(t_rock, wp.xy / 8.3).rgb * tw.z;
		nR = texture(t_rock_n, wp.zy / 8.3).rgb * tw.x + texture(t_rock_n, uvw / 8.3).rgb * tw.y + texture(t_rock_n, wp.xy / 8.3).rgb * tw.z;
	}
	float strata = sin(wp.y * 1.7 + vnoise(uvw * 0.05) * 6.0) * 0.5 + 0.5;
	vec3 band = mix(vec3(0.68, 0.55, 0.43), vec3(0.6, 0.46, 0.36), strata);
	band = mix(band, vec3(0.55, 0.53, 0.5), smoothstep(0.6, 0.9, vnoise(vec2(wp.y * 0.8, 3.1)) ));
	float rW = smoothstep(0.2, 0.55, (1.0 - n0.y) * 3.2 + (rC.g - 0.5) * 0.5 + smoothstep(20.0, 36.0, wp.y) * 0.6);
	alb = mix(alb, rC * band * 0.95, rW);
	// washes: where rain ran off the slopes, darker grit in channels running downhill, and gravel strewn at the foot
	vec2 dn = normalize(n0.xz + vec2(1e-4));
	vec2 across = vec2(-dn.y, dn.x);
	float ch = vnoise(vec2(dot(uvw, across) * 0.9, dot(uvw, dn) * 0.08));
	float wash = smoothstep(0.05, 0.0, abs(ch - 0.5)) * smoothstep(0.98, 0.85, n0.y) * (1.0 - rW * 0.6);
	alb = mix(alb, alb * vec3(0.72, 0.66, 0.6), wash * 0.55);
	float grav = smoothstep(0.72, 0.9, vnoise(uvw * 2.3)) * smoothstep(0.995, 0.9, n0.y) * (1.0 - rW);
	alb = mix(alb, vec3(0.42, 0.38, 0.33) * (0.8 + vnoise(uvw * 9.0) * 0.4), grav * 0.5);
	vec3 aC = texture(t_road, uvw / 5.7).rgb * 0.55;
	float roW = smoothstep(0.42, 0.6, mk.r + (aC.g - 0.4) * 1.1 * (1.0 - mk.r) * step(0.02, mk.r));
	// the asphalt broken up: cracks across it, crazing where it's worst, patches of gravel where it's gone, and a
	// crumbling edge of grit where it meets the dirt
	float crk = (smoothstep(0.016, 0.0, abs(vnoise(uvw * 0.9) - 0.5)) + smoothstep(0.009, 0.0, abs(vnoise(uvw * 2.7 + 9.0) - 0.5)) * 0.6)
		* smoothstep(0.42, 0.72, vnoise(uvw * 0.13 + 5.0));
	float gone = smoothstep(0.62, 0.75, vnoise(uvw * 0.35 + 3.0));
	vec3 asp = aC * vec3(1.0, 0.97, 0.93);
	asp = mix(asp, asp * 0.55, clamp(crk, 0.0, 1.0) * 0.8);
	asp = mix(asp, vec3(0.46, 0.42, 0.37) * (0.8 + vnoise(uvw * 11.0) * 0.4), gone * 0.7);
	float rim = smoothstep(0.2, 0.0, abs(roW - 0.5)) * step(0.02, mk.r);
	alb = mix(alb, asp, roW);
	alb = mix(alb, vec3(0.5, 0.45, 0.39) * (0.75 + vnoise(uvw * 13.0) * 0.5), rim * 0.5);
	// (build 38: "better ground") under the pines, a forest floor: brown needle litter, black loam where it's damp,
	// moss on the north side of things, a scatter of cones and twigs; and out in the open, stones and pebbles
	// lying on the sand, each with its own shade and a dark rim of the hollow it sits in
	float fo = has_flora ? texture(t_flora, mu).r : 0.0;
	fo = smoothstep(0.08, 0.5, fo) * (1.0 - roW) * (1.0 - rW * 0.7);
	if (fo > 0.01) {
		float lit = gfbm(uvw * 0.7, gfx_oct(3));
		vec3 litter = mix(vec3(0.24, 0.16, 0.09), vec3(0.36, 0.25, 0.14), lit * 0.5 + 0.5);
		litter = mix(litter, vec3(0.12, 0.1, 0.07), smoothstep(0.1, 0.5, gn(uvw * 0.21 + 7.0)) * 0.6);
		litter = mix(litter, vec3(0.2, 0.26, 0.12), smoothstep(0.35, 0.7, gn(uvw * 0.5 + 3.0)) * smoothstep(0.0, -0.6, n0.z) * 0.7);
		float tw2 = smoothstep(0.03, 0.0, abs(gn(uvw * 6.0) - gn(uvw.yx * 5.3 + 2.0))) * 0.5;
		litter = mix(litter, vec3(0.42, 0.3, 0.18), tw2);
		alb = mix(alb, litter * (0.8 + mac * 0.3), fo * 0.85);
	}
	// (small and sparse, on flat ground only: a pebble here and there with a little shadow on its far side)
	float pb = gn(uvw * 8.0 + 11.0);
	float flt = smoothstep(0.9, 0.97, n0.y) * (1.0 - fo) * (1.0 - roW) * (1.0 - rW);
	float stone = smoothstep(0.66, 0.7, pb) * flt;
	float shade = smoothstep(0.6, 0.66, gn(uvw * 8.0 + 11.0 + vec2(0.03, 0.03))) * flt * (1.0 - stone);
	alb = mix(alb, alb * 0.78, shade * 0.5);
	alb = mix(alb, mix(alb, vec3(0.52, 0.49, 0.45), 0.55) * (0.8 + gn(uvw * 31.0) * 0.35), stone * 0.7);
	alb *= 0.82 + mac * 0.36;
	// (build 35) close by on High and Ultra: the grain of the ground itself, a finer sampling of the sand and
	// dirt blended in under your feet (fading out a few metres off, so there's no tiling far away), and on Ultra
	// its pebbles and grit in the lighting too
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	float near = clamp(gfx_detail - 1.0, 0.0, 1.0) * (1.0 - smoothstep(0.006, 0.03, px));
	if (near > 0.0) {
		vec3 fine = mix(texture(t_sand, ru / 1.37 + 0.71).rgb, texture(t_dirt, uvw / 1.21).rgb, gW);
		float fl = dot(fine, vec3(0.33));
		alb *= mix(1.0, 0.72 + fl * 0.75, near * 0.55 * (1.0 - roW * 0.5));
	}
	alb = mix(alb, alb * vec3(0.7, 1.08, 0.5), mk.b * 0.7);
	ALBEDO = alb;
	vec3 nS = texture(t_sand_n, uvw / 6.3).rgb;
	NORMAL_MAP = mix(nS, nR, rW);
	if (gfx_detail > 2.5 && px < 0.03) {
		vec3 nF = texture(t_sand_n, ru / 1.37 + 0.71).rgb;
		NORMAL_MAP = mix(NORMAL_MAP, normalize(NORMAL_MAP * 2.0 - 1.0 + (nF * 2.0 - 1.0) * vec3(1.0, 1.0, 0.0)) * 0.5 + 0.5, (1.0 - smoothstep(0.006, 0.03, px)) * (1.0 - rW));
	}
	NORMAL_MAP_DEPTH = mix(0.9, 1.4, rW) * (1.0 - roW * 0.6);
	ROUGHNESS = mix(0.95, 0.88, rW);
	METALLIC = 0.0;
}
