// The sky over the valley (build 26: "improve global lighting and add clouds and a sun and moon and make them hyper
// realistic, add eclipses"). One shader draws all of it:
//   the air: a Rayleigh blue overhead, paler and dustier towards the horizon, a Mie glare round the sun, and at sunrise
//   and sunset the long light through the air going amber and red on the sun's side and violet opposite (the Earth's
//   shadow rising); the night a deep blue-black with a faint airglow at the horizon;
//   the sun: a white-gold disc darkened towards its limb, its colour following the air it shines through;
//   the moon: a real sphere lit by the sun, so its phase (crescent, half, gibbous, full) is the sun's angle to it, with
//   grey maria, bright highlands and ray craters, the dark part faintly lit by earthshine and hiding the stars behind;
//   the stars: thousands of points of different brightness and colour that twinkle low down, wheeling slowly with the
//   night, and the band of the Milky Way;
//   the clouds: a deck of cumulus drifting on the wind, self-shadowed (lit tops, grey bases), with silver edges near
//   the sun and sunset colours under them, and a high veil of cirrus; how much of the sky they cover follows the weather;
//   eclipses: the moon slides over the sun (the sky darkens to a deep twilight with a sunset all round the horizon,
//   the stars come out and the corona flares round the black disc), or the moon passes into the Earth's shadow and
//   turns copper-red.
shader_type sky;
render_mode use_debanding;

uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform float sun_r = 0.0165;
uniform float moon_r = 0.0185;
uniform float cover = 0.4;
uniform float haze = 0.0;
uniform float green = 0.0;
uniform float drift = 0.0;
uniform vec2 wind = vec2(1.0, 0.35);
uniform float star_rot = 0.0;
uniform float solar = 0.0;      // how much of the sun the moon hides (1: total)
uniform float lunar = 0.0;      // how deep the moon is in the Earth's shadow (1: total)
uniform float sun_cloud = 0.0;  // the cloud in front of the sun (dims its glare)
uniform int octaves = 5;
uniform float clock = 0.0;
// build 27: weather on its way: how near (0..1), the way it comes from, rain under it, a dust wall, a radstorm's green
uniform float front_amt = 0.0;
uniform vec2 front_dir = vec2(1.0, 0.0);
uniform float front_rain = 0.0;
uniform float front_dust = 0.0;
uniform float front_green = 0.0;
uniform float front_flash = 0.0;      // real seconds, for the twinkling

float h13(vec3 p){ p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float h12(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float vn(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h12(i), h12(i + vec2(1.0, 0.0)), f.x), mix(h12(i + vec2(0.0, 1.0)), h12(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p, int n){
	float a = 0.5; float s = 0.0; float w = 0.0;
	mat2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 6; i++){
		if (i >= n) break;
		s += a * vn(p); w += a; p = r * p * 2.03 + 11.7; a *= 0.5;
	}
	return s / w;
}

// the air, looking along d with the sun at s
vec3 air(vec3 d, vec3 s, float dusk_k){
	float sy = s.y;
	float y = max(d.y, 0.0);
	float mu = dot(d, s);
	// how much air the light comes through: thin overhead, thick at the horizon
	float am = 1.0 / (y + 0.12 * exp(-y * 9.0) + 0.02);
	float am_s = 1.0 / (max(sy, 0.0) + 0.15 * exp(-max(sy, 0.0) * 6.0) + 0.03);
	vec3 br = vec3(0.17, 0.38, 0.95);                   // Rayleigh, blue scattered most
	// the sunlight that's left after its way through the air (reddened when the sun is low)
	vec3 sun_t = exp(-br * am_s * 0.36) * vec3(1.0, 0.97, 0.92);
	float day = smoothstep(-0.18, 0.12, sy);
	float rp = 0.75 * (1.0 + mu * mu);
	float g = 0.78;
	float mie = (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * mu, 1e-4), 1.5) * 0.045;
	// the sky's blue, deepening overhead; whiter and dustier at the horizon
	vec3 ray = br * rp * (1.0 - exp(-am * 0.42)) * 1.35;
	vec3 hz = vec3(0.86, 0.82, 0.76) * pow(max(1.0 - y, 0.0), 6.0) * 0.55;
	vec3 c = (ray + hz) * sun_t * 2.2 + sun_t * mie * (1.0 - sun_cloud * 0.8);
	// at sunrise and sunset: the band of colour on the sun's side, the Earth's shadow (blue-violet) on the other
	float dusk = (1.0 - smoothstep(0.0, 0.32, abs(sy + 0.02))) * dusk_k;
	vec2 dh = normalize(d.xz + vec2(1e-4)); vec2 sh = normalize(s.xz + vec2(1e-4));
	float side = clamp(dot(dh, sh) * 0.5 + 0.5, 0.0, 1.0);   // (clamped: a hair below 0 makes pow() a NaN, a black dot)
	float band = exp(-y * 7.0);
	c += dusk * band * mix(vec3(0.18, 0.12, 0.22), vec3(1.25, 0.48, 0.16), pow(side, 2.5)) * 0.9;
	c += dusk * exp(-y * 2.5) * vec3(0.32, 0.22, 0.3) * (1.0 - side) * 0.35;
	c *= day;
	// the night: blue-black, a faint glow of the air low down
	vec3 night = mix(vec3(0.010, 0.016, 0.034), vec3(0.03, 0.035, 0.05), pow(max(1.0 - y, 0.0), 4.0));
	c += night * (1.0 - day);
	// dust and haze: everything paler and browner
	c = mix(c, vec3(0.74, 0.62, 0.46) * (0.08 + 0.92 * day) * (0.6 + 0.4 * (1.0 - y)), haze * 0.75);
	// a radstorm stains it green
	c = mix(c, vec3(0.42, 0.62, 0.3) * (0.1 + 0.9 * day), green * 0.5);
	return c;
}

// a frame round a direction: two axes across it
void frame(vec3 n, out vec3 x, out vec3 y){
	vec3 up = abs(n.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	x = normalize(cross(up, n)); y = cross(n, x);
}

vec3 stars(vec3 d, float vis){
	if (vis < 0.01) return vec3(0.0);
	// wheeling slowly round the pole
	float ca = cos(star_rot); float sa = sin(star_rot);
	vec3 r = vec3(d.x * ca - d.z * sa, d.y, d.x * sa + d.z * ca);
	r = vec3(r.x, r.y * 0.93 + r.z * 0.37, -r.y * 0.37 + r.z * 0.93);
	vec3 col = vec3(0.0);
	for (int l = 0; l < 2; l++){
		float sc = l == 0 ? 90.0 : 260.0;
		vec3 g = r * sc;
		vec3 id = floor(g); vec3 f = fract(g);
		float hh = h13(id + float(l) * 17.0);
		float th = l == 0 ? 0.93 : 0.82;
		if (hh > th){
			vec3 o = vec3(h13(id + 1.3), h13(id + 7.1), h13(id + 3.7)) * 0.6 + 0.2;
			float dd = length(f - o);
			float b = pow(max(hh - th, 0.0) / (1.0 - th), l == 0 ? 3.0 : 6.0);
			float s = smoothstep(0.11 + b * 0.1, 0.0, dd) * (0.6 + 3.2 * b);
			// colour by temperature: red dwarfs to blue giants
			float tk = h13(id + 5.9);
			vec3 tint = tk < 0.2 ? vec3(1.0, 0.72, 0.55) : (tk < 0.45 ? vec3(1.0, 0.92, 0.8) : (tk < 0.85 ? vec3(0.95, 0.97, 1.0) : vec3(0.75, 0.85, 1.0)));
			// twinkling, more of it low in the sky
			float tw = 1.0 - (0.35 + 0.5 * (1.0 - clamp(d.y * 3.0, 0.0, 1.0))) * (0.5 + 0.5 * sin(clock * (3.0 + hh * 9.0) + hh * 40.0));
			col += tint * s * tw * (l == 0 ? 1.0 : 0.45);
		}
	}
	// the Milky Way: a soft lumpy band with dark lanes in it
	vec3 ax = normalize(vec3(0.3, 0.45, 0.84));
	float band = exp(-dot(r, ax) * dot(r, ax) * 22.0);
	vec2 bp = vec2(atan(r.z, r.x) * 3.0, dot(r, ax) * 8.0);
	float lumps = fbm(bp * 1.6, 4);
	float lanes = smoothstep(0.45, 0.7, fbm(bp * 3.1 + 4.0, 3));
	col += vec3(0.11, 0.105, 0.13) * band * lumps * (1.0 - lanes * 0.7) * 1.4;
	// lost in the thick air near the horizon
	return col * vis * smoothstep(-0.02, 0.25, d.y);
}

// the moon: a lit sphere
vec4 moon(vec3 d, vec3 s, float day){
	float a = acos(clamp(dot(d, moon_dir), -1.0, 1.0));
	if (a > moon_r * 1.01) return vec4(0.0);
	vec3 mx; vec3 my; frame(moon_dir, mx, my);
	vec2 p = vec2(dot(d, mx), dot(d, my)) / sin(moon_r);
	float rr = dot(p, p);
	if (rr > 1.0) return vec4(0.0);
	float z = sqrt(1.0 - rr);
	vec3 n = normalize(mx * p.x + my * p.y - moon_dir * z);
	// the surface: maria (the dark seas), bright highlands, craters with ray streaks
	vec2 q = p * 2.2;
	float maria = smoothstep(0.48, 0.62, fbm(q + vec2(3.1, 1.7), 4));
	float hi = fbm(q * 3.0 + 9.0, 4);
	float albedo = mix(0.95, 0.55, maria) * (0.82 + 0.3 * hi);
	vec2 cg = p * 7.0; vec2 ci = floor(cg); vec2 cf = fract(cg) - 0.5;
	float ch = h12(ci);
	if (ch > 0.7){
		float cr = length(cf - (vec2(h12(ci + 3.0), h12(ci + 5.0)) - 0.5) * 0.4);
		float rad = 0.12 + 0.2 * h12(ci + 9.0);
		albedo *= 1.0 - 0.25 * smoothstep(rad, rad * 0.6, cr) + 0.25 * smoothstep(rad * 1.25, rad, cr) * step(cr, rad * 1.25);
	}
	// lit by the sun (Lommel-Seeliger: the full moon flat and bright to its edge, as it really looks)
	float mu0 = max(dot(n, s), 0.0);
	float mu1 = max(z, 0.05);
	float lit = mu0 / (mu0 + mu1) * 2.0;
	lit = smoothstep(0.0, 0.08, mu0) * lit;
	vec3 c = vec3(1.0, 0.97, 0.9) * albedo * lit * 1.6;
	// the dark part, faintly lit by the Earth
	c += vec3(0.02, 0.025, 0.035) * albedo;
	// in the Earth's shadow: copper-red, and dim
	c = mix(c, vec3(0.55, 0.17, 0.06) * albedo * (0.35 + 0.5 * mu1), lunar * 0.92);
	float edge = smoothstep(1.0, 0.94, rr);
	// by day it washes out against the blue
	return vec4(c * (1.0 - day * 0.55), edge);
}

void sky(){
	vec3 d = EYEDIR;
	vec3 s = normalize(sun_dir);
	float day = smoothstep(-0.18, 0.12, s.y);
	// an eclipse darkens the day to twilight, with a sunset all round the horizon
	float dk = 1.0 - pow(clamp(solar, 0.0, 1.0), 3.0) * 0.965;
	vec3 c = air(d, s, 1.0) * dk;
	float tot = smoothstep(0.93, 1.0, solar);
	c += solar * solar * day * exp(-max(d.y, 0.0) * 8.0) * vec3(0.55, 0.3, 0.14) * 0.22;
	// below the horizon: the ground's haze
	if (d.y < 0.0){
		vec3 gr = mix(vec3(0.33, 0.29, 0.24), vec3(0.03, 0.03, 0.035), 1.0 - day) * dk;
		c = mix(c, gr, smoothstep(0.0, -0.08, d.y));
	}
	// the stars, wherever the sky is dark enough (and in an eclipse's totality)
	float sv = (1.0 - day) * 1.0 + tot * 0.6;
	sv *= 1.0 - cover * 0.6;
	sv *= 1.0 - haze * 0.9;
	vec4 mo = moon(d, s, day * dk);
	if (!AT_CUBEMAP_PASS){
		c += stars(d, sv) * (1.0 - mo.a);
	}
	// the moon
	c = mix(c, c * (1.0 - mo.a * (1.0 - day * 0.8)) + mo.rgb, mo.a);
	// the sun: a disc dark at its limb, its light the colour of the air it's come through
	float sa = acos(clamp(dot(d, s), -1.0, 1.0));
	float am_s = 1.0 / (max(s.y, 0.0) + 0.15 * exp(-max(s.y, 0.0) * 6.0) + 0.03);
	vec3 sun_t = exp(-vec3(0.17, 0.38, 0.95) * am_s * 0.36);
	float disc = smoothstep(sun_r, sun_r * 0.93, sa);
	float limb = sqrt(max(1.0 - pow(sa / sun_r, 2.0), 0.0));
	vec3 sun_c = vec3(1.0, 0.96, 0.88) * sun_t * (0.45 + 0.55 * pow(max(limb, 0.0), 0.6)) * 40.0;
	// the moon in front of it
	float ma = acos(clamp(dot(d, moon_dir), -1.0, 1.0));
	float hidden = smoothstep(moon_r * 0.99, moon_r * 0.97, ma);
	c += sun_c * disc * (1.0 - hidden) * (1.0 - sun_cloud * 0.92) * step(-0.03, s.y);
	// the corona, round the black disc at totality: a pearly glow with streamers
	if (tot > 0.0){
		vec3 sx; vec3 sy2; frame(s, sx, sy2);
		float ang = atan(dot(d, sy2), dot(d, sx));
		float streak = 0.55 + 0.45 * fbm(vec2(ang * 3.0, 0.0), 3) + 0.35 * pow(abs(sin(ang * 2.0 + 0.6)), 6.0);
		float r = sa / sun_r;
		float cor = exp(-(r - 1.0) * (0.9 / streak)) * step(1.0, ma / moon_r);
		c += vec3(0.95, 0.95, 1.0) * cor * tot * 1.4;
		// the diamond ring and a red prominence at the rim, as totality comes and goes
		float rim = smoothstep(moon_r * 1.05, moon_r, ma) * step(moon_r * 0.995, ma);
		c += vec3(1.0, 0.3, 0.35) * rim * tot * 1.5 * (0.5 + 0.5 * fbm(vec2(ang * 9.0, 1.0), 2));
	}
	// clouds: a deck of cumulus on the wind, and a high veil of cirrus
	if (d.y > 0.0){
		vec2 uv = d.xz / (d.y + 0.09) * 0.85 + wind * drift;
		int oc = AT_CUBEMAP_PASS ? 3 : octaves;
		// heaped cumulus: big masses (where the clouds are) built up with billows (their cauliflower edges)
		vec2 wq = vec2(fbm(uv * 0.5 + 3.0, 3), fbm(uv * 0.5 + 8.0, 3)) - 0.5;
		float mass = fbm(uv * 0.35 + wq * 0.6, 3);
		float bill = fbm(uv * 1.3 + wq * 1.2, oc);
		float n = mass * 0.62 + bill * 0.48 - 0.05;
		float lo = 1.0 - cover;
		float den = smoothstep(lo - 0.06, lo + 0.16, n);
		if (den > 0.001){
			// towards the sun through the cloud: how much of it is in its own shadow
			vec2 tow = normalize(s.xz + vec2(1e-4)) * 0.12;
			float n2 = mass * 0.62 + fbm(uv * 1.3 + wq * 1.2 + tow * 1.3, max(oc - 1, 2)) * 0.48 - 0.05;
			n2 = max(n2, fbm(uv * 0.35 + wq * 0.6 + tow * 0.35, 3) * 0.62 + bill * 0.48 - 0.05);
			float sh = smoothstep(lo - 0.06, lo + 0.3, n2);
			// thick in the middle: lit on the sun's side, grey in the core and underneath
			float thick = smoothstep(lo, lo + 0.45, n);
			float lit = clamp(1.0 - sh * 0.75 - thick * 0.35 + 0.25, 0.12, 1.0);
			float sunh = smoothstep(-0.12, 0.25, s.y);
			vec3 light = mix(vec3(1.0, 0.55, 0.3), vec3(1.0, 0.98, 0.94), smoothstep(0.02, 0.4, s.y)) * sunh;
			vec3 base = mix(vec3(0.33, 0.35, 0.4), vec3(0.42, 0.4, 0.42), sunh) * sunh;
			// the edges near the sun shine silver
			float mu = max(dot(d, s), 0.0);
			float silver = pow(max(mu, 0.0), 12.0) * (1.0 - den) * 4.0;
			vec3 cc = mix(base, light * 1.15, lit) + light * silver;
			// thick cloud is darker underneath (storms, rain)
			cc *= mix(1.0, 0.45, smoothstep(0.65, 1.0, cover) * den);
			// at night lit by the moon, faintly
			float mo_up = smoothstep(-0.05, 0.2, moon_dir.y);
			cc += (1.0 - sunh) * vec3(0.035, 0.04, 0.055) * (0.4 + lit) * (0.3 + 0.7 * mo_up) + (1.0 - sunh) * vec3(0.008, 0.009, 0.012);
			cc = mix(cc, vec3(0.74, 0.62, 0.46) * (0.1 + 0.9 * day), haze * 0.6);
			cc = mix(cc, vec3(0.45, 0.6, 0.32) * (0.1 + 0.9 * day), green * 0.4);
			cc *= dk;
			// thinning into the haze at the horizon
			float fade = smoothstep(0.0, 0.22, d.y);
			c = mix(c, cc, den * fade * 0.96);
		}
		// cirrus: long thin streaks high up
		vec2 cu = d.xz / (d.y + 0.25) * vec2(0.35, 2.4) * 0.6 + wind * drift * 0.4 + 30.0;
		float ci = smoothstep(0.55, 0.85, fbm(cu, max(oc - 2, 2))) * (0.25 + cover * 0.5) * smoothstep(0.02, 0.3, d.y);
		vec3 cic = mix(vec3(0.05, 0.05, 0.07), vec3(1.0, 0.9, 0.82) * mix(vec3(1.0, 0.6, 0.4), vec3(1.0), smoothstep(0.05, 0.4, s.y)), day) * dk;
		c = mix(c, cic, ci * 0.5);
	}
	// the weather coming: a bank of dark cloud along that side of the horizon, rising as it nears, rain hanging from it
	// in grey shafts, or a brown wall of dust standing up from the ground
	if (front_amt > 0.0 && d.y > -0.05){
		vec2 dh = normalize(d.xz + vec2(1e-4));
		float al = dot(dh, normalize(front_dir));
		float side = smoothstep(-0.1, 0.75, al);
		float az = atan(dh.y, dh.x);
		float top = (0.03 + 0.2 * front_amt) * (0.75 + 0.5 * fbm(vec2(az * 5.0, 1.3), 4)) * side;
		float lit = smoothstep(-0.18, 0.12, s.y);
		if (front_dust > 0.5){
			float wall = smoothstep(top + 0.02, top - 0.03, d.y) * side * front_amt;
			vec3 dc = vec3(0.55, 0.42, 0.28) * (0.25 + 0.75 * lit) * (0.75 + 0.35 * fbm(vec2(az * 9.0, d.y * 14.0), 4));
			c = mix(c, dc, wall * 0.95);
		} else {
			float base = top * 0.45;
			float bank = smoothstep(top + 0.015, top - 0.02, d.y) * smoothstep(base - 0.06, base + 0.02, d.y) * side * front_amt;
			vec3 bc = mix(vec3(0.1, 0.11, 0.13), vec3(0.32, 0.33, 0.36), 0.35 + 0.65 * fbm(vec2(az * 7.0, d.y * 9.0), 4)) * (0.15 + 0.85 * lit);
			bc = mix(bc, bc * vec3(0.75, 1.2, 0.7), front_green);
			bc += vec3(0.75, 0.8, 1.0) * front_flash * side * fbm(vec2(az * 3.0, 2.0), 2);
			c = mix(c, bc, bank * 0.97);
			// rain under it, in shafts
			// under it: grey murk down to the horizon, darker where the rain hangs in shafts
			float shafts = smoothstep(0.45, 0.75, fbm(vec2(az * 22.0, 0.5), 3)) * front_rain;
			float under = smoothstep(base + 0.01, base - 0.01, d.y) * side * front_amt;
			vec3 uc = mix(vec3(0.48, 0.5, 0.53), vec3(0.3, 0.32, 0.35), shafts) * (0.2 + 0.8 * lit);
			c = mix(c, uc, under * (0.55 + 0.35 * shafts));
		}
	}
	COLOR = c;
}
