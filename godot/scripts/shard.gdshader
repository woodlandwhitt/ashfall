// Sand the bomb melted (build 108): bottle glass, flawed and full of ash, a little of the light still in it. They were
// flat green spikes. Faceted from the slope of the surface itself, so a cone reads as something broken.
shader_type spatial;
render_mode cull_back;
#include "res://scripts/noise.gdshaderinc"
varying vec3 wp;
varying float up;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = VERTEX.y; }
void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(n, VIEW) < 0.0) { n = -n; }
	vec3 q = mod(wp, 64.0);
	float c = clamp(dot(n, VIEW), 0.0, 1.0);
	float f = pow(1.0 - c, 3.0);
	vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
	// look into it: flaws, seen a hand's breadth down
	vec2 s = vec2(q.x + q.z, q.y) * 2.2 + V.xz * 0.35;
	float flaw = gfbm(s * 1.7, 3);
	float seam = smoothstep(0.03, 0.0, abs(vnz(s * 2.6) - 0.5));
	float ash = smoothstep(0.52, 0.66, gfbm(s * 0.9 + 7.0, 2)) * smoothstep(1.6, 0.0, up);
	vec3 body = mix(vec3(0.012, 0.045, 0.02), vec3(0.075, 0.19, 0.085), flaw * (0.4 + 0.6 * c));
	body = mix(body, vec3(0.2, 0.32, 0.22), seam * 0.35);
	body = mix(body, vec3(0.05, 0.045, 0.036), ash * 0.8);
	ALBEDO = mix(body, vec3(0.3, 0.42, 0.34), f * 0.55);
	EMISSION = vec3(0.09, 0.34, 0.1) * (0.12 + 0.55 * smoothstep(0.45, 0.75, flaw)) * smoothstep(-0.3, 1.0, up) * (1.0 - ash) * 0.6;
	NORMAL = n;
	ROUGHNESS = mix(0.12, 0.6, ash);
	SPECULAR = 0.65;
}
