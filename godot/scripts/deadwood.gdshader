shader_type spatial;
render_mode cull_disabled;
// Build 105: the old map's dead trees (deadtree.gd): silver-grey dry wood under what's left of the bark. The mossy
// picture they wore came out bright yellow in the sun.
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/surf.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 q = vec3(UV * vec2(1.0, 1.0), 4.0);
	vec3 bk = texture(scan_wa, q).rgb / WALL_MEAN[4];
	vec3 nr = texture(scan_wn, q).rgb;
	float l = dot(bk, vec3(0.333));
	vec2 at = wp.xz - floor(wp.xz / 64.0) * 64.0;
	// where the bark has fallen: bare wood, paler and smoother
	float bare = smoothstep(0.5, 0.62, gfbm(vec2(at.x + at.y, wp.y * 0.6) * 1.1, 2));
	vec3 c = mix(vec3(0.115, 0.092, 0.074) * mix(vec3(l), bk, 0.5), vec3(0.27, 0.245, 0.215) * mix(1.0, l, 0.45), bare);
	ALBEDO = c * mix(0.8, 1.0, COLOR.g);
	NORMAL_MAP = vec3(nr.rg, 1.0);
	NORMAL_MAP_DEPTH = mix(1.3, 0.5, bare);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
