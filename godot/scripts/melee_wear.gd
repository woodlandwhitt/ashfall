# (build 66) the wear on a melee weapon in your hands: the model's own colours kept, a little faded, with soft grime
# and handling marks laid out in the weapon's own space so they stay put on it as it swings. The world's Weathering
# works in world space and from far off: on a blade held at arm's length its chips showed as black spots, and its
# patterns crawled over the weapon as you walked.
class_name MeleeWear

static var _shader: Shader
static var _cache := {}

static func apply(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s)
			if src is StandardMaterial3D:
				m.set_surface_override_material(s, _mat(src as StandardMaterial3D))

static func _mat(src: StandardMaterial3D) -> ShaderMaterial:
	var key := src.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("base", src.albedo_color)
	m.set_shader_parameter("use_tex", src.albedo_texture != null)
	m.set_shader_parameter("vcol", src.vertex_color_use_as_albedo)
	if src.albedo_texture:
		m.set_shader_parameter("tex", src.albedo_texture)
	_cache[key] = m
	return m

const CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform bool use_tex = false;
uniform bool vcol = false;
uniform vec4 base : source_color = vec4(1.0);
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(vec3 p){ vec3 p3 = fract(p * 0.1031); p3 += dot(p3, p3.zyx + 31.32); return fract((p3.x + p3.y) * p3.z); }
// smooth value noise: soft patches, never single dark pixels
float vn(vec3 p){
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 c = base.rgb;
	if (use_tex) c *= texture(tex, UV).rgb;
	if (vcol) c *= COLOR.rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	// sun-faded paint, the steel a shade duller
	c = mix(vec3(l), c, 0.78) * 0.9;
	// soft grime, a few patches over the whole piece
	float g = vn(lp * 9.0) * 0.65 + vn(lp * 23.0) * 0.35;
	c *= 0.86 + 0.16 * g;
	ALBEDO = c;
	// bare metal (light, unsaturated) keeps a little shine; paint and wood stay matt
	float metal = smoothstep(0.45, 0.6, l) * (1.0 - smoothstep(0.08, 0.2, sat));
	METALLIC = metal * 0.6;
	ROUGHNESS = mix(0.8, 0.42, metal) + (g - 0.5) * 0.1;
}
"""
