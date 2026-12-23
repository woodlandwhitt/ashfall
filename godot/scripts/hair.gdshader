// Hair (build 105). The meshes are solid locks; the eye is told they're hair by the strands running down each one, by
// light catching them in a band across the head instead of a spot, and by the dark down at the roots.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 col : source_color = vec3(0.2, 0.13, 0.08);
global uniform sampler2D gfx_noise : filter_linear_mipmap, repeat_enable;
varying vec3 along;     // down the strand, in view space
float gn(vec2 p) { return texture(gfx_noise, p * (1.0 / 128.0)).r; }
void vertex() {
	// (the locks hang: down the surface is down the strand, near enough)
	vec3 d = vec3(0.0, -1.0, 0.12) - NORMAL * dot(vec3(0.0, -1.0, 0.12), NORMAL);
	along = (MODELVIEW_MATRIX * vec4(length(d) > 0.05 ? normalize(d) : vec3(0.0, 0.0, 1.0), 0.0)).xyz;
}
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	float l = dot(t, vec3(0.333));
	// (build 106) strands at three sizes: the lock's own tresses, the hairs in them, and single ones that catch the light
	float s1 = gn(vec2(UV.x * 150.0, UV.y * 5.0));
	float s2 = gn(vec2(UV.x * 620.0, UV.y * 9.0 + 3.0));
	float s3 = gn(vec2(UV.x * 1500.0, UV.y * 14.0 + 7.0));
	float px = fwidth(UV.x) * 1500.0;
	float fine = 1.0 - smoothstep(0.5, 1.6, px);
	float s = clamp(0.5 + (s1 - 0.5) * 0.8 + (s2 - 0.5) * 0.9 * (1.0 - smoothstep(0.5, 1.6, px * 0.41)) + (s3 - 0.5) * 0.8 * fine, 0.0, 1.0);
	// a lock's edge isn't an edge: it thins out into single hairs
	float rim = abs(dot(normalize(NORMAL), VIEW));
	if (rim < 0.42 && rim < 0.42 * smoothstep(0.35, 0.68, s2)) { discard; }
	vec3 c = col * (0.3 + 1.0 * smoothstep(0.02, 0.5, l)) * (0.22 + 1.35 * smoothstep(0.2, 0.85, s));
	// no two hairs the one colour, and the sun has been at the outside of it
	c = mix(c, c * vec3(1.35, 1.08, 0.75), smoothstep(0.5, 0.8, s1) * 0.4);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), 0.18);
	ALBEDO = c;
	NORMAL_MAP = texture(nrm, UV).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.5 + 0.25 * s;
	SPECULAR = 0.4;
	AO = 0.45 + 0.55 * smoothstep(0.0, 0.4, l);
	AO_LIGHT_AFFECT = 0.4;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + 0.35) / 1.82, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	vec3 a = normalize(along);
	float th = dot(a, h);
	float sn = sqrt(max(0.0, 1.0 - th * th));
	float th2 = th + 0.12;
	float sn2 = sqrt(max(0.0, 1.0 - th2 * th2));
	SPECULAR_LIGHT += (vec3(pow(sn, 160.0) * 0.03) + pow(sn2, 26.0) * 0.22 * ALBEDO) * smoothstep(-0.1, 0.4, nl) * ATTENUATION * LIGHT_COLOR * (1.2 - ROUGHNESS);
}
