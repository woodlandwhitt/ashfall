shader_type spatial;
render_mode unshaded, shadows_disabled;
// Build 111: the Ferryman of Wet Static's face: a dead channel, running down, and sometimes nearly somebody
#include "res://scripts/noise.gdshaderinc"
varying vec3 ln;
void vertex() {
	ln = NORMAL;
}
void fragment() {
	vec2 p = ln.xy * vec2(1.0, 1.15);
	float t = floor(TIME * 24.0);
	float run = gn(vec2(p.x * 7.0, 2.0)) * 0.25 + 0.06;
	vec2 q = vec2(p.x + sin(p.y * 30.0 + TIME * 3.0) * 0.012, p.y + TIME * run);
	float s = nz_hash1(floor(q * vec2(64.0, 52.0)) + t * vec2(3.0, 7.0));
	float line = 0.65 + 0.35 * sin(p.y * 150.0);
	float roll = smoothstep(0.12, 0.0, abs(fract(p.y * 0.5 - TIME * 0.21) - 0.5));
	// two eyes and a mouth, now and then
	float seen = smoothstep(0.35, 0.9, sin(TIME * 0.7) * 0.6 + sin(TIME * 1.9) * 0.4);
	float fc = min(length((p - vec2(0.3, 0.2)) * vec2(1.0, 1.5)), length((p - vec2(-0.3, 0.2)) * vec2(1.0, 1.5)));
	float k = smoothstep(0.17, 0.11, fc) + smoothstep(0.1, 0.05, length((p - vec2(0.0, -0.42)) * vec2(0.32, 1.0)));
	float l = mix(s, s * 0.12, clamp(k, 0.0, 1.0) * (0.35 + 0.65 * seen)) * line + roll * 0.4;
	float edge = smoothstep(1.02, 0.7, length(p));
	ALBEDO = vec3(0.55, 0.95, 1.0) * l * edge * 1.5;
}
