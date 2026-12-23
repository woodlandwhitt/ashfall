shader_type spatial;
render_mode cull_disabled;
// Build 106: hats (scripts/hats.gd). COLOR: r the band, g an edge that rubs, b cloth sewn in six panels.
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/surf.gdshaderinc"
uniform vec3 col : source_color = vec3(0.3, 0.2, 0.12);
uniform int lay = 3;
uniform float size = 0.15;
uniform float slope = 0.6;
uniform float leather = 0.0;
uniform float steel = 0.0;
varying vec3 lp;
varying vec3 ln;
varying vec3 ax_v;
varying vec3 bx_v;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 uv;
	vec3 ax;
	vec3 bx;
	surf_axes(lp, ln, uv, ax, bx);
	vec3 nw;
	float ro;
	vec3 sc = surf(lay, uv / size, ln, ax, bx, slope, nw, ro) / WALL_MEAN[lay];
	float l = dot(sc, vec3(0.333));
	float g = gfbm(lp.xz * 26.0 + lp.y * 17.0, 2);
	vec3 c = col * mix(1.0, l, 0.75) * (0.6 + 0.75 * g);
	// sweat come through above the band, dust on what faces up, the edges rubbed pale
	float y = lp.y;
	c *= mix(1.0, 0.55, smoothstep(0.205, 0.165, y + g * 0.02) * (1.0 - steel) * step(0.15, y));
	c = mix(c, vec3(0.34, 0.285, 0.21), smoothstep(0.55, 1.0, ln.y) * smoothstep(0.4, 0.75, g) * 0.45);
	vec3 rub = mix(mix(c * 1.5 + 0.03, vec3(0.3, 0.21, 0.13), leather), vec3(0.32, 0.31, 0.3), steel);
	float worn = COLOR.g * smoothstep(0.35, 0.7, g);
	c = mix(c, rub, worn * 0.75);
	ro = mix(clamp(ro + 0.2, 0.6, 1.0), 0.55 + 0.3 * l * 0.5, leather);
	// the band: a strap of dark leather
	c = mix(c, vec3(0.045, 0.032, 0.022) * (0.7 + l * 0.6), COLOR.r);
	ro = mix(ro, 0.5, COLOR.r);
	// the seams between a cap's panels, with a row of stitches down each side
	if (COLOR.b > 0.5) {
		float a = atan(lp.x, lp.z) * 3.0 / PI;
		float d = abs(fract(a + 0.5) - 0.5) * length(lp.xz) * 1.05;
		c *= mix(0.45, 1.0, smoothstep(0.0003, 0.0014, d));
		float st = smoothstep(0.0007, 0.0002, abs(d - 0.0032)) * step(0.4, fract(lp.y * 260.0));
		c = mix(c, col * 1.6 + 0.05, st * 0.7);
	}
	// inside it's dark
	if (!FRONT_FACING) { c *= 0.35; }
	float bare = steel * worn;
	ALBEDO = c;
	METALLIC = bare * 0.8;
	vec3 vn_ = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = FRONT_FACING ? vn_ : -vn_;
	ROUGHNESS = mix(ro, 0.42, steel * (0.4 + 0.6 * bare));
	SPECULAR = 0.35;
}
