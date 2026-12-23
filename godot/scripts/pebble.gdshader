shader_type spatial;
// Build 106: loose stones underfoot (scripts/ground_cover.gd), the same scanned rock as the hillsides
#include "res://scripts/ground.gdshaderinc"
uniform float near_r = 20.0;
varying vec3 lp;
varying flat vec2 off;
void vertex() {
	float d = distance(MODEL_MATRIX[3].xz, CAMERA_POSITION_WORLD.xz);
	VERTEX *= smoothstep(near_r * 0.8, near_r * 0.6, d);
	lp = VERTEX;
	off = INSTANCE_CUSTOM.rg;
}
void fragment() {
	vec3 a = abs(lp);
	vec2 uv = (a.y > max(a.x, a.z) ? lp.xz : (a.x > a.z ? lp.zy : lp.xy)) * 0.16 + off;
	vec4 c = texture(scan_ga, vec3(uv, 5.0));
	vec3 alb = c.rgb * COLOR.rgb * vec3(1.05, 1.0, 0.95);
	// earth caked round the foot of it
	alb = mix(alb, GROUND_MEAN[0] * 0.7, smoothstep(0.1, -0.12, lp.y) * 0.8);
	ALBEDO = alb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	AO = smoothstep(-0.2, 0.15, lp.y);
	AO_LIGHT_AFFECT = 0.4;
}
