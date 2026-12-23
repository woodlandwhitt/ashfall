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
// (build 101, frame rate) read from a picture of it (tex/gnoise.png, tools/tex/gnoise.py: the same noise, worked out
// once, 128 cells a side and tiling) in place of being worked out: four hashes and a curve, some seventy sums, at
// every one of the ten to twenty places a wall's or the ground's pixel asks for it. Its smaller versions average it
// out as it shrinks under a pixel, so far-off walls and ground no longer crawl; half a step sharper than the
// hardware would choose, to keep the grain.
global uniform sampler2D gfx_noise : filter_linear_mipmap, repeat_enable;
float gn(vec2 p) {
	return texture(gfx_noise, p * (1.0 / 128.0), -0.5).r;
}
// value noise, 0..1, from the picture's second channel (the clouds, skin and cloth, water)
float vnz(vec2 p) {
	return texture(gfx_noise, p * (1.0 / 128.0), -0.5).a;
}
// a thin line wherever the noise crosses its middle, w wide (cracks, washes); gone where a line would be finer than a
// pixel, since the noise's own average is its middle and all the far ground would be crack
float gn_line(vec2 p, float w) {
	float fw = max(length(dFdx(p)), length(dFdy(p))) * 16.0;
	return smoothstep(w, 0.0, abs(gn(p) - 0.5)) * (1.0 - smoothstep(2.0, 8.0, fw));
}
// a fractal sum of octaves, 0..1: (build 101) all five of them in one look at a picture of the sum (tex/gfbm.png), where
// each was worked out on its own. The finest fade out as they shrink under a pixel, by the picture's smaller versions,
// so the count asked for (n) no longer matters: every graphics setting has the fine detail, for less than Low paid.
global uniform sampler2D gfx_fbm : filter_linear_mipmap, repeat_enable;
float gfbm(vec2 p, int n) {
	return texture(gfx_fbm, p * (1.0 / 16.0), -0.5).r;
}
// the same of value noise (the clouds)
float vfbm(vec2 p) {
	return texture(gfx_fbm, p * (1.0 / 16.0)).a;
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
