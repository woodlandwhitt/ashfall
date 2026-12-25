shader_type spatial;
render_mode cull_disabled;
// Build 111: what lives and stands in the Hole (tools/people/mkhole.py): COLOR its hide, and in its alpha what shines on it;
// CUSTOM0 where on it this is; UV.x how rough. The film on it goes round the colours as you go round it
#include "res://scripts/hole.gdshaderinc"
uniform vec3 tint = vec3(1.0);
uniform float hue = 0.0;
uniform float shine = 1.6;
uniform float film = 0.5;
varying vec3 rp;
void vertex() {
	rp = CUSTOM0.xyz;
}
void fragment() {
	vec3 vn = FRONT_FACING ? NORMAL : -NORMAL;
	float px = max(length(dFdx(rp)), length(dFdy(rp)));
	float k = 1.0 - smoothstep(0.01, 0.05, px);
	float g = mix(0.5, gn(rp.yz * 13.0 + rp.x * 9.0) * 0.55 + gn(rp.xz * 31.0 - rp.y * 17.0) * 0.45, k);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, vn);
	vec3 r2 = cross(vn, dx);
	float det = dot(dx, r1);
	float h = g * 0.011 * k;
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * vn - gr);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = COLOR.rgb * COLOR.rgb;
	vec3 f = hole_pal(hue + nv * 0.8 + rp.y * 0.05 + TIME * 0.02);
	ALBEDO = c * tint * (0.6 + g * 0.8);
	ROUGHNESS = clamp(UV.x + (g - 0.5) * 0.2, 0.05, 1.0);
	SPECULAR = 0.55;
	EMISSION = f * f * pow(1.0 - nv, 3.0) * film + mix(c, c * f * 1.8, 0.4) * COLOR.a * shine * (0.75 + 0.25 * sin(TIME * 1.3 + rp.z * 0.8 + hue * 20.0));
}
