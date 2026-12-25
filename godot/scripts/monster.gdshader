shader_type spatial;
// Build 111: what's left of people (Monster): skin painted on the body, its shade, how wet it is, and what glows under it
uniform sampler2D alb : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D msk : filter_linear_mipmap;         // shade, roughness, glow
uniform vec3 tint = vec3(1.0);
uniform vec3 glow_col = vec3(0.35, 1.0, 0.3);
uniform float glow = 0.0;
uniform float pulse = 0.0;
uniform float dark = 0.0;                            // (dead: what was burning in it goes out)
void fragment() {
	vec3 m = texture(msk, UV).rgb;
	ALBEDO = texture(alb, UV).rgb * tint * mix(0.55, 1.0, m.r);
	NORMAL_MAP = texture(nrm, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	AO = m.r;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = m.g;
	SPECULAR = 0.45;
	float b = m.b * m.b;
	EMISSION = mix(glow_col, vec3(0.85, 1.0, 0.6), b * b * 0.5) * b * glow * (1.0 + pulse * sin(TIME * 2.3)) * (1.0 - dark);
}
