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
uniform vec3 body = vec3(0.0);       // over 0: the old body's own picture times this (hands)
uniform float inset = 0.0;            // drawn in this far under the clothes
uniform vec2 gaze = vec2(0.0);
uniform float pupil = 0.4;
global uniform float gfx_detail;
global uniform sampler2D gfx_noise : filter_linear_mipmap, repeat_enable;

varying flat float part;
varying float soft;            // how far light goes into it (skin 1, the rest 0)

float gn(vec2 p) { return texture(gfx_noise, p * (1.0 / 128.0)).r; }

void vertex() { part = body.r > 0.0 ? -1.0 : floor(COLOR.r * 8.0 + 0.5); VERTEX -= NORMAL * inset; }

void fragment() {
	float ao = part < 0.0 ? 1.0 : clamp(COLOR.g, 0.0, 1.0);
	// (along the lids and lips the pieces are smaller than a pixel, and what's worked out across a pixel there is
	// nonsense: black specks round the eyes. Only used where it holds)
	if (!(dot(NORMAL, NORMAL) > 0.25)) { NORMAL = VIEW; }
	vec3 c;
	float ro = 0.5;
	float sp = 0.4;
	soft = 0.0;
	if (part < -0.5) {
		soft = 1.0;
		c = texture(t_body, UV).rgb * body;
		ro = 0.52;
		sp = 0.3;
	} else if (part < 0.5) {
		vec4 m = texture(t_m, UV);
		soft = 1.0;
		c = tone;
		// blood under it, more in the cheeks, the nose, the ears; less where it's thin over bone. A dark skin shows it less
		float lum = dot(tone, vec3(0.3, 0.59, 0.11));
		float bk = (m.r - 0.32) * mix(0.55, 1.25, smoothstep(0.02, 0.3, lum));
		c *= vec3(1.0 + bk * 0.22, 1.0 - bk * 0.42, 1.0 - bk * 0.4);
		// sun and years: freckles, uneven patches
		float bl = gn(UV * 230.0);
		c *= 1.0 - smoothstep(0.6, 0.8, bl) * (0.1 + age * 0.22);
		c = mix(c, tone * mix(vec3(0.86, 0.5, 0.47), vec3(0.98, 0.42, 0.4), lipc), m.a * 0.85);
		// dust and sweat in what's lined
		c = mix(c, vec3(0.2, 0.155, 0.11), dirt * smoothstep(0.45, 0.8, gn(UV * 31.0 + 7.0)) * 0.3);
		vec3 hc = hair * 0.4;
		c = mix(c, mix(hc, tone * 0.5, 0.35), m.b * stubble);
		c = mix(c, hc, m.g * brow);
		ro = mix(0.52, 0.4, smoothstep(0.4, 0.75, m.r)) + m.b * stubble * 0.2 + m.g * 0.2;
		ro = mix(ro, 0.36, m.a);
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
			vec2 s = nn.rg * 0.6 + nn.ba * 2.2 * age + (rot > 0.0 ? nn.ba * 2.0 : vec2(0.0));
			vec3 px = dFdx(VERTEX);
			vec3 py = dFdy(VERTEX);
			vec2 ux = dFdx(UV);
			vec2 uy = dFdy(UV);
			vec3 r1 = cross(py, NORMAL);
			vec3 r2 = cross(NORMAL, px);
			vec3 t = r1 * ux.x + r2 * uy.x;
			vec3 b = r1 * ux.y + r2 * uy.y;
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
		c *= vec3(mix(0.35, 1.0, ao), mix(0.2, 1.0, ao), mix(0.17, 1.0, ao));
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
		// an eye. UV: where on the ball, seen from in front, -1..1; the iris slides over it as it looks about
		vec2 q = UV * 2.0 - 1.0;
		vec2 d = q - gaze * (1.0 - 0.25 * dot(q, q));
		float r = length(d);
		float a = atan(d.y, d.x);
		const float IR = 0.4;
		float pr = IR * pupil;
		c = vec3(0.62, 0.57, 0.52);
		// veins, and pinker toward the corners
		c = mix(c, vec3(0.5, 0.24, 0.2), smoothstep(0.45, 1.0, abs(q.x)) * 0.5);
		c = mix(c, vec3(0.45, 0.12, 0.1), smoothstep(0.03, 0.0, abs(gn(q * 9.0 + 4.0) - 0.5)) * smoothstep(0.45, 0.8, r) * 0.45);
		float fib = gn(vec2(a * 9.0, r * 5.0)) * 0.6 + gn(vec2(a * 23.0, r * 9.0 + 5.0)) * 0.4;
		vec3 ic = iris * (0.45 + fib * 1.1);
		ic = mix(ic, iris * vec3(1.35, 1.05, 0.7) * (0.6 + fib * 0.7), smoothstep(pr * 1.9, pr * 1.1, r) * 0.6);
		// light falls through the clear front and pools on the side away from it
		ic *= 0.75 + 0.8 * smoothstep(0.1, -0.3, d.y);
		ic *= 1.0 - smoothstep(IR * 0.78, IR, r) * 0.75;
		ic = mix(ic, vec3(0.004), smoothstep(pr + 0.03, pr - 0.02, r));
		c = mix(ic, c, smoothstep(IR - 0.025, IR + 0.03, r));
		c = mix(c, vec3(0.4, 0.42, 0.3) * (0.3 + 0.7 * smoothstep(0.1, 0.4, r)), rot * 0.75);
		// the lids' shadow
		c *= mix(0.22, 1.0, smoothstep(0.02, 0.5, ao)) * mix(1.0, 0.55, smoothstep(0.1, 0.55, q.y));
		ro = 0.24;
		sp = 0.6;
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
	vec3 w = vec3(0.22, 0.11, 0.07) * soft;
	vec3 df = clamp((vec3(nl) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	DIFFUSE_LIGHT += df * ATTENUATION * LIGHT_COLOR / PI;
	if (nl > 0.0) {
		// two shines, a broad one and the wet one over it
		vec3 h = normalize(VIEW + LIGHT);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
		float a = ROUGHNESS * ROUGHNESS;
		float a2 = a * a;
		float dd = nh * nh * (a2 - 1.0) + 1.0;
		float D = min(a2 / (PI * dd * dd), 40.0);
		float F = 0.03 + 0.97 * pow(1.0 - lh, 5.0);
		float V = 0.25 / max(lh * lh * (1.0 - a) + a, 0.05);
		SPECULAR_LIGHT += D * F * V * nl * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT * 1.6;
	}
}
