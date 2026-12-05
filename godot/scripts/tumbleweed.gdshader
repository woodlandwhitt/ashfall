// build 33: the tumbleweed's stems, drawn by a shader of their own (the vertex colour is the bark, lit plainly).
// On phones the plain material drew each ball as a solid brown disc; this keeps to the simplest path there is.
shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_opaque;

void fragment() {
	vec3 c = COLOR.rgb;
	// the colours were written in sRGB
	ALBEDO = c * c * (c * 0.305306 + 0.682171) + 0.012523;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
