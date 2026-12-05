// Build 35: the noise every procedural surface is made of, shared. The old value noise (a random number at each
// grid corner, blended) showed its grid wherever it was cut by a threshold: rust and grime came out as blocky,
// stair-stepped patches, the "low-res" look of the walls whatever the graphics setting. This is gradient noise
// (smooth, no grid in its contours), with a hash that uses no sin() (sin of a big number breaks down on phones'
// GPUs), and fractal sums whose octaves are each turned so no axis shows. The Graphics setting chooses how many
// octaves are summed (gfx_detail: 0 Low .. 3 Ultra), so High and Ultra get finer detail for a few more instructions.

global uniform float gfx_detail;

vec2 nz_hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy) * 2.0 - 1.0;
}
float nz_hash1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
// gradient noise, 0..1
float gn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(nz_hash2(i), f);
	float b = dot(nz_hash2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(nz_hash2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(nz_hash2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.75 + 0.5;
}
// a fractal sum of n octaves (n from 1 to 6), 0..1
float gfbm(vec2 p, int n) {
	float s = 0.0;
	float a = 0.5;
	float t = 0.0;
	mat2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 6; i++) {
		if (i >= n) break;
		s += gn(p) * a;
		t += a;
		p = r * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s / t;
}
// how many octaves the setting allows on top of the 'base' a surface needs
int gfx_oct(int b0) {
	return b0 + int(clamp(gfx_detail, 0.0, 3.0));
}
// the same with the far-off octaves dropped as they'd shrink under a pixel (px: metres per pixel; f0: the first
// octave's frequency in cycles per metre)
int gfx_oct_px(int b0, float px, float f0) {
	int n = gfx_oct(b0);
	float lim = log2(max(0.0001, 0.5 / (px * f0))) + 1.0;
	return int(clamp(min(float(n), lim), 1.0, 6.0));
}
