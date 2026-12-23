// Trees of the Ashwood (scripts/flora.gd): vertex-coloured low-poly pines and dead snags. Each instance's colour
// tints the whole tree; the crown sways a little more the higher up it is.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
// (build 105) needles: boughs and whole trees drawn needle by needle (tools/tex/pine.py); a uv below 0 is a mesh without
uniform sampler2D pine : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 uvp;
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/surf.gdshaderinc"

uniform float sway_k = 1.0;
varying float hh;
// (build 47: "trees appear to flicker or have a ripple like effect") the bark ridges, needle clumps and speckle
// were looked up at the swaying vertex's world position, so as the crown moved the pattern slid across it and the
// whole forest crawled. They're now pinned to the tree as it stands at rest; and the needles' own flutter, which
// shook every tier several times a second, is now a slow breathing.
varying vec3 rest;
varying flat vec2 trunk;

void vertex() {
	uvp = UV;
	hh = VERTEX.y;
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz;
	trunk = w.xz;
	// (build 38: "allow the trees to sway in the wind") the whole tree leaning with the wind, harder in gusts that roll
	// across the forest, and the needles of each tier fluttering on their own
	float gust = smoothstep(0.2, 1.0, sin(TIME * 0.23 + w.x * 0.011 + w.z * 0.007) * 0.5 + 0.5);
	float s = sin(TIME * 0.9 + w.x * 0.07 + w.z * 0.05) * (0.035 + gust * 0.05) + sin(TIME * 2.1 + w.z * 0.3) * 0.012 + gust * 0.03;
	float k = max(0.0, VERTEX.y - 1.5) * sway_k;
	k = min(k * k * 0.055, 5.0);
	VERTEX.x += s * k;
	VERTEX.z += s * 0.6 * k;
	float rr = length(VERTEX.xz);

	float fl = sin(TIME * (1.3 + gust * 0.6) + VERTEX.y * 0.6 + w.x) * 0.012 * smoothstep(0.4, 2.0, rr) * sway_k;
	VERTEX.y += fl;
	VERTEX.xz += normalize(VERTEX.xz + vec2(1e-4)) * fl * 0.5;
}

void fragment() {
	if (uvp.x > 0.0) {
		vec4 t = texture(pine, uvp);
		if (t.a < 0.4) { discard; }
		// a little darker and bluer toward the heart of the tree, warmer out at the tips
		float out_ = smoothstep(0.2, 1.6, length(rest.xz - trunk));
		vec3 c = t.rgb * COLOR.rgb * 2.6 * mix(vec3(0.5, 0.58, 0.56), vec3(1.05, 1.0, 0.86), out_);
		// (needles in this dust and drought are a grey olive, not a garden green)
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.62) * vec3(1.06, 0.98, 0.92);
		ALBEDO = mix(c, c * vec3(1.15, 0.98, 0.75), smoothstep(0.45, 0.75, gn(rest.xz * 0.15)) * 0.5);
		ROUGHNESS = 0.9;
		NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(NORMAL * sign(dot(NORMAL, up) + 0.3) + up * 0.35);
		BACKLIGHT = c * 0.5;
	} else {
	// a little speckle so the cones don't read as flat plastic
	vec3 wp = rest;
	vec3 q = wp * 7.0;
	vec3 h3 = fract(floor(q) * vec3(0.1031, 0.1030, 0.0973)); h3 += dot(h3, h3.yxz + 33.33); float n = fract((h3.x + h3.y) * h3.z);
	vec3 h4 = fract(floor(wp * 1.3) * vec3(0.1031, 0.1030, 0.0973)); h4 += dot(h4, h4.yxz + 33.33); float n2 = fract((h4.x + h4.y) * h4.z);
	// (build 34) the speckle smaller than a pixel far off: its average, not a crawl of dots
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	n = mix(0.5, n, 1.0 - smoothstep(0.02, 0.06, px));
	vec3 base = COLOR.rgb * (0.9 + n * 0.12) * (0.92 + n2 * 0.12) * (0.8 + clamp(hh * 0.03, 0.0, 0.3));
	// (build 38) needles in clumps: light where a clump faces out, dark gaps between them, a little warm and cool
	// running through; and a bump that catches the light along each tier. Bark gets ridges running up the trunk.
	bool green = COLOR.g > COLOR.r * 1.12;
	float fade = 1.0 - smoothstep(0.03, 0.12, px);
	// (build 101) past where the clumps have faded out, only the warm and cool patches are left to work out: it's most
	// of the trees in a forest, and a forest is the most a phone has to draw anywhere
	if (green && fade > 0.0) {
		float cl = gfbm(wp.xz * 2.2 + vec2(wp.y * 1.3, -wp.y * 0.9), gfx_oct(3));
		float gap = smoothstep(0.25, -0.15, cl);
		base *= mix(1.0, 0.82 + cl * 0.45, fade) * (1.0 - gap * 0.45 * fade);
		float e = 0.08;
		float dx = gfbm((wp.xz + vec2(e, 0.0)) * 2.2 + vec2(wp.y * 1.3, -wp.y * 0.9), 2) - cl;
		float dz = gfbm((wp.xz + vec2(0.0, e)) * 2.2 + vec2(wp.y * 1.3, -wp.y * 0.9), 2) - cl;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-dx * 2.2, 0.0, -dz * 2.2, 0.0)).xyz * fade);
	} else if (!green && fade > 0.0) {
		// (build 105) bark: a scan of it, wrapped round the trunk
		// (build 106: the plates of a pine's, twice round it and leaning out in relief; it was nine times round, a grey pipe)
		float ang = atan(rest.z - trunk.y, rest.x - trunk.x);
		vec3 bq = vec3(ang * 0.31831, -rest.y / 1.25, 15.0);
		// (its gradient by hand: where the angle wraps, a pixel's worth of it jumps the whole way round)
		float rr_ = max(0.05, length(rest.xz - trunk));
		vec2 gx = vec2((dFdx(rest.x) * -sin(ang) + dFdx(rest.z) * cos(ang)) / rr_ * 0.31831, -dFdx(rest.y) / 1.25);
		vec2 gy = vec2((dFdy(rest.x) * -sin(ang) + dFdy(rest.z) * cos(ang)) / rr_ * 0.31831, -dFdy(rest.y) / 1.25);
		vec3 bk = textureGrad(scan_wa, bq, gx, gy).rgb / WALL_MEAN[15];
		vec2 bs = textureGrad(scan_wn, bq, gx, gy).rg * 2.0 - 1.0;
		vec3 bt = (VIEW_MATRIX * vec4(-sin(ang), 0.0, cos(ang), 0.0)).xyz;
		vec3 bu = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(NORMAL + (bt * bs.x + bu * bs.y) * 1.3 * fade);
		base *= mix(vec3(1.0), bk * 0.95, fade);
	}
	if (green) {
		base = mix(base, base * vec3(1.06, 1.0, 0.85), smoothstep(0.1, 0.5, gn(wp.xz * 0.15)) * 0.4);
	}
	ALBEDO = base;
	ROUGHNESS = 0.92;
	BACKLIGHT = vec3(0.08, 0.1, 0.04) * COLOR.g;
	}
}
