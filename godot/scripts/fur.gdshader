shader_type spatial;
render_mode cull_disabled;
// Build 111: the tufts of hair on it: COLOR the coat at the root, its alpha 0 at the root and 1 at the tip
uniform sampler2D tuft : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
void fragment() {
	vec4 t = texture(tuft, UV);
	ALBEDO = COLOR.rgb * COLOR.rgb * tint * (0.35 + t.r * 1.1) * mix(0.7, 1.35, COLOR.a);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
