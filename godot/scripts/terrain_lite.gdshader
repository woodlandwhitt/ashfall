// Cheap ground for the Low preset: two texture reads (sand, rock), road and dirt from the mask, no normal maps.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D t_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_mask : filter_linear, repeat_disable;
uniform sampler2D t_tint : source_color, filter_linear, repeat_disable;
uniform bool has_tint = false;
uniform vec4 region;

varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	vec2 mu = (wp.xz - region.xy) / region.zw;
	vec4 mk = texture(t_mask, mu);
	vec3 s = texture(t_sand, wp.xz / 6.3).rgb * 0.75;
	// (build 37) a cliff's rock from the side, not stretched down it from above
	vec3 n0 = normalize(wn);
	vec2 side = abs(n0.x) > abs(n0.z) ? wp.zy : wp.xy;
	vec3 r = mix(texture(t_rock, wp.xz / 8.3).rgb, texture(t_rock, side / 8.3).rgb, smoothstep(0.75, 0.45, n0.y)) * vec3(0.64, 0.52, 0.42);
	float rw = smoothstep(0.2, 0.55, (1.0 - n0.y) * 3.2);
	vec3 alb = mix(s, r, rw);
	// (build 42) where the land greens: a meadow, mottled by the sand's own light and dark read at two other scales
	// (its ripples, close up, looked like water)
	float meadow = 0.0;
	if (has_tint) {
		vec3 tint = texture(t_tint, mu).rgb * 1.275;
		meadow = smoothstep(0.012, 0.05, tint.g - 0.5 * (tint.r + tint.b)) * (1.0 - rw);
		alb *= mix(vec3(1.0), tint, 0.6);
	}
	if (meadow > 0.01) {
		float l1 = dot(texture(t_sand, wp.xz / 37.0).rgb, vec3(0.33));
		float l2 = dot(texture(t_sand, wp.zx / 2.9 + 0.3).rgb, vec3(0.33));
		vec3 g = mix(vec3(0.24, 0.29, 0.12), vec3(0.5, 0.45, 0.25), smoothstep(0.3, 0.7, l1)) * (0.75 + l2 * 0.5);
		alb = mix(alb, g, meadow);
	}
	alb = mix(alb, s * vec3(0.7, 0.6, 0.45), smoothstep(0.3, 0.7, mk.g) * 0.8 * (1.0 - meadow * 0.5));
	alb = mix(alb, vec3(0.2, 0.19, 0.18), smoothstep(0.42, 0.6, mk.r));
	alb = mix(alb, alb * vec3(0.7, 1.08, 0.5), mk.b * 0.7 * (1.0 - meadow * 0.75));
	ALBEDO = alb;
	ROUGHNESS = 0.95;
}

// (build 42: "let's do a new lighting pass ... we want it to blend") the ground lit with a soft wrap: where the land
// turns away from a low sun it shades off gradually instead of going dark along a hard line at every crease and cut
void light() {
	float w = 0.5;
	float nl = clamp((dot(NORMAL, LIGHT) + w) / (1.0 + w), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * nl * (3.0 - 2.0 * nl) * ATTENUATION * LIGHT_COLOR / PI;
}
