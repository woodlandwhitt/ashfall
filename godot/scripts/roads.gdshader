// (build 55: "real road meshes") The country roads as a surface of their own over the painted ground: worn asphalt
// with a crown, a faded yellow line down the middle, broken white lines at the edges, tar-sealed cracks, patches and
// potholes, the edge crumbling into a gravel shoulder whose outer edge is ragged. UV.x is across the road in metres
// (0 the middle), UV.y along it in metres; COLOR.r 1 on the asphalt, 0 on the shoulder.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D t_road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
#include "res://scripts/noise.gdshaderinc"

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float au = abs(u);
	float big = gn(wp.xz * 0.06) * 0.6 + gn(wp.xz * 0.21) * 0.4;
	// the shoulder: gravel and dirt, its outer edge ragged (where it gives out into the ground)
	vec3 grav = texture(t_dirt, wp.xz / 3.1).rgb * vec3(0.92, 0.88, 0.82);
	grav *= 0.82 + gn(wp.xz * 1.7) * 0.3;
	float rag = 3.55 - 0.35 * gn(vec2(v * 0.45, u > 0.0 ? 3.0 : 9.0)) - 0.15 * gn(vec2(v * 2.3, u > 0.0 ? 5.0 : 1.0));
	if (COLOR.r < 0.5 && au > rag) { discard; }
	// the asphalt: the ground's own road texture, darker where it's newer, greyer and paler where it's baked
	vec3 asp = texture(t_road, wp.xz / 5.7).rgb * 0.5;
	asp = mix(asp, asp * vec3(1.18, 1.15, 1.1), smoothstep(0.45, 0.8, big));
	// the edge crumbles into the shoulder: bites out of it, deeper here and there
	float bite = 2.95 - 0.5 * smoothstep(0.55, 0.85, gn(vec2(v * 0.7, u > 0.0 ? 1.0 : 7.0))) - 0.18 * gn(vec2(v * 3.1, u > 0.0 ? 4.0 : 2.0));
	float on = (COLOR.r > 0.5 && au < bite) ? 1.0 : 0.0;
	// patches: squares of newer tar cut in, every so often
	vec2 pc = vec2(floor(v / 7.0), floor((u + 3.0) / 2.0));
	float ph = hash(pc + 17.3);
	vec2 pf = vec2(fract(v / 7.0), fract((u + 3.0) / 2.0));
	float patch = (ph > 0.9 && pf.x > 0.2 && pf.x < 0.2 + 0.25 + (ph - 0.9) * 2.0 && pf.y > 0.15 && pf.y < 0.85) ? 1.0 : 0.0;
	asp = mix(asp, asp * 0.7 + vec3(0.015), patch * 0.8);
	// cracks: thin dark lines where a slow noise crosses its middle, and the long one down the joint
	float cn = gn(wp.xz * 0.9 + 3.7);
	float crack = (1.0 - smoothstep(0.0, 0.006, abs(cn - 0.5))) * smoothstep(0.5, 0.75, gn(wp.xz * 0.08 + 9.0));
	float cn2 = gn(wp.xz * 2.4 + 11.0);
	crack = max(crack, (1.0 - smoothstep(0.0, 0.005, abs(cn2 - 0.5))) * smoothstep(0.6, 0.8, big));
	crack *= (1.0 - patch) * 0.65;
	// potholes: dark, with a lip of loose stone
	float pot = gn(wp.xz * 0.9 + 40.0) * smoothstep(0.62, 0.8, gn(wp.xz * 0.13 + 5.0));
	float hole = smoothstep(0.68, 0.74, pot);
	// the lines: a dashed yellow down the middle and a white one at each edge, both worn to almost nothing in places
	float wear = smoothstep(0.25, 0.75, gn(vec2(v * 0.09, 2.0)) + gn(wp.xz * 2.5) * 0.35);
	float dash = step(fract(v / 9.0), 0.42) * (1.0 - smoothstep(0.06, 0.08, au));
	float edge = (1.0 - smoothstep(0.05, 0.07, abs(au - 2.75))) * step(0.12, fract(v / 23.0));
	vec3 col = asp;
	col = mix(col, vec3(0.62, 0.5, 0.2), dash * wear * 0.75 * (1.0 - patch));
	col = mix(col, vec3(0.7, 0.68, 0.62), edge * wear * 0.6 * (1.0 - patch));
	col = mix(col, vec3(0.035, 0.035, 0.04), crack * 0.8);
	col = mix(col, vec3(0.05, 0.045, 0.04), hole * 0.9);
	col = mix(grav, col, on);
	// dust blown over it from the verges, thicker at the edges
	float dust = smoothstep(1.6, 3.2, au) * 0.35 + smoothstep(0.55, 0.85, big) * 0.15;
	col = mix(col, grav * 1.05, dust * on);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.82, on);
}
