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
	float s = gn(vec2(UV.x * 130.0, UV.y * 5.0)) * 0.6 + gn(vec2(UV.x * 330.0, UV.y * 9.0)) * 0.4;
	vec3 c = col * (0.35 + 1.1 * smoothstep(0.02, 0.5, l)) * (0.3 + 1.4 * smoothstep(0.22, 0.78, s));
	c = mix(c, c * vec3(1.25, 1.05, 0.8), smoothstep(0.55, 0.8, s) * 0.35);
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
	SPECULAR_LIGHT += (vec3(pow(sn, 120.0) * 0.035) + pow(sn2, 26.0) * 0.22 * ALBEDO) * smoothstep(-0.1, 0.4, nl) * ATTENUATION * LIGHT_COLOR * (1.2 - ROUGHNESS);
}
