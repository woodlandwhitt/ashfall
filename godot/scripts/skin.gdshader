// A person's head (build 105, scripts/head_hd.gd): skin, lips, brows, stubble, the inside of the mouth, teeth, tongue
// and the eyes, one material and one draw. COLOR.r says which part a point is, COLOR.g how much of the sky it sees.
shader_type spatial;
render_mode cull_back;

uniform sampler2D t_m : filter_linear_mipmap_anisotropic, repeat_disable;   // blood, brows, beard, lips
uniform sampler2D t_n : filter_linear_mipmap, repeat_disable;               // the skin's grain; age's lines
uniform vec3 tone = vec3(0.4, 0.25, 0.17);       // as light, not sRGB
uniform vec3 hair : source_color = vec3(0.12, 0.08, 0.05);
uniform vec3 iris : source_color = vec3(0.3, 0.2, 0.1);
uniform float stubble = 0.0;
uniform float brow = 1.0;
uniform float age = 0.2;
uniform float lipc = 0.5;
uniform float dirt = 0.3;
uniform float rot = 0.0;       // a ghoul's: grey, waxy, raw where it has sloughed away
uniform sampler2D t_body : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_bn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;   // the body's own relief: knuckles, tendons
uniform vec3 body = vec3(0.0);       // over 0: the old body's own picture times this (hands)
uniform float lens = 0.0;             // over 0: your own arms, thinning away where they'd touch the eye
uniform float inset = 0.0;            // drawn in this far under the clothes
uniform vec2 gaze = vec2(0.0);
uniform float pupil = 0.4;
global uniform float gfx_detail;
global uniform sampler2D gfx_noise : filter_linear_mipmap, repeat_enable;

varying flat float part;
varying float wet;             // an eye: its shine is a pane of water's
varying float soft;            // how far light goes into it (skin 1, the rest 0)

float gn(vec2 p) { return texture(gfx_noise, p * (1.0 / 128.0)).r; }

void vertex() { part = body.r > 0.0 ? -1.0 : floor(COLOR.r * 8.0 + 0.5); VERTEX -= NORMAL * inset; }

void fragment() {
	if (lens > 0.0) {
		float dl = length(VERTEX);
		vec2 fc = floor(mod(FRAGCOORD.xy, 4.0));
		if ((dl - 0.04) / 0.05 < fract(fc.x * 0.5 + fc.y * 0.25 + 0.0625 + fc.x * fc.y * 0.125)) { discard; }
	}
	float ao = part < 0.0 ? 1.0 : clamp(COLOR.g, 0.0, 1.0);
	// (along the lids and lips the pieces are smaller than a pixel, and what's worked out across a pixel there is
	// nonsense: black specks round the eyes. Only used where it holds)
	if (!(dot(NORMAL, NORMAL) > 0.25)) { NORMAL = VIEW; }
	vec3 c;
	float ro = 0.5;
	float sp = 0.4;
	soft = 0.0;
	wet = 0.0;
	if (part < -0.5) {
		soft = 1.0;
		c = texture(t_body, UV).rgb * body;
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.74);
		// blood in the knuckles and between, freckles and dirt, the fine net of lines skin has
		float b1 = gn(UV * 90.0);
		float b2 = gn(UV * 700.0) * 0.55 + gn(UV * 1700.0 + 5.0) * 0.45;
		c *= mix(vec3(0.96, 0.87, 0.86), vec3(1.03, 1.02, 1.01), smoothstep(0.3, 0.7, b1));
		c *= 0.86 + b2 * 0.28;
		c = mix(c, c * vec3(0.5, 0.44, 0.38), smoothstep(0.55, 0.85, gn(UV * 38.0 + 3.0)) * 0.35);
		ro = 0.5 + (b2 - 0.5) * 0.3;
		sp = 0.32;
		if (gfx_detail > 0.5) {
			vec2 s = (texture(t_bn, UV).rg * 2.0 - 1.0) * vec2(1.3, -1.3);
			float e = 0.00035;
			s += vec2(gn((UV + vec2(e, 0.0)) * 700.0) - gn(UV * 700.0), gn((UV + vec2(0.0, e)) * 700.0) - gn(UV * 700.0)) * -0.6;
			vec3 px = dFdx(VERTEX);
			vec3 py = dFdy(VERTEX);
			vec2 ux = dFdx(UV);
			vec2 uy = dFdy(UV);
			vec3 r1 = cross(py, NORMAL);
			vec3 r2 = cross(NORMAL, px);
			float hand = dot(px, r1) < 0.0 ? -1.0 : 1.0;
			vec3 t = (r1 * ux.x + r2 * uy.x) * hand;
			vec3 b = (r1 * ux.y + r2 * uy.y) * hand;
			float k = max(dot(t, t), dot(b, b));
			if (k > 1e-16) { NORMAL = normalize(NORMAL + (t * s.x + b * s.y) * inversesqrt(k)); }
		}
	} else if (part < 0.5) {
		vec4 m = texture(t_m, UV);
		soft = 1.0;
		// (skin's nearer grey than it's painted: the sun does the rest)
		c = mix(vec3(dot(tone, vec3(0.3, 0.59, 0.11))), tone, 0.78);
		// blood under it, more in the cheeks, the nose, the ears; less where it's thin over bone. A dark skin shows it less
		float lum = dot(tone, vec3(0.3, 0.59, 0.11));
		float bk = (m.r - 0.32) * mix(0.55, 1.25, smoothstep(0.02, 0.3, lum));
		c *= vec3(1.0 + bk * 0.1, 1.0 - bk * 0.27, 1.0 - bk * 0.25);
		// sun and years: freckles, uneven patches
		float bl = gn(UV * 230.0);
		c *= 1.0 - smoothstep(0.6, 0.8, bl) * (0.1 + age * 0.22);
		c = mix(c, tone * mix(vec3(0.8, 0.6, 0.62), vec3(0.88, 0.5, 0.53), lipc), m.a * 0.8);
		// dust and sweat in what's lined
		c = mix(c, min(vec3(0.2, 0.155, 0.11), c * 0.72), dirt * smoothstep(0.45, 0.8, gn(UV * 31.0 + 7.0)) * 0.3);
		vec3 hc = min(hair * 0.26 + 0.012, tone * 0.42);
		c = mix(c, mix(hc, tone * 0.5, 0.35), m.b * stubble);
		c = mix(c, hc, clamp(m.g * 1.15, 0.0, 1.0) * brow);
		ro = mix(0.52, 0.4, smoothstep(0.4, 0.75, m.r)) + m.b * stubble * 0.2 + m.g * 0.2;
		ro = mix(ro, 0.45, m.a);
		sp = 0.32;
		if (rot > 0.0) {
			float n = gn(UV * 42.0) * 0.6 + gn(UV * 96.0 + 3.0) * 0.4;
			vec3 g = mix(vec3(dot(c, vec3(0.333))), c, 0.25) * vec3(0.92, 1.02, 0.84);
			g *= mix(0.55, 1.0, smoothstep(0.25, 0.42, n));
			float raw = smoothstep(0.56, 0.64, n);
			g = mix(g, vec3(0.2, 0.03, 0.018), raw * 0.85);
			g = mix(g, vec3(0.03, 0.045, 0.02), smoothstep(0.035, 0.0, abs(gn(UV * 60.0 + 9.0) - 0.5)) * 0.6);
			c = mix(c, g, rot);
			ro = mix(ro, mix(0.6, 0.3, raw), rot);
		}
		if (gfx_detail > 1.5) {
			// the grain and the lines, as a lean of the surface: worked from how the picture lies on it (no tangents kept)
			vec4 nn = texture(t_n, UV) - 0.5;
			vec2 s = nn.rg * 0.6 + nn.ba * 2.6 * smoothstep(0.12, 0.95, age) + (rot > 0.0 ? nn.ba * 2.0 : vec2(0.0));
			vec3 px = dFdx(VERTEX);
			vec3 py = dFdy(VERTEX);
			vec2 ux = dFdx(UV);
			vec2 uy = dFdy(UV);
			vec3 r1 = cross(py, NORMAL);
			vec3 r2 = cross(NORMAL, px);
			float hand = dot(px, r1) < 0.0 ? -1.0 : 1.0;   // (the screen's down is up on some of them)
			vec3 t = (r1 * ux.x + r2 * uy.x) * hand;
			vec3 b = (r1 * ux.y + r2 * uy.y) * hand;
			float k = max(dot(t, t), dot(b, b));
			// (how much picture a pixel covers: where that jumps, it's an edge)
			float cov = max(dot(ux, ux), dot(uy, uy));
			if (k > 1e-16 && cov < 2e-4) {
				vec3 lean = (t * s.x + b * s.y) * inversesqrt(k);
				float ll = dot(lean, lean);
				if (ll < 4.0) { NORMAL = normalize(NORMAL + lean); }
			}
		}
		// the shade in the hollows is warm: light comes back out of skin red
		c *= vec3(mix(0.3, 1.0, ao), mix(0.2, 1.0, ao), mix(0.175, 1.0, ao));
	} else if (part < 1.5) {
		c = vec3(0.27, 0.075, 0.065) * mix(0.6, 1.0, ao);
		ro = 0.35;
	} else if (part < 2.5) {
		c = mix(vec3(0.62, 0.54, 0.4), vec3(0.42, 0.33, 0.2), age * 0.6) * mix(0.72, 1.0, ao);
		c = mix(c, c * vec3(0.7, 0.75, 0.5), rot);
		ro = 0.32;
		sp = 0.5;
	} else if (part < 3.5) {
		c = vec3(0.46, 0.17, 0.15) * mix(0.7, 1.0, ao);
		ro = 0.38;
	} else {
		// an eye (made over in build 106). UV: where on the ball, seen from in front, -1..1; the iris slides over it as
		// it looks about, and lies a little way in behind the clear front, so it shifts as you go round them
		wet = 1.0;
		vec2 q = UV * 2.0 - 1.0;
		vec2 d = q - gaze * (1.0 - 0.25 * dot(q, q));
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec2 ux = dFdx(q);
		vec2 uy = dFdy(q);
		vec3 r1 = cross(py, NORMAL);
		vec3 r2 = cross(NORMAL, px);
		float hand = dot(px, r1) < 0.0 ? -1.0 : 1.0;
		vec3 t = (r1 * ux.x + r2 * uy.x) * hand;
		vec3 b = (r1 * ux.y + r2 * uy.y) * hand;
		float k = max(dot(t, t), dot(b, b));
		const float IR = 0.43;
		float r0 = length(d);
		if (k > 1e-18) {
			k = inversesqrt(k);
			t *= k;
			b *= k;
			float dome = clamp(1.0 - r0 * r0 / (IR * IR), 0.0, 1.0);
			d += vec2(dot(VIEW, t), dot(VIEW, b)) * -0.16 * dome;
			// the cornea stands out from the ball: light glances off its own curve
			NORMAL = normalize(NORMAL + (t * d.x + b * d.y) * 0.75 * smoothstep(IR * 1.12, IR * 0.8, r0));
		}
		float r = length(d);
		float a = atan(d.y, d.x);
		float pr = IR * pupil;
		// the white is anything but: grey-cream, pink in the corners, a net of fine veins off to the sides
		c = vec3(0.3, 0.262, 0.235);
		c = mix(c, vec3(0.25, 0.14, 0.115), smoothstep(0.5, 1.05, abs(q.x)) * 0.55);
		float vein = smoothstep(0.035, 0.0, abs(gn(q * vec2(7.0, 11.0) + 4.0) - 0.5)) * smoothstep(0.5, 0.95, abs(q.x));
		c = mix(c, vec3(0.24, 0.08, 0.06), vein * 0.3);
		// the iris: threads running out from the pupil, a paler ruff round it, a dark ring at its edge
		float f1 = gn(vec2(a * 14.0, r * 3.0 + 9.0));
		float f2 = gn(vec2(a * 34.0, r * 7.0 + 5.0));
		float fib = f1 * 0.55 + f2 * 0.45;
		vec3 ic = iris * (0.3 + smoothstep(0.25, 0.75, fib) * 0.95);
		ic = mix(ic, mix(iris, vec3(0.3, 0.19, 0.08), 0.45) * (0.5 + fib), smoothstep(pr * 2.1, pr * 1.15, r) * 0.7);
		// light falls through the clear front and pools on the side away from it
		ic *= 0.55 + 0.75 * smoothstep(0.2, -0.32, d.y);
		ic *= 1.0 - smoothstep(IR * 0.7, IR * 0.98, r) * 0.85;
		ic = mix(ic, vec3(0.002), smoothstep(pr + 0.035, pr - 0.03, r));
		c = mix(ic, c, smoothstep(IR - 0.05, IR + 0.05, r));
		c = mix(c, vec3(0.4, 0.42, 0.3) * (0.3 + 0.7 * smoothstep(0.1, 0.4, r)), rot * 0.75);
		// the lids and the lashes keep the light off the top of it, and off its edges all round
		c *= mix(0.12, 1.0, smoothstep(0.03, 0.6, ao)) * mix(1.0, 0.35, smoothstep(0.0, 0.5, q.y));
		ro = 0.38;
		sp = 0.2;
	}
	ALBEDO = c;
	ROUGHNESS = clamp(ro, 0.24, 1.0);
	SPECULAR = sp;
	AO = part > 0.5 && part < 3.5 ? 0.7 : mix(0.35, 1.0, ao);
	AO_LIGHT_AFFECT = 0.25;
}

// light goes into skin and comes out a little way off, redder: the edge of a shadow across a face is soft and warm,
// and an ear against the sun glows. A wrap of the light round the form, wider for red than for blue
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), -1.0, 1.0);
	vec3 w = vec3(0.15, 0.085, 0.065) * soft;
	vec3 df = clamp((vec3(nl) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	DIFFUSE_LIGHT += df * ATTENUATION * LIGHT_COLOR / PI;
	if (nl > 0.0 || wet > 0.5) {
		// two shines, a broad one and the wet one over it
		// (in an eye the light's own picture is brought down below the lid that would cover it: the glint that makes one
		// look alive)
		vec3 ll = wet > 0.5 ? normalize(LIGHT * vec3(1.0, 0.45, 1.0) + vec3(0.0, 0.0, 0.25)) : LIGHT;
		vec3 h = normalize(VIEW + ll);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float lh = clamp(dot(ll, h), 0.0, 1.0);
		float a = wet > 0.5 ? 0.04 : ROUGHNESS * ROUGHNESS;
		float a2 = a * a;
		float dd = nh * nh * (a2 - 1.0) + 1.0;
		float D = min(a2 / (PI * dd * dd), wet > 0.5 ? 90.0 : 40.0);
		float F = (wet > 0.5 ? 0.09 : 0.03) + 0.97 * pow(1.0 - lh, 5.0);
		float V = 0.25 / max(lh * lh * (1.0 - a) + a, 0.05);
		SPECULAR_LIGHT += D * F * V * (wet > 0.5 ? max(nl, 0.4) * max(ATTENUATION, 0.3) * 0.7 : nl * ATTENUATION) * LIGHT_COLOR * SPECULAR_AMOUNT * 1.6;
	}
}
