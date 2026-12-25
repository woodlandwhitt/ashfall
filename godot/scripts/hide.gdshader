shader_type spatial;
// Build 111: an animal's hide (tools/people/mkbeasts.py paints it point by point): COLOR its coat and what glows in its
// sores, CUSTOM0 where it stands at rest and how bare it is there, UV.x how rough
#include "res://scripts/noise.gdshaderinc"
uniform vec3 tint = vec3(1.0);
uniform vec3 glow_col = vec3(0.45, 1.0, 0.25);
uniform float glow = 0.7;
uniform float gfade = 1.0;
varying vec4 rp;
void vertex() {
	rp = CUSTOM0;
}
void fragment() {
	vec3 p = rp.xyz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float bare = clamp(rp.w, 0.0, 1.0);
	// the lie of the coat: streaks from the shoulder back and down
	vec2 q = vec2(p.z * 5.0 + p.y * 2.0, (p.y - p.z * 0.35) * 46.0 + p.x * 38.0);
	float fur = gn(q) * 0.55 + gn(q * vec2(2.3, 2.7) + 7.0) * 0.45;
	float near = 1.0 - smoothstep(0.004, 0.022, px);
	fur = mix(0.5, fur, near);
	// skin where it's bare: creased, pored
	float pore = mix(0.5, gn(p.yz * 62.0 + p.x * 40.0) * 0.5 + gn(p.zy * 24.0 - p.x * 21.0) * 0.5, near);
	vec3 c = COLOR.rgb * COLOR.rgb * tint;
	c *= mix(0.55 + fur * 0.95, 0.72 + pore * 0.55, bare);
	ALBEDO = c;
	float h = mix(fur * 0.006, pore * 0.004, bare) * near;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - gr * 0.8);
	ROUGHNESS = clamp(UV.x, 0.08, 1.0);
	SPECULAR = mix(0.2, 0.45, bare);
	EMISSION = glow_col * COLOR.a * glow * gfade;
}
