shader_type spatial;
// Build 111: the eye in the Hole's sky
#include "res://scripts/hole.gdshaderinc"
uniform float wide = 0.36;
varying vec3 ln;
void vertex() {
	ln = NORMAL;
}
void fragment() {
	float wet;
	vec3 n = normalize(ln);
	vec3 c = hole_iris(n, TIME, wide + 0.05 * sin(TIME * 0.7), mix(vec3(0.3, 0.12, 0.95), hole_pal(TIME * 0.03 + 0.3), 0.35), wet);
	ALBEDO = c;
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	EMISSION = c * 0.75;
}
