// Build 105: real surfaces. The walls, floors, roofs and props wear pictures of real ones (Poly Haven and ambientCG
// scans, see tools/tex/scans.py), each with its colour, its slope and its roughness, in place of boards, bricks and
// rust worked out from noise. One array holds all twenty, so everything still shares its materials, and two looks at it
// replace the five to fifteen looks at noise a wall's pixel took.
//   0 boards  1 boards on end  2 profiled sheet  3 canvas  4 bark  5 cast concrete  6 concrete floor  7 broken plaster
//   8 brick  9 worn paint  10 rust  11 wooden floor  12 dressed stone  13 white tiles  14 shingles  15 painted boards
//   16 painted plaster  17 wallpaper  18 tread plate  19 floor tiles
global uniform sampler2DArray scan_wa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2DArray scan_wn : filter_linear_mipmap, repeat_enable;
#include "res://scripts/surf_means.gdshaderinc"

// where on its surface a point is, from the world: across (ax) and up (bx) whichever way it faces mostly
void surf_axes(vec3 p, vec3 n, out vec2 uv, out vec3 ax, out vec3 bx) {
	vec3 a = abs(n);
	if (a.y > 0.707) { uv = p.xz; ax = vec3(1.0, 0.0, 0.0); bx = vec3(0.0, 0.0, 1.0); }
	else if (a.x > a.z) { uv = vec2(p.z, p.y); ax = vec3(0.0, 0.0, 1.0); bx = vec3(0.0, 1.0, 0.0); }
	else { uv = vec2(p.x, p.y); ax = vec3(1.0, 0.0, 0.0); bx = vec3(0.0, 1.0, 0.0); }
}
// surface 'sl' at uv (metres / its size already), its colour, and its slope as a turned normal; ro its roughness
vec3 surf(int sl, vec2 uv, vec3 n, vec3 ax, vec3 bx, float slope, out vec3 nw, out float ro) {
	vec3 q = vec3(uv.x, -uv.y, float(sl));
	vec3 nr = texture(scan_wn, q).rgb;
	vec2 s = nr.rg * 2.0 - 1.0;
	nw = normalize(n + (ax * s.x + bx * s.y) * slope);
	ro = nr.b;
	return texture(scan_wa, q).rgb;
}
// the picture coloured: k 0 its own colours, 1 its light and shade on the colour asked for
vec3 surf_tint(vec3 c, int sl, vec3 col, float k) {
	return c * mix(vec3(1.0), col / WALL_MEAN[sl], k);
}
