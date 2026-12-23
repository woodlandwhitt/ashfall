// Build 105: the ground's twelve scanned surfaces (tools/tex/scans.py), read by terrain.gdshader and roads.gdshader:
//   0 stony earth  1 cracked mud  2 trodden dirt  3 sand  4 gravel and stones  5 rock  6 bedded sandstone
//   7 road, cracked  8 road gravel  9 dry turf  10 pine litter  11 rubble
// colour, with the surface's height in its alpha; slope in red and green, roughness in blue
global uniform sampler2DArray scan_ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2DArray scan_gn : filter_linear_mipmap, repeat_enable;
#include "res://scripts/surf_means.gdshaderinc"

// what the pixel is so far: colour, the way it leans, height, roughness
struct Ground { vec3 col; vec3 lean; float h; float ro; };

// lay a surface over it, as much as w says: the higher parts of either show through first, so stones stand up out of
// the sand and sand fills the cracks, instead of one picture fading into another. ax, bx: which ways the picture's
// across and up run in the world. dx, dy: how far its place moves from one pixel to the next (worked out once, outside,
// so a surface is only read where it shows)
void ground_lay(inout Ground g, float sl, vec2 uv, vec2 dx, vec2 dy, vec3 ax, vec3 bx, float w, vec3 tone, float bump) {
	if (w <= 0.004) return;
	vec4 c = textureGrad(scan_ga, vec3(uv, sl), dx, dy);
	float k = clamp((w * 2.0 - 1.0) * 1.35 + (c.a - g.h) * 0.75 * (1.0 - abs(w * 2.0 - 1.0)) + 0.5, 0.0, 1.0);
	k = w >= 0.996 ? 1.0 : k;
	if (k <= 0.0) return;
	vec3 n = textureGrad(scan_gn, vec3(uv, sl), dx, dy).rgb;
	vec2 s = (n.rg * 2.0 - 1.0) * bump;
	g.col = mix(g.col, c.rgb * tone, k);
	g.lean = mix(g.lean, ax * s.x + bx * s.y, k);
	g.h = mix(g.h, c.a, k);
	g.ro = mix(g.ro, n.b, k);
}
