// Cheap ground for the Low preset: road and dirt from the mask, no slopes. (build 105) the same scans as the full one.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D t_mask : filter_linear, repeat_disable;
uniform sampler2D t_tint : source_color, filter_linear, repeat_disable;
uniform bool has_tint = false;
uniform vec4 region;

#include "res://scripts/ground.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	vec2 mu = (wp.xz - region.xy) / region.zw;
	vec4 mk = texture(t_mask, mu);
	vec3 s = texture(scan_ga, vec3(wp.xz / 2.7, 0.0)).rgb * 1.25;
	// (build 37) a cliff's rock from the side, not stretched down it from above
	vec3 n0 = normalize(wn);
	vec2 side = abs(n0.x) > abs(n0.z) ? wp.zy : wp.xy;
	vec3 r = texture(scan_ga, n0.y > 0.6 ? vec3(wp.xz / 7.5, 5.0) : vec3(side.x / 7.5, -side.y / 7.5, 6.0)).rgb;
	float rw = smoothstep(0.2, 0.55, (1.0 - n0.y) * 3.2);
	vec3 alb = mix(s, r, rw);
	// (build 42) where the land greens: a meadow, mottled by the sand's own light and dark read at two other scales
	// (its ripples, close up, looked like water)
	float meadow = 0.0;
	if (has_tint) {
		vec3 tint = texture(t_tint, mu).rgb * 1.275;
		meadow = smoothstep(0.012, 0.05, tint.g - 0.5 * (tint.r + tint.b)) * (1.0 - rw);
		alb *= mix(vec3(dot(tint, vec3(0.333))), tint, 0.45);
	}
	if (meadow > 0.01) {
		vec3 g = texture(scan_ga, vec3(wp.xz / 1.9, 9.0)).rgb * vec3(0.84, 0.93, 0.5);
		alb = mix(alb, g, meadow);
	}
	alb = mix(alb, s * vec3(0.7, 0.6, 0.45), smoothstep(0.3, 0.7, mk.g) * 0.8 * (1.0 - meadow * 0.5));
	alb = mix(alb, vec3(0.09, 0.088, 0.08), smoothstep(0.42, 0.6, mk.r));
	alb = mix(alb, alb * vec3(0.7, 1.08, 0.5), mk.b * 0.7 * (1.0 - meadow * 0.75));
	ALBEDO = alb;
	ROUGHNESS = 0.95;
}

// (build 42: "let's do a new lighting pass ... we want it to blend") the ground lit with a soft wrap: where the land
// turns away from a low sun it shades off gradually instead of going dark along a hard line at every crease and cut
void light() {
	float w = 0.2;
	float nl = clamp((dot(NORMAL, LIGHT) + w) / (1.0 + w), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
}
