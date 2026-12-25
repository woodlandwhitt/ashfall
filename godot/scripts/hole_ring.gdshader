shader_type spatial;
// Build 111: the great rings: brass gone black, cut round with marks that light one after another
#include "res://scripts/hole.gdshaderinc"
uniform float hue = 0.0;
uniform float n = 90.0;
void fragment() {
	float a = UV.x * n;
	float c = floor(a);
	float f = fract(a) - 0.5;
	float w = fwidth(a);
	float r = nz_hash1(vec2(c, hue * 91.0));
	float v = abs(fract(UV.y * 2.0) - 0.5);
	float mark = smoothstep(0.13 + w, 0.13, abs(f)) * step(v, 0.1 + r * 0.24);
	mark = max(mark, smoothstep(0.06, 0.03, abs(v - 0.05 - r * 0.3)) * smoothstep(0.4, 0.36, abs(f)) * step(0.45, r));
	float on = pow(0.5 + 0.5 * sin(UV.x * 6.2832 * 2.0 - TIME * 0.8 + hue * 9.0), 3.0);
	float g = gn(UV * vec2(n * 1.7, 14.0));
	vec3 p = hole_pal(hue + UV.x * 0.4);
	ALBEDO = vec3(0.16, 0.1, 0.05) * (0.5 + g) * (1.0 - mark * 0.7);
	METALLIC = 0.75;
	ROUGHNESS = 0.3 + g * 0.25;
	EMISSION = p * mark * (0.35 + on * 2.6) + p * p * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.5;
}
