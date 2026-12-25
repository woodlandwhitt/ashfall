shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Build 111: the sun on a floor, in the shape of the tall window it came through, bars and all
void fragment() {
	vec2 q = (UV - 0.5) * vec2(4.0, 7.2);
	float arch = q.y < 1.6 ? 1.9 - abs(q.x) : 1.9 - length(vec2(q.x, q.y - 1.6));
	float in_ = smoothstep(0.0, 0.14, arch) * smoothstep(0.0, 0.14, q.y + 3.5);
	vec2 b = abs(fract(q / vec2(0.95, 1.16) + vec2(0.0, 0.1)) - 0.5) * vec2(0.95, 1.16);
	float bars = smoothstep(0.02, 0.07, 0.5 * 0.95 - b.x) * smoothstep(0.02, 0.07, 0.5 * 1.16 - b.y);
	ALBEDO = vec3(0.42, 0.34, 0.22) * in_ * mix(0.12, 1.0, bars);
}
