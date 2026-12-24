// Surfaces of the frontier buildings (scripts/frontier.gd), all from world position so boxes need no UVs.
// (build 105) real ones now: 'lay' is a scanned surface (scripts/surf.gdshaderinc), 'size' how many metres of wall one
// picture of it covers, 'base' the colour it's painted and 'tintk' how far that colour goes over the scan's own.
//   mode 0  as it comes     mode 1  turned a quarter (boards that should stand)    mode 2  sheet metal: the paint takes
//   the colour, the rust stays rust     mode 6  a tower's concrete face with its rows of empty windows
shader_type spatial;
render_mode cull_back;

uniform int mode = 0;
uniform int lay = 5;
uniform float size = 2.0;
uniform float tintk = 0.6;
uniform float bump = 1.0;
uniform float shine = 0.35;
uniform float metalk = 0.0;
uniform vec3 base : source_color = vec3(0.52, 0.4, 0.28);
uniform vec3 alt : source_color = vec3(0.38, 0.29, 0.2);
uniform float rust = 0.5;
uniform bool two_sided = false;
uniform bool whole = false;      // (build 108) one sheet from end to end: a shipping container's side

varying vec3 wp;
varying vec3 wn;
varying float ly;
// (build 35) how hard the place has been used: a lived-in town 0.5, the open wastes and the ruins 1.0
// (a material's own setting, one material per level of wear: per-instance values ran out of room on phones)
uniform float wear_k = 0.8;

#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/surf.gdshaderinc"
#include "res://scripts/panel.gdshaderinc"

void vertex() {
	// world position, kept small (wrapped to the node's own 64 m tile) so the patterns keep their detail far out
	// in the valley on a phone's GPU as well
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - floor(MODEL_MATRIX[3].xyz / 64.0) * 64.0;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ly = VERTEX.y;
}

void fragment() {
	vec2 uv;
	vec3 ax;
	vec3 bx;
	surf_axes(wp, wn, uv, ax, bx);
	float flat_ = smoothstep(0.6, 0.8, abs(wn.y));
	vec3 nw;
	float rough;
	vec3 col;
	float metal = metalk;
	// slow light and dark across the whole wall, so the picture's repeats don't show from across the street
	float mac = gfbm(uv * 0.21 + 3.0, 2);
	int sl = lay;
	float sz = size;
	// boards you walk on aren't the boards of a wall: planed, close-laid, worn pale down the middle
	if (sl == 0 && wn.y > 0.8) { sl = 11; sz = 2.4; }
	if (mode == 1) {
		col = surf(sl, vec2(uv.y, uv.x) / sz, wn, bx, ax, bump, nw, rough);
	} else {
		col = surf(sl, uv / sz, wn, ax, bx, bump, nw, rough);
	}
	if (mode == 2) {
		// the scan's rust, more of it or less (rust), over its paint in this wall's colour
		float rs = smoothstep(0.03, 0.12, col.r - col.b);
		float keep = smoothstep(0.0, 0.25, rust + (mac - 0.5) * 1.1);
		vec3 bare = base * (0.72 + 0.4 * smoothstep(0.1, 0.5, col.g)) ;
		vec3 paint = mix(bare, base * col.g / 0.36, 1.0 - rs);
		col = mix(paint, mix(vec3(dot(col, vec3(0.333))), col, 0.72) * vec3(0.62, 0.55, 0.52), rs * keep);
		metal = mix(0.45, 0.0, rs * keep);
		rough = mix(0.42, 0.92, rs * keep);
	} else {
		col = surf_tint(col, sl, base, tintk);
	}
	// (build 108) the sheets it's made of, or the pours
	if (!whole && (mode == 2 || sl == 5 || sl == 8)) { col = put_up(sl, uv, wn, ax, bx, col, smoothstep(0.004, 0.016, length(fwidth(wp))), clamp(wear_k, 0.0, 1.0), nw, rough); }
	// overhead nothing's been knocked or rained on: a ceiling keeps its stains and loses its scars
	if (wn.y < -0.7 && mode != 2) { col = mix(col, mix(WALL_MEAN[sl], base, 0.7), 0.6); }
	col *= 0.74 + mac * 0.52;
	if (mode == 6 && abs(wn.y) < 0.6) {
		vec2 cell = vec2(uv.x / 2.6, (uv.y - 0.9) / 3.4);
		vec2 f = fract(cell);
		vec2 id = floor(cell);
		float win = step(0.22, f.x) * step(f.x, 0.78) * step(0.18, f.y) * step(f.y, 0.7);
		float lost = nz_hash1(id + 3.0);
		vec3 wc = mix(vec3(0.03, 0.03, 0.035), vec3(0.12, 0.13, 0.13), step(0.8, lost));
		// the reveal: the wall is thick, so the top and one side of the hole are in shade before the dark starts
		float rev = step(0.25, f.x) * step(f.y, 0.665);
		col = mix(col, mix(col * 0.35, wc, rev), win);
		// soot licking up above the burnt-out ones
		col *= 1.0 - (1.0 - win) * step(0.85, nz_hash1(id + 9.0)) * smoothstep(0.7, 1.0, f.y) * 0.5;
		nw = normalize(mix(nw, wn, win));
		rough = mix(rough, 0.3, win * step(0.8, lost));
	}
	// (build 35) the weather on everything, by how hard the place has been used: dirt splashed up the bottom of
	// every wall and post (higher in patches), streaks run down from the tops, dust settled on whatever faces the sky
	float wk = clamp(wear_k, 0.0, 1.2);
	float splash = 1.0 - smoothstep(0.0, 0.25 + mac * 0.7, ly);
	col = mix(col, col * vec3(0.55, 0.47, 0.39) + vec3(0.03, 0.022, 0.014), splash * (1.0 - flat_) * 0.7 * wk);
	float dust = smoothstep(0.55, 0.95, wn.y) * smoothstep(0.35, 0.75, mac + (1.0 - col.g) * 0.12) * 0.42 * wk;
	col = mix(col, vec3(0.36, 0.3, 0.23), dust);
	rough = mix(rough, 0.95, dust);
	metal *= 1.0 - dust;
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.3, 1.0);
	SPECULAR = shine;
	METALLIC = metal;
	vec3 vn_ = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = (two_sided && !FRONT_FACING) ? -vn_ : vn_;
}
