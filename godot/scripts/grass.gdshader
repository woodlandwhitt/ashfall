// Dry grass tufts (a MultiMesh) that sway in the wind and fade out at a distance. (build 105) they were seven flat
// spikes, like a crown stuck in the ground; now each is a clump drawn blade by blade (tools/tex/grass.py), four kinds of
// clump, on three crossed cards: fewer triangles than the spikes, and a hundred blades to the tuft.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;

varying float h;
varying vec2 at;
varying vec3 tone;
uniform float near_r = 0.0;      // over 0: the low grass near you (ground_cover.gd), shrinking away at that far
void vertex() {
	h = 1.0 - UV.y;
	vec3 w = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz;
	// which of the four, and whether it's a paler or a browner one: by where it stands
	vec3 p3 = fract(vec3(w.xzx) * 0.7031);
	p3 += dot(p3, p3.yzx + 33.33);
	float r = fract((p3.x + p3.y) * p3.z);
	at = (UV + vec2(floor(r * 2.0), floor(fract(r * 7.3) * 2.0))) * 0.5;
	tone = COLOR.rgb * mix(vec3(0.72, 0.68, 0.62), vec3(1.12, 1.08, 1.0), fract(r * 13.7));
	float gust = sin(TIME * 0.7 + w.x * 0.05 + w.z * 0.03) * 0.5 + 0.5;
	if (near_r > 0.0) VERTEX *= smoothstep(near_r, near_r - 5.0, distance(w.xz, CAMERA_POSITION_WORLD.xz));
	float sway = sin(TIME * 1.6 + w.x * 0.21 + w.z * 0.17) * (0.05 + 0.09 * gust) + sin(TIME * 4.3 + w.x * 1.7 + VERTEX.x * 3.0) * 0.018;
	VERTEX.x += sway * h * h * 0.9;
	VERTEX.z += sway * 0.6 * h * h;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 t = texture(tex, at);
	// (far off, a tuft is a few pixels and its blades and gaps have run together: asked for more, or it's a brown box)
	float far_ = clamp(max(fwidth(at.x), fwidth(at.y)) * 60.0, 0.0, 1.0);
	if (t.a < mix(0.4, 0.8, far_)) { discard; }
	vec3 gc = t.rgb * tone;
	ALBEDO = mix(vec3(dot(gc, vec3(0.3, 0.59, 0.11))), gc, 0.68) * (0.45 + 0.6 * h);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.95;
	BACKLIGHT = mix(vec3(dot(t.rgb, vec3(0.333))), t.rgb, 0.7) * 0.3;
}
