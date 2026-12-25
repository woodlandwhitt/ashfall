shader_type spatial;
render_mode cull_disabled;
// Build 111: a machine's skin (tools/people/mkthings.py): COLOR its paint and its lamps, CUSTOM0 where on it this is, UV.x how
// rough. Grime, rust bleeding out of the chips, and the paint worn off to the metal, from the grunge picture, three ways round
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float lit = 1.0;
uniform vec3 lamp = vec3(1.0);
varying vec3 rp;
varying vec3 rn;
void vertex() {
	rp = CUSTOM0.xyz;
	rn = abs(NORMAL);
}
void fragment() {
	vec3 w = pow(rn, vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 g = texture(grunge, rp.zy * 1.7).rgb * w.x + texture(grunge, rp.xz * 1.7).rgb * w.y + texture(grunge, rp.xy * 1.7).rgb * w.z;
	vec3 g2 = texture(grunge, rp.zy * 5.3 + 0.37).rgb * w.x + texture(grunge, rp.xz * 5.3 + 0.37).rgb * w.y + texture(grunge, rp.xy * 5.3 + 0.37).rgb * w.z;
	float a = dot(g, vec3(0.3333));
	float b = dot(g2, vec3(0.3333));
	vec3 c = COLOR.rgb * COLOR.rgb * tint;
	c *= 0.55 + a * 0.75;
	float chip = smoothstep(0.62, 0.72, a * 0.55 + b * 0.55);
	float rust = smoothstep(0.52, 0.66, a * 0.55 + b * 0.55) * (1.0 - chip);
	c = mix(c, vec3(0.13, 0.05, 0.02) * (0.6 + b), rust * 0.7);
	c = mix(c, vec3(0.2, 0.2, 0.195) * (0.6 + b * 0.8), chip * 0.75);
	float on = COLOR.a;
	ALBEDO = mix(c, COLOR.rgb * COLOR.rgb, step(0.4, on));
	METALLIC = mix(0.25, 0.7, chip) * (1.0 - on);
	ROUGHNESS = clamp(UV.x + rust * 0.3 - chip * 0.12 + (b - 0.5) * 0.25, 0.05, 1.0);
	EMISSION = COLOR.rgb * COLOR.rgb * lamp * on * 5.0 * lit;
}
