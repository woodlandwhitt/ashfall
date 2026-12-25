shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, vertex_lighting, specular_disabled;
// Build 111: the dry twigs at the ends of the valley's dead trees (tex/deadtwig.png, tools/people/mkdead.py). A twig a few
// metres off is thinner than a pixel, so they're laid over what's behind as a thin grey haze of themselves: cut out hard, as
// leaves are, they broke up into specks hanging in the air
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec4 t = texture(pic, UV, -0.6);
	if (t.a < 0.02) { discard; }
	ALPHA = min(1.0, t.a * 1.25);
	ALBEDO = t.rgb * COLOR.rgb * 0.8;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.95;
}
