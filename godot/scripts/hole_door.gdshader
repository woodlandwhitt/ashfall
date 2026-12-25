shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Build 111: what's on the other side of a door in the Hole: some other place, seen through it as through a window
#include "res://scripts/noise.gdshaderinc"
uniform vec3 top = vec3(0.1, 0.3, 0.7);
uniform vec3 low = vec3(0.8, 0.7, 0.5);
uniform vec3 land = vec3(0.3, 0.2, 0.1);
uniform vec3 sun_c = vec3(1.0, 0.8, 0.5);
uniform vec3 sun_d = vec3(0.2, 0.3, -0.9);
uniform float stars = 0.0;
uniform float sea = 0.0;
uniform float flash = 0.0;
varying vec3 lv;
varying vec2 at;
void vertex() {
	vec3 c = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	lv = VERTEX - c;
	at = UV;
}
void fragment() {
	vec3 d = normalize(lv);
	d.z = -abs(d.z);
	vec3 s = normalize(sun_d);
	vec3 c = mix(low, top, pow(clamp(d.y, 0.0, 1.0), 0.55));
	vec2 q = d.xy / max(0.08, -d.z);
	float cl = gfbm(vec2(q.x * 2.0 + TIME * 0.01, q.y * 5.0) + 3.0, 5);
	c = mix(c, low * 1.1, smoothstep(0.52, 0.75, cl) * 0.55 * (1.0 - stars));
	float m = dot(d, s);
	c += sun_c * (smoothstep(0.9975, 0.9985, m) * 1.6 + pow(max(m, 0.0), 60.0) * 0.5);
	vec2 cell = floor(q * 26.0);
	c += stars * smoothstep(0.2, 0.0, length(fract(q * 26.0) - 0.5 - nz_hash2(cell) * 0.3)) * step(0.55, nz_hash1(cell));
	// hills, or a line of roofs, then the ground running away to them
	float ridge = 0.02 + gfbm(vec2(q.x * 1.3 + 5.0, 1.0), 4) * 0.2 * (1.0 - sea);
	c = mix(c, mix(land * 0.6, low, 0.45), smoothstep(0.004, -0.004, d.y - ridge * 0.7));
	if (d.y < 0.0) {
		vec2 g = d.xz / -d.y;
		float n = mix(gfbm(g * 1.1, 5), gn(vec2(g.x * 1.2, g.y * 3.0 + TIME * 0.8)) * 0.8, sea);
		vec3 gc = land * (0.35 + n * 1.2);
		gc += sun_c * sea * pow(max(0.0, 1.0 - abs(d.x - s.x / -s.z * -d.z) * 6.0), 2.0) * step(0.55, n) * 0.8;
		c = mix(gc, low, smoothstep(5.0, 40.0, length(g)));
	}
	// the edge of it isn't quite there
	vec2 e = min(at, 1.0 - at);
	float rim = exp(-min(e.x * 1.2, e.y * 2.5) * 22.0);
	ALBEDO = c + vec3(0.5, 0.9, 1.0) * rim * (0.35 + 0.25 * sin(TIME * 3.0 + at.y * 20.0)) + flash;
}
