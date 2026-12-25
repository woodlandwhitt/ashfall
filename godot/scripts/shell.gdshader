shader_type spatial;
render_mode cull_back;
// Build 111: a scuttler's shell. It had been smooth and glossy as a teapot, and in the sun it was one: silver. Now it's horn:
// ribbed down the wing cases, pitted between the ribs, scuffed pale on the high places, with the valley's dust lying on its
// back and caked down its legs. COLOR: where on the animal this is, corner to corner
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 shell : source_color = vec4(0.17, 0.12, 0.085, 1.0);
uniform vec4 lichen : source_color = vec4(0.5, 0.45, 0.34, 1.0);
uniform float seed = 0.0;
varying vec3 rp;
varying vec3 wn;
void vertex() {
	rp = COLOR.rgb;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	float lum = dot(t, vec3(0.3, 0.59, 0.11));
	float green = clamp((t.g - max(t.r, t.b)) * 5.0, 0.0, 1.0);
	float back = smoothstep(0.42, 0.62, rp.y);
	float dry = green * smoothstep(0.6, 0.82, rp.y);
	float px = max(length(dFdx(rp)), length(dFdy(rp)));
	float near = 1.0 - smoothstep(0.004, 0.02, px);
	vec2 q = rp.xz + seed;
	float rib = abs(fract(rp.x * 15.0 + gn(q * 9.0) * 0.25) - 0.5) * 2.0;
	float pit = smoothstep(0.35, 0.6, gn(q * vec2(120.0, 90.0)));
	float mot = gfbm(vec2(rp.x + rp.y * 0.7, rp.z) * 6.0 + seed, 4);
	float h = (smoothstep(0.0, 0.55, rib) * 0.7 + pit * 0.3) * back + gn(rp.yz * 70.0 + rp.x * 30.0) * 0.35 * (1.0 - back);
	vec3 vn = NORMAL;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, vn);
	vec3 r2 = cross(vn, dx);
	float det = dot(dx, r1);
	float hh = h * 0.011 * near;
	vec3 gr = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	NORMAL = normalize(abs(det) * vn - gr);
	vec3 c = shell.rgb * (0.55 + lum * 0.9) * mix(vec3(0.55, 0.5, 0.48), vec3(1.5, 1.15, 0.85), smoothstep(0.35, 0.68, mot));
	c *= mix(1.0, 0.5 + 0.65 * h, near);
	c = mix(c, vec3(0.3, 0.21, 0.13), smoothstep(0.75, 0.98, h * mot * 1.7) * 0.45 * back);
	// the belly and the joints, paler
	c = mix(c, vec3(0.24, 0.17, 0.1) * (0.5 + lum), (1.0 - smoothstep(0.25, 0.45, rp.y)) * 0.4);
	float dust = smoothstep(0.35, 0.95, wn.y) * smoothstep(0.42, 0.66, gfbm(q * 7.0 + 4.0, 4)) * 0.6 + (1.0 - smoothstep(0.03, 0.22, rp.y)) * 0.55;
	dust *= 1.0 - 0.6 * h * near;
	c = mix(c, vec3(0.3, 0.235, 0.165), clamp(dust, 0.0, 0.85));
	c = mix(c, lichen.rgb * (0.5 + lum * 0.7), dry);
	ALBEDO = c;
	ROUGHNESS = clamp(0.5 + dust * 0.4 + dry * 0.4 - h * 0.08, 0.38, 1.0);
	SPECULAR = mix(0.32, 0.1, max(dust, dry));
}
