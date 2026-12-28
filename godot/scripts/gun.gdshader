shader_type spatial;
render_mode specular_schlick_ggx;
// Build 106: guns. What each part is made of (scripts/gun_paint.gd): blued and bare steel, brass, oiled wood, moulded
// polymer, rubber, paint over steel. Scans for the grain of each (tools/tex/gun.py). Where the mesh has been through
// GunBevel, each pixel knows how far it is from the edges of its own face and which way the next face looks: edges are
// turned over a millimetre or so, as anything machined is, they catch the light, and the finish is rubbed off them.
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D t_d : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform bool use_tex = false;
uniform bool sorted = false;   // which of steel or wood it is, by the colour in tex
uniform int kind = 0;         // 0 steel  1 wood  2 polymer  3 rubber  4 brass  5 paint  6 glass
uniform vec3 col = vec3(0.1); // as light
uniform float rust = 0.0;
uniform float shine = 0.5;
uniform float wear = 0.5;
uniform vec3 fwd = vec3(0.0, 0.0, 1.0);
uniform bool bev = false;
uniform vec3 grip_at = vec3(0.0);
uniform float grip_r = 0.0;   // over 0: chequering this far round it, metres
varying vec3 lp;
varying vec3 ln;
varying vec3 ed;
varying flat vec4 e0;
varying flat vec4 e1;
varying flat vec4 e2;
varying flat float mscale;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	mscale = length(MODEL_MATRIX[1].xyz);
	ed = CUSTOM0.xyz;
	e0 = CUSTOM1;
	e1 = CUSTOM2;
	e2 = CUSTOM3;
}
void fragment() {
	vec3 p = lp * mscale;
	vec3 n = normalize(ln);
	vec3 n0 = n;
	// ---- the edges
	float edge = 0.0;
	float cav = 0.0;
	if (bev) {
		vec3 d = ed * mscale;
		float px = max(length(dFdx(p)), length(dFdy(p)));
		float r = max(0.0011, px * 1.3);
		float soft = 0.0011 / r;         // (far off, the turn's thinner than a pixel: only its brightness is left)
		vec3 w = clamp(1.0 - d / r, 0.0, 1.0) * vec3(abs(e0.w), abs(e1.w), abs(e2.w));
		w = w * w * (3.0 - 2.0 * w);
		n = normalize(n + ((e0.xyz - n) * w.x + (e1.xyz - n) * w.y + (e2.xyz - n) * w.z) * sqrt(soft));
		vec3 wv = clamp(1.0 - d / max(0.0022, px * 1.5), 0.0, 1.0);
		edge = max(max(wv.x * max(e0.w, 0.0), wv.y * max(e1.w, 0.0)), wv.z * max(e2.w, 0.0)) * mix(0.4, 1.0, soft);
		vec3 cv = clamp(1.0 - d / 0.004, 0.0, 1.0);
		cav = max(max(cv.x * max(-e0.w, 0.0), cv.y * max(-e1.w, 0.0)), cv.z * max(-e2.w, 0.0));
	}
	// ---- along the gun and round it
	vec3 a = abs(n0);
	vec3 sidev = abs(dot(n0, fwd)) > 0.75 ? vec3(fwd.y, fwd.z, fwd.x) : fwd;
	vec3 across = normalize(cross(n0, sidev) + vec3(1e-5));
	vec2 uv = vec2(dot(p, sidev), dot(p, across));
	vec2 wuv = uv / vec2(0.34, 0.2) + n0.yz * 0.37;
	vec2 suv = uv / 0.15 + n0.xy * 0.41;
	vec4 da = texture(t_d, suv);
	vec4 sm = texture(t_d, uv.yx / 0.42 + 0.3);
	float grain = da.b;
	float scr = da.g;
	float smear = sm.a;
	float g = gfbm(uv * 60.0 + n0.xy * 9.0, 2);
	vec4 nt = texture(t_n, suv);
	vec2 sl = (nt.ba - 0.5) * 2.0;
	vec3 c = col;
	int kd = kind;
	if (use_tex) {
		vec3 t = texture(tex, UV).rgb;
		float l = dot(t, vec3(0.3, 0.59, 0.11));
		float sat = (max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b))) / max(0.02, max(t.r, max(t.g, t.b)));
		float bright = smoothstep(0.35, 0.6, sat);
		kd = bright > 0.5 ? 5 : (l < 0.12 ? 2 : 0);
		c = bright > 0.5 ? col * (0.7 + l * 1.3) : vec3(0.015) + l * vec3(0.3, 0.3, 0.31);
	}
	if (sorted) {
		vec3 t = texture(tex, UV).rgb;
		bool warm = t.r > t.b * 1.3;
		kd = warm ? 1 : 0;
		c = warm ? vec3(0.2, 0.105, 0.048) : vec3(0.115, 0.11, 0.106);
	}
	float ro = 0.4;
	float me = 0.0;
	float k = 0.35;
	// (rubbed in patches: hard where it's been handled and holstered, hardly at all along the rest)
	float g2 = gfbm(uv * 23.0 + n0.zx * 5.0 + 3.0, 2);
	float rubbed = smoothstep(0.3, 0.85, edge * smoothstep(0.4 - wear * 0.2, 0.8 - wear * 0.12, g2 * 0.75 + smear * 0.3) * (0.5 + 0.9 * grain));
	if (kd == 0 || kd == 4) {
		me = 0.92;
		vec3 bare = kd == 4 ? c * 1.25 : max(vec3(0.27, 0.262, 0.25), c * 1.15);
		c *= 0.78 + grain * 0.3 + smear * 0.14;
		ro = mix(0.52, 0.3, shine) + (grain - 0.5) * 0.18 + (smear - 0.5) * 0.24;
		// scratched through, and worn bright along the edges and wherever a holster rubs
		float worn = max(rubbed, scr * wear * 0.9);
		c = mix(c, bare, worn * 0.7);
		ro = mix(ro, 0.3, worn * 0.7);
		float ru = smoothstep(1.02 - rust, 1.12 - rust * 0.62, g * 0.6 + smear * 0.35 + cav * 0.3 + (0.5 - grain) * 0.4);
		ru *= step(0.001, rust) * (1.0 - rubbed * 0.8);
		c = mix(c, mix(vec3(0.13, 0.045, 0.016), vec3(0.24, 0.09, 0.03), grain), ru);
		me *= 1.0 - ru * 0.95;
		ro = mix(ro, 0.92, ru);
		k = 0.22 + ru * 0.6;
	} else if (kd == 1) {
		// stock wood: the figure of it under oil, dark where hands have been, dented and pale on its edges
		float f = texture(t_d, wuv).r;
		vec2 ws = (texture(t_n, wuv).rg - 0.5) * 2.0;
		c *= mix(0.3, 1.75, smoothstep(0.12, 0.92, f));
		c *= mix(vec3(1.0), vec3(0.62, 0.52, 0.45), smoothstep(0.45, 0.8, smear) * 0.7);
		c = mix(c, (sorted ? vec3(0.2, 0.105, 0.048) : col) * vec3(2.3, 2.1, 1.9) + 0.02, max(rubbed * 0.55, scr * wear * 0.4));
		ro = 0.42 + (1.0 - f) * 0.18 + rubbed * 0.25 - shine * 0.08;
		sl = ws;
		k = 0.4;
	} else if (kd == 2 || kd == 3) {
		c *= 0.85 + grain * 0.35;
		c = mix(c, c * 2.6 + 0.012, max(rubbed * 0.6, scr * wear * 0.5));
		c = mix(c, vec3(0.1, 0.082, 0.062), smoothstep(0.55, 0.85, g) * 0.16);
		ro = (kd == 3 ? 0.82 : 0.6) + (grain - 0.5) * 0.25 - smoothstep(0.55, 0.8, smear) * 0.14;
		k = 0.65;
	} else if (kd == 5) {
		c *= 0.82 + grain * 0.2 + smear * 0.16;
		ro = 0.62 + (grain - 0.5) * 0.2 - shine * 0.15;
		float chip = max(rubbed, smoothstep(0.62, 0.7, g * 0.7 + smear * 0.3 + edge * 0.35) * wear);
		chip = max(chip, scr * wear);
		c = mix(c, vec3(0.2, 0.195, 0.186), chip * 0.85);
		me = chip * 0.85;
		ro = mix(ro, 0.4, chip);
		float ru = rust * smoothstep(0.55, 0.75, g + cav * 0.3);
		c = mix(c, vec3(0.16, 0.06, 0.022), ru * 0.8);
		me *= 1.0 - ru;
		k = 0.3;
	} else {
		ro = 0.08;
		me = 0.0;
		k = 0.0;
	}
	// ---- chequering cut into the grip: little diamonds, flattened and shiny where the palm sits
	if (grip_r > 0.0 && (kd == 1 || kd == 2 || kd == 3)) {
		float gd = length((lp - grip_at) * mscale);
		float inside = smoothstep(grip_r, grip_r - 0.004, gd) * smoothstep(0.75, 0.6, abs(dot(n0, fwd)));
		if (inside > 0.0) {
			vec2 q = mat2(vec2(0.866, 0.5), vec2(-0.866, 0.5)) * uv / 0.0017;
			vec2 f = fract(q) - 0.5;
			float fade = 1.0 - smoothstep(0.25, 0.7, max(fwidth(q.x), fwidth(q.y)));
			vec2 s = sign(f) * smoothstep(0.12, 0.3, abs(f));
			sl = mix(sl, mat2(vec2(0.866, -0.866), vec2(0.5, 0.5)) * s * 0.9, inside * fade);
			float groove = smoothstep(0.34, 0.5, max(abs(f.x), abs(f.y)));
			c *= mix(1.0, 0.45, groove * inside * fade) * mix(1.0, 0.82, inside);
			k = mix(k, 0.8, inside * fade);
		}
	}
	// dirt packed into the corners
	c = mix(c, vec3(0.022, 0.018, 0.014), cav * 0.75);
	me *= 1.0 - cav * 0.7;
	ro = mix(ro, 0.9, cav * 0.7);
	n = normalize(n + (sidev * sl.x + across * sl.y) * k);
	// The finish palette is linear. GLES compatibility shades in sRGB.
	ALBEDO = OUTPUT_IS_SRGB ? max(1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, vec3(0.0)) : c;
	METALLIC = me;
	ROUGHNESS = clamp(ro, 0.16, 1.0);
	SPECULAR = kd == 3 ? 0.25 : 0.45;
	AO = 1.0 - cav * 0.6;
	AO_LIGHT_AFFECT = 0.5;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
}
