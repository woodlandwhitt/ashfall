# Nothing in the wastes is new. The exported props (traffic cones, barriers, barrels, crates, signs, cars) are painted
# from flat-colour palette atlases and came out looking fresh from the factory; this swaps their material for one
# that bleaches the paint, lays grime and rust streaks down them, settles dust on every upward face and chips edges.
class_name Weathering

static var cache: Dictionary = {}
static var shader: Shader

const CODE := """shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/surf.gdshaderinc"
#include "res://scripts/panel.gdshaderinc"
// (build 105) the scanned surface it wears: a prop's paint takes the scan's scuffs and dents on its own colour
// (over 0.5); a wall or roof of the old map wears it whole (over 1), tinted by the colour it had
uniform int lay = 9;
uniform float size = 1.1;
uniform float over = 0.5;
uniform float own_sat = 1.0;   // how much of its picture's own colour is kept
uniform float rusts = 1.0;     // 0 for what doesn't (stone, dead wood)
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wear = 1.0;
uniform bool vcol = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal = false;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	// (build 35) world position wrapped to the piece's own 64 m tile, so the patterns keep their detail far out
	// in the valley on a phone's GPU
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - floor(MODEL_MATRIX[3].xyz / 64.0) * 64.0;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment(){
	vec3 own = texture(albedo_tex, UV).rgb * (vcol ? COLOR.rgb : vec3(1.0)) * tint.rgb;
	own = mix(vec3(dot(own, vec3(0.3, 0.59, 0.11))) * tint.rgb / max(0.01, dot(tint.rgb, vec3(0.3, 0.59, 0.11))), own, own_sat);
	float W = wear;
	vec2 uv;
	vec3 ax;
	vec3 bx;
	surf_axes(wp, wn, uv, ax, bx);
	vec3 nw;
	float far_ = smoothstep(0.004, 0.016, length(fwidth(wp)));
	float ro;
	// (build 109: Saltreach's square is laid in the stuff its walls are, and wore their peeling plaster, bricks and all. Underfoot
	// it's a poured slab)
	bool slab = over > 0.75 && (lay == 7 || lay == 16) && wn.y > 0.7;
	int ly = slab ? 6 : lay;
	vec3 sc = surf(ly, uv / size, wn, ax, bx, over, nw, ro);
	vec3 rel = sc / WALL_MEAN[ly];
	vec3 c;
	float g = gfbm(uv * 0.55 + wp.xz * 0.23, 2);
	if (over > 0.75) {
		// an old wall: the scan, leaning to the colour the wall was
		vec3 mean = textureLod(albedo_tex, UV, 9.0).rgb * (vcol ? COLOR.rgb : vec3(1.0)) * tint.rgb;
		c = sc * mix(vec3(1.0), mean * 0.9 / WALL_MEAN[ly], 0.45) * (0.72 + g * 0.55);
		c = put_up(lay, uv, wn, ax, bx, c, far_, W, nw, ro);
		if (slab) {
			// the bays it was poured in, and salt blown over it and trodden thin
			vec2 b = abs(fract(uv / 4.0) - 0.5) * 4.0;
			c *= 1.0 - 0.45 * smoothstep(1.985, 1.997, max(b.x, b.y)) * (1.0 - far_);
			float sa = gfbm(uv * 0.17 + 3.0, 3) + 0.25 * (gfbm(uv * 1.9, 2) - 0.5);
			c = mix(c * 0.85, vec3(0.46, 0.43, 0.38) * (0.85 + 0.3 * vnz(uv * 14.0)), smoothstep(0.46, 0.66, sa) * 0.75);
		}
	} else {
		// sun-bleached: the loud colours fade most
		float l = dot(own, vec3(0.3, 0.59, 0.11));
		float sat = max(own.r, max(own.g, own.b)) - min(own.r, min(own.g, own.b));
		c = mix(vec3(l), own, mix(0.8, 0.55, sat) * W + (1.0 - W)) * mix(1.0, 0.86, W);
		// the scan's scuffs, and where they're worst (and the wear is), bare rusting metal
		float worn = dot(rel, vec3(0.333));
		c *= mix(1.0, worn, over * W) * mix(1.0, 0.72 + g * 0.5, W);
		float bare = smoothstep(0.62, 0.4, worn) * smoothstep(0.42, 0.7, g) * W * rusts;
		c = mix(c, vec3(0.15, 0.065, 0.028) * (0.6 + worn), bare * 0.8);
		ro = mix(ro + 0.25, 0.92, bare);
	}
	// dust settled on everything that faces the sky, in drifts
	float up = smoothstep(0.35, 0.9, wn.y);
	float dust = up * (0.1 + 0.4 * smoothstep(0.35, 0.75, g)) * W;
	c = mix(c, vec3(0.36, 0.3, 0.23), dust);
	ALBEDO = c;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	} else {
		vec3 vn_ = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		NORMAL = FRONT_FACING ? vn_ : -vn_;
	}
	ROUGHNESS = clamp(mix(ro, 0.95, dust), 0.35, 1.0);
	SPECULAR = 0.35;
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
	var rkey := _rock_key(String(sm.resource_name))
	var rock := rkey != "" and not palettes_only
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
	if SURF.has(String(sm.resource_name)):
		var tn: Array = SURF[String(sm.resource_name)]
		m.set_shader_parameter("lay", tn[0])
		m.set_shader_parameter("size", tn[1])
		m.set_shader_parameter("over", 1.0)
	if rock:
		# (build 105) the boulders and the bare trees: their own picture, its colour drawn down (the trees stood out bright
		# yellow), with the grain of the scan over it
		var rk: Array = ROCKS[rkey]
		m.set_shader_parameter("tint", sm.albedo_color * rk[0])
		m.set_shader_parameter("lay", rk[1])
		m.set_shader_parameter("size", rk[2])
		m.set_shader_parameter("over", rk[3])
		m.set_shader_parameter("rusts", 0.0)
		m.set_shader_parameter("own_sat", 0.6 if rkey == "MeshStandardMaterial_66" else (0.75 if rkey == "quiver_tree" else 0.22))
	cache[key] = m
	return m

# (build 39) the old map's surfaces by material: concrete, rusted sheet, corrugated tin, boards, plaster, brick,
# asphalt, roof tiles, rock. (build 105) each the scan it wears (scripts/surf.gdshaderinc) and how many metres it covers
const SURF := {"MeshStandardMaterial_111": [5, 2.8], "MeshStandardMaterial_112": [10, 1.8], "MeshStandardMaterial_113": [2, 2.2],
	"MeshStandardMaterial_114": [0, 2.1], "MeshStandardMaterial_115": [7, 3.4], "MeshStandardMaterial_116": [8, 1.5],
	"MeshStandardMaterial_117": [6, 3.2], "MeshStandardMaterial_118": [14, 1.8]}
const ROCKS := {"MeshStandardMaterial_66": [Color(0.6, 0.55, 0.5), 5, 2.6, 0.4], "MeshStandardMaterial_65": [Color(0.47, 0.42, 0.38), 4, 1.3, 0.35],
	"quiver_tree": [Color(1.5, 1.45, 1.35), 4, 1.1, 0.2], "dead_quiver": [Color(0.6, 0.58, 0.58), 4, 1.1, 0.35], "dead_tree": [Color(0.72, 0.68, 0.66), 4, 1.2, 0.3],
	"dry_branches": [Color(0.72, 0.68, 0.64), 4, 0.8, 0.25], "root_cluster": [Color(0.72, 0.68, 0.64), 4, 1.0, 0.25]}
static func _rock_key(n: String) -> String:
	if ROCKS.has(n):
		return n
	for k in ROCKS:
		if not k.begins_with("Mesh") and n.begins_with(k):
			return k
	return ""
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
