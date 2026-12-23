shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The dust in a sunbeam (build 106, window_light.gd): sheets from the pane down to the floor, the way the sun comes.
uniform vec3 dir = vec3(0.0, -1.0, 0.0);
uniform vec3 col = vec3(0.0);
uniform float floor_y = -60.0;
global uniform sampler2D gfx_noise : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() {
	VERTEX += dir * UV.x * max(VERTEX.y - floor_y - 0.02, 0.0) / max(-dir.y, 0.2);
	wp = VERTEX;
}
void fragment() {
	vec3 vp = VERTEX;
	vec3 n = normalize(cross(dFdx(vp), dFdy(vp)));
	float face = smoothstep(0.05, 0.5, abs(dot(n, normalize(vp))));      // edge on, a sheet's only a line
	float a = smoothstep(0.0, 0.22, UV.y) * smoothstep(0.0, 0.22, 1.0 - UV.y);
	a *= pow(1.0 - UV.x, 0.8) * smoothstep(0.0, 0.05, UV.x + 0.02);
	vec2 q = vec2(wp.x + wp.y * 0.6, wp.z - wp.y * 0.4);
	float d = texture(gfx_noise, q * 0.09 + vec2(TIME * 0.006, -TIME * 0.004)).r;
	a *= 0.55 + 0.9 * d;
	a *= smoothstep(0.3, 1.6, -vp.z);      // none in your eye
	ALBEDO = col * 0.075 * a * face;
}
