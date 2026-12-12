// Surfaces of the frontier buildings (scripts/frontier.gd), all from world position so boxes need no UVs:
//   mode 0  weathered boards, laid flat (walls)      mode 1  boards standing up (fences, doors)
//   mode 2  corrugated sheet metal, rust creeping in  mode 3  canvas and hide
//   mode 4  bark (palisade logs, posts)               mode 5  cast concrete, stained and cracked
//   mode 6  a tower's concrete face with its rows of empty windows   mode 7  oak bark   mode 8  brick
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform int mode = 0;
uniform vec3 base : source_color = vec3(0.52, 0.4, 0.28);
uniform vec3 alt : source_color = vec3(0.38, 0.29, 0.2);
uniform float rust = 0.5;
uniform bool two_sided = false;

varying vec3 wp;
varying vec3 wn;
varying float ly;
// (build 35) how hard the place has been used: a lived-in town 0.5, the open wastes and the ruins 1.0
// (a material's own setting, one material per level of wear: per-instance values ran out of room on phones)
uniform float wear_k = 0.8;

#include "res://scripts/noise.gdshaderinc"
// (build 28: a hash without sin(): sin of a big number falls apart on phones' GPUs, smearing the grain into blobs)
float hash(vec2 p) { return nz_hash1(p); }
// (build 35: gradient noise in place of the value noise whose grid showed in every rust patch and stain)
float vn(vec2 p) { return gn(p); }
float fbm(vec2 p) { return gfbm(p, gfx_oct(2)); }

void vertex() {
	// world position, kept small (wrapped to the node's own 64 m tile) so the patterns keep their detail far out
	// in the valley on a phone's GPU as well
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - floor(MODEL_MATRIX[3].xyz / 64.0) * 64.0;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ly = VERTEX.y;
}

void fragment() {
	vec3 an = abs(wn);
	vec2 uv;
	vec3 ax;      // the world direction uv.x runs along
	if (an.y > 0.6) { uv = wp.xz; ax = vec3(1, 0, 0); }
	else if (an.x > an.z) { uv = vec2(wp.z, wp.y); ax = vec3(0, 0, 1); }
	else { uv = vec2(wp.x, wp.y); ax = vec3(1, 0, 0); }
	vec3 col = base;
	// (build 34) how much wall one pixel covers: fine detail (the grain, the corrugations, the canvas weave, nail
	// heads) fades to its average as it gets smaller than a pixel, instead of shimmering and crawling as you move
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	float fine = 1.0 - smoothstep(0.006, 0.02, px);
	float mid = 1.0 - smoothstep(0.02, 0.07, px);
	float rough = 0.88;
	float metal = 0.0;
	vec3 nw = wn;
	if (mode == 0 || mode == 1) {
		vec2 p = mode == 0 ? uv : uv.yx;
		float w = 0.21;
		float row = floor(p.y / w);
		float f = fract(p.y / w);
		float off = hash(vec2(row, 3.1)) * 9.0;
		float seg = floor((p.x + off) / 2.6);
		float id = hash(vec2(row, seg));
		col = mix(base, alt, id) * (0.85 + hash(vec2(seg, row * 1.3)) * 0.25);
		float grain = mix(0.5, vn(vec2((p.x + off) * 1.2, p.y * 34.0 + id * 9.0)), fine);
		col *= 0.78 + grain * 0.4;
		float gw = 0.07 + px / w * 1.5;
		float gap = smoothstep(0.0, gw, f) * smoothstep(1.0, 1.0 - gw, f);
		float jx = fract((p.x + off) / 2.6);
		float jw = 0.008 + px / 2.6 * 1.5;
		float joint = smoothstep(0.0, jw, jx) * smoothstep(1.0, 1.0 - jw, jx);
		col *= mix(mix(0.82, 0.3, mid), 1.0, gap * joint);
		// nail heads at the board ends
		vec2 nl = vec2(jx * 2.6, f * w);
		float nail = 1.0 - smoothstep(0.012, 0.02, length(nl - vec2(0.07, w * 0.5)));
		col = mix(col, vec3(0.16, 0.12, 0.1), nail * 0.8 * fine);
		// sun-bleached grey in blotches
		float bl = fbm(uv * 0.45);
		col = mix(col, vec3(dot(col, vec3(0.3, 0.4, 0.3))) * 1.15, smoothstep(0.35, 0.8, bl) * 0.55);
		nw = normalize(wn + (mode == 0 ? vec3(0, 1, 0) : ax) * (1.0 - gap) * 0.35 * mid);
	} else if (mode == 2) {
		float k = uv.x * 6.2831 / 0.13;
		// rust: patches that run down the sheet in streaks from the top and the seams (rain carries it), pitted
		// at their edges, darker where it's thick, over galvanised sheet that's dulled and mottled
		vec2 wq = vec2(uv.x * 1.1, uv.y * 0.45) + 3.0;
		wq += vec2(gn(uv * 0.7 + 1.3), gn(uv * 0.7 + 8.1)) * 0.9 - 0.45;
		float r = gfbm(wq, gfx_oct_px(3, px, 1.1));
		float streak = vn(vec2(uv.x * 7.0, uv.y * 0.25)) * 0.6 + vn(vec2(uv.x * 19.0, uv.y * 0.6)) * 0.4;
		float pit = mix(0.5, vn(uv * 23.0), fine);
		float rv = r * 0.62 + streak * 0.42 + (pit - 0.5) * 0.12;
		float rw = smoothstep(0.74 - rust * 0.3, 0.84 - rust * 0.28, rv);
		float deep = smoothstep(0.86 - rust * 0.28, 1.02 - rust * 0.28, rv);
		float mott = vn(uv * 3.1) * 0.6 + vn(uv * 11.0) * 0.4;
		float corr = 1.0 - smoothstep(0.012, 0.035, px);
		col = base * (0.8 + mott * 0.22) * (0.88 + sin(k) * 0.08 * corr);
		vec3 rc = mix(vec3(0.55, 0.3, 0.13), vec3(0.36, 0.17, 0.08), deep) * (0.85 + pit * 0.3);
		col = mix(col, rc, rw);
		metal = mix(0.55, 0.0, rw);
		rough = mix(0.45, 0.95, rw);
		// panel overlaps every 0.9 m
		float pj = fract(uv.x / 0.9);
		col *= mix(mix(0.85, 0.55, mid), 1.0, smoothstep(0.0, 0.02 + px / 0.9 * 1.5, pj));
		nw = normalize(wn + ax * cos(k) * 0.45 * corr);
	} else if (mode == 3) {
		// (build 41: the canvas was camouflage) a fine, even weave with faint watermarks and weathering, not blotches
		float n = fbm(uv * 6.0);
		col = base * (0.88 + n * 0.16);
		float stain = smoothstep(0.6, 0.85, fbm(uv * 0.7 + 7.0));
		col = mix(col, mix(base, alt, 0.5), stain * 0.25);
		float weave = sin(uv.x * 400.0) * sin(uv.y * 400.0) * 0.03 * (1.0 - smoothstep(0.002, 0.006, px));
		col += weave;
		rough = 0.95;
	} else if (mode == 4) {
		vec2 p = uv;
		float strip = vn(vec2(p.x * 9.0, p.y * 0.6));
		col = mix(alt, base, strip) * (0.8 + mix(0.5, vn(p * vec2(3.0, 12.0)), mid) * 0.3);
		rough = 0.95;
		nw = normalize(wn + ax * (strip - 0.5) * 0.5 * mid);
	} else if (mode == 5) {
		// (build 40: the floors and ceilings read as camouflage) on what faces up or down the mottling is gentle and
		// broad, the slabs have their joints, and the stains are fainter
		float upf = smoothstep(0.5, 0.9, abs(wn.y));
		float n = fbm(uv * mix(1.3, 0.45, upf));
		col = base * (mix(0.78, 0.86, upf) + n * mix(0.35, 0.16, upf));
		float stain = smoothstep(0.5, 0.85, fbm(vec2(uv.x * 1.5, uv.y * 0.25) + 11.0));
		col = mix(col, col * vec3(0.55, 0.5, 0.45), stain * mix(1.0, 0.35, upf));
		vec2 jf = abs(fract(wp.xz / 2.4) - 0.5);
		float joint = smoothstep(0.484, 0.494, max(jf.x, jf.y)) * (1.0 - smoothstep(0.01, 0.04, px));
		col *= 1.0 - joint * 0.28 * step(0.5, wn.y);
		float crack = smoothstep(0.008 + px * 0.5, 0.0, abs(vn(uv * 1.7) - 0.5)) * smoothstep(0.62, 0.74, vn(uv * 0.23 + 4.0));
		col *= 1.0 - crack * 0.3 * mid;
		rough = 0.95;
	}
	if (mode == 8) {
		// (build 51) brick in running bond: 23 by 7.5 cm faces, each half a brick over from the course under it, the
		// mortar recessed and pale, every brick its own shade of fired clay, soot and lime bloom in patches. On a
		// face pointing up or down (a sill, a chimney top) the courses run across it the same way.
		vec2 p = vec2(uv.x / 0.24, uv.y / 0.085);
		float row = floor(p.y);
		p.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(p);
		vec2 f = fract(p);
		float mortar = max(1.0 - smoothstep(0.0, 0.06, min(f.x, 1.0 - f.x)), 1.0 - smoothstep(0.0, 0.14, min(f.y, 1.0 - f.y)));
		mortar *= mid;
		float h = hash(id);
		vec3 bc = mix(base * 0.78, base * 1.18, h);
		bc = mix(bc, base * vec3(0.7, 0.62, 0.58), step(0.86, hash(id + 5.0)) * 0.7);
		bc *= 0.9 + vn(uv * 9.0) * 0.2 * fine;
		col = mix(bc, alt * (0.85 + vn(uv * 20.0) * 0.15), mortar);
		float bloom = smoothstep(0.62, 0.86, fbm(uv * 0.6 + 21.0));
		col = mix(col, vec3(0.66, 0.62, 0.55), bloom * 0.3);
		rough = 0.93;
	}
	if (mode == 7) {
		// (build 49) old oak bark: deep, wavering furrows running up the wood, ridges split into plates across them,
		// lichen grey-green in patches, the furrows near black
		vec2 p = uv;
		float wav = vn(vec2(p.x * 1.1, p.y * 0.35)) * 1.6;
		float ridge = vn(vec2(p.x * 6.5 + wav, p.y * 0.55));
		float furrow = smoothstep(0.42, 0.62, ridge);
		float plate = smoothstep(0.35, 0.6, vn(vec2(p.x * 6.5 + wav, p.y * 2.6) + 3.0));
		col = mix(alt, base * (0.75 + plate * 0.35), mix(0.35, 1.0, furrow * mid + (1.0 - mid) * 0.6));
		float lich = smoothstep(0.58, 0.78, fbm(p * 0.8 + 13.0));
		col = mix(col, vec3(0.42, 0.45, 0.36), lich * furrow * 0.55);
		rough = 0.97;
		nw = normalize(wn + ax * (ridge - 0.5) * 0.9 * mid);
	}
	if (mode == 6) {
		float n = fbm(uv * 0.9);
		col = base * (0.8 + n * 0.3);
		float stain = smoothstep(0.5, 0.85, fbm(vec2(uv.x * 1.2, uv.y * 0.2) + 5.0));
		col = mix(col, col * vec3(0.5, 0.46, 0.42), stain);
		if (an.y < 0.6) {
			vec2 cell = vec2(uv.x / 2.6, (uv.y - 0.9) / 3.4);
			vec2 f = fract(cell);
			vec2 id = floor(cell);
			float win = step(0.22, f.x) * step(f.x, 0.78) * step(0.18, f.y) * step(f.y, 0.7);
			float lost = hash(id + 3.0);
			vec3 wc = mix(vec3(0.03, 0.03, 0.035), vec3(0.12, 0.13, 0.13), step(0.8, lost));
			col = mix(col, wc, win);
			// soot licking up above the burnt-out ones
			col *= 1.0 - (1.0 - win) * step(0.85, hash(id + 9.0)) * smoothstep(0.7, 1.0, f.y) * 0.5;
			nw = normalize(wn - vec3(0.0, 0.0, 0.0) * win);
			rough = mix(0.95, 0.35, win * step(0.8, lost));
		}
	}
	// (build 35) the weather on everything, by how hard the place has been used: dirt splashed up the bottom of
	// every wall and post (higher in patches), streaks run down from the tops, dust settled on whatever faces the sky
	float wk = clamp(wear_k, 0.0, 1.2);
	if (mode != 6) {
		float splash = 1.0 - smoothstep(0.0, 0.35 + gn(uv * 1.3 + 4.0) * 0.55, ly);
		col = mix(col, col * vec3(0.62, 0.52, 0.42) + vec3(0.06, 0.045, 0.03), splash * (1.0 - an.y) * 0.75 * wk);
		float run = gfbm(vec2(uv.x * 5.0, uv.y * 0.35), gfx_oct_px(1, px, 5.0));
		col *= 1.0 - smoothstep(0.55, 0.85, run) * 0.22 * wk * (1.0 - an.y);
		// (build 40) dust in broad drifts a few metres across and a fine powder, not the dappling it was
		float dust = smoothstep(0.55, 0.95, wn.y) * (0.12 + 0.3 * smoothstep(0.3, 0.8, gfbm(wp.xz * 0.3 + 7.0, gfx_oct(1))));
		col = mix(col, vec3(0.58, 0.5, 0.4), dust * 0.6 * wk);
		rough = mix(rough, 0.95, dust * wk);
		metal *= 1.0 - dust * wk;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	vec3 vn_ = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = (two_sided && !FRONT_FACING) ? -vn_ : vn_;
}
