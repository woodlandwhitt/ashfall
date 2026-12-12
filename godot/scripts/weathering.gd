# Nothing in the wastes is new. The exported props (traffic cones, barriers, barrels, crates, signs, cars) are painted
# from flat-colour palette atlases and came out looking fresh from the factory; this swaps their material for one
# that bleaches the paint, lays grime and rust streaks down them, settles dust on every upward face and chips edges.
class_name Weathering

static var cache: Dictionary = {}
static var shader: Shader

const CODE := """shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wear = 1.0;
uniform bool vcol = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal = false;
// (build 39) how much of the texture's own mottling is kept close by and far off: the old map's concrete, roofing and
// rock textures are loud, and tiled every couple of metres they turned roofs and decks into camouflage from afar
uniform float tex_near = 1.0;
uniform float tex_far = 1.0;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	// (build 35) world position wrapped to the piece's own 64 m tile, so the patterns keep their detail far out
	// in the valley on a phone's GPU
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - floor(MODEL_MATRIX[3].xyz / 64.0) * 64.0;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment(){
	vec3 c = texture(albedo_tex, UV).rgb * (vcol ? COLOR.rgb : vec3(1.0)) * tint.rgb;
	float W = wear;
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	vec3 mean = textureLod(albedo_tex, UV, 9.0).rgb * (vcol ? COLOR.rgb : vec3(1.0)) * tint.rgb;
	c = mix(mean, c, mix(tex_near, tex_far, smoothstep(0.008, 0.05, px)));
	float upf = smoothstep(0.5, 0.9, wn.y);
	// sun-bleached: the loud colours fade most
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c = mix(vec3(l), c, mix(0.75, 0.5, sat) * W + (1.0 - W)) * mix(1.0, 0.8, W);
	vec2 side = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy;
	// patchy grime (build 35: gradient noise, warped, so the patches are organic, not stepped squares)
	// (build 39: broader and softer on roofs and decks, where it read as camouflage from above)
	vec2 gq = (side * 1.6 + wp.xz * 0.7) * mix(1.0, 0.3, upf);
	gq += vec2(gn(gq * 0.5 + 2.1), gn(gq * 0.5 + 7.7)) * 0.8 - 0.4;
	float g = gfbm(gq, gfx_oct_px(2, px, 1.6));
	c *= mix(1.0, mix(mix(0.68, 0.84, upf), 1.02, smoothstep(0.25, 0.8, g)), W);
	// rust and dirt running down from the top
	float st = gfbm(vec2(side.x * 7.0, side.y * 0.6 + side.x * 0.3), gfx_oct_px(2, px, 7.0));
	c = mix(c, vec3(0.3, 0.17, 0.08), smoothstep(0.6, 0.86, st) * 0.6 * W);
	// chips and scratches showing bare, dark material
	float ch = gn(side * 22.0 + wp.xz * 9.0);
	c = mix(c, c * 0.45 + vec3(0.05, 0.045, 0.04), smoothstep(0.84, 0.9, ch) * 0.7 * wear * (1.0 - smoothstep(0.01, 0.04, px)));
	// dust settled on everything that faces the sky
	float up = smoothstep(0.35, 0.9, wn.y);
	// (build 39) in drifts a few metres across, thicker in the lee of edges, a fine powder over the rest
	float drift = smoothstep(0.3, 0.8, gfbm(wp.xz * 0.35 + 3.7, gfx_oct(1)));
	c = mix(c, vec3(0.6, 0.51, 0.39), up * (0.12 + drift * 0.33) * W);
	// (build 35) High and Ultra: a fine grain over the texture (sharper than its pixels) and the surface's own
	// small bumps from it, fading out far off
	float fine = clamp(gfx_detail - 1.0, 0.0, 2.0) * 0.5 * (1.0 - smoothstep(0.004, 0.02, px));
	float hgt = 0.0;
	if (fine > 0.0) {
		hgt = gfbm(side * 38.0 + wp.xz * 11.0, gfx_oct(0));
		c *= 1.0 + (hgt - 0.5) * 0.16 * fine;
	}
	ALBEDO = c;
	if (has_normal) { NORMAL_MAP = texture(normal_tex, UV).rgb; }
	if (fine > 0.0) {
		// bump from the grain's slope across the pixel (derivative bump mapping)
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		float dhx = dFdx(hgt);
		float dhy = dFdy(hgt);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
		// (build 51) guarded: edge-on, or with a phone's half floats, det and grad both underflow to zero and the
		// normal became normalize(0) = NaN, a black pixel that the glow blew up into a black square
		vec3 nn = abs(det) * NORMAL - grad * 0.012 * fine;
		float nl = dot(nn, nn);
		if (nl > 1e-12 && abs(det) > 1e-9) { NORMAL = nn * inversesqrt(nl); }
	}
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}"""

# a weathered stand-in for a palette-painted material, or the original if it isn't one
static func material_for(src: Material, wear := 1.0, palettes_only := false, any_texture := false) -> Material:
	if not src is StandardMaterial3D:
		return src
	var sm := src as StandardMaterial3D
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return src
	var nm := String(sm.resource_name).to_lower()
	# small props batched with their colours in the vertices (cones, crates, barrels, signs)
	var by_vertex := sm.vertex_color_use_as_albedo and not palettes_only
	var rock := ROCKS.has(String(sm.resource_name)) and not palettes_only
	if not by_vertex and not any_texture and not rock and (sm.albedo_texture == null or not (nm.begins_with("atlas") or nm.begins_with("colormap") or nm.begins_with("q_") or nm.contains("palette"))):
		return src
	var key := str(sm.get_instance_id()) + ":" + str(wear)
	if cache.has(key):
		return cache[key]
	if shader == null:
		shader = Shader.new()
		shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("albedo_tex", sm.albedo_texture if sm.albedo_texture else _white())
	m.set_shader_parameter("vcol", by_vertex)
	if sm.normal_enabled and sm.normal_texture:
		m.set_shader_parameter("normal_tex", sm.normal_texture)
		m.set_shader_parameter("has_normal", true)
	m.set_shader_parameter("tint", sm.albedo_color)
	m.set_shader_parameter("wear", wear)
	# (build 39) the old map's building surfaces keep their texture close up and lose its mottling far off; its
	# boulders come down from bone-white to weathered grey-brown stone
	var tn: Array = SURF.get(String(sm.resource_name), [1.0, 1.0])
	m.set_shader_parameter("tex_near", tn[0])
	m.set_shader_parameter("tex_far", tn[1])
	if rock:
		m.set_shader_parameter("tint", sm.albedo_color * ROCKS[String(sm.resource_name)])
	cache[key] = m
	return m

# (build 39) the old map's surfaces by material: [texture kept close, kept far]: concrete, rusted sheet, corrugated
# tin, boards, plaster, brick, asphalt, roof tiles, rock
const SURF := {"MeshStandardMaterial_111": [0.6, 0.3], "MeshStandardMaterial_112": [0.85, 0.5], "MeshStandardMaterial_113": [0.85, 0.55],
	"MeshStandardMaterial_114": [0.9, 0.6], "MeshStandardMaterial_115": [0.7, 0.4], "MeshStandardMaterial_116": [0.9, 0.6],
	"MeshStandardMaterial_117": [0.6, 0.3], "MeshStandardMaterial_118": [0.85, 0.5], "MeshStandardMaterial_66": [0.9, 0.55]}
const ROCKS := {"MeshStandardMaterial_66": Color(0.6, 0.55, 0.5)}
static var white_tex: ImageTexture
static func _white() -> Texture2D:
	if white_tex == null:
		var im := Image.create(2, 2, false, Image.FORMAT_RGB8)
		im.fill(Color.WHITE)
		white_tex = ImageTexture.create_from_image(im)
	return white_tex

# weather every palette-painted surface under a node
static func apply(root: Node, wear := 1.0, palettes_only := false, any_texture := false) -> void:
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.material_override != null:
			continue
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(i)
			if src == null:
				src = mi.mesh.surface_get_material(i)
			var w := material_for(src, wear, palettes_only, any_texture)
			if w != src:
				mi.set_surface_override_material(i, w)
