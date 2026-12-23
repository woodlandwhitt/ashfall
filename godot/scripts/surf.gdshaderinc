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
	vec3 c = texture(scan_wa, q).rgb;
	// (build 106) nose to a wall, its picture runs out of detail: its own grain again, five times finer, turned, over it
	vec2 dx = dFdx(q.xy);
	vec2 dy = dFdy(q.xy);
	float near = 1.0 - smoothstep(0.0004, 0.0016, max(dot(dx, dx), dot(dy, dy)) * 512.0);
	if (near > 0.01) {
		const mat2 T = mat2(vec2(4.1, 2.9), vec2(-2.9, 4.1));
		vec3 fq = vec3(T * q.xy, q.z);
		vec3 fc = textureGrad(scan_wa, fq, T * dx, T * dy).rgb;
		vec2 fs = textureGrad(scan_wn, fq, T * dx, T * dy).rg * 2.0 - 1.0;
		float l = dot(fc, vec3(0.333)) / dot(WALL_MEAN[sl], vec3(0.333));
		c *= mix(1.0, clamp(l, 0.45, 1.6), near * 0.5);
		s += fs * near * 0.55;
	}
	nw = normalize(n + (ax * s.x + bx * s.y) * slope);
	ro = nr.b;
	return c;
}
// the picture coloured: k 0 its own colours, 1 its light and shade on the colour asked for
vec3 surf_tint(vec3 c, int sl, vec3 col, float k) {
	return c * mix(vec3(1.0), col / WALL_MEAN[sl], k);
}

// (build 106) the shade that gathers where a room's walls meet its floor, its ceiling and each other: less of the room can
// be seen from there, so less light comes in. From the room's own size (room_light.gd); 1 outside it, or with none
global uniform vec3 room_lo;
global uniform vec3 room_hi;
float room_ao(vec3 w, vec3 n) {
	if (room_hi.x <= room_lo.x) return 1.0;
	vec3 d = min(w - room_lo, room_hi - w);
	if (min(d.x, min(d.y, d.z)) < -0.7) return 1.0;
	vec3 k = mix(vec3(0.42), vec3(1.0), smoothstep(vec3(-0.1), vec3(1.15, 0.95, 1.15), d));
	k = mix(vec3(1.0), k, smoothstep(vec3(-0.7), vec3(-0.12), d));     // (and out again past the wall: the next room, seen through a door)
	k = mix(k, vec3(1.0), smoothstep(0.35, 0.8, abs(n)));     // (not from the wall it's part of)
	return k.x * k.y * k.z;
}
