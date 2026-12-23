shader_type spatial;
render_mode specular_schlick_ggx;
// A photoscanned thing (Poly Haven, CC0; build 106: scans.gd) after thirty years out here: its own pictures, with the
// colour faded, grime in patches, rust come through on steel, and dust lying on whatever faces up.
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D t_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_n : hint_normal, filter_linear_mipmap;
uniform sampler2D t_o : filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float fade = 0.25;
uniform float grime = 0.5;
uniform float dust = 0.5;
uniform float rust = 0.0;
uniform float rust_y = -100.0;    // (only above here: a tool's head and not its handle)
uniform vec4 paint = vec4(0.0);   // rgb, and how much of it is left; on what's above paint_y
uniform float paint_y = 0.0;
varying vec3 lp;
varying vec3 wn;
void vertex() {
	lp = VERTEX * length(MODEL_MATRIX[1].xyz);
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 c = texture(t_d, UV).rgb;
	vec3 o = texture(t_o, UV).rgb;
	vec2 q = lp.xy * 2.1 + lp.zx * 1.7;
	float g = texture(gfx_noise, q * 0.11).r;
	float f = texture(gfx_noise, q * 0.53 + 0.4).r;
	float ro = o.g;
	float me = o.b;
	if (paint.a > 0.0) {
		float k = smoothstep(paint_y, paint_y + 0.004, lp.y) * smoothstep(1.0 - paint.a - 0.08, 1.0 - paint.a + 0.08, f * 0.6 + g * 0.55);
		c = mix(c, paint.rgb * (0.75 + 0.5 * dot(c, vec3(0.6))), k);
		me = mix(me, 0.0, k);
		ro = mix(ro, 0.5, k);
	}
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), fade) * tint;
	float gr = smoothstep(0.42, 0.72, g * 0.7 + f * 0.3) * grime;
	c = mix(c, c * vec3(0.42, 0.35, 0.28) + vec3(0.012, 0.009, 0.006), gr);
	float ru = smoothstep(0.98 - rust * 0.55, 1.06 - rust * 0.55, g * 0.62 + f * 0.62) * step(0.001, rust) * step(rust_y, lp.y);
	c = mix(c, mix(vec3(0.17, 0.066, 0.025), vec3(0.06, 0.028, 0.016), f), ru);
	float up = smoothstep(0.35, 0.95, normalize(wn).y) * dust * (0.45 + g * 0.8);
	c = mix(c, vec3(0.235, 0.175, 0.115), clamp(up, 0.0, 0.85));
	ALBEDO = c;
	NORMAL_MAP = texture(t_n, UV).rgb;
	ROUGHNESS = clamp(mix(mix(ro, 0.9, max(gr * 0.6, ru)), 0.95, up), 0.12, 1.0);
	METALLIC = me * (1.0 - max(ru, up)) * (1.0 - gr * 0.5);
	AO = o.r;
	AO_LIGHT_AFFECT = 0.3;
}
